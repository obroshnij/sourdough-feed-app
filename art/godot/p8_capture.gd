extends SceneTree
## Phase 8 bubble depth captures (art-direction.md §25.2). Dev only, never part of the game:
## art/ carries .gdignore, so Godot never imports this file or the prototype shader. Run it windowed
## (the headless renderer draws nothing), after an import, holding the Godot window lock:
##   Godot --path . -s <absolute path>/art/godot/p8_capture.gd -- --out=<dir>
## Renders the real world.tscn in a SubViewport at the iPhone 13 Pro's 1170 x 2532 with the project's
## 3D scale and MSAA, the jar lifted and held at 3x zoom (ux §23.3, the held pose of closeup_audit.gd).
## Three variants per shot:
##   today  the game's starter.gdshader
##   fix    art/godot/starter_p8_proto.gdshader with p8_depth 0: only the side gradient tap fixed
##   p8     the prototype with p8_depth 1: analytic pocket depth, lip shadow, wet contact ring
## Writes 1:1 crops as contact sheets (JPEG) into --out:
##   p8_bubbles_side.jpg   rows freshly_fed, active, at_peak, collapsing; columns today, fix, p8
##   p8_bubbles_turn.jpg   rows: at_peak and active seen 35 degrees off axis, then the cap of at_peak
##                         and collapsing from above; columns today, p8
##   p8_turn360.jpg        the whole lifted jar (p8) at 8 turns, for seams a 360 degree turn exposes
##   p8_home.jpg           the home pose at 1x, rows active and at_peak, columns today, p8

const SIZE: Vector2i = Vector2i(1170, 2532)
const CAPTURE_TIME: float = 10.0
const LIFT: Vector3 = Vector3(0.0, 0.05, 0.10)
const JAR_MID_Y: float = 0.095
const CROP: int = 440

var vp: SubViewport
var world: WorldView
var model: Node3D
var rest: Dictionary[Node3D, Transform3D] = {}
var game_shader: Shader
var proto_shader: Shader
var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	if out_dir.is_empty():
		push_error("p8_capture: pass --out=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	vp = SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.scaling_3d_scale = float(ProjectSettings.get_setting("rendering/scaling_3d/scale", 1.0))
	vp.msaa_3d = int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)) as Viewport.MSAA
	root.add_child(vp)
	var scene: PackedScene = load("res://src/view/world.tscn") as PackedScene
	world = scene.instantiate() as WorldView
	world.follow_session = false
	vp.add_child(world)
	for i: int in range(3):
		await process_frame
	world.apply_look(ViewLook.for_renderer(world.renderer))
	world.rig.set_process(false)
	model = world.get_node(^"Jar/Model") as Node3D
	for c: Node in model.get_children():
		if c is Node3D and c.name != &"Counter":
			rest[c as Node3D] = (c as Node3D).transform
	game_shader = world.jar.starter_mat.shader
	proto_shader = Shader.new()
	var here: String = (get_script() as Script).resource_path
	if here.is_empty() or not FileAccess.file_exists(here):
		here = ProjectSettings.globalize_path("res://art/godot/p8_capture.gd")
	proto_shader.code = FileAccess.get_file_as_string(here.get_base_dir().path_join("starter_p8_proto.gdshader"))
	print("ENV renderer=%s adapter=%s viewport=%s scale3d=%.2f msaa=%d proto_len=%d" % [
		world.renderer, RenderingServer.get_video_adapter_name(), str(SIZE), vp.scaling_3d_scale,
		vp.msaa_3d, proto_shader.code.length()])

	var lc: Vector3 = Vector3(0.0, JAR_MID_Y, 0.0) + LIFT
	var side: Dictionary = {"yaw": 0.0, "pitch": 0.0, "dist": 0.187, "target": lc, "mid": 0.5}
	var turn: Dictionary = {"yaw": 35.0, "pitch": 10.0, "dist": 0.187, "target": lc, "mid": 0.5}
	var top: Dictionary = {"yaw": 0.0, "pitch": 60.0, "dist": 0.187, "target": lc + Vector3(0, 0.02, 0), "cover": "none"}
	var t0: int = Time.get_ticks_msec()

	var rows: Array = []
	for st: String in ["freshly_fed", "active", "at_peak", "collapsing"]:
		var row: Array[Image] = []
		for v: String in ["today", "fix", "p8"]:
			row.append(_crop(await _shot(st, v, side, 0.0)))
		rows.append(row)
	_sheet(rows, out_dir.path_join("p8_bubbles_side.jpg"))

	rows = []
	for spec: Array in [["at_peak", turn], ["active", turn], ["at_peak", top], ["collapsing", top]]:
		var row2: Array[Image] = []
		for v: String in ["today", "p8"]:
			row2.append(_crop(await _shot(spec[0] as String, v, spec[1] as Dictionary, 0.0)))
		rows.append(row2)
	_sheet(rows, out_dir.path_join("p8_bubbles_turn.jpg"))

	# 360: the whole lifted jar, every 45 degrees, at_peak with the prototype.
	var whole: Dictionary = {"yaw": -12.0, "pitch": 12.0, "dist": 0.445, "target": lc}
	rows = [[], []]
	for i: int in range(8):
		var img: Image = await _shot("at_peak", "p8", whole, 45.0 * i)
		var r: Rect2i = Rect2i(SIZE.x / 2 - 330, SIZE.y / 2 - 760, 660, 1520)
		var c: Image = img.get_region(r)
		c.resize(220, 507, Image.INTERPOLATE_LANCZOS)
		(rows[i / 4] as Array).append(c)
	_sheet(rows, out_dir.path_join("p8_turn360.jpg"))
	# Home pose, not lifted: the depth must not make the 1x jar busy or gray.
	rows = [[], []]
	for st: String in ["active", "at_peak"]:
		for v: String in ["today", "p8"]:
			var h: Image = await _shot(st, v, {"home": true}, 0.0)
			var hc: Image = h.get_region(Rect2i(SIZE.x / 2 - 420, SIZE.y / 2 - 560, 840, 1120))
			hc.resize(420, 560, Image.INTERPOLATE_LANCZOS)
			(rows[0 if st == "active" else 1] as Array).append(hc)
	_sheet(rows, out_dir.path_join("p8_home.jpg"))
	print("DONE in %.1f s (Mac estimate)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


func _shot(state: String, variant: String, cam: Dictionary, jar_yaw: float) -> Image:
	var p: VisualParams = StateLooks.look_for(StringName(state))
	p.cover = StringName(cam.get("cover", "loose_lid") as String) if cam.has("cover") else p.cover
	for n: Node3D in rest:
		n.transform = rest[n]
	var mat: ShaderMaterial = world.jar.starter_mat
	if variant == "today":
		mat.shader = game_shader
	else:
		mat.shader = proto_shader
		mat.set_shader_parameter(&"p8_depth", 1.0 if variant == "p8" else 0.0)
		mat.set_shader_parameter(&"key_dir_world", WorldView.KEY_DIR.normalized())
	world.set_visuals(p)
	world.jar.set_time_override(CAPTURE_TIME)
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(jar_yaw)), Vector3.ZERO if cam.has("home") else LIFT)
	for n: Node3D in rest:
		n.transform = xf * n.transform
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	var target: Vector3 = cam.get("target", Vector3.ZERO) as Vector3
	if cam.has("mid"):
		# Aim between the band (the fed level) and the top, inside the column.
		var col: float = p.level_m * p.rise
		target.y = LIFT.y + 0.008 + clampf(minf((0.5 + 0.5 * p.rise) * p.level_m, col - 0.012), 0.5 * p.level_m, col)
	if cam.has("home"):
		world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_distance(), OrbitCamera.HOME_TARGET)
	else:
		world.rig.set_pose(float(cam["yaw"]), float(cam["pitch"]), float(cam["dist"]), target)
	for i: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	print("SHOT %s %s jar_yaw=%.0f" % [state, variant, jar_yaw])
	return img


func _crop(img: Image) -> Image:
	return img.get_region(Rect2i(SIZE.x / 2 - CROP / 2, SIZE.y / 2 - CROP / 2, CROP, CROP))


func _sheet(rows: Array, path: String) -> void:
	var gap: int = 6
	var tw: int = (rows[0][0] as Image).get_width()
	var th: int = (rows[0][0] as Image).get_height()
	var cols: int = (rows[0] as Array).size()
	var sheet: Image = Image.create_empty(cols * tw + (cols - 1) * gap, rows.size() * th + (rows.size() - 1) * gap, false, Image.FORMAT_RGB8)
	sheet.fill(Color(1, 1, 1))
	for r: int in range(rows.size()):
		for c: int in range(cols):
			var t: Image = rows[r][c] as Image
			sheet.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(c * (tw + gap), r * (th + gap)))
	var err: Error = sheet.save_jpg(path, 0.86)
	print("SHEET %s %dx%d err=%d" % [path, sheet.get_width(), sheet.get_height(), err])
