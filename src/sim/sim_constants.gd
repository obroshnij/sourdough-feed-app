class_name SimConstants
extends RefCounted
## Spec v1 numbers (docs/starter-simulation-spec.md) and the canonical ids (docs/vision.md).
## The parameter tables mirror the `P`, `FLOURS`, `COVER_DRY`, `CONTAINER_DRY` and `LOCATIONS` tables in
## tools/sim-reference/sim.py exactly. Change them only together with the spec and the reference.

# --- time grid (architecture.md §5.1)
const DT_S: float = 60.0
const GRID_S: int = 60
const CATCH_UP_CAP_S: int = 14 * 86400
const CATCH_UP_CAP_STEPS: int = 20160
const AWAY_SUMMARY_MIN_S: int = 3600

# --- temperature response (spec §3)
const Y_TMIN: float = 8.0
const Y_TOPT: float = 27.0
const Y_TMAX: float = 36.0
const L_TMIN: float = 3.5
const L_TOPT: float = 32.5
const L_TMAX: float = 41.0
const TAU_H: float = 1.5
const T_ENV_MIN: float = 0.0
const T_ENV_MAX: float = 40.0
## Spec v1.2 §21.2, sim.py's TEMP_TREND_C (D-091, D-096): the info line says "warming up" or "cooling down"
## while the starter's temp_c is more than this from the place's temperature (StarterSnapshot.trend_of).
const TEMP_TREND_C: float = 2.0

# --- hooch grams (spec v1.2 §21.3; sim.py's HOOCH_MASS_FRAC). FeedLimits.hooch_g() reads it.
## Hooch 1 is a third of the column, a bit lighter than paste: hooch_g = HOOCH_MASS_FRAC x hooch x mass_g.
const HOOCH_MASS_FRAC: float = 0.3

# --- 6D free feeding (spec v1.3 §22.1, §22.7; sim.py's FREE dict and P's kept_min_g and culture_hyd_max).
# FeedLimits and JarDraft read these (architecture §17.3). 6C's hand-feed bounds (sim.py's HAND) are not ported.
# --- Phase 8: fill to the brim and the spill (spec v1.4 §23.1 to §23.3, D-128, ADR-025). Sim.jar_g(),
# Sim.overflow_g(), FeedLimits, JarDraft and VisualMapper read them.
## The jar's volume to the glass edge in ml (art's 723.4 ml measure of jar_v0.glb, rounded; JarFill.BRIM_SNAP_ML).
const BRIM_ML: float = 723.0
## Grams of stirred paste per ml, for every mix (spec §23.1, §23.10). Grams to volume for the level and the brim.
const PASTE_G_PER_ML: float = 1.074
## The brim in grams: the pour stop and the overflow line. A literal, never BRIM_ML * PASTE_G_PER_ML
## (776.5020000000001), so no float noise reaches the UI or a trace manifest.
const BRIM_G: float = 776.5
## The most the jar holds, every part counted (FREE['capacity_g']): BRIM_G since Phase 8 wave 1 (200 g in 6D). Pours
## stop at it. Kept as the 6D name for sim.py's FREE knob and the tests that read it; new code reads BRIM_G. Moves to
## ContainerProfile when a second container ships (P2).
const JAR_CAPACITY_G: float = BRIM_G
## The smallest overflow (g) that gets the rose_over_top event and a journal line (spec §23.3's spill line).
const SPILL_LINE_G: float = 5.0
## The little_room note's edge (spec §23.3, §23.9): BRIM_G / RISE_MAX, 258.83 g, as sim.py has it. FeedLimits.little_room().
const LITTLE_ROOM_G: float = BRIM_G / RISE_MAX
## What a spoon can't get out, of the total contents (FREE['scrape_g']). A pour-out stops at it.
const SCRAPE_G: float = 5.0
## The usual range, for soft notes only, both ends inclusive: flour / kept, and the jar's hydration in %.
const USUAL_RATIO_MIN: float = 1.0
const USUAL_RATIO_MAX: float = 10.0
const USUAL_HYD_MIN: float = 60.0
const USUAL_HYD_MAX: float = 125.0
## How far past an edge of the usual range a value may sit and still count as on it (FREE['usual_eps'], spec
## §22.7, QA-P6-51), in the compared value's own unit: the flour / kept ratio, or hydration in %. A pour-out
## scales every part by a float, so a 150 g jar poured to 50 g keeps 50.00000000000001 g; without this, 50 g of
## flour on it would read as a small feed. 1e-9 is far above that noise (about 1e-14) and far below any real
## step (0.001 g on a 5 g keep moves the ratio by 2e-4).
const USUAL_EPS: float = 1e-9
## Spec §22.1's numeric guards: the least culture a feed keeps (g), and the most culture_hydration (%). Not game
## limits. Sim.feed(), FeedLimits.check() and JarDraft.hydration_pct() use them.
const KEPT_MIN_G: float = 0.001
const CULTURE_HYD_MAX: float = 10000.0
## Spec §22.3 feed strength q: full at a fresh flour share of this (about 1:0.33 at 100%).
const FRESH_FULL: float = 0.40
## Spec §22.4: the effective hydration (culture_hydration / the mix's absorb) as the rates read it, clamped.
const H_EFF_MIN: float = 1.0
const H_EFF_MAX: float = 1000.0
## Spec §22.4 dry end: dry_f is 0 at an effective 20%, 1 from 40%; dormant (dry) and a crumb below dry_f 0.5;
## fermentation fades in over dry_f 0.5 to 0.6 (an effective 30 to 32%, sci's 3d2ad3e).
const DRY_ZERO: float = 20.0
const DRY_FULL: float = 40.0
const DRY_DORMANT: float = 0.5
const DRY_RAMP: float = 0.1
## Spec §22.5 wet end: the gas held falls from an effective 200% to 500% (to WET_RET_MIN), and food use per culture
## gram is (100 + h_eff) / THIN_REF above 200%.
const WET_FROM: float = 200.0
const WET_TO: float = 500.0
const WET_RET_MIN: float = 0.1
const THIN_REF: float = 300.0

# --- rates (spec §7, §19)
const MU_Y: float = 0.405
const MU_L: float = 0.540
const KS_FOOD: float = 0.03
const CAP: float = 1.5
const POP_FLOOR: float = 0.001
const DEATH_Y: float = 0.012
const DEATH_L: float = 0.006
const EAT: float = 0.16
const LAB_GAS: float = 0.35
const GAS_GAIN: float = 0.45
const LEAK: float = 0.085
const LEAK_ACID: float = 0.5
const ACID_RATE: float = 0.22
const ACID_STARVE: float = 0.02
const L_ACID_STOP: float = 0.95
const Y_ACID_STOP: float = 1.15
const HOOCH_RATE: float = 0.022
const HOOCH_DELAY_H: float = 6.0
const VIGOR_GRACE_H: float = 8.0
const VIGOR_LOSS: float = 0.0075
const VIGOR_GAIN: float = 0.11
const VIGOR_FLOOR: float = 0.15
const MOLD_ONSET_H: float = 24.0
const MOLD_RATE: float = 0.0070
const MOLD_MULT_CAP: float = 2.2
const MOLD_SLOW: float = 0.6
const MOLD_FEED_KEEP: float = 0.3
const MOLD_DECAY: float = 0.02
const DRY_RATE: float = 0.045
const MAT_STEP: float = 0.01024
const MAT_W_CAP: float = 2.5

# --- derivation (spec §12)
const HUNGRY_FOOD: float = 0.10
const DORMANT_COLD_FERM: float = 0.30
const DORMANT_STARVED_H: float = 60.0
const RECOVER_VIGOR: float = 0.6
const RECOVER_AT_FEED: float = 0.75
const MOLD_WATCH: float = 0.3
const MOLD_WARN: float = 0.5
## spec v1.1 §13.1: a smell is "faint" when every non-musty intensity is under this (after cold damping).
const SMELL_FAINT_MAX: float = 0.30

# --- clamping ranges (spec §1)
const STARVED_H_MAX: float = 336.0
const RISE_MIN: float = 1.0
const RISE_MAX: float = 3.0

# --- tables (spec §2.2, §4). Flour columns: speed, acid, absorb, retain.
const FLOURS: Dictionary = {
	&"white_bread": [1.00, 1.00, 1.00, 1.00],
	&"whole_wheat": [1.20, 1.35, 1.12, 0.85],
	&"rye": [1.35, 1.70, 1.25, 0.65],
	&"spelt": [1.10, 1.10, 0.95, 0.85],
}
const COVER_DRY: Dictionary = {&"loose_lid": 0.35, &"cloth": 1.0, &"tight_lid": 0.05}
const CONTAINER_DRY: Dictionary = {
	&"classic_jar": 1.0, &"wide_mouth_jar": 1.3, &"ceramic_crock": 1.0, &"fermentation_vessel": 0.3,
}
## location id -> [temperature_c, humidity_pct, temperature_min_c, temperature_max_c]
const LOCATIONS: Dictionary = {
	&"counter": [22.0, 50.0, 22.0, 22.0],
	&"warm_spot": [26.0, 40.0, 26.0, 26.0],
	&"window_sill": [18.0, 55.0, 18.0, 18.0],
	&"fridge": [4.0, 70.0, 4.0, 4.0],
	&"proofing_box": [26.0, 60.0, 24.0, 30.0],
}

# --- canonical ids (vision.md). LINT-09 compares these with vision.md.
const STATES: Array[StringName] = [
	&"freshly_fed", &"developing", &"active", &"near_peak", &"at_peak", &"collapsing",
	&"hungry", &"dormant", &"recovering", &"unhealthy", &"moldy",
]
const RISE_PHASES: Array[StringName] = [
	&"hungry", &"freshly_fed", &"at_peak", &"collapsing", &"developing", &"near_peak", &"active",
]
const ACTIONS: Array[StringName] = [&"feed", &"smell", &"inspect", &"environment", &"journal"]
const FLOUR_IDS: Array[StringName] = [&"white_bread", &"whole_wheat", &"rye", &"spelt"]
const LOCATION_IDS: Array[StringName] = [&"counter", &"warm_spot", &"fridge", &"window_sill", &"proofing_box"]
const CONTAINER_IDS: Array[StringName] = [&"classic_jar", &"wide_mouth_jar", &"ceramic_crock", &"fermentation_vessel"]
const COVER_IDS: Array[StringName] = [&"loose_lid", &"cloth", &"tight_lid"]
const INSPECT_KINDS: Array[StringName] = [&"bubbles", &"consistency", &"height", &"surface", &"development"]
## Spec §13 order. Ties in the smell list sort by this order.
const DESCRIPTORS: Array[StringName] = [
	&"wet_flour", &"mildly_fruity", &"fresh_yeasty", &"yogurt", &"pleasantly_tangy",
	&"strongly_acidic", &"alcohol", &"acetone", &"cheesy", &"musty",
]
const TIERS: Array[StringName] = [&"info", &"nudge", &"attention"]
const MATURITY_STAGES: Array[StringName] = [&"young", &"steady", &"mature", &"seasoned"]
## Lower bounds of each maturity stage (spec §9).
const MATURITY_STAGE_MIN: Array[float] = [0.0, 0.33, 0.50, 0.83]


static func maturity_stage(maturity: float) -> StringName:
	var stage: StringName = MATURITY_STAGES[0]
	for i: int in MATURITY_STAGES.size():
		if maturity >= MATURITY_STAGE_MIN[i]:
			stage = MATURITY_STAGES[i]
	return stage
