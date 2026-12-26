#!/usr/bin/env python3
"""Copy check for Sourdough: the narrative docs' string tables and the code tracks'
src/i18n/pending_*.csv placeholder rows. Usage: check_copy.py <repo_root>"""
import csv
import re
import struct
import sys
from pathlib import Path

root = Path(sys.argv[1])
DOCS = ["docs/narrative.md", "docs/events-catalog.md", "docs/game-copy.md"]
PENDING_GLOB = "src/i18n/pending_*.csv"
CATALOG = "src/i18n/en.csv"

WORST = {
    "name": 16, "window": 18, "time": 8, "hours": 2, "days": 2,
    "start_date": 12, "end_date": 12, "grams": 3, "ratio": 11, "flour": 11,
    "smell": 19, "note": 19, "temp": 2, "word": 12, "hint": 28,
    "version": 16,
    # Phase 6 (D-086, D-087): feed amounts in grams, and the info line's day count
    "keep_g": 3, "flour_g": 3, "water_g": 3, "day": 4, "place": 12,
    # D-091: the formatted temperature with its trend (icon counted as 1)
    "temp_text": 20, "trend": 14,
    # Phase 6C: the hand feed's step counter (8 steps at most)
    "n": 1, "total": 1,
    # Phase 6D (D-115, D-116): free ratios ("1 : <0.1 : <0.1" spaced, "1:<0.1:<0.1" in the journal),
    # a percent up to the 10,000% hydration guard, and a four-flour share list
    "ratio_text": 15, "pct": 5, "flours": 52,
}
BANNED = [
    "safe", "safely", "probably fine", "should be ok", "scrape", "scraping", "salvage",
    "save some", "just a little mold", "starving", "dying", "dead", "killed",
    "poor thing", "toxic", "poison", "danger", "tummy", "yummy", "nom", "wittle",
    "baby", "bestie", "vibes", "oopsie", "uh oh", "you forgot", "you neglected",
    "finally", "missed you", "daily streak", "gut", "probiotic", "immune", "cure",
    "health benefit",
]
# qa-engineer LINT-06 lists, mapped to our real key prefixes
QA_SAFETY_PREFIX = re.compile(
    r"^(STATUS_MOLDY|STATUS_UNHEALTHY|SMELL_MUSTY|SMELL_MOLDY|INSPECT_\w*_MOLDY|"
    r"INSPECT_\w*_UNHEALTHY|INSPECT_SURFACE_HOOCH_DARK|EVENT_WARNING_SIGNS|EVENT_MOLD_FOUND|"
    r"MOLD_|MEMORIAL_|NOTIF_WARNING|REASON_MOLDY|REASON_NOT_MOLDY|SHARE_REASON_MOLD)")
QA_SAFETY_BAD = ["safe to", "still good", "scrape", "skim off", "just remove", "fine to use",
                 "fine to eat", "ok to eat", "okay to eat"]
QA_HUNGER_PREFIX = re.compile(
    r"^(STATUS_HUNGRY|STATUS_DORMANT_STARVED|SMELL_ACETONE|SMELL_ALCOHOL|SMELL_STRONGLY_ACIDIC|"
    r"EVENT_HOOCH_FORMING|EVENT_HUNGRY_AGAIN|EVENT_FIRST_ACETONE|INSPECT_SURFACE_HOOCH|"
    r"INSPECT_\w*_HUNGRY|FEED_HOOCH|GLOSS_HOOCH)")
QA_HUNGER_BAD = ["danger", "unsafe", "toxic", "sick", "poison", "throw it out", "throw away"]
QA_ANY_BAD = ["probiotic", "gut health", "health benefit", "cure"]
# Phase 6D (sourdough-scientist, sci-6d): a dry crumb is a starving starter, never a pause or storage
DRY_PREFIX = re.compile(
    r"^(STATUS_DORMANT_DRY|SMELL_DRY|INSPECT_\w*CRUMB\w*|INSPECT_SURFACE_CRUMBLY|INSPECT_\w*_DORMANT_MEAN_DRY|"
    r"COUNTER_NOTE_DRY|FEED_EXPECT_DRY)")
DRY_BAD = re.compile(r"(?<![a-z])(rest|rests|resting|paus\w*|sav(e|ed|es|ing)|stor(e|ed|es|ing|age)|preserv\w*|"
                     r"keeps|hibernat\w*|fine|wait\w*|ruin\w*|for now)(?![a-z])")
# a runny starter is never wrong, and its liquid is hooch only when the hooch readout says so
WATERY_PREFIX = re.compile(r"^(INSPECT_CONSISTENCY_WATERY|COUNTER_NOTE_RUNNY|FEED_EXPECT_RUNNY)")
WATERY_BAD = ["wrong", "broken", "sick", "weak", "drain", "pour off", "pour the water"]
# the usual-range words, the limits and what to expect: information, never a grade (mechanics §16.5)
RANGE_PREFIX = re.compile(r"^(COUNTER_NOTE_|FEED_EXPECT_|FEED_COMPARE_)")
RANGE_BAD = re.compile(r"(?<![a-z])(wrong|mistake\w*|error\w*|incorrect|should|bad|too much|too little|"
                       r"better|worse|best|ideal)(?![a-z])")
# moldy messages that must say "discard" (titles, words, observations, buttons are always shown beside one)
MUST_DISCARD = re.compile(r"^(STATUS_MOLDY_(HINT|TAP)|SMELL_MOLDY_BODY|INSPECT_\w*MOLDY\w*_MEAN|"
                          r"MOLD_SHEET_BODY\w*|MOLD_FEED_BLOCKED|REASON_MOLDY_LOCKED|EVENT_MOLD_FOUND_JOURNAL_BODY|"
                          r"SHARE_REASON_MOLD)$")
# Phase 8 (D-128). The share card and every share line (sci-p8, mechanics §17.2): a record of care,
# never a ranking or a safety or health claim. "Doubled" is banned outright: the card uses none.
# "Seasoned" too (sci-p8's review, 2026-12-22): the card shows the seasoned stage as "Mature" (game-copy §3.9.2).
SHARE_PREFIX = re.compile(r"^(CARD_|SHARE_|NOTIF_SHARE_|FLOUR_SHORT_)")
SHARE_BAD = re.compile(r"(?<![a-z])(health\w*|ready to (bake|eat|use)|older|oldest|aged|immortal|doubl\w*|"
                       r"seasoned|ph|best|better|perfect\w*)(?![a-z])")
# the share reminder and its offer: an invitation, never guilt, hunger, streaks or counts (mechanics §17.3)
NUDGE_PREFIX = re.compile(r"^(NOTIF_SHARE_|SHARE_OFFER_)")
NUDGE_BAD = re.compile(r"(?<![a-z])(forget\w*|forgot\w*|miss(es|ed|ing)?|streak\w*|hungry|hunger|lonely|"
                       r"neglect\w*|waiting|in a row|haven't|been a while|come back|mold\w*|warning\w*)(?![a-z])")
# the spill (sci-p8, mechanics §17.4): a mess to wipe, never a disaster, never scooped back or eaten
SPILL_PREFIX = re.compile(r"^(EVENT_ROSE_OVER_TOP|JOURNAL_LOG_SPILL|COUNTER_NOTE_ROOM|COUNTER_NOTE_FULL|RESULT_SPILL)")
SPILL_BAD = re.compile(r"(?<![a-z])(explo\w*|burst\w*|pop(s|ped|ping)?|crack\w*|ruin\w*|scoop\w*|"
                       r"tast(e|ed|es|ing)|eat(s|en|ing)?|overflow\w*|use it|disaster\w*)(?![a-z])")
# start over (mechanics §17.5): a choice, never guilt, failure, or a hint that the old starter was unsafe
START_PREFIX = re.compile(r"^(START_OVER_|SETTINGS_START_OVER|MEMORIAL_CAUSE_RETIRED)")
START_BAD = re.compile(r"(?<![a-z])(abandon\w*|unsafe|give up|gave up|giving up|fail\w*|guilt\w*|sorry|"
                       r"spoil\w*|contaminat\w*|ruin\w*|throw (it )?(away|out)|gone (bad|off)|deserv\w*|sad)(?![a-z])")

# Phase 6D (ux §25.7, QA-P6-46): slots measured in points, not characters. Each rule is
# (key pattern, font size in pt, line width in pt, most lines). The width is the slot's inner
# width on the SE (311 pt) less ux's 4 pt margin (ux §11.1's hint rule). Widths come from the
# shipped font's own advance widths (hmtx, no kerning): they match ux's Godot TextServer
# measurements at wght 400 within 1% (COUNTER_NOTE_DRY_TAP 579 pt here, 576 pt in Godot).
FONT = "assets/fonts/figtree/Figtree-Variable.ttf"
WRAP_RULES = [(re.compile(r"^COUNTER_NOTE_\w+_TAP$"), 16, 307, 2),
              (re.compile(r"^PRIVACY_BODY_7$"), 16, 307, 2)]  # the address on a line of its own


def font_metrics(path: Path) -> tuple[dict[int, int], list[int], int]:
    """cmap (format 4), advance widths and units per em from a TrueType file."""
    data = path.read_bytes()
    tables = {}
    for i in range(struct.unpack(">H", data[4:6])[0]):
        tag, _cs, off, ln = struct.unpack(">4sIII", data[12 + 16 * i:28 + 16 * i])
        tables[tag.decode("latin-1")] = data[off:off + ln]
    upem = struct.unpack(">H", tables["head"][18:20])[0]
    n_hm = struct.unpack(">H", tables["hhea"][34:36])[0]
    adv = [struct.unpack(">H", tables["hmtx"][4 * i:4 * i + 2])[0] for i in range(n_hm)]
    cm, cmap = tables["cmap"], {}
    for i in range(struct.unpack(">H", cm[2:4])[0]):
        _pid, _eid, so = struct.unpack(">HHI", cm[4 + 8 * i:12 + 8 * i])
        sub = cm[so:]
        if struct.unpack(">H", sub[:2])[0] != 4:
            continue
        seg = struct.unpack(">H", sub[6:8])[0] // 2
        ends = struct.unpack(f">{seg}H", sub[14:14 + 2 * seg])
        starts = struct.unpack(f">{seg}H", sub[16 + 2 * seg:16 + 4 * seg])
        deltas = struct.unpack(f">{seg}h", sub[16 + 4 * seg:16 + 6 * seg])
        ro = 16 + 6 * seg
        roffs = struct.unpack(f">{seg}H", sub[ro:ro + 2 * seg])
        for k in range(seg):
            for c in range(starts[k], ends[k] + 1):
                if c == 0xFFFF:
                    continue
                if roffs[k] == 0:
                    g = (c + deltas[k]) & 0xFFFF
                else:
                    gi = ro + 2 * k + roffs[k] + 2 * (c - starts[k])
                    g = struct.unpack(">H", sub[gi:gi + 2])[0]
                    g = (g + deltas[k]) & 0xFFFF if g else 0
                cmap.setdefault(c, g)
    return cmap, adv, upem


def wrapped_lines(text: str, size: float, width: float) -> int:
    """Lines a greedy word wrap needs at `width` pt, as a Label with autowrap breaks them."""
    cmap, adv, upem = METRICS

    def w(t: str) -> float:
        return sum(adv[min(cmap.get(ord(ch), 0), len(adv) - 1)] for ch in t) * size / upem

    lines, cur, space = 1, 0.0, w(" ")
    for word in text.split(" "):
        ww = w(word)
        if cur == 0.0:
            cur = ww
        elif cur + space + ww <= width:
            cur += space + ww
        else:
            lines, cur = lines + 1, ww
        while cur > width:  # a word wider than the line breaks mid-word
            lines, cur = lines + 1, cur - width
    return lines


METRICS = font_metrics(root / FONT) if (root / FONT).exists() else None

ROW = re.compile(r"^\|\s*`([^`]+)`\s*\|\s*(.*?)\s*\|\s*(\d+)\s*\|\s*$")
# Phase 8 (D-128, rule 3's second exception): strings iOS shows itself, from the app's Info.plist. They
# can't go through tr(), so they never reach en.csv. Their rows have a 4th column, where they ship (a
# backticked path), which keeps them out of ROW and out of build_catalog.py.
OS_ROW = re.compile(r"^\|\s*`(NS\w+UsageDescription)`\s*\|\s*(.*?)\s*\|\s*(\d+)\s*\|\s*`([^`]+)`.*\|\s*$")
PLACEHOLDER = re.compile(r"\{(\w+)\}")
errors, rows, seen = [], [], {}


def lint(where: str, key: str, val: str) -> None:
    """Key format, placeholders, banned words and the safety lists. Shared by doc rows
    and pending CSV rows. Length is checked only for doc rows, which carry a Max."""
    if not re.fullmatch(r"[A-Z][A-Z0-9_]*", key):
        errors.append(f"{where}: bad key {key}")
    for ph in PLACEHOLDER.findall(val):
        if ph not in WORST:
            errors.append(f"{where}: unknown placeholder {{{ph}}} in {key}")
    low = val.lower()
    for b in BANNED:
        if re.search(r"(?<![a-z])" + re.escape(b) + r"(?![a-z])", low):
            errors.append(f"{where}: banned '{b}' in {key}")
    if "!" in val and not key.startswith(("MILESTONE_", "ACH_")):
        errors.append(f"{where}: exclamation mark in {key}")
    if QA_SAFETY_PREFIX.match(key):
        for b in QA_SAFETY_BAD:
            if b in low:
                errors.append(f"{where}: QA safety lint '{b}' in {key}")
    if QA_HUNGER_PREFIX.match(key):
        for b in QA_HUNGER_BAD:
            if b in low:
                errors.append(f"{where}: QA hunger lint '{b}' in {key}")
    for b in QA_ANY_BAD:
        if b in low:
            errors.append(f"{where}: QA any lint '{b}' in {key}")
    if DRY_PREFIX.match(key):
        for mm in DRY_BAD.finditer(low):
            errors.append(f"{where}: dry crumb lint '{mm.group(0)}' in {key}")
    if WATERY_PREFIX.match(key):
        for b in WATERY_BAD:
            if b in low:
                errors.append(f"{where}: watery lint '{b}' in {key}")
    if RANGE_PREFIX.match(key):
        for mm in RANGE_BAD.finditer(low):
            errors.append(f"{where}: usual-range lint '{mm.group(0)}' in {key}")
    for rx, size, width, most in WRAP_RULES:
        if rx.match(key):
            if METRICS is None:
                errors.append(f"{where}: {FONT} is missing, so {key} can't be measured")
                continue
            shown = PLACEHOLDER.sub(lambda mm: "X" * WORST.get(mm.group(1), 10), val)
            shown = shown.replace("'", "\u2019").replace('"', "\u201d")
            n = wrapped_lines(shown, size, width)
            if n > most:
                errors.append(f"{where}: {key} wraps to {n} lines at {width} pt ({size} pt Figtree), "
                              f"most {most}: {val}")
    for rx, bad, name in [(SHARE_PREFIX, SHARE_BAD, "share"), (NUDGE_PREFIX, NUDGE_BAD, "nudge"),
                          (SPILL_PREFIX, SPILL_BAD, "spill"), (START_PREFIX, START_BAD, "start over")]:
        if rx.match(key):
            for mm in bad.finditer(low):
                errors.append(f"{where}: {name} lint '{mm.group(0)}' in {key}")
    if MUST_DISCARD.match(key) and "discard" not in low:
        errors.append(f"{where}: moldy message {key} lacks 'discard'")


for d in DOCS:
    text = (root / d).read_text(encoding="utf-8")
    for i, line in enumerate(text.splitlines(), 1):
        if "—" in line:
            errors.append(f"{d}:{i}: em dash")
        m = ROW.match(line)
        if not m:
            continue
        key, val, mx = m.group(1), m.group(2), int(m.group(3))
        val = val.replace("**(sci)**", "").strip()
        rows.append((d, i, key, val, mx))
        if key in seen:
            errors.append(f"{d}:{i}: duplicate key {key} (also {seen[key]})")
        seen[key] = f"{d}:{i}"
        lint(f"{d}:{i}", key, val)
        worst = PLACEHOLDER.sub(lambda mm: "X" * WORST.get(mm.group(1), 10), val)
        if len(worst) > mx:
            errors.append(f"{d}:{i}: {key} is {len(worst)} > {mx} (worst case): {val}")

# OS-shown strings: the same word lint as any line, plus what a plist value can't hold. Once the
# file they ship in exists, its line must hold exactly the doc's text.
os_rows, os_notes = [], []
for d in DOCS:
    for i, line in enumerate((root / d).read_text(encoding="utf-8").splitlines(), 1):
        m = OS_ROW.match(line)
        if not m:
            continue
        key, val, mx, ships = m.group(1), m.group(2), int(m.group(3)), m.group(4)
        where = f"{d}:{i}"
        os_rows.append((d, i, key, val, mx, ships))
        if key in seen:
            errors.append(f"{where}: duplicate key {key} (also {seen[key]})")
        seen[key] = where
        if len(val) > mx:
            errors.append(f"{where}: {key} is {len(val)} > {mx}: {val}")
        if PLACEHOLDER.search(val) or "{" in val or "}" in val:
            errors.append(f"{where}: {key} is shown by iOS and can't hold a placeholder or brace")
        if '"' in val or "\\" in val or "\u201c" in val or "\u201d" in val:
            errors.append(f"{where}: {key} can't hold a double quote or backslash (plist value)")
        if "!" in val:
            errors.append(f"{where}: exclamation mark in {key}")
        low = val.lower()
        for b in BANNED:
            if re.search(r"(?<![a-z])" + re.escape(b) + r"(?![a-z])", low):
                errors.append(f"{where}: banned '{b}' in {key}")
        for b in QA_ANY_BAD:
            if b in low:
                errors.append(f"{where}: QA any lint '{b}' in {key}")
        target = root / ships
        if not target.exists():
            os_notes.append(f"{key}: {ships} not there yet, so the shipped text isn't compared")
            continue
        found = []
        # In export_presets.cfg the line has Godot's option name, the row's second code span, not the plist key.
        opt = re.search(r"`export_presets\.cfg`,\s*`([\w/]+)`", line)
        name = opt.group(1) if opt else key
        for j, sl in enumerate(target.read_text(encoding="utf-8").splitlines(), 1):
            sm = re.match(r"^\s*" + re.escape(name) + r"(?::(\w+))?\s*=\s*\"(.*)\"\s*$", sl)
            if sm:
                found.append((j, sm.group(1), sm.group(2)))
        if not found and opt:
            os_notes.append(f"{key}: no {name} in {ships} yet, so the shipped text isn't compared")
        elif not found:
            errors.append(f"{ships}: no {key} line, but {where} says it ships there")
        for j, typ, shipped in found:
            if typ not in (None, "string"):
                errors.append(f"{ships}:{j}: {key} must be a plain string (got :{typ})")
            if shipped != val:
                errors.append(f"{ships}:{j}: {key} differs from {where}: {shipped!r} != {val!r}")

keys = set(seen)
DESCS = ["wet_flour", "mildly_fruity", "fresh_yeasty", "yogurt", "pleasantly_tangy",
         "strongly_acidic", "alcohol", "acetone", "cheesy", "musty"]
for dsc in DESCS:
    for part in ["TITLE", "NOTE", "MEANING", "1", "2", "3"]:
        k = f"SMELL_{dsc.upper()}_{part}"
        if k not in keys:
            errors.append(f"missing {k}")
STATES = ["freshly_fed", "developing", "active", "near_peak", "at_peak", "collapsing", "hungry",
          "dormant_cold", "dormant_starved", "dormant_dry", "recovering", "unhealthy", "moldy"]
for st in STATES:
    for part in ["WORD", "HINT", "TAP"]:
        k = f"STATUS_{st.upper()}_{part}"
        if k not in keys:
            errors.append(f"missing {k}")
# P0 inspection coverage: every kind x state has OBS and MEAN (or the shared moldy / dormant split)
for kind in ["BUBBLES", "HEIGHT", "SURFACE", "CONSISTENCY"]:
    for st in ["FRESHLY_FED", "DEVELOPING", "ACTIVE", "NEAR_PEAK", "AT_PEAK", "COLLAPSING",
               "HUNGRY", "DORMANT", "UNHEALTHY"]:  # recovering reuses rise_phase lines
        obs = [k for k in keys if k.startswith(f"INSPECT_{kind}_{st}_") and "_OBS" in k]
        mean = [k for k in keys if k.startswith(f"INSPECT_{kind}_{st}_") and "_MEAN" in k]
        if not obs or not mean:
            errors.append(f"missing inspect {kind} {st} (obs={len(obs)}, mean={len(mean)})")
if "INSPECT_RECOVERING_MEAN" not in keys:
    errors.append("missing INSPECT_RECOVERING_MEAN")
# deterministic smell rule covers every variant within 300 feeds (qa AC-07.2)
for idx, dsc in enumerate(DESCS):
    got = {1 + (fc + idx) % 3 for fc in range(300)}
    if got != {1, 2, 3}:
        errors.append(f"variant rule misses variants for {dsc}: {got}")
    # no repeat on consecutive cycles
    if any((1 + (fc + idx) % 3) == (1 + (fc + 1 + idx) % 3) for fc in range(300)):
        errors.append(f"variant rule repeats back-to-back for {dsc}")

# Pending CSVs (architecture §10): the code tracks' placeholder rows. Same word and safety
# lint as the docs, no length check (no Max). A key must not be in the catalog (the docs,
# or the en.csv on disk) or in two pending files: keys are unique across all CSVs (LINT-11).
catalog_where = dict(seen)
cat_path = root / CATALOG
if cat_path.exists():
    with cat_path.open(newline="", encoding="utf-8") as f:
        for r in list(csv.reader(f))[1:]:
            if r and r[0] not in catalog_where:
                catalog_where[r[0]] = CATALOG
pending_where, by_pending = {}, {}
for p in sorted(root.glob(PENDING_GLOB)):
    rel = p.relative_to(root).as_posix()
    with p.open(newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        header = next(reader, None)
        if header != ["keys", "en"]:
            errors.append(f"{rel}:1: header must be keys,en (got {header})")
            continue
        by_pending[rel] = 0
        for r in reader:
            where = f"{rel}:{reader.line_num}"
            if not r or r == [""]:
                continue
            if len(r) != 2:
                errors.append(f"{where}: expected 2 columns (keys,en), got {len(r)}")
                continue
            key, val = r
            by_pending[rel] += 1
            if key in catalog_where:
                errors.append(f"{where}: {key} is also in the catalog ({catalog_where[key]}). "
                              f"Delete the pending row")
            if key in pending_where:
                errors.append(f"{where}: duplicate key {key} (also {pending_where[key]})")
            pending_where[key] = where
            if "—" in val:
                errors.append(f"{where}: em dash in {key}")
            lint(where, key, val)

by_doc = {}
for d, *_ in rows:
    by_doc[d] = by_doc.get(d, 0) + 1
print("strings:", len(rows), by_doc)
print("pending:", sum(by_pending.values()), by_pending)
print("os strings:", len(os_rows), [r[2] for r in os_rows])
for n in os_notes:
    print("  note: " + n)
if errors:
    print(f"{len(errors)} problem(s):")
    for e in errors:
        print("  " + e)
    sys.exit(1)
print("OK: lengths, line wraps, keys, em dashes, banned words, QA lint lists, Phase 8 lints, coverage, "
      "variant rule, pending CSVs, OS strings")
