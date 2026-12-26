extends TestCase
## The pour streams (art-direction §25.1 and §25.8.2, architecture §18.8 and §18.9): the meshes built once in code
## and their triangles against D-131's 19k feed budget, the fall times, the aimed landing, one stream at a time,
## the tail after a stop, reduce motion, QA's dbg_streams_off switch, the opaque-pass rules in the shaders, and
## FeedFrameTrace's `stream` column. Headless never compiles shaders, so shader checks read the source text.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
const SHADERS: Array[String] = [PourStreams.SHADER_WATER, PourStreams.SHADER_LANDING, PourStreams.SHADER_DROPS,
	PourStreams.SHADER_FLOUR, PourStreams.SHADER_CLUMPS, PourStreams.SHADER_STARTER]
## Art §25.8.2's per-stream estimates, and the heaviest stream verify_glb.py counts in the 19k feed set.
const ART_TRIS: Dictionary[PourStreams.Kind, int] = {
	PourStreams.Kind.WATER: 1550, PourStreams.Kind.FLOUR: 1200, PourStreams.Kind.STARTER: 2030,
}
const HEAVIEST_IN_BUDGET: int = 2030


func _streams() -> PourStreams:
	var s := PourStreams.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	return s


## Pours `k` from 155 mm above the landing for `seconds`.
func _pour(s: PourStreams, k: PourStreams.Kind, seconds: float, rate: float = 20.0) -> void:
	var spout := Vector3(0.024, 0.2, 0.0)
	var v: Vector3 = PourStreams.exit_dir(Vector3.LEFT, 30.0) * PourStreams.EXIT_SPEED[k]
	for i: int in int(round(seconds / DT)):
		s.pour(k, spout, v, 0.045, rate, DT)
		s.step(DT)


func test_the_meshes_are_built_once_within_arts_triangles_and_the_19k_feed() -> void:
	await U.tree_ready()
	var s: PourStreams = _streams()
	check_eq(PourStreams.mesh_tris(s.water.mesh), PourStreams.WATER_SIDES * (PourStreams.WATER_RINGS - 1) * 2,
			"water: a 14 x 40 tube, no caps")
	check_eq(PourStreams.mesh_tris(s.flour.mesh), 624, "flour: a 9 x 40 ribbon, 624 triangles (art §25.1)")
	check_eq(PourStreams.mesh_tris(s.starter.mesh), PourStreams.STARTER_SIDES * (PourStreams.STARTER_RINGS - 1) * 2,
			"starter: a 16 x 64 tube, its end closing in the shader")
	check_eq(PourStreams.mesh_tris(s.drops.multimesh.mesh), 20, "a droplet is a 20-triangle sphere")
	check_eq(s.drops.multimesh.instance_count + s.clumps.multimesh.instance_count + s.puff.amount, 62,
			"8 droplets, 6 clumps and 48 puff quads: under art §9's 64 instances")
	var heaviest: int = 0
	for k: PourStreams.Kind in ART_TRIS:
		var n: int = s.kind_tris(k)
		heaviest = maxi(heaviest, n)
		check(n <= ART_TRIS[k] + 50, "%s: %d triangles, about art's %d" % [PourStreams.Kind.keys()[k], n, ART_TRIS[k]])
	check(heaviest <= HEAVIEST_IN_BUDGET,
			"the heaviest stream, %d triangles, fits the %d verify_glb.py counts in D-131's 19k" % [heaviest, HEAVIEST_IN_BUDGET])
	check_eq(s.kind_tris(PourStreams.Kind.HOOCH), s.kind_tris(PourStreams.Kind.WATER), "the hooch is the water's tube")
	for n: Node in s.get_children():
		var g := n as GeometryInstance3D
		check_eq(g.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % n.name)
	check(s.water.custom_aabb.has_point(Vector3(-0.142, 0.05, 0.0)) and s.water.custom_aabb.has_point(Vector3(0.0, 0.2, 0.0)),
			"the bounds hold the bowl and the jar's mouth, so a bent stream is never culled")
	print("STREAMS water %d, flour %d, starter %d triangles" % [s.kind_tris(PourStreams.Kind.WATER),
			s.kind_tris(PourStreams.Kind.FLOUR), s.kind_tris(PourStreams.Kind.STARTER)])
	s.free()


func test_fall_times_match_arts_numbers() -> void:
	var water: Vector3 = PourStreams.exit_dir(Vector3.LEFT, 30.0) * 0.30
	check_close(PourStreams.fall_time(0.155, water.y, 0.0), 0.165, 0.0, 0.004, "water falls 155 mm in about 0.165 s")
	check_close(PourStreams.fall_time(0.116, -0.06, 0.0), 0.148, 0.0, 0.002, "the starter falls 116 mm in 0.148 s")
	check_eq(PourStreams.fall_time(0.0, -0.1, 0.05), 0.0, "nothing to fall: 0")
	var src: String = U.source(PourStreams.SHADER_WATER)
	check(src.contains("(-vy + sqrt(vy * vy + 2.0 * gravity * h)) / gravity"), "the shaders' fall_time() is the same")
	check(src.contains("spout + exit_vel * tau + vec3(0.0, -0.5 * gravity * tau * tau, 0.0)"), "and so is the path")
	var d: Vector3 = PourStreams.exit_dir(Vector3(1.0, 0.0, 0.0), 40.0)
	check_close(rad_to_deg(asin(-d.y)), 40.0, 0.0, 1e-3, "40 degrees below a level lip")
	d = PourStreams.exit_dir(Vector3(1.0, -1.0, 0.0).normalized(), 30.0)
	check_close(rad_to_deg(asin(-d.y)), 75.0, 0.0, 1e-3, "30 more below a lip already 45 down")


func test_the_landing_is_aimed_inside_the_mouth_or_the_bowl() -> void:
	var inner: float = JarGeometry.INNER_RADIUS_M - HandFeedView.STREAM_GLASS_GAP_M
	var spout := Vector3(0.024, 0.20, 0.0)
	var jet: Vector3 = PourStreams.exit_dir(Vector3.LEFT, 0.0) * 0.30
	var natural: Vector3 = PourStreams.path_at(spout, jet, PourStreams.fall_time(spout.y, jet.y, 0.045))
	check(Vector2(natural.x, natural.z).length() > inner, "a real jet would hit the far glass (%.1f mm out)" % (natural.x * 1000.0))
	var v: Vector3 = PourStreams.aim(spout, jet, 0.30, 0.045, Vector3.ZERO, inner)
	var land: Vector3 = PourStreams.path_at(spout, v, PourStreams.fall_time(spout.y, v.y, 0.045))
	check_close(Vector2(land.x, land.z).length(), inner, 0.0, 1e-5, "aimed, it lands at the edge of the allowed disc")
	check_close(land.y, 0.045, 0.0, 1e-5, "on the surface")
	check_eq(v.y, jet.y, "the vertical speed is kept, so the fall time is too")
	var slow: Vector3 = PourStreams.exit_dir(Vector3.LEFT, 40.0) * 0.12
	check_eq(PourStreams.aim(Vector3(0.01, 0.2, 0.0), slow, 0.12, 0.045, Vector3.ZERO, inner), slow,
			"a stream already landing inside is left alone")


func test_one_stream_at_a_time_with_a_tail_after_the_stop() -> void:
	await U.tree_ready()
	var s: PourStreams = _streams()
	check(not s.busy() and s.shown_tris() == 0, "nothing shows before a pour")
	_pour(s, PourStreams.Kind.WATER, 0.5)
	check(s.water.visible and s.landing.visible and s.drops.visible, "water: its tube, its landing and droplets")
	check_close(float(s.water_mat.get_shader_parameter(&"t_start")), 0.5 - DT, 0.0, 1e-4, "its clock runs from the lip")
	_pour(s, PourStreams.Kind.FLOUR, 0.5)
	check(not s.water.visible and not s.landing.visible and s.flour.visible and s.clumps.visible, "flour replaces it")
	check(s.mound.visible and s.puff.visible and s.puff.emitting, "the mound and the puff where it lands")
	check(s.puff_mat.billboard_keep_scale, "the puff's billboards keep their scale (else each quad is 1 m wide)")
	check(s.puff.scale_amount_max * (s.puff.mesh as QuadMesh).size.x <= 0.0045, "puff quads 4.4 mm across at most")
	check(s.shown_tris() <= s.kind_tris(PourStreams.Kind.FLOUR), "only flour's triangles show")
	s.stop()
	var tf: float = PourStreams.fall_time(0.2, (PourStreams.exit_dir(Vector3.LEFT, 30.0) * 0.12).y, 0.045)
	s.step(tf * 0.5)
	check(s.flour.visible and s.busy(), "the tail is still falling")
	check(not s.puff.emitting, "no new dust once it stopped")
	s.step(tf * 0.5 + PourStreams.MOUND_SINK_S + 0.01)
	check(not s.busy() and s.shown_tris() == 0, "gone once the tail lands and the mound sinks")
	_pour(s, PourStreams.Kind.HOOCH, 0.3)
	_pour(s, PourStreams.Kind.STARTER, 0.2)
	check_close(float(s.starter_mat.get_shader_parameter(&"t_start")), 0.5 - DT, 0.0, 1e-4,
			"the jar's starter follows its hooch from the same lip, no new start")
	check(s.starter.visible and not s.water.visible, "the rope replaces the hooch")
	s.cut()
	check(not s.busy() and s.shown_tris() == 0, "a cut hides it at once")
	s.free()


func test_reduce_motion_drops_the_splash_and_the_puff() -> void:
	await U.tree_ready()
	var s: PourStreams = _streams()
	s.reduce_motion = true
	_pour(s, PourStreams.Kind.WATER, 0.5)
	check(s.water.visible and s.landing.visible, "the water and its puddle still show")
	check(not s.drops.visible, "no droplets")
	check_eq(float(s.landing_mat.get_shader_parameter(&"splash_on")), 0.0, "no crown and no ripples")
	_pour(s, PourStreams.Kind.FLOUR, 0.5)
	check(not s.puff.visible and not s.puff.emitting, "no dust puff")
	check(s.flour.visible and s.mound.visible, "the curtain and the mound still show")
	s.free()


func test_qa_streams_off_hides_the_stream_but_not_the_pour() -> void:
	await U.tree_ready()
	var s: PourStreams = _streams()
	check(QualityTier.dbg_streams_off == false and QualityTier.dbg_close_bubbles_off == false, "both switches start off")
	QualityTier.dbg_streams_off = true
	check_eq(QualityTier.streams_off(), OS.is_debug_build(), "read live, and only in a debug build")
	_pour(s, PourStreams.Kind.STARTER, 0.5)
	check(s.busy() and s.kind == PourStreams.Kind.STARTER, "the pour goes on")
	check_eq(s.shown_tris(), 0, "with nothing drawn")
	check(QualityTier.dev_line().contains("streams off"), "the F3 line says so: %s" % QualityTier.dev_line())
	QualityTier.dbg_streams_off = false
	s.step(DT)
	check(s.starter.visible, "back on the next frame")
	check_eq(QualityTier.dev_line(), "", "and the F3 line is empty again")
	s.free()


func test_the_shaders_stay_in_the_opaque_pass() -> void:
	for path: String in SHADERS:
		var src: String = U.source(path)
		var name: String = path.get_file()
		check(not src.contains("SCREEN_TEXTURE") and not src.contains("hint_screen_texture"), "%s reads no screen" % name)
		check(not src.contains("blend_") and not src.contains("depth_draw_always"), "%s blends nothing" % name)
		if src.contains("ALPHA ="):
			check(src.contains("ALPHA_SCISSOR_THRESHOLD"), "%s cuts its alpha with a scissor (D-009)" % name)
		var u: Dictionary[String, String] = U.uniforms(path)
		for k: String in ["spout", "exit_vel", "gravity", "land_y", "exit_speed", "rate", "t_start", "t_stop", "t_now"]:
			check(u.has(k), "%s has the uniform %s" % [name, k])
	check(U.source(PourStreams.SHADER_FLOUR).contains("ALPHA_SCISSOR_THRESHOLD = 0.5"), "the flour's scissor is at 0.5")
	var ps: String = FileAccess.get_file_as_string("res://src/view/pour_streams.gd")
	check(not ps.contains("GPUParticles3D.new"), "no GPUParticles (art §25.8.2)")


func test_the_frame_trace_names_the_pour_in_its_stream_column() -> void:
	var header: PackedStringArray = FeedFrameTrace.CSV_HEADER.split(",")
	check_eq(header[header.size() - 1], "stream", "the stream column comes last, so older parsers read the rest")
	var t := FeedFrameTrace.new("streams")
	t.keep_rows = true
	var pos: Dictionary[StringName, Vector3] = {}
	t.record(0, DT, 60, &"idle", pos)
	t.record(16667, DT, 60, &"idle", pos, {"stream": "water"})
	t.record(33333, DT, 60, &"idle", pos)
	check_eq(t.rows.size(), 2, "two rows after the first frame")
	check_eq(t.rows[0].split(",").size(), header.size(), "a row has every column")
	check(t.rows[0].ends_with(",water"), "a frame with water: %s" % t.rows[0])
	check(t.rows[1].ends_with(","), "a frame with no stream leaves the cell empty")
