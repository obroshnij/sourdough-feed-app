#!/usr/bin/env python3
"""Checks a save folder the way SaveStore.load_latest() reads it, without Godot (QA, Phase 5).

Usage: python3 -I tools/qa/save_file_check.py <folder> [--count-key=meta.save_count] [--json]

For each of save.json, save.tmp and save.prev (the load order) it decodes like SaveCodec.decode():
line 1 is a JSON header with bytes, format, sha256 and version; the rest is the payload, which must be
exactly `bytes` long, start with "{", match the sha256 and parse as a JSON object.

Prints one line per file and a verdict:
  WINNER <file> count=<n> bad_ahead=<k>
`bad_ahead` counts files that exist but fail ahead of the winner in the load order: the app would
quarantine them. After a kill mid-save it must be 0 (SAVE-21, MAN-P5.4). Exit 0 when a file wins
and nothing bad is ahead of it, 1 otherwise, 2 on a usage error.

The app's own validator (from_dict) is not run here: this checks the file layer only.
"""
import hashlib
import json
import os
import sys

FORMAT = "sourdough.save"
CURRENT_VERSION = 1
LOAD_ORDER = ["save.json", "save.tmp", "save.prev"]


def decode(data):
    """Returns (ok, reason, payload)."""
    nl = data.find(b"\n")
    if nl <= 0 or data[:1] != b"{":
        return False, "no_header" if nl <= 0 else "bad_header", None
    try:
        header = json.loads(data[:nl].decode("utf-8"))
    except (UnicodeDecodeError, ValueError):
        return False, "bad_header", None
    if not isinstance(header, dict) or "format" not in header:
        return False, "bad_header", None
    try:
        fmt, version, length, sha = header["format"], int(header["version"]), int(header["bytes"]), header["sha256"]
    except (KeyError, TypeError, ValueError):
        return False, "bad_header", None
    if fmt != FORMAT:
        return False, "format", None
    if version > CURRENT_VERSION or version < 1:
        return False, "too_new" if version > CURRENT_VERSION else "bad_header", None
    body = data[nl + 1:]
    if len(body) != length or not body or body[:1] != b"{":
        return False, "length", None
    if hashlib.sha256(body).hexdigest() != sha:
        return False, "checksum", None
    try:
        payload = json.loads(body.decode("utf-8"))
    except (UnicodeDecodeError, ValueError):
        return False, "json", None
    if not isinstance(payload, dict) or not payload:
        return False, "json", None
    return True, "ok", payload


def lookup(payload, dotted):
    cur = payload
    for part in dotted.split("."):
        if not isinstance(cur, dict) or part not in cur:
            return None
        cur = cur[part]
    try:
        return int(float(cur))
    except (TypeError, ValueError):
        return None


def check(folder, count_key):
    files = []
    winner = None
    bad_ahead = 0
    for name in LOAD_ORDER:
        path = os.path.join(folder, name)
        if not os.path.isfile(path):
            files.append({"file": name, "exists": False})
            continue
        with open(path, "rb") as f:
            data = f.read()
        ok, reason, payload = decode(data)
        entry = {"file": name, "exists": True, "bytes": len(data), "ok": ok, "reason": reason,
                 "count": lookup(payload, count_key) if ok else None}
        files.append(entry)
        if ok and winner is None:
            winner = entry
        elif not ok and winner is None:
            bad_ahead += 1
    return {"folder": folder, "files": files, "winner": winner, "bad_ahead": bad_ahead}


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    count_key = "meta.save_count"
    as_json = False
    for a in argv:
        if a.startswith("--count-key="):
            count_key = a.split("=", 1)[1]
        elif a == "--json":
            as_json = True
        elif a.startswith("--"):
            print("ERROR: unknown option %s" % a)
            return 2
    if len(args) != 1 or not os.path.isdir(args[0]):
        print(__doc__.strip().splitlines()[2])
        return 2
    result = check(args[0], count_key)
    if as_json:
        print(json.dumps(result, sort_keys=True))
    else:
        for e in result["files"]:
            if not e["exists"]:
                print("  %-9s absent" % e["file"])
            else:
                print("  %-9s %7d bytes  %-9s count=%s" % (e["file"], e["bytes"], e["reason"], e["count"]))
        w = result["winner"]
        print("WINNER %s count=%s bad_ahead=%d" % (w["file"] if w else "none", w["count"] if w else "none",
                                                  result["bad_ahead"]))
    return 0 if result["winner"] and result["bad_ahead"] == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
