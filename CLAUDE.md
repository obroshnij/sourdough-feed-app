# Sourdough

A cozy 3D virtual pet for iOS and Android. The player keeps a living sourdough starter happy in a glass jar. Godot 4.7.2, statically typed GDScript, Blender 5.3 assets exported as GLB. Fully offline, no backend.

> **The workspace `CLAUDE.md` one folder up (`/Users/dev/dev/sourdough-app/CLAUDE.md`) and `AGENTS.md` describe Kultura, a different app.** None of their rules, stack, commands or file paths apply to this repo. Ignore them here.

## Where things are

| Start here | What |
|---|---|
| [`docs/vision.md`](docs/vision.md) | Pillars, scope, canonical ids (states, actions, flours), file ownership, team process. Read before anything else. |
| [`docs/decisions.md`](docs/decisions.md) | Every product and technical decision, with status. |
| [`production/board.md`](production/board.md) | Who is doing what right now. |
| `.claude/agents/` | The studio's specialist agents and the shared team contract. |

**Status:** Phases 2 to 5 are merged into `main` (Phase 5, iOS validation, in PR #4). Phase 6, hands-on starter care (D-085), is merged into `main` (PR #5). Its milestones:
- **6A "Always know" (done, gated at 2534963, approved on the iPhone):** an always-visible line with the jar's temperature, the starter's age and its weight (D-086), and the feed sheet asks how much to feed instead of "When will you check next?" (D-087)
- **6B "Hold the jar" (done, gated at 7782299, approved on the iPhone):** a double tap lifts the jar to turn it and pinch-zoom up to 3×, a double tap puts it back, and the screw lid twists off and on by hand, each with a button alternative (D-088, D-089, D-099 to D-106)
- **6C "Feed by hand" (code complete, gated at ed4b4df; the user's check on 2026-12-18 sent its flow back, D-115):** measure, add and mix the feed yourself, with a one-tap assist on every step (D-088, D-107 to D-114). Layout checks run on the SE 3 and the 17 Pro Max only, and no new accessibility work (D-109)
- **6D "Free feeding" (done, D-115 to D-125; the Mac exit gate passed at 38f2018, and the feed runs at 120 fps on the iPhone, checked at 87963b3):** no amounts to pick, any order and any proportion, mixed flours, only physical limits, and the controls hide while you work by hand. Replaces 6C's guided flow

**Phase 7, polish and fixes (D-125, D-126),** is merged into `main` (PR #6, and wave 1 with PR #7): no new features, only QA's backlog and one iPhone session. Wave 1, the Mac fixes, is done (D-129): the forecast moved off the feed's commit frame, the gate runs in about 5 minutes, and the release export check is in. Wave 2, the iPhone session with the user, is next. See [`docs/roadmap.md`](docs/roadmap.md) Phase 7.

**Phase 8, share and refresh (D-128),** is merged into `main` (PR #7). It covers the user's list of 2026-12-22: a share card and daily reminder, pouring to the brim, pour streams, container labels, a full UI rework in direction B "Cobalt Morning", a free 360° turn, close-up bubbles, the system text size and start over. Waves 0 to 3 are done (D-130 to D-135): T1's contracts, the Phase 8 copy, palette B on the UI, pours to the brim, the reminder plan, the iOS share plugin, the free 360° turn, the jar picture for the card, the art assets and QA's lints. Wave 2 added start over, the spill and its forecast, pour streams, container labels, close-up bubbles, B's type, buttons and dock with a Share button, the share preview and card, the reminder settings and the system text size. Wave 3 added the status strip and info chips, Share wired with start over and the offer card, the reminder toggle that shows its true state, and the docs pass. The Mac exit pass is done (D-135), and so is the iPhone session (D-136): the feed runs at 120 fps on the phone, and some rows weren't tested there. The slow first launch it found (8.6 s) is down to 3.7 s with an empty cache, which the user accepted (D-137, D-138). See [`docs/roadmap.md`](docs/roadmap.md) Phase 8.

**Phase 9, release (D-139),** is on branch `phase-9-release`, started from Phase 8's tip. No new features. **Version 1.0.0 (build 1) was submitted to App Review on 2026-12-26 (D-148)** and waits for Apple. The release is manual: the user presses the button after approval. This build has not run on a phone. Nothing is uploaded, submitted or published without the user's yes. Steps and open checks: [`production/release-checklist.md`](production/release-checklist.md). See [`docs/roadmap.md`](docs/roadmap.md) Phase 9.

iOS comes first (D-054), with no screen-reader work (D-055), and device builds run on the user's iPhone 13 Pro (D-058). Start with [`docs/mvp-scope.md`](docs/mvp-scope.md), [`docs/roadmap.md`](docs/roadmap.md) and [`production/board.md`](production/board.md).

## Toolchain (verified 2026-11-26)

| Tool | Path | Version |
|---|---|---|
| Godot | `/Applications/Godot.app/Contents/MacOS/Godot` | 4.7.2.stable.official.ed1daf0bf |
| Blender | `/Applications/Blender.app/Contents/MacOS/Blender` | 5.3.0 |
| Xcode | `/Applications/Xcode.app` | 27.2, iPhone 17 Pro simulators |
| Metal Toolchain | Xcode component (`xcodebuild -downloadComponent MetalToolchain`) | 27B47, installed 2026-12-05. The shader baker needs it (D-084) |
| JDK | `/Applications/Android Studio.app/Contents/jbr/Contents/Home` | OpenJDK 21.0.10 |
| Android SDK | `~/Library/Android/sdk` | Missing platform 36, build-tools 36.1.0 and the NDK. Deferred to the Android phase (D-054) |
| Godot 4.7.2 source | `~/dev/godot-4.7.2-src/download/godot-4.7.2-stable.tar.xz` (outside the repo) | 47,744,300 bytes from the official 4.7.2-stable release, SHA-256 and SHA-512 checked 2026-12-22. For the `SourdoughIOS` plugin's headers only (D-128) |
| ffmpeg | `/opt/homebrew/bin/ffmpeg` | 9.0.2. Optional since D-082 (OD-55): the sound set is WAV only, so neither the audio lint nor the build needs it |

Godot 4.7.2 export templates are installed in `~/Library/Application Support/Godot/export_templates/4.7.2.stable/`, checksum-verified against the official SHA512-SUMS (2026-11-26). The physical test phone is the user's iPhone 13 Pro (D-058), built and installed with `tools/build/export_ios_device.sh --run`. Numbers from it are labeled "iPhone 13 Pro (device)". Numbers from the Mac or simulators are estimates and must be labeled that way.

## Verified commands

Only commands that have actually been run go here.

```bash
/Applications/Godot.app/Contents/MacOS/Godot --version      # 4.7.2.stable.official.ed1daf0bf
/Applications/Blender.app/Contents/MacOS/Blender --version  # Blender 5.3.0

# Reference simulation: checks test vectors V1 to V37 against the spec (about 13 s)
python3 -I tools/sim-reference/sim.py vectors   # ends "Checks: 2058 run, 0 failed" (V1 to V39, about 36 s), exit 0; exit 1 on any miss (spec v1.4)
python3 -I tools/sim-reference/sim.py trace OUTDIR   # "wrote 31 traces, 4619 rows"; diff -rq OUTDIR tests/golden/reference_traces: all 31 traces and manifest.json identical (6D, D-119)

# Full test gate: imports first, runs every Godot test plus 7 lints; --strict fails on any skip (D-041).
# If Godot's first import crashes (an engine bug, test-plan §1), run.sh retries once and the RUN line says
# "import retried after signal N". Any phase-exit report must quote that note. A second crash fails the run.
# Without --filter it runs tests/perf/ alone, then the rest in 4 Godot processes at once, each with its own user://
# (OD-57; RUN_SHARDS=1 runs one process as before). The run is killed after 1200 s. PERF-03 is a Mac estimate with a
# 250 ms budget; under heavy load it can miss, so rerun the perf tests alone before calling it a regression:
# tests/run.sh -- --filter=perf
tests/run.sh --strict   # "RUN: PASS (godot 1371 passed, 0 failed, 0 skipped; lints 7 passed ...)" and "SHARDS: ... in 277 s wall" (a9ec0af, 2026-12-26)

# Layout matrix (D-109, D-128: the SE 3 and the 17 Pro Max at 100%, the SE 3 at 150%; other sizes by --devices= and --texts=). Windowed.
tools/qa/layout_matrix.sh   # "RESULT: PASS (27 views, 0 failed, 0 crashed) Mac estimate" (SE 3 and 17 Pro Max at 100%, SE 3 at 150%, D-128) and a TAPS line with 0 opened nothing

# 6D feed checks on the Mac (windowed, never two Godot windows at once). Frame times here are estimates; the iPhone is the real gate (OD-65).
tools/qa/perf_6d_mac.sh        # "PERF_6D_RESULT PASS all modes (Mac estimate)" at the 6D exit. Since D-135 it logs a PERF_6D_LOAD line per run;
                               # a busy Mac gives NOISY (exit 3), never a PASS. At the Phase 8 exit all 14 runs were busy, so the iPhone decided
tools/qa/crumb_look_check.sh   # "CRUMB_LOOK_RESULT PASS (Mac estimate)", about 40 s; PORT 0.00 V points against art's prototype (6D exit)

# Copy checker (docs plus pending CSVs) and the catalog build
python3 -I tools/i18n/check_copy.py .              # 877 strings since the text-size keys retired (D-135), "OK: ... pending CSVs, OS strings", exit 0
python3 -I tools/i18n/build_catalog.py . --check   # "OK, up to date. src/i18n/en.csv: 877 strings", exit 0 (drop --check to rebuild en.csv)

# Run the game windowed (desktop, 390x844 pt; F3 toggles the dev overlay).
# Import first after any pull or fresh clone: class_name types only resolve after an import,
# and a stale .godot/ cache gives "Identifier not declared" parse errors.
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import
/Applications/Godot.app/Contents/MacOS/Godot --path . res://src/main/main.tscn   # Metal, Forward Mobile, 0 errors

# Builds (see tools/build/README.md): Android debug APK on a running emulator; iOS simulator is boot-check only
tools/build/export_android_debug.sh --run   # Android phase (D-054)
tools/build/export_ios_sim.sh --run          # boot check only; crashes in the GLES3 canvas renderer since Phase 3

# iPhone build, install and launch (D-058; signing from the keychain or tools/build/local.env, never committed).
# Phone unlocked and connected. "renderer: Metal 4.0 - Forward Mobile ... Apple A15 GPU", 0 script errors (2026-12-05).
# The default preset bakes shaders (D-084): a windowed export of about 70 s and a PCK of about 41,800 KiB (a9ec0af, D-137). The 3 "en.csv" ERROR
# lines in that export are harmless. PRESET="iOS (no shader baker)" is the headless fallback. With 2 iPhones paired,
# set IOS_DEVICE or the script exits 2. Build logs in build/logs/ are not masked: never commit or share them.
tools/build/export_ios_device.sh --run
tools/build/export_ios_device.sh --launch-only   # relaunch the installed build and read the probe lines
tools/build/export_ios_device.sh --verify        # unsigned build only, proves export and compile
# The App Store build (Phase 9). Each upload needs a new --build number. Uploading needs the user's yes. The archive goes up with
# xcodebuild -exportArchive and an options plist (method app-store-connect, destination upload), kept outside the repo.
tools/build/export_ios_device.sh --release --archive --build=1   # "RELEASE_CHECK archive PASS", build/Sourdough-1.0.0-1.xcarchive (2391c9d)
python3 -I tools/build/check_release.py          # "RELEASE_CHECK quick PASS"
# Never pass --remove-existing-content to devicectl: it empties the app's whole data container, real save included (D-138).
# After a new shader or a new stock material in code, list it for the shader baker, or the phone compiles it on first use (D-137).
# Every baked export runs check_shader_bake.py by itself: "SHADER_BAKE_PCK PASS: 31 3D shaders in the iPhone's group ..."
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tools/build/shader_bake.gd -- --check   # "SHADER_BAKE PASS 29 materials ..."; -- --write updates the list
tools/build/build_sourdough_ios.sh --check        # rebuilds the SourdoughIOS plugin from ~/dev/godot-4.7.2-src headers; "identical to the committed one" for both (about 4 s)

# Jar GLB contract and triangle budgets: "PASS: contract nodes ..." and exit 0
python3 -I art/blender/scripts/verify_glb.py assets/3d/jar_v0.glb

# Rebuild the jar .blend, GLB and preview renders (about 100 s, plus about 20 s for the 3 brim shots; -- --p8-only renders
# just those, -- --no-p8 skips them; run by art-director). The jar verify ends "... brim nodes hidden, extras, liner v, band park"
/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_jar.py

# Kitchen wall contract (D-049): "PASS: kitchen wall node ..." and exit 0
python3 -I art/blender/scripts/verify_glb.py assets/3d/kitchen_wall.glb

# Places set (D-059, art §19): "PASS ..." and exit 0. Rebuild with build_places.py (about 80 s, run by art-director;
# ends with 0 blocked rays and 0 wall misses). Flour reference renders: render_flour_reference.py
python3 -I art/blender/scripts/verify_glb.py assets/3d/places.glb
/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_places.py
/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_flour_reference.py

# 6C kitchen props (art §24.4, D-112): "PASS: props nodes ..." and exit 0. Rebuild with build_props.py
# (about 90 s with previews, 0.8 s with -- --no-preview; run by art-director; ends "PASS: props 2594 tris ...")
python3 -I art/blender/scripts/verify_glb.py assets/3d/kitchen_props.glb   # "... feed set under 19k with the labels and a stream (D-131); 5 hidden labels, 543 tris"
/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_props.py

# Rebuild the kitchen wall GLB, day and night textures and check sheet (about 60 s, run by art-director).
# Ends with a ray coverage check over the whole orbit: 0 misses within the limits.
/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/bake_kitchen_wall.py
```

## Hard rules

1. **The simulation is pure.** `src/sim/` never touches Nodes, scenes or engine singletons (`Time`, `OS`, global `randi()`). Time arrives as arguments, randomness from a seeded `RandomNumberGenerator` passed in. Same inputs, same outputs.
2. **The jar never shows what the sim didn't produce.** Visuals come from `VisualMapper.from_state()`. Smell and inspection text come from the state, never from an unrelated random pick.
3. **Every player-facing string goes through `tr()`** with a key in `src/i18n/`. No literal text in scenes or scripts. The one exception: license texts are shown word for word from the shipped license files (D-074).
4. **Static typing everywhere.** Untyped declarations are errors.
5. **Never present potentially unsafe starter as safe.** Fuzzy growth of any color, or pink, orange or red streaks, means discard. See `docs/sourdough-science.md`.
6. **Offline only.** No network calls, accounts or analytics.
7. **Status is never shown by color alone.** Always an icon and a word too.
8. **Write only the files you own** (ownership map in `docs/vision.md`). Ask the owner to change anything else.
9. **Don't claim it works without running it.** Say what you ran and what you saw.
10. **Public repo.** No secrets, signing keys, keystores, provisioning profiles or personal data, ever.
11. **Writing style** for docs, comments and copy: plain language, American spelling, no em dashes.

## Git

- `main` holds the reviewed state. Each phase works on its own branch (`phase-1-design`, then `phase-2-foundation`, and so on), pushed to `origin`.
- Committing and pushing is approved. Merging a phase branch waits for the user's review.
- Commit `.import` and `.uid` files. Ignore only `.godot/`.
