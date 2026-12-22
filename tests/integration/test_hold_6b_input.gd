extends HoldCase
## QA, Phase 6B: double taps, lid presses and STOP controls through the real viewport (test-plan AC-41.6,
## AC-41.6a, AC-41.12, HOLD-04, LID-02, EC-50; architecture §15.2, ux §23.2 and §23.6, D-099).
## Touches go in with Viewport.push_input, so GUI routing decides who sees them, as on a phone. Times come
## from the fake gesture clock (OrbitCamera.now_ms), so the 300 ms and 500 ms edges are exact. Positions are
## 1 pt inside or outside the view's own hit rects (jar_hit_rect(), lid_hit_rect(), lid_rest_hit_rect()).
## Headless, so these are routing and state checks, not frame numbers.

## A pair's outcome: the jar lifted, the camera went home (today's reset), or neither.
const LIFT: StringName = &"lift"
const RESET: StringName = &"reset"
const NONE: StringName = &"none"
## How far the camera is pitched away from home before each pair, so a reset is visible (pt of vertical drag,
## 12° of pitch). Vertical, because since the free turn (D-128, ux §26.8) a horizontal drag turns the jar and
## leaves the camera home; the vertical part still pitches it, before and after T2's change.
const AWAY_PT: float = 60.0
## 6C's feed sheet. Once T3's counter lands it is gone, and Feed opens the counter instead.
const FEED_SHEET: String = "res://src/ui/sheets/feed_sheet.gd"


## AC-41.6: the double tap table at its edges. Each pair starts with the jar on the counter and the camera
## pitched 12° from home. a and b are where the presses land, gap is from the first release to the second
## press, move_* is how far that finger slides, hold_* how long it stays down.
func test_ac41_6_double_tap_edges() -> void:
	if not await mount("at_peak", false):
		return
	world.set_reduce_motion(true)
	var cases: Array[Dictionary] = [
		{"name": "both at the center, 0 ms apart", "want": LIFT},
		{"name": "300 ms from release to press", "gap": 300, "want": LIFT},
		{"name": "301 ms from release to press", "gap": 301, "want": NONE},
		{"name": "250 ms gap, second tap 100 ms long (ux: release to press)", "gap": 250, "hold_b": 100, "want": LIFT},
		{"name": "first tap 500 ms long", "hold_a": 500, "want": LIFT},
		{"name": "second press 501 ms long is not a tap", "hold_b": 501, "want": NONE},
		{"name": "first tap slides 9.9 pt", "move_a": Vector2(9.9, 0.0), "hold_a": 60, "want": LIFT},
		{"name": "first tap slides 10.0 pt", "move_a": Vector2(10.0, 0.0), "hold_a": 60, "want": LIFT},
		{"name": "first tap slides 10.5 pt (a drag)", "move_a": Vector2(10.5, 0.0), "hold_a": 60, "want": NONE},
		{"name": "second tap slides 10.0 pt", "move_b": Vector2(0.0, 10.0), "hold_b": 60, "want": LIFT},
		{"name": "second tap slides 10.5 pt (a drag)", "move_b": Vector2(0.0, 10.5), "hold_b": 60, "want": NONE},
		{"name": "presses 24 pt apart", "b": "center+24", "want": LIFT},
		{"name": "presses 25 pt apart", "b": "center+25", "want": NONE},
		{"name": "both 1 pt inside the right edge", "a": "in_right", "b": "in_right", "want": LIFT},
		{"name": "first 1 pt inside the right edge, second 1 pt outside", "a": "in_right", "b": "out_right", "want": RESET},
		{"name": "first 1 pt outside the right edge, second 1 pt inside", "a": "out_right", "b": "in_right", "want": RESET},
		{"name": "both 1 pt inside the left edge", "a": "in_left", "b": "in_left", "want": LIFT},
		{"name": "both 1 pt outside the left edge", "a": "out_left", "b": "out_left", "want": RESET},
		{"name": "both 1 pt inside the bottom edge", "a": "in_bottom", "b": "in_bottom", "want": LIFT},
		{"name": "both 1 pt outside the bottom edge", "a": "out_bottom", "b": "out_bottom", "want": RESET},
		{"name": "both off the jar", "a": "off", "b": "off", "want": RESET},
	]
	for c: Dictionary in cases:
		var got: StringName = await _pair(c)
		check_eq(got, c["want"], "%s: %s" % [c["name"], got])
	check(bad_hold_steps().is_empty(), "every hold change was a legal one: " + ", ".join(bad_hold_steps()))


## AC-41.6 and HOLD-03's integration half: the lift fires on the second release, never on its press, and a
## double tap on the jar pokes once (the second tap sends no tap of its own).
func test_ac41_6_fires_on_the_second_release_and_pokes_once() -> void:
	if not await mount("at_peak", false):
		return
	var p: Vector2 = jar_rect().get_center()
	var t: int = ms + 1000
	var n0: int = order.size()
	tap(p, t)
	touch(0, p, true, t + 120)
	await frames(3)
	check(hold_states().is_empty(), "nothing lifts while the second finger is still down")
	touch(0, p, false, t + 160)
	await frames(2)
	var states: Array[StringName] = hold_states()
	check(not states.is_empty() and states[0] == &"lifting", "the second release lifts it: %s" % str(states))
	var pokes: int = 0
	for i: int in range(n0, order.size()):
		if order[i][0] == &"starter_tapped":
			pokes += 1
	check_eq(pokes, 1, "one poke for the pair (the first tap's)")
	check(await until(func() -> bool: return hold_state() == &"held", 2.0), "held after the lift")


## AC-41.6: while held, a double tap anywhere in 3D puts the jar back: on the jar, and at a far corner.
func test_ac41_6_held_double_tap_anywhere_puts_back() -> void:
	if not await mount("at_peak", false):
		return
	for where: String in ["on the jar", "the top left corner", "the bottom right corner"]:
		if not check(await lift(), "%s: held" % where):
			return
		var size: Vector2 = Vector2(tree.root.size)
		var p: Vector2 = jar_rect().get_center()
		if where == "the top left corner":
			p = Vector2(6.0, 6.0)
		elif where == "the bottom right corner":
			p = size - Vector2(6.0, 6.0)
		var h0: int = hold_log.size()
		ms += 1000
		var rel: int = tap(p, ms)
		tap(p, rel + 200)
		check(await until(func() -> bool: return hold_state() == &"on_counter", 2.0), "%s: back on the counter" % where)
		check(hold_states(h0).has(&"setting_down") or hold_states(h0).has(&"on_counter"),
			"%s: the put back was heard: %s" % [where, str(hold_states(h0))])


## HOLD-04: a tap then a drag within 300 ms is never a double tap, on the counter (it turns the jar since the free
## turn, D-128; it orbited before) or held (it turns). And tap, drag, tap is no double tap either: a drag's
## release breaks a pair (t2-view).
func test_hold_04_a_tap_then_a_drag_is_never_a_double_tap() -> void:
	if not await mount("at_peak", false):
		return
	var p: Vector2 = jar_rect().get_center()
	var yaw0: float = world.rig.yaw
	var turn0: float = _turn_deg()
	var t: int = ms + 1000
	tap(p, t)
	touch(0, p, true, t + 100)
	for i: int in 5:
		drag(0, p + Vector2(8.0 * (i + 1), 0.0), t + 110 + 10 * i)
	touch(0, p + Vector2(40.0, 0.0), false, t + 260)
	await frames(3)
	check(hold_states().is_empty(), "a tap then a drag never lifts: %s" % str(hold_states()))
	check(_swept_since(yaw0, turn0) > 5.0, "the drag turned the jar or orbited (yaw %.2f to %.2f, turn %.1f to %.1f)"
		% [yaw0, world.rig.yaw, turn0, _turn_deg()])
	# Tap, drag, tap: the first and last taps are 280 ms and 0 pt apart, with a drag between them.
	await frames(30)
	world.rig.go_home(false)
	await frames(2)
	p = jar_rect().get_center()
	t = ms + 1000
	tap(p, t)
	touch(1, p + Vector2(0.0, 60.0), true, t + 40)
	for i: int in 4:
		drag(1, p + Vector2(10.0 * (i + 1), 60.0), t + 50 + 10 * i)
	touch(1, p + Vector2(40.0, 60.0), false, t + 200)
	await frames(1)
	tap(p, t + 280)
	await frames(3)
	check(hold_states().is_empty(), "tap, drag, tap never lifts: %s" % str(hold_states()))
	# Held: a tap then a drag turns the jar and never puts it back.
	world.rig.go_home(false)
	if not check(await lift(), "held"):
		return
	var h0: int = hold_log.size()
	turn0 = _turn_deg()
	p = jar_rect().get_center()
	t = ms + 1000
	tap(p, t)
	touch(0, p, true, t + 100)
	for i: int in 5:
		drag(0, p + Vector2(10.0 * (i + 1), 0.0), t + 110 + 10 * i)
	touch(0, p + Vector2(50.0, 0.0), false, t + 260)
	await frames(3)
	check(hold_states(h0).is_empty() and hold_state() == &"held", "held, a tap then a drag never puts it back: %s" %
		str(hold_states(h0)))
	check(absf(_turn_deg() - turn0) > 10.0, "the drag turned the jar (%.1f to %.1f deg)" % [turn0, _turn_deg()])


## HOLD-04 and AC-41.6: a press on any STOP control never reaches the jar's gestures, two taps on one never
## lift or reset the camera, and a STOP tap between two jar taps breaks the pair (ux §23.2). The name block,
## the status pill, the gear, the 5 action bar buttons, the readings card and a toast on the main screen;
## the hold bar's 5 buttons while held; the "Put lid on" pill while the lid is off.
func test_hold_04_stop_controls_never_reach_the_jar() -> void:
	if not await mount("at_peak", true):
		return
	var main: Dictionary[String, Control] = {
		"name block": ui.hud.name_block, "status pill": ui.hud.status_pill, "gear": ui.hud.settings_button,
	}
	# 6D: Feed opens the counter (T3's HandFeedFlow), which hides the action bar and frames the jar for the feed
	# on purpose (HOLD-05). So Feed goes last, only its press is checked, and the counter is canceled after it.
	var counter_6d: bool = not FileAccess.file_exists(FEED_SHEET)
	var bar_ids: Array[StringName] = [&"smell", &"inspect", &"environment", &"journal"]
	if counter_6d:
		bar_ids.append(&"feed")
	else:
		bar_ids.push_front(&"feed")
	for id: StringName in bar_ids:
		main["bar " + String(id)] = ui.hud.bar_button(id)
	for label: String in main:
		await _check_stop(label, main[label], not (counter_6d and label == "bar feed"))
	if counter_6d:
		check(await until(func() -> bool: return ui.hud.bar_button(&"smell").is_visible_in_tree(), 3.0),
			"the action bar is back once the counter is canceled")
	# The readings card, then a toast.
	ui.hud.readings_pressed.emit()
	if check(await until(func() -> bool: return ui.card.is_shown(), 2.0), "the readings card shows"):
		await _check_stop("readings card", ui.card, true)
		ui.card.dismiss(true)
		await until(func() -> bool: return not ui.card.is_visible_in_tree(), 2.0)
	ui.toast.show_text(tr(&"REASON_MOLDY_LOCKED"))
	if check(await until(func() -> bool: return ui.toast.is_shown(), 2.0), "a toast shows"):
		await _check_stop("toast", ui.toast, false)
	# Held: the hold bar.
	if check(await lift(), "held") and check(await until(func() -> bool: return bool(ui.hud.call(&"is_holding")), 2.0),
			"the hold bar shows while held"):
		var bar: Object = ui.hud.get(&"hold_bar") as Object
		# A double tap on Farther, which is dimmed at 1x, never puts the jar back.
		var farther: Control = bar.call(&"button", &"zoom_out") as Control
		if farther != null:
			var h0: int = hold_log.size()
			var rel: int = tap(center_of(farther), ms + 1000)
			tap(center_of(farther), rel + 120)
			await frames(4)
			check(hold_states(h0).is_empty() and hold_state() == &"held",
				"a double tap on the hold bar never puts the jar back: %s, now %s" % [str(hold_states(h0)), hold_state()])
		# Each press is the button's, never the jar's. Put back goes last, because its press puts the jar back.
		for id: StringName in [&"turn_left", &"zoom_out", &"zoom_in", &"turn_right", &"put_back"]:
			var b: Control = bar.call(&"button", id) as Control
			if not check(b != null and b.is_visible_in_tree(), "hold bar %s is shown" % id):
				continue
			touch(0, center_of(b), true, ms + 1000)
			check(not world.rig.gestures.is_claimed(0), "hold bar %s: the press is not the jar's" % id)
			touch(0, center_of(b), false, ms + 40)
			await frames(2)
		check(await until(func() -> bool: return hold_state() == &"on_counter", 3.0), "Put back's press puts the jar back")
	# Lid off on an idle main screen: the "Put lid on" pill.
	if check(await open_lid(), "the lid is off"):
		var pill: Control = ui.hud.get(&"lid_pill") as Control
		if check(await until(func() -> bool: return pill.is_visible_in_tree(), 2.0), "the pill shows with the lid off"):
			touch(0, center_of(pill), true, ms + 1000)
			check(not world.rig.gestures.is_claimed(0), "lid pill: the press is not the jar's")
			touch(0, center_of(pill), false, ms + 40)
			await frames(2)


## AC-41.6a: one tap on the lid runs its assist once the double tap window has passed (it opens, and a tap
## on the resting lid closes it); two taps on the lid lift the jar and the assist never runs.
func test_ac41_6a_one_lid_tap_is_the_assist_two_lift() -> void:
	if not await mount("at_peak", false):
		return
	var lid: Rect2 = lid_rect()
	if not check(lid.has_area(), "the lid on the jar has a hit rect: %s" % str(lid)):
		return
	check(jar_rect().encloses(lid), "the jar's hit area holds the lid's (ux §23.2: glass, band and lid)")
	check(lid.size.x >= 60.0 and lid.size.y >= 60.0, "the lid's hit rect clears 60 x 60 pt: %s" % str(lid.size))
	world.set_reduce_motion(false)
	var l0: int = lid_log.size()
	var n0: int = order.size()
	tap(lid.get_center(), ms + 1000)
	await seconds(0.15)
	check(lid_changes(l0).is_empty(), "nothing yet 150 ms after the tap: %s" % str(lid_changes(l0)))
	check(await until(func() -> bool: return lid_state() == &"off", 3.0), "then the assist opens it")
	var opened: PackedStringArray = lid_changes(l0)
	check(not opened.is_empty() and opened[0] == "opening/assist", "the assist's own cause: %s" % str(opened))
	check(hold_states().is_empty(), "a single lid tap never lifts")
	# D-101: once the window closes the lid tap also sends starter_tapped(&"glass"), so it dismisses a card.
	check(order_index(&"starter_tapped", &"glass", n0) >= 0, "the lid tap tinks like the glass (D-101)")
	# D-101: the tap's assist is ux's 0.8 s trip (full motion), unlike a holder's 0.7 s.
	var trip: int = lid_trip_ms(&"opening", &"off", l0)
	check_between(float(trip), ASSIST_MS * 0.9, ASSIST_MS + SLACK_MS, "the assist's trip took %d ms" % trip)
	var rest: Rect2 = lid_rest_rect()
	if check(rest.has_area(), "the resting lid has a hit rect"):
		# From the home camera the resting lid's rect reaches over the jar's (the lid rests behind and right of
		# it), so architecture §15.2's "outside the jar's rect" doesn't hold. Where they overlap, the press goes
		# by the ray: test_lid_02_the_resting_lid_never_takes_a_press_on_the_glass. This tap is outside the jar's.
		check(not jar_rect().has_point(rest.get_center()), "the resting lid's center %s is outside the jar's rect %s"
			% [str(rest.get_center()), str(jar_rect())])
		check(rest.size.x >= 60.0 and rest.size.y >= 60.0, "the resting lid clears 60 x 60 pt: %s" % str(rest.size))
		var l1: int = lid_log.size()
		tap(rest.get_center(), ms + 1000)
		check(await until(func() -> bool: return lid_state() == &"on", 3.0), "a tap on the resting lid closes it")
		var closed: PackedStringArray = lid_changes(l1)
		check(not closed.is_empty() and closed[0] == "closing/assist", "closed by the assist: %s" % str(closed))
		trip = lid_trip_ms(&"closing", &"on", l1)
		check_between(float(trip), ASSIST_MS * 0.9, ASSIST_MS + SLACK_MS, "the closing assist took %d ms" % trip)
	# Two taps on the lid.
	await seconds(0.4)
	lid = lid_rect()
	var l2: int = lid_log.size()
	var rel: int = tap(lid.get_center(), ms + 1000)
	tap(lid.get_center() + Vector2(6.0, 0.0), rel + 150)
	check(await until(func() -> bool: return hold_state() == &"held", 2.0), "two taps on the lid lift the jar")
	await seconds(0.5)
	check(lid_changes(l2).is_empty(), "and the assist never ran: %s" % str(lid_changes(l2)))


## LID-02 and architecture §15.2: the resting lid's hit rect is its padded, projected box, and from the default
## camera it reaches over the jar's own rect (the lid rests behind and right of the jar, art's Spot_Lid). Where
## the ray meets the glass first (WorldView.hit_test), the press is the jar's: a tap pokes or tinks and never
## runs the lid's assist, and a drag orbits and never carries the lid.
func test_lid_02_the_resting_lid_never_takes_a_press_on_the_glass() -> void:
	if not await mount("at_peak", false):
		return
	world.set_reduce_motion(false)
	if not check(await open_lid(), "the lid is off"):
		return
	await seconds(0.3)
	var rest: Rect2 = lid_rest_rect()
	var both: Rect2 = jar_rect().intersection(rest)
	if not both.has_area():
		check(true, "the resting lid's rect %s is clear of the jar's %s" % [str(rest), str(jar_rect())])
		return
	var p: Vector2 = _glass_point_in(both)
	if not check(p.is_finite(), "a point in the overlap %s where the ray meets the glass first" % str(both)):
		return
	# A tap first: it never moves the camera on the counter, so the drag below starts from the same frame.
	var l0: int = lid_log.size()
	var n0: int = order.size()
	tap(p, ms + 1000)
	await seconds(1.2)
	check(lid_changes(l0).is_empty() and lid_state() == &"off",
		"a tap on the glass at %s (inside the resting lid's rect %s) leaves the lid alone: %s, now %s"
		% [str(p), str(rest), str(lid_changes(l0)), lid_state()])
	check(order_index(&"starter_tapped", null, n0) >= 0, "and pokes or tinks the jar")
	if lid_state() != &"off" and not check(await open_lid(), "the lid is off again"):
		return
	await seconds(0.3)
	rest = lid_rest_rect()
	both = jar_rect().intersection(rest)
	p = _glass_point_in(both)
	if not check(p.is_finite(), "a glass point in the overlap %s for the drag" % str(both)):
		return
	var l1: int = lid_log.size()
	var before: Vector3 = pose()
	var turn0: float = _turn_deg()
	swipe(p, Vector2(-120.0, 0.0))
	await seconds(0.6)
	check(lid_changes(l1).is_empty() and lid_state() == &"off",
		"a drag from the glass at %s (inside the resting lid's rect %s) never carries the lid: %s, now %s"
		% [str(p), str(rest), str(lid_changes(l1)), lid_state()])
	check(_swept_since(before.x, turn0) > 5.0, "the drag turns the jar or orbits: yaw %.1f to %.1f, turn %.1f to %.1f"
		% [before.x, pose().x, turn0, _turn_deg()])


## The point of `r` nearest its center where the screen ray meets the jar's glass or starter first, or INF.
## The ray is the rig's (OrbitCamera.ray_origin() and ray_normal(), D-102), the one World's taps use:
## Camera3D's own ray ignores the frame shift and lands about 34.5 pt off on the 17e.
func _glass_point_in(r: Rect2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var y: float = r.position.y + 4.0
	while y < r.end.y - 4.0:
		var x: float = r.position.x + 4.0
		while x < r.end.x - 4.0:
			var pt := Vector2(x, y)
			var origin: Vector3 = world.rig.call(&"ray_origin", pt)
			var dir: Vector3 = world.rig.call(&"ray_normal", pt)
			var hit: StringName = world.call(&"hit_test", origin, dir)
			if (hit == &"glass" or hit == &"starter") \
					and (not best.is_finite() or pt.distance_to(r.get_center()) < best.distance_to(r.get_center())):
				best = pt
			x += 6.0
		y += 6.0
	return best


## LID-02 and ux §23.8: a drag that starts on the lid twists it and never orbits, even after it leaves the
## lid; a drag that starts on the glass orbits and never twists; a drag from the resting lid carries it and
## never orbits. D-099: with holding refused, a lid press orbits and a lid tap tinks like the glass.
func test_lid_02_a_lid_drag_never_orbits() -> void:
	if not await mount("at_peak", false):
		return
	var lid: Rect2 = lid_rect()
	if not check(lid.has_area(), "the lid has a hit rect"):
		return
	var before: Vector3 = pose()
	var turn0: float = _turn_deg()
	var l0: int = lid_log.size()
	var p: Vector2 = lid.get_center()
	touch(0, p, true, ms + 1000)
	var far: bool = false
	for i: int in 20:
		var to: Vector2 = p + Vector2(10.0 * (i + 1), 6.0 * (i + 1))
		drag(0, to, ms + 16)
		far = far or not lid.has_point(to)
		await frames(1)
	touch(0, p + Vector2(200.0, 120.0), false, ms + 200)
	await frames(4)
	check(far, "the finger left the lid's rect")
	check_eq(pose(), before, "the camera never moved")
	check_eq(_turn_deg(), turn0, "and the jar never turned (a lid drag twists the lid, ux §26.8)")
	check(not lid_changes(l0).is_empty() and lid_changes(l0)[0] == "opening/player",
		"the drag twisted the lid: %s" % str(lid_changes(l0)))
	check(lid_state() != &"on", "a 200 pt twist leaves it partly unscrewed: %s" % lid_state())
	check(hold_states().is_empty(), "never lifted")
	emit(&"lid_requested", [false])
	check(await until(func() -> bool: return lid_state() == &"on", 3.0), "the pill's assist screws it back on")
	# A drag that starts on the glass under the lid orbits and never twists.
	var l1: int = lid_log.size()
	var glass := Vector2(jar_rect().get_center().x, jar_rect().end.y - 24.0)
	before = pose()
	turn0 = _turn_deg()
	swipe(glass, Vector2(120.0, 0.0))
	await frames(4)
	check(_swept_since(before.x, turn0) > 10.0, "a drag from the glass turns the jar or orbits (yaw %.2f to %.2f, turn "
		% [before.x, world.rig.yaw] + "%.1f to %.1f)" % [turn0, _turn_deg()])
	check(lid_changes(l1).is_empty() and lid_state() == &"on", "and never twists: %s" % str(lid_changes(l1)))
	world.rig.go_home(false)
	await frames(2)
	# The resting lid: a short carry goes back to its spot and never orbits.
	if check(await open_lid(), "the lid is off"):
		var rest: Rect2 = lid_rest_rect()
		before = pose()
		turn0 = _turn_deg()
		swipe(rest.get_center(), Vector2(-20.0, 0.0), 4)
		await seconds(0.6)
		check_eq(pose(), before, "a carry from the resting lid never orbits")
		check_eq(_turn_deg(), turn0, "or turns the jar")
		check_eq(lid_state(), &"off", "a short carry goes back to its spot")
		emit(&"lid_requested", [false])
		await until(func() -> bool: return lid_state() == &"on", 3.0)
	# D-099: holding refused, so lid gestures are off.
	emit(&"jar_hold_allowed", [false])
	await frames(2)
	lid = lid_rect()
	var l2: int = lid_log.size()
	before = pose()
	turn0 = _turn_deg()
	swipe(lid.get_center(), Vector2(100.0, 0.0))
	await frames(4)
	check(_swept_since(before.x, turn0) > 10.0, "refused: a lid drag turns the jar or orbits (yaw %.2f to %.2f, turn "
		% [before.x, world.rig.yaw] + "%.1f to %.1f)" % [turn0, _turn_deg()])
	world.rig.go_home(false)
	await frames(2)
	var n0: int = order.size()
	tap(lid_rect().get_center(), ms + 1000)
	await seconds(0.5)
	check(lid_changes(l2).is_empty() and lid_state() == &"on", "refused: the lid never moves: %s" % str(lid_changes(l2)))
	check(order_index(&"starter_tapped", &"glass", n0) >= 0, "refused: a lid tap tinks like the glass")


## AC-41.12: a double tap on the jar while holding is refused does today's camera reset, and lifts again once
## it's allowed.
func test_ac41_12_a_refused_lift_resets_the_camera() -> void:
	if not await mount("at_peak", false):
		return
	world.set_reduce_motion(true)
	emit(&"jar_hold_allowed", [false])
	await frames(2)
	check_eq(await _pair({}), RESET, "refused: a double tap on the jar resets the camera")
	emit(&"jar_hold_allowed", [true])
	await frames(2)
	check_eq(await _pair({}), LIFT, "allowed again: it lifts")


## EC-50: 20 double taps on the jar as fast as allowed (each pair 301 ms after the last), with full motion,
## so most land mid-lift or mid set-down. Every change is legal, the view's state always matches what it
## last said, it ends at rest, and the sim never moves (BT-20).
func test_ec50_twenty_fast_double_taps() -> void:
	if not await mount("at_peak", false):
		return
	var starter0: Dictionary = session.get_starter().to_dict()
	var journal0: int = session.get_journal().size()
	var rest: Transform3D = world.jar.global_transform
	var p: Vector2 = jar_rect().get_center()
	var t: int = ms + 1000
	var mismatches: PackedStringArray = PackedStringArray()
	for i: int in 20:
		var rel: int = tap(p, t)
		tap(p, rel + 100)
		t = rel + 100 + 301
		await frames(2)
		if not hold_log.is_empty() and StringName(hold_log[-1]["state"]) != hold_state():
			mismatches.append("pair %d: view %s, last said %s" % [i, hold_state(), hold_log[-1]["state"]])
	check(mismatches.is_empty(), "the view matched its last word after every pair: " + "; ".join(mismatches))
	check(await until(func() -> bool: return hold_state() == &"on_counter" or hold_state() == &"held", 3.0),
		"it ends at rest, not mid-animation: %s" % hold_state())
	check(bad_hold_steps().is_empty(), "every change was legal: " + ", ".join(bad_hold_steps()))
	check(hold_states().count(&"lifting") >= 2, "it lifted more than once: %s" % str(hold_states()))
	if hold_state() == &"held":
		await put_back()
	var off: Vector2 = off_by(world.jar.global_transform, rest)
	check(off.x <= LAND_POS_M and off.y <= LAND_BASIS, "back where it was (%.5f m, basis %.5f)" % [off.x, off.y])
	check(TestCase.values_equal(session.get_starter().to_dict(), starter0), "the starter never changed")
	check_eq(session.get_journal().size(), journal0, "no journal line")


# ------------------------------------------------------------------ helpers

## Runs one pair from case `c` and returns LIFT, RESET or NONE. Puts the jar back afterward.
func _pair(c: Dictionary) -> StringName:
	await _turn_away()
	var r: Rect2 = jar_rect()
	var a: Vector2 = _where(String(c.get("a", "center")), r)
	var b: Vector2 = _where(String(c.get("b", "center")), r)
	var move_a: Vector2 = c.get("move_a", Vector2.ZERO)
	var move_b: Vector2 = c.get("move_b", Vector2.ZERO)
	var hold_a: int = c.get("hold_a", 0)
	var hold_b: int = c.get("hold_b", 0)
	var gap: int = c.get("gap", 0)
	var h0: int = hold_log.size()
	var rel: int = tap(a, ms + 2000, move_a, hold_a)
	tap(b, rel + gap, move_b, hold_b)
	await frames(3)
	var states: Array[StringName] = hold_states(h0)
	if states.has(&"lifting") or states.has(&"held"):
		await until(func() -> bool: return hold_state() == &"held", 2.0)
		await put_back()
		return LIFT
	await seconds(0.5)
	return RESET if at_home() else NONE


## The camera pitched AWAY_PT of vertical drag from home, at rest (no inertia).
func _turn_away() -> void:
	world.rig.go_home(false)
	await frames(2)
	swipe(off_jar(), Vector2(0.0, AWAY_PT))
	await frames(3)
	world.rig.stop_inertia()
	await frames(1)


func _where(spec: String, r: Rect2) -> Vector2:
	var c: Vector2 = r.get_center()
	match spec:
		"center+24":
			return c + Vector2(24.0, 0.0)
		"center+25":
			return c + Vector2(25.0, 0.0)
		"in_right":
			return Vector2(r.end.x - 1.0, c.y)
		"out_right":
			return Vector2(r.end.x + 1.0, c.y)
		"in_left":
			return Vector2(r.position.x + 1.0, c.y)
		"out_left":
			return Vector2(r.position.x - 1.0, c.y)
		"in_bottom":
			return Vector2(c.x, r.end.y - 1.0)
		"out_bottom":
			return Vector2(c.x, r.end.y + 1.0)
		"off":
			return off_jar()
	return c


## How far one-finger drags moved the view since (yaw0, turn0): the camera's yaw before the free turn, the jar's
## turn (wrapped) after it (D-128, ux §26.8, architecture §18.7).
func _swept_since(yaw0: float, turn0: float) -> float:
	return absf(world.rig.yaw - yaw0) + absf(wrapf(_turn_deg() - turn0, -180.0, 180.0))


## The jar's turn in degrees, read from the view's JarHold.
func _turn_deg() -> float:
	var h: Object = world.get(&"hold") as Object
	return float(h.get(&"turn_deg")) if h != null else 0.0


## One STOP control: its press is never the jar's; with `pairs`, two taps on it never lift or reset the
## camera, and a tap on it between two jar taps breaks the pair.
func _check_stop(label: String, c: Control, pairs: bool) -> void:
	if not check(c != null and c.is_visible_in_tree(), "%s is shown" % label):
		return
	var at: Vector2 = center_of(c)
	touch(0, at, true, ms + 1000)
	check(not world.rig.gestures.is_claimed(0), "%s: the press is not the jar's" % label)
	touch(0, at, false, ms + 40)
	await frames(2)
	_close_anything()
	await frames(2)
	if not pairs:
		return
	await _turn_away()
	var away: Vector3 = pose()
	var h0: int = hold_log.size()
	var rel: int = tap(at, ms + 1000)
	tap(at, rel + 120)
	await frames(3)
	_close_anything()
	await seconds(0.4)
	check(hold_states(h0).is_empty(), "%s: two taps on it never lift" % label)
	check(pose().distance_to(away) < 0.5, "%s: two taps on it never reset the camera (%s to %s)" % [label,
		str(away), str(pose())])
	# Jar, this control, jar: each a frame apart, all within 300 ms and 24 pt for the two jar taps.
	await _turn_away()
	away = pose()
	var jar: Vector2 = jar_rect().get_center()
	var t: int = ms + 1000
	tap(jar, t)
	await frames(1)
	tap(at, t + 80)
	await frames(1)
	tap(jar, t + 160)
	await frames(3)
	_close_anything()
	await seconds(0.4)
	check(hold_states(h0).is_empty(), "%s between two jar taps: no lift (it breaks the pair, ux §23.2)" % label)
	check(pose().distance_to(away) < 0.5, "%s between two jar taps: no camera reset (%s to %s)" % [label,
		str(away), str(pose())])


## A touch on a bar button may still open its sheet on some engine paths; close whatever opened so the next
## check starts on the main screen. In 6D a tap on Feed opens the counter instead of a sheet: cancel it (the ✕).
func _close_anything() -> void:
	if ui == null:
		return
	if ui.sheets.has_open_sheet():
		ui.sheets.close_current()
	var flow: Object = ui.get(&"hand_flow") as Object
	if flow != null and flow.has_method(&"is_active") and bool(flow.call(&"is_active")):
		flow.call(&"cancel")
