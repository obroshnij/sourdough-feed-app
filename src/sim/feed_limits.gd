class_name FeedLimits
extends RefCounted
## 6D's only limits on a feed (D-115; spec v1.3 §22.1, §22.7; architecture §17.3; data-models §4.3). Pure, never
## saved. Replaces 6C's FeedBounds (removed in 6D's wave 3).
##
## The hard limits are physical: the jar holds BRIM_G in all (spec v1.4 §23.3; it was 200 g in 6D), and a pour-out
## always leaves SCRAPE_G of the total. There is no flour minimum, no hydration range and no ratio cap, so a feed with no flour (an adjust) is
## valid. The usual range (flour / kept 1 to 10, the jar's hydration 60 to 125%) only ever gives soft notes.
##
## FeedAction.validate() ends with check(). notes() runs Sim.feed() from spec §22 on a copy.

## check()'s float tolerance on every limit (architecture §17.3).
const CHECK_TOL_G: float = 0.01

# --- the soft notes, sim.py's usual_notes() ids in display order (spec §22.7). Copy keys are ux's and
# narrative's (COUNTER_NOTE_SMALL_FEED, _BIG_FEED, _DRY, _STIFF, _RUNNY; ux §25.7). At most one ratio note, then
# at most one hydration note.
const NOTE_SMALL_FEED: StringName = &"small_feed"
const NOTE_BIG_FEED: StringName = &"big_feed"
const NOTE_DRY: StringName = &"dry"
const NOTE_STIFF: StringName = &"stiff"
const NOTE_RUNNY: StringName = &"runny"
const NOTES: Array[StringName] = [NOTE_SMALL_FEED, NOTE_BIG_FEED, NOTE_DRY, NOTE_STIFF, NOTE_RUNNY]


## Spec §21.3, §23.2, sim.py's hooch_g(s): grams of hooch in the jar. Part of Sim.jar_g() (v1.4: what ran over the
## top is gone); a pour-off lowers the scale by it. Moved from 6C's FeedBounds.
static func hooch_g(s: StarterState) -> float:
	return SimConstants.HOOCH_MASS_FRAC * s.hooch * Sim.jar_g(s)


## The jar a feed starts from: Sim.jar_g() (what is in the jar now, spec v1.4 §23.2), less hooch_g() after a
## pour-off of hooch the jar shows. Hooch under CatchUp.HOOCH_VISIBLE stays in the keep, as begin_feed() leaves
## it (QA-P6-44: otherwise a full jar with a trace of hooch refused every commit). A different function from
## Sim.jar_g(), despite the name.
static func jar_g(s: StarterState, hooch_choice: StringName) -> float:
	var in_jar: float = Sim.jar_g(s)
	if hooch_choice == &"pour_off" and s.hooch >= CatchUp.HOOCH_VISIBLE:
		return in_jar - hooch_g(s)
	return in_jar


## Spec v1.4 §23.3, sim.py's little_room(total_g): the quiet "little room to rise" note (COUNTER_NOTE_ROOM), never
## a stop. True when the stirred grams after the action (jar_g then, since the action resets peak_rise to 1) are
## over LITTLE_ROOM_G, BRIM_G / RISE_MAX (258.8 g): at or under it even the sim's highest rise fits under the brim.
static func little_room(total_g: float) -> bool:
	return total_g > SimConstants.LITTLE_ROOM_G


## What FeedAction.validate() calls after its moldy, canonical-id, non-negative and hooch-choice checks (from
## p6d_core). Each limit has CHECK_TOL_G:
## - the keep from KEPT_MIN_G (Sim.feed()'s floor, spec §22.1) to Sim.jar_g(state), else REASON_KEEP_RANGE;
## - the total at least min(SCRAPE_G, jar_g()), else REASON_KEEP_RANGE;
## - the total at most max(BRIM_G, jar_g()), else REASON_MASS. jar_g() is never over BRIM_G (spec §23.3), so the
##   max is a guard only (it kept 6D's stir valid on a jar over its 200 g).
## &"" when the action fits.
static func check(action: FeedAction, state: StarterState) -> StringName:
	var e: float = CHECK_TOL_G
	var k: float = action.kept_g
	if k < SimConstants.KEPT_MIN_G - e or k > Sim.jar_g(state) + e:
		return GameAction.REASON_KEEP_RANGE
	var total: float = action.mass_after_g()
	var jar: float = jar_g(state, action.hooch_choice)
	if total < minf(SimConstants.SCRAPE_G, jar) - e:
		return GameAction.REASON_KEEP_RANGE
	if total > maxf(SimConstants.BRIM_G, jar) + e:
		return GameAction.REASON_MASS
	return &""


## The soft notes for `action` on `s`, in NOTES order: NOTE_SMALL_FEED (flour / kept under USUAL_RATIO_MIN) or
## NOTE_BIG_FEED (over USUAL_RATIO_MAX); then NOTE_DRY (Sim.dry_factor() of the fed copy under 0.5), else
## NOTE_STIFF (the jar's hydration under USUAL_HYD_MIN) or NOTE_RUNNY (over USUAL_HYD_MAX). Both ends of the
## usual range are inclusive, within SimConstants.USUAL_EPS, so float noise from a pour-out never crosses an edge
## (QA-P6-51). No ratio note without flour, and nothing at all before flour or water goes in.
## Mirrors usual_notes() in sim.py by running Sim.feed() on a copy, so a note never disagrees with the jar.
## Never a block.
static func notes(s: StarterState, action: FeedAction) -> Array[StringName]:
	var out: Array[StringName] = []
	var flour: float = action.flour_total_g()
	if flour > 0.0:
		var r: float = flour / Sim.kept(s, action.kept_g)
		if r < SimConstants.USUAL_RATIO_MIN - SimConstants.USUAL_EPS:
			out.append(NOTE_SMALL_FEED)
		elif r > SimConstants.USUAL_RATIO_MAX + SimConstants.USUAL_EPS:
			out.append(NOTE_BIG_FEED)
	if flour <= 0.0 and action.water_g <= 0.0:
		return out
	var n: StarterState = s.copy()
	if not Sim.feed(n, action.kept_g, action.flour_g, action.water_g, 0.5, action.hooch_choice == &"stir_in"):
		return out
	if Sim.is_crumb(n):
		out.append(NOTE_DRY)
	elif n.culture_hydration < SimConstants.USUAL_HYD_MIN - SimConstants.USUAL_EPS:
		out.append(NOTE_STIFF)
	elif n.culture_hydration > SimConstants.USUAL_HYD_MAX + SimConstants.USUAL_EPS:
		out.append(NOTE_RUNNY)
	return out
