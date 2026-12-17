class_name FeedBounds
extends RefCounted
## The hand-feed bounds (spec v1.2 §21.4, game-mechanics §15.4, data-models §4.2, architecture §16.2). Pure.
## cap() mirrors cap_hand_feed() in tools/sim-reference/sim.py exactly: the caps in the order keep, flour,
## water, with the same float operations in the same order (`f * hyd_min / 100.0`, never `f * 0.5`), so HF-01's
## seeded sweep against `sim.py caps` compares within DIFF-01's tolerance. The numbers live in SimConstants
## (HAND_*, HOOCH_MASS_FRAC). Never saved.
##
## cap() returns a PackedFloat64Array, not the Vector3 data-models §4.2 names: Vector3 is 32-bit in this build,
## so 37.123456789 comes back as 37.1234550 and could never match the reference to 1e-9.

## The visual floor (mechanics §15.4, tech-architect): FeedDraft.can_advance() waits under it on Water. Not in
## cap() and not in check(): the sim is fine at 20 g (spec §21.4).
const TOTAL_MIN_G: float = 50.0
## check()'s float tolerance, under the 0.5 g data-models allows. Only float noise needs it: a hand feed is whole
## grams inside whole-gram bounds, and every 6A amount sits well inside the bounds.
const CHECK_TOL_G: float = 0.01
## The reference model's note ids (hand_feed_notes()).
const NOTE_THIN: StringName = &"thin_feed"
const NOTE_BIG: StringName = &"big_feed"


## Spec §21.3, sim.py's hooch_g(s): grams of hooch in the jar. Part of mass_g; a pour-off lowers the scale by it.
static func hooch_g(s: StarterState) -> float:
	return SimConstants.HOOCH_MASS_FRAC * s.hooch * s.mass_g


## `jar_g` for cap(): mass_g, less hooch_g() after a pour-off.
static func jar_g(s: StarterState, hooch_choice: StringName) -> float:
	if hooch_choice == &"pour_off":
		return s.mass_g - hooch_g(s)
	return s.mass_g


## cap_hand_feed(jar_g, kept, flour, water): [kept, flour, water], each clamped in that order. Every result is a
## feed check() accepts. The ranges are never empty (spec §21.4). Python's clamp is `lo if x < lo else (hi if
## x > hi else x)`, which is clampf() for lo <= hi.
static func cap(jar: float, kept_g: float, flour_g: float, water_g: float) -> PackedFloat64Array:
	var k: float = clampf(kept_g, minf(SimConstants.HAND_KEPT_MIN, jar), minf(SimConstants.HAND_KEPT_MAX, jar))
	var f_lo: float = maxf(SimConstants.HAND_FLOUR_MIN, SimConstants.HAND_FLOUR_PER_KEPT_MIN * k)
	var f_hi: float = (SimConstants.HAND_TOTAL_MAX - k) / 2.0
	var f: float = clampf(flour_g, f_lo, f_hi)
	var w_lo: float = f * SimConstants.HAND_HYD_MIN / 100.0
	var w_hi: float = minf(f * SimConstants.HAND_HYD_MAX / 100.0, SimConstants.HAND_TOTAL_MAX - k - f)
	var w: float = clampf(water_g, w_lo, w_hi)
	return PackedFloat64Array([k, f, w])


## What FeedAction.validate() calls after its moldy and canonical-id checks (6C, D-094). Keep from
## min(5, jar_g) to min(100, mass_g), so 6A's keep-all of the whole jar (D-090) passes; flour and water as in
## cap(), on the flour total; at most 200 g in all. &"", REASON_KEEP_RANGE, REASON_FLOUR, REASON_WATER or
## REASON_MASS. Each bound gets CHECK_TOL_G, so a cap() result never fails on float noise.
static func check(action: FeedAction, state: StarterState) -> StringName:
	var e: float = CHECK_TOL_G
	var k: float = action.kept_g
	var jar: float = jar_g(state, action.hooch_choice)
	if k < minf(SimConstants.HAND_KEPT_MIN, jar) - e or k > minf(SimConstants.HAND_KEPT_MAX, state.mass_g) + e:
		return GameAction.REASON_KEEP_RANGE
	var f: float = action.flour_total_g()
	if f < maxf(SimConstants.HAND_FLOUR_MIN, SimConstants.HAND_FLOUR_PER_KEPT_MIN * k) - e:
		return GameAction.REASON_FLOUR
	if f > (SimConstants.HAND_TOTAL_MAX - k) / 2.0 + e:
		return GameAction.REASON_FLOUR
	var w: float = action.water_g
	if w < f * SimConstants.HAND_HYD_MIN / 100.0 - e or w > f * SimConstants.HAND_HYD_MAX / 100.0 + e:
		return GameAction.REASON_WATER
	if k + f + w > SimConstants.HAND_TOTAL_MAX + e:
		return GameAction.REASON_MASS
	return &""


## hand_feed_notes(): NOTE_THIN under 1:1, NOTE_BIG past 1:10. Soft notes, never caps. Nothing for no keep.
static func notes(kept_g: float, flour_g: float) -> Array[StringName]:
	var out: Array[StringName] = []
	if kept_g <= 0.0:
		return out
	var r: float = flour_g / kept_g
	if r < SimConstants.HAND_NOTE_RATIO_MIN:
		out.append(NOTE_THIN)
	if r > SimConstants.HAND_NOTE_RATIO_MAX:
		out.append(NOTE_BIG)
	return out
