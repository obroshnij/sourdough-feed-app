extends SceneTree
## Phase 8 bubble depth captures (art-direction.md §25.2 and §25.8.6). Dev only, never part of the game:
## art/ carries .gdignore, so Godot never imports this file or the prototype shader. Run it windowed
## (the headless renderer draws nothing), after an import, holding the Godot window lock:
##   Godot --path . -s <absolute path>/art/godot/p8_capture.gd -- --out=<dir> [--sheets=side,turn,cap,home,turn360]
## Add `--rendering-method gl_compatibility` before -s for a Tier A run (then pass --sheets=side,cap --tag=_v2_tierA).
## Renders the real world.tscn in a SubViewport at the iPhone 13 Pro's 1170 x 2532 with the project's
## 3D scale and MSAA, the jar lifted and held at 3x zoom (ux §23.3, the held pose of closeup_audit.gd).
## Variants:
##   today   the game's starter.gdshader, side mask v1 (the wrap mask), the state's §6 values
##   dr      art/godot/starter_p8_proto.gdshader as the design round left it: mask v1, §6 values, p8_cap 0
##   v2      the prototype with side mask v2, the side layer's density and size from the proposed rise
##           table (art/textures/side_mask_v2_coverage.json, set as p8_side_density and p8_side_size;
##           the cap keeps the state's §6 values), and the cap pass (p8_cap 1)
##   v2pre   as v2 but p8_cap 0: the cap before this pass, for the cap sheet
##   v2flat  as v2 but p8_depth 0: the v2 mask and amounts with today's flat pockets (home sheet)
## Writes 1:1 crops as contact sheets (JPEG) into --out:
##   p8_bubbles_side_v2.jpg   rows freshly_fed, active, at_peak, collapsing; columns today, dr, v2
##   p8_bubbles_turn_v2.jpg   rows at_peak and active seen 35 degrees off axis; columns today, v2flat, v2
##   p8_bubbles_cap_v2.jpg    rows the cap of at_peak and of collapsing from 60 degrees above;
##                            columns today, v2pre, v2
##   p8_home_v2.jpg           the home pose at 1x, rows active and at_peak, columns today, v2flat, v2
##   p8_turn360_v2.jpg        the whole lifted jar (v2, at_peak) at 8 turns, for seams
## Prints a STAT line per crop (Mac estimate): mean sRGB, luma, saturation and the reserved-hue share
## (hue under 25 degrees at saturation over 50%, art §2.3).

const SIZE: Vector2i = Vector2i(1170, 2532)
const CAPTURE_TIME: float = 10.0
const LIFT: Vector3 = Vector3(0.0, 0.05, 0.10)
const JAR_MID_Y: float = 0.095
const CROP: int = 440
const V2_MASK: String = "res://assets/textures/starter_side_mask_v2.png"

var vp: SubViewport
var world: WorldView
var model: Node3D
var rest: Dictionary[Node3D, Transform3D] = {}
var game_shader: Shader
var proto_shader: Shader
var mask_v1: Texture2D
var mask_v2: Texture2D
var rise_rows: Array = []
var out_dir: String = ""
var tag: String = "_v2"
var sheets: PackedStringArray = PackedStringArray(["side", "turn", "cap", "home", "turn360"])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--sheets="):
			sheets = a.trim_prefix("--sheets=").split(",", false)
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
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
	mask_v1 = world.jar.starter_mat.get_shader_parameter(&"side_mask") as Texture2D
	mask_v2 = load(V2_MASK) as Texture2D
	proto_shader = Shader.new()
	var here: String = (get_script() as Script).resource_path
	if here.is_empty() or not FileAccess.file_exists(here):
		here = ProjectSettings.globalize_path("res://art/godot/p8_capture.gd")
	proto_shader.code = FileAccess.get_file_as_string(here.get_base_dir().path_join("starter_p8_proto.gdshader"))
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(
			here.get_base_dir().path_join("../textures/side_mask_v2_coverage.json")))
	if table is Dictionary:
		rise_rows = ((table as Dictionary)["rise_table"] as Dictionary)["rows"] as Array
	print("ENV renderer=%s adapter=%s viewport=%s scale3d=%.2f msaa=%d proto_len=%d v2=%s rows=%d" % [
		world.renderer, RenderingServer.get_video_adapter_name(), str(SIZE), vp.scaling_3d_scale,
		vp.msaa_3d, proto_shader.code.length(), mask_v2 != null, rise_rows.size()])
	if mask_v2 == null or rise_rows.is_empty():
		push_error("p8_capture: the v2 mask or the rise table is missing")
		quit(1)
		return

	var lc: Vector3 = Vector3(0.0, JAR_MID_Y, 0.0) + LIFT
	var side: Dictionary = {"yaw": 0.0, "pitch": 0.0, "dist": 0.187, "target": lc, "mid": 0.5}
	var turn: Dictionary = {"yaw": 35.0, "pitch": 10.0, "dist": 0.187, "target": lc, "mid": 0.5}
	var top: Dictionary = {"yaw": 0.0, "pitch": 60.0, "dist": 0.187, "target": lc + Vector3(0, 0.02, 0), "cover": "none"}
	var t0: int = Time.get_ticks_msec()

	if sheets.has("side"):
		var rows: Array = []
		for st: String in ["freshly_fed", "active", "at_peak", "collapsing"]:
			var row: Array[Image] = []
			for v: String in ["today", "dr", "v2"]:
				row.append(_stat(_crop(await _shot(st, v, side, 0.0)), "side %s %s" % [st, v]))
			rows.append(row)
		_sheet(rows, out_dir.path_join("p8_bubbles_side%s.jpg" % tag))
	if sheets.has("turn"):
		var rows2: Array = []
		for st2: String in ["at_peak", "active"]:
			var row2: Array[Image] = []
			for v2: String in ["today", "v2flat", "v2"]:
				row2.append(_stat(_crop(await _shot(st2, v2, turn, 0.0)), "turn %s %s" % [st2, v2]))
			rows2.append(row2)
		_sheet(rows2, out_dir.path_join("p8_bubbles_turn%s.jpg" % tag))
	if sheets.has("cap"):
		var rows3: Array = []
		for st3: String in ["at_peak", "collapsing"]:
			var row3: Array[Image] = []
			for v3: String in ["today", "v2pre", "v2"]:
				row3.append(_stat(_crop(await _shot(st3, v3, top, 0.0)), "cap %s %s" % [st3, v3]))
			rows3.append(row3)
		_sheet(rows3, out_dir.path_join("p8_bubbles_cap%s.jpg" % tag))
	if sheets.has("home"):
		# Home pose, not lifted: the depth and the denser mask must not make the 1x jar busy or gray.
		# STAT reads the starter's side wall seen through the glass (both states fill it at 1x).
		var rows4: Array = [[], []]
		for st4: String in ["active", "at_peak"]:
			for v4: String in ["today", "v2flat", "v2"]:
				var h: Image = await _shot(st4, v4, {"home": true}, 0.0)
				var hc: Image = h.get_region(Rect2i(SIZE.x / 2 - 420, SIZE.y / 2 - 560, 840, 1120))
				_stat(h.get_region(Rect2i(300, 1610, 570, 150)), "home %s %s (starter side wall)" % [st4, v4])
				hc.resize(420, 560, Image.INTERPOLATE_LANCZOS)
				(rows4[0 if st4 == "active" else 1] as Array).append(hc)
		_sheet(rows4, out_dir.path_join("p8_home%s.jpg" % tag))
	if sheets.has("turn360"):
		var whole: Dictionary = {"yaw": -12.0, "pitch": 12.0, "dist": 0.445, "target": lc}
		var rows5: Array = [[], []]
		for i: int in range(8):
			var img: Image = await _shot("at_peak", "v2", whole, 45.0 * i)
			var r: Rect2i = Rect2i(SIZE.x / 2 - 330, SIZE.y / 2 - 760, 660, 1520)
			var c: Image = img.get_region(r)
			c.resize(220, 507, Image.INTERPOLATE_LANCZOS)
			(rows5[i / 4] as Array).append(c)
		_sheet(rows5, out_dir.path_join("p8_turn360%s.jpg" % tag))
	print("DONE in %.1f s (Mac estimate)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


## The proposed VisualMapper path (§25.8.6): the side layer's density and size from rise_eff through
## the rise table. White bread, no liquid: T1 keeps today's flour and liquid factors on top.
func _map_v2(p: VisualParams, mat: ShaderMaterial) -> void:
	var peak: float = maxf(p.peak_line, p.rise)
	var rise_eff: float = p.rise + minf(0.5 * (peak - p.rise), 0.2)
	var lo: Dictionary = rise_rows[0] as Dictionary
	var hi: Dictionary = rise_rows[rise_rows.size() - 1] as Dictionary
	for j: int in range(rise_rows.size() - 1):
		var a: Dictionary = rise_rows[j] as Dictionary
		var b: Dictionary = rise_rows[j + 1] as Dictionary
		if rise_eff >= float(a["rise"]) and rise_eff <= float(b["rise"]):
			lo = a
			hi = b
			break
	var span: float = maxf(float(hi["rise"]) - float(lo["rise"]), 1e-6)
	var k: float = clampf((rise_eff - float(lo["rise"])) / span, 0.0, 1.0)
	var d: float = lerpf(float(lo["bubble_density"]), float(hi["bubble_density"]), k)
	var s: float = lerpf(float(lo["bubble_size"]), float(hi["bubble_size"]), k)
	mat.set_shader_parameter(&"p8_side_density", d)
	mat.set_shader_parameter(&"p8_side_size", s)
	print("MAP rise=%.2f peak=%.2f rise_eff=%.2f side_density=%.3f side_size=%.3f" % [p.rise, peak, rise_eff, d, s])


func _shot(state: String, variant: String, cam: Dictionary, jar_yaw: float) -> Image:
	var p: VisualParams = StateLooks.look_for(StringName(state))
	p.cover = StringName(cam.get("cover", "loose_lid") as String) if cam.has("cover") else p.cover
	for n: Node3D in rest:
		n.transform = rest[n]
	var mat: ShaderMaterial = world.jar.starter_mat
	if variant == "today":
		mat.shader = game_shader
		mat.set_shader_parameter(&"side_mask", mask_v1)
	else:
		mat.shader = proto_shader
		var v2: bool = variant.begins_with("v2")
		mat.set_shader_parameter(&"side_mask", mask_v2 if v2 else mask_v1)
		mat.set_shader_parameter(&"p8_depth", 0.0 if variant == "v2flat" else 1.0)
		mat.set_shader_parameter(&"p8_cap", 1.0 if variant == "v2" else 0.0)
		mat.set_shader_parameter(&"key_dir_world", WorldView.KEY_DIR.normalized())
		mat.set_shader_parameter(&"p8_side_density", -1.0)
		mat.set_shader_parameter(&"p8_side_size", -1.0)
		if v2:
			_map_v2(p, mat)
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


## Mean sRGB, luma and saturation, and the reserved-hue share, over every other pixel (Mac estimate).
func _stat(img: Image, what: String) -> Image:
	var n: int = 0
	var reserved: int = 0
	var sum: Vector3 = Vector3.ZERO
	var sat: float = 0.0
	for y: int in range(0, img.get_height(), 2):
		for x: int in range(0, img.get_width(), 2):
			var c: Color = img.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b)
			sat += c.s
			if c.h * 360.0 < 25.0 and c.s > 0.5:
				reserved += 1
			n += 1
	var m: Vector3 = sum / float(n)
	var luma: float = 0.2126 * m.x + 0.7152 * m.y + 0.0722 * m.z
	print("STAT %s: mean #%02X%02X%02X luma %.3f sat %.3f hue %.1f reserved %.3f%% (Mac estimate)" % [
		what, roundi(m.x * 255.0), roundi(m.y * 255.0), roundi(m.z * 255.0), luma, sat / float(n),
		Color(m.x, m.y, m.z).h * 360.0, 100.0 * float(reserved) / float(n)])
	return img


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
