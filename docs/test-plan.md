# Test plan

Owner: `qa-engineer`. Status: Phase 8, share and refresh (D-128). The Mac exit pass is done (D-135), and the iPhone session of 2026-12-26 is recorded (D-136 to D-138). Some rows are still open on the phone. Last updated 2026-12-26: the session's results per row and the short list "Still open on the phone" (§6), PERF-05's exception for the first open after an install and the Phase 8 device numbers (§7), QA-P8-13 and QA-P8-14 fixed, QA-P8-15 (the baked shaders) with its two checks, QA-P8-16 and QA-P8-17 (§3D.1), and the exit's phone half (§10). Before that, 2026-12-22: the Phase 8 acceptance rows AC-43 to AC-51 with the V38 fridge case and findings QA-P8-1 to QA-P8-7 (§3D), LINT-NET and LINT-COLOR in the gate and LINT-02 retired (§2.7), the A/B perf modes and the Phase 8 perf rows (§7), the iPhone checklist MAN-P8 (§6), edge cases EC-75 to EC-91 (§5), the layout matrix's 3-run default (§9.3), the Phase 8 exit (§10), and the OD-57 note corrected (§13).

**Before Phase 8:** Phase 6 (hands-on care, D-085), 6D "Free feeding" (D-115, D-116) closed at 120 fps by the user's call (D-125); Phase 7 is polish and fixes only. Last updated 2026-12-22 (PERF-6D read on D-124's own build, 87963b3, iPhone 13 Pro (device): at 120, points 1, 2, 4 and 6 pass, point 3 passes on what the line measures, point 7's feed half passes, and point 5's first number is 108.3 ms on a staged crumb, so QA-P6-57 (S3) with the owners' likely shares from the code and Mac timings; QA-P6-58 (the Feed tap's frame isn't recorded); QA-P6-53 to 55 verified on the device; the stale QA-P6-35, 37 and 39 rows closed; point 5's wording corrected (the save and the comparison aren't in the commit frame); OD-68 (a commit bar per case); MAN-P6D.9's untested steps, EC-72 and EC-74 moved to Phase 7. Before that, 2026-12-21, AC-23.6's 120 branch on T1's seam, QA-P6-56 fixed by T1's 122ccd3, EC-74 for T1's known edge, OD-66 and OD-67 decided, PERF-6D-mac's gate on t2-smooth's 5c025cc: the Session's feed fps, the step per refresh, the rule capped at 120. Before that, 2026-12-19, D-124, OD-65 decided: the feed runs at 120 on a 120 Hz screen. PERF-6D's bars follow the screen, MAN-P6D.9 step 3 answered ("Smoother, phone cool") with steps 5 and 6 for D-124's build, the crumb to rerun at 120, EC-72 and EC-73, QA-P6-56 (a touch mid-feed would drop 120 to 60), OD-66 (90 Hz screens), AC-23.6's 120 branch and PERF-6D-mac's D-124 cap on side branch `qa-6d-d124-t1` until T1's commit. PERF-6D-mac reads the refresh buckets and judges each cap by its own bars. Before that, PERF-6D point 7 passed: the crumb lines in §7 and the user's look answer; QA-P6-55 proposes the probe print `crumb`. Before that, PERF-6D's first device lines on build 5278b89 in §7, point 1 restated in refreshes by the director, OD-65's 120 run measured, findings QA-P6-53 and QA-P6-54. Before that, QA-P6-52 fixed by t2's f32a02b, PERF-6D-mac's region gate back to 0. Before that, 6D wave 2 tests all written, on 14dd084: the rest of §3C.11's table, with HF-04b, AC-42.17, AC-42.18 at `lid_snug` only (D-120), AC-23.6 in `int/ac23_feed_rate`, AC-42.27 in `int/ac42_27_b7_counter`; PERF-6D-mac in `tools/qa/perf_6d_mac.sh`; AC-42.29's look side in `tools/qa/crumb_look_check.sh`, with PORT against art's prototype; findings QA-P6-50 to QA-P6-52; LINT-14 without the sheet (10d3643)). Before that, 2026-12-18 (6D: AC-42 rewritten for the free counter, with HF-01 retired and HF-02 to HF-21 mapped to architecture §17.10; AC-24's feed rows, AC-39 and AC-40 retired against BT-24 to BT-32; AC-21.5 drops `feed_target`; AC-23.6 holds the feed at 60 fps (HF-19); PERF-6D and PERF-6D-mac; MAN-P6D; EC-57 to EC-71; the wave 2 and wave 3 test plan in §3C.10; findings QA-P6-33 to QA-P6-49 (QA-P6-42 to 49 on 2026-12-19); the wave 2 status in §3C.11 (2026-12-19); the golden traces T27 to T31 merged at 750d165, which fixes QA-P6-41: DIFF-01 replays 26 traces until T1's `p6d_core`, then 31; then, read against T1's wave 1 contracts (684cc9b): D-118's crumb look and low fills in AC-42.29, EC-61, PERF-6D and MAN-P6D.9, the counter copy's tap-to-explain and the 3-line result card in AC-42.25 and AC-42.5, `lid_bump` in AC-42.18, `Session.active_fps()` in AC-23.6, QA-P6-34 answered and seam 3 done, T1's 6D tests in §3C.10; the scientist's crumb fix (3d2ad3e: a crumb never rises, V37 at 1,872 checks) in AC-42.29, with QA's golden manifest commit 09f2bfe (`dry_ramp` 0.1) for the same merge; open items OD-61 to OD-65). Before that, 2026-12-17 (6C on the merged view and driver: HF-07b and HF-07c in `int/hand_feed_kill`, MAN-P6C and PERF-6C, QA-P6-3 and QA-P6-30 closed; before that, 6C start: AC-42 final for the build, each row mapped to architecture §16.7's HF ids, with D-107's haptics and sounds and D-109's scope; the 6C seams agreed with T1, T2 and T3 and the four open 6C items answered (§3C.6); QA-P6-27, the layout driver's lost first tap, and QA-P6-29, its text size reset by a resume, both fixed in QA's driver; QA-P6-28 resolved by T1's whole grams; QA-P6-30, the catch-up span on the grid; QA-P6-31, AC-21.5 red since the 6C haptic moments came without sounds, fixed by D-112; D-109: the layout gate runs the SE 3 and the 17 Pro Max at 100%, §9.3 and §10). Before that, 2026-12-06 (6B exit, on 10ed452 with every 6B merge: QA-P6-23 and QA-P6-24 fixed, QA-P6-25 and QA-P6-26 found in the lid's seat and twist, fixed by T2 (c5ae709) and verified on 009fc4c, D-106's cause rule tested, LINT-16, the windowed matrix 108 of 108, PERF-6B-mac PASS as a Mac estimate, the strict gate 854 passed; before that, 6B: AC-41 with the numbers from ux §23, architecture §15, D-096 and D-099 and a test for every row, findings QA-P6-16 to QA-P6-22, EC-51 to EC-55, MAN-P6B, PERF-6B-mac and PERF-6B, the held and lid-off layout views, §3C.9; before that, 6A's tests run on QA's scratch merge with T1, T3, narrative and the scientist: §3C.8 counted, AC-38.6 to 38.8 corrected from the runs, QA-P6-14 and QA-P6-15, LINT-14, BT-11 over the amounts, golden traces T25 and T26; then QA-P6-14 accepted (spec §21.2), QA-P6-15 fixed (T3 c3e27ba, EC-43 passes), OD-58 resolved by D-098, and §3C.8 recounted on T3 627d574; before that, the Phase 6 rows, §3C: 6A's info line, feed amounts and B7 in full, with 6B and 6C drafts; D-086 to D-094; BT-17 revised and BT-18 to BT-23 in §4.2; EC-41 to EC-50; MAN-P6A; the Phase 6 definition of done; OD-58 to OD-60). Before that, 2026-12-05 (D-082, no background room tone: AC-22.10 removed; AC-22.1, 22.2, 22.7, 22.11 and 22.12 reworded; the new AC-22.13 "idle is silent"; their traceability, MAN-D5, MAN-P5.5 and OD-55; then the sound-designer's overlap numbers in AC-22.11, finding QA-P5-7 (the feed's hooch and settle beats never reach the jar), AC-22.6 and 05.7 to part, MAN-D4, OD-56; then the `no-room-tone` test names with QA's runs and 2 mutants on d4b1f67, QA-P5-7 fixed by D-083 there, a MAN-D4 Skip item, and OD-55 done with R-6; then the OD-56 lint's numbers in AC-22.11, run by QA on d25238b, and QA-P5-8, a rare Skip clip; then the merged tree's strict gate: AC-22.6, 22.13 and 05.7 covered and QA-P5-7 closed, R-6's timeout raised to 1200 s after three gates hit 600 s, LINT-13 (Bus names) and OD-57). Before that, 2026-12-03 (the Phase 5 rows, §3B; D-081, no in-app sound settings: AC-22, MAN-D5; D-079, views into the jar: AC-08.4, MAN-P5.5).

**6D additions (2026-12-18):** AC-42 rewritten for free feeding (§3C), the 6D HF table, retire list and new tests by wave (§3C.10), AC-24.1 to 24.5, AC-39 and AC-40 retired with their replacements (§3A, §3C), findings QA-P6-33 to QA-P6-41 (§3C.5), BT-24 to BT-32 with BT-18, BT-21 and BT-23 retired (§4.2), EC-57 to EC-71 (§5), MAN-P6D (§6), PERF-6D and PERF-6D-mac (§7), the counter view in the layout matrix (§9.3), the 6D exit (§10) and OD-61 to OD-65 (§13).

**Phase 6 additions:** the acceptance criteria AC-38 to AC-42 (AC-42 final for 6C, with its seams) with findings QA-P6-1 to QA-P6-32 and an opening count (§3C), the 6C exit (§10), the headless hint width test and the info line's fit ladder in the layout matrix, BT-17 revised and BT-18 to BT-23 (§4.2), edge cases EC-41 to EC-56 (§5), the iPhone checklists MAN-P6A, MAN-P6B and MAN-P6C (§6), PERF-6B-mac, PERF-6B and PERF-6C (§7), the Phase 6 definition of done (§10) and open items OD-58 to OD-60 (§13).

**Phase 5 additions:** the acceptance criteria AC-28 to AC-37 with first findings and an opening count (§3B), SAVE-21 (a real kill mid-save, §2.4), the iPhone checklist MAN-P5.0 to MAN-P5.11 that folds in the open MAN-D items (§6), the battery and thermal method (§7), the Mac window layout matrix for 4 iPhone sizes with verified simulator sizes (§9), new edge cases EC-33 to EC-40 (§5), the Phase 5 definition of done (§10) and open items OD-49 to OD-54 (§13). Gate on QA's branch at 850251d (2026-12-03, about 5.5 min): "RESULT: 600 passed, 0 failed, 0 skipped" and "RUN: PASS (godot 600 passed, 0 failed, 0 skipped; lints 6 passed, 0 failed, 0 skipped)", with 0 "Unicode parsing error" lines in the whole log. The import needed no retry.

**Phase 4 additions:** the re-scope for iOS first and no screen readers (§3.14), the Phase 4 acceptance criteria AC-13 to AC-27 with their traceability (§3A), new edge cases EC-26 to EC-32 (§5), the iPhone play checklist MAN-D0 to MAN-D7 (§6), and Phase 4 open items (§13).

**Phase 3 additions:** the AC integration harness (§2.6), the traceability table that says what proves each AC row (§3.13), and the slice play-session checklists (§6, MAN-S0 to MAN-S5).

**Built on:**
- `vision.md`, `decisions.md`
- `architecture.md`, `data-models.md`, `technical-decisions.md`
- `starter-simulation-spec.md` v1 (ranges §1, mold §10, derivation §12, smell §13, inspection §14, vectors V1 to V17 §18)
- `game-mechanics.md` (BT-1 to BT-16, L-1 to L-11), `events-catalog.md`, `game-copy.md`, `ux-design.md`
- `art-direction.md` (state tells §6, `max_delta` §8)
- `decisions.md` D-038 to D-059

Numbers taken from a draft are tagged, and they move when the owning spec moves. **QA never tunes a number. It tests the number the owner publishes.**

**Placeholder tags:** `TBD-SCI`, `TBD-GD`, `TBD-UX`, `TBD-ART`, `TBD-ARCH`, `TBD-NAR`. A `v1` tag means a number from `starter-simulation-spec.md` v1.

**Check types:**

| Tag | Meaning |
|---|---|
| `auto` | Headless runner, every commit |
| `capture` | Windowed run with the capture harness or `PerfLog`, measured by script |
| `review` | A named reviewer compares against a named reference with a checklist |
| `manual` | A checklist on the Mac, a simulator or a device |

## Contents

1. Runner contract (measured in Phase 1)
2. Strategy by layer
3. Acceptance criteria for the 12 vertical-slice items (and the Phase 4 re-scope, §3.14)
3A. Phase 4 acceptance criteria (AC-13 to AC-27)
3B. Phase 5 acceptance criteria (AC-28 to AC-37)
3C. Phase 6 acceptance criteria (AC-38 to AC-42)
3D. Phase 8 acceptance criteria (AC-43 to AC-51)
4. Sim and time tests tied to the specs
5. Edge-case catalog
6. What can't be automated, with manual checklists
7. Performance
8. Accessibility checks
9. Device and screen matrix (the iPhone 13 Pro, and 4 iPhone sizes in a Mac window)
10. Definition of done (Phases 2 to 8)
11. Bug severity scale
12. Seams the tests use
13. Open items

---

## 1. Runner contract (measured in Phase 1)

**Evidence.** Godot `4.7.2.stable.official.ed1daf0bf`, macOS. Each case ran `Godot --headless --path . -s res://<script>.gd` in a scratch project outside the repo, under a 15 s outer `perl alarm`.

| Case | Exit code | Risk |
|---|---|---|
| `quit(0)` / `quit(1)` | 0 / 1 | None |
| Parse error in the `-s` script | **0** | False pass |
| Untyped `var` with `untyped_declaration=2` | **0** | False pass |
| Null call inside a called function, then `quit(0)` | **0** | False pass. The function returns a default and the run continues. |
| Runtime error or failed `assert` directly in `_init()` | hangs (killed at 15 s, exit 142) | CI hangs |
| `--quit-after 120` on a hanging script | **0** | False pass. Never use it as a watchdog. |
| Fresh checkout without `.godot/`: `class_name` types don't resolve under `-s` | **0** | False pass. Found by tech-architect (architecture §12). |
| Prototype runner: `load()` per file, `can_instantiate()` check, custom `Logger` via `OS.add_logger()` | **1**, printed `RESULT: 1 passed, 3 failed` | Works. Caught a parse error in a test file, a null call and a failed assert. |
| First `--import` of a fresh clone (director, 2026-11-27, Phase 3) | **134** (SIGABRT) once; a second clone passed | Engine crash, not our code. The macOS report (`Godot-2026-11-27-084455.ips`) shows libmalloc aborting on "pointer being freed was not allocated" (a double free) in Godot's `WorkerThread 3`; Godot's frames are unsymbolized. The import log shows `en.csv` reimporting at the same moment as the two fonts on worker threads. QA did not reproduce it in 37 fresh first imports (1 alone, 12 four at a time, 24 six at a time; all exit 0 in 2 to 6 s). Handled by R-0's single retry. |

**JSON results (same setup), which drive the save tests:**
- Plain `JSON.stringify` doesn't round-trip 1/3. `JSON.stringify(d, "", true, true)` does, exactly.
- Integers parse back as floats.
- 2^53 + 1 is not preserved, so int64 RNG state must be stored as a string.
- Parse, then stringify, is not byte-stable (`1` becomes `1.0`, architect ran this), so the checksum covers the stored bytes.

**Runner requirements.** Accepted in `architecture.md` §12. QA owns `tests/run.sh` and `tests/run_tests.gd`.

| ID | Requirement |
|---|---|
| R-0 | `run.sh` first runs `godot --headless --path . --import`. If that import dies by a signal (exit 129 to 159, except 142, our own timeout, and 130 and 143, a person stopping the run), `run.sh` keeps the first log in `build/logs/import_crash_<time>.txt`, prints `WARN godot --import crashed (signal N, exit C), retrying once` with the log's tail, and imports once more. A second crash fails the run. A normal non-zero exit fails at once, never retried. After a retry the `RUN:` line ends with `import retried after signal N`, even under `--strict`, and every phase-exit report must quote that note (director, 2026-11-27). |
| R-1 | `run_tests.gd` extends `SceneTree`, runs from `_initialize()` and holds no test logic. |
| R-2 | Discovers `res://tests/**/test_*.gd`. A file that fails `can_instantiate()` counts as a failure. Files under `res://tests/perf/` run first, while the process is fresh, then the rest in path order. Measured 2026-11-27: the 14-day catch-up's median was about 228 ms alone but 256 to 283 ms after about 300 other tests in the same process, so a timing test run last would measure the suite, not the code. **Since OD-57 (Phase 7) a full run is sharded:** `run.sh` with no `--filter`, `--update-golden` or `--shard` runs `tests/perf/` alone first in a fresh process (`--filter=res://tests/perf/`, so this rule and OD-39's retry hold), then the other files in `RUN_SHARDS` runner processes at once (default 4), each with its own `user://` (`.godot/qa_home_s<i>`, as in R-11). Shard i of n runs every non-perf file whose place in the sorted list is i - 1 modulo n, so each file runs in exactly one shard. Each shard is judged as one run (R-5, R-6, R-6c's leak guard) and the counts are summed. `RUN_SHARDS=1` runs one process as before. Each PASS line ends "in <ms> ms", and the runner prints the 20 slowest tests and files (`SLOW` lines) before RESULT. |
| R-3 | A `Logger` subclass registered with `OS.add_logger()`. Any `_log_error` during a test (a null call, `push_error`, an `assert`) fails that test. |
| R-4 | Tests extend `TestCase` (`tests/lib/case_base.gd`) and assert through its `check*` methods. A test with 0 checks fails. Tests never rely on `assert()`, which release builds strip. `skip(reason)` marks a test skipped. A failure recorded before the skip still fails it. `expect_error(fragment)` declares one logged error, which then fails the test only if it never appears. |
| R-5 | One `PASS`, `SKIP <file>::<test> <reason>` or `FAIL <file>::<test> <message>` line per test (a FAIL may add indented detail lines). The last line is exactly `RESULT: <n> passed, <m> failed, <k> skipped`. Then `quit(1 if m > 0 else 0)`. |
| R-6 | `run.sh` applies the outer timeout `perl -e 'alarm 1200; exec @ARGV'` (`RUN_TIMEOUT_S`). It was 300 until the Phase 3 exit, when the suite reached about 210 s on the Mac, then 600. **On 2026-12-05 it went to 1200**: the suite had grown from 598 tests in 322 s (2026-12-03 morning) to 703 tests in 619 s and 632 s, all on the Mac, so three healthy gates that day were killed mid-suite with "TIMEOUT: the runner was killed after 600 s (a hang, or a runtime error in _init)". Each stopped at a different test, and the same tests pass in the full runs, so it was the budget, not a hang. QA's strict gate with the new default, on 14d58c6 the same day: "Ran 703 tests in 610.6 s", "RUN: PASS (godot 703 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", Mac. Time-stamping that run's output puts most of the growth in T3's device and text-scale matrices: `test_phase5_band.gd` 63 s (1 test), `test_sheets.gd` 60 s, `test_phase5_layout.gd` 51 s, `test_backfill.gd` 47 s, `test_phase5_sheet_edges.gd` 39 s (1 test), `test_phase5_place_loop.gd` 38 s (OD-57). It passes only if the exit code is 0, the last stdout line matches `^RESULT: [0-9]+ passed, 0 failed, [0-9]+ skipped$`, and n > 0. Skips are printed and counted, never passes. `run.sh --strict` (the phase exit gate) also fails on any skip. Before the runner it runs six Python lints: `check_copy.py`, `build_catalog.py --check`, `sim.py vectors`, `verify_glb.py` on `assets/3d/jar_v0.glb` (AC-01.1, D-031, added in Phase 3), golden-fresh (the committed traces equal a fresh `sim.py trace`), and audio (`art/audio/scripts/verify_audio.py`, AC-22.1 to AC-22.3, added in Phase 4, OD-38). After the runner it runs a seventh, the license lint (`tools/qa/check_export_licenses.py`, AC-29.3, OD-49, approved in D-078, added in Phase 5). It exports both iOS presets with `--export-pack`, so it needs the suite's `--import` first, and it uses the same `GODOT` (exported by `run.sh`). It takes about 4 s. A mutant preset without the OFL files fails it with "RESULT: FAIL (3 license files, 2 presets, 2 missing)" (the Phase 5 format; since Phase 7 it counts packs and data files, AC-29.3). **Under `--strict` it also checks the baked iOS pack (D-084, Phase 7)**: a windowed export of about 30 s, so a strict run opens one Godot window and waits for `GODOT_WINDOW_LOCK` when that is set. The audio lint **fails** when numpy is missing, never skips: it runs with the first `python3` on PATH that can import numpy in `-I` mode (on this Mac `/opt/homebrew/bin/python3`; `/usr/bin/python3` 3.9 has none). QA checked the outcomes on 2026-11-27: ffmpeg without a numpy python gives `FAIL lint audio: no python3 on PATH can import numpy`, the normal PATH gives `PASS lint audio: RESULT: PASS`. **Since OD-55 (D-082) `run.sh` no longer checks for `ffmpeg` itself.** The set is WAV only once `no-room-tone` merges, and `verify_audio.py` still fails by itself if an Ogg is present without `ffmpeg`. QA ran the lint function alone on 2026-12-05 with `ffmpeg` hidden from PATH: on 7dd2b35 (the 2 Oggs still there) `FAIL lint audio: ... verify_audio.py exited 1` with "ffmpeg not found: needed to decode the Ogg loops"; with the normal PATH `PASS lint audio: RESULT: PASS`. On `no-room-tone` d4b1f67, `verify_audio.py` with `ffmpeg` hidden gives "set size 1537.0 KB of 2048 KB", "RESULT: PASS", exit 0. |
| R-6b | **Perf retry (OD-39, director 2026-11-27), on the same terms as R-0.** When the only failures are tests in `tests/perf/`, `run.sh` prints `WARN ... retrying only tests/perf/ once in a fresh process (OD-39)` and reruns `run_tests.gd -- --filter=res://tests/perf/`. Both runs print. A pass replaces the perf results, prints `PASS tests/perf/ on the retry (...): perf retried after load`, and the `RUN:` line ends with `perf retried after load`, which any phase-exit report must quote. A second failure fails the run (`FAIL tests/perf/ failed again on the retry`). Any other failure is never retried. Self-test cases `r6_perf_retry_passes` and `r6_perf_retry_fails` (37 of 37 on 2026-11-27). |
| R-6c | **Leak guard (D-063, OD-34).** Godot reports leaks only at exit, after `RESULT`, on stderr, so `run.sh` now writes the runner's stderr to a file (printed after the run). Any "leaked at exit" or "still in use at exit" line fails `--strict` (`FAIL leaked at exit under --strict (D-063): ...`) and is a WARN otherwise. Self-test cases `r6_leak_fails_strict` and `r6_leak_warns_without_strict`. **Since 65b154f** the engine's exit report can't hide `RESULT`: Godot 4.7.2 can print a leak line on stdout after `RESULT` ("39 RID allocations of type ... DummyTexture ... were leaked at exit"), which made `run.sh` say "no RESULT line" and fail even a non-strict run. `runner_last_line()` skips lines that match `EXIT_REPORT_RE`, and the leak guard judges them. Any other line after `RESULT` still fails (`r6_output_after_result`). Cases `r6_leak_on_stdout_fails_strict` and `r6_leak_on_stdout_warns_without_strict`: both WRONG with the old `run.sh`, both right with the new one. |
| R-7 | User args after `--`: `--filter=<substring of file::test>`, `--seeds=<n>` (default 100) and `--shard=<i>/<n>` (OD-57, 1 <= i <= n; anything else fails with "--shard needs <i>/<n> with 1 <= i <= n"). `--update-golden` is refused when `CI=1`. Any other argument fails the run. Every test file is loaded before filtering, so a filter never hides a broken file. With `--shard`, a file is loaded only by its own shard, so a broken file fails exactly one shard (and also the sharded run's perf-alone process, which loads every file under its filter). |
| R-8 | Loads every `.gd` under `res://src/` and fails on any that can't instantiate (LINT-03, `tests/lint/test_lint_03_typing.gd`). |
| R-9 | `run.sh --selftest` runs each case in `tests/runner_selftest/cases/` as a throwaway project through `run.sh`'s own judge, and checks both the outcome and the reason (`expect_output`). 47 cases (47 of 47 on 2026-12-22, "RUN: PASS selftest: 47 of 47 cases came out as expected", about 102 s; Phase 8 added `lintnet_planted_src`, `lintnet_planted_native`, `lintnet_plugin_without_source` and `lintcolor_planted`, each of which must fail and name the planted file and line). 43 cases (43 of 43 on 2026-12-22 with the sharded `run.sh`, "RUN: PASS selftest: 43 of 43 cases came out as expected", 1 min 53 s; Phase 7 added `r7_shard_bad_arg` and `r7_shard_runs_its_share`). 41 cases (41 of 41 on 2026-12-19, "RUN: PASS selftest: 41 of 41 cases came out as expected"; 39 on 2026-11-27, plus R-6c's two stdout cases in 65b154f). The two added in Phase 3 run a stand-in engine, `tests/runner_selftest/fake_godot_abort.sh`, whose `--import` dies like the crash above: once (retried, then passes with the WARN) and twice (fails with "crashed again"). The original 33: a positive control, a parse error, an untyped declaration, a non-TestCase file, an empty suite, a null call, `push_error`, a failed `assert`, an error in a test's `_init`, 0 checks, skips (counted, can't hide a failure, fail under `--strict`, milestone gate), a hang, no tests, a runner parse error, a runner exiting 0 with failures or 1 without, output after `RESULT`, the filter (and that it can't hide a parse error), `--update-golden` under `CI=1`, an unknown argument, a fresh checkout and a stale `.godot/` (each also run without `--import` to prove R-0 is what makes it come out right), and planted LINT-01 and LINT-03 violations plus a clean near-miss file. |
| R-10 | Tests that need T1 code call `require(&"<milestone>")` and SKIP until T1 lists that id in `Milestones.LANDED` (`src/core/milestones.gd`). Stubs from the contracts commit skip instead of failing, and each test turns on in the commit that makes its code real. Ids: `contracts`, `m2_sim`, `m3_clock`, `m4_save`, `m5_catchup` (`tests/lib/t1_api.gd`). QA only: `QA_FORCE_MILESTONES=m3_clock,m4_save tests/run.sh` runs gated tests early to report problems to T1. Never set it in CI or in a green-run report. |
| R-11 | **Each checkout has its own `user://` (QA-P6-48, 9696656).** Every worktree has the same project name, so runs in two worktrees at once shared one `user://`. On macOS Godot ignores `XDG_DATA_HOME` (checked on 4.7.2), so each Godot call `run.sh` makes gets `HOME=<checkout>/.godot/qa_home`. That folder's `Library/Application Support/Godot` links every entry of the real one (editor settings, export templates) except `app_userdata`. Elsewhere `XDG_DATA_HOME` does the same. Child processes inherit it, the lints keep the real `HOME`, nothing tracked changes, and the game's real folder is never touched. The `== godot tests` heading names the folder. `tools/qa/layout_matrix.sh` (windowed) still uses the real folder, so it shouldn't overlap other runs. |

---

## 2. Strategy by layer

| Layer | What it proves | How | Runs | When |
|---|---|---|---|---|
| L1 Lint and static | `CLAUDE.md` hard rules, the Bus contract, D-102 | LINT-01 to LINT-11, LINT-13, LINT-14, LINT-16 | headless | every commit |
| L2 Pure sim unit | Equations, derivation, readouts, `VisualMapper`, `Forecast` | runner | headless | every commit |
| L3 Golden scenarios | Scientist vectors, designer BT targets | runner, 100 seeds (1,000 nightly) | headless | every commit |
| L4 Property | Invariants over random schedules | seeded generators | headless | fast set every commit, long set nightly |
| L5 Save | Durability, migration, fallback | `SaveStore(base_dir)` plus `fault_point` | headless | every commit |
| L6 Clock | Elapsed time, re-anchoring, local time | `FakeClock` | headless | every commit |
| L7 Integration | Action, state, `VisualParams`, journal, events, save | `Session` with fakes, no rendering | headless | every commit |
| L8 UI scripted | Flows, tap budgets, routing, layout rules | scenes plus `Input.parse_input_event()`, mounted under a **fixed-size root Control** (for example 390 × 844 or 360 × 640) owned by the harness, never anchored to the window | headless (OD-11, verified) | every commit |
| L9 Visual capture | The look vs. the references | `--capture=<png>` with `time_override`, then review | Mac windowed | each milestone and art change |
| L10 Performance | Frame, catch-up and save cost | `--perf-log=<csv>` | Mac (estimate), simulator (estimate), device later | each milestone |
| L11 Manual | Feel, delight, device-only behavior | §6 checklists | Mac, simulator, device later | each milestone |

**Proposed test layout** (QA owns it in Phase 2):
- `tests/run_tests.gd`, `tests/run.sh`, `tests/runner_selftest/`
- `tests/unit/<track>/**` belongs to each implementation track (for example `tests/unit/sim/` to T1, architecture §14.1). QA owns everything else under `tests/`.
- `tests/golden/` (`vectors.json`), `tests/property/`
- `tests/save/`, `tests/clock/`, `tests/integration/`, `tests/ui/`, `tests/lint/`
- `tests/visual/` (plus `approved/<renderer>/`), `tests/perf/`
- `tests/fixtures/`, with saves in `tests/fixtures/saves/` (data-models §9.5). Synthetic data only, because the repo is public. Hand-written fixtures may be a bare payload with no header (`--fixture=` and `load_from_path()` accept that in debug builds). The `saves/v<N>_*` migration fixtures stay full files.

### 2.1 Pure sim unit tests (L2)

- **Temperature response:** `ferm(T)`, `dec(T)` and `mold_t(T)` at 0 to 40 °C in 1 °C steps equal spec §3 within 1e-9 relative. `mold_t` ≥ 0 everywhere, and `dec` > 0 (1.6 at 40 °C). `T_env` outside 0 to 40 is clamped.
- **Step procedure:** one test per spec §7 numbered step, in order:
  - rates use the start-of-step state and `temp_c`
  - clamp
  - `moldy` latch
  - `peak_rise` from the new rise
  - `peak_rate` from the pre-clamp step-2 rate
  - `temp_c`
  - `since_feed_s += 60`
- **Thermal lag:** `temp_c` approaches the location temperature with the spec's 1.5 h constant, with no overshoot.
- **Feed math:**
  - Food, populations and acid after a feed follow spec §6 dilution for 1:1:1, 1:2:2 and 1:5:5 (slice presets), plus 1:10:10 and 1:50:50 (sim-level, for P2).
  - A feed multiplies `mold_risk` by 0.3 and resets `starved_h` and `dryness` to 0.
  - One `sim_rng` draw per feed, stored as `feed_u` in [0, 1). `feed_jitter = 0.95 + 0.10 × feed_u` (spec §17). Never `randfn`.
- **Derived discard** (game-mechanics §2.3): `keep_g = round(150 / (1 + f + w))`, `flour_g = keep_g × f`, `water_g = flour_g × hydration / 100`. Expected: 1:1:1 gives 50/50/50 (150 g), 1:2:2 gives 30/60/60 (150 g), 1:5:5 gives 14/70/70 (154 g, flour and water rounded to 5 g).
- **Derivation thresholds** at value − ε, value and value + ε (§4.1), including every rise-phase rule in spec §12.1.
- **Precedence:** every pair of overlapping states. Spec §12.2 order: `moldy` > `unhealthy` > `dormant` > `hungry` > `recovering` > rise phases.
- **Feed timing class** (game-mechanics §2.4):
  - `freshly_fed`, `developing`, `active` → `early`
  - `near_peak`, `at_peak`, `collapsing` → `on_time`
  - `hungry` → `late`
  - `dormant`, `recovering` → `very_late`
  - `unhealthy` → `rescue`
  - `moldy` → no feed
- **`SmellModel.read`:** each spec §13 formula at its breakpoints.
  - Display the top 3 with intensity ≥ 0.15, and `musty` always first.
  - Words: faint from 0.15, clear from 0.35, strong from 0.7.
  - `moldy` gives `{musty: 1.0}` only.
- **`Inspection.read`:** every spec §14 key at its thresholds. Some examples:
  - `height` (spec §14, final): `at_mark` < 1.1, `a_little` < 1.5, `nearly_doubled` < 1.85, `doubled` < 2.4, `more_than_doubled` from 2.4. Trend: `rising`, `falling` or `steady`. `streak_line` when `peak_rise − rise` ≥ 0.2. (This line had the draft bands until 2026-11-27; `property/inspection_rules` tests the spec's.)
  - `surface`: hooch bands at 0.1, 0.4 and 0.8. `skin` at dryness 0.3, `crust` at 0.7. `fuzzy_spots` **only** when `moldy`.
- **`VisualMapper.from_state(state, env)`:** golden table, purity and continuity (PROP-10, PROP-11).
- **`Forecast.peak_window`:** simulated with jitter 0.95 and 1.05, up to 48 h. It returns no window for `dormant`, `unhealthy`, `moldy` and `hungry`.

### 2.2 Golden scenario tests (L3)

- Spec §18 vectors **V1 to V17** are transcribed into `tests/golden/vectors.json`, starting from the `MATURE` fixture. Each has inputs, checkpoints and ranges. Every row is tuned unless spec §15 names a source.
- **Tolerance:** the spec's ranges already cover jitter from 0.95 to 1.05. On top of that, allow ±0.3 h on times and ±0.05 on rise for float drift (spec §18).
- Every vector runs for every seed: 100 per commit, 1,000 nightly. The spec says every vector holds for every seed.
- A failure prints the vector id, seed, checkpoint, variable, range and actual value.
- **Cross-platform floats:** runs on the same platform are bit-exact (V17). Across CPUs, `exp` and `pow` can differ in the last bits, which the drift allowance absorbs.
- **Reference model:** `tools/sim-reference/sim.py` (spec v1, §7 step order).
  - `sim.py vectors` checks every §18 range plus drift, prints one FAIL line per miss, and exits 1. **QA ran it: 243 checks, 0 failed, exit 0.**
  - **Mutation check (QA, on a scratch copy):** `mu_y` +10% alone fails 18 checks with exit 1, so the checks catch a real change.
  - It's the gate for every spec knob change (spec §19). It runs in CI wherever `python3` is available, and in Phase 2 it moves into `run.sh` as an optional step.
- **DIFF-01 (differential test):** `python3 -I tools/sim-reference/sim.py trace OUTDIR` writes T01 to T24 plus `manifest.json`.
  - 24 schedules, 3,988 hourly rows, about 3 MB.
  - Every event carries an explicit `feed_u`, so no RNG is involved.
  - The coverage includes fridge round trips, location moves mid-rise, stir-in, a refused feed on a moldy starter, and the 0 °C and 40 °C domain edges.
  - **QA ran it twice: exit 0, and the two outputs were byte-identical.**
  - In Phase 2 the traces are committed to `tests/golden/reference_traces/`. Only the scientist regenerates them, and only when the spec changes.
  - The GDScript sim replays each schedule and must match every stored field, `state`, `rise_phase` and `dormant_cause` at every hourly row: `|a − b| ≤ 1e-9 × max(|a|, |b|) + 1e-12`. Labels may differ only within one 60 s step of a transition in the reference trace.
  - The port must repeat the reference's exact operations (plain multiplication for integer powers, `log(x) / log(3)`, as listed in the README).
  - This catches port bugs the range-based vectors would miss.
- Vectors **V18** (1:2:2 at 22 °C, `at_peak` starts at 8.0 to 8.4 h) and **V19** (1:5:5 at 22 °C, 10.75 to 11.4 h) back BT-1, BT-2 and BT-17. **V20** covers stir-in.
- **Definitions (spec §18):**
  - "Peak" is the max-rise time. `at_peak` starts 0.05 to 0.15 h earlier, and V1 to V3, V18 and V19 give both.
  - "About X" means X ± 5% plus drift.
  - V5 and V6: three conversion feeds 12 h apart at 22 °C, then the identical 4th feed is t = 0.

### 2.3 Property tests (L4)

Generators produce random schedules: slice feeds, plus sim-level feeds (keep 1 g and up, any ratio up to 1:50:50), location changes, and gaps from 1 min to 14 d. The seed and a shrunk schedule print on failure.

| ID | Property | Pass condition |
|---|---|---|
| PROP-01 | One long catch-up equals many short sessions | `CatchUp.run` over D, vs. 2 to 500 random sessions summing to D (session lengths not multiples of 60 s), D ≤ 14 d. **Exact equality** of the serialized payload, excluding `meta`, because `saved_unix` and `save_count` legitimately differ. Architecture §5.1 and spec §16 / V17: a fixed 60 s Euler grid aligned to Unix time, and actions apply at `grid(now)`. |
| PROP-02 | Determinism | The same save, seed and action log give byte-identical payload text (excluding `meta`), including with a save and load midway. |
| PROP-03 | Ranges (spec §1) | After every step of 10,000 schedules, the ranges below hold. No NaN, no INF. |
| PROP-04 | Mold only from its causes | `mold_risk` never rises unless `food` < 0.10 **and** `starved_h` > 24 weighted hours (spec §10). Any schedule with a feed at least every 24 h at ≤ 24 °C keeps `mold_risk` at 0. |
| PROP-05 | Mold is latched | Once `moldy`, every later action and any elapsed time keeps it `moldy`. |
| PROP-06 | Temperature order | Time to peak for 1:1:1 falls from 12 °C to the spec §3 optimum, then rises. Sampled every 1 °C. The V2 and V12 anchors: 20 °C 7.1 to 7.4 h, 28 °C 4.6 to 4.8 h, 32 °C 4.5 to 4.6 h, 35 °C 5.0 to 5.2 h. |
| PROP-07 | Ratio order | At 24 °C: 1:1:1 < 1:2:2 < 1:5:5 < 1:10:10 < 1:50:50. |
| PROP-08 | Feeding never hurts | Feeding any non-moldy starter lowers `mold_risk` or leaves it unchanged (L-9). |
| PROP-09 | Closed vocabulary | The state is always one of the 11 canonical ids, and smell descriptors come from the spec list. |
| PROP-10 | Visual continuity | With no action, each `VisualParams` field changes by at most its art-direction §8 `max_delta` per 60 s step (for example rise 0.02, dome 0.03, hooch_depth 0.02). `peak_line` never decreases within a cycle. The mold field stays 0 except its latched 2 s fade-in. Feeds and `moldy` entry are exempt. The view adds 1.5 s smoothing on top (a capture check, not a sim check). |
| PROP-11 | `VisualMapper` purity | The same state and environment give identical `VisualParams` on two calls and after a save round-trip. |
| PROP-12 | Event determinism | The same save and clock schedule give the same events (id, time, tier). |
| PROP-13 | Events consume no RNG | `EventRules.evaluate(ctx)` takes no RNG. Adding or removing any event rule leaves every starter variable and `sim_state` byte-identical (architecture §7). |
| PROP-14 | Maturity only grows | `maturity` never decreases (spec §1). |
| PROP-15 | Cover and container touch only dryness | Two runs that differ only in `cover` or `container` are identical in every field except `dryness` and `mold_risk`. The mold speed ratio is ≤ 1.4 (spec §2.2). |
| PROP-16 | Mold signs only at `moldy` | Unless `moldy`, the mold-spot and tint `VisualParams` fields are 0, `surface` never returns `fuzzy_spots`, and no copy key from the moldy set is shown (spec §10 safety guarantee). |

**Ranges** (spec §1):

| Variables | Range |
|---|---|
| `food`, `food_at_feed`, `acid`, `hooch`, `dryness`, `maturity`, `mold_risk` | 0 to 1 |
| `vigor`, `vigor_at_feed` | 0.15 to 1 |
| `yeast`, `lab` | 0.001 to 1.5 |
| `rise`, `peak_rise` | 1.0 to 3.0 |
| `peak_rate` | ≥ 0 |
| `starved_h` | 0 to 336 |
| `temp_c` | 0 to 40 |
| `mass_g` | ≥ 1 |
| `culture_hydration` | 40 to 200 |
| `feed_u` / `feed_jitter` | 0 to 1 / 0.95 to 1.05 |
| `flour_mix` | shares sum to 1 ± 1e-9 |
| `since_feed_s` | ≥ 0 |
| `moldy` | once true, always true |

### 2.4 Save tests (L5)

Layout is per data-models §9.
- Files in `user://saves/`: `save.json`, `save.tmp` and `save.prev`.
- Line 1 is a header (`bytes`, `format`, `sha256`, `version`), then the payload bytes.
- Load order: `save.json`, then `save.tmp`, then `save.prev`.
- Settings live apart, in `user://settings.cfg`.

| ID | Given / When | Then |
|---|---|---|
| SAVE-01 | 1,000 random valid states are saved, then loaded | Deep-equal, bit for bit, including RNG strings, the journal, the event ledger and `meta`. Floats are stored as hex bit patterns (OD-18), so no tolerance. |
| SAVE-02 | Any save | The header parses. `sha256` and `bytes` match the payload bytes. The payload is sorted, full-precision JSON on one line. |
| SAVE-03 | `save.json` has a wrong sha256 or byte count | `save.tmp`, else `save.prev`, loads. The bad `save.json` is moved to `quarantine/` at load time, byte-identical, never deleted (data-models §9.4). |
| SAVE-04 | `save.json` truncated at 0, 1, 50% and len − 1 bytes, or the header line only | Same as SAVE-03. |
| SAVE-05 | Binary garbage, a JSON array, missing fields, wrong types (`"rise": "high"`), `NaN` text, a wrong `format` | Same as SAVE-03. No crash. |
| SAVE-20 | Every corrupt case in SAVE-03 to SAVE-05 and SAVE-10 | **0 logged engine or script errors** (the R-3 Logger count). The loader must use `JSON.new().parse()` and `typeof()` checks, not `JSON.parse_string()` or typed assignment, which log errors (architect ran this, data-models §1 and §9.4). Catches a loader regression. |
| SAVE-06 | All candidate files are bad | First, every candidate moves to `user://saves/quarantine/<unix>_<name>`, keeping the newest 5 sets. Then a new starter with `meta.recovered_from = "quarantine"` and a calm notice. The quarantined bytes equal the originals. 6 failures in a row leave exactly 5 sets. (data-models §9.4) |
| SAVE-07 | No save files | First-run flow. |
| SAVE-08 | `fault_point` = `before_tmp_write`, `mid_tmp_write`, `before_rename`, `after_rename` | The next load gives exactly the old or exactly the new state. For `after_rename`, `save.tmp` loads (the new state) and is renamed to `save.json` at once, so after the load `save.json` holds the new state. Never a mix, never a new starter. |
| SAVE-09 | A write error (disk full) | The old files are unchanged. The in-memory state is kept. `save_failed(reason_key)` fires once. The next trigger retries. |
| SAVE-10 | `version` > CURRENT | Moved to quarantine, never overwritten. The next candidate loads. |
| SAVE-11 | Migration | Every released version keeps `tests/fixtures/saves/v<N>_*.json` forever. Each one loads, migrates and equals the expected current-version payload. Fixtures are never edited. |
| SAVE-12 | Triggers: each action, each state-id change, every 10 min in the foreground, `APPLICATION_PAUSED` (2015), `FOCUS_OUT` (2017), `WM_CLOSE_REQUEST`, Android back with no sheet open | Each produces a write with a newer `saved_unix` and a higher `save_count`. |
| SAVE-13 | A synthetic year: 2 feeds a day, every event, every smell and inspect | Size ≤ 128 KB, flat once the journal is full. Write < 10 ms (Mac estimate, architecture §11; PERF-04). The journal holds at most 400 entries and at most `JournalEntry.BYTE_CAP` (102,400) saved bytes, whichever binds first (T1, 9551f26: without the byte cap, the save passed 128 KB by day 120). Drop order: `state_change` first, then inspect and smell, then the oldest of any kind. `memorial` and `milestone` entries are never dropped (data-models §6). |
| SAVE-14 | `rng.sim_state` near 2^63 (the save's `rng` section holds only `sim_seed` and `sim_state`) | Round-trips as a string. Restore sets `state` only, never `seed` after `state` (that resets the stream, architect ran this). 3 straight feeds equal 1 feed, save, load, 2 feeds. |
| SAVE-15 | A fixed fixture | Fixed sha256 (golden). |
| SAVE-16 | Killed during catch-up, before the post-catch-up save | The relaunch catches up again from the same file, to the same result. |
| SAVE-17 | `save.json` corrupt, `save.prev` good. Load (from prev), save, then corrupt the new `save.json`. | The next load still finds a good file. The untrusted `save.json` is quarantined, never rotated into `save.prev` (data-models §9.3, fixed after this finding). |
| SAVE-18 | A corrupt save, or a corrupt `settings.cfg` | Each failure leaves the other file untouched. |
| SAVE-19 | Android emulator | `DirAccess.open(base).rename()` overwrites atomically. Android phase (D-054), because it's unverified on Android (architect). |
| SAVE-21 | **A real kill mid-save (Phase 5).** A second Godot process (`tests/save/save_loop_child.gd`) saves about 100 KB in a tight loop through the real `SaveStore`; the test SIGKILLs it after 1 to 5 finished saves plus 0 to 6 ms, then loads the folder as the app does. `max(6, seeds/16)` rounds, so 6 per gate and 62 at `--seeds=1000`. | Every round loads with 0 quarantined. The loaded count is the last finished save or the one being written, never older, and the next round starts from it. Each kill is classed by where it landed. **Measured (Mac estimate, 2026-12-03):** 6 rounds pass in 2.8 s; 62 rounds pass in 18.3 s (52 between saves, 4 mid tmp write, 3 with the tmp written before the rotate, 3 after the rotate before the rename). A mutant that writes straight to `save.json` fails at round 6 ("save.json (106496 bytes, bad)"). The device version is AC-31.6 (MAN-P5.4). |
| SAVE-22 | **An old `settings.cfg` with `text_scale` (Phase 8, architecture §18.4, AC-45.3).** A fixture `settings.cfg` written by Phase 7 (`text_scale = 1.5` beside the other keys), loaded by a build after T1 removes `SettingsStore.text_scale` | It loads quietly: `load_settings()` returns OK, 0 logged errors and 0 warnings (the R-3 count), every other key keeps its value, and nothing reads 1.5 as a text step (the step comes from the system, `TextSizeMap.step_for()`). The key is still in the file until the next `save_settings()`, and gone after it (D-081's pattern). `save.json` is untouched throughout |

**SAVE-20 without the noise (Phase 5).** Godot 4.7.2 prints every invalid UTF-8 decode as a "Unicode parsing error" through `Logger._log_message`, not `_log_error`, so the R-3 count can't see it, and `Engine.print_error_messages = false` would also hide real errors from the loggers (probed, rejected). The decodes that printed about 300 lines now run in a child process (`tests/save/utf8_probe_child.gd` through `tests/lib/qa_child.gd`), which captures its own output. The test asserts the child's summary: exit 0, 0 logged errors, at least 100 Unicode lines seen, 5 cases run, including the real `SaveCodec.decode` on a header line that starts with `{` and then turns to garbage. Gate stderr: 0 Unicode lines (was 307).

### 2.5 Clock tests (L6)

Rules are from architecture §5.3, with `gap = sim_time_unix − now` and `CLOCK_REANCHOR_GAP_S = 21600`, which tests read from `src/core/time_policy.gd`.

| ID | Scenario | Expected |
|---|---|---|
| CLK-01 | Close at T, open at T + 8 h | 480 steps. `simulated_s` = 28,800. |
| CLK-02 | Open at T + 30 d | `simulated_s` = 14 d. `capped = true`. `sim_time_unix` = `grid(now)`. The summary says the time was long. |
| CLK-03 | Open at T − 1 h | 0 steps. The anchor is kept. The state is unchanged. No repeated events or journal entries. |
| CLK-04 | Close at T, open at T − 1 h, then open at T + 2 h | 2 h simulated in total. |
| CLK-05 | The clock jumps 5 years ahead, the app opens (capped at 14 d), the clock is corrected (gap > 6 h, so it re-anchors), then the app opens 1 h later | The last launch simulates 1 h. `reanchored = true` once. `meta.clock_reanchors` = 1. |
| CLK-06 | The local offset changes by +3600 and by −3600 (DST) | Sim results are byte-identical to a fixed-offset run. Quiet hours follow wall time. No nudge is created twice in the repeated hour. Caps count per local date (23 h and 25 h days). This holds in live play, where the offset is read every tick. **Catch-up:** one offset, read at resume, applies to the whole window, so quiet hours before a DST change inside it can be 1 h off (architecture §5.4, accepted limit). The test asserts exactly that documented behavior. |
| CLK-07 | The offset changes from UTC−5 to UTC+9 mid-day | The sim is unaffected. In live play, quiet hours and the 08:00 deferral use the new offset from the moment of the change. In catch-up, the offset read at resume applies to the whole window (same accepted limit as CLK-06). |
| CLK-08 | Elapsed is 14 d − 60 s, exactly 14 d, then 14 d + 60 s | `simulated_s` = min(elapsed, 14 d). Events exist only inside the simulated window. |
| CLK-09 | Foreground: the wall delta exceeds the monotonic delta by 299 s, then by 301 s | 299 s: the wall delta is used. 301 s: the monotonic delta only. |
| CLK-10 | The feed sheet is open, then the app is backgrounded for 8 h | On resume, catch-up runs first. The sheet's preview updates or the sheet closes (TBD-UX). The feed applies on Mix at `grid(now)`. Exactly 1 feed. |
| CLK-11 | 20 background and foreground cycles in 2 s | Simulated time equals wall time. No duplicates. `on_background()` is idempotent. |
| CLK-12 | The device clock reads 1970 after a battery drain | gap > 6 h, so it re-anchors with the state unchanged. Correcting the clock later credits that gap, capped at 14 d (see CLK-17). |
| CLK-13 | Debug time scale | `DebugClock` is constructed only when `OS.is_debug_build()` (LINT-10). The release-export run is AC-35.5 (`tools/qa/release_flags_check.py`, Phase 7: a release build reads SystemClock with `--time-scale=600`). |
| CLK-14 | App open 3 h with the clock running | Byte-identical to closed for 3 h (PROP-01). |
| CLK-15 | Dec 31 to Jan 1, and Feb 29 | The quiet window crosses midnight. Daily caps reset at local midnight. |
| CLK-16 | gap = 21,600 s, then 21,601 s | 21,600: hold the anchor. 21,601: re-anchor. |
| CLK-17 | **Known limit:** the clock is set back 2 d (re-anchor), the player plays 1 h, then the clock is corrected | The next launch credits about 2 d. That's accepted (architect ADR-006). The test asserts the credit is ≤ 14 d and needs a backwards jump > 6 h. |
| CLK-18 | Mix at `grid + 59 s` | The feed applies at `grid`. The journal records the real `at_unix`. Two feeds in the same minute apply in order at the same grid point. |

### 2.6 Integration (L7)

`Session` with `FakeClock`, a temp `SaveStore`, a seeded `sim_rng` and no rendering.

**The harness** (`tests/integration/slice_harness.gd`, Phase 3). One `SliceHarness` is one simulated phone: a `FakeClock`, a temp save folder with its own `settings.cfg`, and the real `GameSession` node in the scene tree. Tests extend `SliceCase` (`tests/integration/slice_case.gd`), which frees every phone after each test.

| Call | What it stands for |
|---|---|
| `seed_save(starter, env, rng_seed)` | A complete, valid `save.json` (all 8 sections), so the normal launch path loads it. The seed fixes the one draw per feed. `first_draw(seed)` predicts it, and `seed_for_draw(0.5)` finds a seed that matches the reference model's `feed_u` 0.5. |
| `launch()` | `Main`'s path through `Session.start()`: `setup()` with the fakes, `load_settings()`, `boot()`. The 60 s timer is replaced by `play()`. |
| `apply(action)` | A sheet's confirm button: `Session.apply()`. |
| `play(s)`, `play_irregular(s)`, `play_until(cond, max)` | The app open in the foreground, the grid timer ticking (irregular lengths, as a real timer drifts). |
| `close()` | Backgrounded (`on_background()` saves), then the process is gone. |
| `kill()` | The process dies with no warning: no background save. |
| `reopen_at(t)`, `resume_at(t)` | Close and launch at `t`. Background and resume the same process at `t`. |
| `store.fault_point` | Kills the next save midway (SAVE-08). |
| `heard` | Every script signal on `Session` and on the `Bus` autoload, in order, with the fake time. New signals from T1's contracts are recorded with no harness change. |

Rules: synthetic data only (the starter is "Bramble", id `0123456789abcdef`). Integration tests gate on `require()` for T1's milestones (`m2_sim`, `m4_save`, `m5_catchup`, and `p3_contracts` for the Phase 3 API). Exact state comparisons use the saved payload text (floats in hex, D-040), never a tolerance.

**Proving the tests can fail.** On 2026-11-27, four mutants were planted in T1's code and run against the suite. Each was caught by the test meant to catch it: humidity taken from the caller (AC-06.1), an extra RNG draw per feed (AC-05.1), the 14-day hold not moving the clock (AC-09.1, 30 days), and state changes not journaled at launch (AC-04.2, AC-09.1). All four were reverted.

| ID | Action | Expected |
|---|---|---|
| INT-01 | `FeedAction` | Pipeline order is per architecture §4. When `action_applied` fires, the save on disk already contains the feed (save is step 8, before signals in step 9). `state_changed` carries `VisualMapper.from_state(state, env)`. One journal entry holds all the inputs. |
| INT-02 | `SetEnvironmentAction` | Same chain. The forecast is recomputed. |
| INT-03 | `SmellAction` | No sim variable changes. The readout is in `ActionResult.readout`. The journal is written once per descriptor per rise cycle (game-mechanics §4). |
| INT-04 | `InspectAction` for each slice kind | Same rules, and the readout comes from the state. |
| INT-05 | `on_resume()` after 25 h | `resumed(summary)`. Event times are real. `ReturnSummary.build` follows §4.2. Dropped items are in the journal. |
| INT-06 | `moldy`, then `DiscardStarterAction` | A memorial entry. The old journal is kept, and its entries keep the old `starter_id`. New entries get the new `starter_id`. The new starter starts clean. |
| INT-07 | A rejected action (Mix while `moldy`), with `FakeClock` frozen so step 1 sync can't advance time | `action_applied` reports rejected with a reason key. State, journal and save are byte-unchanged. |
| INT-08 | 100 pokes (`starter_tapped`) | The payload is byte-unchanged (UX §6: a poke never changes the sim). |

### 2.7 Lint and static checks (L1)

| ID | Check | Enforces |
|---|---|---|
| LINT-01 | `src/sim/**` has none of: `Time.`, `OS.`, `Engine.`, `randi(`, `randf(`, `randomize(`, `extends Node`, `Node.new`, `get_tree(`, `Input.`, `DisplayServer.`, `FileAccess`, `DirAccess`, `\bload(`, `preload(`, `tr(` (matches architecture §1) | Hard rule 1 |
| LINT-02 | **Superseded by LINT-NET (Phase 8, 2026-12-22).** It was listed as automated here, in AC-31.1 and in §3B.12, but no test ever implemented it (finding QA-P8-1). LINT-NET covers its list and architecture §18.1's | Hard rule 6 |
| LINT-03 | Every `.gd` under `src/` instantiates (R-8), with the project's warning-as-error settings | Hard rule 4 |
| LINT-04 | `.tscn` `text`, `placeholder_text`, `tooltip_text` and `accessibility_name` values are empty or a key matching `^[A-Z][A-Z0-9_]*$` (architecture §10, ADR-014). Every `tr()` key exists in `src/i18n/en.csv` (generated by narrative-designer from their docs) or in `pending_core.csv`, `pending_view.csv` or `pending_ui.csv`, with a non-empty `en` value. | Hard rule 3 |
| LINT-05 | Starter `set_shader_parameter` calls appear only in the `JarView` adapter that consumes `VisualParams` | Hard rule 2 |
| LINT-06 | **Safety copy** (prefixes from game-copy.md §16). Case-insensitive throughout. **Safety set** (`STATUS_MOLDY_`, `STATUS_UNHEALTHY_`, `SMELL_MUSTY_`, `SMELL_MOLDY_`, `INSPECT_*_MOLDY*`, `INSPECT_*_UNHEALTHY*`, `INSPECT_SURFACE_HOOCH_DARK_`, `EVENT_WARNING_SIGNS_`, `EVENT_MOLD_FOUND_`, `MOLD_`, `MEMORIAL_`, `NOTIF_WARNING_`, `REASON_MOLDY`, `REASON_NOT_MOLDY`): never "safe to", "still good", "scrape", "skim off", "just remove", "fine to use", "fine to eat", "ok to eat" or "okay to eat". **Must say "discard":** `STATUS_MOLDY_HINT`, `STATUS_MOLDY_TAP`, `SMELL_MOLDY_BODY`, `INSPECT_*MOLDY*_MEAN`, `MOLD_SHEET_BODY*`, `MOLD_FEED_BLOCKED`, `REASON_MOLDY_LOCKED` (game-copy §16, narrative's copy pass 2026-11-26), and `EVENT_MOLD_FOUND_JOURNAL_BODY` (added 2026-11-27 with the scientist-approved mold journal copy; mirrored in `check_copy.py` `MUST_DISCARD`). **Hunger set** (`STATUS_HUNGRY_`, `STATUS_DORMANT_STARVED_`, `SMELL_ACETONE_`, `SMELL_ALCOHOL_`, `SMELL_STRONGLY_ACIDIC_`, `EVENT_HOOCH_FORMING_`, `EVENT_HUNGRY_AGAIN_`, `EVENT_FIRST_ACETONE_`, `INSPECT_SURFACE_HOOCH_`, `INSPECT_*_HUNGRY*`, `FEED_HOOCH_`, `GLOSS_HOOCH`): never "danger", "unsafe", "toxic", "sick", "poison", "throw it out" or "throw away". **Any key:** never "probiotic", "gut health", "health benefit" or "cure". `run.sh`'s copy lint runs narrative's `check_copy.py` over the docs and the three `pending_*.csv` files ("pending CSVs" in its OK line), so placeholder rows are checked too. | Safety rules, hard rule 5 |
| LINT-07 | Nothing tracked matches `*.keystore`, `*.jks`, `*.p12`, `*.mobileprovision`, `*.pem`, `export_credentials.cfg` or `.env*`. `.godot/` and `*.translation` are untracked. | Hard rule 10 |
| LINT-08 | No U+2014 (em dash) in `src/i18n/*.csv` | Style |
| LINT-09 | The code's state, action, flour, location, container, cover and inspection-kind constants equal the `vision.md` lists | Canonical ids |
| LINT-10 | `DebugClock`, the F3 overlay, T2's `DeviceProbe` (Phase 5, b0d5bbe) and dev flags (`--fixture`, `--time-scale`, `--perf-log`, `--capture`, and from Phase 5 `--qa-save-loop`) are reachable only behind `OS.is_debug_build()`. Every flag goes through `DevFlags.parse()`, which returns nothing in a release build. Phase 5 adds a check that `start_qa_save_loop()` returns at once in a release build (it runs once the hook exists; a mutant without the guard fails it). 6D added `--qa-hand-feed`, `--max-fps` and `--ignore-focus-loss`; Phase 8 adds `--share-nudge-in=<s>` (T1's ade5b36, P8-Q1). `tools/qa/release_flags_check.py` (AC-35.5) runs each flag alone and all at once in the macOS release and debug templates, with each flag's debug control. QA's run on `qa-p8-w2` (f4be8c7, Phase 8 wave 2, about 100 s): "LIVE debug --share-nudge-in: flag_share_nudge_in_s=120, share_nudge_in=120", "INERT release --share-nudge-in: same line as no flags", "RELEASE_FLAGS_RESULT: PASS (9 flags, 0 failures; Mac, macOS 4.7.2.stable templates)" | Vision time rules |
| LINT-11 | No key is duplicated across `en.csv` and the three `pending_*.csv` files. On 2026-11-27 (after T1's contracts) all three pending files are header-only, and `en.csv` has 657 strings. | Track separation (ADR-014) |
| LINT-12 | At the Phase 3 exit and before any release, all `pending_*.csv` files are empty, so no placeholder copy ships | Hard rule 3 |
| LINT-13 | Every Bus signal named in `src/**` (`bus.connect`, `bus.emit_signal` and `bus.has_signal` with a `&"name"`, and the `_bus_emit` and `_bus_emit2` helpers) is declared in `src/core/bus.gd`, and every emit passes the declared number of arguments. The code reaches the Bus by name, mostly behind `has_signal`, so a typo or a one-sided rename fails silently (QA-P5-7 was a break at this seam). `tests/lint/test_lint_bus_names.gd`, added 2026-12-05, with a self-check that feeds it 5 mutants (a misspelled name, a wrong arg count on each emit form, an undeclared name behind `has_signal`) and a non-Bus `connect` that must stay quiet. QA's runs on 14d58c6: "67 Bus uses by name in 172 files, 19 signals declared", "RESULT: 2 passed, 0 failed, 0 skipped" (2.2 s). Two real mutants, `world.gd` connecting `&"feed_skip"` and `ui_root.gd` emitting `feed_skipped` with an argument, fail it with "res://src/ui/ui_root.gd:1010 _bus_emit(&"feed_skipped"): passes 1 args, the Bus declares 0" and "res://src/view/world.gd:125 bus.connect(&"feed_skip"): no signal "feed_skip" on the Bus", then "RESULT: 0 passed, 1 failed, 0 skipped" | The Bus contract (architecture §3) |
| LINT-16 | No `src/**` code outside `src/view/orbit_camera.gd` calls `project_ray_normal(` or `project_local_ray_normal(` (comments and strings skipped). The failure names `OrbitCamera.ray_normal()` and D-102. A second test proves the scan catches a call and skips comments and strings. `tests/lint/test_lint_16_screen_rays.gd` | D-102: in Godot 4.7.2 Camera3D's own ray ignores the frame shift's frustum offset, so taps landed about 34.5 pt above the finger from Phase 3 to T2's 274e3f6 |
| LINT-NET | **Phase 8 (D-128, architecture §18.1).** `tests/lint/test_lint_net.gd`, 6 tests. (1) `src/**` (`.gd`, `.tscn`, `.tres`, `.cfg`) and `project.godot`, comments stripped and strings kept: no `HTTPRequest`, `HTTPClient`, `StreamPeerTCP`, `StreamPeerTLS`, `PacketPeerUDP`, `UDPServer`, `TCPServer`, `WebSocketPeer`, `WebRTC*`, `ENet*` or `JavaScriptBridge` (§18.1's list), plus QA's `PacketPeerDTLS`, `DTLSServer`, `UPNP*` and the `IP` singleton (`IP.resolve_hostname()` does a DNS lookup). It fails under 100 files, so an empty scan can't pass. (2) `native/**` source and config (`.m`, `.mm`, `.h`, `.c`, `.cpp`, `.swift`, `.gdip`, `.plist`, `.sh` and more; `QaCode.find_all` doesn't skip `.gdignore` folders), `//` and `/* */` comments stripped: no `NSURLSession`, `NSURLConnection`, `CFNetwork`, `Network/`, `nw_` (§18.1's list), plus QA's `@import Network`, `@import CFNetwork` and Swift `import Network`, and since P8-Q3 (tech-architect's ruling, 2026-12-23) `WKWebView`, `SFSafariViewController`, `ASWebAuthenticationSession`, `openURL`, every `...WithContentsOfURL` reader, and QA's Swift `URLSession`. The same rules read the vendored notification plugin's native source under `third_party/` (13 files on 2026-12-22, 2174f94), and fail if none is found. One vendored line is allowed (`THIRD_PARTY_ALLOW`): the plugin's `openURL:` that opens iOS's own Settings page, keyed by file, rule and the whole line. `test_lint_net_third_party_allow_still_matches` fails if that line is gone or changed, so the allow can't go stale. (3) `ios/plugins/*.gdip` link no `Network.framework` or `CFNetwork.framework`. (4) If `ios/plugins/SourdoughIOS.gdip` ships, `native/ios/` must hold its source, so a binary can't land without the source the lint reads. (5) A self-check on planted lines and comments. Runner cases `lintnet_planted_src`, `lintnet_planted_native` and `lintnet_plugin_without_source` must fail with the planted file and line named. **Limit:** it reads source, not the compiled `.xcframework` (open item P8-Q2) | Hard rule 6 |
| LINT-COLOR | **Phase 8 (D-128, architecture §18.10 U0).** `tests/lint/test_lint_color.gd`. In `src/ui/**` outside `src/ui/theme/` (`.gd`, `.tscn`, `.tres`), comments stripped and strings kept: no `Color(`, no `Color.NAMED` constant, no `Color8`, no `Color.from_*()`, `Color.html()` or `Color.hex()` (QA's addition: they build a color without the constructor), and no 6-digit hex (`#3a5fcd`, also inside a string). The bare type name (`var c: Color`, `-> Color`, `is Color`) is allowed. The sanctioned paths are `UiPalette` roles, `UiPalette.faded()`, `UiPalette.NO_TINT` and `UiPalette.CLEAR` (T3a cleared every site in U0, e3a1804). Fails under 30 files. Runner case `lintcolor_planted` plants 5 kinds in `src/ui/hud/` and one in a `.tscn`, and checks a file under `theme/` isn't flagged | Rule 7 support: one palette, so the contrast test (U1, `test_palette_contrast.gd`) covers every color the UI draws |
| LINT-MASS | **Phase 8 wave 2 (P8-Q6, D-132; architecture §18.5: "QA's list gets a check").** `tests/lint/test_lint_mass.gd`, 3 tests. Every read of the jar's mass for capacity, room, weight or height goes through `Sim.jar_g()` or a reader built on it. (1) In `src/**/*.gd`, comments stripped and strings kept: no `.mass_g` read except in the 4 files that own the stored grams (`sim.gd`, `starter_state.gd`, `forecast.gd`, `peak_forecast.gd`, each with its reason in the test) or on a `StarterSnapshot` (its `mass_g` is `Sim.jar_g()`, D-132). The receiver's type comes from the enclosing function's parameters and declarations, then the class's `var` lines; an unknown receiver counts as raw. A plain write (`x.mass_g = ...`) isn't a read; `+=` and `==` are. No `mass_g` read by name (`get("mass_g")`, `["mass_g"]`). `JAR_CAPACITY_G` (an alias of `BRIM_G` through Phase 8) and `LEVEL_M_PER_G` (a linear height, so not through `JarFill`) only on their own `const` lines. No literal 200 on a line that names grams (an identifier ending in `_g`, or mass, capacity, brim, room, weight, gram). Fails under 150 files. (2) The merged readers still name what they read: `Sim.jar_g(` in `starter_snapshot.gd`, `feed_limits.gd`, `visual_mapper.gd` and `game_session.gd`; `JarFill.` in `visual_mapper.gd` and `jar_draft.gd`; `SimConstants.BRIM_G` in `jar_draft.gd` (`room_g()`) and `game_session.gd` (the repeat). (3) An in-memory self-check. Runner case `lintmass_planted` plants 5 raw reads (a stub `visual_mapper.gd`'s linear level, and a HUD file's raw read, read by name, `JAR_CAPACITY_G` and `200.0` room) beside stubs whose reads are allowed, and must name all 5 by file and line. **QA's runs (f4be8c7 on e8bfb45, Mac):** `tests/run.sh -- --filter=lint_mass` "RESULT: 3 passed, 0 failed, 0 skipped", 211 files scanned. Three real-tree mutants, reverted after: `level_m_of()` back to `s.mass_g * LEVEL_M_PER_G`, the repeat on `JAR_CAPACITY_G`, and `room_g()` on `200.0` each failed it by file and line ("res://src/sim/visual_mapper.gd:217 raw mass_g, LEVEL_M_PER_G", "res://src/core/game_session.gd:1468 JAR_CAPACITY_G", "res://src/sim/jar_draft.gd:316 200 literal"). `tests/run.sh --selftest`: "RUN: PASS selftest: 48 of 48 cases came out as expected". **Limit:** `src/` only; the tracks' tests may still read `JAR_CAPACITY_G` (`sim_constants.gd` keeps it for them) | Spec §23.2: the jar shows what is in it |

---

## 3. Acceptance criteria for the 12 vertical-slice items

Every Then is measurable. "Looks good" is never a pass condition. Slice scope comes from game-mechanics:
- Ratio presets 1:1:1, 1:2:2 and 1:5:5
- Flours `white_bread` and `whole_wheat`
- Hydration fixed at 100%, discard derived
- Locations `counter` 22 °C, `warm_spot` 26 °C and `fridge` 4 °C (spec §2.2)
- `loose_lid` and `classic_jar`, both fixed
- Inspect kinds `height`, `bubbles` and `surface`
- 6 events

### AC-01 A beautiful 3D jar

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-01.1 | The jar GLB in `assets/3d/` | Imported headless, and checked with `python3 art/blender/scripts/verify_glb.py` | The nodes in art-direction's mesh contract exist: `Jar_Glass`, `Starter_Body` (with UV2), `Starter_Liner`, `Jar_Lid_Loose`, `Jar_Lid_Tight`, `Cloth_Cover`, `Rubber_Band`, `Counter`, and the empties `StarterFloor` and `StarterRim`. Every mesh has normals and UV0. The checker exits 0. The checker also asserts each cover's visible set ≤ 16k. **QA re-ran it after the cloth rebuild: PASS, exit 0.** Visible sets: loose lid 13,568, tight lid 12,512, cloth 14,552. All variants: 18,680. | auto |
| AC-01.2 | The jar scene | Loaded | Glass draws back faces before front faces (render priority back < front, D-009). Every material inside the glass is opaque or alpha-scissor. | auto |
| AC-01.3 | Fixture `at_peak`, from the art-direction §7 preview pose: target (0, 0.105, 0), distance 0.58 m, pitch −15°, vertical FOV 33.4° (KEEP_HEIGHT), near 0.01 | 36 captures at 10° yaw steps across the yaw range | The reviewer finds 0 frames where the starter or liner draws in front of the near glass, 0 flicker between neighbors and 0 z-fighting at the rim. | capture + review |
| AC-01.4 | Mobile Tier A, Mobile Tier B, Compatibility Tier A, captured at the art-direction "preview pose" | Compared with `art/previews/jar_v0_<state>.png` and the per-state tells in `art-direction.md` "Reference renders" | art-director ticks all of MAN-01. The references are Blender Cycles renders, so a Godot capture must match the **tells**, not the pixels. Compatibility has no missing object and no black or magenta surface. | review |
| AC-01.5 | Main scene, idle, slice configuration (loose lid, no cloth) | `Performance` monitors | ≤ 16k rendered triangles. From the checker's per-node counts, jar_v0's visible set is 13,568. Fewer than 10 draw surfaces for the jar. Fewer than 30 draw calls total (architecture §11). | capture |
| AC-01.6 | Default pose, iPhone SE and 17 Pro Max sizes | Projected jar AABB | The jar is centered in the jar region (UX §2: between the HUD plate and the action bar) within ±4% of its height. It fills at least TBD-UX % of the region. | capture |
| AC-01.7 | The glass materials | Shader code is scanned, then "reduce effects" is toggled | The Tier A glass shader has no `hint_screen_texture`. Tier B is the only one that samples the screen. The toggle swaps the material, and no bool uniform exists for it. Compatibility always uses Tier A. | auto |

### AC-02 An animated starter

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-02.1 | Each non-moldy fixture, idle | Two frames 2 s apart | The mean absolute pixel difference in the starter region is ≥ 0.02% when alive, ≤ 0.40% for every fixture (calm), and ≤ 0.005% when still (art-direction §22; the capture setup and the classes are in §3A.14). | capture |
| AC-02.2 | 1:1:1 `white_bread` at 24 °C | Sim and mapper, 60 s steps, through peak and collapse | `rise` equals the mapper's output for the sim state at every step, rises monotonically to `at_peak`, and no field jumps more than `max_delta` per step. | auto |
| AC-02.3 | All 11 state fixtures | Mapped | These pairs differ in at least one `VisualParams` field by at least the visible delta (TBD-ART): `freshly_fed`/`at_peak`, `at_peak`/`collapsing`, `freshly_fed`/`hungry`, `hungry`/`unhealthy`, and `moldy` vs. every other state. The deltas are art-direction §22's, listed in §3A.14. | auto |
| AC-02.4 | Six rise-phase stills, no HUD, random order | Named by a reviewer who didn't build them | At least 5 of 6 are correct. | review |
| AC-02.5 | `moldy`, iPhone SE size, no HUD | Shown to 3 reviewers | 3 of 3 identify mold. art-director confirms it shows every `moldy` tell from `jar_v0_moldy.png` (stylized, not gross). | review |
| AC-02.6 | Reduce motion on | Any state | The sim-driven rise, bubbles and hooch still animate (UX §15). The decorative motion listed in UX §15 is off. | auto + capture |
| AC-02.7 | 60 s per state | Watched | Every MAN-02 item is ticked. | review |

### AC-03 Rotate and zoom

Input is injected with `InputEventScreenTouch` and `InputEventScreenDrag`. Numbers are from UX §6.

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-03.1 | Home pose | One-finger drag of N pt horizontally, then vertically | Yaw changes by 0.30° × N and pitch by 0.20° × N, each ±1%. | auto |
| AC-03.2 | Any pose | A 10,000 pt drag in each direction | While dragging, yaw and pitch never pass the limits plus the rubber band (yaw ±70° + 8°, pitch −5° to +35° + 5°). After release, they settle back inside the limits. These limits apply to free orbit only. Inspection presets may exceed them: the `surface` preset is at 76° pitch (78° if art-director reports a cap height under 34 mm; ux-design §10). At 60° the view went through two layers of glass. | auto |
| AC-03.2b | A one-finger orbit in progress | The finger slides over the action bar | The camera keeps the finger from press to release and keeps orbiting (UX §6 rule 1). Same as AC-03.10, from the camera side. | auto |
| AC-03.3 | Two fingers, both started in 3D | Spread and pinch | Zoom stays within 1.0× to 2.2× of the home distance, plus an 8% rubber band while held. It settles inside on release. A light haptic tick fires at each limit. | auto |
| AC-03.4 | One finger orbiting | A second finger lands on a plate | It's ignored. No pinch starts and the orbit continues. | auto |
| AC-03.5 | Pinching | One finger lifts | Back to orbit, with a yaw jump < 1°. | auto |
| AC-03.6 | Any pose | Two taps ≤ 300 ms apart and ≤ 24 pt apart | The camera eases home over 350 ms (±1 frame) and ends within 0.1° and 1 mm of home. The first tap's poke still plays. | auto |
| AC-03.7 | Release at velocity v | Inertia with τ = 250 ms | After 1.25 s (5τ) the speed is < 1% of v. No drift after 10 s. With reduce motion on, there's no inertia. | auto |
| AC-03.8 | No touch for 20 s | Idle | The camera eases home over 1,500 ms. Off with reduce motion. | auto |
| AC-03.9 | A touch starts on an action-bar button | It drags over the jar | No orbit. The press cancels once the touch leaves the button by > 10 pt. | auto |
| AC-03.10 | A touch starts on the jar | It drags across the action bar (a `STOP` Control) and releases there | Orbit continues for the whole drag. The release reaches the camera, so the gesture ends cleanly and no finger is left claimed. No button activates. Mechanism (architecture §9): the camera claims the finger on press in `_unhandled_input`, then follows its drags and release in `_input`. **Regression proof:** with the spike's `--no-own-touches` behavior, this test must fail. | auto |
| AC-03.11 | Any sheet open | Touches on the scrim | A tap closes the sheet (except during the feed sequence and on attention sheets). A drag does nothing. The camera never moves. | auto |
| AC-03.12 | Any pose | 10,000 random events: 1 to 3 fingers, random indices, out-of-order releases, canceled touches | No NaN. The pose stays within the clamps and bands. After all fingers lift, a one-finger drag orbits normally. | auto |
| AC-03.13 | Mac with mouse, iOS simulator | MAN-03 | Every item is ticked. | manual |

### AC-04 Starter lifecycle simulation

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-04.1 | The scientist's vectors | 100 seeds per commit, 1,000 nightly | Every checkpoint is in range for every seed. | auto |
| AC-04.2 | The §4.3 recipes | Run | All 11 states are reached at their checkpoints. | auto |
| AC-04.3 | Overlapping-state fixtures | Derived | Precedence matches the spec. | auto |
| AC-04.4 | BT-1 to BT-12, BT-14, BT-14b, BT-16, BT-17 (§4.2) | Run | Every pass condition holds. | auto |
| AC-04.5 | L-1 to L-11 (§4.2) | Run | Every floor holds. A v1 number under a design floor is reported to the director, not tuned by QA. | auto |
| AC-04.6 | PROP-01 to PROP-09, PROP-13 | Run | All hold. | auto |

### AC-05 Feeding interaction

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-05.1 | A non-moldy starter | Mix with each preset and flour | Keep, flour and water equal the game-mechanics §2.3 table. The next derivation is `freshly_fed`. `since_feed_s` = 0. One journal entry. `state_changed` fires. A save is written. | auto |
| AC-05.2 | The feed sheet | It opens | Last time's ratio, flour and hooch choice are preselected. The slice offers no free keep, hydration or ratio input. Mix is disabled with a shown reason only when the starter is `moldy`. | auto |
| AC-05.3 | An earlier feed, the main screen visible | Feed, then Mix | **2 taps.** The stored `FeedAction` equals the previous one, field by field, except the time (BT-13). | auto |
| AC-05.4 | A return with the time-lapse, or a pending attention | Skip, then Feed (or the secondary "Feed it now"), then Mix | **3 taps or fewer** (BT-13, UX §7). | auto |
| AC-05.4b | `warning_signs` attention pending on return | The primary path: Skip, "Look first" (runs the `surface` check), "Feed now", Mix | **4 taps or fewer** (UX §7). "Look first" is the bottom, primary button on the sheet. "Feed it now" is secondary, and still reaches fed in 3 or fewer (AC-05.4). | auto |
| AC-05.5 | `hooch` ≥ 0.1 (spec §15, "visible") | The feed sheet opens | The hooch step comes first, with "Pour off" as the default. `stir_in` adds hydration with no acid effect (V20: +0.8 hydration points at hooch 0.46, and the peak moves by ≤ 0.05 h). `pour_off` is journal-only, with no sim change beyond the feed reset. At 0.1 − ε, there's no hooch step. `hooch_forming` fires when hooch crosses 0.1. | auto |
| AC-05.6 | The state at Mix | Each state | The timing class matches §2.1. `early` shows the non-blocking line. | auto |
| AC-05.7 | After Mix | The sequence runs | It lasts about 6 s, can be skipped after the first feed, and the band snaps on. The forecast card shows words, never a countdown or digits. | auto + manual |
| AC-05.8 | Mix tapped | The process is killed at Mix, mid-sequence and after the sequence | After relaunch, the feed exists exactly once, in both the state and the journal. | auto + manual |
| AC-05.9 | 20 taps in 1 s on Mix | Fast tapping | Exactly 1 feed. | auto |
| AC-05.10 | Mac and simulator | MAN-05 | Every item is ticked. | manual |

### AC-06 Temperature control

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-06.1 | Each of `counter`, `warm_spot`, `fridge` | Selected | It applies instantly, with no confirmation. The environment equals spec §2.2: `counter` 22 °C / 50% RH, `warm_spot` 26 °C / 40%, `fridge` 4 °C / 70%. Temperature is read-only. RH is never shown. `temp_c` approaches the new temperature with the 1.5 h thermal constant, with no overshoot. | auto |
| AC-06.2 | A move at time t | Advance | The result is byte-equal to a run that changes the environment at `grid(t)`. | auto |
| AC-06.3 | 1:1:1 in each location | Run | Peak order: `warm_spot` < `counter` (v1 at 22 °C: 6.1 to 6.3 h). `fridge` gives `dormant` within 3 h of the move, once `ferm(temp_c)` < 0.30. Moving a cold `dormant` back to the counter leaves `dormant` within 6 h (L-11). | auto |
| AC-06.4 | The environment sheet | Opened | It shows the location and the temperature in °C. The move tweens the jar to its spot and the light changes. No `VisualParams` field jumps more than `max_delta`. | auto + capture |
| AC-06.5 | 50 moves between fridge and counter in 1 min | Run | Byte-equal to one segment per actual stay. `off_to_nap` and `waking_up` respect their cooldowns. | auto |
| AC-06.6 | Slice scope | The environment sheet | No cover or container control is offered (both fixed). `window_sill` and `proofing_box` are absent until their P1 unlock. | auto |
| AC-06.7 | 3 taps from the main screen | Move to the fridge | Done within the UX §7 budget of 3. | auto |

### AC-07 Smell interaction

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-07.1 | Every state fixture | `SmellModel.read` | Intensities equal the spec §13 formulas within 1e-9. The displayed set is the top 3 with intensity ≥ 0.15. Ties sort by the vision descriptor order, and `musty` is always first. The intensity words match the bands. The sets match spec §13's typical-set table at 22 °C and the V1 checkpoint sets. | auto |
| AC-07.2 | The same state and the same `feed_count` | Smell 10 times | The same variant key every time. The rule is `n = 1 + (feed_count + DESCRIPTOR_ORDER.find(d)) % 3`, and the faint level uses `1 + feed_count % 2` (game-copy §16). Every variant appears within any 3 consecutive feeds, and no line repeats on consecutive cycles. | auto |
| AC-07.3 | `mold_risk` ≥ 0.3, at any `temp_c` from 0 to 40 | Smell | `musty` is shown (≥ 0.2, exempt from cold damping, spec §13) and listed first. Its meaning line shows every time and says it's a warning sign. Below 0.3, there's no `musty`. | auto |
| AC-07.4 | `hungry` | Smell | The set follows spec §13 and the V1 checkpoints. `alcohol` takes over from `pleasantly_tangy` at about 16 h. `acetone` and `strongly_acidic` follow later. The meaning says normal and feed it. LINT-06 passes. | auto |
| AC-07.5 | A descriptor's 1st, 2nd, 3rd and 4th appearance | Smell | The meaning line shows on the first 3 appearances. After that it's one tap away (except `musty`). | auto |
| AC-07.6 | The main screen | 1 tap on `smell` | The moment lasts about 1.2 s (dolly 600 ms in, 400 ms out). Then the card shows a descriptor word and no digits. | auto |
| AC-07.7 | A smell moment in progress | An event triggers | It waits until the moment ends. | auto |
| AC-07.8 | Mac and simulator | MAN-07 | Every item is ticked. | manual |

### AC-08 Starter condition display

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-08.1 | Each of the 11 state fixtures | The main screen | The pill shows that state's icon shape (UX §11) and its `STATUS_<ID>_WORD`, `STATUS_<ID>_HINT` and `STATUS_<ID>_TAP` keys, all non-empty. `dormant` uses `STATUS_DORMANT_COLD_*` when `ferm(temp_c)` < 0.30, else `STATUS_DORMANT_STARVED_*`. All 11 icons differ. The word renders in ink, and the tone is on the icon and border only. | auto |
| AC-08.2 | App open | The state changes | The pill updates when `state_changed` fires: a 250 ms crossfade plus a pulse, crossfade only with reduce motion. | auto |
| AC-08.3 | The main screen, its toasts and cards | All visible text | No `[0-9]` outside the player-typed name (UX §4). Phase 6: the `InfoLine` node and the readings card are exempt (AC-38.19). | auto |
| AC-08.4 | Inspect `height`, `bubbles`, `surface` | Each chip | Views that don't open the jar (`height`, `bubbles`): the camera reaches the kind's framing in 500 ms. Views into the jar (D-079: `surface` always, and `top` on a full jar): the lid has lifted clear before the camera passes the rim, and the camera arrives within 0.8 s (D-079 accepted this). By the constants that is 0.75 s: the lid leads by 0.25 s (`LidOpener.MOVE_S` 0.5 × `WorldView.LID_LEAD_K` 0.5), then the camera's 0.5 s glide. T2 measured about 0.73 s. When the view closes, the lid goes back and settles. At mold the jar stays closed (D-079). With reduce motion, the lid and the camera cut together. The card appears within 3 s. The readout keys follow spec §14 at its thresholds. Two taps (UX §7). `consistency` and `development` are absent in the slice. | auto |
| AC-08.5 | `moldy` | Every action | Inspect and Journal work. Feed, Smell and Place are locked: each shows a 12 pt lock badge (never color alone) and, when tapped, a visible reason: Feed gives the `MOLD_FEED_BLOCKED` toast, Smell the "Best not" card (`SMELL_MOLDY_*`), Place the `REASON_MOLDY_LOCKED` toast. `mold_found` can be closed with "Not yet", and then a non-dismissable discard card stays above the bar. Discarding takes exactly 2 taps: "Discard it", then "Discard" in the confirmation (UX §7). The `surface` inspect and the status explainer say discard. The scientist signs off on every `unhealthy` and `moldy` string. LINT-06 passes. (UX numbers per ux-designer, 2026-11-26. D-043: T3 builds the locks in Phase 3.) | auto + review |
| AC-08.6 | Grayscale captures of all 11 states, in random order | Reviewed | Every state is named from the icon and word alone. | review |
| AC-08.7 | A state shown for the first time | The main screen | The pill shows the "new" dot until tapped, and once only. | auto |
| AC-08.8 | Status pill tapped | Explainer card | Body ≤ 120 characters. "Show me" moves the camera to the state's main cue. | auto |

### AC-09 Offline progression

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-09.1 | Close at T | Reopen at T + Δ, Δ in {1 min, 59 min, 60 min, 8 h, 25 h, 3 d, 7 d, 13 d, 14 d, 30 d} | `simulated_s` = min(Δ, 14 d). The state is byte-equal to a foreground run of the same length. | auto |
| AC-09.2 | Same | Reopen | "While you were away" shows only if the simulated time is ≥ 60 min (`AWAY_SUMMARY_MIN_S` = 3,600) **and** at least one event or state change happened (game-mechanics §8). Boundary from a grid-aligned close: 3,599 s away (3,540 s simulated) shows nothing, 3,600 s shows it. The rule counts simulated grid time, so a close in mid-minute can show it up to 59 s early (accepted 2026-11-27). | auto |
| AC-09.3 | 7 days away, many events | Reopen | At most 3 summary lines and 1 prompt. Keep priority and drop order per §4.2. Every dropped item is in the journal (BT-15). | auto |
| AC-09.4 | Attention pending on return | Reopen | The summary card is skipped, and its lines go at the top of the attention sheet. | auto |
| AC-09.5 | Any qualifying return | The time-lapse | It uses ≤ 30 `CatchUpResult.snapshots`, plays 3 to 6 s (longer absences get longer, capped at 6 s), and a tap skips it. Reduce motion shows a before still and an after still, 1.2 s each. With the setting off, it's skipped. | auto |
| AC-09.6 | Return to `moldy` | Reopen | The time-lapse runs past the warning stages. The summary names when the warnings began. Then `mold_found` shows. | auto |
| AC-09.7 | A 14-day catch-up | Resume | `CatchUp.run` takes ≤ 250 ms (Mac estimate). The first jar frame comes within 2 s (device target, Mac value recorded as an estimate). | capture |
| AC-09.8 | CLK-01 to CLK-18 | Run | All pass. | auto |

### AC-10 At least five contextual events

Slice events (game-mechanics §7.4):
- `first_rise` (info)
- `peaked_while_away` (info, with the variant `peak_now`)
- `hungry_again` (nudge)
- `hooch_forming` (info)
- `back_to_strength` (info)
- `warning_signs` (attention)

`events-catalog.md` §3 confirms these six ids. `mold_found` (attention) is the loss path. QA supports catalog OD-E1: build it in the slice behind the debug time scale, so its safety copy gets tested on screen. AC-09.6 and EC-01 already need it.

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-10.1 | Each slice event | Positive and negative scenarios | It fires in the positive scenario, with the right tier and payload, and never in the negative one. The thresholds are tested at the exact step they are crossed: `first_rise` when rise crosses 1.25 (spec §14.1 `RISE_NOTICEABLE`; this row said 1.4 before the spec's number was checked), `hooch_forming` when hooch crosses 0.1, `warning_signs` when `mold_risk` crosses 0.5 (the unhealthy onset). | auto |
| AC-10.2 | 30-day random schedules, 1,000 seeds | Evaluate | Per local date: ≤ 2 nudges and ≤ 1 attention created, ≤ 4 live info toasts, all info logged. **Never more than 1 attention waiting.** | auto |
| AC-10.3 | Same | Same | Each cooldown in §4.2 holds. | auto |
| AC-10.4 | Quiet hours 22:00 to 08:00 local, including DST and offset-change days | Evaluate | Info is logged. A nudge is deferred to 08:00, re-checked, and dropped if stale. Attention is never deferred or dropped. | auto |
| AC-10.5 | A nudge was created | The player fed before it showed | It's dropped silently (`expires_if`). | auto |
| AC-10.6 | An attention is waiting | A second attention triggers | It's held until the first is acknowledged, except `mold_found`, which replaces it. | auto |
| AC-10.7 | An event and a milestone at the same moment | Released | Only the event shows. The milestone goes only to the journal. | auto |
| AC-10.8 | An open sheet, the feed sequence, the smell moment, inspection or the time-lapse | An event triggers | It waits until that closes. That includes attention. | auto |
| AC-10.9 | BT-1, BT-2, BT-3, BT-9 | Run | 0 attention events. | auto |
| AC-10.10 | BT-7 and SIM-WARN-03 | Run | At `counter`: `warning_signs` (unhealthy onset) comes ≥ 72 h before `mold_found`. v1 is about 106 h, within V9's ranges (unhealthy 104 to 111 h, moldy 207 to 219 h). At any location or temperature from 4 to 40 °C: ≥ 59 h. Spec §10 guarantees ≥ 60 h (bound 60.6 h), and 59 h is the scientist's test floor. Well above L-6's 48 h. | auto |
| AC-10.11 | `back_to_strength` | A rise after a very_late feed | It fires only if `peak_rise` ≥ 85% of the pre-neglect value. | auto |
| AC-10.12 | `peaked_while_away` | A peak phase with `ctx.app_foreground` false, then one in the foreground | The first gives `peaked_while_away`, the second `peak_now`. Once per rise cycle. Phase 5: the test feeds at 22:00 local and checks that the peak lands on the next local day. A fresh seeded save's first feed raises the one-time info toasts, and from D-073 they fill the feed day's 4 info slots (t1-core's probe), which would cap the peak events. A mutant that feeds at 08:00 fails the day check. t1-core ran the new test on its D-073 branch (a9ba04e): "RESULT: 1 passed, 0 failed, 0 skipped" (their run). | auto |

### AC-11 Save and load

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-11.1 | SAVE-01 to SAVE-18 | Run | All pass. | auto |
| AC-11.2 | A running game | Killed at each `fault_point` | Relaunch shows the state just before or just after the last action. Never a new starter. | auto |
| AC-11.3 | iOS simulator | Background with the home gesture, then kill from the app switcher | Relaunch has the latest feed. | manual |
| AC-11.4 | Builds N and N+1 with a schema change | Save in N, open in N+1 | Migration works, and the save matches the expected fixture (SAVE-11). | auto |

### AC-12 A polished mobile UI

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-12.1 | Every screen and sheet at iPhone SE and Android compact (360 × 640) sizes | Scene scan | Every input control's hit area is ≥ 44 × 44 pt (48 × 48 standard). Action bar slots are ≥ 64 × 64. Hit areas never overlap. | auto |
| AC-12.2 | Text at 100%, 125% and 150% with the longest copy | Every screen | Body text ≥ 16 pt at 100%. The type scale matches UX §17. No Label clips or overflows. Text containers grow vertically. | auto |
| AC-12.3 | Theme colors | Contrast computed | Text ≥ 4.5:1. Non-text (icons, borders, focus) ≥ 3:1. | auto |
| AC-12.4 | HUD plates over the 3D scene | Contrast computed | Plate alpha ≥ 0.88. Text contrast ≥ 4.5:1 against the plate blended over pure black **and** over pure white (worst case, so it needs no capture). No text sits directly on the 3D scene. | auto |
| AC-12.5 | Every Control | Its stylebox and font are resolved | Neither comes from `ThemeDB.get_default_theme()`. One Theme: `src/ui/theme/sourdough_theme.tres`. | auto |
| AC-12.6 | The §9 matrix | Layout per device | HUD plate top = safe top + 8. Bar bottom = safe bottom + 8, never below the UX §2 floor (SE 8, 17e / 17 Pro / 17 Pro Max 42, **every Android phone 56 dp**: max(reported, 48) + 8, because Godot can't tell gesture navigation from 3-button). Side gutters ≥ 16. | capture (Phase 5) |
| AC-12.7 | The 12 tap budgets in UX §7 | Scripted paths | Each path is within its budget. | auto |
| AC-12.8 | Motion | Tweens inspected | Durations and easing match UX §15 (sheet 300 / 220 ms, card 280 / 200 ms, and so on). With reduce motion, the listed fallbacks apply. | auto |
| AC-12.9 | A disabled control | Shown | A reason is visible. | auto |
| AC-12.10 | An action bar button | Long-press 500 ms | A 200% label popup appears. | auto |
| AC-12.11 | Android back | A sheet open, then no sheet | It closes the top sheet. With no sheet, it saves and quits. | auto |
| AC-12.12 | Sheet transitions | Captured | No regression over 20% (Mac and simulator estimates, §7). | capture |
| AC-12.13 | UX wireframes | MAN-12 | ux-designer and art-director tick every item. | review |
| AC-12.14 | Strings | LINT-04, LINT-06, LINT-08, LINT-11, LINT-12 | Pass. | auto |
| AC-12.15 | Every phone in the §9 matrix, text at 100% and 150% | Layout under the harness's fixed-size root | The jar region is ≥ 55% of the screen height on every iPhone at every text size, and ≥ 51% on 360 × 640 at every text size (T3 measured 52% at 100%, 51% at 150%, iPhones 61 to 66%). The larger Android profiles in §9 (Medium Phone, about 411 × 914, and the Pixel Pro XL class) are ≥ 55% at every text size (ux estimate for 411 × 914: 64 to 67%, not yet measured, so T3's layout test must add that profile). The bar plate is exactly 72 on every phone (no compact-height mode). The StatusPill is ≥ 44 tall. T3's layout test is the check. Source: D-043 and ux-design §1, §2, §4, §17 (7ef8608). | auto |

### 3.13 Traceability: what proves each row (Phase 3 exit)

As of 2026-11-27, on `phase-3-slice` at `23ba41f` (every track merged, including T2's and T3's backfill and T1's journal byte cap), plus QA's backfill.

**Status:**
- **covered**: a test in `tests/run.sh --strict` asserts the row's Then. For rows whose check type includes manual, capture or review, the automated part is asserted and the rest is in the named checklist.
- **waived**: carried forward by D-052, to Phase 4 or Phase 5.
- **manual only**: it needs eyes, hands or a device. The named checklist covers it.
- **open**: not covered, with the reason given.

**Where the tests live:**
- QA: `int/` = `tests/integration/`, plus `input/`, `property/`, `scenario/`, `perf/`, `save/`, `clock/`, `golden/`, `lint/`.
- T1: `t1/` = `tests/unit/core` and `tests/unit/sim`.
- T4: `t4/` = `tests/unit/sim/rules`.
- T2: `t2/` = `tests/unit/view`, where `t2/rows` is `test_phase3_rows.gd`.
- T3: `t3/` = `tests/unit/ui`, where `t3/backfill` is `test_backfill.gd`.

T1, T2, T3 and T4 rows are mapped from their owners' lists and assertion messages.

**Summary: 107 rows. 88 covered, 11 manual only, 8 waived (D-052), 0 open.**

| Group | Rows | Covered | Manual only | Waived | Open |
|---|---|---|---|---|---|
| AC-01 Jar | 7 | 4 | 2 | 1 | 0 |
| AC-02 Animated starter | 7 | 2 | 3 | 2 | 0 |
| AC-03 Rotate and zoom | 14 | 13 | 1 | 0 | 0 |
| AC-04 Lifecycle | 6 | 6 | 0 | 0 | 0 |
| AC-05 Feeding | 11 | 10 | 1 | 0 | 0 |
| AC-06 Temperature | 7 | 7 | 0 | 0 | 0 |
| AC-07 Smell | 8 | 7 | 1 | 0 | 0 |
| AC-08 Condition display | 8 | 7 | 1 | 0 | 0 |
| AC-09 Offline | 8 | 7 | 0 | 1 | 0 |
| AC-10 Events | 12 | 11 | 0 | 1 | 0 |
| AC-11 Save and load | 4 | 2 | 1 | 1 | 0 |
| AC-12 Mobile UI | 15 | 12 | 1 | 2 | 0 |

**Still uncovered, with the reason.** No row is open. These parts inside covered rows need a waiver or a later phase:
- AC-11.1: SAVE-19 (rename atomicity on Android) is a Phase 5 device check that D-052 doesn't list. SAVE-13 now holds: T1's byte cap (9551f26) fixed the size overrun QA found (146,561 bytes at 120 days before the fix).
  - AC-04.4: BT-12 is the B6 tutorial demo, a Phase 4 feature not in the slice.
  - AC-09.8: CLK-13's release-export run (Phase 5). LINT-10 checks the debug-only guards statically.
  - AC-03.10: the "fails with `--no-own-touches`" regression proof. The production camera has no such flag, so the test checks the mechanism directly.
  - AC-12.11: the no-sheet back case calls `save_and_quit()`, which would end the test process. It is in MAN-S5.

#### AC-01 A beautiful 3D jar

| Row | Proved by | Status |
|---|---|---|
| 01.1 | `t2/starter_uniforms::glb_matches_the_mesh_contract`, `lint glb` | covered |
| 01.2 | `t2/quality_tier::tier_a_draws_back_faces_before_front_faces`, `t2/starter_uniforms::liner_is_alpha_scissor_and_everything_inside_is_opaque` | covered |
| 01.3 | MAN-01, art review | manual only |
| 01.4 | MAN-01 (signed off, D-037) | manual only |
| 01.5 | `lint glb` (triangles). Draw calls on a device: Phase 5. | waived (D-052) |
| 01.6 | `t2/rows::ac_01_6_jar_centered_in_the_region_at_se_and_pro_max`, `t2/orbit_camera::jar_region_shifts_the_frame` | covered |
| 01.7 | `t2/quality_tier` (4 tests) | covered |

#### AC-02 An animated starter

| Row | Proved by | Status |
|---|---|---|
| 02.1 | Needs art's bounds. MAN-S1. | waived (D-052, Phase 4) |
| 02.2 | `int/ac04::rise_cycle_with_the_app_open`, `t1/sim_units::visual_mapper_rules`, `t2/live_visuals::easing_never_snaps_and_settles_in_about_1_5_s` | covered |
| 02.3 | Needs art's visible delta. MAN-02. | waived (D-052, Phase 4) |
| 02.4 | MAN-02 | manual only |
| 02.5 | MAN-02, MAN-S2 | manual only |
| 02.6 | `t2/rows::ac_02_6_reduce_motion_stops_decoration_not_the_sim`, `t2/live_visuals::pops_spawn_on_the_surface_and_stop_with_reduce_motion`, `t2/time_lapse::reduce_motion_shows_two_stills`. MAN-S4. | covered |
| 02.7 | MAN-02, MAN-S1 | manual only |

#### AC-03 Rotate and zoom

| Row | Proved by | Status |
|---|---|---|
| 03.1 | `t2/orbit_camera::orbit_rates_per_pt` | covered |
| 03.2 | `t2/orbit_camera::long_drags_stay_inside_limits_plus_band_and_settle` | covered |
| 03.2b | `input/ac03_input_routing::ac_03_10_a_jar_drag_crosses_the_bar_and_ends_cleanly` (real viewport routing, a STOP bar button) | covered |
| 03.3 | `t2/orbit_camera::pinch_zoom_range_with_band`. The haptic tick is MAN-05. | covered |
| 03.4 | `t2/touch_gestures::unclaimed_finger_is_ignored` | covered |
| 03.5 | `t2/orbit_camera::no_orbit_during_pinch_and_back_to_orbit_after` | covered |
| 03.6 | `t2/rows::ac_03_6_double_tap_still_reports_the_first_tap`, `t2/orbit_camera::double_tap_eases_home` | covered |
| 03.7 | `t2/orbit_camera::inertia_decays_with_tau_250ms`, `::reduce_motion_has_no_inertia` | covered |
| 03.8 | `t2/rows::ac_03_8_idle_return_home_and_off_with_reduce_motion` | covered |
| 03.9 | `t3/backfill::ac03_9_bar_press_dragged_away_never_acts` (the press cancels), `input/ac03_input_routing::ac_03_11_a_scrim_drag_never_moves_the_camera` (a bar drag never orbits) | covered |
| 03.10 | `input/ac03_input_routing::ac_03_10_a_jar_drag_crosses_the_bar_and_ends_cleanly` (orbit continues over the bar, the release reaches the camera, no button fires) | covered |
| 03.11 | `input/ac03_input_routing::ac_03_11_a_scrim_drag_never_moves_the_camera`, `t3/sheets::scrim_tap_closes_unless_disabled` | covered |
| 03.12 | `input/ac03_input_routing::ac_03_12_ten_thousand_random_touches`, `t2/touch_gestures::cancel_never_taps_and_frees_every_finger` | covered |
| 03.13 | MAN-03 | manual only |

#### AC-04 Starter lifecycle simulation

| Row | Proved by | Status |
|---|---|---|
| 04.1 | `t1/sim_vectors` V1 to V20 at `feed_u` 0, 0.5 and 1; `golden/diff_01`; `lint sim-vectors` | covered |
| 04.2 | `int/ac04::rise_cycle_with_the_app_open`, `::neglect_states_through_catch_up`, `int/ac05::timing_class_matches_the_state_at_mix` | covered |
| 04.3 | `t1/sim_units::state_precedence` | covered |
| 04.4 | `scenario/bt_and_leniency` (BT-4, 5, 6, 8, 10, 11, 14, 14b, 16), `int/ac10` (BT-1, 2, 3, 9), `int/ac04::neglect_states_through_catch_up` (BT-7), `t3/backfill::ac12_7_tap_budgets` (BT-13), `int/p3_contracts::a_week_away_fits_in_three_lines_and_one_prompt` (BT-15), `t1/phase6_sim::the_amounts_peak_inside_their_windows_at_the_counter` (BT-17, revised for D-087 in 5ba5e96; the Phase 3 test is now `t1/phase3_sim::preview_shows_each_amount_and_never_blocks`). BT-12 is the Phase 4 tutorial demo. | covered |
| 04.5 | `scenario/bt_and_leniency`: `l_3_three_days_unfed_recovers_within_three_feeds`, `bt_16_l_10_l_11_no_loss_and_no_dead_ends` (11 fixtures × 10 actions), `sim_warn_03_warning_to_mold_at_every_temperature` (4 to 40 °C), BT-5 (L-2), BT-6 (L-8), BT-8 (L-9). Also `int/ac04` (L-4 to L-7 at V9) and `int/ac10` (L-1 schedules). | covered |
| 04.6 | `property/prop_sim`, `t1/catch_up`, `save/payload`, `int/ac09::any_absence_equals_the_app_left_open` | covered |

#### AC-05 Feeding interaction

| Row | Proved by | Status |
|---|---|---|
| 05.1 | `int/ac05::every_preset_and_flour`, `t1/sim_units::derived_discard_presets`, `::apply_feed_draws_exactly_once` | covered |
| 05.2 | `t3/backfill::ac05_2_feed_sheet_has_no_free_inputs`, `t3/feed_place_smell::feed_like_last_time_is_two_taps` | covered |
| 05.3 | `t3/feed_place_smell::feed_like_last_time_is_two_taps`, `int/p3_contracts::feed_like_last_time_is_the_same_feed` | covered |
| 05.4 | `t3/backfill`: `ac05_4_feed_from_a_return_in_three_taps`, `ac05_4_feed_from_the_nudge_in_three_taps`, `ac05_4_warning_quick_path_in_three_taps` | covered |
| 05.4b | `t3/backfill::ac05_4b_warning_safe_path_in_four_taps`, `t3/flows::warning_signs_look_first` | covered |
| 05.5 | `t3/backfill::ac05_5_no_hooch_step_below_the_threshold`, `t3/feed_place_smell::hooch_step_and_choice`, `int/ac05::hooch_pour_off_vs_stir_in`, `t4/hooch_forming` | covered |
| 05.6 | `t3/backfill::ac05_6_early_feed_shows_the_note_and_still_mixes`, `int/ac05::timing_class_matches_the_state_at_mix` | covered |
| 05.7 | `t3/feed_place_smell::feed_sequence_beats_skip_and_result`, `t2/live_visuals::feed_discard_then_settle_band_overshoots_six_percent`. MAN-S1, MAN-05. QA-P5-7 (2026-12-05): T3's test asserts the UI sends only `discard`, `scoop`, `pour` and `stir`; T2's test sends `settle` itself. In the app nothing sends `settle`, so the band snaps at the view's 8 s timeout, with no sound. D-083 (`no-room-tone` d4b1f67): the T3 test now expects the `settle`, and `t2/p4_final_rows::test_d_083_the_settle_lowers_the_lid_long_before_the_timeout` puts the lid down at 4.20 s and ends the visuals at 6.12 s, against 8.52 and 10.43 s without the settle (the developer's numbers). QA ran both on d4b1f67: PASS, and both pass in QA's strict gate on 14d58c6 (`phase-5-validation` 20cd4ba, `no-room-tone` merged at 6eb236b, plus QA's `RUN_TIMEOUT_S` change), 2026-12-05: "RESULT: 703 passed, 0 failed, 0 skipped", "RUN: PASS (godot 703 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)". | covered (QA-P5-7 closed at 6eb236b) |
| 05.8 | `int/ac05::kill_at_mix_never_duplicates_or_half_applies`, `int/ac11::killed_at_each_fault_point_mid_game` | covered |
| 05.9 | `t3/feed_place_smell::mix_spam_feeds_once` | covered |
| 05.10 | MAN-05 | manual only |

#### AC-06 Temperature control

| Row | Proved by | Status |
|---|---|---|
| 06.1 | `int/ac06::each_place_applies_with_its_fixed_climate`, `::temperature_is_not_a_free_input`, `t3/feed_place_smell::place_sheet_applies_at_once`, `lint/slice_scope` (no humidity in the UI) | covered |
| 06.2 | `int/ac06::a_move_is_a_move_at_its_grid_point` | covered |
| 06.3 | `int/ac06::warm_spot_peaks_before_the_counter`, `::fridge_sleeps_and_the_counter_wakes` | covered |
| 06.4 | `t3/flows::place_cards_show_the_temperature`, `int/ac06::fridge_sleeps_and_the_counter_wakes`, `t2/live_visuals::easing_never_snaps_and_settles_in_about_1_5_s`. MAN-S1. | covered |
| 06.5 | `int/ac06::flipping_places_is_one_segment_per_stay` | covered |
| 06.6 | `lint/slice_scope`, `t3/feed_place_smell::place_sheet_applies_at_once` | covered |
| 06.7 | `t3/backfill::ac06_7_fridge_in_three_taps` | covered |

#### AC-07 Smell interaction

| Row | Proved by | Status |
|---|---|---|
| 07.1 | `property/smell_rules::ac_07_1_intensities_match_spec_13_and_the_display_rules` (an independent copy of spec §13 within 1e-9, the display rules, the primary-by-hour script) | covered |
| 07.2 | `property/smell_rules::ac_07_2_sensory_line_variants_rotate_with_feeds`, `t3/feed_place_smell::smell_moment_and_card` | covered |
| 07.3 | `property/smell_rules::ac_07_3_musty_from_the_watch_stage_at_any_temperature`, `t3/backfill::ac07_3_musty_meaning_shows_every_time` | covered |
| 07.4 | `t3/backfill::ac07_4_hunger_smell_meaning_says_normal`, `t1/sim_vectors::v1`, `lint copy` | covered |
| 07.5 | `t3/backfill::ac07_5_meaning_three_times_then_one_tap_away` (T3 found and fixed the dropped meaning here) | covered |
| 07.6 | `t3/backfill::ac07_6_smell_moment_lasts_about_1_2_s`, `t3/feed_place_smell::smell_moment_and_card` | covered |
| 07.7 | `t3/flows::smell_moment_holds_events` | covered |
| 07.8 | MAN-07, MAN-S3 | manual only |

#### AC-08 Starter condition display

| Row | Proved by | Status |
|---|---|---|
| 08.1 | `t3/components::status_pill_icon_word_and_kind`, `t3/hud_layout::targets_text_and_names_for_every_status`, `t3/session_fixtures::every_fixture_drives_the_pill_and_hint` | covered |
| 08.2 | `t3/backfill::ac08_2_pill_crossfade_and_pulse` | covered |
| 08.3 | `int/ac08_no_digits::ac_08_3_no_digits_on_the_main_screen_toasts_or_cards` (12 fixtures, a feed and a first rise, the real UiRoot), `t3/flows::forecast_becomes_the_hint_after_a_feed` | covered |
| 08.4 | `property/inspection_rules` (spec §14 thresholds at value - ε and value; fuzz only when moldy; the camera's own glide to a framing in 500 ms, driven on the rig without the lid), `t3/feed_place_smell::inspect_chip_moves_the_camera_and_reads_the_sim` (P0 chips only, the card in 2 taps), `t2/orbit_camera::bubbles_preset_stays_above_the_rim_at_every_rise`. D-079 views into the jar: `t2/lid_sight::test_surface_lifts_the_lid_clear_before_the_camera_rises_and_back_after_it_leaves` (per frame: the lid has finished lifting before the camera leaves, arrival at `LidOpener.MOVE_S × WorldView.LID_LEAD_K + OrbitCamera.FOCUS_S` within 2 frames, the lid back at rest after, one `lid_lift` and one `lid_set`), `::test_every_preset_sees_the_starter_top_with_the_lid_where_the_code_puts_it` (which views open the jar), `::test_reduce_motion_cuts_the_lid_and_the_camera_together`, `::test_at_mold_the_jar_stays_closed_and_every_view_still_sees_the_top`. Device: MAN-P5.5 step 3 | covered |
| 08.5 | `t3/feed_place_smell::moldy_locks_feed_smell_and_place`, `t3/flows::mold_flow_to_memorial_and_restart`, `t1/phase3_session::moldy_locks_and_the_discard_flow`, `int/ac04::ec_07_moldy_stays_moldy_whatever_the_player_tries`, `lint copy`. MAN-S2, scientist sign-off. | covered |
| 08.6 | MAN-12, MAN-S4 | manual only |
| 08.7 | `t3/flows::new_state_dot_when_the_api_exists`, `t1/phase3_session::seen_states_for_the_new_dot` | covered |
| 08.8 | `t3/backfill::ac08_8_show_me_moves_the_camera_to_the_cue`, `lint copy` (lengths) | covered |

#### AC-09 Offline progression

| Row | Proved by | Status |
|---|---|---|
| 09.1 | `int/ac09::any_absence_equals_the_app_left_open`, `clock/clock_session` | covered |
| 09.2 | `int/p3_contracts::summary_needs_an_hour_and_a_change` | covered |
| 09.3 | `int/p3_contracts::a_week_away_fits_in_three_lines_and_one_prompt`, `t1/phase3_sim::return_summary_keeps_three_rows_and_one_prompt` | covered |
| 09.4 | `t3/backfill::ac09_4_attention_on_return_has_no_away_card` | covered |
| 09.5 | `int/ac09::time_lapse_frames_are_bounded_and_end_on_the_jar`, `int/p3_contracts::keyframes_keep_every_transition`, `t2/time_lapse` (4 tests), `t3/flows::away_summary_after_the_time_lapse` | covered |
| 09.6 | `int/ac04::time_lapse_frames_pass_the_warning_stage`, `t1/phase3_sim::return_summary_keeps_three_rows_and_one_prompt`, `int/ac10::warning_then_mold_at_the_counter` | covered |
| 09.7 | `perf/catch_up` (PERF-03, Mac estimate). The first jar frame on a device: Phase 5. | waived (D-052) |
| 09.8 | `clock/*`, `t1/session`, `int/ac05` (CLK-10, 18), `int/p3_contracts` (CLK-02), `int/clk_offsets` (CLK-06, 07, 15), `lint/04_10::lint_10_time_controls_are_debug_only` (CLK-13's guards; the release-export run is Phase 5) | covered |

#### AC-10 At least five contextual events

| Row | Proved by | Status |
|---|---|---|
| 10.1 | `int/ac10` crossing tests, `t4/*` | covered |
| 10.2 | `int/ac10::caps_cooldowns_and_quiet_hours_over_random_months`, `t1/event_engine::daily_caps_per_tier` | covered |
| 10.3 | `int/ac10`, `t4/*` cooldown tests, `t1/event_engine::cooldown_and_one_time` | covered |
| 10.4 | `int/ac10::quiet_hours_and_stale_nudges`, `int/clk_offsets::ac_10_4_quiet_hours_follow_the_new_offset_in_live_play`, `::clk_06_catch_up_uses_the_offset_read_at_resume`, `t4/hungry_again::quiet_hours_defer_to_8am` | covered |
| 10.5 | `int/ac10::quiet_hours_and_stale_nudges`, `t3/flows::withdrawn_card_hides` | covered |
| 10.6 | `int/ac10::a_second_attention_waits_for_the_first_ack`, `::warning_then_mold_at_the_counter`, `t4/warning_signs::mold_replaces_it_and_it_never_fires_when_moldy` | covered |
| 10.7 | The slice's only milestone is never shown as an event. | waived (D-052, Phase 4) |
| 10.8 | `t3/backfill::ac10_8_events_wait_for_the_feed_sequence_and_inspection`, `t3/flows::events_wait_for_sheets_then_show_by_priority`, `::smell_moment_holds_events`, `::away_summary_after_the_time_lapse` | covered |
| 10.9 | `int/ac10::twice_daily_for_a_month_needs_no_attention`, `::bt_2_once_daily_one_to_five`, `::bt_3_late_evening_feeds_create_no_night_nudges` | covered |
| 10.10 | `int/ac10::warning_then_mold_at_the_counter`, `::warning_gap_at_the_warm_spot`, `scenario/bt_and_leniency::sim_warn_03_warning_to_mold_at_every_temperature` | covered |
| 10.11 | `int/ac10::back_to_strength_after_the_fridge`, `t4/back_to_strength` | covered |
| 10.12 | `int/ac10::peak_closed_versus_open`, `t4/peak_now`, `t4/peaked_while_away` | covered |

#### AC-11 Save and load

| Row | Proved by | Status |
|---|---|---|
| 11.1 | `save/store`, `save/payload`, `t1/session`, `int/ac11`, `t1/phase3_session::journal_entries_are_identical_after_a_reload`, `save/year_and_v1::save_11_the_frozen_v1_save_still_loads_intact` (SAVE-11, `tests/fixtures/saves/v1_slice.json`), `::save_13_long_play_stays_inside_every_cap` (120 days, under 128 KB and flat), `perf/save::perf_04_a_full_size_save_writes_in_under_10_ms`. SAVE-19 needs Android (Phase 5). | covered |
| 11.2 | `int/ac11::killed_at_each_fault_point_mid_game`, `int/ac05::kill_at_mix_never_duplicates_or_half_applies`, `int/ac04::ec_25_*`, `save/store::save_08_kill_at_each_fault_point` | covered |
| 11.3 | MAN-S5 (Mac and the Android emulator) | manual only |
| 11.4 | Needs a second save version. | waived (D-052, Phase 4) |

#### AC-12 A polished mobile UI

| Row | Proved by | Status |
|---|---|---|
| 12.1 | `t3/backfill::ac12_1_and_12_2_cards_and_toasts_at_small_sizes`, `t3/hud_layout::targets_text_and_names_for_every_status` | covered |
| 12.2 | `t3/backfill::ac12_1_and_12_2_cards_and_toasts_at_small_sizes`, `t3/sheets::every_sheet_fits_at_every_size`, `t3/theme::type_scale_matches_ux_17` | covered |
| 12.3 | `t3/theme::contrast_day_and_night` | covered |
| 12.4 | `t3/theme::contrast_day_and_night` | covered |
| 12.5 | `t3/theme::no_control_uses_the_default_theme` | covered |
| 12.6 | Headless layout covered (`t3/hud_layout`); device captures: Phase 5. | waived (D-052) |
| 12.7 | `t3/backfill::ac12_7_tap_budgets` | covered |
| 12.8 | `t3/backfill::ac12_8_card_and_toast_motion`, `::ac08_2_pill_crossfade_and_pulse`, `t3/sheets::sheet_motion_and_reduce_motion` | covered |
| 12.9 | `t3/feed_place_smell::moldy_locks_feed_smell_and_place`, `t3/hud_layout::feed_emphasis_and_moldy_lock`. The quiet bar during a catch-up is an accepted exception (D-050). | covered |
| 12.10 | `t3/components::long_press_shows_the_large_label` | covered |
| 12.11 | `t3/backfill::ac12_11_android_back_closes_the_top_sheet`. The no-sheet case (save and quit) is in MAN-S5. | covered |
| 12.12 | Sheet timing captures: Phase 5. | waived (D-052) |
| 12.13 | MAN-12 | manual only |
| 12.14 | `lint/04_10::lint_04_scene_text_is_keys_and_every_tr_key_exists`, `lint/slice_scope::lint_12_pending_csvs_are_header_only`, `lint copy`, `lint catalog`, `t3/i18n_keys` | covered |
| 12.15 | `t3/hud_layout::insets_gutters_and_jar_region` (five profiles, 411 × 914 included) | covered |

### 3.14 Re-scope for Phase 4: iOS first (D-054), no screen readers (D-055)

Two new statuses:
- **Android phase:** Android-only behavior, moved to the later Android phase (D-054). Its headless tests stay in the suite, because the code stays portable. The 360 × 640 and 411 × 914 layout profiles stay too (D-054: they also protect small iPhones and large text).
- **dropped (D-055):** screen-reader work. The existing accessibility labels stay as they are, with no new work.

**Rows and parts that move:**

| Item | Was | Now |
|---|---|---|
| AC-12.11 Android back | covered | **Android phase.** iOS has no back button. `t3/backfill::ac12_11_android_back_closes_the_top_sheet` stays in the suite. |
| AC-11.1, the SAVE-19 part | Phase 5 (rename on Android) | Android phase |
| AC-11.3 kill from the app switcher | manual only (MAN-S5, Mac and Android emulator) | manual only, on the iPhone 13 Pro (MAN-D6). The Android boxes move to the Android phase. |
| AC-03.13, AC-05.10, AC-07.8 | manual on the Mac and the simulator | manual on the Mac and the iPhone 13 Pro (MAN-D3). The simulator can't render (D-044). |
| AC-12.6, the "every Android phone 56 dp" part | waived to Phase 5 | Android phase. The iPhone parts stay waived to Phase 5. |
| MAN-05: Android's three haptic levels | manual | Android phase. iOS haptics are judged on the iPhone (MAN-D4, D-059). |
| MAN-S0 to MAN-S5: every **A** box | manual | Android phase. Their iOS versions are in MAN-D. |
| EC-22 Android split screen | manual (Phase 5) | Android phase |
| §9 Android emulator profiles | Phase 5 | Android phase |
| A11Y-09 VoiceOver and TalkBack | manual after Godot 4.8 | **dropped (D-055)** |
| A11Y-08 `accessibility_name` on every interactive Control | auto | **frozen:** kept for existing Controls, no new work for Phase 4 Controls (D-055) |
| §6 "Screen readers" | needs Godot 4.8 | dropped (D-055). D-012 is superseded. |

**New counts for AC-01 to AC-12 (107 rows):**

| Status | Rows |
|---|---|
| covered | 87 |
| manual only | 11 |
| waived to Phase 5 (AC-01.5, AC-09.7, AC-12.6, AC-12.12) | 4 |
| carried into Phase 4, to be proven there (AC-02.1, AC-02.3, AC-10.7, AC-11.4; §3A.14) | 4 |
| Android phase (AC-12.11) | 1 |
| dropped (D-055) | 0 (no AC row was screen-reader only) |
| open | 0 |

BT-12, the tutorial demo, was waived to Phase 4 as part of AC-04.4. It is proven by AC-13.2 to AC-13.6.

---

## 3A. Phase 4 acceptance criteria (AC-13 to AC-27)

Owner: `qa-engineer`. Drafted 2026-11-27 on `phase-4-polish` (7914ffb), before T1's Phase 4 contracts.

**Scope:** `mvp-scope.md` "The rest of the MVP" and D-059. **Sources:** game-design §3; game-mechanics §2, §3, §5, §7, §8.1, §8.2; progression §2, §3, §5; events-catalog §4; narrative §9; ux-design §8, §10, §13 to §16; architecture §5.5; spec v1 §2.2, §4 to §6, §14, §15 and the scientist's v1.1 notes (2026-11-27); D-047, D-051, D-052, D-054 to D-059.

**Rules for this section:**
- **iOS first (D-054).** Device rows run on the user's iPhone 13 Pro (D-058) and are labeled "iPhone 13 Pro". Mac numbers stay "Mac estimate". No Android-only row is written here.
- **No screen-reader rows (D-055).** Visible accessibility stays: never color alone, text size, reduce motion, contrast.
- **The Check column names the track that writes the test**: QA (`tests/` outside the unit folders), T1 (`tests/unit/core`, `tests/unit/sim`), T2 (`tests/unit/view`), T3 (`tests/unit/ui`), T4 (`tests/unit/sim/rules`).
- **New placeholder tags:** `TBD-SND` (sound-designer, `audio-direction.md`), `TBD-T1` (a name or rule from T1's Phase 4 contracts), `TBD-T4` (T4's event rules).
- **Gating:** every test here runs under `tests/run.sh --strict` with no skips in the main suite. A test that needs T1's contracts lands in the commit that merges them, never as a skipped file.

### AC-13 Guided onboarding (B1 to B8, the demo, the skip path)

Play order (game-design §3): B1, B2, B3, B5, B6, B4, B7, B8. The B6 demo is the only sped-up time in a release build (game-mechanics §8.1, architecture §5.5).

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-13.1 | No save (first launch), the tour path | Onboarding runs | Beats show in exactly this order: B1, B2, B3, B5, B6, B4, B7, B8. One coach mark at a time, each ≤ 60 characters, with a 3 pt spotlight ring at ≥ 3:1 against the scene behind it (ux §14). No beat starts while another's sheet or card is open. | auto, T3 |
| AC-13.2 | The B1 start state: just mixed, young (maturity 0.2), `counter` (T1 names the preset, TBD-T1) | `Demo.run(state, env, steps)` | Every frame equals `VisualMapper.from_state` of a plain loop of 60 s `Sim.step` calls on a copy, field for field. The input state's `to_dict()` text is unchanged afterwards. No other step length is ever used (BT-12). | auto, QA |
| AC-13.3 | Same | `Demo.run_to_peak` | `rise_phase` goes `freshly_fed`, `developing`, `active`, `near_peak`, `at_peak` in that order, never back, never another phase, and stops on the first `at_peak` step. The jar pauses there (B6). The test prints N, the step count from feed to `at_peak`. | auto, QA |
| AC-13.4 | The demo playing in the UI | Feed to `at_peak` | Lasts 90 to 120 s of wall time (BT-12): N steps at the playback's steps per frame, measured with a fake frame clock. Reduce motion: TBD-UX (proposed: before and after stills, 1.2 s each, like AC-09.5). | auto, T3 |
| AC-13.5 | A first launch, the demo running | The whole demo, then a kill before the name is confirmed (B4), then a relaunch 2 days later | The demo never changes the clock or the save: `Session.now_unix()` equals the device clock, `get_debug_time_scale()` stays 1, `is_time_traveling()` stays false, and the save bytes on disk are identical before and after the demo. After the relaunch, onboarding restarts at B1 (ux §14.4), and the starter adopted then is fresh at that moment (`at_peak`, `sim_time_unix` = `grid(now)`), never one that aged while it had no name. | auto, QA |
| AC-13.6 | The demo at `at_peak` | B4: the name is confirmed (`Session.adopt_starter`) | One save write. Its starter is `at_peak` by `rise_phase`, `sim_time_unix` = `grid(now)`, maturity 0.2, at `counter`, with the confirmed name. `meta` shows no time travel. A relaunch 60 s later catches up exactly 1 step and doesn't re-anchor (`meta.clock_reanchors` unchanged). | auto, QA |
| AC-13.7 | No save | "I've kept a starter before" (the skip path) | B2, B3, B5 and B6 never show. B4 (naming) and the B7 question do. The save comes from the same at-peak `new_game` preset, so the B7 feed's timing class is `on_time`. Every P0 and P1 option is open at once: 4 flours, 3 hydration presets, 5 places, 5 inspect kinds (progression §3). | auto, QA + T3 |
| AC-13.8 | The tour path, or the skip path | The B7 feed | Exactly one day-one journal entry, with body `JOURNAL_DAY_ONE_BODY` (tour) or `JOURNAL_DAY_ONE_SKIP_BODY` (skip) and the name. A second feed adds none. | auto, QA |
| AC-13.9 | B7 (replaced by AC-40 in Phase 6, D-087) | The schedule question, then Mix | The 3 answers of game-mechanics §2.2 are offered, and the feed is the starter's first real-time feed. B8 shows the forecast in time-of-day words (no digits, AC-08.3) and the one fridge line. From the feed on, each minute's tick advances exactly 1 step. | auto, T3 |
| AC-13.10 | Any beat after B4 (named) | Killed, then relaunched | The named starter is there: never a second starter, never a lost name. If the B7 feed wasn't made, onboarding resumes at B7 only while the starter is still `at_peak`; otherwise normal play starts (ux §14.4). | auto, QA + T3 |
| AC-13.13 | Tap budgets (ux §7, Phase 4 rows) | Scripted | The tour takes at least 11 taps and no path through it needs more than its budget. The skip path takes 3. A new starter from the empty jar takes 2 (AC-18.6). | auto, T3 |
| AC-13.11 | A running game | Settings, "Replay tutorial" (ux §14), if it ships in Phase 4 | The coach marks and demo play on a copy. The real starter, journal and save are byte-unchanged apart from `meta`. | **dropped (D-069):** D-062 cut "Replay tutorial" from the MVP |
| AC-13.12 | The iPhone 13 Pro | MAN-D2 | Every item is ticked. | manual |

### AC-14 Flours and hydration (P1 feeding)

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-14.1 | A non-moldy starter, every P1 option open | Mix with each of 4 flours × 3 ratio presets × 3 hydration presets (36 feeds) | Session accepts all 36. Grams follow the derived discard with hydration (game-mechanics §2.3, rule TBD-GD): `keep = round(150 / (1 + f + f × h / 100))`, `flour = keep × f`, `water = flour × h / 100`, with 1:5:5 rounded to 5 g. Keep / flour / water (total): 1:1:1 at 60% 58 / 58 / 34.8 (150.8), at 125% 46 / 46 / 57.5 (149.5); 1:2:2 at 60% 36 / 72 / 43.2 (151.2), at 125% 27 / 54 / 67.5 (148.5); 1:5:5 at 60% 17 / 85 / 50 (152), at 125% 12 / 60 / 75 (147); 100% as AC-05.1. Every total is 150 ± 5 g. **QA finding (2026-11-27):** today's `FeedAction.from_ratio(f, f, flour, h)` keeps `w = f`, so 1:1:1 at 60% is 50 / 50 / 30 (130 g) and at 125% 162.5 g, and Session rejects all 6 non-100% presets with `REASON_MASS`. Sent to T1. | auto, QA |
| AC-14.2 | Any feed through `Session.apply()` | The new culture | `flour_mix` and `culture_hydration` equal spec §6, computed independently, within 1e-9: `kept_flour = kept × 100 / (100 + h)`, `culture_hydration = (kept_water + water) / (kept_flour + flour) × 100`, `flour_mix` a flour-weighted blend whose shares sum to 1 ± 1e-9. After 3 conversion feeds with a new flour, that flour holds a share ≥ 0.5, so the flour readouts (surface, smell) switch to it. | auto, QA |
| AC-14.3 | V5 and V6 (spec §18) | 3 conversion feeds 12 h apart, then the test feed, all through `Session.apply()` | V5's and V6's ranges plus drift (±0.3 h, ±0.05×): rye peaks 5.1 to 5.3 h at about 1.66×, whole_wheat 5.5 to 5.7 h and spelt 5.5 to 5.8 h at about 1.91×; 60% peaks 6.75 to 7.0 h at 2.33 to 2.35× with hooch never ≥ 0.1 in 48 h; 100% 6.2 to 6.4 h; 125% 6.0 to 6.2 h. The AC-14.1 grams keep the same inoculum fraction as V6 (58 / 150.8 = 50 / 130), so V6's ranges apply. | auto, QA (T1 covers the sim level) |
| AC-14.4 | The 4 flours at `at_peak` after 3 conversion feeds | `VisualMapper.from_state`, `SmellModel.read`, `Inspection.read` | Each flour differs from white in something the player can see or smell (game-mechanics §2.7): a `VisualParams` tint or fleck by at least the visible delta (TBD-ART), or the smell set. Rye's surface reads `cracked` (AC-17.8). Rye-majority consistency at its peak reads `airy_pasty` (spec v1.1 §14). | auto, QA |
| AC-14.5 | The tour path (progression §3) | Play to each trigger | `white_bread` from the start; `whole_wheat` after the first real-time `first_peak`; `rye` and the hydration presets at stage `steady` (maturity 0.33); `spelt` at `mature` (0.50). A locked option is not offered (TBD-UX: hidden, or shown locked with a reason). Each unlock writes one journal line and one intro, once. Unlocks are per player, so they survive a discard and a new starter. | auto, T1 + T3 |
| AC-14.6 | A previous feed with rye at 60% | Feed, then Mix | 2 taps. The stored `FeedAction` equals the previous one field by field, flour and water included (AC-05.3 extended). | auto, T3 + QA |
| AC-14.7 | The feed sheet | Water presets | Labeled in words (Stiff, Standard, Loose, ux §8). Each row's grams match AC-14.1. The forecast updates when the preset changes and matches `Session.forecast_feed()` for that feed. | auto, T3 |

### AC-15 The new places: `window_sill` and `proofing_box`

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-15.1 | Any non-moldy starter | Move to `window_sill`, then to `proofing_box` | Applies at once. The environment equals spec §2.2: `window_sill` 18 °C and 55% RH, `proofing_box` 26 °C and 60% RH by default. Humidity comes from the place, never from the caller, and is never shown. One move line each in the journal. | auto, QA |
| AC-15.2 | `proofing_box` | Set 24, 30, 23.5 and 30.5 °C | 24 and 30 apply. 23.5 and 30.5 are rejected with `REASON_ENVIRONMENT`, and the save, journal and state stay byte-unchanged. The UI steps by 1 °C (TBD-UX) with 48 pt steppers, and the proofing box is the only place with a dial. | auto, QA + T3 |
| AC-15.3 | The same fed state (1:1:1) | One run per place | Peak order: proofing box at 30 °C < warm spot = proofing box at 26 °C < counter < window sill. The warm spot and the box at 26 °C peak in the same minute (humidity only changes dryness). The window sill peaks at about 8.7 h (spec §15, 18 °C), within 5% plus drift. | auto, QA |
| AC-15.4 | Unfed at `window_sill` | 14 days | `unhealthy` at about 5.8 d and `moldy` at about 11.4 d (spec §15), within 5% plus drift. Warning to mold ≥ 72 h. At the proofing box at 30 °C, warning to mold ≥ 59 h (SIM-WARN-03's floor). | auto, QA |
| AC-15.5 | progression §3 | Play | `window_sill` opens after `first_wake` or stage `steady`, whichever is first. `proofing_box` opens at `mature`. The skip path opens both (AC-13.7). | auto, T1 + T3 |
| AC-15.6 | The place sheet with 5 places, every phone in §9, text 100% to 150% | Layout | Every card and stepper ≥ 44 pt (48 standard), no overlap, no clipped text. The stepper shows only while the proofing box is selected. Each card shows its temperature with a word (Cold, Cool, Mild, Warm, ux §13), never color alone. | auto, T3 |
| AC-15.7 | Each place | Move there | The jar moves to its own spot with its own light (art-director). No `VisualParams` field jumps more than `max_delta`. Captures reviewed against art's references. | capture + review, T2 |

### AC-16 Traits and renaming

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-16.1 | 4 scripted 14-day schedules, one per signal (progression §5): ≥ 50% of hours at 24 °C or more (`energetic`); ≥ 50% at 18 °C or less (`patient`); 2 `comeback` or `rescued` (`resilient`); 8 changes of place, flour or ratio (`sensitive`) | Play to stage `steady` | The revealed trait is the scripted one, and `trait_revealed` fires once. Hours count from the environment's temperature (`EnvironmentState.temperature_c`, spec v1.1 §14.2), not the starter's lagging `temp_c`. A tie goes `resilient`, `patient`, `energetic`, `sensitive`. Every starter gets a trait. | auto, QA |
| AC-16.2 | Two runs that differ only in the revealed trait | The same schedule | Every starter and environment field is byte-identical. Traits change words only (progression §5, CLAUDE.md rule 2). | auto, QA |
| AC-16.3 | Another trait leads 14 days in a row | Play | It becomes dominant and the journal says so (`EVENT_TRAIT_DRIFT_*`). At most one change per 28 days. | auto, T1 |
| AC-16.4 | A revealed trait | Its copy | The reveal and trait page use `TRAIT_*`. The memorial epitaph is `MEMORIAL_EPITAPH_<TRAIT>`, else `MEMORIAL_EPITAPH_<1 + seed % 3>` (narrative §9.3). The trait never shows as a number or a bar. | auto, QA + T3 |
| AC-16.5 | A named starter | Through `Session.apply()`, rename to 1 character, 16 characters, " Dough " (padded), a name with an emoji, right-to-left text; then to "", spaces only, 17 characters | The first five apply, trimmed, each with one `JOURNAL_LOG_RENAME` entry. The last three are rejected with `REASON_NAME` and change nothing. Every accepted name survives a save and reload byte for byte (UTF-8, EC-20). The limit is 16 after trimming (data-models §4, narrative §6.1). The UI's own filter drops emoji (narrative §6.1, T3); the Session still round-trips whatever it is given. | auto, QA |
| AC-16.6 | Settings | "Rename starter" (ux §14) | Within the UX §7 tap budget (TBD-UX). The pill and the journal header show the new name at once, and the pill never overflows at 150% text. | auto, T3 |

### AC-17 `consistency` and `development` inspection, and "What it means"

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-17.1 | Spec §14 `consistency` | States at value − ε and value for `h_eff` 75, `acid` 0.66 in each slack condition, and `h_eff` 110, plus cold `dormant` | First match wins: `stiff_dough`, `slack_soupy`, `airy_webby` (`airy_pasty` when rye is the main flour, spec v1.1), `loose_batter`, `thick_batter`. `firm_cold` replaces the last three when cold dormant. `h_eff = culture_hydration / absorb`, so white at 60% is stiff and rye at 100% (h_eff 80) is not. | auto, QA |
| AC-17.2 | Spec §14 `development` | Maturity 0.33, 0.50 and 0.83, and vigor 0.6 and 0.85, each at − ε and exact | Stages `young`, `steady`, `mature`, `seasoned` and strengths `weakened`, `steady`, `strong` switch exactly there. The copy is `UNHEALTHY` when unhealthy, `WEAKENED` when vigor < 0.6, else the stage. It never claims how reliable recent rises were (spec §14). | auto, QA |
| AC-17.3 | States from real sim runs: every flour, 60, 100 and 125%, every place, fed and then neglected to `moldy` | `Inspection.read` for all 5 kinds | Every observation and meaning key exists in `en.csv` with non-empty text, and no such text contains a digit. Every key for a `moldy` state is a moldy key, and its meaning says "discard" (LINT-06). | auto, QA |
| AC-17.4 | Spec v1.1 §14 | `surface` with `mold_risk` ≥ 0.3, not moldy | `is_warning` is true and the meaning is `INSPECT_SURFACE_UNHEALTHY_MEAN`, so it never fades. Below 0.3 (and not unhealthy) it is false. | auto, QA |
| AC-17.5 | Inspect, `consistency`; then `development` | The chip | `consistency`: the camera reaches the jar mouth from 50° above in 500 ms, and a spoon lifts a strand. `development`: a slow 40° orbit over 3 s at 1.2 × the home distance. Reduce motion: a 200 ms cut, and a still wide 3/4 view for `development` (ux §10). | auto + capture, T2 |
| AC-17.6 | Stage `steady`, or the skip path | Inspect | The `consistency` and `development` chips appear (with `getting_stretchy`). Before that, only the 3 P0 chips (AC-08.4). Chips are 156 × 48 pt in 2 columns. | auto, T3 |
| AC-17.7 | Any inspection kind | The meaning line (game-mechanics §5, ux §10) | Shows on the first 3 views of each kind and level (`inspect.<kind>.level_<n>`). From the 4th view, a "What it means" button (`SMELL_MEANING_BTN`) shows it in 1 tap. Tapping the button is not a view, so it never moves the count. A warning or mold readout (`is_warning`) always shows its meaning and never has the button. | auto, T3 |
| AC-17.8 | Rye cracks (spec v1.1 §14) | A rye-majority cycle from feed to hungry, 60 s steps | Cracks show in the jar and in the surface shape exactly when rye share ≥ 0.5, rise ≥ 1.3 and the starter is neither `moldy` nor `unhealthy`. The shape is `sunken_cracked` while collapsing or hungry, else `cracked`, and the rye test comes before `sunken`. The text follows `rise_phase`: `INSPECT_SURFACE_RISING_RYE_OBS`, `_AT_PEAK_RYE_OBS`, `_SUNKEN_RYE_OBS`. No cycle loses its cracks and then gets them back (today they vanish for 4.6 to 4.8 h of collapse and return while hungry). The jar's crack value and the text agree both ways at every step (T1's property test). | auto, T1 + QA |
| AC-17.9 | Risen, then into the fridge (spec v1.1 §14): feed 1:1:1, 4 h at the counter, then `fridge` | Inspect at 2 h and 12 h in the fridge | `dormant` with rise about 1.90 at 2 h and about 1.45 at 12 h. While dormant with rise ≥ 1.1, observation keys follow `rise_phase` and the meaning is `INSPECT_ANY_DORMANT_RISEN_MEAN`. `bubbles` reads `none` only when rise < 1.1 as well. | auto, QA |

### AC-18 The empty jar (D-047 follow-up)

The discard now commits at "Discard" in the confirmation, and "Not today" leaves an empty jar (narrative §9.2 step 6, D-059).

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-18.1 | `moldy`, the confirmation open | "Discard" | One atomic save: the memorial is written, the old starter is gone, and the save holds the empty jar. Then the restart page (`RESTART_*`). | auto, QA |
| AC-18.2 | The restart page | "Not today" (`RESTART_BTN_LATER`) | The empty-jar screen: `EMPTY_JAR_TITLE` and `EMPTY_JAR_BODY` and a clean jar. Feed, Smell, Place and Inspect are disabled with a visible reason, or hidden (TBD-UX). Journal and Settings work. "Start again" is offered. No timer, and nothing advances on its own. | auto, T3 |
| AC-18.3 | The empty jar | Relaunch 1 min, 8 h and 30 days later, and with the clock set back 1 day | Still the empty jar. No catch-up, no events, no journal entries, no notification scheduled (AC-20.6), no crash. | auto, QA |
| AC-18.4 | The empty jar | "Start again", then a name | The new starter is `first_restart` after the first loss and `restart` after later ones (game-mechanics §8.2), rebased to now: `sim_time_unix` = `grid(now)`, never a catch-up over the empty time. "Pick for me" names it in 1 tap. | auto, QA |
| AC-18.5 | Two losses, an empty-jar stay between them | The journal | Exactly one memorial per loss. Old chapters and entries are kept with their `starter_id`. The new chapter's entries carry the new id. The empty time writes nothing. | auto, QA |
| AC-18.6 | Taps | Discard to the empty jar; the empty jar to a named starter | "Discard it", "Discard", "Not today": 3 taps. "Start again", "Pick for me": 2 taps (TBD-UX). | auto, T3 |
| AC-18.7 | Copy on the restart page and the empty jar | Review | No blame, no rush, no nag (narrative §9.1). Scientist and narrative sign off. | review |

**EC-25 is rewritten for this** (§5): a kill before "Discard" keeps the moldy jar; a kill after it never brings the moldy jar back.

### AC-19 The 8 remaining events

Rules: game-mechanics §7.4 and events-catalog §4. T4 writes each rule's unit tests. QA writes the scenarios through `Session` with the full registry. In every row the event fires in the positive scenario with its tier, cooldown and payload, and never in a negative one.

| ID | Event | Positive | Negative | Then | Check |
|---|---|---|---|---|---|
| AC-19.1 | `first_acetone` (info, one-time per player, catalog §4.1) | The first smell whose primary is `acetone` or `alcohol` (24 h unfed at the counter, V1) | Catch-up with no smell; a second hungry smell; the next starter after a discard | Fires once, on that smell. The copy says hunger (LINT-06 hunger set). | auto, T4 + QA |
| AC-19.2 | `off_to_nap` (info, 24 h) | A move to `fridge` | A second fridge move within 24 h; a move anywhere else | The move's own journal line is replaced by the event's entry (game-copy §11). `first_nap` is journal only (AC-10.7). 50 flips in a minute give at most 1. | auto, T4 + QA |
| AC-19.3 | `waking_up` (info, once per fridge stay) | After a fridge stay, the first rise crossing 1.25 upward after a feed | A rise with no fridge stay; the second rise after the same stay; leaving the fridge with no feed | Fires once per stay, on the crossing step. `first_wake` is journal only. | auto, T4 + QA |
| AC-19.4 | `fed_before_peak` (nudge, 72 h) | A 3rd feed in a row with `rise_phase` `freshly_fed`, `developing` or `active` | An `on_time` feed in between resets the count | One "Got it" button. Nudge rules hold: deferred to 08:00 in quiet hours, dropped when stale, ≤ 2 nudges a day. EC-04 (12 feeds in 2 h) fires it once. | auto, T4 + QA |
| AC-19.5 | `warm_and_quick` (info, 72 h) | A feed at `warm_spot`, or the proofing box at 26 to 30 °C | `counter`, `window_sill`, `fridge` | Fires at the peak when feed-to-peak ≤ 0.85 × the forecast for the same feed at 22 °C (spec §14.1; warm spot about 0.80). | auto, T4 + QA |
| AC-19.6 | `getting_stretchy` (info, one-time per starter) | `maturity` crosses 0.33 | Maturity already ≥ 0.33 at load; a rye-majority starter (rye share ≥ 0.5, D-069: its "pulls into strands" copy is false for rye) | Fires once per starter. A rye starter that later turns mostly wheat gets it on its first qualifying feed under 0.5 rye share (D-070). `stage_steady` is journal only. The P1 chips open with it (AC-17.6). | auto, T4 + QA |
| AC-19.7 | `big_bubble` (info, ambient, 48 h, ≤ 1 a day) | `rise_phase` enters `near_peak` with `feed_u` ≥ 0.85 | `feed_u` 0.8499; a second qualifying cycle within 48 h | Fires on the entering step, and the jar shows it (`VisualParams.big_bubble`, CLAUDE.md rule 2). Variant `_TOAST_<1 + feed_count % 3>`. The first line dropped from a return summary. | auto, T4 + QA |
| AC-19.8 | `trait_revealed` (info, one-time per trait) | Stage `steady` (AC-16.1), and a drift (AC-16.3) | The same trait again | Once per trait. A drift uses `EVENT_TRAIT_DRIFT_*`. | auto, T4 + QA |

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-19.9 | All 16 rules (D-048's 8 plus these 8), every place and flour | 30-day random schedules, 1,000 seeds | AC-10.2 and AC-10.3 still hold: per local date ≤ 2 nudges, ≤ 1 attention created, ≤ 4 live info toasts, never more than 1 attention waiting, every cooldown. | auto, QA |
| AC-19.10 | Two or more rules fire on one step | Release | One fixed tie order over all 16 (D-048's order plus T4's for the new 8, TBD-T4). From Phase 5, 18 if D-073's two stage toasts land in `RuleIndex`. They go last (AC-32.6). The same input gives the same order (PROP-12). | auto, T4 |
| AC-19.11 | `unhealthy` or `moldy` | Any step | No good-news event fires (D-048, extended): `waking_up`, `warm_and_quick`, `big_bubble`, `getting_stretchy` and `trait_revealed` join the list. | auto, T4 + QA |
| AC-19.12 | All 16 rules | PROP-12, PROP-13 | Events use no RNG. Removing any one rule leaves every starter field byte-identical. | auto, QA |
| AC-19.13 | The full registry | PERF-03 | The 14-day catch-up median ≤ 250 ms (Mac estimate, D-051). The same catch-up on the iPhone 13 Pro is recorded (MAN-D7). | auto (timed) + manual |

### AC-20 The warning-signs notification (`Notifier`, D-057)

Tested with a stand-in backend that records every call (TBD-T1). The real iOS plugin waits for an approved download and the iPhone (D-057).

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-20.1 | A new game | Any play | Off by default. No permission request until the player turns it on. While off, 0 `schedule` calls reach the backend. | auto, QA |
| AC-20.2 | On, a starter that isn't `unhealthy` or `moldy` | Backgrounded (`on_background()`) | Exactly 1 `schedule` call with `NOTIF_WARNING_TITLE` and `NOTIF_WARNING_BODY` (with `{name}`), at the first minute the sim derives `unhealthy` if nothing more is done: the same step function and environment, from the saved state, ± 60 s. | auto, QA |
| AC-20.3 | On | Any sequence of backgrounds, resumes, relaunches and kills | The backend never holds more than 1 pending notification. | auto, QA |
| AC-20.4 | A pending notification | Resume or relaunch | It is cancelled before `resumed` or `session_ready` fires. While the app is in the foreground, 0 are pending. | auto, QA |
| AC-20.5 | The forecast time falls between 22:00 and 08:00 local | Schedule | Moved to 08:00 local the next morning: later, never earlier, because the copy says it "is showing warning signs" (TBD-GD to confirm). The offset is the one read at background (CLK-06, CLK-07). | auto, QA |
| AC-20.6 | On | Background with: a fridge starter that stays out of `unhealthy` for 14 days; `unhealthy` already; `moldy`; the empty jar | Nothing is scheduled in any case. Never a notification about mold (game-copy §15). In a debug time-scale run, it is scheduled from real time, never from the scaled clock (D-068). | auto, QA |
| AC-20.7 | Any play | The backend log | Only `NOTIF_WARNING_*` keys are ever scheduled. `NOTIF_PEAK_SOON_*` and `NOTIF_HUNGRY_*` stay unused (D-025: one notification). | auto, QA |
| AC-20.8 | The same save, clock and offset | Background twice from identical states | The same `at_unix`. The forecast takes no RNG draw (`sim_state` unchanged). | auto, QA |
| AC-20.9 | The forecast on background | Timed | ≤ 250 ms, Mac estimate (TBD-ARCH; at most 14 days of steps without rules). The device time is recorded in MAN-D7, because iOS gives the pause notification only a few seconds. | auto (timed), QA |
| AC-20.10 | The iOS plugin wired | iPhone 13 Pro | The permission prompt shows once, after opting in. With the app closed, the notification arrives at its time. Tapping it opens the game, and returning cancels any other pending one. | manual (MAN-D6) |
| AC-20.11 | `NOTIF_WARNING_*` | Copy lint | Within 30 and 90 characters, in the LINT-06 safety set, no guilt. | auto (lint copy) |

### AC-21 Haptics through the hook

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-21.1 | `src/**` | Lint | `Input.vibrate_handheld` appears only in T1's haptics hook (TBD-T1). **Today** `src/view/orbit_camera.gd` calls it directly for the pinch-limit tick (Android only, ignoring the haptics setting). | auto (lint), QA |
| AC-21.2 | Haptics off | A full feed with hooch, a smell, 10 pokes, a pinch to both limits, a long press, a discard | 0 calls reach the backend (A11Y-06). With haptics on, the same script reaches it at least once, so the spy is live. | auto, QA |
| AC-21.3 | Haptics on, a fake clock | Each moment | Every UI and view moment reaches the hook as `Bus.feedback(moment)` with the moment the ux pattern names (ux §6, §8, §9, §15). T1's table (`Haptics.PATTERNS`: tap, tick, toggle_on, toggle_off, mix, discard, name, status, poke) is per moment, with first values to judge on the iPhone (D-059). The feed beats (water 3 × 150 ms, stir every 180 ms) and the smell swells are sequences T2 and T3 emit; their timing is checked within 1 frame. | auto, T2 + T3 |
| AC-21.4 | The pulse table | Read by the test | One pure table, `Haptics.PATTERNS`: every pulse 1 to 35 ms (ux §15's firm is the longest) with amplitude in (0, 1]; sound-only moments have none (D-081 removed `preview`, the only one, with the volume slider). The iPhone may change the values (D-059). | auto, QA |
| AC-21.5 | Every haptic moment | The audio trigger list | Also has a sound (ux §15: haptics are never the only cue), except the hand feed's three silent moments, `feed_hold`, `feed_tick` and `feed_bound` (D-111, D-112: the scale shows every gram). The others play from T2's hand-feed view, not the feedback id: `stir_circle` with `stir_circle_1` and `_2`, `stir_done` with `feed_scrape`, and each file exists. **6D (architecture §17.10):** `feed_target` leaves the pairs with T1's removal commit (no targets); `scale_beep` stays only as the scale's entry beep (ux §25.11), not as a haptic pair. Any new 6D moment gets a pair or joins D-111's silent list in the same commit. Two are unnamed today: the lid bump (a manual pour with the lid on, ux §25.11 "one light pulse") and the applied feed or adjust, which ux §25.11 calls `success` while the code's moment is `settle` (QA-P6-37). | auto, QA: `int/ac21_haptics::test_ac_21_5_every_haptic_moment_also_makes_a_sound` (a mutant expecting a missing `stir_circle_3` fails it). Its `HAND_FEED_SOUNDS` drops `feed_target` in wave 3 (§3C.10) |
| AC-21.6 | The iPhone 13 Pro | MAN-D4 | Every item is ticked. | manual |

### AC-22 Audio

Numbers from `audio-direction.md` (sound-designer, Phase 4 first set: 31 files, 1,930 KB, all synthesized). `python3 -I art/audio/scripts/verify_audio.py` checks AC-22.1 to AC-22.3 offline in about 3 s ("RESULT: PASS", exit 1 on any miss). It joined `run.sh`'s lints (OD-38).

**D-082 (2026-12-05, the user's call from the iPhone): no background room tone.** When nothing happens, the game is silent. The 2 Ogg loops (`room_day`, `room_night`), the `Room` bus and its 2 players, `JarAudio.room_fade()`, `room_gains()`, the night crossfade and the 3 dB duck are removed on the `no-room-tone` branch. Every sound that answers something stays. That leaves 29 WAV one-shots, 1,537 KB (QA's count of the files on a87a209 without the 2 Oggs, Mac). The sound-designer's numbers replace this one when `audio-direction.md` catches up. With no Ogg left, `verify_audio.py` decodes nothing with `ffmpeg`, and since OD-55 `run.sh` no longer requires it on PATH (R-6).

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-22.1 | `assets/audio/**` | `verify_audio.py` | Every file in the sound list exists, and no file outside it. WAV for one-shots, 44.1 or 48 kHz. Since D-082 the set has no loops and no Ogg, so `room_day` and `room_night` must be gone from the folder and from the list. The set is ≤ 2 MB. Every file has a line in `art/audio/LICENSES.md` (synthesized with its script, or CC0 with its source). | auto (lint), QA |
| AC-22.2 | Each file | `verify_audio.py` | Peak ≤ −3 dBFS. Loudness within 1 LU of its target in the sound list. No clicking edge. (The loop wrap check went with the loops, D-082.) | auto (lint), QA |
| AC-22.3 | Each synthesized file | Its script rerun into a temp folder | Byte-identical to the committed file. | auto (lint), QA |
| AC-22.4 | **Removed by D-081** (2026-12-03, the user's call): there is no in-app Sound setting. The phone's silent switch mutes the game instead (AC-22.12). What stays from this row: an old `settings.cfg` that still has `sound` or `master_volume` loads with no error and no quarantine, and the keys are ignored. | | | auto (the `no-sound-settings` branch's tests) |
| AC-22.5 | **Removed by D-081**: there is no in-app Volume setting or slider preview. The phone's volume buttons set the level (AC-22.12), and the Master bus stays at 0 dB, so the mix plays as mixed (D-056). | | | none |
| AC-22.6 | Every sound | The sound list's triggers | Each plays only from its Bus signal or Session event. Every haptic moment in ux §15 also has a sound, except D-112's three silent hand-feed moments (AC-21.5). The hand feed's sounds play from T2's hand-feed view (D-112). Every sound moment also has a visual cue. | auto, T2 + QA |
| AC-22.7 | 100 pokes in 1 s, then a feed with pops | Count voices | Never more than 6 Sfx and 2 Ui players at once, and never more than 2 bubble pops. A full pool stops its oldest voice with a 40 ms fade. There is no `Room` bus and no Room player (D-082 removed the room tone's 2). | auto, T2 |
| AC-22.8 | Bubble pops | Any state | A pop sound plays only for a pop the view draws: none under hooch, none at mold, none when still. None while a sheet is open, during the feed sequence, the smell moment or the time-lapse. | auto, T2 |
| AC-22.9 | A catch-up, or an open sheet | An event | No event chime until it is presented (`Bus.event_presented`): never during a catch-up and never behind an open sheet (AC-10.8). | auto, T2 |
| AC-22.10 | **Removed by D-082** (2026-12-05, the user's call from the iPhone): there is no room tone, so there is no `room_day` to `room_night` crossfade. The night factor still drives the kitchen's light (D-043), and nothing in the audio follows it. What replaces this row: an idle jar is silent (AC-22.13). | | | none |
| AC-22.11 | The loudest overlaps, with the phone's volume at maximum (D-081: there is no in-app volume; D-082: there is no room tone under them): a whole feed (lid, discard, scoop, pour, stir, band snap), and a later feed with Skip tapped on the discard plop, about 0.5 s in. Pops are off during a feed (AC-22.8), so the old "feed + 2 pops + room tone" mix can't happen | The master bus | Peak ≤ 0 dBFS (no audible clipping). **The OD-56 lint** (`verify_audio.py` on the sound-designer's d25238b, not merged yet) sums the WAVs on Master at 4× true peak, with the beat times parsed from `UiRoot`, `FeedMoment`, `JarAudio` and `World`, stepped at 30, 60 and 120 fps with a Skip tried on every frame. QA ran it on 2026-12-05 (Mac, an offline sum, not a device number): every feed −3.37 dBFS; the worst Skip −1.03 at 0.525 s (120 fps, the snap 80 ms after the tap, D-083), with hooch −1.03 at 1.125 s; the discard ceremony −5.44; `glass_tink` every 10 ms through the 6-voice pool −2.76; `starter_poke` every 10 ms −6.82; pokes every 100 ms plus 2 pops in phase −0.47; then `RESULT: PASS`, exit 0. Its mutant `--mutant snap-at-tap` (the snap at the tap, as before D-083) gives `FAIL overlap Skip ... true peak 1.64 dBFS is over 0` and `RESULT: FAIL (2)`, exit 1. The lint's info line, "in continuous time (no frame grid), the worst Skip is 1.39 dBFS at 0.07 s", is QA-P5-8. **6B (D-099):** the merged lint also sums the 6B lid sounds, with placeholder times until T2's `jar_lid.gd` exists. QA ran it on the phase branch at e425179 (2026-12-06, Mac, an offline sum): feeds −3.38 to −3.51 dBFS; the worst Skip −1.03 (the old lid) and −0.69 at 0.100 s (the 6B lid); twist off and arc −4.87; seat and twist on −3.16; auto and assist trips −4.76; a rattle on every tap −5.36; smell with the trip −4.43; continuous-time info 0.17 dBFS (old lid) and −0.82 (6B lid); `RESULT: PASS`, exit 0. The mutant now gives `RESULT: FAIL (4)`, exit 1: Skip and Skip with hooch for each lid, each at 1.64 dBFS. It drops back to FAIL (2) once T2's `JarLid` replaces the old lid and the old model leaves the lint. **With T2 merged** (4600383, QA's run on the rebased branch, 2026-12-06): the lint reads `JarLid` and `JarHold`'s own times (lift 0.5 s, set down 0.45 s); feeds −3.38 to −3.51; the worst Skip −0.69 at 0.100 s; the lid twists, trips, rattle and smell −3.16 to −5.36; the new hold overlaps −7.92 (tink then lift), −6.41 (tink then put back) and −0.51 (a poke and 2 pops in phase, then a lift or set down); continuous-time info −0.82; `RESULT: PASS`, exit 0. The mutant is back to `RESULT: FAIL (2)`, exit 1, at 1.64 dBFS. | auto (lint audio, once d25238b merges, OD-56) + manual (MAN-D5's listening check on the iPhone, D-069) |
| AC-22.12 | `project.godot`; the iPhone | Lint; the silent switch, the volume buttons and other apps' music | `audio/general/ios/session_category` is Ambient and `mix_with_others` is true (requested of T1). On the phone, the silent switch mutes the game, and haptics still play while it is on silent (Vibration on). The volume buttons change the game's level, each step down is quieter, and the lowest is silent. Pressed while nothing plays, they still set the game's (media) volume, not the ringer: before D-082 the room tone was always playing, so this was never tried with a silent game. The player's own music keeps playing. Sound stops in the background. On return, nothing plays until something happens (D-082). Since D-081 these are the game's only sound controls. | auto (setting) + manual (MAN-D5) |
| AC-22.13 | **D-082, idle is silent** (added 2026-12-05, Phase 5). The app open on the main screen, no sheet open, no input, no event waiting | `session_ready`, then a resume with no events, then idle | `JarAudio` makes no `Room` bus and has exactly `SFX_POOL` + `UI_POOL` players (6 + 2). No voice starts until something happens. On the iPhone, over 30 s untouched: the only sound is a soft pop when the jar visibly draws one (AC-22.8), plus a status tick or event chime only if the status or a message changes on screen at that moment. A starter that draws no pops is fully silent: no hum, hiss or loop. The jar draws none under hooch deeper than 0.15, at mold, or at zero activity (`BubblePops.pop_rate`); a dormant fridge starter may still draw a rare one. | auto, T2 (`no-room-tone`) + manual (MAN-D5) |

### AC-23 Battery

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-23.1 | The app open | `interaction_ended`, then 3 s (`IDLE_AFTER_S`) with no input | `Engine.max_fps` is 30. On `interaction_started` it is 60 again at once (PERF-02). | auto, QA |
| AC-23.2 | Any animation that isn't a camera move: a sheet opening, the feed sequence, the smell moment, the time-lapse, a card, the demo | While it runs | `Engine.max_fps` stays 60, and the 3 s idle timer restarts when it ends. **Fails today (QA, from the code):** only `OrbitCamera` emits `interaction_started` and `interaction_ended`, and `Session.start()` arms the idle timer at boot, so 3 s after launch every non-camera animation runs at 30 fps. | auto, T2 |
| AC-23.3 | An opaque full-screen sheet (journal, settings) | Open, then closed | `World` is hidden while it is open, so 3D draw calls are 0 (PERF-09), and shown again within 1 frame of closing. Low-processor mode stays off everywhere (D-065: the jar breathes continuously). | auto, T2 |
| AC-23.4 | `project.godot` | PERF-10 | `keep_screen_on` = false, render scale 0.75, MSAA 2x, unless a decision row moves them. | auto, QA |
| AC-23.5 | The iPhone 13 Pro | MAN-D7 | 10 minutes idle on the main screen: battery drop, Xcode's Energy Impact level and whether the phone gets warm are recorded, labeled "iPhone 13 Pro". | manual |
| AC-23.6 | **6D, HF-19 (ADR-020, architecture §17.7).** The real `Main` booted headless (`SliceHarness`), a feed open with the props in. About 14 s of real time, because the cap follows real frames | No touch for 10 s; then ✕ or the lid on; then a touch-down on a counter button | `Engine.max_fps` reads the feed's cap on every frame from the Feed tap until `World.is_busy()` turns false after the props' exit, with 0 changes in between, even with 10 s of no input (6C dropped to 30 after `IDLE_AFTER_S`). The feed's cap (D-124): the screen's refresh rate when the screen reports at least 120 Hz, else `Session.active_fps()` (60, which is `ACTIVE_FPS` unless `--max-fps` is set; 684cc9b), and `--max-fps` wins in a debug build. Headless Godot reports no screen rate, so test a is the 60 branch. Test b is the 120 branch (EC-73, QA-P6-56), through T1's seam (122ccd3): `set_screen_refresh_hz(120)` on every Session on the Bus, then `feed_fps()` is 120 on every frame from the Feed tap until `feed_cap_on()` turns false, through a real touch-down on a counter button and a camera-style legacy pair, with 0 changes. The window closes only once the feed is over and the World is still. A hold that outlasts the feed gets `active_fps()`, 60, and 30 comes back 3 s after it lets go. A touch before the Feed tap gets 60. 30 comes back `IDLE_AFTER_S` (3 s) after the props leave, not before. A touch-down on a button (UiRoot's new `interaction_started`) raises the cap before the release, on the same frame as the press. No forecast runs between the Feed tap and the lid going on (point 3). A spy on the Session counts one `preview_feed()` at the commit, for the result line, and the result card's comparison with last time runs only after the props leave, off the commit frame (D-116, OD-19). `--max-fps=<n>` replaces `ACTIVE_FPS` in debug builds only, and a release export ignores it (LINT-10's release-guard check). | auto, QA: `int/ac23_feed_rate::test_ac_23_6_a_feed_holds_the_full_rate` (9abd3f4, a `CounterWorldCase` on a spy Session; Mac estimate on 14dd084: 1,058 frames at 60 from the Feed tap to the settle, then 30 after 6,421 ms, because the result card's animation holds the rate as AC-23.2 says); `test_ac_23_6_b_a_120_hz_screen_holds_120_through_every_touch` (branch `qa-6d-d124-od67`, Mac estimate on 5c025cc plus QA's changes: 833 frames at 120 in the feed window over 7.0 s, 211 at 60 while a hold outlasted it, then 30 after 3,037 ms; three mutants of T1's window each fail it); T1: the flag (684cc9b, `test_max_fps_flag_is_debug_only_and_replaces_the_active_cap`) |

### AC-24 The compact feed sheet

**6D (D-115): the feed sheet is deleted, so AC-24.1 to 24.5 retire with T3's sheet removal and QA's wave 3 (§3C.10). No gate runs them after that merge.** AC-24.6 and 24.7 stay: they cover every sheet that isn't full and the HUD's hint slot, not the feed sheet.

| Row | 6D replacement |
|---|---|
| AC-24.1, 24.2 (the sheet's fit and scroll) | AC-42.24: the counter view's prop rects and free region on the SE 3 and the 17 Pro Max at 100% (ux §25.3, D-109) |
| AC-24.3 (targets) | AC-42.24: every touchable prop 60 × 60 pt with 3,600 pt² of its own; every button 44 × 44 pt |
| AC-24.4 (the ghost band line above the sheet) | AC-42.21: the band is on the jar during the feed, moved by a vertical drag on the jar, and it stays visible |
| AC-24.5 (feed like last time in 2 taps) | BT-24 and AC-42.22: Feed, then "Do it for me" |

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-24.1 | 390 × 844 pt (the iPhone 13 Pro), 100% text, every case in the ux §8.1 fit table (every P1 option open, hooch present or not) | Open the feed sheet | No case scrolls: the worst is 614 pt of the 629 pt cap (ux §8.1). Every control is visible: the hooch step, 3 schedule rows, 4 flour chips, 3 water chips, the early note, "Same as last time" and Mix. Selecting a tile never changes its size. | auto, T3 |
| AC-24.2 | Every phone in §9, at 100%, 125% and 150% | Same | The iPhone SE cases scroll exactly where ux §8.1 says they do, and no others. At 150% the sheet opens full. Mix is pinned and fully visible, and never scrolls away. No text clips. | auto, T3 |
| AC-24.6 | Any sheet that isn't full (ux §3) | Open | Its top edge is at least 160 pt below safe top + 8, and the HUD tucks away while it is open. | auto, T3 |
| AC-24.7 | The status hint slot (ux §11.1) | Every hint-slot key, including `FORECAST_HINT` with every `WINDOW_*` phrase, at 360 pt width and 100% text | Each renders on 1 line. The forecast hint shows only while the state is `freshly_fed`, `developing` or `active`. | auto, T3 |
| AC-24.3 | Same | Targets | Every control ≥ 44 pt (48 standard), schedule rows ≥ TBD-UX (64 pt in the slice), no overlap (AC-12.1). | auto, T3 |
| AC-24.4 | The jar above the sheet | A ratio picked | The ghost band line stays visible in the band above the sheet at every size (ux §8). | auto, T2 + T3 |
| AC-24.5 | Feed like last time | Feed, Mix | Still 2 taps (AC-05.3, AC-14.6). | auto, T3 |

### AC-25 The journal: merged quick place moves (OD-22)

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-25.1 | Several moves within the merge window (TBD-GD and T1: OD-22 proposed a few minutes) | Moves | One journal line, naming the final place. A move after the window starts a new line. | auto, QA |
| AC-25.2 | Same | The sim | Starter and environment bytes equal the unmerged run (AC-06.5). Merging touches only the journal. | auto, QA |
| AC-25.3 | An open merge window | Save and reload, or a kill | The merged line survives a reload. A kill leaves at most one line for the window. | auto, QA |
| AC-25.4 | A fridge move inside a window | `off_to_nap` | The event's own entry is kept (game-copy §11), and its cooldown is unchanged. | auto, QA |
| AC-25.5 | 50 flips a minute for a day | SAVE-13 | The journal stays inside its caps and the save inside 128 KB. | auto, QA |

### AC-26 Saves for the Phase 4 fields

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-26.1 | Every new saved field: trait scores and buckets, unlocks, the empty jar, notification opt-in and its pending id, the onboarding path, the merge window | Save and load, and the `save.prev` fallback | Bit for bit (SAVE-01). Corrupt values in the new fields are quarantined like any other (SAVE-05, SAVE-20). | auto, QA |
| AC-26.2 | `tests/fixtures/saves/v1_slice.json` (the frozen Phase 3 save) | Loaded by the Phase 4 build | It loads with no trait yet, notifications off, and unlocks derived from its history and maturity (TBD-GD: a v1 player past `steady` gets the `steady` unlocks at once, never locked out of what they had). If the empty jar bumps the save version (D-051), this is AC-11.4's migration test. | auto, QA |

### AC-27 The richer journal (P1, D-068)

D-068 settles it: the richer journal is what exists now, a chapter per starter, the trait card, unlock milestone lines, the Day one page and memorial pages. Nothing further is added in the MVP (no rise sketches, stage snapshots or Details switch).

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-27.1 | A starter lost and a new one started | The journal | Every entry keeps the `starter_id` of its starter. The new starter's entries form a new chapter after the memorial, and no old-starter entry follows them. Old chapters are never edited. | auto, QA |
| AC-27.2 | A revealed trait, then a drift (AC-16.1, AC-16.3) | The journal | One trait card per trait, in words (`TRAIT_*`), and one drift line (`EVENT_TRAIT_DRIFT_*`). Never a number or a bar. | auto, T1 + T3 |
| AC-27.3 | Unlocks earned in play (progression §3) | The journal | One milestone line per unlock (`UNLOCK_<ID>_TOAST`, body `UNLOCK_<ID>_BODY`, both in `en.csv`), in `Unlocks.EARNED` order when several open at once, never twice. Unlocks are per player, so a new starter neither loses them nor repeats their lines. | auto, QA |
| AC-27.4 | A starter's first real-time feed | The journal | Exactly one Day one page for a starter adopted through the tour or the skip path (AC-13.8). A "Start again" starter gets none, because the page is about taking over from M. (D-070). | auto, QA |
| AC-27.5 | Each loss | The journal | One memorial page per loss with the stats and epitaph of narrative §9.3. The cause line is `MEMORIAL_CAUSE_UNFED`, with no day count and no raw placeholder (D-142). The page still stores the count: at least 4, and at least 6 once fed (D-070). Memorial pages are never dropped by the journal caps (SAVE-13). | auto, QA + T1 |
| AC-27.6 | The whole journal | Rendered, and over a long play | Every entry kind renders with its copy (T1's `test_journal_copy`), and the journal stays inside SAVE-13's caps. | auto, T1 + QA |

### 3A.14 Carried from Phase 3 (D-052)

| Row | Phase 4 proof | Check |
|---|---|---|
| AC-02.1 | art-direction §22 (measured in Blender, 2026-11-28). Capture: the scrubber pose (720 × 1280, yaw 0), motion on, bubble pops hidden, frames at `time_override` 0.0 and 2.0 s (not real time: some 2 s pairs of the breathing sine are equal). Region: the bounding box of a ring of radius 0.038 m projected at the starter floor (y 0.008) and at `JarGeometry.surface_top_m()` + 1 mm. Metric: mean \|A − B\| over R, G and B, as a percent of full scale. Bounds: ALIVE (activity ≥ 0.3 and `hooch_depth` < 0.15) ≥ 0.02%; CALM (every non-moldy fixture) ≤ 0.40%; STILL (`hooch_depth` ≥ 0.15 or activity < 0.05) ≤ 0.005%; fixtures between 0.05 and 0.3 activity (`freshly_fed`) are checked for calm only. Art measured 0.028% to 0.145% across the fixtures, so the proposed 0.3% floor could never pass. The headless runner draws no pixels, so this is a Mac capture run, plus the feel on the iPhone (MAN-D3). | capture + manual |
| AC-02.3 | art-direction §22's visible delta per `VisualParams` field: `rise` 0.05, `level_m` 0.0015 m, `dome` 0.15, `lumps` 0.3, `bubble_density` 0.12, `bubble_size` 0.15, `peak_line` 0.1 (only while `streak_amount` ≥ 0.15), `streak_amount` 0.15, `hooch_depth` 0.1, `surface_dryness` 0.25, `sheen` 0.25, `dullness` 0.3, `fleck` 0.2, `big_bubble` 0.5, `tint` 0.03 on any channel, `mold` and `crack` any value above 0. `activity` is motion only (AC-02.1), never a still tell. A pair passes when any one field differs by at least its delta. Auto test over the 5 pairs on the §4.3 recipe fixtures. | auto, QA |
| AC-10.7 | The Phase 4 milestone pairs: `off_to_nap` with `first_nap`, `waking_up` with `first_wake`, `getting_stretchy` with `stage_steady`, `trait_revealed` with its milestone. One toast each, and the milestone in the journal only. | auto, QA |
| AC-11.4 | The first save-version bump (D-051) migrates `v1_slice.json` to a frozen expected payload (AC-26.2) | auto, QA |
| BT-12 | AC-13.2 to AC-13.6 | auto |

### 3A.15 Traceability (Phase 4)

Final round (D-069, D-070) closed on `phase-4-polish` 113784b (every track's final round: T1 and T4 559d38c, T2 1134876, T3 375df6e) plus QA's final-round tests. **covered** = a test in `tests/run.sh --strict` asserts the Then (for a capture row, the named probe rows passed; for a review row, the review is done); **part** = some of it is asserted and the rest is named with its owner; **manual** = it needs the iPhone; **waived** = dropped or deferred in writing, with its decision; **open** = nothing asserts it yet.

| Group | Rows | covered | part | manual | waived | open |
|---|---|---|---|---|---|---|
| AC-13 Onboarding | 13 | 11 | 0 | 1 | 1 | 0 |
| AC-14 Flours and hydration | 7 | 7 | 0 | 0 | 0 | 0 |
| AC-15 Places | 7 | 7 | 0 | 0 | 0 | 0 |
| AC-16 Traits and renaming | 6 | 6 | 0 | 0 | 0 | 0 |
| AC-17 Inspection | 9 | 9 | 0 | 0 | 0 | 0 |
| AC-18 Empty jar | 7 | 7 | 0 | 0 | 0 | 0 |
| AC-19 Events | 13 | 13 | 0 | 0 | 0 | 0 |
| AC-20 Notification | 11 | 10 | 0 | 1 | 0 | 0 |
| AC-21 Haptics | 6 | 5 | 0 | 1 | 0 | 0 |
| AC-22 Audio (see the D-081 and D-082 notes below) | 12 | 11 | 0 | 1 | 0 | 0 |
| AC-23 Battery | 5 | 4 | 0 | 1 | 0 | 0 |
| AC-24 Compact feed sheet and sheets | 7 | 7 | 0 | 0 | 0 | 0 |
| AC-25 Journal merge | 5 | 5 | 0 | 0 | 0 | 0 |
| AC-26 Saves | 2 | 2 | 0 | 0 | 0 | 0 |
| AC-27 Richer journal | 6 | 6 | 0 | 0 | 0 | 0 |
| **Total** | **116** | **110** | **0** | **5** | **1** | **0** |

At the start of the final round (65c0456): 88 covered, 15 part, 5 manual, 8 open.

The table is the Phase 4 exit record. **D-081 (2026-12-03, Phase 5) removed AC-22.4 and AC-22.5** with the in-app Sound and Volume settings, so AC-22 then had 10 live rows (9 covered, 1 manual), and the Phase 4 set had 114 live rows (108 covered). **D-082 (2026-12-05) removed AC-22.10** with the room tone, so AC-22 now has 9 live Phase 4 rows, and the Phase 4 set has 113 live rows. QA-P5-7 (2026-12-05) moved AC-22.6 from covered to part until D-083 merged (6eb236b). QA's strict gate on the merged tree passed the same day, so AC-22.6 is covered again: AC-22 is 8 covered and 1 manual, and the set has 113 live rows, 107 covered. D-082 also added **AC-22.13** (idle is silent). It is a Phase 5 row, so it stays out of this count: covered by the same gate, with its device half in MAN-D5.

**Status per row.** Short names: `int/` = `tests/integration/`, `t1/` `t2/` `t3/` `t4/` = each track's unit tests, `t3/onb` = `test_onboarding.gd`, `t3/p4` = `test_phase4_sheets.gd`, `t3/rows` = `test_phase4_rows.gd`.

| Row | Status | Proved by, or what is missing |
|---|---|---|
| 13.1 | covered | `t3/onb::test_full_tour_b1_to_b8` |
| 13.2, 13.3 | covered | `scenario/ac13_demo` (QA, T1's `demo_start`) |
| 13.4 | covered | `scenario/ac13_demo::test_ac_13_4_*` (105 s, D-064), `t2/places::test_demo_plays_with_input_on_and_bracketing_signals` |
| 13.5 | covered | `int/ac13_onboarding` (EC-26 included), `t1/phase4_session::test_the_onboarding_demo_never_touches_the_save` |
| 13.6 | covered | `int/ac13_onboarding`, `scenario/ac13_demo::test_ac_13_6_and_13_7_*` |
| 13.7 | covered | `t3/onb::test_skip_path_is_three_taps`, `::test_mid_tour_skip_keeps_unlocks_closed`, `t1/phase4_session::test_skip_opens_every_unlock_*`, `int/ac13_onboarding` |
| 13.8 | covered | `int/ac13_onboarding::test_ac_13_7_and_13_8_*` |
| 13.9 | covered | `t3/onb::test_full_tour_b1_to_b8` (B7 tiles, the feed, B8 and its coaches) |
| 13.10 | covered | Session half (QA): `int/ac13_onboarding::test_ac_13_10_a_kill_after_naming_resumes_b7_only_while_at_peak` (one named starter after every kill; tour and no real feed; `at_peak` through the last peak minute and not one minute later; the B7 feed closes the tour; the skip path saves `skip`). UI half (T3): `t3/rows::test_13_10_relaunch_resumes_b7_only_at_peak`, `::test_13_10_no_resume_after_skip_or_feed` |
| 13.11 | waived | Dropped (D-069): D-062 cut "Replay tutorial" from the MVP |
| 13.12 | manual | MAN-D2 |
| 13.13 | covered | `t3/rows::test_13_13_tour_minimum_taps`, skip in 3 taps (`t3/onb`), a new starter from the empty jar in 2 (`t3/p4::test_empty_jar_screen`) |
| 14.1 to 14.3 | covered | `int/ac14_15_flours_places`, `t1/phase4_sim::test_hydration_presets_keep_about_150_g` |
| 14.4 | covered | `t1/phase4_sim::test_rye_cracks_*`, `::test_consistency_reads_pasty_for_rye`, T2's FL1 to FL9 probe rows (Mobile, D-065) |
| 14.5 | covered | `t1/phase4_sim::test_unlocks_follow_progression_and_outlive_the_starter`, `t3/p4::test_compact_feed_sheet_everything_unlocked`, `int/ac27_journal` |
| 14.6 | covered | `t3/p4::test_same_as_last_caption_follows_the_choices` |
| 14.7 | covered | Stiff plans and feeds 60% (`t3/p4`), `t3/rows::test_14_7_forecast_follows_the_water_preset` |
| 15.1 to 15.4 | covered | `int/ac14_15_flours_places`; the dial's ticks in `t3/p4::test_five_places_and_the_warmth_dial` |
| 15.5 | covered | `t1/phase4_sim::test_unlocks_follow_progression_and_outlive_the_starter` |
| 15.6 | covered | `t3/p4::test_five_places_and_the_warmth_dial` |
| 15.7 | covered (capture) | T2's WS1 to WS8 and PB1 to PB8 probe rows on Mobile (D-065); `t2/places` (lift, no stacking, reduce motion) |
| 16.1 | covered | `t1/phase4_sim::test_trait_scores_reveal_and_tie_break`, `t4/trait_revealed` |
| 16.2 | covered | `int/ac16_traits::test_ac_16_2_the_sim_is_byte_identical_whatever_the_trait`: four phones, one scripted trait ring each, the same 4-day P1 schedule (rye 60%, spelt 125%, sill, box at 28 °C, fridge); four different traits revealed, and starter, environment, sim RNG, `VisualParams` and the snapshot's state are byte-identical at all 20 checkpoints |
| 16.3 | covered | `t1/phase4_sim::test_trait_drift_*` |
| 16.4 | covered | `t1/phase4_session::test_trait_reveal_reaches_the_snapshot_and_memorial`, `t3/p4::test_trait_reveal_toast_uses_the_trait_line` |
| 16.5 | covered | `int/ac16_rename` |
| 16.6 | covered | `t3/p4::test_journal_card_rename_and_merge` |
| 17.1 to 17.3 | covered | `property/p1_inspection` |
| 17.4 | covered | `t1/phase4_sim::test_surface_from_the_watch_stage_is_a_warning` |
| 17.5 | covered | `t2/p4_final_rows::test_ac_17_5_*` (the mouth from 50° in 500 ms and a spoon strand, the handle clearing the rim at every height, the 40° orbit over 3 s at 1.2 × home, reduce motion's 200 ms cut and still 3/4 view); the chip-to-move link, every inspect kind's `camera_target` through Session to a real close-up pose (`int/ac17_5_inspect_targets`); T2's Mac windowed captures (not committed) |
| 17.6, 17.7 | covered | `t3/p4::test_inspect_five_chips_and_what_it_means` |
| 17.8 | covered | `t1/phase4_sim::test_rye_cracks_show_exactly_when_the_text_says_so` |
| 17.9 | covered | `int/ac17_dormant_risen` through Session: 1.898x at 2 h and 1.454x at 12 h in the fridge (feed_u 0.5; 1.876 to 1.920 and 1.449 to 1.457 over the draws, all within the spec's 1.90 and 1.45 ± 0.05; QA's `sim.py` run gives the same to 3 decimals). Hourly inspections: 17 h still risen with the shared meaning and rise-phase keys, never `bubbles` `none`, then the `dormant` keys under 1.1. Keys exist: `t1/phase4_session::test_v11_readouts_use_catalog_keys` |
| 18.1 | covered | `int/ac18_empty_jar`, `t1/phase4_session::test_discard_commits_at_discard_*` |
| 18.2 | covered | `t3/p4::test_empty_jar_screen` |
| 18.3 to 18.5 | covered | `int/ac18_empty_jar`, `t3/p4::test_empty_jar_screen` ("Pick for me") |
| 18.6 | covered | `t3/p4::test_empty_jar_screen` |
| 18.7 | covered (review) | Narrative's review (6b57f53, 4 wording fixes) and the scientist's (a214338, 10 accuracy fixes) |
| 19.1 to 19.5, 19.7, 19.8 | covered | `t4/first_acetone`, `off_to_nap`, `waking_up`, `fed_before_peak`, `warm_and_quick`, `big_bubble`, `trait_revealed` (each also in live play and catch-up) |
| 19.6 | covered | `t4/getting_stretchy`: the crossing feed, once per starter, and D-069 and D-070's rye cases (`::test_a_mostly_rye_starter_never_gets_it_and_a_white_bread_one_does`, `::test_the_rye_cut_is_at_a_share_of_0_5`, `::test_a_rye_starter_that_turns_mostly_wheat_gets_it_then`). QA found the rye case failing on a65a262 (OD-45); sim-final fixed it in 559d38c |
| 19.9 | covered | `int/ac10_events::test_ac_19_9_p1_places_and_flours_over_random_months`: random months from a young starter with all 4 flours, the 3 hydration presets, all 5 places (box at 24 to 30 °C), smells, inspections, fridge flips, early-feed runs and foreground play; AC-10.2's caps and holds plus the new cooldowns, once-per-starter and once-per-player rules. 5 months per gate (50 at `--seeds=1000`) exercised 7 of the 8 new rules (not `big_bubble`, which T4's test covers) |
| 19.10 | covered | `t4/tie_order` (the 16-rule order is `rule_index.gd`, D-070), `t4/rule_index` |
| 19.11 | covered | `t4/good_news_guards::test_the_phase_4_good_news_never_fires_while_unhealthy_or_moldy`, `::test_the_slice_good_news_and_the_neutral_info_rules_too`, `::test_every_info_rule_is_listed_here` |
| 19.12 | covered | `t4/rule_index::test_rules_are_pure_and_deterministic`, `property/prop_sim` (PROP-13) |
| 19.13 | covered | `perf/catch_up` with the full registry. Device number in MAN-D7 |
| 20.1 to 20.5, 20.7, 20.8 | covered | `int/ac20_notifier`, `t1/phase4_session::test_notifier_plans_*`, `::test_session_schedules_*` |
| 20.6 | covered | Fridge, unhealthy, moldy and the empty jar schedule nothing (`int/ac20_notifier::test_ac_20_6_*`). Real time under a time scale or time travel (D-068): `t1/notify_real_time` (4 tests). That was a real bug, fixed in 559d38c (D-070) |
| 20.9 | covered | `perf/notify` (14 days in the fridge, fastest of 7, Mac estimate). Device number in MAN-D7 |
| 20.10 | manual | MAN-D6, after the iOS plugin |
| 20.11 | covered | `lint copy` |
| 21.1, 21.2, 21.4, 21.5 | covered | `int/ac21_haptics` |
| 21.3 | covered | T3 sends the contract's moments (`t3/p4`: `mix`, `toggle_off`, `tick`, `name`, `discard`; D-068) |
| 21.6 | manual | MAN-D4 |
| 22.1 to 22.3 | covered | `lint audio` |
| 22.4 | removed (D-081) | What D-081 keeps, merged with c5d3718: the old-save rule, `t1/phase4_session::test_d_081_old_sound_and_volume_keys_load_quietly` (the keys are ignored with no error and no quarantine, a Session boots on the file, and the next save drops them). `t2/p4_final_rows::test_d_081_master_stays_at_0_db_and_haptics_are_separate`: Master stays unmuted at 0 dB from an old sound-off file, through a feed, a smell, pokes, the time-lapse and a settings save (its `room_fade()` step is removed on `no-room-tone`, f3ff99d; it passes there, 17 checks, QA ran it on d4b1f67). No Sound or Volume row: `t3/p4::test_settings_time_lapse_and_no_sound_rows`, `t3/phase5_settings::test_settings_root_order_and_header`. These replace `test_ac_22_4_sound_off_mutes_master_and_haptics_still_fire` and `test_settings_sound_volume_time_lapse`. `test_sound_settings_round_trip` is now `t1/phase4_session::test_settings_round_trip` |
| 22.5 | removed (D-081) | `t2/jar_audio::test_d_081_jar_audio_leaves_master_at_0_db` (no settings or volume API; Master, Sfx and Ui stay at 0 dB, and since D-082 there is no Room bus to check), merged with c5d3718. The volume half of the old crossfade test went with D-081; the rest, `test_room_crossfade_is_equal_power_at_every_night_factor`, goes with D-082 (22.10). The slider's 28 pt thumb check went with the slider (`t3/rows::test_hud_variant_ease`, renamed from `test_volume_thumb_and_variant_ease`) |
| 22.6 | covered (merged at 6eb236b, QA-P5-7 closed) | `t2/jar_audio::test_every_mapped_file_exists_and_imports`, `::test_beats_map_to_their_sounds`, `int/ac21_haptics::test_ac_21_5_*` prove the map. D-083 (d4b1f67) proves the UI sends each step: `t3/feed_place_smell::test_d_083_a_normal_feed_sends_hooch_every_beat_and_one_settle`, `::test_d_083_skip_at_each_beat_ends_with_exactly_one_settle`, `::test_d_083_reduce_motion_sends_only_the_settle` (each also counts exactly one `feedback(&"settle")`), and the jar plays them: `t2/jar_audio::test_d_083_a_normal_settle_snaps_at_once_over_the_stir_fade`, `::test_d_083_skip_on_the_discard_plop_snaps_80_ms_later`, `::test_d_083_skip_fades_every_feed_sound`. QA ran all 12 `test_d_08*` tests on d4b1f67: "RESULT: 12 passed, 0 failed, 0 skipped". QA's strict gate on 14d58c6 (`phase-5-validation` 20cd4ba, `no-room-tone` merged at 6eb236b, plus QA's `RUN_TIMEOUT_S` change), 2026-12-05: "RESULT: 703 passed, 0 failed, 0 skipped", "RUN: PASS (godot 703 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", with all 12 among them |
| 22.7 | covered | `t2/p4_final_rows::test_ac_22_7_*` (100 pokes then a feed, the oldest voice stopped with a 40 ms fade, at most 2 pops), on `JarAudio`'s own voice books, so the headless counts are real (OD-44). D-082 (`no-room-tone` ce23b48): the pool test is now `::test_ac_22_7_pools_never_exceed_6_sfx_2_ui_under_100_pokes_then_a_feed`. It asserts `get_bus_index("Room") == -1` and that every `JarAudio` player is in the Sfx or Ui pool. QA ran the 3 `test_ac_22_7_*` tests on d4b1f67: "RESULT: 3 passed, 0 failed, 0 skipped" |
| 22.8 | covered | `t2/p4_final_rows::test_ac_22_8_a_pop_sounds_only_for_a_pop_the_view_draws`, `::test_ac_22_8_no_pop_sound_under_a_sheet_the_feed_the_smell_or_the_time_lapse` |
| 22.9 | covered | `t2/p4_final_rows::test_ac_22_9_no_chime_until_the_event_is_presented` (a 3-day resume with 2 events), `t3/p4` (`event_presented` when a card shows) |
| 22.10 | removed (D-082) | `t2/jar_audio::test_room_crossfade_is_equal_power_at_every_night_factor` and `JarAudio.room_gains()` are removed on `no-room-tone` (f3ff99d). Nothing replaces the crossfade; AC-22.13 checks the silence |
| 22.11 | manual | MAN-D5's loudest-overlap listening item on the iPhone (D-069), now with no room tone under it (D-082) |
| 22.12 | covered | `lint/p4_settings` (Ambient, `mix_with_others`). Device check in MAN-D5: the silent switch, the volume buttons (D-082: also pressed while nothing plays), haptics on silent, other apps' music (D-081) |
| 22.13 | covered (merged at 6eb236b); device half manual (MAN-D5) | `t2/jar_audio::test_d_082_idle_is_silent` (f3ff99d): the buses are exactly Master, Sfx and Ui; `JarAudio` has 8 players (`SFX_POOL` + `UI_POOL`); after `session_ready` and a 10 min resume with no events, 6 s of stepped frames start no voice and load no stream. Pops are left out on purpose (`BubblePops` isn't stepped): a pop answers one the jar draws, which AC-22.8 tests. **QA ran it on d4b1f67:** PASS (19 checks). Two mutants in `world.gd`, a `glass_tink` added to `_on_session_ready` and then to `_on_resumed`, each fail it (`no voice started after session_ready and a resume: expected [], got ["glass_tink"]`, then `RESULT: 0 passed, 1 failed, 0 skipped`), so both paths are really exercised. QA's strict gate on 14d58c6 (`phase-5-validation` 20cd4ba, `no-room-tone` merged at 6eb236b, plus QA's `RUN_TIMEOUT_S` change), 2026-12-05: "RESULT: 703 passed, 0 failed, 0 skipped", "RUN: PASS (godot 703 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", the test among them. Device check in MAN-D5: 30 s untouched, a pop only for a pop you see, silence with none |
| 23.1 | covered | `int/ac23_idle_cap` |
| 23.2 | covered | T2's `World.is_busy()` report (`t2/places`), `t3/p4::test_ui_tweens_report_busy_to_the_frame_cap` |
| 23.3 | covered | Low-processor mode off (`lint/p4_settings`). UI half: a full sheet sends a zero-height jar region (`t3/rows::test_23_3_full_sheet_covers_the_jar`). View half: `t2/p4_final_rows::test_ac_23_3_world_hidden_under_an_opaque_sheet_and_back_within_a_frame`; T2's Mac windowed run counted 0 draw calls covered and 7 shown (Mac estimate) |
| 23.4 | covered | `lint/p4_settings`, `t1/project_settings` |
| 23.5 | manual | MAN-D7 |
| 23.6 | covered (6D), at 60 and at 120 (D-124) | `int/ac23_feed_rate` (9abd3f4; test b, the 120 branch, EC-73, on `qa-6d-d124-od67`), T1's `test_max_fps_flag_is_debug_only_and_replaces_the_active_cap` (684cc9b) and D-124's rule and window in `test_phase6d_core_session` (122ccd3) |
| 24.1, 24.3 | retired (6D, D-123) | The feed sheet and `t3/p4::test_compact_feed_sheet_everything_unlocked` are deleted; AC-42.24 replaces them (§3A AC-24) |
| 24.2 | retired (6D, D-123) | The sheet's fit and scroll tests are deleted with it; AC-42.24 replaces them |
| 24.4, 24.6 | 24.4 retired (6D, AC-42.21 replaces it); 24.6 covered | `t3/p4::test_jar_band_and_hud_tuck` (24.6) |
| 24.5 | retired (6D, D-123) | The caption test is deleted with the sheet; BT-24 and AC-42.22 replace it (`int/hand_feed_repeat`, 4197df8) |
| 24.7 | covered | The forecast hint only while rising (T3, 1eded9d), every hint key on 1 line at 360 pt (`t3/rows::test_24_7_every_hint_is_one_line_at_360`) |
| 25.1 | covered | `t1/phase4_session::test_quick_moves_merge_into_one_journal_line`, `t3/p4::test_journal_card_rename_and_merge` |
| 25.2 | covered | `int/ac06::test_ac_06_5_*` |
| 25.3 | covered | `int/ac25_journal_merge::test_ac_25_3_*`: the merged line is bit-identical after a close and a kill, keeps its uid, still merges a move made after the relaunch, holds one line after a kill at each of the 4 save fault points (naming the place the save holds), and a move after the window starts a new line |
| 25.4 | covered | `int/ac06` (D-067), `t4/off_to_nap` |
| 25.5 | covered | `int/ac25_journal_merge::test_ac_25_5_*`: 50 flips a minute (6 h per gate, the full day at `--seeds=1000`; QA ran the full day: 72,000 flips, 10 lines added, save 13,364 bytes, 74 s) and bursts just past the window for 2 days (567 bursts, 278 move lines, the byte cap holds, save 108,052 bytes of 128 KB); the memorial and Day one are kept |
| 26.1 | covered | `int/ac26_save_fields`: the tour adoption (onboarding path), a rich mid-game (trait ring with warm and cool hours, a revealed trait, unlocks, the feed reference time, an open merge window, notifications on) and the empty jar with its memorial, each bit for bit through a close and relaunch and through the `save.prev` fallback; 12 corrupt new-field values (unknown trait, past trait, challenger, unlock, path, memorial trait; text in place of numbers; a bucket as a number; the empty flag as text) are each quarantined with `save.prev` loading bit for bit and no logged error, against a control that loads. The pending notification id is the constant `Notifier.WARNING_ID` in the OS, never saved; a relaunch cancels it (AC-20.4) |
| 26.2 | covered | `t1/phase4_session::test_od_29_old_saves_get_the_unlocks_they_earned`, `save/year_and_v1::save_11_*` |
| 27.1, 27.3 | covered | `int/ac27_journal` |
| 27.2 | covered | `t1/phase4_session::test_trait_reveal_reaches_*`, `t3/p4` (trait toast, journal card) |
| 27.4 | covered | One page each for the tour and the skip path (`int/ac13_onboarding`); none for a seeded or a "Start again" starter (`int/ac27_journal`), and exactly one after a loss and a new starter (`int/ac25_journal_merge`) |
| 27.5 | covered | `t1/memorial_pages` (each loss's page with every narrative §9.3 stat, never dropped by the caps), `t1/memorial_days` (`{days}` at least 4, 6 once fed, D-070), `int/ac18`, and memorials kept through 2 days of bursts and 120 days of care (`int/ac25_journal_merge`, `save/year_and_v1`) |
| 27.6 | covered | `t1/journal_copy` (with D-067), `save/year_and_v1::save_13_*` |

**The carried rows (§3A.14):**

| Row | Status | Proved by, or what is missing |
|---|---|---|
| AC-02.1 | manual | Art's measured bounds (§3A.14). The headless runner draws no pixels, so the capture is a Mac windowed run, and the feel is MAN-D3 on the iPhone |
| AC-02.3 | covered | `int/ac02_visible_delta`: the 11 §4.3 recipe fixtures, mapped; every pair clears art's deltas (largest tells: `freshly_fed`/`at_peak` rise ×22.3, `at_peak`/`collapsing` dome ×7.9, `freshly_fed`/`hungry` rise ×10.0, `hungry`/`unhealthy` rise ×10.2, `moldy` against each other state by `mold`) |
| AC-10.7 | covered | `int/ac10_7_milestone_pairs`: `getting_stretchy`, `trait_revealed`, `off_to_nap` and `waking_up` each raise one toast and write one journal entry; `first_rise` yields to `waking_up`; no move line for `first_nap`; nothing is raised or journaled under `first_nap`, `first_wake` or `stage_steady` (game-copy §14.1; the MVP journal has no separate stage line, D-068) |
| AC-11.4 | waived | D-069: no save version change in Phase 4 |
| BT-12 | covered | AC-13.2 to AC-13.6 |

**Not closed at the Phase 4 exit:** no auto row. What remains is the user's, on the iPhone: MAN-D0 to MAN-D7, which carry the manual rows 13.12, 20.10 (after the notification plugin, D-057), 21.6, 22.11, 23.5 and AC-02.1's feel.

---

## 3B. Phase 5 acceptance criteria (AC-28 to AC-37)

Owner: `qa-engineer`. Drafted 2026-12-03 on `phase-5-validation` (16b68a7).

**Scope:** D-072 (iOS validation on the user's iPhone 13 Pro, free provisioning, nothing submitted). **Sources:** ux-design §21 (ux's abef92e: Settings order, erase, privacy, credits and licenses, alert permission states, HUD height tween, tap budgets), progression §4.1 (designer's e32da8e: OD-46 stage milestones, cases SM-1 to SM-13), D-057, D-062, D-065, D-068, D-071 (OD-46, OD-47), D-072, architecture §5.3, §11.

**Rules for this section:**
- **Device rows** run on the user's iPhone 13 Pro and are labeled "iPhone 13 Pro (device)" with the commit. Mac numbers are labeled "Mac estimate". The 4 iPhone sizes are checked in a Mac window only (AC-37), because the simulator can't render (D-044).
- **Free provisioning:** no paid account, no TestFlight. Every device step uses tools that work on a development-signed app: `tools/build/export_ios_device.sh`, `xcrun devicectl`, `xcrun xctrace`, Xcode's gauges, and iOS Settings.
- **The Check column names who writes the test**, as in §3A: QA, T1 (`t1-core`), T2 (`t2-view`), T3 (`t3-ui`). `manual` rows point to their MAN-P5 step (§6).
- **Gating:** as in §3A. A row that needs a track's new API lands with that track's commit, never as a skipped file.
- `TBD-T1`, `TBD-T2`, `TBD-T3` mark a name that track still has to publish.

### AC-28 The warning alert on the device (D-057, D-068, ux §21.5, MAN-D6)

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-28.1 | Desktop, or the plugin missing or failing to start | Settings | `notification_permission()` is `unavailable`. The Warning alert row and its divider are hidden. Nothing calls the plugin. | auto, T1 + T3 |
| AC-28.2 | A new install, or after Erase (`not_asked`) | Launch, the whole tour, the skip path, a feed, an event card, the `warning_signs` sheet | iOS's permission prompt never shows. 0 permission requests reach the backend before the toggle is tapped. | auto, T1 (stand-in backend); manual MAN-P5.6 |
| AC-28.3 | `not_asked` | Tap the toggle On | The thumb slides On and the row is inert (`asking`). iOS's prompt shows once. Allow gives `granted`, the toggle stays On, and the intent is saved. 3 taps from the main screen (ux §7). | auto, T3 (state machine); manual MAN-P5.6 |
| AC-28.4 | The prompt | Don't Allow | `denied`: the toggle is Off and disabled, with `NOTIF_PERM_DENIED_NOTE` and the "Open iOS Settings" button. No toast, no sound, no error color. 0 `schedule` calls. Tapping the toggle shows no prompt. | auto, T3; manual MAN-P5.6 |
| AC-28.5 | `denied` | "Open iOS Settings", allow, come back | iOS Settings opens on Sourdough's page. On resume the row is On (state 3) with no prompt, and the next background schedules exactly 1 alert. | manual MAN-P5.6 |
| AC-28.6 | `granted`, intent on, an alert pending | Toggle Off | The pending alert is cancelled at once (the plugin's pending list is empty) and nothing arrives. It stays off after a relaunch. | auto, T1 (stand-in); manual MAN-P5.6 |
| AC-28.7 | `granted` | Notifications turned off in iOS Settings while the app is away | On resume the row shows state 5 (like denied), in Settings only. No toast, card or badge. 0 `schedule` calls while denied. The intent stays on. | auto, T1 + T3; manual MAN-P5.6 |
| AC-28.8 | `asking` | 10 s with the app active and no answer from the plugin | The row falls back to `not_asked` (state 1), never stays inert (ux §21.5, asked of T1). | auto, T1 |
| AC-28.9 | On, `granted`, a starter on the counter | The dev overlay's "send a test notification" (D-068), then swipe home | One real notification arrives at the lead time T1 publishes (TBD-T1), with `NOTIF_WARNING_TITLE` and `_BODY` and the starter's name. Tapping it opens the game with the usual resume, and no other alert is pending after the resume (AC-20.4). | manual MAN-P5.6 |
| AC-28.10 | On, `granted` | Swipe home with a starter on the counter | Exactly one pending request, id `warning_signs`, at the forecast time, moved to 08:00 if it falls in quiet hours (AC-20.5). Read from the debug log line T1 adds (TBD-T1). A resume cancels it. | manual MAN-P5.6; auto, T1 (stand-in) |
| AC-28.11 | `ios/plugins/` and `third_party/` | Lint | Only the `.gdip` and the two xcframeworks are in `ios/plugins/` (D-072): no editor plugin, nothing that runs Ruby. The source and `LICENSE` are in `third_party/`, and the `LICENSE` ships in the PCK (AC-29.3). | auto, QA (lands after T1's plugin commit) |

### AC-29 Privacy, credits and licenses (ux §21.3, §21.4)

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-29.1 | Settings | Privacy | 2 taps. `PRIVACY_TITLE`, then `PRIVACY_BODY_1` to `_6` in order. No links, no icons. Back is pinned. The page says the same as the store privacy answers (narrative's draft): no data collected, fully offline. | auto, T3; review, narrative |
| AC-29.2 | Settings | Credits and licenses, then each row | 3 taps to a license, 4 to a Godot part. The version line equals `application/config/version` (0.2.0) and `GameSession.APP_VERSION`. The rows are Godot Engine, Parts inside Godot, Figtree, Fraunces, Notification Scheduler, and Sounds (not a button). | auto, T3 |
| AC-29.3 | Each iOS preset (`iOS`, `iOS (no shader baker)`) | `python3 -I tools/qa/check_export_licenses.py` | Both `OFL.txt` files and every `LICENSE*`, `COPYING*` and `NOTICE*` under `third_party/` are in the exported PCK, byte for byte (SIL OFL 1.1, condition 2). **Fails on 16b68a7 (2026-12-03):** 4 missing (`figtree/OFL.txt` 4,388 bytes and `fraunces/OFL.txt` 4,391 bytes, in both presets), "RESULT: FAIL (2 license files, 2 presets, 4 missing)", exit 1. **Passes on T1's 39b58f2** (QA ran it on an extract of that commit): "RESULT: PASS (3 license files, 2 presets, 0 missing)", the two OFL texts plus the plugin's `LICENSE` (1,119 bytes) in both presets.<br>**Phase 7 wave 1 (a4aa13b): the baked pack too (D-084), and by the pack's own file table.** The lint parses the PCK's file table (format 4 on 4.7.2) and checks each file at its `res://` path, byte for byte, instead of searching the pack's bytes. `third_party/` is outside the pack (`.gdignore`), so the plugin's `LICENSE` passes when a pack file holds exactly its bytes, and the lint names it (`res://ios/plugins/NotificationSchedulerPlugin.LICENSE.txt`, the file the credits page reads). `--baked` also exports the `iOS` preset windowed, as `export_ios_device.sh` does (under `GODOT_WINDOW_LOCK` when set, restoring `project.godot`), and requires baked shaders: `res://.godot/shader_cache/**/*.metal.cache`, which a headless pack never has. `run.sh --strict` passes `--baked`; a plain `run.sh` stays headless. Ran 2026-12-22: headless "RESULT: PASS (3 license files, 1 data files, 2 packs, 0 missing; baked pack not checked (no --baked))"; `--baked` "RESULT: PASS (3 license files, 1 data files, 3 packs, 0 missing; baked pack 13249 KiB with 49 baked files)" in 32 s (42 shader caches; the baked check now counts only those). In the sharded strict gate on 86e3b89 plus QA's wave 1 changes: "RESULT: PASS (3 license files, 1 data files, 3 packs, 0 missing; baked pack 13261 KiB with 42 baked shaders)". Mutations caught: one byte flipped in `figtree/OFL.txt` ("is in the pack, but its 4388 bytes differ"), and the data file and the plugin license dropped from the table (2 missing). | auto, QA (`run.sh` lint `licenses` from Phase 5, OD-49 and D-078; the baked pack under `--strict` from Phase 7) |
| AC-29.4 | A license page | Open Figtree, Fraunces, the plugin | The words equal the file's words in order, none missing or added (compared with whitespace collapsed, since the page reflows hard-wrapped lines, ux §21.4). Text, not catalog keys. | auto, T3 |
| AC-29.5 | Godot Engine, and each part | Open | Godot's copyright lines and `Engine.get_license_text()`. Each part's copyright lines, then each named license's full text from `get_license_info()`, once. Non-empty on the iOS template. | auto, T3 (Mac); manual MAN-P5.9 (the iPhone) |
| AC-29.6 | The longest license page at 150% text | Open on the iPhone | The first screen shows by the end of the 200 ms push. No frame over 33 ms while it opens (the F3 frame line, or xctrace Hitches). | manual MAN-P5.9; capture, Mac estimate |
| AC-29.7 | Every license page at 150% on the SE width (375 pt) | Scroll to the end | No word or URL runs off screen (`AUTOWRAP_WORD_SMART`). Body text ≥ 16 pt. Back stays pinned. | auto, T3 |

### AC-30 Erase all data (D-062, ux §21.2, `Session.erase_all_data()`)

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-30.1 | `is_first_run()` is true | Settings | The Erase row is hidden. | auto, T3 |
| AC-30.2 | A played game | Erase all data, Erase all data, Erase everything | 4 taps from the main screen (one scroll allowed at larger text). Step 1 lists the starter, the journal and the settings. No erase string names the starter. | auto, T3 |
| AC-30.3 | Step 1 or step 2 | ‹, a swipe down on the header, "Keep everything", or Back | Nothing changes: `save.json`, `save.prev` and `settings.cfg` are byte-identical before and after. | auto, QA |
| AC-30.4 | Step 2 just shown | A tap on "Erase everything" within 500 ms of its page transition ending (a double tap carried over from step 1) | Ignored, and the button looks normal. A tap after 500 ms works. Same on step 1. | auto, T3 |
| AC-30.5 | Erase confirmed | `erase_all_data()` | Returns `OK`. Memory equals a fresh first launch: a new gifted starter, `is_first_run()` true, default settings, no events, journal, memorials, unlocks or traits. Signals in this order: `Bus.settings_changed`, `state_changed`, `data_erased`. `session_ready` doesn't fire again. Then B1 shows exactly as on a first launch. | auto, QA (integration) + T1 |
| AC-30.6 | After the erase | The files | `user://saves/` holds exactly one new save, the same as a fresh install's first launch. No `save.prev` or `save.tmp` from the old game. `settings.cfg` has the defaults. The pending alert is cancelled. Notifications intent off, `notifications_asked` false. The quarantine folder: TBD-T1 (privacy F6 promises "everything", so QA expects it emptied). | auto, QA |
| AC-30.7 | A write error during the erase (fault injection) | Erase | Returns the error and emits nothing. The cover fades back to step 2 with `ERASE_FAILED` in words. "Erase everything" again finishes the job. | auto, T1 + T3 |
| AC-30.8 | A kill at each erase step (fault points TBD-T1) | Relaunch | Either the old game or a first run, never a mix of the two, never a crash, never a quarantine of good data. | auto, QA |
| AC-30.9 | The iPhone, the alert allowed or denied before | Erase, then turn the alert on | No iOS prompt. The row goes straight to state 3 or 4 after a moment in `asking` (iOS remembers). | manual MAN-P5.9 |

### AC-31 Offline, airplane mode, and a kill mid-save

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-31.1 | `src/**`, `project.godot` | LINT-NET (was LINT-02, which never existed as a test: QA-P8-1) | No network class anywhere (unchanged). The notification plugin is native code under `third_party/`, outside LINT-NET's `native/` scan: D-072's source review found no network calls, and AC-31.4 checks the device. Phase 8's own plugin source in `native/ios/` is scanned. | auto, QA |
| AC-31.2 | The iPhone in Airplane mode, Wi-Fi off | A cold launch, then a feed, a smell, every inspect choice, a move, the journal, Settings, a swipe home and back, a swipe away and a relaunch | Everything works as it does online. No error, no wait, no "offline" wording anywhere. | manual MAN-P5.7 |
| AC-31.3 | Airplane mode | Turn the alert on, swipe home | The permission prompt and the local alert work offline. | manual MAN-P5.7 |
| AC-31.4 | iOS App Privacy Report on (Settings, Privacy & Security) | 15 min of play, online | Sourdough shows no network activity and no contacted domains. The "find devices on your local network" prompt never appears. | manual MAN-P5.7 |
| AC-31.5 | The Mac | SAVE-21 (§2.4) | Every SIGKILL round loads with 0 quarantined, loses no save that had finished, and never falls back past the one being written. | auto, QA |
| AC-31.6 | The iPhone, a debug build with T1's `--qa-save-loop` hook | `tools/qa/ios_kill_mid_save.sh --rounds=20` (the Mac, over USB) | 20 SIGKILLs mid-save. Each round's copied folder passes `tools/qa/save_file_check.py`: one file wins the load order with nothing bad ahead of it, and its count is at least the last `saved` count seen. The next launch's `loaded` line matches that prediction (`ok=true`, same file and count, `quarantined=0`). Labeled "iPhone 13 Pro (device)". **Mac estimate against T1's real hook (39b58f2, 2026-12-03):** `--mac --rounds=10` gave "10 kills, 0 failed checks", "RESULT: PASS" in 21 s. 6 kills landed between saves, 3 with a newer `save.tmp` beside a good `save.json`, and 1 after the rotate and before the rename (`save.json` absent, `save.tmp` won and loaded with count 9964). | manual, scripted (MAN-P5.4) |
| AC-31.7 | The iPhone, the normal build | Feed, then swipe the app away at once (MAN-D6) | The feed is there once, in the jar and the journal (AC-11.3). | manual MAN-P5.5 |

### AC-32 Stage milestones (OD-46, progression §4.1) and the journal trim (OD-47)

The cases are the designer's SM-1 to SM-13, updated for D-073 (progression §4.1 at the designer's b3f6e32): the `stage_mature` and `stage_seasoned` toasts get events-catalog entries from narrative, so their toast key is whatever that entry names. Line = a `milestone` entry with `data.milestone` `"stage"`, `data.stage` the stage, `text_key` `MILESTONE_STAGE_<S>_TITLE`, `data.body_key` `MILESTONE_STAGE_<S>_BODY`, `at_unix` the feed's time.

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-32.1 (SM-1) | Maturity just under 0.33 after a real peak (`peak_rise` ≥ 1.5, vigor ≥ 0.6, not mostly rye) | A 1:2:2 feed crosses 0.33 | One `stage_steady` line, right after the feed line and before `getting_stretchy` and the unlock lines. Raised toasts: `getting_stretchy` and `trait_revealed`, no stage toast. The day's info count goes up by 2, not 3. | auto, QA + T1 |
| AC-32.2 (SM-2, SM-3) | SM-1, then 3 more feeds; or a feed that stays under 0.33, or one after a peak under 1.5× | Feed | No second `stage_steady` line, and no line from a feed that doesn't cross. | auto, QA |
| AC-32.3 (SM-4) | Maturity just under 0.50 | A feed crosses it | One `stage_mature` line and one raised `info` event whose toast reads the key named in narrative's catalog entry for `stage_mature` (D-073; not necessarily `MILESTONE_STAGE_MATURE_TOAST`). The info count goes up by 1. No `EVENT_*` journal line for it. | auto, QA + T1 |
| AC-32.4 (SM-5) | SM-4 with 4 info toasts already admitted that local day | The crossing feed, then the next feed after local midnight | The line is written at the crossing, with no toast. The next day's feed raises the toast once, with no second line. | auto, QA |
| AC-32.5 (SM-6) | A mostly-rye starter (rye share ≥ 0.5) | Crosses 0.33, then 0.50 | The `stage_steady` line and the trait toast, no `getting_stretchy` (D-069). At 0.50, as AC-32.3. | auto, QA |
| AC-32.6 (SM-7) | Starters at 0.329, 0.499 and 0.829 | A 14-day catch-up, and `debug_advance` | No stage line and no stage event. No stage rule in either `step_registry()` list, so PERF-03 is unchanged. If the two toasts are built as rules (D-073), they sit at the end of `RuleIndex` with `on_steps` false and `background` false, and T4's `test_tie_order.gd` gains the two ids last. If the director has T1 build the toast outside `RuleIndex`, only the behavior in this row holds. | auto, QA (+ T4 for the tie order) |
| AC-32.7 (SM-8) | A forced post-feed `unhealthy` (rule level) | The crossing feed | No line and no toast. Both come on the next clean feed (CLAUDE.md rule 5: never "ready to bake" next to warning signs). | auto, T1 |
| AC-32.8 (SM-9) | Discard at mold, Start again | Take the new starter to `steady` and `mature` | The new chapter gets its own lines and its own `stage_mature` toast. The old chapter's lines are kept. No unlock lines the second time. | auto, QA |
| AC-32.9 (SM-10, SM-11) | Saves at maturity 0.40, 0.55 and 0.85 with no stage lines | Load, then one feed | 0.40: one `steady` line dated at that feed, no toast. 0.55: `steady` then `mature`, only the `mature` toast. 0.85: 3 lines in stage order, only the `seasoned` toast, and the `mature` toast never fires later. | auto, QA (fixtures) |
| AC-32.10 (SM-11) | Maturity just under 0.83 | A feed crosses it | A `stage_seasoned` line and one raised `info` event with the key from narrative's catalog entry for `stage_seasoned` (D-073). One info slot, a retry on the next feed when the day is full (as AC-32.4), no `EVENT_*` journal line. | auto, QA |
| AC-32.11 (SM-12) | The same save and action list, twice | Run | The same lines, keys, order, times and raised events. | auto, QA |
| AC-32.12 (SM-13) | The journal filled past `BYTE_CAP` after the 3 stage lines | Trim | All 3 stage lines survive (`milestone` entries are never dropped, SAVE-13). | auto, QA |
| AC-32.13 | Any stage line or toast | Return summary, demo, empty jar | Never in a return summary, never in the onboarding demo (EC-26), never on the empty jar. | auto, QA |
| AC-32.14 | `MILESTONE_STAGE_*` keys | Copy lint | Every `_TITLE` and `_BODY` key exists, and so do the 2 toast keys the events catalog names (D-073). `MILESTONE_STAGE_STEADY_TOAST` stays unused. No `mature` line says "doubles" (a rye starter peaks at about 1.65×, spec §4). | auto, QA (lint copy) + review, narrative |
| AC-32.15 (OD-47) | A move after T1's trim | The journal | The move line keeps only the place and the temperature (field names TBD-T1), not the whole environment record. Its text is unchanged. | auto, T1 + QA |
| AC-32.16 (OD-47) | The frozen `v1_slice.json` and a Phase 4 save with full move records | Load, render, save, load | Old move lines render the same text. The save passes SAVE-01 and SAVE-11. Trim on load or keep as is: TBD-T1. | auto, QA |
| AC-32.17 (OD-47) | AC-25.5's worst case (2 days of bursts just past the merge window) | Save | Smaller than Phase 4's 108,052 bytes (84% of 128 KB). The new size is recorded, Mac estimate. t1-core reports 107,837 bytes on its branch (their run, not QA's): the count cap binds now, so 395 move lines are kept against 278 before. Their run of AC-25.5 also caught a real bug: a merged move line grew after the cap check (102,406 > 102,400 bytes), fixed by `JournalEntry.trim_capped()` after every merge. | auto, QA |

### AC-33 Device clock changes (architecture §5.3 on the iPhone)

iOS: Settings, General, Date & Time, turn "Set Automatically" off, then set the date, time or time zone. Every row ends by turning "Set Automatically" back on.

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-33.1 | A starter on the counter, the app swiped away | Clock forward 1 day, open | One catch-up of 1 day: a short time-lapse and at most 3 summary lines, with no blame. The state is the one F3's +1 d gives from the same save (CLK-01 on the device). | manual MAN-P5.8 |
| AC-33.2 | Same | Clock back 3 h, open | Nothing changes: same state, no summary, no repeated journal line or event (CLK-03). | manual MAN-P5.8 |
| AC-33.3 | Same | Clock back 8 h, open; then "Set Automatically" on, open again | The first open re-anchors with the state unchanged and no summary (CLK-16). The second credits the 8 h once (CLK-17, the known limit). | manual MAN-P5.8 |
| AC-33.4 | The app open on the main screen | Time zone moved 9 h ahead (pick a city), back to the app | No catch-up and no summary: the sim runs on Unix time (CLK-07). Journal times and the forecast hint show in the new zone. A feed then works as usual. | manual MAN-P5.8 |
| AC-33.5 | Free provisioning (D-058) | Any clock change | If iOS won't open the app with the clock moved (the free profile has a 7-day validity window), turn "Set Automatically" on and the app opens with its save intact. Record it as iOS behavior, not a game bug. | manual MAN-P5.8 |

### AC-34 A 15-minute battery and thermal session (PERF-08, AC-23.5)

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-34.1 | The iPhone unplugged, battery ≥ 80%, brightness 50% with auto-brightness off, Low Power Mode off, other apps closed, the silent switch off and the phone's volume at medium | 15 min: 5 idle on the main screen, 5 of play (turn, feed, smell, inspect, a move, open each sheet), 5 idle | Recorded, labeled "iPhone 13 Pro (device)": battery % before and after, Sourdough's line in Settings, Battery, the thermal state over time, CPU %, and the F3 frame line at 0, 5, 10 and 15 min (§7, battery and thermal method). | manual MAN-P5.10 |
| AC-34.2 | Same | Thermal state | Never `serious` or `critical`. | manual MAN-P5.10 |
| AC-34.3 | Same | The frame line | The idle cap reads 30 (AC-23.1). The p95 frame time at minute 15 is within 10% of minute 0's, so no thermal throttling. | manual MAN-P5.10 |
| AC-34.4 | Same | Touch the back of the phone at the end | Warm is fine. Hot is a fail. | manual MAN-P5.10 |
| AC-34.5 | Same | The battery drop | Recorded against OD-52's proposal (≤ 3% in 15 min). | manual MAN-P5.10 |

### AC-35 The carried waivers (D-052, Phase 3 to Phase 5)

| ID | Carried row | Device check | Check |
|---|---|---|---|
| AC-35.1 | AC-01.5 draw calls | Main screen idle on the iPhone: fewer than 30 draw calls, fewer than 10 jar draw surfaces, ≤ 16k triangles. Read from T2's `[render] main idle: ...` line (b0d5bbe, debug builds only, at most every 30 s once the idle cap is on). T2's Mac estimate from the exported iOS PCK: 3D draw calls 8, jar surfaces 8, triangles 9,728, plus 20 UI draw calls (28 in all). | manual MAN-P5.10, T2 |
| AC-35.2 | AC-09.7 first jar frame | 3 cold launches: icon tap to the first jar frame ≤ 2 s, the middle one counts (PERF-05). Also a resume after an F3 +14 d jump: the jar shows within 2 s while the catch-up runs off the main thread (architecture §11), and the `[timing]` catch-up line is recorded. The device lines are T2's `[timing] first jar frame: N ms after engine start` and `[timing] resume to jar frame: N ms` (b0d5bbe). The first counts from engine start, under the launch cover, so the stopwatch number stays the pass test. **Exception (D-138):** the first open after an install, or after an update that changes shaders, may take about 3.7 s on the iPhone 13 Pro, so it isn't one of the 3 launches. **2026-12-26:** 4 later launches read 883.4 to 986.4 ms from engine start (PERF-05). No stopwatch number was taken, so this row isn't passed by that session. | manual MAN-P5.10 |
| AC-35.3 | AC-12.6 layout per device | Mac window, 4 sizes: AC-37.2 (passes). The iPhone: the real safe areas read from the device (expected 47 top and 34 bottom) and the plate and bar edges at safe top + 8 and bottom − (34 + 8). Read them from T3's line (2490310, debug builds with a renderer, once per change), `[layout] ui: screen 390x844 pt, safe top 47 bottom 34, plate top 55 bottom 147, bar top 730 bottom 802`, and T2's `[layout] view:` line (b0d5bbe), or from a screenshot measured on the Mac. | capture (Mac estimate) + manual MAN-P5.1 |
| AC-35.4 | AC-12.12 sheet transitions | Each sheet opened and closed 3 times on the iPhone after a warm-up: no hitch over 33 ms (xctrace Hitches, or T2's `[sheet] open <id> #<n>: ... max <ms>, p95 <ms>, over 33 ms: <n>` line, b0d5bbe). The first open of each sheet is recorded separately (PERF-07). T2's Mac estimate: only the feed sheet hitches, 65.5 ms and 46.8 ms on first opens and 43.3 ms on one warm open, and `open_sheet(feed)` alone takes 25.3 ms the first time (sent to T3). | manual MAN-P5.10, T2 |
| AC-35.5 | CLK-13 release export | `python3 -I tools/qa/release_flags_check.py` (headless, about 90 s): exports `iOS (no shader baker)` with `--export-pack` and runs that pack in the installed 4.7.2 macOS release and debug templates. The pack sits beside each binary (the official templates refuse `--main-pack` and ignore `-s`), and `tools/qa/release_flags_probe.gd` joins as an autoload through an `override.cfg`, so the pack stays as exported. Each run has its own empty HOME. | A release build never builds `DebugClock`, never adds the F3 overlay or DeviceProbe, and ignores all 8 dev flags: `--fixture`, `--time-scale`, `--perf-log`, `--capture`, `--qa-save-loop`, `--qa-hand-feed`, `--max-fps` and `--ignore-focus-loss`. Each flag alone and all at once give the no-flag line (SystemClock, `user://saves`, active and feed cap 60, no QA folder), and each is live in the debug template (the control). Run as shipped with every flag for 8 s, the release build prints no debug-only line and makes only `saves` and Godot's desktop file log (`logs`, the engine's `.pc` default, off on iOS). Every command-line reader with no debug guard must sit in a `dev/` scene that no game file opens. **Passes on b8cf575 and 86e3b89 (2026-12-22, Mac):** "RELEASE_FLAGS_RESULT: PASS (8 flags, 0 failures; Mac, macOS 4.7.2.stable templates)", the 6 unguarded readers all in dev scenes (`feed_pace`, `scrubber`, `look_probe`, `integrated_capture` twice, and t2-smooth's new `cut_timing`). **Mutations caught** (in a scratch clone): `DevFlags.parse()` with its release guard removed gives all 8 flags LIVE and exit 1, and Session's second guards still held `--max-fps`, `--qa-save-loop`, `--qa-hand-feed`, `--ignore-focus-loss` and the clock, so on 86e3b89 `--fixture` and `--time-scale` rest on `parse()`'s guard alone for their save folders. t1-core has since added a second guard (`start()` checks `OS.is_debug_build()` before using either) and pins it in `test_phase7_dev_flags.gd`, in 4cdf924 on `t1-p7-wave1`, not merged when QA wrote this; QA reruns this mutation after the merge and expects the release save folder to hold; a `preload` of `feed_pace.tscn` in `main.gd` is named as "opened by". Not in the gate: it opens no window but takes about 90 s. The release install on the iPhone stays a manual step if the director wants it (OD-51). | auto, QA (`tools/qa/release_flags_check.py`) + T1 |

### AC-36 The HUD plate height tween and the Settings order (ux §21.1, §21.6)

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-36.1 | A plate height change while shown (the hint gains or loses a line at Large or Largest) | Sample every frame | Height H0 at 0 ms, between at 140 ms, H1 at 280 ms (±1 frame), never past either end. The top edge stays at safe top + 8. | auto, T3 |
| AC-36.2 | Same | Signals | One `jar_region_changed` per change, at the tween's start, with the final region. `plate_bottom()` returns the target during the tween. | auto, T3 |
| AC-36.3 | Same | Every sampled frame | No row content outside the plate's rect. A toast under the plate follows its live bottom edge. | auto, T3 |
| AC-36.4 | Reduce motion on | A change | H1 on the first frame. The content crossfades in 120 ms. | auto, T3 |
| AC-36.5 | B4 naming (unnamed to normal) | Name confirmed | The plate comes back unnamed, then grows, then the toast enters. | auto, T3 |
| AC-36.6 | A tween running | A new target, or a sheet opening | A new target starts a fresh 280 ms tween from the live height, with no snap. A sheet opening jumps to the end state, then tucks. | auto, T3 |
| AC-36.7 | Settings | The rows | The ux §21.1 order: Warning alert row 2, Privacy 7, Credits and licenses 8, Erase all data 9, last, under its own divider (D-081 removed the Sound and Volume rows, so these moved up from 9, 10 and 11). Tap budgets from the main screen: erase 4, privacy 2, a license 3, a Godot part 4, alert on 3. | auto, T3 |

### AC-37 Layout on the 4 iPhone sizes, in a Mac window (D-072)

The driver is `tests/layout/layout_capture.gd`, run by `tools/qa/layout_matrix.sh` (§9.3). It boots the real `main.tscn` with Session, sets the device's safe areas, and opens each sheet with a simulated tap on its HUD button. Every number is a Mac estimate.

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-37.1 | The driver | Every gate | `tests/layout/test_layout_capture_parses.gd`: the driver parses, its 4 sizes and safe areas equal §9 and the headless harness's 3 shared profiles, and any harness device with one of its sizes has the same safe areas. So T3's `iphone_17_pro_402x874` (df5a16a) is checked when it merges: 45 checks pass on df5a16a, and a harness mutant with safe top 59 fails. | auto, QA |
| AC-37.2 | SE (3rd gen), 17e, 17 Pro, 17 Pro Max at 100% and 150% text, the main screen (since D-109 the gate runs the SE and the 17 Pro Max at 100%; the rest by flag) | `tools/qa/layout_matrix.sh` | Plate top = safe top + 8. Bar bottom = H − (safe bottom + 8). Gutters 16. Bar 72. Jar region ≥ 55% of H. The jar's rims inside the region. Every button ≥ 44 × 44, clear of the safe areas, hit areas apart. No cut text. **Passes: 8 of 8** (2026-12-03, §9.3). | capture, QA |
| AC-37.3 | Same sizes, a fit or peek sheet open (feed, environment, inspect) | Same | The band above the sheet ≥ 160 pt (D-062), ending exactly at the top of the panel the player sees, and the jar inside it. **Fails on all 4 sizes** (QA-P5-2): the jar sits high and its top leaves the screen. Reopens AC-24.4 and AC-24.6's intent. **Fixed at t2-view's 076953d (not merged):** t2-view proved the cause with a probe and reports the matrix going from 24 to 9 failing views, 0 of them jar band (their run). Their new `tests/unit/view/test_jar_band.gd` checks it headless. QA's windowed rerun waits for the Mac screen (§9.3). | capture, QA; fix T2 |
| AC-37.4 | Every sheet | Same | No label broken inside a word, no tile text cut, no panel off screen. **Fails on main** (QA-P5-1, QA-P5-3, QA-P5-4). Reopens AC-24.2. **Passes on T3's df5a16a (not merged):** QA's matrix there gave "RESULT: FAIL (48 views, 20 failed, 0 crashed)" with all 20 jar band (QA-P5-2) and 0 title, tile or panel failures. | capture, QA; fix T3 |
| AC-37.5 | The full sheets (settings, journal, and feed at 150%) | Same | The band is covered (World hidden), and controls are on screen and ≥ 44. Settings and journal pass. Feed at 150% fails only AC-37.4 on main, and passes on T3's df5a16a. | capture, QA |
| AC-37.6 | The same rules on the iPhone 13 Pro (390 × 844, the 17e's size) | MAN-P5.2 | What the Mac shows for the 17e, confirmed or refuted on the device with screenshots. | manual MAN-P5.2 |
| AC-37.7 | Tile rows (ux §8.1 and §13, 9307b38): schedule, flour, hydration, the place grid | Same, at 100%, 125% and 150% | Every tile or card in a group has the same width (within 1 pt of rounding), so a short last row keeps the column width and is never stretched (ux §13). Every row of a ChoiceTile group holds the same number (never 2 + 1), and a stacked tile is at least 48 pt tall. The place grid may end on a short row, left-aligned (ux confirmed: 3 cards 2 across, 5 cards 3 across). Headless smoke on T3's 62498ee (control checks only, no jar or screenshots): 4 sizes, 3 text sizes, 18 views each, 0 failures. The rule is proven to fire: before the 1 pt tolerance it flagged 108 against 107 pt, and the place grid's [2, 1] before the place exemption. T3's `test_phase5_layout.gd` checks the same headless on every harness device. | capture, QA; T3 |

### 3B.11 Findings so far (2026-12-03)

| ID | Severity | What | Where it ran | Owner |
|---|---|---|---|---|
| QA-P5-1 | S2 | The feed sheet's title "Feed" renders one letter per line on all 4 sizes at 100% and 150%: the label is 1.0 pt wide. From the code: `feed_sheet.gd` sets the title to `SIZE_SHRINK_BEGIN` while `sheet.gd` gives it `AUTOWRAP_WORD_SMART`, so its minimum width is about 0 and the spacer takes the row. | Mac estimate (layout matrix) | T3 (fixed at df5a16a, QA's matrix confirms; closed: merged with Phase 5, PR #4) |
| QA-P5-2 | S2 | With the feed, place or inspect sheet open, the jar sits above the band and its top leaves the screen. 17e feed: band [55..443] pt, jar [−104.8..225.0]. SE inspect: band [28..270], jar [−49.9..156.0]. Same with reduce motion on or off, and after a 2 s settle. From the code (not yet proven by a probe): `UiRoot` emits `sheet_opened` before the band region, so the view's sheet-cover shift is computed against the old main-screen region and then added to the band's own shift. The predicted extra shift matches the measured offsets (189 pt and 96 pt). | Mac estimate | T2 (fixed at 076953d: the band region alone frames the jar. t2-view's probe confirmed the cause. **Closed 2026-12-22:** QA's windowed rerun, `tools/qa/layout_matrix.sh --devices=iphone_se_3 --texts=1.25` on 2564509, "RESULT: PASS (9 views, 0 failed, 0 crashed) Mac estimate": SE inspect band [28..214], jar [43.9..203.0]; place band [28..344], jar [56.4..326.3]. The feed sheet is gone (6D), and the default matrix passed at the 6D exit) |
| QA-P5-3 | S2 | The feed's 3 schedule tiles are 44 pt tall but need 58 to 78 pt at 100% and 105 pt at 150%: their titles and ratios draw outside the tiles. At 150%, "Tomorrow" (111 pt) is wider than the tile on the SE, 17e and 17 Pro. T3's headless harness has no Session, so the feed sheet's `_on_open` returns early, which may be why AC-24.2 passed in Phase 4. T3 found the root cause: `Button`'s C++ minimum size ignored the script's `_get_minimum_size()`, so every tile was stuck at 44. | Mac estimate | T3 (fixed at df5a16a, QA's matrix confirms; closed: merged with Phase 5, PR #4) |
| QA-P5-4 | S3 | iPhone SE, 100% text: the place sheet's panel is 386 pt wide on a 375 pt screen. Its right corner is off screen, and the right gutter is 9.5 pt against 20 on the left. At 150% the tiles wrap and it fits. | Mac estimate | T3 (fixed at df5a16a, QA's matrix confirms; closed: merged with Phase 5, PR #4) |
| QA-P5-5 | S1 | The Figtree and Fraunces OFL texts are not in either iOS export (AC-29.3). Shipping fonts without their license breaks OFL condition 2. | Mac (`--export-pack`) | T1 (fixed at 39b58f2, QA verified the PASS; closed: merged with Phase 5, PR #4. The license lint guards it in every gate) |
| QA-P5-6 | S3 | At 125% text, the first time the place sheet opens, the jar band is stale. It stays at the 160 pt minimum while the settled sheet's top sits far lower. SE: band ends at 188 pt, sheet top 344. 17e: 215 against 487. 17 Pro: 230 against 517. The Pro Max passes. The view frames the jar in that strip, leaving up to 287 pt empty above the sheet. It doesn't happen at 100% or 150%, or when the place sheet was already opened at another size. The result is the same with reduce motion on or off and after a 3 s settle. Found on T3's 62498ee and on T2's b0d5bbe, so it isn't from either branch's changes. The region comes from `UiRoot._emit_sheet_region`, and the settled sheet's resize doesn't send it again. Repro, headless: `Godot --headless --path . res://tests/layout/layout_capture.tscn -- --device=iphone_se_3 --texts=1.25 --views=main,environment`. | Mac (headless driver, AC-37.3's new band check) | T3. **Not reproduced 2026-12-22 (Mac estimate):** the windowed matrix on 2564509 opens the place sheet first at 125% on a fresh boot of the SE 3 and reads band [28..344] with the sheet's top at 344, "RESULT: PASS (9 views, 0 failed, 0 crashed)". The 17e and the 17 Pro are outside D-109's matrix and weren't rerun. The headless repro above no longer drives the check: on 2564509 its main view reads "buttons=0" with the info line hidden, and the sheet tap "heard=nothing", while 100% headless and the windowed run pass. The windowed matrix is the check since QA-P6-27, and QA retires the headless line. **Phase 7 wave 1:** the driver now refuses a headless run at once (exit 2, `LAYOUT_ERROR headless`, before any boot), so a headless run can't read as a layout result; `test_layout_driver_refuses_a_headless_run` runs it headless in the gate |
| QA-P5-7 | S2 | **The feed's first and last beats never reach the jar** (2026-12-05; the sound-designer found the sound side in the code, and QA confirmed it and found the missing haptic). `UiRoot.play_feed_sequence()` emits `Bus.feed_moment` only for `discard`, `scoop`, `pour` and `stir` (`FEED_BEATS`). It waits through the hooch and settle times without sending `hooch` or `settle`, and with reduce motion on it sends nothing at all. The view gets no signal on Skip. architecture.md's Bus table lists the same 4 steps, while `FeedMoment` (art §8) and `JarAudio.FEED` expect all 6. From the code, on every feed: `feed_hooch.wav` and `band_snap.wav` never play, the hooch step's lid lift and level dip don't run, and the band snap and lid lowering wait for `FeedMoment.TIMEOUT_S` (8 s after the discard beat). That is about 3.8 s after a later feed's result card, and 2 s after the first feed's. With reduce motion the jar just eases to the fed state, with no feed sound at all (`JarAudio` keeps only `settle` under reduce motion, and it never comes) and no band snap. Nothing sends a pulse at the band snap either: `Haptics.PATTERNS` has no band moment, so MAN-D4's "firmer one when the band snaps on" can't pass. Each side's test passes on its own: `t3/feed_place_smell::test_feed_sequence_beats_skip_and_result` asserts the 4 beats (QA ran it on 1cac143: "RESULT: 1 passed, 0 failed, 0 skipped"), and T2's tests send `settle` themselves. | Mac (code and a headless test), not yet seen on the iPhone | **Closed** (2026-12-05): fixed by D-083, merged at 6eb236b. QA ran its 12 `test_d_08*` tests on d4b1f67 ("RESULT: 12 passed, 0 failed, 0 skipped"), and QA's strict gate on 14d58c6 (`phase-5-validation` 20cd4ba, `no-room-tone` merged at 6eb236b, plus QA's `RUN_TIMEOUT_S` change), 2026-12-05: "RESULT: 703 passed, 0 failed, 0 skipped", "RUN: PASS (godot 703 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)". The Bus contract is merged (tech-architect, f6201c1). The seam: T3's tests record what really crosses the Bus and T2's drive a real `world.tscn` through it, so QA added LINT-13 instead of a full-scene test. It fails when either side names a Bus signal `bus.gd` doesn't declare, or emits with the wrong argument count, the silent drop behind `has_signal`. Left for QA: MAN-D4 and MAN-D5 on the iPhone |

| QA-P5-8 | S3 | **A Skip about 70 ms after Mix can clip** (2026-12-05, the OD-56 lint's info line; the sound-designer's analysis). In continuous time the lid has started its lift and is about 5% up when the Skip lands, so it drops back under 5% and `World._on_lid_moved` plays `lid_set` (it plays `lid_lift` above 0.1% and `lid_set` on the way back under 5%), which lands on `band_snap` 80 ms later: +1.39 dBFS true peak on Master. On a fixed frame grid the two don't line up, so the gated check passes. Rare: Skip has to be tapped within about 70 ms of Mix. | Mac, the lint's continuous-time model (QA ran it: "info: in continuous time (no frame grid), the worst Skip is 1.39 dBFS at 0.07 s"); not heard on a device | T2, with the director: the sound-designer proposes `World` plays `lid_set` only after a real lift. **Moot since 6D:** the quick feed's Mix and Skip retired with their code in 6D's wave 2 (merged at d622dec), and `verify_audio.py`'s overlap sweep now covers 6D's Skip of "Do it for me" mid-pour (the gate's audio lint: "RESULT: PASS", 2026-12-22) |

QA-P5-1 and QA-P5-3 show on every feed. They block the Phase 5 exit unless the director waives them in writing (§11, S2). So does QA-P5-7, found 2026-12-05. All four layout findings are Mac estimates until MAN-P5.2 confirms them on the iPhone.

### 3B.12 Traceability (Phase 5, opening count)

Same terms as §3A.15. Counted 2026-12-03 on QA's branch, before any Phase 5 track has merged. T1's 39b58f2 is checked but not merged, so it moves nothing yet.

| Group | Rows | covered | part | manual | open |
|---|---|---|---|---|---|
| AC-28 Warning alert | 11 | 0 | 0 | 0 | 11 (T1's plugin and T3's states) |
| AC-29 Privacy, credits, licenses | 7 | 0 | 1 (29.3: fails on main, passes on T1's 39b58f2) | 0 | 6 |
| AC-30 Erase all data | 9 | 0 | 0 | 0 | 9 (T1's API, T3's screens) |
| AC-31 Offline and kill mid-save | 7 | 2 (31.1 LINT-NET since Phase 8; LINT-02 was never written, QA-P8-1; 31.5 SAVE-21) | 1 (31.6: the Mac run passes on T1's hook; the iPhone run is MAN-P5.4) | 4 | 0 |
| AC-32 Stage milestones and trim | 17 | 0 | 0 | 0 | 17 (T1 builds §4.1 and the trim) |
| AC-33 Device clocks | 5 | 0 | 0 | 5 | 0 |
| AC-34 Battery and thermals | 5 | 0 | 0 | 5 | 0 |
| AC-35 Carried waivers | 5 | 0 | 1 (35.3: the Mac half passes) | 3 | 1 (35.5, OD-51) |
| AC-36 HUD tween and Settings order | 7 | 0 | 0 | 0 | 7 (T3) |
| AC-37 Layout, 4 sizes | 7 | 3 (37.1, 37.2, 37.5) | 1 (37.7: headless smoke on T3's branch) | 1 | 2 (37.3, 37.4 fail on main) |

On the track branches (not merged, so not counted above): 29.3 passes on T1's 39b58f2, 37.4 passes on T3's df5a16a, and t2-view reports 37.3 passing on 076953d.

---

## 3C. Phase 6 acceptance criteria (AC-38 onward)

Owner: `qa-engineer`. Drafted 2026-12-06 on `phase-6-hands-on` (03796fa, D-091).

**Scope:** D-085 to D-099. 6A ("Always know": the info line and feeding by amounts) is merged and approved on the iPhone (D-099), and its rows are AC-38 to AC-40. 6B ("Hold the jar") is being built: its rows (AC-41) carry the numbers from ux §23, architecture §15, D-096 and D-099, and each names its test. 6B is approved on the iPhone (D-107). 6C ("Feed by hand") is being built: its rows (AC-42) are final for the build (2026-12-17), mapped to architecture §16.7's HF ids, with D-107's haptics and sounds and D-109's scope (no new accessibility rows; layout on the SE 3 and the 17 Pro Max at 100%). §3C.6 lists the seams agreed with T1, T2 and T3.

**6D "Free feeding" (D-115, D-116, D-117; rewritten 2026-12-18 at ddd1f6b, checked again at 41cdc6c):** Feed opens the counter. The player pours out, adds any flours and water in any order and proportion, stirs, and puts the lid on; only physical limits apply (200 g, the 5 g scrape), and mold still blocks everything. AC-42 is rewritten in place: the endings, resume, kill, mold, never-saved and props rows keep their ids, the 6C-only rows retire with a pointer to what replaces them, and AC-42.20 to AC-42.30 are new. AC-24.1 to 24.5, AC-39 and AC-40 retire against BT-24 to BT-32 (game-mechanics §16). D-109 still holds: layout rows run on the SE 3 and the 17 Pro Max at 100%, no new accessibility rows, and status never shows by color alone (hard rule 7). §3C.10 lists the HF ids, the tests that retire in wave 3 and the tests QA writes in wave 2, after T1's contracts merge.

**Sources for 6D:** D-115, D-116, D-117; architecture §17 and ADR-020 (`technical-decisions.md`), with ADR-011's 6D amendment; game-mechanics §16 and BT-24 to BT-32; ux-design §25 (§25.3 layout, §25.4 gestures, §25.5 controls, §25.8 limits, §25.11 motion and haptics, §25.12 QA checks, §25.13 copy slots); spec v1.3 §22 and `sim.py` v1.3 (V27 to V37, T27 to T31); art §24.6 (art-6d's df3e7f2, reported again from 9dc6aed, held for T2's `HandFeedProps`).

**Sources for 6A:**
- Decisions: D-086, D-087, D-090, D-091, D-092.
- ux-design §22 to §24, committed at 6540198 in ux's worktree (not yet merged), with the QA checks in §23.8 and §24.9. A number not yet in the text is tagged TBD-UX.
- data-models §8 and architecture §3.3 (tech-architect, b20608c).
- game-designer: A1 to A7, the windows, and BT-18 and BT-19.
- t1-core:
  - snapshot fields: `StarterSnapshot.temperature_c`, `mass_g`, `day_number`, `age_days`, `temperature_trend`, and the helper `StarterSnapshot.trend_of()`
  - Session calls: `Session.get_feed_amounts()`, `preview_amount()`, `amount_for()`
  - milestones: `p6a_readings`, `p6a_amounts`
- t3-ui:
  - the name block: `Hud.name_block` (VBox "NameBlock", row 1), which holds `Hud.info_line` (Label "InfoLine")
  - the line's text and fit: `Hud.info_text()`, `Hud.info_ladder()`, `Hud.info_rung()`, `Hud.reading_args()`, `Hud.readings_pressed`
  - the pre-feed hold: `UiRoot.hud_held`
  - the readings card: `card.kind == &"readings"`
  - the feed sheet: `FeedSheet.amount`, `amount_tiles`, `amount_label`
- narrative (8a70e40, aceb105):
  - the line: `INFO_LINE`, `_NO_WEIGHT`, `_SHORT`, `INFO_TEMP_TREND`, `INFO_TREND_WARMING` and `_COOLING` (each with a `_SHORT` form)
  - the readings card: `READINGS_*`
  - the feed sheet: `FEED_AMOUNT_<ID>_TITLE`, `FEED_AMOUNT_LINE`, `FEED_ROUTINE_NOTE`, `ONBOARD_FEED_AMOUNT`

**Rules for this section:** as in §3B.
- Device rows run on the iPhone 13 Pro and are labeled "iPhone 13 Pro (device)". Mac numbers are "Mac estimate".
- The Check column names who writes the test.
- A row that needs a track's new API lands with that track's commit, never as a skipped file.
- The tile ids `light`, `medium` and `hearty` are UI-only (D-090) and never saved.

### AC-38 The info line (D-086, D-090, D-091, D-092, ux §22)

A one-line subtitle under the starter's name, inside the name block: "Counter 22 °C · Day 12 · 148 g". While the starter lags its place, it reads "Counter 22 °C ↑ warming up · Day 12 · 148 g".
- **Day N** counts local calendar days, Day 1 on the adoption day (D-090).
- **The temperature** is the place's set temperature, never the starter's `temp_c` (D-091).
- **The weight** is `mass_g`, with no drift between feeds (D-091; V25).

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-38.1 | A named starter in each of T3's 12 state fixtures, at each of the 5 places (the proofing box at 24, 27 and 30 °C) | The main screen at 390 pt, 100% text | `info_text()` is rung 0, `INFO_LINE` filled from `Session.get_snapshot()`: the place's name (the same word as its place card), `roundi(temperature_c)` °C, "Day" and `day_number`, `roundi(mass_g)` g, and no other digit. The snapshot is checked against the sim's own values (`env.temperature_c`, `state.mass_g`, the Day N formula), never against constants. | auto, QA (integration) + T1 (snapshot unit) |
| AC-38.2 | The fridge; the proofing box | The main screen; the dial moved 24 to 30 | 4 °C in the fridge, never the kitchen's 22 (D-086). In the box, the dial's value. | auto, QA |
| AC-38.3 | The counter, the app open | A move to the fridge, sampled every frame from the tap until the plate is back | The line changes at the tap, while the plate is tucked under the place sheet, so the plate comes back already showing the fridge (ux §22.4). No frame shows the new name with the old temperature, or the reverse. A quick move back (inside OD-22's merge window) ends on the last place. | auto, QA + T3 |
| AC-38.4 | Mass M0, the `light` tile (M1 = 150 g at 100%) | Mix, sampled every frame through the sequence | Every frame shows M0 or M1. The line changes once, at `feed_moment(&"settle")`, on the same frame as the pill's change to `freshly_fed` (`UiRoot.hud_held` keeps the pre-feed snapshot from Mix until then), never ahead of the jar. Skip and reduce motion end on M1. Hooch stirred in adds no mass (spec §6). | auto, QA + T3 |
| AC-38.5 | Adopted at 21:00 local (FakeClock), the app open | `tick()` through the next 48 h | Day 1 until local midnight, then Day 2 on the first snapshot after it (within 60 s, the tick grid), then Day 3 at the next midnight, with no action from the player. Adopted at 23:59:30: Day 2 at 00:01. Read at once after adoption: Day 1, never 0 (BT-19). | auto, QA (T1 unit-tests the formula) |
| AC-38.6 | Day N on the sim clock | The clock set back 3 h (held, CLK-03) and 8 h (past 6 h, so re-anchored, CLK-16), across local midnight and within one day; set back 3 days past the adoption; 30 days away (past the 14-day cap) | Held: the day never drops. Re-anchored: `sim_time_unix` moves back with the clock (`TimePolicy`), so Day N reads the new clock's calendar day. It's one lower for each local midnight crossed and back up at the next midnight, and unchanged within one day (QA-P6-1, OD-58). Set back past the adoption: Day 1 and `age_days` 0, never 0 or negative. Away: the line reads the true calendar day, because the capped catch-up ends with `sim_time_unix` at the target. `age_days` still agrees with the memorial's days together. | auto, QA |
| AC-38.7 | Day N | The time zone moved from −12 h to +14 h, and a DST change, once at noon and once at 00:30 | Day N is always the calendar count in the new zone, because both ends use the current offset (data-models §8), so an offset change moves it by at most 1, up or down. Case: adopted at 23:30 and read at 00:30 (Day 2), then 1 h west reads Day 1. The day changes only when the move puts the adoption or the reading on the other side of a local midnight. D-098 accepts the drop (OD-58 A), so this is the expected behavior, not a bug. | auto, QA |
| AC-38.8 | The trend: `temperature_trend` is `warming`, `cooling` or `steady` (D-091) | V24's moves from a starter at exactly the old place's temperature, sampled every minute: fridge to counter, counter to fridge, counter to warm spot, counter to window sill, counter to the box at 30 °C, and the box dial 24 to 26 and 24 to 27; then the dial 24 to 26 after 12 h at 24 | At every sample, `temperature_trend == StarterSnapshot.trend_of(state.temp_c, env.temperature_c)`, strict at 2.0 °C (exactly 2 is `steady`). Settle times from V24: 3.30 h for the fridge moves, 1.05 h for 4 °C and 2.08 h for the box at 30 °C, each ±0.05 h, and once steady it stays steady. Dial 24 to 26 from exactly 24.0 °C: never trends. Dial to 27: warming. Dial 24 to 26 after 12 h at 24: `warming` at the move (the starter is 0.0007 °C under 24), steady from the first tick (QA-P6-14). The flip to steady arrives on a plain `tick()`. The line shows the trend icon and word exactly while the trend isn't steady, keeps the place's number (22 °C), and never shows `temp_c`. | auto, QA (property + integration) + T1 |
| AC-38.9 | The empty jar; the unnamed plate; `moldy` | The main screen | The unnamed plate: hidden, and `info_text()` is "". The empty jar: only `INFO_PLACE` ("Counter, 22 °C") under `EMPTY_JAR_TITLE`, as a plain `IGNORE` label with never a trend, no day and no weight (ux §22 at 6540198; T3 to confirm, since its first build hid it). After "Start again" and naming, the full line comes back with Day 1. Shown while `moldy`, with the same readings. | auto, QA + T3 |
| AC-38.10 | The tour and the B6 demo | B1 to B8, with the demo crossing local midnight | Hidden from B1 through B6. The beats run B1, B2, B3, B5, B6, then B4 (ux §22.1, a02b835). It grows in with the name at B4 and shows the real starter's values, so the demo's pinned Day 1 never shows on the line. After B8 the real starter reads Day 1. | auto, QA + T3 |
| AC-38.11 | A return after 2 days | The time-lapse | The HUD is hidden throughout. When it comes back, the line shows the final values at once, with no count-up. | auto, T3 |
| AC-38.12 | The line in every state fixture, in a warm and a cold place, with and without a trend | Its colors | One color for the whole line in every state. No reading is tinted by its value: no warm red, no cold blue, and no warning tone in `unhealthy` or `moldy`. Each number carries its unit or word (°C, Day, g), and the trend is shown with words (an icon too once art's icons land). Rule 7. | auto, QA (font colors compared across fixtures); review, ux |
| AC-38.13 | The main screen | A tap on the name block; a drag that starts on it; a drag that starts on the plate's IGNORE area | A tap (press and lift within 10 pt) emits `readings_pressed` and opens the readings card. That's 1 tap to read every reading when the line is shortened (ux budget). A drag that starts on the name block, pill or gear neither orbits nor opens anything: all three are STOP (ux §22). A drag that starts on the IGNORE area orbits by ux §6's thresholds, as today. The IGNORE area is the pill row around the pill and gear, the hint row and the padding. **U5 (ux §26.3, 6c29f8d):** the hint row is gone (`Hud.hint_slot` is null). The tag's IGNORE area is its padding under the readings, and a drag from there still reaches the camera. The hint is a line inside B's status strip, IGNORE itself, so the strip is the only control under it: a finger's tap on the hint emits `status_pressed` once and opens the explainer, and a drag that starts on it is never the camera's (no orbit, no turn) | auto, QA (input routing) + T3 |
| AC-38.14 | The readings card | Open it, then cross local midnight and a trend flip while it's open | It shows every reading with its label (`READINGS_*`) in `card.rows_box`, plus `READINGS_NOTE`, and `READINGS_TREND_NOTE` while trending. It updates live on the same `state_changed` with the same 250 ms crossfade, so it never disagrees with the line (ux). Any action closes it, so it's never open during a feed. It's dismissed like the status explainer. | auto, T3 + QA |
| AC-38.15 | The fit ladder (ux §22.2) | Every reading combination, at 4 sizes and 3 text sizes | The line never wraps or trims: a Label with autowrap off and no overrun trimming. `info_rung()` is the first entry of `info_ladder()` that fits `name_block.size.x`: 0 is full, 1 drops the weight, 2 keeps temperature (with trend) and day, 3 (only while trending) uses the `_SHORT` word, and 4 (only with a 5-digit day while trending) keeps the trend icon without a word (OD-59, ux §22.1 a02b835). `info_ladder()[info_rung()] == info_text()`. Temperature and the day never drop, and the trend never drops: as a word through rung 3, as the icon on rung 4. Case: a 5-digit day, trending, on the SE at 150%, shows rung 4 and doesn't clip. Worst cases: "Proofing box 30 °C ↑ warming up · Day 9999 · 999 g", "Window sill 18 °C · Day 120 · 154 g", and rung 3's "30 °C ↑ warming · Day 9999" (narrative measured 305 of 311 pt on the SE at 150%; ux's margin case "40 °C ↑ warming · Day 9999" is 307 pt). | auto, T3 (headless, injected strings); capture, QA (matrix) |
| AC-38.16 | Every `STATUS_*_HINT`, and `FORECAST_HINT` with every `WINDOW_*` (D-092) | Measured at 24 pt Figtree Regular (BODY at 150%) | Each is at most 307 pt, so the SE plate never grows a hint row. The layout matrix checks the same strings against the live hint label in all 12 size and text cases. **U5 (ux §26.3):** the hint is a line in the status strip at 100% only. At 100% the matrix checks every string against the hint's own width in the strip's text column and the hint inside the strip; at 125% and 150% the strip shows the word only, so the matrix fails a visible hint there | auto, QA (`layout/hint_one_line`); capture, QA |
| AC-38.17 | The gate's sizes (§9.3): the SE 3 and the 17 Pro Max at 100% since D-109; the 4 sizes at 100, 125 and 150% by flag, last run in full on 42f0b59 | `tools/qa/layout_matrix.sh` | The line shows, sits inside the plate and clear of the safe areas, and overlaps no other HUD text or button. Its numbers are the snapshot's, with the weight optional by rung, and its trend word matches the snapshot. The rung is logged for each case: ux's expected rungs are reported, not enforced. AC-37.2's plate, bar and jar-region rules still hold, with the region at least 55% of H in all 12 cases (ux estimates 57.1% on the SE at 150%). It never covers a sheet's panel. | capture, QA |
| AC-38.18 | The app open, nothing happening; then a change | 10 min of `tick()`; a place move | A tick that changes no reading changes no text, and the idle cap stays at 30 fps (AC-23.1). A change crossfades in 250 ms (120 ms with reduce motion), with no pulse, haptic or sound. | auto, T3 |
| AC-38.19 | The main screen, its toasts and cards | The AC-08.3 scan | Digits appear only in the `InfoLine` node and in the readings card (`card.kind == &"readings"`, ux §22.5). | auto, QA (`int/ac08_no_digits`) |
| AC-38.20 | The iPhone 13 Pro | MAN-P6A.1 | The line is easy to read on the kitchen wall by day and by night. Its numbers match the place sheet and the journal's day. A jar just out of the fridge reads "warming up", never a temperature the room doesn't have. | manual |

### AC-39 The feed sheet without the schedule (D-087, D-090, ux §22.6)

**Retired by 6D (D-115): there is no feed sheet and no amount tile.** The rows below are the 6A record. Their tests leave the gate in wave 3, in the same merge as T1's removal commit (§3C.10). Two rows move rather than retire:

| Row | 6D |
|---|---|
| AC-39.1 (LINT-14a, retired schedule keys) | **Stays**, as LINT-14a. The lint's `FEED_SHEET` path goes with the file; it scans `src/ui/feed/**` instead |
| AC-39.2 (no copy says when to feed) | **Stays**, widened to the counter: every `COUNTER_*` key, `ONBOARD_COUNTER_*` and the routine note (AC-42.25) |
| AC-39.3, 39.5, 39.13 (blocks, tiles, nearest tile, tile layout) | Retire. Layout is AC-42.24 |
| AC-39.4 (tile grams equal `from_preset`) | Retires with BT-18. `from_preset()` stays for the golden traces and `test_ac14_15` (architecture §17.6) |
| AC-39.6 (per-tile forecast windows) | BT-17, kept as a sim check on the reference recipes (t1-core's `test_phase6_sim.gd`). The result card's forecast equals `get_forecast()` after the commit (AC-42.5) |
| AC-39.7, 39.8 (first and later feeds, 2 taps) | BT-24 and HF-16: the first feed is 50 g kept, 50 g `white_bread`, 50 g water; later, last time's feed. AC-42.22 |
| AC-39.9 (the routine note) | `Session.routine_note_due()` and `SettingsStore.routine_note_unix` (architecture §17.6). AC-42.25 |
| AC-39.10 (a jar lighter than the keep) | BT-25's clamps (HF-16). AC-42.22 |
| AC-39.11 (vectors and golden) | HF-03: V1 to V37 and T01 to T31 (AC-42.5) |
| AC-39.12 (`data/feed_amounts.json`) | `data/feed_recipe.json`: the export lint, and a missing or broken file gives one `push_error` and `FeedRecipe.builtin()` (AC-42.22) |
| AC-39.14 (iPhone) | MAN-P6D |

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-39.1 | `src/`, `en.csv`, every `pending_*.csv` | LINT-14 (new) | None of the retired keys exists, and no code names one. From 8618ed5: `FEED_SCHEDULE_QUESTION`, `FEED_OPTION_SOON_TITLE`, `_LATER_TITLE`, `_TOMORROW_TITLE`, `FEED_OPTION_SUB`, `FEED_ROUTINE_HINT`, `FEED_FIT_TOO_WARM`, `_TOO_COOL`, `FEED_STEP_TIMING`, `FEED_EXACT_BTN`, `ONBOARD_FEED_SCHEDULE`. From 8a70e40: `FEED_DISCARD_LINE`, `FEED_DISCARD_NONE`, `INFO_LINE_EMPTY`. No code names a schedule answer: `&"soon"`, `&"tomorrow"`, `ANSWERS`, `ANSWER_RATIO`, `ANSWER_WINDOW_H`, `plan_feed`, `FeedPlanner.plan(`. | auto, QA (LINT-14a). No exceptions: t1-core removed the deprecated planner (790aa82), and LINT-14 dropped its allowlist right after. |
| AC-39.2 | Every key the feed sheet, its footer, its note slot and B7 can show (collected from the code), plus `FEED_FIT_FRIDGE` (ux) | LINT-14 | None tells the player when to feed or check next. Banned phrases: "when will you", "check next", "check back", "come back", "next feed", "feed again", "feed it later", "feed it tomorrow", "later today", "in a few hours", "tomorrow morning", "tonight". Allowed by name: `FORECAST_LINE` and `FORECAST_HINT`, because their `{window}` dates the peak, not a feed, and `FEED_ROUTINE_NOTE`, which is advice about amounts (D-090). | auto, QA; review, narrative |
| AC-39.3 | The sheet open | Its blocks and tiles | The blocks run in order: header, hooch, amount, flour, water, note, footer. There is one ChoiceTile for each of `get_feed_amounts().ids()`, in order `light`, `medium`, `hearty`. Each is a title (`FEED_AMOUNT_<ID>_TITLE`, never a raw key) plus its ratio value line, and no tile shows a forecast. The pinned 2-line footer is `FEED_AMOUNT_LINE` from `preview_amount()` ("Keep 50 g. Add 50 g flour and 50 g water."), then `FORECAST_LINE`. A tap never changes a tile's size. | auto, T3 |
| AC-39.4 | Each tile at each flour and hydration (BT-18) | The grams | The shown grams are `roundi()` of `FeedAction.from_preset(f, flour, h)`, and Mix applies exactly that `from_preset` action, so each shown gram is within 0.5 g of the applied one. At 100% the tile's own grams apply exactly: 50/50/50, 30/60/60 and 14/70/70 g kept/flour/water (D-090). The test computes the 60% and 125% grams from `from_preset` itself, never from a hand table. Every action validates on a full starter. `amount_for(action(id, flour, h))` returns `id` for all 36 combinations. | auto, QA (property) + T1 |
| AC-39.5 | A last feed that matches no tile | The sheet opens | The nearest tile by f = flour ÷ kept, in double precision (t1-core): f < 1.4 `light`, f < 3.2 `medium`, else `hearty`. 1:1.3:1.3 gives `light`, 1:1.4:1.4 and 1:3:3 give `medium`, and 1:3.2:3.2 and 1:50:50 give `hearty`. With no feed yet, `light`. "Same as last time" doesn't show. | auto, QA + T1 |
| AC-39.6 | The forecast is the result | Each tile at the counter, warm spot, window sill and the box at 24 and 30 °C | The footer's window is the selected preview's `window_key`. After Mix, `get_forecast()` equals the preview's forecast, and the HUD hint shows the same window. At the counter, at maturity 0.2 and 0.6 and every hydration, the `at_peak` start falls inside 4 to 7 h (`light`), 7 to 10 h (`medium`) and 10 to 16 h (`hearty`). In the other places, strictly `light` < `medium` < `hearty` (BT-17, revised in §4.2). The fridge hides the forecast and shows `FEED_FIT_FRIDGE`. | auto, QA (scenario) |
| AC-39.7 | The first feed ever; a later feed (game-designer A1 to A7) | The sheet opens | The first (and B7): `light`, `white_bread`, 100%. Later: last time's tile, flour, water and hooch choice. | auto, T3 + QA |
| AC-39.8 | An earlier feed | Feed, Mix | It takes 2 taps, and another amount takes 3. The applied `FeedAction` equals the previous one field by field, except the time (AC-05.3, BT-13). The ✓ caption shows while the tile, flour, water and hooch choice equal last time's (hooch only while its row shows). It comes back when a change is undone. | auto, T3 + QA |
| AC-39.9 | The routine note (D-090, `FEED_ROUTINE_NOTE`; game-mechanics 6acc554) | The last 3 feeds each at least 20 h apart, then the sheet at the counter | It shows on `light` and `medium` while the once-a-day rule holds, never on `hearty` (`FeedPreview.routine_hint` is false). The 7-day clock (`routine_hint_unix`) starts when a feed applies while the selected tile isn't `hearty`, whether by Mix, "Do it for me" or the lid closing on a hand feed. Picking `hearty` then Mix doesn't start it. Neither does closing the sheet without Mix, or a hand feed cut short. With a 19 h gap, the note never shows. | auto, T1 + T3 + QA |
| AC-39.10 | A starter lighter than the tile's keep (D-090) | Preview, then Mix | `preview_amount()` keeps the whole mass and discards 0. The footer never reads "Take out 0 g". Nothing is refused, and the fed mass is the starter's mass plus the flour and water. | auto, QA + T1 |
| AC-39.11 | The golden traces and vectors | Every gate | `sim.py vectors` passes every check (269 today, 1473 with spec v1.2), and lint golden-fresh passes unchanged (D-090: no sim change; the scientist: T01 to T24 byte-identical in v1.2). | auto, QA (`run.sh` lints) |
| AC-39.12 | `data/feed_amounts.json` | The export lint; a boot with the file missing or broken | The file ships byte for byte in both iOS packs (`check_export_licenses.py` has checked `data/**/*.json` since 5e738e1). Missing or invalid: exactly one `push_error`, the same three tiles from `builtin()`, and no crash. | auto, QA (export lint) + T1 |
| AC-39.13 | The gate's sizes (D-109: the SE 3 and the 17 Pro Max at 100%; all 12 cases by flag) | The layout matrix (feed view), and T3's harness with a Session | AC-37.7's tile rules: equal widths within 1 pt, never 2 + 1, a stacked tile at least 48 pt tall, no cut text, no word broken. The footer and Mix are pinned and fully shown. Which cases scroll comes from ux §22's fit table (TBD-UX). | capture, QA; auto, T3 |
| AC-39.14 | The iPhone 13 Pro | MAN-P6A.2 | Nothing on the sheet reads as "feed it later", and Feed, Mix still takes 2 taps. | manual |

### AC-40 Onboarding B7 without the question (D-087, D-090, ux §22.7)

AC-40 replaces AC-13.9. AC-13.7, 13.8, 13.10 and 13.13 still apply, reading "the B7 feed" for "the B7 question".

**Retired by 6D (D-116: B7 is re-scripted on the counter).** AC-42.27 replaces AC-40.1 to 40.4, with the same shape: the coaches, the feed's timing class and day-one entry, the tap budget, and a kill after B4. The rows below are the 6A record.

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-40.1 | B7, on the tour and the skip path | The sheet | Amount tiles only, with `light` preselected. The coaches are `ONBOARD_FEED_DISCARD` (ring on the amount line), then `ONBOARD_FEED_AMOUNT` (ring on the tiles). No coach mentions a later check or feed (AC-39.2). The ghost band line follows the selected tile. | auto, T3 |
| AC-40.2 | B7 | Mix | The feed is `get_feed_amounts().action(&"light", &"white_bread", 100)`, its timing class `on_time` on both paths (AC-13.7), with one day-one entry (AC-13.8). B8 shows the forecast in time-of-day words and the fridge line. | auto, QA |
| AC-40.3 | Tap budgets | Scripted | B7 takes 2 taps (+1 to change the tile). The tour still takes at least 11 taps and the skip path 3 (AC-13.13). | auto, T3 |
| AC-40.4 | Killed after B4 | Relaunch while still `at_peak` | Resumes at B7 with the amount sheet (AC-13.10). | auto, QA + T3 |

### AC-41 6B: hold the jar and the screw lid (D-088, D-089, D-096, D-099; ux §23; architecture §15; game-mechanics §13, §14)

Numbers from ux §23 (993edfb), architecture §15 (2cf8a5d), D-096, D-099 and D-101 (e425179), which settles QA-P6-16 to 22: ux owns the feel. Every time is a placeholder until the user tries it on the iPhone 13 Pro, so a timed check allows 90% of the time below (a first frame's partial delta) and 300 ms above (a loaded machine), and moves with the numbers. "int/" is `tests/integration/`, and "t1/", "t2/" and "t3/" are the tracks' own unit tests. Every QA test below is written against the names agreed with t2-view and t3-ui (`tests/integration/hold_case.gd`) and skips with the missing names until their code lands.

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-41.1 | Two runs from the same seeded save and FakeClock T0, the real World bound to each Session | 10 min of the app open (10 ticks of 60 s): once with lifts, turns, zooms, pinches, lid twists, lid taps, pokes, double taps and put-backs between the ticks, once untouched (BT-20) | save.json is byte-equal. The Session's signals match in order and unix time, and the state after every tick matches. Holding never makes a reading, card, journal line or sim change (ux §23.3). The touched run must do enough to prove it: at least 5 lifts, held 3 times, zoom 1.5× or more, a 30° turn, the lid off once, and 4 ticks while off the counter or with the lid off. | auto, QA: HOLD-08 `int/hold_08_bt20::test_hold_08_ten_minutes_of_holding_change_nothing_in_the_sim` |
| AC-41.2 | Held; the lid on the counter | Every hold gesture, every lid gesture | Each has a button. The hold bar has 5 (ux §23.4): Turn left and Turn right (45° over 300 ms), Farther (zoom ÷ 1.5 toward 1×), Put back (the center slot), Closer (zoom × 1.5 toward the look point, up to 3×). Farther dims at 1× and Closer at the top, from `jar_hold_zoom_changed` (D-099), with the disabled style and a light tick on tap, never color alone. The lid: one tap is its assist, and the "Put lid on" pill closes it. No twist button (D-096). | auto, T3 (the hold bar); QA: the hold bar's buttons never reach 3D (`int/hold_6b_input::test_hold_04_stop_controls_never_reach_the_jar`); manual MAN-P6B.3 |
| AC-41.3 | The jar held | An `info` or `nudge` comes due; an `attention` event fires; a sheet, a camera focus, smell, a feed moment, a place move, the time-lapse or the screen cover is asked for; Inspect, then "Pick it up" | `info` and `nudge` wait until it's back (they show after Put back). `attention`: exactly one `jar_hold_requested(false)`, then `on_counter`, then 600 ms (580 to 1000 ms measured at `UiMotion.time_scale` 1), then the sheet, and the hold bar is gone. A sheet that opens anyway snaps it back (no `setting_down`, within 2 frames). Every other request runs once, after `on_counter`, never before. Smell and the feed moment open the lid (`opening/auto`) only after `on_counter`. "Pick it up": `sheet_closed` comes before `jar_hold_requested(true)`, and it lifts once. | auto, QA: HOLD-05 `int/hold_6b_flow::test_hold_05_*` (10 tests) |
| AC-41.4 | The lid on; the lid off | Smell, or a view into the jar | Lid on: still 1 tap. The lid's own trip for a holder (0.7 s, D-101: 630 to 1000 ms from `opening` to `off` with full motion) runs first, and the lid is back on afterward. Lid off: they use the open jar and leave it off. | auto, T2 (LID-01), T3; QA in HOLD-05 (the order with a held jar, and the trip time: `int/hold_6b_flow::test_hold_05_smell_and_feed_open_the_lid_after_the_put_back`) |
| AC-41.5 | The lid off | A launch; a return from the background; a place change; the starter turns `moldy`; the empty jar | The lid has no sim effect and isn't saved (the cover stays `loose_lid`), so it's on at every launch and every return. The one exception: a hand feed resumed within 10 min keeps it off (game-mechanics §15.5). A place change screws it on first. `moldy`: it can't be opened, and turning `moldy` with the lid off puts it back on (`auto`) before the mold sheet. The empty jar can't be opened. | auto, T2 (LID-01); QA: the background snap in HOLD-06 |
| AC-41.6 | The main screen, with the root viewport at the device's size in pt, so touches, the camera's projection and the hit rects share one frame | Scripted pairs of taps through `push_input`, the gesture clock driven by `OrbitCamera.now_ms`, each pair varied at one edge | A tap is press and release within 10 pt and 500 ms: 9.9 and 10.0 pt are taps, 10.5 is a drag, and a 500 ms tap counts but 501 doesn't. A double tap is a second press at most 300 ms after the first release (300 lifts, 301 doesn't) and at most 24 pt from the first press (24 lifts, 25 doesn't). It fires on the second release, never the second press, and pokes once (the first tap's `starter_tapped`; the second sends no `tapped`). It lifts only when both presses are inside the jar's projected rect plus 8 pt (glass, band and the lid on the jar; not the resting lid or the shadow), each judged at its own press. One press 1 pt in and one 1 pt out, at the right, left and bottom edges, does today's camera reset. A tap then a drag, or a tap, a drag and a tap, never lifts. A tap on any STOP control (the name block, the status pill, the gear, the 5 action bar buttons, the readings card, a toast, the 5 hold bar buttons, a dimmed hold bar button, the lid pill) is never claimed by the camera and breaks a pair: jar, STOP, jar a frame apart neither lifts nor resets. Held, a double tap anywhere in 3D, on the jar or off it, puts it back. | auto, QA: HOLD-04 `int/hold_6b_input::test_ac41_6_double_tap_edges` (21 cases), `test_ac41_6_fires_on_the_second_release_and_pokes_once`, `test_ac41_6_held_double_tap_anywhere_puts_back`, `test_hold_04_a_tap_then_a_drag_is_never_a_double_tap`, `test_hold_04_stop_controls_never_reach_the_jar`; T2: HOLD-03 (a pair during orbit inertia) |
| AC-41.6a | The lid on the jar, on the counter | One tap on the lid; two taps on it | The lid's hit rect is inside the jar's and at least 60 × 60 pt. One tap: nothing at 150 ms, then the assist after the 300 ms window (`opening/assist`), taking 0.8 s (D-101: 720 to 1100 ms from `opening` to `off` with full motion), and `starter_tapped(&"glass")` as the window closes, so it dismisses a card like a glass tap (D-101). One tap on the resting lid closes it (`closing/assist`, the same 0.8 s). Two taps lift the jar, and the lid never moves. | auto, QA: `int/hold_6b_input::test_ac41_6a_one_lid_tap_is_the_assist_two_lift` |
| AC-41.7 | The jar held, turned and zoomed, with full motion and with reduce motion | Put back | It lands where it was: origin within 0.1 mm and basis within 0.0002 of its resting transform (the turn eases to the nearest whole turn, the short way). The camera is back home within 0.1°, and zoom within 0.001 of 1×, and each lift starts at 1× (D-101). Times from the request to `held` and to `on_counter`: lift 500 ms and put back 450 ms (D-101, ux §23.2), so 450 to 800 ms and 405 to 750 ms with full motion, and at most 400 ms each with reduce motion (ux's 200 ms crossfade). | auto, QA: `int/hold_6b_flow::test_ac41_7_put_back_lands_where_it_was`; T2: HOLD-01 |
| AC-41.8 | Held at 3×, turning | PERF-6B-mac on the Mac first, then PERF-6B on the iPhone 13 Pro | Architecture §15.9: 60 fps, max frame 16.7 ms over 2 s, at most 1 frame over 20 ms, at `scaling_3d_scale` 0.75. Held idle drops to 30 fps after 3 s. No new 3D draw calls (30 in all), under 16k visible triangles. The Mac numbers are labeled "Mac estimate" and gate only regressions. The phone's are "iPhone 13 Pro (device)". The close-up holds up on the device (art-director's review). | capture, QA (PERF-6B-mac, §7); manual MAN-P6B.4 |
| AC-41.9 | The held view and the lid-off view (§9.3) | The gate's sizes (D-109: the SE 3 and the 17 Pro Max at 100%; all 12 cases by flag) | The hold bar sits on the action bar's 72 pt plate, each button at least 44 × 44 pt, and every label fits at 16 pt SemiBold on the SE (ux measured "Put back" at 64 pt in an 83 pt slot, "Farther" at 53 in 63). The held jar sits inside the free region. The "Put lid on" pill is 44 pt tall, at the bottom right of the jar region, 12 pt above the bar, on screen and clear of the resting lid and every button. Tap budgets (ux §23.8): lift 2, put back 1 or 2, lid 1. | capture, QA (`tools/qa/layout_matrix.sh`, views `held` and `lid_off`); auto, T3 |
| AC-41.10 | Held (ux §23.3, architecture §15.5) | One-finger drags, pinches, two-finger drags, a tap, the zoom buttons | A horizontal drag turns the jar 0.5° per pt, unbounded, with inertia τ 250 ms (none with reduce motion). A vertical drag pitches the camera 0.20° per pt within −5° to +35° with the lid on, up to +60° with it off, with a 5° rubber band. The yaw stays at −12°. A pinch zooms 1× to 3× toward the fingers' midpoint, which moves under 0.5 px, and the camera never comes closer than 0.12 m to the jar's outside (`CLOSE_M`). A two-finger pan keeps the target inside the jar's box. A tap sets the look point and still pokes or tinks; past 1.05× the view recenters on it over 300 ms (D-101). Closer and Farther step ×1.5 over 300 ms (D-101). No nudges during `setting_down`, and the idle return is off. | auto, T2: HOLD-01, HOLD-07; QA drives every gesture in HOLD-08; manual MAN-P6B.2 |
| AC-41.11 | The lid on the counter (ux §23.6, architecture §15.7) | Twist it off and on; carry it; let go early | A drag that starts on the lid owns that finger until release and never orbits, even off the lid. One that starts on the glass orbits and never twists. Rightward unscrews at 1.5° per pt, so one turn is about 240 pt, with a tick every 45° and `lid_free` at one turn, then it arcs to its spot. Let go early, it stays at that angle (`opening/player`, not `off`). A carry from the resting lid never orbits: dropped within 30 pt of the rim it seats on the mouth, anywhere else it returns to its spot in 300 ms (D-101, ux's rule). Seated, a leftward twist screws it on to `lid_snug`, whatever the size of the drag's steps (QA-P6-26). With no twist within 1.0 s of seating, it screws itself on in 0.5 s, also when the finger was let go at or past the mouth (QA-P6-25). That screw-on is the player's: `lid_changed(on, player)`, never `auto` (D-106, a 6C contract: the feed commits on it). Reduce motion: the twist still follows the finger, and the arc, seat and assist become crossfades. | auto, QA: LID-02 `int/hold_6b_input::test_lid_02_a_lid_drag_never_orbits` and `test_lid_02_the_resting_lid_never_takes_a_press_on_the_glass` (QA-P6-23: where the ray meets the glass first, a tap tinks and a drag orbits); `int/hold_6b_flow::test_ac41_11_a_carried_lid_that_screws_itself_on_is_the_players` (a real carry to 97% of the path, D-106; a mutant that reports `auto` fails it) and `test_ac41_11_a_carry_past_the_mouth_still_screws_itself_on` (20% past, QA-P6-25); T2: LID-01, `test_qa_p6_25_*` and `test_qa_p6_26_*`; manual MAN-P6B.5 |
| AC-41.12 | Holding not allowed (the tour until B8 ends, a card moment, a sheet, smell, inspect, a feed sequence, the time-lapse, a catch-up, a place move, before `session_ready`); a `moldy` or empty jar | A double tap on the jar; a press or tap on the lid; Put lid on | A refused double tap does today's camera reset, and the jar lifts again once `jar_hold_allowed(true)` comes. Lid gestures follow the same switch (D-099): a lid drag orbits and a lid tap tinks like the glass, while `lid_requested` still works. A moldy or empty jar can be held. Its lid never opens: a tap or twist rattles it (3° and back, 200 ms, two ticks), and moldy adds the `REASON_MOLDY_LOCKED` toast. | auto, QA: `int/hold_6b_input::test_ac41_12_a_refused_lift_resets_the_camera` and the refused half of `test_lid_02_a_lid_drag_never_orbits`; T2: LID-01; manual MAN-P6B.6 |
| AC-41.13 | A finished tour (ux §23.7, D-099) | The main screen idle for 3 s with the starter `active`, `near_peak` or `at_peak`; the first lift | `HOLD_COACH_INVITE` shows once, in the jar band with a ring. It never hides by itself, and any touch dismisses it (a double tap also lifts). `HOLD_COACH_HELD` shows once, the first time the jar is held, above the hold bar. Their flags, `hold_invite_seen` and `hold_coach_seen`, live in settings, never the save: optional on load, no save version bump, reset by Erase all data. | auto, T1 (`core/phase6b_contracts`: the flag round trip, never in the save); T3 (`ui/phase6b_coaches`, 8 tests: once each, 3 idle s, not in the tour, only a rising starter, a lift drops the invite, the put back drops the held coach); QA: the matrix's `held_coach` view (the mark's fit, QA-P6-24) |

### AC-42 Feeding at the counter (6C rows rewritten for 6D free feeding, 2026-12-18; D-115, D-116; game-mechanics §16; architecture §17, ADR-020; ux §25; spec v1.3 §22, V27 to V37, T27 to T31)

Each row names its HF ids (architecture §17.10, listed again in §3C.10) and the test that carries it. A test marked "wave 2" is planned and gets written only after the director says T1's contracts are merged; none exists as a skipped file. The 6C text of every row is in git at f27ba41 (this file's last 6C commit).
- **D-109 still holds:** layout rows run on the SE 3 and the 17 Pro Max at 100%, with no reduce-motion, text-size or contrast rows. Status never shows by color alone (hard rule 7).
- **Grams are exact.** The draft and the action hold the grams as poured (D-109's and D-113's whole grams retire). The scale, the pour tag and the journal round half away from zero for display only.
- **Points** replace steps: `open`, `pour`, `flour`, `blend`, `water`, `stir`, `commit` (`--qa-hand-feed=<point>`). D-116 puts all four bags on the counter from the first feed, so `blend` needs no fixture.
- Mac numbers are "Mac estimate"; the phone's are "iPhone 13 Pro (device)".

| ID | Given | When | Then | Check |
|---|---|---|---|---|
| AC-42.1 | **Retired (6D).** Whole grams and the 6A tiles on the hand path | | Replaced by AC-42.20 (exact grams in any order) and AC-42.22 (the repeat, BT-24) | |
| AC-42.2 | A feed stopped at each point: `open` (lid off, nothing else), `pour`, `flour`, `blend` (two bags), `water`, `stir`, and with something loose before the close stir (BT-22) | ✕ or Android back; the Session dropped (HF-07); a real SIGKILL of a child stopped at that point by `--qa-hand-feed=<point>` (HF-07b) | ✕: nothing applies. Starter, environment, history, journal and ledger equal a control run that never opened the counter. `hand_feed_ended(&"canceled")` fires once, the shown visuals return to the stored `state_changed` visuals after the 300 ms crossfade, the props leave, and the lid goes on with cause `auto` (HF-12). `HAND_TOAST_STOPPED` shows once, and only when the jar visibly reverts (grams moved, or a stir), so `open` shows none. A lid put on with nothing done and no stir ends `canceled` too, with no toast and no journal line (HF-20). A kill: the relaunch loads the save from before the feed, byte for byte, catches up, shows no toast and quarantines nothing (HF-07, HF-07b). | auto, QA: `int/hand_feed_endings` (wave 2: HF-12, HF-07, the quiet lid), `int/hand_feed_kill::test_hf_07b_...` (moved to the 6D points in wave 2); T3: HF-12; manual MAN-P6D.6 |
| AC-42.3 | A feed open at each point, on a FakeClock | `Session.on_background()`, the clock moved, `on_resume()` | As 6C apart from the names (D-110: the span runs grid to grid). Background at grid+59 s, back after 9:00 (span 540 s): the feed resumes at the same point with the same grams (the draft's floats compared with `==`), the lid where it was, the controls shown or hidden as they were (ux §25.9), one fresh `feed_draft_changed` carrying the minutes away, and events still waiting (HF-06). Spans of 600 s (grid+0 and 10:00 away; grid+59 and 9:01 away): `expired`, nothing applies, `HAND_TOAST_STOPPED` after the return flow, the lid snaps on (`snap`), and the props are gone before any time-lapse (HF-06b). A reanchor and a 3 h worker-thread resume drop it too. `JarDraft.survives_resume()` alone: spans of 0, 540 and 599 s keep it, 600 and 601 s drop it, a hold keeps it, a reanchor drops it (HF-06c). FOCUS_OUT then FOCUS_IN inside the window resumes the same way (HF-08). | auto, QA: `int/hand_feed_core` (wave 2, ported from `int/hand_feed_6c_core`: HF-05, HF-06, HF-06b, HF-08); T1: HF-06c |
| AC-42.4 | Gestures and holds pushed past both limits (BT-27, spec §22.1, ux §25.8) on jars of 3, 5, 5.5, 50, 150, 195, 199.5, 200 and 230 g (3 and 230 g by fixture) | A bag, the jug and the jar's tip held without stopping, and the hold buttons; flour only and water only | Adding stops with the total at exactly 200 g; the rate eases to 3 g/s over the last 10 g. A jar at or over 200 g accepts no flour or water, but still takes a pour-out and a stir (`check()` allows a total up to max(200, the jar)). A pour-out stops with the total at exactly 5 g, easing over the last 5 g, and a jar at or under 5 g pours nothing. Each stop sends `feed_bound` once and shows `COUNTER_NOTE_FULL` or `COUNTER_NOTE_SCRAPE` for 3 s, with no toast, no red and no extra sound, and the hold buttons stay enabled. Nothing else stops or waits at any ratio or hydration (1:0.1 to 1:50 and 0 to 1,000% water included), and no note blocks the lid. `FeedLimits.check()` returns `&""` for every `to_action()` from 10,000 seeded op sequences (HF-01). It returns `REASON_KEEP_RANGE` for a keep under 0.001 g or over `mass_g` + 0.01, or a total under min(5, `jar_g`) − 0.01, and `REASON_MASS` for a total over max(200, `jar_g`) + 0.01; each edge is tried 0.005 g either side. Its floor and top equal `sim.py`'s `free_feed_bounds()`. | auto, T1: HF-01, HF-02 (unit); QA: `prop/jar_draft` (wave 2: HF-01's and HF-02's QA side over 10,000 seeded ops), `lint/free_feed_vs_sim` (wave 2, against `sim.py`, §3C.10), `int/hand_feed_limits` (wave 2, through T2's gestures and T3's holds: the stops, `feed_bound` once, the notes) |
| AC-42.5 | A feed ready to close (V23, spec §22.2) | The lid reaches `on` with cause `player` (a twist, or the self screw-on after a carry, D-106) or `assist` ("Lid on", "Do it for me") | One `FeedAction` applies, once, at `grid(now)`, equal to `draft.to_action()`: `kept_g`, each flour key and `water_g` exactly as held (`==`, no rounding), with AC-42.6's hooch choice (HF-09). With flour: `last_feed` equals it, the journal gains one feed line, and `hand_feed_ended(&"applied")` fires once, after `apply()` returns. A second `lid_changed(&"on", ...)` applies nothing. Causes `snap` and `auto` never apply (HF-15). The starter keeps stepping during the feed: 3 minutes give 3 `state_changed` and 3 `feed_draft_changed` (HF-11). `validate()` accepts every `to_action()`, every 6A amount, every 6C feed and an empty flour map (HF-03). DIFF-01 matches T01 to T31, T01 to T26 stay byte-equal, and `sim.py vectors` passes V1 to V37 (HF-03). No pop at the commit: with nothing loose, `during_jar()` equals the post-commit `from_state()` within 0.001 per field (HF-04). After the commit, `get_forecast()` equals the result card's forecast. The card shows at most 3 copy lines, each wrapping to at most 2: the forecast, then one `FEED_COMPARE_*`, then one `FEED_EXPECT_*`; the starter's reaction line shows only when the compare or the expect line is missing (ux §15, §25.9, 110a6b1). | auto, QA: `int/hand_feed_commit` (wave 2: HF-09, HF-15), DIFF-01 with T27 to T31 (traces merged at 750d165; DIFF-01 replays all 31 from `p6d_core`, 26 before it) and `sim.py vectors` (HF-03); T1: HF-03, HF-04; T3: HF-11, HF-15 |
| AC-42.6 | Hooch visible (`hooch` ≥ `CatchUp.HOOCH_VISIBLE`, 0.10; BT-30, V25) | The first move a pour-out; the first move a stir; neither before the lid; a pour-out after flour went in | A first pour-out takes the whole layer before any starter: `hooch_state` `poured`, and `kept_g` and the scale drop by `FeedLimits.hooch_g(s)` (`HOOCH_MASS_FRAC` 0.3 × `hooch` × `mass_g`) within 1e-9. The choice is `pour_off`. A first stir stirs it in: `stir_in`. Hooch never handled: `stir_in`, because it is still in the jar's mass. The choice never changes after the first of the two. QA-P6-33 pins a jar too light to lose the whole layer. | auto, QA: `int/hand_feed_hooch` (wave 2); T1: HF-02's hooch cases, V25 |
| AC-42.7 | **Retired (6D).** "Last time" on the feed sheet | | Replaced by AC-42.22: "Do it for me" repeats last time's feed (BT-24, BT-25). OD-60's "Last time never clamps" no longer applies; the repeat clamps in proportion (OD-14, D-116) | |
| AC-42.8 | `moldy`, the demo, an empty jar, before boot or during a catch-up; mold arriving mid-feed or in a resume's catch-up | Feed; keep feeding as `mold_risk` crosses | `begin_feed()` refuses with only `reason_key` set, in this order: `REASON_NOT_READY` (not booted, catching up, in the demo), then `MOLD_FEED_BLOCKED`, then `REASON_EMPTY_JAR` (HF-13; architecture §17.6, so the safety message is never hidden). No counter opens. Mold mid-feed ends it at once with `mold`: nothing applies, the props leave, the lid goes on (cause `auto`), then `mold_found` shows, with no toast (HF-10). The same in a resume's catch-up (HF-06d). | auto, QA: `int/hand_feed_mold` (wave 2: HF-10, HF-06d, and the order with a moldy fixture in the demo); T1: HF-13 |
| AC-42.9 | 14 days in the fridge, then keep 5 g and add 97 g flour and 98 g water (BT-29's "1:19:20") | The forecast and the peak | The peak takes 23 to 25 h at 100% water and about 30 h at 50% (game-mechanics §15.4). That's expected, not a bug, and the usual-range word says `big_feed` (and `stiff` at 50%). | auto, QA: `scenario/big_feed_after_fridge` (wave 2) |
| AC-42.10 | All copy | LINT-15 | No string shows or suggests tasting the starter or licking the spoon (the scientist, mechanics §15.9), and nothing in the counter scene does either (ux §25.12). | auto, QA (LINT-15 widened to `COUNTER_*` and `ONBOARD_COUNTER_*`, wave 2) |
| AC-42.11 | **Retired (6D).** Tour B7 as 9 assist taps | | Replaced by AC-42.27 (B7 on the counter, 2 taps) | |
| AC-42.12 | **Retired (6D).** The step panel, Next, ‹, the target marker and HandHold's target rates | | Replaced by AC-42.23 (the controls rule) and AC-42.24 (the counter layout). The rates move to ux §25.4: a bag pours 10 g/s for the first second, then 30 g/s; the jar's tip flows 5 to 40 g/s from 12° to 35°; a 1 g tap works on the hold buttons only (D-116) | |
| AC-42.13 | **Retired (6D).** The `HAND_NOTE_*` copy | | Replaced by AC-42.25 (`COUNTER_*` copy) | |
| AC-42.14 | A feed open at every point, with the grid autosaves and a FOCUS_OUT on the way, on a fixture where the routine note isn't due | The points run, then ✕ | Nothing about the draft reaches disk (ADR-018): `save.json`, `save.prev` and `settings.cfg` equal, byte for byte, a control run with the same FakeClock and no feed, after every point (HF-05). A second case with the routine note due differs from the control only in `SettingsStore.routine_note_unix` (architecture §17.6). FOCUS_OUT writes the save as today, and after FOCUS_IN the same feed still commits at the lid (HF-08). | auto, QA: `int/hand_feed_core` (wave 2: HF-05, HF-08) |
| AC-42.15 | A child stopped at `--qa-hand-feed=commit` | SIGKILL 0 to 6 ms after `QA_HAND_FEED commit`, 10 rounds at the default `--seeds=100` | As 6C: every load is the whole feed or none of it, never a mix, with 0 quarantined, and at least one round loads the whole feed. The whole feed's grams equal the line's exactly. They are no longer whole grams, so the line must print them exactly (QA-P6-39). D-116 moves the lid-on save off the commit frame; all or none must still hold, and the kill window must still reach the save (QA-P6-40). | auto, QA: `int/hand_feed_kill::test_hf_07c_...` (wave 2: the point name and exact grams) |
| AC-42.16 | A feed in progress (ux §25.4, §25.15; D-104, HOLD-03) | A double tap on the jar; a double tap off it; a one-finger drag off the props; a pinch; a tap on each prop | The jar never lifts (`hold_state()` stays `on_counter`), the camera never resets, and a drag or pinch moves neither yaw, pitch nor zoom. A tap in 3D never changes the draft: no pour, no lid tap-assist, no bag pick. A glass tink or a poke may still sound, because that is feedback, not an op. It sends `feed_tapped(target, at)` with an id from art's 6D props contract (a bag id, `spoon`, `jug`, `scale`, `bowl`) or `jar`, `lid`, `counter`. Taps never count toward a double tap. The lid keeps its 6B twist and carry; its tap assist and the "Put lid on" pill are off (ux §25.15). | auto, QA: `int/hand_feed_input` (wave 2, reusing HOLD-03's touch helpers); T2: HF-18's classification |
| AC-42.17 | The jar at any place but the counter (D-095) | Feed, then each ending | As 6C: a view-only crossfade carries the jar to the counter scale and back on every ending. `environment.location` and the info line's place and temperature stay the real ones throughout, and an applied feed steps at the real place. | auto, QA: `int/hand_feed_away` (62ff0b6: the warm spot applied and the fridge canceled by ✕, each frame checking the Session's place and temperature, `World.place` and the info line against `staged_place()`); manual MAN-P6D.7 |
| AC-42.18 | A feed with Haptics on, then off (ux §25.11; D-107, D-111, D-112) | Each moment | `Bus.feedback` sends `feed_hold` when a pour or a tip starts flowing, `feed_tick` every 5 g (and on a 1 g button tap), `feed_bound` once per limit stop (6C sent two), `stir_circle` per circle, `stir_done` when all is mixed, the applied ending's pulse as the lid snugs is `lid_snug` only, for a feed and for an adjust, with no `settle` or `success` `Bus.feedback` (D-120, QA-P6-37; UiRoot sends `feed_moment(&"settle")` once), and `lid_bump` when a bag or the spoon meets the closed lid (one id for the light pulse and the oak knock, ux 05c16c9). `feed_target` is never sent. With Haptics off, none reach the device. Every name is in `Haptics.PATTERNS`. Sounds (audio-direction §11.3, sound-6d's 968f256, merged with T2): `stir_circle_1` or `_2` with each `stir_circle`, `feed_scrape` with the spoon's scrape, `scale_beep` once as the scale's display comes on at the entry, the `starter_pour` and `flour_pour` loops only while something flows, `bag_tip_<flour>` as that bag tips, and `lid_bump` with the bump. `feed_hold`, `feed_tick`, `feed_bound` and `stir_done` stay silent. The 11 quick-feed and 6C files leave with their code. A prop's sound plays only with its motion on screen (ux §25.11 rule 3). The set passes the audio lint. | auto, QA: `int/hand_feed_feedback` (00dc0f7), AC-21.5, LINT-13, lint audio; manual MAN-P6D.3 |
| AC-42.19 | The 6D props on screen (PERF-6D, art §24.6.7, D-112, D-116) | Every point, with the loose lid, the tight lid and the cloth cover | The binding limit (D-112): the feed set stays under 16,000 triangles with each cover. Art's numbers (art-6d, df3e7f2, sent again from 9dc6aed on 2026-12-18; held until T2's `HandFeedProps` merges): **props 2,594 triangles** (cap 2,600, asserted by `verify_glb.py`); **feed sets 15,330 (loose lid), 13,794 (tight lid) and 15,834 (cloth)**, each the visible jar + 272 for the wall + 2,594, with the band at 768; **10 draw calls** (9 mesh surfaces plus the scale's `Label3D`; 6C had 8, accepted in D-116), plus 1 while the pour stream shows. The canister and the scoop are gone; the four bags are 614 triangles and the round spoon 336. A rise in triangles or draws is flagged, but a draw count is not a gate on its own. On the iPhone 13 Pro a whole feed holds PERF-6D. | auto: art's `verify_glb.py assets/3d/kitchen_props.glb`. QA ran it on an extract of df3e7f2 (2026-12-18): "props: 2594 tris (cap 2600), 9 surfaces (+ the scale's Label3D)", the three feed sets as above, "PASS: ... 2594 tris, feed set under 16k", exit 0; and `jar_v0.glb` PASS with 12,464, 10,928 and 12,968 visible. QA counts the live props node in PERF-6D-mac; manual MAN-P6D.8 and PERF-6D (device) |
| AC-42.20 | A fresh counter on fixtures across the range (spec §22: jars of 5 to 200 g, culture hydration 20 to 1,000%, with and without hooch, all four bags) | Seeded random op sequences: pour out, each flour, water, stir, band, in any order and repeated, by gesture and by button (BT-26; HF-02, HF-09) | Never refused, never stuck, and the commit equals the draft's grams exactly. A pour-out after an addition leaves `ratio_parts()` and `shares()` unchanged within 1e-9 relative, because it takes `x / total` of every part, loose parts too. `hydration_pct()` equals the `culture_hydration` that `Sim.feed()` stores for `to_action()` within 1e-9, hooch stir-in included, and equals `sim.py`'s `jar_hydration()` for the same inputs. `commit_kind()` is `feed` with any flour, `adjust` with none but a pour-out, water or a stir, else `none`. The scale shows `total_g()` rounded half away from zero, from the tare when the counter opened. | auto, T1: HF-02 (unit); QA: `prop/jar_draft` (wave 2), `int/hand_feed_any_order` (wave 2: 200 seeded sequences per gate through T2's ops and T3's buttons, each committed and compared with `apply()` of the same action on a copy) |
| AC-42.21 | What the jar shows mid-feed (rule 2; architecture §17.5; HF-04, HF-04b) | Before any change; after a pour-out; after a stir; flour and water loose on top; the lid closed with something loose, by "Lid on" and by a carry; the band dragged | Before `body_changed()`, `during_jar()` equals `from_state()` within 0.001 per field. After a pour-out or a stir, the body is `from_state()` of `Sim.feed()` on a copy with the stirred parts, so a spoonful out deflates it and a stir degasses it. Loose flour and water show only as `feed_flour_m` and `feed_water_m` (up to 0.03 m each), and `feed_mix` equals `mixed_k()`. **The close stir:** with anything loose, "Lid on" stirs for 1.0 s (2 circles) before the lid lifts, and a carried lid waits 20 mm above the mouth (`feed_close_held()`) until `loose_g()` is 0; the fallback seats it after 2.0 s. The commit is one action either way, and the lid never seats with `loose_g()` above 0 except by the fallback. **The band:** a drag on the jar more than 45° from horizontal moves it, relative, from anywhere on the jar, lid on or off. `band_k` is -1 until moved, and on release the band eases to the surface in 300 ms. | auto, T1: HF-04; T3: HF-04b (the button); T2: HF-04b (the 20 mm hold); QA: `int/hand_feed_close_stir` (wave 2: both paths; a mutant that seats at once must fail) |
| AC-42.22 | "Do it for me" (BT-24, BT-25; architecture §17.4; HF-14, HF-16) | From a fresh counter after a feed X; with no feed yet; after a lost starter and Start again; on a jar lighter than X's keep; with X over 200 g (fixture); mid-feed after other moves; Skip | From a fresh counter it applies X field by field (kept, each flour, water, and the hooch choice when hooch shows) whenever the jar holds X's keep. With no last feed: 50 g kept, 50 g `white_bread`, 50 g water, `pour_off`, from `data/feed_recipe.json`, which equals `FeedRecipe.builtin()`. A lighter jar J under the keep K: kept J, each flour and the water `round(grams × J ÷ K)` half away from zero, any flour at least 1 g, and flour ÷ kept and hydration equal X's within rounding (QA-P6-34: the keep must stay exactly J). Over capacity: a total of at most 200 g with the same ratio within rounding. Mid-feed it only lowers the keep and only raises each flour and the water: it never pours starter back, never takes flour or water out, and never passes 200 g (HF-14). It lands each part with the exact `_to` call, then stirs to 1, slides the band and asks for the lid (cause `assist`). It takes a tap from 150 ms after Feed and starts when the props' entry ends. While it runs, the bar and the lid button are disabled, and from the second feed ever its button becomes Skip, which lands every remaining op at once. A manual press stops it where it is. Feed like last time takes 2 taps (Feed, Do it for me), or 3 with a smell check first (ux §25.12). The data file ships in both iOS packs; missing or broken, it gives one `push_error` and `builtin()`, with no crash. | auto, T1: HF-14, HF-16 (unit); QA: `int/hand_feed_repeat` (wave 2: every BT-24 and BT-25 case through T3's button, the tap count, Skip, the stop on a manual press), the export lint for `data/feed_recipe.json` |
| AC-42.23 | The controls rule (ux §25.4, §25.5; architecture §17.7; HF-18) | A press on each prop held still 249 and 251 ms, or moved 9.5, 10.0 and 10.5 pt; a still hold of 499 and 501 ms on the jar and the lid; a tap on the handle; a tap in 3D; ✕ while hidden; a gesture while an assist runs | The bags, the jug and the spoon turn manual at 250 ms still or more than 10 pt; the jar and the lid only at more than 10 pt (10.0 pt is still a tap, as QA-P6-20); the scale, the bowl, the counter and the wall never. `feed_manual(true)` goes out once, before that gesture's first `feed_op`. T3 then hides the controls over 180 ms with `mouse_filter` `IGNORE`, shows the handle, and stops a running assist at once. A still hold of 500 ms on the jar or the lid sends `feed_tapped` once while the finger is down, and never hides the controls. A `feed_tapped` anywhere in 3D, or a tap on the handle, shows them over 220 ms. Nothing shows or hides them on a timer (10 s with no touch changes nothing), and a 3D tap while they show never hides them. Hidden controls never take a touch. The live plate and ✕ never hide, and ✕ works while the controls are hidden. On the jar, the first 10 pt pick the verb: within 45° of horizontal it tips (`pour_out`), otherwise it moves the band. Neither showing nor hiding the controls moves the camera or changes the jar region. | auto, T3: HF-18 (unit); T2: HF-18's touch classification (unit); QA: `int/hand_feed_controls` (wave 2: each edge through `Input.parse_input_event()` with T2's `now_ms` seam) |
| AC-42.24 | The counter view on the SE 3 and the 17 Pro Max at 100% (D-109; ux §25.3, §25.12; art §24.6.4) | The layout matrix's `counter` view (6D's `feed` view), from the end of the entry to the start of the exit | Every touchable prop (four bags, the jug, the spoon, the lid resting at `Spot_Lid_Feed`) has a visible rect of at least 60 × 60 pt and at least 3,600 pt² of its 8 pt padded rect off the jar and off every other prop, and is at least 12 pt clear of the jar. Art's tightest at 40% (Mac estimate): the SE's jug at 3,862 pt² and its rye bag 21 pt from the jar. The jar on its scale is centered in the free region at 39 to 42% of it. The scale's display is visible (art measured 98% on the SE and 99% on the Pro Max; QA flags under 95%). No jar region change and no camera move between the end of the entry and the start of the exit, except the stir view (the `[feed]` line's region changes read 0). Every button is at least 44 × 44 pt, the live plate's lines fit ux §25.13's slots (255 pt beside ✕, 311 pt below it), and nothing sits in a safe area. | capture, QA: `tools/qa/layout_matrix.sh` with the `counter` view (wave 2, replacing the feed sheet view); auto, T3: the controls' sizes |
| AC-42.25 | The live plate and the usual-range word (BT-28; ux §25.6, §25.7, §25.13; spec §22.7) | Feeds at the edges (1:1, 1:10, 60%, 125%), at 1:0.5, 1:12, 55% and 130%, a crumb under 30% effective hydration, flour only, water only; during a pour and within 1 s after one | Line 1 reads `COUNTER_LINE_START` until something is added, then the ratio, built by code as "1 : f : w" with one decimal under 10 and whole from 10 up, half away from zero, no trailing ".0", and a part above 0 that would round to 0 shown as "<0.1" (mechanics §16.4), then " · " and `COUNTER_LINE_WATER` with `hydration_pct()` rounded, up to the 10,000% guard (the worst line, "1 : <0.1 : <0.1 · 10000% water", is 221 pt in 255). The word is silent for every feed inside both bands, edges included. It never shows during a pour or within 1 s after one ends, nor while flour or water is 0, except from the start of the lid twist. After the settle it shows for 1:0.5 (`small_feed`), 1:12 (`big_feed`), 55% (`stiff`), 130% (`runny`) and the crumb (`dry`): at most one ratio note and one hydration note, joined by " · ". `FeedLimits.notes()` equals `sim.py`'s `usual_notes()` for the same inputs. A tap on a shown word (narrative, ux §25.7, 79fc672) swaps it for its `COUNTER_NOTE_<word>_TAP` line in the same slot, whose hit area is the plate's full width and at least 44 pt tall. With two words the taps go ratio line, hydration line, words. The words come back at the next pour or after 8 s with no touch. The tap never shows or hides the controls (HF-18). The plate is at most 155 pt at 100% (a 2-line blend and a 3-line `_TAP` line) and ends above art's highest prop pixel (SE y 194, Pro Max y 277), so the jar region doesn't change. The lid twist always completes. No word says "wrong", "too much" or "error", none says when to feed next (LINT-14, AC-39.2 widened), and "scrape" stays banned. Every slot fits its max on the SE at 100%. Every status is a word, never color alone (rule 7): the notes, the limits, and the chosen bag's ✓ in the flour tray. | auto, QA: `int/hand_feed_plate` (wave 2, the tap cycle and the 8 s return on a FakeClock), `lint/free_feed_vs_sim` (wave 2), LINT-14, LINT-15, `tools/i18n/check_copy.py`; capture: the 155 pt plate in the `counter` view (AC-42.24); T3: the plate's text |
| AC-42.26 | No flour, and a pinch (BT-31; spec §22.2, §22.3; HF-20, HF-21) | The lid on after only a pour-out, only water, or only a stir; after nothing; after 1 g and 2 g of flour into 150 g; after a feed with a fresh share of 0.40 or more following 24 starved hours | An adjust is one `FeedAction` with an empty flour map, applied once, with no RNG draw (`sim_rng`'s state equal before and after). The rise, peak, hooch and dryness reset, and nothing that feed strength scales changes; a water-only adjust leaves food, `starved_h`, `mold_risk`, `since_feed_s`, maturity, vigor and `feed_u` as they were (spec §22.2's table). `mass_g` drops by exactly the grams poured out. `PlayerHistory` is byte-equal except the journal, which gains one `adjust` entry. `last_feed` is unchanged, and no timing class, comeback, routine gap or trait bucket changes. Its toast shows the adjust's line, and no result card shows. Nothing done and no stir: `canceled`, no toast, no journal line. A pinch is a feed for timing, `fed_before_peak`, the journal and `last_feed`, but adds no `comeback` or `rescued` count; the full-strength feed does (HF-21). | auto, T1: HF-20, HF-21 (unit); QA: `int/hand_feed_adjust` (wave 2, through the counter: each adjust, the quiet lid, the pinch's counts) |
| AC-42.27 | Tour B7 on the counter (D-116; ux §25.10; replaces AC-40) | B7 on the tour and on the skip path | The free counter with the next-move hint always on, and one `ONBOARD_COUNTER_*` do-coach at a time whose pointer aims at the prop for `next_hint()` (the lid, the jar, a bag, the jug, the spoon, then the lid). It never covers that prop or the jar and never blocks a touch, and an out-of-order move just re-aims it. "Do it for me" is always visible and plays in full, with no Skip. Feed, Do it for me: 2 taps. B7's feed has timing class `on_time` on both paths, with one day-one entry (AC-13.7, 13.8). The skip path shows `COUNTER_COACH_FIRST` once, dismissed by any touch. Killed after B4, a relaunch while still `at_peak` resumes at B7 on the counter (AC-13.10). No coach mentions a later check or feed (LINT-14). The tour still takes at least 11 taps and the skip path 3 (AC-13.13). | auto, T3 (the coaches: `test_phase6d_counter`, `test_onboarding`); QA: `int/ac42_27_b7_counter` (002baf5: "Do it for me" commits the repeat's first feed, the player's own feed commits exactly its draft, both `on_time` with one day-one entry) and `int/ac13_onboarding`'s Session half (4945e8f) |
| AC-42.28 | Blends (HF-17; spec §22.6; D-116: all four bags from the first feed) | Two and four bags in one feed, by hand and by buttons; a save and load in between | `begin_feed()`'s `bags` holds all four canonical flours in canonical order from the first feed, whatever is unlocked (D-116; architecture §17.2 still says "unlocked", QA-P6-38). `pick_bag()` takes only those ids, and an unknown id changes nothing. The action carries one key per bag poured, in grams. The sim's `flour_mix` shares by grams with the kept flour counted (V32: the old flour's share falls to a third at each 1:1:1). `last_feed` round-trips the map through a save and load, and the repeat pours each bag. The journal line lists each flour's share, summing to 100. | auto, T1: HF-17 (unit); QA: `int/hand_feed_blend` (wave 2) |
| AC-42.29 | The extremes on the jar and in the readings (D-116: the crumb's look is built in 6D; D-117; spec §22.4, §22.5, §22.9, V37; BT-32) | 50 g kept + 100 g flour and no water (a crumb); 1:1 at 300% and 1,000% (a soup); then days at the counter | The crumb reads `dormant` with cause `dry` at once and stays so until `unhealthy` (about 102.6 h), and `moldy` comes no sooner than 168 h (BT-32, T28). `VisualMapper` sets `crumb` = 1 − `dry_f` and `liquid` = smoothstep(125, 250, effective hydration), both 0 to 1 and 0 on a usual paste (D-118), so the crumb look shows whenever `dry_f` < 0.5 (D-117's same test) and never a glossy paste (hard rule 2). The crumb is matte through `sheen` and roughness, **never through `dullness`** (D-118, mechanics §16.5): with every other field held, changing only the hydration, and so `dry_f`, never changes `dullness`, even when the state turns `dormant` with cause `dry`; a starving or unhealthy crumb still dulls through the sim. `activity` and `bubble_density` scale by (1 − the crumb's on amount), so a crumb never pops or breathes at `crumb` ≥ 0.5 (art CR8). The look side (art §24.7.6, d2e66ef, Mac estimates by `art/godot/look_6d_capture.gd` on art's prototype shader): a damp crumb's side V sd at least 5.5 with 8 to 20% dark (CR2; art measured 12.0% and 13.7% at rise 1.0, 58c6148), a floury crumb's at least 4.0 with under 6% dark (CR3), no clear-coat highlight on the cap (CR4), a rye crumb never under V 64 (CR5), an unhealthy crumb at least 1 S point grayer than CR3 with no new hue (CR6), mold's colonies over the lumps (CR7), a batter with no lumps or dome (W1), one edge at 5, 10 and 20 g (LF1), 30 and 50 g unchanged (LF2), and no pink on any capture (S1). A crumb smells of no `alcohol` or `acetone` (both scaled by `dry_f`). Per D-117 the readouts key on `dry_f` < 0.5, not on the `dormant` cause, so they hold in the fridge and at the watch stage too: `consistency` reads `dry_crumb`, and `surface` reads `crumbly` (after `fuzzy_spots`, so mold always wins, and before the rye cracks). `consistency` reads `watery` at an effective hydration of 250% or more. A crumb never rises: from 20 to 30% effective hydration the rise stays exactly 1.0 over 48 h, with food and acid unchanged, and fermentation fades in from 30 to 32% (spec §22.4, the scientist's crumb fix 3d2ad3e: `dry_k` = `dry_f` × clamp((`dry_f` − 0.5) ÷ 0.1), the new param `dry_ramp` 0.1). V37 pins the crumb's readouts, look and rise. Water alone wakes a 1-day crumb (T29). Nothing at the extremes is shown as safer than the sim says (rule 5): a crumb at `unhealthy` or `moldy` reads exactly as it would at any other hydration. | auto, QA: DIFF-01 (T27 to T31), `sim.py vectors` (V37), `scenario/dry_crumb` (wave 2, BT-32's numbers, rise exactly 1.0 for 20 to 30%, and a crumb moved to the fridge keeps `dry_crumb` and `crumbly`), `prop/crumb_look` (wave 2, `p6d_core`: `crumb` and `liquid` in 0 to 1, `dullness` unchanged by hydration alone over seeded states, no pop event in 10 simulated minutes at `crumb` ≥ 0.5); capture, QA: `tools/qa/crumb_look_check.sh` (3bcdf6e, 0fba4da; windowed, about 40 s, Mac estimate) runs art's `look_6d_capture.gd` with and without `--game-6d` and measures the game shader's `*_6d_*` shots for CR1 to CR6, W1, LF2 and S1 against art's numbers, and every one against the prototype's (PORT, within 0.5 mean V points), which carries CR7, CR9, W2 and LF1 from art's sheets to the game. On 753d1b4 every number equals art's measured column and PORT's worst is 0.00 V points over 56 shots. CR1 compares with today's render, as art measured it: at rise 1.32 the level band sits in the fixed side crop. The "today" shots stay a paste, because their params have no crumb or liquid; T1: the mapping and `Readouts` (unit); manual MAN-P6D.9 step 4 |
| AC-42.30 | Flour lessons and the flour tour (D-116, D-117; progression §3, §4) | A first feed with 9% rye, then one with 10%; a 25% four-way blend; a player who never uses spelt reaching `steady`; the skip path; an old save with rye already unlocked; a lost starter | Each of `whole_wheat`, `rye` and `spelt` gets one journal line (`LESSON_<ID>_LINE`, `data.milestone` `"lesson"`) at whichever comes first: the first committed feed where it is at least 10% of the feed's flour (9% doesn't count, 10% does), or its old unlock moment. An `adjust` never triggers one. No toast. Once per player: never repeated after a lost starter, none on the skip path, and none for a flour an old save already unlocked. Old `UNLOCK_<FLOUR>_*` entries still render. `flour_tour` needs each flour as a feed's main flour (at least half of that feed's flour), so one 25% four-way blend doesn't finish it. | auto, QA: `int/ac27_journal` (wave 2, AC-27.3 rewritten for lessons), `int/hand_feed_blend` (wave 2: the 9% and 10% edges, the four-way blend and `flour_tour`); T1: the rule (unit) |

### 3C.5 Findings so far (6A to 6D, 2026-12-19)

| ID | Severity | What | Owner | Status |
|---|---|---|---|---|
| QA-P6-1 | S3 | **Day N can drop by one on a time zone move.** Both ends of `day_number` use the current offset (data-models §8). A starter adopted at 23:30 reads Day 2 at 00:30, and moving 1 h west (or the DST fall-back) makes it Day 1 again. A clock set back more than 6 h re-anchors `sim_time_unix` (`TimePolicy`), and Day N follows it back by the local midnights crossed (8 h back from 00:00 reads one day lower, measured on the scratch merge, AC-38.6). `age_days` drops with a re-anchor too, but never below 0. D-090 picked Day N. | ux, game-designer, director | Closed 2026-12-06 by D-098 (OD-58 A): accepted and documented. AC-38.6 and 38.7 pin it as expected. |
| QA-P6-2 | S3 | Narrative's first tile title keys were named by ratio (`FEED_AMOUNT_ONE_TO_ONE_TITLE`). T3 builds each key from the tile id, so the tiles would have shown raw keys. | narrative | Fixed in 05eddc2 |
| QA-P6-3 | S4 | Five feed keys were unused by any code: `FEED_STEP_TIMING`, `FEED_EXACT_BTN`, `FEED_OPTION_SUB`, `FEED_SUMMARY`, `FEED_MIX_HOLD`. The first three suggest a schedule. | narrative | **Closed.** The first three were retired in 8618ed5. `FEED_MIX_HOLD` was retired with `FEED_MIX_BTN` in 21c2108 (merged at c05b7e7, D-114; the catalog has 812 strings) |
| QA-P6-4 | info | A `.json` file under `data/` ships in both iOS packs with no `include_filter` entry. QA's probe passed the export lint, and a mutant preset that excluded `data/*` failed it ("RESULT: FAIL (3 license files, 1 data files, 2 presets, 2 missing)"). | T1, tech-architect | Told; the lint guards it |
| QA-P6-5 | S3 | SAVE-11 checks every stored field of the frozen `v1_slice.json`, which holds `history.routine_hint_unix`. Dropping the field would have failed it. | T1 | Resolved: D-090 keeps it (t1-core confirmed) |
| QA-P6-6 | S2 | **7 hints didn't fit one line on the SE at 150%** (D-092). Measured at 24 pt Figtree Regular against 307 pt: `STATUS_COLLAPSING_HINT` 328.0, `STATUS_HUNGRY_HINT` 317.0, `STATUS_UNHEALTHY_HINT` 328.0, and `FORECAST_HINT` with the 4 "tomorrow" windows, 312.0 to 335.0 (`tests/run.sh --strict -- --filter=hint_one_line`). With narrative's aceb105 catalog in place, all 24 fit. The widest is `STATUS_ACTIVE_HINT` at 306.0 pt, with 1 pt to spare. | narrative | Fixed in aceb105; the test passes once it merges |
| QA-P6-7 | S3 | **The name block is STOP, so a drag that starts on it no longer orbits.** Before 6A, the whole plate was IGNORE. | ux, T3 | Resolved by ux (§22): STOP like the pill and gear, so a tap there can't also count toward a 3D double tap. AC-03.5 is reworded, and QA's input tests start plate drags on the IGNORE area. |
| QA-P6-8 | S2 | **The 6C bounds exceeded `validate()`.** Hand feeds total 50 to 200 g, but `validate()` refused any total above 155 g, so a 180 g hand feed would have been refused when the lid closed. | game-designer, T1, scientist, art-director | Resolved in 6acc554: `validate()` moves to the §15.4 bounds, and art confirmed 200 g fits the jar (210 g at a 3.0x rise is the ceiling). The vectors near 50 and 200 g are V22. |
| QA-P6-9 | S4 | Game-designer's case said water "can reach 97 g" after a 5 g keep and 97 g of flour. The 200 g total actually stops it at 98 g. | game-designer | Resolved in 6acc554 (98 g) |
| QA-P6-10 | S3 | **A background cancelled a hand feed as written**, so a 10 s phone call lost a two-minute feed. Mold arriving mid-feed had no rule. | game-designer | Resolved in 6acc554: a background under 10 min resumes the feed; mold ends it at once (AC-42.3, AC-42.8) |
| QA-P6-11 | S4 | **The line during the B6 demo.** ux says it's hidden before B4. But `apply_snapshot()` skips the HUD while the demo runs, so if the line shows at B6, it shows the real starter's readings frozen, not the demo's. | ux, T3 | Resolved by ux (a02b835): hidden from B1 through B6 (AC-38.10) |
| QA-P6-12 | S4 | **A 5-digit day overflows the last rung.** The 14-day cap re-anchors a forward clock jump, so a clock set decades ahead reads "Day 27000". ux's worst case is a 4-digit day, and rung 3's "40 °C ↑ warming · Day 9999" is already 307 of 311 pt on the SE at 150%. One more digit (about 14 pt at 24 pt) passes the room, and `clip_text` cuts it. | ux | Resolved: OD-59 C, a fifth rung with the icon only (AC-38.15) |
| QA-P6-13 | S3 | **"Last time" can hold grams outside the 6C bounds.** A save from before 6C whose last feed was 1:50:50 kept about 1.5 g. That matches no tile, so "Last time" shows, and "Do it for me" would apply a keep under the 5 g floor (game-mechanics §15.4). | game-designer | Resolved: OD-60 B (game-mechanics §15.6, b54776f) |
| QA-P6-14 | S4 | **A 2 °C dial step shows the trend word for up to a minute.** temp_c only approaches the place (spec §14.2), so a starter settled for 12 h at 24 °C sits 0.0007 °C under it. Turning the box to 26 makes the gap 2.0007, over the strict 2.0, so the line reads "26 °C warming up" until the next tick (at most 60 s), then "26 °C". From exactly 24.0 it never shows. Measured by `int/ac38_readings` on the scratch merge. | sourdough-scientist (spec §21.2), T1 | Closed 2026-12-06: accepted, the strict `>` stays. The scientist reproduced it in sim.py (0.000671 °C short after 12 h at 24 °C, +1 at the move to 26, 0 after one tick) and spec §21.2 documents it (e6ed0fb). `int/ac38_readings::test_ac38_8b` pins the one-tick word. |
| QA-P6-15 | S4 | **A 5-digit day while trending overflows on the SE at 150%.** With art's trend icon (T3 b4a1157) the last rung is "40 °C [icon] warming · Day 27000": 325 of 311 pt warming, 312 of 311 pt cooling, measured from the nodes, and `info_widths()` agrees. The ladder had no fifth rung, so InfoTail clipped. Only a clock set decades ahead reaches it (EC-43). Test: `int/ac38_info_line::test_ec43`. | T3 | Fixed by T3 c3e27ba (OD-59 C's fifth rung, index 4: the icon without the word). On the scratch merge with T3 627d574, warming and cooling show rung 4, "40 °C [icon] · Day 27000", at 233 of 311 pt; steady shows rung 2 at 199 pt. `test_ec43` passes (9 checks). |
| QA-P6-16 | S4 | **Lift and put-back times differ between the specs.** ux §23.2 says 500 ms and 450 ms. D-096 and architecture §15.3 say 0.45 s and 0.40 s, as placeholders until T2 tunes them on the iPhone. | ux, tech-architect | Resolved by D-101 (e425179): ux's 500 and 450 ms. AC-41.7 checks 450 to 800 and 405 to 750 ms. ux and tech-architect align the docs at the 6B exit. |
| QA-P6-17 | S4 | **The lid's assist time differs.** ux §23.6 says 0.8 s each way. D-096 and architecture §15.7 say 0.7 s (0.35 s unscrew plus 0.35 s carry, a placeholder). | ux, tech-architect | Resolved by D-101: both stand, as different trips. A tap or the pill runs ux's 0.8 s; a holder's own trip runs 0.7 s. AC-41.6a and AC-41.4 check each. |
| QA-P6-18 | S4 | **The zoom buttons' step time differs.** ux §23.4 says Closer and Farther step over 300 ms. Architecture §15.5 says 200 ms. | ux, tech-architect | Resolved by D-101: ux's 300 ms. T2's HOLD-07 pins it. |
| QA-P6-19 | S4 | **The recenter threshold differs.** ux §23.3 recenters on the look point "when zoomed past 1×". Architecture §15.5 says past 1.05×. Between 1.00× and 1.05×, a tap recenters in one and not the other. | ux, tech-architect | Resolved by D-101: past 1.05× (ux's 1× with room for rounding). |
| QA-P6-20 | S4 | **"Less than 10 pt" against "within 10 pt".** ux §23.2 says each tap moves less than 10 pt. Architecture §15.2 and `TouchGestures` (`TAP_SLOP_PT`, inclusive) count exactly 10.0 pt as a tap. | ux | Resolved by D-101: at most 10 pt, 10.0 counts. AC-41.6 pins 9.9, 10.0 and 10.5. ux fixes the wording at the 6B exit. |
| QA-P6-21 | S3 | **A STOP tap didn't break a pair in the architecture.** ux §23.2 says a tap on any STOP control breaks a pair in progress. Architecture §15.2 only says STOP presses never reach `TouchGestures`, so jar, button, jar within 300 ms and 24 pt would still form a double tap and lift the jar the player just tapped past. | t2-view, tech-architect | t2-view agreed (2026-12-06): a press that doesn't reach `_unhandled_input` calls `TouchGestures.break_pair()`, and a drag release and `cancel_all()` break a pair too. `int/hold_6b_input::test_hold_04_stop_controls_never_reach_the_jar` checks jar, STOP, jar a frame apart for each STOP control. D-101 confirms. **Verified** on QA's scratch merge with T2's 4889ace and T3's 2d16c26 (2026-12-06): the test passes with 75 checks, the STOP pairs included, and again on T2's bc59be7. |
| QA-P6-22 | S4 | **The lid carry has two rules.** ux §23.6 seats a carried lid when it's dropped within 30 pt of the rim, and screws it on by itself if no twist comes within 1.0 s. Architecture §15.7 seats it when it's let go past halfway along the path, and has no 1.0 s self-screw. | ux, tech-architect | Resolved by D-101: ux's rule (30 pt seat, 300 ms return, the 0.5 s self-screw after 1.0 s). AC-41.11 carries it; T2's LID-01 tests it. |
| QA-P6-23 | S2 | **The resting lid's rect took presses on the jar's glass.** From the home camera the lid rests behind and right of the jar (art's `Spot_Lid`), so its padded rect reached over the jar's. On T2's 4889ace, on the 17e (390 × 844 pt) with the lid off, the resting lid's rect was 234 × 157 pt at (234, 461) and the jar's 272 × 542 at (66, 176). `World._route_press` checked that rect before orbiting, so at (286, 537), where `hit_test()` meets the glass first, a drag carried the lid (`["opening/player", "off/player"]`, yaw stayed at −12.0) and a tap closed it (`["closing/assist", "on/assist"]`). Architecture §15.2's "the resting lid is outside the jar's rect" doesn't hold at this framing. | t2-view; tech-architect (the §15.2 line) | **Fixed** in T2's 6161283: a press in the resting lid's rect carries only when `hit_test()` there isn't the starter or the glass, and the double tap's "in the jar" uses the same answer. T2's bc59be7 also builds hit rects from the round silhouette, so the resting lid ends at x 409 on 390 pt (19 pt off-screen, as ux and art expect on the 13 Pro). QA verified on bc59be7: `int/hold_6b_input::test_lid_02_the_resting_lid_never_takes_a_press_on_the_glass` passes (7 checks). |
| QA-P6-24 | S1 | **The first lift's coach is a 280 pt card taller than the screen.** `HOLD_COACH_HELD` (ux §23.7) shows as a dark plate 280 × 1078 pt at 100% text, 1317 at 125% and 1557 at 150%, starting far above the top of the screen and covering the held jar. Its label has the right text in 2 lines. t2-view reported it first (the director, 2026-12-06). The matrix's new `held_coach` view fails on it at all 12 sizes: on 4600383 headless, for example "the coach [55,-372 280x1078] starts above the free region (top -372.0, safe top + 8 is 55.0)" on the 17e at 100%. QA's guess at the cause: 1078 / 58 characters ≈ 18.6 pt, one line height per character, so the plate kept a size taken while the wrapping label was nearly 0 wide. S1 because it covers the milestone's new view on its first use with unreadable text. A tap dismisses it. | t3-ui | **Fixed** in T3's 5153705 and 5af2c38 (the marks hug their text). QA verified on a scratch merge of 5af2c38 with QA's branch on 843cb73, headless across 4 devices × 3 text sizes: 108 views, 0 failed, 0 engine errors. The held mark is 280 × 66 pt at 100%, 102 at 125% and 117 at 150%, points at Put back, and covers 6 to 25% of the held jar's height. The windowed matrix on 10ed452 (T3's merge 49ca095) passes too: 108 of 108, 0 engine errors (§3C.9). |
| QA-P6-25 | S2 | **A carry let go at or past the mouth never screws itself on.** `World._carry_progress()` clamps at the mouth, so a finger that reaches or passes it gives `t` exactly 1.0. `JarLid.release_carry(true)` then calls `_animate(1.0, ...)`, which returns at once because `t` already equals the goal. The seat never "lands", `_screw_wait` is never armed, and the lid sits on the mouth `closing` with no holder until the pill's assist (`on/assist`). JarLid alone (QA's probe on 10ed452, stepped 4 s after the release): `carry(0.95)` and `carry(0.999)` go `on/player` after 1.78 s; `carry(1.0)` stays `closing`, `t` 1.000, events `[set]`. Through World, a real drag 20% past the mouth: "let go at t 1.000", the Bus hears only `["closing/player"]`. T2's LID-01 releases at `carry(1.0)` too, then twists and checks only that `t` stays, which passes either way. S2: ux §23.6's self screw-on fails for a natural overshoot, and 6C's feed commits on `lid_changed(on)`. | t2-view | **Fixed** in T2's c5ae709 (merged at 009fc4c): a release within 1e-5 of the mouth lands at once and arms the screw-on. T2 added `test_qa_p6_25_*` in `test_jar_lid.gd` and made LID-01 check that the wait is armed. **Verified** by QA on 009fc4c: `int/hold_6b_flow::test_ac41_11_a_carry_past_the_mouth_still_screws_itself_on` passes (10 checks), and QA's probe has `carry(1.0)` go `on/player` 1.48 s after the release (1.0 s wait plus 0.5 s screw-on, with no 300 ms carry back) |
| QA-P6-26 | S2 | **A hand twist can stop a hair from either end.** `JarLid.twist()` returns early when `is_equal_approx(to, t)`, so a `t` within 1e-5 of 0 or 1 never makes the last step. Screwing on from the seat with 40 `twist(-10.0)` calls leaves `t` at 3.7e-16: `closing`, the player still holding, no `snug`, however far the finger goes on. Over 2,000 random screw-ons from a seat (QA's probe on 10ed452), the lid never snugged in 106 with whole-pixel steps at 3× (k/3 pt), 211 with whole-pt steps and 0 with random float steps. Unscrewing, 90 and 145 of 2,000 stop short of `t` 1 with no `free` event, so no `lid_free` sound or haptic, though letting go still arcs the lid off. How often iOS touch deltas fall on whole pixels isn't measured. | t2-view | **Fixed** in T2's c5ae709 (merged at 009fc4c): `twist()` and `carry()` snap within 1e-5 of 0, 1 or 2 (`JarLid.END_EPS`) and compare exactly, as do `_move` and `_animate`. T2's `test_qa_p6_26_*` runs 2,000 seeded whole-pt and whole-pixel runs each way. It also found that a reduce-motion jump lost the seat memory, so a carry back made no `set`, and fixed that. **Verified** by QA's own probes on 009fc4c: 40 `twist(-10.0)` calls end at `t` 0, `on`, with `snug`. Over 2,000 runs each, 0 screw-ons failed to snug and 0 unscrews missed `free`, with whole-pixel, whole-pt and float steps. QA adds a World-level check with the 6C hand-feed tests |
| QA-P6-27 | S3 | **The layout driver's first sheet tap could be lost.** The 6B exit's first fresh-clone run failed `iphone_se_3 t100 feed: sheet feed did not open` on a cold first boot; 3 SE reruns and the full rerun passed (108 of 108). The driver pressed, waited 2 frames, then released. QA's repro (`--first-tap-repro`, SE at 100%, Mac estimate) shows two real OS events lose such a tap, each with the gate's exact message: the cursor moving between press and release (`heard=down,up`: BaseButton no longer counts the press as inside) and the window losing focus (`heard=down`: the Viewport drops mouse focus). A long frame doesn't: the engine caps a frame's delta at about 150 ms (QA's probe: 139 to 150 ms after stalls of 300, 700 and 2,000 ms), so a stall can't fill the 500 ms long press (`stall`: opened). The gate's logs weren't kept, so which of the two hit it isn't known. Waiting longer alone wouldn't have helped: the sheet opens in the same call as `activated`. | QA | **Fixed** in 593ad3b (42f0b59 before the rebase): the driver parses the press and the release in the same frame, so no OS event can come between them, waits on `SheetHost.current_id()` for up to 2 s, and never retries, since a retry would hide a lost tap. Each tap prints a `LAYOUT_TAP` line and the matrix a `TAPS` line. A mutant with a frame between press and release fails `test_layout_driver_taps_atomically_and_never_retries`. Fresh clone of 42f0b59, full matrix at 3 text sizes: "TAPS: 60 sheet taps, 0 opened nothing" (QA-P6-29 was its one failure). 4 fresh clones of 87f5428, the D-109 default: "RESULT: PASS (18 views, 0 failed, 0 crashed)" each, 10 taps and 0 lost each, the SE's cold first tap opening in all 4 (longest frame 133 to 144 ms). |
| QA-P6-28 | S4 | **The reference model's caps are half grams at odd keeps.** `sim.py cap_hand_feed(150, 5, 200, 200)` gives 5, 97.5 and 97.5 g; rounding each to the scale's whole grams gives 201 g, over the 200 g total, and keep 21 gives a flour minimum of 10.5 g that rounds under itself. A draft that rounded after capping would be refused at the lid (`refused` loses the whole feed). | t1-6c | Resolved by design: the draft's bounds are whole grams inside `cap()`'s, minimums up and maximums down (`feed_draft.gd`, t1-6c confirmed 2026-12-17: keep 5 gives 97 and 98 g, keep 21 needs 11 then 6, keep 33 needs 17 then 9). AC-42.4 pins the edges and the 10,000-draft fixed point. |
| QA-P6-29 | S3 | **A resume reset the layout driver's text size.** The same fresh-clone run failed `iphone_17e t150 held_coach: UiRoot.text_scale reads 1.00 after the driver set 1.50`, right after a `[timing] catch-up (main thread): 0 steps` line. The Mac window lost and regained focus, Session treats FOCUS_IN as a resume, and `UiRoot._on_session_ready()` runs `apply_settings()`, which put back the stored size. The driver set the size on UiRoot only, where the settings sheet writes the store first (`_on_text_scale_chosen`). Reduce motion had the same gap. The app is right; the driver was wrong. The run also shows real focus changes happen mid-matrix, the second of QA-P6-27's mechanisms, and the atomic tap lost none of its 60 taps. | QA | **Fixed** in 87f5428: the driver writes both into the store first. `--focus-cycle-before=<view>` sends the app-level focus pair. Headless on the 17e at 150% (Mac estimate): fixed, "LAYOUT_FOCUS_CYCLE done, text_scale now 1.50" and 0 failed; with the store line removed, the gate's exact message and 1 failed. `test_layout_driver_keeps_its_text_size_and_motion_in_the_settings_store` pinned it. Phase 8 (D-128, T1 3a92002) took the text size out of the store, and the test is now `test_layout_driver_sets_its_text_size_and_stores_reduce_motion`. |
| QA-P6-30 | S4 | **The catch-up span ends on the grid, not at the real now.** Architecture §16.5 says `to_unix` is the real time of the return, and §16.7 gives HF-06's span as 599 s. `CatchUp` sets `to_unix` to `state.sim_time_unix` after the last 60 s step (`src/sim/catch_up.gd`), so the span runs grid to grid. t1-6c found it while confirming QA's seams; QA read the code. The edges still hold: 9:00 or less always resumes, 10:00 or more always drops. HF-06's span is 540 s, and a background at grid+59 with 9:01 away drops (600 s). | tech-architect (§16.5, §16.7) | **Closed.** Accepted as D-110: the edges hold, HF-06 pins 540 s. tech-architect fixed §16.5 to §16.7 in the 6C docs catch-up (eb5c943, merged at 391275e). AC-42.3 and HF-06 use the grid spans. |
| QA-P6-31 | S2 | **The gate is red since T1's 6C contracts.** `int/ac21_haptics::test_ac_21_5_every_haptic_moment_also_makes_a_sound` fails on every run, strict or not: "haptic moments with no sound file: feed_hold (), feed_tick (), feed_target (), feed_bound (), stir_circle (), stir_done ()". bdd654d added the six moments to `Haptics.PATTERNS` (D-107), and none has a sound yet: `JarAudio.FEEDBACK` names none, and D-107's sound names (`feed_spoon`, `hooch_pour`, `feed_flour`, `feed_water`, `feed_stir`, `feed_scrape`, `scale_beep`) don't say which moment plays which, or whether `feed_bound` has a sound at all. QA's strict gate on f8cdc5d (QA's commits touch neither file): "RESULT: 867 passed, 1 failed, 3 skipped". | sound-designer and ux (the pairs), T2 (playing them), director | **Fixed** by D-111 and D-112: AC-21.5 exempts `feed_hold`, `feed_tick` and `feed_bound` by name, and pairs `feed_target` with `scale_beep`, `stir_circle` with `stir_circle_1` and `_2`, `stir_done` with `feed_scrape`, each file checked. QA's fix: see §3C.6. T2 plays them from the hand-feed view, which AC-42.18 checks once it lands. |
| QA-P6-32 | S4 | **`--qa-save-loop` never saves after a boot catch-up of 2 h or more.** `start()` calls `start_qa_save_loop()`, which turns `_process` on, but the boot catch-up then runs on the worker thread (`ASYNC_MIN_STEPS`), and `_finish_job()` calls `set_process(false)` when it ends, so `_qa_save_burst()` never runs. Found by QA's child boot (`int/hand_feed_kill`): a save seeded 1 minute old reaches `QA_KILL_SAVE saved 51` in 630 ms, one seeded 3 h old prints `QA_KILL_SAVE loaded ok=true` and then nothing for 20 s (Mac estimate). MAN-P5.4 passed on the iPhone only because its rounds relaunch at once. Debug only; no player sees it. Suggested fix: `set_process(_qa_save_loop)` in `_finish_job()`. | T1 (`game_session.gd`) | **Fixed** in 90d39c6 (merged at eb112ed, milestone `p6c_qa_child`): `_finish_job()` runs `set_process(_qa_save_loop)`. `int/hand_feed_kill::test_qa_save_loop_still_saves_after_a_worker_thread_catch_up` failed before (nothing in 20 s) and passes on the merge: the 3-hour-old save reaches `QA_KILL_SAVE saved 51` in 614 ms (Mac estimate). |
| QA-P6-33 | S3 | **6D: hooch and the scrape disagree on a light jar.** Architecture §17.2 says `pour_out()` takes the hooch first, "all of it", and also that "the total never goes under `SCRAPE_G`". Both can't hold when the jar weighs between 5 g and 5 ÷ (1 − 0.3 × `hooch`) g (up to 7.1 g at full hooch). Example: a 6 g jar at `hooch` 1 has `hooch_g` 1.8 g (`HOOCH_MASS_FRAC` 0.3), so pouring the layer leaves 4.2 g. `check()`'s floor, min(5, `jar_g(s, pour_off)`), already allows 4.2 g, so the draft and the check disagree. If the draft stops at 5 g with 0.8 g of hooch still in and `hooch_state` `poured`, the action asks to keep 5 g of a jar that holds 4.2 g after `pour_off`. `check()` passes it (`kept_g` ≤ `mass_g`), so what `Sim.feed()` does with it is untested, and the sim's mass may not equal the scale (QA reasoned this from the spec; no code exists yet). A player who keeps 6 g and leaves it two days gets there. Fix: the layer always leaves whole, and the scrape floor for starter is min(5, the jar after the hooch). EC-65 and AC-42.6 pin it. 684cc9b's `pour_out()` doc keeps both sentences, and its `check()` already uses QA's floor. | tech-architect, t1-6d | Accepted by t1-6d for `p6d_core` (2026-12-18): all the hooch goes, then the scrape, in `pour_out()`'s doc and code, with the 6 g case as T1's test |
| QA-P6-34 | S3 | **6D: `FeedRecipe.repeat()` has no rule when the water can't absorb the extra gram.** Architecture §17.4 rounds each part half away from zero and "takes any extra gram from the water first". A flour-only last feed (the crumb, 50 + 100 + 0) has no water. Example: last feed keep 101 g + 299 g flour + 0 water, scaled into 200 g, gives 50.5 and 149.5, which round to 51 + 150 = 201 g. Also, "the keep at least the scrape" contradicts "keep it all" when the jar holds under 5 g (QA-P6-33's 4.2 g). Fix: water first, then the largest flour, never a flour under 1 g, and the keep at least min(5, `avail_g`). Ask: BT-25's "within rounding" becomes measurable as "each part within 0.5 g of the exact scaled value, plus at most the 1 g correction". **Answered** by T1 in 684cc9b's `FeedRecipe.repeat()` doc, rules 4 and 5: whole grams off the water first, then the largest flour (down to 1 g), then the keep (down to min(scrape, `avail_g`)), and keep-all keeps the jar's exact grams. QA's `int/hand_feed_repeat` asserts 101 + 299 + 0 into 200 g gives 51 + 149 + 0; t1-6d ran that case headless on 684cc9b (avail 150, cap 200, scrape 5) and got `51.0 + { &"white_bread": 149.0 } + 0.0 = 200.0` (QA did not run it). | t1-6d, game-designer | Answered (684cc9b); QA's test in wave 2 |
| QA-P6-35 | S3 | **6D: the `[feed]` probe can't check PERF-6D as written.** `src/view/dev/feed_frame_trace.gd` and `device_probe.gd`:<br>1. They track the spoon, the scoop and the jug (`HandFeedProps.SCOOP`). The scoop is gone in art §24.6, so the file stops parsing when T2 drops `SCOOP`, and the four bags, which arc fastest (about 21 mm a frame, ux §25.11), are never measured against the 25 mm bound.<br>2. The trace starts on the first `hand_feed_changed(FeedDraft, ...)`, the props' entry, so a cap change between the Feed tap and the entry is never seen. PERF-6D counts from the Feed tap.<br>3. The line counts frames over 34 ms; PERF-6D's bar is 33.4 ms.<br>4. The commit frame isn't split out, so it lands in p95 and max.<br>5. `hand_feed_changed(FeedDraft)` becomes `feed_draft_changed(JarDraft)`.<br>Fix, in T2's wave 2: track every prop in `HandFeedProps` by id, start on the Feed tap, count over 33.4 ms, and print the commit frame on its own (`commit <ms>`), with the rest as today. | godot-developer (T2) | **Fixed** in T2's wave 2 view (0d2fdd6): every prop by id, the trace opens at the Feed tap, "over 33.4 ms", and `commit <ms>` on its own (the commit's flush order fixed later, QA-P6-53). The Feed tap's own frame is still not recorded: QA-P6-58 (2026-12-22) |
| QA-P6-36 | S4 | **6D: a clock set back hides the routine note.** `SettingsStore.routine_note_unix` is real time, and the note shows at most once per 7 days (architecture §17.6). With the clock set back, now − stored is negative, so the note stays hidden until the clock passes the stored time plus 7 days. A clock set a year ahead and then back hides it for a year. Fix: a stored time later than now counts as stale, so the note may show. EC-68. | t1-6d | Accepted by t1-6d for `p6d_core` (2026-12-18) |
| QA-P6-37 | S4 | **6D: two haptic moments in ux §25.11 have no id.** "The feed or adjust applied: `success`, as the lid snugs", but `Haptics.PATTERNS` has no `success`; the applied feed sends `settle` (D-083, and D-116: "FeedMoment keeps only `settle`"). `lid_snug` already fires as the lid snugs, so a third pulse there would double up. "A prop bumps the lid: one light pulse" names no moment. AC-21.5 checks names, so each needs a `PATTERNS` key and a place on D-111's silent list or a sound. sound-6d (968f256, not merged, 2026-12-18) proposes a `lid_bump` moment that plays `lid_bump.wav`, and nothing from `FEEDBACK` for `success`, since `lid_snug` sounds from the lid. QA recommends: add `lid_bump` (light) to `PATTERNS`, and keep `settle` as the applied ending's id instead of adding `success`. **Half answered** (ux 05c16c9, audio-direction §11, d4a150e): `lid_bump` is one id for the light pulse and the oak knock, as QA asked; `success` stays, haptic only, mapped to no file. Still open: `success` needs a `PATTERNS` key and a place on D-111's silent list (T2, T3), and ux to confirm the snug gives two pulses on purpose (`lid_snug`'s, then `success`). | ux-designer, T2, T3 | **Closed** by D-120: one pulse at the snug, `lid_snug`'s own, and no `success`. `lid_bump` is in `Haptics.PATTERNS` (light, 0d2fdd6). AC-42.17 and 42.18 test `lid_snug` only |
| QA-P6-38 | S3 | **6D: the architecture still gates bags on unlocks.** §17.2 says `bags` holds "the unlocked flours", HF-02 says `pick_bag()` "takes only unlocked ids", and HF-05's `blend` point is "when two bags are unlocked; a fixture". D-116 puts all four bags on the counter from the first feed. Built to §17.2, a first feed would show one bag and `blend` would fail without a fixture. AC-42.28 tests D-116. 684cc9b's `Session.counter_bags()` is the call to check. | tech-architect, t1-6d | Accepted by t1-6d for `p6d_core` (2026-12-18): `counter_bags()` returns all four |
| QA-P6-39 | S3 | **6D: the commit's QA line prints whole grams.** `hand_feed_flow.gd` and `hand_feed_qa.gd` print `kept=%d flour=%d water=%d` from `roundi()`, and HF-07c parses them with `is_valid_int()`. With exact grams (HF-09), a whole-feed load of 49.37 g never equals the line's 49, so HF-07c would count every whole load as a mix. Fix (T3, wave 2): print each part so it round-trips a 64-bit float, one `flour.<id>=` per bag. QA's parser moves to floats and compares with `==`. | T3 | **Fixed** in T3's counter (2e9022d): `HandFeedFlow.qa_grams()` prints `kept=%.3f`, one `<flour_id>=%.3f` per bag and `water=%.3f`. HF-07c parses floats (`is_valid_float()`) and compares each part within the printed precision (`_tolerance()` in `test_hand_feed_kill.gd`), not with `==` |
| QA-P6-40 | S3 | **6D: the lid-on save leaves the commit frame (D-116), and HF-07c's kill window must follow it.** HF-07c kills 0 to 6 ms after `QA_HAND_FEED commit`. With the save a frame or more later, every kill lands before the write, the "at least one whole load" check fails, and the test can't see a torn write. Ask (T1): print `QA_HAND_FEED saved` after the deferred write, in debug builds only. QA then spreads the kills from the commit line to 10 ms past the saved line. All or none must still hold. A kill between the apply and the deferred save loses the feed, and that's accepted as "none" (EC-69). | t1-6d | Accepted by t1-6d for `p6d_core` (2026-12-18) |
| QA-P6-41 | S2 | **The phase branch's gate is red since 946d538.** The scientist's merge made `sim.py trace` write T27 to T31 and a new manifest, and `tests/golden/reference_traces` holds 26. `run.sh`'s golden-fresh lint runs that trace and `diff -rq`, so it fails on every run. QA ran the same commands on ddd1f6b (2026-12-18): "wrote 31 traces, 4619 rows"; `diff -rq` shows `T27.json` to `T31.json` only in the fresh folder and `manifest.json` differing. Copying them in alone fixes the lint, but then DIFF-01 fails until T1's core implements spec §22: "DIFF-01: 26 of 31 traces match", first misses T27 h0 `starved_h` 3.26 against 0, T28 h0 `dormant` (dry) against `freshly_fed`, T30 h3 `since_feed_s` 10800 against 0. **Fix (QA's bfc6679 and 8cabb14, merged at 750d165):** the five traces and the v1.3 manifest are in, and DIFF-01 replays the 26 traces the GDScript sim's spec covers and names T27 to T31 as waiting for T1's `p6d_core` (`T1Api.landed()`), with no skip. QA ran `tests/run.sh --strict -- --filter=golden` on 8cabb14: "DIFF-01: 26 of 26 traces match", "RESULT: 2 passed, 0 failed, 0 skipped", "PASS lint golden-fresh", "RUN: PASS (godot 2 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", exit 0. With `QA_FORCE_MILESTONES=p6d_core` the same run reads "DIFF-01: 26 of 31 traces match" and fails, so the switch is live: T1's `p6d_core` merge must pass DIFF-01 at 31. | QA, t1-6d, director | Fixed (750d165) |
| QA-P6-42 | S3 | **6D: `apply_op(stir_to)` with 0, a negative amount or NaN marked the jar stirred.** An untouched jar became an adjust that resets its rise. | T1 | Fixed in `p6d_core` (732449e, 50a7a41) |
| QA-P6-43 | S3 | **6D: `set_band(NaN)` stored NaN** (`clampf` passes NaN through), which would reach the band and the visuals. | T1 | Fixed in `p6d_core` |
| QA-P6-44 | S3 | **6D, latent: a jar over 200 g with hooch too thin to show got `REASON_MASS` on every commit.** | T1 | Fixed in `p6d_core` |
| QA-P6-45 | S3 | **6D: the adjust journal line couldn't tell `_OUT` from `_OUT_STIR` from the action alone.** | T1 | Fixed (t1-6d's option C: the Session reads `stirred` from the open draft). Pinned in `test_hand_feed_adjust.gd` (a935da6) |
| QA-P6-46 | S3 | **6D: the built counter's free region is 31 pt shorter than ux §25.3.** Layout matrix, 100% text, Mac estimate: SE 3 y 156 to 507 (351 pt, §25.3 382), 17 Pro Max y 198 to 762 (564 pt, §25.3 595). The bottom, the plate's top and the bar's bottom match. The built plate is 72 pt with 1 line and about 120 with 3, against ux's 64 and 89. Art's composition rules were sized on 382 and 595 pt | ux, art | **Decided A** (coordinator, 2026-12-19): §25.3 takes the measured regions (300 pt floor kept). Art's re-measure (74c493b) failed rule 2 on the SE at 40%, so the jar is framed at 40% of the region but at least 160 pt tall (T2's `COUNTER_MIN_PT`): SE 45.6% with the highest prop at y 206, Pro Max 40% with it at y 302.5 (Mac estimates). `layout_capture.gd` asserts the tops 156 and 198 (b384e53), and since bc9433e the jar share within 1 point and the highest prop within 3 pt. On 16bf3bf: SE 45.6% and y 206.2, Pro Max 40.0% and y 302.7, "RESULT: PASS (18 views, 0 failed, 0 crashed) Mac estimate" |
| QA-P6-47 | S3 | **6D: an adjust that lands with milestone lines toasted the wrong line.** `UiRoot._present_adjust()` showed the last journal line appended, so an adjust that also wrote unlock or lesson lines toasted "New spot: a proofing box" instead of "Poured out 40 g." Found by `test_hand_feed_endings.gd::test_an_adjust_shows_its_line_as_a_toast_and_no_result_card` on the at_peak fixture | T3 | Fixed in 84cb207 (toasts `ActionResult.journal_entry`) |
| QA-P6-48 | S4 | **Test runs from two worktrees at once share `user://`** (same project name). Once, `test_qa_save_loop_still_saves_after_a_worker_thread_catch_up`'s child loaded another run's `save.tmp` (count 62) from the QA folder. Likely a collision, not a product bug: it passed in the run before | QA | **Fixed** in 9696656: `run.sh` gives each checkout its own `user://` (R-11), with no `override.cfg` |
| QA-P6-49 | S2 | **`--strict` failed on leaks at exit from 1eafd00 on.** 366 ObjectDB instances, 224 resources and 39 DummyTexture RIDs in a full run. The cause was QA's `test_hand_feed_mold.gd`: a `static var` cache of `StarterState`s kept the GDScript graph alive at exit, even when the test never ran (bisect in §3C.11) | QA | **Fixed** in 823eaea (an instance var). The engine's stdout leak line also hid `RESULT` from `run.sh`, fixed in 65b154f (R-6c) |
| QA-P6-50 | S3 | **The counter's hold buttons didn't ease into the limits.** `HandHold` poured at 30 g/s right up to the stop. ux §25.11: the rate eases to 3 g/s over the last 10 g (5 g for the scrape), and §25.8 says the hold buttons stop the same way as the gestures | T3 | **Fixed** in 60e2f77 (`HandHold.eased()`, the same constants as T2's view), merged at 663ef70 (D-123). QA's `int/hand_feed_limits` (e48fbec) runs the buttons to both stops |
| QA-P6-51 | S4 | **The usual-range edges failed after a pour-out.** A pour-out from 150 g to 50 g keeps 50.00000000000001 g, so 50 g of flour read "Small feed" under a plate that says "1 : 1 : 1 · 100% water", and a 10 g keep (9.999999999999998 g) made 1:10 read `big_feed`. Spec §22.7's edges are inclusive | T1, scientist | **Fixed** with one absolute 1e-9 (`FREE['usual_eps']` in cff6510, `SimConstants.USUAL_EPS` in 86f049b); QA regenerated the golden manifest and the free-feed table in 50d1a25 (D-123). The test (142429a, in `int/hand_feed_plate`) waited on side branch `qa-6d-p6-51` and merged with the fix at 303d790 |
| QA-P6-52 | S4 | **`feed_pace` counts one jar region change on every run.** `FeedFrameTrace` counts `jar_region_changed` until the props' exit ends, so it also counts the main region coming back when the counter closes after the ending (logged at 23,929 ms, after `applied`, with none during the feed; 2026-12-19, Mac estimate). PERF-6D's "0 region changes" can't pass as written | t2-smooth (`feed_pace.gd`) | **Fixed** in f32a02b: `FeedFrameTrace` counts region changes only until `hand_feed_ended`, in `feed_pace` and `DeviceProbe`. QA's paired commit sets `REGION_CHANGES_MAX` back to 0, and `perf_6d_mac.sh` reads 0 in both modes (Mac estimate) |
| QA-P6-53 | S3 | **The device's `[feed]` line says "commit n/a" on every applied feed** (iPhone 13 Pro (device), build 5278b89, 2026-12-19, both caps). PERF-6D point 5, the commit frame on its own, can't be read. The Mac's `feed_pace` reads it (51.6 to 54.0 ms, Mac estimate), so the gap is in `DeviceProbe`'s path: it calls `mark_commit()` in `_on_hand_feed_ended` and flushes the trace from `_process` (`device_probe.gd` line 95) once the props stop showing. Whether that flush, or something else, runs before the next `_on_post_draw` records the commit frame is not checked | t2-smooth | **Fixed** in 79bb4fb (merged at 3446069): `DeviceProbe._process` holds the flush until the commit's frame is drawn and recorded (away from the counter the ending arrives in World's `_process`, just before the probe's). **Verified on the device:** iPhone 13 Pro (device), build 87963b3, 2026-12-22, the applied crumb feed's line reads "commit 108.3 ms, staged yes". That number is QA-P6-57 |
| QA-P6-54 | S4 | **2 to 6 "Image format RGB8 not supported by hardware, converting to RGBA8" warnings per feed on the device**, new in 6D (iPhone 13 Pro (device), build 5278b89, 2026-12-19). Each is a format conversion at run time. No frame went over 33.4 ms in the same feeds | t2-smooth | **Fixed** in 79bb4fb: the cut's frame (an opaque viewport reads back as RGB8) is converted to RGBA8 before upload, in `WorldView.cut_texture()`. **Verified on the device:** 0 "RGB8 not supported" warnings in either log of build 87963b3 (iPhone 13 Pro (device), 2026-12-22). The conversion is the same CPU work as before, now in the commit frame of a staged feed (QA-P6-57) |
| QA-P6-55 | S4 | **Proposal: the device probe prints the starter's `crumb` and `liquid`.** PERF-6D point 7 needs a feed that ends with `crumb` above 0.35, so the lumps' hashing is on. Neither the `[feed]` line nor `[render] main` prints it, so the crumb run's lines (build 5278b89, 2026-12-19) can't show the case was exercised, and point 7 rests on the user's word. Proposed: `DeviceProbe` appends `crumb %.2f liquid %.2f`, read from `world.jar.visuals` (`jar_view.gd`'s `VisualParams`), to `[render] main` and to the `[feed]` line when it flushes. On `[feed]`, put it after `GPU ...` so `tests/perf/feed_pace_line.gd` parses the line unchanged (the GPU field takes the rest; QA would add the two fields to the parser in the same merge) | t2-smooth | **Done** in 79bb4fb: `crumb` and `liquid` on `[render] main` and at the end of `[feed]`, after `GPU`, and `feed_pace_line.gd` reads them. **Verified on the device:** build 87963b3's crumb feed ends "GPU n/a, crumb 0.99 liquid 0.00" (iPhone 13 Pro (device), 2026-12-22), so point 7's lumps were on in that run |
| QA-P6-56 | S3 | **D-124 risk, read from the code on f762797 before T1's build: a touch mid-feed would drop a 120 feed to 60.** `GameSession.on_frame_cap_held()` sets `Engine.max_fps = active_fps()` (60) every time any source takes a hold. UiRoot takes `legacy` on a touch-down (`interaction_started`), so if D-124's 120 is set only at the Feed tap, the first touch on the counter changes the cap: PERF-6D point 2 fails and the feed's smoothness drops mid-pour. No headless test can see it today: headless Godot reports no screen rate, so the feed cap there is always 60 | T1 | **Fixed in T1's 122ccd3** (merged at ab7c8b6). The `ui` hold at the Feed tap opens the feed window, and every hold inside it, the legacy pair's included, gets `feed_fps()`; the window closes when neither `ui` nor `view` holds. Verified by `int/ac23_feed_rate` test b (EC-73): a real touch-down inside the feed keeps 120, and a mutant that gives 120 to the `ui` hold only fails it ("expected 120, got 60"). On the device: MAN-P6D.9 step 5. Partly seen on build 87963b3 (iPhone 13 Pro (device), 2026-12-22): the crumb feed, done by hand with its own pours and drags, held "cap 120 26.8 s" with "cap changes 0". Step 5's taps on the hold buttons during a normal feed didn't run, and move to Phase 7 (D-125) |
| QA-P6-57 | S3 | **The commit frame took 108.3 ms on the device** (iPhone 13 Pro (device), build 87963b3, D-124's own build, 2026-12-22: "commit 108.3 ms, staged yes" on a dry crumb feed, about 50 g kept, 100 g flour, no water). PERF-6D point 5 makes a commit frame over 50 ms an S3. At 120 it is one hitch of about 13 refreshes, as the lid goes on.<br>**What the frame holds** (read from the code on 2564509): the first frame drawn after `Bus.hand_feed_ended(&"applied")`.<br>- `HandFeedFlow._commit()` (`src/ui/feed/hand_feed_flow.gd`): `Session.preview_feed()`, the result's plate forecast (`FeedPlanner.preview`, `Forecast.peak_window`), then `Session.apply()`.<br>- Inside `apply()`: `PlayerHistory.record_action()` (`src/sim/player_history.gd` line 174) sets `feed_ref_at_peak_s` from `Forecast.reference_at_peak_s()` (`src/sim/forecast.gd`), up to 2,880 steps (48 h) of `StateDeriver.derive()` and `Sim.step()`. It stops early only at the peak, or for moldy or empty. A crumb derives `dormant` and never peaks, so it runs all 2,880 and returns -1.<br>- Because the feed was staged (the jar wasn't on the counter), `WorldView._on_hand_feed_ended()` (`src/view/world.gd`) takes the cut branch: `_on_cut()` reads the whole screen back from the GPU (`get_viewport().get_texture().get_image()`, which waits for the GPU), `WorldView.cut_texture()` converts it to RGBA8 and uploads it (QA-P6-54's fix), then `_unstage_counter()`, `_finish_move()` and `_set_wall_textures()`, whose `JarView.set_wall_textures()` calls `load()` on 4 wall textures (cached, unless they were freed while staged: not checked).<br>- Not in it: the deferred save runs at the start of the next frame (`GameSession._defer_save()`), and the result card's `feed_compare()` runs 0.6 s later (`UiRoot._on_hand_feed_ended`, `HAND_SETTLE_DELAY_S`). PERF-6D point 5's old wording ("apply, the deferred save's frame, the result's forecast") was wrong on both, and §7 now says what the frame holds.<br>**Where the cost most likely is.** Mac estimates, Apple M4, headless, on 2564509, from a scratch timing test QA ran and didn't commit (medians of 9 runs, spelt flour, the mature fixture):<br>- T1's sim, the largest share QA could measure: the crumb's `apply()` took 34.6 ms (34.3 to 34.9), and 34.1 ms of that is `reference_at_peak_s()` alone. Its `preview_feed()` took 0.04 ms (a dormant jar returns early). For comparison, a 50 + 50 + 50 g feed took 4.3 ms in `apply()` (it peaks early, so the loop stops) and 10.0 ms in `preview_feed()`. How much slower the A15 runs this wasn't measured.<br>- t2-smooth's staged ending: only the RGBA8 convert could be timed headless, 1.6 ms for a 1170 × 2532 image. The readback's wait for the GPU and the upload have no number anywhere, Mac or device.<br>- A normal feed at the counter, windowed: `tools/qa/perf_6d_mac.sh --modes=hand` on 2564509 read "commit 38.4 ms" with "staged no" (Mac estimate, about 50 + 50 + 50 g).<br>So the crumb pays about 30 ms more sim work than a normal feed on the Mac, and the staged cut adds a readback that no run has measured. QA expects both to matter on the A15, but neither share has been measured there.<br>**To split it on the device:** a crumb fed with the jar on the counter ("staged no") shows T1's share, and a normal feed away from the counter shows the cut's.<br>**Suggested fixes (QA changed no code):**<br>- T1: skip the reference run for a state that can't rise without water (`Sim.is_crumb(after)`, if the scientist confirms a crumb at 22 °C never peaks, spec §22.4), or compute `feed_ref_at_peak_s` off the commit frame, the same lazy way as `feed_compare()`. Either way DIFF-01 and the vectors must not change (`rule_warm_and_quick` reads the field). Any feed that peaks late, or not at all within 48 h, pays the full loop today.<br>- t2-smooth: measure the cut on the device. If it costs, take the cut's frame without a synchronous readback (for example a copy of the last drawn frame kept on the GPU), or cover the switch with a plain fade. | t1-core, t2-smooth | Open (2026-12-22). This is point 5's first device number, for a staged crumb, so its bar from now on is 130.0 ms (108.3 plus 20%). A normal feed at the counter has no device number yet (OD-68). **Routed (D-126):** t1-core moves `Forecast.reference_at_peak_s()` off the commit frame for every feed (no science change; the scientist confirms the journal and forecast come out the same), and t2-smooth takes the cut. OD-68 accepted: 130.0 ms for this case, and the 50 ms S3 line with Phase 7's goal under it.<br>**Phase 7 wave 1, the cut (t2-smooth 8716831, merged in 7c3676b):** `WorldView._on_cut()` copies the last drawn frame on the GPU (`RenderingDevice.texture_copy`) instead of reading it back; the readback stays only where there is no RenderingDevice. t2-smooth's Mac estimates: the cut's frame 6.03 to 6.57 ms median by readback, 0.01 ms by the copy (`cut_timing`, 20 rounds at 120); a staged feed's commit frame 46.9 ms before, 17.0 ms after (a second run 33.1 ms); `perf_6d_mac.sh` still passes (hand commit 17.7 ms, assist 20.0 ms). The `[feed]` line now carries `begin cut` and `end cut` with their parts, and QA's gate reads them (`feed_pace_line.gd`) and fails a cut `on cpu` (`test_perf_6d_mac_reads_the_tap_and_cut_fields`, 24 checks). QA's own rerun of `perf_6d_mac.sh` on 86e3b89 (2026-12-22, Mac estimate) failed on cadence only (86% and 90% of frames in one refresh) while the Mac's load average was 8.6 from other work, so it isn't counted either way; its feed isn't staged, so both cuts read "none".<br>**The sim half (t1-core 4cdf924 on `t1-p7-wave1`, reported 2026-12-22, not merged or checked by QA yet):** `apply()` and `preview_feed()` move their forecasts to worker threads; Mac estimate headless, a crumb's `apply()` 0.42 ms (was 34.6). The lid-on save then waits up to 4 frames (`GameSession.SAVE_WAIT_MAX_FRAMES`), so a kill in those frames loses that feed, like the commit frame (D-121). QA's `settle_save(5)` and HF-07c's wait for "QA_HAND_FEED saved" (`STEP_WAIT_MS`) both allow it.<br>Stays open until the iPhone reading (wave 2): a staged crumb under 130.0 ms, with both cuts "on gpu".<br>**2026-12-26, 90abb80 (iPhone 13 Pro (device)):** a staged normal feed's commit frame took 21.0 ms, with both cuts "on gpu" (0.91 and 0.45 ms). The staged crumb hasn't been measured again, so this stays open |
| QA-P6-58 | S4 | **The `[feed]` line never records the Feed tap's own frame**, so PERF-6D point 3's "the entry's first draw counts" isn't read. `DeviceProbe._on_feed_draft_changed()` creates the trace in the same frame that `WorldView` begins the feed, and `FeedFrameTrace.record()` (`src/view/dev/feed_frame_trace.gd`) only stores the start time on its first call. So that frame's interval is in neither "entry max" nor the stats. On a staged feed it holds `WorldView._stage_counter()`'s `_on_cut()`, the same GPU readback as in QA-P6-57, plus the props' first setup. On build 87963b3 (staged, 2026-12-22) "entry max 12.0 ms" covers the second frame on. Fix: start the trace from the probe's previous post-draw time (`DeviceProbe` keeps it in `_last_us`), so the first `record()` measures the tap's frame, or print it on its own as `tap <ms>`, the way `commit` is. Check `feed_pace` for the same gap | t2-smooth | **Fixed on the Mac in 8716831 (merged in 7c3676b):** the Feed tap's frame is recorded as `tap <ms> ms` (`tap n/a` when there is no previous frame), kept out of every statistic, in both DeviceProbe's and `feed_pace`'s line (t2-smooth's `test_qa_p6_58_the_tap_frame_is_recorded_apart`). QA's parser reads it as `tap_ms` and the Mac gate prints it. t2-smooth saw it vary from 17.8 to 99.8 ms on the Mac (17.8, 67.6, 99.8, 20.4, 22.7), so it is a watch item in the wave 2 device reading, not a bar. Routed to t2-smooth (D-126); closes when the device line shows it. **Closed, 2026-12-26:** the phone's line reads "tap 74.5 ms" (90abb80, iPhone 13 Pro (device)) |

### 3C.6 6B and 6C: what QA still needs from the specs

**6B** (asked of ux and tech-architect): **all answered** (ux §23, architecture §15, D-096, D-099). AC-41 now carries the numbers.
- **Double taps:** ux §23.2 and architecture §15.2, with t2-view's answers on the edges: 10.0 pt counts as a tap (QA-P6-20), a second press during `lifting` puts the jar back and one during `setting_down` lifts it again when both presses are on the jar and holding is allowed, and a STOP press breaks a pair (QA-P6-21).
- **Numbers to measure:** ux §23.2 to §23.6 and architecture §15.3 to §15.7, with D-101 picking one where they differed (QA-P6-16 to 22). All are placeholders until the user tries them on the iPhone 13 Pro.
- **One-handed zoom:** a tap sets the look point, then Closer (ux §23.4): 300 ms steps, recentering past 1.05× (D-101).
- **Seams, agreed with t2-view (2026-12-06):** `WorldView.hold` (`JarHold`: `state`, `turn_deg`) and `WorldView.lid` (`JarLid`: `state`), `jar_hit_rect()`, `lid_hit_rect()` and `lid_rest_hit_rect()` (viewport units, each padded 8 pt, empty when absent), and `OrbitCamera.now_ms: Callable` so scripted taps hit exact milliseconds. `World` handles `APPLICATION_PAUSED` and `WM_CLOSE_REQUEST` in its own `_notification`.
- **Seams, agreed with t3-ui (2026-12-06):** `Hud.hold_bar` with `button(id)`, `Hud.is_holding()`, `Hud.lid_pill`, `InspectSheet.hold_chip` and `UiRoot.hold_coach`. The layout matrix opens the held and lid-off views through the Bus, so no debug hook is needed.
- **Still open:** the user's feel pass on the iPhone (the times may move), art-director's close-up review on the device (MAN-P6B.4), and PERF-6B on the device.

**tech-architect's test ids (9630b11)** map onto the rows as follows:
- AC-41.1: HOLD-08
- AC-41.3: HOLD-05 and HOLD-06
- AC-41.5: LID-01
- AC-41.6: HOLD-03 and HOLD-04
- AC-41.7: HOLD-01
- AC-41.8: PERF-6B and PERF-6B-mac
- AC-41.10: HOLD-01 and HOLD-07
- AC-41.11: LID-01 and LID-02
- AC-42.1: BT-21 and HF-14
- AC-42.2: HF-07, HF-07b and HF-12
- AC-42.3: HF-06, HF-06b, HF-06c and HF-08
- AC-42.4: HF-01 and HF-02
- AC-42.5: HF-03, HF-04, HF-09, HF-11 and HF-15
- AC-42.8: HF-06d, HF-10 and HF-13
- AC-42.12: HF-11 and HF-14
- AC-42.14: HF-05 and HF-08
- AC-42.15: HF-07c
- AC-42.19: PERF-6C

QA asked for seven more. All are in (tech-architect abf617b, architecture §15 and §16; the scientist f1b0026 and 085c321), none merged yet:
- HF-07b: a real child-process kill at each step. A debug-only `--qa-hand-feed=<step>` (T1 parses it and keeps its own save folder, like `--qa-save-loop`; T3 drives the flow with the assists, prints `QA_HAND_FEED at <step>` and idles). QA writes the test.
- HF-07c: with `--qa-hand-feed=commit` the child prints `QA_HAND_FEED commit` just before `apply()`, and QA kills it 0 to 6 ms later. `apply()` saves before it returns or emits, as one payload written to save.tmp and renamed over save.json, so every load shows the whole feed or none of it, with 0 quarantined.
- HOLD-08 (the BT-20 method) and PERF-6B-mac, a Mac estimate held at full zoom.
- The double tap during orbit inertia (§15.2): each press is judged once, at its own press, against that frame's rect, and the first press stops inertia, so a jar that is still turning lifts. In HOLD-03. The Inspect, then "Pick it up" path is in HOLD-05.
- The window's real edges (§16.5): 9:00 or less always resumes, 10:00 or more always drops. The span runs grid to grid (QA-P6-30, D-110): HF-06 pins 9:00 at grid+59 (span 540 s), 10:00 at grid+0 and 9:01 at grid+59 (span 600 s, drops). HF-06b pins a clock set back (a hold keeps the feed) and a reanchor (drops it).
- HF-01's sweep: `sim.py caps --seed N --count M` and `caps --in FILE` (085c321). It checks itself, and seed 1 with 10,000 cases caps 5,748. Compare with DIFF-01's tolerance (1e-9 relative + 1e-12); the whole-gram half is exact. FeedBounds repeats the reference's float operations in the same order (§16.2).
- Golden traces T25 (5/97/98, then 100/50/50) and T26 (25/13/12, then 10/20/20), 48 h each from MATURE (f1b0026), so DIFF-01 covers both totals' edges. T01 to T24 stay byte-identical. QA's trace refresh merges with f1b0026, or lint golden-fresh goes red.

**6C: the four open items are answered** (architecture §16, D-107; T1's contracts merged at bdd654d):
- **One commit point:** `close_lid` moves to `done`, then `Session.apply(draft.to_action())` runs once, on `lid_changed(&"on", ...)` with cause `player` or `assist` (§16.5, D-106). HF-09 and HF-15 test it (AC-42.5).
- **Named stop points:** `--qa-hand-feed=<step>` stops the flow at any of `FeedDraft.STEPS`, and `--qa-hand-feed=commit` just before `apply()` (AC-42.2, AC-42.15).
- **Nothing on disk before the lid closes:** the draft lives only in `HandFeedFlow`'s memory (ADR-018). The check is the save and settings bytes against a control run (HF-05, AC-42.14).
- **No timer to fake:** the 10 minutes are `FeedDraft.survives_resume()` on Session's own catch-up span, so a FakeClock drives it through `on_background()` and `on_resume()` (HF-06, HF-06b, AC-42.3). The span runs grid to grid (QA-P6-30).

**6C seams, agreed 2026-12-17** (QA's messages; each owner confirmed or named its own):
- **t1-6c (confirmed):**
  - `--qa-hand-feed=<step|commit>` in DevFlags, debug only, with its own save folder `user://saves_qa_hand_feed`. Session only loads, catches up and autosaves there, so QA seeds it before spawning. A value outside `FeedDraft.STEPS` plus `commit` parses to `&""`. T3 reads it through `Session.qa_hand_feed_step()`. The seeded save must hold a named, adopted starter, not empty, not moldy, not a first run: a first run starts the B1 demo and `begin_hand_feed()` refuses. Then the driver prints `QA_HAND_FEED refused <reason_key>` and idles (T1 asked T3), and the kill test fails on that line instead of timing out.
  - Whole-gram bounds inside `cap()`'s (QA-P6-28), with T1's own fixed-point test.
  - `Session.get_last_catch_up()` returns the resume's `CatchUpResult` (`from_unix`, `to_unix`, `reanchored`) right after `on_resume()`.
  - `begin_hand_feed()` and `feed_draft_visuals()` write nothing.
  - **In T1's core (4494ac7, merged at eb112ed):** `DevFlags.qa_hand_feed`, `QA_HAND_FEED_SAVE_DIR` exactly `user://saves_qa_hand_feed`, and `Session.qa_hand_feed_step()`, which T3's driver reads (`&""` in a release build). A named, adopted save boots with no tour or demo. Two things can still put a card up: a boot catch-up of 24 h or more (the notifications offer and the away moment), and the 6B hold coach and invite until their seen flags are set. So HF-07b seeds the save within minutes of the real now. Since 90d39c6 `--qa-hand-feed` has its own `settings.cfg` in that folder, which QA seeds with the seen flags. `--qa-save-loop` still reads the Mac's shared one, so the seam test puts its bytes back.
  - **A milestone for the child runs:** `p6c_qa_child`, landed in 90d39c6 with both the QA-P6-32 fix and the folder's own `settings.cfg` (`GameSession.QA_HAND_FEED_SETTINGS`, `user://saves_qa_hand_feed/settings.cfg`). HF-07b, HF-07c and QA-P6-32's test require it. HF-07b seeds that `settings.cfg` with the seen flags.
- **t3-6c (confirmed):**
  - `UiRoot.hand_feed_flow()` always returns the `HandFeedFlow` node: `is_active()`, `draft` (null when no feed), `step`, and `ending_count`, the `hand_feed_ended` emits so far.
  - `UiRoot.step_panel` (`HandStepPanel`): `action_button`, `do_it_button`, `next_button`, `back_button`, `close_button`, `more_flour_button`, `shown_prompt_key`, `shown_note_key`, `readout_label`.
  - FeedSheet: `by_hand_button`, `do_it_for_me_button` (the same node as `done_button`) and `last_time_row`.
  - `flow.hold.now_ms` (HandHold), for scripted holds.
  - The driver (`src/ui/feed/hand_feed_qa.gd`, 4f01897, merged at 50b2436) runs only when `Session.qa_hand_feed_step()` returns a step: it opens the sheet, presses By hand, then "Do it for me" on each step. Its lines are final (t3-6c, 2026-12-17), each one `print()` from column 0, grams `roundi()`: `QA_HAND_FEED at <step> kept=<g> flour=<g> water=<g>`; `QA_HAND_FEED commit kept=<g> flour=<g> water=<g>` just before `Session.apply()`; `QA_HAND_FEED applied` only if `apply()` returned ok; `QA_HAND_FEED refused <reason_key>` (`REASON_NOT_READY` after 30 s); `QA_HAND_FEED stuck at <step|sheet>` after 10 s without a move. HF-07b and HF-07c fail a round on `refused` or `stuck` and print the line. The lid steps need T2's World to answer `lid_requested` headless, so both run on a build with T2's 6C merge; with T1's contract stub the driver sticks at Stir (the stub's `apply_input` returns 0).
  - `hand_feed_ended` fires exactly once per feed, and `applied` only after `apply()` returns.
- **t2-6c (confirmed):**
  - `WorldView.hand_feed_active()` and `WorldView.shown_visuals()`, what `jar.apply_visuals` got last (HF-12).
  - `WorldView.hand_feed` (a `HandFeedView` node, "HandFeed"), its props under "HandFeedProps" (`hand_feed.props`), and `WorldView.prop_rect(id)` in viewport units, padded 8 pt like `jar_hit_rect()`, for `scale`, `bowl`, `flour` (the canister), `scoop`, `jug`, `spoon` and `band`; `Rect2()` when hidden or outside a feed.
  - `HandFeedView.now_ms` for holds, pours and stir circles. A stir circle counts by angle around the jar's screen center, so a scripted drag of 3 full turns gives 3 `stir_circle`.
  - Gestures only send `hand_feed_input`; the view keeps T3's draft read-only.
  - During a feed, `jar_hit_rect()` and the hold state still read, and the camera has a feed mode: no orbit, no pinch, no idle return, and a double tap does nothing (AC-42.16).
  - `lid_changed` causes: an ending's close is `auto`, an expired or dropped feed's is `snap` (HF-15).
  - `WorldView.staged_place()`: `&"counter"` while a feed away from the counter is staged, `&""` otherwise; `WorldView.place` stays the real place (AC-42.17).
  - **The props' budget (T2 raised it, D-112 settled it):** art's props are 7 meshes plus the scale's Label3D, 8 draw calls and about 2,300 triangles. AC-42.19 takes art's built numbers when `kitchen_props.glb` merges; the limits that bind are the feed set under 16k triangles with either cover and the iPhone frame time.
  - **The sounds (t2-6c, 2026-12-17):** one beep per target, from the feedback id: T3's `HandFeedFlow` sends `Bus.feedback(&"feed_target")` whenever the scale reaches the target (button, assist or gesture), and `JarAudio.FEEDBACK` maps it to `scale_beep`. The view never sends `feed_target` or `feed_bound` and never beeps at a target. It beeps once more per Flour and Water step, at the tare (the reading holds `TARE_S` 0.4 s, then zeroes, ux §24.3). It plays `stir_circle_1` or `_2` for every 0.25 of stir and `feed_scrape` at stir 1, from the grams moving, whatever moved them. So `feed_target` plays from the feedback id, not the view as D-112 words it; T2 flags that to the director. AC-21.5 passes either way, and AC-42.18 counts one target beep and one tare beep per gram step.
- **QA's own (done):** `tests/lib/qa_child.gd` boots the game itself. `QaChild.spawn_game(args)` starts `main.tscn` headless through `OS.execute_with_pipe` (non-blocking), and `read_until(child, prefix, wait_ms)` drains its stdout and stderr until a line begins with `prefix`, so HF-07b can wait for `QA_HAND_FEED at <step>` and then `kill_hard()`. It refuses to boot without a flag that picks a QA save folder (`--qa-save-loop`, `--qa-hand-feed=<step>` or `--fixture=`), so a QA run never touches the real `user://saves`. The child shares the test's `user://`, so the test seeds its folder directly, and puts `settings.cfg` back afterward. `tests/integration/test_hand_feed_kill.gd` proves the seam with `--qa-save-loop`, and holds HF-07b and HF-07c since T3's driver and T2's view merged.
- **A milestone for T1's core (landed at eb112ed):** QA's 6C core tests require `p6c_core` (added to `tests/lib/t1_api.gd`), which T1 adds to `Milestones.LANDED` in the commit that makes `begin_hand_feed()` and `survives_resume()` real. Until then they skip, so the plain gate stays green and `--strict` waits on them.

**QA's draft property tests (on T1's 4494ac7, run in a scratch clone):** `tests/property/test_prop_hand_feed_draft.gd`, gated on `p6c_core`. HF-A: 2,000 random walks per gate (`seeds()` × 20) over jars of 0.1 to 400 g, hooch, fractional holds and back steps. Next is always reachable, and what it allows applies the shown flour and water exactly, keeps the shown grams (or, for a whole jar whose weight isn't whole, the jar's exact weight, never more), passes `FeedBounds.check()`, and shows a total of 50 to 200 g. HF-B: "Do it for me" on Discard, Flour and Water for 2,430 cases (27 jars, 5 hooch levels, 3 tiles, 3 presets, pour or not): each target is the plan's grams half away from zero (D-109), the scale lands on it, and Next follows. Both pass on 4494ac7. Mutants in the scratch clone: `_flour_cap()` with `ceilf` fails HF-A in 441 of 2,000 walks ("applies flour 97.950 ... the scale showed 98"), `_k()` without its clamp fails it in 35, and a water target with `floorf` fails HF-B in 810 of 2,430 ("target_g() is 34 for the plan's 34.80 g").

**QA-P6-31's fix (D-112):** `test_ac21_haptics.gd` lists `feed_hold`, `feed_tick` and `feed_bound` in `SILENT` (each still checked to be a haptic moment, and to have no `JarAudio.FEEDBACK` entry, so `feed_tick` never plays `ui_tick`: t2-6c's ask), and `feed_target`, `stir_circle` and `stir_done` in `HAND_FEED_SOUNDS` with their merged files, each checked to exist.

**HF-07b and HF-07c (2026-12-17):** first run ahead of the merge in a scratch clone of T2's 5ea5680 with T3's 54d7b6a on top, then on the phase branch after both merged (cfae087, 50b2436), in `tests/integration/test_hand_feed_kill.gd`. Both are gated on `p6c_qa_child` and on T3's driver and T2's `HandFeedView` being present. On the rebased branch, `tests/run.sh -- --filter=hand_feed` gives "RESULT: 69 passed, 0 failed, 0 skipped" (Mac estimate).
- **HF-07b, 82 checks:** the real game boots headless with `--qa-hand-feed=<step>` on a seeded named, adopted MATURE save 1 minute old (hooch 0.5 for the hooch step), and T3's driver prints `QA_HAND_FEED at <step>` for each of the 8 steps. After the SIGKILL the folder loads with 0 quarantined, only the usual payload keys, no `last_feed`, the jar's weight unchanged and no other file. The real `user://saves` and `settings.cfg` stay byte-equal. A driver mutant that applies the draft before printing its stop line fails at `water: no feed was applied`.
- **HF-07c, 101 checks over 10 rounds:** 9 or 10 whole and 0 or 1 none across runs, never a partial feed. The pipe is read every 0.5 ms, so a kill can land before the write (at 5 ms it was always 10 whole). A mutant `apply()` that no longer saves fails with "at least one round loaded the whole feed (0 whole, 10 none)".

**AC-38.4 after the "Last time" row (t3-6c's report):** the test primes with a 40/30/30 feed, which matches no tile, so T3's sheet preselects "Last time" (AC-42.7) and Mix repeated it, leaving 100 g ("the weight changed (100 g to 100 g)" on T3's 54d7b6a). The test now taps the light tile before Mix and checks that `amount` is `light` and `last_time` is off. It passes on the phase branch and on 54d7b6a (6 of 6 each); the old test fails on 54d7b6a as T3 reported.

**What QA wrote first** (the director, 2026-12-17): HF-05, HF-06 and HF-06b in `tests/integration/test_hand_feed_6c_core.gd`, on T1's contracts with a FakeClock. Run with `QA_FORCE_MILESTONES=p6c_core` on the contract stubs: every span is the grid-to-grid one (540 and 600 s, so QA-P6-30 holds on the real Session), and the 4 drop cases fail only because the stub `survives_resume()` keeps every feed, as expected. HF-05 passes (24 checks), and a mutant that saves inside `feed_draft_visuals()` fails it at the first step. HF-07b and HF-07c wait for T3's driver lines and T2's lid.

### 3C.7 Rows Phase 6A changes elsewhere in this plan

| Row | Change |
|---|---|
| AC-05.2 | "Last time's ratio" now means last time's tile (AC-39.7). The slice still has no free keep, hydration or ratio input. |
| AC-08.3 | Exempts the `InfoLine` node and the readings card (AC-38.19). |
| AC-13.7 | "The B7 question" reads "the B7 feed". |
| AC-13.9 | Replaced by AC-40. |
| AC-24.1 to 24.3 | "3 schedule rows" reads "3 amount tiles". The fit table is ux §22's (TBD-UX). |
| AC-37.7 | The schedule tile row is now the amount tile row; the rules are unchanged. |
| BT-11 | Loops over the amounts table, not the presets. |
| BT-17 | Revised in §4.2: per-tile windows 4 to 7, 7 to 10 and 10 to 16 h at the counter. |

### 3C.8 Traceability (Phase 6A, on QA's scratch merge)

Counted 2026-12-06 on QA's local scratch merge, never pushed: QA's branch with T3 627d574 (which carries T1 5ba5e96, narrative aceb105 and origin/phase-6-hands-on 2c9cf37) and the scientist's e6ed0fb (which carries 4e99382 and 32cf080, the rebased f1b0026 and 085c321). First counted on T3 b4a1157, recounted the same day after T3's fifth rung. The tests are named in the row. "int/" is `tests/integration/`.

| Group | Rows | Covered | Part | Manual | Open |
|---|---|---|---|---|---|
| AC-38 The info line | 20 | 14 | 3 | 1 | 2 |
| AC-39 Feed amounts | 14 | 5 | 5 | 1 | 3 |
| AC-40 B7 | 4 | 0 | 2 | 0 | 2 |
| AC-41 (6B, counted in §3C.9) | 14 | | | | |
| AC-42 (6C, final 2026-12-17) | 19 | 0 | 0 | 0 | 19 |

- **AC-38 covered:** 38.1 and 38.2 (`int/ac38_readings`: the snapshot is the sim's at the 5 places and the box at 24, 27 and 30 °C, 136 checks; T3's unit test fills the templates; the matrix checks the line's numbers against the snapshot), 38.3 (`int/ac38_info_line`: a move shows 2 texts across the crossfade, never a mix), 38.5 (Day N at local midnight at UTC+0, +2 and −5, and adopted at 23:59:30), 38.6 (held, re-anchored across and within a day, back past the adoption, 30 days away; D-098 accepts the step back; t1-core's `t1/phase6_session::day_n_is_the_real_age_after_a_capped_catch_up` adds a 30 d 23 h absence through boot, boot_async, on_resume and resume_async: Day 32, age 30), 38.7 (offsets −12 to +14 h, the 23:30 case), 38.8 (V24's five moves within ±0.05 h, the dial at exactly 2 °C, every minute), 38.9 (unnamed, moldy with the card, the empty jar's `INFO_PLACE`, Start again at Day 1), 38.12 (all 12 fixtures at the warm spot and the fridge: one ink for InfoText, InfoTail and the icon, 128 checks), 38.13 (through the viewport: a 6 pt tap opens the card, 14 pt doesn't, a drag from the name block never orbits, one from the hint row does), 38.15 (T3's ladder test and `int/ac38_info_line::test_ec43`: a 5-digit day while trending shows rung 4 at 233 of 311 pt on the SE at 150%, measured from the nodes, and `info_widths()` agrees within 1 pt), 38.16 (`layout/hint_one_line`, and the matrix's widest hint 306 of 311 pt on the SE at 150%), 38.17 (the matrix, 72 views, 0 failed, Mac estimate), 38.19 (`int/ac08_no_digits`, exempting the "InfoLine" row).
- **AC-38 part:** 38.4 (the line and the pill change on the same frame, 222 of 254 with full motion and 223 of 255 with reduce motion; the hooch stir-in case isn't run), 38.14 (T3's live card test; the midnight case isn't run), 38.18 (T3's crossfade test; the idle cap isn't rechecked).
- **AC-38 open:** 38.10 and 38.11 (T3's).
- **AC-39 covered:** 39.2 (LINT-14b, 38 keys), 39.4 (`int/ac39_feed_amounts`: 36 combinations previewed and mixed, the widest shown-to-applied gap 0.50 g, 687 checks), 39.5 (the 1.4 and 3.2 edges, never stepping back from f 0.05 to 60), 39.10 (30, 12.4 and 49.9 g at every tile and hydration, 216 checks), 39.11 (the lints: 1569 vector checks, golden-fresh).
- **AC-39 part:** 39.1 (LINT-14a; the planner allowlist is gone since t1-core 790aa82, so it now covers all of `src/`), 39.6 (the previewed forecast equals `get_forecast()` after Mix to the second at 5 places, and the window words agree; the HUD hint isn't read), 39.7 (B7 opens on `light`; later feeds are T3's), 39.12 (the export lint; the fallback is T1's), 39.13 (the matrix's feed view in 12 cases; T3's harness).
- **AC-39 open:** 39.3 and 39.8 (T3's sheet tests, not read by QA yet), 39.9 (T1's routine rule is unit-tested; QA's Mix-path test isn't written).
- **AC-40 part:** 40.2 (`int/ac13_onboarding`: B7 is the tour tile, 50/50/50 g, `on_time` on both paths, one day-one entry; B8's words aren't read), 40.4 (the Session half of the kill after B4). **Open:** 40.1 and 40.3 (T3's).
- **Mutants**, each applied to the scratch merge and then restored (src clean after): the snapshot showing `temp_c`, Day N at offset 0, `id_for` with `<=`, and no keep cap (6 tests failed); the name block PASS and `hold_hud` not holding (3 tests failed).
- **Edge cases run:** EC-41 (in AC-38.5), EC-43 (passes since T3 c3e27ba, QA-P6-15), EC-46's tile (1:50:50 opens `hearty`, in AC-39.5).

### 3C.9 Traceability (Phase 6B)

Every AC-41 row names its test. QA's integration tests are `tests/integration/hold_case.gd` and three test files, 22 tests (11 flow, 10 input, HOLD-08). Before T2's code reached the phase branch they skipped there, naming the seams they waited for. Since 4600383 they run there, none skipped. Counts before the rebase rows are from QA's scratch merges (`git merge --no-commit`, aborted afterward, never committed). The commands are the runner alone (`Godot --headless --path . -s res://tests/run_tests.gd -- --filter=...`) or `tests/run.sh --strict`.

| Merge (2026-12-06) | Run | Result |
|---|---|---|
| T3 f1224fe, before T2 | `--filter=phase6b`; `--filter=test_hold` | "RESULT: 31 passed, 0 failed, 0 skipped"; "RESULT: 2 passed, 0 failed, 21 skipped", every skip naming only T2's seams |
| T2 4889ace + T3 2d16c26 | `--filter=test_hold` | "RESULT: 21 passed, 2 failed, 0 skipped" (QA's 21 and T3's 2 `test_holding_*`). HOLD-04 failed on QA's own order (Put back pressed mid-loop), now fixed. AC-41.6a's rect check led to QA-P6-23 |
| the same | `tests/run.sh --strict` | "RESULT: 821 passed, 1 failed, 0 skipped" (QA-P6-23), lints 7 passed |
| T2 bc59be7 on 116dbb0 | `tests/run.sh --strict` | "RESULT: 835 passed, 0 failed, 0 skipped" / "RUN: PASS (godot 835 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)" |
| T2 274e3f6 on c8e3e90 (D-102) | `--filter=tests/integration`, QA's tests unchanged | "RESULT: 134 passed, 0 failed, 0 skipped". No QA tap test changed its answer with the corrected ray |
| QA's branch rebased on 4600383 (T2 merged) | `--filter=test_hold` | "RESULT: 40 passed, 0 failed, 0 skipped" (QA's 22, T2's 16, T3's 2), none skipped |
| the same | `--filter=layout_capture`; `--filter=held_capture`; `--filter=lint_16` | "RESULT: 2 passed"; "RESULT: 1 passed"; "RESULT: 2 passed", each 0 failed, 0 skipped. LINT-16 on the tree before T2 fails, naming `res://src/view/world.gd:842 project_ray_normal(` |
| the same | the layout driver headless, 4 devices × 3 text sizes, 9 views (controls only; the Mac was locked) | 108 views: 96 pass, the 12 `held_coach` rows fail (QA-P6-24). held and lid_off pass at every size |
| the same | `tests/run.sh --strict` (QA's a98d659 on 4600383) | "RESULT: 850 passed, 0 failed, 0 skipped" / "RUN: PASS (godot 850 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", no import retry |
| QA's branch on 843cb73 (T1's and T2's D-104 haptics) | `--filter=test_ac21_haptics` | "RESULT: 4 passed, 0 failed, 0 skipped": AC-21.5 finds `jar_lift.wav` and `jar_set_down.wav` (QA's 999c7ec on the phase branch), AC-21.2 and 21.4 count the two new moments (32 and 29 checks) |
| T3 5af2c38 on that | the layout driver headless, 12 boots | 108 views, 0 failed, 0 engine errors. QA-P6-24 fixed |
| QA's branch on 843cb73, before T3's fix merged | `tools/qa/layout_matrix.sh --texts=1.0,1.25,1.5`, windowed (2 px per pt, jar checks on) | "RESULT: FAIL (108 views, 12 failed, 0 crashed) Mac estimate", only the 12 `held_coach` rows (QA-P6-24). held and lid_off pass at every size, 0 engine errors in 12 boots |
| the same | `tools/qa/perf_6b_mac.sh` (10 s at 1×, 60 s at 3×) | "PERF_6B_RESULT PASS (Mac estimate)", with stalls: 1× max 3372.82 ms, 3× max 187.45 ms and 19 frames over 20 ms, script time under 0.2 ms on the stalled frames. They did not come back on the next run, so QA reads them as machine noise, not the scene |
| QA's branch rebased on 10ed452 (every 6B merge, T3's 49ca095 included) | `tools/qa/perf_6b_mac.sh` | "PERF_6B_RESULT PASS (Mac estimate)": 1× p50/p95/max 8.34/9.24/9.99 ms, 3× 8.13/9.25/9.87 ms, 0 frames over 16.7 ms, draw calls 8 at 1× and 7 at 3×, primitives 13,120 and 10,048, 0 engine errors |
| the same | the windowed matrix again | "RESULT: PASS (108 views, 0 failed, 0 crashed) Mac estimate", 0 engine errors in 12 boots. The held coach is 280 × 66, 102 and 117 pt at 100, 125 and 150%, points at Put back's center on all 4 devices and covers 8 to 24% of the held jar's height |
| the same | `tests/run.sh --strict` (QA's 6641cd2 on 10ed452) | "RESULT: 854 passed, 0 failed, 0 skipped" / "RUN: PASS (godot 854 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", no import retry. PERF-03 fastest 227.9 ms of 7 |
| the same | `--filter=a_carried_lid` (D-106: a real carry to 97% of World's path, no twist) | "RESULT: 1 passed, 0 failed, 0 skipped" (10 checks), the trip `["closing/player", "on/player"]`. A mutant whose self screw-on reports `auto` fails it: `["closing/player", "on/auto"]` |
| the same | `--filter=test_hold_6b_flow` with the QA-P6-25 repro (a carry 20% past the mouth) | "RESULT: 12 passed, 1 failed, 0 skipped": "let go at t 1.000", the Bus hears only `["closing/player"]` |
| the same | JarLid probes (scratch scripts, not committed) | QA-P6-25: `carry(1.0)` never goes on, `carry(0.999)` does in 1.78 s. QA-P6-26: a hand screw-on never snugs in 106 of 2,000 runs with whole-pixel steps at 3× and 211 with whole-pt steps |
| QA's branch rebased on 009fc4c (T2's c5ae709) | `--filter=test_ac41_11` | "RESULT: 2 passed, 0 failed, 0 skipped": the QA-P6-25 repro and the D-106 test, 10 checks each |
| the same | the same JarLid probes | QA-P6-25: `carry(1.0)` goes `on/player` in 1.48 s. QA-P6-26: 0 of 2,000 screw-ons fail to snug and 0 of 2,000 unscrews miss `free`, for every kind of step |
| the same | `tests/run.sh --strict` (QA's e01944d on 009fc4c) | "RESULT: 858 passed, 0 failed, 0 skipped" / "RUN: PASS (godot 858 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", no import retry. PERF-03 fastest 230.6 ms of 7 (Mac estimate) |

| Group | Rows | QA auto | Track auto | Capture | Manual |
|---|---|---|---|---|---|
| AC-41 Hold the jar and the lid | 14 | 41.1, 41.3, 41.6, 41.6a, 41.7, 41.12 (and parts of 41.2, 41.5, 41.10, 41.11) | 41.2, 41.4, 41.5, 41.10, 41.11, 41.13 | 41.8 (PERF-6B-mac), 41.9 (the matrix) | 41.8, 41.10, 41.11, 41.12 (MAN-P6B) |

- **Edge cases with a scripted test:** EC-50, EC-51, EC-52. EC-53 is T2's and T3's, EC-54 is covered by HOLD-08 and HOLD-05 except its frame rate, EC-55 is manual for now, and EC-56 is T1's HF-01 and HF-02 plus QA's draft property tests (6C).

### 3C.10 6D tests by wave (architecture §17.9, §17.10; written 2026-12-18 at ddd1f6b, updated on T1's wave 1 contracts, 684cc9b)

**The rule for QA's new tests (the director's, 2026-12-18):** QA writes no code against T1's 6D contracts until the director says they're merged. Each wave 2 test is gated on a T1 milestone and lands in the same merge as the code it checks, so `--strict` never sees it skip. QA asks T1 for these milestone ids in `tests/lib/t1_api.gd` and `src/core/milestones.gd`: `p6d_contracts` (the stubs, landed in 684cc9b), `p6d_core` (real `JarDraft`, `FeedLimits`, `FeedRecipe` and `Session.begin_feed()`), and `p6d_qa_child` (the `--qa-hand-feed=<point>` names and the `QA_HAND_FEED saved` line, QA-P6-39 and QA-P6-40).

**Wave 1: T1's contracts (684cc9b, `p6d_contracts`, merged at c61c6f3), read by QA, no QA test written against them yet.** What QA's wave 2 tests will lean on:
- `FeedLimits.check()` has only the physical limits, each with `CHECK_TOL_G` 0.01: the keep from `KEPT_MIN_G` to `mass_g`, the total at least min(`SCRAPE_G`, `jar_g()`) and at most max(`JAR_CAPACITY_G`, `jar_g()`). That is AC-42.4's rule. `notes()` is a stub until `p6d_core`.
- `FeedRecipe.repeat()`'s doc writes HF-16's rules 1 to 5, which answers QA-P6-34: whole grams half away from zero, the keep-all case keeps the jar's exact grams, the keep at least min(scrape, `avail_g`), each flour at least 1 g, and a total over capacity loses whole grams from the water first, then the largest flour, then the keep.
- `JarDraft`'s ops, `notes()`, `next_hint()` and `assist_ops()` are stubs that accept nothing until `p6d_core`; its reads are real. `pour_out()`'s doc still says both "hooch first, all of it" and "stops at the scrape" (QA-P6-33 stays open).
- `DevFlags` parses `--max-fps=<n>` (1 to 240, debug only) and `--ignore-focus-loss` (debug, desktop only). `Session.active_fps()` replaces `ACTIVE_FPS` (AC-23.6, PERF-6D-mac).
- `VisualParams.crumb` and `liquid` exist at 0 as pending fields, never set on a shader until T2 declares them (D-118, AC-42.29).
- T1's own tests: `tests/unit/core/test_phase6d_contracts.gd` (13 tests) and `tests/unit/sim/test_phase6d_sim.gd` (16 tests). QA counted the `func test_` lines in 684cc9b and did not run them. Overlap with QA's plan: `test_the_6d_limits_equal_the_reference` pins the six `FREE` constants and the two §22.1 guards to `sim.py`, so QA's `lint/free_feed_vs_sim` drops its constant check and keeps only behavior, `check()` and `notes()` against `free_feed_bounds()` and `usual_notes()` over a grid. `test_jar_draft_hydration_equals_sim_feed` covers fixed drafts; QA's `prop/jar_draft` keeps the same invariant after every op of a seeded sequence. `test_hf16_repeat_holds_its_rules_on_a_seeded_sweep` covers `repeat()` alone; QA's `int/hand_feed_repeat` drives it through T3's button.

**The HF ids** (architecture §17.10; owner of the test in brackets):

| Id | 6D | Test | Wave |
|---|---|---|---|
| HF-01 | **Retired** as `FeedBounds` against `cap_hand_feed()`. New: `FeedLimits.check()` against spec §22.1's limits, and every `to_action()` from a seeded op sequence passes `check()` | T1 unit; QA `prop/jar_draft` and `lint/free_feed_vs_sim` (AC-42.4) | 2 |
| HF-02 | `JarDraft`: any order over 10,000 seeded ops, the proportional pour-out, the scrape, the capacity, hooch, the stir's 0.5 g snap, `_to` landings, `commit_kind()`, `hydration_pct()` | T1 unit; QA `prop/jar_draft` (AC-42.4, 42.6, 42.20) | 2 |
| HF-03 | `validate()` takes every `to_action()`, 6A amount, 6C feed and an empty map; V1 to V37; T01 to T31 | T1 unit; QA DIFF-01 (31 traces from `p6d_core`), `sim.py vectors` (AC-42.5) | 2 |
| HF-04, HF-04b | `during_jar()` before and after; the close stir by button and by carry | T1, T3, T2 unit; QA `int/hand_feed_close_stir` (AC-42.21) | 2 |
| HF-05, HF-06, HF-06b, HF-06c, HF-06d, HF-08 | Never saved; resume and drop at every point; `survives_resume()`; mold in a resume; FOCUS_OUT | QA `int/hand_feed_core`, `int/hand_feed_mold`; T1 HF-06c (AC-42.3, 42.8, 42.14) | 2 |
| HF-07, HF-07b, HF-07c | The Session dropped; a real kill at each point; a kill at the commit | QA `int/hand_feed_endings`, `int/hand_feed_kill` (AC-42.2, 42.15) | 2 |
| HF-09, HF-15 | One exact commit; causes `snap` and `auto` never apply | QA `int/hand_feed_commit`; T3 HF-15 (AC-42.5) | 2 |
| HF-10 | Mold mid-feed | QA `int/hand_feed_mold` (AC-42.8) | 2 |
| HF-11 | The starter steps during the feed | T3 unit (AC-42.5) | 2 |
| HF-12 | ✕ at every point | QA `int/hand_feed_endings`; T3 unit (AC-42.2) | 2 |
| HF-13 | The refusal order | T1 unit; QA `int/hand_feed_mold` (AC-42.8) | 2 |
| HF-14, HF-16 | "Do it for me" and `FeedRecipe.repeat()` | T1 unit; QA `int/hand_feed_repeat` (AC-42.22) | 2 |
| HF-17 | Blends | T1 unit; QA `int/hand_feed_blend` (AC-42.28) | 2 |
| HF-18 | The controls rule | T3 and T2 unit; QA `int/hand_feed_controls` (AC-42.23) | 2 |
| HF-19 | The frame rate | QA `int/ac23_feed_rate` (AC-23.6) | 2 |
| HF-20, HF-21 | An adjust; a pinch | T1 unit; QA `int/hand_feed_adjust` (AC-42.26) | 2 |

**Wave 2: tests QA writes once the director says T1's contracts are merged.** All are files under QA's folders. Each is listed with its gate. All are written; §3C.11 has each commit.

| Test | Carries | Gate | Notes |
|---|---|---|---|
| `tests/integration/test_hand_feed_core.gd` | HF-05, HF-06, HF-06b, HF-08 | `p6d_core` | Ported from `test_hand_feed_6c_core.gd`: the same FakeClock spans (540, 599, 600, 601 s) at every point, the byte-equal save, FOCUS_OUT |
| `tests/integration/test_hand_feed_endings.gd` | HF-07, HF-12, the quiet lid (HF-20's canceled case), HF-13 | `p6d_core` | The toast only when the jar visibly reverts |
| `tests/integration/test_hand_feed_commit.gd` | HF-09, HF-15 | `p6d_core` | Exact grams compared with `==`; a second `lid_changed(&"on")` applies nothing |
| `tests/integration/test_hand_feed_limits.gd` | BT-27 through T2's gestures and T3's holds | `p6d_core` + T2 and T3 wave 2 | The 200 g and 5 g stops, one `feed_bound`, the notes for 3 s, jars of 3 to 230 g |
| `tests/integration/test_hand_feed_any_order.gd` | BT-26 | `p6d_core` + T3 | 200 seeded sequences per gate run, each committed and compared with `apply()` of the same action on a copy |
| `tests/integration/test_hand_feed_hooch.gd` | BT-30, QA-P6-33 | `p6d_core` | Includes the 6 g jar at full hooch |
| `tests/integration/test_hand_feed_repeat.gd` | BT-24, BT-25, HF-14, HF-16 through T3's button | `p6d_core` + T3 | The 2-tap budget, Skip from the second feed, a manual press stops it, QA-P6-34's rounding cases |
| `tests/integration/test_hand_feed_adjust.gd` | BT-31, HF-20, HF-21 | `p6d_core` | `sim_rng` state equal before and after an adjust; the pinch's counts |
| `tests/integration/test_hand_feed_blend.gd` | HF-17, D-116's four bags | `p6d_core` | QA-P6-38 |
| `tests/integration/test_hand_feed_controls.gd` | HF-18 edges through `Input.parse_input_event()` | T2 and T3 wave 2 | Needs T2's `now_ms` seam on the touch classifier |
| `tests/integration/test_hand_feed_input.gd` | AC-42.16 | T2 wave 2 | Reuses HOLD-03's touch helpers |
| `tests/integration/test_hand_feed_close_stir.gd` | HF-04b end to end | T2 and T3 wave 2 | A mutant that seats the lid at once must fail |
| `tests/integration/test_hand_feed_plate.gd` | BT-28, the live plate's text | T3 wave 2 | The word's timing (never during a pour or within 1 s after it) |
| `tests/integration/test_hand_feed_feedback.gd` | AC-42.18, AC-21.5's 6D pairs | T2 and T3 wave 2 | Takes `lid_bump` (ux 05c16c9); `success` waits on the rest of QA-P6-37 |
| `tests/integration/test_hand_feed_mold.gd` | HF-10, HF-06d, HF-13 | `p6d_core` | |
| `tests/integration/test_hand_feed_away.gd` | AC-42.17 | `p6d_core` + T2 | |
| `tests/integration/test_hand_feed_kill.gd` (rewritten) | HF-07b, HF-07c | `p6d_qa_child` | Points for steps; float grams (QA-P6-39); the kill window to the saved line (QA-P6-40) |
| `tests/integration/test_ac23_feed_rate.gd` (new, with `spy_session.gd`) | HF-19, AC-23.6 | `p6d_core` + T2 | About 25 s of real frames. Not in `test_ac23_idle_cap.gd`, which extends `TestCase` and has no World |
| `tests/integration/test_ac42_27_b7_counter.gd` (new) and `test_ac13_onboarding.gd` (rewritten parts) | AC-42.27 | T3 wave 2 | B7's feed is what the player committed |
| `tests/integration/test_ac27_journal.gd` (AC-27.3 rewritten) | AC-42.30, D-117's flour lessons | `p6d_core` | "rye is closed before steady" no longer holds for flours. Unlock lines for flours become lesson lines; places keep their unlock lines |
| `tests/property/test_prop_jar_draft.gd` | HF-01, HF-02 QA side, 10,000 seeded ops | `p6d_core` | Invariants after every op: total = kept + flours + water + loose, 5 ≤ total ≤ max(200, jar) unless the jar started under 5 g, ratio unchanged by a pour-out within 1e-9, `check(to_action()) == &""`, `hydration_pct()` equal to `Sim.feed()`'s within 1e-9 |
| `tests/lint/test_lint_free_feed_vs_sim.gd` | HF-01's limits and BT-28's notes against `sim.py` | `p6d_core` | Reads a table QA generates with `tools/qa/free_feed_ref.py` (new, QA's), which imports `sim.py`'s `free_feed_bounds()`, `usual_notes()` and `jar_hydration()` by path. run.sh regenerates it like golden-fresh, so a `sim.py` change can't go stale silently |
| `tests/scenario/test_big_feed_after_fridge.gd`, `test_dry_crumb.gd` | AC-42.9, BT-32 | `p6d_core` | |
| `tests/property/test_prop_crumb_look.gd` | AC-42.29's mapper side (D-118) | `p6d_core` | Seeded states across 20 to 1,000% culture hydration; `dullness` compared with the same state at 100%, with `mold_risk` and `moldy` held (t1-6d: `dullness` reads only those two, `visual_mapper.gd` line 104), so a sim that moves `mold_risk` still dulls, as it should |
| `tools/qa/crumb_look_check.sh` and `crumb_look_metrics.gd` (new, QA's) | AC-42.29's look side, EC-61's LF1 and LF2 | T2 wave 2 (art's clamp and the crumb terms in the starter shader) | Runs art's `look_6d_capture.gd -- --looks=<abs>/art/godot/looks_6d.json --out=<dir> --sheets=<dir> [--game-6d]` twice (58c6148, about 40 s windowed) and checks the `*_6d_*` shots against art §24.7.6's numbers. Needs art's branch, which merges through T2 (D-118). Mac estimate; not in `run.sh` |
| `tests/golden/` (bfc6679, 8cabb14) | T27 to T31, DIFF-01 at 31 traces, 4,619 rows | `p6d_core` | **Merged at 750d165.** DIFF-01 replays 26 traces until `p6d_core` lands, then all 31 with no QA change (QA-P6-41). The crumb fix's manifest (`dry_ramp`, 09f2bfe) merges with 3d2ad3e; the traces don't change |
| `tests/layout/layout_capture.gd` | AC-42.24, the `counter` view | T3 and T2 wave 2 | Replaces the `feed` view (it opened the sheet). The matrix stays on the SE 3 and the 17 Pro Max (D-109) |
| `tools/qa/perf_6d_mac.sh`, `tests/perf/feed_pace_line.gd`, `feed_pace_gate.gd`, `test_feed_pace.gd` | PERF-6D-mac | T2 wave 2 (QA-P6-35) | The script runs `feed_pace` windowed and gates its `[feed]` line: 0 cap changes and only the active cap, the 25 mm step, 0 region changes (QA-P6-52, fixed in f32a02b). Labeled Mac estimate. `test_feed_pace.gd` runs headless in the gate and keeps the parser in step with `FeedFrameTrace.line()` |

**Wave 3: what retires with T1's removal commit (same merge).**

QA's files:

| File | What happens |
|---|---|
| `tests/integration/test_hand_feed_6c_core.gd` | Deleted; replaced by `test_hand_feed_core.gd` |
| `tests/integration/test_ac39_feed_amounts.gd` | Deleted (AC-39 retires) |
| `tests/property/test_prop_hand_feed_draft.gd` | Deleted; replaced by `test_prop_jar_draft.gd` |
| `tests/integration/test_ac05_feed.gd` | CLK-10 (`test_clk_10_feed_sheet_open_across_8_hours_in_the_background`) rewritten for the counter: open across 8 h in the background drops the feed (span over 600 s), and the forecast after the catch-up is the hungrier one |
| `tests/integration/test_ac13_onboarding.gd` | `_b7_feed()`'s `get_feed_amounts()` and `amount_for()` calls go; B7's feed comes from the counter |
| `tests/integration/test_ac38_info_line.gd` | Its priming through `ui.feed_sheet` (`amount_tiles`, `last_time`, `done_button`) moves to `Session.apply()` or the counter |
| `tests/integration/test_ac21_haptics.gd` | `HAND_FEED_SOUNDS` drops `feed_target`, and takes sound-6d's pairs (audio-direction §11.3, QA-P6-37) |
| `tests/integration/test_ac10_7_milestone_pairs.gd`, `test_ac26_save_fields.gd` | Their "steady unlocks" preconditions are read again once T1 decides how flours leave `Unlocks` (progression §3: "How is T1's call"). Places still unlock, so they may hold unchanged |
| `tests/lint/test_lint_14_no_schedule.gd` | `FEED_SHEET` (`src/ui/sheets/feed_sheet.gd`) becomes the counter's files under `src/ui/feed/` |
| `tests/scenario/test_bt_and_leniency.gd` | BT-11's `feed_amounts.gd` load goes; it reads the golden recipes and `FeedRecipe.builtin()` |
| `tests/lib/t1_api.gd` | `p6c_core` and `p6c_qa_child` become the `p6d_*` entries |
| `tools/qa/check_export_licenses.py` | The comment on `data/feed_amounts.json` names `data/feed_recipe.json` |

Track-owned tests that touch what T1's removal commit deletes (`FeedDraft`, `FeedBounds`, `FeedAmounts`, the feed sheet, `begin_hand_feed()`, `HandFeedProps.SCOOP`). Their owners update or delete them in the same merge, or the gate fails to parse:
- **T1:** `tests/unit/sim/test_phase6c_sim.gd`, `test_phase6_sim.gd` (`FeedAmounts`, `FeedBounds`), `test_phase3_sim.gd` and `test_phase4_sim.gd` (`FeedAmounts`), `tests/unit/core/test_phase6c_contracts.gd`, `test_phase6c_session.gd`, `test_phase6_session.gd`.
- **T3:** `tests/unit/ui/test_phase6c_hand_feed.gd`, `fake_feed_draft.gd`, `test_phase4_sheets.gd`, `test_phase4_rows.gd`, `test_phase5_feed_warm.gd`, `test_phase5_place_loop.gd`, `test_phase5_layout.gd`, `test_phase6_info_line.gd`, `test_flows.gd`, `test_onboarding.gd`, `test_backfill.gd`, `test_feed_place_smell.gd` (each reaches the feed sheet or `FeedDraft`).
- **T2:** `tests/unit/view/test_hand_feed_props.gd` (`SCOOP`; it fails on art's 6D GLB until T2 adopts it, art §24.6.8), `test_hand_feed_world.gd`, `test_hand_feed_audio.gd`, `test_feed_frame_trace.gd` (QA-P6-35).

QA found these with `grep -rln "FeedDraft\|FeedBounds\|FeedAmounts\|feed_amounts\|feed_sheet\|hand_feed_changed\|begin_hand_feed\|feed_target"` over `tests` and `tools/qa` on ddd1f6b, plus `SCOOP` in `tests/unit/view`. `test_feed_frame_trace.gd` matched neither; it's listed because the class it tests reads `HandFeedProps.SCOOP` (QA-P6-35).

**Seams QA asks for (T1's sent to t1-6d on 2026-12-18 after 684cc9b; T2's and T3's in this report):**
1. T1: the three milestone ids above. `p6d_contracts` landed in 684cc9b; t1-6d accepted `p6d_core` and `p6d_qa_child`, with QA's seven point names and DIFF-01 at 31 traces on the `p6d_core` merge.
2. T1: QA-P6-33's hooch rule and QA-P6-34's rounding rule, written into `JarDraft` and `FeedRecipe` docs so the tests assert one answer. QA-P6-34 is answered in `repeat()`'s doc (684cc9b). QA-P6-33: `check()` already floors the total at min(5, `jar_g()` after the pour-off), which reads as "all the hooch goes, then the scrape". t1-6d accepted that rule for `p6d_core`, in `pour_out()`'s doc and code.
3. T1: `--max-fps=<n>` parsed by `DevFlags`, so LINT-10 sees it as debug-only. **Done** in 684cc9b (1 to 240; T1's `test_max_fps_flag_is_debug_only_and_replaces_the_active_cap`). LINT-10's release-guard check still runs on it.
4. T1: `QA_HAND_FEED saved` after the deferred lid-on save, debug only (QA-P6-40). Accepted by t1-6d for `p6d_core`.
5. T3: the QA line's float grams (QA-P6-39), and `--qa-hand-feed=<point>` idling at each of `open`, `pour`, `flour`, `blend`, `water`, `stir`, `commit`.
6. T2: QA-P6-35's probe changes, and a `now_ms` seam on the touch classifier (as 6B's HOLD-03).

### 3C.11 6D wave 2 and 3 status (2026-12-19; begun on cf6d6c7, finished on QA's branch over 14dd084)

**Two helpers the 6D tests share:**
- `SliceHarness.settle_save(max_frames = 5)`: D-116's lid-on save runs on the next process frame (`Session.has_pending_save()`). Every QA test that reads the disk or kills the Session after a feed waits on it first. AC-05.8 adds a kill in the commit frame itself, which must load the feed whole or not at all.
- `CounterCase` (`tests/integration/counter_case.gd`, extends T3's `SliceUiCase`): T3's flow and T1's Session run for real, and the test plays T2's view on the Bus (the lid's twists, each gesture as an `apply_op`). The oracle is a twin Session booted from the same fixture, which gets the same ops through `twin_open()` and `twin_commit()`. Every phone and the twin boot from a copy of the UI fixture with an `rng` block (RNG_SEED 20_261_219), because the fixtures have none and two boots drew different `feed_u`.

**Written:**

| Tests | Ids | Commits | Lands with |
|---|---|---|---|
| `test_prop_jar_draft.gd`, `test_lint_free_feed_vs_sim.gd`, `tools/qa/free_feed_ref.py`, `tests/golden/free_feed_ref.json` | HF-01, HF-02 | f87f28a | `p6d_core`, merged at 1eafd00 |
| `test_dry_crumb.gd`, `test_big_feed_after_fridge.gd`, `test_prop_crumb_look.gd` | BT-32, AC-42.9, AC-42.29's mapper side | 1a3420b, BT-32 scoped in 81d02e6 | `p6d_core` |
| `test_hand_feed_core.gd`, `_adjust`, `_blend`, `_hooch`, `_mold` (Session level) | HF-05, HF-06, HF-06b, HF-08, HF-20, HF-21, HF-17, BT-30, HF-10, HF-06d, HF-13 | 1a3420b, 20408db, 5528a6e, 42df2d3, a935da6, 81d02e6 | `p6d_core` |
| AC-05.1, AC-05.6, AC-05.8, SAVE-12, AC-13.10, AC-27.3 follow `p6d_core` | the free journal line, the deferred save, D-117's lessons | cf6d6c7 | `p6d_core` |
| `counter_case.gd`, `test_hand_feed_commit.gd`, `_endings`, `_any_order` | HF-09, HF-15, HF-12, the quiet lid, the adjust toast, HF-13, the UI halves of HF-10 and HF-06b, HF-07, BT-26 | 1424325, 4e306fd | T3's counter (2e9022d and later) |
| HOLD-05's 6D row in `test_hold_6b_flow.gd` | a feed draft snaps a held jar down, and the lid stays on | 55892bd | T2's view |
| `test_hand_feed_kill.gd` (HF-07b, HF-07c on the counter's points), the layout matrix's `counter` view, LINT-14b on the counter's sources, AC-38.4 at the counter, HF-09's journal compared with the twin's, `test_hand_feed_6c_core.gd` retired | HF-07b, HF-07c, AC-42.24 | 1e85d8b | T3's counter |
| HOLD-04 in `test_hold_6b_input.gd`: Feed is checked last and only by its press (the counter frames the jar on purpose), then the counter is canceled | HOLD-04 | 9f06064 | T3's counter |
| `test_hand_feed_repeat.gd` ("Do it for me" through T3's button) | AC-42.22, BT-24, BT-25, HF-14, HF-16 | 4197df8 | merged at 5b20c68 |
| `test_hand_feed_limits.gd` (the two physical limits through the hold buttons and the gestures' ops) | BT-27, AC-42.4, QA-P6-50 | e48fbec | merged at 5b20c68 |
| `test_hand_feed_plate.gd` (the usual-range word on the live plate) | BT-28, AC-42.25, QA-P6-51 | 6565d94, 142429a, regenerated tables 50d1a25 | merged at 303d790 |
| `counter_world_case.gd` (the real World, UI and Session, gestures by `Input.parse_input_event()`), `test_hand_feed_input.gd`, `test_hand_feed_controls.gd` | AC-42.16, HF-18, AC-42.23 | 85d3824, 3637bc9 | merged at 53f0059 |
| QA's side of T1's removal (wave 3) | AC-39, 6C's draft and amounts tests retired, `t1_api.gd`, AC-21's pairs | 4945e8f | merged at 14dd084 (D-123) |
| LINT-14 without the feed sheet's branch and B7's amount coach | LINT-14 | 10d3643 | merged at 13375af |
| `test_hand_feed_close_stir.gd` (Lid on stirs 1.0 s first; a carried lid hovers until nothing is loose; the 2 s fallback) | HF-04b, AC-42.21 | f230395 | QA's branch, sent for merge |
| `test_hand_feed_feedback.gd` and the `sounds` spy | AC-42.18, AC-21.5's 6D pairs | 00dc0f7 | QA's branch, sent for merge |
| `spy_session.gd`, `test_ac23_feed_rate.gd` | HF-19, AC-23.6, EC-73 | 9abd3f4; test b, D-124's 120 branch on T1's seam, on `qa-6d-d124-od67` | merged; test b sent for merge |
| `test_hand_feed_away.gd` | AC-42.17 | 62ff0b6 | QA's branch, sent for merge |
| `test_ac42_27_b7_counter.gd` | AC-42.27 | 002baf5 | QA's branch, sent for merge |
| `tools/qa/perf_6d_mac.sh`, `tests/perf/feed_pace_line.gd`, `feed_pace_gate.gd`, `test_feed_pace.gd` | PERF-6D-mac, QA-P6-52, D-124 | 753d1b4; the region limit back to 0 with t2's f32a02b on side branch `qa-6d-p6-52`; D-124's bars by cap, the refresh buckets and `--max-fps` on `qa-6d-d124`; D-124's required cap on side branch `qa-6d-d124-t1`; on `qa-6d-d124-od67` (from 5c025cc) the rule capped at 120 as T1's and checked against `feed_fps_for()`, the cap from the Session's `feed fps`, and OD-67's per-refresh step | 38f2018; the limit with the fix; both D-124 branches merged with T1's 122ccd3 at ab7c8b6; `qa-6d-d124-od67` sent for merge |
| `tools/qa/crumb_look_check.sh`, `crumb_look_metrics.gd` | AC-42.29's look side, EC-61's LF1 and LF2 | 3bcdf6e, 0fba4da | QA's branch, sent for merge |

**Not written yet:** nothing in §3C.10's wave 2 table. The three Mac scripts (`perf_6d_mac.sh`, `crumb_look_check.sh`, `layout_matrix.sh`) need a window and stay out of `run.sh`; each prints a `RESULT` line labeled Mac estimate.

**Wave 3:** done: `test_hand_feed_6c_core.gd` deleted (1e85d8b), CLK-10 renamed to `test_clk_10_a_feed_after_8_hours_in_the_background` (the counter's own expiry is in `_core` and `_endings`), LINT-14b in two modes (the sheet while `feed_sheet.gd` exists, else every `.gd` under `src/ui/feed`), AC-38.4 at the counter, and `t1_api.gd`'s `p6d_core` and `p6d_qa_child` entries. The rest of the wave 3 table landed with T1's removal (QA 4945e8f, merged at 14dd084, D-123). sound-6d's ab4b20a retires 11 WAVs, so `test_ac21_haptics.gd` takes its pairs: AC-22.11's snap-at-tap mutant retires, with new no-spoon-gap and no-snug-clear mutants.

**Numbers and decisions the tests now hold:**
- BT-32: 85% of a normal rise on feed 1 only after 1 day dry. After longer: normal on feed 2 (mechanics BT-32, spec V29). `sim.py` and the core agree: 1 d 1.197; 3 d 0.968, then 1.043; 5 d 0.778, then 1.062; 14 d in the fridge 0.793, then 1.081 (a normal peak is 2.177).
- From `p6d_core`: every non-rescue feed writes `JOURNAL_LOG_FEED_FREE(_AT_PEAK)` with `{ratio}`, `{pct}`, `{flours}` and `{keep_g}`. Flour lessons write `{"milestone": "lesson"}` lines in `Unlocks.EARNED` order. A first feed on a fixture whose history lags its maturity also writes stage, event and unlock lines, so HF-09 compares every new line with the twin's.
- D-120 and OD-64: a hovering lid ignores touch. QA-P6-37: a snug gives `lid_snug` only (t2-smooth, 0d2fdd6).
- T2's largest prop step is 22.5 mm a frame at 60 fps, a Mac estimate, against PERF-6D-mac's 25 mm. `perf_6d_mac.sh` read 20.8 mm (the spoon) on 753d1b4. At 120 (D-124's bar 12.5 mm) it read 10.4 and 11.4 mm with `--max-fps=120` on f762797, and the device 11.5 mm: about 1 mm of headroom (OD-67).
- After an applied feed the cap drops to 30 a little over 6 s after the settle, not 3 s: the result card's animation keeps the UI busy (AC-23.2). AC-23.6 asks only for "not before", so it passes; a water-only adjust, with no card, drops after 3.06 s (Mac estimates).
- The game's starter shader draws art's prototype pixel for pixel (PORT, worst 0.00 mean V points over 56 shots), so art's sheet judgments carry over.
- QA-P6-46 is decided A, with a 160 pt floor on the jar (art 74c493b, T2's `COUNTER_MIN_PT` in 797bf05). The layout check asserts the region tops 156 and 198 pt (b384e53), and the jar's share (SE 45.6%, Pro Max 40%, within 1 point) and the highest prop (y 206 and 302.5, within 3 pt) in bc9433e. "The jar on its scale" is art's and T2's fit shape: a 12-gon of the glass with no lid, on the 140 x 120 x 20 mm scale box.
- PERF-03 (Mac estimate, 250 ms budget) read 254 to 270 ms on the 6D core (50a7a41). T1's 76bb7f0 (src/sim only, results unchanged) brings it to 191 to 195 ms on cf6d6c7 by t1-6d's measure.

**Run note:** since 9696656 every `run.sh` run has its checkout's own `user://` (R-11, QA-P6-48).

**The leak at exit from 1eafd00 on (QA-P6-49, fixed in 823eaea).** It was QA's own: `test_hand_feed_mold.gd` (batch 1) kept its near-mold cache in a `static var _near_mold: Array[StarterState]`. Declaring it was enough, with no test run, because the runner compiles every test file to apply `--filter`. It kept that script and every script `SliceCase` reaches alive at exit. Bisect, each a Godot run with stdout and stderr kept apart: folder by folder at 1eafd00 only `tests/perf` leaked (264 ObjectDB instances, 186 resources, all GDScript), and file by file only `test_held_capture_parses.gd`, which loads `UiRoot` and `WorldView`. Every folder was clean at origin's 1d48a41, and the held test was clean at T1's 6cb42ed (the core without QA's batch 1). It leaked at QA's a935da6, and was clean there with the mold file set aside or fixed. A full run showed it as 366 ObjectDB instances, 224 resources and 39 DummyTexture RIDs. The cache is an instance var now. On 16bf3bf the held test leaks without 823eaea and is clean with it. **Rule for test files:** no `static var` holding script-typed objects (a `StarterState`, a `Node`, a typed array of them) in a test or a test helper. Use an instance var or a local.

---

## 3D. Phase 8 acceptance criteria (AC-43 onward)

Owner: `qa-engineer`. Drafted 2026-12-22 in wave 1 on `qa-p8-w1` (from `phase-8-share-refresh` at 0b50be0, milestone `p8_contracts`), checked against D-130 and the docs merged after it.

**Scope:** D-128's list (roadmap Phase 8), with D-129 and D-130's rulings. iOS only (D-054). No screen-reader rows (D-055). Layout rows run on the SE 3 and the 17 Pro Max at 100% and the SE 3 at 150% (D-109 as adjusted by D-128).

**Sources:** architecture §18 (wave 1 docs pass, `arch-p8-w1`), data-models §11, ADR-021 to ADR-029; game-mechanics §8 (corrected) and §17, BT-33 to BT-42; spec §23 v1.4 with V38 and V39; ux §26; art §25; game-design §12; roadmap Phase 8 "Done when".

**Rules for this section:** as in §3B and §3C.
- Device rows run on the iPhone 13 Pro and are labeled "iPhone 13 Pro (device)". Mac numbers are "Mac estimate".
- The Check column names who writes the test. "T1", "T2", "T3a" and "T3b" rows are the tracks' unit tests (`tests/unit/{sim,core,view,ui}/**`); QA reviews them at each merge against the number in the row.
- A row that needs a track's new API lands with that track's merge, never as a skipped file (`--strict`).
- Status is as of wave 2 (updated 2026-12-23 on `qa-p8-w2`, from `phase-8-share-refresh` at e8bfb45 with T1's wave 2 merged): **done** (in the gate, with the run quoted), **wave N** (lands with that wave's merge), or **device** (MAN-P8). The phone's results of 2026-12-26 are in §6, and each device row below names its own.

### AC-43 The share card and its preview (architecture §18.2, mechanics §17.2, ux §26.4, spec §23.7, BT-38)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-43.1 | Given a named, living starter on the idle main screen, when the player taps Share, then the preview opens with the card, and its Day N, place word and temperature equal the info line's for the same state (D-086, D-090) | T1 (`share_card()`), T3b (preview), QA integration over the 11 non-empty states | wave 2 |
| AC-43.2 | The card's `visuals` equals `VisualMapper.from_state()` of the state its words come from, field by field (rule 2). A state changed between the words and the picture is never mixed | T1 | wave 0 contract, wave 2 use |
| AC-43.3 | The last feed comes from this starter's own journal chapter. After a start over (AC-47), the new starter's card shows no last feed until its first feed, even though `PlayerHistory.last_feed` is kept | T1, QA integration | wave 2 |
| AC-43.4 | `share_card()` is null while `moldy`, on the empty jar, in the tour, before naming, before boot, while a catch-up job runs, and while `Session.is_feeding()`. **QA case for T1's correction:** a feed left without a commit (Feed, then away from the counter, props gone) gives a card again, because `is_feeding()` is false even though the draft is open | T1 table test; QA adds the left-feed case | wave 1 (T1) |
| AC-43.5 | The button (ux §26.4's table): `moldy` shows it dimmed with the lock, a tap gives `SHARE_REASON_MOLD`, and `Bus.jar_picture_requested` is emitted 0 times. Empty jar: hidden. Catch-up running: dimmed, no badge, a tap does nothing, enabled when the job ends. An `attention` sheet waiting: the preview never opens before or over it | T3a (U4), T3b; QA counts the emits | wave 3 |
| AC-43.6 | **Honest card:** `unhealthy`, or `mold_risk` >= 0.3 in any state, shows the HUD's own pill (icon and word, rule 7; "At risk" for `unhealthy`, `STATUS_UNHEALTHY_WORD`), with no stage word, no Best rise tile and no round-day ribbon. Boundary: `mold_risk` 0.2999 is not honest, 0.3 is (`SimConstants.MOLD_WATCH`) | T1 (`honest`), T3b (layout), QA boundary pair | wave 1 (T1), wave 2 (T3b) |
| AC-43.7 | A `seasoned` starter's card says "Mature" through `ShareCardData.stage_key()`. `CARD_STAGE_SEASONED` exists in no catalog (`en.csv`, `pending_*.csv`), and "seasoned" is in narrative's share copy lint (D-130) | T1, QA grep in a lint test | wave 1 |
| AC-43.8 | No card string, in any of the 11 states times honest or not, contains "safe", "healthy", "ready to bake", "ready to eat", a health or probiotic claim, pH or a smell line (spec §23.7). Checked on the strings the card view actually sets, not only on the keys | QA, over T3b's card view | wave 2 |
| AC-43.9 | Every string on the card goes through `tr()`, the wordmark too (LINT-04 on `src/ui/share/**`). "Lives in" is a game place word, never a real location | LINT-04, QA review | wave 2 |
| AC-43.10 | The image is 1080 × 1350, JPEG at quality 0.9, at `OS.get_cache_dir() + "/share/card.jpg"`. After 3 shares there is 1 file in `cache/share/`. The encode runs on a `WorkerThreadPool` task: the main thread spends under 1 ms on it (Mac estimate; the PNG encode took 155 ms, architecture §18) | T3b, QA timing | wave 2 |
| AC-43.11 | A `jar_picture_ready` whose id isn't the latest request is ignored: two quick requests show only the second picture | T3b | wave 2 |
| AC-43.12 | The preview's steps (ux §26.4): (a) `completed` true closes the sheet and the preview, plays the `tap` haptic, shows `SHARE_DONE_TOAST`, stores `last_share_unix` and resets the nudge backoff; (b) canceled returns to the preview and stores nothing; (c) a hand-off error (the desktop stand-in's `ERR_UNAVAILABLE`, or `ERR_BUSY`) keeps the preview, shows `SHARE_FAILED` as words above Share, and Share stays enabled; (d) no picture 5 s after the request shows `SHARE_FAILED`, and a tap asks for a new picture | T3b with a fake bridge that emits `share_finished`; T1 for (a)'s stored fields | wave 2 |
| AC-43.13 | The frame cap is held (`frame_cap_held(&"share", true)`) from the request until the sheet opens, and released on every way out: done, cancel, error, no picture, ✕ and a swipe down | T3b, QA counts holds against releases | wave 2 |
| AC-43.14 | Offline (rule 6, ADR-022): the bridge gets one local path under the cache folder and nothing else. No caption, link, id or device data. The `completed` boolean is never logged (QA greps the device log after a share: the `[share]` line carries `capture_ms` only). LINT-NET passes with the plugin's source in the repo | LINT-NET (done), QA log check (device) | done (lint); device |
| AC-43.15 | `cache/share/` is deleted by Erase all data and by **every** discard: a start over (`retired`), the mold discard (`mold`), any cause (D-132 wave 2 ruling 3, T1's a3b023c). A refused discard (mid-feed) keeps it. `delete_share_cache()` deletes only a folder named `share`: an override pointing elsewhere is left alone, and a missing folder returns OK. The real folder is `OS.get_cache_dir() + "/share"`, which `NativeBridge.is_share_path()` accepts. **QA case:** after a start over and naming, the preview shows the new starter's card, never the old image | T1 (`test_phase8_wave2.gd`: start over, mold discard, erase, the guard, the refused start over); QA integration for the new card | T1 done (in the gate on e8bfb45); QA wave 3 with T3b's preview; device MAN-P8.10 |
| AC-43.16 | On the iPhone: the share sheet opens with the card alone; Save Image shows our permission string (`NSPhotoLibraryAddUsageDescription` from the `.gdip`); `completed` is true after Save Image and Copy, false after a cancel; the jar fades in under the "preparing" state | MAN-P8.2, MAN-P8.3, MAN-P8.4 | device: **partly**, 2026-12-26. Save Image completed and counted. Copy, Cancel, the permission line's words and "the card alone" are not tested |

### AC-44 The daily share reminder (architecture §18.3, mechanics §17.3, ux §26.5, BT-39, BT-40)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-44.1 | **BT-39 as a table over `Notifier.plan_share()`** with a fake forward run: it fires at `share_time_min` on the next local day that passes every rule, at most 1 pending, never outside 08:00 to 21:30. Each skip moves it one day: a share within 20 h, an honest-card day at the fire time, `fridge`, empty, first run, unnamed, the warning alert on the same local day, the backoff pause, `share_reminder` off, `share_offer_seen` false, no permission. Boundary pairs: shared 19 h 59 min ago skips, 20 h 01 min ago doesn't | T1 table test; QA reviews the rows against this list | wave 1 (T1) |
| AC-44.2 | **Same test as the card:** over QA's random states, the plan skips a day exactly when `ShareCardData.honest` would be true for the forward run's state at the fire time (the watch stage, `mold_risk` 0.3 outside `unhealthy`, included) | QA property test | wave 2 (after T1's plan merges) |
| AC-44.3 | The body: Day 7, 30, 100 and 365 give `round_day` (Day 6 and 8 don't), else `at_peak` when the run says `at_peak` or `near_peak`, else `plain`. A round day at peak gives `round_day`. The key is `NOTIF_SHARE_BODY_<VARIANT>`, and Day N is `StarterSnapshot.day_number_of()` at the fire time | T1 | wave 1 (T1) |
| AC-44.4 | Backoff: a `share_planned_unix` in the past at launch or resume counts as delivered. At 3, `share_pause_until_unix` = planned + 7 days. A completed share resets both; a canceled share resets nothing | T1, QA over launch and resume | wave 1 (T1), wave 2 (QA) |
| AC-44.5 | The offer: either offer button sets `share_offer_seen`, and so does a toggle change in Settings first. "Not now" also turns `share_reminder` off. The card rises after the first completed share closes the preview, or on Day 3, never in the same session as the warning-alert offer, the tour, `moldy` or empty | T3b, T1 | wave 3 |
| AC-44.6 | **BT-40:** 14 days away after one backgrounding with both kinds allowed gives at most 1 share nudge and at most 1 warning alert, never on the same local day, and at most 2 pending | T1, QA scenario | wave 2 |
| AC-44.7 | Native ids: `POOL_BASE["share_nudge"]` is 4300 with `POOL_SIZE` 3, so 9 ids in all. A third plan rotates to the third id. `_sweep()` and `all_native_ids()` cover 4300 to 4302. Erase all data and a start over cancel it | T1 | wave 1 (T1) |
| AC-44.8 | A tap that arrives before the game is ready is held until `session_ready` or `resumed`, then opens the preview at the next idle main screen. If an `attention` sheet, the return flow, the tour or naming comes first, they run and the tap is dropped, not queued. Erase and a start over drop a held tap | T1 (buffer), T3b (opening), QA integration | wave 2 |
| AC-44.9 | Local days: the plan uses `utc_offset_s` at backgrounding, and the fire time lands at the player's chosen local time. A DST change or a time zone change between two backgroundings re-plans at the next background. QA cases: a plan made the day before the spring change, and one made in UTC+14 then resumed in UTC-12 | QA scenario (EC-76) | wave 2 |
| AC-44.10 | The time picker: 28 chips from 8:00 AM to 9:30 PM, default 6:00 PM, all through `Keys.format_time()` (12-hour). The chosen chip has the cobalt fill and the ✓ badge (rule 7). 3 across at 100% and 125%, 2 across at 150%, in the layout matrix | T3b, QA layout | wave 2 |
| AC-44.11 | On the iPhone: a reminder tapped on a cold start opens the preview once the main screen is idle | MAN-P8.5 (with `--share-nudge-in`, AC-44.12) | device: **passed** on 90abb80, 2026-12-26 |
| AC-44.12 | **The debug fire time (P8-Q1, T1's ade5b36).** `--share-nudge-in=<s>` sets `DevFlags.share_nudge_in_s` for a whole number from 1 to 172,800 (48 h, the forward run's reach); 0, -5, 1.5, `x` and 172,801 are ignored (0), and a release build parses nothing. With it, the plan at background has one candidate, now + s, instead of the player's time. **Every other rule still applies:** the gate first (the reminder off, the offer not seen, no permission, the fridge, the empty jar, no name), then a completed share within 20 h, an honest-card day and the backoff pause. The nudge counts toward the backoff like any other. The `[timing]` line reads "share nudge plan (background, debug fire in <s> s, fires at <unix>, <variant>)", "... none: <reason>" when a rule skipped it, or "share nudge plan (background, not run: <reason>)" when the gate stopped it. `Session.share_nudge_debug_in_s()` is 0 in a release build, a second gate | T1 (`test_phase8_wave2.gd`); QA's release flag check (LINT-10) | done: T1's test in the gate on e8bfb45; "RELEASE_FLAGS_RESULT: PASS (9 flags, 0 failures; Mac, macOS 4.7.2.stable templates)" on f4be8c7 |

### AC-45 The system text size (architecture §18.4, ux §26.6)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-45.1 | `TextSizeMap.step_for()`: `XS`, `S`, `M`, `L`, an unknown string and `""` give 1.0; `XL` and `XXL` give 1.25; `XXXL` and `AccessibilityM` to `AccessibilityXXXL` give 1.5. All 12 iOS categories plus the 2 unknowns | T1 | wave 0 contract |
| AC-45.2 | The category is read at boot and on focus-in. `Bus.text_scale_changed(step)` is emitted only when the step changes: two focus-ins with the same category emit once | T1 | wave 2 |
| AC-45.3 | The text size row, `text_scale_chosen`, `UiRoot._on_text_scale_chosen`, `SettingsStore.text_scale` and `TEXT_SCALES` are gone. An old `settings.cfg` with `text_scale` loads with no error and drops the key at the next `save_settings()` (D-081's pattern) | T1, T3b; QA: SAVE-22 (§2.4) with an old `settings.cfg` fixture. The coordinator authorized T1, once, to edit QA's `text_scale` lines in the same commit (`tests/layout/layout_capture.gd` line 217, `tests/layout/test_layout_capture_parses.gd` line 187, `tests/integration/test_ac11_save.gd` lines 196 to 211); QA leaves them alone and reviews T1's change in wave 3's full pass | wave 2 (T1); SAVE-22 and the review in wave 3 |
| AC-45.4 | The layout matrix passes at 150% on the SE 3 with every view, and the TAPS line has 0 that opened nothing | `tools/qa/layout_matrix.sh` (default since ced95c3) | wave 1: the default is in; each slice's merge reruns it |
| AC-45.5 | On the iPhone: the game follows a change made in Settings and one made with the Control Center slider, on the next return to the game | MAN-P8.6 | device: **not tested** on the phone (2026-12-26) |

### AC-46 Filling to the brim, and the spill (architecture §18.5, spec §23, mechanics §17.4, BT-33 to BT-37)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-46.1 | **BT-33:** scripted pours stop at `room_g()` 0, which is 776.5 g, and nowhere earlier, for water alone, flour alone and a blend. Pouring out still stops at the 5 g scrape. "Do it for me" never commits more than 776.5 g | QA (`test_hand_feed_repeat.gd`: BT-25 and HF-14 read the capacity from `JarDraft.room_g()`, 1318300); `test_hand_feed_feedback.gd`'s fill to the top; T1 units | done on T1's f9d7f06 and fd803af in a scratch copy: repeat 14 passed, feedback 2 passed |
| AC-46.2 | **BT-34 in the Godot sim:** at 22 °C, the counter, `MATURE`: a brim-full 1:1:1 starts spilling within 60 min and ends with 357 ± 5 g in the jar and 420 ± 5 g spilled; 50 + 100 + 100 never spills; 50 + 250 + 250 starts at 5.4 ± 0.2 h and spills 237 ± 5 g. Against a run with no brim, every state label, `vigor`, `mold_risk`, `maturity` and `starved_h` is identical at every step | QA golden test from V38's numbers (`tests/golden/`), T1 unit | wave 2 (QA, on T1's merged `jar_g`) |
| AC-46.3 | **BT-35, the readers:** the info line's weight, `FeedLimits.hooch_g()`, `FeedLimits.jar_g()`, `JarDraft`'s starting contents and keep clamp, and `VisualMapper`'s level, surface, hooch and band read `Sim.jar_g()`. No file outside `src/sim/` reads `mass_g` for display or limits | T1 units; LINT-MASS (§2.7) | done: T1 in wave 1; LINT-MASS in the gate since f4be8c7 ("RESULT: 3 passed, 0 failed, 0 skipped") |
| AC-46.4 | **BT-35, the event and the line:** `rose_over_top` fires once between two actions, when the spill first reaches 5 g, in catch-up too, never under 5 g, and also in danger (it's neutral). The daily info cap of 4 may drop it. Either way, the next commit or discard writes one journal line (kind `spill`) for the whole total since the last action, rounded to 10 g ("a little" from 5 to under 10 g), just before that action's own entry | T1 (rule), QA integration | wave 2 |
| AC-46.5 | **The fridge case in the return summary (V38 cases 8 and 9, mechanics §8, D-128).** See the scenario below | QA integration | wave 2 |
| AC-46.6 | **BT-36:** `python3 -I tools/sim-reference/sim.py vectors` ends "0 failed" with V33's capacity at 776.5 and V38 and V39 in, and `sim.py trace` plus `diff -rq` against `tests/golden/reference_traces` differs only in `manifest.json`'s `spec` and `capacity_g` lines | the Python lints in `tests/run.sh` (sim-vectors, golden-fresh) | at sci's merge (QA-P8-3: BT-36 quotes 1955 checks; the scientist's branch reports 2058 with V39, D-130) |
| AC-46.7 | **BT-37:** the room-to-rise note shows after the settle and at the twist for 260 g and above, and stays silent at 258 g and below. Never during a pour, and it never blocks the lid | T3b, QA integration | wave 2 |
| AC-46.8 | The picture: `JarFill.height_m()` is 0 at or under 0 ml, exactly 0.162 at 723 ml or more, and never falls as the volume rises. `ContainerProfile.fill_table` equals art's JSON exactly. The band parks at the shoulder (y 0.135) above 642 g. `hooch_m` stays within 0 to 0.025 m | T1 (`test_hooch_m_follows_arts_two_fixes` and the table test), QA property over 0 to 800 g | wave 1 (T1) |
| AC-46.9 | An old save (any QA fixture: `mass_g` at most 200 and `peak_rise` at most 3) loads with `jar_g` equal to `mass_g`, so nothing on screen changes and no migration runs | QA, over `tests/**/fixtures/*.json` | wave 2 |
| AC-46.10 | Split invariance (V17 extended): a 5-day run split at any step gives identical `jar_g` and `overflow_g`, and the same single spill line at the next action | QA property (`tests/property/`) | wave 2 |
| AC-46.11 | **The spill forecast line** (D-132 wave 2 ruling 1, T1's 952eb59). `FeedPreview.spill_forecast_g` is `PeakForecast.spill_g()`: the grams after the feed less `BRIM_G / peak_rise_max`, never under 0, and 0 with no forecast. `spill_forecast_key` is `RESULT_SPILL_FORECAST` ("It may rise over the top.") only when `spill_forecast_g` is at least `SPILL_LINE_G` (5 g) **and** the card shows its forecast line (`window_key` set); else `&""`. Boundaries: a forecast spill just under 5 g shows no line and 5 g shows it; a moldy jar (no window) shows none at any spill; in the fridge the line follows the card's window line, even though the brim-full jar still rises over the top (V38 case 8). A 1:1:1 feed of the usual size forecasts 0 g. The result card shows the line under the window line, through `tr()`; the smear clears at the next commit (a feed or an adjust) | T1 (`test_phase8_wave2_sim.gd`: the 330 to 398 g scan across 5 g, no forecast, the fridge; `test_phase8_wave2.gd`: `preview_feed()`), T3b (the card), T2 (the smear is P1) | T1 done (in the gate on e8bfb45); T3b and T2 wave 2; device MAN-P8.11: **not seen** on the phone (2026-12-26) |
| AC-46.12 | **The smear dries on the clock** (D-131, art §25.8.1, T1's 47d71f1). `VisualParams.spill_dry` = `smoothstep(7 h, 12 h, since_feed_s)`: 0.0 at 0, 6 and 7 h, 0.5 at 9.5 h, 1.0 at 12 and 30 h, and it never falls as `since_feed_s` rises. No save field: it follows `since_feed_s`, so a save round-trip and a catch-up give the same value. 0 on the empty jar. It waits in `VisualParams.PENDING_FIELDS` until T2's smear shader declares it. Drying changes the smear's look, never its color: the paste's own tint only, never the mold overlay, pink, orange, red or fuzz (D-131, rule 5) | T1 (`test_the_smear_dries_from_7_to_12_hours_after_the_feed`), T2 and art (the look), QA property (monotone over 0 to 48 h, split invariance) | T1 done (in the gate on e8bfb45); T2 wave 2; QA wave 3; device MAN-P8.12: **not run** (2026-12-26) |

**AC-46.5, the fridge case, step by step.** Given a `MATURE` starter at 22 °C on the counter, fed brim-full 1:1:1 (258.833 g each, 776.5 g), loose lid, `white_bread`:

| Step | The player | Then |
|---|---|---|
| 1 | Feeds, leaves, comes back after 1 h | One `rose_over_top`, about 0.05 h after the feed, in the return summary or the journal per the usual caps. No peak line yet |
| 2 | Moves the jar to the fridge (a move isn't a commit or discard, so no spill line, and the spill total carries on), leaves for 24 h | No `rose_over_top` in the fridge. The spill keeps creeping during the 1.5 h lag. At most one peak event for this rise cycle (`peaked_while_away`), wherever the peak falls |
| 3 | Comes back, moves the jar to the counter, leaves for 12 h | The starter rises a second time with no feed: peak 1.72 to 1.76×, 5.2 to 5.4 h after the move (V38 case 9). **No** second `rose_over_top`, **no** peak event and **no** peak line, because a rise cycle starts only at a feed (`RuleFacts.cycle_start`). The summary shows the rise as a moment row, `AWAY_ROSE` or `AWAY_FELL`. The info line's weight never rises between actions, and falls as the spill grows from about 183.6 g to 328 to 333 g |
| 4 | Feeds | Exactly one spill journal line, "About 330 g ran down the jar." (the 10 g rounding of 328 to 333 g), written just before the feed's own entry. The keep clamp reads `jar_g` |

QA checks across the whole run: one `rose_over_top` in total; no line repeats between the three summaries; the step 3 summary has no peak line; the spill line appears once, only at step 4. The same run with extra returns every hour in step 3 gives the same events and the same line (AC-46.10). Planned as `tests/integration/test_p8_fridge_two_peaks.gd` on T1's merged `jar_g` readers and `rose_over_top` rule.

### AC-47 Start over (architecture §18.6, mechanics §17.5, ux §26.7, progression §9.2, BT-41)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-47.1 | **BT-41:** from each non-`moldy` state with a starter, "Start a new starter" writes a memorial with cause `retired` (no `MEMORIAL_CAUSE_UNFED` line), empties the jar, goes straight to naming, and `StartAgainAction` makes a starter from `restart` (`at_peak`, maturity 0.2, the counter, Day 1) | T1, QA integration over every state | wave 2 (T1), wave 3 (flow) |
| AC-47.2 | Kept: the journal (the old chapter closed), every memorial, `last_feed`, unlocks, lessons, the trait ring, settings, coach flags, notification choices and the share reminder's state. Reset: the per-starter history, the place (back to the counter), the old starter's waiting events | QA diff of the save before and after, key by key | wave 2 |
| AC-47.3 | While `moldy`, the row opens today's mold flow (cause `mold`), so the discard copy runs (rule 5) | T3b, QA | wave 3 |
| AC-47.4 | `Session.start_over_row()` (T1's ebd3eff): `START_OVER_HIDDEN` before boot, during a catch-up, in the tour, before naming, on the empty jar (it has "Start again") and during a feed (`is_feeding()`); `START_OVER_MOLD_FLOW` while moldy; else `START_OVER_ROW`. `can_start_over()` is true only for `START_OVER_ROW`. `apply()` refuses a `retired` discard during a feed with `NOT_READY_KEY` and while moldy with `REASON_MOLDY`, and a refused one changes nothing (the starter and the card stay) | T1 (`test_phase8_wave2.gd`), T3b (the row) | T1 done (in the gate on e8bfb45); T3b wave 2 |
| AC-47.5 | After `retired` memorials only, the first mold loss still uses `first_restart` (only `mold` memorials count) | T1 | wave 2 |
| AC-47.6 | One `apply()`, one atomic save, and `save.prev` holds the save from before it. A kill after the commit, naming included, relaunches to the empty jar with "Start again" | QA (SAVE-21's real kill, extended) | wave 2 |
| AC-47.7 | The warning alert and the share nudge are canceled, a held nudge tap is dropped, the open feed draft is dropped, `cache/share/` is deleted, and the jar's turn goes back to 0 | T1 (the nudge, the tap, the draft, the folder: done on e8bfb45), T2 (the turn), QA integration (the warning alert re-plan on the empty jar) | T1 done; T2 and QA wave 2 |
| AC-47.9 | **The reminder's state across a start over** (T1's `_start_over_cleanup()`). A nudge planned but not fired doesn't count toward the backoff: `share_planned_unix` goes to 0, and `share_unanswered` and `share_pause_until_unix` keep their values. `share_offer_seen`, `share_time_min`, `share_reminder` and `notifications` are kept (settings stay). The plan's reason is `not_planned` until the next background. The new starter is always the `restart` preset (150 g, maturity 0.2, at peak, the counter, Day 1), whatever `restart_preset()` gives after a mold loss | T1 (`test_start_over_retires_the_starter_and_keeps_the_rest`) | done (in the gate on e8bfb45) |
| AC-47.8 | The confirm: one page whose safe choice, "Keep {name}", is the PrimaryButton at the bottom; "Start a new starter" has the 500 ms double-tap guard; ⚙, Start a new starter, Start a new starter, Pick for me is 4 taps | T3b, layout matrix | wave 3 |

### AC-48 The free 360° turn (architecture §18.7, mechanics §17.6, ux §26.8, BT-42)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-48.1 | A one-finger horizontal drag on the main screen turns the jar 0.5° per pt with no limit: a 3,000 pt drag turns it 1,500°. The camera's yaw stays at the home -12°. The vertical part still pitches the camera | T2 | wave 1 (T2) |
| AC-48.2 | The turn survives a lift and a put-back and a place move. The set-down no longer eases to a whole turn | T2 | wave 1 (T2) |
| AC-48.3 | The lid turns with the jar only while it's on. Off, it stays where it lies | T2 | wave 1 (T2) |
| AC-48.4 | The inspect spoon faces the camera at 8 turns (0°, 45°, ... 315°) | T2 | wave 1 (T2) |
| AC-48.5 | `mold_found`'s close-up frames a colony from each of 8 starting turns (rule 5: the mold must be seen), and `big_bubble` frames its spot. It turns the short way, and cuts under reduce motion | T2, QA capture | wave 1 (T2) |
| AC-48.6 | 100 spins change no sim value, event, journal entry or save: the save is byte-identical before and after | QA integration | wave 2 |
| AC-48.7 | Launch shows turn 0. A start over sets it back to 0 | T2 | wave 1, wave 2 |
| AC-48.8 | Inertia (τ 250 ms) is off under reduce motion, and stops before any inspect, smell, feed, event or "Show me" camera move | T2 | wave 1 (T2) |
| AC-48.9 | In feed mode, drags stay with the feed and the jar doesn't spin | T2, QA HF rows | wave 1 (T2) |
| AC-48.10 | QA's own tests that read `rig.yaw` after a one-finger drag move to `world.hold.turn_deg` (T2's list, asked for in wave 1) | QA | done (561250e, QA-P8-7) |
| AC-48.11 | **The mold close-up near the brim** (the coordinator's wave 2 ruling on D-132's rule 5 item; T2's 3b539eb on `t2-p8-w2` cites it as D-133, which isn't in `decisions.md` at e8bfb45, QA-P8-10). Given a moldy jar, when `mold_found`'s close-up runs: (a) **with the starter's top below about 142 mm, nothing changes**: the camera finds the top through the glass with the lid on (at 135 mm, a 15° pitch). (b) **Above about 142 mm**, where no pitch down to the close-up's lowest sees the top past the lid, the view lifts the lid along its trip path with no twist, the camera looks at the real top (38°), and the lid goes back on as the camera releases. A cancel mid-lift puts it straight back; reduce motion cuts it. Throughout (b), **view only**: `JarLid` stays on and locked, 0 `Bus.lid_changed`, 0 lid sounds, 0 lid haptics, no lid gestures (a tap, a twist or a drag on the lid does nothing), no spoon, no wisps; `apply()` of a feed still returns `MOLD_FEED_BLOCKED`; the save is byte-identical before and after; and the mold drawn is `VisualMapper.from_state()`'s alone, never more than the sim put there (rules 2 and 5) | T2 (`test_lid_sight.gd`: the 142 mm switch, the cancel, reduce motion); QA integration: the emit, sound and haptic counts, the blocked feed and the save bytes at 135 mm and at 150 mm | wave 2 (T2); QA after T2's merge; device MAN-P8.13: **not run** (2026-12-26) |

### AC-49 Bag names, pour streams and close-up bubbles (architecture §18.8, §18.9, art §25.1 to §25.3, ux §26.10)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-49.1 | Each bag and the jug has a screen tag: its 18 pt icon and its name through `tr()`. Tags show with the controls and hide with them while working by hand. They never overlap each other or the live plate on the SE 3 (100%, 150%) and the 17 Pro Max. A touch on a tag reaches its prop | T3b, layout matrix's `counter` view | wave 2 |
| AC-49.2 | One stream at a time. Its mesh RID is the same at the start and the end of a pour (no rebuild), and a pour allocates nothing per frame. Reduce motion keeps the stream and drops the splash and puff | T2 (the RID test QA asked for) | wave 2 |
| AC-49.3 | The heaviest feed adds at most 9 draw calls (the flour stream's 4 and the 5 optional `Label3D` words), under 30 in total, read from the feed's `[render]` probe line | QA, from the device line | device |
| AC-49.4 | Close-up bubbles add no draw calls (held_3x `draw_calls` max equal with the switch on and off) and show only what the state produced (rule 2): pocket coverage follows `rise`, never above the peak's, capped near 60%. Tier A keeps today's look | `perf_6d_mac.sh --modes=close_bubbles` (draw calls), T2, art review | wave 2 |
| AC-49.5 | `TAP_SIDE` replaces `TAP` for the side mask, and the jar goldens are rebaked once, in the same merge | T2, QA golden review | wave 2 |
| AC-49.6 | The A/B bars (PERF-P8-STREAM-mac, PERF-P8-BUBBLES-mac, §7) and the device bars (PERF-P8-STREAM, PERF-P8-BUBBLES) | QA | Mac: NOISY at the exit, no verdict (§10). Device, 2026-12-26: PERF-P8-STREAM **passed**, PERF-P8-BUBBLES **not measured** |

### AC-50 The UI rework, direction B (architecture §18.10, ux §26.2, §26.3, D-130)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-50.1 | **U0:** LINT-COLOR passes, and nothing moves (the layout matrix passes as before) | LINT-COLOR (done), layout matrix | done: "RESULT: 29 passed, 0 failed" for `--filter=lint_` on 1318300 |
| AC-50.2 | **U1:** `tests/unit/ui/test_palette_contrast.gd` computes WCAG ratios from the tokens: text pairs at least 4.5:1, non-text at least 3:1, the butter control's 2 pt ink edge checked rather than its fill, and the status icon-and-word rule (rule 7). `disabled` is 7E8AA0. Cobalt `select` is checked on its plate | T3a (QA reviews the pairs) | wave 1 (T3a, 503eecc) |
| AC-50.3 | **U2, U3:** each slice's merge passes `tests/run.sh --strict` and the layout matrix at 100% and 150% | QA at each merge | wave 2 |
| AC-50.4 | **U4:** the dock reads Smell, Inspect, Feed (raised, center), Place, Journal on screen, while `vision.md`'s action ids and order are unchanged (LINT-09). Share sits left of ⚙ with a 44 pt hit area. The jar region rules hold: 160 pt under sheets (D-062) and the feed's fixed framing (ADR-020) | T3a, LINT-09, layout matrix | wave 3 |
| AC-50.5 | The launch color B1B4B5 is the same in the splash, the clear color, the storyboard, the icon render and `UiPalette` (D-130) | QA lint over the 5 places | wave 1 (T1, art, T3a); QA's lint in wave 2 |
| AC-50.6 | **U5, B's readings (ruling A, 2026-12-23):** on all 6 profiles at 100%, 125% and 150%, measured from the nodes: (1) the chips show all three readings or none, never 2; (2) at 100% with a steady reading, the temperature, `Day N` and the weight all show, whole and unclipped, for ux's example (Counter 22 °C, Day 12, 148 g) and the longest everyday steady reading (Proofing box 30 °C, Day 365, 776 g); (3) elsewhere AC-38.15's ladder holds: the weight shows exactly on rung 0, every earlier rung is wider than the block, and the temperature, the day and the trend (word, or icon on rung 4) never drop. 4- and 5-digit days stay with AC-38.15 and EC-43 | `test_ac38_info_line.gd::test_ac50_6_...` (90 cases); the layout matrix's chip check and its 100% steady weight check | wave 3: failed on 6c29f8d, 32 messages: 2 chips in 25 cases, no weight at 100% steady in 7 (360x640 and SE twice each, 411x914, 17e, 17 Pro once). Passes on T3a's 1828e23: "PASS ... (892 checks)" |
| AC-50.7 | **U5, the status strip:** on screens 660 pt and up the status is B's strip above the dock, one button, and `Hud.bar_top()` is its top. The "Put lid on" pill sits 12 pt above the strip (1 pt slack). The strip hides while the jar is held and on the empty jar. 360x640 keeps the pill in the tag with no strip, and Feed rises only at 700 pt and up | the layout matrix's lid_off view (`bar_top()` against the strip's top); AC-38.13; T3a's `test_hud_layout.gd` | wave 3: matrix on ade3984 (T3a 1828e23 + QA), Mac estimate: lid_off "above_strip=12.0" on the SE 3 at 100% and 150% and the 17 Pro Max; hints "25(strip)" at 100% (widest 204 of 235 pt on the SE 3), "hidden(word only)" at 150%; "RESULT: PASS (27 views, 0 failed, 0 crashed)" |

### AC-51 The layout matrix's default (D-128, D-109 adjusted)

| ID | Given / When / Then | Check | Status |
|---|---|---|---|
| AC-51.1 | `tools/qa/layout_matrix.sh` with no flags runs the SE 3 at 100%, the 17 Pro Max at 100% and the SE 3 at 150%: 3 boots, 27 views. `--runs=device:text,...` picks exact pairs; `--devices=` or `--texts=` alone crosses with the other's default; a bad pair exits 2 | QA (ced95c3); dry runs with `GODOT=/usr/bin/true` listed 3, 4, 1 and 1 runs for the default, `--texts=1.0,1.25`, `--devices=iphone_17e` and `--runs=iphone_17_pro:1.25`. The real default run on `qa-p8-w1` rebased onto 24cb600 (2026-12-23): "RESULT: PASS (27 views, 0 failed, 0 crashed) Mac estimate", TAPS 15 sheet taps, 0 opened nothing | done |

### 3D.1 Findings so far (updated 2026-12-26)

| ID | Sev | Finding | Status |
|---|---|---|---|
| QA-P8-1 | S3 | **LINT-02 never existed as a test.** §2.7, AC-31.1 and §3B.12 listed it as automated since Phase 2, but no file implemented it, so hard rule 6 had no check in the gate. | Fixed by LINT-NET (ea2a3f9), which covers LINT-02's list and architecture §18.1's |
| QA-P8-2 | S4 | **A Mac A/B needs repeat runs and the phone's renderer.** `--rendering-driver vulkan` alone fell back to Forward+ ("Vulkan 1.2.334 - Forward+"), not the phone's Forward Mobile, so the modes also pass `--rendering-method mobile` ("Vulkan 1.2.334 - Forward Mobile" since). Each mode throws away a warm-up run, alternates off and on pairs (`--ab-runs=2`), and judges the median of the per-run p50s against the bar, with the runs' own spread as the noise floor: over the bar but within the noise prints INCONCLUSIVE, never PASS or FAIL. QA's A/A run (both switches planted as no-ops in a scratch copy, so off and on are the same game; load average 14, Mac estimate): stream GPU p50 per run off 2.55/2.60, on 2.54/2.69, +0.04 ms, noise 0.16 ms; close_bubbles held_3x off 4.53/4.76, on 4.90/4.83, +0.22 ms, noise 0.23 ms, draw calls 7/7. A first A/A run is discarded: another track's windowed capture overlapped it. | Built (68e8f3d, 2177e3a) |
| QA-P8-3 | S4 | BT-36 quotes "Checks: 1955 run, 0 failed"; D-130 reports the scientist's branch at 2058 with V39. AC-46.6 gates on "0 failed", not the count | For game-designer to update BT-36 |
| QA-P8-4 | S3 | **Near-capacity coverage was lost when the capacity moved to 776.5 g.** `tools/qa/free_feed_ref.py`'s masses stop at 182 g, and `test_hand_feed_limits.gd`, `test_hand_feed_hooch.gd` and `test_prop_jar_draft.gd` list jars up to 230 g, so nothing near the brim is checked there. A jar over `BRIM_G` can no longer exist (`jar_g` caps it). | QA, wave 2: lists relative to the capacity, and `free_feed_ref.json` regenerated once, with the owner's OK |
| QA-P8-5 | S3 | At T1's fd803af the strict gate had 5 failures: 4 in QA's files (BT-25, HF-14 and the feedback test hard-coded 200 g; fixed in 1318300) and T2's `test_hand_feed_world.gd::test_the_jug_stops_at_the_room_and_hovers_back` | T1 reported T2's to the director |
| QA-P8-6 | S3 | **QA's own miss:** ced95c3 changed `layout_matrix.sh`'s default, and `test_layout_capture_parses.gd` still asserted the old `DEVICES` and `TEXTS` lines. QA ran the lints and the changed scripts but not that test; T2 found it in a combined gate (T1 + T2 + QA). | Fixed in f391a9e |
| QA-P8-7 | S3 | **The free turn moved one-finger drags off the yaw.** 7 QA tests read `rig.yaw` after a horizontal drag (T2's list): AC-03.10, AC-03.12, AC-38.13, HOLD-04, LID-02 twice, and AC-41.6's turn-away, which now pitches instead. They read the jar's turn (`jar_turned`, `world.hold.turn_deg`) or the yaw, so they hold before and after T2's merge, and the "never moved" checks now also require the jar not to turn | Fixed (561250e): AC-03 3 passed, AC-38 6, 6B input 10, 0 failed, on `qa-p8-w1` and on t2 c6296b4 + t1 e4aabff + QA |
| QA-P8-8 | S3 | **MAN-P8.5 as written couldn't pass after MAN-P8.4.** P8.4's Save Image and Copy are completed shares, and a completed share within 20 h skips the nudge (`shared_recently`), with the debug fire time too (AC-44.12: every other rule still applies). Three debug tries that fire without a completed share also start the 7-day pause (`paused`) | Fixed in the checklist: MAN-P8.5 now runs before any completed share, reads the `[timing]` line, and says what to do for each reason |
| QA-P8-9 | S4 | `src/sim/visual_mapper.gd` (T1's 47d71f1): the doc line for `side_size_of()` ("the side layer's size for `rise_eff`...") sat above `spill_dry_of()`, so the smear's function carried the side layer's doc and `side_size_of()` had none | Fixed by T1 at d602888 on `t1-p8-w2` (comments only; T1 ran the sim tests, 266 passed, 0 failed). Not on the phase branch yet |
| QA-P8-10 | S4 | The mold close-up ruling (AC-48.11) is called D-132's in the coordinator's brief and D-133 in T2's 3b539eb, and neither `decisions.md` row at e8bfb45 has the 142 mm rule (D-132 says only "the surface seen through the glass just under the shoulder") | For the director: record it under one id |
| QA-P8-11 | S2 | **U5 (6c29f8d) drops the weight at 100% and shows 2 chips.** The chips run 6A's ladder, so where three don't fit they show 2. ux's own example on the SE at 100% needs 324 pt of chips in a 311 pt block and shows "Counter, 22 °C" and "Day 12" without 148 g; 360x640 too; "Proofing box 30 °C · Day 365 · 776 g" steady drops it on 360x640, 411x914, the SE, the 17e and the 17 Pro. Ruling A (coordinator, 2026-12-23): chips are all three or none, else 6A's line, and 100% steady always shows the weight | Fixed by T3a in 1828e23: the SE and 360x640 at 100% show 6A's line with all three; AC-50.6 passes (892 checks) |
| QA-P8-12 | S4 | **Test technique: a pushed mouse click never presses a Button headless.** Godot's BaseButton presses only while the mouse hovers it, and the headless window gets no hover (`gui_get_hovered_control()` stays null), so AC-38.13's first U5 draft saw `gui_input` on the strip but no `pressed`. A screen touch has no hover rule and presses it, as a finger does on the phone. Taps on Buttons in integration tests use `InputEventScreenTouch`, or emit the signal after checking the hit (as `test_backfill.gd` does) | Noted; AC-38.13 taps the hint with a touch |
| QA-P8-13 | S4 | **The `[share] capture_ms` line says "(Mac estimate)" on the iPhone too.** `src/view/share_capture.gd:111` ends the line with a fixed " (Mac estimate)", and the line prints on every platform. MAN-P8.8 reads it from the device log, where the number is an "iPhone 13 Pro (device)" number, so the log mislabels a device result (test-plan §7's labeling rule, CLAUDE.md). Found reading the code for the session list (2026-12-23, 4d8aee5). Suggested fix: add the label only off a phone, `" (Mac estimate)" if not OS.has_feature("mobile") else ""`, as the device probe's lines carry none | **Fixed** in c66e9c2 (merged at f175370, in the session's build). `ShareCapture.timing_label()` gives "device" on iOS and "Mac estimate" elsewhere. QA checked the code and ran `test_share_capture.gd` on 47c25fb: "RESULT: 2 passed, 0 failed, 0 skipped". On the phone, all 4 `[share]` lines ended "(device)" (90abb80, 2026-12-26). An Android phone would still read "Mac estimate", so the Android phase has to add it |
| QA-P8-14 | S3 | **A button pour's tag covers a bag's name tag.** While a pour runs from the buttons, the controls stay up, so the bag names show with the pour tag, and `CounterControls.place_bag_tags()` keeps the names clear of the plate only (`keep_out = [plate.get_rect()]`), not of `pour_tag`. ux §26's tag rule is "Tags never overlap each other or the live plate". Mac sweep on the 17 Pro Max at 440x956, 1x (34dd480's code, Mac estimate): holding Flour, the "Bread flour +1 g" pour tag sits on the lifted bag's own "Bread flour" tag; holding Water, "Water +470 g" covers the lower half of the "Bread flour" tag. Pouring by hand hides the controls and the names, so only the button path shows it. Suggested fix: while `pour_tag` shows, add its rect to `keep_out`, or hide the poured prop's own name tag, since the pour tag already names it (ux's "Touch" row) | **Fixed** in 5a6135b (merged at d55fdd3, in the session's build). The names keep clear of the pour tag and the tooltip, and the prop under either tag hides its own name. The fix also lets both tags leave again. QA checked the code and ran `test_phase8_tag_overlap.gd` on 47c25fb: 6 passed, 0 failed. In a scratch copy with the fix taken out, all 6 fail. Mac only: nobody looked at it on the phone |
| QA-P8-15 | S2 | **The baked shaders never matched what the iPhone asks for, so the phone compiled them on the first launch after an install or a shader change.** 90abb80's first launch took 8,609.3 ms to the first jar frame, with 11 shader cache misses and 48 shaders compiled (iPhone 13 Pro (device), 2026-12-26). The phone keeps what it compiles, so later launches hid it. **Cause, three parts (D-137):**<br>- The Mac baked with desktop renderer values that are part of a shader's name.<br>- The baker visits only materials saved in files, and ours are built in code.<br>- Godot's export cache packed the old version of an edited shader. | **Fixed** in a9ec0af (T1, merged at 00ae125). **On the phone (22f75b7, empty cache):** 0 misses, 0 compiles, 3,659.7 ms, which the user accepted for this case (D-138, PERF-05). **Two checks guard it:**<br>- `tools/build/check_shader_bake.py` stops a baked iPhone export whose pack doesn't match. QA ran it on the 2026-12-26 pack with the two logs that had misses: "SHADER_BAKE_PCK PASS: 31 3D shaders in the iPhone's group, 95 shader files, 30.7 MiB", and all 12 missed shaders are in the pack.<br>- `tests/unit/core/test_shader_bake.gd` fails in the gate when a new shader or stock material isn't listed, or a phone-only setting would change a shader. QA ran it on 47c25fb: "RESULT: 3 passed, 0 failed, 0 skipped".<br>**What they can't see:** without `--log`, the pack check counts materials, so an old version of an edited shader still counts as one. Only the export script's clearing of the cache stops that. After a shader edit, run the check with `--log` on the next phone log |
| QA-P8-16 | S3 | **Parts of MAN-P8 couldn't be read as QA wrote them.**<br>- **P8.1:** no boot line prints `supported` or `text_size_category()`. There is none in `src/core/native_bridge.gd`, its backends or the session's logs.<br>- **P8.7, the held jar:** only the feed runs at 120 (D-124). The held jar runs at 60 unless the launch has `--max-fps=120`, and the list didn't say so. No log line covers it, and F3 shows only p50 and p95, so "99% in one refresh" and "no frame over 25 ms" can't be read at all.<br>- **P8.7, draw calls:** `[render]` prints on the main screen only, never during a feed, so PERF-P8-DRAWS has no reading.<br>- **P8.9:** the 10 steps for the user had no crumb feed | Checklist fixed (§6). **Open, for the director to route:** T1, one boot line with `supported` and the text size category; T2, a line for the held jar with the `[feed]` line's refresh counts, and draw calls on the `[feed]` line. Until T2's line exists, the held jar can be recorded but not passed |
| QA-P8-17 | S4 | **The main screen's total draw calls are over the 30 in PERF-06 and AC-35.1.** The idle `[render]` lines read 8 in 3D plus 31 for the UI, 37 on the first launch (iPhone 13 Pro (device), 90abb80, 2026-12-26). It isn't new: Phase 5's phone line read 8 plus 30. Idle held 30.4 to 30.5 fps at its 30 cap, so nothing is slow | Open, for the director and the architect: either the 30 means 3D only, or the UI needs a budget of its own |

**`free_feed_ref.json` at T1's fd803af (reviewed 2026-12-22):** PASS. The diff is one line, `capacity_g` 200.0 to 776.5. Regenerated from that commit's `sim.py` with `python3 -I tools/qa/free_feed_ref.py` ("432 states, 1600 cases, 1317 with notes"), it is byte-identical (`cmp`).

## 4. Sim and time tests tied to the specs

### 4.1 Sim spec v1

ε is 1e-6 for unitless values and 1 s for times.

| Spec v1 rule | Test |
|---|---|
| Ranges (§1) | PROP-03 |
| `moldy` latches at `mold_risk` ≥ 1.0. A feed on `moldy` is refused and changes nothing (V14). | SIM-DER-01 (1.0 − ε / 1.0), PROP-05, INT-07 |
| `unhealthy` at `mold_risk` ≥ 0.5 | SIM-DER-02 (0.5 − ε / 0.5) |
| `dormant`: `ferm(temp_c)` < 0.30 (below about 11 °C), or `starved_h` ≥ 60 weighted h | SIM-DER-03 (ferm 0.30 − ε / 0.30), SIM-DER-04 (`starved_h` 60 − ε / 60) |
| `recovering`: `vigor` < 0.6, or `vigor_at_feed` < 0.75 | SIM-DER-05, SIM-DER-06, each at its boundary |
| Rise phases, first match wins (§12.1) | SIM-PHASE-01 to 07, each rule at its boundary: food 0.10, `since_feed_s` 3,600, rise 1.05 and 1.15, 0.94 × `peak_rise`, `rise_rate` 0.2 and 0.75 × `peak_rate`, food 0.25 × `food_at_feed` |
| Precedence (§12.2) | SIM-PREC-01, every pair |
| One `sim_rng` draw per feed, stored as `feed_u`. `feed_jitter = 0.95 + 0.10 × feed_u`. `big_bubble` is deterministic from `feed_u`. | SIM-RNG-01 (within bounds, stored, never redrawn on load, exactly 1 draw per feed), PROP-13 |
| 60 s Euler grid, exactly invariant to splits | PROP-01, V17, CLK-18 |
| Keep from 1 g up to `mass_g`. Keep 0 is rejected. | V11, plus a rejection test. Unreachable from the slice UI (derived discard). |
| 12 feeds, 10 min apart | V10, EC-04 |
| 1:50:50 | V4, V11 (sim-level, P2) |
| Optimum and falloff | PROP-06, V2, V12 |
| Mold accrues only with `food` < 0.10 and `starved_h` > 24. `mold_t` ramps with temperature. | PROP-04, SIM-MOLD-01 (24 − ε / 24 + ε weighted h) |
| Multiplier cap 2.2: warning to mold ≥ 60 h (bound 60.6 h), watch to mold ≥ 77 h (bound 77.7 h), at any temperature | SIM-WARN-03: sweep 4 to 40 °C in 1 °C steps, every cover, RH 30 to 70%. Assert warning to mold ≥ **59 h** and watch to mold ≥ **76 h** (the spec's test floors). Both exceed L-6's 48 h "anywhere" floor. |
| Watch stage: `musty` shows and is listed first at any temperature (§13, fixed after QA's cold-damping finding) | SIM-WARN-01: no `musty` below 0.3. From 0.3, `musty` ≥ 0.2 and listed first, at `temp_c` 0 to 40. |
| Fridge `mold_risk` reaches 0.12 to 0.15 in 14 d | L-8, V13, V15 |
| A feed multiplies `mold_risk` by 0.3 | PROP-08, V9b |
| Counter neglect (V9): hungry 12.4 to 12.8 h, dormant 74 to 77 h, watch 72 to 80 h, unhealthy 104 to 111 h, moldy 207 to 219 h | V9, BT-7, L-4 to L-7 |
| 30 days away (V13) | EC-01, EC-02 |
| Once a day for 14 d at 22 and 24 °C: vigor ≥ 0.8 (measured min 0.89 and 0.83), `mold_risk` 0, never `recovering`, `dormant` or `unhealthy` (V16) | V16, L-1 |

### 4.2 Game designer (game-mechanics §7 to §10)

Defaults: `white_bread`, 100%, `loose_lid`, `counter` 22 °C. Steady state means 3 days of BT-1.

| ID | Scenario | Pass condition |
|---|---|---|
| BT-1 | 1:2:2, fed 08:00 and 20:00, 14 d | Never `unhealthy`. `mold_risk` < 0.3. At least 1 `at_peak` per 24 h. 0 attention events. `hungry` ≤ 4 h a day. |
| BT-2 | 1:5:5, fed 19:00, 14 d | Never `unhealthy`. `mold_risk` < 0.3. `at_peak` starts 9 to 13 h after each feed. 0 attention events. |
| BT-3 | 1:2:2, fed 07:00 and 22:00, 14 d | As BT-1, plus no nudge is created between 22:00 and 08:00. |
| BT-4 | Weekend in the fridge | 0 attention events. `mold_risk` < 0.3. `peak_rise` ≥ 85% of the pre-weekend value within 2 feeds. |
| BT-5 | 24 h away | `hungry`, no attention event. 1 feed gives ≥ 85% `peak_rise`. |
| BT-6 | 14 d in the fridge | Never `unhealthy`. Normal rise within 2 feeds. |
| BT-7 | Neglect on the counter | `unhealthy` ≥ 96 h. `moldy` ≥ 168 h. At least 72 h from `unhealthy` to `moldy`. At any location or temperature: at least 48 h (SIM-WARN-03 asserts 59 h). |
| BT-8 | Rescue at `unhealthy` onset | Out of `unhealthy` after 1 feed. Normal rise within 3 feeds. |
| BT-9 | 30 d of BT-1 | 0 attention events. ≤ 2 nudges per local day. |
| BT-10 | Determinism | Same states, events and summary, byte for byte (PROP-02, PROP-12). |
| BT-11 | Forecast | With the environment unchanged, `at_peak` starts inside the forecast window for 100% of feeds. Run over all slice presets, flours and locations, 1,000 seeds. |
| BT-12 | Tutorial demo (B6) | From feed to `at_peak` in 90 to 120 s of wall time. The demo steps a **temporary copy** of the state and never scales `Clock` (game-mechanics §8.1, `Demo.run` in architecture §5.5). The real save is created at `at_peak` with timestamps set to now. The saved state's `sim_time_unix` equals `grid(now)` at creation, and `meta` shows no time scale. |
| BT-13 | Taps | AC-05.3, AC-05.4 |
| BT-14 | Pacing, twice daily, from maturity 0.2 | `steady` by days 5 to 8, `mature` by 12 to 18, `seasoned` by 45 to 60 (v1: 6, 16, 51.5). |
| BT-14b | Pacing, once daily | Each stage within 1.5× its BT-14 day (v1: 8, 21, 69). |
| BT-15 | Return flow | AC-09.3 |
| BT-16 | No dead ends (L-11) | For each non-`moldy` state fixture, apply the corrective action (a feed, or a move to `counter` for a cold `dormant`). Within 6 h, the state is equal or lower in precedence and `mold_risk` hasn't risen. |
| BT-17 | Feed amounts (revised for D-087, D-090). **6D:** kept as a sim check on the three reference recipes, with no tiles in the UI | Mature starter at `counter`, maturity 0.2 and 0.6, every hydration. The forecast `at_peak` start falls in 4 to 7 h for `light`, 7 to 10 h for `medium` and 10 to 16 h for `hearty`. At the other places the order is strictly `light` < `medium` < `hearty`. (Phase 3 wording: "Each answer suggests exactly its preset"; the schedule question is gone.) t1-core's `test_phase6_sim.gd` runs it (5ba5e96). |
| BT-18 | Tile grams. **Retired by 6D** (no tiles); `from_preset()` stays for the golden recipes | For every tile × hydration preset, the grams are `roundi()` of `from_preset`, and Mix applies exactly those grams (AC-39.4). |
| BT-19 | Day N | Day 1 on the adoption day, Day 2 on the first snapshot after local midnight, Day 1 when read at once after adoption, and never 0 for a living starter (AC-38.5). |
| BT-20 | Holding has no sim effect | 10 min of lift, turn, zoom and put back gives the same starter, environment, events and journal as the same play without holding (AC-41.1). |
| BT-21 | Assists equal the quick path. **Replaced by BT-24 in 6D** | Every hand-feed step on its assist gives exactly the quick path's action for the same plan (AC-42.1). |
| BT-22 | A feed cut short applies nothing (6D: at every point, AC-42.2) | ✕, a background of 10 min or more, or a kill at every step before the lid is back on: everything equals a run where the feed never started (AC-42.2). Under 10 min resumes (AC-42.3). |
| BT-23 | Bounds. **Replaced by BT-27 in 6D** | Gestures pushed past every bound: every applied feed lies inside game-mechanics §15.4's bounds, and the assist always gets the player out (AC-42.4). Spec v1.2's V22 and V26 cover the sim side. |
| BT-24 | "Do it for me" repeats (mechanics §16.3) | After any feed X, from a fresh counter: the applied action equals X field by field, hooch choice included, whenever the jar holds X's keep. No last feed: 50 g kept, 50 g `white_bread`, 50 g water. After a lost starter and Start again: still X, clamped if needed (AC-42.22). |
| BT-25 | Repeat clamps (§16.3) | A jar J under X's keep K: kept J, each part round(grams × J ÷ K), each flour at least 1 g. Over 200 g: total at most 200 g. "Within rounding" measured as each part within 0.5 g of the exact scaled value plus at most the 1 g correction (QA-P6-34). Mid-feed it never pours starter back or takes flour or water out (AC-42.22). |
| BT-26 | Any order (§16.2) | Seeded random sequences inside the limits: never refused, the commit equals the draft's grams exactly, and a pour-out after an addition keeps the ratio and shares within 1e-9 relative (AC-42.20). |
| BT-27 | Only physical limits (§16.5) | Adding stops at 200 g and pouring out at 5 g; nothing else stops at any ratio or hydration, and no note blocks the lid (AC-42.4). |
| BT-28 | The usual-range word (§16.5) | Silent inside 1:1 to 1:10 and 60 to 125%, edges included; never during a pour or within 1 s after it, nor while flour or water is 0, except from the lid twist; shown after the settle for 1:0.5, 1:12, 55% and 130% (AC-42.25). |
| BT-29 | Journal lines (§16.11) | One line per committed feed with ratio, hydration, flours (shares summing to 100) and grams kept: "1:19:20" for 5 + 97 + 98, "1:0.5:0.5" for 100 + 50 + 50. Entries saved before 6D, `_GRAMS` ones included, still render (D-116 keeps those keys) (AC-42.9, 42.28). |
| BT-30 | Hooch in any order (§16.2) | First move a pour: `pour_off`, the scale drops by the whole `hooch_g`. First move a stir: `stir_in`. Neither: `stir_in` (AC-42.6; QA-P6-33 for a jar under 7.1 g). |
| BT-31 | No flour (§16.7) | Only a pour-out, water or a stir: no feed rule runs, `mass_g` drops by the grams poured, one `adjust` entry. Nothing done: nothing applies. 1 g of flour into 150 g: a feed for every rule, but no `comeback` or `rescued` count (AC-42.26). |
| BT-32 | The dry crumb (§16.5) | 50 g kept + 100 g white flour, no water, at the counter: `dormant` (dry) at once, `unhealthy` from about 102.6 h, `moldy` no sooner than 168 h, then the revival numbers in mechanics §16.5. QA checks the sim side through DIFF-01 (T28, T29) and `scenario/dry_crumb` (AC-42.29). |

| ID | Leniency floor (game-mechanics §9) | Test |
|---|---|---|
| L-1 | Once or twice a day at `counter`, any P0 ratio: never `unhealthy` | BT-1, BT-2, plus a 1:1:1 once-a-day run for 14 d |
| L-2 | 1 day unfed: `hungry`. 1 feed gives a near-normal rise. | BT-5 |
| L-3 | 3 days unfed: `dormant`. Normal within 3 feeds (v1: 1 recovering feed, normal by feed 2 to 3). | V9 at 72 h, then a recovery check |
| L-4 | Earliest `unhealthy` ≥ 4 d at `counter` (v1: 4.5 d at counter, 3.5 d at `warm_spot`) | BT-7, V9 |
| L-5 | Earliest `moldy` ≥ 7 d at `counter` (v1: 8.9 d at counter, 7.1 d at `warm_spot`) | BT-7, V9 |
| L-6 | `unhealthy` to `moldy` ≥ 72 h at `counter`, ≥ 48 h anywhere (v1: 106 h at counter, about 86 h at `warm_spot`) | BT-7, AC-10.10, SIM-WARN-03 |
| L-7 | Watch stage (`musty`) to `moldy` ≥ 96 h at `counter` (v1: 138 h) | SIM-WARN-02 at `counter`. At any temperature, the spec's cap gives ≥ 77 h (asserted at ≥ 76 h, SIM-WARN-03). QA reports the measured `warm_spot` value. |
| L-8 | `fridge` never molds within the 14-day cap. Normal within 2 feeds. | EC-02, V7, V13 |
| L-9 | Any feed before `moldy` lowers `mold_risk`. Out of `unhealthy` after 1 feed, normal by feed 3. | PROP-08, BT-8, V9b |
| L-10 | No single action causes a loss | For every state fixture except `moldy` and every slice action: the result is never `moldy`. |
| L-11 | No dead ends within 6 h | BT-16 |

**Event rules** (§7.2 and §7.3):
- **Caps** above (AC-10.2).
- **One-time cooldowns:** `first_rise`, `first_acetone`, `getting_stretchy`, `trait_revealed` (per trait), `mold_found`.
- **Timed cooldowns:** `hungry_again` 12 h, `hooch_forming` 24 h, `back_to_strength` 24 h, `off_to_nap` 24 h, `fed_before_peak` 72 h, `warm_and_quick` 72 h, `big_bubble` 48 h (max 1 a day).
- **Per-episode cooldowns:** `waking_up` once per fridge stay. `peaked_while_away` once per rise cycle. `warning_signs` once per `unhealthy` episode, re-armed after 24 h out of it.
- **Randomness:** `big_bubble` is now deterministic from the stored `feed_u` (spec §17). The same save always gives the same ambient events.

**Return flow** (§8):
- Show it only when away ≥ 60 min with a change.
- At most 3 lines plus 1 prompt (an attention, else the newest valid nudge).
- Keep priority: attention > milestone > peak > hunger and hooch > other info > ambient.
- Drop order: ambient, then merged same-kind info, then the oldest info.
- More than 14 days: the summary says the time was long.

### 4.3 State reachability recipes (AC-04.2)

| State | Recipe | Check at |
|---|---|---|
Spec §12.2's typical day at 22 °C after a 1:1:1 feed:

| Phase | Window |
|---|---|
| `freshly_fed` | 0 to 0.3 h |
| `developing` | to 1.0 h |
| `active` | to 4.9 h |
| `near_peak` | to 6.1 h |
| `at_peak` | to 7.5 h |
| `collapsing` | to 12.8 h |

Each check time below sits at least 0.3 h inside its window, to absorb jitter and drift.

| State | Recipe (`MATURE` fixture, 22 °C unless noted) | Check at |
|---|---|---|
| `freshly_fed` | Feed 1:1:1 | t + 6 min |
| `developing` | Same | t + 0.65 h |
| `active` | Same | t + 3 h |
| `near_peak` | Same | t + 5.5 h |
| `at_peak` | Same | t + 6.8 h |
| `collapsing` | Same | t + 10 h |
| `hungry` | Same, unfed | t + 14 h (V9: from 12.4 to 12.8 h) |
| `dormant` | Unfed on the counter, or a move to the fridge | t + 80 h (V9: from 74 to 77 h), or 3 h after the move (1.5 h thermal constant) |
| `recovering` | 14 d in the fridge, then feed on the counter (V7) | t + 2 h |
| `unhealthy` | Unfed on the counter | t + 115 h (V9: from 104 to 111 h) |
| `moldy` | Same | t + 225 h (V9: 207 to 219 h) |

---

## 5. Edge-case catalog

| ID | Player | Setup | Expected | Check |
|---|---|---|---|---|
| EC-01 | Leaves for a month, starter on the counter | Reopen at T + 30 d | Capped at 14 d. `moldy` latched at about 8.9 d (V13). The time-lapse passes the warning stages. The summary names when the warnings began. `mold_found` shows, with no guilt copy. `warning_signs` is in the journal at least 72 h before mold. The memorial is offered. | auto + review |
| EC-02 | Leaves for a month, starter in the fridge | Same, in the fridge | `dormant`, vigor 0.6 to 0.7, `mold_risk` < 0.3 throughout (V13). After a counter feed: `recovering` at 2, 4, 8 and 12 h, peak 13.5 to 14.1 h. The next feed is normal (V7). | auto |
| EC-03 | Keeps it in the fridge for weeks, feeding weekly | 8 weeks, a feed every 7 d in the fridge | Never `unhealthy`. Status after each feed per OD-7. | auto |
| EC-04 | Feeds every 10 minutes | 12 feeds of 1:1:1 in 2 h | `freshly_fed` or `developing` throughout. Ranges hold, and `yeast` and `lab` sit at or near the 0.001 floor (V10). The timing class is `early` every time, so `fed_before_peak` fires once (72 h cooldown). 12 journal lines, one per feed (game-mechanics §2.6). 12 saves, no slowdown. The next peak comes about 25 h later at about 2.6× (V10). | auto |
| EC-05 | Discards everything | Slice: impossible (derived discard). Sim-level: keep 0 is rejected. Keep 1 g at 1:1:1 gives 3 g and behaves like V2 at 22 °C (V11). | `VisualMapper` still shows a visible layer (min height TBD-ART). No divide by zero. | auto |
| EC-06 | Chooses 1:50:50 | Slice: impossible (presets). Sim-level P2: 1 g + 50 g + 50 g at 22 °C, and 2 g kept at 24 °C | Peaks at about 18 h (V11), and at 15.6 to 16.7 h with 2.60 to 2.64× (V4). Not `hungry` before the peak. P2 free steppers need a max-mass rule (OD-6). | auto |
| EC-07 | Gets mold, then tries to keep playing | `moldy` fixture | AC-08.5: only inspect, journal and Discard work. A feed through the API is refused with every field unchanged (V14). Relaunch, clock back, and the `save.prev` fallback plus catch-up all give `moldy` again. Discard leads to the memorial and a new starter. | auto |
| EC-08 | Checks in every 5 minutes all day | 200 opens and smells in 16 h | Caps hold. One smell journal line per descriptor per cycle. No save slowdown. | auto |
| EC-09 | Feeds in the fridge | `fridge`, then Mix | `dormant` beats `freshly_fed` (spec §12.2), so the pill says dormant right after feeding. Intended: `STATUS_DORMANT_COLD_TAP` explains it (game-mechanics §1). The feed is still recorded, and the journal has the entry. | auto |
| EC-10 | Flips locations constantly | AC-06.5 | No drift, no spam. | auto |
| EC-11 | Flies across time zones | CLK-07 | The sim is unchanged. Quiet hours follow the new local time. | auto |
| EC-12 | Moves the clock a week ahead to skip waiting | Set +7 d, open | It's a real week away: allowed and harmless offline. Setting it back afterwards (gap > 6 h) re-anchors with no rewind and no freeze. | auto |
| EC-13 | Phone dies, clock reads 1970 | CLK-12 | No crash, no rewind. | auto |
| EC-14 | Storage full | SAVE-09 | The old save is intact and the game continues. A calm notice. | auto |
| EC-15 | Kills the app during catch-up | SAVE-16 | Same result on relaunch. | auto |
| EC-16 | First launch with a wrong clock | First run at 2100, then the real time | The second launch re-anchors (gap > 6 h). The starter is unchanged, with no 14-day jump. | auto |
| EC-17 | Ignores attention events | `warning_signs` waiting, then the player feeds it out of `unhealthy` | The attention can be acknowledged, and a later `mold_found` can still replace it (AC-10.6). It never blocks future warnings. | auto |
| EC-18 | Leaves a sheet open overnight | CLK-10 | Correct state on resume. 1 feed only. | auto |
| EC-19 | Phone call during a pinch | Canceled touches (AC-03.12) | No stuck finger. | auto + manual |
| EC-20 | Names the starter oddly | Empty, spaces only, 200 characters, emoji, RTL text | Rules per TBD-UX/NAR. Byte-exact save and restore (UTF-8). The pill never overflows. The only digits allowed on the main screen are the player's (AC-08.3). | auto |
| EC-21 | Dead-end hunt | Every non-moldy state fixture | BT-16 and L-11: the corrective action gives a state that is equal or lower in precedence, with `mold_risk` not rising, within 6 h. `moldy` has a discard and new-starter path. No soft lock. | auto |
| EC-22 | Android split screen or a resized window | Height down to 50% | No crash. Layout follows the safe area. | manual (Phase 5) |
| EC-23 | Low power mode or a hot phone | Device | The frame cap still applies. No sim or visual difference. | manual (device) |
| EC-24 | Taps the starter 100 times | INT-08 | The sim is byte-unchanged. | auto |
| EC-25 | Kills the app during the discard ceremony | **Phase 4 (the discard commits at "Discard", D-059):** (a) the mold sheet or the confirmation is showing; (b) right after "Discard", on the memorial or restart page; (c) during naming after "Start again"; (d) after the new name is confirmed. | (a) Nothing was saved: the moldy jar, no memorial, and the flow runs again. (b) and (c) The relaunch is the empty jar (AC-18.3), never the moldy jar, with exactly one memorial; "Start again" works from there. (d) The new starter, with exactly one memorial. Never two starters, never a lost memorial. The slice's version (discard and adopt as one atomic save at naming, D-047) is proved by `int/ac04::ec_25_discard_survives_a_kill_and_leaves_one_memorial` and `::ec_25_kill_before_the_name_is_confirmed_keeps_the_moldy_jar`; the second one flips to (c) in the commit that lands T1's empty jar. | auto |
| EC-26 | Takes a phone call during the B6 demo | Background mid-demo for 2 days, then return | The demo restarts or resumes on its copy. The adopted starter is fresh at the moment of naming (AC-13.5), not 2 days old, and no catch-up summary shows for an unnamed starter. | auto |
| EC-27 | Parks it in the proofing box at 30 °C and leaves | 14 days | The fastest legal mold. Warning to mold ≥ 59 h (AC-15.4). The memorial's `{days}` is ≥ 6 and the plural is right. With notifications on, exactly one warning notification was scheduled, at the unhealthy onset (AC-20.2). | auto |
| EC-28 | Turns on the notification, then keeps the starter in the fridge for a month | Background in the fridge | Nothing is scheduled (AC-20.6), because the fridge never reaches `unhealthy` inside the 14-day cap. Out of the fridge and back to the counter, the next background schedules it. | auto |
| EC-29 | Switches flour or hydration at every feed | 20 feeds alternating rye 60% and white 125% | Every feed accepted (AC-14.1). `flour_mix` shares sum to 1 and `culture_hydration` stays in 40 to 200 (PROP-03). The surface and consistency words follow the main flour. `sensitive` can win the trait, and nothing else changes in the sim (AC-16.2). | auto |
| EC-30 | Leaves the empty jar for a year | Relaunch at +365 d | Still the empty jar, no catch-up, no summary, no events, no crash, no notification (AC-18.3). "Start again" gives a fresh starter at now. | auto |
| EC-31 | Renames the starter 200 times | `RenameAction` 200 times | Each applies. The journal stays inside its caps (SAVE-13), and the old names never appear on the main screen. | auto |
| EC-32 | Skips onboarding, then discards on day one | Skip path, then force mold with F3 | The first restart uses `first_restart` (the cold spare), and the unlocks from the skip path survive (progression §3: unlocks are per player). | auto |
| EC-33 | Kills the app during "Erase all data" | (a) on step 2 before the tap; (b) during the 400 ms cover before `erase_all_data()`; (c) right after it returns; (d) during B1 | (a, b) the old game, untouched. (c, d) a first run. Never old settings with a half-erased save that loads as a mix, never a crash, never a quarantine of good data (AC-30.8). | auto (fault points TBD-T1) |
| EC-34 | Denies the alert, erases, then deletes and reinstalls the app | MAN-P5.6, MAN-P5.9, then reinstall | After the erase: no iOS prompt (iOS keeps its answer, AC-30.9). After a delete and reinstall: iOS asks again, because deleting the app resets its permission [iOS behavior, to confirm on the device]. Either way the row matches `notification_permission()`. | manual |
| EC-35 | Flies 9 time zones east with an alert pending | Background, change the zone, wait past the alert | One alert at most, at its absolute time; the quiet-hours shift used the offset read at background (the accepted CLK-07 limit), so it can land at an odd local hour once. On resume it's cancelled and replanned with the new offset. | manual + auto (CLK-07) |
| EC-36 | Never lets the phone go online | A month in Airplane mode, F3 jumps | Identical to online play: no wait, no error, no "offline" wording; the local alert works (AC-31.2, AC-31.3). | manual |
| EC-37 | Lets the free install expire, then reinstalls | 7 days pass, `export_ios_device.sh --run` over the old install | The save survives an install over the old app (same bundle id) and catches up the missing days, capped at 14 d. Only deleting the app deletes the save. | manual |
| EC-38 | Sets the clock a month ahead to "skip" the wait, then back | MAN-P5.8 with +30 d | The 14-day cap applies once. Going back re-anchors with the state unchanged. With free provisioning the app may not open while the clock is past the profile's date (AC-33.5). | manual + auto (CLK-02, CLK-05) |
| EC-39 | Opens every license at 150% text on the SE and closes each at once | The longest pages | No stall over 33 ms while opening, nothing saved or lost, and closing mid-layout leaves no orphaned page or leak (AC-29.6). | auto (T3) + manual |
| EC-40 | Reaches `mature` on a day whose 4 info toasts are used, then neglects it into `unhealthy` | SM-5, then no feed for days | The `stage_mature` line is in the journal from the crossing. The toast never shows next to warning signs: it waits for the next clean feed (AC-32.4, AC-32.7). | auto |
| EC-41 | Adopts at 23:59, looks again at 00:01 | FakeClock, the app open | "Day 2" after 2 minutes. That's D-090's calendar day, not a bug. The memorial still counts 0 days together (D-093). |
| EC-42 | Moves the jar fridge, counter, fridge every 5 minutes for an hour | Scripted moves on a FakeClock | The trend flips between `warming` and `cooling` and matches `trend_of()` at every snapshot. The line never shows a stale word. The journal merges the moves (OD-22), and no event fires from the moves alone. |
| EC-43 | Sets the clock decades ahead | The clock moved +30 years (CLK-16 re-anchors) | The line reads a 5-digit day. While trending on the SE at 150%, it shows rung 4, with the icon and no word, and doesn't clip (OD-59). Nothing crashes, and the save loads again. |
| EC-44 | Feeds `medium` every 10 minutes for a day | 144 feeds on a FakeClock | Each feed shows 150 g after the settle, and the line never shows a weight between two feeds. The routine note never shows (gaps under 20 h). `validate()` accepts every feed. |
| EC-45 | Discards everything, then starts again | The empty jar, then "Start again" and naming | The empty jar shows only the place and temperature (AC-38.9). The full line comes back at naming, with Day 1 and the new weight. The readings card can't open on the empty jar, because the label isn't a button. |
| EC-46 | Kept 1:50:50 before 6A, then updates the app | Load a save whose last feed is 1:50:50 | The sheet opens on `hearty`, without "Same as last time", and Mix applies 14/70/70. In 6C, "Last time" stays hidden, because its 1 to 2 g keep is under the 5 g floor (OD-60). |
| EC-47 | Gets mold, then keeps tapping around | `moldy`, then tap the name block, Feed and the lid | The line still shows, and the readings card opens. Feed and the hand feed can't start (AC-42.8), and the lid can't open (AC-41.5). |
| EC-48 | Leaves for a month at the warm spot | +30 d past the 14-day cap | On return the trend is `steady`, the day reads the true calendar day, and the weight is unchanged (V25, no drift). |
| EC-49 | Takes a phone call mid hand feed | Backgrounds at the flour step for 9 min, then for 10 min, then kills it | 9 min: it resumes at the flour step with the same grams and the lid off. 10 min: it's dropped, with the toast. Kill: it's dropped, with no toast. Each matches a run where the feed never started, apart from the resumed one. |
| EC-50 | Double taps the jar 20 times as fast as allowed | Scripted pairs 301 ms apart | It alternates between lift and put-back and never sticks mid-animation. The held state read on the view matches every pair, and the sim state is unchanged (BT-20). Every change is a legal step, it ends at rest, and a final put back lands within AC-41.7's tolerances. Test: `int/hold_6b_input::test_ec50_twenty_fast_double_taps`. |
| EC-51 | Taps the jar, then starts a drag on it within 300 ms, then taps again | Tap, drag, tap on the jar, each within the double tap window of the last | Never a lift: a tap, an orbit (or a turn when held) and a tap. A drag's release breaks any pair, so the last tap pokes once and nothing more. | auto, QA: `int/hold_6b_input::test_hold_04_a_tap_then_a_drag_is_never_a_double_tap` |
| EC-52 | Backgrounds the app while holding at 3× with the lid off | `APPLICATION_PAUSED` or `WM_CLOSE_REQUEST` mid-turn | On return the jar is on the counter with no `setting_down`, the lid is on (`on/snap`), the camera is home, the action bar is back and the pill is gone. `FOCUS_OUT` (Control Center) changes nothing. | auto, QA: `int/hold_6b_flow::test_hold_06_background_snaps_the_jar_and_the_lid` |
| EC-53 | Taps Closer 10 times, then Farther 10 times | The hold bar, fast | Closer dims once it can't zoom in (at 3× or at `CLOSE_M`, D-099), and further taps only tick. The camera never comes closer than 0.12 m to the glass. Farther dims at 1×. Never stuck between steps. | auto, T2 (HOLD-07) and T3; manual MAN-P6B.2 |
| EC-54 | Holds the jar and walks away for an hour | Held, no touch, the app open | No timer puts it back (architecture §15.6). Held idle drops to 30 fps after 3 s. The sim keeps ticking exactly as on the counter (BT-20, HOLD-08), and an `attention` event that comes due puts the jar back, then shows. | auto, QA (HOLD-08, HOLD-05); manual for the frame rate |
| EC-55 | Starts twisting the lid, then a second finger lands on the jar | One finger owns the lid, a second presses the glass | The lid keeps its finger until release, and the second finger neither orbits nor lifts. Releasing both leaves the lid where the twist stopped. | manual MAN-P6B.5 (no scripted test yet) |
| EC-56 | Lets the jar get under 5 g with a weight that isn't whole (4.1 g), keeps all of it, and feeds by hand to the top | Discard can't take any; flour, then water, held to their tops | The scale shows 4 g kept but 4.1 g applies (never more than the jar holds). Flour tops at 97 g and water at 98 g, since the bounds use the 4.1 g keep (T1's fix in 4494ac7: rounding the keep to 4 let flour reach 98 against a true cap of 97.95). The feed passes `check()` and the total shows 199 g. | auto, T1 (HF-01, HF-02); QA `prop/hand_feed_draft` (jars of 0.1, 4.1, 4.5 and 4.6 g in HF-B, any fractional jar in HF-A) |
| EC-57 | **6D.** Feeds flour only (a crumb), then leaves for a month | 50 g kept + 100 g flour, no water, at the counter; reopen at T + 30 d | Capped at 14 d. `dormant` (dry) at once, `unhealthy` at about 102.6 h, `moldy` at about 208.7 h (spec §22.4), so it is `moldy` on return and `mold_found` shows. The time-lapse passes the warning stages. Until `unhealthy`, the status reads `dormant` with cause `dry`, never a safe or happy word. The jar shows the crumb look, never a glossy paste (rule 2). | auto, QA: DIFF-01 (T28), `scenario/dry_crumb` (wave 2); T1: the mapping |
| EC-58 | **6D.** Chooses 1:50:50, then 1:0.1 | Keep 2 g + 99 g + 99 g; later keep 160 g + 16 g + 16 g (T27) | Both commit exactly, with no stop and no refusal. After the settle the word reads `big_feed` for 1:50 and `small_feed` for 1:0.1, and nothing else. 1:0.1 is a partial feed (q 0.42 at 100%), so `starved_h` and `mold_risk` drop only in part (spec §22.3). The journal reads "1:50:50" and "1:0.1:0.1". | auto, QA: DIFF-01 (T27), `int/hand_feed_plate` (wave 2) |
| EC-59 | **6D.** Feeds flour only twice in a row | A crumb, then another 50 g of flour with no water | Each lid-on is a feed (flour > 0). The `dry` note shows after each settle. `dormant` (dry) holds, and nothing reads as recovered. A later water-only adjust wakes it (T29). | auto, QA: `scenario/dry_crumb` (wave 2) |
| EC-60 | **6D.** Adds only water to a hungry starter, thinking that feeds it | `hungry`, then 50 g water, lid on | An adjust, not a feed: one `adjust` line, no timing class, `last_feed` unchanged, `since_feed_s` and `feed_u` unchanged, food unchanged. It stays hungry (V30). No result card; the toast shows the adjust's line. | auto, QA: `int/hand_feed_adjust` (wave 2) |
| EC-61 | **6D.** Discards everything | Pours out until it stops, puts the lid on, and later taps "Do it for me" | The pour stops with the total at exactly 5 g (a thin coat stays), with one `feed_bound` and `COUNTER_NOTE_SCRAPE` for 3 s. Lid on: an adjust, `mass_g` 5 g. Next feed's "Do it for me" keeps all 5 g and scales last time's flour and water by 5 ÷ K (BT-25). The 5 g jar draws one surface edge, with no second ring inside the glass (D-118, art LF1: today's shader fails at 5, 10 and 20 g, and T2 adds art's clamp in wave 2); 30 g and up look as before (LF2). | auto, QA: `int/hand_feed_limits`, `int/hand_feed_repeat` (wave 2); capture: LF1 and LF2 as in AC-42.29 (Mac estimate) |
| EC-62 | **6D.** Adds a pinch every 10 minutes to stop it starving | 2 g of flour into 150 g, every 10 min for 3 h, on an `unhealthy` starter | Each pinch is a feed (journal, timing, `last_feed`) at `grid(now)`, but q is about 0.07, so `starved_h` and `mold_risk` barely move and `unhealthy` stays (V31's pinch: still `unhealthy` at 1, 24 and 72 h). No `comeback` or `rescued` count. | auto, T1: V31, HF-21; QA: `int/hand_feed_adjust` (wave 2) |
| EC-63 | **6D.** Makes a soup | Keep 10 g + 10 g flour + 145 g water from a 100% starter (1,000% jar hydration, 165 g) | Allowed and exact. The word reads `runny`; the inspection reads `watery` (h_eff 250% or more); the rise is low (liq_f floor 0.1) and hooch comes fast. `culture_hydration` stays at or under 10,000% and h_eff at or under 1,000% (spec §22.1). Nothing reads as safer than the sim says. | auto, T1: V27 to V37; QA: DIFF-01 (T30's 400%), `int/hand_feed_plate` (wave 2) |
| EC-64 | **6D.** Blends three or four flours at 1 g each | Keep 100 g + 1 g of each of three bags + 3 g water | The action holds three keys of exactly 1 g. The journal's shares sum to exactly 100 even when each is a third (33 + 33 + 34, not 99): QA asks narrative and T1 to name the rounding rule (OD-63). | auto, QA: `int/hand_feed_blend` (wave 2) |
| EC-65 | **6D.** Keeps 6 g, leaves it two days, and pours off the hooch | A 6 g jar at `hooch` 1 (`hooch_g` 1.8 g) | One answer, pinned by QA-P6-33: the layer leaves whole and the jar reads 4.2 g, the draft and `check()` agree, and the sim's mass equals the scale. A refusal at the lid fails the row. | auto, QA: `int/hand_feed_hooch` (wave 2) |
| EC-66 | **6D.** Carries the lid on with loose flour on top, then grabs the hovering lid | Flour loose, the lid carried to the mouth and released, a second touch on the lid within 2.0 s | The lid waits 20 mm above the mouth while the spoon stirs, then seats, and one action applies. What a touch on the hovering lid does isn't specified (OD-64). QA's expected answer: it is ignored until the lid seats, and the feed still commits once. | auto, QA: `int/hand_feed_close_stir` (wave 2); manual MAN-P6D.5 |
| EC-67 | **6D.** Taps "Do it for me", then grabs a bag halfway | The assist past its pour-out, then a press on a bag | The assist stops where it is, at once. The controls hide. The player's bag pours from there. Tapping the jar shows the controls, and "Do it for me" again only lowers the keep and only raises each part from where the jar is (HF-14). One commit. | auto, QA: `int/hand_feed_repeat`, `int/hand_feed_controls` (wave 2) |
| EC-68 | **6D.** Sets the clock back a day between feeds | The routine note shown, then the clock moved 24 h back | The sim follows the existing clock rules (CLK-03, CLK-04: no steps until the clock passes the anchor). The routine note isn't hidden for longer than 7 days of real time (QA-P6-36). | auto, QA: `int/hand_feed_repeat` (wave 2) |
| EC-69 | **6D.** The app dies just after the lid goes on | A kill between `apply()` and the deferred save (D-116) | The relaunch loads the save from before the feed, whole, with nothing quarantined and no toast. The feed is gone, and that's accepted (all or none, QA-P6-40). | auto, QA: `int/hand_feed_kill` HF-07c (wave 2) |
| EC-70 | **6D.** Gets mold, then keeps pressing Feed | `moldy`; Feed pressed 10 times, and "Do it for me" looked for | Every press shows `MOLD_FEED_BLOCKED` and opens no counter, so no repeat, no adjust and no pinch can run. A feed already open when mold arrives ends at once with `mold` (HF-10), and the lid goes on with nothing applied. Start again works as today. | auto, QA: `int/hand_feed_mold` (wave 2) |
| EC-71 | **6D.** Backgrounds the app with a finger still pouring | A bag held over the mouth, then the home gesture; back after 2 min and after 12 min | The pour stops at the grams already in, and the hold does not continue on return. After 2 min the counter resumes with those exact grams, the bag back in place and the controls as they were. After 12 min it's dropped, with the toast after the return flow. | auto, QA: `int/hand_feed_core` (wave 2, the `pour` point); manual MAN-P6D.6 |
| EC-72 | **6D, D-124.** Feeds on the iPhone 13 Pro with Low Power Mode on, or turns it on mid-feed | One feed with it on; one turned on from Control Center while the counter is open | The feed's cap doesn't change mid-feed (PERF-6D point 2). With it on before the Feed tap, the cap follows the rate the screen reports at the tap. If iOS reports 120 Hz but shows 60, the `[feed]` line's buckets read 2 refreshes for an even cadence, so QA reads them by the shown rate, not as judder. | manual MAN-P6D.9 step 6 [not checked; moved to Phase 7, D-125] |
| EC-73 | **6D, D-124.** Touches the counter all through a feed on a 120 Hz screen | Taps on the hold buttons, a pour drag, a stir, a pinch, then a finger still down as the props leave | `Engine.max_fps` stays the feed's cap (120) on every frame from the Feed tap until the props leave, through every touch-down and release (QA-P6-56, fixed in 122ccd3). A hold that outlasts the feed gets 60; 30 comes back 3 s after it lets go. | auto, QA: `int/ac23_feed_rate` test b (T1's `set_screen_refresh_hz()`); manual MAN-P6D.9 step 5 (87963b3 held 120 through the feed's own gestures; the button taps moved to Phase 7, D-125) |
| EC-74 | **6D, D-124, T1's known edge.** Starts turning the jar before the props have finished leaving | A one-finger turn on the jar while the props are still on their way out | The turn shares World's `view` source with the props' exit, so the feed's 120 lasts until the turn settles, not until the props are gone. Accepted by the director: turning isn't measured at 120 (D-124), so watch it on the device for judder. | manual, MAN-P6D.9 step 5 (one turn as the props leave) [not run on 87963b3; moved to Phase 7, D-125] |
| EC-75 | **Phase 8, sharing.** Taps Share 20 times in 10 minutes, some while the last preview is still preparing | Share, close, Share again; a second Share tap while the iOS sheet is up | Each request gets a new id and only the latest picture shows (AC-43.11). `cache/share/` holds 1 file. Every frame-cap hold is released (AC-43.13). A second sheet gets `ERR_BUSY` and the `SHARE_FAILED` line, never a crash. `last_share_unix` moves only on `completed` | auto (T3b, fake bridge) + MAN-P8.4 |
| EC-76 | **Phase 8, the reminder.** Sets 6:00 PM, then crosses time zones (UTC+2 to UTC-8) and a DST change before it fires | `FakeClock.set_offset` between backgroundings | The next background re-plans at 6:00 PM local in the new zone, never 22:00 to 08:00 local, at most 1 pending (AC-44.9) | auto (QA, wave 2) |
| EC-77 | **Phase 8, the reminder.** Turns the reminder on, then never opens the app for a month | One background, then 30 days | One nudge, then silence: the plan is one-shot, never the plugin's repeating mode. On return it counts 1 delivered, and catch-up is capped at 14 days (D-013) | auto (T1, QA) |
| EC-78 | **Phase 8, the brim.** Fills to the brim and leaves for a month | Brim-full 1:1:1, 30 days away | Catch-up stops at 14 days. One `rose_over_top`. The weight never rises between actions. `hooch_g` reads `jar_g` (V38: 107.0 g at 72 h, not 232.9 g). One spill line at the next action | auto (QA, wave 2) |
| EC-79 | **Phase 8, the brim.** Keeps a brim-full starter in the fridge for weeks, moving it in and out without feeding | 3 moves fridge to counter and back over 3 weeks | Moves are not commits, so one `rose_over_top` for the whole stretch, at most one peak event, and one spill line at the next feed or discard, with the total since the last action (AC-46.5) | auto (QA, wave 2) |
| EC-80 | **Phase 8, the brim.** Feeds 1:50:50 to the brim | Keep 7.6 g, then flour and water to 776.5 g | The pour stops at 776.5 g. If the rise passes 1×, the spill starts and follows §23.2. No health or mold effect against a run with no brim (AC-46.2's property) | auto (QA, wave 2) |
| EC-81 | **Phase 8, the brim.** Discards everything, then fills the jar with water alone | Pour out to the 5 g scrape, then water to the brim | The pour stops at 776.5 g. The room-to-rise note shows (260 g and above). The state labels match a run with no brim; nothing spills unless the rise passes 1× | auto (QA, wave 2) |
| EC-82 | **Phase 8, start over.** Starts over 10 times in a row | Settings, Start a new starter, Pick for me, 10 times | 10 `retired` memorials and 11 journal chapters. No pending notification grows. The save stays under PERF-04's 128 KB. A later first mold loss still uses `first_restart` (AC-47.5) | auto (QA, wave 3) |
| EC-83 | **Phase 8, start over.** Gets mold, then looks for Start over in Settings | `moldy`, open Settings | The row opens today's mold flow with cause `mold`, so the discard copy runs (rule 5). Share is locked and the nudge is skipped | auto (T3b) + QA |
| EC-84 | **Phase 8, start over.** Double-taps "Start a new starter" | Two taps 100 ms apart | The 500 ms guard: one discard, one memorial | auto (T3b) |
| EC-85 | **Phase 8, start over.** Kills the app on the naming screen after a start over | Kill during naming, relaunch | The empty jar with "Start again", one memorial, `save.prev` valid (AC-47.6) | auto (QA, SAVE-21 style) |
| EC-86 | **Phase 8, the turn.** Spins the jar for a very long time | A turn past 1,000,000° | The view stays correct (the lid, the spoon, the side mask's wrap). The save is byte-identical (AC-48.6). `turn_deg` stays a finite number | auto (T2, QA) |
| EC-87 | **Phase 8, sharing.** Backgrounds the app while the preview is preparing | Share, then home within 300 ms, then back | The capture completes or is dropped, the frame cap is released, and no `SubViewport` is left behind (node count back to its value before Share) | auto (T2, T3b) + MAN-P8.2 |
| EC-88 | **Phase 8, text size.** Sets the largest accessibility text size | `AccessibilityXXXL` | 150%, the cap, with the same layout as the 150% matrix. The long-press popup stays at 200% | auto (T1 map) + MAN-P8.6 [not tested on the phone, 2026-12-26] |
| EC-89 | **Phase 8, sharing.** Says no to the photo permission on Save Image | Save Image, Don't Allow | iOS handles it. The game asks for nothing itself, never crashes, and counts the share only if iOS returns `completed` | MAN-P8.3 [not tested on the phone, 2026-12-26] |
| EC-90 | **Phase 8, sharing.** Leaves a feed without finishing it, then taps Share | Feed, away from the counter, Share | `is_feeding()` is false, so the card shows (AC-43.4's QA case, T1's correction) | auto (QA, wave 2) |
| EC-91 | **Phase 8, the reminder.** Taps a reminder while an attention event waits | Cold start from the notification with `warning_signs` pending | The attention sheet runs first, and the preview request is dropped, not queued (AC-44.8) | auto (QA) + MAN-P8.5 [this half not run on the phone, 2026-12-26] |

---

## 6. What can't be automated, with manual checklists

| Area | Why not automated | Covered by |
|---|---|---|
| Beauty of the jar, glass and starter | Taste. Pixel diffs only catch regressions. | MAN-01, MAN-02 vs. `art/previews/jar_v0_<state>.png` for the 8 rendered states (`freshly_fed`, `active`, `at_peak`, `collapsing`, `hungry`, `dormant`, `unhealthy`, `moldy`). The other 3 states are checked against their UX §11 jar cues. |
| "Alive but calm" motion | AC-02.1 is only a proxy | MAN-02 |
| Gesture feel, one-handed reach | Needs a hand on a real screen | MAN-03, A11Y-07 |
| Haptics | Not produced in a headless run. The hook's calls are tested (AC-21.2, AC-21.3); the feel needs a phone | MAN-D4 on the iPhone 13 Pro (D-058, D-059) |
| Sound | Headless audio is a dummy driver. Files and routing are tested (AC-22); the mix needs ears | MAN-D5 |
| Smell moment delight | Taste | MAN-07 |
| Copy tone | Taste | MAN-09 (narrative), scientist safety sign-off |
| Screen readers | Dropped (D-055) | none |
| Release-build behavior | Needs a release export | CLK-13, release smoke test (Phase 5) |
| Real frame time, thermals, battery | Needs a phone. Now the iPhone 13 Pro, labeled "iPhone 13 Pro" (D-058) | MAN-D7, PERF-05, PERF-08 |
| A real notification | Needs the iOS plugin and the phone (D-057) | MAN-D6 |

**Visual regression aid.** `--capture` images are diffed against `tests/visual/approved/<renderer>/`. A mean difference over 2%, or any 32 × 32 tile over 10%, flags the image for review. It never fails the build alone. Approvals are per renderer and per machine.

### MAN-01 Jar (art-director, against `jar_v0_*` and the art-direction tells, at the preview pose)
- [ ] Glass thickness is visible at the rim and the base.
- [ ] Fresnel edges are brighter than the center at all 36 orbit angles.
- [ ] One soft specular highlight, no mirror look.
- [ ] Tier B only: slight refraction with no screen-edge smear.
- [ ] No rim shimmer while orbiting.
- [ ] A contact shadow under the jar. A soft-focus backdrop.
- [ ] Lid, rubber band and fed-mark band read clearly at home zoom.
- [ ] 5 sampled colors are within ±8 per channel of the art-direction palette.

### MAN-02 Starter (art-director, plus the scientist for state tells)
- [ ] Creamy and glossy, never gray sludge.
- [ ] Bubbles visible through the glass and on top. They get bigger from `freshly_fed` to `at_peak`.
- [ ] Subtle breathing. No texture swimming.
- [ ] Streaks only after a collapse.
- [ ] Hooch reads as liquid.
- [ ] `moldy` is unmistakable at SE size, and not gross.
- [ ] Each state matches its UX §11 jar cue and the scientist's tells.

### MAN-03 Camera (Mac, simulator, device later)
- [ ] Right-thumb and left-thumb orbit are comfortable at SE and 17 Pro Max sizes.
- [ ] Pinch is smooth, with no jump when the second finger lands.
- [ ] Tapping bar buttons never orbits the camera.
- [ ] Rubber bands feel soft, not like a wall.
- [ ] No queasy motion at default sensitivity.

### MAN-05 Feeding
- [ ] Scrape, scoop, pour and stir play in order (about 6 s). They're skippable after the first feed.
- [ ] Haptics (device). Android: light at chip select and stir ticks (10 ms, 0.3), medium at the flour landing (20 ms, 0.6), firm at the band snap (35 ms, 1.0). iOS: a single level until Phase 2 (UX §15). None with haptics off. Every haptic moment also has a sound.
- [ ] The "Same as last time" line is noticed without help.

### MAN-07 Smell
- [ ] The dolly and wisps feel like a moment, not a loading delay.
- [ ] The card's words match what the jar shows.
- [ ] Reduce motion: no dolly, no wisp motion.

### MAN-09 Return flow and events
- [ ] No copy blames the player for being away.
- [ ] 3 lines plus 1 prompt are readable in under 10 s.
- [ ] Hooch and acetone read as normal hunger.
- [ ] Mold reads as "discard", kindly and clearly.

### MAN-12 UI polish (ux-designer, art-director)
- [ ] Every screen matches its UX wireframe.
- [ ] No default Godot look anywhere: scroll bars, sliders, focus rings.
- [ ] Nothing on the main screen looks like a dashboard.
- [ ] The status is readable in a grayscale capture.

### Slice play session (Phase 3 exit, D-046)

These are the checklists the user follows when playing the slice on the Mac and on the Android emulator. Tick each box per platform: **M** (Mac, Mobile renderer), **C** (Mac, Compatibility renderer), **A** (Android emulator). For any fail, note what you saw, the platform and the time, and send it to the director.

Timings and smoothness on the Mac and the emulator are estimates (D-004). The emulator draws with a software GPU, so judge looks there, not speed.

Not in the slice, so not checked here: the "Try inspecting the surface" button and the empty jar (both Phase 4, D-047), the window sill and proofing box, other flours, and the guided onboarding.

#### MAN-S0 Run steps

Run all commands from the repo root.

**Mac (windowed, phone-sized):**
1. Import once after any pull: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import`
2. Play (Mobile renderer): `/Applications/Godot.app/Contents/MacOS/Godot --path . res://src/main/main.tscn`
3. Play (Compatibility renderer): add `--rendering-method gl_compatibility` before `res://`.
4. **F3** shows and hides the dev overlay. Its first row sets the time speed (1x, 60x, 600x, 3600x). Its second row jumps ahead as if the app had been closed that long (+1 h, +1 d, +3 d), so the time-lapse and the return summary play.
   - From the first use, the overlay's status line says "SANDBOX SAVE". That run saves to a separate sandbox folder, and your real game is untouched.
   - A normal launch afterwards is your real game again. To go back to the sandbox, launch with `-- --time-scale=60` at the end.
5. Start in a given state: add `-- --fixture=res://tests/unit/ui/fixtures/<state>.json` at the end. Fixture runs save to their own folder, too. States: `freshly_fed`, `developing`, `active`, `near_peak`, `at_peak`, `collapsing`, `hungry`, `dormant_cold`, `dormant_starved`, `recovering`, `unhealthy`, `moldy`.
6. The real save lives in `~/Library/Application Support/Godot/app_userdata/Sourdough/saves/`. To start a brand-new game, quit and move that `saves` folder to the Trash yourself.

**Android emulator:**
1. `tools/build/export_android_debug.sh --run`. It boots the `Pixel_9` emulator if needed, installs a fresh debug build (no save) and launches it.
2. Close the app: swipe it away from the recent-apps view.
3. Move time: open Settings, then System, then Date & time. Turn off "Set time automatically", then change the date or time. If F3 doesn't reach the emulator, use this instead of the overlay.
4. The emulator's back button is Android back.

The iOS simulator can't draw this project (D-044), so it isn't part of this session.

- [ ] M C A: The game starts with no error dialog, and the jar shows within a few seconds.
- [ ] M A: A first launch shows M.'s note, then naming with a suggested name and "Suggest another". The name you pick shows at the top.
- [ ] M: After an F3 session, a normal launch shows your real starter as you left it, not the sandbox one.

#### MAN-S1 Feel, motion and the time-lapse

- [ ] M C A: Left alone, the starter looks alive but calm: slow breathing and bubbles, no flicker, no swimming texture.
- [ ] M A: Drag to turn the jar. It stops softly near ±70°, like a rubber band, not a wall. Pinch (trackpad or two fingers) zooms smoothly, with no jump when the second finger lands.
- [ ] M A: Start a drag on the jar, slide over the action bar and let go there. The jar keeps turning, and no button fires.
- [ ] M A: Double-tap (double-click) resets the view smoothly.
- [ ] M A: Turn the jar, then leave it alone for 20 s. The view eases back home over about a second and a half.
- [ ] M C A: Feed, then Mix (2 taps) reuses last time's choices, and "Same as last time" shows. The feed plays (about 6 s the first time, shorter after). There's no Skip the first time and there is one after. The rubber band snaps on at the new level.
- [ ] M C A: Feed while it's still rising. A gentle line says it'll take longer to peak, and Mix still works.
- [ ] M C A: After feeding, the forecast is in words ("around dinner time"), never a countdown or numbers.
- [ ] M C A: Open Place. Each place card shows its temperature. Moving happens at once, with no "are you sure". The jar moves and the light changes, with nothing popping.
- [ ] M C: Feed, then F3 "+1 d". A short time-lapse plays (3 to 6 s), and a tap skips it. Then the "while you were away" card shows at most 3 lines, with no blame.
- [ ] A: The same with the emulator's date moved 1 day ahead.
- [ ] M A: Close and reopen within a few minutes. No time-lapse and no "while you were away" card.

#### MAN-S2 The moldy flow (F3)

Start from your named starter. Feed it, open F3, and use "+3 d" three times (once more if it isn't moldy yet).

- [ ] M C: The first "+3 d" gives a hungry, sour starter. Hooch and sharp smells are called normal hunger, never danger.
- [ ] M C: The second one brings the warning signs card. "Look first" is the main button and shows the surface. "Feed it now" is also offered. Don't feed.
- [ ] M C: When mold appears, the camera moves close to it. The card has no close X and says to discard it. It never says "scrape", "skim" or "safe".
- [ ] M C: The mold looks clearly like mold at phone size, but not gross. There's no pink, orange or red anywhere except on the moldy starter (D-026).
- [ ] M C: "Not yet" closes the card. A discard card then stays above the action bar, and a tap can't dismiss it.
- [ ] M C: Feed, Smell and Place each show a small lock badge, not just a gray color. Tapping each explains why.
- [ ] M C: Inspect and Journal still work. Inspect, then Surface, shows the fuzz and says to discard it.
- [ ] M C: Quit, then relaunch into the sandbox (`-- --time-scale=60`). It's still moldy, and the same cards show.
- [ ] M C: Discard takes 2 taps ("Discard it", then "Discard"). The memorial page shows the old name and never moves on by itself.
- [ ] M C: The next page offers only "Start again" (no empty jar, D-047). Naming offers "Pick for me", which names the new starter in one tap.
- [ ] M C: Run it once more, but quit during naming. Relaunch into the sandbox: it's the moldy jar again, with no memorial, and the flow starts over (D-047).
- [ ] M C: Finish the flow, then quit and relaunch into the sandbox. There's exactly one memorial in the journal, the old entries are still there, and the new starter is calm. A starter fresh from the fridge says it's cold, not sick.

#### MAN-S3 Smell, inspect, status and day and night

- [ ] M C A: Smell is 1 tap. A short moment plays (camera nudge, wisps, about 1 s), then a card with a smell word and what it means. There are no numbers.
- [ ] M C: Smell twice in a row. The same line shows both times.
- [ ] M C: The meaning line shows the first three times a smell appears. After that it's one tap away, except for a musty smell, which always shows it.
- [ ] M C: On the `hungry` fixture, the smell reads as hunger (tangy, alcohol or nail-polish remover) and says it's normal and to feed it. Nothing says danger.
- [ ] M C: On the `unhealthy` fixture, "musty" is listed first and called a warning sign.
- [ ] M C A: Inspect Height, Bubbles and Surface. Each moves the camera in about half a second and shows a card within 3 s, 2 taps from the main screen. Bubbles looks from the rim, and Surface looks down into the jar. There's no Consistency or Development choice.
- [ ] M C: The words on each card match what the jar shows (a dome when it says domed, a layer of liquid when it says hooch).
- [ ] M C: Tap the status pill. A short card explains the state, and "Show me" moves the camera to what to look at.
- [ ] M C: Day and night: set F3 to 600x and watch an evening come (a few real minutes). The kitchen light and the screen colors fade to night together, and back in the morning. Text stays easy to read, and the status keeps its icon and word.
- [ ] M: Play once in a real evening at 1x. It looks like evening without the overlay.

#### MAN-S4 Reduce motion and the text sizes

- [ ] M C A: Settings, then reduce motion on. The camera stops gliding after a drag and doesn't drift back home. Sheets and cards appear without sliding, and the little bubble pops stop. The starter itself still rises, bubbles and settles.
- [ ] M C: When the status changes on screen, the pill crossfades with a small pulse. With reduce motion, only the crossfade.
- [ ] M C: With reduce motion on, a return shows a before picture and an after picture instead of the time-lapse. With the time-lapse setting off, there's neither.
- [ ] M C A: Text size at 100%, 125% and 150%. On the main screen, every sheet, every card and every toast, no text is cut off or overlapping, and every button is still easy to hit. The jar still fills at least half the screen.
- [ ] A: Haptics off: no vibration through a whole feed.
- [ ] M: Turn on grayscale (System Settings, then Accessibility, then Display, then Color filters). Every status can still be told apart by its icon and word, at day and at night.

#### MAN-S5 Quit, kill and come back

- [ ] M: Feed, then quit at once (Cmd+Q). Reopen: the feed is there once, in the jar and the journal.
- [ ] M: Feed, then force quit at once (Activity Monitor, then Force Quit). Reopen: the feed is there once.
- [ ] A: Feed, then swipe the app away. Reopen: the feed is there once.
- [ ] A: With a sheet open, Android back closes the sheet. With no sheet, back closes the app, and reopening shows the latest state.
- [ ] A: Set the date 1 hour back and reopen. Nothing replays, and the starter is unchanged. Set it forward again and play on normally.
- [ ] A: After a long absence, the action buttons are briefly unavailable while the game catches up, with no message, then come back (D-050).
- [ ] M A: Come back with the warning signs waiting (Android: on the counter, date 6 days ahead; Mac: F3 "+3 d" twice). There's no separate "while you were away" card. Its lines sit at the top of the warning card.
- [ ] A: Leave it on the counter, set the date 16 days ahead and reopen. The card says it was a long time. The time-lapse shows the warning signs, then mold and the discard path. No blame.
- [ ] A: Do the same with the starter in the fridge. It's sleepy and fine, never moldy, and one or two feeds wake it.

**Phase 4 note (D-054):** every **A** box above moves to the Android phase. Their iOS versions are in MAN-D.

### iPhone play session (Phase 4, D-058)

The user's iPhone 13 Pro (390 × 844 pt; the first run on 2026-11-27 reported iOS 26.6, Metal 4.0, Forward Mobile, 0 script errors). Every number here is a real device number: label it "iPhone 13 Pro" with the build's commit, and it replaces a Mac estimate where one exists (D-058). For any fail, note what you saw and the time, and send it to the director.

**The dev overlay on the phone:** a phone has no F3 key, so in debug builds a **three-finger hold of 1 s** anywhere shows and hides it (T1, D-063). Items marked **F3** use it. Its frame line shows the frame time's p50 and p95 over 10 s, the FPS cap and the renderer.

#### MAN-D0 Run steps

1. One-time setup, which only you can do, is in the board's "Waiting on the user": sign in to Xcode, turn on Developer Mode, and trust the developer after the first install.
2. Build and install: `tools/build/export_ios_device.sh --run` (details in `tools/build/README.md`). Keep the phone unlocked and nearby. After the first install, trust the developer, then `--launch-only`. Free-team builds expire after 7 days: run `--run` again.
3. To read the game's log: the script's `--run` summary prints the renderer line, error counts and launch timings, labeled "iPhone 13 Pro (device)". Debug builds also print one `[timing]` line per catch-up and per notification forecast, with steps and milliseconds. Or, in Xcode: Window, then Devices and Simulators, select the phone, then Open Console.
4. For a true first launch, delete the app from the home screen (this deletes its save), then install again.

#### MAN-D1 Install, first launch and the renderer line

- [ ] The build installs, the icon appears, and the first launch shows the jar within a few seconds with no error.
- [ ] The log's renderer line names **Metal** and **Forward Mobile**, never OpenGL or Compatibility. Copy the exact line into your report.
- [ ] From launch to the main screen, the log has no "SCRIPT ERROR" or "ERROR:" line. Copy any you see.
- [ ] The top plate clears the notch, the action bar clears the home indicator, and no text is cut off.

#### MAN-D2 Onboarding

- [ ] The guided start comes in this order: M.'s note and the jar, a prompt to turn and zoom, a smell, a look at the bubbles, the sped-up rise, naming, the first feed with "When will you check on it next?", then a line about the fridge.
- [ ] The sped-up rise takes about one and a half to two minutes and stops at the peak. It looks like a real rise, only faster.
- [ ] Coach marks come one at a time, are short and easy to read, and the ring clearly shows what to touch.
- [ ] Lock the phone during the sped-up rise, wait a minute, unlock. No crash, and the start carries on or restarts calmly.
- [ ] Delete and reinstall, then pick "I've kept a starter before". The turn, smell, bubbles and sped-up lessons are skipped. Naming and the "When will you check" question still come, and all flours, water choices, 5 places and 5 inspect choices are open at once.

#### MAN-D3 Feel

- [ ] Left alone, the starter looks alive but calm, with no flicker or stutter (AC-02.1). A rising starter visibly breathes; a dormant one, or one under hooch, is still.
- [ ] Turning the jar with either thumb is comfortable, and it stops softly near the sides. Pinch zoom is smooth, with no jump when the second finger lands. Double-tap resets the view.
- [ ] Start a drag on the jar and slide over the action bar. The jar keeps turning, and no button fires.
- [ ] Feed, then Mix (2 taps). The feed plays smoothly the whole way, never choppy. At the standard text size, the feed sheet shows every choice without scrolling.
- [ ] Smell, and every Inspect choice (Consistency and Development once open). Camera moves are smooth, and cards appear promptly.
- [ ] Move to every place, including the window sill and the proofing box. The jar moves and the light changes, with nothing popping. The proofing box's minus and plus buttons are easy to hit.
- [ ] Text size Largest: nothing is cut off on the main screen, the feed and place sheets, or any card.
- [ ] Reduce motion on: no camera glide, sheets fade instead of sliding, and the starter still rises.
- [ ] Discard a moldy starter (**F3**), then pick "Not today". The empty jar is calm, nothing nags, and "Start again" works.

#### MAN-D4 Haptics

- [ ] Haptics on: the feed has small taps on its steps and a firmer one when the band snaps on (D-083's `settle` pulse; in builds before `no-room-tone` merges nothing sends it, so expect a "no" there). Every pulse is short and soft, never a long buzz.
- [ ] D-083, Skip: on a later feed, tap Skip early. The firm pulse comes at your tap and the band's snap sound about 0.08 s later (the director accepted that split). Does it still feel like one moment? A yes or no, plus a word on what felt off.
- [ ] Smell: three soft swells as it "breathes in".
- [ ] Poke the starter: one light tap. Pinch to the zoom limit: one light tick.
- [ ] Haptics off in Settings: no vibration at all through a feed, a smell, pokes and a pinch to the limit.
- [ ] Your verdict for D-059, in one line: are the built-in pulses good enough, or should we ask for an iOS haptics plugin?

#### MAN-D5 Sound

Since D-081 the game has no Sound or Volume setting. The phone's own volume buttons and silent switch are the only sound controls (AC-22.12). Since D-082 there is no background room tone: when nothing happens, the game is silent, and every sound answers something you see or do (AC-22.13).

- [ ] Silent switch off (ringer on), the phone's volume at medium: pops, lid, pour and stir match what you see. Nothing is loud, harsh or crackly, and no sound plays without something on screen to explain it.
- [ ] AC-22.13 (D-082), idle is silent: on the main screen with no sheet open, put the phone down and leave the jar alone for 30 s. Listen closely, with the phone near your ear. **Listen for:** the only sound is a soft pop when you see a bubble pop. A tick or chime is fine only if the status or a message changes on screen at that moment. Do it twice: once with a bubbling starter, and once with a starter that shows no pops while you watch (hungry with liquid on top, or moldy through the dev overlay as in MAN-D3). The second must be fully silent: no hum, hiss or loop. Write down anything you hear and what was on screen.
- [ ] AC-22.11 (D-069): the phone's volume at maximum (press volume up until the bar on screen is full), then feed a starter that is bubbling. This is the loudest overlap: the feed's own sounds, then pops as the jar comes back (pops are off during the feed itself). Listen through the whole feed and the few seconds after it. Then feed again (a later feed has Skip) and tap Skip right on the first plop, about half a second in. No crackle, buzz or distortion at the loudest moment of either.
- [ ] The volume buttons: tap the jar's glass (a soft tink) after each press of volume down, one step at a time. Each tink is quieter, and at the lowest step it is silent. Volume up brings it back. A feed works too: press volume down during the stir.
- [ ] The volume buttons while the game is silent (D-082): on the idle main screen, with nothing playing, press volume down once. **Look for:** the bar on screen shows a speaker (the media volume, the same one that changed the tinks), not a bell (the ringer). If it shows a bell, write that down: it would mean the player can't set the game's level until a sound plays.
- [ ] The silent switch: flip it to silent. The game goes quiet through a feed and a smell. Flip it back, then tap the glass: the tink plays again.
- [ ] Haptics on silent: with the switch on silent and Vibration on in the game's Settings, feed and poke the jar. The pulses still play. If they don't, write down the Haptics setting in iOS Settings, Sounds & Haptics, because iOS has its own control for haptics in silent mode.
- [ ] Play music in another app, then open the game. The music keeps playing under the game's sounds, and the idle game adds nothing to it.
- [ ] Swipe home while a sound plays (during the stir, for example): it stops. Come back within a minute: nothing plays until something happens. No leftover of the stir, and no sound starts by itself.

#### MAN-D6 Day and night, a real absence, the notification

- [ ] Play once in daylight and once in the evening at normal speed. The kitchen looks like day and then evening, text stays easy to read, and the status keeps its icon and word.
- [ ] Feed, then swipe home (don't close the app). Come back within an hour: no time-lapse and no "while you were away". Come back after an hour or more: a short time-lapse (a tap skips it) and at most 3 lines, with no blame. The action buttons may be briefly unavailable while it catches up.
- [ ] Feed, then swipe the app away in the app switcher at once. Reopen: the feed is there once, in the jar and the journal (AC-11.3).
- [ ] Once the notification is wired: turn it on in Settings, and the permission prompt shows once. Close the app with the starter on the counter. The warning arrives about when the starter would show warning signs (4 to 5 days at the counter, so use **F3**), never between 22:00 and 08:00. Tapping it opens the game.
- [ ] With the notification off in Settings, nothing ever arrives.

#### MAN-D7 Numbers to record

Label each "iPhone 13 Pro" with the commit.

| What | How | Target | Result |
|---|---|---|---|
| Launch to the first jar frame | Stopwatch from tapping the icon to the jar. 3 cold launches (swipe the app away in between), take the middle one | ≤ 2 s (PERF-05, AC-09.7) | |
| Frame rate while turning the jar | The **F3** frame line (p50 and p95 over 10 s), or Xcode's FPS gauge. 60 s of turning | a steady 60 (PERF-01) | |
| CPU and GPU time per frame while turning | Xcode's GPU report | CPU ≤ 8 ms, GPU ≤ 10 ms (PERF-01) | |
| Frame rate with no touch | After 3 s idle on the main screen | 30 (AC-23.1) | |
| Frame rate during the feed with no touch | The **F3** frame line's cap | 60 while the view animates (AC-23.2: T2's busy report) | |
| 14-day catch-up | The `[timing]` catch-up line in the log after an **F3** jump of +3 d, repeated to 14 d away | recorded (Mac estimate budget 250 ms) | |
| The notification forecast on background | The `[timing]` forecast line in the log, with notifications on | recorded (AC-20.9) | |
| Memory | Xcode's memory gauge, highest value in a session | recorded | |
| Battery, 10 min idle on the main screen | Battery % before and after, Xcode's Energy Impact, warm or not | recorded (PERF-08, AC-23.5) | |
| Heat after 15 min of play | Is the phone warm to the touch? | not hot | |

### iPhone checklist (Phase 5, D-072): MAN-P5.0 to MAN-P5.11

This replaces the Phase 4 run of MAN-D0 to MAN-D7 above: every open MAN-D item is folded in here, and the old lists stay as the detail behind each step. Each step says what you do, what to look for, and what to send back. Label every number "iPhone 13 Pro (device)" with the commit from the build summary.

**Who does what.** "You" means a hand step on the phone. "The Mac" means a command QA or the director runs, with the phone unlocked and connected by cable (or paired over Wi-Fi). Everything works with the free Personal Team (D-058): no paid account is needed.

| The Mac can | Command |
|---|---|
| Build, install and launch, then print the renderer line, error counts and launch timings | `tools/build/export_ios_device.sh --run` (or `--launch-only` for an installed build) |
| Launch with the game's log streamed to the Mac, or stop the app | `xcrun devicectl device process launch --terminate-existing --console <bundle id>`, and `xcrun devicectl device process terminate` |
| Copy the game's save folder to the Mac | `xcrun devicectl device copy from --domain-type appDataContainer --domain-identifier <bundle id>` |
| Kill the app mid-save, 20 times, and check every round | `tools/qa/ios_kill_mid_save.sh --rounds=20` |
| Record power, thermal state and CPU for 15 minutes | `xcrun xctrace record --template 'Power Profiler' --instrument 'Thermal State' --instrument 'Activity Monitor' --attach Sourdough --time-limit 15m` |

The Mac can't tap the screen, change iOS Settings, answer the iOS permission prompt, or tell how warm the phone feels. Those are yours.

#### MAN-P5.0 Before you start

1. You: charge the phone to at least 80%. Keep it unlocked, on the same Wi-Fi as the Mac, with the cable nearby.
2. You: turn on **App Privacy Report** now (Settings, Privacy & Security, App Privacy Report), so it records the whole session (AC-31.4).
3. You: turn on **Battery Percentage** (Settings, Battery).
4. The Mac: `tools/build/export_ios_device.sh --run`. The free install lasts 7 days, so this also renews it.
5. Send back: the build summary block it prints (it hides the phone's identifiers).

#### MAN-P5.1 First launch and the safe areas (MAN-D1, AC-35.3)

1. You: delete Sourdough from the home screen (this deletes its save), then the Mac runs step 4 above again.
2. You: open it. **Look for:** the jar within a few seconds, the top panel below the notch, the button bar above the home line, nothing cut off.
3. You: take a screenshot (side button and volume up) and AirDrop it to the Mac.
4. The Mac: the summary's renderer line names Metal and Forward Mobile, with 0 "SCRIPT ERROR" lines.
5. Send back: the screenshot. QA measures it: the panel's top should be at 55 pt and the bar's bottom at 802 pt (47 + 8, and 844 − 42).

#### MAN-P5.2 The sheets, at Standard and Largest text (AC-37.6, QA-P5-1 to QA-P5-4)

The Mac window found 4 problems (§3B.11). This step checks whether the phone shows them too. Do it at Standard text, then again at Largest (Settings, Text size).

1. You: tap **Feed**. **Look for:** the word "Feed" on one line at the top. All the words of "In a few hours", "Later today" and "Tomorrow morning" fit inside their tiles. The top of the jar shows above the sheet. Screenshot.
2. You: close it and tap **Place**. **Look for:** the top of the jar above the sheet, and the same margin on the left and right of the sheet. Screenshot.
3. You: close it and tap **Inspect**. **Look for:** the top of the jar above the sheet. Screenshot.
4. You: open **Settings**, then **Journal**. **Look for:** nothing cut off. Screenshots.
5. Send back: the screenshots (about 10), and a yes or no for each "look for".

#### MAN-P5.3 Onboarding (MAN-D2)

1. You: after MAN-P5.1's fresh install, go through the guided start, and run each MAN-D2 item.
2. Send back: a yes or no for each MAN-D2 item, and the time the sped-up rise took.

#### MAN-P5.4 Kill the app while it saves (AC-31.6). The Mac does this.

1. You: keep the phone unlocked, the screen on and the cable in for about 5 minutes. Don't touch it. The app will open and close itself 21 times.
2. The Mac: `tools/qa/ios_kill_mid_save.sh --rounds=20`. It needs a debug build with T1's `--qa-save-loop` hook (39b58f2 on), and stops with "HOOK MISSING" (exit 4) without one. It saves to its own folder, never to your real save.
3. Send back: nothing. QA keeps the last lines, including `RESULT:`, and the logs in `build/qa/kill/`.

#### MAN-P5.5 Feel, haptics and sound (MAN-D3, MAN-D4, MAN-D5, AC-31.7, AC-08.4, AC-22.13)

1. You: run every MAN-D3, MAN-D4 and MAN-D5 item. MAN-D5 now includes D-081's phone controls: the silent switch mutes the game, the volume buttons change its level, and haptics still play with the switch on silent. It also includes D-082's silence: there is no room tone, so an idle jar plays nothing but a soft pop for each bubble you see pop, and the volume buttons still set the game's level while it is silent.
2. You: feed, then swipe the app away in the app switcher at once. Reopen. **Look for:** the feed is there once, in the jar and the journal.
3. You (D-079, your report): on a healthy starter, tap Inspect, then Surface. **Look for:** the lid lifts and slides aside first, then the camera rises, and you see the starter's top, not the lid. Close the inspection. **Look for:** the camera comes back down and the lid goes back on and settles, with its sound.
4. Send back: a yes or no per item, your one-line D-059 haptics verdict, and, if haptics stopped on silent, the iOS Haptics setting from MAN-D5. If you heard anything while the jar sat idle, say what it was and what was on screen. If the volume bar showed a bell with the game silent, say so. For step 3, a screenshot of the Surface view (side button and volume up).

#### MAN-P5.6 The warning alert (AC-28, MAN-D6)

1. You: on the fresh install from MAN-P5.1, after the guided start. **Look for:** iOS never asked "would like to send you notifications" so far.
2. You: Settings, turn **Warning alert** on. iOS asks once. Tap **Don't Allow**. **Look for:** the switch goes off and dims, a short note in words says alerts are off, and an "Open iOS Settings" button appears. No sound, no red.
3. You: tap **Open iOS Settings**, then Notifications, then turn Allow Notifications on, and go back to the game. **Look for:** the switch is now on, with no new question from iOS.
4. You: open the dev overlay (three-finger hold, 1 s), tap "send a test notification", and swipe home. **Look for:** one alert naming your starter, at the time the overlay says. Tap it: the game opens.
5. You: turn the switch off and swipe home. The Mac: the log line for pending alerts shows none (TBD-T1).
6. You: in iOS Settings, turn Sourdough's notifications off, then go back to the game. **Look for:** Settings shows the same note and button as step 2. Nothing else in the game mentions it.
7. You: play once in daylight and once in the evening (the first MAN-D6 item), and do the swipe-home return check (the second).
8. Send back: a yes or no per step, the time the test alert arrived, and a screenshot of step 2's screen.

#### MAN-P5.7 Offline and Airplane mode (AC-31.2 to AC-31.4)

1. You: turn on Airplane mode and make sure Wi-Fi is off. Swipe Sourdough away, then open it.
2. You: feed, smell, try every Inspect choice, move to another place, open the journal and Settings. Swipe home and come back. Swipe the app away and open it again. **Look for:** everything works, with no error, no waiting, and no "offline" message anywhere.
3. You: still in Airplane mode, turn the warning alert on (if it's off). **Look for:** it turns on as usual.
4. You: turn Airplane mode off. At the very end of the session, open Settings, Privacy & Security, App Privacy Report, Sourdough. **Look for:** no network activity and no websites listed. Also: iOS never asked to "find devices on your local network".
5. Send back: a yes or no per step, and a screenshot of Sourdough's App Privacy Report page.

#### MAN-P5.8 Changing the phone's clock (AC-33)

Do this within 5 days of the last install. The free install stops opening after its 7 days, and moving the clock forward can reach that date early. If the app won't open while the clock is moved, turn Set Automatically back on (it opens again with the save intact) and write that down.

Every step starts in Settings, General, Date & Time, with **Set Automatically** off.

1. You: feed the starter and write down its status word. Swipe the app away.
2. You: move the date **1 day forward**. Open the game. **Look for:** a short time-lapse, at most 3 short lines about the day, and a status word that fits a day without food.
3. You: swipe the app away, turn Set Automatically **on**, open the game. **Look for:** no time-lapse, and nothing changes (the game ignores the clock going back).
4. You: swipe away, set the time **3 hours back**, open. **Look for:** nothing changes. Turn Set Automatically on, open again: still nothing changes.
5. You: swipe away, set the time **8 hours back**, open. **Look for:** nothing changes. Turn Set Automatically on and open again: about 8 hours pass at once, with a time-lapse (this is the documented limit, CLK-17).
6. You: with the game open, set the **Time Zone** to a city 9 hours ahead of you, then go back to the game. **Look for:** no time-lapse and the same status. The journal's times now read in the new zone. Feed once. Then turn Set Automatically on.
7. Send back: for each step, the status word before and after, whether a time-lapse played, and the summary lines word for word.

#### MAN-P5.9 Privacy, credits and licenses, and Erase all data (AC-29, AC-30)

1. You: Settings, **Privacy**. **Look for:** it says the game collects no data and works offline. No links. Back.
2. You: Settings, **Credits and licenses**. Open Figtree and scroll to the end. **Look for:** the full license, ending with the words "OTHER DEALINGS IN THE FONT SOFTWARE". Do the same for Fraunces, the Notification Scheduler and Godot Engine.
3. You: set text size to Largest, open "Parts inside Godot", then the longest one. **Look for:** it opens with no pause or stutter.
4. You: Settings, **Erase all data**, then tap **Keep everything**. **Look for:** your starter and journal are unchanged.
5. You: Settings, Erase all data, Erase all data, then **Erase everything** (tap it twice quickly). **Look for:** the game starts from the very beginning, M.'s note, with text size back to Standard.
6. You: turn the warning alert on. **Look for:** iOS doesn't ask again (it remembers your earlier answer).
7. Send back: a yes or no per step, and screenshots of the Credits page and of the first screen after the erase.

#### MAN-P5.10 Battery, heat and timing numbers (AC-34, AC-35, MAN-D7)

**Run A counts: unplugged.**

1. You: brightness at 50% with Auto-Brightness off (Settings, Accessibility, Display & Text Size), Low Power Mode off, other apps closed, the silent switch off and the phone's volume at medium, battery at 80% or more. Unplug. Write down the battery %.
2. The Mac, only if the phone is paired over Wi-Fi (no cable): start the 15-minute xctrace recording from the table above, then tell you to open the game.
3. You: open the game and the dev overlay. Write down the frame line (p50, p95, cap) at minute 0.
4. You: minutes 0 to 5, don't touch the phone. Write down the frame line at minute 5.
5. You: minutes 5 to 10, play: turn the jar, feed, smell, inspect, move, open every sheet.
6. You: minutes 10 to 15, don't touch it. At minute 15, write down the frame line and the battery %, and touch the back of the phone: cool, warm or hot?
7. You: Settings, Battery, Last 24 Hours. Write down Sourdough's % and its minutes on screen.

**Run B, only if Run A had no Wi-Fi recording:** the Mac records the same 15 minutes with the cable in. Charging warms the phone, so Run B's thermal state is a worst case, and its battery numbers don't count.

**Timing and draw calls:**
8. You: swipe the app away, then time icon tap to jar with a stopwatch, 3 times. The Mac reads the `[timing]` lines too.
9. You: dev overlay, jump +14 days, swipe away, reopen. **Look for:** the jar shows within about 2 s while it catches up.
10. The Mac: from `build/logs/ios-device-console-*.log`, the `[render] main idle`, `[timing]` and `[sheet] open` lines (T2's b0d5bbe, debug builds only).

Send back: this table, filled in.

| What | Target | Result |
|---|---|---|
| Battery % before, after (Run A) | OD-52 proposal: a drop of 3% or less | |
| Sourdough in Settings, Battery: % and minutes | recorded | |
| Thermal state over 15 min (xctrace) | never serious or critical (AC-34.2) | |
| Frame line at 0, 5, 10, 15 min | idle cap 30; p95 at 15 within 10% of minute 0 (AC-34.3) | |
| Heat at 15 min | not hot (AC-34.4) | |
| CPU % while idle and while playing (xctrace Activity Monitor) | recorded | |
| Launch to jar, 3 cold launches | middle ≤ 2 s (AC-35.2, PERF-05) | |
| Resume after +14 d: jar shown | ≤ 2 s (AC-35.2) | |
| Draw calls, jar surfaces, triangles | < 30, < 10, ≤ 16k (AC-35.1) | |
| Sheet open and close hitches | none over 33 ms after warm-up (AC-35.4) | |
| Memory, highest in the session (Xcode's gauge) | recorded | |

#### MAN-P5.11 What QA does with it

QA fills §3B.12 from your answers, labels every number "iPhone 13 Pro (device)" with the commit, and turns each "no" into a bug with a severity (§11) and an owner. A step you couldn't do is fine: say which one and why.

### iPhone checklist (Phase 6A): MAN-P6A.0 to MAN-P6A.4

The director builds and installs. You look, about 15 minutes. Answer each item yes or no, and send a photo of anything odd.

#### MAN-P6A.0 Before you start

- The director runs `tools/build/export_ios_device.sh --run` on the merged 6A commit and notes its hash.
- The phone is unlocked, at Standard text (Settings, Text size).

#### MAN-P6A.1 The info line (AC-38.20)

1. Under the starter's name, is there one line with the place, its temperature, "Day" and the weight in grams?
2. Is it easy to read on the kitchen wall by day? Check again after 21:00 (the night palette).
3. Open the place sheet. Do its place and temperature match the line?
4. Move the jar to the fridge, then back to the counter. Does the line say "warming up" with the counter's 22 °C? It should go away after about 3 hours.
5. Tap the name. Does a card open with every reading and its label?
6. Set the text size to Largest. Does the line stay on one line, shortening rather than wrapping or cutting off? Does the jar still fill the middle of the screen?
7. Does the Day number match the journal's day for today?

#### MAN-P6A.2 The feed sheet (AC-39.14)

1. Are there three amount choices and no question about when you'll check next?
2. Does anything on the sheet tell you to feed later or come back at a time? (It should only say when the starter will be at its best.)
3. Feed, then Mix: is that 2 taps?
4. Pick the biggest amount. Does the footer say "Keep 14 g. Add 70 g flour and 70 g water."? Does the line under it change?

#### MAN-P6A.3 Onboarding B7 (AC-40)

Only if the director asks, because it erases the starter: Settings, Erase all data, then the tour to B7. Is the smallest amount picked already? Do the two tips point at the amount line, then at the choices?

#### MAN-P6A.4 What QA does with it

QA fills §3C.8 from your answers, labels every observation "iPhone 13 Pro (device)" with the commit, and turns each "no" into a bug with a severity (§11) and an owner.

### iPhone checklist (Phase 6B): MAN-P6B.0 to MAN-P6B.8

The director builds and installs. You hold the phone in one hand for most of it, about 20 minutes. Answer each item yes or no, and send a photo or screen recording of anything odd. Haptics stay on (Settings) unless an item says otherwise.

#### MAN-P6B.0 Before you start

- The director runs `tools/build/export_ios_device.sh --run` on the merged 6B commit and notes its hash. PERF-6B-mac (§7) has run on the same commit.
- The phone is unlocked, at Standard text, with Reduce Motion off (iOS Settings, Accessibility, Motion).
- The starter is healthy (`active`, `near_peak` or `at_peak`), so the jar has something to look at.

#### MAN-P6B.1 Lift and put back (AC-41.6, AC-41.7)

1. Double tap the jar. Does it lift toward you in about half a second, with a medium buzz and a glass-off-wood sound?
2. Does the bottom bar change to Turn, Farther, Put back, Closer, Turn, and the name at the top tuck away?
3. Double tap anywhere, on the jar or beside it. Does it go back to exactly where it was, facing the same way, with a light buzz and a soft set-down?
4. Double tap beside the jar (not on it). Does the camera go home as before, with no lift?
5. Tap the jar once, slowly, then once more after a second. Two pokes, and no lift?
6. Inspect, then "Pick it up". Does the sheet close, then the jar lift? That's 2 taps.

#### MAN-P6B.2 While held: turn, look, zoom (AC-41.10)

1. Drag sideways. Does the jar turn on its own axis, and keep spinning a little after you let go?
2. Drag up and down. Does the camera tilt over and under the jar, never the jar itself? Does the starter stay level?
3. Pinch out on the band. Does the band stay under your fingers as it grows? Does it stop at about 3×, with a light tick?
4. One hand only: tap a spot on the jar, then tap Closer 3 times. Does the view move to that spot and zoom in on it? Does Closer look dimmed (not just a different color) at the top?
5. Tap Farther until it dims. Is the whole jar back in view?
6. Two-finger drag. Does the view pan, but never so far the jar leaves the middle of the screen?
7. At full zoom, do the bubbles, the band and the lid's wood look sharp, not blurry or blocky? (art-director reviews the screenshots too.)

#### MAN-P6B.3 The hold bar (AC-41.2, AC-41.9)

1. Can you read every label without squinting: Turn, Farther, Put back, Closer, Turn?
2. Do the two Turn buttons turn the jar 45° left and right, about a third of a second each?
3. Long-press a button. Does the large label show?
4. Set the text size to Largest and lift again. Does every label still fit, with nothing cut off?

#### MAN-P6B.4 60 s held at full zoom (AC-41.8, PERF-6B)

1. F3 (three-finger hold) shows the frame line. Lift, pinch to full zoom on the band, and keep turning the jar slowly with one finger for 60 s.
2. Screenshot the frame line at 0, 30 and 60 s. QA reads the max frame and the frames over 20 ms against §15.9: max 16.7 ms over 2 s, at most 1 frame over 20 ms.
3. Stop touching for 5 s, still held. Does the frame line drop to about 30 fps?
4. Is the phone warm, hot or cool afterward?

#### MAN-P6B.5 The screw lid (AC-41.6a, AC-41.11)

1. Put the jar back. Drag right across the lid, slowly. Does it unscrew with a click about every eighth of a turn, and come free with a soft pop after about one full turn? Does it land beside the jar?
2. Does a "Put lid on" button show at the bottom right, just above the bar? Tap it. Does the lid go back on in one step?
3. Twist the lid halfway and let go. Does it stay half-unscrewed? Did the camera stay still the whole time, even when your finger slid off the lid?
4. Tap the lid once. Does it open by itself after a short pause? Tap the resting lid once. Does it close?
5. Double tap the lid. Does the jar lift instead, with the lid untouched?
6. Drag the resting lid a little and let go. Does it slide back to its spot? Drag it all the way onto the jar. Does it seat, then screw on (by itself, or with a leftward twist)?
7. Lid off, lift the jar, then drag down. Can you look down into the open mouth?

#### MAN-P6B.6 A moldy or empty jar (AC-41.12)

Only if the director gives you a moldy or empty fixture build.
1. Tap or twist the lid. Does it rattle a little, with two light buzzes, and stay shut? Moldy: does the "locked" message show?
2. Can you still double tap to lift and look at it?

#### MAN-P6B.7 The background (AC-41.3, AC-41.5)

1. Lift the jar, zoom in, then swipe home and come back. Is the jar back in its place, with no animation, and the normal bottom bar?
2. Unscrew the lid, swipe home and come back. Is the lid back on?
3. Lift the jar and pull down Control Center, then put it away. Is the jar still held?

#### MAN-P6B.8 What QA does with it

QA fills §3C.9 from your answers, labels every observation "iPhone 13 Pro (device)" with the commit, and turns each "no" into a bug with a severity (§11) and an owner. Frame times from MAN-P6B.4 go into §7's PERF-6B row next to the PERF-6B-mac estimate.

### iPhone checklist (Phase 6C): MAN-P6C.0 to MAN-P6C.10

**Superseded by MAN-P6D (6D, D-115).** The feed sheet, the steps and the tiles are gone. Kept as the record of 6C's check.

The director builds and installs. This is the user's feel pass for feeding by hand, about 25 minutes, plus a 10-minute wait in MAN-P6C.7 that you can skip. Answer each item yes or no, and send a photo or screen recording of anything odd. Haptics stay on (Settings) unless an item says otherwise. The times and rates are tuning knobs (ux §24.2, D-114), so "it feels slow" or "too fast" is a useful answer too.

#### MAN-P6C.0 Before you start

- The director runs `tools/build/export_ios_device.sh --run` on the merged 6C commit and notes its hash. `tests/run.sh --strict` passed on the same commit, with HF-07b and HF-07c.
- The phone is unlocked, at Standard text, with the silent switch off and the volume at medium, so the beeps and the stir are heard.
- The starter is healthy and on the counter, with the lid on. It's been fed at least once with a tile, so the sheet opens on a tile.

#### MAN-P6C.1 The sheet's two finishes (AC-42.1, AC-42.7, BT-13)

1. Tap Feed. Do you see "Do it for me" and "By hand" at the bottom, side by side?
2. Tap "Do it for me". Does the feed run as before (lid off, spoon, flour, water, stir, lid on), in 2 taps in all?
3. Later, after MAN-P6C.3's feed with odd grams: tap Feed. Is "Last time" at the top, already chosen, with its grams ("20 · 90 · 90 g" style)? Is the water row hidden? Tap a tile. Does the water row come back?

#### MAN-P6C.2 "Do it for me" on every step (AC-42.1, AC-42.12)

1. Tap Feed, then "By hand". Does the sheet slide away, the scale, bowl and flour come in, and the jar move onto the scale, in about half a second?
2. Tap "Do it for me" on every step until the lid is back on. Count the taps from Feed: 9 with no hooch, 10 with hooch?
3. On Discard, Flour and Water, does the number land exactly on the target (Keep 50 g, Add 50 g and so on) and stay there for a moment before the next step?
4. Does the scale's own display on the 3D scale show the same number as the panel at every step?
5. Do the dots at the top of the panel fill in, one step at a time, with the current one ringed?

#### MAN-P6C.3 By hand with your thumb (AC-42.4, AC-42.18, ux §24.2)

1. Start another feed by hand. On Discard, press and hold on the jar. Does the starter go down slowly at first, then faster after a second, and slow again near the target?
2. At the target, does it stop for a moment with a medium buzz and one beep, and the marker turn into a check?
3. Tap the jar quickly, a few times. Does each tap change the number by exactly 1 g, with a tiny tick?
4. Hold on "Spoon out" instead of the jar. Does it behave the same?
5. On Flour and on Water, does the scale beep once and go to 0 as the step starts (the tare)?
6. Aim for odd grams: keep 20 g, add 90 g flour and 90 g water. Can you land each one by hand without fighting it?
7. Is every hold free of extra sounds (no beep every few grams, no "wrong" sound at a limit)? Only the target and the tare beep (D-111).

#### MAN-P6C.4 Limits and notes (AC-42.4, ux §24.4)

1. On Discard, hold until it stops. Does it stop at 5 g with "Keep at least 5 g, so there's starter to feed."?
2. On Flour, hold past the target until it stops. Does a note say it's the most flour? Two light buzzes, and no red?
3. On Water, tap Next before adding the minimum. Does Next pulse its note with two light buzzes, and stay put?
4. If the total is under 50 g at Water, is there an "Add more flour" button, and does it take you back to Flour?
5. Does every note fit on 2 lines, and is the jar still visible above the panel?

#### MAN-P6C.5 Hooch, stir, band and lid (AC-42.6, AC-42.5, AC-42.18, D-114)

Hooch only if the jar shows a liquid layer on top, or the director gives you a hooch build.
1. On Hooch, hold "Pour it off". Does the jar tip over the bowl, and the liquid layer thin as it pours? Let go. Does it tip back? Tap Next. Does the rest pour off by itself?
2. On Stir, draw circles on the jar with one finger, either way. Is there a light buzz and a stir sound per circle, and does the ring fill? At the end, a scrape sound and a medium buzz?
3. Looking down into the jar on Stir, can you see the stir well? (D-114 keeps this steeper view. Say if it feels odd.)
4. On Rubber band, drag the band. Does it follow your finger, then ease to the starter's surface? Can you still see the band and the scale?
5. On Lid on, twist the lid on. Does the feed apply only as the lid snugs, with a success buzz, then the usual result card?
6. Does the line at the top show the new weight only after the lid is on, never a number in between?

#### MAN-P6C.6 Going back and stopping (AC-42.2, ux §24.5)

1. On Flour, before adding any, tap ‹. Are you back on Discard? Add some flour. Is ‹ gone?
2. On Water, tap ‹. Are you back on Flour with your flour still there? Tap Next. Is your water still there?
3. Once stirring starts, is ‹ gone?
4. Tap ✕ on any step. Does the jar go back to how it was, with "That feed wasn't finished, so the jar is just as it was."? Open the journal. Is there no new feed?

#### MAN-P6C.7 Leaving the app mid-feed (AC-42.3, AC-42.14)

1. Mid-feed on Water, swipe home, wait about a minute, and come back. Are you on the same step with the same grams and the lid where it was?
2. Optional, 10 minutes: mid-feed, swipe home and wait at least 10 minutes. Come back. Is the feed gone, with the same toast, and the jar as it was?
3. Mid-feed, swipe the app away in the app switcher, then open it again. Is the jar as it was before the feed, with no toast and no new journal line?

#### MAN-P6C.8 Away from the counter (AC-42.17)

1. Tap Place and move the jar to the fridge. Feed by hand. Does the jar move to the counter scale for the feed, and back to the fridge at the end?
2. During that feed, does the line at the top still say the fridge's temperature?

#### MAN-P6C.9 Frame time and heat (AC-42.19, PERF-6C)

1. F3 (three-finger hold) shows the frame line. Do a whole feed by hand, holding and stirring as a player would.
2. Screenshot the frame line on Flour, mid-Stir and on Rubber band. QA reads them against PERF-6C (§7): a p95 frame time of 34 ms or less, and no frame over 50 ms once the props are in (one hitch as they come in is fine).
3. Is the phone warm, hot or cool afterward?

#### MAN-P6C.10 What QA does with it

QA labels every observation "iPhone 13 Pro (device)" with the commit, and turns each "no" into a bug with a severity (§11) and an owner. The frame times from MAN-P6C.9 go into §7's PERF-6C row, read against its bar: p95 34 ms or less during the feed, and no frame over 50 ms after the props are in (the entry may have one hitch). The feel answers (rates, framings, sounds) go to the director as tuning notes for T2 and T3, not bugs, unless something can't be done.

### iPhone checklist (Phase 6D): MAN-P6D.0 to MAN-P6D.10

The director builds and installs. This is the user's feel pass for free feeding, about 30 minutes, plus a 10-minute wait in MAN-P6D.6 that you can skip. Answer each item yes or no, and send a photo or screen recording of anything odd. Haptics stay on (Settings). Per D-109, it runs on the iPhone 13 Pro only, with no text-size or reduce-motion pass.

#### MAN-P6D.0 Before you start

- The director runs `tools/build/export_ios_device.sh --run` on the merged 6D commit (after wave 3) and notes its hash. `tests/run.sh --strict` passed on the same commit, with 0 skipped.
- The phone is unlocked, at Standard text, with the silent switch off and the volume at medium.
- The starter is healthy and on the counter, with the lid on, and has been fed at least once, so "Do it for me" has a last feed to repeat.
- For MAN-P6D.9, the director also has a way to launch the same build with `--max-fps=120` (T1's debug flag) and to read the `[feed]` line (`export_ios_device.sh --launch-only`).

#### MAN-P6D.1 The counter (AC-42.24, AC-42.28, ux §25.3)

1. Tap Feed. In about half a second, do the jar move onto the scale and the four flour bags, the jug, the spoon and the bowl come in, with the lid's resting spot front left?
2. Are all four bags there, even if you've only used one flour before (D-116)?
3. Without reading the labels, can you tell the bags apart by shape and print, not only by color?
4. Is anything covering the jar or the scale's number? Can you read the number?
5. Does the camera stay still while the counter opens and while you work, except when you pick up the spoon?

#### MAN-P6D.2 Any order, by hand (AC-42.20, AC-42.25, ux §25.4)

1. Twist the lid off. Before pouring anything out, press and hold the white bread bag. Does it arc over the mouth, tip and pour while you hold, and stop the moment you let go?
2. Hold the jug for a few seconds. Same?
3. Now drag the jar sideways toward the bowl. Does it tip, and does starter run out into the bowl, faster the more you tip? Does a tag show "−… g" while it pours?
4. Drag up or down on the jar instead. Does the rubber band move, and not the jar?
5. Press the spoon and draw circles anywhere on the screen. Does the camera tilt to look in, and does the loose flour and water mix in over about 4 circles? Do you feel a light tick per circle and a firmer one when it's all mixed?
6. While you pour, does the line at the top read the ratio and the water ("1 : 2 : 2 · 100% water" style), changing as you go? Does it never show a warning word while you're pouring?

#### MAN-P6D.3 The two limits (AC-42.4, BT-27)

1. Hold the jug until it stops on its own. Does it slow down near the end and stop at 200 g, with one light buzz and a short note that the jar is full, no red and no error sound?
2. Pour the starter out until it stops. Does it slow to a glop and stop at 5 g, with a thin coat left on the glass and one light buzz?
3. After the full stop, can you still pour out and stir?
4. Put the lid back on, then hold a bag. Does it hover over the lid with one light bump, and pour nothing?

#### MAN-P6D.4 Hands or buttons, never both (AC-42.23, ux §25.5)

1. When you start pouring by hand, do the buttons slide away, while the ✕ and the top line stay?
2. Wait 10 seconds without touching. Do the buttons stay hidden?
3. Tap the counter, or the small handle. Do the buttons come back?
4. Using only the buttons, make a feed with one flour: Feed, then hold Pour out, Flour, Water and Stir, then Lid on. Is that 6 presses, with the first hold opening the lid for you?
5. Tap a bag quickly. Do the buttons come back with the bag's name, and nothing pours?

#### MAN-P6D.5 Closing the jar (AC-42.21, AC-42.26, EC-66)

1. Add flour and leave it unmixed, then tap "Lid on". Does the spoon stir for about a second before the lid goes on?
2. Do it again, but carry the lid onto the jar yourself. Does the lid wait just above the mouth while the spoon stirs, then screw on?
3. Open the counter, pour a little starter out, add nothing, and put the lid on. Does a short message say what you did, with no result card?
4. Open the counter, do nothing, and put the lid on. Does it close quietly, with no message?

#### MAN-P6D.6 Leaving midway (AC-42.2, AC-42.3, EC-71)

1. Pour some flour, then tap ✕. Does the jar fade back to how it was, the props leave, and a short "stopped" message show?
2. Open the counter and tap ✕ without doing anything. No message?
3. Hold the jug, and while it pours, swipe home. Come back after 2 minutes. Is the counter as you left it, with the water stopped where it was?
4. Optional: leave mid-feed for 10 minutes or more. On return, is the feed gone, with one message after the welcome back?

#### MAN-P6D.7 "Do it for me" (AC-42.22, BT-24)

1. Tap Feed, then "Do it for me". Does it repeat your last feed (the same grams) in about 8 seconds, and close the lid? Is that a fair length, or too slow? (D-127: about 8.4 s from the button to the commit on the Mac, accepted for now and judged by you on the iPhone.)
2. Is that 2 taps in all? Did a "Skip" button show while it ran?
3. Start it again, and halfway through, press a bag. Does it stop right there? Bring the buttons back and tap "Do it for me" again: does it finish without undoing what you added?

#### MAN-P6D.8 The props and the place (AC-42.17, AC-42.19, D-116)

1. Move the jar to another place, then Feed. Does it carry to the counter and back afterward?
2. While stirring, does the spoon's handle stay inside the glass?
3. Does anything look wrong: a prop poking through another, a bag floating, a flicker as props come in?

#### MAN-P6D.9 Frame time and heat (AC-42.19, PERF-6D)

1. Do one whole feed by hand, as a player would: open, pour out, two bags, water, stir, lid on. The director saves the `[feed]` line.
2. The director relaunches with `--max-fps=120` and you do the same feed. The director saves that `[feed]` line too.
3. Did either run feel smoother or jumpier? Is the phone warm, hot or cool afterward?
4. Back at 60: feed 100 g of flour and no water into 50 g kept, so the jar becomes a dry crumb. The director saves the `[feed]` line, relaunches, and saves the `[render] main` line with the crumb at home (PERF-6D point 7, D-118). Does the crumb look lumpy and matte, not glossy and not gray or sick?
5. **D-124's build, no flags** (after T1's D-124 commit): one whole feed by hand, with a few taps on the counter's buttons and a drag while it runs, as a player would. The director saves the `[feed]` line and, after the props leave and 3 s pass with no touch, the `[render] main` line. Pass: the `[feed]` line has one cap, 120, for the whole feed, and 0 cap changes (a touch mid-feed must not drop it to 60, QA-P6-56), with PERF-6D's 120 bars; home reads cap 30. Then step 4's crumb feed once more on this build: its `[feed]` line must hold the 120 bars too (point 7; the crumb's lumps were measured only at 60). On one more feed, start turning the jar while the props are still leaving (EC-74): does the turn look even, with no judder as the cap goes from 120 to 60?
6. Same build, Low Power Mode on (Settings, Battery), one short feed. iOS is reported to hold ProMotion screens to 60 Hz in Low Power Mode [not checked on this phone]. Record the line's "Hz screen", its cap and its refresh buckets. Pass: no cap changes, and either a 60 cap on a "60 Hz screen" or a 120 cap whose frames still read evenly. Anything else is a finding for T1 (EC-72).

**Status, 2026-12-19, build 5278b89:** steps 1 and 2 are done, and their lines are in §7's PERF-6D row. Step 3 is answered: "Smoother, phone cool" (the user, after both runs), and the director decided OD-65 as D-124 (the feed at 120 on a 120 Hz screen). Steps 5 and 6 wait for T1's D-124 build. Step 4 is done and passes: its lines are in §7, and the user's answer to the look question was "Looked right" (iPhone 13 Pro (device), build 5278b89, 2026-12-19). That answer also stands for the crumb being on screen (QA-P6-55). Read point 1 from the line's "over 33.4 ms" count and its refresh buckets, not from the p95: at the 60 cap on the 120 Hz screen, every frame takes 2 refreshes and the p95 sits at 17.1 to 17.3 ms from timing jitter alone (director, 2026-12-19).

**Status, 2026-12-22, build 87963b3 (D-124's own build, no flags), iPhone 13 Pro (device):** step 5's second half is done. The user fed the crumb once more, with the jar away from the counter, and the director saved the `[feed]` line (§7's PERF-6D row): one cap, 120, for all 26.8 s, 0 cap changes, 99.91% of frames in one refresh, a largest step of 11.3 mm, 0 frames over 33.4 ms, and "crumb 0.99", so the 120 bars hold on the costliest look. Its commit frame read 108.3 ms (QA-P6-57, S3). Home at launch read 30.5 fps at cap 30. Not run, and moved to Phase 7 by the user's call when 6D closed at 120 (D-125): step 5's first half (a normal feed with taps on the hold buttons and a drag, then home at cap 30), step 5's jar turn as the props leave (EC-74), step 6 (Low Power Mode, EC-72), and the `[render] main` line after a relaunch on the crumb (the phone locked and the relaunch was refused).

#### MAN-P6D.10 What QA does with it

QA labels every observation "iPhone 13 Pro (device)" with the commit, and turns each "no" into a bug with a severity (§11) and an owner. The `[feed]` lines go into §7's PERF-6D row, read against the bars for their screen and cap. The 120 run's reading went to the director and became D-124.

**Status (D-126, 2026-12-22):** MAN-P6D.1 to .8 are recorded as accepted by the user's call (D-125). The user fed freely on the iPhone and chose to move on, and no step-by-step answers were taken, so none of their "Look for" items has a per-step device result. MAN-P6D.9's open steps (the normal feed with touches, EC-74, Low Power Mode, home after a relaunch on a crumb) are Phase 7 wave 2's iPhone session.

**Rulings (D-127, 2026-12-22):**
- The "Do it for me" repeat takes about 8.4 s from the button to the commit (Mac estimate, t2-smooth). It is accepted for now, and the user judges its length in the wave 2 iPhone session (MAN-P6D.7 step 1 asks).
- A tap on the scale names nothing and only shows the controls, as built and as in ux §25.5. D-121's "A tap on the scale names the jar" is corrected. No QA test asserted the old line, so no test changes.

---

### iPhone checklist (Phase 8): MAN-P8.0 to MAN-P8.15

From architecture §18.11's 9 items and roadmap Phase 8's "Done when". One session with the user on the iPhone 13 Pro, on the wave 3 merge, built with `tools/build/export_ios_device.sh --run`. Every number is "iPhone 13 Pro (device)". The probe lines come from the device log (`--launch-only` reads them). **Order:** MAN-P8.0, P8.1, then P8.5 before any share completes (QA-P8-8), then the rest in order. **Ran in part on 2026-12-26:** the results are below the table, and what is left is in "Still open on the phone".

**The phone holds the user's real starter (D-138).** Deleting the app (P8.3), Erase all data (P8.5) and starting over (P8.10) delete or replace it. Before any of them, copy both save files and the settings to the Mac and get the user's yes, or use a second bundle id.

| ID | What to do | Pass when |
|---|---|---|
| MAN-P8.0 | Build, install and launch. Note the commit, the renderer line and the script errors | "renderer: Metal 4.0 - Forward Mobile ... Apple A15 GPU" and 0 script errors |
| MAN-P8.1 | Read the boot lines for the `SourdoughIOS` plugin (needs a line that prints them, QA-P8-16) | The singleton is found: the bridge reports `supported` true, and `text_size_category()` returns an iOS category, not `""` |
| MAN-P8.2 | Share from the main screen. Watch the preview | The card frame shows at once, the jar fades in, and Share enables. The iOS sheet shows the image alone: no caption, no link |
| MAN-P8.3 | Save Image (first time on this install; to see the prompt again, delete the app first) | iOS asks with our permission string (`NSPhotoLibraryAddUsageDescription`, narrative's words), and the image is in Photos. With Don't Allow, nothing crashes (EC-89) |
| MAN-P8.4 | Share three ways: Save Image, Copy, then Cancel | "Done." after Save Image and Copy, and back on the preview after Cancel. Settings' reminder state shows the first two counted, the cancel not |
| MAN-P8.5 | **Run this first, before any share that completes (MAN-P8.2 to P8.4):** a completed share within 20 h skips the nudge even with the debug time (QA-P8-8). On a named starter that isn't in the fridge and isn't at risk: in Settings, turn the reminder row off and on again (a change there marks the offer as seen, ux §26.5) and allow notifications. Then on the Mac: `LAUNCH_ARGS="--verbose -- --share-nudge-in=120" tools/build/export_ios_device.sh --launch-only`. Background the app (go Home) and read the `[timing]` line. Force-quit it from the app switcher. Wait about 2 min, then tap the notification. Second try: an `attention` event waiting (a fixture build, if the director gives one) | The `[timing]` line reads "share nudge plan (background, debug fire in 120 s, fires at <unix>, <variant>)". The notification arrives about 2 min after the background. The game cold-starts, and the preview opens once the main screen is idle. With an attention event waiting, that runs first and no preview opens. **If the line says "not run: <reason>" or "none: <reason>":** `off` or `offer_not_seen`, change the reminder row; `no_permission`, allow notifications; `fridge`, move the jar; `shared_recently`, wait 20 h or use Erase all data; `honest`, it's an at-risk day, so feed first; `paused`, 3 nudges fired without a completed share, so use Erase all data (it resets the reminder), then name a starter and change the reminder row again |
| MAN-P8.6 | Change the text size in Settings (L, XL, XXXL), then with the Control Center slider, returning to the game each time | 100%, 125% and 150% on each return, with no restart |
| MAN-P8.7 | A free feed with water and flour streams, at the feed's cap; then the held jar at 3× with close-up bubbles; then D-124's lift, turn and zoom run. Launch with `--max-fps=120` for the held jar, or it runs at 60 | PERF-P8-STREAM and PERF-P8-BUBBLES (§7): at least 99% of frames in one refresh at 120, no frame over 25 ms besides the commit frame. Draw calls stay under 30. The held jar's frames and the feed's draw calls need new log lines (QA-P8-16) |
| MAN-P8.8 | Share twice and read the `[share]` lines | `capture_ms` is logged for both. Over 600 ms, the ring showed. Recorded, not gated (§18.9) |
| MAN-P8.9 | A crumb feed with the reference forecast's early exit (spec §23.10, V39) | Phase 7's "main thread waited" line is recorded, against Phase 7's number |
| MAN-P8.10 | Share once (after MAN-P8.5). Then in Settings, Start a new starter, confirm, and name the new one (or Pick for me). Share again | The confirm's safe choice is "Keep {name}". The new starter is at its peak on the counter on Day 1, the journal keeps the old chapter with a memorial and no unfed line, and the new card shows the new name and Day 1, never the old image (AC-43.15, AC-47) |
| MAN-P8.11 | Feed to the brim (pour until the pours stop), close the lid, read the result card. Then a usual 1:1:1 feed | The brim-full feed's card shows "It may rise over the top." under its rise-window line. The 1:1:1 feed's card doesn't (AC-46.11) |
| MAN-P8.12 | Only if T2's smear ships (P1). After MAN-P8.11's brim-full feed, look at the jar's outside at about 1 h, then again 12 h or more after the feed (the next morning) | Wet and glossy at 1 h; dry and matte by 12 h. The same paste color throughout: never pink, orange, red, fuzzy or mold-like (AC-46.12, rule 5) |
| MAN-P8.13 | Only if the director gives a moldy fixture build filled above 142 mm. Let the mold close-up run (or tap "Show me"). Try to tap and twist the lid while it is up. Try Feed | The lid lifts straight up with no twist and no sound, the starter's top with its mold shows, and the lid goes back on as the camera returns. Taps and twists on the lid do nothing; Feed stays locked with the mold message. Below 142 mm the close-up looks through the glass with the lid on (AC-48.11) |
| MAN-P8.14 | **A notification that arrives while the game is open** (D-131: the iPhone session adds it). With the game in front, hold three fingers for 1 s to open the dev panel, tap "Send test notification", close the panel, and keep the game in front for about 15 s | The banner shows over the game with its sound about 10 s later (the plugin presents banner and sound in the foreground). The game keeps running: no sheet, card or preview opens, since only the share reminder's kind opens anything. No crash and 0 script errors. The share reminder itself can't arrive in the foreground on purpose, because Session cancels it at every resume (AC-20.4) |
| MAN-P8.15 | **The spill as it happens** (BT-34, T2's spill timing merged at f05dfdf). Feed 1:1:1 to the brim (pour until the pours stop) on the counter, close the lid, and stay on the main screen. Open the dev panel (three fingers for 1 s) and tap "60x", so the rise reaches the top within about a minute (at 22 °C a brim-full 1:1:1 starts spilling within 60 min, AC-46.2). Tap "1x" once it runs over. Watch until it runs over. Then go Home and come back, and change the place and back | The run grows down the outside of the jar as it happens, easing in, never there all at once. After the return and each place change it is simply there (it snaps), with no replay of the flow. Never pink, orange, red or fuzzy (rule 5). The journal has one spill line after the next feed (AC-46.4) |

#### Results, 2026-12-26

iPhone 13 Pro (device), iOS 26.6. The session ran on 90abb80. The launch with an empty shader cache ran on 22f75b7. The user ended the session early (D-136). QA read the numbers marked "log" from the session's logs. The rest are the director's record. Only PASS is a pass.

| Row | Result | What was seen |
|---|---|---|
| MAN-P8.0 | **PASS** | "Metal 4.0 - Forward Mobile", Apple A15 GPU, 0 script errors in all 6 launches (log). Each launch has one harmless engine error line about `mouse_get_position()`. The notification plugin also logs "not found in plugin's cache!" when it cancels reminders that aren't set |
| MAN-P8.1 | **NOT RUN** | No reading. Save Image completed, so the bridge works, but nothing printed `supported` or `text_size_category()` (QA-P8-16) |
| MAN-P8.2 | **PARTLY** | The preview opened, pictures were captured, and the user confirmed that it looked as described. Not checked: that the iOS sheet shows the image with no caption and no link |
| MAN-P8.3 | **PASS** for the save | The card is in Photos, the share is stored, and the next reminder moved to 19:30 the following day. Not recorded: the words of iOS's permission prompt. **NOT TESTED:** Don't Allow (EC-89) |
| MAN-P8.4 | **PARTLY** | Save Image is done, under P8.3. **NOT TESTED:** Copy and Cancel (the user skipped them) |
| MAN-P8.5 | **PASS** | Held as `honest` at mold risk 0.485 after 95 h unfed. After a feed, planned at +120 s. The preview opened about 1 s after a start from closed. The plan line without a debug flag was right too: `plain`, 19:30 (log). **NOT RUN:** the second try with an attention event waiting (EC-91) |
| MAN-P8.6, EC-88 | **NOT TESTED** | 150% has passed on the Mac only |
| MAN-P8.7, the feed | **PASS** | PERF-P8-STREAM (§7). The user accepts the look of the streams |
| MAN-P8.7, the free turn | **PASS** | 652° without a stop, about 1.8 turns (the list asks for 2). Not recorded: the double tap that puts the jar back facing front |
| MAN-P8.7, held at 3× | **NOT MEASURED** | The user accepts the look of the bubbles. No frame times were taken, and D-124's lift, turn and zoom run is still owed |
| MAN-P8.7, draw calls | **NOT MEASURED** | Nothing prints them during a feed (QA-P8-16) |
| MAN-P8.8 | **RECORDED** | `capture_ms` 452.9, the first ever, with a shader compile and a 433 ms frame. Then 44.9, 66.9 and 48.3 (log). The next launch opened Share from the reminder, about 1 s after its start, and held one frame for 449.6 ms with 0 shader misses (log). So compiles may not be the whole cause |
| MAN-P8.9 | **NOT RUN** as written | "main thread waited 14.0 ms" was recorded, but on the normal feed above ("crumb 0.00", log), not on a crumb. 14.0 ms is longer than one refresh at 120 (8.3 ms). The `[feed]` line had closed about 30 ms earlier, so it can't show whether the wait cost a frame. The Mac read 0.0 ms (Mac estimate) |
| MAN-P8.10 | **NOT RUN** | |
| MAN-P8.11, P8.15 | **NOT SEEN** | The jar never ran over. The nearest it got was a peak rise of 1.131 with 0 g over, and that jar runs over at 1.171. So it held about 663 g (776.5 / 1.171), not a jar filled to the brim. Passed on the Mac only |
| MAN-P8.12 | **NOT RUN** | |
| MAN-P8.13 | **NOT RUN** | It needs a moldy fixture build |
| MAN-P8.14 | **NOT TESTED** | The user skipped it |
| First launch, PERF-05 | **Accepted exception** | 3,659.7 ms on 22f75b7 with an empty shader cache, against 8,609.3 ms on 90abb80 (§7) |
| First Share on an empty cache, with the baked shaders | **NOT CHECKED** | The game left the screen 2 s after the jar appeared |

### Still open on the phone

Everything Phase 8 still owes on the iPhone 13 Pro, as of 2026-12-26. Install with `tools/build/export_ios_device.sh --run`. Start later launches with `--launch-only`. Launch flags go in `LAUNCH_ARGS="--verbose -- <flags>"`. The dev panel opens with three fingers held for 1 s. Read the three rules under "The iPhone session, in order" first.

| # | Row | Do | Passes when |
|---|---|---|---|
| 1 | P8.5, EC-91 | Before any share, with a fixture that has an attention event waiting: launch with `--share-nudge-in=120`, go Home, force-quit, tap the notification | The attention sheet opens, and no share preview |
| 2 | P8.2, P8.4 | Share and look at the iOS sheet. Copy. Share again, then Cancel | The sheet shows the picture alone, with no caption and no link. "Done." after Copy, back on the preview after Cancel. Only Copy counts as a share |
| 3 | EC-89 | Save Image with the photo permission refused | No crash, and the share isn't counted |
| 4 | P8.14 | Dev panel, "Send test notification", close the panel, stay in the game for 15 s | The banner and sound arrive over the game, nothing opens, 0 script errors |
| 5 | P8.6, EC-88 | iOS text size at L, XL and XXXL, then the largest accessibility size, then the Control Center slider. Return to the game each time | 100%, 125%, 150%, then 150% with nothing clipped. No restart. The long-press popup is at 200% |
| 6 | P8.7, D-124 | Launch with `--max-fps=120`. Lift the jar, pinch to 3×, turn it for 60 s, put it back | At least 99% of frames in one refresh, none over 25 ms, and the jar goes back facing front. Needs T2's log line (QA-P8-16). Without it, record F3's p50 and p95, which isn't a pass |
| 7 | P8.9, QA-P6-57 | A crumb feed away from the counter: keep about 50 g, add 100 g of flour, no water | The "main thread waited" number is recorded. The commit frame is under 130.0 ms, with 50 ms as the goal |
| 8 | P8.11, P8.15 | Pour until the pours stop (776.5 g), close the lid, read the result card. Then the dev panel's 60x until it runs over, then 1x. Go Home and back, then change the place and back. Later, a usual 1:1:1 feed | The card says "It may rise over the top." The run flows in as it happens, and afterward it is just there. Never pink, orange, red or fuzzy. The usual feed's card has no such line |
| 9 | P8.12 | The same jar at about 1 h, then at 12 h or more after the feed, from prepared saves | Wet and glossy, then dry and matte, always the paste's own color |
| 10 | P8.10 | Start a new starter, name it, Share. In the same run as row 8, the game writes to the time-travel sandbox, so the real starter stays (read from the code, not tried). Back up first all the same | "Keep {name}" is the safe choice. Day 1, at its peak, on the counter, and the new card never shows the old picture |
| 11 | P8.13 | With a moldy fixture filled above 142 mm: "Show me", then try the lid and Feed | The lid lifts straight up, the mold shows, the lid does nothing when touched, and Feed stays locked |
| 12 | P8.1 | Read the boot line, once T1 adds it (QA-P8-16) | `supported` is true, and the text size category isn't empty |
| 13 | P8.8 | The first Share on an empty shader cache. Use a second bundle id, or a full backup and the user's yes (D-138) | 0 shader misses. Record `capture_ms` and the longest frame |
| 14 | AC-35.2 | Stopwatch from tapping the icon to the jar, 3 cold launches, not the first after an install | The middle one is 2 s or less |

Phase 7's own leftovers are in `roadmap.md` (Phase 7, wave 2): EC-72, EC-74, home after a relaunch on a crumb, the stir's feel and the "Do it for me" time. This session has no results for them.

### The iPhone session, in order (for the user)

One sitting, about 45 minutes, on the build of the final wave 3 merge. Every number is "iPhone 13 Pro (device)". The Mac reads the log lines. This list ran in part on 2026-12-26, and the next sitting uses "Still open on the phone" above.

**Three rules for the next sitting (D-136, D-138):**
1. **Don't launch with `--time-scale`.** That launch uses its own save folder (`saves_time_travel`), which is empty unless something put a save there, so it shows a new game. Use the dev panel's 60x, which copies the current starter into that folder first, or put a prepared save there before the launch. The next plain launch is the real game again.
2. **Steps that wait for the simulation start seconds before the event,** from a prepared save. Nobody should watch a jar wait.
3. **Never use `devicectl`'s `--remove-existing-content`.** It empties the app's whole data container, the real save included, not just the folder you name.

| # | Row | You do | We look for |
|---|---|---|---|
| 1 | MAN-P8.5 | Before any share: turn the reminder row off and on, allow notifications, then on the Mac `LAUNCH_ARGS="--verbose -- --share-nudge-in=120" tools/build/export_ios_device.sh --launch-only`. Go Home, force-quit, wait 2 min, tap the notification | The game cold-starts and the share preview opens once the main screen is calm |
| 2 | MAN-P8.3, P8.4 | Share, then Save Image (the first time on this install), then Copy, then Cancel | iOS asks with our photo line, the picture is in Photos, "Done." after Save Image and Copy |
| 3 | MAN-P8.14 | With the game open, the dev panel's "Send test notification" | The banner and sound arrive over the game, and nothing else happens |
| 4 | MAN-P8.8 | Share twice more | Two `[share] capture_ms` lines, each under 5,000 ms, so "couldn't make the picture" never shows; over 600 ms the ring showed. The line ends "(device)" on the phone since QA-P8-13's fix, and "(Mac estimate)" there would be a bug |
| 5 | MAN-P8.5 | Go Home once more, with no debug flag (a plain `--launch-only`) | The `[timing] share nudge plan (background, fires at <time>, <variant>)` line, or "not run" or "none" with a reason from MAN-P8.5's list |
| 6 | MAN-P8.7 | A free feed with water and flour pours | The pours stream, and the `[feed]` line: 99% or more of frames in one refresh at 120, no frame over 25 ms besides the commit frame |
| 7 | MAN-P8.11, P8.15 | Feed 1:1:1 to the brim (pour until the pours stop, 776.5 g: a jar with less in it needs more rise before it runs over), lid on. Then the dev panel's "60x", and watch the jar until it runs over (about a minute), then "1x". Then Home and back | The result card says "It may rise over the top." The run flows in as it happens, and after Home and back it is just there |
| 8 | MAN-P8.7 | Launch with `LAUNCH_ARGS="--verbose -- --max-fps=120"` (without it the held jar runs at 60, D-124). Double tap to hold the jar, pinch to 3× | Bubbles at the glass up close, and the same 120 fps bars, once a log line can show them (QA-P8-16) |
| 9 | MAN-P8.7 | While holding, drag all the way around, twice | The jar turns a full 360° with no stop, and a double tap puts it back facing front |
| 10 | MAN-P8.6, EC-88 | iOS Settings, Display, Text Size: the largest accessibility size, then back to the game | The game shows 150% (the cap) with nothing clipped, and the long-press popup is at 200% |

After a session, steps 1 to 10 go in each row's result with the build's commit. The rest of MAN-P8 (P8.0, P8.1, P8.2, P8.9, P8.10, P8.12, P8.13) runs in the same build when there is time, and nothing in the list above waits on them.

## 7. Performance

**Labeling rule:** every reported number says "Mac estimate", "simulator estimate" or "iPhone 13 Pro" (a real device number, D-058). From Phase 4 the user's iPhone 13 Pro numbers replace Mac estimates where both exist (MAN-D7).

**A busy Mac (D-135, 2026-12-23): how `perf_6d_mac.sh` judges a run under load.** T2's interleaved A/B in wave 3 ran the base (49dfc73) and the branch in turns under the same load. Leaving out the one stalled pair, base averaged 97.66% of frames in one refresh and branch 97.45%, both under the 99% bar, often with no other Godot process running (Storage, Spotlight and other agents' Python and node took the CPU). So the Mac's hand gate fails on load, not only on code, and the base fails as often as the branch. The rule since D-135:
- **Watching the load.** Before each windowed run and every 2 s during it, the script samples load1, the other Godot processes, and the CPU of every process outside the run's own tree. WindowServer and kernel_task are left out because they draw the run's window. Each run gets a line, `PERF_6D_LOAD <run>: load1 ... other Godot ... other CPU ... (top <name> N%) ... quiet|BUSY (<reasons>)`, in the summary. Before each run it waits up to `--wait-quiet` (60 s) for no other Godot and the other CPU under the busy line.
- **Busy** means any of these: another Godot process at any sample; the other CPU at 50% or more at any sample (`--busy-cpu`); load1 at the start at or over the Mac's performance core count (4 on the M4, `hw.perflevel0.physicalcpu`).
- **Verdicts.** The bars never change: 99% in one refresh at 120 and up, 12.5 mm per refresh at 120, 25 mm at 60, and every other PERF-6D-mac bar.
  - A PASS of hand or assist is a PASS, quiet or busy. Load only adds misses to an absolute bar.
  - A quiet FAIL is a FAIL.
  - A busy FAIL is still a FAIL when any reason is a code path: caps, cap changes, a lost focus, jar region changes, too few frames, or a cut on the CPU. The gate prints `PERF_6D_FAIL_KIND <mode> load|code` from `Line.load_sensitive_only()`.
  - A busy FAIL on only the frame-time bars (one refresh, prop step) prints `PERF_6D_BUSY_FAIL` and runs again, up to 3 tries in all for hand and assist (`--tries`). Any try that passes makes the mode PASS ("passed on try k of 3"). A quiet try that fails makes it FAIL. When every try failed busy, the mode is **NOISY**: `PERF_6D_RESULT NOISY <mode>: ... Not a PASS` and exit 3, never 0.
  - An A/B mode (stream, close bubbles) with any busy arm after the warm-up is NOISY, pass or fail. It has no retries because it already takes 5 runs. Load in one arm flatters the other, so a busy A/B pass proves nothing: on the fresh clone at 686c3ed, close bubbles' busy arms read GPU p50 off 5.33 and 5.23 ms, on 4.42 and 1.41 ms (noise 3.02 ms against a 0.80 ms bar), and its gate said PASS. The gate's own verdict then prints as `PERF_6D_AB_BUSY <kind>: the A/B said <verdict>, not trusted with a busy arm (D-135)`. The stream mode's on runs also pass PERF-6D's hand bars, judged as hand's runs are. (Changed 2026-12-23 after that run: the first version let a busy A/B pass stand.)
  - `PERF_6D_MACHINE N of M windowed runs on a busy machine` closes the summary.
- **What NOISY means.** No verdict. Rerun on a quiet Mac, or let the iPhone decide (OD-65). A phase exit can't count NOISY as PASS. Any exit report quotes the PERF_6D_LOAD lines with the verdict.
- `tests/perf/test_feed_pace.gd::test_perf_6d_mac_calls_only_frame_time_misses_load_sensitive` checks the classifier and that the script carries the rule and no bar of its own. A dry run with a stand-in Godot (not committed) gave exit 3 for three busy frame-time fails, 0 for two busy fails and a pass, 1 for a busy code fail, and 1 for a quiet frame-time fail. After the A/B change it gave, for close bubbles: busy pass 3, busy fail 3, quiet pass 0; and for stream: quiet with both on runs passing 0, quiet with an on run's code fail 1.

**PERF-03 under load (Phase 4, measured 2026-11-27, M4, Mac estimate):** with about ten other agents' Godot processes running (load average 7 to 14), the first strict gate failed PERF-03 with a median of 262.4 ms (runs 229.9 to 308.7 ms), and a run of `tests/perf/` alone with `--verbose` gave 316.8 ms and failed PERF-04 too (21.6 ms median, min 6.19). The full suite passed both an hour later in the same worktree with no code change. The code didn't regress; the machine was busy. Proposal OD-26.

**Battery and thermal method (Phase 5, no paid developer account).** A free Personal Team build is development-signed, which is all Instruments and `devicectl` need. Xcode 27.2's `xctrace` lists the Power Profiler template and the Thermal State, Activity Monitor, Display, Core Animation FPS and Hitches instruments (checked with `xcrun xctrace list templates` and `list instruments`). The phone must be unplugged for battery numbers, so the recording runs over a Wi-Fi pairing, or else a second, plugged-in run gives the thermal and CPU numbers only (MAN-P5.10). What it yields:
- **Battery:** the % drop over 15 min (1% steps, the whole phone) and Sourdough's share and minutes in Settings, Battery. Coarse but real.
- **Thermal:** the iOS thermal state over time (nominal, fair, serious, critical) from the Thermal State instrument, and a hand check (cool, warm, hot).
- **Power and CPU:** Power Profiler's CPU, GPU and display power impact for the process, and CPU % from Activity Monitor.
- **Throttling:** the F3 frame line's p50 and p95 at minutes 0, 5, 10 and 15. A rising p95 with an unchanged scene means the phone slowed down.
- Not available: milliwatts or a battery temperature. iOS doesn't expose them to a free build, and the plan doesn't need them. If the phone's Settings, Developer menu offers an on-device performance trace, it records the same Power Profiler data with no cable [not checked yet].

The Mac and simulators use **regression gates**: fail on a slowdown of more than 20% against the approved baseline for the same machine and renderer. Absolute phone targets (architecture §11) are checked on a device.

| ID | Metric | Target | Where |
|---|---|---|---|
| PERF-01 | Frame while interacting (60 s scripted orbit) | Device: 60 fps, CPU ≤ 8 ms, GPU ≤ 10 ms (2021 mid-range). Mac and simulator: regression gate. Mac GPU numbers run only with `--rendering-driver vulkan` (MoltenVK). In 4.7.2, `viewport_get_measured_render_time_gpu` returns 0 on Metal, opengl3 and ANGLE. Compatibility uses uncapped frame time as its upper bound. | capture |
| PERF-01b | `PerfLog` on a driver that can't measure GPU time (Metal, Compatibility) | `gpu_ms` is written empty ("not measured"), never 0, and gates skip it. A logged 0 would silently pass every GPU gate. | auto |
| PERF-02 | Idle frame cap | `Engine.max_fps` = 30 after 3 s with no touch and no tween. Back to 60 within 1 frame of `interaction_started`. | auto (scripted, windowed) |
| PERF-03 | 14-day catch-up (20,160 steps), synchronous, the full rule registry | **Fastest of 7 runs ≤ 250 ms** (OD-26, director 2026-11-27; it was the median of 5), Mac estimate (D-051). The median and spread are printed. `tests/perf/test_perf_catch_up.gd` prints every run. Measured 2026-11-27 (M4, other agents' Godot processes running, load average about 4): medians 227.0 to 241.5 ms over 7 gate runs, single runs 225.9 to 394.2 ms. Headroom 8.5 to 23 ms (3 to 9%). The median absorbs a single slow run; heavier load could still turn it red. Report the spread rather than raising the budget. The app runs long catch-ups on a worker thread (D-050), so this is the budget, not a frame hitch. | auto (timed) |
| PERF-04 | Save | ≤ 128 KB, write < 10 ms (Mac estimate). `tests/perf/test_perf_save.gd` pads a real save to the budget and times `SaveStore.save()`, gated on the **fastest of 7** (OD-26), in a fresh process. Measured 2026-11-27 (M4): median 5.51 ms for 130,628 bytes. | auto (timed) |
| PERF-05 | Launch to first jar frame | Device ≤ 2 s. Mac recorded as an estimate.<br>**Exception (the user, 2026-12-26, D-138):** the first open after an install, or after an update that changes shaders, may take about 3.7 s on the iPhone 13 Pro. 2 s stays the target for every other launch.<br>**iPhone 13 Pro (device), 2026-12-26,** from the `[timing] first jar frame` line, which counts from engine start and not from the icon tap (AC-35.2):<br>- 90abb80, first launch after the install: 8,609.3 ms, with 11 shader misses and 48 runtime compiles (QA-P8-15)<br>- 90abb80, later launches: 932.7, 986.4, 969.9 (a new game) and 883.4 ms<br>- 22f75b7, one launch with an empty cache: 3,659.7 ms, 0 misses, 0 compiles, so within the exception<br>Not measured: a later launch on 22f75b7 | capture |
| PERF-06 | Scene | ≤ 16k triangles, < 10 jar draw surfaces, < 30 draw calls | capture |
| PERF-07 | Hitches after warm-up: first open of each sheet, each state change | No frame over 50 ms (Mac estimate) | capture |
| PERF-08 | Battery and heat: 15 min, idle, play, idle (AC-34) | Device only. Thermal state never serious; p95 at minute 15 within 10% of minute 0; drop ≤ 3% (OD-52 proposal). | manual (MAN-P5.10) |
| PERF-09 | Opaque full-screen UI (journal) | `World` hidden, so 3D draw calls are 0 | capture |
| PERF-10 | Project settings | `keep_screen_on` = `false`, `scaling_3d_scale` = 0.75, MSAA 2x (ADR-011). A LINT check on `project.godot`, so a perf regression from a setting change shows up as a diff. | auto |
| PERF-6B-mac | Held at 3×, turning (architecture §15.9), on the Mac | `tools/qa/perf_6b_mac.sh` runs `tests/perf/held_capture.tscn` windowed (Metal, Forward Mobile, the 17e's 390 × 844 pt at the screen scale), boots the real `main.tscn` with the `at_peak` fixture, waits out the launch cover, lifts through `jar_hold_requested(true)`, steps Closer until `jar_hold_zoom_changed` says it can't zoom in, then turns with `turn_right` nudges and a scripted one-finger drag for 60 s. It writes the PerfLog CSV columns below to `--perf-log=<csv>` (`gpu_ms` empty on Metal, PERF-01b) and prints p50, p95, p99 and max frame, frames over 16.7 and 20 ms, the worst 2 s window, draw calls and primitives at 1× and at 3×. Labeled "Mac estimate". It gates regressions only: 3× must stay within 20% of 1× held on the same run, draw calls must not rise (no new 3D draw calls), and primitives stay under 16k. A parse test keeps the driver building in the gate. **Measured 2026-12-06 (M4, Mac estimate, 10ed452): PASS.** At 1× the p50, p95 and max frame were 8.34, 9.24 and 9.99 ms. At 3× they were 8.13, 9.25 and 9.87 ms. No frame went over 16.7 ms. Draw calls went from 8 to 7 and primitives from 13,120 to 10,048. The run before it, on 843cb73, also passed, but with stalls that didn't come back (§3C.9). | capture, QA |
| PERF-6B | Held at 3×, turning, on the iPhone 13 Pro | 60 fps: max frame 16.7 ms over 2 s, at most 1 frame over 20 ms, at `scaling_3d_scale` 0.75. Held idle 30 fps after 3 s. If it misses, the first fallback is Tier A glass past 2× zoom (T2, art signs off), not a lower 3D scale. Labeled "iPhone 13 Pro (device)". | manual (MAN-P6B.4) |
| PERF-6C | **Superseded by PERF-6D (6D, ADR-020).** A whole hand feed on the iPhone 13 Pro (architecture §16.7, D-112, D-114) | The p95 frame time is 34 ms or less from the props coming in to the lid going on, which holds D-112's 30 fps cap. No frame passes 50 ms after the props are in; the entry itself may have one hitch. A max of 33.3 ms is not the bar: 6B's idle on this phone already had a longest frame of 33.9 ms at the 30 fps cap (director, 2026-12-17). The feed set stays under 16k triangles with each cover (AC-42.19). The Mac's 16,722 primitives at mid-stir, with the glass's two passes (D-114), are context only. Labeled "iPhone 13 Pro (device)". | manual (MAN-P6C.9) |
| PERF-6D | A whole free feed on the iPhone 13 Pro (device), at the feed's cap (architecture §17.7, §17.10; ADR-020; D-116; D-124) | From t2-smooth's `[feed]` DeviceProbe line, with QA-P6-35's changes. **The bars follow the screen (D-124).** On a screen that reports at least 120 Hz the feed runs at that rate (120 on the 13 Pro), and points 1 and 4 use the 120 bars: at least 99% of the feed's frames take one refresh (the line's `refreshes 1xN` share at its cap, 8.33 ms on the 13 Pro), and no prop step passes 12.5 mm (the same 1.5 m/s). On a screen under 120 Hz the cap is 60 and the 60 bars below stand. Points 2, 3, 5, 6 and 7 hold on every screen.<br>1. At 60: after the entry, every frame takes at most one 60 Hz period (2 refreshes on a 120 Hz screen held to 60 by `--max-fps=60`, 1 on a 60 Hz screen). A one-refresh slip (3 refreshes, 25 ms) is allowed as a rare exception, and no frame passes 33.4 ms, so the `[feed]` line's "over 33.4 ms 0" is the pass (director, 2026-12-19). The first bar, p95 at most 16.9 ms, doesn't fit a 120 Hz screen capped at 60: on the device every frame took exactly 2 refreshes, and timing jitter alone put the p95 at 17.1 to 17.3 ms.<br>2. 0 cap changes from the Feed tap to the props leaving: `Engine.max_fps` stays the feed's cap (D-124: 120 on the 13 Pro, 60 under 120 Hz, a debug `--max-fps` wins), through every touch on the counter (EC-73, QA-P6-56).<br>3. No frame over 33.4 ms between the props' entry and the lid going on (two refreshes at 60; the entry's first draw counts, so D-116's launch-time build of the props, the label and the stream must hold it).<br>4. At 60: no prop step over 25 mm between two frames (1.5 m/s, `HandFeedView.PROP_STEP_MAX_MM`; 12.5 mm at 120), for **every** prop: the four bags, the jug and the spoon. The bags' arcs peak at about 21 mm (ux §25.11).<br>5. The commit frame is measured on its own. It is the first frame drawn after the lid goes on: `Session.preview_feed()` and `Session.apply()`, and on a staged feed also the cut back to the jar's place (QA-P6-57 lists it from the code). The deferred save runs on the next frame and the result card's comparison 0.6 s later, so neither is in it (corrected 2026-12-22; this point used to name both). Its bar is the first device number plus 20%, an S3 if it is over 50 ms. The first device number is 108.3 ms, a staged crumb on build 87963b3, so that case's bar is 130.0 ms, and the 50 ms rule makes it QA-P6-57 (S3). A normal feed at the counter has no device number yet (OD-68, accepted in D-126, with this point's wording). The Mac shows 38.4 to 66 ms for a feed at the counter (Mac estimates: t2-smooth, the PERF-6D-mac row, and 38.4 ms on 2564509).<br>6. The jar region changes 0 times between the end of the entry and the start of the exit.<br>7. A crumb (D-118): a feed that ends on a crumb (50 g kept, 100 g flour, no water, so `crumb` is above 0.35 and the lumps' hashing is on) holds point 1 in its `[feed]` line at its cap (the 120 bars on the 13 Pro once D-124 is built: the crumb, the costliest look, was measured only at 60), and after a relaunch the `[render] main` line at home reads a measured rate at its cap. If it misses, the fine lump layer on the side goes first (D-118), and QA reruns.<br>The 120 bars are QA's reading of architecture §17.7 point 4 ("nearly every frame holds one refresh"), measured with `--max-fps=120` before D-124 and adopted by it (OD-65). ux §25.12 still names PERF-6C's bar; PERF-6D replaces it.<br>**What still has to run on the device (moved to Phase 7 by the user's call, D-125):** on D-124's own build, a normal feed with taps on the counter's buttons and a drag (MAN-P6D.9 step 5's first half, QA-P6-56's path, EC-73) and home reading cap 30 after it; a jar turn as the props leave (EC-74); one feed with Low Power Mode on (step 6, EC-72); home after a relaunch on a crumb (point 7's second half); and the two feeds that split QA-P6-57. On every staged feed the line must read `begin cut ... on gpu` and `end cut ... on gpu` (QA-P6-57, 8716831): `on cpu` means Metal fell back to the readback, and is a bug. The `tap <ms>` field (QA-P6-58) is read and recorded on every line as a watch item, not a bar: t2-smooth's Mac readings varied from 17.8 to 99.8 ms. The `--max-fps=120` lines further down are the evidence D-124 rests on, not the shipped path, which picks 120 from the screen.<br>**iPhone 13 Pro (device), build 87963b3 (D-124's own build, no flags), 2026-12-22, fed by the user, line saved by the director.** One applied feed, a dry crumb fed away from the counter (about 50 g kept, 100 g flour, no water): MAN-P6D.9 step 5's second half. The line as printed: `[feed] applied #1: 3210 frames in 26.8 s, p50 8.3 p95 8.8 p99 9.1 max 15.8 ms, commit 108.3 ms, staged yes, entry max 12.0 ms, after entry over 17.5 ms 0, over 33.4 ms 0, over 50 ms 0; cap 120 26.8 s (refreshes 1x3207 2x3); cap changes 0; 120 Hz screen; prop step max 11.3 mm (Prop_Flour_Bag_spelt); prop step per refresh max 11.3 mm (Prop_Flour_Bag_spelt); jar region changes 0; render CPU p50 0.32 p95 0.53 max 0.85 ms, GPU n/a, crumb 0.99 liquid 0.00`. Home at launch, before the feed and not on a crumb: `[render] main idle`, UI draw calls 30, cap 30 fps, measured 30.5 fps over 2.0 s (max frame 35.5 ms). 0 "RGB8 not supported" warnings in either log (QA-P6-54). Home after a relaunch on the crumb wasn't measured: the phone locked and the relaunch was refused.<br>Reading at 120 (the line reports a 120 Hz screen, so the 120 bars apply):<br>- Point 1 passes: 3,207 of 3,210 frames took one refresh (99.91%), against 99%.<br>- Point 2 passes: cap 120 for all 26.8 s, 0 cap changes. The feed's own pours and drags are touches, so the cap held through them, but step 5's taps on the hold buttons weren't part of this run.<br>- Point 3 passes on what the line measures: 0 frames over 33.4 ms, entry max 12.0 ms. The Feed tap's own frame isn't recorded (QA-P6-58), and on a staged feed it holds a cut.<br>- Point 4 passes: the largest step is 11.3 mm per frame and per refresh (the spelt bag), against 12.5 mm.<br>- Point 5: the first device number, 108.3 ms, over 50 ms, so QA-P6-57 (S3). Bar for a staged crumb from now on: 130.0 ms.<br>- Point 6 passes: 0 jar region changes.<br>- Point 7, the feed half, passes at 120: crumb 0.99, so the lumps' hashing was on (QA-P6-55), and points 1 and 3 hold. The home half after a relaunch wasn't measured on this build; the last reading is 5278b89's 30.5 fps at its 30 cap.<br>**iPhone 13 Pro (device), build 5278b89, 2026-12-19, fed by the user, lines saved by the director:**<br>- At 60, applied #1: 5,867 frames in 97.8 s, p50 16.7, p95 17.1, p99 17.5, max 19.1 ms; entry max 17.4 ms; over 17.5 ms 67, over 33.4 ms 0; refreshes 1x1 2x5866; cap 60 for 97.8 s, 0 cap changes; prop step max 22.5 mm (the spelt bag); 0 region changes; render CPU p50 0.50, p95 0.70, max 0.91 ms; commit n/a (QA-P6-53).<br>- At 60, applied #2: 1,360 frames, p95 17.3, max 19.8 ms, over 33.4 ms 0, refreshes 1x1 2x1359, prop step max 12.8 mm (the jug), 0 region changes.<br>- At 60, canceled #1: 378 frames, p95 17.1, max 18.2 ms, over 33.4 ms 0, prop step max 18.4 mm, 0 region changes.<br>- A second run at 60, applied: 3,275 frames in 54.6 s, p50 16.7, p95 17.2, p99 17.6, max 23.5 ms; entry max 17.4 ms; over 17.5 ms 44, over 33.4 ms 0; refreshes 1x3 2x3270 3x2, so 2 frames took 3 refreshes (25 ms), the rare one-refresh slip point 1 allows (0.06% of frames); cap 60 for 54.6 s, 0 cap changes; prop step max 22.5 mm (the spelt bag); 0 region changes; render CPU p50 0.53, p95 0.78, max 1.04 ms; commit n/a (QA-P6-53).<br>- Reading at 60: points 1, 3, 4 and 6 pass in all four lines. Point 2 passes in the two lines quoted in full (applied #1 and the second run). Point 5 can't be read: every applied line says "commit n/a" (QA-P6-53). Point 7: see the crumb lines below. Each feed also logs 2 to 6 RGB8 conversion warnings (QA-P6-54).<br>- Point 7, the crumb (MAN-P6D.9 step 4: about 50 g kept, 100 g flour, no water, lid on), at 60: 4,968 frames in 82.8 s, p50 16.7, p95 17.1, p99 17.3, max 21.9 ms; entry max 17.6 ms; over 17.5 ms 18, over 33.4 ms 0; refreshes 1x2 2x4965 3x1 (1 one-refresh slip); cap 60 for 82.8 s, 0 cap changes; prop step max 22.5 mm (the spelt bag); 0 region changes; render CPU p50 0.54, p95 0.77, max 1.29 ms; commit n/a (QA-P6-53). Home after a relaunch: `[render] main idle`, 3D draw calls 8 (shadow 0), UI draw calls 20, objects 8, triangles 12,736, jar surfaces 7, cap 30 fps, measured 30.5 fps over 2.0 s (max frame 35.1 ms). **Point 7 passes:** the crumb feed has 0 frames over 33.4 ms with the cap at 60 throughout, home reads 30.5 fps at its 30 cap, and the user confirmed the look. Asked "Did the dry crumb look lumpy and matte, not glossy, gray or sick?", they answered "Looked right". The lines don't carry the starter's `crumb` value, so the crumb being above 0.35 rests on that answer (QA-P6-55).<br>- At `--max-fps=120`, applied #1: 2,904 frames in 24.3 s, p50 8.3, p95 9.5, p99 11.5, max 16.2 ms; entry max 12.9 ms; over 17.5 ms 0; refreshes 1x2888 2x16, so 99.45% in the 120 Hz bucket; cap 120 for 24.3 s, 0 cap changes; prop step max 11.5 mm (the jug); 0 region changes; render CPU p50 0.33, p95 0.45, max 0.81 ms. Canceled #1: 548 frames, refreshes 1x544 2x4 (99.3%), prop step max 6.7 mm.<br>- Reading at 120: both 120 bars pass (at least 99% in the 120 Hz bucket, no step over 12.5 mm). The user's answer after both runs (MAN-P6D.9 step 3): "Smoother, phone cool". The director decided OD-65 as D-124 (2026-12-19). | manual (MAN-P6D.9). **D-124's own build, 87963b3, 2026-12-22 (iPhone 13 Pro (device)):** at 120, points 1, 2, 4 and 6 pass, point 3 passes on what the line measures (QA-P6-58), and point 7's feed half passes; point 5's first number is 108.3 ms, an S3 (QA-P6-57). With `--max-fps=120` (5278b89): points 1 to 4 and 6 pass on the 120 bars. At 60 (5278b89): points 1 to 4 and 6 pass, and point 7 passes. 6D closed at 120 by the user's call (D-125). Phase 7: the normal feed with touches, EC-74, Low Power Mode, home after a relaunch on a crumb, and QA-P6-57 (routed to t1-core and t2-smooth, D-126) |
| PERF-6D-mac | The same feed on the Mac, windowed, as a regression gate (Mac estimate) | `tools/qa/perf_6d_mac.sh` (753d1b4; `tests/perf/test_feed_pace.gd` checks its parser headless) runs t2-smooth's `feed_pace` scene (`src/view/dev/feed_pace.tscn -- --qa-hand-feed=<point> [--pace=4] [--mode=hand\|assist] [--csv=<file>]`; today it drives 6C's steps from `open_lid`, so T2 ports it to 6D's points and ops in wave 2, QA-P6-35), and the run counts only while the window keeps focus (`Session` treats FOCUS_OUT as the background; the pace tool flags those runs, so QA passes T1's `--ignore-focus-loss`, debug and desktop only, 684cc9b). It gates what the Mac can show honestly: 0 cap changes and only the active cap, no prop step over 25 mm, 0 jar region changes (the trace stops counting at the feed's ending, QA-P6-52, f32a02b), a run that kept focus, and 60 frames or more. The props' triangle and draw counts stay with AC-42.19's own checks. Frame times are printed as Mac estimates and not gated. The run below is the baseline a later run is read against by the 20% rule, by hand, on the same Mac. **Mac estimate, Apple M4, 2026-12-19 on 753d1b4:** hand, 4 s pauses: 2,668 frames in 44.4 s, p50 16.7, p95 18.4, p99 19.1, max 49.1 ms, commit 51.7 ms, cap 60 the whole time, 0 cap changes, prop step 20.8 mm (the spoon), 1 region change (QA-P6-52, before the fix); assist: 895 frames in 14.9 s, p95 18.4 ms, the same caps, step and region count. `PERF_6D_RESULT PASS all modes (Mac estimate)`. **On t2's f32a02b:** hand: 2,673 frames in 44.5 s, p50 16.7, p95 18.4, p99 19.3, max 50.6 ms (one frame over 50 ms), commit 54.0 ms, cap 60 the whole time, 0 cap changes, prop step 20.8 mm, 0 region changes; assist: 894 frames in 14.9 s, p95 18.5 ms, 0 region changes. `PERF_6D_RESULT PASS all modes (Mac estimate)`.<br>**D-124 (2026-12-19, QA's `qa-6d-d124` on f762797):** the gate reads each cap's refresh buckets and judges the run at the cap the Session chose (`feed fps N` on the `FEED_PACE done` line once T2 prints it, else `active fps N`), with that cap's bars: no prop step over 1.5 m/s (25 mm at 60, 12.5 mm at 120) and, at 120 and up, at least 99% of frames in one refresh. It prints D-124's cap for the line's "Hz screen" beside it. `--max-fps=<n>` reaches the game and the gate. Side branch `qa-6d-d124-t1` (paired with T1's D-124 commit, D-123) makes D-124's cap the one required, so a build that leaves the feed at 60 on a 120 Hz screen fails. This Mac's display reports 120 Hz, so after T1's commit its no-flag run is a 120 run, and the forced-120 numbers below are its baseline. **Mac estimate, Apple M4, f762797 plus QA's changes:**<br>- No flag (60, before T1's commit): hand 2,666 frames in 44.4 s, p50 16.7, p95 18.2, p99 19.0, max 45.8 ms, commit 51.6 ms, 99.55% in 2 refreshes, prop step 20.8 mm (the spoon), 0 region changes; assist 896 frames, p95 18.2, max 38.8 ms, 99.00% in 2 refreshes, 20.8 mm. PASS.<br>- `--max-fps=120`: hand 5,324 frames in 44.4 s, p50 8.3, p95 9.8, p99 11.0, max 40.0 ms, commit 45.1 ms, 99.89% in one refresh, prop step 10.4 mm (the spoon), 0 cap changes, 0 region changes; assist 1,778 frames in 14.8 s, p95 9.8, max 36.7 ms, commit 44.1 ms, 99.83% in one refresh, 11.4 mm. PASS. The largest steps fell on one-refresh frames, at about 1.3 m/s (the spoon); no slipped frame came during fast motion (from the run's CSV).<br>- An earlier forced-120 run passed too (hand 99.96%, 10.4 mm), but its assist had one 1,002 ms frame with an 8.3 ms process delta: the window drew nothing for a second while the game kept running (likely covered by another window, not checked; Mac only). One stalled frame left 99.89% in one refresh, so the bar held.<br>**T1's D-124 and OD-67 (2026-12-21, branch `qa-6d-d124-od67` on t2-smooth's 5c025cc, no flags):** the gate now takes the cap from the Session's `feed fps N` and checks it against D-124's rule (capped at 120, as T1's `feed_fps_for()`); it judges the prop step per refresh when the line has t2-smooth's field and per frame when it doesn't, and prints a note for a slipped frame (OD-67). **Mac estimate, Apple M4:** hand 5,306 frames in 44.4 s, p50 8.3, p95 8.8, p99 9.2, max 28.0 ms, commit 17.3 ms, staged no, cap 120 the whole time (`feed fps 120`), 0 cap changes, refreshes 1x5281 2x24 3x1 (99.53% in one), prop step 10.4 mm per frame and per refresh (the spoon), 0 region changes; assist 1,772 frames in 14.8 s, p95 8.6, max 32.8 ms, commit 17.8 ms, 99.38% in one refresh, 10.4 mm. `PERF_6D_RESULT PASS all modes (Mac estimate)`. The first no-flag run at 120 on this Mac, so D-124's window holds through a paced feed with no forced cap.<br>**D-135 (2026-12-23):** the Mac hand gate is load-sensitive, so each run logs its load and a busy run is judged by §7's "A busy Mac" rule: best of 3 for a busy fail of only the frame-time bars, and NOISY (exit 3, never a PASS) when all 3 fail busy. The bars are unchanged. | auto (windowed, `tools/qa/perf_6d_mac.sh`) |
| PERF-P8-STREAM-mac | **Phase 8 (architecture §18.9).** A feed's pour stream, on vs. off, on the Mac (Mac estimate) | `tools/qa/perf_6d_mac.sh --modes=stream`: feed_pace's hand feed through `tests/perf/perf_switch.tscn` with T2's `QualityTier.dbg_streams_off`, on Vulkan with Forward Mobile (QA-P8-2), the 17e's 390 × 844 pt at 2 px per pt, a warm-up run and then off, on, off, on. Over the frames with a stream (FeedFrameTrace's `stream` column): GPU p50 +0.5 ms or less and CPU p50 +0.2 ms or less (medians of the per-run p50s), and every on run passes PERF-6D-mac's hand gate. Over the bar within the runs' spread is INCONCLUSIVE. Until the switch and the column land (T2, wave 2) it prints `PERF_6D_RESULT NOT AVAILABLE YET stream` and exits 3. `tests/perf/test_perf_ab.gd` checks the comparator on made-up tables |
| PERF-P8-BUBBLES-mac | **Phase 8.** The held jar at 3×, close-up bubbles on vs. off (Mac estimate) | `--modes=close_bubbles`: `held_capture.tscn` with `dbg_close_bubbles_off`, 20 s a run, same runs and renderer. Over `held_3x` frames: GPU p50 +0.8 ms or less, and the largest `draw_calls` with the layer on is no more than with it off |
| PERF-P8-STREAM | A free feed with streams on the iPhone 13 Pro (device) | PERF-6D's bars hold: at least 99% of frames in one refresh (8.33 ms) at 120, no frame over 25 ms besides the commit frame. The switch's difference is read on the F3 overlay (MAN-P8.7).<br>**PASS, 90abb80, 2026-12-26 (iPhone 13 Pro (device)),** one hand feed with water and flour, staged, not a crumb:<br>- 6,823 frames in 57.1 s, 99.46% in one refresh at 120, 0 cap changes<br>- longest frame 17.8 ms, commit frame 21.0 ms, largest prop step 12.2 mm (the bar is 12.5)<br>- 15 runtime shader compiles in the feed's first 14 s, with no long frame. a9ec0af bakes shaders since, and no feed has run on that build<br>- Outside those numbers: the Feed tap's own frame took 74.5 ms, a watch item with no bar (QA-P6-58)<br>- Not read: the switch's difference on F3 |
| PERF-P8-BUBBLES | The held jar at 3× with close-up bubbles on the iPhone 13 Pro (device) | The same bars, plus D-124's lift, turn and zoom run, which is still owed (MAN-P8.7). Launch with `--max-fps=120`. **NOT MEASURED, not a pass (2026-12-26):** the user accepts the look, but no frame times were taken at 3×. The Mac's run was NOISY, so this row has no verdict on either machine |
| PERF-P8-DRAWS | The heaviest feed's draw calls (device) | At most 9 more than 6D's feed (the flour stream and the 5 `Label3D` words), under 30 in total, from the `[render]` line. If it's tight, the `Label3D` words go first (§18.9). **NOT MEASURED (2026-12-26):** no line prints draw calls during a feed (QA-P8-16) |
| PERF-P8-SHARE | The share capture (device) | Off the gate: one long frame is allowed behind "preparing". `[share] capture_ms` is logged (MAN-P8.8), and 5 s without a picture is the failure path (AC-43.12d). **Recorded on 90abb80, 2026-12-26 (iPhone 13 Pro (device)):** 452.9 ms for the first ever, then 44.9, 66.9 and 48.3. The first Share open of two launches held one frame for 433 and 449.6 ms. Not checked: the first Share on an empty cache with the baked shaders |
| PERF-P8-TURN | The free turn | A transform: nothing new to gate. Covered by D-124's turn run (MAN-P8.7), which is still owed. The turn itself works on the phone: 652° without a stop (2026-12-26) |

**`PerfLog` CSV columns:** `unix_ms`, `scene`, `renderer`, `driver`, `tier`, `frame_ms`, `cpu_ms`, `gpu_ms` (empty when not measured), `draw_calls`, `primitives`. A summary line gives p50, p95, p99 and max. Baselines are kept per machine, renderer, driver and tier.

---

## 8. Accessibility checks

| ID | Check | How |
|---|---|---|
| A11Y-01 | Targets ≥ 44 pt (48 standard), bar slots ≥ 64, no overlap | AC-12.1 |
| A11Y-02 | Body ≥ 16 pt. 100%, 125% and 150% without clipping. | AC-12.2 |
| A11Y-03 | Contrast: text 4.5:1, non-text 3:1, plates over the scene in the worst case | AC-12.3, AC-12.4 |
| A11Y-04 | Status never by color alone | AC-08.1, AC-08.6 |
| A11Y-05 | Reduce motion disables exactly the UX §15 list and keeps the sim-driven starter motion | AC-02.6, AC-12.8 |
| A11Y-06 | Haptics off: 0 calls to `Input.vibrate_handheld` during a full feed flow | auto (spy on T1's haptics hook): AC-21.2 |
| A11Y-07 | Reach: the five actions are in the UX §5 thumb zone on the 17 Pro Max | capture |
| A11Y-08 | Every interactive Control has an `accessibility_name` through `tr()`, ≤ 40 characters | **frozen (D-055):** the existing check stays for existing Controls. No new work for Phase 4 Controls |
| A11Y-09 | VoiceOver and TalkBack: read the status, use the five actions, finish a feed | **dropped (D-055)** |
| A11Y-10 | No flashing above 3 per second (WCAG 2.3.1), including bubble pops and VFX | review |
| A11Y-11 | Gestures are optional: every 3D action (reset, inspect framing) has a button path, and nothing requires a hold or multiple fingers | auto (UX §16) |
| A11Y-12 | Nothing auto-confirms. Cards stay until dismissed when "Keep messages on screen" is on | auto |
| A11Y-13 | An unguided task with a new player: "Check how your starter is doing and feed it", done without help in under 3 min | playtest (Phase 3) |

---

## 9. Device and screen matrix (the iPhone 13 Pro, and 4 iPhone sizes in a Mac window)

### 9.1 The real device

**The real device (Phase 4, D-058).** The user's iPhone 13 Pro, iOS 27.2.1, 390 × 844 pt (the same size as the 17e row below), notch, ProMotion. It runs MAN-D0 to MAN-D7, and its numbers are labeled "iPhone 13 Pro". The safe-area insets (expected top 47, bottom 34) are read from the device in MAN-D1, not assumed.

### 9.2 The iPhone sizes

**Sizes verified (2026-12-03)** from each simulator profile's `capabilities.plist` (Xcode 27.2, `/Library/Developer/CoreSimulator/Profiles/DeviceTypes/`): SE (3rd gen) 750 × 1334 px at @2 = 375 × 667 pt, corner 0; 17e 1170 × 2532 at @3 = 390 × 844, corner 47.33, no Dynamic Island; 17 Pro 1206 × 2622 at @3 = 402 × 874, corner 62, Dynamic Island; 17 Pro Max 1320 × 2868 at @3 = 440 × 956, corner 62, Dynamic Island. The 17e's size is no longer assumed. The safe areas below still come from UX §2, and the profiles don't list them.

**iOS simulators.** They can't render this project (D-044), so they are only for boot and log checks. Verified installed with `xcrun simctl list devicetypes` (Xcode 27.2): iPhone SE (3rd generation), iPhone 17e, 17, 17 Pro and 17 Pro Max. The device-type plists don't contain screen sizes (checked), so the sizes below come from UX §2, and the 17e is marked assumed by UX. Confirm each from the booted simulator in Phase 2 and record it here.

| Device | Points (UX §2) | Why | Runs |
|---|---|---|---|
| iPhone SE (3rd gen) | 375 × 667, home button, safe 20 / 0 | Smallest iOS. UX lists it as supported (OD-14). | AC-12.1, AC-12.2 (150%), AC-12.6, AC-02.5, AC-37 |
| iPhone 17e | 390 × 844 (verified, safe 47 / 34 from UX) | Smallest current iPhone, and the iPhone 13 Pro's size | AC-12.6, AC-37 (by flag since D-109) |
| iPhone 17 Pro | 402 × 874, safe 62 / 34 | Reference size, ProMotion. Not in T3's headless harness (OD-53) | AC-37 (by flag since D-109), capture rows |
| iPhone 17 Pro Max | 440 × 956, safe 62 / 34 | Largest, hardest reach | A11Y-07, MAN-03, AC-12.6, AC-37 |

### 9.3 The Mac window layout matrix (Phase 5, Mac estimate)

**Since D-128 (Phase 8, ced95c3):** the default adds the SE 3 at 150%: the SE 3 and the 17 Pro Max at 100%, and the SE 3 at 150%, so 3 boots and 27 views. `--runs=device:text,...` picks exact pairs (`--runs=iphone_17_pro:1.25`), and `--devices=` or `--texts=` alone crosses with the other's D-109 default. The header line prints `runs:`. D-109's text below is kept as history.

**Since D-109 (2026-12-17, the user's call):** `tools/qa/layout_matrix.sh` defaults to the SE 3 (375 × 667 pt) and the 17 Pro Max (440 × 956 pt) at 100% text: 2 boots, 18 views, about 1 minute after the import. The 17e, the 17 Pro and 125 and 150% still run by hand (`--devices=iphone_se_3,iphone_17e,iphone_17_pro,iphone_17_pro_max --texts=1.0,1.25,1.5`), never as a gate. The rows below are the history that led here.

**6D (wave 2):** the `feed` view opened the feed sheet, which 6D deletes. It becomes the `counter` view: Feed, then the frame after the props' entry ends, checked against AC-42.24 (ux §25.3's rules 2 and 3, the scale's display, the live plate's slots and no region change). The matrix stays on the SE 3 and the 17 Pro Max at 100% (D-109).

**Runs for 6C (QA-P6-27, QA-P6-29), Mac estimate:**

| Tree | Command | Result |
|---|---|---|
| Fresh clone of 42f0b59, cold first boot | `tools/qa/layout_matrix.sh --texts=1.0,1.25,1.5` (the old default devices) | "TAPS: 60 sheet taps, 0 opened nothing, slowest frame in a tap 148 ms (iphone_se_3/t150/feed)". "RESULT: FAIL (108 views, 1 failed, 0 crashed)": `iphone_17e t150 held_coach`, the text size reset by a resume (QA-P6-29) |
| 4 fresh clones of 87f5428, each a cold first boot | `tools/qa/layout_matrix.sh` (the D-109 default) | Each: "TAPS: 10 sheet taps, 0 opened nothing" and "RESULT: PASS (18 views, 0 failed, 0 crashed)", exit 0. The SE's first tap opened the feed sheet in all 4, its longest frame 133 to 144 ms |

`tools/qa/layout_matrix.sh` runs `tests/layout/layout_capture.tscn` once per size in a real window (Metal, Forward Mobile), at 2x when the tallest window fits the screen (it did on the M4: 880 × 1912 px for the Pro Max), else 1x with the jar checks skipped, because the view converts window pixels to pt with the screen scale. It boots the real `main.tscn` with Session and the `at_peak` fixture, sets the safe areas, opens each sheet with a simulated tap on its HUD button, and writes `build/qa/layout/<stamp>-mac-estimate/` (gitignored): a log per size, a PNG per view, a contact sheet per size and text size, and `summary.txt`. About 90 s for all four. The rules are AC-37.2 to AC-37.5.

**Run of 2026-12-03 (16b68a7 plus QA's branch), Mac estimate.** Command: `tools/qa/layout_matrix.sh`. Result: "RESULT: FAIL (48 views, 24 failed, 0 crashed)", exit 1. The main screen passes everywhere:

| Size | Text | Plate (pt) | Bar (pt) | Jar region | ux §2 table | Jar on screen (pt) |
|---|---|---|---|---|---|---|
| SE (3rd gen) | 100% | 28 to 172 | 587 to 659 | 415 pt, 62.2% | 415 | 212.4 to 564.7 |
| SE (3rd gen) | 150% | 28 to 181 | 587 to 659 | 406 pt, 60.9% | 406 | 220.4 to 565.1 |
| 17e | 100% | 55 to 199 | 730 to 802 | 531 pt, 62.9% | 531 | 250.7 to 701.5 |
| 17e | 150% | 55 to 208 | 730 to 802 | 522 pt, 61.8% | 522 | 258.7 to 701.9 |
| 17 Pro | 100% | 70 to 214 | 760 to 832 | 546 pt, 62.5% | not listed | 267.1 to 730.7 |
| 17 Pro | 150% | 70 to 223 | 760 to 832 | 537 pt, 61.4% | not listed | 275.1 to 731.1 |
| 17 Pro Max | 100% | 70 to 214 | 842 to 914 | 628 pt, 65.7% | 628 | 275.5 to 808.6 |
| 17 Pro Max | 150% | 70 to 223 | 842 to 914 | 619 pt, 64.7% | 619 | 283.5 to 809.0 |

Every main view has 7 buttons, the smallest 44 pt, none overlapping or in a safe area. Settings and journal pass on every size and text size. The 24 failing views are the feed, place and inspect sheets (QA-P5-1 to QA-P5-4, §3B.11):

| Sheet | Fails on | What |
|---|---|---|
| Feed | all 8 | Title 1.0 pt wide, so "Feed" breaks one letter a line (QA-P5-1). Schedule tiles 44 pt tall against 58 to 105 pt needed, and "Tomorrow" too wide at 150% on 3 sizes (QA-P5-3). At 100%, the jar leaves the band, for example 17e band 55 to 443, jar −104.8 to 225.0 (QA-P5-2). |
| Place | all 8 | The jar leaves the band, for example 17e 100% band 55 to 549, jar −30.2 to 389.3 (QA-P5-2). SE 100%: the panel is 386 pt wide on 375 (QA-P5-4). |
| Inspect | all 8 | The jar leaves the band, for example SE 100% band 28 to 270, jar −49.9 to 156.0 (QA-P5-2). |

Ruled out as driver artifacts: the same numbers with reduce motion on and off, with a 0.8 s and a 2 s settle, with the text size set or left alone, and with sheets opened by `UiRoot.open_sheet()` instead of a tap.

**Run on T3's df5a16a (2026-12-03, an extract of that commit plus QA's driver), Mac estimate.** `tools/qa/layout_matrix.sh` gave "RESULT: FAIL (48 views, 20 failed, 0 crashed)". All 20 are QA-P5-2 (the jar leaving the band above the feed at 100%, place and inspect). There were 0 title, tile or panel failures, and the feed at 150% passes. Main, settings and journal pass on all 8.

**Driver changes after that run:**
- It frees the game before quitting. The run above logged "4 resources still in use at exit" on 2 of 4 sizes (and on 1 of 4 on 16b68a7). After the change, 3 SE runs logged 0.
- It tags each line with the text size it set, and fails a view whose `UiRoot.text_scale` reads something else. t2-view saw Pro Max lines tagged t100 with a 150% layout after the full feed sheet. A headless tap run on 62498ee didn't reproduce it, so the windowed rerun will show it as a `CHECK FAIL` if it's real.
- It checks ux's tile-row rule (AC-37.7).
- It waits 3.5 s after boot, past the 3 s cap of T3's launch cover (2490310), so no branch measures or shoots the cover.
- It checks that each fit or peek sheet's panel sits at `open_top()` and that the jar band ends exactly at that top (QA-P5-6). A band that only meets the 160 pt minimum isn't enough. t2-view's 125% runs passed the jar check inside a stale band.
- `layout_matrix.sh` boots fresh for every device and text size. t2-view found that rows changed with the run order. In one boot, an inspect sheet opened before is shorter (SE peek top 270 on a first open, 386.9 on a later one), and QA-P5-6 only shows when 125% comes first. Every row is now the first open of each sheet from the same fixture. A headless dry run of the new script on T3's 62498ee (`GODOT` set to a `--headless` wrapper, so control and band checks only) gave "RESULT: FAIL (72 views, 3 failed, 0 crashed)". All 3 are QA-P5-6.
- Run headless (`--headless`), it skips screenshots and the jar checks. That makes it a quick smoke run of the control checks, never a layout result.

**6B views (AC-41.9).** Two more views per case, opened through the Bus as the game does, so no debug hook is needed (agreed with t3-ui):
- `held`: from the idle main screen, `jar_hold_requested(true)`, then wait for `jar_hold_changed(&"held")`. Checks: the action bar's own plate (`Hud.action_bar`) stays, 72 pt tall, bottom at H − (safe bottom + 8), gutters 16, and the hold bar (`Hud.hold_bar`) shows on it (ux §23.4); the five actions (`Hud.action_slots`) are not drawn (hidden, or alpha 0 mid-fade); the 5 hold buttons are each at least 44 × 44 pt and inside the plate; each label fits its button at the case's text size, with the 100% rows held to ux's measured widths at 16 pt on the SE ("Put back" 64 in 83, "Farther" 53, "Closer" 47, "Turn" 32 in 63); the top plate is tucked (`Hud.is_tucked()`); `UiRoot.hold_region()` runs from safe top + 8 to the plate's top, and the held jar's projected rect sits inside it.
- `lid_off`: from the idle main screen, `lid_requested(true)`, then wait for `lid_changed(&"off", ...)`. Checks: the "Put lid on" pill (`Hud.lid_pill`) is 44 pt tall at 100% text and at least 44 at 125 and 150% (it grows to fit its 21 and 26 pt label), at least 44 pt wide, 12 pt above the bar (±1 pt), its right edge on the 16 pt gutter, on screen, its label not cut, and clear of the resting lid's hit rect and every bar button. The action bar's checks (AC-37.2) still hold.
- `held_coach` (the director's ask, 2026-12-06), the last view of each boot: `hold_coach_seen` set to false, then the same lift. Checks: `UiRoot.hold_coach.shown_key` is `HOLD_COACH_HELD`; its mark sits inside the free region (safe top + 8 down to 12 pt above the plate), at most 280 pt wide and inside the 16 pt gutters; it covers no hold bar button; it points at Put back's center within 1 pt; its label is visible, reads the key's text, and shows every line. The LAYOUT line also reports how much of the held jar's height the mark covers (not enforced; ux gives no number).
- The driver starts with `hold_invite_seen` and `hold_coach_seen` set (D-099), so the invite coach (shown after 3 s on an idle main screen) never covers the main view and the held view has no coach. Only `held_coach` clears the held flag, and it sets it again when it closes. The invite's fit is T3's test (`tests/unit/ui/test_phase6b_coaches.gd`) and MAN-P6B.
- The views run last in each boot, so every earlier row is unchanged. A headless run checks the controls only; the jar checks need the windowed run.

**The Mac screen must be unlocked and awake.** A windowed run on a locked Mac stalls. On 2026-12-03 the 17 Pro run sat for 7 min at 0.4% CPU while `ioreg` reported `"IOConsoleLocked" = Yes`, and QA stopped it. So the rerun on T3's 62498ee and T2's 076953d is still to do.

### 9.4 Android

**Android emulator: Android phase (D-054).** Nothing below runs until iOS is done. The 360 × 640 and 411 × 914 headless layout profiles still run in every gate (D-054). Before that phase, the SDK still lacks platform 36, build-tools 36.1.0 and the NDK (OD-10). Verify the profiles against the installed AVDs.

| Profile | Size | Why |
|---|---|---|
| Compact (UX §2) | 360 × 640 dp | Copy limits are computed at this width |
| Medium Phone (AVD) | about 411 × 914 dp | Common |
| A large phone (Pixel Pro XL class) | verify | Reach |

Each Android profile runs with:
- gesture navigation and 3-button navigation, expecting the same 56 dp bar inset on both (UX §2)
- the system font scale at 1.0 and at its maximum (UX §16 says the in-app size is used, so check that nothing breaks)
- the Vulkan (Mobile) and GLES3 (Compatibility fallback) renderers
- SAVE-19 (rename atomicity)

Every number from this matrix is an estimate until a device exists.

---

## 10. Definition of done (Phases 2 to 8)

A feature is done when:

1. Its acceptance rows exist in this plan before the code does.
2. Each `auto` row has a test, merged with the feature.
3. `tests/run.sh` passes: exit 0, `RESULT: n passed, 0 failed`, and n has grown. The output is pasted into the report. No test is called passing without its output.
4. LINT-01 to LINT-11 and LINT-13 pass.
5. New strings have UPPER_SNAKE keys in `en.csv`, or as placeholders in the track's `pending_*.csv` (ADR-014).
6. If the schema changed: the version is bumped, a fixture is frozen in `tests/fixtures/saves/`, and the migration test passes.
7. If it's visual: captures are reviewed against the references by art-director (and ux-designer for UI).
8. No perf regression over 20% on the Mac baseline.
9. Its manual checklist has been run on the Mac, and on the simulator once the export templates exist.
10. No open S0 or S1 bugs against the feature.
11. When a spec number moves, the owner updates the spec first. QA then updates the vector.

**Before any Phase 2 feature work:**
- R-0 to R-9
- `FakeClock`
- `SaveStore` with `fault_point`
- `tests/fixtures/`
- LINT-01 to LINT-11

**Phase 3 features** are also done only when:
- every AC row the feature touches is **covered** or **manual only** in §3.13, and the table is updated in the same commit
- an integration test drives the feature through `Session.apply()` or the lifecycle calls, not only through its own unit
- its MAN-S item has been run on the Mac (Mobile and Compatibility) and, for anything touch or save related, on the Android emulator

**Phase 3 exit:**
- Every row in §3.13 is covered or manual only, or has a written waiver from the director.
- `tests/run.sh --strict` is green on a fresh clone.
- The user has run MAN-S0 to MAN-S5 on the Mac and the Android emulator (D-046).

**Phase 4 features** are also done only when:
- every AC-13 to AC-27 row the feature touches is covered or manual only in §3A.15, updated in the same commit
- its tests land in the same commit as the code they test, so `tests/run.sh --strict` never sees a skip
- anything on the device (feel, haptics, sound, frame time, battery, the notification) has its MAN-D item run on the iPhone 13 Pro, with the numbers labeled
- no new Android-only work (D-054) and no new screen-reader work (D-055)

**Phase 4 exit (D-059):**
- Every row in §3A is covered or manual only, or has a written waiver from the director. The 4 carried rows (§3A.14) too.
- `tests/run.sh --strict` is green on a fresh clone, with the R-0 import note quoted if a retry happened.
- The build runs on the iPhone 13 Pro, and the user has run MAN-D0 to MAN-D7.

**Phase 5 features** are also done only when:
- every AC-28 to AC-37 row the feature touches is covered or manual in §3B.12, updated in the same commit
- a screen change passes `tools/qa/layout_matrix.sh` on all 4 sizes at 100% and 150% (AC-37), or the failing rows are named in the report
- anything that reads files at runtime ships them: `tools/qa/check_export_licenses.py` passes for license texts (AC-29.3), and any other non-resource file is checked in an `--export-pack` the same way
- a new dev flag (like `--qa-save-loop`) is parsed by `DevFlags` (empty in release builds, LINT-10), and any entry point that can run without the flag starts with an `OS.is_debug_build()` guard that LINT-10 checks
- device steps go into MAN-P5 with what to look for and what to send back

**Phase 5 exit (D-072):**
- Every row in §3B is covered or manual, or has a written waiver from the director.
- `tests/run.sh --strict` is green on a fresh clone, with the R-0 import note quoted if a retry happened.
- The user has run MAN-P5.0 to MAN-P5.11 on the iPhone 13 Pro, and every number is labeled "iPhone 13 Pro (device)".
- No open S0 or S1 bug, and every S2 is fixed or waived in writing.

**Phase 6 features** are also done only when:
- every AC-38 to AC-42 row the feature touches is covered or manual in §3C.8, updated in the same commit
- a screen change passes `tools/qa/layout_matrix.sh` with its default, the SE 3 and the 17 Pro Max at 100% (D-109), with the info line's rung logged, or the report names the failing rows. The other sizes and text sizes run by flag, never as a gate
- a copy change passes `layout/hint_one_line` (D-092) and LINT-14 (D-087)
- a sim-facing change keeps `sim.py vectors` and golden-fresh green, and a new number comes with the scientist's vector
- a gesture has a scripted input path (`Input.parse_input_event()`), a button alternative, and a readable state on the view (held, lid)
- a hand-feed point has a `--qa-hand-feed=<point>` stop and a kill test (AC-42.2; 6C called them steps)

**6A exit (roadmap):**
- Every AC-38 to AC-40 row is covered or manual, or has a written waiver from the director.
- `tests/run.sh --strict` is green on a fresh clone, with the R-0 import note quoted if a retry happened.
- The layout matrix passes all 12 cases (Mac estimate).
- The user has seen the line on the iPhone 13 Pro (MAN-P6A).

**6C exit (D-107, D-109):**
- Every AC-42 row is covered or manual in §3C.8, or has a written waiver from the director.
- `tests/run.sh --strict` is green on a fresh clone, with the R-0 import note quoted if a retry happened, including the kill tests HF-07b and HF-07c.
- The layout matrix's default (the SE 3 and the 17 Pro Max at 100%) passes on a fresh clone, hand-feed step views included (Mac estimate).
- The user has fed by hand on the iPhone 13 Pro (MAN-P6C, §6), and PERF-6C's device numbers are labeled "iPhone 13 Pro (device)".


**6D exit (D-115, D-116):**
- Every AC-42 row is covered or manual, every HF id in §3C.10 has its test, and the retired rows (AC-24.1 to 24.5, AC-39, AC-40, AC-42.1, 42.7, 42.11 to 42.13) have no test left in the gate. Any gap has a written waiver from the director.
- `tests/run.sh --strict` is green on a fresh clone of the wave 3 merge, 0 skipped, with the R-0 import note quoted if a retry happened. That includes DIFF-01 at 31 traces and 4,619 rows, the golden-fresh lint, `sim.py vectors` (V1 to V37), HF-07b and HF-07c at every point, and `lint/free_feed_vs_sim`.
- `grep` finds no `FeedDraft`, `FeedBounds`, `FeedAmounts`, `feed_sheet` or `feed_target` left in `src/` or `tests/` (the `_GRAMS` journal keys stay, D-116).
- The layout matrix's default (the SE 3 and the 17 Pro Max at 100%) passes on a fresh clone with the `counter` view (AC-42.24, Mac estimate).
- PERF-6D-mac passes at the feed's cap (Mac estimate; on this Mac's 120 Hz screen that is 120 with D-124 built, with the 120 bars and OD-67's per-refresh step). PERF-6D's device lines are recorded and labeled "iPhone 13 Pro (device)". OD-65 is decided (D-124, done), and D-124's own build holds one 120 cap through a whole feed with touches and through the crumb feed, with the 120 bars (MAN-P6D.9 steps 5 and 6).
- The user has fed freely on the iPhone 13 Pro (MAN-P6D, §6).
- **Closed by the user's call, 2026-12-22 (D-125): 6D ships at 120.** Met on D-124's own build (87963b3, iPhone 13 Pro (device)): one 120 cap through the crumb feed with the 120 bars. Not met, and carried into Phase 7 instead of blocking the exit: the normal feed with touches (MAN-P6D.9 step 5's first half), EC-74's turn, Low Power Mode (step 6), home after a relaunch on a crumb, and QA-P6-57 (the 108.3 ms commit frame, S3).
### Phase 8 exit (D-128, roadmap Phase 8 "Done when")

On the Mac, on a fresh clone of the wave 3 merge:
- `tests/run.sh --strict` is green, 0 skipped, with the R-0 import note quoted if a retry happened. It includes LINT-NET, LINT-COLOR and LINT-MASS, `test_palette_contrast.gd`, and the AC-43 to AC-51 rows marked auto.
- `python3 -I tools/sim-reference/sim.py vectors` ends "0 failed" with V38 and V39, and `sim.py trace` plus `diff -rq` matches `tests/golden/reference_traces` (AC-46.6).
- `tools/qa/layout_matrix.sh` (the SE 3 and the 17 Pro Max at 100%, the SE 3 at 150%) gives "RESULT: PASS" and a TAPS line with 0 that opened nothing.
- `tools/qa/perf_6d_mac.sh --modes=all` gives `PERF_6D_RESULT PASS all modes (Mac estimate)`: hand, assist, stream and close_bubbles. NOT AVAILABLE or INCONCLUSIVE isn't a pass (exit 3).
- `tools/build/build_sourdough_ios.sh --check` passes: the committed SourdoughIOS libraries are byte-identical to a build of `native/ios/`, with no network API name in them (P8-Q2).
- `python3 -I tools/qa/release_flags_check.py` ends "RELEASE_FLAGS_RESULT: PASS" with every dev flag, `--share-nudge-in` included (9 on f4be8c7).
- LINT-MASS (in the gate) finds no `JAR_CAPACITY_G` or raw `mass_g` reader, SAVE-22 passes, and `grep` finds no `text_scale` row or `CARD_STAGE_SEASONED` key.

On the iPhone 13 Pro, with the user: MAN-P8.0 to MAN-P8.15 (§6), in the order of §6's "The iPhone session, in order", with the user's OK. **Not met in full as of 2026-12-26,** see the phone half at the end of this section.

**QA's Mac run, 2026-12-23 (Mac estimate), on `qa-p8-w3b`, which merges the base at 30d2f5c:**

| Check | Tree | Result |
|---|---|---|
| `tests/run.sh --strict` | Fresh clone at 686c3ed, and the worktree at 34dd480 | Both "RUN: PASS (godot 1362 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)" and "SHARDS: perf alone, then 4 shards; 1362 passed, 0 failed, 0 skipped in 271 s wall". No import retry |
| `sim.py vectors`, `sim.py trace` and `diff -rq` | Worktree at f6ab545. No file under `src/sim`, `tools/sim-reference` or `tests/golden` changed up to 686c3ed | "Checks: 2058 run, 0 failed"; "wrote 31 traces, 4619 rows", and `diff -rq` printed nothing |
| `layout_matrix.sh` | Fresh clone at 686c3ed | "RESULT: PASS (27 views, 0 failed, 0 crashed) Mac estimate"; "TAPS: 15 sheet taps, 0 opened nothing, slowest frame in a tap 148 ms (iphone_se_3/t100/counter)". The Settings view now opens with the reminder on (T3b's 1a8cd4c), so the reminder time row is captured and checked, at 150% too |
| `perf_6d_mac.sh --modes=all` | Fresh clone at 686c3ed, then the worktree at bfa5b14 with `--wait-quiet=300` | **NOISY, not a PASS.** Both exit 3. The second: "PERF_6D_RESULT NOISY hand, stream, close_bubbles: no trusted verdict on a busy machine (D-135); PASS assist" and "PERF_6D_MACHINE 14 of 14 windowed runs on a busy machine". No other Godot ran. macOS's Storage, corespotlightd, deleted (CacheDelete), contactsd and ANECompilerService took 60% to 495% CPU, with the disk 98% full. Hand's busy tries read 95.2% to 97.6% in one refresh and a prop step up to 18.1 mm, in line with T2's base at 97.66% under the same kind of load. The iPhone decides (OD-65): MAN-P8.7, steps 6 and 8 of the session |
| `crumb_look_check.sh` | Fresh clone at 686c3ed | "CRUMB_LOOK_RESULT PASS (Mac estimate)", PORT worst 0.00 V points over 56 shots |
| `build_sourdough_ios.sh --check` | Worktree at 34dd480 | "identical to the committed one" for the debug and release xcframeworks |
| `release_flags_check.py` | Fresh clone at 686c3ed | "RELEASE_FLAGS_RESULT: PASS (9 flags, 0 failures; Mac, macOS 4.7.2.stable templates)" |
| `export_ios_device.sh --verify` | Fresh clone at 686c3ed | "** BUILD SUCCEEDED **", unsigned, never installed. The PCK is 16,312 KiB |
| Copy and catalog | Worktree at 34dd480 | `check_copy.py` "OK: ...", `build_catalog.py --check` "OK, up to date. src/i18n/en.csv: 877 strings" |
| The greps | Worktree at 34dd480 | No `CARD_STAGE_SEASONED`; no `text_scale_chosen`, `_on_text_scale_chosen` or `TEXT_SCALES`; LINT-MASS green in the gate |

The Mac sweep, with a temporary driver that isn't committed, on the 17 Pro Max at 440x956 and 1x, at 34dd480's code:
- **Share:** the preview is ready at once, and the card shows the name, the stage and date, the Day badge, the jar, the state pill, the tallest rise, the place and temperature, and the wordmark.
- **Offer card:** forced, because on the Mac it can't come due on its own (no plugin). "Not now" stores no reminder and marks the offer seen.
- **Settings:** the reminder toggle, the time row, and the picker from 8:00 AM to 9:30 PM with a check on the chosen time.
- **Start over:** the confirm screen with "Keep Bramble" as the primary, naming, and "Pick for me". After it, Day 1, at its peak, 150 g, and a new card.
- **A brim-full feed:** the plate says "Full to the brim.", and the result card says "It may rise over the top.".
- **The spill at 60x:** 6.2 g over by 10 sim minutes and 84.2 g by 120. The weight chip falls from 777 g to 692 g, and a streak shows down the glass.
- **Held jar:** at 3×, the close-up bubbles and the spill show, "Closer" is disabled, and it turns.

Two findings came from the sweep: QA-P8-13 and QA-P8-14 (§3D.1). Not seen on the Mac:
- the offer card coming due on its own
- any notification path
- the pour streams by eye (at this size the jar's mouth sits behind the counter buttons)
- any device number

**The phone half, 2026-12-26 (iPhone 13 Pro (device), 90abb80, then 22f75b7 for the first launch). Rows and numbers are in §6 and §7:**
- **Passed:** the launch (P8.0), saving the picture (P8.3), the share reminder (P8.5), the feed's frame bars and the free turn (P8.7).
- **Recorded, no bar:** the capture times (P8.8).
- **Accepted by the user:** the look of the streams and the close-up bubbles, and about 3.7 s for the first open after an install (D-138).
- **Still open:** the 14 rows of §6's "Still open on the phone". They include the text sizes, Copy and Cancel, a notification during play, the jar running over, starting over, and every frame time of the held jar.
- **The held jar has no frame verdict anywhere.** The Mac's run was NOISY, D-135 left it to the phone, and the phone didn't measure it.
- The user ended the session. Closing Phase 8 with these rows open is the user's call, as D-125 was for 6D.

---

## 11. Bug severity scale

| Level | Definition | Examples | Policy |
|---|---|---|---|
| S0 Blocker | Data loss, a safety error, a broken pillar, or the game can't run | Save reset or wipe (SAVE-06, SAVE-17). Crash on launch or resume. Mold outside its rules (PROP-04). Copy implying a contaminated starter is safe. Any network call. A secret in the repo. A sim freeze. | Fix first. Blocks the phase merge. |
| S1 Critical | A core loop is broken or tells the player wrong things | Feed, environment, smell or inspect can't complete. The status contradicts the sim. A rewind or double count. Broken event caps. Unreadable main-screen text. | Blocks the phase merge. |
| S2 Major | Real but with a workaround, or on a secondary path | The jar contradicts the status. Noticeable drops in normal use. A §5 edge case broken with a workaround. An a11y failure on a secondary screen. | Fix in the phase, or the director waives it in writing. |
| S3 Minor | Small or rare | A typo, a misalignment, a rare animation glitch | Backlog |
| S4 Cosmetic | Polish | Easing taste, 1 px | Backlog |

**Bug report fields:**
- id, severity, steps, expected, actual
- commit, renderer and tier, and where it ran
- a synthetic save fixture (public repo: never real player data)

---

## 12. Seams the tests use

All of these were accepted by tech-architect. The names are from `architecture.md` §5, §6 and §12 and `data-models.md` §9.

| Seam | Name | Tests |
|---|---|---|
| Clock | `Clock.now_unix()`, `local_utc_offset_s()`. `SystemClock`, `DebugClock` (debug only), and `FakeClock` with `set_now`, `advance`, `set_offset`. | CLK-*, AC-10.4 |
| Clock policy | `src/core/time_policy.gd`, `CLOCK_REANCHOR_GAP_S` = 21600, 300 s monotonic guard | CLK-05, CLK-09, CLK-16, CLK-17 |
| RNG | `sim_rng` only (one draw per feed, stored as `feed_u`). `sim_seed` and `sim_state` are saved as decimal strings and restored with `state` only. Events take no RNG. | PROP-02, PROP-13, SAVE-14, SIM-RNG-01 |
| Derived and view fields | `DerivedState.dormant_cause` (cold wins), `VisualParams.big_bubble`, `PlayerHistory.last_strong_peak_rise` (data-models §2, §5, §7) | AC-08.1, PROP-10, AC-10.11 |
| Files | `SaveStore.new(base_dir)`, `fault_point`, `load_from_path()` | SAVE-* |
| Fixtures | `--fixture=res://tests/fixtures/<name>.json`, `Session.dump_state(path)` | L7 to L9 |
| Pure entry points | `Sim.step`, `Sim.apply_feed`, `StateDeriver.derive`, `VisualMapper.from_state`, `EventRules.evaluate`, `EventScheduler.admit`, `SmellModel.read`, `Inspection.read`, `CatchUp.run`, `Forecast.peak_window`, `ReturnSummary.build` | L2 to L4 |
| Lifecycle | `Session.on_background()`, `on_resume()` | CLK-10, CLK-11, SAVE-12 |
| Capture | `time_override` uniform, `--capture=<png>` | AC-01, AC-02, AC-08.6 |
| Presets and demo | `StarterPresets.make`, `StarterState.rebase_to`, `Demo.run` (B6 tutorial, architecture §5.5) | BT-12, §4.3 recipes, fixtures |
| Perf | `PerfLog`, added by Main when `--perf-log=<csv>` is passed (debug builds) | PERF-* |
| Integration harness (Phase 3) | `SliceHarness` and `SliceCase` in `tests/integration/` (§2.6) | AC-04 to AC-11 |
| Phase 3 contracts (`p3_contracts`, agreed with T1 2026-11-27) | `Session.shutdown()` (debug only, so tests can boot the real `Main` again). `Session.get_return_summary()`, a pure `ReturnSummary.build()` with keys and args, no `tr()`. `Session.last_feed_action()`. `event_raised` once per event, `event_withdrawn(uid)` when stale (the hold is T3's EventPresenter). `NightFade.factor()` and `NightFade.at_unix()`, both pure. `is_time_traveling()`: a debug time scale saves to `<save dir>_time_travel`, never the real save. `is_first_run()` means "no name yet", plus `recovered_this_launch()`. The journal is in uid order. | AC-03.10, AC-05.3, AC-09.2 to 09.4, AC-10.8, CLK-06, 07, MAN-S0 |
| Phase 4 contracts (asked of T1 2026-11-27, names TBD-T1) | A `Milestones` id for the contracts. A stand-in `Notifier` backend that records `schedule` and `cancel`, and a pure warning-time function from the state, environment, now and offset. A haptics hook with an injectable sink that records the level and time. The B1 start state as a named preset. How the save marks the empty jar. A touch way to open the dev overlay, and a debug log line per catch-up and per forecast. | AC-13, AC-18, AC-20, AC-21, MAN-D |
| Native bridge (Phase 8) | `NativeBridgeBackend` (desktop stand-in: `supported` false, `share_image` returns `ERR_UNAVAILABLE`, `text_size_category()` returns `""`), and a test fake that records calls and emits `share_finished` (architecture §18.1) | AC-43.12, AC-45 |
| Quality switches (Phase 8, debug only) | `QualityTier.dbg_streams_off`, `dbg_close_bubbles_off` as static vars, set before `main` loads by `tests/perf/perf_switch.tscn` (`--switch=name=true`), and the `stream` column at the end of `FeedFrameTrace.CSV_HEADER` with `HandFeedView.stream_kind()` (agreed with T2) | PERF-P8-STREAM-mac, PERF-P8-BUBBLES-mac |
| Share nudge debug fire time (P8-Q1, built in T1's ade5b36) | `--share-nudge-in=<s>` (1 s to 48 h) into `DevFlags.share_nudge_in_s`, read through `Session.share_nudge_debug_in_s()` (0 in a release build); `Notifier.plan_share(..., candidates)` takes the one candidate; the `[timing]` line says "debug fire in <s> s" | AC-44.12, MAN-P8.5, LINT-10's release check |

---

## 13. Open items

| ID | Item | Owner | Status or proposal |
|---|---|---|---|
| OD-1 | D-013 froze the sim after a corrected forward clock jump | tech-architect | **Resolved**: architecture §5.3 re-anchors when gap > 6 h. Needs a decisions.md update (director). |
| OD-2 | Mold warning gap | scientist, designer | **Resolved by spec v1.** At `counter`: unhealthy to mold about 106 h, watch to mold 138 h, meeting L-6 and L-7. Anywhere: the 2.2 cap gives ≥ 48 h. Spec §10 now guarantees ≥ 60 h warning to mold and ≥ 77 h watch to mold at any temperature. SIM-WARN-03 asserts 59 h and 76 h. |
| OD-3 | What the player sees when every save is bad | ux, narrative | **Closed (Phase 3).** The copy exists, `RECOVERED_TITLE` and `RECOVERED_BODY` in `en.csv`, and T3's `ui_root.gd` shows it. Architecture: a new starter plus a calm notice. Copy is needed. |
| OD-4 | A save from a newer version | tech-architect | **Resolved**: it's moved to quarantine and never overwritten (data-models §9.4). |
| OD-5 | Ratio vs. hydration | designer | **Resolved**: ratio presets, hydration fixed at 100% in the slice. |
| OD-6 | Jar capacity | designer | **Resolved for the slice**: 150 g total. P2 free steppers need a max-mass rule. |
| OD-7 | Feeding in the fridge shows `dormant` immediately | designer | **Resolved**: intended, and the tap line explains it (game-mechanics §1). |
| OD-8 | Journal growth over a year or more, against the 128 KB budget | tech-architect | **Resolved**: capped at 400 entries with a fixed drop order (data-models §6). SAVE-13 asserts it. |
| OD-9 | Release-build and device checks need export templates (1,281 MB) | director | **Closed (2026-11-26).** The 4.7.2 export templates are installed and checksum-verified (CLAUDE.md, toolchain). Approve before Phase 5. |
| OD-10 | Android SDK pieces missing | director | **Deferred to the Android phase (D-054).** Platform 36, build-tools 36.1.0 and the NDK are still missing (CLAUDE.md, toolchain). Install before Phase 5. |
| OD-11 | Does Control layout resolve under `--headless`? | godot-developer | **Resolved: yes, inside a fixed-size root Control.** The headless root window stays 64 × 64 whatever size is set. QA re-ran `spikes/jar-spike/scripts/headless_layout_probe.gd`: vbox 390 × 844, label 390 × 75 with 3 lines, button 390 × 48 at y = 79, exit 0. Only the default font is checked so far. Confirm Theme fonts in Phase 2. |
| OD-12 | Save rotation could push out the last good file (SAVE-17), and "none passes" kept no copy of the bad files (SAVE-06) | tech-architect | **Resolved**: data-models §9.3 and §9.4 (trusted rotation, quarantine). Logged in ADR-005. |
| OD-13 | `AWAY_SUMMARY_MIN_S` was 30 min in architecture, 60 min in game-mechanics | tech-architect | **Resolved**: 3,600 s. |
| OD-14 | iPhone SE is in UX §2 but not in the role-file matrix | director | **Closed.** The SE 3 is in the layout matrix, one of D-109's two default phones. Include it: it's the smallest layout, and the simulator is installed. |
| OD-15 | Clock set back > 6 h and later corrected credits the gap (≤ 14 d) | tech-architect | Accepted limit, documented in ADR-006. Tested by CLK-17, with the boundary in CLK-16. |
| OD-17 | Triangle budget: the art checker and architecture disagreed | art-director | **Resolved**: the checker now asserts ≤ 16k per visible cover set. It caught the cloth set at 17,408, rebuilt to 14,552. QA re-ran it: PASS. |
| OD-19 | **A debug time scale wrote saves ahead of the real clock** (QA, from reading `debug_clock.gd` and `start()`). After 10 min at `--time-scale=60`, the save sat about 10 h in the future. The next normal launch froze the starter for up to 6 h, or re-anchored. | t1-sim-core | **Resolved in `p3_contracts`**: the real save is written once at real time, then scaled runs save to `<save dir>_time_travel`. `int/p3_contracts::time_travel_never_touches_the_real_save` proves it with a real `DebugClock`: after the switch, an 8 h `debug_advance` and a feed leave the real `save.json` byte-identical, and the next normal launch neither re-anchors nor catches up more than 5 steps. MAN-S0 checks it by hand. The sandbox folder outlives the run, so a later `--time-scale` launch starts from its future-dated save (dev only). |
| OD-20 | Tests could boot the real `Main` only once per process (the autoload's `_booted` latches) | t1-sim-core | **Resolved in `p3_contracts`**: `Session.shutdown()`, debug only. Unblocks AC-03.2b, 03.10 and 03.11. |
| OD-21 | After every save file is bad, the new starter had no name and `is_first_run()` was false | t1-sim-core, t3-ui | **Resolved in `p3_contracts`**: `is_first_run()` means "no name yet", so T3 runs M.'s note and naming. `recovered_this_launch()` drives the calm notice (OD-3 copy still needed). QA's AC-11 total-loss test flips its first-run assertion in the merge that brings the contracts. |
| OD-22 | 50 place flips in a minute write 50 journal lines (measured). EC-10 says "no spam". The sim is untouched, so this is about the journal only. | game-designer, T1 | **Closed (Phase 4, D-059).** Quick place moves merge in the journal, and `tests/integration/test_ac25_journal_merge.gd` tests it. **In T1's Phase 4 contracts (D-059).** AC-25 tests the merge; the window length is still TBD-GD. |
| OD-23 | When to freeze the first migration fixture (SAVE-11, AC-11.4) | director | **Closed.** `tests/fixtures/saves/v1_slice.json` is frozen, and `tests/save/test_save_year_and_v1.gd` loads it. Proposal: freeze `tests/fixtures/saves/v1_*.json` from the build the user plays at the Phase 3 exit. That is the first save a person keeps, and later schema changes must migrate it. |
| OD-24 | A journal entry made while the clock is held (clock set back under 6 h) carries the wall time, which is earlier than older entries. `int/ac09::clock_back_holds_and_a_feed_applies_at_the_anchor` asserts it: an inspect at T0 + 2 h, the clock back to T0 + 1 h, then a feed stamped T0 + 1 h with the later uid. | t1-sim-core, t3-ui | **Resolved**: the journal's order is uid order, never `at_unix` (stated in T1's journal API). T3 must not sort by time. |
| OD-18 | **A JSON save round trip is not bit-exact in 4.7.2.** The number parser isn't correctly rounded: 0.00038268223404884337 reads back as 0.00038268223404884, and 1.9469610637576158 (a `peak_rise` from T1's Session) as 1.946961063757616. QA measured 29,798 of 100,000 random doubles (1e-6 to 1e3) coming back 1 ulp off. `String.to_float()` and `var_to_str` are no better. `var_to_bytes` is exact. ADR-005's evidence (1/3) has no leading zeros, so it passed. A Session reloaded from its own save differs from the in-memory one (seen: `food` 1 ulp). That breaks SAVE-01 deep-equal, PROP-02 "byte-identical with a save and load midway" and the exactness of PROP-01. | tech-architect | **Resolved: option (a).** Every float in the payload is a 16-char hex string of its IEEE-754 bytes (`encode_double`, then `hex_encode()`, little-endian; data-models §1, §9.2, ADR-005). PROP-01, PROP-02 and SAVE-01 stay exact with no tolerance. Tests: the encoding (`test_save_engine_facts.gd`, runs now) and the real save path (`test_save_payload.gd`: a reload is bit-exact, and the stored payload has no decimal numbers; waits for m4_save and m5_catchup). |
| OD-25 | **Hydration presets are rejected today** (AC-14.1). `FeedAction.from_ratio(f, f, flour, h)` keeps `w = f`, so 1:1:1 at 60% is 50 / 50 / 30 g (130 g) and at 125% 162.5 g, and `validate` rejects all 6 non-100% presets with `REASON_MASS`. QA ran a probe over the 9 combinations. | T1, game-designer | **Decided (D-063), then moot (D-115).** 6D's free feeding has no ratio presets. Sent to T1 2026-11-27. Proposal: keep derives from `1 + f + f × h / 100`, which keeps every total in 147 to 152 g and keeps V6's inoculum fraction. AC-14.1 lists the grams. |
| OD-26 | **PERF-03 is flaky under machine load.** With about ten agents' Godot processes running, the median went to 262 ms, then 317 ms with `--verbose`, against 250 ms, with no code change (§7). T4's 8 rules will add cost too. | director | **Resolved (director, 2026-11-27):** PERF-03 and PERF-04 gate on the fastest of 7 runs, same budgets, and print the median and spread. |
| OD-27 | **The idle frame cap slows non-camera animations** (AC-23.2). Only `OrbitCamera` emits `interaction_started` and `interaction_ended`, and `Session.start()` arms the 3 s idle timer at boot, so sheets, the feed sequence, the smell moment, cards and the time-lapse run at 30 fps unless the camera moved in the last 3 s. Found by reading the code. | T2, tech-architect | **Decided (D-065), as proposed.** The idle cap waits for every view animation. Every tween owner (sheets, feed sequence, smell moment, time-lapse, demo) raises a "busy" count on Bus while it runs, and the cap drops only when the count is 0 and 3 s have passed. QA tests it in AC-23.2. |
| OD-28 | A warning notification that falls in quiet hours: move it later (08:00) or earlier (before 22:00)? | game-designer | **Decided (D-063), as proposed.** A quiet-hours warning moves to 08:00 the next morning. Later. Earlier would say "is showing warning signs" before it is, and warning to mold is ≥ 59 h anywhere, so 10 h later is safe (AC-20.5). |
| OD-29 | Unlocks for a save made before Phase 4 (the user's own Phase 3 save, `v1_slice.json`) | game-designer, T1 | **Decided (D-063), as proposed.** Derive them at load from maturity and history, so a player already past `steady` gets the `steady` unlocks at once (AC-26.2). |
| OD-30 | `src/view/orbit_camera.gd` calls `Input.vibrate_handheld(10, 0.3)` directly for the pinch-limit tick, on Android only, ignoring the haptics setting | T2 (through T1's hook) | **Closed.** Only `src/core/device_haptics_backend.gd` calls `Input.vibrate_handheld`, behind the haptics hook (D-059). Route it through the hook. AC-21.1's lint fails on any direct call outside the hook. S3 today (iOS gets no tick), S2 in the Android phase. |
| OD-31 | iOS audio session: should the silent switch mute the game, and should other apps' music keep playing? | sound-designer, T2 | **Settled by D-081 (the user's call).** The phone's silent switch and volume buttons control the game's sound; MAN-P5.5 checks it on the iPhone. The ambient category: it follows the silent switch and mixes with other audio, as a calm game should. AC-22.9 and MAN-D5. |
| OD-32 | The "richer journal" (mvp-scope P1: rise sketches, stage snapshots, name and trait pages) is not in D-059's work list | director | **Resolved (director, 2026-11-27):** T1 builds the data, T3 the UI. Then D-068: the richer journal is what exists now, and AC-27 is written from it. |
| OD-33 | The F3 dev overlay can't be opened on a phone (no F3 key), and the device has no catch-up or forecast timing in its log | T1 | **Closed.** A three-finger hold opens the dev overlay (`dev_overlay.gd`), and debug builds print `[timing]` lines (`game_session.gd`, `device_probe.gd`). Asked 2026-11-27: a touch way to open it in debug builds, plus one debug log line per catch-up and per notification forecast. MAN-D marks the F3 items. |
| OD-34 | **"6 ObjectDB instances were leaked at exit": found.** Only `tests/unit/view/test_touch_gestures.gd` leaks (QA ran every folder, then every file, with `--verbose`). The test holds `g: TouchGestures`, and `before_each` connects g's signals to lambdas that write the test's members, so the two hold each other. | T2 | **Resolved:** QA added `func after_each() -> void: g = null` to T2's file with the director's OK (T2 wasn't running). 0 leaked instances in the full run after it. Proposal still open: `run.sh --strict` fails on any "leaked at exit" line, so a new leak shows up in the commit that adds it. |
| OD-35 | `first_acetone` is "one-time per player" in events-catalog §4.1 and "One-time" in game-mechanics §7.4 | game-designer, narrative | **Decided (D-063), as proposed.** `first_acetone` fires once per player. AC-19.1 follows the catalog (per player, so it doesn't repeat for a new starter) unless told otherwise. |
| OD-36 | Spec v1.1 (scientist, 2026-11-27): `pleasantly_tangy` peaks at acid 0.80, was 0.72. `tests/property/test_smell_rules.gd` transcribes 0.72 | QA, T1 | **Closed.** `tests/property/test_smell_rules.gd` uses 0.80 (spec v1.1). QA changes its copy in the merge that brings T1's `SmellModel` change, so the gate never sees one without the other. The other v1.1 changes are AC-14.4, AC-16.1 and AC-17.4. |
| OD-38 | `verify_audio.py` as a `run.sh` lint: it needs `ffmpeg` on PATH for the 2 Ogg loops | director | **Resolved (director, 2026-11-27):** the sixth lint in `run.sh` (R-6), failing rather than skipping when `ffmpeg` or numpy is missing. Wired after merging the sound set (b5b5cca). |
| OD-37 | `mvp-scope.md` still says Godot 4.8 before any store release, and `roadmap.md` Phase 4 still lists the 4.8 upgrade and a screen-reader pass | director | **Closed.** `mvp-scope.md` and `roadmap.md` strike the 4.8 upgrade and the screen-reader pass (D-055). The director is fixing both (2026-11-27). |
| OD-39 | **The fastest of 7 can still fail under extreme load.** At cc1f700, one strict run right after the Mac restarted (load average 38) failed only PERF-03 at 311 ms. Rerun alone at load 4.7: 234.4 ms; the next full gate passed (230.8 ms, 419 passed). No code had changed. | director | **Resolved (director, 2026-11-27):** R-6b. One retry of `tests/perf/` in a fresh process, both runs printed, "perf retried after load" on the RUN line, a second failure fails the gate. |
| OD-40 | **A debug time-scale run schedules the warning notification from the scaled clock** (AC-20.6). `Session._update_notification()` checks the opt-in and the name, not `is_time_traveling()`, so after F3 at 600x the plan's fire time is far off the wall clock. On the iPhone that would put a real notification at a wrong time. MAN-D6 also needs a way to see one real notification without waiting 4 days. | T1 | **Resolved (D-068):** always scheduled from real time; a debug-only "send a test notification" control comes with the plugin for MAN-D6. QA adds the time-scale case to `int/ac20_notifier` when T1 lands it. |
| OD-41 | **PERF-03 headroom is down to about 3 ms.** With T1's Phase 4 contracts the fastest of 7 rose from 230.8 to 246.8 ms (load average about 5 both times, Mac estimate), and T4's 8 new rules are still to come. | tech-architect, T1, T4 | **Resolved (D-068):** the headroom is accepted (230.8 ms on T1's branch, 242.5 ms here, Mac estimates). Device numbers decide the rest (MAN-D7). |
| OD-42 | ux §15's three haptic levels (light, medium, firm) and the feed beats' sequences aren't in T1's per-moment `Haptics.PATTERNS` (tap, tick, toggle_on, toggle_off, mix, discard, name, status, poke). | ux-designer, T1, T3 | **Resolved (D-068):** T1's moment ids are the contract, T3 maps each ux §15 beat to one, and strengths are judged on the iPhone. |
| OD-43 | **The fresh-clone import crash (signal 11, twice on 2026-11-27).** Both macOS reports show the same null read (0x10) on a worker thread at the very start of the import, while the first threaded batch runs: `en.csv`, the two fonts and the two Ogg room tones (T2's new `.import` files joined that batch). Phase 3's double free hit the same batch. QA could not reproduce it: 0 crashes in 82 fresh imports on scratch copies (my branch, the director's own crashed clone, 6 or 10 at once, and under 8 busy CPU loops). | T1 (project.godot), director | **Accepted as D-066** (project.godot change by T1). Set `editor/import/use_multiple_threads=false` in project.godot. QA checked the setting exists in 4.7.2 and is honored (the batch then imports one file at a time). Cost: a full fresh import takes 2.6 to 2.8 s instead of 2.4 to 2.5 s (Mac estimate, two runs each). It affects only importing. Keep R-0's single retry as the backstop.<br>**Phase 7 wave 1 (2026-12-22): not reproduced, no single asset found.** 75 more fresh imports of e107d43 on a scratch clone (a fresh `.godot/` each time, Mac): 25 as committed (single-threaded), 25 with `use_multiple_threads=true`, and 25 threaded with the two room-tone Oggs put back from f3ff99d^ (D-082 removed them). 0 crashes, 0 non-zero exits, about 3.3 to 4.7 s each. With the 119 earlier tries, that is 194 fresh imports and 0 crashes, threaded or not, with or without the Oggs. Every recorded crash (two signal 11, one SIGABRT) was on 2026-11-27, before D-066, and no gate since has printed "import retried". Narrowed as far as QA can: an engine race in the first threaded import batch (`en.csv`, the two fonts, the two Oggs), that single-threaded import avoids. QA recommends closing the board's "find the asset" item as mitigated by D-066, keeping R-0's retry and its kept crash log (`build/logs/import_crash_<time>.txt`) so a return names itself. |
| OD-44 | **A new leak at exit from T2's `tests/unit/view/test_places.gd`.** `test_empty_jar_hides_the_starter_and_refills` leaves the empty jar, so `JarAudio` plays `starter_new.wav`. In a headless run that playback is never released, so the exit reports an AudioStreamPlaybackWAV and an AudioStreamWAV leaked and the file still in use. QA ran every view test file with `--verbose`; only this one leaks. On a scratch copy, stopping the players in `_exit_tree` did not help, and skipping `play()` when `DisplayServer.get_name() == "headless"` did (0 leaked). | T2 | **Closed.** `JarAudio` skips `play()` in a headless run (`jar_audio.gd`, its OD-44 comment), and `--strict` gates since have had 0 leaks (R-6c). Keep `JarAudio`'s pool bookkeeping but skip the actual `play()` in a headless run, or let tests turn playback off. The leak guard (R-6c) fails `--strict` on it once the suite's other failures are fixed. |
| OD-45 | **Resolved (559d38c, D-070).** **D-069's rye rule for `getting_stretchy` wasn't built** (AC-19.6). QA ran it through Session on a65a262: a starter at maturity 0.329 fed `FeedAction.from_preset(1.0, &"rye", 100.0)` (rye share 0.667) still gets `getting_stretchy`, whose copy says it pulls into strands. | T4 (stopped; the director assigns) | **Closed (559d38c, D-070).** Skip the rule while rye share ≥ 0.5 (the cutoff the rye cracks and `airy_pasty` use), with a negative case in `t4/getting_stretchy`. To decide: once the starter goes white-majority later, does it fire then (once per starter) or never? |
| OD-46 | **The stage milestones aren't written** (progression §4 lists `stage_steady`, `stage_mature`, `stage_seasoned`, `one_week` and others as P0). Only Day one and the unlock lines exist, so `MILESTONE_STAGE_*` and the other `MILESTONE_*` keys in `en.csv` are unused. mvp-scope's minimal journal lists no milestones, and D-068 adds nothing, so AC-10.7 reads `stage_steady` as told by `getting_stretchy` and the unlock lines. | game-designer, director | **Decided (D-071), built (D-073).** The stage milestones are written; `tests/unit/core/test_stage_milestones.gd` covers them. Proposal: record it as Phase 5 (or drop the keys), so progression §4 and the catalog stop promising entries the MVP doesn't write. |
| OD-47 | **Move lines are the journal's largest entries.** Each carries the whole environment record (place, temperature, humidity, container, cover, time) plus `from_location`. Two days of moves just past the merge window fill the byte cap at 278 move lines and bring save.json to 108,052 bytes, 84% of the 128 KB budget (AC-25.5, Mac). It passes, with less headroom than any other run. | T1 | **Decided (D-071).** Move lines keep the whole record for the MVP (84% of the save budget at worst); the trim went to Phase 5 for T1. Optional: keep only the place and its temperature in a move line's data. |
| OD-48 | **The steady day spends the info cap.** The feed that crosses `steady` fires `getting_stretchy` and `trait_revealed`; with `first_rise` and `peak_now` later that day, the 4 info toasts are used, so a first fridge move the same day gets no `off_to_nap` (it writes a plain move line, as D-067 says). Seen in AC-10.7's run. | game-designer | **Decided (D-071).** Accepted for the MVP: the daily cap holds. Accept (the caps work as designed), or let the action-triggered `off_to_nap` bypass the info cap. |
| OD-49 | **The license texts don't ship** (QA-P5-5, AC-29.3). Both iOS presets have an empty `include_filter`, so `assets/fonts/*/OFL.txt` (4,388 and 4,391 bytes) are missing from the PCK. QA ran `tools/qa/check_export_licenses.py`: "RESULT: FAIL (2 license files, 2 presets, 4 missing)", exit 1. | T1, director | **Closed (D-078).** T1's include_filter is merged on phase-5-validation, and `run.sh` runs the check as the `licenses` lint after the suite. |
| OD-50 | **Four layout failures in the Mac window** (QA-P5-1 to QA-P5-4, §9.3): the feed title, the schedule tiles, the jar leaving the band above fit and peek sheets, and the SE place sheet. AC-24.2 and AC-24.4 were covered in Phase 4 by headless tests that don't boot a Session or drive the real signal order. | T3, T2 | **Closed.** D-077: not waived. All four were fixed and merged with Phase 5 (PR #4); QA-P5-1 to 4 are closed in §3B. **All four fixed on track branches, none merged.** T3: QA-P5-1, 3 and 4 at df5a16a (QA's matrix: 0 title, tile or panel failures), then ux's 9307b38 tile rule at 62498ee (headless smoke clean, AC-37.7). T2: QA-P5-2 at 076953d with `test_jar_band.gd` (t2-view's own matrix run: 0 jar band failures). Left for QA: one windowed `layout_matrix.sh --texts=1.0,1.25,1.5` on the merged tree, which should print "RESULT: PASS (72 views, 0 failed, 0 crashed)" once QA-P5-6 is fixed. Then the iPhone (MAN-P5.2). |
| OD-51 | **How CLK-13's release-export check runs** (AC-35.5). The export templates are installed, but a release iOS build needs signing and only shows its log through Xcode. | QA, T1 | **Decided in D-077, built in Phase 7 wave 1** (`tools/qa/release_flags_check.py`, b8cf575): the macOS release template runs the exported pack, with all 8 dev flags; see AC-35.5 for the run and its result (PASS on 86e3b89). Open: one release install on the iPhone, if the director wants it before a release. |
| OD-52 | **No battery target exists** (PERF-08 says "recorded"). | tech-architect, director | **Decided (D-077).** At most 3% in 15 minutes on the iPhone 13 Pro, thermal state no worse than "fair". Proposal: ≤ 3% in the 15-minute session of AC-34 on the iPhone 13 Pro, and thermal state never serious. Revisit after the first device numbers. |
| OD-53 | **T3's headless layout harness has no iPhone 17 Pro profile** (402 × 874, safe 62 / 34). `tests/unit/ui/ui_harness.gd` lists the SE, 17e, 17 Pro Max and 2 Android sizes. The Mac matrix covers the 17 Pro (AC-37), but the per-commit gate doesn't. | T3 | **Decided (D-077) and done** (T3's df5a16a). **Done at T3's df5a16a** (`iphone_17_pro_402x874`, 62 / 34). AC-37.1 now matches harness devices to the driver by size, so the new profile is checked as soon as it merges. |
| OD-54 | **The device kill test needs T1's hook** (`--qa-save-loop`, AC-31.6). T1 accepted it: its own folder `user://saves_qa_kill`, the lines `QA_KILL_SAVE loaded ...`, `saving` and `saved <n>` every 50 saves, debug builds only. `tools/qa/ios_kill_mid_save.sh` is ready and tested against a stand-in (`--mac`, 5 rounds, "RESULT: PASS"); without the hook it exits 4 ("HOOK MISSING"). | T1, QA | **Decided (D-077).** The device kill run waits for the phone: MAN-P5.4. **The hook is at T1's 39b58f2, not merged.** Done: `--mac --rounds=10` against the real hook, "RESULT: PASS" (AC-31.6), and LINT-10 now checks the hook's release guard (passes on 39b58f2, fails on a mutant). Left: MAN-P5.4 on the iPhone. Naming: T1's comment on `start_qa_save_loop()` says "SAVE-22". There is no SAVE-22. The Mac test is SAVE-21 and the device run is AC-31.6 (MAN-P5.4); QA asked T1 to change the comment. |
| OD-55 | **`run.sh` required `ffmpeg` after D-082.** `lint_audio` failed when `ffmpeg` was missing from PATH ("it decodes the Ogg loops"), but once `no-room-tone` merges there is no Ogg left, so nothing decodes or encodes with it. The sound-designer confirms nothing in audio needs `ffmpeg` after the merge (98da89c). | director, QA | **Closed (merged in Phase 5).** `run.sh` no longer needs `ffmpeg` (its lint comment cites OD-55). **Done on QA's branch** (the director accepted it if the lint passes with `ffmpeg` hidden). `run.sh` no longer checks for `ffmpeg`. With it hidden, `verify_audio.py` on d4b1f67 gives "RESULT: PASS", exit 0, and on 7dd2b35 (Oggs still there) the lint still fails through the script, so the merge order doesn't matter (R-6). Left for the director: CLAUDE.md marks ffmpeg optional. |
| OD-56 | **AC-22.11 was only checked by ear.** The sound-designer's offline sum found the one case over 0 dBFS: Skip on the discard plop with `band_snap` at the tap. | sound-designer, director | **Closed (D-083).** The overlap sweep is in `verify_audio.py`. **Built on `sound-od56-overlap-lint` d25238b** (not merged; it doesn't touch `run.sh`). QA ran it on 2026-12-05: `RESULT: PASS`, exit 0, also with `PATH=/usr/bin:/bin` (no ffmpeg); `--mutant snap-at-tap` gives `RESULT: FAIL (2)`, exit 1, at +1.64 dBFS. Numbers in AC-22.11. On d25238b alone, with ffmpeg hidden, the lint still fails through `run.sh`'s old pre-check (`FAIL lint audio: ffmpeg not found on PATH`); QA's OD-55 change removes that, and the two branches don't touch the same file. **6B, 2026-12-06:** on e425179 the lint covers both lid models (PASS, exit 0); `--mutant snap-at-tap` is `RESULT: FAIL (4)`, exit 1, until T2's `JarLid` lands, then FAIL (2). Numbers in AC-22.11. With T2 merged (4600383): PASS, and the mutant FAIL (2), as expected. |
| OD-57 | **The suite's runtime nearly doubled in Phase 5** (598 tests in 322 s on 2026-12-03 to 703 tests in 611 s on 2026-12-05, Mac), which pushed the gate past its old 600 s timeout (R-6, now 1200). Six files take 298 s, about half: T3's sheet matrices (`test_phase5_band.gd` 63 s for 1 test, `test_sheets.gd` 60 s, `test_phase5_layout.gd` 51 s, `test_backfill.gd` 47 s, `test_phase5_sheet_edges.gd` 39 s for 1 test, `test_phase5_place_loop.gd` 38 s). They boot the UI per device and text scale, which is real coverage. | T3, director | QA recommends T3 reuse one boot per device across sheets and scales where the test allows, aiming at under 400 s for the whole runner, and keep every device and scale. No coverage is cut without the director's call. QA can add per-file timings to `run_tests.gd` if wanted. Until then, 1200 s holds.<br>**Phase 7 wave 1 (2026-12-22, Mac estimate): the gate now takes about 5.5 minutes, with no test cut and the 1200 s timeout unchanged.** Measured first, on e107d43 in one process with QA's per-test timings: "Ran 1105 tests in 956.1 s" (16 min 26 s for the whole `run.sh`). By owner: QA 472.6 s, T3 419.9 s, T4 20.8 s, T2 20.0 s, T1 19.6 s; 170 tests of 1 s or more make 817.6 s. The 20 slowest tests: T3's `test_phase5_band` 51.4 s, `test_sheets` (every sheet fits) 47.1 s, `test_phase5_place_loop` 36.7 s; QA's `test_hand_feed_any_order` (BT-26) 32.2 s; T3's `test_phase5_sheet_edges` 31.4 s; QA's AC-23.6a 24.4 s, AC-25.5a 23.5 s, HF-18 22.9 s, HF-07c 22.6 s; T3's settings and credits layout 19.7 s; QA's AC-42.18 15.2 s; T3's place sheet layout 14.8 s; QA's AC-25.5 bursts 14.4 s and AC-23.6b 14.3 s; T3's HUD targets 12.6 s; QA's HOLD-04 12.3 s; T3's sheet width loop 12.3 s; QA's AC-19.9 11.5 s; T3's backfill AC-12.1 10.4 s; QA's AC-38.12 9.8 s. Most of that time is real-time waiting (sheet tweens, settle timers, child processes), not CPU, so QA's fix is to run files side by side: R-2's sharding (`run.sh` runs `tests/perf/` alone first, then 4 runner processes, each with its own `user://`), plus `--shard=<i>/<n>` in the runner (R-7, 2 new self-test cases). The strict gate on 86e3b89 plus QA's wave 1 changes, while two other agents' suites ran on the same Mac (load average about 7): "SHARDS: perf alone, then 4 shards; 1109 passed, 0 failed, 0 skipped in 296 s wall", shards of 226, 239, 287 and 228 s, "RUN: PASS (godot 1109 passed, 0 failed, 0 skipped; lints 7 passed, 0 failed, 0 skipped)", and `time` 5 min 35 s for the whole `run.sh --strict`, the baked-pack export included. Each PASS line now ends with its time, and every run prints the 20 slowest tests and files. The shard split is by place in the sorted file list, so the slowest shard sets the time; QA rebalances by measured time only if a shard passes 600 s. `RUN_SHARDS=1` gives the old single process.<br>**Asked of T3 (measured by QA in a scratch clone of 86e3b89, 2026-12-22, Mac estimate; T3's files were not changed in the repo):** most of T3's matrix time is sheet tweens played in real time. (1) `src/ui/components/sheet.gd` lines 216 and 224 pass `UiMotion.sheet_open()` and `sheet_close()` to the tween without `UiMotion.time_scale`, though `SliceUiCase` sets it to 0.05 for tests and the resize tween at line 434 already uses it. Multiplying both by `UiMotion.time_scale` (the game stays at 1.0) took `test_phase5_band` from 51.5 s to 14.9 s, `test_phase5_sheet_edges` from 31.4 s to 6.9 s and `test_sheet_layout_loop` from 12.3 s to 7.7 s, every check still passing. (2) `test_sheets.gd` doesn't extend `SliceUiCase`, and its matrix runs at full motion for all but the first mount although `before_each` asks for reduced (`test_hud_layout.gd` has the same pattern). **Corrected 2026-12-22 (T3a, checked by QA in `ui_root.gd` and both tests):** `apply_snapshot()` never touches `UiMotion.reduce`. `reduce` is true only before the first of the 18 mounts (6 devices × 3 scales): the in-loop `await after_each()` sets it false, and nothing sets it back. Line 787 is in `apply_settings()`, which only `_on_session_ready` and `_on_data_erased` call. The speedup below stands, because it doesn't depend on why motion was on. Setting `UiMotion.time_scale = 0.05` after each `apply_snapshot` in `test_every_sheet_fits_at_every_size` (and 1.0 in `after_each`) took it from 47.2 s to 5.8 s, all 3,614 checks passing. (3) With (1), `test_phase4_sheets::test_ui_tweens_report_busy_to_the_frame_cap` fails ("the sheet's open animation counts as busy"), because it checks a real animation mid-run; one line, `UiMotion.time_scale = 1.0` at its start, makes it pass again (7 checks). (4) `test_phase5_place_loop` (36.3 s) and `test_phase5_layout` (19.8 s and 14.8 s) wait fixed times (`wait(0.4)`, `wait(0.2)`) for each device and size; polling `not sheet.is_animating()` as the band test does would cut most of that. With (1) to (3) all 188 tests in `tests/unit/ui/` pass, and their time summed falls from 419.9 s to 308.3 s. Every device and text size stays. |
| OD-58 | **Day N can drop by one on a time zone or DST change** (QA-P6-1, AC-38.7). | ux, game-designer, director | **Resolved 2026-12-06: A** (D-098). Day N follows the local calendar, even when it steps back, and a clock set back past adoption reads Day 1. AC-38.6 and 38.7 already test exactly this. Options were: A, accept and document it (the day moves by at most 1 on an offset change, and back by the local midnights crossed when the clock is set back more than 6 h); B, never show a lower day than last shown (a new save field); C, show `age_days` + 1 instead. QA recommends A: it's rare, honest to the local calendar, and needs no state. |
| OD-59 | **A 5-digit day overflows the last rung** (QA-P6-12, EC-43). It only happens with a clock set decades ahead. | ux | **Resolved 2026-12-06: C** (ux §22.1, a02b835). Rung 4 is rung 3 with the trend icon and no word. A clip would show a wrong day and a cap a false one, so QA's A is withdrawn. Tested in AC-38.15. |
| OD-60 | **"Last time" grams outside the 6C bounds** (QA-P6-13, EC-46). | game-designer | **Resolved 2026-12-06: B** (game-mechanics §15.6, b54776f). "Last time" never clamps: out-of-bounds grams hide it and select the nearest tile. Tested in AC-42.7 and EC-46. 6D: no longer applies (no "Last time" row; AC-42.7 retired). |
| OD-61 | **Hooch on a jar too light to lose the whole layer** (QA-P6-33, EC-65, AC-42.6). | tech-architect, t1-6d | **Accepted** (t1-6d, `p6d_core`), merged with 6D (PR #5). **QA proposes:** the layer always leaves whole, and the starter's scrape floor is min(5 g, the jar after the hooch), the same floor `check()` already uses. The alternative (stop at 5 g, part of the layer stays) needs a `hooch_state` for "part poured" and a sim rule for it. **Accepted** by t1-6d for `p6d_core` (2026-12-18), in `pour_out()`'s doc and code. |
| OD-62 | **`FeedRecipe.repeat()`'s extra gram with no water, and the keep under the scrape** (QA-P6-34, BT-25). | t1-6d, game-designer | **Decided (D-120).** "Do it for me" passes BT-25 when each part is within 0.5 g of the exact scaled value, plus at most the 1 g correction. **QA proposes:** take an extra gram from the water, then from the largest flour; never a flour under 1 g; the keep at least min(5 g, `avail_g`). BT-25's "within rounding" means each part within 0.5 g of the exact scaled value plus at most the 1 g correction. **Rule answered** by T1 in 684cc9b (`FeedRecipe.repeat()` rules 4 and 5): as QA proposed, with the keep last, down to min(scrape, `avail_g`), and keep-all keeping the jar's exact grams. Still open: game-designer's yes on BT-25's measurable tolerance. |
| OD-63 | **How the journal's flour shares round to 100** (BT-29, EC-64). Three equal flours are 33.3% each. | narrative, t1-6d | **Decided (D-120), as proposed.** Largest remainder, the same rule as the live plate. **QA proposes:** largest remainder, so 33 + 33 + 34, with ties to the canonical flour order. Rounding each alone gives 99 and fails BT-29. Mechanics §16.4 line 3 already sets largest remainder, with at least 1% for any flour present, for the plate's shares, so the ask narrows to the journal using the same rule. |
| OD-64 | **A touch on a lid that hovers during the close stir** (EC-66, AC-42.21). ux §25.9 and architecture §17.7 don't say. | ux-designer, T2 | **Decided (D-120), as proposed.** A touch on the hovering lid is ignored until it seats. **QA proposes:** ignored until the lid seats (at most 2.0 s), so the commit stays one action and nothing can pull the lid back with flour loose. |
| OD-65 | **What "nearly every frame holds one refresh" means for 120 Hz** (architecture §17.7 point 4, PERF-6D). | director, tech-architect | **Decided (D-120, D-124).** The device check passed at 87963b3 (D-125). **QA proposes:** 120 ships only if the `--max-fps=120` feed has at least 99% of its frames in the 120 Hz bucket (8.33 ms) and no prop step over 12.5 mm (the same 1.5 m/s). Otherwise 60 stays, as now. **Measured 2026-12-19, iPhone 13 Pro (device), build 5278b89:** applied 99.45% in the bucket with an 11.5 mm max step, canceled 99.3% with 6.7 mm, so both bars pass (§7 PERF-6D). The user's answer to MAN-P6D.9 step 3 was "Smoother, phone cool". **Decided: D-124 (2026-12-19).** From the Feed tap until the props leave, the cap is the screen's refresh rate when the screen reports at least 120 Hz, else 60; every other cap is unchanged (60 while interacting, 30 idle) and a debug `--max-fps` still wins. PERF-6D's bars follow the screen (§7). |
| OD-66 | **A 90 Hz screen under D-124** (Android phase, D-054). D-124 gives a screen under 120 Hz the 60 cap. On a 90 Hz screen a 60 cap can't hold one cadence: frames alternate 1 and 2 refreshes (11.1 and 22.2 ms), which PERF-6D's refresh reading counts as judder, though no frame passes 33.4 ms. Not measured; the iPhone 13 Pro has no 90 Hz mode. | director, tech-architect | **Decided (director, 2026-12-21), as QA proposed:** the Android phase measures one feed on a real 90 Hz phone at 60 and at `--max-fps=90`, reads both against PERF-6D, and the director rules on 90 Hz then. Until then D-124 stands as written. |
| OD-67 | **At 120 the prop step bar counts one frame** (PERF-6D point 4, D-124). The 99% bar lets about 1 frame in 100 take 2 refreshes, but the step is measured per frame, so a slip that lands on the spoon's fastest stir (about 1.3 m/s, Mac estimate) reads about 22 mm and fails 12.5 mm, though nothing moved faster. The device's 120 run had 16 slips and an 11.5 mm max, and the Mac's none on fast motion, so no run has hit it yet. | director, t2-smooth | **Decided (director, 2026-12-21), as QA proposed.** t2-smooth's 5c025cc adds "prop step per refresh max Y mm (prop)" to the `[feed]` line (the step divided by its frame's refreshes). QA's gate judges that against 1.5 m/s per refresh of the line's screen (12.5 mm at 120 Hz) when the line has it, and the per-frame step at the cap when it doesn't. A per-frame step over the cap's bar with the per-refresh step under it is printed as a note, the slip, not a speed bug (`feed_pace_line.gd` `judged_step()` and `slip_note()`, `test_feed_pace.gd`). |
| OD-68 | **PERF-6D point 5's bar is one number, but the commit frame differs by case** (QA-P6-57). The bar is "the first device number plus 20%". The first number is 108.3 ms, from a staged crumb, which pays the full 48 h reference forecast and a screen readback. Read as one bar for every feed, 130.0 ms would let a normal feed at the counter (38.4 ms on the Mac, Mac estimate) get three times slower before anything fails. | director | **Accepted (D-126).** 130.0 ms for a staged crumb; a normal feed gets its own bar once measured. The 50 ms S3 line stays for both, and Phase 7 aims under 50 ms for both. **QA proposes:** one bar per case, each its own first device number plus 20%: a staged crumb (130.0 ms, from 87963b3) and a normal feed at the counter (its number comes from MAN-P6D.9 step 5's first half, now in Phase 7). The 50 ms S3 rule stays for both. If QA-P6-57's fixes land first, the staged crumb's new number replaces 108.3. |
| P8-Q1 | **A debug fire time for the share nudge** (MAN-P8.5). The picker moves in 30 min steps, so the cold-start tap check waits up to 30 min without a debug flag | T1 | **Done** (T1's ade5b36, merged at e8bfb45): `--share-nudge-in=<s>`. The release flag check covers it (f4be8c7, "RELEASE_FLAGS_RESULT: PASS (9 flags, 0 failures; ...)"), and MAN-P8.5 uses it |
| P8-Q2 | **LINT-NET reads source, not the shipped binaries.** A committed `.xcframework` built from other source would pass it. T1's `tools/build/build_sourdough_ios.sh` (6dea312) already covers most of this: the build fails if the library holds `NSURLSession`, `NSURLConnection`, `CFNetwork` or `nw_connection`, and `--check` proves the committed libraries are byte-identical to a build of the checked source. Neither runs in the gate: they need Xcode and the 4.7.2 source archive | QA, T1 | Proposal: `build_sourdough_ios.sh --check` becomes a line of the Phase 8 exit (§10), run once on the Mac with its result quoted. No gate change |
| P8-Q3 | **More network APIs for LINT-NET?** `WKWebView`, `SFSafariViewController`, `ASWebAuthenticationSession`, `dataWithContentsOfURL`, `openURL` | tech-architect | **Closed 2026-12-23.** tech-architect ruled yes (§18.1 "QA adds"), with `\w*WithContentsOfURL` for every reader and one allow entry for the notification plugin's Settings `openURL:` line. QA added them and Swift `URLSession` (LINT-NET row, §2.7) |
| P8-Q4 | **§18.9's Mac column says "17 Pro pixels"**, but the A/B modes boot the 17e at 2 px per pt (780 × 1688 px), like PERF-6B-mac and PERF-6D-mac. The 17 Pro at 3× (1206 × 2622 px) doesn't fit the Mac's window, and an A/B difference is what's gated, not the absolute time | tech-architect | Proposal: accept the 17e at 2× for the Mac estimate, and let the device be the gate |
| P8-Q5 | **`perf_6d_mac.sh` exits 3 when a requested mode has no verdict** (not available yet, or inconclusive). The default run (hand, assist) never does | director | Proposal: accept. The exit can't call itself a pass before T2's switches exist |
| P8-Q6 | **LINT-MASS** (architecture §18.5) can't enter the gate before T1's `jar_g` readers merge, or it fails on purpose | QA, T1 | **Done** (f4be8c7): `tests/lint/test_lint_mass.gd` in the gate with the `lintmass_planted` self-test case (§2.7) |
