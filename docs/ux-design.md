# UX design

Owner: `ux-designer`. Status: Phase 1, wave A draft (2026-11-26). **Phase 4 pass (2026-11-27):** iOS first (D-054), no screen-reader work (D-055). Changed: §3 (sheet sizing, HUD tuck), §7, §8 (compact feed sheet), §9 (smell check), §10 (5 chips, "What it means"), §11.1 (forecast hint), §13 (5 places), §14 (journal and traits, rename, settings, onboarding, empty jar), §15, §16, §17, §18, §20. **Phase 5 pass (2026-12-03):** iOS validation on free provisioning (D-072). New §21: "Erase all data", privacy, credits and licenses, the warning alert's permission states, and the HUD height tween. Rows added to §3, §7, §15 and §17. §4 and §14.3 point to §21. Same day: the sheet's right edge in §3 (D-080), and no Sound or Volume settings (D-081). **Last updated 2026-12-05:** views into the jar lift the lid aside first, and at mold the jar stays closed (D-079, §10 and §15). No room tone: when nothing happens, the game is silent (D-082, §21.2 and §21.11). **Phase 6 pass (2026-12-06):** hands-on care (D-085 to D-092). New §22 (6A: the info line, the readings card, one-line hints, the feed sheet's amounts), §23 (6B: hold the jar, the screw lid) and §24 (6C: feed by hand). §4, §11 and §11.1 point to them. **6B exit (2026-12-06):** §23, and the mold row in §24.5, match the build and D-096, D-099, D-101 and D-104. **6D pass (2026-12-18):** the user sent 6C's guided feed back (D-115). New §25, "Free feeding": straight to the counter, any order, only physical limits, mixed flours, and manual or buttons, never both. It replaces most of §24, the feed sheet (§8.1, §8.2, §22.2) and the feed rows of §7. **D-116 (2026-12-18):** all four flours on the counter from the first feed, the dry crumb's look in 6D, the open items decided (§25.16), and B7 on the counter, agreed with narrative (§25.10, §14.4). **Phase 7 pass (2026-12-22):** polish only, no design changes. §18.1's alert row, and §22 to §25, now match the build and D-107 to D-126. §25.12 points to PERF-6D's bars (D-124, D-125). **Phase 8 design round (2026-12-22):** §26, proposals only, nothing built or decided.

This document covers the portrait, one-handed mobile experience: screens, layout, gestures, flows, motion, accessibility, the components for the Godot Theme, and the copy slots.

Inputs used:
- `docs/vision.md` and `docs/decisions.md`.
- game-designer's flow message (feed, environment, events and return).
- sourdough-scientist's state table draft v0 (precedence, cues and durations).
- The Godot 4.7.2 touch facts from the director's source review, which godot-developer confirms in the spike.

Anything marked **[assumed]** waits on a teammate or the spike.

All sizes are in **pt**: 1 UI unit = 1 iOS point = 1 Android dp (see §19).

---

## 1. Principles

1. **The jar is the screen.** The 3D jar gets at least 55% of the screen height on every iPhone and every Android phone larger than 360 × 640, at every text size. On the 360 × 640 Android profile the floor is 51% (D-043). UI floats on plates around it. Nothing sits on top of the starter.
2. **Read the jar, not a meter.** The main screen shows one status word with an icon and one plain hint. It never shows digits, bars, charts or percentages. Numbers live in the feed sheet, environment sheet and journal details.
3. **One thumb, two taps.** Frequent actions sit in the bottom thumb zone. Checking the starter takes 0 taps, and feeding like last time takes 2 (§7).
4. **One thing at a time.** At most one sheet, one card and one toast are visible. An open sheet owns the screen: the 3D view ignores touches, and events wait.
5. **Gestures are a bonus, never a requirement.** Orbit, zoom and pokes are delight. Every piece of information they reveal can also be reached with a button.
6. **Calm, then clear.** Normal hunger, hooch and sharp smells use calm tones and calm words. Only `unhealthy` and `moldy` get the warning and stop tiers, and they say plainly what to do.
7. **Teach in place.** The first time each state, smell or inspection appears, the game explains it right where it happens: the status pill explainer, a coach mark or a "show me" camera move. There is no manual.

### Anti-patterns we avoid

| Never | Instead |
|---|---|
| Meters, gauges, percentages or countdown timers on the main screen | Status word, icon, hint and the jar's look |
| Red badges, flashing alerts, guilt copy ("You neglected…") | One calm card, worded as an invitation |
| Status shown by color alone | Icon shape + word + color (§11) |
| Modal stacks (a sheet over a sheet, a dialog over a sheet) | One sheet. Confirmations replace the sheet's content |
| Hidden gestures as the only way to do something (long-press, swipe, shake) | A visible button for every action. Gestures are shortcuts |
| Events interrupting a sheet, a feed or the smell moment | Queue until the main screen is idle (§12) |
| Default Godot controls | Everything is themed (§17) |
| Text placed straight on the 3D scene | Text sits on a plate at least 88% opaque (§16) |
| Timed messages the player can't hold | A setting that keeps messages until tapped |

---

## 2. Devices, safe areas and the stage

| Device | Size (pt) | Safe top / bottom | Notes |
|---|---|---|---|
| Android compact (smallest width) | 360 × 640 | status bar / nav bar (see below) | Copy limits are computed at this width |
| iPhone SE (2nd, 3rd gen) | 375 × 667 | 20 / 0 | Supported by iOS 27. Home button, square corners |
| iPhone 17e | 390 × 844 **[assumed]** | 47 / 34 **[assumed]** | Same chrome and corner radius (47.33) as the 16e in the Xcode 27.2 simulator profiles. Verify with the Phase 2 simulator check |
| iPhone 17 Pro | 402 × 874 | 62 / 34 | Corner radius 62 |
| iPhone 17 Pro Max (largest) | 440 × 956 | 62 / 34 | Corner radius 62 |
| Android, any navigation mode | varies | reported / max(reported, 48) | Edge-to-edge is forced on Android 15+ at target SDK 35. Godot has no API to tell gesture navigation from 3-button navigation (spike), so every Android phone gets the 3-button floor |

**Insets (QA checks these):**
- HUD plate top = safe top + 8.
- Action bar plate bottom = safe bottom + 8.
- Side gutters are 16, plus any side safe-area inset.

Minimum bottom inset for the action bar:

| Device | Bottom inset |
|---|---|
| iPhone SE | 8 |
| iPhone 17e, 17 Pro, 17 Pro Max | 42 |
| Android, any navigation mode | 56 dp (48 floor + 8) |

`DisplayServer.get_display_safe_area()` is implemented on Android and iOS (spike, from the docs). Forum reports say it may cover only the Android status bar, not the navigation bar. The spike couldn't test this: there are no export templates and no device (D-016). So the Android bottom value is a floor until the Phase 2 device check.

**Stage budget at 100% text** (jar region = space between the HUD plate and the action bar):

The HUD plate is about 144 pt tall with the 44 pt pill, and the bar plate is exactly 72. These are T3's measured jar regions (commit 5ef89e9, test-asserted against the principle 1 floors):

| Device | Jar region at 100% text | At 150% text |
|---|---|---|
| Android 360 × 640 | 336 pt (52%) | 327 pt (51%) |
| iPhone SE 375 × 667 | 415 pt (62%) | 406 pt (61%) |
| iPhone 17e 390 × 844 | 531 pt (63%) | 522 pt (62%) |
| iPhone 17 Pro Max 440 × 956 | 628 pt (66%) | 619 pt (65%) |

A compact-height layout for short screens (a 64 pt bar and a tighter HUD) was considered and dropped. It would have added about 24 pt on 360 × 640, but D-043 accepts 51% there, so a second layout mode isn't worth its test cost.

The camera frames the jar to the jar region, not to the full screen. It shifts the frustum so the jar is centered between the HUD and the bar.

---

## 3. Screen map

| Screen | Type | Reached by | Dismissed by | 3D input |
|---|---|---|---|---|
| Main | Base | App launch | n/a | On |
| Feed | Fit sheet (§8.1). Full at Largest text | `feed` button; "Feed now" on a card or sheet | Mix (plays sequence), swipe down, tap above, Close | Off (jar visible above) |
| Smell result | Card above bar | `smell` button → smell moment (§9) | Tap anywhere, any action button, swipe down | On after the moment |
| Inspect | Peek sheet: 42%, or the chip grid's height if taller (§10) | `inspect` button; "Show me" in explainers; Inspect on a smell card | Swipe down, tap above, Done | Off (camera driven) |
| Place | Fit sheet (§13) | `environment` button | Swipe down, tap above, Done | Off |
| Journal | Full sheet (screen − safe top − 12) | `journal` button; a toast's › | Swipe down on header, Close, Done | Off |
| Rename | Replaces the journal's content (§14.2) | Journal → Rename | ‹ Back, "That's its name" | Off |
| Status explainer | Card above bar | Tap the status pill | Tap anywhere, swipe down | On |
| Settings | Full sheet | Gear button (HUD, top right); gear on an onboarding page (§14.4) | Swipe down on header, Close, Done | Off |
| Onboarding | Pages + coach marks over the live jar (§14.4) | First launch | Completes itself; "Skip tour" on any coach mark | Guided |
| Empty jar | Main screen variant (§14.5) | Restart page → "Not today"; launch while empty | "Start again" | On |
| While you were away | Time-lapse takeover → summary card | Return after ≥ 60 min with a change (game-designer) | Tap to skip; card: Got it, or any action | Off during the time-lapse |
| Event: `info` | Toast (top, under the HUD) | Event queue | Auto (§12), tap, swipe up | On |
| Event: `nudge` | Card above bar | Event queue | Its buttons, swipe down, any action | On |
| Event: `attention` | Half sheet | Event queue | Its buttons; a Close X only when closing is safe | Off |
| Confirmation | Replaces the current sheet's content | Erase data (2 steps, §21.2), discard a moldy starter | Its 2 buttons | Off |
| Privacy, Credits and licenses, a license page, Godot's parts (Phase 5) | Replace the Settings content (§21.1) | Settings rows 7 and 8, then rows on Credits | ‹, a swipe down on the header, or Back (one level each) | Off |

**Sheet sizing (Phase 4, replaces the old "top edge never above 40%" rule).**

| Rule | Value |
|---|---|
| HUD tuck | When any sheet opens, the HUD plate tucks away: fade out plus 12 pt rise, 180 ms, `CUBIC` `EASE_IN`. It returns 240 ms `CUBIC` `EASE_OUT` after the sheet closes. Reduce motion: fade only, 120 ms. The scrim already blocks it, and the space goes to the jar |
| Jar band | A non-full sheet's top edge stays at least **160 pt** below `safe top + 8`. Max non-full height = screen h − safe top − 168: SE 479 (72%), 17e 629 (75%), 17 Pro 644 (74%), Pro Max 726 (76%), Android 360 × 640 448 (70%) |
| Fit sheet | Height = header + content + footer, capped by the jar band. Past the cap, the content scrolls and the header and footer stay pinned. Feed and Place are fit sheets |
| Share sheets | Peek 42%, half 60%. These sit under the cap on every phone |
| Overflow cue | When content scrolls: a 24 pt fade to surface at the bottom of the scroll area, and the scrollbar stays visible (3 pt, outline color). No tile is ever ellipsized. The bar's width is always reserved, scrolling or not, so content never changes width when the bar appears (0527fb2) |
| Right edge | Header, content and footer all end 20 pt from the sheet's edge, and the reserved bar strip sits inside the right padding. Only the scroll area reaches into that padding. The theme's padding doesn't change. Until T3's follow-up lands, still sheets show 26 pt on the right (D-080) |
| Camera | T2 reframes to the band between `safe top + 8` and the sheet's top edge (`jar_region_changed`, architecture §3.3). T3 re-emits it on every sheet open, close and resize, including when a fit sheet's content grows (the hooch row appearing, the place dial opening). For feed and place, frame the **whole jar** in that band, so the ghost band line and the move to a new place are visible |

The inspect `bubbles` framing was tuned for the old band between the HUD plate and a 42% sheet (art §18.7). The band is now taller, and the frustum shift centers the target in it. T2 and art-director re-check it once (§20).

---

## 4. Main screen layout

Shown on a 375 × 667 iPhone SE at 100% text. On larger phones the same structure grows, and the extra height goes to the jar.

```
 0 ┌─────────────────────────────────────┐
   │ 9:41                        ▮▮▮ ◔   │  status bar (safe top 20)
28 │ ╭─────────────────────────────────╮ │  HUD plate: surface at 88%, radius 24
   │ │ Bramble                     (⚙) │ │  row 1: name (20 semibold) + settings, 48 pt circle
   │ │ ╭──────────────╮                │ │
   │ │ │ ◠⋆ At peak    │               │ │  row 2: status pill, icon 24 + word 17 semibold
   │ │ ╰──────────────╯                │ │         tone border 2 pt. Tap → explainer
   │ │ At its best right now.          │ │  row 3: hint (16, ink_muted), 1 line, 2 at 150%
162│ ╰─────────────────────────────────╯ │
   │              (toast slot)           │  toasts drop in here, under the plate
   │                                     │
   │              ╭───────╮              │
   │             ╱  ○ ° ○  ╲             │
   │            │ ° dome ° ○│            │  THE JAR (3D), jar region 425 pt
   │            │  ○  °  ○  │            │  rubber band at the fed mark
   │            │═══════════│ ← band     │  tap starter = poke · tap glass = tink
   │            │           │            │  drag = orbit · pinch = zoom · double-tap = reset
   │            ╰───────────╯            │
   │                                     │
   │        (card slot: nudge, smell,    │  cards rise from here, above the bar
   │         explainer, away summary)    │
587│ ╭─────────────────────────────────╮ │  action bar plate: surface at 88%, radius 28, height 72
   │ │ Feed  Smell Inspect Place Journal│ │  5 × 67 pt slots, icon 28 + label 14 semibold
659│ ╰─────────────────────────────────╯ │  bottom = safe bottom + 8
667└─────────────────────────────────────┘
```

- **Top (read-mostly).** Name, status and hint, plus settings. The plate hugs the full width so the hint gets 296 pt of line. There's no profile button: the game has no accounts.
- **Center.** The jar, and nothing else. The idle camera shows the jar at a slight 3/4 angle with the fed-mark band visible. The rubber band at the fed mark (§11) is decided (D-023).
- **Bottom.** Five actions in canonical order: `feed`, `smell`, `inspect`, `environment`, `journal`. The `environment` label is "Place" (narrative-designer), because "Environment" measures 82 pt and a slot holds 64. Its sheet is titled "Where it lives".
- **Bar slot layout.** The bar plate is exactly 72 tall, and the buttons fill it: 10 top, icon 28, gap 4, label line (≤ 19 pt at the 16 pt label cap), and the remainder at the bottom (≥ 10). Content never grows the plate. The button draws its own icon and label, because Godot's icon-over-text layout grew the bar to 84 (T3, 5ef89e9).
- **Feed emphasis.** When the state is `hungry` or `collapsing`, the Feed button gets a soft halo ring plus a 10 pt dot badge (a shape, not just color), and the hint says why. No other button ever gets a badge.
- **`moldy`** (game-mechanics §1, AC-08.5, D-043; T3 builds it in Phase 3).
  - Only Inspect, Journal and the discard flow work.
  - Feed, Smell and Place are locked: the icon dims to the disabled color and gets a 12 pt lock badge (a shape, not just color). A tap opens no sheet and shows the reason, using existing copy only (narrative.md §9.2):
    - Feed shows a toast, `MOLD_FEED_BLOCKED`.
    - Smell shows the "Best not" card (`SMELL_MOLDY_*`). The smell moment doesn't play: not sniffing mold matches real-world advice (D-043).
    - Place shows a toast, `REASON_MOLDY_LOCKED`.
  - After "Not yet", a discard card sits above the bar and can't be dismissed while the state is `moldy`. It shows the `moldy` hint ("Mold. Please discard it.") and a "Discard it" button (`MOLD_BTN_DISCARD`), so it needs no new copy (§12).
- **No digits rule.** The main screen and its toasts and cards show no digits, except in a name the player typed. Times are fuzzy words ("in a few hours", "around lunchtime"). QA can test this by scanning visible strings. **Phase 6A exception (D-086, §22.1):** the info line under the name and the readings card show a baker's three readings, the place's temperature, the day count and the weight, each with its unit. Nothing else on the main screen gains a digit.
- **Phase 6A (§22.1, D-092):** in the normal variant, row 1 becomes the name block (the name over the one-line info line), and ⚙ moves to the right end of the pill row, as in the unnamed variant. The hint is always 1 line.
- **HUD variants (Phase 4).**

| Variant | Row 1 | Row 2 (pill) | Row 3 (hint) | Plate height at 100% |
|---|---|---|---|---|
| Normal | Name + ⚙. **6A:** name block (name over the info line); ⚙ in the pill row | Status pill | Hint, or the forecast hint (§11.1) | about 144. **6A:** about 147 |
| Unnamed (onboarding, before B4) | Hidden. ⚙ moves to the right end of the pill row | Status pill, inert, no "new" dot | Hint | about 104 |
| Empty jar (§14.5) | `EMPTY_JAR_TITLE` in the name style + ⚙ | Hidden | Hidden | about 72 |

Height changes animate 280 ms `CUBIC` `EASE_OUT` (reduce motion: instant) and emit `jar_region_changed` once, with the final region. The full rules (row slots, fades, the tuck, interruptions, QA checks) are in §21.6. A smaller plate only grows the jar region, so the D-043 floors still hold.

---

## 5. One-handed reach map

These zones are approximate, after Hoober's thumb-reach observations: 49% of people touched their phones one-handed, so we design for that first. They aren't measured by us. The drawing assumes a right thumb, with the hand gripping the lower half. Mirror it for left hands. The layout is symmetric where it matters.

Legend: E = easy, S = stretch, H = hard.

```
iPhone SE 375 × 667                      iPhone 17 Pro Max 440 × 956
 y    L ─────────────── R                  y    L ──────────────────── R
   0  H  H  H  S  S  S   HUD name / ⚙         0  H  H  H  H  H  H  H   island, HUD
 111  H  S  S  S  S  S   HUD status          160  H  H  H  H  H  S  S   HUD status / hint
 222  S  S  E  E  E  S   jar top             320  H  H  S  S  S  S  S   toast slot
 333  S  E  E  E  E  E   jar                 480  S  S  S  E  E  E  S   jar
 444  S  E  E  E  E  S   card slot           640  S  S  E  E  E  E  S   card slot
 556  S  E  E  E  E  S   sheet buttons       800  S  E  E  E  E  S  S   sheet buttons
 611  S  S  E  E  S  S   action bar          880  S  S  E  E  E  S  S   action bar
```

| Zone | What lives there | Rule |
|---|---|---|
| H | Name, status, hint, settings, toasts, sheet Close X | Read-only or rare. Every Close X has a twin in the E zone (swipe down or tap above) or at the bottom (Done) |
| S | The jar's upper body, the card body | Nothing that must be tapped often |
| E | Action bar, sheet primary buttons, card buttons, chips | All frequent taps. Primary buttons are pinned to the sheet bottom, never the top |

On the Pro Max, the far-left bar slot (Feed) falls in S for a right thumb. That's acceptable: it's a 67 × 72 pt target, and canonical order puts Feed first. A left-handed mirror setting is an open decision, not in scope.

---

## 6. Gestures and touch routing

### Gesture map (main screen only, no sheet open)

| Gesture | Where it starts | Result | Haptic |
|---|---|---|---|
| Tap | Starter surface | Poke: the starter wobbles, 1 to 3 small bubbles pop, the status pill pulses once. Never changes the sim | light |
| Tap | Glass | "Tink" sound, a ring ripple on the glass, the starter quivers | light |
| Tap | Status pill | Status explainer card | light |
| Double-tap | Anywhere in 3D | Camera resets to home over 350 ms. The first tap's poke still plays, so we don't delay single taps | none |
| One-finger drag | Anywhere in 3D | Orbit: yaw 0.30°/pt, pitch 0.20°/pt | none |
| Two-finger pinch | Both fingers in 3D | Zoom toward the jar center | light tick at each limit |
| Long-press (500 ms) | Action bar button | Large label popup (200% size) for low vision | light |
| Swipe down | Sheet header or grabber | Close the sheet | none |
| Tap | Scrim above a sheet | Close the sheet. Not during the feed sequence, on attention sheets, or on onboarding pages (§14.4). During the tour it advances a read coach instead | none |

### Thresholds (QA)

| Value | Number |
|---|---|
| Tap slop (move before a tap becomes a drag) | 10 pt (20 px at 2x, 30 px at 3x) |
| Double-tap window | 300 ms between taps, at most 24 pt apart |
| Long-press | 500 ms, within the 10 pt slop |
| Orbit yaw | ±70° from the front, with an 8° rubber band. Revisited when the set works all the way round (D-023, D-036). The spike benchmark orbits 360°, so the frame budget already covers unlimited yaw |
| Orbit pitch (free orbit) | −5° to +35°, with a 5° rubber band. At −10° the zoomed-out camera sat at counter height (spike). Inspection presets may go past this: `surface` uses 76°, and 78° from Phase 6C (§10) |
| Zoom | 1.0× (home distance) to 2.2× (home distance ÷ 2.2), with an 8% rubber band |
| Orbit inertia | exponential decay, τ = 250 ms. Off with reduce motion |
| Idle return | after 20 s with no touch, the camera eases home over 1,500 ms. Off with reduce motion |
| Sheet swipe dismiss | 25% of the sheet height or 700 pt/s |

### Routing rules (Godot 4.7.2)

These come from the director's source review. godot-developer confirms them in the spike.

1. **The camera owns a finger from press to release.**
   - Godot gives only half of this by default (spike, run). A drag that starts on a `STOP` Control never orbits. But a drag that starts on the jar stops orbiting once the finger slides over a `STOP` bar, because Godot hands the drag to the Control under the finger.
   - The fix: the camera rig claims the finger index on press in `_unhandled_input`, then follows that index in `_input` until it's released. With that, the orbit continues over the bar, and a release over the bar ends it (spike, run, PASS).
   - A drag that starts on a bar button never orbits, and it cancels the button press when it leaves the button by more than 10 pt.
2. **Full-screen layout Controls use `mouse_filter = IGNORE`** (roots, margin containers, the HUD layer). The top HUD plate is also `IGNORE`, so a drag that starts on it orbits. Only the settings button and the status pill inside it are `STOP`. The action bar plate, sheets, cards, toasts and scrims use `STOP`, so a near-miss between bar buttons never turns into a poke or an orbit. The 3D rig reads only touches no Control consumed, in `_unhandled_input` (architecture.md §9).
   - As built in T3 (test-asserted): on the top plate, only the pill and settings stop touches. The whole bar plate stops touches. Sheets put a full-screen `STOP` scrim behind the panel, and cards and toasts stop touches only inside their own rect.
   - Controls read emulated mouse events only, never `InputEventScreenTouch`. So they never double-handle a finger the camera is tracking.
3. **An open sheet blocks the 3D view.** Its scrim covers the whole screen above the sheet with `STOP`. A tap on the scrim closes the sheet, and a drag on it does nothing.
4. **iOS sends no pinch event, so we build pinch ourselves** from `InputEventScreenTouch` and `InputEventScreenDrag` indices, on both platforms (spike, run: no orbit during a pinch).
   - Keep `input_devices/pointing/android/enable_pan_and_scale_gestures` off, so Android sends raw touches only.
   - Pinch counts only when both touches started in 3D. A second finger landing on a plate is ignored.
   - Real-device behavior is untested.
5. **Cards and toasts don't block 3D** outside their own rect.

---

## 7. Tap budgets

Counted from the main screen being visible. App-icon taps aren't counted. QA asserts each budget. **6D (§25):** Feed opens the counter at once, so the feed rows count the counter's controls: "Do it for me", the lid pill, the four bar buttons and the flour tray. A hold on a bar button or a tray chip is one press, and counts as one tap. The first hold with the lid on takes the lid off by itself, and "Lid on" stirs anything loose first, so neither needs a tap of its own. Counted against T3's counter at cddc6a5.

| Task | Path | Taps | Budget |
|---|---|---|---|
| Check the starter's condition | Open the app. Status, hint and jar are on screen | 0 | 0 |
| Understand the status | Status pill → explainer | 1 | 1 |
| **Feed like last time** | Feed → Do it for me | **2** | **3** |
| Feed like last time after a return | Skip the time-lapse → Feed → Do it for me | 3 | 3 |
| Feed from a nudge (`hungry_again`) | (Skip) → Feed now → Do it for me | 3 | 3 |
| Feed from `warning_signs`, quick (secondary button) | (Skip) → Feed it now → Do it for me | 3 | 3 |
| Feed from `warning_signs`, safe path (primary button) | (Skip) → Look first → Feed now (on the surface result) → Do it for me | 4 | 4. The extra tap is deliberate: the safety check comes first (scientist's review) |
| Feed with a different ratio (the current flour) | Feed → hold Pour out → hold Flour → hold Water → Lid on | 5 | 5 |
| Feed with a different flour and ratio | Feed → hold Pour out → Flour (opens the tray) → hold a bag's chip → hold Water → Lid on | 6 | 6 |
| Open the counter and leave | Feed → ✕ | 2 | 2 |
| Feed by hand | Feed, then gestures on the props (§25.4) | 1 + gestures | No budget. It's the deliberate path |
| Smell | Smell (the result card appears by itself) | 1 | 1 |
| Inspect one kind | Inspect → chip | 2 | 2 |
| Move to the fridge | Place → Fridge (applies instantly) → Done or tap above | 3 | 3 |
| Read the journal | Journal | 1 | 1 |
| Discard a moldy starter (after "Not yet") | Discard card "Discard it" → confirm "Discard" | 2 | 2. The confirmation is deliberate, because discarding can't be undone |
| Change text size | ⚙ → Large | 2 | 2 |
| **Phase 4** | | | |
| Feed a two-flour blend (6D) | Feed → hold Pour out → Flour → hold a chip → Flour → hold another chip → hold Water → Lid on | 8 | 8. Rare. The tray closes after each pour from it, so the second flour reopens it |
| Read a faded inspect meaning | Inspect → chip → "What it means" | 3 | 3 |
| Read a faded smell meaning | Smell → "What it means" | 2 | 2 |
| Move to the proofing box at 28 °C | Place → Proofing box → + → + → Done | 5 | 5 |
| Rename | Journal → Rename → (type) → "That's its name" | 3 + typing | 3 |
| See the trait | Journal (the starter card shows it) | 1 | 1 |
| Mute or change the volume | The phone's silent switch or volume buttons, outside the game (D-081) | 0 | 0 |
| New starter from the empty jar | "Start again" → "Pick for me" | 2 | 2 (D-047) |
| Moldy to a new starter | "Discard it" → "Discard" → memorial "Continue" → "Start again" → "Pick for me" | 5 | 5 |
| Onboarding, skip path | "I know starters" → "That's its name" (the counter opens by itself) → Do it for me | 3 | 3. The counter's one read coach, `COUNTER_COACH_FIRST`, is dismissed by that same touch, which goes on to the counter (§25.10) |
| Onboarding, full tour | §14.4 | 11 | 15 |
| Leave the tour from any coach mark | "Skip tour" | 1 | 1 |
| **Phase 5** (§21) | | | |
| Erase all data | ⚙ → Erase all data (a scroll at larger text) → Erase all data → Erase everything | 4 | 4. Both confirmations are deliberate |
| Read the privacy page | ⚙ → Privacy | 2 | 2 |
| Read a license | ⚙ → Credits and licenses → a row | 3 | 3 |
| Read one of Godot's parts | ⚙ → Credits and licenses → Parts inside Godot → a part | 4 | 4 |
| Turn on the warning alert | ⚙ → Warning alert → Allow (iOS's dialog) | 3 | 3 |
| Turn it on from the one-time offer (§21.10) | "Turn on alert" → Allow | 2 | 2 |
| Turn it back on after a denial | ⚙ → Open iOS Settings, then iOS's own steps | 2 + iOS | n/a, iOS's steps |

Tap 3 is spare on the common path on purpose. It absorbs the time-lapse skip on returns.

---

## 8. Feed flow

The rules follow game-designer:
- Ratio is the decision, and discard is derived. The total after feeding is a fixed target of about 150 g.
- The MVP has single flours only: all 4 in Phase 4, each shown once unlocked (progression §3).
- Hydration has 3 presets (60, 100, 125%), shown once unlocked.
- An optional hooch step appears when hooch is visible (≥ 0.10).
- The first feed happens in onboarding (§14.4).

### 8.1 The compact feed sheet (Phase 4)

**Phase 6A (D-087, §22.2):** block 2 asks "How much to feed?" with three amount tiles instead of the schedule question, and the footer's first line is the amount line. Everything else here holds.

T3 found the Phase 3 sheet put the flour chips, discard line and forecast below the fold on 390 × 844 with only 2 flours: its 64 pt ratio rows alone took 230 pt. The compact sheet keeps every choice visible at 100% text by using equal-width **ChoiceTiles** (§17) in rows, two inline rows, a pinned result block, and the HUD tuck (§3). It opens with last time's choices selected.

```
 390 × 844, 100% text, everything unlocked, hooch visible (sheet 558 pt, 66%)
  47 ┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄  safe top. HUD is tucked away (§3)
     │            ╭─────╮              │
     │            │     │  whole jar   │  jar band 231 pt. Ghost line at the new band level
     │            │═ ═ ═│              │
 286 ╭─────────────────────────────────╮  sheet top. Content width 350 (20 pt sides)
     │              ▬▬                 │  grabber zone 8
     │ Feed  ✓ Same as last time   (✕) │  title row 48. Caption only while choices = last time's
     │ Hooch     [✓Pour off][ Stir in ]│  inline row 44. Only when hooch is visible
     │ When will you check next?       │  label 22, gap 8
     │ [✓In a few][ Later  ][Tomorrow ]│  3 tiles, 78 tall: title ≤ 2 lines + ratio line
     │ [  hours  ][ today  ][ morning ]│
     │ [  1:1:1  ][ 1:2:2  ][  1:5:5  ]│
     │ Flour                           │  label 22, gap 8. Only with 2+ flours unlocked
     │ [✓Bread][Whole][ Rye ][Spelt]   │  4 tiles, 56 tall
     │ [ flour][wheat][     ][     ]   │
     │ Water   [Stiff][✓Standard][Loose]│ inline row 44, shared label column. Only once unlocked
     ├─────────────────────────────────┤  scroll area ends; footer pinned
     │ Take out 100 g first.           │  FEED_DISCARD_LINE, ink 16
     │ It should be at its best around │  FORECAST_LINE, ink 16 (1 line at 100% on 390)
     │ [            Mix              ] │  primary 56
 802 ╰─────────────────────────────────╯  bottom = safe bottom + 8
```

**Order and blocks.** Blocks are 16 apart, top pad 4. Hidden blocks take no space.

| # | Block | Shown when | Layout | Height at 100% |
|---|---|---|---|---|
| 0 | Header | always | Grabber zone 8 + title row 48: `FEED_SHEET_TITLE` (20 semibold), then 12 pt, then `FEED_SAME_AS_LAST` (16 ink_muted, a 16 pt accent ✓ before it), then Close ✕ 48 at the right. If they don't fit one row, the caption takes a second header line (+24) | 56 |
| 1 | Hooch | hooch ≥ 0.10 | Inline row: `FEED_STEP_HOOCH` + 2 tiles (`FEED_HOOCH_POUR`, `FEED_HOOCH_STIR`). First, because it is the first physical step | 44 |
| 2 | Schedule | always | `FEED_SCHEDULE_QUESTION` above (22 + gap 8), then 3 tiles: answer title (`FEED_OPTION_*_TITLE`, centered, ≤ 2 lines) over the ratio (`preview` ratio text, a value like the grams, no key). All 3 share the tallest height | 108 |
| 3 | Flour | 2 or more flours unlocked | `FEED_STEP_FLOUR` above, then one row of equal tiles (`FLOUR_*`, ≤ 2 lines). Order: `white_bread`, `whole_wheat`, `rye`, `spelt`. One flour means no choice, so no row | 74 (2 flours) / 86 (3 or 4) |
| 4 | Water | hydration unlocked | Inline row: `FEED_STEP_HYDRATION` + 3 tiles (`HYDRATION_STIFF`, `_STANDARD`, `_LOOSE`) | 44 |
| 5 | Note | a note applies | One slot, 16 ink_muted, ≤ 2 lines, 12 above. Priority: refusal reason, fit line, early or rescue note, routine hint, then `FEED_HOOCH_NOTE` (only while the hooch row shows) | 0 / 34 / 56 |
| 6 | Footer (pinned) | always | 12, then the result block: `FEED_DISCARD_LINE` and `FORECAST_LINE` (16 ink, 22 each, 2 apart; the forecast hides when there is none, as in the fridge), then 12, then Mix 56, then safe bottom + 8 | 168 (17e) / 134 (SE) |

**Inline rows.** Hooch and Water share one label column, as wide as the wider label (16 semibold, ink, vertically centered), then 12 pt, then the tiles. If the column + 12 + every tile at its label width + 16 doesn't fit the row, that row's label goes above it instead, like Schedule and Flour. At Largest text, labels always go above.

**Fit at 100% text** (cap from §3: 629 on the 17e, 479 on the SE):

| Case | 17e 390 × 844 | SE 375 × 667 |
|---|---|---|
| Tour and first days: 1 flour, no water | 336 (40%) | 302 (45%) |
| 2 flours (day 1 on) | 426 (50%) | 392 (59%) |
| Everything unlocked | 498 (59%) | 464 (70%) |
| Everything + a 2-line note | 554 (66%) | 520: scrolls 41 |
| Everything + hooch | 558 (66%) | 524: scrolls 45 |
| Everything + hooch + a 2-line note (worst) | **614 (73%), fits** | 580: scrolls 101 |
| 2 flours + hooch (a once-a-day player in week 1) | 486 (58%) | 452 (68%) |

So on the 390 × 844 target, every case fits above the fold at 100%. On the SE, the everyday cases fit, and only an unlocked-everything sheet with hooch or a note scrolls. The overflow cue (§3) shows it, and Mix and the result block stay pinned.

**Larger text.**

| Text size | Sheet | What happens (390 × 844) |
|---|---|---|
| Large 125% | Fit sheet, same cap | Tiles grow (schedule 93, flour 64). The Water row stays inline ("Water" is 44 pt at 20 pt; the old "Hydration" would have pushed it above). Everything unlocked fits at 568. Hooch or a note makes it scroll, up to about 63 pt in the worst case |
| Largest 150% | **Full sheet** (screen − safe top − 12). The jar is hidden while it's open: at this size, reading comes first | Caption on its own header line. Every label goes above its row. Tiles: schedule 108, flour 74, water 48. Everything unlocked fits (697 of 785). The worst case scrolls about 53. On the SE, everything unlocked scrolls about 28 |

Tile labels never ellipsize and never shrink below the type scale.

**When a word can't fit its tile (Phase 5, T3's measurement, df5a16a).** My earlier "Tomorrow is 84 pt at 24 pt" was the 0.435 em average. T3 measured 111 pt in Figtree SemiBold, because m, w and T are wide letters. On the SE at 150%, a schedule tile is 108 wide and 92 inside, so the word doesn't fit. The rule, for every ChoiceTile row:

| Rule | Spec |
|---|---|
| Test | Measured, not estimated. A row breaks when any tile's longest single word, at the current text size (from the `TextServer`), is wider than that tile's inner width at its equal share of the row |
| Schedule (3 tiles) | It **stacks**: one full-width tile per line, in the same order, so it reads as a scale from soonest to latest. There's never a 2 + 1 split. A stacked tile is one line: the title left-aligned (wrapping only if it must), the ratio right-aligned, both vertically centered, at least 48 tall, 6 apart. Selected looks the same as before (accent fill, ✓ in the corner), and size still never changes on select |
| Flour (4 tiles) | First 2 across (2 rows of 2), then 1 across if a word still doesn't fit |
| Water, Hooch (inline rows) | First the label moves above (as before). If a word still doesn't fit, the tiles stack like Schedule |
| Where it happens today (T3) | Schedule stacks at 125% on the SE and Android 360, and at 150% on every phone except the 17 Pro Max |
| Cost (estimate) | A stacked schedule is about 3 × 48 + 12 = 156 pt, against 108 at 150% (+48) and 93 at 125% (+63). At 150% on the 17e the full sheet still fits (about 745 of 785). On the SE it scrolls a little more, with the overflow cue, while Mix and the result block stay pinned. T3's and QA's measured heights replace these |

### 8.2 Behavior

- **Smart defaults.** Every control opens on last time's value, so "feed like last time" is Feed → Mix (2 taps). There's no separate repeat button. "✓ Same as last time" shows while the current choices **equal** last time's (ratio, flour, water, hooch). It's recomputed on every change, so changing back brings it back. The very first feed uses onboarding's choices.
- **What a tap updates.** The tile's selected state (120 ms), the result block, the note, the caption, and T2's ghost band line on the jar. Light haptic. Nothing reflows: a tile's size never changes when selected.
- **Newly unlocked options.** A new flour or water tile shows a 10 pt "new" dot (the pill's dot) at its top-left until it is first selected.
- **Mix is a plain tap.** We never require a hold, for motor accessibility. When the preview has a refusal reason, Mix is disabled and the reason fills the note slot.
- **Coach marks (onboarding B7)** sit in the jar band above the sheet and point down into it, so they never cover a tile (§14.4).
- **Tactile sequence after Mix.** The sheet slides down. From the second feed on, a "Skip" pill appears, and tapping anywhere skips to the end. The final haptic still plays. The first feed always plays in full, because it teaches the steps (game-mechanics §2.6).

| # | Beat | Duration | Feel | Haptic |
|---|---|---|---|---|
| 1 | Hooch: pour off or stir in (only if present) | 0.6 s | thin pour from the lip | light |
| 2 | Scrape the discard into a bowl | 0.8 s | spoon scrape, starter stretches | light at release |
| 3 | Scoop flour in | 0.9 s | flour puff on landing | medium at landing |
| 4 | Pour water | 0.8 s | glug | 3 × light, 150 ms apart |
| 5 | Stir. The player may circle-drag on the jar to stir faster (optional) | 1.2 s | spoon swirls, paste smooths | light tick every 180 ms |
| 6 | Settle. The band snaps on at the new level | 0.5 s | surface flattens, band snaps | firm |

That totals about 4.2 s without hooch, and 4.8 s with it. The first feed runs at about 6 s, and later feeds at 4.2 s (D-023). Afterward:
- The status changes to `freshly_fed`.
- A result card shows the plain-words forecast from the sim (`FORECAST_LINE`). Its body is a fuzzy time, with no digits.
- The forecast also becomes the status hint, in its short form, until the rise is well under way (§11.1).
- Reduce motion: a 600 ms crossfade to the fed state, plus one firm haptic.

---

## 9. Smell interaction

The nose button is `smell`. Its icon is curling wisps over a nose outline, the player's nose. The starter has no face.

| t (ms) | What happens |
|---|---|
| 0 | Tap Smell. The lid tips open (or the cloth folds back). The camera dollies 12% toward the jar mouth and tilts down 8° (600 ms, ease-in-out sine) |
| 200 | Wisps rise from the mouth. Their shape comes from the smell family: slow lazy curls (mild), quick thin threads (sharp), heavy low drift (alcohol or acetone). Wisps are cream-white in every family, so color carries nothing |
| 300 to 1,000 | "Breathe in": 3 soft haptic swells (light, light, medium, 330 ms apart) and a quiet inhale sound. The HUD dims to 60% |
| 1,200 | The smell result card rises above the bar, and the camera eases back at the same time (400 ms). That matches game-mechanics §4, about 1.2 s |

**Result card:**
- Descriptor icon and title, for example "Pleasantly tangy". The descriptor comes from the sim state (CLAUDE.md hard rule 2).
- Body (≤ 90 characters): one sensory line (≤ 60) plus an optional note (≤ 30).
- An optional "what this means" line (≤ 90, ink_muted), shown the first 3 times for each descriptor and then dropped (game-designer, narrative-designer). After that, the `SMELL_MEANING_BTN` ("What it means") TextButton in the card's button row brings it back with 1 tap: the line appears under the body and the button hides. A `musty` meaning line never fades, and it always says it's a warning sign. With two TextButtons in the row, "What it means" is on the left and Inspect on the right.
- **Smell check** (the rule is the scientist's, sim spec §13.1, `smell_check(state, env)`):

| `check` | Card adds | Why |
|---|---|---|
| `faint` (every non-musty smell below 0.30: the fridge, or early in some rises) | `SMELL_TRY_INSPECT` as the last body line, plus the `SMELL_TRY_INSPECT_BTN` TextButton in the button row | The nose can't settle it; the surface can |
| `musty` (mold_risk ≥ 0.3) | The Inspect button only, **never** the "Hard to say" line | "Hard to say" would soften a warning. The musty meaning line already says to check the surface |
| `""` (a clear smell, or moldy) | Nothing | |

  The Inspect button closes the card and opens the inspect sheet straight on the `surface` result (2 taps from the main screen: Smell → Inspect). The `faint` line set (cold or mild) is narrative's (game-copy §5.1).
- At 150% text the card can reach about 340 pt on an iPhone SE, and it scrolls past the jar region's height.

The Phase 1 "ambiguous pairs" table is gone: it ran the other way (states that look alike but smell different). The scientist's matching "Smell it" button on inspect results (sim spec §14, "Inspect to smell") is **dropped**: it has no copy and isn't on the board, and the status pill already names the state (§10).

**Delight and safety:**
- On the first smell of each new descriptor, the card shows a "New smell" ribbon (icon + word) and writes a journal entry.
- `musty` and the `unhealthy` smells use the care tone on the card's icon, and the body says what to do (feed today).
- The card is dismissed by tapping anywhere or any action. It auto-hides after 8 s unless "Keep messages on screen" is on.
- The smell moment can't be interrupted. Events queue.
- Reduce motion: no dolly and no wisp motion. The wisps fade in place, and the moment shortens to 600 ms.

---

## 10. Inspection

Inspect opens a peek sheet with a 2-column chip grid. The slice had the 3 P0 chips. Phase 4 adds `consistency` and `development` once unlocked (stage `steady`, progression §3), so the grid holds 3 or 5 chips.

Tapping a chip moves the camera (500 ms, ease-in-out cubic). The camera then holds on the cue for 1.0 s before the result text fades in: look first, then read. game-mechanics allows up to 3 s, and a tap anywhere shows the text at once. The back arrow ‹ (48 pt) or another chip returns to the grid.

**Views into the jar lift the lid first (D-079, the user's iPhone report).** A view that shows only the lid tells the player nothing, and real bakers lift the lid to look at the surface. The lid is a loose lid under the rubber band, so it lifts off. It doesn't unscrew.

| Rule | Value |
|---|---|
| Which views | Any view whose sight line to the starter's top crosses the lid. A line-of-sight test over every camera preset and starter level decides: `surface` always, and `consistency` (the `top` preset) on a full jar. The other views never cross the lid, so it stays on |
| Opening | The lid lifts and slides aside first, with the `lid_lift` sound. It's the same motion the consistency spoon already used. The lid leads the camera by 0.25 s, so the camera never passes the rim with the lid in the way, and then looks into the open jar |
| Arrival | The camera arrives in the jar in about 0.73 s, not 500 ms, because the lid must clear the rim first (accepted in D-079; AC-08.4) |
| While the view holds | The lid stays aside. On a full jar it also stays aside after the spoon, until the inspection closes |
| Closing | When the inspection closes, the camera goes back, and the lid returns and settles with the `lid_set` sound |
| Mold | The jar stays closed. A view that would need the lid off becomes the mold close-up, which looks at the top through the glass. No spoon goes in: nothing goes into that jar. On a full jar the close-up drops from 38° to 19° so it sees the top past the lid (art-direction §16.2) |
| Reduce motion | The lid and the camera cut together |
| Taps | Unchanged: Inspect → Surface = 2 (§7) |

```
┌─────────────────────────────────────┐
│ ▬▬                                  │
│ Inspect                         (✕) │
│ [ ◌ Bubbles      ] [ ↕ Height      ] │  2 equal columns, (350 − 8) / 2 = 171 × 48 on 390
│ [ ◠ Surface      ] [ ≈ Consistency ] │  icon 24 (inspect_*_outline; filled when chosen) + label
│ [ ✦ Development  ]                   │  the 5th chip sits in the left column
│ [              Done              ]   │
└─────────────────────────────────────┘
 result view:  ‹ Bubbles                                         ← back row 48
               Lots of small bubbles all the way up the glass.   ← observation, ink 16, ≤ 90
               It's busy and rising.                             ← meaning, ink_muted 16, ≤ 90 (first 3 views)
                  (or, after 3 views:)
               [What it means]                                   ← TextButton, SMELL_MEANING_BTN
               [ Feed now ]                                      ← only when opened from warning_signs
```

**Chips (Phase 4).**

| Rule | Value |
|---|---|
| Order | `bubbles`, `height`, `surface`, `consistency`, `development`: P0 first, then P1 in unlock order. Locked kinds are not shown |
| Size | 2 equal columns, 8 apart, 48 tall at 100%. Labels may wrap to 2 lines at 150% ("Development" is 115 pt at 24 pt), and the chip grows |
| Sheet height | 42%, or the grid's content height if taller, whichever is larger: 322 pt on the 17e (fits in 354), 288 on the SE (just over 42% = 280). The result view keeps that height, so the sheet never jumps between grid and result. A long result scrolls |

**"What it means" (Phase 4).** Inspect meanings fade after 3 views, like smell's (mechanics §5). The control matches the smell card's:

| Rule | Value |
|---|---|
| When | The readout has a meaning, it has been seen more than 3 times, and it isn't a warning or mold line (those never fade, so they never get the button) |
| Control | TextButton, `SMELL_MEANING_BTN` ("What it means"), height 44, left-aligned, directly under the observation, where the meaning would be. Same key, style and behavior as the smell card |
| Tap | The meaning line fades in where the button was (180 ms; height grows 180 ms `CUBIC` `EASE_OUT`), and the button hides. Reduce motion: instant. Light haptic |
| Lasts | Until the player leaves this result (‹, another chip, Done). Coming back shows the button again |
| Counting | A reveal is not a view and doesn't reset the fade |
| Taps | Inspect → chip → "What it means" = 3 |
| Timing | The button fades in with the observation, after the 1.0 s camera hold |

**Opened from `warning_signs`** ("Look first"):
- The inspect sheet replaces the attention sheet and goes straight to the `surface` result.
- The result says what the sim shows, then the check rule: fuzz or color means discard, and none means feed.
- A primary "Feed now" button swaps this sheet for the feed sheet.
- Closing without feeding is allowed. The status pill keeps showing `unhealthy`, and the attention event isn't shown again.

| Kind | Camera target | Framing | Extra animation |
|---|---|---|---|
| `bubbles` | Glass wall, the side facing the light. Fixed distance 0.36 m and a fixed direction (yaw −28°, pitch 4.4°), so bubbles appear at the same scale in every state, because bubble size is one of the cues the player reads. Target y = max(floor + 0.55 × level × rise, starter_top_y − 0.028). It stays at mid-paste until the paste gets tall, then rises so the cap stays in view (art-direction §18.7) | Close-up, glass about 70% of the width, fitted to the visible band between the HUD plate and the inspect sheet (195 to 340 pt tall, 31 to 36% of the screen). The frustum shift centers the target in the band. art-director checked it with a masked SE render at `freshly_fed`, `at_peak` and maximum rise: the whole cap stays inside the band | Glass focus pull, bubbles in sharp focus |
| `consistency` | Jar mouth, from 50° above (the `top` preset) | Medium | The spoon lifts the lid aside, then lifts a strand and lets it fall. On a full jar the lid goes aside before the camera moves (D-079, above). No spoon at mold |
| `height` | Side view at the band | Medium, band and top both in frame | Band glints, a faint guide line rises from band to top |
| `surface` | Into the mouth from **76°** pitch, a preset beyond the free-orbit cap (art-director's proposal, art-direction §15). The sight line clears the lip when tan θ ≥ (170 − h) / 34 mm, where h is the cap height. At 60° that needs h ≥ 111 mm, which no state reaches, so the view went through two layers of glass. At 76° it needs h ≥ 33.6 mm, so the top is visible at every level above that. art-director confirmed the lowest cap is about 36 mm (`unhealthy` and `moldy`, rise 0.95), with freshly_fed at 39 mm, so 76° holds at every level. Fall back to 78° (h ≥ 10 mm) only if the sim ever drops rise below about 0.87. **Phase 6C: 78°.** Hand feeds can total as little as 50 g, and art-director measured that 76° passes through the shoulder glass below about 128 g just fed, while 78° clears down to 50 g (art-direction §24) | Close-up | The lid lifts and slides aside before the camera rises, and goes back on when the inspection closes (D-079, above). At mold the jar stays closed and the camera takes the mold close-up through the glass |
| `development` | Slow orbit, 40° over 3 s, at home distance × 1.2 | Wide | None. Reduce motion: a static wide 3/4 view |

- Results come from the sim state only (CLAUDE.md hard rule 2). The observation describes what the jar shows. The meaning connects it to the state, in plain words.
- Readouts are words, never raw numbers ("about doubled" is fine). Meaning lines fade like smell's do, except lines about warning or mold signs, which never fade. The `surface` result at `moldy` says to discard it.
- 3D input stays off while the sheet is open. The camera is driven, which is simpler for less tech-fluent players.
- Reduce motion: the camera move is a 200 ms crossfade cut. In a view into the jar, the lid cuts with it (D-079).

---

## 11. Showing condition without numbers

Three layers, always in agreement because all three read the same sim state:

1. **Status pill.** It shows one winning state, with this precedence from the scientist: `moldy` > `unhealthy` > `dormant` > `hungry` > `recovering` > the rise phases. It always has an icon (distinct shape), a word, and a tone color on the icon and border only. The word is always in ink, so text contrast never depends on the tone.
2. **Hint line.** One plain sentence: what is happening, and the gentle next step. It changes with the state and with the sim forecast. It never shows digits.
3. **The jar itself.** Each state's cues come from the scientist's draft. The rubber band at the fed mark makes rise readable at a glance with no number. It's decided in D-023, and it's a real baker's habit.

| State | Icon (shape) | Tone | Jar cues (scientist v0) | Hint example (narrative owns) |
|---|---|---|---|---|
| `freshly_fed` | spoon | good | flat, smooth, at the band | Just fed. Let it rest. |
| `developing` | two small bubbles | good | tiny bubbles at the glass, just above the band | Waking up. First bubbles. |
| `active` | three rising bubbles | good | many small bubbles, clearly rising, convex top | Rising nicely. |
| `near_peak` | dome + up chevron | good | about 1.7 to 2× the band, dome forming, bigger bubbles near the top | Almost at its best. |
| `at_peak` | dome + sparkle | good, plus a soft glow on the pill | tallest (about 2 to 2.5×), domed, big bubbles on top | At its best right now. |
| `collapsing` | dome + down chevron | watch | top flat or sunken, cream streaks and a ring on the glass | Past its best. Feed it soon. |
| `hungry` | empty bowl | watch | low and loose, few bubbles, maybe thin gray hooch | Hungry. A feed will help. |
| `dormant` | crescent moon | rest | flat and still, hooch common | Resting. Cold slows it down. |
| `recovering` | half sun with rays | rest | like its rise phase, but lower and slower | Getting its strength back. |
| `unhealthy` | wilted sprout | care (deep honey, 3 pt border, filled icon) | dull dry skin, thick dark hooch, flat, almost no bubbles | Warning signs. Look, then feed |
| `moldy` | octagon with ! | stop (filled pill, cream word) | fuzzy spots. No pink or orange tint in the MVP (D-026) | Mold. Please discard it. |

The hint column shows early examples. The shipped hints live in `src/i18n/` (narrative). Phase 6A trims the longer ones to one line (§22.1, D-092). For example, `unhealthy` becomes "Check for mold, then feed" (narrative, 8a70e40). The scientist signed it off and turned down "Look closely, then feed", because it dropped the word mold: any trimmed line about mold, hooch or warning signs must not say less about safety.

**Red belongs to mold only.** Inside the jar, pink, orange and red mean discard, so the UI uses no red-family tone for anything recoverable (art-director). `unhealthy` is a deeper honey than `hungry`. It's told apart from hungry by its icon, its word and a heavier border, not by hue.

**Status explainer card** (tap the pill):
- Title: the state word.
- Body: a meaning line (≤ 90) on what it means and what to look for, plus the forecast line (≤ 60) during a rise phase (game-mechanics §6).
- A "Show me" button moves the camera to the state's main cue, using the inspection framing.
- First appearance: the first time a state appears, the pill shows a 10 pt "new" dot until the player taps it. This is the main "no manual" teaching tool.

**Safety copy rules (from vision.md):**
- `moldy` never says scrape it off, and never implies the starter is usable.
- Hooch, acetone and alcohol never use the care or stop tones.
- `unhealthy` is "needs care soon", not alarm (scientist).

### 11.1 The forecast as the status hint (Phase 4)

**Problem.** T3 shows the forecast as the hint only while `freshly_fed`, which at 22 °C after 1:1:1 lasts about 0.3 h (sim spec, state table). And `FORECAST_LINE` ("It should be at its best {window}.") reaches 44 characters with "tomorrow afternoon", so it wraps in the 34-character hint slot and grows the HUD.

**Rule.**

| Item | Rule |
|---|---|
| When | The hint shows the short forecast while the status is `freshly_fed`, `developing` or `active` **and** `Session.get_forecast_window_key()` is not empty. Otherwise it shows the state's own hint |
| How long | At 22 °C after 1:1:1, from the feed to about 4.9 h, out of a peak at about 6.1 h (sim spec, state table). That is the stretch when "when?" is the question and the jar changes slowly |
| Then | At `near_peak`, the state's hint returns ("Rise slowing, dome forming"). Near the peak the jar is the best guide, and that hint teaches the dome cue. `at_peak` and later have no future peak |
| Not shown | `recovering` keeps its own hint, because it explains why the rise is weaker. `dormant`, `hungry`, `unhealthy` and `moldy` have no forecast (mechanics §6) |
| Change | The hint changes with the status-change animation (§15), at the same moment as the pill |
| Elsewhere | Unchanged: the long `FORECAST_LINE` stays on the feed result card, in the feed sheet's result block (60 slot), and in the status explainer during every rise phase |
| Copy | A new short key, `FORECAST_HINT`: "At its best {window}" (Max 34; worst case "At its best tomorrow afternoon", 30). No trailing period, like the other hints. Added by narrative (§18.1). The long `FORECAST_LINE` never goes in the hint slot |

**Hint slot rule (all keys).** The hint never wraps at 100% text, and takes at most 2 lines at 125% and 150% (§18). The copy checker's Max 34 is the guard, so every key that can fill the slot, including `FORECAST_HINT` with every `WINDOW_*`, has Max 34. QA's layout test renders each one at 360 pt width and 100% text and asserts 1 line.

**Replaced in Phase 6A (D-092, §22.1):** every hint, and `FORECAST_HINT` with every `WINDOW_*`, fits **1 line at every text size on the SE**, measured at most 307 pt at 24 pt Figtree Regular. The checker's Max for hint keys becomes 28. Narrative's new `FORECAST_HINT` is "Peaks {window}".

---

## 12. Events and "while you were away"

### Tiers

| Tier | Form | Where | Stays | Buttons | Caps |
|---|---|---|---|---|---|
| `info` | Toast: ink plate, cream text, icon, and a › chevron when the journal exists | Under the HUD plate | 2.5 s + 70 ms per character, at most 7 s. Until dismissed if "Keep messages on screen" is on | none. Tap opens its journal entry (title 26, body 200, from narrative-designer). Swipe up dismisses. In the vertical slice, which has no journal, tap dismisses | 1 visible. Queue of 3 (the oldest drops to the journal). 1.2 s gap between toasts. At most 4 live toasts a day (game-mechanics); the rest are logged only |
| `nudge` | Card | Above the action bar | Until acted on or dismissed | ≤ 2, stacked, primary at the bottom | 1 visible. At most 2 a day. None in quiet hours, 22:00 to 08:00 (game-designer) |
| `attention` | Half sheet | Bottom | Until acted on. Close X only if it's safe to defer | ≤ 2, stacked, primary at the bottom | At most 1 waiting, ever (vision.md) |

**Queue rules (agreed with game-designer):**
- Nothing interrupts an open sheet, the feed sequence, the smell moment, inspection or the time-lapse. That includes `attention`.
- The queue releases 600 ms after the main screen goes idle, in priority order: attention, then nudge, then info.
- Only one tier presents at a time, except that a toast may show while a card is up.
- Items dropped by the caps still go to the journal. Drop order: ambient first, then merged duplicate info, then the oldest info.
- Phase 5: the one-time warning-alert offer card (§21.10) joins this queue after `attention` and before `nudge`. It sits outside every cap.

**Vertical slice events (game-designer):**

| Event | Tier |
|---|---|
| `first_rise` | info |
| `peaked_while_away` | info |
| `hungry_again` | nudge, with "Feed now" |
| `hooch_forming` | info (its choice lives in the feed sheet) |
| `back_to_strength` | info |
| `warning_signs` | attention. Primary (bottom): "Look first", which opens the `surface` check (§10). Secondary: "Feed it now" (narrative-designer, after the scientist's safety review) |
| `mold_found` | attention. Built in the slice behind the debug time scale (D-017) |

**`mold_found`** (events-catalog §4.9, game-mechanics §1, D-023):
- When the sheet opens, the camera moves to a close-up of the colony.
- Primary: "Discard it". The sheet's content is replaced by a confirmation: "Discard {name}?", with the buttons "Discard" and "Not yet" (`MOLD_CONFIRM_*`). "Discard" starts the ceremony: the jar is emptied and washed, a memorial page is added to the journal, and a fresh start is offered (narrative.md §9.2).
- Secondary: "Not yet". It closes the sheet so the player can look and read.
  - Inspect and Journal still work.
  - The discard card (§4) stays above the bar until the player discards.
  - There's no Close X.
- Discarding from the main screen takes 2 taps: "Discard it" on the card, then "Discard" in the confirmation.

### Return flow

Triggered when the player has been away ≥ 60 min and something changed (game-designer).

1. **Time-lapse.** 3 to 6 s, replayed from the sim's offline catch-up, so it shows only what the sim produced. The HUD hides, and a small plate reads "While you were away". A "Tap to skip" pill sits in the E zone, and a tap anywhere skips. Reduce motion: a before still and an after still, 1.2 s each, crossfaded.
2. **Summary card.**
   - It holds a heading, up to 3 moment rows (icon + text), and a "Now" row that reuses the status word and hint, so there's no new copy. Times are fuzzy, with no digits.
   - It's non-modal. Tapping any action dismisses it, so the common path costs no extra tap.
   - Settings has "Show time-lapse on return" (default on). With it off, the summary card still shows, so the record of the absence is never lost (game-designer).
3. **Main screen**, with at most one nudge card or one attention sheet.
   - If an attention event is pending, the summary card is skipped. Its rows appear at the top of the attention sheet instead. This keeps "Feed now" at 3 taps (§7).

---

## 13. Environment sheet

The scope follows game-designer:
- P0: 3 locations (`counter`, `warm_spot`, `fridge`).
- P1: `window_sill` (shown as a cool spot) and `proofing_box`, the only dial, 24 to 30 °C.
- Temperature is read-only and derived from location. Humidity isn't shown.
- No cover row in the MVP: cover is P2, because cloth is strictly worse and a tight lid has no real cost (game-designer, from scientist v1). No containers in the MVP either.

**Phase 4: 5 places.** A fit sheet (§3), so the jar stays in view while it moves and the light changes.

```
 390 × 844, 100% text, all 5 unlocked, proofing box selected (sheet 454 pt, 54%)
┌─────────────────────────────────────┐
│ ▬▬                                  │
│ Where it lives                  (✕) │  header 56
│ ┌─────────┐ ┌─────────┐ ┌─────────┐ │  OptionCards, 3 across, 111 × 112, 8 apart
│ │ Fridge  │ │ Window  │ │ Counter │ │  label 16 semibold (≤ 2 lines)
│ │A long   │ │ sill    │ │Usual    │ │  sub LOC_*_SUB, ink_muted 16
│ │ pause   │ │Slower   │ │ pace    │ │
│ │  4 °C   │ │ rise    │ │ 22 °C   │ │  PLACE_TEMP_C
│ └─────────┘ └─────────┘ └─────────┘ │
│ ┌─────────┐ ┌─────────┐             │  row 2, left-aligned
│ │Warm spot│ │Proofing✓│             │  selected: 3 pt accent border + ✓ badge
│ │ Faster  │ │ box     │             │
│ │ 26 °C   │ │ 28 °C   │             │  shows the dial's value
│ └─────────┘ └─────────┘             │
│ Warmth          [ − ]  28 °C  [ + ] │  only while proofing box is selected: 12 + 48
│ [              Done               ] │  footer 12 + 52 + safe bottom + 8
└─────────────────────────────────────┘
```

| Rule | Value |
|---|---|
| Order | Cool to warm, so the grid reads like a thermometer and teaches "warmer is faster" without a number: `fridge`, `window_sill`, `counter`, `warm_spot`, `proofing_box`. Locked places are not shown (progression §3), so the slice's 3 read Fridge, Counter, Warm spot |
| Grid | 3 across at 100% and 125%, 2 across at 150%. **Also 2 across whenever 3 can't hold a card's longest word** (measured, as in §8.1). Today that's only the SE at 125% (T3, df5a16a). The last row is left-aligned. Every card in a row shares the tallest height **and the same width** (the row's width minus gaps, divided by the column count): the longest word picks the column count, never a card's own width. The panel never exceeds the screen minus the gutters |
| Card | OptionCard (§17): label `LOC_*`, sub `LOC_*_SUB`, temperature `PLACE_TEMP_C`. Text only, no illustration in the MVP |
| Selected | 3 pt accent border + ✓ badge. Never color alone |
| Apply | A tap applies at once, with no confirmation. The jar moves to its spot behind the sheet and the light shifts (art §19). The first fridge move fires `off_to_nap` after the sheet closes |
| Proofing box dial | Appears under the grid while `proofing_box` is selected: `PLACE_DIAL_LABEL` at the left, a Stepper (§17) at the right, 24 to 30 °C in 1 °C steps, value `PLACE_TEMP_C` (20 semibold). The sheet grows by 60 pt over 220 ms `CUBIC` `EASE_OUT` (reduce motion: instant). The new value applies 300 ms after the last step, so holding + sends one action. At 24 or 30, that button is disabled and gives a light tick. Many quick changes merge into one journal line (OD-22, T1) |
| Heights at 100% | 17e: 3 places 274 (32%); 5 places 394 (47%); with the dial 454 (54%). SE: 5 with the dial 420 (63%), under its 479 cap |
| Larger text | 125%: labels like "Proofing box" and "Window sill" wrap; cards about 153 tall; 5 + dial = 536 on the 17e. 150%: 2 across, 3 rows of about 118; 5 + dial = 600 on the 17e (under 629). The SE scrolls at 150% |
| Taps | Move to the fridge: Place → Fridge → Done = 3. Proofing box at 28 °C: Place → Proofing box (opens at its last value, default 26) → + → + → Done = 5 |

- Temperature is read-only and shown in °C next to a word on the card (the sub). °F is P2.
- Humidity, containers and covers stay out of the MVP (D-018, D-019).

---

## 14. Journal, settings, onboarding

### 14.1 Journal and traits

The journal is a full sheet: a **starter card** at the top, then the timeline grouped by day (feeds, smells, inspections, events, away summaries, memorials). Advanced numbers live here, never on the main screen.

```
┌ Journal ─────────────────────── (✕) ┐
│ ╭─────────────────────────────────╮ │  starter card: surface_alt, radius 20, padding 16
│ │ Bramble                         │ │  name, Fraunces 30 (display), auto-fit (§17)
│ │ Since Nov 6, 2026               │ │  JOURNAL_CHAPTER_SINCE, ink_muted 16
│ │ The patient type              › │ │  trait row, 44 tall. Only after the reveal
│ │ [ Rename ]                      │ │  SecondaryButton, JOURNAL_RENAME_BTN
│ ╰─────────────────────────────────╯ │
│ Nov 26, 2026                        │  timeline
```

**Where a revealed trait shows** (traits change wording only, never biology, narrative §7.1):

| Place | What | Copy |
|---|---|---|
| The reveal | The `trait_revealed` info toast, with a › that opens its journal entry | `TRAIT_*_REVEAL_TOAST`, `TRAIT_*_JOURNAL_TITLE` / `_BODY` |
| The journal's starter card | One row: the trait's title, ink 16 semibold, with a › chevron. A tap scrolls the timeline to the trait entry and flashes it (surface_alt, 600 ms; reduce motion: scroll only). If the entry was dropped by the journal cap, the row has no chevron and does nothing. After a drift (progression §5), it shows the new dominant trait | `TRAIT_*_JOURNAL_TITLE` |
| The memorial page | The "Character" stat | `MEMORIAL_STAT_TRAIT`, `TRAIT_*_NAME` |
| Wording | The trait variants narrative lists (feed reaction, `off_to_nap`, fridge-out, `peak_now`, epitaph) | narrative §7.3 |
| **Never** | The main screen, the status pill, hints, smell, inspection, warnings | progression §8 |

Before the reveal there is no trait row at all, never an "unknown" placeholder.

### 14.2 Rename

| Step | Spec |
|---|---|
| Open | Journal → Rename. The rename page **replaces** the journal's content (no sheet over a sheet). Header: ‹ (48) and `JOURNAL_RENAME_TITLE` |
| Field | TextField, prefilled with the current name, all text selected, keyboard open at once (the player came here to type). Max 16 characters after trimming, the same character filter as naming (narrative §6.1) |
| Buttons | `NAME_BTN_SUGGEST` (TextButton) under the field. `NAME_BTN_CONFIRM` (primary) pinned at the bottom, which sits on top of the keyboard while it is open. The return key also confirms |
| Empty or unchanged | Confirm keeps the current name, writes nothing and goes back. Never an error |
| Confirm | `RenameAction`, then the journal line `JOURNAL_LOG_RENAME`. Back to the journal: the new name on the starter card crossfades in (250 ms + one 1.06× pulse; reduce motion: crossfade only) with a medium haptic. No toast, because the journal is still open |
| Back | ‹ or a swipe down returns to the journal with no change |
| Taps | Journal → Rename → (type) → "That's its name" = 3 + typing |

Rename lives only in the journal, the starter's own page (narrative §6.1). Settings has no rename row.

### 14.3 Settings

Full sheet, one row each, in this order. Dividers (outline, 1 pt) separate the 3 groups, with no section titles, so no new copy.

| # | Row | Control | Key | Default | Behavior |
|---|---|---|---|---|---|
| 1 | Text size | 3 chips | `SETTINGS_TEXT_SIZE`, `_STANDARD`, `_LARGE`, `_LARGEST` | Standard | As built |
| | divider | | | | |
| 2 | Vibration | Toggle | `SETTINGS_HAPTICS` ("Vibration") | On | Turning it on plays one medium pulse and `ui_toggle_on` as a preview. Off means no `vibrate_handheld` call at all |
| | divider | | | | |
| 3 | Reduce motion | Toggle | `SETTINGS_REDUCE_MOTION` | Off | As built |
| 4 | Keep messages on screen | Toggle | `SETTINGS_KEEP_MESSAGES` | Off | As built |
| 5 | Time-lapse on return | Toggle | `SETTINGS_TIME_LAPSE` (**new**) | On | The existing `show_time_lapse` field. Off still shows the summary card |
| 6 | Warning alert | Toggle + one note line | `SETTINGS_WARNING_ALERT`, `_NOTE` | Off | T1's `notifications: bool = false` field. The row shows only once D-057's iOS plugin is wired. Turning it on is the only thing that asks for iOS notification permission: never at launch, never in onboarding. **Phase 5: moved to row 2, with its 5 permission states (§21.5)** |
| | Done | SecondaryButton, pinned | `UI_DONE_BTN` | | |

- **No Sound or Volume rows (D-081, the user's call).** The phone's silent switch and volume buttons control the game's sound. The Phase 4 rows 2 (Sound) and 3 (Volume) are removed, and the rows above are renumbered.
- **Settings fields** are T1's, as data-models §9.1 records them, including `notifications: bool = false`. D-081 removes `sound` and `master_volume`. An old save that still has them loads quietly and ignores them.
- **Sounds** for every new Phase 4 haptic moment are in `audio-direction.md` §3 (sound-designer).
- **iOS audio session: Ambient.** Since D-081 this is the game's only sound control. The game obeys the ring/silent switch, follows the volume buttons, and mixes with the player's own music or podcast, as a calm game should. AC-22.12 checks `audio/general/ios/session_category` (Ambient) and `audio/general/ios/mix_with_others` (true). MAN-D5 checks the silent switch, the volume buttons and haptics on the iPhone.
- Out of Phase 4: "Replay tutorial" (cut, §20).
- **Phase 5 (§21.1):** the rows are reordered into 6 groups. The warning alert is now row 2, and Privacy, Credits and licenses, and Erase all data are added at the end. "Erase all data" is §21.2, the privacy page §21.3, and credits and licenses §21.4.
- There are no accounts.

### 14.4 Onboarding, beats B1 to B8

The beats, their order and the words are game-designer's and narrative's (game-design §3, narrative §8). Play order: B1, B2, B3, B5, B6, B4, B7, B8. Target: under 8 minutes (D-093), 11 taps minimum, one thing at a time.

**What the jar is.** Before naming, the session holds an unnamed starter. During B1 to B5 it must look and smell **freshly fed** (M. fed it shortly before): flat and smooth at the band, `wet_flour`, a few small bubbles, because B3's and B5's coach lines describe that (narrative §8 setup). B6 plays `Demo.run()` on a **temporary copy** (architecture §5.5). B4's confirm adopts the copy's at-peak state and creates the save. How T1 provides the freshly fed tour state is T1's call (§20).

**Tour-wide rules.**

| Rule | Spec |
|---|---|
| HUD | The unnamed variant (§4) until B4. The pill is inert and shows no "new" dots during the tour. The ⚙ stays usable, so text size can be set at any point |
| Pages | Onboarding pages are fit sheets with no ✕ (they must be answered). The header's right slot holds the ⚙ (48) instead. It swaps the page for Settings and restores the same page when Settings closes (no sheet over a sheet) |
| Action bar | Visible from B2. Buttons the current beat doesn't use are dimmed to 40% and inert. Tapping one shakes the current coach mark (6 pt, 200 ms; reduce motion: the ring flashes once). From B8's journal coach on, the bar is fully active |
| Events | Held until the tour ends (treated like an open sheet, §12). No time-lapse or away summary ever shows while the starter has no name (EC-26) |
| Coach marks | §17 CoachMark. One at a time. **Do** coaches ("Tap Smell") advance when the player does it. **Read** coaches advance on a tap anywhere, or after 2.5 s + 70 ms per character (at most 7 s). With "Keep messages on screen" on, only on a tap. While a read coach shows, a full-screen `STOP` layer takes that tap, so it never also pokes or orbits (like the time-lapse skip layer, architecture §9) |
| Placement | Never over the starter. Over the main screen: in the card slot above the bar, or the toast slot under the HUD when a card is up. With a sheet open: in the jar band just above the sheet, with no pointer; the target inside the sheet gets the spotlight ring |
| Skip tour | A TextButton on every coach mark (`ONBOARD_SKIP_TOUR_BTN`, **new**), and the tertiary button on the B6 page. Not on B1 (it has "I know starters") or B4 (one tap confirms) |

**Beats.**

| Beat | Screen and layout | The jar | Advances when | Taps |
|---|---|---|---|---|
| **B1 Arrival** (0:00) | No HUD and no bar at first. At 1.6 s the note page rises: `ONBOARD_NOTE_TITLE`, `_BODY`, secondary "I know starters" above primary "Show me around" (both E zone) | Freshly fed, breathing. The camera starts at yaw −25°, pitch +20° and eases home over 2.4 s, `SINE` in-out (inside the orbit limits, so the kitchen wall covers it, D-049). A folded note under the band is not built this round (§20). Reduce motion: starts at home, the page fades in at 0.6 s | Either button | 1 |
| **B2 Look** (0:20) | HUD (unnamed) and the bar fade in (300 ms). Do coach `ONBOARD_LOOK_COACH` in the card slot, with a drag cue: a 24 pt surface dot sliding 60 pt left and right twice (reduce motion: static ‹ › icons) | Orbit, pinch, pokes and tinks all work | 90° of total orbit (summed), or 10 s. Then the read coach `ONBOARD_LOOK_DONE` | 0. Gestures are optional (§16) |
| **B3 Smell** (0:50) | Do coach `ONBOARD_SMELL_COACH`; spotlight on Smell, which pulses 1.0 to 1.06 every 1.2 s (reduce motion: ring only) | The smell moment (§9): lid tips, slow lazy wisps | The `wet_flour` card shows with its meaning line and "New smell" ribbon, and no auto-hide in the tour. 1.5 s later the read coach `ONBOARD_SMELL_AFTER` shows in the toast slot. A tap anywhere dismisses both | 2 |
| **B5 Inspect** (1:20) | Do coach `ONBOARD_INSPECT_COACH` on Inspect. In the sheet, the spotlight moves to Bubbles; other chips are dimmed and inert | The `bubbles` close-up (§10): a few small bubbles | The result shows (observation + meaning). Done, ‹ then Done, or a tap above | 3 |
| **B6 Time-lapse** (1:50) | Page: `ONBOARD_TIMELAPSE_TITLE`, `_BODY`, primary `_BTN` ("Watch"), tertiary "Skip tour". Then the demo: the HUD shows each frame's status (pill and hint change with the status animation and a light haptic); a `ONBOARD_TIMELAPSE_BADGE` ink plate centered under the HUD; a Skip pill (`FEED_SKIP_ANIM_BTN`) in the card slot; the bar is dimmed | Demo frames from the band to the peak: bubbles grow, a dome forms, the band stays put, the light follows the demo's clock. 90 to 120 s (BT-12). **Orbit and pinch stay on** (unlike the return time-lapse; T2). At `at_peak` it stops, idles, and the camera eases to the `height` framing (500 ms). Skip: a 400 ms crossfade to the peak frame | The read coach `ONBOARD_TIMELAPSE_PEAK`, pointing at the dome. The demo marks no state as seen | 1 (+1 to skip) |
| **B4 Name** (3:50) | Page: `NAME_TITLE`, `NAME_BODY`, the field prefilled with the first suggestion. The keyboard does **not** open by itself, so the peak stays in view and 1 tap accepts. Tapping the field opens it with the text selected. Primary `NAME_BTN_CONFIRM`, TextButton `NAME_BTN_SUGGEST`. ("Pick for me" is only after a discard, D-047) | Holding at the peak | Confirm: `Session.adopt_starter(state, name)`, the save is made. The HUD's name row grows in (280 ms) with the name. `NAME_DONE_TOAST`, medium haptic | 1 |
| **B7 First feed** (4:30) | **6D:** do coach `ONBOARD_FEED_COACH` on Feed (only while `at_peak`), then the free counter with narrated usual moves (**§25.10**). The feed sheet and its coaches are gone (D-115) | The jar on the scale at the counter. Any order, any amounts, by hand or by buttons. "Do it for me" plays the first feed in full (no Skip). During the settle beat the camera holds the `height` framing | The lid goes on, then the read coach `ONBOARD_FEED_DONE`, pointing at the band | 2 (Feed, Do it for me), or by hand |
| **B8 Handoff** (6:00) | Page: `ONBOARD_HANDOFF_TITLE`, `_BODY` (with the forecast's `{window}`), primary `_BTN`. Then read coaches `ONBOARD_HANDOFF_FRIDGE` (spotlight on Place) and `ONBOARD_HANDOFF_JOURNAL` (spotlight on Journal). The bar goes fully active with the second | Freshly fed at the new band. The hint shows the forecast (§11.1) | The last coach. The tour ends: events are released and "new" dots begin. T1 writes the Day one page | 1 |

**Skip paths.**

| From | "Skip tour" does | Onboarding path |
|---|---|---|
| B1 | "I know starters": B4 naming → the counter with no tour coaches, only `COUNTER_COACH_FIRST` (an at-peak starter, mechanics §8.1; §25.10) → `ONBOARD_SKIP_DONE` toast. Unlocks every P0 and P1 option (progression §3). 3 taps | `skip` |
| B2, B3, B5, or B6 before the peak | Closes any card or sheet, then the same as B1's skip | `skip`. Whether this also unlocks everything is an open decision (§20); I recommend not |
| B6 at the peak | B4 → the counter with no tour coaches, only `COUNTER_COACH_FIRST` (§25.10) | `tour` (the player watched the rise) |
| B7, B8 | Removes the remaining coaches. The open counter or page stays | unchanged |

**Interruptions.**

| What happens | Result |
|---|---|
| Background or kill before B4 | Only a **nameless** starter is saved (`is_first_run()` stays true). The next launch starts at B1, with **no time-lapse and no "while you were away"**: a starter with no name never gets a return flow (EC-26). The starter adopted at B4 is fresh at that moment, however long the gap was |
| After B4, before the first feed | Next launch: if the starter is still `at_peak`, resume at B7 with its coach. Otherwise end the tour, because no coach may say "at its peak" when it isn't. The return flow runs as usual |
| During or after B7 | The rest of the tour is dropped |

### 14.5 The empty jar

The empty jar is a real state (D-059): the discard is committed at "Discard", and "Not today" on the restart page leaves a clean jar.

| Part | Spec |
|---|---|
| Reached by | The restart page's `RESTART_BTN_LATER` ("Not today"), or launching while empty. No time-lapse and no away summary: nothing happened |
| HUD | The empty variant (§4): `EMPTY_JAR_TITLE` in the name row, ⚙, no pill, no hint |
| Jar (art-director, confirmed) | Clean, washed, empty glass with the lid on. No band, no starter, no streaks, no breathing or bubbles. T2 hides the starter, liner and band, so no new asset. The jar **stays in its current place** (an empty jar in the proofing box still shows the box), with the same light. Orbit, pinch, double-tap reset and glass tinks work. Day and night continue |
| Card | Above the bar, can't be dismissed (like the discard card, §4). Body `EMPTY_JAR_BODY`, primary `RESTART_BTN_YES` ("Start again"). It rises 600 ms after the restart page closes (card in, 280 ms) |
| Action bar | Feed, Smell, Inspect and Place are locked: dimmed with the 12 pt lock badge, as for `moldy`. A tap shows the toast `REASON_EMPTY_JAR` (**new**). Journal works: the closed chapter and its memorial page |
| Events | None. There's no starter |
| Start again | Opens naming in its restart version: `NAME_BTN_PICK` ("Pick for me") picks the current suggestion and confirms in 1 tap (D-047). The restart story page is not shown again: the player already read it before choosing "Not today" |
| New starter | The jar fills: a 600 ms crossfade from empty to the new starter with `starter_new` (0.9 s, played by T2 from the fill animation), then the band snaps on with `band_snap` and a firm haptic. Reduce motion: a 300 ms crossfade. First restart: M.'s spare, cold `dormant`; later ones: a friend's starter, freshly fed, at its peak (the `restart` preset, 150 g; mechanics §8.2, game-copy §3.10). The HUD returns to normal |
| Taps | "Start again" → "Pick for me" = 2 |

---

## 15. Motion and haptics

| Element | Duration | Easing (Godot Tween) | Reduce motion |
|---|---|---|---|
| Sheet open | 300 ms | `TRANS_CUBIC`, `EASE_OUT` | 150 ms fade |
| Sheet close | 220 ms | `TRANS_CUBIC`, `EASE_IN` | 120 ms fade |
| Scrim | with the sheet, ink at 0% → 30% | linear | same |
| Card in / out | 280 / 200 ms, 24 pt slide + fade | `CUBIC` out / in | fade only |
| Toast in / out | 220 / 180 ms, 12 pt slide + fade | `CUBIC` out / in | fade only |
| Button press | scale 0.96: 80 ms in, 120 ms out. B's sticker buttons (Primary, Secondary, the raised Feed) instead move 3 pt down onto a 1 pt drop edge, instantly (§26.2.1, D-133) | `QUAD`, `EASE_OUT` | color change only (the sticker buttons' still twins: the fill 8% darker) |
| Chip select | 120 ms | `QUAD`, `EASE_OUT` | instant |
| Status change | 250 ms crossfade + one 1.06× pulse | `BACK`, `EASE_OUT` | crossfade only |
| Camera: double-tap reset | 350 ms | `CUBIC`, `EASE_OUT` | 150 ms crossfade cut |
| Camera: inspect or "Show me" | 500 ms | `CUBIC`, `EASE_IN_OUT` | 200 ms crossfade cut |
| Camera: a view into the jar (§10, D-079) | The lid leads the camera by 0.25 s, then the camera's move. It arrives in about 0.73 s | as above | the lid and the camera cut together |
| Camera: smell dolly | 600 ms in, 400 ms out | `SINE`, `EASE_IN_OUT` | none |
| Camera: reframe above a sheet | 300 ms, matches the sheet | `CUBIC`, `EASE_OUT` | instant |
| Orbit inertia / idle return | τ 250 ms / 1,500 ms | exponential / `SINE` | off / off |
| **Phase 4** | | | |
| HUD tuck out / back (§3) | 180 ms, fade + 12 pt rise / 240 ms | `CUBIC` in / out | fade only, 120 ms |
| HUD variant height change (§4) | 280 ms | `CUBIC`, `EASE_OUT` | instant |
| ChoiceTile select (§8) | 120 ms color; press 0.96× (80 / 120 ms) | `QUAD`, `EASE_OUT` | instant, color only |
| Fit sheet height change (place dial, §13) | 220 ms | `CUBIC`, `EASE_OUT` | instant |
| "What it means" reveal (§10) | 180 ms fade + 180 ms height | `CUBIC`, `EASE_OUT` | instant |
| Coach mark in / out | 220 ms fade + 8 pt rise / 160 ms fade | `CUBIC` out / in | fade only |
| Spotlight ring | scales 1.15× to 1.0× over 300 ms, then opacity 100% to 60% and back every 1.6 s | `CUBIC` out, then `SINE` | static ring |
| Onboarding B1 camera | 2,400 ms from yaw −25°, pitch +20° to home | `SINE`, `EASE_IN_OUT` | starts at home |
| B6 demo skip | 400 ms crossfade to the peak frame | linear | same |
| Empty jar fills (§14.5) | 600 ms crossfade, then the band snaps | linear, then `BACK` out | 300 ms crossfade |
| **Phase 5** (§21) | | | |
| HUD plate height (§21.6) | 280 ms. Leaving rows fade 0 to 100 ms, entering rows fade 120 to 280 ms | `CUBIC` `EASE_OUT` (fade out: `EASE_IN`) | height instant, 120 ms crossfade |
| Sheet sub-page forward / back (§21.1) | 200 ms crossfade + 16 pt slide from the right / left | `CUBIC`, `EASE_OUT` | 150 ms crossfade |
| Erase cover (§21.2) | in 400 ms, hold ≥ 300 ms until the jar has drawn, then the launch reveal | `SINE`, `EASE_IN_OUT` in | in 200 ms |
| Launch cover reveal (§21.11) | hold until the first jar frame has drawn (at most 3 s), then a 500 ms fade | `CUBIC`, `EASE_OUT` | 200 ms crossfade |
| Alert toggle thumb (§21.5) | 120 ms on; 200 ms back to Off after a denial | `QUAD` out; `CUBIC` in-out | instant |
| Denied note and button reveal (§21.5) | 180 ms fade + 180 ms height | `CUBIC`, `EASE_OUT` | instant, note crossfades 120 ms |

**Reduce motion** turns off decorative and camera motion: dollies, inertia, idle drift, slides, pulses, wisp motion, parallax and ambient motes. It keeps sim-driven content: the starter rising, bubbles and hooch. That content is information, and it moves slowly.

**Haptics** (the setting defaults on). `Input.vibrate_handheld(ms, amplitude)`. The amplitude argument has existed since Godot 4.3. Android needs the VIBRATE permission.

| Level | Call | Used for |
|---|---|---|
| light | 10 ms, 0.3 | taps, chip select, stepper ticks, stir ticks, pokes |
| medium | 20 ms, 0.6 | flour landing, smell inhale peak |
| firm | 35 ms, 1.0 | band snap (feed complete), discard ceremony |

**iOS levels are judged on the user's iPhone 13 Pro in Phase 4 (D-059).** iOS amplitude is untested. If the three levels don't feel distinct there, iOS keeps the medium and firm moments as one fixed pulse and skips the light cues, and an iOS haptics plugin is considered only if that feels poor (D-059). Every haptic moment also has a sound, so players with haptics off lose nothing. Phase 4 adds: a medium pulse when Vibration is turned on, a medium pulse on naming, a light tick per status change in the B6 demo, and a firm snap when the empty jar fills.

---

## 16. Accessibility

| Requirement | Spec |
|---|---|
| Touch targets | 48 × 48 standard, 44 × 44 absolute minimum, and hit areas never overlap. Bar slots are at least 64 × 64. The compact feed sheet's inline tiles (Hooch, Water) are 44 tall, the minimum, 6 apart; every other tile is taller |
| Text size | Body is at least 16 pt at 100%. Three in-app sizes: Standard 100%, Large 125%, Largest 150% (type scale in §17). Godot 4.7.2 has no OS text-size API (spike, doctool), so the in-app setting is the only control |
| Contrast | Text ≥ 4.5:1, non-text (icons, borders, focus) ≥ 3:1. Computed in §16.1. No text sits straight on the 3D scene |
| Status | Never color alone: icon shape + word + tone (§11). Selected states add a ✓ or a filled icon. Disabled controls show a reason |
| Motion | Reduce motion setting (§15). `DisplayServer.accessibility_should_reduce_animation()` exists but is implemented only on macOS and Windows (spike), so phones get the in-app toggle |
| Haptics | Can be turned off. Never the only cue |
| Timing | "Keep messages on screen". Nothing auto-confirms. The time-lapse is skippable |
| Gestures | All optional. No required hold, multi-finger gesture or path-drag. Mix is a tap |
| Screen readers | **No screen-reader work for now (D-055, which supersedes D-012).** We stay on Godot 4.7.2. The existing `accessibility_name` labels stay as they are; new Phase 4 controls set one only where an existing key fits, with no new copy or tests for it. Everything else in this table is visible accessibility and still applies |
| Older and less tech-fluent players | Plain words, one idea per message, no jargon on the main screen (baker's terms appear in the journal and get explained there), no hidden menus, and a visible Done on every sheet |

### 16.1 Color roles and measured contrast

art-director adopted these hexes unchanged as the UI palette (art-direction.md). The accent is the deep sibling of the scene's sage. The ratios come from the WCAG 2 relative luminance formula, computed in Python, not eyeballed.

| Role | Hex | On | Ratio | Need |
|---|---|---|---|---|
| ink (text) | #33241A | surface #FBF6EC | 13.85 | 4.5 ✓ |
| ink | #33241A | surface_alt #F1E7D6 | 12.17 | 4.5 ✓ |
| ink_muted (hint, secondary) | #6A5444 | surface | 6.58 | 4.5 ✓ |
| ink_muted | #6A5444 | surface_alt | 5.78 | 4.5 ✓ |
| on_accent (button label) | #FFFCF5 | accent #4F6B47 | 5.81 | 4.5 ✓ |
| accent (button, selected) | #4F6B47 | surface / surface_alt | 5.53 / 4.86 | 3 ✓ |
| outline (borders, tracks) | #8A7461 | surface / surface_alt | 4.10 / 3.61 | 3 ✓ (first try #9A8470 failed at 2.90) |
| disabled text | #8F7D6E | surface | 3.66 | exempt; kept ≥ 3 |
| toast text | #FBF6EC | ink #33241A | 13.85 | 4.5 ✓ |
| tone good / watch / care / stop / rest | #4F7A45 / #8A6414 / #6E4F12 / #8E2B22 / #4E6A80 | surface | 4.64 / 4.98 / 6.99 / 7.74 / 5.27 | 3 ✓ |
| tone good / watch / rest | same | surface_alt (pill fill) | 4.08 / 4.38 / 4.64 | 3 ✓ |
| care icon / ink on care tint | #6E4F12 / #33241A | #F4E4BE (`unhealthy` pill fill) | 5.98 / 11.85 | 3 ✓ / 4.5 ✓ |
| on_accent on stop (`moldy` pill) | #FFFCF5 | #8E2B22 | 8.14 | 4.5 ✓ |

The first draft's terracotta care tone (#A4482C) was dropped: it was red-family.

**Night surface** (the scene follows the local time of day; darkest backdrop about #1A1310, per art-director): sheets and cards switch to `surface_night` #EDE3D2 to cut glare, and the HUD plate uses it at alpha 0.94. The switch cross-fades on the same blend factor as art-director's evening preset (art-direction.md §3).

| On surface_night #EDE3D2 | ink | ink_muted | accent | outline | good / watch / care / rest / stop | disabled |
|---|---|---|---|---|---|---|
| Ratio | 11.73 | 5.57 | 4.68 | 3.48 | 3.93 / 4.22 / 5.92 / 4.47 / 6.56 | 3.10 |

The night plate at 0.94 over #120C08 gives ink 10.37 and ink_muted 4.93. That passes, but with the least margin of any pairing, so don't go dimmer.

**HUD plate over the 3D scene.** Surface at alpha a, blended over the worst-case backgrounds:

| Background | ink at a = 0.88 | ink_muted at a = 0.88 | ink_muted at a = 0.80 |
|---|---|---|---|
| white highlight | 13.95 | 6.63 | 6.69 |
| mid-brown wood #6B4A30 | 11.53 | 5.47 | 4.84 |
| night kitchen #120C08 | 10.71 | 5.09 | **4.21 ✗** |

So the **plate alpha is at least 0.88**. For reference, bare ink on mid-brown wood is 1.88, and on the night kitchen it's 1.30. Bare text fails.

Checked against the real scene colors in `art/blender/scripts/build_jar.py`, darkest is #5B4B3D: the plate at 0.88 gives ink 11.49 and ink_muted 5.46. Bare ink on that color is 1.79.

The five tones have nearly equal luminance (0.13 to 0.16), so they can't separate states by lightness for color-blind players. That's acceptable only because the icon shape and word always carry the meaning.

---

## 17. Component inventory (Godot Theme)

Every component is a themed Control. Default Godot styles never ship. Sizes are at 100% text. Labels grow with text size, and containers grow with them.

| Component | Size | Look | States |
|---|---|---|---|
| PrimaryButton | height ≥ 56, full sheet width | accent fill, on_accent 17 semibold, fully rounded | normal, pressed (0.96×, fill −8% lightness), focused (2 pt ink ring + 2 pt gap), disabled (surface_alt fill, disabled text, reason line below) |
| SecondaryButton | height ≥ 52 | 1.5 pt outline, ink label | same |
| TextButton ("Later", "Got it") | height ≥ 44, width ≥ 64 | ink_muted label, no fill | normal, pressed (surface_alt fill), focused |
| IconButton (⚙, ✕, ‹) | 48 circle | surface plate at 88%, icon 24 ink | normal, pressed, focused |
| ActionBarButton | ≥ 64 × 64. Fills the 72 plate (67 × 72 on 375) | icon 28 + label 14 semibold, drawn by the button itself | normal, pressed, open (filled icon + 4 pt accent pill under the label), emphasized (halo + dot badge), locked (disabled color + 12 pt lock badge; a tap shows the reason, Phase 3) |
| Plate (HUD, action bar) | HUD about 144, bar 72 | surface (or surface_night) at alpha ≥ 0.88 (0.94 at night), radius 24 / 28. Phase 4 (D-043): a soft shadow, ink at 10%, y 4, blur 16 (T3's proposal) | day, night |
| StatusPill | height ≥ 44 (it's a touch target, D-043). Accessibility name: the status word; description: `STATUS_A11Y` | surface_alt fill, tone border 2 pt, tone icon 24, ink word 17 semibold | normal, pressed, new (10 pt dot), peak glow, care (3 pt border, filled icon, #F4E4BE fill), stop (stop fill, cream word and icon) |
| Chip | height ≥ 48 | surface_alt fill, outline 1.5 pt, ink 16 semibold | rest, pressed, selected (accent fill, on_accent label, ✓ icon), disabled |
| OptionRow (ratio) | ≥ 64, full width | radio ring 22 + title 17 semibold + sub 16 ink_muted | rest, selected (filled ring + ✓ + "last time" tag), pressed |
| OptionCard (location) | ≥ 104 × 112 | illustration + label + sub | rest, selected (3 pt accent border + ✓ badge), pressed |
| Sheet (peek / half / full) | 42% / 60% / full | surface, top radius 24, grabber 36 × 5 | opening, open, dragging, closing |
| Scrim | full screen above the sheet | ink at 30% | n/a |
| Card | full width − 32, padding 20 | surface, radius 20, shadow y 8 / blur 24 / ink at 18% | entering, shown, exiting |
| Toast | full width − 32, padding 16 | ink plate, surface text 16, icon 24, radius 16 | entering, shown, exiting |
| Stepper | [−] value [+], each 48 | outline buttons, value 20 semibold | rest, pressed, at limit (button disabled + light tick), repeats at 8/s after 400 ms |
| Slider (unused: D-081 removed Volume, its only use) | track 6, thumb 28 (hit 48) | track surface_alt + outline, fill accent | rest, dragging (value bubble), focused, disabled. Snaps with a light tick |
| Toggle (settings) | row ≥ 52, switch 51 × 31 | on: accent with ✓ in the knob; off: outline track | on, off, pressed, focused, disabled |
| TextField (name) | ≥ 52 | outline 1.5 pt, ink 17, focus ring | empty, focused, filled, error (icon + message) |
| CoachMark | ≤ 280 wide, padding 16, radius 16 | ink plate, surface text 16, a 12 pt pointer (none when it sits above a sheet). Spotlight ring on the target: 3 pt surface color with a 1 pt ink outer stroke, so it holds 3:1 on light and dark scenes. "Skip tour" TextButton inside, bottom-right, 44 tall, surface label (13.85:1 on ink) | entering, shown, shaking (a dimmed control was tapped), exiting |
| SkipPill (time-lapse, feed, B6 demo) | 48 tall | surface plate at 88%, ink 16 | shown |
| **Phase 4** | | | |
| ChoiceTile (feed sheet) | Equal widths in a row, 6 apart. Min 44 tall, padding 8. All tiles in a row share the tallest height | Rest: surface_alt fill, 1.5 pt outline, ink title 16 semibold (centered, wraps at words, ≤ 2 lines, 3 at 150%), optional sub line 16 ink_muted. Selected: accent fill, on_accent title and sub (5.81:1), a 14 pt on_accent ✓ in the top-right corner, inset 5. **Size never changes on select.** When a word can't fit, the row goes 2 across or stacks into one-line full-width tiles (§8.1) | rest, pressed (0.96×), selected, new (10 pt dot top-left until first selected), disabled |
| InlinePickerRow | Label column (the widest inline label in the sheet), 12 pt gap, tiles | label 16 semibold ink, vertically centered. Falls back to label-above when the tiles don't fit, and always at 150% | n/a |
| StarterCard (journal) | Full width, padding 16 | surface_alt, radius 20. Name (Fraunces 30), since line, trait row (44, ›), Rename (SecondaryButton) | normal, trait revealed, renamed (name crossfade + pulse) |
| Plate (HUD) | Normal, unnamed and empty variants (§4) | as Plate above | shown, tucked (a sheet is open, §3) |
| EmptyStateCard | as Card | Card with body + one PrimaryButton, no title, can't be dismissed | entering, shown |
| **Phase 5** | | | |
| LinkRow (Settings rows 7 to 9, Credits, Godot's parts) | Full width, ≥ 52 tall (≥ 64 with a sub line) | A composition of the journal trait row (§14.1) and OptionRow's text block: title 17 semibold ink, optional sub 16 ink_muted, `ui_chevron_right` 24 ink_muted (6.58:1). The whole row is one button | rest, pressed (surface_alt fill), focused. A row that opens nothing has no chevron and isn't a button (§21.1) |
| Sub-page header (§21.1) | as the Sheet header, 56 | ‹ IconButton (48) + title, up to 2 lines at 150% | n/a |
| Bullet line (erase list, §21.2) | text width − 20 | 6 pt ink dot, 14 pt gap, body 16 ink. Wrapped lines indent under the text | n/a |

**Type scale (QA).** Sizes in pt at each text size.

| Role | Standard 100% | Large 125% | Largest 150% |
|---|---|---|---|
| Name, card title, sheet title | 20 semibold | 25 | 30 |
| Status word, button | 17 semibold | 21 | 26 |
| Body, hint, chip, toast | 16 | 20 | 24 |
| Action bar label | 14 semibold | 16 (capped) | 16 (capped). Long-press shows 28 |

Line height is 1.35 for body and 1.2 for titles and buttons.

**Font.** The UI face is **Figtree** (SIL OFL 1.1). art-director proposed it with Nunito Sans. The license text ships with the app.

Measured with CoreText on the sample copy:

| Figtree weight | Average width |
|---|---|
| Regular | 0.427 em |
| Medium | 0.430 em |
| SemiBold | 0.435 em |
| Bold | 0.440 em |

All weights are under the 0.47 em the copy limits assume. "Inspect" at 16 pt semibold is 54 pt, inside the 64 pt bar slot.

**Display face.** **Fraunces** is used for the starter's name and journal titles only (D-029). T3 measured it in Godot at opsz 20, SOFT 50, WONK 0, wght 600:
- 0.464 em over all 612 catalog strings, against Figtree SemiBold's 0.439 by the same method (CoreText gave 0.435). It fits the 0.47 rule.
- 0.519 em on names alone, against Figtree's 0.486.
- All 24 suggested names fit the 240 pt name row at 30 pt (widest 219).
- A 16-character name relies on the auto-fit, which shrinks it to 85% before ellipsizing at 150% text. The auto-fit is built.

For reference, other faces measured: SF 0.43, SF bold 0.46, Avenir Next 0.43, Helvetica Neue 0.43, Mariupol 0.41. A wider face means recomputing §18.

---

## 18. Copy slots

These are hard maximums in characters, spaces included. They were computed on a 360 pt wide screen with 16 pt gutters, using 0.47 em per character plus 10% slack for ragged wrapping. Each slot fits its line cap at 150% text. narrative-designer owns the words.

| Slot | Max | Lines at 100% / 150% |
|---|---|---|
| Starter name (player-typed) | 16 | 1 / 1 |
| Status word | 12 | 1 / 1, never wraps |
| Status hint, and the forecast hint `FORECAST_HINT` (§11.1) | 34 (target 28) | 1 / 2 |
| Action bar label | 7 | 1 / 1 |
| Toast (`info`) | 60 | 2 / 3 |
| Card title / sheet title | 26 | 1 / 2 |
| Card body (`nudge`) | 120 | 4 / 6 |
| Status explainer: meaning / forecast (optional) | 90 / 60 | 3 / 4, 2 / 3 |
| Sheet section label (e.g. the schedule question) | 26 | 1 / 2 |
| Attention sheet body | 280 | scrolls |
| Button label (every button, choices included) | 18 | 1 / 1 |
| Away summary: heading / each moment row (≤ 3 rows) | 26 / 44 | row 2 / 3 |
| Feed result card: forecast / compare / expect / reaction (each optional but the forecast) | 60 each | 2 / 3 each. At most 3 copy lines show, each wrapping to 2: the forecast, then `FEED_COMPARE_*`, then one `FEED_EXPECT_*`. The reaction shows only when compare or expect is missing (6D, §25.9) |
| Smell result: title / body (sensory 60 + note 30) / meaning line | 20 / 90 / 90 | 1 / 1, 3 / 4, 3 / 4 |
| Inspect chip label | 11 | 1 / 2 |
| Inspect observation / meaning | 90 / 90 | 3 / 4 each |
| Feed: schedule tile title (`FEED_OPTION_*_TITLE`). The tile's second line is the ratio value, no key. Grams show in `FEED_DISCARD_LINE` (game-mechanics §2.3). `FEED_OPTION_SUB` is unused by the compact sheet | 20 | 2 / 3, in a 91 to 112 pt tile |
| Feed: flour tile (`FLOUR_*`) | 14 | 2 / 2, in a 75 to 83 pt tile |
| Feed: hooch and water tiles (`FEED_HOOCH_POUR` / `_STIR`, `HYDRATION_*`). One word per hydration label keeps them inline | 18 / 14 | 1 / 2 |
| Feed: inline row label (`FEED_STEP_HOOCH`, `FEED_STEP_HYDRATION`). One word keeps the row inline at 125% | 14 | 1 / 1 |
| Feed: "Same as last time" header caption | 18 | 1 / 1 (own line when the header is full) |
| Feed: one-line note | 60 | 2 / 3 |
| Feed: result block (`FEED_DISCARD_LINE`, `FORECAST_LINE`) | 60 each | 1 / 2 each |
| Coach mark "Skip tour" button | 18 | 1 / 1 |
| Journal starter card: trait row (`TRAIT_*_JOURNAL_TITLE`) | 26 | 1 / 2 |
| Empty-jar card body (`EMPTY_JAR_BODY`) | 90 | 3 / 4 |
| Location card label / sub | 14 / 14 | 1 / 2 |
| Journal entry title / body | 26 / 200 | scrolls |
| Onboarding page title / body, coach mark | 26 / 120, 60 | 1 / 2, 4 / 6, 2 / 3 |
| Confirmation title / body | 26 / 120 | 1 / 2, 4 / 6 |
| Empty state title / body | 26 / 90 | |
| Settings row label / value | 24 / 12 | 1 / 2 |
| `accessibility_name` / description (not shown) | 40 / 120 | n/a |
| Notification title / body (after the slice, OS-rendered) | 30 / 90 | OS |

### 18.1 Copy added for Phase 4

narrative-designer added all of these (commit aef63eb). Listed here so the slot each one fills is clear.

| Key | Max | Used by |
|---|---|---|
| `FORECAST_HINT` | 34 | Status hint after a feed (§11.1). Its fixed part must stay ≤ 16 characters so "tomorrow afternoon" (18) fits |
| `ONBOARD_SKIP_TOUR_BTN` | 18 | Every tour coach mark, and the B6 page (§14.4) |
| `REASON_EMPTY_JAR` | 60 | Toast on a locked bar button in the empty jar (§14.5) |
| `SETTINGS_TIME_LAPSE` | 24 | Settings row 5 (§14.3), row 6 in §21.1 |
| `SETTINGS_WARNING_ALERT`, `_NOTE` | 24 / 60 | Settings row 6 (§14.3), row 2 in §21.1. **Built in Phase 5** (`src/ui/sheets/alert_row.gd`, §21.5) with D-057's iOS plugin. It shows on iOS and hides, with its divider, where there's no plugin (desktop, Android) |

`FEED_STEP_HYDRATION` now reads "Water", which keeps the Water row inline at 125% (§8.1).

Reused, no new copy: `SMELL_MEANING_BTN` on inspect results (§10), `FEED_SKIP_ANIM_BTN` for the B6 demo's Skip pill, `NAME_BTN_PICK` from the empty jar, `RESTART_BTN_LATER` and `EMPTY_JAR_*` (D-047).

**Phase 5 keys** (erase, privacy, credits, alert states) are listed in §21.8. License texts and copyright lines are shown verbatim from the files and Engine calls, not from the catalog (§21.4).

---

## 19. Notes for godot-developer and tech-architect

1. **1 unit = 1 pt or dp on every device.** Lay out at the device's real logical size (360 to 440 wide). Don't stretch a fixed base resolution. Example: a 390 × 844 base with `canvas_items` + `expand` scales by min(w, h) ratio. On an iPhone SE that's 1.58 px per unit instead of 2 px per pt, so a 48-unit target would come out at 38 pt and fail the 44 pt minimum. Use `DisplayServer.screen_get_scale()`. It's implemented on Android, iOS, Web and macOS, and returns 2.0 on the dev Mac (spike). Real phone values need the Phase 2 simulator. architecture.md sets stretch mode to `disabled`.
2. **Text size.** Scale Theme font sizes, not `content_scale_factor`, so targets don't balloon. Every text container must grow vertically.
3. **Input.** See §6 for the touch routing rules. 3D input lives in `_unhandled_input` on the camera rig. Pinch is built from touch indices on both platforms.
4. **Safe areas.** Read `get_display_safe_area()` each time the app resumes or the screen resizes, and apply the §2 floors on Android.
5. **Camera framing.** Frame to the jar region (§2), not the viewport, and reframe when a sheet opens (§15). The spike confirmed an off-axis frustum shift with a 300 ms ease (`set_frame_shift`), which moves the jar 18% up the frame with no perspective change.
6. **Hard rule 2 in the UI.** Status, hint, smell, inspection, forecast and the time-lapse read from sim state only.

---

## 20. Open items in this doc

| Item | Status |
|---|---|
| Icons | Done: 47 SVGs in `assets/icons/` (D-034) |
| Rubber band, ±70° yaw, feed animation (6 s first, then 4.2 s) | Decided, D-023 |
| No mold tint | Decided, D-026 |
| 4-tap warning route | Decided, D-027 |
| Fraunces | Measured by T3 (§17), D-029 |
| Pill 44, moldy locks (Phase 3), 51% jar floor on 360 × 640, plate shadows (Phase 4) | Decided, D-043 |
| Still unverified: iOS haptic amplitude and `screen_get_scale()` on a real iPhone | The user's iPhone 13 Pro, Phase 4 (D-058, D-059). The Android navigation-bar inset waits for the Android phase (D-054) |
| **Phase 4** | |
| HUD tucks for every sheet (§3). The inspect `bubbles` band grows, so T2 and art-director re-check that framing once | Proposed here. T2, art |
| Feed sheet opens full at Largest text (§8.1) | Proposed here. One sheet's height choice, not a layout mode (D-043) |
| A mid-tour "Skip tour" also unlocks every P0 and P1 option? I recommend no: only B1's "I know starters" says the player has kept a starter | game-designer |
| "Replay tutorial" is cut for the MVP. Replaying B6 and B7 on a real starter would need a sandbox that never touches the save | director |
| Day one text: use `JOURNAL_DAY_ONE_BODY` ("fed it right at its peak") only when the path is `tour` and the first feed's timing class is `on_time`, else `_SKIP_BODY`. Otherwise an interrupted tour can make it false | T1, narrative |
| The pre-adoption starter must look and smell freshly fed during B1 to B5 (§14.4). How: T1's tour preset | T1 |
| Orbit and pinch on during the B6 demo | T2 |
| iOS audio session Ambient (obeys the silent switch, mixes with other audio). Since D-081 it's the game's only sound control | Kept by D-081. AC-22.12 checks the settings, and MAN-D5 checks the silent switch, the volume buttons and haptics on the iPhone |
| A folded note under the band for B1 | art-director: cheap, but not built this round, and it needs a slot in the jar GLB contract. It may carry pencil scribbles only, no readable words (rule 3). Director's call |
| A credits and licenses page (Figtree's OFL text must ship) and "Erase all data" | Specified in Phase 5: §21.2 and §21.4 |
| Inspect's "Smell it" button: dropped, as the scientist recommends (sim spec §14, "Inspect to smell") | Decided here |
| **Phase 5** | See §21.9 |
| **Phase 6** | See §24.12. The 6A, 6B and 6C copy is narrative's (e9233f6 and earlier), signed off by the scientist |

---

## 21. Phase 5: the store-readiness screens

Added 2026-12-03 for D-072: iOS only, free provisioning, nothing submitted. There's no screen-reader work (D-055). Every control here is composed from existing themed components (§17). The one new composition, LinkRow, reuses the journal trait row's pattern.

- The core API was agreed with `t1-core` on 2026-12-03 (§21.2, §21.5).
- The keys and limits were agreed with `narrative` (§21.8). They own the words, and every English draft below is only a placeholder that shows length.

### 21.1 Settings, Phase 5 order

The Settings sheet stays a full sheet with one Done. Dividers (outline, 1 pt) split it into 6 groups, still with no section titles.

| # | Row | Control | Key | Notes |
|---|---|---|---|---|
| 1 | Text size | 3 chips | as §14.3 | |
| | divider | | | |
| 2 | Warning alert | Toggle + note, plus a button when iOS says no (§21.5) | `SETTINGS_WARNING_ALERT`, `_NOTE` | **Moved up from the end of the Phase 4 list.** It's the D-025 safety net for long absences. At the end it sat below the fold on the SE at 150% text, and it's visible on every phone here. Hidden when there's no plugin |
| | divider | | | |
| 3 | Vibration | as §14.3 | | The phone controls sound, so there's no Sound or Volume row (D-081) |
| | divider | | | |
| 4 to 6 | Reduce motion, Keep messages on screen, Time-lapse on return | as §14.3 | | |
| | divider | | | |
| 7 | Privacy | LinkRow | `SETTINGS_PRIVACY` | §21.3 |
| 8 | Credits and licenses | LinkRow | `SETTINGS_CREDITS` | §21.4 |
| | divider | | | |
| 9 | Erase all data | LinkRow | `SETTINGS_ERASE` | §21.2. Last, under its own divider. Hidden while `is_first_run()`: before the tour adopts a starter there's nothing to erase, and the tour would hide it anyway |
| | Done | SecondaryButton, pinned | `UI_DONE_BTN` | Only on the Settings root |

**Sub-pages.** Privacy, Credits, a license page, the list of Godot's parts and the two erase steps all **replace** the Settings content. There's never a sheet over a sheet (§1), as with Rename (§14.2).

| Rule | Spec |
|---|---|
| Header | ‹ IconButton (48, `UI_BACK_A11Y`) plus the page title in the title style, up to 2 lines at 150%. A swipe down on the header goes back one level, as on Rename |
| Footer | Read-only pages pin a SecondaryButton, `UI_BACK_BTN` ("Back"), in the E zone, so leaving never needs a scroll back to the top. The erase pages pin their two buttons |
| Back | Goes one level up and restores that page's scroll position. Done exists only on the Settings root, so leaving from a sub-page takes Back, then Done |
| Depth | At most 3 below Settings: Credits, then Parts inside Godot, then one part |
| Motion | Forward: the content crossfades in 200 ms with a 16 pt slide from the right, `CUBIC` `EASE_OUT`. Back: the same slide from the left. Reduce motion: a 150 ms crossfade |

**LinkRow** (a composition, §17): the whole row is one button, full width, with a title (17 semibold, ink), an optional sub line (16, ink_muted, wraps, never ellipsized) and `ui_chevron_right` (24, ink_muted, 6.58:1) at the right. It's at least 52 tall, or at least 64 with a sub line. States: rest, pressed (surface_alt fill, 80 / 120 ms), focused (2 pt ink ring). A row that opens nothing (the Sounds credit) has no chevron and isn't a button.

### 21.2 Erase all data

**Step 1: what is lost.** This replaces the Settings content.

```
 375 × 667, 100% text
┌─────────────────────────────────────┐
│ (‹)  Erase all data?                │  header 56: ERASE_CONFIRM_TITLE
│                                     │
│ This removes everything Sourdough   │  ERASE_CONFIRM_BODY, body 16, ink
│ keeps on this phone:                │
│  •  Your starter, and any past ones │  ERASE_ITEM_STARTER   bullets: 6 pt ink dots,
│  •  The journal and every memorial  │  ERASE_ITEM_JOURNAL   text 16 ink, 8 apart,
│  •  Your settings, like text size   │  ERASE_ITEM_SETTINGS  wrapped lines indent
│                                     │
│ It can't be undone. The game keeps  │  ERASE_CONFIRM_WARN, body 16 semibold, ink
│ no other copy.                      │
├─────────────────────────────────────┤
│ [          Erase all data         ] │  SecondaryButton: ERASE_CONFIRM_YES (destructive)
│ [█████████ Keep everything ███████] │  PrimaryButton at the bottom: ERASE_CONFIRM_NO
└─────────────────────────────────────┘
```

**Step 2: the final check.** This replaces step 1. It has the same layout with `ERASE_FINAL_TITLE` and `ERASE_FINAL_BODY` ("The game will start again from the very beginning"), and the buttons `ERASE_FINAL_YES` ("Erase everything", secondary) and `ERASE_FINAL_NO` ("Keep everything", primary at the bottom).

| Rule | Spec |
|---|---|
| Safe choice | "Keep everything" is the PrimaryButton at the bottom of both steps, and the destructive choice is the SecondaryButton above it. This matches the moldy discard confirmation (`MOLD_CONFIRM_NO` primary) and `warning_signs`, where the safe path is primary |
| Double-tap guard | Both destructive buttons sit in the same place. Each one ignores taps until 500 ms after its page's transition ends, and looks normal the whole time. That catches a fast double tap carried over from step 1 to step 2. A reader takes longer than 500 ms, so nobody waits |
| Leaving | ‹, a swipe down on the header or "Keep everything" on **either** step returns to the Settings root, with nothing changed |
| No {name} | The jar may be empty, so no erase string names the starter (agreed with narrative) |
| Error | If `erase_all_data()` returns an error, the cover fades back out onto step 2. `ERASE_FAILED` shows above the buttons in ink 16 semibold, as words, not color. "Erase everything" retries, and a retry finishes the job (T1) |
| Taps | ⚙ → Erase all data (after a scroll at larger text) → Erase all data → Erase everything = 4 (§7). The 2 confirmations are deliberate |

**What the player sees afterward: the first-launch start.** No done screen and no toast. M.'s note is the confirmation.

| Time | What happens |
|---|---|
| 0 | The tap on "Erase everything". A full-screen `STOP` layer takes every touch until B1's note page is up |
| 0 to 400 ms | A full-screen cover fades in over everything, the sheet included, `SINE` `EASE_IN_OUT`. It's the same cover as the launch cover (§21.11), in `launch_bg` #C2B79E (art-direction §2.2, §23.2), so it reads as a fresh launch |
| 400 ms | T3 calls `Session.erase_all_data()` only now, because its signals restyle the UI at once (Standard text, Vibration on). Behind the cover: `Bus.settings_changed`, `state_changed` (the new gifted starter), then `data_erased`. On `data_erased`, T3 closes Settings, hides the HUD and the bar, and starts the first-launch path: `begin_demo()`, then M.'s note |
| Hold | At least 300 ms, and until the new B1 jar has drawn, exactly like the launch cover's hold (§21.11), so the reset never shows |
| Reveal | The cover lifts with the launch cover's reveal (500 ms, `CUBIC` `EASE_OUT`) onto **B1 Arrival exactly as on a first launch** (§14.4): no HUD or bar, the camera's 2.4 s ease from yaw −25°, M.'s note page rising at 1.6 s |
| Reduce motion | The cover fades in over 200 ms, using the setting as it was **before** erasing. The reveal follows the launch cover's rule with the defaults, so it's the full 500 ms. B1 then plays with the defaults, and reduce motion is off. Step 1's list says the settings are lost. B1's note page has the ⚙, so text size and reduce motion are one tap away |
| Sound and haptics | None for the erase itself. It isn't a celebration. There's no room tone (D-082), so no sound fades out with the cover or back in with the reveal |

**The core call** (agreed with `t1-core`): `Session.erase_all_data() -> Error`, synchronous, plus `signal data_erased()` on Session.
- It cancels every pending notification, including the plugin's own cache.
- It deletes the save files first (`save.json`, `save.tmp`, `save.prev`, `quarantine/`, the debug sandbox), then `settings.cfg`.
- Memory then matches a fresh first launch: a new gifted starter, `is_first_run()` true, default settings, and no events, journal, memorials or unlocks. One new save is written, as on a fresh install's first launch.
- The signals arrive in this order: `Bus.settings_changed`, `state_changed`, `data_erased`. `session_ready` doesn't fire again.
- On error it returns the error and emits nothing. What's deleted stays deleted, and a retry finishes the job. Because the save goes first, a kill mid-erase relaunches as either the old game or a first run.

**Kept on purpose:** iOS's own notification decision. The app can't reset it, so it's handled in §21.5. Any phone backup taken earlier is also kept, because that's the phone's, not the game's. That's why step 1 says "the game keeps no other copy", never "there's no copy anywhere".

### 21.3 Privacy page

Reached by ⚙ → Privacy (2 taps). It's read-only, with no links (the game is offline) and no icons.

```
┌─────────────────────────────────────┐
│ (‹)  Privacy                        │  header: PRIVACY_TITLE
│                                     │
│ Sourdough collects no data          │  PRIVACY_BODY_1, the lead, in the title style
│ about you.                          │  (20 / 25 / 30 semibold, ink)
│                                     │  16 gap
│ It works fully offline and never    │  PRIVACY_BODY_2 to _6, body 16 / 20 / 24, ink
│ uses the internet. …                │  (not ink_muted: this page is for reading)
│                                     │  16 between paragraphs, ragged right
├─────────────────────────────────────┤
│ [               Back              ] │  UI_BACK_BTN
└─────────────────────────────────────┘
```

**What it must say.** All of this is true today, and narrative words it.

| Fact | Basis |
|---|---|
| F1 It works fully offline and never uses the internet | CLAUDE.md rule 6. The plugin makes no network calls (D-072) |
| F2 No accounts, sign-in, ads, analytics or tracking | Rule 6, D-005 |
| F3 The starter, journal and settings are saved only on this phone. Nothing is sent to the studio or anyone else | Rule 6 |
| F4 The warning alert is scheduled on the phone, from the game's own forecast. Nothing is sent | `Notifier` (local notification, D-057) |
| F5 The phone's own backups (like iCloud Backup) can include the game's save, as they do for any app | **[to verify]** that Godot's iOS `user://` sits in the app's backed-up container. T1 can print `OS.get_user_data_dir()` on the iPhone. If it's excluded from backups, drop F5 |
| F6 To remove it all, use Erase all data in Settings, or delete the app | §21.2 |

This page and the store's privacy answers (narrative's Phase 5 draft) must say the same thing.

**At the largest text size.** Estimates use §18's method: 0.47 em per character plus 10% slack, with 16 pt side padding.

| Phone | 100% text | 150% text |
|---|---|---|
| SE 375 × 667 (content area 507 pt) | Lead 2 lines, each paragraph 3 lines. About 450 pt, so **no scroll** | Lead 3 lines, each paragraph up to 5 lines (about 27 characters a line). About 1,000 pt, so about 2 screens |
| 17 Pro Max 440 × 956 (720 pt) | No scroll | About 840 pt, a short scroll |

- The lead comes first, so the whole gist ("collects no data") is on screen without scrolling at every size.
- Header and Back are pinned. The §3 overflow cue (24 pt fade and a visible scrollbar) shows whenever it scrolls.
- No ellipsis and no sideways scroll. The body is never smaller than 16 pt.

### 21.4 Credits and licenses

Reached by ⚙ → Credits and licenses (2 taps).

```
┌─────────────────────────────────────┐
│ (‹)  Credits and licenses           │  header: CREDITS_TITLE
│ Sourdough, version 0.2.0            │  CREDITS_VERSION, 20 semibold, ink
│ (studio line)                       │  CREDITS_INTRO, body 16, ink
│ ─────────────────────────────────── │
│ Godot Engine                      › │  LinkRow ≥ 64: CREDITS_GODOT_NAME
│ The game engine. MIT license        │                CREDITS_GODOT_LINE
│ Parts inside Godot                › │  CREDITS_GODOT_PARTS_*
│ Figtree                           › │  CREDITS_FIGTREE_*
│ Fraunces                          › │  CREDITS_FRAUNCES_*
│ Notification Scheduler            › │  CREDITS_NOTIF_PLUGIN_*
│ Sounds                              │  CREDITS_SOUNDS_*, no chevron, not a button
│ Made for this game, with code       │
├─────────────────────────────────────┤
│ [               Back              ] │
└─────────────────────────────────────┘
```

| Row | Opens | Text shown, verbatim |
|---|---|---|
| Godot Engine | A license page | Godot's copyright lines (the "Godot Engine" entry of `Engine.get_copyright_info()`), then `Engine.get_license_text()` |
| Parts inside Godot | A list page, one LinkRow per remaining `get_copyright_info()` entry, by name only, in the engine's order. Each opens a part page | The part's copyright lines and its license line (for example "Expat"), then each named license's full text from `Engine.get_license_info()`, once each. A license with no text there shows only its line. Every part compiled into the template is listed, used or not, because they all ship in the binary |
| Figtree | A license page | `assets/fonts/figtree/OFL.txt` (its copyright line plus the SIL OFL 1.1) |
| Fraunces | A license page | `assets/fonts/fraunces/OFL.txt` |
| Notification Scheduler (godot-notification-scheduler v6.0, MIT) | A license page | The plugin's `LICENSE`. T1 sends its exact `res://` path |
| Sounds | Nothing | The line says they were made for this game with code, with no recordings (`art/audio/LICENSES.md`). If a CC0 recording is ever added (D-056), it gets its own row here |

- **Version** comes from `application/config/version` in `project.godot` (0.2.0 today). `GameSession.APP_VERSION` repeats it, so keep one source. Digits are fine off the main screen (§4).
- **Shipping the files:** `export_presets.cfg` has an empty `include_filter`, so the `.txt` licenses weren't in the PCK. T1 owns the presets and is adding both OFL files and the plugin's `LICENSE`. T1 is also checking that the three `Engine` calls return text on the iOS template. QA's check: every license page in an exported build is non-empty.
- **Verbatim text, not keys:** license texts and copyright lines come from the files and the Engine calls, never from the catalog. Legal text can't be reworded. That's an exception to CLAUDE.md rule 3, which narrative is raising with the director.

**License pages: how long text stays readable.**

| Rule | Spec |
|---|---|
| Type | Body style (16 / 20 / 24 pt), ink on surface (13.85:1), line height 1.35, Figtree. No fine print and no monospace. Legal text gets the same 16 pt floor as everything else |
| Reflow | The files are hard-wrapped at about 70 characters, which breaks badly at phone widths. A single line break inside a paragraph becomes a space, and a blank line is a paragraph break (12 pt). A line that starts a list item (`1.`, `-`, `*`, `(a)`) starts a new paragraph. An all-caps line of 40 characters or fewer (the OFL's "PREAMBLE", "DEFINITIONS") becomes a 16 semibold heading. The words, case and punctuation never change. Leading indents are dropped |
| Long words | `AUTOWRAP_WORD_SMART`, so a URL longer than the line breaks inside the word instead of running off screen. URLs are plain text, not links (offline) |
| Scrolling | One vertical scroll with momentum. Header and Back stay pinned, so leaving never needs a scroll back up. The §3 overflow cue and the 3 pt scrollbar show the position. There's no fast-scroll widget: nobody reads a license end to end on a phone |
| Length (estimates, §18 method) | OFL, about 4.4 KB: about 4 screens at 100% on the 17e, about 11 at 150% on the SE. Godot's MIT text: about 1 screen. The longest part license (Apache 2.0, about 11 KB, if the template lists it): about 26 screens at 150% on the SE |
| Speed | Opening a page never stalls the 200 ms push, even with the longest text at 150%. Lay the text out away from the transition, either as one Label per paragraph added over a few frames or as a `RichTextLabel` with `threaded` on (T3's choice). The first screen shows by the end of the push. QA checks it on the iPhone 13 Pro (device) at 150%: no frame over 33 ms while a license page opens |

### 21.5 Warning alert: the permission states

This covers the one opt-in "warning signs" notification (D-025, D-057, D-068). The API was agreed with `t1-core`:
- `Session.notification_permission()` returns one of `unavailable`, `not_asked`, `asking`, `granted`, `denied`.
- `set_notifications_enabled(on)` asks iOS itself when permission isn't granted yet. Its bool is true only when permission is granted right away. Otherwise iOS's answer arrives through `notification_permission_changed(state)`, and a grant turns the intent on and saves.
- `open_notification_settings() -> bool` turns the intent on, then opens Sourdough's page in iOS Settings (the plugin's `open_app_info_settings()`).
- SettingsStore keeps `notifications` as the player's **intent**, and adds `notifications_asked`.
- The alert is scheduled only when the intent is on **and** permission is granted.
- T1 re-reads the permission on every resume, silently, only once it has asked. The state can't change without leaving the app.

**When the game asks: only when the player turns the toggle on.** It never asks at launch, in onboarding, after a feed, or from an event card or the `warning_signs` sheet. The row's note is on screen before the tap, so the tap itself is the informed ask, with no pre-prompt card. iOS's dialog text can't be changed, and notifications need no `Info.plist` usage string. The one exception is the one-time offer card (D-074, §21.10). It asks through this same flow.

```
 Off, never asked / On / Off by choice      Denied, or turned off in iOS Settings
│ Warning alert                 (◯━━) │    │ Warning alert           (◯━━) dimmed │
│ One alert if it shows warning signs │    │ Alerts are off for Sourdough in    │  NOTIF_PERM_DENIED_NOTE
│ while you're away.                  │    │ your phone's Settings.             │
                                           │ [       Open iOS Settings        ] │  NOTIF_OPEN_SETTINGS_BTN
```

| State | `notification_permission()` and intent | Toggle shows | Under it | A tap on the toggle |
|---|---|---|---|---|
| No plugin | `unavailable` (desktop, Android, or plugin init failed) | The whole row is hidden, with its divider | | |
| 1. Off, never asked | `not_asked` | Off | `SETTINGS_WARNING_ALERT_NOTE` | `set_notifications_enabled(true)`, going to state 2. It plays `toggle_on` (sound + light haptic), because the player's tap landed |
| 2. Asking (the iOS system prompt) | `asking` | The thumb has slid to On (120 ms). The row is inert | Unchanged | Ignored. iOS's dialog sits over the game. The game adds no spinner and no overlay |
| 3. On | `granted`, intent on | On, with ✓ in the knob | `_NOTE` | Off at once, with no dialog. The pending alert is cancelled (`toggle_off`) |
| 3b. Off by choice | `granted`, intent off | Off | `_NOTE` | On at once, with no dialog |
| 4. Denied by iOS | `denied`: at the prompt, earlier, or after an erase (iOS remembers) | Off, **disabled** (§17 Toggle, dimmed). The note below is the visible reason | `NOTIF_PERM_DENIED_NOTE` and a full-width SecondaryButton, `NOTIF_OPEN_SETTINGS_BTN` | Nothing. A re-ask would only get iOS's silent no |
| 5. Turned off in iOS Settings after being granted | `denied`, intent on | Same as 4 | Same as 4 | Same as 4. The intent stays on, so the alert comes back by itself if the player re-allows it in iOS Settings |

| Transition | What the player sees |
|---|---|
| 2 → 3 (Allow) | The toggle stays On. Nothing else: the tap already played its feedback |
| 2 → 4 (Don't Allow) | The thumb slides back to Off (200 ms, `CUBIC` `EASE_IN_OUT`). The note crossfades to the denied note, and the button reveals below it (180 ms fade + 180 ms height, like "What it means"). No error sound, toast or color: the words carry it |
| 4 or 5 → "Open iOS Settings" | iOS Settings opens on Sourdough's page. iOS's steps (Notifications, then Allow Notifications, then its ‹ Sourdough link) are outside our control |
| Back from iOS Settings, now allowed | On resume the row goes to state 3: the thumb slides On (120 ms), the note crossfades back, and the button collapses (180 ms). No sound or haptic, because the player acted in iOS |
| Back, still not allowed | Nothing changes |
| 3 → 5 (turned off in iOS while away) | Found on resume. Shown only in Settings. No toast, card or badge anywhere else: the game never nags about it |
| After "Erase all data" | Intent off and asked false, but iOS keeps its decision. The next tap goes straight to 3 (granted) or 4 (denied), with no dialog, after a moment in `asking` |
| Reduce motion | The thumb, note and button change instantly, with the note crossfading in 120 ms |

- A moldy starter or an empty jar doesn't change the row. The setting is kept, and the Notifier simply plans nothing (`Notifier.plan()`).
- Tapping the delivered notification (`NOTIF_WARNING_TITLE` and `_BODY`) just opens the game. The usual resume, return flow and `warning_signs` sheet follow. There's no deep link.
- **Asked of T1:** if `asking` lasts more than 10 s after the app is active again (the plugin never answered), fall back to `not_asked`, so the row shows state 1 instead of hanging inert.

### 21.6 HUD plate height tween

This closes the board's Phase 5 follow-up. Today the rows cross-fade but the plate snaps to its new height, because it's a `PanelContainer` sized by its content (T3, Phase 4). This replaces §4's one-line rule.

**When the plate changes height:**

| Cause | Plate at that moment |
|---|---|
| Variant change (§4): unnamed → normal at B4, normal → empty at "Not today", empty → normal after "Start again" | **Tucked.** Each happens behind a page (§3 HUD tuck) |
| The hint gains or loses a line at Large or Largest (a status change, or the forecast hint coming or going, §11.1) | **Shown.** At 100% the hint never wraps (§11.1), so this happens only at larger text |
| Text size | Tucked (Settings is open) |
| First layout at launch | No tween |

| Rule | Spec |
|---|---|
| What moves | The plate's height. Its top edge stays at safe top + 8. The bottom edge, the rounded corners and the shadow move. Rows that stay (the pill, when the name row arrives) slide with the layout. Text never draws outside the plate: each row clips to its own slot |
| Timing | 280 ms, `CUBIC` `EASE_OUT`, growing or shrinking |
| An entering row | Its slot opens over the 280 ms. Its content fades in from 120 to 280 ms (`CUBIC` `EASE_OUT`) |
| A leaving row | Its content fades out over the first 100 ms (`CUBIC` `EASE_IN`). Its slot closes over the 280 ms |
| Text changing in a staying row | The status change's 250 ms crossfade (§15) runs with the height. The new text is laid out at its final width from the first frame, so it never re-wraps mid-tween |
| The gear changing rows (unnamed ↔ normal) | It leaves with its old row and enters with its new one, and it's not tappable for those 280 ms. The pill stays tappable unless its own row is entering or leaving |
| While tucked | No tween. Shrinking changes and text-size changes apply at once, so the plate comes back already in its new shape. **Growing variant changes are the good-news beats** (a name, a new starter): the plate comes back in its old shape (240 ms, §3), then grows. At B4, `NAME_DONE_TOAST` waits until the grow ends. After "Start again", the grow runs while the jar fills (600 ms, §14.5) |
| Jar region | `jar_region_changed` fires **once**, as the tween starts, with the final region, so T2's 300 ms reframe runs alongside it. Never per frame, or the camera would chase the plate. `plate_bottom()` returns the target during a tween. The target is what the camera frames, so no frame breaks the D-043 floors |
| Things under the plate | A toast or a coach mark in the toast slot follows the plate's live bottom edge every frame, so nothing overlaps it |
| Interruptions | A new target mid-tween starts a fresh 280 ms tween from the live height, with no snap. A sheet opening mid-tween jumps to the end state, then tucks |
| Reduce motion | The height takes its end value in one frame. Content swaps with a 120 ms crossfade, which is a fade, not motion |
| One way to build it (T3's call) | Put each row in a clipping slot and tween the slot's `custom_minimum_size.y`. The `PanelContainer` follows its content each frame. Reset each slot's minimum to 0 at the end, so later text-size changes still lay out naturally. Hold the plate's `resized` → `layout_changed` link during the tween |
| QA | Height H0 at 0 ms, between at 140 ms, H1 at 280 ms (±1 frame), and never past either end. One `jar_region_changed` per change. No row content outside the plate's rect on any sampled frame. Reduce motion: H1 on the first frame. B4: the plate returns unnamed, then grows, then the toast enters |

### 21.7 Budgets, motion and components added

The new rows are in §7 (taps), §15 (motion) and §17 (LinkRow). In summary:
- Erase takes 4 taps.
- Privacy takes 2.
- A license takes 3.
- One of Godot's parts takes 4.
- Turning the alert on takes 3, including iOS's Allow.

### 21.8 Copy keys (agreed with narrative, 2026-12-03)

The maximums are hard character limits, computed with §18's method. Button labels are 18 everywhere, on stacked full-width buttons.

| Key | Max | Slot |
|---|---|---|
| `SETTINGS_PRIVACY`, `SETTINGS_CREDITS`, `SETTINGS_ERASE` | 24 each | Settings rows 7 to 9 |
| `UI_BACK_BTN` | 18 | The pinned footer on every read-only sub-page |
| `ERASE_CONFIRM_TITLE` | 26 | Step 1 title |
| `ERASE_CONFIRM_BODY` | 60 | Step 1 lead-in to the list |
| `ERASE_ITEM_STARTER`, `_JOURNAL`, `_SETTINGS` | 44 each | Step 1 list: the starter and any past ones, the journal with its memorials, the settings. 2 lines at 150% |
| `ERASE_CONFIRM_WARN` | 90 | Step 1: can't be undone. May say "the game keeps no other copy", never "no copy anywhere" (§21.2) |
| `ERASE_CONFIRM_YES` / `_NO` | 18 / 18 | Step 1 destructive (secondary) / safe (primary) |
| `ERASE_FINAL_TITLE` / `_BODY` | 26 / 120 | Step 2: the game starts again from the very beginning |
| `ERASE_FINAL_YES` / `_NO` | 18 / 18 | Step 2 destructive (secondary) / safe (primary) |
| `ERASE_FAILED` | 60 | Step 2 error line, with a retry |
| `PRIVACY_TITLE` | 26 | Header |
| `PRIVACY_BODY_1` | 60 | The lead, in the title style |
| `PRIVACY_BODY_2` to `PRIVACY_BODY_6` | 120 each | Paragraphs covering F1 to F6 (§21.3) |
| `CREDITS_TITLE` | 26 | Header |
| `CREDITS_VERSION` | 26 | "Sourdough, version {version}" |
| `CREDITS_INTRO` | 120 | The studio line. **The user's call**: no personal names unless they ask (public repo, CLAUDE.md rule 10) |
| `CREDITS_GODOT_NAME` / `_LINE`, `CREDITS_GODOT_PARTS_*`, `CREDITS_FIGTREE_*`, `CREDITS_FRAUNCES_*`, `CREDITS_NOTIF_PLUGIN_*`, `CREDITS_SOUNDS_*` | 26 / 60 | LinkRow title / sub. Put the license name in the line (for example "Typeface for all text. SIL Open Font License") |
| `NOTIF_PERM_DENIED_NOTE` | 60 | State 4 and 5 note |
| `NOTIF_OPEN_SETTINGS_BTN` | 18 | "Open iOS Settings" (17). "Turn on in iOS Settings" (23) is too long at 150% |

These are cut, as agreed with narrative:
- `CREDITS_LICENSE_BTN`: rows carry a ›.
- `NOTIF_PERM_ASK_*` and `NOTIF_PERM_NOT_NOW_BTN`: there's no pre-prompt.
- `NOTIF_QUIET_NOTE`: rows stay short. "Never at night" may go in `_NOTE` if it fits in 60.

Reused, no new copy: `SETTINGS_WARNING_ALERT`, `_NOTE`, `UI_BACK_A11Y` (the ‹ button's accessibility name), `UI_DONE_BTN`.

The one-time offer's 7 keys (`ALERT_OFFER_*`, D-074) are listed in §21.10. narrative committed the keys above in a7baa22.

### 21.9 Open decisions from this pass

| Item | Owner | My recommendation |
|---|---|---|
| A one-time contextual offer of the warning alert | **Decided, D-074: yes.** Specified in §21.10 | |
| An App Store submission needs a privacy policy URL | **Decided, D-074:** it waits for a store submission, which is the user's call. The §21.3 text is the draft | |
| `CREDITS_INTRO`: the studio name and credit lines | **Decided, D-074:** neutral, with no personal names unless the user supplies one | |
| License texts shown verbatim, outside the catalog (a rule 3 exception) | **Decided, D-074:** accepted. Headings, row labels and buttons still use `tr()` keys | |
| F5 (phone backups) depends on where Godot's iOS `user://` lives | T1, check on the iPhone | Keep F5 if `OS.get_user_data_dir()` is in the backed-up container |
| The `asking` timeout (10 s, then back to `not_asked`) | T1 | As in §21.5 |
| Erase hidden while `is_first_run()` | Decided here | |
| Alert row moved to row 2 | Decided here (§21.1) | |

### 21.10 The one-time warning-alert offer (D-074)

The alert is the safety net for the only loss (D-025), but it defaults off and lives in Settings. So the game offers it **once per player**, at the moment its value is obvious.

**When it shows**

| Rule | Spec |
|---|---|
| Triggers (whichever comes first) | **Warning:** the player acknowledges their first `warning_signs` sheet (either button). **Away:** a launch or resume whose return covers 24 h or more away, the same span the return summary uses. If a warning trigger arrives while an away offer is armed but not yet shown, in any session, the warning version replaces it, because it's the more specific one |
| When the card rises | At the next idle main screen after the trigger, through the event presenter (§12). After a warning trigger: once the surface check or the feed has finished and the screen is idle. After an away trigger: once the return flow ends (the time-lapse, then the summary card dismissed, or the attention sheet resolved) |
| Never during the tour | The tour already holds the presenter (§14.4). A trigger that fires before the tour ends stays armed and shows at the first idle after it ends. Nothing arms while the starter has no name |
| Never at a bad moment | Not while the starter is `moldy`, the jar is empty, or the discard and restart flow is open. The offer stays armed until a living starter is back on an idle main screen. It never shows right after a loss |
| Only when there's a choice to make | Only when `notification_permission()` is `not_asked` and the intent is off. If the player has already turned the alert on or off in Settings, or iOS has decided, it never shows |
| Once per player | It's marked done **when the card appears**, before any answer. "Not now", a swipe down, any action button, or a kill while it's up all count, and it's never shown again. Only "Erase all data" resets it, as with a fresh install |

**Component and placement**

| Rule | Spec |
|---|---|
| Component | The existing nudge **Card** (§17), above the action bar in the card slot. Title, body, then 2 stacked buttons. A TextButton "Not now" sits above a PrimaryButton "Turn on alert" at the bottom (E zone). The recommended action is primary, as in §12. There are no new components and no icons |
| Event presenter | A UI-only item in the presenter's queue, ranked **after `attention` and before `nudge`**. It isn't a SimEvent: it writes no journal line and needs no `AckEventAction`. It follows principle 4 (§1): one card at a time. If a nudge card or the feed result card is up, it waits its turn. An info toast may still show while it's up, as with any card |
| Caps | **Outside every cap.** It's a card, not a toast, so the 4-a-day info toast cap never sees it and it never uses up a toast. It doesn't use or wait on the 2-a-day nudge cap or quiet hours either. It shows once ever, and only right after something the player just saw, often late at night, when the alert matters most |
| 3D input | As any card: the jar stays live outside the card's rect |

```
 375 × 667, 100% text
│ ╭─────────────────────────────────╮ │
│ │ Want a heads-up?                │ │  ALERT_OFFER_TITLE, 20 semibold, ink
│ │ If Bramble starts showing       │ │  ALERT_OFFER_BODY_WARNING or _AWAY, 16, ink
│ │ warning signs while you're away,│ │  (picked by the trigger)
│ │ the game can send one alert.    │ │
│ │             Not now             │ │  TextButton: ALERT_OFFER_NO
│ │ [██████ Turn on alert ███████]  │ │  PrimaryButton: ALERT_OFFER_YES
│ ╰─────────────────────────────────╯ │
│ ╭ Feed  Smell  Inspect  Place  … ╮ │  action bar
```

**Turning it on uses §21.5's flow.** "Turn on alert" calls `set_notifications_enabled(true)`, the same call as the Settings toggle.

| Step | What the player sees |
|---|---|
| Tap "Turn on alert" | The normal button feedback. Both buttons go inert (state `asking`), and iOS's own dialog shows over the game |
| Allow | The card's body crossfades (250 ms) to `ALERT_OFFER_ON`, and the buttons collapse (180 ms). The card then leaves on the toast timing (2.5 s + 70 ms per character, at most 7 s), or on a tap. With "Keep messages on screen" on, it leaves only on a tap. The Settings row now shows state 3 |
| Don't Allow | The same, with `ALERT_OFFER_OFF`, a calm line that says Settings has it later. There's no "Open iOS Settings" button here: the player just said no, so the game doesn't push. The Settings row now shows state 4 |
| No answer (T1's 10 s fallback) | The card leaves quietly. It still counts as shown |
| "Not now" | The card leaves (200 ms). Nothing else happens, ever |
| Reduce motion | Card in and out as fades (§15), the crossfade and the collapse instant |

**Taps:** "Turn on alert", then Allow = 2 (§7).

**Keys** (sent to narrative, §18 method):

| Key | Max | Slot |
|---|---|---|
| `ALERT_OFFER_TITLE` | 26 | Card title |
| `ALERT_OFFER_BODY_WARNING` | 120, with a 16-character `{name}` | The warning trigger: offers the alert in case this happens while away. May mention "never at night" |
| `ALERT_OFFER_BODY_AWAY` | 120, with a 16-character `{name}` | The away trigger: offers the alert for the next long absence. May mention "never at night" |
| `ALERT_OFFER_YES` | 18 | PrimaryButton, "Turn on alert" (13) |
| `ALERT_OFFER_NO` | 18 | TextButton, "Not now" (7) |
| `ALERT_OFFER_ON` | 60 | After Allow: it's on, and Settings can change it |
| `ALERT_OFFER_OFF` | 60 | After Don't Allow: no alert, and Settings has it if they change their mind |

Rules for the wording:
- Calm, never fear.
- No claim that the alert prevents mold.
- No promise of an exact time.
- The `{name}` is always a living starter, because of the rules above.

**Trigger (sent to `t1-core`):**
- One persisted field in SettingsStore, `alert_offer`: `none` → `armed_warning` or `armed_away` → `done`. Erase resets it to `none`. T1 names it.
- Arming:
  - On the first `AckEventAction` for `warning_signs`: `armed_warning`.
  - On a launch or resume whose away span is 24 h or more: `armed_away`, unless the field already holds `armed_warning`.
  - A warning ack also replaces `armed_away` with `armed_warning`.
  - Never while `is_first_run()`. `alert_offer_pending()` also returns `&""` then, so `{name}` is always set.
- As built by T1:
  - The field is `SettingsStore.alert_offer`, with the values `&"none"`, `&"armed_warning"`, `&"armed_away"` and `&"done"`.
  - On the 10 s `asking` fallback (§21.5), T1 also clears `notifications_asked`, so the row reads state 1.
  - If iOS answers after the fallback, `asked` flips back to true, but the intent stays off.
- `Session.alert_offer_pending() -> StringName`:
  - Returns `&"warning"`, `&"away"` or `&""`.
  - It's `&""` when the field is done or none, when `notification_permission()` isn't `not_asked`, when the intent is on, or when the starter is moldy or the jar is empty.
- `Session.mark_alert_offered()`: sets `done` and saves settings. T3 calls it when the card appears.

### 21.11 The launch cover (proposed by art-director, adopted here)

Today a cold launch goes from iOS's launch screen, to Godot's boot splash, to the first frame. The first two are `launch_bg` #C2B79E, a warm oat that is the mean of the day's first frame at 390 × 844 (art-direction §2.2, §23.2). A day start then changes only content. A night start still steps down hard to the darker night frame (mean about #6B5E4F), and the first draw can hitch while shaders compile. One full-screen cover in `launch_bg` covers that seam. The erase cover (§21.2) is the same cover.

| Rule | Spec |
|---|---|
| When | Every cold launch, first launch included. Not on resume from the background: iOS shows the app's last frame there |
| Hold | The cover is up from the first frame. It lifts once `session_ready` has fired **and** the jar has drawn after it, which is 2 `RenderingServer.frame_post_draw` after `session_ready`. So the player never sees a pre-catch-up jar or the first-draw hitch. **At most 3 s:** if the jar hasn't drawn by then, it lifts anyway, so nobody is ever held behind a blank screen |
| Reveal | 500 ms fade, `CUBIC` `EASE_OUT`. Reduce motion (the stored setting, which loads before the first frame): a 200 ms crossfade |
| Touch | The cover is `STOP` while it holds and `IGNORE` from the moment it starts lifting, so the jar is live during the reveal |
| What comes next | Everything on the launch path starts when the reveal **starts**, not when the cover first appeared: B1's 1.6 s note page and its 2.4 s camera ease (§14.4), or the return flow's time-lapse (§12). The hold never eats their timing |
| Sound | Nothing plays. There is no room tone (D-082): the game is silent until something happens |
| Build | T3 owns the cover: a top-most layer above the UI, with no text, so no contrast needs. T1 has the matching boot splash and default clear color from art |
| QA | AC-09.7 ("first jar frame") measures the first frame the jar **draws** under the cover, not the end of the reveal. Check on the iPhone 13 Pro (device): no visible flash between the launch screen and the cover, a night start that fades in from oat with no hard step, and the 3 s cap |

---

## 22. Phase 6A: "Always know" (D-086, D-087, D-090 to D-092)

Added 2026-12-06. The user asked to always see the temperature and the starter's age, to be able to know its weight (D-086), and to stop being asked when to feed (D-087). The scientist and the director added one honest word while the jar catches up to a new place's temperature (D-091). The director accepted the layout, the fit ladder, the readings card, the footer line and the one-line hint rule (D-092), and kept the routine hint (D-090). Sent to `t3-ui`, `narrative-designer`, `qa-engineer` and `t1-core` on 2026-12-06.

**Measurements in this section.** String widths are measured in Godot 4.7.2's TextServer with `assets/fonts/figtree/Figtree-Variable.ttf` at wght 400 (Regular) and 600 (SemiBold), on the Mac. They're estimates until T3's layout tests and QA's matrix measure the real scene. The plate's inner width is the screen width − 64 (16 pt gutters and 16 pt plate padding on each side): SE 311, 17e 326, 17 Pro 338, Pro Max 376.

### 22.1 The info line (D-086, D-091)

**Where it sits: a subtitle under the starter's name, not a new row.** A 4th plate row would cost about 26 pt at 100% and 35 pt at 150% (T3, measured on 023e630). At 150%, 7 of today's hint strings also wrap on the SE. Together, those put the SE at about 53%, under the 55% floor (§1, D-043). A subtitle under the name is nearly free at 100%, because today's name row is 48 tall only for the gear.

```
 375 × 667 (SE), 100% text, normal variant
 0 ┌─────────────────────────────────────┐
   │ 9:41                        ▮▮▮ ◔   │  safe top 20
28 │ ╭─────────────────────────────────╮ │  HUD plate, padding 16 / 12
   │ │ Bramble                         │ │  name block, line 1: the name (title style, Fraunces)
   │ │ Counter 22 °C · Day 12 · 148 g  │ │  name block, line 2: the info line (body, Regular, ink_muted)
   │ │ ╭─────────────╮            (⚙)  │ │  pill row: status pill left, settings right (48)
   │ │ │ ◠⋆ At its peak │              │ │
   │ │ ╰─────────────╯                 │ │
   │ │ Tall, domed, at its best        │ │  hint, always 1 line (§22.1 hint rule)
175│ ╰─────────────────────────────────╯ │  about 147 tall (was 144)
   │              (toast slot)           │
   │               THE JAR               │  jar region about 412 pt (61.8%)
```

**Layout.**

| Item | Spec |
|---|---|
| Plate rows (normal variant) | Name block / 4 / pill row / 4 / hint. Padding 16 sides, 12 top and bottom, as today |
| Name block | Line 1: the name (title role, Fraunces, auto-fit as today). 2 pt gap. Line 2: the info line. Spans the plate's full inner width |
| The gear | Moves to the right end of the pill row, as in today's unnamed variant (§4). So the name block gets the full width, and the gear no longer changes rows at B4 (§21.6). The pill row is 48 tall, the gear's height |
| Info line style | Body role (16 / 20 / 24 pt), Figtree Regular, ink_muted (6.58:1 on surface, 5.09 at worst on the night plate, §16.1), left-aligned, one line |
| Wrapping | Never. Never ellipsized. The fit ladder below picks what fits |

**Content and format.** Every reading carries its unit or label, so nothing depends on color (rule 7). The line has no color meaning at all.

| Part | Source (StarterSnapshot, rule 2) | Shown as | Key |
|---|---|---|---|
| Place | `location` | The place's name | `LOC_*` (14) |
| Temperature | `temperature_c`, the place's **set** temperature (the proofing box's dial value), `roundi` | "22 °C" | `PLACE_TEMP_C` "{temp} °C" (12) |
| Trend (D-091) | `StarterSnapshot.temperature_trend` (t1-core): `&"warming"` when the place is more than 2 °C above the starter's own `temp_c`, `&"cooling"` when more than 2 °C below (strict), else `&"steady"`, which adds nothing. The starter's `temp_c` itself is **never** shown | An icon plus a word, right after the temperature: "22 °C ↑ warming up". Icons `assets/icons/info_warming.svg` and `info_cooling.svg` (art, faec7a5, merged and drawn by the HUD's `TrendIcon`): a thermometer with a solid bulb and an up or down arrow beside it, so the shape carries it, checked at 16, 20 and 24 pt in ink_muted on the plate. The icon box is the text size plus a 4 pt gap, and the ladder adds it to the measure | `INFO_TEMP_TREND` "{temp} °C {trend}", where {trend} is the icon plus `INFO_TREND_WARMING` / `_COOLING` (14 each) |
| Age | `day_number`: game-designer's "Day N", local calendar days in the player's care, Day 1 on the adoption day, computed in core (D-090) | "Day 12" | `INFO_AGE` (12) |
| Weight | `mass_g`, the starter alone without the jar, `roundi`. It changes only at feeds (D-091). Hooch counts, because it's in the jar | "148 g" | `INFO_WEIGHT` (12) |
| The line | Parts joined in this order: place and temperature (with any trend), age, weight. Narrative's templates take `{temp_text}`, which is `PLACE_TEMP_C` or, while trending, `INFO_TEMP_TREND` | "Counter 22 °C · Day 12 · 148 g" | `INFO_LINE` "{place} {temp_text} · Day {day} · {grams} g" |

**The fit ladder.** It's measured with the TextServer at the current text size against the name block's width, icon included, and re-run when a value, the text size or the screen size changes. The first rendering that fits wins.

| Rung | Renders | Key |
|---|---|---|
| 1 | Place temperature (trend) · age · weight | `INFO_LINE` |
| 2 | Place temperature (trend) · age. The weight is one tap away (readings card) | `INFO_LINE_NO_WEIGHT` |
| 3 | Temperature (trend) · age. The place is one tap away | `INFO_LINE_SHORT` "{temp_text} · Day {day}" |
| 4 | As 3, with the short trend word: "30 °C ↑ warming · Day 9999". Only reached while trending | `INFO_LINE_SHORT` with `INFO_TREND_WARMING_SHORT` / `_COOLING_SHORT` (8 each, **new**, narrative) |
| 5 | As 3, with the trend icon and no word: "40 °C ↑ · Day 27000". Only reached with a 5-digit day while trending, which takes a clock set decades ahead (QA's OD-59). The icon's shape still carries the trend (rule 7), and the full form stays in `INFO_LINE_A11Y` and the readings card. It's honest where clipping would show a wrong number and capping would show a false one | `INFO_LINE_SHORT` with the icon only |

Temperature, the trend (icon and word) and age never drop on any real save, as D-092 says. Rung 5 is the one exception, for an absurd clock. That's the user's "always" for temperature and age. The weight is "able to know": in the line whenever it fits, and always one tap away. Rung 4 shortens the trend word, it doesn't drop it: "cooling down" didn't fit on the SE at 150% even with the icon gone ("18 °C cooling down · Day 120" is 312 pt against 311). Rung 4's worst case, icon included, is 307 pt there (narrative's 40 °C and Day 9999), inside the 311, so the ladder always lands on the smallest phone at the largest text.

**Measured widths (pt, Figtree Regular, Mac; trend rows include the icon at 20 / 24 / 28).**

| String | 100% | 125% | 150% |
|---|---|---|---|
| "Counter 22 °C · Day 12 · 148 g" | 212 | 266 | 318 |
| "Fridge 4 °C · Day 30 · 154 g" | 193 | 242 | 291 |
| "Window sill 18 °C · Day 120 · 154 g" | 242 | 304 | 365 |
| "Proofing box 28 °C · Day 365 · 150 g" | 256 | 322 | 385 |
| "Proofing box 30 °C · Day 9999 · 999 g" (worst, steady) | 266 | 335 | 401 |
| "Proofing box 30 °C · Day 9999" (rung 2) | 214 | 269 | 322 |
| "30 °C · Day 9999" (rung 3) | 119 | 150 | 179 |
| "Counter 22 °C ↑ warming up · Day 12 · 148 g" (rung 1) | 320 | 400 | 478 |
| "Window sill 18 °C ↓ cooling down · Day 120 · 154 g" (rung 1) | 363 | 454 | 544 |
| "Proofing box 40 °C ↓ cooling down · Day 9999 · 999 g" (rung 1, worst) | 388 | 486 | 582 |
| "Counter 22 °C ↑ warming up · Day 12" (rung 2) | 269 | 335 | 401 |
| "Window sill 18 °C ↓ cooling down · Day 120" (rung 2) | 312 | 390 | 467 |
| "Proofing box 40 °C ↓ cooling down · Day 9999" (rung 2, worst) | 336 | 420 | 503 |
| "18 °C ↓ cooling down · Day 120" (rung 3) | 227 | 284 | 340 |
| "40 °C ↓ cooling down · Day 9999" (rung 3, worst) | 241 | 301 | 360 |
| "40 °C ↑ warming · Day 9999" (rung 4, worst) | 206 | 257 | 307 |

So, when steady: at 100%, rung 1 on every phone. At 125%, the SE drops the weight for the longest places. At 150%, the SE and 17e show rung 2, and the 17 Pro and Pro Max show rung 1 for the shorter places. While trending (about 1 to 3.3 h after a move, D-091): at 100%, rung 2 on most phones and rung 1 for short places on the 17e and up. At 125%, rung 3 on most. At 150%, rung 3 or 4 on every phone, depending on the word and the day count. Losing the place name for a few hours is the trade for keeping the word that explains the pill. It's temporary, and the place is one tap away.

**Variants and states.**

| State | The line |
|---|---|
| Normal | Shown |
| Unnamed (the tour from B1 through B6; the beats run B1, B2, B3, B5, B6, then B4) | Hidden. There's no name block, and during B6's demo `apply_snapshot()` is paused, so the line could only show the real starter frozen. It grows in with the name at B4 (§21.6's row grow), showing the real starter's values |
| Empty jar (§14.5) | Only the place and its temperature, under `EMPTY_JAR_TITLE`: `INFO_PLACE` ("Counter, 22 °C"), body Regular ink_muted, never a trend, no age or weight. It's a plain label (`IGNORE`), not a button. This keeps the user's "always" for temperature (t3-ui and narrative asked). The variant keeps the gear in its name row and grows by one body line (about 22 / 27 / 32 pt) |
| Moldy | Shown, as normal |
| Return time-lapse (§12) | The HUD is hidden. It comes back showing the final values at once, with no count-up |
| A sheet open | Tucks away with the plate (§3). The place sheet shows its own numbers |
| A feed (6D) | Tucked for the whole feed. The scale's display and the live plate show the grams, ratio and hydration instead (§25.7) |
| The smell moment | Dims with the HUD (§9) |
| Toast or card showing | Unchanged |

**When it updates.** It always shows the snapshot's values (rule 2).

| Change | When the line changes |
|---|---|
| A place change, the proofing-box dial | At the tap. The plate is tucked behind the place sheet, so it comes back already showing the new place, and the trend if one starts |
| A feed or an adjust (6D) | At the settle beat, together with any change to the pill, never ahead of the jar (§25.9). The Session applies when the lid goes on, so UiRoot holds the last shown reading (`hold_hud()`) until `feed_moment(&"settle")`, 0.6 s after the commit (`HAND_SETTLE_DELAY_S`) |
| A new day | On the first snapshot after local midnight. T1 ticks every 60 s on the grid |
| The trend starting or ending | On the snapshot where it crosses the 2 °C threshold |
| Motion | A 250 ms crossfade of the whole line. No pulse, haptic or sound: it's a reading, not news. Reduce motion: a 120 ms crossfade |
| A rung change | Rides on the same crossfade |

**Touch.** The whole name block is one button (`STOP`). It's at least 44 tall at every text size (about 47 at 100%). A tap (press and lift within 10 pt) opens the readings card, and a second tap closes it, like the pill. The rest of the plate stays `IGNORE`, so a drag that starts there still orbits (§6). A drag that starts on the name block doesn't orbit, the same as the pill and the gear. QA rewords AC-03's plate row to match. Why not `PASS`: the camera would claim the same finger, and taps on the block would count toward a 3D double tap (§23). Pressed: surface_alt fill behind the block, radius 12, 80 / 120 ms. Its `accessibility_name` is `INFO_LINE_A11Y` (120), always the full form (D-055: no new screen-reader work beyond that).

**The readings card.** It sits in the card slot above the bar and is styled and dismissed like the status explainer (§11): a tap anywhere, a swipe down, or any action. There's no auto-hide.

| Row | Content |
|---|---|
| Title | The starter's name (player-typed, no key) |
| Place | `READINGS_PLACE_LABEL` "Where" (14, ink_muted, body), then `INFO_PLACE` "{place}, {temp_text}" (40, ink, body semibold), with the trend icon and the full word while trending |
| Age | `READINGS_AGE_LABEL` "In your care" (14), then `INFO_AGE`. The label keeps "Day 12" from reading as a date |
| Weight | `READINGS_WEIGHT_LABEL` "Weight" (14), then `INFO_WEIGHT` |
| Note | `READINGS_NOTE` (90, ink_muted, body): what the three numbers are (the place's set temperature, days in your care, the starter alone without the jar). Plus `READINGS_TREND_NOTE` (90), only while trending: after a move, it takes up to a few hours to reach the place's temperature |

The card updates live on `state_changed`, with the same 250 ms crossfade, so it never disagrees with the line. Each label sits above its value, so the card never needs a label column. A value can wrap to 2 lines: "Proofing box, 30 °C ↓ cooling down" is 365 pt at 150% SemiBold plus the icon, against the card's 311 inside on the SE. The card grows with its text, which is fine: it sits over the jar for a moment, not in the plate.

Taps: reading all three when the line is shortened takes 1 tap.

**The hint rule, new.** With the info line in the plate, the plate can't also grow from a wrapping hint. So **every hint fits one line at every text size on every iPhone**: measured at most 307 pt at 24 pt Figtree Regular, the SE's 311 minus a 4 pt margin. That replaces §11.1's "at most 2 lines at 125% and 150%". It also means the plate's height no longer changes with the status at larger text (§21.6, row 2 of "When the plate changes height").

| Over 307 pt at 24 pt today | Width |
|---|---|
| `STATUS_COLLAPSING_HINT` "Dome falling, food running low" | 328 |
| `STATUS_UNHEALTHY_HINT` "Warning signs. Look, then feed" | 328 |
| `STATUS_HUNGRY_HINT` "Food's gone. Ready for a feed" | 317 |
| `FORECAST_HINT` with "tomorrow afternoon" / "lunchtime" / "morning" / "evening" | 334 / 335 / 317 / 312 |

Every other hint and window passes. The longest is "Bubbly and climbing steadily" at 306. A shorter fixed part in `FORECAST_HINT` fixes all four forecast forms. Narrative rewords them, and the checker's Max for hint keys becomes 28.

**Accepted as D-092, with one condition:** any trimmed line about mold, hooch or warning signs needs the scientist's sign-off, so a shorter line never says less about safety (rule 5). Narrative's final lines (8a70e40, signed off by the scientist), measured at 24 pt: "Dome falling, nearly hungry" 292, "All eaten. Ready for a feed" 282, "Check for mold, then feed" 280 (`unhealthy`; the scientist turned down "Look closely", which dropped the word mold), "Peaks tomorrow afternoon" 286, "Peaks tomorrow lunchtime" 287. All fit.

**Jar region, measured in the real scene by T3** (Mac estimate, headless layout, `test_phase6_info_line.gd`, 0eb9683 and a753e3b). Plate heights: 148, 162 and 178 pt at 100, 125 and 150%, against 144, 148 and 153 before 6A. My estimates were within 1 pt. The pill row has a fixed 48 pt minimum, so the gear leaving it never moves the plate twice.

| Device | 100% | 125% | 150% | Floor (55%) |
|---|---|---|---|---|
| SE 375 × 667 | 411 (61.6%) | 397 (59.5%) | 381 (57.1%) | 367 |
| 17e 390 × 844 | 527 | 513 | 497 | 464 |
| 17 Pro 402 × 874 | 542 | 528 | 512 | 481 |
| 17 Pro Max 440 × 956 | 624 | 610 | 594 | 526 |
| Android 360 × 640 (printed, not asserted, D-054) | | 49.7% | 42.2% | under the floor |

**Android flag for its phase.** The 360 × 640 phone falls under the 55% floor at 125% and 150% (T3). Android is deferred (D-054), so this is printed, not asserted. The Android phase needs its own answer: a smaller plate at large text, or a lower floor for that size.

**Rungs shown by T3** for [Counter 22 steady, Proofing box 30 Day 9999 steady, Counter warming, Window sill 18 cooling Day 120, Proofing box 40 cooling Day 9999]: SE at 150% [2, 3, 3, 4, 4]; 17e at 150% [1, 2, 3, 3, 4]; Pro Max at 100% all rung 1. The example line is rung 1 at 100% on every iPhone.

**QA checks.** At 4 sizes and 3 text sizes, with the worst strings (a 16-character name, the widest status word, the widest hint, the longest line):
- The jar region is at least 55%.
- The line is 1 line. Its rung is logged per case and reported, not enforced. A case fails only if it skips a rung while an earlier one fits, or if the shown rung doesn't fit.
- On the 360 pt Android phone, the block is 296 pt, under rung 4's worst case. Android is deferred (D-054): it's printed, not asserted, and the clip keeps the plate from widening.
- Each hint key, and `FORECAST_HINT` with every `WINDOW_*`, renders 1 line in the SE plate at 150%.
- The name block is at least 44 tall.
- §4's no-digits rule exempts only the info line and the readings card (their numbers and units).
- After a feed, the line changes at the settle beat, not at the commit when the lid goes on (6D).

### 22.2 The feed sheet: "How much to feed?" (D-087)

**6D retired this sheet (D-115, §25.1).** Feed opens the counter (§25.2), and the sheet's code and keys were deleted (D-123). The routine note now lives in the live plate's note slot (`COUNTER_NOTE_ROUTINE`, §25.7). Kept for the history.

The schedule question and its 3 tiles go. In their place, the same 3 ratios become amounts. The ids are game-designer's: `light` 1:1:1, `medium` 1:2:2 and `hearty` 1:5:5, UI-only and never saved. The sim, `FeedAction.from_preset` and the calibration don't change. This replaces §8.1's block 2 and the footer's first line. Everything else in §8.1 and §8.2 holds, including the Phase 5 tile-fit rules (QA-P5-1, QA-P5-3).

```
 390 × 844, 100% text, everything unlocked, hooch visible (about 540 pt, 64%)
 286 ╭─────────────────────────────────╮
     │              ▬▬                 │  grabber zone 8
     │ Feed  ✓ Same as last time   (✕) │  title row 48
     │ Hooch     [✓Pour off][ Stir in ]│  inline row 44, only when hooch is visible
     │ How much to feed?               │  FEED_AMOUNT_QUESTION, label 22, gap 8
     │ [✓ Light ][ Medium ][ Hearty ]  │  3 tiles, about 60 tall: title, then the ratio
     │ [  1:1:1 ][ 1:2:2  ][ 1:5:5  ]  │
     │ Flour                           │
     │ [✓Bread][Whole][ Rye ][Spelt]   │
     │ Water   [Stiff][✓Standard][Loose]│
     ├─────────────────────────────────┤  footer pinned
     │ Keep 50 g. Add 50 g flour and   │  FEED_AMOUNT_LINE, ink 16 (1 line at 100% on every iPhone)
     │ 50 g water. / It should be at…  │  FORECAST_LINE, ink 16
     │ [            Mix              ] │  primary 56
 802 ╰─────────────────────────────────╯
```

**What changes in §8.1.**

| # | Block | Phase 6A |
|---|---|---|
| 2 | Amount (was Schedule) | `FEED_AMOUNT_QUESTION` above (22 + gap 8), then 3 ChoiceTiles in this order: `FEED_AMOUNT_LIGHT_TITLE`, `_MEDIUM_`, `_HEARTY_` (centered, one word), over the ratio as the value line (no key, as before). All 3 share the tallest height, about 60 at 100%. The measured stack rule holds unchanged. "Medium" is 88 pt at 24 pt SemiBold, inside the SE's 92 pt tile at 150%, so it shouldn't stack on any iPhone |
| 5 | Note | Priority: refusal reason, then `FEED_FIT_FRIDGE` (the fridge: no forecast), the early or rescue note, the routine hint (D-090: `FEED_ROUTINE_NOTE`, on the existing once-a-day condition, and only while the selected tile isn't `hearty`), then `FEED_HOOCH_NOTE`. `FEED_ROUTINE_HINT` and `FEED_FIT_TOO_COOL` / `_TOO_WARM` are gone |
| 6 | Footer | Two lines: `FEED_AMOUNT_LINE` ("Keep 50 g. Add 50 g flour and 50 g water.", 60), then `FORECAST_LINE`. `FEED_DISCARD_LINE` leaves the sheet: "Keep 50 g" says the same thing, and it's the number a baker weighs to (6C). The amount line follows the selected tile, flour and water on every tap (`Session.preview_amount`). The forecast hides in the fridge, as before |

**Why the grams aren't on the tiles** (game-designer preferred them there): "50 · 50 · 50 g" measures 94 pt at 100% and 143 at 150%, and the SE's tile is 92 inside. Every tile would stack at every size. One footer line spells out the selected amount, and comparing tiles takes a tap each, which is cheap and reversible.

**Fit (estimates).** Block 2 drops from 108 to about 90 at 100%, so every §8.1 fit case is about 18 pt shorter. At 100% the footer is unchanged: the amount line is 1 line (302 pt worst, inside 335 on the SE). At 125% and 150% the amount line takes 2 lines (377 and 455 pt), about +27 and +32. The shorter tiles nearly cancel that.

| Case | 17e at 100% | SE at 100% |
|---|---|---|
| Tour and first days: 1 flour, no water | about 318 (38%) | about 284 (43%) |
| Everything unlocked | about 480 (57%) | about 446 (67%) |
| Everything + hooch + a 2-line note (worst) | about 596 (71%), fits | about 562, scrolls about 83 |

At 150% the sheet is full (§8.1), and no tile row stacks. T3's and QA's measured heights replace these.

**Behavior.**

| Rule | Spec |
|---|---|
| Default | Every control opens on last time's value. The first feed ever (B7, tour and skip path) is `light`, `white_bread`, 100% (game-designer) |
| "Same as last time" | Shows while amount + flour + water + hooch equal last time's (hooch only while its row shows). Recomputed on every change |
| An old save | Its last feed maps to a tile with game-designer's rule (f = flour ÷ kept: under 1.4 light, under 3.2 medium, else hearty), with no caption (`Session.amount_for`) |
| Mix | Unchanged: a plain tap, then the tactile sequence (§8.2) |
| Words | Nothing on the sheet suggests a later feed. QA lints the feed keys for "later", "tomorrow", "next", "check", "morning", "tonight" and "in a few hours". The forecast line is exempt, because its window describes the peak |
| Taps | Feed → Mix = 2. Another amount = 3. Amount + flour + water = 5 (§7, unchanged) |

**B7 (§14.4).** The tour feed sheet shows the amount tiles only, with `light` preselected (about 318 pt on the 17e). Read coaches in the jar band: `ONBOARD_FEED_DISCARD` with the ring on the amount line, then `ONBOARD_FEED_AMOUNT` with the ring on the 3 tiles. The ghost band line follows the chosen amount. Taps: 2 (+1 to change the amount). The feed is still `on_time` (fed at the peak, AC-13.7).

### 22.3 Copy for 6A (narrative's keys, slots set here)

The feed sheet's rows below (`FEED_AMOUNT_*`, `ONBOARD_FEED_AMOUNT`), `ONBOARD_FEED_DISCARD` and the routine hint's `FEED_ROUTINE_NOTE` left the catalog with the sheet (D-123). The info line and readings card keys are live.

| Key | Max | Slot |
|---|---|---|
| `INFO_LINE`, `INFO_LINE_NO_WEIGHT` | 60 each | The info line, rungs 1 and 2. Narrative's guard; the real fit is the measured ladder |
| `INFO_LINE_SHORT` | 34 | Rungs 3 and 4 |
| `INFO_TEMP_TREND` | 34 | "{temp} °C {trend}", the `{temp_text}` while trending |
| `INFO_PLACE` | 40 | Readings card: "{place}, {temp_text}" |
| `INFO_AGE` | 12 | "Day {day}", up to 4 digits, no plural |
| `INFO_WEIGHT` | 12 | "{grams} g" |
| `INFO_TREND_WARMING`, `_COOLING` | 14 each | After the temperature (D-091) |
| `INFO_TREND_WARMING_SHORT`, `_COOLING_SHORT` | 8 each | **New:** rung 4 only, "warming" / "cooling" |
| `INFO_LINE_A11Y` | 120 | The name block's accessibility name |
| `READINGS_PLACE_LABEL`, `_AGE_LABEL`, `_WEIGHT_LABEL` | 14 each | Readings card labels |
| `READINGS_NOTE`, `READINGS_TREND_NOTE` | 90 each | Readings card notes |
| `FEED_AMOUNT_QUESTION` | 26 | Feed block 2 label |
| `FEED_AMOUNT_LIGHT_TITLE`, `_MEDIUM_`, `_HEARTY_` | 14 each | Amount tiles. One word keeps the row from stacking |
| `FEED_AMOUNT_LINE` | 60 | Footer line 1. 1 line at 100%, 2 at 125% and 150% |
| `ONBOARD_FEED_AMOUNT` | 60 | B7 read coach, ring on the tiles |
| Status hints and `FORECAST_HINT` | 28 | Was 34. Measured at most 307 pt at 24 pt (§22.1) |

Retired (narrative): `FEED_SCHEDULE_QUESTION`, `FEED_OPTION_*_TITLE`, `FEED_OPTION_SUB`, `FEED_ROUTINE_HINT`, `FEED_FIT_TOO_WARM`, `FEED_FIT_TOO_COOL`, `ONBOARD_FEED_SCHEDULE`, `FEED_DISCARD_LINE` and `FEED_DISCARD_NONE`. `ONBOARD_FEED_DISCARD` is reworded to match the amount line. The routine hint returns under narrative's new key (D-090).

### 22.4 What this changes elsewhere in this doc

| Section | Change |
|---|---|
| §1 principle 2, §4 "No digits rule" | The info line and the readings card are the only exceptions: a baker's three readings (D-086). No digits anywhere else on the main screen |
| §4 HUD variants | Normal: row 1 is the name block (name + info line), row 2 the pill with the gear. Unnamed: unchanged. Empty: unchanged |
| §7 | New rows: read the readings when the line is shortened = 1 (the name block). "Feed with a different ratio" now reads "a different amount" |
| §8.1 | Block 2 and the footer as §22.2. The §8.1 wireframe and fit table are Phase 4's, kept for the history. 6D then retired the whole sheet (§25.15) |
| §11.1, §18 | The hint slot is 1 line at every size, Max 28 |
| §14.4 B7 | As §22.2. 6D moved B7 to the counter (§25.10) |
| §21.6 | The gear changes rows only between normal and empty. The hint no longer changes the plate's height |

---

## 23. Phase 6B: "Hold the jar" (D-088, D-089, D-093)

Added 2026-12-06. Today's view stays as it is: the orbit, the pinch toward the jar, the sheets and the inspection presets (D-089). Holding is a separate mode for close looking. Rules and the "no readings while held" line are game-designer's (mechanics §13, §14). Gestures, layout and motion are set here. Measured widths use the method in §22.

**The times, rates and haptic pulses in §23 stand as built.** They were placeholders (D-096, D-101) until the user played 6B on the iPhone 13 Pro and approved it (D-107). Updated at the 6B exit (2026-12-06) to match the build and D-096, D-099, D-101 and D-104. Lifting, turning and zooming run at the 60 fps cap. They move to 120 only if a device run says so (D-124), which Phase 7's iPhone session measures.

### 23.1 Modes

| Mode | Reached by | The 3D view | The bar | The top plate |
|---|---|---|---|---|
| Counter (today) | Default | Orbit, pinch, inspection presets (§6) | Action bar | Shown |
| Held | A double tap on the jar, or Inspect → "Pick it up" | Turn, look, zoom anywhere (§23.3) | Hold bar (§23.4) | Tucked, as for a sheet |
| Feed on the counter (6D, D-115) | Feed | The counter view, no orbit (§25.3) | Counter bar and pill row (§25.6), with the live plate on top (§25.7) | Tucked |

### 23.2 Lift and put back

**Double tap rules (QA).** A tap moves at most 10 pt (10.0 counts, §6's slop; D-101, QA-P6-20) and releases within 500 ms. A double tap is two taps, at most 300 ms from the first release to the second press, with the two presses at most 24 pt apart. It fires on the second release.

| Case | Result |
|---|---|
| Both presses inside the jar's hit area, on the counter | **Lift.** The first tap's poke or tink has already played (no delay on single taps, as today) |
| Either press outside the hit area, on the counter | Today's camera reset (§6) |
| While held, anywhere in 3D, on the jar or off it | **Put back** |
| During the lift, anywhere in 3D | **Put back**, turning around from where it is (D-105) |
| During the put back, both presses inside the jar's hit area | **Lift** again, turning around from where it is (D-105) |
| During the put back, either press outside the hit area | Nothing. No camera reset (D-105) |
| The second touch turns into a drag | No double tap. It's an orbit (counter) or a turn (held) |
| A tap on any `STOP` control (name block, pill, gear, bar or hold-bar buttons, cards, toasts, the lid pill) | Never reaches 3D, never counts, and breaks a pair in progress (D-101, QA-P6-21) |
| Two taps on the lid (counter) | Lift. The lid's single-tap assist waits 300 ms for that second tap (§23.6) |

**The jar's hit area** is its screen-projected bounding rect (glass, band and the lid while it's on the jar; not a lid resting on the counter, not the shadow), padded by 8 pt on each side and recomputed each frame. At the SE home frame the jar with its lid is about 146 × 351 pt, so the hit area is about 162 × 367 pt with the pad (estimate: t3-ui's layout matrix on the Mac; D-105).

**When lifting is off.** During the tour (until B8 ends), and while a sheet, the smell moment, an inspection framing, a feed on the counter (until its settle beat, §25.9) or the return time-lapse owns the screen. A double tap there does what it does today. A moldy jar and an empty jar can be held (mechanics §13).

**The button way in.** Inspect's grid has 5 chips in 6 slots. The 6th becomes a "Pick it up" chip (`INSPECT_CHIP_HOLD`), styled like the others with a hand icon. It closes the sheet and lifts. That's 2 taps, for players who can't double tap. It's a UI action, not an inspection kind.

The times below are ux's, as built: D-101 (QA-P6-16) kept them over D-096's 0.45 and 0.40 s. The user approved them on the iPhone 13 Pro (D-107).

| Motion | Spec |
|---|---|
| Lift | 500 ms, sine in and out for both the jar and the camera, as built (D-105) and approved on the iPhone (D-107). The first spec was `CUBIC` `EASE_OUT`. Every lift starts at 1× zoom (D-101). In the same 500 ms the camera eases to the home pose, at the home yaw (−12°, the yaw the wall coverage was composed at; tech-architect), and holds that yaw while held. So the baked wall (D-078) is behind the held jar. The jar rises off the counter and comes toward the player, ending centered in the free region with its height at about 70% of it at 1× zoom (SE: the region is about 559 pt with the plate tucked). Art and T2 set the exact pose |
| Plate and bar | The top plate tucks (§3's tuck, 280 ms). The action bar crossfades to the hold bar on the same 72 pt plate (200 ms) |
| Contact ring and shadow | Fade out over the lift and back in over the put back. At +60° pitch the ring would sit right behind the held jar (art-director) |
| Put back | 450 ms, sine in and out for both the jar and the camera, as built (D-105; the first spec was `CUBIC` `EASE_IN_OUT`). The jar returns to its spot with its original rotation and the camera resumes from home. As the put back starts, the hold bar's buttons stop acting and the jar region goes back to the counter's, so the camera eases home during it. As the jar lands, the hold bar crossfades back and the plate untucks (D-101) |
| Haptics | Lift: `jar_lift`, medium (`lid_free`'s pulse), as the jar leaves the counter. Put back: `jar_set_down`, light (`tap`'s pulse), as the jar lands (D-104). Neither fires on a snap (the app going to the background, or a sheet that opens while the jar is held) or on a refused lift. A move turned around halfway adds none: one `jar_lift` when it leaves the counter, one `jar_set_down` when it lands. Under reduce motion both still fire: reduce motion changes how the jar moves, not what the player did. Each can be turned off with Haptics (§14.3) |
| Sound | Lift: glass leaving wood (`jar_lift`). Put back: a soft set-down (`jar_set_down`). sound-designer's, played at the same two moments as the haptics, never on a snap (D-099, D-104) |
| Reduce motion | Lift and put back are 200 ms crossfades to the end pose. No inertia anywhere |

### 23.3 While held

| Gesture | Result | Haptic |
|---|---|---|
| One-finger drag, horizontal part | Turns the jar on its own axis, unbounded, 0.5° per pt (a full turn is about 2 swipes on the SE). Inertia τ 250 ms, off with reduce motion | none |
| One-finger drag, vertical part | The camera pitches around the held jar: −5° to +35° with the lid on, up to +60° with the lid off (a look down into the mouth). 5° rubber band. The jar never tilts, so nothing sloshes (D-088) | none |
| Two-finger pinch | Zoom toward the fingers' midpoint (the point under the fingers stays under them), 1× to 3×, 8% rubber band. Art sets the top from the texture detail. The camera never comes within 0.12 m of the jar's outside (D-096's zoom floor): a hard stop with no band, which can end the zoom before 3× | light tick at each limit, the 0.12 m stop included |
| Two-finger drag | Pans, clamped so the jar's rect still covers the screen center. The point under the fingers stays under them (D-104) | none |
| Single tap | Pokes or tinks, as today, and sets the **look point**. When zoomed past 1.05× (1× with room for rounding, D-101), the view recenters on it over 300 ms | light |
| Double tap | Put back (§23.2) | light, as the jar lands (`jar_set_down`, §23.2) |

Both parts of a one-finger drag apply at once, like today's orbit. Art measured the held sweep (pitch −10° to +65°, 0.15 to 0.70 m): 0 wall misses, and 3× zoom at the held framing stays outside art's 0.12 m limit from the glass. Art found the side bubble mask repeated every 90° of turn. The wrap-around mask fixes it (art and T2, merged at 4600383). Holding never makes a reading, card, journal line or sim change (mechanics §13). The jar draws only `VisualMapper` output, so zoom shows the same signs bigger, never extra ones (rule 2).

### 23.4 The hold bar

```
 SE, 335 pt bar plate, 72 tall (same plate as the action bar)
 ╭───────────────────────────────────────────╮
 │  ⟲      ⊖       ⤓          ⊕       ⟳     │  icons 28
 │ Turn  Farther  Put back  Closer  Turn     │  bar label role, 14 / 16 / 16
 ╰───────────────────────────────────────────╯
   63      63        83        63      63      slot widths (pt)
```

| Button | Action | Notes |
|---|---|---|
| Turn (left) | Turns the jar 45° to the left, 300 ms `CUBIC` `EASE_OUT` | Mirrored arrow icons tell the two Turn buttons apart. Their `accessibility_name`s differ |
| Farther | Zoom ÷ 1.5 toward 1×, 300 ms (D-101, QA-P6-18) | Dims at 1×, where every lift starts (the disabled style plus a light tick on tap, never color alone) |
| Put back | Put back (§23.2) | The center slot, the easiest reach, and wider, because "Put back" is 64 pt at 16 pt |
| Closer | Zoom × 1.5 toward the look point, up to 3× or the 0.12 m stop (§23.3), 300 ms | The one-handed zoom D-089 asks for: tap a spot, then Closer. Dims at the top, which the 0.12 m stop can bring before 3× (`jar_hold_zoom_changed`, D-099) |
| Turn (right) | Turns 45° to the right | |

Every hold gesture has a button here (mechanics §13). Long-press shows the large label popup (§6). While the jar is being set down, the buttons do nothing (D-101). Reduce motion: the steps are cuts. The 45° and ×1.5 steps and their 300 ms are as built and approved on the iPhone 13 Pro (D-107). Labels are measured at 16 pt SemiBold: "Farther" 53, "Closer" 47, "Turn" 32, "Put back" 64. Two-word labels don't fit: "Turn right" is 71 against 63.

### 23.5 Events, background and edge cases

| Case | Held jar |
|---|---|
| `info`, `nudge` | Wait, as for an open sheet (mechanics §7.3) |
| `attention` | The jar is put back (450 ms), then its sheet shows. No idle timer (mechanics §13, agreed) |
| Background, relaunch | Back in its place at resume, with no animation, sound or haptic (a snap, §23.2) |
| Idle camera return (§6, 20 s) | Off while held |
| The lid | Stays as it was. It can't be unscrewed in the hand. The lid pill (§23.6) hides while held |
| Moldy | Can be held. The lid stays on, and the mold shows through the glass as today |

### 23.6 The screw lid (counter only)

Two lid trips keep their own times (D-101, QA-P6-17). The **assist** (a tap on the lid, or the "Put lid on" pill) takes 0.8 s. The **automatic trip** a holder runs on its own (smell, the inspect views into the jar, the place move's close, mold) takes 0.7 s: 0.35 s to unscrew and 0.35 s to carry. Both are as built and approved on the iPhone 13 Pro (D-107).

| Interaction | Spec |
|---|---|
| Twist off | A one-finger drag that **starts on the lid** twists it and never orbits. The horizontal part turns it, 1.5° per pt. Rightward unscrews, which matches the real direction when the finger is on the front of the lid. One full turn (art: the neck has 1.25 turns, and the closed lid stops a quarter turn short of snug, so it never seals) is about 240 pt of drag. A light tick and a thread click every 45°. At one turn it comes free (medium haptic, a soft pop). On release it arcs to its resting spot beside the jar, 0.6 s. Released before a full turn, it stays at that angle |
| Carry and seat | A drag that starts on the resting lid carries it over the counter. Dropped within 30 pt of the rim, it seats on the mouth in 300 ms. Dropped anywhere else, it returns to its spot in 300 ms (D-101, QA-P6-22) |
| Twist on | On a seated lid, a leftward twist screws it on, with ticks, ending in a firm snug (medium haptic) at one turn. "Closed" is always loose enough for gas to escape. There's no tightening and no airtight state (mechanics §14). If no twist comes within 1.0 s of seating, it screws itself on in 0.5 s (D-101) |
| One-tap assist | A single tap on the lid opens it (unscrews and sets it aside, 0.8 s) or closes it (lifts, seats and screws, 0.8 s). It waits 300 ms for a possible double tap (§23.2). Like a tap on the glass, it also dismisses a card (D-101) |
| "Put lid on" pill | While the lid is off on the counter: a pill button (`LID_BTN_CLOSE`, "Put lid on", 44 tall; narrative avoided "Close" so nothing reads as sealing) at the bottom right of the jar region, 12 pt above the bar, near the resting lid. One tap closes it with the 0.8 s assist. It hides while a card shows or the jar is held, and comes back after |
| Size | Hit rects are the lid's projected rect padded by 8 pt, as for the jar, and clear 60 × 60 pt (art-director, measured). The seated screw lid's hit rect on the SE home frame is 146 × 87 pt, as built (D-104). The 146 × 62 pt in earlier drafts was the old, shorter lid. Resting, it sits behind and right of the jar, 61 pt clear of the glass on the SE (58 with the info line), fully on screen. On phones 390 pt wide, like the 13 Pro, its right edge trims 19 pt (T2, measured at bc59be7; D-105). Its padded rect can overlap the glass, and a press where the glass or the starter is in front goes to the jar, never to the resting lid (QA-P6-23) |
| Smell, views into the jar | Lid on: they open and close it themselves with the 0.7 s automatic trip, still 1 tap (D-079, D-101). A view into the jar waits until the lid is three quarters of the way through its trip (`LID_LEAD_T` 1.5 of 2) before the camera leaves (D-104). Lid off: they use the open jar and leave it off |
| Place | Screws the lid on with the 0.7 s automatic trip before the jar moves |
| Not saved | On at every launch and every return from the background. Exception: a feed resumed within 10 minutes keeps the lid as it was left (§25.9) |
| Moldy, empty jar | Can't be opened. A tap or twist rattles it (3° and back, 200 ms, two light haptics). Moldy adds the existing `REASON_MOLDY_LOCKED` toast. If `moldy` begins while the lid is off, it goes back on with the 0.7 s automatic trip before the `mold_found` sheet. The sheet waits for the lid to be on, with a 3 s cap that should never fire (D-101). While mold locks the lid, smell shows no wisps (D-104) |
| When lifting is off | Lid gestures follow lifting (§23.2, "When lifting is off"; D-099). While it's off, a press on the lid orbits and a tap on it tinks, like the glass. A request from a button (`lid_requested`) still works. In the tour that means lid gestures are off outside B7's feed on the counter (§25.10). During a feed the twist and carry work, and the one-tap assist and the "Put lid on" pill are off (§25.4) |
| Covers | Lid gestures exist for `loose_lid` and `tight_lid` only, never `cloth` (D-104) |
| Reduce motion | The twist still follows the finger. The arc, seat, assist and automatic trip become 200 ms crossfades |

**Routing (as built, D-105).** Hit tests are analytic, with no colliders. On press, the rig tries the seated lid's padded rect first, then the resting lid's padded rect, except where the glass or the starter is in front of the resting lid (QA-P6-23). If a lid wins, it owns that finger until release, the same claim rule as the camera (§6 rule 1). Otherwise the press goes to the jar and orbit as today.

### 23.7 Teaching

| Coach | Trigger (mechanics §13) | Placement | Dismissed by |
|---|---|---|---|
| `HOLD_COACH_INVITE` (read) | Once, after the tour: the first time the main screen is idle for 3 s with the starter `active`, `near_peak` or `at_peak`. Dropped for good if the player lifts the jar before it shows (D-105; game-designer may revisit the trigger in 6C) | In the jar band, with a soft ring around the jar | Any touch. A double tap also lifts. Never auto-hides, but it goes when anything else takes the screen (D-105) |
| `HOLD_COACH_HELD` (read) | The first time the jar is held | Above the hold bar, centered. A 12 pt pointer points down at Put back, its tip 12 pt above the hold bar's plate, so the card's body ends 24 pt above it. A ring on the bar | Any touch |

Neither ever shows again (`hold_invite_seen` and `hold_coach_seen`, stored with the other first-time flags, D-099). Both are coach marks (§17): 280 pt wide (the screen width less 32 pt, if that's narrower), and only as tall as their text (QA-P6-24, fixed at 5af2c38).

### 23.8 Tap budgets and QA

| Path | Taps |
|---|---|
| Lift | 2 (a double tap), or 2 (Inspect → Pick it up) |
| Put back | 1 (Put back) or 2 (a double tap) |
| Open or close the lid | 1 (a tap on the lid, or the "Put lid on" pill) |

**QA checks:** the double tap table (§23.2) at the hit area's edges, and a tap that moves exactly 10.0 pt; taps on every `STOP` control never lift; one `jar_lift` and one `jar_set_down` per lift and put back, also under reduce motion, and none on a snap; the hold bar's labels fit at 16 pt on the SE; an `attention` event puts the jar back first; background resets the hold and the lid; reduce motion gives crossfades and no inertia; a lid drag never orbits and an off-lid drag never twists; the moldy lid never opens.

---

## 24. Phase 6C: "Feed by hand" (D-088, D-093)

**6D (D-115) replaces most of this section. §25.1 lists what survives.**

Added 2026-12-06. The steps, bounds and rules are game-designer's (mechanics §15) and the scientist's (§15.4). The flow, the screen, the gestures and the feel are set here. Nothing can fail, every step has a one-tap "Do it for me", and the quick path stays 2 taps.

### 24.1 The feed sheet's two finishes

The sheet (§22.2) is the plan: amount, flour, water, hooch. Its footer ends with two buttons instead of Mix.

| Item | Spec |
|---|---|
| "Do it for me" (`FEED_BTN_DO_IT`) | Secondary. Today's Mix and its tactile sequence (§8.2). With the lid on, the sequence unscrews and screws it back. With the lid off, it leaves it off |
| "By hand" (`FEED_BTN_BY_HAND`) | Primary. Starts the steps (§24.2) |
| Layout | Side by side when both labels fit half the width, "Do it for me" on the left. Stacked otherwise, "Do it for me" above and "By hand" at the bottom. Measured on the SE (half width 151, padding 32): "Do it for me" is 124 at 100% and 146 at 125%, so side by side; 172 at 150%, so stacked (+64 pt on the pinned footer) |
| "Last time" row | When the last feed matched no tile at any water preset (within 1 g each for keep, flour and water, mechanics §15.6), a full-width option sits above the 3 tiles: `FEED_LAST_TIME_TITLE` over `FEED_LAST_TIME_VALUE` ("20 · 90 · 90 g"). It's preselected, with "Same as last time". The row and the 3 tiles are one single-choice group. While it's selected, the water row hides (200 ms collapse, instant with reduce motion), because its water is part of the recipe. Picking a tile brings the water row back. It adds about 68 pt |
| Tour and skip path | B7 runs by hand with coaches (§24.7). The skip path shows both buttons, no coaches |

### 24.2 The steps

The jar sits on the kitchen scale for the whole feed (mechanics §15.2). Steps that don't apply don't show: Open only with the lid on, and Hooch only when there's hooch.

| # | Step | Camera (T2 and art tune) | On the jar | Action button | "Do it for me" | Next |
|---|---|---|---|---|---|---|
| 1 | Open | Home, lid in view | Twist the lid off, or tap it (§23.6) | none | Unscrews it, 0.8 s | none: goes on when the lid is off |
| 2 | Hooch | A little higher, on the liquid layer | Press and hold | "Pour it off" (hold): the jar tips over the bowl while held, at most 35° (the starter is drawn level in jar space, so a deeper tip would tilt its line), and the hooch band thins as it pours, about 1.5 s of holding for all of it. The scale drops by about 0.3 × `hooch` × `mass_g` in total (scientist). Let go and the jar tips back | The plan's choice | Before any pouring: stir it in, and the prompt says so. Once any hooch has poured: Next finishes the pour-off, and the rest pours on its own (0.6 s, a cut with reduce motion), because the sim's choice is all or nothing (mechanics §15.2, 3508b20). The prompt switches to `HAND_STEP_HOOCH_POURING_PROMPT` |
| 3 | Discard | The mouth, the bowl and the scale's display | Press and hold | "Spoon out" (hold) | Leaves exactly the target | Keeps what's there |
| 4 | Flour | Above the mouth, pitch about 25° | Press and hold | "Add flour" (hold) | Adds exactly the target | Accepts at or above the minimum |
| 5 | Water | The same | Press and hold | "Pour water" (hold) | Adds exactly the target | Accepts at or above the minimum and a 50 g total |
| 6 | Stir | From above, about 45°, into the mouth | Circles on the jar, either way | "Stir" (hold): fills a ring over 3 s | Stirs and scrapes down the glass, 2.5 s | none: goes on when the ring is full and the scrape-down plays (1 s) |
| 7 | Band | Side, at the band (the `height` framing) | Drag the band up or down | none | Slides it to the surface, 0.6 s | Skips. The band moves itself when the lid closes |
| 8 | Close | Home | Carry the lid on and twist it, or tap it | none | Screws it on, 0.8 s. **This applies the feed** | none |

- "Do it for me" lands exactly on the target, holds the result for 500 ms (300 with reduce motion), then goes to the next step.
- Past the target, "Do it for me" dims for that step, because nothing can be taken back out (mechanics §15.3). Next still accepts.
- The jar sits 20 mm higher on the scale (art's round scale, 150 mm across, its display on the front of the top face), so every step framing's target moves up 20 mm.
- Camera moves between steps take 400 ms, `CUBIC` `EASE_IN_OUT`. Orbit, pinch and the double tap are off during the hand feed: a touch on the jar is the step's action.
- Wherever the band is released, it eases to the true surface level, because it must mark where this feed started (mechanics §15.3, rule 2).

**The hold.** It's the same on the action button and on the jar. The rates are tuning knobs for T2 on the iPhone. Hooch has no grams to aim for, so its hold is the 1.5 s pour above.

| Phase | Rate |
|---|---|
| A press under 250 ms (a tap) | Exactly 1 g, for fine tuning. A selection tick |
| Held, first second | 10 g/s |
| After 1 s | 30 g/s |
| Within 10 g of the target | 5 g/s |
| At the target | Stops there for 400 ms (a catch) with a medium haptic. Still held, it goes on at 5 g/s |
| At a bound | Stops, with the bound's note and two light haptics |

So 100 g takes about 5 s, and landing on the target by hand is easy.

### 24.3 The step panel

The HUD plate tucks, as for a sheet. The panel replaces the action bar and sits in the thumb zone. It has no grabber and no swipe-down, because ✕ is the only way out.

```
 375 × 667 (SE), 100% text, Discard step
 0 ┌─────────────────────────────────────┐
   │ 9:41                        ▮▮▮ ◔   │  plate tucked
   │     bowl      ╭─────╮               │
   │      ◡       │ jar │                │  3D: the jar on the scale, step framing
   │              ╰─────╯                │  jar region about 327 pt (49%)
   │           [ 148 g ]                 │  the 3D scale's display mirrors the readout
347│ ╭─────────────────────────────────╮ │  step panel: surface, top radius 24
   │ │          ● ● ◉ ○ ○ ○            │ │  step dots, 16
   │ │ ‹      Discard              (✕) │ │  header 48: back, title, close
   │ │ Spoon out starter until the     │ │  prompt, body, up to 2 lines
   │ │ scale reads 50 g.               │ │
   │ │ 148 g                Keep 50 g  │ │  readout: display 34 SemiBold, target 17 SemiBold
   │ │ ├──────────▲────────────────────┤ │  scale bar 8 tall, target marker
   │ │ (note slot, 0 to 2 lines)       │ │
   │ │ [          Spoon out          ] │ │  action button 56: hold, or tap for 1 g
   │ │ [ Do it for me ] [    Next    ] │ │  56, side by side or stacked (§24.1 rule)
667└─────────────────────────────────────┘
```

| Part | Spec |
|---|---|
| Step dots | Done is filled, current is ringed, to come is hollow: three shapes, not colors. Only the steps that will show. `accessibility_name`: `HAND_A11Y_PROGRESS` ("Step 3 of 6") |
| Header | ‹ back (44 × 44, only where going back is allowed, §24.5), the title (`HAND_STEP_*_TITLE`, title role), ✕ (44 × 44, `HAND_A11Y_CLOSE`). A 14-character title at 30 pt fits between them on the SE |
| Prompt | `HAND_STEP_*_PROMPT`, body ink, at most 2 lines at 150% on the SE (Max 48) |
| Readout | The number reuses `INFO_WEIGHT` ("148 g") in the display role, 34 / 40 / 44 pt SemiBold, with tabular figures so it doesn't jitter: `opentype_features = {"tnum": 1}` on the readout's FontVariation. Figtree has `tnum` (art-director read the GSUB list; I checked in Godot 4.7.2: at 34 pt SemiBold, "111 g", "148 g" and "000 g" all measure 92.0 pt with it on, against 71 to 94 pt with it off). The target (`HAND_TARGET_KEEP` or `_ADD`) is right-aligned on the same line in the button role. At 150%: 110 + 120 pt, inside 311 |
| Scale bar | 8 pt track, full width. The fill shows the reading. The target is a 2 × 16 pt notch with a triangle marker above it. On target, the marker becomes a check (a shape). Past it, the fill just continues: no red, no word, no grade (mechanics §15.3). Non-text contrast at least 3:1 |
| Note slot | One note at a time, body ink_muted, at most 2 lines (Max 50). Priority: why Next is waiting, then a bound just reached, then a soft note, then `HAND_ON_TARGET` |
| Action button | 56 tall, full width, primary style, with a fill that tracks the hold. Hidden on Open, Band and Close. `accessibility_name` is its label |
| Bottom row | "Do it for me" (secondary) and Next (primary). Side by side or stacked, by the §24.1 rule. Next is hidden on Open, Stir and Close |
| Height | SE at 100%: about 320 pt, or 364 with a 2-line note. At 150%: about 413 to 477. The jar keeps at least the 160 pt band (§3). If the content would pass that, the prompt and note scroll, and the controls never do |

**What the scale reads** (mechanics §15.2): each step's own ingredient, so going back never confuses the number.

| Step | Readout | Target |
|---|---|---|
| Open, Hooch | The starter in the jar (the jar is tared) | none |
| Discard | The starter left in the jar | `HAND_TARGET_KEEP`: the plan's keep, or all of it if the jar holds less |
| Flour | Flour added so far. The scale tares itself as the step starts: its button presses and the display zeroes, with a soft beep, so the habit shows without a tap | `HAND_TARGET_ADD`: the plan's flour |
| Water | Water added so far (tared) | `HAND_TARGET_ADD`: the plan's water |
| Stir, Band, Close | The total in the jar | none |

### 24.4 Bounds and notes

The numbers are mechanics §15.4 (D-093). Reaching a bound is never a failure.

| Bound | What happens | Note |
|---|---|---|
| Keep, 5 g minimum | The spoon comes up empty at 5 g | `HAND_NOTE_KEEP_MIN` |
| Keep, 100 g maximum (or the weight after any pour-off) | Next waits | `HAND_NOTE_KEEP_MAX` |
| Flour minimum: 10 g and half the kept grams | Next waits | `HAND_NOTE_FLOUR_MIN` |
| Flour maximum: (200 − kept) ÷ 2, whole grams | Adding stops | `HAND_NOTE_FLOUR_MAX` |
| Water minimum: 50% of the flour | Next waits | `HAND_NOTE_WATER_MIN` |
| Water maximum: 150% of the flour | Pouring stops | `HAND_NOTE_WATER_MAX`. If the 200 g total stops the water first (with flour at its cap, water stops at 100%), `HAND_NOTE_TOTAL_MAX` shows instead |
| Total over 200 g | Adding and pouring stop | `HAND_NOTE_TOTAL_MAX` (the 200 g cap waits on art's headroom check, D-093) |
| Total under 50 g at Water | Next waits | `HAND_NOTE_TOTAL_MIN`, with an inline `HAND_BTN_MORE_FLOUR` button that goes back to Flour |
| Soft: less flour than kept (thinner than 1:1) | Nothing stops | `HAND_NOTE_THIN`, from Water on |
| Soft: flour over 10 × kept (a bigger feed than 1:10) | Nothing stops | `HAND_NOTE_BIG`, from Water on (the scientist renamed it: "thick" means stiff in baking) |

- Soft notes start at Water. A reading on its way up during Flour isn't the feed yet, so it never flashes a note.
- A waiting Next stays tappable. It shows the disabled style, and a tap pulses the note once with two light haptics. The note always says why, so the state isn't shown by color alone.

### 24.5 Going back and leaving

| Case | Rule |
|---|---|
| ‹ on Flour | Back to Discard, only while no flour has gone in (starter can't be put back, mechanics §15.5) |
| ‹ on Water | Back to Flour to add more. Next returns to Water with the water already added. Allowed until stirring starts |
| After Stir starts | No ‹. The grams are locked |
| ✕ | Ends the feed at any step, with no confirm. The props retract, the jar crossfades (300 ms) back to how it was, the plate and bar return, and a toast (`HAND_TOAST_STOPPED`) says nothing changed |
| Background, back within 10 minutes | Resumes at the same step, with the readout and the lid as they were (game-designer, 6acc554) |
| Background, back after 10 minutes or more | The draft is dropped. The toast shows after the return flow |
| The app is killed | Dropped, with no toast |
| `moldy` begins mid-feed | The feed ends at once: the props retract, the lid goes back on (the 0.7 s automatic trip, §23.6 and D-101; a cut with reduce motion), then `mold_found`. No toast |
| Events | Wait until the lid closes, as for an open sheet (mechanics §15.7) |

### 24.6 Applying the feed

At Close, one `FeedAction` with the measured grams applies (mechanics §15.7). Then the settle beat runs as for any feed (§8.2): the camera eases home (600 ms), the props retract, the pill and the info line change at `feed_moment(&"settle")` (§22.1), and the result card shows the forecast for those grams. The success haptic plays as the lid snugs.

**Mid-feed visuals.** The jar shows the step in progress from the hand-feed draft: a lower level after spooning, flour on top, water, then mixing (D-088). The sim's look returns when the lid closes. The status pill and info line are tucked away the whole time, so they never show a draft.

### 24.7 The tour (B7)

| Item | Spec |
|---|---|
| Flow | The feed sheet with `light` preselected, then "By hand". The B7 read coaches (§22.2) come first, then the do-coach `ONBOARD_FEED_BY_HAND` rings "By hand" |
| Steps | One do-coach per step (`ONBOARD_HAND_*`) in the jar band, with a ring on the step's action: the lid, the action button or the band. "Do it for me" is always visible, so tapping straight through is fine. Coaches never block |
| Length | The tour target goes to 8 minutes (D-093). "Skip tour" stays at every beat |
| Taps | Feed, By hand, then "Do it for me" on each step: 9 (the tour starter has no hooch) |

### 24.8 Motion, haptics and sound

| Moment | Motion | Reduce motion | Haptic |
|---|---|---|---|
| Entry (By hand) | Sheet down, props in, camera to step 1, 600 ms | 200 ms crossfade | none |
| Step change | Camera 400 ms `CUBIC` `EASE_IN_OUT` | Cut under a 150 ms crossfade | none |
| Hold starts / each 5 g / a 1 g tap | The spoon, scoop or jug moves | The level steps with the reading | light / selection / selection |
| Target reached | The marker turns to a check | Same | medium |
| A bound, or a tap on a waiting Next | The motion stops | Same | two light |
| Stir | The spoon circles; the ring fills | The spoon stays still and the surface crossfades from lumpy to smooth as the ring fills | light per circle, medium at the end |
| "Do it for me" | 0.6 to 2.5 s per step (above) | 300 ms | as the step |
| Feed applied | The lid snugs, then the settle beat | Crossfades | success |

Every haptic follows the Haptics setting. Sounds are sound-designer's: the spoon, the flour, the water, the stir and scrape, the scale's beep, the lid threads.

### 24.9 Tap budgets and QA

| Path | Taps |
|---|---|
| Feed like last time, quick | 2: Feed, Do it for me (BT-13; the "Last time" row is preselected when it shows) |
| By hand, "Do it for me" on every step | 9, or 10 with hooch |
| By hand with gestures | No budget. It's the deliberate path |

**QA checks:**
- At the 4 iPhones × 3 text sizes, with the longest prompt and a 2-line note, the panel leaves the jar at least 160 pt.
- A tap adds exactly 1 g, and "Do it for me" lands exactly on the target.
- Holds stop at each bound with the right note. Next waits with the right note.
- ✕ applies nothing and shows the toast.
- Background under 10 minutes resumes; 10 minutes or more drops, with the toast. A kill drops, with no toast.
- `moldy` mid-feed ends it.
- One `FeedAction` with the measured grams applies at Close, and the info line changes at the settle beat.
- No step, coach or note shows or suggests tasting the starter or licking the spoon (mechanics §15.9).

### 24.10 What 6B and 6C change elsewhere in this doc

| Section | Change |
|---|---|
| §6 Gesture map | Double tap: on the jar lifts it, off the jar resets the camera (§23.2). A drag that starts on the lid twists or carries it (§23.6) |
| §7 | New rows from §23.8 and §24.9 |
| §8.2 | Mix becomes "Do it for me". "By hand" is the primary finish (§24.1) |
| §10 | Inspect's 6th slot holds "Pick it up" (§23.2) |
| §15, §17 | New motion rows (§23.2, §24.8). New components: the hold bar and its buttons, the lid pill, the step panel, the hold action button (with its fill), the scale readout and bar, the step dots. Each has normal, pressed and disabled states, and the action button adds "holding" |
| §18 | The copy slots in §24.11 |

### 24.11 Copy slots for 6B and 6C (narrative writes them)

| Key | Max | Slot |
|---|---|---|
| `HOLD_COACH_INVITE`, `HOLD_COACH_HELD` | 60 each | Read coaches (§23.7) |
| `HOLD_BAR_TURN`, `HOLD_BAR_CLOSER`, `HOLD_BAR_FARTHER` | 7 each | Hold-bar labels. `HOLD_BAR_TURN` is under both turn buttons |
| `HOLD_BAR_PUT_BACK` | 8 | The wider center slot |
| `HOLD_A11Y_TURN_LEFT`, `_TURN_RIGHT`, `_CLOSER`, `_FARTHER`, `_PUT_BACK` | 40 each | Accessibility names |
| `INSPECT_CHIP_HOLD` | 11 | Inspect's "Pick it up" chip |
| `LID_BTN_CLOSE` | 12 | The lid pill |
| `FEED_BTN_BY_HAND`, `FEED_BTN_DO_IT` | 18 each | The sheet's finishes. "Do it for me" is reused on every step |
| `FEED_LAST_TIME_TITLE` / `FEED_LAST_TIME_VALUE` | 14 / 24 | The "Last time" row. The value is "{keep_g} · {flour_g} · {water_g} g" ({flour} is the flour's name elsewhere) |
| `HAND_STEP_{OPEN,HOOCH,DISCARD,FLOUR,WATER,STIR,BAND,CLOSE}_TITLE` | 14 each | Step titles |
| `HAND_STEP_*_PROMPT` | 48 each | 2 lines at 150% on the SE |
| `HAND_STEP_DISCARD_ALL_PROMPT` | 48 | Narrative's addition: Discard when the jar holds less than the keep |
| `HAND_STEP_HOOCH_POURING_PROMPT` | 48 | **New:** Hooch once pouring has started, when Next finishes the pour-off |
| `HAND_ACTION_{HOOCH,DISCARD,FLOUR,WATER,STIR}` | 18 each | Action buttons |
| `HAND_BTN_NEXT` | 12 | |
| `HAND_TARGET_KEEP`, `HAND_TARGET_ADD` | 14 each | "Keep {grams} g", "Add {grams} g" |
| `HAND_ON_TARGET` | 12 | Note slot, last priority |
| `HAND_NOTE_*` (8 bounds, plus `_THIN` and `_BIG`) | 50 each | Never "wrong" |
| `HAND_BTN_MORE_FLOUR` | 18 | Inline in `HAND_NOTE_TOTAL_MIN` |
| `HAND_TOAST_STOPPED` | 60 | After ✕ or a dropped draft |
| `ONBOARD_FEED_BY_HAND` | 60 | Narrative's addition: B7 do-coach ringing "By hand" |
| `ONBOARD_HAND_*` | 60 each | B7 do-coaches, one per step |
| `HAND_A11Y_CLOSE`, `HAND_A11Y_BACK`, `HAND_A11Y_PROGRESS` | 40 each | Accessibility names |

### 24.12 Open items

| Item | Proposal |
|---|---|
| Where the hand feed happens when the jar isn't on the counter | The scale lives on the counter, so the jar is carried there for the feed and back after (a 300 ms crossfade each way). The sim's place doesn't change: it's view-only like the time-lapse, with no `SetEnvironmentAction`, so the info line keeps the real place and temperature. tech-architect agrees (architecture §16, 9630b11) and so does art-director: the jar never moves between places (art §19.1), so the one lid spot and the counter scale work for all of them. **Decided** (D-095, D-096) |
| "Do the rest" | Not specced. Today, finishing quickly means "Do it for me" once per step (up to 7 taps), or ✕ then Feed → Do it for me (3 taps, losing the hand-measured grams). Add it only if playtests ask |
| Hold rates | The §24.2 rates are starting values. T2 tunes them on the iPhone 13 Pro (device) |

## 25. Phase 6D: "Free feeding" (D-115)

Added 2026-12-18. The user played 6C on the iPhone and sent the guided flow back. They said the motion wasn't smooth, the spoon looked squarish, the interactions weren't intuitive, and the amount tiles and target lines were the wrong UX. They asked for "a place for experimentation". The user's four decisions (D-115) are the frame: straight to the counter, any order, only physical limits, and mixed flours.

**Who owns what:**
- game-designer (mechanics §16): "Do it for me", the usual range, the adjust commit and the journal lines.
- sourdough-scientist (spec §22): the bands, the 200 g capacity, the 5 g scrape, the stir at the close and the dry crumb.
- tech-architect (architecture §17): the free draft, the controls signals (`feed_manual`, `feed_tapped`, `feed_bag_picked`, `feed_close_held`) and ADR-018.
- art-director: the bags, the spoon and the prop placement.
- This section: the entry, the counter, the gestures, the controls rule, the button path, the live plate, the limits' feel, the endings, B7 and the motion.

**The times, rates and haptics here stand as built.** The user fed freely on the iPhone 13 Pro and closed 6D at 120 fps (D-125), and MAN-P6D.1 to .8 are recorded as accepted (D-126). One feel number is still a placeholder: the stir's `STIR_G_PER_CIRCLE` (40 g, D-116), which Phase 7's iPhone session checks. D-109 holds: layout checks on the SE 3 and the 17 Pro Max at 100% text, no new accessibility work, and hard rule 7 stays. **Wording quoted here was ux's placeholder.** Narrative's copy is in the catalog under the keys in §25.13 (game-copy §7.4), and the catalog wins where they differ.

### 25.1 What 6D replaces and what survives

| Part | In 6D |
|---|---|
| §24.1 The feed sheet's two finishes, the "Last time" row | **Replaced.** Feed opens the counter (§25.2). The feed sheet retires, and with it §22.2, the sheet parts of §8.1 and §8.2's Mix sequence. The feed result card stays |
| §24.2 Steps, step framings, Next, the target catch | **Replaced.** No steps and no targets. **Survive:** the jar 20 mm up on the scale; the hold ramp's first two rows (10 g/s, then 30 g/s after 1 s); the 250 ms dead zone before a hold acts; the stir view's 45° pitch (D-114); the band easing to the surface on release; the lid twist and carry (§23.6) |
| §24.3 Step panel | **Replaced** by the counter bar, the pill row (§25.6) and the live plate (§25.7). **Survives:** the scale's display may sit under the controls while stirring (D-114, approved by the user) |
| §24.4 Bounds and notes | **Replaced** by two physical limits (§25.8) and the usual-range word (§25.7) |
| §24.5 Going back and leaving | Back rules retire, because there are no steps. **Survive unchanged:** ✕, Android back as ✕, resume within 10 minutes, drop after, kill drops, `moldy` mid-feed, events wait for the lid |
| §24.6 Applying the feed | **Survives:** one commit when the lid goes on (ADR-018), the settle beat, the result card, no draft in the pill or info line. **New:** the adjust commit and the stir at the close (§25.9) |
| §24.7 Tour, §24.8 Motion, §24.9 Tap budgets | **Replaced** by §25.10, §25.11 and §25.12 |
| §24.11 Copy slots | The 6C keys are retired (D-123). The 6B keys stay, and so do `FEED_BTN_DO_IT`, `HAND_TOAST_STOPPED` and `HAND_A11Y_CLOSE` (§25.13) |
| §24.12 Open items | "Where the feed happens" (D-095, D-096) survives. "Do the rest" is answered: "Do it for me" mid-feed finishes the feed (§25.6) |

### 25.2 Entry and leaving

| Item | Spec |
|---|---|
| Feed (action bar) | Opens the counter at once. No sheet, nothing to pick |
| Jar away from the counter | It's carried to the counter first under a 200 ms crossfade (`OrbitCamera.CUT_S`, D-095), and back at the end under a 300 ms one (`World.ENDING_FADE_S`), applied or not, so a staged feed's settle has no camera move. The sim's place doesn't change. As built; T2 times the cut's screen readback in Phase 7 (QA-P6-57) |
| `moldy` | Feed stays locked (§4): the `MOLD_FEED_BLOCKED` toast, no counter. Mold blocks every feed (rule 5) |
| Empty jar | No Feed (§14.5), as today |
| Opening state | The jar on the scale with its lid on. The controls are shown. The live plate reads "Just starter", and the note slot shows last time's recipe (§25.7) |
| "Do it for me" during the entry | Tappable from 150 ms after the Feed tap. The run starts when the entry ends (about 700 ms) |
| Leaving without a feed | ✕ (always visible, top right of the live plate) or Android back. No confirm. The ending is canceled (§25.9) |
| Leaving with a feed | Only by the lid going on: the twist (§23.6), the carry then the self-screw, or the "Lid on" button. That's the one commit (ADR-018) |
| No one-tap feed from the main screen | game-designer: a feed discards starter, so a single tap on the main screen is too easy to hit by accident. Opening the counter is undone with ✕ |

### 25.3 The counter

One framing for the whole feed: the **counter view**. The camera only leaves it for the stir view (§25.4), and only the spoon's pick-up starts that move.

```
 375 × 667 (SE), 100% text, controls shown. Places from art's layout check (art §24.6.4), drawn roughly
 0 ┌─────────────────────────────────────┐
   │ 9:41                        ▮▮▮ ◔   │  safe top 20. HUD plate tucked
28 │ ╭─────────────────────────────────╮ │  live plate (§25.7): 72 to 120 tall
   │ │ 1 : 2 : 2 · 100% water      (✕) │ │  ratio · the jar's hydration, ✕ 48
   │ │ Bread flour 70% · Rye 30%       │ │  blend shares, only with 2+ flours
   │ │ stiff                           │ │  note slot: one note at a time
148│ ╰─────────────────────────────────╯ │
156│  [spelt]                  [rye]     │  free region 351 pt, fixed for the whole feed
   │                 ╭─╮                 │  the jar on its scale: 40%, at least 160 pt
   │  [ww]           │ │ ═ band  [jug]   │  spelt and rye against the wall
   │  ╭bowl╮       ╭─┴─┴─╮               │
   │  ╰────╯       │148 g│     [white]   │  the scale's display: the jar's total
   │ (lid)         ╰─────╯               │
507│             ⟋spoon═══               │  spoon in front, handle to the front right
519│ [  Do it for me  ] [    Lid on    ] │  pill row 56 (§25.6). The lid button is always primary (D-133)
587│ ╭─────────────────────────────────╮ │  counter bar 72, in the action bar's place
   │ │ Pour out  Flour   Water   Stir  │ │  4 hold buttons, about 84 pt each
659│ ╰─────────────────────────────────╯ │  bottom = safe bottom + 8
667└─────────────────────────────────────┘
```

**Fixed geometry** (100% text; the live plate's top is safe top + 8, the bar's bottom is safe bottom + 8, §2):

| Part | SE 375 × 667 | 17 Pro Max 440 × 956 |
|---|---|---|
| Live plate, 1 line / 3 lines | y 28 to 100 / 28 to 148 | y 70 to 142 / 70 to 190 |
| Free region (the composition) | y 156 to 507, 351 pt | y 198 to 762, 564 pt |
| Pill row | y 519 to 575 | y 774 to 830 |
| Counter bar | y 587 to 659 | y 842 to 914 |
| Handle, controls hidden (§25.5) | drawn y 623 to 659, hit 619 to 663 | drawn y 878 to 914 |

- Measured in T3's built scene (`CounterControls.free_region()` and `plate_height()`, QA-P6-46). The region starts 8 pt under a 3-line plate and ends 12 pt over the pill row.
- The plate is 72 pt with 1 line (12 + ✕ 48 + 12) and 24 pt more per line. ux's first estimate, 64 and 89 pt, made the region 31 pt too tall on both phones (382 and 595 pt). The bottom edge was right.
- **Floor:** the free region is at least 300 pt tall on both phones at 100% text. T3's layout test checks it.

**The free region never changes** from the end of the entry to the start of the exit: no `jar_region_changed` and no reframe when the controls hide or show, or when the live plate grows (arch-6d; T2 measured 12 reframes in one 6C feed, each a 0.3 s camera move). The controls and the plate lie over space the composition leaves free.

**Composition rules** (art-director places the props, T2 sets the framing, both measure on the SE and the Pro Max):

| # | Rule |
|---|---|
| 1 | Counter view: yaw −12° (the wall's yaw), pitch about 30°. The jar on its scale takes **40% of the free region's height, but at least 160 pt**, centered in it (T2: `counter_pose`). On the built regions that's 160 pt (45.6%) on the SE and 226 pt (40%) on the Pro Max. art's measured pass ranges for rules 2 to 8 (art §24.6.4 at 74c493b, T2's fit, QA-P6-46):<br>- **SE 43 to 52%.** Below 43%, the jug's own area and spelt's width fail rule 2.<br>- **Pro Max 28 to 43%.** From 44%, the jug enters the top third (rule 7). The side bags leave the region from 46%.<br>- They meet only at 43%, with 1 pt to spare, so the floor is in pt: rule 2 is an absolute size. The SE's window is 151 pt (rule 2) to about 176 pt (the highest prop reaches the 5-line plate's bottom at y 196, §25.7). 160 pt sits inside it.<br>- On the first, estimated regions (382 and 595 pt), 40% passed every rule (00f9896, 8f8f0e6) |
| 2 | Every touchable prop (each bag, the jug, the spoon, the resting lid, plus the jar and the band) has a projected rect, padded 8 pt, of at least 60 × 60 pt. It's fully inside the free region on both phones, with at least 60 × 60 pt of it not covered by another prop |
| 3 | Nothing touchable sits behind the jar's silhouette, because the glass wins a press (QA-P6-23). At least 12 pt clear on each side of the jar's outline |
| 4 | The scale's display stays fully visible |
| 5 | The bowl only catches. It may crop at the frame's edge, but the tipped jar's pour lands visibly in it |
| 6 | The region's top 24 pt stays free of the jar's top and every prop, for the live plate's rare 4-line case (§25.7) |
| 7 | Reach: on the Pro Max, the region's top third (y 198 to 386) is a stretch for one thumb. `white_bread` (the first feed's flour and the nearest bag) and the jug go in the lower two thirds where the layout allows. Every action also has a button in the thumb zone |
| 8 | All four bags stand on the counter from the first feed (D-116): `white_bread`, `whole_wheat`, `rye`, `spelt`, in art's places. art's check measured all four on both phones, so the layout holds with every bag always present |

**The props** (art-6d, 2026-12-18):
- The four bags replace `Prop_Flour_Canister`.
- The bags differ by height, silhouette, print and color, so a bag is never told by color alone. No words are printed on them. The name shows on touch (§25.4, §25.7).
- The scoop retires: a bag pours straight from the bag (§25.4). Each bag has one pour lip, the middle of its front edge. During the arc the bag turns so the lip faces the mouth's center, then tips about the lip, and the stream lands inside the mouth, never on the rim (art-6d's props contract).
- The spoon is round (the user's "squarish" note) and rests where a thumb can reach it, not under the discard.
- The jug, the bowl and the scale stay. During a feed the lid rests front left (`Spot_Lid_Feed`).
- The band is about 6 mm tall, too thin for its own 60 pt target, so a vertical drag anywhere on the jar moves it (§25.4).

**Measured** (art-director, art §24.6.4 at 74c493b; the real GLBs in Godot through the counter view with T2's fit, `HandFeedView.counter_pose` at 0d2fdd6, `art/godot/layout_check.gd --fit=t2`; on T3's built regions; a Mac estimate). The framing is rule 1's. Each cell: padded rect (visible + 8 pt a side, rule 2 needs 60 × 60), then its own area in pt² (the part not on the jar and not in another prop's rect, rule 2 needs 3,600):

| Prop, place | SE, 160 pt (45.6%) | 17 Pro Max, 40% |
|---|---|---|
| `white_bread`, front right | 78 × 118, 5,039 | 104 × 159, 9,918 |
| `whole_wheat`, left behind the bowl | 74 × 87, 5,671 | 99 × 116, 10,640 |
| `rye`, back right | 72 × 73, 4,658 | 94 × 97, 8,592 |
| `spelt`, back left | 63 × 86, 4,650 | 83 × 115, 8,601 |
| Jug, right of the jar | 80 × 100, 4,084 | 107 × 135, 8,192 |
| Spoon, front | 152 × 69, 9,825 | 209 × 90, 18,018 |
| Lid, front left | 82 × 66, 5,412 | 108 × 86, 9,483 |

- Every rect sits inside its region.
- Rule 3: the closest prop to the jar's outline is `rye`, 21.3 pt (SE) and 30.2 pt (Pro Max).
- The scale's display is fully visible (98% or more; the rest is its bezel edge). The jar's pour lands on the bowl on both phones.
- Rule 6: the highest prop pixel is `spelt` at SE y 206 and Pro Max y 302.5, under rule 6's lines (y 180 and 222) and the 5-line plate's bottom (y 196 and 238, §25.7).
- Rule 7: on the Pro Max the jug's top is at y 393.5 and `white_bread`'s at y 458 or lower, both under the top third's end at y 386.
- At 40% the SE fails rule 2: spelt 58 pt wide, the lid 59 pt tall, the jug's own area 3,243 pt². art §24.6.4 also has 42 and 43%.

### 25.4 Gestures: touch the thing you'd pick up

6C's gesture for every step was a hold on the jar, whatever the step. That's why it wasn't intuitive. In 6D each prop has one verb, and the touch starts on that prop (§6 rule 1: a touch belongs to what it started on). The order is free.

**A tap** is a release within 250 ms that moved 10 pt or less. **Manual** is a press that acts:
- On a bag, the jug or the spoon (hold verbs): it stays down 250 ms, or moves more than 10 pt. A bag's hold sends `feed_bag_picked(id)` as it starts.
- On the jar, the band or the lid (drag verbs): it moves more than 10 pt. A still hold there isn't manual. After 500 ms it counts as a tap (`feed_tapped(target, at)` once, architecture §17.7): the controls show if they were hidden, and that thing's tooltip appears (§25.5).
- The scale, the bowl, the counter and the wall are never manual.

Only manual gestures act on the jar.

| Prop | Gesture | What happens | How it stops | Haptic | With the lid on |
|---|---|---|---|---|---|
| Lid on the jar | Twist (§23.6) | Unscrews at one turn, arcs to its rest spot | | as §23.6 | |
| Resting lid | Drag it onto the mouth (within 30 pt), then twist, or wait 1.0 s for the self-screw | Seats and screws on. **This is the commit** (§25.9) | | as §23.6 | |
| Jar | Drag toward the bowl. The first 10 pt of movement picks the verb: mostly sideways tips the jar, mostly up or down moves the band | Tips about the tip pivot by 0.3° per pt of drag along the jar-to-bowl direction on screen, 0 to 35°. Past 12° it flows: any hooch first, then starter. The rate rises with the tip, from 5 g/s at 12° to 40 g/s at 35° | Release: rights in 300 ms and the flow stops. Or the scrape (§25.8) | `feed_hold` at the first flow, `feed_tick` every 5 g | Tips, nothing comes out |
| Band | Drag up or down, on the band or anywhere on the jar | Follows the finger 1:1 on screen, relative from the press | Release: eases to the current surface, 300 ms | none | Works |
| A flour bag | Press and hold | The bag lifts and arcs over the mouth (350 ms, longer for the back bags, §25.11), tips (180 ms) and pours its flour while held: 10 g/s for the first second, then 30 g/s | Release: the grams stop at once, and the bag tips back and returns. Or capacity (§25.8) | `feed_hold`, `feed_tick` every 5 g | Hovers over the lid, `lid_bump`, nothing pours |
| Jug | Press and hold | The same, with water | The same | The same | The same |
| Spoon | Press and hold, or drag | It goes into the jar (350 ms) and the camera eases to the stir view (45°, 450 ms). Then circle anywhere on screen. Every 360° the finger's path turns is one circle. Each circle mixes up to 40 g of what's loose (`JarDraft.STIR_G_PER_CIRCLE`, a placeholder for the iPhone session, D-116), so 50 g flour and 50 g water mix in 2.5 circles and the most the jar can hold loose (195 g) in about 5. Anything added afterward is loose again | Release: it scrapes down the glass and returns (600 ms). The camera starts back 300 ms after the release, so a quick re-press catches the spoon | `stir_circle` per circle, `stir_done` when all is mixed | Bumps the lid: `lid_bump` |
| Scale, bowl, counter, wall | none | A tap there shows the controls (§25.5) | | | |

**Hooch** (game-designer): a tip while hooch is on top pours it off, and the whole layer runs off with that first pour. If the finger lifts mid-layer, the jar keeps its tip until the layer is gone (at most 0.6 s), then rights. A stir while hooch is on top stirs it in. Whichever comes first decides.

**Pour tag.** While anything pours, a small tag above the moving prop names it and counts this pour: "Rye +23 g", "Water +40 g", "Hooch", "−40 g" for starter out (§25.7).

**Off during the feed:** orbit, pinch, the double tap (lift and reset), the lid's one-tap assist and the "Put lid on" pill (§23.6). The lid button lives in the pill row. One gesture at a time: a second finger is ignored until the first lifts.

**Why stirring needs the spoon:** a circle that starts on the jar would tip it, so the stir starts on the spoon. Counting the path's turning angle, not its position, means the stir view's camera move can't break the gesture.

**From T2's 6C findings:** a prop never moves faster than its own timing, whatever the gram rate. A bag or the jug arcs over once per hold and pours continuously. 6C's spoon made one trip per 15 g, which jumped up to 127 mm in one frame.

### 25.5 The controls rule: manual or buttons, never both

The user's proposal (D-115): starting something by hand hides the buttons, and a tap brings them back.

| Item | Spec |
|---|---|
| The controls | The pill row, the counter bar, and the flour tray when it's open |
| Always visible | The live plate with ✕, the scale's display (in 3D), the pour tag and toasts |
| Shown | At the entry, and after any tap |
| Hide trigger | A press turns manual (§25.4): `feed_manual(true)` (architecture §17) |
| Hide motion | 180 ms: slide down 24 pt and fade, `CUBIC` `EASE_IN`. Their `mouse_filter` goes to `IGNORE` at once, so every later touch reaches 3D |
| A running "Do it for me" | Stops where it is. Manual wins |
| While hidden | **The handle** sits where the bar was: a pill with a chevron-up icon. It says `COUNTER_HANDLE` ("Tap for buttons") for the first 3 counter visits, then shows the chevron only. The first time ever, it pulses once (1.0 → 1.06 → 1.0, 400 ms) |
| Show trigger | **A tap anywhere in 3D** (on any prop, the jar, the lid or the counter: `feed_tapped(target, at)`), or on the handle. 220 ms slide up and fade in, `CUBIC` `EASE_OUT` |
| No timer | The controls never come back by themselves. A player pouring flour, then water, is never interrupted |
| A tap in 3D while shown | Never hides them. On a prop or the lid, it shows that prop's tooltip for 1.5 s: its name and verb ("Rye: hold to pour", "Drag toward the bowl to pour some out"). Elsewhere it does nothing. A tap on the glass or the starter still tinks or pokes, as feedback |
| A tap never acts | During a feed, no tap pours, tips, picks a bag, stirs, or opens or closes the lid. So a tap to bring the buttons back can never discard or commit by accident |
| The view | Showing or hiding never moves the camera or changes the free region (§25.3) |

**How a new player finds it:**
- The handle's words and pulse.
- B7 (§25.10).
- "Any tap works" is forgiving. The first thing most people do after a gesture is tap, and any tap does it.

### 25.6 The button path

A player who never touches the jar can feed fully with buttons. Each button runs the same draft op as the gesture, so the same prop moves the same way (arch-6d).

**The counter bar** (the action bar's plate and place, 4 slots, about 84 pt on the SE):

| Slot | Hold | Tap | Icon |
|---|---|---|---|
| Pour out | Tips the jar over the bowl at the hold ramp (10 g/s, then 30 g/s), hooch first | 1 g out | The jar tipping |
| Flour | Pours the current bag | Opens the flour tray (§25.6) | The current bag's own icon |
| Water | Pours from the jug | 1 g | The jug |
| Stir | The spoon goes in and stirs at one circle per 0.75 s while held. The camera moves to the stir view and back as for the gesture | One circle | The spoon |

- **The lid on:** pressing any of the four runs the lid-off assist first (0.8 s, §23.6). If the finger is still down, the hold carries on.
- **The current bag** is the last bag poured this feed, by hand or by button. Before any pour, it's last time's main flour.
- **The flour tray** (always 4 bags, D-116): a card that opens over the pill row, its bottom on the pill row's bottom, with one hold chip per bag in 2 columns, about 159 × 56 pt each on the SE (bag icon 24 + the flour's name).
  - Hold a chip: pours that flour and makes it current.
  - Tap a chip: makes it current and closes the tray. The current chip shows a ✓ and the accent fill, so it's never color alone.
  - The tray closes on any touch outside it, or when a pour from it ends.
  - 136 pt tall, 2 rows of 2: SE y 439 to 575, Pro Max y 694 to 830. It covers only the region's bottom 68 pt while open. Framed as rule 1 says (§25.3), the jar and its scale (160 pt on the SE, 226 on the Pro Max) end about 28 pt (SE) and 101 pt (Pro Max) above the tray, so the jar, the scale's display and the pour stay in view. The front props (the spoon, the lid, part of `white_bread`) are covered while it's open, and any touch outside closes it.

**The pill row** (2 buttons, half width each, 56 tall):

| State | Left | Right |
|---|---|---|
| Lid on (the opening state) | "Do it for me", secondary | "Lid off", primary |
| Lid off | "Do it for me", secondary | "Lid on", primary |
| "Do it for me" running | "Skip", secondary, from the second feed ever (hidden on the first) | "Lid on", secondary and disabled |

**Phase 8 (D-133, as built in `counter_controls.gd`): no emphasis swap.** The lid button is always the PrimaryButton (butter, ink edge) and "Do it for me" always the SecondaryButton (white, ink edge). The lid is the step the player takes with their own hands, and D-115 made hands-on the main path, so it carries the emphasis. "Do it for me" is the assist, one tap away but never the loudest thing. This replaces 6D's swap, where "Do it for me" was primary until something changed. While a lid move runs, the lid button is disabled; "Do it for me" is disabled until the counter can take it (150 ms after the Feed tap). Primary against Secondary is a fill, a label and a position, never color alone. "Lid on" is the 0.8 s assist. When anything is loose, it stirs first (1.0 s, 2 circles; sourdough-scientist), then commits (§25.9).

**"Do it for me"** (game-designer, mechanics §16):
- The targets are last time's feed (keep, each flour's grams, water, hooch choice), fixed when the counter opens. The first feed ever is 50 g kept, 50 g `white_bread` and 50 g water.
- From a fresh counter it repeats last time exactly.
- Mid-feed it finishes toward the same targets only the ways physics allows. Starter only goes down to the keep; each flour and the water only go up. It never takes back what the player added. Then it stirs, slides the band and closes the lid.

It plays the same ops the buttons run, in the usual order. The camera stays in the counter view except for the stir.

| Op | Motion | About |
|---|---|---|
| Lid off | The §23.6 assist | 0.8 s |
| Pour out to the keep | The jar tips, hooch first, at 120 g/s | 0.7 s + grams ÷ 120 |
| Each flour | Its bag arcs, tips and pours at 80 g/s. The next prop starts its arc as the last one returns | 0.9 s (1.1 s for `rye` and `spelt`) + grams ÷ 80 |
| Water | The jug, the same | 0.9 s + grams ÷ 80 |
| Stir | Spoon in, stir view, 4 circles of 0.3 s, scrape, out | 1.8 s |
| Band | To the surface, overlapping the camera's return | 0.4 s |
| Lid on | The §23.6 assist, then the commit | 0.8 s |

- A typical repeat (148 g down to 50, then 50 and 50) adds up to about 8 s, or about 7 s with the arcs overlapping. T2 tightens the overlaps toward 6 s on the iPhone.
- Skip (from the second feed ever) jumps to the end state, snugs the lid and commits.
- While it runs, the bar and the lid button show the disabled style, and a tap on one does nothing. ✕ cancels.
- A manual press stops it (§25.5). The button then reads "Do it for me" again and resumes toward the same targets.

### 25.7 The live plate: numbers as an indication

The HUD plate stays tucked for the whole feed, so the pill and the info line never show a draft (§24.6). In its place, a **live plate**:
- HUD plate style, safe top + 8, full width − 32.
- Padding 16 at the sides, 12 at the top and bottom (the HUD plate's own).
- ✕ is a 48 pt IconButton at the top right.

| Line | Content (game-designer's formats, mechanics §16) | Style | When |
|---|---|---|---|
| 1 | The ratio kept : flour : water, relative to the starter ("1 : 2 : 2"; one decimal under 10, whole from 10 up), then " · {pct}% water": the jar's hydration, all water ÷ all flour with the kept starter counted (sourdough-scientist) | Ratio: button role, 17 SemiBold, tabular figures (`tnum`, as §24.3). The rest: body 16 Regular, ink | Always. "Just starter" (`COUNTER_LINE_START`) before anything is added. No hydration while there's no flour |
| 2 | The blend's shares, largest first: "Bread flour 70% · Rye 30%" | Body 16, ink_muted, up to 2 lines | Only with 2 or more flours added |
| Note slot | One note at a time, in the order below | Body 16, ink_muted, 1 line, full width | When a note applies |

**The note slot, in priority order** (agreed with game-designer):

| # | Note | Shows | Goes |
|---|---|---|---|
| 1 | A limit: `COUNTER_NOTE_FULL` or `COUNTER_NOTE_SCRAPE` (§25.8) | When the limit is reached | After 3 s |
| 2 | The usual-range word: the ratio's (`COUNTER_NOTE_SMALL_FEED`, `_BIG_FEED`) and the hydration's (`COUNTER_NOTE_DRY` when the dry test below holds, else `_STIFF` under 60% or `_RUNNY` over 125%), joined by " · " when both apply. Bands from the scientist (spec §22.7, v1.3): 1:1 to 1:10 and 60 to 125% of the jar's hydration (`jar_hydration()`), both inclusive, the same for every flour. Inside the range, nothing. `_DRY` uses the sim's own test, so the word and the jar never disagree: effective hydration under 30%, where effective is the jar's hydration ÷ the blend's absorb (pure rye goes dry under 37.5% measured, spelt under 28.5%). The UI and the sim share one pure helper, read through `FeedLimits.notes()` (tech-architect) | With flour and water both above 0, no pour in progress, after a 1 s settle. Also when the lid twist starts, for whatever is in the jar, flour only and water only included. It never delays the twist | When a pour starts |
| 3 | The routine note (game-designer's rule) | When the counter opens, at most once per 7 days | At the first change |
| 4 | `COUNTER_NOTE_LAST_TIME` ("Last time: 1 : 2 : 2, 100% water"), so "Do it for me" isn't a mystery | When the counter opens | At the first change |
| 5 | The usual next move (`COUNTER_HINT_*`, from the draft's `next_hint()`) | After 3 s with no touch. Always shown in B7 | At the next touch |

**A tap on a word explains it** (narrative, game-copy §7.4). While a usual-range word shows, the note slot is a button: its hit area is the plate's full width and at least 44 pt tall, reaching into the plate's bottom padding.
- A tap swaps the word for its `_TAP` line (at most 2 lines at 311 pt, §25.13) in the same slot.
- With two words, the first tap shows the ratio's line, a second tap the hydration's, and a third brings the words back. One line at a time keeps the plate short.
- The words come back at the next pour, or after 8 s with no touch.
- The tap is UI, not 3D: it never shows or hides the controls.
- Measured: the longest `_TAP` lines ("Stiff, like a soft dough..." 564 pt, "Too dry to reach its food..." 576 pt) take 2 lines at 311 pt.

**Quiet means:**
- No sound, no haptic, no color, no icon. It never blocks and never waits.
- Copy never calls stiff, runny, small or big wrong (sourdough-scientist: 50% and liquid starters are real traditions).

**Live updates.** The ratio and the percentage change every frame while pouring, in whole steps with tabular figures, so nothing jitters. The words wait for the settle.

**Measured** (Figtree in Godot 4.7.2's TextServer, Mac, the scratchpad method of §22; T3 measures the real scene):

| String | Width |
|---|---|
| "1 : 2.4 : 2.4" at 17 SemiBold `tnum` | 85 pt |
| " · 100% water" at 16 | 95 pt |
| Line 1, worst | 180 pt. Room beside ✕ on the SE: 311 − 48 − 8 = 255 pt |
| "Bread flour 50% · Whole wheat 50%" | 254 pt: 2 flours fit on one line |
| "Whole wheat 40% · Bread flour 30% · Rye 20% · Spelt 10%" | 409 pt: wraps to 2 lines |

A word added after line 1 (about 85 pt for "small feed") would pass 255, which is why the note has its own line.

**Plate heights at 100%** (T3's built plate, QA-P6-46): 72 pt (1 line; ✕ sets it), 96 (2 lines), 120 (3; the free region leaves room for this), 144 (4: a 4-flour blend with a note), and 168 at most (5: a 2-line blend with a 2-line `_TAP` line). At 144 the plate reaches 16 pt into the region, inside the top 24 pt that rule 6 keeps free. At 168 it ends at SE y 196 and Pro Max y 238.
- art measured the highest prop pixel at SE y 206 and Pro Max y 302.5 (`spelt`, rule 1's framing, art §24.6.4). The tallest plate clears every prop by 10 pt (SE) and 64 pt (Pro Max), stays well above the jar, and nothing reframes (§25.3).
- **That's why `_TAP` lines stop at 2 lines.** A third line would make a 192 pt plate ending at SE y 220, over the top 14 pt of spelt. Every SE framing that passes rule 2 has the same overlap (8 pt at 43%), so the cap is the fix, not the props.

**The scale's display** shows the jar's total in whole grams: the 6C `Label3D` with `tnum`, the jar tared. Grams live there and in the pour tag, never on the live plate (game-designer).

**The pour tag:**
- A PropTag above the moving prop, 8 pt above its screen rect and clamped inside the free region.
- It counts the grams of this pour, from the press: "Rye +23 g", "Water +40 g", "−40 g", "Hooch".
- In 120 ms from the first gram. It stays 800 ms after the release, then goes out over 200 ms.
- Widest measured: "Whole wheat +123 g" at 16 SemiBold `tnum`, 150 pt.

### 25.8 Physical limits: a gentle stop, never an error

| Limit | Value (sourdough-scientist) | The feel | Note |
|---|---|---|---|
| Full | 200 g in the jar: as much as fits with room to rise. No overflow | Over the last 10 g, the pour eases down to 3 g/s, then the stream stops at 200 g. The bag or jug tips back 10° and hovers while held, then returns on release. One light pulse (`feed_bound`, sent once) | `COUNTER_NOTE_FULL`, 3 s |
| The scrape | 5 g of the jar's total always stays | Over the last 5 g above it, the flow thins to a slow glop, then stops. A thin coat stays on the glass. The jar keeps its tip while held. One light pulse | `COUNTER_NOTE_SCRAPE`, 3 s |
| Mold | Blocks every feed (rule 5) | `moldy` beginning mid-feed ends it at once, as §24.5 | none, then `mold_found` |

- No red, no toast, no shake and no extra sound: the stream stopping is the message.
- The hold buttons stop the same way. Their fill stops, and they stay enabled, because the other parts may still go in.
- Any ratio inside these two limits is allowed, and the starter behaves as that ratio would (D-115).

### 25.9 Finishing and canceling

| Case | What happens |
|---|---|
| Lid on, flour added | **A feed.** The usual-range word shows as the twist starts (§25.7). If anything is loose, a 1.0 s stir plays first (sourdough-scientist, architecture §17): with the button it runs before the lid lifts; with the carry, the lid waits 20 mm above the mouth (`feed_close_held()`), the spoon stirs, then the lid seats (at most 2.0 s after the drop). A touch on the hovering lid is ignored until it seats, so the commit stays one action and nothing pulls the lid back with flour loose (OD-64, D-120). Then one `FeedAction` with the jar's grams (ADR-018) and the settle beat (§24.6): the camera home in 600 ms, the props out, the pill and the info line changing at `feed_moment(&"settle")`, and the result card with the forecast for those grams. The result card compares the timing with last time (D-116, OD-19): under the forecast come `FEED_COMPARE_*`, then one `FEED_EXPECT_*` (narrative, 60 each). At most 3 copy lines show (each may wrap to 2), so the starter's reaction line shows only when one of those two is missing (§15). A flour-only dry crumb is a feed too. It reads `dormant` (cause `dry`), the jar shows the dry crumb's own matte, lumpy look (D-116, art §8, built in 6D), and the result card says what to expect (game-designer) |
| Lid on, no flour, but grams moved or a stir | **An adjust** (game-designer, mechanics §16). It applies with its own journal line. The settle beat runs, with no result card. A toast shows the adjust's line. The info line's weight changes at the settle. A water or stir adjust can restart the rise, and a tap on the status gives the new forecast as always |
| Lid on, nothing done, no stir | The canceled ending, quietly: the props go out and no toast shows. The jar never changed |
| ✕ or Android back, any time | Canceled. The jar's draft look crossfades back to the sim's (300 ms, D-114) and the props go out. `HAND_TOAST_STOPPED` shows only if the jar visibly reverts (grams moved, or a stir) |
| Background under 10 minutes | Resumes as it was: the lid as left, the controls shown or hidden as they were (§24.5) |
| Background 10 minutes or more | Dropped. The toast shows after the return flow |
| The app is killed | Dropped, with no toast |
| `moldy` mid-feed | §24.5's ending: the props out, the lid on, `mold_found` |
| Events | Wait until the lid is on (§24.5) |
| A refused commit | Only mold refuses now, so it shouldn't happen. If it does: its reason as a toast (D-114) |

### 25.10 Onboarding B7

game-designer (mechanics §16) and narrative-designer (game-copy §7, narrative §8; agreed 2026-12-18): B7 is the free counter, with the next-move hint always on, narrated one move at a time: lid off, pour out to the keep, flour, water, stir, lid on. "Do it for me" is always visible, and no order is enforced.

| Item | Spec |
|---|---|
| Start | Feed, from the do-coach `ONBOARD_FEED_COACH` on the bar (only while `at_peak`, as §14.4). The counter opens as §25.2, with all four bags (D-116). The read coach `ONBOARD_COUNTER_INTRO` shows first, once |
| Coach | One do-coach at a time (`ONBOARD_COUNTER_*`), a CoachMark in the region's upper part. Its pointer aims at the prop for `next_hint()`: the lid, the jar, `white_bread`, the jug, the spoon, then the lid. Each names the gesture first, then the button: "Twist the lid off, or tap Lid off." It never covers that prop or the jar, and never blocks a touch |
| The flour coach | Invites any bag. The pointer aims at `white_bread`, the nearest bag, front right. Narrative's text (`ONBOARD_COUNTER_FLOUR`, 92ce600): "Hold any flour bag to pour in about {flour_g} g, or hold Flour." It names no flour, and follows the gesture-then-button rule |
| Following | After any move, the coach re-aims at the next usual move from the jar as it is. An out-of-order move just re-aims it. Nothing waits |
| Numbers | The coaches say "about {keep_g} g", "about {flour_g} g" and "about {water_g} g", filled from the "Do it for me" targets (50, 50 and 50 on a first feed). Placeholders, not fixed 50s, so a tour starter that holds less than the keep (mechanics §16.3's scaling) never shows a wrong number. That's guidance in the tour only. The scale and the pour tag show the grams |
| Not coached | Hooch: the tour starter is at peak, so there's no hooch coach. If hooch ever shows, the slot falls back to `COUNTER_HINT_HOOCH`. The band: it moves itself when the lid goes on (mechanics §16.2). Hiding the buttons: the handle's words and its one pulse (§25.5) cover it, to keep one thing at a time |
| "Do it for me" | Always visible. It plays in full in B7 (no Skip) |
| End | The lid goes on, the settle beat runs (§25.9), then the read coach `ONBOARD_FEED_DONE` points at the band, then B8 |
| Length | The tour target stays at 8 minutes (D-093). "Skip tour" stays on every coach |
| Taps | 2 (Feed, Do it for me), or by hand |
| Skip path | The first counter visit outside the tour shows one read coach, `COUNTER_COACH_FIRST`, dismissed by any touch |
| Bags | All four from the first feed (D-116), so there's no "new bag" tag. The flour unlock moments become journal lessons (game-designer) |

### 25.11 Motion

The rules, from T2's 6C findings (2026-12-18, d454142, Mac estimates; the device numbers come from T2's new probe). Both causes of the user's "not smooth" were real: the 30 fps cap between touches, and props slaved to the grams. The props were the bigger one. Per-frame cost on the Mac is small (0.27 ms of render CPU; Godot gives no GPU time on Metal).

| # | Rule | Why |
|---|---|---|
| 1 | From the Feed tap until the props have left, the frame cap is the screen's refresh rate when the screen reports at least 120 Hz (120 on the 13 Pro), else 60, with no cap change in between (D-124, arch-6d, T2). Everything else is unchanged: 60 while interacting, so lifting, turning and zooming the jar too until a device run says otherwise, and 30 when idle | In 6C the cap dropped to 30 fps 3 s after a touch. On iOS that lags the screen by up to 100 ms, and each switch back to 60 drains slow frames first. At 120 on the iPhone 13 Pro (device), 99.45% of an applied feed's frames held one refresh, and the user found it "Smoother, phone cool" (D-124). On D-124's own build with no flags, a dry crumb's feed held one refresh for 99.9% of its frames at cap 120, with 0 cap changes (87963b3, D-125) |
| 2 | Every motion is time-based and starts from the current pose, rotation as well as position. A new input mid-motion turns it around and never snaps | 6C's spoon jumped from the stir straight to the rim to start the scrape (122 mm in one frame, 146 mm in a low jar), and snapped 60° upright at each landing (T2, fixed in 6C) |
| 3 | A prop never moves faster than its own timing, whatever the gram rate, and its sound follows the motion shown, not the grams (§25.4). No prop moves faster than 1.5 m/s: 12.5 mm a frame at 120 fps, 25 mm at 60 (PERF-6D, `HandFeedView.PROP_STEP_MAX_MM`, architecture). The timings in this section are durations and speeds, so they hold at either cap. A cubic in-out move peaks at 3 × distance ÷ time, so 15 cm needs at least 300 ms. The bag and jug arcs use a trapezoid instead, which peaks at 1.5 × path ÷ time, so the back bags arc in about 0.55 s rather than art's measured 0.85 to 0.9 s for a cubic | 6C's spoon jumped 127 mm and the scoop 74 mm in one frame, because they made one trip per 15 g |
| 4 | The free region never changes during the feed (§25.3) | 6C stacked 12 reframes on its step moves |
| 5 | The camera never moves while a finger owns a gesture, except the stir view at the spoon's pick-up | Things stay under the finger |
| 6 | Finger-following (the jar's tip, the band, the spoon's phase) goes through a critically damped smoother, about 50 ms | 120 Hz touch samples never jitter |
| 7 | The jar's level and the stream follow a smoothed rate, about 80 ms, not the whole-gram reading | A 1 g tap or an assist starting no longer jumps the level, and the stream no longer flickers at 6C's 0.1 s quiet check (T2). The user liked the level easing behind the scale |
| 8 | The props, the scale's label and the pour stream are built once at launch, under the launch cover | The first feed never compiles a material mid-motion. The Mac shows no first-use hitch (entry max 17 to 20 ms on a fresh launch), but the label's and the stream's materials are built in code. On the iPhone 13 Pro (device), the first feed after a launch read an entry max of 12.0 ms at 120 (87963b3, PERF-6D), so no first-use hitch showed. The Feed tap's own frame isn't in that line yet (QA-P6-58, T2 in Phase 7) |

| Moment | Time | Easing |
|---|---|---|
| Entry: the action bar out | 200 ms | `CUBIC` `EASE_IN` |
| Entry: the HUD plate tucks | 280 ms (§3) | as built |
| Entry: the camera, home to the counter view | 700 ms | `CUBIC` `EASE_IN_OUT` |
| Entry: the jar lifts 30 mm | 250 ms | `SINE` `EASE_OUT` |
| Entry: the scale slides in under it | 350 ms, from 50 ms | `CUBIC` `EASE_OUT` |
| Entry: the jar sets down on the scale | 250 ms, from 300 ms | `CUBIC` `EASE_OUT` |
| Entry: the props slide in from out of frame, about 120 mm | 450 ms each, from 100 ms, 40 ms apart | `CUBIC` `EASE_OUT` |
| Entry: the scale's display comes on, with its soft beep | 150 ms fade, from 550 ms | linear |
| Entry: the live plate | 200 ms from 400 ms, fade and 8 pt down | `CUBIC` `EASE_OUT` |
| Entry: the controls | 250 ms from 150 ms, slide up 24 pt and fade | `CUBIC` `EASE_OUT` |
| Controls hide / show | 180 / 220 ms | `CUBIC` `EASE_IN` / `EASE_OUT` |
| The handle | 150 ms crossfade | linear |
| A bag or the jug to the mouth | max(350 ms, 1.2 ms per mm of path, measured along the arc, not straight), arcing through 60 mm above. About 350 ms for the jug, `white_bread` and `whole_wheat`; about 0.55 s for `rye` and `spelt` (0.42 to 0.45 m away, art-director) | Trapezoid: ease in over the first third, steady, ease out over the last third. It peaks at 1.5 × path ÷ time, half a cubic's peak, so every arc peaks at 1.25 m/s or less (about 21 mm a frame at 60, 10.4 at 120) without a 0.9 s wait |
| Tip to pour | 180 ms, overlapping the arc's last 100 ms | `SINE` `EASE_OUT` |
| The stream | Starts as the tip ends. The grams stop at the release, and the stream's tail falls for 120 ms | |
| Tip back, then return | 150 ms, then the arc's own time in reverse | `SINE` `EASE_IN_OUT`, then the same trapezoid |
| The trapezoid, as a function of t from 0 to 1 (T2, checked in Godot) | t < 1/3: 2.25 t². Middle third: 0.25 + 1.5 (t − 1/3). t > 2/3: 1 − 2.25 (1 − t)². Continuous in position and speed at 1/3 and 2/3. It runs per frame from the frame time, with no Tween | |
| The jar's tip | Follows the finger (rule 6) | |
| The jar rights itself | 300 ms | `CUBIC` `EASE_OUT` |
| Spoon in / out with the scrape | 350 / 600 ms (300 would sit at the 1.5 m/s limit over 15 cm) | `CUBIC` `EASE_IN_OUT` |
| Camera to and from the stir view | 450 ms. The return starts 300 ms after the spoon's release | `CUBIC` `EASE_IN_OUT` |
| The band, released | 300 ms to the surface | `CUBIC` `EASE_OUT` |
| The level in the jar | Follows the grams (rule 7) | |
| A limit | The rate eases to 3 g/s over the last 10 g (5 g for the scrape) | linear in grams |
| Exit, canceled | The props out in 400 ms, reverse order (`CUBIC` `EASE_IN`). The jar off the scale in 450 ms. The camera home in 600 ms (`CUBIC` `EASE_IN_OUT`). The draft look crossfades back in 300 ms. The plate untucks and the bar comes back | |
| Exit, applied | The settle beat (§24.6) | |

| Moment | Haptic |
|---|---|
| A pour or a tip starts flowing | `feed_hold` (light) |
| Every 5 g | `feed_tick` (selection) |
| A limit (§25.8) | `feed_bound`, sent once (one light pulse, not 6C's two: it isn't a refusal) |
| A prop bumps the lid | `lid_bump`: one light pulse, with a soft oak knock. One id covers the haptic and the sound, like 6B's `lid_free` and `lid_snug` (sound-designer, 968f256) |
| Each stir circle / all mixed | `stir_circle` (light) / `stir_done` (medium, silent in 6D: the scrape plays when the spoon meets the glass on release) |
| Lid off and on | As §23.6 |
| The feed or adjust applied | No pulse of its own. As the lid snugs, `lid_snug`'s one pulse (and its sound) is the only one, and the feed moment is `settle` only (QA-P6-37, D-120, D-116). This replaces §24.6's `success` at the snug |
| `feed_target` | Deleted with the 6C code: no targets (D-123) |

- Every haptic follows the Haptics setting.
- No reduce-motion variants (D-109).
- Sounds are sound-designer's, done in 6D (audio-direction §11, 968f256; §25.16). A bag's pour is the `flour_pour` loop, and starter poured into the bowl is the `starter_pour` loop.

### 25.12 Tap budgets and QA

| Path | Taps |
|---|---|
| Feed like last time | 2: Feed, Do it for me |
| Check on the starter, then feed like last time | 3: Smell, Feed, Do it for me |
| Open the counter and leave | 2: Feed, ✕ |
| Buttons only, a custom feed with the current flour | 5 presses: Feed, then hold Pour out, Flour and Water (the first hold takes the lid off), then Lid on (it stirs anything loose first). With another flour, add 1 tap to open the tray: 6 |
| By hand | No budget. It's the deliberate path |
| Bring the controls back | 1 tap, anywhere |

**QA checks** (the SE and the Pro Max at 100%, D-109):
- All four bags are on the counter from the first feed (D-116), and every touchable prop meets §25.3 rules 2 and 3 at the counter view.
- No `jar_region_changed` and no camera move between the end of the entry and the start of the exit, except the stir view.
- The controls:
  - They hide at a 250 ms hold or a 10 pt move on a bag, the jug or the spoon, and at a 10 pt move on the jar, the band or the lid. A shorter press, or a still hold on the jar, never hides them.
  - Any tap in 3D shows them, and no tap changes the draft.
  - Hidden controls never take a touch.
- A feed in any order, by hand and by buttons, applies exactly the grams the scale showed (ADR-018).
- Limits:
  - 200 g and the 5 g scrape stop the flow with the note and one `feed_bound`, and no toast.
  - Mold blocks the feed.
- "Do it for me":
  - From a fresh counter it gives last time's grams.
  - Mid-feed it never lowers an added flour or the water.
  - Skip appears from the second feed ever.
- The endings:
  - Lid on with nothing done: canceled, no toast.
  - ✕ after any pour: `HAND_TOAST_STOPPED`.
  - An adjust: its toast, no result card.
- Smoothness:
  - From the Feed tap until the props leave, the cap is the screen's refresh rate when it reports at least 120 Hz, else 60, with 0 cap changes (D-124).
  - No prop moves faster than 1.5 m/s, rotations never snap, and no prop sound plays without its motion (T2's probe).
  - The bars are PERF-6D's (test plan §7, D-124, D-125). On a screen that reports at least 120 Hz, the feed runs at 120 with the 120 bars: at least 99% of frames in one refresh, and prop steps at most 12.5 mm. Otherwise it runs at 60 with the 60 bars: every frame within one 60 Hz period (a rare one-refresh slip allowed), no frame over 33.4 ms, and prop steps at most 25 mm.
  - The commit frame, the first frame after the lid goes on, is PERF-6D point 5, with a bar per case (OD-68, D-126). Phase 7's goal is under 50 ms for both a staged crumb and a normal feed (QA-P6-57).
- Nothing shows or suggests tasting the starter or licking the spoon (mechanics §15.9).

### 25.13 Copy slots (narrative wrote them; the words quoted here were placeholders)

Narrative's lines are in the catalog (92ce600, then 95c8e9c to e86fc4a). At 100% on the SE (D-109). The live plate's lines have 255 pt beside ✕ (line 1) and 311 pt below it.

| Key | Max | Slot |
|---|---|---|
| `COUNTER_BTN_POUR_OUT`, `_FLOUR`, `_WATER`, `_STIR` | 10 each | Counter bar labels, 14 SemiBold in about 84 pt ("Pour out" is 53 pt) |
| `COUNTER_BTN_LID_OFF`, `COUNTER_BTN_LID_ON` | 12 each | Pill row. Their own keys ("Lid off", "Lid on"), so the two labels match. `LID_BTN_CLOSE` isn't reused |
| `FEED_BTN_DO_IT` | 18 | Reused, pill row |
| `COUNTER_BTN_SKIP` | 12 | Pill row while "Do it for me" runs |
| `COUNTER_HANDLE` | 16 | The handle's words for the first 3 visits ("Tap for buttons") |
| `COUNTER_LINE_START` | 20 | Line 1 before anything is added ("Just starter") |
| `COUNTER_LINE_WATER` | 14 | "{pct}% water". Code adds the " · " joiner, and builds the ratio with " : ". Worst line 1, measured: "1 : <0.1 : <0.1" (105 pt) plus " · 10000% water" (116) is 221 pt, inside 255 |
| `COUNTER_LINE_SHARE` | 18 | "{flour} {pct}%", joined with " · " by code |
| `COUNTER_NOTE_SMALL_FEED`, `_BIG_FEED`, `_STIFF`, `_RUNNY`, `_DRY` | 18 each | The usual-range words. Two can show joined by " · ". Never "wrong". The scientist checks `_DRY`'s wording: a dry crumb reads `dormant` (cause `dry`) |
| `COUNTER_NOTE_<word>_TAP` (5) | At most 2 lines at 311 pt, measured (the SE's note width). The longest today, `COUNTER_NOTE_DRY_TAP`, is 86 characters and 576 pt. check_copy wraps each one with the shipped Figtree at 16 pt in 307 pt (the 311 less a 4 pt margin) and fails a third line (D-122, 8f32279) | A tap on the word (§25.7) |
| `COUNTER_NOTE_FULL`, `COUNTER_NOTE_SCRAPE` | 40 each | The limits. Never an error. "Scrape" is a banned word in the copy checker, and narrative's line avoids it |
| `COUNTER_NOTE_LAST_TIME` | 40 | "Last time: {ratio_text}, {pct}% water" |
| `COUNTER_NOTE_ROUTINE` | 40 | game-designer's routine note, reworded without "hearty" |
| `COUNTER_HINT_LID_OFF`, `_HOOCH`, `_POUR_OUT`, `_FLOUR`, `_WATER`, `_STIR`, `_LID_ON` | 40 each | The usual next move |
| `COUNTER_TIP_BAG` ("{flour}: hold to pour"), `_JUG`, `_JAR`, `_SPOON`, `_BAND`, `_LID_ON_JAR`, `_LID_RESTING` | 48 each, 2 lines | The tooltip on a tap, in a PropTag up to 280 pt wide. `_JAR` names both of its verbs (pour some out, move the band). "Drag toward the bowl to pour some out" measures 279 pt, so it wraps |
| `COUNTER_TAG_ADD` ("{flour} +{grams} g"), `_WATER` ("Water +{grams} g"), `_OUT` ("−{grams} g"), `_HOOCH` | 20 each | The pour tag |
| `COUNTER_COACH_FIRST` | 90 | The skip path's one read coach |
| `ONBOARD_COUNTER_INTRO` | 90 | B7's first coach |
| `ONBOARD_COUNTER_{LID_OFF,POUR_OUT,FLOUR,WATER,STIR,LID_ON}` | 70 each | B7's do-coaches, each naming the gesture first, then the button. `{keep_g}`, `{flour_g}` and `{water_g}` (3 each, already in the checker) carry the grams |
| Adjust toasts: the adjust's own journal line, `JOURNAL_LOG_ADJUST_*` (D-121) | 60 each | "Poured out 40 g." and the like |
| `HAND_TOAST_STOPPED` | 60 | Reused after ✕ when the jar reverts |

**New placeholders for the checker's worst-case table:**
- `ratio_text`: 15, as in "1 : <0.1 : <0.1" (narrative). The existing `ratio` stays at 5 for 6A's "1:5:5".
- `pct`: 5, up to the 10,000% guard. "Last time: 1 : <0.1 : <0.1, 10000% water" measures 275 pt, one line in 311.
- `COUNTER_TAG_OUT` ("−{grams} g") uses U+2212. Figtree-Variable.ttf has the glyph (`FontFile.has_char(0x2212)` is true in Godot 4.7.2, run 2026-12-18).
- `{flour}` (11) and `{grams}` (3) as today.

**Retired in 6D wave 3** (D-123: narrative grepped every use first, and 78 keys left the catalog):
- The feed sheet's keys: the amount question and tiles, `FEED_LAST_TIME_*`, `FEED_BTN_BY_HAND`, and the sheet's hydration and footer lines.
- `HAND_STEP_*`, `HAND_ACTION_*`, `HAND_BTN_NEXT`, `HAND_TARGET_*`, `HAND_ON_TARGET`, `HAND_NOTE_*`, `HAND_BTN_MORE_FLOUR`, `HAND_A11Y_PROGRESS`, `HAND_A11Y_BACK`.
- `ONBOARD_FEED_BY_HAND` and `ONBOARD_HAND_*`.

`HAND_A11Y_CLOSE` stays for ✕. Buttons use their label as their `accessibility_name`. There's no new screen-reader work (D-055, D-109).

### 25.14 Components (composed from §17; nothing default)

| Component | Built from | Size (SE, 100%) | States |
|---|---|---|---|
| LivePlate | Plate + IconButton ✕ | Width − 32, 72 to 168 tall (§25.7) | shown |
| CounterBar | The action bar's plate, 4 HoldBarButtons | 72 | shown, hidden |
| HoldBarButton | ActionBarButton with 6C's hold fill | About 84 × 72 | normal, pressed, holding (the fill tracks the pour), disabled |
| Pill row | PrimaryButton and SecondaryButton, half width each | 56 | as §17. The lid button is always Primary, "Do it for me" always Secondary (§25.6, D-133) |
| FlourTray | Card with hold chips in 2 columns | Chips about 159 × 56 | Tray: open, closed. Chip: rest, pressed, holding, current (✓ and accent fill) |
| Handle | SkipPill style, chevron icon 16 | 36 drawn, 44 hit, 64 to 160 wide | shown, pulsing (first time) |
| PropTag (tooltip, pour tag) | Toast style, smaller | Body 16, padding 10 × 6, radius 12, at most 280 wide | entering, shown, exiting |

### 25.15 What 6D changes elsewhere in this doc

| Section | Change |
|---|---|
| §3 Screen map | The feed sheet goes. Feed opens the counter, a mode like the held jar |
| §6 Gestures | During a feed: no orbit, pinch or double tap. A tap shows the controls (§25.5) |
| §7 Tap budgets | The feed rows become §25.12's |
| §8.1, §8.2, §22.2 | The sheet, its tiles, "Same as last time" and the Mix sequence retire. The result card stays |
| §14.4 B7 | B7 and its skip rows go to the counter (§25.10). The tour feed sheet and its coaches retire |
| §17 | New components (§25.14) |
| §23.1 Modes | "Hand feed" is reached by Feed. It has the counter bar, the pill row and the live plate, and a free region fixed for the whole feed |
| §23.6 Lid | During a feed, the one-tap assist and the "Put lid on" pill are off. The twist and the carry stay |
| §24 | See §25.1 |
| Elsewhere | Progression §3: "Hydration presets" gates nothing in 6D, and the P2 row "Flour mixes, free gram steppers, no-discard" is done by hand from the start. All four flours are on the counter from the first feed, and their unlock moments become journal lessons (D-116, which overrides game-designer's "keep the unlocks") |
| §10 Inspect | The consistency result gains two keys, `dry_crumb` and `watery` (spec v1.3 §22.9, D-116). Same card and slots |

### 25.16 Decided and open

| Item | Status |
|---|---|
| Grams per part (a card on tapping the live plate) | **Not in 6D** (D-116) |
| A live forecast while pouring | **No** (D-116). The result card gives the forecast for the grams poured, compared with last time |
| ✕ with no confirm | **Accepted** (D-116) |
| The 1 g tap | **Accepted, on the button path only** (D-116). A tap in 3D never acts |
| The counter framing (40% of the free region, at least 160 pt) and the trapezoid arcs | **Accepted** (D-116; the 160 pt floor and the 2-line `_TAP` cap for QA-P6-46, 2026-12-19). **Built:** the layout matrix asserts the framing on both phones (D-122, bc9433e) |
| Sounds | **Done** (sound-designer, 968f256, audio-direction §11). Land sounds follow the motion you see. The stream's volume follows the shown g/s, full from 30 g/s, down to −12 dB. Silent: the tip back, the return arcs, the spoon going in, and the limits. `scale_beep` plays as the display comes on |
| B7 on the counter | §25.10, agreed with narrative-designer |

## 26. Phase 8: a fresh look, sharing, start over and the free turn

Added 2026-12-22 as the design round. **Accepted in D-128, direction B "Cobalt Morning".** The wave 1 docs pass (2026-12-22) brought this section in line with the rulings made since: D-128, architecture §18's rulings table and §18.13, and narrative's merged copy. A and C stay below as the record of the round. T3a and T3b build from this section in waves 1 to 3. The user played Phase 7 and asked for 9 changes. They answered three questions:
- When the jar is full, the pour stops, but full means up to the brim, not the rubber band.
- The share image uses the game's own jar.
- The UI gets a full rework, and the user picks one of 2 or 3 directions before anything is built.

This section proposes three directions and the UX for every other request. The mockups are in `docs/mockups/p8/` (§26.2). D-109 holds: layout checks on the SE 3 and the 17 Pro Max, no screen-reader work (D-055), and rules 2, 5 and 7 hold everywhere.

**Who owns what:**

| Part | Owner, and where |
|---|---|
| Scenes, palettes for the 3D set, pour streams, bubbles, bag labels in 3D, renders | art-director (renders in `art/previews/p8/`) |
| Share card rules, nudge rules, start over, the brim and the spill, turning | game-designer, mechanics §17.2 to §17.6, plus BT-33 to BT-42 (§17.7), the knobs (§17.8) and the copy list (§17.9) |
| Brim numbers, spill numbers, safe words on the card, bubble reference | sourdough-scientist (spec §23 v1.4; bubbles in `sourdough-science.md` §14) |
| System text size, the share render and plugin, the nudge plumbing, the jar turn node | tech-architect (architecture §18) |
| The words | narrative-designer (game-copy §3.2, §3.9, §3.10, §7.4, §11, §15.1; events-catalog §4.12) |
| Every layout, flow, gesture, component and copy slot here | ux-designer (this section) |
| Building it | T3a the look (`src/ui/theme/**`, `components/**`, `hud/**`), T3b the features (`src/ui/share/**`, the settings sheet, start over, `src/ui/feed/**`, `ui_root.gd` in waves 2 and 3), architecture §18.11 |

### 26.1 The user's requests, and where each is answered

| # | The request | Answer | Section |
|---|---|---|---|
| 1 | A daily reminder to share, which can be turned off in Settings | One gentle nudge a day at most, default 6:00 PM, offered in context, a toggle and a time in Settings | §26.5 |
| 2 | An image with basic stats, the jar and its age | A 4:5 card rendered from the live jar: name, Day count, status, 3 stats | §26.4 |
| 3 | Sharing always available | A share button on the main screen, one tap from home | §26.4 |
| 4 | Pouring draws a line | art's new streams. UX sets what they must show | §26.10 |
| 5 | Don't stop at 200 g | The jar fills to the brim (776.5 g), then the pour eases to a stop | §26.9 |
| 6 | The jars need names or icons | Name tags on every bag and the jug while the controls show | §26.10 |
| 7 | Too pale, looks old | Three directions, more saturated, with a recommendation | §26.2, §26.3 |
| 8 | Turn the jar 360° on the table | A horizontal drag spins the jar like a turntable, with no stop | §26.8 |
| 9 | Bubbles look flat up close | art's and the scientist's. UX sets the zoom it must hold up at | §26.10 |
| 10 | Remove the text size selector | The game follows the iPhone's Text Size | §26.6 |
| 11 | Discard all and start over | "Start a new starter" in Settings, with one confirm | §26.7 |

### 26.2 Three directions

**What stays in all three:**
- The 3D jar is the hero, and text sits on plates at alpha 0.88 or more, never straight on the scene.
- Status is an icon plus a word (rule 7). The word is always ink, so its contrast never depends on the tone.
- Red belongs to mold only. No pink, orange or red as an accent anywhere near the jar (art-director).
- Targets are at least 44 × 44 pt, and body text is at least 16 pt.
- Fonts stay Figtree (UI) and Fraunces (names and titles), already in `assets/fonts/`. The directions change weight, softness and size, not the families.
- Every control is themed. No Godot default ever shows.

| | A. Sage and Honey | B. Cobalt Morning | C. Pantry Evening |
|---|---|---|---|
| Pitch | Today's kitchen, grown up: deeper sage, honey oak, warm sun. Calm and familiar | A bright, bold morning kitchen: cobalt tile, white stone, butter-yellow actions with a sticker edge. Reads like a modern premium game | A cozy evening pantry: bottle-green tile, walnut, lamp light, a dark glass UI. Moody and intimate |
| Scene (art) | Sage zellige about #6E8C68, honey oak, warmer key light | Cobalt tile about #2F4E7A, pale stone or light oak, crisp daylight | Bottle green about #2E4A3E, walnut, warm lamp |
| UI surface | Warm white #FFFBF3 | White #FFFFFF | Espresso #1C1714 (dark) |
| Accent | Leaf green #2F6B3A, honey #EFBE45 (decorative only) | Butter #F4C542 with a navy ink edge, cobalt #2B4FA0 | Butter #F2C75C |
| Name | Fraunces 700, 25 pt | Fraunces 900, 27 pt, softness 100 (round, friendly) | Fraunces 600, 24 pt |
| Layout | Today's anatomy: one top plate (name, info line, pill, hint), a 5-slot bar with Feed as a green tile | A top tag (name, 3 info chips), a status strip under the jar, a floating dock with a raised round Feed button | A dark capsule (name, status row, info line), a dark dock with Feed as a glowing butter disc |
| Jar region, 390 × 844 at 100% | 527 pt (62%), as today | 485 pt (57%) | 557 pt (66%) |
| Strength | Least change, biggest jar on the SE | Most "premium mobile game", the strongest hierarchy, Feed in the easy thumb zone for both hands | Most atmosphere, the jar glows against the dark |
| Risk | May still read as "pale" to the user, since it's an evolution | The smallest jar of the three, and a bold look that must stay cozy | Dark UI all day, and the night scene gets very dark. Tones need light variants |

**Recommendation: B, Cobalt Morning.** The user's words were "too pale", "looks old" and "not attractive". A is an evolution, so it risks the same note. C is beautiful but dark all day, which suits evenings more than a morning feed. B is the clearest break from today, it's bright without being pale, and the raised Feed button puts the main action under either thumb. art-director made the same pick, with A as the warm fallback. B's cost is jar space: 40 to 75 pt less than today (§26.3). If that matters more than the look, B's colors and components also work on A's layout (§26.12, choice 1).

**Mockups** (390 × 844 pt at 2x, PNG under 400 KB each, HTML sources next to them, built by `docs/mockups/p8/build.py` over art-director's no-HUD renders):

| Screen | A | B | C |
|---|---|---|---|
| Home | `a_home.png` | `b_home.png` | `c_home.png` |
| The counter, with bag tags | `a_feed.png` | `b_feed.png` | `c_feed.png` |
| Settings | `a_settings.png` | `b_settings.png` | `c_settings.png` |
| Share preview | `a_share.png` | `b_share.png` | `c_share.png` |
| Share card, exported (1080 × 1350 JPEG) | `a_share_card_1080.jpg` | `b_share_card_1080.jpg` | `c_share_card_1080.jpg` |
| B only | | `b_reminder_offer.png`, `b_start_over.png`, `b_share_honest.png` | |

Copy in the mockups is the catalog of the design round. Their new lines were placeholders: the shipped words are narrative's (§26.11). Every mockup shows one sample state, `at_peak`. The card shows the live state, whatever it is (§26.4.1).

#### 26.2.1 Palettes and contrast (WCAG 2.2, measured with the luminance formula)

Text needs 4.5:1 and non-text 3:1. "On surface" means on the plate color. Tones color icons and borders only.

| Role | A hex | A on surface | B hex | B on surface | C hex | C on surface |
|---|---|---|---|---|---|---|
| surface | #FFFBF3 | n/a | #FFFFFF | n/a | #1C1714 | n/a |
| surface_alt | #F3EAD8 | n/a | #EDF1F7 | n/a | #2B231E | n/a |
| ink | #2A1D14 | 15.84 | #13213A | 16.08 | #F7EFE2 | 15.57 |
| ink_muted | #5C4A3B | 8.15 | #475673 | 7.38 | #CDBFAC | 9.85 |
| outline (non-text) | #8B7763 | 4.14 | #7A879F | 3.62 | #8A7A6C | 4.30 |
| accent | #2F6B3A | 6.19 | #F4C542 butter | 1.63, shape from its ink edge | #F2C75C | 11.08 |
| on_accent | #FFFFFF | 6.39 on accent | #13213A | 9.88 on butter | #1C1714 | 11.08 on accent |
| good | #2F7D45 | 4.91 | #1F7A4A | 5.33 | #7CCB8D | 9.12 |
| watch | #8C6A00 | 4.87 | #8A6400 | 5.38 | #E8C55E | 10.64 |
| care | #6E4F12 | 7.29 | #6E4F12 | 7.53 | #D7B06E | 8.73 |
| stop (mold only) | #9B2C22 | 7.33 | #A3261B | 7.37 | #FF8F80 | 8.03 |
| rest | #3D6A8E | 5.57 | #2D5C9E | 6.70 | #93BBE6 | 8.88 |
| select (B only, U1) | n/a | n/a | #2B4FA0 cobalt | 7.70 (6.43 at night) | n/a | n/a |
| disabled (B only, U1) | n/a | n/a | #7E8AA0 | 3.48 (2.91 at night) | n/a | n/a |

**B as built in U1 (T3a, 2d042e5), confirmed by ux:**
- **`disabled` #7E8AA0: confirmed.** It's 3.48:1 on white, 3.07 on surface_alt, 2.91 on the night surface and 2.70 on the night plate over the wall. WCAG exempts inactive controls from both 1.4.3 and 1.4.11, and it sits a little lighter than the outline (3.62), as before. Two conditions: a disabled look is never the only cue (every locked or disabled control also has its lock badge, its reason line, or a reason toast on tap, §4 and §17), and `disabled` never colors words the player needs to act. Reasons and notes stay ink or ink_muted.
- **`select` cobalt #2B4FA0 for marks: confirmed.** The toggle that's on, a chosen chip or option, the open action's pill, the new dot and the Feed emphasis halo and dot must read as shapes at 3:1. Butter can't (1.63:1 on white), and cobalt is 7.70 on white, 6.79 on surface_alt, 7.12 on the day plate over the wall and 5.97 on the night plate. Butter stays the primary action's fill. Two conditions:
  - A `select` mark always sits on a plate, a sheet or a button, never straight on the scene: cobalt on B's cobalt wall is 1.10:1. The Feed emphasis dot sits inside the raised Feed button's circle or on the dock. Where the halo ring crosses the scene it's decoration only, because the dot and the hint carry the meaning (§4).
  - `select` and the `rest` tone (#2D5C9E) are nearly the same blue (1.15:1 apart). That's fine, because status never relies on hue (rule 7): the rest tone only colors the status disc and icon, always with the word, and no `select` mark sits in the status strip or the pill.
- **PrimaryButton's 2 pt ink edge (U1): as §26.3.** U3 added the 4 pt drop edge and the press (below).
- **SecondaryButton is white in every state (U3, as built).** In U1 it was an outline on a clear fill, so on the counter its label sat straight on the 3D scene. U3 gives it B's white (`surface`, #FFFFFF) fill, the 2 pt ink edge and the 4 pt drop edge in every state. A disabled one keeps the white fill, with an outline-color edge, no drop edge and a `disabled` label, so it still sits on its own plate over the scene.
- **Shadow alpha 0.18: settled (ux, 2026-12-23).** The mockups use navy at 0.26 (y 10, blur 26). T3a's 0.26 captures (`build/qa/layout/20261223-002305*`) weren't on disk, so I judged from the main checkout's layout matrix run of 03:15 (Mac estimate, "RESULT: PASS (27 views, 0 failed, 0 crashed)"): the SE 3 at 100% and 150% and the 17 Pro Max at 100%, main, counter and Settings. At 0.18 the shadow reads under the strip and the dock on the cream counter, and lightly under the tag over the cobalt wall. The plates already separate by their white fill and edges, so the shadow is depth, not contrast. 0.26 would darken the counter under the dock and muddy it, for no gain. 0.18 stays (D-133 accepted T3a's call; this closes §26.14's open row).

**B as built (T3a, U3 to U5; code is the truth: `type_scale.gd`, `ui_fonts.gd`, `theme_builder.gd`):**

| Type role | 100% / 125% / 150% | Face | Used by |
|---|---|---|---|
| `NAME` | 27 / 30 / 33 | Fraunces Black (900, SOFT 100, opsz 72) | The name in the tag (`NameLabel`). Beside Share and ⚙, a 16-character name fits whole at every size: at 125% and 150% it may shrink to 23 pt (85% of the 100% size), never below |
| `SHEET_TITLE` | 24 / 28 / 32 | Fraunces Black | Sheet titles (`SheetTitleLabel`) |
| `TITLE` | 20 / 25 / 30 | Figtree SemiBold | `TitleLabel`, `ValueLabel` |
| `BUTTON` | 17 / 21 / 26 | Figtree Bold; ExtraBold for the status word | Buttons, `LinkRow`, `ToggleRow`, the strip's and the pill's word |
| `BODY` | 16 / 20 / 24 | Figtree Regular; SemiBold for `SectionLabel`, Medium for `InfoChipLabel`, Bold for `ChipButton` | Body, hints, toasts, reasons, the info chips and line |
| `BAR_LABEL` | 14 / 16 / 16 | Figtree Bold; ExtraBold under the raised Feed | The dock's labels |
| `BAR_POPUP` | 28 at every size | Figtree Bold | The dock's popup label |

- **Fraunces only for the name and sheet titles,** Figtree for everything else. Line heights: body 1.35, title 1.2. Fraunces' line box is trimmed 2 pt at the top and the bottom (`DISPLAY_LINE_TRIM`), so the name row is no taller than its letters need. That trim is part of why U4 keeps D-043's floor with a real margin.
- **No letter spacing anywhere in the UI.** The mockups' tracking isn't applied (D-133). The only tracking in the build is the share card's "DAY" sticker (`DAY_TRACK` 2, §26.4.1), which isn't UI.
- **Sticker buttons** (PrimaryButton, SecondaryButton, the raised Feed): a 2 pt ink edge (`OUTLINE_W`) and a 4 pt ink drop edge (`STICKER_DROP`). **Pressed: an instant 3 pt move down onto a 1 pt drop edge** (`STICKER_PRESS_MOVE`, `STICKER_PRESS_DROP`), with no tween (D-133: "an instant press move"). They don't take UiMotion's 0.96 scale. **Reduce motion:** the Theme's still twins (`PrimaryButtonStill`, `SecondaryButtonStill`): no move, the fill 8% darker. The twin is picked again on every press, because the setting can change while a button shows. A button whose owner sets another type (the HUD's "Put lid on" pill, `LidPill`) keeps its type and the scale press.
- **Radii:** plates 22 (`PLATE_RADIUS`), the dock 36 (`BAR_RADIUS`), cards 22 (`CARD_RADIUS`), sheets 24 (`SHEET_RADIUS`). Sticker buttons, icon buttons, chips, the status pill and the lid pill are fully round (`PILL_RADIUS`); the strip is 20 and the info chips 15.
- **Shadow:** ink at 0.18 (`UiPalette.SHADOW_ALPHA`), offset y 10, size 26 under plates; sheets cast theirs upward (y −10, size 30).
- **Icon buttons:** the HUD tag's Share and ⚙ are 44 pt surface_alt discs with a 44 pt hit (`IconButton.PLATE_SIZE`). Sheet and counter close buttons stay 48 pt (`IconButton.SIZE`, D-134).

**Checks that matter:**
- Over the scene, every plate holds: B's ink on a 0.95 white plate over the cobalt wall is 14.87, ink_muted 6.82. A's ink_muted on its 0.93 plate over sage is 7.56. C's ink on its 0.9 plate over the brightest wood is 12.93.
- B's butter is decorative as a fill: 1.63 on white. Every butter control carries a 2 pt ink edge and a 4 pt ink drop edge (16.08), and its label is ink on butter (9.88). That edge is the non-text contrast.
- B's status disc puts a white icon on the tone: good 5.33, watch 5.38, care 7.53, stop 7.37, rest 6.70.
- B's cobalt is the toggle track and links: 7.70 on white. White on cobalt is 7.70.
- A's honey is decorative only (1.68 on surface). The Feed tile is leaf green with a white label (6.39).
- C needs light tone variants because the UI is dark. Its stop tone #FF8F80 is a light red, still mold only.
- B's butter (hue 44) sits near the watch and care tones (hue 40 to 43). That's fine because status never relies on hue, but the tones keep their own icon shapes and words.

#### 26.2.2 Components that change in every direction

| Component | Today | Proposed |
|---|---|---|
| Plate | 0.88 alpha, radius 20 | 0.93 to 0.95 alpha, radius 22 to 26, a soft drop shadow. C: dark glass with a 1 pt inner highlight |
| Status | A pill in the top plate | A and C: the pill or a status row in the top plate. B: a status strip under the jar (§26.3) |
| Info line | One text line | A and C: as today. B: three chips (thermometer, calendar, weight icons) |
| Action bar | Plate with 5 equal slots | A: Feed as a filled tile. B: a floating dock with a raised Feed button. C: Feed as a disc |
| Primary button | Accent fill, radius 14 | A: leaf green pill. B: butter pill, sticker edge. C: butter pill |
| Settings and other list sheets | Rows split by 1 pt dividers | Inset groups: rounded cards (radius 16) on the sheet's alt color, rows inside. Matches iOS Settings, which older players already know |
| Toggle | Accent track | The ✓ inside the knob stays (on is never color alone). B: cobalt. C: butter |
| Share button | none | A 44 pt IconButton beside ⚙ (§26.4) |
| Bag name tags | Name only on touch | Always on while the controls show (§26.10) |

### 26.3 B in detail (chosen, D-128)

```
 390 × 844, 100% text
┌──────────────────────────────────────┐
│ 9:41          ▬▬▬▬▬           ▮▮ ◔ ▭ │  safe top 47
│ ┌──────────────────────────────────┐ │  55  top tag, white 0.95, radius 22
│ │ Bramble                  (⇪) (⚙) │ │      name Fraunces Black 27, Share and ⚙ 44 pt discs
│ │ [Counter 22 °C] [Day 42] [148 g] │ │      3 info chips, 30 tall, all three or none (U5)
│ └──────────────────────────────────┘ │  153
│                                      │
│               ( jar )                │  jar region 153 to 638 (485 pt, 57%)
│           turns 360° on the          │
│              counter                 │
│                                      │
│ ┌──────────────────────────────────┐ │  638 status strip, white 0.95, radius 20
│ │ (✦) At its peak              • › │ │      tone disc 38 + white icon, word 17 ink,
│ │     Tall, domed, at its best     │ │      hint 16 ink_muted, new dot, chevron. Tap: explainer
│ └──────────────────────────────────┘ │  696
│                 ╭────╮               │  704 Feed button, 68 round, butter, ink edge
│ ┌──────────────│ ** │──────────────┐ │  730 dock, white 0.95, radius 36
│ │ Smell Inspect╰Feed╯Place Journal │ │
│ └──────────────────────────────────┘ │  802
│              ▬▬▬▬▬▬▬                 │  home indicator
└──────────────────────────────────────┘
```

**Why this anatomy:**
- The name and the facts sit on top, where reading is fine and tapping is rare (§5 zone H).
- The status moves next to the jar it describes, into the S and E zones, so a glance at the jar and its word is one look. The strip is the pill's job (tap for the explainer) with room for the hint.
- Feed moves to the center of the dock and rises above it. It's in E for a right or left thumb on every phone. Today it sits far left, in S on the Pro Max (§5).
- The dock reads Smell, Inspect, **Feed**, Place, Journal on screen. vision.md records it (D-128). The canonical action ids and their order don't change, and the screen order has no gameplay meaning.

**Positions, 100% text.** The 390 × 844 column is the design estimate (top: safe area + 8; bottom: §2's gaps of 8 on the SE, 42 elsewhere). The SE 3 and 17 Pro Max columns are as built, measured by the layout matrix (main checkout, 2026-12-23 03:15, Mac estimate, "RESULT: PASS (27 views, 0 failed, 0 crashed)"; QA's AC-50.7 run on ade3984 matched):

| Part | iPhone SE 375 × 667 (built) | 390 × 844 (estimate) | 17 Pro Max 440 × 956 (built) |
|---|---|---|---|
| Top tag | 28 to 116 (the info line, no chips) | 55 to 153 | 70 to 168 (3 chips) |
| Jar region | 116 to 521: **405 pt (60.7%)** | 153 to 638: 485 pt (57%) | 168 to 750: **582 pt (60.9%)** |
| Status strip | 521 to 579 (with the hint) | 638 to 696 | 750 to 808 |
| Feed button | in the dock (rule 3) | 704 to 772 | 816 to 884 (the dock's top less the 26 pt rise) |
| Dock | 587 to 659 | 730 to 802 | 842 to 914 |
| Today's jar region, for comparison | 415 (62%) | 531 on the 17e (63%) | 628 (66%) |

At 150% on the SE 3 (built): tag 28 to 125, jar region 125 to 523, **398 pt (59.7%)**, the line on §22.1's rung 2, `INFO_LINE_NO_WEIGHT` ("Counter 22 °C · Day 48"; the matrix logs rungs from 0, so it prints rung=1), the strip word only. Every view keeps D-043's floor (55%; 51% on 360 × 640 at 100%, 45% at 150%), which `test_hud_layout.gd` checks on every profile.

The camera frames the jar to the region between the tag and the strip, as §2 does today. art-director's B home render frames the jar inside that band (206 to 604 pt), clear of the strip.

**U5 as built (T3a, 1828e23; QA's AC-50.6 and AC-50.7):**
- **The info chips: all three readings or none** (the coordinator's ruling A, after QA-P8-11). Three chips, 30 pt tall, radius 15, Figtree Medium 16 ink on surface_alt, each with an ink_muted 16 pt icon (`info_thermo`, `info_calendar`, `info_weight`; while trending, `info_warming` or `info_cooling` takes the thermometer's place), 6 pt apart. Chip 1 is `INFO_PLACE` ("Counter, 22 °C"), then `INFO_AGE` and `INFO_WEIGHT`. They show only at 100% text, and only when all three fit the tag in one row (rung 0's width). Otherwise the tag shows 6A's info line, one line, with §22.1's fit ladder unchanged: its rung 2 drops the weight. At 100% the line shows on the SE 3 and 360 × 640 for everyday readings ("Counter, 22 °C", "Day 12", "148 g" need 322 pt of chips; the SE's tag has 311 pt), and on every phone while the temperature is trending (the trend words make chip 1 too wide, proposal (a) in §26.3.1). With the line, 100% steady always shows the weight (AC-50.6).
- **The status strip** sits 8 pt above the dock, or above the raised Feed's disc, on screens 660 pt tall and up (`STRIP_MIN_SCREEN_H`). One button, at least 56 tall (58 with the hint), 12 pt padding: a 38 pt tone disc with a white 22 pt icon, the word (Figtree ExtraBold, `BUTTON` size, ink), the hint under it at 100% text only (one line, clipped if long; the widest of the 25 hints is 204 pt in the SE's 235), a 22 pt chevron, and the new dot inside the plate's top right. `unhealthy` and `moldy` get a 3 pt tone border and the filled icon, as the pill does (§4). A tap opens the status explainer. It hides while the jar is held and on the empty jar. The HUD's "Put lid on" pill sits 12 pt above it (AC-50.7).
- **360 × 640** keeps the status pill in the tag (word only), with no strip: a strip would leave the jar 316 pt (49%), under D-043's 51%.
- **Feed rises above the dock only on screens 700 pt and up** (`FEED_RISE_MIN_H`), at every text size. The SE (667 pt) keeps Feed in the dock at 100% too: raised, its region would be 369 pt, only 2 pt over the 55% floor with the strip, so the build keeps a real margin instead. In the dock, Feed is a slot like the others, with no butter disc (see §26.14's open decision).
- **On short screens,** Share and ⚙ move to the pill's row under the readings (360 × 640).
- **The name** fits one line beside Share and ⚙: at 125% and 150% it may shrink to 23 pt, never below (§26.2.1).

**Larger text** (§26.6 maps the iPhone's Text Size to 100%, 125% or 150%). Three compact rules keep the jar region at D-043's floor or above. As built:
1. At 125% and 150%, the tag shows 6A's info line, never the chips, with §22.1's ladder (one line; its rung 2 drops the weight).
2. At 125% and 150%, the strip drops its hint and shows the word only. The hint is one tap away in the status explainer, behind the strip's chevron.
3. Feed rises only on screens 700 pt tall and up, at every size (above). The design said "the SE at 125% and 150%"; the build keeps the SE's Feed in the dock at 100% too.

| Text | iPhone SE | 390 × 844 | 17 Pro Max |
|---|---|---|---|
| 125% | tag 28 to 152, strip 523 to 579, jar 371 pt (56%) | tag 55 to 179, strip 640 to 696, jar 461 pt (55%) | tag 70 to 194, strip 752 to 808, jar 558 pt (58%) |
| 150% | **built: tag 28 to 125, strip 523 to 579, jar 398 pt (59.7%)** | tag 55 to 193, strip 640 to 696, jar 447 pt (53%) | tag 70 to 208, strip 752 to 808, jar 544 pt (57%) |

The other cells are estimates from the type scale (name line 34/42/46, body line 20/26/31, word line 22/26/32), made before the line replaced the chips above 100%, so the real tags are shorter and the regions larger. D-043 accepts 51% on the smallest phone, so all of them pass. D-109's matrix runs the SE at 150%; 125% and the middle phones run with `--texts=` and `--devices=` when needed.

**Other B rules:**
- The sticker edge: PrimaryButton, SecondaryButton and the raised Feed button have a 2 pt ink border and a 4 pt ink drop edge. Pressed: the button moves down 3 pt onto a 1 pt drop edge, instantly, with no tween (as built, D-133; the design's 80 ms in, 120 ms out was dropped). Reduce motion: no move, the fill darkens 8% instead (the still twins, §26.2.1).
- Locked actions (`moldy`, the empty jar): the dock slot dims and shows the 12 pt lock badge, as today. The Feed button turns surface_alt with an ink_muted icon and keeps its edge, so it still reads as a button that explains itself on tap.
- `unhealthy` and `moldy` give the strip a 3 pt tone border and a filled icon, as the pill does today (§4).
- The empty jar: the tag shows `EMPTY_JAR_TITLE` with ⚙ (no Share) and keeps 6A's place line, `INFO_PLACE` ("Counter, 22 °C", never a trend; §22.1, AC-38.9, D-095), so the temperature is always on screen. No chips, no strip, and the empty-jar card sits above the dock.
- Night: the cobalt wall darkens with the scene's tint (art). As today (§16.1's night surface), plates and sheets switch to a softer surface at night. B's is #E6EBF3: ink 13.43, ink_muted 6.16, outline 3.03.

#### 26.3.1 Two proposals for the readings (not built in Phase 8; for the user's review after the iPhone session)

Both are ux's proposals, not decisions. Neither changes the sim, the readings card or `INFO_LINE_A11Y`, which keep every word. Widths below are my measurements (Godot 4.7.2 headless, Figtree's own advances at wght 400 for the line and 500 for the chips, a Mac measure, not the HUD's live nodes). A chip is its text plus 39 pt (8 + 10 padding, the 16 pt icon, a 5 pt gap), with 6 pt between chips. The tag's readings block is 311 pt on the SE 3 (296 on 360 × 640), 326 on 390-wide phones, 338 on the 17 Pro and 376 on the 17 Pro Max.

**(a) Chips while the temperature is trending.** Today chip 1 is `INFO_PLACE` with the trend in `{temp_text}`: "Counter, 22 °C cooling down" is a 246 pt chip, and with "Day 12" (87) and "148 g" (78) the row needs 423 pt. That fits no supported phone, so for the hour or so after every place change (up to about 3.3 h, D-091) the tag switches from chips to the line and back. The row also changes height (the built tag is 98 pt with chips on the Pro Max and 88 pt with the line on the SE), so the jar region grows and shrinks by about 10 pt twice per move.

| Option | Chip 1 while trending | Row width, Counter, Day 12, 148 g | Where the chips stay |
|---|---|---|---|
| Today | "Counter, 22 °C cooling down" | 423 pt | Nowhere |
| (a1) the short trend word | "Counter, 22 °C cooling" | 379 pt | Almost nowhere: Counter misses the Pro Max's 376 by 3 pt, Window sill and Proofing box by more. Only "Fridge, 4 °C cooling" (357 pt) fits, on the Pro Max |
| (a1') the short word, no place | "22 °C cooling" | 312 pt | The 390-wide phones and up for most readings; not the SE (311). "30 °C warming" at Day 365 needs 333, so 390-wide phones lose it there |
| **(a2) the trend icon only** | "Counter, 22 °C" with `info_cooling` or `info_warming` in place of the thermometer (the build already swaps the icon) | 322 pt, the same as steady | **Wherever the steady chips show.** Nothing moves on a place change |

**Recommendation: (a2).** The tag keeps one shape through a move, and the trend is still on screen as a shape: art's thermometer with an up or down arrow (rule 7: shape, not color). The words stay one tap away in the readings card (with `READINGS_TREND_NOTE`) and in the tag's accessible text. The cost: in chip form the word "cooling down" isn't on screen for that hour, and older players must read the arrow. That extends D-095's rule ("the trend word shortens but never drops") with a second exception, for chips only; the line keeps the word. So it needs the user's yes. **Check it in the iPhone session:** after a move to the fridge, ask the user what the first chip says. If the arrow doesn't read at 16 pt, the fallback is (a1') on the phones it fits. **Needs:** no new copy and no new icon (`info_warming`, `info_cooling` exist). Art checks the arrow reads at the chip's 16 pt in ink_muted (its stroke is 1.3 pt there); only if it doesn't would art draw a chip-size pair with a bolder arrow. T3a: chip 1 takes `INFO_PLACE` with the steady `{temp_text}` and the trend icon, and the chip fit measures that. QA: AC-50.6 adds "while trending, chips show where steady chips show".

**(b) Option B for the fit ladder: the place drops before the weight.** Today §22.1's rung 2 drops the weight and keeps the place. But the user's 6A ask (D-086) was temperature, age and weight always in view; the place wasn't in it, and the place is the scene itself (the places set, D-059), one tap away in the readings card and the Place sheet. Option B adds rungs that drop the place, and shorten the trend word, before the weight:

| Rung | Renders | Key |
|---|---|---|
| 1 | Place temperature (trend) · age · weight | `INFO_LINE` (as today) |
| 2 (new) | Temperature (trend) · age · weight: "22 °C · Day 48 · 150 g", "22 °C ↓ cooling down · Day 12 · 148 g" | **new** `INFO_LINE_NO_PLACE` "{temp_text} · Day {day} · {grams} g" |
| 3 (new) | As 2, with the short trend word: "22 °C ↓ cooling · Day 12 · 148 g". Only while trending | `INFO_LINE_NO_PLACE` with `INFO_TREND_*_SHORT` |
| 4 to 6 | Today's rungs 3 to 5 (`INFO_LINE_SHORT`: the full word, the short word, the icon only) | as today |

`INFO_LINE_NO_WEIGHT` (the place without the weight) leaves the ladder, because the place now always drops first.

| Case (measured as above) | Today | Option B |
|---|---|---|
| SE at 150%, steady, Counter | "Counter 22 °C · Day 48" (the full line is 325 pt, over 311) | "22 °C · Day 48 · 150 g" (231 pt): **the weight stays** |
| SE at 125%, steady, Proofing box, Day 365 | "Proofing box 30 °C · Day 365" (the full line is 323 pt) | "30 °C · Day 365 · 776 g" (204 pt) |
| SE at 100%, trending | "Counter 22 °C ↓ cooling down · Day 12" (the full line is 333 pt with the icon) | "22 °C ↓ cooling down · Day 12 · 148 g" (270 pt) |
| SE at 125%, trending | no weight (rung 3 or 4) | "22 °C ↓ cooling · Day 12 · 148 g" (282 pt) |
| SE at 150%, trending | `INFO_LINE_SHORT`, no weight | the same line: rung 3 needs 337 pt, so it falls through to today's rungs |
| Pro Max at 100%, steady or trending | the full line | the full line (unchanged) |

**Recommendation: adopt Option B.** It keeps all three of the user's readings on screen in most of the cases where today's ladder loses the weight, and it only gives up the one part that the scene already shows. The steady SE at 150% case is the one that matters most: it's what players with large system text see every day. **Needs:** narrative writes `INFO_LINE_NO_PLACE` (proposed wording "{temp_text} · Day {day} · {grams} g", limit 60 like `INFO_LINE`) and retires `INFO_LINE_NO_WEIGHT` in the same merge as the code (D-095's rule), then `check_copy.py` and `build_catalog.py`. T3a changes `INFO_LADDER`. QA updates AC-38.15 and AC-50.6 (rung 2 keeps the weight and drops the place). D-092 and D-095 get a line each.

### 26.4 Sharing

**Where it lives:** a share IconButton (`ui_share`, art's icon, 44 pt hit, `accessibility_name` `SHARE_A11Y`) in the top plate, left of ⚙. It's always one tap from home, it's where iOS players look for share, and the notification gives a second path (§26.5). The top right is zone H, which §5 allows for "rare" actions: sharing is once a day at most. There's no share entry in the journal (D-128).

| When | The share button |
|---|---|
| A living starter, idle main screen | Enabled. Tap opens the share preview |
| `moldy` | Shown, dimmed with the lock badge. Tap shows a reason toast (`SHARE_REASON_MOLD`). Nothing ever renders a moldy jar (gd §17.2, sci) |
| The empty jar | Hidden, as the tag has nothing to share (settled, P8-OD-10) |
| A catch-up job still running (`share_card()` is null for no other reason) | Shown, dimmed with no badge. A tap does nothing. It enables when the job ends |
| The counter, the held jar, the tour, before naming | Not on screen (those modes hide the top plate's buttons or the HUD) |
| An attention sheet is waiting | The attention sheet wins. The preview never opens over or before it |

**The share preview** is a fit sheet (§1), titled "Share {name}":

```
 390 × 844, 100% text            (b_share.png)
│ Share Bramble              (✕) │  header 56
│ ┌────────────────────────────┐ │
│ │  the card, 4:5, 342 wide   │ │  the exact image that will be shared
│ │  (§26.4.1)                 │ │
│ └────────────────────────────┘ │
│ [████████ ⇪ Share ████████████] │  PrimaryButton, pinned to the bottom (zone E)
```

| Step | What happens |
|---|---|
| 1. Tap ⇪ | The sheet rises (300 ms, §15). The card frame shows at once in its backdrop color. The jar image is rendered off screen (architecture §18.2: about 300 to 600 ms) and fades in over 180 ms. Share stays disabled until it's ready, with no spinner under 600 ms. Over 600 ms, a small activity ring sits in the card |
| 2. Tap Share | iOS's share sheet (`UIActivityViewController`) opens with the image alone: no caption, no hashtag and no link (D-128). Its Save Image covers saving, so the game has no Save button |
| 3a. Completed | iOS returns `completed`. The share sheet and the preview close, a light `tap` haptic plays, and a toast says `SHARE_DONE_TOAST`, "Done.". Not "Shared.", because iOS also returns `completed` for Save Image and Copy. Any `completed` counts as "shared" for the reminder (gd §17.3) |
| 3b. Canceled | Back on the preview, nothing else. Not counted |
| 3c. A share error | The hand-off fails: `Session.share_file()` returns false (the bridge returned `ERR_BUSY` or `ERR_UNAVAILABLE`, or the card file couldn't be written). The preview stays open, and `SHARE_FAILED` ("Couldn't open sharing. Please try again.") shows above the Share button in ink 16 semibold, as words, not color, like `ERASE_FAILED` (§21.2). Share stays enabled as the retry, and the line goes on the next tap. No haptic, no shake. Desktop and tests always land here, because the stand-in bridge returns `ERR_UNAVAILABLE` |
| 3d. No picture | The jar picture hasn't arrived 5 s after the request (T2's capture failed). The ring stops and `SHARE_FAILED` shows as in 3c. Share is enabled, and a tap asks for a new picture and goes back to step 1. 5 s is about 8 times the capture estimate **[estimate; T2's `[share] capture_ms` line measures it]** |
| Leaving | ✕ (`UI_CLOSE_A11Y`), a swipe down or a tap above, as every fit sheet |

- **Offline (rule 6):** the game hands the image to iOS and gets back only `completed` true or false. It never learns where it went, and sends nothing itself.
- **The card never names a real place.** "Lives in" is the game's place word (Counter, Fridge), never a location.
- **Only from the preview.** No silent export, no share from the notification itself.
- **Android, later (D-054):** the same flow through Android's share intent.

#### 26.4.1 The card (1080 × 1350 px, 4:5)

4:5 fills an Instagram feed post and sits whole in a story or a message. The slots below are B's poster with a Day sticker (D-128). The A and C mockups (a polaroid, a dark print) are the record of the round.

| Slot | Content | Source and rule |
|---|---|---|
| Jar | The live jar in art's fixed card rig (art §25.4): its own `World3D`, a plain backdrop, the card's own lights and camera, at the player's current turn. Never the place's light (settled, P8-OD-8). **As built (T3b, 8b9ce6d):** the picture is scaled so the jar (`JAR_PX`, its bounds over every cover, so the size never changes with the cover) fits between the title block (8 pt below it) and the status pill (6 pt above it), centered on the card's axis and never larger than the rig's framing: about 0.75 (0.747) with a 1-line name, about 0.63 with 2. The card around the picture takes the picture's own corner color, so the edge never shows. **No text ever sits on the jar** (D-134): `test_phase8_share_card_layout.gd` checks the name, its line, the sticker, the ribbon, the pill, the stats panel and the wordmark against the jar's rect, with air, for a short name, two long names on 2 lines, the honest card and every status word | **The live state only**, a copy of `VisualMapper.from_state()` for the state the words come from (rule 2, architecture §18.2). Never a staged look: the mockups' `at_peak` jar was a sample, not a rule |
| Name | {name}, Fraunces Black, 36 pt on the card's 360 pt canvas. Too long for one line: it shrinks, down to 85%. Still too long: **it wraps to 2 lines at 85%** instead of an ellipsis, and the jar moves down to make room. Only a name past 2 lines would ellipsize (as built, T3b 8b9ce6d) | as the HUD |
| Line under the name | The stage word · `CARD_SINCE`, like "Steady · since Nov 11, 2026" | game-copy §3.9.2's mapping table: `young`, `steady` and `mature` show `CARD_STAGE_YOUNG`, `_STEADY` and `_MATURE`, and `seasoned` also shows "Mature". The card never says "Seasoned", and code maps the id through the table, never by building the key |
| Day | The sticker: `CARD_DAY_BADGE` over the numeral. Up to 4 digits | The info line's Day count (D-090), days owned. The catalog says "Day", because the voice rule allows no all caps. **The sticker's label renders it in capitals** with its Label's `uppercase` flag, as the mockup's "DAY", tracked 2 pt at 13 pt (`DAY_TRACK`, about 15%), the build's only letter spacing. Only the sticker: every other "Day" reads in sentence case |
| Ribbon | `CARD_RIBBON_7`, `_30`, `_100`, `_365` ("First week", "First month", "100 days", "First year"), joined to the sticker | On those days only. Never on the honest card. Marks time together, never quality (game-copy §3.9.2) |
| Status | The live icon plus word, as a pill **below the jar, on the slab** (left, 34 pt tall, 12 pt above the stats panel). As built (D-134, T3b with T3a's `StatusPill.on_card`): the normal and peak states take B's white pill with the filled icon; the care and stop states keep the HUD's own look (tone, border), so the card never softens them | The same winner as the HUD (§4) |
| Stats, 3 tiles | Tallest rise "2.4×" (`PlayerHistory.best_rise`, label `MEMORIAL_STAT_BEST`), Last feed "1:2:2 · rye" (`CARD_STAT_LAST_FEED`, the flour as `FLOUR_SHORT_*`, or `FLOUR_SHORT_BLEND` for 2 or more flours), the place word `LOC_*` with `PLACE_TEMP_C` | gd §17.2. Last feed reads **this starter's own journal**, never `PlayerHistory.last_feed`, which carries over to a new starter (gd). A tile with no data yet (Day 1, no peak or no feed) is left out, with no placeholder, and the others widen |
| Wordmark | `CARD_WORDMARK`, "Sourdough", its own key through `tr()` (rule 3) | "Sourdough" until a store name is set (D-128) |

The image goes alone, with no caption text (D-128). Everything the card says is on the card.

**Never on the card** (gd §17.2, sci): vigor, mold risk, the maturity number or any hidden value, pH, a smell line, "safe", "healthy", "ready to bake", "ready to eat", health or probiotic claims, "older is better", "immortal". "Doubled" only when peak_rise is 1.85 or more. The card uses no "doubled" today.

**The honest card (rule 5).** When the starter is `unhealthy`, or any state with mold_risk at 0.3 or more (the watch stage), the card changes (`b_share_honest.png`). It's `ShareCardData.honest` (architecture §18.2), and the share reminder skips any day it would be true (§26.5):

| Slot | Honest version |
|---|---|
| Status | The HUD's own icon and word for the live state, in the HUD's tone and border: "At risk" (`STATUS_UNHEALTHY_WORD`) with the 3 pt border for `unhealthy`. Never a card-only or softer word |
| Line under the name | `INFO_AGE` · `CARD_SINCE`, like "Day 42 · since Nov 11, 2026". No stage word |
| Day | Plain text in that line. No sticker, ribbon or other celebration |
| Stats | Last feed and the place only. No Tallest rise |
| Jar | The real look of that state (dull skin, dark hooch). Never a nicer jar |
| Preview | A quiet note under the card: `SHARE_NOTE_HONEST` ("The card shows {name} as it is today."), with the care icon. No line on the card says why: the pill already does |

The honest card is still shareable: the player may want help from a friend, and hiding the button would read as a broken feature.

### 26.5 The daily share reminder

The rules are game-designer's (mechanics §17.3) on architecture §18.3's plan. The UX:

| Part | Spec |
|---|---|
| Settings | Two rows at the top of Settings (§26.6): `SETTINGS_SHARE_REMINDER` (toggle) and `SETTINGS_SHARE_TIME` (LinkRow with the time as its value, "6:00 PM"). **The toggle shows on only when nudges are actually planned:** the stored intent is on, the offer is answered (`share_offer_seen`) and iOS has allowed (coordinator's final ruling, 2026-12-23):<br>- **Before the offer is answered: off.** Turning it on here counts as answering the offer: it sets `share_offer_seen`, so the offer card never shows after it, and asks iOS in context if iOS hasn't been asked, through `Session.request_share_permission()` (which turns the intent on and never touches the warning alert's setting). iOS's answer sets the toggle. If iOS already allowed (from the warning alert), it slides on at once.<br>- **After "Not now" on the offer: off.** A tap turns it on (asking iOS first if it hasn't been asked).<br>- **Denied: off and disabled,** with the `NOTIF_PERM_DENIED_NOTE` sub line, as §21.5's row. It never asks again. "Open iOS Settings" stays on the warning alert row just below, because one iOS permission covers both.<br>- **While iOS is asking: off, and it ignores taps.** The answer slides it (as built, T3b 1a8cd4c).<br>- **Without notifications (the Mac and tests): it reads as allowed,** so on means the intent is on and the offer is answered. An Android build revisits this once it has its own notification backend.<br>Turning it off sets the intent off and `share_offer_seen`. The time row shows only while the toggle is on |
| Time picker | A sub-page (replaces the Settings content, §21.1), header `SETTINGS_SHARE_TIME`, with 28 time chips, 8:00 AM to 9:30 PM in 30 min steps (`share_time_min` 08:00 to 21:30). One tap picks and goes back. Default 6:00 PM. Details below |
| Default | The stored intent is on, so the offer card's yes only has to ask iOS. Nothing is scheduled until `share_offer_seen` is true (the player answered the offer card with either button, or changed the toggle in Settings, gd §17.3, architecture §18.3) and iOS has allowed. Until then the Settings toggle shows off (above) |
| The offer card (`b_reminder_offer.png`) | A §21.10-style card above the dock, once per player. It rises at the next idle main screen after the first completed share closes the preview, or on Day 3 if they never shared. Title `SHARE_OFFER_TITLE`, body `SHARE_OFFER_BODY` (with `{time}`), a text button `SHARE_OFFER_NO` above a PrimaryButton `SHARE_OFFER_YES`. As built (T3b, 5334ee3 and 754e51d):<br>- **It needs an answer.** No swipe, no tap outside and no timer dismiss it, as §21.10's offer.<br>- **"Turn on reminder"** asks iOS in context when iOS hasn't been asked (else it just turns the reminder on). Both buttons go inert, then the body crossfades to `SHARE_OFFER_ON` or `_OFF` (250 ms), the buttons collapse (180 ms) and the card leaves on the toast timing. If iOS gives no answer in 10 s (T1's clock), the reminder stays on and the card leaves quietly.<br>- **"Not now"** turns the reminder off and the card leaves.<br>- **Skipped when iOS can't say yes:** only when iOS hasn't been asked or has said yes. After a no, or in a build with no notification plugin, a reminder could never fire, so the card never rises.<br>- **"Same session" means one run of the app,** from launch until it's closed: if the warning alert's offer rose in this run, the share offer waits for a later run. The warning alert's offer always wins.<br>- Never in the tour, before naming, or while `moldy` or empty (`share_state()` isn't `enabled` then) |
| The notification | Title `NOTIF_SHARE_TITLE`, "{name}, Day {day}". **The body has three lines,** picked when the nudge is planned, from the forward run at fire time: a round day (Day 7, 30, 100 or 365) gets its own line, `NOTIF_SHARE_BODY_ROUND_DAY`; then `_AT_PEAK` when the run says `near_peak` or `at_peak`; else `_PLAIN` (game-copy §15.1). The plan's variant ids gain `round_day` (T1, data-models §11.3); until they do, round days use `_PLAIN` and nothing breaks. Never hunger, guilt, "don't forget" or streak words |
| A tap on it | Opens the game straight to the share preview (the plugin's `notification_opened`, then `Bus.notification_opened`). Cold start: the launch cover, then the preview once the main screen is idle. If an attention event, the return flow, the tour or naming comes first, they run first, and the preview is dropped, not queued |
| How often | At most one pending nudge, and at most one notification a day: the warning alert wins that day. Skipped when the jar is in the fridge or empty, in the first run, before naming, when the player shared in the last 20 h, or when the forward run at fire time says `moldy` **or that the card would be honest** (`unhealthy`, or `mold_risk` 0.3 or more: the same test as `ShareCardData.honest`). So a nudge never invites a picture of a starter with warning signs. The player can still share an honest card from the button. After 3 nudges with no share, it pauses 7 days. Any share resets that (gd §17.3) |

"Daily" here means "at most daily", as the user accepted (D-128). The skips and the pause keep it from nagging, which is why players don't turn it off.

**The time picker:**
- **The clock is the game's:** every chip and the Settings value come from `Keys.format_time()`, 12-hour ("6:00 PM", game-copy §1.5), like every other time in the game, so the picker and the notification agree. It takes a unix time and an offset, so each chip passes one at its minute of the day (any date, offset 0), never a second formatter. The game doesn't read the phone's 12- or 24-hour setting, and the plugin has no member for it. A game-wide 24-hour option is on the roadmap's Later list (P8-OD-9).
- **The grid:** 3 across at 100% and 125%, 2 across at 150%, with 8 pt gaps, on every phone. A chip is the Chip component (§17), at least 48 tall. The widest label, "10:00 AM", is 69.0 pt at 16 pt, 86.2 at 125% and 103.5 at 150% (Figtree's own advance widths at wght 400; the chip's semibold runs a little wider). On the SE's 343 pt of content a chip is 109 pt wide at 3 across and 167 at 2 across. The tightest case, 125% on the SE, leaves about 9 to 11 pt each side of the label. 4 across (the round's plan for 24-hour labels) leaves 80 pt on the SE and 84 on 390 × 844, too narrow for 12-hour labels. T3b's layout matrix measures the real chips.
- **The chosen time:** `select` cobalt fill with an `on_select` white label (7.70:1), as every chosen chip and option in B (§26.2.1), and the ✓ as a 20 pt corner badge (white disc, cobalt ✓) at the chip's top right, inside its hit area, so it never takes label width. Fill and badge together: never color alone (rule 7).
- **Scrolling:** 10 rows at 100% and 125% (about 550 to 600 pt), 14 at 150% (about 900 pt). When the page opens, the chosen chip is scrolled to the middle of the visible area, so the common change is one short look and one tap. The page scrolls with §21.1's overflow fade.
- **Leaving with no change:** the header's ‹, a swipe down on the header, or a tap on the chosen chip, which sits mid-screen in reach. There's no pinned footer: any chip tap already goes back.

### 26.6 Settings: the new order, and text size from the iPhone

The text size chips go. The game reads the iPhone's Text Size (Settings, Display and Brightness, Text Size, or Accessibility's Larger Text) and maps it to our three steps (`TextSizeMap` in `src/core/`, architecture §18.4):

| iPhone size | Our step |
|---|---|
| xS, S, M, L (L is the default), unknown or empty | 100% |
| xL, xxL | 125% |
| xxxL and the accessibility sizes | 150%, the cap |

- It's read at launch and on focus-in, which catches both the Settings app and Control Center's slider. No live observer: a change takes effect on return to the game.
- Bar labels keep their size cap and the 200% long-press label (§6).
- The old `text_scale` key in `settings.cfg` is ignored and dropped at the next settings save (the D-081 pattern). Desktop and tests run at 100%, and the layout matrix keeps its 125% and 150% hook (`--texts=`). D-128 adds the SE 3 at 150% to the layout checks, because players with large system text now land there without choosing it.

**The new Settings order** (`b_settings.png`; inset groups, §26.2.2):

| Group | Rows |
|---|---|
| 1 | `SETTINGS_SHARE_REMINDER` (toggle), `SETTINGS_SHARE_TIME` (6:00 PM ›) |
| 2 | Warning alert (toggle + note), as §21.1 |
| 3 | Vibration, Reduce motion, Keep messages on screen, Time-lapse on return |
| Note, no group | "Aa" icon + `SETTINGS_TEXT_SIZE_NOTE`: "Text size follows your iPhone's Text Size setting." |
| 4 | Privacy ›, Credits and licenses › |
| 5 | Start a new starter › (§26.7), Erase all data › (§21.2) |
| Pinned | Done |

**As built (T3b, 4d8aee5; the 03:15 matrix captures, Mac estimate):** the order above, but the groups are split by thin dividers on the sheet, not inset cards. The warning alert's row and its divider hide in a build with no notification plugin (desktop and the matrix), and the "Aa" icon shows once art's file is in; until then the note is text only. Inset groups stay the design (§26.2.2); whether they come in a later phase is an open decision (§26.14).

The sheet scrolls on every phone once group 5 is added, so the overflow fade and scroll bar from §21.1 show. The share rows go first because they're the newest and the user asked for them by name. The warning alert still shows without a scroll on the SE at 100%: its row ends about 260 pt below the sheet top. At 100% the sheet scrolls about 220 pt on the SE, about 170 pt on 390 × 844 and about 20 pt on the 17 Pro Max (estimates).

**At the largest sizes** (150%, estimates): every row title fits on 2 lines at most, toggles stay right-aligned and vertically centered, and the warning alert's note wraps to 3 lines. The sheet is a full sheet, so it scrolls about 600 pt on the SE and about 350 pt on the 17 Pro Max. Done stays pinned in zone E. The time picker sub-page goes 2 across with 14 rows (about 900 pt) and scrolls on every phone, opening on the chosen time (§26.5). T3b's layout matrix measures all of this.

### 26.7 Start a new starter

The rules are game-designer's (mechanics §17.5). The UX:

| Part | Spec |
|---|---|
| Where | Settings, group 5, above "Erase all data" |
| Hidden | On the empty jar (it has "Start again" already, §14.5), in the tour, before naming. Settings can't open mid-feed, so it's unreachable there |
| While `moldy` | The row opens today's mold discard flow instead (§14.5). The mold must be dealt with the usual way. As built (T3b, 5334ee3): Settings closes first. If the `mold_found` sheet is still waiting, the row does nothing more and the presenter shows that sheet in its turn (§19), so the player never sees the mold twice. Otherwise, 220 ms later, the confirm page of the discard flow opens, as the discard card's "Discard it" does |
| The confirm page (`b_start_over.png`) | Replaces the Settings content, as §21.2. Header ‹ + `START_OVER_TITLE`. A short body, a "What you keep" list, a "What starts fresh" list and a pointer to Erase all data. Buttons: `START_OVER_YES` (SecondaryButton, above) and `START_OVER_NO` "Keep {name}" (PrimaryButton, at the bottom, zone E) |
| Only one step | Unlike erase, nothing is lost for good: the journal keeps the old chapter and a memorial page. So one confirm is enough. The 500 ms double-tap guard from §21.2 applies to "Start a new starter" |
| Leaving | ‹, a swipe down on the header or "Keep {name}" return to the Settings root, with nothing changed |

**What the player sees after "Start a new starter":**

| Time | What happens |
|---|---|
| 0 | A full-screen `STOP` layer takes touches. The sheet closes (220 ms) |
| 220 ms | The old chapter closes with the cause `retired` (D-128, P8-OD-1). The jar crossfades to the clean empty jar over 300 ms. The turn and place reset to the counter, as §26.8 and gd §17.5 say |
| 600 ms | Naming opens in its restart version (§14.5): "Pick for me" confirms in 1 tap. There's no restart page and no "Not today": "Keep {name}" was the way out. If the app closes during naming, the save holds the empty jar, and "Start again" shows, as after mold (§14.5) |
| After naming | The jar fills as §14.5: a friend's starter, freshly fed, at its peak (the `restart` preset: 150 g, `at_peak`, maturity 0.2, at the counter, Day 1; the words match `START_OVER_BODY`, game-copy §3.10), `starter_new`, the band snaps on with a firm haptic. Reduce motion: 300 ms crossfades |
| The end | The `NAME_DONE_TOAST` toast, "{name} it is.", with the new name, as after the first naming (§21.6). A start over ends on the new name, not on the mold flow's `MOLD_DONE_TOAST` (T3b, 5334ee3) |

The start-over story is the confirm page's body (`START_OVER_BODY`, game-copy §3.10), not a restart page. That saves a tap and a page (agreed with game-designer, d951d1a).

**What resets and what stays** (gd §17.5):

| Resets | Stays |
|---|---|
| The starter: a new id and name, Day 1, maturity 0.2, stage lines, the trait reveal | The journal (the old chapter closed) and every memorial |
| Its history: feeds, peaks, best rise | Unlocks and lessons |
| The place: back to the counter | The last-feed recipe and the 14-day trait ring |
| The old starter's waiting events | Settings, the tour and coach flags, notification decisions and the share-reminder state |

Taps: ⚙ → Start a new starter → Start a new starter → Pick for me = 4 (plus a scroll at larger text).

### 26.8 Turning the jar 360°

Today the main screen orbits the camera ±70° with an 8° rubber band (§6), because the kitchen wall is baked to ±82° (ADR-016, D-078). The user wants to spin the jar with no stop. **So the jar turns, not the camera,** like a jar on a lazy Susan. The wall never needs to show more than it does today, and the held jar already turns this way (§23.3), so the two modes now match.

| Gesture (main screen, no sheet open) | Result | Haptic |
|---|---|---|
| One-finger drag, horizontal part | Turns the jar on the counter around its own axis, unbounded, 0.5° per pt (as §23.3: a full turn is about 2 swipes on the SE). Inertia τ 250 ms, off with reduce motion. The camera's yaw stays at home | none |
| One-finger drag, vertical part | Camera pitch, −5° to +35°, 5° band, as today | none |
| A drag that starts on the lid | Twists the lid, as today (§23.6). With the lid on, a spin that starts on the glass turns the lid with the jar | as today |
| Pinch | Zoom 1.0× to 2.2×, as today | as today |
| Double tap | Lift (D-089), as today | as today |
| Tap on the starter or the glass | As today | as today |

Both parts of a one-finger drag apply at once, as today's orbit does.

| Rule | Spec |
|---|---|
| The turn is not saved | Launch shows art's composed front (gd §17.6). The turn survives a lift, a put-back and a move to another place |
| Idle return | After 20 s, the camera's pitch and zoom ease home as today. The turn stays where the player left it |
| Camera moves stop the spin first | Inspect, smell, an event, the feed entry and "Show me" stop any inertia, then move |
| Framed spots | When a view needs a spot on the glass (the `mold_found` colony, `big_bubble`), the jar turns to it during the camera's own move, so it costs no extra time. Reduce motion: a cut. The mold is always shown (rule 5) |
| Inspect never forces a turn | The inspect spoon and camera-facing parts hang on the jar's anchor, not its turn (tech-architect) |
| The counter | Horizontal drags stay with the feed (§25.4). No spin during a feed |
| Sheets | A sheet still blocks 3D input, and a touch belongs to what it started on (§6) |
| Reads nothing | A spin never makes a reading, a card or a sim change (gd §17.6) |
| The share card | Renders the jar at the player's current turn |

The old "Orbit yaw" threshold row (§6) becomes "Jar turn: unbounded, 0.5° per pt, τ 250 ms".

### 26.9 Pouring past 200 g: full to the brim

The user's answer: keep pouring until the jar is full to the edge, then stop. The numbers are the scientist's and game-designer's (spec §23 v1.4, gd §17.4):
- The jar holds 776.5 g to the brim (`BRIM_G`: 723 ml, the lip 162 mm above the inner floor).
- The stop counts what the jar holds after the action, stirred, at rise 1 (sci). A risen dome isn't "full".
- The 5 g scrape floor stays.

**The pour ramp** (§25.8 extended): 10 g/s for the first second, 30 g/s to 4 s, then **60 g/s**. At 60 g/s, 600 g takes about 14 s of holding, so a big feed is possible without being tedious.

**The stop at the brim** (the user's "just stop pouring"):

| Moment | What the player sees and feels |
|---|---|
| Approach | The ease starts at 10 g before the brim, or 0.5 s of flow at the current rate if that's more (30 g at 60 g/s). The stream thins down to 3 g/s, so the stop feels like a hand easing off, not a wall (gd, D-123) |
| The brim | The surface meets the rim. The stream stops, the bag or jug tips back 10° and hovers while held, and returns on release. One light pulse (`feed_bound`, once) |
| The note | `COUNTER_NOTE_FULL`, "Full to the brim.", 3 s, in the live plate's note slot. No red, no toast, no shake |
| Room to rise | Above 258.8 g (`BRIM_G` ÷ 3), the live plate's note slot shows `COUNTER_NOTE_ROOM` ("Little room to rise", with its `_TAP` line), right after the usual-range word (gd §16.6). Never during a pour, only when the stream stops |
| The result card | `RESULT_SPILL_FORECAST` ("It may rise over the top.") when the forecast spill is 5 g or more (below) |

**The result card's lines** (settled; game-copy §7.4 proposed it, narrative OD-N10). The card keeps §25.9's cap of 3 copy lines, each wrapping to 2. In order:

| # | Line | When |
|---|---|---|
| 1 | The body: `FORECAST_LINE`, or `FEED_FIT_FRIDGE` in the fridge, or `FEED_EXPECT_DRY` for a crumb | Always |
| 2 | `RESULT_SPILL_FORECAST` | **Only when the forecast spill is at least 5 g** (`SPILL_LINE_G`): the grams in the jar after the feed less `BRIM_G` ÷ the taller of the forecast's two peak rises (`peak_rise_max`, game-copy §7.4). It's the same 5 g line as the `rose_over_top` event and the journal, so the card never forecasts a spill that the toast and the journal then keep quiet about. Under 5 g there's only the smear |
| 3 | `FEED_COMPARE_*` | As §25.9 |
| 4 | One `FEED_EXPECT_*` | As §25.9 |

- **The spill line takes the first extra line,** because it's the only line about the jar itself. When lines 2, 3 and 4 would all show, **the timing comparison drops first**, so the card reads the forecast, the spill, then what to expect. The starter's reaction line still shows only when an extra slot is free.
- **No forecast, no spill line (OD-N10, confirmed).** Where the body isn't a forecast (`FEED_FIT_FRIDGE` in the fridge, `FEED_EXPECT_DRY` for a crumb), the card has no forecast peak to read, so it shows no spill line. A crumb can't rise. A fridge jar that still spills gets the toast and the journal line below, the same as any spill between actions. A spill line there would need a second forecast just for it, and the card would claim more than it knows.
- "May" is the forecast's own uncertainty. No line suggests moving the jar or pouring some out to stop it (game-copy §7.4).
- Where it's built: `_present_feed_result()` in `ui_root.gd`, T3b's from wave 2. T1 supplies the forecast's taller peak rise.

**If it runs over** (the sim, spec §23, gd §17.4): the starter caps at brim ÷ rise as it rises, and what spills is gone. The player sees:
- a smear down the outside of the jar (art, P1 in D-128: it ships if art's budget allows). The next action wipes it.
- the `rose_over_top` toast (below), once between two actions, at 5 g or more
- in the return summary, `EVENT_ROSE_OVER_TOP_AWAY` at "other info" priority (events-catalog §5)
- a journal line at the next commit or discard, just before that action's own entry: `JOURNAL_LOG_SPILL` ("About {grams} g ran down the jar.", rounded to 10 g) or `_LITTLE` (5 g to under 10 g), opening to the wipe-up body `JOURNAL_LOG_SPILL_BODY`

Allowed words: "over the top", "ran down the jar", "wipe". Never "exploded", "burst", "popped the lid" or "cracked", and never a hint to scoop it back. The spill lint holds them out.

**The `rose_over_top` toast** (settled; narrative OD-N8 and OD-N9). `EVENT_ROSE_OVER_TOP_TOAST`, an `info` toast as §12, with these rules:

| Rule | Spec |
|---|---|
| A tap only dismisses it (OD-N8, confirmed) | Its journal line doesn't exist yet: it's written at the next action, from the final grams. So the toast has **no › chevron**, and a tap or a swipe up dismisses it. Its `accessibility_name` is its text. It never opens an empty journal |
| When it fires | A brim-full feed spills from its first step, so the toast comes about 3 minutes after the feed (V38 case 1). A smaller feed fires hours later, near its peak |
| Over the result card (OD-N9) | **It shows at once while the card is up, and doesn't wait for the card to close.** The toast takes its own slot under the top tag, and the card stays above the dock, so the two never overlap. That's §12's rule that a toast may show while a card is up. The card leaves after 8 s, so 3 minutes later it's only still up when "Keep messages on screen" is on. Then the card stays until a tap, so a toast waiting behind it could show long after the spill it reports, while the smear has been on the glass all along |
| Touch | A tap on the toast dismisses only the toast, because a touch belongs to what it started on (§6). The card keeps its own dismiss rules |
| An action comes first | Events wait while the counter is open (§25.9). If a feed, an adjust or a discard commits before the toast shows, the toast is dropped, not shown late: that action has just wiped the smear and written the spill's journal line |
| Caps | §12's: at most 4 live toasts a day, the rest logged only. A capped spill still gets its journal line at the next action |

### 26.10 Pour streams, bubbles and the bag names

**Pour streams (art-director builds them).** What UX needs from them:
- Water reads as a liquid: a curved, clear stream with highlights and a small ripple where it lands. Flour reads as powder: a soft falling column with a puff where it lands. Neither is a flat line.
- The stream's thickness follows the shown g/s, so the ramp and the ease at the brim are visible (§26.9). The sound already follows it (§25.16).
- It must hold up at the counter view and in the stir view.
- Reduce motion: the stream still shows, since it's the information, but with no splash or puff particles.

**Bubbles up close (art-director, with the scientist's reference in `sourdough-science.md` §14).** UX needs them to look round, with depth and highlights, at the held jar's 3× zoom (§23.3), the deepest view in the game. They still come only from `VisualMapper` (rule 2): zoom shows the same signs bigger, never extra ones.

**The bag names (`b_feed.png`).** The user couldn't tell the bags apart. Shapes and prints differ (art §24.6.3), but that isn't enough. So:

| Part | Spec |
|---|---|
| Name tags | A tag on each bag and on the jug: the bag's 18 pt icon (`bag_*`, `counter_water`) and its name (`FLOUR_*`, `COUNTER_BTN_WATER`), Figtree bold 16, on a surface plate 30 tall with a 1.5 pt outline. Screen-space, anchored to each prop's top |
| Placement | Above the prop, or below it when that would cover another prop (bread flour sits behind the jug in today's layout). Tags never overlap each other or the live plate |
| Who builds it, and from what | T3b, in `src/ui/feed/**`, in wave 2 (architecture §18.11). Each tag is placed from **`WorldView.prop_rect(id)`**, the seam 6D's pour tag (`PropTag`) already uses: `ui_root.gd` hands the counter that `Callable`, keyed by the prop ids of art's 6D props contract (the ids `feed_tapped` sends). No new contract and no Bus signal (architecture §18.8) |
| When | They show whenever the controls show (§25.5): on entry, and after any tap. They hide with the controls while you work by hand, so they never cover a pour |
| Touch | A tag is not a button. A touch on it passes to its prop. While a bag or the jug is held, 6D's pour tag (`COUNTER_TAG_*`, like "Water +40 g") already names it beside the pour, so the name never disappears when it matters. That covers art-p8's "name chip when held" with no new element |
| In 3D too | A bonus, never the main way to read a bag. art measured a printed word at only 4 to 6 pt cap height on the SE's counter view, and 9 pt would need a cap wider than the whole wheat bag (art-p8, 7565d31). So the screen-space tags carry the names, and the icon and bag shape do the at-a-glance work. A word printed in 3D reads on larger phones and when zoomed. It must come from `tr()` (rule 3), so a Label3D, never text baked into a texture. Those 5 Label3D words are the first thing dropped if the feed's draw calls are tight (architecture §18.8) |

### 26.11 Copy slots

The words are narrative's, merged: game-copy §3.2 (Settings rows), §3.9 (sharing and the card), §3.10 (start over), §7.4 (the counter notes and the result card), §11 (the spill's journal lines) and §15.1 (the reminder), events-catalog §4.12 (`rose_over_top`) and narrative §9.3 (`MEMORIAL_CAUSE_RETIRED`). This table keeps only the slots and their limits, so no text here can drift from the catalog. Limits are characters with spaces, computed as §18 (360 pt wide, 0.47 em per character plus 10% slack, at 150% text). Where narrative set a tighter Max than the design round, narrative's applies, and that's the one shown.

| Keys | Slot | Max |
|---|---|---|
| `SHARE_A11Y` | Share button name | 20 |
| `SHARE_TITLE` | Preview sheet title, {name} up to 16 | 28 |
| `SHARE_BTN` | Preview primary button | 16 |
| `SHARE_DONE_TOAST` | Toast after `completed` (§26.4, step 3a) | 40 |
| `SHARE_FAILED` | Preview error line above the button (§26.4, steps 3c and 3d) | 60 |
| `SHARE_REASON_MOLD` | Toast, share locked while `moldy`. Must say "discard" | 60 |
| `SHARE_NOTE_HONEST` | Note under the honest card | 60 |
| `CARD_SINCE` | Card line, after the stage word | 20 |
| `CARD_STAGE_YOUNG`, `_STEADY`, `_MATURE` | Card line. `seasoned` shows `_MATURE` (game-copy §3.9.2's table) | 10 |
| `CARD_DAY_BADGE` | Card sticker label, rendered in capitals (§26.4.1) | 4 |
| `CARD_RIBBON_7`, `_30`, `_100`, `_365` | Card ribbon on round days | 12 |
| `CARD_STAT_LAST_FEED` | Card tile label | 12 |
| `FLOUR_SHORT_*` (4 flours and `_BLEND`) | Card tile value after the ratio | 6 |
| `CARD_WORDMARK` | Card wordmark | 12 |
| `SETTINGS_SHARE_REMINDER`, `SETTINGS_SHARE_TIME` | Settings rows; the time row's title is also the picker's header | 24 |
| `SETTINGS_TEXT_SIZE_NOTE` | Settings note under group 3, with the "Aa" icon | 70 |
| `SETTINGS_START_OVER` | Settings row | 24 |
| `SHARE_OFFER_TITLE` | Offer card title | 26 |
| `SHARE_OFFER_BODY` | Offer card body, with `{time}` and `{name}` | 120 |
| `SHARE_OFFER_YES`, `_NO` | Offer card buttons | 18 |
| `SHARE_OFFER_ON`, `_OFF` | Offer card body after iOS's dialog | 60 |
| `NOTIF_SHARE_TITLE` | The nudge's title | 30 |
| `NOTIF_SHARE_BODY_PLAIN`, `_AT_PEAK`, `_ROUND_DAY` | The nudge's body, by variant (§26.5) | 90 |
| `START_OVER_TITLE` | Confirm page title | 32 |
| `START_OVER_BODY` | Confirm page body, also the start-over story (§26.7). Text in game-copy §3.10 | 160 |
| `START_OVER_KEEP_HEAD`, `_FRESH_HEAD` | List headings | 24 |
| `START_OVER_KEEP_1` to `_3`, `_FRESH_1` and `_2` | List items | 48 |
| `START_OVER_ERASE_HINT` | Pointer line to Erase all data | 60 |
| `START_OVER_YES`, `START_OVER_NO` | Buttons | 24 |
| `MEMORIAL_CAUSE_RETIRED` | Memorial cause line (narrative §9.3) | 120 |
| `COUNTER_NOTE_FULL` (reworded) | Live plate note at the brim | 40 |
| `COUNTER_NOTE_ROOM`, `_TAP` | Live plate note above 258.8 g, and its tap line (2 lines at 307 pt) | 34, 86 |
| `RESULT_SPILL_FORECAST` | Result card line (§26.9) | 40 |
| `EVENT_ROSE_OVER_TOP_TOAST`, `_AWAY` | The spill toast, and its return summary row | 60, 44 |
| `JOURNAL_LOG_SPILL`, `_LITTLE`, `_BODY` | The spill's journal line, written at the next action, and its body | 60, 60, 200 |

- **Unchanged:** `ERASE_ITEM_SETTINGS`. The design round asked for a rewrite, but the line never named text size, and "your settings" already covers the share reminder (game-copy §3.4).
- **Not added:** `CARD_DAY_TOGETHER` (direction C's label) and `CARD_STAGE_SEASONED` (removed: the card never says "Seasoned").
- **Retire after T3a's U2:** `SETTINGS_TEXT_SIZE`, `_STANDARD`, `_LARGE`, `_LARGEST`, once a grep of `src/`, `tests/` and `tools/` finds no reader (narrative, game-copy §3.2).

### 26.12 The user's choices (D-128)

| # | Choice | Options in the round | Chosen |
|---|---|---|---|
| 1 | The look | A, B or C, or B's colors and components on A's layout | **B as mocked**, "Cobalt Morning" |
| 2 | Where share lives | Top plate beside ⚙ only, or also in the journal | **Top plate only**, plus the notification. No journal entry |
| 3 | The reminder | "At most daily" with skips and a 7-day pause after 3 ignored, or strictly every day | **At most daily** |
| 4 | Start over | One confirm (journal and memorials kept), or two confirms like Erase | **One confirm** |
| 5 | The turn | The jar spins on the counter (camera fixed), or the camera keeps orbiting ±70° | **The jar spins** |

### 26.13 What Phase 8 changes elsewhere in this doc (adopted, D-128)

The sections below aren't rewritten. This section wins where they differ, and each builds as the wave in architecture §18.10 and §18.11 lands.

| Section | Change |
|---|---|
| §2, §4 | B's tag, strip and dock replace the HUD plate and the action bar. Jar regions as §26.3 (U4 and U5, built) |
| §3 Screen map | New: the share preview (fit sheet), the reminder time sub-page, the start-over confirm page |
| §5 | Feed moves to the dock's center (zone E for both hands) |
| §6 | The orbit yaw row becomes the jar turn (§26.8) |
| §12 | The `rose_over_top` toast has no › chevron, and a tap only dismisses it. It shows while a card is up, and drops if an action commits first (§26.9) |
| §14.5 | Later restarts and start over both give a friend's starter, freshly fed, at its peak (the `restart` preset, 150 g), never "a spoonful" (game-copy §3.10). A start over ends on the new name's toast (§26.7) |
| §14.3, §18, §21.1 | The text size row and its three keys retire. Sizes come from the iPhone (§26.6) |
| §16, §16.1, §17 | B's palette, type and components (§26.2, §26.2.1) replace today's, in U0 to U3 |
| §21.1 | The new Settings order (§26.6) and the time picker sub-page (§26.5) |
| §22.1 | At 100% on phones where they fit, B's three chips replace the line, all three or none (§26.3). The ladder itself is unchanged; §26.3.1 (b) proposes Option B |
| §25.3 | "No words on any bag" is reversed: name tags (§26.10) |
| §25.6, §25.14 | No emphasis swap: the lid button is always Primary, "Do it for me" always Secondary (D-133, done in place) |
| §25.8 | The 200 g limit becomes the brim, and the ramp gains 60 g/s (§26.9) |
| §25.9, §18 | The result card's extra lines: the spill forecast first, then the timing comparison drops first (§26.9) |
| vision.md (the director's) | Done: it records the dock's screen order, Smell, Inspect, Feed, Place, Journal (D-128) |

### 26.14 Decisions

Every row from the design round is settled. The calls ux settled in the wave 1 docs pass are at the end.

| Item | Settled | Where |
|---|---|---|
| The on-screen action order under B | Smell, Inspect, Feed (raised, center), Place, Journal on screen. The canonical ids and their order stay, with no gameplay meaning | vision.md, D-128 |
| The memorial cause `retired` | Added as a new id | D-128 (P8-OD-1), architecture §18.6 |
| Short flour words for the card | `FLOUR_SHORT_*`, written | game-copy §3.9.2 |
| The wordmark on the card | Its own key, `CARD_WORDMARK`, "Sourdough" until a store name is set | D-128, game-copy §3.9.2 |
| The round-day ribbon | `CARD_RIBBON_7`, `_30`, `_100`, `_365`, card only, never on the honest card | game-copy §3.9.2, §26.4.1 |
| A text line with the shared image | No: the image goes alone, with no caption and no link | D-128 (P8-OD-6) |
| A share entry in the journal | None | D-128 |
| The clock in the time picker | `Keys.format_time()`, 12-hour, like every other time. No plugin read. A game-wide 24-hour option goes to the roadmap's Later list | P8-OD-9, architecture §18.3, §26.5 |
| New icons: `ui_share`, `info_thermo`, `info_calendar`, `info_weight`, `ui_bell`, `ui_textsize` | art draws them in wave 1, in the game's 24 pt stroke style. The drafts in `docs/mockups/p8/icons/` are only a starting point | art, wave 1 |
| C's light tone variants | Moot: B was chosen | D-128 |
| The card's jar | The live state only, in art's fixed card rig. The mockups' `at_peak` was a sample | P8-OD-8, §26.4.1 |
| The empty jar's Share button | Hidden | P8-OD-10, §26.4 |
| The reminder on a day the card would be honest | Skipped (narrative OD-N7) | the director, §26.5 |
| A round day's nudge | Its own body line, `NOTIF_SHARE_BODY_ROUND_DAY`, ahead of `_AT_PEAK` (narrative OD-N6) | the director, §26.5 |
| The Settings toggle and the offer | Changing the toggle sets `share_offer_seen` | architecture §18.3, §26.5 |
| `rose_over_top`'s toast: what a tap does (narrative OD-N8) | Dismisses only. No chevron | ux, §26.9 |
| `rose_over_top`'s toast over the result card (narrative OD-N9) | Shows at once, in its own slot, and doesn't wait | ux, §26.9 |
| The result card's spill line | First extra line, only at a forecast spill of 5 g or more. With 3 extras, the timing comparison drops first | ux, §26.9 |
| A spill line with no forecast (narrative OD-N10) | None in the fridge or for a crumb. The toast and the journal tell the spill | ux, §26.9 |
| `SHARE_FAILED` | The preview's error line when the hand-off fails or no picture comes within 5 s. Share retries | ux, §26.4 |
| `SHARE_DONE_TOAST` | "Done.", because iOS returns `completed` for Save Image and Copy too | game-copy §3.9.1, §26.4 |
| The Day badge | The catalog says "Day". The sticker renders it in capitals with its Label's `uppercase` flag | ux, §26.4.1 |
| The time picker's grid | 3 across at 100% and 125%, 2 across at 150%. The ✓ is a corner badge | ux, §26.5 |
| B's `disabled` (#7E8AA0) and `select` (cobalt) roles | Confirmed, with conditions | ux, §26.2.1 |
| B's shadow alpha | 0.18, judged on the 03:15 matrix captures (T3a's 0.26 captures weren't on disk) | ux, §26.2.1 (docs pass) |
| B's type sizes, faces, sticker press and radii as built | Recorded: `NAME` 27/30/33, `SHEET_TITLE` 24/28/32, Fraunces Black for the name and titles, an instant 3 pt press, still twins under reduce motion, radii 22/36/22/24, no letter spacing | D-133, §26.2.1 |
| The counter's emphasis | The lid button Primary, "Do it for me" Secondary, no swap | D-133, §25.6 |
| U5's chips | All three or none, at 100% only; else 6A's line with §22.1's ladder | ruling A (QA-P8-11), §26.3 |
| The share reminder toggle | On only when nudges are planned: intent on, the offer answered, iOS allowed | the coordinator's final ruling, §26.5 |
| The offer card | Needs an answer; skipped when iOS can't say yes; never in the run that showed the warning alert's offer | T3b, §26.5 |

**Still open:**

| Item | Owner | When |
|---|---|---|
| (a) Chips while trending: the trend icon only, so the chips stay through a place change (§26.3.1) | ux proposes; the user decides; T3a, QA | For the user's review after the iPhone session |
| (b) Option B: the place drops before the weight (§26.3.1). Needs narrative's `INFO_LINE_NO_PLACE` | ux proposes; the user decides; narrative, T3a, QA | For the user's review after the iPhone session |
| Feed on the SE: in the dock it's a plain slot, so B's butter emphasis is gone on the smallest phone. ux proposes a butter disc with the ink edge behind Feed's icon, inside its slot, with no rise (no change to the region; art and T3a size it to the 72 pt dock and its label) | ux proposes; art and T3a | After the iPhone session |
| Settings' inset groups (§26.2.2): built as dividers | ux, T3b | A later phase, if the user wants them |
| The share toggle's final rule (§26.5) | Closed, built as written (T3b, 1a8cd4c) | Done |

## Sources

- Hoober, S. "How Do Users Really Hold Mobile Devices?" UXmatters, 2013. https://uxmatters.com/mt/archives/2013/02/how-do-users-really-hold-mobile-devices.php
- iPhone screen sizes and safe areas: https://useyourloaf.com/blog/iphone-17-screen-sizes/ and Apple, iPhone 17 Pro tech specs: https://www.apple.com/iphone-17-pro/specs/
- iOS 27 device support (iPhone 11 and later, SE 2nd gen and later): https://appleinsider.com/articles/26/06/08/ios-27-keeps-iphone-11-and-newer-compatibility
- iPhone 17e keeps a notch: https://www.macrumors.com/roundup/iPhone-17e/
- Godot `Input.vibrate_handheld` amplitude: https://docs.godotengine.org/en/4.3/classes/class_input.html
- Godot safe area on Android, community reports: https://forum.godotengine.org/t/android-edge-to-edge-feature-does-what-exactly/123675
- WCAG 2.2, contrast (1.4.3, 1.4.11) and target size: https://www.w3.org/TR/WCAG22/
- Local measurements: CoreText glyph widths and WCAG contrast math, scripts in the ux-designer scratchpad (not committed).
