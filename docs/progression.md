# Progression

Owner: `game-designer`. Status: Phase 1 wave A draft, 2026-11-26. §4.1 stage milestones added in Phase 5 (OD-46), 2026-12-03. Phase 6 pass, 2026-12-06: the routine hint points at the hearty amount (§2, D-090), "Day N" and calendar milestones (§4), feeding by hand is not an unlock (§3). **6D pass, 2026-12-18 (D-115):** free feeding and blends are not unlocks, and the `hydration` unlock becomes a lesson (§3). The routine note moves to the counter (§2), trait signals read free proportions (§5), `flour_tour` counts blends (§6), and the journal's feed line changes (§7). **D-116 pass, 2026-12-18:** all four flours stand on the counter from the first feed, so the flour unlocks become lessons (§3, the flour lessons), and `flour_tour` asks for each flour as a feed's main flour (§6). Both accepted in D-117, with narrative's `LESSON_*` keys (§3). **Phase 8, 2026-12-22 (accepted in D-128):** longevity, start over, and sharing as not progress, in §9. **Wave 1 docs pass, 2026-12-22:** the card shows "Mature" for `seasoned` (§2, §9.1), and the start over's new starter is a friend's starter, freshly fed (§9.2). **Phase 8 docs pass, 2026-12-23:** the place goes back to the counter on a start over (§9.2).

See [`game-design.md`](game-design.md) for intent and [`game-mechanics.md`](game-mechanics.md) for rules. "v1" means the scientist's calibrated numbers (2026-11-26, now in `starter-simulation-spec.md` §6 and §9). "TBD (sim spec)" means not yet given.

## 1. What progresses

Only two things progress:

| What | How it shows | Never |
|---|---|---|
| **The starter**: maturity, and a trait (P1) | Stronger, more reliable rises. Stage milestones. Trait wording. | A level number, a bar, XP |
| **The player**: knowledge | Unlock introductions and lessons (§3). Meaning lines fading (mechanics §4). Milestones. The journal. | Points, currency, ranks |

## 2. Maturity stages

The stage ids are proposed and wait on the director (game-design OD-7). "Seasoned" is a game label, not a biology claim: the science doc calls "seasoned" starters folklore (`sourdough-science.md` §7, §10). So the word stays inside the game (the journal's stage line and toast, the `development` inspect), and the share card, which others see, shows "Mature" for `seasoned` (director's ruling, mechanics §17.2).

| Stage | `maturity` (v1) | Day reached from 0.2, twice daily 1:2:2 (v1) | Once daily 1:5:5 (v1) | What the player sees (the sim decides how) | Introduced at this stage |
|---|---|---|---|---|---|
| `young` | below 0.33 | Day 0. The gifted starter begins at 0.2. | Day 0 | A little slower and lower for now, sometimes a `cheesy` smell (the sim doesn't vary young rises) | The P0 set |
| `steady` | 0.33 | Day 6 | Day 8 | Reliable rise and fall | Trait reveal. Lessons: rye (unless a rye feed gave it already), stiff and runny. P1: `window_sill`, `consistency` and `development` chips |
| `mature` | 0.50 | Day 16 | Day 21 | Full strength for its flour and place: maturity no longer holds the rise back (`mat_f` 1.0, spec §7). "Ready to bake". White flour at room temperature doubles (2.18× at 1:1:1, 22 °C, spec §15). A mostly-rye starter peaks at about 1.65× (spec §4) | Lesson: spelt (unless a spelt feed gave it already). P1: `proofing_box` |
| `seasoned` | 0.83 | Day 51.5 | Day 69 | Robust (game label) | P2: containers |

**Rules:**

| Rule | Value |
|---|---|
| Gain (v1, sim spec §6 and §9) | `maturity += 0.01024 × w × (1 − m)` for each feed that follows a real peak (peak at least 1.5×, vigor at least 0.6). |
| Generation weight | `w = min(2.5, log2(total / kept) / log2(3))`. A bigger dilution buys more doublings. The 2.5 cap stops 1:50:50 farming. The basis is low confidence and marked "tuned". |
| Once-daily player | A once-daily player on the matched ratio (1:5:5) reaches each stage in 1.31× to 1.34× the twice-daily time. That meets the 1.5× design target (BT-14b). |
| Mismatched routine | Once daily at 1:1:1 is hungry half of each day. It reaches `steady` on day 18 and `mature` on day 46. Keep this as a gentle lesson. The routine hint (mechanics §2.2, D-090) points the player to a bigger feed, so the slowness is always explained and never silent. From 6D it shows in the counter's hint slot when the last feed's flour ÷ kept was under 3.2. |
| Feeding by hand (6C) | Measured grams gain maturity by the same rule. The generation weight's 2.5 cap and the hand-feed bounds (mechanics §15.4) leave nothing to farm. |
| Free feeding (6D) | Still nothing to farm without the bounds. The 2.5 cap tops out at a total of 15.6 × kept, gain needs the last peak to be real (at least 1.5×, vigor at least 0.6), and a peak takes hours. A pinch of flour buys almost no generations (150 g kept + 2 g: w ≈ 0.01), and the scientist's feed strength q scales the credit down further (mechanics §16.12, S2). An `adjust` (no flour, mechanics §16.7) gains nothing. |
| Decay | Maturity **never decreases** (v1). Neglect costs time, not progress. |
| Display | A stage change is a milestone (§4.1). It shows in the `development` inspection (P1) and the journal, never as a bar. |

## 3. Unlocks

**Principle: unlocks pace information, not power.**
- **Flours are lessons, not unlocks (D-116).** All four bags stand on the counter from the first feed, so a blend works on day 0. The flour rows below say when each flour's lesson is written (see the flour lessons after the table).
- Each one arrives with a one-time narrator intro and a journal line.
- Nothing costs anything, and nothing needs grinding.
- Every P1 trigger is reachable within about 3 weeks of a matched routine: day 16 twice daily at 1:2:2, day 21 once daily at 1:5:5 (v1).
- Players who choose "I've kept a starter before" get every P0 and P1 option at once.
- Unlocks are per player: they survive a lost starter.

| Item | Kind | Tier | Trigger |
|---|---|---|---|
| `counter`, `warm_spot`, `fridge` | location | P0 | Start |
| `white_bread` | flour | P0 | Start. No lesson: B7 teaches it. |
| `height`, `bubbles`, `surface` | inspection | P0 | Start (B5 teaches `bubbles`) |
| `whole_wheat` | flour lesson | P0 (VS) | On the counter from the first feed (D-116). Lesson: the first feed with it, or the first real-time `first_peak` (day 0 to 1), whichever comes first |
| `window_sill` | location | P1 | After `first_wake` or stage `steady`, whichever comes first |
| `rye` | flour lesson | P1 | On the counter from the first feed (D-116). Lesson: the first feed with it, or stage `steady`, whichever comes first |
| Hydration presets | feed input | P1 | Stage `steady`. **6D:** the water is free from the first feed, so this gates nothing. The moment stays as a lesson: `LESSON_HYDRATION_LINE` and `_BODY` teach stiff and runny, at `steady` only (game-design OD-18). The usual-range word already explains them at the moment of pouring (mechanics §16.5). |
| `consistency`, `development` | inspection | P1 | Stage `steady` (pairs with `getting_stretchy`) |
| `spelt` | flour lesson | P1 | On the counter from the first feed (D-116). Lesson: the first feed with it, or stage `mature`, whichever comes first |
| `proofing_box` | location | P1 | Stage `mature` |
| `wide_mouth_jar` | container | P2 | Stage `mature` |
| `ceramic_crock`, `fermentation_vessel` | container | P2 | Stage `seasoned` |
| `cloth`, `tight_lid` | cover | P2, cosmetic or cut (OD-10) | Stage `steady` |
| Flour mixes, free gram steppers, no-discard | feed input | P2 | Settings ("advanced"). **6D:** blends, free amounts and keep-all are done by hand from the start, with no steppers and no setting (D-115). All four bags stand on the counter from the first feed (D-116). |
| Holding the jar, the screw lid, feeding by hand, free feeding | interaction | Phase 6 | Start. Not unlocks: they're how care is done, and B7 teaches the feed. Holding is introduced by a one-time coach after the tour (mechanics §13). |

**The flour lessons (D-116).** The bags no longer wait, but each flour still gets its moment to be explained. The lesson comes when the player first uses the flour, so a lower rye rise on day 1 is explained on day 1. A player who never tries it still meets it at the old unlock moment.

| Rule | Value |
|---|---|
| Which flours | `whole_wheat`, `rye`, `spelt`. Not `white_bread`, which B7 teaches. |
| When | Whichever comes first: (a) the first committed feed (mechanics §16.7) where that flour is at least 10% of the feed's flour, so a stray gram doesn't count; or (b) the old unlock moment in the table above. An `adjust` (no flour) never triggers one. |
| How often | Once per player. A lesson is never repeated, and it survives a lost starter, like unlocks. |
| Where | The journal only, with no toast. Written right after the feed line, in the same place and order as unlock lines today (`Unlocks.EARNED`). When (b) fires on a stage feed, it goes with that feed's other unlock lines (§4.1). |
| Skip path ("I've kept a starter before") | Marks every lesson as given, with no lines, as it opens every unlock today. They said they know starters. |
| Older saves | A flour already unlocked counts as its lesson given, so nobody gets a second line. Old entries keep their `UNLOCK_<FLOUR>_*` keys, which stay in the catalog (the same rule as the `_GRAMS` keys, D-116). narrative-designer rewords only their bodies, to drop "the feed sheet", and keeps their placeholders. |
| Data | No new save field. Whether a lesson was given is the same per-player record that unlocks use today. Only what the bag needs changes: every canonical flour is open from the start. How is T1's call. |
| Copy | narrative-designer owns it (game-copy §14.2, agreed with narrative 2026-12-18). The entry's `text_key` is `LESSON_<ID>_LINE` and its `data.body_key` is `LESSON_<ID>_BODY`, with `data.milestone` `"lesson"` and `data.lesson` `"<id>"`. This is the same shape as today's unlock lines, so T1 swaps only the prefix. One line per flour, true in both cases: the player just poured it, or never has. No "new", "unlocked", "in the pantry" or "feed sheet". The facts come from spec §4 (directions sourced, sizes tuned), with no claims that the starter adapts or learns. A small share changes the jar only a little, and a flour's character builds over a few feeds as the mix shifts. |
| Why not only (a) | A player who never experiments would never hear about rye. (b) keeps the old pacing as an invitation. |
| Why not only (b) | A day-1 rye feed would rise lower with no explanation for 6 days, which breaks pillar 2 (observe, understand, act). |

## 4. Milestones

Milestones are one-time. Each writes a journal entry. If a milestone fires at the same moment as an event, only the event shows and the milestone is journal-only (mechanics §7.3). Narrative writes the copy.

**Scope:**
- **Starter:** resets with a new starter.
- **Player:** kept forever.

The last column says what the code writes today (Phase 5, `16b68a7`). Rows marked post-MVP are not built in the MVP (D-073), because D-068 adds nothing further to the MVP journal. Their `MILESTONE_*` keys stay in the catalog, unused for now.

| id | Scope | Tier | Trigger | Written today |
|---|---|---|---|---|
| `named` | Starter | P0 | Name confirmed (B4) | Inside the Day one page (tour and skip starters only, D-070) |
| `first_feed` | Starter | P0 | First real-time feed (B7) | The Day one page (same) |
| `first_rise` | Starter | P0 | Paired with the `first_rise` event | The event's line |
| `first_peak` | Starter | Post-MVP | First real-time `at_peak`, seen or not | Post-MVP (D-068). The `whole_wheat` lesson marks it for the first starter only, unless a whole wheat feed already gave it (§3). |
| `first_double` | Starter | Post-MVP | `peak_rise` ≥ 1.85 for the first time, matching the spec's "doubled" words. Whole wheat and spelt peak at 1.91×. **D-116:** a rye-only starter fed 1:1:1 settles near 1.61× and never gets it, but 1:10:10 (1.85 to 1.86×) or 1:5:5 at 60% (1.90×) does (spec §22.6, D-117). The threshold stays: the line must be true to the jar, it's a discovery, and nothing else depends on it (maturity needs only 1.5×). | Post-MVP (D-068) |
| `first_hooch` | Starter | P0 | `hooch_forming` first fires | The event's line |
| `first_nap` | Starter | P0 | First move to `fridge` | The `off_to_nap` line (D-067) |
| `first_wake` | Starter | P0 | Paired with the `waking_up` event | The event's line |
| `comeback` | Starter | P0 | `back_to_strength` after a feed whose **pre-feed** `starved_h` was ≥ 24 | The event's line |
| `rescued` | Starter | Post-MVP | Out of `unhealthy` after a rescue feed | Post-MVP (D-068). The feed line reads as a rescue feed (`JOURNAL_LOG_FEED_RESCUE`). |
| `nose_for_it` | Player | Post-MVP | 4 distinct smell descriptors smelled | Post-MVP (D-068) |
| `stage_steady`, `stage_mature`, `stage_seasoned` | Starter | P0 | §4.1 (OD-46) | §4.1, to be built in Phase 5 (`t1-core`) |
| `one_week`, `one_month` | Starter | Post-MVP | Calendar days since `adopted_at`: days owned, not days played. If built, they use the info line's "Day N" count (mechanics §1), so `one_week` is the day the line first reads Day 8 | Post-MVP (D-068) |
| `flour_<id>` | Player | Post-MVP | First feed with each flour | Post-MVP (D-068). The flour lessons (§3) mark the first feed with a flour whenever that feed comes first. |
| `trait_revealed` | Starter | P1 | Paired with the `trait_revealed` event | The trait page |
| `memorial` | Starter | P0 | `moldy`. Closes the starter's journal chapter (game-design §5). **Phase 8 (D-128):** also a start over, with cause `retired` (§9.2). | The memorial page |

### 4.1 Stage milestones (OD-46)

Gentle markers, not achievements. One journal line per stage per starter, and a toast only at `mature` and `seasoned`. No new randomness, and no new save field: each rule is computed from the starter state, the journal and the event ledger.

**Facts the rules stand on:**
- Maturity changes only inside `Sim.feed` (spec §6).
- It never falls (spec §9).
- Every preset starts at 0.2, `young` (`StarterPresets.PRESET_MATURITY`).
- So a stage is only ever reached at a live feed. One feed gains at most 0.0256 (0.01024 × the 2.5 cap), less than any gap between thresholds, so a feed crosses at most one of them.

| Rule | Value |
|---|---|
| Stage | `SimConstants.maturity_stage(maturity)`: `steady` 0.33, `mature` 0.50, `seasoned` 0.83 (spec §9) |
| When checked | After every accepted `feed` action on a real starter, after `Sim.feed` and the derive, so the post-feed state is what counts. Never on a grid step, in catch-up, in the onboarding demo (sandboxed, EC-26) or on the empty jar. |
| **Line due** for stage S | All 3 hold: (1) the stage after the feed is S or higher; (2) this starter's journal has no `milestone` entry with `data.milestone == "stage"` and `data.stage == S`; (3) the post-feed state is not `unhealthy` or `moldy` (`RuleFacts.shows_danger`; CLAUDE.md rule 5: never "ready to bake" next to warning signs). |
| The line | `kind` `milestone`, `text_key` `MILESTONE_STAGE_<S>_TITLE`, `data` = `{milestone: "stage", stage: "<s>", body_key: "MILESTONE_STAGE_<S>_BODY"}`, `at_unix` = the feed's time, no `args`. Appended right after the feed line, so before that feed's event lines and unlock lines. When more than one line is due on one feed (older saves only), they go in stage order. |
| Once per starter | Rule (2). Milestone entries are never trimmed (`JournalEntry.append_capped`), and every entry carries `starter_id`, so the check holds over the starter's whole life. |
| **Toast**: `steady` | **None.** That feed is already told by `getting_stretchy` (unless the starter is mostly rye, D-069) and `trait_revealed`, and mechanics §7.3 says the event shows. `MILESTONE_STAGE_STEADY_TOAST` stays unused. The OD-48 count for the steady day is unchanged. |
| **Toast**: `mature`, `seasoned` | One `info` toast, `MILESTONE_STAGE_<S>_TOAST`. **Due** on a feed when all 3 hold: the stage after the feed is exactly S, the post-feed state shows no danger, and this toast hasn't been admitted for this starter (`RuleFacts.fired_for_starter`, keyed on `born_unix`). It goes through `EventScheduler.admit` like any info event, so it takes one of the day's 4 info toasts. |
| Cap full (OD-48) | The line is written anyway, and the toast waits. It's due again on the next feed, the same as `getting_stretchy`. Both copies stay true later, because maturity never falls. It stops being due once the starter reaches the next stage, which takes weeks. |
| The toast's journal | None of its own. The stage line is the record, the same one-line rule as D-067. |
| Catch-up (D-061) | Neither can fire in catch-up, because catch-up never feeds. Neither appears in a return summary. Both are action-only (`on_steps` false), so `step_registry()` leaves them out and PERF-03 is unchanged. |
| Memorial, then a new starter | Stages are per starter. The new starter starts at 0.2, so it earns all 3 lines and both toasts again, once each. The old chapter keeps its lines. Unlocks are per player, so the new starter's stage feeds write no unlock lines. |
| Older saves | A starter already past a threshold when this ships gets its missing lines on its next clean feed, dated at that feed. If it is already `mature`, it gets the `steady` and `mature` lines and only the `mature` toast. The `steady` stage never toasts, and the toast rule needs the stage to be exactly S. |
| Skip path ("I've kept a starter before") | It opens unlocks, not stages. A skip-path starter reaches each stage like any other. |

**What the player gets on each crossing feed** (journal order; toasts in brackets):

| Feed | Journal | Live toasts |
|---|---|---|
| Reaches `steady` (day 6 at twice daily 1:2:2, §2) | Feed line, then `stage_steady`, then `getting_stretchy` (not for a mostly-rye starter), then the trait page, then the unlock and lesson lines still due (first starter only): `window_sill` unless a fridge wake opened it, then the `rye` lesson unless a rye feed gave it, then hydration and the inspect line | Up to 2: [`getting_stretchy`] and [`trait_revealed`]. Unlock lines are journal-only. |
| Reaches `mature` (day 16) | Feed line, then `stage_mature`, then the `spelt` lesson (unless a spelt feed gave it) and the `proofing_box` unlock line (first starter only) | 1: [`stage_mature`] |
| Reaches `seasoned` (day 51.5) | Feed line, then `stage_seasoned` | 1: [`stage_seasoned`] |

**Copy truth** (narrative's check, agreed 2026-12-03):
- Every line must be true at a freshly fed starter of any origin (M.'s starter, M.'s spare, a friend's starter) and any flour.
- A late toast must still be true days after the crossing, on another flour or in another place.
- The `mature` lines can't say "doubles": a mostly-rye starter peaks at about 1.65× (spec §4, `NEAR` words).
- What is true at `mature`: maturity stops holding the rise back (`mat_f` reaches 1.0 at 0.50, spec §7).
- What is true at `steady`: the young `cheesy` note is gone (spec §13).
- `seasoned` is a game label with no sim effect (spec §9).

**Implementation (D-073):**
- Each toast is a feed-only `info` event rule (`on_steps` false, `background` false, D-061), with the ids `stage_mature` and `stage_seasoned`.
- `t1-core` appends them to the tie order in `rule_index.gd`.
- They get real entries in `events-catalog.md`. Their toast copy uses the key named there.
- Session writes no event line for them.

**Test cases** (sent to `qa`):

| # | Setup | Expected |
|---|---|---|
| SM-1 | Starter just under 0.33 after a real peak (`peak_rise` ≥ 1.5, vigor ≥ 0.6, not mostly rye). Feed 1:2:2 so maturity crosses 0.33. | One `stage_steady` line, right after the feed line and before the `getting_stretchy` line and the unlock lines. Raised toasts: `getting_stretchy` and `trait_revealed`. No stage toast, and the info count for the day goes up by 2, not 3. |
| SM-2 | SM-1, then 3 more feeds | No second `stage_steady` line |
| SM-3 | A feed that leaves maturity under 0.33, or a feed after a peak under 1.5× (no gain) | No stage line |
| SM-4 | Starter just under 0.50, feed crosses it | One `stage_mature` line. One raised info event whose toast reads `MILESTONE_STAGE_MATURE_TOAST`. The info count goes up by 1. No `EVENT_*` journal line for it. |
| SM-5 | SM-4 with 4 info toasts already admitted that local day | The line is written, and no toast. On the next feed after the local day rolls over, the toast is raised once, with no second line. |
| SM-6 | Mostly-rye starter (rye share ≥ 0.5) crossing 0.33, then 0.50 | The `stage_steady` line and the trait toast are there, and `getting_stretchy` isn't. At 0.50, the `stage_mature` line and toast fire as in SM-4. |
| SM-7 | 14-day catch-up and `debug_advance` from a starter at 0.329, 0.499 and 0.829 | No stage line and no stage event. No stage rule in `EventRules.step_registry()`. |
| SM-8 | Rule-level, with a forced post-feed derived state of `unhealthy` (the real sim leaves `unhealthy` at the feed, spec §15) | No line and no toast. Both come on the next clean feed. |
| SM-9 | Discard at mold, Start again, then take the new starter to `steady` and `mature` | The new chapter starts with no stage lines. It gets its own lines and its own `stage_mature` toast. The old chapter's lines are kept. No unlock lines this time. |
| SM-10 | Load a save at maturity 0.40 with no stage lines, then feed. Repeat at 0.55. | 0.40: one `steady` line, dated at that feed, and no toast. 0.55: `steady` then `mature` lines on one feed, and only the `mature` toast. |
| SM-11 | Starter just under 0.83, feed crosses it. Also a save at 0.85 with no stage lines. | Crossing: a `stage_seasoned` line and toast. The 0.85 save: 3 lines in order, only the `seasoned` toast, and the `mature` toast never fires later. |
| SM-12 | The same save and the same action list, run twice | The same lines, keys, order and times, and the same raised events |
| SM-13 | Journal filled past `BYTE_CAP` after the 3 stage lines | All 3 stage lines survive the trim |

## 5. Personality traits (P1)

Narrative owns the voice. **Traits change wording only, never the biology** (CLAUDE.md rule 2). Signals are read from the rolling 14-day ledger buckets (mechanics §7.5).

| Trait | Behavior signal over 14 days (design) | Attitude (narrative's voice; never a claim about speed or biology) |
|---|---|---|
| `energetic` | At least 50% of hours at 24 °C or above, **or** 2 or more feeds a day at 1:1:1 or 1:2:2 on at least 10 days (6D: the day's mean flour ÷ kept under 3.2) | Eager |
| `patient` | At least 50% of hours at 18 °C or below, **or** mostly once-a-day 1:5:5 (6D: flour ÷ kept at least 3.2) | Unhurried, calm |
| `resilient` | 2 or more `comeback` or `rescued` events | Unfazed. Neglect becomes character, not guilt. |
| `sensitive` | 8 or more changes of location, flour or ratio (6D: what counts as a change is below) | Notices every change |

**Rules:**

| Rule | Value |
|---|---|
| Score | Each trait scores its progress toward its signal threshold. |
| Reveal | At stage `steady`, the highest score wins. Every starter gets a trait. |
| Tie-break | Fixed order: `resilient`, `patient`, `energetic`, `sensitive`. Deterministic. |
| Drift | If another trait leads for 14 days in a row, it becomes dominant and the journal says so. At most one change per 28 days. |

**Free proportions (6D, game-design OD-20).** Hand-poured grams vary a little from feed to feed, so the signals use tolerances. Without them, nearly every feed would count as a change, and every starter would turn `sensitive`.

| Signal | Up to 6C (code today, `traits.gd`) | 6D |
|---|---|---|
| A ratio change | `ratio_text()` differs (whole parts) | Flour ÷ kept is under 2/3 or over 1.5 times the last feed's. Every step between 1:1, 1:2 and 1:5 counts, and a pour 10% off doesn't. |
| A hydration change | 5 points or more | 15 points or more (100% to 115%, or 60% to 75%) |
| A flour change | The main flour differs | The main flour differs, or any flour's share of the flour moves by 25 points or more (a 25% rye blend starting or stopping) |
| `energetic` feeds | Mean ratio at most 2.0 | The day's mean flour ÷ kept under 3.2 (`routine_big_ratio`, mechanics §11) |
| `patient` feeds | Ratio at least 5.0 | Flour ÷ kept at least 3.2 |

The 3.2 boundary is the old light-and-medium versus hearty split, shared with the routine note. A test pins the two equal (tech-architect). An `adjust` (no flour, mechanics §16.7) counts for no signal.

The trait ids follow narrative's list. New ids need the director (game-design OD-7).

## 6. Achievements (P2, small)

**Rules:**
- They're quiet: shown only on the journal's back page, with no toast pressure.
- None counts consecutive days.
- None asks for many feeds in one day.

| id | Condition |
|---|---|
| `peak_watcher` | Opened the app during `at_peak` 5 times |
| `full_nose` | Smelled every non-warning descriptor |
| `flour_tour` | Fed each of the 4 flours as a feed's main flour: at least half of that feed's flour. Any order, any days. **D-116:** with all four bags there from day 0, "at least 10% each" would finish in one four-way blend. As the main flour, each of those feeds moves the jar clearly toward that flour's own character (spec §4), which a 10% share barely does. |
| `good_timing` | 10 `on_time` feeds |
| `deep_sleeper` | Woke a starter after 14 or more days in the `fridge` |
| `rescuer` | Brought a starter back from `unhealthy` |
| `long_haul` | 100 days with one starter |

## 7. The journal: the record of progress

| Tier | Content |
|---|---|
| **P0 (minimal log)** | A chronological list of feeds (time, ratio, flour, grams; from 6D also hydration and a blend's shares, mechanics §16.11), peaks (time, `peak_rise` in words), smells (once per descriptor per cycle), milestones, return summaries and dropped events, plus the memorial page. One chapter per starter. Read-only. |
| **P1 (rich)** | A rise sketch per cycle from recorded samples, a jar snapshot at each stage milestone, a name page and a trait page. The MVP keeps only the trait page, unlock and lesson lines, Day one, the stage lines (§4.1) and memorials (D-068). |
| **P2** | Player notes, achievements on the back page, bread bakes. |

## 8. What we deliberately don't do

- No XP, levels, currency or shop.
- No streaks, daily login rewards or "don't break the chain".
- No milestones that need presence at a specific minute. `first_peak` counts unseen peaks.
- No unlocks behind grinding or behind payment.
- No loss of unlocks or knowledge when a starter is lost.
- No numbers or bars for maturity or traits on the main screen.
- No traits that change the sim, and no "bad" traits.
- No counts, rewards or streaks for sharing (Phase 8, §9.3).

## 9. Phase 8 (accepted, D-128)

The rules are in mechanics §17, and the intent and the user's answers are in game-design §12.

### 9.1 Longevity

| Rule | Value |
|---|---|
| What "longevity" means | "Day N" with this starter, the info line's count (D-090). The share card shows it big, with "since {date}" (mechanics §17.2). |
| A new starter | Day 1 again, whether it follows a mold loss or a start over, because `born_unix` resets at adoption. |
| The player's own time | Not shown now. A "Keeping starters since" line is P2 (GD-P8-6). |
| The stage on the card | Young, Steady or Mature. `seasoned` shows "Mature" (§2), so a long-kept starter is never shown off as "better" for its age. The honest card shows no stage word at all. |
| Not a streak | Days owned, not days played (§8). Sharing never adds to it, and missing a day never takes from it. |

### 9.2 Start over: what resets and what stays

It's the same split as a mold loss (game-design §5, rule 5), with a `retired` memorial instead of a `mold` one (mechanics §17.5).

| Resets with the starter | Stays with the player |
|---|---|
| Maturity (0.2), stage lines (§4.1), Day N, the trait reveal | Unlocks and flour lessons (§3) |
| Starter milestones (§4, scope "Starter") | Player milestones (§4, scope "Player") |
| Its history: feeds, peaks, best rise. The place, back to the counter | The journal, with the old chapter closed, and every memorial |
| | The 14-day trait ring (D-064), `last_feed`, achievements, settings, coach flags, the share reminder's state |

- The new starter is a friend's starter, freshly fed: 150 g at its peak, from the `restart` preset, Day 1 (mechanics §17.5).
- The `memorial` milestone (§4) also fires on a start over, with cause `retired`. The page has the same stats, a farewell instead of a loss, and no "unfed" line.
- `long_haul` (§6) still needs 100 days with one starter, so a start over honestly ends that count. Nothing else counts it.

### 9.3 Sharing is not progress

- No milestone, achievement, unlock or lesson for sharing, and no share count anywhere.
- The nudge's round-day lines (Day 7, 30, 100, 365) are copy, not milestones. They add no journal entry.

### 9.4 The journal

- **The spill line.** One for everything that spilled since the last action, written at the next feed, adjust or discard: "About {g} g ran down the jar." It's the record of the spill, with its wipe-up tap line (mechanics §17.4). It's not a milestone, and nothing counts it.
- **The `retired` memorial page.** It closes a chapter on a start over (§9.2).
