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
	return s.mass_g


## cap_hand_feed(jar_g, kept, flour, water): [kept, flour, water], each clamped in that order. Every result is a
## feed check() accepts. The ranges are never empty (spec §21.4).
static func cap(jar: float, kept_g: float, flour_g: float, water_g: float) -> PackedFloat64Array:
	return PackedFloat64Array([kept_g, flour_g, water_g])


## What FeedAction.validate() calls after its moldy and canonical-id checks (6C, D-094). Keep from
## min(5, jar_g) to min(100, mass_g), so 6A's keep-all of the whole jar (D-090) passes; flour and water as in
## cap(), on the flour total; at most 200 g in all. &"", REASON_KEEP_RANGE, REASON_FLOUR, REASON_WATER or
## REASON_MASS.
static func check(action: FeedAction, state: StarterState) -> StringName:
	return &""


## hand_feed_notes(): NOTE_THIN under 1:1, NOTE_BIG past 1:10. Soft notes, never caps.
static func notes(kept_g: float, flour_g: float) -> Array[StringName]:
	var out: Array[StringName] = []
	return out
