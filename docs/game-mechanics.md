# Game mechanics

Owner: `game-designer`. Status: Phase 1 wave A draft, 2026-11-26. **Phase 6 pass (2026-12-06):** the info line's age (§1, D-086, D-090), feed amounts in place of the schedule question (§2.2, D-087, D-090), hold the jar (§13, D-088, D-089), the screw lid (§14) and feed by hand (§15, D-088). The scientist's answers for Phase 6 are in §12; flows are agreed with ux, the hand-feed step machine with tech-architect. **6D pass (2026-12-18, D-115):** free feeding (§16) replaces the amount tiles (§2.2) and the guided hand feed (§15). §2.1, §2.3, §2.6, §10 and §11 are updated to match. **D-116 pass (2026-12-18):** all four flours stand on the counter from the first feed (§2.1, §16.2, §16.3), the dry crumb gets its own look in 6D, and `adjust` and the `dry` cause are canonical (§16.5, §16.7, §16.12). **Phase 8 (2026-12-22, accepted in D-128):** §17, covering the share card and a daily share nudge, filling to the brim with a real spill, start over, and turning the jar freely. Rules that §17 replaces are marked "Phase 8 (D-128)". **Phase 8 wave 1 docs pass (2026-12-22):** the director's rulings since the design round (architecture §18's table): the card's own render and its words (§17.2), the reminder's offer flag, honest-day skip and body order (§17.3), the spill line on the result card and spec V38's measured numbers (§17.4, BT-35), and the two-peaks correction in the return flow (§8). **Phase 8 docs pass (2026-12-23):** later restarts and start over bring a friend's starter, freshly fed, not "a spoonful" (§8.2); the mold close-up's view-only lid lift near the top (§14, D-133, BT-42); BT-36 at 2058 checks with V39; and the reminder and start over as built (§17.3, §17.5).

Design intent: [`game-design.md`](game-design.md). Progression: [`progression.md`](progression.md).

**Number sources:**

| Mark | Meaning |
|---|---|
| **v0** | From `sourdough-scientist`'s draft v0 (message, 2026-11-26). |
| **v1** | From the scientist's calibrated v1 answers (message, 2026-11-26). These replace v0 where both exist. A v1 number here is only a reading aid for checking a design floor. [`starter-simulation-spec.md`](starter-simulation-spec.md) and `tools/sim-reference/sim.py` are the source and win on any difference. Peak times are cited, not copied (§2.2). |
| **TBD (sim spec)** | Not yet given. Never invented here. |
| **design** | A game number I own: caps, timings, UI rules. |

**Defaults** for every rule and target unless stated:
- `white_bread`, 100% hydration
- `loose_lid`, `classic_jar`
- `counter` at 22 °C (v0)

## 1. Status

| Rule | Value |
|---|---|
| Status shown | The sim's state label, with icon plus word (CLAUDE.md rule 7). |
| Precedence (v0) | `moldy` > `unhealthy` > `dormant` > `hungry` > `recovering` > `freshly_fed` / `developing` / `active` / `near_peak` / `at_peak` / `collapsing` |
| Tap on status | One plain line on what it means, plus the forecast when one exists (§6). |
| Numbers on the main screen | Only the three real readings of the info line (D-086): the place's temperature, the age and the starter's weight (`mass_g`, D-091). While the starter is still warming up or cooling down to its place, the temperature adds that word with an icon (D-091), never the starter's own `temp_c`. The sim's hidden values stay hidden. Layout is ux's (D-092: a one-line subtitle under the name). |
| Age (D-086, D-090) | "Day N": the days in the player's care, counted in local calendar days. `N = floor((now + off) / 86400) − floor((born_unix + off) / 86400) + 1`, where `off` is the session's local UTC offset, and N is at least 1. Day 1 is the day the player got it. A 21:00 adoption reads Day 2 the next morning, in step with the journal's dates. A time zone change can shift it by one day (accepted). |
| Age: no backstory | No offset for M.'s starter. M.'s spare (`first_restart`) and a friend's starter (`restart`) also start at Day 1, because `rebase_to` sets `born_unix` at adoption. Reasons: a culture's true age is unknowable here, so any number would be invented; it matches the per-starter journal chapter and its Day one page; "Day N" needs no plural form. No new save field. |
| Age: where | Not on the empty jar, and not before naming (B4), when the HUD has no name row (ux). Shown while `moldy`, until the discard. The memorial's "days together" stays a count of elapsed 24 h blocks. |
| Fed in the `fridge` | Shows `dormant` right after the feed. Intended: it's cold, so it barely rises. The status tap line says it was fed and is napping in the cold (narrative). The same goes for a jar that was fed and then moved to the fridge, once the jar cools below the dormant temperature (v1 thermal lag, §3.1). |
| `moldy` | Only `inspect`, `journal` and Discard are enabled. `feed`, `smell` and `environment` are disabled, because the state is latched and nothing can change it. The `mold_found` sheet can be closed with "Not now" so the player can look and read, but Discard stays on screen. |

## 2. Feed

### 2.1 Inputs

| Input | P0 (VS) | P1 | P2 | Rule |
|---|---|---|---|---|
| `ratio` | Presets 1:1:1, 1:2:2, 1:5:5, chosen as amounts in grams (§2.2, D-087). **6D: free**, poured by hand (§16) | Same | Measured by hand on a scale, within bounds (§15, Phase 6C) | The main decision. Sets the timing of the next peak. |
| `flour` | `white_bread`, `whole_wheat` | + `rye`, `spelt` | 2-flour mixes | One flour per feed until 6D. **6D:** all four bags stand on the counter from the first feed, and any of them can go into one feed (§16.2, D-116). Each flour's lesson is in progression §3. |
| `hydration` | Fixed at 100%. **6D: free**, the water poured (§16) | Presets (v1):<br>stiff 60%: about 10% slower, taller (about 2.35×), almost no hooch, a bit more sour<br>standard 100%<br>loose 125%: about 3% faster, about 2.1×, more hooch, slightly milder | Free | Water g = flour g × hydration / 100. |
| `discard` | **Derived**, not chosen. **6D: poured out by hand** down to the scrape (§16.5) | Same | Free keep amount, no-discard | See §2.3. Always shown in grams so players learn real practice. |

### 2.2 Feed amounts (D-087, D-090)

> **Retired in 6D (D-115).** Feed opens the counter with nothing to pick (§16). What survives from this section: the first feed's numbers (the old `light`, §16.3), the 3.2 ratio boundary (the routine note below, and traits in progression §5), BT-17's timing windows as a sim check, and the routine note, moved to the counter (§16.6). The tiles, the "Last time" option and the sheet go.

Feeding always happens now. The Phase 5 question "When will you check next?" and its three tiles are gone: players read "Tomorrow morning" as "feed it tomorrow". The sheet asks how much to feed instead, in grams. The choice is the same ratio, worded as what a baker actually measures.

**The tiles.** Three, left to right. Their ids are UI-only and never saved (the save keeps the grams). Display words are narrative's. Each tile is `FeedAction.from_preset(f, flour, hydration)`, so the sim and its calibration don't change.

| id | Ratio (f) | Keep / flour / water at 60% | at 100% | at 125% |
|---|---|---|---|---|
| `light` | 1:1:1 (1) | 58 / 58 / 35 | 50 / 50 / 50 | 46 / 46 / 58 |
| `medium` | 1:2:2 (2) | 36 / 72 / 43 | 30 / 60 / 60 | 27 / 54 / 68 |
| `hearty` | 1:5:5 (5) | 17 / 85 / 50 | 14 / 70 / 70 | 12 / 60 / 75 |

Grams shown are whole grams (`roundi` of the action's grams). The action keeps from_preset's values, so at 60% the light tile feeds 34.8 g of water. The total stays about 150 g (147 to 154 g), so the largest weight the quick path can reach is 154 g.

**Rules:**

| Rule | Value |
|---|---|
| Shown before Mix | For the selected tile: grams kept, flour grams and water grams. Tiles show their title over the ratio. The selected tile's grams are one pinned footer line above the forecast, which changes on every tap (ux measured: grams don't fit a tile on the SE). Comparing tiles costs a tap each, which is cheap and reversible. |
| Default | Last time's tile, flour, water and hooch. The first feed ever (B7, tour and skip path): `light`, `white_bread`, 100%. B7 is then `on_time`, because the starter is at its peak. |
| "Same as last time" | Shows while tile, flour, water and hooch (hooch only while its row shows) all equal last time's. |
| Last feed matches no tile | Pick by f = flour ÷ kept: under 1.4 `light`, under 3.2 `medium`, otherwise `hearty` (the midpoints on a log scale). "Same as last time" is hidden. The quick path can't make such a feed. From 6C, a by-hand feed can, and it gets its own "Last time" option instead (§15.6). |
| Less starter than the tile keeps | Keep all of it (discard 0) and add the tile's flour and water. Never refused. `FeedAction`'s 150 ± 5 g check loses its lower bound and keeps the 155 g upper cap, because jar capacity (§2.3) is its only reason. The director's condition (D-090): the golden traces and test vectors don't change. The quick path can't reach this; every feed and preset totals 147 to 154 g. From 6C, the hand-feed bounds (§15.4) replace the check altogether, and every tile fits inside them. |
| Result line | `FORECAST_LINE` for the selected tile, recomputed on each tap (one forecast per tap). |
| No forecast on the tiles | A tile that says "tomorrow morning" is the exact misreading D-087 removes. Players compare by tapping. |
| Fridge | No forecast line. `FEED_FIT_FRIDGE` fills the note slot (narrative's words). Never blocking. |
| Dropped | `FEED_FIT_TOO_WARM` and `FEED_FIT_TOO_COOL`, with no replacement. There is no target window to miss, and the forecast line says when the peak comes at any place. |

**Routine hint** (D-090): one non-blocking line in the note slot under a new key (narrative). **6D:** it shows in the counter's hint slot when the counter opens, and counts when it shows. "The selected tile isn't `hearty`" becomes "the last feed's flour ÷ kept is under 3.2", and "its forecast peak" becomes the last feed's. The copy loses the word "hearty" and points at more flour for the starter kept. Up to 6C, it shows when all of these hold:
- the player's last 3 feeds were each at least 20 h apart;
- the selected tile isn't `hearty`;
- its forecast peak is under 10 h;
- it hasn't counted in the last 7 days.

It counts (starts its 7-day clock) only when a feed applies, when the tile selected on the sheet isn't `hearty` and the conditions held for that feed. A feed applies at Mix; from 6C, at "Do it for me" or when the lid closes on a hand feed. A hand feed cut short (§15.5) doesn't count. Switching to `hearty` after seeing it doesn't count, and the next sheet opens on `hearty`, so it can't nag. The copy is about feeding rhythm and points at the hearty amount, never at a time of day and never at absences. Why keep it: a mismatched routine (once a day at 1:1:1) is hungry half of each day and matures about 3× slower (progression §2), so the game says why instead of going silent.

**Sim peak times:** [`starter-simulation-spec.md`](starter-simulation-spec.md) §15 and V2, V18, V19 are the source.
- **Design requirement** (BT-17): at `counter`, at maturity 0.2 and 0.6 and every hydration, the `at_peak` start of `light`, `medium` and `hearty` falls inside 4 to 7 h, 7 to 10 h and 10 to 16 h. Every other place except the fridge keeps the strict order `light` < `medium` < `hearty`. A reference-model run (2026-12-06, MATURE, white 100%, jitter 0.95 to 1.05) gives 6.0 to 6.2, 8.0 to 8.4 and 10.75 to 11.4 h at the counter, and 4.8 to 5.0, 6.4 to 6.7 and 8.6 to 9.1 h at `warm_spot`. Every hydration and both maturities landed inside the windows.
- 1:1:1 can't honestly be faster at 22 °C.
- A hearty feed at 21:00 peaks the next morning.

### 2.3 Derived discard

Total after feeding is fixed for the amount tiles (§2.2): `target_total_g` = 150 g (design knob). A feed by hand (§15) measures its own grams inside the scientist's bounds, up to the jar's cap. **6D:** nothing is derived. The player pours out and adds freely, and only the 200 g capacity and the 5 g scrape stop a pour (§16.5). The table below stays as the reference recipes for BT-17 and the golden traces.

For ratio 1 : f : w:
- `keep_g = round(target_total_g / (1 + f + w))`
- `flour_g = keep_g × f`
- `water_g = flour_g × hydration / 100`

| Ratio | Keep | Flour | Water | Total |
|---|---|---|---|---|
| 1:1:1 | 50 g | 50 g | 50 g | 150 g |
| 1:2:2 | 30 g | 60 g | 60 g | 150 g |
| 1:5:5 | 14 g | 70 g | 70 g | 154 g |

For 1:5:5, flour and water are rounded to the nearest 5 g for readable numbers.

**What this guarantees:**
- The jar never overflows, so there's no capacity warning.
- `classic_jar` only has to show a 3× rise of 150 g with headroom. Art-director sized it at D84 × H170 mm:
  - 150 g fills to about 30 mm.
  - A 3× rise reaches about 90 mm.
  - The streaks and headroom reach 125 mm, all below the shoulder.

### 2.4 Feed timing (no grade shown)

The state at feed time sets a timing class. Events, the journal and traits use it. The player never sees a score. Rise-phase rows read the sim's `rise_phase`, not the state label, because `recovering` hides the phase (spec, scientist).

| State at feed | Class | Sim effect | Player feedback |
|---|---|---|---|
| `freshly_fed`, `developing`, `active` | early | A later peak, from dilution. It's slower, not weaker, and there's no vigor penalty (v1). Example: three feeds 3 h apart push the next peak from 6.3 h to 10.5 h. | A non-blocking line in the sheet: "It's still rising. Feeding now is fine, but it'll take longer to peak." |
| `near_peak`, `at_peak`, `collapsing` | on_time | Full strength | Journal: "Fed at its peak." |
| `hungry` | late | Normal. After 24 h away, the first peak is 98% of normal (v1). | The hooch step if hooch is present. |
| `dormant`, `recovering` | very_late | 1 recovering feed, normal by feed 2 to 3 (v1, 3 days unfed) | Later `back_to_strength`. |
| `unhealthy` | rescue | Resets most of `mold_risk` (v0) | Journal: "Fed through the warning signs." |
| `moldy` | none | Feeding is disabled | The discard flow (game-design §5). |

### 2.5 The hooch step

This is shown only when `hooch` ≥ 0.1, the spec's visible threshold (spec §15: about 17 h after a feed at the counter). It is the first step of the feed sheet and has two choices:
- **Pour off** is the default. It sets `hooch` to 0 (v1).
- **Stir in** sets `hooch` to 0 and raises culture hydration by 5 × hooch points, so the starter is a little runnier (v1). **No acid effect:** hooch is mostly water and alcohol (scientist, citing King Arthur). Copy must not say "more sour".

Either choice is fine. Both are real practice.

### 2.7 Flour character (v1)

Each flour differs in at least one thing the player can see or smell.

| Flour | Speed vs. white | Look | Smell and taste |
|---|---|---|---|
| `white_bread` | Baseline | Tallest smooth dome | Mildest |
| `whole_wheat` | About 10% faster | Tan with flecks, lower dome | Sourer |
| `rye` | About 15% faster | Rises least (about 1.65×), cracked or pitted top | Sourest (`strongly_acidic` within a day) |
| `spelt` | About 8% faster | Looser paste, lower dome | |

### 2.6 Flow and feedback

The sheet opens with last time's amount, flour, water and hooch choice preselected, and a "Same as last time" line above Mix (ux-designer, `ux-design.md` §8).

| Step | Common path (2 taps) | Custom path |
|---|---|---|
| 1 | Tap `feed` | Tap `feed` |
| 2 | Tap Mix | Change the amount tile |
| 3 | | Flour chip |
| 4 | | (P1) Hydration preset |
| 5 | | Tap Mix |

From 6C, Mix is the "Do it for me" button, beside "By hand" (§15). The 2-tap path is unchanged. **6D:** there is no sheet. Feed opens the counter, and "Do it for me" repeats the last feed (§16.3), so the common path is still 2 taps.

Mix is a plain tap, and no hold is required anywhere. During the stir beat, the player can optionally circle-drag on the jar to stir faster.

**After Mix:**
1. The tactile sequence plays: scrape the discard, scoop, pour, stir. It lasts about 6 s, and the player can skip it after their first feed.
2. The band snaps on at the new level.
3. A card shows the forecast in words (§6).
4. A journal line is written.

**What the player learns:** timing, that a bigger feed for the same starter peaks later, flour character, and real gram practice.

## 3. Environment

### 3.1 Locations

| `location` | Temperature (v0) | Tier | What it teaches | Introduced |
|---|---|---|---|---|
| `counter` | 22 °C | P0 | The baseline rhythm | B1 |
| `warm_spot` | 26 °C | P0 | Warmer means faster: earlier peak and earlier hunger. | Free play on day 0, plus `warm_and_quick` |
| `fridge` | 4 °C | P0 | A pause. Goes `dormant`. After 14 days: 1 recovering feed, normal on feed 2 (v1). | The B8 line, plus `off_to_nap` |
| `window_sill` | 18 °C | P1 | Cooler means slower. Fits a once-a-day schedule. | Progression §3 |
| `proofing_box` | 26 °C, dial 24 to 30 | P1 | Precise control. The only temperature dial. | Progression §3 |

**Rules:**
- A move applies instantly, with no confirmation (design).
- The camera carries the jar to the spot, and the light changes per location (art-director).
- Temperature is read-only and follows the location.
- Thermal lag (v1): the jar's stored `temp_c` follows the location with a 1.5 h time constant (a Newton cooling estimate). A move to the counter lifts a fridge jar above the dormant temperature in well under an hour.
- Humidity is a fixed per-location constant (v1 RH: counter 50, warm_spot 40, window_sill 55, fridge 70, proofing_box 60). It is not a player control and not shown (OD-4).

### 3.2 Cover and container

| Field | P0 | P1 | P2 |
|---|---|---|---|
| `cover` | `loose_lid`, fixed, no UI | | `cloth`, `tight_lid` as cosmetic choices, or cut (OD-10) |

**Why cover left P1** (v1): cover only changes dryness, which makes mold at most 40% faster.
- `cloth` is strictly worse (mold at 8.2 days).
- `tight_lid` is about 1 day later (10.0 days), with no sourced cost.
- Neither is a real decision.
| `container` | `classic_jar` only | | `wide_mouth_jar`, `ceramic_crock`, `fermentation_vessel` (OD-3) |

## 4. Smell

| Rule | Value |
|---|---|
| Input | 1 tap on `smell` |
| Cost, cooldown | None. Repeating gives the same result for the same state. |
| Result | Descriptors from the state (the sim spec maps state to descriptor). The card shows at most 2. If `musty` is present, it is always listed first (v1). The copy variant is picked deterministically (narrative). |
| Moment | A camera nudge and wisps, about 1.2 s, then a card (ux). |
| Card | The descriptor, plus a meaning line for the first 3 times each descriptor appears. After that, the meaning is one tap away. |
| Safety | A `musty` meaning line **never fades** and always says it's a warning sign. |
| Journal | Logged once per descriptor per rise cycle. |
| Learns | Smell tracks the cycle. Sharp or solvent smells mean hungry, not sick. Musty is different. |

| Descriptor class | Descriptors (seed list, vision) | Meaning gist (narrative writes it) |
|---|---|---|
| Cycle | `wet_flour`, `mildly_fruity`, `fresh_yeasty`, `yogurt`, `pleasantly_tangy` | Where it is in its rise |
| Hungry | `strongly_acidic`, `alcohol`, `acetone` | It has eaten everything. Normal. Feed it. |
| Young | `cheesy` | Still young. Normal. |
| Warning | `musty` | A warning sign. Feed it now and look at the surface. It first appears as a faint note at the watch stage (v1: about 3.1 days unfed at the counter). |

## 5. Inspect

| Kind | Tier | Camera | Reveals (v0 variables) | Learns |
|---|---|---|---|---|
| `height` | P0 | Side view at band level | `rise` against the band, last `peak_rise` (glass streaks), trend (rising or falling) | Where it is in the cycle, how strong the last peak was |
| `bubbles` | P0 | Close-up through the glass | Activity (`yeast`, `lab`, gas): bubble density and size | Activity level. Large bubbles high up mean near peak. |
| `surface` | P0 | Top-down through the mouth | Dome, flat or sunken. `hooch`, `dryness` skin. Watch-stage signs (v1): thicker, darker hooch, and a dull dry skin if the cover allows. **Never fuzz or color before `moldy`.** Then mold. | Peak vs. collapse, hunger, warnings |
| `consistency` | P1 | A spoon lifts some starter | Structure: thick, stretchy, or soupy (`maturity`, hunger, hydration) | Strength and maturity |
| `development` | P1 | A slow orbit | Maturity stage, plus strength from `vigor`: `strong`, `steady` or `weakened` (spec §14). The sim keeps no rise history. | Progress |

**Rules:**
- No cost and no cooldown.
- The camera holds for up to 3 s, then shows the card.
- Readouts are words, never raw numbers. Height may say "about doubled".
- The meaning line fades like smell does. Lines about warning or mold signs never fade.
- The `surface` card at `moldy` must say to discard it (CLAUDE.md rule 5).

## 6. Forecast

| Rule | Value |
|---|---|
| Source | `Forecast.peak_window(state, env, feed)`. It runs the same step function forward from the post-feed state, at jitter 0.95 and 1.05, up to 48 h (tech-architect, scientist v1: about 700 steps). |
| Shown | On the feed sheet for the selected amount (§2.2), on the post-feed card, and when the status is tapped during a rise phase. After a feed by hand, it's computed from the measured grams. |
| Format | Time-of-day words with a range ("best around lunchtime", "overnight", "tomorrow morning"). Never a countdown. |
| Recompute | On any environment change. |
| Not shown | `dormant`, `unhealthy`, `moldy`, `hungry` |

## 7. Events

### 7.1 Trigger types

| Type | Meaning | Example |
|---|---|---|
| `state_enter` | The state label changes to X. | `hungry_again` |
| `threshold_cross` | A variable crosses a value. | `hooch_forming` |
| `duration` | In a state or condition for N h. | (reserved) |
| `action_outcome` | The result of a player action. | `fed_before_peak` |
| `milestone` | A one-time first. | `first_rise` |
| `calendar` | Days since `adopted_at`. | `one_week` (progression) |
| `ambient` | Eligible by phase, then decided by the stored per-feed draw `feed_u`. There is no RNG in event rules. | `big_bubble` |

### 7.2 Tiers

| Tier | Presentation (ux) | Used for | Cap per local day |
|---|---|---|---|
| `info` | A toast live, or a line in the return summary | Observations, positive moments, reassurance | Max 4 live toasts. All are logged. |
| `nudge` | A card with one action and a dismiss | A good moment to act | **Max 2** |
| `attention` | A sheet that must be acknowledged | Warning signs and loss only | Max 1 created. **Never more than 1 waiting.** |

### 7.3 Scheduler rules

These are pure, in `src/sim/events/event_scheduler.gd`, with history saved in `EventLedger` (tech-architect).

| Rule | Value |
|---|---|
| Evaluation | At sim step boundaries, including offline catch-up. Each rule is `(prev_state, state, ctx)`. |
| Quiet hours | 22:00 to 08:00 device local time (`ctx.local_utc_offset_s`). |
| `info` in quiet hours | Logged normally |
| `nudge` in quiet hours | Deferred to 08:00, then re-checked. **Dropped** if its condition no longer holds. |
| `attention` in quiet hours | Never dropped or deferred in-app. It only affects future notifications. |
| Staleness | Every nudge has `expires_if`. It is re-checked when shown and dropped silently if stale, for example if already fed. |
| Attention queue | If one is waiting, a new attention event replaces it **only** for `mold_found`. Otherwise it's held until the first is acknowledged. |
| Open sheet | Nothing interrupts it, attention included. Events queue until it closes (UI layer). |
| Same moment | When an event and a milestone fire for the same moment (for example `first_rise`), only the event shows. The milestone goes to the journal only, so there is never a double toast. |
| Randomness | None in event rules. `ambient` rules read the sim's stored per-feed draw `feed_u` (spec §17), so events stay a pure function of state (CLAUDE.md rule 2). |
| Thresholds | From spec §14.1: `RISE_NOTICEABLE` = rise 1.25 crossed upward after a feed, `HOOCH_VISIBLE` = hooch 0.10. Peak words: small under 1.5, near-double under 1.85, doubled under 2.4, big at 2.4 or more. |
| Phase triggers | Triggers that mean a rise phase (`at_peak`, early feeds, `near_peak`) read `rise_phase`, never the state label. |

### 7.4 Event list

Narrative owns the final ids and copy in `events-catalog.md`. VS means the event is in the vertical slice.

| id | VS | Tier | Trigger type | Trigger (sim terms) | Cooldown | Choices |
|---|---|---|---|---|---|---|
| `first_rise` | ✓ | info | milestone | After the first real-time feed, `rise` crosses `RISE_NOTICEABLE` (1.25) upward (spec §14.1). | One-time | |
| `peaked_while_away` | ✓ | info | state_enter | `rise_phase` enters and leaves `at_peak` with `ctx.app_foreground` false. The payload has the peak time and `peak_rise`. Variant `peak_now` when in the foreground. | Once per rise cycle | |
| `hungry_again` | ✓ | nudge | state_enter | Enters `hungry` | 12 h | Feed |
| `hooch_forming` | ✓ | info | threshold_cross | `hooch` crosses 0.1 (spec §15) | 24 h | Pour off or stir in, inside the feed sheet |
| `back_to_strength` | ✓ | info | action_outcome | After a very_late feed or a fridge wake, the first cycle with `vigor_at_feed` ≥ 0.75 reaches at least 85% of `last_strong_peak_rise`. Gating on vigor stops it firing while the pill still says Recovering (scientist). | 24 h | |
| `warning_signs` | ✓ | attention | state_enter | Enters `unhealthy` (v0: `mold_risk` ≥ 0.5) | Once per episode. Re-armed after 24 h out of `unhealthy`. | The primary is "Look first", which opens the `surface` inspect and teaches looking before feeding. The secondary is "Feed it now" (narrative). |
| `first_acetone` | | info | milestone | The first smell result is `acetone` or `alcohol`. | One-time | |
| `off_to_nap` | | info | state_enter | Moved to `fridge` | 24 h | |
| `waking_up` | | info | action_outcome | The first rise after leaving `fridge` | Once per fridge stay | |
| `fed_before_peak` | | nudge | action_outcome | `consecutive_early_feeds` reaches 3 | 72 h | |
| `warm_and_quick` | | info | action_outcome | At a warm location, the feed-to-peak time is at most 0.85 × the forecast for the same feed at 22 °C (one extra forecast run). The sim's ratios at 26, 28 and 30 °C are 0.80, 0.76 and 0.73 (scientist). | 72 h | |
| `getting_stretchy` | | info | threshold_cross | `maturity` reaches the `steady` threshold (P1; pairs with `consistency`) | One-time | |
| `big_bubble` | | info | ambient | `rise_phase` enters `near_peak` and `feed_u` ≥ 0.85, the stored per-feed draw. That's 15% of cycles, deterministic (scientist). | 48 h, max 1 a day | |
| `trait_revealed` | | info | milestone | The dominant trait is first set (P1) | One-time per trait | |
| `mold_found` | | attention | state_enter | Enters `moldy` | Once | Discard (one action) |

Six VS events: `first_rise`, `peaked_while_away`, `hungry_again`, `hooch_forming`, `back_to_strength`, `warning_signs`. Tier mix: 11 info, 2 nudge, 2 attention.

Two milestone toasts, `stage_mature` and `stage_seasoned` (progression §4.1, OD-46), are admitted like `info` events. They count toward the info cap and are feed-only, so they never fire in catch-up. They have events-catalog entries and sit at the end of the tie order (D-073). They write no event line, because the stage line is the record. `stage_steady` never toasts.

### 7.5 Ledger fields the rules need

These were sent to `tech-architect`.

| Field | Used by |
|---|---|
| `last_fired[id]`, `one_time[id]`, `open_attention` | Every cooldown, cap and queue rule |
| `consecutive_early_feeds` | `fed_before_peak` |
| `last_strong_peak_rise`: the last `peak_rise` from a cycle with `vigor_at_feed` ≥ 0.75 | `back_to_strength` |
| `starved_h` read from the **pre-feed** state (the feed resets it) | The `comeback` milestone |
| `smelled_descriptors`, `seen_count[result]` | The `nose_for_it` milestone and the meaning-line fade |
| `adopted_at_unix` | Calendar milestones |
| Rolling 14-day buckets: warm hours, cool hours, feeds, ratio sum, changes, comebacks | Traits (P1) |
| `ctx.app_foreground` | `peak_now` vs. `peaked_while_away` |

## 8. Return flow ("while you were away")

| Rule | Value (design) |
|---|---|
| Shown when | Away at least 60 min **and** at least one event or state change happened. |
| Step 1 | The time-lapse: about 30 `VisualParams` snapshots from catch-up, played over 3 to 6 s (longer absences get more time, capped at 6 s). Tap to skip. Reduce motion shows before and after stills. The setting "Show time-lapse on return" is on by default; when it's off, this step is skipped. |
| Step 2 | A summary card of up to 3 lines. It is non-modal, and tapping any action dismisses it. **If an `attention` event is pending, the card is skipped and its lines go at the top of the attention sheet** (ux-designer). |
| Step 3 | The main screen, with at most 1 prompt: an `attention` sheet, or else the newest valid `nudge`. |
| Selection | A pure function, `ReturnSummary.build(catch_up_result)`. |
| Keep priority | attention > milestone > peak > hunger and hooch > other info > ambient |
| Drop order | Ambient first, then same-kind info merged into one line (for example hooch plus a sour smell becomes one hunger line), then the oldest info. |
| Two peaks from one feed (corrected, D-128) | A starter **can** peak twice without a feed. Spec V38 case 9: a brim-full 1:1:1 jar, 1 h at the counter, then 24 h in the fridge, rises again once it's back at the counter, to 1.72 to 1.76×, 5.2 to 5.4 h after the move. Peak lines still never repeat, so there's nothing to merge: `peaked_while_away` and `peak_now` fire once per rise cycle, and a cycle starts only at a feed (`RuleFacts.cycle_start`). A second peak in the same cycle gets no event and no peak line. In a summary with no peak event, the rise shows as a moment row (`AWAY_ROSE`, `AWAY_FELL`). In V38's case the two peaks also fall in two absences, because moving the jar back to the counter is the player's own action between them. QA checks the summary on this case (D-128). |
| Dropped items | Always written to the journal. |
| Return to `moldy` | The time-lapse runs past the warning stages. The summary names when the warnings began. Then `mold_found`. |
| More than 14 days away | Catch-up is capped (D-013). The summary says the time was long. A fridge starter is just `dormant`. |

### 8.1 Tutorial time scale (B6 only)

| Rule | Value |
|---|---|
| Scope | **Only** the B6 demo, and debug builds. No other release code path scales time. |
| How (accepted, `architecture.md` §5.5) | `Demo.run(state, env, steps)` runs ordinary 60 s `Sim.step` calls on a **temporary copy**, many per frame. dt is never scaled, so the demo curve is exactly the real one. The global clock is never scaled. |
| After B6 | `StarterState.rebase_to(now)` sets `sim_time` and `born_unix` to now, then the real save is made from the copy's `at_peak` state. Sim time is never ahead of the wall clock, so D-013 is untouched. |
| Duration | Set the scale so feed-to-peak lasts 90 to 120 s (BT-12). |
| Skip path | Skipping B6 creates the save from the same at-peak preset state. The B7 feed then lands on time, not early. |

### 8.2 Start states

These are built by `StarterPresets.make(preset_id, now)` (tech-architect). The preset ids are `new_game`, `first_restart` and `restart`, in table order.

| Start | State | Location | Why |
|---|---|---|---|
| New game, after B6 or the skip | `at_peak`, maturity 0.2 | `counter` | B7 teaches feeding at peak. |
| First restart after mold (M.'s spare, narrative) | `dormant`, maturity 0.2, `temp_c` 4 (just out of the fridge) | `counter` | Honest, since it was in the fridge. Warms up with the 1.5 h lag. First feed then `recovering`, normal by feed 2 (v1). It reuses `waking_up` and `back_to_strength`, so the restart is an active beat, not a reset. |
| Later restarts, and every start over (a friend's starter, freshly fed: `RESTART_BODY_LATER`, `START_OVER_BODY`) | `at_peak`, 150 g, maturity 0.2, Day 1 | `counter` | No repeated wait after a second loss, and a chosen fresh start is ready to feed (§17.5). Not "a spoonful": the weight line shows 150 g, which no spoonful weighs (game-copy §3.10). |

## 9. Leniency rules

At counter, loose lid, unless noted.

| ID | Rule | Number (v1 at 22 °C) | Design floor | Pass |
|---|---|---|---|---|
| L-1 | Fed once or twice a day at `counter` with any P0 ratio, it never becomes `unhealthy`. | | | Checked by BT-1 and BT-2 |
| L-2 | One day unfed: `hungry`, hooch possible. | 1 feed, first peak at 98% of normal | 1 feed, at least 85% | ✓ |
| L-3 | Three days unfed: `dormant`. | 1 recovering feed, normal by feed 2 to 3 | 3 feeds or fewer | ✓ |
| L-4 | The earliest `unhealthy` | 4.5 d at `counter`, 3.5 d at `warm_spot` | 4 d at `counter` | ✓ |
| L-5 | The earliest `moldy` | 8.9 d at `counter`, 7.1 d at `warm_spot` | 7 d at `counter` | ✓ |
| L-6 | From `unhealthy` onset to `moldy` | 106 h at `counter`, about 86 h at `warm_spot`. The spec guarantees at least 60 h at any temperature. | 72 h at `counter`, 48 h anywhere | ✓ |
| L-7 | From the watch stage (faint musty note) to `moldy` | 138 h at `counter`. The spec guarantees at least 77 h at any temperature. | 96 h at `counter` | ✓ |
| L-8 | `fridge` never molds within the 14-day catch-up cap. | 14 d: 1 recovering feed, normal on feed 2 | 2 feeds or fewer | ✓ |
| L-9 | Feeding at any state before `moldy` lowers `mold_risk`. | Out of `unhealthy` after 1 feed, normal by feed 3 | 1 feed, 3 feeds | ✓ |
| L-10 | No single action causes a loss. | | | design |
| L-11 | **No dead ends.** From any non-`moldy` state, the corrective action gives a state that is no worse within 6 h. The corrective action is a feed, or a move to `counter` for a cold `dormant`, or water for a dry `dormant` (6D, §16.5). "No worse" means equal or lower in the §1 precedence, with `mold_risk` not rising. | 1.5 h thermal constant | 6 h | design |

Mold hours are tuned for the game. Real mold timing is not predictable (scientist). The MVP cover is fixed at `loose_lid`, so `cloth` (8.2 d) and `tight_lid` (10.0 d) don't apply until P2. If the final spec puts any number under a design floor, that's a fun-vs-biology conflict for the director.

## 10. Balancing targets (testable)

These are for `qa-engineer`. Scenario first, then the pass condition. "Steady state" means after 3 days of BT-1.

| ID | Scenario | Pass condition |
|---|---|---|
| BT-1 | Twice daily: 1:2:2, feeds at 08:00 and 20:00, 14 days | Never `unhealthy`. `mold_risk` < 0.3 throughout. At least 1 `at_peak` per 24 h. Zero attention events. `hungry` no more than 4 h a day. |
| BT-2 | Once daily: 1:5:5, feed at 19:00, 14 days | Never `unhealthy`. `mold_risk` < 0.3. `at_peak` starts 9 to 13 h after each feed. Zero attention events. Hooch allowed. |
| BT-3 | A real day with sleep: 1:2:2, feeds at 07:00 and 22:00, 14 days | As BT-1, plus no nudge has a creation time between 22:00 and 08:00. |
| BT-4 | Weekend in the fridge: from steady state, feed Fri 18:00, move to `fridge` Fri 19:00, move to `counter` and feed Sun 18:00, then BT-1 | Zero attention events. `mold_risk` < 0.3. `peak_rise` at least 85% of the pre-weekend value within 2 feeds. |
| BT-5 | 24 h away from steady state | On return `hungry`, hooch allowed, no attention event. 1 feed gives `peak_rise` of at least 85% of normal. |
| BT-6 | 14 days in the `fridge` | Never `unhealthy`. Normal rise within 2 feeds. |
| BT-7 | Neglect at `counter` | `unhealthy` no sooner than 96 h unfed. `moldy` no sooner than 168 h. At least 72 h from `unhealthy` to `moldy`. Any location or temperature: at least 48 h. |
| BT-8 | Rescue: feed at `unhealthy` onset, then BT-1 | Out of `unhealthy` after 1 feed. Normal rise within 3 feeds. |
| BT-9 | 30 days of BT-1 | Zero attention events. Nudges at most 2 per local day. |
| BT-10 | Determinism | Same save and inputs give the same states, events and summary, byte for byte. |
| BT-11 | Forecast | With the environment unchanged, the actual `at_peak` start falls inside the forecast window for 100% of feeds. |
| BT-12 | Tutorial demo (B6) | From feed to `at_peak` in 90 to 120 s of wall time, at the tutorial time scale. The scale applies **only** inside B6 (§8.1). The saved starter's clock never runs at anything but 1:1. |
| BT-13 | Taps | Feeding like last time takes 2 taps from the main screen (Feed, Mix; from 6C, Feed, "Do it for me"), including after a feed by hand (§15.6). **6D:** Feed, then "Do it for me" on the counter, including the first feed ever, after a blend and after any free feed (§16.3). Returning with a pending attention event and feeding (skip the time-lapse, the secondary "Feed it now", Mix) takes 3 taps or fewer. The safe path takes 4 taps, by design: skip the time-lapse, "Look first" (the surface check), "Feed now", Mix. |
| BT-14 | Pacing, twice daily | Starting at maturity 0.2 with BT-1 care: `steady` by days 5 to 8, `mature` by days 12 to 18, `seasoned` by days 45 to 60. v1 gives days 6, 16 and 51.5. |
| BT-14b | Pacing, once daily | Starting at maturity 0.2 with BT-2 care: each stage within 1.5× the BT-14 day. v1, with generation-weighted gain, gives days 8, 21 and 69 (1.31× to 1.34×). |
| BT-15 | Return flow | Every catch-up gives at most 3 summary lines plus at most 1 prompt. Every dropped item appears in the journal. |
| BT-17 | Feed amounts (§2.2); from 6D the reference recipes (§2.3), kept as a sim check | At `counter`, maturity 0.2 and 0.6, white flour, each hydration preset: the forecast `at_peak` start is inside 4 to 7 h for `light`, 7 to 10 h for `medium` and 10 to 16 h for `hearty`. At `warm_spot`, `window_sill` and `proofing_box` 24 to 30 °C: strictly `light` < `medium` < `hearty`. BT-11 runs over the three amounts. |
| BT-18 | Tiles are the presets (**retired in 6D**, no tiles) | For every tile × hydration, the shown grams equal `roundi` of `FeedAction.from_preset(f, flour, h)`, and Mix applies exactly that action. |
| BT-19 | Age (§1) | Born at 21:00 local, read at 08:00 the next local day: Day 2. Read at the adoption moment: Day 1. After a restart: Day 1. |
| BT-20 | Hold the jar (§13) | Lift, turn, zoom and put back for 10 min of play, against the same play without holding: identical starter state, environment, events and journal. |
| BT-21 | Feed by hand matches the quick path (§15). **6D:** replaced by BT-24 | Every step on its assist gives exactly the action the quick path applies for the same plan: same grams, same post-feed state. |
| BT-22 | Feed cut short (§15.5) | Cancel, kill, or background for 10 min or more, at every step before the lid closes: the starter, environment, history, journal and ledger equal a run where the feed never started. Background for under 10 min: the feed resumes at the same step with the same grams. Entering `moldy` mid-feed: nothing applied, `mold_found` shows, no toast. |
| BT-23 | Bounds (§15.4). **6D:** replaced by BT-27 | Scripted gestures past every bound (scrape to empty, pour flour and water without stopping, stop flour at 0 g): every applied feed lies inside the bounds, and no step ever blocks the player for good. |
| BT-24 | "Do it for me" repeats (§16.3) | After any feed X, open the counter and tap "Do it for me": the applied action equals X field by field (kept, each flour, water, and the hooch choice when hooch is visible), whenever the jar holds at least X's keep. With no last feed: 50 g kept, 50 g `white_bread`, 50 g water. After a lost starter and Start again: still X, clamped if needed. |
| BT-25 | Repeat clamps (§16.3) | The jar holds J < X's keep K: kept = J, each flour and the water = round(grams × J ÷ K), any flour ≥ 1 g, and flour ÷ kept and hydration equal X's within rounding. X over capacity: total ≤ 200 g (**Phase 8, D-128:** ≤ `BRIM_G`, 776.5 g, §17.4), with the same ratio within rounding. "Within rounding" means each part is within 0.5 g of its exact scaled value, plus at most the 1 g correction (§16.3's rounding row, D-120). Mid-feed taps never pour starter back or take flour or water out. |
| BT-26 | Any order (§16.2) | Seeded random sequences of moves (pour out, each flour, water, stir, in any order and repeated) inside the limits: never refused, and the commit equals the draft's grams exactly. A pour-out after an addition leaves the ratio and shares unchanged within float tolerance. |
| BT-27 | Only physical limits (§16.5). **Phase 8 (D-128):** BT-33 replaces the 200 g. | Scripted gestures: adding past 200 g stops at 200 g, and pouring out stops at 5 g. Nothing else stops or waits at any ratio or hydration, flour only and water only included. No note ever blocks the lid. |
| BT-28 | The usual-range word (§16.5) | Silent for every feed inside both bands (1:1 and 1:10, 60% and 125% included). Never shown during a pour or within 1 s after one ends, nor while flour or water is 0, except from the start of the lid twist. Shown after the settle for 1:0.5, 1:12, 55% and 130%. The lid twist always completes. |
| BT-29 | Journal lines (§16.11) | Every committed feed gets one line with ratio, hydration, flours (shares summing to 100) and grams kept, including 5 + 97 + 98 ("1:19:20") and 100 + 50 + 50 ("1:0.5:0.5"). Journal entries saved before 6D, `_GRAMS` ones included, still render. |
| BT-30 | Hooch in any order (§16.2) | Hooch visible. First move a pour: `pour_off`, and the scale drops by the whole `hooch_g`. First move a stir: `stir_in`. Neither before the lid: `stir_in`. |
| BT-31 | No flour (§16.7) | The lid goes on after only pouring out, adding water or stirring: no feed rule runs (no timing class, maturity, `mold_risk` cut, `last_feed` or trait bucket change), `mass_g` drops by the grams poured out, and one `adjust` journal entry is written. Lid on with nothing done and no stir: nothing applies and no journal line. 1 g of flour into 150 g: a feed for every rule, but it adds no `comeback` or `rescued` count. |
| BT-32 | The dry crumb (§16.5) | `MATURE`, 50 g kept + 100 g white flour and no water (20%), at the counter, then 1:1:1 at 100% every 12 h (the scientist's scratch model, 2026-12-18). After 1 day dry: `dormant` (dry), vigor about 0.91, back to 85% of a normal rise on feed 1. After 3 days: normal on feed 2. After 5 days: `unhealthy` from about 102.6 h, normal on feed 2. Left dry at the counter: `moldy` no sooner than 168 h (8.7 d in the model). 14 days dry in the fridge: one recovering feed, normal on feed 2 (as L-8). The status reads `dormant` with cause `dry` throughout until `unhealthy`. |
| BT-16 | No dead ends (L-11) | For each non-`moldy` state, apply the corrective action. Within 6 h, the state is no worse and `mold_risk` hasn't risen. |

## 11. Tuning knobs

| Knob | Default | Owner |
|---|---|---|
| `target_total_g` (amount tiles) | 150 g. **6D:** reference recipes only (§2.3) | design |
| Amount tiles (ratio presets) | `light` 1:1:1, `medium` 1:2:2, `hearty` 1:5:5. **6D:** retired as UI. Test references only (BT-17, golden traces) | design |
| Nearest-tile thresholds (f = flour ÷ kept) | 1.4, 3.2. **6D:** only 3.2 stays, as `routine_big_ratio` (the routine note, traits) | design |
| First feed (6D, §16.3) | Keep 50 g, 50 g `white_bread`, 50 g water, `pour_off` | design |
| Capacity, scrape (6D, §16.5) | 200 g, 5 g. **Phase 8 (D-128):** `BRIM_G` 776.5 g (§17.8) | scientist; capacity with art-director |
| Usual range (6D, §16.5) | Flour ÷ kept 1 to 10. The jar's hydration 60 to 125%. Both inclusive | scientist |
| Usual-range word settle (6D) | 1 s after a pour ends | design + ux |
| Live line ratio rounding (6D, §16.4) | One decimal under 10, whole from 10 up | design |
| Usual-move hint slack (6D, §16.6) | 2 g | design |
| Amount timing windows at the counter (BT-17) | 4 to 7, 7 to 10, 10 to 16 h | design |
| Hold: what puts the jar back by itself | An `attention` event, or backgrounding. No idle timer (ux) | design + ux |
| Hand-feed bounds: keep, flour, water, total (**retired in 6D**, §16.5) | 5 to min(100, after pour-off) g; at least 10 g and 0.5 × keep, at most (200 − keep) ÷ 2; 50 to 150% of flour; 50 to 200 g (§15.4). The total never goes past 210 g, the view's clamp | scientist; the total with art-director |
| Hand-feed soft notes | Thinner than 1:1, thicker than 1:10. **6D:** the usual range's words | scientist |
| Hand-feed resume window | 10 min, measured on the 60 s grid: 9:00 or less always resumes, 10:00 or more always drops (§15.5). Keep it well under the return flow's 60 min | design |
| "Last time" option match | Within 1 g on keep, flour and water. **Retired in 6D** | design |
| Hydration presets (P1) | 60, 100, 125% (v1) | scientist |
| Location temperatures | 22, 26, 4, 18, 26 (24 to 30) °C | scientist (v0) |
| Location humidity (fixed) | 50, 40, 70, 55, 60% (v1) | scientist |
| Thermal time constant | 1.5 h (v1) | scientist |
| Mold days at the reference temperature, cover and humidity multipliers, the 48 h gap cap | v1 | scientist |
| Dormant and unhealthy thresholds, vigor recovery per feed | v1 | scientist |
| Maturity gain per feed, stage thresholds | 0.01024 × w × (1 − m), where w = min(2.5, log2(total / kept) / log2(3)). Thresholds 0.33, 0.50, 0.83 (v1). Paced to BT-14 and BT-14b. | scientist + design |
| Routine hint | Last 3 feeds at least 20 h apart, a tile other than `hearty`, a forecast under 10 h. At most once per 7 days (D-090). **6D:** the last feed's flour ÷ kept under 3.2, shown when the counter opens, counted when shown | design |
| Quiet hours | 22:00 to 08:00 | design |
| Caps per day | info toasts 4, nudge 2, attention 1 | design |
| Cooldowns | §7.4 | design |
| `big_bubble` gate | `feed_u` ≥ 0.85 (15% of cycles) | design + scientist |
| Return threshold | 60 min | design |
| Return lines, prompts | 3, 1 | design |
| Time-lapse length, samples | 3 to 6 s, ~30 | design + tech |
| "Show time-lapse on return" setting | On | ux + design |
| Meaning-line fade | After 3 views (never for warnings) | design |
| Early-feed nudge count | 3 in a row | design |
| `warm_and_quick` ratio | ≤ 0.85 × the 22 °C forecast | design |
| Tutorial demo speed (60 s sim steps per frame) | Set so B6 lasts 90 to 120 s | design + tech |
| Trait window, drift window | 14 d, 14 d | design |

## 12. Questions for `sourdough-scientist`

**Answered in v1:**

| # | Question | Answer |
|---|---|---|
| 1 | Peak hours | §2.2 |
| 2 | Does a young starter (maturity 0.2) raise mold risk? | No |
| 3 | Maturity thresholds | §11 |
| 4 | Effect of stirring hooch in | §2.5 |
| 5 | Thermal lag | §3.1 |
| 6 | A cost for `tight_lid` | None, so cover moves to P2 |
| 7 | Flour differences | §2.7 |
| 8 | Hydration presets | §2.1 |
| 9 | Does repeated early feeding weaken it? | It's slower, not weaker |
| 10 | Watch-stage signs | §4 and §5 |

Also answered: maturity gain for a once-daily schedule. It is now generation-weighted (progression §2).

Also settled: the `hooch` visible threshold is 0.1 (spec §15). The `first_rise` level is `RISE_NOTICEABLE` (rise 1.25, spec §14.1).

**Still open:**
- Peak times for a young starter (maturity 0.2), for B6 and the first days. (My reference-model run for BT-17 gives about 0.4 to 1.2 h later than mature at the counter, inside every window.)

**Phase 6, answered 2026-12-06** (scientist's message; the sources go into `sourdough-science.md` and spec §6):

| # | Question | Answer |
|---|---|---|
| 11 | Are the amount tiles (§2.2) real maintenance amounts, including the 14 g keep? | Yes. King Arthur keeps 113 g at 1:1:1, The Perfect Loaf keeps 20 g (or 5 g) at 1:5:5. 60% and 125% read as a stiff and a liquid starter. |
| 12 | Is "screwed on loosely, never airtight" real practice, and does `cover` stay `loose_lid`? | Yes, sourced (King Arthur, University of Illinois Extension): the reason is gas. `cover` stays `loose_lid`, with no tightening step. Copy may say gas can escape. Copy must never say the starter needs air or "breathes" through the gap. |
| 13 | Is a starter uncovered for minutes to an hour unaffected at our level of modeling? | Yes. Open, dryness rises about 0.02 per hour against a skin threshold of 0.3, and any feed resets it. Many hours open is what dries it, which the "back on at the next return" rule prevents. |
| 14 | Hand-feed order | Either order is real practice. Flour then water, as proposed. |
| 15 | Hand-feed bounds | §15.4, with one change: the keep tops out at 100 g. |
| 16 | Does mixing quality matter in the sim? | No. The real bar is smooth with no dry flour. Stirring ends with a scrape-down of the glass. |

## 13. Hold the jar (Phase 6B, D-088, D-089)

Holding is for close looking. Today's view stays as it is: the orbit, the pinch toward the jar, the sheets and inspect's camera presets (D-089). Gestures, easing and layout are ux's.

| Rule | Value |
|---|---|
| Lift and put back | A double tap on the jar lifts it toward the player. A double tap puts it back where it was (D-089). **Phase 8 (D-128):** the jar also spins freely on the table, and "where it was" includes that turn (§17.6). |
| While held | A drag turns the jar all the way around. A pinch zooms in on any part (ux adds a one-handed zoom). Tilt stays small, so the paste and any hooch never slosh (D-088). |
| Readings | **None.** Holding never makes a reading, card, event or journal line, never changes the sim, and nothing about it is scored or counted. The words still come from Smell and Inspect (pillar 2: look first, then name it). |
| Rule 2 | The held jar draws only `VisualMapper` output. Zoom shows the same signs bigger, never extra ones. |
| The lid | Stays as it was (§14). It isn't unscrewed in the hand. With the lid off, the held jar can look down at the surface. |
| Bar | While held, the action bar becomes a hold bar (ux): Put back, turn and zoom buttons. Every hold gesture has a button there. Feed, Smell, Inspect and the rest run from the jar in its place. |
| Events | `info` and `nudge` wait while the jar is held, as for an open sheet (§7.3). An `attention` event puts the jar back by itself, then shows. |
| No idle timer | A player watching bubbles for minutes keeps the jar. The `attention` rule above is the safety net (agreed with ux). |
| Background, relaunch | The jar is back in its place. |
| `moldy` | It can be held. The lid stays on, and the mold shows through the glass as it does today. |
| Teaching | Not in the tour, which would run past its length target. A one-time read coach after the tour, the first time the main screen is idle with the starter `active`, `near_peak` or `at_peak`, when there are bubbles worth a look. A second one the first time the jar is held (turn, pinch, double tap to put back). Narrative writes them, ux places them. |

**What the player can learn by looking:**

| Where to look | What it shows (sim source) | What the matching card calls it |
|---|---|---|
| Bubbles at the sides | Bubble density and size (`gas`, activity) | Activity. Big bubbles high up mean near peak (`bubbles`). |
| The surface against the band | `rise` | How far it has risen (`height`) |
| The streak line on the glass | `peak_rise` | How high the last peak reached. A surface below it has already fallen (`height`). |
| A liquid layer on top | `hooch` | Hungry, which is normal (`surface`) |
| The surface from above, lid off | Dome, flat or sunken, hooch, dry skin | Peak or collapse, hunger, warning signs (`surface`). Never fuzz or color before `moldy` (CLAUDE.md rule 5). |

## 14. The screw lid (Phase 6B, D-088)

| Rule | Value |
|---|---|
| What it is | The jar's lid screws off and on. "Closed" means screwed on loosely, so fermentation gas can escape. There is no tightening step and no airtight state. The sim's `cover` stays `loose_lid` (scientist #12). Copy may say gas escapes. It never says the starter needs air or breathes through the gap. |
| Where | With the jar resting in its place, never in the hand. A hand feed carries the jar to the counter scale first (D-095). A one-finger drag that starts on the lid twists it and never orbits; a drag anywhere else orbits as today. A single tap on the lid is the one-tap assist: it opens the lid, or puts it back on and screws it (ux). Not in the hand (§13). Why: a drag turns the held jar, so a twist would fight it, and the hand feed (§15) needs it on the counter. |
| What opening allows | Smell, the views into the jar (`surface`, and `consistency` on a full jar), a feed by hand (§15), and a look down into the mouth. |
| Smell and views into the jar, lid on | They open the lid and close it again themselves, as today (D-079), still in 1 tap. The motion becomes a quick unscrew. |
| The same, lid off | They use the open jar and leave the lid off. |
| Leaving it off | No sim effect (scientist #13). Not saved: the lid is on at every launch and every return from the background, as if the player put it back. The one exception: during an open hand feed, the lid stays as the player left it, and snaps on only if the feed is dropped (§15.5; tech-architect, architecture §16.5). No reminder, no event, no penalty. |
| Moving the jar | Place screws the lid on before the jar moves. |
| `moldy` | It can't be opened (D-079). If `moldy` is entered while the lid is off, the lid goes back on before the `mold_found` sheet. Nothing goes into a moldy jar. |
| `moldy`, filled near the top (Phase 8, D-133) | D-133 amends D-079 **for the view only.** Above a fill of about 142 mm, the lid's skirt hides the starter's top from every outside angle, so the close-up could only show the mold in words. Then, when even the close-up's lowest search pitch still hits the lid, the mold close-up lifts the locked lid off as a view, frames the real top at 38°, and puts the lid back on as the camera lets go (at once under reduce motion).<br>- The lift has no twist and no open or close sound. The lid stays locked: no `lid_changed`, no lid gestures, no spoon and no smell.<br>- Feeding stays blocked, and the discard flow is unchanged.<br>- Only the sim's mold is shown (rule 2). Nothing is drawn on the paste's side: `sourdough-science.md` has no source for visible mold there.<br>- Below about 142 mm nothing changes: the close-up looks past the lid as before. Tests pin 135 mm (no lift), 150 mm and 162 mm (BT-42).<br>- It's rare: a top above 142 mm at mold needs a peak rise under about 1.06. |
| Empty jar | Lid on. It can't be opened, because there's nothing to do inside. |
| Learns | A real jar is opened to smell, look and feed, then closed loosely, never sealed. |

## 15. Feed by hand (Phase 6C, D-088)

> **6D (D-115) replaces this guided flow with free feeding (§16).** Still in force: §15.5 (going back and stopping, minus the step rules), §15.7's commit rule, §15.9 (safety), and §15.4's edge-run table as reference data. §15.1 to §15.3, §15.4's bounds and notes, §15.6 and §15.8 are superseded.

The whole feed, done the way a baker does it. Help is everywhere and nothing can fail. Flows and gestures are ux's, the step machine is the architect's, and the bounds are the scientist's.

### 15.1 Entry

The feed sheet (§2.2) stays as the plan: amount, flour, water, hooch. It has two finishes:
- **"By hand"** runs the steps below, with the plan's grams as targets.
- **"Do it for me"** is today's Mix: the short tactile sequence, skippable after the first feed.

"By hand" is the primary button, where Mix is today, with "Do it for me" right above it (ux). A hand feed away from the counter carries the jar to the counter scale and back, with a crossfade; the sim's place doesn't change during the feed (D-095). "Do it for me" keeps feed-like-last-time at 2 taps (BT-13).

### 15.2 Steps

Flour then water (either order is real practice, scientist #14). The jar sits on the kitchen scale for the whole feed, as many bakers do: the scale reads the starter for the discard, then tares, so flour and water are weighed straight into the jar. Weighing and adding are one step each (ux).

| # | Step | When | The player | Target on the scale | "Do it for me" | Optional? |
|---|---|---|---|---|---|---|
| 1 | Open | The lid is on | Unscrews the lid (§14) | | Unscrews it | Skipped if the lid is off |
| 2 | Hooch | `hooch` ≥ 0.10 | Pours it off into the discard bowl, or picks "Stir it in". Pouring off lowers the scale by about 0.3 × `hooch` × `mass_g` (scientist, spec §6; no sim change) | The plan's hooch choice | Does the plan's choice | Next before any pouring means stir it in, and the prompt says so (both are real practice, §2.5). Pouring is a hold, about 1.5 s for all of it (ux). Once any hooch has been poured, Next finishes the pour-off: poured hooch can't go back, and the sim's choice is all or nothing, so what the player saw matches what the sim gets |
| 3 | Discard | Always | Spoons starter into the discard bowl. The scale has the jar tared, so it reads the starter in the jar | The plan's keep, or all of it if the jar holds less | Leaves exactly the target | Next keeps whatever is there, once it's 100 g or less (§15.4) |
| 4 | Flour | Always | Scoops the plan's flour into the jar. The scale tares and shows grams added. One flour per feed (mixes stay P2) | The plan's flour | Adds exactly the target | Needs at least the minimum (§15.4) |
| 5 | Water | Always | Pours water into the jar. Tared again | The plan's water | Adds exactly the target | Needs at least the minimum |
| 6 | Stir | Always | Stirs until it's smooth with no dry flour, then scrapes down the glass. Any stir counts in the sim (scientist #16). The scrape-down is part of the step and the assist, so the glass is clean after every feed, as the sim and the view already show | Mixed, glass clean | Stirs and scrapes | 1 tap with the assist |
| 7 | Band | Always | Slides the band to the new level | The true surface level | Places it | Yes. It moves itself when the lid closes |
| 8 | Close | Always | Screws the lid on. **This applies the feed** | | Screws it on | No |

### 15.3 Measuring rules

| Rule | Value |
|---|---|
| Scale | Whole grams. The sim gets exactly what the scale shows. |
| Target | A marker on the scale. "Do it for me" lands exactly on it. |
| Under the target | Next accepts what's there, if it's at least the minimum. |
| Past the target | No assist for that step, and Next accepts. Overshoot is a choice, not a mistake. |
| No grades | Nothing says "wrong", and nothing is scored. The consequence is the forecast on the result card. |
| No hold required | Pouring may use a hold, but the assist is always one tap. |
| The band | Wherever it's released, it eases to the true surface level, because it must mark where this feed started (rule 2). |

### 15.4 Bounds (scientist #15, agreed with tech-architect)

These replace `FeedAction`'s 150 ± 5 g rule: `validate()` checks these bounds instead (t1-core), so a feed inside them is never refused when the lid closes. The amount tiles all sit inside them. The golden traces all sit near 150 g, so V26 (spec §18) adds hand feeds at the edges: 5 + 97 + 98 g (200 g, peaks at 14.9 to 15.9 h, about 103 mm) and 25 + 13 + 12 g (50 g, peaks at 4.4 to 4.5 h, about 20 mm), with the golden traces unchanged. Reaching a bound is never a failure: the motion stops or Next waits, a gentle note says why (narrative writes it, never "wrong"), and "Do it for me" always works.

| Quantity | Bound | When it's reached | Why |
|---|---|---|---|
| Keep | 5 g to min(100 g, the weight after any pour-off) | The spoon comes up empty at 5 g. Above 100 g, Next waits, with a note | A feed needs some starter. Above about 114 g, even the smallest allowed feed (half the kept grams of flour at 50% water) passes the 200 g cap, so 100 g leaves a margin (scientist). |
| Flour | At least 10 g and at least half the kept grams. At most (200 − kept) ÷ 2, in whole grams: 97 g at a 5 g keep, 75 g at a 50 g keep | Scooping stops at the top. Below the bottom, Next waits, with a note | The top always leaves room for 100% water under the 200 g cap, so a player aiming for a standard paste is never forced stiff (scientist; a flat 120 g cap would stop the water at 62% after a 5 g keep). Every preset fits under it. The bottom: 150 g kept + 10 g + 10 g goes `hungry` 0.15 h after the feed, yet resets `starved_h` and cuts `mold_risk` to 30%. "Hungry" right after a feed reads as a bug and is a near-free mold reset. 1:0.5:0.5 peaks at 4.2 to 4.3 h at 1.93×, which looks healthy. |
| Water | 50% to 150% of the flour in the jar | Pouring stops at whichever comes first, 150% of the flour or the 200 g total: after a 5 g keep and 97 g of flour, that's 98 g (101%), not 145 g. Below 50%, Next waits | A sane paste. The presets use 60 to 125%. Flour first lets this bound be stated. |
| Total | 50 g to 200 g | Scooping and pouring stop at 200 g. Below 50 g, Next on Water waits, and the player can go back to Flour | 200 g: jar headroom (§2.3). It fills about 40 mm. The tallest rise found inside the bounds (5 g + 97 g + 98 g, 2.53 to 2.57×) reaches about 103 mm. Even a feed past the flour cap (5 g + 130 g + 65 g at 50%, 2.83 to 2.89×) reaches only about 116 mm, under the 125 mm the liner and streaks are built to, and the shoulder starts at 129 mm (art-director, confirmed against the build). The view's own clamp (210 g at a 3.0× rise) is the hard ceiling: the cap never goes past 210 g, nor the rise past 3.0×, without the art-director. 50 g: a visual floor only, so the jar never looks nearly empty after a feed (tech-architect); the sim is fine at 20 g. It fills about 10 mm, and the shader holds up there (art-director). Low fills need a steeper surface view to see in through the mouth; the angle is ux's and art's. |

**Soft notes, never caps** (scientist): a feed thinner than 1:1 (less flour than kept) gets a note that it'll peak sooner and lower and get hungry sooner. A feed thicker than 1:10 gets a note that it'll take a long time to peak. They show from the Water step on, so scooping flour from 0 g never flashes the 1:1 note (ux §24). ux places them; narrative writes them.

The scientist swept 7 start states × keep 1 to 150 g × flour 5 to 200 g × hydration 40 to 200%: no NaN and nothing out of range.

My reference-model runs at the edges (2026-12-06, 22 °C, MATURE, jitter 0.95 to 1.05). The last two sit just outside the bounds (flour over the cap, total under 50 g), as a margin check:

| Feed (keep + flour + water) | `at_peak` start | Peak | Hungry from |
|---|---|---|---|
| 100 + 50 + 50 (1:0.5:0.5) | 4.2 to 4.3 h | 1.93× | 10.8 to 11.0 h |
| 66 + 67 + 67 | 6.05 to 6.3 h | 2.17 to 2.19× | 12.7 to 12.9 h |
| 20 + 90 + 90 | 10.4 to 11.0 h | 2.46 to 2.49× | 17.0 to 17.7 h |
| 5 + 78 + 117 (150%) | 13.1 to 14.0 h | 2.32 to 2.34× | 19.8 to 20.7 h |
| 5 + 97 + 98 (flour at the cap) | 14.8 to 15.8 h | 2.53 to 2.57× | 21.4 to 22.4 h |
| 5 + 97 + 49 (50%, the slowest inside) | 18.2 to 19.4 h | 2.83 to 2.89× | 24.7 to 26.0 h |
| 5 + 130 + 65 (50%), outside | 19.6 to 20.9 h | 2.83 to 2.89× | 26.1 to 27.5 h |
| 5 + 10 + 5 (20 g), outside | 8.4 to 8.75 h | 2.65 to 2.68× | 15.0 to 15.3 h |

Inside the bounds, every feed tried from a healthy starter peaks within about 19.5 h at the counter, and within about 21 h just past them. From a starter just out of 14 days in the fridge, a 5 g keep with 97 g of flour takes 23 to 25 h at 100% water, and about 30 h at 50% (scientist, spec v1.2 §21.4): a weak, cold starter given a huge dilution is honestly slow, and the soft note past 1:10 says so.

### 15.5 Going back and stopping

| Case | Rule |
|---|---|
| Discard | Open until flour goes in. Starter can't be put back. |
| Flour and water | Add-only. The player can switch between them to add more until stirring starts. Then the grams are locked. |
| ✕ | Cancels the whole feed at any step, with no confirm, because nothing is lost but the motions. Nothing is applied and the jar is as it was. A toast says nothing changed (narrative). |
| Background, back within 10 min | The feed resumes at the same step with the same grams, and the lid stays as the player left it (the one exception to §14's lid rule). The draft stays in memory and is never saved. The absence is measured as Session's catch-up span on the 60 s grid: the real absence plus 0 to 59 s. Reading long only ever shortens the window, never lengthens it. An absence of 9:00 or less always resumes, and 10:00 or more always drops. From 9:01 to 9:59 it depends on the second the app went away (QA pins both edges). A clock that went backwards resumes the feed; a reanchored clock drops it (tech-architect, architecture §16.5). The starter catches up the minutes away as it does every 60 s, and events still wait. A phone call never costs the player a feed (qa-engineer). 10 min is well under the return flow's 60 min (§8), so the time-lapse never plays over a half-done feed. |
| Background for 10 min or more | The draft is thrown away, nothing is applied, and the jar is as it was (D-088). The toast shows on return, so the missing discard doesn't look like a bug. |
| Kill, or the OS ends the app | The same, but with no toast: nothing about the draft is saved, so there's nothing to tell (tech-architect's design). |
| `moldy` mid-feed | The one event that doesn't wait. The feed ends at once: nothing is applied, the lid goes back on (§14) and `mold_found` shows. No "nothing changed" toast. A moldy starter is never shown being fed (CLAUDE.md rule 5). It can also happen during catch-up on a resume. |

### 15.6 Feed like last time

| Path | Rule |
|---|---|
| Quick | Feed, then "Do it for me": 2 taps with last time's plan (BT-13). |
| A "Last time" option | When the last feed's grams match no tile at any hydration preset (within 1 g each for keep, flour and water), the sheet shows a fourth option holding those grams, preselected, with "Same as last time". So a by-hand recipe repeats exactly in 2 taps. It never shows when the last feed matches a tile. It also never shows when its grams lie outside the §15.4 bounds (an older save, for example a 1:50:50 feed that kept about 1.5 g). Then the nearest tile is preselected (§2.2) and "Same as last time" is hidden. So "Last time" always repeats exactly or doesn't appear, and is never clamped (QA, OD-60). It keeps its own grams even if they'd exceed today's jar mass: the keep is capped as in §2.2. Layout (ux §24): its own full-width row above the three tiles, so the amount tiles keep their rules. It shows its title over the exact grams, such as "20 · 90 · 90 g", not a ratio. |
| By hand | The same targets, step by step. Every step on its assist is 9 taps, or 10 with hooch (ux §24). While "Last time" is selected, the sheet hides the water row, because the water is part of that recipe; picking a tile brings it back (ux §24). |

### 15.7 Applying the feed

| Rule | Value |
|---|---|
| When | Once, when the lid is back on. One `FeedAction` with the measured grams, the flour and the hooch choice, at `grid(now)` (tech-architect). |
| During the feed | The starter keeps living: the pre-feed state keeps stepping every 60 s, with autosave as usual, so the feed applies to the state at that moment. The draft itself is never saved. |
| Mid-feed visuals | Show an action in progress, such as flour on top before stirring (D-088). The sim's output returns when the lid closes. |
| Events | Wait until the lid closes, as for an open sheet. The one exception is `moldy` (§15.5). |
| Afterward | Exactly as any feed: timing class (§2.4), maturity gain, a journal line, and the result card with the forecast for the measured grams. A feed that matches a tile (the same test as the "Last time" row, §15.6) gets the usual ratio line. One that matches no tile gets a grams line instead, since a ratio like 5:97:98 doesn't fit (narrative's `JOURNAL_LOG_FEED_GRAMS` keys). |

### 15.8 The tour (B7)

| Rule | Value |
|---|---|
| B7 | The hand feed, `light` preselected, one do-coach per step (narrative), assists always visible, so tapping straight through is fine. The first feed plays in full. The tour's starter is at its peak with no hooch, so B7 has no hooch step and no hooch coach; if hooch ever shows, the step's own prompt covers it. |
| Length | B7 grows by about a minute, so the tour's target goes from 7 to 8 minutes (D-093). "Skip tour" stays at every beat. |
| Skip path | The sheet with both buttons and no coaches. |

### 15.9 Safety

- A `moldy` starter can't be fed by hand, as it can't be fed at all today. Its lid can't be opened (§14), so no step can start on it.
- The game never shows or suggests tasting the starter or licking the spoon. Raw flour can carry E. coli and Salmonella (CDC, via the scientist; sources in `sourdough-science.md`).

### 15.10 Leniency check

- Mold is still the only loss (D-025). Every feed inside the bounds is a real feed: from a healthy starter it peaks within a day, and every feed lowers `mold_risk` (L-9).
- No single action causes a loss (L-10). The bounds rule out the extreme feeds.
- A feed cut short changes nothing, so it can't hurt.
- A busy player loses nothing: "Do it for me" stays 2 taps.

**What the player learns:** real practice. Weigh, discard down to what you keep, add flour and water by weight, stir, mark the level, close loosely. The grams they choose change the timing, and the forecast shows it.

## 16. Free feeding (Phase 6D, D-115)

This replaces §15's guided flow and §2.2's amount tiles. The counter is a place to experiment. Numbers are an indication. The game may hint at the usual range, but it never stops or slows the player, except for three facts: the jar holds about 200 g, a scrape of starter always stays, and a moldy starter can't be fed. ux leads the counter, the controls rule and the live line. tech-architect owns the draft and ADR-018. The scientist owns every number about the starter.

**Kept from 6C (D-115):**
- the counter props, the jar on the scale and the scale's display;
- holding to pour, the stir circles, the band and the lid twist;
- one commit when the lid goes on (ADR-018, §15.7);
- resuming within 10 min, and dropping the feed after a longer absence or a kill (§15.5);
- ✕ ends a feed with nothing applied;
- `moldy` ends a feed (§15.5) and blocks one (§15.9).

**Gone with 6C's guided flow:**
- the amount tiles, the "Last time" row and the feed sheet;
- the target marker and its pause, the step dots, the Next buttons and the step order;
- `FeedBounds`' keep, flour and water caps, the 50 g total floor, and every note that stops a pour.

### 16.1 Entry

| Rule | Value |
|---|---|
| Feed | Opens the counter with the jar on the scale. There is nothing to pick first. A jar elsewhere crossfades to the counter and back, and the sim's place doesn't change (D-095). |
| Controls | "Do it for me", ✕ and the usual-move hint (§16.6). They hide when the player starts a move by hand, and a tap brings them back (D-115, ux). |
| Leaving with nothing changed | ✕, or the lid going back on before anything was poured, added or stirred. No commit, no journal line, no toast. |
| Lid | Starts as it was in the main view (§14). Every pour, scoop and stir needs it off. Unscrewing is a move like the others. |
| `moldy`, empty jar | Feed stays disabled, as today (§1, §14). |
| Early feed | `FEED_EARLY_NOTE`'s rule (§2.4) is unchanged. It shows in the hint slot when the counter opens, instead of on the sheet. |

### 16.2 Moves: any order, as often as you like

| Move | What changes | Physical limit | Notes |
|---|---|---|---|
| Pour out | Starter leaves the jar for the discard bowl. | Stops at the scrape (§16.5). Nothing else stops it. | Before anything is added, only the kept starter goes down. After an addition, the jar counts as mixed: a pour of x g takes kept, each flour and water × (1 − x / total). So the ratio never jumps when you pour out; only adding changes it. |
| Hooch | The first move decides. A pour while hooch is on top tips the whole layer off first (`pour_off`), even if the hold ends early. A stir first means `stir_in`. | | This keeps the sim's all-or-nothing choice (§2.5) and matches what the player sees. If the lid goes on with neither, it's `stir_in`, because whatever went in sits on the hooch. |
| Add flour | Pick up any of the four bags and pour. All four are there from the first feed (D-116). Switch bags any time. Each bag's grams are kept separately. | The jar's capacity (§16.5). | A blend is just several bags in one feed. There is no flour stock, and bags never run out. |
| Add water | Pour from the jug. | Capacity. | Water before flour is fine. |
| Stir | Circles, ending in a scrape-down of the glass (6C). | None. | The sim doesn't model mixing (scientist #16). A feed closed unstirred still applies the measured grams, and the jar shows them mixed once the lid is on. ux decides whether the lid twist plays a short stir first. |
| Band | Slide it, or it moves itself when the lid goes on (§15.3). | | |
| Lid on | Commits the feed (§16.7). | | |
| ✕ | Ends the feed with nothing applied (§15.5). It is the "start over" for an overpour. | | Nothing can be taken back out, except by pouring out the mix, as in a real jar. |

There's no undo and no take-back. ✕ costs nothing but the motions, so a player who overpours can start over or keep the experiment.

### 16.3 "Do it for me" repeats the last feed

| Rule | Value |
|---|---|
| The last feed | `PlayerHistory.last_feed`, as saved today: `kept_g`, `flour_g` per flour, `water_g` and `hooch_choice`. No new save field. Only a commit with flour in it updates it (§16.7). It belongs to the player, not the starter, so it survives a lost starter (like unlocks). |
| The first feed ever | Keep 50 g, add 50 g `white_bread` and 50 g water, and pour off any hooch (the old `light`). The B7 tour feed uses the same numbers. |
| Grams | In normal play, exactly the last feed's grams, with no scaling. `mass_g` only changes at feeds, so the jar holds what the last feed left and the same grams always fit. |
| The jar holds less than the keep | This happens after a big keep and a hooch pour-off, or with a new starter. "The jar" is `mass_g`, minus `hooch_g` when the plan pours the hooch off (spec §21.3). Keep all of it, and scale each flour and the water by (jar ÷ keep). The ratio, the hydration and the blend shares stay, so the timing is still the one the player chose (only ratios matter to the sim, spec V23). |
| Over the jar's capacity | This only happens with an older save or a smaller container (P2). Scale keep, each flour and water down together to fit. |
| Rounding | Whole grams, rounded half away from zero, as the scale shows. Any flour in the recipe keeps at least 1 g. If rounding leaves the total 1 g over capacity, the gram comes off the water first, then off the largest flour, never taking a flour under 1 g. The keep comes last, and stays at least the scrape or the whole jar, whichever is less (T1's `FeedRecipe.repeat()`, D-120). |
| When the targets are set | Once, when the counter opens. They don't move during the feed. |
| Tapped mid-feed | It finishes toward the targets, only in the directions physics allows. Starter goes down to the keep, but never back up. Each flour and the water go up to their grams, but never down, and the jar's capacity still stops them. Anything already past its target stays. Then it stirs, places the band and closes the lid. |
| Hooch | Last time's choice if last time had one, otherwise `pour_off` (§2.5). Only while hooch is visible. |
| An unknown flour id | Defensive only, because every canonical flour is always on the counter (D-116). Its grams go to `white_bread`. |
| Its motion | The same usual order as the hint (§16.6), about the length of 6C's assists. A tap skips to the end after the player's first feed, as Mix could (§2.6). The commit is the same either way. |
| From the main screen | **No one-tap feed.** Feed, then "Do it for me", stays at 2 taps (BT-13). A feed throws starter away, so a single tap on the main screen would be too easy to hit by accident. Opening the counter costs nothing and ✕ undoes it. "Do it for me" accepts a tap while the props are still moving in (ux). |

### 16.4 The live line

One quiet line while the counter is open, in this priority order if space runs out (layout is ux's):

| # | What | Format | Shows |
|---|---|---|---|
| 1 | The ratio: kept : flour : water, relative to the starter in the jar now | "1 : 2 : 2". One decimal under 10 ("1 : 0.5 : 0.5", "1 : 2.4 : 2.4"), whole numbers from 10 up ("1 : 19 : 20"), half away from zero, no trailing ".0". A part above 0 that would round to 0 shows as "<0.1" | Once anything has been added. Before that the line has no ratio, because the scale already shows the starter's weight. |
| 2 | Hydration: the jar's, all water ÷ all flour, the kept starter included (the scientist: it's what the starter behaves like) | "100% water", whole percent (narrative may word it "100% hydration") | Once anything has been added. For a usual feed into a 100% starter it equals the feed's water ÷ flour. |
| 3 | A blend's shares of the flour | "White 70% · Rye 30%". Whole percent, largest first, summing to 100 (largest remainder), at least 1% for any flour present. Short names are narrative's. Its own line under the ratio, wrapping to at most 2 lines (ux) | Only with 2 or more flours in this feed. |
| 4 | The usual-range word (§16.5) | One word or short phrase per axis, in the note slot, the plate's last line, not on the ratio line (ux: it doesn't fit beside ✕ on the SE) | Only outside the usual range. |
| 5 | Optional: the forecast | `FORECAST_LINE`, in its time-of-day words ("at its best around lunchtime") | 6D optional, ux's call on space and tech-architect's on cost: one forecast per settle (§16.5's 1 s), never during a pour. |

The ratio matters most. It is the timing decision (§2.2: more fresh flour for the same starter peaks later). Hydration comes second: stiff or runny, which changes the dome, the hooch and the smell. Showing the jar's hydration reveals the starter's own (`culture_hydration`) during a feed. That's a reading a baker knows from their own recipe, so it's an exception to §1's hidden values, on the counter only. Grams belong to the scale's display, which shows the jar's whole contents all the way through, with no tare between moves.

### 16.5 Physical limits and the usual range

**Hard limits** (the scientist's numbers; the only things that ever stop a pour):

| Limit | Value | When it's reached |
|---|---|---|
| Capacity | 200 g in the jar, counting kept starter, flour, water and any hooch still in. That's the most the jar holds with room to rise (§16.10). **Phase 8 (D-128):** the brim, 776.5 g, with a real spill (§17.4). | The pour or scoop stops at 200 g. One gentle note, written as a fact about the jar, never "too much". |
| The scrape | 5 g of the jar's total contents always stays: what a spoon can't get out, a film of about 0.5 to 1 mm on the 77 mm floor plus the corner (the scientist; The Perfect Loaf keeps 5 g) | Pouring out stops. A jar holding 5 g or less can't be poured out. |
| Mold | `moldy` blocks a feed and ends one in progress (§15.5, §15.9) | |

Nothing else stops the player. Any ratio and any hydration inside these limits is allowed, and the starter behaves as that feed would in real life (D-115). The sim's handling of the extremes (flour with no water, water with no flour, a pinch of flour) is the scientist's (§16.12).

**The usual range** (a hint, never a cap; band edges from the scientist, spec v1.3 §22):

| Axis | Usual (both ends inclusive) | Outside: the word | What it honestly does (scientist, sci-6d 2026-12-18) |
|---|---|---|---|
| Flour ÷ kept | 1 to 10 (1:1 to 1:10) | Under 1: "small feed". Over 10: "big feed". | Small: peaks sooner and lower, and gets hungry sooner. Big: a long wait to peak. |
| The jar's hydration | 60 to 125% | Under 60%: "stiff". Under the dry end (about 30%): "dry", since it won't rise until it gets water. Over 125%: "runny". | Stiff: a slower start, and a taller dome that holds, with little or no hooch and a bit more sour. Runny: rises less because gas escapes, and makes more hooch. It does not get hungry sooner: food lasts about the same at any water (the scientist's correction). Past about 200% it is mostly bubbles with little rise. |

Sources and limits (the scientist): The Perfect Loaf puts stiff starters at 50 to 65% and liquid ones at 90 to 110%, and Hamelman's liquid levain is 125%. King Arthur tests 1:1:1 to 1:4:4, and The Perfect Loaf runs 1:5:5. **Copy never calls stiff or runny wrong.** A 50% starter (Italian lievito madre) and a 125% liquid levain are real traditions. The words describe, and the tap line says what to expect.

**The far ends** (spec v1.3 §22.4 and §22.5). There's no clamp: the sim keeps the real composition, and two factors act only outside the old 40 to 200% domain, so every existing vector is unchanged.
- **Dry**: under about 30% (flour with little or no water), the starter is a crumb. It goes `dormant` with the cause `dry` (canonical in D-116, copy by narrative), and makes no rise and no hooch. **It is not a pause.** Without water the culture can't reach its food, so below an effective 40% the starvation clock runs (scaled by how dry it is), even with food left: vigor falls and the mold clock runs at an unfed starter's pace. Real dry storage means spreading the starter thin and air-drying it until it snaps (King Arthur). A crumb in a jar stays damp, and no source says it keeps, so the sim treats it conservatively (the scientist). Water and a feed bring it back (BT-32). The jar must show a crumb, not a paste (hard rule 2). The crumb gets its own look in 6D (D-116, D-118, game-design OD-21): lumpy and floury, and matte through `sheen` and roughness, **never through `dullness`**. Dullness is the jar's unhealthy tell, so a healthy but dry jar must not read as sick. A starving crumb still dulls through the sim, the way any starving starter does. T1 maps the new `crumb` field (1 - dry_f), T2 ports art's shader, and no bubbles pop on a crumb. If a build runs before it lands, the dry end maps to today's closest look (most `lumps`, no `sheen`, no dome or rise) with no extra `dullness`, and never a glossy paste. Low fills: the 5 g scrape makes them reachable, and below 30 g today's shader draws a second edge inside the glass, so T2 adds art's clamp in wave 2 (D-118).
- **Wet**: over 200%, gas retention falls toward almost nothing by 500%, food runs out faster and hooch comes sooner. The jar shows a soup with bubbles and little rise.

**When it shows, so it never nags:**
- It is a word in the note slot under the live line: no popup, toast, sound, haptic or coach, and never color alone. The slot holds one note at a time (§16.6).
- It says nothing inside the usual range.
- It shows only when flour and water are both above 0, no pour is in progress, and 1 s has passed since the last pour ended. It hides the moment a pour starts. So adding flour before water, or water in two goes, never flashes a word on the way.
- One more moment: when the lid twist starts, the word shows for whatever is in the jar, flour only and water only included, so a dry crumb never goes in unremarked. It never slows or stops the twist.
- A tap on the word gives one plain line on what that proportion does (narrative, from the scientist's column above).
- It never blocks the lid, never counts against anything, and is never logged as a mistake.
- On the result card, a feed outside the usual range gets the same one line about what to expect. It is information, not a grade.

### 16.6 The usual-move hint

One line suggesting the usual next move, given the jar. Nothing waits for it.

| Order | Move | The hint (narrative's words, numbers from §16.3's targets) |
|---|---|---|
| 1 | Unscrew the lid | While the lid is on |
| 2 | Pour off the hooch, or stir it in | While hooch is on top and undecided |
| 3 | Pour out down to about the keep | While the starter is more than 2 g over the keep and nothing has been added |
| 4 | Add flour | While flour is more than 2 g under the recipe's total flour. A blend's hint names the first bag still short. |
| 5 | Add water | While water is more than 2 g under |
| 6 | Stir | After the last addition, if not stirred since |
| 7 | Close the lid | Otherwise |

- Moves already done are skipped. A player who has gone their own way past a target gets the next move that still makes sense, never a correction.
- It shows only after 3 s with no touch, and goes at any touch (ux). In B7 it shows all the time. There's no ring and no coach after the tour.

**The note slot holds one note at a time** (ux), in this order:
1. a physical limit (the jar is full, or only the scrape is left), for 3 s;
2. the usual-range word (§16.5), including `COUNTER_NOTE_DRY` for a crumb at the twist;
   - **Phase 8 (D-128):** then the room-to-rise note (§17.4);
3. the routine note, when the counter opens (§2.2);
4. "Last time: 1 : 2 : 2", until anything changes, so "Do it for me" always says what it will do;
5. the usual next move (this section).

### 16.7 The commit (the lid goes on)

| What was done | Result |
|---|---|
| Flour went in | **A feed.** One `FeedAction` at `grid(now)` (ADR-018): `kept_g` is the starter from before the feed that is still in the jar, `flour_g` holds each bag's grams in the jar, plus `water_g` and the hooch choice (§16.2). The action carries the draft's exact grams. The scale, the live line and the journal show whole grams (tech-architect; this ends D-109's and D-113's rounding rules). Applied as any feed: timing class (§2.4), maturity gain, journal line (§16.11), the result card with the forecast, and an update to "the last feed". |
| Starter poured out, water added or a stir, but no flour | **Not a feed: an "adjust".** No result card: its journal line shows as a toast, and the info line's weight changes at the settle, as for a feed (ux). A tap on the status still gives the forecast (§1). The lid applies the same `FeedAction` with no flour. The sim gives it feed strength q = 0 (§16.12, S2 and S4): the poured-out starter is gone, so `mass_g` goes down with concentrations unchanged. Any water dilutes the culture and makes it runnier. A stir degasses it, and it re-rises (the scientist: a real stir-down). Nothing resets, and no `PlayerHistory` feed rule runs: no timing class, no maturity gain, no `mold_risk` cut, no trait bucket, no routine-note gap, and "the last feed" stays. State-driven events read the sim as always. The journal gets an entry of its own kind, `adjust` (canonical in D-116), not `feed`, so the memorial's feed count stays right (§16.11). The tour's B7 stays open. No new action id (tech-architect). |
| Nothing changed, not even a stir | Nothing applies, and the feed's ending is the canceled one. |
| A tiny amount of flour (1 g into 150 g) | **A feed for every rule**: timing class, `fed_before_peak`'s count, the journal line and "the last feed". That's honest, because it was fed and stirred and its rise restarts. The sim scales its resets by q, so it does almost nothing for `mold_risk` or maturity. One guard: the trait and achievement counts that claim a recovery (`comeback` and `rescued` for `resilient`, and `rescuer`) count only feeds at full strength (q = 1, from about 1:0.33 up), so a pinch can't collect them. |

### 16.8 The result card

As for any feed: the forecast for the committed grams (§6), or `FEED_FIT_FRIDGE` in the fridge. One addition for 6D, the timing comparison (§16.9, E2; accepted in D-116):

| Rule | Value |
|---|---|
| When | Only when this feed differs from the last one by progression §5's change rule. Not on the first feed ever, not in the fridge (no forecast), and not for a crumb (no peak). |
| What it compares | This feed's forecast peak against "feeding like last time": what "Do it for me" would have applied (§16.3, with its clamps), from the same state at the commit and with the same random draw (`feed_u`, spec §17). So the difference is the recipe alone, never the ±0.5 h jitter. |
| Δ | This feed's peak minus last time's, in hours. |
| Under 0.5 h either way | `FEED_COMPARE_SAME`. |
| 0.5 h or more | Round half away from zero, so it's at least 1, and use `FEED_COMPARE_LATER` or `_SOONER` with `{hours}`. |
| Why 0.5 h | Narrative's starting numbers, accepted. At 1:1:1 and 22 °C a whole wheat starter peaks 0.6 to 0.8 h before a white one (spec V5 and §5: 5.5 to 5.7 h against 6.3 h), and the player should see that as "about 1 h sooner". A 1 h threshold would call it "about the same", hiding the very change the flour lesson describes. |
| Cost | One extra forecast after the props leave, off the commit frame (D-116). |

### 16.9 Experimentation as play

The game reflects an experiment back to the player through real consequences, never scores. Each item below is small, and none adds a system.

| # | What | Cost | When |
|---|---|---|---|
| E1 | The journal line records the ratio, hydration and flours of every feed, blends included (§16.11). | Copy only. The facts are already saved (`journal_facts()`). | **6D, required** |
| E2 | When this feed differs from the last one (by the change rule in progression §5), the result card adds one line comparing the timing: "About 3 h later than feeding like last time." Both forecasts come from the same state at the commit, so the difference is the recipe alone. | One extra forecast after the props leave, off the commit frame, none while pouring. | **6D, accepted (D-116).** The rule is in §16.8. |
| E3 | The journal's peak line says how long after the feed it peaked: "Peaked 9 h after feeding, more than doubled." | One placeholder. `since_feed_s` at the peak is known. | **6D, optional** |
| E4 | The usual-range word's tap line and the result card's "what to expect" line (§16.5) teach why a stiff, runny, small or big feed behaves as it does. | Copy only | **6D, required** (part of §16.5) |
| E5 | A "recipes" page in the journal: each recipe the player has used (ratio band × hydration band × flours), how often, and its typical peak hours and height. Derived from journal entries. | A journal view | Later (P1) |
| E6 | Stiff and runny visible in the jar: a lumpier, taller dome, or a flatter, glossier surface with more hooch. art-director checks whether `VisualMapper`'s `lumps`, `sheen` and `dome` already read at 60% and 125%. | Art check | Later, unless art finds it already reads |

**Not doing:** recipe grades, a "best recipe", goals or quests about ratios, or anything that counts experiments.

### 16.10 Overflow (recommendation)

> **Phase 8 (D-128, §17.4):** the user asked to pour up to the jar's edge. This section is replaced by a pour limit at the brim and a real spill with no health effect, agreed with the scientist (sci-p8). It stays below as the record of the 6D call.

**Recommend: no overflow mechanic. Capacity stays at 200 g, framed as "as much as the jar holds with room to rise".**
- No feed can pass the rim at its peak. At 0.2 mm per gram, 200 g fills about 40 mm. Even the sim's `RISE_MAX` of 3.0× reaches about 120 mm, under the 125 mm liner top (the shoulder starts at 129 mm). The tallest swept feed reaches about 116 mm (spec §21.4).
- It's honest. Bakers size the jar so the starter can double or triple without spilling, so the cap is real practice. The copy says why.
- A spill would mean starter down the glass, mass lost and a clean-up chore. That's a punishment for experimenting, which D-115 rules out, and it needs new art, a new sim path and a new mold surface. Mold is the only loss (D-025).
- Rejected: filling past 200 g with the view clamping the rise. That breaks hard rule 2.

The scientist confirms this (§16.12, S5). King Arthur's advice is a container that holds about three times the starter's volume. A real overflow under a loose lid climbs out, lifts the lid and runs down the jar, and the dried mess is where mold starts. That's one more reason not to model it.

### 16.11 Journal lines

Every feed uses one line format, so `FeedAmounts.matches_any()` and the `_GRAMS` keys retire. The facts are already saved in `journal_facts()`, so there is no save change.

| Case | Facts, in priority order | Example (narrative writes the words) |
|---|---|---|
| A feed, one flour | ratio, hydration (the jar's, §16.4), flour, grams kept | "Fed 1:2:2 at 100% water, white bread. Kept 30 g." |
| A feed, a blend | ratio, hydration, the flours with their shares (§16.4), grams kept | "Fed 1:2.5:2.5 at 100% water, 70% white, 30% rye. Kept 20 g." |
| Fed at its peak | as above, with the at-peak opening | "Fed at its peak. 1:5:5 at 60% water, whole wheat." |
| Rescue | unchanged (`JOURNAL_LOG_FEED_RESCUE`) | |
| Not fed, an adjust (§16.7) | grams poured out, grams of water added, whether it was stirred | "Poured out 40 g." / "Added 20 g water." / "Stirred it down." / any combination. No flour went in, so it isn't called a feed. A journal kind of its own (`adjust`). |

- The ratio uses §16.4's rounding without spaces ("1:0.5:0.5", "1:19:20"), so every feed fits, edge feeds included.
- **New keys, not reworded ones.** Saved entries keep their key and arguments, so old `JOURNAL_LOG_FEED`, `_AT_PEAK` and `_GRAMS` entries must still render. The 6D lines use new keys, `JOURNAL_LOG_FEED_FREE` and `JOURNAL_LOG_FEED_FREE_AT_PEAK` (game-copy), with `{ratio}`, `{pct}` (the jar's hydration after the feed, §16.4), `{flours}` and `{keep_g}`. The old keys stay in the catalog (narrative and tech-architect).
- Hooch handling stays in the entry's data (`had_hooch`, `hooch_choice`), not in the line.

### 16.12 Open with the scientist and tech-architect

| # | Question | My proposal |
|---|---|---|
| S1 | The hydration band for the usual-range word | **Settled:** 60 to 125%, inclusive, on the jar's hydration (sci-6d). |
| S2 | A pinch of flour. Today any feed cuts `mold_risk` to 30% and resets `starved_h`, so 150 g kept + 2 g flour would be a near-free mold reset (the scientist's own 6C finding). | **Settled (spec v1.3 §22.3):** a feed strength q = clamp(fresh flour share ÷ 0.40, 0, 1), where the fresh share is flour ÷ (kept flour + flour). q is 1 from about 1:0.33 up, so every normal feed is unchanged and L-9 and L-11 hold. q scales the `starved_h` reset, the mold cut (× 0.3 at q = 1), the maturity credit and the after-feed markers. 150 g + 2 g gives q 0.065: mold × 0.95. A pinch still lowers `mold_risk` a little, so L-9 holds literally. |
| S3 | Hydration outside the sim's 40 to 200% domain (flour with no water, water with no flour) | **Settled (spec v1.3 §22.4, §22.5):** no clamp. A dry end (a crumb, `dormant` with cause `dry`, under about 30%) and a wet end (over 200%) (§16.5). The `dry` cause is canonical (D-116). **Revival settled:** a crumb starves like an unfed starter and comes back in 1 to 2 feeds (BT-32). |
| S4 | No flour at the commit (§16.7) | **Settled:** an "adjust": the same `FeedAction` and the same feed function at q = 0, so there's one code path, no new action id and no cliff between 0 g and 0.1 g of flour (the scientist and tech-architect). A stir alone counts as an adjust (a stir-down). Pouring out lowers the mass and leaves concentrations unchanged. Water dilutes yeast, LAB and acid by kept ÷ total, leaves food per gram of flour unchanged, raises hydration, and resets the rise (stirred in). No `starved_h`, mold, maturity, clock or random-draw change. A hungry starter stays hungry, and a fed one re-rises a little lower. The journal entry is its own kind, `adjust` (§16.7). |
| S5 | Overflow (§16.10) | **Settled (sci-6d):** 200 g, no overflow mechanic. `RISE_MAX` 3.0 is clamped every step. The tallest 6D feed at 200 g is 2.89× (2 + 132 + 66 g at 50%), 116 mm. Blends rise less, and the dry end only lowers the rise. |
| S6 | Blends | **Settled (sci-6d):** the flour-weighted average (spec §4), with what carries over weighted by the kept flour. At 1:1:1 the old flour falls to 1/3, 1/9 and 1/27 over three feeds. Copy may say "rye or whole grain in the mix makes it quicker and sourer", with no numbers. Copy must never claim a little rye has an outsized effect (folklore), or that the starter "adapted to" or "learned" a flour: the sim follows the flour share, while real microbial communities shift over days and weeks, which the sim doesn't model. Rye's cracked top needs rye at half the flour or more (art). |

### 16.13 The tour (B7)

| Rule | Value |
|---|---|
| B7 | The free counter, with the usual-move hint on and narrated one move at a time (narrative's do-coaches follow §16.6's order), with the first-feed numbers: keep about 50 g, 50 g flour, 50 g water. "Do it for me" is always visible, so tapping straight through is fine. No order is enforced, and a coach follows whatever the player does next. |
| Done | B7 ends when a feed commits (flour went in). A lid closed with no flour leaves the coach on "add flour". "Skip tour" stays at every beat. |
| Length | About the same as 6C's B7, so the 8-minute target stays (D-093). |
| Skip path | The counter with the hint and no tour coaches. The first counter visit outside the tour shows one read coach, `COUNTER_COACH_FIRST`, dismissed by any touch (ux §25.10, narrative §8.2, D-119). |

### 16.14 Leniency and safety check

- Mold is still the only loss (D-025). No proportion can cause a loss: the worst feed only changes timing and strength, and every real feed lowers `mold_risk` (L-9, with S2's scaling for a pinch).
- A busy player loses nothing. "Do it for me" is still 2 taps from the main screen, and it repeats their own recipe.
- A feed cut short changes nothing (§15.5).
- No dead ends (L-11). A flour-only crumb is `dormant` (cause `dry`), and its corrective action is a feed with water. It starves like an unfed starter, inside every leniency floor: `unhealthy` from 102.6 h (L-4's floor is 96 h), `moldy` at 208.7 h (8.7 d; L-5's floor is 7 d), 106 h between them (L-6's floor is 72 h). An unfed 1:1:1 molds at 213.1 h, so the crumb is about 4 h quicker. A water-only soup is fixed by the next feed. The status pill and the usual-range word (`COUNTER_NOTE_DRY` at the twist) name both, so neither is a silent trap.
- Overfilling and pouring the starter away entirely are impossible by physics, not by a rule the player has to learn.
- §15.9's safety rules stand: no tasting and no licking the spoon, and a moldy starter is never fed or partly kept.

**What the player learns:** a feed is a proportion. More fresh flour for the same starter peaks later. Less water makes it stiffer and taller with less hooch. Rye or whole grain in the mix makes it quicker and sourer. The game shows each of these in the jar and in the journal, and never tells the player they did it wrong.

## 17. Phase 8: Share and refresh (accepted, D-128)

**Status: accepted (D-128, 2026-12-22), built in waves 0 to 3 on `phase-8-share-refresh`.** The user answered the choices in game-design §12.5, and the director settled the cross-doc items since (architecture §18's table). Where §17 replaces a current rule, that rule is marked "Phase 8 (D-128)". The rules below were agreed in messages on 2026-12-22 with ux-p7 (UX), arch-p8 (architecture), art-p8 (art) and sci-p8 (science). The new ids `share_nudge`, `rose_over_top` and `retired` are accepted (P8-OD-1). Spec §23 is v1.4, accepted, and its V38 table is measured with `sim.py` (spec §23.5).

### 17.1 The user's list, and where each answer lives

| The user asked | The gameplay answer | Here | Owners of the rest |
|---|---|---|---|
| Share the starter's state and age at any time, with a daily nudge that can be switched off | A share card made from the game's own jar, a Share button beside Settings on the main screen (hidden only on the empty jar), and at most one share nudge a day | §17.2, §17.3 | ux-p7: layout and placement. arch-p8: the OS share sheet and the notifier. art-p8: the render. |
| Keep pouring past 200 g, up to the jar's edge | The pour limit becomes the brim. A brim-full starter really spills when it rises. | §17.4 | sci-p8: physics. art-p8: volume and the spill look. arch-p8: the clamp. |
| Discard all and start over | "Start a new starter", separate from Erase all data | §17.5 | ux-p7: the flow. arch-p8: the action. |
| Turn the jar 360° on the table at any time | The jar itself spins, without limit, and the turn is never saved | §17.6 | ux-p7: the gesture. art-p8: seams. |
| Pours drawn as a line, flat bubbles, pale colors, a UI rework, names or icons on the jars, the system font size | No gameplay rule changes. Two constraints: every label names the canonical flour (`white_bread`, `whole_wheat`, `rye`, `spelt`) or water with an icon and a word, never color alone (rule 7). A visual rework keeps every status as an icon plus a word. | game-design §12 | art-p8, ux-p7 |

### 17.2 The share card

**What it shows** (ux-p7 lays it out in ux-design §26):

| Slot | Content | Source |
|---|---|---|
| Picture | The game's own jar at its current state, with the lid on, at the player's current turn (§17.6). **Settled (P8-OD-8):** it's drawn on art's fixed card rig, in its own `World3D` on a plain backdrop with the card's own lights (art §25.4, architecture §18.2). It doesn't take the place's light. It shows the live state only, never a staged look such as a posed `at_peak` (rule 2). Rendered offscreen once at the card's size. Never a camera photo (the user's call). | `ShareCardData.visuals`, a copy of `VisualMapper.from_state()` for the same state as the words (rule 2) |
| Name | The starter's name | The save |
| Age, big | "Day N": the info line's count (D-090: local calendar days, and Day 1 is the adoption day) | `born_unix` |
| Since | "since {short date}", the adoption day | `born_unix` |
| Stage | One word under the name: Young, Steady or Mature. **The `seasoned` stage shows "Mature" on the card** (director's ruling): "Seasoned" is a game label (progression §2), and the science doc calls "seasoned" starters folklore (`sourdough-science.md` §7 and §10). The stage id stays `seasoned` in the sim, the journal and its stage toast. | `SimConstants.maturity_stage()` |
| Status | The status pill's own icon and word, live | §1 |
| Tile: Tallest rise | "2.4×", the highest rise this starter has reached, as on the memorial (`MEMORIAL_STAT_BEST`, "Tallest rise") | `PlayerHistory.best_rise`, per starter |
| Tile: Last feed | The ratio and the flour: "1:2:2 · rye", or "· blend" when 2 or more flours went in | This starter's last feed, from its own journal chapter. Never `PlayerHistory.last_feed`, which belongs to the player and carries over to a new starter. |
| Missing data | A tile with nothing to show yet (no feed or no rise in this starter's life) is left out, and the others widen (ux-p7). No placeholder. | |
| Round days | A small ribbon on Day 7, 30, 100 and 365 only, on that day (ux-p7). It counts days owned, not days played. Not on the honest card (warning signs), and never worded as "older is better" (sci-p8). Narrative writes it. | `born_unix` |
| Tile: Lives in | The place word and its °C | The info line |

**Longevity** means "Day N" with this starter in the player's care. A new starter starts again at Day 1, whether it follows a mold loss or a start over (§17.5), because `born_unix` resets at adoption. A player-level "Keeping starters since" line is GD-P8-6 (P2, not proposed now).

**Never on the card:**
- vigor, mold risk, maturity as a number, or any other hidden sim value;
- anything about the player: no device name, location or date, and no text except the starter's name;
- a URL or a call to download.

A small wordmark is allowed: "Sourdough" until a store name is set (D-128). The image goes alone, with no caption text and no link until there's a store listing, and sharing writes no journal entry for now (D-128).

**Words the card never uses** (sci-p8, SCI §14.3 to §14.5; the share lint in game-copy §16 enforces them): "safe", "healthy", "ready to bake" or "ready to eat", health or probiotic claims, pH, smell lines, "older is better", "seasoned" or "immortal". "Doubled" only when `peak_rise` ≥ 1.85, and `peak_rise` resets at every action. Age is a record of care, not a ranking: King Arthur's bakers (2024) say age doesn't make a starter better, care does. The picture and every word come from the same state.

**When sharing is offered:**

| Situation | Share | The card |
|---|---|---|
| Every state not listed below | Yes | As above |
| `unhealthy`, or the watch stage in any state (`mold_risk` ≥ `SimConstants.MOLD_WATCH`, 0.3; sci-p8) | Yes | The honest card (`ShareCardData.honest`: `RuleFacts.shows_danger` or `mold_risk` ≥ 0.3). The true pill, the HUD's own icon and word: `STATUS_UNHEALTHY_WORD`, "At risk", when `unhealthy` (director's ruling; never a card-only word). Only the warning signs the jar really shows. The stage word, the Tallest rise tile and the round-day ribbon are hidden. No badge, confetti, celebratory frame or praise. "Mature" or "ready to bake" never sits next to warning signs (progression §4.1). Allowed, not locked: the user's answer to game-design §12.5, choice 3 (D-128). |
| `moldy` | **No.** The button shows dimmed with the lock, and a tap gives the reason toast (`SHARE_REASON_MOLD`), like Feed. | Nothing ever renders a moldy jar to an image (rule 5). |
| The empty jar | No. **The Share button is hidden** (settled, P8-OD-10): there's no starter to show, and "Start again" is already on the main screen. No lock and no reason toast. | |
| During the tour, before naming, or at the counter during a feed | No entry | |
| An `attention` sheet is waiting | The sheet comes first. The share preview never opens over it. | |

**Where it lives:** the Share button in the top plate, left of ⚙ (D-128, ux §26.4), one tap to the preview. It shows in every state except the empty jar, where it's hidden. The nudge opens the preview directly.
- The share sheet is the phone's own, so the game itself sends nothing (rule 6).
- The privacy page needs a line in the same commit, because `PRIVACY_BODY_3` says nothing is sent. Now the player can send a picture they chose through the phone's share sheet.
- Saving to Photos needs the photo-library-add usage string (arch-p8).

**What the player learns:** nothing new, on purpose. The card is a keepsake and a reason to look at the jar. It must never become a scoreboard: no share counts, and nothing is rewarded or unlocked by sharing (progression §9).

### 17.3 The daily share reminder

The intent is a gentle invitation, never a chore. The user asked for it daily, and able to be switched off.

| Rule | Value |
|---|---|
| Kind | A second local notification kind, `share_nudge` (accepted, P8-OD-1), beside the warning alert (D-057). It uses the same model:<br>- at most 1 pending of each kind;<br>- planned when the app goes to the background;<br>- canceled at launch and on resume;<br>- never a repeating OS notification. |
| Default | **Off until the player says yes.** The stored intent starts on (`share_reminder` true), but no nudge is ever planned until both of these hold:<br>- the player has answered the share offer card, or changed the toggle in Settings (`share_offer_seen`);<br>- iOS permission is granted.<br>So a new player gets no share nudge until they say yes. A player who allowed notifications for the warning alert gets none before that answer either.<br>**The Settings toggle shows on only when nudges are planned** (the coordinator's final ruling, 2026-12-23; ux §26.5, T3b): the stored intent is on, the offer is answered (`share_offer_seen`), and iOS has allowed notifications. Otherwise:<br>- Before the offer is answered: off, even if iOS already allowed the warning alert.<br>- Turning it on in Settings counts as answering the offer. It sets `share_offer_seen`, and asks iOS if iOS hasn't been asked yet, so the offer card never comes after that.<br>- iOS said no: off and disabled, with the warning alert's denied note. |
| The offer card | ux §26.5's card, in the style of ux §21.10, once per player. It rises at an idle main screen after the first completed share, or from Day 3 if the player has never shared. Never in the tour, before naming, while `moldy` or on the empty jar, never in the same run of the app as the warning alert's offer (the warning wins), and only while iOS can still say yes (not asked, or allowed). "Turn on reminder" turns it on and asks iOS if it hasn't been asked. "Not now" turns it off. Either answer sets `share_offer_seen`.<br>**Settings counts as an answer (director's ruling):** changing the reminder toggle in Settings also sets `share_offer_seen`. The card never shows after that (ux §26.5), so without this a player who turned the reminder on in Settings would never get a nudge. |
| Permission | Asked in context only: on the offer card's "Turn on reminder", or when the player turns the Settings toggle on, and only if iOS hasn't been asked yet (D-134). Never at launch or in the tour, and never again after a no: the toggle then shows off and disabled, with the warning alert's denied note. One iOS permission covers both kinds, and the share ask never turns the warning alert on (D-025). |
| Time | The player's time: 18:00 by default, from 08:00 to 21:30 in 30 min steps (Settings, ux). So it never falls in quiet hours (22:00 to 08:00). |
| Which day | The first of the next two fire times (today's and tomorrow's, or tomorrow's and the next day's once today's has passed) that passes every skip below. If both are skipped, none is planned until the next backgrounding. A share less than 20 h before the time skips that day. |
| Skipped days | The forward run decides, and it's exact, because nothing changes while the app is closed (the warning alert already relies on this, `Notifier.plan`). A day is skipped when, at the fire time:<br>- the card would be honest (§17.2): `RuleFacts.shows_danger` (`unhealthy` or `moldy`), or `mold_risk` ≥ `SimConstants.MOLD_WATCH` (0.3) in any state. So a nudge never invites a share of a starter with warning signs, the watch stage included (director's ruling, on top of D-128's skips);<br>- it's in the `fridge`;<br>- the jar is empty, the game is in its first run, or the starter isn't named yet;<br>- the warning alert is planned for the same local day. At most 1 game notification per local day, and the warning wins;<br>- it falls in the backoff pause.<br>A skipped day moves the nudge to the next fire time in the window. |
| Absent player | It's planned only at backgrounding. So a player who stops opening the app gets 1 share nudge, then nothing, however long they stay away. |
| Backoff | After 3 nudges delivered with no share between them, it pauses 7 days from the third. Any share resets the count. "Delivered" means the planned time passed before the next launch or resume (`share_planned_unix`, arch-p8). |
| Copy (narrative, game-copy §15.1) | The title names the starter and its Day. One body, picked when the nudge is planned, from the forward run at the fire time, in this order (director's ruling):<br>1. On Day 7, 30, 100 and 365 (the fire time's local day), the round-day line (`NOTIF_SHARE_BODY_ROUND_DAY`).<br>2. Else, when the run puts `near_peak` or `at_peak` at the fire time, the at-peak line (`_AT_PEAK`).<br>3. Else the plain line (`_PLAIN`).<br>So the plan's `variant` takes three values: `round_day`, `at_peak` and `plain`. A round day never meets warning signs, because those days are skipped. Never hunger, guilt, "don't forget", streaks or counts. |
| Tap | Opens the share preview once the main screen is idle (after the launch cover on a cold start). If the return flow, an `attention` event, the tour, naming, a card or a sheet comes first, it runs and the preview is dropped, not queued (ux §26.5). §17.2's locks apply as always, for example after a clock change. |
| Settings fields (arch-p8) | `share_reminder` (bool, true), `share_time_min` (1080), `share_offer_seen`, `last_share_unix`, `share_unanswered`, `share_pause_until_unix`, `share_planned_unix`. They live in the settings file, not the starter save. Erase all data resets them, and a start over keeps them. |
| "Shared" means | A completed share: the plugin reports `share_finished(true)` (architecture §18.2), which Save Image and Copy also return. Only that sets `last_share_unix` and resets the backoff. A sheet closed without a pick isn't a share. |

**The budget for both kinds together:**
- at most 1 game notification per local day, and never in quiet hours;
- at most 2 pending, 1 of each kind;
- a player who never shares gets 3 nudges, a 7-day pause, then 3 more: at most 9 in 30 days;
- a player who stops opening the app gets 1.

**Why it's this careful:** iOS permission is per app. If the share nudge annoys someone, they switch off all notifications, and they lose the warning alert, the safety net for long absences (D-025, OD-1). So the share nudge has to be the easiest notification to keep.

### 17.4 Fill to the brim, and the spill

**The pour limit.** The user's call: a pour stops only when the jar is full to its top edge, not at the band.

| Constant | Value | Source |
|---|---|---|
| `BRIM_ML` | 723 ml | art-p8, measured in `jar_v0.glb`: inner floor at 8 mm, brim at 170 mm |
| `PASTE_G_PER_ML` | 1.074 g/ml. That's the game's one level conversion (0.2 mm per g in the 38.5 mm radius). | art-p8 and sci-p8. It's a known simplification, inside the sourced bounds: King Arthur's charts give about 1.00 to 1.06 for a bubbly starter, and an air-free paste is about 1.19 (sci-p8, `sourdough-science.md`). |
| `BRIM_G` | 776.5 g, written as its own literal to avoid float noise | sci-p8 |
| The scrape | 5 g, unchanged | sci-p8 |

`BRIM_G` replaces `JAR_CAPACITY_G` (200 g) everywhere it limits a pour today: `JarDraft.room_g()` (the space left in the jar; the design round called it `space_left()`), `FeedLimits.check()` and the repeat recipe in `GameSession` (architecture §18.5).
- One number holds for every mix, so the drawn level meets the brim exactly when the pour stops.
- The stop moment is ux-p7's. It keeps D-123's ease over the last grams, and the pour rate ramps up in 3 steps (10, 30, then 60 g/s), so filling the jar takes about 15 s of holding instead of 26 s.
- "Do it for me" clamps to the brim too.
- The first feed (50 g kept, 50 g white flour, 50 g water) doesn't change.

**The spill, in the pure sim** (spec §23.2, v1.4, accepted in D-128):
- The starter can never stand taller than the brim. In closed form: `jar_g = min(mass_g, BRIM_G ÷ peak_rise)` and `spilled_g = mass_g − jar_g`. In code they're `Sim.jar_g()` and `Sim.overflow_g()`; this doc says `spilled_g`. This works because mass only falls between actions, and `peak_rise` is the highest rise since the last one. sci-p8 checked it against a per-step clamp at every 60 s step: equal within 1e-9.
  - **Settled (D-128, architecture §18.5):** derived, not stored. No new save field and no migration.
  - D-091's "no drift" holds for the stored `mass_g`. The shown weight reads `jar_g`, so between actions it changes only by a spill.
- What climbs past the brim leaves with the jar's own composition, like a pour-out from the top, so the concentrations and `rise` don't change.
- After the fall, the jar holds about BRIM ÷ peak_rise. Spec V38 (`sim.py` v1.4, `MATURE`, 22 °C, feed_u 0.5):

  | Feed | What spills |
  |---|---|
  | Brim-full 1:1:1 | It starts in the first minute. 101 g has gone at 1 h and 333 g at 4 h. It ends with 357 g left (46%) and 420 g spilled. |
  | 50 + 100 + 100 g | Never spills (it peaks at 2.35×) |
  | 50 + 250 + 250 g | Spills from 5.4 h, 237 g in all |

  The loss is marked low confidence and tuned. It's an upper bound, because some gas also escapes through the mess.
- **No health effect.** Vigor, mold risk, maturity, starvation and the state label never change because of a spill. It's not a loss in D-002's sense: the starter is fine, there's just less of it.
- **Everything that reads the jar's grams reads `jar_g`:** the info line's weight, `hooch_g`, the keep clamp, the counter's starting contents, the repeat recipe's clamp, and the band height (art). The fed grams never show after a spill.
- The forecast steps the sim, so it includes the spill for free.
- The thermal lag stays 1.5 h at every mass, as a stated simplification. sci-p8's low-confidence estimate is that a full jar really warms in about 2.4 h.
- Every existing vector passes, with V33's capacity value updated. All 31 golden traces are byte-identical. Only `manifest.json` changes, in its `spec` and `capacity_g` lines, and the director chose to regenerate it (spec §23.5).

**What the player sees** (art-p8 draws it from the sim, rule 2):

| Moment | The jar | The words |
|---|---|---|
| At the counter, above BRIM ÷ 3 (258.8 g) | | A note, "little room to rise". It shows at the usual-range word's moments (after the 1 s settle, and when the lid twist starts), never during a pour, and it never blocks. It goes in §16.6's note slot between the usual-range word and the routine note. The source is King Arthur (2024): a container large enough to hold three times the starter. Between 259 g and about 356 g a 1:1:1 still fits, so the words never say "it will overflow". |
| The result card | | `RESULT_SPILL_FORECAST`, "It may rise over the top.", only when the forecast spill is at least 5 g: `spilled_g` at the forecast's peak in its higher jitter run (1.05, §6), the run that spills more (spec V38 cases 2, 7 and 10). It's the same 5 g line as the event and the journal, so the card never warns about a spill that would only be a smear (director's ruling). |
| Rising past the brim | The column stands at the brim under the lid. Paste oozes out through the threads of the loose lid, at the gap between the skirt and the neck, and runs down the outside. The lid never lifts, pops or bulges, because the gas escapes the same way (sci-p8). | `rose_over_top`: a toast, or a line in the return summary |
| After the fall | The starter sits lower, and the streak line reaches the brim. A dried smear runs down the outside of the glass. It's starter-colored, never mold colors or fuzz (rule 5, D-026). | The journal line |
| The next commit (a feed or an adjust) | The smear is wiped off. | |

If art's budget is tight, the minimum is the column at the brim, the ooze and the streak. The smear can follow later in the phase.

art-p8's drawing (2026-12-22):
- **The level:** read from art's volume table (`assets/3d/classic_jar_fill_table.json`, the height per 5 ml), never from 0.2 mm per g above the straight body. The table puts 723 ml at the brim, so the drawn level still meets it at 776.5 g.
- **The band:** it rides the straight outer body only. For a fill above the shoulder (129 mm, about 642 g), it parks just under the shoulder.
- **The smear:** one mesh, `Overflow_Smear`, a thin shell on the outside of the glass from the neck thread to the foot, with 2 or 3 drip runs at fixed spots around the jar.
  - The runs show from the spilled grams.
  - They dry from wet cream to a paler matte beige over a few hours of sim time.
  - Never mold colors or fuzz.
  - 1 opaque draw call.

**The event** `rose_over_top` (accepted, P8-OD-1; events-catalog §4.12):
- `info` tier, trigger type `threshold_cross`.
- It fires on the first step since the last action where `spilled_g` reaches 5 g (sci-p8's tuned threshold). A few grams make only the smear, with no event and no journal line.
- Why not "once per rise cycle": a starter can rise again without a feed (§8). Spec V38, measured with `sim.py` v1.4 (§23.5):
  - Case 8: brim-full 1:1:1, 1 h at the counter, then the fridge. It peaks at 1.30 to 1.32×, and the spill keeps creeping while the jar cools, to 181 to 187 g. Its one `rose_over_top` fires 0.05 h after the feed, still at the counter. None fires in the fridge.
  - Case 9: the same jar back at the counter after 24 h in the fridge. Food is left, so it rises again to 1.72 to 1.76×, 5.2 to 5.4 h after the move, and the spill grows from 183.6 g to 328 to 333 g. No second event fires.
- Once between two actions (feed, adjust or discard), however many rises spill in between.
- It fires in catch-up too, and goes in the return summary at "other info" priority.

**The journal:**
- One line for everything that spilled since the last action, when that's 5 g or more: "About {g} g ran down the jar.", rounded to 10 g. From 5 g to under 10 g it reads "A little ran down the jar."
- It's written only at the next commit (a feed or an adjust) or a discard (mold or start over), from `spilled_g`, just before that action's own entry. `spilled_g` = `mass_g` − `jar_g` already holds the whole total at any moment, so the line is exact, second rises included (sci-p8's option A).
- Its tap line gives real practice: wipe the rim, the threads, the lid and the outside. What ran out is discard, never scooped back in.

**Forbidden words** (sci-p8): explode, burst, popped the lid, cracked, ruined, "scoop it back", and anything about tasting or using what spilled.

**What the player learns:** a jar needs room to rise, about three times the starter (King Arthur). A big fill in a small jar spills, and the mess is a chore to wipe up. They learn it by seeing it happen, not by being stopped.

**Why not the other two options:**
- Capping the rise at the brim would show a starter that never really rose (rule 2, pillar 4).
- Visual only (arch-p8's first proposal) would draw half the jar running down the glass, then a brim-full jar again, with 777 g on the weight line. arch-p8 and sci-p8 agree.

**What it replaces (D-128):** OD-16 and D-116's "no overflow, 200 g": §16.5's capacity row, §16.10, BT-27, BT-25's capacity and the capacity knob.

### 17.5 Start over

| Rule | Value |
|---|---|
| Entry | Settings, "Start a new starter", above "Erase all data" (ux-p7) |
| Hidden | During the tour, before naming, during a catch-up, and on the empty jar, where "Start again" is already on the main screen. Unreachable during a feed (`Session.start_over_row()`). |
| `moldy` | The row opens today's mold discard flow (cause `mold`) instead, so the safety copy and the mold memorial always run (rule 5). |
| Confirm | One step, a page in Settings (ux §26.7): "Keep {name}" is the primary button, and "Start a new starter" is secondary, above it, with a 500 ms guard. The copy (narrative, game-copy §3.10) says the starter is poured away and a friend's starter comes home. "What you keep": the journal with a page for {name}, everything learned and unlocked, and your settings and reminders. "What starts fresh": the starter from Day 1, and the jar back on the counter. A last line points to Erase all data for wiping everything. No guilt, and no "abandon". It may honestly say that hunger, hooch, a stay in the fridge and even `unhealthy` come back with feeding (spec V31). It never implies the old starter was unsafe: only fuzz, or pink, orange or red streaks, means discard, and that's the mold flow (sci-p8). |
| What happens | The same discard as after mold (ux §26.7's timing):<br>1. Settings closes, and the old chapter closes with a memorial page, `cause = retired` (accepted, P8-OD-1).<br>2. The jar crossfades to the clean empty jar, and the turn and place go back to the counter.<br>3. Naming opens in its restart version, with "Pick for me", then the new starter fills the jar. ux-p7 puts the new starter's story (a friend's starter, freshly fed, at its peak) on the confirm page, `START_OVER_BODY`, so there's no restart page and no "Not today": the player has just chosen to start over, and "Keep {name}" was the way out.<br>If naming is interrupted (the app closes), the save holds the empty jar and the main screen offers "Start again", as after mold. No dead end. |
| The new starter | Always a friend's starter, freshly fed (preset `restart`): it arrives as 150 g at its peak, `at_peak`, maturity 0.2, at the counter, Day 1. Not "a spoonful": the weight line shows 150 g, which no spoonful weighs (narrative's fix, game-copy §3.10).<br>`restart_preset()` counts only `mold` memorials, so M.'s spare stays the rescue after a first loss (§8.2).<br>Why not M.'s spare: that's a cold rescue framed as help after a loss, and a chosen fresh start should be ready to feed. |
| The `retired` memorial | The same stats: days together, feeds, peaks, best rise and trait. There's no "unfed" line (`MEMORIAL_CAUSE_UNFED`) and no mourning. Narrative writes a farewell. `cause` is optional on load, and defaults to `mold`. |
| Reset | Exactly what a mold restart resets:<br>- the starter: a new id and name, Day 1, maturity 0.2, stage lines and trait reveal;<br>- its history (`PlayerHistory.reset_for_new_starter()`): feeds, peaks, best rise, early feeds, and the routine and fridge marks;<br>- the place, back to the counter;<br>- the old starter's waiting events, and the pending notifications, which are planned again. |
| Kept | - The journal, with the old chapter closed<br>- memorials<br>- unlocks and lessons<br>- `last_feed`, the player's recipe, so "Do it for me" repeats it<br>- the 14-day trait ring, which belongs to the player (D-064)<br>- achievements<br>- settings<br>- tour and coach flags<br>- notification decisions and the share reminder's state<br>- training-wheel fades |
| Erase all data | Unchanged (D-062). It's still the way to wipe everything, back to M.'s note. |
| Real practice | Throw out all of it and wash the jar. Day N goes back to Day 1, and no sim value carries over to the new starter (sci-p8). A gifted starter is fed like unfed storage starter, and it's ready once it reliably doubles within about 8 h (King Arthur 2021). That source assumes the gift arrives unfed. The `restart` preset is that first feed (50 g + 50 g + 50 g, its 150 g) done by the friend, then risen to its peak, and it passes the 8 h doubling test from the player's first feed (SCI §14.5, sci-p8docs). A starter from scratch (5 to 14 days with a false rise) would be new sim scope, and isn't proposed for Phase 8 (sci-p8's open decision). |
| Not a loss | No sim cost, no rescue framing, and nothing held against the player. It doesn't count toward the share backoff. `long_haul` (100 days with one starter) needs a starter that lives 100 days, and a start over honestly ends that count. |

**Why it's separate from Erase all data:** today, the only ways to a new starter are mold, or wiping everything, the journal and what the player has learned included. A start over keeps the player's history and skill (game-design §5: the player's skill isn't lost).

### 17.6 Turning the jar on the table

| Rule | Value |
|---|---|
| Gesture | ux-p7's: on the main screen, a horizontal drag spins the jar itself on the table, without limit and with inertia. A vertical drag tilts the camera within today's pitch limits. The kitchen stays put, because the baked wall only covers the orbit (D-023, D-036). The lift (a double tap) keeps the in-hand turn and zoom (§13). |
| Not saved | It lasts one session, and launch shows art's composed facing. A start over turns it back to 0 when the jar empties (ux §26.7). The table turn survives a lift, a put-back and a move to another place. This refines D-096's "returns to its resting turn": the resting turn is now the table turn from before the lift. |
| The sim | Untouched. A spin never makes a reading, an event, a journal line or a count. |
| The lid | A drag that starts on the lid twists it, as today (§14). With the lid on, a spin turns it with the jar. With it off, it stays where it lies. |
| Framed spots | Any view that frames a specific spot finds it at the current turn, or turns the jar to it first. That covers `mold_found`'s colony close-up (D-023: colonies are noise-placed on the surface and the glass, and the mold must be seen, rule 5; near the top it also lifts the lid as a view, §14, D-133) and `big_bubble`. Agreed with arch-p8: the jar turns to the spot during the camera's own move. The `surface` view from above and the other inspect presets look the same at any turn. |
| Inertia | It stops before any inspect, smell, feed or event camera move, and when an `attention` sheet opens. |
| The counter, during a feed | No spin. The counter keeps its own gestures. |
| The share render | Uses the current turn, so the player picks the side (§17.2). |
| Art | No seam or back side may show at any turn. Visual goldens set the turn explicitly. **art-p8 checked it in Godot at 8 turns, 45° apart (`art/previews/p8/p8_turn360.jpg`), with no seam and no back side.** The side mask wraps once (D-097), the liner tile repeats twice and tiles, and the band is a closed ring. The cap and the mold colonies sit in the jar's own space and turn with it. So framed spots must be found through the jar's current turn, as above. |
| What the player learns | Nothing new. It's for looking, and bubbles and the streak line show from every side. |

### 17.7 Balancing targets (Phase 8)

For `qa-engineer` (accepted, D-128). The numbers are from `sim.py` v1.4, spec V38 (§23.5, measured by the scientist in wave 1). The tests must rerun them in the Godot sim.

| ID | Scenario | Pass condition |
|---|---|---|
| BT-33 | The brim stop (§17.4) | Scripted gestures: adding stops at 776.5 g and nowhere earlier, and pouring out still stops at 5 g. "Do it for me" never commits more than 776.5 g. Water alone, flour alone and blends all stop at the same grams. |
| BT-34 | The spill (§17.4) | At 22 °C, the counter, `MATURE`:<br>- A brim-full 1:1:1 starts spilling within 60 min, and ends with 357 g ± 5 g in the jar and 420 g ± 5 g spilled.<br>- 50 + 100 + 100 never spills.<br>- 50 + 250 + 250 starts spilling at 5.4 h ± 0.2 h and spills 237 g ± 5 g.<br>Against a run with an unlimited brim, every state label, `vigor`, `mold_risk`, `maturity` and `starved_h` is identical at every step. |
| BT-35 | Spill readers, the event and the journal (§17.4) | The info line, `hooch_g`, the keep clamp and the counter's starting contents all read `jar_g`. `rose_over_top` fires once between two actions, when 5 g has spilled, in catch-up too, and never when under 5 g spills. One journal line for the whole total since the last action, rounded to 10 g, written just before the next commit's or discard's own entry. The fridge case (spec V38 cases 8 and 9: brim-full 1:1:1, 1 h at the counter, the fridge, then the counter after 24 h, with no feed) gives exactly one `rose_over_top`, 0.05 h after the feed, still at the counter. None fires in the fridge, and none on the second rise. The next action writes one line of about 330 g (the sim side: a second peak of 1.72 to 1.76×, 5.2 to 5.4 h after the move, and the spill growing from 183.6 g to between 328 and 333 g). The result card's "may rise over the top" line shows only for a forecast spill of 5 g or more in the higher jitter run (§17.4). The smear flag clears at the next commit (a feed or an adjust). |
| BT-36 | Existing results (§17.4) | Vectors V1 to V37 pass, with V33's capacity value updated, and V38 and V39 pass (spec §23.5 and §23.10: "Checks: 2058 run, 0 failed"; it read 1955 before V39). All 31 golden traces are byte-identical, and only `manifest.json` differs, in its `spec` and `capacity_g` lines (regenerated, spec §23.5). |
| BT-37 | The room-to-rise note (§17.4) | Shown after the settle and at the twist for 260 g and above, silent at 258 g and below. Never during a pour, and never blocks the lid. |
| BT-38 | Share locks (§17.2) | `moldy`: the button is dimmed with the lock, a tap gives the reason toast, no preview opens, and nothing renders. The empty jar: the Share button is hidden. `unhealthy`, and any state with `mold_risk` ≥ 0.3: the card shows the HUD's own pill ("At risk" for `unhealthy`), with no stage word, Tallest rise tile or round-day ribbon. A `seasoned` starter's card says "Mature". The picture comes from the card rig with no place light, for the live state. No preview opens over a waiting `attention` sheet. |
| BT-39 | The nudge plan (§17.3), as a pure function over a matrix | At most 1 pending. It fires at the set time, never from 22:00 to 08:00. Each skip rule moves the nudge to the next day:<br>- a share within 20 h;<br>- an honest-card day at the fire time by the forward run: `unhealthy` or `moldy`, or `mold_risk` ≥ 0.3 in any state;<br>- `fridge`;<br>- empty, first run or unnamed;<br>- the warning on the same local day;<br>- the offer not seen;<br>- the setting off;<br>- no permission.<br>Changing the reminder toggle in Settings before the offer card has shown sets `share_offer_seen`, so a player who turns it on there is planned like one who answered the card. The body is the round-day line on Day 7, 30, 100 and 365, else the at-peak line when the run says `near_peak` or `at_peak`, else the plain line. 3 delivered with no share leads to a 7-day pause, and a completed share resets it. |
| BT-40 | Away for 14 days (§17.3) | After one backgrounding with both kinds allowed, the device gets at most 1 share nudge and at most 1 warning alert, never on the same local day. |
| BT-41 | Start over (§17.5) | From each non-`moldy` state:<br>- a memorial with `retired`, and a new starter from `restart` (`at_peak`, 0.2, the counter, Day 1);<br>- kept: unlocks, lessons, earlier chapters, memorials, `last_feed`, the trait ring, settings and coach flags;<br>- reset: the per-starter history;<br>- `moldy` opens the mold flow (cause `mold`).<br>After retired memorials only, the first mold loss still uses `first_restart`. |
| BT-42 | Turning (§17.6), and the mold close-up near the top (§14, D-133) | A 360° spin, then a lift and a put-back, keep the turn. From 8 starting turns, `mold_found`'s close-up frames a colony. A spin changes no sim value, event, journal entry or save. Launch shows the composed facing. A moldy jar filled to 135 mm gets no lid lift, and at 150 mm and 162 mm the close-up lifts the lid with no twist, sound, `lid_changed` or gesture, then puts it back. |

### 17.8 Tuning knobs (Phase 8)

| Knob | Default | Owner |
|---|---|---|
| `BRIM_ML`, `PASTE_G_PER_ML`, `BRIM_G` | 723 ml, 1.074 g/ml, 776.5 g | art-director (volume), scientist (density) |
| The room-to-rise threshold | BRIM ÷ 3 = 258.8 g | scientist |
| Spill event and journal threshold | 5 g (tuned) | scientist |
| Spill journal rounding, and the "a little" line | 10 g, from 5 g to under 10 g | design |
| Share nudge time | 18:00. From 08:00 to 21:30, in 30 min steps | ux + design |
| Recent-share skip | 20 h | design |
| Backoff | 3 delivered, then a 7-day pause | design |
| Share offer card, never-shared fallback | The first idle main screen on Day 3 | ux + design |
| Table spin inertia | ux's call | ux |

### 17.9 Copy (narrative-designer, delivered in D-128 and wave 1)

All of it is in game-copy §3.2, §3.9, §3.10, §7.4, §11 and §15.1, events-catalog §4.12 and narrative §9.3.

- The share card labels, and the lock toast for `moldy` (the empty jar hides the button, so it has none).
- The share offer card, its buttons, and the Settings rows (the reminder on or off, and its time).
- `share_nudge` bodies: plain, at its peak, and the round days.
- The privacy line about sharing through the phone's share sheet.
- The room-to-rise note and its tap line, and the result card's "may rise over the top" line.
- `rose_over_top`, and the spill journal lines (rounded, and "a little") with the wipe-up tap line.
- Start over: the Settings row, the confirm text (`START_OVER_BODY`, with the new starter's story) and its two buttons, and the `retired` memorial cause line and farewell.
- The share card's round-day ribbon (Day 7, 30, 100, 365).
