extends SceneTree
## Phase 8 wave 2 (art-direction.md §25.9.3): the cap's lighting normal at the brim and in the neck. The game's
## surface close-up (lid lifted) of a jar filled to a given surface height, drawn with the game's starter shader,
## then with a patched copy (--shader=<absolute path>) whose cap normal uses the clamped, neck-scaled height.
## Dev only, never part of the game: art/ carries .gdignore, so Godot never imports this file. Run it windowed,
## after an import, holding the Godot window lock:
##   Godot --path . -s <absolute path>/art/godot/brim_cap_check.gd -- --out=<dir> [--shader=<abs path>]
##       [--surfaces=0.120,0.150,0.162] [--look=at_peak] [--tag=game]
## Writes brimcap_<tag>_<look>_<mm>.png (640 x 800). Every number from it is a Mac estimate.

const SIZE: Vector2i = Vector2i(640, 800)
const CAPTURE_TIME: float = 10.0

var vp: SubViewport
var world: WorldView
var args: Dictionary[String, String] = {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	var out: String = args.get("out", "user://brim_cap")
	var tag: String = args.get("tag", "game")
	var look: StringName = StringName(args.get("look", "at_peak"))
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	vp = SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)) as Viewport.MSAA
	root.add_child(vp)
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	vp.add_child(world)
	for i: int in 3:
		await process_frame
	world.rig.set_process(false)
	var path: String = args.get("shader", "")
	if not path.is_empty():
		var sh := Shader.new()
		sh.code = FileAccess.get_file_as_string(path)
		world.jar.starter_mat.shader = sh
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	world.rig.reduce_motion = true
	world.reduce_motion = true
	world.rig.set_jar_region(Rect2(0.0, 28.0, 375.0, 242.0), 667.0)
	for s: String in (args.get("surfaces", "0.162") as String).split(","):
		var p: VisualParams = StateLooks.look_for(look)
		p.surface_m = float(s)
		world.set_visuals(p)
		world.jar.set_time_override(CAPTURE_TIME)
		world._focus(&"surface")
		for i: int in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var f: String = out.path_join("brimcap_%s_%s_%d.png" % [tag, look, roundi(float(s) * 1000.0)])
		img.save_png(f)
		print("BRIM_CAP wrote %s, surface %.3f m (Mac estimate)" % [f, float(s)])
	quit()
