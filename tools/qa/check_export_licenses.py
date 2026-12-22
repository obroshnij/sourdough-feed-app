#!/usr/bin/env python3
"""Checks that every license text and runtime data file ships, byte for byte, in the exported iOS data pack
(QA, AC-29.3; Phase 6A data files, AC-39.12).

Usage (from the repo root): python3 -I tools/qa/check_export_licenses.py [--preset="iOS (no shader baker)"]...

The Figtree and Fraunces OFL texts must ship in full (SIL OFL 1.1, condition 2), and so must the license of
any third-party code in the build. Godot exports only resources unless a preset's include_filter names other
files, so a .txt license is silently left out. This exports each preset with `--export-pack` into a temporary
folder (about 2 s, Mac) and searches the .pck for each license file's exact bytes. Godot stores pack files
uncompressed unless pack encryption is on, which these presets don't use.

Checked files: assets/fonts/*/OFL.txt, every LICENSE*, COPYING* or NOTICE* file under third_party/, and every
data/**/*.json (6D: data/feed_recipe.json, read with FileAccess on the first get_feed_recipe(); 6A's
data/feed_amounts.json went in wave 3, D-121). A missing data file doesn't crash: Session logs one push_error
and falls back to FeedRecipe.builtin(), so only this check sees it.
Default presets: "iOS" and "iOS (no shader baker)". GODOT overrides the engine path.
Exit 0 when every file is in every pack, 1 when one is missing, 2 when an export fails.
"""
import glob
import os
import subprocess
import sys
import tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")


def license_files():
    found = sorted(glob.glob(os.path.join(ROOT, "assets", "fonts", "*", "OFL.txt")))
    for pattern in ("LICENSE*", "COPYING*", "NOTICE*"):
        found += sorted(glob.glob(os.path.join(ROOT, "third_party", "**", pattern), recursive=True))
    return [f for f in found if os.path.isfile(f)]


def data_files():
    found = sorted(glob.glob(os.path.join(ROOT, "data", "**", "*.json"), recursive=True))
    return [f for f in found if os.path.isfile(f)]


def main(argv):
    presets = [a.split("=", 1)[1] for a in argv if a.startswith("--preset=")]
    if any(not a.startswith("--preset=") for a in argv):
        print(__doc__.strip().splitlines()[2])
        return 2
    presets = presets or ["iOS", "iOS (no shader baker)"]
    licenses = license_files()
    if not licenses:
        print("FAIL no license files found (expected assets/fonts/*/OFL.txt)")
        return 1
    data = data_files()
    files = licenses + data
    missing = 0
    with tempfile.TemporaryDirectory(prefix="qa_licenses_") as tmp:
        for i, preset in enumerate(presets):
            pck = os.path.join(tmp, "pack_%d.pck" % i)
            run = subprocess.run([GODOT, "--headless", "--path", ROOT, "--export-pack", preset, pck],
                                 capture_output=True, text=True, errors="replace")
            if run.returncode != 0 or not os.path.isfile(pck):
                print("FAIL export of preset %r (exit %d): %s" % (preset, run.returncode, run.stderr.strip()[-300:]))
                return 2
            with open(pck, "rb") as f:
                pack = f.read()
            for path in files:
                with open(path, "rb") as f:
                    text = f.read()
                rel = os.path.relpath(path, ROOT)
                if pack.find(text) >= 0:
                    print("PASS %s: %s (%d bytes) ships in full" % (preset, rel, len(text)))
                else:
                    print("FAIL %s: %s (%d bytes) is not in the pack" % (preset, rel, len(text)))
                    missing += 1
    print("RESULT: %s (%d license files, %d data files, %d presets, %d missing)" % (
        "PASS" if missing == 0 else "FAIL", len(licenses), len(data), len(presets), missing))
    return 0 if missing == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
