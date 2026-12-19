extends CounterWorldCase
## QA, 6D (test-plan AC-42.23, HF-18; ux §25.4, §25.5; architecture §17.7): the controls rule end to end. Touches go
## into the real World through the root viewport (HoldCase's helpers) with the touch classifier on the case's `ms`
## (T2's now_ms seam), so each edge lands exactly: 249 and 251 ms still, 9.5, 10.0 and 10.5 pt moved, 499 and
## 501 ms still on the jar and the lid. The UI's own taps (the handle, ✕, a bar button while hidden) go through
## Input.parse_input_event(), so touch-to-mouse emulation and the GUI's hit tests are the phone's.

const HOLD_PROPS: Array[StringName] = [&"bag_white_bread", &"bag_rye", &"jug", &"spoon"]
const DRAG_PROPS: Array[StringName] = [&"jar", &"lid"]


func test_hf_18_hold_props_turn_manual_at_250_ms_still_or_past_10_pt() -> void:
	if not await mount_feed():
		return
	for id: StringName in HOLD_PROPS:
		# [how, amount, manual?]
		var cases: Array[Array] = [[&"still", 249, false], [&"still", 251, true], [&"moved", 9.5, false],
			[&"moved", 10.0, false], [&"moved", 10.5, true]]
		for c: Array in cases:
			var tag: String = "%s %s %s" % [id, c[0], str(c[1])]
			# A held prop hovers and goes home after the release: press where it rests now.
			var p: Vector2 = await _rest_at(id)
			var from: int = order.size()
			if c[0] == &"still":
				await still_press(p, ms + 10, int(c[1]))
			else:
				await moved_press(p, ms + 10, Vector2(float(c[1]), 0.0))
			await _check_press(tag, id, bool(c[2]), from)
			await _show_again()


func test_hf_18_the_jar_and_the_lid_turn_manual_only_past_10_pt_and_tap_once_at_500_ms() -> void:
	if not await mount_feed():
		return
	for id: StringName in DRAG_PROPS:
		var p: Vector2 = at(id)
		# Moves: vertical, so the jar picks the band and the lid's twist (x only) never turns it.
		for c: Array in [[9.5, false], [10.0, false], [10.5, true]]:
			var from: int = order.size()
			await moved_press(p, ms + 10, Vector2(0.0, -float(c[0])))
			await _check_press("%s moved %s pt" % [id, str(c[0])], id, bool(c[1]), from)
			await _show_again()
			await frames(70)
		# A still 251 ms is no tap and never manual (only hold verbs turn at 250).
		var f251: int = order.size()
		await still_press(p, ms + 10, 251)
		check(rows(&"feed_manual", f251).is_empty() and rows(&"feed_tapped", f251).is_empty(),
			"%s still 251 ms: nothing (%s)" % [id, str(order.slice(f251))])
		# 499 ms still: nothing. 501 ms: one feed_tapped while the finger is down, and the controls stay.
		var f499: int = order.size()
		await still_press(p, ms + 10, 499)
		check(rows(&"feed_tapped", f499).is_empty() and rows(&"feed_manual", f499).is_empty(),
			"%s still 499 ms: nothing (%s)" % [id, str(order.slice(f499))])
		var f501: int = order.size()
		var t0: int = ms + 10
		touch(0, p, true, t0)
		await still_frame()
		ms = t0 + 501
		await still_frame(3)
		check_eq(rows(&"feed_tapped", f501).size(), 1, "%s still 501 ms: feed_tapped once while down" % id)
		touch(0, p, false, t0 + 520)
		await still_frame(2)
		check_eq(rows(&"feed_tapped", f501).size(), 1, "%s: the release adds no second tap" % id)
		check(rows(&"feed_manual", f501).is_empty(), "%s: a still hold never turns manual" % id)
		check(flow.controls_shown, "%s: a still hold never hides the controls" % id)


func test_hf_18_on_the_jar_the_first_10_pt_pick_the_verb() -> void:
	if not await mount_feed():
		return
	var p: Vector2 = at(&"jar")
	# [move, verb]: within 45 degrees of horizontal tips (45 exactly tips), steeper moves the band.
	for c: Array in [[Vector2(7.5, 7.5), FeedTouch.VERB_TIP], [Vector2(7.4, 7.6), FeedTouch.VERB_BAND],
			[Vector2(-10.5, 0.0), FeedTouch.VERB_TIP], [Vector2(0.0, 10.5), FeedTouch.VERB_BAND]]:
		var t0: int = ms + 10
		touch(0, p, true, t0)
		await still_frame()
		drag(0, p + c[0], t0 + 20)
		await still_frame()
		check_eq(world.hand_feed.touch.verb, c[1], "a first move of %s picks %s" % [str(c[0]), c[1]])
		touch(0, p + c[0], false, t0 + 40)
		await frames(40)
		await _show_again()


func test_hf_18_feed_manual_goes_out_once_before_the_first_op() -> void:
	if not await mount_feed():
		return
	if not check(await open_lid(), "the lid comes off by its assist"):
		return
	await frames(10)
	var from: int = order.size()
	var p: Vector2 = at(&"jug")
	var t0: int = ms + 10
	touch(0, p, true, t0)
	await still_frame()
	ms = t0 + 260
	await frames(90)
	touch(0, p, false, ms)
	await frames(30)
	var manual_rows: Array[Array] = rows(&"feed_manual", from)
	check_eq(manual_rows.size(), 2, "one feed_manual(true) and one (false): %s" % str(manual_rows))
	var i_on: int = order_index(&"feed_manual", true, from)
	var i_op: int = order_index(&"feed_op", null, from)
	check(i_on >= 0 and i_op > i_on, "feed_manual(true) comes before the gesture's first feed_op (%d, %d)" % [i_on, i_op])
	check(draft().water_g > 0.0, "the held jug poured water (%.2f g)" % draft().water_g)


func test_hf_18_showing_and_hiding_follow_touches_only() -> void:
	if not await mount_feed():
		return
	var start: Vector3 = pose()
	var from: int = order.size()
	# Shown: 10 s with no touch, then a 3D tap, never hide them.
	await _wait_real(10.0)
	check(flow.controls_shown and ui.counter.is_shown(), "10 s with no touch leaves them shown")
	tap(_counter(), ms + 10)
	await frames(10)
	check(flow.controls_shown, "a 3D tap while they show never hides them")
	# A manual gesture hides them over 180 ms with touch off at once, and shows the handle.
	await still_press(at(&"jug"), ms + 10, 251)
	check(not flow.controls_shown, "a manual gesture hides them")
	await frames(20)
	var counter: CounterControls = ui.counter
	check(not counter.box.visible or counter.box.modulate.a <= 0.01, "the controls are gone after the 180 ms hide")
	check(counter.handle.visible, "the handle shows while they hide")
	check(counter.plate.is_visible_in_tree() and counter.plate.close_button.is_visible_in_tree(),
		"the live plate and ✕ never hide")
	# Hidden: 10 s with no touch brings nothing back.
	await _wait_real(10.0)
	check(not flow.controls_shown, "10 s with no touch keeps them hidden")
	# Hidden controls take no touch: a tap where a bar button was (one the handle doesn't cover) is a 3D tap, and
	# it shows them.
	var water_pt: Vector2 = Vector2.INF
	for b: StringName in [&"water", &"pour_out", &"stir", &"flour"]:
		var c: Vector2 = counter.bar.button(b).get_global_rect().get_center()
		if not counter.handle.get_global_rect().grow(4.0).has_point(c):
			water_pt = c
			break
	if not check(water_pt != Vector2.INF, "a bar button clear of the handle"):
		return
	var key: Array = draft_key()
	var f_hidden: int = order.size()
	await _gui_tap(water_pt)
	await frames(10)
	check_eq(draft_key(), key, "a tap on a hidden bar button does nothing to the draft")
	check(not rows(&"feed_tapped", f_hidden).is_empty(), "it reaches the 3D view as a tap: %s" % str(order.slice(f_hidden)))
	check(flow.controls_shown, "a 3D tap brings them back")
	await frames(20)
	# The handle: hide again, then tap it.
	await still_press(at(&"jug"), ms + 10, 251)
	await frames(20)
	check(not flow.controls_shown, "hidden again")
	await _gui_tap(counter.handle.get_global_rect().get_center())
	await frames(10)
	check(flow.controls_shown, "a tap on the handle shows them")
	var now: Vector3 = pose()
	check(absf(now.x - start.x) <= HOME_DEG and absf(now.y - start.y) <= HOME_DEG and absf(now.z - start.z) <= HOME_ZOOM,
		"showing and hiding never move the camera: %s, then %s" % [str(start), str(now)])
	check(rows(&"jar_region_changed", from).is_empty(), "nor the jar region: %s" % str(rows(&"jar_region_changed", from)))


func test_hf_18_x_works_while_the_controls_are_hidden() -> void:
	if not await mount_feed():
		return
	await still_press(at(&"jug"), ms + 10, 251)
	await frames(20)
	if not check(not flow.controls_shown, "the controls hide"):
		return
	var x: Vector2 = ui.counter.plate.close_button.get_global_rect().get_center()
	await _gui_tap(x)
	var ended: bool = await until(func() -> bool: return flow.draft == null, 4.0)
	check(ended, "✕ ends the feed while the controls are hidden")
	check(order_index(&"hand_feed_ended", JarDraft.ENDING_CANCELED) >= 0, "as canceled: %s" % str(rows(&"hand_feed_ended")))


func test_hf_18_a_gesture_stops_a_running_assist_at_once() -> void:
	if not await mount_feed():
		return
	await _wait_real(0.3)
	ui.counter.left_pill.pressed.emit()
	if not check(await until(func() -> bool: return flow.is_assisting(), 2.0), "Do it for me starts the assist"):
		return
	await frames(10)
	var from: int = order.size()
	var p: Vector2 = at(&"spoon")
	var t0: int = ms + 10
	touch(0, p, true, t0)
	drag(0, p + Vector2(0.0, -12.0), t0 + 20)
	await still_frame()
	check(not rows(&"feed_manual", from).is_empty(), "the spoon turned manual")
	check(not flow.is_assisting(), "the assist stopped on the same frame")
	touch(0, p + Vector2(0.0, -12.0), false, t0 + 60)
	await frames(30)
	check(not flow.is_assisting(), "and stays stopped")


# ------------------------------------------------------------------ helpers

func _check_press(tag: String, id: StringName, want_manual: bool, from: int) -> void:
	await frames(2)
	var man: Array[Array] = rows(&"feed_manual", from)
	var taps: Array[Array] = rows(&"feed_tapped", from)
	if want_manual:
		check(man.size() == 2 and man[0][1] == true and man[1][1] == false,
			"%s: manual, one feed_manual(true) then (false): %s" % [tag, str(man)])
		check(taps.is_empty(), "%s: no tap: %s" % [tag, str(taps)])
		check(not flow.controls_shown, "%s: the controls hide" % tag)
	else:
		check(man.is_empty(), "%s: never manual: %s" % [tag, str(man)])
		check(taps.size() == 1 and taps[0][1] == id, "%s: one feed_tapped(%s): %s" % [tag, id, str(taps)])
		check(flow.controls_shown, "%s: the controls stay" % tag)


## Where `id` rests once it has stopped moving (up to 3 s): its rect's center, the same over 5 frames.
func _rest_at(id: StringName) -> Vector2:
	var last: Vector2 = at(id)
	var same: int = 0
	var t_end: int = Time.get_ticks_msec() + 3000
	while same < 5 and Time.get_ticks_msec() < t_end:
		await frames(1)
		var now: Vector2 = at(id)
		same = same + 1 if now.distance_to(last) < 0.01 else 0
		last = now
	return last


## Brings the controls back with a 3D tap on the counter when a case hid them.
func _show_again() -> void:
	if flow.controls_shown:
		return
	tap(_counter(), ms + 10)
	await frames(15)


## A point that picks the counter: just below the jar's rect, at the screen's middle.
func _counter() -> Vector2:
	var jar: Rect2 = world.prop_rect(&"jar")
	var w: float = float(tree.root.size.x)
	for x: float in [w * 0.5, 40.0, w - 40.0]:
		for dy: float in [20.0, 40.0]:
			var p := Vector2(x, jar.end.y + dy)
			if world.feed_target(p) == FeedTouch.COUNTER:
				return p
	return Vector2(w * 0.5, jar.end.y + 20.0)


## A finger tap through Input (touch, with the engine's mouse emulation), so the GUI hit-tests it as on a phone.
func _gui_tap(p: Vector2) -> void:
	ms += 10
	var down := InputEventScreenTouch.new()
	down.position = p
	down.pressed = true
	Input.parse_input_event(down)
	await frames(2)
	ms += 60
	var up := InputEventScreenTouch.new()
	up.position = p
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


## Real seconds with `ms` following them (the notes' and the flow's clock).
func _wait_real(s: float) -> void:
	await seconds(s)
