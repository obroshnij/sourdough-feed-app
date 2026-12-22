extends SceneTree
## Phase 8 kitchen in direction B (art-direction.md §25.8.4): the home view, day and night, with the
## re-baked wall. Dev only, never part of the game: art/ carries .gdignore, so Godot never imports this
## file. Run it windowed (the headless renderer draws nothing), after an import, holding the Godot
## window lock:
##   Godot --path . -s <absolute path>/art/godot/kitchen_b_capture.gd -- --out=<dir> [--raw=<dir>]
## Renders the real world.tscn in a SubViewport at the iPhone 13 Pro's 1170 x 2532 with the project's
## 3D scale and MSAA, at_peak, the home pose framed for B's jar band (161 to 630 pt of 844, §25.4).
## The lights are the game's as they are today: the wall is unshaded, so it shows the bake as it is.
## Writes kitchen_b_home_day.jpg and kitchen_b_home_night.jpg (half size) into --out, and the full
## frames as PNG into --raw when given, for measuring. Every number from it is a Mac estimate.

const SIZE: Vector2i = Vector2i(1170, 2532)
const CAPTURE_TIME: float = 10.0
const SCREEN_H_PT: float = 844.0
const BAND: Vector2 = Vector2(161.0, 469.0)   # B's home band: top and height in pt

var vp: SubViewport
var world: WorldView
var out_dir: String = ""
var raw_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--raw="):
			raw_dir = a.trim_prefix("--raw=")
	if out_dir.is_empty():
		push_error("kitchen_b_capture: pass --out=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	if not raw_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(raw_dir)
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
	print("ENV renderer=%s adapter=%s viewport=%s scale3d=%.2f msaa=%d" % [
		world.renderer, RenderingServer.get_video_adapter_name(), str(SIZE), vp.scaling_3d_scale, vp.msaa_3d])
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	world.rig.reduce_motion = true
	world.rig.set_jar_region(Rect2(0.0, BAND.x, 390.0, BAND.y), SCREEN_H_PT)
	for pair: Array in [["day", 0.0], ["night", 1.0]]:
		await _shot(String(pair[0]), float(pair[1]))
	quit(0)


func _shot(label: String, night: float) -> void:
	world.set_visuals(StateLooks.look_for(&"at_peak"))
	world.jar.set_time_override(CAPTURE_TIME)
	world.set_night(night)
	world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_distance(), world.rig.home_target)
	for i: int in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if not raw_dir.is_empty():
		img.save_png(raw_dir.path_join("kitchen_b_home_%s.png" % label))
	var small: Image = img.duplicate() as Image
	small.resize(SIZE.x / 2, SIZE.y / 2, Image.INTERPOLATE_LANCZOS)
	var path: String = out_dir.path_join("kitchen_b_home_%s.jpg" % label)
	var err: Error = small.save_jpg(path, 0.86)
	print("SHOT %s night=%.1f home_dist=%.3f -> %s err=%d" % [label, night, world.rig.home_distance(), path, err])
