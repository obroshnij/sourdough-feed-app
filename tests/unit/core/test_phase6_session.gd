extends CoreCase
## Phase 6A on GameSession: the info line's readings reach the HUD through state_changed after a move, a feed,
## a discard and a new day (D-086), and feeding by the fixed amounts (D-087, D-090): the data file, the
## preview, Mix, the nearest tile, keep-all for a light jar and the routine note. Owner: T1.

const H: int = 3600
const DAY: int = 86400
const V1_FIXTURE: String = "res://tests/fixtures/saves/v1_slice.json"


func before_each() -> void:
	I18nLoader.load_all()


func _boot(case_name: String, clock: Clock) -> GameSession:
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(fresh_dir(case_name)), SettingsStore.new(fresh_dir(case_name + "_cfg") + "/s.cfg"))
	s.boot()
	return s


func _adopted(case_name: String, clock: FakeClock) -> GameSession:
	var s: GameSession = _boot(case_name, clock)
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	return s


## A session booted from `s`'s payload after `edits` changed it ({"section": {"field": value}}).
func _from_payload(s: GameSession, case_name: String, clock: FakeClock, edits: Dictionary) -> GameSession:
	var payload: Dictionary = s.build_payload()
	for section: String in edits:
		var part: Dictionary = payload[section]
		var fields: Dictionary = edits[section]
		for k: String in fields:
			part[k] = fields[k]
	var fixture: String = fresh_dir(case_name + "_fixture") + "/fixture.json"
	write_text(fixture, JSON.stringify(payload))
	var m := GameSession.new()
	m.setup(clock, SaveStore.new(fresh_dir(case_name)))
	m.boot_from_fixture(fixture)
	return m


## Every snapshot state_changed sends, in order.
func _listen(s: GameSession) -> Array[StarterSnapshot]:
	var got: Array[StarterSnapshot] = []
	s.state_changed.connect(func(snap: StarterSnapshot, _v: VisualParams) -> void: got.append(snap))
	return got


# ------------------------------------------------------------------ the info line (D-086)
func test_readings_follow_a_move_and_a_feed() -> void:
	if not require(&"p6a_readings"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = _adopted("readings", clock)
	var snap: StarterSnapshot = s.get_snapshot()
	check_eq([snap.location, snap.temperature_c], [&"counter", 22.0], "the counter at 22 °C")
	check_eq(snap.mass_g, s.get_starter().mass_g, "the starter's own weight")
	check_eq([snap.age_days, snap.day_number], [0, 1], "adoption day: age 0, Day 1")
	var got: Array[StarterSnapshot] = _listen(s)
	check(s.apply(SetEnvironmentAction.to_location(&"fridge")).ok, "to the fridge")
	check_eq([got.back().location, got.back().temperature_c], [&"fridge", 4.0], "the fridge reads 4 at once")
	check(s.apply(SetEnvironmentAction.to_location(&"proofing_box", 28.0)).ok, "to the proofing box at 28")
	check_eq([got.back().location, got.back().temperature_c], [&"proofing_box", 28.0], "the player's setting")
	check(s.apply(SetEnvironmentAction.to_location(&"proofing_box", 25.0)).ok, "the dial turned to 25")
	check_eq(got.back().temperature_c, 25.0, "the new setting")
	check(s.apply(SetEnvironmentAction.to_location(&"counter")).ok, "back to the counter")
	var n: int = got.size()
	var r: ActionResult = s.apply(s.preview_amount(&"medium", &"white_bread").action)
	check(r.ok, "a medium feed")
	check_eq(got.size(), n + 1, "one state_changed for the feed")
	check_eq(got.back().mass_g, 150.0, "30 + 60 + 60 g")
	check_eq(got.back().mass_g, s.get_starter().mass_g, "the snapshot carries the starter's weight")
	s.free()


func test_a_new_day_reaches_the_hud_through_tick() -> void:
	if not require(&"p6a_readings"):
		return
	# UTC+2. Adopted at local 23:57:30; local midnight is T0 - 2 h.
	var offset: int = 2 * H
	var midnight: int = T0 - offset
	var clock := FakeClock.new(midnight - 150, offset)
	var s: GameSession = _adopted("new_day", clock)
	var born: int = s.get_starter().born_unix
	check_eq(born, midnight - 150, "born at adoption")
	var got: Array[StarterSnapshot] = _listen(s)
	var days: Array[int] = []
	for i: int in 4:
		clock.advance(60)
		s.tick()
		days.append(got.back().day_number)
	check_eq(got.size(), 4, "one state_changed per 60 s tick, idle or not")
	check_eq(days, [1, 1, 2, 2] as Array[int], "Day 2 from the first tick after local midnight")
	check_eq(got.back().age_days, 0, "still under a day old")
	# The device's offset follows the player (D-090's local days); the age never does.
	clock.set_offset(-5 * H)
	clock.advance(60)
	s.tick()
	check_eq([got.back().day_number, got.back().age_days], [1, 0], "UTC-5: the same instant is the first local day")
	clock.set_offset(offset)
	# A day after adoption, on the sim clock.
	clock.advance(born + DAY - clock.now_unix() + 60)
	s.tick()
	check_eq([got.back().age_days, got.back().day_number], [1, 2], "24 h later: age 1, still Day 2")
	s.free()


func test_a_discard_to_the_empty_jar_and_a_new_start() -> void:
	if not require(&"p6a_readings"):
		return
	var clock := FakeClock.new(T0)
	var fed: GameSession = _adopted("discard", clock)
	check(fed.apply(SetEnvironmentAction.to_location(&"warm_spot")).ok, "to the warm spot")
	clock.advance(3 * DAY)
	var s: GameSession = _from_payload(fed, "discard_moldy", clock, {"starter": {"moldy": true}})
	var got: Array[StarterSnapshot] = _listen(s)
	check(s.apply(DiscardStarterAction.to_empty_jar()).ok, "Discard")
	var empty: StarterSnapshot = got.back()
	check(empty.empty_jar, "the empty jar")
	check_eq([empty.location, empty.temperature_c], [&"warm_spot", 26.0], "the place keeps its temperature")
	check_eq([empty.mass_g, empty.age_days, empty.day_number], [0.0, 0, 0], "no weight, age or day")
	check(s.apply(StartAgainAction.new("Juniper")).ok, "Start again")
	var again: StarterSnapshot = got.back()
	check_eq([again.age_days, again.day_number], [0, 1], "the new starter starts at Day 1")
	check_eq(again.mass_g, s.get_starter().mass_g, "and has its own weight")
	fed.free()
	s.free()


func test_the_tour_starter_is_always_day_one() -> void:
	if not require(&"p6a_readings"):
		return
	# The demo starts at 23:00 and runs about 400 sim minutes, past midnight.
	var clock := FakeClock.new(T0 - H)
	var s: GameSession = _boot("tour", clock)
	check(s.begin_demo(), "the demo starts")
	check_eq([s.get_snapshot().age_days, s.get_snapshot().day_number], [0, 1], "B1: Day 1")
	var res: CatchUpResult = s.play_demo()
	var last: TimeLapseKeyframe = res.keyframes.back()
	check(LocalDay.day_index(last.at_unix, 0) > LocalDay.day_index(T0 - H, 0), "the demo crossed midnight")
	check_eq([s.get_snapshot().age_days, s.get_snapshot().day_number], [0, 1], "B6: still Day 1")
	check(s.apply(AdoptStarterAction.new("Bramble", &"tour")).ok, "adopted")
	check_eq(s.get_snapshot().day_number, 1, "the adopted starter's Day 1")
	s.free()


func test_the_trend_flips_to_steady_on_a_tick_after_the_fridge() -> void:
	if not require(&"p6a_readings"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = _adopted("trend", clock)
	check_eq(s.get_snapshot().temperature_trend, &"steady", "settled at the counter")
	var got: Array[StarterSnapshot] = _listen(s)
	check(s.apply(SetEnvironmentAction.to_location(&"fridge")).ok, "into the fridge")
	check_eq(got.back().temperature_trend, &"cooling", "cooling down at once")
	s.on_background()
	clock.advance(12 * H)
	s.on_resume()
	check_eq(s.get_snapshot().temperature_trend, &"steady", "12 h later it is at 4 °C")
	check(s.apply(SetEnvironmentAction.to_location(&"counter")).ok, "out to the counter")
	check_eq(got.back().temperature_trend, &"warming", "warming up at once")
	var moved: int = clock.now_unix()
	var flipped_after_s: int = -1
	for i: int in 6 * 60:
		clock.advance(60)
		s.tick()
		if got.back().temperature_trend == &"steady":
			flipped_after_s = clock.now_unix() - moved
			break
		check_eq(got.back().temperature_trend, &"warming", "warming until it flips")
	check_between(float(flipped_after_s), 2.5 * H, 4.0 * H, "steady about 3.3 h later, on a plain tick")
	check_eq(got.back().temperature_trend, s.get_snapshot().temperature_trend, "the HUD got the flip")
	s.free()


func test_day_n_is_the_real_age_after_a_capped_catch_up() -> void:
	if not require(&"p6a_readings"):
		return
	# The director's question: the catch-up steps at most 14 days, then moves sim_time_unix to grid(now)
	# (CatchUp.run_with_rules), so Day N counts calendar days, not simulated ones. UTC+2: adopted at local 02:00
	# on day 0, back 30 d 23 h later at local 01:00 on day 31, so Day 32 and age 30. The four ways back: a
	# launch and a resume, each on the main thread and on a worker thread.
	var offset: int = 2 * H
	var back: int = T0 + 30 * DAY + 23 * H
	for way: String in ["boot", "boot_async", "on_resume", "resume_async"]:
		var dir: String = fresh_dir("absent_" + way)
		var clock := FakeClock.new(T0, offset)
		var first := GameSession.new()
		first.setup(clock, SaveStore.new(dir))
		first.boot()
		check(first.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, way + ": adopt")
		var born: int = first.get_starter().born_unix
		first.on_background()
		clock.advance(back - clock.now_unix())
		var s: GameSession = first
		if way.begins_with("boot"):
			first.free()
			s = GameSession.new()
			s.setup(clock, SaveStore.new(dir))
		var got: Array[StarterSnapshot] = _listen(s)
		match way:
			"boot":
				s.boot()
			"boot_async":
				s.boot_async()
			"on_resume":
				s.on_resume()
			"resume_async":
				s.resume_async()
		if way.ends_with("_async"):
			check(s.is_catching_up(), way + ": the 30 days run on a worker thread")
			s.wait_for_catch_up()
		var res: CatchUpResult = s.get_last_catch_up()
		check(res.capped and res.steps == SimConstants.CATCH_UP_CAP_STEPS, way + ": the catch-up stopped at 14 days")
		check_eq(s.get_starter().sim_time_unix, Sim.grid(back), way + ": but the sim clock is now")
		var snap: StarterSnapshot = s.get_snapshot()
		check_eq([snap.day_number, snap.age_days], [32, 30], way + ": Day 32, age 30, the real calendar")
		check_eq(snap.day_number, LocalDay.day_index(back, offset) - LocalDay.day_index(born, offset) + 1,
			way + ": the mechanics §1 formula")
		check(not got.is_empty() and got.back().day_number == 32, way + ": and the HUD got it")
		s.free()


# ------------------------------------------------------------------ feeding by amounts (D-087, D-090)
func test_the_shipped_amounts_file_equals_builtin() -> void:
	if not require(&"p6a_amounts"):
		return
	var file: FeedAmounts = GameSession.read_feed_amounts(GameSession.FEED_AMOUNTS_PATH)
	check(file != null, "data/feed_amounts.json parses and validates")
	if file == null:
		return
	check_eq(JSON.stringify(file.to_dict()), JSON.stringify(FeedAmounts.builtin().to_dict()),
		"the file and builtin() agree field by field")
	var s: GameSession = _boot("amounts_file", FakeClock.new(T0))
	check_eq(JSON.stringify(s.get_feed_amounts().to_dict()), JSON.stringify(file.to_dict()), "Session reads it")
	s.free()


func test_bad_amounts_files_read_as_null() -> void:
	if not require(&"p6a_amounts"):
		return
	var dir: String = fresh_dir("amounts_bad")
	check(GameSession.read_feed_amounts(dir + "/missing.json") == null, "a missing file")
	var cases: Dictionary[String, String] = {
		"not json": "light 50 50 50",
		"a list": "[1, 2, 3]",
		"a valid shape with a bad amount": JSON.stringify({"version": 1, "default": "a", "tour": "a",
			"amounts": [{"id": "a", "kept_g": 100, "flour_g": 100, "water_g": 100}]}),
	}
	for why: String in cases:
		var path: String = "%s/%s.json" % [dir, why.validate_filename()]
		write_text(path, cases[why])
		check(GameSession.read_feed_amounts(path) == null, why)


func test_preview_amount_and_mix() -> void:
	if not require(&"p6a_amounts"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = _adopted("amount_mix", clock)
	var table: FeedAmounts = s.get_feed_amounts()
	check_eq(s.amount_for(s.last_feed_action()), &"light", "the first feed ever opens on light")
	for id: StringName in table.ids():
		for h: StringName in FeedPlanner.HYDRATION_IDS:
			var pct: float = FeedPlanner.HYDRATION_PRESETS[h]
			var p: FeedPreview = s.preview_amount(id, &"whole_wheat", &"pour_off", pct)
			var want: FeedAction = table.action(id, &"whole_wheat", pct)
			check_eq(p.amount_id, id, "%s %s: the amount" % [id, h])
			check_eq(p.action.to_dict(), want.to_dict(), "%s %s: the table's grams" % [id, h])
			check_eq([p.kept_g, p.flour_g, p.water_g], [roundi(want.kept_g), roundi(want.flour_total_g()),
				roundi(want.water_g)], "%s %s: whole grams" % [id, h])
			check_eq(p.discard_g, roundi(s.get_starter().mass_g - want.kept_g), "%s %s: discard" % [id, h])
			check_eq(p.reason_key, &"", "%s %s: Mix would accept it" % [id, h])
			check(p.window_key.begins_with("WINDOW_"), "%s %s: forecast words" % [id, h])
			check_eq(p.window_key, s.preview_feed(want).window_key, "%s %s: the same forecast" % [id, h])
	check_eq(s.preview_amount(&"nope", &"white_bread").amount_id, table.default_id, "an unknown id: the default")
	check_eq(s.preview_amount(&"light", &"white_bread", &"stir_in").action.hooch_choice, &"stir_in", "hooch")
	var mix: FeedPreview = s.preview_amount(&"medium", &"rye", &"pour_off", 125.0)
	var r: ActionResult = s.apply(mix.action)
	check(r.ok, "Mix applies the preview's action")
	check_eq(s.get_starter().mass_g, mix.action.mass_after_g(), "the starter weighs what was mixed")
	check_eq(s.last_feed_action().to_dict(), mix.action.to_dict(), "feed like last time is that feed")
	check_eq(s.amount_for(s.last_feed_action()), &"medium", "the sheet opens on medium next time")
	check(s.apply(SetEnvironmentAction.to_location(&"fridge")).ok, "to the fridge")
	var cold: FeedPreview = s.preview_amount(&"light", &"white_bread")
	check_eq([cold.fit_key, cold.window_key], [&"FEED_FIT_FRIDGE", &""], "the fridge: its note, no forecast")
	s.free()


func test_a_light_jar_keeps_all_of_it() -> void:
	if not require(&"p6a_amounts"):
		return
	var clock := FakeClock.new(T0)
	var fed: GameSession = _adopted("light_jar", clock)
	var s: GameSession = _from_payload(fed, "light_jar_32", clock, {"starter": {"mass_g": 32.0}})
	var p: FeedPreview = s.preview_amount(&"light", &"white_bread")
	check_eq([p.kept_g, p.discard_g, p.flour_g, p.water_g], [32, 0, 50, 50], "keeps all 32 g, discards nothing")
	check_eq(p.reason_key, &"", "and Mix accepts it")
	check(s.apply(p.action).ok, "fed")
	check_eq(s.get_starter().mass_g, 132.0, "132 g in the jar")
	check_eq(s.get_snapshot().mass_g, 132.0, "the info line says so")
	fed.free()
	s.free()


func test_an_old_save_opens_on_its_tile() -> void:
	if not require(&"p6a_amounts"):
		return
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(fresh_dir("v1_amount")))
	s.boot_from_fixture(V1_FIXTURE)
	var last: FeedAction = s.last_feed_action()
	check_eq(last.ratio_text(), "1:2:2", "v1_slice's last feed was 1:2:2 whole wheat")
	check_eq(s.amount_for(last), &"medium", "it opens on medium")
	check_eq(s.get_history().routine_hint_unix, 0, "the routine note field loads")
	s.free()


## Feeds `id` every 21 h at the counter, three times, so the next feed meets the old once-a-day condition.
func _once_a_day(case_name: String, clock: FakeClock, id: StringName) -> GameSession:
	var s: GameSession = _adopted(case_name, clock)
	for i: int in 3:
		check(s.apply(s.preview_amount(id, &"white_bread").action).ok, "feed %d" % (i + 1))
		s.on_background()
		clock.advance(21 * H)
		s.on_resume()
	return s


func test_the_routine_note_never_suggests_hearty_to_a_hearty_feed() -> void:
	if not require(&"p6a_amounts"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = _once_a_day("routine", clock, &"light")
	var light: FeedPreview = s.preview_amount(&"light", &"white_bread")
	check(light.routine_hint, "light after three feeds 21 h apart: the routine note shows")
	check(s.preview_feed(s.last_feed_action()).routine_hint, "and on last time's exact feed")
	check(not s.preview_amount(&"hearty", &"white_bread").routine_hint, "never on hearty (D-090)")
	var hearty_feed: FeedAction = s.preview_amount(&"hearty", &"white_bread").action
	check(not s.preview_feed(hearty_feed).routine_hint, "nor on hearty's exact feed")
	check(s.apply(hearty_feed).ok, "a hearty feed")
	check_eq(s.get_history().routine_hint_unix, 0, "a hearty feed never notes the routine note as shown")
	s.free()
	var t: GameSession = _once_a_day("routine_light", clock, &"light")
	clock.advance(60)
	check(t.preview_amount(&"light", &"white_bread").routine_hint, "the conditions hold again")
	check(t.apply(t.preview_amount(&"light", &"white_bread").action).ok, "a light feed")
	check_eq(t.get_history().routine_hint_unix, clock.now_unix(), "noted, so it waits a week")
	t.free()
