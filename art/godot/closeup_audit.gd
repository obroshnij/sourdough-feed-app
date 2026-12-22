extends SceneTree
## Close-up audit captures (art-direction §24.2, Phase 6B, D-089). Dev only, never part of the game.
## art/ carries .gdignore, so Godot never imports this file. Run it windowed (the headless renderer
## draws nothing), after an import:
##   Godot --path . -s <absolute path>/art/godot/closeup_audit.gd -- --out=<dir> [--only=<name,...>]
## Renders the real world.tscn in a SubViewport at the iPhone 13 Pro's 1170 x 2532 with the project's
## 3D scale (0.75) and MSAA, so texel and silhouette checks match the device's pixel density.
## The lifted jar is simulated: every model node except the Counter is turned about the jar's axis and
## moved by LIFT, the way D-089's double tap will hold it. The counter shader is left as it is today.

const SIZE: Vector2i = Vector2i(1170, 2532)
const CAPTURE_TIME: float = 10.0
## Where the lifted jar is held: up off the counter and toward the player (an assumption for the audit).
const LIFT: Vector3 = Vector3(0.0, 0.05, 0.10)
const JAR_MID_Y: float = 0.095
const GLASS_R: float = 0.042

var vp: SubViewport
var world: WorldView
var model: Node3D
var rest: Dictionary[Node3D, Transform3D] = {}
var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: PackedStringArray = PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	if out_dir.is_empty():
		push_error("closeup_audit: pass --out=<dir>")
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
	print("ENV renderer=%s adapter=%s viewport=%s scale3d=%.2f msaa=%d contract=%s" % [
		world.renderer, RenderingServer.get_video_adapter_name(), str(SIZE), vp.scaling_3d_scale,
		vp.msaa_3d, ", ".join(world.jar.contract_errors)])

	var lc: Vector3 = Vector3(0.0, JAR_MID_Y, 0.0) + LIFT          # lifted jar center
	var shots: Array[Dictionary] = [
		# The lifted jar seen whole, turned to every side (D-089). Distance fills about 75% of the height.
		{"name": "lifted_y000", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": -12.0, "pitch": 12.0, "dist": 0.445, "target": lc},
		{"name": "lifted_y090", "state": "at_peak", "jar_yaw": 90.0, "lift": true, "yaw": -12.0, "pitch": 12.0, "dist": 0.445, "target": lc},
		{"name": "lifted_y180", "state": "at_peak", "jar_yaw": 180.0, "lift": true, "yaw": -12.0, "pitch": 12.0, "dist": 0.445, "target": lc},
		{"name": "lifted_y270", "state": "at_peak", "jar_yaw": 270.0, "lift": true, "yaw": -12.0, "pitch": 12.0, "dist": 0.445, "target": lc},
		# Close range, measured from the glass surface: the side bubbles and the starter's back seam.
		{"name": "side_020_y000", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": 0.0, "pitch": 6.0, "dist": GLASS_R + 0.20, "target": lc + Vector3(0, -0.035, 0)},
		{"name": "side_012_y000", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": 0.0, "pitch": 6.0, "dist": GLASS_R + 0.12, "target": lc + Vector3(0, -0.035, 0)},
		{"name": "side_008_y000", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": 0.0, "pitch": 6.0, "dist": GLASS_R + 0.08, "target": lc + Vector3(0, -0.035, 0)},
		{"name": "side_012_y180", "state": "at_peak", "jar_yaw": 180.0, "lift": true, "yaw": 0.0, "pitch": 6.0, "dist": GLASS_R + 0.12, "target": lc + Vector3(0, -0.035, 0)},
		{"name": "side_008_y180", "state": "at_peak", "jar_yaw": 180.0, "lift": true, "yaw": 0.0, "pitch": 6.0, "dist": GLASS_R + 0.08, "target": lc + Vector3(0, -0.035, 0)},
		# Streaks on the liner after a collapse, front and back (the liner's seam).
		{"name": "streaks_012_y000", "state": "collapsing", "jar_yaw": 0.0, "lift": true, "yaw": 0.0, "pitch": 6.0, "dist": GLASS_R + 0.12, "target": lc + Vector3(0, 0.0, 0)},
		{"name": "streaks_012_y180", "state": "collapsing", "jar_yaw": 180.0, "lift": true, "yaw": 0.0, "pitch": 6.0, "dist": GLASS_R + 0.12, "target": lc + Vector3(0, 0.0, 0)},
		# The rubber band and the glass silhouette.
		{"name": "band_008", "state": "freshly_fed", "jar_yaw": 0.0, "lift": true, "yaw": -30.0, "pitch": 4.0, "dist": GLASS_R + 0.08, "target": lc + Vector3(0.02, -0.057, 0)},
		# The lid wood and the bare neck with its thread.
		{"name": "lid_012", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": -12.0, "pitch": 14.0, "dist": GLASS_R + 0.12, "target": lc + Vector3(0, 0.085, 0)},
		{"name": "lid_008", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": -12.0, "pitch": 14.0, "dist": GLASS_R + 0.08, "target": lc + Vector3(0, 0.085, 0)},
		{"name": "neck_012_open", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "cover": "none", "yaw": -18.0, "pitch": 12.0, "dist": GLASS_R + 0.12, "target": lc + Vector3(0, 0.068, 0)},
		{"name": "neck_012_open_y180", "state": "at_peak", "jar_yaw": 180.0, "lift": true, "cover": "none", "yaw": -18.0, "pitch": 12.0, "dist": GLASS_R + 0.12, "target": lc + Vector3(0, 0.068, 0)},
		# ux §23.3's held pose: about 0.56 m at 1x (SE), pitch up to +35 lid on, +60 lid off, zoom to 3x.
		{"name": "held_1x_p35", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": 0.0, "pitch": 35.0, "dist": 0.56, "target": lc},
		{"name": "held_1x_p60_open", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "cover": "none", "yaw": 0.0, "pitch": 60.0, "dist": 0.56, "target": lc},
		{"name": "held_3x_p60_open", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "cover": "none", "yaw": 0.0, "pitch": 60.0, "dist": 0.187, "target": lc + Vector3(0, 0.02, 0)},
		{"name": "held_3x_side", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "yaw": 0.0, "pitch": 0.0, "dist": 0.187, "target": lc + Vector3(0, -0.035, 0)},
		# The counter while the jar is lifted: today's contact ring and drop shadow stay at the origin.
		{"name": "counter_lifted_home", "state": "at_peak", "jar_yaw": 0.0, "lift": true, "home": true},
		{"name": "counter_resting_home", "state": "at_peak", "jar_yaw": 0.0, "lift": false, "home": true},
		# 6C fill range (D-093): 50 g just fed (10 mm) and 200 g at the tallest in-bounds rise.
		{"name": "fill_050g_fed_home", "state": "freshly_fed", "jar_yaw": 0.0, "lift": false, "home": true, "level": 0.010, "rise": 1.0},
		{"name": "fill_050g_peak_home", "state": "at_peak", "jar_yaw": 0.0, "lift": false, "home": true, "level": 0.010, "rise": 2.5},
		{"name": "fill_200g_peak_home", "state": "at_peak", "jar_yaw": 0.0, "lift": false, "home": true, "level": 0.040, "rise": 2.57},
		{"name": "fill_200g_over_home", "state": "at_peak", "jar_yaw": 0.0, "lift": false, "home": true, "level": 0.040, "rise": 2.89},
		# Hooch band at the 6C fills (spec v1.2 §21.3): 50, 150 and 200 g, hooch 0.46 (36 h) and 1.0.
		{"name": "hooch046_050g", "state": "hungry", "jar_yaw": 0.0, "lift": false, "level": 0.010, "rise": 1.0, "hooch": 0.46, "yaw": -12.0, "pitch": 8.0, "dist": GLASS_R + 0.20, "target": Vector3(0, 0.035, 0)},
		{"name": "hooch100_050g", "state": "hungry", "jar_yaw": 0.0, "lift": false, "level": 0.010, "rise": 1.0, "hooch": 1.0, "yaw": -12.0, "pitch": 8.0, "dist": GLASS_R + 0.20, "target": Vector3(0, 0.035, 0)},
		{"name": "hooch046_150g", "state": "hungry", "jar_yaw": 0.0, "lift": false, "level": 0.030, "rise": 1.0, "hooch": 0.46, "yaw": -12.0, "pitch": 8.0, "dist": GLASS_R + 0.20, "target": Vector3(0, 0.035, 0)},
		{"name": "hooch100_150g", "state": "hungry", "jar_yaw": 0.0, "lift": false, "level": 0.030, "rise": 1.0, "hooch": 1.0, "yaw": -12.0, "pitch": 8.0, "dist": GLASS_R + 0.20, "target": Vector3(0, 0.035, 0)},
		{"name": "hooch046_200g", "state": "hungry", "jar_yaw": 0.0, "lift": false, "level": 0.040, "rise": 1.0, "hooch": 0.46, "yaw": -12.0, "pitch": 8.0, "dist": GLASS_R + 0.20, "target": Vector3(0, 0.035, 0)},
		{"name": "hooch100_200g", "state": "hungry", "jar_yaw": 0.0, "lift": false, "level": 0.040, "rise": 1.0, "hooch": 1.0, "yaw": -12.0, "pitch": 8.0, "dist": GLASS_R + 0.20, "target": Vector3(0, 0.035, 0)},
	]
	for t: String in ["b", "a"]:
		world.set_tier(QualityTier.Tier.B if t == "b" else QualityTier.Tier.A)
		for s: Dictionary in shots:
			var n: String = s["name"] as String
			if not only.is_empty() and not only.has(n):
				continue
			if t == "a" and not (n in ["lifted_y000", "side_012_y000", "lid_012", "neck_012_open"]):
				continue
			await _shot(s, "%s/tier%s_%s.png" % [out_dir, t.to_upper(), n])
	quit(0)


func _shot(s: Dictionary, path: String) -> void:
	var p: VisualParams = StateLooks.look_for(StringName(s["state"] as String))
	if s.has("level"):
		p.level_m = float(s["level"])
	if s.has("rise"):
		p.rise = float(s["rise"])
	if s.has("hooch"):
		p.hooch_depth = float(s["hooch"])
	if s.has("cover"):
		p.cover = StringName(s["cover"] as String)
	# Back to rest first: set_visuals then places the band at the fill, and the lift applies on top.
	for n: Node3D in rest:
		n.transform = rest[n]
	world.set_visuals(p)
	world.jar.set_time_override(CAPTURE_TIME)
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(float(s["jar_yaw"]))),
		LIFT if bool(s["lift"]) else Vector3.ZERO)
	for n: Node3D in rest:
		n.transform = xf * n.transform
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	if s.has("home"):
		world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_distance(), OrbitCamera.HOME_TARGET)
	else:
		world.rig.set_pose(float(s["yaw"]), float(s["pitch"]), float(s["dist"]), s["target"] as Vector3)
	for i: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	var err: Error = img.save_png(path)
	print("SHOT %s %dx%d err=%d cam=%s" % [path, img.get_width(), img.get_height(), err,
		str(world.rig.camera.global_position)])
