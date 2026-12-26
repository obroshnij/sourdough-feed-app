# Roadmap

Owner: director. Phases 2 to 7, built from [`mvp-scope.md`](mvp-scope.md), [`architecture.md`](architecture.md) §14 and [`test-plan.md`](test-plan.md). Each phase works on its own branch, and merging waits for the user's review (D-014).

## How every phase runs

- **Ownership:** only the owner writes a file (architecture §14, D-032). Code tracks work in separate git worktrees and rebase onto contract commits from T1.
- **Tracks:**
  - **T1** sim and core, also the owner of `project.godot`, the autoloads and the public API
  - **T2** view and shaders
  - **T3** UI
  - **QA**: `tests/` except each track's own unit tests
  - **Narrative**: `tools/i18n/` and the generated `en.csv`
  - **Art**: `art/` and `assets/3d/`
- **Done means tested:** a feature is done when its tests pass headless, `tests/run.sh` (which imports first) is green, and the matching acceptance rows pass. Nobody reports "works" without the command and its output.
- **Decisions** go into [`decisions.md`](decisions.md). The director settles disagreements.

## Before Phase 2 starts: needs the user's OK

| Download | Size | Why | Needed by |
|---|---|---|---|
| Godot 4.7.2 export templates (`.tpz` from the official Godot release on GitHub, checked against SHA512-SUMS) | 1,281 MB | Any iOS simulator or Android build, the shader baker, release checks | Phase 2 day-1 dry run |
| Figtree font (SIL OFL, from the Google Fonts repository) | under 1 MB | UI text (D-029) | Phase 2, T3 |
| Fraunces font (SIL OFL, from the Google Fonts repository) | under 1 MB | Starter name and journal titles, if it measures narrow enough | Phase 2, T3 |
| Android SDK platform 36, build-tools 36.1.0, cmdline-tools, NDK | a few GB | Gradle builds and the notification plugin. Prebuilt APK exports don't need them. | Phase 4 (notifications), Phase 5 |

## Phase 2: Foundation (branch `phase-2-foundation`)

**Goal:** a running Godot project with the real sim, clock, saves and the jar on screen, and green tests.

1. **Contracts commit (T1, alone):**
   - `project.godot`: portrait, stretch, the Mobile renderer, typing warnings as errors, translations.
   - The two autoloads, `Bus` and `Session`.
   - Every `class_name` from `data-models.md`, with real fields and stub methods.
   - The `GameSession` API, with stubs that load fixtures.
   - The generated `en.csv` and the three empty `pending_*.csv` files.
   - `main.tscn` instancing empty `world.tscn` and `ui_root.tscn`.

   QA lands `tests/run.sh`, the runner with its `Logger`, the runner self-tests and LINT-01 in the same window.
2. **Parallel worktrees:**
   - **T1:**
     - the sim in GDScript, matching the scientist's reference script (test vectors V1 to V20 within the spec's tolerances)
     - `time_policy`, the clock seams, `SaveStore` and its codec, catch-up and `StarterPresets`
     - the event engine with no rules yet
   - **T2:**
     - the jar scene from `assets/3d/jar_v0.glb`
     - glass Tiers A and B, lifted from the spike
     - orbit and pinch
     - the quality-tier switch (a material swap)
     - a `VisualParams` scrubber scene
     - **first priority, the starter look (D-037):** take the art director's masks, add fake translucency and a glossy dome, and fix the Compatibility tonemap. The spike's starter reads as "Swiss cheese" and is not yet at the bar.
   - **T3:**
     - the Theme (palette with its night variant, Figtree)
     - the component inventory from ux-design
     - the HUD shell with the status pill and bottom bar, driven by fixture saves
   - **QA:** golden, property, save and clock suites, filled in as T1 lands.
   - **Narrative:**
     - move the copy checker and the `en.csv` build into `tools/i18n/`
     - add the "away more than 14 days" summary line (D-024)
   - **Art:**
     - **first**, a starter reference board plus bubble and streak masks for T2 (D-037), and sign-off on Godot captures against the Blender previews
     - the 42 icon files (D-034)
     - the kitchen set beyond the placeholder backdrop
     - a lighting pass against Godot screenshots
3. **Toolchain dry run (day 1 after templates):**
   - Export to the iPhone 17 Pro simulator (Compatibility only) and the Android emulator (prebuilt APK).
   - Time cold start with the shader baker (export without `--headless`).

**Exit criteria:**
- `tests/run.sh` is green.
- The sim's test vectors pass.
- The jar renders every state preset on the Mac in both renderers and on the iOS simulator.
- The art director signs off the starter look against the Blender previews, and you see the captures.
- Save, load and catch-up are proven by tests.
- No file was written by two tracks.

## Phase 3: Vertical slice (branch `phase-3-slice`)

**Goal:** the 12 items in `mvp-scope.md`, with AC-01 to AC-12 passing.

- **T1:**
  - actions through `Session.apply()`
  - the 6 slice events and `mold_found`
  - the return summary and the journal model
  - the new-game start and naming
  - the debug time scale
- **T2:**
  - live `VisualParams` easing
  - state transitions, idle breathing, bubble pops (MultiMesh)
  - smell wisps, camera moves for inspection and the mold close-up
  - the time-lapse playback
- **T3:**
  - the feed sheet with the schedule question, discard in grams and the mix
  - the environment sheet (places)
  - the smell moment and card
  - inspection chips
  - event toasts, cards and sheets
  - the away summary, the minimal journal and naming
- **QA:** integration tests, UI scripts, the manual checklists, and reference screenshots against `art/previews/`.

**Exit:** every acceptance row passes, and the user plays a build on the simulator.

## Phase 4: Polish and the rest of the MVP

- Guided onboarding with the sped-up demo and the skip path.
- The P1 content from `mvp-scope.md`.
- The "warning signs" notification behind the `Notifier` wrapper (D-007, D-025).
- Audio, the iOS haptics plugin, VFX and transitions.
- Battery work: a lower frame cap when idle, and low-processor mode where it fits.
- ~~The upgrade to Godot 4.8 stable, then a screen-reader pass with VoiceOver and TalkBack.~~ Dropped for now (D-055): we stay on Godot 4.7.2 and skip screen readers. iOS first (D-054), with device builds on the user's iPhone (D-058).
- The richer journal (P1): data in T1, UI in T3 (D-059, QA's OD-32).

## Phase 5: Mobile validation

- iOS and Android builds across the device matrix: iPhone SE (3rd gen), 17e, 17 Pro and 17 Pro Max simulators, plus Android emulator sizes.
- Offline and airplane mode, a killed app mid-save, and clock changes on device.
- Battery and thermals over a 15-minute session. These need a real phone; until there is one, the numbers stay labeled as estimates (D-004).
- Store readiness: icons, a privacy statement (no data collected), age rating.

## Phase 6: Hands-on starter care (branch `phase-6-hands-on`, D-085)

The user's list, after playing Phase 5 on the iPhone. iOS only, free provisioning. Three milestones, each ending with the full gate on a fresh clone and a build on the user's iPhone.

### 6A "Always know" (built first)

- **The info line (D-086):** the temperature where the jar is (with the place's name), the starter's age in days, and its weight in grams, always on the main screen. One quiet line, no panel, never color alone.
- **Feeding is always now (D-087):** the "When will you check next?" question and its three tiles go. The sheet asks how much to feed, in grams, and the forecast stays as the result. Onboarding B7 changes with it.
- **Owners:** game-designer (the amounts), ux-designer (the line and the sheet), narrative-designer (copy), T1 (snapshot fields and the feed amounts in `Session`), T3 (HUD and feed sheet), QA (rows and tests).
- **Done when:** the acceptance rows pass, the line fits all 4 iPhone sizes at 100, 125 and 150% text (the layout matrix), and the user sees it on the phone.

### 6B "Hold the jar"

- **Lift, turn and zoom (D-088, D-089):** today's view and orbit stay as they are. A double tap on the jar lifts it off the counter; while held, a drag turns it all the way around and a pinch zooms in on any part of it. A double tap puts it back. The jar turns, not the camera, so the kitchen wall still covers the view.
- **The screw lid:** unscrew it with a twist, set it down, screw it back on. Smell and inspect-surface use the open lid instead of lifting it on their own.
- **Owners:** game-designer and ux-designer (gestures and feel), tech-architect (jar handling and input routing), art-director (the screw lid and close-up detail), sourdough-scientist (what a screwed lid means for the starter), sound-designer (thread and lid sounds), T2 (view), T3 (UI hand-offs), T1 (any `Bus` or `Session` additions), QA.
- **Done when:** every gesture has a button alternative, the close-up holds up at full zoom on the iPhone, and frame times stay within the Phase 5 numbers on the device.

### 6C "Feed by hand"

- **The whole feed by hand (D-088):** open the lid, deal with hooch, discard down to what you keep, weigh flour and water on a kitchen scale, add them, stir, slide the band to the level, close the lid. The sim gets the measured grams once, when the lid closes.
- **Help, never failure:** a suggested amount on the scale, a one-tap "do it for me" on every step, sane bounds from the scientist, and a quick way to feed like last time.
- **Owners:** everyone. New art (scale, flour containers, water jug, discard bowl), new sounds (pours, scale, stirring), a new onboarding feed step, and a save rule for a feed cut short.
- **Done when:** a whole feed works by hand and by assists, the sim result matches the measured grams, a feed cut short applies nothing, and the user feeds by hand on the iPhone.

### 6D "Free feeding" (D-115, replaces 6C's guided flow)

- **Straight to the counter:** Feed opens the counter with the jar on the scale. There is nothing to pick first. "Do it for me" repeats the last feed (Light the first time).
- **Any order, any proportion:** with the lid off, pour out starter, add flour or water, and stir in any order, as often as you like. Twisting the lid on finishes the feed. A small hint can suggest the usual next move, and nothing waits for it.
- **Mix flours:** switch bags any time and pour some of each. The sim gets every flour's grams.
- **Only physical limits:** the jar can't overfill (about 200 g fits), and a thin scrape of starter always stays. Inside that, any ratio is allowed, and the starter behaves the way that ratio would in real life.
- **Manual or buttons, never both:** the buttons and controls hide when the player starts doing something by hand, and a tap brings them back.
- **Live proportions, not targets:** a line shows starter : flour : water and the hydration as they change, with a soft note on the usual range.
- **Polish:** smooth motion at the full frame rate through the whole feed, and a round spoon.
- **Owners:** ux-designer (lead: the counter, the controls rule, the live line), game-designer (the usual range, "Do it for me", the journal line), sourdough-scientist (the sim for any ratio, blends, the scrape, the jar's capacity), tech-architect (the free-order draft, ADR-018 updated), art-director (the spoon, a bag per flour), narrative-designer (copy), sound-designer (if a new sound is needed), T1, T2, T3, QA.
- **Done when:** a feed in any order and any proportion inside the jar works by hand and by buttons, the sim result matches the measured grams, nothing stops the player except the jar's capacity, the scrape and mold, the feed holds the PERF-6C bar on the iPhone, and the user feeds freely on the iPhone.

## Phase 7: Polish and fixes (branch `phase-7-polish`, D-125, D-126)

The user's pick after 6D: no new features. The scope is QA's backlog of open items (QA's report of 2026-12-22, recorded in `test-plan.md`). No S0 to S2 finding is open. iOS only, free provisioning. Two waves: fixes on the Mac first, then one iPhone session with the user.

### Wave 1: fixes on the Mac

- **The pause when a feed is saved (QA-P6-57, P1):** the commit frame read 108.3 ms on the iPhone. QA's Mac timing puts most of it in `Forecast.reference_at_peak_s()`, which `PlayerHistory.record_action()` runs inside `Session.apply()`; a crumb never peaks, so it runs all 2,880 steps. T1 moves that run off the commit frame for every feed, and the journal and forecast come out the same (DIFF-01, V1 to V37 and the golden traces unchanged, the scientist confirms). T2 times the staged cut's readback and upload, and avoids a synchronous readback if it costs more than a frame. T2 also adds the Feed tap's frame to the `[feed]` line (QA-P6-58). Goal: under 50 ms on the phone, both for a staged crumb and for a normal feed.
- **Gate time (OD-57, P1):** the test run took 926.8 s at the 6C exit against a 1200 s limit, and 6D added 134 tests. QA profiles the slowest tests and brings the run well under the limit, aiming for 600 s. Raising the limit is the fallback, not the plan.
- **Release export check (AC-35.5, P2, a P0 before any release build):** a macOS release pack run with every dev flag (`--max-fps`, `--qa-hand-feed`, `--ignore-focus-loss` and the rest) shown to do nothing. QA with T1. The license lint also covers the baked pack (D-084).
- **Device timing lines (P2):** T1 prints catch-up, the background forecast and the save write on the device, so the phone session can read them.
- **Small fixes (P2):** sheets that don't scroll end 26 pt from the right edge instead of 20, and a sliding sheet can be 1 pt short for a frame (T3, D-080). Art reviews the consistency spoon's look. QA looks for the asset behind Godot's first-import crash, retires or fixes the headless `layout_capture` tool, and closes the decided ODs still shown open in the test plan. ux updates §25.12 to PERF-6D's bar and the alert row's status.

### Wave 2: one iPhone session with the user

One build, one sitting, the phone set not to lock:
- a normal feed at 120 with taps and a drag (EC-73), then home after it
- the dry crumb again: the commit frame after the fix, then home after a relaunch (PERF-6D point 7)
- a jar turn as the props leave (EC-74)
- one feed in Low Power Mode (EC-72)
- lift, turn and zoom at 120 with `--max-fps=120`, held at 3× while turning (D-124's open call, PERF-6B)
- the stir's feel (`STIR_G_PER_CIRCLE` is still a 40 g placeholder, D-116)
- optional, if the user has the time: 15 minutes of play for battery and heat (OD-52)

The kill mid-save on the phone stays skipped (the user's call, OD-54).

### Done when

The full gate is green under `--strict` on a fresh clone, with the test time well under the limit. The layout matrix passes on the SE 3 and the 17 Pro Max, and `perf_6d_mac.sh` and the crumb look check pass. On the iPhone, the commit frame is under 50 ms for both feeds, and the user's session passes.

### Not in Phase 7

- **Android (D-054):** the SDK, NDK and emulators, 90 Hz screens (OD-66), the 56 dp floor, split screen, the Compatibility-renderer look rows and the adaptive icon.
- **Store submission:** the seller name, the privacy and support URLs, age rating, the app name and price, the icon review and its variants, release signing.
- **Features**, under the polish-only rule: dew-point fog on a jar from the fridge (D-094) and a °F setting (D-086).
- **Still waiting on the user, not blocking:** the kitchen wall's shape (D-049).

## Phase 8: Share and refresh (branch `phase-8-share-refresh`, D-128)

The user's list of 2026-12-22, with their answers and the team calls they accepted. The design round is merged:
- ux §26 and `docs/mockups/p8/`
- art §25
- game-design §12, mechanics §17, progression §9
- architecture §18, data-models §11, ADR-021 to ADR-027
- spec §23 (v1.4)

iOS only (D-054). No screen-reader work (D-055). The look is direction B, "Cobalt Morning".

### What it delivers

| The user asked | What we build | Owners |
|---|---|---|
| Share the starter's state and age, and be able to share at any time | A Share button beside Settings opens a preview of the card. The card is 1080 × 1350: the game's jar, "Day N", the name and since-date, the status icon and word, and three tiles (Best rise, Last feed, Lives in). It goes to the iOS share sheet, with Save Image. A starter with warning signs gets an honest card. Sharing is locked while the starter is moldy or the jar is empty | T1 (plugin, card data), T3b (preview), art and ux (card look), narrative (copy) |
| A daily reminder to share, which can be turned off | `share_nudge`: at most once a day, at a time the player picks (08:00 to 21:30, default 18:00). It skips bad days, the fridge, a recent share, and days when the warning alert is due. It pauses for 7 days after 3 ignored reminders. It starts only after the player has seen the offer and allowed notifications. Settings has a toggle and a time row. A tap on the reminder opens the preview | T1 (planning), T3b (settings, offer) |
| Keep pouring, with no stop at 200 ml | Pouring stops only at the lip (723 ml), not at the band. A brim-full starter that rises really spills: the weight drops, health is unaffected, and the journal gets a line. A "little room to rise" note shows above about 259 g | sci (spec), T1 (`jar_g`, overflow), T2 (spill), art (brim range, smear) |
| Pours look like a line | Real streams for water and flour: opaque tube meshes bent by a shader, 2 draw calls each | art, T2 |
| Names or icons on the jars | A cream paper label with a geometry icon and the printed name on each bag and jar. Screen-space name tags carry the names, because the printed word is only 4 to 6 pt on the SE | art, T2, ux |
| The colors are pale and the app looks old | The full UI rework, direction B: cobalt tiles, navy type, yellow accents. The dock reads Smell, Inspect, Feed (raised, center), Place, Journal. It lands in slices U0 to U4 | T3a, ux, art (kitchen palette) |
| Turn the jar 360° | The jar spins freely on the table, and the camera stays fixed. The inspect spoon doesn't turn with it. The turn isn't saved | T2 |
| Bubbles look flat up close | A shader-only pocket layer: holes with shadow, a glint and a rim. Coverage comes from the rise, capped near 60%. Rule 2 holds: zoom shows the same signs bigger, never extra ones | art, T2 |
| Use the system font size | The in-app selector goes. The game follows the iOS text size: 100% up to L, 125% at xL and xxL, 150% from xxxL. The old setting is dropped quietly | T1 (plugin read), T3a |
| Discard all and start over | "Start a new starter" in Settings, with one confirm whose safe choice is "Keep {name}". The old starter gets a memorial (cause `retired`), and the player goes straight to naming. The journal, unlocks, the last-feed recipe, traits and settings are kept | T1, T3b, narrative |

### Waves (architecture §18.11)

1. **Wave 0, contracts (T1 alone).**
   - Bus signals and `SettingsStore` fields.
   - `ShareCardData`.
   - `NativeBridge` and its stand-in.
   - `BRIM_G`, `Sim.jar_g()` and `Sim.overflow_g()`.
   - `VisualParams.surface_m` and `spill_g`, and the container fill table.
   - `DiscardStarterAction.cause`.
2. **Wave 1.**
   - T1: the `SourdoughIOS` plugin built against the verified 4.7.2 source, the nudge plan, the `jar_g` readers.
   - T2: the turn and the jar split, the jar picture.
   - T3a: U0 (tokens and LINT-COLOR) and U1 (B's palette with a contrast test), plus QA's two sheet test speedups.
   - Art: the brim range, the streams, the bag icons, the kitchen palette.
   - Sci: V33 and V38 in `sim.py`, and the traces.
   - QA: LINT-NET, LINT-COLOR, the perf modes, the layout matrix's 150% run.
   - Merge order: sci, T1, T2, T3a.
3. **Wave 2.**
   - T1: the start-over action, the text size read.
   - T2: the spill, streams and close-up bubbles in the game. The starter shader's side-step fix (`TAP_SIDE`) lands here, with the goldens rebaked once.
   - T3a: U2 (type, system text size) and U3 (components).
   - T3b: the share preview and sheet, and the settings rows.
   - Merge order: T1, T2, T3a, T3b.
4. **Wave 3.**
   - T3a: U4, the HUD with the share entry.
   - T3b: the start-over flow.
   - QA's full pass.
   - Merge order: T3a, T3b, QA.

Narrative ships about 25 new keys with sharing, plus `PRIVACY_BODY_3` and the photo permission line, through the pending CSVs as usual. game-designer corrects mechanics §8: a starter can peak twice without a feed (V38's fridge case). QA checks the return summary for it.

### Done when

On the Mac:
- `tests/run.sh --strict` is green on a fresh clone.
- `sim.py vectors` passes, and `trace` matches the golden traces with `diff -rq`.
- The layout matrix passes on the SE 3 and the 17 Pro Max at 100%, and on the SE 3 at 150%.
- `perf_6d_mac.sh` passes with the new modes.

Then one iPhone session with the user:
- The plugin loads.
- The share sheet opens with the card, and Save Image shows our permission line. `completed` reads right.
- A reminder tapped on a cold start opens the preview.
- Text size follows Settings and Control Center.
- A feed with streams, and the 3× close-up, hold their frame bars.
- The `[share]` timing line is read.

### Not in Phase 8

- **A share entry in the journal:** not now (ux §26.12, choice 2).
- **A link or hashtag with the image:** the image goes alone until there's a store listing.
- **Android (D-054) and store submission:** as in Phase 7.
- **The dried smear down the glass** is P1. It ships if art's budget allows, else later.

## Phase 9: Release (branch `phase-9-release`, D-139)

The user called the game ready for release on 2026-12-26 and asked to start. iOS only (D-054), TestFlight before the App Store. No new features.

### Wave 1: nothing leaves the Mac

| Work | Owner |
|---|---|
| A release build of the iPhone app that installs on the user's phone, with version 1.0.0 and the app id outside the repo. Proof that no dev panel, dev flag or test scene is in it. The unused 32-bit shader copies, if they can go safely. A boot line for the plugin's state (QA-P8-16) | T1 |
| The 0.4 s freeze on the first Share of a launch (D-136). Log lines for the held jar's frames and the feed's draw calls (QA-P8-16) | T2 |
| The store listing rewritten for today's game, the age-rating answers corrected, and the text of the privacy policy and support pages | narrative, checked by the scientist |

### Wave 2: the release candidate

- App Store screenshots from the real game (art, ux).
- The [release checklist](../production/release-checklist.md). ~~The full gate on a fresh clone~~: skipped by the user (D-144). Filtered tests, the lints and `check_release.py` run instead.
- One short iPhone session on the release build: larger text, starting over, Copy and Cancel, the jar running over, and the first Share. Prepared from the Mac so each check takes under a minute.
- 15 minutes of play for battery and heat (OD-52).

### Wave 3: with the user's Apple account

- The Apple account is a paid individual one (D-140). The user does every sign-in. Nobody else handles the Apple ID.
- Distribution signing, the App Store Connect record, and a first TestFlight build on phones other than the 13 Pro.
- The user confirms every store answer and submits, or tells the director to. **Submitted 2026-12-26 (D-148), waiting for review.** The phone session and TestFlight were skipped before it, at the user's request.

### The user's decisions

| Decision | Needed by |
|---|---|
| ~~App name, seller name, price~~: "Sourdough Simulator", the user's own name, free (D-140) | done |
| ~~The final app id~~: `io.github.obroshnij.sourdough` (D-145) | done |
| ~~Where the privacy and support pages live~~: GitHub Pages, questions through GitHub issues (D-140), published (D-147) | done |
| ~~The age-rating answers~~: 4+, alcohol "None" (D-148) | done |
| ~~Countries~~: everywhere except Russia, Belarus, mainland China, Hong Kong and Macau (D-141) | done |
| ~~The EU trader declaration~~: not a trader (D-148) | done |

### Done when

`check_release.py` and the filtered tests pass on the merged branch (D-144), the release build passes its phone session, the listing says only what the build does, and a TestFlight build has run on at least two other iPhone models.

### Not in Phase 9

Android (D-054), new features, and the kitchen wall's shape (D-049).

## Top risks

| Risk | Mitigation |
|---|---|
| Glass and bubbles too slow on mid and low Android phones | Quality tiers from day one. Measure on a real device as soon as one is available. Until then, the Mac numbers are estimates. |
| The Compatibility look falls short (banding, no refraction blur) | Tier A is designed for Compatibility. Check the iOS simulator in Phase 2, which runs only Compatibility. |
| The GDScript sim drifts from the reference script | The numbered step order in sim spec §7, plus test vectors V1 to V20 with tolerances. |
| Save or clock bugs on devices | The quiet loader, quarantine and re-anchoring (D-024), plus the save and clock suites. Kill-mid-save tests on device in Phase 5. |
| Notification plugin upkeep | The `Notifier` wrapper and a kept copy of the plugin source (D-007). |
| The share card's capture stalls a frame on the A15 (Phase 8) | The card renders on a worker thread as a JPEG (7 ms against PNG's 155 ms on the Mac), and the iPhone session reads `[share] capture_ms`. |
| `ui_root.gd` is a hot file during the UI rework (Phase 8) | One T3 worktree edits it per wave (architecture §18.11), and T3a and T3b never share files in a wave. |
| Scope creep from P1 and P2 | `mvp-scope.md` wins. New ideas become rows in `decisions.md` before any work starts. |
