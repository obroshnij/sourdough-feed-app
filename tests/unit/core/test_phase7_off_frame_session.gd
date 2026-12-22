extends CoreCase
## Phase 7, QA-P6-57 (D-126), Session side: in the tree, the commit frame (preview_feed() then apply()) runs no
## forecast. The feed's 22 C reference and the preview's peak forecast run on worker threads (OffFrameWork) and
## come back on a later frame. The lid-on save waits for the reference (SAVE_WAIT_MAX_FRAMES), any earlier read or
## save takes it from the thread, a kill waits for the thread, and every value is the one the old eager code
## wrote. Also the debug [timing] lines for the save write and the background forecast. Owner: T1.

## A frame budget for anything here to come back (a crumb's reference is about 35 ms on the Mac, estimate).
const MAX_FRAMES: int = 120


## Collects printed lines (Logger callbacks may arrive from any thread).
class LineSpy extends Logger:
	var _mutex: Mutex = Mutex.new()
	var lines: PackedStringArray = PackedStringArray()

	func _log_message(message: String, _error: bool) -> void:
		_mutex.lock()
		lines.append(message.strip_edges())
		_mutex.unlock()

	func clear() -> void:
		_mutex.lock()
		lines.clear()
		_mutex.unlock()

	func with(fragment: String) -> PackedStringArray:
		_mutex.lock()
		var out: PackedStringArray = PackedStringArray()
		for l: String in lines:
			if l.contains(fragment):
				out.append(l)
		_mutex.unlock()
		return out


var _tree: SceneTree = null
var _spy: LineSpy = null


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	# The runner starts in SceneTree._initialize(), before the root enters the tree: one frame puts it there.
	if not _tree.root.is_inside_tree():
		await _tree.process_frame
	_spy = LineSpy.new()
	OS.add_logger(_spy)


func after_each() -> void:
	OS.remove_logger(_spy)
	_spy = null
	super()


static func _feed(kept: float, flours: Dictionary, water: float) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	for id: Variant in flours:
		a.flour_g[StringName(str(id))] = float(flours[id])
	a.water_g = water
	return a


static func _crumb() -> FeedAction:
	return _feed(50.0, {&"spelt": 100.0}, 0.0)


static func _normal() -> FeedAction:
	return _feed(50.0, {&"white_bread": 50.0}, 50.0)


## An adopted Session with the mature fixture in the jar (QA-P6-57's timing setup). `in_tree` puts it under the
## root, as the real app's autoload is. Timing lines on.
func _session(case_name: String, in_tree: bool, settings: SettingsStore = null,
		notes: NotifierBackend = null) -> GameSession:
	var dir: String = fresh_dir(case_name)
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(FakeClock.new(T0), SaveStore.new(dir),
		settings if settings != null else SettingsStore.new(dir + "/settings.cfg"), notes)
	if in_tree:
		_tree.root.add_child(s)
	s._log_timings = true
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	var m: StarterState = SimFixtures.mature()
	m.id = s._starter.id
	m.name = s._starter.name
	m.sim_time_unix = s._starter.sim_time_unix
	s._starter = m
	s._refresh()
	return s


func _close(s: GameSession) -> void:
	if s.is_inside_tree():
		s.get_parent().remove_child(s)
	s.free()


## The history value the saved file holds.
func _saved_ref(s: GameSession) -> int:
	var report: SaveLoadReport = SaveStore.new(s._store.base_dir).load_latest()
	if not check(report.ok, "the save loads"):
		return -2
	return int((report.payload["history"] as Dictionary).get("feed_ref_at_peak_s", -2))


func _wait_for(cond: Callable) -> int:
	var n: int = 0
	while not bool(cond.call()) and n < MAX_FRAMES:
		await _tree.process_frame
		n += 1
	return n


func test_the_commit_runs_no_forecast_and_the_save_holds_the_eager_values() -> void:
	if not require(&"p6d_core"):
		return
	for case: Array in [["crumb", _crumb()], ["1:1:1", _normal()]]:
		var label: String = case[0]
		var action: FeedAction = case[1]
		var s: GameSession = _session("commit_" + label, true)
		var state_before: StarterState = s.get_starter().copy()
		var eager_preview: PeakForecast = Forecast.peak_window(state_before, s._env, action)
		var p: FeedPreview = s.preview_feed(action.copy())
		check(s.apply(action).ok, label + ": the feed applies")
		var waiting: StarterState = s._history.feed_ref_pending()
		if not check(waiting != null, label + ": apply() ran no reference forecast, it waits on a thread"):
			_close(s)
			continue
		check(s._off_frame.busy(), label + ": the forecasts are on worker threads")
		check(s.has_pending_save(), label + ": the lid-on save waits")
		# The old code ran reference_at_peak_s() on the live post-feed state inside record_action().
		var eager_ref: int = Forecast.reference_at_peak_s(waiting.copy())
		check_eq(Forecast.reference_at_peak_s(s.get_starter().copy()), eager_ref,
			label + ": the waiting input is the live post-feed state")
		var frames: int = await _wait_for(func() -> bool: return not s.has_pending_save())
		check(frames <= GameSession.SAVE_WAIT_MAX_FRAMES, "%s: the save lands within %d frames (D-116), after %d"
			% [label, GameSession.SAVE_WAIT_MAX_FRAMES, frames])
		check(s._history.feed_ref_pending() == null, label + ": the thread's answer was taken back")
		check_eq(_saved_ref(s), eager_ref, label + ": the save holds the eager reference")
		check_eq(s._history.feed_ref_at_peak_s, eager_ref, label + ": so does the history")
		await _wait_for(func() -> bool: return p.forecast_inputs().is_empty())
		check(p.forecast_inputs().is_empty(), label + ": the preview was filled from its thread, unread")
		check_eq([p.forecast.has_window, p.forecast.at_peak_start_min_s, p.forecast.peak_min_s, p.forecast.peak_max_s],
			[eager_preview.has_window, eager_preview.at_peak_start_min_s, eager_preview.peak_min_s,
				eager_preview.peak_max_s], label + ": the preview forecast is the eager one")
		check_eq(p.window_key, ForecastWindow.for_forecast(eager_preview, state_before.sim_time_unix, T0, 0),
			label + ": and so are its words")
		check_eq(_spy.with("[timing] feed reference (worker thread, kept").size(), 1,
			label + ": one [timing] line for the reference, taken from the thread")
		check_eq(_spy.with("[timing] feed preview forecast (worker thread, kept").size(), 1,
			label + ": one for the preview")
		_spy.clear()
		_close(s)


func test_a_read_or_save_before_the_thread_is_done_waits_for_it() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _session("early_read", true)
	var p: FeedPreview = s.preview_feed(_crumb())
	check(s.apply(_crumb()).ok, "a crumb feed")
	var eager_ref: int = Forecast.reference_at_peak_s(s._history.feed_ref_pending().copy())
	check(not s.routine_note_due(), "the routine note reads the reference in the same frame")
	check(s._history.feed_ref_pending() == null, "it took the thread's answer")
	check_eq(int((s.build_payload()["history"] as Dictionary)["feed_ref_at_peak_s"]), eager_ref,
		"a payload built now holds the eager value")
	var _w: StringName = p.window_key
	check(p.forecast_inputs().is_empty(), "a preview read in the same frame waits for its thread")
	check_eq(_spy.with("[timing] feed reference (worker thread, kept").size(), 1, "the reference ran once")
	check_eq(_spy.with("[timing] feed preview forecast (worker thread, kept").size(), 1, "the preview ran once")
	check(s.flush_pending_save(), "the waiting save can be written at once")
	check_eq(_saved_ref(s), eager_ref, "and holds the eager value")
	_close(s)


func test_background_writes_the_waiting_save_with_the_value() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _session("background", true)
	check(s.apply(_crumb()).ok, "a crumb feed")
	var eager_ref: int = Forecast.reference_at_peak_s(s._history.feed_ref_pending().copy())
	s.on_background()
	check(not s.has_pending_save(), "backgrounding writes the waiting save")
	check(not s._off_frame.busy(), "and nothing runs on a thread any more")
	check_eq(_saved_ref(s), eager_ref, "the save holds the eager value")
	_close(s)


func test_a_kill_in_the_commit_frame_waits_for_the_thread() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _session("kill", true)
	var dir: String = s._store.base_dir
	var saves: int = int(s.build_payload()["meta"]["save_count"])
	var _p: FeedPreview = s.preview_feed(_crumb())
	check(s.apply(_crumb()).ok, "a crumb feed")
	check(s._off_frame.busy(), "its forecasts are running")
	_close(s)
	var report: SaveLoadReport = SaveStore.new(dir).load_latest()
	check(report.ok, "the old save is still there")
	check_eq(int((report.payload["meta"] as Dictionary)["save_count"]), saves,
		"a kill in the commit frame loses that feed, as before (D-121)")
	await _tree.process_frame
	check(true, "freed while its threads ran: no error (the run's errors fail this test)")


func test_outside_the_tree_nothing_runs_on_a_thread() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _session("headless", false)
	var p: FeedPreview = s.preview_feed(_normal())
	check(s.apply(_normal()).ok, "a feed")
	check(not s._off_frame.busy(), "no thread outside the tree (unit tests)")
	check(not s.has_pending_save(), "the save is written at once, as before")
	check_eq(_saved_ref(s), Forecast.reference_at_peak_s(s.get_starter().copy()),
		"the save ran the reference on the spot: the eager value")
	check(not p.forecast_inputs().is_empty(), "the preview waits for its first read")
	var _w: StringName = p.window_key
	check(p.forecast_inputs().is_empty(), "which runs it")
	_close(s)


## Task 2 (D-126): the save write and AC-20.9's background forecast print a [timing] line in debug builds, the
## way the catch-up does. Silent when timings are off (tests, release).
func test_the_save_and_background_forecast_print_timing_lines() -> void:
	if not require(&"p6d_core"):
		return
	var dir: String = fresh_dir("timing_lines")
	var settings := SettingsStore.new(dir + "/settings.cfg")
	var notes := NotifierBackend.new()
	var s: GameSession = _session("timing", false, settings, notes)
	_spy.clear()
	s.on_background()
	var save_lines: PackedStringArray = _spy.with("[timing] save write (OK, ")
	check_eq(save_lines.size(), 1, "one save, one line")
	if save_lines.size() == 1:
		var line_re := RegEx.create_from_string("^\\[timing\\] save write \\(OK, \\d+\\.\\d KB\\): \\d+\\.\\d ms$")
		check(line_re.search(save_lines[0]) != null, "the save line reads: " + save_lines[0])
	check_eq(_spy.with("[timing] notification forecast (background, not run: notifications off").size(), 1,
		"notifications off: the background line says why no forecast ran")
	s.on_resume()
	check(s.set_notifications_enabled(true), "notifications on (the stand-in grants permission)")
	_spy.clear()
	s.on_background()
	var bg: PackedStringArray = _spy.with("[timing] notification forecast (background, fires at ")
	check_eq(bg.size(), 1, "notifications on: the background forecast's time")
	if bg.size() == 1:
		check(RegEx.create_from_string(": \\d+\\.\\d ms$").search(bg[0]) != null, "with its time: " + bg[0])
	s._log_timings = false
	_spy.clear()
	s.on_resume()
	s.on_background()
	check_eq(_spy.with("[timing]").size(), 0, "silent with timings off")
	_close(s)
