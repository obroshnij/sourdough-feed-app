extends TestCase
## The jar camera (D-036, ux-design.md §6 and §15, test-plan AC-03). Gestures are driven through
## TouchGestures in pt and the rig is stepped with fixed deltas, so nothing depends on the clock.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0

var rig: OrbitCamera


func before_each() -> void:
	await U.tree_ready()
	rig = OrbitCamera.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(rig)
	rig.set_process(false)


func after_each() -> void:
	rig.queue_free()


func _step(seconds: float) -> void:
	for i: int in int(ceil(seconds / DT)):
		rig._process(DT)


func _drag(from: Vector2, delta: Vector2, steps: int) -> void:
	var g: TouchGestures = rig.gestures
	g.press(0, from, 0)
	for i: int in steps:
		g.move(0, from + delta * float(i + 1) / float(steps), 10 * (i + 1))


func test_home_pose_and_the_art_preview_pose() -> void:
	check_eq(rig.yaw, -12.0, "home yaw turns 12 deg toward the key side")
	check_eq(rig.pitch, 15.0, "pitch")
	check_close(rig.distance(), 0.58, 0.0, 1e-6, "distance")
	rig.set_pose(0.0, 15.0, 0.58, OrbitCamera.HOME_TARGET)
	var pos: Vector3 = rig.camera.global_position
	check_close(pos.y, 0.2551, 0.0, 0.0005, "camera y (art-direction §7)")
	check_close(pos.z, 0.5602, 0.0, 0.0005, "camera z (art-direction §7)")


## Phase 8 (architecture §18.7, ux §26.8): the horizontal part of a free drag turns the jar (jar_turned, in pt;
## JarHold turns 0.5 deg per pt), the vertical part pitches the camera, and the yaw never moves.
func test_orbit_rates_per_pt() -> void:
	var turned: Array[float] = [0.0]
	rig.jar_turned.connect(func(dx: float) -> void: turned[0] += dx)
	_drag(Vector2(100, 400), Vector2(40, 0), 4)
	check_close(turned[0], 40.0, 0.0, 0.01, "the horizontal drag goes to the jar in pt")
	check_eq(rig.yaw, OrbitCamera.HOME_YAW, "the camera's yaw stays at home")
	rig.gestures.release(0, Vector2(140, 400), 50)
	rig.stop_inertia()
	var p0: float = rig.pitch
	_drag(Vector2(100, 400), Vector2(0, 30), 3)
	check_close(rig.pitch - p0, 30.0 * 0.20, 0.01, 0.0, "pitch 0.20 deg per pt")


func test_long_drags_keep_the_yaw_and_pitch_settles() -> void:
	_drag(Vector2(0, 0), Vector2(10000, 0), 200)
	check_eq(rig.yaw, OrbitCamera.HOME_YAW, "a long horizontal drag never moves the yaw")
	_drag(Vector2(0, 0), Vector2(0, 10000), 200)
	check(rig.pitch <= 35.0 + 5.0 + 1e-6, "pitch <= 40 while held, got %s" % rig.pitch)
	rig.gestures.release(0, Vector2.ZERO, 5000)
	_step(2.0)
	check_eq(rig.yaw, OrbitCamera.HOME_YAW, "the yaw is still home")
	check_between(rig.pitch, -5.0, 35.0, "pitch settles inside")


## The drag's release sends its horizontal speed (pt per second) for the jar's inertia, a press stops the
## jar's spin, and a drag in a focus preset or a feed never turns the jar.
func test_turn_release_speed_press_stop_and_gates() -> void:
	var got: Array[float] = []
	var stops: Array[int] = [0]
	var turned: Array[float] = [0.0]
	rig.jar_turn_released.connect(func(v: float) -> void: got.append(v))
	rig.jar_turn_stopped.connect(func() -> void: stops[0] += 1)
	rig.jar_turned.connect(func(dx: float) -> void: turned[0] += dx)
	rig.now_ms = func() -> int: return 0
	var g: TouchGestures = rig.gestures
	g.press(0, Vector2(100, 400), 0)
	check_eq(stops[0], 1, "a press stops the jar's spin")
	for i: int in 6:
		g.move(0, Vector2(100 + 10 * (i + 1), 400), 16 * (i + 1))
		rig._process(DT)
	g.release(0, Vector2(160, 400), 100)
	check_eq(got.size(), 1, "one release")
	check(got.size() == 1 and got[0] > 100.0, "it carries the drag's speed, got %s" % [got])
	turned[0] = 0.0
	rig.focus_target = &"surface"
	_drag(Vector2(100, 400), Vector2(40, 0), 4)
	check_eq(turned[0], 0.0, "no turn in a focus preset")
	rig.gestures.release(0, Vector2(140, 400), 200)
	rig.focus_target = &""
	rig.feed_mode = true
	rig.route = OrbitCamera.ROUTE_ORBIT
	_drag(Vector2(100, 400), Vector2(40, 0), 4)
	check_eq(turned[0], 0.0, "no turn in a feed")


func test_pinch_zoom_range_with_band() -> void:
	var g: TouchGestures = rig.gestures
	g.press(0, Vector2(100, 400), 0)
	g.press(1, Vector2(200, 400), 0)
	for i: int in 40:
		g.move(1, Vector2(200 + 20 * (i + 1), 400), 10 * i)
	check(rig.zoom <= 2.2 * 1.08 + 1e-6, "zoom within 2.2x + 8%% while held, got %s" % rig.zoom)
	check(rig.zoom > 2.2, "a hard pinch reaches the band")
	g.release(1, Vector2(1000, 400), 500)
	g.release(0, Vector2(100, 400), 500)
	_step(1.0)
	check_between(rig.zoom, 1.0, 2.2, "settles inside 1.0 to 2.2")


func test_no_orbit_during_pinch_and_back_to_orbit_after() -> void:
	var g: TouchGestures = rig.gestures
	g.press(0, Vector2(100, 400), 0)
	g.press(1, Vector2(200, 400), 0)
	var turned: Array[float] = [0.0]
	rig.jar_turned.connect(func(dx: float) -> void: turned[0] += dx)
	g.move(0, Vector2(80, 400), 10)
	check_eq(turned[0], 0.0, "a pinch never turns the jar")
	g.release(1, Vector2(200, 400), 20)
	g.move(0, Vector2(90, 400), 30)
	check_close(turned[0], 10.0, 0.0, 0.01, "one finger left: the turn resumes without a jump")
	check_eq(rig.yaw, OrbitCamera.HOME_YAW, "and the yaw stays")


## 6B (architecture §15.2): the rig forwards a double tap to World, which lifts the jar, puts it back, or
## calls go_home(true) for today's 350 ms reset.
func test_double_tap_is_forwarded_and_go_home_eases() -> void:
	rig.set_pose(40.0, 30.0, 0.3, OrbitCamera.HOME_TARGET)
	var got: Array[Vector2] = []
	rig.double_tapped.connect(func(a: Vector2, b: Vector2) -> void:
		got.append(a)
		got.append(b))
	var g: TouchGestures = rig.gestures
	g.press(0, Vector2(200, 400), 1000)
	g.release(0, Vector2(200, 400), 1060)
	g.press(0, Vector2(205, 402), 1200)
	g.release(0, Vector2(205, 402), 1260)
	check_eq(got.size(), 2, "one double_tapped with both presses")
	var u: float = rig._pt_per_unit()
	check(got.size() == 2 and got[0].is_equal_approx(Vector2(200, 400) / u) and got[1].is_equal_approx(Vector2(205, 402) / u),
			"both presses in viewport units")
	check(not rig.is_animating(), "the rig no longer goes home by itself")
	rig.go_home(true)
	check(rig.is_animating(), "reset animates")
	_step(0.36)
	check_close(rig.yaw, OrbitCamera.HOME_YAW, 0.0, 0.1, "yaw home")
	check_close(rig.pitch, 15.0, 0.0, 0.1, "pitch home")
	check_close(rig.distance(), 0.58, 0.0, 0.001, "distance home")


func test_inertia_decays_with_tau_250ms() -> void:
	rig.pitch = 20.0
	rig.pitch_velocity = 10.0
	_step(1.25)
	check(absf(rig.pitch_velocity) < 0.1, "after 5 tau the speed is under 1%%, got %s" % rig.pitch_velocity)
	_step(10.0)
	var p: float = rig.pitch
	_step(1.0)
	check_close(rig.pitch, p, 0.0, 1e-9, "no drift after 10 s")


func test_reduce_motion_has_no_inertia() -> void:
	rig.reduce_motion = true
	rig.pitch = 20.0
	rig.pitch_velocity = 100.0
	_step(0.5)
	check_close(rig.pitch, 20.0, 0.0, 1e-6, "no coasting")


func test_focus_presets_and_release() -> void:
	rig.set_pose(20.0, 10.0, 0.5, OrbitCamera.HOME_TARGET)
	rig.focus(&"surface")
	_step(0.6)
	check_close(rig.pitch, 76.0, 0.0, 0.01, "surface preset at 76 deg (ux-design §10)")
	rig.release_focus()
	_step(0.6)
	check_close(rig.yaw, 20.0, 0.0, 0.01, "back to the player's yaw")
	check_close(rig.pitch, 10.0, 0.0, 0.01, "back to the player's pitch")


func test_jar_region_shifts_the_frame() -> void:
	rig.reduce_motion = true
	rig.set_jar_region(Rect2(0, 162, 375, 425), 667.0)
	var center: float = (162.0 + 425.0 * 0.5) / 667.0
	check_close(rig.frame_shift, 0.5 - center, 0.0, 1e-6, "target moves to the region center")
	check(rig.frame_shift < 0.0, "the iPhone SE region sits below the middle")


func test_bubbles_preset_stays_above_the_rim_at_every_rise() -> void:
	for rise: float in [1.0, 2.3, 3.0]:
		rig.starter_level_m = 0.030
		rig.starter_mid_y = JarGeometry.FLOOR_Y_M + 0.55 * 0.030 * rise
		rig.starter_top_y = JarGeometry.FLOOR_Y_M + 0.030 * rise + 0.008
		var pose: OrbitCamera.Pose = rig.focus_pose(&"bubbles")
		check_eq(pose.yaw, OrbitCamera.BUBBLES_YAW, "fixed yaw")
		check_close(rig.home_dist / pose.zoom, OrbitCamera.BUBBLES_DIST_M, 0.0, 1e-6, "fixed 0.36 m")
		var cam_y: float = pose.target.y + OrbitCamera.BUBBLES_DIST_M * sin(deg_to_rad(pose.pitch))
		var rim_y: float = JarGeometry.FLOOR_Y_M + 0.030 * rise
		check(cam_y >= rim_y, "rise %s: camera %s at or above the rim %s" % [rise, cam_y, rim_y])


func test_mold_preset_and_counter_clearance() -> void:
	rig.focus(&"mold")
	_step(0.6)
	check_eq(rig.focus_target, &"mold", "mold close-up exists")
	check(rig.distance() < 0.2, "a close-up")
	rig.release_focus()
	_step(0.6)
	rig.set_pose(0.0, -40.0, 0.58, OrbitCamera.HOME_TARGET)
	check(rig.camera.global_position.y >= OrbitCamera.COUNTER_CLEARANCE_M - 1e-6, "D-049: never below 20 mm")


## QA-P5-2: with a sheet open, UiRoot sends the band above it as the region. That band alone frames the
## jar: centered in it, the whole jar inside it, at every size QA measured. The old per-sheet shift came
## on top of the band's own and put the 17e feed's jar at [-104.8..225.0] in a [55..443] band.
func test_qa_p5_2_the_band_alone_frames_the_whole_jar() -> void:
	# [screen h, main region (plate bottom to bar top), the band above the feed, place and inspect sheets]
	# from QA's matrix at 100% text (test-plan §3B.11, Mac estimate).
	var cases: Dictionary[String, Array] = {
		"se": [667.0, Rect2(0, 172, 375, 415), [Rect2(0, 28, 375, 272), Rect2(0, 28, 375, 378), Rect2(0, 28, 375, 242)]],
		"17e": [844.0, Rect2(0, 199, 390, 531), [Rect2(0, 55, 390, 388), Rect2(0, 55, 390, 494), Rect2(0, 55, 390, 358)]],
		"17pro": [874.0, Rect2(0, 214, 402, 546), [Rect2(0, 70, 402, 403), Rect2(0, 70, 402, 509), Rect2(0, 70, 402, 373)]],
		"pro_max": [956.0, Rect2(0, 214, 440, 628), [Rect2(0, 70, 440, 485), Rect2(0, 70, 440, 591), Rect2(0, 70, 440, 455)]],
	}
	# The loose lid's top, which the framing extent includes (JAR_CENTER is half of it).
	var lid: Array[Vector3] = []
	for i: int in 24:
		var a: float = TAU * float(i) / 24.0
		lid.append(Vector3(sin(a) * JarGeometry.OUTER_RADIUS_M, 2.0 * OrbitCamera.JAR_CENTER.y, cos(a) * JarGeometry.OUTER_RADIUS_M))
	for label: String in cases:
		var h: float = cases[label][0]
		var main: Rect2 = cases[label][1]
		for band: Rect2 in cases[label][2]:
			rig.set_jar_region(main, h)
			_step(0.5)
			# UiRoot's order: sheet_opened first (the view no longer reframes on it), then the band.
			rig.set_jar_region(band, h)
			_step(0.5)
			var tag: String = "%s band [%.0f..%.0f]" % [label, band.position.y, band.end.y]
			check_close(rig.frame_shift, 0.5 - band.get_center().y / h, 0.0, 1e-6, "%s: centered in the band" % tag)
			var jar: Vector2 = jar_extent_pt(rig.camera, h, lid)
			check(jar.x >= band.position.y and jar.y <= band.end.y,
				"%s: the jar [%.1f..%.1f] stays inside it" % [tag, jar.x, jar.y])
			check(absf((jar.x + jar.y) * 0.5 - band.get_center().y) < 0.06 * band.size.y,
				"%s: and sits near its middle (jar mid %.1f, band mid %.1f)" % [tag, (jar.x + jar.y) * 0.5, band.get_center().y])
			rig.set_jar_region(main, h)
			_step(0.5)
			check_close(rig.frame_shift, 0.5 - main.get_center().y / h, 0.0, 1e-6, "%s: back to the main region on close" % tag)


## QA-P5-2 at 125% text: the place sheet grows until the band is ux-design §3's 160 pt minimum, which the
## matrix caught with the jar at [38.9..238.4] in the 17e's [55..215] band. The home distance stopped at
## FIT_DIST_MAX. Now the frustum widens past it, so the whole jar fits any band down to 160 pt with the
## same margins, the camera goes no farther back, and the main region gets the plain frustum back.
func test_qa_p5_2_a_160_pt_band_still_holds_the_whole_jar() -> void:
	# [screen h, main region, bands]: 160 pt under each safe top + 8, and the matrix's 125% place bands.
	var cases: Dictionary[String, Array] = {
		"se": [667.0, Rect2(0, 176, 375, 411), [Rect2(0, 28, 375, 160)]],
		"17e": [844.0, Rect2(0, 203, 390, 527), [Rect2(0, 55, 390, 160)]],
		"17pro": [874.0, Rect2(0, 218, 402, 542), [Rect2(0, 70, 402, 160)]],
		"pro_max": [956.0, Rect2(0, 218, 440, 624), [Rect2(0, 70, 440, 160), Rect2(0, 70, 440, 224)]],
	}
	var lid: Array[Vector3] = []
	for i: int in 24:
		var a: float = TAU * float(i) / 24.0
		lid.append(Vector3(sin(a) * JarGeometry.OUTER_RADIUS_M, 2.0 * OrbitCamera.JAR_CENTER.y, cos(a) * JarGeometry.OUTER_RADIUS_M))
	for label: String in cases:
		var h: float = cases[label][0]
		var main: Rect2 = cases[label][1]
		for band: Rect2 in cases[label][2]:
			rig.set_jar_region(main, h)
			_step(0.5)
			check_close(rig.frame_scale, 1.0, 0.0, 1e-9, "%s: the main region needs no wider frustum" % label)
			rig.set_jar_region(band, h)
			_step(0.5)
			var tag: String = "%s band [%.0f..%.0f]" % [label, band.position.y, band.end.y]
			check(rig.distance() <= OrbitCamera.FIT_DIST_MAX + 1e-6,
				"%s: the camera stays within %.2f m (%.3f)" % [tag, OrbitCamera.FIT_DIST_MAX, rig.distance()])
			check(rig.frame_scale > 1.0, "%s: the frustum widens instead (x%.3f)" % [tag, rig.frame_scale])
			var jar: Vector2 = jar_extent_pt(rig.camera, h, lid)
			check(jar.x >= band.position.y and jar.y <= band.end.y,
				"%s: the jar [%.1f..%.1f] stays inside it" % [tag, jar.x, jar.y])
			check(jar.y - jar.x > 0.8 * band.size.y,
				"%s: and still fills it (%.1f of %.0f pt)" % [tag, jar.y - jar.x, band.size.y])
			check(absf((jar.x + jar.y) * 0.5 - band.get_center().y) < 0.06 * band.size.y,
				"%s: near its middle (jar mid %.1f, band mid %.1f)" % [tag, (jar.x + jar.y) * 0.5, band.get_center().y])
			rig.set_jar_region(main, h)
			_step(0.5)
			check_close(rig.frame_scale, 1.0, 0.0, 1e-9, "%s: the plain frustum is back on close" % tag)


## A new region is one reframe: the shift and the home distance ease together over REFRAME_S with a
## cubic ease-out (the sheet's own curve), never past either end. The first region frames at once.
func test_a_new_region_eases_shift_and_distance_together() -> void:
	var main := Rect2(0, 199, 390, 531)
	var band := Rect2(0, 55, 390, 388)
	rig.set_jar_region(main, 844.0)
	check(not rig.is_reframing(), "the first region frames at once (under the launch cover)")
	var d0: float = rig.frame_dist
	var s0: float = rig.frame_shift
	rig.set_jar_region(band, 844.0)
	var d1: float = rig.home_dist
	var s1: float = 0.5 - band.get_center().y / 844.0
	check(d1 > d0, "a shorter band moves the camera back so the jar fits (%.3f to %.3f m)" % [d0, d1])
	check_close(rig.frame_dist, d0, 0.0, 1e-9, "no jump in size on the frame the region arrives")
	var t: float = 0.0
	var prev_d: float = d0
	var monotonic: bool = true
	while rig.is_reframing() and t < 1.0:
		rig._process(DT)
		t += DT
		monotonic = monotonic and rig.frame_dist >= prev_d - 1e-9 and rig.frame_dist <= d1 + 1e-9
		prev_d = rig.frame_dist
		if absf(t - OrbitCamera.REFRAME_S * 0.5) < DT * 0.5:
			var k: float = 1.0 - pow(0.5, 3.0)
			check_close(rig.frame_dist, lerpf(d0, d1, k), 0.0, 0.01, "half way: the cubic ease-out")
			check_close(rig.frame_shift, lerpf(s0, s1, k), 0.0, 0.01, "and the shift on the same curve")
	check(monotonic, "the distance never goes past either end")
	check_close(t, OrbitCamera.REFRAME_S, 0.0, DT + 1e-6, "done in %.2f s" % OrbitCamera.REFRAME_S)
	check_close(rig.frame_dist, d1, 0.0, 1e-9, "at the new home distance")
	check_close(rig.distance(), d1, 0.0, 1e-9, "distance() follows it")
	rig.reduce_motion = true
	rig.set_jar_region(main, 844.0)
	check(not rig.is_reframing(), "reduce motion: a cut")
	check_close(rig.frame_dist, rig.home_dist, 0.0, 1e-9, "at once")


## Top and bottom of the jar's glass rims on screen in pt, from the camera's own projection, so it needs
## no viewport size (KEEP_HEIGHT: the vertical frustum doesn't depend on the aspect).
static func jar_extent_pt(cam: Camera3D, screen_h_pt: float, extra: Array[Vector3] = []) -> Vector2:
	var pts: Array[Vector3] = extra.duplicate()
	for i: int in 24:
		var a: float = TAU * float(i) / 24.0
		var p := Vector3(sin(a) * JarGeometry.OUTER_RADIUS_M, 0.0, cos(a) * JarGeometry.OUTER_RADIUS_M)
		pts.append(p)
		pts.append(p + Vector3(0.0, JarGeometry.HEIGHT_M, 0.0))
	var proj: Projection = cam.get_camera_projection()
	var view: Transform3D = cam.global_transform.affine_inverse()
	var lo: float = INF
	var hi: float = -INF
	for p: Vector3 in pts:
		var c: Vector3 = view * p
		var v: Vector4 = proj * Vector4(c.x, c.y, c.z, 1.0)
		var y_pt: float = (1.0 - v.y / v.w) * 0.5 * screen_h_pt
		lo = minf(lo, y_pt)
		hi = maxf(hi, y_pt)
	return Vector2(lo, hi)
