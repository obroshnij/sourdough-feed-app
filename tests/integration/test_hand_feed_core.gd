extends SliceCase
## 6D, QA's core half of AC-42.3 and AC-42.14 (architecture §17.10: HF-05, HF-06, HF-06b and HF-08 "at every
## point"), ported from test_hand_feed_6c_core.gd to JarDraft. Through the real Session on a FakeClock with no
## UI: the test holds the draft the way T3's HandFeedFlow does, in memory only, at each of the points `open`,
## `pour`, `flour`, `blend` (two bags in), `water` and `stir`. The `commit` point is HF-07c's (int/hand_feed_kill).
## - HF-06: the resume's span runs grid to grid (QA-P6-30), so 9:00 or less away keeps the feed and 10:00 or more
##   drops it, whatever second the app went away. The resume never touches the draft.
## - HF-06b: a clock set back under 6 h holds (an empty span, the feed stays); set back more is a reanchor and drops.
## - HF-05: nothing about a feed reaches disk. save.json, save.prev and settings.cfg equal a control phone's byte
##   for byte at every point, across a quiet autosave, and after the ✕ and the background save.
## - HF-08: FOCUS_OUT alone mid-feed writes a save, keeps the draft, and the feed still commits once, exactly.
## The UI half (the toast, the lid's `snap`, the props) is T2's and T3's, in int/hand_feed_endings. Requires
## T1's p6d_core: on p6d_contracts, JarDraft's ops are stubs.

const POINTS: Array[StringName] = [&"open", &"pour", &"flour", &"blend", &"water", &"stir"]
const FIRST: StringName = &"white_bread"
const SECOND: StringName = &"rye"


func _ready_for_6d() -> bool:
	return ready_for_integration() and require(&"p6d_core")


## HF-06 and QA-P6-30's edges at every point, then the long cases at `stir`.
func test_hf_06_the_ten_minutes_run_grid_to_grid_at_every_point() -> void:
	if not _ready_for_6d():
		return
	var cases: Array[Dictionary] = []
	for point: StringName in POINTS:
		cases.append({"point": point, "name": "9:59 from grid+0", "bg": 0, "away": 599, "span": 540, "keep": true})
		cases.append({"point": point, "name": "10:00 from grid+0 (HF-06b)", "bg": 0, "away": 600, "span": 600,
			"keep": false})
	cases.append({"point": &"stir", "name": "9:00 from grid+59 (HF-06)", "bg": 59, "away": 540, "span": 540,
		"keep": true})
	cases.append({"point": &"stir", "name": "9:01 from grid+59", "bg": 59, "away": 541, "span": 600, "keep": false})
	cases.append({"point": &"stir", "name": "3 h from grid+30", "bg": 30, "away": 3 * HOUR, "span": 3 * HOUR,
		"keep": false})
	for i: int in cases.size():
		var c: Dictionary = cases[i]
		var label: String = "%s at %s" % [c["name"], c["point"]]
		var made: Array = _feeding_phone("hf06_%d" % i, c["point"])
		var h: SliceHarness = made[0]
		var d: JarDraft = made[1]
		if d == null:
			return
		var before: String = _grams(d)
		h.clock.advance(c["bg"])
		h.session.on_background()
		h.clock.advance(c["away"])
		var summary: CatchUpResult = h.session.on_resume()
		check_eq(summary.to_unix - summary.from_unix, c["span"], "%s: the span (from %d, to %d)" % [label,
			summary.from_unix - T0, summary.to_unix - T0])
		check(not summary.reanchored, "%s: not a reanchor" % label)
		check(h.session.get_last_catch_up() == summary, "%s: get_last_catch_up() is the resume's summary" % label)
		check_eq(JarDraft.survives_resume(summary), c["keep"], "%s: survives_resume()" % label)
		check_eq(h.session.get_starter().sim_time_unix, summary.to_unix, "%s: the starter caught up" % label)
		check_eq(_grams(d), before, "%s: the resume never touches the draft" % label)


## HF-06b's clock cases at `water`.
func test_hf_06b_a_hold_keeps_the_feed_and_a_reanchor_drops_it() -> void:
	if not _ready_for_6d():
		return
	for back_s: int in [HOUR, TimePolicy.CLOCK_REANCHOR_GAP_S + HOUR]:
		var made: Array = _feeding_phone("hf06b_back_%d" % back_s, &"water")
		var h: SliceHarness = made[0]
		var d: JarDraft = made[1]
		if d == null:
			return
		var before: String = _grams(d)
		h.clock.advance(5 * MIN)
		h.session.on_background()
		h.clock.set_now(h.clock.now_unix() - back_s)
		var summary: CatchUpResult = h.session.on_resume()
		var reanchor: bool = back_s > TimePolicy.CLOCK_REANCHOR_GAP_S
		check_eq(summary.reanchored, reanchor, "clock set back %d s: reanchored" % back_s)
		if not reanchor:
			check_eq(summary.to_unix - summary.from_unix, 0, "clock set back %d s: an empty span (hold)" % back_s)
		check_eq(JarDraft.survives_resume(summary), not reanchor, "clock set back %d s: survives_resume()" % back_s)
		check_eq(_grams(d), before, "clock set back %d s: the draft is untouched" % back_s)


## HF-05 (AC-42.14): a feed walked through every point for 18 minutes never reaches disk.
func test_hf_05_a_feed_never_reaches_disk() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = mature_phone("hf05_feed")
	var control: SliceHarness = mature_phone("hf05_control")
	var d: JarDraft = _open(h, "hf05")
	if d == null:
		return
	var files: Array[String] = [SaveStore.FILE_MAIN, SaveStore.FILE_PREV, "settings.cfg"]
	var minutes: int = 0
	for point: StringName in POINTS:
		_do(d, point)
		check(h.session.jar_draft_visuals(d) != null, "%s: the view gets visuals" % point)
		h.play(3 * MIN)
		control.play(3 * MIN)
		minutes += 3
		for f: String in files:
			check(h.bytes_of(f) == control.bytes_of(f), "at %s (%d min): %s equals the control's" % [point, minutes,
				f])
	check(minutes * MIN >= GameSession.AUTOSAVE_INTERVAL_S, "the feed crossed a quiet autosave (%d min)" % minutes)
	d = null  # the ✕: T3 drops its only reference
	h.session.on_background()
	control.session.on_background()
	for f: String in files:
		check(h.bytes_of(f) == control.bytes_of(f), "after the ✕ and the background save: %s equals the control's" % f)
	check(h.bytes_of(SaveStore.FILE_MAIN).size() > 0, "the comparison read real files")


## HF-08: FOCUS_OUT alone (Control Center, a banner) mid-feed. A save is written, the draft and the flow survive,
## and the commit applies exactly what the draft holds, once.
func test_hf_08_focus_out_alone_keeps_the_feed() -> void:
	if not _ready_for_6d():
		return
	var made: Array = _feeding_phone("hf08", &"stir")
	var h: SliceHarness = made[0]
	var d: JarDraft = made[1]
	if d == null:
		return
	var before: String = _grams(d)
	var saved: PackedByteArray = h.bytes_of(SaveStore.FILE_MAIN)
	h.clock.advance(90)
	h.session.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not h.session.ignores_focus_loss(), "The harness runs without --ignore-focus-loss")
	var on_disk: Dictionary = h.disk_payload()
	check(h.bytes_of(SaveStore.FILE_MAIN) != saved, "FOCUS_OUT wrote a save")
	var starter: Dictionary = on_disk.get("starter", {})
	check_eq(int(starter.get("sim_time_unix", -1)), Sim.grid(h.clock.now_unix()), "The save is at grid(now)")
	h.clock.advance(2 * MIN)
	h.session.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var summary: CatchUpResult = h.session.get_last_catch_up()
	if not check(summary != null, "FOCUS_IN resumed"):
		return
	check(JarDraft.survives_resume(summary), "3.5 minutes away keeps the feed")
	check_eq(_grams(d), before, "The draft is untouched")
	var a: FeedAction = d.to_action()
	var feeds: int = h.journal_of(&"feed").size()
	var r: ActionResult = h.apply(a)
	if not check(r.ok, "The feed commits after FOCUS_IN (%s)" % r.reason_key):
		return
	check_eq(h.journal_of(&"feed").size(), feeds + 1, "Exactly one feed line")
	check_close(h.session.get_starter().mass_g, d.total_g(), 0.0, 1e-9, "The jar weighs what the draft held")


## A launched MATURE phone at T0 (a grid point) with the counter open and the draft walked to `point`.
func _feeding_phone(label: String, point: StringName) -> Array:
	var h: SliceHarness = mature_phone(label)
	var d: JarDraft = _open(h, label)
	if d != null:
		for p: StringName in POINTS.slice(0, POINTS.find(point) + 1):
			_do(d, p)
	return [h, d]


func _open(h: SliceHarness, label: String) -> JarDraft:
	var d: JarDraft = h.session.begin_feed()
	if not check(d != null and not d.is_refused(), "%s: begin_feed() opens (%s)" % [label,
			"null" if d == null else String(d.reason_key)]):
		return null
	d.lid_off = true
	d.was_opened = true
	return d


## Does what `point` adds to the draft, and nothing else.
func _do(d: JarDraft, point: StringName) -> void:
	match point:
		&"pour":
			check(d.pour_out_to_kept(50.0) > 0.0, "pour: something poured out")
		&"flour":
			d.pick_bag(FIRST)
			check_eq(d.bag, FIRST, "%s in hand" % FIRST)
			check_close(d.pour_flour(30.0), 30.0, 0.0, 1e-9, "flour: 30 g of %s" % FIRST)
		&"blend":
			d.pick_bag(SECOND)
			check_eq(d.bag, SECOND, "%s in hand" % SECOND)
			check_close(d.pour_flour(20.0), 20.0, 0.0, 1e-9, "blend: 20 g of %s" % SECOND)
		&"water":
			check_close(d.pour_water(50.0), 50.0, 0.0, 1e-9, "water: 50 g")
		&"stir":
			d.stir_to(1.0)
			check_eq(d.loose_g(), 0.0, "stir: nothing loose")


static func _grams(d: JarDraft) -> String:
	var out: String = "jar %.3f kept %.3f water %.3f loose_water %.3f hooch %s stirred %s poured %s bag %s" % [
		d.jar_g, d.kept_g, d.water_g, d.loose_water_g, d.hooch_state, d.stirred, d.poured, d.bag]
	for id: StringName in d.flours_g:
		out += " %s %.3f" % [id, d.flours_g[id]]
	for id: StringName in d.loose_flours_g:
		out += " loose %s %.3f" % [id, d.loose_flours_g[id]]
	return out
