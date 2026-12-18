class_name JarDraft
extends RefCounted
## 6D free feeding (D-115, ADR-020; architecture §17.2; data-models §4.3): what is in the jar while the counter is
## open. There is no step: any op may follow any other. Pure and never saved. HandFeedFlow (T3) holds it, and
## Session.begin_feed() builds it. The lid's single commit applies to_action() once (ADR-018).
##
## Every gram is an exact 64-bit float, never rounded (D-115 supersedes D-109's whole grams). The scale and the
## journal round half away from zero for display only.
##
## Contracts commit (p6d_contracts): the fields, the constants and the arithmetic reads are real. The ops are
## stubs that accept nothing (0, false) until T1's 6D core (p6d_core), as are notes(), next_hint() and
## assist_ops(). FeedDraft keeps running the 6C hand feed until T3 switches and T1's removal commit deletes it.

# --- endings (architecture §16.5, kept for 6D; Bus.hand_feed_ended carries one).
const ENDING_APPLIED: StringName = &"applied"
const ENDING_CANCELED: StringName = &"canceled"
const ENDING_REFUSED: StringName = &"refused"
const ENDING_MOLD: StringName = &"mold"
const ENDING_EXPIRED: StringName = &"expired"
const ENDINGS: Array[StringName] = [ENDING_APPLIED, ENDING_CANCELED, ENDING_REFUSED, ENDING_MOLD, ENDING_EXPIRED]
## The longest real time away a draft survives (architecture §16.5): 10 minutes.
const RESUME_MAX_S: int = 600

# --- hooch_state: one hooch decision per feed. `none` stays `none`; `on_top` goes to `poured` (the first
# pour-out) or `stirred` (the first stir), and then never changes.
const HOOCH_NONE: StringName = &"none"
const HOOCH_ON_TOP: StringName = &"on_top"
const HOOCH_POURED: StringName = &"poured"
const HOOCH_STIRRED: StringName = &"stirred"
const HOOCH_STATES: Array[StringName] = [HOOCH_NONE, HOOCH_ON_TOP, HOOCH_POURED, HOOCH_STIRRED]
## to_action()'s hooch_choice (FeedAction.HOOCH_CHOICES).
const CHOICE_POUR_OFF: StringName = &"pour_off"
const CHOICE_STIR_IN: StringName = &"stir_in"

# --- ops: the Bus.feed_op ids (architecture §17.7). apply_op() takes exactly these.
const OP_POUR_OUT: StringName = &"pour_out"
const OP_POUR_FLOUR: StringName = &"pour_flour"
const OP_POUR_WATER: StringName = &"pour_water"
const OP_STIR: StringName = &"stir"
const OP_STIR_TO: StringName = &"stir_to"
const OP_BAND: StringName = &"band"
const OPS: Array[StringName] = [OP_POUR_OUT, OP_POUR_FLOUR, OP_POUR_WATER, OP_STIR, OP_STIR_TO, OP_BAND]
## The ops that need the lid off. The band moves any time.
const LID_OFF_OPS: Array[StringName] = [OP_POUR_OUT, OP_POUR_FLOUR, OP_POUR_WATER, OP_STIR, OP_STIR_TO]

# --- next_hint() and assist_ops() ids. Assist steps are {op, flour_id, to} with op one of these.
const HINT_OPEN_LID: StringName = &"open_lid"
const HINT_POUR_OUT: StringName = &"pour_out"
const HINT_POUR_FLOUR: StringName = &"pour_flour"
const HINT_POUR_WATER: StringName = &"pour_water"
const HINT_STIR: StringName = &"stir"
const HINT_CLOSE_LID: StringName = &"close_lid"
const HINTS: Array[StringName] = [HINT_OPEN_LID, HINT_POUR_OUT, HINT_POUR_FLOUR, HINT_POUR_WATER, HINT_STIR,
	HINT_CLOSE_LID]
## The assist's own steps beyond the hints: stir_to 1 and the band.
const ASSIST_STIR_TO: StringName = &"stir_to"
const ASSIST_BAND: StringName = &"band"

# --- commit_kind()
const COMMIT_FEED: StringName = &"feed"
const COMMIT_ADJUST: StringName = &"adjust"
const COMMIT_NONE: StringName = &"none"

# --- last_limit: the limit the last op stopped at, for the soft note.
const LIMIT_FULL: StringName = &"full"
const LIMIT_SCRAPE: StringName = &"scrape"

## band_k before the band moves.
const BAND_NOT_MOVED: float = -1.0
## Grams of loose material one stir circle mixes. A feel number, not a sim number (placeholder; T2 and ux tune).
const STIR_G_PER_CIRCLE: float = 40.0
## A loose remainder under this snaps to 0 at a stir.
const LOOSE_SNAP_G: float = 0.5
## Below this, two gram amounts are the same.
const SAME_G: float = 1e-9

## mass_g when the counter opened, hooch included.
var jar_g: float = 0.0
## culture_hydration when the counter opened. hydration_pct() reads it.
var culture_hydration_pct: float = 100.0
## FeedLimits.hooch_g(s) when hooch was visible (>= CatchUp.HOOCH_VISIBLE), else 0.
var hooch_g: float = 0.0
var hooch_state: StringName = HOOCH_NONE
## The starter from before the feed still in the jar. Starts at jar_g, and includes the hooch until it is poured.
var kept_g: float = 0.0
## Flour in the jar per bag, stirred and loose. Only ids with grams. Not `flour_g`, which is 6C FeedDraft's float.
var flours_g: Dictionary[StringName, float] = {}
## Water in the jar.
var water_g: float = 0.0
## The part of each flour not stirred in yet, at most its total.
var loose_flours_g: Dictionary[StringName, float] = {}
## The part of the water not stirred in yet, at most water_g.
var loose_water_g: float = 0.0
## Any stir with the lid off during this feed.
var stirred: bool = false
## Any pour-out, hooch included, with the lid off during this feed.
var poured: bool = false
## The selected bag: one of `bags`, the one the controls' Flour button pours. The last bag poured; starts at the
## plan's main flour.
var bag: StringName = &"white_bread"
## The flours on the counter, in canonical order, taken when the counter opened. Contracts commit: the unlocked
## ones; p6d_core makes it all four (D-116).
var bags: Array[StringName] = []
## T3 sets these from Bus.lid_changed. Pour, flour, water and stir need lid_off.
var lid_off: bool = false
var was_opened: bool = false
## 0..1 where the player slid the band, or BAND_NOT_MOVED.
var band_k: float = BAND_NOT_MOVED
## "Do it for me"'s targets, fixed when the counter opened (FeedRecipe.repeat(), architecture §17.4).
var plan: FeedAction = null
## LIMIT_FULL, LIMIT_SCRAPE or &"".
var last_limit: StringName = &""
## Set, and nothing else, when Session.begin_feed() refuses.
var reason_key: StringName = &""
## A copy of the starter when the counter opened. notes() runs Sim.feed() on it, and hydration_pct() reads its
## hooch for a stir-in. Null on a refused draft. Not in §17.2's table; the text there asks for it.
var state_at_open: StarterState = null


## Architecture §16.5, kept for 6D: true when a draft may live through a background of `summary`. Null (no time
## passed) keeps it; a reanchored clock or RESUME_MAX_S or more away drops it.
static func survives_resume(summary: CatchUpResult) -> bool:
	if summary == null:
		return true
	return not summary.reanchored and summary.to_unix - summary.from_unix < RESUME_MAX_S


func is_refused() -> bool:
	return reason_key != &""


# ---------------------------------------------------------------- ops (stubs until p6d_core)
## Pours out up to `g` grams: hooch on top first, all of it, then every part in proportion. Stops at the scrape.
## Returns the grams poured. Contracts stub: accepts nothing.
func pour_out(_g: float) -> float:
	return 0.0


## Adds up to `g` grams of `bag`, loose, up to room_g(). Returns the grams added. Contracts stub: accepts nothing.
func pour_flour(_g: float) -> float:
	return 0.0


## Adds up to `g` grams of water, loose, up to room_g(). Returns the grams added. Contracts stub: accepts nothing.
func pour_water(_g: float) -> float:
	return 0.0


## A stir of `circles`: sets `stirred`, stirs in hooch on top, and mixes up to circles x STIR_G_PER_CIRCLE grams
## of the loose parts in proportion. Returns the circles accepted. Contracts stub: accepts nothing.
func stir_by(_circles: float) -> float:
	return 0.0


## A stir that lands mixed_k() exactly on `k`, only up. Returns how much mixed_k() rose. Contracts stub: 0.
func stir_to(_k: float) -> float:
	return 0.0


## Selects `id` if it is in `bags`. Returns whether the bag changed. Contracts stub: never changes it.
func pick_bag(_id: StringName) -> bool:
	return false


## Slides the band to `k` (0..1), lid on or off. Returns the band accepted. Contracts stub: 0, band unmoved.
func set_band(_k: float) -> float:
	return 0.0


## The one entry for Bus.feed_op. An unknown op, or a LID_OFF_OPS op with the lid on, accepts 0.
## Contracts stub: accepts nothing.
func apply_op(_op: StringName, _amount: float) -> float:
	return 0.0


## The assist's exact landing: kept_g set to `g` exactly, only down, never under the scrape. Returns the grams
## poured. Contracts stub: accepts nothing.
func pour_out_to_kept(_g: float) -> float:
	return 0.0


## The assist's exact landing: flours_g[id] set to `g` exactly, only up, inside the room. Returns the grams added.
## Contracts stub: accepts nothing.
func pour_flour_to(_id: StringName, _g: float) -> float:
	return 0.0


## The assist's exact landing: water_g set to `g` exactly, only up, inside the room. Returns the grams added.
## Contracts stub: accepts nothing.
func pour_water_to(_g: float) -> float:
	return 0.0


# ---------------------------------------------------------------- reads
## Kept, flours and water: what the scale shows (before its display rounding).
func total_g() -> float:
	return kept_g + flour_total_g() + water_g


## How much more the jar takes: JAR_CAPACITY_G less total_g(), never under 0.
func room_g() -> float:
	return maxf(SimConstants.JAR_CAPACITY_G - total_g(), 0.0)


func flour_total_g() -> float:
	var t: float = 0.0
	for id: StringName in flours_g:
		t += flours_g[id]
	return t


## Flour and water not stirred in yet.
func loose_g() -> float:
	var t: float = loose_water_g
	for id: StringName in loose_flours_g:
		t += loose_flours_g[id]
	return t


## The stirred share of what was added (flour and water), 0..1. 1 when nothing was added.
func mixed_k() -> float:
	var added: float = flour_total_g() + water_g
	if added <= SAME_G:
		return 1.0
	return clampf(1.0 - loose_g() / added, 0.0, 1.0)


## Poured or stirred. Until then the starter under any loose layers is untouched (architecture §17.5).
func body_changed() -> bool:
	return poured or stirred


## [1, flour / kept, water / kept], 64-bit. The keep has spec §22.1's KEPT_MIN_G floor.
func ratio_parts() -> PackedFloat64Array:
	var k: float = _kept()
	return PackedFloat64Array([1.0, flour_total_g() / k, water_g / k])


## The jar's hydration in %: all water over all flour, the kept starter split by culture_hydration_pct (spec
## §22.7, sim.py's jar_hydration()). The same expression as the culture_hydration Sim.feed() stores for
## to_action(), hooch stir-in included, capped at CULTURE_HYD_MAX (spec §22.1).
func hydration_pct() -> float:
	var k: float = _kept()
	var kept_flour: float = k * 100.0 / (100.0 + culture_hydration_pct)
	var kept_water: float = k - kept_flour
	if _hooch_choice() == CHOICE_STIR_IN:
		kept_water += 5.0 * _hooch_level() * kept_flour / 100.0
	var new_flour: float = kept_flour + flour_total_g()
	return minf(SimConstants.CULTURE_HYD_MAX, (kept_water + water_g) / new_flour * 100.0)


## Each flour's share of the flour added, 0..1. Empty with no flour.
func shares() -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	var t: float = flour_total_g()
	if t <= 0.0:
		return out
	for id: StringName in flours_g:
		out[id] = flours_g[id] / t
	return out


## FeedLimits.notes(state_at_open, to_action()), once something was added. Contracts stub: empty.
func notes() -> Array[StringName]:
	var out: Array[StringName] = []
	return out


## The usual next move from `plan` against the jar: one of HINTS, or &"". Never blocks. Contracts stub: &"".
func next_hint() -> StringName:
	return &""


## "Do it for me" from where the jar is now: each {op, flour_id, to} in order, skipping what is already at or
## past its target (architecture §17.2). Contracts stub: empty.
func assist_ops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	return out


## COMMIT_FEED when flour was added; COMMIT_ADJUST with no flour but a pour-out (hooch included), water or a
## stir; COMMIT_NONE when nothing changed.
func commit_kind() -> StringName:
	if flour_total_g() > 0.0:
		return COMMIT_FEED
	if poured or stirred or water_g > 0.0:
		return COMMIT_ADJUST
	return COMMIT_NONE


## The single commit's action (ADR-018), null for COMMIT_NONE. Exact grams, no rounding; every gram counts as
## mixed. hooch_choice: pour_off for `poured` or `none`, stir_in for `stirred` and `on_top` (hooch left on top is
## still in the jar's mass). An adjust carries an empty flour map: FeedAction.validate() accepts it from p6d_core.
func to_action() -> FeedAction:
	if commit_kind() == COMMIT_NONE:
		return null
	var a := FeedAction.new()
	a.kept_g = kept_g
	a.flour_g = flours_g.duplicate()
	a.water_g = water_g
	a.hooch_choice = _hooch_choice()
	return a


func copy() -> JarDraft:
	var d := JarDraft.new()
	d.jar_g = jar_g
	d.culture_hydration_pct = culture_hydration_pct
	d.hooch_g = hooch_g
	d.hooch_state = hooch_state
	d.kept_g = kept_g
	d.flours_g = flours_g.duplicate()
	d.water_g = water_g
	d.loose_flours_g = loose_flours_g.duplicate()
	d.loose_water_g = loose_water_g
	d.stirred = stirred
	d.poured = poured
	d.bag = bag
	d.bags = bags.duplicate()
	d.lid_off = lid_off
	d.was_opened = was_opened
	d.band_k = band_k
	d.plan = plan.copy() if plan != null else null
	d.last_limit = last_limit
	d.reason_key = reason_key
	d.state_at_open = state_at_open.copy() if state_at_open != null else null
	return d


# ---------------------------------------------------------------- internals
## sim.py's _kept(): the keep inside KEPT_MIN_G..jar_g.
func _kept() -> float:
	return maxf(SimConstants.KEPT_MIN_G, minf(kept_g, jar_g))


func _hooch_choice() -> StringName:
	if hooch_state == HOOCH_STIRRED or hooch_state == HOOCH_ON_TOP:
		return CHOICE_STIR_IN
	return CHOICE_POUR_OFF


## The opening state's hooch (0..1): state_at_open's, else from hooch_g.
func _hooch_level() -> float:
	if state_at_open != null:
		return state_at_open.hooch
	if jar_g <= 0.0:
		return 0.0
	return hooch_g / (SimConstants.HOOCH_MASS_FRAC * jar_g)
