# Game design

Owner: `game-designer`. Status: Phase 1 wave A draft, 2026-11-26. **Phase 6 pass (2026-12-06):** feeding is always now, with amounts in grams (D-087, D-090), the info line (D-086), and hands-on care (D-088, D-089): §1, §2, §3 (B7), §4, §6, §7, §10 and the new §11. **6D pass (2026-12-18, D-115):** free feeding replaces the amount tiles and the guided hand feed: §1, §2, §3 (B7), §4, §7, §8, §10 (OD-14 to OD-21) and §11. Numbers checked against spec v1.3. **D-116 pass (2026-12-18):** OD-14 to OD-21 resolved (§10). All four flours from the first feed, so the flour unlocks become lessons: §3 (skip path), §4 and §7. **Phase 8 (2026-12-22, accepted in D-128):** sharing with a daily nudge, pouring to the brim, start over and turning freely: §12, with the user's answers in §12.5. **Wave 1 docs pass (2026-12-22):** the director's rulings since the design round (§12.1, §12.3 to §12.5). **Phase 8 docs pass (2026-12-23):** later restarts bring a friend's starter, freshly fed (§5), and the share nudge waits for the player's answer (§12.1).

Companion docs:
- [`game-mechanics.md`](game-mechanics.md): every rule and number.
- [`progression.md`](progression.md): maturity, milestones, unlocks, traits.

Starter numbers come from the scientist's calibrated v1 answers (2026-11-26). [`starter-simulation-spec.md`](starter-simulation-spec.md) is the final authority. Canonical ids are from [`vision.md`](vision.md).

## 1. Pitch and player fantasy

**Pitch:** a real, living starter in a beautiful jar on your phone. It rises and falls on the real clock. You learn to read it by looking and smelling, until you can glance at the jar and know what it needs.

**Fantasy:** "I'm the person who can read a starter." Feeding is not the goal. The goal is competence: predicting the peak, knowing a sour smell means hungry and not sick, and fitting a living thing into a busy life without stress.

**Two deep mechanics, not ten shallow ones:**

| Mechanic | The player decision | Why it is deep |
|---|---|---|
| **Timing** | *When* to feed, judged by reading the jar. | Feeding at or just after peak is ideal. Too early dilutes it, so the next peak comes later. Very late needs a recovery feed. Every inspection and smell feeds this decision. |
| **Scheduling** | *How much* to feed (the proportions you pour: starter kept, flour, water) and *where* to keep it, so the next peak lands when you are around. | This is how real bakers fit a starter into a life. A bigger feed for the same starter or a cooler spot slows it, and the fridge pauses it. It gives a busy adult control instead of forgiveness timers. The feed always happens now; the forecast shows the result (D-087). From 6D the proportions are free and shown as they change, so the player can experiment (D-115). |

Everything else (smell, inspect, flours, traits, journal) either feeds those two decisions or records what came of them.

## 2. Core loop at every time scale

| Scale | What the player does | What they get | Target length |
|---|---|---|---|
| **30-second check-in** | Opens the app, sees the jar, the status (icon plus word) and the info line (temperature, Day N, weight), maybe smells or inspects once, or lifts the jar for a close look (double tap), closes. | The return time-lapse if they were away, plus one glance of real progress: the rise against the band, the bubbles, the dome. | 10 to 60 s. Zero required taps. |
| **Feeding session** | 6D: Feed opens the counter. "Do it for me" repeats the last feed (2 taps). Or by hand, in any order: open the lid, pour out to what you keep, pour flour from one bag or several, pour water, stir, close. A live line shows the ratio and hydration as they change. | A tactile ritual, a recipe of the player's own, and a plain-words forecast ("Best around lunchtime"). | 20 s common, 60 to 90 s by hand. |
| **Day** | One or two feeds, one to three glances. At night, nothing. | A visible rise and fall per feed, a few journal lines, and maybe a milestone. | Under 5 min total. |
| **Week** | Settles into a rhythm. Uses the fridge for busy days. Tries a new flour or spot. | Maturity climbs (rises get stronger and more reliable), a personality trait appears, unlocks and lessons are introduced, and the journal fills. | Player-chosen. |

**Session rule:** the game never asks for more than one decision per check-in. The status, the jar and at most one prompt are all the player has to handle.

## 3. The first 15 minutes, beat by beat

These are agreed with `narrative-designer` (2026-11-26). Beat ids are theirs. Naming plays after the demo, so the play order is B1, B2, B3, B5, B6, B4, B7, B8. Narrative owns the words. The tutorial time scale is used **only** in B6. Everything else is real time.

| Beat | Time | What happens | Player learns | Mechanic introduced |
|---|---|---|---|---|
| B1 | 0:00 | A kitchen counter in warm light. The starter left by M. (the previous keeper) with a note: young but established, just mixed, in `classic_jar`. No menu. | This is alive and it's mine. | None |
| B2 | 0:20 | Prompted to drag (orbit) and pinch (zoom). | The jar rewards looking. | Camera |
| B3 | 0:50 | Smell: `wet_flour`. The card pairs the descriptor with its meaning ("just fed"). | Smell tells you where it is in its cycle. | `smell` |
| B5 | 1:20 | Inspect `bubbles`: few, small. | Bubbles mean activity. | `inspect` |
| B6 | 1:50 | "Let's watch a few hours pass." A sped-up demo of about 90 to 120 s: developing, active, near_peak, at_peak. The band shows the rise. It pauses at peak. | The shape of a cycle and what peak looks like. | Band, height |
| B4 | 3:50 | Naming moment, once it has shown it's alive (narrative). | Attachment. | Name |
| B7 | 4:30 | First real feed, at peak (the ideal timing). 6D: Feed opens the counter with nothing to pick. A coach narrates the usual moves with the first-feed numbers (keep about 50 g, add 50 g flour and 50 g water, stir, close), in any order, while the live line shows the ratio and hydration. "Do it for me" is always visible (mechanics §16.13). Real time starts. | Feed at peak. A feed is a proportion. Real gram practice. | `feed`, the counter |
| B8 | 6:00 | Handoff: "It should be at its best around lunchtime" (time-of-day words from the forecast). One line says the fridge is a pause button for busy days. The first journal entry is written. | When to come back. The fridge exists. | Forecast, `journal` |
| Free | 7:00 to 15:00 | Optional free play. `environment` is open (counter, warm_spot, fridge). No more forced steps. | Exploration. | `environment` |

**Skip path:** "I've kept a starter before" skips B2, B3, B5 and B6. It keeps B4 and the B7 feed at the counter with no tour coaches, only one read coach (`COUNTER_COACH_FIRST`, mechanics §16.13), opens every P0 and P1 option at once, and marks every flour lesson as given (see [`progression.md`](progression.md) §3).

**Length:** the tour's target is under 7 minutes. The 6C hand feed adds about a minute to B7, so the target is 8 minutes from 6C (D-093). Holding the jar is taught after the tour, not in it (mechanics §13).

**Why a gifted young starter and not day 0:**
- A real from-scratch starter takes days to become reliable, and a beginner can't tell its early false rise from real activity.
- That is a terrible first week for a game.
- Starting "young but established" gives a reliable rise on day 0 and leaves maturity room to grow (§5 of progression).
- From-scratch is P2 at most.
- I've asked the scientist to confirm a young starter has no extra mold risk (R4).

## 4. What players learn, and in what order

Each lesson is taught by something the player sees first, then names, then acts on.

| When | Lesson | Taught by |
|---|---|---|
| Day 0 | Look closely. The jar shows everything. | B2, B5 |
| Day 0 | Smell maps to the cycle. | B3. Meaning lines on the first 3 smells of each descriptor. |
| Day 0 | A cycle: rise, peak, fall. Feed at peak. | B6, B7 |
| Day 0 | The proportion sets timing: more fresh flour for the same starter peaks later. | The B7 feed, the live line's ratio, the result card's forecast |
| Days 0 to 3 | Look closer: bubbles at the side, the band, the streak line. | Holding the jar (6B), with its one-time coach |
| Day 0 on (6C, 6D) | Real feeding practice: weigh, discard to what you keep, add flour and water by weight, stir, mark the level, close loosely. | The free feed at the counter |
| Week 1 on (6D) | Proportions are yours to try: stiff or runny, small or big, blends. | The live line, the usual-range word and its tap line, the journal's feed lines (mechanics §16.9) |
| Day 1 | Peaks happen while you're away, and that's fine. | The return time-lapse and `peaked_while_away` |
| Day 1 | Sour, alcohol, acetone and hooch mean hungry, not sick. | `hooch_forming`, `first_acetone` |
| Days 1 to 3 | Fridge = pause. Warm = faster. | B8 line, `off_to_nap`, `warm_and_quick` |
| Day 0 on (D-116) | Different flours, different character. | All four bags on the counter from the first feed. Each flour's journal lesson, written at its first feed or at its old unlock moment, whichever comes first (progression §3) |
| Week 1 | Read bubbles and the dome to predict the peak. | Inspection, and the meaning lines fading out |
| Week 1 | Feeding before peak delays the next one. | `fed_before_peak` (rare) |
| Week 1 | It gets stronger with care. | Maturity stage `steady`, trait reveal |
| Week 2+ | Warning signs (musty, sluggish, dry skin) are different from hunger. | The surface inspection, and `warning_signs` if it ever happens |
| Week 2+ | Advanced levers: cool spot, proofing box. And for a player who hasn't tried them: rye, spelt, stiff and runny. | P1 unlocks, and the lessons still due. From 6D the water and all four flours are there from day 0, so `hydration`, `rye` and `spelt` are lessons, not unlocks (OD-17, OD-18, D-116). |

**Training wheels fade:** smell and inspection cards show a "what this means" line for the first 3 times each result appears. After that, the line hides behind a tap. This is the only skill progression, and it has no XP.

## 5. Loss and recovery

Mold is the only loss (D-002).

**Neglect timeline** (`counter` 22 °C, loose lid). The hungry and hooch times are v0 (at 24 °C); the rest are v1.

| Unfed for | State | What the player sees | Fix |
|---|---|---|---|
| ~12 h | `hungry` | Fallen back, sour smell | 1 feed |
| ~24 h | `hungry` + hooch | Gray liquid on top, alcohol or acetone smell | 1 feed (first peak at 98% of normal) |
| ~3 days | `dormant` | Flat, few bubbles | 1 recovering feed, normal by feed 2 to 3 |
| 3.1 days | `dormant` (watch stage) | A faint musty note listed first, thicker and darker hooch | Same |
| 4.5 days | `unhealthy` | Musty, sluggish. `warning_signs` (attention). | 1 feed leaves `unhealthy`. Normal by feed 3. |
| 8.9 days | `moldy` | Visible mold | **Loss.** Discard, memorial. |

`warm_spot` is faster: unhealthy at 3.5 days, mold at 7.1. The MVP cover is fixed at a loose lid. Mold hours are tuned for the game; real mold timing is not predictable (scientist).

**Rules:**
1. No single action causes a loss. A bad ratio, feeding too early or the wrong flour only changes timing or strength.
2. There are at least 72 h from the first attention warning to mold at the counter, and at least 48 h in the worst combination. This is a requirement on the sim; see the mechanics doc, BT-7.
3. A return to `moldy` replays the warning stages in the time-lapse and the summary, so the loss is understood rather than a surprise.
4. **The loss moment:**
   - The memorial is a journal page (narrative writes it).
   - The game says plainly to discard it, and never "scrape it off".
   - The jar is shown being emptied and washed.
   - Then the empty jar offers "Start again". The first loss frames it as M.'s spare. Later ones bring a friend's starter, freshly fed and at its peak (`RESTART_BODY_LATER`, game-copy §3.10): the `restart` preset, 150 g, maturity 0.2, at the counter, Day 1 (mechanics §8.2). Either way it's a young but established starter, with no new mechanic.
5. **What carries over:**
   - These are kept: unlocks, the journal (the old starter's chapter is closed), achievements, and the training-wheel fades. **The player's skill isn't lost.**
   - These reset: maturity, the trait and milestones that belong to that starter.
   - **Phase 8 (D-128):** a start over chosen by the player (mechanics §17.5) keeps and resets exactly the same things.

## 6. Is "real time with no catch-up help" fair to a busy adult?

**Mostly yes.** I keep D-006 (a 1:1 clock and no forgiveness timers) because real starters are already lenient and the fridge is a real pause. But four cases are unfair as the vision stands. Each fix below changes **information or tools, never the sim.**

| Unfair case | Fix | Cost |
|---|---|---|
| **Peaks are short and happen while you're at work.** Rewarding presence at peak would punish every office worker. | Never require presence. The return time-lapse replays the absence in 3 to 6 s. Glass streaks show the high-water mark. Milestones count peaks seen or unseen. | Low. The sim is pure, so sampling `VisualMapper` is cheap (asked `tech-architect` to confirm). |
| **The player can't plan around a living thing.** | Scheduling is the main mechanic: the feed amount with its forecast line, the forecast after each feed, the routine hint for once-a-day players, and the fridge introduced on day 0. | Low. It needs `forecast(state, feed)` from the sim (asked the scientist, R8). |
| **Nighttime.** | Nudges are never created in quiet hours. A twice-daily schedule with 8 h of sleep never produces a warning (BT-3). | None |
| **"Warnings the player could have seen" is false without notifications.** A player who doesn't open the app for about 9 days (about 7 at `warm_spot`) loses a starter whose warnings they never saw. With v1 this is now a rare case, a trip without using the fridge, so OD-1 is weaker than it was. I still recommend it. | **Recommend:** one opt-in local notification kind in the MVP, after the VS: "It's been a while. If you're away, that's OK." It fires once when `unhealthy` begins, outside quiet hours. On-device only, no backend (D-007's plugin). | Medium. This conflicts with the vision's "Not in MVP: push notifications". Open decision OD-1. |

**What I'd refuse even under pressure:** pausing the clock, a "rescue" token, or mold that waits for the player to look. Those break pillar 4 (honest science) and the pure sim.

## 7. P0 / P1 / P2 review

These are my verdicts on [`vision.md`](vision.md) scope. "Smallest premium" is the least we can build that still feels high quality.

### P0

| Item | Verdict | Smallest premium version | Reason |
|---|---|---|---|
| Beautiful 3D starter | **Confirm** | One jar (`classic_jar`), one starter shader, one kitchen with three spots. Rotate and zoom, with limits. | It's the whole game. Spend the art budget here. |
| Starter simulation | **Confirm** | The v1 variables. Humidity is a per-location constant, not an input. | Every sign has to come from it. |
| Feeding | **Confirm, widened by the user in 6D (D-115)** | Up to 6C: ratio presets as amounts in grams, a single flour, discard derived, then a guided hand feed within bounds. **6D:** free feeding at the counter. Any order, any proportion and any blend of the four flours (all on the counter from the first feed, D-116), with only the jar's capacity and the scrape as limits. "Do it for me" repeats the last feed (mechanics §16). | Ratio and timing are still the depth. Steppers would be numbers to manage. Pouring by hand isn't, because it's the real act and the live line shows the result. The user asked for a place to experiment, and the usual-range word keeps a hint at a good proportion without stopping anyone. |
| Temperature | **Confirm, as location** | `counter` 22, `warm_spot` 26, `fridge` 4 °C. No thermostat slider. | A slider is a number to manage. Choosing a place is a real-world decision. |
| Smell | **Confirm** | One tap, a camera nudge, a descriptor card, and a meaning line that fades. | High delight, low cost, teaches the most. |
| Inspection | **Challenge: 3 kinds in P0** | `height`, `bubbles` and `surface` in P0. `consistency` and `development` in P1. | Those three cover cycle position, activity and safety. `consistency` needs a spoon animation, and `development` overlaps the journal. |
| Offline progression | **Confirm, plus time-lapse** | Deterministic catch-up (D-013) with a time-lapse return and a summary of up to 3 lines. | The time-lapse is the main fairness tool. |
| Core UI | **Confirm** | As `ux-designer` specifies. | |
| **Events** (vision says P1) | **Promote the 6 VS events to P0** | The 6 events marked VS in mechanics §7. | The VS needs at least 5 events, and the return summary is built from them. |
| **Journal** (vision says P1) | **Promote a minimal log to P0** | A chronological list of feeds, peaks, smells, milestones and return summaries, plus the memorial page. | D-002's memorial needs it, and it fills a bottom-bar slot. A rich journal is P1. |

### P1

| Item | Verdict | Smallest premium version | Reason |
|---|---|---|---|
| Personality | **Confirm** | 4 traits that change wording only (narrative), revealed at stage `steady`. | Cheap (text) and it's the attachment hook. Never touches biology. |
| Flour types | **Confirm** | All 4. The VS ships `white_bread` and `whole_wheat` so choosing a flour means something. **6D (D-116):** all four stand on the counter from the first feed, and each gets a journal lesson instead of an unlock. | Each flour must differ in at least one thing you can see or smell. |
| Jars (containers) | **Challenge: move to P2** | Ship `classic_jar` only. | Each container is a new glass mesh, two-pass glass tuning and a starter-shader fit, for almost no gameplay. Spend the budget on making one jar perfect. |
| Hydration | **P1 presets; free from 6D** | Up to 6C: stiff, standard, loose. 6D: the water poured, with a usual range of 60 to 125% of the jar's hydration (the scientist). | Visible through consistency and the dome, but second-order. |
| Locations beyond 3 | **P1** | `window_sill` (cool, 18 °C) and `proofing_box` (dial 24 to 30 °C). | Useful scheduling levers once the basics land. |
| Cover | **Challenge: move to P2** | `loose_lid` is fixed in the MVP. | v1: cover only changes dryness. `cloth` is strictly worse, and `tight_lid` is about a day later with no sourced cost. Neither is a decision (OD-10). |

### P2

**Agree:**
- multiple starters
- bread recipes (the `stage_mature` "ready to bake" milestone sets them up)
- achievements (kept tiny; see progression)
- advanced customization: free gram steppers, flour mixes, no-discard feeding. **6D does free amounts, blends and keep-all by hand, with no steppers (D-115).**
- more environments, containers

**Add as P2 ideas:** from-scratch starter, discard recipes as journal flavor, and dried-starter backup (a real practice).

## 8. Anti-patterns we refuse

| Refused | Instead |
|---|---|
| XP, levels, currency, energy | Progress is the starter's maturity plus the player's knowledge. |
| Streaks, daily login rewards | Calendar milestones count days owned, not days played. |
| Guilt copy ("Your starter misses you") | Hunger is described as a state, never a feeling about the player. |
| A health bar or meters on the main screen | The jar, the status word and the icon, plus only the three readings a baker takes off a thermometer, a calendar and a scale (D-086). |
| Grades or stars on feeds | The next rise is the grade. A feed by hand is never "wrong". From 6D any proportion is allowed, only the jar's capacity and the scrape stop a pour, and "Do it for me" finishes any feed. |
| Target ratios, "correct" recipes, ratio quests | Numbers are an indication. One quiet usual-range word outside the usual range, silent inside it, never blocking (mechanics §16.5). |
| A dexterity test | "Do it for me" finishes any feed from wherever the player is (6D), and nothing needs precision. |
| Fear of missing out, limited-time events | Events come only from the starter's own state. |
| Share pressure: share counts, rewards or streaks (Phase 8) | Sharing is never counted for the player and unlocks nothing. The daily nudge skips days after a share and backs off when ignored (mechanics §17.3). |
| Paying or waiting to skip | Never (D-005). |
| Pausing the clock or rescue tokens | Real tools: the fridge, ratio, forecast, time-lapse. |
| Random events not grounded in the sim | Ambient flavor only when the state allows it (CLAUDE.md rule 2). |
| Interrupting the player | Nothing interrupts an open sheet. Max 1 prompt per return. |
| Gross-out or scare copy about hooch | Hooch is normal hunger, said plainly. |

## 9. Design comparisons

- **Viridi** (Ice Water Games): real-time succulents that grow, or die, while the app is closed. Reviewers call it forgiving and calm. Lesson: real-time care works for adults if neglect is slow and visible. Sources: [Steam page](https://store.steampowered.com/app/375950/Viridi/), [Twinfinite review](https://twinfinite.net/2015/08/viridi-review/), [Fast Company](https://www.fastcompany.com/3050237/viridi-a-game-about-succulents).
- **Neko Atsume** (Hit-Point): check in, see what happened while you were away, check out. Low pressure, no guilt. Lesson: the return reveal *is* the reward. That's our time-lapse. Sources: [Boing Boing](https://boingboing.net/2015/12/15/homecoming-games.html), [Daily Dot](https://dailydot.com/?p=150551).

## 10. Open decisions (for the director)

| ID | Decision | My recommendation |
|---|---|---|
| OD-1 | One opt-in local notification kind (unhealthy onset) in the MVP, after the VS. | Yes. Without it, "warnings the player could have seen" isn't true for long absences. |
| OD-2 | Promote the 6 VS events and a minimal journal from P1 to P0. | Yes |
| OD-3 | Move containers (jars) from P1 to P2. | Yes |
| OD-4 | Humidity is not a player control. | Yes |
| OD-5 | P0 inspection kinds: `height`, `bubbles`, `surface`. | Yes |
| OD-6 | P0 locations: `counter`, `warm_spot`, `fridge`. `window_sill` and `proofing_box` P1. | Yes |
| OD-7 | New ids: maturity stages `young`, `steady`, `mature`, `seasoned`. Event and milestone ids are listed in mechanics and progression (narrative owns the final event ids). | Approve the stage ids |
| OD-8 | The start: a gifted, young but established starter, not a day-0 mix. | Yes |
| OD-9 | A rubber band on the jar marks the start level after each feed. It's a real baker's trick and makes height readable without numbers. Art-director has already added `Rubber_Band` to `jar_v0.glb`, and it snaps to `VisualParams.band_height_m`. | Yes |
| OD-10 | Move `cover` (`cloth`, `tight_lid`) from P1 to P2, as cosmetic or cut. The MVP has a fixed `loose_lid`. | Yes |
| OD-11 | **Resolved with the scientist.** Maturity gain is weighted by generations per feed (sim spec §6 and §9). A once-daily player on 1:5:5 now takes 1.31× to 1.34× as long as twice daily, within the 1.5× target. A mismatched routine (once daily at 1:1:1) stays slow as a gentle lesson, explained by the feed-sheet routine hint (mechanics §2.2, kept by D-090). | No decision needed |
| OD-12 | Phase 6C: the tour's length target goes from 7 to 8 minutes, because B7 becomes the coached hand feed (mechanics §15.8). **Accepted, D-093.** | Yes. The alternative, a quick B7 and the hand feed taught later, would make the first feed the one feed that isn't hands-on. |
| OD-13 | New UI-only ids for the amount tiles: `light`, `medium`, `hearty` (mechanics §2.2). Never saved. | Approve. Accepted in D-090. **6D:** retired as UI. They stay only as test references. |
| OD-14 | 6D: "Do it for me" repeats the last feed exactly. If the jar holds less than the keep, or the feed is over capacity, it scales the whole feed and keeps the proportions. The first feed is 50 g kept, 50 g white flour, 50 g water. No one-tap feed from the main screen (mechanics §16.3). | **Accepted, D-116:** repeat the last feed with proportional clamps, and no one-tap feed from the main screen. (Mine: yes. Repeating keeps the player's own recipe, scaling keeps the timing they chose, and a one-tap feed from the main screen would throw starter away on a stray tap.) |
| OD-15 | 6D: a new journal kind, `adjust`, for the lid going on after pouring out, adding water or stirring with no flour. It is not a feed: mass leaves, water stays, nothing resets (mechanics §16.7). It is the same `FeedAction` at feed strength 0, so there's no new action id (the scientist and tech-architect). | **Accepted, D-116:** `adjust` is a canonical journal kind (vision.md), the same `FeedAction` at feed strength 0. (Mine: yes. It's honest, and it keeps the memorial's feed count true.) |
| OD-16 | 6D overflow: no overflow mechanic. Capacity stays at 200 g, "as much as the jar holds with room to rise" (mechanics §16.10). **Replaced in Phase 8 by GD-P8-3, accepted in D-128** (§12.4). | **Accepted, D-116:** no overflow, 200 g. (Mine: yes. No feed can pass the rim at its peak, and a spill would be a chore that punishes experimenting.) |
| OD-17 | 6D: do flours stay unlocks, with only unlocked bags on the counter, or do all four stand there from the first feed? | **Resolved by the user, D-116: all four from the first feed.** This overrides my recommendation to keep the unlocks. Each flour's unlock moment becomes a journal lesson, written at the first feed with that flour (at least 10% of its flour) or at the old moment, whichever comes first (progression §3). `flour_tour` now asks for each flour as a feed's main flour (progression §6). |
| OD-18 | 6D: water is free from the first feed, so the `hydration` unlock at stage `steady` gates nothing. Keep the moment as a lesson: its narrator line teaches stiff and runny instead of opening presets (progression §3). | **Accepted, D-116.** The lesson stays at `steady`. narrative-designer rewrites the line. (Mine: yes. Removing it would lose a good teaching beat.) |
| OD-19 | 6D optional: the result card compares the timing with feeding like last time, when the recipe changed (mechanics §16.9, E2). One extra forecast at the commit. | **Accepted, D-116:** the extra forecast runs after the props leave, off the commit frame. (Mine: yes. It's the cheapest way to make an experiment's result visible.) |
| OD-20 | 6D: trait signals read free proportions with tolerances, so small hand-pour differences don't count as changes (progression §5). | **Accepted, D-116:** the tolerances in progression §5. (Mine: yes. Without them, nearly every hand feed counts as a change, and every starter turns `sensitive`.) |
| OD-21 | 6D: the dry crumb (flour with little or no water, `dormant` cause `dry`) needs its own look. art-director says a matte, lumpy, floury surface is new shader work (a `VisualParams` field or mapping, T1 and T2) outside their 6D brief. Wet soup mostly fits today's look, and low fills need only a check. | **Resolved by the user, D-116: built in 6D.** art-director builds a matte, lumpy, floury look and its art §8 rows, T1 adds the `VisualMapper` mapping and T2 the shader side. The `dry` cause is canonical. (Mine: build it in 6D, because hard rule 2 says the jar must not look like a paste when the sim says crumb.) |

## 11. Phase 6: hands-on care, the design intent

The user asked for three things after playing on the iPhone: always knowing the basics, feeding that is always "now", and doing the care with their own hands. All three fit pillar 4: a player who finishes the game could keep a real starter.

| Piece | The player decision it adds | What keeps it from being a number to manage |
|---|---|---|
| The info line (6A, D-086) | None. It's reference: where it is and how warm, how long you've had it, how much there is. | Three real readings only. Status still comes from looking and smelling. |
| Amounts in grams (6A, D-087) | How much to feed, which is the same ratio decision, worded as a baker measures it. | Three tiles, one forecast line. No schedule, no target to miss. |
| Hold the jar (6B, D-089) | Where to look. | No readings, nothing scored. It makes the inspect cards' signs visible up close. |
| The screw lid (6B) | Open it to smell, look in or feed. | Leaving it off costs nothing. It's never saved. |
| Feed by hand (6C, D-088) | The exact grams, by eye and hand. | A target on every step, a one-tap assist, gentle bounds, no failure, and the 2-tap quick path stays. |
| Free feeding (6D, D-115) | The proportions and the flours, by hand, in any order. The user's words: "a place for experimentation". | Numbers are an indication, not targets: a live ratio and hydration, one quiet usual-range word, and only physical limits. "Do it for me" repeats the player's own last feed. The consequence is the next rise, shown in the jar, the forecast and the journal (mechanics §16). |

Leniency is unchanged: mold is the only loss (D-025), and normal life never ruins the starter. A hand feed cut short applies nothing. In 6D no proportion can cause a loss, and a pinch of flour must not become a free mold reset (mechanics §16.12, S2).

## 12. Phase 8: the user's requests, the design intent (accepted, D-128)

**Status: accepted (D-128, 2026-12-22).** The user answered §12.5 as recommended, and the director settled the cross-doc items since (architecture §18's table). After playing on the iPhone, the user asked for:
- sharing, with a daily nudge;
- pouring up to the jar's edge;
- a start over;
- turning the jar freely;
- a fresh look (pours, bubbles, colors, the UI, labels on the jars, the system font size).

The rules are in mechanics §17 and progression §9. They were agreed with ux-p7, arch-p8, art-p8 and sci-p8 on 2026-12-22.

### 12.1 What each one adds to play

| Piece | The player decision it adds | What keeps it honest and gentle |
|---|---|---|
| Share card (mechanics §17.2) | None. It's a keepsake: the jar as it is, its name and its Day. | The game's own render of the live state on art's card rig (rule 2). It's never offered while moldy, and an unhealthy starter is shown as it is. The card stops at "Mature", so age never reads as "better". No counts and no rewards. |
| Daily share nudge (§17.3) | When to show it off. The user's words: "just a nudge". | One a day at most, and only after the player has said yes on the offer card or in Settings, with iOS permission. It skips a day after a share, any day the card would be honest (warning signs, the watch stage included), in the fridge, or when the warning alert is due. It backs off after 3 with no share. A player who's away gets one. |
| Fill to the brim (§17.4) | How much to keep, now with a real jar's consequence. | The pour stops only at the edge, as asked. A spill costs starter but never health. A note above a third of the jar explains why before it happens. |
| Start over (§17.5) | Ending a starter by choice | It keeps the journal, the learning and the settings. A new starter is ready to feed at once. |
| Turning freely (§17.6) | Where to look | No readings, nothing saved, and the mold close-up always finds the mold. |

### 12.2 P0 / P1 / P2 for Phase 8

| Item | Verdict | Reason |
|---|---|---|
| Share card and an entry on the main screen | **P0** | The user's first request. It's cheap in sim terms: one offscreen render and the OS share sheet. |
| Daily share nudge | **P0, with the guards in §17.3** | The user asked for it. The guards are what make "daily" safe for the warning alert's permission. |
| Pour to the brim with a real spill | **P0** for the brim stop, the spill in the sim, the note and the journal line. **P1** in the phase for the dried smear, if art's budget is tight. | The user asked for the brim. The spill is what keeps the jar, the weight line and the sim telling the same story (rule 2). |
| Start over | **P1**, late in the phase ("let's add it eventually") | It reuses today's discard, memorial and restart path. Only the `retired` cause and the copy are new. |
| Turning 360° on the table | **P0** | The user's request, and a view-only change. The one gameplay rule is that framed spots must find their spot. |
| Labels or icons on the jars at the counter | **P0** (art and ux) | It's clarity, and rule 7 asks for an icon plus a word anyway. |
| Pours, bubbles, colors, a UI rework, system font size | Not mine. Gameplay-neutral. | Constraint: every status stays an icon plus a word, and the rework mustn't add meters or bars (§8). |
| "Keeping starters since" on the card (GD-P8-6) | **P2** | It's nice for long-time players, but it needs a player-level date and isn't what the user asked for. |

### 12.3 Anti-pattern check

| Risk | How the design avoids it |
|---|---|
| A daily nudge becomes a streak or guilt | No counts or streak words. It never mentions hunger. It skips days with a share, backs off after 3 ignored, and goes quiet for an absent player. |
| Age as a ranking | The card never says "Seasoned": the `seasoned` stage shows "Mature", because science calls "seasoned" starters folklore (`sourdough-science.md` §10). |
| A nudge uses the starter's health to pull the player back | It's skipped whenever the starter will be `unhealthy` or `moldy` at fire time. The warning alert is the only notification about health. |
| Sharing as a scoreboard | Nothing counts shares or unlocks anything for them (progression §9). |
| Showing unsafe starter as fine | Sharing is locked while moldy, and nothing renders a moldy jar. An unhealthy card shows the HUD's own word, "At risk" (`STATUS_UNHEALTHY_WORD`), and hides the stage word, the Tallest rise tile and the round-day ribbon (rule 5). The nudge skips those days. |
| A spill punishes experimenting (D-115) | No health effect and no loss. The pour is never stopped before the brim. A note above a third of the jar says why before it happens. |
| A start over feels like failure | No mourning copy. The new starter is ready at once, and nothing the player learned is lost. |

### 12.4 Open decisions (Phase 8)

The labels are GD-P8-n so they can't collide with other Phase 8 teammates' work. **All settled in D-128:** GD-P8-1 to GD-P8-5 and GD-P8-7 accepted as recommended, and GD-P8-6 stays P2. The new ids (`share_nudge`, `rose_over_top`, `retired`) are P8-OD-1. Since then the director ruled the details in mechanics §17.2 and §17.3: the empty jar hides the Share button (P8-OD-10), and the card's picture uses art's card rig (P8-OD-8).

| ID | Decision | My recommendation |
|---|---|---|
| GD-P8-1 | Share card: what it shows, and that it's locked while `moldy` and hidden on the empty jar, with an honest `unhealthy` card (mechanics §17.2) | Accept |
| GD-P8-2 | A second notification kind, `share_nudge` (new id). It's on by default but schedules nothing until the share offer card has been seen and permission is granted. It skips health trouble and the fridge, gives way to the warning alert, and backs off. The user's request widens D-057's one opt-in kind (§17.3). | Accept |
| GD-P8-3 | Pour to the brim (`BRIM_G` 776.5 g) with a real spill in the pure sim, no health effect, and a new `info` event, `rose_over_top` (new id). It replaces OD-16 and D-116's "no overflow, 200 g" (§17.4). | Accept. sci-p8 confirmed the physics, and arch-p8 accepted it over their visual-only first idea. |
| GD-P8-4 | Start over: a new `Memorial.cause` id, `retired`. The new starter always uses the `restart` preset, and `restart_preset()` counts only `mold` memorials (§17.5). | Accept |
| GD-P8-5 | The jar spins freely on the table, never saved, and framed spots turn the jar to them. It refines D-096's resting turn (§17.6). | Accept |
| GD-P8-6 | A player-level "Keeping starters since {date}" line on the share card | P2. Not now. |
| GD-P8-7 | The privacy page gains a line about sharing through the phone's share sheet, in the same commit as sharing (rule 6, `PRIVACY_BODY_3`). | Accept, as a requirement |

### 12.5 Choices for the user

**Answered (D-128):** the user accepted all five as recommended. The reminder is on by default with the guards, at a time the player picks. A starter with warning signs is shared with its honest status, never a moldy one. A brim-full starter really spills. "Start a new starter" takes one confirm and keeps the journal.

1. **The share nudge's default.** On for everyone, as asked, but only once the player has seen sharing offered and allowed notifications, and it backs off when ignored. Or off until the player turns it on. **Recommend: on, with the guards,** because it's what the user asked for, and the guards protect the warning alert's permission.
2. **The nudge's time.** A fixed time the player picks (18:00 by default), saying "at its peak" only when that's true, or always at the starter's own peak. **Recommend: a fixed time,** because it's predictable for a busy adult, and peaks often fall at night or at work.
3. **Sharing a starter that shows warning signs** (`unhealthy`, or the watch stage before it). Allowed with its true status, or locked like `moldy`. **Recommend: allowed and honest.** A starter that needs care is real and fixable, and sharing it is fine. A moldy one is never shared.
4. **A brim-full starter that rises.** It really spills: starter runs down the jar, there's less of it, no health effect, and the mess is wiped at the next feed. Or the spill is only drawn, or the rise is capped. **Recommend: a real spill.** It's what really happens, and the other two make the jar and its weight disagree.
5. **Start over.** A "Start a new starter" option that keeps the journal and what you've learned, beside "Erase all data", with the new starter as a friend's starter, freshly fed, at its peak. **Recommend: yes.**
