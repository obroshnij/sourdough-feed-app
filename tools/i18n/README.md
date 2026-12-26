# tools/i18n

Owner: narrative-designer (D-028). Run everything from the repo root.

| Script | What it does |
|---|---|
| `check_copy.py` | Checks every `Key \| Text \| Max` row in `docs/narrative.md`, `docs/events-catalog.md` and `docs/game-copy.md`: worst-case length, unique keys, banned words, the safety lint and the variant rule. Slots with a line limit in points (today the counter's `COUNTER_NOTE_*_TAP` lines, 2 lines at 307 pt in 16 pt Figtree) are also word-wrapped with the shipped font's advance widths (`WRAP_RULES`). It also checks the code tracks' `src/i18n/pending_*.csv` rows: the same word and safety lint, no length check, and no key that is already in the catalog or in another pending file (game-copy §16). It also checks the strings iOS shows itself (Phase 8, D-128): a `NS*UsageDescription` row with a 4th column naming the file it ships in. Those get the word lint and plist rules, never reach `en.csv`, and must match that file's line once the file exists. |
| `build_catalog.py` | Runs `check_copy.py`, then generates `src/i18n/en.csv` from the same rows (ADR-014). Any checker error stops the build and leaves `en.csv` as it was. |
| `check_store.py` | Checks `docs/store-listing.md`, the App Store draft (prepared only, D-072, D-139), and the pages in `docs/store/`: Apple's limits (name and subtitle 30, promotional text 170, keywords 100, description and What's New 4,000), the keyword format, the screenshot and video captions (headline 30, small line 40, our own limits), the pages' links and anchors, em dashes, exclamation marks, the game's banned words (read from `check_copy.py`) and a few store-only claims ("healthy", "teaches", "free" and so on). None of it goes into `en.csv`. |

```bash
python3 -I tools/i18n/check_copy.py .              # exit 0 means clean
python3 -I tools/i18n/build_catalog.py .           # check, then write src/i18n/en.csv
python3 -I tools/i18n/build_catalog.py . --check   # check, then exit 1 if en.csv is stale (for CI)
python3 -I tools/i18n/check_store.py .             # the store listing draft; exit 0 means clean
```

Last run, 2026-12-03 (Phase 5 copy: erase, privacy, credits, notification states and the one-time alert offer, OD-46 stage lines, D-075): `wrote src/i18n/en.csv: 736 strings, 45423 bytes, sha256 6e7430eaa56b904c`, then `--check` printed `OK, up to date.` with the same hash. `check_store.py` printed `OK` (name 27/30, subtitle 29/30, promotional text 129/170, keywords 96/100, description 1664/4000). It was also run on a deliberately broken copy, and it caught all 7 planted problems (length, em dash, keyword repeat, exclamation mark, 3 banned words).

`{version}` (worst case 16, "10.12.100 (1234)") joined the placeholder table in Phase 5 for `CREDITS_VERSION`.

Phase 6A, 2026-12-06 (the info line and the feed amounts, D-086, D-087, D-090): `{keep_g}`, `{flour_g}`, `{water_g}` (3 each), `{day}` (4) and `{place}` (12) joined `WORST` in `check_copy.py`. `build_catalog.py .` then `--check` printed `OK, up to date. src/i18n/en.csv: 734 strings, 45381 bytes, sha256 f90488f9bb69c036`. 11 keys retired, 11 added. Second round (ux's slots, D-091, D-092): `{temp_text}` (20) and `{trend}` (14) joined `WORST`, and `{hint}` dropped from 34 to 28. `build_catalog.py .` then `--check` printed `OK, up to date. src/i18n/en.csv: 746 strings, 45862 bytes, sha256 43725dbed24749c4`. 3 keys retired, 15 added. Phase 6B and 6C (holding the jar, the lid, the hand feed): `{n}` and `{total}` (1 each, the step counter) joined `WORST`. 69 keys added (with `HAND_STEP_HOOCH_POURING_PROMPT`), none retired yet. `build_catalog.py .` then `--check` printed `OK, up to date. src/i18n/en.csv: 815 strings, 49408 bytes, sha256 5f2c54562a394cb4`. Then `FEED_SUMMARY` retired (D-095, unused): `OK, up to date. src/i18n/en.csv: 814 strings, 49358 bytes, sha256 45f3eb3f107c61e9`.

Phase 8, 2026-12-22 (sharing, start over, the brim and the spill, D-128): 59 keys added, none retired. New lints for share, nudge, spill and start-over lines, and the OS-shown string check (game-copy §16). `check_copy.py` printed `strings: 882`, `os strings: 1` and `OK`. `build_catalog.py .` then `--check` printed `OK, up to date. src/i18n/en.csv: 882 strings, 54386 bytes, sha256 67d3f1197a8d40b6`. `check_store.py` still printed `OK`, so it still reads `BANNED`.

Phase 9, 2026-12-26 (the release check, D-139, D-140): `REASON_MASS`, `MEMORIAL_CAUSE_UNFED` and `NOTIF_WARNING_BODY` changed (the last two by D-142), and `PRIVACY_BODY_7` is new. `build_catalog.py .` then `--check` printed `OK, up to date. src/i18n/en.csv: 878 strings, 54322 bytes, sha256 288951c3250b91f0`. `check_store.py` now reads the captions, the What's New text and `docs/store/*.md` too, and printed `OK`. On a deliberately broken copy it caught all 9 planted problems. Since D-146 it also checks that the contact email is on `docs/store/support.md` only, by scanning the whole repo (about 0.7 s). It caught all 6 planted problems of that kind, and it never prints the address.

**`en.csv` format.** Header `keys,en`. One row per key, sorted by key. UTF-8 without a BOM, LF line endings. Fields are quoted per RFC 4180 when they hold a comma, a quote or a line break. Straight quotes become curly (U+2018, U+2019, U+201C, U+201D). `{placeholders}` are left as they are for `tr(key).format({...})`. `**(sci)**` review marks are stripped. The same docs always give the same bytes, and the file is only rewritten when its bytes change.

**Rules for doc rows.** No backslashes: Godot's CSV import unescapes them. A word-initial apostrophe ('til) would come out as an opening quote, so type U+2019 directly. Nobody hand-edits `en.csv`. Godot imports it as `src/i18n/en.en.translation` (git-ignored). That filename is not yet confirmed by a Godot import.

`tools/.gdignore` keeps Godot from scanning `tools/`.
