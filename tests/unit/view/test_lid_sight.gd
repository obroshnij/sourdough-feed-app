extends TestCase
## D-079, the user's iPhone report: Inspect "surface" showed only the top of the lid. Any focus preset
## whose view of the starter's top crosses the lid takes it off first (JarLid's `view` holder, 6B), and
## release puts it back on.
## - Every preset at three starter levels: a ray from the camera to the starter top's center against
##   the visible lid's box, at rest and as the code sets it, every frame of the move, the hold and the
##   release. This is the test that tunes WorldView.LID_LEAD_T.
## - Timing and sounds: the camera leaves once the lid is LID_LEAD_T along its trip, one lid_free, lid_rest,
##   lid_set and lid_snug per trip (audio-direction §9.2), a quick close, a switch mid-move, reduce motion,
##   the smell moment sharing the lid, and a lid the player took off staying off (AC-41.4).
## - Mold: the jar stays closed and the view still sees the top. The empty jar: the lid stays on.
## World, camera, audio and pops are stepped by hand with fixed deltas, as in test_p4_final_rows.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
const PRESETS: Array[StringName] = [&"bubbles", &"surface", &"height", &"top", &"development", &"mold"]
const LEVELS: Array[String] = ["low", "mid", "high"]
## "high" is the pre-brim maximum (200 g at rise 3 and full dome), what this rule was built for. The brim (Phase 8)
## has its own test below.
const PRE_BRIM_LEVEL_M: float = 0.042
## The inspect sheet's band on a 390 x 844 pt screen, as UiRoot sends it.
const BAND: Rect2 = Rect2(0.0, 55.0, 390.0, 358.0)
const SCREEN_H_PT: float = 844.0
const SOUNDS: Array[String] = ["lid_free", "lid_rest", "lid_set", "lid_snug"]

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


## "free 1 rest 1 set 0 snug 0": the lid's trip sounds so far.
func _sounds() -> String:
	var parts: PackedStringArray = []
	for f: String in SOUNDS:
		parts.append("%s %d" % [f.trim_prefix("lid_"), _count(f)])
	return " ".join(parts)


## One automatic trip: one lid_free and lid_rest going off, one lid_set and lid_snug coming back.
func _check_one_round_trip(label: String) -> void:
	for f: String in SOUNDS:
		check_eq(_count(f), 1, "%s: one %s (%s)" % [label, f, _sounds()])


## Each trip sound at most once (a trip cut short skips some).
func _check_no_double_sounds(label: String) -> void:
	for f: String in SOUNDS:
		check(_count(f) <= 1, "%s: at most one %s (%s)" % [label, f, _sounds()])


## The visible lid's box in world space, wherever the code has put it.
func _lid_box() -> AABB:
	var lid: MeshInstance3D = world.jar.covers[world.jar.visuals.cover]
	return lid.global_transform * lid.get_aabb()


## The starter top's center in world space, from the shown visuals (not the camera's copy).
func _top() -> Vector3:
	var v: VisualParams = world.jar.visuals
	return world.jar.to_global(Vector3(0.0, world.jar.floor_y + JarGeometry.surface_top_m(v.level_m, v.rise, v.dome,
			v.surface_m), 0.0))


## True when the camera's line to the starter top's center crosses `box`.
func _blocked(box: AABB) -> bool:
	return box.intersects_segment(world.rig.camera.global_position, _top()) != null


## True when the camera's line to the starter top's center crosses the visible lid's own box, in the lid's
## space: the screw turn spins it, and a world AABB of a turned box would grow up to 41% wider than the lid.
func _lid_blocks() -> bool:
	var lid: MeshInstance3D = world.jar.covers[world.jar.visuals.cover]
	var inv: Transform3D = lid.global_transform.affine_inverse()
	return lid.get_aabb().intersects_segment(inv * world.rig.camera.global_position, inv * _top()) != null


## Frame i of a loop, the lid's trip and the camera, for a failure message.
func _where(i: int) -> String:
	return "frame %d: lid t %.3f, camera %s pitch %.1f" % [i + 1, world.lid.t, world.rig.focus_target, world.rig.pitch]


func _at_rest(rest: AABB) -> bool:
	return world.lid.is_on() and world.lid.t == 0.0 and _lid_box().is_equal_approx(rest)


## When the camera leaves for a view that needs the lid off: the lid's automatic trip at LID_LEAD_T.
static func lead_s() -> float:
	return JarLid.UNSCREW_S + (WorldView.LID_LEAD_T - 1.0) * JarLid.CARRY_S


static func trip_s() -> float:
	return JarLid.UNSCREW_S + JarLid.CARRY_S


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
			p.level_m = PRE_BRIM_LEVEL_M
			p.rise = JarGeometry.RISE_MAX
			p.dome = 1.0
		"brim":
			p.level_m = JarGeometry.LEVEL_MAX_M
			p.surface_m = JarGeometry.BRIM_H_M
			p.rise = 1.0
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
			check(_at_rest(rest), "%s: the lid starts on" % label)
			world._focus(preset)
			var blocked_in: int = 0
			var first_in: String = ""
			for i: int in int(round(4.0 / DT)):
				_frame()
				if _lid_blocks():
					blocked_in += 1
					if first_in == "":
						first_in = _where(i)
			var rest_hit: bool = _blocked(rest)
			var set_hit: bool = _lid_blocks()
			var t_held: float = world.lid.t
			check(not set_hit, "%s: the camera sees the top past the lid as the code sets it" % label)
			check_eq(blocked_in, 0, "%s: frames on the way in and holding where the lid hides the top (first %s)" % [label, first_in])
			check_eq(world.lid.holders.has(&"view"), rest_hit, "%s: the view holds the lid only if the seated lid hides the top" % label)
			if rest_hit:
				check(world.lid.is_off(), "%s: a view the seated lid hides takes the lid off" % label)
			elif preset != &"top":
				check(_at_rest(rest), "%s: a view the seated lid doesn't hide leaves it on" % label)
			world._on_focus_released()
			var blocked_out: int = 0
			var spoon_closing: int = 0
			var first_out: String = ""
			for i: int in int(round((2.0 + trip_s()) / DT)):
				_frame()
				if _lid_blocks():
					# The spoon is done and lets go, so the lid goes back on in plain view while the camera
					# leaves the top: that's the lid being put on, not a view hidden by it.
					if preset == &"top" and not rest_hit and world.lid.state == JarLid.CLOSING:
						spoon_closing += 1
					else:
						blocked_out += 1
						if first_out == "":
							first_out = _where(i)
			check_eq(blocked_out, 0, "%s: frames on the way back where the lid hides the top (first %s)" % [label, first_out])
			check(_at_rest(rest), "%s: release puts the lid back on" % label)
			check(world.lid.holders.is_empty(), "%s: no holder left" % label)
			check(not world.is_busy(), "%s: nothing left moving" % label)
			if rest_hit or preset == &"top":
				# The consistency spoon at the top needs the mouth open whatever the view sees.
				_check_one_round_trip(label)
			else:
				check_eq(_count("lid_"), 0, "%s: no lid sounds" % label)
			table.append("    %-18s seated lid hides top: %-5s  as set: %-5s  lid t %.2f  %s%s" % [
				label, rest_hit, set_hit, t_held, _sounds(),
				"  (lid going on after the spoon crosses the line %d frames)" % spoon_closing if spoon_closing > 0 else ""])
	print("    LID_LEAD_T %.2f: the camera leaves %.3f s into the lid's %.2f s trip" % [WorldView.LID_LEAD_T,
			lead_s(), trip_s()])
	print("\n".join(table))


# ------------------------------------------------------------------ surface, step by step

func test_surface_takes_the_lid_off_before_the_camera_rises_and_puts_it_on_after_it_leaves() -> void:
	_new_world(look("mid"))
	var rig: OrbitCamera = world.rig
	var rest: AABB = _lid_box()
	world._focus(&"surface")
	check_eq(rig.focus_target, &"", "the camera waits while the lid comes off")
	check(world.lid.holders.has(&"view"), "the view holds the lid")
	var t: float = 0.0
	var left_at: float = -1.0
	var lid_then: float = -1.0
	var there_at: float = -1.0
	while t < 2.0:
		_frame()
		t += DT
		if left_at < 0.0 and rig.focus_target == &"surface":
			left_at = t
			lid_then = world.lid.t
		if there_at < 0.0 and absf(rig.pitch - OrbitCamera.SURFACE_PITCH) < 0.01:
			there_at = t
	print("    camera leaves at %.3f s with the lid at t %.2f, at the surface view at %.3f s" % [left_at, lid_then, there_at])
	check(left_at > 0.0 and lid_then >= WorldView.LID_LEAD_T - 1e-6, "the lid is LID_LEAD_T along when the camera leaves")
	check_close(there_at, lead_s() + OrbitCamera.FOCUS_S, 0.0, 2.0 * DT, "at the surface view")
	check(world.lid.is_off(), "the lid is off")
	check_eq(_count("lid_free"), 1, "one lid_free")
	check_eq(_count("lid_rest"), 1, "one lid_rest")
	check_eq(_count("lid_snug") + _count("lid_set"), 0, "nothing of the way back while it is off")
	check_eq(_count("ui_tick"), 0, "the thread ticks never play ui_tick")
	world._on_focus_released()
	_frame()
	check(world.lid.is_off(), "the camera leaves first, the lid stays off")
	var closing_pitch: float = -1.0
	t = 0.0
	while t < 2.0 + trip_s():
		_frame()
		t += DT
		if closing_pitch < 0.0 and world.lid.t < 2.0:
			closing_pitch = rig.pitch
	print("    on release the lid starts back with the camera at pitch %.1f" % closing_pitch)
	check(closing_pitch > 0.0 and closing_pitch < OrbitCamera.SURFACE_PITCH, "the lid follows the camera down")
	check(_at_rest(rest), "the lid is back on")
	check_close(rig.pitch, OrbitCamera.HOME_PITCH, 0.0, 0.01, "the camera is back")
	_check_one_round_trip("surface")
	check(not world.is_busy(), "and it all stops")


func test_a_quick_close_puts_the_lid_back_from_wherever_it_got() -> void:
	for close_at: float in [0.0, 0.1, 0.4, 0.9]:
		_new_world(look("mid"))
		var rest: AABB = _lid_box()
		world._focus(&"surface")
		_frames(close_at)
		world._on_focus_released()
		_frames(2.0 + trip_s())
		var label: String = "closed at %.1f s" % close_at
		check(_at_rest(rest), "%s: the lid is back on" % label)
		check(world.lid.holders.is_empty() and not world.lid.is_busy(), "%s: no holder, nothing moving" % label)
		check_close(world.rig.pitch, OrbitCamera.HOME_PITCH, 0.0, 0.01, "%s: the camera is home" % label)
		_check_no_double_sounds(label)
		check_eq(_count("lid_free"), _count("lid_set"), "%s: a lid that came free seats again (%s)" % [label, _sounds()])
		check(not world.is_busy(), "%s: nothing left moving" % label)


func test_switching_to_another_view_mid_move_leaves_the_lid_where_that_view_needs_it() -> void:
	# Surface to bubbles: bubbles sees the top under the lid, so the lid goes back on.
	_new_world(look("mid"))
	var rest: AABB = _lid_box()
	world._focus(&"surface")
	_frames(0.5)
	world._focus(&"bubbles")
	_frames(2.0 + trip_s())
	check_eq(world.rig.focus_target, &"bubbles", "surface to bubbles: at the bubbles view")
	check(_at_rest(rest), "surface to bubbles: the lid is back on")
	_check_no_double_sounds("surface to bubbles")
	check_eq(_count("lid_snug"), 1, "surface to bubbles: one lid_snug")
	# Surface to top on a full jar: the 50 degree view needs the lid off too, so it stays off with the
	# spoon, and after it while the view still holds it.
	_new_world(look("high"))
	rest = _lid_box()
	world._focus(&"surface")
	_frames(0.5)
	world._focus(&"top")
	var reached: bool = false
	var dipped: bool = false
	var spoon_ran: bool = false
	for i: int in int(round(5.0 / DT)):
		_frame()
		check(not _lid_blocks(), "surface to top: the lid never hides the top")
		spoon_ran = spoon_ran or world.spoon.active()
		if world.lid.is_off():
			reached = true
		elif reached:
			dipped = true
	check(spoon_ran and not world.spoon.active(), "surface to top: the spoon ran and is done")
	check(world.lid.is_off() and not dipped, "surface to top: the lid stays off after the spoon")
	check_eq(_count("lid_free"), 1, "surface to top: one lid_free")
	check_eq(_count("lid_snug") + _count("lid_set"), 0, "surface to top: nothing of the way back while it is off")
	world._on_focus_released()
	_frames(2.0 + trip_s())
	check(_at_rest(rest), "surface to top: release puts it back on")
	_check_one_round_trip("surface to top")
	# Top (the spoon and the view hold the lid off) to surface: the lid stays off and the camera goes at once.
	_new_world(look("mid"))
	rest = _lid_box()
	world._focus(&"top")
	_frames(trip_s() + 0.1)
	check(world.lid.is_off(), "top to surface: the lid is off for the spoon")
	world._focus(&"surface")
	check(not world.spoon.active(), "top to surface: the spoon goes")
	check_eq(world.rig.focus_target, &"surface", "top to surface: the camera goes at once")
	var lowest: float = 2.0
	for i: int in int(round(1.0 / DT)):
		_frame()
		lowest = minf(lowest, world.lid.t)
	check_close(lowest, 2.0, 0.0, 1e-6, "top to surface: the lid never moves")
	world._on_focus_released()
	_frames(2.0 + trip_s())
	check(_at_rest(rest), "top to surface: release puts it back on")
	_check_one_round_trip("top to surface")


func test_reduce_motion_cuts_the_lid_and_the_camera_together() -> void:
	_new_world(look("mid"))
	var rest: AABB = _lid_box()
	world.set_reduce_motion(true)
	world._focus(&"surface")
	check_close(world.rig.pitch, OrbitCamera.SURFACE_PITCH, 0.0, 1e-6, "the camera is there at once")
	check(world.lid.is_off(), "and the lid is off at once")
	check_close(world.cut_left, OrbitCamera.CUT_S, 0.0, 1e-6, "with the 200 ms crossfade cut")
	check(not _lid_blocks(), "the top shows")
	_frames(1.0)
	check(not world.is_busy(), "nothing moves while held")
	world._on_focus_released()
	check_close(world.rig.pitch, OrbitCamera.HOME_PITCH, 0.0, 1e-6, "release: the camera is back at once")
	check(_at_rest(rest), "release: and the lid is on at once")
	_frames(0.5)
	check_eq(_count("lid_free"), 1, "one lid_free for the cut off (audio-direction §9.2)")
	check_eq(_count("lid_snug"), 1, "one lid_snug for the cut on")
	check_eq(_count("lid_thread_tick") + _count("lid_rest") + _count("lid_set"), 0, "no ticks or other sounds in a cut")


func test_the_smell_moment_and_surface_share_the_lid() -> void:
	# Surface first: smell finds the lid off and leaves it off.
	_new_world(look("mid"))
	var rest: AABB = _lid_box()
	world._focus(&"surface")
	_frames(1.0 + trip_s())
	world._on_smell_started()
	_frames(1.0)
	world._on_smell_finished()
	for i: int in int(round(1.0 / DT)):
		_frame()
		check(world.lid.is_off(), "surface held: the smell ending doesn't put the lid on")
	world._on_focus_released()
	_frames(2.0 + trip_s())
	check(_at_rest(rest), "surface then smell: release puts it back on")
	_check_one_round_trip("surface then smell")
	# The smell moment first, then surface while the lid comes off.
	_new_world(look("mid"))
	rest = _lid_box()
	world._on_smell_started()
	_frames(0.3)
	world._focus(&"surface")
	_frames(1.0 + trip_s())
	check(world.lid.is_off(), "smell then surface: the lid is off")
	check(not _lid_blocks(), "smell then surface: the top shows")
	world._on_smell_finished()
	_frames(1.0)
	check(world.lid.is_off(), "smell then surface: the smell ending doesn't put it on")
	world._on_focus_released()
	_frames(2.0 + trip_s())
	check(_at_rest(rest), "smell then surface: release puts it back on")
	_check_one_round_trip("smell then surface")


## AC-41.4: with the lid off (the player took it off), a view into the jar uses the open jar and leaves it
## off: the camera goes at once, and the lid is still off after release.
func test_a_lid_the_player_took_off_stays_off_through_a_view() -> void:
	_new_world(look("mid"))
	world.lid.assist(true)
	_frames(JarLid.ASSIST_S + 0.1)
	check(world.lid.is_off() and world.lid.holders.has(JarLid.PLAYER), "the player's assist took the lid off")
	started.clear()
	world._focus(&"surface")
	check_eq(world.rig.focus_target, &"surface", "the camera goes at once")
	_frames(1.0)
	world._on_focus_released()
	_frames(2.0 + trip_s())
	check(world.lid.is_off(), "the lid is still off after release")
	check_eq(_count("lid_"), 0, "and it never moved")


# ------------------------------------------------------------------ mold and the empty jar

func test_at_mold_the_jar_stays_closed_and_every_view_still_sees_the_top() -> void:
	var table: PackedStringArray = []
	for level: String in LEVELS:
		for preset: StringName in PRESETS:
			_new_world(look(level, true))
			var label: String = "%s at %s, moldy" % [preset, level]
			check(world.jar.visuals.mold > 0.0, "%s: the moldy look" % label)
			check(world.lid.locked, "%s: the lid is locked" % label)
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
			check(world.lid.holders.is_empty(), "%s: no holder left" % label)
	print("\n".join(table))
	# Surface at mold is the mold close-up wherever the open view would need the lid off.
	_new_world(look("mid", true))
	world._focus(&"surface")
	check_eq(world.rig.focus_target, &"mold", "surface at mold frames the mold close-up")


## D-133 (D-079 amended for the view), hard rule 5 toward the brim: the mold close-up must show the mold. While a
## pitch down to MOLD_PITCH_MIN sees the top through the glass, the lid stays on (135 mm). Above that (150 and
## 162 mm) the skirt covers the neck, so the view lifts the locked lid along the trip's path with no twist and no
## sound, looks at the real top from MOLD_PITCH, and puts it back as the camera releases. JarLid stays on and
## locked the whole time: no lid sounds, no gestures, no spoon, no smell.
const BRIM_MOLD_MM: Array[int] = [135, 142, 150, 162]


## The moldy look as it ships (collapsed, a slight sag), filled to `mm` of surface at rise 1.
static func moldy_at(mm: int) -> VisualParams:
	var p: VisualParams = look("low", true)
	p.rise = 1.0
	p.dome = StateLooks.look_for(&"moldy").dome
	p.level_m = float(mm) / 1000.0
	p.surface_m = p.level_m
	return p


func test_near_the_brim_the_mold_close_up_lifts_the_lid_only_when_the_glass_cant_see_the_top() -> void:
	var table: PackedStringArray = []
	for mm: int in BRIM_MOLD_MM:
		_new_world(moldy_at(mm))
		var label: String = "%d mm, moldy" % mm
		var rest: AABB = _lid_box()
		check(world.lid.locked, "%s: the lid is locked" % label)
		world._focus(&"mold")
		var left_early: bool = false
		for i: int in int(round(2.0 / DT)):
			_frame()
			left_early = left_early or (world.rig.focus_target == &"mold" and world.peeking() and world._peek_t < WorldView.LID_LEAD_T)
		var lifted: bool = world.peeking()
		table.append("    %-15s lid %-9s camera pitch %.0f, top %s" % [label, "lifted" if lifted else "on", world.rig.pitch,
				"seen" if not _lid_blocks() else "HIDDEN"])
		check_eq(world.rig.focus_target, &"mold", "%s: the mold close-up" % label)
		check(not _lid_blocks(), "%s: the camera sees the real top past the lid" % label)
		check(world.rig.camera.is_position_in_frustum(_top()), "%s: the top is in frame" % label)
		check(world.lid.is_on() and world.lid.t == 0.0 and world.lid.locked, "%s: JarLid stays on and locked" % label)
		check_eq(_count("lid_"), 0, "%s: no lid sounds" % label)
		check(not world.spoon.active(), "%s: no spoon" % label)
		check(not world._lid_gestures_ok(), "%s: no lid gestures" % label)
		check(not world.lift_allowed(), "%s: no lift" % label)
		if mm == 135:
			check(not lifted and _at_rest(rest), "135 mm: the glass sees the top, so the lid stays on")
		elif mm >= 150:
			check(lifted, "%s: the lid lifts off for the close-up" % label)
			check(not left_early, "%s: the camera leaves only once the lid is LID_LEAD_T along" % label)
			check_eq(world.rig.pitch, OrbitCamera.MOLD_PITCH, "%s: the close-up looks from MOLD_PITCH" % label)
			check(world.jar.covers[world.jar.visuals.cover].global_position.distance_to(rest.get_center()) > 0.05,
					"%s: the lid is away from the mouth" % label)
		world._on_focus_released()
		_frames(1.0)
		check(_at_rest(rest), "%s: the lid is back on after release" % label)
		check(not world.peeking(), "%s: the peek is over" % label)
		check_eq(_count("lid_"), 0, "%s: no lid sounds after release either" % label)
		check(world.lid.holders.is_empty(), "%s: no holder left" % label)
		_frames(1.0)
		check(not world.is_busy(), "%s: nothing left moving" % label)
	print("\n".join(table))


## D-133: a release mid-lift puts the lid straight back, the way it came, and the camera never leaves for the
## close-up. Reduce motion cuts the lid off and back on.
func test_the_mold_peek_goes_straight_back_on_a_cancel_and_cuts_with_reduce_motion() -> void:
	_new_world(moldy_at(162))
	var rest: AABB = _lid_box()
	world._focus(&"mold")
	_frames(0.2)
	check(world.peeking() and world._peek_t > 0.0, "lifting")
	check(world.rig.focus_target != &"mold", "the camera waits for the lid")
	world._on_focus_released()
	var falling: bool = true
	var last: float = world._peek_t
	for i: int in int(round(1.0 / DT)):
		_frame()
		falling = falling and world._peek_t <= last
		last = world._peek_t
	check(falling, "it only goes back down")
	check(_at_rest(rest), "back on")
	check(world.rig.focus_target != &"mold", "the camera never left for the close-up")
	check_eq(_count("lid_"), 0, "no lid sounds")
	# Reduce motion: the lid is off at once and the camera cuts; release puts it back at once.
	_new_world(moldy_at(162))
	world.set_reduce_motion(true)
	world._focus(&"mold")
	_frame()
	check_eq(world._peek_t, 2.0, "reduce motion: off at once")
	check_eq(world.rig.focus_target, &"mold", "reduce motion: the camera goes at once")
	check(not _lid_blocks(), "reduce motion: the top shows")
	world._on_focus_released()
	_frame()
	check(_at_rest(rest), "reduce motion: back on at once")
	check_eq(_count("lid_"), 0, "reduce motion: no lid sounds")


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
