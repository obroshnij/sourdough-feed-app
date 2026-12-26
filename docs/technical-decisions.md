# Technical decisions

Owner: `tech-architect`. Status: **v1**, Phase 3 amendments synced to `phase-3-slice` at e94b644 (2026-11-27): ADR-001, 004, 005, 006, 010, 012 and 013 (D-040 to D-050). Phase 6 (2026-12-06, `phase-6-hands-on`): ADR-016 to ADR-018 for 6B and 6C (D-088, D-089, D-094). 6B exit on 27c2436: ADR-019, the screen-ray trap (D-102); ADR-016 and ADR-017 synced to what was built (D-101, D-104). 6D (2026-12-18): ADR-020, free feeding, which amends ADR-011 (the feed holds 60 fps) and ADR-018 (the draft's shape and limits) (D-115). 2026-12-19: D-124 raises the feed's cap to 120 on a 120 Hz screen (ADR-020, ADR-011). Phase 8 design round (2026-12-22, `arch-p8-design`): ADR-021 to ADR-027, accepted in D-128 and updated for wave 0 on `arch-p8-w0`. Phase 7 (D-126, D-129): ADR-028, the forecasts off the commit frame, and ADR-029, the dev scenes in the pack. Phase 8 wave 1 docs pass (`arch-p8-w1`): ADR-023 (the honest-day skip and the `round_day` body), ADR-025 (`rose_over_top` in danger and under the info cap) and ADR-028 (the early exit, accepted for wave 1). Phase 8 closing docs pass (`arch-p8-docs`, 2026-12-23, the merged code at f05dfdf): ADR-017 (D-133's mold peek), ADR-021 (the build script), ADR-023 (its own forward run, the permission flow, the taps), ADR-024 (the removal done), ADR-025 (`spill_dry` and when the spill eases or snaps), ADR-026 (the spot turns as built), and two new entries: ADR-030 (the F3 line's layering) and ADR-031 (first-use pipeline compiles on Vulkan, proposed for the Android phase).
Each entry maps to a row in `decisions.md` where one exists. Status: **accepted** (evidence in hand), **proposed** (our bet, evidence pending), **amends D-0xx** (changes a logged decision; the director updates the log).
Evidence tags: **[ran]** = headless run in a scratch project (see the verification log at the end), **[src]** = read in the `4.7.2-stable` source, **[web]** = cited page, **[spike]** = `godot-developer`'s jar spike, **[unverified]**.

## Summary

| ADR | Topic | Log | Status |
|---|---|---|---|
| 001 | Renderer: Mobile plus Compatibility tier | D-008 | **accepted** (spike, Mac estimates); phone check in Phase 5 |
| 002 | Glass: opaque interior, Tier A two-pass, Tier B front pass with refraction | D-009 | **accepted, amends D-009** (spike) |
| 003 | Starter deformation: one shader fed by `VisualMapper` | D-010 | **accepted** (spike) |
| 004 | Custom headless test runner | D-011, D-041 | **accepted**, with a required wrapper and `--strict` |
| 005 | Save format and atomic write | D-013, D-024, D-040 | **accepted, amends D-013**; Phase 3: optional fields within v1 |
| 006 | Time model, clock rules and catch-up | D-006, D-013, D-042, D-050 | **accepted, amends D-013**; Phase 3: catch-up on a worker thread, debug time sandbox |
| 007 | Local notifications after the slice | D-007 | proposed, deferred |
| 008 | Accessibility and the 4.8 upgrade | D-012 | accepted, with a device-test gate |
| 009 | Dependency policy | | accepted |
| 010 | Export and toolchain | D-016, D-044 | **accepted** for Android; iOS simulator boot-only (D-044) |
| 011 | Performance and battery | | **accepted** for phone defaults and the evidence protocol (director ruling); phone numbers in Phase 5. 6D: the feed holds its cap throughout, 120 on a 120 Hz screen, else 60 (ADR-020, D-124) |
| 012 | Layers, two autoloads, contracts commit | D-032, D-046 | accepted; Phase 3: `project.godot` in Godot's own form |
| 013 | Events: pure scheduler, no RNG in events | D-030, D-048 | accepted (agreed with `game-designer` and the scientist); Phase 3: stateless shared registry, tie order |
| 014 | Localization: generated `en.csv` plus per-track pending CSVs | D-003 | **accepted** (confirmed by `narrative-designer`) |
| 015 | UI scale: 1 unit = 1 pt or dp | | proposed (Mac value in; simulator check in Phase 2) |
| 016 | 6B: the held jar moves and turns, the camera's yaw stays; zoom to a point | D-088, D-089, D-096 | **accepted** (zoom math **[ran]**; art's held wall sweep and close-up audit run; the phone frame time pending) |
| 017 | 6B: one owner for the lid, with holders and causes | D-079, D-088, D-096 | **accepted** |
| 018 | 6C: the hand-feed draft lives in the UI's memory and commits through `apply()` | D-088, D-094, D-096 | **accepted** (the lid exception is in spec §21.5 and mechanics §14) |
| 019 | Screen rays go through `OrbitCamera`, never `Camera3D.project_ray_normal()` (a 4.7.2 trap) | D-102 | **accepted** (**[ran]**; HOLD-07 in the gate; LINT-16 on QA's branch) |
| 020 | 6D: the draft is the jar's contents, the limits are physical, the feed holds its full rate (120 on a 120 Hz screen, else 60) | D-115, D-124 | **accepted** for the interfaces (agreed with ux, the game designer, the scientist and t2-smooth) and for the frame rate (D-124, measured on the iPhone 13 Pro (device)) |
| 021 | Phase 8: one first-party iOS plugin (`SourdoughIOS`) for the share sheet and the text size | D-128 | **accepted** (Godot API absence **[ran]**; the source download approved; device checks in the wave 2 to 3 iPhone session) |
| 022 | Phase 8: a share card leaves only through the OS share sheet, at the player's tap (rule 6) | D-128 | **accepted** (P8-OD-4: the image alone, no caption or link) |
| 023 | Phase 8: the share nudge is one planned one-shot, never a repeating notification | D-057, D-128 | **accepted** (agreed with game-designer and ux; plugin behavior **[src]**; the cold-start tap is a device check) |
| 024 | Phase 8: the text size follows iOS, in our three tested steps | D-109, D-128 | **accepted** (D-109 adjusted: the SE 3 at 150% joins the layout checks) |
| 025 | Phase 8: the jar fills to the brim (776.5 g), and overflow is derived from stored state | D-091, D-093, D-128 | **accepted** (spec §23 v1.4); `rose_over_top` fires in danger and may be dropped by the info cap (director) |
| 026 | Phase 8: the 360° turn turns the jar, never the camera | D-023, D-078, D-096, D-128 | **accepted** (agreed with ux and game-designer) |
| 027 | Phase 8: the UI rework lands token-first, in slices | D-062, D-109, D-128 | **accepted** (direction B, "Cobalt Morning") |
| 028 | Phase 7: the feed's forecasts run on worker threads, settled by identity, with a 4-frame save wait | D-126, D-129 | **accepted** (T1's e625f5b and 35144ce; the scientist's sign-off; Mac estimates). The reference's early exit (spec §23.10) is accepted for T1 in wave 1 (director, after the proof and V39 **[ran]**); the crumb's wait is still read on the iPhone |
| 029 | Phase 7 and 8: the dev scenes stay in the pack until store submission | D-129 | **accepted** for Phase 8 (the exclude's failure **[ran]**; tech-architect's call, which D-129 asked for) |
| 030 | Phase 8: the F3 overlay's A/B line is core naming a view class; accepted for now, moved to `src/main/dev/` later | D-129 | **accepted** for Phase 8 (the only such reference **[ran]**); the move is proposed (P8-OD-11) |
| 031 | Android: a material warm-up for first-use pipeline compiles on Vulkan | D-054 | **proposed** for the Android phase (Mac estimate: Vulkan cold compiles 1 to 2 pipelines a pour, Metal none) |

---

## ADR-001 Renderer (D-008)
- **Context.** Mobile has refraction-friendly screen textures and better color. Some Android devices lack usable Vulkan.
- **Options.** (a) Mobile only. (b) Compatibility only. (c) Mobile primary with a lighter Compatibility tier.
- **Decision.** (c). `rendering_method = mobile`. Keep `rendering/rendering_device/fallback_to_opengl3 = true`. `QualityTier` picks the tier from `RenderingServer.get_current_rendering_method()`.
- **Consequences.**
  - Every shader must compile and look acceptable in both renderers. CI renders nothing (headless draws nothing), so visual checks are captures on the Mac.
  - **Compatibility renders color noticeably differently** (the starter near white, the counter oversaturated) [spike]. The T2 view track owns the parity work, and `art-director` signs off (director ruling). What the follow-up probe found (`patch_probe.gd`, at_peak, Compatibility vs Mobile) [spike]:
    - **The near-white starter is not a tonemap problem.** Starter saturation stays at 0.03 (Mobile 0.21) under every tonemap, exposure, color, translucency, glass and reflection setting tried. Only `ambient_light_sky_contribution = 0` restores it (luminance within 1%, saturation within 5%), and that blacks out the shadows. **Root cause open.** Next test: a `StandardMaterial3D` stand-in, to rule out the custom shader path. This is a Phase 2 risk for the Compatibility tier's look.
    - Exposure is ignored on Compatibility unless `adjustment_enabled` is on. Turning adjustments on, even at saturation 1.0, switches to a separate tonemap pass and changes luminance (starter 0.847 to 0.727). Treat it as a pipeline switch, and give it a cost run in Phase 2.
    - On Mobile with the sky ambient source, `ambient_light_energy` does nothing, because `ambient_light_color` defaults to black. Presets express ambient as `ambient_light_sky_contribution` or as sky energy.
  - **GPU timing is only measurable on Vulkan.** `viewport_get_measured_render_time_gpu` returns 0 on Metal, opengl3 and ANGLE on macOS in 4.7.2 [spike]. `PerfLog` GPU numbers on the Mac must use `--rendering-driver vulkan` (MoltenVK). For Compatibility, the uncapped frame time is the upper bound.
- **Evidence** [spike]. All are **Mac estimates**: Apple M4, 1206x2622 (iPhone 17 Pro pixels), MSAA 4x, `jar_v0.glb`, state `collapsing`, 60 s scripted orbit. Raw data in `spikes/jar-spike/bench-results/summary.csv`, which I checked against the reported numbers.

  | Combo | CPU ms p50 / p95 / p99 | GPU ms p50 / p95 / p99 | Frame ms p50 / p95 / p99 |
  |---|---|---|---|
  | Mobile, Vulkan, Tier A | 0.12 / 0.17 / 0.19 | 3.60 / 5.87 / 6.34 | 8.33 (vsync) |
  | Mobile, Vulkan, Tier B | 0.16 / 0.20 / 0.22 | 4.76 / 6.22 / 6.46 | 8.33 (vsync) |
  | Mobile, Metal, Tier A | 0.11 / 0.19 / 0.21 | not measurable | 6.68 / 8.43 / 10.44 |
  | Compat, opengl3, Tier A | 0.13 / 0.19 / 0.30 | not measurable | 4.24 / 5.30 / 5.56 (uncapped) |

  Both revisit conditions pass on the Mac. Compatibility Tier A runs at about 236 fps (p99 180 fps). Tier B adds 1.16 ms GPU at p50 (0.35 at p95), under the 2 ms threshold. Also `fallback_to_opengl3` defaults to `true` **[ran]**, and `get_current_rendering_method()` exists **[ran]**.
- **Re-measure on a real device as soon as one exists** (D-004). An M4 at native resolution says little about a 2021 mid-range phone.
- **Gap found in Phase 2 (D-044).** `fallback_to_opengl3` did not catch a failed Metal start on the arm64 iOS simulator: no renderer started at all. Real iPhones on iOS 15 or later all have Metal, so this blocks only simulator rendering. A real iPhone render check is a Phase 5 gate.
- **Revisit if** that device misses 60 fps at Tier A with `scaling_3d_scale` 0.75.

## ADR-002 Glass (D-009)
- **Context.** Godot sorts transparent objects by origin, so transparent things inside the jar would flicker in draw order.
- **Decision.**
  - Everything inside the glass is opaque: the starter, the liner streaks (alpha scissor) and the hooch band. `Jar_Glass` is the only transparent mesh (one node, surface 0 outer, surface 1 inner).
  - **Tier A** (both renderers): back faces first (`cull_front`, `render_priority -1`), then front faces (`cull_back`, `+1`), with fresnel, specular and a small cubemap.
  - **Tier B** (Mobile only): **front faces only**, sampling the screen texture with a normal-based offset, a depth check and an analytic far wall. A back-face pass is pointless here, because the screen copy holds only opaque objects and the front pass overwrites it [spike]. The Compatibility build compiles out the screen-texture code with `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`.
  - **Switching tiers swaps materials** (a Tier A glass material with no `hint_screen_texture`). It does **not** use a `tier_b` bool uniform: with the bool off, Tier B still costs 4.52 ms GPU against Tier A's 3.63, because the screen copy still happens [spike].
- **Amends D-009** ("Tier B adds screen-texture refraction"): Tier B replaces the two-pass glass rather than adding to it.
- **Evidence** [spike]:
  - The `#if CURRENT_RENDERER` define compiles and branches in both renderers. The compiled uniforms of `glass_front_b` include `refraction`, `jar_axis`, `far_wall_strength` and `refraction_on` on Mobile, and none of them on Compatibility. No shader errors in any log.
  - Glass normals in `jar_v0.glb`: outer 441/441 away from the axis, inner 343/343 toward it.
- **Revisit if** Tier B's analytic far wall reads wrong at extreme orbit angles in Phase 3 captures.

## ADR-003 Starter deformation (D-010)
- **Decision.** One `ShaderMaterial` on `Starter_Body`. Vertex displacement from `VisualParams` uniforms, which share the field names in `data-models.md` §7. Normals come from the height function. `custom_aabb` covers rise 3.0 plus the dome. Shape keys only for hand-made hero shapes.
- **Mesh contract.** Authored 40 mm tall, 64 segments, dense top. UV2.x = radial (0 center to 1 wall), UV2.y = height fraction, so the shader sets `VERTEX.y = UV2.y * level` without knowing the authored height. glTF node extras (`inner_radius_m` and so on) import as `get_meta("extras")` **[ran]**. `jar_geometry.gd` mirrors them and asserts at load.
- **Evidence** [spike]:
  - **`custom_aabb` works and is needed.** Godot culls by it: with a box placed 1 m under the table, the starter vanished (`objects_in_frame` 4 to 3). With the rise-3.0-plus-dome box, nothing popped during the orbit (screenshots `spikes/jar-spike/screenshots/mobile_artglb_aabb_*.png`).
  - **Procedural bubbles cost 0.63 ms GPU at p50** (3.63 to 3.01 ms with bubbles off), under the 1.5 ms threshold.
  - The GLB arrived with every contract name (`Jar_Glass` with 2 surfaces, `Starter_Body`, `Starter_Liner`, `StarterFloor`, `StarterRim`, `Jar_Lid_Loose`, `Jar_Lid_Tight`, `Cloth_Cover`, `Rubber_Band`, `Counter`, `Backdrop_placeholder`), and extras as `get_meta("extras")`. `Backdrop_placeholder` was later removed in Phase 3, replaced by `Kitchen_Wall` (D-049).
  - The D-010 claim of "a reported normals bug in 4.7" for blend shapes is still **[unverified]**. It's moot because we use no blend shapes.
- **Revisit if** procedural bubbles exceed 1.5 ms GPU on a Phase 5 phone at Tier A.

## ADR-004 Test runner (D-011)
- **Context.** Godot 4.7.2 headless `-s` exits 0 in several broken cases, so a naive runner gives false passes.
- **Decision.** No framework. `tests/run_tests.gd` plus the wrapper `tests/run.sh` (owned by `qa-engineer`), with the contract in `architecture.md` §12: `--import` first, an outer alarm, a `Logger` that fails any test that logs an error, `load()` plus `can_instantiate()` per file, run from `_initialize()`, and pass only on exit 0 **and** a final `RESULT: N passed, 0 failed` line.
- **Evidence** (all **[ran]**, and `qa-engineer` got the same results independently):

| Case | Exit |
|---|---|
| Fresh checkout (no `.godot/`), `-s` script using a `class_name` type | **0**, "Identifier SimMath not declared". After `--headless --import`: resolves, correct output |
| Parse error in the `-s` script | **0** |
| `quit(1)` | 1 |
| Test file with a parse error, `load()`ed by the runner | non-null script, `can_instantiate() == false`. Caught |
| `untyped_declaration = 2` with `var y = 5` | parse error (caught as above). Hard rule 4 holds under `-s` |
| Runtime null call inside a test function | function aborts at that line, `call()` returns null, runner continues. A `Logger` via `OS.add_logger()` receives it (`_log_error`, type 2) |
| `push_error()` | reaches the `Logger` |
| Runtime error directly in `_init` | **hangs**. Killed by `perl -e 'alarm 15'`, exit 142 |
| `-- --filter=test_ok` | `OS.get_cmdline_user_args()` sees it |

- **Added in Phase 2 (D-041).** `tests/run.sh --strict` also fails on any skip; phase exit gates use it. Suites skip with "waits for T1 <id>" until `Milestones.has(id)`. `QA_FORCE_MILESTONES` is never set in CI or a green-run report.
- **Revisit if** we need mocks of engine classes. Then GUT is the fallback, under ADR-009.

## ADR-005 Save format and atomic write (amends D-013)
- **Context.** Godot's own backup save (temp file then rename, in `FileAccessUnix`) only runs when backup save is enabled, which the editor does **[src]**. Godot never calls `fsync` **[src]**.
- **Decision.**
  1. File = one JSON header line (`format`, `version`, `sha256`, `bytes`) + `\n` + the payload, byte for byte (`data-models.md` §9).
  2. Payload written with `JSON.stringify(payload, "", true, true)`, with **every float stored as the hex string of its IEEE-754 bits** (`data-models.md` §1). Corrected in wave B, see below.
  3. Checksum over the stored payload bytes, not a re-serialization.
  4. RNG seeds and states as decimal strings.
  5. Write `save.tmp`, rename `save.json` to `save.prev`, rename `save.tmp` to `save.json`, using **`DirAccess.open("user://saves").rename()`**, never `DirAccess.rename_absolute()`.
  6. Load order `save.json`, `save.tmp`, `save.prev`. The first that verifies wins. A winning `save.tmp` is renamed to `save.json` at once. The loader is silent on bad input:
     - `get_file_as_bytes()` to read.
     - SHA-256 over the raw payload bytes, before decoding.
     - `JSON.new().parse()` to parse, never `JSON.parse_string()`, which logs an engine error on bad JSON **[ran]**.
     - `typeof()` checks before typed assignment, because a wrong-typed assignment logs a script error **[ran]**.
     Otherwise every corrupt-file test fails under the runner's Logger.
  7. Only a trusted `save.json` (loaded or written this session) rotates into `save.prev`. Anything that fails to load goes to `quarantine/` and is never deleted, except to keep the newest 5 sets. Before a fresh starter is created, all candidates are quarantined (`qa-engineer` findings SAVE-17 and SAVE-06, both data-loss paths in v0 of this design).
- **Why the amendments.**
  - Default `JSON.stringify` writes `1/3` as `0.333333333333333`, which does not round-trip. Full precision fixes that case **[ran]**, but **not in general**. My v0 evidence was one lucky value. `qa-engineer` found that the 4.7.2 JSON number parser isn't correctly rounded: `0.00038268223404884337` and even the 16-decimal 1.9469610637576158 read back 1 ulp off. I reproduced it: 33,968 of 100,000 log-uniform doubles between 1e-6 and 1e3 came back wrong through full-precision JSON. `String.num_scientific` plus `to_float()` gave the same 33,968. The hex of the 64-bit pattern gave 0 **[ran]**. Without the fix, a save then load changes the starter by 1 ulp, which breaks the exact determinism properties (PROP-01, PROP-02, SAVE-01). Player impact would be nil, but exact tests are what catch port bugs, so the save stays exact rather than tests gaining a tolerance.
  - Parse then stringify is not byte-stable (`1` becomes `1.0`), so a re-serialized checksum would never match **[ran]**.
  - 2^53+1 and a real RNG state lose precision as JSON numbers. As strings they round-trip **[ran]**.
  - `rename_absolute` always uses `ACCESS_FILESYSTEM` with a globalized path **[src: core/io/dir_access.cpp]**. On Android, `ACCESS_FILESYSTEM` is `DirAccessJAndroid`, which goes through JNI to `FileData.rename`, which calls `File.renameTo` **[src]**. `user://` on Android, iOS and macOS is `DirAccessUnix`, which calls POSIX `::rename` **[src: drivers/unix/dir_access_unix.cpp, platform/android/os_android.cpp, drivers/unix/os_unix.cpp via OS_AppleEmbedded]**. POSIX rename replaces the destination atomically.
  - Overwriting rename returns `OK` and replaces the content, for both `rename_absolute` and the instance `rename` **[ran on macOS]**.
- **Consequences.** A kill at any point leaves at least one verifiable file. Tested by the `fault_point` seam. A power cut can still lose the newest save, because there is no fsync; the checksum makes that a fallback, not a corruption.
- **Phase 3 amendment: the schema grows within v1.**
  - **Context.** Phase 3 added `PlayerHistory` and `Memorial` fields and a journal kind (`hooch`). Phase 2 saves exist on dev machines, and no build has shipped.
  - **Options.** (a) Bump to v2 with a migration step for every addition. (b) Read added fields as optional with a default, and keep v1.
  - **Decision.** (b). `DictReader.*_or` readers: a missing key gives the default, a wrong type still fails the load. A rename, removal, change of meaning or unit needs a version bump and a migration (`data-models.md` §9.5). After the first release, an added enum value that older code rejects also bumps the version.
  - **Evidence.** `tests/unit/sim/test_phase3_sim.gd` loads a Phase 2 `PlayerHistory` and `Memorial` without the new fields. No full Phase 2 save fixture is frozen yet (OD-23).
  - **Also in Phase 3.** Journal `args` and `data` are kept in their saved form (`DictReader.saved_form()`) from the moment they are appended, so an entry is identical before and after a save (QA's PROP-02).
  - **Revisit** at the first release: from then on, every schema change gets a frozen fixture.
- **Revisit if** an Android emulator run (Phase 5) shows instance `rename` failing on an existing file **[unverified on device]**. The Phase 2 Android emulator run wrote saves with no errors (D-044), but didn't test an overwrite on purpose.

## ADR-006 Time model and clock rules (amends D-013, implements D-006)
- **Decision.**
  - Unix seconds as `int`. A fixed 60 s step on a grid aligned to Unix time, live and in catch-up.
  - Actions apply at `grid(now)`.
  - The catch-up cap is 14 days. Beyond it, hold the state and jump the anchor.
  - The anchor is `StarterState.sim_time_unix`. Clock rules are in `architecture.md` §5.3: re-anchor when the clock is more than 6 h behind the anchor, and a monotonic guard while foregrounded.
- **Why the amendment.** D-013's "latest clock time ever seen" freezes the starter for years after a mistaken forward jump is corrected (found by `qa-engineer`). Re-anchoring past 6 h fixes that, and small back-then-fix changes stay exact.
- **Consequences.**
  - One long catch-up and many short sessions take identical steps, so the property test is exact.
  - **Known limit (accepted).** If the clock is set back more than 6 h (re-anchor), the player plays a while, then fixes the clock, the next catch-up credits the whole gap, up to the 14-day cap, in one go. That is the price of fixing the freeze without trusted time. A cheat that only fast-forwards a starter is harmless in a single-player offline game. `qa-engineer` CLK-16 asserts the cap.
  - Determinism is promised per build and device. Cross-platform libm differences in `exp` and `pow` are possible and tiny, and saves never move between devices.
  - Catch-up cost: a toy 11-variable step took 1.1 µs, so 14 days (20,160 steps) took 22 ms on an Apple M4 **[ran, Mac estimate]**. Budget 250 ms with the real sim.
- **Revisit if** the scientist's v1 needs sub-minute dynamics.

### ADR-006 amendment A: catch-up on a worker thread (D-042, D-050)
- **Context.** The real sim took 206 ms for 14 days with no rules (D-042). With the 8 slice rules it took 292 to 296 ms. T1's cost work (one reused previous-state buffer, the day key built only on a day change) brought it to 229 to 230 ms, inside the 250 ms budget on the Mac. A phone is likely several times slower **[unverified, D-004]**.
- **Options.** (a) Keep catch-up on the main thread and rely on the Mac margin. (b) A `WorkerThreadPool` task on copies, with the saved state shown meanwhile. (c) Split catch-up across frames on the main thread.
- **Decision.** (b), on in the app (D-050). Launch and resume catch-ups of 2 h (120 steps) or more run on a worker thread. `apply()` refuses with `REASON_NOT_READY` until the result is swapped in on the main thread. Tests keep the synchronous `boot()` and `on_resume()`; `async_catch_up = false` turns it off. Mechanics in `architecture.md` §11.
- **Why not (c).** It needs resumable state in `CatchUp`, which is pure and simple today, and it still spends main-thread time.
- **Consequences.**
  - No locks, because `CatchUp` touches only the objects passed in and the rule registry is stateless (ADR-013). This is now a rule: a stateful rule or a lazily built shared table would be a data race.
  - A pause during a running catch-up waits for it (`on_background()` calls `wait_for_catch_up()`), so the save holds the result. On a slow phone that wait is inside the pause notification **[unverified on device]**.
- **Evidence.** Byte-equal results and signals against the synchronous path (`tests/unit/core/test_catch_up_async.gd`). `session_ready` arrived after 37 frames with the main loop running (Mac estimate, D-050). The timings above are T1's one-off runs (2a6d063: Apple M4, headless editor binary, 9 runs in two interleaved rounds); no automated perf test exists yet.
- **Revisit if** a phone makes the worker catch-up longer than about 2 s (the player would wait on a frozen-looking jar), or a pause handler on a phone runs out of time. Then show a progress cue, or save before waiting.

### ADR-006 amendment B: debug time travel never touches the real save (D-017, D-050)
- **Decision.** Debug builds get a `DebugClock` with a time scale and jumps, driven by the F3 overlay. The first time travel of a run saves the real state once at real time, then every later save of that run goes to `<save dir>_time_travel`. Release builds have no `DebugClock`, so the path doesn't exist there.
- **Why.** A scaled timestamp in the real save would look like a clock set into the future, and the next real launch would re-anchor or hold, losing real time.
- **Evidence.** `test_debug_time_travel_never_touches_the_real_save` and QA's OD-19 contract test.

## ADR-007 Local notifications (D-007)
- **Decision.** Out of the MVP (vision: after the vertical slice). Define the seam now: `Notifier` (`src/core/notifier.gd`) with `request_permission()`, `schedule(id: StringName, at_unix: int, title_key: StringName, body_key: StringName)`, `cancel(id)` and `cancel_all()`. The MVP ships `NullNotifier`.
- **Evidence.** The candidate plugin by `cengiz-pz` ships as two separate plugins (Android and iOS) behind one GDScript interface. Current asset listings name Godot 4.6, so 4.7.2 and 4.8 compatibility is **[unverified]**. Its own docs warn that delivery can fail when Android battery optimization is on **[web: [Asset Library, Android plugin](https://godotengine.org/asset-library/asset/2547), [iOS plugin](https://godotengine.org/asset-library/asset/3186), [store page](https://store.godotengine.org/asset/cengiz/notification-scheduler-plugin/)]**. An alternative, `kyoz/godot-local-notification`, warns of delays of minutes **[web: [GitHub](https://www.GitHub.com/kyoz/godot-local-notification)]**. An Android plugin needs the Gradle build template.
- **Revisit** after the slice: run the plugin on 4.8 in a spike before adopting it (ADR-009).

## ADR-008 Accessibility and the 4.8 upgrade (D-012)
- **Decision.** Keep D-012: move to Godot 4.8 stable before any store release. Every interactive Control sets `accessibility_name` through `tr()` from day one. Add a release gate: a VoiceOver and TalkBack pass on real devices.
- **Evidence.**
  - 4.7.2 already has `accessibility/general/accessibility_support`, the `accesskit` driver and `Control.accessibility_name` and related properties **[ran]**. That is desktop support, which arrived in 4.5 **[web: [Godot 4.5 release](https://godotengine.org/releases/4.5/)]**.
  - Godot's 4.8 dev 7 post says iOS and Android are gaining native AccessKit support. It notes iOS limitations, including no support for editable text fields **[web: [4.8 dev 7](https://godotengine.org/article/dev-snapshot-godot-4-8-dev-7/)]**.
  - Forum reports say TalkBack did not work with 4.5 on Android **[web: [forum](https://forum.godotengine.org/t/question-about-accessibility-on-android/122578)]**.
- **Consequences.** Naming the starter uses a text field. On iOS under 4.8 that may not be screen-reader accessible: offer a "pick a suggested name" path (flagged to `ux-designer`).
- **Revisit if** 4.8 stable slips past our release window, or device tests fail.

## ADR-009 Dependency policy
- **Decision.** Zero third-party runtime code, addons or plugins in the MVP. Adding one needs an entry here with: the need, alternatives tried, license (MIT, BSD or Apache only), maintenance signal, Godot version support, size, and a wrapper so it can be swapped. Tools outside the game (Blender, Python scripts in `art/`) are not runtime dependencies.
- **Consequences.** Notifications (ADR-007) and GUT (ADR-004 fallback) are the only foreseen candidates.

## ADR-010 Export and toolchain (D-016, D-044)
- **Context.** Godot 4.7.2 and Blender 5.3.0 are verified. Export templates are installed and checksum-verified (2026-11-26). The Android SDK is missing platform 36, build-tools 36.1.0 and the NDK (`CLAUDE.md`).
- **Decision.**
  - **Amended by D-044.** Android works end to end with the prebuilt template and no Gradle: a debug APK runs on the Pixel_9 emulator with Vulkan Mobile, 0 script errors, saves written. So the non-Gradle export needs no NDK (verified by t1-toolchain). The emulator GPU is software, so its timings are not phone numbers.
  - **Amended by D-044.** No renderer starts on the arm64 iOS simulator (the stock template's simulator library is x86_64 only). The iOS check is a boot and log check through an unofficial, simulator-only workaround in `tools/build/`, plus a real iPhone render check in Phase 5. The workaround is never used for device or release builds.
  - The shader baker is off in development until real-device data exists. The bundle id and Apple Team ID stay placeholders until the user picks them.
  - `import_etc2_astc = true`.
  - Signing material never enters the repo. Godot keeps export credentials in `.godot/export_credentials.cfg`, which is ignored.
  - CI runs `tests/run.sh` on macOS.
- **Revisit** when we move to 4.8 (re-verify every **[ran]** item in this file).

## ADR-011 Performance and battery
- **Decision.** Budgets are in `architecture.md` §11.
  - `Engine.max_fps` is 30 when idle and 60 while interacting (settable at runtime **[ran]**).
  - Hide `World` under opaque full-screen UI.
  - `keep_screen_on = false`. The 4.7.2 default is `true` **[ran]**.
  - No `low_processor_mode` for the 3D scene, because the jar always animates.
  - No physics nodes.
- **Starting values until Phase 5 phone numbers:** `rendering/scaling_3d/scale = 0.75` and `rendering/anti_aliasing/quality/msaa_3d = 2x`. Both setting names exist in 4.7.2 **[ran]**. On the Mac, scale 0.75 cut GPU p50 from 3.63 to 2.34 ms (-35%), and MSAA 4x costs 0.44 ms (3.19 ms with it off) [spike].
- **Evidence protocol.** On the Mac, take GPU time from Vulkan (MoltenVK) only, plus frame time on Metal and Compatibility, because Metal, opengl3 and ANGLE report no GPU time in 4.7.2 [spike]. Label every number "Mac estimate". Re-measure on a phone as soon as one exists (D-004).
- **Evidence.** CPU is negligible: 0.12 to 0.16 ms p50 in every combo. GPU is 3.6 ms (Tier A) and 4.8 ms (Tier B) at p50 on an M4 at native iPhone 17 Pro resolution [spike, Mac estimate]. No phone numbers until a phone exists (D-004). `godot-developer` cautions that a 2021 mid-range phone could be several times slower.
- **Revisit if** idle at 30 fps looks choppy in the breathing animation (try 40), or Phase 5 phones have GPU headroom (raise the scale toward 1.0).
- **6D amendment (ADR-020, D-115).** A feed is not idle. The counter holds `ACTIVE_FPS` from the Feed tap until the props have left (`World.is_busy()`), and any touch-down on the UI raises the cap. On iOS `max_fps` doesn't sleep: it sets the drawables' minimum present time, so a switch from 30 to 60 first drains up to three queued 33 ms frames **[src, t2-smooth]**. The idle 30 still applies everywhere else. **D-124:** on a screen that reports at least 120 Hz, the feed's cap is the refresh rate (`architecture.md` §17.7 point 4).

## ADR-012 Layers, two autoloads, contracts commit
- **Decision.** The four layers and the dependency rule in `architecture.md` §1. Exactly two autoloads (`Bus`, `Session`). Clock, store and settings are injected objects. Phase 2 opens with a contracts commit (T1) that freezes the public classes, `GameSession` API, `Bus` signals and `project.godot`. Then the parallel tracks in §14.
- **Evidence.** Autoload `_ready` runs after a `-s` script's `_init`, so tests can't rely on autoloads and construct services directly **[ran]**. `class_name` cannot equal an autoload name, hence `Session` and `GameSession` **[unverified as an error message; avoided by design]**.
- **Phase 3 amendment (D-046).**
  - **Context.** Phase 2 kept owner comments in `project.godot` and told tracks to `git checkout` it after the editor rewrote it. Every import or run made a diff, which invites a wrong commit.
  - **Decision.** Commit `project.godot` in the exact form Godot 4.7.2 writes: no hand comments, and keys equal to the default left out. The intended values, including the four defaults (stretch mode, `rendering_method.mobile`, `fallback_to_opengl3`, `inferred_declaration`), are pinned in `tests/unit/core/test_project_settings.gd`. Ownership lives in `architecture.md` §14.2, not in the file.
  - **Consequence.** A changed engine default would silently change our setting. The test catches it on an upgrade (ADR-010, 4.8).
  - Phase 3 also opened with a T1 contracts commit (131b3fe), the same pattern as Phase 2.

## ADR-013 Events: pure scheduler, no RNG in events
- **Decision.** Rules, admission caps, cooldowns, quiet hours and the ledger live in `src/sim/events/` and are pure. Local time is an argument. The only RNG is `sim_rng`, with one draw per feed (`feed_u`, stored). Event rules take no RNG. `big_bubble` reads `feed_u` (spec §14.1). Presentation timing (don't interrupt a sheet) lives in the UI `EventPresenter`.
- **Revised in wave B.** v0 had a second stream, `event_rng`. The scientist moved `big_bubble`, its only user, into the sim so the jar shows the bubble (hard rule 2), and `game-designer` removed RNG from all rules. One fewer stream to save and test.
- **Why.** Events fire during offline catch-up, and their history changes later eligibility. That only stays deterministic and testable if admission is pure and saved. With no RNG in events, a new event rule never changes the starter's outcome.
- **Evidence.**
  - Restoring `RandomNumberGenerator.state` from a string gives the identical next values **[ran]**.
  - Setting `seed` after `state` resets the stream **[ran]**, so restore order matters.
  - Agreed with `game-designer` by message.
- **Phase 3 amendment (D-032, D-048, D-050).**
  - **One stateless, shared registry.** `EventRules.registry()` returns T4's `RuleIndex.all()`, built once on the main thread. The catch-up worker uses the same instances, so rules must keep no state; what they remember lives in `PlayerHistory` and the ledger.
  - **Tie order is the registry order** (D-048): mold_found, warning_signs, first_rise, peak_now, peaked_while_away, hungry_again, hooch_forming, back_to_strength.
  - **Per-rule admission.** Each rule carries `cooldown_s` and `one_time`, which the scheduler applies. Only `mold_found` may replace a waiting attention event.
  - **Release moved to `Session`.** It raises each due event once per run, drops toasts on release, keeps cards and sheets until acknowledged, and withdraws stale ones (`event_withdrawn`). The UI still decides when to show.
  - **Evidence.** 44 rule tests in `tests/unit/sim/rules/` (T4), the release test in `tests/unit/core/test_phase3_session.gd`, and the neglect timings matching V9 (warning at 108 h, mold at 213.7 h, D-048).

## ADR-014 Localization files
- **Decision (revised after wave A).** One shipped catalog, `src/i18n/en.csv`, **generated** from the narrative docs' `Key | Text | Max` tables by `narrative-designer`'s build script. Each code track gets its own `pending_<track>.csv` for placeholder keys, so no file has two writers. Key format `^[A-Z][A-Z0-9_]*$` (narrative's convention). The build converts straight quotes to curly ones.
- **Why revised.** My v0 had per-track CSVs and lowercase dotted keys. But `narrative-designer` had already written 614 strings in UPPER_SNAKE, with a passing format check, and planned a single `en.csv`. `qa-engineer` flagged the conflict (OD-16). Renaming 614 keys buys nothing.
- **Build gate.** The `en.csv` build runs `narrative-designer`'s copy checker first: worst-case lengths, unique keys, banned words, the LINT-06 lists, and mold lines must say "discard". Any checker error fails the build. The checker runs clean on 615 strings today, per `narrative-designer`. Args use `tr(key).format({...})` with the placeholder names in `game-copy.md` §1.3.
- **Ownership gap.** `tools/i18n/` is not yet in `vision.md`'s ownership map. The director should add it under `narrative-designer` for Phase 2.
- **Evidence.** CSV plural support: **[unverified]**. MVP copy avoids it.
- **Revisit if** a second language arrives. Then the generator emits one column per locale.

## ADR-015 UI scale
- **Decision** (constraint from `ux-designer`). Stretch mode `disabled`, and `content_scale_factor = DisplayServer.screen_get_scale()` at boot, so 1 UI unit = 1 pt or dp. Text size scales Theme fonts only.
- **Evidence.** `screen_get_scale`, `screen_get_dpi` and `Window.content_scale_factor` exist in 4.7.2 **[ran]**. On this Mac, `screen_get_scale` is 2.0 and dpi 303 [spike]. iOS and Android values need the Phase 2 simulator and emulator check.
- **Revisit if** Android returns 1.0. Then derive the scale from `screen_get_dpi() / 160`.

## ADR-016 6B: the held jar moves, the camera's yaw stays (D-088, D-089)
- **Context.** D-088 asks that turning moves the jar, not the camera, so the baked kitchen wall (D-078) still covers the view. D-089 keeps today's orbit and makes holding a mode entered by a double tap. Zoom must reach "any part" of the jar.
- **Options.** (a) Orbit the camera all the way around a lifted jar: the wall is wrapped to ±82° only, so the back of the room would show. (b) Turn the jar about its own axis with the camera's yaw fixed, pitch kept to today's -5 to +35°. (c) A separate close-up scene: a second set, a second lighting setup, and a cut in and out.
- **Decision.** (b). A pure `JarHold` (T2) owns the lift and the turn; `World` is the only writer of the jar's transform; the `Counter` mesh moves to a fixed `Set` node; the counter shader gets `jar_xz` and `jar_lift_m` (the hold's lift only, D-104); `hit_test()` works in jar space. The held camera's yaw is always the home yaw (D-104). Zoom moves the target toward the point under the fingers, T′ = P + (T − P) × d′/d, with the camera's orientation fixed, never closer than 0.12 m to the jar's outside (a 0.0425 m cylinder, `HELD_JAR_R_M`, D-104). The two-finger pan scales by the screen's height, not the jar region's, because the off-axis frustum spans the whole screen (D-104). The turn eases back to a whole turn on put back. Details: `architecture.md` §15.
- **Evidence.** The zoom formula keeps the point still on screen within 0.00017 px at 1.3× to 3×, with a perspective camera and with an off-axis frustum like ours **[ran]**. Glass and starter shading are already correct for any transform (world normals; object space with `MODEL_NORMAL_MATRIX`), read in our shaders. iPhone 13 Pro idle numbers: D-084. Art's held wall sweep: 112,814,208 rays from 361,584 poses, 0 misses within the limits. Art's close-up audit at 1170 × 2532: the textures hold at 0.12 m from the glass and crease at 0.08 m (art §24, art's runs).
- **Consequences.** No new draw calls. Two to four uniform sets per frame, only while the jar is off the counter or moving. The spoon, the wisps and the visual goldens don't change, because the jar is back at turn 0 on the counter. The starter's side mask becomes one wrap-around map, so a turn doesn't repeat the bubbles every 90°: about 2.0 MB more VRAM, the scene about 6 of art's 8 MB.
- **Status.** Accepted (D-096). Built by t2-view (merged at 4600383). Art's wall sweep (0 misses) and close-up audit (0.12 m holds) merged with c9a096f. The lift times are D-101's (0.5 s up, 0.45 s down). Left: the 60 fps check at 3× and the times, on the phone.
- **Revisit if** the phone misses 60 fps at 3× (first fallback: Tier A glass past 2×), VRAM gets tight (art's shifted-sample option gives the 2.0 MB back, with bubbles slanted 14°), or the user wants the turn to stay after putting the jar back.

## ADR-017 6B: one owner for the lid (D-079, D-088)
- **Context.** Before 6B, `World` showed the highest of four lifts (`LidOpener`, the spoon, the smell moment, the feed moment). A screw lid the player twists and leaves off has state that persists between gestures, and 6C must apply a feed when the player closes it, never when something else does.
- **Options.** (a) Keep the max of the lifts and add the player as a fifth input. (b) One `JarLid` with a set of holders and a cause on every state change. (c) Let each feature animate the lid itself.
- **Decision.** (b). The lid is off while any holder holds it. `Bus.lid_changed(state, cause)` says why (`player`, `assist`, `auto`, `snap`), and a hand feed commits only on `on` from `player` or `assist`. Details: `architecture.md` §15.7.
- **Why the cause.** At `APPLICATION_PAUSED` several nodes react, and their order follows the main scene's child order: a rule that depends on it breaks when someone reorders `main.tscn`. With a cause, a background snap can never apply a feed, whatever the order.
- **Consequences.** `LidOpener` was deleted when `JarLid` merged (4600383). Two trip times (D-101): the one-tap assist takes 0.8 s (ux), a holder's own trip 0.7 s, so smell and inspect take about 0.2 s longer than the old 0.5 s lift (until ux and art time it on the phone). Lid gestures exist only for the loose and tight lids, not the cloth cover (D-104). The sim's `cover` stays `loose_lid` (scientist).
- **Status.** Accepted (D-096). Built by t2-view (merged at 4600383).
- **Phase 8, D-133 (amends D-079 for the view only).** A moldy jar filled above about 142 mm hides its top behind the lid's skirt from every pitch the mold close-up tries, and rule 5 says the mold must be seen. The view lifts the **locked** lid along its trip's path (`World._peek_t`, apart from `JarLid.t`), with no twist and no sound, and puts it back as the camera releases. It is not a holder and not a state change: `JarLid` stays on and locked, so there's no `Bus.lid_changed`, no cause, no gesture, no spoon and no smell, feeding stays blocked, and the sim never sees it. That keeps this ADR's rule (one owner, every state change with a cause) whole. Tests in `tests/unit/view/test_lid_sight.gd` pin 135 mm (no lift), 150 and 162 mm (lift), a cancel and reduce motion (architecture §18.7).
- **Revisit if** a feature needs the lid partly open as a held pose (none does today), or a second view-only lift appears (then it becomes a holder kind with its own cause).

## ADR-018 6C: the hand-feed draft lives in the UI's memory and commits through `apply()` (D-088, D-094)
- **Context.** D-088: the sim applies one feed with the measured grams when the lid closes, and a feed cut short by the app closing applies nothing. D-094: a background under 10 minutes resumes the feed; 10 minutes or more, or a kill, drops it.
- **Options.** (a) A draft owned by `Session`, saved, with a recovery path after a kill. (b) A draft in `HandFeedFlow`'s memory (T3), with the commit through `Session.apply()`. (c) Apply each step as its own action (discard, then flour, then water).
- **Decision.** (b). Nothing is saved, so a kill can't apply half a feed, and the save schema doesn't change. The 10 minutes come from `Session`'s own catch-up span on `resumed`, through one pure helper, `FeedDraft.survives_resume()`, that T2 and T3 both call, so their listening order doesn't matter. `FeedAction.validate()` moves to the spec v1.2 §21.4 bounds through `FeedBounds`, which mirrors the reference model's `cap_hand_feed()`. Details: `architecture.md` §16, `data-models.md` §4.2.
- **6C as built (D-109 to D-114).** The span `survives_resume()` reads runs grid point to grid point (`CatchUp.run` sets `to_unix` to `grid(now)`), so a window of 9:00 or less still always resumes and 10:00 or more always drops, but HF-06's pinned span is 540 s. `FeedBounds.cap()` returns a `PackedFloat64Array`, because `Vector3` is 32-bit here. The amounts are whole grams, except a keep-all of a jar whose weight isn't whole. `FeedAmounts.matches_any()` reads only the feed's grams, so every quick feed matches and no save field was added. The ending crossfade is 0.3 s. The props are 2,264 triangles and 8 draw calls (+1 for the pour stream), so the binding limits are the feed set under 16k and the iPhone 13 Pro frame time.
- **Why not (a):** the designer wants a kill to drop the feed, so recovery would be code for an outcome nobody wants, plus a save field to migrate. **Why not (c):** it applies the feed in parts, which D-088 rules out, and a cut-short feed would leave a discarded but unfed starter.
- **Evidence.** A nested node receives `NOTIFICATION_APPLICATION_PAUSED`, `RESUMED`, `FOCUS_OUT` and `FOCUS_IN` (2015, 2014, 2017, 2016) **[ran]**, so `HandFeedFlow` and `World` can each handle the background themselves. A clock `hold` gives an empty span (`CatchUpResult.empty()`, read in the code), so a clock that went backwards resumes the feed. Spec v1.2: 1,473 checks, 0 failed (D-094, the director's run).
- **Consequences.** The span adds the 0 to 59 s the background was past its grid point, so it reads long and the window is a little shorter: an absence of 9:00 or less always resumes, 10:00 or more always drops (accepted). During a hand feed the lid's put-back at the background is deferred to the moment the feed is dropped, an exception now in spec §21.5 and mechanics §14 (D-096). The commit is one synchronous save of one file, renamed into place, so a kill leaves the whole feed or none (read in the code: `apply()` calls `_save()` before it emits; `SaveStore` renames `save.tmp` over `save.json`). No "nothing changed" toast after a kill, because nothing records the feed.
- **Status.** Accepted (D-096).
- **Revisit if** players often lose feeds to kills (then a settings flag written at the start could bring the toast back), or the 59 s grid error confuses anyone at the 10-minute edge.
- **6D (ADR-020).** Option (b) holds: the draft stays in the UI's memory and commits once through `apply()`, and the resume, kill and lid rules are unchanged. What changes is the draft's shape (`JarDraft`, the jar's contents with no steps) and the limits (`FeedLimits`, physical only, in place of `FeedBounds`). The whole-gram rule (D-109, D-113) lapses.

## ADR-019 Screen rays go through `OrbitCamera`, never `Camera3D.project_ray_normal()` (D-102)
- **Context.** `OrbitCamera` centers the jar in the region the UI leaves free with an off-axis frustum: `PROJECTION_FRUSTUM` with `frustum_offset = (0, -frame_shift × size)` (`architecture.md` §15.5). Taps, the press router, the held look point, the pinch's zoom point and the resting lid check all need the world ray under a finger. In Godot 4.7.2, `Camera3D.project_ray_normal()` ignores that offset, and so does `project_local_ray_normal()`, the same ray in camera space. There is no error and no warning. From Phase 3 until t2-view's 274e3f6, every tap ray landed about 34.5 pt above the finger on the 17e home frame, which skewed which taps counted as starter and which as glass. In 6B it would also have skewed the held look point, the zoom point and the resting lid check.
- **Options.** (a) Keep the engine call and correct it by the shift: it copies engine internals, and a later change to the frustum (its scale, a sideways offset) would need another correction. (b) Drop the off-axis frustum and center the jar by tilting the camera: it changes the composed view, the wall coverage and every visual golden. (c) Unproject through the camera's own projection.
- **Decision.** (c). `OrbitCamera.ray_normal(pos)` maps the viewport point to clip space, multiplies by `camera.get_camera_projection().inverse()`, and turns the result into world space with the camera's basis. `OrbitCamera.ray_origin(pos)` is the camera's position. **Rule:** every screen ray in `src/` comes from those two. Only `src/view/orbit_camera.gd` may call `project_ray_normal()` or `project_local_ray_normal()`. World-to-screen `unproject_position()` is unaffected and stays in use (the hit rects, the lid's carry path).
- **Consequences.** One place builds every ray, so the hit tests, the zoom and the lid all agree with what the player sees. Some of QA's tap tests may change their expected answer, because the old answer was the bug. QA's **LINT-16** (`tests/lint/test_lint_16_screen_rays.gd`) fails on `project_ray_normal(` or `project_local_ray_normal(` in code under `src/` outside `orbit_camera.gd`; it skips comments and strings, which may name the trap. It allows `project_ray_origin()`, which gives the camera's position for a camera that isn't orthogonal (QA's note in the lint; **[unverified]** by me beyond the probe below, where the engine's error matched the normal alone).
- **Evidence.** **[ran]** (verification log, `rayprobe`): a frustum camera like ours in a 390 × 844 viewport, with frame shifts 0, 0.041 and -0.060. `project_ray_normal()` lands 0.00, 34.60 and 50.64 px from the point, exactly the shift × 844. The ray through the projection's inverse lands at most 0.0001 px off, measured with `unproject_position()`. t2-view reproduced the trap in a bare scene (274e3f6). HOLD-07 (`tests/unit/view/test_world_hold.gd`) holds the rig's ray under 0.5 px from the finger with the frame shift on, and a canary in the same test checks that the engine's ray is still more than 1 px off there.
- **Status.** Accepted (D-102). The fix is merged (4600383). LINT-16 is on QA's branch (e0f9571) and guards the rule once it merges.
- **Revisit if** a Godot upgrade makes `project_ray_normal()` follow `frustum_offset` (HOLD-07's canary then fails), or the camera stops using an off-axis frustum. Re-check with ADR-010's pass on the move to 4.8.

## ADR-020 6D: the draft is the jar's contents, the limits are physical, the feed holds its full rate (D-115, D-124)
- **Context.** D-115, the user's 6C check:
  - Feed goes straight to the counter, and "Do it for me" repeats the last feed.
  - Pour out, add flour or water, and stir in any order, as often as wanted. The lid on finishes the feed.
  - Only physical limits: about 200 g of capacity and a scrape that stays. Any ratio inside them is allowed, and flours can be mixed.
  - The controls hide while working by hand, and the motion must be smooth.
  
  ADR-018's single commit, the 10-minute resume, the kill safety, the endings and the mold block stay.
- **Options, the draft.**
  - (a) Keep 6C's `FeedDraft` and let the steps go back and forth. It's still a sequence, so "any order" stays false.
  - (b) Log every op and replay the log into the sim at the commit. That needs a multi-step action or a new sim path, and its order would matter to the sim.
  - (c) Hold the jar's contents (kept starter, each flour, water, what's still loose) and make a pour-out take every part in proportion. Any order then reaches the sim as one `FeedAction` of exact grams.
- **Options, the limits.**
  - (i) Keep `FeedBounds`' ratio and hydration caps.
  - (ii) Physical limits only, with the sim valid at any ratio.
- **Options, a lid with no flour.**
  - (x) A second action class, `AdjustAction`, with its own sim path.
  - (y) The same `FeedAction` with an empty flour map. `Sim.feed()` scales its resets by a feed strength q, the fresh flour share over 0.40, so at q = 0 it only moves mass, dilutes, and resets the rise (spec §22, sci-6d).
- **Options, the frame rate.**
  - (1) 6C's rule: 30 fps after 3 s without a touch, even mid-feed.
  - (2) Hold `ACTIVE_FPS` (60) from the Feed tap until the props leave.
  - (3) 120 fps during the feed.
- **Decision.** (c), (ii), (y) and (2), and (3) on a screen that reports at least 120 Hz (D-124, 2026-12-19). From the Feed tap until the props leave, the cap is the refresh rate on such a screen, else 60. Also:
  - Before the lid seats, a 1.0 s close stir mixes in anything loose (sci-6d, ux §25). The sim stores no mixing field, so the after-look is always the sim's.
  - The controls hide on `Bus.feed_manual(true)` and come back on a 3D tap or on the handle. They never move the camera.
  - Details: `architecture.md` §17, `data-models.md` §4.3.
- **Why not (a) or (b).** (a) keeps the steps the user turned down. (b) puts order into the sim, and a tested sequence path would cost more for the same result: proportional pour-out of a mixed jar is a smaller copy of the same feed (spec V23).
- **Why not (i).** The user asked for "only physical limits".
- **Why not (x).** A second action means a second sim path with its own vectors, and a cliff between 0 g and 0.1 g of flour. (y) is one path, with no draw from the RNG when no flour is added.
- **Why not (1).** It is the likeliest cause of "not smooth" on the phone. Every pause between touches drops to 30, and the first 50 to 100 ms of the next motion samples time unevenly while the queue drains **[src, t2-smooth]**.
- **(3) waited for a device run.** A frame that misses one 8.3 ms refresh at 120 alternates 8 and 17 ms, which looks worse than a steady 60. Godot 4.7.2 can't measure GPU time on Metal **[src, t2-smooth]**, so a debug `--max-fps=120` device run decided it. It held one refresh on 99.45% of an applied feed's frames, and the user found it smoother with the phone cool (D-124, Evidence). It covers only the feed. Lifting, turning and zooming stay at 60 until measured.
- **Consequences.**
  - `FeedAction` loses the flour minimum, and `validate()` goes through `FeedLimits`.
  - `Sim.feed()` gains q, and its kept floor drops from 1 g to 0.001 g so the sim's mass always equals the scale. Every feed at about 1:0.33 or richer has q = 1, so V1 to V26 and T1 to T26 stay byte-equal. **[ran]** on `sim.py` v1.3 as committed (7cbcaf1, README fix 659efcc), in a scratch copy: `vectors` ends "== Checks: 1851 run, 0 failed", exit 0. `trace` writes 31 traces and 4,619 rows. `diff -rq` against `tests/golden/reference_traces` shows T01 to T26 identical, `manifest.json` changed (the new parameters), and T27 to T31 new (QA's call to copy in). New vectors V27 to V36 cover the new paths (spec §22.11). **[ran]** again at 3d2ad3e (the scientist's crumb fix: `dry_k` gates fermentation below an effective 30 to 32% hydration, so a crumb never rises): `vectors` ends "== Checks: 1872 run, 0 failed" (D-117 added 14 checks and the fix 7). All 31 traces are identical to 659efcc's. Against that commit's `tests/golden/reference_traces`, which already holds T27 to T31, only `manifest.json` differs, by the new `dry_ramp` 0.1.
  - One new journal kind, `adjust`, with no save version bump (`data-models.md` §9.5). No migration: blends already fit `last_feed`.
  - The action carries exact grams, so D-109's whole grams lapse.
  - `FeedBounds`, `FeedAmounts`, the feed sheet, the step panel and the Mix sequence go. T3's went in wave 2 and T1's in wave 3 (0135504, `architecture.md` §17.9).
  - A feed costs a minute or two at its cap (120 on a 120 Hz screen, else 60) instead of mostly 30. The idle cap returns 3 s after the props leave. T1 built the cap in 122ccd3 as `GameSession.feed_fps()`, with the pure rule `feed_fps_for(refresh_hz)` (`architecture.md` §17.7 point 4).
  - The comeback counts take only a feed at full strength (q = 1), so a pinch of flour can't earn `resilient` (gd-6d).
- **Evidence.**
  - Read in the code:
    - `FeedAction.flour_g` is already a `Dictionary[StringName, float]`.
    - `Sim.feed()` weights `flour_mix` by grams.
    - `PlayerHistory.last_feed` is `FeedAction.to_dict()`.
    - `Sim.feed()` clamps the keep to `maxf(1.0, ...)` today.
    - `GameSession` drops to `IDLE_FPS` 3 s after `interaction_ended`, and `World.is_busy()` covers only the feed's animations, not the whole feed.
  - **[src, t2-smooth]**, read in the 4.7.2-stable source by t2-smooth; I haven't re-read those files:
    - The iOS display link runs at 120 Hz when `display/window/ios/allow_high_refresh_rate` is true, which is the default.
    - `max_fps` only sets `present_minimum_duration`.
    - The Metal layer keeps 3 drawables.
  - **Read in the build output:** `build/ios-device/Sourdough/Sourdough-Info.plist` from the last device build has `CADisableMinimumFrameDurationOnPhone` true.
  - **iPhone 13 Pro (device), as reported by t2-smooth from the 6C build's sheet line:** at the 60 cap, 37 frames in 617 ms, p95 16.9 ms, max 18.8 ms. I haven't run it.
  - **iPhone 13 Pro (device), build 5278b89, 2026-12-19, fed by the user, lines saved by the director in QA's PERF-6D row (`test-plan.md` §7).** I haven't run it.
    - `--max-fps=120`, applied: 2,904 frames in 24.3 s, p50 8.3, p95 9.5, p99 11.5, max 16.2 ms; over 17.5 ms 0; refreshes 1x2888 2x16 (99.45% in the 120 Hz bucket); 0 cap changes; largest prop step 11.5 mm. Canceled: 99.3%, 6.7 mm.
    - The 60 cap, applied: 5,867 frames in 97.8 s; refreshes 1x1 2x5866, so every frame but one took 2 refreshes of the 120 Hz screen; over 33.4 ms 0; 0 cap changes; largest prop step 22.5 mm.
    - GPU time: n/a. Metal still reports 0 in 4.7.2 (above), so neither run has a GPU number.
    - The user's check at 120: "Smoother, phone cool" (D-124).
  - **Mac estimate (M4, Metal, Forward Mobile, 120 Hz screen, 6C code at cc44a23), as reported by t2-smooth:**
    - An assisted feed with no pauses: 643 frames in 10.7 s, p50 16.7, p95 18.8, p99 20.2, max 52.4 ms, at cap 60 throughout.
    - The same feed with a 4 s pause before each step: 2,230 frames in 39.9 s, p50 16.7, p95 33.2, p99 33.9, max 48.1 ms. It spent 4.9 s at cap 30 with 14 cap changes, and every step began with one 33 to 37 ms frame.
    - The max frame both times was the lid going on (apply and save).
    - The p95 doubling with pauses is option (1)'s cost, measured.
    - With `hand_feed.showing()` in `World.is_busy()` (option 2, t2-smooth's d454142): the cap holds at 60 while the feed shows and nothing moves. A paused run held 60 for 39.8 s with 0 changes, where the same pause before the change dropped to 30 for 28 s. A unit test shows `interaction_started` re-sent every 0.5 s through a 4 s pause, and the idle cap returning after the props leave. A whole paced feed after the change is **pending the iPhone `[feed]` line**: every paced Mac run after it lost window focus within 0.2 s, so they don't count.
    - The largest prop step between two 60 fps frames in 6C: spoon 111 to 160 mm, scoop 74 mm, jug 29 mm, and 122 mm into the scrape. 6D's bound is 25 mm (1.5 m/s).
  - **[src]**, read by me in `4.7.2-stable`:
    - `RenderingDeviceDriverMetal::timestamp_query_pool_get_results()` (`drivers/metal/rendering_device_driver_metal.cpp`, line 2342) only zeroes its buffer, so the measured GPU render time is 0 on Metal. t2-smooth's Mac trace read 0.00 on all 2,230 frames.
    - `OS_AppleEmbedded::iterate()` (`drivers/apple_embedded/os_apple_embedded.mm`, line 221) processes events and calls `Main::iteration()`, and never `add_frame_delay`. So `max_fps` doesn't sleep on iOS.
- **Status.**
  - **Accepted** for the interfaces in `architecture.md` §17. ux-6d, gd-6d, sci-6d and t2-smooth agreed them by message on 2026-12-18.
  - **Accepted** for the frame rate (D-124, 2026-12-19). The `[feed]` line met PERF-6D at 60 (points 1 to 4, 6 and 7) and QA's 120 bars at 120 on the iPhone 13 Pro (device), and the user chose 120 for the feed. PERF-6D point 5, the commit frame, waits on QA-P6-53.
  - The limits and the feed strength are the scientist's, in spec §22 v1.3, committed at 7cbcaf1 (§22.1 to §22.3, §22.7). §22.1 matches `FeedLimits.check()` as written here.
- **Revisit if:**
  - a 120 Hz device misses QA's 120 bars in a feed (99% of frames in one refresh, no prop step over 12.5 mm), or runs hot;
  - a device run measures lifting, turning and zooming at 120 (they may join the feed);
  - PERF-6D misses at 60 on a 60 Hz screen;
  - a later Godot reports GPU time on Metal (then budget the feed by GPU time too);
  - the q-scaled resets give odd states at extreme ratios in play;
  - players expect a pour-out before stirring to take the dry flour off the top first (then the loose layers need their own pour rule);
  - a second container ships (the capacity moves to `ContainerProfile`).

---

## ADR-021 Phase 8: one first-party iOS plugin for the share sheet and the text size
- **Context.** The user wants to share a card of the starter, and wants the text size to follow the phone's own setting. Godot 4.7.2 can do neither: no `OS`, `DisplayServer` or `Window` method matches **[ran]**, and the iOS engine library has no `ContentSizeCategory`, `UIFontMetrics` or `ActivityView` strings **[ran, string search]**. ADR-009 allows a dependency only with a stated need, alternatives, license, maintenance, version support, size and a wrapper.
- **Options.**
  - (a) A third-party share plugin, plus something else for the text size. That's two binaries built for other Godot versions, and still no Dynamic Type.
  - (b) GDExtension with godot-cpp. A newer path for us, with a larger download and a dynamic framework.
  - (c) One classic iOS plugin of our own, `SourdoughIOS`, about 150 lines of Objective-C++ (180 as built), built against the 4.7.2 headers, using the same `.gdip` shape as the notification plugin (D-072).
- **Decision.** (c) **accepted** (D-128). The API is three members and nothing more: `share_image(path)`, signal `share_finished(completed)` and `text_size_category()` (architecture §18.1). The design round's `caption` argument went when D-128 ruled that the image goes alone. The source lives in `native/ios/`, and the binaries in `ios/plugins/`. GDScript sees it only through `NativeBridge` and a desktop stand-in.
- **Consequences.**
  - We own a native build. It needs the Godot 4.7.2 source for its headers. The user approved the download (D-128): `godot-4.7.2-stable.tar.xz`, 47,744,300 bytes, with its SHA-256 and SHA-512 matching the release's files. It's kept outside the repo. As built, `tools/build/build_sourdough_ios.sh` (T1) never downloads: it checks the archive's size and SHA-256, extracts only the folders the headers need, uses the 4.7.2 iOS template's own flags, and is reproducible (`-ffile-prefix-map`, `ZERO_AR_DATE=1`). `--check` rebuilds into a temp folder and compares with the committed binaries; it's a line in the Phase 8 exit (D-132).
  - Built against 4.7.2 itself, so it carries less version risk than the notification plugin's rc2 build.
  - The first OS-shown string, `NSPhotoLibraryAddUsageDescription`, can't go through `tr()`. D-128 made it rule 3's second exception (P8-OD-3). The 4.7.2 exporter has only `privacy/photolibrary_usage_description`, which writes the read-access key, so the add-only key comes from our `.gdip`'s `[plist]` **[ran, string search]**.
  - Android needs its own share and font-scale code later (D-054).
- **Evidence.** The probes above, and the notification plugin's `.gdip` as the working pattern (D-072, Phase 5 on the iPhone). Docs pass: `tools/build/build_sourdough_ios.sh --check` at f05dfdf, "identical to the committed one" for both libraries, which use only `NSArray`, `NSFileManager`, `NSString`, `NSThread`, `NSURL`, `UIActivityViewController`, `UIApplication` and `UIWindowScene` **[ran]**. LINT-NET's native list gains P8-Q3's `WKWebView`, `SFSafariViewController`, `ASWebAuthenticationSession`, `\w*WithContentsOfURL` and `openURL` (QA, `qa-p8-w3b`), with one allowed `openURL` in the vendored notification plugin, which opens iOS Settings (architecture §18.1).
- **Status.** Accepted (D-128). The device checks are in architecture §18.11's checklist.
- **Revisit if:** a later Godot adds a share or font-scale API, or the Android phase picks a cross-platform plugin.

---

## ADR-022 Phase 8: a share card leaves the app only through the OS share sheet, at the player's tap
- **Context.** Hard rule 6: offline only, no network calls, accounts or analytics. Sharing to social media moves data out of the app.
- **Options.**
  - (a) Post through each network's API or SDK. That's network calls and accounts, against rule 6.
  - (b) Hand one local file to the OS share sheet and let the player pick the target.
  - (c) Only save the image to Photos.
- **Decision.** (b) **accepted** (D-128, P8-OD-4).
  - The game writes one JPEG to its cache directory and calls `UIActivityViewController` with that file alone (no caption, no link), only after the player's Share tap.
  - No URL, tracking id or device data goes on the card.
  - The completion comes back as a boolean only, never the target app.
  - LINT-NET blocks networking classes in `src/` and networking APIs in `native/`.
  - The privacy page gets one line in the same commit (mechanics §17.2).
- **Consequences.**
  - The app still makes no network call. The target app the player chooses does the sending, as with a screenshot.
  - "Save Image" needs the photo-library-add usage string.
- **Evidence.** The design in architecture §18.2. The picture renders in its own `World3D`, with art's fixed card rig and a plain backdrop (the director's ruling, P8-OD-8), from the same `VisualParams` the card's words come from, the live state only (rule 2).
- **Status.** Accepted (D-128): the director confirmed this reading of rule 6.
- **Revisit if:** the user wants a store link or a hashtag on the card (still no network call, but it's marketing copy, so narrative and the director decide), or wants direct posting.

---

## ADR-023 Phase 8: the share nudge is one planned one-shot, never a repeating notification
- **Context.** The user wants a daily reminder to share, with an off switch. The plugin's repeating mode (`interval` of 60 s or more) schedules 64 one-shot triggers at once (`schedule_repeating_sequence(data, 64)`) **[src]**. That's iOS's whole 64-pending budget, and they keep firing for a player who stopped playing.
- **Options.**
  - (a) The plugin's repeating mode.
  - (b) A week of one-shots, replanned on each visit. That was my first proposal: 21 native ids.
  - (c) One pending one-shot per kind, planned at background and canceled at launch and resume, the D-057 model (gd-p8's product rule).
- **Decision.** (c) **accepted** (D-128). `Notifier.plan_share()` is pure and applies mechanics §17.3's skip rules and backoff (architecture §18.3). It reads **its own 48 h `ForwardRun`** (`src/sim/forward_run.gd`; T1's call, accepted in D-132), not the warning plan's run as first designed: the warning's code stays unchanged, and `Notifier.share_gate()` checks the cheap rules first, so the run steps only for a player who opted in. A `[timing]` line at background gives its steps and milliseconds for the iPhone session. Since wave 1's docs pass (director's rulings): it skips every day the card would be honest (`shows_danger` or `mold_risk` >= 0.3, the same test as `ShareCardData.honest`), and its body is `round_day`, else `at_peak`, else `plain`. It's a third native pool, `share_nudge`, at 4300 to 4302. A tap that arrives before the game is ready waits in Session until `session_ready`, and the preview opens only at an idle main screen, else it's dropped (ux §26.5).
- **Permission, as built (D-134, ux §26.5).** One iOS permission covers both kinds. The Settings toggle and the offer card ask iOS in context only while it hasn't been asked, and never after a no; the toggle then shows off and disabled, with a note. `Session.request_share_permission()` never turns the warning alert on, now or on a late answer, so each kind stays the player's own choice (D-025). The offer card is skipped when iOS can't say yes (no plugin, or a no).
- **Taps, as built.** The dev overlay's test notification reads as the warning, whose text it sends. A notification delivered while the game is in front counts as opened (D-131): Session cancels both kinds at launch and resume, so that's only a race at the fire time, and treating it as a tap is harmless.
- **Consequences.**
  - At most 2 game notifications are pending, and at most 1 is delivered per local day (the warning wins).
  - Two forward runs at background instead of one shared run. The nudge's is at most 48 h of 60 s steps **[cost unverified on the phone; the `[timing]` line reads it]**.
  - A player who stops opening the app gets one nudge, then silence. The backoff pauses 7 days after 3 unanswered.
  - Tapping it opens the share preview through `notification_opened` **[src; the cold-start path is unverified on the device]**.
- **Evidence.** The plugin source read above, and gd-p8's mechanics §17. Docs pass: read `notifier.gd`, `forward_run.gd`, `game_session.gd` (`_update_share_nudge()`, `request_share_permission()`), `device_native_bridge_backend.gd`, `ui_root.gd` and `settings_sheet.gd` at f05dfdf; tests in `test_phase8_share_nudge.gd`, `test_phase8_device_bridge.gd`, `test_phase8_wave2.gd` ("a late grant never turns the warning alert on") and `test_phase8_share_offer.gd` **[read]**.
- **Status.** Accepted (D-128; agreed with game-designer and ux).
- **Revisit if:** players say they miss the nudge after a few days away, or iOS changes its pending limit.

---

## ADR-024 Phase 8: the text size follows iOS, in our three tested steps
- **Context.** The user asked to remove the in-app selector and use the system font size. D-109 limits layout checks to the SE 3 and the 17 Pro Max, and adds no new accessibility work.
- **Options.**
  - (a) Continuous scaling by `UIFontMetrics`. Every size is a new layout to test.
  - (b) Map the iOS categories onto our 100%, 125% and 150% steps.
  - (c) Keep the in-app selector.
- **Decision.** (b) **accepted** (D-128), with ux's table (architecture §18.4). It's read at boot and on focus-in. The map, `TextSizeMap`, lives in `src/core/` (T1), because Session emits the step and core can't call ui. The in-app row and `SettingsStore.text_scale` are removed, and the old key drops quietly (D-081 pattern).
- **Consequences.**
  - More players land on 150%, because the iOS setting is global. D-128 adds the SE 3 at 150% to the layout checks (D-109 adjusted).
  - The desktop and tests default to 100%, and `UiRoot.set_text_scale()` stays as the test hook.
- **Evidence.** The probes in ADR-021. The type scale is unchanged (`src/ui/theme/type_scale.gd`). Docs pass: the removal is done (T1 and T3b, wave 2; no `text_scale` field, `TEXT_SCALES`, row or `text_scale_chosen` left in `src/`), and QA's SAVE-22 proves an old `settings.cfg` loads quietly **[read]**.
- **Status.** Accepted (D-128). Built.
- **Revisit if:** the 150% cap clips text for players at accessibility sizes, or Android's font scale needs a different mapping.

---

## ADR-025 Phase 8: the jar fills to the brim, and overflow is derived from stored state
- **Context.** The user wants pours to stop only at the glass edge (about 777 g), not at 200 g. A full jar that rises 2 to 3x spills.
- **Options.**
  - (A) Visual only. The weight stays at the fed grams. That was my first proposal.
  - (B) A per-step clamp that lowers `mass_g`, plus a stored `overflow_g` (gd-p8).
  - (C) Derived: `jar_g = min(mass_g, BRIM_G / peak_rise)` and `overflow_g = mass_g - jar_g`, with no new field (sci-p8).
- **Decision.** (C) **accepted** (D-128, spec §23 v1.4).
- **Why not (A).** gd-p8 and sci-p8 both objected, and they're right. After the fall, the info line would read 777 g against a half-full jar. That contradicts the jar (rule 2, D-086's kitchen-scale reading).
- **Why not (B).** It needs a new stored field and lowers `mass_g` between actions. (C) gives exactly the same numbers: equal to 1e-9 on every 60 s step in sci-p8's four scenarios. That works because mass only falls by spilling, and `peak_rise` is already the highest rise since the last feed (`sim.gd` sets it to 1.0 at a feed and to `maxf(old, rise)` each step) **[read]**.
- **Consequences.**
  - No save change, and catch-up stays exact.
  - All 31 traces are byte-identical, and only V33's capacity check changes. V38 is new, 12 cases (spec §23.5; QA reruns at the merge).
  - Every reader of the jar's contents moves to `Sim.jar_g()` in wave 1: the info line, `hooch_g`, `FeedLimits`, `JarDraft` and `VisualMapper`. Missing one is the main risk, so a test guards it.
  - The level, the risen surface and the hooch layer come from art's merged fill table (`ContainerProfile.fill_table`, 146 heights), not a straight line, because the jar's shoulder starts at 129 mm.
  - The starter's draw range and `custom_aabb` grow to the brim (art).
  - The hooch layer (`hooch_m`) uses art's confirmed formula with its two fixes, the inner clamp and today's floor ramp, and one density, 1.074 g/ml (data-models §11.5). T1 built and tested it.
  - **The smear dries without a new field.** `spill_dry` is `smoothstep(7 h, 12 h, since_feed_s)` (D-131, the scientist's window), derived like `spill_g`. The view eases a spill in only when it happens now, and snaps it on boot, resume, a place change and the time-lapse's end, with `spill_dry` always moving with `spill_g` (`VisualEaser.SPILL_FIELDS`; the coordinator's ruling of 2026-12-23, architecture §18.5). So a spill that happened while the player was away is just there, and a fresh one flows down.
  - **`rose_over_top` fires in danger, and the daily info cap can drop it** (accepted by the director, wave 1). A spill is a neutral physical fact, not good news, so the good-news `shows_danger` guard doesn't apply. As an `info` event it counts toward the cap of 4 a day. Nothing is lost when the cap drops it: the `spill` journal line at the next action reads `Sim.overflow_g()` from the state, not from the event, so it carries the spill either way (architecture §18.5).
- **Evidence.** sci-p8's message and scratch run. The `sim.gd` lines read above. For wave 1: `RuleRoseOverTop` has no danger guard, and `Session._spill_entry()` reads `Sim.overflow_g()` **[read]**; `tests/run.sh -- --filter=phase8` passed, `test_hooch_m_follows_arts_two_fixes` included **[ran]**.
- **Status.** Accepted (D-128; agreed with game-designer and the scientist).
- **Revisit if:** a second container ships (the brim moves to `ContainerProfile`), or the paste density (1.074 g/ml, low confidence) is revised.

---

## ADR-026 Phase 8: the 360° turn turns the jar, never the camera
- **Context.** The user wants to turn the jar all the way round. Free orbit stops at ±70° (D-023, D-036), and the kitchen wall is baked only to ±82° of camera yaw (D-078).
- **Options.**
  - (a) Orbit the camera 360°. That needs a whole room to look at: a large art bake, and a new wall test.
  - (b) Turn the jar on the table, keep the camera's yaw, and keep pitch on the vertical drag.
- **Decision.** (b) **accepted** (D-128).
  - It's view-only, and the turn is unbounded with inertia. The lid turns with the jar only while it's on.
  - It needs no Bus signal: the drag, the turn and the jar are all in the view. D-128's list named `jar_turned`; the director dropped it and amends D-128 (architecture §18.7).
  - The jar root splits into `JarAnchor` and `JarTurn`, so the spoon and anything else facing the camera never turns.
  - Framed spots turn the jar over the camera's move (architecture §18.7). As built: the mold close-up turns to 0 over the focus time; the bubbles close-up turns to 175° over 0.9 s, a cut under reduce motion, only with side mask v2 and `big_bubble` on (art §25.9.2).
  - This extends ADR-016's held turn to the counter.
- **Consequences.**
  - The set-down no longer eases to a whole turn.
  - Visual goldens stay at turn 0.
  - The orbit yaw tests change to pitch-only.
- **Evidence.** The held turn has run on the iPhone since 6B (D-089). The side bubble mask wraps (2048 x 512).
- **Status.** Accepted (D-128; agreed with ux and game-designer).
- **Revisit if:** players miss seeing the room from the side (then (a), with art's full bake).

---

## ADR-027 Phase 8: the UI rework lands token-first, in slices that each keep the gate green
- **Context.** The user wants a brighter, more modern UI, a full rework chosen from 2 or 3 directions. The layout matrix and the UI unit tests guard today's layout.
- **Options.**
  - (a) One big-bang branch.
  - (b) Slices: tokens with no visible change (U0), palette (U1), type (U2), components (U3), HUD and the share entry (U4), each one merge.
- **Decision.** (b) **accepted** (D-128), in direction B, "Cobalt Morning" (architecture §18.10). LINT-COLOR keeps colors in `UiPalette`'s 12 roles (ux §26.2.1), and a contrast test checks every role, with B's butter accent checked by its ink edge.
- **Consequences.**
  - U0 can land before the user picks a direction.
  - Each slice runs the matrix at 100% and 150%.
  - `ui_root.gd` is edited only by T3b, in waves 2 and 3 (D-128).
- **Evidence.** 10 color literals sit outside `src/ui/theme/` today, in 8 files, and `UiPalette` has 16 colors **[ran, grep]**.
- **Status.** Accepted (D-128).
- **Revisit if:** the chosen direction changes layout so much that U3 and U4 can't keep the jar region rules (D-062). Then ux and the director rule on the rules first.

---

## ADR-028 Phase 7: the feed's forecasts run on worker threads, settled by identity, with a 4-frame save wait
- **Context.** QA-P6-57 (D-126): a feed's commit frame ran the preview's peak forecast and the feed's 22 °C reference inline. A crumb's reference never peaks and runs all 2,880 steps. Determinism is a feature: the same save plus the same elapsed time must give the same result.
- **Options.**
  - (a) Skip the reference for a crumb only. That fixes one case and leaves a normal feed's cost.
  - (b) Run both on `WorkerThreadPool` with copied inputs, hand the results back on the main thread, and let any early reader wait for the thread.
  - (c) Split the forecast across frames on the main thread. It's more code in the sim, and still on the main thread.
- **Decision.** (b) **accepted** (D-126, D-129). T1 built it as `OffFrameWork` (architecture §17.11):
  - the worker reads only copies;
  - a result is kept only when its input is the very object still waiting (an identity check), so a late one is refused;
  - every reader settles the waiting value first, or runs the same pure call inline;
  - the lid-on save waits at most `SAVE_WAIT_MAX_FRAMES = 4` frames for the reference, then waits on the thread.
  - `FeedPreview` keeps its `wait_with(hook)` seam. The hook is an opaque `Callable` that core injects, and the answer is the same with a no-op hook, so rule 1 holds (my ruling on D-129's question).
- **Consequences.**
  - The commit frame runs no forecast. On the Mac at 35144ce (Mac estimate), the commit frames at 120 took 10.3 ms and 9.6 ms, and the main thread waited 0.0 ms.
  - D-121's save window grows from 1 frame to at most 4. A kill in that window loses that one feed.
  - A crumb's 2,880-step reference (about 35 ms on the Mac, estimate) can still land on the save's frame.
  - **The early exit is accepted for T1 in wave 1** (the director, after the scientist's proof and V39). D-129 had made it wait for the iPhone's reading. `Forecast.reference_at_peak_s()` checks two upper bounds on every later rise before each step and returns -1 when either is at or under the `at_peak` floor less 1e-6 (spec §23.10). The spec proves the answer is identical: same value, and the same steps whenever a time comes back. It's scoped to the 22 °C reference only, because the proof needs a constant temperature. T1 adds the spec's 17 tests. A few feeds still run all 2,880 steps (they rise past 1.15 but never reach `at_peak`).
- **Evidence.** The scientist's sign-off (D-129: no sim, spec, reference or golden change; `sim.py vectors` "Checks: 1879 run, 0 failed"). T1's tests in `tests/unit/sim/test_phase7_off_frame.gd` and `tests/unit/core/test_phase7_off_frame_session.gd`, including "a hook that settles nothing: the read runs the forecast itself". For the early exit: spec §23.10's proof, and `sim.py vectors` at `sci-p8-w1` (32a896c), which I ran: "Checks: 2058 run, 0 failed", and the V39 sweep "693 cases, 334 return -1; their full runs take 961920 steps, 19220 with the exit", largest Φ rise and largest rise above an earlier M both 0.0 **[ran]**.
- **Status.** Accepted. The early exit is T1's in wave 1. The crumb's wait is still read in the wave 2 iPhone session, now as a check.
- **Revisit if:** the device's "main thread waited" line on a crumb is still over a frame with the exit (then the scientist looks at the runs it can't catch), a change to the §7 rates, the `at_peak` rule, `RANGES` or the 22 °C reference (then the proof is redone, spec §23.10), or a third forecast needs the same seam (then it gets the same no-op hook test).

---

## ADR-029 Phase 7 and 8: the dev scenes stay in the pack until store submission
- **Context.** `src/**/dev/*` (the F3 overlay, the device probe, capture and look tools, about 108 KiB of `.gd` and `.tscn` source) ships in every pack. D-129 left excluding it to this ADR, since T1 now owns `export_presets.cfg`.
- **Options.**
  - (a) Add the dev folders to `exclude_filter` now.
  - (b) Keep them, with QA's release flag check (AC-35.5) as the guard.
  - (c) A release-only preset that excludes them, with the dev classes loaded by path.
- **Decision.** (b) **accepted** for Phase 8. Then (c) at store submission.
- **Why not (a).** It breaks the boot. Three dev classes are named by `class_name` in game files: `DevOverlay` in `src/main/main.gd`, `DeviceProbe` in `src/view/world.gd` and `DevFlags` in `src/core/game_session.gd` (in every build). A script that names an excluded `class_name` fails to parse, even inside `if OS.is_debug_build():` **[ran]**. Device builds are also `--export-debug` exports of the same preset, so (a) would strip the `[render]`, `[feed]` and `[share]` probe lines the iPhone sessions read.
- **Consequences.**
  - The release pack carries dev code that nothing opens. AC-35.5 shows every dev flag inert in a release build.
  - (c) needs `main.gd` (T1) and `world.gd` (T2) to load the overlay and the probe by path inside their debug branches, `dev_flags.gd` to stay in, and a check that the release pack boots.
- **Evidence.** The scratch export below (verification log, Phase 8 wave 0). `tools/build/export_ios_device.sh` uses `--export-debug "$PRESET"`.
- **Status.** Accepted (D-129 asked for this call).
- **Revisit if:** store submission starts, or a dev tool ever holds something that must not ship.

---

## ADR-030 Phase 8: the F3 overlay's A/B line names a view class from core; accepted for now, moved to `src/main/dev/` later
- **Context.** Architecture §1: core never references `src/view` or `src/ui`. T2 asked for QA's A/B switches on the F3 overlay, so T1's 7566e43 has `DevOverlay` (`src/core/dev/dev_overlay.gd`) call `QualityTier.dev_line()` (`src/view/quality_tier.gd`). It's a static read of a developer string ("A/B: streams off, close bubbles off"), shown only when a switch is on. Main adds the overlay only when `OS.is_debug_build()`.
- **Options.**
  - (a) Accept it as a named, dev-only exception.
  - (b) Move `dev_overlay.gd` (with its `.uid`) to `src/main/dev/`, and its test to `tests/unit/main/`. Main is the composition root that may see every layer, and T1 owns both folders (D-129). No code changes: `Main` names the class, not the path.
  - (c) The view pushes its line to the overlay through `Bus` or a registered `Callable`. One more signal and contract, just for a dev label.
- **Decision.** (a) **accepted for Phase 8**, then (b) at T1's next change to the overlay (P8-OD-11). (c) is rejected as more contract than the label is worth.
- **Why not leave (a) for good.** It is the only reference from core or sim to a view or ui class **[ran]**, so today the rule has exactly one exception, which is easy to remove. Leaving it invites a second one in game code.
- **Consequences.**
  - Nothing changes in a release build: no overlay node exists there, and `QualityTier.streams_off()` and `close_bubbles_off()` already ignore the switches outside debug builds.
  - (b) also fits ADR-029's (c): the release preset already plans to exclude `src/main/dev/*`. `dev_flags.gd` stays in core, because Session reads it.
  - A layer lint (P8-OD-12, QA's if accepted) would keep it at zero exceptions after the move.
- **Evidence.** A search of `src/core` and `src/sim` for each `class_name` declared under `src/view` and `src/ui`, with comments stripped, finds only `src/core/dev/dev_overlay.gd:184` (`QualityTier.dev_line()`) **[ran]**. `src/main/main.gd` adds the overlay only inside `if OS.is_debug_build():`, and LINT-10 (`tests/lint/test_lint_04_10.gd`) fails any `DevOverlay.new(` outside that guard; it skips `/dev/` folders, so it still covers `main.gd` after the move **[read]**.
- **Status.** Accepted for Phase 8; the move is proposed.
- **Revisit if:** another dev tool needs data from several layers (then it goes to `src/main/dev/` from the start), or ADR-029's release preset is built.

---

## ADR-031 Android: a material warm-up for first-use pipeline compiles on Vulkan
- **Context.** A stream's material is drawn for the first time at the first pour of each kind. T2's `feed_pace --pipelines` (70603b1) prints one line per frame that compiled a render pipeline. The coordinator ran the paced hand feed cold (an empty `user://` shader and pipeline cache) and warm, on Metal and on Vulkan through MoltenVK, on the Mac (Apple M4, 120 Hz, Mac estimate, 2026-12-23).
- **What it showed.**
  - Vulkan cold: each pour's first 2 frames compile 1 or 2 draw and specialization pipelines (starter 2, flour 4, water 3 in all). Those frames take 13 to 43 ms, with 2 frames over 33.4 ms (flour's 43.2 and 36.8 ms).
  - Vulkan warm: the same compiles, now from the cache; the slowest pour frame is 8.8 ms, none over 33.4 ms.
  - Metal, cold and warm: no draw pipeline compiles at all (specialization only); the slowest pour frame is 11.0 ms cold and 9.3 ms warm.
  - Every run also compiles 3 surface pipelines at the counter's entry, the tap frame QA-P6-58 watches (Vulkan 71.1 ms cold, 38.8 ms warm; Metal 42.2 and 23.3 ms).
- **Options (for the Android phase, D-054).**
  - (a) Nothing: the hitch is once per install, per pour kind, until the cache fills.
  - (b) A warm-up: draw each stream's material once, off screen or at zero size, at boot or at the counter's entry, so first pours find their pipelines.
  - (c) Godot's own pipeline pre-compilation, if 4.7.2 exposes one that covers these specializations **[unverified]**.
- **Decision.** **Proposed:** (b) is the likely Android item, after an Android device shows the hitch. Nothing for iOS: Metal compiles no draw pipelines on first pours, and the 6D feed already holds 120 on the iPhone (D-124).
- **Consequences.** A warm-up costs boot or entry time once per launch, so it must be measured against the hitch it saves. MoltenVK on the Mac is a stand-in for Android's Vulkan drivers, which compile differently, so these numbers only say where to look.
- **Evidence.** The coordinator's `w3cold/` runs (`metal_cold`, `metal_warm`, `vulkan_cold`, `vulkan_warm` logs and CSVs, `run_cold.sh`), which I read (verification log, docs pass). They're in a scratch folder, not the repo. Their perf gate lines all fail on cadence and the spoon's step, the open item in D-134, not on these compiles.
- **Status.** Proposed for the Android phase (P8-OD-13).
- **Revisit if:** an Android device shows no hitch (then drop it), or the iPhone shows one after a shader change (then it comes to iOS too).

---

## Verification log (what I ran)

Godot `4.7.2.stable.official.ed1daf0bf` on an Apple M4, scratch projects under `/private/tmp/claude-502/.../scratchpad/tech-architect/` (`proj/`, and `fresh1/`, a copy without `.godot/`). Command form: `Godot --headless --path . -s res://tests/<probe>.gd`, exit code read with `echo $?` after a redirect (not through a pipe).

| Probe | What it showed |
|---|---|
| `t_classname.gd` in `fresh1/` before import | Parse errors for `SimMath` and `FlourProfile`, exit 0 |
| same after `--headless --import` | `CLASSNAME OK step=0.0582... flour=rye speed=1.6`; `AUTOLOAD _ready ran` printed after the script's output |
| `run_tests.gd` probe with pass, fail, parse-error and runtime-error cases | `RESULT: 1 passed, 3 failed`, exit 1. Parse-error file: `LOADFAIL ... script_null=false`. Runtime error: `asserts=0 ret=<null>` |
| `--filter=test_ok` | Only that test ran |
| `t_logger.gd` | `errors=1 ... type=2` after a null call, `errors=2` after `push_error` |
| `t_hang.gd` (error in `_init`) under `perl -e 'alarm 15'` | exit 142 |
| `t_io.gd` | `rename_absolute` over an existing file: `OK`, content `NEW`. Default stringify `0.333333333333333` not equal on parse. Full precision equal. `2^53+1` came back `...992`. RNG state as a number came back wrong, as a string right. RNG resume from a saved state gave identical next 3 values. Notification constants 2015, 2014, 2017, 1006 |
| `t_rename2.gd` | `DirAccess.open("user://saves").rename()` over an existing file: `OK`, content replaced (relative and `user://` forms) |
| `t_restringify.gd` | `{"arr":[1,2.5],...,"version":1}` becomes `{"arr":[1.0,2.5],...,"version":1.0}`, `identical=false` |
| `t_perf.gd` (twice) | 20,160 steps of 60 s in 22.1 and 22.4 ms. 4,032 steps of 300 s in 4.6 and 4.4 ms |
| `t_settings.gd`, `t_api.gd`, `t_ui.gd` | Setting names and defaults cited above. `get_current_rendering_method` present. `Engine.max_fps` settable. Typed `Dictionary[StringName, float]` works. `Control.accessibility_*` present |
| `t_silent.gd` (wave B), with a counting `Logger` | `JSON.parse_string("{not json")`: 1 logged error. `JSON.new().parse()`: `Parse error`, 0 logged. `FileAccess.open` and `file_exists` on a missing file: 0 logged. Typed `var x: float = "high"`: 1 logged script error. Invalid UTF-8 via `get_string_from_utf8`: 0 logged, string mangled |
| `t_float.gd` (wave B) | 100,000 doubles, `pow(10, randf_range(-6, 3))`, seed 42. Wrong after a round trip: JSON full precision 33,968; `num_scientific` through JSON 33,968; `num_scientific` plus `to_float()` 33,968; hex of `encode_double` bytes 0 |
| `t_hex.gd` (wave B) | 0.25 is `000000000000d03f`, 1/3 is `555555555555d53f`, 0.18 is `0ad7a3703d0ac73f`, 150.0 is `0000000000c06240`. All decode back equal |
| `t_bytes.gd` (wave B) | `HashingContext` SHA-256 over the payload bytes read back equals `sha256_text()` of the written string. `get_file_as_bytes` on a missing file: size 0, nothing logged |
| `assets/probe.gltf` import + `t_gltf.gd` | Node `extras` became `get_meta("extras")` Dictionaries with the authored values |
| Phase 6, `scratchpad/notif/` (`run.gd`, `probe.gd`): a probe node nested under a `Node3D`, `SceneTree.notification()` sent four times | `nested node got: [2015, 2014, 2017, 2016] expected [2015, 2014, 2017, 2016]`: `APPLICATION_PAUSED`, `RESUMED`, `FOCUS_OUT` and `FOCUS_IN` reach a nested node (ADR-018) |
| Phase 6, `scratchpad/zoom/run.gd`: a `Camera3D` in a 390x844 `SubViewport`, yaw -12°, pitch 15°, distance 0.58 m; perspective (FOV 33.4°) and frustum (size 0.004, offset (0, -0.0011)); zoom 1.3×, 1.7×, 2.2×, 3× toward a point with T′ = P + (T − P) × d′/d | The point's `unproject_position()` moved at most `0.00017059844686` px; camera to point 0.416 m down to 0.180 m (ADR-016) |
| 6B exit, `scratchpad/rayprobe/run.gd` (2026-12-06): a `PROJECTION_FRUSTUM` `Camera3D` in a 390x844 `SubViewport` (near 0.01 m, size for FOV 33.4°), `frustum_offset = (0, -shift × size)` for shift 0, 0.041 and -0.060; four screen points; each ray's point 0.5 m out, projected back with `unproject_position()`. Run from `_process` on the second frame, because in `_initialize` the camera isn't in the tree yet (every call logged "Camera is not inside scene") | `project_ray_origin()` plus `project_ray_normal()`: worst 0.00, 34.60 and 50.64 px off (shift × 844 = 0.0, 34.6 and 50.6). Camera origin plus the `get_camera_projection().inverse()` ray: worst 0.00009, 0.00007 and 0.00005 px. `4.7.2-stable (official)` (ADR-019) |
| 6D, `scratchpad/sim13b/` (2026-12-18): `git archive 659efcc tools/sim-reference tests/golden/reference_traces`, then `python3 -I tools/sim-reference/sim.py vectors` and `trace out` | `== Checks: 1851 run, 0 failed`, exit 0. `wrote 31 traces, 4619 rows`. `diff -rq out tests/golden/reference_traces` (at b02bf22): only T27 to T31 new and `manifest.json` differing, so T01 to T26 are byte-identical |
| 6D, `scratchpad/sim13c/`: `git archive 3d2ad3e tools/sim-reference tests/golden/reference_traces`, then `vectors` and `trace out` | `== Checks: 1872 run, 0 failed`, exit 0. `wrote 31 traces, 4619 rows`. `diff -rq` against `sim13b/out`: only `manifest.json` (`dry_ramp` 0.1), so T01 to T31 are unchanged by the crumb fix. Against 3d2ad3e's goldens: only `manifest.json` |

Source reads (`gh api repos/godotengine/godot/contents/<path>?ref=4.7.2-stable`): `core/io/dir_access.cpp` (`rename_absolute`, `create_for_path`), `drivers/unix/dir_access_unix.cpp` (`::rename`), `drivers/unix/file_access_unix.cpp` (no fsync, backup save), `drivers/unix/os_unix.cpp` and `drivers/apple_embedded/os_apple_embedded.*` (iOS uses the Unix drivers), `platform/android/os_android.cpp` (`ACCESS_USERDATA` is `DirAccessUnix`, `ACCESS_FILESYSTEM` is `DirAccessJAndroid`), and the Android Java files `FilesystemDirectoryAccess.kt`, `FileAccessHandler.kt`, `DataAccess.kt` and `FileData.kt` (`File.renameTo`). 6D (2026-12-18): `drivers/metal/rendering_device_driver_metal.cpp` (`timestamp_query_pool_get_results()` zeroes its buffer, line 2342) and `drivers/apple_embedded/os_apple_embedded.mm` (`iterate()` calls `Main::iteration()` and never `add_frame_delay`, line 221).

### Phase 8 design round (2026-12-22, `arch-p8-design`)

Scratch project `/private/tmp/claude-502/.../scratchpad/p8probe/` (just a `project.godot`), Godot 4.7.2 headless, Apple M4. Every timing is a Mac estimate.

| Probe | What it showed |
|---|---|
| `probe.gd`: `ClassDB.class_get_method_list()` on `DisplayServer`, `OS`, `Engine`, `Window`, `SubViewport`, `Viewport`, `Image`, `TextServer`, filtered for share, font, text, access, content size and scale | No share method anywhere. No system font-scale or content-size method. `DisplayServer` has `accessibility_should_increase_contrast`, `_reduce_animation`, `_reduce_transparency` and `_screen_reader_active`, but nothing for text size |
| `unzip -p ios.zip libgodot.ios.release.xcframework/ios-arm64/libgodot.a \| strings`, grepped for `ContentSizeCategory`, `UIFontMetrics`, `preferredFont`, `ActivityView`, `ReduceMotion` | No match for any of them (a string search of the shipped 4.7.2 template, not a device run). Control strings such as `UIApplication` selectors are present, so the search works |
| `probe2.gd` | `OS.get_cache_dir()` exists (`/Users/dev/Library/Caches` on the Mac). `Image.save_png_to_buffer`, `save_jpg` and `save_webp` exist |
| `enc.gd`: a 1080 x 1350 RGB8 image (FastNoiseLite plus grain), 2 runs | PNG 154.4 and 161.8 ms, 1,038 KiB. JPEG at 0.9: 8.2 and 6.9 ms, 345 KiB. WebP lossy at 0.9: 96.8 and 96.5 ms, 439 KiB. PNG through `WorkerThreadPool.add_task`: 155.8 and 154.7 ms, with posting under 0.1 ms on the calling thread |
| Read `third_party/godot-notification-scheduler/ios/src/notification_scheduler_plugin.mm` and `nsp_service.mm` (v6.0) | `interval` of 60 s or more takes `schedule_repeating_sequence(data, 64)`: 64 one-shot `UNCalendarNotificationTrigger`s with `repeats:NO`. At `initialize()` it reschedules a repeating set when sequence 63 isn't pending. `cancel()` removes every `<id>_` sequence. `notification_opened` is emitted with the id, and taps during load are queued (`_process_queued_notifications`) |
| Read `src/sim/sim.gd` | A feed sets `peak_rise = 1.0` (line 231), and each step sets `peak_rise = maxf(old_peak_rise, rise)` (line 175). That's the basis of ADR-025's derived `jar_g` |
| `grep` in `src/ui` | 10 `Color(` or hex literals outside `src/ui/theme/`. `UiPalette` has 16 `Color(` values. 26 files under `src/`, `tests/` and `tools/` (besides `type_scale.gd`) reference `text_scale`, `TEXT_SCALES` or `TypeScale.` |

### Phase 8 wave 0 (2026-12-22, `arch-p8-w0`)

Scratch project `/private/tmp/claude-502/.../scratchpad/p8w0_exclude/proj/` (a `project.godot`, `main.tscn`, `main.gd`, `dev/dev_thing.gd` with `class_name DevThing`, and a macOS `export_presets.cfg` with `exclude_filter="dev/*"`). Godot 4.7.2 headless, Apple M4.

| Probe | What it showed |
|---|---|
| `--import`, then `--export-pack mac out_excl.pck`, with `main.gd` naming `DevThing` inside `if OS.is_debug_build():` | Import and export exit 0. `strings out_excl.pck \| grep -c dev_thing`: 0, so the file was excluded |
| `Godot --headless --main-pack out_excl.pck` (the editor binary, a debug build) | `SCRIPT ERROR: Parse Error: Identifier "DevThing" not declared in the current scope.` at `res://main.gd:6`, then `Failed to load script "res://main.gd" with error "Parse error"`. The scene never ran (ADR-029) |
| The same, with `main.gd` loading `res://dev/dev_thing.gd` by path behind `ResourceLoader.exists()` | From the excluded pack: `BOOT main ready, debug=true`, `BOOT OK`, exit 0. From source: `DEVTHING ready` as well |
| `strings` of the 4.7.2 editor binary, grepped for `NSPhotoLibrary` and `photolibrary_usage` | Only `NSPhotoLibraryUsageDescription` with `privacy/photolibrary_usage_description` (and `_localized`). No `NSPhotoLibraryAddUsageDescription`, so the add-only key must come from our `.gdip` (ADR-021) |
| `wc -c` over `src/**/dev/*` `.gd` and `.tscn` | 111,082 bytes |
| Read `assets/3d/classic_jar_fill_table.json` (merged at 08f976d) | 146 `heights_m`, the first 0.0 and the last 0.162; `step_ml` 5.0, `brim_ml` 723.4, `brim_snap_ml` 723.0, `inner_floor_y_m` 0.008 |
| `grep` in `src/` | `DevOverlay` named in `src/main/main.gd`, `DeviceProbe` in `src/view/world.gd`, `DevFlags` in `src/core/game_session.gd`. `src/view/hand_feed_view.gd` keeps a single `_stream_kind`, so one stream at a time. `WorldView.prop_rect(id)` already reaches the counter UI as a `Callable` (`ui_root.gd`), so the bag name tags need no new signal |

### Phase 8 wave 1 docs pass (2026-12-22, `arch-p8-w1`)

Worktree at `phase-8-share-refresh` 0b50be0, Godot 4.7.2 headless, Apple M4. Timings are Mac estimates.

| Probe | What it showed |
|---|---|
| `tests/run.sh -- --filter=phase8` | `RUN: PASS (godot 37 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)`. It includes `test_hooch_m_follows_arts_two_fixes` (11 checks), `test_rose_over_top_fires_once_between_actions`, `test_rose_over_top_has_no_journal_line_at_admission`, `test_share_card_is_null_when_there_is_nothing_to_share` (it checks `is_feeding()`) and `test_share_card_stage_keys_come_from_a_table` |
| `git archive sci-p8-w1 tools/sim-reference tests/golden/reference_traces` into a scratch folder, then `python3 -I tools/sim-reference/sim.py vectors` | Exit 0 in 34.9 s. `== Checks: 2058 run, 0 failed`. `V39 sweep: 693 cases, 334 return -1; their full runs take 961920 steps, 19220 with the exit. Largest Phi rise in a step 0.0e+00, largest rise above an earlier M 0.0e+00` (ADR-028) |
| Read `src/core/game_session.gd` at 12526fc | `share_card()` returns null on `is_feeding()`, which returns `_feed_cap`. `_open_draft` is set to null only at a feed's commit in `apply()` (line 824) and in `shutdown()` (line 717), not in `erase_all_data()`. `apply()` refuses a retired discard on `is_first_run() or is_feeding()`. `_spill_entry()` reads `Sim.overflow_g(before)` |
| Read `src/sim/visual_mapper.gd` and `src/sim/events/rules/rule_rose_over_top.gd` at 073e2e3 | `hooch_m_of()` is `min(max(m, 0.0008 * smoothstep(0.05, 0.1, hooch_depth)), 0.025)` with the inner `max(v - hooch_ml, 0)`. `RuleRoseOverTop` has no `shows_danger` guard (ADR-025) |
| Read `src/core/share_card_data.gd` and `share_nudge_plan.gd` | The 16 fields in data-models §11.2, `ROUND_DAYS`, `STAGE_KEYS` with `seasoned` to `CARD_STAGE_MATURE`, and `ShareNudgePlan.variant`'s comment already naming `round_day` |

### Phase 8 closing docs pass (2026-12-23, `arch-p8-docs`)

Worktree at `phase-8-share-refresh` f05dfdf (the gate at 1354 passed, per the brief; I didn't rerun it). Apple M4. Timings are Mac estimates.

| Probe | What it showed |
|---|---|
| `tools/build/build_sourdough_ios.sh --check` | About 5 s, exit 0. "Check: SourdoughIOS.debug.xcframework identical to the committed one" and the same for release. ObjC classes used: `NSArray NSFileManager NSString NSThread NSURL UIActivityViewController UIApplication UIWindowScene` (ADR-021) |
| `grep -rnE "WKWebView\|SFSafariViewController\|ASWebAuthenticationSession\|WithContentsOfURL\|openURL" native third_party ios`, binaries left out | One hit: `third_party/godot-notification-scheduler/ios/src/notification_scheduler_plugin.mm:504`, `openURL:` with the iOS Settings URL (lines 495 to 504). QA then built the five names, Swift's `URLSession` and one allow entry on `qa-p8-w3b`, and reported "RESULT: 6 passed, 0 failed, 0 skipped" (QA's run, not mine) |
| For each `class_name` under `src/view` and `src/ui`, `grep -rnw` in `src/core` and `src/sim`, then strip `#` comments | Only `src/core/dev/dev_overlay.gd:184: var ab: String = QualityTier.dev_line()` (ADR-030) |
| Read `src/core/notifier.gd`, `share_nudge_plan.gd`, `share_nudge_prefs.gd`, `src/sim/forward_run.gd` | `share_gate()`'s 6 reasons, `plan_share()`'s 5 per-candidate reasons and `no_candidate`, the `candidates` argument, `ShareNudgePlan.day`, `ForwardRun.HORIZON_S` 48 h and `steps` (architecture §18.3, data-models §11.3) |
| Read `src/core/game_session.gd` | `_update_share_nudge()` and `share_timing_text()`; `request_share_permission()` never sets `_asking_for_intent`; `share_card()`'s `best_rise = maxf(_history.best_rise, _starter.rise)`; `start_over_row()`; `_on_native_notification_opened()` buffers until booted, in front and with no job |
| Read `src/core/device_native_bridge_backend.gd`, `src/ui/ui_root.gd`, `src/ui/sheets/settings_sheet.gd` | The test pool reads as the warning; foreground delivery counts as opened; `share_offer_due()` and the offer's buttons; the denied toggle off, disabled, with `NOTIF_PERM_DENIED_NOTE` |
| Read `src/sim/visual_params.gd`, `visual_mapper.gd`, `src/view/visual_easer.gd`, `world.gd`, `jar_view.gd`, `orbit_camera.gd`, `pour_streams.gd`, `hand_feed_view.gd`, `shaders/smear.gdshader`, `pour_flour.gdshader`, `starter.gdshader` | `PENDING_FIELDS` empty; `spill_dry`, `side_density`, `side_size`; `SPILL_FIELDS` and `_snap_spill()`; `BUBBLE_SPOT_DEG` 175 and `BUBBLE_TURN_S` 0.9; `close_depth_for()` = `smoothstep(1.1, 1.5, zoom)`; `mold_blocked()` and the peek; `aim()`; `FILL_BASE * tint`; the smear's `mix(tint, DRIED, spill_dry)`; `TAP_SIDE` |
| Read the coordinator's `w3cold/` logs and gate lines | The pipeline table in ADR-031 |
| `python3 -I tools/i18n/check_copy.py .` after these edits | Exit 0, last line "OK: lengths, line wraps, keys, em dashes, banned words, QA lint lists, Phase 8 lints, coverage, variant rule, pending CSVs, OS strings". `grep -c` finds 0 em dashes in the three docs |
