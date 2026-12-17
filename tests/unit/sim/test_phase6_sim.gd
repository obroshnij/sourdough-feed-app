extends TestCase
## Phase 6A on the pure sim side: the info line's readings in StarterSnapshot (D-086) and the fixed feed
## amounts (D-087, FeedAmount and FeedAmounts). Owner: T1.

## 2026-11-26 00:00 UTC: a UTC midnight.
const T0: int = 1795651200
const H: int = 3600
const DAY: int = 86400


func _counter() -> EnvironmentState:
	return EnvironmentState.at_location(&"counter")


## A starter adopted at `born` and stepped (on paper) to the grid time `sim_time`.
func _starter(born: int, sim_time: int) -> StarterState:
	var s := StarterState.new()
	s.id = "91a54c5f886f6a48"
	s.name = "Juniper"
	s.born_unix = born
	s.sim_time_unix = sim_time
	return s


func _snap(s: StarterState, env: EnvironmentState, offset_s: int = 0) -> StarterSnapshot:
	return StarterSnapshot.make(s, StateDeriver.derive(s, env), env, offset_s)


func test_readings_come_from_the_state_and_the_place() -> void:
	if not require(&"p6a_readings"):
		return
	var s: StarterState = _starter(T0, T0)
	s.mass_g = 147.6
	var snap: StarterSnapshot = _snap(s, _counter())
	check_eq(snap.temperature_c, 22.0, "the counter's set temperature")
	check_eq(snap.mass_g, 147.6, "the starter's own weight, raw")
	check_eq(roundi(snap.mass_g), 148, "the HUD rounds it to whole grams")
	check_eq(_snap(s, EnvironmentState.at_location(&"fridge")).temperature_c, 4.0,
		"the fridge reads 4, not the kitchen")
	var box: EnvironmentState = EnvironmentState.at_location(&"proofing_box")
	box.temperature_c = 29.0
	check_eq(_snap(s, box).temperature_c, 29.0, "the proofing box reads the player's setting")
	var raw: EnvironmentState = EnvironmentState.make(23.4, 50.0)
	check_eq(_snap(s, raw).temperature_c, 23.4, "raw, so a later °F setting converts from it")


func test_age_counts_whole_days_on_the_sim_clock() -> void:
	if not require(&"p6a_readings"):
		return
	var born: int = T0 + 90
	# born_unix is the adoption second, sim_time_unix sits on the grid: the first minute is behind born.
	check_eq(StarterSnapshot.age_days_of(_starter(born, Sim.grid(born))), 0, "never -1 in the first minute")
	check_eq(StarterSnapshot.age_days_of(_starter(born, born + DAY - 60)), 0, "a minute short of a day")
	check_eq(StarterSnapshot.age_days_of(_starter(born, born + DAY)), 1, "one day to the second")
	check_eq(StarterSnapshot.age_days_of(_starter(born, born + 10 * DAY + 5 * H)), 10, "ten days and change")
	# The same count as the memorial's days together.
	var m := Memorial.new()
	m.born_unix = born
	m.ended_unix = born + 37 * DAY + 23 * H
	check_eq(StarterSnapshot.age_days_of(_starter(born, m.ended_unix)), m.days_together(),
		"agrees with Memorial.days_together()")
	# A device offset changes nothing: the age only reads the sim clock.
	var s: StarterState = _starter(born, born + 2 * DAY)
	for offset: int in [0, 7200, -18000, 19800, 50400]:
		check_eq(_snap(s, _counter(), offset).age_days, 2, "offset %d leaves the age alone" % offset)


func test_day_number_follows_the_local_calendar_at_the_boundaries() -> void:
	if not require(&"p6a_readings"):
		return
	# UTC+2: local midnight is 22:00 UTC. Adopted at local 23:58:30, the day before T0's local date.
	var offset: int = 2 * H
	var midnight: int = T0 - offset
	var born: int = midnight - 90
	var before: StarterState = _starter(born, Sim.grid(midnight - 1))
	check_eq(StarterSnapshot.day_number_of(before, offset), 1, "day 1 until local midnight")
	check_eq(StarterSnapshot.age_days_of(before), 0, "age 0")
	var after: StarterState = _starter(born, midnight)
	check_eq(StarterSnapshot.day_number_of(after, offset), 2, "day 2 from local midnight on")
	check_eq(StarterSnapshot.age_days_of(after), 0, "but still under a day old")
	check_eq(StarterSnapshot.day_number_of(after, 0), 1, "in UTC that instant is still the first day")
	check_eq(LocalDay.day_key(born, offset), "2026-11-25", "adopted on the 25th, local")
	check_eq(LocalDay.day_key(after.sim_time_unix, offset), "2026-11-26", "the 26th, local")
	var later: StarterState = _starter(born, midnight + 2 * DAY - 60)
	check_eq(StarterSnapshot.day_number_of(later, offset), 3, "a minute before the third local midnight")
	later.sim_time_unix = midnight + 2 * DAY
	check_eq(StarterSnapshot.day_number_of(later, offset), 4, "at the third local midnight")
	# Adopted at the very start of a local day: day 1 for the whole day.
	var dawn: StarterState = _starter(midnight, midnight + DAY - 60)
	check_eq(StarterSnapshot.day_number_of(dawn, offset), 1, "adopted at 00:00, day 1 until 23:59")
	# Never below 1, even with the sim clock behind born_unix.
	check_eq(StarterSnapshot.day_number_of(_starter(midnight + 30, midnight - 60), offset), 1, "never 0")
	check_eq(_snap(after, _counter(), offset).day_number, 2, "make() fills it with the offset given")


func test_an_empty_jar_keeps_the_place_and_nothing_else() -> void:
	if not require(&"p6a_readings"):
		return
	var e: StarterState = StarterState.make_empty(T0 + 5 * DAY)
	e.born_unix = T0
	var snap: StarterSnapshot = StarterSnapshot.make(e, DerivedState.new(), EnvironmentState.at_location(&"fridge"))
	check(snap.empty_jar, "empty")
	check_eq(snap.temperature_c, 4.0, "the place still has its temperature")
	check_eq(snap.mass_g, 0.0, "no weight")
	check_eq(snap.age_days, 0, "no age")
	check_eq(snap.day_number, 0, "no day")


func test_the_temperature_trend_has_a_two_degree_band() -> void:
	if not require(&"p6a_readings"):
		return
	# D-091: warming or cooling while the starter is more than 2 °C from its place, by sign.
	check_eq(StarterSnapshot.trend_of(22.0, 22.0), &"steady", "at the place's temperature")
	check_eq(StarterSnapshot.trend_of(20.0, 22.0), &"steady", "2 °C colder is still steady")
	check_eq(StarterSnapshot.trend_of(19.9, 22.0), &"warming", "2.1 °C colder: warming up")
	check_eq(StarterSnapshot.trend_of(24.0, 22.0), &"steady", "2 °C warmer is still steady")
	check_eq(StarterSnapshot.trend_of(24.1, 22.0), &"cooling", "2.1 °C warmer: cooling down")
	check_eq(StarterSnapshot.trend_of(4.0, 22.0), &"warming", "just out of the fridge")
	check_eq(StarterSnapshot.trend_of(22.0, 4.0), &"cooling", "just into the fridge")
	var s: StarterState = _starter(T0, T0)
	s.temp_c = 6.5
	check_eq(_snap(s, _counter()).temperature_trend, &"warming", "make() reads StarterState.temp_c")
	s.temp_c = 22.0
	check_eq(_snap(s, EnvironmentState.at_location(&"fridge")).temperature_trend, &"cooling", "and the place")
	var e: StarterState = StarterState.make_empty(T0)
	e.temp_c = 4.0
	check_eq(StarterSnapshot.make(e, DerivedState.new(), _counter()).temperature_trend, &"steady",
		"an empty jar is steady")
	check_eq(StarterSnapshot.trend_of(40.0, 45.0), &"steady", "the place is clamped to 40 °C, as Sim.step does")


func test_the_trend_settles_when_the_spec_says() -> void:
	if not require(&"p6a_readings"):
		return
	# Spec v1.2 V24 (sim.py temp_trend): MATURE with temp_c at the old place, moved at t = 0. The trend says
	# warming or cooling at once and settles at these hours, each ±0.05 h; once steady it stays steady.
	var moves: Array = [
		[&"fridge", &"counter", &"warming", 3.30], [&"counter", &"fridge", &"cooling", 3.30],
		[&"counter", &"warm_spot", &"warming", 1.05], [&"counter", &"window_sill", &"cooling", 1.05],
		[&"counter", &"proofing_box", &"warming", 2.08],
	]
	for m: Array in moves:
		var from_id: StringName = m[0]
		var to_id: StringName = m[1]
		var first_trend: StringName = m[2]
		var expect_h: float = m[3]
		var from: EnvironmentState = EnvironmentState.at_location(from_id)
		var to: EnvironmentState = EnvironmentState.at_location(to_id)
		if to_id == &"proofing_box":
			to.temperature_c = 30.0
		var tag: String = "%s to %s" % [from_id, to_id]
		var s: StarterState = SimFixtures.mature()
		s.temp_c = from.temperature_c
		check_eq(StarterSnapshot.trend_of(s.temp_c, to.temperature_c), first_trend, tag + " at t = 0")
		var settled_h: float = -1.0
		var flipped_back: bool = false
		for i: int in 6 * 60:
			Sim.step(s, to)
			var trend: StringName = StarterSnapshot.trend_of(s.temp_c, to.temperature_c)
			if settled_h < 0.0 and trend == &"steady":
				settled_h = (i + 1) * SimConstants.DT_S / 3600.0
			elif settled_h >= 0.0 and trend != &"steady":
				flipped_back = true
		check_close(settled_h, expect_h, 0.0, 0.05, tag + " settles at %.2f h" % settled_h)
		check(not flipped_back, tag + " stays steady once settled")
	var long: StarterState = SimFixtures.mature()
	long.temp_c = 4.0
	for i: int in 200 * 60:
		Sim.step(long, _counter())
	check_eq(StarterSnapshot.trend_of(long.temp_c, 22.0), &"steady", "200 h at the counter: steady")


# ------------------------------------------------------------------ fixed feed amounts (D-087, D-090)
func _table_dict() -> Dictionary:
	return {
		"version": 1, "default": "small", "tour": "big",
		"amounts": [
			{"id": "small", "kept_g": 50, "flour_g": 50, "water_g": 50},
			{"id": "big", "kept_g": 25, "flour_g": 62.5, "water_g": 62.5},
		],
	}


func _probe(mass_g: float = 100.0) -> StarterState:
	var s := StarterState.new()
	s.mass_g = mass_g
	return s


func _odd(kept: float, flour: float) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	a.flour_g = {&"white_bread": flour}
	a.water_g = flour
	return a


func test_builtin_amounts_are_the_slice_presets_as_grams() -> void:
	if not require(&"p6a_amounts"):
		return
	var t: FeedAmounts = FeedAmounts.builtin()
	var ids: Array[StringName] = [&"light", &"medium", &"hearty"]
	check_eq(t.ids(), ids, "D-090's ids in order")
	check_eq([t.default_id, t.tour_id], [&"light", &"light"], "the first feed and the tour are light")
	check_eq(t.heartiest_id(), &"hearty", "hearty has the most flour per starter")
	# game-designer's table, keep/flour/water in whole grams (roundi, as the sheet shows them).
	var grams: Dictionary = {
		&"light": {&"stiff": [58, 58, 35], &"standard": [50, 50, 50], &"loose": [46, 46, 58]},
		&"medium": {&"stiff": [36, 72, 43], &"standard": [30, 60, 60], &"loose": [27, 54, 68]},
		&"hearty": {&"stiff": [17, 85, 50], &"standard": [14, 70, 70], &"loose": [12, 60, 75]},
	}
	var ratio: Dictionary = {&"light": 1.0, &"medium": 2.0, &"hearty": 5.0}
	for id: StringName in ids:
		for h: StringName in FeedPlanner.HYDRATION_IDS:
			var pct: float = FeedPlanner.HYDRATION_PRESETS[h]
			var a: FeedAction = t.action(id, &"whole_wheat", pct)
			var preset: FeedAction = FeedAction.from_preset(ratio[id], &"whole_wheat", pct)
			check_eq(a.to_dict(), preset.to_dict(), "%s at %s is the old preset, field by field" % [id, h])
			check_eq([roundi(a.kept_g), roundi(a.flour_total_g()), roundi(a.water_g)], grams[id][h],
				"%s at %s shows the designer's grams" % [id, h])
			check_between(a.mass_after_g(), 147.0, 154.0, "%s at %s weighs 147 to 154 g" % [id, h])
			check_eq(a.validate(_probe(), null, null), &"", "%s at %s is accepted" % [id, h])
	check(FeedAmounts.from_dict(t.to_dict()) != null, "builtin() passes its own validation")


func test_an_amount_gives_its_grams_at_standard_and_keeps_its_ratio_otherwise() -> void:
	if not require(&"p6a_amounts"):
		return
	var t: FeedAmounts = FeedAmounts.from_dict(_table_dict())
	check(t != null, "a valid table parses")
	var ids: Array[StringName] = [&"small", &"big"]
	check_eq(t.ids(), ids, "file order")
	check_eq([t.default_id, t.tour_id], [&"small", &"big"], "default and tour")
	var std: FeedAction = t.action(&"big", &"rye")
	check_eq([std.kept_g, std.flour_total_g(), std.water_g], [25.0, 62.5, 62.5], "the file's grams exactly")
	check_eq(std.flour_g.keys(), [&"rye"], "all of it the flour asked for")
	var loose: FeedAction = t.action(&"big", &"rye", 125.0)
	check_close(loose.ratio().x, 2.5, 0.0, 0.05, "125% keeps 1 : 2.5 flour")
	check_close(loose.hydration_pct(), 125.0, 0.0, 1.0, "and is 125%")
	check_close(loose.mass_after_g(), FeedAction.TARGET_TOTAL_G, 0.0, FeedAction.MASS_TOLERANCE_G, "about 150 g")
	check(t.action(&"nope", &"rye") == null and t.find(&"nope") == null, "an unknown id is null")
	check_eq(t.find(&"small").flour_ratio(), 1.0, "flour ratio")


func test_a_light_jar_keeps_all_of_it_and_the_feed_goes_ahead() -> void:
	if not require(&"p6a_amounts"):
		return
	# D-090: a starter lighter than the amount to keep keeps all of it, and its flour and water stay.
	var t: FeedAmounts = FeedAmounts.builtin()
	var a: FeedAction = t.action(&"light", &"white_bread", 100.0, 32.0)
	check_eq([a.kept_g, a.flour_total_g(), a.water_g], [32.0, 50.0, 50.0], "keeps 32 g, adds 50 and 50")
	check_eq(a.validate(_probe(32.0), null, null), &"", "accepted at 132 g: the lower mass bound is gone")
	var stiff: FeedAction = t.action(&"light", &"white_bread", 60.0, 40.0)
	check_eq([stiff.kept_g, stiff.flour_total_g(), stiff.water_g], [40.0, 58.0, 34.8], "the same at 60%")
	check_eq(stiff.validate(_probe(40.0), null, null), &"", "accepted at 60% too")
	check_eq(t.action(&"light", &"white_bread", 100.0, 100.0).kept_g, 50.0, "a full jar keeps the amount")
	var s: StarterState = SimFixtures.mature()
	s.mass_g = 32.0
	Sim.feed(s, a.kept_g, a.flour_g, a.water_g, 0.5, false)
	check_eq(s.mass_g, 132.0, "the sim feeds it: 32 + 50 + 50")
	# 6C (D-094): the 155 g cap is gone; validate() checks the hand-feed bounds (FeedBounds.check), 200 g in all.
	check_eq(_odd(60.0, 50.0).validate(_probe(), null, null), &"", "160 g is fine since 6C")
	check_eq(_odd(50.0, 75.0).validate(_probe(), null, null), &"", "200 g is at the cap")
	check_eq(_odd(50.0, 76.0).validate(_probe(), null, null), GameAction.REASON_FLOUR, "flour past (200 - 50) / 2")
	var over: FeedAction = _odd(5.0, 97.0)
	over.water_g = 99.0
	check_eq(over.validate(_probe(), null, null), GameAction.REASON_MASS, "5 + 97 + 99 g is over 200 g")
	check_eq(_odd(20.0, 20.0).validate(_probe(), null, null), &"", "60 g is fine")


func test_amount_for_finds_the_nearest_tile_by_the_flour_ratio() -> void:
	if not require(&"p6a_amounts"):
		return
	var t: FeedAmounts = FeedAmounts.builtin()
	for id: StringName in t.ids():
		for flour: StringName in SimConstants.FLOUR_IDS:
			for h: StringName in FeedPlanner.HYDRATION_IDS:
				var a: FeedAction = t.action(id, flour, FeedPlanner.HYDRATION_PRESETS[h])
				check_eq(t.id_for(a), id, "%s %s %s finds itself" % [id, flour, h])
	check_eq([t.boundary(0), t.boundary(1)], [1.4, 3.2], "game-designer's boundaries, exact")
	# A last feed that matches no tile (old or test saves): f < 1.4 light, f < 3.2 medium, else hearty.
	var cases: Array = [[50.0, 15.0, &"light"], [50.0, 69.5, &"light"], [50.0, 70.0, &"medium"],
		[25.0, 79.5, &"medium"], [25.0, 80.0, &"hearty"], [3.0, 150.0, &"hearty"], [60.0, 30.0, &"light"]]
	for c: Array in cases:
		var feed: FeedAction = _odd(c[0], c[1])
		check_eq(t.id_for(feed), c[2], "f = %.3f picks %s" % [feed.flour_total_g() / feed.kept_g, c[2]])
	check_eq(t.id_for(null), &"light", "no feed: the default")
	check_eq(t.id_for(FeedAction.from_ratio(3.0, 3.0, &"white_bread")), &"medium", "1:3:3 is nearer 1:2:2")


func test_a_bad_amounts_table_is_refused_whole() -> void:
	if not require(&"p6a_amounts"):
		return
	var bad: Dictionary[String, Callable] = {
		"wrong version": func(d: Dictionary) -> void: d["version"] = 2,
		"no amounts": func(d: Dictionary) -> void: d["amounts"] = [],
		"amounts not a list": func(d: Dictionary) -> void: d["amounts"] = {},
		"a row not a dictionary": func(d: Dictionary) -> void: (d["amounts"] as Array).append(5),
		"missing default": func(d: Dictionary) -> void: d.erase("default"),
		"default not an amount": func(d: Dictionary) -> void: d["default"] = "huge",
		"tour not an amount": func(d: Dictionary) -> void: d["tour"] = "huge",
		"duplicate id": func(d: Dictionary) -> void: _row(d, 1)["id"] = "small",
		"uppercase id": func(d: Dictionary) -> void: _row(d, 0)["id"] = "Small",
		"id starts with a digit": func(d: Dictionary) -> void: _row(d, 0)["id"] = "1small",
		"id with a dash": func(d: Dictionary) -> void: _row(d, 0)["id"] = "sm-all",
		"empty id": func(d: Dictionary) -> void: _row(d, 0)["id"] = "",
		"missing grams": func(d: Dictionary) -> void: _row(d, 0).erase("water_g"),
		"grams as text": func(d: Dictionary) -> void: _row(d, 0)["kept_g"] = "50",
		"water not equal to flour": func(d: Dictionary) -> void: _row(d, 0)["water_g"] = 45,
		"flour past the 6C cap": func(d: Dictionary) -> void: _row(d, 0).merge({"flour_g": 76, "water_g": 76}, true),
		"nothing kept": func(d: Dictionary) -> void: _row(d, 0).merge({"kept_g": 0, "flour_g": 75, "water_g": 75}, true),
		"no flour": func(d: Dictionary) -> void: _row(d, 0).merge({"kept_g": 50, "flour_g": 0, "water_g": 0}, true),
		"ratios not rising": func(d: Dictionary) -> void: (d["amounts"] as Array).reverse(),
		"the same ratio twice": func(d: Dictionary) -> void: _row(d, 1).merge(
			{"kept_g": 50, "flour_g": 50, "water_g": 50}, true),
	}
	for why: String in bad:
		var d: Dictionary = _table_dict().duplicate(true)
		bad[why].call(d)
		check(FeedAmounts.from_dict(d) == null, "refused: %s" % why)
	check(FeedAmounts.from_dict(_table_dict()) != null, "and the untouched table is fine")


static func _row(d: Dictionary, i: int) -> Dictionary:
	var rows: Array = d["amounts"]
	var row: Dictionary = rows[i]
	return row


func test_the_routine_note_rule_is_unchanged() -> void:
	if not require(&"p6a_amounts"):
		return
	# D-090 keeps game-mechanics §2.2's rule (Session adds "not the heartiest amount"): 3 feeds 20 h or more
	# apart and a quick peak still give it from the pure preview.
	var h := PlayerHistory.new()
	h.recent_feed_unix = [T0 - 60 * H, T0 - 40 * H, T0 - 20 * H]
	var s: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(s)
	s.sim_time_unix = T0
	s = Demo.run_to_peak(s, _counter())
	var p: FeedPreview = FeedPlanner.preview(s, _counter(), h, FeedAmounts.builtin().action(&"light",
		&"white_bread"), T0, 0)
	check(p.routine_hint, "light after a once-a-day rhythm: the note's conditions hold")


func test_the_amounts_peak_inside_their_windows_at_the_counter() -> void:
	if not require(&"p6a_amounts"):
		return
	# BT-17 for the amounts (game-mechanics §2.2): at the counter, at maturity 0.2 and 0.6 and every hydration,
	# light, medium and hearty start at_peak inside 4 to 7 h, 7 to 10 h and 10 to 16 h. Every other place but
	# the fridge keeps light < medium < hearty. It takes over from the schedule answers' BT-17 test.
	var t: FeedAmounts = FeedAmounts.builtin()
	var windows: Dictionary[StringName, Vector2] = {
		&"light": Vector2(4.0, 7.0), &"medium": Vector2(7.0, 10.0), &"hearty": Vector2(10.0, 16.0),
	}
	var base: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(base)
	base.sim_time_unix = T0
	base = Demo.run_to_peak(base, _counter())
	for place: StringName in [&"counter", &"warm_spot", &"window_sill", &"proofing_box"]:
		var env: EnvironmentState = EnvironmentState.at_location(place)
		for maturity: float in [0.2, 0.6]:
			var s: StarterState = base.copy()
			s.maturity = maturity
			for h: StringName in FeedPlanner.HYDRATION_IDS:
				var last_mid_h: float = 0.0
				for id: StringName in t.ids():
					var tag: String = "%s at %s, maturity %.1f, %s" % [id, place, maturity, h]
					var f: PeakForecast = Forecast.peak_window(s, env,
						t.action(id, &"white_bread", FeedPlanner.HYDRATION_PRESETS[h]))
					if not check(f.has_window, tag + " has a forecast"):
						continue
					var lo_h: float = f.at_peak_start_min_s / H
					var hi_h: float = f.at_peak_start_max_s / H
					if place == &"counter":
						check_between(lo_h, windows[id].x, windows[id].y, tag + ": the early end is in its window")
						check_between(hi_h, windows[id].x, windows[id].y, tag + ": the late end is in its window")
					var mid_h: float = (lo_h + hi_h) * 0.5
					check(mid_h > last_mid_h, tag + " peaks after the smaller amount")
					last_mid_h = mid_h
