extends TestCase
## FeedFrameTrace, the [feed] line's numbers (DeviceProbe on the iPhone, feed_pace on the Mac): intervals from
## the first recorded frame, the entry window, PERF-6D's bars (33.4 ms), the time at each frame cap, each interval
## in display refreshes, how far each prop moved between two frames (every prop by name, QA-P6-35), and the
## commit's frame kept apart.

const US: int = 1000


func _trace(intervals_ms: Array[float], caps: Array[int]) -> FeedFrameTrace:
	var t := FeedFrameTrace.new("test", 120.0)
	var now: int = 1000 * US
	var pos: Dictionary[StringName, Vector3] = {HandFeedProps.SPOON: Vector3.ZERO}
	t.record(now, 0.0, caps[0], &"discard", pos)
	for i: int in intervals_ms.size():
		now += int(intervals_ms[i] * float(US))
		pos[HandFeedProps.SPOON] = Vector3(0.001 * float(i + 1), 0.0, 0.0)
		t.record(now, intervals_ms[i] / 1000.0, caps[i], &"discard", pos)
	return t


func test_the_first_frame_only_starts_the_clock() -> void:
	var t := FeedFrameTrace.new()
	check(not t.started(), "not started")
	var pos: Dictionary[StringName, Vector3] = {}
	t.record(5 * US, 0.0, 60, &"open_lid", pos)
	check(t.started() and t.frames() == 0, "the first frame has no interval")
	t.record(5 * US + 16667, 0.016, 60, &"open_lid", pos)
	check_eq(t.frames(), 1, "the second one does")
	check_close(t.interval_ms[0], 16.667, 0.0, 1e-3, "in ms")


func test_summary_entry_bars_and_caps() -> void:
	var iv: Array[float] = []
	var caps: Array[int] = []
	# The entry at 60 with one 40 ms hitch (691 ms by its 40th frame, inside ENTRY_S 0.7), then 30 fps frames,
	# one of 55 ms, then 60 again.
	for i: int in 40:
		iv.append(40.0 if i == 5 else 16.7)
		caps.append(60)
	for i: int in 10:
		iv.append(55.0 if i == 3 else 33.3)
		caps.append(30)
	for i: int in 20:
		iv.append(16.7)
		caps.append(60)
	var t: FeedFrameTrace = _trace(iv, caps)
	var s: Dictionary = t.summary()
	check_eq(int(s["frames"]), 70, "every interval")
	check_close(float(s["entry_max"]), 40.0, 0.0, 0.01, "the entry's hitch")
	check_eq(int(s["over_50"]), 1, "one frame over 50 ms after the entry")
	check_eq(int(s["over_33"]), 1, "33.3 ms frames are not over PERF-6D's 33.4")
	check_eq(int(s["over_17"]), 10, "the 30 fps frames all missed 60")
	check_close(float(s["max"]), 55.0, 0.0, 0.01, "max")
	check_eq(t.cap_changes(), 2, "60, 30, 60")
	var secs: Dictionary[int, float] = t.cap_seconds()
	check_close(secs[30], (9.0 * 33.3 + 55.0) / 1000.0, 0.0, 1e-4, "seconds at 30")
	check_close(float(s["prop_max_mm"]), 1.0, 0.0, 1e-4, "the spoon moved 1 mm a frame")
	check_eq(s["prop_max_id"], HandFeedProps.SPOON, "and it was the spoon")
	check(t.line().begins_with("[feed] test: 70 frames"), "the line: %s" % t.line())
	check(t.line().contains("over 33.4 ms 1"), "PERF-6D's bar in the line")
	check(t.line().contains("commit n/a"), "no commit in this trace")
	check(t.line().contains("GPU n/a"), "no GPU time, as on Metal")


func test_refresh_buckets_show_judder() -> void:
	var even: Dictionary[int, int] = FeedFrameTrace.refresh_buckets(PackedFloat64Array([16.7, 16.6, 16.8]), 120.0)
	check_eq(even, {2: 3} as Dictionary[int, int], "an even 60 fps on a 120 Hz screen: every frame two refreshes")
	var mixed: Dictionary[int, int] = FeedFrameTrace.refresh_buckets(PackedFloat64Array([8.3, 25.0, 16.7]), 120.0)
	check_eq(mixed, {1: 1, 3: 1, 2: 1} as Dictionary[int, int], "uneven frames land in mixed buckets")


func test_percentile_is_nearest_rank() -> void:
	var v := PackedFloat64Array([1.0, 2.0, 3.0, 4.0, 100.0])
	check_eq(FeedFrameTrace.percentile(v, 0.5), 3.0, "p50")
	check_eq(FeedFrameTrace.percentile(v, 0.95), 100.0, "p95 of 5 is the last")
	check_eq(FeedFrameTrace.percentile(PackedFloat64Array(), 0.5), 0.0, "empty is 0")


## QA-P6-35: every prop by its node name (the four bags, the jug, the spoon), the fastest one named.
func test_every_prop_is_tracked_and_the_fastest_is_named() -> void:
	var t := FeedFrameTrace.new("props", 60.0)
	var pos: Dictionary[StringName, Vector3] = {}
	for n: StringName in HandFeedProps.BAGS + [HandFeedProps.JUG, HandFeedProps.SPOON]:
		pos[n] = Vector3.ZERO
	t.record(0, 0.0, 60, &"counter", pos)
	pos[HandFeedProps.BAG_RYE] = Vector3(0.021, 0.0, 0.0)
	pos[HandFeedProps.JUG] = Vector3(0.0, 0.004, 0.0)
	t.record(16667, 0.0167, 60, &"pour_flour", pos)
	check_close(float(t.prop_max_mm[HandFeedProps.BAG_RYE]), 21.0, 0.0, 1e-6, "the rye bag moved 21 mm")
	check_close(float(t.prop_max_mm[HandFeedProps.JUG]), 4.0, 0.0, 1e-6, "the jug 4 mm")
	var fastest: Array = t.prop_step_max()
	check_eq(fastest[0], HandFeedProps.BAG_RYE, "the bag is the fastest")
	check_close(float(fastest[1]), 21.0, 0.0, 1e-4, "at 21 mm")
	check(t.line().contains("prop step max 21.0 mm (%s)" % HandFeedProps.BAG_RYE), "named in the line: %s" % t.line())


## QA-P6-35: the commit's frame (the first drawn after mark_commit) is printed on its own and kept out of the
## percentiles.
func test_the_commit_frame_is_kept_apart() -> void:
	var t := FeedFrameTrace.new("commit", 60.0)
	var pos: Dictionary[StringName, Vector3] = {}
	var now: int = 0
	t.record(now, 0.0, 60, &"counter", pos)
	for i: int in 10:
		now += 16667
		t.record(now, 0.0167, 60, &"counter", pos)
	t.mark_commit()
	now += 58000
	t.record(now, 0.058, 60, &"counter", pos)
	for i: int in 5:
		now += 16667
		t.record(now, 0.0167, 60, &"exit", pos)
	var s: Dictionary = t.summary()
	check_close(float(s["commit_ms"]), 58.0, 0.0, 1e-3, "the commit's 58 ms frame")
	check_eq(int(s["frames"]), 15, "kept out of the frames")
	check(float(s["max"]) < 17.0, "and out of the max (%.1f)" % float(s["max"]))
	check(t.line().contains("commit 58.0 ms"), "on its own in the line: %s" % t.line())


## QA-P6-52: region changes count from the feed's start to its ending (applied or canceled), not through the
## props' exit after it, where the main region coming back is the way home (PERF-6D: 0 during the feed).
func test_region_changes_stop_at_the_ending() -> void:
	for ending: StringName in [JarDraft.ENDING_APPLIED, JarDraft.ENDING_CANCELED]:
		var t := FeedFrameTrace.new(String(ending), 60.0)
		var pos: Dictionary[StringName, Vector3] = {}
		var now: int = 0
		t.record(now, 0.0, 60, &"counter", pos)
		for i: int in 5:
			now += 16667
			t.record(now, 0.0167, 60, &"counter", pos)
		t.region_changed()
		check_eq(t.region_changes, 1, "%s: one during the feed counts" % ending)
		check(not t.ended(), "%s: not ended yet" % ending)
		if ending == JarDraft.ENDING_APPLIED:
			t.mark_commit()
		t.mark_ending()
		check(t.ended(), "%s: ended" % ending)
		for i: int in 5:
			now += 16667
			t.record(now, 0.0167, 60, &"exit", pos)
		t.region_changed()
		check_eq(t.region_changes, 1, "%s: the main region coming back after it doesn't" % ending)
		check(t.line().contains("jar region changes 1;"), "%s: the line says 1: %s" % [ending, t.line()])


## QA-P6-53: a marked commit stays pending until the next drawn frame records it, so DeviceProbe holds its flush
## for it. The frame before any start isn't the commit's.
func test_the_commit_is_pending_until_its_frame_is_recorded() -> void:
	var t := FeedFrameTrace.new("pending", 120.0)
	var pos: Dictionary[StringName, Vector3] = {}
	check(not t.commit_pending(), "nothing marked")
	t.mark_commit()
	check(t.commit_pending(), "marked")
	t.record(0, 0.0, 120, &"counter", pos)
	check(t.commit_pending(), "the trace's first frame only starts the clock")
	t.record(8333, 0.0083, 120, &"exit", pos)
	check(not t.commit_pending(), "recorded")
	check_close(t.commit_ms, 8.333, 0.0, 1e-3, "the commit's frame at 120 fps")
	check(t.line().contains("commit 8.3 ms"), "in the line: %s" % t.line())


## QA-P6-55: DeviceProbe's look goes last, after the GPU times, so feed_pace_line.gd reads the rest unchanged.
## Without one (feed_pace) the line is as before.
func test_the_look_goes_last_after_the_gpu_times() -> void:
	var t := FeedFrameTrace.new("look", 120.0)
	var pos: Dictionary[StringName, Vector3] = {}
	t.record(0, 0.0, 120, &"counter", pos)
	t.record(8333, 0.0083, 120, &"counter", pos)
	check(t.line().ends_with("GPU n/a"), "no look unless one is set: %s" % t.line())
	var v := VisualParams.new()
	v.crumb = 1.0
	v.liquid = 0.0
	t.look = FeedFrameTrace.look_text(v)
	check_eq(t.look, "crumb 1.00 liquid 0.00", "the look's text")
	check(t.line().ends_with("GPU n/a, crumb 1.00 liquid 0.00"), "last, after the GPU: %s" % t.line())


## OD-67: at 120 a frame that slips one refresh carries two refreshes' motion. The per-refresh step reads it as a
## speed (22 mm over 2 refreshes is 11 mm, under 12.5), while "prop step max" stays the raw per-frame step. The
## feed says where it ran ("staged no" unless the caller sets it), and QA's parser reads the new line the same.
func test_od_67_the_prop_step_per_refresh_and_where_the_feed_ran() -> void:
	check_eq(FeedFrameTrace.refreshes(8.3, 120.0), 1, "8.3 ms is one refresh at 120")
	check_eq(FeedFrameTrace.refreshes(16.7, 120.0), 2, "16.7 ms is two")
	check_eq(FeedFrameTrace.refreshes(0.1, 60.0), 1, "never under one")
	var t := FeedFrameTrace.new("od67", 120.0)
	var pos: Dictionary[StringName, Vector3] = {HandFeedProps.JUG: Vector3.ZERO, HandFeedProps.SPOON: Vector3.ZERO}
	t.record(0, 0.0, 120, &"counter", pos)
	pos[HandFeedProps.SPOON] = Vector3(0.010, 0.0, 0.0)
	t.record(8333, 0.0083, 120, &"stir", pos)
	pos[HandFeedProps.JUG] = Vector3(0.0, 0.022, 0.0)
	t.record(25000, 0.0167, 120, &"stir", pos)
	check_close(t.prop_refresh_max_mm, 11.0, 0.0, 1e-4, "the slip's 22 mm over 2 refreshes")
	check_eq(t.prop_refresh_max_id, HandFeedProps.JUG, "the jug's")
	check(t.line().contains("prop step max 22.0 mm (%s); prop step per refresh max 11.0 mm (%s);"
			% [HandFeedProps.JUG, HandFeedProps.JUG]), "both in the line: %s" % t.line())
	check(t.line().contains("commit n/a, staged no, entry max"), "staged no by default: %s" % t.line())
	t.staged = true
	check(t.line().contains(", staged yes, "), "staged yes: %s" % t.line())
	var f: Dictionary = preload("res://tests/perf/feed_pace_line.gd").parse(t.line())
	check(not f.is_empty(), "QA's parser reads the line")
	if not f.is_empty():
		check_close(float(f["step_mm"]), 22.0, 0.0, 0.05, "and its prop step max is the raw step")
		check_eq(String(f["step_prop"]), String(HandFeedProps.JUG), "named")
		check_eq(int(f["region_changes"]), 0, "the fields after it still read")


## D-124: feed_pace's done line keeps "active fps N" and adds "feed fps N" from Session.feed_fps() when there is one.
func test_feed_pace_done_line_carries_the_feed_fps() -> void:
	var pace: GDScript = load("res://src/view/dev/feed_pace.gd")
	var line: String = pace.call(&"done_line", "/tmp/x.csv", 60, 120, 0)
	check_eq(line, "FEED_PACE done /tmp/x.csv, active fps 60, feed fps 120", "with the feed's cap")
	check_eq(String(pace.call(&"done_line", "/tmp/x.csv", 60, -1, 2)),
			"FEED_PACE done /tmp/x.csv, active fps 60 (NOT VALID: focus lost 2 times)", "without one, and not valid")
	var session: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Session")
	check(session != null and session.has_method(&"feed_fps"), "the Session has feed_fps()")
