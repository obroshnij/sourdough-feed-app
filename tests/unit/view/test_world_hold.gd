extends TestCase
## 6B at World level (architecture §15, D-089, D-099, D-101):
## - HOLD-02: hit_test() works in jar space. A ray that meets the jar on the counter misses it once it's
##   lifted and turned, and the same ray moved with the jar meets it again. The `lid` and `lid_rest` answers.
## - HOLD-03: the double tap. Both presses in the jar's rect (8 pt pad included) lift it, one press outside
##   is the camera reset, held it puts back from anywhere, a set-down re-lifts. The first tap pokes once and
##   the second sends no tap. During orbit inertia the first press stops the camera and the second lifts,
##   each judged by the rect at its own press. (A hand feed ignoring it waits for 6C.)
## - HOLD-06: APPLICATION_PAUSED snaps the jar down and the lid on with no sound; FOCUS_OUT changes nothing.
## - D-104: a lift and a put-back each send one Bus.feedback (jar_lift, jar_set_down), also under reduce
##   motion; a refused lift, a turnaround and a pause send no extra one.
## - HOLD-07: zoom to a point. P stays under 0.5 px over a pinch, the camera never comes closer than
##   CLOSE_M (also when the pinch misses the jar), and the target stays in the jar's box.
## - LID-01's World refusals: a lid tap assists after the double tap window and sends starter_tapped(glass);
##   held, a sheet or T3's jar_hold_allowed(false) take the lid gestures away; mold rattles a locked lid.
## World, camera, audio and pops are stepped by hand with fixed deltas, and the gestures read a fake clock.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
## The home jar region on a 390 x 844 pt screen (the layout matrix's 17e region, 100% text).
const REGION: Rect2 = Rect2(0.0, 191.0, 390.0, 531.0)
const SCREEN_H_PT: float = 844.0

var world: WorldView = null
## The test runner's root viewport is not phone sized, so World draws into a 390 x 844 SubViewport.
var vp: SubViewport = null
var started: Array[String] = []
var taps: Array[StringName] = []
var holds: Array[StringName] = []
var feedback: Array[StringName] = []
var _ms: int = 100000


func before_each() -> void:
	await U.tree_ready()
	var bus: Node = _bus()
	bus.connect(&"starter_tapped", _on_starter_tapped)
	bus.connect(&"jar_hold_changed", _on_jar_hold_changed)
	bus.connect(&"feedback", _on_feedback)


func after_each() -> void:
	var bus: Node = _bus()
	bus.disconnect(&"starter_tapped", _on_starter_tapped)
	bus.disconnect(&"jar_hold_changed", _on_jar_hold_changed)
	bus.disconnect(&"feedback", _on_feedback)
	if vp != null:
		vp.free()
		vp = null
		world = null


func _bus() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node(^"Bus")


func _on_starter_tapped(where: StringName) -> void:
	taps.append(where)


func _on_jar_hold_changed(state: StringName) -> void:
	holds.append(state)


func _on_feedback(moment: StringName) -> void:
	feedback.append(moment)


func _count_feedback(moment: StringName) -> int:
	return feedback.count(moment)


func _on_voice(file: String) -> void:
	started.append(file)


## A fresh World at the home frame, showing at_peak, with the gestures on the fake clock.
func _new_world(p: VisualParams = null) -> void:
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = SCREEN_H_PT
	vp = SubViewport.new()
	vp.size = Vector2i(390, 844)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	vp.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	world.set_visuals(p if p != null else StateLooks.look_for(&"at_peak"))
	world.rig.now_ms = func() -> int: return _ms
	world.rig.set_jar_region(REGION, SCREEN_H_PT)
	world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_dist, world.rig.home_target)
	_frame()
	started.clear()
	taps.clear()
	holds.clear()
	feedback.clear()
	world.audio.voice_started.connect(_on_voice)


func _frame(dt: float = DT) -> void:
	_ms += int(round(dt * 1000.0))
	world._process(dt)
	world.rig._process(dt)
	world.jar.pops.advance(dt)
	world.audio._process(dt)


func _frames(seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		_frame()


## A tap at `pos` (viewport units): the press through the rig's router, the release 60 ms later.
func _tap(pos: Vector2) -> void:
	world.rig.press(0, pos)
	_ms += 60
	world.rig.gestures.release(0, pos * world.rig.pt_per_unit(), _ms)


## Two taps 120 ms apart: a double tap when they are within 24 pt.
func _double(a: Vector2, b: Vector2) -> void:
	_tap(a)
	_ms += 120
	_tap(b)


func _lift() -> void:
	world._on_hold_requested(true)
	_frames(JarHold.LIFT_S + 0.1)


# ------------------------------------------------------------------ HOLD-02

func test_hold_02_hit_test_works_in_jar_space_lifted_and_turned() -> void:
	_new_world()
	# Level, from the side, 20 mm up: through the starter on the counter, under the lifted jar's foot.
	var o := Vector3(-1.0, 0.02, 0.0)
	var d := Vector3.RIGHT
	check_eq(world.hit_test(o, d), &"starter", "on the counter the side ray meets the starter")
	_lift()
	world.hold.drag_turn(90.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	check_close(world.hold.turn_deg, 90.0, 0.0, 1e-4, "turned 90 degrees")
	var moved: Vector3 = world.jar.global_transform.origin
	check(moved.y > 0.03, "the jar is lifted (%.3f m)" % moved.y)
	check_eq(world.hit_test(o, d), &"", "the same ray at the old place misses the lifted jar")
	check_eq(world.hit_point(o, d), Vector3.INF, "and hit_point reports a miss")
	var o2: Vector3 = o + moved
	check_eq(world.hit_test(o2, d), &"starter", "the ray moved with the jar meets the starter again")
	var p: Vector3 = world.hit_point(o2, d)
	check(p.is_finite(), "hit_point finds the glass")
	var local: Vector3 = world.jar.global_transform.affine_inverse() * p
	check_close(Vector2(local.x, local.z).length(), JarGeometry.OUTER_RADIUS_M, 0.0, 1e-4,
			"hit_point is on the glass's outside (r %.4f m)" % Vector2(local.x, local.z).length())
	# From above, down the jar's axis: the lid while it's on, wherever the jar is.
	var down := Vector3.DOWN
	check_eq(world.hit_test(moved + Vector3(0.0, 1.0, 0.0), down), &"lid", "down the held jar's axis: the lid")


func test_hold_02_lid_and_lid_rest() -> void:
	_new_world()
	var spot: Vector3 = world.jar.lid_spot.origin
	var above_spot: Vector3 = spot + Vector3(0.0, 1.0, 0.0)
	check_eq(world.hit_test(Vector3(0.0, 1.0, 0.0), Vector3.DOWN), &"lid", "the lid on the jar")
	check_eq(world.hit_test(above_spot, Vector3.DOWN), &"", "nothing on Spot_Lid while the lid is on")
	world.lid.reduce_motion = true
	world.lid.assist(true)
	_frame()
	check(world.lid.at_rest(), "the lid rests on its spot")
	check_eq(world.hit_test(above_spot, Vector3.DOWN), &"lid_rest", "the resting lid")
	check_eq(world.hit_test(Vector3(0.0, 1.0, 0.0), Vector3.DOWN), &"starter", "down the open jar: the starter")
	# The glass wins where it is in front of the resting lid (QA-P6-23): a ray through the jar's axis at
	# 16 mm, on to the lid's spot.
	var low := Vector3(0.0, 0.016, 0.0)
	var to_spot := Vector3(spot.x, 0.016, spot.z)
	var from_front: Vector3 = low + (low - to_spot) * 4.0
	var dir: Vector3 = (to_spot - from_front).normalized()
	check_eq(world.hit_test(to_spot + dir * 0.06, -dir), &"lid_rest", "from behind, the same line meets the lid first")
	check_eq(world.hit_test(from_front, dir), &"starter", "from the front it meets the jar first")


# ------------------------------------------------------------------ HOLD-03

func test_hold_03_both_presses_in_the_rect_lift_and_the_first_tap_pokes_once() -> void:
	_new_world()
	var rect: Rect2 = world.jar_hit_rect()
	var c: Vector2 = rect.get_center()
	_double(c, c + Vector2(4.0, 2.0))
	check_eq(taps.size(), 1, "the first tap pokes at once, the second sends no tap")
	check_eq(world.hold.state, JarHold.LIFTING, "both presses on the jar: it lifts")
	check_eq(holds, [JarHold.LIFTING] as Array[StringName], "Bus.jar_hold_changed(lifting)")
	_frames(JarHold.LIFT_S + 0.1)
	check(world.is_held(), "held after the lift")


func test_hold_03_the_8_pt_pad_counts_and_one_press_outside_is_the_camera_reset() -> void:
	_new_world()
	var rect: Rect2 = world.jar_hit_rect()
	var pad_in := Vector2(rect.position.x + 3.0, rect.get_center().y)
	var outside := Vector2(rect.position.x - 9.0, rect.get_center().y)
	_double(pad_in, pad_in + Vector2(0.0, 6.0))
	check_eq(world.hold.state, JarHold.LIFTING, "both presses in the 8 pt pad: it lifts")
	world._snap_down(false)
	world.rig.set_pose(OrbitCamera.HOME_YAW + 40.0, 20.0, world.rig.home_dist, world.rig.home_target)
	_frame()
	rect = world.jar_hit_rect()
	pad_in = Vector2(rect.position.x + 3.0, rect.get_center().y)
	outside = Vector2(rect.position.x - 9.0, rect.get_center().y)
	_ms += 1000
	_double(pad_in, outside)
	check(world.hold.is_on_counter() and not world.hold.is_moving(), "one press outside: no lift")
	check(world.rig.is_animating(), "the camera reset starts")
	_frames(1.0)
	check_close(world.rig.yaw, OrbitCamera.HOME_YAW, 0.0, 0.01, "back at the home yaw")
	_ms += 1000
	_double(outside, pad_in)
	check(world.hold.is_on_counter(), "the first press outside: no lift either")


func test_hold_03_held_puts_back_from_anywhere_and_a_set_down_re_lifts() -> void:
	_new_world()
	_lift()
	check(world.is_held(), "held")
	_ms += 1000
	_double(Vector2(30.0, 820.0), Vector2(34.0, 818.0))
	check_eq(world.hold.state, JarHold.SETTING_DOWN, "a double tap anywhere puts it back")
	_frames(0.1)
	var c: Vector2 = world.jar_hit_rect().get_center()
	_ms += 1000
	_double(c, c)
	check_eq(world.hold.state, JarHold.LIFTING, "a double tap on the jar mid set-down lifts it again")
	_frames(JarHold.LIFT_S)
	_ms += 1000
	_double(c, c)
	_frames(JarHold.SET_DOWN_S + 0.1)
	check(world.hold.is_on_counter(), "put back")
	world._on_hold_allowed(false)
	c = world.jar_hit_rect().get_center()
	_ms += 1000
	_double(c, c)
	check(world.hold.is_on_counter(), "T3's jar_hold_allowed(false): both presses on the jar don't lift")


## §18.7: the free turn's inertia is the jar's now (JarHold), so a press stops the jar's spin.
func test_hold_03_a_press_during_turn_inertia_stops_the_jar_and_the_second_lifts() -> void:
	_new_world()
	world.hold.release_turn(480.0)
	var turn0: float = world.hold.turn_deg
	_frames(0.1)
	check(absf(world.hold.turn_deg - turn0) > 1.0, "the jar coasts (%.1f degrees)" % (world.hold.turn_deg - turn0))
	var first: Rect2 = world.jar_hit_rect()
	var c: Vector2 = first.get_center()
	world.rig.press(0, c)
	check_eq(world.hold.turn_vel_deg_s, 0.0, "the first press stops the jar's spin")
	_ms += 60
	world.rig.gestures.release(0, c * world.rig.pt_per_unit(), _ms)
	var turn_stop: float = world.hold.turn_deg
	_frames(0.1)
	check_close(world.hold.turn_deg, turn_stop, 0.0, 1e-6, "the jar stays still between the presses")
	check_eq(world.rig.yaw, OrbitCamera.HOME_YAW, "the camera never turned")
	var second: Rect2 = world.jar_hit_rect()
	check(second.has_point(c), "the second press is judged by its own frame's rect")
	world.rig.press(0, c + Vector2(3.0, 0.0))
	_ms += 60
	world.rig.gestures.release(0, (c + Vector2(3.0, 0.0)) * world.rig.pt_per_unit(), _ms)
	check_eq(world.hold.state, JarHold.LIFTING, "and it lifts")


# ------------------------------------------------------------------ D-104: the lift and landing haptics

func test_d104_a_lift_and_a_put_back_each_send_one_haptic_and_a_pause_none() -> void:
	_new_world()
	world._on_hold_allowed(false)
	world._on_hold_requested(true)
	_frames(0.1)
	check(world.hold.is_on_counter(), "a refused lift stays on the counter")
	check_eq(feedback.size(), 0, "and sends no haptic (%s)" % [feedback])
	world._on_hold_allowed(true)
	_lift()
	check_eq(_count_feedback(WorldView.FEEDBACK_LIFT), 1, "one jar_lift for the lift (%s)" % [feedback])
	check_eq(_count_feedback(WorldView.FEEDBACK_SET_DOWN), 0, "no jar_set_down yet")
	world._on_hold_requested(false)
	check_eq(_count_feedback(WorldView.FEEDBACK_SET_DOWN), 0, "none as the set-down starts")
	_frames(JarHold.SET_DOWN_S + 0.1)
	check(world.hold.is_on_counter(), "back on the counter")
	check_eq(_count_feedback(WorldView.FEEDBACK_SET_DOWN), 1, "one jar_set_down as it lands (%s)" % [feedback])
	check_eq(_count_feedback(WorldView.FEEDBACK_LIFT), 1, "still one jar_lift")
	# A lift turned around mid-way lands without a second lift haptic.
	feedback.clear()
	world._on_hold_requested(true)
	_frames(JarHold.LIFT_S * 0.5)
	world._on_hold_requested(false)
	_frames(JarHold.SET_DOWN_S + 0.1)
	check_eq(feedback, [WorldView.FEEDBACK_LIFT, WorldView.FEEDBACK_SET_DOWN] as Array[StringName],
			"turned around mid-lift: one each")
	# The pause snaps down with no haptic.
	_lift()
	feedback.clear()
	world.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_frames(0.1)
	check(world.hold.is_on_counter(), "PAUSED: on the counter")
	check_eq(feedback.size(), 0, "a pause sends no haptic (%s)" % [feedback])


func test_d104_reduce_motion_still_sends_one_of_each() -> void:
	_new_world()
	world.set_reduce_motion(true)
	world._on_hold_requested(true)
	_frame()
	check(world.is_held(), "held at once")
	world._on_hold_requested(false)
	_frame()
	check(world.hold.is_on_counter(), "back at once")
	check_eq(feedback, [WorldView.FEEDBACK_LIFT, WorldView.FEEDBACK_SET_DOWN] as Array[StringName],
			"one jar_lift and one jar_set_down (%s)" % [feedback])


# ------------------------------------------------------------------ HOLD-06

func test_hold_06_paused_snaps_the_jar_down_and_the_lid_on_and_focus_out_does_nothing() -> void:
	_new_world()
	world.lid.reduce_motion = true
	world.lid.assist(true)
	_frame()
	_lift()
	check(world.is_held() and world.is_lid_off(), "held with the lid off")
	world.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_frame()
	check(world.is_held() and world.is_lid_off(), "FOCUS_OUT changes nothing")
	started.clear()
	holds.clear()
	world.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(world.hold.is_on_counter() and not world.hold.is_moving(), "PAUSED: on the counter at once")
	check(world.lid.on_jar() and not world.is_lid_off(), "and the lid on")
	check(world.lid.holders.is_empty(), "every lid holder cleared")
	check(not world.rig.held_mode, "the camera left the held framing")
	check(world.jar.global_transform.origin.is_equal_approx(Vector3.ZERO), "the jar on its spot")
	check_eq(holds, [JarHold.ON_COUNTER] as Array[StringName], "straight to on_counter, no setting_down")
	_frame()
	check_eq(started.size(), 0, "no sound (%s)" % [started])


# ------------------------------------------------------------------ HOLD-07

## Taps, the look point and the zoom's P all start from the rig's screen ray. Camera3D.project_ray_normal
## ignores the frame shift's frustum offset (Godot 4.7.2), so the rig unprojects through the projection.
func test_hold_07_the_screen_ray_follows_the_frame_shift() -> void:
	_new_world()
	var cam: Camera3D = world.rig.camera
	check(absf(cam.frustum_offset.y) > 0.0, "the home region shifts the frustum")
	var worst: float = 0.0
	for pos: Vector2 in [Vector2(195.0, 456.0), Vector2(20.0, 30.0), Vector2(370.0, 800.0), Vector2(100.0, 300.0)]:
		var o: Vector3 = world.rig.ray_origin(pos)
		var d: Vector3 = world.rig.ray_normal(pos)
		worst = maxf(worst, cam.unproject_position(o + d * 0.5).distance_to(pos))
	check(worst < 0.5, "the ray lands under the finger (worst %.3f px)" % worst)
	var c := Vector2(195.0, 456.0)
	var engine_off: float = cam.unproject_position(cam.project_ray_origin(c) + cam.project_ray_normal(c) * 0.5).distance_to(c)
	check(engine_off > 1.0, "Camera3D's own ray is off by the shift here (%.1f px), which is why the rig has one" % engine_off)


func test_hold_07_a_pinch_keeps_its_point_under_the_fingers_and_stops_at_close_m() -> void:
	_new_world()
	_lift()
	var cam: Camera3D = world.rig.camera
	var pos: Vector2 = world.jar_hit_rect().get_center() + Vector2(20.0, 40.0)
	var p: Vector3 = world._pick_point(pos)
	check(p.is_finite(), "the pinch is on the jar")
	var worst: float = 0.0
	var steps: int = 0
	while world.rig.zoom < OrbitCamera.HELD_ZOOM_MAX - 1e-3 and steps < 60:
		var z0: float = world.rig.zoom
		world.rig._held_zoom_at(1.05, pos, true)
		world.rig.apply_pose()
		steps += 1
		worst = maxf(worst, cam.unproject_position(p).distance_to(pos))
		check(world.rig.close_distance(world.rig.camera_position()) >= OrbitCamera.CLOSE_M - 1e-4,
				"never closer than CLOSE_M (step %d)" % steps)
		if absf(world.rig.zoom - z0) < 1e-6:
			break
	check(worst < 0.5, "P stays put on screen (worst %.3f px over %d steps, at %.2fx)" % [worst, steps, world.rig.zoom])
	check(world.rig.zoom > 1.5, "it zoomed in (%.2fx)" % world.rig.zoom)
	var t: Vector3 = world.rig.target
	check(world.rig._clamped_to_jar(t).is_equal_approx(t), "the target is in the jar's box")


func test_hold_07_close_m_holds_when_the_pinch_misses_the_jar_and_after_a_pan() -> void:
	_new_world()
	_lift()
	var corner := Vector2(8.0, 8.0)
	check(not world._pick_point(corner).is_finite(), "a pinch in the corner misses the jar")
	for i: int in 80:
		world.rig._held_zoom_at(1.1, corner, true)
		world.rig.apply_pose()
		check(world.rig.close_distance(world.rig.camera_position()) >= OrbitCamera.CLOSE_M - 1e-4,
				"never closer than CLOSE_M (step %d)" % i)
	for delta: Vector2 in [Vector2(600.0, 0.0), Vector2(0.0, -900.0), Vector2(-1500.0, 1500.0)]:
		world.rig._held_pan(delta)
		world.rig.apply_pose()
		var t: Vector3 = world.rig.target
		check(world.rig._clamped_to_jar(t).is_equal_approx(t), "the target stays in the jar's box after a pan %s" % delta)
		check(world.rig.close_distance(world.rig.camera_position()) >= OrbitCamera.CLOSE_M - 1e-4,
				"and the camera CLOSE_M out")


# ------------------------------------------------------------------ LID-01, World's part

func test_lid_01_a_lid_tap_assists_after_the_double_tap_window() -> void:
	_new_world()
	var r: Rect2 = world.lid_hit_rect()
	check(r.has_area(), "the seated lid has a hit rect")
	var c: Vector2 = r.get_center()
	world.rig.press(0, c)
	check_eq(world.rig.route, OrbitCamera.ROUTE_LID_TWIST, "a press on the lid twists, never orbits")
	_ms += 60
	world.rig.gestures.release(0, c * world.rig.pt_per_unit(), _ms)
	_frame()
	check_eq(taps.size(), 0, "no starter_tapped inside the double tap window")
	check(world.lid.on_jar() and not world.lid.is_animating(), "and no assist yet")
	_frames(TouchGestures.DOUBLE_TAP_MS / 1000.0)
	check_eq(taps, [&"glass"] as Array[StringName], "after it: starter_tapped(glass), once")
	check(world.lid.is_animating(), "and the assist opens the lid")
	_frames(JarLid.ASSIST_S + 0.1)
	check(world.lid.at_rest(), "the lid rests on its spot")
	var rest: Rect2 = world.lid_rest_hit_rect()
	check(rest.has_area(), "the resting lid has a hit rect")
	check(not world.lid_hit_rect().has_area(), "and the jar's lid rect is gone")


func test_lid_01_held_sheets_and_jar_hold_allowed_take_the_lid_gestures_away() -> void:
	_new_world()
	var c: Vector2 = world.lid_hit_rect().get_center()
	check_eq(world._route_press(c), OrbitCamera.ROUTE_LID_TWIST, "on the counter: the lid")
	world._on_sheet_opened(&"inspect")
	check_eq(world._route_press(c), OrbitCamera.ROUTE_ORBIT, "a sheet open: no lid gesture")
	world._on_sheet_closed(&"inspect")
	world._on_hold_allowed(false)
	check_eq(world._route_press(c), OrbitCamera.ROUTE_ORBIT, "jar_hold_allowed(false): no lid gesture")
	world._on_hold_allowed(true)
	check_eq(world._route_press(c), OrbitCamera.ROUTE_LID_TWIST, "allowed again: the lid")
	_lift()
	c = world.lid_hit_rect().get_center()
	check_eq(world._route_press(c), OrbitCamera.ROUTE_HELD, "held: the press turns the jar, never the lid")


func test_lid_01_mold_locks_the_lid_and_a_tap_rattles_it() -> void:
	var p: VisualParams = StateLooks.look_for(&"at_peak")
	p.mold = 1.0
	_new_world(p)
	_frame()
	check(world.lid.locked, "mold locks the lid")
	var c: Vector2 = world.lid_hit_rect().get_center()
	_tap(c)
	_frames(TouchGestures.DOUBLE_TAP_MS / 1000.0 + 0.1)
	check(world.lid.on_jar(), "the lid stays on")
	check(started.has("lid_rattle"), "it rattles (%s)" % [started])
	check(not world.lid.holders.has(JarLid.PLAYER), "the player doesn't hold it")
