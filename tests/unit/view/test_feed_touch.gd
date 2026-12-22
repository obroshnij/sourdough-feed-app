extends TestCase
## FeedTouch, the counter's touch classifier (ux §25.4, architecture §17.7). Pure: every position is in pt and
## every time a plain ms value, the QA seam of test-plan §3C.10, so no scene and no clock. Also HandFeedView's
## now_ms seam and its trapezoid easing (ux §25.11).

const T0: int = 50000
const AT := Vector2(100.0, 200.0)


func test_a_quick_still_release_is_a_tap_on_any_target() -> void:
	for t: StringName in [FeedTouch.JAR, FeedTouch.LID, FeedTouch.SPOON, FeedTouch.JUG, FeedTouch.bag_target(&"rye"),
			FeedTouch.SCALE, FeedTouch.BOWL, FeedTouch.COUNTER]:
		var f := FeedTouch.new()
		f.press(t, AT, T0)
		check_eq(f.move(AT + Vector2(FeedTouch.SLOP_PT, 0.0), T0 + 100), FeedTouch.NONE, "%s: within the slop" % t)
		check_eq(f.release(AT, T0 + FeedTouch.TAP_MS), FeedTouch.TAP, "%s: a tap at %d ms" % [t, FeedTouch.TAP_MS])
		check(not f.down(), "%s: up again" % t)


func test_a_slow_or_moved_release_is_no_tap() -> void:
	var f := FeedTouch.new()
	f.press(FeedTouch.COUNTER, AT, T0)
	check_eq(f.release(AT, T0 + FeedTouch.TAP_MS + 1), FeedTouch.NONE, "past TAP_MS")
	f.press(FeedTouch.COUNTER, AT, T0)
	f.move(AT + Vector2(0.0, FeedTouch.SLOP_PT + 1.0), T0 + 50)
	check_eq(f.release(AT, T0 + 60), FeedTouch.NONE, "moved past the slop, even if it came back")
	f.press(FeedTouch.JUG, AT, T0)
	check_eq(f.release(AT, T0 + 50, true), FeedTouch.NONE, "a canceled touch is never a tap")


func test_hold_verbs_turn_manual_at_hold_ms_or_on_a_move() -> void:
	for t: StringName in [FeedTouch.SPOON, FeedTouch.JUG, FeedTouch.bag_target(&"white_bread")]:
		var f := FeedTouch.new()
		f.press(t, AT, T0)
		check_eq(f.poll(T0 + FeedTouch.HOLD_MS - 1), FeedTouch.NONE, "%s: not before %d ms" % [t, FeedTouch.HOLD_MS])
		check_eq(f.poll(T0 + FeedTouch.HOLD_MS), FeedTouch.MANUAL, "%s: manual at %d ms still" % [t, FeedTouch.HOLD_MS])
		check(f.manual, "%s: manual" % t)
		check_eq(f.poll(T0 + 2000), FeedTouch.NONE, "%s: once" % t)
		check_eq(f.release(AT, T0 + 2000), FeedTouch.END, "%s: its release ends it" % t)
		var g := FeedTouch.new()
		g.press(t, AT, T0)
		check_eq(g.move(AT + Vector2(FeedTouch.SLOP_PT + 0.5, 0.0), T0 + 40), FeedTouch.MANUAL, "%s: a move turns it" % t)


func test_drag_verbs_turn_only_on_a_move_and_a_still_hold_taps_once() -> void:
	for t: StringName in [FeedTouch.JAR, FeedTouch.LID]:
		var f := FeedTouch.new()
		f.press(t, AT, T0)
		check_eq(f.poll(T0 + FeedTouch.HOLD_MS), FeedTouch.NONE, "%s: a still hold isn't manual" % t)
		check_eq(f.poll(T0 + FeedTouch.STILL_TAP_MS), FeedTouch.TAP, "%s: held still %d ms is a tap" % [t, FeedTouch.STILL_TAP_MS])
		check_eq(f.poll(T0 + 3000), FeedTouch.NONE, "%s: once per press" % t)
		check_eq(f.release(AT, T0 + 3000), FeedTouch.NONE, "%s: and the release adds none" % t)
		f.press(t, AT, T0)
		check_eq(f.move(AT + Vector2(0.0, -20.0), T0 + 30), FeedTouch.MANUAL, "%s: a move turns it" % t)


func test_the_jars_first_move_picks_tip_or_band_at_45_degrees() -> void:
	var cases: Array[Array] = [[Vector2(12.0, 0.0), FeedTouch.VERB_TIP], [Vector2(-12.0, 3.0), FeedTouch.VERB_TIP],
			[Vector2(8.0, 8.0), FeedTouch.VERB_TIP], [Vector2(8.0, -8.1), FeedTouch.VERB_BAND],
			[Vector2(0.0, 12.0), FeedTouch.VERB_BAND], [Vector2(2.0, -11.0), FeedTouch.VERB_BAND]]
	for c: Array in cases:
		var f := FeedTouch.new()
		f.press(FeedTouch.JAR, AT, T0)
		check_eq(f.move(AT + (c[0] as Vector2), T0 + 20), FeedTouch.MANUAL, "%s turns it" % c[0])
		check_eq(f.verb, c[1] as StringName, "%s picks %s" % [c[0], c[1]])
		f.move(AT + Vector2(0.0, 80.0), T0 + 40)
		check_eq(f.verb, c[1] as StringName, "and keeps it whatever comes after")


func test_the_counter_scale_and_bowl_never_turn_manual() -> void:
	for t: StringName in [FeedTouch.SCALE, FeedTouch.BOWL, FeedTouch.COUNTER]:
		var f := FeedTouch.new()
		f.press(t, AT, T0)
		check_eq(f.poll(T0 + 1000), FeedTouch.NONE, "%s: no hold" % t)
		check_eq(f.move(AT + Vector2(60.0, 0.0), T0 + 1100), FeedTouch.NONE, "%s: no drag" % t)
		check(not f.manual, "%s: never manual" % t)


func test_bag_ids_round_trip() -> void:
	for flour: StringName in [&"white_bread", &"whole_wheat", &"rye", &"spelt"]:
		var t: StringName = FeedTouch.bag_target(flour)
		check_eq(t, StringName("bag_" + String(flour)), "the target id")
		check_eq(FeedTouch.bag_flour(t), flour, "and back")
		check(FeedTouch.is_hold_target(t), "a hold verb")
	check_eq(FeedTouch.bag_flour(FeedTouch.JUG), &"", "not a bag")


## HandFeedView's now_ms seam: the view's touch reads the clock it is given, so a test steps time by hand.
func test_the_views_clock_is_the_seam() -> void:
	var hf := HandFeedView.new()
	var now: Array[int] = [T0]
	hf.now_ms = func() -> int: return now[0]
	hf.active = true
	hf.press_target = FeedTouch.JUG
	var manuals: Array[bool] = []
	hf.manual.connect(func(on: bool) -> void: manuals.append(on))
	hf.on_pressed(AT)
	check_eq(hf.touch.press_ms, T0, "the press is stamped with now_ms")
	now[0] = T0 + FeedTouch.HOLD_MS - 1
	hf._poll_touch()
	check(manuals.is_empty(), "not yet")
	now[0] = T0 + FeedTouch.HOLD_MS
	hf._poll_touch()
	check_eq(manuals, [true] as Array[bool], "manual on the seam's clock")
	hf.free()


## ux §25.11: the trapezoid eases in over the first third, holds, eases out over the last third. Its peak speed
## is 1.5 times the average, which the arc times are sized for (1.5 m/s at 1.2 ms/mm).
func test_the_trapezoid() -> void:
	check_eq(HandFeedView.trapezoid(0.0), 0.0, "starts at 0")
	check_eq(HandFeedView.trapezoid(1.0), 1.0, "ends at 1")
	check_close(HandFeedView.trapezoid(0.5), 0.5, 0.0, 1e-6, "symmetric")
	var peak: float = 0.0
	var last: float = 0.0
	for i: int in range(1, 1001):
		var x: float = HandFeedView.trapezoid(float(i) / 1000.0)
		check(x >= last - 1e-9, "never goes back at %d" % i)
		peak = maxf(peak, (x - last) * 1000.0)
		last = x
	check_close(peak, 1.5, 0.0, 0.01, "peak speed 1.5 x the average (%.3f)" % peak)
	check(1.5 / HandFeedView.ARC_S_PER_M <= 1.5, "1.2 s/m keeps an arc's peak at %.2f m/s, under 1.5"
			% (1.5 / HandFeedView.ARC_S_PER_M))
