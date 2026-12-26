#!/usr/bin/env python3
"""Checks the iPhone release build: nothing of ours for development inside, and it starts (Phase 9). Owner: T1.

  python3 -I tools/build/check_release.py                      # quick: export the pack headless, check it, start it (about 15 s)
  python3 -I tools/build/check_release.py pack PACK            # what is in a pack
  python3 -I tools/build/check_release.py boot PACK            # the pack starts in Godot's release template on the Mac
  python3 -I tools/build/check_release.py stripped FULL SMALL  # strip_pack.gd left out only the shader copies it may
  python3 -I tools/build/check_release.py app Sourdough.app    # Info.plist, privacy manifest, icon, binary, pack
  python3 -I tools/build/check_release.py archive X.xcarchive  # what Organizer reads, the crash symbols, then the app

Run the quick form after any merge that touches src/ or the presets. `export_ios_device.sh --release` runs the
others on the real pack, app and archive, and stops on a failure. --id and --build are what that build was made with;
without them the app must carry the store id and the preset's build number.

Why "boot" is its own check: a script that names a missing class doesn't parse, and the store build leaves src/**/dev
out. The editor and every test still have those files, so only a run of this pack shows it. The Mac run uses the macOS
release template with an empty home folder: a first launch, then a second one that loads the save. It says nothing
about the iPhone's renderer or plugins.

Exit 0 when everything passes, 1 on a failure, 2 when something can't be read or run.
"""
import argparse
import hashlib
import json
import os
import plistlib
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
TEMPLATES = Path(os.environ.get("GODOT_TEMPLATES", os.path.expanduser(
    "~/Library/Application Support/Godot/export_templates/4.7.2.stable")))
PRESET = "iOS release"
STORE_ID = "io.github.obroshnij.sourdough"  # D-145. It can't change after the first upload.
SCENE_CACHE = "/shader_cache/SceneForwardMobileShaderRD/"

# Everything a release pack may hold. A file anywhere else fails, so a new folder is a decision and not an accident.
ALLOWED = [
    r"project\.binary",
    r"\.godot/(global_script_class_cache\.cfg|uid_cache\.bin)",
    r"\.godot/(imported|shader_cache)/.+",
    r"\.godot/exported/\d+/export-[0-9a-f]{32}-[\w.-]+\.(scn|res)",
    r"assets/(3d|audio|fonts|icons|textures)/.+",
    r"data/[\w.-]+\.json",
    r"ios/plugins/[\w.-]+\.LICENSE\.txt",
    r"src/(core|i18n|main|sim|ui|view)/.+",
]
# Folder names that are never ours to ship, wherever they are, and the one dev script the game needs: Session reads
# DevFlags in every build, and it parses to nothing in a release one (tools/qa/release_flags_check.py).
BANNED_PARTS = {"dev", "test", "tests", "spike", "spikes", "capture", "captures", "fixtures", "qa", "tools", "docs",
                "art", "production", "native", "third_party", "build"}
DEV_ALLOWED = {"src/core/dev/dev_flags.gd"}
# Code that must be in the pack, so an empty or broken export can't pass.
NEEDED = ["src/main/main.gd", "src/core/game_session.gd", "src/view/world.gd", "src/ui/ui_root.gd"]


class Report:
    def __init__(self) -> None:
        self.failures: list[str] = []

    def check(self, ok: bool, what: str) -> bool:
        print(f"  {'ok  ' if ok else 'FAIL'} {what}")
        if not ok:
            self.failures.append(what)
        return ok


def project_version() -> str:
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    return re.search(r'^config/version="([^"]*)"$', text, re.M).group(1)


def preset_option(key: str) -> str:
    """One option of the release preset in export_presets.cfg, as written."""
    text = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    index = re.search(r'\[preset\.(\d+)\]\n\nname="%s"\n' % re.escape(PRESET), text).group(1)
    options = text.split(f"[preset.{index}.options]\n", 1)[1].split("\n[", 1)[0]
    return re.search(r"^%s=(.*)$" % re.escape(key), options, re.M).group(1).strip('"')


def read_pack(path: Path) -> dict[str, bytes]:
    """{path: bytes} for every file in a Godot 4.7 pack. Fails when a file doesn't match its own MD5."""
    data = path.read_bytes()
    if data[:4] != b"GDPC" or struct.unpack_from("<I", data, 4)[0] not in (3, 4):
        raise ValueError(f"{path} is not a Godot 4.7 pack")
    if struct.unpack_from("<I", data, 20)[0] & 1:
        raise ValueError(f"{path} is encrypted")
    base, at = struct.unpack_from("<QQ", data, 24)
    count = struct.unpack_from("<I", data, at)[0]
    at += 4
    files = {}
    for _ in range(count):
        length = struct.unpack_from("<I", data, at)[0]
        name = data[at + 4:at + 4 + length].rstrip(b"\0").decode().removeprefix("res://")
        at += 4 + length
        offset, size = struct.unpack_from("<QQ", data, at)
        body = data[base + offset:base + offset + size]
        if hashlib.md5(body).digest() != data[at + 16:at + 32]:
            raise ValueError(f"{path}: {name} doesn't match its MD5")
        files[name] = body
        at += 36
    return files


def check_pack(pack: Path, r: Report) -> None:
    files = read_pack(pack)
    print(f"PACK {pack.name}: {len(files)} files, {pack.stat().st_size / 1024:.0f} KiB")
    # A packed script is x.gdc plus x.gd.remap, a scene is x.tscn.remap plus .godot/exported/.../export-<hash>-x.scn.
    source = {re.sub(r"\.gdc$", ".gd", re.sub(r"\.(remap|import)$", "", n)) for n in files}
    strays = sorted(n for n in files if not any(re.fullmatch(p, n) for p in ALLOWED))
    r.check(not strays, "only game folders" + (f": {strays[:8]}" if strays else ""))
    banned = sorted(n for n in source if BANNED_PARTS & set(n.split("/")[:-1]) and n not in DEV_ALLOWED)
    r.check(not banned, "no dev, test, spike, capture or tool file" + (f": {banned[:8]}" if banned else ""))
    # Exported scenes keep only their file name, so they are compared with the game's own scenes.
    ours = {p.stem: p.relative_to(ROOT).as_posix() for p in sorted((ROOT / "src").rglob("*.tscn"))
            if "dev" not in p.relative_to(ROOT).parts}
    scenes = {m.group(1) for m in (re.search(r"/export-[0-9a-f]{32}-(.+)\.scn$", n) for n in files) if m}
    r.check(scenes == set(ours), f"scenes: {', '.join(sorted(scenes))}"
            + ("" if scenes == set(ours) else f" (the game's own are {', '.join(sorted(ours))})"))
    # Class names of the files left out: the class cache would list one that came back under another path.
    dev_classes = {}
    for script in (ROOT / "src").rglob("*.gd"):
        rel = script.relative_to(ROOT).as_posix()
        found = re.search(r"^class_name (\w+)", script.read_text(encoding="utf-8"), re.M)
        if "/dev/" in rel and rel not in DEV_ALLOWED and found:
            dev_classes[found.group(1)] = rel
    cache = files.get(".godot/global_script_class_cache.cfg", b"").decode("utf-8", "replace")
    listed = sorted(c for c in dev_classes if f'"class": &"{c}"' in cache)
    r.check(bool(cache) and not listed, f"none of the {len(dev_classes)} dev classes ({', '.join(sorted(dev_classes))})"
            + (f": {listed}" if listed else ""))
    missing = [n for n in NEEDED if n not in source]
    r.check(not missing, "the game's own scripts are in it" + (f": missing {missing}" if missing else ""))


def check_boot(pack: Path, r: Report) -> None:
    """Two launches of the pack in the macOS release template: a new game, then the save it wrote."""
    work = Path(tempfile.mkdtemp(prefix="sourdough_release_boot_"))
    try:
        binary = work / "godot_macos_release.universal"
        with zipfile.ZipFile(TEMPLATES / "macos.zip") as z:
            with z.open("macos_template.app/Contents/MacOS/" + binary.name) as src, open(binary, "wb") as dst:
                shutil.copyfileobj(src, dst)
        binary.chmod(0o755)
        shutil.copyfile(pack, work / "godot_macos_release.pck")  # the name the template looks for by itself
        env = dict(os.environ, HOME=str(work / "home"))
        (work / "home").mkdir()
        user = work / "home/Library/Application Support/Godot/app_userdata/Sourdough"
        for launch in ("first launch", "second launch"):
            run = subprocess.run([str(binary), "--headless", "--verbose", "--quit-after", "300"], cwd=work, env=env,
                                 capture_output=True, text=True, errors="replace", timeout=120)
            text = run.stdout + run.stderr
            bad = [line.strip() for line in text.splitlines()
                   if re.search(r"SCRIPT ERROR|Parse Error|^\s*ERROR:|SHADER ERROR", line)]
            r.check(run.returncode == 0 and "Completed load for: 'res://src/main/main.tscn'" in text and not bad,
                    f"{launch}: main.tscn loaded, no errors (exit {run.returncode})"
                    + "".join(f"\n         {line[:200]}" for line in bad[:6]))
            save = user / "saves/save.json"
            meta = re.search(r'"app_version":\s*"([^"]*)"', save.read_text("utf-8")) if save.is_file() else None
            r.check(meta is not None and meta.group(1) == project_version(),
                    f"{launch}: Session ran and saved, app version {meta.group(1) if meta else 'none, no save'}")
        extra = sorted(p.name for p in user.iterdir() if p.is_dir() and p.name not in ("saves", "logs")) if user.is_dir() else []
        r.check(not extra, "no QA folder in user://" + (f": {extra}" if extra else ""))
    finally:
        shutil.rmtree(work, ignore_errors=True)


def check_stripped(full: Path, small: Path, r: Report) -> None:
    a, b = read_pack(full), read_pack(small)
    group = re.search(r'^PHONE_GROUP = "([0-9a-f]{64})"$',
                      (ROOT / "tools/build/check_shader_bake.py").read_text("utf-8"), re.M).group(1)
    gone = sorted(set(a) - set(b))
    in_phone_group = {n.rsplit("/", 1)[1] for n in b if SCENE_CACHE + group in "/" + n}
    wrong = [n for n in gone if SCENE_CACHE not in "/" + n or group in n or n.rsplit("/", 1)[1] not in in_phone_group]
    r.check(bool(gone) and not wrong, f"left out {len(gone)} shader copies ({sum(len(a[n]) for n in gone) / 1048576:.1f} MiB), "
            f"each also in the iPhone's group" + (f"; wrong: {wrong[:4]}" if wrong else ""))
    changed = sorted(n for n in b if a.get(n) != b[n])
    r.check(not changed, f"the other {len(b)} files are the same bytes" + (f": {changed[:4]}" if changed else ""))


# Apple's required-reason APIs as the linker sees them, by privacy category (developer.apple.com/documentation/
# bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes, its two subpages, read 2026-12-26).
REASON_APIS = {
    "FileTimestamp": r"_(stat|fstat|lstat|fstatat|getattrlist|getattrlistbulk|fgetattrlist|getattrlistat)"
                     r"|_NSFile(Creation|Modification)Date|_NSURL(ContentModification|Creation)DateKey",
    "SystemBootTime": r"_mach_absolute_time",
    "DiskSpace": r"_(statfs|statvfs|fstatfs|fstatvfs)|_NSURLVolume(Available|Total)Capacity\w*|_NSFileSystem(Free)?Size",
    "UserDefaults": r"_OBJC_CLASS_\$_NSUserDefaults",
}
REASON_SELECTORS = {"ActiveKeyboards": {"activeInputModes"}, "SystemBootTime": {"systemUptime"}}
# What we declare: the engine reads times of files in the app's own folder and times its frames, and the notification
# plugin keeps its own settings. The engine also contains a free-space call. The game never makes it, but the call is
# in the binary and Apple wants a reason for it, and E174.1 (space before writing files) is the one that fits.
REASONS = {"FileTimestamp": ["C617.1"], "SystemBootTime": ["35F9.1"], "DiskSpace": ["E174.1"], "UserDefaults": ["CA92.1"]}
# A permission line is needed when the binary can ask for that permission, and wrong when it can't. The photo line covers
# the share sheet's Save Image, which leaves nothing in our binary to look for.
PERMISSIONS = {
    "NSMicrophoneUsageDescription": r"requestRecordPermission\w*:?",
    "NSCameraUsageDescription": r"_OBJC_CLASS_\$_AVCaptureDevice|requestAccessForMediaType:\w*:?",
    "NSPhotoLibraryUsageDescription": r"_OBJC_CLASS_\$_(PHPhotoLibrary|UIImagePickerController)",
    "NSLocationWhenInUseUsageDescription": r"_OBJC_CLASS_\$_CLLocationManager",
    "NSUserTrackingUsageDescription": r"_OBJC_CLASS_\$_ATTrackingManager",
}
ALWAYS = {"NSPhotoLibraryAddUsageDescription"}
MIN_IOS = "15.0"  # Godot 4.7.2's default. Its library and both plugins are built for 14.0 to 14.3.
UPLOAD_SDK = 26   # developer.apple.com/news/upcoming-requirements, read 2026-12-26: iOS 26 SDK or later since 2026-04-28


def tool(*cmd: str) -> str:
    return subprocess.run(cmd, capture_output=True, text=True, errors="replace", check=True, timeout=300).stdout


def check_archive(archive: Path, r: Report, app_id: str, build: str) -> None:
    info = plistlib.loads((archive / "Info.plist").read_bytes())
    props = info.get("ApplicationProperties", {})  # Organizer offers an upload only for an archive that has them
    r.check([props.get(k) for k in ("ApplicationPath", "CFBundleIdentifier", "CFBundleShortVersionString", "CFBundleVersion")]
            == ["Applications/Sourdough.app", app_id, project_version(), build],
            f"an app archive: {props.get('CFBundleIdentifier')} {props.get('CFBundleShortVersionString')} ({props.get('CFBundleVersion')})")
    inside = sorted(str(p.relative_to(archive / "Products")) for p in (archive / "Products").glob("*/*"))
    r.check(inside == ["Applications/Sourdough.app"], f"one app and nothing else in it: {', '.join(inside)}")
    app = archive / "Products/Applications/Sourdough.app"
    uuids = [set(re.findall(r"UUID: (\S+)", tool("xcrun", "dwarfdump", "--uuid", str(p))))
             for p in (app / "Sourdough", archive / "dSYMs/Sourdough.app.dSYM")]
    r.check(bool(uuids[0]) and uuids[0] == uuids[1], "the crash symbols (dSYM) belong to this binary")
    check_app(app, r, app_id, build)


def check_app(app: Path, r: Report, app_id: str, wanted_build: str) -> None:
    info = plistlib.loads((app / "Info.plist").read_bytes())
    binary = str(app / info["CFBundleExecutable"])
    symbols = set(tool("xcrun", "nm", "-u", binary).split())
    words = set(tool("xcrun", "strings", "-a", binary).splitlines())
    size = sum(f.stat().st_size for f in app.rglob("*") if f.is_file())
    print(f"APP {app.name}: {size / 1048576:.0f} MiB, binary {os.path.getsize(binary) / 1048576:.0f} MiB, "
          f"pack {(app / 'Sourdough.pck').stat().st_size / 1048576:.0f} MiB")

    version, build = info["CFBundleShortVersionString"], info["CFBundleVersion"]
    found = info["CFBundleIdentifier"]
    r.check(found == app_id, f"app id {found}, {'the store id' if found == STORE_ID else 'not the store id'} (wanted {app_id})")
    r.check(version == project_version() and build == wanted_build,
            f"version {version} (project.godot's), build {build} (wanted {wanted_build})")
    r.check(re.fullmatch(r"\d+(\.\d+){0,2}", version) is not None and re.fullmatch(r"\d+(\.\d+){0,2}", build) is not None,
            "both are one to three whole numbers")
    # Printed by Godot's debug template only: its --help text for a flag that release templates don't have.
    r.check(not any("--debug-collisions" in w for w in words), "the engine is Godot's release template")
    r.check(info["UIDeviceFamily"] == [1], f"iPhone only (UIDeviceFamily {info['UIDeviceFamily']})")
    archs = tool("xcrun", "lipo", "-archs", binary).split()
    minos = re.search(r"minos ([\d.]+)", tool("xcrun", "otool", "-l", binary)).group(1)
    r.check(archs == ["arm64"] and minos == MIN_IOS == info["MinimumOSVersion"], f"arm64, iOS {minos} or later")
    sdk = int(re.match(r"iphoneos(\d+)", info["DTSDKName"]).group(1))
    r.check(sdk >= UPLOAD_SDK, f"built with the iOS {sdk} SDK (uploads need {UPLOAD_SDK} or later)")
    r.check("UIApplicationSceneManifest" in info, "uses the scene life cycle, which apps built with a new SDK need to launch")
    r.check(info.get("ITSAppUsesNonExemptEncryption") is False, "ITSAppUsesNonExemptEncryption is false")

    texts = {k: v for k, v in info.items() if re.fullmatch(r"NS\w+UsageDescription", k)}
    blank = sorted(k for k, v in texts.items() if not str(v).strip())
    r.check(not blank, "no blank permission line" + (f": {blank}" if blank else ""))
    needed = ALWAYS | {k for k, p in PERMISSIONS.items() if any(re.fullmatch(p, w) for w in symbols | words)}
    r.check(set(texts) == needed, f"permission lines: {', '.join(sorted(texts))}"
            + ("" if set(texts) == needed else f" (the binary can ask for {', '.join(sorted(needed))})"))

    privacy = plistlib.loads((app / "PrivacyInfo.xcprivacy").read_bytes())
    r.check(privacy.get("NSPrivacyTracking") is False and not privacy.get("NSPrivacyTrackingDomains")
            and not privacy.get("NSPrivacyCollectedDataTypes"), "privacy manifest: no tracking and no collected data")
    declared = {t["NSPrivacyAccessedAPIType"].removeprefix("NSPrivacyAccessedAPICategory"): t["NSPrivacyAccessedAPITypeReasons"]
                for t in privacy.get("NSPrivacyAccessedAPITypes", [])}
    used = {c for c, p in REASON_APIS.items() if any(re.fullmatch(p, s) for s in symbols)}
    used |= {c for c, names in REASON_SELECTORS.items() if names & words}
    r.check(declared == REASONS and used == set(declared), "privacy manifest: " + ", ".join(
        f"{c} {'/'.join(v)}" for c, v in sorted(declared.items())) + (
        ", the same categories the binary uses" if used == set(declared) else f" (the binary uses {', '.join(sorted(used))})"))
    inside = sorted(p.name for p in app.glob("Frameworks/*"))
    r.check(not inside, "no embedded framework that needs its own manifest" + (f": {inside}" if inside else ""))

    catalog = json.loads(tool("xcrun", "--sdk", "iphoneos", "assetutil", "-I", str(app / "Assets.car")))
    icons = [e for e in catalog if e.get("AssetType") == "Icon Image"]
    r.check(any(e["PixelWidth"] == 1024 for e in icons) and all(e.get("Opaque") for e in icons),
            f"icon: {len(icons)} sizes up to 1024, all opaque")
    check_pack(app / "Sourdough.pck", r)


def export_pack(out: Path) -> bool:
    project = ROOT / "project.godot"
    before = project.read_bytes()
    try:
        for args in (["--import"], ["--export-pack", PRESET, str(out)]):
            run = subprocess.run([GODOT, "--headless", "--path", str(ROOT), *args], capture_output=True, text=True,
                                 errors="replace", timeout=600)
        if run.returncode != 0 or not out.is_file():
            print(f"FAIL export of {PRESET!r} (exit {run.returncode}): {run.stderr.strip()[-300:]}")
            return False
        return True
    finally:
        if project.read_bytes() != before:
            project.write_bytes(before)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("what", nargs="?", default="quick", choices=["quick", "pack", "boot", "stripped", "app", "archive"])
    ap.add_argument("paths", nargs="*", type=Path)
    ap.add_argument("--id", default=STORE_ID)
    ap.add_argument("--build", default=preset_option("application/version"))
    args = ap.parse_args()
    if len(args.paths) != {"quick": 0, "stripped": 2}.get(args.what, 1):
        ap.error(f"wrong number of paths for {args.what}")
    r = Report()
    try:
        if args.what == "quick":
            with tempfile.TemporaryDirectory(prefix="sourdough_release_") as tmp:
                pack = Path(tmp) / "Sourdough.pck"
                if not export_pack(pack):
                    return 2
                check_pack(pack, r)
                check_boot(pack, r)
        elif args.what == "pack":
            check_pack(args.paths[0], r)
        elif args.what == "boot":
            check_boot(args.paths[0], r)
        elif args.what == "stripped":
            check_stripped(args.paths[0], args.paths[1], r)
        elif args.what == "archive":
            check_archive(args.paths[0], r, args.id, args.build)
        else:
            check_app(args.paths[0], r, args.id, args.build)
    except (OSError, ValueError, KeyError, AttributeError, struct.error, subprocess.SubprocessError) as err:
        print(f"RELEASE_CHECK {args.what} ERROR {type(err).__name__}: {err}")
        return 2
    print(f"RELEASE_CHECK {args.what} {'FAIL' if r.failures else 'PASS'}"
          + (f": {len(r.failures)} failures" if r.failures else ""))
    return 1 if r.failures else 0


if __name__ == "__main__":
    sys.exit(main())
