# Production board

Owner: director (the only writer). Teammates report by message. Last updated 2026-12-26.

## Phase 9: release (branch `phase-9-release`, D-139)

Plan in `roadmap.md` Phase 9.

| Step | Owner | Status |
|---|---|---|
| PR #7, Phase 8 into `main` | the user | merged 2026-12-26 |
| Wave 1: the release build, version 1.0.0, no dev tools inside, the plugin's boot line | `t1-p9` | done, merged (286d80e, 2827b03): the release build, the archive and the store id. Build 1 is signed, uploaded and processed |
| Wave 1: the first-Share freeze, log lines for the held jar and the feed's draw calls | `t2-p9` | done, merged (bdfb7db, 1f3db4b): the first Share, the Warmth row, the share card's stats and the Privacy page's help line |
| Wave 1: the listing, the age-rating answers, the privacy and support pages | `narr-p9`, `sci-p9` | done, merged (1a68097, 6d9a4d5, 32c037c). Follow-ups after 1.0.0: the comment in `notifier.gd` and EC-28 still say the fridge never reaches a warning, and it can within 2 to 9 days if the jar was unfed for about 4 days first |
| Started early at the user's request: 7 App Store screenshots (1320 x 2868) and one app preview video (886 x 1920, 22 to 28 s), all from the real game | `art-p9`, captions `narr-p9` | done, merged (1c4f843), in App Store Connect |
| Wave 2: the [release checklist](release-checklist.md), the phone session on the release build. No full gate (D-144) | director, the user | done, except the phone session, which the user skipped (D-148) |
| Wave 3: signing, submission. The store page is filled in (D-148) | the user, director | submitted 2026-12-26, waiting for Apple's review. Then the user releases it |

## Phase 8: share and refresh (branch `phase-8-share-refresh`, D-128)

The user's list of 2026-12-22, planned in `roadmap.md` Phase 8: the share card and daily reminder, pouring to the brim with a real spill, pour streams, container labels, the UI rework in direction B, the free turn, close-up bubbles, the system text size and start over. The branch starts from `phase-7-polish` at 926a553, so Phase 7's fixes are in it. The user approved it on 2026-12-22 ("Start Phase 8"). Tracks that don't need T1's contracts start in wave 0 with it, and still merge in the plan's order. For Phase 8, T1 also owns `src/sim/events/rules/**` and `tests/unit/sim/rules/**`, because there is no T4. After each merge, the director removes the agent's worktree if it is clean and fully merged.

| Step | Owner | Status |
|---|---|---|
| Godot 4.7.2 source for the plugin's headers (47,744,300 bytes, SHA-256 and SHA-512 match the release) | director | done, kept outside the repo |
| Wave 0: contracts (Bus signals, settings fields, `ShareCardData`, `NativeBridge` stand-in, `BRIM_G` and `jar_g`, `surface_m` and `spill_g`, the discard cause). Also D-129's follow-up: settle a waiting reference before a catch-up job copies the history | `t1-p8` | done, merged at 0b50be0 (12526fc), milestone `p8_contracts`. Gate 1167 passed (D-130) |
| Wave 0 docs: OffFrameWork, the identity-checked settle and the 4-frame save wait, the `FeedPreview` wait hook's layering, the dev scenes in the release pack (D-129) | `arch-p8w` | done, merged at c503a5e (cb80fd2): ADR-028 and ADR-029, the 15 cross-doc rulings (D-130) |
| Started early with wave 0: V33 and V38 in `sim.py`, the traces unchanged, and the crumb's early-exit proposal (D-129) | `sci-p8w` | done on `sci-p8-w1` (32a896c): spec v1.4, V38, V39 early exit, vectors 2058 run, 0 failed, traces identical. Held to merge with T1's wave 1 capacity move (D-130) |
| Started early with wave 0: the brim range, streams, labels, the five UI icons, the kitchen in B's colors, side mask v2 | `art-p8w` | done, merged at f6aae53 and 1f64b09: brim nodes hidden, mask v2, labels, icons, B wall, launch fill, smear rules, 19k feed budget (D-131) |
| Started early with wave 0: about 25 Phase 8 keys, `PRIVACY_BODY_3`, the photo permission line and its lint | `narr-p8` | done, merged at 62a0cfc, then the scientist's fixes at c87d5ed and the reminder catch-up at 838f76f: 881 strings (D-130) |
| Started early with wave 0: U0 tokens, U1 B's palette with a contrast test, QA's two sheet test speedups | `t3a-p8` | done, merged at 2d042e5: U0 roles, U1 palette B, contrast test (440 checks), sheet speedups (D-130) |
| Wave 0 docs passes: game design (§17, BT-35, §8), ux (§26, the toast and result card calls) | `gd-p8w`, `ux-p8w` | done, merged at f1d7e92 and 838f76f (D-130) |
| Wave 1: the brim (`JAR_CAPACITY_G` to `BRIM_G` with every reader), the scientist's branch, the §23.10 early exit, the real `plan_share` | `t1-p8` | done, merged at e950330 (7178a66), with the scientist's branch (D-132) |
| Wave 1: the `SourdoughIOS` plugin, the device bridge backend, the B launch color in `project.godot` and the storyboard | `t1-ios` | done, merged at 7673a57 (6dea312): unsigned build succeeds, rebuild check identical, nothing installed (D-131) |
| Wave 1: the free 360° turn, the jar root split, `ShareCapture` | `t2-p8` | done, merged at 0338f49 (102b06a): the turn with coast, `ShareCapture`, the brim body. Combined gate 1229 passed (D-132) |
| Wave 1: LINT-NET, LINT-COLOR, the perf modes, the SE 3 at 150% in the matrix, the test plan's Phase 8 section | `qa-p8` | done, merged at 0ef9993 (e1dc33d): LINT-NET, LINT-COLOR, A/B perf modes, 27-view matrix, test plan §3D (D-132) |
| Wave 1 docs: the nudge variant and skip, `hooch_m`, `is_feeding()` | `arch-p8w1` | done, merged at a924944 (ad564f3) |
| Wave 2: start over, the spill forecast line, the side bubble fields, the share folder, the nudge's debug fire time, then `surface_m` and `hooch_m` into the uniforms | `t1-p8` | done, merged at e8bfb45 (47d71f1) and 49dfc73 (3880d20: `text_scale` removed, the card's best rise, `request_share_permission()`) (D-134) |
| Wave 2: the spill and smear, pour streams, the 3D label words, close-up bubbles with `TAP_SIDE`, B's lights, QA's A/B switches, the mold framing near the brim | `t2-p8` | done, merged at 4dc4dd0 (6f439b6), gate 1326 passed. Perf FAIL under load is open: interleaved A/B in progress (D-134) |
| Wave 2: U2 type and U3 components, `LAUNCH_BG` in B | `t3a-p8w2` | done, merged at 023aab2 (c27054d); gate on the combined tree 1253 passed (D-133) |
| Wave 2: share preview and card, the reminder toggle and time, the text size row removed and the system size wired, bag name tags, the spill line, the journal's spill kind | `t3b-p8` | done, merged at cc73649 (c0df91f), gate 1295 passed (D-134) |
| Wave 2: the card rig (slab, lights, numbers), the cap pass at the brim, the mold framing with T2, the places in B | `art-p8w2` | done, merged at f649be1 (120e36d), gate 1253 passed (D-133) |
| Wave 2: LINT-MASS, the release flag check with `--share-nudge-in`, SAVE-22, the test plan for T1's wave 2 and the mold close-up | `qa-p8w2` | done, merged at 3374ed8 (97b5a1b) |
| Wave 3 started early: U4, the HUD with the Share button and B's dock | `t3a-p8w2` | done, merged at 02203f0 (a349dc0), gate 1265 passed |
| Wave 3: U5, the status strip above the dock and the info chips in the top tag (ux §26.3) | `t3a-p8w2` | done, merged at ef14a5b (1828e23) with QA's tests at 6ec4461, gate 1350 passed |
| Wave 3: Share wired, the offer card, the start-over flow, the share nudge tap, the permission ask, the card text clear of the jar | `t3b-p8` | done, merged at d5aa947, the pill at 1dd7ecb and the true-state toggle at 4d8aee5, gate 1360 passed |
| Wave 3: the last 4 fields into `UNIFORMS`, the F3 overlay line | `t1-p8` | done, merged with T2's at f05dfdf |
| Wave 3: the perf FAIL, an interleaved A/B against 49dfc73 and the first-pour material check | `t2-p8` | done: no regression (base fails as often), no first-use compile on Metal; spill timing merged at f05dfdf, gate 1354 passed (D-135) |
| Wave 3: the crumb PORT side rows rebaselined, the label word size, art docs | `art-p8w3` | done, merged at d5a6ff4, crumb check PASS |
| Wave 3: the docs pass (gd, sci, ux, arch, narrative; four text-size keys retired, 877 strings) | docs owners | done, merged by 30d2f5c, gate 1360 passed |
| Wave 3: QA's exit pass, the busy-Mac perf rule, the iPhone session list | `qa-p8w3` | done, merged at 73cc85e, gate 1362 passed; Mac perf NOISY, so the iPhone decides (D-135) |
| Before the iPhone session: QA-P8-13 (capture line label, T2) and QA-P8-14 (bag tag under the pour tag, T3b; also the pour tag and tooltip now leave again) | `t2-p8fix`, `t3b-p8fix` | done, merged at f175370 and d55fdd3, gate 1368 passed |
| Exit: the iPhone session with the user (test plan §6 MAN-P8, in QA's order) | the user, director | done 2026-12-26 on 90abb80, ended by the user with some rows not tested on the phone (D-136) |
| Before the merge: the first launch after an install takes 8.6 s, baked shaders miss on the phone (D-136, D-137) | `t1-p8bake` | shaders fixed, merged at 00ae125, gate 1371 passed. Phone, empty cache: 0 misses, 3.7 s, accepted by the user (D-138). Done |
| MAN-P8 results into the test plan | `qa-engineer` | done, 44b13e4 merged. 14 phone rows are open, listed in test plan §6 "Still open on the phone" |
| Follow-ups from the results: the 0.4 s freeze on the first Share of a launch; log lines for the held jar's frames, the feed's draw calls and the plugin's boot state (QA-P8-16); whether the 30 draw-call budget means 3D only (QA-P8-17) | T1, T2, architect | open, not blocking the merge |
| Wave 2: start over and text size (T1), spill, streams, bubbles and `TAP_SIDE` (T2), U2 and U3 (T3a), share preview and settings rows (T3b), about 25 keys and `PRIVACY_BODY_3` (narrative) | all tracks | after wave 1 |
| Wave 3: U4 HUD and share entry (T3a), start-over flow (T3b), full pass (QA) | T3a, T3b, `qa-engineer` | after wave 2 |
| Exit: full gate, vectors and traces, layout at 100% and the SE 3 at 150%, Mac perf, one iPhone session | director, QA, the user | after wave 3 |

## Phase 7: polish and fixes (branch `phase-7-polish`, D-125, D-126)

The user's pick after 6D: no new features. The plan is `roadmap.md` Phase 7: wave 1 fixes on the Mac, then one iPhone session with the user. The user approved it on 2026-12-22 ("start phase 7"). After each merge, the director removes the agent's worktree if it is clean and fully merged (its branch stays).

| Step | Owner | Status |
|---|---|---|
| Record the 6D device run (build 87963b3) in the test plan, open the commit-frame finding, and list every open item as the Phase 7 backlog | `qa-engineer` | done, merged at 873f45a on `phase-6-hands-on`: PERF-6D at 120, QA-P6-53 to 55 verified on the device, QA-P6-57 (commit frame, S3) and QA-P6-58 (S4) opened, OD-68, QA-P5-1 to 6 and 8 closed. 21 backlog items, none S0 to S2 |
| Phase 7 plan (D-126) | director | done, approved by the user 2026-12-22 |
| Wave 1: the commit frame (QA-P6-57, 58) | `t1-core`, `t2-smooth`, then `sourdough-scientist` | T2's half done, merged at 7c3676b: the cut copies the frame on the GPU, and a staged feed's commit frame is 17.0 ms on the Mac (was 46.9). `tap`, `begin cut` and `end cut` are on the `[feed]` line (D-127). T1's half done, merged at e625f5b: the feed reference and the preview forecast run on worker threads, the save waits at most 4 frames, and the main thread waited 0.0 ms in `perf_6d_mac.sh`. The scientist signed off: same numbers, vectors 1879 run, 0 failed (D-129) |
| Wave 1: gate time (OD-57), release export check (AC-35.5), baked-pack license lint, import crash, `layout_capture`, test-plan OD hygiene | `qa-engineer`, `t1-core` | done, merged at 4cf618c: the gate runs perf alone, then 4 shards, 1125 passed in 274 s wall (was 16 min). "RELEASE_FLAGS_RESULT: PASS" with every dev flag inert in a release build. The license lint reads the baked pack. 194 imports gave 0 crashes, so the import crash is closed as mitigated by D-066. `layout_capture` refuses headless runs |
| Wave 1: device timing lines, sheet right gap (D-080) | `t1-core`, `t3-ui` | done: T1's `[timing]` lines for the feed reference, the preview forecast, the save write and the notification forecast (e625f5b). The right gap was already 20 pt; T3 fixed the 1 pt short slide (770b527). Layout matrix PASS, `perf_6d_mac.sh` PASS all modes, crumb look PASS at 35144ce (D-129) |
| Wave 1: ux §18.1 and §22 to §25 match the build and D-107 to D-126 | `ux-designer` | done, merged at 46efac9. Open: what a tap on the scale does (D-121) and whether the 6 s "Do it for me" target was met, asked of T2 and T3 |
| Wave 1: consistency spoon review (art §24.8) | `art-director` | done, merged at 3570aca. Follow-ups: T2's polish P-1 to P-4 (strand material, bowl turn, one steel, lift cap), T1's `VisualParams.consistency` field so the strand follows the state (today a dry crumb lifts a glossy strand, against hard rule 2), the scientist's check of the §24.8.5 look table, and ux's call on a lower camera (P-5). Steel stays, refined (art's pick) |
| Wave 2: one iPhone session (normal feed at 120, crumb and its commit frame, EC-74, Low Power Mode, lift, turn and zoom at 120, the stir's feel, optional battery) | director and the user, QA reads | next. Also read the "main thread waited" line on a crumb (D-129) and judge the "Do it for me" time of about 8.4 s (D-127) |

## Phase 8 design round (the user's list of 2026-12-22)

The user asked for a daily share reminder and a share card, real pour streams, filling to the brim (not the rubber band), names or icons on the containers, a brighter full UI/UX rework picked from 2 or 3 mockup directions, turning the jar 360 degrees at any time, deeper bubbles, the system font size instead of the text-size setting, and a way to discard all and start over. Design only until the user picks a direction and approves the plan.

| Step | Owner | Status |
|---|---|---|
| UI/UX directions with mockups, share entry and flow, settings, start over, 360 gestures | `ux-designer` (ux-p7) | done, merged at 01ada6f: ux §26 and `docs/mockups/p8/` (15 PNGs, 3 cards). The user picked B |
| Pour streams, deeper bubbles, container labels or icons, the scene in each direction, share card render, the jar's brim volume | `art-director` (art-p8) | done, merged at 27c43a8: art §25, `art/previews/p8/`, the fill table `assets/3d/classic_jar_fill_table.json` |
| Share card stats and reminder rules, brim fill and overflow, start over | `game-designer` (gd-p8) | done, merged at 2023d07: game-design §12, mechanics §17, progression §9 |
| Share plugin and card render, daily reminder, system font size, capacity change, start over, 360 turning, perf budgets, how the rework lands | `tech-architect` (arch-p8) | done, merged at 89c4ffb: architecture §18, data-models §11, ADR-021 to ADR-027 |
| Brim overflow science and spec proposal, bubble reference, safe share stats, what a fresh start means | `sourdough-scientist` (sci-p8) | done, merged at f848b41: spec §23 (v1.4), science §14. Also signed off T1's Phase 7 forecast change (D-129) |
| Phase 8 plan, decisions and mockups for the user | director | done: `roadmap.md` Phase 8 and D-128, on branch `phase-8-share-refresh`. Waiting for the user's go-ahead |

## Phase 6: hands-on starter care (branch `phase-6-hands-on`, D-085)

The user's list after playing Phase 5 on the iPhone. iOS only, free provisioning. Milestones: **6A "Always know"** (built now), **6B "Hold the jar"** and **6C "Feed by hand"** (designed now, built after 6A). Same tracks as Phase 5 (architecture §14). Every agent works in its own worktree, on a branch rebased onto `origin/phase-6-hands-on`, and the director merges.

| Step | Owner | Status |
|---|---|---|
| 6A: the fixed feed amounts in grams that replace "When will you check next?" (D-087), the default and "Same as last time", and whether M.'s starter shows an older age (D-086). Then the 6B and 6C mechanics: hand feeding rules, leniency, assists, "feed like last time" | `game-designer` | done, merged (4bdba6b at 2dbbad8; D-090, D-093). Mechanics §13 hold the jar, §14 the screw lid, §15 feed by hand with bounds and BT-18 to BT-23. The 200 g cap is confirmed by art against the build (8366975): the tallest feed inside the bounds reaches about 103 mm, under the 125 mm liner top. Later (3508b20): "Last time" gets its own full-width row above the tiles (ux §24), and once any hooch is poured, Next finishes the pour-off, because the sim's hooch choice is all or nothing (director accepts). Open for ux and art: the 76 degree surface view can't see in below about 128 g, and 78 degrees clears down to 50 g |
| 6A: the info line (place, temperature, age, weight) and the feed sheet without the schedule question, plus B7. Then the 6B gestures (D-089: today's view stays, a double tap lifts the jar to turn and zoom, a double tap puts it back; unscrew; a one-handed zoom) and the 6C flow | `ux-designer` | done, merged (dfd1dd6 to 4cf011c and c8074e2, last at b94dfd9): §22 6A with T3's measured plate heights (SE at 150%: jar 381 pt, 57.1%), §23 hold the jar and the screw lid, §24 feed by hand, the 78 degree surface view from 6C. D-095 and D-096. Android 360 x 640 under the jar floor at 125% and 150% is for the Android phase |
| 6A copy: the info line, age wording, the amount tiles, B7, `FEED_FIT_TOO_COOL` and `_TOO_WARM`, `FEED_ROUTINE_HINT` removed. Then 6B and 6C copy | `narrative-designer` | done, merged (55a8b2f to a3aa927 at 1325f13): 814 strings. 6A keys, the schedule keys and FEED_SUMMARY retired, 68 keys for 6B and 6C, all signed off by the scientist. `FEED_MIX_BTN` leaves with T3's 6C sheet (D-095) |
| Science for 6A to 6C: the amounts, weight over time, the screw lid on a living starter, hand feeding practice (order, discard, mixing) and sane bounds | `sourdough-scientist` | done, merged (1a80fd7; e3f4e8b and a83603c at 8234d41; 4e99382, 32cf080 and e6ed0fb with QA's ab4e075): spec v1.2, V1 to V26 "Checks: 1569 run, 0 failed", golden traces T25 and T26 at 50 g and 200 g ("wrote 26 traces, 4086 rows", identical to the saved set on the merged branch), `sim.py caps` for HF-01, every 6B and 6C copy line signed off |
| Architecture for 6A to 6C: the snapshot fields, feeding by amounts in `Session`, jar handling (the jar turns, not the camera), zoom to a point, one owner for the lid, the hand feed session and a feed cut short | `tech-architect` | done, merged (7e2e7ce to 32d8937, last at eb7a078): architecture §14.4 to §16, data models §4.2 and §10, ADR-016 to 018 accepted (D-096). Open for 6C: T3 proves the hand feed runs headless for HF-07b |
| 6B art: the screw lid (threaded oak or the enamel cap), the lid set down on the counter, close-up detail at full zoom. Then the 6C props list and budgets | `art-director` | done. The info icons merged (faec7a5 at bb44cf1, the 4x import edbd3d2). c9a096f (screw lid, threaded neck, wrap-around bubble texture, held-jar sweep with 0 misses, hooch band formula, 6C props spec) merged in the 6B base (7ed87f5), the six hold-bar icons at 19d112c, the render scripts on the wrap-around mask at db8cce8. The resting lid's 25 degree yaw is settled at the 6B exit (D-104) |
| 6A: snapshot fields (place temperature, age in days, weight), feeding by fixed amounts in `Session`, tests | `t1-core` | 6A core done, merged (5ba5e96 at 22f07c5; its gate 729 passed). Planner removal plus the Day N after 30 days test: started on the director's go after T3 merged |
| 6A: the HUD info line, the feed sheet's amount tiles, the B7 sheet, tests | `t3-ui` | done, merged (283c32d to c3e27ba, tip 627d574, at f4bee92): the info line with icons and a 5-rung fit ladder, the readings card, the amount tiles and grams line, B7. Its gate on 627d574: 741 passed, 1 failed (AC-08.3, fixed by QA's exemption, merged in the same push). Layout matrix PASS (72 views) |
| 6A acceptance rows, the tests that used the schedule tiles, the info line in the layout matrix. Then 6B and 6C testability | `qa-engineer` | 6A done, merged (abc4254 to 1866c14): AC-38 to AC-40 tests (readings, amounts, info line), LINT-14, the info line in the layout matrix, the AC-08.3 exemption, golden traces T25 and T26 with the scientist. OD-58 to OD-60 closed (D-095, D-098; OD-60 hides Last time out of bounds) |
| 6B base: T1's contracts, the architect's renames, art's screw lid (D-099) | director | merged at f27bf71, 82fc859 and 7ed87f5. Fresh-clone gate on 7ed87f5: RESULT 768 passed, 0 failed, 0 skipped; lints 7 passed; tests 660 s; PERF-03 223.9 ms (Mac estimate); clean after import |
| 6B core: `hold_invite_seen`, `Bus.jar_hold_zoom_changed`, the `lid_free` and `lid_snug` haptic moments (D-099) | `t1-core` | done, merged (b48d97f, c076cde at e4dafed; its gate on b48d97f 770 passed). c076cde needs the two lid WAVs and QA's AC-21.5 lines, merged with them (bc1d555) |
| 6B view: `JarHold`, `JarLid` (replaces `LidOpener`), the held camera and zoom to a point, the tap and press routing, jar-space hit tests, the counter shader's lift and lid uniforms, the wrap-around side mask, lid sounds and haptics, QA-P5-8, HOLD-01 to 03, 06, 07, LID-01, VIS-6B | `t2-view` | done, merged (4600383, then the D-104 haptics c21540d at 843cb73; fresh-clone gate on 4600383: 825 passed). The tap ray fix (D-102, 274e3f6): taps had landed about 34.5 pt above the finger since Phase 3. `lid_lift.wav` deleted with `LidOpener` (676bf5d) |
| 6B UI: the hold bar, "Pick it up", the "Put lid on" pill, the two coach marks, the held-jar event rule, `jar_hold_allowed` | `t3-ui` | done, merged (c0b3e59, 116dbb0, then the held coach fix 5af2c38 at 49ca095 for QA-P6-24: the card was 280 x 1078 pt on a real lift, now 280 x 66 above the bar). Its gate on 5af2c38: 827 passed, 0 failed, 0 skipped |
| 6B sounds: jar lift and set down, thread ticks, the lid coming free, snug and rattle | `sound-designer` | merged (17d082c at d23dc16): 10 new WAVs, four thread tick variants, a new `lid_rest`, `lid_set` retuned; `verify_audio.py` PASS. `lid_lift.wav` is deleted after T2's `JarLid` merges |
| 6B tests: HOLD-04, 05, 06, 08, LID-02, the AC-41 numbers, PERF-6B-mac | `qa-engineer` | done, merged (715292f at 7782299; its strict gate on e01944d: 858 passed, 0 failed, 0 skipped). LINT-16 (D-102), the held, lid-off and held_coach views in the layout matrix (108 views PASS on 10ed452), PERF-6B-mac PASS (M4, Mac estimate: 3x p95 9.25 ms, max 9.87 ms). Findings QA-P6-23 to 26 all fixed and verified (T2's bc59be7 and c5ae709, T3's 5af2c38) |
| 6C base: T1's contracts (Bus, `FeedDraft`, `FeedBounds`, the `Session` calls, the haptic moments), art's `kitchen_props.glb`, sound's 6C set, QA's layout flake fix and the final AC-42 (D-107) | `t1-core`, `art-director`, `sound-designer`, `qa-engineer` | T1's contracts merged (aa79537 at bdd654d; contracts filter 22 passed). Merged: the sound set (9671b84, 22f0e2b; D-108, D-111), QA's flake fix and AC-42 (a8aee3d; QA-P6-27), the props (3e6763e: 2,264 tris, feed set 15,888 with the cloth, 8 draws with the label, D-112). The gate is red on AC-21.5 until QA's fix (QA-P6-31, D-112). Layout checks now on the SE and the 17 Pro Max only, no new accessibility work (D-109) |
| 6C build: T1's core, T2's hand-feed view, T3's flow, QA's HF tests | all tracks | merged: T1's core (eb112ed, strict 896 passed; D-113), T3's flow (50b2436), T2's view (cfae087; D-114). Focused tests on the merge: view 168, hand_feed 62, phase6c 54, ui 224. Open: AC-38.4's test fix (QA), T1's feed uniforms move, HF-07b and 07c, MAN-P6C, the docs catch-up (architect, narrative's FEED_MIX keys) |
| Exit 6C: the strict gate on a fresh clone, the layout matrix, the iPhone build | director | done on ed4b4df (f27ba41 after it is test-plan only): "RESULT: 956 passed, 0 failed, 0 skipped", "RUN: PASS (godot 956 ...; lints 7 passed ...)", tests 926.8 s, no import retry; PERF-03 fastest 230.2 ms (Mac estimate). Layout matrix (D-109): "RESULT: PASS (18 views, 0 failed, 0 crashed)", 0 engine errors, 10 sheet taps, 0 lost. HF-07b and HF-07c pass with real kills. Installed on the iPhone 13 Pro (device, iOS 26.6) from e818561, 2026-12-18: Metal 4.0 Forward Mobile on the A15, 0 script errors, 0 shader errors, 1 engine error (the known mouse_get_position line, also in the December 5 and 6 runs), first jar frame 3,130 ms after a fresh install, PCK 13,213 KiB. The user's hands-on check (MAN-P6C): in progress |
| 6D design (D-115): the counter without tiles or steps, the controls rule, the live proportions | `ux-designer` (lead), `game-designer`, `sourdough-scientist`, `tech-architect` | done 2026-12-18, merged at 9f0f0f8; consolidated in D-116 |
| 6D smoothness: why the hand feed's motion isn't smooth on the iPhone | `t2-view` | done 2026-12-18 (d454142, merged at a5b38fe): props paced by time, the feed holds 60 fps, 1.5 m/s prop limit. Device numbers wait for the next iPhone build |
| 6D art: a round spoon, a bag per flour | `art-director` | done 2026-12-18 (df3e7f2), held for T2's same-merge `HandFeedProps` update |
| 6D build wave 1: T1's contracts (`JarDraft`, `FeedLimits`, `FeedRecipe`, the Bus signals), additive only | `t1-core` | done, merged (684cc9b at c61c6f3). Focused runs after the merge, all 0 failed and 0 skipped: phase6d 29, sim 241, core 158, hand_feed 72, phase6c 54, view 180, lint 20, golden 2 |
| 6D build wave 2: T1's core, T2's view with art's props, T3's counter flow and the controls rule | `t1-core`, `t2-view`, `t3-ui`, `qa-engineer` | done, merged at d622dec (2026-12-19): T1's core (732449e, 50a7a41, PERF-03 fix 76bb7f0), T2's view (797bf05, art 74c493b), T3's counter (d5543c9), QA's batches 1 and 2 (to b4f459c), sound's retirement (ab4b20a), ux, narr and gd docs. D-121, D-122 |
| 6D build wave 3: remove the 6A and 6C code, copy and tests; QA-P6-50 and QA-P6-51 | `t1-core`, `t2-view`, `t3-ui`, `qa-engineer`, `narrative-designer`, `sourdough-scientist`, `tech-architect` | done, merged and pushed at 8ed5acc (2026-12-19): RESULT 1067 passed, 0 failed, 0 skipped, lints 7 passed, layout matrix 18 views PASS (Mac estimate). Then 53f0059: the last copy key (823 strings) and QA's AC-42.16 and HF-18 tests. D-123 |
| 6D remaining tests: close stir, feedback, away, HF-19, B7, feed pace, crumb look | `qa-engineer` | done, merged at 38f2018: HF-04b, AC-42.16 to 42.18, AC-42.22, AC-42.27, HF-18, HF-19, BT-24 to 28, PERF-6D-mac, the crumb look check. QA-P6-52 (T2 f32a02b) pairs with QA's limit back to 0 |
| Exit 6D: rows green under `--strict` on a fresh clone, the layout matrix on the SE 3 and the 17 Pro Max, a build on the user's iPhone with the `[feed]` lines, the 120 fps check (OD-65) and the crumb cost (PERF-6D) | director | Mac gate passed on a fresh clone of 38f2018 (2026-12-19): RESULT 1090 passed, 0 failed, 0 skipped, lints 7 passed; layout matrix 18 views PASS; perf_6d_mac PASS; crumb look PASS (Mac estimates). iPhone 13 Pro (device), build 5278b89, 2026-12-19: 0 script errors; at 60 every feed holds 2 refreshes a frame, 0 frames over 33.4 ms, 0 cap changes, 0 region changes, largest prop step 22.5 mm (PERF-6D points 1 to 4 and 6); at `--max-fps=120` 99.45% of frames in the 120 Hz bucket and an 11.5 mm step (OD-65 bars pass); a crumb feed holds 60 and home reads 30.5 fps at its 30 cap (point 7). Open: point 5 waits on QA-P6-53 (t2-smooth), QA-P6-54 cleanup, the OD-65 ruling and the crumb look wait on the user's answers, then the user's hands-on check. **Closed 2026-12-22 (D-125):** on build 87963b3 with no flags, a dry crumb ran at 120 throughout: 99.9% of frames in one refresh, max frame 15.8 ms, 11.3 mm per refresh, 0 cap changes, 0 region changes, `crumb` 0.99, 0 RGB8 warnings. The commit frame reads 108.3 ms (over point 5's 50 ms line, an S3 for Phase 7). The normal feed with touches, EC-74's turn, Low Power Mode and home after a crumb relaunch move to Phase 7 by the user's call |
| 6D dry crumb look (OD-21) | `art-director`, then T1 and T2 | done, merged in wave 2: art's looks (58c6148), T1's `crumb` and `liquid` mapping, T2's shader. Its cost on the iPhone waits for the device build (PERF-6D) |
| 6D copy, sound review, QA rewrites and golden traces T27 to T31 | `narrative-designer`, `sound-designer`, `qa-engineer` | copy merged (4f67e3f to a256496, 901 strings, sci-6d's safety review with no blockers); sound set merged (5fb9bc8 to d53a560); golden traces merged (bfc6679, 8cabb14, 09f2bfe; DIFF-01 replays T27 to T31 from T1's `p6d_core`). QA's test plan rewrite continues |
| Exit 6A: rows green under `--strict` on a fresh clone, the layout matrix at 4 sizes and 3 text sizes, a build on the user's iPhone | director | Gate passed on a fresh clone of 2534963 (all of 6A, with T1's planner removal and QA's LINT-14): RESULT 763 passed, 0 failed, 0 skipped; lints 7 passed; tests 655 s; PERF-03 227.9 ms (Mac estimate). Layout matrix PASS, 72 views, 0 crashed (Mac estimate). iPhone 13 Pro (device), iOS 26.6, baked build, 9,919 KiB PCK: Metal 4.0 Forward Mobile, Apple A15 GPU; 0 script errors; main.tscn in 473 ms and the first jar frame at 714.1 ms after engine start; idle 30.5 fps, longest frame 34.0 ms. The 1 engine error is the engine's own `mouse_get_position` line, also in Phase 5 runs (not from 6A). Waiting for the user's check (MAN-P6A) |
| Exit 6B: rows green under `--strict` on a fresh clone, the layout matrix at 4 sizes and 3 text sizes, a build on the user's iPhone | director | Gate passed on a fresh clone of 7782299 (all of 6B with QA's tests and the QA-P6-25 and 26 fixes): RESULT 858 passed, 0 failed, 0 skipped; lints 7 passed; tests 772.6 s, 13 min 15 s in all, no import retry; PERF-03 230.2 ms (Mac estimate). Layout matrix: the first run on the fresh clone failed 1 of 108 (the SE feed sheet did not open on the cold first boot; the SE alone then passed 3 of 3, handed to QA as a driver wait), the full rerun PASS, 108 views, 0 failed, 0 crashed, 0 engine errors (Mac estimate). Docs caught up per D-104 to D-106 (ux 248ca43 and f568b4a, architecture efb059a and eb1fbca, art ed18a52). iPhone 13 Pro (device), iOS 26.6, baked build, 11,942 KiB PCK: Metal 4.0 Forward Mobile, Apple A15 GPU; 0 script errors (1 engine error, the old `mouse_get_position` line also in the 6A runs). First launch after install: main.tscn in 452 ms, first jar frame at 2,523.8 ms after engine start (cold). Relaunch: main.tscn in 504 ms, first jar frame at 757.6 ms, idle 30.5 fps (cap 30), longest frame 33.9 ms, 8 draw calls, 13,120 triangles. The user's hands-on check: approved on the iPhone, 2026-12-17 (D-107) |

## Phase 5: iOS validation (branch `phase-5-validation`, D-072): merged into `main` (PR #4, ed6b922)

iOS only, free provisioning, nothing submitted to a store. Measured numbers come from the iPhone 13 Pro and are labeled "iPhone 13 Pro (device)".

Ownership for this phase: t4-events isn't running, so `t1-core` owns `src/sim/events/rules/**` and `tests/unit/sim/rules/` (2026-12-03, for D-073).

| Step | Owner | Status |
|---|---|---|
| Notification plugin: commit the reviewed `ios/plugins/` files and the `third_party/` source copy, enable it in the iOS presets, wire `Notifier` to it (opt-in permission, schedule, cancel, real time per D-068), and add a dev-overlay "send a test notification" control. Also: the "Erase all data" core API, the OD-47 journal move-line trim, and a fresh iPhone build before the current install expires (about 2026-12-05) | `t1-core` | done, merged (39b58f2, 913ee96, e7756d5, a9ba04e). The plugin links (`notification_scheduler_plugin_init` in the binary), privacy manifest, license filter, stage toasts (D-073), D-076 presets, `Bus.screen_cover`. The device checks wait for the phone (D-078) |
| Shader baker on for device builds | `t1-core` (`t1-shader-baker`) | Metal Toolchain installed with the user's OK (838.9 MB, 27B47). Windowed baker export done (6969273). Baked build on the phone: 473 and 451 ms to `main.tscn`, first jar frame 766.0 and 719.7 ms, idle 30.3 and 30.4 fps (D-084). Done: the default is `iOS` with `PRESET="iOS (no shader baker)"` as the fallback, and a two-phone guard (exit 2 when `IOS_DEVICE` is unset and 2 iPhones are paired, tested dry). The script change landed inside the board commit a196a7e (a shared-checkout `commit -a`), the README in 01a7741. Default `--verify`: windowed export 15 s, PCK 9,889 KiB, BUILD SUCCEEDED. The 3 `en.csv` export lines are harmless: the `csv_translation` importer has no single output path for the baker to load, and the game loads `en.en.translation` directly. Later: QA makes the license lint check a baked pack (its headless `iOS` export bakes nothing) |
| UX for the new screens: "Erase all data", privacy, credits and licenses, the notification permission states | `ux-designer` | done, merged (abef92e, e5d7014, 5cadbad: §21 and the §21.10 one-time alert offer; D-074) |
| Copy for those screens, plus a store listing draft and the age-rating answers (prepared only) | `narrative-designer` | done, merged (a7baa22, 291aaaa: 736 strings, the D-073 catalog entries, the alert-offer keys, `docs/store-listing.md`; gate 598 passed, 0 failed, 0 skipped) |
| OD-46: define the stage milestones in progression §4 | `game-designer` | done, merged (e32da8e, b3f6e32; D-073). T1 builds them, narrative adds the two catalog entries |
| App icon (1024 master) and launch screen | `art-director` | done, merged (5a63298; D-076). The icon waits on the user's review. T1 applies the preset values |
| Phase 5 acceptance rows and the device checklist: offline and airplane mode, a kill mid-save, clock changes, 15 minutes of battery and thermals, the Mac layout checks for 4 sizes. Also the Unicode noise from `tests/save/` | `qa-engineer` | done, merged (850251d, aedc588; D-077). AC-28 to AC-37, the iPhone checklist MAN-P5.0 to P5.11, kill mid-save (10 of 10 on the Mac), the layout matrix (4 findings), Unicode noise gone. The device half waits for the phone |
| Screens: "Erase all data", privacy, credits and licenses, notification permission states, the HUD height tween, the one-time alert offer | `t3-ui` | done, merged (055acde to e68433a). Also the layout fixes QA-P5-1, 3, 4 and 6, the launch cover, the feed prewarm. MAN-P5.2 confirms the layout on the phone |
| QA's Mac layout check (AC-37): the jar leaves its band above the feed, inspect and place sheets (ux §3, D-062). Device captures (AC-01.5 draw calls, AC-09.7 first jar frame, AC-12.6, AC-12.12), the idle frame cap on the phone, the spoon look review, side-bubble motion if MAN-D3 says the starter feels static | `t2-view` | jar band (QA-P5-2) and the device probe done, merged (076953d, b0d5bbe, 6bf4766). The spoon look and side-bubble motion wait for the user's play session. No yaw ease, low-processor mode stays off (D-078) |
| Inspect "surface" lifts the lid aside first and puts it back on close, plus a line-of-sight test over every focus preset (D-079, the user's iPhone report) | `t2-view` | done, merged (7f083d8, c4b8021; gate on T2's branch 692 passed, 0 failed). To do: QA rewords AC-08.4 (0.73 s into the jar), art reviews the 19 degree full-jar mold shot, ux folded D-079 into §10 and §15 (ef80551, merged), and the iPhone check. Open (ux, 2026-12-05): the inspect text's 1.0 s hold counts from the tap, so the surface view now gets about 0.27 s to look before the text, down from 0.5 s. ux recommends counting the hold from the camera's arrival (a small T3 change). Decide after the user looks at Surface on the iPhone (MAN-P5.5 step 3) |
| The sheet layout loop that crashed the merged gate (D-080): `SCROLL_MODE_RESERVE` plus a 16-per-frame guard in `sheet.gd`, and T3's place-card `wrap_width` with two regression tests | `t3-ui`, `fix-band-crash` | done, merged (a6cf322, 0527fb2). Right edge done, merged (6e2ad3f; 684 passed on T3's branch): header, content and footer end 20 pt from the edge, `content_width()` equals `inner_width()`. ux may want the overflow fade to stop at the content's edge |
| D-081: remove the in-app Sound and Volume settings (code, tests, the two copy keys and the catalog). For this change only, `no-sound-settings` may edit the listed T1, T2 and T3 files and the two `game-copy.md` rows. ux updates §14.3, QA updates AC-22.4 and AC-22.5 | `no-sound-settings`, then `ux-designer` and `qa-engineer` | ux §14.3 done (9e3868e), test plan done (5e0a6ee, and AC-08.4 for D-079 in 4d4c809). Code done, merged (c5d3718; 685 passed on its branch, Ambient confirmed as the 4.7.2 default). Owners' doc debt cleared on 2026-12-05 (98da89c, f6201c1); QA's AC-22.4 traceability row and AC-36.7's row numbers are done (7ff00e7, merged at 5cdc70b). QA watches the one missed Feed tap in its layout driver (1 in 15 boots, 17 Pro 100%) and PERF-03's thin Mac margin (255.8 then 236.0 ms against 250) |
| Kitchen wall to ±82 degrees and y -1.10, rebake, `verify_glb.py`, art §18.1 and §18.2 (D-078) | `art-director` | done, merged (094c755, bdc5870). Jar bands 0 misses over 1.20 G rays (was 846), default framing 0. All three `verify_glb.py` PASS. The full-jar mold fallback (19 degrees) can't be reached by a moldy starter (48 worst-case reference runs, paste top at most 0.053 m against the 0.128 m switch). QA may add a guard test for that |
| OD-49: `check_export_licenses.py` as a `tests/run.sh` lint (D-078) | `qa-engineer` | done, merged (48f401b). `PASS lint licenses: RESULT: PASS (3 license files, 2 presets, 0 missing)`; a mutant preset fails it |
| Second device run, 2026-12-05, on 6c847cb (everything merged: D-078 to D-081), with `tools/build/export_ios_device.sh --run` | director | done. iPhone 13 Pro (device), iOS 26.6: built, signed and installed in 4 s (free install, expires about 2026-12-12). Metal 4.0, Forward Mobile, Apple A15 GPU. 0 script errors, 0 shader errors, 0 warnings, 1 engine error (the same `mouse_get_position()` line from inside Godot right after `main.tscn` loads; no script of ours calls it). Engine start to `main.tscn` loaded 485 ms (phone clock), first jar frame 736.1 ms after engine start with 8 3D draw calls. Idle: 8 3D draw calls, 30 UI draw calls, 9,856 triangles, cap 30 fps, measured 30.5 fps over 2.0 s, max frame 34.5 ms, low-processor off. Layout: 390x844 pt at scale 3, safe top 47 pt, bottom 34 pt, plate 55 to 727 pt, bar 730 to 802 pt, jar band 199 to 730 pt. Notifications: plugin found, initialize OK, permission not asked yet. Licenses: 19 license entries, 102 copyright entries. Plugin noise: 6 "not found in plugin's cache" lines when `Notifier` cancels IDs 4100 to 4202 that were never scheduled (harmless, T1 may skip those cancels). The hands-on checks (D-079, D-081, MAN-D6, MAN-P5) wait for the user. Third install, 2026-12-05 on 4d17311 (D-082, D-083): built and installed in 4 s, PCK 4,856 KiB (was 5,258 with the two room loops); the launch failed because the phone was locked. `--launch-only` after the user unlocked it: Metal 4.0, Forward Mobile, A15; 0 script errors, 0 shader errors, 0 warnings, 1 engine error (the same `mouse_get_position()` line); engine start to `main.tscn` 534 ms, first jar frame 851.6 ms; catch-up 70 steps in 2.2 ms after about 73 min away. `[render] main not idle after 8 s`: cap 60 fps, measured 33.2 fps over 2.0 s, max frame 96.7 ms, UI draw calls 23 (30 when idle). Most likely the return time-lapse and away card were still running, but the log doesn't say. 33 fps at a 60 cap misses PERF-01's device target if it holds; QA measures it in MAN-P5.10 with the dev overlay frame line, and T2 checks whether shader compiles (no shader baker yet) explain the 96.7 ms frame |
| D-082: remove the background room tone (the user's call from the iPhone): the 2 loops, the `Room` bus, `room_fade()`, the night crossfade and the duck, plus a test that an idle jar plays nothing. For this change only, `no-room-tone` may edit the listed T2 files, the two room assets and the room rows of `verify_audio.py` | `no-room-tone`, `sound-designer`, `qa-engineer`, `ux-designer` | ux done, merged (ef80551: §21.2, §21.11). QA done, merged (5e5a911): AC-22.10 removed, AC-22.11 is the feed plus 2 pops, new AC-22.13 idle is silent (`t2/jar_audio::test_d_082_idle_is_silent`, open until the code merges), MAN-D5 and MAN-P5.5 listen to real sounds, plus a new check that the volume buttons still reach the game while it is silent. OD-55 (QA): once the code merges no file needs ffmpeg, so `run.sh` stops requiring it. Accepted if the audio lint passes with ffmpeg hidden from `PATH`; then CLAUDE.md marks ffmpeg optional. Sound done, merged (98da89c): audio-direction for D-081 and D-082, `room_tone.py` and `write_ogg` gone, 29 WAVs, 1,537 KB, the rebuild changed no WAV. Its finding became D-083. Later, low priority: sound trims the dead Ogg and loop code in `verify_audio.py` after the code merges; an `overlap_check.py` for AC-22.11 if QA wants it. QA addendum merged (86e70a0, a0c39c4): QA-P5-7 (S2) is D-083, AC-22.11 checks a whole feed and Skip on the plop, AC-22.6 and 05.7 drop to part until D-083 lands. OD-56 (an overlap lint in `verify_audio.py`) accepted for after the code merges, with the dead Ogg code trim. D-083 also sends the firm `settle` haptic (QA). tech-architect done, merged (f6201c1): the Bus table and a feed sequence contract in `architecture.md`, `data-models.md` §9.1 without `sound` and `master_volume`, plus the old-save rule; no room tone mentions were there. Accepted: on Skip the firm pulse fires at the tap and `band_snap` 80 ms later (MAN-D4 judges it). Later, low priority: §9.1 lacks `notifications_asked` and `alert_offer` (tech-architect). Code done, merged (f3ff99d, ce23b48, d4b1f67; `no-room-tone`): no Room bus, no room tone, no duck; `test_d_082_idle_is_silent`; the feed sends hooch and exactly one settle (on Skip right after `Bus.feed_skipped()`, under reduce motion alone with no band motion), the Skip fades every feed sound over 80 ms before `band_snap`, the firm `settle` haptic. In the view test the lid is down at 4.20 s after a feed, not 8.52 s. Contract: d577475. OD-56 done, merged (d25238b): the overlap lint fails above 0 dBFS, reads its times from the .gd files, passes with ffmpeg hidden, worst Skip -1.03 dBFS, the snap-at-tap mutant fails at +1.64. Merged-tree gate (20cd4ba, Mac under load, average 11 to 14): `RESULT: 702 passed, 1 failed, 0 skipped`, the 1 being PERF-03 at 257.7 then 252.4 ms against 250; PERF-03 alone then `RUN: PASS (godot 3 passed ...; perf retried after load)` at 240.5 ms. No sim file changed. Later, low priority: play `lid_set` only after the lid reached half its lift (T2), for a Skip about 70 ms after Mix (lint info line, +1.39 dBFS only off the frame grid); QA-P5-8 (S3, the same early-Skip case, T2). OD-55 done, merged (7bdf3be): `run.sh` no longer requires ffmpeg; `--filter=test_d_08` then `RUN: PASS (godot 12 passed ...; lints 7 passed ...)`. QA's last round merged (7cb4c52): the gate timeout is 1200 s (R-6, the suite now takes about 10.5 min on this Mac), LINT-13 checks every Bus signal name and argument count (it would have caught QA-P5-7), AC-22.6, 22.13 and 05.7 covered, QA-P5-7 closed; QA's merged-tree gate `RUN: PASS (godot 705 passed ...; lints 7 passed ...; perf retried after load)`. Director calls: QA-P5-8 takes the sound-designer's fix (play `lid_set` only after a real lid lift, T2, the lint follows), after Phase 5; OD-57 (T3's sheet matrices take about half the suite; one boot per device reused across sheets and scales, target under 400 s) is a Phase 6 item. All D-082 and D-083 work done |
| The user's iPhone check, 2026-12-05, on the 4d17311 install | the user | passed ("I tested, everything is fine"). Covered: an idle jar is silent (D-082, MAN-D5); a feed ends with the lid closing, the band snap and a firm haptic, and Skip on a later feed feels right with the pulse at the tap (D-083, MAN-D4); Inspect, then Surface lifts the lid first (D-079, MAN-P5.5 step 3); Settings has no Sound or Volume, and the silent switch and volume buttons control the game (D-081, MAN-D5). So the Skip haptic stays at the tap, and the inspect hold stays as built (1.0 s from the tap). Not reported: what was on screen at the 33 fps sample. Still open from QA's list: MAN-P5.1 fresh install, P5.6 the test notification, P5.10 battery |
| Exit: Phase 5 rows green under `--strict` on a fresh clone, every MAN-D check done on the iPhone, store items ready | director | On 2717d67 (all tracks, the D-080 fix, the license lint): `RESULT: 683 passed, 0 failed, 0 skipped`, `RUN: PASS (... lints 7 passed ...)`, no import retry; layout matrix `RESULT: PASS (72 views, 0 failed, 0 crashed)` (Mac estimate). Pushed at 9e3868e. With D-079 and D-081 merged (22d81c4): `RESULT: 694 passed, 0 failed, 0 skipped`, `RUN: PASS (... lints 7 passed ...)`. **Fresh clone at defa006 (everything merged: D-078 to D-081):** `RESULT: 695 passed, 0 failed, 0 skipped`, `RUN: PASS (godot 695 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)`, no import retry, clean `git status` after import. Layout matrix `RESULT: PASS (72 views, 0 failed, 0 crashed)` (Mac estimate). **Fresh clone at e7d5b24 (D-082 to D-084 merged), 2026-12-05:** `RESULT: 705 passed, 0 failed, 0 skipped`, `RUN: PASS (godot 705 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)`, tests 602.2 s, no import retry, 0 Unicode errors, clean `git status` after import. PERF-03 fastest 231.2 ms of 7 (Mac estimate, 250 ms budget). Layout matrix on the same clone: `RESULT: PASS (72 views, 0 failed, 0 crashed)`, 0 engine errors (Mac estimate). The user's iPhone check passed (row above). **2026-12-06: the user ran the remaining iPhone checks** (MAN-P5.1, P5.6, P5.10) and reported "everything is good", with no numbers captured. P5.4 skipped, the user's call. The user reviewed and merged PR #4 (ed6b922) |

## Phase 4 exit (branch `phase-4-polish`, 396a352): merged into `main` (PR #3)

| Exit criterion (D-059) | Result |
|---|---|
| `tests/run.sh --strict` green on a fresh clone | 598 passed, 0 failed, 0 skipped, 6 lints. No import retry (D-066 holds), no leak lines (D-063 guard). Clean `git status` after import |
| Phase 4 acceptance rows (AC-13 to AC-27, 116 rows) | 110 covered, 5 manual (the iPhone's MAN-D checks), 1 waived (13.11), 0 open (D-069, D-071). Phase 3's carried rows: AC-02.3 and AC-10.7 covered, AC-02.1 manual, AC-11.4 waived |
| Budgets (Mac estimates, D-004) | 14-day catch-up with all 16 rules: 225.7 ms against 250. Save write: 5.47 ms against 10. save.json stays under 128 KB in long play |
| Reference model and copy | 269 of 269 checks. 689 strings. The copy review (AC-18.7) passed with narrative's and the scientist's fixes |
| Runs on the user's iPhone | Yes: Metal 4.0, Forward Mobile, Apple A15, 0 script errors (D-058). The full Phase 4 build is installed |
| The user plays it on the iPhone | Waiting on the user |

## Phase 4: how it ran (D-059)

iOS first (D-054). No screen-reader work and no Godot 4.8 (D-055). Audio from a mix (D-056). Notifications iOS only, wrapper first (D-057). Device builds on the user's iPhone 13 Pro (D-058).

| Step | Owner | Status |
|---|---|---|
| Contracts: P1 sim content (4 flours, hydration 60/100/125, `window_sill`, `proofing_box`, traits, `consistency` and `development`), empty jar state and discard at "Discard", onboarding demo seam, journal merge of quick place moves (OD-22), `Notifier` wrapper, haptics hook | `t1-sim-core` | in progress |
| iOS device build script (signing from a gitignored local file), first run on the iPhone | `t1-toolchain` | done (8432052). First device run 2026-11-27 on the iPhone 13 Pro (iOS 26.6): Metal 4.0, Forward Mobile, Apple A15 GPU; 0 script errors, 0 shader errors, 1 engine error (`mouse_get_position()` from inside Godot, harmless, to find and silence: T2/T3); engine start to `main.tscn` loaded 4.7 s on the phone clock with `--verbose` |
| The 8 remaining events: `first_acetone`, `off_to_nap`, `waking_up`, `fed_before_peak`, `warm_and_quick`, `big_bubble`, `getting_stretchy`, `trait_revealed` | `t4-events` | in progress |
| Phase 4 acceptance criteria and the iPhone play checklist | `qa-engineer` | in progress |
| Audio direction and the sound set (synthesized, CC0 only where needed) | `sound-designer` | in progress |
| A computable rule for an ambiguous smell (for "Try inspecting the surface") | `sourdough-scientist` | in progress |
| UX pass: onboarding screens, compact feed sheet, forecast hint length and duration, inspect "What it means", empty-jar screen | `ux-designer` | in progress |
| Set dressing and light for `window_sill` and `proofing_box`, the flour looks | `art-director` | in progress |
| Places, flour looks, VFX, transitions, audio playback, battery (idle frame cap, low-processor mode). Also: the place-change lift and its 5 conditions (architecture §8.1 "Places"); commit the 31 `assets/audio/*.import` files (QOA, no normalize, loop on the 2 Ogg); the idle cap from every interaction, not only the camera (QA OD-27); silence the startup `mouse_get_position()` engine error seen on the iPhone; route `orbit_camera.gd`'s direct `vibrate_handheld` through T1's haptics hook so it obeys the Vibration setting (QA OD-30); play `docs/audio-direction.md` §5 and §6 | `t2-view` | after contracts |
| Onboarding B1 to B8 with skip, P1 UI, empty-jar screen, compact feed sheet, inspect "What it means". Also wire spec v1.1 copy (D-060): the smell card picks `SMELL_FAINT_*` or `SMELL_FAINT_MILD_*` by `faint_cause`; "Try inspecting the surface" for `faint` only; the Inspect button for `faint` and `musty`; the rye surface keys (`INSPECT_SURFACE_RISING_RYE_OBS`, `_AT_PEAK_RYE_OBS`, `_SUNKEN_RYE_OBS`) and `_RYE_` consistency keys for `airy_pasty`; `INSPECT_ANY_DORMANT_RISEN_MEAN`. Also the iPhone startup error: `action_bar_button.gd:140` calls `get_local_mouse_position()`, which iOS can't answer (T2 traced it) | `t3-ui` | in progress (fresh session; paused on the usage limit) |
| Exit: Phase 4 acceptance rows green under `--strict` on a fresh clone, the build runs on the user's iPhone, and the user plays it | director | |

## Phase 3 exit (branch `phase-3-slice`, 2f7645b): merged into `main` (PR #2)

| Exit criterion (D-046) | Result |
|---|---|
| `tests/run.sh --strict` green on a fresh clone | 399 passed, 0 failed, 0 skipped, 5 lints passed. No import retry. Clean `git status` after import |
| AC-01 to AC-12 | 107 rows: 88 covered by tests, 11 manual only (MAN-S0 to S5), 8 waived to Phase 4 or 5 (D-052), 0 open |
| Budgets (Mac estimates, D-004) | 14-day catch-up 225.8 ms against 250 ms (PERF-03). Save write 5.45 ms against 10 ms (PERF-04). save.json about 104.6 KB flat to day 365, against 128 KB |
| Reference model | 243 of 243 checks. DIFF-01 golden traces pass |
| Look | Day and night signed off by art on Mobile A, Mobile B and Compatibility A. Probe 326 of 328 (2 granted). Kitchen wall: 0 sky pixels over the whole orbit |
| Mac windowed run | Metal, Forward Mobile, 0 errors |
| Android emulator run | Skipped by the user's choice, moved to Phase 5 (D-053) |
| The user plays the build | Waiting on the user |

## Phase 2: foundation (branch `phase-2-foundation`): merged into `main` (PR #1)

| Exit criterion (roadmap) | Result |
|---|---|
| `tests/run.sh --strict` green | 179 passed, 0 failed, 0 skipped, 4 lints passed, on two fresh clones |
| Sim matches the reference model | DIFF-01: 24 of 24 traces at 1e-9. V1 to V20 pass. 243 reference checks pass |
| Save, load and catch-up proven by tests | Lossless hex floats (D-040), quarantine, quiet loader, clock re-anchor, 14-day hold. A 14-day catch-up takes 206 ms (Mac estimate) |
| The jar renders every state on the Mac in both renderers | 99 captures. 154 of 156 look rows pass, and the 2 misses were granted as tolerances |
| Starter look signed off by art | Yes, on Mobile A, Mobile B and Compatibility A (D-037, art-direction §16.6) |
| Rendering on the iOS simulator | Replaced by D-044. The simulator can't render this project. Android emulator renders; iOS boot check only; real iPhone in Phase 5 |
| No file written by two tracks | Held. Stray doc edits in worktrees were moved by the director |

| Track | Owner | Result |
|---|---|---|
| T1 sim and core | `t1-sim-core` | Contracts, sim, clock, saves, catch-up, event engine skeleton, journal copy |
| T2 view | `t2-view` | Jar scene, starter shader, glass tiers, camera, kitchen set, look probe |
| T3 UI | `t3-ui` | Theme, components, HUD shell, settings, 26 layout tests |
| QA | `qa-engineer` | Runner and self-tests, lints, golden traces, save and clock suites |
| Narrative | `narrative-designer` | 640-string catalog, build and safety checker (pending CSVs too) |
| Art | `art-director` | Masks, reference board, 47 icons, kitchen set, sign-off |
| Toolchain | `t1-toolchain` | Android export works end to end. iOS simulator is boot-only (D-044) |

## Phase 3: vertical slice (branch `phase-3-slice`): how it ran (D-046)

| Step | Owner | Status |
|---|---|---|
| Contracts commit: actions, events, return summary, time-lapse feed, journal API, new game and naming, night fade, settings fields, stable `project.godot` | `t1-sim-core` | done (131b3fe, time-lapse Bus signals 364baea) |
| Slice event rules: `first_rise`, `peaked_while_away` and `peak_now`, `hungry_again`, `hooch_forming`, `back_to_strength`, `warning_signs`, `mold_found` (D-032 T4 split, D-048) | `t4-events` | done (e4fd38c, 44 tests) |
| Wider kitchen wall for the whole ±70° orbit (D-049) | `art-director` | done (76595bf). Wall shape waits on the user |
| AC harness, traceability (107 rows), play-session checklists MAN-S0 to S5, import retry | `qa-engineer` | done (3aca626) |
| Rules wired, catch-up 230 ms with 8 rules and on a worker thread (D-050), F3 dev overlay | `t1-sim-core` | done (6bacb19) |
| Easing, breathing, bubble pops, feed and smell visuals | `t2-view` | done (ef6fcf6) |
| Kitchen wall and its `.import` files, inspection and mold cameras, time-lapse, day and night light, R12 and R13, performance | `t2-view` | done (111f37b, night re-tune dc5fb52) |
| Feed, place, smell and inspect sheets, event cards, away summary, journal, naming, moldy locks, restart (D-047), settings, 411×914 profile, flaky sheet test | `t3-ui` | done (148528c, be769de, edc9d50) |
| Architecture and data-model docs brought up to date | `tech-architect` | done |
| Test backfill for the 40 buildable AC rows, save-size fix (SAVE-13) | T1, T2, T3, QA | done (9551f26, bd88864, b057af3, 24e9b74) |
| Exit: AC-01 to AC-12 green under `--strict` on a fresh clone, and the user plays on the Mac and the Android emulator | director | |

## Phase 3 backlog (vertical slice), carried from Phase 2

| Item | Owner |
|---|---|
| Event rules: the 6 slice events plus `mold_found`, the return summary, the time-lapse | T1, T2, T3 |
| Feed, environment, smell and inspect flows wired through `Session.apply()` | T1, T3 |
| Moldy locks (Feed, Smell, Place) with reasons, and the discard card (D-043) | T3 |
| Settings save through `Session.save_settings()`, journal rendering through `Keys.format()` | T3 |
| Environment sheet at 45% height. Emit `jar_region_changed` when a sheet opens and closes | T3 |
| One shared night-fade function used by lighting and the palette | T1, then T2 and T3 |
| Evening lighting presets and live `VisualParams` easing | T2 |
| Keep the bubbles inspection camera at or above the rim (pointed-cap view) | T2, UX |
| A wider, curved backdrop for yaw beyond ±15° | Art, then T2 |
| SettingsStore fields for haptics and "keep messages" | T1 |
| Use or remove `JOURNAL_LOG_HOOCH_POURED` and `_STIRRED`; fix the stale `FlourProfile` test reference | T1 |
| Catch-up budget check once event rules exist (206 of 250 ms today) | T1, QA |
| Look probe rows R12 and R13; the 411×914 Android profile in the layout test | T2, T3, QA |
| A flaky test seen once: `test_sheets.gd::test_every_sheet_fits_at_every_size` on 360×640 at 125% | T3, QA |
| Performance re-measure after the shader and texture changes (Mac estimates) | T2 |

## Phase 4 gate notes

- 2026-11-27, gate on 07bc7f5: "import retried after signal 11". Godot's first import crashed once (SIGSEGV this time, SIGABRT in Phase 3) and the retry passed: 458 passed, 0 failed. Engine-side, not our code (test-plan §1). Quote this in the Phase 4 exit report.
- 2026-11-27, gate on 706efeb: "import retried after signal 11" again, the second fresh clone in a row, both after T2 committed the audio and places `.import` files. No longer rare. **QA to find which asset's first import crashes** and whether import order or a setting avoids it. Closed in Phase 7 wave 1 (D-129): QA ran 194 imports with 0 crashes, so it counts as mitigated by D-066.

## Phase 5 follow-ups raised in Phase 4

| Item | Owner |
|---|---|
| The HUD plate's height snaps between variants (only its rows cross-fade); a true height tween needs the plate restructured | T3 |
| If the starter feels static on the iPhone (MAN-D3), slowly move the side bubbles (art §16.4), then re-measure AC-02.1 | art, T2 |
| Compatibility-renderer look rows (PB2, PB5, WS5, FL2, FL5) for the Android phase (D-065) | T2, art |
| The iOS "warning signs" notification plugin: download (asked first, with its size), wire, and check on the iPhone (D-057, MAN-D6) | T1 |
| The consistency spoon's look. Reviewed by art in Phase 7 (art §24.8, merged at 3570aca; the lid rests at `Spot_Lid`, not 120 mm aside). Follow-ups on the Phase 7 board | art, T2, T1 |
| About 300 "Unicode parsing error" lines on stderr from `tests/save/` (QA's corrupt-save fixtures); harmless, but noise in the gate log | QA |

## Phase 4 follow-ups raised in Phase 3

| Item | Owner |
|---|---|
| Commit the discard at "Discard", make the empty jar a real state, start the new starter in its own step (D-047 caveat) | T1, tech-architect, QA |
| OD-22: many quick place moves write one journal line each. Merge them? | game-designer, T1 |
| OD-23: freeze the first save-migration fixture from the build the user plays at the Phase 3 exit | QA |
| "Try inspecting the surface" for an ambiguous smell (ux §9): define a computable ambiguity rule first, since the docs disagree. The keys `SMELL_TRY_INSPECT` and `_BTN` are in the catalog, unused | scientist, then T1 and T3 |
| Feed sheet on 390×844: flour chips, discard line and forecast sit below the fold. Compact the rows? Sparse note and memorial pages | ux, T3 |
| Inspect meanings also fade after 3 views (mechanics §5): give the inspect sheet its own "What it means" button (reuse `SMELL_MEANING_BTN`) | T3 |
| Forecast as the status hint: how long it lasts (today only while `freshly_fed`), and `FORECAST_LINE` reaching 44 characters in the 34-character hint slot (it wraps) | ux, narrative, T3 |
| Copy and UX review of T1's choices: the schedule fit line, the `{window}` midpoint and OVERNIGHT, time-lapse length, the away summary moment rows | narrative, ux |
| "6 ObjectDB instances were leaked at exit" on every gate run (unchanged since Phase 2) | T1, QA |
| "Unicode parsing error ... Unexpected NUL character" on every fresh import. No tracked text file holds a NUL byte | QA |

## Waiting on the user

- The kitchen wall shape: keep the curved sweep, or a straight backsplash with side walls (D-049).
- iOS simulator note (2026-11-27): the boot check (`tools/build/export_ios_sim.sh --run`) now builds, launches and loads `main.tscn` with 0 script errors, then crashes about a frame later with SIGSEGV in Godot's `RasterizerCanvasGLES3::_render_items`. The simulator's OpenGL can't compile shaders or allocate buffers (D-044), and Phase 3's larger UI now hits an engine crash where Phase 2 only showed a blank screen. The translation loads (`en.en.translation`). The export's "Failed loading resource: res://src/i18n/en.csv" line is exporter noise. Real iPhones use Metal (Phase 5). `tools/build/README.md` (T1) still says "screen stays blank".

## For the user, before any store submission (not Phase 5)

- The seller or studio name and the copyright line (`CREDITS_INTRO` stays neutral until then, D-074).
- Hosting for the privacy policy URL and the support URL, which App Store Connect requires. Publishing them is the user's call.
- The age-rating answers (alcohol drafted as "Infrequent", D-075), then check the rating App Store Connect gives.
- The app name's availability ("Sourdough: Cozy Starter Pet") and the price.
- The app icon (D-076).

## Later phases

| Phase | Status |
|---|---|
| 3. Vertical slice | Merged into `main` (PR #2) |
| 4. Polish and the rest of the MVP | Merged into `main` (PR #3) |
| 5. Mobile validation | Merged into `main` (PR #4) |
| 6. Hands-on starter care | Merged into `main` (PR #5, ceff11c) |
| 7. Polish and fixes | Plan merged into `main` (PR #6); wave 1's fixes come with Phase 8 (PR #7) |
