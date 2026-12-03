extends TestCase
## D-079, the user's iPhone report: Inspect "surface" showed only the top of the lid. Any focus preset
## whose view of the starter's top crosses the lid lifts it aside first, and release puts it back.
## - Every preset at three starter levels: a ray from the camera to the starter top's center against
##   the visible lid's box, at rest and as the code sets it, every frame of the move, the hold and the
##   release.
## - Timing and sounds: the lid clears the rim before the camera rises, one lid_lift and one lid_set per
##   trip, a quick close, a switch mid-move, reduce motion, and the smell moment sharing the lid.
## - Mold: the jar stays closed and the view still sees the top. The empty jar: the lid stays on.
## World, camera, audio and pops are stepped by hand with fixed deltas, as in test_p4_final_rows.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
const PRESETS: Array[StringName] = [&"bubbles", &"surface", &"height", &"top", &"development", &"mold"]
const LEVELS: Array[String] = ["low", "mid", "high"]
## The inspect sheet's band on a 390 x 844 pt screen, as UiRoot sends it.
const BAND: Rect2 = Rect2(0.0, 55.0, 390.0, 358.0)
const SCREEN_H_PT: float = 844.0

var world: WorldView = null
var started: Array[String] = []


func before_each() -> void:
	await U.tree_ready()


func after_each() -> void:
	_drop_world()


## A fresh World at the inspect band with the camera at home, showing `p`.
func _new_world(p: VisualParams) -> void:
	_drop_world()
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = SCREEN_H_PT
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	world.set_visuals(p)
	world.rig.set_jar_region(BAND, SCREEN_H_PT)
	world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_dist, world.rig.home_target)
	started.clear()
	world.audio.voice_started.connect(_on_voice)


func _drop_world() -> void:
	if world != null:
		world.free()
		world = null


func _on_voice(file: String) -> void:
	started.append(file)


func _frame(dt: float = DT) -> void:
	world._process(dt)
	world.rig._process(dt)
	world.jar.pops.advance(dt)
	world.audio._process(dt)


func _frames(seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		_frame()


func _count(prefix: String) -> int:
	var n: int = 0
	for f: String in started:
		if f.begins_with(prefix):
			n += 1
	return n


## The visible lid's box in world space, wherever the code has put it.
func _lid_box() -> AABB:
	var lid: MeshInstance3D = world.jar.covers[world.jar.visuals.cover]
	return lid.global_transform * lid.get_aabb()


## The starter top's center in world space, from the shown visuals (not the camera's copy).
func _top() -> Vector3:
	var v: VisualParams = world.jar.visuals
	return world.jar.to_global(Vector3(0.0, world.jar.floor_y + JarGeometry.surface_top_m(v.level_m, v.rise, v.dome), 0.0))


## True when the camera's line to the starter top's center crosses `box`.
func _blocked(box: AABB) -> bool:
	return box.intersects_segment(world.rig.camera.global_position, _top()) != null


func _lift() -> float:
	var lid: MeshInstance3D = world.jar.covers[&"loose_lid"]
	return (lid.position.y - world.jar.lid_rest_y) / JarView.LID_LIFT_M


func _at_rest(rest: AABB) -> bool:
	return _lid_box().is_equal_approx(rest) and absf(world.jar.lid_aside()) < 1e-6 and absf(_lift()) < 1e-6


## The three starter heights the presets are checked at: a low cap (at_peak with little rise), the
## at_peak look as it ships, and a full jar at the highest rise and dome.
static func look(level: String, moldy: bool = false) -> VisualParams:
	var p: VisualParams = StateLooks.look_for(&"moldy" if moldy else &"at_peak")
	match level:
		"low":
			p.rise = 0.95
			p.dome = 0.0
		"mid":
			p.level_m = StateLooks.look_for(&"at_peak").level_m
			p.rise = StateLooks.look_for(&"at_peak").rise
			p.dome = StateLooks.look_for(&"at_peak").dome
		"high":
			p.level_m = JarGeometry.LEVEL_MAX_M
			p.rise = JarGeometry.RISE_MAX
			p.dome = 1.0
	p.time_override = 0.0
	return p


# ------------------------------------------------------------------ the rule, every preset

func test_every_preset_sees_the_starter_top_with_the_lid_where_the_code_puts_it() -> void:
	var table: PackedStringArray = []
	for level: String in LEVELS:
		for preset: StringName in PRESETS:
			_new_world(look(level))
			var label: String = "%s at %s" % [preset, level]
			var rest: AABB = _lid_box()
			check(_at_rest(rest), "%s: the lid starts at rest" % label)
			world._focus(preset)
			var blocked_in: int = 0
			for i: int in int(round(4.0 / DT)):
				_frame()
				if _blocked(_lid_box()):
					blocked_in += 1
			var rest_hit: bool = _blocked(rest)
			var set_hit: bool = _blocked(_lid_box())
			var aside: float = world.jar.lid_aside()
			check(not set_hit, "%s: the camera sees the top past the lid as the code sets it" % label)
			check_eq(blocked_in, 0, "%s: frames on the way in and holding where the lid hides the top" % label)
			if rest_hit:
				check_close(aside, 1.0, 0.0, 1e-6, "%s: a view the rest lid hides moves the lid aside" % label)
			else:
				check(_at_rest(rest), "%s: a view the rest lid doesn't hide leaves it on" % label)
			world._on_focus_released()
			var blocked_out: int = 0
			for i: int in int(round(2.0 / DT)):
				_frame()
				if _blocked(_lid_box()):
					blocked_out += 1
			check_eq(blocked_out, 0, "%s: frames on the way back where the lid hides the top" % label)
			check(_at_rest(rest), "%s: release puts the lid back to rest" % label)
			check(not world.is_busy(), "%s: nothing left moving" % label)
			check_eq(_count("lid_lift"), _count("lid_set"), "%s: every lid_lift has its lid_set" % label)
			check(_count("lid_lift") <= 1, "%s: at most one lid_lift" % label)
			table.append("    %-18s rest lid hides top: %-5s  as set: %-5s  aside %.2f  lid_lift %d  lid_set %d" % [
				label, rest_hit, set_hit, aside, _count("lid_lift"), _count("lid_set")])
	print("\n".join(table))


# ------------------------------------------------------------------ surface, step by step

func test_surface_lifts_the_lid_clear_before_the_camera_rises_and_back_after_it_leaves() -> void:
	_new_world(look("mid"))
	var rig: OrbitCamera = world.rig
	var rest: AABB = _lid_box()
	world._focus(&"surface")
	check_eq(rig.focus_target, &"", "the camera waits while the lid comes off")
	var t: float = 0.0
	var left_at: float = -1.0
	var lift_then: float = -1.0
	var there_at: float = -1.0
	while t < 2.0:
		_frame()
		t += DT
		if left_at < 0.0 and rig.focus_target == &"surface":
			left_at = t
			lift_then = _lift()
		if there_at < 0.0 and absf(rig.pitch - OrbitCamera.SURFACE_PITCH) < 0.01:
			there_at = t
	print("    camera leaves at %.3f s with the lid lifted %.2f, at the surface view at %.3f s" % [left_at, lift_then, there_at])
	check(left_at > 0.0 and lift_then >= 1.0 - 1e-6, "the lid has finished lifting when the camera leaves")
	check_close(there_at, LidOpener.MOVE_S * WorldView.LID_LEAD_K + OrbitCamera.FOCUS_S, 0.0, 2.0 * DT, "at the surface view")
	check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "the lid is aside")
	check_close(_lift(), 1.0, 0.0, 1e-6, "and lifted")
	check_eq(_count("lid_lift"), 1, "one lid_lift")
	check_eq(_count("lid_set"), 0, "no lid_set while it is off")
	world._on_focus_released()
	_frame()
	check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "the camera leaves first, the lid stays aside")
	var closing_pitch: float = -1.0
	t = 0.0
	while t < 2.0:
		_frame()
		t += DT
		if closing_pitch < 0.0 and world.jar.lid_aside() < 1.0 - 1e-4:
			closing_pitch = rig.pitch
	print("    on release the lid starts back with the camera at pitch %.1f" % closing_pitch)
	check(closing_pitch > 0.0 and closing_pitch < OrbitCamera.SURFACE_PITCH, "the lid follows the camera down")
	check(_at_rest(rest), "the lid is back to rest")
	check_close(rig.pitch, OrbitCamera.HOME_PITCH, 0.0, 0.01, "the camera is back")
	check_eq(_count("lid_lift"), 1, "still one lid_lift")
	check_eq(_count("lid_set"), 1, "one lid_set as it settles")
	check(not world.is_busy(), "and it all stops")


func test_a_quick_close_puts_the_lid_back_from_wherever_it_got() -> void:
	for close_at: float in [0.0, 0.1, 0.4, 0.9]:
		_new_world(look("mid"))
		var rest: AABB = _lid_box()
		world._focus(&"surface")
		_frames(close_at)
		world._on_focus_released()
		_frames(2.0)
		var label: String = "closed at %.1f s" % close_at
		check(_at_rest(rest), "%s: the lid is back to rest" % label)
		check(not world.lid_opener.opening and world.lid_opener.k == 0.0, "%s: the opener is closed" % label)
		check_close(world.rig.pitch, OrbitCamera.HOME_PITCH, 0.0, 0.01, "%s: the camera is home" % label)
		check(_count("lid_lift") <= 1 and _count("lid_set") <= 1, "%s: no double sounds" % label)
		check_eq(_count("lid_lift"), _count("lid_set"), "%s: every lid_lift has its lid_set" % label)
		check(not world.is_busy(), "%s: nothing left moving" % label)


func test_switching_to_another_view_mid_move_leaves_the_lid_where_that_view_needs_it() -> void:
	# Surface to bubbles: bubbles sees the top under the lid, so the lid goes back on.
	_new_world(look("mid"))
	var rest: AABB = _lid_box()
	world._focus(&"surface")
	_frames(0.5)
	world._focus(&"bubbles")
	_frames(2.0)
	check_eq(world.rig.focus_target, &"bubbles", "surface to bubbles: at the bubbles view")
	check(_at_rest(rest), "surface to bubbles: the lid is back on")
	check_eq(_count("lid_lift"), 1, "surface to bubbles: one lid_lift")
	check_eq(_count("lid_set"), 1, "surface to bubbles: one lid_set")
	# Surface to top on a full jar: the 50 degree view needs the lid off too, so it stays off with the
	# spoon, and after it.
	_new_world(look("high"))
	rest = _lid_box()
	world._focus(&"surface")
	_frames(0.5)
	world._focus(&"top")
	check(world.spoon.active(), "surface to top: the spoon starts")
	var lowest_aside: float = 1.0
	for i: int in int(round(4.0 / DT)):
		_frame()
		lowest_aside = minf(lowest_aside, world.jar.lid_aside())
		check(not _blocked(_lid_box()), "surface to top: the lid never hides the top")
	check(not world.spoon.active(), "surface to top: the spoon is done")
	check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "surface to top: the lid stays aside after the spoon")
	check(lowest_aside > 0.9, "surface to top: never back over the mouth (lowest %.2f)" % lowest_aside)
	check_eq(_count("lid_lift"), 1, "surface to top: one lid_lift")
	check_eq(_count("lid_set"), 0, "surface to top: no lid_set while it is off")
	world._on_focus_released()
	_frames(2.0)
	check(_at_rest(rest), "surface to top: release puts it back")
	check_eq(_count("lid_set"), 1, "surface to top: one lid_set")
	# Top (the spoon has the lid aside) to surface: the lid stays off and the camera goes at once.
	_new_world(look("mid"))
	rest = _lid_box()
	world._focus(&"top")
	_frames(0.8)
	check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "top to surface: the spoon has the lid aside")
	world._focus(&"surface")
	check(not world.spoon.active(), "top to surface: the spoon goes")
	check_eq(world.rig.focus_target, &"surface", "top to surface: the camera goes at once")
	var lowest_lift: float = 1.0
	for i: int in int(round(1.0 / DT)):
		_frame()
		lowest_lift = minf(lowest_lift, _lift())
	check_close(lowest_lift, 1.0, 0.0, 1e-6, "top to surface: the lid never dips")
	check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "top to surface: still aside")
	check_eq(_count("lid_lift"), 1, "top to surface: one lid_lift")
	world._on_focus_released()
	_frames(2.0)
	check(_at_rest(rest), "top to surface: release puts it back")
	check_eq(_count("lid_set"), 1, "top to surface: one lid_set")


func test_reduce_motion_cuts_the_lid_and_the_camera_together() -> void:
	_new_world(look("mid"))
	var rest: AABB = _lid_box()
	world.set_reduce_motion(true)
	world._focus(&"surface")
	check_close(world.rig.pitch, OrbitCamera.SURFACE_PITCH, 0.0, 1e-6, "the camera is there at once")
	check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "and the lid is aside at once")
	check_close(world.cut_left, OrbitCamera.CUT_S, 0.0, 1e-6, "with the 200 ms crossfade cut")
	check(not _blocked(_lid_box()), "the top shows")
	_frames(1.0)
	check(not world.is_busy(), "nothing moves while held")
	world._on_focus_released()
	check_close(world.rig.pitch, OrbitCamera.HOME_PITCH, 0.0, 1e-6, "release: the camera is back at once")
	check(_at_rest(rest), "release: and the lid is on at once")
	_frames(0.5)
	check_eq(_count("lid_lift"), 1, "one lid_lift")
	check_eq(_count("lid_set"), 1, "one lid_set")


func test_the_smell_moment_and_surface_share_the_lid() -> void:
	# The smell moment's tween drives _set_smell_lift; it is stepped by hand here, frame by frame.
	_new_world(look("mid"))
	var rest: AABB = _lid_box()
	world._focus(&"surface")
	_frames(1.0)
	for i: int in 31:
		world._set_smell_lift(float(i) / 30.0)
		_frame()
	for i: int in 31:
		world._set_smell_lift(1.0 - float(i) / 30.0)
		_frame()
		check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "surface held: the smell ending doesn't put the lid on")
	check_close(_lift(), 1.0, 0.0, 1e-6, "surface held: still lifted")
	check_eq(_count("lid_lift"), 1, "surface then smell: one lid_lift")
	check_eq(_count("lid_set"), 0, "surface then smell: no lid_set")
	world._on_focus_released()
	_frames(2.0)
	check(_at_rest(rest), "surface then smell: release puts it back")
	check_eq(_count("lid_set"), 1, "surface then smell: one lid_set")
	# The smell moment first, then surface while the lid is up.
	_new_world(look("mid"))
	rest = _lid_box()
	for i: int in 31:
		world._set_smell_lift(float(i) / 30.0)
		_frame()
	world._focus(&"surface")
	_frames(1.0)
	check_close(world.jar.lid_aside(), 1.0, 0.0, 1e-6, "smell then surface: the lid slides aside")
	check(not _blocked(_lid_box()), "smell then surface: the top shows")
	for i: int in 31:
		world._set_smell_lift(1.0 - float(i) / 30.0)
		_frame()
	check_close(_lift(), 1.0, 0.0, 1e-6, "smell then surface: the smell ending doesn't drop it")
	world._on_focus_released()
	_frames(2.0)
	check(_at_rest(rest), "smell then surface: release puts it back")
	check_eq(_count("lid_lift"), 1, "smell then surface: one lid_lift")
	check_eq(_count("lid_set"), 1, "smell then surface: one lid_set")


# ------------------------------------------------------------------ mold and the empty jar

func test_at_mold_the_jar_stays_closed_and_every_view_still_sees_the_top() -> void:
	var table: PackedStringArray = []
	for level: String in LEVELS:
		for preset: StringName in PRESETS:
			_new_world(look(level, true))
			var label: String = "%s at %s, moldy" % [preset, level]
			check(world.jar.visuals.mold > 0.0, "%s: the moldy look" % label)
			var rest: AABB = _lid_box()
			world._focus(preset)
			var moved: bool = false
			for i: int in int(round(4.0 / DT)):
				_frame()
				moved = moved or not _at_rest(rest)
			check(not moved, "%s: the lid never moves" % label)
			check(not world.spoon.active() and not world.spoon.visible, "%s: no spoon" % label)
			check(not _blocked(rest), "%s: the camera sees the top through the glass" % label)
			check_eq(_count("lid_"), 0, "%s: no lid sounds" % label)
			table.append("    %-26s camera at %-11s pitch %.0f" % [label, world.rig.focus_target, world.rig.pitch])
			world._on_focus_released()
			_frames(1.0)
			check(_at_rest(rest), "%s: still closed after release" % label)
	print("\n".join(table))
	# Surface at mold is the mold close-up wherever the open view would need the lid off.
	_new_world(look("mid", true))
	world._focus(&"surface")
	check_eq(world.rig.focus_target, &"mold", "surface at mold frames the mold close-up")


func test_the_empty_jar_keeps_its_lid_on() -> void:
	_new_world(look("mid"))
	world.set_empty(true)
	started.clear()
	var rest: AABB = _lid_box()
	world._focus(&"surface")
	_frames(1.5)
	check(_at_rest(rest), "no lid trip for an empty jar")
	check_eq(_count("lid_"), 0, "no lid sounds")
	world._on_focus_released()
	_frames(1.0)
	check(not world.is_busy(), "nothing left moving")


# ------------------------------------------------------------------ the shared lid path

func test_the_opener_follows_the_spoons_lid_path() -> void:
	var spoon := InspectSpoon.new()
	for x: float in [0.0, 0.1, 0.25, 0.4, InspectSpoon.WAIT_S]:
		var want: Vector2 = spoon.lid_at(x)
		var got: Vector2 = LidOpener.pose_for(x / LidOpener.MOVE_S)
		check(got.is_equal_approx(want), "at %.2f s the opener matches the spoon: %s vs %s" % [x, got, want])
	check(LidOpener.pose_for(0.5).is_equal_approx(Vector2(1.0, 0.0)), "halfway: lifted, not yet aside")
	spoon.free()
	var o := LidOpener.new()
	o.take_over(0.6)
	check(o.opening and is_equal_approx(o.k, 0.6), "takes over a lid part way, still open")
	o.take_over(0.2)
	check(is_equal_approx(o.k, 0.6), "never lower than it is")
	o.close()
	for i: int in 60:
		o.step(DT)
	check(o.k == 0.0 and not o.moving(), "closes all the way")
