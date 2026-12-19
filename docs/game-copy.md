# Game copy

Owner: `narrative-designer`. Status: Phase 1 wave A draft, 2026-11-26. Phase 5 additions 2026-12-03 (§3.4 to §3.6, §14.1, §15). Phase 6A, 2026-12-06: the info line (§3.7, D-086) and the feed amounts (§7, D-087). Phase 6D, 2026-12-18 (D-115 to D-117): the counter (§7.4), the dry crumb and the watery starter (§2, §5.5, §6), the free feed and adjust journal lines (§11) and the flour and water lessons (§14.2).

Every player-facing string with its `tr()` key, ready for `en.csv`. Voice: [`narrative.md`](narrative.md) §4. Events: [`events-catalog.md`](events-catalog.md). Onboarding, naming, traits and the memorial: [`narrative.md`](narrative.md) §6 to §9.

`sourdough-scientist` spot-checked every science claim on 2026-11-26 (yogurt, fruity, alcohol, cheesy, strands, collapse, doubling, hooch, mold depth) and confirmed them, with two wording fixes applied. Their wave B review (21 items) is applied, and they gave **safety sign-off** on this file, `events-catalog.md` and the `narrative.md` §9 mold flow (2026-11-26). Science source: [`sourdough-science.md`](sourdough-science.md).

## 1. Conventions

### 1.1 Keys and files

- Keys are `UPPER_SNAKE_CASE`, ASCII only (`^[A-Z][A-Z0-9_]*$`): `<AREA>_<ID>_<PART>`, for example `SMELL_YOGURT_2`. Agreed with `tech-architect` (architecture.md §10, ADR-014).
- **Each string appears exactly once** across `narrative.md`, `events-catalog.md` and this file, in a `Key | Text | Max` table. Nothing else in these docs is shipped text.
- `src/i18n/en.csv` (columns `keys,en`) is **generated** from those rows by `python3 -I tools/i18n/build_catalog.py .`, which runs the copy check (§16) first. Nobody hand-edits the CSV.
- Docs use straight quotes and apostrophes. The build converts them to curly ones. `ux-designer` checks that the Theme font has the glyphs.
- During Phase 2 and 3, code tracks put placeholder keys only in their own `src/i18n/pending_core.csv`, `pending_view.csv` or `pending_ui.csv`. Narrative moves them into these docs in a copy pass, and the track deletes its row. One writer per file.
- Godot CSV translations have no plural forms, so copy avoids plurals: counts appear as label and value pairs, or the key is split (`_HOURS` / `_DAYS`) so the number is always plural.

### 1.2 Slots and limits

Hard maximums from [`ux-design.md`](ux-design.md) §18, spaces included. The `Max` column in every table is one of these.

| Slot | Max |
|---|---|
| Starter name, name suggestion | 16 |
| Status word | 12 |
| Status hint, and `FORECAST_HINT` (one line at 150% on the SE, Phase 6) | 28 |
| Action bar label | 7 |
| Toast (`info`), coach mark, reaction, one-line note, feed result | 60 |
| Card, sheet, page, confirmation, empty-state and journal title | 26 |
| Card, onboarding page and confirmation body | 120 |
| Attention sheet body | 280 |
| Button label | 18 |
| Away heading / moment row | 26 / 44 |
| Smell title / sensory line / note / meaning | 20 / 60 / 30 / 90 |
| Inspect chip / observation / meaning | 11 / 90 / 90 |
| Feed amount tile title (Phase 6, one word, was the schedule tile) | 14 |
| Flour chip, location card label and sub | 14 |
| Journal body | 200 |
| Empty-state body | 90 |
| Settings label / value | 24 / 12 |
| `accessibility_name` / description | 40 / 120 |
| Notification title / body (after the slice) | 30 / 90 |
| Status tap meaning (plus `FORECAST_LINE` during a rise) | 90 |
| Sheet section label | 26 |
| Info line template guard, measured to fit one line / its short form (Phase 6, D-086) | 60 / 34 |
| Hold bar label / its center slot (Phase 6B, ux §23) | 7 / 8 |
| Lid pill (Phase 6B) | 12 |
| Hand-feed step title / prompt / action button / Next (Phase 6C, ux §24) | 14 / 48 / 18 / 12 |
| Hand-feed target / on target / note (Phase 6C) | 14 / 12 / 50 |
| Last time row title / value (Phase 6C) | 14 / 24 |
| Readings card label / value / note (Phase 6) | 14 / 26 / 90 |
| Counter bar label / pill / handle (Phase 6D, ux §25.13) | 10 / 12 / 16 |
| Live plate: before anything is added / water / one flour's share (Phase 6D) | 20 / 14 / 18 |
| Counter note: usual-range word / limit, last time, routine / the word's tap line (Phase 6D) | 18 / 40 / 86, and at most 2 lines at 311 pt (QA-P6-46) |
| Counter hint / tooltip (2 lines) / pour tag (Phase 6D) | 40 / 48 / 20 |
| Counter read coach / B7 do-coach (Phase 6D) | 90 / 70 |
| Feed result card: what to expect, the timing comparison (Phase 6D) | 60 |
| Journal feed line with blends (Phase 6D, within the journal body's 200) | 120 |
| Lesson line / body (Phase 6D, journal only, as the unlock lines) | 60 / 200 |

### 1.3 Placeholders

Lengths are checked with each placeholder at its worst case.

| Placeholder | Worst case | Chars | Source |
|---|---|---|---|
| `{name}` | a 16-character name | 16 | player |
| `{window}` | "tomorrow afternoon" | 18 | §9 |
| `{time}` | "11:30 PM" | 8 | device locale |
| `{hours}`, `{days}` | "47", "14" | 2 | sim |
| `{start_date}`, `{end_date}` | "Nov 26, 2026" | 12 | device locale |
| `{grams}` | "150" | 3 | mechanics §2.3 |
| `{keep_g}`, `{flour_g}`, `{water_g}` | "150" | 3 | the feed preview's whole grams (§7, D-087) |
| `{day}` | "9999" | 4 | days in the player's care, from 1 (§3.7, D-086) |
| `{place}` | "Proofing box" | 12 | the place's `LOC_*` label (§13) |
| `{n}`, `{total}` | "8" | 1 each | the hand feed's step counter, `HAND_A11Y_PROGRESS` (§7.3) |
| `{temp_text}` | "40 °C ↑ cooling down" | 20 | `PLACE_TEMP_C`, or `INFO_TEMP_TREND` with its icon counted as 1 (§3.7, D-091) |
| `{trend}` | "↑ cooling down" | 14 | the trend icon and `INFO_TREND_*`, or `INFO_TREND_*_SHORT` on the last rung (§3.7) |
| `{temp}` | "40" (whole °C) | 2 | sim, place sheet |
| `{ratio}` | "1:<0.1:<0.1" (was "1:5:5", 5, before 6D) | 11 | mechanics §16.4's rounding with no spaces (one decimal under 10, whole from 10 up, "<0.1" for a part that rounds to 0). Journal lines (§11) |
| `{ratio_text}` | "1 : <0.1 : <0.1" | 15 | the same ratio with " : " between parts, as the live plate shows it (§7.4) |
| `{pct}` | "10000" | 5 | a whole percent: the jar's hydration (up to the sim's 10,000% guard) or a flour's share (1 to 100) |
| `{flours}` | "40% Whole wheat, 30% Bread flour, 20% Rye, 10% Spelt" | 52 | `JOURNAL_FLOUR_SHARE` per flour, largest first, joined with ", " (§11) |
| `{flour}` | "Whole wheat" | 11 | §7 |
| `{smell}` | "Nail polish remover" | 19 | §5 |
| `{note}` | "nail polish remover" | 19 | §5 |
| `{word}`, `{hint}` | status word, status hint | 12, 28 | §2 |
| `{version}` | "10.12.100 (1234)" | 16 | export preset: short version and build number (§3.6) |

### 1.4 Deterministic picks

No string is ever picked with a free random call (CLAUDE.md rule 1).

| What | Rule | Why |
|---|---|---|
| Smell sensory line | `n = 1 + (feed_count + DESCRIPTOR_ORDER.find(d)) % 3` | Same line for the whole rise cycle (smelling twice gives the same answer), a new line next cycle, never the same line two cycles running for the same descriptor. |
| Feed reaction, neutral | `n = 1 + feed_count % 3` | Rotates. |
| `big_bubble` toast | `n = 1 + feed_count % 3` | Rotates. |
| Name suggestion | `(starter_seed + presses) % 24` | narrative.md §6 |
| Epitaph | trait if revealed, else `1 + starter_seed % 3` | narrative.md §9 |

`feed_count` is the starter's total number of feeds, saved. `DESCRIPTOR_ORDER` is vision.md's list order: `wet_flour`, `mildly_fruity`, `fresh_yeasty`, `yogurt`, `pleasantly_tangy`, `strongly_acidic`, `alcohol`, `acetone`, `cheesy`, `musty`. Inspection has one line per cell, so it needs no pick.

### 1.5 Time and date parts

Used to build `{time}` and `{start_date}`/`{end_date}` (§1.3) in US English. Worst cases stay true: `{time}` "11:30 PM" is 8 characters, the date "Nov 26, 2026" is 12.

| Key | Text | Max |
|---|---|---|
| `TIME_AM` | AM | 2 |
| `TIME_PM` | PM | 2 |
| `MONTH_SHORT_01` | Jan | 3 |
| `MONTH_SHORT_02` | Feb | 3 |
| `MONTH_SHORT_03` | Mar | 3 |
| `MONTH_SHORT_04` | Apr | 3 |
| `MONTH_SHORT_05` | May | 3 |
| `MONTH_SHORT_06` | Jun | 3 |
| `MONTH_SHORT_07` | Jul | 3 |
| `MONTH_SHORT_08` | Aug | 3 |
| `MONTH_SHORT_09` | Sep | 3 |
| `MONTH_SHORT_10` | Oct | 3 |
| `MONTH_SHORT_11` | Nov | 3 |
| `MONTH_SHORT_12` | Dec | 3 |

## 2. Status

The pill shows an icon plus the word, never color alone. The hint is always shown under it. Tapping the status shows the tap line, plus the forecast during a rise (§9).

`dormant` has three display versions. A dry crumb (dry_f < 0.5, an effective hydration under 30%, `is_crumb()`, spec §22.4, D-116) always uses `_DRY`, whatever its `dormant_cause`, so a crumb in the fridge never reads "It can wait" (sci-6d, science §12.6: a damp crumb is not a storage method). Otherwise use `_COLD` when the spec's cold condition holds (`ferm(temp_c)` < 0.30, below about 11 °C, [`starter-simulation-spec.md`](starter-simulation-spec.md) state table), else `_STARVED` (`starved_h` ≥ 60). The sim's own `dormant_cause` stays cold first (D-116). Only the copy picks `_DRY` for any crumb, the same rule as §6's inspect meanings.

| Key | Text | Max |
|---|---|---|
| `STATUS_FRESHLY_FED_WORD` | Just fed | 12 |
| `STATUS_FRESHLY_FED_HINT` | Flat, smooth and settling in | 28 |
| `STATUS_FRESHLY_FED_TAP` | Fresh flour and water, just mixed in. The rise comes next. | 90 |
| `STATUS_DEVELOPING_WORD` | Stirring | 12 |
| `STATUS_DEVELOPING_HINT` | First bubbles are forming | 28 |
| `STATUS_DEVELOPING_TAP` | The yeast is waking up. It's starting to rise. | 90 |
| `STATUS_ACTIVE_WORD` | Rising | 12 |
| `STATUS_ACTIVE_HINT` | Bubbly and climbing steadily | 28 |
| `STATUS_ACTIVE_TAP` | Busy making gas. That gas is what raises bread. | 90 |
| `STATUS_NEAR_PEAK_WORD` | Nearly there | 12 |
| `STATUS_NEAR_PEAK_HINT` | Rise slowing, dome forming | 28 |
| `STATUS_NEAR_PEAK_TAP` | Close to its tallest. Peak comes soon. | 90 |
| `STATUS_AT_PEAK_WORD` | At its peak | 12 |
| `STATUS_AT_PEAK_HINT` | Tall, domed, at its best | 28 |
| `STATUS_AT_PEAK_TAP` | Its tallest point, just before it falls. The best time to feed it. | 90 |
| `STATUS_COLLAPSING_WORD` | Past peak | 12 |
| `STATUS_COLLAPSING_HINT` | Dome falling, nearly hungry | 28 |
| `STATUS_COLLAPSING_TAP` | It peaked and is falling back. A fine time to feed. | 90 |
| `STATUS_HUNGRY_WORD` | Hungry | 12 |
| `STATUS_HUNGRY_HINT` | All eaten. Ready for a feed | 28 |
| `STATUS_HUNGRY_TAP` | It has eaten everything. Sour smells and hooch are normal now. Feed it. | 90 |
| `STATUS_DORMANT_COLD_WORD` | Resting | 12 |
| `STATUS_DORMANT_COLD_HINT` | Cold and quiet. It can wait | 28 |
| `STATUS_DORMANT_COLD_TAP` | The cold slows it nearly to a stop. A feed or two wakes it later. | 90 |
| `STATUS_DORMANT_STARVED_WORD` | Run down | 12 |
| `STATUS_DORMANT_STARVED_HINT` | Very hungry. Feed it today | 28 |
| `STATUS_DORMANT_STARVED_TAP` | It has gone a long time without food. A feed or two brings it round. | 90 |
| `STATUS_DORMANT_DRY_WORD` | Too dry | 12 |
| `STATUS_DORMANT_DRY_HINT` | Needs water and flour soon | 28 |
| `STATUS_DORMANT_DRY_TAP` | Too dry to reach its food, so it can't rise and it goes hungry. Add water and flour soon. | 90 |
| `STATUS_RECOVERING_WORD` | Recovering | 12 |
| `STATUS_RECOVERING_HINT` | Getting its strength back | 28 |
| `STATUS_RECOVERING_TAP` | Weaker than usual after a hard stretch. Regular feeds rebuild it. | 90 |
| `STATUS_UNHEALTHY_WORD` | At risk | 12 |
| `STATUS_UNHEALTHY_HINT` | Check for mold, then feed | 28 |
| `STATUS_UNHEALTHY_TAP` | Musty, run down. No mold yet. Fuzz or color on top means discard. If none, feed it. | 90 |
| `STATUS_MOLDY_WORD` | Moldy | 12 |
| `STATUS_MOLDY_HINT` | Mold. Please discard it | 28 |
| `STATUS_MOLDY_TAP` | Mold can't be fixed. Discard all of it and wash the jar. | 90 |
| `STATUS_A11Y` | Status: {word}. {hint} | 120 |
| `STATUS_SHOW_ME_BTN` | Show me | 18 |

**The dry crumb (Phase 6D, sci-6d).** A crumb is not a pause. Without water the culture can't reach its food, so it goes hungry with food left, and the mold clock runs at an unfed starter's pace (spec §22.4: watch at about 70 h, `unhealthy` at about 103 h at the counter). So its lines never say it rests, waits, keeps or is stored, and never say how long it lasts. Water alone wakes a young crumb, and a feed brings it back, which is why every dry line names both. The checker's dry crumb lint (§16) holds these words out.

The status pill's `accessibility_name` is the status word itself (12, within 40). `STATUS_A11Y` is its description. `STATUS_SHOW_ME_BTN` is the button in the status explainer.

**Hints are one line (Phase 6, ux).** With the info line in the plate, a hint may no longer wrap: every hint fits one line at 150% text on the SE, which ux measured as at most 307 pt in Figtree Regular, about 28 characters. QA measures the real width. Three hints were shortened for it: `_COLLAPSING_HINT` (was "Dome falling, food running low"), `_HUNGRY_HINT` (was "Food's gone. Ready for a feed") and `_UNHEALTHY_HINT` (was "Warning signs. Look, then feed"). The `unhealthy` pill already says "At risk", and the tap line names the signs and the discard rule. The hint still names the real check, mold, so the shorter line says no less about safety (D-092). sourdough-scientist signed off all three, and `FORECAST_HINT`.

## 3. Action bar and main screen

| Key | Text | Max |
|---|---|---|
| `ACTION_FEED` | Feed | 7 |
| `ACTION_SMELL` | Smell | 7 |
| `ACTION_INSPECT` | Inspect | 7 |
| `ACTION_ENVIRONMENT` | Place | 7 |
| `ACTION_JOURNAL` | Journal | 7 |
| `ACTION_FEED_A11Y` | Feed the starter | 40 |
| `ACTION_SMELL_A11Y` | Smell the starter | 40 |
| `ACTION_INSPECT_A11Y` | Inspect the starter | 40 |
| `ACTION_ENVIRONMENT_A11Y` | Place: choose where it lives | 40 |
| `ACTION_JOURNAL_A11Y` | Open the journal | 40 |
| `SETTINGS_A11Y` | Settings | 40 |
| `JAR_A11Y_NAME` | Starter jar | 40 |
| `JAR_A11Y_DESC` | Drag to turn the jar. Pinch to look closer. Double-tap to pick it up. | 120 |
| `TOAST_A11Y_MORE` | Opens the journal entry | 40 |
| `STATUS_NEW_A11Y` | New state | 40 |

### 3.1 Why an action didn't run

`ActionResult.reason_key` when the session rejects an action (data-models §4). Shown as a toast, or as the reason line under a disabled control (ux-design §17), so every line uses the toast limit. Most of these only fire on a stale or buggy UI, so they stay short and neutral. A rejected feed on a moldy starter uses `MOLD_FEED_BLOCKED` ([`narrative.md`](narrative.md) §9).

| Key | Text | Max |
|---|---|---|
| `REASON_MOLDY_LOCKED` | Not while there's mold. Please discard it. | 60 |
| `REASON_NOT_MOLDY` | No mold here, so there's no need to throw it out. | 60 |
| `REASON_KEEP_RANGE` | Keep at least 1 g, and no more than is in the jar. | 60 |
| `REASON_FLOUR` | Pick a flour to feed with. | 60 |
| `REASON_WATER` | Too much or too little water for a starter. | 60 |
| `REASON_MASS` | Those amounts don't add up. Try one of the ratios. | 60 |
| `REASON_HOOCH_CHOICE` | Pour off the hooch or stir it in first. | 60 |
| `REASON_ENVIRONMENT` | That place isn't available. | 60 |
| `REASON_INSPECT_KIND` | That one can't be inspected yet. | 60 |
| `REASON_EMPTY_JAR` | The jar is empty. Start again when you're ready. | 60 |
| `REASON_NAME` | A name needs 1 to 16 characters. | 60 |
| `REASON_ADOPT` | It already has a name. | 60 |
| `REASON_EVENT` | That note is already gone. | 60 |
| `REASON_SAVE_FAILED` | Couldn't save just now. Trying again soon. | 60 |
| `REASON_NOT_READY` | One moment. Still getting ready. | 60 |

`REASON_NAME` states the 16-character name slot (ux-design §18, the `{name}` worst case in §1.3). `REASON_SAVE_FAILED` is shown once per failing streak. The next action, state change or 10-minute autosave tries again.

### 3.2 Shared controls and settings

Used by the UI component inventory (ux-design §14 and §17). Settings rows so far: text size and reduce motion.

| Key | Text | Max |
|---|---|---|
| `UI_DONE_BTN` | Done | 18 |
| `UI_BACK_BTN` | Back | 18 |
| `UI_BACK_A11Y` | Back | 40 |
| `UI_CLOSE_A11Y` | Close | 40 |
| `UI_DECREASE_A11Y` | Decrease | 40 |
| `UI_INCREASE_A11Y` | Increase | 40 |
| `SETTINGS_TITLE` | Settings | 26 |
| `SETTINGS_TEXT_SIZE` | Text size | 24 |
| `SETTINGS_TEXT_STANDARD` | Standard | 12 |
| `SETTINGS_TEXT_LARGE` | Large | 12 |
| `SETTINGS_TEXT_LARGEST` | Largest | 12 |
| `SETTINGS_REDUCE_MOTION` | Reduce motion | 24 |
| `SETTINGS_TIME_LAPSE` | Time-lapse on return | 24 |
| `SETTINGS_WARNING_ALERT` | Warning alert | 24 |
| `SETTINGS_WARNING_ALERT_NOTE` | One alert if warning signs start while away. Never at night. | 60 |
| `SETTINGS_HAPTICS` | Vibration | 24 |
| `SETTINGS_KEEP_MESSAGES` | Keep messages on screen | 24 |
| `SETTINGS_PRIVACY` | Privacy | 24 |
| `SETTINGS_CREDITS` | Credits and licenses | 24 |
| `SETTINGS_ERASE` | Erase all data | 24 |

`SETTINGS_HAPTICS` says "Vibration" because "haptics" is jargon. The key keeps its name. `SETTINGS_KEEP_MESSAGES` is 23 characters, so it fits one line at 100% and wraps to two at 150%.

`SETTINGS_PRIVACY`, `SETTINGS_CREDITS` and `SETTINGS_ERASE` are the Phase 5 rows (D-062, D-072). They open the pages in §3.5 and §3.6 and the confirmations in §3.4. ux-design §21 sets the order: Text size, Warning alert (moved up for D-025), Sound, Volume, Vibration, Reduce motion, Keep messages, Time-lapse, Privacy, Credits and licenses, then Erase all data last, under its own divider. `UI_BACK_BTN` is the pinned footer button on every sub-page.

`SETTINGS_WARNING_ALERT_NOTE` (Phase 5) adds "Never at night": `Notifier` moves any time between 22:00 and 08:00 local to 08:00. "While away" is true because the alert is only pending while the app is in the background, and it's cancelled on every return. It lands exactly on the 60 limit.

### 3.3 Save recovery notice

Shown once, as a calm confirmation, when every save file failed to load and a new starter was made. The old files are moved to quarantine, not deleted (D-024). The game keeps only the newest 5 sets, so the text says "set aside" and promises nothing more.

| Key | Text | Max |
|---|---|---|
| `RECOVERED_TITLE` | Your save couldn't be read | 26 |
| `RECOVERED_BODY` | Your saved starter couldn't be read, so a new one is here. The old file is set aside, not deleted. | 120 |

### 3.4 Erase all data (Phase 5)

Two confirmations in a row (ux-design §21, the Confirmation archetype). Step 1 is a lead-in, a 3-line list of what goes, and the warning. Step 2 says what happens next. No `{name}`: the jar may be empty. No joke anywhere, because it deletes things. After a successful erase there is no done screen and no toast: the game goes straight to M.'s note (B1).

What the erase does, confirmed by `t1-core` (2026-12-03): it deletes the saves (`save.json`, `save.prev`, `save.tmp`), the quarantine folder and the debug sandbox folders, and resets `settings.cfg` to the defaults. That removes the starter, the whole journal with its memorials, unlocks, traits and the onboarding path. Every pending notification is cancelled. It keeps only what the game doesn't own: the iOS notification permission, which only iOS Settings can change. The game then returns to first launch in the same run: M.'s note (B1), as a new player. So the copy says "from this phone" (there is no cloud copy), and never says the notification permission is reset.

| Key | Text | Max |
|---|---|---|
| `ERASE_CONFIRM_TITLE` | Erase all data? | 26 |
| `ERASE_CONFIRM_BODY` | This deletes everything the game has saved on this phone: | 60 |
| `ERASE_ITEM_STARTER` | Your starter, and any past ones | 44 |
| `ERASE_ITEM_JOURNAL` | The whole journal, memorials included | 44 |
| `ERASE_ITEM_SETTINGS` | Your settings and everything you've unlocked | 44 |
| `ERASE_CONFIRM_WARN` | This can't be undone. The game keeps no other copy. | 90 |
| `ERASE_CONFIRM_YES` | Continue | 18 |
| `ERASE_CONFIRM_NO` | Cancel | 18 |
| `ERASE_FINAL_TITLE` | Erase and start over? | 26 |
| `ERASE_FINAL_BODY` | It all goes for good. The game starts again from the very beginning: the first note, the tour and a new starter. | 120 |
| `ERASE_FINAL_YES` | Erase everything | 18 |
| `ERASE_FINAL_NO` | Keep everything | 18 |
| `ERASE_FAILED` | Couldn't finish erasing. Please try again. | 60 |

- Step 1's "Continue" is the destructive secondary and "Cancel" the primary (like `MOLD_CONFIRM_NO`). It says "Continue", not "Erase", because nothing is deleted yet.
- Step 2's buttons name the outcome both ways, so a player who reads only the buttons still knows what each one does.
- `ERASE_ITEM_SETTINGS` names the unlocks because the erase closes them again (a new player). `ERASE_CONFIRM_WARN` says "the game keeps no other copy", never "there's no copy anywhere": the phone's own backups may hold one (§3.5).
- `ERASE_FAILED` doesn't say whether anything was deleted, because a failure can come partway through. Trying again finishes the job.

### 3.5 Privacy page (Phase 5)

A lead line in the title style (60), then one short paragraph per key (120), in order (ux-design §21). They cover ux's six facts: offline (F1), no accounts, ads, analytics or tracking (F2), saved only on the phone and sent nowhere (F3), the alert scheduled on the phone (F4), the phone's own backups (F5), and how to remove it all (F6). Checked against the code on 2026-12-03: `rg -n "HTTPRequest|HTTPClient|StreamPeerTCP|PacketPeerUDP|WebSocket" src` finds nothing, and neither does a wider search of every `.gd`, `.tscn` and `.tres` in the repo (also `shell_open`). The game writes only to `user://` (saves and `settings.cfg`). The notification plugin (D-072) schedules local notifications and makes no network calls.

| Key | Text | Max |
|---|---|---|
| `PRIVACY_TITLE` | Privacy | 26 |
| `PRIVACY_BODY_1` | Sourdough collects nothing about you. | 60 |
| `PRIVACY_BODY_2` | It works fully offline and never uses the internet. No accounts, no sign-in, no ads, no analytics, no tracking. | 120 |
| `PRIVACY_BODY_3` | Your starter, its journal and your settings are saved only on this phone. Nothing is sent to us or anyone else. | 120 |
| `PRIVACY_BODY_4` | The warning alert is off unless you turn it on. Your phone schedules it from the game's own forecast. Nothing is sent. | 120 |
| `PRIVACY_BODY_5` | Your phone's own backups, like iCloud Backup, can include the game's save, as they can for any app. | 120 |
| `PRIVACY_BODY_6` | To remove it from this phone, use Erase all data in Settings, or delete the app. | 120 |

`PRIVACY_BODY_5` is there so `_3` never overclaims: iOS device backups can copy app data, and that's the phone's doing, not the game's. Never write "there's no copy anywhere". `_6` says "from this phone" for the same reason: until T1 reports on iOS backups, the page doesn't claim the data exists nowhere else after an erase (D-074). If a network feature is ever added, this page changes in the same commit.

### 3.6 Credits and licenses (Phase 5)

One name (26) and one line (60) per item. Each row is a whole-row tap target with a › that opens the full license, like an iOS Settings row (ux-design §21). The license name sits in the line. Sounds has no ›, because nothing in it is third-party. **The license texts themselves are not catalog strings.** They are shown verbatim and never translated: `assets/fonts/figtree/OFL.txt`, `assets/fonts/fraunces/OFL.txt`, Godot's own notice from `Engine.get_license_text()` with its third-party list from `Engine.get_copyright_info()`, and the plugin's MIT license from `third_party/` (D-072). That is an exception to CLAUDE.md rule 3 (open decision for the director). Sounds need no license: `art/audio/LICENSES.md` says every file is generated by the repo's own scripts.

| Key | Text | Max |
|---|---|---|
| `CREDITS_TITLE` | Credits and licenses | 26 |
| `CREDITS_INTRO` | Sourdough is built with free, open tools and typefaces. Thank you to the people who make them. | 120 |
| `CREDITS_VERSION` | Version {version} | 26 |
| `CREDITS_GODOT_NAME` | Godot Engine | 26 |
| `CREDITS_GODOT_LINE` | The game engine. MIT License. | 60 |
| `CREDITS_GODOT_PARTS_NAME` | Libraries inside Godot | 26 |
| `CREDITS_GODOT_PARTS_LINE` | Code the engine includes, each under its own license. | 60 |
| `CREDITS_FIGTREE_NAME` | Figtree | 26 |
| `CREDITS_FIGTREE_LINE` | Typeface for most text. SIL Open Font License 1.1. | 60 |
| `CREDITS_FRAUNCES_NAME` | Fraunces | 26 |
| `CREDITS_FRAUNCES_LINE` | Typeface for names and titles. SIL Open Font License 1.1. | 60 |
| `CREDITS_NOTIF_PLUGIN_NAME` | Notification Scheduler | 26 |
| `CREDITS_NOTIF_PLUGIN_LINE` | Schedules the warning alert on iPhone. MIT License. | 60 |
| `CREDITS_SOUNDS_NAME` | Sounds | 26 |
| `CREDITS_SOUNDS_LINE` | Made for this game from scratch. No recordings. | 60 |

- `CREDITS_INTRO` names no studio and no person. A studio line is the user's call (public repo), an open decision.
- `{version}` is the app's version string, for example "0.2.0 (1)" from the export preset's short version and build number (§1.3).
- `CREDITS_GODOT_PARTS_*` opens Godot's built-in library list, from `Engine.get_copyright_info()` and `Engine.get_license_info()`.
- Figtree is "most text", not "all text", because Fraunces sets the starter's name and journal titles (D-029).

Product names are proper nouns and stay as their projects spell them. "Notification Scheduler" is the display form of `godot-notification-scheduler`. If its license file names the project differently, the name follows the license.

### 3.7 The info line and the readings card (Phase 6, D-086)

One quiet line on the main screen with the three readings a baker takes off a thermometer, a calendar and a kitchen scale: a one-line subtitle under the starter's name, text only, no icons (ux). Numbers come from the session's snapshot (CLAUDE.md rule 2). Status still comes from looking and smelling, so the line never says whether a reading is good or bad.

| Key | Text | Max |
|---|---|---|
| `INFO_LINE` | {place} {temp_text} · Day {day} · {grams} g | 60 |
| `INFO_LINE_NO_WEIGHT` | {place} {temp_text} · Day {day} | 60 |
| `INFO_LINE_SHORT` | {temp_text} · Day {day} | 34 |
| `INFO_LINE_A11Y` | {place}, {temp_text}. Day {day} in your care. It weighs {grams} g. | 120 |
| `INFO_TEMP_TREND` | {temp} °C {trend} | 34 |
| `INFO_TREND_WARMING` | warming up | 14 |
| `INFO_TREND_COOLING` | cooling down | 14 |
| `INFO_TREND_WARMING_SHORT` | warming | 8 |
| `INFO_TREND_COOLING_SHORT` | cooling | 8 |
| `INFO_PLACE` | {place}, {temp_text} | 40 |
| `INFO_AGE` | Day {day} | 12 |
| `INFO_WEIGHT` | {grams} g | 12 |
| `READINGS_PLACE_LABEL` | Where | 14 |
| `READINGS_AGE_LABEL` | In your care | 14 |
| `READINGS_WEIGHT_LABEL` | Weight | 14 |
| `READINGS_NOTE` | How warm its place is. Day 1 was the day it came to you. Its own weight, not the jar's. | 90 |
| `READINGS_TREND_NOTE` | After a move, it takes up to a few hours to reach its place's temperature. | 90 |

Example: "Counter 22 °C · Day 12 · 148 g", or right after leaving the fridge, "Counter 22 °C ↑ warming up · Day 12 · 148 g". Without a trend the worst case is "Proofing box 40 °C · Day 9999 · 999 g" (37), which ux measured at 266, 335 and 401 pt at 100, 125 and 150% text, against 311 pt on the SE. With a trend the worst case is 52 of 60. The `Max` values here are character guards; the real fit is measured (the ladder below).

**The fit ladder (ux).** The line never wraps. The UI measures it and uses the first template that fits: `INFO_LINE`, then `INFO_LINE_NO_WEIGHT`, then `INFO_LINE_SHORT`, then `INFO_LINE_SHORT` with the short trend word (`INFO_TREND_*_SHORT`, "30 °C ↑ warming · Day 9999"), which only happens while there is a trend. Temperature, the trend (icon and word) and age never drop. The short word shortens the trend, it doesn't drop it: ux measured "cooling down" too wide for the SE at 150% even without the icon, and the short rung's worst case at 305 of 311 pt. Without a trend, the full line always fits at 100%. When the weight or the place drops, it is one tap away on the readings card.

**The trend (D-091).** While the starter's own temperature is more than 2 °C from its place's, `{temp_text}` is `INFO_TEMP_TREND`: the place's temperature, then a small arrow icon and `INFO_TREND_WARMING` or `INFO_TREND_COOLING` as `{trend}` (icon plus word, never color alone). Otherwise `{temp_text}` is `PLACE_TEMP_C` alone. It lasts about 3.3 h after leaving the fridge and about 1 h after a smaller move (scientist). The line never shows the starter's own temperature. The words are lowercase because they continue the reading. The cold-state lines (`STATUS_DORMANT_COLD_*`, `SMELL_FAINT_*`) read true beside "warming up": the starter is still cold while it warms, so none of them changes.

**One template, raw numbers.** The UI passes plain whole numbers and the place's name, and each template holds its own units and separators, so a translator can reorder the readings or change a unit without touching code.
- `{place}` is the place's `LOC_*` label (§13). `{temp}` is the place's set temperature in whole °C, so the fridge reads 4 °C, the same number the place sheet shows (`PLACE_TEMP_C`). `{temp_text}` is that number already formatted, with the trend when there is one.
- `{day}` is the snapshot's `day_number` (data-models §8, mechanics §1): the local calendar day in the player's care, 1 on the day they get the starter, turning over at local midnight. It matches the journal's "Day one" page. Every starter starts at Day 1, M.'s included, so the game never invents an older age (D-090). "Day" needs no singular or plural form (Godot CSV has none, §1.1), and it reads the same at a week ("Day 9") or a year ("Day 400").
- `{grams}` is the starter's own weight (`mass_g`) in whole grams, without the jar. It is the weight after the last feed, so no copy calls it exact or says it changes on its own (scientist).
- `INFO_LINE_A11Y` is the line's description (worst case 60 of 120).

**The readings card.** Tapping the name block opens a card in the card slot (ux). Its title is the starter's name (no key). Three rows, each a label and a value: `READINGS_PLACE_LABEL` with `INFO_PLACE`, `READINGS_AGE_LABEL` with `INFO_AGE`, `READINGS_WEIGHT_LABEL` with `INFO_WEIGHT`. Then `READINGS_NOTE`, and `READINGS_TREND_NOTE` only while there is a trend. "In your care" labels the day count, so "Day 12" can't read as a date.

**When it's hidden (ux, mechanics §1).** Before naming in the tour (it grows in with the name). It shows while `moldy`, until the discard. **The empty jar** has no starter to read, so it shows only `INFO_PLACE` under `EMPTY_JAR_TITLE`, never with a trend (ux, 2026-12-06). The place and its temperature are always there to know.

### 3.8 Holding the jar and the lid (Phase 6B, D-088, D-089)

Holding is for close looking (mechanics §13). It makes no reading, card or journal line, so it needs very few words. Slots are ux §23. The two coach marks that teach it are in [`narrative.md`](narrative.md) §8.3.

| Key | Text | Max |
|---|---|---|
| `HOLD_BAR_TURN` | Turn | 7 |
| `HOLD_BAR_CLOSER` | Closer | 7 |
| `HOLD_BAR_FARTHER` | Farther | 7 |
| `HOLD_BAR_PUT_BACK` | Put back | 8 |
| `HOLD_A11Y_TURN_LEFT` | Turn the jar left | 40 |
| `HOLD_A11Y_TURN_RIGHT` | Turn the jar right | 40 |
| `HOLD_A11Y_CLOSER` | Look closer | 40 |
| `HOLD_A11Y_FARTHER` | Look from farther away | 40 |
| `HOLD_A11Y_PUT_BACK` | Put the jar back | 40 |
| `INSPECT_CHIP_HOLD` | Pick it up | 11 |
| `LID_BTN_CLOSE` | Put lid on | 12 |

- **The hold bar.** `HOLD_BAR_TURN` shows under both turn buttons, with mirrored arrows, so the `_A11Y` rows carry the direction. `HOLD_BAR_PUT_BACK` sits in the wider center slot.
- **`INSPECT_CHIP_HOLD`** fills Inspect's empty sixth slot and lifts the jar. It makes no reading, so it has no observation or meaning line.
- **The lid.** A tap on the lid opens it or puts it back on, so the only lid button is the pill that shows while the lid is off. "Closed" means screwed on loosely, so gas can escape. No string says "tighten" or "seal", or that the starter needs air or breathes (scientist #12, mechanics §14). The hand feed's last step (§7.3) says "loosely".
- **A locked lid.** A tap on the lid of a `moldy` starter reuses `REASON_MOLDY_LOCKED` ("Not while there's mold. Please discard it.") and an empty jar reuses `REASON_EMPTY_JAR` (§3.1). No new lines, so the mold wording stays the one the scientist signed.

## 4. Forecast

Shown on the feed result card and on a status tap during a rise phase. Not shown for `hungry`, `dormant`, `unhealthy` or `moldy` (mechanics §6).

`FORECAST_HINT` is the status hint after a feed (ux §11.1), so it follows the one-line hint rule (§2): "Peaks {window}" is 24 at worst ("Peaks tomorrow afternoon"). Phase 6 changed it from "At its best {window}", which ran to 30. "Peak" is glossed on first use (`GLOSS_PEAK`).

| Key | Text | Max |
|---|---|---|
| `FORECAST_LINE` | It should be at its best {window}. | 60 |
| `FORECAST_HINT` | Peaks {window} | 28 |

## 5. Smell

### 5.1 How a smell card is built

| Part | Rule |
|---|---|
| Title | The primary descriptor's `_TITLE`. |
| Body | The primary descriptor's sensory line `_<n>` (§1.4), then a note on the secondary descriptor if its intensity is at least 0.15 (**ASSUMED**): `SMELL_NOTE_FAINT` below 0.5, `SMELL_NOTE_CLEAR` at 0.5 or more. Max 60 + 1 + 30 = 91, so the note slot is 29 in practice. Checked below. |
| Meaning | The primary descriptor's `_MEANING`, for the first 3 times that descriptor appears. Then one tap away. **`musty` never fades.** |
| `musty` rule | If `musty` has any intensity, it is the primary descriptor, so a warning is never buried in a note. |
| Faint rule | If every descriptor is below 0.3 **and `musty` is absent**, the smell is faint. Pick the line set by `faint_cause` (below), and note the top descriptor. At the watch stage `musty` sits at 0.2 to 0.3, so the faint rule must never hide it (scientist). |
| `moldy` | Use `SMELL_MOLDY_*` only. No sniffing (scientist). |
| Third descriptor | Not shown in text. The scientist suggests the top two or three; the slot fits two. |

The ribbon marks a smell the player hasn't met before. `SMELL_TRY_INSPECT` and its button show under the card when the sim marks the smell ambiguous (ux-design §9). The button opens the surface inspection.

| Key | Text | Max |
|---|---|---|
| `SMELL_NEW_RIBBON` | New smell | 20 |
| `SMELL_TRY_INSPECT` | Hard to say. Try inspecting the surface. | 60 |
| `SMELL_TRY_INSPECT_BTN` | Inspect | 18 |
| `SMELL_MEANING_BTN` | What it means | 18 |

### 5.2 Notes

| Key | Text | Max |
|---|---|---|
| `SMELL_NOTE_FAINT` | A hint of {note}. | 30 |
| `SMELL_NOTE_CLEAR` | And some {note}. | 30 |

### 5.3 Descriptors

`wet_flour`: just fed.

| Key | Text | Max |
|---|---|---|
| `SMELL_WET_FLOUR_TITLE` | Wet flour | 20 |
| `SMELL_WET_FLOUR_NOTE` | wet flour | 19 |
| `SMELL_WET_FLOUR_1` | Like flour and water stirred together. Mild and clean. | 60 |
| `SMELL_WET_FLOUR_2` | A clean, floury smell, like a bag of flour on a damp day. | 60 |
| `SMELL_WET_FLOUR_3` | Raw dough, plain and mild. Not much else, yet. | 60 |
| `SMELL_WET_FLOUR_MEANING` | Just fed. The yeast hasn't really got going yet. | 90 |

`mildly_fruity`: early rise.

| Key | Text | Max |
|---|---|---|
| `SMELL_MILDLY_FRUITY_TITLE` | Fruity | 20 |
| `SMELL_MILDLY_FRUITY_NOTE` | ripe fruit | 19 |
| `SMELL_MILDLY_FRUITY_1` | A soft fruitiness, like a bowl of ripe apples. | 60 |
| `SMELL_MILDLY_FRUITY_2` | Faintly fruity. Pear, maybe, or apple skins. | 60 |
| `SMELL_MILDLY_FRUITY_3` | A gentle fruit note, like a fresh-cut apple. | 60 |
| `SMELL_MILDLY_FRUITY_MEANING` | Often early in the rise, as the yeast wakes up. | 90 |

`fresh_yeasty`: mid-rise.

| Key | Text | Max |
|---|---|---|
| `SMELL_FRESH_YEASTY_TITLE` | Yeasty | 20 |
| `SMELL_FRESH_YEASTY_NOTE` | fresh bread | 19 |
| `SMELL_FRESH_YEASTY_1` | Fresh and bready, like a bakery door opening. | 60 |
| `SMELL_FRESH_YEASTY_2` | Warm and yeasty, like bread dough left to rise. | 60 |
| `SMELL_FRESH_YEASTY_3` | That fresh-bread smell, soft and inviting. | 60 |
| `SMELL_FRESH_YEASTY_MEANING` | Mid-rise. The yeast is busy making gas. | 90 |

`yogurt`: rising well.

| Key | Text | Max |
|---|---|---|
| `SMELL_YOGURT_TITLE` | Yogurt | 20 |
| `SMELL_YOGURT_NOTE` | yogurt | 19 |
| `SMELL_YOGURT_1` | Mild and milky-sour, like plain yogurt. | 60 |
| `SMELL_YOGURT_2` | A soft, creamy tang. Plain yogurt, more or less. | 60 |
| `SMELL_YOGURT_3` | Like a freshly opened tub of yogurt. | 60 |
| `SMELL_YOGURT_MEANING` | The bacteria are at work. Lactic acid gives that yogurt note. | 90 |

`pleasantly_tangy`: around peak.

| Key | Text | Max |
|---|---|---|
| `SMELL_PLEASANTLY_TANGY_TITLE` | Tangy | 20 |
| `SMELL_PLEASANTLY_TANGY_NOTE` | tang | 19 |
| `SMELL_PLEASANTLY_TANGY_1` | A bright, clean tang with a little sweetness behind it. | 60 |
| `SMELL_PLEASANTLY_TANGY_2` | Pleasantly sour, like the crumb of a good sourdough. | 60 |
| `SMELL_PLEASANTLY_TANGY_3` | Tangy and lively. Your nose will want another go. | 60 |
| `SMELL_PLEASANTLY_TANGY_MEANING` | Around its peak, or just past it. The smell bakers hope for. | 90 |

`strongly_acidic`: hungry.

| Key | Text | Max |
|---|---|---|
| `SMELL_STRONGLY_ACIDIC_TITLE` | Very sour | 20 |
| `SMELL_STRONGLY_ACIDIC_NOTE` | vinegar | 19 |
| `SMELL_STRONGLY_ACIDIC_1` | Sharp and sour, like vinegar. | 60 |
| `SMELL_STRONGLY_ACIDIC_2` | Strongly sour. It catches the back of your nose. | 60 |
| `SMELL_STRONGLY_ACIDIC_3` | Vinegar-sharp, with not much sweetness left. | 60 |
| `SMELL_STRONGLY_ACIDIC_MEANING` | Hungry. Acid builds up once the food runs out. Normal. Feed it. | 90 |

`alcohol`: hungry.

| Key | Text | Max |
|---|---|---|
| `SMELL_ALCOHOL_TITLE` | Boozy | 20 |
| `SMELL_ALCOHOL_NOTE` | beer | 19 |
| `SMELL_ALCOHOL_1` | Boozy, like stale beer. | 60 |
| `SMELL_ALCOHOL_2` | A whiff of alcohol, like cheap wine. | 60 |
| `SMELL_ALCOHOL_3` | Sharp and boozy. Hard to miss. | 60 |
| `SMELL_ALCOHOL_MEANING` | Hungry. Alcohol builds up when food runs low. Normal. Feed it. | 90 |

D-075 (Phase 5): `_3` lost its "morning after a party" allusion, a drinking-culture reference this game doesn't need. Beer and wine in `_1` and `_2` stay, as real bakers' words for hooch. "Boozy" and "alcohol" are accurate (scientist: hooch is mostly water and alcohol, SCI §1, §6, §8). Never compare it to rubbing alcohol, which is a different alcohol.

`acetone`: very hungry.

| Key | Text | Max |
|---|---|---|
| `SMELL_ACETONE_TITLE` | Nail polish remover | 20 |
| `SMELL_ACETONE_NOTE` | nail polish remover | 19 |
| `SMELL_ACETONE_1` | Sharp and solvent, like nail polish remover. | 60 |
| `SMELL_ACETONE_2` | Sharp and chemical. Nail polish remover, clearly. | 60 |
| `SMELL_ACETONE_3` | Like nail polish remover. Odd, from flour and water. | 60 |
| `SMELL_ACETONE_MEANING` | Very hungry. Odd, but normal. A feed or two clears it. | 90 |

`cheesy`: young starter (`maturity` below 0.33, spec §14.1).

| Key | Text | Max |
|---|---|---|
| `SMELL_CHEESY_TITLE` | Cheesy | 20 |
| `SMELL_CHEESY_NOTE` | parmesan | 19 |
| `SMELL_CHEESY_1` | A little cheesy, like parmesan rind. | 60 |
| `SMELL_CHEESY_2` | Faintly cheesy. A bit like old socks, honestly. | 60 |
| `SMELL_CHEESY_3` | Cheesy and slightly funky, like a cheese counter. | 60 |
| `SMELL_CHEESY_MEANING` | Normal for a young starter. It fades as it matures. | 90 |

`musty`: warning sign. Its meaning line never fades.

| Key | Text | Max |
|---|---|---|
| `SMELL_MUSTY_TITLE` | Musty | 20 |
| `SMELL_MUSTY_NOTE` | damp cellar | 19 |
| `SMELL_MUSTY_1` | Musty, like a damp cellar. | 60 |
| `SMELL_MUSTY_2` | A stale, musty note, like damp cardboard. | 60 |
| `SMELL_MUSTY_3` | Damp and musty, under the sourness. | 60 |
| `SMELL_MUSTY_MEANING` | A warning sign. Check the surface first: fuzz or color means discard. If none, feed it. | 90 |

### 5.4 Faint and moldy

| Key | Text | Max |
|---|---|---|
| `SMELL_FAINT_TITLE` | Very faint | 20 |
| `SMELL_FAINT_1` | Barely anything. The cold keeps its smells to itself. | 60 |
| `SMELL_FAINT_2` | Faint and cool. A ghost of tang, not much more. | 60 |
| `SMELL_FAINT_MEANING` | It's cold, so everything slows down, smells included. | 90 |
| `SMELL_FAINT_MILD_1` | Mild and mixed. A little flour, a little yeast. | 60 |
| `SMELL_FAINT_MILD_2` | Soft and quiet. Flour and a touch of yeast. | 60 |
| `SMELL_FAINT_MILD_MEANING` | A mild smell is normal. It grows as the starter works. | 90 |
| `SMELL_MOLDY_TITLE` | Best not | 20 |
| `SMELL_MOLDY_BODY` | No need to sniff a moldy jar. The surface says enough. Please discard it. | 90 |

`SMELL_FAINT_<n>` and `SMELL_FAINT_MILD_<n>` use `n = 1 + feed_count % 2`. **Which set (spec §13.1 `faint_cause`):** `cold` (below about 11 °C) uses `SMELL_FAINT_*`. `mild` (a normal-temperature starter early in a rise) uses `SMELL_FAINT_MILD_*`. The cold lines are never used for `mild`. `SMELL_FAINT_TITLE` serves both. `SMELL_TRY_INSPECT` shows only for `faint`, never with `musty`, which gets the Inspect button alone so the warning isn't softened.

### 5.5 A dry crumb (Phase 6D)

A crumb doesn't ferment, so its food is untouched and it smells strongly of `wet_flour` (spec §13, p stays near 0). `alcohol` and `acetone` are exactly 0 in a crumb (spec §22.4, after sci-6d's 3d2ad3e). `musty` comes first from the watch stage, as for any starter (spec §22.9, V29). The title and sensory lines are the descriptor's own. Only the meaning line changes, because `SMELL_WET_FLOUR_MEANING` ("Just fed. The yeast hasn't really got going yet.") would promise a rise that won't come.

| Key | Text | Max |
|---|---|---|
| `SMELL_DRY_MEANING` | Too dry to ferment, so its smell barely changes. Water and flour get it going. | 90 |

- **When:** dry_f < 0.5 (`is_crumb()`, the same test as `dry_crumb` and `crumbly`), in any state, for any primary descriptor and for a faint `mild` result. `SMELL_DRY_MEANING` replaces the meaning line.
- **Not when:** `musty` (its own meaning, which says to check the surface), `moldy` (no sniffing), or a faint `cold` result (its lines are true in the fridge, crumb or not).
- **It never fades** while the starter is a crumb, like `musty`. A player who made a crumb on purpose should still hear what it does.

## 6. Inspection

P0 kinds: `height`, `bubbles`, `surface`. P1: `consistency`, `development` (game-design OD-5). One line per cell. Keys: `INSPECT_<KIND>_<STATE>_OBS` and `_MEAN`. Meaning lines fade after 3 views, except warning and mold lines, which never fade (mechanics §5).

**Shared rules:**
- `dormant` has one observation and two meanings: `_MEAN_COLD` and `_MEAN_STARVED` (same rule as §2).
- `moldy`: `surface` uses its own mold lines. Every other kind shows `INSPECT_ANY_MOLDY_*`.
- Hooch: while `hooch` ≥ 0.10 (visible) and the state is not `unhealthy` or `moldy`, `surface` shows `INSPECT_SURFACE_HOOCH_*` instead of the state's lines. It shows `INSPECT_SURFACE_HOOCH_DARK_*` instead when `hooch` ≥ 0.8, or when `hooch` ≥ 0.10 and `mold_risk` ≥ 0.3 (the watch stage). Those never fade.
- `recovering`: `recovering` overlaps every rise phase, so `bubbles`, `height`, `surface` and `consistency` show the observation for the current `rise_phase`, with `INSPECT_RECOVERING_MEAN` as the meaning line (scientist).
- Flour: at `at_peak`, `surface` uses the flour's `_OBS` override if one exists (`whole_wheat`, `rye`, `spelt`). White bread flour uses the default.
- **A dry crumb (Phase 6D, D-116, D-117).** Keyed on dry_f < 0.5 (`is_crumb()`) in every state, so a crumb reads as a crumb in the fridge and at the watch stage. Observations: `bubbles` uses `INSPECT_BUBBLES_CRUMB_OBS`, `height` uses `INSPECT_HEIGHT_CRUMB_OBS`, `surface` uses `INSPECT_SURFACE_CRUMBLY_OBS` (the shape key `crumbly`, after `fuzzy_spots`, before the rye cracks) and `consistency` uses `INSPECT_CONSISTENCY_DRY_CRUMB_OBS` (the readout `dry_crumb`). Meanings follow the state. A `dormant` crumb uses `INSPECT_<KIND>_DORMANT_MEAN_DRY` for all four kinds **whatever its cause** (in code, the cause used for the keys is `DRY` while `is_crumb()`), so a crumb in the fridge never reads "resting, and can wait". The observation keys above replace the dormant ones. `unhealthy` keeps its warning meanings, and the surface's watch-stage warning (`INSPECT_SURFACE_UNHEALTHY_MEAN` from mold_risk 0.3) still wins. `moldy` keeps its own lines. `development` is unchanged. A crumb's rise stays exactly 1.0, so the risen-`dormant` rule never applies to it.
- **A watery starter (Phase 6D).** The readout `watery` (h_eff ≥ 250, after `slack_soupy`) replaces the `consistency` observation in any state it reads in, `firm_cold` included. Its meaning is `INSPECT_CONSISTENCY_WATERY_MEAN`, except where a rule above already sets one: `unhealthy`'s warning, `recovering`, and a risen `dormant`.

| Key | Text | Max |
|---|---|---|
| `INSPECT_SHEET_TITLE` | Inspect | 26 |
| `INSPECT_CHIP_BUBBLES` | Bubbles | 11 |
| `INSPECT_CHIP_HEIGHT` | Height | 11 |
| `INSPECT_CHIP_SURFACE` | Surface | 11 |
| `INSPECT_CHIP_CONSISTENCY` | Consistency | 11 |
| `INSPECT_CHIP_DEVELOPMENT` | Development | 11 |
| `INSPECT_ANY_MOLDY_OBS` | There's mold on the surface. No need to look closer. | 90 |
| `INSPECT_ANY_MOLDY_MEAN` | Please discard all of it and wash the jar. | 90 |
| `INSPECT_ANY_DORMANT_RISEN_MEAN` | The cold has paused it partway. It will sink slowly while it rests. | 90 |
| `INSPECT_RECOVERING_MEAN` | Weaker than usual for now. Regular feeds rebuild it. | 90 |

### 6.1 Bubbles (P0)

| Key | Text | Max |
|---|---|---|
| `INSPECT_BUBBLES_FRESHLY_FED_OBS` | Hardly any. Just a few air pockets from stirring. | 90 |
| `INSPECT_BUBBLES_FRESHLY_FED_MEAN` | Normal right after a feed. Bubbles come as the yeast wakes up. | 90 |
| `INSPECT_BUBBLES_DEVELOPING_OBS` | A scattering of small bubbles, mostly against the glass. | 90 |
| `INSPECT_BUBBLES_DEVELOPING_MEAN` | Fermentation has started. The rise is on its way. | 90 |
| `INSPECT_BUBBLES_ACTIVE_OBS` | Lots of bubbles, small and medium, all through the jar. | 90 |
| `INSPECT_BUBBLES_ACTIVE_MEAN` | It's making gas steadily. That gas is what raises bread. | 90 |
| `INSPECT_BUBBLES_NEAR_PEAK_OBS` | Big bubbles near the top, a few popping at the surface. | 90 |
| `INSPECT_BUBBLES_NEAR_PEAK_MEAN` | Big bubbles up high mean peak is close. | 90 |
| `INSPECT_BUBBLES_AT_PEAK_OBS` | Bubbles all the way up, some breaking through the dome. | 90 |
| `INSPECT_BUBBLES_AT_PEAK_MEAN` | Peak activity. A great moment to feed it. | 90 |
| `INSPECT_BUBBLES_COLLAPSING_OBS` | Bubbles are bursting, and the top looks pocked. | 90 |
| `INSPECT_BUBBLES_COLLAPSING_MEAN` | The gas is escaping as the food runs out. It's past peak. | 90 |
| `INSPECT_BUBBLES_HUNGRY_OBS` | A few spent bubbles. Most have burst. | 90 |
| `INSPECT_BUBBLES_HUNGRY_MEAN` | It has used up its food. A feed brings the bubbles back. | 90 |
| `INSPECT_BUBBLES_DORMANT_OBS` | Almost none. Maybe one, rising very slowly. | 90 |
| `INSPECT_BUBBLES_DORMANT_MEAN_COLD` | The cold slows everything down. It's resting, and can wait. | 90 |
| `INSPECT_BUBBLES_DORMANT_MEAN_STARVED` | It has waited a long time for food. A feed or two will wake it. | 90 |
| `INSPECT_BUBBLES_UNHEALTHY_OBS` | Very few bubbles, and slow to form. | 90 |
| `INSPECT_BUBBLES_UNHEALTHY_MEAN` | A warning sign. Check the surface, then feed. One feed usually turns it around. | 90 |
| `INSPECT_BUBBLES_CRUMB_OBS` | None at all. It's too dry to make any gas. | 90 |
| `INSPECT_BUBBLES_DORMANT_MEAN_DRY` | Too dry to ferment, so it makes no gas. Water and flour get it going again. | 90 |

### 6.2 Height (P0)

At peak, the observation depends on `peak_rise` (bands in [`events-catalog.md`](events-catalog.md) §3.2) and the meaning is shared.

| Key | Text | Max |
|---|---|---|
| `INSPECT_HEIGHT_FRESHLY_FED_OBS` | Level with the rubber band. | 90 |
| `INSPECT_HEIGHT_FRESHLY_FED_MEAN` | That's the starting line. Watch it climb from here. | 90 |
| `INSPECT_HEIGHT_DEVELOPING_OBS` | Just above the rubber band. | 90 |
| `INSPECT_HEIGHT_DEVELOPING_MEAN` | The rise has begun. | 90 |
| `INSPECT_HEIGHT_ACTIVE_OBS` | Above the band, and climbing. | 90 |
| `INSPECT_HEIGHT_ACTIVE_MEAN` | It's rising steadily. Peak is still to come. | 90 |
| `INSPECT_HEIGHT_NEAR_PEAK_OBS` | High up the jar, and the climb is slowing. | 90 |
| `INSPECT_HEIGHT_NEAR_PEAK_MEAN` | Peak is close. | 90 |
| `INSPECT_HEIGHT_AT_PEAK_SMALL_OBS` | At its peak, not far above the band. | 90 |
| `INSPECT_HEIGHT_AT_PEAK_NEAR_OBS` | At its peak, nearly double its starting height. | 90 |
| `INSPECT_HEIGHT_AT_PEAK_DOUBLE_OBS` | At its peak, about double its starting height. | 90 |
| `INSPECT_HEIGHT_AT_PEAK_BIG_OBS` | At its peak, well over double its starting height. | 90 |
| `INSPECT_HEIGHT_AT_PEAK_MEAN` | Peak: its tallest point, just before it falls. Feed it now. | 90 |
| `INSPECT_HEIGHT_COLLAPSING_OBS` | Dropped from its high point. Streaks on the glass show how tall it got. | 90 |
| `INSPECT_HEIGHT_COLLAPSING_MEAN` | It peaked and is falling back. A good time to feed. | 90 |
| `INSPECT_HEIGHT_HUNGRY_OBS` | Sunk back down, with streaks high on the glass. | 90 |
| `INSPECT_HEIGHT_HUNGRY_MEAN` | It rose and fell. The food is gone. | 90 |
| `INSPECT_HEIGHT_DORMANT_OBS` | Barely above the band, and not moving. | 90 |
| `INSPECT_HEIGHT_DORMANT_MEAN_COLD` | The cold keeps it low and still. It'll rise again once it's warm and fed. | 90 |
| `INSPECT_HEIGHT_DORMANT_MEAN_STARVED` | It has run out of energy. A feed or two will get it rising. | 90 |
| `INSPECT_HEIGHT_UNHEALTHY_OBS` | Flat. It has barely risen in a while. | 90 |
| `INSPECT_HEIGHT_UNHEALTHY_MEAN` | A warning sign. Check the surface, then feed it. | 90 |
| `INSPECT_HEIGHT_CRUMB_OBS` | Level with the rubber band, and not moving. | 90 |
| `INSPECT_HEIGHT_DORMANT_MEAN_DRY` | Too dry to rise. It needs water and flour, then it can climb again. | 90 |

### 6.3 Surface (P0)

The surface is where the player learns the real discard rule, so its warning and mold lines never fade.

| Key | Text | Max |
|---|---|---|
| `INSPECT_SURFACE_FRESHLY_FED_OBS` | Smooth, flat and a little glossy. | 90 |
| `INSPECT_SURFACE_FRESHLY_FED_MEAN` | Freshly fed. Nothing to see yet. | 90 |
| `INSPECT_SURFACE_DEVELOPING_OBS` | Mostly smooth, with a few pinprick bubbles. | 90 |
| `INSPECT_SURFACE_DEVELOPING_MEAN` | Things are starting. | 90 |
| `INSPECT_SURFACE_ACTIVE_OBS` | Bumpy and bubbly, starting to dome. | 90 |
| `INSPECT_SURFACE_ACTIVE_MEAN` | Good, steady activity. | 90 |
| `INSPECT_SURFACE_NEAR_PEAK_OBS` | Domed, with bubbles stretching the top. | 90 |
| `INSPECT_SURFACE_NEAR_PEAK_MEAN` | Nearly at its peak. | 90 |
| `INSPECT_SURFACE_AT_PEAK_OBS` | A full, rounded dome, freckled with bubbles. | 90 |
| `INSPECT_SURFACE_AT_PEAK_WHOLE_WHEAT_OBS` | A rounded dome, tan and flecked, freckled with bubbles. | 90 |
| `INSPECT_SURFACE_AT_PEAK_RYE_OBS` | A low top, cracked and pitted with bubbles. | 90 |
| `INSPECT_SURFACE_AT_PEAK_SPELT_OBS` | A low, soft dome, freckled with bubbles. | 90 |
| `INSPECT_SURFACE_RISING_RYE_OBS` | No dome. The top is opening into cracks as it rises. | 90 |
| `INSPECT_SURFACE_SUNKEN_RYE_OBS` | The cracked top has sunk a little, and the cracks are softening. | 90 |
| `INSPECT_SURFACE_AT_PEAK_MEAN` | The dome means peak. A great moment to feed. | 90 |
| `INSPECT_SURFACE_COLLAPSING_OBS` | The dome has sunk in the middle, wrinkled and pocked. | 90 |
| `INSPECT_SURFACE_COLLAPSING_MEAN` | Past peak. It's falling back. | 90 |
| `INSPECT_SURFACE_HUNGRY_OBS` | Flat and sunken, pocked with burst bubbles. | 90 |
| `INSPECT_SURFACE_HUNGRY_MEAN` | Hungry. Feed it when it suits you. | 90 |
| `INSPECT_SURFACE_DORMANT_OBS` | Flat and still. | 90 |
| `INSPECT_SURFACE_DORMANT_MEAN_COLD` | Resting in the cold. That's what the fridge is for. | 90 |
| `INSPECT_SURFACE_DORMANT_MEAN_STARVED` | Run down after a long wait. Feed it today. | 90 |
| `INSPECT_SURFACE_HOOCH_OBS` | A layer of grayish liquid on top. That's hooch. | 90 |
| `INSPECT_SURFACE_HOOCH_MEAN` | A hunger sign, and normal. Pour it off or stir it in, then feed. | 90 |
| `INSPECT_SURFACE_HOOCH_DARK_OBS` | A thicker, darker layer of hooch on top. | 90 |
| `INSPECT_SURFACE_HOOCH_DARK_MEAN` | Dark hooch is still a hunger sign, but it has been a while. Feed it today. | 90 |
| `INSPECT_SURFACE_UNHEALTHY_OBS` | A dull, dry skin across the top, maybe with dark liquid. | 90 |
| `INSPECT_SURFACE_UNHEALTHY_MEAN` | Warning sign. Fuzz, or pink or orange color, means discard. If none, feed it now. | 90 |
| `INSPECT_SURFACE_MOLDY_FUZZ_OBS` | Fuzzy spots on the surface. That's mold. | 90 |
| `INSPECT_SURFACE_MOLDY_TINT_OBS` | Fuzzy spots of mold, and pink or orange spoilage. | 90 |
| `INSPECT_SURFACE_MOLDY_MEAN` | It can't be saved. Discard all of it, even parts that look clean. | 90 |
| `INSPECT_SURFACE_CRUMBLY_OBS` | Lumpy and floury, like damp crumbs. No shine and no bubbles. | 90 |
| `INSPECT_SURFACE_DORMANT_MEAN_DRY` | Too dry to grow. Add water and flour soon. | 90 |

`INSPECT_SURFACE_MOLDY_TINT_OBS` is unused in v0 (art shows no tint), kept unused. D-026: no tint in the MVP.

`INSPECT_SURFACE_CRUMBLY_OBS` describes only what's there, so it stands beside any meaning: `_DORMANT_MEAN_DRY`, the watch-stage warning, or `unhealthy`'s. Mold signs show on a crumb exactly as on a paste (spec §22.9), and `fuzzy_spots` always wins.

### 6.4 Consistency (P1)

`dormant` splits its observation too: cold is firm, starved is runny (acid, scientist). When the readout is `stiff_dough` (an effective hydration under 75%, spec §14; from 6D any feed can make it, not only the old 60% preset), use a `_STIFF_` observation where one exists. Stiff starter is never soupy or pourable. A crumb (`dry_crumb`) and a watery starter (`watery`) use their own lines below, by the rules in §6.

| Key | Text | Max |
|---|---|---|
| `INSPECT_CONSISTENCY_FRESHLY_FED_OBS` | Thick and smooth, like pancake batter. | 90 |
| `INSPECT_CONSISTENCY_FRESHLY_FED_MEAN` | Fresh flour and water, just mixed in. | 90 |
| `INSPECT_CONSISTENCY_DEVELOPING_OBS` | Still thick, with a few small air pockets. | 90 |
| `INSPECT_CONSISTENCY_DEVELOPING_MEAN` | Mostly fresh food so far. Give it time. | 90 |
| `INSPECT_CONSISTENCY_ACTIVE_OBS` | Softer and airier as it fills with gas. | 90 |
| `INSPECT_CONSISTENCY_ACTIVE_MEAN` | Good activity. It's on track. | 90 |
| `INSPECT_CONSISTENCY_NEAR_PEAK_OBS` | Light and spongy. It stretches a little off the spoon. | 90 |
| `INSPECT_CONSISTENCY_NEAR_PEAK_MEAN` | Strands are forming. A sign of a strong rise. | 90 |
| `INSPECT_CONSISTENCY_AT_PEAK_OBS` | Light, stretchy and webby, like marshmallow fluff. | 90 |
| `INSPECT_CONSISTENCY_AT_PEAK_MEAN` | This texture means it's strong and ready. | 90 |
| `INSPECT_CONSISTENCY_COLLAPSING_OBS` | Looser now. The web is breaking down. | 90 |
| `INSPECT_CONSISTENCY_COLLAPSING_MEAN` | Acid and time soften it as the food runs out. Feed soon. | 90 |
| `INSPECT_CONSISTENCY_HUNGRY_OBS` | Thin and soupy, almost pourable. | 90 |
| `INSPECT_CONSISTENCY_HUNGRY_MEAN` | A hungry starter goes runny. A feed thickens it again. | 90 |
| `INSPECT_CONSISTENCY_DORMANT_OBS_COLD` | Firm and cold. | 90 |
| `INSPECT_CONSISTENCY_DORMANT_OBS_STARVED` | Thin and runny. | 90 |
| `INSPECT_CONSISTENCY_DORMANT_MEAN_COLD` | The cold keeps it firm and quiet. | 90 |
| `INSPECT_CONSISTENCY_DORMANT_MEAN_STARVED` | It has waited a long time. Feed it to bring it round. | 90 |
| `INSPECT_CONSISTENCY_UNHEALTHY_OBS` | Soft and flat under a dry skin. | 90 |
| `INSPECT_CONSISTENCY_UNHEALTHY_MEAN` | A warning sign. Check the surface, then feed it. | 90 |
| `INSPECT_CONSISTENCY_FRESHLY_FED_STIFF_OBS` | Firm, like a soft bread dough. | 90 |
| `INSPECT_CONSISTENCY_NEAR_PEAK_RYE_OBS` | Airy and bubbly, a little pasty, like a thick mousse. | 90 |
| `INSPECT_CONSISTENCY_NEAR_PEAK_RYE_MEAN` | Rye makes a bubbly paste, not strands. Bubbles are the sign. | 90 |
| `INSPECT_CONSISTENCY_AT_PEAK_RYE_OBS` | Bubbly and pasty, like wet clay full of bubbles. No strands. | 90 |
| `INSPECT_CONSISTENCY_COLLAPSING_RYE_OBS` | Looser now. The bubbly paste is settling. | 90 |
| `INSPECT_CONSISTENCY_AT_PEAK_STIFF_OBS` | Puffy and spongy, like a well-risen dough. | 90 |
| `INSPECT_CONSISTENCY_HUNGRY_STIFF_OBS` | Softer and sticky, but it still holds its shape. | 90 |
| `INSPECT_CONSISTENCY_DORMANT_STIFF_OBS_STARVED` | Soft and sticky. | 90 |
| `INSPECT_CONSISTENCY_DRY_CRUMB_OBS` | Dry and crumbly, more loose flour than paste. | 90 |
| `INSPECT_CONSISTENCY_DORMANT_MEAN_DRY` | Too dry to eat its food or rise, even when warm. It needs water and flour. | 90 |
| `INSPECT_CONSISTENCY_WATERY_OBS` | Thin and pourable, thinner than pancake batter. | 90 |
| `INSPECT_CONSISTENCY_WATERY_MEAN` | So much water that gas slips out, so it rises less. More flour thickens it. | 90 |

The `_RYE_` lines replace the `NEAR_PEAK`, `AT_PEAK` and `COLLAPSING` lines when the sim's consistency readout is `airy_pasty` (rye share at least 0.5, spec §14). The `NEAR_PEAK` meaning is replaced too. The `AT_PEAK` and `COLLAPSING` meaning lines are unchanged because they name no strands. No rye line mentions strands, stretch or a web, except to say there are none.

### 6.5 Development (P1)

Keyed by maturity stage (progression §2), not by state. Overlays win in this order: `moldy`, then `unhealthy`, then weakened (`recovering`, or `vigor` below 0.6), then the stage.

| Key | Text | Max |
|---|---|---|
| `INSPECT_DEVELOPMENT_YOUNG_OBS` | Young. A little slower and lower for now, and sometimes a cheesy smell. | 90 |
| `INSPECT_DEVELOPMENT_YOUNG_MEAN` | Normal for a young starter. Regular feeds build it up. | 90 |
| `INSPECT_DEVELOPMENT_STEADY_OBS` | Steady, past the young stage. The cheesy smell young starters can have is gone. | 90 |
| `INSPECT_DEVELOPMENT_STEADY_MEAN` | Maturing nicely. Keep doing what you're doing. | 90 |
| `INSPECT_DEVELOPMENT_MATURE_OBS` | Mature and well established. Being young no longer holds its rise back. | 90 |
| `INSPECT_DEVELOPMENT_MATURE_MEAN` | A mature starter, strong enough to raise bread. | 90 |
| `INSPECT_DEVELOPMENT_SEASONED_OBS` | Seasoned, with a long history. It has seen a few things. | 90 |
| `INSPECT_DEVELOPMENT_SEASONED_MEAN` | A seasoned starter. The kind people hand down. | 90 |
| `INSPECT_DEVELOPMENT_WEAKENED_OBS` | Weaker than usual after a hard stretch. | 90 |
| `INSPECT_DEVELOPMENT_WEAKENED_MEAN` | Regular feeds at room temperature rebuild it. | 90 |
| `INSPECT_DEVELOPMENT_UNHEALTHY_OBS` | Run down, with warning signs. | 90 |
| `INSPECT_DEVELOPMENT_UNHEALTHY_MEAN` | Check the surface, then feed it. It can still recover. | 90 |

Phase 5 fix (designer's OD-46 note, scientist-checked 2026-12-03): the stage lines show at any vigor from 0.6 to 1, so they no longer compare rises with the young days (a drop in vigor can undo that). `MATURE_OBS` no longer says "doubles" (rye peaks at about 1.66x, spec V5) or "bounces back" (that's vigor recovery, spec §9, not maturity). `SEASONED_OBS` no longer says "dependable", because `seasoned` has no sim effect.

## 7. Feed sheet

> **Phase 6D (D-115):** Feed opens the counter (§7.4), and the sheet and 6C's step flow retire. Their keys stay in the catalog until wave 3 deletes them (the list is at the end of §7.4). `FEED_BTN_DO_IT`, `FEED_DONE_TITLE`, `FEED_FIT_FRIDGE`, `FEED_EARLY_NOTE`, `FEED_RESCUE_NOTE`, `HAND_TOAST_STOPPED`, `HAND_A11Y_CLOSE` and the `FLOUR_*` names stay in use.

Flow (ux §8, mechanics §2): the sheet opens with last time's choices preselected. The common path is Feed, then Mix (from Phase 6C, "Do it for me", §7.3).

**Feeding is always now (D-087).** Mix feeds at once, and so does a hand feed when its lid goes back on. The sheet asks how much to feed, never when, and the forecast line says when the peak should come. No string on the sheet suggests that the feed itself happens later. "Later" may describe the peak, never the feed.

| Key | Text | Max |
|---|---|---|
| `FEED_SHEET_TITLE` | Feed | 26 |
| `FEED_SAME_AS_LAST` | Same as last time | 18 |
| `FEED_AMOUNT_QUESTION` | How much to feed? | 26 |
| `FEED_AMOUNT_LIGHT_TITLE` | Light | 14 |
| `FEED_AMOUNT_MEDIUM_TITLE` | Medium | 14 |
| `FEED_AMOUNT_HEARTY_TITLE` | Hearty | 14 |
| `FEED_AMOUNT_LINE` | Keep {keep_g} g. Add {flour_g} g flour, {water_g} g water. | 60 |
| `FEED_FIT_FRIDGE` | It'll barely rise in the cold. It picks up once it warms up. | 60 |
| `FEED_EARLY_NOTE` | Still rising. Fine to feed, but the next peak comes later. | 60 |
| `FEED_RESCUE_NOTE` | Good call. Fresh food gives it a clean start. | 60 |
| `FEED_ROUTINE_NOTE` | Feeding about once a day? A hearty feed lasts longest. | 60 |
| `FEED_HOOCH_PROMPT` | Hooch on top. Pour it off, or stir it in? | 60 |
| `FEED_HOOCH_NOTE` | Either is fine. Stirring it in just makes it a bit runnier. | 60 |
| `FEED_HOOCH_POUR` | Pour off | 18 |
| `FEED_HOOCH_STIR` | Stir in | 18 |
| `FEED_STEP_HOOCH` | Hooch | 14 |
| `FEED_STEP_FLOUR` | Flour | 14 |
| `FEED_STEP_HYDRATION` | Water | 14 |
| `FEED_BTN_BY_HAND` | By hand | 18 |
| `FEED_BTN_DO_IT` | Do it for me | 18 |
| `FEED_LAST_TIME_TITLE` | Last time | 14 |
| `FEED_LAST_TIME_VALUE` | {keep_g} · {flour_g} · {water_g} g | 24 |
| `FEED_SKIP_ANIM_BTN` | Skip | 18 |
| `FEED_DONE_TITLE` | Fed | 26 |

**Amount tiles (Phase 6, D-087, D-090).** Three tiles, left to right: `light` "Light" (1:1:1), `medium` "Medium" (1:2:2) and `hearty` "Hearty" (1:5:5), about 150 g in all. The ids are UI-only and never saved (game-designer). The key is `FEED_AMOUNT_<ID>_TITLE`, so a new id needs a new title row here. Each tile shows its title over the ratio, a value with no key. The words name the size of the meal next to the starter, so "Hearty" (keep less, feed more) is the one that takes longest to peak. They make no claim about speed, flavor or strength, which the forecast line covers. No tile ever shows a forecast: a time on a tile is the misreading D-087 removes.

| id | Kept / flour / water at 60% | at 100% | at 125% |
|---|---|---|---|
| `light` | 58 / 58 / 35 g | 50 / 50 / 50 g | 46 / 46 / 58 g |
| `medium` | 36 / 72 / 43 g | 30 / 60 / 60 g | 27 / 54 / 68 g |
| `hearty` | 17 / 85 / 50 g | 14 / 70 / 70 g | 12 / 60 / 75 g |

- **The grams** show in the pinned footer, which is two lines (ux): `FEED_AMOUNT_LINE`, then `FORECAST_LINE`. `{keep_g}`, `{flour_g}` and `{water_g}` are the preview's `kept_g`, `flour_g` and `water_g`, whole grams, so a stiff light feed reads "Keep 58 g. Add 58 g flour, 35 g water." "Keep 50 g" is the discard said the way a baker weighs it, so there is no separate "Take out" line. When the starter weighs no more than the amount to keep, it keeps all of it and the feed goes ahead (D-090), and `kept_g` is what it really keeps.
- **`FEED_ROUTINE_NOTE`** (D-090) takes the old routine hint's place and condition (mechanics §2.2: the last 3 feeds each at least 20 h apart, this feed's peak under 10 h, at most once a week), and shows only when the selected tile isn't `hearty`. It is advice about amounts, never about when to feed, and it never counts time away. "Hearty" in the line is the tile's word, so the two change together.
- `FEED_FIT_FRIDGE` (reworded in Phase 6) explains why the fridge has no forecast line. It no longer says "Feed it when it comes out", which read as advice to feed later. It still never blocks Mix. Scientist-checked 2026-12-06 against the reference model: fed and chilled, it still has about half its fresh food after a day, and a fridge-cold jar takes about 3 h to warm to the counter. After about a week the food is gone, and the status says so.
- `FEED_FIT_TOO_WARM` and `FEED_FIT_TOO_COOL` are retired with no replacement (D-090): they said a ratio missed a schedule window, and with no window there is nothing to miss.

**Retired in Phase 6 (D-087).** Removed from the catalog, in the same merge as `t3-ui`'s new sheet and B7 and `t1-core`'s planner change: `FEED_SCHEDULE_QUESTION`, `FEED_OPTION_SOON_TITLE`, `FEED_OPTION_LATER_TITLE`, `FEED_OPTION_TOMORROW_TITLE`, `FEED_OPTION_SUB`, `FEED_ROUTINE_HINT`, `FEED_FIT_TOO_WARM`, `FEED_FIT_TOO_COOL`, `FEED_STEP_TIMING` (the schedule step's label) and `FEED_EXACT_BTN` ("Pick a ratio", the exact-preset picker the amount tiles replace). `ONBOARD_FEED_SCHEDULE` went too ([`narrative.md`](narrative.md) §8.2). With ux's two-line footer (Phase 6), `FEED_DISCARD_LINE` ("Take out {grams} g first.") and `FEED_DISCARD_NONE` leave too: `FEED_AMOUNT_LINE` says how much to keep. `FEED_SUMMARY` ("Keep {grams} g · {ratio} · {flour}") leaves at the 6A merge, because nothing has used it since the compact sheet (D-095).

Scientist (2026-12-06): `ONBOARD_FEED_AMOUNT` holds (King Arthur's ratio test, science §3; sim at 22 °C: 1:1:1 peaks at 6.2 h, 1:2:2 at 8.3 h, 1:5:5 at 11.2 h). The info line's weight is the starter's mass after the last feed, so no copy calls it exact or says it changes on its own.

Scientist v1 (via `game-designer`): feeding before peak dilutes the starter, so the next peak comes later. Stirring hooch in has no acid effect; it only makes the starter a little wetter. Neither label claims a flavor change.

### 7.1 Flours

| Key | Text | Max |
|---|---|---|
| `FLOUR_WHITE_BREAD` | Bread flour | 14 |
| `FLOUR_WHOLE_WHEAT` | Whole wheat | 14 |
| `FLOUR_RYE` | Rye | 14 |
| `FLOUR_SPELT` | Spelt | 14 |
| `FLOUR_WHITE_BREAD_NOTE` | The mildest. A tall, smooth dome. | 60 |
| `FLOUR_WHOLE_WHEAT_NOTE` | Tan and flecked, with a sourer smell. | 60 |
| `FLOUR_RYE_NOTE` | The sourest. A lower rise and a cracked top. | 60 |
| `FLOUR_SPELT_NOTE` | Looser, with a lower, softer dome. | 60 |

Flour notes follow the scientist's v1 flour character (via `game-designer`): white tallest and mildest, whole wheat tan, flecked and sourer, rye sourest with the lowest rise and a cracked or pitted top, spelt looser with a lower dome.

### 7.2 Hydration presets (P1)

Presets from scientist v1: stiff 60%, standard 100%, loose 125%. No speed or flavor claims.

| Key | Text | Max |
|---|---|---|
| `HYDRATION_STIFF` | Stiff | 14 |
| `HYDRATION_STANDARD` | Standard | 14 |
| `HYDRATION_LOOSE` | Loose | 14 |
| `HYDRATION_STIFF_NOTE` | Water at 60% of the flour. Thick and firm. | 60 |
| `HYDRATION_STANDARD_NOTE` | Equal weights of flour and water. The usual. | 60 |
| `HYDRATION_LOOSE_NOTE` | Water at 125% of the flour. A looser, runnier paste. | 60 |

### 7.3 Feed by hand (Phase 6C, D-088)

The whole feed, the way a baker does it (mechanics §15). Slots are ux §24. The sheet stays the plan and ends in two buttons: `FEED_BTN_BY_HAND` (primary) and `FEED_BTN_DO_IT` (today's quick mix). "Do it for me" is also every step's assist, with the same key. The old `FEED_MIX_BTN` and `FEED_MIX_HOLD` were retired (D-095, D-114) because nothing uses them.

**The Last time row** (mechanics §15.6) is a full-width row above the tiles, shown only when the last feed's grams match no tile: `FEED_LAST_TIME_TITLE` over `FEED_LAST_TIME_VALUE`, which reads "20 · 90 · 90 g" (kept, flour, water). Its grams fill the footer like any tile. The value uses `{keep_g}`, `{flour_g}` and `{water_g}`, not `{flour}`, which is the flour's name everywhere else.

**Steps.** Each step has a title, a prompt, an action button that does the motion while held, and "Do it for me", which lands exactly on the target. In the tour, the B7 do-coach (narrative §8.2) takes the prompt's place.

| Key | Text | Max |
|---|---|---|
| `HAND_STEP_OPEN_TITLE` | Open | 14 |
| `HAND_STEP_HOOCH_TITLE` | Hooch | 14 |
| `HAND_STEP_DISCARD_TITLE` | Discard | 14 |
| `HAND_STEP_FLOUR_TITLE` | Flour | 14 |
| `HAND_STEP_WATER_TITLE` | Water | 14 |
| `HAND_STEP_STIR_TITLE` | Stir | 14 |
| `HAND_STEP_BAND_TITLE` | Rubber band | 14 |
| `HAND_STEP_CLOSE_TITLE` | Lid on | 14 |
| `HAND_STEP_OPEN_PROMPT` | Twist the lid off, or tap it. | 48 |
| `HAND_STEP_HOOCH_PROMPT` | Pour off the hooch, or tap Next to stir it in. | 48 |
| `HAND_STEP_HOOCH_POURING_PROMPT` | Keep pouring, or tap Next to pour off the rest. | 48 |
| `HAND_STEP_DISCARD_PROMPT` | Spoon starter into the bowl until {keep_g} g is left. | 48 |
| `HAND_STEP_DISCARD_ALL_PROMPT` | Keep all {grams} g this time. Nothing to take out. | 48 |
| `HAND_STEP_FLOUR_PROMPT` | Scoop in flour until the scale shows {flour_g} g. | 48 |
| `HAND_STEP_WATER_PROMPT` | Pour in water until the scale shows {water_g} g. | 48 |
| `HAND_STEP_STIR_PROMPT` | Stir it smooth. Wipe the glass above it clean. | 48 |
| `HAND_STEP_BAND_PROMPT` | Slide the band level with the starter. | 48 |
| `HAND_STEP_CLOSE_PROMPT` | Screw the lid on loosely, so gas can escape. | 48 |
| `HAND_ACTION_HOOCH` | Pour it off | 18 |
| `HAND_ACTION_DISCARD` | Spoon out | 18 |
| `HAND_ACTION_FLOUR` | Add flour | 18 |
| `HAND_ACTION_WATER` | Pour water | 18 |
| `HAND_ACTION_STIR` | Stir | 18 |
| `HAND_BTN_NEXT` | Next | 12 |
| `HAND_TARGET_KEEP` | Keep {grams} g | 14 |
| `HAND_TARGET_ADD` | Add {grams} g | 14 |
| `HAND_ON_TARGET` | On target | 12 |
| `HAND_TOAST_STOPPED` | That feed wasn't finished, so the jar is just as it was. | 60 |
| `HAND_A11Y_CLOSE` | Stop this feed | 40 |
| `HAND_A11Y_BACK` | Back to the last step | 40 |
| `HAND_A11Y_PROGRESS` | Step {n} of {total} | 40 |

- **The scale.** The reading is `INFO_WEIGHT` ("{grams} g", §3.7), whole grams, exactly what the sim gets. The target marker is `HAND_TARGET_KEEP` on the discard step and `HAND_TARGET_ADD` on flour and water (the jar is weighed back to 0 before each). `HAND_ON_TARGET` shows when the scale matches. It says where the scale is, not how well the player did: no grades (mechanics §15.3). No copy uses "tare": the B7 coaches say "back at 0" instead.
- **The prompts' grams** are the plan's targets, `{keep_g}`, `{flour_g}` and `{water_g}`, as in `FEED_AMOUNT_LINE`. `HAND_STEP_DISCARD_ALL_PROMPT` replaces the discard prompt when the jar holds no more than the amount to keep, with `{grams}` the whole starter.
- **Hooch.** Pouring is optional. Before any hooch has poured, Next keeps it, to be stirred in at the stir step, and the prompt says so (ux). Once any has poured, Next finishes the pour-off (game-designer, 3508b20), so `HAND_STEP_HOOCH_POURING_PROMPT` replaces the prompt from then on. Both are normal (§7, `FEED_HOOCH_NOTE`), so neither is framed as a mistake. The step only appears when there is hooch.
- **Stir.** Bakers scrape down the jar's sides after stirring, but "scrape" is a banned word (narrative §4.4), because it must never sit near "mold" as advice. The prompt says "wipe the glass above it clean": the inside, above the starter, as bakers do with a spatula (scientist, SCI §12.4). "Smooth" means no dry flour left (mechanics §15.2).
- **Band.** Level with the top of the freshly fed starter, never the top of the jar (SCI §12.4).
- **Close** is the step that applies the feed. "Loosely" and "so gas can escape" are the scientist's words (#12).
- **Stopped.** `HAND_TOAST_STOPPED` shows after ✕ at any step, and on return when a draft was dropped after 10 minutes away (ux §24, mechanics §15.5). It says nothing was lost, so the missing discard doesn't read as a bug.

**Notes at the bounds** (mechanics §15.4). The motion stops or Next waits, and one of these shows in the step's note slot, 2 lines at 150% on the SE. None says "wrong", "too much" or "error", and "Do it for me" always works. `{grams}` is the bound itself, passed by the UI, so the copy never hard-codes the scientist's numbers.

| Key | Text | Max |
|---|---|---|
| `HAND_NOTE_KEEP_MIN` | Keep at least {grams} g, so there's starter to feed. | 50 |
| `HAND_NOTE_KEEP_MAX` | Keep {grams} g or less, to leave room for the feed. | 50 |
| `HAND_NOTE_FLOUR_MIN` | Add at least {grams} g, so it has enough to eat. | 50 |
| `HAND_NOTE_FLOUR_MAX` | That's the most flour, with room left for water. | 50 |
| `HAND_NOTE_WATER_MIN` | Add at least {grams} g, half the flour's weight. | 50 |
| `HAND_NOTE_WATER_MAX` | That's the most water for this much flour. | 50 |
| `HAND_NOTE_TOTAL_MIN` | Add a little more. It needs at least {grams} g in all. | 50 |
| `HAND_NOTE_TOTAL_MAX` | That's all the jar takes. It needs room to rise. | 50 |
| `HAND_NOTE_THIN` | It'll peak sooner and lower, and be hungry sooner. | 50 |
| `HAND_NOTE_BIG` | A big meal. It'll take a long time to peak. | 50 |
| `HAND_BTN_MORE_FLOUR` | Add more flour | 18 |

| Key | `{grams}` | When (mechanics §15.4) |
|---|---|---|
| `HAND_NOTE_KEEP_MIN` | 5 | The spoon comes up empty |
| `HAND_NOTE_KEEP_MAX` | 100 | Over the keep cap, Next waits. A jar holding less keeps all of it, so this never shows then |
| `HAND_NOTE_FLOUR_MIN` | the larger of 10 and half the kept grams | Below the flour floor, Next waits |
| `HAND_NOTE_FLOUR_MAX` | none | Scooping stops at the flour cap |
| `HAND_NOTE_WATER_MIN` | half the flour, rounded up | Below 50% of the flour, Next waits |
| `HAND_NOTE_WATER_MAX` | none | Pouring stops at 150% of the flour. When the 200 g total stops it first (flour at its cap stops water at 100%), show `HAND_NOTE_TOTAL_MAX` instead (scientist) |
| `HAND_NOTE_TOTAL_MIN` | 50 | Under 50 g in all, Next on Water waits. `HAND_BTN_MORE_FLOUR` sits inline and goes back to Flour |
| `HAND_NOTE_TOTAL_MAX` | none | Scooping or pouring stops at 200 g in all |
| `HAND_NOTE_THIN` | none | Soft: less flour than starter kept (thinner than 1:1). Never blocks |
| `HAND_NOTE_BIG` | none | Soft: flour more than 10 times the starter kept (past 1:10). Never blocks |

The soft notes are the scientist's: a feed thinner than 1:1 peaks sooner and lower and gets hungry sooner (mechanics §15.4: 100 + 50 + 50 g peaks at 4.2 h at 1.93x and is hungry by 11 h, against 6.2 h and 12.8 h for 1:1:1). A feed past 1:10 takes a long time to peak (15 to 19 h from a healthy starter, about 30 h from a cold one). "Enough to eat" in `HAND_NOTE_FLOUR_MIN` is the reason for the floor: a tiny feed would be `hungry` right after it.

### 7.4 The counter (Phase 6D, D-115 to D-117)

Feed opens the counter: the jar on the scale, all four flour bags, the jug, the spoon and the bowl. Nothing to pick, any order, any amounts, by hand or by buttons (mechanics §16, ux §25). **The user's rule is that this is a place for experiments.** Numbers are an indication, never guidance, and no line here slows the player down, grades a feed or calls a choice wrong. The checker's usual-range lint (§16) holds "wrong", "should", "too much" and their kin out of every `COUNTER_NOTE_*`, `FEED_EXPECT_*` and `FEED_COMPARE_*` line.

**Controls.** Buttons use their label as their `accessibility_name`. ✕ keeps `HAND_A11Y_CLOSE`, and "Do it for me" keeps `FEED_BTN_DO_IT`. The flour tray's chips use the `FLOUR_*` names (§7.1).

| Key | Text | Max |
|---|---|---|
| `COUNTER_BTN_POUR_OUT` | Pour out | 10 |
| `COUNTER_BTN_FLOUR` | Flour | 10 |
| `COUNTER_BTN_WATER` | Water | 10 |
| `COUNTER_BTN_STIR` | Stir | 10 |
| `COUNTER_BTN_LID_OFF` | Lid off | 12 |
| `COUNTER_BTN_LID_ON` | Lid on | 12 |
| `COUNTER_BTN_SKIP` | Skip | 12 |
| `COUNTER_HANDLE` | Tap for buttons | 16 |

`COUNTER_BTN_LID_ON` is its own key rather than `LID_BTN_CLOSE` ("Put lid on", §3.8), so the pill row's two lid labels match ("Lid off", "Lid on") and the 6B pill can change without touching the counter.

**The live plate** (ux §25.7). Line 1 is the ratio, built by code as `{ratio_text}` (" : " between parts, mechanics §16.4's rounding), then " · ", then `COUNTER_LINE_WATER`. The middle dot is code's joiner, because the doc tables trim a leading space. Before anything is added, line 1 is `COUNTER_LINE_START`, and there's no water part while there's no flour. Line 2, only with 2 or more flours in this feed, is one `COUNTER_LINE_SHARE` per flour, largest first, joined with " · ". The shares are whole percents summing to 100 (largest remainder, at least 1% for any flour present, mechanics §16.4). The flour names are the `FLOUR_*` names, with no short forms, since ux measured "Bread flour 50% · Whole wheat 50%" on one line.

| Key | Text | Max |
|---|---|---|
| `COUNTER_LINE_START` | Just starter | 20 |
| `COUNTER_LINE_WATER` | {pct}% water | 14 |
| `COUNTER_LINE_SHARE` | {flour} {pct}% | 18 |

**The note slot** holds one note at a time, in ux §25.7's order: a limit, the usual-range words, the routine note, last time, then the usual next move.

*The usual-range words* (spec §22.7, mechanics §16.5). At most one ratio word and one hydration word, joined with " · " by code, ratio first ("Small feed · Runny"). For the hydration word, `_DRY` (the sim's own test, dry_f < 0.5) wins over `_STIFF`. Inside 1:1 to 1:10 and 60 to 125%, nothing shows. A tap on the slot while a word shows gives that word's `_TAP` line in the same slot, in at most 2 lines (ux §25.7, QA-P6-46). A third line would reach the highest prop on the SE 3, so the Max is 86 characters, and the checker also wraps each `_TAP` line with Figtree's own widths at 16 pt and fails it past 2 lines at 307 pt (the SE's 311 less a 4 pt margin, §16). With two words, the tap lines show one at a time (ux §25.7): the first tap shows the ratio's line, the second the hydration's, and a third brings the words back. Each says what the proportion does, never that it's wrong. A stiff starter (Italian lievito madre is about 50%) and a 125% liquid levain are both real traditions (mechanics §16.5, sci-6d).

| Key | Text | Max |
|---|---|---|
| `COUNTER_NOTE_SMALL_FEED` | Small feed | 18 |
| `COUNTER_NOTE_BIG_FEED` | Big feed | 18 |
| `COUNTER_NOTE_STIFF` | Stiff | 18 |
| `COUNTER_NOTE_RUNNY` | Runny | 18 |
| `COUNTER_NOTE_DRY` | Too dry to rise | 18 |
| `COUNTER_NOTE_SMALL_FEED_TAP` | Less flour than starter. It peaks sooner and lower, and gets hungry sooner. | 86 |
| `COUNTER_NOTE_BIG_FEED_TAP` | Over ten times its weight in flour. A little starter in lots of food peaks late. | 86 |
| `COUNTER_NOTE_STIFF_TAP` | Stiff, like a soft dough. It makes little hooch and turns a bit more sour. | 86 |
| `COUNTER_NOTE_RUNNY_TAP` | Runny, like a thin batter. Gas slips out, so it rises less and makes more hooch. | 86 |
| `COUNTER_NOTE_DRY_TAP` | Too dry to reach its food, so it can't rise. Water wakes it. Add water and flour soon. | 86 |

Science (sci-6d, spec §22.4, §22.5, §22.7): small, sooner and lower and hungry sooner; big, a long wait to peak; stiff, little or no hooch and a bit more sour. No stiff line claims a height or a speed, because at 1:1 and 22 °C, 60% and 100% both peak at about 6.2 h (science §12.6), and 40 to 60% peaks taller than 100% but 33% peaks lower (1.89x against 2.18x, sci-6d). Runny, gas escapes so it rises less, more hooch, and food lasts about as long (so no runny line says "hungry sooner"). Dry: under an effective 30% the culture can't reach its food. Water alone wakes a young crumb (spec V29), and a feed brings it back.

*Limits, last time and the routine note.*

| Key | Text | Max |
|---|---|---|
| `COUNTER_NOTE_FULL` | That's full. The rest is room to rise. | 40 |
| `COUNTER_NOTE_SCRAPE` | The last little bit clings to the glass. | 40 |
| `COUNTER_NOTE_LAST_TIME` | Last time: {ratio_text}, {pct}% water | 40 |
| `COUNTER_NOTE_ROUTINE` | Once a day? Keep less and feed more. | 40 |

- `COUNTER_NOTE_FULL` at 200 g in the jar, and `COUNTER_NOTE_SCRAPE` at the 5 g that always stays (ux §25.8). Both are facts about the jar, never errors. "Scrape" stays banned (§7.3), so the second says "clings".
- `COUNTER_NOTE_LAST_TIME` shows when the counter opens, so "Do it for me" is never a mystery. It shows last time's ratio and the jar's hydration then. It doesn't show before the player's first feed ever (the B7 tour), because there is no last time.
- `COUNTER_NOTE_ROUTINE` replaces `FEED_ROUTINE_NOTE` under game-designer's rule (mechanics §2.2, progression §2): the last 3 feeds each at least 20 h apart, the last feed's flour ÷ kept under 3.2, its forecast peak under 10 h, at most once in 7 days. It drops "hearty" and points at more flour for the starter kept. It's about feeding rhythm, never a time of day or time away.

*The usual next move* (mechanics §16.6, ux §25.7 row 5). After 3 s with no touch, and always in B7. Moves already done are skipped, so a player who went their own way gets the next move that still makes sense, never a correction. `{keep_g}`, `{flour_g}` and `{water_g}` are the "Do it for me" targets, whole grams. `COUNTER_HINT_FLOUR`'s `{flour}` and `{flour_g}` are the first bag still short and its target. The hints are worded for both hands and buttons, because the buttons may be hidden.

| Key | Text | Max |
|---|---|---|
| `COUNTER_HINT_LID_OFF` | Start by taking the lid off. | 40 |
| `COUNTER_HINT_HOOCH` | Hooch on top. Pour it off or stir it in. | 40 |
| `COUNTER_HINT_POUR_OUT` | Pour some out, down to about {keep_g} g. | 40 |
| `COUNTER_HINT_FLOUR` | {flour} next, about {flour_g} g. | 40 |
| `COUNTER_HINT_WATER` | Water next, about {water_g} g. | 40 |
| `COUNTER_HINT_STIR` | Give it a stir to mix it all in. | 40 |
| `COUNTER_HINT_LID_ON` | Lid back on when you're ready. | 40 |

**Tooltips and pour tags** (ux §25.4, §25.5). A tap on a prop shows its tooltip for 1.5 s: what it is and its verb. The pour tag counts this pour. `COUNTER_TAG_OUT` starts with a true minus sign (U+2212). Figtree's character map has it (checked 2026-12-18), but ux confirms it in the running scene.

| Key | Text | Max |
|---|---|---|
| `COUNTER_TIP_BAG` | {flour}. Hold the bag to pour. | 48 |
| `COUNTER_TIP_JUG` | Water. Hold the jug to pour. | 48 |
| `COUNTER_TIP_JAR` | Drag sideways to pour. Up or down sets the band. | 48 |
| `COUNTER_TIP_SPOON` | Hold the spoon, then draw circles to stir. | 48 |
| `COUNTER_TIP_BAND` | The band marks the start. Drag to move it. | 48 |
| `COUNTER_TIP_LID_ON_JAR` | Twist to take the lid off. | 48 |
| `COUNTER_TIP_LID_RESTING` | Drag it back onto the jar when you're done. | 48 |
| `COUNTER_TAG_ADD` | {flour} +{grams} g | 20 |
| `COUNTER_TAG_WATER` | Water +{grams} g | 20 |
| `COUNTER_TAG_OUT` | −{grams} g | 20 |
| `COUNTER_TAG_HOOCH` | Hooch | 20 |

**The skip path's coach** (ux §25.10). One read coach on the first counter visit outside the tour, dismissed by any touch. B7's coaches are in [`narrative.md`](narrative.md) §8.2.

| Key | Text | Max |
|---|---|---|
| `COUNTER_COACH_FIRST` | Any order, any amounts, by hand or with the buttons. The lid going back on finishes it. | 90 |

**The result card** (mechanics §16.8, §16.9). The title stays `FEED_DONE_TITLE` and the body the forecast (`FORECAST_LINE`, or `FEED_FIT_FRIDGE` in the fridge), as today. Under it, at most two more lines, so the card holds at most 3 copy lines of up to 2 lines each (ux §25.9). The starter's reaction line shows only when one of the two is missing. In this order:
1. **The timing comparison (E2, OD-19 accepted in D-116).** When this feed differs from the last one (progression §5's change rule), compare this feed's forecast peak with the forecast for last time's recipe from the same state at the commit, both with the same `feed_u`, so the difference is the recipe alone (mechanics §16.8, game-designer). Δ = this − last time's, in hours. Under 0.5 h either way: `FEED_COMPARE_SAME`. Otherwise round half away from zero, and use `_LATER` or `_SOONER` with `{hours}` (at least 1). "h" keeps one form for 1 and many, since the catalog has no plurals (§1.1). No comparison in the fridge (no forecast), for a crumb (no peak), or on the first feed ever.
2. **What to expect (E4).** For a feed outside the usual range, one line: `FEED_EXPECT_DRY` first, then the ratio's (`_SMALL_FEED`, `_BIG_FEED`), then the hydration's (`_STIFF`, `_RUNNY`). Information, never a grade. A crumb has no peak to forecast, so `FEED_EXPECT_DRY` takes the forecast's place in the body.

| Key | Text | Max |
|---|---|---|
| `FEED_COMPARE_LATER` | About {hours} h later than last time's recipe would peak. | 60 |
| `FEED_COMPARE_SOONER` | About {hours} h sooner than last time's recipe would peak. | 60 |
| `FEED_COMPARE_SAME` | About the same peak time as last time's recipe. | 60 |
| `FEED_EXPECT_SMALL_FEED` | A small feed. Expect a sooner, lower peak. | 60 |
| `FEED_EXPECT_BIG_FEED` | A big feed. Expect a long wait for the peak. | 60 |
| `FEED_EXPECT_STIFF` | A stiff feed. Expect little hooch, and a bit more sour. | 60 |
| `FEED_EXPECT_RUNNY` | A runny feed. Expect less rise and more hooch. | 60 |
| `FEED_EXPECT_DRY` | Too dry to rise. Water and flour get it going again. | 60 |

**An adjust** (the lid goes on with no flour, but starter was poured out, water went in, or it was stirred) has no result card. Its journal line (§11, `JOURNAL_LOG_ADJUST_*`) shows as an info toast. A canceled counter (✕, or the lid back on with nothing done) keeps `HAND_TOAST_STOPPED` from 6C, only when the jar visibly reverts (ux §25.9).

**Retire in wave 3 (D-115), listed, not deleted.** Each was checked for uses in `src/` and `tests/` on 2026-12-18. Old journal keys never retire (§11).

| Keys | Used today by | Notes |
|---|---|---|
| `FEED_SHEET_TITLE`, `FEED_SAME_AS_LAST`, `FEED_AMOUNT_QUESTION`, `FEED_AMOUNT_LIGHT_TITLE`, `FEED_AMOUNT_MEDIUM_TITLE`, `FEED_AMOUNT_HEARTY_TITLE`, `FEED_AMOUNT_LINE`, `FEED_HOOCH_NOTE`, `FEED_HOOCH_POUR`, `FEED_HOOCH_STIR`, `FEED_STEP_HOOCH`, `FEED_STEP_FLOUR`, `FEED_STEP_HYDRATION`, `FEED_BTN_BY_HAND`, `FEED_LAST_TIME_TITLE`, `FEED_LAST_TIME_VALUE` | `ui/sheets/feed_sheet.gd` (the tile titles by `FEED_AMOUNT_%s_TITLE`), tests `test_phase6c_hand_feed.gd`, `test_lint_14_no_schedule.gd` | The sheet |
| `HYDRATION_STIFF`, `HYDRATION_STANDARD`, `HYDRATION_LOOSE` and their `_NOTE` | `feed_sheet.gd` by `HYDRATION_%s` | The presets gate nothing in 6D (progression §3) |
| `FLOUR_WHITE_BREAD_NOTE`, `FLOUR_WHOLE_WHEAT_NOTE`, `FLOUR_RYE_NOTE`, `FLOUR_SPELT_NOTE`, `FEED_HOOCH_PROMPT` | nothing | Already unused. The `FLOUR_*` names stay |
| `FEED_ROUTINE_NOTE` | `core/game_session.gd`, `sim/feed_preview.gd`, `feed_sheet.gd`, `test_lint_14_no_schedule.gd` | Replaced by `COUNTER_NOTE_ROUTINE` |
| `HAND_STEP_*` (8 titles, 10 prompts), `HAND_ACTION_*` (5), `HAND_BTN_NEXT`, `HAND_TARGET_KEEP`, `HAND_TARGET_ADD`, `HAND_ON_TARGET`, `HAND_BTN_MORE_FLOUR`, `HAND_A11Y_BACK`, `HAND_A11Y_PROGRESS` | `ui/feed/hand_feed_flow.gd`, `ui/feed/hand_step_panel.gd`, `test_phase6c_hand_feed.gd` | 6C's step flow |
| `HAND_NOTE_*` (10) | `sim/feed_draft.gd` (`NOTE_*` constants, returned by `can_advance()`, `limit_key()` and `notes()`), `test_phase6c_contracts.gd::test_the_draft_keys_are_narratives_copy_keys` (checks each is in `en.csv`), `test_phase6c_sim.gd`, `test_prop_hand_feed_draft.gd` | The 6C bounds. Replaced by the usual-range words and the two limits. The counter's UI no longer shows them (`CounterNotes`), but they retire only in the same change that removes those constants and that test (checked 2026-12-19, b51acf6) |
| `ONBOARD_FEED_DISCARD`, `ONBOARD_FEED_AMOUNT`, `ONBOARD_FEED_BY_HAND`, `ONBOARD_HAND_*` (6 left; `ONBOARD_HAND_FLOUR` retired 2026-12-19) | `ui/overlays/onboarding.gd`, `test_onboarding.gd`, `test_phase6c_hand_feed.gd`, `test_lint_14_no_schedule.gd` | B7's sheet and step coaches ([`narrative.md`](narrative.md) §8.2) |

Not on the list: `FEED_SKIP_ANIM_BTN` ("Skip") stays. It's the text of `Overlays/SkipPill` in `ui/ui_root.tscn`, which after 6D still skips the B6 demo and the return time-lapse (T3, D-119). The counter's own Skip is `COUNTER_BTN_SKIP`. `LID_BTN_CLOSE` stays for the 6B lid pill (`hud.gd`). `FEED_BTN_DO_IT`, `FEED_DONE_TITLE`, `FEED_FIT_FRIDGE`, `FEED_EARLY_NOTE`, `FEED_RESCUE_NOTE`, `HAND_TOAST_STOPPED`, `HAND_A11Y_CLOSE`, `ONBOARD_FEED_COACH` and `ONBOARD_FEED_DONE` stay in use.

## 8. Reactions

Toasts after an action. Trait versions are in [`narrative.md`](narrative.md) §7.3.

**Feed result card:** `FORECAST_LINE` (§4), plus the reaction below as an optional second 60-character line (confirmed by ux).

**Feed reaction pick:** fed `at_peak` gives `REACT_FEED_AT_PEAK`. Fed `hungry`, `dormant` or `recovering` gives `REACT_FEED_LATE`. Fed `unhealthy` gives `EVENT_WARNING_SIGNS_OUTCOME_FED`. Otherwise the trait line if revealed, else `REACT_FEED_NEUTRAL_<n>` (§1.4).

| Key | Text | Max |
|---|---|---|
| `REACT_FEED_NEUTRAL_1` | Fed. Flat, smooth and full of possibility. | 60 |
| `REACT_FEED_NEUTRAL_2` | Fresh flour, fresh water. It'll take it from here. | 60 |
| `REACT_FEED_NEUTRAL_3` | Fed. Now the quiet part, where it does all the work. | 60 |
| `REACT_FEED_AT_PEAK` | Fed right at its peak. Nicely timed. | 60 |
| `REACT_FEED_LATE` | Fed. That should perk it up. | 60 |
| `REACT_FRIDGE_OUT_NEUTRAL` | Out of the cold. A feed or two will wake it. | 60 |
| `REACT_MOVE_COUNTER` | Back on the counter. Its usual pace. | 60 |
| `REACT_MOVE_WARM` | Somewhere warmer. A faster rise, and hungry sooner. | 60 |
| `REACT_MOVE_COOL` | A cooler spot. Things will slow down. | 60 |
| `REACT_MOVE_PROOFING` | Into the proofing box. Warm and steady. | 60 |

Moving into the fridge is the `off_to_nap` event ([`events-catalog.md`](events-catalog.md) §4.2).

## 9. Forecast windows

`{window}` is picked from the forecast's peak midpoint, in device local time:

| Midpoint | Key |
|---|---|
| Within 90 min of now | `WINDOW_SOON` |
| Today 05:00 to 10:59 | `WINDOW_THIS_MORNING` |
| Today 11:00 to 13:59 | `WINDOW_LUNCHTIME` |
| Today 14:00 to 16:59 | `WINDOW_THIS_AFTERNOON` |
| Today 17:00 to 20:59 | `WINDOW_THIS_EVENING` |
| Today 21:00 to 23:59 | `WINDOW_TONIGHT` |
| Tomorrow 00:00 to 04:59 | `WINDOW_OVERNIGHT` |
| Tomorrow 05:00 to 10:59 | `WINDOW_TOMORROW_MORNING` |
| Tomorrow 11:00 to 13:59 | `WINDOW_TOMORROW_LUNCHTIME` |
| Tomorrow 14:00 to 16:59 | `WINDOW_TOMORROW_AFTERNOON` |
| Tomorrow 17:00 to 23:59 | `WINDOW_TOMORROW_EVENING` |
| Later | `WINDOW_LATER` |

| Key | Text | Max |
|---|---|---|
| `WINDOW_SOON` | within the hour | 18 |
| `WINDOW_THIS_MORNING` | this morning | 18 |
| `WINDOW_LUNCHTIME` | around lunchtime | 18 |
| `WINDOW_THIS_AFTERNOON` | this afternoon | 18 |
| `WINDOW_THIS_EVENING` | this evening | 18 |
| `WINDOW_TONIGHT` | tonight | 18 |
| `WINDOW_OVERNIGHT` | overnight | 18 |
| `WINDOW_TOMORROW_MORNING` | tomorrow morning | 18 |
| `WINDOW_TOMORROW_LUNCHTIME` | tomorrow lunchtime | 18 |
| `WINDOW_TOMORROW_AFTERNOON` | tomorrow afternoon | 18 |
| `WINDOW_TOMORROW_EVENING` | tomorrow evening | 18 |
| `WINDOW_LATER` | in a day or two | 18 |

## 10. While you were away

Heading, then at most 3 moment rows (oldest first), then the "Now" row, which reuses the status word and hint. Event rows are in [`events-catalog.md`](events-catalog.md). These rows cover moments that aren't events.

| Key | Text | Max |
|---|---|---|
| `AWAY_TITLE` | While you were away | 26 |
| `AWAY_TITLE_LONG` | Welcome back | 26 |
| `AWAY_ROSE` | It rose steadily. | 44 |
| `AWAY_FELL` | It fell back after its peak. | 44 |
| `AWAY_FRIDGE` | It rested in the fridge. Barely a bubble. | 44 |
| `AWAY_RAN_DOWN` | It ran low and went quiet. | 44 |
| `AWAY_RECOVERING` | It's still getting its strength back. | 44 |
| `AWAY_QUIET` | A quiet stretch. Not much changed. | 44 |
| `AWAY_LONG_REST` | A long rest. It mostly just waited. | 44 |
| `AWAY_CAPPED` | After two weeks, it held still until now. | 44 |

`AWAY_TITLE_LONG` replaces the heading after 3 days or more away. It says hello, not how long.

`AWAY_CAPPED` is the D-024 line for an absence longer than 14 days. Show it when `CatchUpResult.capped` is true. It is always kept, as the last moment row before "Now", because the hold comes after everything else that happened. It tells the player the starter stopped changing at the 14-day cap (architecture §5.1) without counting the days or scolding. If the cap ever changes, "two weeks" changes with it.

## 11. Journal

The P0 journal is a read-only log (progression §7). Log lines use the toast length, except the 6D feed lines, which carry blends (120).

| Key | Text | Max |
|---|---|---|
| `JOURNAL_SCREEN_TITLE` | Journal | 26 |
| `JOURNAL_CHAPTER_SINCE` | Since {start_date} | 34 |
| `JOURNAL_LOG_FEED` | Fed {ratio}, {flour}. Kept {grams} g. | 60 |
| `JOURNAL_LOG_FEED_AT_PEAK` | Fed at its peak. {ratio}, {flour}. | 60 |
| `JOURNAL_LOG_FEED_RESCUE` | Fed through the warning signs. | 60 |
| `JOURNAL_LOG_FEED_GRAMS` | {flour}. Kept {keep_g} g, added {flour_g} g flour, {water_g} g water. | 60 |
| `JOURNAL_LOG_FEED_GRAMS_AT_PEAK` | Fed at its peak. Kept {keep_g} g, added {flour_g} g flour, {water_g} g water. | 60 |
| `JOURNAL_LOG_FEED_FREE` | Fed {ratio} at {pct}% water, {flours}. Kept {keep_g} g. | 120 |
| `JOURNAL_LOG_FEED_FREE_AT_PEAK` | Fed at its peak. {ratio} at {pct}% water, {flours}. | 120 |
| `JOURNAL_FLOUR_SHARE` | {pct}% {flour} | 18 |
| `JOURNAL_LOG_ADJUST_OUT` | Poured out {grams} g. | 60 |
| `JOURNAL_LOG_ADJUST_OUT_STIR` | Poured out {grams} g and stirred it down. | 60 |
| `JOURNAL_LOG_ADJUST_WATER` | Added {water_g} g water. | 60 |
| `JOURNAL_LOG_ADJUST_OUT_WATER` | Poured out {grams} g and added {water_g} g water. | 60 |
| `JOURNAL_LOG_ADJUST_STIR` | Stirred it down. | 60 |
| `JOURNAL_LOG_SMELL` | Smell: {smell}. | 60 |
| `JOURNAL_LOG_HOOCH_POURED` | Poured off the hooch. | 60 |
| `JOURNAL_LOG_HOOCH_STIRRED` | Stirred the hooch back in. | 60 |
| `JOURNAL_LOG_MOVE_COUNTER` | Moved to the counter. | 60 |
| `JOURNAL_LOG_MOVE_WARM_SPOT` | Moved to the warm spot. | 60 |
| `JOURNAL_LOG_MOVE_WINDOW_SILL` | Moved to the window sill. | 60 |
| `JOURNAL_LOG_MOVE_PROOFING_BOX` | Into the proofing box. | 60 |
| `JOURNAL_LOG_MOVE_FRIDGE` | Moved to the fridge. | 60 |
| `JOURNAL_LOG_RENAME` | Renamed to {name}. | 60 |
| `JOURNAL_EMPTY_TITLE` | Nothing yet | 26 |
| `JOURNAL_EMPTY_BODY` | Notes appear here as it rises, falls and gets fed. | 90 |
| `JOURNAL_RENAME_BTN` | Rename | 18 |
| `JOURNAL_RENAME_TITLE` | A new name | 26 |

Peak log lines reuse `EVENT_PEAKED_WHILE_AWAY_AWAY_*`.

Move lines are `JOURNAL_LOG_MOVE_<LOCATION>`, one per location id. When a fridge move also fires `off_to_nap`, the event's journal entry tells the story, so skip the move line for that action. Otherwise (the event's 24 h cooldown) the move line logs it.

The inspect log line is the observation the player just read, `INSPECT_<KIND>_<STATE>_OBS` from §6 (at most 90, within the 200 journal body). It needs no key of its own. Logged once per observation per rise cycle (data-models §6).

**Measured grams (Phase 6C, until 6D).** A feed whose grams match no tile at any hydration preset (the same test as the Last time row, mechanics §15.6; T1 uses `FeedAmounts.matches_any`, tech-architect) logs `JOURNAL_LOG_FEED_GRAMS`, or `_GRAMS_AT_PEAK` when it was fed at peak, because its ratio isn't one of the presets and won't fit `{ratio}`. Every other feed keeps `JOURNAL_LOG_FEED` and `_AT_PEAK`. `JOURNAL_LOG_FEED_RESCUE` has no placeholder, so it serves both and needs no grams twin. The two sets match, so an off-tile feed loses no timing line (game-designer, mechanics §15.7).

Journal args use the §1.3 placeholder names. `JOURNAL_LOG_FEED` needs `ratio`, `flour` (the flour's display name, `FLOUR_<ID>`) and `grams` (grams kept). `JOURNAL_LOG_FEED_AT_PEAK` needs `ratio` and `flour`. `JOURNAL_LOG_SMELL` needs `smell` (the descriptor's `SMELL_<ID>_TITLE`).

**One feed line for every feed (Phase 6D, mechanics §16.11, E1).** From 6D every committed feed writes `JOURNAL_LOG_FEED_FREE`, or `JOURNAL_LOG_FEED_FREE_AT_PEAK` when fed at its peak. `JOURNAL_LOG_FEED_RESCUE` is unchanged and still wins when it applies. `FeedAmounts.matches_any()` and the `_GRAMS` choice retire.

| Arg | What | Example |
|---|---|---|
| `ratio` | kept : flour : water relative to the kept starter, mechanics §16.4's rounding with no spaces | "1:2:2", "1:0.5:0.5", "1:19:20", "1:<0.1:2" |
| `pct` | the jar's hydration after the feed, whole percent (spec §22.7 `jar_hydration()`, the live plate's number) | "100" |
| `flours` | one flour: its `FLOUR_<ID>` name alone. Two or more: one `JOURNAL_FLOUR_SHARE` per flour (`pct` its share of this feed's flour, the live plate's shares; `flour` its name), largest first, joined with ", " | "Bread flour", "70% Bread flour, 30% Rye" |
| `keep_g` | grams of starter kept, whole | "30" |

So: "Fed 1:2:2 at 100% water, Bread flour. Kept 30 g." and "Fed at its peak. 1:2.5:2.5 at 100% water, 70% Bread flour, 30% Rye." The at-peak line has no grams, like `_AT_PEAK` before it. The 120 Max fits a four-flour blend at the worst ratio, inside the journal body's 200.

**Old entries keep their keys.** A saved entry stores its key and args and is rendered with today's text, so `JOURNAL_LOG_FEED`, `_AT_PEAK`, `_GRAMS` and `_GRAMS_AT_PEAK` never retire, and their text and placeholders don't change, because the user's phone holds 6C entries. `{ratio}`'s worst case grows to 11 for the new line; the old lines still fit.

**Adjusts (Phase 6D, mechanics §16.7).** The lid went on with no flour. It gets a journal kind of its own, `adjust`, and the same line shows as the toast (ux §25.9). It's never called a feed. Pick one key:
1. water went in, and starter was poured out: `_OUT_WATER`;
2. water went in: `_WATER`;
3. starter was poured out and it was stirred: `_OUT_STIR`;
4. starter was poured out: `_OUT`;
5. otherwise (a stir alone, a stir-down): `_STIR`.

`{grams}` is everything poured out, hooch included, and `{water_g}` the water added, both whole grams. Water is always stirred in before the lid seats (ux §25.9), so the water lines don't mention the stir. Hooch handling stays in the entry's data (`had_hooch`, `hooch_choice`), not in the line.

## 12. Glossary

Shown the first time a term appears (coach mark or tap), per [`narrative.md`](narrative.md) §4.5.

| Key | Text | Max |
|---|---|---|
| `GLOSS_STARTER` | Starter: flour and water, alive with wild yeast and bacteria. It raises sourdough bread. | 90 |
| `GLOSS_FEED` | Feed: fresh flour and water, so it has food again. | 90 |
| `GLOSS_DISCARD` | Discard: the part you take out before feeding, so the jar doesn't overflow. | 90 |
| `GLOSS_PEAK` | Peak: its tallest point after a feed, just before it falls. | 90 |
| `GLOSS_HOOCH` | Hooch: liquid on top, gray to brown, sometimes black. A sign it's hungry. | 90 |
| `GLOSS_RATIO` | Ratio: starter, flour and water by weight. 1:1:1 means equal parts. | 90 |
| `GLOSS_HYDRATION` | Hydration: water divided by flour, times 100. Equal weights make 100%. | 90 |
| `GLOSS_RUBBER_BAND` | The rubber band marks where it started after a feed. Bakers really do this. | 90 |

## 13. Place sheet

Locations follow mechanics §3.1. Containers are P2, so their names are listed with no notes. Covers moved to P2 with a fixed `loose_lid` (scientist v1, via `game-designer`), so there is no cover copy yet.

| Key | Text | Max |
|---|---|---|
| `PLACE_TITLE` | Where it lives | 26 |
| `PLACE_TEMP_LABEL` | Temperature | 24 |
| `PLACE_TEMP_C` | {temp} °C | 12 |
| `PLACE_DIAL_LABEL` | Warmth | 24 |
| `LOC_COUNTER` | Counter | 14 |
| `LOC_COUNTER_SUB` | Usual pace | 14 |
| `LOC_WARM_SPOT` | Warm spot | 14 |
| `LOC_WARM_SPOT_SUB` | Faster rise | 14 |
| `LOC_WINDOW_SILL` | Window sill | 14 |
| `LOC_WINDOW_SILL_SUB` | Slower rise | 14 |
| `LOC_FRIDGE` | Fridge | 14 |
| `LOC_FRIDGE_SUB` | A long pause | 14 |
| `LOC_PROOFING_BOX` | Proofing box | 14 |
| `LOC_PROOFING_BOX_SUB` | You set it | 14 |
| `CONTAINER_CLASSIC_JAR` | Classic jar | 14 |
| `CONTAINER_WIDE_MOUTH_JAR` | Wide-mouth jar | 14 |
| `CONTAINER_CERAMIC_CROCK` | Ceramic crock | 14 |
| `CONTAINER_FERMENTATION_VESSEL` | Fermenter | 14 |

## 14. Milestones, unlocks, achievements

### 14.1 Milestones

Ids from [`progression.md`](progression.md) §4. **In the MVP only the three stage lines are written (D-073).** `first_peak`, `first_double`, `rescued`, `nose_for_it`, `one_week`, `one_month` and `flour_<id>` are post-MVP: their keys stay, unused. A milestone that fires with an event shows the event and writes no extra entry: `first_rise`, `first_hooch`, `first_nap`, `first_wake`, `comeback`, `trait_revealed`. `named` uses `NAME_DONE_TOAST`, and `memorial` is in [`narrative.md`](narrative.md) §9. If `first_peak` coincides with `peak_now`, the event toast shows and the milestone is journal-only.

| Key | Text | Max |
|---|---|---|
| `MILESTONE_NAMED_TITLE` | Named | 26 |
| `MILESTONE_NAMED_BODY` | It answers to {name} now. Well, it doesn't answer. But it's a good name. | 200 |
| `MILESTONE_FIRST_FEED_TITLE` | First feed | 26 |
| `MILESTONE_FIRST_FEED_BODY` | The first feed on the real clock: {ratio}, {flour}. From here on, it runs on its own time. | 200 |
| `MILESTONE_FIRST_PEAK_TOAST` | Its first peak with you. Domed and very pleased. | 60 |
| `MILESTONE_FIRST_PEAK_TITLE` | First peak | 26 |
| `MILESTONE_FIRST_PEAK_BODY` | The first peak on the real clock, seen or not. Peak is its tallest point, and the best moment to feed it or bake with it. | 200 |
| `MILESTONE_FIRST_DOUBLE_TOAST` | It doubled. Bakers love to see that. | 60 |
| `MILESTONE_FIRST_DOUBLE_TITLE` | Doubled | 26 |
| `MILESTONE_FIRST_DOUBLE_BODY` | It doubled its height after a feed for the first time. Many bakers use doubling as their sign that a starter is ready to bake with. | 200 |
| `MILESTONE_RESCUED_TOAST` | Out of the woods. The warning signs are gone. | 60 |
| `MILESTONE_RESCUED_TITLE` | Rescued | 26 |
| `MILESTONE_RESCUED_BODY` | Warning signs, then a feed, and it pulled through. Worth remembering: musty and flat means look closely, then feed. | 200 |
| `MILESTONE_NOSE_FOR_IT_TOAST` | Four smells and counting. You've got a nose for this. | 60 |
| `MILESTONE_NOSE_FOR_IT_TITLE` | A nose for it | 26 |
| `MILESTONE_NOSE_FOR_IT_BODY` | Four different smells so far. Smell is the quickest way to read a starter, and you're getting good at it. | 200 |
| `MILESTONE_STAGE_STEADY_TITLE` | Steady | 26 |
| `MILESTONE_STAGE_STEADY_BODY` | No longer young. The cheesy smell young starters can have is gone, and its character has started to show. | 200 |
| `MILESTONE_STAGE_MATURE_TOAST` | Mature now. It has come a long way since it arrived. | 60 |
| `MILESTONE_STAGE_MATURE_TITLE` | Ready to bake | 26 |
| `MILESTONE_STAGE_MATURE_BODY` | Mature, and well established. Being young no longer holds its rise back. From here, the feed, the flour, the warmth and its strength decide it. Bake with it at or near its peak. | 200 |
| `MILESTONE_STAGE_SEASONED_TOAST` | Seasoned. It has seen a few things. | 60 |
| `MILESTONE_STAGE_SEASONED_TITLE` | Seasoned | 26 |
| `MILESTONE_STAGE_SEASONED_BODY` | Weeks and weeks of rising and falling. Nothing about it changed today. It has simply earned the word. This is the kind of starter people hand down. | 200 |

**Stage lines (OD-46, D-073, progression §4.1).** Each `_TITLE` and `_BODY` pair is one journal line, written on the live feed that first reaches the stage, never in catch-up, and never next to warning signs or mold. `steady` is journal-only, so it has no toast key. `mature` and `seasoned` each raise one info toast, the `stage_mature` and `stage_seasoned` events ([`events-catalog.md`](events-catalog.md) §4.10 and §4.11). Each line was checked to be true at a freshly fed starter of any origin (M.'s, M.'s spare, a friend's) and any flour, and each toast also on a later feed at any vigor, in any place:
- `steady`: the `cheesy` smell term is 0 from maturity 0.33 on, and maturity never falls (spec §9, §13). No "for good", because the real-world source only says the cheesy note fades early on (scientist).
- `mature`: no "doubles", since rye peaks at about 1.66x (spec V5). `mat_f` reaches 1.0 at maturity 0.50 (spec §7), so being young no longer holds the rise back. Vigor still scales the rise, hence "its strength". "At or near its peak" because bakers use a ripe window, not one moment ([`sourdough-science.md`](sourdough-science.md) §3, Perfect Loaf, D-075).
- `seasoned`: a game label with no sim effect (spec §9). The fastest routine needs about 34.5 days.
- None mention M.: M. appears only in B1 and the first restart (narrative §5), and later starters come from a friend.

`sourdough-scientist` reviewed every stage line and the §6.5 development lines on 2026-12-03 and gave two fixes, both applied.
| `MILESTONE_ONE_WEEK_TOAST` | One week together. | 60 |
| `MILESTONE_ONE_WEEK_TITLE` | One week | 26 |
| `MILESTONE_ONE_WEEK_BODY` | A week of rising and falling. It has settled into your kitchen, and you've settled into its rhythm. | 200 |
| `MILESTONE_ONE_MONTH_TOAST` | One month together. A proper partnership. | 60 |
| `MILESTONE_ONE_MONTH_TITLE` | One month | 26 |
| `MILESTONE_ONE_MONTH_BODY` | A month in. Plenty of feeds, plenty of peaks, and a jar that smells like home. | 200 |
| `MILESTONE_FLOUR_WHOLE_WHEAT_TOAST` | First whole wheat feed. Notice the flecks? | 60 |
| `MILESTONE_FLOUR_WHOLE_WHEAT_TITLE` | Whole wheat | 26 |
| `MILESTONE_FLOUR_WHOLE_WHEAT_BODY` | Fed with whole wheat for the first time. It turns the starter tan and flecked, and a little sourer than white flour. | 200 |
| `MILESTONE_FLOUR_RYE_TOAST` | First rye feed. Expect it sourer, and a bit lower. | 60 |
| `MILESTONE_FLOUR_RYE_TITLE` | Rye | 26 |
| `MILESTONE_FLOUR_RYE_BODY` | Fed with rye for the first time. Rye makes the sourest starter of all, with a lower rise and a cracked, pitted top. | 200 |
| `MILESTONE_FLOUR_SPELT_TOAST` | First spelt feed. Looser, with a softer dome. | 60 |
| `MILESTONE_FLOUR_SPELT_TITLE` | Spelt | 26 |
| `MILESTONE_FLOUR_SPELT_BODY` | Fed with spelt for the first time. Spelt is an old kind of wheat. It makes a looser starter with a lower dome. | 200 |

### 14.2 Unlock intros and lessons

One toast and one journal entry each (progression §3). **6D (D-116, D-117):** whole wheat, rye, spelt and the hydration presets are no longer unlocks. Each becomes a lesson (below). Their `UNLOCK_*` keys stay for the entries players already have, with the bodies reworded so they no longer send anyone to the feed sheet. The toasts stay as written, since they were true on the day they were logged, and no new player gets them.

| Key | Text | Max |
|---|---|---|
| `UNLOCK_WHOLE_WHEAT_TOAST` | New in the pantry: whole wheat flour. | 60 |
| `UNLOCK_WHOLE_WHEAT_BODY` | Whole wheat flour joined the pantry. Try it in a feed to see how it changes things. | 200 |
| `UNLOCK_WINDOW_SILL_TOAST` | New spot: the window sill. Cooler, slower. | 60 |
| `UNLOCK_WINDOW_SILL_BODY` | The window sill is a few degrees cooler than the counter. A slower rise suits a once-a-day feed. | 200 |
| `UNLOCK_RYE_TOAST` | New in the pantry: rye flour. | 60 |
| `UNLOCK_RYE_BODY` | Rye flour joined the pantry. Try it in a feed. | 200 |
| `UNLOCK_HYDRATION_TOAST` | New: stiffer or looser feeds. | 60 |
| `UNLOCK_HYDRATION_BODY` | How much water goes in is up to you. Equal weights of flour and water make 100%. Less makes it stiffer, more makes it looser. | 200 |
| `UNLOCK_INSPECT_TOAST` | Two new things to inspect: Consistency and Development. | 60 |
| `UNLOCK_INSPECT_BODY` | It's steady enough now to show more. Consistency shows its texture. Development shows how far it has come, and how strong it is. | 200 |
| `UNLOCK_SPELT_TOAST` | New in the pantry: spelt flour. | 60 |
| `UNLOCK_SPELT_BODY` | Spelt flour joined the pantry. Try it in a feed. | 200 |
| `UNLOCK_PROOFING_BOX_TOAST` | New spot: a proofing box. You set the warmth. | 60 |
| `UNLOCK_PROOFING_BOX_BODY` | A proofing box holds a steady warmth you choose, from 24 to 30 °C. Handy for timing a peak just so. | 200 |

**Lessons (Phase 6D, progression §3, D-116, D-117).** Journal only, no toast, once per player. Same shape as an unlock line, where `LESSON_<ID>_LINE` is the entry's line and `LESSON_<ID>_BODY` its body (`data.milestone` "lesson", `data.lesson` "<id>", `data.body_key`). A flour's lesson comes at whichever is first: the first committed feed where that flour is at least 10% of the feed's flour (written right after the feed line), or its old unlock moment (whole wheat at the first real-time peak, rye at `steady`, spelt at `mature`). `LESSON_HYDRATION_*` comes at `steady` only. The skip path marks every lesson as given, with no lines.

Each line is true whether the flour was just poured or never touched: no "new", no "unlocked", no "pantry", no "feed sheet". The science is sci-6d's (spec §22.6, mechanics §16.12 S6): whole wheat about 10% quicker, sourer, tan with bran flecks, a lower dome; rye about 15% quicker, the sourest, the lowest rise, cracks only from half rye; spelt about 8% quicker, a looser paste at the same water, a lower dome. No numbers in the copy. No flour "teaches" or "adapts" a starter. The sim follows the flour's share, which a small share moves a little and each feed of it moves further.

| Key | Text | Max |
|---|---|---|
| `LESSON_WHOLE_WHEAT_LINE` | A note on whole wheat | 60 |
| `LESSON_WHOLE_WHEAT_BODY` | Whole wheat keeps the bran, so it turns a starter tan and flecked. It peaks a little sooner and smells sourer, with a lower dome. A little in the mix shows a little, and it builds each feed. | 200 |
| `LESSON_RYE_LINE` | A note on rye | 60 |
| `LESSON_RYE_BODY` | Rye peaks soonest and smells sourest of the four. It has little gluten, so it rises least, as a bubbly paste. When rye is half the flour or more, the top cracks as it rises. | 200 |
| `LESSON_SPELT_LINE` | A note on spelt | 60 |
| `LESSON_SPELT_BODY` | Spelt is an old kind of wheat. At the same water it makes a looser paste, peaks a little sooner and has a lower, softer dome. A little in the mix shows a little, and it builds each feed. | 200 |
| `LESSON_HYDRATION_LINE` | A note on water | 60 |
| `LESSON_HYDRATION_BODY` | Equal weights of flour and water make 100%. Less water makes a stiff starter, like a soft dough, with little hooch. More makes it runny. It rises less and makes more hooch. Bakers keep both. | 200 |

### 14.3 Achievements (P2)

Quiet, on the journal's back page only (progression §6).

| Key | Text | Max |
|---|---|---|
| `ACH_PEAK_WATCHER_TITLE` | Peak watcher | 26 |
| `ACH_PEAK_WATCHER_BODY` | Looked in at its peak 5 times. | 90 |
| `ACH_FULL_NOSE_TITLE` | Full nose | 26 |
| `ACH_FULL_NOSE_BODY` | Smelled every stage of a full rise and fall. | 90 |
| `ACH_FLOUR_TOUR_TITLE` | Flour tour | 26 |
| `ACH_FLOUR_TOUR_BODY` | Made each of the four flours the main flour of a feed. | 90 |
| `ACH_GOOD_TIMING_TITLE` | Good timing | 26 |
| `ACH_GOOD_TIMING_BODY` | Fed it at or just after its peak 10 times. | 90 |
| `ACH_DEEP_SLEEPER_TITLE` | Deep sleeper | 26 |
| `ACH_DEEP_SLEEPER_BODY` | Woke a starter after two weeks or more in the fridge. | 90 |
| `ACH_RESCUER_TITLE` | Rescuer | 26 |
| `ACH_RESCUER_BODY` | Brought a starter back from warning signs. | 90 |
| `ACH_LONG_HAUL_TITLE` | The long haul | 26 |
| `ACH_LONG_HAUL_BODY` | 100 days with the same starter. | 90 |

## 15. Notifications (after the vertical slice)

Local only, opt-in, outside quiet hours (D-007, game-design OD-1). No guilt, no counting. **No notification about mold**: nothing about it is urgent, and the sheet waits for the player.

| Key | Text | Max |
|---|---|---|
| `NOTIF_PEAK_SOON_TITLE` | Nearly at its peak | 30 |
| `NOTIF_PEAK_SOON_BODY` | {name} should peak soon. A good time to feed it. | 90 |
| `NOTIF_HUNGRY_TITLE` | Ready for a feed | 30 |
| `NOTIF_HUNGRY_BODY` | {name} has eaten everything. Feed it whenever suits you. | 90 |
| `NOTIF_WARNING_TITLE` | Warning signs | 30 |
| `NOTIF_WARNING_BODY` | Away? That's OK. {name} is showing warning signs. A feed soon turns it around. | 90 |

Only `NOTIF_WARNING_*` is ever scheduled (D-025, D-057). `NOTIF_PEAK_SOON_*` and `NOTIF_HUNGRY_*` stay unused.

**Permission states (Phase 5, ux-design §21).** There is no pre-prompt: the Warning alert row's note is visible before the tap, so tapping the toggle goes straight to iOS's own dialog, whose text the game can't change. Notifications need no Info.plist usage string. If iOS says no, or the permission is later turned off in iOS Settings, the row stays off and shows the note and button below.

| Key | Text | Max |
|---|---|---|
| `NOTIF_PERM_DENIED_NOTE` | Notifications are off for Sourdough in iOS Settings. | 60 |
| `NOTIF_OPEN_SETTINGS_BTN` | Open iOS Settings | 18 |

The note says "Notifications" because that's the word on the iOS Settings screen the player lands on. The game's own row keeps "Warning alert". "Erase all data" never resets this permission, because only iOS Settings can.

**The one-time offer (D-074, ux-design §21.10).** A nudge card, shown once per player: after the player acknowledges their first `warning_signs` sheet (`_BODY_WARNING`), or on the first return after 24 h or more away (`_BODY_AWAY`), whichever comes first. Never in the tour, never while `moldy` or empty, so `{name}` is always a living starter. "Turn on alert" uses the same opt-in flow as the Settings row. After iOS's dialog, the body crossfades to `_ON` or `_OFF`.

| Key | Text | Max |
|---|---|---|
| `ALERT_OFFER_TITLE` | Want an alert? | 26 |
| `ALERT_OFFER_BODY_WARNING` | Warning signs can start while you're away. Want one alert if that happens to {name}? Never at night. | 120 |
| `ALERT_OFFER_BODY_AWAY` | Next time you're away a while, the game can send one alert if {name} shows warning signs. Never at night. | 120 |
| `ALERT_OFFER_YES` | Turn on alert | 18 |
| `ALERT_OFFER_NO` | Not now | 18 |
| `ALERT_OFFER_ON` | Alert on. You can change it any time in Settings. | 60 |
| `ALERT_OFFER_OFF` | No alert, then. It's in Settings if you change your mind. | 60 |

- Calm, never fear. No line says the alert prevents mold or names a time. "Never at night" is `Notifier`'s quiet hours (22:00 to 08:00 local).
- `_BODY_AWAY` looks ahead to the next absence and never mentions the one that just ended. No guilt, no counting (narrative §4.1).
- "Settings" in `_ON` and `_OFF` is the game's own Settings, where the row is. `_OFF` sends no one to iOS Settings: the player just said no (ux §21.10). If they turn the row on later, the row's denied note (above) takes them there.

## 16. Copy check

[`tools/i18n/check_copy.py`](../tools/i18n/check_copy.py) checks every `Key | Text | Max` row in the three narrative docs. It is the build gate for the generated `en.csv` (ADR-014, D-028). Run it from the repo root: `python3 -I tools/i18n/check_copy.py .`. Exit 0 means clean.

| Check | Rule |
|---|---|
| Length | Text with every placeholder at its worst case (§1.3) is within `Max`. |
| Unique keys | No key appears twice across the three docs. |
| Key format | `^[A-Z][A-Z0-9_]*$` |
| No em dashes | In any line of the three docs. |
| Banned words | [`narrative.md`](narrative.md) §4.4, case-insensitive, whole words. |
| No exclamation marks | In any string except `MILESTONE_*` and `ACH_*`. |
| Smell variants | Each of the 10 descriptors has `_1` to `_3`, `_TITLE`, `_NOTE` and `_MEANING`. |
| Status coverage | Every state id in vision.md has `_WORD`, `_HINT` and `_TAP` (`dormant` three times: `_COLD`, `_DRY`, `_STARVED`). |
| Dry crumb lint (6D, sci-6d) | `STATUS_DORMANT_DRY*`, `SMELL_DRY*`, `INSPECT_*CRUMB*`, `INSPECT_SURFACE_CRUMBLY*`, `INSPECT_*_DORMANT_MEAN_DRY`, `COUNTER_NOTE_DRY*`, `FEED_EXPECT_DRY` never say rest, pause, save, store, storage, preserve, keeps, hibernate, fine, wait, ruin or "for now". A crumb is a hungry starter, not storage (§2). |
| Watery lint (6D, sci-6d) | `INSPECT_CONSISTENCY_WATERY*`, `COUNTER_NOTE_RUNNY*`, `FEED_EXPECT_RUNNY` never say wrong, broken, sick, weak, drain, "pour off" or "pour the water". |
| Usual-range lint (6D, D-115) | `COUNTER_NOTE_*`, `FEED_EXPECT_*`, `FEED_COMPARE_*` never say wrong, mistake, error, incorrect, should, bad, "too much", "too little", better, worse, best or ideal. Numbers are an indication, never a grade (§7.4). |
| Line wraps (6D, QA-P6-46) | A `COUNTER_NOTE_*_TAP` line, with placeholders at their worst case, wraps to at most 2 lines at 307 pt in 16 pt Figtree (ux §25.7: the SE's 311 pt slot less a 4 pt margin). The checker reads the advance widths from `assets/fonts/figtree/Figtree-Variable.ttf` and wraps on spaces, as a Label does. Its widths match ux's Godot measurements within 1% (`COUNTER_NOTE_DRY_TAP` 579 pt here, 576 pt in Godot). A missing font fails the check. |
| Pending CSVs | Every row in `src/i18n/pending_*.csv` (header `keys,en`) gets the key format, placeholder, banned-word, exclamation, em dash and safety checks, but no length check (no `Max`). A pending key that is also in the docs or `en.csv`, or in two pending files, is an error (LINT-11). |

It also runs `qa-engineer`'s LINT-06 word lists, mapped to the real key prefixes (safety: `STATUS_MOLDY`, `STATUS_UNHEALTHY`, `SMELL_MUSTY`, `SMELL_MOLDY`, `INSPECT_*_MOLDY*`, `INSPECT_*_UNHEALTHY*`, `INSPECT_SURFACE_HOOCH_DARK`, `EVENT_WARNING_SIGNS`, `EVENT_MOLD_FOUND`, `MOLD_`, `MEMORIAL_`, `NOTIF_WARNING`, `REASON_MOLDY`, `REASON_NOT_MOLDY`; hunger: `STATUS_HUNGRY`, `STATUS_DORMANT_STARVED`, `SMELL_ACETONE`, `SMELL_ALCOHOL`, `SMELL_STRONGLY_ACIDIC`, `EVENT_HOOCH_FORMING`, `EVENT_HUNGRY_AGAIN`, `EVENT_FIRST_ACETONE`, `INSPECT_SURFACE_HOOCH`, `INSPECT_*_HUNGRY*`, `FEED_HOOCH`, `GLOSS_HOOCH`). Every moldy *message* (`STATUS_MOLDY_HINT` and `_TAP`, `SMELL_MOLDY_BODY`, `INSPECT_*MOLDY*_MEAN`, `MOLD_SHEET_BODY*`, `MOLD_FEED_BLOCKED`, `REASON_MOLDY_LOCKED`, `EVENT_MOLD_FOUND_JOURNAL_BODY`) must contain "discard". Titles, status words, observations and buttons are exempt because they always appear beside one of those.

**Last run, 2026-11-26:** `python3 -I tools/i18n/check_copy.py .` over 614 strings (narrative 123, events 69, game copy 422). First run found 3 over-length strings, all fixed. Second run: 0 problems. After the scientist's wave B review (21 fixes, 3 strings removed, 6 added, net 612 strings), the run still finds 0 problems. It also confirmed the smell rule shows all 3 variants within 300 feeds and never repeats a line on consecutive cycles. Phase 2, 2026-11-26: after adding `AWAY_CAPPED`, the checker reports 613 strings (narrative 123, events 68, game copy 422) and 0 problems, and `build_catalog.py` writes all 613 to `en.csv`. The T1 copy pass added the 13 `REASON_*` lines (§3.1), `JOURNAL_LOG_MOVE_FRIDGE` and `JOURNAL_LOG_RENAME`: 628 strings. The T3 copy pass added 12 UI keys (§2, §3.2, §6): 640 strings. The checker now also lints `pending_*.csv`. Phase 4 ended at 689 strings.

**Phase 5, 2026-12-03:** the erase confirmations (§3.4), the privacy page (§3.5), credits and licenses (§3.6), three settings rows and `UI_BACK_BTN` (§3.2), and the notification permission note and button (§15) add 41 keys. The OD-46 pass rewrites the stage lines (§14.1) and three development lines (§6.5) and removes `MILESTONE_STAGE_STEADY_TOAST`. `{version}` joins §1.3. The one-time alert offer (§15, D-074, ux §21.10) adds 7 more keys, and D-075 rewrites `SMELL_ALCOHOL_3`. `python3 -I tools/i18n/check_copy.py .` reports 736 strings (narrative 126, events 70, game copy 540) and `OK`. `build_catalog.py` wrote all 736 to `en.csv` (sha256 `6e7430eaa56b904c`), and `--check` then printed `OK, up to date.`

**Phase 6A, 2026-12-06 (D-086, D-087, D-090):** the info line (§3.7) adds 3 keys, the feed amounts (§7) add 7 (`FEED_AMOUNT_QUESTION`, 3 tile titles, `FEED_AMOUNT_LINE`, `FEED_DISCARD_NONE`, `FEED_ROUTINE_NOTE`) and B7 adds `ONBOARD_FEED_AMOUNT`. The schedule question's 11 keys are retired (§7). `FEED_FIT_FRIDGE` is reworded. New placeholders `{keep_g}`, `{flour_g}`, `{water_g}`, `{day}` and `{place}` (§1.3). `python3 -I tools/i18n/check_copy.py .` reports 734 strings (narrative 126, events 70, game copy 538) and `OK`.

**Phase 6A, second round (ux's slots, D-091, D-092):** the info line gets its fit ladder, the trend and the readings card (§3.7), adding 15 keys (`INFO_LINE_NO_WEIGHT`, `INFO_LINE_SHORT`, `INFO_TEMP_TREND`, `INFO_TREND_WARMING`, `INFO_TREND_COOLING`, their two `_SHORT` forms for the last rung, `INFO_PLACE`, `INFO_AGE`, `INFO_WEIGHT` and 5 `READINGS_*`). 3 retire: `INFO_LINE_EMPTY` (the line hides on the empty jar), `FEED_DISCARD_LINE` and `FEED_DISCARD_NONE` (the amount line says what to keep). Reworded: `INFO_LINE` and `INFO_LINE_A11Y` (now `{temp_text}`), `ONBOARD_FEED_DISCARD`, three status hints and `FORECAST_HINT` (one line, D-092). New placeholders `{temp_text}` (20) and `{trend}` (14); `{hint}` drops to 28. `python3 -I tools/i18n/check_copy.py .` reports 746 strings (narrative 126, events 70, game copy 550) and `OK`.

**Phase 6B and 6C, 2026-12-06 (D-088, D-089, ux §23 and §24):** holding the jar and the lid (§3.8) add 11 keys. The hand feed (§7 and §7.3) adds 46: the two sheet buttons, the Last time row's 2, 8 step titles, 10 prompts, 5 actions, Next, 2 targets, on target, the stopped toast, 3 `HAND_A11Y_*`, 10 bound and soft notes and the more-flour button. The journal adds 2 measured-grams lines (§11). Narrative adds 10: `ONBOARD_FEED_BY_HAND`, 7 B7 do-coaches and 2 hold coaches. `JAR_A11Y_DESC` now mentions the double tap. `FEED_MIX_BTN` and `FEED_MIX_HOLD` were retired after the 6C sheet merged (D-114). New placeholders `{n}` and `{total}` (1 each). "Scrape" stays banned, so the stir step says "wipe the glass above it clean". ux's `_THICK` note is `HAND_NOTE_BIG`, because "thick" means stiff in baking (scientist). sourdough-scientist signed off every practice, hooch and bound line in this round. `python3 -I tools/i18n/check_copy.py .` reports 815 strings (narrative 136, events 70, game copy 609) and `OK`. Then `FEED_SUMMARY` retires (D-095): 814 strings (game copy 608).

**Phase 6D, 2026-12-18 (D-115 to D-117):** 89 new keys in all. The counter (§7.4) adds 52: 4 bar labels, 3 pills, the handle, 3 live plate lines, 5 usual-range words and their 5 tap lines, 4 limit and context notes, 7 next-move hints, 7 tooltips, 4 pour tags, the skip-path coach, 3 timing comparisons and 5 what-to-expect lines. The dry crumb and the watery starter add 14 (§2's 3 `STATUS_DORMANT_DRY_*`, §5.5's `SMELL_DRY_MEANING`, and §6's 4 crumb observations, 3 `_DORMANT_MEAN_DRY` lines, the crumb's consistency meaning and the 2 watery lines). The journal adds 8 (§11: 2 free feed lines, the flour share, 5 adjust lines) and the lessons 8 (§14.2). Narrative adds the 7 `ONBOARD_COUNTER_*` coaches (§8.2). Reworded in place: the 4 old unlock bodies and `ACH_FLOUR_TOUR_BODY`. New placeholders `{ratio_text}` (15), `{pct}` (5) and `{flours}` (52), and `{ratio}` grows from 5 to 11 for free ratios. `dormant_dry` joins the status coverage list, and three lints are new (above); a scratch run with 4 planted lines raised all 10 expected problems. `python3 -I tools/i18n/check_copy.py .` reports 901 strings (narrative 143, events 70, game copy 688) and `OK`. Nothing is deleted yet. The 6C-only keys that retire in wave 3 are listed at the end of §7.4.

**QA-P6-46, 2026-12-19:** the plate sits closer to the props than planned, so a `_TAP` line gets at most 2 lines, not 3 (ux §25.7, §25.13, 00e9401). The 5 `_TAP` rows' Max drops from 90 to 86, today's longest (`COUNTER_NOTE_DRY_TAP`). The new line-wrap check measures them: small feed 520 pt, big feed 515, stiff 489, runny 540, dry 579, each 2 lines at 307 pt. A scratch line of 93 characters (Max 120, so only this check could catch it) failed at 3 lines, and a scratch tree without the font failed on every `_TAP` row. `python3 -I tools/i18n/check_copy.py .` reports 901 strings and `OK`.

**Wave 3 retirements, 2026-12-19 (b51acf6):** `ONBOARD_HAND_FLOUR` is retired from [`narrative.md`](narrative.md) §8.2: a grep of `src/` and `tests/` (`.gd`, `.tscn`, `.tres`, `.cfg`, `.json`) and of `tools/` finds no reader, and no code builds `ONBOARD_HAND_` keys at run time. The 10 `HAND_NOTE_*` keys stay, because `sim/feed_draft.gd` still returns them and `test_phase6c_contracts.gd::test_the_draft_keys_are_narratives_copy_keys` (run on b51acf6: PASS, 20 checks) requires each in `en.csv` (§7.4's retire list). `python3 -I tools/i18n/check_copy.py .` reports 900 strings (narrative 142, events 70, game copy 688) and `OK`.
