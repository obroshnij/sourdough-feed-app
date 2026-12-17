extends SliceCase
## Phase 6C, QA's core half of AC-42.3 and AC-42.14 (architecture §16.5 and §16.7: HF-05, HF-06, HF-06b),
## through the real Session on a FakeClock with no UI. The test holds the draft the way T3's HandFeedFlow does,
## in memory only, and asks FeedDraft.survives_resume() about each resume's span. The span runs grid to grid
## (QA-P6-30): on_background() steps the sim to the grid point at or before now, and the resume's catch-up ends
## on the grid point at or before the return. So an absence of 9:00 or less always keeps the feed and 10:00 or
## more always drops it, whatever second the app went away. The UI half (the toast, the lid's `snap`, the props)
## is T2's and T3's, and QA's flow tests once they land. Gated on T1's `p6c_core` milestone: on the contract
## stubs, survives_resume() keeps every feed.

const FLOUR: StringName = &"white_bread"


func _ready_for_6c() -> bool:
	return ready_for_integration() and require(&"p6c_contracts") and require(&"p6c_core")


## A launched MATURE phone at T0 (a grid point) with a hand feed begun and moved to Flour with some grams in.
func _feeding_phone(label: String) -> Array:
	var h: SliceHarness = mature_phone(label)
	var draft: FeedDraft = h.session.begin_hand_feed(FLOUR)
	if not check(draft != null and not draft.is_refused(), "%s: a mature starter can start a hand feed (%s)" % [
			label, "null" if draft == null else String(draft.reason_key)]):
		return [h, null]
	draft.step = FeedDraft.STEP_DISCARD
	draft.set_kept(30.0)
	draft.step = FeedDraft.STEP_FLOUR
	draft.add_flour(40.0)
	return [h, draft]


func _grams(d: FeedDraft) -> String:
	return "%s jar %.3f kept %.3f flour %.3f water %.3f" % [d.step, d.jar_g, d.kept_g, d.flour_g, d.water_g]


## HF-06, HF-06b and QA-P6-30's edges: background `bg_s` seconds past a grid point, away `away_s`, back.
func test_hf_06_the_ten_minutes_run_grid_to_grid() -> void:
	if not _ready_for_6c():
		return
	var cases: Array[Dictionary] = [
		{"name": "9:00 from grid+59 (HF-06)", "bg": 59, "away": 540, "span": 540, "keep": true},
		{"name": "9:59 from grid+0", "bg": 0, "away": 599, "span": 540, "keep": true},
		{"name": "10:00 from grid+0 (HF-06b)", "bg": 0, "away": 600, "span": 600, "keep": false},
		{"name": "9:01 from grid+59", "bg": 59, "away": 541, "span": 600, "keep": false},
		{"name": "3 h from grid+30 (the app's worker-thread resume)", "bg": 30, "away": 3 * HOUR, "span": 3 * HOUR, "keep": false},
	]
	for i: int in cases.size():
		var c: Dictionary = cases[i]
		var made: Array = _feeding_phone("hf06_%d" % i)
		var h: SliceHarness = made[0]
		var draft: FeedDraft = made[1]
		if draft == null:
			return
		var before: String = _grams(draft)
		h.clock.advance(c["bg"])
		h.session.on_background()
		h.clock.advance(c["away"])
		var summary: CatchUpResult = h.session.on_resume()
		var span: int = summary.to_unix - summary.from_unix
		check_eq(span, c["span"], "%s: the span (from %d, to %d)" % [c["name"], summary.from_unix - T0, summary.to_unix - T0])
		check(not summary.reanchored, "%s: not a reanchor" % c["name"])
		check(h.session.get_last_catch_up() == summary, "%s: get_last_catch_up() is the resume's summary" % c["name"])
		check_eq(FeedDraft.survives_resume(summary), c["keep"], "%s: survives_resume()" % c["name"])
		check_eq(h.session.get_starter().sim_time_unix, summary.to_unix, "%s: the starter caught up to the span's end" % c["name"])
		check_eq(_grams(draft), before, "%s: the resume never touches the draft" % c["name"])


## HF-06b's clock cases: a clock set back under 6 h holds (an empty span, the feed stays); set back more is a
## reanchor, and the time away is unknown, so the feed drops.
func test_hf_06b_a_hold_keeps_the_feed_and_a_reanchor_drops_it() -> void:
	if not _ready_for_6c():
		return
	for back_s: int in [HOUR, TimePolicy.CLOCK_REANCHOR_GAP_S + HOUR]:
		var made: Array = _feeding_phone("hf06b_back_%d" % back_s)
		var h: SliceHarness = made[0]
		var draft: FeedDraft = made[1]
		if draft == null:
			return
		h.clock.advance(5 * MIN)
		h.session.on_background()
		h.clock.set_now(h.clock.now_unix() - back_s)
		var summary: CatchUpResult = h.session.on_resume()
		var reanchor: bool = back_s > TimePolicy.CLOCK_REANCHOR_GAP_S
		check_eq(summary.reanchored, reanchor, "clock set back %d s: reanchored" % back_s)
		if not reanchor:
			check_eq(summary.to_unix - summary.from_unix, 0, "clock set back %d s: an empty span (hold)" % back_s)
		check_eq(FeedDraft.survives_resume(summary), not reanchor, "clock set back %d s: survives_resume()" % back_s)


## HF-05 (AC-42.14): nothing about a hand feed reaches disk. Two phones from the same seed and clock: one runs
## a hand feed through every step for 12 minutes (crossing a quiet autosave), with the view's visuals asked for
## at each step, then the player taps the X; the other never opens it. save.json, save.prev and settings.cfg
## are equal byte for byte after every step and after the background save.
func test_hf_05_a_hand_feed_never_reaches_disk() -> void:
	if not _ready_for_6c():
		return
	var made: Array = _feeding_phone("hf05_feed")
	var h: SliceHarness = made[0]
	var draft: FeedDraft = made[1]
	var control: SliceHarness = mature_phone("hf05_control")
	if draft == null:
		return
	var files: Array[String] = [SaveStore.FILE_MAIN, SaveStore.FILE_PREV, "settings.cfg"]
	var steps: Array[StringName] = [FeedDraft.STEP_WATER, FeedDraft.STEP_STIR, FeedDraft.STEP_BAND, FeedDraft.STEP_CLOSE_LID]
	var minutes: int = 0
	for step: StringName in steps:
		draft.step = step
		match step:
			FeedDraft.STEP_WATER:
				draft.add_water(40.0)
			FeedDraft.STEP_STIR:
				draft.add_stir(1.0)
			FeedDraft.STEP_BAND:
				draft.set_band(1.0)
		var visuals: VisualParams = h.session.feed_draft_visuals(draft)
		check(visuals != null, "%s: the view gets visuals" % step)
		h.play(3 * MIN)
		control.play(3 * MIN)
		minutes += 3
		for f: String in files:
			check(h.bytes_of(f) == control.bytes_of(f), "after %s (%d min): %s equals the control's" % [step, minutes, f])
	check(minutes * MIN >= GameSession.AUTOSAVE_INTERVAL_S, "the feed crossed a quiet autosave (%d min)" % minutes)
	draft = null  # the X: T3 drops its only reference
	h.session.on_background()
	control.session.on_background()
	for f: String in files:
		check(h.bytes_of(f) == control.bytes_of(f), "after the X and the background save: %s equals the control's" % f)
	check(h.bytes_of(SaveStore.FILE_MAIN).size() > 0, "the comparison read real files")
