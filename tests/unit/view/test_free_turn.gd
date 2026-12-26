extends TestCase
## Phase 8's free 360 degree turn at World level (architecture §18.7, ux §26.8, mechanics §17.6, D-128, D-130):
## - A one-finger horizontal drag on the main screen turns the jar, unbounded, 0.5 degrees per pt, and the camera's
##   yaw stays at home. The vertical part still pitches the camera.
## - JarAnchor holds the position and the lift, its child JarTurn the yaw. The turn survives a lift and a put back.
## - The lid turns with the jar only while it's on; set down, it lies still, and it goes back on with no spin.
## - The inspect spoon hangs on the anchor, so it faces the camera at any turn. The pops turn with the starter.
## - The mold_found close-up turns the jar to turn 0 (art's composed facing) over the camera's move, the short
##   way, and cuts with reduce motion. The reset on the empty jar (start over, §18.6).
## - The jar's spin stops before a focus, smell, an event, a sheet, and at a press.
## World, camera and pops are stepped by hand with fixed deltas, and the gestures read a fake clock.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
const REGION: Rect2 = Rect2(0.0, 191.0, 390.0, 531.0)
const SCREEN_H_PT: float = 844.0
## A press on the counter below the jar, on the main screen (viewport units).
const COUNTER_POS: Vector2 = Vector2(70.0, 690.0)

var world: WorldView = null
var vp: SubViewport = null
var _ms: int = 100000


func before_each() -> void:
	await U.tree_ready()


func after_each() -> void:
	if vp != null:
		vp.free()
		vp = null
		world = null


func _bus() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node(^"Bus")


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


func _frame(dt: float = DT) -> void:
	_ms += int(round(dt * 1000.0))
	world._process(dt)
	world.rig._process(dt)
	world.jar.pops.advance(dt)


func _frames(seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		_frame()


## A one-finger drag from `from` (viewport units) by `delta_pt`, over `steps` frames, then a still hold of 200 ms
## (no fling) and the release.
func _drag(from: Vector2, delta_pt: Vector2, steps: int) -> void:
	var u: float = world.rig.pt_per_unit()
	world.rig.press(0, from)
	for i: int in steps:
		_ms += 16
		world.rig.gestures.move(0, from * u + delta_pt * float(i + 1) / float(steps), _ms)
		_frame()
	_ms += 200
	_frame()
	world.rig.gestures.release(0, from * u + delta_pt, _ms)
	_frame()


## The yaw of a world basis about +Y, in degrees.
static func _yaw(b: Basis) -> float:
	var f: Vector3 = b.orthonormalized() * Vector3.FORWARD
	return rad_to_deg(atan2(-f.x, -f.z))


func _lid_mi() -> MeshInstance3D:
	return world.jar.covers[world.jar.lid_cover()]


func test_a_drag_turns_the_jar_not_the_camera_and_is_unbounded() -> void:
	_new_world()
	check(world.jar.turn_node != null and world.jar.turn_node.name == "JarTurn", "the jar root is split")
	check_eq(world.jar.name, "JarAnchor", "World's jar is the anchor")
	check_eq(world.jar.turn_node.get_parent(), world.jar, "JarTurn hangs on the anchor")
	check_eq(world._route_press(COUNTER_POS), OrbitCamera.ROUTE_ORBIT, "a press on the main screen is the free route")
	var pitch0: float = world.rig.pitch
	_drag(COUNTER_POS, Vector2(60.0, 0.0), 6)
	check_close(world.hold.turn_deg, 30.0, 0.0, 1e-3, "60 pt turns the jar 30 degrees (0.5 per pt)")
	check_eq(world.rig.yaw, OrbitCamera.HOME_YAW, "the camera's yaw stays at home")
	check_close(world.rig.pitch, pitch0, 0.0, 1e-6, "a level drag doesn't pitch")
	check(world.jar.turn_node.basis.is_equal_approx(world.hold.basis()), "JarTurn shows the turn")
	check(world.jar.basis.is_equal_approx(Basis.IDENTITY), "the anchor never turns")
	_drag(COUNTER_POS, Vector2(1500.0, 0.0), 30)
	check_close(world.hold.turn_deg, 780.0, 0.0, 1e-2, "past two whole turns, no stop (%.1f)" % world.hold.turn_deg)
	_drag(COUNTER_POS, Vector2(-3000.0, 0.0), 30)
	check_close(world.hold.turn_deg, -720.0, 0.0, 1e-2, "and back the other way")
	_drag(COUNTER_POS, Vector2(0.0, 40.0), 4)
	check(world.rig.pitch > pitch0 + 1.0, "the vertical part still pitches the camera")
	check_close(world.hold.turn_deg, -720.0, 0.0, 1e-2, "and doesn't turn the jar")


## A fling coasts on the counter with tau 250 ms; reduce motion has none.
func test_a_fling_coasts_on_the_counter() -> void:
	_new_world()
	var u: float = world.rig.pt_per_unit()
	world.rig.press(0, COUNTER_POS)
	for i: int in 5:
		_ms += 16
		world.rig.gestures.move(0, COUNTER_POS * u + Vector2(20.0 * float(i + 1), 0.0), _ms)
		_frame()
	# The rig stamps a real drag event's time in _input; these moves skip it.
	world.rig._last_move_ms = _ms
	world.rig.gestures.release(0, COUNTER_POS * u + Vector2(100.0, 0.0), _ms)
	check(world.hold.turn_vel_deg_s > 100.0, "the release carries the speed (%.0f deg/s)" % world.hold.turn_vel_deg_s)
	var at_release: float = world.hold.turn_deg
	check(world.is_busy(), "the coast holds the view busy (the active frame cap)")
	_frames(2.0)
	check(world.hold.turn_deg > at_release + 5.0, "it coasts on")
	check_eq(world.hold.turn_vel_deg_s, 0.0, "and stops")
	world.set_reduce_motion(true)
	world.rig.press(0, COUNTER_POS)
	for i: int in 5:
		_ms += 16
		world.rig.gestures.move(0, COUNTER_POS * u + Vector2(20.0 * float(i + 1), 0.0), _ms)
		_frame()
	world.rig._last_move_ms = _ms
	world.rig.gestures.release(0, COUNTER_POS * u + Vector2(100.0, 0.0), _ms)
	check_eq(world.hold.turn_vel_deg_s, 0.0, "reduce motion: no coast")


func test_the_turn_is_kept_over_a_lift_and_a_put_back() -> void:
	_new_world()
	_drag(COUNTER_POS, Vector2(250.0, 0.0), 10)
	var turn: float = world.hold.turn_deg
	check_close(turn, 125.0, 0.0, 1e-3, "turned 125 degrees")
	world._on_hold_requested(true)
	_frames(JarHold.LIFT_S + 0.1)
	check(world.is_held(), "held")
	check_close(world.hold.turn_deg, turn, 0.0, 1e-4, "kept over the lift")
	check(world.jar.position.y > 0.03, "the anchor carries the lift")
	check(world.jar.basis.is_equal_approx(Basis.IDENTITY), "but no turn")
	world._on_hold_requested(false)
	_frames(JarHold.SET_DOWN_S + 0.1)
	check(world.hold.is_on_counter(), "back on the counter")
	check_close(world.hold.turn_deg, turn, 0.0, 1e-4, "kept over the put back (no ease to a whole turn)")
	check(world.jar.turn_node.basis.is_equal_approx(Basis(Vector3.UP, deg_to_rad(turn))), "JarTurn still shows it")


func test_the_lid_turns_only_while_on_and_never_spins_on_a_carry() -> void:
	_new_world()
	check(world.jar.lid_cover() != &"", "at_peak has a screw lid")
	var on0: float = _yaw(_lid_mi().global_transform.basis)
	world._on_jar_turned(80.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	var on1: float = _yaw(_lid_mi().global_transform.basis)
	check_close(wrapf(on1 - on0, -180.0, 180.0), 80.0, 0.0, 0.05, "on the jar the lid turns with it")
	world._on_lid_requested(true)
	var carry_yaws: Array[float] = []
	for i: int in 300:
		_frame()
		if world.lid.t > 1.0 + JarLid.LIFT_U:
			carry_yaws.append(_yaw(_lid_mi().global_transform.basis))
		if world.lid.at_rest():
			break
	check(world.lid.at_rest(), "the lid is off, on its spot")
	var spin: float = 0.0
	for y: float in carry_yaws:
		spin = maxf(spin, absf(wrapf(y - on1, -180.0, 180.0)))
	check(carry_yaws.size() > 5 and spin < 0.05, "carried off with no spin (max %.3f deg over %d frames)" % [spin, carry_yaws.size()])
	var rest_xf: Transform3D = _lid_mi().global_transform
	world._on_jar_turned(240.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	_frame()
	check(_lid_mi().global_transform.is_equal_approx(rest_xf), "off the jar, the lid lies still as the jar turns")
	world._on_lid_requested(false)
	var back_yaws: Array[float] = []
	for i: int in 300:
		_frame()
		if world.lid.t > 1.0 + JarLid.LIFT_U and world.lid.t < 2.0:
			back_yaws.append(_yaw(_lid_mi().global_transform.basis))
		if world.lid.is_on():
			break
	check(world.lid.is_on(), "the lid is back on")
	var back_spin: float = 0.0
	for y: float in back_yaws:
		back_spin = maxf(back_spin, absf(wrapf(y - _yaw(rest_xf.basis), -180.0, 180.0)))
	check(back_yaws.size() > 5 and back_spin < 0.05, "carried back with no spin (max %.3f deg)" % back_spin)
	var seated: float = _yaw(_lid_mi().global_transform.basis)
	world._on_jar_turned(-50.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	check_close(wrapf(_yaw(_lid_mi().global_transform.basis) - seated, -180.0, 180.0), -50.0, 0.0, 0.05,
			"on again, it turns with the jar again")


func test_the_spoon_faces_the_camera_at_any_turn_and_the_pops_turn() -> void:
	_new_world()
	check_eq(world.spoon.get_parent(), world.jar, "the spoon hangs on the anchor")
	check_eq(world.jar.pops.get_parent(), world.jar.turn_node, "the pops turn with the starter")
	var b0: Basis = world.spoon.global_transform.basis
	var o0: Vector3 = world.spoon.global_transform.origin
	for turn: float in [37.0, 180.0, -95.0, 1000.0]:
		world._on_jar_turned(turn / JarHold.TURN_DEG_PER_PT)
		_frame()
		check(world.spoon.global_transform.basis.is_equal_approx(b0), "turn %.0f: the spoon keeps its facing" % world.hold.turn_deg)
		check(world.spoon.global_transform.origin.is_equal_approx(o0), "turn %.0f: and its place" % world.hold.turn_deg)


## Rule 5: the mold must be seen. The close-up turns the jar back to art's composed facing over the camera's own
## 500 ms move, the short way, and cuts with reduce motion.
func test_mold_found_turns_the_jar_to_the_spot() -> void:
	var p: VisualParams = StateLooks.look_for(&"at_peak")
	p.mold = 1.0
	_new_world(p)
	world._on_jar_turned(200.0 / JarHold.TURN_DEG_PER_PT)
	world.hold.release_turn(600.0)
	_frame()
	_bus().emit_signal(&"camera_focus_requested", &"mold")
	check_eq(world.hold.turn_vel_deg_s, 0.0, "the spin stops before the move")
	check_eq(world.rig.focus_target, &"mold", "the mold close-up starts")
	var start: float = world.hold.turn_deg
	var prev: float = start
	var mono: bool = true
	var steps: int = 0
	while world.hold.is_moving() and steps < 120:
		_frame()
		if world.hold.is_moving():
			mono = mono and world.hold.turn_deg >= prev - 1e-4
			prev = world.hold.turn_deg
		steps += 1
	check(mono, "it turns one way, the short way up to 360")
	check_close(float(steps) * DT, OrbitCamera.FOCUS_S, 0.0, 2.0 * DT, "over the camera's move (%d frames)" % steps)
	check_close(world.hold.turn_deg, 0.0, 0.0, 1e-4, "it ends at turn 0")
	check(world.jar.turn_node.basis.is_equal_approx(Basis.IDENTITY), "facing the way art composed the close-up")
	_bus().emit_signal(&"camera_focus_released")
	_frames(0.6)
	world.set_reduce_motion(true)
	world._on_jar_turned(-130.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	_bus().emit_signal(&"camera_focus_requested", &"mold")
	check_close(world.hold.turn_deg, 0.0, 0.0, 1e-4, "reduce motion: a cut straight to turn 0")
	check(not world.hold.is_moving(), "with nothing left to move")
	_bus().emit_signal(&"camera_focus_released")


## Other presets look the same at any turn, so they never turn the jar (mechanics §17.6).
func test_other_presets_keep_the_turn() -> void:
	_new_world()
	world._on_jar_turned(140.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	_bus().emit_signal(&"camera_focus_requested", &"bubbles")
	_frames(0.6)
	check_close(world.hold.turn_deg, 140.0, 0.0, 1e-4, "bubbles: the turn stays")
	_bus().emit_signal(&"camera_focus_released")
	_frames(0.6)


func test_the_spin_stops_before_camera_moves_and_sheets() -> void:
	_new_world()
	var bus: Node = _bus()
	var cases: Dictionary[String, Callable] = {
		"sheet": func() -> void: bus.emit_signal(&"sheet_opened", &"inspect"),
		"smell": func() -> void: bus.emit_signal(&"smell_moment_started"),
		"event": func() -> void: bus.emit_signal(&"event_presented", &"big_bubble", &"info"),
		"focus": func() -> void: bus.emit_signal(&"camera_focus_requested", &"surface"),
	}
	for label: String in cases:
		world.hold.release_turn(500.0)
		_frame()
		check(world.hold.turn_vel_deg_s > 0.0, "%s: spinning first" % label)
		(cases[label] as Callable).call()
		check_eq(world.hold.turn_vel_deg_s, 0.0, "%s: the spin stops" % label)
		_frames(0.7)
	bus.emit_signal(&"sheet_closed", &"inspect")
	bus.emit_signal(&"smell_moment_finished")
	bus.emit_signal(&"camera_focus_released")
	_frames(0.7)


## §18.6, ux §26.7: the jar's turn goes back to 0 when the jar empties (a start over or a discard).
func test_the_turn_resets_when_the_jar_empties() -> void:
	_new_world()
	world._on_jar_turned(-300.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	world.set_empty(true)
	_frames(WorldView.RESET_TURN_S + 0.1)
	check_close(world.hold.turn_deg, 0.0, 0.0, 1e-4, "back to turn 0")
	check(world.jar.turn_node.basis.is_equal_approx(Basis.IDENTITY), "facing home")
	world.set_empty(false)
	world._on_jar_turned(20.0)
	world.set_reduce_motion(true)
	world.reset_turn()
	check_close(world.hold.turn_deg, 0.0, 0.0, 1e-4, "reset_turn() under reduce motion is a cut")


## The hooch pour tips the glass about the world's +Z; the starter's surface levels across the world's X at any turn.
func test_the_tip_levels_in_world_space_at_any_turn() -> void:
	_new_world()
	world.jar.set_tip(10.0, 90.0)
	var dir: Vector2 = world.jar.starter_mat.get_shader_parameter(&"tip_dir") as Vector2
	check(dir.is_equal_approx(Vector2(0.0, 1.0)), "turned 90: the world's X is the starter's +Z (%s)" % dir)
	world.jar.set_tip(0.0, 0.0)
	dir = world.jar.starter_mat.get_shader_parameter(&"tip_dir") as Vector2
	check(dir.is_equal_approx(Vector2(1.0, 0.0)), "turn 0: as before")
