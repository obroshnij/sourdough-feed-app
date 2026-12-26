class_name JarDraft
extends RefCounted
## 6D free feeding (D-115, ADR-020; architecture §17.2; data-models §4.3): what is in the jar while the counter is
## open. There is no step: any op may follow any other. Pure and never saved. HandFeedFlow (T3) holds it, and
## Session.begin_feed() builds it. The lid's single commit applies to_action() once (ADR-018).
##
## Every gram is an exact 64-bit float, never rounded (D-115 supersedes D-109's whole grams). The scale and the
## journal round half away from zero for display only.
##
## The ops (p6d_core) are pure and return what they accepted, in the same unit. Each sets last_limit. The ops
## don't check the lid: apply_op() does, for Bus.feed_op. It replaced 6C's FeedDraft (removed in 6D's wave 3).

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
## next_hint(): a part more than this far from the plan still needs its move (mechanics §16.6).
const HINT_SLACK_G: float = 2.0

## What was in the jar when the counter opened, hooch included: Sim.jar_g() (Phase 8 wave 1; mass_g less any
## spill since the last action, spec v1.4 §23.2).
var jar_g: float = 0.0
## culture_hydration when the counter opened. hydration_pct() reads it.
var culture_hydration_pct: float = 100.0
## FeedLimits.hooch_g(s) when hooch was visible (>= CatchUp.HOOCH_VISIBLE), else 0.
var hooch_g: float = 0.0
var hooch_state: StringName = HOOCH_NONE
## The starter from before the feed still in the jar. Starts at jar_g, and includes the hooch until it is poured.
var kept_g: float = 0.0
## Flour in the jar per bag, stirred and loose. Only ids with grams.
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
## The flours on the counter, in canonical order, taken when the counter opened: all four from the first feed
## (D-116).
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


# ---------------------------------------------------------------- ops (architecture §17.2)
## Pours out up to `g` grams. Hooch on top leaves first, all of it, even past `g` and even under the scrape
## (QA-P6-33: all the hooch goes, then the scrape applies). The rest comes out of every part in proportion,
## loose parts too, so the ratio doesn't change. It stops at the scrape: the total never goes under SCRAPE_G.
## Returns the grams poured, hooch included.
func pour_out(g: float) -> float:
	last_limit = &""
	if not g > 0.0:
		return 0.0
	var out: float = _pour_hooch()
	var rest: float = g - out
	if rest <= 0.0:
		return out
	var total: float = total_g()
	var room_out: float = maxf(total - SimConstants.SCRAPE_G, 0.0)
	if rest >= room_out:
		last_limit = LIMIT_SCRAPE
		if room_out <= 0.0:
			return out
		_scale_all(SimConstants.SCRAPE_G / total)
		return out + room_out
	_scale_all(1.0 - rest / total)
	return out + rest


## Adds up to `g` grams of `bag`, loose, up to room_g(). Returns the grams added.
func pour_flour(g: float) -> float:
	return _add_flour(bag, g)


## Adds up to `g` grams of water, loose, up to room_g(). Returns the grams added.
func pour_water(g: float) -> float:
	last_limit = &""
	if not g > 0.0:
		return 0.0
	var add: float = _room_for(g)
	water_g += add
	loose_water_g += add
	return add


## A stir of `circles`: sets `stirred`, stirs in hooch on top, and mixes up to circles x STIR_G_PER_CIRCLE grams
## of the loose parts in proportion. A loose remainder under LOOSE_SNAP_G snaps to 0. Returns the circles.
func stir_by(circles: float) -> float:
	last_limit = &""
	if not circles > 0.0:
		return 0.0
	_mark_stirred()
	var loose: float = loose_g()
	if loose > 0.0:
		var mixed: float = minf(circles * STIR_G_PER_CIRCLE, loose)
		_scale_loose(1.0 - mixed / loose)
	_snap_loose()
	return circles


## A stir that lands mixed_k() exactly on `k`, only up (the close stir and "Do it for me" ramp it to 1). It is a
## stir like stir_by(): `stirred`, hooch on top stirred in, and a remainder under LOOSE_SNAP_G snaps to 0, so a
## k just under 1 can land on 1. Returns how much mixed_k() rose.
func stir_to(k: float) -> float:
	last_limit = &""
	var target: float = clampf(k, 0.0, 1.0)
	var before: float = mixed_k()
	_mark_stirred()
	var added: float = flour_total_g() + water_g
	var loose: float = loose_g()
	if loose > 0.0 and target > before:
		if target >= 1.0:
			_clear_loose()
		else:
			_scale_loose((1.0 - target) * added / loose)
	_snap_loose()
	return maxf(mixed_k() - before, 0.0)


## Selects `id` if it is in `bags`. Returns whether the bag changed. T2 sends Bus.feed_bag_picked when a hold on
## a bag starts. All four flours are on the counter from the first feed (D-116).
func pick_bag(id: StringName) -> bool:
	if not bags.has(id) or id == bag:
		return false
	bag = id
	return true


## Slides the band to `k` (0..1), lid on or off. Returns the band accepted. NaN is ignored: band_k keeps its value
## and 0 is returned (QA-P6-43).
func set_band(k: float) -> float:
	last_limit = &""
	if is_nan(k):
		return 0.0
	band_k = clampf(k, 0.0, 1.0)
	return band_k


## The one entry for Bus.feed_op. An unknown op, a LID_OFF_OPS op with the lid on, or an amount that isn't above
## 0 (NaN included; the band takes 0 to 1) accepts 0 and changes nothing (QA-P6-42: a stray stir_to 0 must never
## turn a canceled feed into an adjust).
func apply_op(op: StringName, amount: float) -> float:
	if not OPS.has(op) or (LID_OFF_OPS.has(op) and not lid_off):
		return 0.0
	if op != OP_BAND and not amount > 0.0:
		return 0.0
	match op:
		OP_POUR_OUT:
			return pour_out(amount)
		OP_POUR_FLOUR:
			return pour_flour(amount)
		OP_POUR_WATER:
			return pour_water(amount)
		OP_STIR:
			return stir_by(amount)
		OP_STIR_TO:
			return stir_to(amount)
		OP_BAND:
			return set_band(amount)
	return 0.0


## The assist's exact landing: kept_g set to `g` exactly, only down. Hooch on top leaves first, as in pour_out().
## Every other part scales with the keep, so the ratio holds. Never under the scrape: a landing that would pass
## it stops at SCRAPE_G total. Returns the grams poured, hooch included.
func pour_out_to_kept(g: float) -> float:
	last_limit = &""
	var before: float = total_g()
	_pour_hooch()
	var target: float = maxf(g, 0.0)
	if kept_g > target + SAME_G and kept_g > 0.0:
		var f: float = target / kept_g
		var total: float = total_g()
		if total * f < SimConstants.SCRAPE_G:
			last_limit = LIMIT_SCRAPE
			if total > SimConstants.SCRAPE_G:
				_scale_all(SimConstants.SCRAPE_G / total)
		else:
			_scale_all(f)
			kept_g = target
	return maxf(before - total_g(), 0.0)


## The assist's exact landing: flours_g[id] set to `g` exactly, only up, inside the room. Selects `id`, as any
## pour does. Returns the grams added.
func pour_flour_to(id: StringName, g: float) -> float:
	last_limit = &""
	if not bags.has(id):
		return 0.0
	var have: float = flours_g.get(id, 0.0)
	if not g > have:
		return 0.0
	bag = id
	var want: float = g - have
	var add: float = _room_for(want)
	if add <= 0.0:
		return 0.0
	flours_g[id] = g if add >= want else have + add
	loose_flours_g[id] = loose_flours_g.get(id, 0.0) + (flours_g[id] - have)
	return flours_g[id] - have


## The assist's exact landing: water_g set to `g` exactly, only up, inside the room. Returns the grams added.
func pour_water_to(g: float) -> float:
	last_limit = &""
	if not g > water_g:
		return 0.0
	var have: float = water_g
	var want: float = g - have
	var add: float = _room_for(want)
	if add <= 0.0:
		return 0.0
	water_g = g if add >= want else have + add
	loose_water_g += water_g - have
	return water_g - have


# ---------------------------------------------------------------- reads
## Kept, flours and water: what the scale shows (before its display rounding).
func total_g() -> float:
	return kept_g + flour_total_g() + water_g


## How much more the jar takes: BRIM_G less total_g(), never under 0 (spec v1.4 §23.3: pours stop only at the
## lip; 200 g in 6D).
func room_g() -> float:
	return maxf(SimConstants.BRIM_G - total_g(), 0.0)


## Spec v1.4 §23.3: the quiet "little room to rise" note (FeedLimits.little_room() of total_g()). Never a stop.
func little_room() -> bool:
	return FeedLimits.little_room(total_g())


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


## FeedLimits.notes(state_at_open, to_action()), once flour or water was added: the usual-range words and the
## dry note (architecture §17.3). When to show them is T3's (mechanics §16.5).
func notes() -> Array[StringName]:
	var out: Array[StringName] = []
	if state_at_open == null or flour_total_g() + water_g <= 0.0:
		return out
	var a: FeedAction = to_action()
	if a == null:
		return out
	return FeedLimits.notes(state_at_open, a)


## The usual next move from `plan` against the jar (mechanics §16.6): one of HINTS, or &"" for a refused draft or
## one with no plan. Never blocks: a move already done, or passed by the player's own way, is skipped.
func next_hint() -> StringName:
	if is_refused() or plan == null:
		return &""
	if not lid_off:
		return HINT_OPEN_LID
	if hooch_state == HOOCH_ON_TOP:
		return HINT_STIR if plan.hooch_choice == CHOICE_STIR_IN else HINT_POUR_OUT
	var added: float = flour_total_g() + water_g
	if added <= 0.0 and kept_g > plan.kept_g + HINT_SLACK_G:
		return HINT_POUR_OUT
	if flour_total_g() < plan.flour_total_g() - HINT_SLACK_G:
		return HINT_POUR_FLOUR
	if water_g < plan.water_g - HINT_SLACK_G:
		return HINT_POUR_WATER
	if loose_g() > 0.0:
		return HINT_STIR
	return HINT_CLOSE_LID


## For a HINT_POUR_FLOUR hint: the first of the plan's flours still short of its grams, in canonical order
## (mechanics §16.6, "a blend's hint names the first bag still short"); else the plan's main flour; &"" with no
## plan.
func hint_bag() -> StringName:
	if plan == null:
		return &""
	for id: StringName in SimConstants.FLOUR_IDS:
		if plan.flour_g.has(id) and flours_g.get(id, 0.0) < plan.flour_g[id] - SAME_G:
			return id
	return plan.main_flour()


## "Do it for me" from where the jar is now (architecture §17.2, mechanics §16.3): each {op, flour_id, to} in
## order, each worked out on a copy after the ones before it, and skipped when already at or past its target.
## - open_lid while the lid is on;
## - hooch on top: a stir_in plan stirs first (stir_to 1), a pour_off plan pours first;
## - pour_out to the plan's keep, only down and only before anything is added (`to` is the keep;
##   pour_out_to_kept() lands it). After an addition it only tips off hooch;
## - pour_flour per plan flour in canonical order, only up (`to` is that flour's grams);
## - pour_water, only up;
## - stir_to 1 while anything is loose (or the hooch still sits on top);
## - band to the surface the jar will have (`to` 0..1, T2's level k), unless the player placed it;
## - close_lid.
## The capacity still stops the pours; T3 runs each through the matching *_to() call.
func assist_ops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_refused() or plan == null:
		return out
	var d: JarDraft = copy()
	if not d.lid_off:
		out.append(_assist(HINT_OPEN_LID, &"", 0.0))
		d.lid_off = true
	if d.hooch_state == HOOCH_ON_TOP and plan.hooch_choice == CHOICE_STIR_IN:
		out.append(_assist(ASSIST_STIR_TO, &"", 1.0))
		d.stir_to(1.0)
	# Once flour or water is in, a pour-out takes them too, so the assist only tips off hooch then (only up for
	# flour and water, mechanics §16.3; HF-14).
	var nothing_added: bool = d.flour_total_g() + d.water_g <= 0.0
	var keep_to: float = plan.kept_g if nothing_added else d.kept_g - (d.hooch_g if d.hooch_state == HOOCH_ON_TOP else 0.0)
	if d.hooch_state == HOOCH_ON_TOP or (nothing_added and d.kept_g > plan.kept_g + SAME_G):
		out.append(_assist(OP_POUR_OUT, &"", keep_to))
		d.pour_out_to_kept(keep_to)
	for id: StringName in SimConstants.FLOUR_IDS:
		if plan.flour_g.has(id) and d.flours_g.get(id, 0.0) < plan.flour_g[id] - SAME_G and d.room_g() > 0.0:
			out.append(_assist(OP_POUR_FLOUR, id, plan.flour_g[id]))
			d.pour_flour_to(id, plan.flour_g[id])
	if d.water_g < plan.water_g - SAME_G and d.room_g() > 0.0:
		out.append(_assist(OP_POUR_WATER, &"", plan.water_g))
		d.pour_water_to(plan.water_g)
	if d.loose_g() > 0.0 or d.hooch_state == HOOCH_ON_TOP:
		out.append(_assist(ASSIST_STIR_TO, &"", 1.0))
		d.stir_to(1.0)
	if d.band_k == BAND_NOT_MOVED:
		out.append(_assist(ASSIST_BAND, &"", d.surface_k()))
	out.append(_assist(HINT_CLOSE_LID, &"", 0.0))
	return out


## The band's level at the surface the jar's total would have once fed, 0..1: JarFill's height of total_g() over
## VisualMapper.LEVEL_M_MAX, the brim (Phase 8 wave 1). The view parks the band under the shoulder (art §25.5).
func surface_k() -> float:
	return clampf(JarFill.classic_height_m(total_g() / SimConstants.PASTE_G_PER_ML) / VisualMapper.LEVEL_M_MAX,
		0.0, 1.0)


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
func _assist(op: StringName, flour_id: StringName, to: float) -> Dictionary:
	return {"op": op, "flour_id": flour_id, "to": to}


## Tips the whole hooch layer off if it sits on top: kept_g less hooch_g, `poured`. Returns the grams.
func _pour_hooch() -> float:
	if hooch_state != HOOCH_ON_TOP:
		return 0.0
	var g: float = minf(hooch_g, kept_g)
	kept_g -= g
	hooch_state = HOOCH_POURED
	poured = true
	return g


func _mark_stirred() -> void:
	stirred = true
	if hooch_state == HOOCH_ON_TOP:
		hooch_state = HOOCH_STIRRED


## Every part, loose ones too, times `f` (a proportional pour-out). Sets `poured`.
func _scale_all(f: float) -> void:
	poured = true
	kept_g *= f
	water_g *= f
	for id: StringName in flours_g:
		flours_g[id] *= f
	_scale_loose(f)


func _scale_loose(f: float) -> void:
	loose_water_g *= f
	for id: StringName in loose_flours_g:
		loose_flours_g[id] *= f


func _clear_loose() -> void:
	loose_water_g = 0.0
	loose_flours_g.clear()


func _snap_loose() -> void:
	if loose_g() < LOOSE_SNAP_G:
		_clear_loose()


## Grams of `want` that fit the room; sets last_limit full when the room cuts it.
func _room_for(want: float) -> float:
	var room: float = room_g()
	if want > room:
		last_limit = LIMIT_FULL
		return room
	return want


func _add_flour(id: StringName, g: float) -> float:
	last_limit = &""
	if not g > 0.0 or not SimConstants.FLOURS.has(id):
		return 0.0
	var add: float = _room_for(g)
	if add <= 0.0:
		return 0.0
	flours_g[id] = flours_g.get(id, 0.0) + add
	loose_flours_g[id] = loose_flours_g.get(id, 0.0) + add
	return add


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
