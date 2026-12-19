extends SceneTree
## The hand feed's spoon and flour bags as the phone draws them (art-direction §24.6, 6D). Dev only, never
## part of the game: art/ carries .gdignore, so Godot never imports this file. Run it windowed after an import:
##   Godot --path . -s <absolute path>/art/godot/spoon_capture.gd -- --out=<dir> [--tag=<name>]
## Loads assets/3d/kitchen_props.glb beside the real world.tscn with the game's own material
## (HandFeedProps.make_material(), so T2's props.gdshader, not a reference decode) and renders at the
## iPhone 13 Pro's 1170 x 2532 with the project's 3D scale and MSAA. The spoon takes the poses
## hand_feed_view.gd gives it (stirring, a discard trip at the mouth) at that step's framing, then rests
## (in the bowl in 6C, on the counter in front from 6D on), and a 6D counter view. Each spoon frame gets a
## 2x crop around the spoon, the size a phone shows it at.

const SIZE: Vector2i = Vector2i(1170, 2532)
const PROPS: String = "res://assets/3d/kitchen_props.glb"
const ON_SCALE: Vector3 = Vector3(0.0, 0.020, 0.0)
const STEP_SHIFT: float = 0.5 - 0.28
const CROP: int = 520

var vp: SubViewport
var world: WorldView
var rest: Dictionary[Node3D, Transform3D] = {}
var props: Node3D
var spoon: Node3D
var spoon_dir: Vector3 = Vector3.UP
var out_dir: String = ""
var tag: String = "now"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
	if out_dir.is_empty():
		push_error("spoon_capture: pass --out=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	vp = SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.scaling_3d_scale = float(ProjectSettings.get_setting("rendering/scaling_3d/scale", 1.0))
	vp.msaa_3d = int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)) as Viewport.MSAA
	root.add_child(vp)
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	vp.add_child(world)
	for i: int in range(3):
		await process_frame
	world.apply_look(ViewLook.for_renderer(world.renderer))
	world.rig.set_process(false)
	world.set_tier(QualityTier.Tier.B)
	var model: Node3D = world.get_node(^"Jar/Model") as Node3D
	for c: Node in model.get_children():
		if c is Node3D and c.name != &"Counter":
			rest[c as Node3D] = (c as Node3D).transform
	props = HandFeedProps.load_root()
	world.add_child(props)
	var mat: ShaderMaterial = HandFeedProps.make_material()
	var tris: int = 0
	for c: Node in props.get_children():
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c as MeshInstance3D
			mi.material_override = mat
			var n: int = 0
			for s: int in range(mi.mesh.get_surface_count()):
				var idx: PackedInt32Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array
				n += idx.size() / 3
			tris += n
			print("NODE %s tris=%d pos=%s extras=%s" % [c.name, n, str(mi.position),
				JSON.stringify(HandFeedProps.extras(mi))])
	print("ENV renderer=%s adapter=%s props_tris=%d placeholder=%s" % [world.renderer,
		RenderingServer.get_video_adapter_name(), tris, str(HandFeedProps.is_placeholder(props))])
	spoon = HandFeedProps.find(props, HandFeedProps.SPOON)
	var hd: Array = HandFeedProps.extras(spoon).get("handle_dir", [0.0, 1.0, 0.0]) as Array
	spoon_dir = Vector3(float(hd[0]), float(hd[1]), float(hd[2])).normalized()

	var p: VisualParams = StateLooks.look_for(&"active")
	p.cover = &"none"
	world.set_visuals(p)
	world.jar.set_time_override(10.0)
	for n: Node3D in rest:
		n.transform = Transform3D(Basis.IDENTITY, ON_SCALE) * rest[n]
	var surface_y: float = ON_SCALE.y + world.jar.floor_y + p.level_m
	var mouth_y: float = ON_SCALE.y + JarGeometry.HEIGHT_M
	var home: float = world.rig.home_distance()
	var a: float = 0.55
	var shots: Array[Dictionary] = [
		# hand_feed_view.gd framing(STEP_STIR) and _pose_spoon's stir pose (lean 0.32, 17 mm off the axis).
		{"name": "stir", "yaw": -12.0, "pitch": 45.0, "zoom": 1.2, "target": Vector3(0.0, 0.125, 0.0) + ON_SCALE,
			"xf": _upright(Vector3(cos(a) * 0.017, surface_y - 0.006, sin(a) * 0.017), Vector3(cos(a), 0.0, sin(a)), 0.32)},
		# framing(STEP_DISCARD) and _spoon_trip at the mouth (lean 0.6 toward +x and the front).
		{"name": "trip", "yaw": -22.0, "pitch": 24.0, "zoom": 0.92, "target": Vector3(-0.053, 0.095, 0.01) + ON_SCALE,
			"xf": _upright(Vector3(0.0, mouth_y + 0.03, 0.0), Vector3(1.0, 0.0, 0.4).normalized(), 0.6)},
		# The spoon at rest: in the bowl before 6D, on the counter in front from 6D on (its GLB pose).
		{"name": "rest", "yaw": -12.0, "pitch": 30.0, "zoom": 1.6,
			"target": spoon.position + spoon_dir * 0.07 if spoon.position.z > 0.05 else Vector3(-0.125, 0.04, 0.0) + ON_SCALE,
			"xf": spoon.transform},
		# The 6D counter view (ux §25.3: yaw -12, pitch 30), the bags with the spoon at rest.
		{"name": "counter", "yaw": -12.0, "pitch": 30.0, "zoom": 0.62, "target": Vector3(0.0, 0.085, -0.1),
			"xf": spoon.transform, "nocrop": true},
	]
	for s: Dictionary in shots:
		await _shot(s, home)
	quit(0)


## hand_feed_view.gd's _upright_spoon: the handle turned from its rest direction to up plus a lean.
func _upright(p: Vector3, out: Vector3, lean: float) -> Transform3D:
	var dir: Vector3 = (Vector3.UP + out * lean).normalized()
	return Transform3D(Basis(Quaternion(spoon_dir, dir)), p)


func _shot(s: Dictionary, home: float) -> void:
	spoon.transform = s["xf"] as Transform3D
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	world.rig.frame_shift = STEP_SHIFT
	world.rig.set_pose(float(s["yaw"]), float(s["pitch"]), home / float(s["zoom"]), s["target"] as Vector3)
	for i: int in range(8):
		await process_frame
	# A direct draw: macOS skips the frame loop's draws while the window is hidden, so never wait on one.
	RenderingServer.force_draw(false)
	var img: Image = vp.get_texture().get_image()
	var path: String = "%s/spoon_%s_%s.png" % [out_dir, tag, s["name"]]
	img.save_png(path)
	var cam: Camera3D = world.rig.camera
	# Pixels per millimeter at the spoon's bowl: two points 10 mm apart across the view.
	var c: Vector3 = spoon.global_position
	var px_mm: float = cam.unproject_position(c).distance_to(cam.unproject_position(c + cam.global_basis.x * 0.010)) / 10.0
	var vp_scale: float = float(SIZE.x) / float(vp.get_visible_rect().size.x)
	print("SHOT %s dist=%.3f m, %.2f px/mm at the spoon (%.2f pt/mm on the 13 Pro)" % [path,
		home / float(s["zoom"]), px_mm * vp_scale, px_mm * vp_scale / 3.0])
	if s.has("nocrop"):
		return
	# A crop around the spoon's neck (45 mm up the handle), shown 2x with no filtering.
	var neck: Vector3 = spoon.global_transform * (spoon_dir * 0.045)
	var m: Vector2 = cam.unproject_position(neck) * vp_scale
	var r := Rect2i(Vector2i(int(m.x) - CROP / 2, int(m.y) - CROP / 2), Vector2i(CROP, CROP))
	r = r.intersection(Rect2i(Vector2i.ZERO, SIZE))
	var crop: Image = img.get_region(r)
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png("%s/spoon_%s_%s_crop.png" % [out_dir, tag, s["name"]])
