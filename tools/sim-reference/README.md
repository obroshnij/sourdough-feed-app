# Sim reference model

Owner: `sourdough-scientist`. One self-contained Python file, `sim.py`, that implements [`docs/starter-simulation-spec.md`](../../docs/starter-simulation-spec.md) **v1.4**. It is the oracle for the Phase 2 golden tests: the GDScript sim in `src/sim/` must reproduce its numbers. It is not game code and never ships.

## What it implements

- Spec v1.1: every equation in §3 to §11, the **§7 per-step procedure** (simultaneous explicit Euler, 60 s fixed step, start-of-step `temp_c`, then clamp, mold latch, peaks, temperature lag, clock), feeding in §6 (including `stir_in` and generation-weighted maturity), state and `rise_phase` derivation in §12 (with `dormant_cause`), the smell model in §13 (musty first and undamped, ties by vision.md order), and the §13.1 smell check (`smell_check()`, vector V21).
- v1.1 changed only smell (the `pleasantly_tangy` curve) and added the smell check. Stored fields and states are unchanged, so the `trace` output is byte-identical to v1 and the committed golden traces stay valid.
- v1.2 (Phase 6, spec §21) adds four pure helpers and changes no equation: `temp_trend()` (the warming or cooling word), `hooch_g()` (what a pour-off takes off the scale), `cap_hand_feed()` (the hand-feed hard bounds) and `hand_feed_notes()` (the soft 1:1 to 1:10 notes). Vectors V22 to V25 check them, and V26 pins hand feeds at the 50 g and 200 g totals. Traces T01 to T24 are still byte-identical. v1.2 adds T25 and T26 (hand feeds at the 200 g and 50 g totals, for qa-engineer), and the manifest now says v1.2.
- v1.3 (Phase 6D free feeding, spec §22) lets a feed be any grams, in any order, with mixed flours. `feed()` takes any keep down to a 0.001 g guard, any flour (or none) and any water. Feed strength `feed_strength()` (q) scales the resets only fresh flour earns, a dry end (`dry_f`) and a wet end (`liq_f`, `thin_f`) act only outside an effective 40 to 200% hydration, and a crumb too dry to ferment reads `dormant` with cause `dry`. New pure helpers: `free_feed_bounds()` (the 5 g scrape and the 200 g jar), `jar_hydration()` and `usual_notes()` (the live line's quiet notes). Inside the v1.2 domain every new factor is exactly 1, so V1 to V26 and traces T01 to T26 are byte-identical. Vectors V27 to V36 cover the new range, and traces T27 to T31 the new paths. D-117 adds `crumb_amount()` and `is_crumb()` (the crumb's look and its `dry_crumb` and `crumbly` readouts, in every state) and vector V37; no trace changes. The crumb fix (2026-12-18) makes the rates read `dry_ferm()` (`dry_k`), which is 0 in any crumb, so a crumb never rises; it fades in from h_eff 30 to 32 and equals `dry_f` above that. Every trace is unchanged; the manifest gains `dry_ramp`. QA-P6-51 (2026-12-19) gives `usual_notes()` an absolute edge tolerance `FREE['usual_eps']` 1e-9, so float noise in the kept grams never turns an edge feed into a note; the manifest gains it. The manifest says v1.3, lists the new parameters under `params`, and adds `free`.
- v1.4 (Phase 8, spec §23, D-128) fills the jar to the brim. `BRIM_G` is 776.5 g (723 mL at 1.074 g/mL, stored as its own literal), and it is the capacity (`FREE['capacity_g']`, 200 g in 6D). Two pure helpers say what is in the jar: `jar_g(s) = min(mass_g, BRIM_G / peak_rise)` and `overflow_g(s) = mass_g - jar_g(s)`, with no new stored field. The keep clamp in `feed()` (`_kept`), `feed_strength()`, `hooch_g()` and the keep's top in `free_feed_bounds()` read `jar_g`. `rose_over_top(before, after)` is the event rule: true on the one step where the overflow since the last action first reaches `SPILL_LINE_G` (5 g), catch-up included. `little_room(total_g)` is the quiet note above `LITTLE_ROOM_G` = `BRIM_G / RISE_MAX` (258.83 g). V33's capacity check changes, and V38 (12 cases, spec §23.5) is new. No trace row has `mass_g` × `peak_rise` above 544.6 g (T06: 210 g at 2.59x), under 776.5 g, so `jar_g` = `mass_g` in all of them and T01 to T31 are byte-identical; the manifest says v1.4 and `capacity_g` 776.5 (D-128, accepted 2026-12-22).
- `reference_at_peak_s(after_feed, early_exit=True)` is the reference for `Forecast.reference_at_peak_s()` (spec §14.1): the post-feed state at the counter at 22 °C, stepped until its first `at_peak` step, at most 48 h. With `early_exit` it returns -1 as soon as either bound of spec §23.10 (`early_exit_bounds()`, `rise_bounds()`) shows no later step can peak. V39 checks that the value is identical with and without the exit (the director accepted it for Phase 8 wave 1).
- `feed_u` is passed in explicitly. Since v1.3 it is used only when flour goes in; water, a pour-out or a stir draws nothing. `feed_jitter = 0.95 + 0.10 × feed_u`, as in §17.
- Not implemented: the §14 inspection readouts and the §14.1 event rules. Those are thin lookups over the state, owned by the game layer.

## Run it

Python 3.8 or newer, standard library only. Verified with Python 3.15.2 on macOS. From the repo root:

```bash
python3 -I tools/sim-reference/sim.py vectors        # V1 to V39 (spec §18, §23.5, §23.10), 2058 checks, about 36 s
python3 -I tools/sim-reference/sim.py calibration    # calibration rows (spec §15)
python3 -I tools/sim-reference/sim.py all            # both, about 38 s on the Mac
python3 -I tools/sim-reference/sim.py trace OUTDIR   # golden JSON traces (below)
python3 -I tools/sim-reference/sim.py caps --seed 1 --count 10000 --out FILE   # hand-feed cap sweep (below)
```

`-I` (isolated mode) ignores environment variables and user site-packages. The file imports nothing outside the standard library, so it runs the same anywhere.

**Exit code:** `vectors` and `all` exit 1 if any §18 check fails, and list each miss as a `FAIL` line. Each check is the §18 range plus the drift allowance (±0.3 h, ±0.05 rise; "about X" = X ± 5% plus drift). Verified: a 10% change to `mu_y` alone fails 18 checks. For V38 (2026-12-22), five planted bugs each fail: `hooch_g` on `mass_g` (2 checks), the keep clamp on `mass_g` (2), `jar_g` from `rise` instead of `peak_rise` (35), the event without its edge test (15), and `BRIM_G` as the product 776.502 (3). For V39, three planted bugs each fail too: an `at_peak` floor of 1.30, an exit that is wrong (7 checks); K with one `dry_k` instead of two, a looser bound (5); and K with lower yeast and LAB caps, an unsound bound that no value check in the sweep catches, so V39 pins Φ and M for tests 3 and 4 (1).

## Golden traces (`trace`)

`trace OUTDIR` writes `T01.json` to `T31.json` plus `manifest.json`: 31 fixed schedules, 4,619 rows, about 3.5 MB. qa-engineer commits them as `tests/golden/reference_traces/` for DIFF-01. Only `sourdough-scientist` regenerates them, and only when the spec changes. Two runs are byte-identical.

- **Schedules** (listed in `SCHEDULES` in `sim.py`): the fixture build; 1:1:1 at 22, 24 and 28 °C; 1:5:5 and 1:10:10; rye, whole wheat at 60%, spelt at 125%; neglect at the counter, the warm spot with cloth, and 35 °C; fridge round trips; rapid feeds; once- and twice-a-day routines; recovery from unhealthy; stir-in; location moves mid-rise; a young starter; a refused feed on a moldy starter; the 0 °C and 40 °C domain edges; hand feeds at the 200 g and 50 g totals (T25, T26: keep, flour and water at their §21.4 bounds); free feeds at the 1:0.1 and 1:50 edges (T27); a flour-only dry crumb left to mold (T28) and woken with water (T29); actions with no flour: a stir, water, a pour-out, a pinch and a 1,000% soup (T30); mixed flours and 54 to 300% hydration (T31).
- **Events** carry explicit `feed_u` values, so traces need no RNG. Each event applies at its minute, in listed order. An `env` event replaces the whole environment.
- **Rows** are taken every whole hour, after that minute's events and before that minute's step. Each row holds `t_h`, every stored field, and the derived `state`, `rise_phase` and `dormant_cause`. Floats are written with Python's shortest round-trip repr, so they parse back to the exact double.
- **Start states:** `seed` = `State()` defaults; `mature` = `mature()`; `young` = `mature()` with maturity 0.2. The initial environment is the counter (22 °C, 50% RH, `loose_lid`, `classic_jar`).

## Hand-feed cap sweep (`caps`, for HF-01)

Phase 6C record only. 6D retired the §21.4 caps (spec §22.10), and 6D wave 3 removed 6C's GDScript `FeedBounds` and `FeedDraft`, and 6A's feed amounts, from the game (0135504, D-121). Nothing in the game is checked against `caps` now: HF-01 tests 6D's `FeedLimits` and `JarDraft` against spec §22.1 instead (qa-engineer's test plan). The command stays for the 6C record.

`caps` runs `cap_hand_feed()` and `hand_feed_notes()` (spec §21.4) over many inputs and writes one JSON file. In 6C the GDScript `FeedBounds` was checked against it.

- `--seed N --count M`: seeded inputs. 40% are drawn inside the bounds, 40% across the whole domain (jar 1 to 210 g, keep 0 to 250 g, flour 0 to 300 g, water 0 to 400 g), and 20% sit on or next to a bound. Half of the first two groups are whole grams. Seed 1 with 10,000 cases: 5,748 capped, 4,252 unchanged, 184 with under 5 g in the jar, 3,676 at the 200 g total; notes `thin_feed` 4,731, `big_feed` 904, none 4,365. About 0.1 s.
- `--in FILE`: your own inputs, a JSON list of `{jar_g, kept, flour, water}` or `{"cases": [...]}`. `jar_g` must be at least 1 g.
- Output: each case's input, `out` (the capped kept, flour and water) and `notes` (on the capped grams), plus `hand` (the bounds used). Without `--out` it prints to stdout.
- Self-check: every output must sit inside the §21.4 bounds and be a fixed point (capping it again changes nothing). Any miss prints a `FAIL` line on stderr and exits 1. A planted flour-cap bug, (200 - kept) / 1.5, fails 3,421 of the 10,000 cases.
- To match it from GDScript, repeat the same operations in the same order, for example `flour * hyd_min / 100.0`, not `flour * 0.5`. Compare with the trace tolerance below, because a JSON parser may not round every long decimal to the same double.

## Regenerating the test vectors

1. Change parameters only in the `P`, `FLOURS`, `COVER_DRY`, `CONTAINER_DRY` and `LOCATIONS` tables at the top of `sim.py`, together with the matching spec sections.
2. Run `vectors` and `calibration`.
3. Copy the new ranges into spec §18 (V1 to V37), §23.5 (V38), §23.10 (V39) and §15. Each vector runs at `feed_u` 0, 0.5 and 1 (jitter 0.95, 1.00, 1.05), and the printed range covers all three.
4. Tell `qa-engineer`, because the golden tests change.

How to read the output: "at_peak" is when that phase starts; "peak" is the max-rise time and height. Checkpoint rows show the state (all states seen across the three draws), the rise range, the middle draw's displayed smells, whether hooch is visible (≥ 0.10), and the mold stage.

## Matching it from GDScript

- Use the same 60 s grid and step order (spec §7, §16). On one build, one long catch-up must equal many short ones exactly (V17 here prints a max difference of 0.0).
- For a 1e-9 trace match, repeat the same float operations in the same order. Integer powers are plain multiplication (`d * d`, `a * a * a * a`). Fractional powers use `pow`. The temperature lag uses `exp`. The maturity weight is `log(total / kept) / log(3)`, not `log2`. Clamp exactly where §7 says.
- Compare traces with a combined tolerance, |a - b| ≤ 1e-9 × max(|a|, |b|) + 1e-12, because several fields sit at or near 0. A 1-ulp difference that lands exactly on a threshold (for example food crossing 0.10) could shift one branch by one step. That is very unlikely, but if it happens, the diff will show it at one row, and the fix is to match the operation order, not to loosen the tolerance.
- Golden vector tests use the §18 allowances: the printed ranges, plus ±0.3 h on times and ±0.05 on rise.
- The `MATURE` fixture is `mature()`: the seed `State()` defaults, fed 50 g + 50 g white_bread + 50 g water, then 12 h at the counter with a loose lid.
