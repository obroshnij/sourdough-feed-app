extends TestCase
## HoldFrameTrace, the held jar's `[hold]` line (QA-P8-16, PERF-P8-BUBBLES): the `[feed]` line's refresh counts,
## the closest zoom's frames on their own, how far the jar turned, and the most draw calls. And DeviceProbe prints
## one per hold, from the lift to the frame that lands it.

const U := preload("res://tests/unit/view/view_test_util.gd")


func test_the_line_has_the_feed_lines_refresh_counts() -> void:
	var t := HoldFrameTrace.new("put back #1", 120.0)
	var now: int = 1_000_000
	t.record(now, 0.0083, 120, 1.0, 0.0, Vector2i(14, 9))
	# 100 frames at 1x, then 200 at 3x while the jar turns: one of them slips to 25.6 ms (3 refreshes).
	for i: int in 300:
		now += 25_600 if i == 150 else 8_333
		var close: bool = i >= 100
		t.record(now, 0.0083, 120, 3.0 if close else 1.0, float(i - 99) * 2.0 if close else 0.0,
			Vector2i(17 if i == 200 else 14, 11 if i == 20 else 9))
	var s: String = t.line()
	check(s.begins_with("[hold] put back #1: 300 frames in 2.5 s, p50 8.3 p95 8.3 "), "the head: %s" % s)
	check(s.contains("max 25.6 ms, over 17.5 ms 1, over 25 ms 1; cap 120 2.5 s (refreshes 1x299 3x1); cap changes 0;"),
			"the bars and the refresh counts: %s" % s)
	check(s.contains("; closest 2.85x to 3.00x 1.7 s, max 25.6 ms, over 25 ms 1 (refreshes 1x199 3x1); "),
			"the 3x part on its own: %s" % s)
	check(s.contains("turned 400 deg, facing 40 deg at the end"), "the turn: %s" % s)
	check(s.ends_with("; most draw calls 3D 17, UI 11"), "the most draw calls: %s" % s)
	check_eq(FeedFrameTrace.refresh_buckets(t.frames.interval_ms, 120.0), {1: 299, 3: 1} as Dictionary[int, int],
			"counted by the [feed] line's own function")


func test_a_hold_that_never_zooms_says_so() -> void:
	var t := HoldFrameTrace.new("put back #2", 60.0)
	for i: int in 5:
		t.record(i * 16_667, 0.0167, 60, 1.0, 0.0)
	check(t.line().contains("; not zoomed; turned 0 deg"), "not zoomed: %s" % t.line())
	check(t.line().ends_with("draw calls n/a"), "and no draw calls headless: %s" % t.line())


func test_the_probe_traces_a_hold_from_the_lift_to_the_landing() -> void:
	await U.tree_ready()
	var world: WorldView = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = 844.0
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	var probe := DeviceProbe.new(world)
	world.add_child(probe)
	probe.set_process(false)
	probe._on_post_draw()
	check(probe._hold == null, "nothing on the counter")
	probe._on_hold_changed(JarHold.LIFTING)
	var t: HoldFrameTrace = probe._hold
	check(t != null, "the lift starts one")
	probe._on_post_draw()
	probe._on_hold_changed(JarHold.HELD)
	probe._on_post_draw()
	probe._on_hold_changed(JarHold.SETTING_DOWN)
	probe._on_post_draw()
	probe._on_hold_changed(JarHold.LIFTING)
	check(probe._hold == t, "a lift out of a set-down is the same hold")
	probe._on_hold_changed(JarHold.SETTING_DOWN)
	probe._on_hold_changed(JarHold.ON_COUNTER)
	check(probe._hold == t, "landed: it waits for that frame")
	probe._on_post_draw()
	check(probe._hold == null, "then it prints and ends")
	check_eq(t.label, "put back #1", "as the first hold")
	check_eq(t.frames.frames(), 3, "3 intervals from 4 drawn frames")
	probe._on_hold_changed(JarHold.HELD)
	t = probe._hold
	probe.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(probe._hold == null and t.label == "paused #2", "a pause ends the next one as paused (%s)" % t.label)
	probe._on_hold_changed(JarHold.ON_COUNTER)
	probe._on_post_draw()
	check(probe._hold == null, "and the snap to the counter starts nothing")
	world.free()
	check(not ShareTrace.armed, "the probe disarms the Share trace when it goes")
