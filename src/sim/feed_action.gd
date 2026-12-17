class_name FeedAction
extends GameAction
## A feed (data-models.md §4, spec §2.1 and §6). Carries grams, so the sim and journal never depend on UI math.

const TARGET_TOTAL_G: float = 150.0
## How far a ratio preset's total may sit from TARGET_TOTAL_G: game-mechanics §2.3 gives 154 g for 1:5:5 (flour
## and water rounded to 5 g). Since 6C (D-094) validate() no longer uses it: FeedBounds.check() caps the total at
## 200 g. Kept for the presets' own tests.
const MASS_TOLERANCE_G: float = 5.0
## The pre-6C hydration range. validate() now uses FeedBounds' 50 to 150%. Kept for reference only.
const HYDRATION_MIN: float = 40.0
const HYDRATION_MAX: float = 200.0
const HOOCH_CHOICES: Array[StringName] = [&"pour_off", &"stir_in"]

var kept_g: float = 50.0
var flour_g: Dictionary[StringName, float] = {}
var water_g: float = 50.0
## Spec §2.1 `hooch_choice`. Not in data-models v0; added from the spec. Both end with hooch 0.
var hooch_choice: StringName = &"pour_off"


func _init() -> void:
	kind = &"feed"


## The slice's derived discard (game-mechanics §2.3): ratio 1 : f : w, total fixed at 150 g.
static func from_ratio(f: float, w: float, flour_id: StringName, hydration_pct: float = 100.0,
		target_total_g: float = TARGET_TOTAL_G) -> FeedAction:
	var a := FeedAction.new()
	var keep: float = roundf(target_total_g / (1.0 + f + w))
	var flour: float = keep * f
	var water: float = flour * hydration_pct / 100.0
	if f >= 5.0:
		flour = roundf(flour / 5.0) * 5.0
		water = roundf(water / 5.0) * 5.0
	a.kept_g = keep
	a.flour_g = {flour_id: flour}
	a.water_g = water
	return a


## A ratio preset at a hydration preset (P1, game-mechanics §2.1 and §2.3): 1 : f : f x h / 100, total about
## 150 g. Keep = round(150 / (1 + f + f x h / 100)), flour = keep x f, water = flour x h / 100; for 1:5:5 and
## thinner, flour and water are rounded to 5 g. Equal to from_ratio(f, f, flour) at 100%. Every feed amount
## (FeedAmounts: 1:1:1, 1:2:2, 1:5:5) x HYDRATION_PRESETS lands within MASS_TOLERANCE_G of 150 g:
##   60%   1:1:1 58/58/34.8   1:2:2 36/72/43.2   1:5:5 17/85/50
##   125%  1:1:1 46/46/57.5   1:2:2 27/54/67.5   1:5:5 12/60/75
static func from_preset(f: float, flour_id: StringName, hydration_pct: float = 100.0) -> FeedAction:
	return from_ratio(f, f * hydration_pct / 100.0, flour_id, hydration_pct)


func flour_total_g() -> float:
	var total: float = 0.0
	for k: StringName in flour_g:
		total += flour_g[k]
	return total


func mass_after_g() -> float:
	return kept_g + flour_total_g() + water_g


func hydration_pct() -> float:
	var f: float = flour_total_g()
	return water_g / f * 100.0 if f > 0.0 else 0.0


## The ratio as 1 : x : y, returned as Vector2(x, y).
func ratio() -> Vector2:
	if kept_g <= 0.0:
		return Vector2.ZERO
	return Vector2(flour_total_g() / kept_g, water_g / kept_g)


## The ratio as shown in copy, "1:5:5" ({ratio}, game-copy §1.3). Rounded to whole parts.
func ratio_text() -> String:
	var r: Vector2 = ratio()
	return "1:%d:%d" % [roundi(r.x), roundi(r.y)]


## The flour with the most grams (the {flour} of the journal line). white_bread when there is none.
func main_flour() -> StringName:
	var main: StringName = &"white_bread"
	var most: float = -1.0
	for id: StringName in flour_g:
		if flour_g[id] > most:
			most = flour_g[id]
			main = id
	return main


## The facts a journal feed entry keeps: only what can't be derived. Ratio and hydration follow from the
## grams (ratio(), hydration_pct() on FeedAction.from_dict(facts)), so they aren't stored per entry
## (QA's SAVE-13 finding: the save outgrew 128 KB in long play).
func journal_facts() -> Dictionary:
	var flours: Dictionary = {}
	for k: StringName in flour_g:
		flours[String(k)] = flour_g[k]
	return {"kept_g": kept_g, "flour_g": flours, "water_g": water_g, "hooch_choice": String(hooch_choice)}


## A field-by-field copy (AC-05.3: "feed like last time" equals the previous feed except the time).
func copy() -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept_g
	a.flour_g = flour_g.duplicate()
	a.water_g = water_g
	a.hooch_choice = hooch_choice
	return a


## Rebuilds a feed from `to_dict()` (as PlayerHistory.last_feed stores it). Numbers may be JSON numbers or
## D-040 hex strings. Returns null on anything malformed; validation still happens in Session.apply().
static func from_dict(d: Dictionary) -> FeedAction:
	var r := DictReader.new(d)
	var a := FeedAction.new()
	a.kept_g = r.num("kept_g")
	a.water_g = r.num("water_g")
	a.hooch_choice = r.id("hooch_choice")
	var flours: Dictionary[StringName, float] = r.num_map("flour_g")
	if not r.ok or flours.is_empty():
		return null
	a.flour_g = flours
	return a


## 6C (D-094, architecture §16.2): the moldy and canonical-id checks here, then the hand-feed bounds through
## FeedBounds.check() (keep, flour, water and the 200 g total). The 150 +/- 5 g rule is gone, so no feed inside
## the bounds is refused when the lid closes, and every 6A amount at every hydration preset still passes.
func validate(state: StarterState, _env: EnvironmentState, _catalog: SimCatalog) -> StringName:
	if state.moldy:
		return REASON_MOLDY
	if flour_g.is_empty():
		return REASON_FLOUR
	for k: StringName in flour_g:
		if not SimConstants.FLOURS.has(k) or flour_g[k] < 0.0:
			return REASON_FLOUR
	if water_g < 0.0:
		return REASON_WATER
	if not HOOCH_CHOICES.has(hooch_choice):
		return REASON_HOOCH_CHOICE
	return FeedBounds.check(self, state)


func to_dict() -> Dictionary:
	var flours: Dictionary = {}
	for k: StringName in flour_g:
		flours[String(k)] = flour_g[k]
	var r: Vector2 = ratio()
	return {
		"kind": "feed",
		"kept_g": kept_g,
		"flour_g": flours,
		"water_g": water_g,
		"hooch_choice": String(hooch_choice),
		"ratio_flour": r.x,
		"ratio_water": r.y,
		"hydration_pct": hydration_pct(),
	}
