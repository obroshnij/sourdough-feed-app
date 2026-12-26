#!/usr/bin/env python3
"""Check docs/store-listing.md, the App Store listing draft, and the pages in docs/store/ (D-072, D-139).
Usage, from the repo root: python3 -I tools/i18n/check_store.py .   Exit 0 means clean.

- Field rows (`| Field | Text | Max |`, plain field name) and the ```text description block are
  within their limits. `**(sci)**` review marks are not counted.
- Keywords: ASCII, comma-separated with no spaces, no repeats, no word already in the name or subtitle.
- The What's New ```text block (4,000 at most) and the captions of the screenshot and video tables
  (7.1 and 7.2: headline at most 30, small line at most 40).
- docs/store/*.md: the index, privacy and support pages. Every relative link and #anchor must resolve,
  and the index must link to the other two.
- The contact email (D-146) is on support.md only, once, as a mailto link. No email address in the listing
  or the other pages, and that address in no other file of the repo. Errors never print the address.
- All of these files: no em dash. Shipped text (fields, description, What's New, captions, the pages):
  no exclamation mark, none of the game's banned words (BANNED, read from check_copy.py so the two
  lists can't drift), and none of the store-only claims below. "free" is banned because Apple bars
  price words from names, subtitles, screenshots and previews (guideline 2.3.7).
The listing is never part of en.csv, so build_catalog.py doesn't read this file. Owner: narrative-designer.
"""
import ast
import os
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
DOC = root / "docs/store-listing.md"
CHECKER = Path(__file__).resolve().parent / "check_copy.py"
FIELDS = {"Name": 30, "Subtitle": 30, "Promotional text": 170, "Keywords": 100}
DESCRIPTION_MAX = 4000
WHATS_NEW_MAX = 4000
HEADLINE_MAX = 30
SMALL_LINE_MAX = 40
PAGES = ["index.md", "privacy-policy.md", "support.md"]
CONTACT_PAGE = "support.md"
EMAIL = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+")
SKIP_DIRS = {".git", ".godot", "build", "worktrees", "__pycache__"}
SCAN_MAX_BYTES = 2_000_000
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

news = re.search(r"^## 6\. What's New.*?^```text\n(.*?)^```", text, re.S | re.M)
if news is None:
    errors.append("missing the ```text block under ## 6. What's New")
else:
    if len(news.group(1)) > WHATS_NEW_MAX:
        errors.append(f"What's New is {len(news.group(1))} > {WHATS_NEW_MAX}")
    shipped.append(("What's New", news.group(1)))

captions = 0
for part, small_col in (("7.1", None), ("7.2", 2)):
    sec = re.search(r"^### " + re.escape(part) + r" .*?\n(.*?)(?=^##|\Z)", text, re.S | re.M)
    rows = re.findall(r"^\|\s*\d+\s*\|.*\|\s*$", sec.group(1), re.M) if sec else []
    if not rows:
        errors.append(f"missing the caption table in {part}")
    for row in rows:
        cells = [c.strip() for c in row.strip().strip("|").split("|")]
        captions += 1
        for col, mx in ((1, HEADLINE_MAX), (small_col, SMALL_LINE_MAX)):
            if col is None or not cells[col]:
                continue
            shipped.append((f"caption {part} #{cells[0]}", cells[col]))
            if len(cells[col]) > mx:
                errors.append(f"caption {part} #{cells[0]} is {len(cells[col])} > {mx}: {cells[col]}")


def anchors(md: str) -> set[str]:
    heads = re.findall(r"^#+ (.+?)\s*$", md, re.M)
    return {re.sub(r"[^\w\- ]", "", h.lower()).replace(" ", "-") for h in heads}


pages = {name: root / "docs/store" / name for name in PAGES}
for name, path in pages.items():
    if not path.exists():
        errors.append(f"missing docs/store/{name}")
        continue
    body = path.read_text(encoding="utf-8")
    shipped.append((f"store/{name}", body))
    for i, line in enumerate(body.splitlines(), 1):
        if "—" in line:
            errors.append(f"store/{name}:{i}: em dash")
    for target in re.findall(r"\]\(([^)]+)\)", body):
        if target.startswith("https://") or (name == CONTACT_PAGE and target.startswith("mailto:")):
            continue
        file, _, anchor = target.partition("#")
        dest = path.parent / file if file else path
        if not dest.exists():
            errors.append(f"store/{name}: broken link {target}")
        elif anchor and anchor not in anchors(dest.read_text(encoding="utf-8")):
            errors.append(f"store/{name}: no heading for {target}")

index = pages["index.md"]
if index.exists():
    for name in PAGES[1:]:
        if f"]({name})" not in index.read_text(encoding="utf-8"):
            errors.append(f"store/index.md: no link to {name}")

# The contact address: one mailto link on the support page, and nowhere else in the repo.
contact = pages[CONTACT_PAGE].read_text(encoding="utf-8") if pages[CONTACT_PAGE].exists() else ""
mailtos = re.findall(r"\[([^\]]+)\]\(mailto:([^)]+)\)", contact)
if len(mailtos) != 1 or mailtos[0][0] != mailtos[0][1] or len({a.lower() for a in EMAIL.findall(contact)}) != 1:
    errors.append(f"store/{CONTACT_PAGE}: needs exactly one contact address, as a mailto link that shows it")
for name, path in [("store-listing.md", DOC)] + [(f"store/{n}", p) for n, p in pages.items() if n != CONTACT_PAGE]:
    if path.exists() and EMAIL.search(path.read_text(encoding="utf-8")):
        errors.append(f"{name}: an email address. It goes on store/{CONTACT_PAGE} only (D-146)")
scanned = 0
for folder, dirs, files in os.walk(root):
    dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
    for f in files:
        path = Path(folder) / f
        if path == pages[CONTACT_PAGE] or path.is_symlink() or path.stat().st_size > SCAN_MAX_BYTES:
            continue
        scanned += 1
        body_low = path.read_bytes().lower()
        if any(address.lower().encode() in body_low for _shown, address in mailtos):
            errors.append(f"{path.relative_to(root)}: holds the contact address. It goes on store/{CONTACT_PAGE} only (D-146)")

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
        if len(w) < 3:
            errors.append(f"keywords: '{w}' is not longer than 2 characters")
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
      + f"; description {len(desc_text)}/{DESCRIPTION_MAX}; captions {captions}; pages {len(pages)}")
if errors:
    print(f"{len(errors)} problem(s):")
    for e in errors:
        print("  " + e)
    sys.exit(1)
print(f"OK: limits, keywords, captions, page links, contact address ({scanned} other files scanned), em dashes, "
      "exclamation marks, banned words")
