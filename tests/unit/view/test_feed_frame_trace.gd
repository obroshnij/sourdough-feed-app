extends TestCase
## FeedFrameTrace, the [feed] line's numbers (DeviceProbe on the iPhone, feed_pace on the Mac): intervals from
## the first recorded frame, the entry window, the PERF-6C bars, the time at each frame cap, each interval in
## display refreshes, and how far each prop moved between two frames.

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
	# The entry at 60 with one 40 ms hitch (past 0.6 s by its 36th frame), then 30 fps frames, one of 55 ms, then
	# 60 again.
	for i: int in 36:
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
	check_eq(int(s["frames"]), 66, "every interval")
	check_close(float(s["entry_max"]), 40.0, 0.0, 0.01, "the entry's hitch")
	check_eq(int(s["over_50"]), 1, "one frame over 50 ms after the entry")
	check_eq(int(s["over_34"]), 1, "33.3 ms frames are not over 34")
	check_eq(int(s["over_17"]), 10, "the 30 fps frames all missed 60")
	check_close(float(s["max"]), 55.0, 0.0, 0.01, "max")
	check_eq(t.cap_changes(), 2, "60, 30, 60")
	var secs: Dictionary[int, float] = t.cap_seconds()
	check_close(secs[30], (9.0 * 33.3 + 55.0) / 1000.0, 0.0, 1e-4, "seconds at 30")
	check_close(float(s["spoon_max_mm"]), 1.0, 0.0, 1e-4, "the spoon moved 1 mm a frame")
	check(t.line().begins_with("[feed] test: 66 frames"), "the line: %s" % t.line())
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
