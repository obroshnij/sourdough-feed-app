extends TestCase
## Phase 7, QA-P6-57 (D-126), pure sim side: the feed's 22 C reference (PlayerHistory.feed_ref_at_peak_s) and the
## preview's peak forecast (FeedPreview.forecast, window_key, routine_hint) wait for their first read, or for
## Session's worker thread, and every reader gets the value the old eager code wrote. Owner: T1.

const T0: int = 1795651200
const H: int = 3600
const SEED: int = 7


func _env(location: StringName) -> EnvironmentState:
	return EnvironmentState.at_location(location, T0)


static func _feed(kept: float, flours: Dictionary, water: float) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	for id: Variant in flours:
		a.flour_g[StringName(str(id))] = float(flours[id])
	a.water_g = water
	return a


## [label, feed]: the crumb from QA-P6-57, the usual range of ratios, every flour, a blend and a wet feed.
func _feeds() -> Array[Array]:
	return [
		["crumb spelt 50+100+0", _feed(50.0, {&"spelt": 100.0}, 0.0)],
		["crumb white 30+120+10", _feed(30.0, {&"white_bread": 120.0}, 10.0)],
		["1:1:1 white", _feed(50.0, {&"white_bread": 50.0}, 50.0)],
		["1:2:2 whole wheat", _feed(40.0, {&"whole_wheat": 80.0}, 80.0)],
		["1:5:5 rye", _feed(15.0, {&"rye": 75.0}, 75.0)],
		["1:10:10 white", _feed(10.0, {&"white_bread": 100.0}, 100.0)],
		["blend 50+25+25+50", _feed(50.0, {&"white_bread": 25.0, &"rye": 25.0}, 50.0)],
		["wet 1:1:2 spelt", _feed(40.0, {&"spelt": 40.0}, 80.0)],
	]


## The post-feed state the Session hands record_action(): the mature fixture, fed through Sim.apply_feed().
func _after(feed: FeedAction) -> StarterState:
	var s: StarterState = SimFixtures.mature()
	s.sim_time_unix = T0
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	Sim.apply_feed(s, feed, rng)
	return s


func _record(h: PlayerHistory, feed: FeedAction, after: StarterState) -> void:
	var before: StarterState = SimFixtures.mature()
	before.sim_time_unix = T0
	h.record_action(feed, before, StateDeriver.derive(before, _env(&"counter")), _env(&"counter"), after)


func test_the_reference_waits_for_its_first_read_and_matches_the_eager_run() -> void:
	if not require(&"p6d_core"):
		return
	var peaked: int = 0
	for row: Array in _feeds():
		var label: String = row[0]
		var feed: FeedAction = row[1]
		var after: StarterState = _after(feed)
		var eager: int = Forecast.reference_at_peak_s(after.copy())
		var h := PlayerHistory.new()
		_record(h, feed, after)
		check(h.feed_ref_pending() != null, label + ": record_action() runs no forecast, the input waits")
		check(h.feed_ref_pending() != after, label + ": it waits on a copy, not the live state")
		after.temp_c = 30.0
		after.food = 0.0
		check_eq(h.feed_ref_at_peak_s, eager, label + ": the first read gives the old eager value")
		check(h.feed_ref_pending() == null, label + ": and nothing waits after it")
		if eager > 0:
			peaked += 1
	check(peaked >= 4, "most feeds peak within 48 h, so the values compared are real (%d)" % peaked)
	var crumb := PlayerHistory.new()
	var dry: FeedAction = _feed(50.0, {&"spelt": 100.0}, 0.0)
	_record(crumb, dry, _after(dry))
	check_eq(crumb.feed_ref_at_peak_s, -1, "QA-P6-57's crumb never peaks: -1, as before")


func test_the_save_copy_and_reset_see_the_same_value() -> void:
	if not require(&"p6d_core"):
		return
	var feed: FeedAction = _feed(50.0, {&"white_bread": 50.0}, 50.0)
	var after: StarterState = _after(feed)
	var eager: int = Forecast.reference_at_peak_s(after)
	var h := PlayerHistory.new()
	_record(h, feed, after)
	var c: PlayerHistory = h.copy()
	check(c.feed_ref_pending() == h.feed_ref_pending(), "copy() carries the waiting input unrun")
	check(h.feed_ref_pending() != null, "copy() didn't run it on the original")
	check_eq(c.feed_ref_at_peak_s, eager, "the copy's read gives the eager value")
	check(h.feed_ref_pending() != null, "reading the copy leaves the original waiting")
	check_eq(int(h.to_dict()["feed_ref_at_peak_s"]), eager, "the save (to_dict) writes the eager value")
	check(h.feed_ref_pending() == null, "to_dict() ran it")
	check_eq(PlayerHistory.from_dict(h.to_dict()).feed_ref_at_peak_s, eager, "and a reload reads it back")
	var j := PlayerHistory.new()
	_record(j, feed, _after(feed))
	j.reset_for_new_starter()
	check(j.feed_ref_pending() == null and j.feed_ref_at_peak_s == -1, "a new starter drops a waiting reference")
	var k := PlayerHistory.new()
	_record(k, feed, _after(feed))
	k.feed_ref_at_peak_s = 1234
	check(k.feed_ref_pending() == null and k.feed_ref_at_peak_s == 1234, "a write drops a waiting reference")


func test_settle_keeps_only_the_waiting_input() -> void:
	if not require(&"p6d_core"):
		return
	var feed: FeedAction = _feed(40.0, {&"whole_wheat": 80.0}, 80.0)
	var h := PlayerHistory.new()
	_record(h, feed, _after(feed))
	var first: StarterState = h.feed_ref_pending()
	check(not h.settle_feed_ref(first.copy(), 99), "a look-alike state is not the waiting one")
	check(not h.settle_feed_ref(null, 99), "null is never settled")
	check(h.feed_ref_pending() == first, "still waiting")
	var second_feed: FeedAction = _feed(10.0, {&"white_bread": 100.0}, 100.0)
	var second_after: StarterState = _after(second_feed)
	_record(h, second_feed, second_after)
	check(not h.settle_feed_ref(first, 99), "a newer feed wins over the old run's answer")
	var second: StarterState = h.feed_ref_pending()
	var value: int = Forecast.reference_at_peak_s(second.copy())
	check(h.settle_feed_ref(second, value), "the waiting input takes its run's answer")
	check(h.feed_ref_pending() == null, "nothing waits after it")
	check_eq(h.feed_ref_at_peak_s, Forecast.reference_at_peak_s(second_after), "the settled value is the eager one")
	check(not h.settle_feed_ref(second, value), "a second settle is refused")


func test_an_adjust_and_other_actions_leave_the_reference_alone() -> void:
	if not require(&"p6d_core"):
		return
	var feed: FeedAction = _feed(50.0, {&"white_bread": 50.0}, 50.0)
	var after: StarterState = _after(feed)
	var h := PlayerHistory.new()
	_record(h, feed, after)
	var waiting: StarterState = h.feed_ref_pending()
	var adjust: FeedAction = _feed(50.0, {}, 10.0)
	var before: StarterState = SimFixtures.mature()
	h.record_action(adjust, before, StateDeriver.derive(before, _env(&"counter")), _env(&"counter"), before.copy())
	check(h.feed_ref_pending() == waiting, "an adjust (no flour) keeps the last feed's waiting reference")
	h.record_action(SmellAction.new(), before, StateDeriver.derive(before, _env(&"counter")), _env(&"counter"),
		before.copy())
	check(h.feed_ref_pending() == waiting, "a smell too")
	check_eq(h.feed_ref_at_peak_s, Forecast.reference_at_peak_s(after), "and the value is the feed's")


## The old FeedPlanner.preview() filled these eagerly from one peak_window(); the same inputs, before the feed.
func _eager(state: StarterState, env: EnvironmentState, history: PlayerHistory, feed: FeedAction,
		now_unix: int) -> Array:
	var f: PeakForecast = Forecast.peak_window(state, env, feed)
	return [_forecast_row(f), ForecastWindow.for_forecast(f, state.sim_time_unix, now_unix, 0),
		FeedPlanner.routine_hint(history, f, now_unix)]


func _forecast_row(f: PeakForecast) -> Array:
	return [f.has_window, f.at_peak_start_min_s, f.at_peak_start_max_s, f.peak_min_s, f.peak_max_s,
		f.peak_rise_min, f.peak_rise_max]


func test_the_preview_forecast_waits_and_matches_the_eager_one() -> void:
	if not require(&"p6d_core"):
		return
	var windows: int = 0
	for place: StringName in [&"counter", &"warm_spot", &"window_sill", &"fridge"]:
		for row: Array in _feeds():
			var label: String = "%s at %s" % [row[0], place]
			var feed: FeedAction = row[1]
			var state: StarterState = Demo.run_to_peak(SimFixtures.mature(), _env(&"counter"))
			var env: EnvironmentState = _env(place)
			var history := PlayerHistory.new()
			history.recent_feed_unix = [state.sim_time_unix - 70 * H, state.sim_time_unix - 46 * H,
				state.sim_time_unix - 22 * H]
			var now: int = state.sim_time_unix
			var eager: Array = _eager(state, env, history, feed, now)
			var p: FeedPreview = FeedPlanner.preview(state, env, history, feed, now, 0)
			if p.reason_key != &"":
				check(p.forecast_inputs().is_empty(), label + ": a refused feed has nothing waiting")
				continue
			check_eq(p.forecast_inputs().size(), 3, label + ": the forecast waits")
			# What apply() does next: the state, the history and the feed all change after the preview.
			Sim.apply_feed(state, feed, RandomNumberGenerator.new())
			history.recent_feed_unix.append(now)
			history.routine_hint_unix = now
			feed.water_g += 10.0
			env.temperature_c += 5.0
			check_eq([_forecast_row(p.forecast), p.window_key, p.routine_hint], eager,
				label + ": the first read gives the eager values")
			check(p.forecast_inputs().is_empty(), label + ": nothing waits after the read")
			if p.forecast.has_window:
				windows += 1
	check(windows >= 12, "most cases have a window, so the comparison is real (%d)" % windows)


func test_the_preview_settles_from_the_thread_without_a_second_run() -> void:
	if not require(&"p6d_core"):
		return
	var state: StarterState = Demo.run_to_peak(SimFixtures.mature(), _env(&"counter"))
	var feed: FeedAction = _feed(50.0, {&"white_bread": 50.0}, 50.0)
	var p: FeedPreview = FeedPlanner.preview(state, _env(&"counter"), PlayerHistory.new(), feed,
		state.sim_time_unix, 0)
	var inputs: Array = p.forecast_inputs()
	var sentinel := PeakForecast.new()
	sentinel.has_window = true
	sentinel.peak_min_s = 1.0
	sentinel.peak_max_s = 2.0
	check(not p.settle_forecast(StarterState.new(), sentinel), "another state is refused")
	var calls: Array[int] = [0]
	p.wait_with(func() -> void:
		calls[0] += 1
		p.settle_forecast(inputs[0], sentinel))
	check(p.forecast == sentinel, "the read waits on the hook, which settles it: no forecast runs here")
	check_eq(calls[0], 1, "the hook runs once")
	var _w: StringName = p.window_key
	check_eq(calls[0], 1, "and not again on later reads")
	check(not p.settle_forecast(inputs[0], PeakForecast.new()), "a settled preview takes no second answer")
	var q: FeedPreview = FeedPlanner.preview(state, _env(&"counter"), PlayerHistory.new(), feed,
		state.sim_time_unix, 0)
	var eager: Array = _eager(state, _env(&"counter"), PlayerHistory.new(), feed, state.sim_time_unix)
	q.wait_with(func() -> void: pass)
	check_eq([_forecast_row(q.forecast), q.window_key, q.routine_hint], eager,
		"a hook that settles nothing: the read runs the forecast itself")
	var r: FeedPreview = FeedPlanner.preview(state, _env(&"counter"), PlayerHistory.new(), feed,
		state.sim_time_unix, 0)
	r.window_key = &"WINDOW_SOON"
	check_eq(r.window_key, &"WINDOW_SOON", "a write still sticks (it settles the forecast first)")
	check(r.forecast_inputs().is_empty(), "and nothing waits")
