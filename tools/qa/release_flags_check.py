#!/usr/bin/env python3
"""QA, AC-35.5 (OD-51, decided in D-077): every dev flag is inert in a release build.

Usage (from the repo root; headless, no window, about 1 to 2 min on the Mac):
    python3 -I tools/qa/release_flags_check.py [--preset="iOS (no shader baker)"] [--keep]

What it does:
1. Imports, then exports the preset's data pack with `--export-pack` (headless, so the shader baker is off;
   the flags live in scripts, which are the same in a baked pack).
2. Takes the macOS release and debug export templates (godot_macos_release.universal and
   godot_macos_debug.universal, from the installed 4.7.2 templates' macos.zip) into a temporary folder, each with
   a copy of the pack named as the template looks for it (godot_macos_release.pck): the official templates refuse
   `--main-pack` ("compiled without support for path overrides"), as a shipped game would.
   OS.is_debug_build() comes from the template, not the pack, so the same pack runs once as a release build and
   once as a debug build.
3. Runs the pack headless with tools/qa/release_flags_probe.gd as an extra autoload, added by an override.cfg
   beside the template (the templates ignore `-s`), so the pack stays as exported. The game's main scene runs as it
   would for a player; after 3 s the probe prints one RELEASE_PROBE line: the parsed dev flags, what Session
   answers for each, the clock, the save folder, the frame cap, the dev nodes and the QA folders in user://.
   - Debug control: each flag alone must change what it is meant to change. Otherwise the release result proves
     nothing, and the check fails.
   - Release: each flag alone, and every flag at once, must give exactly the same line as no flags at all, and that
     line must be the release one (no debug, SystemClock, ACTIVE_FPS, no dev nodes, no QA folders).
4. Runs the pack as shipped (no override.cfg, no probe) with every flag at once, in both templates: the release
   run must print none of the debug-only lines ([device], QA_KILL_SAVE, QA_HAND_FEED and so on), create no QA folder
   and write no perf log or capture; the debug run must print the [device] lines (the control).

Every run gets its own empty HOME, so user:// is a fresh folder under the temporary folder and the game's real
user:// is never read or written (checked on each probe line). Mac results; the iPhone release install is
OD-51's separate manual step.

Static part: every OS.get_cmdline_user_args() and get_cmdline_args() call in src/ is listed with its file and line,
and whether the debug-build check guards it, so a new flag reader shows up here. A reader with no guard must be in a
dev/ folder and opened by no game file (no non-comment line outside dev/ names its script or a scene using it):
those dev scenes ship in the pack (exclude_filter is "tests/*, build/*") but only run when the engine is told to open
them, which an iOS build gives no way to do. Otherwise the check fails.

Exit 0 when every flag is inert in release and live in the debug control, 1 when a flag is live in release (or a
control fails), 2 when the export, a template or a run fails.
"""
import glob
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.parse
import zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
TEMPLATES = os.environ.get("GODOT_TEMPLATES", os.path.expanduser(
    "~/Library/Application Support/Godot/export_templates/4.7.2.stable"))
PROBE = os.path.join(ROOT, "tools", "qa", "release_flags_probe.gd")
FIXTURE = os.path.join(ROOT, "tests", "unit", "ui", "fixtures", "at_peak.json")
RUN_TIMEOUT_S = 90
SHIPPED_RUN_S = 8
# The user:// folders a release run may make: the game's saves, and Godot's own file log. That log is the engine's
# desktop default (debug/file_logging/enable_file_logging is false, its .pc override true; checked on 4.7.2, the
# project sets neither), so the Mac templates write user://logs/godot.log and an iOS build does not.
SHIPPED_RELEASE_DIRS = ("saves", "logs")

# Release baseline: what a release build must show with no flags (Session's ACTIVE_FPS, SAVE_DIR, SystemClock).
RELEASE_BASELINE = {
    "debug": "false", "active_fps": "60", "feed_fps": "60", "qa_step": "", "ignores_focus": "false",
    "time_travel": "false", "save_loop": "false", "clock": "SystemClock", "save_dir": "user://saves",
    "node_DevOverlay": "0", "node_DeviceProbe": "0", "dir_saves_qa_kill": "false",
    "dir_saves_qa_hand_feed": "false", "dir_fixture_saves": "false", "dir_saves_time_travel": "false",
    "flag_fixture": "", "flag_perf_log": "", "flag_capture": "", "flag_qa_save_loop": "false",
    "flag_qa_hand_feed": "", "flag_max_fps": "0", "flag_ignore_focus_loss": "false",
    "flag_share_nudge_in_s": "0", "share_nudge_in": "0",
}
# Keys that differ between runs for reasons other than flags.
VOLATILE = {"frames", "user_dir"}
# Lines only a debug build prints (Session.print_device_report, the QA drivers, the device probe).
DEBUG_ONLY_MARKERS = ["[device]", "QA_KILL_SAVE", "QA_HAND_FEED", "FEED_PACE", "[feed]", "[frame]"]


def flag_cases(work):
    """Each dev flag (src/core/dev/dev_flags.gd), its arguments, and what the debug control must show."""
    return [
        ("--fixture", ["--fixture=" + FIXTURE],
         {"flag_fixture": FIXTURE, "save_dir": "user://fixture_saves"}),
        ("--time-scale", ["--time-scale=600"],
         {"flag_time_scale": "600.0", "time_travel": "true", "save_dir": "user://saves_time_travel"}),
        ("--perf-log", ["--perf-log=" + os.path.join(work, "perf.csv")],
         {"flag_perf_log": os.path.join(work, "perf.csv")}),
        ("--capture", ["--capture=" + os.path.join(work, "capture.png")],
         {"flag_capture": os.path.join(work, "capture.png")}),
        ("--qa-save-loop", ["--qa-save-loop"],
         {"flag_qa_save_loop": "true", "save_loop": "true", "save_dir": "user://saves_qa_kill",
          "dir_saves_qa_kill": "true"}),
        ("--qa-hand-feed", ["--qa-hand-feed=open"],
         {"flag_qa_hand_feed": "open", "qa_step": "open", "save_dir": "user://saves_qa_hand_feed",
          "dir_saves_qa_hand_feed": "true"}),
        ("--max-fps", ["--max-fps=45"],
         {"flag_max_fps": "45", "active_fps": "45", "feed_fps": "45"}),
        ("--ignore-focus-loss", ["--ignore-focus-loss"],
         {"flag_ignore_focus_loss": "true", "ignores_focus": "true"}),
        # Phase 8 (P8-Q1, T1's ade5b36): the share nudge planned at background fires this many seconds later.
        ("--share-nudge-in", ["--share-nudge-in=120"],
         {"flag_share_nudge_in_s": "120", "share_nudge_in": "120"}),
    ]


def static_readers():
    """Every command-line read in src/, with the nearest debug-build check above it in the same function."""
    rows = []
    for path in sorted(glob.glob(os.path.join(ROOT, "src", "**", "*.gd"), recursive=True)):
        with open(path, encoding="utf-8") as f:
            lines = f.read().splitlines()
        for i, line in enumerate(lines):
            if "get_cmdline_user_args" in line or "get_cmdline_args" in line:
                guard = "none"
                for j in range(i, -1, -1):
                    if "is_debug_build" in lines[j]:
                        guard = "is_debug_build at line %d" % (j + 1)
                        break
                    if lines[j].startswith("func ") or lines[j].startswith("static func "):
                        break
                rows.append((os.path.relpath(path, ROOT), i + 1, guard))
    return rows


def opened_by(rel):
    """For a reader with no debug-build guard: the game files (outside any dev/ folder) that name its script or a
    scene that uses it, comment lines left out. A reader in a dev scene that no game file opens runs only when the
    engine is told to open that scene, which an iOS build gives no way to do (T1, 2026-12-22)."""
    script = "res://" + rel.replace(os.sep, "/")
    names = [script]
    for scene in glob.glob(os.path.join(ROOT, "src", "**", "*.tscn"), recursive=True):
        with open(scene, encoding="utf-8") as f:
            if script in f.read():
                names.append("res://" + os.path.relpath(scene, ROOT).replace(os.sep, "/"))
    files = glob.glob(os.path.join(ROOT, "src", "**", "*.*"), recursive=True) + [os.path.join(ROOT, "project.godot")]
    hits = []
    for path in sorted(files):
        game_rel = os.path.relpath(path, ROOT)
        if "/dev/" in "/" + game_rel.replace(os.sep, "/") or not path.endswith((".gd", ".tscn", ".tres", ".godot")):
            continue
        with open(path, encoding="utf-8", errors="replace") as f:
            for k, line in enumerate(f, 1):
                if line.lstrip().startswith("#"):
                    continue
                if any(n in line for n in names):
                    hits.append("%s:%d" % (game_rel, k))
    return names, hits


def take_template(name, work, pack):
    """The template binary in `work`, with the pack beside it under the name the template loads by itself."""
    archive = os.path.join(TEMPLATES, "macos.zip")
    member = "macos_template.app/Contents/MacOS/" + name
    out = os.path.join(work, name)
    with zipfile.ZipFile(archive) as z:
        with z.open(member) as src, open(out, "wb") as dst:
            shutil.copyfileobj(src, dst)
    os.chmod(out, 0o755)
    shutil.copyfile(pack, os.path.join(work, name.split(".")[0] + ".pck"))
    return out


def godot_env(home):
    env = dict(os.environ)
    env["HOME"] = home
    env["XDG_DATA_HOME"] = os.path.join(home, ".local", "share")
    return env


def parse_probe(text):
    for line in text.splitlines():
        if line.startswith("RELEASE_PROBE "):
            out = {}
            for part in line[len("RELEASE_PROBE "):].split(" "):
                if "=" in part:
                    k, v = part.split("=", 1)
                    out[k] = urllib.parse.unquote(v)
            return out
    return None


def set_probe(work, on):
    """Adds the probe as an autoload (override.cfg beside the templates), or takes it away."""
    cfg = os.path.join(work, "override.cfg")
    if on:
        with open(cfg, "w") as f:
            f.write('[autoload]\n\nZzQaReleaseProbe="*%s"\n' % PROBE)
    elif os.path.exists(cfg):
        os.remove(cfg)


def run_probe(binary, pack, work, name, args):
    home = os.path.join(work, "home_" + name)
    os.makedirs(home)
    log = os.path.join(work, "probe_%s.log" % name)
    set_probe(work, True)
    cmd = [binary, "--headless", "--"] + args
    try:
        run = subprocess.run(cmd, capture_output=True, text=True, errors="replace", timeout=RUN_TIMEOUT_S,
                             env=godot_env(home), cwd=work)
        text = run.stdout + run.stderr
        code = run.returncode
    except subprocess.TimeoutExpired as e:
        text = (e.stdout or b"").decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        code = -1
    with open(log, "w") as f:
        f.write(text)
    probe = parse_probe(text)
    if probe is not None and not probe.get("user_dir", "").startswith(home):
        print("FAIL %s: user:// is %s, outside the run's own HOME; stopping before it can touch real data"
              % (name, probe.get("user_dir")))
        sys.exit(2)
    return probe, code, log


def run_shipped(binary, pack, work, name, args):
    """The pack's own main scene, as a player would run it (no probe), stopped after SHIPPED_RUN_S."""
    home = os.path.join(work, "home_" + name)
    os.makedirs(home)
    set_probe(work, False)
    cmd = [binary, "--headless", "--"] + args
    started = time.monotonic()
    try:
        run = subprocess.run(cmd, capture_output=True, text=True, errors="replace", timeout=SHIPPED_RUN_S,
                             env=godot_env(home), cwd=work)
        text = run.stdout + run.stderr
        quit_early = True
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        err = e.stderr.decode("utf-8", "replace") if isinstance(e.stderr, bytes) else (e.stderr or "")
        text = out + err
        quit_early = False
    with open(os.path.join(work, "shipped_%s.log" % name), "w") as f:
        f.write(text)
    user = os.path.join(home, "Library", "Application Support", "Godot", "app_userdata", "Sourdough")
    dirs = sorted(d for d in os.listdir(user) if os.path.isdir(os.path.join(user, d))) if os.path.isdir(user) else []
    return text, dirs, quit_early, time.monotonic() - started


def diff(line, want, skip=VOLATILE):
    return ["%s=%r (want %r)" % (k, line.get(k), v) for k, v in sorted(want.items()) if k not in skip
            and line.get(k) != v]


def main(argv):
    preset = "iOS (no shader baker)"
    keep = False
    for a in argv:
        if a.startswith("--preset="):
            preset = a.split("=", 1)[1]
        elif a == "--keep":
            keep = True
        else:
            print(__doc__.strip().splitlines()[2])
            return 2
    for need in (GODOT, os.path.join(TEMPLATES, "macos.zip"), PROBE, FIXTURE):
        if not os.path.exists(need):
            print("FAIL missing %s" % need)
            return 2

    failures = []
    print("== static: command-line readers in src/")
    for rel, line, guard in static_readers():
        if guard != "none":
            print("READER %s:%d guarded by %s" % (rel, line, guard))
            continue
        names, hits = opened_by(rel)
        in_dev = "/dev/" in "/" + rel.replace(os.sep, "/")
        print("READER %s:%d guarded by none; %s" % (rel, line, "a dev scene (%s), opened by no game file" % ", ".join(
            n.rsplit("/", 1)[-1] for n in names) if in_dev and not hits else "OPENED BY %s" % ", ".join(hits)
            if hits else "NOT in a dev/ folder"))
        if hits or not in_dev:
            failures.append("%s:%d reads the command line with no debug-build guard and %s" % (
                rel, line, "the game opens it (%s)" % ", ".join(hits) if hits else "is not in a dev/ folder"))

    work = tempfile.mkdtemp(prefix="qa_release_flags_")
    try:
        print("== export: preset %r, --export-pack, headless" % preset)
        before = open(os.path.join(ROOT, "project.godot"), "rb").read()
        subprocess.run([GODOT, "--headless", "--path", ROOT, "--import"], capture_output=True, timeout=600)
        pack = os.path.join(work, "game.pck")
        run = subprocess.run([GODOT, "--headless", "--path", ROOT, "--export-pack", preset, pack],
                             capture_output=True, text=True, errors="replace", timeout=600)
        if open(os.path.join(ROOT, "project.godot"), "rb").read() != before:
            with open(os.path.join(ROOT, "project.godot"), "wb") as f:
                f.write(before)
            print("NOTE the export rewrote project.godot; restored it")
        if run.returncode != 0 or not os.path.isfile(pack):
            print("FAIL export (exit %d): %s" % (run.returncode, run.stderr.strip()[-300:]))
            return 2
        print("PACK %d KiB" % (os.path.getsize(pack) // 1024))
        release = take_template("godot_macos_release.universal", work, pack)
        debug = take_template("godot_macos_debug.universal", work, pack)
        cases = flag_cases(work)
        all_args = [a for _, args, _ in cases for a in args]

        print("== debug control (godot_macos_debug.universal): each flag must be live")
        base_d, code, log = run_probe(debug, pack, work, "debug_none", [])
        if base_d is None:
            print("FAIL debug baseline printed no RELEASE_PROBE line (exit %d, %s)" % (code, log))
            return 2
        if base_d.get("debug") != "true":
            failures.append("the debug template reports debug=%s" % base_d.get("debug"))
        for flag, args, want in cases:
            line, code, log = run_probe(debug, pack, work, "debug_" + flag.strip("-"), args)
            if line is None:
                failures.append("control %s: no RELEASE_PROBE line (exit %d, %s)" % (flag, code, log))
                print("FAIL control %s: no probe line" % flag)
                continue
            miss = diff(line, want)
            if miss:
                failures.append("control %s is not live in a debug build: %s" % (flag, "; ".join(miss)))
                print("FAIL control %s: %s" % (flag, "; ".join(miss)))
            else:
                print("LIVE debug %s: %s" % (flag, ", ".join("%s=%s" % (k, line[k]) for k in sorted(want))))

        print("== release (godot_macos_release.universal): each flag must be inert")
        base_r, code, log = run_probe(release, pack, work, "release_none", [])
        if base_r is None:
            print("FAIL release baseline printed no RELEASE_PROBE line (exit %d, %s)" % (code, log))
            return 2
        miss = diff(base_r, RELEASE_BASELINE)
        if miss:
            failures.append("release baseline: %s" % "; ".join(miss))
            print("FAIL release baseline: %s" % "; ".join(miss))
        else:
            print("PASS release baseline: debug=false, SystemClock, user://saves, active and feed cap 60, "
                  "no dev nodes, no QA folders (frame cap %s)" % base_r.get("max_fps"))
        compare = {k: v for k, v in base_r.items() if k not in VOLATILE}
        for flag, args, _ in cases + [("every flag at once", all_args, None)]:
            name = "release_" + ("all" if flag.startswith("every") else flag.strip("-"))
            line, code, log = run_probe(release, pack, work, name, args)
            if line is None:
                failures.append("release %s: no RELEASE_PROBE line (exit %d, %s)" % (flag, code, log))
                print("FAIL release %s: no probe line" % flag)
                continue
            changed = diff(line, compare)
            if changed:
                failures.append("release %s is LIVE: %s" % (flag, "; ".join(changed)))
                print("LIVE release %s: %s" % (flag, "; ".join(changed)))
            else:
                print("INERT release %s: same line as no flags" % flag)

        print("== as shipped: the pack's own main scene, every flag at once, %d s" % SHIPPED_RUN_S)
        for label, binary in (("debug", debug), ("release", release)):
            text, dirs, quit_early, secs = run_shipped(binary, pack, work, "shipped_" + label, all_args)
            seen = [m for m in DEBUG_ONLY_MARKERS if m in text]
            files = [p for p in (os.path.join(work, "perf.csv"), os.path.join(work, "capture.png"))
                     if os.path.exists(p)]
            print("SHIPPED %s: markers %s, user:// folders %s, files %s, %s after %.1f s" % (
                label, seen or "none", dirs or "none", [os.path.basename(p) for p in files] or "none",
                "quit by itself" if quit_early else "still running", secs))
            if label == "debug" and "[device]" not in seen:
                failures.append("shipped debug control printed no [device] line, so the marker check proves nothing")
            if label == "release":
                if seen:
                    failures.append("shipped release printed debug-only lines: %s" % ", ".join(seen))
                extra = [d for d in dirs if d not in SHIPPED_RELEASE_DIRS]
                if extra:
                    failures.append("shipped release created user:// folders %s" % ", ".join(extra))
                if files:
                    failures.append("shipped release wrote %s" % ", ".join(files))
                if quit_early:
                    failures.append("shipped release quit by itself within %d s" % SHIPPED_RUN_S)
    finally:
        if keep:
            print("KEPT %s" % work)
        else:
            shutil.rmtree(work, ignore_errors=True)

    for f in failures:
        print("FAIL " + f)
    print("RELEASE_FLAGS_RESULT: %s (%d flags, %d failures; Mac, macOS %s templates)" % (
        "PASS" if not failures else "FAIL", len(flag_cases("")), len(failures),
        os.path.basename(TEMPLATES)))
    return 0 if not failures else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
