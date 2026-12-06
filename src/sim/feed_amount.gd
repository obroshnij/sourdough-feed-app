class_name FeedAmount
extends RefCounted
## One fixed amount of the feed sheet (D-087, D-090): grams of starter kept, flour and water at standard
## hydration (100%). A row of `FeedAmounts`, read from `data/feed_amounts.json`. Pure data. The id is UI-only
## and never saved: a feed carries grams.

var id: StringName = &""
var kept_g: float = 0.0
var flour_g: float = 0.0
var water_g: float = 0.0


static func make(amount_id: StringName, kept: float, flour: float, water: float) -> FeedAmount:
	var a := FeedAmount.new()
	a.id = amount_id
	a.kept_g = kept
	a.flour_g = flour
	a.water_g = water
	return a


## Parts of flour per part of starter kept: the x of 1 : x : y. 0 when nothing is kept.
func flour_ratio() -> float:
	return flour_g / kept_g if kept_g > 0.0 else 0.0


## The feed this amount gives with `flour_id` at `hydration_pct` (a FeedPlanner.HYDRATION_PRESETS value).
## At standard hydration, the amount's own grams exactly. At any other, the same flour-to-starter ratio
## through FeedAction.from_preset, so the total stays about 150 g and the hydration is the one asked for.
## D-090: a jar lighter than the amount to keep (`jar_mass_g`) keeps all of it; flour and water stay.
func action(flour_id: StringName, hydration_pct: float = FeedPlanner.SLICE_HYDRATION_PCT,
		jar_mass_g: float = INF) -> FeedAction:
	var a: FeedAction
	if is_equal_approx(hydration_pct, FeedPlanner.SLICE_HYDRATION_PCT):
		a = FeedAction.new()
		a.kept_g = kept_g
		a.flour_g = {flour_id: flour_g}
		a.water_g = water_g
	else:
		a = FeedAction.from_preset(flour_ratio(), flour_id, hydration_pct)
	if a.kept_g > jar_mass_g:
		a.kept_g = jar_mass_g
	return a


func to_dict() -> Dictionary:
	return {"id": String(id), "kept_g": kept_g, "flour_g": flour_g, "water_g": water_g}
