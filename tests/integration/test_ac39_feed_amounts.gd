extends SliceCase
## QA, Phase 6A (test-plan AC-39.4 to AC-39.6 and AC-39.10; D-087, D-090, BT-18): the feed sheet's amounts on a
## real Session. t1-core's unit tests check the table and the rules one case at a time; these are the
## properties across every tile, flour and hydration, and the round trip through Mix:
##   - the shown grams are roundi() of the action, and Mix applies exactly that action (BT-18)
##   - amount_for() finds the tile again, and is monotonic in f = flour / kept with the edges at 1.4 and 3.2
##   - the preview's forecast is the forecast after Mix (the forecast is the result)
##   - a starter lighter than the keep keeps all of it, and nothing is refused

const AMOUNT_IDS: Array[StringName] = [&"light", &"medium", &"hearty"]
const TILE_GRAMS: Dictionary[StringName, Array] = {
	&"light": [50.0, 50.0, 50.0], &"medium": [30.0, 60.0, 60.0], &"hearty": [14.0, 70.0, 70.0],
}
const HYDRATIONS: Array[float] = [60.0, 100.0, 125.0]
const PLACES: Array[Array] = [
	[&"counter", NAN], [&"warm_spot", NAN], [&"window_sill", NAN], [&"proofing_box", 24.0], [&"proofing_box", 30.0],
]


func _ready_6a() -> bool:
	return ready_for_integration() and require(&"p6a_amounts")


## AC-39.4 (BT-18): 3 tiles x 4 flours x 3 hydrations = 36 combinations, each previewed and mixed.
func test_ac39_4_every_tile_flour_and_hydration_mixes_what_it_shows() -> void:
	if not _ready_6a():
		return
	check_eq(SimConstants.FLOURS.size(), 4, "4 flours")
	var combos: int = 0
	var worst_gap: float = 0.0
	for id: StringName in AMOUNT_IDS:
		for flour: StringName in SimConstants.FLOURS.keys():
			for hyd: float in HYDRATIONS:
				var tag: String = "%s %s %d%%" % [id, flour, int(hyd)]
				var h: SliceHarness = mature_phone("amt_%s_%s_%d" % [id, flour, int(hyd)])
				var tile: FeedAmount = h.session.get_feed_amounts().find(id)
				if not check(tile != null, tag + ": the tile exists"):
					continue
				var want: FeedAction = FeedAction.from_preset(tile.flour_ratio(), flour, hyd)
				if is_equal_approx(hyd, 100.0):
					var g: Array = TILE_GRAMS[id]
					want = FeedAction.new()
					want.kept_g = g[0]
					want.flour_g = {flour: g[1]}
					want.water_g = g[2]
				var p: FeedPreview = h.session.preview_amount(id, flour, &"pour_off", hyd)
				check_eq(p.amount_id, id, tag + ": amount_id")
				check_eq(p.reason_key, &"", tag + ": validates on a full starter")
				check_eq(p.action.kept_g, want.kept_g, tag + ": kept is from_preset's (exact at 100%)")
				check_eq(p.action.flour_total_g(), want.flour_total_g(), tag + ": flour is from_preset's")
				check_eq(p.action.water_g, want.water_g, tag + ": water is from_preset's")
				check(p.action.flour_g.has(flour) and p.action.flour_g.size() == 1, tag + ": one flour, the chosen one")
				check_eq(p.kept_g, roundi(p.action.kept_g), tag + ": shown kept is roundi()")
				check_eq(p.flour_g, roundi(p.action.flour_total_g()), tag + ": shown flour is roundi()")
				check_eq(p.water_g, roundi(p.action.water_g), tag + ": shown water is roundi()")
				worst_gap = maxf(worst_gap, maxf(absf(p.water_g - p.action.water_g), absf(p.flour_g - p.action.flour_total_g())))
				check(absf(p.action.mass_after_g() - FeedAction.TARGET_TOTAL_G) <= FeedAction.MASS_TOLERANCE_G,
					tag + ": total %.1f g within 5 g of 150" % p.action.mass_after_g())
				check_eq(h.session.amount_for(p.action), id, tag + ": amount_for() finds the tile again")
				var r: ActionResult = h.apply(p.action)
				if not check(r != null and r.ok, tag + ": Mix is accepted"):
					continue
				var last: FeedAction = h.session.last_feed_action()
				check_eq(last.kept_g, p.action.kept_g, tag + ": Mix applied the previewed keep")
				check_eq(last.flour_total_g(), p.action.flour_total_g(), tag + ": Mix applied the previewed flour")
				check_eq(last.water_g, p.action.water_g, tag + ": Mix applied the previewed water")
				check(is_equal_approx(h.session.get_starter().mass_g, p.action.mass_after_g()),
					tag + ": the jar weighs %.2f g after Mix, the previewed total" % h.session.get_starter().mass_g)
				check_eq(h.session.amount_for(last), id, tag + ": the sheet reopens on the same tile")
				combos += 1
	check_eq(combos, 36, "36 combinations mixed")
	print("[amounts] 36 combinations; the widest gap between a shown and an applied gram is %.2f g" % worst_gap)
	check(worst_gap <= 0.5, "every shown gram within 0.5 g of the applied one")


## AC-39.5: the nearest tile by f = flour / kept. The edges are exact, and the mapping never steps back.
func test_ac39_5_nearest_tile_edges_and_monotonic() -> void:
	if not _ready_6a():
		return
	var h: SliceHarness = mature_phone("amt_nearest")
	var cases: Array[Array] = [
		[10.0, 10.0, &"light"], [10.0, 13.0, &"light"], [10.0, 13.99, &"light"], [10.0, 14.0, &"medium"],
		[10.0, 30.0, &"medium"], [10.0, 31.99, &"medium"], [10.0, 32.0, &"hearty"], [1.0, 50.0, &"hearty"],
	]
	for c: Array in cases:
		var a := FeedAction.new()
		a.kept_g = c[0]
		a.flour_g = {&"white_bread": c[1]}
		a.water_g = c[1]
		check_eq(h.session.amount_for(a), c[2], "kept %.0f g, flour %.2f g (f = %.3f)" % [c[0], c[1], c[1] / c[0]])
	for f: float in [1.3, 1.4, 3.0, 3.2, 50.0]:
		var want: StringName = &"light" if f < 1.4 else (&"medium" if f < 3.2 else &"hearty")
		for hyd: float in HYDRATIONS:
			var a: FeedAction = FeedAction.from_preset(f, &"white_bread", hyd)
			check_eq(h.session.amount_for(a), want, "1:%.1f at %d%%: %s" % [f, int(hyd), want])
	var order: Dictionary[StringName, int] = {&"light": 0, &"medium": 1, &"hearty": 2}
	var last_rank: int = 0
	var steps_back: int = 0
	for i: int in range(5, 6001):
		var a := FeedAction.new()
		a.kept_g = 100.0
		a.flour_g = {&"whole_wheat": float(i)}
		a.water_g = float(i)
		var rank: int = order[h.session.amount_for(a)]
		if rank < last_rank:
			steps_back += 1
		last_rank = rank
	check_eq(steps_back, 0, "f from 0.05 to 60 in steps of 0.01: the tile never steps back")
	check_eq(last_rank, 2, "f = 60 is hearty")
	var empty := FeedAction.new()
	check_eq(h.session.amount_for(empty), &"light", "no keep: the default tile")
	var fresh: SliceHarness = phone("amt_fresh")
	check_eq(fresh.seed_save(SliceHarness.mature()), OK, "seed written")
	fresh.launch()
	check_eq(fresh.session.amount_for(fresh.session.last_feed_action()), &"light", "no feed yet: light")


## AC-39.6: the forecast is the result. The preview's forecast equals get_forecast() after Mix, at every
## tile and place, and the window words agree. The fridge gives FEED_FIT_FRIDGE.
func test_ac39_6_the_previewed_forecast_is_the_forecast_after_mix() -> void:
	if not _ready_6a():
		return
	var worst_s: float = 0.0
	for place: Array in PLACES:
		for id: StringName in AMOUNT_IDS:
			var tag: String = "%s %s %s" % [id, place[0], str(place[1])]
			var h: SliceHarness = mature_phone("fc_%s_%s_%s" % [id, place[0], str(place[1])])
			h.apply(SetEnvironmentAction.to_location(place[0], float(place[1])))
			var p: FeedPreview = h.session.preview_amount(id, &"white_bread")
			if not check(p.forecast != null and p.forecast.has_window, tag + ": the preview has a window"):
				continue
			check_eq(p.fit_key, &"", tag + ": no fridge note")
			var r: ActionResult = h.apply(p.action)
			if not check(r != null and r.ok, tag + ": Mix accepted"):
				continue
			var after: PeakForecast = h.session.get_forecast()
			if not check(after != null and after.has_window, tag + ": a window after Mix"):
				continue
			for field: StringName in [&"at_peak_start_min_s", &"at_peak_start_max_s", &"peak_min_s", &"peak_max_s"]:
				var d: float = absf(float(after.get(field)) - float(p.forecast.get(field)))
				worst_s = maxf(worst_s, d)
				check(d <= 1.0, "%s: %s %.0f s after Mix vs %.0f s previewed" % [tag, field, float(after.get(field)),
					float(p.forecast.get(field))])
			check_eq(h.session.get_forecast_window_key(), p.window_key, tag + ": the same window words")
	print("[amounts] previewed vs after-Mix forecast: widest gap %.3f s" % worst_s)
	for id: StringName in AMOUNT_IDS:
		var cold: SliceHarness = mature_phone("fc_fridge_" + id)
		cold.apply(SetEnvironmentAction.to_location(&"fridge"))
		check_eq(cold.session.preview_amount(id, &"white_bread").fit_key, &"FEED_FIT_FRIDGE", id + " in the fridge")


## AC-39.10 (D-090): a starter lighter than the tile's keep keeps all of it, discards 0 and is never refused.
func test_ac39_10_a_light_starter_keeps_all_of_it() -> void:
	if not _ready_6a():
		return
	for mass: float in [30.0, 12.4, 49.9]:
		for id: StringName in AMOUNT_IDS:
			for hyd: float in HYDRATIONS:
				var tag: String = "%.1f g, %s at %d%%" % [mass, id, int(hyd)]
				var h: SliceHarness = phone("keepall_%s_%s_%d" % [str(mass), id, int(hyd)])
				var s: StarterState = SliceHarness.mature()
				s.mass_g = mass
				check_eq(h.seed_save(s), OK, tag + ": seed written")
				h.launch()
				var full: FeedAction = h.session.get_feed_amounts().action(id, &"white_bread", hyd)
				var p: FeedPreview = h.session.preview_amount(id, &"white_bread", &"pour_off", hyd)
				check_eq(p.reason_key, &"", tag + ": never refused")
				if full.kept_g >= mass:
					check_eq(p.action.kept_g, mass, tag + ": keeps the whole starter")
					check_eq(p.discard_g, 0, tag + ": discards 0")
				else:
					check_eq(p.action.kept_g, full.kept_g, tag + ": a heavier starter keeps the tile's keep")
					check_eq(p.discard_g, roundi(mass - full.kept_g), tag + ": discards the rest")
				check_eq(p.action.flour_total_g(), full.flour_total_g(), tag + ": the tile's flour")
				check_eq(p.action.water_g, full.water_g, tag + ": the tile's water")
				var r: ActionResult = h.apply(p.action)
				if not check(r != null and r.ok, tag + ": Mix accepted"):
					continue
				check(is_equal_approx(h.session.get_starter().mass_g, p.action.mass_after_g()),
					tag + ": fed mass %.2f g = kept + flour + water" % h.session.get_starter().mass_g)
