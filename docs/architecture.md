# Architecture

Owner: `tech-architect`. Status: **v1, synced to the code** on `phase-3-slice` at e94b644 (2026-11-27, D-040 to D-050). Last updated 2026-12-06 on `phase-6-hands-on`: 6A in §3.3 and §4 (the info line's updates, the fixed feed amounts, D-086, D-087, D-090 to D-092); 6B "Hold the jar" in §15 and 6C "Feed by hand" in §16 (D-088, D-089); Phase 6 file ownership in §14.4. 6B exit catch-up on 27c2436: §3.3, §9, §14.4 and §15 match what was built and decided (D-096, D-099, D-101, D-102, D-104, D-105). 6D "Free feeding" in §17 (2026-12-18, D-115, ADR-020): it replaces §16's step machine and the feed sheet, and §11's idle row has a feed exception. §17.9 records what 6D's wave 3 deleted (2026-12-19, in T1's 0135504 and 781e74e, T2's 17876bb and QA's 4945e8f). §17.7 point 4 and §11 carry D-124's feed cap (2026-12-19), with T1's calls from 122ccd3 (2026-12-21). Engine: Godot 4.7.2, typed GDScript. The call sequences the UI follows are in the top doc comment of `src/core/game_session.gd`; this doc doesn't repeat them. Phase 7's off-frame forecasts in §17.11 (D-126, D-129). Phase 8 "Share and refresh" in §18, accepted in D-128 and updated for wave 0 on `arch-p8-w0` (2026-12-22), wave 1 on `arch-p8-w1`, and the closing docs pass on `arch-p8-docs` (2026-12-23), which matches §18 to the merged code at f05dfdf.
Related: [`data-models.md`](data-models.md) (every type named here), [`technical-decisions.md`](technical-decisions.md) (why, with evidence).

Claims about Godot 4.7.2 are marked **[ran]** (verified with a headless run in a scratch project, details in `technical-decisions.md`), **[src]** (read in the 4.7.2-stable source), or **[unverified]**.

## 1. Layers and the dependency rule

```
 src/ui ──────┐            src/view
   │          │               │
   │   (signals on Bus)  ◄────┤
   ▼          ▼               ▼
 src/core  (Session, Bus, Clock, SaveStore)
   │
   ▼
 src/sim   (pure: data + functions, no engine state)
```

| Layer | Path | Holds | May use | Must never |
|---|---|---|---|---|
| sim | `src/sim/` | Starter model, derivation, `VisualMapper`, smell, inspection, events (rules, scheduler, ledger), catch-up, forecast, journal entry type | `RefCounted`, `Resource` data classes, math, a `RandomNumberGenerator` **passed in** | Touch `Node`, `SceneTree`, `Time`, `OS`, `Engine`, `Input`, `FileAccess`, `load()`/`preload()` of assets, global `randi()`/`randf()`, `tr()` |
| core | `src/core/` | `GameSession` (autoload `Session`), `Bus` autoload, `Clock`, `SaveStore`, save codec and migrations, settings store, dev tools | sim, engine APIs | Reference anything in `src/ui` or `src/view` |
| view | `src/view/` | Jar scene, starter and glass shaders, camera rig, VFX, quality tier | sim types (read only), `Session` signals and getters, `Bus` | Mutate sim state, call `Sim.*` mutators, reference `src/ui` |
| ui | `src/ui/` | Theme, HUD, sheets, overlays, away summary | `Session.apply()` and getters, sim types (read only), `Bus`, `tr()` | Mutate sim state directly, reference `src/view` |

Rules:
1. **Only `Session.apply()` mutates the game state.** UI builds an action object and hands it over.
2. **ui and view never reference each other.** They talk only through `Bus` signals (§3.3). That is what lets two tracks build them in parallel.
3. sim strings are **keys**, never text. `tr()` happens in ui.
4. Enforced by `qa-engineer`'s LINT-01, which scans `src/sim/**/*.gd` (comments stripped) for forbidden tokens and fails on any hit: `extends Node`, `Node.new`, `get_tree(`, `Time.`, `OS.`, `Engine.`, `Input.`, `DisplayServer.`, `FileAccess`, `DirAccess`, `load(`, `preload(`, `ResourceLoader`, `ResourceSaver`, global `randi(`, `randf(`, `randi_range(`, `randf_range(`, `randfn(`, `seed(`, `randomize(`, `tr(` (D-041). Methods on a passed-in RNG are allowed.

## 2. Directory layout

`src/sim/`, `src/core/` and `src/main/` list the files on `phase-3-slice`. `view/` and `ui/` are owned by T2 and T3, who keep their own layout under those roots.

```
project.godot                      shared, owner: T1 (§13, §14.2)
src/
  main/        main.tscn, main.gd        composes World + UI, sets content scale, calls Session.start(),
                                         adds DevOverlay in debug builds
  main/dev/    integrated_capture.gd/.tscn   dev only: full-game capture from a fixture (§14.1)
  sim/         state:    starter_state.gd  environment_state.gd  derived_state.gd  starter_snapshot.gd
               numbers:  sim_constants.gd  sim_catalog.gd  flour_profile.gd  location_preset.gd
                         container_profile.gd  cover_profile.gd
               actions:  game_action.gd  feed_action.gd  set_environment_action.gd  smell_action.gd
                         inspect_action.gd  rename_action.gd  ack_event_action.gd
                         discard_starter_action.gd  adopt_starter_action.gd  action_result.gd
               model:    sim.gd  sim_rates.gd  state_deriver.gd  visual_params.gd  visual_mapper.gd
                         starter_presets.gd  demo.gd  sim_fixtures.gd  local_day.gd
               readouts: smell_model.gd  smell_readout.gd  inspection.gd  inspection_readout.gd
                         forecast.gd  peak_forecast.gd  forecast_window.gd  feed_planner.gd  feed_preview.gd
                         jar_draft.gd  feed_limits.gd  feed_recipe.gd   (6D, D-115; 6A's amounts went in wave 3)
                         catch_up.gd  catch_up_result.gd  time_lapse_keyframe.gd
               records:  player_history.gd  daily_bucket.gd  journal_entry.gd  memorial.gd  dict_reader.gd
  sim/events/  sim_event.gd  event_context.gd  event_rule.gd  event_rules.gd
               event_scheduler.gd  event_ledger.gd  return_summary.gd  return_line.gd
  sim/events/rules/   T4: rule_index.gd (the registry list), rule_facts.gd (shared helpers),
                      rule_<event_id>.gd for the 8 slice rules
  core/        game_session.gd  bus.gd  clock.gd  system_clock.gd  debug_clock.gd  fake_clock.gd
               time_policy.gd  time_resolution.gd  save_store.gd  save_codec.gd  save_decoded.gd
               save_load_report.gd  save_meta.gd  save_migrations.gd  settings_store.gd
               i18n_loader.gd  keys.gd  milestones.gd  night_fade.gd
  core/dev/    dev_flags.gd  dev_overlay.gd   (PerfLog not built)
  view/        T2: world.tscn, jar, camera, shaders, VFX, time-lapse player, dev/ (scrubber, look probe)
  ui/          T3: ui_root.tscn, theme/, hud/, sheets/, components/
  i18n/        en.csv (generated)  pending_core.csv  pending_view.csv  pending_ui.csv   (*.translation git-ignored)
data/          feed_recipe.json only (6D, D-115; read by core, listed in the export include_filter). It replaced
               6A's feed_amounts.json in 6D's wave 3 (§17.9). Sim
               numbers live in SimConstants, mirroring tools/sim-reference/sim.py, and SimCatalog.builtin()
               builds the profiles in code (data-models.md §3, D-042)
assets/3d/     jar_v0.glb (art-director)
tests/         run_tests.gd  run.sh  lib/  fixtures/  scenarios/  unit/sim/  unit/core/  unit/view/  unit/ui/
spikes/        Phase 1 only, has .gdignore
```

## 3. Scene tree, autoloads, signals

### 3.1 Autoloads (exactly two)

| Order | Name | Script | class_name | Role |
|---|---|---|---|---|
| 1 | `Bus` | `src/core/bus.gd` | none | Signals only. The ui and view contract. No state. |
| 2 | `Session` | `src/core/game_session.gd` | `GameSession` | Owns the game state, the clock, the save store and `sim_rng`. The only mutator. |

- The autoload names differ from the `class_name` on purpose. A `class_name` equal to an autoload name is a conflict.
- `Clock`, `SaveStore` and the settings store are plain `RefCounted` objects that `Session` owns and receives through `setup()`. They are not autoloads, so tests construct them with fakes.
- Autoloads are added **after** a `-s` script's `_init` runs **[ran]**. Tests never use the autoload instances. They do `GameSession.new()` plus `setup(FakeClock.new(), SaveStore.new("user://test_tmp/<case>"))`.

### 3.2 Main scene tree

```
root
├─ Bus                      autoload
├─ Session                  autoload
└─ Main (Node, main.tscn)              core track
   ├─ World (Node3D, world.tscn)       view track
   │  ├─ WorldEnvironment, KeyLight, FillLight
   │  ├─ CameraRig (orbit_camera.gd) ─ Camera3D
   │  ├─ Jar (jar_v0.glb instance, jar_view.gd)
   │  └─ Vfx
   ├─ UI (CanvasLayer, layer 10, ui_root.tscn)   ui track
   │  ├─ Hud (top bar + bottom action bar)
   │  ├─ Sheets (sheet host)
   │  └─ Overlays (away summary, toasts, dialogs)
   └─ DevOverlay (CanvasLayer 100)        debug builds only, added by Main.gd (§5.2)
```

`DevOverlay` (`src/core/dev/dev_overlay.gd`, T1) is hidden by default and toggled by F3 (the `dev_overlay` action). It is never created in a release build, so a release has no node, no input and no time controls. Its labels are developer text, not tr keys. Captures are not a node: T2's scrubber has `--capture`, and `src/main/dev/integrated_capture.tscn` captures the full game.

### 3.3 Signals

`Session` (core to ui and view):

| Signal | Payload | Fired when |
|---|---|---|
| `session_ready(summary: CatchUpResult)` | catch-up result, may be empty | After launch load and catch-up. `get_return_summary()` is ready in the handler |
| `resumed(summary: CatchUpResult)` | same | After returning from background. Same |
| `state_changed(snapshot: StarterSnapshot, visuals: VisualParams)` | display-ready values | Every grid step that changes them, after every action, and once with the saved state when a worker-thread catch-up starts (§11) |
| `action_applied(result: ActionResult)` | ok or rejected with a reason key | After `apply()`, including `REASON_NOT_READY` refusals |
| `event_raised(event: SimEvent)` | one event | Once per run per event, when due (§7). `event.presentation()` says toast, card or sheet |
| `event_withdrawn(uid: int)` | uid | A raised card or sheet went stale before it was acknowledged. The UI hides it |
| `journal_appended(entry: JournalEntry)` | one entry | After the journal grows |
| `save_failed(reason_key: StringName)` | key | Save error (UI shows a calm notice). Once per run of failures |

`Bus` (ui and view, plus one core signal). Additions land in `bus.gd` by request to T1. 6B's signals are in §15.8 and 6C's in §16.6:

| Signal | Direction | Meaning |
|---|---|---|
| `sheet_opened(sheet_id: StringName)` / `sheet_closed(sheet_id)` | ui to view | Camera stops inertia, dims VFX |
| `camera_focus_requested(target: StringName)` | ui to view | `bubbles`, `surface`, `height`, `top`, `home`, `mold`. Inspection moves the camera. T3 sends `mold` when the `mold_found` sheet opens (D-023), and `camera_focus_released()` when it closes |
| `settings_changed()` | core to view and ui | Emitted by `Session.save_settings()`. Read the values from `Session.get_settings()` |
| `time_lapse_started()` / `time_lapse_finished()` | view to ui | Bracket the away time-lapse (below). `finished` fires after a natural end or a skip |
| `time_lapse_skip_requested()` | ui to view | The skip pill or a tap anywhere (`ux-design.md` §12). T2 jumps to the last keyframe, restores the live visuals and night factor, then emits `time_lapse_finished()` |
| `camera_focus_released()` | ui to view | Back to the player's orbit |
| `smell_moment_started()` / `smell_moment_finished()` | ui to view | Camera nudge, wisps |
| `feed_moment(step: StringName)` | ui to view | 6D sends only `settle`, once per applied feed (§17.1). D-083's quick feed sent these beats, in this order: `hooch` (only when the hooch step plays), `discard`, `scoop`, `pour`, `stir`, then `settle` (the band snap). Exactly one `settle` per feed (D-083, below) |
| `feed_skipped()` | ui to view | **Removed in 6D's wave 3** (T1's 781e74e, §17.9), with the quick feed. It said the player tapped Skip during the feed sequence (D-083). It was sent once, right before that feed's `settle`, never after it, and `JarAudio` used it to give that `settle` the Skip fade (below) |
| `jar_region_changed(region: Rect2)` | ui to view | The free space for the jar, in UI units (pt, since stretch is off, §13). With no sheet open it runs from the top HUD plate to the action bar. Emitted on every layout change (text size, safe areas, rotation) and whenever a sheet opens or closes. The camera frames the jar to it (`ux-design.md` §2, §3, §19.5). Phase 4: while a sheet is open the HUD plate tucks away, so the region runs from `safe top + 8` to the sheet's top edge. For feed and place T2 frames the whole jar in it (§9.1) |
| `starter_tapped(where: StringName)` | view to ui | `starter`, `glass`. A tap on the jar. A tap on the lid sends `glass` (§15.2) |
| `interaction_started()` / `interaction_ended()` | both | Drives the frame cap (§11) |

**The info line (D-086, Phase 6A).** The HUD's temperature with its trend word (D-091), the day number and the weight come from `StarterSnapshot` (`data-models.md` §8) and update through `state_changed`, with no new signal: `apply()` emits it for every accepted action (a move, a proofing-box temperature, a feed, a discard to the empty jar, "Start again"), `tick()` emits it on every 60 s grid step in the foreground (so a new day shows within 60 s of the boundary), and resume and "Erase all data" emit it too. `t1-core` tests a move, a feed, a discard to the empty jar and a day boundary crossed by `tick()`.
- **The weight during the feed sequence (ux's call).** `mass_g` changes the moment Mix applies the feed, while the jar is still playing the discard and pour beats. If the line should change with the jar, T3 holds the old weight until it sends `feed_moment(&"settle")`. That's UI timing only: the number shown is still the snapshot's.

**The away time-lapse handshake.** Nobody hands a result across the ui and view line. Both read the same `CatchUpResult` from `session_ready` or `resumed`:
- T2 starts playback by itself when `result.play_time_lapse` is true, emits `time_lapse_started`, plays `keyframes` over `time_lapse_duration_s()`, and turns 3D input off until `time_lapse_finished`.
- T3 skips the summary when `Session.is_first_run()`. Otherwise, when `play_time_lapse` is true, it hides the HUD, shows the skip pill and waits for `time_lapse_finished`, then shows the summary card and the prompt. When false, it shows the card at once.
- `play_time_lapse` is set by `Session` (`data-models.md` §8), so both sides always agree.

**The feed sequence (D-083).** 6D's wave 3 removed the quick feed's beats and its Skip, `feed_skipped()`, `JarAudio.on_feed_skip()` and `SKIP_FADE_S` included (§17.9). Only `settle` remains. The rest of this part is the D-083 record. T3 sent the beats, and T2's `FeedMoment` and `JarAudio` answered them (`art-direction.md` §8, `audio-direction.md` §5):

| Case | What the UI sends | What the jar does at `settle` |
|---|---|---|
| Normal feed | `feed_moment`: `hooch` (only when `FeedPreview.hooch_step` is true), `discard`, `scoop`, `pour`, `stir`, `settle` | The band snaps and the lid lowers. `feed_stir` fades over 120 ms while `band_snap` starts at once |
| Skip, before `settle` | The beats already sent, then `feed_skipped()`, then one `feed_moment(&"settle")` right away. Nothing after it. A Skip after `settle` sends nothing | The same moves. Every feed sound still playing fades over 80 ms, and `band_snap` starts when the fade ends |
| Reduce motion | `feed_moment(&"settle")` alone, at the end of the 600 ms crossfade (`ux-design.md` §8) | Only the `band_snap` sound. Nothing moves: no band overshoot, no level wobble, no lid move |

- **Exactly one `settle` per feed**, in all three cases. It ends the moment. `FeedMoment.TIMEOUT_S` (8 s) is only a safety net, never the normal end.
- **The haptic.** With each `settle`, the UI also sends `Bus.feedback(&"settle")`. It carries the firm pulse (`Haptics.PATTERNS[&"settle"]`, 35 ms at amplitude 0.5, played by `Session` only when the haptics setting is on). It has no sound of its own and no `JarAudio.FEEDBACK` entry: the band snap's sound comes from `feed_moment(&"settle")`, so it never plays twice. On Skip the pulse lands at the tap, 80 ms before `band_snap`.
- **How `JarAudio` tells a Skip `settle` apart:** the `settle` in the same tick as `feed_skipped()` is the Skip's. The UI sends both in one call, so they always share the tick.
- Tests are named `test_d_083_*`.

## 4. Action pipeline

```
UI builds FeedAction ──► Session.apply(action) ──► ActionResult
   0. ready    not booted, or a worker-thread catch-up running → REASON_NOT_READY (D-050)
   1. sync     advance the sim to grid(now) (same clock rules as resume, §5.3)
   2. validate action.validate(state, env, catalog); an ack also needs a pending uid → reject, nothing changes
   3. mutate   feed / env replace / readout for smell, inspect / rename / ack / discard / adopt
   4. derive   StateDeriver.derive(state, env) → state id + rise phase
   5. history  PlayerHistory.record_action(...), seen counts
   6. events   EventRules.process(ctx, EventRules.registry()) → scheduler → ledger (§7)
   7. journal  hooch line, then the action's line, then the Day one page, then one line per event
   8. save     SaveStore.save(...) (atomic, §6)
   9. signals  action_applied, state_changed, journal_appended, event_withdrawn, event_raised
  10. view     JarView: VisualMapper output → shader uniforms, eased by T2
```

- Every player act is an action, including `smell` and `inspect`. They change no sim variable, but they update `PlayerHistory` (seen counts), can fire milestone events, and write the journal subject to the dedupe rule in `game-mechanics.md` §4. The readout comes back in `ActionResult.readout`.
- A rejected action stops at step 2: no mutation, journal entry or save. The step 1 sync may still have advanced the state to `grid(now)`, which is time passing, not the action's effect.
- Actions: `FeedAction`, `SetEnvironmentAction`, `SmellAction`, `InspectAction`, `RenameAction`, `AckEventAction`, `DiscardStarterAction` (after `moldy`: memorial, then a new starter, one save, D-047), `AdoptStarterAction` (names the gifted starter of a new game). Fields are in `data-models.md` §4.
- While moldy, feed, smell and place are refused (D-043). Inspect, journal and the discard flow stay open.
- Read-only helpers the sheets call, which never mutate: `preview_feed(feed)` and `last_feed_action()` (`FeedPreview`, `data-models.md` §4.1; D-087 removed `plan_feed()` and the schedule answers, and 6D's wave 3 removed 6A's `get_feed_amounts()`, `preview_amount()` and `amount_for()`, §17.9), the counter's calls in §17.6, `get_forecast_window_key()`, `preview_memorial()`, `restart_preset()`, `name_suggestion_key()`, `format_text()`, `get_return_summary()`, `get_pending_events()`.
- Actions apply at `grid(now)`, the last 60 s grid point at or before now. The journal records the real `at_unix`.

## 5. Time, stepping and catch-up

### 5.1 Model
- Time is **Unix seconds, `int`**, UTC. Time zone and daylight saving don't touch the sim. Local time (`local_utc_offset_s`) is an input to quiet hours and calendar events only.
- The sim steps on a **fixed 60 s grid aligned to Unix time** (`grid(t) = t - posmod(t, 60)`). `StarterState.sim_time_unix` is always on the grid.
- Live play and offline catch-up call the same `Sim.step(state, env, 60)`. So one long catch-up and many short sessions take **identical steps** and give identical results, provided the environment only changes at grid points (it does, because actions apply at `grid(now)`).
- Catch-up cap: **14 days = 20,160 steps**. Beyond that, the state is held and `sim_time_unix` jumps to now. `CatchUpResult.capped = true`. The scientist accepts this (spec §16): it understates weakening after very long fridge absences, but the starter stays recoverable. The return summary always says so with its `AWAY_CAPPED` row (D-024).

### 5.2 `Clock` seam
`Clock` (`RefCounted`): `now_unix() -> int`, `local_utc_offset_s() -> int`, `monotonic_msec() -> int` (the in-session guard in §5.3, so `FakeClock` can test it; never saved).
- `SystemClock`: `Time.get_unix_time_from_system()` and `Time.get_time_zone_from_system().bias` (minutes, times 60) **[ran]**.
- `DebugClock`: wraps `SystemClock`, adds `set_time_scale()` and `advance(s)`. `monotonic_msec()` is scaled too, so the in-session guard sees consistent deltas. Constructed **only** when `OS.is_debug_build()`. Release builds construct `SystemClock` directly, so no scale path exists.
- `FakeClock` (tests): `set_now`, `advance`, `set_offset`.

**Debug time travel (D-017, D-050).** Debug builds only, driven by the F3 `DevOverlay` (§3.2): time scales of 1, 60, 600 and 3600x (`Session.set_debug_time_scale()`) and jumps of +1 h, +1 d and +3 d (`Session.debug_advance()`, which runs `on_background()`, advances the clock, then `on_resume()`, so the full return flow plays). Scaled time only means more ordinary 60 s steps per real second, never a scaled `dt`.
- **Save sandbox.** The first time travel of a run saves the real state once more at real time, then switches the store to `<save dir>_time_travel` (`user://saves_time_travel`) for the rest of the run (`is_time_traveling()`). A launch with `--time-scale=` other than 1 starts in the sandbox. So a scaled timestamp never reaches the real save, and the next normal launch loads the real save and catches up as usual. Tested by `test_debug_time_travel_never_touches_the_real_save` and QA's OD-19 contract test.
- Release builds: both calls return without doing anything, because no `DebugClock` exists.

### 5.3 Clock rules (`src/core/time_policy.gd`)
Let `gap = state.sim_time_unix - clock.now_unix()`.

| Case | Action |
|---|---|
| `gap <= 0` | Catch up `min(-gap, 14 d)` |
| `0 < gap <= CLOCK_REANCHOR_GAP_S` (21,600 s = 6 h) | Elapsed 0. Keep the anchor (the clock went back a little; no rewind, no double count) |
| `gap > CLOCK_REANCHOR_GAP_S` | Re-anchor: `sim_time_unix = grid(now)`, state unchanged, `meta.clock_reanchors += 1`. Fixes "set to 2030 by mistake, then corrected", which would otherwise freeze the starter for years |
| In session | `Session` keeps the last wall time and `Clock.monotonic_msec()` (`Time.get_ticks_msec()` in `SystemClock`). If wall delta exceeds monotonic delta by more than 300 s while foregrounded, advance by the monotonic delta only. Ticks are never saved |

This amends D-013 ("latest clock time ever seen"). See ADR-006.

### 5.4 Catch-up
`CatchUp.run(state, env, history, ledger, catalog, to_unix, utc_offset_s, app_foreground: bool) -> CatchUpResult`, pure. It uses `EventRules.registry()`; `run_with_rules(..., rules)` takes an explicit list for tests. No RNG: catch-up contains no feeds, and event rules use none. Live ticks call it too, with `app_foreground = true`:
1. Loop `Sim.step` per grid point up to `to_unix` (capped).
2. After each step: derive, `PlayerHistory.record_step`, evaluate event rules, admit through the scheduler.
3. Record state transitions (with `cause`) and the time-lapse `keyframes`: at most 30, always the first, the last and every transition (`data-models.md` §8).
4. Return the result. `Session` then builds `ReturnSummary.build(result, derived)`: at most 3 lines and 1 prompt.

Cost work (T1, 2a6d063): one reused previous-state buffer (`StarterState.copy_from`), context fields set once, and the ledger's day rolled only when `LocalDay.day_index()` changes. Numbers in §11.

Local time inside one catch-up uses the offset read at resume for the whole window. A catch-up that spans a daylight-saving change applies quiet hours and day keys up to 1 h off for the part before the change (accepted limit). Live play reads `clock.local_utc_offset_s()` on every tick, so a change takes effect at once.

### 5.5 Tutorial demo (B6, `game-mechanics.md` §8.1 and §8.2): Phase 4
The slice has no demo. A new game names the gifted starter with `AdoptStarterAction` (path `skip`), which builds a fresh `new_game` preset rebased to now (`data-models.md` §2.1). The demo below arrives with the `tour` path in Phase 4. It is the only sped-up time a release build has, and it never touches the clock:
1. `StarterPresets.make(preset_id, now)` builds a **temporary** state (`data-models.md` §2.1).
2. `Demo.run(state, env, steps) -> Array[VisualParams]` (pure, `src/sim/demo.gd`) runs ordinary `Sim.step(state, env, 60)` calls. Playback speed comes from running many 60 s steps per frame, **never from a scaled `dt`**, so the demo shows exactly what the real sim does. The view plays the frames like the time-lapse.
3. When the demo reaches `at_peak` (or the player skips, which uses the same at-peak preset), UI calls `Session.adopt_starter(state, name)`. It runs `StarterState.rebase_to(now)`, which sets the timestamps to now, and creates the real save from it. Sim time is never ahead of the wall clock, so §5.3 is untouched.

Cost: a toy 11-variable step loop ran **14 days in 22 ms on an Apple M4 [ran, Mac estimate]**. The scientist's Python model of the real v1 equations ran 10 days with derivation in 0.12 s in CPython, and found that a 5-day run split at random points equals the unsplit run exactly (spec §16). A forecast is about 700 steps. Budget: 250 ms on the Mac for 14 days with the real sim and rules. Measured: 230 ms with the 8 slice rules, and long catch-ups run off the main thread anyway (§11, D-050).

## 6. Launch, resume, background

### 6.1 Launch (D-039: `Main` starts the boot, not `Session._ready`)

| When | Who | Does |
|---|---|---|
| Autoload ready, before Main is in the tree | `Session._ready()` | Parses dev flags (debug builds only): `--fixture=`, `--time-scale=`, `--perf-log=`, `--capture=`. Registers translations with `I18nLoader.load_all()` (§10). Connects to `Bus` for the frame cap (§11). **Loads nothing** |
| After World and UI are ready (children are ready before their parent), so both have connected to `Session` signals | `Main._ready()` | Sets `content_scale_factor` (and a 2x window on a 2x desktop screen, §13), calls `Session.start()`, then adds `DevOverlay` in debug builds |
| Once | `Session.start()` | Builds the real seams unless `setup()` already ran: `SystemClock` (`DebugClock` in debug builds), `SaveStore` at `user://saves` (`user://fixture_saves` with `--fixture=`, the sandbox with `--time-scale=`, §5.2), `SettingsStore`. Then `boot_async()` (or `boot_from_fixture(path)`: no catch-up, shown as of now; or `boot()` when `async_catch_up` is false), then starts the 60 s grid timer and the idle frame-cap timer |

`boot()` (synchronous; `boot_async()` does the same with step 3 on a worker thread when it is 2 h or more, §11):
1. `SaveStore.load_latest()` tries `save.json`, `save.tmp`, `save.prev` (`data-models.md` §9.4). If none passes, the gifted, unnamed starter from the `new_game` preset. If saves existed but all failed, `meta.recovered_from = "quarantine"` and `recovered_this_launch()` is true, so the UI shows a calm notice once.
2. Restore `sim_rng`: create it, set `seed`, then set `state` from the saved decimal string. **Never set `seed` after `state`**, because that resets the stream **[ran]**.
3. Apply the clock rules (§5.3) and run catch-up.
4. Journal the transitions and events, build the return summary (`ReturnSummary.for_first_launch()` on the very first launch, else `build()`), set `play_time_lapse`, and save immediately (the catch-up result is now the truth).
5. Emit `state_changed`, `session_ready(summary)`, `journal_appended`, then `event_withdrawn` and `event_raised` for what is due (§7). When the summary shows, the events it covers are marked released and never come back as toasts or cards; only its prompt is raised.

**New game.** `is_first_run()` means "the starter has no name": true on the first launch, after a quarantine recovery, and again after a kill before naming. The UI then shows M.'s note, then naming (with `name_suggestion_key()`), then `apply(AdoptStarterAction)` (`data-models.md` §4). The Day one journal page follows the first feed.

Tests never call `start()`. They use `GameSession.new()`, `setup(FakeClock.new(), SaveStore.new(dir))`, then `boot()`. So a `-s` run never touches `user://saves`. `Session.shutdown()` (debug builds only) drops every seam and all state, so a test can boot `Main` again in the same process.

### 6.2 Foreground
- A 60 s timer, aligned to the grid, advances the sim to `grid(now)` and emits `state_changed`.
- Save: after every action, on every state-id change, and every 10 min.

### 6.3 Background and quit
`Session._notification(what)`:

| Notification | Value [ran] | Handling |
|---|---|---|
| `NOTIFICATION_APPLICATION_PAUSED` | 2015 | `on_background()`: advance to now, save. Mobile backgrounding |
| `NOTIFICATION_APPLICATION_FOCUS_OUT` | 2017 | Same, idempotent (desktop and mobile) |
| `NOTIFICATION_WM_CLOSE_REQUEST` | 1006 | Save, then quit (desktop) |
| `NOTIFICATION_WM_GO_BACK_REQUEST` | 1007 | Android back. `quit_on_go_back = false`. UI (T3) handles it: closes the top sheet, or with no sheet calls `Session.save_and_quit()` |
| `NOTIFICATION_APPLICATION_RESUMED` | 2014 | `resume_async()` in the app (`on_resume()` when `async_catch_up` is false): clock rules, catch-up, return summary, `resumed(summary)` |
| `NOTIFICATION_APPLICATION_FOCUS_IN` | 2016 | Same as resumed, only if `on_background()` ran (the desktop pair of FOCUS_OUT) |

`on_background()` and `on_resume()` are public and synchronous, so tests call them directly. `on_background()` first waits for a running worker-thread catch-up, so the save holds its result (§11).

## 7. Event system

- **Rules** (`src/sim/events/rules/rule_<id>.gd`, each extending `EventRule`) are pure and deterministic: `evaluate(ctx: EventContext) -> SimEvent` (or null). `ctx` is defined in `data-models.md` §5. After an action, `ctx.prev_state` is the pre-action state.
- **The live registry.** `EventRules.registry()` returns T4's `RuleIndex.all()`, built once and shared by every caller, including the catch-up worker thread. So rules keep **no state** between calls; everything they remember lives in `PlayerHistory` or the ledger. `Session` builds the list on the main thread before a worker starts. The 8 slice rules: `mold_found`, `warning_signs`, `first_rise`, `peak_now`, `peaked_while_away`, `hungry_again`, `hooch_forming`, `back_to_strength`.
- **Tie order (D-048).** When several rules fire on one step they are admitted in `RuleIndex` order, which is the list above. It follows the return summary's keep priority: attention, milestone, peak, hunger and hooch, then other info.
- **Rule readings (D-048).** `warning_signs` and `mold_found` fire every step until admitted, so a safety sheet is never lost to a cap. No good-news event fires while `unhealthy` or `moldy` (`RuleFacts.shows_danger`). "Once per starter" is `RuleFacts.fired_for_starter()` (after `born_unix`), because the scheduler's `one_time` flag is per save.
- **Evaluated at every grid step boundary**, live and in catch-up, and right after every action (`EventRules.process(ctx, rules)`).
- **Trigger types** (`game-designer`): `state_enter`, `threshold_cross`, `duration`, `action_outcome`, `milestone`, `calendar`, `ambient`. `ambient` rules read stored per-feed values, not an RNG. For example, `big_bubble` fires when `rise_phase` enters `near_peak` and `feed_u >= 0.85` (spec §14.1). The sim produces the bubble, so the jar shows it (hard rule 2).
- **`EventScheduler.admit(event, ledger, local_minute_of_day, cooldown_s, one_time) -> bool`** is pure. The rule supplies `cooldown_s` and `one_time`. It applies them, daily caps (nudge 2, attention 1, info 4), at most 1 pending `attention` (only `mold_found` may replace a waiting one), and quiet hours 22:00 to 08:00 local (nudges are deferred with `not_before_unix`). Numbers are owned by `game-designer`. The caller rolls the ledger's day first.
- **`EventLedger`** (saved) holds `next_uid`, last-fired per id, one-time flags, daily counts, and pending events.
- **Release (in `Session`, not pure).** After each tick, action, launch or resume, `Session` drops stale pending events (`EventScheduler.is_stale()`: `expires_if` or `expires_unix`) and emits `event_withdrawn(uid)` for any already raised. Then it raises each pending event once per run when `not_before_unix` has passed. A toast (`info`) leaves the pending list when raised. Cards and sheets stay pending until `AckEventAction`, and a relaunch raises them again (the "raised" set is not saved). Every admitted event is journaled once, when admitted.
- **One RNG**: `sim_rng`, with exactly one draw per feed (`feed_u`). Events have none, so adding an event rule can never change the starter's outcome or the RNG stream. A future rule that needs variety derives it from stored per-cycle values like `feed_u`.
- **Presentation** lives in ui: never interrupt an open sheet, the feed sequence, the smell moment, inspection or the time-lapse, and queue toasts (§9.1).

## 8. Rendering

### 8.1 Renderer tiers
- `rendering/renderer/rendering_method = "mobile"` (and `.mobile = "mobile"`). `rendering/rendering_device/fallback_to_opengl3 = true` is the 4.7.2 default **[ran]**, so a device without Vulkan falls back to Compatibility.
- `QualityTier` (`src/view/quality_tier.gd`) reads `RenderingServer.get_current_rendering_method()` **[ran: method exists]** at startup:

| Tier | When | Glass | Extras |
|---|---|---|---|
| B | `mobile` and the player hasn't chosen "reduce effects" | Front faces only: screen-texture refraction with a normal offset, a depth check and an analytic far wall | Full VFX |
| A | `gl_compatibility`, or "reduce effects" | Back faces then front faces (`render_priority` -1, then +1), fresnel, specular, small cubemap | Reduced VFX |

- **Switching tiers swaps the glass material.** A runtime bool can't turn off the screen copy: Tier B with refraction off still cost 4.52 ms GPU against Tier A's 3.63 [spike, Mac estimate].
- Compile-time `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY` removes the screen-texture code from Compatibility builds. Verified in both renderers [spike].
- **Compatibility color needs its own `Environment` preset**, which `QualityTier` applies per renderer. The starter renders near white there [spike], but tonemap and exposure don't fix it. Only ambient sky contribution does, at the cost of black shadows, so the root cause is open (ADR-001). Presets express ambient as `ambient_light_sky_contribution` or as sky energy, never `ambient_light_energy`, which does nothing with the sky source. Enabling Compatibility `adjustment_enabled` is a pipeline switch to cost-test first. The T2 view track owns this. Acceptance is the measured "Reference look" table in `art-direction.md` §3 (colors with tolerances, starter hue 30 to 40 degrees in every state, nothing clipped), met in both renderers, and `art-director` signs off (§14.1).
- **Everything inside the glass is opaque.** The starter, the liner streaks (alpha scissor) and the hooch band all render in the opaque pass. Only `Jar_Glass` is transparent (one node, surface 0 outer, surface 1 inner).
- **The starter is one `ShaderMaterial`.** Every `VisualParams` field maps 1:1 to a uniform with the same name (`data-models.md` §7). `custom_aabb` covers the maximum rise (3.0x) and dome.
- Mesh contract with `art-director` (`jar_v0.glb`, enforced by `art/blender/scripts/verify_glb.py`): mesh nodes `Jar_Glass`, `Starter_Body`, `Starter_Liner`, `Jar_Lid_Loose`, `Jar_Lid_Tight`, `Cloth_Cover`, `Rubber_Band`, `Counter`, and empties `StarterFloor` and `StarterRim`. Shape data lives in UV2 (x radial, y height fraction). glTF node extras arrive as `get_meta("extras")` **[ran]**. `jar_geometry.gd` mirrors them as constants and asserts a match at load.
- The set (D-049): `Kitchen_Wall` in `kitchen_wall.glb` (one draw call, `art-direction.md` §18.2) and the 2.20 m `Counter`. The Phase 2 card `Backdrop_placeholder` is removed from `jar_v0.glb` and `verify_glb.py` (art-director's change, landing with the next merge). `jar_view.gd` still looks the node up and hides it; that lookup finds nothing afterwards and can go (T2).
- **Places (Phase 4, `art-direction.md` §19, agreed with `art-director`).**
  - Each place is a light preset plus a set swap around the jar. `assets/3d/places.glb` holds `Place_Proofing_Box` and the Empties `Spot_Window_Sill` and `Spot_Proofing_Box`. `window_sill` reuses `Kitchen_Wall` with a second atlas.
  - The view reads `StarterSnapshot.location` from `state_changed`. No new Bus signal or `VisualParams` field.
  - **The jar root rests at the origin.** The view offsets the place set by minus the spot's translation, because the camera aims at world-space targets (`HOME_TARGET`, `JarGeometry.FLOOR_Y_M`).
  - **The move animation** (art §19.4) is view-only. The sim applies the move at once, and `state_changed` carries the new `location`. The jar lifts 18 mm for 1.3 s, then the root is set back to exactly (0, 0, 0), never left at the end of a tween. Conditions:
    - focus requests and `jar_region_changed` reframes wait for the lift to end;
    - a second move during the lift retargets it, so offsets never stack;
    - anything shown on the jar is a child of the jar root (bubble pops already are);
    - with reduce motion, a cross-fade replaces the lift.
  - Acceptance, measured by art-director in `build_places.py` and `verify_glb.py` (`art-direction.md` §19, §20.2):
    - rays from 9,971 camera poses (orbit and every focus preset, at three starter heights): 0 blocked and 0 with the camera inside the set; the wall keeps 0 misses
    - the heaviest visible set at 15,044 of D-031's 16,000 triangles; the proofing box adds 1 draw call and the window sill none
    - `places.glb` checked by `verify_glb.py`
  - Every location id has a set, and `&""` or an unknown id shows the counter.

### 8.2 Day and night: one curve (D-043, D-049)
- **`NightFade`** (`src/core/night_fade.gd`, T1) is the one shared night curve, a pure function of local seconds of day: 0 by day, 1 at night. Night eases in from 17:00 to 17:20 and out from 06:00 to 06:20 (smoothstep), per `art-direction.md` §3.
- **Callers.** `Session.get_night_factor()` for now (it follows the debug time scale), and `NightFade.at_unix(frame.at_unix, offset)` for a time-lapse frame. T2's lighting and T3's palette (`surface` to `surface_night`) both read it, so they change together.
- **Slice lighting is day and night only** (D-049): one axis. `NightFade.preset_weights()` already returns morning, afternoon and night weights for Phase 4's `morning` preset; the slice doesn't use it.
- Status on `phase-3-slice`: T2 uses it (111f37b). T3's palette still uses its own `UiPalette.night_blend_at()`, a linear fade from 16:50 to 17:10. T3's unmerged branch already reads `get_night_factor()`; `night_blend_at()` should go when it lands.

## 9. Input routing

| Rule | How |
|---|---|
| A touch belongs to what it started on | GUI consumes presses that start on a `STOP` Control. The camera **claims** a finger index when it sees that index's `InputEventScreenTouch` press in `_unhandled_input`. It then reads that index's drags and release in **`_input`**, because a drag that starts on the 3D view stops reaching `_unhandled_input` once the finger crosses a `STOP` Control [spike]. Unclaimed indices are ignored |
| What blocks the jar | Layout roots and the **top** HUD plate use `MOUSE_FILTER_IGNORE`, so a drag starting there can orbit. The **action bar plate**, cards, toasts and sheets use `STOP` across their whole area, so a near-miss between bar buttons or a tap on card text never reaches the 3D view (`ux-design.md` §6) |
| An open sheet blocks the 3D view | Every sheet has a full-screen scrim with `MOUSE_FILTER_STOP`. It also emits `Bus.sheet_opened` so the camera kills inertia |
| The time-lapse | T2 turns camera input off between `time_lapse_started` and `time_lapse_finished`. "A tap anywhere skips" (`ux-design.md` §12) is a T3 full-screen `STOP` layer plus the skip pill, both sending `Bus.time_lapse_skip_requested` |
| Orbit | One finger, `screen_relative`, with inertia. Yaw free, pitch clamped (limits owned by ux and art) |
| Pinch | Our own: two tracked indices, distance ratio to zoom. iOS sends no `InputEventMagnifyGesture` from touch |
| Double tap | Off the jar: reset to the home pose, as before. On the jar: lift it (6B, §15.2). While it's held: put it back |
| Screen rays | Every ray from a screen point (taps, the press router, the held look point, the pinch's zoom point) comes from `OrbitCamera.ray_origin()` and `ray_normal()`, never `Camera3D.project_ray_normal()`, which ignores our frustum offset in 4.7.2 (D-102, ADR-019). QA's LINT-16 enforces it |
| Desktop testing | `input_devices/pointing/emulate_touch_from_mouse = true`. Keep `emulate_mouse_from_touch = true` (default) so Buttons get presses on phones. With both on, there are no duplicate events: one press and release gives exactly 2 `ScreenTouch` and 2 `MouseButton` events, and the camera reads only the touch events [spike] |

### 9.1 UI structure (constraints from `docs/ux-design.md` §12, §17 and §19)

- **One Theme**, `src/ui/theme/sourdough_theme.tres`, covers all 18 components. Default-looking controls never ship. Color roles: `surface`, `surface_alt`, `ink`, `ink_muted`, `accent`, `on_accent`, `outline`, plus five status tones. Hex values come from `art-director` and `ux-designer`.
- **Text size** (100%, 125%, 150%) scales Theme font sizes only, never `content_scale_factor`. Every text container grows vertically.
- **Event display** (T3) takes `Session.event_raised` and `event_withdrawn` and enforces the display rules: nothing interrupts an open sheet, at most one `attention` on screen, order attention then nudge then info. `event.presentation()` picks toast, card or sheet. Admission caps stay in the pure `EventScheduler`, and release in `Session` (§7). The UI only decides when to show. With `keep_messages` on, toasts and cards stay until dismissed.
- **Actions while not ready.** Until `session_ready` or `resumed`, T3 keeps the action bar disabled and quiet, because `apply()` refuses with `REASON_NOT_READY` (D-050).
- **Sheets and the jar band (Phase 4, `ux-design.md` §3).**
  - When any sheet opens, the HUD plate tucks away. Its space goes to the jar.
  - A non-full sheet's top edge stays at least 160 pt below `safe top + 8`.
  - Feed and place become fit sheets: header, content and footer, capped by that band, with the content scrolling past the cap.
  - T3 emits `Bus.jar_region_changed` with the band on every open, close and resize. No new signal is needed.
- **Night palette**: `Session.get_night_factor()` (§8.2).
- Status, hint, smell, inspection, forecast and the time-lapse read only `Session` outputs (snapshots, readouts, `CatchUpResult`), never their own logic.
- **Accessibility**: every interactive Control sets `accessibility_name` through `tr()` now. The property exists in 4.7.2 **[ran]**. Mobile screen readers arrive with 4.8 (D-012).

## 10. Localization

- **`src/i18n/en.csv`** (columns `keys,en`) is the shipped catalog. It is **generated** from every `Key | Text | Max` row in `narrative.md`, `events-catalog.md` and `game-copy.md` (614 strings at wave A) by a build script that `narrative-designer` owns. The build fails on any error from narrative's copy checker (lengths, unique keys, banned words, mold lines say "discard"). The script strips `(sci)` review marks and converts straight quotes to curly ones (the Theme font must include U+2018, U+2019, U+201C, U+201D; `ux-designer` checks). Nobody hand-edits `en.csv`.
- Each code track may add **placeholder** keys only in its own file: `src/i18n/pending_core.csv`, `pending_view.csv`, `pending_ui.csv`. `narrative-designer` moves them into the docs (and so into `en.csv`) in a copy pass, and the track then deletes its row. No file has two writers.
- **Registration happens at runtime, not in `project.godot`** (D-039). `I18nLoader.load_all()` (`src/core/i18n_loader.gd`) is called from `Session._ready()`, is idempotent, and tests that need `tr()` may call it too:
  - `en.csv` uses the `csv_translation` importer, which writes `src/i18n/en.en.translation` (git-ignored, so a fresh checkout needs `--import`, which §12 requires anyway). The loader adds it with `TranslationServer.add_translation()` once it exists. Listing it in `project.godot` made a fresh `--import` log "Cannot open file", because the editor loads project translations before the first import has produced them (t1-sim-core).
  - The three `pending_*.csv` files use the `keep` importer, so they produce no `.translation` file. The loader parses each `keys,en` CSV itself (`FileAccess.get_csv_line()`, RFC 4180 quoting) and registers it only when it has rows. A header-only CSV given to the CSV importer logs "Locale 'en' does not contain any translation" (t1-sim-core).
  - `internationalization/locale/translations` stays unset.
- **Key format** (narrative's, already used by 614 strings): `^[A-Z][A-Z0-9_]*$`, an area prefix, then canonical ids uppercased. Examples: `STATUS_AT_PEAK_WORD`, `SMELL_YOGURT_2`, `INSPECT_BUBBLES_...`, `ACTION_...`. Keys are unique across all four CSVs.
- Code builds keys from canonical ids with one helper, `Keys.status_word(state_id)` and so on (`src/core/keys.gd`), so the uppercase mapping lives in one place.
- sim returns keys plus args. ui calls `Session.format_text(key, args)` (`Keys.format()` with the device's UTC offset): it translates args that are keys, and turns `time_unix`, `start_unix` and `end_unix` into a local `{time}`, `{start_date}` and `{end_date}` built from tr keys (US English pattern, D-003). Scene labels hold keys, with auto-translate on.
- Plurals: CSV plural support is **[unverified]**. MVP copy avoids count-dependent grammar or uses two keys (`.one` and `.other`).
- `tests/unit/ui/test_i18n_keys.gd` scans `.gd` and `.tscn` files for key literals and fails on any key missing from the CSVs.
- Lint (owned by `qa-engineer`, LINT-04 and LINT-06): key format, uniqueness across the CSVs, and the `Max` length column.

## 11. Performance and battery budgets

Phone numbers are targets. Device numbers exist since Phase 5, labeled "iPhone 13 Pro (device)" (D-058, D-084): idle 30.3 to 30.5 fps with max frames 34.1 to 34.5 ms, 8 3D draw calls, 9,856 triangles, first jar frame 720 to 852 ms. The rows below keep the Mac estimates they were set with. 6B's budget is in §15.9.

| Budget | Target | Measured so far |
|---|---|---|
| Frame, interacting | 60 fps: CPU 8 ms, GPU 10 ms on a 2021 mid-range phone | Mac estimate at iPhone 17 Pro pixels, MSAA 4x: CPU 0.12 to 0.16 ms p50. GPU (Vulkan only) Tier A 3.60 / 6.34 ms p50 / p99, Tier B 4.76 / 6.46 [spike] |
| 3D resolution and AA | Start at `scaling_3d_scale` 0.75 and MSAA 2x until Phase 5 phones | 0.75 scale: GPU p50 3.63 to 2.34 ms (-35%). MSAA 4x costs 0.44 ms (3.63 vs 3.19 with it off) [spike] |
| Evidence protocol | Mac: GPU time from Vulkan (MoltenVK) only, plus frame time on Metal and Compatibility. Every number labeled "Mac estimate". Phone: re-measure as soon as a device exists (D-004) | Metal, opengl3 and ANGLE report no GPU time in 4.7.2 [spike] |
| Frame, idle | `Engine.max_fps = 30` after 3 s with no touch and no tween. Back to 60 on any hold (`interaction_started`, or `Bus.frame_cap_held` since 6D's wave 2, §17.7). Never during a feed. From the Feed tap until the props have left, the counter holds the feed cap, `GameSession.feed_fps()`, which is the screen's refresh rate when the screen reports at least 120 Hz (120 on the iPhone 13 Pro) and 60 otherwise (§17.7 point 4, D-124, ADR-020) | `Engine.max_fps` settable at runtime **[ran]** |
| Opaque full-screen UI (journal) | Hide `World` (no 3D draw) | |
| Catch-up, 14 days | 250 ms on the Mac, and never blocking the first jar frame | **229 to 230 ms** median with the 8 slice rules (T1, 2a6d063: Apple M4, headless editor binary, 9 runs in two interleaved rounds, Mac estimate), down from 292 to 296 ms before the cost work in §5.4. 206 ms with no rules (D-042). On a worker thread for 2 h or more (D-050) |
| Launch to first frame of the jar | 2 s on a phone | |
| Save | 128 KB or less, write under 10 ms | About **104.6 KB** from day 60 to day 365 in T1's long-play probe, held by the journal's 100 KB byte cap (9551f26, SAVE-13, `data-models.md` §6). Write time not measured yet |
| Scene | 16k tris or fewer, under 10 draw surfaces for the jar (art budget), under 30 draw calls total | `jar_v0.glb`: max 4 draw calls on Mobile, 10 on Compatibility [spike] |
| Screen | `display/window/energy_saving/keep_screen_on = false` (4.7.2 default is **true [ran]**) | |

- **Catch-up off the main thread (D-042's fallback, on since D-050).** The Mac passes the budget, but a phone is likely several times slower **[unverified, D-004]**, so the app never makes the first jar frame wait:
  - `boot_async()` and `resume_async()` load and show the saved state at once (`state_changed`), then, when the clock rules call for 120 steps (2 h, `ASYNC_MIN_STEPS`) or more, run `CatchUp.run` as a `WorkerThreadPool` task on copies of the starter, environment, history and ledger. Shorter catch-ups take a few milliseconds and stay synchronous.
  - While it runs: `is_catching_up()` is true, `apply()` refuses with `REASON_NOT_READY`, and the grid tick does nothing. `Session._process` polls the task, then swaps the copies in on the main thread and continues exactly like `boot()` or `on_resume()`, ending in `session_ready` or `resumed`.
  - The result and signals are byte-equal to the synchronous path (`tests/unit/core/test_catch_up_async.gd`). `CatchUp` is pure, touches only the objects passed in, and the rule registry is stateless, so no locks are needed.
  - Measured: `session_ready` arrived after 37 frames with the main loop running throughout (Mac estimate, D-050).
  - `wait_for_catch_up()` blocks until done. `on_background()`, `set_debug_time_scale()` and `shutdown()` call it, so a pause during a long catch-up saves the finished result. On a slow phone that wait happens inside the pause notification **[unverified on device]**.
  - Tests use synchronous `boot()` and `on_resume()`, and `Session.async_catch_up = false` turns the worker path off.
- **Check still missing.** No automated test times a 14-day catch-up with the full registry; the 230 ms comes from T1's one-off runs. A `tests/perf/` timing test (QA, labeled Mac estimate) and a first-phone measurement (D-004) remain to do.
- `low_processor_mode` is **not** used for the main scene. It only redraws on change, and the jar always breathes. It may be used for an opaque full-screen screen later.
- No physics nodes. No `_process` on nodes that only react to signals.

## 12. Testing

Command for humans and CI: **`tests/run.sh`** (owned by `qa-engineer`). It:
1. runs `godot --headless --path . --import`. **Required**: in a fresh checkout without `.godot/`, `class_name` types fail to resolve under `-s` and the run **exits 0** **[ran]**.
2. runs `godot --headless --path . -s res://tests/run_tests.gd -- [--filter=<substring>]` under an outer `perl -e 'alarm 300; exec @ARGV'` timeout. A runtime error directly in `_init` hangs **[ran]**.
3. passes only if the exit code is 0 **and** the last stdout line is the runner's `RESULT:` line with 0 failed. The exact line format, including skipped counts, is defined by `test-plan.md` R-5 and R-6. A parse error in the runner itself exits 0 **[ran]**.

`run_tests.gd` contract (all **[ran]** in 4.7.2):
- Runs from `_initialize()`, not `_init()`.
- Finds `tests/**/test_*.gd` recursively and `load()`s each one. A parse error gives a non-null script with `can_instantiate() == false`, which counts as FAIL. That includes `untyped_declaration` promoted to an error.
- Registers a `Logger` subclass with `OS.add_logger()`. Any `_log_error` during a test (a null call, `push_error`, a failed `assert`) fails that test. Needed because a runtime error aborts the test function silently and the runner carries on.
- A test with zero assertions fails.
- `quit(1)` on any failure gives exit 1.

`tests/run.sh --strict` also fails on any skip, and phase exit gates use it (D-041). Suites that wait for T1 pieces check `Milestones.has(id)` (`src/core/milestones.gd`; Phase 3 added `p3_contracts` and `p3_rules`).

Seams for `qa-engineer`: `Clock` and `FakeClock`; `sim_rng` injected (the only RNG); `SaveStore.new(base_dir)` plus `fault_point` (`before_tmp_write`, `mid_tmp_write`, `before_rename`, `after_rename`); `SaveStore.load_from_path()`; `--fixture=`; `Session.dump_state(path)`; pure entry points (`Sim.step`, `Sim.apply_feed`, `StateDeriver.derive`, `VisualMapper.from_state`, `EventRules.evaluate`, `EventRules.process`, `EventScheduler.admit`, `SmellModel.read`, `Inspection.read`, `CatchUp.run` and `run_with_rules`, `Forecast.peak_window`, `FeedPlanner.preview`, `FeedAmounts.from_dict` and `action`, `ReturnSummary.build`, `NightFade.factor`); `Session.on_background()` and `on_resume()`; `boot_async()` plus `wait_for_catch_up()` for the worker path; `Session.shutdown()` (debug) to boot again in one process; `DevOverlay.session` to drive a test session; a `time_override` uniform plus `--capture=<png>`. `--perf-log=<csv>` is parsed but PerfLog isn't built.

## 13. Project settings (set in the Phase 2 contracts commit)

`project.godot` is committed in the exact form Godot 4.7.2 writes, so an import or a run leaves no diff (D-046). That form drops every comment and every key equal to the engine default. Four rows below are defaults and so are **not in the file**: stretch mode `disabled`, `rendering_method.mobile`, `fallback_to_opengl3` and `inferred_declaration`. `tests/unit/core/test_project_settings.gd` pins every row, checks that no hand-written comment is in the file, and checks the `dev_overlay` action.

| Setting | Value | Why |
|---|---|---|
| `display/window/handheld/orientation` | `1` (portrait) | Default 0 is landscape **[ran]** |
| `display/window/size/viewport_width` / `_height` | 390 / 844 | Desktop test window only. On phones the window is the screen |
| `display/window/stretch/mode` | `disabled` | `ux-designer` constraint: 1 UI unit = 1 pt or dp, layout at the real logical size (360 to 440 wide), not a stretched base. At boot `Main` sets `get_window().content_scale_factor = DisplayServer.screen_get_scale()` (API exists **[ran]**; Android return value is being checked in the spike **[unverified]**) |
| `rendering/renderer/rendering_method` and `.mobile` | `mobile` | §8.1 |
| `rendering/textures/vram_compression/import_etc2_astc` | `true` | Mobile texture formats (default false **[ran]**) |
| `rendering/scaling_3d/scale` | `0.75` | Starting value until Phase 5 phone numbers (ADR-011) |
| `rendering/anti_aliasing/quality/msaa_3d` | `1` (2x) | Same. Default 0 is off **[ran]** |
| `debug/gdscript/warnings/untyped_declaration` | `2` (error) | Hard rule 4. Errors under `-s` too **[ran]** |
| `debug/gdscript/warnings/unsafe_property_access`, `unsafe_method_access` | `2` | Typed code stays typed |
| `debug/gdscript/warnings/unsafe_call_argument`, `unsafe_cast` | `1` (warn) | Save decoding reads Variants. Errors here would force `@warning_ignore` everywhere |
| `debug/gdscript/warnings/inferred_declaration` | `0` | `:=` is typed and allowed |
| `input_devices/pointing/emulate_touch_from_mouse` | `true` | Desktop testing |
| `application/config/quit_on_go_back` | `false` | Back closes sheets first (§6.3) |
| `display/window/energy_saving/keep_screen_on` | `false` | Battery |
| `internationalization/locale/translations` | **unset** | Catalogs register at runtime through `I18nLoader` (§10, D-039) |
| `autoload` | `Bus`, `Session` | §3.1 |
| `input/*` | `dev_overlay` (F3) only | Until UI tracks need more (D-042) |

## 14. Phase 2 and 3 file ownership

Goal: at least three tracks in parallel git worktrees, with no file written by two tracks.

### 14.1 Tracks

| Track | Owns (writes) | Reads |
|---|---|---|
| **T1 sim and core** | `src/sim/**` (except `src/sim/events/rules/**`), `src/core/**`, `src/main/**` (including `src/main/dev/**` since D-129), `data/**`, `src/i18n/pending_core.csv`, `tests/unit/sim/**` (except `tests/unit/sim/rules/**`), `tests/unit/core/**`, `project.godot`, `tools/build/**` (t1-toolchain, D-044) | everything |
| **T2 view and shaders** | `src/view/**`, `src/i18n/pending_view.csv`, `tests/unit/view/**`. Also owns Compatibility color parity (the per-renderer `Environment` presets in `src/view/`), measured against the `art-direction.md` §3 "Reference look" table and signed off by `art-director` | `src/sim` types, `Bus`, `Session` API, `assets/3d/**` |
| **T3 UI** | `src/ui/**`, `src/i18n/pending_ui.csv`, `tests/unit/ui/**` | `src/sim` types, `Bus`, `Session` API |
| **T4 events content** (D-032 split, Phase 3) | `src/sim/events/rules/**` (the rules, `RuleIndex` with its order, `RuleFacts`), `tests/unit/sim/rules/**` | `src/sim/**` |
| Integrated captures | `src/main/dev/**` (`integrated_capture.gd` and `.tscn`, 4d08ff9). Owner: T1, with the rest of `src/main/**` (D-129) | everything |
| Narrative | `src/i18n/en.csv` (generated) and its build script in `tools/i18n/` | the three narrative docs |
| QA | Everything under `tests/` except `tests/unit/<track>/**`: `run_tests.gd`, `run.sh`, `runner_selftest/`, `lib/`, `fixtures/`, `golden/`, `property/`, `save/`, `clock/`, `integration/`, `ui/`, `lint/`, `visual/`, `perf/` (layout from `test-plan.md` §2) | everything |
| Art | `assets/3d/**`, `art/**` | |

### 14.2 Shared files and their single owner

| File | Owner | Others |
|---|---|---|
| `project.godot` (settings, autoloads, input map) | T1 | Request changes from T1. It is stable under Godot's rewrite (§13, D-046), so an import or a run leaves no diff. If one appears anyway, don't commit it: tell T1, because it means a setting drifted |
| `src/core/bus.gd` (ui and view contract) | T1 writes it; the signal list comes from §3.3 | Additions by request, so both T2 and T3 see them |
| `src/sim/events/rules/rule_index.gd` (the registry list and tie order) | T4 | `EventRules.registry()` (T1) returns it unchanged. Order changes need a decision (D-048) |
| `src/sim/visual_params.gd` (sim and view contract) | T1 | Fields frozen from `data-models.md` §7. T2 requests changes |
| `src/core/game_session.gd` public API | T1 | Signatures frozen from §3.3 and §4 |
| `src/main/main.tscn` | T1 | Instances `world.tscn` and `ui_root.tscn` by path only, so T2 and T3 edit their own scenes freely |
| `.gitignore`, `.gitattributes` | director | |
| `export_presets.cfg` | T1 (Phase 5 release work) | Contains no secrets. Credentials stay in `.godot/` |

### 14.3 How parallel work starts
1. **Contracts commit (T1, first, alone):** `project.godot`; both autoloads; every public `class_name` file from `data-models.md` with real fields and stub methods; `GameSession` with the full public API (stub logic, which loads a fixture); `bus.gd` with all signals; the generated `en.csv` plus the three empty pending CSVs, all registered at runtime by `I18nLoader` (§10); empty `world.tscn` and `ui_root.tscn` instanced by `main.tscn`.
2. Then T1, T2 and T3 branch from that commit into worktrees. T2 develops against a `VisualParams` scrubber scene. T3 develops against `--fixture=` saves and the stub session.
3. Every worktree runs `tests/run.sh`, which includes the `--import` step. Each track commits the `.uid` and `.import` files for its own paths only.
4. Contract changes after the commit: ask T1 (or me) by message, and T1 lands them as a small commit that the others rebase onto.

### 14.4 Phase 6 file ownership (6A, 6B, 6C)

6D's ownership and merge order are in §17.9.

Same tracks as Phase 5: `t1-core` (T1), `t2-view` (T2), `t3-ui` (T3). T4 isn't running, so T1 owns `src/sim/events/rules/**` if a rule changes (board, 2026-12-03). Each milestone opens with a small T1 contracts commit (the Bus signals, the new `class_name` files with real fields and stub methods, the Session helpers). Then T2 and T3 run in parallel worktrees against it. No file below has two writers.

| Path | Owner | 6B | 6C |
|---|---|---|---|
| `src/core/bus.gd` | T1 | the 7 signals in §15.8 (`jar_hold_zoom_changed` added by D-099) | the 3 signals in §16.6 |
| `src/core/haptics.gd` | T1 | `Haptics.PATTERNS` gains `lid_free`, `lid_snug` (D-099), `jar_lift` and `jar_set_down` (D-104) | |
| `src/core/game_session.gd` | T1 | nothing (6B has no game state) | `begin_hand_feed()`, `feed_draft_visuals()` (§16.6) |
| `src/sim/feed_draft.gd`, `src/sim/feed_bounds.gd` (new) | T1 | | §16.2 |
| `src/sim/feed_action.gd` (`validate()` through `FeedBounds`), `src/sim/sim_constants.gd` (the spec's `HAND` knobs, `HOOCH_MASS_FRAC`), `src/sim/feed_amounts.gd` (`matches_any()`) | T1 | `sim_constants.gd`: the 2 °C trend threshold, moved from `StarterSnapshot` (D-096) | §16.2, §16.6 |
| `src/sim/visual_params.gd`, `src/sim/visual_mapper.gd` (`during_feed()`) | T1 | | §16.3 |
| `src/core/settings_store.gd` | T1 | `hold_coach_seen` and `hold_invite_seen`: optional on load, no save version bump, reset by "Erase all data" (D-096, D-099) | |
| `src/core/dev/dev_flags.gd`, the save folder pick in `Session.start()` | T1 | | `--qa-hand-feed=<step>`: debug only, saves to its own folder like `--qa-save-loop` (HF-07b) |
| `src/view/jar_hold.gd`, `src/view/jar_lid.gd` (new; `lid_opener.gd` was deleted in 6B) | T2 | §15.3, §15.7 | |
| `src/view/world.gd`, `world.tscn` (the `Set` node, the props) | T2 | §15.4 to §15.7 | the props, the step gestures |
| `src/view/orbit_camera.gd`, `src/view/touch_gestures.gd` | T2 | the held mode, the press router, the tap rules (§15.2, §15.5) | |
| `src/view/jar_view.gd`, `inspect_spoon.gd`, `feed_moment.gd`, `smell_wisps.gd`, `jar_audio.gd` | T2 | the lid with one owner; holders wait for `off` | the mid-feed look |
| `src/view/shaders/counter.gdshader`, `starter.gdshader`, `starter_common.gdshaderinc` | T2 | `jar_xz`, `jar_lift_m`, the resting lid's blob; `SIDE_REPEATS` 1 for the wrap-around side mask (§15.4), with `SIDE_MASK` in `jar_view.gd` pointed at the new file; the counter's `lid_y0` and `lid_y1` at the seated lid's heights | the feed layers (`feed_*` fields); the hooch band by fill (`data-models.md` §7) |
| `src/view/hand_feed_view.gd` (new) | T2 | | the 3D side of each step (§16.1) |
| `src/ui/hud/hold_bar.gd` (new), the Inspect sheet's "Pick it up" chip, the coach mark, the event display rule for a held jar | T3 | §15.6 | |
| `src/ui/feed/hand_feed_flow.gd` (new), the step panel, the compact sheet's "Do it for me", "By hand" and "Last time" | T3 | | §16.1, §16.5; the debug driver behind `--qa-hand-feed` |
| `src/i18n/pending_{core,view,ui}.csv` | each track its own | | |
| `tests/unit/{sim,core,view,ui}/**` | each track its own | | |
| `tests/integration/**`, `tests/perf/**`, `tests/lint/**` | QA | §15.10, LINT-16 (D-102) | §16.7 |
| `assets/3d/**`, `art/**` (`kitchen_props.glb`, the `Spot_*` Empties, `jar_v0.glb.import` with `generate_lods=false`, the held targets in the wall ray sweep, the wrap-around side mask from `make_starter_masks.py`) | art | §15.4, §15.5 | art §24 |
| `assets/audio/**` and the sound scripts | sound | the lid's unscrew, screw and set sounds | scale, pour, scoop, stir |
| `tools/sim-reference/sim.py`, `docs/starter-simulation-spec.md` | scientist | | `cap_hand_feed()`, `hooch_g()`, V22 to V26, `sim.py caps` (085c321), golden traces T25 and T26 |

## 15. 6B: Hold the jar (D-088, D-089)

Today's view stays. A double tap on the jar lifts it toward the player. While it's held, a drag turns the jar and a pinch zooms in on any point. A double tap puts it back. Inputs: D-089, ux-design §23 and §24 (ux's 6540198), game-mechanics §13 and §14, art's close-up audit (§15.5).

**Built** by t2-view (f345d7c to 274e3f6, merged at 4600383; the lift and put-back haptics in c21540d, merged at 843cb73). This section matches that code and D-096, D-099, D-101, D-102 and D-104. Where ux §23 and this section gave different numbers, D-101 picked one, and the numbers below are D-101's. **Every time below is a placeholder until the user tries it on the iPhone 13 Pro.**

### 15.1 Modes and owners

Three modes, one at a time: **counter** (today), **held**, and **hand feed** (6C). Nothing in 6B is game state: none of it is saved, and `Session` gets no new call.

| What | Owner | Saved |
|---|---|---|
| Held or not, the lift, the turn | `JarHold`, a pure `RefCounted` in `src/view/jar_hold.gd` (T2). `World` owns the one instance | never. Every launch starts on the counter |
| The `Jar` node's transform | `World` only: the place move's height composed with the hold (§15.4) | never |
| The camera while held | `OrbitCamera` in its held mode (T2, §15.5) | never |
| The lid | `JarLid`, a pure `RefCounted` in `src/view/jar_lid.gd` (T2). It is the only owner of the lid. `LidOpener` and `World`'s max of four lifts are gone (§15.7) | never. On at every launch and every return from the background |
| The hold bar, the "Pick it up" chip, the two coach marks, when holding is allowed | T3 | the coach marks' `hold_coach_seen` and `hold_invite_seen` in settings (D-099) |

### 15.2 Taps, double taps and drags

`TouchGestures` stays the one classifier. Its numbers don't change.

| Rule | How |
|---|---|
| A tap | Press and release within 500 ms (`TAP_MAX_MS`), with the finger's total movement at most 10 pt (`TAP_SLOP_PT`; exactly 10.0 still counts, D-101 QA-P6-20). A finger that passes 10 pt is a drag from then on, and a drag is never a tap |
| A double tap | A second tap whose press comes at most 300 ms (`DOUBLE_TAP_MS`) after the first tap's release, at most 24 pt (`DOUBLE_TAP_PT`) from the first press. It fires on the second release. A tap followed by a drag is a tap and then a drag, never a double tap: the drag's press can't become a tap |
| HUD buttons | `STOP` controls consume their presses, so a button tap never reaches `TouchGestures` and can't be either half of a double tap. A press on a `STOP` control also **breaks a pair in progress** (ux §23.2, D-101 QA-P6-21): `OrbitCamera` marks every press it sees in `_input`, and if that press never reached its `_unhandled_input`, it calls `TouchGestures.break_pair()` in the next `_process`. So a tap on the jar, then a button, then a tap on the jar is never a double tap. The top plate is `IGNORE` (§9), so a tap through it counts, as today |
| The second tap | **Change:** it emits `double_tapped` only, not `tapped` as well. A double tap pokes once, on its first tap |
| Pokes and tinks | Fire on the first tap with no delay, as today (`starter_tapped`). The one exception is a tap on the lid while lid gestures are on: its tink comes with its assist, after the window (next row) |
| A single tap on the lid | Its assist (§15.7), after the double tap window: `World` holds the pending assist until `TouchGestures.could_double()` turns false, because a double tap there lifts the jar instead. A `double_tapped`, a lid drag, a lift, a sheet opening or `jar_hold_allowed(false)` cancels it. When it runs, it also sends `starter_tapped(&"glass")`, so it dismisses a card like a glass tap (D-101) |

What a double tap does is decided by `World` when the second tap is released. "On the jar" means **both** presses land inside the jar's projected screen rect plus 8 pt (`HIT_PAD_PT`, ux §23). The rect is the projected outline of the jar with the lid on, at its current lift and turn: a cylinder of radius `HELD_JAR_R_M` (0.0425 m, the lid's radius, the widest part, D-104) from the foot to the lid's top (`HELD_JAR_TOP_M`, 0.19735 m). `World._projected_rect()` samples 32 points around each rim with `Camera3D.unproject_position()` and takes their bounding rect. The box's corners overstated the round jar and lid (about 2× the seated lid's height, QA-P6-23), so the rects come from the silhouette; the same function gives the seated screw lid's rect, 146 × 87 pt on the SE (D-104). A rect is more forgiving than a ray hit on a thin glass edge. Each press is judged once, at its own press, against that frame's rect: `press_router` already runs on every press, so `World` records the answer there and reads both answers at the second release, never a rect recomputed later. A press that starts a lid carry never counts as on the jar, so two taps on the resting lid are a camera reset. The first press also stops the orbit's inertia, the idle return and any camera move at once (`OrbitCamera._on_began()`, as today), so the jar can't drift between the two presses, and a double tap on a jar that was still turning lifts it. A lift or set-down move is the exception: it keeps going under a press. `OrbitCamera` no longer goes home by itself: it forwards `double_tapped(first_pt, second_pt)` to `World`.

| Mode | The second tap hits | Result |
|---|---|---|
| counter | both presses in the jar's rect + 8 pt | Lift, when allowed (§15.6). When not allowed: today's camera reset |
| counter | anything else (a press on the resting lid never counts as on the jar) | Today's camera reset |
| lifting or held | anywhere | Put back. A put back during the lift turns it around from where it is |
| setting_down | both presses in the jar's rect + 8 pt, lift allowed | Lift again, turned around from where it is. Otherwise nothing, not even a camera reset (D-105) |
| hand feed | anywhere | Nothing: orbit, pinch and the double tap are off during a hand feed (ux §24). HOLD-03 tests this in 6C, when the hand feed exists (D-104) |

**Drags are routed at the press.** `OrbitCamera` still claims a finger in `_unhandled_input` and follows it in `_input` (§9). At the press it asks `press_router: Callable`, set by `World`, which hit-tests the press and returns the route for that finger until release:

| Mode | The press starts on | Route |
|---|---|---|
| counter | the lid on the jar (its rect is checked first, ux §23) | `lid_twist`. The lid owns that finger until release, so it never orbits, even after the finger leaves the lid |
| counter | the lid resting on the counter | `lid_carry` (back toward the jar). The resting lid's rect overlaps the glass's (it rests behind and to the right), so inside that rect `World` casts a ray: where the starter or the glass is in front, the press orbits (QA-P6-23). The rect's 8 pt pad still counts where the ray meets nothing. At 390 pt wide, like the 13 Pro, the screen's right edge trims 19 pt off the resting lid (t2-view's measure, bc59be7). Hit tests are analytic, with no colliders (D-105) |
| counter | anything else | `orbit`, as today |
| counter, lid gestures refused (§15.7), or the cloth cover | the lid | `orbit`. Only the loose and tight lids have lid gestures, never the cloth cover (D-104) |
| lifting or setting_down | anywhere | `none`: the press moves nothing, and the lift or set-down keeps going |
| held | anywhere, one finger | `held`: horizontal movement turns the jar, vertical movement pitches the camera, both at once like today's orbit (§15.5) |
| held | a second finger | pinch zoom toward the midpoint, and a two-finger pan (§15.5) |
| hand feed | anywhere | the step's gesture (§16.1). A press on the jar does what the step's action button does; a tap is exactly 1 g; hold rates are ux §24.2 |

A lid finger sends nothing to the lid until it passes the tap slop, so a tap never moves the lid. Then its buffered movement goes at once (`OrbitCamera.lid_dragged`), and its release after a drag sends `lid_released`.

**Screen rays (D-102).** The press router, the tap's hit test, the held look point and the pinch's zoom point all cast their ray with `OrbitCamera.ray_origin()` and `ray_normal()`. Those unproject through the camera's own projection, so they follow the frame shift's frustum offset. `Camera3D.project_ray_normal()` doesn't in 4.7.2 (ADR-019).

`TouchGestures` changes (T2): the second-tap rule above, `double_tapped(first_pt, second_pt)` with both positions, `pinched(scale, center_pt)` with the fingers' midpoint, a new `panned(delta_pt)` for the midpoint's movement while two fingers are down, `break_pair()`, and `could_double(now_ms)` for the lid tap's wait.

### 15.3 `JarHold`

| Item | Value |
|---|---|
| States | `on_counter`, `lifting`, `held`, `setting_down`. `World` emits `Bus.jar_hold_changed(state)` on each change |
| Fields | `state`, `k` (0 on the counter, 1 held, eased), `turn_deg` (unbounded), `turn_vel_deg_s`, `toward: Vector3` (unit, horizontal, fixed when the lift starts). `World` sets `toward` toward the **held** camera, at the home yaw (-12°), whatever the orbit's yaw was when the lift started, because the held camera's yaw is always the home yaw (§15.5, D-104) |
| Lift | `LIFT_UP_M` 0.035, `LIFT_TOWARD_M` 0.08, `LIFT_S` **0.5 s** up, `SET_DOWN_S` **0.45 s** down, sine in and out, and the camera's `enter_held()` and `exit_held()` use the same sine (D-105: ux's cubic curves are an idea for the phone check). ux's 500 and 450 ms replace D-096's 0.45 and 0.40 s (D-101 QA-P6-16). No tilt, so the paste and any hooch never slosh (D-088) |
| Turn (ux §23.3) | 0.5° per pt of horizontal drag, unbounded both ways, inertia τ 250 ms (it stops below 0.5° per s). The hold bar's turn buttons step 45° over 300 ms with a cubic ease out (ux §23.4) |
| A request mid-move | A put back during the lift, or a lift during the set-down, turns the move around from where it is, so the jar never jumps or sticks |
| API | `request(held: bool, reduce_motion: bool) -> bool`, `step(dt) -> bool` (true when the state changed), `drag_turn(dx_pt)`, `release_turn(vel_pt_s)`, `nudge_turn(deg)`, `snap_down() -> bool`, `offset() -> Vector3` (`toward * LIFT_TOWARD_M * k + Vector3.UP * LIFT_UP_M * k`), `basis() -> Basis` (a y rotation by `turn_deg`), `is_on_counter()`, `is_held()`, `is_moving()`, `seconds_left()` (the time left of the lift or set-down, for the camera's matching move) |
| Putting back | The turn eases to the nearest whole turn (wrapped to -180..180°, the short way) over `SET_DOWN_S`. The jar on the counter then always faces the way art composed it, and the spoon, the wisps, the captures and the visual goldens need no change. Revisit if the user wants the turn to stay |
| Reduce motion | `request()` jumps `k` and the turn. `World` plays the existing crossfade cut (`_on_cut`, 200 ms, ux §16). No inertia. `jar_hold_changed` still passes through `lifting` or `setting_down`, so listeners keyed on them see them |
| Sound and haptics (D-099, D-104) | `World` turns `JarHold`'s state changes into both. As the jar leaves the counter (`on_counter` to `lifting`): `JarAudio` plays `jar_lift.wav` and `World` sends `Bus.feedback(&"jar_lift")` (medium). As it lands (`setting_down` to `on_counter`): `jar_set_down.wav` and `Bus.feedback(&"jar_set_down")` (light), as `FEEDBACK_LIFT` and `FEEDBACK_SET_DOWN` in `WorldView`. Neither fires on a snap (the background, a sheet that opens anyway) or a refused lift. A turnaround sends no extra buzz: a lift turned back still lands with one `jar_set_down`, and a set-down turned back into a lift sends no second `jar_lift`. Reduce motion sends both, because it changes how the jar moves, not what the player did. `Session` plays the pulse (`Haptics.PATTERNS`); `JarAudio` stays quiet for those two moments, so each sound plays once |

Pure and headless-testable: no Nodes, and time arrives as `dt`.

### 15.4 What changes when the jar moves

The jar moves at most 35 mm up and 80 mm forward, and turns about its own axis.

| Item | Today | 6B |
|---|---|---|
| `Jar` transform | The place move writes `jar.position.y` | `World._apply_jar_transform()` is the only writer: `Transform3D(hold.basis(), Vector3(0, place_y, 0) + hold.offset())`, on each frame where the hold or a move is active, otherwise never. The same call moves what follows the jar: Tier B's `jar_axis`, the counter's `jar_xz` and `jar_lift_m`, the held camera's jar (`OrbitCamera.set_held_jar()`) and the lid's pose |
| `Counter` mesh | Inside `jar_v0.glb` under the jar, so it would move with it | T2 reparents it at bind to a fixed `Set` node, keeping its global transform. No GLB change (art agreed) |
| Starter and liner shaders | Object space, lit through `MODEL_NORMAL_MATRIX` | Shading: no change, correct for any transform. `LIGHT_UV` is a tangent-space cavity cue applied the same all around the jar. **The side mask** used to repeat 4 times around, so a turn showed the same bubbles every 90° (art's lifted captures). Built: one wrap-around mask, art's option (a), `assets/textures/starter_side_bubbles_wrap.png`, 2048 × 512 LA8 at the same 0.117 mm texels (VRAM Uncompressed, mipmaps). `SIDE_MASK` in `jar_view.gd` points to it, `SIDE_REPEATS` is 1, and the old mask is deleted. `SIDE_TILE_M` stays 0.059690: it is only the vertical span (`-p.y / SIDE_TILE_M`), and 512 px is still 59.69 mm tall. Art's captures at 0°, 90°, 180° and 270° show no repeat, with the same bubble size and density (`art/previews/jar_v0_side_mask_wrap_check.png`). It costs about 2.0 MB more VRAM (2.7 MB with mips, up from 0.67), so the scene goes from about 4 to about 6 MB of art's 8 MB budget. 2048 px is OpenGL ES 3.0's minimum for the largest texture size, so the Compatibility tier can load it **[from the spec, not run]**. Art's free option (b), a shifted sample, slants the bubbles 14° |
| Glass, Tier A and B | World normals, the static 64 px cubemap | No change to the shading. Tier B's `jar_axis` (world xz), today set once at bind, is set again whenever the jar's xz changes |
| Reflection cubemap | Static, centered on the counter jar | No change. Art's lifted captures, 112 mm off center (50 mm up, 100 mm forward), still read right (art §24) |
| Counter shadow and contact ring | Analytic at the world origin | New uniforms `jar_xz` and `jar_lift_m`, with art's formulas (art §24), and the seated lid's shadow at `lid_y0` 0.15905 and `lid_y1` 0.19735 instead of 0.163 and 0.2035 (from the GLB, art §24.1): the contact ring × (1 − smoothstep(0, 0.004, lift)); the drop shadow follows `jar_xz`, its softness × (1 + lift ÷ 0.05) and its strength × 1 ÷ (1 + lift ÷ 0.03)², gone by 0.15 m. **`jar_lift_m` takes the hold's lift only** (`hold.offset().y`), not the place move's 18 mm hop (D-104). `lid_seated_k` fades the seated lid's shadow out as the lid is carried off (t 1 to 1.4). The resting lid gets its own small blob: `lid_rest_xz` (0.095, -0.085), a foot ring of radius 0.0425 m at strength 0.45, and `lid_rest_k` easing 0 to 1 over the last 4 mm of the set-down |
| Lights | Directional key and rim | No change |
| `hit_test()` | Analytic cylinders around the world origin | The ray (from `OrbitCamera`, §15.2) moves into jar space first (`jar.global_transform.affine_inverse()`), so the same cylinders work at any lift and turn. New results `lid` (the lid on the jar, including the unscrew rise, picked first) and `lid_rest` (the lid off the jar, carried or on its spot, in its own space). A new `hit_point()` returns the world point on the glass or the lid on the jar, for the zoom focus. `starter_tapped` still sends only `starter` and `glass`: a tap on the lid sends `glass` (D-099) |
| Inspect spoon | A child of the jar | No change: inspect puts the jar back first, and the turn is 0 on the counter |
| Smell wisps, flour dust | World space under `Vfx` | No change: they only play on the counter |
| LODs | `generate_lods=true` in `jar_v0.glb.import` | `generate_lods=false` (art). 9,856 triangles need no LODs, and a LOD switch would pop during the lift and the zoom |
| Near plane | `NEAR` 0.01 m | No change: the closest approach is 0.12 m (§15.5) |

### 15.5 The camera while held (`OrbitCamera`)

- **Into the hold.** Over the lift (`enter_held(center, seconds)`, the lift's time left), the camera eases to the held framing: yaw at the home yaw (-12°), pitch to the home pitch (15°), 1×, the target on the held jar's center (`World.held_center_goal()`: `JAR_CENTER` plus the full lift and the place height), and the distance that fits the whole jar in the hold region. T3 sends that region with `jar_region_changed` on `lifting`, when the hold bar replaces the action bar: from safe top + 8 down to the hold bar's top. **The held camera's yaw is always the home yaw** (-12°, D-104), whatever the orbit's yaw was before the lift: the yaw the wall coverage was composed at (ux §23.2 confirmed). Each lift starts at 1× (D-101).
- **While held.** The yaw doesn't change. One finger's vertical movement pitches the camera around the held jar at today's 0.20° per pt, within -5 to +35°, or up to +60° while the lid is off so the player can look into the mouth (ux §23). The 5° band applies at both tops. The orbit's inertia, the 20 s idle return and the nudge are off.
- **Zoom range.** 1× (the held framing) to 3× (ux), with an 8% rubber band past either end on a pinch, and the camera never closer than `CLOSE_M` = **0.12 m** to the jar's outside, a hard stop with no band. The outside is tested analytically as a cylinder in the jar's own space: radius `HELD_JAR_R_M` = **0.0425 m** (the lid's radius, the widest part, D-104), from the foot to the lid's top (`HELD_JAR_TOP_M`, 0.19735 m). So the camera stays at least 0.1625 m from the axis at the side. The limit is to the jar, not to the focus point, because a pinch that misses the jar zooms toward the target on the axis. ux's 3× at the 0.56 m held fit is 0.187 m, so the limit only stops a pinch on a small region (`FIT_DIST_MIN` 0.35 m, where 3× would be 0.117 m) or one toward a point on the near glass. A pitch, a pan or a reframe that brings the camera closer pushes it back along its view ray. Reaching a limit sends `Bus.feedback(&"tick")` once.
- **Zoom to a point.** P is `hit_point()` under the pinch midpoint, or the current target when the midpoint misses the jar. For a pinch step from distance d to d′ (clamped as above), the target moves to T′ = P + (T − P) × d′/d. The camera then moves along the line through P with its orientation fixed, so P stays under the fingers. **[ran]**: in a scratch project, at 1.3×, 1.7×, 2.2× and 3× with a perspective camera and with an off-axis frustum like ours, P's screen position moved at most 0.00017 px (verification log).
- **The one-handed zoom (ux §23.3, §23.4).** A single tap on the jar sets the focus F at its hit point, and still pokes or tinks. When zoomed past **1.05×** (ux's "past 1×" with room for rounding, D-101 QA-P6-19), the view eases to center F (clamped into the jar's box) over 300 ms at the same distance. The hold bar's Closer and Farther step ×1.5 toward F (or the target when no F is set) with the same formula, eased over **300 ms** per step (ux's, D-101 QA-P6-18; this section's 200 ms is dropped). Closer stops at 3× or where `CLOSE_M` stops the camera first; Farther stops at 1×. Zooming out also eases the target back toward the jar's center, all the way at 1×, so 1× is always the held framing. `World` sends `Bus.jar_hold_zoom_changed(can_zoom_in, can_zoom_out)` on `held` and on each change, so the hold bar dims a button that can't step (D-099).
- **Pan.** The two-finger midpoint moves the target in the camera's plane, at d × 2 tan(FOV/2) × `frame_scale` ÷ (**the screen's height** in pt) meters per pt. **Not the jar region's height** (D-104): the off-axis frustum spans the whole screen, so dividing by the region's height would move the target faster than the fingers and the starter would slide under them. The screen height in pt arrives with the region (`OrbitCamera.set_jar_region(region, screen_h_pt)`). The target is clamped to the held jar's box (radius `HELD_JAR_R_M` 0.0425 m, from the foot to the lid's top), so the jar can't be panned off the screen.
- **Wall coverage: passed (art's run, art §24, merged with art's c9a096f).** `bake_kitchen_wall.py` now runs `held_coverage_check` by default: the jar lifted 35, 50 and 80 mm and moved 0 to 100 mm forward, yaw -12° and 0°, pitch -10 to +65°, camera distance 0.15 to 0.70 m, the target panned over the jar, three aspects, a 5% frame shift, and rays down to the hold bar. Result: 112,814,208 rays from 361,584 poses, **0 misses** within the limits, the highest wall point seen 0.791 m against the 0.807 m top. A zoom moves the camera toward a point on screen with its orientation fixed, so the new view lies inside the old one, and a pose closer than 0.15 m is covered by the pose it came from. This was the gate before T2 built the held camera, and it was met.
- **Close-up texture limits: 0.12 m holds (art's audit, `art/godot/closeup_audit.gd`).** Captured at 1170 × 2532 with the 0.75 3D scale and MSAA: at 0.12 m from the glass the side bubbles, liner streaks, band, lid oak and neck thread all hold, at about 26 px per mm, 3 rendered px per mask texel. At 0.08 m the bubble cavities show bilinear creases. In code it's one constant.
- **Putting back.** `exit_held(seconds)` eases the camera to the home pose over the set-down's time, so the zoom eases to 1× on the way. T3 sends the counter's jar region back at `setting_down`, not at `on_counter` (D-101), so the camera eases home during the set-down. On the counter the orbit resumes from the home pose; the old orbit pose isn't restored (ux).

### 15.6 How a held jar meets everything else

| Trigger | What happens | Who |
|---|---|---|
| A double tap, or the hold bar's Put back (`jar_hold_requested(false)`) | Put back, animated | `World` |
| "Pick it up" in the Inspect sheet | T3 closes the sheet, then sends `jar_hold_requested(true)` after `sheet_closed` | T3 |
| An `attention` event | T3 sends `jar_hold_requested(false)`, waits for `jar_hold_changed(&"on_counter")`, then the usual 600 ms, then opens the sheet | T3 |
| `nudge` and `info` events | Wait while held, as with an open sheet (§9.1's display rules treat "held" like an open sheet) | T3 |
| `camera_focus_requested`, `smell_moment_started`, `feed_moment`, a place move, the time-lapse or demo start, `lid_requested`, `screen_cover(true)` | `World` puts the jar back first (animated) and runs the request once it's on the counter, in order (`_put_back_then()`; a newer focus, smell or place request replaces its own kind, and a release removes a queued one). This generalizes today's `_pending_focus`. The hold bar replaces the action bar, so normally none of these can arrive while held; this is the safety net | `World` |
| `sheet_opened` while held | A sheet that opens anyway snaps the jar back with the crossfade cut, not the animation | `World` |
| During `setting_down` | The hold bar's buttons go inert, so no nudge arrives; `World` ignores turn and zoom nudges unless held anyway (D-101) | T3, `World` |
| `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_CLOSE_REQUEST` | Snap to the counter with no animation, no sound and no haptic (mechanics §13: the jar is back in its place); the lid snaps on and every holder, waiting view, spoon and wisp is cleared (§15.7). After `PAUSED` no lift until `resumed`. A nested node gets these notifications **[ran]**. A hand feed is never held (lift refused, below), so this never meets a feed in progress | `World` |
| `NOTIFICATION_APPLICATION_FOCUS_OUT` (Control Center, a banner) | Nothing. The hold stays | |
| The tour, or any card moment, smell, inspect or feed sequence owning the screen | T3 sends `jar_hold_allowed(false)`, and `true` when it ends. The same switch turns lid gestures off (D-099, §15.7) | T3 |
| Lift refused | `World.lift_allowed()` also refuses by itself: before `session_ready` or `resumed` (which covers a catch-up), during a time-lapse or the demo, with a sheet open, during a place move, while covered by an opaque sheet, while a camera focus, the smell moment, a feed sequence, the spoon or a view's lid wait runs, while the lid is moving or rattling or anywhere but on the jar or on its spot, and during a hand feed (6C). A refused double tap on the jar does today's camera reset | `World` |
| Idle | No timer (ux; game-designer had proposed 60 s). The attention rule covers what it was for | |

### 15.7 The lid: `JarLid`

| Item | Rule |
|---|---|
| Which covers | The loose and tight screw lids only (`JarView.LID_COVERS`). The cloth cover has no lid gestures and no trip: a press on it orbits (D-104) |
| The trip, t from 0 to 2 | 0: on and screwed. 0 to 1: unscrewing, one turn counterclockwise seen from above, rising one thread pitch (4.2 mm). 1 to 1.25: lifted `lift_clear_m` (8.75 mm) more so the skirt clears the neck. 1.25 to 2: carried out to the counter's `Spot_Lid` (xz (0.095, -0.085), art's Empty) on a 12 mm arc, and set down upright. The lid comes off on the counter only (D-093, D-096). `JarLid.set_extras()` reads `unscrew_turns` (1.0), `thread_pitch_m`, `seat_gap_m` and `lift_clear_m` from the lid's GLB extras, so art can retune them with no code change. The resting lid takes `Spot_Lid`'s whole transform. Art dropped the 25° yaw, so the lid rests with none (art §24.1, ed18a52, D-104); a yaw added to the Empty later would show with no code change |
| States | `on` (t = 0), `opening`, `off` (t = 2), `closing`. `World` emits `Bus.lid_changed(state, cause)` on each change. `cause` is `player` (a twist or a carry, and the 0.5 s screw-on that follows a seat, `jar_lid.gd:338`), `assist` (a tap or `lid_requested`), `auto` (a holder's trip, the mold close, the place close, a canceled feed) or `snap` (the background, a dropped feed) |
| Holders | `player` (until the player closes it), `view` (a camera preset that looks in from above, D-079), `spoon`, `smell`, `feed_moment`. The lid goes off when any holder asks, and comes back on when the last one lets go. A holder's own animation (the spoon's dip, the wisps, the flour dust) waits for `off`. Smell and surface use a lid that's already off and leave it off, because the player still holds it |
| A view that needs the lid off | A camera preset whose poses can't see the starter past the lid holds it as `view`. The camera leaves once the lid is **`LID_LEAD_T` = 1.5** along its trip (lifted clear and on its way), so the lid is out of the way before the camera passes the rim (D-104; checked frame by frame in `test_lid_sight.gd`). On release the camera goes first, and the view lets go once the camera's line to the starter no longer crosses the lid's zone (at once with reduce motion). At mold or in an empty jar no view takes the lid off: such a view becomes the mold close-up |
| The player's twist | A horizontal drag on the lid on the jar, like a real screw lid: the front edge moving right opens it, at 1.5° of turn per pt (ux §23.6). It scrubs 0 to 1 and stays where it's let go. A thread tick every 45° (8 per turn). Let go at one full turn, the lid comes free and arcs to its spot over 0.6 s (`ARC_S`) |
| Carrying it back (D-101 QA-P6-22) | A drag from the resting lid scrubs 2 to 1 along the path's screen projection, from its spot to the seated lid. Let go **within 30 pt** (`SEAT_PT`) of the seated lid's place on screen, it seats on the mouth at 1; anywhere else it goes back to its spot in **300 ms** (`CARRY_BACK_S`, the seat takes the same). If no twist comes **within 1.0 s** of seating (`AUTO_SCREW_WAIT_S`), it screws itself on in **0.5 s** (`AUTO_SCREW_S`). Or the player twists it the other way, 1 to 0 |
| The assist (D-101 QA-P6-17) | A single tap on the lid (after the double tap window, §15.2), the "Put lid on" pill (`LID_BTN_CLOSE`, `lid_requested(false)`), or a 6C "do it for me" (`lid_requested(true or false)`) finishes the trip in its direction: from `on` it opens, from `off` it closes, and a partial trip finishes the way it was going. The whole trip takes **0.8 s** (`ASSIST_S`, ux §23.6), half to unscrew or screw and half to carry. Opening adds the player as a holder, closing removes them. A tap's assist also sends `starter_tapped(&"glass")` (D-101). `lid_requested` works whatever `jar_hold_allowed` says (D-099), and on a held jar it puts the jar back first |
| Automatic trips (D-101 QA-P6-17) | A holder's own trip (smell, inspect, a view, the feed moment) and the mold and place closes: **0.7 s**, 0.35 s to unscrew plus 0.35 s to carry. The assist's 0.8 s and this 0.7 s are different trips and keep their own constants. Smell and inspect take about 0.2 s longer than the old 0.5 s lift, until ux and art time it. Reduce motion: a cut with its sound |
| Refused | Opening while locked, which is moldy or the empty jar (D-093): a tap or a twist rattles the lid 3° and back over 200 ms instead. Any lid gesture (a twist, a carry, a tap's assist) while a non-player holder holds it, while the lid moves by itself, while the jar is held or moving, with a sheet open, during a time-lapse or a place move, during a camera focus, while covered, or while `jar_hold_allowed` is false. With the jar on the counter, a press on the lid then orbits and a tap on it tinks like the glass (D-099). During a hand feed, closing before the `close_lid` step (`World` reads the step from `hand_feed_changed`, 6C) |
| Mold | When `state_changed` brings `moldy` and the lid isn't on, or is opening, `World` closes it at once with `force_close()`: cause `auto`, every holder cleared (D-101). T3 shows the mold sheet after `lid_changed(&"on")`, with a 3 s cap that should never fire (D-101, game-designer) |
| Place | A place move closes the lid first (`force_close()`, cause `auto`) and waits for it (§15.6) |
| Not saved | On at launch. `APPLICATION_PAUSED` and `WM_CLOSE_REQUEST` snap it on (`snap_on()`, cause `snap`, no sound) and clear every holder (spec v1.2 §21.5, mechanics §14). **One exception, D-094:** while a hand feed is open, the lid stays as the player left it and is snapped on only if the feed is dropped on return (§16.5) |
| The sim | The cover stays the place's cover (`loose_lid`, the only MVP cover, mechanics §3.2) whether the lid is screwed, off, or between. The scientist confirmed the difference is negligible over the minutes it's off. `JarLid` never touches `EnvironmentState` |
| Sound (D-099) | `JarLid` records events as t crosses them; `World` drains them each frame into `JarAudio.on_lid()`: `lid_thread_tick_1` to `_4` (every 45°, at most one per 30 ms), `lid_free` (one turn, going up), `lid_snug` (screwed on), `lid_set` (seats on the mouth), `lid_rest` (lands on its spot, sound-designer's addition) and `lid_rattle` (with its two knocks). Every cause sounds but `snap`. A reduce-motion cut makes one event for where it ends. QA-P5-8's `lid_set` timing fix folds in here |
| Haptics (D-099) | Through `Bus.feedback`, with `JarAudio` quiet so nothing plays twice; `Session` plays the pulse. `tick` for each thread click and `lid_free` and `lid_snug`, on the player's and the assist's trips only (an automatic trip sounds but doesn't buzz). `tick` for each of the rattle's two knocks |

### 15.8 Bus signals (6B)

T1 added these seven to `bus.gd`: six in the 6B contracts commit (3ce57af), and `jar_hold_zoom_changed` with the coach flag (b48d97f, D-099). LINT-13 checks the names and argument counts.

| Signal | Direction | Meaning |
|---|---|---|
| `jar_hold_requested(held: bool)` | ui to view | The hold bar's Put back, the Inspect sheet's "Pick it up", the attention rule |
| `jar_hold_nudge(action: StringName)` | ui to view | The hold bar: `turn_left`, `turn_right`, `zoom_in`, `zoom_out` |
| `jar_hold_changed(state: StringName)` | view to ui | `on_counter`, `lifting`, `held`, `setting_down`. T3 swaps the bars on `lifting` and on `on_counter`, and sends the counter's jar region back at `setting_down` (D-101) |
| `jar_hold_allowed(allowed: bool)` | ui to view | False while the tour, or any card moment, sheet, smell, inspect or feed sequence, owns the screen. Lid gestures follow it too (D-099) |
| `jar_hold_zoom_changed(can_zoom_in: bool, can_zoom_out: bool)` | view to ui | On `held` and on each change while held, so the hold bar dims Closer and Farther (D-099, ux §23.4). A bool pair, not a zoom number, because `CLOSE_M` can stop Closer before 3× |
| `lid_requested(open: bool)` | ui to view | The lid's assist from a button |
| `lid_changed(state: StringName, cause: StringName)` | view to ui | `on`, `opening`, `off`, `closing`, with the cause (§15.7). T3 shows "Put lid on" while it isn't `on`. A hand feed commits only on `on` with cause `player` or `assist` (§16.5), so a snap or an automatic trip can never apply a feed |

### 15.9 Budgets (iPhone 13 Pro)

| Budget | Target | Basis |
|---|---|---|
| Held, zoomed to 3×, turning | 60 fps: max frame 16.7 ms over 2 s, at most 1 frame over 20 ms, at `scaling_3d_scale` 0.75 | The interacting target (§11) |
| Held, idle | 30 fps after 3 s, as on the counter | D-084 measured 30.3 to 30.5 fps idle on the counter |
| Draw calls | No new 3D draw calls in 6B (the same meshes; `Counter` changes parent, not mesh). 30 in total | 8 3D draw calls measured idle |
| Triangles | Under 16k visible | Art's 6B jar: `Jar_Glass` 4,728 (the thread adds 696), the lid 3,072, `Starter_Liner` cut from 2,304 to 384 (art §24) |
| Texture memory | Art's 8 MB for the scene | About 6 MB with the wrap-around side mask (§15.4) |
| CPU | Only while lifting, held or moving: one `JarHold.step`, one `Transform3D`, 2 to 4 uniform sets. Nothing runs when the jar is on the counter and still | |
| Battery | Held idle counts as idle. Target unchanged: at most 3% in 15 min (OD-52) | |

- **The risk is fill rate when zoomed.** At 3× the glass front, glass back, liner and starter each cover most of the screen, about 4 full-screen layers, and Tier B's front pass is the costliest (4.76 ms p50 at the home framing on the Mac, Mac estimate). If the 13 Pro misses the target, the first fallback is Tier A glass past 2× zoom (T2, art signs off the look), not a lower 3D scale.
- The lift, set-down, turn and zoom send `interaction_started` and `interaction_ended` like the orbit, so the frame cap rises while they run.
- Measured on the phone with the dev overlay's frame line at the end of 6B, labeled "iPhone 13 Pro (device)". A Mac `--perf-log` capture comes first (PERF-6B-mac), labeled "Mac estimate", so a regression shows before the phone run.

### 15.10 Tests (6B)

| Id | What | Where |
|---|---|---|
| HOLD-01 | `JarHold`: the four states, `k` easing, an unbounded turn, the set-down's short way to 0, `snap_down()`, the reduce motion jumps | T2 unit |
| HOLD-02 | `hit_test()` in jar space: a ray at the lifted and turned jar hits; the same ray at the old place misses. The `lid` and `lid_rest` results | T2 unit |
| HOLD-03 | Double tap routing: both presses in the jar's rect + 8 pt lift it, one press outside goes home, held it puts back anywhere; the first tap pokes once and the second sends no `tapped`; a first press on the jar during orbit inertia stops the camera, and a second press on the stopped jar lifts it, each press judged by the rect at its own press. "A hand feed ignores it" is tested in 6C, when the hand feed exists (D-104) | T2 unit |
| HOLD-04 | A tap then a drag within 300 ms is never a double tap; a press on a `STOP` button never reaches the gestures, and breaks a pair in progress (`break_pair()`, D-101 QA-P6-21) | QA integration |
| HOLD-05 | Every trigger in §15.6 while held: put back first, then the request; `attention` waits for `on_counter` and 600 ms. Also the two-tap path, Inspect then "Pick it up" (ux §23.8): one lift, after `sheet_closed` | QA integration |
| HOLD-06 | `APPLICATION_PAUSED` snaps the jar back and the lid on; `FOCUS_OUT` changes nothing | T2 unit, QA integration |
| HOLD-07 | Zoom to a point: P's screen position moves under 0.5 px over a pinch; the camera never gets closer than `CLOSE_M` to the jar's outside, also when the pinch misses the jar; the target stays in the jar's box. The rig's screen ray lands under 0.5 px from the finger with the frame shift on, and a canary shows `Camera3D.project_ray_normal()` is still off there (D-102) | T2 unit (`test_world_hold.gd`) |
| HOLD-08 | Holding changes nothing in the sim: 10 minutes under `FakeClock` with lifts, turns, zooms and put-backs, against 10 minutes untouched, give byte-equal saves (BT-20's method) | QA integration |
| LID-01 | `JarLid`: holders, the trip, the states, the assist from each state, the refusals (mold, holders, held, sheets) | T2 unit |
| LID-02 | A drag that starts on the lid never orbits, even after leaving it | QA integration |
| VIS-6B | Captures: lifted, turned 90° and 180°, zoomed 3× on the band, the resting lid; the wall sweep for held targets with 0 misses (art's run: 0 misses, §15.5) | art, T2 |
| PERF-6B | §15.9 on the phone | QA, manual |
| PERF-6B-mac | A `--perf-log` capture on the Mac, held at 3× while turning, labeled "Mac estimate", before the phone run | QA |
| LINT-16 | No `project_ray_normal(` or `project_local_ray_normal(` in code under `src/` outside `src/view/orbit_camera.gd`; comments and strings are skipped (D-102, ADR-019) | QA, `tests/lint/test_lint_16_screen_rays.gd` |
| AC-21.5 | `jar_lift` and `jar_set_down` map to `jar_lift.wav` and `jar_set_down.wav`, played from `JarHold`'s state changes (D-104) | QA |

## 16. 6C: Feed by hand (D-088)

> **6D supersedes part of this section** (§17, D-115). The step machine (§16.1), `FeedDraft` and `FeedBounds` (§16.2), the 6C signals and `begin_hand_feed()` (§16.6), the whole grams and the feed sheet go. Rule 2 (§16.3), real time (§16.4) and the endings, resume and kill safety (§16.5) still hold. 6D's wave 3 deleted the 6C code (T1, 0135504, §17.9).

The player opens the lid, deals with any hooch, discards down to what they keep, weighs flour and water on the kitchen scale, adds them, stirs, slides the band, and closes the lid. The sim gets the grams actually measured, once, when the lid goes back on. Inputs: game-mechanics §15, the scientist's spec §21 and `cap_hand_feed()` in the reference model, ux-design §23, art §24.

### 16.1 Where the hand feed lives

| Piece | Where | Track | Saved |
|---|---|---|---|
| `FeedDraft`: the step and the grams measured so far | `src/sim/feed_draft.gd`, pure | T1 | **never** |
| `FeedBounds`: the scientist's caps, mirroring `cap_hand_feed()` | `src/sim/feed_bounds.gd`, pure | T1 | |
| What the jar shows mid-feed | `VisualMapper.during_feed()`, pure | T1 | |
| `HandFeedFlow`: the step order, the back rules, when Next is allowed, ✕, the commit. It owns the one draft | `src/ui/feed/hand_feed_flow.gd` | T3 | |
| The step panel, the scale reading, each step's "do it for me", the soft notes | `src/ui` | T3 | |
| The props (scale, flour bag, scoop, water jug, spoon), each step's 3D gesture, the mid-feed render | `src/view/hand_feed_view.gd`, `world.gd`, the shaders | T2 | |
| The commit | `Session.apply(draft.to_action())`, once | T3 calls it | as any feed |

**Why the step machine is in the UI and not in `Session`:** it holds nothing that should survive. With the draft only in a UI node's memory, a kill can't apply half a feed, because there's nothing to apply: no save field, no recovery code, no version bump. `Session` stays the only mutator, and the commit is an ordinary `apply()`.

**Away from the counter (ux §24.12, D-095).** When the jar is on the window sill, in the proofing box or in the fridge, `World` stages the hand feed on the counter set: a crossfade to the counter with the scale, and back at the end. It's view-only, like the time-lapse: no `SetEnvironmentAction`, so the sim's place, temperature and the info line stay the real ones. It reuses the place move's set switch with the cut instead of the lift.

The steps (game-mechanics §15): `open_lid` (skipped when the lid is already off), `hooch` (only when `FeedPreview.hooch_step`), `discard`, `flour`, `water`, `stir` (with the scrape-down), `band` (optional), `close_lid`. The jar stays on the scale for the whole feed. The back rules are the designer's: discard stays open until flour goes in; flour and water are add-only, and the player can move between them until stir; everything locks after stir; ✕ cancels with no confirm.

### 16.2 `FeedDraft` and the bounds

| Field | Type | Unit | Notes |
|---|---|---|---|
| `step` | StringName | | One of the eight steps above |
| `jar_g` | float | g | `mass_g` when the feed began |
| `hooch_g` | float | g | The reference model's `hooch_g(s)`, about 0.3 × `hooch` × `mass_g` (spec §21) |
| `hooch_poured_g` | float | g | Hooch poured off so far, 0..`hooch_g` |
| `hooch_choice` | StringName | | `pour_off` or `stir_in` |
| `kept_g`, `flour_g`, `water_g` | float | g | What the player measured. Whole grams in `to_action()`, with one exception (D-113): a keep-all of a jar whose weight isn't whole applies its exact weight (37.8 g applies while the scale shows 38 g) |
| `flour_id` | StringName | | One flour per hand feed (a canonical id) |
| `target` | `FeedAction` | | The suggested amount, shown as a marker on the scale, never required |
| `stir` | float | 0..1 | Mixing progress. The sim has no mixing term |
| `band_k` | float | 0..1 | Where the player slid the band, or -1 when skipped |
| `reason_key` | StringName | | Set when `begin_hand_feed()` refuses (§16.6) |

Methods, all pure: `available_g()` (`jar_g`, less the hooch poured off), `set_kept(g)`, `add_flour(g)`, `add_water(g)` (each clamps through `FeedBounds` and returns the grams accepted), `pour_hooch(g)` and `finish_hooch()` (the Hooch step: any pour makes the choice `pour_off`; Next stirs it in before any pour, or pours the rest), `apply_input(step, amount)` (one entry for `Bus.hand_feed_input`: it ignores a step that isn't the current one and returns the grams accepted), `can_advance() -> StringName` (`&""`, or the key of what Next waits for), `limit_key()` (the note for the bound the current amount sits on), `bound_g(note_key)` (that note's `{grams}`, whole), `notes() -> Array[StringName]` (the soft notes), `back_step()` (where ‹ goes, or `&""`), `scale_g()` (whole grams on the scale at this step), `target_g(step)` (the whole-gram target of a gram step, so "Do it for me" lands exactly on it, D-109), `to_action() -> FeedAction`, `copy()`. The assists land on whole grams, `round()` half away from zero: the quick path's 34.8 g of water becomes 35. Presets keep their exact water, so 6A's amounts and the golden traces don't move.

`FeedBounds.cap()` returns a `PackedFloat64Array` of 64-bit floats, not a `Vector3` (D-109): `Vector3` is 32-bit in this build (37.123456789012345 comes back as 37.1234550476074), so it could never match `sim.py` to HF-01's 1e-9.

The bounds (spec §21.4, game-mechanics §15.4). `FeedBounds` mirrors `cap_hand_feed(jar_g, kept, flour, water)` exactly: the caps in the order keep, flour, water, and the same float operations in the same order (`f * hyd_min / 100.0`, never `f * 0.5`), so a seeded sweep can compare the results exactly (the scientist). DIFF-01 checks V22 to V26.

| Amount | Bound |
|---|---|
| Keep | 5 g to min(100 g, the jar after pour-off, `mass_g − hooch_g`). Fewer than 5 g in the jar: keep all of it |
| Flour | max(10 g, 0.5 × keep) to (200 − keep) ÷ 2, in whole grams (97 g at a 5 g keep, 75 g at 50 g) |
| Water | 50% to 150% of the flour, and never past a 200 g total: after a 5 g keep and 97 g of flour, the water stops at 98 g |
| Total | At most 200 g, through the water's top. 50 g is a visual floor that only the UI's Next waits on; it isn't in `cap()` or `validate()` (the sim is fine at 20 g, spec §21.4) |
| Soft note, never a block | A ratio outside 1:1 to 1:10 |
| Next waits (UI) | Discard: above 100 g kept. Water: under 50%, or a total under 50 g |

`FeedAction.validate()` moves to these bounds in 6C (D-094) through `FeedBounds.check()` (`data-models.md` §4.2), so no feed inside them is refused at the lid. Its keep top is min(100 g, `mass_g`), the sim's own limit, so 6A's keep-all of the whole jar (D-090) still passes. The 6A amounts at 60%, 100% and 125% all fit: the most flour is 85 g at a 17 g keep (1:5:5 at 60%), under its 91 g cap. The 155 g cap goes. The golden traces (26 once the scientist's T25 and T26 merge with QA's regenerated set) and V1 to V26 must not change; T1 shows they don't.

### 16.3 What the jar shows mid-feed (rule 2)

`VisualMapper.during_feed(s, env, draft) -> VisualParams` is `from_state(s, env)` with the draft's effects on top. New `VisualParams` fields (T1, in `UNIFORMS`):

| Field | Unit | Range | Meaning |
|---|---|---|---|
| `feed_active` | bool | | False outside a hand feed, and every field below is then 0 |
| `feed_flour_m` | m | 0..0.03 | The dry flour layer on top, from `flour_g` over the jar's inner area |
| `feed_water_m` | m | 0..0.03 | The water layer |
| `feed_mix` | | 0..1 | `draft.stir`: 0 in layers, 1 one paste |

`level_m` follows the kept grams after the discard, and `hooch_depth` is 0 after a pour-off. At `feed_mix` 1 the result must equal `from_state()` of the state right after the feed, within 0.001 per field (a T1 test), so the commit can't pop. `feed_u` only shapes the rates after the feed, so the look right after it shouldn't depend on it; T1's test confirms that with a fixed `feed_u` of 0.5.

Rule 2 holds: everything the jar shows mid-feed is a pure sim function of the real state plus the player's own measured action. The band is the player's marker: it shows `draft.band_k`, and after the commit it eases to the true level as today.

**Who shows what.** T3 calls `Session.feed_draft_visuals(draft)` and sends `Bus.hand_feed_changed(draft, visuals)`. From the first `hand_feed_changed` until `hand_feed_ended`, `World` shows only those visuals; `state_changed` visuals are stored but not shown. T3 sends `hand_feed_changed` again on every `state_changed`, so the starter under the flour keeps breathing with the real state.

### 16.4 Real time during the feed

- The sim keeps stepping on the 60 s grid, and autosave runs as usual. The draft is never in a save.
- `jar_g` and `hooch_g` are taken when the feed begins. The commit caps again with `FeedBounds` against the state at that moment, so a few minutes of hooch growth can't make the action invalid.
- The feed applies at `grid(now)` when the lid goes back on: the time the player finished, never backdated.
- Events and the return summary wait while the flow is open, as with an open sheet. Mold is the exception: if a step makes `can_feed` false, the flow ends at once with nothing applied, the lid closes, and the normal mold card shows (the scientist: no new copy). `apply()` would refuse a moldy feed anyway (`MOLD_FEED_BLOCKED`), so there are two guards.

### 16.5 How a hand feed ends, and the background (D-094)

**Where the draft lives:** in `HandFeedFlow`'s memory only, as its one `FeedDraft` instance (T3). Nothing about it is in the save, in settings, or anywhere on disk. A suspended app keeps its memory, so a short background loses nothing, and a kill loses the draft by construction.

**How the 10 minutes are measured across a suspend.** By `Session`'s own clock rules (§5.3), never by T2 or T3 reading a clock (hard rule 1). On return, `Session.resumed(summary)` carries the catch-up span, and one pure helper decides, so the UI and the view always agree:

`FeedDraft.survives_resume(summary: CatchUpResult) -> bool` (T1) is true when `summary.reanchored` is false and `summary.to_unix - summary.from_unix < FeedDraft.RESUME_MAX_S` (600).
- `from_unix` is the sim time `on_background()` saved: the grid point at or before the background. `to_unix` is `grid(now)`, not the real time of the return: `CatchUp.run` sets `to_unix` to `state.sim_time_unix` after stepping to `Sim.grid(to_unix)` (D-110). So the span runs from grid point to grid point, always a whole number of minutes. The real absence plus the background's offset into its minute, minus the return's, can read up to 59 s long or short. **An absence of 9:00 or less always resumes, and 10:00 or more always drops** (the edges are unchanged). From 9:01 to 9:59 it depends on the seconds at both ends. The 10 minutes is a comfort window, so this is accepted rather than adding a second clock. HF-06 pins a span of 540 s, the longest whole-minute span that resumes.
- A clock that went backwards gives a `hold`, an empty span, so the feed resumes. A reanchored clock (a large jump, §5.3) drops the feed, because the time away is unknown.
- 10 minutes is far under the 2 h worker-thread catch-up (§11), so a feed that survives always resumes on the synchronous path, and a worker-thread resume always drops it.

**What each side does around a background:**

| Moment | `HandFeedFlow` (T3) | `World` (T2) |
|---|---|---|
| `APPLICATION_PAUSED` or `FOCUS_OUT` | Marks itself suspended and keeps the draft. Ignores `state_changed` until `resumed` | Keeps the jar, the props and the lid as they are (the §15.7 exception). The jar is never held during a feed |
| `WM_CLOSE_REQUEST` (a desktop quit) | Drops the draft | Nothing to do: the process ends |
| `resumed(summary)`: `survives_resume` true, not moldy | Resumes at the same step with the same grams, and sends `hand_feed_changed` with fresh visuals for the minutes away | Shows them. The lid is where the player left it |
| `resumed`: `survives_resume` false | Ends with `expired` and shows the "nothing changed" toast | Runs the same helper on `resumed` and cuts at once to the stored visuals, with the lid snapped on (cause `snap`) and the props gone, before any time-lapse starts. The later `hand_feed_ended(&"expired")` is then a no-op |
| `resumed`: moldy after the catch-up | Ends with `mold`. No toast; `mold_found` shows after `lid_changed(&"on", ...)` | Crossfades to the stored visuals and closes the lid (cause `auto`) |
| A kill, or the OS ends the suspended app | Gone with the process | At relaunch: the saved state, the lid on, the jar on the counter. No toast, because nothing records that a feed was open |

Why both sides run the helper: `World` and T3 both listen to `resumed`, in an order nothing guarantees. With the same pure function on the same `summary`, the order doesn't matter, and the jar never shows a half-done feed under the time-lapse.

**The lid exception, and why it's safe.** Spec §21.5 and mechanics §14 and §15.5 now carry it (D-096). During a hand feed, `World` defers that to the moment the feed is dropped. A resumed feed then finds the lid where the player left it, which is what "resumes at the same step" needs. Putting it on and reopening it would add a trip, and at `close_lid` it would be ambiguous. On the science: uncovered, `dryness` grows about 0.003 per 10 minutes (spec §21.5), the commit resets it to 0, and a dropped feed snaps the lid on before the player sees the jar. No save ever holds the lid off. The sim keeps the place's cover (`loose_lid`) the whole time, and never switches to `cloth` while the lid is off (the scientist).

**Every ending:**

| `hand_feed_ended(ending)` | What applies | The jar | The player sees |
|---|---|---|---|
| `applied`: the lid reaches `on` at `close_lid` with cause `player` or `assist` | The flow moves to `done`, then `Session.apply(draft.to_action())` once, then `hand_feed_ended(&"applied")` | `World` shows the stored post-feed visuals at once; they match the draft's last look | The result line and the journal entry, as for any feed |
| `canceled`: ✕ | Nothing | A 0.3 s crossfade back to the stored visuals, as it was (`World.ENDING_FADE_S`, ux §24.8, D-114); the lid closes (`auto`) | The "nothing changed" toast, with no confirm (mechanics §15.5) |
| `refused`: `apply()` refuses | Nothing | As for `canceled` | The reason, as today |
| `mold`: `can_feed` turns false mid-feed or in a resume's catch-up | Nothing | As for `canceled` | `mold_found` once the lid is on. No toast |
| `expired`: back after 10 minutes or more, or after a reanchor | Nothing | A cut to the stored visuals, the lid snapped on | The "nothing changed" toast |
| A kill or a crash (no signal) | Nothing: the draft only lived in memory | The last autosave plus catch-up | The usual return summary, no toast |

- **No double apply.** The flow leaves `close_lid` for `done` before it calls `apply()`, so a second `lid_changed(&"on", ...)` finds no open draft.
- **Determinism.** The feed's one random draw (`feed_u`) happens inside `apply()` from `sim_rng`, as for every feed. Same save, same measured grams, same commit time: same result.
- **Save and resume.** No new save field and no version bump. A kill restores the last autosave and catches up.
- **The commit is all or none on disk.** `apply()` saves synchronously before it returns or emits anything, and the state, the journal and the history are one payload in one file, written to `save.tmp` and renamed over `save.json` (`SaveStore`, tested against real kills by SAVE-21). A kill during or after the commit leaves the whole feed or none of it (HF-07c).

### 16.6 Bus and Session additions (6C)

| Signal | Direction | Meaning |
|---|---|---|
| `hand_feed_changed(draft: FeedDraft, visuals: VisualParams)` | ui to view | At the start, on every draft change, and on every `state_changed` during the feed |
| `hand_feed_input(step: StringName, amount: float)` | view to ui | A gesture's proposal: grams removed in `discard`, grams added in `flour` and `water`, progress added in `stir`, the band's level 0..1 in `band`. T3 clamps it through the draft and answers with `hand_feed_changed` |
| `hand_feed_ended(ending: StringName)` | ui to view | `applied` (sent after `apply()`), `canceled`, `refused`, `mold` or `expired` (§16.5). `World` goes back to the `state_changed` visuals the way the ending says, and the props leave |

| `Session` call (read-only, T1) | Returns |
|---|---|
| `begin_hand_feed(flour_id, hydration_pct = 100.0, target_amount_id = &"") -> FeedDraft` | A fresh draft from the live state, with the suggested target from the amounts table. When refused, only `reason_key` is set, checked in this order: `REASON_NOT_READY` (not booted, catching up, in the demo), `REASON_EMPTY_JAR`, `MOLD_FEED_BLOCKED` (`GameAction.REASON_MOLDY`), then `REASON_FLOUR` for a flour id that isn't canonical (D-113). The first that applies wins |
| `feed_draft_visuals(draft) -> VisualParams` | `VisualMapper.during_feed()` on the live state and environment |
| `FeedDraft.survives_resume(summary) -> bool` (pure, not a Session call) | §16.5. T2 and T3 both call it on `resumed` |
| `preview_feed(draft.to_action())` | Exists already. The forecast for the result line |

**The journal line (narrative).** A feed whose grams match no amount at any hydration preset (within 1 g each) logs `JOURNAL_LOG_FEED_GRAMS` (or `_GRAMS_AT_PEAK`) with `keep_g`, `flour_g` and `water_g` in whole grams, because a ratio like 5:97:98 doesn't fit `{ratio}`. T1 picks the key in `Session._feed_entry()` with one helper, `FeedAmounts.matches_any(feed)`, the same test as the sheet's "Last time" option. The entry's `data` already stores the grams (`data-models.md` §6). A rescue feed keeps `JOURNAL_LOG_FEED_RESCUE` whatever its grams: that line has no placeholders, so it reads right for any amount and ignores its args (game-copy §11). There's no `_GRAMS_RESCUE` key. So `_feed_entry()` checks rescue first, then `matches_any()`, then picks between today's keys.

**`matches_any()`'s rule (D-110, D-113).** It reads only the feed's grams, with flour types aside, so no save field is needed. For some amount at some hydration preset: flour and water are each within 1 g of the amount's (`MATCH_TOLERANCE_G`), and the keep is within 1 g or smaller. Smaller covers a keep-all of a jar lighter than the amount's keep (32 + 50 + 50 when the amount keeps 50), so **every quick feed matches**, keep-all included, and always logs its ratio and never adds a "Last time" option. A hand feed with an amount's flour and water and a smaller keep (20 + 50 + 50) also matches. Its journal line stays true, because `{ratio}` comes from the feed's own grams ("1:2.5:2.5", "Kept 20 g"). Only a hand feed whose flour or water match no amount logs the `_GRAMS` key.

**Sound and haptics (D-111, D-112, D-114).** The `feed_target` haptic moment is sent by `HandFeedFlow` on `Bus.feedback`, once per crossing from any source, and `JarAudio.FEEDBACK` maps it to `scale_beep`, so exactly one beep plays (not from `HandFeedView`, as D-112 first worded it). The stir circles (`stir_circle_1`, `_2`) and the scrape (`feed_scrape`) play from the 3D side through `JarAudio`; `feed_hold`, `feed_tick` and `feed_bound` play no sound. `JarAudio.SNUG_CLEAR_S` (0.05 s) keeps the settle's `band_snap` clear of `lid_snug`.

No new mutator: the commit is `apply()`. The compact sheet keeps its fixed amounts: "Mix" becomes "Do it for me" (today's `FeedMoment` sequence, unchanged), "By hand" starts the flow, and game-designer's "Last time" option previews `last_feed_action()` through `preview_feed()`, so it needs no new call.

### 16.7 Tests (6C)

| Id | What | Where |
|---|---|---|
| HF-01 | `FeedBounds` equals `cap_hand_feed()` on V22 to V26 (V26: exact outcomes at the 50 g and 200 g totals, the scientist's e3f4e8b) and on a seeded sweep of 10,000 random inputs (DIFF-01 style), whose reference values come from `sim.py caps --seed N --count M` or `caps --in FILE` (JSON, the scientist's 085c321) | T1 unit, QA lint |
| HF-02 | `FeedDraft`: each setter clamps, the `can_advance()` keys, `notes()`, `to_action()` in whole grams (except a keep-all of a jar whose weight isn't whole, D-113), `apply_input()`, `pour_hooch()`, `finish_hooch()`, `back_step()`, `limit_key()` | T1 unit, T3 unit for the flow |
| HF-03 | `validate()` accepts every `FeedBounds` output and every 6A amount; the golden traces (T1 to T26) stay byte-equal and V1 to V26 pass | T1 unit, QA |
| HF-04 | No pop: `during_feed()` at `feed_mix` 1 equals `from_state()` after the feed within 0.001 per field | T1 unit |
| HF-05 | The draft is never saved: begin, measure, force `on_background()`, and the save file is byte-equal to a control run with no feed at the same `FakeClock` times | QA integration |
| HF-06 | A background mid-feed at every step, at grid + 59 s, back after exactly 9:00 (`FakeClock`; a span of 540 s, from grid point to grid point, D-110): the same step, the same grams, the lid as left, events and the return summary still waiting; then the commit applies the draft's grams | QA integration |
| HF-06b | The same, but at grid + 0 and back after exactly 10:00 (a 600 s span, the shortest that must drop, D-110), after a reanchor, and after a 3 h worker-thread resume: `expired`, nothing applied, `last_feed` and the journal unchanged, the lid on, the toast; no frame of the half-done feed under the time-lapse | QA integration |
| HF-06c | `survives_resume()` for spans of 0, 540, 599, 600 and 601 s, a `hold`, and a reanchor | T1 unit |
| HF-06d | Mold during a resume's catch-up: `mold`, nothing applied, `mold_found` after the lid is on, no toast | QA integration |
| HF-07 | A kill mid-feed (drop the session with no `on_background()`, then boot from disk): the state equals the control run | QA integration |
| HF-07b | A real kill at each step: a child Godot process (SAVE-21's `QaChild`) started with the debug-only `--qa-hand-feed=<step>` drives a hand feed to that step with the assists, prints `QA_HAND_FEED at <step>` and idles. The test SIGKILLs it and boots its save folder: the state equals the save from before the feed, and no file holds the draft | QA integration (the flag T1, the driver T3) |
| HF-07c | A kill at the commit: the same child with `--qa-hand-feed=commit` prints `QA_HAND_FEED commit` just before `apply()`, and the test SIGKILLs it 0 to 6 ms later. Every load is the whole feed (`last_feed` equals the draft's grams, one journal entry) or none of it, with 0 quarantined | QA integration |
| HF-08 | `FOCUS_OUT` alone mid-feed: the flow and the draft survive, a save is written, and the feed still commits | QA integration |
| HF-15 | A `snap` or `auto` `lid_changed(&"on", ...)` at `close_lid` never applies a feed | T3 unit |
| HF-09 | The commit: exactly one `FeedAction`, its grams equal the draft's, at `grid(now)`, one journal entry; a second `lid_changed(&"on")` applies nothing | QA integration |
| HF-10 | Mold mid-feed (fixture): the flow ends, nothing applied, the lid closes, the mold card shows | QA integration |
| HF-11 | Time passes: a 3-minute feed under `FakeClock` gives 3 grid steps, 3 `state_changed` and 3 re-sent `hand_feed_changed` | T3 unit |
| HF-12 | ✕ at every step: nothing applied, and the jar's visuals equal the stored ones | T3 unit, QA |
| HF-13 | `begin_hand_feed()` refuses, in this order, when not ready or in the demo, on the empty jar, when moldy, or for a flour id that isn't canonical | T1 unit |
| HF-14 | Every step's "do it for me" lands exactly on the target grams | T3 unit |
| PERF-6C | The props are 2,264 triangles and 8 draw calls with the scale's label, plus 1 for the pour stream while it shows (art §24.4, D-112; verified by `verify_glb.py` on `kitchen_props.glb`). The limits that bind are the feed set under 16k triangles with either cover (15,888 with the cloth, the largest) and the iPhone 13 Pro frame time at the 30 fps cap. At mid-stir the Mac counts 16,722 primitives in the frame, with the glass's two passes (D-114). The device check judges it | QA, manual on the phone |

## 17. 6D: Free feeding (D-115)

Feed opens the counter with the jar on the scale, and there is nothing to pick. With the lid off, the player pours out starter, pours flour from any bag, pours water and stirs, in any order and as often as they like. Twisting the lid on finishes the feed. The only limits are physical: the jar's capacity and a scrape that always stays. "Do it for me" repeats the last feed. The controls hide when a manual gesture starts, and a tap brings them back. Inputs: D-115, mechanics §16 (gd-6d), spec §22 v1.3 (sci-6d: §22.1 limits, §22.2 one action, §22.3 feed strength, §22.7 usual range and live line, §22.11 vectors and traces), ux §25 (ux-6d), ADR-020.

**What 6D replaces in §16.** §16.1's step machine, §16.2's `FeedDraft` and `FeedBounds`, §16.6's `hand_feed_changed` and `hand_feed_input` and `begin_hand_feed()`, the whole-gram rule (D-109, D-113) and the feed sheet. **What still holds:** §16.3's rule 2 (now through `during_jar()`, §17.5), §16.4 (real time during the feed), §16.5 (the endings, the background, the 10 minutes, the kill safety, the lid exception), and ADR-018's single commit.

### 17.1 Kept, changed, deleted

| 6C piece | 6D | Owner |
|---|---|---|
| The draft in the UI's memory, one `apply()` when the lid goes on with cause `player` or `assist`, never saved (ADR-018) | Kept | T3 |
| `survives_resume()`, the 10 minutes, `expired`, the lid exception during a feed (§16.5) | Kept, on `JarDraft` | T1, T2, T3 |
| The kill safety (HF-07, HF-07b, HF-07c) and `--qa-hand-feed` | Kept. The flag takes a point instead of a step (§17.10) | T1 flag, T3 driver |
| Mold blocks a feed: refused at the start, ended mid-feed by `state_changed` with `can_feed` false | Kept | T1, T3 |
| The counter staged away from the counter (ux §24.12), the props, the jar on the scale, `JarLid` and its causes | Kept | T2 |
| The endings `applied`, `canceled`, `refused`, `mold`, `expired` and `Bus.hand_feed_ended` | Kept. A lid put on with nothing done and no stir ends `canceled` with no toast. The ✕ toast shows only when the jar visibly reverts: some grams moved, or a stir (ux §25) | T3 |
| `FeedDraft` (steps, `can_advance()`, `back_step()`, `target_g()`, `finish_hooch()`) | Replaced by `JarDraft` (§17.2). Deleted in wave 3 (§17.9) | T1 |
| `FeedBounds` (ratio caps, `cap()`, `HAND_*` knobs) | Replaced by `FeedLimits` (§17.3). Deleted in wave 3 (§17.9) | T1 |
| `FeedAmounts`, `FeedAmount`, `data/feed_amounts.json`, `matches_any()`, `preview_amount()`, `amount_for()`, `get_feed_amounts()`, `FeedPreview.amount_id`, the `_GRAMS` journal keys | Deleted in wave 3 (§17.9). New entries never use the `_GRAMS` keys, which stay in the catalog for saved ones (§17.6). `FeedRecipe` and `data/feed_recipe.json` hold the first feed and the routine ratio (§17.4) | T1 |
| The feed sheet (tiles, "Last time", "By hand", Mix) | Deleted: Feed opens the counter | T3 |
| The step panel, the step dots, Next, ‹, the target marker and its catch pause | Deleted. The controls and the live line (ux §25) replace them | T3, T2 |
| The `feed_target` haptic and its beep | Deleted with the targets. T1 deleted the haptic in wave 3 (D-121). `scale_beep` stays only if ux keeps a tare beep | T1, T2 |
| The quick feed's Mix sequence (`play_feed_sequence`'s beats, `Bus.feed_skipped`, `FeedMoment`'s hooch, scoop, pour and stir beats) | Deleted. `Bus.feed_moment(&"settle")` stays, because the applied ending still settles (D-083). `Bus.feed_skipped` went in wave 3 (§17.9) | T3, T1, T2 |
| Whole grams in the action (D-109, D-113) | Gone. The action carries the draft's exact grams, and the scale and the journal round for display | T1 |

### 17.2 `JarDraft`: the jar's contents, not a step

`JarDraft` (`src/sim/jar_draft.gd`, pure, T1) is a new class, not a rewrite of `FeedDraft`, so the 6C flow kept working until T3 switched in wave 2. Wave 3 deleted `FeedDraft` (§17.9). It holds what is in the jar. The draft has no step: any op may follow any other.

| Field | Type | Unit | Notes |
|---|---|---|---|
| `jar_g` | float | g | `mass_g` when the counter opened, hooch included |
| `culture_hydration_pct` | float | % | `culture_hydration` when the counter opened. `hydration_pct()` reads it, and caps its result at `SimConstants.CULTURE_HYD_MAX` (10,000%), as `sim.py` does |
| `state_at_open` | `StarterState` | | A copy of the state when the counter opened, null on a refusal (T1, 684cc9b). `notes()` feeds a copy of it, and `hydration_pct()` reads its hooch for a stir-in. With no copy, the hooch comes from `hooch_g ÷ (0.3 × jar_g)` |
| `hooch_g` | float | g | `FeedLimits.hooch_g(s)` when hooch was visible (>= `CatchUp.HOOCH_VISIBLE`), else 0 |
| `hooch_state` | StringName | | `none` (no visible hooch), `on_top`, `poured` or `stirred` |
| `kept_g` | float | g | The starter from before the feed still in the jar. Starts at `jar_g`, includes the hooch until it is poured |
| `flours_g` | `Dictionary[StringName, float]` | g | Flour in the jar per bag, stirred and loose. Only ids with grams. Named `flours_g` so it can't clash with 6C's float `flour_g` while both exist |
| `water_g` | float | g | Water in the jar |
| `loose_flours_g`, `loose_water_g` | Dictionary, float | g | The part of each not stirred in yet, at most its total |
| `stirred`, `poured` | bool | | Any stir, and any pour-out (hooch included), with the lid off during this feed. `commit_kind()` and `body_changed()` read them. Neither goes into the action: every action resets the rise (spec §22), so a stir alone is an action of its own (§17.2, `to_action()`) |
| `bag` | StringName | | The selected bag: one of `bags`, the one the controls' Flour button pours. It is the last bag poured, by hand or by button, and starts at the plan's main flour (ux §25) |
| `bags` | `Array[StringName]` | | All four flours, in canonical order, from the first feed (D-116). The flour unlocks are journal lessons now, not a gate |
| `lid_off`, `was_opened` | bool | | T3 sets them from `Bus.lid_changed`. Pour, flour, water and stir need `lid_off` |
| `band_k` | float | 0..1 or -1 | The band where the player slid it. -1 means not moved. Any time, lid on or off |
| `plan` | `FeedAction` | | "Do it for me"'s targets, fixed when the counter opened (§17.4) |
| `last_limit` | StringName | | `full`, `scrape` or `&""`: the limit the last op stopped at, for the soft note |
| `reason_key` | StringName | | Set, and nothing else, when `Session.begin_feed()` refuses |

**Ops.** Each is pure and returns what it accepted, in the same unit. Each sets `last_limit`.

| Op | `Bus.feed_op` id | What it does |
|---|---|---|
| `pour_out(g)` | `pour_out` | Hooch on top leaves first, all of it (`hooch_state` `poured`, `kept_g` less `hooch_g`). The rest comes out of every part in proportion, `x / total` of each (kept, each flour, water, and the loose parts too), so the ratio doesn't change. It stops at the scrape: the total never goes under `SCRAPE_G`, and a jar at or under it pours nothing |
| `pour_flour(g)` | `pour_flour` | Adds to `bag`, loose, up to the room left (`capacity - total`) |
| `pour_water(g)` | `pour_water` | Adds water, loose, up to the room left |
| `stir_by(circles)` | `stir` | Sets `stirred`. Hooch on top is stirred in (`hooch_state` `stirred`). Mixes up to `circles × STIR_G_PER_CIRCLE` grams of the loose material, each loose part in proportion. A loose remainder under 0.5 g snaps to 0. `STIR_G_PER_CIRCLE` is a feel number (placeholder 40 g; T2 and ux tune it), not a sim number |
| `stir_to(k)` | `stir_to` | The same as a stir, but lands `mixed_k()` exactly on `k` (only up). The close stir and "Do it for me" ramp it to 1 |
| `pick_bag(id)` | `Bus.feed_bag_picked` | Only an id in `bags`. Returns whether it changed. T2 sends it when a hold on a bag starts, before that hold's first `pour_flour`. A tap on a bag never selects it (ux §25) |
| `set_band(k)` | `band` | 0..1 |
| `apply_op(op, amount)` | | The one entry for `Bus.feed_op`. An unknown op, or a lid-off op while the lid is on, accepts 0 |
| `pour_out_to_kept(g)`, `pour_flour_to(id, g)`, `pour_water_to(g)` | | The assists' exact landings: they set the value exactly (not by adding a difference, which can miss by an ulp), in the allowed direction only, inside the limits |

**Reads, all pure.**
- `total_g()`: kept, flours and water. The scale shows it, rounded half away from zero, from a tare taken when the counter opened (gd-6d, ux decides the display).
- `room_g()`, `flour_total_g()`, `loose_g()`, and `mixed_k()`: the stirred share of what was added, 1 when nothing was added.
- `body_changed()`: `poured` or `stirred`. Until then the starter under the loose layers is untouched (§17.5).
- `ratio_parts() -> PackedFloat64Array`: `[1, flour ÷ kept, water ÷ kept]`, 64-bit.
- `hydration_pct()`: the jar's, all water over all flour with the kept starter split by `culture_hydration_pct` (sci-6d). It mirrors `jar_hydration()` in `sim.py` (spec §22.7) and equals the `culture_hydration` `Sim.feed()` would store for `to_action()`, hooch stir-in included. T1 uses the same expression, and a test pins the two equal.
- `shares() -> Dictionary[StringName, float]`: each flour's share of the flour added.
- `notes() -> Array[StringName]`: `FeedLimits.notes(s, to_action())` (§17.3), only once something was added. The draft keeps the opening state's copy for it.
- `next_hint() -> StringName`: the usual next move from `plan` against the jar: `open_lid`, `pour_out`, `pour_flour`, `pour_water`, `stir`, `close_lid`, or `&""`. The rule is gd-6d's (mechanics §16), and it never blocks.
- `commit_kind() -> StringName`:
  - `feed`: flour was added.
  - `adjust`: no flour, but starter or hooch was poured out, water was added, or the jar was stirred.
  - `none`: nothing changed and no stir.
- `assist_ops() -> Array[Dictionary]`: "Do it for me" from where the jar is now, each `{op, flour_id, to}` in order: `open_lid`, `pour_out` (to the plan's keep, only down), `pour_flour` per plan flour (only up), `pour_water` (only up), `stir_to` 1, `band`, `close_lid`. It skips what is already at or past its target (gd-6d). Hooch: a plan with `stir_in` stirs first, `pour_off` pours first.
- `to_action() -> FeedAction` (null for `none`):
  - `kept_g`, `flour_g` (a copy of `flours_g`, possibly empty) and `water_g`, exactly as held, with no rounding. Every gram counts as mixed: the sim stores no mixing field (sci-6d).
  - `hooch_choice`: `pour_off` for `poured` or `none`; `stir_in` for `stirred`, and for `on_top` too, because hooch left on top is still in the jar's mass.
  - A stir alone is `kept_g` = the jar, an empty flour map and no water. A pour-out alone is a smaller `kept_g` and nothing added. `Sim.feed()` resets the rise, peak, hooch and dryness for both and, with no fresh flour (feed strength 0), nothing else (spec §22.2).
- `copy()`, `is_refused()`, and `static survives_resume(summary)`, the same rule as §16.5.

**Why proportional pour-out.** A spoonful of a mixed jar is a smaller copy of the same feed, and `Sim.feed()` gives the same result for the same ratio (spec, V23). So the action can carry the grams left, not a history of pours, and the sim stays exact. Loose layers come out in proportion too. That's a simplification of a dry cap on top, accepted by gd-6d.

### 17.3 Limits: `FeedLimits` (replaces `FeedBounds`)

`src/sim/feed_limits.gd`, pure, T1. The numbers are sci-6d's, in `SimConstants`.

| Limit | Value | Where |
|---|---|---|
| Capacity | `JAR_CAPACITY_G` = 200 g of contents. It moves to `ContainerProfile` when a second container ships (P2) | Pours stop at it. `check()` |
| Scrape | `SCRAPE_G` = 5 g of the **total** contents, made of whatever is in the jar (sci-6d). A jar holding 5 g or less pours nothing | `pour_out()`. `check()` |
| The sim's own floor | `Sim.feed()` keeps at least 0.001 g of culture (spec §22.1, down from 1 g), so the sim's mass always equals the scale. §22.1 also guards `culture_hydration` to at most 10,000% and the effective hydration to 1..1000 | the sim |
| Usual range (soft notes only) | Flour ÷ kept from `USUAL_RATIO_MIN` 1 to `USUAL_RATIO_MAX` 10, the jar's hydration from `USUAL_HYD_MIN` 60 to `USUAL_HYD_MAX` 125 %, inclusive | `notes()` |

- `check(action, state) -> StringName` is what `FeedAction.validate()` calls after the moldy, canonical-id, non-negative and hooch-choice checks. Each limit has a 0.01 g tolerance (`CHECK_TOL_G`):
  - `kept_g` from 0.001 g to `state.mass_g`, else `REASON_KEEP_RANGE`;
  - the total at least min(`SCRAPE_G`, `jar_g(state, hooch_choice)`), else `REASON_KEEP_RANGE`;
  - the total at most max(`JAR_CAPACITY_G`, `jar_g(state, hooch_choice)`), else `REASON_MASS`. The max keeps a stir or a pour-out valid on a jar that already holds more than 200 g.
- There is no flour minimum, no hydration range and no ratio cap. A feed with no flour is valid (an adjust, §17.6).
- `hooch_g(s)` and `jar_g(s, choice)` move here unchanged from `FeedBounds`.
- `notes(s: StarterState, action: FeedAction) -> Array[StringName]` mirrors `usual_notes()` in `sim.py` (spec §22.7): it runs `Sim.feed()` on a copy and reads the result, so a note can never disagree with the jar. It gives the thin, big, stiff and runny notes from the usual range, and the **dry** note when `Sim.dry_factor(fed copy) < 0.5` (effective hydration under 30%, spec §22.4). `Sim.dry_factor()` is one pure function that both the note and the sim's `dormant` cause `dry` use (sci-6d). The copy keys are ux's and narrative's (`COUNTER_NOTE_*`, ux §25).
- Every 6A amount, every 6C feed and every golden trace's feed passes: all are at most 200 g, with a total at or above 5 g. V1 to V26 and T1 to T26 don't change (sci-6d: the feed strength q is 1 for every one of them).

### 17.4 "Do it for me": the repeat plan

- **`FeedRecipe`** (`src/sim/feed_recipe.gd`, pure, T1) and **`data/feed_recipe.json`** (T1 creates it from mechanics §16.3; the numbers are game-designer's) replace `FeedAmounts`, with the same read-once pattern.
  - The file holds `first_feed` (kept 50, `{white_bread: 50}`, water 50, `pour_off`) and `routine_big_ratio` (3.2).
  - `Session` reads it once with `FileAccess` (core, never sim). If it is missing or invalid, it uses `builtin()` with one `push_error`.
  - A test pins `builtin()` and the file to 3.2. `FeedRecipe` is the only home of 3.2 today: `Traits` has no such constant (busy is 2.0, slow 5.0). If wave 2 gives `Traits` a use for it, `Traits` reads `FeedRecipe`'s value, or a test pins the two equal.
- **`FeedRecipe.repeat(last, avail_g, capacity_g, scrape_g) -> FeedAction`** (an instance method; `last` null means `first_feed`) gives gd-6d's rule (mechanics §16.3):
  - Start from `last` (`PlayerHistory.last_feed`, which only a feed with flour updates), or `first_feed` when there is none. An unknown flour id's grams go to `white_bread`.
  - `avail_g` is the jar after the plan's hooch choice.
  - The jar holds less than the keep: keep it all, and scale flour and water by `avail ÷ keep`.
  - Over capacity: scale all three to fit.
  - Then whole grams, rounded half away from zero. Each flour present keeps at least 1 g, and the keep at least the scrape. Rounding never pushes the total past capacity: T1 takes any extra gram from the water first.
  - The hooch choice is last time's.
- **When.** `Session.begin_feed()` computes it once, into `draft.plan`. Mid-feed, `assist_ops()` moves each part toward it only the way physics allows, and anything already past its target stays (gd-6d).
- **How it runs.** T3 ramps each op over time through the same draft ops and lands it with the exact `_to` call. Then it stirs, slides the band and asks for the lid (cause `assist`). The 3D side animates from the grams moving, as in 6C, so "Do it for me" and the hands look the same.
  - It takes a tap from 150 ms after Feed and starts when the props' entry ends (ux §25).
  - While it runs, the bar and the lid button are disabled, and its own button becomes Skip (after the first feed ever). Skip lands every remaining op at once with the `_to` calls, then asks for the lid.
  - A manual press stops it where it is (§17.7).
- **Blends** need nothing new (sci-6d). `FeedAction.flour_g` was always a map, `Sim.feed()` weights `flour_mix` by grams, and `PlayerHistory.last_feed` stores the map. No save change (§17.8).

### 17.5 What the jar shows mid-feed (rule 2)

`VisualMapper.during_jar(s, env, draft: JarDraft) -> VisualParams` (T1) replaced `during_feed()`, which wave 3 deleted (§17.9):
- **The body.**
  - Until `body_changed()`, it is `from_state(s)`: the starter under any loose layers is untouched. Before anything changes, `during_jar()` equals `from_state(s)` within 0.001 per field (a T1 test).
  - After a pour-out or a stir, it is `from_state()` of `Sim.feed(copy of s, kept, the stirred part of each flour, the stirred water, FEED_LOOK_U, hooch stirred)`. With spec §22's feed strength, that one call covers every case. The first spoonful out deflates the starter, a stir-down degasses it, and stirred-in flour and water make the fed paste.
- **On top:**
  - `hooch_depth` from the state while `hooch_state` is `on_top`, else 0;
  - `feed_flour_m` and `feed_water_m` from the loose grams at `LEVEL_M_PER_G` (up to 0.03 m each);
  - `feed_mix` = `mixed_k()`;
  - `feed_active` true.
- The loose flour's colour comes from `draft.loose_flours_g` in the view (6C's `FLOUR_TINTS`). It is a prop's look, not a sim number.
- **No pop (HF-04).** With nothing loose and no hooch on top, `during_jar()` equals `from_state()` of the state after `apply(to_action())` with `FEED_LOOK_U`, within 0.001 per field.
- **The close stir: nothing is loose when the lid seats** (sci-6d's ruling, ux §25's design). The sim treats every addition as mixed and stores no mixing field. So whenever anything is loose at the close, T3 stirs it in first: `stir_to` ramps to 1 over 1.0 s (2 circles), and the spoon follows the grams.
  - **The "Lid on" button:** T3 runs the close stir, then sends `lid_requested(false)`.
  - **The carry:** when the player drops the lid on the mouth while `draft.loose_g() > 0`, T2 holds it 20 mm above the mouth and sends `Bus.feed_close_held()`. T3 runs the close stir. T2 seats the lid when a `feed_draft_changed` shows `loose_g()` at 0, and the twist or the 1.0 s self-screw follows.
  - **The fallback:** if loose is still above 0 after 2.0 s (a bug), T2 seats anyway, and the commit counts every gram as mixed, as always.
  - With nothing loose, HF-04 covers every commit, so no ease or crossfade is needed beyond 6C's 0.3 s ending fade.
- **Cost.** One `Sim.feed()` and two derives per change, as in 6C. T3 sends `Bus.feed_draft_changed` at most once per frame (mark dirty, send in `_process`), so a pour and a `state_changed` in the same frame cost one.

### 17.6 `Session` API (6D, read-only; T1)

| Call | Returns |
|---|---|
| `begin_feed() -> JarDraft` | A fresh draft from the live state: `jar_g`, `culture_hydration_pct`, the hooch, `kept_g`, `bags` (`counter_bags()`: all four flours, D-116), `plan` (§17.4) and `bag` (the plan's main flour, or the first bag). There is nothing to pick. When refused, only `reason_key` is set, checked in this order: `REASON_NOT_READY` (not booted, catching up, in the demo), then `MOLD_FEED_BLOCKED` (`GameAction.REASON_MOLDY`), then `REASON_EMPTY_JAR`. Mold comes before the empty jar so that the safety message is never hidden behind another reason (hard rule 5). An empty jar can't be moldy today, so the order changes no case that exists. `REASON_FLOUR` goes, because no flour is picked |
| `repeat_feed_action() -> FeedAction` | The plan for the jar now. Tests and the hint read it |
| `get_feed_recipe() -> FeedRecipe` | The recipe |
| `jar_draft_visuals(draft) -> VisualParams` | `during_jar()` on the live state, or `get_visuals()` for a refused or null draft |
| `routine_note_due() -> bool` | gd-6d's routine note when the counter opens: the last feed's flour ÷ kept under `routine_big_ratio`, the 3-feeds-20-h-apart rule, and at most once per 7 days |
| `preview_feed(feed)`, `last_feed_action()` | Kept. `preview_feed()` runs one forecast, once, at the commit (the result line) |

- **The routine note's "shown" time** moves to `SettingsStore.routine_note_unix`, real time. T3 sets it when the note shows, the same way it sets `hold_coach_seen`. It's an optional key, reset by "Erase all data". Recording it when shown (gd-6d) needs a write outside `apply()`, and a UI first-time flag is what settings are for. `PlayerHistory.routine_hint_unix` stays readable and is no longer written.
- **The commit is still `apply(draft.to_action())`, once.** For an adjust (`is_feed()` false, flour 0), `Session` skips every feed rule:
  - no `PlayerHistory.record_feed`, timing class, `fed_before_peak`, comeback, routine gaps, trait bucket or `last_feed`;
  - no maturity credit and no RNG draw (spec §22.2: `Sim.apply_feed()` draws `feed_u` only when flour > 0).
  - It writes one journal entry of the new kind `adjust` (§17.8). State-driven events keep reading the state as always.
- **A pinch of flour is a feed** for every rule: timing class, `fed_before_peak`, the journal and `last_feed` (gd-6d). **One guard:** the counts that claim a recovery take only a feed at full strength. That covers `comebacks` and the rescues that make `resilient`, and P2's `rescuer`.
  - T1 adds a pure `Sim.feed_strength(s, kept_g, flour_g) -> float`, mirroring `feed_strength()` in `sim.py` (spec §22.3): the fresh flour share over `FRESH_FULL` 0.40, clamped to 0..1. `Sim.feed()` uses the same function.
  - `PlayerHistory._record_feed_bucket()` counts a comeback only when it returns 1.0 (a fresh share of 0.40 or more).
- **Journal (gd-6d).** One feed line format fits any grams: the ratio with one decimal under 10, the hydration, the flours with shares and the kept grams. The keys are narrative's. `_feed_entry()` loses the `matches_any()` branch, and the rescue line stays as it is. Old entries keep the `_GRAMS` keys they were saved with, so those keys stay in the catalog: the user's phone holds 6C entries.
- **Removed in wave 3** (T1, 0135504, §17.9):
  - `begin_hand_feed()`, `feed_draft_visuals()`;
  - `get_feed_amounts()`, `read_feed_amounts()`, `preview_amount()`, `amount_for()`, `FEED_AMOUNTS_PATH`;
  - the old sheet's routine-note write, `_note_routine_hint()` and `_routine_note_allowed()`. No feed writes `PlayerHistory.routine_hint_unix` any more.
- **Kept:** `preview_feed()`, `forecast_feed()`, `last_feed_action()`, `FeedPlanner` and `FeedPreview`. `FeedPreview.routine_hint` is still computed, and nothing shows it. `FeedPlanner.HYDRATION_PRESETS` and `FeedAction.from_preset()` stay for the golden traces and tests.

### 17.7 Bus, the controls rule and the frame rate

**Bus additions (T1, `src/core/bus.gd`).** Wave 3 deleted 6C's `hand_feed_changed` and `hand_feed_input`, and the quick feed's `feed_skipped` (§17.9). `hand_feed_ended` stays, because the 6D endings use it.

| Signal | Direction | Meaning |
|---|---|---|
| `feed_draft_changed(draft: JarDraft, visuals: VisualParams)` | ui to view | At the start, on every draft change (at most once per frame), and on every `state_changed` during the feed. Replaces `hand_feed_changed` |
| `feed_op(op: StringName, amount: float)` | view to ui | A gesture's proposal: grams for `pour_out`, `pour_flour` (into the selected bag) and `pour_water`, circles for `stir`, the level 0..1 for `band`. T3 runs it through `apply_op()` and answers with `feed_draft_changed`. Replaces `hand_feed_input`. (`stir_to` is T3's own, never sent by T2) |
| `feed_bag_picked(flour_id: StringName)` | view to ui | A hold on a bag started. T3 calls `pick_bag()` |
| `feed_manual(active: bool)` | view to ui | True when a press becomes manual, false when it ends. ux §25.4's rule:<br>- **Bags, the jug and the spoon:** held still 250 ms, or moved more than 10 pt.<br>- **The jar and the lid:** only a move of more than 10 pt. A still hold there is never manual, so the controls stay.<br>- **The scale, the bowl, the counter and the wall:** never manual.<br>On the jar, the first 10 pt pick the verb. Within 45° of horizontal it tips the jar (`pour_out`, reading the component toward the bowl). Otherwise it moves the band, relative, from anywhere on the jar, so the band needs no hit zone of its own |
| `feed_tapped(target: StringName, at: Vector2)` | view to ui | A press that made no gesture: a release within 250 ms that moved 10 pt or less, or a still hold of 500 ms on the jar or the lid (sent once, while the finger is still down; ux §25.4). T3's answer is the same for both: show the controls and that target's tooltip. `target` is `jar`, `lid`, `counter`, or the prop's id in art's 6D props contract (a bag, `spoon`, `jug`, `scale`, `bowl`). `at` is the screen point, so T3 can place the prop's tooltip |
| `feed_close_held()` | view to ui | The carried lid reached the mouth with something loose. T2 holds it 20 mm above, and T3 runs the close stir (§17.5) |
| `hand_feed_ended(ending: StringName)` | ui to view | Kept, unchanged |
| `frame_cap_held(source: StringName, held: bool)` | ui and view to core | Wave 2 (T1, with t2-smooth). A source holds the active frame cap while `held` is true. UiRoot holds `ui` while the counter is open, and World holds `view` while any view animation runs. `bus.gd`'s comment also names `camera`, which nothing sends today. The older `interaction_started` and `interaction_ended` pair counts as one source, `legacy`. `Session` starts the 3 s idle timer only when no source holds, so one source letting go never drops another's frames. Send `held` false on exit |

**Manual or buttons, never both.**
- **T3 owns the controls' visibility** (`HandFeedFlow`). T2 never reads it.
- **T2 classifies touches.** `World` and `HandFeedView` own every touch on the 3D side. `feed_manual(true)` goes out once, when a press turns into a gesture, and before that gesture's first `feed_op`.
- **During a feed a 3D tap never acts on the scene:** no lid tap-assist, no pour, no select. A tap on the glass or the starter may still tink or poke, because that is feedback, not an op. Taps never count toward a double tap, and lift, orbit and pinch stay off, as in 6C (ux §25).
- **T3 on `feed_manual(true)`:**
  - slides and fades the controls down over 180 ms and sets their `mouse_filter` to `IGNORE`, so every touch reaches the 3D side;
  - shows the small handle where the bar was;
  - stops any running assist at once (manual wins).
- **The live plate and ✕ never hide.** ✕ sits at the right of the plate, and Android back is ✕.
- **A `feed_tapped` anywhere in 3D, or a tap on the handle, shows the controls** over 220 ms. They never come back on a timer, and a 3D tap while they show never hides them.
- **Each control is a T3 assist** through the same draft ops, for example a hold-to-pour button. Buttons only act while the controls show.
  - A button that needs the lid off (pour out, flour, water, stir), pressed while the lid is on, first runs the 0.8 s lid-off assist through `lid_requested(true)`. If the finger is still down, the hold carries on.
  - A manual pour with the lid on only bumps the lid (T2, a light haptic). Nothing comes out, because the op accepts 0.
- **Hard rule: the controls never move the camera or change the jar region.** There is no `Bus.jar_region_changed`. The live plate grows from 1 to 3 lines over a strip the feed's framing keeps free.
  - The one camera move under a finger is T2's stir view when the spoon is picked up.
  - Stirring reads the finger path's turning angle, not its position, so that move can't break a stir. The jar tip and the band read the finger's movement relative to the press, never its position (ux §25.4).

**The frame rate: the full rate for the whole feed** (with t2-smooth; evidence in ADR-020).
- **Why.** On iOS, `Engine.max_fps` doesn't sleep. It sets the drawables' minimum present time. At 30 fps, three 33 ms frames queue up (about 100 ms of latency), and a switch to 60 drains them first, so the first 50 to 100 ms of a motion after a pause samples time unevenly **[src, t2-smooth]**. The Mac doesn't show it, because there the limiter sleeps. In 6C every pause between touches dropped to 30 after `IDLE_AFTER_S`.
- **1. The feed never drops to the idle cap.** Since wave 2 the cap is held by source, through `Bus.frame_cap_held` (the table above). UiRoot holds `ui` from the Feed tap until the feed's ending. World holds `view` while `World.is_busy()`, which includes `hand_feed.showing()` until the exit motion ends. The idle timer starts only when no source holds, so the feed holds its cap from the tap until the props have left. Point 4 says which cap.
- **2. Touch-down raises the cap.** `UiRoot` (T3) sends `interaction_started` on any screen touch-down, as `OrbitCamera` already does for 3D touches. A button's motion then starts after the queue has drained.
- **3. No forecast during the feed.** Per change, only draft math and `during_jar()`. One `preview_feed()` runs at the commit.
- **4. The feed's cap (D-124, OD-65).** From the Feed tap until the props have left, the cap is the screen's refresh rate when the screen reports at least 120 Hz, else 60. Every other cap is unchanged. `ACTIVE_FPS` stays 60 for any other interaction, and `IDLE_FPS` stays 30. A debug build's `--max-fps=<n>` (`DevFlags`) still overrides the cap for test runs.
  - **The calls (T1, 122ccd3, `GameSession`).**
    - `feed_fps() -> int` is the feed's cap. It returns `feed_fps_for(screen_refresh_hz())`, or a debug build's `--max-fps=<n>`, which overrides it as it does `active_fps()`.
    - `static feed_fps_for(refresh_hz: float) -> int` is the pure rule. The rate is rounded to whole Hz. At `FEED_FAST_MIN_HZ` (120) or more it gives that rate, capped at `FEED_FPS_MAX` (120), and otherwise `ACTIVE_FPS`. A display server's -1 or 0 (no screen, headless) gives 60. T1's tests cover 60, 90, 119.4, 119.88, 120, 144, 240, -1 and 0 Hz.
    - `screen_refresh_hz() -> int` and `set_screen_refresh_hz(hz)` are the screen-rate seam. The getter reads `DisplayServer.screen_get_refresh_rate()` once and keeps it. The setter is for tests only and applies from the next hold.
    - `feed_cap_on() -> bool` says whether the window holds. It is read-only, for tests and the dev overlay.
  - **The window.** It opens with UiRoot's `ui` hold at the Feed tap. While it is open, every hold gets `feed_fps()`, a touch's `legacy` hold included. It closes when neither `ui` nor World's `view` holds, which is when the props have left, or at `release_frame_caps()`. The cap then goes back to `active_fps()` and idles as before.
  - **A known edge.** A jar turn that starts before the props finish leaving keeps the feed's cap until the turn settles, because the turn and the props' exit both hold `view`. Outside that overlap, lifting, turning and zooming get `active_fps()`.
  - **Measured** on the iPhone 13 Pro (device), build 5278b89, with `--max-fps=120`. The lines are in QA's PERF-6D row (`test-plan.md` §7). An applied feed had 99.45% of its frames in the 120 Hz bucket (refreshes 1x2888 2x16), an 11.5 mm largest prop step (the jug) and no frame over 17.5 ms. A canceled feed had 99.3% and 6.7 mm. Both pass QA's bars for 120, which are at least 99% of frames in one refresh and no prop step over 12.5 mm.
  - **At the 60 cap, every feed frame but one took 2 refreshes** of the same 120 Hz screen (refreshes 1x1 2x5866 on a 97.8 s feed). 60 is steady there, at 2 refreshes a frame.
  - **The user's check** on the phone: "Smoother, phone cool".
  - **Why only the feed.** It is where the player watches motion closely, and it lasts a minute or two, so the battery cost stays small. Lifting, turning and zooming the jar stay at 60 until a device run measures them.
  - **GPU time is still n/a on Metal** in 4.7.2. `timestamp_query_pool_get_results()` only zeroes its buffer, so the measured GPU render time reads 0 on the Mac and the iPhone **[src]** (t2-smooth's Mac trace read 0.00 on 2,230 frames). The decision rests on frame times and refresh buckets. Xcode Instruments (Metal System Trace) on the phone stays the fallback if a later run shows misses. It needs the user at the Mac for about 10 minutes.
  - **The old concern still holds where nothing is measured.** A frame that needs more than one 8.3 ms refresh at 120 alternates 8 and 17 ms, which looks worse than a steady 60. That is why the rule covers only the measured feed.
  - `ACTIVE_FPS`, `IDLE_FPS`, `FEED_FAST_MIN_HZ` and `FEED_FPS_MAX` are T1's constants.
- **5. Animations step by `delta`**, never by frame count (T2 checks).
- **6. Props move continuously.** In 6C each 15 g was one full trip of the scoop or the spoon, so the biggest jump between two 60 fps frames was 111 to 160 mm for the spoon and 70 to 74 mm for the scoop (Mac estimate, t2-smooth). In 6D a prop's motion follows the grams' rate, never a whole trip per step.
  - **The bound:** a prop (spoon, scoop or jug) moves at most 1.5 m/s, which is 25 mm between two 60 fps frames (`HandFeedView.PROP_STEP_MAX_MM`, T2). It is stated as a speed, so it holds at 120 fps too, where it is 12.5 mm a frame (QA's bar for 120). ux §25's 350 ms arc over 15 cm peaks at about 21 mm a frame, so 25 leaves a little margin.
  - It's measured from the props' global positions between drawn frames. t2-smooth's `[feed]` line prints the largest step per prop.
  - T2's approach (t2-smooth): the spoon and the scoop follow the grams at their own pace, at most one trip per 1.4 s, and skip whole trips nobody sees. The landing sound plays only on landings that are seen. The scrape starts from the stir's pose, and the spoon untips as it leaves.
- **7. No reframe during a feed.** 6C changed the jar region 11 to 12 times per feed, each a 0.3 s camera move (Mac estimate, t2-smooth). 6D's rule above (the controls never change the region) removes them. The only move under a finger is the stir view.
- **Battery.** A feed lasts a minute or two at its cap (120 on a 120 Hz screen, else 60) instead of 30. The phone stayed cool at 120 in the user's check (D-124). The idle cap returns 3 s after the props leave.

### 17.8 Save: no version bump

- **`last_feed`** already holds a blend: `FeedAction.to_dict()` writes `flour_g` as a map, and `from_dict()` reads it with `num_map`. 6C saves load unchanged.
- **`FeedAction` gains no field.** `from_dict()` and `validate()` accept an empty flour map (an adjust). Old saves never hold one, and `last_feed` never does, because only a feed with flour writes it.
- **The journal kind `adjust`** is an added enum value. Before the first release it needs no bump (`data-models.md` §9.5). A 6C build would quarantine a 6D save holding one. No build has been released, and the user's phone only moves forward.
- **`SettingsStore.routine_note_unix`** is an optional settings key, not in the save.
- **The draft is never saved** (ADR-018), so there's nothing to migrate.
- **An old `last_feed` that can't be repeated exactly** (a 6C feed of 200 g with hooch now, or a keep larger than the jar) is handled by `FeedRecipe.repeat()`'s clamps each time the counter opens, not by a migration. The save keeps what was fed.

### 17.9 File ownership and merge order (6D)

Same tracks: T1 `t1-core`, T2 `t2-view`, T3 `t3-ui`. No file has two writers.

| Path | Owner | 6D work |
|---|---|---|
| `src/sim/jar_draft.gd`, `feed_limits.gd`, `feed_recipe.gd` (new); `data/feed_recipe.json` (new; numbers game-designer's) | T1 | §17.2 to §17.4 |
| `src/sim/feed_action.gd` (`is_feed()`, `validate()` through `FeedLimits`, an empty flour map allowed), `sim.gd` (spec §22: `feed_strength()`, `dry_factor()`, the dry and wet ends, the guards and the 0.001 g floor), `sim_constants.gd` (`JAR_CAPACITY_G`, `SCRAPE_G`, `USUAL_*`), `visual_mapper.gd` (`during_jar()`), `journal_entry.gd` (`adjust`), `player_history.gd`, `traits.gd`, `feed_planner.gd`, `feed_preview.gd` | T1 | §17.3, §17.5, §17.6 |
| `src/core/bus.gd`, `game_session.gd` (also the cap sources, `--max-fps` and D-124's `feed_fps()`), `settings_store.gd`, `haptics.gd` (drop `feed_target`), `milestones.gd` (`p6d_contracts`, `p6d_core`), `src/core/dev/dev_flags.gd` | T1 | §17.6, §17.7 |
| Deleted in wave 3 (0135504, and 781e74e for `feed_skipped`): `src/sim/feed_draft.gd`, `feed_bounds.gd`, `feed_amounts.gd`, `feed_amount.gd` and their `.uid` files, `data/feed_amounts.json`, `SimConstants.HAND_*`, `VisualMapper.during_feed()` and `_blend_look()`, `FeedPreview.amount_id`, the 6C and 6A `Session` calls (§17.6), `Bus.hand_feed_changed`, `hand_feed_input` and `feed_skipped`, the `feed_target` haptic, and `--qa-hand-feed`'s 6C step ids | T1 | Done |
| Deleted in wave 3 (17876bb): `world.gd`'s `feed_skipped` connect, `JarAudio.on_feed_skip()` and `SKIP_FADE_S`, and their tests; `orbit_camera.gd`'s comment no longer names `hand_feed_input` | T2 | Done |
| `src/view/hand_feed_view.gd` (op gestures, the bag pick, the touch classification, the stir view), `world.gd` (`is_busy()`, forwarding the new signals), `jar_lid.gd` (the 20 mm hold above the mouth while anything is loose), `world.tscn`, `feed_moment.gd` (the settle only), `jar_audio.gd`, `touch_gestures.gd`, `orbit_camera.gd`, the shaders (loose layers) | T2 | §17.5, §17.7 |
| `src/ui/feed/hand_feed_flow.gd` (rewritten on `JarDraft`: ops, assists, the close stir, the commit, the controls' visibility), the controls and the live line (new files under `src/ui/feed/`), `hand_feed_qa.gd` (points); deleted in wave 2: `hand_step_panel.gd`, `hand_step_dots.gd`, `hand_scale_bar.gd` if ux drops it, `src/ui/sheets/feed_sheet.gd` and its node in `ui_root.tscn`; `ui_root.gd` (Feed opens the counter, the Mix path goes, touch-down `interaction_started`), `onboarding.gd` (B7 on the counter), the HUD | T3 | §17.4, §17.7 |
| `src/i18n/pending_{core,view,ui}.csv`; `tests/unit/{sim,core,view,ui}/**` | each track its own | |
| `tests/integration/**`, `tests/perf/**`, `tests/lint/**` | QA | §17.10 |
| `assets/3d/**`, `art/**` (the round spoon, a bag per flour) | art | |
| `tools/sim-reference/sim.py`, `docs/starter-simulation-spec.md` (§22: the feed strength, the floor, the limits, the vectors) | scientist | |

**Merge order** (the D-107 pattern):
1. **Wave 1.** T1's contracts commit merges first and alone. It holds:
   - `JarDraft` with real fields and stub ops;
   - `FeedLimits`, `FeedRecipe` and the data file;
   - the six Bus signals;
   - `begin_feed()`, `repeat_feed_action()`, `get_feed_recipe()` and `jar_draft_visuals()`;
   - `during_jar()` as a stub;
   - milestone `p6d_contracts`.
   
   It is additive only: the 6C flow still runs and the gate stays green. In parallel: the scientist's spec §22 and `sim.py`, art's bags and spoon, and t2-smooth's `is_busy()` line and DeviceProbe `[feed]` line.
2. **Wave 2,** on T1's contracts:
   - T1's core: the ops, `validate()` through `FeedLimits`, `Sim.feed()` from spec §22, `during_jar()`, the journal and the adjust.
   - T2's view and T3's flow, which merge back to back, because the rewritten view no longer draws 6C's signals.
   - QA's new tests.
3. **Wave 3,** one merge (§17.10 for the tests):
   - T1's removal commits on `t1-6d-wave3`: 0135504, then 781e74e, which deletes `Bus.feed_skipped`. A grep of `src/`, `tests/` and `tools/` showed that only 6C, the quick feed and the paired tests read what they delete (the table above).
   - T2's 17876bb on `t2-wave3-feed-skip`: drops the view's side of `feed_skipped` (the table above). It merges with 781e74e, or `world.gd` connects a signal that no longer exists.
   - QA's 4945e8f: retires `test_ac39_feed_amounts` and `test_prop_hand_feed_draft`, and updates `test_ac13_onboarding`, BT-11, `test_ac21_haptics` and `tests/lib/t1_api.gd`, which still name the deleted code at 0135504. T1's 0135504 retires `test_phase6c_sim.gd`.
   - **Kept on purpose:** `FeedPlanner`, `FeedPreview`, `preview_feed()`, `forecast_feed()`, `last_feed_action()`, `FeedAction.from_preset()`, `VisualMapper.FEED_LOOK_U`, `Bus.hand_feed_ended`, and every id in `Milestones.LANDED`, so a suite that requires one never starts skipping. `PlayerHistory.routine_hint_unix` still loads and is no longer written.

### 17.10 Tests that change (for QA; `docs/test-plan.md` is QA's)

| Id | 6D |
|---|---|
| HF-01 | **Retires** (`FeedBounds` against `cap_hand_feed()`). `sim.py` keeps `cap_hand_feed()` as the 6C box for V22 and V26 (sci-6d). New HF-01: `FeedLimits.check()` against spec §22's limit vectors, and every `to_action()` from a seeded random op sequence passes `check()` |
| HF-02 | **Rewritten** for `JarDraft`. It covers:<br>- any op order, with a seeded random sequence of 10,000 ops;<br>- a pour-out keeps the ratio within 1e-9, and stops at the 5 g scrape;<br>- the capacity stops pours at 200 g;<br>- hooch: the first pour takes the whole layer (`pour_off`), the first stir gives `stir_in`, and never handled gives `stir_in`;<br>- a stir moves loose grams, and a remainder under 0.5 g snaps to 0;<br>- `stir_to(1)` leaves nothing loose;<br>- `pick_bag()` takes any of the four flour ids and nothing else;<br>- lid-off ops accept 0 with the lid on;<br>- the `_to` ops land exactly;<br>- `commit_kind()` and `to_action()` with exact grams;<br>- `hydration_pct()` equals `Sim.feed()`'s `culture_hydration` |
| HF-03 | `validate()` accepts every `to_action()`, every 6A amount, every 6C feed and an empty flour map. Golden traces T1 to T26 stay byte-equal, and V1 to V26 plus spec §22.11's V27 to V36 pass. The scientist adds traces T27 to T31 (edge ratios, a dry crumb to mold and its revival, no-flour actions, runny blends); copying them into `tests/golden/` is QA's call |
| HF-04 | `during_jar()`: equal to `from_state()` before any change, and to `from_state()` after the commit when nothing is loose, within 0.001 per field. New HF-04b: the close stir. With something loose, the "Lid on" button and a carry to the mouth both stir first, the lid seats only with `loose_g()` at 0, and the commit is one action (T3 unit, T2 unit for the 20 mm hold) |
| HF-05 to HF-08, HF-10, HF-11, HF-15 | Unchanged in substance, renamed to `JarDraft` and `feed_draft_changed`. "At every step" becomes "at every point": `open`, `pour`, `flour`, `blend` (two bags, on any save, since all four stand on the counter from the first feed, D-116), `water`, `stir`, `commit` (`--qa-hand-feed=<point>`) |
| HF-09 | The commit is exactly one `FeedAction`, whose grams equal the draft's **exactly** (no whole grams), at `grid(now)`, with one journal entry. A second `lid_changed(&"on")` applies nothing |
| HF-12 | ✕ at every point: nothing applied, and the visuals equal the stored ones |
| HF-13 | `begin_feed()` refuses in this order: not ready or in the demo, then moldy, then the empty jar |
| HF-14 | "Do it for me" from a fresh draft lands exactly on `plan`. From any mid-feed point, it only lowers the keep and only raises each flour and the water, and never passes the capacity |
| HF-16 (new) | `FeedRecipe.repeat()`: first feed, keep larger than the jar, over capacity, whole grams, 1 g per flour, the scrape, an unknown id, the hooch choice. T1 unit |
| HF-17 (new) | A blend: two bags give a two-key `FeedAction`, the sim's `flour_mix` shares by grams, and `last_feed` round-trips the map through a save and load |
| HF-18 (new) | The controls rule:<br>- `feed_manual(true)` hides the controls and stops a running assist;<br>- `feed_tapped` and the handle show them, and nothing hides them on a timer;<br>- ✕ works while they are hidden;<br>- a 3D tap never changes the draft;<br>- the camera's region is the same before and after either.<br>T3 unit, plus T2 unit for the touch classification: 250 ms or 10 pt on the bags, jug and spoon; 10 pt only on the jar and lid, with a still 500 ms hold sending `feed_tapped`; the 45° verb split on the jar; the never-manual props |
| HF-19 (new) | The frame rate: an open feed with no touch for 10 s keeps `Engine.max_fps` at the feed cap of §17.7 point 4, `feed_fps()` (120 on a screen that reports at least 120 Hz, else 60). After the props leave, 30 comes back after `IDLE_AFTER_S`. A touch-down on a button raises it before release. QA integration, the AC-23 shape |
| HF-20 (new) | An adjust (a pour-out, water, or a stir alone, no flour):<br>- one `FeedAction` with no flour and no RNG draw;<br>- the rise reset, and nothing else the feed strength scales;<br>- `PlayerHistory` byte-equal except the journal;<br>- one `adjust` entry;<br>- `last_feed` unchanged.<br>Lid on with nothing done and no stir: `canceled`, no toast, nothing applied |
| HF-21 (new) | A pinch: 2 g of flour into 150 g is a feed for timing, the journal and `last_feed`, but not a comeback. A feed with a fresh share of 0.40 or more from 24 starved hours is. T1 unit |
| AC-42 | QA rewrites it for 6D. AC-42.1 (whole grams) and the tile, target, Next, step and Last-time rows retire. The endings, resume, kill, mold and props rows (AC-42.19) stay |
| AC-21.5 | `feed_target` leaves the haptic-sound pairs. Any new moment ux adds gets a pair or joins D-111's silent list |
| AC-23 | Gains HF-19's feed hold |
| PERF-6D (new) | t2-smooth's `[feed]` DeviceProbe line on the iPhone 13 Pro (device), at the feed's cap (§17.7 point 4). On a 120 Hz screen (D-124), at least 99% of frames in the 120 Hz bucket and no prop step over 12.5 mm. At the 60 cap:<br>- every frame within one 60 Hz period, read from the line's "over 33.4 ms" count and refresh buckets, not the p95 (director, 2026-12-19);<br>- 0 cap changes from the Feed tap to the props leaving;<br>- no frame over 33.4 ms between the props' entry and the lid going on;<br>- no prop step over 25 mm between two frames (1.5 m/s, §17.7 point 6).<br>The commit frame (apply, save, the result's forecast) is measured on its own, and QA sets its bar from the device number. The Mac shows 48 to 66 ms there. Mac runs count only while the window keeps focus, because `Session` treats `FOCUS_OUT` as the background and pauses the feed (t2-smooth's pace tool flags those runs). The props budget is PERF-6C's plus art's bags. The `--max-fps=120` run passed, and D-124 ruled on point 4 of §17.7. Lifting, turning and zooming at 120 need their own device run |

### 17.11 Phase 7: the forecasts leave the commit frame (D-126, D-129)

QA-P6-57: a feed's commit frame ran two forecasts inline, the preview's peak window and the feed's 22 °C reference (`PlayerHistory.feed_ref_at_peak_s`). T1 moved both to worker threads (e625f5b in 4cdf924, test fix 35144ce). The scientist signed off: same numbers, and no sim file, reference script, golden trace or spec line changed (D-129).

**`OffFrameWork`** (`src/core/off_frame_work.gd`, T1). A `RefCounted` that `GameSession` owns:

| Member | What it does |
|---|---|
| `start(label, work, done) -> Run` | Posts `work` to `WorkerThreadPool` (`add_task(run._run, true, "Sourdough " + label)`). `work` must be a static sim call bound to copies that only it reads |
| `poll()` | On the main thread, from `Session._process()`. Hands back finished runs, oldest first, by calling `done(run)` |
| `finish(run)` | Waits for that run now, then hands it back. A reader that needs the value sooner calls it |
| `finish_all()` | Waits for every run and hands each back. `on_background()` and `shutdown()` call it, so the save and the rules have the values |
| `abandon()` | Waits for every run and drops it without `done`. Only `NOTIFICATION_PREDELETE` calls it, because the Session is going |
| `Run` | `result`, `elapsed_us` (on the worker) and `waited_us` (how long the main thread blocked, 0 if the run was already done). `release()` drops both callables after the hand-back, which breaks the cycle through `FeedPreview`'s hook |

**What keeps it deterministic** (rule 1, and "same save plus same elapsed time gives the same result"):
1. **Copied inputs.** The worker gets `state.copy()`, `env.copy()` and `feed.copy()`, and nothing else. The sim object on the main thread keeps the original input (`FeedPreview._wait_state`, `PlayerHistory._feed_ref_input`).
2. **Identity-checked settle.** `FeedPreview.settle_forecast(input, result)` and `PlayerHistory.settle_feed_ref(input, value)` accept a result only when `input` is the very object still waiting (`!=` on a `RefCounted` compares identity). A late result, for a preview or reference that was already read, replaced or reset, is refused, and the `[timing]` line says "already read".
3. **Lazy fallback.** Every getter that needs the value (`FeedPreview.forecast`, `window_key` and `routine_hint`, `PlayerHistory.feed_ref_at_peak_s`) runs the same pure call inline if nothing settled it. Outside the tree (unit tests) nothing runs on a thread, and the answer is the same.
4. **Settle before anything reads or copies.** Session calls `_finish_feed_ref_run()` before every reader of the reference: `routine_note_due()`, `build_payload()`, `_save()`, both catch-up paths, and the next feed's `_start_feed_ref_run()`. T1's wave 0 adds `_start_job()`, before a catch-up job copies the history (D-129). It can't happen today, and the call makes that explicit.
5. **Nothing is lost on the way out.** Background and shutdown finish every run. A Session that is freed waits for its threads first.

**The save wait.** A feed or an adjust saves on a later frame (D-116). That save holds the feed's reference, so `_on_save_frame()` polls for it for at most `SAVE_WAIT_MAX_FRAMES = 4` process frames after the commit's. After that, `_save()` waits for the thread. D-121's save line now reads "every applied feed saves within 4 frames of the commit, once its reference is ready" (D-129). A kill in that window loses that one feed, so the window grew from 1 frame to at most 4. It's counted in frames, not ms: it's bounded and testable, and QA's 250 ms trial missed frames in HF-21.

**Timing lines** (debug builds only): `[timing] feed preview forecast (worker thread, kept, main thread waited N ms)`, and the same for `feed reference`. On the Mac at 35144ce (Mac estimate), "main thread waited" read 0.0 ms, and the commit frames at 120 took 10.3 ms by hand and 9.6 ms by assist. A feed that never peaks (a crumb, a pinch) still runs all 2,880 reference steps, about 35 ms on the Mac (estimate), so its tail can land on the save's frame.

**The early exit (spec §23.10), accepted for T1 in wave 1** (the director, after the scientist's proof and V39). D-129 first made it depend on the iPhone's reading. `Forecast.reference_at_peak_s()` computes two upper bounds on every later rise before each step, and returns -1 when either is at or under the `at_peak` floor less 1e-6. The spec proves the answer is identical, and V39 checks it: 17 tests and a sweep of 693 cases, the same value with and without the exit in every case. In the sweep, the 334 runs that return -1 drop from 961,920 steps to 19,220. A few feeds still run all 2,880 steps, the ones that rise past 1.15 but never reach `at_peak` in 48 h (spec §23.10 tests 15 and 16). T1 adds the 17 tests. The wave 2 iPhone session still reads the "main thread waited" line, now as a check.

**Ruling: `FeedPreview` keeps its wait hook** (D-129's question). `FeedPreview.wait_with(hook: Callable)` holds Session's `_off_frame.finish.bind(run)`, a core callback inside a sim object. Checked against the dependency rule (§1):
- `feed_preview.gd` names no `Node`, singleton or core class. The hook is an opaque `Callable` that core injects, and LINT-01 passes.
- The hook is optional and runs at most once. The answer is the same whatever it does: a hook that settles nothing falls back to the inline run (`tests/unit/sim/test_phase7_off_frame.gd`, "a hook that settles nothing: the read runs the forecast itself").
- It's the smallest way for a T3 reader to block on the worker without knowing a worker exists. A core-side proxy around the preview would put the threading into every UI reader instead.

So it stays, with no change in wave 1. Any later sim type that takes a wait hook follows the same three points and gets the same no-op hook test.

**Ruling: the dev scenes stay in the pack for Phase 8** (D-129's question). `src/**/dev/*` is about 108 KiB of `.gd` and `.tscn` source. Excluding it with `exclude_filter` breaks the boot as the code stands. **[ran]** in a scratch project on 4.7.2:
- `main.gd` named `DevThing` (a `class_name` in `dev/`) inside `if OS.is_debug_build():`. Exported with `exclude_filter="dev/*"`, the pack held no `dev_thing` file, and running it printed `Parse Error: Identifier "DevThing" not declared in the current scope` and `Failed to load script "res://main.gd"`. The parse fails whichever branch runs.
- The same `main.gd`, loading the script by path behind `ResourceLoader.exists()`, booted from the excluded pack and, from source, still created the dev node.

Our code names three dev classes: `DevOverlay` (`src/main/main.gd`), `DeviceProbe` (`src/view/world.gd`) and `DevFlags` (`src/core/game_session.gd`, in every build; its `parse()` is empty in a release build). Device builds are also `--export-debug` exports of the same preset (`tools/build/export_ios_device.sh`), so an exclude would strip `DeviceProbe`'s `[render]`, `[feed]` and `[share]` lines that the iPhone session reads. QA's release flag check (AC-35.5) stays the guard: every dev flag is inert in a release build, and no game file opens a dev scene.
- **Revisit at store submission:** a release-only preset that excludes `src/main/dev/*`, `src/view/dev/*` and `src/core/dev/dev_overlay.gd` (never `dev_flags.gd`). `main.gd` (T1) and `world.gd` (T2) then load the overlay and the probe by path inside their debug branches, and a check boots the release pack. T1 owns the preset.

## 18. Phase 8: Share and refresh (D-128)

Status: **accepted** (D-128, 2026-12-22), except where a row says otherwise. Built in waves 0 to 3 on `phase-8-share-refresh` (`roadmap.md` Phase 8). The design round's proposals were on `arch-p8-design` (b0abbc6). Since the wave 0 update (`arch-p8-w0`) and wave 1's docs pass (`arch-p8-w1`), this section follows the merged design docs, D-128's rulings and the director's rulings since:
- product rules: mechanics §17.2 to §17.7 and progression §9 (game-designer), game-design §12;
- science: spec §23 v1.4 (scientist, accepted);
- looks: art-direction §25, direction B "Cobalt Morning" (art);
- UI: ux §26 (ux).

ADR-021 to ADR-027 give the reasons. The types are in `data-models.md` §11.

What D-128 settled differently from the design round, and where this section now says it:

| Topic | Design round | Now |
|---|---|---|
| UI direction | 2 or 3 to pick from | B, "Cobalt Morning" (§18.10) |
| Card text | an image plus a caption | the image alone, no caption, no link; wordmark "Sourdough" (§18.1, §18.2) |
| Jar picture | a viewport in the main `World3D`, in the place's light | its own `World3D` with art's card rig (§18.2) |
| Fill table | a linear placeholder in wave 0 | art's merged `assets/3d/classic_jar_fill_table.json` from wave 0 (§18.5) |
| Hooch | 14 mm cap from the 0 to 1 look | from its grams through the fill table, capped at 25 mm (§18.5) |
| Start over | "ux's two-step confirm" | one confirm, whose safe choice is "Keep {name}" (§18.6) |
| Streams | 2 draw calls each, 2 at once | art §25's meshes, one stream at a time (§18.8) |
| Side tap fix | `TAP_U`, maybe in Phase 7 | `TAP_SIDE`, T2 in wave 2, goldens rebaked once (§18.8) |
| Bag names | `Label3D` only | screen-space tags carry the names, a printed word is a bonus (§18.8) |
| Ownership | T1 without the rules | T1 also owns `src/sim/events/rules/**`, `tests/unit/sim/rules/**` and `src/main/dev/**` (§18.11, D-129) |
| Layout checks | SE 3 and 17 Pro Max at 100% | plus the SE 3 at 150% (D-109 adjusted) |

Wave 1's docs pass (`arch-p8-w1`) follows the rulings made after the wave 0 commit (cb80fd2):

| Topic | At wave 0 | Now |
|---|---|---|
| The nudge's body | `at_peak` or `plain` | `round_day`, which wins over `at_peak`, which wins over `plain` (§18.3, mechanics §17.3) |
| The nudge's skipped days | `unhealthy` or `moldy` at fire time | every day the card would be honest, the same test as `ShareCardData.honest`: `shows_danger` or `mold_risk` >= 0.3 (§18.3) |
| "During a feed" | an open draft (`_open_draft`) | `Session.is_feeding()`, D-124's `_feed_cap` (§18.2, §18.6; T1's correction) |
| The card's stage word for `seasoned` | not mapped | "Mature", through game-copy §3.9.2's table. `CARD_STAGE_SEASONED` is gone (data-models §11.2) |
| `hooch_m` | waiting on art | settled with art's two fixes, built and tested by T1 (§18.5) |
| `rose_over_top` | | fires in danger, and the daily info cap may drop it. The journal line at the next action carries the spill (§18.5; accepted by the director) |
| The reference forecast's early exit | only if the iPhone's wait is too long (D-129) | accepted for T1 in wave 1, after the scientist's proof and V39 (spec §23.10, §17.11, ADR-028) |

The closing docs pass (`arch-p8-docs`, 2026-12-23) reads the merged code at f05dfdf (gate 1354 passed) and records what was built:

| Topic | Before | Now (the code) |
|---|---|---|
| The nudge's forward run | `Notifier.plan()`'s warning run, extended to 48 h: one run | its own `ForwardRun` (`src/sim/forward_run.gd`, 48 h), stepped only when `Notifier.share_gate()` passes, with a `[timing]` line at background (§18.3, D-132) |
| Share permission | asked only from the offer card or the warning alert's opt-in | the Settings toggle and the offer card ask iOS in context when it hasn't been asked, and never after a no. `request_share_permission()` never turns the warning alert on (§18.3, D-134, ux §26.5) |
| `plan_share`'s skip reasons | not named | named ids (§18.3, data-models §11.3) |
| Notification taps | warning or share | also: the dev overlay's test reads as the warning, and a notification shown in the foreground counts as opened (§18.3) |
| Plugin build | `native/ios/build.sh` | `tools/build/build_sourdough_ios.sh`, with `--check` (§18.1) |
| LINT-NET's native list | 5 names | plus P8-Q3's web view and URL-loading calls (§18.1) |
| Text size row | to be removed in wave 2 | removed; an old `settings.cfg` loads quietly (SAVE-22, §18.4) |
| Pending fields | `surface_m`, `hooch_m`, `spill_g` and the side amounts in `PENDING_FIELDS` | every field in `VisualParams.UNIFORMS`, `PENDING_FIELDS` empty, plus the new `spill_dry` (§18.5) |
| The spill on screen | not ruled | eases in only when it happens now. Boot, resume, place change and time-lapse end snap it, and `spill_dry` moves with `spill_g` (§18.5) |
| Start over's row | not named | `Session.start_over_row()` says whether the Settings row is hidden, opens the confirm or hands over to the mold flow, and `can_start_over()` reads it (§18.6) |
| Mold close-up near the brim | the lid stays on (D-079) | the view lifts the locked lid with no twist and no sound (D-133, §18.7) |
| Big bubble close-up | | turns the jar to 175° over 0.9 s, with side mask v2 and `big_bubble` only (§18.7) |
| Close-up depth | | `p8_depth` follows the zoom: 0 at 1x, full from 1.5x (§18.8) |
| Card's best rise | `PlayerHistory.best_rise` | never below the rise in the card's own picture (§18.2, D-134) |
| Smear, streams | | T2's wave 2 choices (§18.8) |
| Android | | a cold Vulkan cache compiles 1 to 2 draw pipelines on each first pour; a material warm-up is a likely Android item (§18.9) |

Evidence (verification log, Phase 8 rows):
- **[ran]** Godot 4.7.2 has no share-sheet API and no system text size API. No method on `OS`, `DisplayServer` or `Window` matches.
- **[ran]** The iOS export template's `libgodot.a` (release, arm64) contains no `ContentSizeCategory`, `UIFontMetrics`, `preferredFont` or `ActivityView` strings, so the engine never reads Dynamic Type. This is a string search, not a device run.
- **[ran]** The 4.7.2 editor's iOS exporter knows `privacy/photolibrary_usage_description`, which writes `NSPhotoLibraryUsageDescription` (read access), and has no `NSPhotoLibraryAddUsageDescription`. So the add-only key comes from our plugin's `.gdip` (§18.1). A string search of the editor binary.
- **[ran]** Encoding a 1080 x 1350 RGB image, headless on the Mac (Mac estimate, synthetic image):

  | Format | Time | Size |
  |---|---|---|
  | PNG | 155 to 162 ms | 1,038 KiB |
  | JPEG at quality 0.9 | 7 to 8 ms | 345 KiB |
  | WebP at 0.9 | 97 ms | 439 KiB |

  Posting the PNG encode to `WorkerThreadPool` took under 0.1 ms on the calling thread.
- **[src]** The notification plugin v6.0 (`third_party/godot-notification-scheduler/ios/src/notification_scheduler_plugin.mm`):
  - Its "repeating" mode (an `interval` of 60 s or more) is not a native repeat. `schedule_repeating_sequence(data, 64)` adds 64 one-shot calendar triggers. That's iOS's whole 64-pending budget for one notification.
  - It emits `notification_opened(notification_id)`.
  - It queues taps that arrive while Godot loads (`_process_queued_notifications()` in `initialize()`).
- **Spec §23 v1.4 (accepted in D-128):** the derived overflow below equals a per-step clamp to 1e-9 on every 60 s step. `vectors` changes only V33's capacity check, V38 is new (12 cases), and all 31 traces stay byte-identical.

### 18.1 One first-party iOS plugin: `SourdoughIOS`

Accepted (D-128, ADR-021). Two of the requests need iOS calls that Godot 4.7.2 lacks: the share sheet and Dynamic Type. Both go into one small plugin of our own. No third-party share plugin is used.

| Part | Path | Owner |
|---|---|---|
| Objective-C++ source, 180 lines (`sourdough_ios.mm` 138, `.h` 42) | `native/ios/sourdough_ios/` | T1 |
| Build script (xcframework, debug and release), with `--check` | `tools/build/build_sourdough_ios.sh`, and `tools/build/gen_godot_headers.py` for the engine's generated headers | T1 |
| Shipped binary and config | `ios/plugins/SourdoughIOS.gdip`, `.debug.xcframework`, `.release.xcframework` | T1 |
| GDScript wrapper and desktop stand-in | `src/core/native_bridge.gd`, `src/core/native_bridge_backend.gd`, `src/core/device_native_bridge_backend.gd` | T1 |

The singleton's API, and nothing else:

| Method or signal | What it does |
|---|---|
| `share_image(path: String) -> int` | Presents `UIActivityViewController` with one local image file and nothing else (no caption, D-128), from the root view controller. On iPad it also sets the popover's source view to the root view's center. The game is iPhone only (`targeted_device_family=0`), so that is a guard **[unverified]**. Returns OK, or ERR_BUSY while a sheet is open |
| signal `share_finished(completed: bool)` | From `completionWithItemsHandler`. Only the boolean crosses into Godot. The activity type (which app) is dropped in native code, so the game never knows where a card went (§18.2, rule 6) |
| `text_size_category() -> String` | `UIApplication.sharedApplication.preferredContentSizeCategory`, for example `UICTContentSizeCategoryL` |

- **`.gdip`:** `[dependencies] system=["Foundation.framework", "UIKit.framework"]`, `linker_flags=["-ObjC"]`, no Photos framework.
- **Plist:** the `.gdip`'s `[plist]` adds `NSPhotoLibraryAddUsageDescription`. The share sheet's "Save Image" needs it, and an app that saves without it is terminated by iOS **[unverified on our device; documented iOS behavior]**. It's rule 3's second exception (D-128, P8-OD-3): narrative owns the words, and `check_copy.py` lints them.
- **Build:** a classic iOS plugin is compiled against the Godot 4.7.2 engine headers. The user approved the one-time source download (D-128): `godot-4.7.2-stable.tar.xz`, 47,744,300 bytes, SHA-256 and SHA-512 checked against the release's files, kept outside the repo in `GODOT_SRC_ROOT` (default `~/dev/godot-4.7.2-src`). `tools/build/build_sourdough_ios.sh` (T1):
  - never downloads. It checks the archive's size and SHA-256 before it extracts anything, then extracts only the folders the headers need (7.7 MB) to `$GODOT_SRC_ROOT/extract/` and writes the generated headers to `$GODOT_SRC_ROOT/gen/`;
  - uses the flags of Godot 4.7.2's own iOS template build: arm64, iOS 14.0, gnu++17, no exceptions, ARC, hidden visibility. The debug library adds `DEBUG_ENABLED` and `-O2`, the release library `-O3`. `DEBUG_ENABLED` changes `Object`'s layout, so each library must match its template;
  - maps local paths out of the objects (`-ffile-prefix-map`) and sets `ZERO_AR_DATE=1`, so two runs give byte-identical libraries;
  - with `--check`, builds into a temp folder and compares with the committed binaries. Exit 0 done or identical, 1 build failed or differs, 2 the archive missing or wrong.

  The build runs on the Mac only, and the binaries are committed like the notification plugin's. **[ran]** `tools/build/build_sourdough_ios.sh --check` on f05dfdf: about 5 s, "identical to the committed one" for both libraries, and the only Objective-C classes they use are `NSArray`, `NSFileManager`, `NSString`, `NSThread`, `NSURL`, `UIActivityViewController`, `UIApplication` and `UIWindowScene`.
- **Desktop and tests:** `NativeBridgeBackend` is the stand-in. It has `supported = false`, `share_image` returns ERR_UNAVAILABLE, and `text_size_category()` returns `""`, which maps to 100%. Tests inject a fake that records calls and can emit `share_finished`.
- **Network rule (rule 6):** the plugin imports only Foundation and UIKit. LINT-NET (`tests/lint/test_lint_net.gd`, QA) is in the gate. It fails on any of these:
  - in `src/`: `HTTPRequest`, `HTTPClient`, `StreamPeerTCP`, `StreamPeerTLS`, `PacketPeerUDP`, `UDPServer`, `TCPServer`, `WebSocketPeer`, `WebRTC`, `ENet`, `JavaScriptBridge` (QA added `PacketPeerDTLS`, `DTLSServer`, `UPNP` and the `IP` singleton)
  - in `native/`, and in the vendored native sources under `third_party/`: `NSURLSession`, `NSURLConnection`, `CFNetwork`, `Network/`, `nw_` (QA added `@import Network` and Swift's `import Network`)
  - in the native list from P8-Q3 (test-plan): `WKWebView`, `SFSafariViewController`, `ASWebAuthenticationSession`, `dataWithContentsOfURL` (matched as `\w*WithContentsOfURL`, so `stringWithContentsOfURL` and `initWithContentsOfURL` fail too) and `openURL`. A web view, a browser sheet, a sign-in sheet, a URL load or a link handed to another app could each send data, so none belongs in our native code. A local read uses `...WithContentsOfFile:`.
  - **One allowed `openURL`.** The vendored notification plugin calls `openURL:` once (`notification_scheduler_plugin.mm` line 504), to open the app's page in iOS Settings (`UIApplicationOpenNotificationSettingsURLString` on iOS 15.4 and later, else `UIApplicationOpenSettingsURLString`). That's Session's "Open iOS Settings" for a denied permission, not a network call. LINT-NET allows that one line by file and exact text, so any other `openURL`, or a change to that line, fails. **[ran]** a `grep` of `native/` and `third_party/` for the five names at f05dfdf finds only that line.
  - QA built it on `qa-p8-w3b` (2026-12-23, not merged at f05dfdf): the five names plus Swift's `URLSession`, one allow entry (that file, the `openURL` rule only, the line's whole text), and `test_lint_net_third_party_allow_still_matches`, which fails if the entry stops matching exactly one line, so it can't go stale. QA's headless run: "RESULT: 6 passed, 0 failed, 0 skipped" (2 files in `native/`, 13 native files in `third_party/`). Until that merges, the gate on `phase-8-share-refresh` doesn't check them.

### 18.2 Share card

Accepted (D-128, ADR-022). Flow: one tap on the Share button (in the top plate, left of ⚙, ux §26.4), then the preview, then the player's Share tap, then the iOS share sheet. Nothing is shared without that last tap, and never straight from a notification.

| Step | Owner | Detail |
|---|---|---|
| 1. Card data | T1 | `Session.share_card() -> ShareCardData` (data-models §11.2). Pure, from the state, with the same Day count, place and temperature as the info line (D-086, D-090). The last feed comes from **this starter's own journal chapter**, never `PlayerHistory.last_feed`. `visuals` is a copy of `VisualMapper.from_state()` for the same state the words come from (rule 2). Null while `moldy`, on the empty jar, in the tour, before naming, **during a feed**, and before boot or while a catch-up job runs. "During a feed" is `Session.is_feeding()`, D-124's `_feed_cap`: true from the Feed tap until the props have left. It isn't `_open_draft != null`: only a feed's commit (or `shutdown()`) clears the draft, so a feed the player leaves would keep the card away (T1's correction). `honest` is true when `RuleFacts.shows_danger(d) or s.mold_risk >= SimConstants.MOLD_WATCH` (0.3). The honest card shows the true word and icon, the HUD's own (`STATUS_UNHEALTHY_WORD`, "At risk", for `unhealthy`; settled by the director), and drops the stage word, the Best rise tile and the round-day ribbon (ux §26.4.1, rule 5). The stage word comes from `ShareCardData.stage_key()`, a table where `seasoned` shows "Mature" (game-copy §3.9.2). The Best rise tile is `maxf(PlayerHistory.best_rise, rise now)`, 0 on an honest card: `PlayerHistory` records a step's rise only when the step runs, so for up to 60 s after a load or a new starter it can trail the jar, and a card must never claim a best below the rise in its own picture (D-134) |
| 2. Jar picture | T2 | T3b emits `Bus.jar_picture_requested(request_id: int, size: Vector2i, visuals: VisualParams)`. T2's `ShareCapture` (`src/view/share_capture.gd`, new) builds a `SubViewport` with **its own `World3D`** (`own_world_3d = true`) holding a jar drawn from `visuals` (glass, starter, band, lid on, no feed props), art's slab, the backdrop quad, the card's lights and camera (art §25.4: yaw -18°, pitch 7°, 0.569 m, FOV 33.4° vertical, lens shift -0.040). The jar turns to the player's current turn, which only the view knows. `UPDATE_ONCE`, `scaling_3d_scale` 1.0, the tier's MSAA. After `await RenderingServer.frame_post_draw`, `get_texture().get_image()`, `Bus.jar_picture_ready(request_id, image)`, and the viewport is freed. T3b ignores a picture whose id isn't its latest request. A `moldy` jar is never rendered, because step 1 returns null and no request is sent |
| 3. Card layout | T3b | A 2D `SubViewport` (`src/ui/share/share_card_view.tscn`) at 1080 x 1350, with ux §26.4.1's slots: the picture, the name, "{stage} · since {date}", "Day N", the status pill (icon and word, rule 7), up to 3 tiles, the wordmark. Every string goes through `tr()`, the wordmark included. `UPDATE_ONCE`, then `get_image()` |
| 4. Encode and write | T3b | JPEG at quality 0.9 on a `WorkerThreadPool` task (8 ms on the Mac, against 155 ms for PNG), written to `OS.get_cache_dir() + "/share/card.jpg"`, overwritten each time |
| 5. Hand-off | T1 | `Session.share_file(path: String) -> bool` calls the bridge. On `share_finished(completed)`, Session stores `last_share_unix` when `completed` is true and resets the nudge backoff (§18.3), then emits `Bus.share_finished(completed)` |

- **Why its own world** (a change from the design round, following art §25.4 and ux §26.4.1): the card has a fixed rig and a plain backdrop, while the live jar may be lifted, open, at night or in the fridge. The capture adds no light to the main scene and can't change the live frame. The cost is a second jar's nodes for one frame **[unverified on the iPhone]**. **Settled** (director, 2026-12-22, P8-OD-8): art's fixed card rig with a plain backdrop. The card doesn't take the place's light in Phase 8, so mechanics §17.2's "in its place's light" is corrected in wave 1's docs pass. The jar shows **the live state only**, never a staged `at_peak` look (rule 2; art §25.4's "at_peak" was the mockup).
- **Cost:** one extra 3D frame plus two GPU readbacks (the 3D picture and the 2D card). Each readback stalls one frame. ux's "preparing" state (the card frame shows at once, the jar fades in) covers it **[unverified on the iPhone; T2 logs a `[share] capture_ms` probe line]**.
- **Frame cap:** T3b holds the active cap (`Bus.frame_cap_held(&"share", true)`) from the request until the sheet opens.
- **When the button shows** is ux §26.4's table. The HUD reads the state and `share_card() == null`. On the empty jar the button is **hidden** (settled by the director, P8-OD-10; mechanics §17.2's "locked with a reason" is corrected in wave 1's docs pass). While `moldy` it shows dimmed with the lock and a reason toast.
- **Erase all data and every discard** (start over and the mold discard alike, D-132) delete `cache/share/` (T1, `GameSession.SHARE_CACHE_FOLDER`).
- **Offline rule (rule 6, ADR-022):**
  - The game makes no network call.
  - It hands one local image file to the OS share sheet, only at the player's tap. No caption and no link (D-128).
  - The card has no URL, no tracking id and no device data.
  - The completion boolean is used locally and never logged.
  - The privacy page says nothing is sent anywhere (`PRIVACY_BODY_3`), so narrative adds one line in the same commit as the share flow: a card goes only where the player sends it.

### 18.3 Daily share nudge (`share_nudge`)

Accepted (D-128, ADR-023). This is game-designer's product rule (mechanics §17.3, BT-39) on the D-057 model: one more notification kind next to `warning_signs`.

- **When:**
  - At most 1 pending per kind, and at most 1 game notification a day: the warning alert wins that day.
  - Planned when the app goes to the background, and canceled at launch and resume. Same hooks as today's warning alert (`Session` on `NOTIFICATION_APPLICATION_PAUSED` and `FOCUS_OUT`, `Notifier.update()`).
  - Never the plugin's repeating mode. That mode alone would fill the 64-pending budget, and a player who stops playing would still get nudges. With this rule, they get one nudge, then silence.
- **Pure plan** (`src/core/notifier.gd`, T1):
  ```
  Notifier.share_gate(state: StarterState, env: EnvironmentState, prefs: ShareNudgePrefs) -> StringName  # &"" = go on
  Notifier.share_candidates(now_unix: int, utc_offset_s: int, time_min: int) -> PackedInt64Array
  Notifier.plan_share(state: StarterState, env: EnvironmentState, forward: ForwardRun, prefs: ShareNudgePrefs,
                      now_unix: int, utc_offset_s: int, warning_fire_unix: int,
                      candidates: PackedInt64Array = PackedInt64Array()) -> ShareNudgePlan  # fire_unix 0 = none
  ```
- **At background** (`Session._update_share_nudge()`, after the warning alert's plan, so its fire day is known):
  1. `share_gate()` checks the rules that rule out every day, cheapest first. If one applies, nothing is stepped and the plan is `ShareNudgePlan.none(reason)`.
  2. Else `share_candidates()` gives the player's time (`share_time_min`, default 18:00 local, clamped to 08:00 to 21:30, so never in quiet hours) on the next local days. Always two: today and tomorrow, or tomorrow and the day after once today's time has passed.
  3. `ForwardRun.run(state, env, candidates, real_now, utc_offset_s)` (`src/sim/forward_run.gd`, pure) steps a copy of the state, at most `ForwardRun.HORIZON_S` (48 h) ahead, and samples the label, the rise phase, `mold_risk` and Day N (`StarterSnapshot.day_number_of()`) at the first step at or after each candidate. **It's its own run** (D-132), apart from the warning's forecast, which is unchanged. Two runs at background cost more than one shared run, but the warning's code didn't have to change, and the nudge's run steps only for a player who opted in.
  4. `plan_share()` takes the first candidate that passes every rule below.
  5. Session prints a `[timing]` line (debug builds only, no name and no device data): `share nudge plan (background, fires at <unix>, <variant>): N steps, X ms`, or `(background, none: <reason>): ...`, or `(background, not run: <reason>)` when the gate stopped it. The iPhone session reads the run's cost here **[unverified on the phone; at most 48 h of 60 s steps, about 1/7 of a 14-day catch-up's]**.
  6. `Notifier.update_share(plan, name)` schedules it (title args `{name}` and `{day}`), and Session stores the fire time in `share_planned_unix` for the backoff.
- **The debug fire time (P8-Q1):** `candidates` replaces `share_candidates()` only for QA's `--share-nudge-in=<s>` (debug builds only): one candidate that many seconds from now, with every other rule still applied. The timing line then says `debug fire in N s`.
- **Skip reasons** (`ShareNudgePlan.skip_reason`, for tests and the timing line):

  | Id | Checked by | When |
  |---|---|---|
  | `empty` | gate | no state, or the empty jar |
  | `unnamed` | gate | before naming, which is the first run |
  | `off` | gate | `share_reminder` off |
  | `offer_not_seen` | gate | `share_offer_seen` false |
  | `no_permission` | gate | iOS permission not granted |
  | `fridge` | gate | the jar is in the fridge. Nothing changes while the app is closed, so the place now is the place at every fire time |
  | `shared_recently` | candidate | a completed share less than 20 h (`SHARE_RECENT_S`) before the fire time |
  | `paused` | candidate | the fire time is before the backoff pause ends |
  | `warning_day` | candidate | the warning alert fires the same local day: at most 1 game notification a day |
  | `honest` | candidate | the card would be honest at the fire time by the run: `unhealthy` or `moldy`, or `mold_risk >= SimConstants.MOLD_WATCH` (0.3) in any state. It's the same test as `ShareCardData.honest` (§18.2), so a nudge never invites a picture of a starter with warning signs, the watch stage included (director's ruling, mechanics §17.3). The player can still share an honest card from the button |
  | `no_forecast` | candidate | the run has no sample at that time. Never in the game |
  | `no_candidate` | | no candidate time at all |

  When every candidate is skipped, the plan carries the last candidate's reason.
- **Body variant,** picked from the run at the fire time, in this order (director's ruling, mechanics §17.3, game-copy §15.1):
  1. `round_day` when the fire time's Day N is 7, 30, 100 or 365 (`ShareCardData.is_round_day()`), so it's the info line's count and the card's ribbon day. That Day is kept in `ShareNudgePlan.day` and fills the title's and the round-day body's `{day}`.
  2. Else `at_peak` when the run says `at_peak` or `near_peak`.
  3. Else `plain`.

  The body key is `NOTIF_SHARE_BODY_<VARIANT>`. A round day never meets warning signs, because honest days are skipped.
- **The offer:** `share_offer_seen` turns true when the player answers the offer card (either button), and also when the player changes the reminder toggle in Settings first. ux §26.5 says the offer never shows after that, so without this a player who turned the reminder on in Settings would never get one. "Not now" on the card turns `share_reminder` off (mechanics §17.3). **Settled** by the director; mechanics §17.3 and BT-39 get the line in wave 1's docs pass.
  - **When the card shows** (`UiRoot.share_offer_due()`, T3b, ux §26.5): once per player, after the first completed share or from Day 3 (`SHARE_OFFER_DAY`), at an idle main screen. Never in the same run of the app as the warning alert's offer (that offer wins the slot), never while the Share button isn't enabled (moldy, empty, the tour, before naming), never during onboarding, and only while iOS can still say yes: the permission is not asked or allowed. With no plugin, or after a no, a reminder could never fire, so the card is skipped.
  - **Its buttons:** "Not now" calls `set_share_reminder(false)`. "Turn on reminder" calls `request_share_permission()` when iOS hasn't been asked, else `set_share_reminder(true)`. The body then crossfades to `SHARE_OFFER_ON` or `SHARE_OFFER_OFF`. If iOS gives no answer within Session's no-answer clock, the card leaves quietly with the reminder on.
- **Backoff:**
  - Session stores `share_planned_unix` when it schedules.
  - At launch or resume, a `share_planned_unix` in the past counts as delivered (`share_unanswered += 1`).
  - At 3, `share_pause_until_unix = planned + 7 days`, and the count goes back to 0 as the pause starts (D-132).
  - A completed share resets both.
- **Native ids:** `DeviceNotifierBackend.POOL_BASE` gains `"share_nudge": 4300`, with the same `POOL_SIZE` 3. That's 9 native ids in all, and 2 pending at most, far under iOS's 64. `_sweep()` and `all_native_ids()` cover the new pool, because they loop over `POOL_BASE`.
- **Tap:**
  - `DeviceNativeBridgeBackend` connects the notification plugin's `notification_opened` and maps the native id back to our kind with `kind_for_native_id()`, over every `DeviceNotifierBackend.POOL_BASE` pool. **The dev overlay's test notification** (pool `warning_signs_test`, 4200) sends the warning's own title and body, so its id reads as `warning_signs`. An id outside our pools is ignored.
  - The bridge is built before `NotifierBackends.for_platform()`, whose plugin `initialize()` replays a tap that arrived while Godot loaded, and it re-emits the kind deferred. On a cold start Session keeps the latest kind (`_pending_open_kind`) and emits `Bus.notification_opened(kind)` once it's booted, in the foreground and with no catch-up job: after `session_ready`, or at the end of the resume flow. Erase and start over drop it. **[src; the cold start is unverified on the device]**
  - **A notification shown in the foreground counts as opened.** The plugin also emits `notification_opened` from `willPresentNotification`, with no tap, when one of ours is delivered while the game is in front. Session cancels both kinds at launch and resume, so this happens only in a race at the fire time, or with the dev overlay's test. The game treats it like a tap: a share nudge opens the preview if the main screen is idle, and a warning just leaves the game where it is. That's harmless, and telling the two apart would need a plugin change, so it stays.
  - For `share_nudge`, T3b (`UiRoot._on_notification_opened()`) waits up to 12 s (`SHARE_TAP_WAIT_S`) for the launch cover and any catch-up, then one more frame, and opens the share preview if the main screen is idle. If the return flow, an attention sheet, any card or sheet, the tour or naming is up, the request is dropped, not queued (ux §26.5). `last_share_tap` records `opened` or `dropped` for tests. Every other kind only opens the game.
  - The cold-start path is on the iPhone checklist (§18.11).
- **The time picker's clock:** ux §26.5 asked for the phone's 12- or 24-hour setting through the plugin. Ruling: no plugin member for it now. The picker formats with `Keys.format_time()` like every other time in the game (game-copy §1.3, 12-hour), so the picker and the notification agree. **Settled** by the director: a game-wide 24-hour option isn't on the user's Phase 8 list, so it goes to the roadmap's "Later" list (P8-OD-9 closed for Phase 8).
- **Permission (D-134, ux §26.5, T3b's ask and the wave 3 ruling):** one iOS permission covers both kinds, and iOS asks at most once.
  - **Where the ask happens:** the warning alert's own opt-in (D-057, D-074, unchanged), the offer card's "Turn on reminder", and the Settings reminder toggle. The last two ask in context, and only while iOS hasn't been asked (`Session.notification_permission()` is `NOTIFY_NOT_ASKED`). Otherwise they just set the intent (`set_share_reminder()`).
  - **`Session.request_share_permission() -> bool`** turns the reminder on (`set_share_reminder(true)`, which also marks the offer seen and saves), sets `notifications_asked`, asks iOS, and starts the same no-answer clock as `request_notifications()`. It returns true when granted at once, else the answer comes with `notification_permission_changed`. **It never turns the warning alert on,** now or when a late answer comes: it doesn't set the intent flag `request_notifications()` uses, so `settings.notifications` stays the player's own choice (D-025).
  - **After a no:** the Settings toggle shows off and disabled, with the denied note (`NOTIF_PERM_DENIED_NOTE`), and the time row hides. The game never asks again. The way out, "Open iOS Settings", stays on the warning alert's row, because it's one permission. The player's intent (`share_reminder`) is kept, so a later yes in iOS Settings shows the toggle on again at the next resume, with no new tap.
- **Tests (T1 units, QA rows):**
  - Every skip rule, the 20 h rule, quiet hours and the time limits, as table tests on `plan_share` with a fake forward run (BT-39). A watch-stage day (`mold_risk` 0.3 in a state that isn't `unhealthy`) is skipped like an `unhealthy` one.
  - The variant order: a round day at peak gives `round_day`, a peak on another day gives `at_peak`, and the rest give `plain`.
  - Backoff over launch and resume.
  - The pool rotation for a third id.
  - A cold-start tap held until `session_ready`.
  - Erase and start over cancel it.
  - As built (T1, T3b): the gate's reasons and `ForwardRun`'s sampling and step count (`tests/unit/core/test_phase8_share_nudge.gd`, `tests/unit/sim/test_phase8_wave2_sim.gd`), the native id map with the test pool read as the warning (`test_phase8_device_bridge.gd`), and `request_share_permission()` leaving the warning alert off (`test_phase8_wave2.gd`, `tests/unit/ui/test_phase8_share_offer.gd`).

### 18.4 System text size replaces the in-app selector

Accepted (D-128, ADR-024).

- **Read (T1):** `NativeBridge.text_size_category()` at boot and on `NOTIFICATION_APPLICATION_FOCUS_IN`. Both the Settings app and the Control Center slider take focus from the game, so focus-in catches every change without a native observer.
- **Map (ux's table):** a pure `TextSizeMap.step_for(category: String) -> float` in **`src/core/text_size_map.gd`** (T1). The design round put it in `src/ui/theme/`, but Session emits the step, and core can't call ui (§1).

  | iOS category | Our step |
  |---|---|
  | `XS`, `S`, `M`, `L` (the default), unknown, `""` | 1.0 |
  | `XL`, `XXL` | 1.25 |
  | `XXXL` and every accessibility size (`AccessibilityM` to `AccessibilityXXXL`) | 1.5, the cap |

  The three steps keep their tested layouts (D-109, now with the SE 3 at 150% too). `TypeScale` is unchanged. The bar labels keep their 16 pt cap, and the long-press popup stays at 200%.
- **Flow:**
  - Session emits `Bus.text_scale_changed(step)` when the step changes.
  - `UiRoot.set_text_scale()` already rebuilds the Theme, and tests keep calling it directly. T3b connected the signal in `ui_root.gd` in wave 2.
  - The layout matrix's `--texts=` flag keeps forcing steps.
  - Settings shows a note row instead (`SETTINGS_TEXT_SIZE_NOTE`): the text follows the phone's own size.
- **Removed (wave 2, done; a `grep` of `src/` at f05dfdf finds none of them):**
  - the settings sheet's text size row and its `text_scale_chosen` signal (T3b)
  - `UiRoot._on_text_scale_chosen` (T3b)
  - `SettingsStore.text_scale` and `TEXT_SCALES` (T1)
  - the row's copy keys (narrative)
- **Migration:** none. An old `settings.cfg` with `text_scale` loads quietly, and the key drops at the next `save_settings()` (the D-081 pattern). The save is untouched, and nothing has shipped. QA's SAVE-22 pins it (`tests/integration/test_ac11_save.gd`, and the Session boot in `tests/unit/core/test_phase4_session.gd`).
- **Risk:** players with large system text now land on 150% without choosing it. D-128 adds the SE 3 at 150% to the layout checks for that reason.

### 18.5 Filling to the brim, and overflow

Accepted (D-128, ADR-025, spec §23 v1.4). The user's rule: pours stop only when the jar is full to the glass edge, not at the band. Numbers and physics are the scientist's (spec §23.1, §23.2, V38 in §23.5). Game rules are game-designer's (mechanics §17.4).

- **Constants (T1, `SimConstants`, wave 0):**

  | Constant | Value | Meaning |
  |---|---|---|
  | `BRIM_ML` | 723.0 | Art's measure from the GLB |
  | `PASTE_G_PER_ML` | 1.074 | The game's existing 0.2 mm per g. The scientist rates it medium confidence for the bounds, low for the exact value |
  | `BRIM_G` | 776.5 | Written as its own literal, not `BRIM_ML * PASTE_G_PER_ML`, which gives 776.5020000000001 |

  `BRIM_G` replaces `JAR_CAPACITY_G` (200 g) as the pour limit in wave 1. Its users:
  - `JarDraft.room_g()` (mechanics calls it "space left")
  - `FeedLimits.check()`
  - `FeedRecipe.repeat(last, avail_g, capacity_g, scrape_g)`, which already takes it as an argument, so only `GameSession` changes
  It moves to `ContainerProfile` when a second container exists.
- **Overflow is derived, not stored.** A risen starter above the brim spills, and the grams that spill are really gone. Mass only ever falls by spilling, and `peak_rise` is already the highest rise since the last action, so the whole history of the spill is one pure function of stored fields:
  ```
  jar_g(s)      = min(s.mass_g, BRIM_G / s.peak_rise)    # what is in the jar now
  overflow_g(s) = s.mass_g - jar_g(s)                    # what ran down the outside since the last action
  ```
  - `mass_g` keeps its meaning, "grams after the last action". No new save field, no version bump. An old save needs no migration: `mass_g` was at most 200 and `peak_rise` at most 3, which gives 600 < 776.5, so `jar_g` equals `mass_g`.
  - The capacity rule counts kept + flour + water at rise 1, because every action stirs.
  - Catch-up stays exact (V17 holds, because it's a pure function of stored fields), and the forecast gets it for free.
  - The next action realizes the loss: its keep clamp reads `jar_g`, and it sets `mass_g` = kept + flour + water as today.
  - `Sim.jar_g(state)` and `Sim.overflow_g(state)` (wave 0) are the only place the formula lives. In wave 1, every reader of "what is in the jar" switches from `mass_g` to `Sim.jar_g()`:
    - the info line's weight (D-086)
    - the share card (it shows no weight, but `visuals` does)
    - `FeedLimits.hooch_g()`
    - `FeedLimits.jar_g(s, hooch_choice)`, which starts from `Sim.jar_g(s)` instead of `s.mass_g` (a different function, despite the name)
    - `JarDraft`'s starting contents and the keep clamp (`_kept`)
    - `VisualMapper`'s level, surface, hooch and band
  - QA's list gets a check that no file outside `src/sim/` reads `mass_g` for display or limits.
  - D-091's "no drift" holds for stored state. The shown weight now falls when the starter spills.
  - No health or mold effect.
  - The lid is the loose lid: paste oozes through its threads. It never lifts, pops or bulges.
  - The `rose_over_top` event fires once between two actions (feed, adjust or discard), when `overflow_g` first reaches 5 g, catch-up included. It isn't once per rise cycle, because a starter can rise again after the fridge without a feed (V38's fridge case; game-designer corrects mechanics §8). Under 5 g there's only the smear. The journal line ("About {g} g ran down the jar.", journal kind `spill`) is written only at the next commit or discard, from `Sim.overflow_g()` of the state before the action, just before that action's own entry. The rule is evaluated at step boundaries like every rule (§7). T1 writes it in `src/sim/events/rules/` (§18.11).
    - **It fires in danger.** A spill is a neutral physical fact, not good news, so the `shows_danger` guard on good-news rules (§7, D-048) doesn't apply to it.
    - **The daily info cap can drop it.** It's an `info` event, so it counts toward the cap of 4 a day, and a busy day can leave it out. Nothing is lost: the journal line reads the grams from the state, not from the event, so it carries the spill either way. Both points were accepted by the director.
- **Science checks (sci, wave 1):**
  - `sim.py` gains `jar_g`, `overflow_g` and V38. `vectors` passes with one change: V33's capacity check (200 becomes 776.5). V27 doesn't move.
  - All 31 golden traces stay byte-identical. Only `manifest.json`'s `capacity_g` changes.
  - QA reruns `sim.py vectors` and `trace` plus `diff -rq` at the merge.
  - Tests that hard-code 200: HF-02 and any literal in the 8 files that use `JAR_CAPACITY_G` (QA greps).
- **The fill table (T1 from wave 0, no placeholder):**
  - The jar isn't a plain cylinder: 162 mm inside, from the floor at y 8 mm to the lip top at y 170 mm. The body is r 38.5 mm and straight up to 129 mm of fill (642 g), the shoulder runs from 129 to 141 mm, and the neck is r 34.0 mm up to the brim (art, measured from `jar_v0.glb` by `art/blender/scripts/measure_jar_volume.py`).
  - Art's `assets/3d/classic_jar_fill_table.json` is merged: 146 heights in m, one per 5 ml from 0, `heights_m[0]` 0.0 and the last 0.162 (`--table` output, `brim_ml` 723.4, `brim_snap_ml` 723.0). T1 copies it into `ContainerProfile.fill_table` as a `PackedFloat64Array` (64-bit, so the copy equals the JSON exactly). A T1 test fails if the copy and the JSON differ.
  - `JarFill.height_m(volume_ml)` in `src/sim/` is pure: a lookup with linear interpolation, 0 at or under 0 ml, and exactly 0.162 at 723.0 ml or more, so a full jar never shows a gap. `BRIM_ML` stays 723.0 and `BRIM_G` 776.5, the only authority for the pour stop and the overflow.
- **What `VisualMapper` draws from the table (T1, wave 1; the fields exist from wave 0):**

  | Field | From | Range |
  |---|---|---|
  | `level_m` | `JarFill.height_m(jar_g / PASTE_G_PER_ML)`. `LEVEL_M_MAX` goes from 0.042 to 0.162. Wave 0 keeps today's `mass_g * LEVEL_M_PER_G`, so nothing on screen moves until wave 1 | 0 to 0.162 m |
  | `surface_m` (new) | the risen top, `JarFill.height_m(jar_g * rise / PASTE_G_PER_ML)`. `JarGeometry` and the shader read it instead of `level_m * rise`. Exact in the shoulder, and identical below 129 mm | 0 to 0.162 m |
  | `hooch_m` (new) | **Settled** (art confirmed it with two fixes; T1 built it as `VisualMapper.hooch_m_of()` and tested it in `test_hooch_m_follows_arts_two_fixes`). The hooch layer's thickness, measured down from the risen top, with one density, 1.074 g/ml (`PASTE_G_PER_ML`), for the paste and the hooch alike:<br>`v = jar_g * rise / 1.074`<br>`m = height_m(v) - height_m(max(v - hooch_g / 1.074, 0.0))` (fix 1: the inner clamp)<br>`floor = 0.0008 * smoothstep(0.05, 0.10, hooch_depth)` (fix 2: today's `hooch_th()` ramp, so the band never pops on)<br>`hooch_m = min(max(m, floor), 0.025)` (D-128, art §25.5)<br>`hooch_g` is `FeedLimits.hooch_g(s)`. 0 while `hooch_depth` is 0. `hooch_depth` stays for the look | 0 to 0.025 m |
  | `spill_g` (new) | `Sim.overflow_g(s)`. T2 draws the smear down the outside (built in wave 2, art §25.8.1). The next action wipes it | 0 to `mass_g` |
  | `spill_dry` (new in wave 2, T2's ask) | `VisualMapper.spill_dry_of(s)`: `smoothstep(7 h, 12 h, since_feed_s)`, 0 wet to 1 dry. The smear ages from `since_feed_s`, an approximation the scientist accepts. Read only while `spill_g > 0`. Derived, so no save field | 0 to 1 |
  | the 6D loose layers (`feed_flour_m`, `feed_water_m`) | through `JarFill` too, above the settled top, so a big feed in the shoulder stacks right | as today |

  Every field is now in `VisualParams.UNIFORMS`, and `PENDING_FIELDS` and `PENDING_UNIFORMS` are empty: `surface_m` and `hooch_m` moved in wave 2, and `spill_g`, `spill_dry`, `side_density` and `side_size` in wave 3, once T2's `starter_common.gdshaderinc` declared them (T1's 822543a). `StarterUniforms.apply_smear()` sets the smear's own three uniforms (`tint`, `spill_g`, `spill_dry`).
- **The smear (T2, wave 2, art §25.8.1):** `Overflow_Smear` is three runs on one thin shell outside the glass, revealed from `spill_g`, alpha scissor, hidden during a feed. Its color is the paste's own `tint`, drying to the liner's dried film: `mix(tint, DRIED, spill_dry)`. Pinholes are lighter than the paste, never darker (art §25.9.7), because dark specks on starter look like mold.
- **When the spill eases and when it snaps** (the coordinator's ruling of 2026-12-23, T2's a946c8b, `World._snap_spill()`):
  - A spill that happens now eases in and flows down: one that grows while you watch, or the one a feed just caused. After a feed that spilled, the smear restarts from 0 g and waits there while the feed's props are still on screen (`_hold_fresh_spill()`).
  - Boot, resume, a place change and the end of the time-lapse snap it to the state, so a spill that happened while you were away is simply there. Boot and the time-lapse's end snap every field through `set_visuals`.
  - `spill_dry` always moves with `spill_g`, never on its own (`VisualEaser.SPILL_FIELDS`): snapping one snaps the other, so a wet smear never fades in already dry, and a dry one never flashes wet.
- **Geometry (art, wave 1):** the shader alone isn't enough.
  - `Starter_Body` gets about 24 side rings, dense near the shoulder and still under its 4,000-triangle budget, plus a vertex-shader radius clamp to the inner profile r(y). The clamp also shrinks the cap disc.
  - `custom_aabb` grows to the brim plus the dome (y 0.180).
  - `Starter_Liner` is rebuilt to the brim, following the shoulder, with UV v = height kept.
  - **Band:** it sits on the outside of the straight body only. It caps at 129 mm of fill (642 g), and above that it parks at the shoulder, y 0.135 (art §25.5).
- **Pour stop:** a pour stops at `room_g() == 0`, exactly as today. Only the number changes. ux §26.9's ease toward the brim is T3's and T2's.

### 18.6 Start over

Accepted (D-128, mechanics §17.5, ux §26.7, progression §9.2). It reuses today's mold path, with no new action class.

- **Sim and core (T1):**
  - `DiscardStarterAction.to_empty_jar()` gains `cause: StringName` (default `&"mold"`). `&"retired"` is accepted (D-128, P8-OD-1).
  - A `retired` discard is allowed in any state except `moldy` and the empty jar, and never during the tour, before naming or during a feed (`Session.is_feeding()`, §18.2). `apply()` refuses it before naming or during a feed with the not-ready reason, and the tour is sandboxed.
  - While `moldy`, the Settings row opens today's mold flow instead, so the safety copy always runs (rule 5).
  - **The row's state comes from Session** (T1): `Session.start_over_row() -> StringName` gives `START_OVER_HIDDEN` (`&"hidden"`) before boot, during a catch-up, in the tour, before naming, on the empty jar (it has "Start again" already) and during a feed; `START_OVER_MOLD_FLOW` (`&"mold_flow"`) while moldy; else `START_OVER_ROW` (`&"start_over"`), the confirm page, then `apply(DiscardStarterAction.to_empty_jar(&"retired"))`, naming and `StartAgainAction`. `Session.can_start_over() -> bool` is `start_over_row() == START_OVER_ROW`. The UI reads these and never repeats the rules.
  - What follows: the memorial (cause `retired`, the same stats, no `MEMORIAL_CAUSE_UNFED` line), the empty jar, then straight to naming, with no restart page, then `StartAgainAction(name)`.
  - `restart_preset()` counts only `mold` memorials, so M.'s spare stays the first loss's rescue. A retired restart always uses `restart`.
- **Kept and reset:** exactly as for a mold restart (progression §9.2). `reset_for_new_starter()` runs, the old starter's waiting events are withdrawn, and the place goes back to the counter. Kept: the journal (the old chapter closes), every memorial, `last_feed`, unlocks, the trait ring, settings, coach flags and the share reminder's state.
- **View (T2):** the jar's turn goes back to 0 when the jar empties (ux §26.7). It's view state (§18.7), so no signal is needed: the view already sees the empty jar.
- **Notifications:** the `apply()` path already runs `Notifier.update()`. The warning alert is canceled because the jar is empty, and so is the share nudge (empty is a skip rule). A buffered nudge tap is dropped (§18.3).
- **Share cache:** deleted.
- **Safety:**
  - One `apply()` means one atomic save, and `save.prev` keeps the pre-discard save as today.
  - A kill after the commit, naming included, relaunches to the empty jar, as for mold. The save holds the empty jar until `StartAgainAction` commits.
  - There's no undo. The guard is ux's single confirm page, whose safe choice is "Keep {name}", with §21.2's 500 ms double-tap guard on "Start a new starter". One step is enough because nothing is lost for good: the journal keeps the old chapter and a memorial.
  - "Erase all data" (D-062) stays in Settings as the full wipe.
- **Save:** `Memorial.cause` already exists. A new value needs no bump before release.

### 18.7 The free 360° turn

Accepted (D-128, ADR-026, mechanics §17.6, ux §26.8). The jar turns on the table, not the camera. The kitchen wall is baked only to ±82° of camera yaw (ADR-016, D-078), so a camera orbit all the way around would show the unbaked back of the room.

- **Gesture (ux §26.8):**
  - A one-finger horizontal drag on the main screen turns the jar about its vertical axis, without limit, 0.5° per pt, with inertia (τ 250 ms, off under reduce motion).
  - The vertical part still pitches the camera.
  - The camera's yaw stays at the home yaw (-12°).
  - A drag that starts on the lid twists the lid, as today.
  - Feed mode is unchanged: drags there stay with the feed, and the jar doesn't spin.
- **Code (T2):**
  - `OrbitCamera` sends the horizontal part of a main-screen drag on the route the held jar already uses (`held_turned(dx_pt)` today, generalized). `YAW_LIMIT` and `YAW_BAND` stop applying to free orbit, and only focus presets set yaw.
  - **No Bus signal.** D-128's list named `jar_turned`, but the turn starts and ends in the view: `OrbitCamera` to `World` to `JarHold`. Nothing in ui or core needs it, so it stays a view-internal signal and T1 leaves it off `Bus`. **Settled:** the director drops `jar_turned` from Bus and amends D-128. If ui ever needs to know about a turn, it becomes a Bus signal then.
  - `JarHold` keeps `turn_deg` on the counter. The set-down no longer eases to the nearest whole turn (`jar_hold.gd` lines 99 to 156 today).
  - `World._apply_jar_transform()` stays the only writer of the jar's transform.
- **Split the jar root (T2):**
  - `JarAnchor` holds position and lift.
  - Its child `JarTurn` holds the yaw.
  - The glass, the starter and the band turn with the jar. **The lid turns with it only while it's on.** Off, it stays where it lies (mechanics §17.6).
  - The inspect spoon (today `jar.add_child(spoon)`, `world.gd:189`) and anything else that must face the camera hang on the anchor. So inspect never forces a turn.
- **Turning to a spot:** views that frame a spot on the jar turn it to the spot over the camera's own move, the short way, with a cut under reduce motion (`World._turn_to_spot()`, T2):
  - The mold close-up turns to 0 over the camera's focus time (`SPOT_TURNS`), because the colonies were placed and reviewed at turn 0 (D-023, rule 5: the mold must be seen).
  - The bubbles close-up turns to 175° over 0.9 s (`BUBBLE_SPOT_DEG`, `BUBBLE_TURN_S`), side mask v2's column of big voids (art §25.9.2: 160° to 190° all work). Nearly a half turn, so it gets its own time, and a cut under reduce motion. Only with mask v2 bound and `big_bubble` above 0 (`World.bubble_turn_wanted()`). On the Phase 7 wrap mask no turn beats 0, so it's skipped.
- **The mold close-up near the brim (D-133, amends D-079 for the view only):**
  - Above about 142 mm of fill the lid's skirt hides the top from every pitch the close-up tries (`OrbitCamera.mold_blocked()`: the search from 38° down to `MOLD_PITCH_MIN` 10° hits the lid at rest). A full jar rarely goes moldy (the top above 142 mm at mold needs a peak rise under about 1.06), but rule 5 says the mold must be seen.
  - Then the view lifts the **locked** lid along its trip's path, with no twist animation and no sound, frames the real top from 38°, and puts the lid back as the camera releases: the way it came, or at once under reduce motion. The camera waits until the lid is clear of the rim (`LID_LEAD_T`), and the whole trip takes the holders' own time (`JarLid.UNSCREW_S + CARRY_S`).
  - It's a look, not an action. `JarLid` stays on and locked: no lid events, no `Bus.lid_changed`, no gestures, no spoon, no wisps or smell. Feeding stays blocked and the discard flow is unchanged, so the sim and D-079's rule (the jar stays closed at mold) are untouched.
  - Tests (`tests/unit/view/test_lid_sight.gd`): at 135 mm the glass sees the top and the lid stays on; at 150 and 162 mm the lid lifts; a cancel puts it straight back, and reduce motion cuts. Drawing the colonies on the paste's side instead was rejected (D-133).
- **Inertia** stops before any inspect, smell, feed, event or "Show me" camera move.
- **Idle return:** none for the jar. The camera's pitch and zoom keep their 20 s return.
- **State:** view-only. `turn_deg` is never saved and never in the sim. Launch shows turn 0, art's composed facing. The turn survives a lift, a put-back and a move, which refines D-096. It goes back to 0 on a start over (§18.6). The share card renders at the current turn (§18.2).
- **Shader:** the side bubble mask wraps around (2048 x 512, `SIDE_REPEATS` 1), and the liner streaks repeat twice, so every angle is valid. A transform change costs nothing measurable.
- **Tests:**
  - Visual goldens stay at turn 0.
  - `test_phase3_rows` AC-03.8 checks pitch only.
  - New: unbounded turn, the turn kept over lift and put-back, the lid turning only while on, the spoon facing the camera at any turn, the spot-turn for `mold_found`, and the reset on start over.
  - LINT-16 (rays through `OrbitCamera`) is unchanged.

### 18.8 Bag names, pour streams and close-up bubbles

Accepted (D-128, art §25.1 to §25.3, ux §26.10). View work is T2's, from art's specs.

- **Bag names (ux §26.10, roadmap Phase 8):**
  - **Screen-space tags carry the names.** Art measured a printed word at only 4 to 6 pt on the SE's counter view. Each bag and the jug gets a tag with its 18 pt icon and its name (`FLOUR_*`, `COUNTER_BTN_WATER`) through `tr()`. Tags show with the controls and hide with them while you work by hand, and a touch on one passes to its prop.
  - **No new contract.** 6D already has the seam: `ui_root.gd` hands the counter `WorldView.prop_rect(id) -> Rect2` as a `Callable`, and `PropTag` places the pour tag from it. The name tags use the same call, keyed by the prop ids of art's 6D props contract (the ids `feed_tapped` sends). No Bus signal is added.
  - Tags are T3b's (`src/ui/feed/**`, wave 2). T3b places them above the prop, or below it when that would cover another prop, never overlapping each other or the live plate.
  - **A printed word in 3D is a bonus (art §25.3):** a cream paper label on each bag with a geometry icon in the prop mesh, and the name as a shaded `Label3D` with an alpha-cut opaque prepass, through `tr()`. Words baked into a texture would break rule 3. That's 5 `Label3D` draw calls during the feed only. They're the first thing dropped if the feed's draw calls are tight (settled by the director).
- **Streams (art §25.1):**
  - One static mesh per stream, bent in the vertex shader from uniforms (spout point and velocity, gravity, landing height, rate, time). The CPU only sets uniforms: no per-frame mesh rebuild, no garbage.
  - **Opaque only.** `glass_front_b` overwrites what's behind it from the opaque-only screen copy, so a transparent stream inside the jar would vanish (D-009 holds). The flour uses alpha scissor, which still draws in the opaque pass. No screen or depth reads, no refraction, no `GPUParticles3D`.
  - **One stream at a time.** 6D's `HandFeedView` has a single `_stream_kind`, so there's never a second stream to budget for.

    | Stream | Mesh | Draw calls |
    |---|---|---|
    | Water | tube 14 sides x 40 rings, 1,092 triangles; a landing ring (crown, ripples, puddle, about 300 triangles); 8 droplets in one `MultiMesh` | 3 |
    | Flour | a curtain; 6 clumps in one `MultiMesh`; a puff of 48 quads in one `CPUParticles3D`; a mound (or the starter shader's dry flour) | 3 or 4 |
    | Starter into the discard bowl | tube 16 sides x 64 rings, about 2,030 triangles, covering the lip, the fall and the coil | 1 |

  - Particles: at most 64 instances and at most 2 systems alive at once (art §9).
  - The stream's thickness follows the shown g/s, so ux's ramp and the ease at the brim are visible. Reduce motion keeps the stream and drops the splash and puff.
  - **T2's wave 2 choices, as built** (`src/view/pour_streams.gd`, `src/view/shaders/pour_*.gdshader`, 8db0a87):
    - **It lands in a stylized way.** `PourStreams.aim()` bends the horizontal exit speed just enough that the stream lands inside the jar's mouth or the bowl, keeping the vertical speed (art §25.1 "Jar side"). It's a cheat on purpose, so the picture never shows paste or flour landing where the grams don't go. The thickness follows the nominal exit speed.
    - **The flour curtain is procedural noise,** no texture (`pour_flour.gdshader` with `noise.gdshaderinc`), 15 to 25 mm wide, drawn with alpha scissor.
    - **The paste's color** in the starter stream and the bowl is `HandFeedView.FILL_BASE` (0.93, 0.88, 0.78) times the state's tint, the same paste the jar shows (rule 2).
    - QA's `QualityTier.dbg_streams_off` hides the streams while the pour, its grams and its sound go on (§18.9).
- **Bubbles up close (art §25.2, §25.8.6, §25.9.2; built in T2's eb44f90):**
  - Shader only, in `starter.gdshader`: concave pocket normals from the mask gradient using the taps we already take (no new side taps), a wet contact rim, and 2 taps on the cap (`TAP_TOP`). About 60 ALU per starter fragment in all.
  - **`p8_depth` follows the zoom.** `JarView.set_close_depth(zoom)` sets it every frame from the camera's zoom, `smoothstep(1.1, 1.5, zoom)`: 0 up to 1.1x, so the 1x home view is pixel-identical to Phase 7's approved look, and 1 from 1.5x (the bubbles close-up is 1.6x, the held zoom 1x to 3x). Only a change reaches the material. `dbg_close_bubbles_off` holds it at 0.
  - **The side layer reads its own amounts,** `VisualParams.side_density` and `side_size` (0 to 1, wave 2, in `UNIFORMS` since wave 3), from `VisualMapper`: an effective side rise (the rise plus up to 0.2 of what it fell from its peak, so the side keeps a little of the peak's foam), density `0.15 + 0.85 * (rise - 1) / 1.5`, and size from `SIDE_SIZE_BY_RISE`, a copy of art's `art/textures/side_mask_v2_coverage.json` that a sim test checks. Mold and the crumb heap set the density to 0, and liquid shrinks the size. The cap and the pops keep `bubble_density` and `bubble_size`.
  - Side mask v2 (`assets/textures/starter_side_mask_v2.png`, about 60% coverage at rise 3.0) is bound when it's in the build; the Phase 7 wrap mask stays the fallback. No `bubble_merge` field was added.
  - The bubbles still come from the state (rule 2): zoom shows the same signs bigger, never extra ones. Reduce effects (Tier A) keeps today's look.
- **The side tap bug (art found it; I confirmed it in the source):**
  - `src/view/shaders/starter.gdshader` line 36 has `const float TAP = 1.5 / 512.0;`, used for both gradient taps on the 2048 x 512 wrap mask. So the u tap spans 6 texels, not 1.5, and the cavity light and pocket tilt lean sideways.
  - The fix is `TAP_SIDE = vec2(1.5 / 2048.0, 1.5 / 512.0)`. **Done:** T2 landed it in wave 2 with the close-up bubbles (eb44f90), and the 38 jar goldens were rebaked once (215bd22, Metal Forward Mobile and Compatibility, Mac estimate).

### 18.9 Performance budgets at 120 fps on the A15

Accepted as targets (D-128). Every row still has to be measured. GPU time reads 0 on Metal in 4.7.2, so the device gate is frame time.

| Item | Device gate, iPhone 13 Pro at cap 120 | Mac estimate used for steering (Vulkan GPU time, 17 Pro pixels) |
|---|---|---|
| Feed with a pour stream (one at a time; art's estimate 0.2 to 0.4 ms on the A15) | PERF-6D's bars hold: at least 99% of frames within one refresh (8.33 ms), and no frame over 25 ms besides the commit frame | Stream on vs. off: GPU p50 +0.5 ms or less, CPU +0.2 ms or less per frame, no per-frame allocation, no mesh rebuild |
| Held jar at 3x, close-up bubbles (no new side taps beyond the `TAP_SIDE` fix, +2 taps and about 60 ALU on the cap; art's estimate 0.2 to 0.4 ms when the starter fills the screen) | Same bars, plus D-124's lift, turn and zoom run, which is still owed | Close-up on vs. off: GPU p50 +0.8 ms or less. No extra draw calls |
| Share capture | Off the gate. One long frame allowed, behind the "preparing" state. `[share] capture_ms` logged | Logged |
| Free turn | Same as orbit today | 0 (a transform) |

Art's estimates fit inside 1.0 ms per effect on the A15, but the gate is the frame-time bars, not a GPU number.

- **Draw calls:** the heaviest feed adds 4 (the flour stream) plus the 5 optional `Label3D` words, so 9. §11's budget of under 30 in total still applies, and QA reads the count in the feed's `[render]` probe line. If it's tight, the `Label3D` words go first (the screen-space tags carry the names).
- **A/B switches (built):** `QualityTier.dbg_streams_off` and `dbg_close_bubbles_off`, static and read live each frame. Release builds ignore them: code reads them through `streams_off()` and `close_bubbles_off()`, which also check `OS.is_debug_build()`. `perf_6d_mac.sh` sets them by name through `tests/perf/perf_switch.gd`, and the scrubber has `--close-bubbles-off`. So each effect's cost is a measured difference, not a guess.
- **The F3 line and the layer rule (T1's 7566e43, T2's ask):** `DevOverlay` (`src/core/dev/`, core) shows `QualityTier.dev_line()` (`src/view/`, view), "A/B: streams off, close bubbles off", only when a switch is on. That is the only place where core names a view or ui class: **[ran]** a search of `src/core` and `src/sim` for every `class_name` in `src/view` and `src/ui`, comments stripped, finds only this call. Ruling (ADR-030):
  - **Acceptable for Phase 8.** It's a read of a static string, in debug builds only (Main adds the overlay only when `OS.is_debug_build()`), with no behavior and no state.
  - **The fix, at T1's next change to the overlay:** move `dev_overlay.gd` (and its `.uid`) from `src/core/dev/` to `src/main/dev/`, and its test from `tests/unit/core/` to `tests/unit/main/`. Main is the one layer that may see every other layer (§1), T1 owns both folders (D-129), and the release preset plan already excludes `src/main/dev/*` (§17.11). No code changes: `Main` names the class, not the path. `dev_flags.gd` stays in core, because Session reads it.
  - The other fix, the view pushing its line through `Bus`, would add a signal and a dependency just for a dev label, so it's not worth it.
- **QA:** `tools/qa/perf_6d_mac.sh` gains `stream` and `close_bubbles` modes. The device run reads the existing `[render]` refresh-bucket probe lines.
- **Fallback:** if the device misses a bar, Tier B drops the stream's displacement first, then the close-up layer. The frame rate never drops.
- **First-use pipeline compiles (T2's `feed_pace --pipelines`, 70603b1; a likely Android item):** a cold run with an empty `user://` shader and pipeline cache, then a warm run on the same cache, through the paced hand feed at 120 Hz (Mac estimate, Apple M4, 2026-12-23):

  | Run | Pipelines the pours compile | Slowest pour frame | Frames over 33.4 ms |
  |---|---|---|---|
  | Vulkan (MoltenVK) cold | 1 to 2 draw and specialization pipelines on each of a pour's first 2 frames: starter 2, flour 4, water 3 | 13 to 43 ms on those frames (flour's 43.2 the slowest) | 2 |
  | Vulkan warm | the same counts, now quick from the cache | 8.8 ms | 0 |
  | Metal cold | 0 draw pipelines (specialization only) | 11.0 ms | 0 |
  | Metal warm | 0 draw pipelines | 9.3 ms | 0 |

  So on the iPhone (Metal) first pours compile no draw pipelines, and nothing is needed. On Vulkan, which Android uses, a player's first pour of each kind can drop a frame or two until the cache fills. The counter's entry frame (QA-P6-58's tap frame, a watch item) also compiles 3 surface pipelines in every run, and a warm cache shortens it (Vulkan 71.1 to 38.8 ms, Metal 42.2 to 23.3 ms). **For the Android phase (D-054):** a material warm-up at boot or at the counter's entry (draw each stream's material once, off screen) is a likely item, to be measured on an Android device before it's built. The 4 runs' perf gate lines failed on cadence and the spoon's step, the open item D-134 already tracks, not on these compiles. Evidence: `feed_pace` logs and CSVs in the coordinator's scratch folder `w3cold/` (not in the repo).

### 18.10 Landing the UI rework

Accepted (D-128, ADR-027): direction B, "Cobalt Morning" (ux §26.2, §26.3). It lands in slices that each pass `tests/run.sh --strict` and the layout matrix (SE 3 and 17 Pro Max at 100%, plus the SE 3 at 150%, D-109 as adjusted). The matrix checks rules (insets, overlaps, taps, the info line, the jar region), not pixels. Each slice is one merge.

| Slice | Wave | What | Files | Size | Risk |
|---|---|---|---|---|---|
| U0 | 1 | Tokens first. Move the color literals outside `src/ui/theme/` into `UiPalette` roles, ux §26.2.1's 12: `surface`, `surface_alt`, `ink`, `ink_muted`, `outline`, `accent`, `on_accent`, `good`, `watch`, `care`, `stop` (mold only), `rest`. `ThemeBuilder` reads only roles. QA adds LINT-COLOR (no `Color(` or hex literals in `src/ui` outside `theme/`). No visible change | `src/ui/theme/**`; the literal sites, 7 files in `src/ui/components/` and `src/ui/sheets/journal_sheet.gd` (T3a may edit it in wave 1, before T3b starts) | S | Low. No geometry |
| U1 | 1 | B's values for the 12 roles. A contrast test computes WCAG ratios from the tokens: text pairs at least 4.5:1, non-text (outline, control edges, the status disc's icon on its tone) at least 3:1. B's butter accent is a decorative fill (1.63:1 on white), so the test checks the 2 pt ink edge every butter control carries, not the fill (ux §26.2.1). Plus the status icon-and-word rule (rule 7) | `src/ui/theme/ui_palette.gd`, a new `tests/unit/ui/test_palette_contrast.gd` (QA) | S | Low. Screens change color only. The 4 tests that name palette fields update |
| U2 | 2 | Type: font weights and sizes, in the Theme only. The system text size wiring is T3b's in `ui_root.gd` (§18.4) | `src/ui/theme/**` | M | Medium. Text widths change, so run the matrix at 100% and 150% |
| U3 | 2 | Components: buttons, chips, cards, sheet chrome, corner radii, shadows, the butter control's ink edge | `src/ui/components/**`, `theme_builder.gd` | M to L | Medium. Geometry changes in every sheet |
| U4 | 3 | The HUD: the top plate with the Share button left of ⚙, and the dock reading Smell, Inspect, Feed (raised, center), Place, Journal on screen. The canonical action ids and their order in `vision.md` don't change, only the screen order (D-128). The HUD emits its own `share_pressed`, and T3b connects it in `ui_root.gd` | `src/ui/hud/**` | L | Higher. The jar region rules (D-062's 160 pt under sheets, ADR-020's fixed feed framing) must still pass |

- **3D scene:** the kitchen and lighting palette for B is art's (art §25.4), in a parallel track, with the jar goldens rebaked by art.
- **Hot file:** `ui_root.gd` (about 1,570 lines) is edited only by T3b, and only in waves 2 and 3 (D-128). T3a never edits it in Phase 8.

### 18.11 Ownership and merge order for Phase 8

Accepted (D-128, D-129). Contracts first (T1), then parallel worktrees, as in §14 and §17.9. T3 splits in two so the rework and the features never edit the same files in the same wave. T4 isn't running, so T1 owns the rules.

| Track | Owns in Phase 8 |
|---|---|
| T1 sim and core | `src/sim/**` with `src/sim/events/rules/**` (`rose_over_top` and `RuleIndex`), `src/core/**`, `src/main/**` with `src/main/dev/**` (D-129), `data/**`, `native/ios/**`, `ios/plugins/SourdoughIOS.*`, `export_presets.cfg`, `project.godot`, `tools/build/**`, `src/i18n/pending_core.csv`, `tests/unit/sim/**` with `tests/unit/sim/rules/**`, `tests/unit/core/**` |
| T2 view | `src/view/**` (the turn and anchor split, `ShareCapture`, the spill, streams, close-up bubbles, `TAP_SIDE`, the 3D label words), `src/i18n/pending_view.csv`, `tests/unit/view/**` |
| T3a UI look | `src/ui/theme/**`, `src/ui/components/**`, `src/ui/hud/**`; in wave 1 only, the color literal in `src/ui/sheets/journal_sheet.gd` (U0) |
| T3b UI features | `src/ui/share/**` (new: the preview, the card layout, the encode), `src/ui/sheets/settings_sheet.gd` and its new sub-pages (the reminder time picker, the start-over confirm), the share offer card, `src/ui/feed/**` (the bag name tags), `ui_root.gd` and `ui_root.tscn` in waves 2 and 3, `src/i18n/pending_ui.csv`, `tests/unit/ui/**` from wave 2 |
| art | `assets/3d/**`, `assets/textures/**`, `assets/icons/**`, `art/**` (the brim range, the smear, streams, bag labels and icons, the card rig, B's kitchen palette, side mask v2) |
| sci | the spec (§23), `tools/sim-reference/**`, `tests/golden/reference_traces/**` |
| narrative | copy keys through the pending CSVs, `PRIVACY_BODY_3`'s new line, the photo permission string |
| QA | `tests/**` except the tracks' unit tests, `tools/qa/**` (LINT-NET, LINT-COLOR, the perf modes, the SE 3 at 150% in the matrix) |

`tests/unit/ui/**` is T3a's in wave 1 and shared by file in waves 2 and 3: each of T3a and T3b writes only the test files for its own paths.

| Wave | Runs in parallel | Merges in this order |
|---|---|---|
| 0, contracts (T1 alone) | Bus signals (`jar_picture_requested(request_id, size, visuals)`, `jar_picture_ready(request_id, image)`, `share_finished(completed)`, `notification_opened(kind)`, `text_scale_changed(step)`; not `jar_turned`, §18.7); `SettingsStore` fields (data-models §11.1); `ShareCardData`; `NativeBridge` with its stand-in; `TextSizeMap` in `src/core/`; `BRIM_G`, `Sim.jar_g()` and `Sim.overflow_g()`; `VisualParams.surface_m`, `hooch_m` and `spill_g` (pending fields); `ContainerProfile.fill_table` from art's merged table and `JarFill`; `DiscardStarterAction.cause`; `_start_job()` settles the waiting reference (§17.11); stubs that return null or false | T1 |
| 1 | T1 (plugin source and build, `plan_share` with the `round_day` variant and the honest-day skip, the `jar_g` readers, `level_m` through the table, the reference forecast's early exit from spec §23.10), T2 (turn and anchor split, `ShareCapture`), T3a (U0, U1, QA's two sheet test speedups), art (brim range, streams, labels, kitchen palette), sci (`sim.py`, V33, V38, traces), QA (lints, perf modes, the 150% matrix) | sci, then T1, then T2, then T3a |
| 2 | T1 (start-over action, text size read, the nudge tap buffer), T2 (spill, streams and bubbles in the game, `TAP_SIDE` with the goldens rebaked once), T3a (U2, U3), T3b (share preview and card, settings rows: the reminder toggle and time, the text size row removed, the text size wiring, the bag name tags) | T1, then T2, then T3a, then T3b |
| 3 | T3a (U4 with the Share button), T3b (the start-over flow, the offer card, the Share button's wiring), QA's full pass | T3a, then T3b, then QA |
| Exit | `tests/run.sh --strict`, `sim.py vectors` and `trace` plus `diff -rq`, the layout matrix (SE 3 and 17 Pro Max at 100%, SE 3 at 150%), `perf_6d_mac.sh` with the new modes, `tools/build/build_sourdough_ios.sh --check` (QA's call in D-132), and one iPhone session with the user's OK | |

The iPhone session's checklist:
1. The plugin loads on 4.7.2.
2. The share sheet opens with the card, and nothing else.
3. Save Image works and shows our permission string.
4. `completed` is true or false as expected.
5. A nudge tapped on a cold start opens the preview once the main screen is idle.
6. Text size follows Settings and Control Center.
7. Frame-time bars with streams and close-up bubbles, and D-124's lift, turn and zoom run.
8. `[share] capture_ms`.
9. Phase 7's "main thread waited" line on a crumb feed, now with the early exit (§17.11).
10. From D-131: tap the share reminder with the app closed; Save Image saves the JPEG and iOS shows our photo line; a notification that arrives while the game is in front counts as opened (§18.3).
11. The share nudge's `[timing]` line at background: the forward run's steps and milliseconds (§18.3, D-132).
12. A share reminder turned on from Settings or the offer card on a phone never asked before shows iOS's prompt once, and a no leaves the toggle off, disabled and with the note, and the warning alert off (§18.3, D-134).

### 18.12 Sizes and risks

S is 2 days or less, M is 3 to 5, L is 6 to 10, XL is more than 10. These are one developer's days, with tests.

| Item | Size | Main risk |
|---|---|---|
| `SourdoughIOS` plugin | M | The first plugin we build ourselves. The source is downloaded and checked (D-128), and it's built against 4.7.2 itself, so less version risk than the notification plugin's rc2 build |
| Share card (capture, layout, hand-off) | L | Readback stall on the A15. A second jar in its own world. The card has to look good (ux and art) |
| Share nudge | M | Forward-run cost inside the background notification. A cold-start tap depends on the plugin's queue and Session's buffer |
| System text size | M | More players at 150%, so more layout cases |
| Brim and overflow | M (T1) plus art | Missing a `mass_g` reader that should read `jar_g`. The starter mesh range and the spill look |
| Start over | M | Copy and confirm flow. The sim change is small |
| 360° turn | M | The anchor split touches every jar child. The lid's on-or-off parent. The spot-turn for `mold_found` |
| Streams and close-up bubbles | L (art plus T2) | The 120 fps bar on the A15 |
| UI rework U0 to U4 | XL | Layout matrix churn. `ui_root.gd` as a hot file |

### 18.13 Open decisions

| Id | Question | Status |
|---|---|---|
| P8-OD-1 | New ids `retired`, `share_nudge`, `rose_over_top`, and the Bus signals | **Settled**, D-128. `jar_turned` is dropped from Bus (§18.7); the director amends D-128 |
| P8-OD-2 | Download the Godot 4.7.2 source for the plugin's headers | **Settled**, D-128 (the user's OK, 47,744,300 bytes, checksums verified) |
| P8-OD-3 | `NSPhotoLibraryAddUsageDescription` as rule 3's second exception | **Settled**, D-128 |
| P8-OD-4 | The OS share sheet at the player's tap and rule 6 | **Settled**, D-128 (ADR-022) |
| P8-OD-5 | The SE 3 at 150% in the layout checks | **Settled**, D-128 (D-109 adjusted) |
| P8-OD-6 | A link or hashtag with the card | **Settled**, D-128: the image goes alone until there's a store listing |
| P8-OD-7 | Stream technique and the close-up bubble layer | **Settled** with art (§18.8). Device numbers are still owed |
| P8-OD-8 | The card's jar: art's fixed card rig, or the place's light (mechanics §17.2)? | **Settled** by the director: art's fixed rig, plain backdrop, the live state only. No place light in Phase 8 |
| P8-OD-9 | A 24-hour clock option for every time in the game, the reminder picker included | **Closed for Phase 8** by the director: it goes to the "Later" list. Everything stays 12-hour through `Keys.format_time()` (§18.3) |
| P8-OD-10 | The empty jar's Share button: hidden (ux §26.4) or locked with a reason (mechanics §17.2) | **Settled** by the director: hidden, as ux §26.4 says |
| P8-OD-11 | Move `DevOverlay` from `src/core/dev/` to `src/main/dev/`, so core never names a view class (§18.9, ADR-030) | **Proposed** (docs pass): T1, at its next change to the overlay. Not a Phase 8 blocker |
| P8-OD-12 | A layer lint: `src/core` and `src/sim` never name a `class_name` from `src/view` or `src/ui` (§1) | **Proposed** for QA. Green today except the F3 call, which needs one allow entry until P8-OD-11 |
| P8-OD-13 | A material warm-up so first pours compile no pipelines on Vulkan (§18.9) | **Proposed** for the Android phase (D-054). Measure on an Android device first; Metal needs nothing |
