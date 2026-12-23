extends SceneTree
## 6D look check (art-direction §24.7, D-116): the dry crumb, the wet end and low fills. Dev only.
## art/ carries .gdignore, so Godot never imports this file or the prototype shader. Run it windowed
## (the headless renderer draws nothing), after an import:
##   Godot --path . -s <abs>/art/godot/look_6d_capture.gd -- --looks=<looks.json> --out=<dir> [--sheets=<dir>] [--game-6d] [--proto-6d]
## --looks is art/godot/looks_6d.json (made by looks_6d.py): VisualParams per look, "today" (the mapper as
## it is) and "proposed" (art's 6D terms with the crumb and liquid fields), from sim.py v1.3 states. Each look renders twice:
## "today" with the game's starter.gdshader, "6D" with art's prototype. Writes one PNG per shot, then contact sheets
## (--sheets).
## The prototype is art/godot/starter_p8_proto.gdshader (Phase 8 wave 3, art-direction §25.9.8): the 6D prototype's
## terms plus the side layer on its own amounts (side_density, side_size, §25.8.6), which replaced the 6D prototype's
## bubble_density side on purpose. Its p8_depth is the game's (0 at these poses), and its p8_side_density and
## p8_side_size are the look's. --proto-6d draws with art/godot/starter_6d_proto.gdshader instead, the §24.7 baseline,
## to reproduce the 6D sheets.
## --game-6d draws the "6D" shots with the game's own shader too, for checking T2's port against the prototype
## (tools/qa/crumb_look_check.sh, PORT). Same looks file and file names. The crumb and liquid fields reach the shader
## through VisualParams.
## The first frame of a run is a warm-up (T2's finding, Phase 8 wave 2), so the first shot renders once unsaved.

const CLOSE: Vector2i = Vector2i(640, 800)
const HOME: Vector2i = Vector2i(585, 1266)
const CAPTURE_TIME: float = 10.0
const FLOOR_Y: float = 0.008
const GLASS_R: float = 0.042

var vp: SubViewport
var world: WorldView
var game_shader: Shader
var proto_shader: Shader
var looks: Dictionary = {}
var out_dir: String = ""
var sheet_dir: String = ""
var game_6d: bool = false
var proto_file: String = "starter_p8_proto.gdshader"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var looks_path: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--looks="):
			looks_path = a.trim_prefix("--looks=")
		elif a.begins_with("--sheets="):
			sheet_dir = a.trim_prefix("--sheets=")
		elif a == "--game-6d":
			game_6d = true
		elif a == "--proto-6d":
			proto_file = "starter_6d_proto.gdshader"
	if out_dir.is_empty() or looks_path.is_empty():
		push_error("look_6d_capture: pass --looks=<json> --out=<dir>")
		quit(1)
		return
	looks = JSON.parse_string(FileAccess.get_file_as_string(looks_path)) as Dictionary
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	vp = SubViewport.new()
	vp.size = CLOSE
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
	game_shader = world.jar.starter_mat.shader
	proto_shader = Shader.new()
	var here: String = (get_script() as Script).resource_path
	if here.is_empty():
		here = OS.get_cmdline_args()[OS.get_cmdline_args().find("-s") + 1]
	proto_shader.code = FileAccess.get_file_as_string(here.get_base_dir().path_join(proto_file))
	print("ENV renderer=%s adapter=%s proto_uniforms=%d 6d_shader=%s proto=%s" % [world.renderer,
		RenderingServer.get_video_adapter_name(), proto_shader.get_shader_uniform_list().size(),
		"game" if game_6d else "proto", proto_file.get_basename()])

	var crumb_looks: Array[String] = ["crumb_35", "crumb_29", "crumb_20", "crumb_flour_only", "crumb_20_ww",
		"crumb_20_rye", "crumb_20_watch", "crumb_20_unhealthy", "crumb_20_moldy", "normal_100_fed"]
	var wet_looks: Array[String] = ["normal_100_fed", "runny_167_fed", "watery_300_fed", "watery_567_fed",
		"normal_100_peak", "runny_167_peak", "watery_300_peak", "watery_567_peak", "watery_300_48h"]
	var fills: Array[float] = [0.001, 0.002, 0.004, 0.006, 0.010]
	# The warm-up: the first frame of a run draws before everything is ready.
	await _shot(crumb_looks[0], "today", "top", -1.0, "", false)

	var crumb_rows: Array = []
	for n: String in crumb_looks:
		var row: Array[String] = []
		for ver: String in ["today", "6d"]:
			for view: String in ["top", "side"]:
				row.append(await _shot(n, ver, view, -1.0))
		crumb_rows.append(row)
	var wet_rows: Array = []
	for n: String in wet_looks:
		var row: Array[String] = []
		for ver: String in ["today", "6d"]:
			for view: String in ["top", "side"]:
				row.append(await _shot(n, ver, view, -1.0))
		wet_rows.append(row)
	var fill_rows: Array = []
	for lv: float in fills:
		var row: Array[String] = []
		for n: String in ["normal_100_fed", "normal_100_peak"]:
			for ver: String in ["today", "6d"]:
				row.append(await _shot(n, ver, "low", lv))
		fill_rows.append(row)
	var home_row: Array[String] = []
	for n: String in ["crumb_20", "crumb_29", "watery_300_peak", "normal_100_peak"]:
		home_row.append(await _shot(n, "6d", "home", -1.0))
	home_row.append(await _shot("crumb_20", "today", "home", -1.0))
	# Tier A (Compatibility-grade uniforms on the same shader), the crumb and the soup.
	world.set_tier(QualityTier.Tier.A)
	var tier_a: Array[String] = []
	for n: String in ["crumb_29", "crumb_20", "watery_300_peak"]:
		tier_a.append(await _shot(n, "6d", "top", -1.0, "tierA_"))
		tier_a.append(await _shot(n, "6d", "side", -1.0, "tierA_"))
	world.set_tier(QualityTier.Tier.B)
	if not sheet_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(sheet_dir)
		_sheet(crumb_rows, sheet_dir.path_join("starter_6d_crumb_check.png"), Vector2i(240, 300))
		_sheet(wet_rows, sheet_dir.path_join("starter_6d_wet_check.png"), Vector2i(240, 300))
		_sheet(fill_rows, sheet_dir.path_join("starter_6d_lowfill_check.png"), Vector2i(240, 300))
		_sheet([home_row], sheet_dir.path_join("starter_6d_home_check.png"), Vector2i(292, 633))
		_sheet([tier_a], sheet_dir.path_join("starter_6d_tierA_check.png"), Vector2i(240, 300))
	quit(0)


func _params(n: String, ver: String) -> Dictionary:
	var entry: Dictionary = looks[n] as Dictionary
	return entry["proposed" if ver == "6d" else "today"] as Dictionary


func _shot(n: String, ver: String, view: String, level_override: float, prefix: String = "", save: bool = true) -> String:
	var d: Dictionary = _params(n, ver)
	var p := VisualParams.new()
	for k: String in d:
		if k == "tint":
			var t: Array = d[k] as Array
			p.tint = Color(float(t[0]), float(t[1]), float(t[2]))
		elif k in ["crumb", "liquid"]:
			if p.get(k) != null:   # the VisualParams fields exist from T1's 684cc9b on
				p.set(k, d[k])
		else:
			p.set(k, d[k])
	if level_override > 0.0:
		p.level_m = level_override
	p.cover = &"none" if view == "top" or view == "low" else &"loose_lid"
	var mat: ShaderMaterial = world.jar.starter_mat
	var proto: bool = ver == "6d" and not game_6d
	mat.shader = proto_shader if proto else game_shader
	world.apply_look(ViewLook.for_renderer(world.renderer))
	world.set_visuals(p)
	if proto:
		mat.set_shader_parameter(&"crumb", float(d.get("crumb", 0.0)))
		mat.set_shader_parameter(&"liquid", float(d.get("liquid", 0.0)))
		# The p8 prototype's own names for what the game's shader reads (§25.9.8). The 6D prototype has none of them.
		mat.set_shader_parameter(&"p8_side_density", p.side_density)
		mat.set_shader_parameter(&"p8_side_size", p.side_size)
		mat.set_shader_parameter(&"p8_depth", world.jar.close_depth)
	world.jar.set_time_override(CAPTURE_TIME)
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	var surf: float = FLOOR_Y + p.level_m * p.rise
	if view == "home":
		vp.size = HOME
		world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_distance(), OrbitCamera.HOME_TARGET)
	else:
		vp.size = CLOSE
		if view == "top":
			# Into the mouth, the inspect `surface` framing (ux: 78 degrees from 6C).
			world.rig.set_pose(-12.0, 70.0, 0.20, Vector3(0.0, surf, 0.0))
		elif view == "side":
			# Through the glass at the starter's middle, the inspect `bubbles` framing.
			world.rig.set_pose(-28.0, 6.0, GLASS_R + 0.115, Vector3(0.0, FLOOR_Y + p.level_m * p.rise * 0.55, 0.0))
		else:
			# Low fills: from just above the counter toward the corner, lid off.
			world.rig.set_pose(-12.0, 32.0, 0.17, Vector3(0.0, FLOOR_Y + 0.004, 0.0))
	for i: int in range(6):
		await process_frame
	RenderingServer.force_draw(false)
	var img: Image = vp.get_texture().get_image()
	if not save:
		return ""
	var lv: String = "" if level_override < 0.0 else "_%03dg" % int(round(level_override / (0.030 / 150.0)))
	var path: String = out_dir.path_join("%s%s%s_%s_%s.png" % [prefix, n, lv, ver, view])
	var err: Error = img.save_png(path)
	print("SHOT %s err=%d" % [path.get_file(), err])
	return path


func _sheet(rows: Array, path: String, cell: Vector2i) -> void:
	var gap: int = 6
	var ncol: int = 0
	for r: Array in rows:
		ncol = maxi(ncol, r.size())
	var w: int = ncol * cell.x + (ncol + 1) * gap
	var h: int = rows.size() * cell.y + (rows.size() + 1) * gap
	var sheet: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	sheet.fill(Color8(251, 246, 236))
	for ri: int in range(rows.size()):
		var r: Array = rows[ri]
		for ci: int in range(r.size()):
			var img: Image = Image.load_from_file(String(r[ci]))
			if img == null:
				continue
			img.convert(Image.FORMAT_RGB8)
			img.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(gap + ci * (cell.x + gap), gap + ri * (cell.y + gap)))
	var err: Error = sheet.save_png(path)
	print("SHEET %s %dx%d err=%d" % [path, w, h, err])
