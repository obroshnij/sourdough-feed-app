# Data models

Owner: `tech-architect`. Status: **v1, synced to the code** on `phase-3-slice` at e94b644 (2026-11-27, D-040 to D-050). Last updated 2026-12-06 on `phase-6-hands-on`: the 6A info line fields in `StarterSnapshot` (§8, D-086), the fixed feed amounts in `data/feed_amounts.json` replacing the schedule question (§4.1, D-087), synced to `t1-core`'s final 6A contract (5ba5e96) and D-090 to D-092. 6B and 6C (D-088, D-089, D-094): the hand feed's `FeedDraft` and `FeedBounds` (§4.2), the `feed_*` visual fields (§7), the by-hand journal line (§6), and the view-only hold and lid state (§10). 6D "Free feeding" (2026-12-18, D-115, ADR-020): `JarDraft`, `FeedLimits` and `FeedRecipe` in §4.3, which supersede §4.1's amounts and §4.2; `FeedAction` without a flour minimum (§4); the `adjust` journal kind (§6); the 6D meaning of the `feed_*` fields (§7); no save version bump (§9.5). On 2026-12-19, §4.1 and §4.2 record what 6D's wave 3 deleted (T1's 0135504). The class files in `src/sim/` and `src/core/` are the source of truth for field names; this doc gives units, ranges and rules. Phase 8 "Share and refresh" in §11: accepted in D-128, and updated for wave 0 on `arch-p8-w0` (2026-12-22) with T1's contract calls, for wave 1 on `arch-p8-w1`, and in the closing docs pass on `arch-p8-docs` (2026-12-23), which matches §7, §9.1, §10 and §11 to the merged code at f05dfdf.
Sources: `starter-simulation-spec.md` v1 (§1, §2, §4, §12, §13, §14, §16, §17), `game-designer` event and history needs (by message), `art-director` mesh contract (by message).

## 1. Conventions

| Topic | Rule |
|---|---|
| Classes | Runtime data is `RefCounted` with a `class_name`. Profiles are `Resource` subclasses, but **no `data/*.tres` file exists** (D-042): the numbers live in `SimConstants` and `SimCatalog.builtin()` builds the profiles in code (§3). The one data file is `data/feed_amounts.json` (§4.1, D-087). 6D replaces it with `data/feed_recipe.json` (§4.3). Everything lives in `src/sim/` unless noted |
| Ids | `StringName`, exactly the canonical ids in `vision.md` |
| Time | Absolute times are `int` Unix seconds, UTC, suffix `_unix`. Durations are `float` seconds (suffix `_s`) or hours (suffix `_h`) as noted |
| Units | Grams `_g`, Celsius `_c`, percent `_pct`, meters `_m`. Unitless 0..1 fields say so |
| Ranges | The sim clamps every stored float to its range after each step. A test asserts it (property test) |
| Serialization | Each class has `to_dict() -> Dictionary` and `static from_dict(d: Dictionary) -> <Class>`. `from_dict` converts numbers explicitly (`int(d.x)`), because JSON gives back every number as a float **[ran]**. It checks `typeof()` before every read and returns null on a missing key or wrong type. Assigning a wrong-typed Variant to a typed variable logs a script error **[ran]**, which the test runner's Logger counts as a failure, so a corrupt file must fail silently |
| 64-bit ints | RNG seeds and states are saved as **decimal strings**. As JSON numbers they lose precision above 2^53 **[ran]** |
| Floats | Every `float` in the save payload is saved as a **16-character hex string of its IEEE-754 bits**: the 8 bytes from `PackedByteArray.encode_double(0, x)`, then `hex_encode()` (little-endian byte order). Examples: 0.25 is `"000000000000d03f"`, 150.0 is `"0000000000c06240"`. Reason: Godot 4.7.2's JSON number parser isn't correctly rounded (for example, 1.9469610637576158 reads back as 1.946961063757616), so about a third of doubles come back 1 ulp off (33,968 of 100,000 between 1e-6 and 1e3), even with `full_precision` **[ran]**, found by `qa-engineer`. The bit pattern round-trips exactly (0 of 100,000 off) **[ran]**. The decoder also accepts a plain JSON number for a float field (lossy), so hand-written dev fixtures stay writable. The writer always writes hex (`SaveCodec.pack_floats`, D-040) |
| Free-form dictionaries | `JournalEntry.args` and `.data` and `SimEvent.payload` go through `DictReader.canonical()` on save and load: a whole number becomes an int, so `50.0` saves as `50`. Any other float is a hex string in the file **and stays a hex string after a load**, because nothing knows its type. Journal `args` and `data` are stored in this saved form from the moment `Session` appends the entry (`DictReader.saved_form()`), so an entry is identical before and after a save (QA's PROP-02). A `SimEvent.payload` value can still be a raw float until the first reload. **Always read numbers from them with `DictReader.float_of(v)`**, which accepts all three (NaN for anything else). `args` are formatted straight into text (`Keys.format()`, §6), so they hold only ints, Strings and bools. A decimal in `args` would print as 16 hex characters after a reload; format it into a String first |
| Optional fields | Fields added after Phase 2 (`PlayerHistory`, `Memorial`, §5 and §6) are read with the `DictReader.*_or` readers: a missing key gives the default and keeps the read ok; a present key of the wrong type still fails. So every v1 save written by Phase 2 still loads, and the version stays 1 (§9.5). Tested for both classes in `tests/unit/sim/test_phase3_sim.gd` |
| Text | No player-facing text in data. Keys only (`architecture.md` §10). The player's starter name is the one exception |

## 2. `StarterState` (stored)

Sim variables follow `starter-simulation-spec.md` §1 **v1** exactly (names, units and ranges; the spec is the authority, and this table must change when it does). Rows marked "architect" or "designer" are bookkeeping that the sim equations don't read.

| Field | Type | Unit | Range | Meaning | Source |
|---|---|---|---|---|---|
| `id` | String | | 16 hex chars | Unique per starter (for memorials) | architect |
| `name` | String | | 1 to 16 chars after trim | Player-given name. 16 is the `ux-design.md` §18 name slot, and every `{name}` string is length-checked at 16 (`game-copy.md`) | architect |
| `born_unix` | int | s | | Adopted at. Calendar milestones | designer |
| `sim_time_unix` | int | s | multiple of 60 | Time this state represents. The clock anchor | architect |
| `food` | float | 0..1 | 0..1 | Fermentable food per gram of flour (1 = fresh flour) | spec |
| `food_at_feed` | float | 0..1 | 0..1 | `food` right after the last feed. Phase detection | spec |
| `yeast` | float | relative | 0.001..1.5 | Yeast population (1 = ripe mature starter) | spec |
| `lab` | float | relative | 0.001..1.5 | Lactic acid bacteria population | spec |
| `acid` | float | 0..1 | 0..1 | Normalized acidity. Display pH about `6.0 - 2.6 * acid` (tuned) | spec |
| `rise` | float | ratio | 1.0..3.0 | Height divided by height right after the last feed | spec |
| `peak_rise` | float | ratio | 1.0..3.0 | Highest rise since the last feed. Also the streak line | spec |
| `peak_rate` | float | ratio/h | >= 0 | Highest rise slope since the last feed | spec |
| `hooch` | float | 0..1 | 0..1 | Liquid layer (1 = about 1 cm) | spec |
| `dryness` | float | 0..1 | 0..1 | Skin (0.3) to crust (0.7) | spec |
| `vigor` | float | 0..1 | 0.15..1 | Culture strength. Multiplies growth and gas | spec |
| `vigor_at_feed` | float | 0..1 | 0.15..1 | `vigor` at the last feed. Drives `recovering` | spec |
| `maturity` | float | 0..1 | 0..1 | How established. Never decreases | spec |
| `starved_h` | float | weighted h | 0..336 | Temperature-weighted hours since food ran out. Reset by a feed | spec |
| `mold_risk` | float | 0..1 | 0..1 | Watch 0.3, warning 0.5, mold 1.0 | spec |
| `moldy` | bool | | | Latched when `mold_risk` reaches 1.0. Never cleared | spec |
| `temp_c` | float | °C | 0..40 | The starter's own temperature. Lags the environment (1.5 h time constant). The environment input is clamped to 0..40 too | spec |
| `since_feed_s` | float | s | >= 0 | Time since the last feed. Relative, so rebasing (§2.1) never touches it | spec |
| `mass_g` | float | g | >= 1 | Starter in the jar. Changes only at feeds | spec |
| `culture_hydration` | float | % | 40..200 | Water / flour × 100 of the culture, blended at each feed | spec |
| `flour_mix` | `Dictionary[StringName, float]` | share | each 0..1, sum 1 | Flour composition, blended at each feed | spec |
| `feed_u` | float | 0..1 | [0, 1) | The one uniform draw per feed, `sim_rng.randf()` (never `randfn`), stored. Also drives `big_bubble` (spec §14.1) | spec |
| `feed_jitter` | float | multiplier | 0.95..1.05 | `0.95 + 0.10 * feed_u`, stored | spec |

**Derived, never stored** (`StateDeriver.derive()` returns them in `DerivedState`, below): `rise_rate` (from the spec §7 equations, so no previous-step field is needed), `gas`, `ferm(temp_c)`, `activity`, `state` id, `rise_phase`, `dormant_cause`. Also derived on demand: the mold stage (`StateDeriver.mold_stage()`: `none`, `watch`, `warning`, `mold`), the smell set (`SmellModel`).

### 2.1 Start presets and rebasing
`StarterPresets.make(preset_id: StringName, now_unix: int) -> StarterState` (pure, `src/sim/starter_presets.gd`). Values from `game-mechanics.md` §8.1 and §8.2:

| `preset_id` | When | Start |
|---|---|---|
| `new_game` | First launch | `at_peak`, maturity 0.2, `counter` |
| `first_restart` | First new starter after mold | `dormant`, `temp_c` 4, `counter` |
| `restart` | Later new starters | `at_peak` |

`StarterState.rebase_to(now_unix)` sets `sim_time_unix = grid(now_unix)` and `born_unix = now_unix`. Relative fields (`since_feed_s`, `starved_h`) are unchanged. Every preset starts at the `counter` (`StarterPresets.environment_for()`).

**Adoption in the slice.** A new game boots a gifted, **unnamed** `new_game` starter, and `Session.is_first_run()` means "the starter has no name". `AdoptStarterAction` (§4) then builds a fresh `new_game` preset, rebased to now, keeps the gifted starter's `id`, sets the name, and calls `PlayerHistory.reset_for_new_starter()`. `Session.adopt_starter(state, name)` stays for the Phase 4 tutorial demo (`architecture.md` §5.5).

Other `StarterState` helpers: `seed_of(id)` (the `starter_seed` of `game-copy.md` §1.4: name suggestions and the epitaph) and `copy_from(other)` (catch-up reuses one buffer for the previous step).

**State derivation** (spec §12, first match wins): `moldy`, `unhealthy`, `dormant`, `hungry`, `recovering`, then the rise phases (`freshly_fed`, `developing`, `active`, `near_peak`, `at_peak`, `collapsing`). `recovering` overlaps a rise phase, so `StateDeriver.derive()` returns both:

```gdscript
class_name DerivedState extends RefCounted
var state: StringName          # one of the 11 canonical ids
var rise_phase: StringName     # a rise-phase id, even when state is recovering or hungry. &"" only when moldy
var ferm: float                # ferm(temp_c), spec §3. Not clamped: about 1.33 at 35 °C
var dormant_cause: StringName  # &"cold" or &"starved" when state is dormant (cold wins), else &""
var activity: float            # 0..1, the clamped gas term (spec §13 gas_n). Breathing and bubble motion
var rise_rate: float           # d rise / dt in x/h, from the spec §7 equations at this state
var gas: float                 # gas production (spec §7), unclamped
```

`rise_phase` is `&""` for a moldy starter because the reference model computes no phase there. Code that indexes by phase checks for it.

## 3. `EnvironmentState` (stored) and profiles

| Field | Type | Unit | Range | Notes |
|---|---|---|---|---|
| `location` | StringName | | `counter`, `warm_spot`, `window_sill`, `fridge`, `proofing_box` | `&""` only for a raw environment (`EnvironmentState.make()`, reference traces and tests). A game save always has a canonical id |
| `temperature_c` | float | °C | presets 4..30 | Effective temperature. Set from the preset when the location changes (`EnvironmentState.at_location()`). Only `proofing_box` lets the player pick, 24..30. The sim clamps its input to 0..40 |
| `humidity_pct` | float | % | presets 40..70 | Fixed per location, not a player control (D-018). `Session` fills it from the preset on every move |
| `container` | StringName | | the 4 canonical ids | MVP ships `classic_jar` only (D-019) |
| `cover` | StringName | | `loose_lid`, `cloth`, `tight_lid` | MVP is a fixed `loose_lid` (D-019) |
| `changed_unix` | int | s | | Last environment change, applied at a grid point |

Profiles (`Resource`):

| Class | Fields |
|---|---|
| `FlourProfile` | `id`, `speed_mult`, `acid_mult`, `water_absorption`, `gas_retention` (spec §4 `retain`: how well the paste holds gas), `food_value` (nothing reads it yet), `tint: Color` (for `VisualMapper`), `fleck: float` 0..1 |
| `LocationPreset` | `id`, `temperature_c`, `temperature_min_c`, `temperature_max_c`, `humidity_pct`. No daily swing in v1 |
| `ContainerProfile` | `id`, `inner_radius_m`, `inner_height_m`, `liner_height_m`, `scene_path`, `dryness_mult` (spec §2.2 `container_dry`). classic_jar v0 (art contract, 2026-11-26): outer D 84 mm, H 170 mm, wall 3.5 mm, base 8 mm, inner r 0.0385, inner height 0.162, liner top 0.125 |
| `CoverProfile` | `id`, `dryness_mult` (spec §2.2 `cover_dry`), `node_name`. The v0 `evaporation_mult` and `mold_risk_mult` are **dropped**: spec §2.2 says covers and containers change only `dryness`, and mold only through it |

**Where the numbers live (D-042).** `SimConstants` holds every sim number and table, mirroring `P`, `FLOURS`, `COVER_DRY`, `CONTAINER_DRY` and `LOCATIONS` in `tools/sim-reference/sim.py` exactly, so `qa-engineer`'s DIFF-01 has one source to check. `FLOURS` rows are `[speed, acid, absorb, retain]`. `LOCATIONS` rows are `[temperature_c, humidity_pct, temperature_min_c, temperature_max_c]`. `Sim`, `StateDeriver` and the action validators read `SimConstants` directly. `VisualMapper` reads `SimCatalog.TINTS` and `SimCatalog.FLECKS` (placeholders until art-director's per-flour values land).

**No `data/*.tres` file exists.** The only file in `data/` is `feed_recipe.json` (§4.3, 6D), read by core, never by sim. It replaced 6A's `feed_amounts.json` (§4.1), which 6D's wave 3 deleted. `SimCatalog.builtin()` builds the four profile dictionaries (`Dictionary[StringName, FlourProfile]` and so on) in code from those tables. `Session` builds it once and passes it to `validate()`, `CatchUp.run()` and `EventContext`, so data-driven profiles can replace it later without a signature change. The sim never calls `load()`. Moving numbers into `.tres` files would add a second copy to keep in sync, so it waits until a designer needs to tune without code.

Cover id to GLB node (art-director contract): `loose_lid` = `Jar_Lid_Loose`, `tight_lid` = `Jar_Lid_Tight`, `cloth` = `Cloth_Cover`.

## 4. Actions

Base `GameAction` (`RefCounted`): `kind: StringName`, `at_unix: int` (set by `Session` to the real time, never by UI), `validate(state, env, catalog) -> StringName` (`&""` means ok, otherwise a reason key). Reason keys are tr keys in the `architecture.md` §10 format, constants on `GameAction` (`REASON_KEEP_RANGE`, `REASON_MASS` and so on) with rows in `src/i18n/pending_core.csv` (now all in `en.csv`). A feed on a moldy starter returns narrative's `MOLD_FEED_BLOCKED`. Smell and place return `REASON_MOLDY_LOCKED` (D-043). `Session.apply()` itself returns `REASON_NOT_READY` before boot and while a worker-thread catch-up runs (D-050), and `REASON_EVENT` for an ack of an event that isn't pending.

| Class | `kind` | Fields | Validation, in order |
|---|---|---|---|
| `FeedAction` | `feed` | `kept_g: float`, `flour_g: Dictionary[StringName, float]`, `water_g: float`, `hooch_choice: StringName` (`pour_off` default, or `stir_in`; spec §2.1) | Not moldy. `1 <= kept_g <= state.mass_g`. Flour ids canonical, each >= 0, total > 0. `water_g >= 0`. Hydration 40..200%. `mass_after_g <= 155` (below). `hooch_choice` canonical. **6C:** the keep, flour, water and total checks become `FeedBounds.check()` (§4.2). **6D:** not moldy; flour ids canonical, each >= 0, and the map may be empty (an adjust); `water_g >= 0`; `hooch_choice` canonical; then `FeedLimits.check()` (§4.3): keep 0.001 g to `mass_g`, total from min(5, the jar) to 200 g. No flour minimum, no hydration range and no ratio cap. `is_feed()` is flour total > 0 |
| `SetEnvironmentAction` | `environment` | `env: EnvironmentState` (full replacement). Build with `SetEnvironmentAction.to_location(id, temperature_c = NAN)` | Not moldy (`REASON_MOLDY_LOCKED`). Ids canonical, temperature inside the preset's min..max |
| `SmellAction` | `smell` | none | Not moldy (`REASON_MOLDY_LOCKED`, D-043). The UI shows the "Best not" card instead, so the sim never reads a moldy starter's smell |
| `InspectAction` | `inspect` | `inspect_kind: StringName` (`bubbles`, `consistency`, `height`, `surface`, `development`) | Canonical kind |
| `RenameAction` | `rename` | `new_name: String` | 1 to 16 chars after trim (`GameAction.NAME_MAX_CHARS`) |
| `AckEventAction` | `ack_event` | `event_uid: int`, `choice: StringName` (may be empty) | `event_uid > 0`. `Session` also checks the ledger, because `validate` can't see it |
| `DiscardStarterAction` | `discard_starter` | `new_name: String` (the new starter's) | Only when moldy (`REASON_NOT_MOLDY`), and a valid name. Memorial plus new starter in one save (D-047). `Session.restart_preset()` says which preset comes next (`first_restart`, then `restart`) |
| `AdoptStarterAction` | `adopt` | `starter_name: String`, `path: StringName` (`skip` default, or `tour` in Phase 4) | Only while the starter has no name (`REASON_ADOPT`), `path` in `PlayerHistory.ONBOARDING_PATHS`, and a valid name (`REASON_NAME`). Writes no journal line; the first feed after it writes the Day one page (§6) |

**Hooch choice.** Both choices end with `hooch = 0`. `stir_in` adds `5 × hooch` hydration points to the kept culture. `pour_off` has no other sim effect (spec §2.1, §6, V20). The journal's feed `data` records it.

**Feed mass (D-042).** The UI never builds the grams itself. 6A's sheet took them from `Session.preview_amount()` and the amounts table (§4.1, deleted in 6D's wave 3), and 6D's draft measures them (§4.3). The math underneath is `FeedAction.from_ratio(f, w, flour_id, hydration_pct = 100)`, the `game-mechanics.md` §2.3 formula: total after feeding near `TARGET_TOTAL_G` = 150 g, keep derived, and flour and water rounded to 5 g when `f >= 5`. The 1:5:5 preset therefore gives keep 14, flour 70, water 70, which is **154 g**. Validation caps the total at 150 + `MASS_TOLERANCE_G` = **155 g** (v0 said ±1 g, which rejected that preset). Since D-090 there is no lower bound: a jar lighter than the amount to keep keeps all of itself and the feed goes ahead. 6C replaces this rule with the scientist's hand-feed bounds (§4.2, D-094), and 6D with the physical limits only (§4.3). The action still carries grams, so the sim and the journal never depend on UI math.

`FeedAction` derived values: `flour_total_g()`, `ratio() -> Vector2` (x = `flour_total_g/kept_g`, y = `water_g/kept_g`, read as `1 : x : y`), `hydration_pct() = water_g / flour_total_g * 100`, `mass_after_g()`, `ratio_text()` (`"1:5:5"`, the `{ratio}` arg), `main_flour()` (most grams, the `{flour}` arg), `copy()`, and `from_dict()` (rebuilds `PlayerHistory.last_feed`; numbers may be hex strings). `Session.last_feed_action()` is "feed like last time" (AC-05.3): the last accepted feed field by field, or 1:1:1 `white_bread` before the first feed.

### 4.1 Feed sheet: fixed amounts, `FeedPlanner` and `FeedPreview` (D-087, Phase 6A)

> **6D retired the amounts** (§4.3, D-115). T1's wave 3 commit (0135504, `architecture.md` §17.9) deleted `FeedAmounts` (with `matches_any()`), `FeedAmount`, `data/feed_amounts.json`, `get_feed_amounts()`, `read_feed_amounts()`, `FEED_AMOUNTS_PATH`, `preview_amount()`, `amount_for()`, `FeedPreview.amount_id`, and the routine-note write (`_note_routine_hint()`, `_routine_note_allowed()`). `FeedPlanner`, `FeedPreview`, `preview_feed()` and `FeedAction.from_preset()` stay. `FeedPreview.routine_hint` is still computed, and nothing shows it. The counter's note comes from `Session.routine_note_due()` (`architecture.md` §17.6). `PlayerHistory.routine_hint_unix` still loads and is no longer written (§5). Light, medium and hearty survive only as test references (BT-17, the golden traces, `from_preset()` at 1, 2 and 5). The rest of this section is the 6A record.

Feeding is always now (D-087). The "When will you check next?" question, its three answers and the routine hint are gone. The sheet offers the designer's fixed amounts in grams, and the forecast stays as the result line. Agreed with `t1-core` on 2026-12-06. Names are final; the build lands in two commits (below).

**The amounts are data.** `data/feed_amounts.json` is the first file in `data/` (§3): the designer can change the numbers without code. `Session` reads it once at boot with `FileAccess` (core, never sim). If the file is missing or invalid, it logs one `push_error` and uses `FeedAmounts.builtin()`. A test pins `builtin()` to the shipped file field by field, so the fallback can't drift. The export presets' `include_filter` lists `data/*.json`.

| Class (`src/sim/`) | Fields and methods |
|---|---|
| `FeedAmount` | `id: StringName` (`^[a-z][a-z0-9_]*$`), `kept_g`, `flour_g`, `water_g` (float grams at 100% hydration) |
| `FeedAmounts` | `amounts: Array[FeedAmount]` (display order: `light`, `medium`, `hearty`, D-090), `default_id`, `tour_id` (onboarding B7; both `light` in the shipped file). `from_dict(d) -> FeedAmounts`, null when invalid: a duplicate or malformed id, `default_id` or `tour_id` missing from the list, flour ratios not strictly rising in display order (the nearest rule needs it), or any amount whose `action(id, flour, 100)` fails `FeedAction.validate()` on a full starter. So a bad file can never put an amount on the sheet that Mix would refuse. Also `builtin()`, `ids()`, `find(id)`, `heartiest_id()`, `action(id, flour_id, hydration_pct, jar_mass_g = INF) -> FeedAction` (keeps all of a lighter jar, D-090), `id_for(feed) -> StringName`: always the **nearest** amount, never `&""` (below) |

- **Grams.** At 100% an amount gives its grams exactly: `light` 50/50/50, `medium` 30/60/60, `hearty` 14/70/70 (kept/flour/water, D-090). At 60% or 125% (the hydration unlock) it keeps its flour-to-kept ratio through `FeedAction.from_preset()`, so the total stays near 150 g and `validate()` still passes (§4). Amount ids are UI-only and never saved, so they are not canonical sim ids.
- **Nearest amount (D-090).** `id_for(feed)` compares the feed's flour-to-kept ratio with boundaries at the geometric mean of neighboring amounts' ratios, rounded to 0.1 (1.4 and 3.2 for the shipped file). It computes the ratio from grams in double precision, because `FeedAction.ratio()` is a 32-bit `Vector2` and 1.4 reads as 1.3999999 there.
- **`Session` API** (read-only, changes nothing): `get_feed_amounts() -> FeedAmounts`; `preview_amount(amount_id, flour_id, hooch_choice = &"pour_off", hydration_pct = 100.0) -> FeedPreview`; `preview_feed(feed) -> FeedPreview` (no `answer` argument); `amount_for(feed) -> StringName`, the nearest amount (never `&""`); `static read_feed_amounts(path) -> FeedAmounts`, a quiet null on any failure. `preview_amount()` passes the jar's `mass_g` to `action()`. Applying stays `apply(preview.action)`. `FeedAction` doesn't change.
- **Cost.** A preview runs one forecast (about 700 steps, well under the 40 ms the 3-forecast `plan()` took, Mac estimate). The sheet's prewarm on touch-down (AC-35.4) still applies.

`FeedPlanner` (`src/sim/feed_planner.gd`, pure) keeps `preview()`, `HYDRATION_PRESETS`, `HYDRATION_IDS` and `SLICE_HYDRATION_PCT`. `FeedPreview` fields: `action: FeedAction` (apply it as is; the UI may change `hooch_choice` first), `amount_id` (the nearest amount), `discard_g`, `kept_g`, `flour_g`, `water_g` (whole grams), `ratio_text`, `forecast: PeakForecast`, `window_key` (`WINDOW_*` or `&""`), `fit_key` (`&""` or `FEED_FIT_FRIDGE` on the amount path; `_TOO_WARM` and `_TOO_COOL` are retired with no replacement, D-090, and only the deprecated `plan()` still sets them), `timing` (`early`, `on_time`, `late`, `very_late`, `rescue`), `note_key` (`FEED_EARLY_NOTE`, `FEED_RESCUE_NOTE` or `&""`), `hooch_step: bool` (hooch >= 0.10), `reason_key` (what `apply()` would return, `&""` when ok). Nothing in the preview blocks a feed; only `apply()` validates.

**Removed by D-087**, in two `t1-core` commits so the gate never breaks while `t3-ui`'s old sheet still reads them:
1. Additive. The new API lands; the old one is marked deprecated.
2. Removal, after `t3-ui`'s sheet commit and in the same merge: `Session.plan_feed()`, `FeedPlanner.plan()`, `ANSWERS`, `ANSWER_WINDOW_H`, `ANSWER_RATIO`, `RATIOS`, `FeedPreview.answer` and `fits_window`, and `preview_feed()`'s `answer` argument. No event rule reads an answer. The `&"later"` in `flow_sheet.gd` is an event ack choice, not a feed answer.

**The routine hint stays (D-090), under narrative's new key.** It shows on the existing once-a-day condition and only when the selected amount isn't the heartiest. `preview_feed()` and `preview_amount()` always return `routine_hint` false (they are read-only); the sheet asks for it, and `Session._note_routine_hint()` records the showing in `PlayerHistory.routine_hint_unix`, skipping it when `id_for(feed) == heartiest_id()`. The field stays live, so no save change.

### 4.2 Hand feed: `FeedDraft` and `FeedBounds` (Phase 6C, D-088, D-094)

> **Superseded by §4.3 in 6D.** T1's wave 3 commit (0135504, `architecture.md` §17.9) deleted both classes, `SimConstants.HAND_*`, `Session.begin_hand_feed()` and `VisualMapper.during_feed()`. This section is the 6C record. Still live from it:
> - `RESUME_MAX_S` and `survives_resume()`, now on `JarDraft`;
> - `hooch_g()` and `jar_g()`, now on `FeedLimits`, and `SimConstants.HOOCH_MASS_FRAC`;
> - `QA_HAND_FEED_SAVE_DIR` and `QA_HAND_FEED_SETTINGS`. The `--qa-hand-feed` flag now takes a point (`DevFlags.QA_HAND_FEED_POINTS`, `commit` included) and ignores 6C's step ids.
>
> The whole-gram rule below (D-109, D-113) lapsed: a 6D action carries the draft's exact grams.

Both pure, in `src/sim/` (T1). Neither is ever saved. The step machine that holds the draft is T3's `HandFeedFlow` (`architecture.md` §16).

**`FeedBounds`** mirrors `cap_hand_feed(jar_g, kept, flour, water)` and `hand_feed_notes()` in `tools/sim-reference/sim.py` exactly (spec v1.2 §21.4), including its rounding. Its numbers live in `SimConstants` beside the spec's knobs, so DIFF-01 has one source to check. It repeats the reference's float operations in the same order (`f * hyd_min / 100.0`, never `f * 0.5`), so QA's seeded sweep against `sim.py caps` matches exactly.

| Bound | Value | Applied by |
|---|---|---|
| `jar_g` | `mass_g`, less `hooch_g` after a pour-off. `hooch_g = HOOCH_MASS_FRAC × hooch × mass_g`, `HOOCH_MASS_FRAC` = 0.3 (spec §21.3) | |
| Keep | min(5, `jar_g`) to min(100, `jar_g`) g: under 5 g in the jar, keep all of it | `cap()` |
| Flour | max(10, 0.5 × keep) to (200 − keep) ÷ 2 g | `cap()` |
| Water | 0.5 × flour to min(1.5 × flour, 200 − keep − flour) g, so the total is at most 200 g | `cap()` |
| Total floor | 50 g. A visual floor only: the sim is fine at 20 g (spec §21.4). Not in `cap()` and not in `check()`; `FeedDraft.can_advance()` waits on it | the UI's Next |
| Soft notes | flour ÷ keep under 1 (`thin_feed`) or over 10 (`big_feed`). A note, never a cap | `notes()` |

- `cap(jar_g, kept_g, flour_g, water_g) -> PackedFloat64Array`: the capped `[keep, flour, water]`, in that order. **Not a `Vector3` (D-109):** `Vector3` is 32-bit in this build (37.123456789012345 comes back as 37.1234550476074), so it could never match `sim.py` to HF-01's 1e-9. The ranges are never empty (spec §21.4).
- `check(action: FeedAction, state: StarterState) -> StringName`: what `FeedAction.validate()` calls in 6C, after the moldy and canonical-id checks. Keep from min(5, `jar_g`) to min(100, `state.mass_g`), so 6A's keep-all of the whole jar (D-090) still passes; flour and water as in the table, on the flour total; total at most 200 g. A float tolerance under 0.5 g (T1 picks it), since the scale is in whole grams. `&""`, `REASON_KEEP_RANGE`, `REASON_FLOUR`, `REASON_WATER` or `REASON_MASS`. The 6A amounts at 60%, 100% and 125% all pass: the most flour is 85 g at a 17 g keep (1:5:5 at 60%), under its 91 g cap.
- `notes(kept_g, flour_g) -> Array[StringName]`: the soft-note keys (narrative writes them).

**`FeedDraft`** (`RefCounted`):

| Field | Type | Unit | Range | Notes |
|---|---|---|---|---|
| `step` | StringName | | `open_lid`, `hooch`, `discard`, `flour`, `water`, `stir`, `band`, `close_lid` | Mechanics §15.2 order. `hooch` only when there's visible hooch |
| `jar_g` | float | g | 0..`mass_g` | Taken at the start, after the hooch choice |
| `hooch_g` | float | g | 0..0.3 × `mass_g` | Taken at the start |
| `hooch_choice` | StringName | | `pour_off`, `stir_in` | |
| `hooch_poured_g` | float | g | 0..`hooch_g` | Hooch poured off so far. `pour_hooch(g)` adds to it and sets `hooch_choice` to `pour_off` |
| `kept_g`, `flour_g`, `water_g` | float | g | `FeedBounds` | Whole grams, what the scale shows (D-109) |
| `flour_id` | StringName | | canonical flour | One flour per hand feed |
| `target` | `FeedAction` | | | The suggested amount, a marker on the scale. Never required |
| `stir` | float | | 0..1 | Mixing progress. The sim has no mixing term |
| `band_k` | float | | -1, or 0..1 | Where the player slid the band. -1 when skipped |
| `reason_key` | StringName | | | Set, and nothing else, when `Session.begin_hand_feed()` refuses: `REASON_NOT_READY`, `REASON_EMPTY_JAR`, `MOLD_FEED_BLOCKED`, `REASON_FLOUR` (a flour id that isn't canonical, D-113), checked in that order |

- `RESUME_MAX_S` = 600 (mechanics §15.5, D-094). `static survives_resume(summary: CatchUpResult) -> bool`: true when not `reanchored` and `to_unix - from_unix < RESUME_MAX_S` (`architecture.md` §16.5). The span adds the 0 to 59 s the background was past its grid point, so a real absence of 9:00 or less always resumes and 10:00 or more always drops.
- `available_g()`, `set_kept(g)`, `add_flour(g)`, `add_water(g)` (each clamps through `FeedBounds.cap()` and returns the grams accepted), `pour_hooch(g)` and `finish_hooch()` (the Hooch step), `apply_input(step, amount)` (the one entry for a gesture's proposal; ignores a step that isn't current), `can_advance() -> StringName` (`&""` or what Next waits for: keep above 100 g, flour or water under their minimum, total under 50 g, stir unfinished), `limit_key()` (the note for the bound the current amount sits on), `bound_g(note_key)` (that note's `{grams}`, whole, or -1), `notes()`, `back_step()` (where ‹ goes, or `&""`), `scale_g()` (whole grams on the scale at this step), `target_g(step)` (the whole-gram target of a gram step, so an assist lands on it exactly, `round()` half away from zero), `to_action() -> FeedAction` (whole grams, `{flour_id: flour_g}`, the hooch choice; `FeedBounds.cap()` again against the jar the draft measured), `copy()`.
- **Whole grams (D-109, D-113).** What the player measures, and so what applies, is whole grams, as the scale reads. The one exception: a jar whose weight isn't whole, kept whole (a keep-all), applies its exact weight, never more than is there (37.8 g applies while the scale shows 38 g). The quick path's presets keep their exact water, so 6A's amounts and the golden traces don't move.
- **`QA_HAND_FEED_SETTINGS`** (`GameSession`, debug builds only): `user://saves_qa_hand_feed/settings.cfg`. The `--qa-hand-feed=<step>` child process (architecture §16.7, HF-07b) uses the save folder `QA_HAND_FEED_SAVE_DIR` and this settings file beside it, so it never reads or writes the player's real settings. Not part of the save schema.

### 4.3 6D free feeding: `JarDraft`, `FeedLimits` and `FeedRecipe` (D-115)

All three pure, in `src/sim/` (T1). None is ever saved. `architecture.md` §17.2 lists `JarDraft`'s fields, ops and reads; this section gives the units, ranges and rules they must keep. `HandFeedFlow` (T3) holds the draft.

**`FeedLimits`** (replaces `FeedBounds`). The numbers are the scientist's (spec §22.1 and §22.7, v1.3), in `SimConstants`.

| Constant | Value | Unit | Rule |
|---|---|---|---|
| `JAR_CAPACITY_G` | 200 | g | The most the jar holds, every part counted. Pours stop at it. Moves to `ContainerProfile` with a second container (P2) |
| `SCRAPE_G` | 5 | g | What a spoon can't get out, of the **total** contents. A pour-out stops at it. A jar at or under it pours nothing |
| `USUAL_RATIO_MIN`, `USUAL_RATIO_MAX` | 1, 10 | flour ÷ kept | Soft notes only, inclusive |
| `USUAL_HYD_MIN`, `USUAL_HYD_MAX` | 60, 125 | % | The jar's hydration (all water over all flour, kept starter included). Soft notes only, inclusive |
| `CHECK_TOL_G` | 0.01 | g | `check()`'s float tolerance on every limit |

- `check(action, state) -> StringName`: `kept_g` from 0.001 g (`Sim.feed()`'s floor, spec §22.1) to `state.mass_g`, then the total at least min(`SCRAPE_G`, `jar_g(state, choice)`), both else `REASON_KEEP_RANGE`; the total at most max(`JAR_CAPACITY_G`, `jar_g(state, choice)`), else `REASON_MASS`. The max keeps a stir or a pour-out valid on a jar that already holds more than 200 g (no save does today).
- `hooch_g(s)` and `jar_g(s, choice)`: unchanged from `FeedBounds` (`HOOCH_MASS_FRAC` 0.3).
- `notes(s: StarterState, action: FeedAction) -> Array[StringName]`: mirrors `usual_notes()` in `sim.py` (spec §22.7) by running `Sim.feed()` on a copy. Thin (flour ÷ kept under 1), big (over 10), stiff (the jar's hydration under 60), runny (over 125), and dry (`Sim.dry_factor(fed copy) < 0.5`, an effective hydration under 30%, spec §22.4; the same pure function as the sim's `dormant` cause `dry`). Empty when nothing was added. The copy keys are ux's and narrative's (`COUNTER_NOTE_*`).

**`JarDraft` invariants** (HF-02 checks each one after every op of a seeded random sequence):

| Invariant | Why |
|---|---|
| `0 <= loose_flours_g[id] <= flours_g[id]` and `0 <= loose_water_g <= water_g` | Loose is part of what's in the jar |
| `total_g() <= max(JAR_CAPACITY_G, jar_g)` | Pours stop at the room left |
| After a pour-out, `total_g() >= min(SCRAPE_G, total before)` | The scrape always stays |
| `kept_g` never rises; flour and water fall only by a pour-out, by the same share as `kept_g` | Proportional pour-out (`architecture.md` §17.2) |
| `hooch_state`: `none` stays `none`; `on_top` goes to `poured` (the first pour-out) or `stirred` (the first stir), and then never changes | One hooch decision per feed |
| `bag` is in `bags`, which are all four flours (D-116) | Only a bag on the counter can pour |
| Every gram is a 64-bit float, never rounded. The scale and the journal round half away from zero for display only | Exact grams in the action (D-115 supersedes D-109) |
| `hydration_pct()` equals the `culture_hydration` `Sim.feed()` stores for `to_action()`, within 1e-9 | The live line shows what the starter will be (sci-6d) |

**`FeedRecipe`** and **`data/feed_recipe.json`** (replace `FeedAmounts` and `data/feed_amounts.json`). The numbers are the game designer's (mechanics §16.3). Read once by `Session` with `FileAccess`, with `FeedRecipe.builtin()` and one `push_error` as the fallback, and a test that pins the two equal. Example (the shipped values):

```json
{
	"version": 1,
	"first_feed": {"kept_g": 50, "flour_g": {"white_bread": 50}, "water_g": 50, "hooch_choice": "pour_off"},
	"routine_big_ratio": 3.2
}
```

| Field | Type | Unit | Range | Notes |
|---|---|---|---|---|
| `version` | int | | 1 | The file's own format, not the save's |
| `first_feed` | `FeedAction` dict | g | passes `FeedLimits.check()` on a 50 g jar | "Do it for me" before any feed with flour. Same shape as `PlayerHistory.last_feed` |
| `routine_big_ratio` | float | flour ÷ kept | > 0 | The routine note shows when the last feed was under it. The only home of 3.2: `Traits` has no such constant today |

- `repeat(last: FeedAction, avail_g, capacity_g, scrape_g) -> FeedAction` (`last` null means `first_feed`): `architecture.md` §17.4. Whole grams, each present flour at least 1 g, the keep at least min(scrape, `avail_g`), the total at most `capacity_g`, the ratio kept as closely as whole grams allow.

`ActionResult`: `ok: bool`, `reason_key: StringName`, `action_kind: StringName`, `readout: RefCounted` (a `SmellReadout`, `InspectionReadout` or null), `events: Array[SimEvent]`, `journal_entry: JournalEntry` (null when rejected, or when a smell or inspect was deduped per `game-mechanics.md` §4).

## 5. Events

### `SimEvent`
| Field | Type | Notes |
|---|---|---|
| `uid` | int | From `EventLedger.next_uid` |
| `id` | StringName | Rule id, for example `&"peak_now"`. Text keys come from the id in the `events-catalog.md` format, never stored: `EVENT_<ID>_TOAST`, `EVENT_<ID>_JOURNAL_TITLE`, `EVENT_<ID>_JOURNAL_BODY`, plus personality variants (`EVENT_PEAK_NOW_PATIENT`) |
| `tier` | StringName | `info`, `nudge`, `attention` |
| `created_unix` | int | Sim time of the step that fired it |
| `local_minute_of_day` | int | 0..1439 |
| `payload` | Dictionary | Primitives only (int, float, String, bool). For example `{"peak_unix": ..., "peak_rise": 2.3}`. After a load, `peak_rise` is a hex string: read numbers with `DictReader.float_of()` (§1) |
| `expires_unix` | int | 0 = never |
| `expires_if` | StringName | Condition id that drops a stale event, for example `&"state_not_hungry"`. Empty = none |
| `not_before_unix` | int | Quiet-hours deferral |
| `status` | StringName | `pending`, `shown`, `acked`, `expired` |

Methods: `presentation()` gives `toast` (info), `card` (nudge) or `sheet` (attention), and `key_for(part)` builds `EVENT_<ID>_<PART>` (`TOAST`, `TITLE`, `BODY`, `BTN`, `DISMISS`, `AWAY`, `JOURNAL_TITLE`, `JOURNAL_BODY`). Payload conventions agreed with T4: `time_unix` (int, fills `{time}`); `warning_signs` has `began_unix` (the admitted step, D-048); `peaked_while_away` has `peak_rise` (float) and `rise_word` (`SMALL`, `NEAR`, `DOUBLE`, `BIG`).

### `EventRule` (not saved)
`id`, `tier`, `cooldown_s: int` (0 = none), `one_time: bool` (once per **save**; "once per starter" rules use `RuleFacts.fired_for_starter()` instead), and `evaluate(ctx) -> SimEvent` (null when it doesn't fire). Rules keep **no state**: one shared list serves the main thread and the catch-up worker (`architecture.md` §7).

### `EventLedger` (saved)
`next_uid: int`, `last_fired_unix: Dictionary[StringName, int]`, `once_flags: Dictionary[StringName, bool]`, `day_key: String` (local `YYYY-MM-DD`), `day_counts: Dictionary[StringName, int]` (per tier, current local day only), `pending: Array[SimEvent]` (cap 20; the oldest `info` is dropped first).

### `EventContext` (not saved)
`prev_state`, `prev_derived: DerivedState` (the derivation of `prev_state`, so `state_enter` rules compare labels without re-deriving), `state: StarterState`, `derived: DerivedState`, `env`, `history: PlayerHistory`, `ledger`, `now_unix`, `local_minute_of_day`, `utc_offset_s: int` (for day keys via `LocalDay.day_key()`), `app_foreground: bool`, `last_action: GameAction` (null on plain steps), `catalog` (for `Forecast` calls such as `warm_and_quick`'s 22 °C run), `day_index: int` (cache: the `LocalDay.day_index()` the ledger was last rolled to, -1 = not yet; the day key string is built only when it changes).
- On a step that follows an action, `prev_state` is the state **before** the action (`comeback` reads its `starved_h`). On a plain step, it is the state one step earlier.
- No RNG. Rules are deterministic functions of the context. Phase triggers read `derived.rise_phase`, not `derived.state`.

### `PlayerHistory` (saved; counters requested by `game-designer`)
Every `*_unix` field is grid-aligned sim time (0 = never) unless it says "real time". Rows marked "per starter" reset in `reset_for_new_starter()` (adoption and discard); earned knowledge (smells, seen counts) and `last_feed` stay.

| Field | Type | Used by |
|---|---|---|
| `consecutive_early_feeds` | int | `fed_before_peak` |
| `last_strong_peak_rise` | float | `back_to_strength`: the last `peak_rise` from a cycle with `vigor_at_feed >= 0.75` **that reached `at_peak`** (D-048), so a cut-short or fridge cycle never becomes the reference |
| `cycle_reached_peak` | bool | Per starter. This cycle's `rise_phase` entered `at_peak`. Cleared by a feed |
| `smelled_descriptors` | `Dictionary[StringName, bool]` | `nose_for_it` milestone |
| `seen_counts` | `Dictionary[StringName, int]` | Meaning-line fade after 3. Keys `smell.<id>`, `inspect.<kind>.level_<n>` |
| `recent_feed_unix` | `Array[int]` (newest last, cap 3) | Feed-sheet routine hint (gaps between the last 3 feeds) |
| `daily` | `Array[DailyBucket]` (P1) | Traits. Ring of 14: `day_key`, `hours_warm` (>= 24 °C), `hours_cool` (<= 18 °C), `feeds`, `ratio_sum`, `changes`, `comebacks`. **6D:** an adjust touches none of them, and `comebacks` counts only a feed at full strength, `Sim.feed_strength(before, feed)` = 1 (a fresh flour share of 0.40 or more; gd-6d, `architecture.md` §17.6) |
| `real_feeds` | int | Per starter. Accepted feeds. `first_rise`, memorial feed count |
| `last_feed_unix`, `last_feed_timing` | int, StringName | Per starter. Grid time and timing class of the last feed |
| `last_very_late_feed_unix` | int | Per starter. Last `very_late` or `rescue` feed. Arms `back_to_strength` and survives the next feed |
| `fridge_left_unix` | int | Per starter. A cold-dormant jar left the fridge (a fridge wake) |
| `unhealthy_left_unix` | int | Per starter. A feed ended `unhealthy`. `warning_signs` re-arms 24 h later |
| `peak_seen_foreground` | bool | Per starter. Any foreground step or action during this `at_peak`. `peaked_while_away` fires only if false |
| `cycle_peak_unix` | int | Per starter. Latest step with `rise >= peak_rise`: the `{time}` of the peak lines |
| `peaks`, `best_rise` | int, float (ratio) | Per starter. Memorial stats |
| `warm_unfed_s` | int (s) | Per starter. Seconds since the last feed at `temp_c >= 11` °C, before mold. Memorial `unfed_days` |
| `last_feed` | Dictionary | `FeedAction.to_dict()` of the last accepted feed (canonical, so numbers may be hex strings). Kept across starters. **6D:** only a feed with flour writes it, never an adjust. `flour_g` was always a map, so a blend fits with no change. "Do it for me" repeats it through `FeedRecipe.repeat()` (§4.3) |
| `onboarding_path` | StringName | `tour` or `skip` from adoption until the first feed writes the Day one page, then `&""` |

| `routine_hint_unix` | int | **Real time** the feed sheet last showed the routine hint (D-090 keeps it under a new copy key, §4.1). **6D:** still loads, and since wave 3 (0135504) no feed writes it. The note shows when the counter opens, and T3 records it in `SettingsStore.routine_note_unix`, real time, an optional settings key reset by "Erase all data" (`architecture.md` §17.6) |

`cycle_reached_peak` and every row from `real_feeds` down are Phase 3 additions and optional on load (§1).

## 6. Journal

### `JournalEntry`
| Field | Type | Notes |
|---|---|---|
| `uid` | int | |
| `starter_id` | String | Which starter. The journal outlives a starter (memorial, then a new one) |
| `at_unix` | int | Real time of the act (not grid time). `state_change` and `event` entries use the sim time they happened. It can run backwards across a clock hold or re-anchor, so the journal is shown in `uid` order, never sorted by time |
| `kind` | StringName | `feed`, `hooch`, `environment`, `smell`, `inspect`, `event`, `state_change`, `milestone`, `rename`, `memorial` (`JournalEntry.KINDS`). **6D adds `adjust`:** a lid put on after a pour-out, water or a stir with no flour. Its `data` is the `FeedAction` dict, as a feed's is. It isn't a `feed`, so the memorial's feed count and every feed rule skip it. **Phase 8 adds `spill`** (§11.5): the overflow since the last action, written just before the next action's own entry. Text keys are narrative's |
| `state_id` | StringName | State at that moment |
| `text_key` | StringName | A tr key: `JOURNAL_LOG_FEED` (or `_AT_PEAK`, `_RESCUE`), `JOURNAL_LOG_FEED_GRAMS` (or `_GRAMS_AT_PEAK`; 6C, narrative, below), `JOURNAL_LOG_HOOCH_POURED` or `_STIRRED`, `JOURNAL_LOG_MOVE_<LOCATION>`, `JOURNAL_LOG_SMELL`, the readout's `INSPECT_..._OBS`, `JOURNAL_LOG_RENAME`, `EVENT_<ID>_JOURNAL_TITLE` (or `EVENT_PEAKED_WHILE_AWAY_AWAY_<WORD>`), `STATUS_<STATE>_WORD`, `JOURNAL_DAY_ONE_TITLE`, `MEMORIAL_TITLE` |
| `args` | Dictionary | ints, Strings and bools for every placeholder. No decimals (§1). A feed sends `{"ratio": "1:5:5", "flour": "FLOUR_WHITE_BREAD", "grams": 14}`. **6C:** a feed that matches no amount (D-110, D-113: at some hydration preset, flour and water each within 1 g, and the keep within 1 g or smaller, read from the feed's own grams; so every quick feed matches, keep-all included, and only a hand feed can miss; the same test as the sheet's "Last time" option, one helper `FeedAmounts.matches_any(feed)`) uses the `_GRAMS` keys, with `keep_g`, `flour_g` and `water_g` added as whole grams, because a ratio like 5:97:98 doesn't fit `{ratio}`. `data` already holds the grams, so nothing else changes and old entries keep their keys. A rescue feed keeps `JOURNAL_LOG_FEED_RESCUE` whatever its grams: it has no placeholders and ignores its args (game-copy §11). There's no `_GRAMS_RESCUE` key. **6D:** one feed line format fits any grams (gd-6d, mechanics §16), so `matches_any()` goes and new entries never use the `_GRAMS` keys. Old entries keep the keys they were saved with, so those keys must stay in the catalog while any save may hold them. The user's phone holds 6C entries today. UI renders with `Session.format_text(text_key, args)`, which is `Keys.format(text_key, args, utc_offset_s)`: an arg that is itself a key is translated first, `time_unix` becomes a local `{time}`, and `start_unix` and `end_unix` become `{start_date}` and `{end_date}`. So the save stores keys and times, never text in one language. An `event` entry copies the whole event payload into `args`, so it can also hold floats no placeholder uses (`peak_rise`, stored as a hex string). Never put such a value in copy |
| `data` | Dictionary | Facts. A feed stores `FeedAction.journal_facts()` (`kept_g`, `flour_g`, `water_g`, `hooch_choice`: only what can't be derived; ratio and hydration follow from the grams, SAVE-13) plus `timing`, `had_hooch` and `feed_u`. A `hooch` entry stores `hooch_choice` and the `hooch` level before the feed. A Day one `milestone` stores `milestone`, `path` and `body_key`. Read numbers with `DictReader.float_of()` (§1) |

`body_key()` gives the expanded text: `data.body_key` when set, `EVENT_<ID>_JOURNAL_BODY` for an `event`, else `&""` (one line only).

What the slice writes (the class comment in `journal_entry.gd` is the full list): a feed line, preceded by a `hooch` line when hooch was visible (>= 0.10) at the feed; one line per admitted event; the Day one `milestone` after the first feed following adoption; `MEMORIAL_TITLE` at a discard; and one line each for move, smell, inspect, rename and state change.

Cap: **400 entries or 100 KB of saved bytes** (`JournalEntry.CAP`, `BYTE_CAP`), whichever comes first (T1, 9551f26, SAVE-13). 100 KB is the journal's share of the 128 KB save budget. Each entry's saved size is computed once and cached (`saved_bytes()`). On overflow, drop the oldest `state_change` entries first, then `inspect` and `smell`, then the oldest `feed`, `hooch`, `environment`, `event` or `rename`. Never drop `memorial` or `milestone`. Why the byte cap: in long play the count cap alone left only the heavier entries, and QA measured 146,561 bytes at day 120. Smell and inspect entries also follow the dedupe rule in `game-mechanics.md` §4 (once per descriptor per rise cycle).

### `Memorial` (saved list, never trimmed)
| Field | Type | Notes |
|---|---|---|
| `starter_id`, `name` | String | |
| `born_unix`, `ended_unix` | int | Adoption and discard. `days_together()` and `dates_args()` (`{start_date}`, `{end_date}`) read them |
| `feeds_count` | int | `max(PlayerHistory.real_feeds, feed entries in the journal)`, so a Phase 2 save still counts |
| `cause` | StringName | `mold`, or `retired` from Phase 8 (a start over, §11.5). For `mold`, `cause_key()` is `MEMORIAL_CAUSE_UNFED` with `cause_args()` `{days}`. A `retired` page has its own key and no unfed line |
| `peaks_count` | int | Phase 3, optional on load (0). From `PlayerHistory.peaks` |
| `best_rise` | float (ratio) | Phase 3, optional on load (0.0). Shown as "2.3×" |
| `unfed_days` | int | Phase 3, optional on load (0). Whole days of `warm_unfed_s`; fridge days don't count (`narrative.md` §9.3) |

`epitaph_key()` is `MEMORIAL_EPITAPH_<1 + seed % 3>` from `StarterState.seed_of(starter_id)`. `Session.preview_memorial()` builds the same record before the discard is committed (null unless moldy).

## 7. `VisualParams` (`VisualMapper.from_state(state, env) -> VisualParams`)

`Session` calls `VisualMapper.from_derived(state, env, derived)` with the derivation it already has, so it derives once per step. Every field maps to a starter-shader uniform **with the same name**, listed in `VisualParams.UNIFORMS`. `VisualMapper` holds a v0 mapping toward the `art-direction.md` §6 look-dev targets; `art-director` and `sourdough-scientist` tune it. This table fixes the names, types and ranges. Units are relative to the starter (ratios and 0..1), so `VisualMapper` never needs jar geometry. Only `level_m` is in meters, and the view converts everything else using `jar_geometry.gd`. One difference from the Phase 1 spike: the spike's `rise` is `ratio - 1` (0 = as fed), and the Phase 2 shader takes the ratio.

| Field / uniform | Type | Range | Meaning |
|---|---|---|---|
| `level_m` | float | 0..0.042 (0..0.162 from Phase 8 wave 1, §11.5) | Fed level: surface height above the starter floor at rise 1.0, from `mass_g` and the container. Also the rubber band height. About 0.030 for 150 g in classic_jar v0 |
| `rise` | float | 1.0..3.0 | The shader's surface height is `level_m * rise` (the art contract's `u_level`). 3.0 at the 0.042 max stays under the 0.125 liner top |
| `dome` | float | -1..1 | -1 collapsed (concave), 0 flat, +1 domed |
| `activity` | float | 0..1 | Breathing and bubble motion speed |
| `bubble_density` | float | 0..1 | Bubbles on the side and the top. **Phase 8:** the cap and the pops only; the side reads `side_density` (§11.5) |
| `peak_line` | float | 0 or 1.0..3.0 | Highest rise this cycle, in the same units as `rise`. 0 = no streak line |
| `lumps` | float | 0..1 | Surface lumpiness (art contract `u_lumps`). Mapping pending sim spec and art |
| `hooch_depth` | float | 0..1 | Liquid band on top, the sim's `hooch` share (spec v1.2 §21.3). The band scales with the fill: `hooch_depth × level_m ÷ 3` in the shader, so 1 is 10 mm at 150 g, 3.3 mm at 50 g and 13.3 mm at 200 g, with `HOOCH_MAX_M` 0.014 and a 0.8 mm floor once `hooch_depth` >= 0.1 so the first sign still shows in a small jar (art §24). Today's shader uses 10 mm at any fill; T2 fixes it. **Phase 8:** the band's thickness moves to `hooch_m`, from the hooch grams through the fill table, capped at 25 mm (§11.5, D-128) |
| `bubble_size` | float | 0..1 | Small and even (young) to large and irregular. **Phase 8:** the cap and the pops only; the side reads `side_size` (§11.5) |
| `streak_amount` | float | 0..1 | Liner streak opacity below `peak_line` |
| `surface_dryness` | float | 0..1 | Skin or crust look |
| `sheen` | float | 0..1 | Glossiness of the surface |
| `tint` | Color | | From `flour_mix` via `FlourProfile.tint` |
| `fleck` | float | 0..1 | Bran flecks (whole_wheat, rye) |
| `dullness` | float | 0..1 | `unhealthy` look, before any mold (art and scientist decide) |
| `mold` | float | 0..1 | Nonzero **only** when the state is `moldy` (hard rule 2) |
| `big_bubble` | float | 0..1 | Nonzero for the cycle's big bubble: from the step `rise_phase` enters `near_peak` while `feed_u >= 0.85` (spec §14.1). The look and the decay are art's |
| `crack` | float | 0..1 | **Phase 4, agreed with `art-director`, lands with T1's Phase 4 contracts.** Rye's fissured top. Invariant: `crack > 0` exactly when the `surface` shape is `cracked` or `sunken_cracked`, the rule in `starter-simulation-spec.md` §14 (v1.1, "Rye cracks"). The rule lives there, not here. So cracks stay through the collapse and are never shown while `moldy` or `unhealthy`. The curve inside that region is art's, with a visible floor so that "exactly when" holds at the thresholds. A property test pins both directions against `Inspection.read(state, env, &"surface")` |
| `time_override` | float | -1 or >= 0 | -1 = use shader `TIME`. Tests and captures set a fixed value |

**6C: the hand feed in progress** (6C's `VisualMapper.during_feed(state, env, draft)`, `architecture.md` §16.3, deleted in 6D's wave 3). From the start, all 0 and false, so every existing trace and golden is unchanged. **6D** keeps the four fields and changes where they come from: `VisualMapper.during_jar(state, env, draft: JarDraft)` (`architecture.md` §17.5). `feed_flour_m` and `feed_water_m` come from the **loose** grams only, `feed_mix` is `draft.mixed_k()`, and the body under them is `from_state(s)` until a pour-out or a stir, then the sim's look of the mixed part. The loose flour's colour per bag is the view's (`draft.loose_flours_g`), not a field.

| Field / uniform | Type | Range | Meaning |
|---|---|---|---|
| `feed_active` | bool (0 or 1 in the shader) | | A hand feed is drawing. False everywhere else |
| `feed_flour_m` | float | 0..0.03 | The dry flour layer on top, in meters, from `flour_g` over the jar's inner area |
| `feed_water_m` | float | 0..0.03 | The water layer, in meters |
| `feed_mix` | float | 0..1 | `draft.stir`: 0 in layers, 1 one paste. At 1 the whole `VisualParams` equals `from_state()` right after the feed, within 0.001 per field. 6D: the close stir lands it at 1 before the lid seats (`architecture.md` §17.5) |

**6D: the dry and wet ends** (spec v1.3 §22.9, art-6d's request). Two `VisualParams` fields that no shader declares yet, so they sit in `VisualParams.PENDING_FIELDS`, apart from `PENDING_UNIFORMS`, which T2's uniform test checks against the shaders (T1, 684cc9b). `copy()` and `to_dict()` carry them, and nothing sets them on a shader. They stay 0 until T1's 6D core maps them, so every existing look, trace and golden is unchanged. When T2 declares one in the starter shaders, T1 moves it into `UNIFORMS` in one small commit. **Done:** both moved in 6D's wave 2 (T1's 4cfc153), and since Phase 8's wave 3 (T1's 822543a) `PENDING_FIELDS` and `PENDING_UNIFORMS` are empty: every field is a uniform (§11.5).

| Field | Type | Range | Meaning |
|---|---|---|---|
| `crumb` | float | 0..1 | The dry crumb: 1 − `Sim.dry_factor()`. 0 from an effective hydration of 40% up, 0.5 at 30% (where the readings `dry_crumb` and `crumbly` start), 1 at 20% and below. The same in every state, the fridge and unhealthy included, with mold drawn on top. Never drives dullness, the unhealthy tell |
| `liquid` | float | 0..1 | The wet end: smoothstep(125, 250, effective hydration). Exactly 1 when consistency reads `watery` (250 and up) |

Non-uniform fields: `cover: StringName` (which lid node is visible). The place set (Phase 4, `art-direction.md` §19) is **not** a `VisualParams` field: it comes from the environment, and the view reads `StarterSnapshot.location` from `state_changed` (`architecture.md` §8.1).

## 8. Readouts

### `SmellReadout` (`SmellModel.read(state, env)`)
`primary: StringName` (descriptor id, or `&""` when nothing reaches 0.15), `secondary: Array[StringName]` (0 to 2, strongest first), `intensity: StringName` (`faint` >= 0.15, `clear` >= 0.35, `strong` >= 0.7), `intensity_value: float` 0..1 (not shown), `is_warning: bool` (true when `musty` is listed; it is then always first), `meaning_key: StringName` (`SMELL_<PRIMARY>_MEANING`), `intensities: Dictionary[StringName, float]` (every descriptor after cold damping, for tests and the journal).
Descriptor ids: `SimConstants.DESCRIPTORS`, the spec §13 order, which also breaks ties (`wet_flour`, `mildly_fruity`, `fresh_yeasty`, `yogurt`, `pleasantly_tangy`, `strongly_acidic`, `alcohol`, `acetone`, `cheesy`, `musty`). No randomness: the same state gives the same smell.

### `InspectionReadout` (`Inspection.read(state, env, kind)`)
| Field | Type | Notes |
|---|---|---|
| `inspect_kind` | StringName | One of the 5 kinds |
| `level` | int 0..4 | Index of the first observation in the kind's order. Only feeds the seen-count key `inspect.<kind>.level_<n>` (meaning-line fade) |
| `observations` | `Array[StringName]` | Spec §14 readout ids in display order, for example `[&"doubled", &"rising", &"streak_line"]` |
| `text_key` | StringName | The observation line, `INSPECT_<KIND>_<STATE>[_<VARIANT>]_OBS`, for example `INSPECT_HEIGHT_AT_PEAK_DOUBLE_OBS`. A recovering starter uses its rise phase |
| `meaning_key` | StringName | The meaning line, for example `INSPECT_HEIGHT_AT_PEAK_MEAN`. Fades after 3 views unless `is_warning`. The sim builds both keys, so the UI never does |
| `is_warning` | bool | `unhealthy` or `moldy`, or a `surface` read that shows `hooch_dark` |
| `camera_target` | StringName | Below |

| Kind | Camera target | Reveals |
|---|---|---|
| `bubbles` | `bubbles` (side close-up) | `activity`, `rise_phase` |
| `consistency` | `top` | `culture_hydration`, `hooch` |
| `height` | `height` | `rise`, `peak_rise` |
| `surface` | `surface` | `dryness`, `hooch`, `mold_risk` stage |
| `development` | `home` | `maturity`, `vigor` |

### `StarterSnapshot` (what the HUD reads; `StarterSnapshot.make(state, derived, env, utc_offset_s = 0)`)
`name`, `state: StringName`, `rise_phase: StringName`, `dormant_cause: StringName` (`cold`, `starved` or `&""`; copy picks the `_COLD` or `_STARVED` line), `since_feed_s: float`, `is_warning: bool` (`unhealthy` or `moldy`), `can_feed: bool` (false when `moldy`), `maturity_stage: StringName` (`young`, `steady`, `mature`, `seasoned` from maturity 0, 0.33, 0.50, 0.83; `SimConstants.maturity_stage()`), `location: StringName`, `empty_jar: bool`, `trait_id: StringName`. The HUD shows the state as an icon plus a word (`Keys.status_word(state, dormant_cause)`, for example `STATUS_DORMANT_COLD_WORD`), never color alone.

**The info line's readings (D-086, Phase 6A, agreed with `t1-core`).** Pure, set in `make()`. `Session` passes `local_utc_offset_s()`.

| Field | Type | Unit | Value | Notes |
|---|---|---|---|---|
| `temperature_c` | float | °C | `env.temperature_c` | The place's set temperature, raw: 4 in the fridge, 24..30 in the proofing box. The HUD rounds to whole °C, so a later °F setting converts from the raw value |
| `temperature_trend` | StringName | | `StarterSnapshot.trend_of(state.temp_c, env.temperature_c)` | `warming`, `cooling` or `steady` (D-091). Not steady while the starter's own `temp_c` is **more than** `SimConstants.TEMP_TREND_C` = 2.0 °C away from the place (strict; the reference model's name, D-096). The line adds a word and an icon, never `temp_c` itself |
| `mass_g` | float | g | `state.mass_g` | The starter only, not the jar. Changes only at a feed; no drift (D-091). The HUD rounds to whole grams |
| `age_days` | int | days | `maxi(state.sim_time_unix - state.born_unix, 0) / 86400` | Elapsed whole days, the same count as `Memorial.days_together()`. **Unused by the line** (it shows `day_number`); kept because QA tests it and it costs nothing |
| `day_number` | int | day | `LocalDay.day_index(sim_time, off) - LocalDay.day_index(born, off) + 1` | **What the line shows** ("Day {day}", D-090). The local calendar day, 1 on adoption day, matching the journal's "Day one". It turns over at local midnight, so a 21:00 adoption reads Day 2 the next morning |

- Measured at `sim_time_unix` (the grid, at most 59 s behind the wall clock), not by reading the clock, so the snapshot stays pure.
- **Empty jar:** `mass_g` 0, `age_days` 0, `day_number` 0, `temperature_trend` `steady`. `temperature_c` is still set, because the place exists. The line is hidden on the empty jar anyway (D-092).
- **The onboarding demo** shows the demo starter's temperature and weight (`get_snapshot()` returns the demo's), with `age_days` pinned to 0 and `day_number` to 1: the demo runs about 400 sim minutes and could otherwise cross midnight (QA's ask).
- **No backstory offset (D-090):** M.'s starter counts from Day 1 like every other, including both kinds of restart. `born_unix` is never moved.
- **How the HUD learns they changed:** through `state_changed`, with no new signal (`architecture.md` §3.3).

### `CatchUpResult`
`from_unix`, `to_unix`, `simulated_s: int`, `capped: bool`, `reanchored: bool`, `steps: int`, `transitions: Array[Dictionary]` (`at_unix`, `from`, `to`, `cause`; `cause` is the `dormant_cause`), `events: Array[SimEvent]`, `snapshots: Array[VisualParams]` (at most 30, evenly spaced; the Phase 2 field, kept), `keyframes: Array[TimeLapseKeyframe]` (the time-lapse feed, below), `play_time_lapse: bool`, `notable: Dictionary` (for example `peak_unix`, `peak_rise`, `hooch_first_unix`).

- **`keyframes`:** at most 30 (`MAX_KEYFRAMES`), oldest first, one per sim time. Always kept: the first frame (the state before the first step), every transition (at most 16, `MAX_TRANSITION_FRAMES`) and the last frame. The rest are evenly spaced samples; when over the cap, the sample with the shortest gap to the frame before it goes first. Empty when nothing was stepped.
- **`play_time_lapse`:** set by `Session` on launch and resume. True when the return summary shows, `keyframes` isn't empty, and the `show_time_lapse` setting is on (§9.1).
- **`time_lapse_duration_s()`:** 3 s at the 1 h return threshold, rising linearly to 6 s at 24 h and beyond (`game-mechanics.md` §8).

### `TimeLapseKeyframe`
`at_unix: int` (sim time), `visuals: VisualParams` (the `VisualMapper` output at that step), `state: StringName`, `dormant_cause: StringName`, `transition: bool` (the state changed on this step; never thinned away). Everything in it came from the sim, so the replay shows only what happened (hard rule 2). The view drives the night factor from `at_unix` (`NightFade.at_unix()`).

### `ReturnSummary` and `ReturnLine` ("while you were away", `src/sim/events/`)
`ReturnSummary.build(result, final_derived)` is pure; `ReturnSummary.for_first_launch(at)` is the empty first-launch case. `Session` builds one on every launch and resume, before `session_ready` or `resumed` fires (`Session.get_return_summary()`).

| Field | Type | Notes |
|---|---|---|
| `show` | bool | `simulated_s >= AWAY_SUMMARY_MIN_S` (3,600 s) and at least one event or transition |
| `first_launch` | bool | The very first launch: no absence to summarize |
| `capped` | bool | Past the 14-day cap (D-024) |
| `title_key` | StringName | `AWAY_TITLE`, or `AWAY_TITLE_LONG` from 3 days or when capped |
| `lines` | `Array[ReturnLine]` | At most 3, oldest first. The `AWAY_CAPPED` row is always kept and always last. `AWAY_QUIET` when nothing else fits |
| `prompt` | SimEvent | At most 1: the attention event, else the newest nudge not already stale at `to_unix` |
| `dropped` | `Array[SimEvent]` | Not shown; already in the journal |
| `away_s`, `from_unix`, `to_unix` | int | |

Keep priority: attention, milestone, peak, hunger (one merged row; `hungry_again` wins over `hooch_forming`), info, moment, ambient. Moment rows come from transitions (`AWAY_ROSE`, `AWAY_FELL`, `AWAY_FRIDGE`, `AWAY_RAN_DOWN`, `AWAY_RECOVERING`, `AWAY_LONG_REST`). The warning line is never dropped.

`ReturnLine`: `kind` (the keep class, or `capped`), `text_key` (`EVENT_<ID>_AWAY` or a variant, or `AWAY_*`), `args` (rendered with `Keys.format()`, so `time_unix` becomes `{time}`; `hours` and `days` are ints), `at_unix`, `event_id`, `event_uid` (`&""` and 0 for a moment row).

## 9. Save schema v1

### 9.1 Files (`SaveStore`, base dir `user://saves/`)
| File | Role |
|---|---|
| `save.json` | Current save |
| `save.tmp` | Write target, renamed over `save.json` |
| `save.prev` | The previous good save |
| `quarantine/<unix>_<name>` | Files that failed to load. Never deleted, except to keep the newest 5 sets |
| `user://settings.cfg` | Player preferences (`ConfigFile`), kept apart so a bad save never resets them, and the reverse (below) |
| `user://saves_time_travel/` | Debug builds only: every save after the first debug time travel of a run, so a scaled timestamp never reaches the real save (`architecture.md` §5.2). `--fixture=` runs use `user://fixture_saves/` (and `_time_travel` after a jump) |

**`SettingsStore`** (`src/core/settings_store.gd`, section `prefs`). The UI changes the fields on `Session.get_settings()`, then calls `Session.save_settings()`, which writes the file and emits `Bus.settings_changed`. A missing file or key keeps the default; a wrong-typed value is ignored.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `reduce_effects` | bool | false | Tier A glass and reduced VFX |
| `reduce_motion` | bool | false | No camera inertia; the time-lapse becomes two stills |
| `show_time_lapse` | bool | true | "Show time-lapse on return". Off still shows the summary card |
| `haptics` | bool | true | ux-design §15. Every haptic moment also has a sound (D-043) |
| `keep_messages` | bool | false | "Keep messages on screen": toasts and cards stay until dismissed (D-043) |
| `notifications` | bool | false | Phase 4 (D-025, D-057). The one opt-in "warning signs" notification, off until the player turns it on |

**No sound or volume setting (D-081).** The phone controls both: its volume buttons set the level, and its silent switch turns the game's sound off (iOS's Ambient audio session). Older builds wrote `sound` and `master_volume`. A settings file that still has them loads quietly: the keys are ignored, with no error and no quarantine, and the next `save_settings()` drops them. Test: `core/test_phase4_session::test_d_081_old_sound_and_volume_keys_load_quietly`.

**No text size setting (Phase 8, `architecture.md` §18.4).** The text size follows the phone's own Text Size, through `NativeBridge.text_size_category()` and `TextSizeMap.step_for()`. `SettingsStore.text_scale` and `TEXT_SCALES` are gone (T1, wave 2). A `settings.cfg` written before that still has `text_scale`: it loads quietly the same way (no error, no warning, every other key kept, and nothing reads it as a text step), and the next `save_settings()` drops it. `save.json` is untouched. Tests: QA's SAVE-22 (`tests/integration/test_ac11_save.gd`, and a Session boot in `tests/unit/core/test_phase4_session.gd`).

### 9.2 File layout
Line 1 is a header. Everything after the first newline is the payload, byte for byte:

```
{"bytes":1874,"format":"sourdough.save","sha256":"<64 hex>","version":1}
{"environment":{...},"events":{...},...}
```

- Payload text: `JSON.stringify(payload, "", true, true)` (sorted keys, full precision). Floats are already hex strings by then (§1), so only ints and strings are JSON numbers and text. Full precision alone is not enough: it fixed `1/3` but leaves about a third of doubles 1 ulp off after parsing **[ran]**.
- `sha256` = `payload_text.sha256_text()`. `bytes` = UTF-8 byte length.
- **The checksum covers the stored bytes.** It is never recomputed from a re-serialized Dictionary, because parse then stringify is not byte-stable (`1` comes back as `1.0`) **[ran]**.

### 9.3 Write
1. Encode, then write header + `\n` + payload to `save.tmp`. Check `FileAccess.get_open_error()` and the written length.
2. If `save.json` exists **and is trusted** (it is the file this session loaded, or one this session wrote), rename it to `save.prev` (overwrites). An untrusted `save.json` (it failed to load this session) is moved to quarantine instead, so it can never push a good `save.prev` out (`qa-engineer` SAVE-17).
3. Rename `save.tmp` to `save.json`.

Renames use `DirAccess.open("user://saves").rename(...)`, **not** `DirAccess.rename_absolute()`. The instance path is POSIX `rename(2)` on iOS, Android and macOS. `rename_absolute` always goes through `ACCESS_FILESYSTEM`, which on Android is the Java `File.renameTo` path **[src]**. Overwrite on rename **[ran on macOS]**. Godot never calls `fsync` **[src]**, so a power cut can still damage the newest file. The checksum catches that, and the loader falls back.

Fault points for tests (`SaveStore.fault_point`): `before_tmp_write`, `mid_tmp_write` (writes half the bytes, then stops), `before_rename` (before step 2), `after_rename` (between steps 2 and 3).

### 9.4 Load
Mechanics (all silent on bad input, so no engine error is logged):
- Read with `FileAccess.get_file_as_bytes()` (silent when the file is missing **[ran]**). Split at the first `0x0A` byte.
- Hash the raw payload bytes with `HashingContext` (SHA-256). This equals `payload_text.sha256_text()` at write time **[ran]**. Decode to text only after the hash matches, because invalid UTF-8 decodes silently into a different string **[ran]**.
- Parse with `JSON.new().parse()` and check the returned `Error`. **Never `JSON.parse_string()`**: it logs an engine error on bad JSON **[ran]**.

Try in order: `save.json`, `save.tmp`, `save.prev`. If the winner is `save.tmp`, rename it to `save.json` at once, so the loaded file is the trusted `save.json` before any new write can overwrite `save.tmp`. The first file that passes all of these checks wins: header parses, `format` matches, `version <= CURRENT`, byte length and sha256 match, payload parses, migration succeeds, and `from_dict` succeeds. If none passes, first move every candidate file to `user://saves/quarantine/<unix>_<name>` (keep the newest 5 sets), then start a new starter with `meta.recovered_from = "quarantine"`. A decoder or migration bug in an update then costs nothing permanent, because a later patch can recover the files (`qa-engineer` SAVE-06). A file that fails while others pass is also quarantined, never deleted. A file with `version > CURRENT` is never overwritten: it is moved to quarantine as well.

### 9.5 Migration
`SaveMigrations.migrate(payload: Dictionary, from_version: int) -> Dictionary` runs pure steps `_v1_to_v2`, `_v2_to_v3` and so on in order. The next save writes the current version. Every released version keeps a fixture forever in `tests/fixtures/saves/v<N>_*.json`, and a test loads each one. Those are full save files, with header and checksum. No fixture exists yet: the first one is frozen from the build the user plays at the Phase 3 exit (OD-23, QA).

**When the version changes.** Phase 3 added fields to `history` and `memorials` and a journal kind (`hooch`) without a bump: an added field that has a safe default is read as optional (§1), so the version stays 1. Renaming or removing a field, changing a field's meaning or unit, or adding a value that older code rejects needs a new version and a migration step. 6D adds the journal kind `adjust` the same way, with no bump, and `FeedAction` gains no field (an empty flour map is a value it already had room for). Older builds are not promised to read newer saves: a Phase 2 build rejects a Phase 3 save that holds a `hooch` entry (unknown journal kind) and quarantines it (§9.4), so nothing is lost. No build has been released, so this costs nothing today. After the first release, an added enum value bumps the version too.

Dev fixtures: `--fixture=<path>` (debug builds only) and `SaveStore.load_from_path(path)` accept either a full save file or a **bare payload** JSON with no header line, so QA and the tracks can hand-write fixtures. A bare payload skips the checksum and still runs migration and `from_dict`.

### 9.6 Example payload v1 (synthetic values, pretty-printed here; the real file is one compact line)

For readability, floats below are shown as decimals. The real file writes each one as its hex bit pattern (§1), so `"food": 0.18` is stored as `"food": "0ad7a3703d0ac73f"` and `"mass_g": 150.0` as `"mass_g": "0000000000c06240"` (both checked with Python's `struct.pack('<d', x).hex()`). In the journal's free-form `data`, whole numbers are ints (`"kept_g": 50`) and `"feed_u": 0.7` is stored as `"666666666666e63f"`, which is also what it reads back as. `Session.dump_state(path)` writes this readable decimal form for humans. Exact comparisons use the real payload. Every section is required in a save; a dev fixture needs only `starter` and `environment` (§9.5). The example is a Phase 2 shaped v1 payload: it omits the Phase 3 history and memorial fields, which load with their defaults (§1, §5, §6).

```json
{
  "environment": {"changed_unix": 1795600020, "container": "classic_jar", "cover": "loose_lid",
                  "humidity_pct": 50.0, "location": "counter", "temperature_c": 22.0},
  "events": {"day_counts": {"info": 1, "nudge": 0, "attention": 0}, "day_key": "2026-11-26",
             "last_fired_unix": {"peak_now": 1795640400}, "next_uid": 8,
             "once_flags": {"first_feed": true}, "pending": []},
  "history": {"consecutive_early_feeds": 0, "daily": [], "last_strong_peak_rise": 2.2,
              "recent_feed_unix": [1795536000, 1795579200, 1795622400],
              "seen_counts": {"smell.fresh_yeasty": 2}, "smelled_descriptors": {"fresh_yeasty": true}},
  "journal": [{"args": {"flour_g": 50, "ratio": "1:1:1"}, "at_unix": 1795622411,
               "data": {"feed_u": 0.7, "flour_g": {"white_bread": 50}, "had_hooch": false,
                        "hooch_choice": "pour_off", "kept_g": 50, "timing": "late", "water_g": 50},
               "kind": "feed", "starter_id": "a3f09c1e5b7d2468", "state_id": "collapsing",
               "text_key": "JOURNAL_LOG_FEED", "uid": 7}],
  "memorials": [],
  "meta": {"app_version": "0.2.0", "clock_reanchors": 0, "created_unix": 1795500000,
           "recovered_from": "", "save_count": 41, "saved_unix": 1795651233},
  "rng": {"sim_seed": "987654321", "sim_state": "5043351203278607731"},
  "starter": {"acid": 0.42, "born_unix": 1795500000, "culture_hydration": 100.0,
              "dryness": 0.05, "feed_jitter": 1.02, "feed_u": 0.7, "flour_mix": {"white_bread": 1.0},
              "food": 0.18, "food_at_feed": 0.67, "hooch": 0.0, "id": "a3f09c1e5b7d2468",
              "lab": 0.95, "mass_g": 150.0, "maturity": 0.61, "mold_risk": 0.0,
              "moldy": false, "name": "Dough Nut", "peak_rate": 0.31, "peak_rise": 2.2,
              "rise": 1.93, "since_feed_s": 28800.0, "sim_time_unix": 1795651200,
              "starved_h": 0.0, "temp_c": 21.8, "vigor": 0.88, "vigor_at_feed": 0.85,
              "yeast": 0.9}
}
```

Size, measured (T1, 9551f26, SAVE-13 probe through a real `Session`: 3 check-ins a day, 2 feeds, a smell and an inspection daily): `save.json` stays at about **104.6 KB** from day 60 to day 365 (104,646, 104,588 and 104,683 bytes at days 60, 120 and 365), against the 128 KB budget (`architecture.md` §11). The journal fills its 100 KB share; the rest of the payload is about 2.3 KB. A feed entry is about 364 B (421 B before `journal_facts()`).

## 10. View-only state (Phase 6B, never saved)

None of this is game state. It lives in `src/view/` (T2), is never in the save or settings, and starts fresh at every launch (`architecture.md` §15).

| Class | Fields | Rules |
|---|---|---|
| `JarHold` | `state` (`on_counter`, `lifting`, `held`, `setting_down`), `k` (0..1), `turn_deg` (unbounded, degrees), `turn_vel_deg_s`, `toward: Vector3` | Lift 35 mm up and 80 mm toward the camera at `k` = 1 (placeholders). Putting back eased the turn to the nearest whole turn in 6B; **Phase 8 drops that**, and the turn stays where it is (§11.7). Snaps down at `APPLICATION_PAUSED` |
| `JarLid` | `t` (0 on and screwed, 1 unscrewed, 2 at its spot), `state` (`on`, `opening`, `off`, `closing`), `holders: Dictionary[StringName, bool]` (`player`, `view`, `spoon`, `smell`, `feed_moment`), `last_cause` (`player`, `assist`, `auto`, `snap`) | One turn and 4.2 mm of thread between 0 and 1. On at launch; snaps on at `APPLICATION_PAUSED`, except during a hand feed (D-094, `architecture.md` §16.5). The sim's `cover` stays `loose_lid` throughout. **6D:** a carried lid dropped on the mouth while anything is loose waits 20 mm above it until the close stir ends (`architecture.md` §17.5). The `feed_moment` holder goes with the Mix sequence unless T2 finds another use |

## 11. Phase 8: Share and refresh (D-128)

Status: **accepted** (D-128, 2026-12-22), updated for wave 0 on `arch-p8-w0` with T1 (`t1-p8`), which builds these types in wave 0, and for wave 1 on `arch-p8-w1`: the director's rulings since, and what T1 built at 12526fc (architecture §18's wave 1 table). The closing docs pass (`arch-p8-docs`, 2026-12-23) reads the merged code at f05dfdf: `spill_dry` and the side amounts (§11.5), `ShareNudgePlan.day`, the skip reasons and `ForwardRun` (§11.3), Session's Phase 8 methods (§11.8), and the card's best rise (§11.2). The design is in `architecture.md` §18, and the reasons are in ADR-021 to ADR-027. Product rules come from mechanics §17.2 to §17.6 and progression §9, the card's slots from ux §26.4.1, and the science from spec §23 v1.4. **The save keeps version 1**: no new saved field, one new enum value and one new journal kind before release (§11.6).

### 11.1 `SettingsStore` (`user://settings.cfg`, section `prefs`)

Every new key follows the `hold_coach_seen` rules:
- optional on load, so a missing key gives the default
- a bad type gives the default
- never in the save
- "Erase all data" resets it

Start over keeps every setting (mechanics §17.3, progression §9.2).

| Field | Type, unit | Default | Range and rule |
|---|---|---|---|
| ~~`text_scale`~~ | float | | **Removed in wave 2 (done).** The text size follows iOS (architecture §18.4). An old key loads quietly and drops at the next `save_settings()` (the D-081 pattern, QA's SAVE-22, §9.1). ux §26.6 calls it `text_size`; the key in code was `text_scale` |
| `share_reminder` | bool | true | The player's intent. The nudge only schedules once `share_offer_seen` is true and iOS permission is granted. "Not now" on the offer card sets it false. After an iOS no it's kept, but Settings shows the toggle off and disabled (architecture §18.3) |
| `share_time_min` | int, minutes after local midnight | 1080 (6:00 PM) | 480 to 1290 (8:00 AM to 9:30 PM), in steps of 30. Out of range, or not on a step: the default |
| `share_offer_seen` | bool | false | True once the player answers ux's share offer card (either button), **or changes the reminder toggle in Settings** before the card has shown (ux §26.5: the card never shows after that; settled by the director). The card shows after the first completed share, or at the first idle main screen on Day 3 |
| `last_share_unix` | int, unix s (real time) | 0 | Set on `share_finished(true)`. A time later than now reads as 0 (the `routine_note_unix` rule) |
| `share_planned_unix` | int, unix s | 0 | The fire time of the pending nudge, or 0. Set when it's scheduled. At launch or resume, a time in the past counts as delivered, and it's set back to 0 |
| `share_unanswered` | int | 0 | 0 to 3. Delivered nudges with no completed share between them. A completed share sets it to 0 |
| `share_pause_until_unix` | int, unix s | 0 | Set to `share_planned_unix + 7 * 86400` when `share_unanswered` reaches 3, which then goes back to 0. No nudge is planned before it |

### 11.2 `ShareCardData` (RefCounted, `src/core/share_card_data.gd`, T1)

Built by `Session.share_card()`, a pure function of the state, the history, the journal and the clock that never touches the save. It returns **null** while `moldy`, on the empty jar, during the tour, before naming, **during a feed**, and before boot or while a catch-up job runs. "During a feed" is `Session.is_feeding()`, D-124's `_feed_cap`: true from the Feed tap until the props have left. It isn't `_open_draft != null`: only a feed's commit (or `shutdown()`) clears the draft, so a feed the player leaves would keep the card away (T1's correction). The fields are exactly what ux §26.4.1's slots show, no more, and they're the list T1 built at 12526fc. Nothing hidden (vigor, mold risk, the maturity number) is a field, so it can't reach the card by mistake (mechanics §17.2).

| Field | Type, unit | Range | Source and rule |
|---|---|---|---|
| `starter_id` | String | | `StarterState.id` |
| `name` | String | 1 to 24 chars | `StarterState.name` |
| `day_number` | int, days | 1 to 9999 | `StarterSnapshot.day_number`, the info line's "Day N" (D-090: local calendar days, Day 1 is the adoption day) |
| `born_unix` | int, unix s | | `StarterState.born_unix`, for "since {short date}". The UI formats it |
| `maturity_stage` | StringName | `young`, `steady`, `mature`, `seasoned`, or `&""` on the honest card | `SimConstants.maturity_stage(s.maturity)`, the id behind the word under the name. The UI never builds a key from it: `stage_key()` reads `STAGE_KEYS`, game-copy §3.9.2's table, which maps `young`, `steady` and `mature` to their own keys and **`seasoned` to `CARD_STAGE_MATURE`**. So the card shows "Mature" for a seasoned starter (director's ruling: the science doc calls "seasoned" folklore, and the share lint bans the word). `CARD_STAGE_SEASONED` is gone, so a key built from the id would miss. `stage_key()` returns `&""` on the honest card, whose UI shows `INFO_AGE` in its place |
| `state_id` | StringName | any canonical state except `moldy` | the derived state, the same winner as the HUD |
| `dormant_cause` | StringName | `&""`, `cold`, `dry`, `starved` | `StarterSnapshot.dormant_cause`. With `state_id`, the pill uses `StatusPill.set_status(state_id, dormant_cause)` and `Keys.status_word()`, as the HUD does (rule 7) |
| `honest` | bool | | `RuleFacts.shows_danger(d) or s.mold_risk >= SimConstants.MOLD_WATCH` (0.3). When true, the card shows the true word and icon, the HUD's own (`STATUS_UNHEALTHY_WORD`, "At risk", for `unhealthy`; director's ruling), and drops the stage word, the Best rise tile and the round-day ribbon (rule 5) |
| `best_rise` | float, multiple of the fed level | 0.0, or 1.0 to `RISE_MAX` | `maxf(PlayerHistory.best_rise, s.rise)`: the history's best, which resets with each starter (progression §9.2), but **never below the rise in the card's own picture** (D-134). `PlayerHistory` records a step's rise only when the step runs, so after a load or a new starter, before the first 60 s tick, it can trail the jar. 0.0 means no tile, and it's always 0.0 on the honest card |
| `last_ratio_text` | String | like `"1:2:2"`, or `""` | this starter's last feed, from **its own journal chapter**, never `PlayerHistory.last_feed`, which carries over to a new starter. `FeedAction.ratio_text_free()` of that feed, the same text the journal line shows ("1:2:2", "1:0.5:0.5"). `""` means no tile |
| `last_flours` | Array[StringName] | canonical flour ids, largest first, may be empty | from the same entry. The UI shows one flour's name, or "blend" for 2 or more |
| `location` | StringName | canonical location id | `StarterSnapshot.location`, the "Lives in" tile. Never a real place |
| `temperature_c` | float, °C | | `StarterSnapshot.temperature_c`, the info line's value, shown rounded |
| `round_day` | bool | | `ShareCardData.is_round_day(day_number, honest)`: `day_number` is in `ROUND_DAYS` (7, 30, 100 and 365), and not `honest`. The ribbon shows on that day only. The nudge's `round_day` variant reads the same `ROUND_DAYS` (§11.3) |
| `visuals` | VisualParams | | a copy of `VisualMapper.from_state()` for the same state the fields above come from. `ShareCapture` renders from it, so the picture and the words can't disagree (rule 2) |
| `made_unix` | int, unix s | | real time when the card was built |

| Constant or method | Rule |
|---|---|
| `ROUND_DAYS: Array[int]` | `[7, 30, 100, 365]` (mechanics §17.2). The one list the card and the nudge read |
| `STAGE_KEYS: Dictionary[StringName, StringName]` | game-copy §3.9.2's table, with `seasoned` mapped to `CARD_STAGE_MATURE` |
| `stage_key() -> StringName` | `STAGE_KEYS.get(maturity_stage, &"")` |
| `static is_round_day(day: int, is_honest: bool) -> bool` | `not is_honest and ROUND_DAYS.has(day)` |

### 11.3 Share nudge plan (`src/core/notifier.gd`, T1)

| Type | Fields | Rules |
|---|---|---|
| `ShareNudgePrefs` (RefCounted, `src/core/share_nudge_prefs.gd`) | `enabled: bool`, `offer_seen: bool`, `permission_granted: bool`, `time_min: int`, `last_share_unix: int`, `pause_until_unix: int` | `ShareNudgePrefs.from_settings(settings, granted, now_unix)` copies them from `SettingsStore` (`last_share_unix` through `last_share_at(now)`, so a future time reads 0) and the permission state, so `plan_share` reads no singletons |
| `ForwardRun` (RefCounted, **`src/sim/forward_run.gd`**, pure) | `times: PackedInt64Array` (wall-clock unix s), `labels: Array[StringName]` (derived state), `phases: Array[StringName]` (rise phase), `mold_risks: PackedFloat64Array`, `days: PackedInt32Array` (`StarterSnapshot.day_number_of()`), `steps: int` (sim steps taken, 0 for a fake) | `ForwardRun.run(state, env, at_unix, real_now_unix, utc_offset_s)` steps a copy of the state and samples the first step at or after each time. Only times after `real_now_unix` and at most `HORIZON_S` (48 h) after it are sampled. Only the time left carries over (sim time plus `R - real_now`), so a debug time scale never divides it. `add()` (an instance method) builds a fake for tests, and `find(at_unix)` gives a sample's index or -1. **Its own run** (D-132), apart from the warning's forecast |
| `ShareNudgePlan` (RefCounted, `src/core/share_nudge_plan.gd`) | `fire_unix: int` (0 = none), `variant: StringName` (`&"round_day"`, `&"at_peak"` or `&"plain"`), `day: int` (Day N at `fire_unix` by the run, 0 when nothing is planned), `skip_reason: StringName` (`&""` when planned) | `Notifier.plan_share(...)`, a pure function (architecture §18.3). `ShareNudgePlan.none(reason)` is the empty plan. The kind is `share_nudge`, and the native pool is `4300` to `4302`.<br>**`variant`**, from the run at the fire time, in this order (director's ruling, mechanics §17.3): `round_day` when `day` is in `ShareCardData.ROUND_DAYS`; else `at_peak` when the run says `at_peak` or `near_peak`; else `plain`. The body key is `NOTIF_SHARE_BODY_<VARIANT>` (game-copy §15.1).<br>**`day`** fills `{day}` in `NOTIF_SHARE_TITLE` and the round-day body, with `{name}` (`Notifier.update_share(plan, name)`).<br>**`skip_reason`** is for tests, the F3 overlay and the `[timing]` line, never shown to the player. Its ids are below |

| `skip_reason` | Set by | When |
|---|---|---|
| `&"empty"` | `share_gate()` | no state, environment or prefs, or the empty jar |
| `&"unnamed"` | `share_gate()` | before naming (the first run) |
| `&"off"` | `share_gate()` | `share_reminder` off |
| `&"offer_not_seen"` | `share_gate()` | `share_offer_seen` false |
| `&"no_permission"` | `share_gate()` | iOS permission not granted |
| `&"fridge"` | `share_gate()` | the jar is in the fridge |
| `&"shared_recently"` | a candidate | a completed share less than `SHARE_RECENT_S` (20 h) before the fire time |
| `&"paused"` | a candidate | the fire time is before `pause_until_unix` |
| `&"warning_day"` | a candidate | the warning alert fires the same local day |
| `&"no_forecast"` | a candidate | the run has no sample at that time (never in the game) |
| `&"honest"` | a candidate | the card would be honest at the fire time, the same test as `ShareCardData.honest`: `unhealthy` or `moldy`, or `mold_risk >= SimConstants.MOLD_WATCH` (0.3). So a round day never meets warning signs |
| `&"no_candidate"` | `plan_share()` | no candidate time at all |

When every candidate is skipped, the plan carries the last one's reason.

| `Notifier` member | Rule |
|---|---|
| `share_gate(state, env, prefs) -> StringName` | static. The rules that rule out every day, cheapest first; `&""` when none applies, so Session runs the forward run only then |
| `share_candidates(now_unix, utc_offset_s, time_min) -> PackedInt64Array` | static. The player's time, clamped to `SHARE_TIME_MIN` to `SHARE_TIME_MAX`, on the next local days within the horizon. Always two: today and tomorrow, or tomorrow and the day after once today's has passed |
| `plan_share(state, env, forward, prefs, now_unix, utc_offset_s, warning_fire_unix, candidates = [])` | static, pure. `candidates` replaces `share_candidates()` only for the debug fire time (`--share-nudge-in`, P8-Q1) |
| `update_share(plan, starter_name) -> int` | schedules the plan's notification, or cancels when `fire_unix` is 0. Returns the fire time |
| `SHARE_RECENT_S`, `SHARE_PAUSE_S` | 20 h; 7 days |
| `TEST_ID` | `warning_signs_test`, the dev overlay's test (pool 4200). Its tap reads as `warning_signs` |

### 11.4 `NativeBridge` (`src/core/native_bridge.gd`, T1) and `TextSizeMap`

| Member | Type | Rule |
|---|---|---|
| `supported` | bool | false on desktop and in tests (the stand-in) |
| `share_image(path: String) -> Error` | | No caption (D-128: the image goes alone). OK, `ERR_BUSY` while a sheet is open, `ERR_UNAVAILABLE` on the stand-in. `path` must be under `OS.get_cache_dir()` |
| signal `share_finished(completed: bool)` | | Only the boolean. Never an app name or activity type |
| `text_size_category() -> String` | | The raw `UIContentSizeCategory` value, or `""` |
| `TextSizeMap.step_for(category: String) -> float` | static, pure, **`src/core/text_size_map.gd` (T1)** | Returns 1.0, 1.25 or 1.5 (architecture §18.4's table). Unknown categories give 1.0. Moved from `src/ui/theme/`, because Session emits the step and core can't call ui |

The Phase 8 Bus signals (T1 writes them in wave 0, architecture §18.11):

| Signal | Direction | Rule |
|---|---|---|
| `jar_picture_requested(request_id: int, size: Vector2i, visuals: VisualParams)` | ui to view | T3b sends `ShareCardData.visuals` and a new id for each preview |
| `jar_picture_ready(request_id: int, image: Image)` | view to ui | T3b drops an image whose id isn't its latest request |
| `share_finished(completed: bool)` | core to ui | After Session has stored `last_share_unix` and reset the backoff |
| `notification_opened(kind: StringName)` | core to ui | `warning_signs` or `share_nudge` (the dev overlay's test reads as `warning_signs`). Sent only once Session is booted, in the foreground and with no catch-up job, so a cold-start tap waits in Session (`pending_notification_open()`). A notification delivered while the game is in front also counts as opened (architecture §18.3) |
| `text_scale_changed(step: float)` | core to ui | 1.0, 1.25 or 1.5, only when the step changes |

### 11.5 Sim (T1, with spec §23 v1.4)

| Item | Type, unit | Value or range | Rule |
|---|---|---|---|
| `SimConstants.BRIM_ML` | float, ml | 723.0 | Art's 723.4 ml measure of `classic_jar` to the glass edge, rounded (spec §23.1). Both constants change only if art changes the jar |
| `SimConstants.PASTE_G_PER_ML` | float, g/ml | 1.074 | The game's existing 0.2 mm per g. The scientist rates it medium confidence for the bounds, low for the exact value |
| `SimConstants.BRIM_G` | float, g | 776.5, written as a literal | Replaces `JAR_CAPACITY_G` (200 g) as the pour limit from wave 1. The only authority for the pour stop and the overflow |
| `Sim.jar_g(s) -> float` | g | 0 to `BRIM_G` | `min(s.mass_g, BRIM_G / s.peak_rise)`. What is in the jar now. Every display and limit reads this, never `mass_g` (from wave 1) |
| `Sim.overflow_g(s) -> float` | g | 0 or more | `s.mass_g - jar_g(s)`. What has run down the outside since the last action |
| `StarterState.mass_g` | float, g | unchanged | Meaning unchanged: grams after the last action. It is never lowered between actions, so the save, catch-up and the traces are untouched |
| `FeedLimits.hooch_g(s)` | float, g | | `HOOCH_MASS_FRAC * s.hooch * Sim.jar_g(s)` from wave 1 (spec V38 reads it on `jar_g`) |
| `FeedLimits.jar_g(s, hooch_choice)` | float, g | | The jar a feed starts from. From wave 1 it starts at `Sim.jar_g(s)`, less `hooch_g(s)` after a pour-off. A different function from `Sim.jar_g()` |
| `ContainerProfile.fill_table` (`classic_jar`) | **PackedFloat64Array**, m above the inner floor (y 0.008) | 146 heights, one per 5 ml from 0 to 725 ml, 0.0 to 0.162 | Copied in wave 0 from art's merged `assets/3d/classic_jar_fill_table.json` (art §25.5). 64-bit, so the copy equals the JSON exactly (T1's call). The JSON carries `brim_ml` 723.4 (measured, for reference only), `brim_snap_ml` 723.0 and the lookup rule. It's written by `measure_jar_volume.py --table` and stays art's. A T1 test fails if the copy and the JSON differ. Art's spot checks: 300 ml is 0.0649 m, 600 ml is 0.1295 m (the shoulder starts), 700 ml is 0.1556 m. The first 10 ml aren't linear (the floor fillet) |
| `JarFill.height_m(volume_ml) -> float` | m | 0 to 0.162 | Pure, linear between table points. 0 at or under 0 ml, and exactly 0.162 for any volume of 723.0 ml or more, so a jar filled to 776.5 g never shows a gap under the lip |
| `VisualMapper.LEVEL_M_MAX` | float, m | 0.042 becomes 0.162 | The brim, from wave 1 |
| `VisualParams.level_m` | float, m | 0 to 0.162 | From wave 1, `JarFill.height_m(jar_g / PASTE_G_PER_ML)`. Wave 0 keeps `mass_g * LEVEL_M_PER_G`, so nothing on screen moves |
| `VisualParams.surface_m` (new) | float, m | 0 to 0.162 | `JarFill.height_m(jar_g * rise / PASTE_G_PER_ML)`, the risen surface without the dome. `JarGeometry` and the starter shader read it instead of `level_m * rise` |
| `VisualParams.hooch_m` (new) | float, m | 0 to 0.025 | **Settled:** art confirmed the formula with two fixes, and T1 built it (`VisualMapper.hooch_m_of()`) and tested it (`test_hooch_m_follows_arts_two_fixes`). The hooch layer's thickness, measured down from the risen top, from its grams through the table (D-128, art §25.5). One constant, 1.074 g/ml (`PASTE_G_PER_ML`), for the paste and the hooch:<br>`v = jar_g × rise / 1.074`<br>`m = height_m(v) − height_m(max(v − hooch_g / 1.074, 0.0))` (fix 1: the inner clamp, so a tiny jar never gives a negative term)<br>the floor is `0.0008 × smoothstep(0.05, 0.10, hooch_depth)`, today's `hooch_th()` ramp (fix 2, so the band never pops on)<br>`hooch_m = min(max(m, floor), 0.025)`, capped at 0.025 m, with `hooch_g = FeedLimits.hooch_g(s)` and `height_m` = `JarFill.height_m`. 0 while `hooch_depth` is 0. Mid-feed, `during_feed()` sets it only while the hooch is still on top. `hooch_depth` stays for the look. Replaces §7's `hooch_depth × level_m ÷ 3` and its 14 mm cap |
| `VisualParams.spill_g` (new) | float, g | 0 or more | `Sim.overflow_g(state)`. 0 hides the smear (built by T2 in wave 2). It clears at the next commit, because the action resets `peak_rise` |
| `VisualParams.spill_dry` (new, wave 2) | float | 0 wet to 1 dry | `VisualMapper.spill_dry_of(s)`: `smoothstep(SPILL_DRY_FROM_S, SPILL_DRY_TO_S, s.since_feed_s)`, 7 h to 12 h (D-131: the scientist's window, so a spill at a late peak still comes out wet). Read only while `spill_g > 0`. Derived, no save field (a stored spill start is on the Later list). The view eases or snaps it together with `spill_g`, never alone (`VisualEaser.SPILL_FIELDS`, architecture §18.5) |
| `VisualParams.side_density` (new, wave 2) | float | 0..1 | The side bubble layer's amount on side mask v2 (art §25.8.6). From the side rise `r = clamp(rise + clamp(0.5 × (peak_rise − rise), 0, 0.2), 1, 3)`: `clamp(0.15 + 0.85 × (r − 1) / 1.5, 0, 1)`. 0 while moldy (a moldy jar shows mold, not a new bubble layer; D-132), and switched off as the crumb heap shows (times `1 − smoothstep(0.35, 0.5, crumb)`, the same gate as the pops) |
| `VisualParams.side_size` (new, wave 2) | float | 0..1 | The side bubbles' size: `VisualMapper.SIDE_SIZE_BY_RISE` at `r` (21 rows, 1.0 to 3.0 by 0.1, a copy of art's `art/textures/side_mask_v2_coverage.json`, which a sim test checks), times the flours' size factor (`SimCatalog.SIZE_K` weighted by `flour_mix`), times `1 − 0.5 × liquid`. The cap and the pops keep `bubble_density` and `bubble_size` |
| `DiscardStarterAction.cause` | StringName | `&"mold"` (default) or `&"retired"` | `retired` in any state except `moldy` and the empty jar. Session also refuses it before naming and during a feed (`Session.is_feeding()`, §11.2). Accepted (D-128, P8-OD-1) |
| `JournalEntry.kind` | StringName | adds `&"spill"` | One line for everything that spilled since the last action, when `Sim.overflow_g()` of the state before the action is 5 g or more (`SimConstants.SPILL_LINE_G`). Written just before the next feed's, adjust's or discard's own entry (and its hooch line). `JOURNAL_LOG_SPILL` with `{grams}` rounded to 10 g, or `JOURNAL_LOG_SPILL_LITTLE` under 10 g; `data.spilled_g` holds the exact total. It reads the state, never the `rose_over_top` event, so a spill the daily info cap dropped still gets its line |
| `Memorial.cause` | StringName | adds `&"retired"` | It already exists, optional on load with default `mold`. A retired memorial has no `MEMORIAL_CAUSE_UNFED` line and has its own cause key |

Every Phase 8 field is in `VisualParams.UNIFORMS`, and `PENDING_FIELDS` and `PENDING_UNIFORMS` are empty: `surface_m` and `hooch_m` moved in wave 2 (T1's 3b2f7e6), and `spill_g`, `spill_dry`, `side_density` and `side_size` in wave 3 (T1's 822543a), once T2's `starter_common.gdshaderinc` declared them. `copy()` and `to_dict()` carry them, and the time-lapse blends every float field. The smear's own material takes `tint`, `spill_g` and `spill_dry` through `StarterUniforms.apply_smear()`.

### 11.6 Save schema: no version bump

| Change | Why no bump |
|---|---|
| `overflow_g` and `jar_g` are derived, not stored | No new field. The scientist checked the derived form against a per-step clamp: equal to 1e-9 on every step. Old saves need no migration: `mass_g` was at most 200 and `peak_rise` at most 3, which gives 600 < 776.5, so `jar_g` equals `mass_g` (spec §23.2) |
| `BRIM_G` replaces `JAR_CAPACITY_G` | A constant, not saved. No save before release holds more than 200 g in the jar |
| `Memorial.cause` gains `retired` | One added enum value before release (§9.5) |
| `JournalEntry.kind` gains `spill` | One added journal kind, as 6D's `adjust` (§9.5). Nothing has shipped, so no bump |
| `spill_dry`, `side_density`, `side_size` | Derived by `VisualMapper` from stored fields. No new field |
| Share and text size keys | In `settings.cfg`, not the save |
| The jar's turn | View-only (§10). Never saved |

### 11.7 View-only state (T2, never saved, adds to §10)

| Class | Change |
|---|---|
| `JarHold` | `turn_deg` is kept on the counter, unbounded, and survives a lift, a put-back and a move. The set-down no longer eases it to a whole turn. Launch starts at 0, and a start over sets it back to 0 |
| `JarAnchor` and `JarTurn` (new nodes) | The anchor holds position and lift. The turn node holds the yaw. The glass, the starter and the band turn. The lid turns only while it's on. Anything that must face the camera, like the inspect spoon, hangs on the anchor |
| `World` mold peek (D-133) | `_peek_t` (0 on, 2 at the lid's spot) and its goal. The mold close-up lifts the locked lid along its trip only when `OrbitCamera.mold_blocked()` (the top above about 142 mm of fill). `JarLid` stays on and locked, with no lid event and no `Bus.lid_changed`, so nothing reaches core or the save (architecture §18.7) |
| `World` spot turn | The bubbles close-up turns `JarHold` to `BUBBLE_SPOT_DEG` (175°) over `BUBBLE_TURN_S` (0.9 s), only with side mask v2 and `big_bubble` > 0 |
| `JarView.close_depth` | The starter's `p8_depth`, `smoothstep(1.1, 1.5, zoom)` from the camera's zoom: 0 at the 1x home view, 1 from 1.5x. A shader uniform only, never a `VisualParams` field, because the zoom isn't the starter's state (rule 2: it shows the same signs bigger) |
| `VisualEaser.SPILL_FIELDS` | `[&"spill_g", &"spill_dry"]`: snapped or eased together. A spill that happens now eases in; boot, resume, a place change and the time-lapse's end snap it |
| `ShareCapture` (new, `src/view/share_capture.gd`) | A `SubViewport` with **its own `World3D`**: a jar drawn from the request's `visuals` (the live state only, never a staged look), lid on, at the current turn, on art's slab and plain backdrop, with art's fixed card rig and no place light (art §25.4; settled by the director, P8-OD-8). Rendered once and freed. It never exists while `moldy`, because no request is sent |

### 11.8 Session's Phase 8 methods (`src/core/game_session.gd`, T1)

The UI reads these and never repeats their rules. Nothing here touches the save except through `apply()` and `save_settings()`.

| Method | Returns | Rule |
|---|---|---|
| `share_card()` | `ShareCardData` or null | §11.2. Null before boot, during a catch-up, in the tour, before naming, on the empty jar, while moldy and during a feed |
| `share_file(path: String)` | bool, true when the sheet opened | Hands the card's file to `NativeBridge.share_image()`. When the sheet closes with `completed` true, stores `last_share_unix` and resets the backoff, then emits `Bus.share_finished` |
| `is_feeding()` | bool | D-124's `_feed_cap`: true from the Feed tap until the props have left |
| `set_share_reminder(on: bool)` | void | Sets `share_reminder`, marks `share_offer_seen`, saves |
| `request_share_permission()` | bool, granted now | The Settings toggle's and the offer card's ask when iOS hasn't been asked: `set_share_reminder(true)`, `notifications_asked`, the iOS ask and the no-answer clock. **Never turns the warning alert on** (`settings.notifications`), now or on a late answer (D-134). A later answer arrives with `notification_permission_changed` |
| `notification_permission()` | StringName | `NOTIFY_UNAVAILABLE`, `NOTIFY_NOT_ASKED`, `NOTIFY_ASKING`, `NOTIFY_GRANTED` or `NOTIFY_DENIED` (after the first ask, a missing permission reads as denied) |
| `share_nudge_plan()` | `ShareNudgePlan` | The latest plan made at background, for tests and the F3 overlay |
| `share_nudge_debug_in_s()` | int, s | The `--share-nudge-in` debug fire time, 0 in release builds and when unset (P8-Q1) |
| `start_over_row()` | StringName | `START_OVER_HIDDEN` (`&"hidden"`): before boot, during a catch-up, in the tour, before naming, on the empty jar and during a feed. `START_OVER_MOLD_FLOW` (`&"mold_flow"`): while moldy, the row opens today's mold flow (rule 5). Else `START_OVER_ROW` (`&"start_over"`): the confirm, then `apply(DiscardStarterAction.to_empty_jar(&"retired"))` |
| `can_start_over()` | bool | `start_over_row() == START_OVER_ROW` |
| `pending_notification_open()` | StringName | The waiting tap's kind, `&""` none. For tests |
