# Starter simulation spec

Owner: `sourdough-scientist`. This is the authority for every starter number. Science claims behind it live in [`sourdough-science.md`](sourdough-science.md) (cited as **SCI §n**).

**Status:** v1.4, Phase 8 (D-128). Every equation below is implemented in the reference model [`tools/sim-reference/sim.py`](../tools/sim-reference/sim.py) (60 s explicit Euler, the §7 step order), and the numbers in §15 and §18 come from it. Regenerate them with `python3 -I tools/sim-reference/sim.py all`. Readout tables in §14 were derived from the same curves; the reference model does not code them (the game layer does). Each number is marked **sourced** (with an SCI reference) or **tuned** (tuned for game).

**v1.4 changes (2026-12-22), Phase 8, accepted (D-128).** §23 (new): fill to the brim (capacity 200 g → 776.5 g) with overflow as `jar_g = min(mass_g, BRIM_G / peak_rise)`, no new stored field, and the `rose_over_top` event rule; what a share card may show; starting over. `sim.py` v1.4 implements it: V33's capacity check changes, V38 is new, and V39 checks §23.10 (`vectors` ends "== Checks: 2058 run, 0 failed"). Traces T01 to T31 are byte-identical; `manifest.json` changes in two lines only (spec v1.4, `capacity_g` 776.5). §19, §20, §21.1, §21.3 and §22.1 take §23's changes. §23.10 (accepted by the director for wave 1): an early exit for the reference forecast that returns the identical -1 (D-129). Science: SCI §14.

**v1.3 changes (2026-12-18), Phase 6D free feeding (D-115).** A feed may be any grams, in any order, with mixed flours; only the jar's size and a 5 g scrape are hard limits. Inside the v1.2 domain (effective hydration 40 to 200%, fresh flour share 0.40 or more) every new factor is exactly 1 (or 0), so V1 to V26 and traces T01 to T26 are byte-identical (checked: `diff -rq` against `tests/golden/reference_traces` differs only in `manifest.json`, which now says v1.3 and lists the new parameters). Five traces are added for qa-engineer: T27 to T31.
- §22 (new): physical limits, one action for every change to the jar, feed strength q, the dry end (a crumb reads `dormant`, cause `dry`), the wet end, blends, the usual range and the live line, stirring, readouts at the extremes, and what 6D retires from §21.4.
- §1, §2.1: the keep floor is a 0.001 g guard; `culture_hydration` is guarded at 10,000%. §5, §6, §7, §10: the q-scaled resets and the dry and wet factors. §12.2: `dormant_cause` `dry`. §13: `alcohol` and `acetone` × dry_f. §14: two `consistency` keys. §17: no draw without flour. §18: V27 to V36. §19: new knobs. §20: four simplifications.

**D-116 update (2026-12-18), no number changed.** The director accepted the `dormant` cause `dry` and the `consistency` keys `dry_crumb` and `watery` (§12.2, §14, §22.9). All four flours are offered from the first feed (OD-17); the sim never had flour availability, so no vector, trace or calibration changes (§22.6). The crumb's look is built in 6D (OD-21), driven by `dry_f` (§22.9). **D-117:** the `surface` key `crumbly` is accepted (§14, §22.9), with vector V37 and two pure helpers, `crumb_amount()` and `is_crumb()`. No number or trace changed.

**Crumb fix (2026-12-18, art-6d's check).** v1.3 said a crumb can't ferment, but its rates read `dry_f`, so a crumb between 20 and 30% still rose (1.10x at 2 h at h_eff 29, 1.58x by 17 h at 29.6%). The rates now read `dry_k = dry_f × clamp((dry_f − 0.5) / 0.1)` (§22.4): 0 in any crumb, fading in from h_eff 30 to 32, exactly `dry_f` from 32 up. New knob `dry_ramp` 0.1 (§19). Seven new V37 checks. Nothing at 32% or more changes: V1 to V36 and every trace (T01 to T31) are identical; only the trace manifest gains `dry_ramp`.

**Edge tolerance (2026-12-19, QA-P6-51).** The usual-range notes compare with an absolute `usual_eps` = 1e-9 (§22.7), agreed with T1 so `FeedLimits.notes()` matches. Seven new V36 checks. No trace changes; the trace manifest and QA's `free_feed_ref.json` gain `usual_eps`, and 5 of its 1,600 cases (exact 1:10 feeds that float noise had flagged `big_feed`) lose that note.

**v1.2 changes (2026-12-06), Phase 6 hands-on care.** No change to any stored variable, rate, feed rule or state rule, so golden traces T01 to T24 (DIFF-01) are byte-identical (checked). Two traces are added for qa-engineer: T25 (hand feeds at the 200 g total) and T26 (at the 50 g total), so a port is tested away from 150 g.
- §21 (new): the info line's weight and temperature, the `temp_trend` readout, `hooch_g`, the hand-feed bounds and the cap rule, the screw lid and the open jar, a feed in real time, and the hand-feed safety rules.
- §1, §2.1, §2.2, §6: pointers to §21.
- §18: vectors V22 to V26 (V26: hand feeds at the 50 g and 200 g totals, for QA). §19: three knobs. §20: three simplifications.

**v1.1 changes (2026-11-27).** No change to any stored variable, rate or state rule, so the golden traces (DIFF-01) are unchanged.
- §13: the `pleasantly_tangy` curve now falls to 0 at acid 0.80 (was 0.72).
- §13.1 (new): the smell check, a computable rule for "Try inspecting the surface".
- §14: the `surface` readout is a warning from the watch stage on. The old "ambiguous pairs" line is replaced by the inspect-to-smell rule. Rye `consistency` reads `airy_pasty`. Rye cracks stay through the collapse, with rye surface text. A risen starter in the fridge is described as risen.
- §14.2 (new): trait inputs.
- §15: rows for `window_sill` and `proofing_box`.
- §18: vector V21.

Conventions: grams, °C, seconds in data; rates below are written **per hour**, so multiply by `dt_s / 3600`. `clamp(x, a, b)` limits x to [a, b]; one-argument `clamp(x)` means [0, 1]. Rate thresholds such as `rise_rate > 0.02` are in ×/h. All functions are pure: `step(state, env, dt_s) -> state`. No engine calls, no hidden randomness.

**Domain:** `T_env` is clamped to [0, 40] °C before use. In-game locations only use 4 to 30 °C; the wider domain exists for fuzz tests, and every function below stays finite and non-negative in it.

---

## 1. State variables

**Stored** fields are saved. **Derived** fields are recomputed from stored fields and the environment, never saved.

| Name | Unit | Range | Kind | Meaning |
|---|---|---|---|---|
| `food` | 0..1 | 0..1 | stored | Fermentable food per gram of flour. 1 = fresh flour. |
| `food_at_feed` | 0..1 | 0..1 | stored | `food` right after the last feed. Used for phase detection. |
| `yeast` | relative | 0.001..1.5 | stored | Yeast population. 1 = ripe mature starter. |
| `lab` | relative | 0.001..1.5 | stored | Lactic acid bacteria population. |
| `acid` | 0..1 | 0..1 | stored | Total acidity, normalized. Approximate pH = 6.0 - 2.6 × acid (display only, **tuned**). |
| `rise` | × height | 1.0..3.0 | stored | Height divided by height right after the last feed. |
| `peak_rise` | × height | 1.0..3.0 | stored | Highest `rise` since the last feed. Also the streak line on the glass. |
| `peak_rate` | ×/h | 0..∞ | stored | Highest rise slope since the last feed. |
| `hooch` | 0..1 | 0..1 | stored | Liquid layer on top. 1 = about 1 cm. |
| `dryness` | 0..1 | 0..1 | stored | Surface skin (0.3) to crust (0.7). |
| `vigor` | 0..1 | 0.15..1 | stored | Culture strength (health). Multiplies growth and gas. |
| `vigor_at_feed` | 0..1 | 0.15..1 | stored | `vigor` at the last feed. Drives `recovering`. |
| `maturity` | 0..1 | 0..1 | stored | How established. Never decreases. |
| `starved_h` | weighted h | 0..336 | stored | Temperature-weighted hours since food ran out. Reset by a feed. |
| `mold_risk` | 0..1 | 0..1 | stored | Mold conditions. Watch 0.3, warning 0.5, mold 1.0. |
| `moldy` | bool | | stored | Latched when `mold_risk` reaches 1.0. Never cleared. |
| `temp_c` | °C | 0..40 | stored | Temperature of the starter itself. Lags the environment. |
| `since_feed_s` | s | ≥ 0 | stored | Time since the last feed. |
| `mass_g` | g | ≥ 0.001 | stored | Starter after the last action, hooch included. Changes only at feeds and other actions (§22.2). What is in the jar now is `jar_g(s)` (§23.2), which equals `mass_g` unless the jar ran over; the info line shows it (§21.1). |
| `culture_hydration` | % | 0..10000 | stored | Water ÷ flour of the culture, blended at each action. v1.2 feeds kept it within 40 to 200; free feeds (§22) can go anywhere, guarded at 10,000. |
| `flour_mix` | share per flour id | sums to 1 | stored | Flour composition of the culture, blended at each feed. |
| `feed_u` | 0..1 | [0, 1) | stored | The uniform draw made at the last feed (§17). |
| `feed_jitter` | × | 0.95..1.05 | stored | Per-feed rate multiplier, = 0.95 + 0.10 × `feed_u` (§17). |
| `rise_rate` | ×/h | | derived | d rise / dt from §7. No `prev_rise` needed. |
| `gas` | relative | | derived | Gas production (§7). Drives bubbles. |
| `state`, `rise_phase` | id | | derived | §12. |
| `smells` | map | | derived | §13. |

No rolling windows. All history lives in the scalar accumulators above.

## 2. Inputs

### 2.1 Feed (`FeedAction`)
`kept_g` (≤ `mass_g`; the sim's floor is a 0.001 g guard, the 5 g scrape is the UI's, §22.1), `flour_g` per flour id (any number of flours, or none), `water_g` (≥ 0), `hooch_choice` (`pour_off` or `stir_in`). An action with no flour is not a feed but goes through the same rule (§22.2). Ratio and hydration are derived: ratio = kept : Σflour : water, hydration = water ÷ Σflour × 100. A feed on a `moldy` starter is refused (no change). Since v1.3 any grams are valid to the sim (V34). Free feeding (6D) keeps only the physical limits of §22.1. The 6C bounds of §21.4 are retired (§22.10).

### 2.2 Environment
| Location | Temp °C | RH % | Source |
|---|---|---|---|
| `counter` | 22 | 50 | tuned (agreed with game-designer) |
| `warm_spot` | 26 | 40 | tuned |
| `window_sill` | 18 | 55 | tuned |
| `fridge` | 4 | 70 | tuned (typical home fridge) |
| `proofing_box` | 26, player-set 24..30 | 60 | tuned. The sim takes any value in 24..30; the dial step is a UI choice. Bakers aim for 24 to 26 °C (SCI §3). |

RH is a fixed per-location property, not a player control (game-designer R6).

| Cover | `cover_dry` | Container | `container_dry` |
|---|---|---|---|
| `loose_lid` | 0.35 | `classic_jar` | 1.0 |
| `cloth` | 1.0 | `wide_mouth_jar` | 1.3 |
| `tight_lid` | 0.05 | `ceramic_crock` | 1.0 |
| | | `fermentation_vessel` | 0.3 |

Covers and containers affect **only** `dryness` (and through it, mold speed, capped at +40%). All values are tuned. Container values were not exercised in the script, but they fall inside the tested range of the cover factor.

The 6B screw lid, closed short of snug so gas escapes, is `loose_lid`. `tight_lid` means sealed, and the game never seals a jar with a living starter in it. The lid off for minutes is not modeled (§21.5).

## 3. Temperature response

All rates use the starter's own `temp_c`, not the room.

```
CTMI(T; Tmin, Topt, Tmax) = 0 if T <= Tmin or T >= Tmax, else
  (T - Tmax)(T - Tmin)^2 / ((Topt - Tmin)[(Topt - Tmin)(T - Topt) - (Topt - Tmax)(Topt + Tmin - 2T)])

phi_y(T) = CTMI(T; 8, 27, 36)          yeast growth       sourced (SCI §2, Gänzle 1998)
phi_l(T) = CTMI(T; 3.5, 32.5, 41)      LAB growth         sourced (SCI §2, Gänzle 1998)
ferm(T)  = CTMI(T; -2, 34, 45) / CTMI(24; -2, 34, 45)       fermentation: food use, gas, acid, hooch   tuned
dec(T)   = 2.2^((T - 24)/10), times (45 - T)/11 above 34 C  decay: starvation clock, vigor loss, death  tuned
mold_t(T)= clamp(0.05 + 0.05 (T - 3), 0, 1.6) for T > 3, else max(0, 0.05 T/3)   mold conditions   tuned

temp_c <- temp_c + (T_env - temp_c)(1 - exp(-dt_h / 1.5))   starter warms or cools with a 1.5 h time constant
```

| T °C | 4 | 10 | 14 | 18 | 22 | 24 | 26 | 28 | 32 | 36 |
|---|---|---|---|---|---|---|---|---|---|---|
| phi_y | 0 | 0.03 | 0.23 | 0.53 | 0.82 | 0.93 | 0.99 | 0.99 | 0.73 | 0 |
| phi_l | 0.001 | 0.09 | 0.22 | 0.40 | 0.60 | 0.71 | 0.81 | 0.90 | 1.00 | 0.89 |
| ferm | 0.07 | 0.26 | 0.44 | 0.66 | 0.89 | 1.00 | 1.11 | 1.20 | 1.34 | 1.33 |
| dec | 0.21 | 0.33 | 0.45 | 0.62 | 0.85 | 1.00 | 1.17 | 1.37 | 1.88 | 2.11 |

**Why cardinal, not a plain Q10.** A single Q10 (about 2 to 3) fits 15 to 30 °C, but it fails at both ends. It has no optimum, so 35 °C would be the fastest setting, while yeast growth actually stops near 36 °C (Gänzle 1998). And it gives a fridge starter about a fifth of room-temperature activity, when real fridge starters keep for about a week per feed (SCI §3). The cardinal model (CTMI, Rosso et al. 1993) uses the published cardinal temperatures directly and gives zero growth outside them. Q10 is kept only for slow decay processes (starvation, loss of vigor), which do not stop at a growth minimum. The 1.5 h starter lag is a Newton-cooling estimate for about 200 g of paste in a glass jar (**tuned**).

## 4. Flour profiles

| Flour | `speed` | `acid` | `absorb` | `retain` | Observable difference |
|---|---|---|---|---|---|
| `white_bread` | 1.00 | 1.00 | 1.00 | 1.00 | Tallest smooth dome, mildest smell |
| `whole_wheat` | 1.20 | 1.35 | 1.12 | 0.85 | About 10% faster, sourer, tan with bran flecks, lower dome |
| `rye` | 1.35 | 1.70 | 1.25 | 0.65 | About 15% faster, sourest, rises least (about 1.65x), cracked or pitted top |
| `spelt` | 1.10 | 1.10 | 0.95 | 0.85 | About 8% faster, looser paste at the same hydration, lower dome |

Directions are sourced (whole grain is faster, rye adds acidity, rye holds gas poorly: SCI §5). Magnitudes are **tuned**. Mixes use the weighted average by `flour_mix`.

## 5. Hydration

```
h_eff     = culture_hydration / absorb
hyd_speed = clamp((h_eff/100)^0.6, 0.6, 1.2)
hyd_ret   = clamp((100/h_eff)^0.5, 0.6, 1.35)     stiffer paste traps more gas
hyd_acid  = clamp((100/h_eff)^0.3, 0.85, 1.2)     firm sourdough builds more total acid (SCI §4, Di Cagno 2014)
hyd_hooch = clamp((h_eff - 55)/45, 0, 1.6)        stiff starters make almost no hooch
```
v1.3: the rates read `h_eff` clamped to [1, 1000] (a numeric guard), and three factors act only outside 40 to 200%: `dry_f` below 40 (§22.4), `liq_f` and `thin_f` above 200 (§22.5).
Result (22 °C, 1:1:1): 60% peaks 6.9 h at 2.35x, 100% peaks 6.3 h at 2.18x, 125% peaks 6.1 h at 2.11x. Direction sourced, magnitude **tuned**.

## 6. Feeding (ratio as dilution)

Evaluated before the reset. q is the feed strength from §22.3 (1 for every v1.2 feed, 0 with no flour). Maturity first: if `peak_rise ≥ 1.5` and `vigor ≥ 0.6`, then `maturity += 0.01024 × w × (1 - maturity)`, where `w = q × min(2.5, log2(total / kept_g) / log2(3))` is the number of microbial generations this new feed buys, relative to a 1:1:1 feed (§9).
```
total       = kept_g + flour_g + water_g
p           = kept_g / total                               inoculum fraction
kept_flour  = kept_g × 100 / (100 + culture_hydration);  kept_water = kept_g - kept_flour
if stir_in:   kept_water += 5 × hooch × kept_flour / 100   (+5 hydration points per unit hooch; tuned)
food        = (kept_flour × food + flour_g) / (kept_flour + flour_g)
yeast, lab  = max(0.001, x × p)
acid        = acid × p
culture_hydration = min(10000, (kept_water + water_g) / (kept_flour + flour_g) × 100)
flour_mix   = flour-weighted blend;  mass_g = total
stir reset (every action): rise = 1, peak_rise = 1, peak_rate = 0, hooch = 0, dryness = 0
starved_h   = starved_h × (1 - q)                         v1.2: 0
mold_risk   = mold_risk × (0.3 + 0.7 × (1 - q))           v1.2: × 0.3 (never on a moldy starter: the feed is refused)
food_at_feed  = (1 - q) × food_at_feed + q × food;  vigor_at_feed = (1 - q) × vigor_at_feed + q × vigor
only if flour_g > 0: since_feed_s = 0;  feed_u, feed_jitter = rng draw (§17)
```
At q = 1 each line gives exactly the v1.2 value (written so that floats match too: `x × (0.3 + 0.7 × 0.0)` is exactly `x × 0.3`).
`pour_off` and `stir_in` both end with hooch = 0. `pour_off` has no other sim effect (journal only). Its grams leave the jar, so a scale reads `hooch_g` less (§21.3). The keep comes from what's left. `stir_in` adds a little water: at hooch 0.46 it raised culture hydration from 100.0 to 100.8% and changed the next peak by under 0.03 h (V20). Neither choice changes acid or flavor.
A small keep is simply a big dilution (1 g + 50 g flour + 50 g water peaks in about 18 h at 22 °C). v1.3: the sim clamps `kept_g` to [0.001, mass_g], a numeric guard, so `mass_g` always equals the scale; the 5 g scrape and the capacity (776.5 g since v1.4) are the UI's (§22.1). v1.4: the clamp's top is `jar_g` (§23.2), so a keep can't include paste that ran over.

## 7. Rate equations (per hour)

```
sf      = food / (0.03 + food)                      Monod food term
hunger  = max(0, 1 - sf × 1.03)                     0 while fed, 1 when food = 0
starving= food < 0.10
mat_f   = 0.7 + 0.3 × min(1, maturity / 0.5)
k       = vigor × speed × hyd_speed × feed_jitter × mat_f × dry_k          dry_k, liq_f, thin_f: §22.4, §22.5
inh_l   = max(0, 1 - (acid/0.95)^4)                 LAB stop near pH 3.8 (SCI §2)
inh_y   = max(0, 1 - (acid/1.15)^3)                 yeast more acid tolerant (SCI §2)

g_y = 0.405 × phi_y × k × sf × inh_y × (1 - yeast/1.5)
g_l = 0.540 × phi_l × k × sf × inh_l × (1 - lab/1.5)
d yeast = g_y × yeast - 0.012 × dec × yeast × hunger
d lab   = g_l × lab   - 0.006 × dec × lab × hunger

act     = (yeast + 0.6 lab) × ferm × sf × min(1, 0.5 + 0.5 vigor) × dry_k × thin_f
d food  = -0.16 × act × speed
gas     = (yeast + 0.35 lab) × ferm × sf × vigor × mat_f × dry_k  (0.35: LAB also make CO2, SCI §2)
d rise  = 0.45 × gas × retain × hyd_ret × liq_f × dry_k - 0.085 × (rise - 1) × (1 + 0.5 acid)
d acid  = (0.22 × lab × ferm × sf + 0.02 × lab × ferm × hunger) × acid_f × hyd_acid × (1 - acid) × dry_k
d starved_h = dec if starving, else dec × (1 - dry_f)          (a crumb can't reach its food, §22.4)
d hooch = 0.022 × ferm × hyd_hooch × hunger      only when starved_h > 6
d vigor = -0.0075 × dec                           if starving and starved_h > 8
        = +0.11 × (1 - vigor) × sf × min(1, phi_y + phi_l) × dry_k
          - 0.0075 × dec × (1 - dry_f) [only if starved_h > 8]  if not starving
d dryness = 0.045 × cover_dry × container_dry × (1 - RH/100) × (1 - dryness) × min(1.5, dec)
d mold_risk: see §10
```
**Per-step procedure** (simultaneous explicit Euler, `dt_h = 1/60`):
1. Clamp `T_env` to [0, 40]. If `moldy`, add 60 to `since_feed_s` and stop.
2. Evaluate every rate above from the **start-of-step** state, using the start-of-step `temp_c`. `starving` is also decided from the start-of-step `food`.
3. New value = old value + rate × dt_h, for every variable at once.
4. Clamp every variable to its §1 range.
5. If `mold_risk` ≥ 1.0, set `moldy = true`.
6. `peak_rise = max(peak_rise, rise)` (the new rise). `peak_rate = max(peak_rate, d rise)` (the rate from step 2, before clamping).
7. `temp_c = temp_c + (T_env - temp_c)(1 - exp(-dt_h / 1.5))`.
8. `since_feed_s += 60`.
A feed (§6) is applied between steps, at a grid point.

`acid_f` is the flour `acid` column. Every coefficient in this section is **tuned** so that §15 matches its sources.

## 8. Rise, peak, collapse, hunger, hooch (what the equations produce)

- Populations regrow from the inoculum. Gas tracks population, so rise accelerates. When food runs low, gas drops, the dome stops, and gas leaks out faster as acid weakens the gluten. That is the collapse.
- The peak comes about when food falls under 0.1. Higher ratios start from fewer cells, so they take longer: about 4 h extra per tripling of dilution at 22 °C (1:1:1 6.2 h, 1:4:4 10.5 h).
- After the collapse the starter settles near 1.0 to 1.2x. `hooch` starts about 6 weighted hours after food runs out, faster when warm and wet.

## 9. Acid, vigor, maturity, recovery

- **Acid** rises with LAB activity, faster with whole grain and stiff paste, and creeps up while starved. A 1:1:1 feed cuts it to a third.
- **Vigor** drops only after 8 weighted hours of starvation, at 0.0075 per weighted hour. It recovers while fed: a gap closes by about 55% per normal cycle. A floor of 0.15 means starvation alone never ends a starter.
- **Recovery** needs no special code: weak vigor means slower, lower rises, and each feed closes the gap. Results are in §15.
- **Maturity** never decreases. Stage thresholds (stage ids are an open decision for the director): young < 0.33, steady 0.33, mature 0.50, seasoned 0.83. Gain per qualifying feed is weighted by generations (`w` in §6), because community selection in backslopping happens per growth cycle and a bigger dilution buys more doublings (SCI §7; reasoning, low confidence, **tuned**). The weight is capped at 2.5 so huge dilutions can't be farmed. Days to steady, mature and seasoned from 0.2:

  | Routine | Steady | Mature | Seasoned |
  |---|---|---|---|
  | twice a day, 1:2:2 (reference) | 6 | 16 | 51.5 |
  | twice a day, 1:1:1 | 9 | 23 | 75.5 |
  | twice a day, 1:5:5 | 4 | 10.5 | 34.5 |
  | once a day, 1:5:5 | 8 | 21 | 69 |
  | once a day, 1:1:1 | 18 | 46 | 151 |

  Young to mature reflects real stabilization over about 2 weeks (SCI §7). "Seasoned" is a game label with no biological claim. Maturity does **not** affect mold.

## 10. Mold risk (fires only under its real causes)

The real causes are long unfed time at room temperature (no stirring, no fresh acidification, culture in decline) and a dry surface or crust (SCI §9). `mold_risk` models those **conditions**. It is not a hidden mold colony.
```
if starving and starved_h > 24:
    mult = min(2.2, mold_t(temp_c) × (1 + 0.4 × dryness))
    d mold_risk = 0.0070 × mult × (1 - 0.6 × mold_risk)
elif not starving and dry_f < 1:                 v1.3, the dry crumb (§22.4)
    d mold_risk = [0.0070 × mult × (1 - 0.6 × mold_risk) × (1 - dry_f) if starved_h > 24] - 0.02 × sf × dry_k
elif not starving:
    d mold_risk = -0.02 × sf
feed: mold_risk × (0.3 + 0.7 × (1 - q))     q = 1 for a full feed (§22.3)
moldy = true when mold_risk ≥ 1.0 (latched; feeds refused)
```
| Stage | `mold_risk` | What the player can notice |
|---|---|---|
| none | < 0.3 | Normal hunger signs only |
| watch | 0.3 to 0.5 | Faint `musty` note, always listed first. Dry skin if the cover allows it. Thick, darker hooch. Flat, no bubbles. |
| warning (`unhealthy`) | 0.5 to 1.0 | `musty` clear to strong, plus the above. Still fixed by one feed. |
| mold (`moldy`) | 1.0 | Fuzzy spots, optional pink or orange tint. Discard. |

**Guarantees** (all checked in the script):
- No accrual in the first 24 weighted starved hours. A once-a-day feeder never accrues any risk at 22 to 24 °C.
- The 2.2 multiplier cap guarantees at least 60 h from warning to mold (exact bound 60.6 h), and at least 77 h from watch to mold (bound 77.7 h), at any temperature in the domain. Measured: 60.6 h at 35 °C, cloth, 30% RH. Tests should assert ≥ 59 h and ≥ 76 h.
- The fridge (`mold_t` = 0.06) reaches only 0.12 to 0.15 in 14 days.
- Warning signs never include fuzz or pink, orange or red color. Those appear **only** in `moldy`, because in real life they mean discard (SCI §9).
- All mold timings are **tuned**. Real mold timing is not predictable (SCI §9).

## 11. Dryness

A skin forms on an undisturbed surface: fast under `cloth` in dry air, slowly under `loose_lid`, almost never under `tight_lid`. A feed resets it to 0. Thresholds: skin 0.3, crust 0.7. At the counter, a cloth gives skin in about 0.8 days and crust in 2.6 days. A loose lid gives skin in 2.2 days. **Tuned.** Direction sourced: dried crust is where discoloration and mold show up first (SCI §9).

## 12. State derivation

### 12.1 Rise phase (always computed, exposed as `rise_phase`), first match wins
1. `hungry`: food < 0.10 and (rise ≤ 1 + 0.5 × (peak_rise - 1) or peak_rise < 1.15)
2. `freshly_fed`: since_feed_s < 3600 and rise < 1.05
3. `at_peak`: rise ≥ 0.94 × peak_rise and rise > 1.15 and peak_rate > 0 and rise_rate < 0.2 × peak_rate
4. `collapsing`: rise_rate < 0 and rise < 0.94 × peak_rise
5. `developing`: rise < 1.15
6. `near_peak`: rise_rate < 0.75 × peak_rate or food < 0.25 × food_at_feed
7. `active`: otherwise

### 12.2 State (the one word in the status pill), first match wins
| # | State | Rule | Safety tier |
|---|---|---|---|
| 1 | `moldy` | `moldy` latched | discard |
| 2 | `unhealthy` | mold_risk ≥ 0.5 | warning, fixable by feeding |
| 3 | `dormant` | ferm(temp_c) < 0.30 (below about 11 °C), or dry_f < 0.5 (effective hydration under 30%, §22.4), or starved_h ≥ 60 | calm |
| 4 | `hungry` | rise_phase = `hungry` | calm |
| 5 | `recovering` | vigor < 0.6 or vigor_at_feed < 0.75 | calm |
| 6 | rise phase | `freshly_fed`, `developing`, `active`, `near_peak`, `at_peak`, `collapsing` | calm |

`dormant_cause` (derived): `cold` if ferm(temp_c) < 0.30, else `dry` if dry_f < 0.5 (v1.3), otherwise `starved`. Cold wins, then dry. Copy uses it to pick `_COLD`, `_DRY` or `_STARVED` lines (`dry` accepted in D-116). It is null unless the state is `dormant`. When `moldy`, both `rise_phase` and `dormant_cause` are null.

Typical day at 22 °C after a 1:1:1 feed: freshly_fed 0 to 0.3 h, developing to 1.0 h, active to 4.9 h, near_peak to 6.1 h, at_peak to 7.5 h, collapsing to 12.8 h, hungry after that. Counter neglect: dormant from 3.1 days, unhealthy from 4.5 days, moldy at 8.9 days.

## 13. Smell model

Final descriptor list: the vision seed list, unchanged. `wet_flour`, `mildly_fruity`, `fresh_yeasty`, `yogurt`, `pleasantly_tangy`, `strongly_acidic`, `alcohol`, `acetone`, `cheesy`, `musty`.
```
p     = clamp(1 - food / food_at_feed, 0, 1)     share of this feed's food used (p = 1 when food_at_feed = 0, as in the seed state)
gas_n = clamp(gas, 0, 1)
tri(x; a, b, c) = rises 0 to 1 from a to b, falls to 0 at c
wet_flour        = clamp(1 - p/0.3)
mildly_fruity    = 0.9 × gas_n × tri(p; 0.05, 0.3, 0.7)
fresh_yeasty     = gas_n × clamp(yeast/0.5)
yogurt           = tri(acid; 0.25, 0.45, 0.70) × clamp(0.3 + gas_n)
pleasantly_tangy = tri(acid; 0.40, 0.58, 0.80)      v1.1: was 0.72
strongly_acidic  = clamp((acid - 0.66)/0.15)
alcohol          = (0.8 × clamp(starved_h/10) + 0.2 × hooch) × dry_k       v1.3: × dry_k (§22.9)
acetone          = clamp((starved_h - 14)/24) × dry_k
cheesy           = clamp((0.33 - maturity)/0.13) × (0.5 + 0.5 gas_n)
musty            = 0 if mold_risk < 0.3, else max(0.2, clamp((mold_risk - 0.2)/0.5))
cold damping: every intensity except musty × clamp(0.35 + 0.65 × ferm(temp_c))
moldy: {musty: 1.0} only
```
`musty` is exempt from cold damping on purpose. It is the warning sign, so it shows and comes first whenever `mold_risk ≥ 0.3`, at any temperature (game rule; real cold does mute smells, SCI §6).
Display the top 3 with intensity ≥ 0.15. `musty`, when present, is always listed first, and no "everything is faint" rule may hide it. Ties sort by the vision.md descriptor order (`wet_flour` first, `musty` last). Words: faint 0.15 to 0.35, clear 0.35 to 0.7, strong ≥ 0.7.

Primary descriptor over a 1:1:1 cycle at 22 °C (script): wet_flour 0 to 2 h, fresh_yeasty 2 to 3.5 h, yogurt 3.5 to 5.5 h, pleasantly_tangy 5.5 to 17 h (peak, collapse and the first hours of hunger), alcohol from about 17 h, acetone and alcohol trade the lead from about 48 h, strongly_acidic from about 72 h, musty from the watch stage on.

**Why the tangy curve changed in v1.1.** With the old end at 0.72, `pleasantly_tangy` and `strongly_acidic` both sat near 0.2 at acid 0.69 to 0.71. That is where a rye or stiff starter sits at its peak, still fed, before any alcohol. So the sourest flour smelled "very faint" at its peak: rye 60% for 3.7 h, rye 100% for 1.5 h (script). Real ripe starters smell clearly sour at peak (SCI §6). With the end at 0.80, the two curves cross at 0.38 ("clear"), and those troughs are gone. V1's smell sets are unchanged. The white 1:1:1 primary hands over from tangy to alcohol at 16.8 h instead of 15.7 h.

| State | Typical set from the script (22 °C) |
|---|---|
| freshly_fed | wet_flour strong, fresh_yeasty faint |
| developing, active | wet_flour fading; fresh_yeasty, mildly_fruity, yogurt |
| near_peak, at_peak | pleasantly_tangy, fresh_yeasty, yogurt |
| collapsing | pleasantly_tangy, alcohol |
| hungry | pleasantly_tangy and alcohol at first, alcohol leads from about 17 h, acetone after about a day, strongly_acidic after about 2 days |
| dormant (cold) | faint: alcohol, pleasantly_tangy, acetone |
| dormant (neglect) | alcohol, acetone, strongly_acidic |
| recovering | wet_flour longer, then yogurt and tangy (a slower version of the rise phases) |
| unhealthy | musty first, then strongly_acidic, alcohol or acetone |
| moldy | musty only. Copy: don't sniff closely, discard. |
| young (maturity < 0.33) | cheesy added to any rising or hungry set |

### 13.1 Smell check: when the nose can't tell

This is the rule behind ux §9's "Try inspecting the surface" (`SMELL_TRY_INSPECT` and `_BTN`). `smell_check(state, env)` returns `check` and `faint_cause`. It is pure and reads only the §13 intensities and `temp_c`. First match wins:

| # | `check` | Rule | What the smell card does |
|---|---|---|---|
| 1 | `""` | `moldy` | Nothing new. Smell is locked while moldy (D-043), and the moldy card says discard. |
| 2 | `musty` | `musty` > 0, which is exactly `mold_risk` ≥ 0.3 (watch stage or worse) | The musty card as today. Its meaning line never fades and already says to check the surface. Add the Inspect button. **Never** add the "Hard to say" line here, because it would soften a warning. |
| 3 | `faint` | every descriptor except `musty` is below `SMELL_FAINT_MAX` = 0.30, after cold damping | Add "Hard to say. Try inspecting the surface." and the Inspect button. |
| 4 | `""` | otherwise | Nothing. |

- The Inspect button always opens `surface`. That is the one view that shows what a nose can't settle: fuzz or color (mold, so discard), hooch and how dark it is (hunger, and for how long), skin or crust (neglect), and a dome or a sunken top (where it is in the cycle).
- `faint_cause`, only when `check` is `faint`: `cold` when ferm(temp_c) < 0.30 (the §12.2 cold test, below about 11 °C), otherwise `mild`.
- The `SMELL_FAINT_*` lines talk about the cold, so they are true only for `cold`. A `mild` result is a cool or early rise at room temperature. It needs words that don't mention cold (narrative-designer's call: new lines, or the strongest descriptor's own lines). game-copy §5.1's faint rule uses the same 0.30 cut but shows the cold lines at any temperature. At 18 °C that happens for about 1.5 h in every 1:1:1 cycle.

**Why this rule (science).**
- A musty smell can come from mold, but a nose can neither confirm nor rule out mold. Fuzz or color, seen by looking, decides (SCI §1, §9.1). Musty, then look, is the real habit. It matches the `warning_signs` "Look first" route (D-027).
- Cold starters give off less smell, because fewer volatile compounds reach the air at lower temperatures (SCI §6, medium). The §13 cold damping is the game's version, and its size is **tuned**. In the fridge, the surface (hooch, skin) carries the information.
- Early in a rise the smell is mild and mixed: flour, a little yeast, fruit, yogurt (SCI §6). Then the dome and bubbles say more than the nose. The 0.30 cut is **tuned**.

**Safety.** Rule 2 comes before rule 3, and `musty` is never cold-damped. So any starter at the watch stage or worse gets `musty`, never `faint`, at any temperature, and no warning ever reads "hard to say". From the watch stage on, the `surface` readout is a warning that states the check rule (§14).

**Where it fires** (script, v1.1, `feed_u` 0 to 1):

| Scenario | `check` |
|---|---|
| 1:1:1 at 22 to 30 °C, 48 h | none |
| `window_sill`, 1:1:1 | `faint` (`mild`) from 2.3 to 4.0 h after the feed, while `active` |
| Larger ratios, 18 to 30 °C | `faint` (`mild`) for 0.2 to 5 h early in the rise, for example 1:5:5 at 22 °C from 5.2 to 5.7 h |
| Fed, then straight into the fridge | `faint` (`cold`) from 2.3 h. After about 3 days, alcohol and tang reach 0.30 and it stops. |
| Unfed at the counter | `musty` from the watch stage (75.7 h) until `moldy`. Never `faint`. |
| `moldy` | none |

## 14. Inspection readouts

Readout keys are proposals; narrative-designer may key copy by state instead, as long as the observation never claims something the variables below don't show. Thresholds come from the script's curves; the readout functions themselves are not coded yet. "rising" means rise_rate > 0.02 ×/h, "falling" means rise_rate < -0.02 ×/h. Within each kind and each line, the **first match wins**.

| Kind | Reveals | Keys in first-match order |
|---|---|---|
| `bubbles` | gas, rise_phase | 1 `none`: gas_n < 0.05 and state is hungry, dormant or unhealthy, and rise < 1.1 (v1.1: a risen starter keeps its bubbles even when cold). 2 `popped_craters`: rise_phase is collapsing or hungry. 3 `large_at_top`: rise_phase is near_peak or at_peak. 4 `few_tiny`: rise < 1.15. 5 `many_small`: otherwise. |
| `consistency` | h_eff, acid, phase | 1 `stiff_dough`: h_eff < 75. 2 `slack_soupy`: rise_phase is collapsing or hungry, or state is dormant (starved) or unhealthy, with acid ≥ 0.66. 3 `airy_webby`: rise_phase is active, near_peak or at_peak. 4 `loose_batter`: h_eff ≥ 110. 5 `thick_batter`: otherwise. Cold dormant: `firm_cold` replaces 3 to 5. **v1.3 (accepted, D-116):** `dry_crumb` comes first, before rule 1, when dry_f < 0.5 (`Sim.dry_factor()`, the same test as `dormant` (`dry`), but read whatever the state: a crumb in the fridge is `dormant` (`cold`) and one at mold_risk ≥ 0.5 is `unhealthy`, and both are still crumbs). It means a dry, floury crumb with no bubbles. `watery` comes after rule 2 and before rule 3 when h_eff ≥ 250 (thin as a pouring batter; it holds few bubbles). Both also win over `firm_cold` (§22.9). **Rye (v1.1):** when the rye share is ≥ 0.5 (the `surface` `cracked` test), `airy_pasty` replaces `airy_webby`, and copy for near_peak, at_peak and collapsing must not mention strands, stretch or a web. Rye has little functional gluten, so a rye starter rises as a bubbly paste, not a stretchy web (SCI §5). |
| `height` | rise, rise_rate, peak_rise | level: `at_mark` < 1.1, `a_little` < 1.5, `nearly_doubled` < 1.85, `doubled` < 2.4, `more_than_doubled` ≥ 2.4. trend: `rising`, `falling`, else `steady`. `streak_line` when peak_rise - rise ≥ 0.2. |
| `surface` | rise_phase, hooch, dryness, mold_risk, flour_mix | shape: 1 `fuzzy_spots` if moldy. 1b `crumbly` (accepted, D-117) when dry_f < 0.5, in every state, the same test as `dry_crumb`: a dry, floury crumb. 2 rye cracks (v1.1): rye share ≥ 0.5, rise ≥ 1.3 and state not `unhealthy`: `sunken_cracked` if rise_phase is collapsing or hungry, else `cracked`. 3 `sunken`: rise_phase collapsing. 4 `flat_bubbly`: at_peak. 5 `domed`: rising and rise ≥ 1.3. 6 `smooth_flat`. hooch (separate line): `hooch_dark` if hooch ≥ 0.8, or hooch ≥ 0.1 with mold_risk ≥ 0.3; `hooch_layer` ≥ 0.4; `hooch_thin` ≥ 0.1. skin (separate line): `crust` ≥ 0.7, `skin` ≥ 0.3. |
| `development` | maturity, vigor, vigor_at_feed | stage: young, steady, mature, seasoned (§9). strength: `strong` vigor ≥ 0.85, `steady` ≥ 0.6, `weakened` below. **Only these.** The sim keeps no record of past rises, so development can't report "how reliable recent rises were". |

**`surface` from the watch stage on (v1.1).** When `mold_risk` ≥ 0.3 and the starter is not moldy, the `surface` readout is a warning (`is_warning` true), whatever the state. Its meaning line states the check rule: fuzz, or pink or orange color, means discard, and none means feed (`INSPECT_SURFACE_UNHEALTHY_MEAN` already says this). The observation lines stay as they are. Before v1.1, `surface` was a warning only at `unhealthy` or with `hooch_dark`. A stiff (60%) whole wheat or rye starter makes almost no hooch, so at the watch stage it read "Flat and still. Run down after a long wait." right after a musty smell (script: 75.5 h unfed, surface `smooth_flat` and `skin`, not a warning).

**Rye cracks (v1.1).** The jar shows cracks exactly when the `surface` shape is `cracked` or `sunken_cracked`: rye share ≥ 0.5, rise ≥ 1.3, and not `moldy` or `unhealthy`, so a warning always reads on its own. Cracks stay through the collapse. Before v1.1, `sunken` came first, so a rye starter lost its cracks for the whole collapse (4.6 to 4.8 h after a 1:1:1 or 1:5:5 feed) and got them back once `hungry` while rise was still ≥ 1.3 (for up to 3.6 h). Cracks that vanish and come back are not physical.
- **Science.** Bakers agree that a rye starter's top cracks as it expands and that cracks mark ripeness, and that past its peak a starter sinks to a concave top ([RYE] forum and blog reports, low authority, consistent). No source says whether the cracks close when it starts to fall. Rye has little functional gluten (SCI §5), so the cracks are splits in a paste that has no elastic web to pull them shut. They should stay as it sinks, getting shallower as the paste slumps. That is my reasoning, **low** confidence. The jar may soften the cracks as rise falls toward 1.3 (art and T2's call), but they appear and disappear only at this rule.
- **Text,** whenever the shape is `cracked` or `sunken_cracked`, chosen by `rise_phase`:

  | rise_phase | Observation key | Status | Suggested words (narrative's call) |
  |---|---|---|---|
  | active, near_peak | `INSPECT_SURFACE_RISING_RYE_OBS` | new | "No dome. The top is opening into cracks as it rises." |
  | at_peak | `INSPECT_SURFACE_AT_PEAK_RYE_OBS` | exists | "A low top, cracked and pitted with bubbles." |
  | collapsing, hungry | `INSPECT_SURFACE_SUNKEN_RYE_OBS` | new | "The cracked top has sunk a little, and the cracks are softening." |

  Meaning lines stay as they are, by state. Today a rising rye starter reads "Domed, with bubbles stretching the top" while the jar shows cracks. A collapsing one reads "The dome has sunk in the middle", but rye never domed.

**Risen, then into the fridge (v1.1).** Feeding, leaving it out for 2 to 4 h, then moving it to the fridge is a common routine. The starter is `dormant` (cold) within about 2 h but stays at 1.3x to 1.9x for 12 h or more: for white flour after 4 h out, it is 1.90x at 2 h and 1.45x at 12 h in the fridge (script). The `dormant` keys say "Barely above the band, and not moving", "Flat and still", and "The cold keeps it low". Rule: while `dormant` with rise ≥ 1.1, observation keys follow `rise_phase` (like `recovering`), and the meaning line is one shared new key, `INSPECT_ANY_DORMANT_RISEN_MEAN`, for example "The cold has paused it partway. It will sink slowly while it rests." At rise < 1.1 the `dormant` keys stay. A starved `dormant` is always near 1.0x, so it is unaffected.

`recovering` overlaps every rise phase (§12.2). Recovering readouts must follow `rise_phase` (flat when freshly fed, domed when rising), with a "weaker than usual" note. A fixed "modest rise" line would be wrong right after a feed.

What young vs mature looks like in the sim: a young starter (maturity 0.2) peaks a little later and lower (6.7 h at 1.95x vs 6.2 h at 2.18x, 1:1:1 at 22 °C) and smells cheesy. Its rises are **not** more variable: tested jitter of ±15% moved its peak only 6.3 to 7.0 h. Copy must not claim young rises "vary".

**Inspect to smell (ux §10's "Smell it" button).** This is the reverse of §13.1: states that look alike but smell different. `freshly_fed` and `dormant` are both flat, but one smells of wet flour and the other of alcohol or acetone. `dormant` and `unhealthy` differ by `musty`. A `young` starter smells `cheesy`, a `weakened` one doesn't. Smell does not settle `near_peak` vs `at_peak` or `collapsing` vs `hungry`: `height` does (the trend and the streak line). **The button is dropped** (ux-design §20), because the status pill already names the state. If it ever returns: show it on a `height`, `bubbles` or `surface` result when rise < 1.1, |rise_rate| ≤ 0.02 and the starter is not moldy, and on `development` when the stage is `young` or the strength is `weakened`.

### 14.1 Event and copy thresholds

For game-designer's triggers and narrative-designer's words. All are **tuned**.

| Name | Rule | Basis |
|---|---|---|
| `RISE_NOTICEABLE` | rise ≥ 1.25, crossed upward after a feed | Clearly above the band. 1:1:1 at 22 °C: about 1.6 h; after 14 d in the fridge: about 7 to 8 h (interpolated from V2 and V7 checkpoints). |
| `HOOCH_VISIBLE` | hooch ≥ 0.10 | Same as `hooch_thin`. Counter: about 17 h after a 1:1:1 feed. Fridge: about day 7. |
| `HOOCH_DARK` | hooch ≥ 0.8, or hooch ≥ 0.1 with mold_risk ≥ 0.3 | Hooch darkens the longer it sits (SCI §8). |
| Peak words (OD-E2) | `SMALL` < 1.5, `NEAR` 1.5 to 1.85, `DOUBLE` 1.85 to 2.4, `BIG` ≥ 2.4, from `peak_rise` | Normal 1:1:1 (2.1 to 2.25x) must read "doubled", per King Arthur. The proposed 2.2 edge sat right on it. 1:5:5 (2.5x) reads `BIG`, rye (1.66x) `NEAR`, whole wheat and spelt (1.91x) `DOUBLE`. |
| `first_double` | peak_rise ≥ 1.85 | Recommend this over 2.0, so the milestone never disagrees with the "doubled" words. |
| Peak time | the moment `rise` reaches `peak_rise` (the cycle maximum) | `at_peak` starts 0.05 to 0.15 h earlier. §18 gives both. |
| `big_bubble` | at the step where rise_phase enters `near_peak`, if `feed_u` ≥ 0.85 | Deterministic, so the sim (not an event RNG) produces the bubble: 15% of cycles, the most vigorous ones. Replaces mechanics' event-side RNG. |
| `back_to_strength` | rise reaches 0.85 × a reference peak in a cycle with vigor_at_feed ≥ 0.75 | The reference (the last peak_rise from a cycle with vigor_at_feed ≥ 0.75) is a game-layer field; the sim doesn't store it. Without the vigor gate, it fires on the first recovering feed (72 h away gives 88% of normal while the pill still says Recovering). |
| `warm_and_quick` | peak time ≤ 0.85 × the forecast for the same feed at 22 °C | The sim's peak-time ratio at 26 / 28 / 30 °C is 0.80 / 0.76 / 0.73, nearly the same for 1:1:1 and 1:5:5. The proposed 0.75 never fires at warm_spot, and comparing with the last counter peak mixes in ratio changes. |
| Memorial `{days}` | days since the last feed with temp_c ≥ 11 °C (not cold dormant) | Fridge days are not mold days. Minimum in-game value: 6 days (proofing box at 30 °C). |

### 14.2 Trait inputs (P1)

Traits change wording only (D-022). Their rules belong to progression §5. What the sim side guarantees:
- **No randomness and no sim rates.** Every trait input comes from the player's actions and the environment, so the same history gives the same trait.
- **Count warm and cool hours from the place's set temperature** (`EnvironmentState.temperature_c`), not from the starter's `temp_c`. In IEEE doubles (GDScript `float` too), `temp_c` approaches a place's temperature but stops a few units in the last place short of it (script):

  | Move | `temp_c` after 200 h | Test |
  |---|---|---|
  | counter to `window_sill` (18 °C) | 18.00000000000016 | `≤ 18` is never true |
  | fridge to `window_sill` | 17.99999999999984 | `≤ 18` is true at once |
  | counter to `proofing_box` at 24 °C | 23.99999999999984 | `≥ 24` is never true |

  With `temp_c`, the same place would count or not depending on where the jar came from. If `temp_c` must be used, test ≥ 23.5 and ≤ 18.5 instead.
- **Science check on the attitudes.** Warm starters do run faster and cool ones slower (SCI §3), neglected mature starters do recover (SCI §8), and a new flour or place does change how a starter behaves (SCI §5). Copy may describe what the starter does under those conditions. It must never say the trait causes it.

## 15. Calibration table

Script run, jitter 1.0, mature (maturity 0.6), `white_bread` 100%, `loose_lid`, unless noted.

| Scenario | Model result | Target | Basis |
|---|---|---|---|
| 1:1:1 at 24 °C | peak 5.5 h, 2.21x | 4 to 6 h at about 25.5 °C, "doubled" | sourced: King Arthur 2025 (SCI §3) |
| 1:2:2 at 24 °C | 7.3 h, 2.40x | peak between 4 and 8 h at 25.5 °C | sourced: same test |
| 1:4:4 at 24 °C | 9.2 h | peak between 8 and 12 h at 25.5 °C | sourced: same test |
| 1:5:5 at 24 °C | 9.8 h, 2.54x | about 10 h at about 24 °C (with 30% rye) | sourced: Perfect Loaf (SCI §3) |
| 1:1:1 at 22 °C | 6.0 to 6.3 h, 2.18x | 4 to 6 h (design ask) | tuned; 6 h is the fastest honest value |
| 1:2:2 / 1:5:5 / 1:10:10 at 22 °C | 8.3 / 11.15 / 13.3 h | 6 to 9 / 9 to 13 / none | tuned (game-designer R1) |
| 1:50:50 at 22 / 24 °C | 18.4 / 16.1 h | peaks within 24 h | tuned |
| 1:1:1 at 18 / 20 / 28 / 32 / 35 °C | 8.7 / 7.2 / 4.7 / 4.55 / 5.1 h | slower when cool, a plateau then slowdown above about 32 | direction sourced (Gänzle 1998), times tuned |
| Hungry after 1:1:1 at 22 °C | 12.4 to 12.8 h | ready to feed again after about 12 h | sourced: King Arthur 2025 |
| Hooch visible (≥ 0.1), counter | 17.6 h | "thin sheen" when hungry | tuned |
| Fed, then into the fridge | food out on day 3 to 4, hooch on day 7, vigor 0.64 at 14 days | weekly fridge feeding works | direction sourced (Perfect Loaf), tuned |
| Neglect at counter, loose lid | dormant 3.1 d, watch 3.1 d, unhealthy 4.5 d, mold 8.9 d | floors: unhealthy ≥ 4 d, mold ≥ 7 d, warning to mold ≥ 72 h, watch to mold ≥ 96 h | tuned (game-mechanics §9) |
| Neglect, counter cloth / tight lid | unhealthy 4.15 / 4.8 d, mold 8.2 / 10.0 d | as above | tuned |
| Neglect, warm_spot loose / cloth | 3.5 / 3.3 d, mold 7.1 / 6.6 d (gap 85 / 80 h) | gap ≥ 48 h in the worst combination | tuned |
| Neglect, 35 °C cloth, 30% RH | unhealthy 2.3 d, mold 4.8 d (gap 60 h) | gap ≥ 48 h | tuned |
| Neglect, window_sill | unhealthy 5.8 d, mold 11.4 d (gap 135 h) | | tuned |
| `window_sill` (18 °C), 1:1:1 / 1:2:2 / 1:5:5 / 1:10:10 | peaks 8.6 to 8.8 / 11.5 to 12.1 / 15.7 to 16.6 / 18.9 to 20.1 h at 2.04 to 2.06 / 2.17 to 2.20 / 2.25 to 2.29 / 2.28 to 2.32x. Hungry from 15.2 / 18.2 / 22.3 / 25.5 h | "Cooler means slower. Fits a once-a-day schedule" (mechanics §3.1) | direction sourced (SCI §3), times tuned |
| `window_sill`, once a day, 14 d | 1:5:5: min vigor 1.00, mold 0, never recovering. 1:1:1: min vigor 0.98 | thrives | tuned |
| `proofing_box` at 24 / 26 / 28 / 30 °C, 1:1:1 | peaks 5.4 to 5.6 / 4.9 to 5.1 / 4.6 to 4.8 / 4.5 to 4.6 h at 2.20 to 2.24x | faster when warmer, flattening near 30 | direction sourced (SCI §2, §3), times tuned |
| `proofing_box` at 24 / 26 / 28 / 30 °C, 1:5:5 | peaks 9.6 to 10.1 / 8.7 to 9.2 / 8.2 to 8.7 / 8.1 to 8.5 h | | tuned |
| `proofing_box` at 30 °C, 14 d | once a day 1:1:1: min vigor 0.67, shows `recovering`, peaks fall to 1.83x. Once a day 1:5:5: min vigor 0.82, never recovering. Twice a day 1:1:1: 0.93 | too warm for the ratio: rises and falls fast, weakens. A bigger ratio or a cooler spot fixes it | direction sourced (SCI §8, medium), tuned |
| Neglect, `proofing_box` at 24 / 26 / 28 / 30 °C, loose lid, 60% RH | unhealthy 4.05 / 3.64 / 3.29 / 3.01 d. Mold 8.1 / 7.35 / 6.7 / 6.2 d. Warning to mold 98 / 89 / 82 / 76 h. Watch to mold 127 / 116 / 106 / 99 h | gap ≥ 72 h, watch to mold ≥ 96 h. The L-4 and L-5 floors (4 d, 7 d) are for the counter. 28 and 30 °C go under both (`warm_spot` already goes under the 4 d one) | tuned |
| Away 24 h, then feeds every 12 h | first peak 2.12x (98% of normal) | ≥ 85% on feed 1 | tuned (R3) |
| Away 72 h | recovering on feed 1 (1.91x, 9.4 h), normal by feed 2 to 3 | ≤ 2 feeds | tuned (vision) |
| Unhealthy (5 d), then fed | out of unhealthy at once; feed 1 at 1.71x, 12 h; normal by feed 3 | ≤ 3 feeds | tuned (R3) |
| Fridge 14 d, then fed | recovering on feed 1 (1.90 to 1.92x at 13.5 to 14.1 h, with the warm-up lag); normal on feed 2 (2.06x) | 1 to 2 feeds | sourced direction (King Arthur 2023), tuned |
| Once a day, 1:1:1, 14 d at 22 / 24 °C | min vigor 0.89 / 0.83, mold 0 | "thrives" | vision |
| Three feeds 3 h apart, before peak | next peak 10.5 h instead of 6.3 h | visibly weaker (R7) | tuned |

## 16. Offline catch-up

- **Step:** fixed 60 s explicit Euler on a grid aligned to Unix time (tech-architect's design). Live play and catch-up take identical steps. Feeds and environment changes apply at the last grid point at or before the action.
- **Invariant:** one long catch-up equals any split into short ones **exactly**. Checked: 5 days split at random points (1 s to 2 h) gave a max abs difference of 0.0 on every field.
- **Accuracy:** 60 s vs 10 s steps: same peak time (to 0.01 h), peak height within 0.001, state change times within 0.02 h. 300 s steps would also work (within 0.15 h), but 60 s is cheap.
- **Cost:** 10 days (14,400 steps, with state derivation every step) took 0.12 s in CPython on the Mac. GDScript should be the same order of magnitude; phone numbers are an estimate until measured. No analytic shortcut needed.
- **14-day cap:** simulate 14 days, then hold the state and jump the clock (D-013). On the counter, that is moldy long before the cap. In the fridge, it understates weakening after very long absences (real fridge starters left 8 weeks need 2 or more days of feeds, SCI §3), but they stay recoverable, which matches biology. Accepted, with the narrative flag in Open decisions.
- **Stability:** the largest rate times dt is about 0.01 per step. No stiffness. Clamp to ranges after every step.

## 17. Randomness

One draw per feed, and only when flour goes in (v1.3: water, a pour-out or a stir draws nothing, §22.2): `feed_u = rng.randf()` in [0, 1) from the passed-in seeded `RandomNumberGenerator` (never `randfn`), stored. `feed_jitter = 0.95 + 0.10 × feed_u` scales growth and shifts peak times by up to ±0.5 h. `big_bubble` reuses `feed_u` (§14.1), so it needs no RNG of its own. Nothing else is random: mold onset, smells, the smell check (§13.1), readouts and trait inputs (§14.2) are deterministic. Every test vector below holds for every seed.

## 18. Test vectors (golden tests)

Fixture `MATURE`: start from the stored defaults (food 0.05, yeast 0.9, lab 0.95, acid 0.85, rise 1.15, peak_rise 2.2, peak_rate 0.5, vigor 1, vigor_at_feed 1, maturity 0.6, mass 100 g, 100%, white_bread, temp_c 22, everything else 0). Feed 50 g + 50 g flour + 50 g water, then run 12 h at `counter` with a `loose_lid`. Unless noted, a vector feeds `MATURE` with 50 g kept at the stated ratio (10 g kept for ratios above 1:2:2), white_bread 100%, loose lid, and sets temp_c to the test temperature before feeding.

**Reading the table:**
- "Peak" is the max-rise time (§14.1). "at_peak" is the start of that phase, 0.05 to 0.15 h earlier.
- Stated ranges already cover jitter 0.95 to 1.05. Add ±0.3 h on times and ±0.05 on rise for float drift.
- "About X" means X ± 5%, plus the drift allowance.
- **Conversion feeds** (V5, V6): from `MATURE`, three feeds 12 h apart at 22 °C, each 50 g kept + 50 g of the test flour + water for the test hydration. The test feed is a fourth, identical feed, and t = 0 is that feed.
- Every row is **tuned**, except where a sourced target is named in §15.

| ID | Inputs | Expected |
|---|---|---|
| V1 | 1:1:1, 24 °C, 48 h | at_peak 5.3 to 5.5 h; peak 5.4 to 5.6 h at 2.20 to 2.22x. 2 h: active, 1.37 to 1.38. 4 h: active or near_peak, 1.87 to 1.92. 8 h: collapsing, about 1.94. 12 h: collapsing or hungry, about 1.60. 24 h: hungry, 1.16, hooch yes, smell set {alcohol, pleasantly_tangy, acetone} with alcohol first. 48 h: hungry, 1.01, set {acetone, alcohol, strongly_acidic}. Mold stage none throughout. |
| V2 | 1:1:1 at 20, 22, 28 °C | at_peak 7.0 to 7.2 / 6.0 to 6.2 / 4.5 to 4.7 h; peak 7.1 to 7.4 / 6.1 to 6.3 / 4.6 to 4.8 h at 2.12 / 2.17 / 2.23x. Order 28 < 24 < 20 for the same seed. 28 °C at 48 h: dormant (starved). |
| V3 | 1:5:5 and 1:10:10, 24 °C | at_peak 9.5 to 10.0 h and 11.3 to 12.0 h; peak 9.6 to 10.1 h (2.52 to 2.55x) and 11.4 to 12.1 h (2.57 to 2.60x). Later than V1 by 3.9 to 4.6 h and 5.8 to 6.6 h. |
| V18 | 1:2:2, 22 °C | at_peak 8.0 to 8.4 h; peak 8.1 to 8.5 h at 2.34 to 2.36x. |
| V19 | 1:5:5, 22 °C | at_peak 10.75 to 11.4 h; peak 10.85 to 11.5 h at 2.47 to 2.50x. |
| V4 | 1:50:50 (2 g kept), 24 °C | peaks 15.6 to 16.7 h, 2.60 to 2.64x. Yes, within 24 h. |
| V5 | rye, whole_wheat, spelt, 1:1:1, 22 °C, after 3 conversion feeds at 12 h | peaks 5.1 to 5.3 / 5.5 to 5.7 / 5.5 to 5.8 h at about 1.66 / 1.91 / 1.91x. Acid at 24 h: rye > whole_wheat > white. Speed: rye > whole_wheat ≥ spelt > white. |
| V6 | white 60% vs 100% vs 125%, 22 °C, 3 conversion feeds | peaks 6.75 to 7.0 / 6.2 to 6.4 / 6.0 to 6.2 h. 60%: 2.33 to 2.35x, hooch never ≥ 0.1 in 48 h. |
| V7 | fed, 1 h on the counter, then fridge 3 / 14 d, then fed 1:1:1 at the counter. temp_c is **not** reset: the starter warms with the 1.5 h lag. | at 3 d: dormant in the fridge, then a normal state after feeding (peak 10.2 to 10.6 h, not recovering). At 14 d: dormant, hooch ≥ 0.3, mold < 0.3, vigor 0.6 to 0.7. After feeding: recovering at 2, 4, 8, 12 h; peak 13.5 to 14.1 h at about 1.9x. The next feed is normal (not recovering). |
| V8 | 24 h unfed at the counter, then 1:1:1 | before the feed: hungry, hooch yes, vigor 0.92 to 0.96. Peak 6.7 to 6.9 h, ≥ 0.85 × the V2 22 °C peak. Not recovering. |
| V9 | unfed at the counter, loose lid, 14 d | hungry 12.4 to 12.8 h. dormant 74 to 77 h. watch (0.3) 72 to 80 h. unhealthy 104 to 111 h. moldy 207 to 219 h. Gap from warning to mold ≥ 72 h; from watch to mold ≥ 96 h. |
| V9b | V9 to 120 h (unhealthy), then 1:1:1 | out of unhealthy right after the feed (mold_risk < 0.3). recovering at 2 to 12 h. Peak 12.8 to 13.3 h at about 1.76x. Rise at peak ≥ 0.95 × normal by feed 3. |
| V10 | 12 feeds of 1:1:1, 10 min apart | all variables in range. yeast and lab at or near the floor of 0.001. state freshly_fed or developing. Next peak about 25 h later at about 2.6x. |
| V11 | keep 1 g + 1 g + 1 g; keep 1 g + 50 g + 50 g; keep 0 g | 1:1:1 behaves like V2 at 22 °C. 1:50:50 peaks about 18 h. Keep 0 is the input layer's to stop (the 5 g scrape, §22.1); since v1.3 the sim clamps it to 0.001 g (V33). |
| V12 | 1:1:1 at 32 °C and 35 °C | peaks 4.5 to 4.6 h and 5.0 to 5.2 h (slower above the optimum). At 48 h: dormant with mold stage watch and musty first. |
| V13 | counter, unfed, 30 days away | catch-up caps at 14 d. moldy (latched) at about 8.9 d. Fridge variant: dormant, vigor 0.6 to 0.7, mold < 0.3. |
| V14 | moldy, then feed | the feed is refused. State stays moldy, every field unchanged except since_feed_s. |
| V15 | V7 to 14 d in the fridge (unfed after), then counter unfed | mold_risk 0.10 to 0.18 on leaving the fridge. unhealthy about 55 to 65 h after leaving; moldy 160 to 170 h after. Gap ≥ 72 h. |
| V16 | once a day, 1:1:1, 14 d, 22 and 24 °C | vigor ≥ 0.8 always. mold_risk 0. Never recovering, dormant or unhealthy. |
| V17 | catch-up split | any split of a 5-day run equals the unsplit run exactly (same build). |
| V20 | 1:1:1 at 22 °C, 36 h unfed (hooch about 0.46), then 1:1:1 with `pour_off` vs `stir_in` | both: hooch 0 after the feed. Hydration 100.0% vs 100.8%. Peaks within 0.05 h and 0.01x of each other (about 7.4 h, 2.06x). Acid identical. |
| V21 | Smell check (§13.1), sampled every minute unless noted | 1:1:1 at 22 °C: no check in 48 h. `window_sill` 1:1:1: `faint` (`mild`) at 3.0 h, the span starting at 2.2 to 2.8 h and ending at 3.6 to 4.1 h, none after 6 h. Fed straight into the fridge (hourly): none at 1 h, `faint` (`cold`) at 24 h and 47 h. Unfed at the counter, 14 d (every 10 min): `musty` starts on the same sample as mold_risk ≥ 0.3 (72 to 80 h) and holds until moldy, never `faint`; moldy gives none. `MATURE` at 4 °C with mold_risk 0.3: `musty`, not `faint`. Rye 60% after 3 conversion feeds, 1:1:1 at 22 °C: no check in 24 h. |
| V22 | Hand-feed bounds (§21.4). Start states `MATURE`, young (maturity 0.2), 36 h unfed, 120 h unfed (unhealthy), 14 d in the fridge, rye 60% (3 conversion feeds). Corners: keep 5, 50, 100 g × least and most flour × 50% and 150% water (total capped at 200 g), white_bread and rye, feed_u 0 and 1. Then 24 h at the counter. Also `cap_hand_feed` and the notes. | Every feed: culture hydration 50 to 150%, food ≥ 0.4 right after, not `hungry` 1 h after, every variable in range. From `MATURE` and young: every peak within 24 h. Tallest peak ≤ 110 mm in classic_jar (measured 103 mm; the liner top is 125 mm). From 14 d in the fridge, keep 5 g + 97.5 g flour peaks at about 30 h at 50% water, 23 to 25 h at 100% (honest: weak, cold, huge dilution). Cap examples: jar 150 g, ask 150/10/100 gives 100/50/50; ask 2/200/0 gives 5/97.5/48.75; jar 40 g, ask 50 gives 40; jar 3 g gives a keep of 3; jar 120 g, ask 60/300/300 gives 60/70/70; 37/63/58 unchanged. Notes: 100/50/50 `thin_feed`, 5/97.5/97.5 `big_feed`, 1:1 and 1:10 none. |
| V23 | Measured grams, 22 °C from `MATURE`: 37 g + 63 g white + 58 g water (92%); 20 g + 40 g white + 20 g rye + 60 g water. Batch size: 5/25/25 vs 40/200/200. | 37/63/58: at_peak 7.55 to 7.9 h, peak 7.65 to 8.05 h at 2.34 to 2.37x, between V2 at 22 °C and V18. Two flours: at_peak 8.55 to 9.05 h, peak 8.65 to 9.15 h at 2.21 to 2.24x. Batch size: every variable identical (difference 0.0), peak 11.15 h for both. Only the ratios matter; mass is display. |
| V24 | `temp_trend` (§21.2): `MATURE` with temp_c set to the old place, moved at t = 0. | Fridge to counter +1, settles (0) at 3.30 h. Counter to fridge −1, 3.30 h. Counter to warm_spot +1, 1.05 h. Counter to window_sill −1, 1.05 h. Counter to proofing_box at 30 °C +1, 2.08 h. Each ±0.05 h, and once 0 it stays 0. After 200 h at the counter: 0, though temp_c is still not exactly 22. |
| V25 | `hooch_g` and weight (§21.1, §21.3): 1:1:1 at 22 °C, 36 h unfed (feed_u 0, 0.5, 1); then a feed with pour-off as the sim does it vs with the hooch water also taken from the kept culture. | mass_g stays 150.0 between feeds. hooch_g 20.4 to 21.0 g at 36 h. The two pour-offs give next peaks within 0.05 h and 0.01x (measured 7.37 h both, 2.066x vs 2.062x). At 120 h unfed (hooch 1.0), hooch_g = 45.0 g. |
| V26 | Hand feeds at the 50 g and 200 g totals (§21.4), white_bread, 22 °C from `MATURE`, 48 h at the counter, unfed. (a) 5 + 97 + 98 g (200 g, flour at its cap). (b) 25 + 13 + 12 g (50 g, flour near its minimum). (c) 66 + 67 + 67 g (200 g, about 1:1:1). (d) 16 + 17 + 17 g (50 g, about 1:1:1). Level in classic_jar at 0.2 mm per g (the view's scale). | Each: inside the hard bounds (`cap_hand_feed` leaves it unchanged), `mass_g` = the total, not `hungry` 1 h after, hooch visible by 36 h, every variable in range and never moldy at 48 h. (a) `big_feed`; at_peak 14.75 to 15.85 h, peak 14.85 to 15.95 h at 2.53 to 2.57x; level 40 mm, peak 101 to 103 mm; `hungry` from 21.35 to 22.45 h; hooch_g at 48 h 30.8 to 32.1 g. (b) `thin_feed`; at_peak 4.25 to 4.4 h, peak 4.35 to 4.5 h at 1.96 to 1.97x; level 10 mm, peak 19.6 to 19.7 mm; `hungry` from 10.9 to 11.05 h; hooch_g 9.95 to 10.05 g. (c) no note; at_peak 6.05 to 6.3 h, peak 6.15 to 6.4 h at 2.17 to 2.19x (matches V2 at 22 °C); level 40 mm, peak 86.9 to 87.5 mm; `hungry` from 12.65 to 12.95 h; hooch_g 41.4 to 41.75 g. (d) no note; at_peak 6.15 to 6.4 h, peak 6.25 to 6.55 h at 2.18 to 2.21x; level 10 mm, peak 21.85 to 22.05 mm; `hungry` from 12.8 to 13.1 h; hooch_g 10.3 to 10.4 g. Peak mm allowance: ±0.05x × the fill. |
| V27 | Seed ratios at the 200 g edge (§22), 100% water, 22 °C from `MATURE` (150 g): 1:0.1 (keep all 150 g, 180 g in all), 1:0.25, 1:0.5, 1:1, 1:10, 1:50 (each filling 200 g), 48 h unfed | q 0.417, 0.833, then 1. Peak 1.6 to 1.8 h at 1.33 to 1.37x, `hungry` from 7.9 to 8.3 h (1:0.1); 2.8 to 3.0 h at 1.63 to 1.67x, 9.1 to 9.6 h (1:0.25); 4.3 to 4.5 h at 1.91 to 1.95x, 10.6 to 11.1 h (1:0.5); 6.1 to 6.4 h at 2.16 to 2.19x, 12.5 to 13.0 h (1:1); 12.9 to 13.8 h at 2.50 to 2.56x, 19.6 to 20.1 h (1:10); 17.7 to 19.1 h at 2.54 to 2.60x, 24.3 to 25.6 h (1:50). Peak time rises with the ratio for every draw. Every variable in range at 48 h. |
| V28 | Hydration at 1:1 (20 g + 20 g + water), 22 °C from `MATURE`, 48 h: 33.3, 46.7, 60, 100, 200, 300, 366.7, 566.7% | Peak 8.4 to 8.9 h at 1.87 to 1.92x (33.3%, dry_f 0.67: later and lower than 46.7%); 6.0 to 6.3 h at 2.52 to 2.56x (46.7%); 6.0 to 6.4 h at 2.46 to 2.50x (60%); 6.1 to 6.4 h at 2.16 to 2.19x (100%); 6.6 to 7.0 h at 1.83 to 1.86x (200%); 6.3 to 6.7 h at 1.37 to 1.40x (300%); 6.2 to 6.6 h at 1.23 to 1.25x (366.7%); 1.0 to 1.15x (566.7%). From 60% up, the peak is lower at every step up in water, and food falls under 0.10 at 5.2 to 6.2 h at every hydration (food lasts about as long at any water). No hooch at all by 48 h at 33.3 and 46.7%. |
| V29 | Flour only: keep 50 g + 100 g white flour, no water (20%, a dry crumb), 22 °C from `MATURE` | `dormant` (`dry`) at once, q 1 (a fresh clock, starved_h 0). Over 48 h: rise stays 1.0, no hooch, food and acid unchanged. At 24 h it smells of `wet_flour` only; at 72 h `musty` is first and the smell check offers the surface. Counter: watch 68 to 73 h, `unhealthy` 100 to 105 h, `moldy` 205 to 212 h, no later than unfed 1:1:1 (75.6, 107.5, 213.1 h); L-4, L-5, L-6 hold. Fridge 14 d: `dormant` (`cold`), mold_risk under 0.3, vigor 0.45 to 0.60. Revival by 1:1:1 every 12 h: after 1 d, feed 1 at 85% of the normal height or more (2.61x vs 2.18x); after 3 d and 7 d, feed 2 at 85% or more (2.27x, 2.32x). After 1 d, water only (keep 100 g + 80 g water, 116%) rises past 1.5x within 12 h and is not `dormant` at 6 h (2.22x at 8.6 h). |
| V30 | Actions with no flour (§22.2), each at feed_u 0, 0.5, 1: water only on `MATURE` (50 g + 50 g water); water only on a starter 30 h unfed (100 g + 50 g water); pour-out only (keep 100 g); a stir only (keep all 150 g) | q 0. Exactly unchanged: food, starved_h, mold_risk, since_feed_s, maturity, vigor, food_at_feed, vigor_at_feed, feed_u, feed_jitter. Identical results for all three draws (no RNG draw). yeast, lab, acid × kept/total (1e-12). Rise 1, hooch 0, dryness 0, mass = the total. Hydration = (kept water + water) ÷ kept flour × 100 (1e-9). 3 h into a 1:1:1 feed: a stir re-rises to 1.77 to 1.83x at 3.1 to 3.6 h; keep 100 g + 50 g water re-rises to 1.53 to 1.59x at 3.8 to 4.3 h. Water on the starter 30 h unfed: still `hungry` (or `dormant`) at 1 h and 12 h. |
| V31 | Small feeds on a neglected starter: 1:1:1, then 120 h unfed (`unhealthy`, mold_risk 0.572). A pinch (150 g + 2 g + 2 g), 1:0.1 (100 g + 10 g + 10 g), 1:1:1 (50 g + 50 g + 50 g), and water only (100 g + 50 g water). 72 h after | Every feed lowers mold_risk, by exactly × (0.3 + 0.7 × (1 − q)) (L-9). Pinch: q 0.064 to 0.066, mold 0.546, `unhealthy` at 1, 24 and 72 h. 1:0.1: q 0.41 to 0.42, mold 0.405, `recovering` at 1 h, `unhealthy` again at 72 h (not a rescue). 1:1:1: q 1, mold 0.172, `recovering` at 1 h, `hungry` at 72 h. Water only: mold_risk unchanged, still `unhealthy`. |
| V32 | Blends: keep 50 g + rye 25 g + whole wheat 15 g + white 10 g + 50 g water on `MATURE`; a rye starter (3 rye conversion feeds), then three 1:1:1 white feeds 12 h apart; 1:1:1 with white, half rye (25 + 25 g), and rye, 24 h | Flour mix: white 35/75, rye 25/75, whole wheat 15/75 (1e-12), sums to 1. Rye share 26/27 after the rye feeds, then a third of the last at each white feed (0.963, 0.321, 0.107, 0.036; 1e-12). Half rye sits between white and rye in both peak time and height for every draw: 5.5 to 5.9 h at 1.96 to 2.00x (white 6.1 to 6.3 h at 2.17x, rye 5.2 to 5.4 h at 1.81x). |
| V33 | Physical limits (§22.1). `free_feed_bounds` for a jar of 3 g and 150 g. Keep 0 g + 10 g + 10 g. Sweep at 200 g in all: keep 2, 5, 20 g × 40, 50, 60, 100% water, feed_u 1, 30 h | Bounds: keep all 3 g; 5 g to 150 g, capacity 776.5 g (200 g before v1.4). Keep 0 g becomes 0.001 g: mass 20.001 g, yeast under 0.01, in range. Tallest 200 g free feed 2.80 to 2.95x (measured 2.892x: 2 g + 132 g + 66 g, 50%, at 23.9 h), level 115.7 mm, under RISE_MAX 3.0 and the 125 mm liner top (kept as a record of 6D's cap). |
| V38 | The jar filled to the brim (§23, v1.4): twelve cases, §23.5 | `jar_g`, `overflow_g`, the `rose_over_top` rule, `hooch_g` and the keep clamp on `jar_g`, split invariance. Table and numbers in §23.5. |
| V39 | The reference forecast's early exit (§23.10): its 17 tests, and 11 starts × 21 actions × 3 draws at 22 °C | `reference_at_peak_s` returns the identical value with and without the exit in every case, and the same steps whenever it returns a time. The exit fires at the listed step (step 0 for the crumb, the pinch and the no-flour actions; 140 and 1,453 to 1,478 mid-run) and never before a peak (47.53 h at the latest). Φ never rises and rise never passes an earlier M at any step. |
| V34 | Extremes: keep 0.001, 5, 150 g × flour 0, 0.1, 10, 150 g × water 0, 0.1, 50, 150 g (200 g at most), white and a rye and spelt mix: 70 cases, 12 h at the counter and 6 h at 30 °C, checked every step. An all-water jar (0.001 g + 199.999 g water), and water onto it | Every step: every variable finite and in its §1 range, culture_hydration within 0 to 10,000. The all-water jar's hydration sits at the 10,000% guard. Water onto it stays finite. |
| V35 | Catch-up at both ends: the V29 crumb, and 1:1 at 566.7% | 48 h in one run equals 48 one-hour runs exactly (every field). |
| V36 | Usual-range notes (§22.7) on `MATURE`, and `jar_hydration` on a starter 36 h unfed (hooch on) | 50/50/50 none. 50/50/20 (60%) none; 50/50/19 `stiff`. 50/50/68.75 (125%) none; 50/50/70 `runny`. 50/49/49 `small_feed`. 10/100/80 (1:10) none; 10/101/79 `big_feed`. 50/100/0 and 50/100/10 `dry`; 50/100/14 `stiff`. Rye 50/100/19 `dry`; rye 50/100/21 `stiff`. 100 g + 50 g water only `runny`. 150/0/0 and 100/0/0 none. 40/20/0 `small_feed`, `stiff`. Every `dry` note matches the sim's `dormant` (`dry`). `jar_hydration` = (kept water + water) ÷ (kept flour + flour) × 100, with the stir-in water when `stir_in` (1e-9). Edge tolerance (QA-P6-51): float noise in the keep reads no note (50.00000000000001 g + 50 g, ratio 0.9999999999999999; 9.999999999999998 g + 100 g, ratio 10.000000000000002; 9.99999999999998 g + 10 g + 4 g, 59.99999999999998%; + 13.75 g, 125.00000000000003%), while 5 g + 4.999 g + 4.999 g reads `small_feed`, 10 g + 100.01 g reads `big_feed`, and 10 g + (100 + 1e-7) g, a ratio past eps, reads `big_feed`. |
| V37 | The crumb readouts and look (§14, §22.9, D-116, D-117): keep 50 g + 100 g white flour, no water (20%), from `MATURE` at 22 °C; also rye, 1:1 at 33.3%, and 12 g or 13 g of water on the crumb | `is_crumb` (dry_f < 0.5, so `dry_crumb` and `crumbly`) and `crumb_amount` 1.0 in every state: `dormant` (`dry`) at 1 h; still `dormant` (`dry`) at 72 h with mold_risk at the watch stage (0.3 to 0.5, so the surface is a warning); `unhealthy` with no cause at 110 h; `dormant` (`cold`) after 14 d in the fridge. Moldy after 14 d at the counter, so `fuzzy_spots` wins. A rye crumb is a crumb and never reaches the 1.3x rye-crack test. 12 g of water (29.6%) is a crumb (amount 0.52), 13 g (30.4%) is not (0.48). 1:1 at 33.3%: amount 1/3, not a crumb. 46.7% and up: amount exactly 0. Water on a 1-day crumb (keep 100 g + 80 g water): amount 0 in the same action. Crumb fix: 0, 3, 6, 9 and 12 g of water on the crumb (20 to 29.6%), 48 h at the counter: `rise` exactly 1.0 at every step, food and acid exactly unchanged. 13 g (30.4%) peaks above 1.0 and under 1.2x (1.029x), and the peak grows with every gram from 12 to 20 g (1.32, 1.82, 1.90, 2.25x at 14, 15, 16, 20 g). `dry_ferm` is 0 up to dry_f 0.5, equals dry_f above 0.6 (at 0.6 within 1e-12), never exceeds dry_f. |

## 19. Tuning knobs (for game-designer)

| Knob | Value | Effect |
|---|---|---|
| `mu_y`, `mu_l` | 0.405, 0.540 /h | Overall speed. Scale both together. |
| `gas_gain`, `leak` | 0.45, 0.085 /h | Peak height and collapse speed |
| location temps | §2.2 | Biggest single lever on timing |
| `hungry_food` | 0.10 | When hungry starts |
| `dormant_starved_h` | 60 | Neglect dormant onset (about 3.1 d at 22 °C) |
| `vigor_grace_h`, `vigor_loss` | 8, 0.0075 | How fast neglect weakens it |
| `vigor_gain` | 0.11 | Feeds needed to recover |
| `recover_vigor`, `recover_at_feed` | 0.6, 0.75 | When `recovering` shows |
| `mold_onset_h` | 24 | Starvation before any mold risk |
| `mold_rate` | 0.0070 /h | Mold days (counter loose lid: 8.9 d) |
| `mold_mult_cap` | 2.2 | Worst-case warning window (≥ 48 h) |
| `mold_feed_keep` | 0.3 | Risk left after a feed |
| `mat_step`, `mat_w_cap` | 0.01024, 2.5 | Maturity pacing, generation weight cap |
| `feed_jitter` range | ±5% | Run-to-run variety |
| `SMELL_FAINT_MAX` | 0.30 | When the smell card says "hard to say" (§13.1) |
| `TEMP_TREND_C` | 2.0 °C | When the info line says "warming up" or "cooling down" (§21.2) |
| `HOOCH_MASS_FRAC` | 0.3 | Grams of hooch per unit hooch per gram of starter (§21.3). Tie it to how the band is drawn |
| `HAND` bounds | §21.4 | 6C only. Retired by 6D (§22.10) |
| `fresh_full` | 0.40 | Feed strength q (§22.3). Lower it and smaller feeds earn a full reset; keep it at or below 0.44 or v1.2 feeds change |
| `dry_zero`, `dry_full`, `dry_dormant`, `dry_ramp` | 20, 40, 0.5, 0.1 | The dry end (§22.4): where `dry_f` is 0 and 1, where a crumb and `dormant` (`dry`) start (h_eff 30), and the `dry_f` span over which fermentation fades in above the crumb (h_eff 30 to 32). Keep `dry_k` at 0 wherever `dry_f` < `dry_dormant`, or a crumb rises |
| `wet_from`, `wet_to`, `wet_ret_min` | 200, 500, 0.1 | The wet end (§22.5): how fast a thin batter loses its rise. `thin_ref` = 100 + `wet_from` keeps thin_f continuous; change them together |
| `FREE` capacity, scrape | 776.5 g (`BRIM_G`), 5 g | Physical limits (§22.1). v1.4: the capacity is the brim (§23.1); 200 g in 6D |
| `BRIM_G` | 776.5 g | Capacity and the overflow line (§23). Follows `BRIM_ML` × `PASTE_G_PER_ML` if art changes the jar; store the literal |
| `PASTE_G_PER_ML` | 1.074 | Grams to volume for the level and the brim. Sourced range 1.00 to 1.19 (SCI §14.1) |
| `little_room` | `BRIM_G` ÷ `RISE_MAX` = 258.8 g | When the quiet "little room to rise" note shows (§23.3) |
| Spill line (`SPILL_LINE_G`) | 5 g | Smallest overflow that fires `rose_over_top` and gets a journal line (§23.3) |
| `FREE` usual bands | 1 to 10, 60 to 125% | The quiet notes (§22.7). Copy only; the sim doesn't read them |

Changing a knob means rerunning the §18 vectors.

## 20. Known simplifications

- One acid variable. Lactic and acetic acid are not split. The `acid` flour factor carries the "sourer" difference.
- Acetic acid bacteria, kahm yeast and contamination from dirty tools are not modeled. Mold comes only from neglect, the most common real cause (SCI §9).
- No day and night temperature swing. Each location is one constant temperature.
- No heat damage. Proofing is capped at 30 °C in game; the curves still behave sensibly to 40 °C.
- Mold timing is a game rule built on real risk factors, not a prediction.
- `mass_g` changes only at actions. A real starter loses about 1 g a day (§21.1). Since v1.4 the grams in the jar (`jar_g`) also fall when it runs over (§23.2).
- Pouring off hooch doesn't make the kept culture stiffer. Measured effect on the next peak: under 0.05 h (V25).
- The lid off for minutes is not modeled (§21.5).
- Mixed flours act as their gram-weighted average at once. A real community follows a flour change over days to weeks (§22.6, SCI §12.6).
- Every action is fully mixed. Real unmixed flour starts slower and leaves dry spots; the game stirs anything loose before the lid seats (§22.8).
- A flour-only crumb is treated like neglect, conservatively: it can't ferment, and it can mold on an unfed starter's clock (§22.4). Real dry storage (spread thin, air-dried until brittle) is not offered.
- A very thin starter doesn't separate into layers while it is fed; its hooch follows §5 as before.
- Overflow (v1.4, §23) is an upper bound on the loss: all of the paste above the brim leaves, none of the gas escapes through it instead, and a dome above the brim is ignored (the lid presses it flat).
- One paste density (1.074 g/mL) for every mix and every flour (§23.1).
- The 1.5 h thermal lag is kept for any mass. A full jar (about 777 g) really warms and cools more slowly, about 2.4 h by volume over surface (SCI §14.1, low). This only stretches a cold `dormant` by tens of minutes.
- A spill doesn't change `mold_risk`. Real dried starter on the rim is where discoloration shows first, so copy says to wipe it (SCI §14.1).

## 21. Phase 6: hands-on care

What the info line (D-086), the screw lid (D-088, D-089) and the feed by hand (D-088) need from the sim. Nothing here changes a stored variable, a rate, the feed rule or a state rule. Science is in SCI §12.

### 21.1 Weight on the info line
- Show `jar_g` (§23.2) in whole grams. It is the starter, hooch included, without the jar. It equals `mass_g` unless the jar ran over since the last action (v1.4).
- `mass_g` changes only at feeds. A real starter loses a little between feeds: CO2 of about 2% of the fed flour by the peak, and evaporation of about 0.25% of its water per day under a lid that doesn't seal, with none measurable in the fridge (SCI §12.1, low). For 150 g fed 1:1:1, a kitchen scale would read 150 g after the feed, 149 g after the peak, and about 147 g after a week unfed.
- So the line is exact right after a feed and within 1 g over a normal day. That is honest enough for a number shown in whole grams, so the sim does not drift. Copy must not claim the weight is exact after time has passed, or that it changes on its own.

### 21.2 Temperature on the info line, and `temp_trend`
- Show the place's set temperature (`EnvironmentState.temperature_c`) with its name, in whole °C (D-086). It reads like a room thermometer, and it's what the starter is heading toward.
- **`temp_trend(state, env)`** (derived, pure, for the "warming up" and "cooling down" words; ux decides whether to show it): +1 when T_env − temp_c > `TEMP_TREND_C` (2.0 °C), −1 when temp_c − T_env > 2.0, else 0. T_env is clamped as in §7.
- Why: right after the fridge the line says "Counter 22 °C" while the state is `dormant` (cold) for about 45 min and the smell check says faint (cold). The starter really is still cold. The word says so, and without it the two look like a contradiction.
- Don't show `temp_c` itself. "Counter 15 °C" reads as if the counter were 15 °C, and it changes every minute.

| Move | `temp_trend` at the move | Back to 0 after |
|---|---|---|
| fridge to counter / counter to fridge | +1 / −1 | 3.3 h |
| counter to warm_spot / window_sill | +1 / −1 | 1.05 h |
| counter to proofing_box at 30 °C | +1 | 2.1 h |
| warm_spot to fridge | −1 | 3.6 h |

After a fridge-to-counter move, temp_c is 9 °C at 30 min, 13 °C at 1 h, 17 °C at 2 h, 20 °C at 3 h, and the cold `dormant` ends at 0.73 h. Because temp_c only ever approaches the place's temperature (§14.2), use a strict `>` against 2.0, never an equality test. A move of exactly 2 °C (for example the proofing box dial from 24 to 26 °C) can show the word for one 60 s tick, because temp_c is still a hair short of the old temperature (0.0007 °C after 12 h). That is true and brief, so it stays (QA-P6-14). A starter set exactly to the old temperature never shows it. All of this is **tuned** (the 1.5 h lag, §3).

### 21.3 Hooch grams
```
hooch_g = HOOCH_MASS_FRAC × hooch × jar_g        HOOCH_MASS_FRAC = 0.3   (tuned; jar_g = mass_g before v1.4, §23.2)
```
- Hooch separates out of the starter, so it is part of `jar_g` while it is in the jar (SCI §12.1). After a pour-off, the scale reads `jar_g − hooch_g`, and the keep is measured from that. After a stir-in, it reads `jar_g`.
- 0.3 matches the drawn band: hooch 1 is a third of the column (1 cm of 3 cm at 150 g), and hooch is a little lighter than paste. Examples at 150 g: 4.5 g at the visible threshold (0.1), 20.7 g at 36 h unfed (0.46), 45 g at 1.0.
- Once totals vary (6C, 50 to 200 g), the band should be drawn as a share of the column (hooch × level / 3) rather than a fixed 10 mm, or a 50 g starter would show a band as tall as itself. That's the art director's and T2's call; the grams above assume it.
- The sim's `pour_off` keeps the culture's hydration. Taking the hooch water out of the kept part instead (paste 72% at 36 h) moves the next peak by under 0.05 h (V25), so the sim doesn't.

### 21.4 Hand-feed bounds (6C)
**Retired by Phase 6D** (§22.10): only the capacity and the scrape of §22.1 remain. Kept for the 6C record and for V22 and V26, which test the sim inside this box.

The game measures grams in this order: keep, flour, water. The sim only ever receives grams inside the hard bounds. Amounts past a bound are capped with a gentle note, or topped up by the assist. No step fails.

| Bound | Value | Why |
|---|---|---|
| kept | 5 g to min(100 g, `jar_g`) | 5 g: a 1 g kitchen scale is still within 20%, and real small starters keep 5 g (SCI §12.4). 100 g: so the smallest allowed feed (1:0.5) still fits under 200 g. `jar_g` = `mass_g`, minus `hooch_g` after a pour-off. Under 5 g in the jar, keep it all |
| flour | at least max(10 g, 0.5 × kept) | Below 1:0.5 a "feed" adds so little food that the starter can be hungry within minutes, while it still resets `starved_h` and cuts `mold_risk` to 30%. That would be a near-free mold reset |
| flour, top | (200 − kept) / 2, in whole grams (recommended) | Leaves room for 100% water. Any flour cap that leaves room for at least 50% water is safe for the sim. A flat 120 g cap can force a stiff starter (keep 5, flour 120 g, water stops at 62%) |
| water | 50% to 150% of the flour | The stiff to liquid range bakers use (SCI §4). Inside the sim's 40 to 200% domain with margin. With 150% as the top, `culture_hydration` never nears 200, even with `stir_in` |
| total after the feed | at most 200 g | classic_jar: 200 g fills about 40 mm. The tallest swept peak at 200 g is 103 mm (keep 5 g + 97.5 g + 97.5 g, 2.58x). A feed past the flour cap (5 g + 130 g + 65 g, 2.83 to 2.89x) would reach 113 to 116 mm, and even the `RISE_MAX` 3.0x reaches only 120 mm at 200 g, all under the 125 mm liner top (art-director: the shoulder starts at 129 mm; the view clamps at 210 g). A lower total floor (50 g) is a visual choice; the sim is fine at 20 g |

Soft range, a note but never a cap: flour ÷ kept from 1 to 10 (1:1 to 1:10). Below 1:1 (`thin_feed`): it peaks sooner and lower and gets hungry sooner (1:0.5 at 22 °C: 4.4 h, 1.93x, hungry at 10.9 h). Above 1:10 (`big_feed`): a long wait to peak (keep 5 g + 97.5 g flour at 100% water: 14.9 to 16.0 h from `MATURE`, 23 to 25 h from a starter just out of 14 days in the fridge; at 50% water, 18.4 to 19.6 h and 29 to 30.5 h).

Reference rule, `cap_hand_feed(jar_g, kept, flour, water)` in `sim.py`:
```
kept  = clamp(kept,  min(5, jar_g), min(100, jar_g))
flour = clamp(flour, max(10, 0.5 × kept), (200 − kept) / 2)
water = clamp(water, 0.5 × flour, min(1.5 × flour, 200 − kept − flour))
```
These ranges are never empty: kept ≤ 100 g keeps the flour range open, and the flour top keeps the water range open. `python3 -I tools/sim-reference/sim.py caps --seed N --count M` writes a seeded sweep of this rule and the notes as JSON, and checks that every output is inside the bounds and unchanged by a second cap (HF-01; see the sim-reference README).

What the sweep showed (V22): 6 start states × 12 corners × 2 flours × 2 draws gave no NaN and nothing out of range. Culture hydration stayed 50 to 150%, food right after the feed ≥ 0.44, and no feed was `hungry` 1 h later. Only the ratios matter to the sim. A 5/25/25 feed and a 40/200/200 feed give identical states (V23), so a hand feed of any size inside the bounds behaves like its ratio in §15. The 6A tiles (D-090) all sit inside the hard bounds. V26 pins exact outcomes at the 50 g and 200 g totals, so a port is tested away from 150 g.

### 21.5 The screw lid and the open jar (6B)
- A screw lid closed short of snug is `loose_lid` (cover_dry 0.35). Bakers close a screw-top jar loosely so gas can escape, and a tight lid can pop off (SCI §12.2). The game has no "tighten" step, and the jar never shows a domed or bulging lid.
- The lid off for minutes is not modeled. At the counter, `dryness` grows about 0.001 per 10 min under `loose_lid`, and about 0.003 per 10 min or 0.02 per hour uncovered (with `cloth` as the stand-in). A skin starts at 0.3. Any feed resets `dryness` to 0. No save keeps the lid off; if the app goes to the background or closes with the lid off, it goes back on. The one exception (game-mechanics §15.5, D-094): during a hand feed in progress, the lid stays as the player left it, and the feed resumes as left within 10 min. A dropped feed puts the lid back on before the jar is shown. Ten minutes uncovered is under 0.003 `dryness`, and the feed then resets it, so the sim keeps the place's cover throughout.
- Smelling and inspecting with the lid off give the same results as today.

### 21.6 A feed in real time (6C)
- The sim keeps stepping while the player works, and the feed applies once, at the grid point when the lid closes, to the state as it is then (architecture §16). `mass_g` doesn't change in those minutes, so the measured keep stays valid. Hooch may grow a little, and the hooch choice applies to whatever is there at the close.
- If mold appears mid-feed (possible only within minutes of `moldy`, after 60 h or more of warnings), the feed ends, applies nothing, and shows the usual mold card: discard. A feed cut short by the app closing applies nothing.

### 21.7 What a hand feed must never let the player believe (rule 5)
- That tasting the starter or licking the spoon is fine. Never show or suggest it (SCI §12.5, CDC).
- That the lid should be tightened or sealed, or that the starter needs air or "breathes" through the gap. It doesn't need air; the gap is for gas (SCI §12.2).
- That a moldy starter can be fed, stirred, scraped clean or partly kept, or its discard used. Feeding is refused, and all of it goes (SCI §1, §9).
- That hooch is dangerous, or that stirring it in makes the starter sourer (SCI §8, spec §6).
- The scrape-down after stirring is part of the honest picture. The glass is clean after a feed, as the view already shows (the streak line resets at every feed), and dried bits on the wall are where mold and color show first (SCI §9).
- Optional, art's call: a jar fresh from the fridge fogs on the outside while temp_c is below the room air's dew point. Dew points: counter 11.1 °C, warm_spot 11.3 °C, window_sill 8.8 °C, proofing_box at 26 °C 17.6 °C (Magnus formula, SCI §12.3). At the counter that lasts about 45 min, the same span as the cold `dormant`.

## 22. Phase 6D: free feeding (v1.3)

D-115: the player goes straight to the counter, adds any amounts in any order and mixes flours, and only physical limits apply. Mold still blocks everything. This section is what the sim does across that whole range. Science: SCI §12.6. Reference: `sim.py` v1.3, vectors V27 to V36, traces T27 to T31.

Every v1.3 change is exactly 1 (or 0) inside the v1.2 domain (effective hydration 40 to 200%, fresh flour share 0.40 or more). So V1 to V26 and traces T01 to T26 are byte-identical (checked).

### 22.1 Physical limits

| Limit | Value | Kind | Why |
|---|---|---|---|
| Capacity | 776.5 g in all (`FREE.capacity_g` = `BRIM_G`, v1.4, §23.1). 6D's value, 200 g, is kept below as a record | UI, a gentle stop | 6D: bakers use a jar that holds about 3× the starter (SCI §12.6: [KA24S], [PLJ]). 200 g fills 40 mm of classic_jar, and RISE_MAX 3.0x would reach 120 mm, under the 125 mm liner top. The tallest free feed swept (V33: keep 2 g + 132 g flour + 66 g water, 50%) peaks at 2.89x, 115.7 mm. A stir on a jar already over 200 g is allowed (tech-architect: total at most max(200, the jar)); moot since v1.4, because `jar_g` is never over 776.5 g (§23.3). |
| Scrape | 5 g of whatever is in the jar (`FREE.scrape_g`); under 5 g, all of it | UI | What a spoon can't get out: a 0.5 to 1 mm film on the 77 mm floor plus the corner, about 2.5 to 5 g (SCI §12.6, low). 5 g is The Perfect Loaf's small keep [PLS] and the 6C floor. It applies to the total contents, so a pour-out after an addition also stops at 5 g. |
| Overflow | Modeled since v1.4: `jar_g`, `overflow_g` and `rose_over_top` (§23.2, §23.3) | Sim | The user's call (D-128): pouring stops only at the glass edge, and paste that rises past the brim runs down the outside. 6D's reason for not modeling it (a 200 g cap never reached the liner top) no longer holds. |
| Numeric guards | keep ≥ 0.001 g; `culture_hydration` ≤ 10,000%; rates read h_eff clamped to 1 to 1000% | Sim only | Any grams give finite numbers (V34), and `mass_g` always equals the scale. |

`free_feed_bounds(jar_g)` returns the keep's floor min(5, jar_g), its top jar_g, and the capacity: 776.5 g since v1.4 (200 g in 6D). Here jar_g is §23.2's `jar_g(s)`, less `hooch_g` after a pour-off.

v1.4 (D-128): capacity 776.5 g to the brim, and overflow modeled through `jar_g` (§23).

### 22.2 One action

Every lid close after the player changed something is one `FeedAction`, applied once at the grid point (ADR-018), with no new field (tech-architect).
- A **feed** has flour > 0. A **no-flour action** is water only, a pour-out only, or a stir only (keep = `mass_g`, no flour, no water). Lid off and on with nothing done is no action.
- **Every action stirs**: rise, peak_rise, peak_rate, hooch and dryness reset as in §6. Spooning out a risen starter deflates it, and the reset keeps the streak line honest (it is drawn at peak_rise × the level, and the level falls with the mass).
- Only fresh flour earns the rest, in proportion to q (§22.3). Only a feed resets `since_feed_s` and draws `feed_u` (§17).

| No-flour action | Changes | Unchanged |
|---|---|---|
| Pour-out only | `mass_g`; the stir reset | Every concentration (yeast, lab, acid, food, hydration, flour mix), every clock and marker |
| Water only | yeast, lab, acid × kept ÷ total; `culture_hydration` up; `mass_g`; the stir reset | food (per gram of flour), starved_h, mold_risk, since_feed_s, maturity, vigor, the markers, feed_u |
| Stir only | The stir reset. It re-rises if food remains: 3 h into a 1:1:1 feed, 1.80x at 3.3 h after the stir | Everything else |

Water 3 h into a 1:1:1 feed (keep 100 g + 50 g water) re-rises to 1.56x at 4.0 h. Water on a hungry starter leaves it hungry. Water adds no food (V30).

### 22.3 Feed strength q

```
kept_flour = kept_g × 100 / (100 + culture_hydration)
q = clamp((flour_g / (kept_flour + flour_g)) / FRESH_FULL)        FRESH_FULL = 0.40 (tuned)
```
- q is the fresh flour's share of all the flour after the action, over 0.40. With a 100% starter: 1:0.1 gives 0.42, 1:0.25 gives 0.83, and 1:0.33 and up give 1. No flour gives 0. `feed_strength(s, kept_g, flour_g)` is the shared helper.
- Every v1.2 vector and trace has a fresh share of 0.44 or more, so q = 1 and nothing changed.
- q scales (§6): `starved_h` × (1 − q); `mold_risk` × (0.3 + 0.7 × (1 − q)), so any flour lowers it a little (L-9 holds literally); the maturity weight × q; `food_at_feed` and `vigor_at_feed` move toward their new values by q.
- q doesn't scale the physics: dilution, food, hydration, the flour mix, mass and the stir reset.
- Why: in v1.2 any feed set `starved_h` to 0 and cut `mold_risk` to 30%. With free amounts, a pinch of flour would be a free mold reset. A pinch adds almost no food, so it earns almost nothing.
- Safety: a pinch or water never clears a warning. On an `unhealthy` starter, a pinch stays `unhealthy` at 1, 24 and 72 h; 1:0.1 recovers for a while and is `unhealthy` again by 72 h; 1:1:1 rescues it (V31).
- Game rules (game-designer): a pinch counts as a feed, and rules that claim a recovery (comeback, rescued) need q = 1.

### 22.4 The dry end

```
h_eff = clamp(culture_hydration / absorb, 1, 1000)
dry_f = clamp((h_eff - 20) / (40 - 20))          1 from h_eff 40 up, 0 at 20 and below (tuned)
dry_k = dry_f × clamp((dry_f - 0.5) / 0.1)       0 in a crumb (h_eff under 30), dry_f from h_eff 32 up (tuned)
```
- dry_k multiplies growth, food use, gas, the rise's gas term, acid made, vigor gained and the culture's push against mold. A crumb can't ferment or hold gas (SCI §12.6, low), so in any crumb, at any water up to 30%, `rise` stays exactly 1.0 and food and acid don't move (V37). Fermentation fades in over h_eff 30 to 32 (on 50 g + 100 g white: 12 g of water 1.00x, 13 g 1.03x, 14 g 1.32x, 15 g 1.82x, 20 g 2.25x). v1.3 first used dry_f here, which let a crumb rise to 1.58x; fixed 2026-12-18.
- Too dry to reach its food, the culture starves with food left. When not starving and dry_f < 1: `starved_h` grows at dec × (1 − dry_f), vigor falls at 0.0075 × dec × (1 − dry_f) after the 8 h grace, and `mold_risk` grows at the §10 rate × (1 − dry_f) after 24 h, minus 0.02 × sf × dry_f (§7, §10).
- `dormant`, `dormant_cause` = `dry`, when dry_f < 0.5 (h_eff under 30). Order: cold, then dry, then starved. `mold_risk` ≥ 0.5 still reads `unhealthy` first.
- **A crumb is not a pause** (SCI §12.6: real dry storage is spread thin and air-dried until brittle; a damp crumb in a jar has no source that it keeps). Keep 50 g + 100 g flour (20%) at the counter: `dormant` (`dry`) at once, watch at 70.6 h, `unhealthy` at 102.6 h, `moldy` at 208.7 h. Unfed 1:1:1: 75.6, 107.5 and 213.1 h. L-4, L-5 and L-6 hold. In the fridge for 14 d: `dormant` (`cold`), vigor 0.53, mold_risk 0.16 (V29).
- Revival with 1:1:1 every 12 h: after 1 d, feed 1 peaks at 2.61x (slow and tall, because the mix is still 64% and full of food); after 3 d, 2.11x then 2.27x; after 7 d, 1.54x then 2.32x. Water alone wakes a 1 d crumb (keep 100 g + 80 g water, 116%): 2.22x at 8.6 h.
- Stiff but not dry: 1:1 at 33% (dry_f 0.67) peaks at 8.6 h and 1.89x, against 6.1 h and 2.53x at 47% (V28).

### 22.5 The wet end

```
liq_f  = 1 up to h_eff 200, then falls linearly to 0.1 at 500, never below 0.1          (tuned)
thin_f = 1 up to h_eff 200, else (100 + h_eff) / 300                                 (continuous at 200)
d rise gas term × liq_f;   act × thin_f
```
- liq_f: a thin batter can't hold its gas, so bubbles rise and escape (SCI §12.6, [KASD], medium for the direction). Where it starts (200%) and the ramp to 500% are tuned for game.
- thin_f: populations are per gram of culture, but food is per gram of flour. With far more water, the same cells sit on less flour per gram of culture, so without thin_f, extra water would slow how fast the flour is used. thin_f keeps it about the same at any water: food falls under 0.10 at 5.2 to 6.2 h from 60% to 567% (V28).
- At 1:1 (V28): 100% 2.17x, 200% 1.84x, 300% 1.38x, 367% 1.24x, 567% 1.03x. Wetter starters make more hooch (§5): 48 h unfed, 0.69 at 100% and the full layer from 200% up. None at 55% or below.

### 22.6 Blends
- `flour_mix` is the blend by grams of flour, including what the kept flour carries (§6). Any number of flours can go in one feed (V32).
- Flour properties are the mix's weighted average (§4). Half rye sits between white and rye: 5.6 to 5.8 h at 1.98x, against white 6.1 to 6.3 h at 2.17x and rye 5.2 to 5.4 h at 1.81x.
- The old flour's share falls to kept flour ÷ new flour at each feed: a third at 1:1:1 (V32: 0.963, 0.321, 0.107, 0.036).
- No save change. The real community lags the flour (SCI §12.6); the sim doesn't.
- **All four flours from the first feed (D-116, OD-17).** The sim never had flour availability; it takes any flour mix from any state. So no vector, trace or calibration changes (checked: `vectors` still passes 1851 of 1851). First feeds from the seed starter (1:1:1, 22 °C, feed_u 0.5, scratch run, every variable in range for 48 h): white 5.98 h at 2.21x, whole wheat 5.38 h at 2.02x, spelt 5.58 h at 2.02x, rye 5.05 h at 1.84x, all four in equal parts 5.48 h at 2.02x.
- Game note, not a sim change: a rye-only starter fed 1:1:1 at 100% settles near 1.61x after four daily feeds, under `first_double` (peak_rise ≥ 1.85, §14.1). Rye reaches 1.85x at 1:10:10 (1.85 to 1.86x) or stiffer (1:5:5 at 60%: 1.90x). That's true of rye (it has little functional gluten, SCI §5), so the milestone stays as it is; whether a rye-only player needs another route to it is game-designer's call.
- Copy may say that whole grain or rye in the mix makes it quicker and sourer and rise less high. No numbers. Never "learned" or "adapted to". Rye cracks keep the rye share ≥ 0.5 test (§14).

### 22.7 The usual range and the live line
- `jar_hydration(s, kept_g, flours, water_g, stir_in)`: the `culture_hydration` the action would store, so all water ÷ all flour with the kept starter counted. The live line shows it, and nothing before anything is added. For a 100% starter it equals the feed's own hydration. tech-architect's `JarDraft.hydration_pct()` must equal it.
- `usual_notes(s, kept_g, flours, water_g, stir_in)`: quiet notes, never limits. At most one ratio note and one hydration note, in this order. Edges are inclusive. No ratio note without flour, and nothing before anything is added.
- Edge tolerance (QA-P6-51): every ratio and hydration edge carries an absolute `usual_eps` = 1e-9 in its own unit (the flour ÷ kept ratio, and hydration in %): `small_feed` when ratio < 1 − eps, `big_feed` when ratio > 10 + eps, `stiff` when hydration < 60 − eps, `runny` when hydration > 125 + eps. A pour-out leaves float noise in the kept grams (50.00000000000001, 9.999999999999998), about 2e-16 in the ratio and 1e-14 in %, which would push a feed exactly on an edge outside. The smallest real step, 0.001 g on a 5 g keep, moves the ratio by 2e-4, so eps never hides a real feed. The `dry` test is the state's own and stays exact. `FeedLimits.notes()` repeats the same operations (`FREE['usual_eps']` = `SimConstants.USUAL_EPS`).

| Note id | When | What it honestly means |
|---|---|---|
| `small_feed` | flour ÷ kept < 1 | Peaks sooner and lower, hungry sooner |
| `big_feed` | flour ÷ kept > 10 | A long wait to peak |
| `dry` | The sim's own test: dry_f < 0.5 (effective hydration under 30%) | Too dry to ferment; water wakes it. Pure rye reads dry below 37.5% jar hydration, spelt below 28.5% |
| `stiff` | Jar hydration < 60% | A taller dome, little hooch, a bit more acid (not slower to start: SCI §12.6) |
| `runny` | Jar hydration > 125% | Rises less, more hooch; past about 200% mostly bubbles. Food lasts about as long |

- Sources (SCI §12.6): ratio 1 to 10 [KA25], [KA25F], [PL]; 60 to 125% runs from the top of The Perfect Loaf's stiff 50 to 65% to Hamelman's liquid levain at 125% [PL21], [HAM]. The exact edges are tuned for game. The bands are the same for every flour, on the hydration the player measured.
- Copy never calls either side wrong (SCI §12.6). The note ids match ux §25.7 (2c7a0a8); ux-designer and narrative-designer own the words.
- These replace `hand_feed_notes()` (`thin_feed`, `big_feed`) from §21.4.

### 22.8 Stirring
- The sim treats every action as fully mixed and keeps no mixing field.
- Real unmixed flour starts slower and leaves dry spots and a crust (SCI §12.6, low). That isn't worth a stored field. So the game stirs anything loose before the lid seats (ux-designer: a 1.0 s, two-circle stir), and the look after it is the sim's.

### 22.9 Readouts and smell at the extremes
- Smell (§13): `alcohol` and `acetone` × dry_k. A crumb that can't ferment makes neither. It smells of `wet_flour`, then `musty` first from the watch stage (V29). Nothing changes where dry_f = 1.
- `consistency` (§14), **accepted (D-116):** `dry_crumb` when dry_f < 0.5, before rule 1 (keyed on dry_f, not on `dormant_cause`, which is `cold` in the fridge and null when `unhealthy`); `watery` when h_eff ≥ 250, after rule 2 and before rule 3. A watery starter that is hungry or dormant with acid ≥ 0.66 still reads `slack_soupy`.
- `bubbles`, `height`, `development`: unchanged. A crumb reads `none` and at the mark.
- `surface`, **accepted (D-117):** the shape key `crumbly` when dry_f < 0.5, in every state, after `fuzzy_spots` (mold always wins) and before the rye cracks. Without it a crumb would read `smooth_flat`. The watch-stage warning rule is unchanged, so a crumb's surface is a warning from mold_risk ≥ 0.3 (about 70 h at the counter).
- **The crumb's look (OD-21, built in 6D).** The sim gives one number for it: `crumb = 1 - dry_f`. It is 0 from an effective 40% up, 0.5 where `dormant` (`dry`) starts (30%), and 1 at 20% and below. From 30% up the starter is a stiff dough that rises (fading in from 30 to 32%; 1:1 at 33% peaks at 1.89x, V28), so the full crumb look belongs below 30%. Drive the look from dry_f in every state, as `dry_crumb` is (a crumb stays a crumb in the fridge and at the warning stage). In any crumb, `rise` stays exactly 1.0 and `hooch` 0 (V29, V37). `dryness`, `mold_risk` and `flour_mix` act as for any starter, so mold signs show on a crumb exactly as elsewhere. The level stays at 0.2 mm per g. A loose crumb would really sit higher than a paste of the same weight, but the sim has no volume for it (no source on crumb density; art's call). Water turns it back into a paste in the same action.
- `watery` look: a thin batter with little dome (1.38x at 300%, 1.03x at 567%), bubbles at the surface rather than lifting it, and its full hooch layer from 200% up after 48 h unfed (V28).

### 22.10 What 6D retires from §21.4
- The 100 g keep cap, the flour floor and top, and the 50 to 150% water band. Only §22.1 remains.
- `cap_hand_feed()` and `hand_feed_notes()` stay in `sim.py` as the 6C record. V22 and V26 still test the sim inside the 6C box, since those are still valid feeds. HF-01's cap sweep retired with `FeedBounds`, which 6D wave 3 removed from the game along with `FeedDraft` and the feed amounts (D-121). HF-01 now tests `FeedLimits` and `JarDraft` against §22.1 (qa-engineer's call).
- T25 and T26 don't go through the caps and stay.

### 22.11 Reference code, vectors and traces
- `sim.py` v1.3: `feed()`, `feed_strength()`, `hyd_extremes()`, `h_eff_of()`, `dry_factor()`, `dry_ferm()` (the crumb fix), `crumb_amount()` and `is_crumb()` (D-117), `free_feed_bounds()`, `jar_hydration()`, `usual_notes()`. Repeat the same float operations in the same order to match traces at 1e-9.
- V27 to V37 (§18). Their ranges are the sim's own outputs, tuned for game; only the directions are sourced (SCI §12.6). `python3 -I tools/sim-reference/sim.py vectors` ends "== Checks: 1879 run, 0 failed".
- New traces for qa-engineer: T27 (1:0.1 and 1:50 at the edges), T28 (a flour-only crumb to mold), T29 (a crumb woken with water, then fed), T30 (a stir, water, a pour-out, a pinch and a 1,000% soup), T31 (mixed flours, 54 to 300%). `trace` writes 31 traces, 4,619 rows.

## 23. Phase 8: a jar filled to the brim, sharing, starting over (v1.4)

**Status: accepted (D-128, 2026-12-22).** `sim.py` v1.4 implements §23.1 to §23.3 (commit 4d1a06c), and the numbers in §23.5 are its V38 output. Science: SCI §14. Agreed with game-designer (mechanics §17.3); tech-architect chose the closed form (architecture §18). §23.10 (the early exit, D-129) was accepted by the director for wave 1.

### 23.1 Constants

| Name | Value | Kind | Basis |
|---|---|---|---|
| `BRIM_ML` | 723 mL | art | The jar's volume to the lip top, measured on `jar_v0.glb` by art-director (162 mm above the inner floor; straight body to 129 mm, then the shoulder). |
| `PASTE_G_PER_ML` | 1.074 g/mL | sourced range, value tuned | The existing 0.2 mm per g level scale. A bubbly starter is 1.00 to 1.06 times water [KAW], an air-free 1:1 paste about 1.19, so a just-stirred paste with about 10% air sits between (SCI §14.1, low to medium). One value for every mix (§20). |
| `BRIM_G` | 776.5 g | derived | 723 × 1.074 = 776.502. Store the literal 776.5, never the product, so no float noise reaches the UI or a trace manifest. |
| `FREE.capacity_g` | 200 g → **776.5 g** | UI, a gentle stop | The user's call: pouring stops only at the glass edge. |

The level in mm is no longer grams × 0.2 above the straight body (129 mm, about 645 g). Art maps volume (grams ÷ 1.074 × rise) to height with the jar's shoulder profile.

**Rounding (2026-12-22, arch-p8's question).** Art's fill table (`measure_jar_volume.py --table`) puts the brim at 723.4 mL; `BRIM_ML` is that value rounded to 723, and `BRIM_G` stays 776.5 g. The gap is 0.4 mL, about 0.1 mm under the lip at the 68 mm mouth and 0.06% of the volume, far inside the density's own uncertainty (1.00 to 1.19 g/mL, §23.1). `BRIM_G` is the authority for the pour stop and the overflow. The view draws a column of `BRIM_G` (723.0 mL) exactly at the lip: snap any volume of 723.0 mL or more to the lip height, so a full jar never shows a gap. Move both constants only if art changes the jar.

### 23.2 Overflow

**Rule.** After every step, the paste that doesn't fit leaves the jar:

```
m_in_jar = min(m_in_jar, BRIM_G / rise)        each step, after rise is updated
```

**Equivalent closed form (recommended).** The mass in the jar only ever falls between actions, and `peak_rise` is already the highest `rise` since the last action (§7 step 6). Division is monotonic, so the per-step rule gives exactly:

```
jar_g(s)      = min(mass_g, BRIM_G / peak_rise)
overflow_g(s) = mass_g - jar_g(s)               grams that ran over since the last action
```

`sim.py` v1.4 implements the closed form (`jar_g()`, `overflow_g()`). Checked in scratch in the design round: the per-step rule and the closed form agree to 1e-9 on every 60 s step in seven scenarios (brim-full 1:1:1 at 22 °C and 30 °C, 1:2:2 at 250 g, 1:5:5 at 550 g, a third-full 1:1:1, a 1:34 stiff feed, brim-full then the fridge after 1 h).

- **No new stored field.** `mass_g` keeps its meaning: grams after the last action (D-091 holds: it never drifts between actions). Everything that means "what is in the jar now" reads `jar_g(s)`: the info line's weight (§21.1), `hooch_g` (§21.3), the keep's top in `free_feed_bounds` and the keep clamp in `feed()` (`_kept`), the level and band drawing, and a share card's weight. The next action then sets `mass_g = kept + flour + water` as today, so the loss becomes permanent there.
- A stored `overflow_g` (game-designer's first form) gives identical numbers. Tech-architect's choice; the closed form needs no save migration.
- **Concentrations don't change.** What leaves is the same well-mixed paste as what stays, like a pour-out. `rise`, `peak_rise` and every rate are untouched. Only ratios drive the rates (V23), so states, smell and readouts are exactly those of a smaller feed at the same ratio (checked: a brim-full 1:1:1 and an 86 g 1:1:1 give identical `derive()` output every hour for 48 h).
- **No effect on `mold_risk` or health.** Mold stays neglect-only (§10). A spill is not a loss (D-002).
- **Catch-up.** `jar_g` is a pure function of stored fields, so any split of a run gives the same value (V17 holds as is).
- **Old saves.** Every save so far has `mass_g` ≤ 200 g and `peak_rise` ≤ 3.0, so 200 × 3 = 600 < 776.5 and `jar_g` = `mass_g`: nothing changes on load.
- **The lid.** `loose_lid` stays. It never lifts, bulges or pops; the paste squeezes out at the threads and runs down the outside (SCI §14.1). Hooks for art: the streak line reaches the brim whenever `overflow_g` > 0, and an outside smear shows while `overflow_g` > 0 and is wiped by the next action. A drying age for the smear isn't in the sim; age it from `since_feed_s` if wanted (approximate).

### 23.3 Thresholds

| Name | Rule | Basis |
|---|---|---|
| Capacity | kept + flour + water ≤ 776.5 g | Every action stirs (§22.2), so the stop counts the stirred grams at rise 1, not the height of a risen dome. The old "stir allowed on a jar over 200 g" rule (§22.1) becomes moot: `jar_g` is never over 776.5. |
| `little_room` note (game-designer) | jar_g after the action > BRIM_G ÷ RISE_MAX = 258.8 g | A jar should hold about 3 times the starter [KA24S]. At 258.8 g even the sim's highest rise (3.0x) just fits, so the note is honest at its edge. A note, never a stop; word it "little room to rise", never "it will overflow". |
| Spill line (`SPILL_LINE_G`) | `overflow_g` ≥ 5 g, rounded to 10 g in copy | Tuned. Under 5 g reads as a smear, not an event. |

**`rose_over_top` (D-128).** The event fires on the one 60 s step where the overflow since the last action first reaches the spill line:

```
rose_over_top(before, after) = overflow_g(before) < 5 g <= overflow_g(after)      evaluated on every step, catch-up included
```

- It fires at most once between two actions: `mass_g` doesn't change between actions and `peak_rise` never falls, so `overflow_g` never falls. A later rise with no feed (the fridge case, §23.5) adds to the spill but fires nothing new.
- An action resets it: the next action sets `mass_g` to what was kept plus what was added and `peak_rise` to 1, so `overflow_g` is 0 again.
- The journal line is written at the next action (commit or discard) from the total `overflow_g` then (game-mechanics §17). The total is final only at that action, never at the first exit from `at_peak`.
- A brim-full feed spills from its first step (rise > 1 after 60 s) and fires 3 minutes after the feed. A spill under 5 g never fires (V38 case 6).
- `sim.py`: `rose_over_top(before, after)`, `SPILL_LINE_G`, `little_room(total_g)`, `LITTLE_ROOM_G`.

What fits without spilling after a 1:1:1 feed at 22 °C (design-round scratch, feed_u 0.5): white 356.7 g (peak 2.177x), whole wheat 389.4 g (1.994x), spelt 389.2 g (1.995x), rye 427.0 g (1.818x).

### 23.4 Copy guard (rule 5)
- Allowed: "About {g} g ran down the jar." "Wipe it up." What ran out is discard.
- Never: exploded, burst, popped the lid, cracked the jar, ruined; scooping it back in; tasting or using what spilled (SCI §12.5, §14.1).

### 23.5 Vectors and traces

- **V33** changes in one check: capacity 200 g → 776.5 g. Its "tallest 200 g free feed stays under the 125 mm liner top" check stays true and stays as a record.
- **Traces T01 to T31 are byte-identical.** No trace row has `mass_g` × `peak_rise` above 544.6 g (T06: 210 g at 2.59x), under 776.5 g, so `jar_g` = `mass_g` in all of them. `trace` then `diff -rq OUTDIR tests/golden/reference_traces`: all 31 traces identical; `manifest.json` differs in two lines only, `"spec"` (v1.3 → v1.4) and `"capacity_g"` (200.0 → 776.5). The director chose to regenerate the manifest (2026-12-22), so it records the constants that wrote it.
- **V38 (new).** From `MATURE` at 22 °C, `counter`, loose lid, white_bread, feed_u 0.5 unless noted. A brim-full start is `MATURE`'s culture with more of it in the jar: `mass_g` set to 776.5 g, every concentration unchanged (a 258.8 g keep from 150 g would clamp). Its feed is 776.5 ÷ 3 = 258.8333 g of each, which sums to exactly 776.5. Values in brackets are feed_u 0, 0.5, 1. With V38, `vectors` ended "== Checks: 1955 run, 0 failed"; with V39 (§23.10) it ends "== Checks: 2058 run, 0 failed".

| # | Case | Expected (`sim.py` v1.4) |
|---|---|---|
| 1 | Brim-full 1:1:1 (3 × 258.833 g = 776.5 g), 72 h | All in the jar at rise 1; overflow from the first step (1.79 g after 60 s). jar_g at 1 h 670 to 680 g (675.30), at 4 h 440 to 447 (443.64), at 24 h 355 to 359 (356.744); overflow at 24 h 417 to 422 (419.756); peak_rise 2.17 to 2.19x (2.1766). `mass_g` never changes, `overflow_g` never falls and `jar_g` never rises between steps. `rose_over_top` exactly once, on step 3 (0.05 h). |
| 2 | The same, feed_u 0 and 1 | jar_g at 24 h 358.0 and 355.6 g (±1 g; 357.98, 355.58). One event each, at 0.05 h. |
| 3 | The same vs 3 × 86.28 g (258.8 g), every hour for 48 h | `derive()`, the smells and the smell check identical; rise within 1e-12 (V23: only ratios matter). The small feed never spills. |
| 4 | Case 1 at 72 h | hooch 1.0; `hooch_g` 106.5 to 107.5 g (107.02) = 0.3 × hooch × jar_g exactly (on mass_g it would be 232.95 g). |
| 5 | A keep of 500 g after 24 h | Clamped to jar_g 356.2 to 357.3 g (356.744), exactly `jar_g`; after the action overflow 0 and `mass_g` = the keep. `free_feed_bounds(jar_g)`: keep 5 g to jar_g, capacity 776.5 g. `feed_strength` reads the clamped keep. |
| 6 | 50 g + 100 g + 100 g (250 g), 48 h | No overflow and no event; peak 2.34 to 2.37x (2.3406, 2.3526, 2.3638), 585 to 591 g-equivalent. Under the line, from a start of 400 g: 1:1:1 of 361 g spills 3.5 to 4.9 g (4.256) with no event; 362 g spills 5.0 to 6.0 g (5.256) and fires once (6.15 h). |
| 7 | 50 g + 250 g + 250 g (550 g), 48 h | Overflow starts 5.25 to 5.6 h (5.55, 5.40, 5.27), one event 0.1 h later; overflow at 48 h 235 to 240 g (235.22, 237.32, 239.24). |
| 8 | Case 1, 1 h at the counter, then `fridge` 48 h | Overflow 100.6 to 101.8 g at 1 h; 181 to 187 g (181.75, 183.58, 185.42) at 24 h and the same at 48 h: it keeps creeping while the jar cools (the 1.5 h lag), then stops. peak_rise 1.30 to 1.32x. One `rose_over_top`, at 0.05 h, still at the counter; none in the fridge. |
| 9 | The same with 24 h in the `fridge`, then `counter` 12 h | A second rise with no feed: peak 1.72 to 1.76x (1.7433, 1.7404, 1.7371) 5.2 to 5.4 h after the move (5.40, 5.28, 5.18). Overflow grows from 183.6 g to 328 to 333 g (331.08, 330.33, 329.48). No second event. |
| 10 | Brim-full 1:1:1 at 30 °C (`env_at(30, 60)`, temp_c 30), 24 h | jar_g 346 to 350 g (348.97, 348.14, 347.35), peak 2.22 to 2.24x. |
| 11 | Any action of 258.8 g in all: 3 starts (`MATURE`, rye-converted, 36 h unfed) × keep 5, 50, 150 g × white, rye, and a rye-whole wheat-spelt mix × 40, 60, 100, 200% water; 48 h at the counter and 24 h at 30 °C (108 runs) | `overflow_g` exactly 0 at every step, no event (RISE_MAX bound). `LITTLE_ROOM_G` = 258.83 g; `little_room(258.8)` false, `little_room(258.9)` true. |
| 12 | Split invariance: case 1 for 120 h at the counter, and 1 h counter + 24 h fridge + 95 h counter, each split at random (1 to 180 steps) | Every field, `jar_g`, `overflow_g` and the event count (1) identical to one run (V17). |

Planted-bug check (scratch copies of `sim.py`, 2026-12-22): `hooch_g` on `mass_g` fails 2 checks, the keep clamp on `mass_g` 2, `jar_g` from `rise` instead of `peak_rise` 35, the event without its `before < 5 g` test 15, `BRIM_G` as the product 776.502 3.

### 23.6 Known simplifications
Folded into §20 (v1.4): the loss as an upper bound, one density, the thermal lag kept for any mass, no effect on `mold_risk`.

### 23.7 Share card (sim side)

What the sim can honestly give a card, and what it must block. Game-designer owns the card; ux-designer its layout.

| Field | From | Rule |
|---|---|---|
| Status word and icon | `derive()` state and cause, at the moment of the picture | Always both, never color alone (hard rule 7). |
| Picture | `VisualMapper.from_state()` of the same state | Never an older picture with a newer word (hard rule 2). |
| Age | Game layer: "Day N" since adoption (mechanics §1) | A care record; never "older is better" (SCI §14.3). |
| Feeds, last ratio, place | Game layer (the action log), not the sim | Place is a game place id, never a real location. |
| "Doubled" | `peak_rise` ≥ 1.85 (§14.1 `first_double`) | `peak_rise` resets at every action, so a stir or a splash of water clears it. |
| Grams | `jar_g` (§23.2) | Never the fed grams. |

- **Locked:** `moldy`. No card and no preview with a moldy jar.
- **Honest, no celebration:** `unhealthy`, or `mold_risk` ≥ 0.3 in any state (the watch stage: musty, dark hooch, a dry skin can show). The card shows the true status and its warning signs, with no badge, confetti or praise. game-designer may also choose to lock these.
- **Never on any card:** "safe", "healthy", "ready to bake" or "ready to eat"; health or probiotic claims; pH or any hidden value; smell lines (SCI §14.4).

### 23.8 Starting over (sim side)
- A fresh start uses an existing preset. The `restart` preset (a friend's starter, freshly fed: 150 g at `at_peak`, maturity 0.2, at the counter, Day 1, game-mechanics §8.2) is a gifted starter after [KANW]'s first feed (keep 50 g, feed 50 g flour and 50 g water), done by the friend and risen to its peak. [KANW] assumes a gift arrives unfed, so the friend's feed is **tuned**. By [KANW]'s test (ready once it reliably doubles within about 8 h of a feed) the preset is ready from the player's first feed: in `sim.py`, a 1:1:1 feed at the counter reaches the doubled line (1.85x, §14.1) at about 5.9 h and `at_peak` at about 6.8 h. Recommended.
- A from-scratch starter (flour and water, about 5 to 7 days [KASS]) would need a new early phase before `young`: a lag with no rise, a false rise on days 2 to 3 [SJb], then a culture forming. That is new state, new vectors and a new smell set. Out of Phase 8 scope unless the director asks (open decision).
- Start over resets: the starter (preset state), `mass_g` to the preset's grams, age to Day 1. The jar is washed (SCI §14.5). No sim value carries over.
- Hunger, hooch, the fridge and `unhealthy` are all fixable by feeding (§10, V31). A start-over confirm may say so; it must not imply the old starter was unsafe unless it was `moldy`.

### 23.9 Knobs
Folded into §19 (v1.4): `BRIM_G`, `PASTE_G_PER_ML`, `little_room`, the spill line, and `FREE` capacity 776.5 g.

### 23.10 The reference forecast's early exit (D-129; accepted, director, wave 1)

**Status: accepted (director, Phase 8 wave 1, 2026-12-22).** T1 builds it in `Forecast.reference_at_peak_s()`. `sim.py` has the reference: `early_exit_bounds()`, `rise_bounds()` and `reference_at_peak_s(after_feed, early_exit)`, checked by V39 (§18).

**The wait.** `Forecast.reference_at_peak_s(after_feed)` copies the post-feed state, sets `temp_c` to 22 °C and steps at the `counter` until the first `at_peak` step, for at most 2,880 steps (48 h). A feed that can never peak (D-129: a crumb, a pinch) runs all 2,880 steps before it returns -1.

**The exit.** Before deriving each step, compute two upper bounds on every later `rise`. Return -1 when either is at or under the `at_peak` floor (rise > 1.15, §12.1) less a 1e-6 margin.

```
once per call (flour_mix and culture_hydration don't change between actions, §7):
  sp, ab, rt  = speed, absorb, retain of the flour mix                        (§4)
  h_eff       = clamp(culture_hydration / ab, 1, 1000)                        (§22.4)
  dry_f, liq_f, thin_f = hyd_extremes(h_eff);   dry_k = dry_ferm(dry_f)       (§22.4, §22.5)
  hyd_ret     = clamp((100 / h_eff)^0.5, 0.6, 1.35)                           (§5)
  C = gas_gain × rt × hyd_ret × liq_f × dry_k / (eat × sp × thin_f)
  K = gas_gain × rt × hyd_ret × liq_f × dry_k² × ferm(22) × (1.5 + lab_gas × 1.5)

at step i, before derive():
  phi = rise + C × food
  m   = max(rise, 1 + K × food / (ks_food + food) / leak)
  if phi <= 1.15 - 1e-6 or m <= 1.15 - 1e-6:  return -1
```

**Proof that it returns the identical -1.** The run is at exactly 22 °C: `temp_c` is set to 22 and the counter is 22 °C, so §7 step 7 keeps it at 22.0. Between actions `flour_mix` and `culture_hydration` never change, so C, K and ferm(22) are constants. `at_peak` needs rise > 1.15. So it is enough to show that each bound, from step i on, is never exceeded by `rise`. Write G for the gain in r_rise (gas_gain × gas × rt × hyd_ret × liq_f × dry_k), D for the food use (−r_food = eat × act × sp), L = leak × (rise − 1) × (1 + leak_acid × acid) ≥ 0, and dt = 1/60 h.

1. **rise' ≤ rise + dt × G.** rise' = clamp(rise + dt × (G − L), 1, 3). rise ≥ 1 and G ≥ 0, so the lower clamp only lifts it to 1 ≤ rise + dt × G, and the upper clamp only lowers it.
2. **G ≤ C × D.** From §7, G ÷ D = C × (y + 0.35 l) ÷ (y + 0.6 l) × v ÷ min(1, 0.5 + 0.5 v) × mat_f, and every factor after C is at most 1 (l ≥ 0.001; v ≤ 1; mat_f ≤ 1). When D = 0, G = 0 too: both carry f, sf and dry_k.
3. **The food clamp never binds at 22 °C.** D ≤ eat × 1.35 × 2.4 × ferm(22) × (food ÷ ks_food) × (1100 ÷ 300), using sp ≤ 1.35, y + 0.6 l ≤ 2.4, sf ≤ food ÷ ks_food and thin_f ≤ 3.67. So dt × D ≤ 0.937 × food, and food' = food − dt × D exactly.
4. **Bound Φ never rises.** From 1 to 3: Φ' = rise' + C × food' ≤ rise + dt × G + C × food − C × dt × D ≤ Φ. So rise at any later step ≤ Φ there ≤ Φ at step i.
5. **Bound M is never passed.** Food never rises (r_food ≤ 0), so sf never rises, and with y, l ≤ 1.5, v ≤ 1, mat_f ≤ 1: G ≤ K × sf_i at every later step. Let R = 1 + K × sf_i ÷ leak. With L ≥ leak × (rise − 1), rise' ≤ max(1, (1 − dt × leak) × rise + dt × leak × R), a weighted mean of rise and R (dt × leak = 0.0014). So rise ≤ M implies rise' ≤ M, and by induction rise stays ≤ M from step i on.
6. If either bound at step i is ≤ 1.15 − 1e-6, neither step i nor any later step can be `at_peak`, so the full loop also returns -1. A state that turns moldy mid-run freezes (§7) and has no rise phase, so it can't peak either, and the bounds still hold.

The 1e-6 margin is far above float rounding. Measured over 1,493 full 48 h runs (below): Φ rose by at most 2.2e-16 in one step, and `rise` never passed an earlier M (largest excess 0.0).

**Scope.** Only `reference_at_peak_s`, because the proof needs a constant 22 °C. `peak_window` and `peak_s_at` run at the place's temperature with `temp_c` moving. There, step 3 holds only while ferm(T) ≤ 0.947 (T ≤ 23.05 °C), and K would need ferm's highest value over the path. `peak_window` already returns early for `dormant`, `hungry`, `unhealthy` and `moldy` (NO_WINDOW_STATES); `peak_s_at` (the feed comparison) doesn't. Not proposed unless the iPhone shows a wait there.

**What it saves (Python mirror of `reference_at_peak_s`, scratch, 2026-12-22).** 693 fixed cases (11 start states × 21 actions × 3 draws) and 800 seeded random cases (seed 129: random feeds and places before a random action): 1,493 cases, 0 differences.
- The 800 cases that return -1: 2,304,000 steps without the exit, 30,720 with it (98.7% fewer). Most exit at step 0.
- The other 693 cases return a time: the exit never fires, so the same steps and the same answer.
- Not caught: 5 of the 800 still run all 2,880 steps. Each rises past 1.15 but never reaches `at_peak` in 48 h, like a 120 h unfed starter (vigor 0.33) fed a near-crumb at 31.2% (it tops out at 1.16 to 1.17x), or a starter at the vigor floor on a 32% paste. Only a run tells those apart from the same feed that peaks at 47.5 h (test 15).
- Cost: two bounds per step (about ten float operations, beside a full `Sim.step` and `derive`), and two constants once per call.

**Tests for T1.** Each runs `reference_at_peak_s` with and without the exit and expects the identical value, and the exit at the step listed. Starts at 22 °C. `36 h unfed`: 1:1:1 (50 + 50 + 50) on `MATURE`, then 36 h at the counter. `14 d fridge`: 1:1:1, 1 h counter, 336 h fridge. `120 h unfed`: 1:1:1, then 120 h at the counter. `vigor 0.15`: `MATURE` with vigor and vigor_at_feed 0.15. `rye`: three rye conversion feeds (V22). White flour unless named; feed_u 0.5 unless listed as (0, 0.5, 1).

| # | Start | Action (kept + flour + water) | Returns | The exit |
|---|---|---|---|---|
| 1 | `MATURE` | Crumb: 50 + 100 + 0 (20%) | -1 | Step 0: C = K = 0, Φ = M = 1.0 |
| 2 | `MATURE` | 50 + 100 + 12 (29.6%, still a crumb) | -1 | Step 0: C = K = 0 |
| 3 | `MATURE` | 50 + 100 + 13 (30.4%, the dry ramp) | -1 | Step 0, by M only: Φ 1.3159 (C 0.3949), M 1.1338 (K 0.0118). The full run tops out at 1.029x |
| 4 | `MATURE` | Pinch: 150 (all) + 2 + 2 | -1 | Step 0, by Φ: food 0.026, Φ 1.0731 (M 5.41) |
| 5 | `36 h unfed` | Pinch: 150 + 2 + 2 | -1 | Step 0, Φ 1.0731 |
| 6 | `MATURE` | Stir only: 150 + 0 + 0 | -1 | Step 0: food 0, Φ = M = 1.0 |
| 7 | `MATURE` | Water only: 100 + 0 + 50 | -1 | Step 0 |
| 8 | `MATURE` | 1:1 at 567%: 20 + 20 + 160 | -1 | Step 0, by Φ: 1.0506 (C 0.0759; M 1.546) |
| 9 | `MATURE` | All water: 0.001 + 0 + 199.999 | -1 | Step 0 |
| 10 | `vigor 0.15` | 1:0.1: 100 + 10 + 10 | -1 | Step 140 (0, 0.5, 1): Φ falls as the food is used |
| 11 | `rye` | 1:1 at 33%: 20 + 20 white + 0 | -1 | Step 1478, 1465, 1453 (0, 0.5, 1) |
| 12 | `MATURE` | 1:1:1: 50 + 50 + 50 | 22,380, 21,960, 21,600 s | Never fires (Φ 2.875) |
| 13 | `MATURE` | 1:10:10: 10 + 100 + 100 | 49,200, 47,640, 46,200 s | Never fires |
| 14 | `MATURE` | 1:0.1: 100 + 10 + 10 | 5,280, 5,280, 5,220 s | Never fires |
| 15 | `14 d fridge` | 50 + 100 + 14 (31.2%) | -1, 171,120, 167,220 s (47.53 h at 0.5) | Never fires; feed_u 0 runs all 2,880 steps |
| 16 | `120 h unfed` | 50 + 100 + 14 (31.2%) | -1 (all three) | Never fires: all 2,880 steps (tops out at 1.16 to 1.17x) |
| 17 | Moldy | Any | -1 | Before the loop, as today |

V39 runs these 17 tests in `sim.py`, and a sweep of 11 starts × 21 actions × 3 draws (693 cases, 334 of them -1): the same value with and without the exit in every case, the same steps whenever a time comes back, and both bounds checked at every step of the full runs (largest Φ rise 0.0, largest rise above an earlier M 0.0). The exit cuts those -1 runs from 961,920 steps to 19,220. Any change to the §7 rates, the §12.1 `at_peak` rule, `RANGES` or the reference temperature means redoing the proof; tests 1 to 17 catch a drift in the meantime.
