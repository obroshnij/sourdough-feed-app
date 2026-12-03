#!/usr/bin/env python3
"""Check docs/store-listing.md, the App Store listing draft (prepared, never submitted, D-072).
Usage, from the repo root: python3 -I tools/i18n/check_store.py .   Exit 0 means clean.

- Field rows (`| Field | Text | Max |`, plain field name) and the ```text description block are
  within their limits. `**(sci)**` review marks are not counted.
- Keywords: ASCII, comma-separated with no spaces, no repeats, no word already in the name or subtitle.
- The whole file: no em dash. Shipped text (field rows and the description): no exclamation mark,
  none of the game's banned words (BANNED, read from check_copy.py so the two lists can't drift),
  and none of the store-only claims below.
The listing is never part of en.csv, so build_catalog.py doesn't read this file. Owner: narrative-designer.
"""
import ast
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
DOC = root / "docs/store-listing.md"
CHECKER = Path(__file__).resolve().parent / "check_copy.py"
FIELDS = {"Name": 30, "Subtitle": 30, "Promotional text": 170, "Keywords": 100}
DESCRIPTION_MAX = 4000
# Claims the listing must never make: it is a game, not a safety or baking course (D-072 brief).
STORE_BANNED = ["healthy", "health", "teaches", "learn to bake", "guarantee", "foolproof",
                "perfect starter", "free"]
ROW = re.compile(r"^\|\s*([A-Za-z][A-Za-z ]*?)\s*\|\s*(.*?)\s*\|\s*(\d+)\s*\|\s*$")


def banned_from_checker() -> list[str]:
    tree = ast.parse(CHECKER.read_text(encoding="utf-8"))
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(
                isinstance(t, ast.Name) and t.id == "BANNED" for t in node.targets):
            return list(ast.literal_eval(node.value))
    raise SystemExit("check_store.py: BANNED not found in check_copy.py")


errors: list[str] = []
text = DOC.read_text(encoding="utf-8")
lines = text.splitlines()
banned = banned_from_checker() + STORE_BANNED
shipped: list[tuple[str, str]] = []
found: dict[str, str] = {}

for i, line in enumerate(lines, 1):
    if "—" in line:
        errors.append(f"store-listing.md:{i}: em dash")
    m = ROW.match(line)
    if m and m.group(1) in FIELDS:
        field, val, mx = m.group(1), m.group(2).replace("**(sci)**", "").strip(), int(m.group(3))
        if mx != FIELDS[field]:
            errors.append(f"store-listing.md:{i}: {field} Max is {mx}, Apple's limit is {FIELDS[field]}")
        if len(val) > FIELDS[field]:
            errors.append(f"store-listing.md:{i}: {field} is {len(val)} > {FIELDS[field]}: {val}")
        if field in found:
            errors.append(f"store-listing.md:{i}: {field} appears twice")
        found[field] = val
        shipped.append((f"{field} (line {i})", val))

for field in FIELDS:
    if field not in found:
        errors.append(f"missing field row: {field}")

desc = re.search(r"^## 2\. Description\n.*?^```text\n(.*?)^```", text, re.S | re.M)
if desc is None:
    errors.append("missing the ```text description block under ## 2. Description")
    desc_text = ""
else:
    desc_text = desc.group(1).rstrip("\n")
    if len(desc_text) > DESCRIPTION_MAX:
        errors.append(f"description is {len(desc_text)} > {DESCRIPTION_MAX}")
    shipped.append(("Description", desc_text))

kw = found.get("Keywords", "")
if kw:
    if not kw.isascii():
        errors.append("keywords: not ASCII")
    if " ," in kw or ", " in kw:
        errors.append("keywords: a space next to a comma wastes characters")
    words = kw.split(",")
    if any(not w for w in words):
        errors.append("keywords: empty entry")
    if len(set(words)) != len(words):
        errors.append("keywords: repeated entry")
    in_title = set(re.findall(r"[a-z]+", (found.get("Name", "") + " " + found.get("Subtitle", "")).lower()))
    for w in words:
        if w.lower() in in_title:
            errors.append(f"keywords: '{w}' is already in the name or subtitle")

for where, val in shipped:
    low = val.lower()
    if "!" in val:
        errors.append(f"{where}: exclamation mark")
    for b in banned:
        if re.search(r"(?<![a-z])" + re.escape(b) + r"(?![a-z])", low):
            errors.append(f"{where}: banned '{b}'")

print(f"fields: {len(found)} of {len(FIELDS)}, "
      + ", ".join(f"{k} {len(v)}/{FIELDS[k]}" for k, v in found.items())
      + f"; description {len(desc_text)}/{DESCRIPTION_MAX}")
if errors:
    print(f"{len(errors)} problem(s):")
    for e in errors:
        print("  " + e)
    sys.exit(1)
print("OK: limits, keywords, em dashes, exclamation marks, banned words")
