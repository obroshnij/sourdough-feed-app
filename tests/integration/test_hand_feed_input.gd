extends CounterWorldCase
## QA, 6D (test-plan AC-42.16; ux §25.4, §25.15; D-104, HOLD-03): touches during a feed, through the root viewport
## into the real World, with the real counter UI on top. The jar never lifts, the camera never moves, and a tap
## only reports what it hit (Bus.feed_tapped): no op, no bag pick, no lid assist.


func test_ac_42_16_double_taps_drags_and_pinches_never_lift_the_jar_or_move_the_camera() -> void:
	if not await mount_feed():
		return
	var start: Vector3 = pose()
	var key: Array = draft_key()
	var from: int = order.size()
	var jar: Vector2 = at(&"jar")
	# A double tap on the jar, then one off every prop (the counter), 120 ms apart, well inside the 300 ms window.
	tap(jar, ms + 10)
	tap(jar, ms + 120)
	await frames(30)
	var counter_pt: Vector2 = _counter_spot()
	if not check(counter_pt != Vector2.INF, "a spot on the counter off every prop and the jar"):
		return
	tap(counter_pt, ms + 10)
	tap(counter_pt, ms + 120)
	await frames(30)
	# A one-finger drag across the counter, and a pinch out over the jar.
	swipe(counter_pt, Vector2(-80.0, 40.0), 10, 16, 200)
	await frames(30)
	await _pinch(jar, 40.0, 140.0)
	await frames(60)
	check_eq(hold_state(), &"on_counter", "the jar never lifts")
	check(rows(&"jar_hold_changed", from).is_empty(), "no jar_hold_changed: %s" % str(rows(&"jar_hold_changed", from)))
	var now: Vector3 = pose()
	check(absf(now.x - start.x) <= HOME_DEG and absf(now.y - start.y) <= HOME_DEG and absf(now.z - start.z) <= HOME_ZOOM,
		"yaw, pitch and zoom never move: %s, then %s" % [str(start), str(now)])
	check_eq(draft_key(), key, "the draft never changes")
	check(rows(&"feed_op", from).is_empty(), "no feed_op: %s" % str(rows(&"feed_op", from)))
	var taps: Array[StringName] = _tapped(from)
	check_eq(taps.count(&"jar"), 2, "two taps on the jar are two feed_tapped(jar), not a double tap: %s" % str(taps))
	check_eq(taps.count(&"counter"), 2, "two taps off the props are two feed_tapped(counter): %s" % str(taps))


func test_ac_42_16_a_tap_on_each_prop_only_reports_it() -> void:
	if not await mount_feed():
		return
	var key: Array = draft_key()
	var lid_before: StringName = lid_state()
	var from: int = order.size()
	var want: Array[StringName] = []
	var ids: Array[StringName] = PROPS.duplicate()
	ids.append_array([&"jar", &"lid"] as Array[StringName])
	for id: StringName in ids:
		var r: Rect2 = world.prop_rect(id)
		if not check(r.has_area(), "%s has a hit rect" % id):
			continue
		var p: Vector2 = _spot_on(id, r)
		if not check(p != Vector2.INF, "some point in %s's rect %s picks %s and is off the controls" % [id, str(r), id]):
			continue
		want.append(id)
		tap(p, ms + 10)
		# Past the 300 ms double-tap window, so a lid tap's 6B assist would have fired by now.
		await frames(30)
	check_eq(_tapped(from), want, "one feed_tapped per prop, with its id, in order")
	check_eq(draft_key(), key, "no tap changes the draft")
	for sig: StringName in [&"feed_op", &"feed_bag_picked", &"lid_requested", &"jar_hold_requested", &"feed_manual"]:
		check(rows(sig, from).is_empty(), "no %s from a tap: %s" % [sig, str(rows(sig, from))])
	check_eq(lid_state(), lid_before, "the lid's tap assist is off: it stays %s" % lid_before)
	check_eq(hold_state(), &"on_counter", "the jar stays on the counter")
	check(not ui.hud.lid_pill.is_visible_in_tree(), "the HUD's Put lid on pill is not shown during the feed")


func test_ac_42_16_the_lid_keeps_its_twist_during_the_feed() -> void:
	if not await mount_feed():
		return
	var from: int = lid_log.size()
	var lid_pt: Vector2 = at(&"lid")
	if not check(world.feed_target(lid_pt) == &"lid", "the lid is the target at its center"):
		return
	# Sideways twists on the lid, 6B's twist route: one turn is 360 * unscrew_turns / TWIST_DEG_PER_PT pt of finger,
	# in strokes of 150 pt, each well inside the lid's re-screw wait.
	var lid_node: JarLid = world.lid
	var need_pt: float = 360.0 * lid_node.unscrew_turns / JarLid.TWIST_DEG_PER_PT
	var strokes: int = ceili(need_pt / 150.0) + 1
	for i: int in strokes:
		swipe(at(&"lid"), Vector2(150.0, 0.0), 15, 16, 60)
		await frames(2)
	var off: bool = await until(func() -> bool: return lid_state() == &"off", 4.0)
	check(off, "a twist on the lid takes it off during the feed (lid log: %s)" % str(lid_log.slice(from)))
	check_eq(hold_state(), &"on_counter", "the jar stays on the counter")


# ------------------------------------------------------------------ helpers

func _tapped(from: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Array in rows(&"feed_tapped", from):
		out.append(row[1])
	return out


## A spot in the 3D region that picks the counter: below or above the jar's rect, away from every prop and the UI.
func _counter_spot() -> Vector2:
	var jar: Rect2 = world.prop_rect(&"jar")
	var w: float = float(tree.root.size.x)
	for dy: float in [30.0, 60.0, -30.0]:
		for x: float in [w * 0.5, 40.0, w - 40.0]:
			var p := Vector2(x, (jar.end.y + dy) if dy > 0.0 else (jar.position.y + dy))
			if world.feed_target(p) == FeedTouch.COUNTER and not _on_ui(p):
				return p
	return Vector2.INF


## The first point on a 9 by 9 grid over `r`, center first, that picks `id` and isn't under the controls.
func _spot_on(id: StringName, r: Rect2) -> Vector2:
	if world.feed_target(r.get_center()) == id and not _on_ui(r.get_center()):
		return r.get_center()
	for i: int in range(1, 10):
		for j: int in range(1, 10):
			var p: Vector2 = r.position + r.size * Vector2(float(i) / 10.0, float(j) / 10.0)
			if world.feed_target(p) == id and not _on_ui(p):
				return p
	return Vector2.INF


func _on_ui(p: Vector2) -> bool:
	for c: Control in [ui.counter.plate, ui.counter.bar, ui.counter.left_pill, ui.counter.right_pill] as Array[Control]:
		if c != null and c.is_visible_in_tree() and c.get_global_rect().has_point(p):
			return true
	return false


## Two fingers spread from `gap` to `to_gap` pt across `center`, in 8 steps.
func _pinch(center: Vector2, gap: float, to_gap: float) -> void:
	var t: int = ms + 1
	touch(0, center - Vector2(gap * 0.5, 0.0), true, t)
	touch(1, center + Vector2(gap * 0.5, 0.0), true, t)
	for i: int in 8:
		t += 16
		var g: float = lerpf(gap, to_gap, float(i + 1) / 8.0)
		drag(0, center - Vector2(g * 0.5, 0.0), t)
		drag(1, center + Vector2(g * 0.5, 0.0), t)
		await still_frame()
	touch(0, center - Vector2(to_gap * 0.5, 0.0), false, t + 100)
	touch(1, center + Vector2(to_gap * 0.5, 0.0), false, t + 100)
