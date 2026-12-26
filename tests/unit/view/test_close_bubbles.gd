extends TestCase
## Phase 8 close-up bubbles (art-direction §25.2, §25.8.6 and §25.9.2, D-128):
## - The starter binds side mask v2 and its gradient taps step 1.5 texels in each axis of each mask (TAP_SIDE for
##   the 2048 x 512 side mask, TAP_TOP for the 512 x 512 top mask), not 1.5 / 512 on u.
## - The side layer reads its own amounts, side_density and side_size (VisualMapper, T1); the cap keeps
##   bubble_density and bubble_size.
## - The cap pass uses art's built numbers, and all of the pocket depth sits behind p8_depth, which follows the
##   camera's zoom: 0 at the 1x home view (its approved look), 1 from 1.5x. QA's dbg_close_bubbles_off holds it at 0.
## - The bubbles close-up turns the jar to 175 over 0.9 s when big_bubble shows, a cut under reduce motion, and only
##   with mask v2 bound.
## Headless never compiles shaders: the shader checks read its source. The windowed check is in the report.

const U := preload("res://tests/unit/view/view_test_util.gd")
const SHADER: String = "res://src/view/shaders/starter.gdshader"
const DT: float = 1.0 / 60.0
const REGION: Rect2 = Rect2(0.0, 191.0, 390.0, 531.0)
const SCREEN_H_PT: float = 844.0
## art §25.8.6, the cap pass as built.
const CAP_NUMBERS: Dictionary[String, float] = {
	"P8_CAP_WALL": 0.05, "P8_CAP_LIT": 0.82, "P8_CAP_SHADOW": 0.74, "P8_CAP_CORE": 0.64, "P8_CAP_EDGE": 0.55,
	"P8_CAP_NEAR": 0.16, "P8_CAP_RIM": 0.26, "P8_PIT_SPEC": 0.20,
}

var jar: JarView = null
var world: WorldView = null
var vp: SubViewport = null
var _ms: int = 100000


func before_each() -> void:
	await U.tree_ready()


func after_each() -> void:
	QualityTier.dbg_close_bubbles_off = false
	if jar != null:
		jar.free()
		jar = null
	if vp != null:
		vp.free()
		vp = null
		world = null


func _bus() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node(^"Bus")


func _new_world(p: VisualParams) -> void:
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = SCREEN_H_PT
	vp = SubViewport.new()
	vp.size = Vector2i(390, 844)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	vp.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	world.set_visuals(p)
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


func _depth_param(j: JarView) -> float:
	return float(j.starter_mat.get_shader_parameter(&"p8_depth"))


func test_the_taps_step_one_and_a_half_texels_of_each_mask() -> void:
	var src: String = U.source(SHADER)
	check(src.contains("const vec2 TAP_SIDE = vec2(1.5 / 2048.0, 1.5 / 512.0);"), "TAP_SIDE: 1.5 texels of the 2048 x 512 side mask")
	check(src.contains("const float TAP_TOP = 1.5 / 512.0;"), "TAP_TOP: 1.5 texels of the 512 x 512 top mask")
	check(not src.contains("const float TAP ="), "the old shared TAP is gone")
	check(src.contains("uv_side + vec2(TAP_SIDE.x, 0.0)") and src.contains("uv_side - vec2(0.0, TAP_SIDE.y)"), "the side gradient uses TAP_SIDE")
	jar = U.make_jar()
	check(jar.side_mask_v2, "side mask v2 is in the build and bound")
	var tex: Texture2D = jar.starter_mat.get_shader_parameter(&"side_mask") as Texture2D
	check(tex != null and tex.resource_path == JarView.SIDE_MASK_V2, "side_mask is v2 (%s)" % (tex.resource_path if tex != null else "none"))
	check_eq(tex.get_width(), 2048, "v2 is 2048 wide, like the wrap mask TAP_SIDE is sized for")
	check_eq(tex.get_height(), 512, "and 512 high")


func test_the_side_layer_reads_its_own_amounts() -> void:
	var src: String = U.source(SHADER)
	check(src.contains("float size_s = clamp(side_size * (0.85 + 0.3 * hfrac) + big, 0.0, 1.0);"), "the side size comes from side_size")
	check(src.contains("vec3 fs = feature(ms, side_density, size_s);"), "the side density comes from side_density")
	check(not src.contains("p8_side_density") and not src.contains("p8_side_size"), "no prototype overrides")
	var u: Dictionary[String, String] = U.uniforms(SHADER)
	check(u.has("side_density") and u.has("side_size"), "both are uniforms (starter_common)")
	jar = U.make_jar()
	var p: VisualParams = StateLooks.look_for(&"at_peak")
	p.side_density = 0.37
	p.side_size = 0.61
	jar.apply_visuals(p)
	check_close(float(jar.starter_mat.get_shader_parameter(&"side_density")), 0.37, 0.0, 1e-6, "side_density reaches the starter")
	check_close(float(jar.starter_mat.get_shader_parameter(&"side_size")), 0.61, 0.0, 1e-6, "side_size reaches the starter")


## The dev looks (scrubber, share check) carry the side amounts too, as VisualMapper derives them, or their sides
## would show no bubbles.
func test_the_dev_looks_carry_the_side_amounts() -> void:
	var peak: VisualParams = StateLooks.look_for(&"at_peak")
	check_close(peak.side_density, VisualMapper.side_density_of(2.3), 0.0, 1e-6, "at_peak: the table's density at rise 2.3")
	check_close(peak.side_size, VisualMapper.side_size_of(2.3), 0.0, 1e-6, "and its size")
	check(peak.side_density > 0.5 and peak.side_size > 0.3, "a peak's side is busy (%.2f, %.2f)" % [peak.side_density, peak.side_size])
	var falling: VisualParams = StateLooks.look_for(&"collapsing")
	check_close(falling.side_density, VisualMapper.side_density_of(2.1), 0.0, 1e-6, "collapsing keeps 0.2 of its peak line (2.3)")
	var fresh: VisualParams = StateLooks.look_for(&"freshly_fed")
	check(fresh.side_density < peak.side_density, "a fresh feed has fewer")
	check_eq(StateLooks.look_for(&"moldy").side_density, 0.0, "moldy: none, as the mapper gates it")


func test_the_cap_pass_uses_arts_numbers_behind_p8_depth() -> void:
	for k: String in CAP_NUMBERS:
		check_close(U.shader_const(SHADER, k), CAP_NUMBERS[k], 0.0, 1e-6, k)
	var u: Dictionary[String, String] = U.uniforms(SHADER)
	check(u.has("p8_depth") and u.has("key_dir_world"), "p8_depth and key_dir_world are uniforms")
	for proto: String in ["p8_cap", "p8_k_side", "p8_k_top", "p8_cap_wall", "p8_cap_rim"]:
		check(not u.has(proto), "no prototype uniform %s" % proto)
	var src: String = U.source(SHADER)
	check(src.contains("uniform float p8_depth = 0.0;"), "p8_depth defaults to 0, the home view's look")
	# All the pocket work runs in one branch, so the 1x view pays for none of it.
	var at: int = src.find("if (p8_depth > 0.0) {")
	check(at > 0, "the pocket block is behind p8_depth")
	check(src.find("pocket_wall(", at) > at and src.find("cav_t_new", at) > at, "pocket_wall and the cap pass sit in it")
	check(src.contains("float rim_t = p8_depth * P8_CAP_RIM"), "the near-lip highlight scales with p8_depth")
	jar = U.make_jar()
	jar.apply_look(ViewLook.new(), WorldView.KEY_DIR.normalized(), WorldView.RIM_DIR.normalized())
	var key: Vector3 = jar.starter_mat.get_shader_parameter(&"key_dir_world") as Vector3
	check(key.is_equal_approx(WorldView.KEY_DIR.normalized()), "the key direction reaches the starter (%s)" % key)


func test_the_depth_follows_the_zoom_from_zero_at_home() -> void:
	check_eq(JarView.close_depth_for(1.0), 0.0, "1x: the home view's approved look")
	check_eq(JarView.close_depth_for(JarView.CLOSE_FROM_ZOOM), 0.0, "none up to %.2fx" % JarView.CLOSE_FROM_ZOOM)
	check_eq(JarView.close_depth_for(JarView.CLOSE_FULL_ZOOM), 1.0, "full from %.2fx" % JarView.CLOSE_FULL_ZOOM)
	check_eq(JarView.close_depth_for(OrbitCamera.HELD_ZOOM_MAX), 1.0, "and at the held zoom's 3x")
	var bubbles_zoom: float = OrbitCamera.HOME_DISTANCE / OrbitCamera.BUBBLES_DIST_M
	check_eq(JarView.close_depth_for(bubbles_zoom), 1.0, "the bubbles close-up (%.2fx) gets the full depth" % bubbles_zoom)
	var prev: float = 0.0
	var mono: bool = true
	for i: int in 41:
		var d: float = JarView.close_depth_for(1.0 + 0.05 * float(i))
		mono = mono and d >= prev
		prev = d
	check(mono, "it never falls as the zoom grows")
	jar = U.make_jar()
	check_eq(_depth_param(jar), 0.0, "a new jar starts at 0")
	jar.set_close_depth(2.0)
	check_eq(_depth_param(jar), 1.0, "2x: 1")
	jar.set_close_depth(1.0)
	check_eq(_depth_param(jar), 0.0, "back home: 0")
	QualityTier.dbg_close_bubbles_off = true
	jar.set_close_depth(2.0)
	check_eq(_depth_param(jar), 0.0 if OS.is_debug_build() else 1.0, "dbg_close_bubbles_off holds 0 in a debug build")


func test_the_world_sets_the_depth_from_its_camera() -> void:
	_new_world(StateLooks.look_for(&"at_peak"))
	check_eq(_depth_param(world.jar), 0.0, "home: 0")
	_bus().emit_signal(&"camera_focus_requested", &"bubbles")
	_frames(0.7)
	check(world.rig.zoom >= JarView.CLOSE_FULL_ZOOM, "at the bubbles close-up (%.2fx)" % world.rig.zoom)
	check_eq(_depth_param(world.jar), 1.0, "the bubbles close-up: 1")
	_bus().emit_signal(&"camera_focus_released")
	_frames(0.7)
	check_eq(_depth_param(world.jar), 0.0, "back home: 0")


func test_the_bubbles_close_up_turns_to_the_big_bubble() -> void:
	var p: VisualParams = StateLooks.look_for(&"at_peak")
	p.big_bubble = 1.0
	_new_world(p)
	world._on_jar_turned(-40.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	check(world.bubble_turn_wanted(), "v2 bound and the big bubble on")
	_bus().emit_signal(&"camera_focus_requested", &"bubbles")
	var steps: int = 0
	while world.hold.is_moving() and steps < 200:
		_frame()
		steps += 1
	check_close(float(steps) * DT, WorldView.BUBBLE_TURN_S, 0.0, 2.0 * DT, "over %.1f s (%d frames)" % [WorldView.BUBBLE_TURN_S, steps])
	check_close(wrapf(world.hold.turn_deg, -180.0, 180.0), WorldView.BUBBLE_SPOT_DEG, 0.0, 1e-3, "it ends at 175 (art §25.9.2)")
	_bus().emit_signal(&"camera_focus_released")
	_frames(0.7)
	world.set_reduce_motion(true)
	world._on_jar_turned(30.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	_bus().emit_signal(&"camera_focus_requested", &"bubbles")
	check_close(wrapf(world.hold.turn_deg, -180.0, 180.0), WorldView.BUBBLE_SPOT_DEG, 0.0, 1e-3, "reduce motion: a cut to 175")
	check(not world.hold.is_moving(), "with nothing left to move")
	_bus().emit_signal(&"camera_focus_released")
	_frames(0.7)
	# The wrap mask has no better turn than 0 (art §25.9.2), so no turn without v2.
	world.set_reduce_motion(false)
	world.jar.side_mask_v2 = false
	world._on_jar_turned(60.0 / JarHold.TURN_DEG_PER_PT)
	_frame()
	var kept: float = world.hold.turn_deg
	_bus().emit_signal(&"camera_focus_requested", &"bubbles")
	_frames(1.0)
	check_close(world.hold.turn_deg, kept, 0.0, 1e-4, "on the wrap mask the turn stays")
	_bus().emit_signal(&"camera_focus_released")
	_frames(0.7)
