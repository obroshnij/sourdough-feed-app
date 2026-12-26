extends SceneTree
## Phase 8 wave 2 (art-direction.md §25.9.2): where the big bubble shows. The bubbles close-up of an at_peak jar
## with big_bubble on, at a list of jar turns, so the turn that puts the side mask's big top-rank column in front
## of the camera can be checked by eye. Dev only, never part of the game: art/ carries .gdignore, so Godot never
## imports this file. Run it windowed (the headless renderer draws nothing), after an import, holding the Godot
## window lock:
##   Godot --path . -s <absolute path>/art/godot/big_bubble_check.gd -- --out=<dir> [--turns=0,165]
##       [--mask=wrap|v2] [--big=1|0]
## --mask=v2 binds assets/textures/starter_side_mask_v2.png in place of the wrap mask, as T2's wave 2 port will.
## The camera is the game's own bubbles focus in the iPhone SE inspect band (28, 242 of 667 pt). Writes
## big_<mask>_big<0|1>_turn<deg>.png (640 x 800). Every number from it is a Mac estimate.

const SIZE: Vector2i = Vector2i(640, 800)
const CAPTURE_TIME: float = 10.0
const V2: String = "res://assets/textures/starter_side_mask_v2.png"

var vp: SubViewport
var world: WorldView
var args: Dictionary[String, String] = {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	var out: String = args.get("out", "user://big_bubble")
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
	var mask: String = args.get("mask", "wrap")
	if mask == "v2":
		world.jar.starter_mat.set_shader_parameter(&"side_mask", load(V2) as Texture2D)
	var p: VisualParams = StateLooks.look_for(&"at_peak")
	p.big_bubble = float(args.get("big", "1"))
	world.set_visuals(p)
	world.jar.set_time_override(CAPTURE_TIME)
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	world.rig.reduce_motion = true
	world.reduce_motion = true
	world.rig.set_jar_region(Rect2(0.0, 28.0, 375.0, 242.0), 667.0)
	world._focus(&"bubbles")
	for t: String in (args.get("turns", "0") as String).split(","):
		world.hold.turn_to(float(t), 0.0)
		world._apply_jar_transform()
		for i: int in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var path: String = out.path_join("big_%s_big%d_turn%d.png" % [mask, int(p.big_bubble), int(float(t))])
		img.save_png(path)
		print("BIG_BUBBLE wrote %s, turn %.1f (Mac estimate)" % [path, world.hold.turn_deg])
	quit()
