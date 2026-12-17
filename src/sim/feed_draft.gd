class_name FeedDraft
extends RefCounted
## A hand feed in progress (D-088, D-094; data-models §4.2, architecture §16.2). Pure, and never saved: T3's
## HandFeedFlow holds the one instance in memory, so a kill can't apply half a feed (ADR-018). The commit is
## Session.apply(draft.to_action()), once, when the lid goes back on.
##
## Grams. The draft holds the measured grams as floats, so a hold's small steps add up. The scale shows whole
## grams (roundf, half away from zero; scale_g()), and to_action() hands the sim exactly those whole grams. Every
## bound the draft applies is in whole grams inside FeedBounds.cap()'s: the flour top is (200 - kept) / 2 rounded
## down (97 g at a 5 g keep, mechanics §15.4), the water floor half the flour rounded up. So a draft whose every
## step passed can_advance() gives an action that is a fixed point of cap() and passes FeedBounds.check(). The
## one exception: a jar whose weight isn't whole, kept whole, keeps its exact weight (to_action()).
##
## Inputs. Bus.hand_feed_input(step, amount) goes through apply_input(), which says what each step's amount
## means. Setters clamp and return what they accepted, so T3 answers with Bus.hand_feed_changed.
##
## Back rules (mechanics §15.5, ux §24.5). Discard stays open until flour goes in. Flour and water are add-only,
## and the player may move between them until stirring starts. After that the grams are locked. back_step() says
## where ‹ goes. The step order and Next are T3's (HandFeedFlow); can_advance() says what Next waits for.

# --- steps (mechanics §15.2). `step` is one of STEPS; T3 sets it. STEP_DONE is the flow's end, set before apply().
const STEP_OPEN_LID: StringName = &"open_lid"
const STEP_HOOCH: StringName = &"hooch"
const STEP_DISCARD: StringName = &"discard"
const STEP_FLOUR: StringName = &"flour"
const STEP_WATER: StringName = &"water"
const STEP_STIR: StringName = &"stir"
const STEP_BAND: StringName = &"band"
const STEP_CLOSE_LID: StringName = &"close_lid"
const STEP_DONE: StringName = &"done"
const STEPS: Array[StringName] = [
	STEP_OPEN_LID, STEP_HOOCH, STEP_DISCARD, STEP_FLOUR, STEP_WATER, STEP_STIR, STEP_BAND, STEP_CLOSE_LID,
]

# --- how a hand feed ends: Bus.hand_feed_ended(ending) (architecture §16.5)
const ENDING_APPLIED: StringName = &"applied"
const ENDING_CANCELED: StringName = &"canceled"
const ENDING_REFUSED: StringName = &"refused"
const ENDING_MOLD: StringName = &"mold"
const ENDING_EXPIRED: StringName = &"expired"
const ENDINGS: Array[StringName] = [ENDING_APPLIED, ENDING_CANCELED, ENDING_REFUSED, ENDING_MOLD, ENDING_EXPIRED]

## A background shorter than this (Session's catch-up span) resumes the feed; this long or longer drops it.
const RESUME_MAX_S: int = 600
## band_k when the band step was skipped.
const BAND_SKIPPED: float = -1.0
const HOOCH_POUR_OFF: StringName = &"pour_off"
const HOOCH_STIR_IN: StringName = &"stir_in"

# --- what Next waits for and the bound notes (narrative's keys, game-copy §7.3). can_advance() returns one of
# the WAIT keys; limit_key() one of the LIMIT keys; notes() NOTE_THIN and NOTE_BIG.
const NOTE_KEEP_MIN: StringName = &"HAND_NOTE_KEEP_MIN"
const NOTE_KEEP_MAX: StringName = &"HAND_NOTE_KEEP_MAX"
const NOTE_FLOUR_MIN: StringName = &"HAND_NOTE_FLOUR_MIN"
const NOTE_FLOUR_MAX: StringName = &"HAND_NOTE_FLOUR_MAX"
const NOTE_WATER_MIN: StringName = &"HAND_NOTE_WATER_MIN"
const NOTE_WATER_MAX: StringName = &"HAND_NOTE_WATER_MAX"
const NOTE_TOTAL_MIN: StringName = &"HAND_NOTE_TOTAL_MIN"
const NOTE_TOTAL_MAX: StringName = &"HAND_NOTE_TOTAL_MAX"
const NOTE_THIN: StringName = &"HAND_NOTE_THIN"
const NOTE_BIG: StringName = &"HAND_NOTE_BIG"
## Not a copy key: Next is hidden on Stir (ux §24.3), and the step goes on once `stir` reaches 1.
const WAIT_STIR: StringName = &"stir_unfinished"

## One of STEPS, or STEP_DONE.
var step: StringName = STEP_OPEN_LID
## g. mass_g when the feed began.
var jar_g: float = 0.0
## g. FeedBounds.hooch_g() when the feed began, when there was visible hooch (a Hooch step); else 0.
var hooch_g: float = 0.0
## g, 0..hooch_g. Poured off so far (pour_hooch()). Any pouring makes the choice pour_off.
var hooch_poured_g: float = 0.0
## pour_off or stir_in. stir_in until any hooch pours when there is a Hooch step; pour_off when there is none.
var hooch_choice: StringName = HOOCH_POUR_OFF
## g. The starter left in the jar: all of it until the discard.
var kept_g: float = 0.0
## g. Flour added.
var flour_g: float = 0.0
## g. Water added.
var water_g: float = 0.0
## One canonical flour per hand feed.
var flour_id: StringName = &"white_bread"
## The suggested amount, a marker on the scale. Never required. Null on a refused draft.
var target: FeedAction = null
## 0..1. Mixing progress. The sim has no mixing term.
var stir: float = 0.0
## 0..1, where the player slid the band, or BAND_SKIPPED.
var band_k: float = BAND_SKIPPED
## Set, and nothing else, when Session.begin_hand_feed() refuses: REASON_NOT_READY, MOLD_FEED_BLOCKED,
## REASON_EMPTY_JAR (or REASON_FLOUR for a flour id that isn't canonical).
var reason_key: StringName = &""


## True when a background with this catch-up span keeps the feed: not reanchored, and to_unix - from_unix under
## RESUME_MAX_S. Catch-up runs grid point to grid point (to_unix is grid(now), D-110), so an absence of 9:00
## or less always resumes, 10:00 or more always drops, and 9:01 to 9:59 depends on the phase (architecture §16.5). A clock that went
## backwards gives an empty or negative span (hold), which resumes. T2 and T3 both call it on Session.resumed.
## No summary resumes (nothing was caught up).
static func survives_resume(summary: CatchUpResult) -> bool:
	if summary == null:
		return true
	return not summary.reanchored and summary.to_unix - summary.from_unix < RESUME_MAX_S


## True when Session.begin_hand_feed() refused this draft (reason_key is set).
func is_refused() -> bool:
	return reason_key != &""


## g. The starter in the jar before the discard: jar_g less the hooch poured off.
func available_g() -> float:
	return maxf(0.0, jar_g - hooch_poured_g)


## Discard: keeps `g` grams. Only down (starter can't be put back), never under the keep floor (min(5 g, the
## jar)), and only until flour goes in. Returns kept_g after the change.
func set_kept(g: float) -> float:
	if flour_g > 0.0:
		return kept_g
	kept_g = clampf(g, minf(_keep_floor(), kept_g), kept_g)
	return kept_g


## Flour: adds up to `g` grams, never past the flour top or the 200 g total, and not once stirring starts.
## Returns the grams added (0 or more).
func add_flour(g: float) -> float:
	if g <= 0.0 or stir > 0.0:
		return 0.0
	var before: float = flour_g
	flour_g = maxf(flour_g, minf(flour_g + g, _flour_top()))
	return flour_g - before


## Water: adds up to `g` grams, never past 150% of the flour or the 200 g total, and not once stirring starts.
## Returns the grams added (0 or more).
func add_water(g: float) -> float:
	if g <= 0.0 or stir > 0.0:
		return 0.0
	var before: float = water_g
	water_g = maxf(water_g, minf(water_g + g, _water_top()))
	return water_g - before


## Hooch: pours off up to `g` grams (the scale drops by it). Any pouring makes the choice pour_off. Not once
## flour is in. Returns the grams poured.
func pour_hooch(g: float) -> float:
	if g <= 0.0 or flour_g > 0.0:
		return 0.0
	var poured: float = minf(g, hooch_g - hooch_poured_g)
	if poured <= 0.0:
		return 0.0
	hooch_poured_g += poured
	hooch_choice = HOOCH_POUR_OFF
	kept_g = minf(kept_g, available_g())
	return poured


## Hooch's Next (mechanics §15.2): before any pouring, stir it in; once any has poured, pour off the rest.
func finish_hooch() -> void:
	if hooch_poured_g > 0.0:
		pour_hooch(hooch_g - hooch_poured_g)
	elif hooch_g > 0.0:
		hooch_choice = HOOCH_STIR_IN


## Stir: adds `amount` of mixing progress, up to 1. Returns the progress added.
func add_stir(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var before: float = stir
	stir = minf(1.0, stir + amount)
	return stir - before


## Band: where the player slid it, 0..1. A negative `k` means skipped (BAND_SKIPPED). Returns band_k.
func set_band(k: float) -> float:
	band_k = BAND_SKIPPED if k < 0.0 else clampf(k, 0.0, 1.0)
	return band_k


## Bus.hand_feed_input(step, amount), clamped through the draft. amount is: grams poured in `hooch`, grams
## removed in `discard`, grams added in `flour` and `water`, progress added in `stir`, the band's level 0..1 in
## `band`. Returns what was accepted, in the same unit (for `band`, the level). An input for any step but the
## draft's own `step` accepts nothing (a stale gesture), as do the other steps.
func apply_input(input_step: StringName, amount: float) -> float:
	if input_step != step:
		return 0.0
	match input_step:
		STEP_HOOCH:
			return pour_hooch(amount)
		STEP_DISCARD:
			if amount <= 0.0:
				return 0.0
			var before: float = kept_g
			return before - set_kept(kept_g - amount)
		STEP_FLOUR:
			return add_flour(amount)
		STEP_WATER:
			return add_water(amount)
		STEP_STIR:
			return add_stir(amount)
		STEP_BAND:
			return set_band(amount)
	return 0.0


## &"" when Next may go on from `step`, or the key of what it waits for: NOTE_KEEP_MAX (Discard, over 100 g
## kept), NOTE_FLOUR_MIN (Flour, under max(10, half the kept)), NOTE_WATER_MIN (Water, under half the flour),
## NOTE_TOTAL_MIN (Water, under 50 g in all), WAIT_STIR (Stir, until stir is 1). Open, Hooch, Band and Close
## never wait on the draft. All in whole grams, as the scale shows.
func can_advance() -> StringName:
	match step:
		STEP_DISCARD:
			if roundf(kept_g) > SimConstants.HAND_KEPT_MAX:
				return NOTE_KEEP_MAX
		STEP_FLOUR:
			if _f() < _flour_min():
				return NOTE_FLOUR_MIN
		STEP_WATER:
			if _w() < _water_min():
				return NOTE_WATER_MIN
			if _k() + _f() + _w() < FeedBounds.TOTAL_MIN_G:
				return NOTE_TOTAL_MIN
		STEP_STIR:
			if stir < 1.0:
				return WAIT_STIR
	return &""


## The note for the bound the current step's amount sits on, or &"": NOTE_KEEP_MIN (the spoon came up empty at
## 5 g), NOTE_FLOUR_MAX, NOTE_WATER_MAX, or NOTE_TOTAL_MAX when the 200 g total stops flour or water first.
func limit_key() -> StringName:
	match step:
		STEP_DISCARD:
			if available_g() >= SimConstants.HAND_KEPT_MIN and kept_g <= _keep_floor():
				return NOTE_KEEP_MIN
		STEP_FLOUR:
			if flour_g >= _flour_top():
				return NOTE_TOTAL_MAX if _flour_room() < _flour_cap() else NOTE_FLOUR_MAX
		STEP_WATER:
			if water_g >= _water_top():
				return NOTE_TOTAL_MAX if _water_room() < _water_cap() else NOTE_WATER_MAX
	return &""


## The {grams} of a NOTE_* key (game-copy §7.3): the bound itself, in whole grams from the draft's grams. -1 for
## a key without {grams}.
func bound_g(note_key: StringName) -> int:
	match note_key:
		NOTE_KEEP_MIN:
			return roundi(_keep_floor())
		NOTE_KEEP_MAX:
			return roundi(SimConstants.HAND_KEPT_MAX)
		NOTE_FLOUR_MIN:
			return roundi(_flour_min())
		NOTE_WATER_MIN:
			return roundi(_water_min())
		NOTE_TOTAL_MIN:
			return roundi(FeedBounds.TOTAL_MIN_G)
	return -1


## The soft notes, NOTE_THIN and NOTE_BIG, from the Water step on (ux §24.4: a reading on its way up during
## Flour isn't the feed yet). Never a block.
func notes() -> Array[StringName]:
	var out: Array[StringName] = []
	if not [STEP_WATER, STEP_STIR, STEP_BAND, STEP_CLOSE_LID, STEP_DONE].has(step):
		return out
	for n: StringName in FeedBounds.notes(_k(), _f()):
		out.append(NOTE_THIN if n == FeedBounds.NOTE_THIN else NOTE_BIG)
	return out


## Where ‹ goes from `step`, or &"" when going back isn't allowed: Flour to Discard while no flour has gone in,
## Water to Flour until stirring starts (ux §24.5).
func back_step() -> StringName:
	if step == STEP_FLOUR and flour_g <= 0.0:
		return STEP_DISCARD
	if step == STEP_WATER and stir <= 0.0:
		return STEP_FLOUR
	return &""


## Whole grams on the scale at `step` (ux §24.3): the starter in the jar on Open and Hooch, the starter kept on
## Discard, flour added on Flour, water added on Water, the total on Stir, Band, Close and done.
func scale_g() -> int:
	match step:
		STEP_OPEN_LID, STEP_HOOCH:
			return roundi(available_g())
		STEP_DISCARD:
			return roundi(kept_g)
		STEP_FLOUR:
			return roundi(flour_g)
		STEP_WATER:
			return roundi(water_g)
	return roundi(_k() + _f() + _w())


## The whole-gram target of a gram step (discard, flour, water), clamped to its bounds now, so "Do it for me"
## lands on it exactly: the plan's keep (or all of a jar that holds less), the plan's flour, the plan's water,
## each rounded half away from zero (D-109: 34.8 g lands on 35). Reads `target` live. -1 for other steps or
## without a target.
func target_g(for_step: StringName) -> int:
	if target == null:
		return -1
	match for_step:
		STEP_DISCARD:
			var top: float = minf(SimConstants.HAND_KEPT_MAX, available_g())
			return roundi(clampf(minf(target.kept_g, available_g()), minf(_keep_floor(), top), top))
		STEP_FLOUR:
			return roundi(clampf(roundf(target.flour_total_g()), _flour_min(), maxf(_flour_min(), _flour_top())))
		STEP_WATER:
			return roundi(clampf(roundf(target.water_g), _water_min(), maxf(_water_min(), _water_top())))
	return -1


## The feed to apply: the scale's whole grams, {flour_id: flour}, the hooch choice. Capped once more through
## FeedBounds.cap() against the jar the draft measured, so it always passes FeedBounds.check(). Only a jar
## whose weight isn't whole, kept whole, gives a fractional keep: its exact weight, never more than is there.
func to_action() -> FeedAction:
	var c: PackedFloat64Array = FeedBounds.cap(available_g(), _k(), _f(), _w())
	var a := FeedAction.new()
	a.kept_g = c[0]
	a.flour_g = {flour_id: c[1]}
	a.water_g = c[2]
	a.hooch_choice = hooch_choice
	return a


func copy() -> FeedDraft:
	var d := FeedDraft.new()
	d.step = step
	d.jar_g = jar_g
	d.hooch_g = hooch_g
	d.hooch_poured_g = hooch_poured_g
	d.hooch_choice = hooch_choice
	d.kept_g = kept_g
	d.flour_g = flour_g
	d.water_g = water_g
	d.flour_id = flour_id
	d.target = target.copy() if target != null else null
	d.stir = stir
	d.band_k = band_k
	d.reason_key = reason_key
	return d


# ---------------------------------------------------------------- whole-gram bounds (what the scale shows)

## The keep to_action() applies: the scale's whole grams, kept inside min(5 g, the jar) to min(100 g, the jar).
## Only a jar whose weight isn't whole, kept whole, makes it fractional (4.1 g kept from a 4.1 g jar); the
## flour and water bounds below use it, so they hold for what is applied.
func _k() -> float:
	var top: float = minf(SimConstants.HAND_KEPT_MAX, available_g())
	return clampf(roundf(kept_g), minf(_keep_floor(), top), top)


func _f() -> float:
	return roundf(flour_g)


func _w() -> float:
	return roundf(water_g)


## min(5 g, the jar after any pour-off): under 5 g in the jar, keep all of it.
func _keep_floor() -> float:
	return minf(SimConstants.HAND_KEPT_MIN, available_g())


## max(10, half the kept), rounded up to whole grams.
func _flour_min() -> float:
	return ceilf(maxf(SimConstants.HAND_FLOUR_MIN, SimConstants.HAND_FLOUR_PER_KEPT_MIN * _k()))


## (200 - kept) / 2, rounded down: the flour's own cap.
func _flour_cap() -> float:
	return floorf((SimConstants.HAND_TOTAL_MAX - _k()) / 2.0)


## What the 200 g total leaves for flour after the water already in, rounded down.
func _flour_room() -> float:
	return floorf(SimConstants.HAND_TOTAL_MAX - _k() - _w())


func _flour_top() -> float:
	return maxf(0.0, minf(_flour_cap(), _flour_room()))


## Half the flour, rounded up.
func _water_min() -> float:
	return ceilf(_f() * SimConstants.HAND_HYD_MIN / 100.0)


## 150% of the flour, rounded down: the water's own cap.
func _water_cap() -> float:
	return floorf(_f() * SimConstants.HAND_HYD_MAX / 100.0)


## What the 200 g total leaves for water, rounded down.
func _water_room() -> float:
	return floorf(SimConstants.HAND_TOTAL_MAX - _k() - _f())


func _water_top() -> float:
	return maxf(0.0, minf(_water_cap(), _water_room()))
