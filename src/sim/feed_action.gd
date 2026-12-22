class_name FeedAction
extends GameAction
## A feed (data-models.md §4, spec §2.1 and §6). Carries grams, so the sim and journal never depend on UI math.

const TARGET_TOTAL_G: float = 150.0
## How far a ratio preset's total may sit from TARGET_TOTAL_G: game-mechanics §2.3 gives 154 g for 1:5:5 (flour
## and water rounded to 5 g). validate() no longer uses it (6D: FeedLimits.check(), the jar's capacity). Kept for
## the presets' own tests.
const MASS_TOLERANCE_G: float = 5.0
## The pre-6C hydration range. validate() has no hydration range since 6D (FeedLimits). Kept for reference only.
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
## thinner, flour and water are rounded to 5 g. Equal to from_ratio(f, f, flour) at 100%. Every old feed amount
## (6A's light, medium and hearty: 1:1:1, 1:2:2, 1:5:5) x HYDRATION_PRESETS lands within MASS_TOLERANCE_G of 150 g:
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


## 6D (mechanics §16.4, game-copy §11's {ratio}): "1:2:2", "1:0.5:0.5", "1:19:20", "1:<0.1:2". The parts are
## flour and water per gram kept: one decimal under 10, whole from 10 up, half away from zero, no trailing ".0",
## and "<0.1" for a part above 0 that rounds to 0.
func ratio_text_free() -> String:
	var k: float = maxf(kept_g, SimConstants.KEPT_MIN_G)
	return "1:%s:%s" % [ratio_part(flour_total_g() / k), ratio_part(water_g / k)]


## One part of ratio_text_free().
static func ratio_part(x: float) -> String:
	if x <= 0.0:
		return "0"
	var tenths: int = roundi(x * 10.0)
	if tenths >= 100:
		return str(roundi(x))
	if tenths == 0:
		return "<0.1"
	if tenths % 10 == 0:
		@warning_ignore("integer_division")
		return str(tenths / 10)
	@warning_ignore("integer_division")
	return "%d.%d" % [tenths / 10, tenths % 10]


## 6D (mechanics §16.4): each flour's whole-percent share of `flours` (id to grams), largest first: they sum to 100
## by largest remainder, and any flour present gets at least 1%. Ties keep SimConstants.FLOUR_IDS order. Each row
## is [pct: int, id: StringName]. Empty with no flour. JarDraft's live plate and the journal line read the same.
static func share_pcts(flours: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	var ids: Array[StringName] = []
	var total: float = 0.0
	for id: StringName in SimConstants.FLOUR_IDS:
		var g: float = float(flours.get(id, flours.get(String(id), 0.0)))
		if g > 0.0:
			ids.append(id)
			total += g
	if ids.is_empty():
		return out
	var pct: Array[int] = []
	var frac: Array[float] = []
	var sum: int = 0
	for id: StringName in ids:
		var raw: float = float(flours.get(id, flours.get(String(id), 0.0))) / total * 100.0
		var whole: int = maxi(1, floori(raw))
		pct.append(whole)
		frac.append(raw - floorf(raw) if floori(raw) >= 1 else -1.0)
		sum += whole
	var by_rem: Array[int] = []
	for i: int in ids.size():
		by_rem.append(i)
	by_rem.sort_custom(func(a: int, b: int) -> bool: return frac[a] > frac[b] or (frac[a] == frac[b] and a < b))
	var n: int = 0
	while sum < 100:
		pct[by_rem[n % by_rem.size()]] += 1
		sum += 1
		n += 1
	while sum > 100:
		var top: int = 0
		for i: int in ids.size():
			if pct[i] > pct[top] or (pct[i] == pct[top] and frac[i] < frac[top]):
				top = i
		pct[top] -= 1
		sum -= 1
	var order: Array[int] = []
	for i: int in ids.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return pct[a] > pct[b] or (pct[a] == pct[b] and a < b))
	for i: int in order:
		out.append([pct[i], ids[i]])
	return out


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
## D-040 hex strings. An empty flour map is an adjust (6D, architecture §17.8). Returns null on anything
## malformed; validation still happens in Session.apply().
static func from_dict(d: Dictionary) -> FeedAction:
	var r := DictReader.new(d)
	var a := FeedAction.new()
	a.kept_g = r.num("kept_g")
	a.water_g = r.num("water_g")
	a.hooch_choice = r.id("hooch_choice")
	var flours: Dictionary[StringName, float] = r.num_map("flour_g")
	if not r.ok:
		return null
	a.flour_g = flours
	return a


## 6D (D-115, data-models §4.3): not moldy; flour ids canonical, each >= 0, and the map may be empty (an adjust);
## water >= 0; the hooch choice canonical; then FeedLimits.check()'s physical limits (the keep from 0.001 g to
## Sim.jar_g(), the total from min(5 g, the jar) to BRIM_G, 776.5 g since Phase 8 wave 1). No flour minimum, no hydration range and no ratio cap, so
## every 6A amount, every 6C hand feed and every JarDraft.to_action() passes.
func validate(state: StarterState, _env: EnvironmentState, _catalog: SimCatalog) -> StringName:
	if state.moldy:
		return REASON_MOLDY
	for k: StringName in flour_g:
		if not SimConstants.FLOURS.has(k) or flour_g[k] < 0.0:
			return REASON_FLOUR
	if water_g < 0.0:
		return REASON_WATER
	if not HOOCH_CHOICES.has(hooch_choice):
		return REASON_HOOCH_CHOICE
	return FeedLimits.check(self, state)


## True when flour went in: a feed for every rule. False is an adjust (mechanics §16.7, architecture §17.6).
func is_feed() -> bool:
	return flour_total_g() > 0.0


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
