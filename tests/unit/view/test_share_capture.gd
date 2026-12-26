extends TestCase
## ShareCapture (architecture §18.2 step 2, art §25.4, D-128), headless. The test runner has no renderer, so the
## answer is the flat card color at the requested size; the windowed check (src/view/dev/share_check.gd) looks at
## the drawn picture. Here:
## - Bus.jar_picture_requested is answered once by Bus.jar_picture_ready with the same id and an RGBA8 image of the
##   requested size, and a [share] capture_ms probe line is printed.
## - The card's SubViewport: its own World3D, UPDATE_ONCE, scaling 1.0, the main viewport's MSAA, the requested size.
## - Its jar comes from the request's visuals (which stay unchanged), shows the live turn, its cover seated, no pops,
##   and the live jar is not touched. The slab, backdrop, lights and camera follow art §25.4's numbers.

const U := preload("res://tests/unit/view/view_test_util.gd")

var world: WorldView = null
var vp: SubViewport = null
var answers: Array[int] = []
var images: Array[Image] = []


func before_each() -> void:
	await U.tree_ready()
	_bus().connect(&"jar_picture_ready", _on_ready)


func after_each() -> void:
	_bus().disconnect(&"jar_picture_ready", _on_ready)
	answers.clear()
	images.clear()
	if vp != null:
		vp.free()
		vp = null
		world = null


func _bus() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node(^"Bus")


func _on_ready(request_id: int, image: Image) -> void:
	answers.append(request_id)
	images.append(image)


func _captures() -> int:
	return (Engine.get_main_loop() as SceneTree).root.find_children("*", "ShareCapture", true, false).size()


func _new_world() -> void:
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	vp = SubViewport.new()
	vp.size = Vector2i(390, 844)
	vp.msaa_3d = Viewport.MSAA_4X
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	vp.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	world.set_visuals(StateLooks.look_for(&"at_peak"))


func test_a_request_is_answered_with_its_id_and_size() -> void:
	_new_world()
	check(not ShareCapture.can_draw(), "the runner is headless")
	check(world.share != null and world.share.get_parent() == world, "World owns a ShareCapture")
	var v: VisualParams = StateLooks.look_for(&"at_peak")
	# Another test's World still in the tree would answer too, so this counts the ids, not the answers.
	var others: int = _captures() - 1
	_bus().emit_signal(&"jar_picture_requested", 42, Vector2i(108, 135), v)
	check_eq(answers.size(), 1 + others, "one answer per ShareCapture (%d other Worlds alive)" % others)
	check(answers.all(func(i: int) -> bool: return i == 42), "each for request 42 (%s)" % [answers])
	var img: Image = images[0] if not images.is_empty() else null
	check(img != null and not img.is_empty(), "with an image")
	if img != null:
		check_eq(img.get_size(), Vector2i(108, 135), "at the requested size")
		check_eq(img.get_format(), Image.FORMAT_RGBA8, "RGBA8")
		check(img.get_pixel(5, 5).is_equal_approx(ShareCapture.CARD_COLOR), "headless: the flat card color")
	check(world.share.last_probe.begins_with("[share] capture_ms "), "the probe line (%s)" % world.share.last_probe)
	check(world.share.last_probe.ends_with("(Mac estimate)"), "labeled an estimate on the Mac (%s)" % world.share.last_probe)
	check_eq(ShareCapture.timing_label("macOS"), "Mac estimate", "macOS reads Mac estimate")
	check_eq(ShareCapture.timing_label("iOS"), "device", "iOS reads device")
	answers.clear()
	images.clear()
	_bus().emit_signal(&"jar_picture_requested", 43, Vector2i(1080, 1350), v)
	check(not answers.is_empty() and answers.all(func(i: int) -> bool: return i == 43),
			"a second request gets its own answer (%s)" % [answers])
	check(not images.is_empty() and images[0].get_size() == Vector2i(1080, 1350), "at its own size")
	check(world.share.last_probe.contains("1080x1350"), "this World's capture drew it")
	check(world.share.pending.is_empty(), "nothing left pending")
	check_eq(world.share.get_child_count(), 0, "no viewport left behind")


func test_the_card_viewport_follows_art_and_leaves_the_live_jar_alone() -> void:
	_new_world()
	world.hold.drag_turn(137.0 / JarHold.TURN_DEG_PER_PT)
	world._process(0.0)
	var live_turn: Basis = world.jar.turn_node.basis
	var live_glass: Material = world.jar.glass.material_override
	var live_starter: ShaderMaterial = world.jar.starter_mat
	var v: VisualParams = StateLooks.look_for(&"freshly_fed")
	var before: Dictionary = v.to_dict()
	var level0: float = v.level_m
	var card: SubViewport = world.share.build(Vector2i(216, 270), v)
	check(card.own_world_3d, "its own World3D")
	check_eq(card.render_target_update_mode, SubViewport.UPDATE_ONCE, "drawn once")
	check_eq(card.scaling_3d_scale, 1.0, "scaling 1.0")
	check_eq(card.msaa_3d, Viewport.MSAA_4X, "the main viewport's MSAA")
	check_eq(card.size, Vector2i(216, 270), "the requested size")
	var jar: JarView = card.get_node(^"CardJar") as JarView
	check(jar != null and jar != world.jar, "a second jar")
	check(jar.turn_node.basis.is_equal_approx(Basis(Vector3.UP, deg_to_rad(137.0))), "at the live turn")
	check(jar.visuals != v, "drawn from a copy")
	check_close(jar.visuals.level_m, level0, 0.0, 1e-9, "of the request's visuals")
	check_close(v.level_m, level0, 0.0, 1e-9, "which stay as they were")
	check_eq(v.to_dict(), before, "every field")
	var cover: StringName = jar.lid_cover()
	if cover != &"":
		check(jar.covers[cover].transform.is_equal_approx(jar._cover_seat[cover]), "the lid is seated")
		check(jar.covers[cover].visible, "and shows")
	check(not jar.pops.visible, "no pops in a still")
	check(jar.counter == null or not jar.counter.visible, "the jar's own counter is hidden")
	var slab: MeshInstance3D = card.get_node(^"Slab") as MeshInstance3D
	check(not (slab.mesh is BoxMesh), "art's Card_Slab from share_card.glb, not the stand-in box")
	var box: AABB = slab.mesh.get_aabb()
	check(box.size.is_equal_approx(ShareCapture.SLAB_SIZE), "the slab is 0.20 x 0.028 x 0.14 m (%s)" % box.size)
	check_close(box.end.y, 0.0, 0.0, 1e-5, "its top at its origin")
	check(slab.position.is_zero_approx(), "at the jar's root, so its top is the jar's base")
	check(slab.basis.is_equal_approx(Basis(Vector3.UP, deg_to_rad(-18.0))), "turned -18 degrees, toward the camera")
	check_eq(PourStreams.mesh_tris(slab.mesh), 44, "art's 44 triangles")
	check(slab.material_override == jar.counter_mat, "in the card jar's counter material")
	var cam: Camera3D = card.get_node(^"CardCamera") as Camera3D
	check(cam.current, "the card camera is current")
	check_close(cam.position.distance_to(ShareCapture.CAM_TARGET), ShareCapture.CAM_DIST_M, 0.0, 1e-5, "0.569 m out")
	var to_cam: Vector3 = (cam.position - ShareCapture.CAM_TARGET).normalized()
	check_close(rad_to_deg(asin(to_cam.y)), ShareCapture.CAM_PITCH_DEG, 0.0, 1e-3, "pitch 7")
	check_close(rad_to_deg(atan2(to_cam.x, to_cam.z)), ShareCapture.CAM_YAW_DEG, 0.0, 1e-3, "yaw -18")
	check_close(cam.frustum_offset.y / cam.size, ShareCapture.CAM_SHIFT, 0.0, 1e-6, "lens shift -0.040 of the height")
	var back: MeshInstance3D = card.get_node(^"Backdrop") as MeshInstance3D
	var axis_d: float = (ShareCapture.CAM_TARGET - back.position).dot(to_cam)
	check_close(axis_d, ShareCapture.BACKDROP_DIST_M, 0.0, 1e-5, "the backdrop 0.60 m behind the target")
	check_close((back.basis * Vector3.BACK).dot(to_cam), 1.0, 0.0, 1e-5, "facing the camera")
	check_eq((back.material_override as StandardMaterial3D).shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED,
			"unshaded")
	check(card.get_node(^"RimStrip") is DirectionalLight3D, "the second rim strip")
	# The band is butter on both jars (director's ruling, art §25.9.1), never Phase 7's sage.
	for j: JarView in [jar, world.jar]:
		var band_mat: StandardMaterial3D = j.band.material_override as StandardMaterial3D
		check(band_mat != null and band_mat.albedo_color == JarView.BAND_COLOR, "the band in BAND_COLOR")
	var butter: Color = JarView.BAND_COLOR
	check(butter.h * 360.0 > 38.0 and butter.h * 360.0 < 50.0 and butter.s > 0.3, "BAND_COLOR is butter (%s)" % butter.to_html(false))
	check(absf(butter.h - Color("#D8B85A").h) * 360.0 < 4.0, "the hue of art's #D8B85A")
	check(world.jar.turn_node.basis.is_equal_approx(live_turn), "the live jar keeps its turn")
	check(world.jar.glass.material_override == live_glass, "and its glass")
	check(world.jar.starter_mat == live_starter and jar.starter_mat != live_starter, "and its own starter material")
	card.free()


## PERF-P8-SHARE (Phase 9): the backdrop's material outlives a picture. Only the card uses its shader, so a new one
## per picture freed the shader with the viewport, and the engine froze the first Share until its pipelines were built.
func test_the_backdrop_material_is_kept_between_pictures() -> void:
	_new_world()
	var v: VisualParams = StateLooks.look_for(&"at_peak")
	var card: SubViewport = world.share.build(Vector2i(216, 270), v)
	var first: Material = (card.get_node(^"Backdrop") as MeshInstance3D).material_override
	card.free()
	card = world.share.build(Vector2i(216, 270), v)
	check(first != null and (card.get_node(^"Backdrop") as MeshInstance3D).material_override == first, "the same material")
	check_eq((first as StandardMaterial3D).albedo_color, ShareCapture.backdrop_albedo(world.renderer), "in the same color")
	card.free()


## The warm-up runs once, on an idle screen only: the idle frame cap, and no finger or key down.
func test_the_warm_up_waits_for_an_idle_screen() -> void:
	check(ShareCapture.idle_for_warm_up(GameSession.IDLE_FPS, false), "idle and nothing pressed")
	check(not ShareCapture.idle_for_warm_up(GameSession.IDLE_FPS, true), "not under a finger")
	check(not ShareCapture.idle_for_warm_up(GameSession.ACTIVE_FPS, false), "not at the active cap")
	check(not ShareCapture.idle_for_warm_up(0, false), "not before the session sets a cap")
	_new_world()
	world.share.warm_up()
	check(not world.share.is_processing(), "it stops watching for good")
	check(not world.share.warmed, "headless has nothing to warm")
	check_eq(world.share.get_child_count(), 0, "and adds nothing")
