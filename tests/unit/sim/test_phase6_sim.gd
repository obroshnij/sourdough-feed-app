extends TestCase
## Phase 6A on the pure sim side: the info line's readings in StarterSnapshot (D-086) and the old fixed feed
## amounts' peaks (D-087; the table itself went in 6D's wave 3). Owner: T1.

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


# ------------------------------------------------------------------ the old feed amounts (D-087, D-090)
# 6A's table (FeedAmounts, removed in 6D's wave 3) was light 50/50/50, medium 30/60/60 and hearty 14/70/70 at
# 100%, and the same ratio through FeedAction.from_preset() at the other presets: from_preset() at 1, 2 and 5
# gives those grams exactly. The sim's calibration against them stays (BT-17).
const RATIOS: Dictionary[StringName, float] = {&"light": 1.0, &"medium": 2.0, &"hearty": 5.0}


func test_the_routine_note_rule_is_unchanged() -> void:
	if not require(&"p6a_amounts"):
		return
	# D-090 keeps game-mechanics §2.2's rule: 3 feeds 20 h or more apart and a quick peak still give it from the
	# pure preview. 6D's counter shows its own note (Session.routine_note_due()); FeedPlanner keeps this one.
	var h := PlayerHistory.new()
	h.recent_feed_unix = [T0 - 60 * H, T0 - 40 * H, T0 - 20 * H]
	var s: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(s)
	s.sim_time_unix = T0
	s = Demo.run_to_peak(s, _counter())
	var p: FeedPreview = FeedPlanner.preview(s, _counter(), h, FeedAction.from_preset(RATIOS[&"light"],
		&"white_bread"), T0, 0)
	check(p.routine_hint, "light after a once-a-day rhythm: the note's conditions hold")


func test_the_amounts_peak_inside_their_windows_at_the_counter() -> void:
	if not require(&"p6a_amounts"):
		return
	# BT-17 for the amounts (game-mechanics §2.2): at the counter, at maturity 0.2 and 0.6 and every hydration,
	# light, medium and hearty start at_peak inside 4 to 7 h, 7 to 10 h and 10 to 16 h. Every other place but
	# the fridge keeps light < medium < hearty. It takes over from the schedule answers' BT-17 test.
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
				for id: StringName in RATIOS:
					var tag: String = "%s at %s, maturity %.1f, %s" % [id, place, maturity, h]
					var f: PeakForecast = Forecast.peak_window(s, env,
						FeedAction.from_preset(RATIOS[id], &"white_bread", FeedPlanner.HYDRATION_PRESETS[h]))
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
