#!/usr/bin/env python3
"""Checks that every license text and runtime data file ships, byte for byte, in the exported iOS data pack
(QA, AC-29.3; Phase 6A data files, AC-39.12; Phase 7, the baked pack, D-084).

Usage (from the repo root):
    python3 -I tools/qa/check_export_licenses.py [--preset="iOS (no shader baker)"]... [--baked]
    python3 -I tools/qa/check_export_licenses.py --list=PACK.pck    print a pack's files (path, size)

The Figtree and Fraunces OFL texts must ship in full (SIL OFL 1.1, condition 2), and so must the license of
any third-party code in the build. Godot exports only resources unless a preset's include_filter names other
files, so a .txt license is silently left out. This exports each preset with `--export-pack` into a temporary
folder and reads the pack's own file table: each file must be listed at its res:// path, and its bytes there must
equal the repo's file. third_party/ is outside the pack (.gdignore), so a third-party license passes when a pack file
holds exactly its bytes (for example res://ios/plugins/NotificationSchedulerPlugin.LICENSE.txt), and that file is
named. Godot stores pack files uncompressed unless pack encryption is on, which these presets
don't use.

Headless packs (about 2 s each, Mac): "iOS" and "iOS (no shader baker)" by default. A headless export never bakes
shaders, because the shader baker needs a rendering device, so headless "iOS" is not the pack the iPhone gets.
The baked pack (D-084): preset "iOS" exported WINDOWED, as tools/build/export_ios_device.sh does it, so a Godot
window opens for about 15 to 25 s. It must carry baked shaders (res://.godot/shader_cache/**/*.metal.cache,
which headless packs never have) and every license and data file. The windowed export rewrites project.godot; this puts it back.
Only with `--baked` (`tests/run.sh --strict` passes it; without it the RESULT line says the baked pack was not
checked). It needs the Mac awake and unlocked: a windowed export on a locked Mac stalls, so it is stopped after
WINDOWED_EXPORT_S (default 180) and fails. Set GODOT_WINDOW_LOCK to a lock directory path (a mkdir lock) to wait
for it before the window opens and free it after, so two Godot windows never run at once; WINDOW_LOCK_WAIT_S
(default 900) bounds the wait.

Checked files: assets/fonts/*/OFL.txt, every LICENSE*, COPYING* or NOTICE* file under third_party/, and every
data/**/*.json (6D: data/feed_recipe.json, read with FileAccess on the first get_feed_recipe(); 6A's
data/feed_amounts.json went in wave 3, D-121). A missing data file doesn't crash: Session logs one push_error
and falls back to FeedRecipe.builtin(), so only this check sees it.
GODOT overrides the engine path. Exit 0 when every file is in every pack (and the baked pack is baked), 1 when one
is missing or the baked pack has no baked shaders, 2 when an export fails or a pack can't be read.
"""
import glob
import os
import struct
import subprocess
import sys
import tempfile
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
BAKED_PRESET = "iOS"
# Godot's PackedData flags (core/io/file_access_pack.h, 4.x).
PACK_DIR_ENCRYPTED = 1 << 0
PACK_REL_FILEBASE = 1 << 1


def license_files():
    found = sorted(glob.glob(os.path.join(ROOT, "assets", "fonts", "*", "OFL.txt")))
    for pattern in ("LICENSE*", "COPYING*", "NOTICE*"):
        found += sorted(glob.glob(os.path.join(ROOT, "third_party", "**", pattern), recursive=True))
    return [f for f in found if os.path.isfile(f)]


def data_files():
    found = sorted(glob.glob(os.path.join(ROOT, "data", "**", "*.json"), recursive=True))
    return [f for f in found if os.path.isfile(f)]


def read_pack(path):
    """The pack's file table: {res path: (absolute offset, size)}. Raises ValueError on a format it can't read."""
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] != b"GDPC":
        raise ValueError("no GDPC magic at the start of %s" % path)
    version, major, minor, patch, flags = struct.unpack_from("<5I", data, 4)
    # 4.7.2 writes format 4, whose header and file table read as format 3's (checked on a real export).
    if version not in (2, 3, 4):
        raise ValueError("pack format %d (Godot %d.%d.%d) is not one this reader knows (2 to 4)"
                         % (version, major, minor, patch))
    if flags & PACK_DIR_ENCRYPTED:
        raise ValueError("the pack's file table is encrypted")
    # With PACK_REL_FILEBASE the base counts from the pack's start, which is 0 for a standalone .pck.
    (file_base,) = struct.unpack_from("<Q", data, 24)
    pos = 32
    if version >= 3:
        (dir_offset,) = struct.unpack_from("<Q", data, 32)
        pos = dir_offset
    else:
        pos += 16 * 4
    (count,) = struct.unpack_from("<I", data, pos)
    pos += 4
    table = {}
    for _ in range(count):
        (name_len,) = struct.unpack_from("<I", data, pos)
        pos += 4
        name = data[pos:pos + name_len].rstrip(b"\0").decode("utf-8")
        pos += name_len
        offset, size = struct.unpack_from("<QQ", data, pos)
        pos += 16 + 16 + 4  # offset, size, md5, per-file flags
        if not name.startswith("res://") and not name.startswith("user://"):
            name = "res://" + name
        table[name] = (file_base + offset, size)
    if not table:
        raise ValueError("the pack lists no files")
    return table, data


def window_lock():
    """Waits for GODOT_WINDOW_LOCK (a mkdir lock) when it is set. Returns the path to free, or None."""
    lock = os.environ.get("GODOT_WINDOW_LOCK", "")
    if not lock:
        return None
    wait_s = float(os.environ.get("WINDOW_LOCK_WAIT_S", "900"))
    deadline = time.monotonic() + wait_s
    while True:
        try:
            os.mkdir(lock)
            return lock
        except FileExistsError:
            if time.monotonic() > deadline:
                raise TimeoutError("GODOT_WINDOW_LOCK %s was still held after %.0f s" % (lock, wait_s))
            time.sleep(2)


def export(preset, pck, windowed):
    """Exports one preset's pack. A windowed export puts project.godot back if Godot rewrote it."""
    cmd = [GODOT] + ([] if windowed else ["--headless"]) + ["--path", ROOT, "--export-pack", preset, pck]
    project = os.path.join(ROOT, "project.godot")
    with open(project, "rb") as f:
        before = f.read()
    lock = window_lock() if windowed else None
    try:
        run = subprocess.run(cmd, capture_output=True, text=True, errors="replace",
                             timeout=float(os.environ.get("WINDOWED_EXPORT_S", "180")) if windowed else 600)
    except subprocess.TimeoutExpired:
        print("FAIL the %s export of %r did not finish in time (a windowed export needs the Mac awake and "
              "unlocked)" % ("windowed" if windowed else "headless", preset))
        return False
    finally:
        if lock:
            os.rmdir(lock)
        with open(project, "rb") as f:
            if f.read() != before:
                with open(project, "wb") as g:
                    g.write(before)
                print("NOTE the export of %r rewrote project.godot; put it back" % preset)
    if run.returncode != 0 or not os.path.isfile(pck):
        print("FAIL export of preset %r (exit %d): %s" % (preset, run.returncode, run.stderr.strip()[-300:]))
        return False
    return True


def check_pack(label, pck, files):
    """PASS or FAIL per file: listed at its res:// path, with the repo file's exact bytes. Returns the misses."""
    try:
        table, data = read_pack(pck)
    except (ValueError, struct.error) as e:
        print("FAIL %s: can't read the pack's file table: %s" % (label, e))
        return None
    missing = 0
    for path in files:
        with open(path, "rb") as f:
            text = f.read()
        rel = os.path.relpath(path, ROOT)
        entry = table.get("res://" + rel)
        if entry is None and rel.startswith("third_party" + os.sep):
            # third_party/ has a .gdignore, so its license ships as a copy (for example ios/plugins/*.LICENSE.txt,
            # which the credits page reads). Any pack file with exactly its bytes counts, and is named.
            copies = [p for p, (o, n) in sorted(table.items()) if n == len(text) and data[o:o + n] == text]
            if copies:
                print("PASS %s: %s (%d bytes) ships in full as %s" % (label, rel, len(text), copies[0]))
                continue
        if entry is None:
            print("FAIL %s: %s is not in the pack" % (label, rel))
            missing += 1
        elif data[entry[0]:entry[0] + entry[1]] != text:
            print("FAIL %s: %s is in the pack, but its %d bytes differ from the repo's %d" % (
                label, rel, entry[1], len(text)))
            missing += 1
        else:
            print("PASS %s: %s (%d bytes) ships in full" % (label, rel, len(text)))
    return missing


# The shader baker's output in the pack (4.7.2, Metal): res://.godot/shader_cache/<shader>/<hash>/<hash>.metal.cache.
BAKED_PREFIX = "res://.godot/shader_cache/"


def baked_files(table):
    """The baked shader files in a pack's file table."""
    return sorted(p for p in table if p.startswith(BAKED_PREFIX) and p.endswith(".cache"))


def main(argv):
    presets = []
    baked = False
    for a in argv:
        if a.startswith("--preset="):
            presets.append(a.split("=", 1)[1])
        elif a == "--baked":
            baked = True
        elif a.startswith("--list="):
            table, _ = read_pack(a.split("=", 1)[1])
            for p in sorted(table):
                print("%10d %s" % (table[p][1], p))
            print("FILES %d" % len(table))
            return 0
        else:
            print(__doc__.strip().splitlines()[3])
            return 2
    presets = presets or [BAKED_PRESET, "iOS (no shader baker)"]
    licenses = license_files()
    if not licenses:
        print("FAIL no license files found (expected assets/fonts/*/OFL.txt)")
        return 1
    files = licenses + data_files()
    missing = 0
    packs = 0
    with tempfile.TemporaryDirectory(prefix="qa_licenses_") as tmp:
        headless = {}
        for i, preset in enumerate(presets):
            pck = os.path.join(tmp, "pack_%d.pck" % i)
            if not export(preset, pck, windowed=False):
                return 2
            got = check_pack(preset + " (headless)", pck, files)
            if got is None:
                return 2
            missing += got
            packs += 1
            headless[preset] = pck
        baked_note = "baked pack not checked (no --baked)"
        if baked:
            pck = os.path.join(tmp, "pack_baked.pck")
            try:
                ok = export(BAKED_PRESET, pck, windowed=True)
            except TimeoutError as e:
                print("FAIL %s" % e)
                return 2
            if not ok:
                return 2
            got = check_pack(BAKED_PRESET + " (baked)", pck, files)
            if got is None:
                return 2
            missing += got
            packs += 1
            extra = baked_files(read_pack(pck)[0])
            unbaked = {k: len(baked_files(read_pack(v)[0])) for k, v in headless.items()}
            size_kib = os.path.getsize(pck) // 1024
            if not extra:
                print("FAIL %s (baked): the windowed export has no %s*.cache file, so no shaders were baked "
                      "(is the Metal Toolchain installed? D-084)" % (BAKED_PRESET, BAKED_PREFIX))
                missing += 1
                baked_note = "baked pack NOT baked"
            else:
                print("PASS %s (baked): %d KiB, %d baked shader files (%s...), against %s in the headless packs" % (
                    BAKED_PRESET, size_kib, len(extra), extra[0][:60],
                    ", ".join("%d in %r" % (n, k) for k, n in sorted(unbaked.items()))))
                baked_note = "baked pack %d KiB with %d baked shaders" % (size_kib, len(extra))
    print("RESULT: %s (%d license files, %d data files, %d packs, %d missing; %s)" % (
        "PASS" if missing == 0 else "FAIL", len(licenses), len(files) - len(licenses), packs, missing, baked_note))
    return 0 if missing == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
