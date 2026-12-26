class_name ShareCapture
extends Node
## The share card's jar picture (architecture §18.2 step 2, art §25.4, D-128). T3b emits
## Bus.jar_picture_requested(request_id, size, visuals); this builds a SubViewport with its own World3D holding a
## second jar drawn from `visuals` (glass, starter, band, its cover seated, no feed props), a slab, a plain backdrop
## quad, the card's lights and camera. The jar shows the player's current turn. One frame is drawn, read back and
## sent as Bus.jar_picture_ready(request_id, image), then the viewport is freed. The live jar is never touched.
## The backdrop's material is the one part only the card uses: it is kept between pictures and warmed up once while
## the main screen is idle (warm_up()), or freeing it with the viewport freezes the first Share.
##
## The rig is built from art §25.4's numbers, confirmed in §25.9.1. The slab is art's `Card_Slab` from
## assets/3d/share_card.glb (5 mm rounded top edges, its top at y 0) in the counter shader with direction B's pale
## ash; a plain box stands in if the GLB is missing. The backdrop is an unshaded quad.
## Godot's rig has no fill or top light (the sky stands in for them, as in the live kitchen).
##
## With no renderer (the headless test runner) nothing can be drawn: the answer is a flat image in the card color
## at the requested size, so the plumbing can still be tested. The probe line says which one it was.

const JAR_GLB: String = "res://assets/3d/jar_v0.glb"
const SLAB_GLB: String = "res://assets/3d/share_card.glb"
const SLAB_NODE: StringName = &"Card_Slab"
const SKY_SHADER: String = "res://src/view/shaders/kitchen_sky.gdshader"

## Camera (art §25.4): yaw, pitch, distance, target, vertical FOV (keep height) and lens shift of the height.
const CAM_YAW_DEG: float = -18.0
const CAM_PITCH_DEG: float = 7.0
const CAM_DIST_M: float = 0.569
const CAM_TARGET: Vector3 = Vector3(0.0, 0.0958, 0.0)
const CAM_FOV_DEG: float = 33.4
const CAM_SHIFT: float = -0.040
const CAM_NEAR: float = 0.01

## Slab: 0.20 x 0.14 m, 0.028 m thick, its top at the jar's base, turned so its front faces the camera.
const SLAB_SIZE: Vector3 = Vector3(0.20, 0.028, 0.14)
const SLAB_YAW_DEG: float = -18.0
## Direction B's counter wood, pale ash (light, dark).
const SLAB_LIGHT: Color = Color("#D9C8A8")
const SLAB_DARK: Color = Color("#C4AF8C")

## Backdrop: 0.60 m behind the target on the view axis, facing the camera, unshaded, in the card color.
const BACKDROP_DIST_M: float = 0.60
const BACKDROP_SIZE_M: float = 1.6
const CARD_COLOR: Color = Color("#2F4E7A")
## The unshaded albedo whose tonemapped output is CARD_COLOR on the Mobile renderer (AgX at the look's exposure),
## found by src/view/dev/share_check.gd --calibrate in a windowed run (Mac estimate).
const BACKDROP_ALBEDO_MOBILE: Color = Color("#385080")
## Compatibility's Filmic, found the same way.
const BACKDROP_ALBEDO_COMPAT: Color = Color("#314B71")

## Direction B's light rig, as multipliers of the live rig (art §25.4): key, rim (x1.25, then x1.5 for the card),
## the second rim strip at 0.6 of the rim's base energy, and the world.
const KEY_COLOR: Color = Color("#FAF3E8")
const KEY_MUL: float = 1.30
const RIM_COLOR: Color = Color("#F2F6FC")
const RIM_MUL: float = 1.25 * 1.5
const RIM2_FROM: Vector3 = Vector3(-0.32, 0.30, -0.36)
const RIM2_AIM: Vector3 = Vector3(0.0, 0.08, 0.0)
const RIM2_MUL: float = 0.6
const WORLD_TOP: Color = Color("#EEF0F2")
const WORLD_BOTTOM: Color = Color("#4E545C")
const WORLD_MUL: float = 1.10
const WINDOW_ENERGY: float = 0.6

const BUS_REQUESTED: StringName = &"jar_picture_requested"
const BUS_READY: StringName = &"jar_picture_ready"

## The live world: its turn, tier, renderer and look. Null in tests that build a capture alone.
var world: WorldView = null
## Requests being drawn now, by id (each has its own viewport).
var pending: Dictionary[int, SubViewport] = {}
## The last probe line, for tests.
var last_probe: String = ""
## Dev seam for src/view/dev/share_check.gd's calibration: the backdrop's albedo when its alpha is above 0.
var backdrop_albedo_override: Color = Color(0.0, 0.0, 0.0, 0.0)
## The backdrop is warm: warm_up() ran, or a picture was drawn first. Never in the headless runner.
var warmed: bool = false
var _backdrop_mat: StandardMaterial3D = null


func _ready() -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(BUS_REQUESTED):
		bus.connect(BUS_REQUESTED, _on_requested)


## Watches for the idle main screen, for the one warm-up.
func _process(_delta: float) -> void:
	if idle_for_warm_up(Engine.max_fps, Input.is_anything_pressed()):
		warm_up()


## The idle frame cap (no touch and nothing moving for GameSession.IDLE_AFTER_S) and no finger or key down now.
static func idle_for_warm_up(max_fps: int, pressed: bool) -> bool:
	return max_fps > 0 and max_fps <= GameSession.IDLE_FPS and not pressed


## Builds the backdrop's render pipeline ahead of the first Share. A hidden quad with the same kind of mesh and
## material is enough: the engine builds a surface's pipeline on a worker thread when the surface first appears, seen
## or not. Once per run and never after a Share, and only on an idle screen (idle_for_warm_up()), so not near the
## first jar frame. No picture is drawn. The debug line has its main-thread cost and the drawing time of its frame.
func warm_up() -> void:
	set_process(false)
	if warmed or not can_draw():
		return
	warmed = true
	var t0: int = Time.get_ticks_usec()
	var quad := MeshInstance3D.new()
	quad.name = "BackdropWarmUp"
	quad.mesh = _backdrop_mesh()
	quad.material_override = _backdrop_material()
	quad.visible = false
	add_child(quad)
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	await RenderingServer.frame_pre_draw
	t0 = Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var draw_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	quad.queue_free()
	if OS.is_debug_build():
		print("[share] warm-up on the idle screen: %.1f ms on the main thread, drawing %.1f ms (%s)" % [ms, draw_ms,
			timing_label(OS.get_name())])


func _on_requested(request_id: int, size: Vector2i, visuals: VisualParams) -> void:
	capture(request_id, size, visuals)


## Draws the picture for `request_id` and emits Bus.jar_picture_ready. A null `visuals` is a broken contract (T1
## returns no card data while moldy or empty, so no request is sent): nothing is drawn and nothing answers.
func capture(request_id: int, size: Vector2i, visuals: VisualParams) -> void:
	if visuals == null:
		push_error("ShareCapture: request %d without visuals" % request_id)
		return
	if size.x <= 0 or size.y <= 0:
		push_error("ShareCapture: request %d has size %s" % [request_id, size])
		return
	var t0: int = Time.get_ticks_usec()
	var drawn: bool = can_draw()
	var image: Image = null
	if drawn:
		warmed = true
		var u: int = ShareTrace.now()
		var vp: SubViewport = build(size, visuals)
		ShareTrace.part("jar scene", u)
		pending[request_id] = vp
		await RenderingServer.frame_post_draw
		u = ShareTrace.now()
		image = vp.get_texture().get_image()
		ShareTrace.part("jar readback", u)
		pending.erase(request_id)
		_drop.call_deferred(vp)
		if image != null and not image.is_empty() and image.get_format() != Image.FORMAT_RGBA8:
			image.convert(Image.FORMAT_RGBA8)
	if image == null or image.is_empty():
		image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		image.fill(CARD_COLOR)
		drawn = false
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	last_probe = "[share] capture_ms %.1f, %dx%d, %s, tier %s, turn %.1f deg (%s)" % [ms, size.x, size.y,
			"drawn" if drawn else "no renderer, flat card color", QualityTier.tier_name(_tier()), _turn_deg(), timing_label(OS.get_name())]
	print(last_probe)
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(BUS_READY):
		bus.emit_signal(BUS_READY, request_id, image)


## Frees a drawn card viewport, timed for the Share trace.
func _drop(vp: SubViewport) -> void:
	var u: int = ShareTrace.now()
	vp.free()
	ShareTrace.part("jar cleanup", u)


## Where the timing in the probe line was measured: "device" on the phone, "Mac estimate" anywhere else (QA-P8-13).
static func timing_label(os_name: String) -> String:
	return "device" if os_name == "iOS" else "Mac estimate"


## False in the headless runner, where no frame is ever drawn (frame_post_draw never fires).
static func can_draw() -> bool:
	return DisplayServer.get_name() != "headless"


## The card's SubViewport, in the tree and set to draw once. Public for the windowed checks.
func build(size: Vector2i, visuals: VisualParams) -> SubViewport:
	var vp := SubViewport.new()
	vp.name = "ShareCard"
	vp.size = size
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 1.0
	var main_vp: Viewport = get_viewport()
	if main_vp != null:
		vp.msaa_3d = main_vp.msaa_3d
		vp.use_debanding = main_vp.use_debanding
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var look: ViewLook = _look()
	_add_environment(vp, look)
	_add_lights(vp, look)
	var jar: JarView = _add_jar(vp, visuals, look)
	_add_slab(vp, jar)
	_add_backdrop(vp)
	_add_camera(vp)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return vp


func _look() -> ViewLook:
	if world != null and world.look != null:
		return world.look
	return ViewLook.for_renderer(_renderer())


func _renderer() -> String:
	return world.renderer if world != null else RenderingServer.get_current_rendering_method()


func _tier() -> QualityTier.Tier:
	return world.tier if world != null else QualityTier.choose(_renderer(), false)


func _turn_deg() -> float:
	return world.hold.turn_deg if world != null else 0.0


func _add_environment(vp: SubViewport, look: ViewLook) -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load(SKY_SHADER) as Shader
	var env: Environment = look.make_environment(sky_mat)
	sky_mat.set_shader_parameter(&"energy", look.sky_energy * WORLD_MUL)
	sky_mat.set_shader_parameter(&"top_color", WORLD_TOP)
	sky_mat.set_shader_parameter(&"horizon_color", WORLD_TOP.lerp(WORLD_BOTTOM, 0.5))
	sky_mat.set_shader_parameter(&"bottom_color", WORLD_BOTTOM)
	sky_mat.set_shader_parameter(&"window_energy", WINDOW_ENERGY)
	# One frame only: the sky's radiance (the ambient light) must be whole in it, not built over several frames.
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)


func _add_lights(vp: SubViewport, look: ViewLook) -> void:
	vp.add_child(_sun("Key", WorldView.KEY_DIR, KEY_COLOR, look.key_energy * KEY_MUL))
	vp.add_child(_sun("Rim", WorldView.RIM_DIR, RIM_COLOR, look.rim_energy * RIM_MUL))
	vp.add_child(_sun("RimStrip", RIM2_FROM - RIM2_AIM, RIM_COLOR, look.rim_energy * RIM2_MUL))


## A directional light shining from `from_dir` (toward the origin), with no shadow.
static func _sun(id: String, from_dir: Vector3, color: Color, energy: float) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.name = id
	var d: Vector3 = from_dir.normalized()
	l.transform = Transform3D(Basis.looking_at(-d, Vector3.UP), d)
	l.light_color = color
	l.light_energy = energy
	l.shadow_enabled = false
	return l


func _add_jar(vp: SubViewport, visuals: VisualParams, look: ViewLook) -> JarView:
	var jar := JarView.new()
	jar.name = "CardJar"
	var model: Node3D = (load(JAR_GLB) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	jar.add_child(model)
	vp.add_child(jar)
	jar.bind(model)
	jar.set_tier(_tier())
	jar.apply_look(look, WorldView.KEY_DIR.normalized(), WorldView.RIM_DIR.normalized())
	# A copy: the request's VisualParams is T3's card data and stays as it was.
	jar.apply_visuals(visuals.copy())
	jar.set_motion(false)
	jar.set_turn(Basis(Vector3.UP, deg_to_rad(_turn_deg())))
	if jar.pops != null:
		jar.pops.visible = false
		jar.pops.set_process(false)
	return jar


## The slab takes the jar's own counter material (its contact ring and drop shadow follow the starter and the lid)
## in direction B's wood. The jar's counter mesh is hidden.
func _add_slab(vp: SubViewport, jar: JarView) -> void:
	var slab := MeshInstance3D.new()
	slab.name = "Slab"
	var mesh: Mesh = slab_mesh()
	slab.mesh = mesh
	# Art's slab has its top at y 0 (art §25.9.1); the stand-in box is centered, so it sits half its height lower.
	var y: float = 0.0 if not (mesh is BoxMesh) else -SLAB_SIZE.y * 0.5
	slab.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(SLAB_YAW_DEG)), Vector3(0.0, y, 0.0))
	if jar.counter_mat != null:
		jar.counter_mat.set_shader_parameter(&"oak_light", SLAB_LIGHT)
		jar.counter_mat.set_shader_parameter(&"oak_dark", SLAB_DARK)
		slab.material_override = jar.counter_mat
	if jar.counter != null:
		jar.counter.visible = false
	vp.add_child(slab)


## Art's Card_Slab mesh, or a plain box of the same size when the GLB isn't in the build.
static func slab_mesh() -> Mesh:
	if ResourceLoader.exists(SLAB_GLB):
		var scene: PackedScene = load(SLAB_GLB) as PackedScene
		if scene != null:
			var root: Node = scene.instantiate()
			var node: MeshInstance3D = root.find_child(String(SLAB_NODE), true, false) as MeshInstance3D
			var mesh: Mesh = node.mesh if node != null else null
			root.free()
			if mesh != null:
				return mesh
	var box := BoxMesh.new()
	box.size = SLAB_SIZE
	return box


func _add_backdrop(vp: SubViewport) -> void:
	var quad := MeshInstance3D.new()
	quad.name = "Backdrop"
	quad.mesh = _backdrop_mesh()
	quad.material_override = _backdrop_material()
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir: Vector3 = view_dir()
	quad.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), CAM_TARGET - dir * BACKDROP_DIST_M)
	vp.add_child(quad)


static func _backdrop_mesh() -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(BACKDROP_SIZE_M, BACKDROP_SIZE_M)
	return mesh


## One backdrop material for every picture, kept for the life of the game. Nothing else uses its shader, so freeing
## the material with the card's viewport freed the shader too, and the engine then blocks the main thread until the
## shader's pipelines are built (PipelineHashMapRD.clear_pipelines()). On the first Share they queue behind the jar's
## own, so the frame after the picture froze (PERF-P8-SHARE).
func _backdrop_material() -> StandardMaterial3D:
	if _backdrop_mat == null:
		_backdrop_mat = StandardMaterial3D.new()
		_backdrop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_backdrop_mat.albedo_color = backdrop_albedo_override if backdrop_albedo_override.a > 0.0 \
		else backdrop_albedo(_renderer())
	return _backdrop_mat


static func backdrop_albedo(renderer: String) -> Color:
	return BACKDROP_ALBEDO_COMPAT if renderer == QualityTier.RENDERER_COMPATIBILITY else BACKDROP_ALBEDO_MOBILE


func _add_camera(vp: SubViewport) -> void:
	var cam := Camera3D.new()
	cam.name = "CardCamera"
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = CAM_NEAR
	cam.far = 5.0
	vp.add_child(cam)
	cam.look_at_from_position(CAM_TARGET + view_dir() * CAM_DIST_M, CAM_TARGET, Vector3.UP)
	cam.size = 2.0 * CAM_NEAR * tan(deg_to_rad(CAM_FOV_DEG) * 0.5)
	cam.frustum_offset = Vector2(0.0, CAM_SHIFT * cam.size)
	cam.current = true


## From the target toward the card camera (OrbitCamera's yaw and pitch convention).
static func view_dir() -> Vector3:
	var y: float = deg_to_rad(CAM_YAW_DEG)
	var p: float = deg_to_rad(CAM_PITCH_DEG)
	return Vector3(cos(p) * sin(y), sin(p), cos(p) * cos(y))
