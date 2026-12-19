extends SliceCase
## Phase 4, AC-13.5 (with EC-26), AC-13.6, AC-13.7 (the save part) and AC-13.8, through the real Session:
## Demo, Session.adopt_starter, AdoptStarterAction, and T1's B1 preset `demo_start`.
## Phase 6A (AC-40.2, D-087): B7's feed is the amount sheet's tour tile, get_feed_amounts().action(tour_id,
## white_bread) at 100%, which is `light`, 50/50/50 g, the same grams as the old 1:1:1.

const OFF_GRID_S: int = 37


func test_ac_13_5_the_demo_never_touches_the_clock_or_the_save() -> void:
	if not require(&"p3_contracts"):
		return
	var h: SliceHarness = phone("ac13_5", T0 + OFF_GRID_S)
	var s: GameSession = h.launch()
	if not check(s.is_first_run(), "a first launch has no name yet"):
		return
	var saved: PackedByteArray = h.bytes_of(SaveStore.FILE_MAIN)
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var b1: StarterState = _b1()
	Demo.run(b1, env, 400)
	var peak: StarterState = Demo.run_to_peak(b1, env)
	check_eq(s.now_unix(), h.clock.now_unix(), "the demo never moves the session clock")
	check_eq(s.get_debug_time_scale(), 1.0, "no time scale")
	check(not s.is_time_traveling(), "no time travel")
	check(h.bytes_of(SaveStore.FILE_MAIN) == saved, "the save on disk is byte-identical after the demo")
	# Killed before the name: two days later onboarding starts over, and the adopted starter is fresh.
	h.kill()
	h.clock.set_now(T0 + OFF_GRID_S + 2 * DAY)
	s = h.launch()
	check(s.is_first_run(), "still no name after the relaunch, so onboarding starts again")
	# EC-26 (QA finding, fixed in T1's p4_contracts): an unnamed starter's days leave nothing behind.
	check(not s.get_return_summary().show, "no return flow for a starter with no name")
	check_eq(s.get_journal().size(), 0, "no journal lines from the unnamed days")
	s.adopt_starter(peak, SliceHarness.STARTER_NAME)
	check_eq(s.get_pending_events().size(), 0, "adoption starts with no pending events")
	check_eq(s.get_journal().size(), 0, "and an empty journal")
	var st: StarterState = h.disk_starter()
	check_eq(st.sim_time_unix, Sim.grid(h.clock.now_unix()), "adopted at grid(now), not 2 days back")
	check_eq(StateDeriver.derive(st, s.get_environment()).rise_phase, &"at_peak", "fresh at its peak")
	check_eq(st.name, SliceHarness.STARTER_NAME, "named")


func test_ac_13_6_adopting_the_demo_saves_at_grid_now_with_no_time_travel() -> void:
	if not require(&"p3_contracts"):
		return
	var h: SliceHarness = phone("ac13_6", T0 + OFF_GRID_S)
	var s: GameSession = h.launch()
	var peak: StarterState = Demo.run_to_peak(_b1(), EnvironmentState.at_location(&"counter"))
	var saves_before: int = int(h.disk_meta().get("save_count", 0))
	s.adopt_starter(peak, " %s " % SliceHarness.STARTER_NAME)
	var st: StarterState = h.disk_starter()
	var meta: Dictionary = h.disk_meta()
	check_eq(int(meta.get("save_count", 0)), saves_before + 1, "naming writes one save")
	check_eq(st.sim_time_unix, Sim.grid(T0 + OFF_GRID_S), "sim_time_unix = grid(now)")
	check_eq(st.name, SliceHarness.STARTER_NAME, "the name is trimmed")
	check_close(st.maturity, 0.2, 0.0, 1e-9, "maturity 0.2")
	check_eq(s.get_environment().location, &"counter", "at the counter")
	check_eq(StateDeriver.derive(st, s.get_environment()).rise_phase, &"at_peak", "at its peak")
	check(not s.is_time_traveling(), "no time travel")
	check(not s.is_first_run(), "named")
	var reanchors: int = int(meta.get("clock_reanchors", 0))
	s = h.reopen_at(T0 + OFF_GRID_S + MIN)
	check_eq(s.get_last_catch_up().steps, 1, "a relaunch 60 s later catches up exactly 1 step")
	check_eq(int(h.disk_meta().get("clock_reanchors", 0)), reanchors, "and never re-anchors")


func test_ac_13_7_and_13_8_each_path_writes_one_day_one_entry() -> void:
	if not require(&"p3_contracts"):
		return
	for path: StringName in [&"tour", &"skip"]:
		var h: SliceHarness = phone("ac13_8_" + String(path))
		var s: GameSession = h.launch()
		if path == &"tour":
			s.adopt_starter(Demo.run_to_peak(_b1(), EnvironmentState.at_location(&"counter")), SliceHarness.STARTER_NAME)
		else:
			check(h.apply(AdoptStarterAction.new(SliceHarness.STARTER_NAME, &"skip")).ok, "skip adopts")
		h.play(MIN)
		var first: ActionResult = h.apply(_b7_feed(s, String(path)))
		check(first.ok, "%s: the B7 feed applies" % path)
		check_eq(String(first.journal_entry.data.get("timing", "")), "on_time",
			"%s: the B7 feed lands at the peak (game-mechanics §8.1)" % path)
		h.play(HOUR)
		h.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
		var day_one: Array[JournalEntry] = []
		for e: JournalEntry in h.journal_of(&"milestone"):
			if String(e.data.get("milestone", "")) == "day_one":
				day_one.append(e)
		if check_eq(day_one.size(), 1, "%s: exactly one day-one entry after two feeds" % path):
			var want: String = "JOURNAL_DAY_ONE_BODY" if path == &"tour" else "JOURNAL_DAY_ONE_SKIP_BODY"
			check_eq(String(day_one[0].data.get("body_key", "")), want, "%s: its body" % path)
			check_eq(String(day_one[0].args.get("name", "")), SliceHarness.STARTER_NAME, "%s: with the name" % path)


## AC-13.10, the Session half (T3 owns Onboarding.resume_if_needed, which reads exactly these facts): after B4 the
## named starter is saved at once, so a kill at any later beat relaunches to it: never a first run, never a
## second starter, never a lost name. Before the B7 feed the save still says "tour, no real feed", and the
## starter reads `at_peak` only until its peak ends; one minute later it doesn't, so normal play starts. The B7
## feed closes the tour for good (one Day one page, and the path is cleared).
func test_ac_13_10_a_kill_after_naming_resumes_b7_only_while_at_peak() -> void:
	if not require(&"p3_contracts"):
		return
	var start: int = T0 + OFF_GRID_S
	# How long the adopted starter stays at_peak with nothing done (pure sim, from the saved state).
	var probe: SliceHarness = phone("ac13_10_probe", start)
	probe.launch()
	probe.session.begin_demo()
	probe.session.play_demo()
	probe.session.adopt_starter(null, SliceHarness.STARTER_NAME)
	var s0: StarterState = probe.disk_starter()
	var env: EnvironmentState = probe.session.get_environment()
	var peak_min: int = 0
	while StateDeriver.derive(s0, env).state == &"at_peak" and peak_min < 24 * 60:
		Sim.step(s0, env)
		peak_min += 1
	if not check_between(float(peak_min), 30.0, 12.0 * 60.0, "the adopted starter stays at_peak a while (min)"):
		return
	# One phone per relaunch time: just after naming, the last at_peak minute, the first minute after it.
	var adopted_grid: int = Sim.grid(start)
	for case: Array in [["just after", adopted_grid + 2 * MIN, true],
			["last peak minute", adopted_grid + (peak_min - 1) * MIN, true],
			["peak over", adopted_grid + peak_min * MIN, false]]:
		var label: String = case[0]
		var h: SliceHarness = phone("ac13_10_" + label.replace(" ", "_"), start)
		var s: GameSession = h.launch()
		s.begin_demo()
		s.play_demo()
		s.adopt_starter(null, SliceHarness.STARTER_NAME)
		var id: String = s.get_starter().id
		h.kill()
		h.clock.set_now(case[1])
		s = h.launch()
		var hist: PlayerHistory = s.get_history()
		check(not s.is_first_run() and not s.is_in_demo(), "%s: not a first run, no demo" % label)
		check_eq(s.get_starter().id, id, "%s: the same starter" % label)
		check_eq(s.get_starter().name, SliceHarness.STARTER_NAME, "%s: the name kept" % label)
		check_eq(s.get_memorials().size(), 0, "%s: no memorial, so no second starter" % label)
		check(s.get_journal().all(func(e: JournalEntry) -> bool: return e.starter_id == id),
			"%s: every journal line is this starter's" % label)
		check_eq(hist.onboarding_path, &"tour", "%s: the save still says tour" % label)
		check_eq(hist.real_feeds, 0, "%s: no real feed yet" % label)
		var at_peak: bool = s.get_snapshot().state == &"at_peak"
		check_eq(at_peak, bool(case[2]), "%s: at_peak, so B7 resumes (else normal play)" % label)
		if label != "just after":
			continue
		# B7's feed, then a kill and a relaunch: the tour is over and stays over.
		check(h.apply(_b7_feed(s, label)).ok, "B7 feed")
		check(await h.settle_save(), "B7 feed: its save lands within 5 frames (D-116)")
		h.kill()
		h.clock.advance(MIN)
		s = h.launch()
		check_eq(s.get_history().onboarding_path, &"", "after the B7 feed the path is cleared")
		check_eq(s.get_history().real_feeds, 1, "one real feed")
		var day_one: int = 0
		for e: JournalEntry in h.journal_of(&"milestone"):
			if String(e.data.get("milestone", "")) == "day_one":
				day_one += 1
		check_eq(day_one, 1, "one Day one page, kept through the kill")
	# The skip path never resumes the tour: the save says skip, and T3's resume reads only the tour.
	var k: SliceHarness = phone("ac13_10_skip", start)
	k.launch()
	check(k.apply(AdoptStarterAction.new(SliceHarness.STARTER_NAME, &"skip")).ok, "skip adopts")
	k.kill()
	k.clock.advance(2 * MIN)
	var ks: GameSession = k.launch()
	check(not ks.is_first_run(), "skip: named after the kill")
	check_eq(ks.get_history().onboarding_path, &"skip", "skip: the save says skip, so no B7 coach")


## AC-40.2: the B7 feed. Before 6A's amounts (no p6a_amounts milestone), the old 1:1:1.
func _b7_feed(s: GameSession, tag: String) -> FeedAction:
	if not s.has_method(&"get_feed_amounts"):
		return FeedAction.from_ratio(1.0, 1.0, &"white_bread")
	# Through call() and get(), so this file still parses on a tree without T1's FeedAmounts.
	var table: Object = s.call(&"get_feed_amounts")
	var tour: StringName = StringName(str(table.get(&"tour_id")))
	check_eq(tour, &"light", "%s: the tour tile is light (D-090)" % tag)
	var a: FeedAction = table.call(&"action", tour, &"white_bread") as FeedAction
	check(a.kept_g == 50.0 and a.flour_total_g() == 50.0 and a.water_g == 50.0, "%s: B7 is 50/50/50 g" % tag)
	check_eq(StringName(str(s.call(&"amount_for", a))), &"light", "%s: the sheet reopens on light" % tag)
	return a


func _b1() -> StarterState:
	# T1's B1 preset (p4_contracts): just mixed, young, at the counter.
	return StarterPresets.make(&"demo_start", SliceHarness.T0)
