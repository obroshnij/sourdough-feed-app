extends SceneTree
## 6C hand-feed props, import and look check (art-direction §24.4). Dev only, never part of the game:
## art/ carries .gdignore, so Godot never imports this file. Run it windowed after an import:
##   Godot --path . -s <absolute path>/art/godot/props_capture.gd -- --out=<dir>
## Loads assets/3d/kitchen_props.glb next to the real world.tscn, prints what the importer made of it
## (nodes, surfaces, extras, the vertex colors as Godot stores them) and renders the step framings at the
## iPhone 13 Pro's 1170 x 2532. The jar is moved up 20 mm onto the scale and tipped about Spot_Tip_Pivot
## the way §24.4 says. The importer's M_Prop ignores the vertex colors, so the captures use REF_SHADER, a
## reference decode of the vertex contract (T2's props shader is the real one): COLOR.rgb is linear
## (Godot keeps the GLB's values, 8 bits per channel), COLOR.a picks oak / flour / discard / plain,
## UV.x is the roughness and UV.y the glaze speckle.

const SIZE: Vector2i = Vector2i(1170, 2532)
const PROPS: String = "res://assets/3d/kitchen_props.glb"
const FIGTREE: String = "res://assets/fonts/figtree/Figtree-Variable.ttf"
const ON_SCALE: Vector3 = Vector3(0.0, 0.020, 0.0)
## The 13 Pro's jar band at the home frame (199 to 730 of 844 pt) and the step framings' band (6% to 50%).
const HOME_SHIFT: float = 0.5 - (199.0 + 730.0) * 0.5 / 844.0
const STEP_SHIFT: float = 0.5 - 0.28
const LID_DETAIL: String = "res://assets/textures/lid_oak_detail.png"
const REF_SHADER: String = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform vec3 oak_light : source_color = vec3(0.678, 0.588, 0.439);
uniform vec3 oak_dark : source_color = vec3(0.431, 0.357, 0.247);
uniform vec3 flour_tint : source_color = vec3(0.957, 0.937, 0.902);
uniform vec3 fill_tint : source_color = vec3(0.961, 0.922, 0.839);
uniform vec3 speck_color : source_color = vec3(0.478, 0.416, 0.333);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 v_pos;
varying vec3 v_nrm;
void vertex() {
	v_pos = VERTEX;
	v_nrm = NORMAL;
}
void fragment() {
	float code = COLOR.a;
	vec3 albedo = COLOR.rgb;
	float rough = UV.x;
	if (code > 0.75) {
		vec3 w = pow(abs(v_nrm), vec3(4.0));
		w /= w.x + w.y + w.z;
		float d = texture(grain, v_pos.zy / 0.064).r * w.x + texture(grain, v_pos.xz / 0.064).r * w.y
				+ texture(grain, v_pos.xy / 0.064).r * w.z;
		albedo = mix(oak_dark, oak_light, d) * COLOR.rgb;
		rough = mix(0.6, 0.4, d);
	} else if (code > 0.375) {
		albedo = flour_tint * COLOR.rgb;
	} else if (code > 0.125) {
		albedo = fill_tint * COLOR.rgb;
	} else {
		// Round dots, 0.5 to 1 mm, about 5 per square cm: a sphere per 1.2 mm cell, cut by the surface.
		vec3 cell = floor(v_pos / 0.0012);
		float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float r = length(fract(v_pos / 0.0012) - 0.5);
		float dotm = step(0.93, h) * (1.0 - smoothstep(0.26, 0.40, r));
		float fade = clamp(2.0 - length(fwidth(v_pos)) / 0.0006, 0.0, 1.0);   // no sparkle under a pixel
		albedo = mix(albedo, speck_color * COLOR.rgb, dotm * UV.y * 0.85 * fade);
	}
	ALBEDO = albedo;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
"""

var vp: SubViewport
var world: WorldView
var rest: Dictionary[Node3D, Transform3D] = {}
var props: Node3D
var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	if out_dir.is_empty():
		push_error("props_capture: pass --out=<dir>")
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

	var packed: PackedScene = load(PROPS) as PackedScene
	if packed == null:
		push_error("props_capture: %s did not load" % PROPS)
		quit(1)
		return
	props = packed.instantiate() as Node3D
	world.add_child(props)
	_report()
	var sh: Shader = Shader.new()
	sh.code = REF_SHADER
	var ref: ShaderMaterial = ShaderMaterial.new()
	ref.shader = sh
	ref.set_shader_parameter(&"grain", load(LID_DETAIL) as Texture2D)
	for c: Node in props.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = ref
	var label: Label3D = _add_label()
	for i: int in range(2):
		await process_frame
	print("LABEL aabb_size=%s" % str(label.get_aabb().size))

	var pivot: Vector3 = (props.get_node(^"Spot_Tip_Pivot") as Node3D).position
	var shots: Array[Dictionary] = [
		{"name": "home_13pro", "tip": 0.0, "shift": HOME_SHIFT, "home": true},
		{"name": "on_scale", "tip": 0.0, "shift": 0.0, "yaw": -12.0, "pitch": 28.0, "dist": 0.50, "target": Vector3(0.0, 0.085, 0.012)},
		{"name": "hooch_13pro", "tip": 35.0, "shift": STEP_SHIFT, "yaw": -40.0, "pitch": 10.0, "dist": 1.02, "target": Vector3(-0.07, 0.08, 0.0)},
		{"name": "canister", "tip": 0.0, "shift": 0.0, "yaw": -28.0, "pitch": 25.0, "dist": 0.60, "target": Vector3(-0.055, 0.125, -0.060)},
		{"name": "jug", "tip": 0.0, "shift": 0.0, "yaw": 14.0, "pitch": 25.0, "dist": 0.58, "target": Vector3(0.060, 0.115, 0.035)},
	]
	for s: Dictionary in shots:
		await _shot(s, pivot)
	quit(0)


func _report() -> void:
	print("ENV renderer=%s adapter=%s" % [world.renderer, RenderingServer.get_video_adapter_name()])
	for c: Node in props.get_children():
		var n3: Node3D = c as Node3D
		var line: String = "NODE %s %s pos=%s basis_identity=%s" % [c.name, c.get_class(), str(n3.position),
			str(n3.basis.is_equal_approx(Basis.IDENTITY))]
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c as MeshInstance3D
			var mesh: ArrayMesh = mi.mesh as ArrayMesh
			var arr: Array = mesh.surface_get_arrays(0)
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] as PackedColorArray
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array
			var sum: Color = Color(0, 0, 0, 0)
			var amin: float = 1.0
			var amax: float = 0.0
			for col: Color in cols:
				sum += col
				amin = minf(amin, col.a)
				amax = maxf(amax, col.a)
			var mean: Color = sum / maxf(float(cols.size()), 1.0)
			var mat: Material = mesh.surface_get_material(0)
			var mat_info: String = "none"
			if mat is BaseMaterial3D:
				var bm: BaseMaterial3D = mat as BaseMaterial3D
				mat_info = "%s %s albedo_from_vc=%s vc_is_srgb=%s cull=%d" % [mat.get_class(), mat.resource_name,
					str(bm.vertex_color_use_as_albedo), str(bm.vertex_color_is_srgb), bm.cull_mode]
			line += " surfaces=%d verts=%d colors=%d uv=%d mean_rgba=(%.4f, %.4f, %.4f, %.4f) alpha=%.4f..%.4f first_rgba=%s uv0=%s mat=[%s]" % [
				mesh.get_surface_count(), (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), cols.size(), uvs.size(),
				mean.r, mean.g, mean.b, mean.a, amin, amax, str(cols[0]) if cols.size() > 0 else "-",
				str(uvs[0]) if uvs.size() > 0 else "-", mat_info]
		if c.has_meta(&"extras"):
			line += " extras=%s" % JSON.stringify(c.get_meta(&"extras"))
		print(line)


func _add_label() -> Label3D:
	var spot: Node3D = props.get_node(^"Spot_Scale_Display") as Node3D
	var ex: Dictionary = spot.get_meta(&"extras", {}) as Dictionary
	var font: FontVariation = FontVariation.new()
	font.base_font = load(FIGTREE) as Font
	font.opentype_features = {"tnum": 1}
	font.variation_opentype = {"wght": 600}
	var label: Label3D = Label3D.new()
	label.name = &"Scale_Digits"
	label.font = font
	label.font_size = 64
	label.pixel_size = float(ex.get("em_m", 0.012857)) / 64.0
	label.text = "148 g"
	label.modulate = Color("#F1E7D6")
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.position = spot.position
	var r: Array = ex.get("label_rotation_deg", [-90.0, -12.0, 0.0]) as Array
	label.rotation_degrees = Vector3(float(r[0]), float(r[1]), float(r[2]))
	props.add_child(label)
	print("LABEL pos=%s rot=%s pixel_size=%.6f (glass %s)" % [str(label.position),
		str(label.rotation_degrees), label.pixel_size, str(ex.get("glass_m", []))])
	return label


func _shot(s: Dictionary, pivot: Vector3) -> void:
	var p: VisualParams = StateLooks.look_for(&"hungry" if float(s["tip"]) > 0.0 else &"active")
	p.cover = &"none"
	for n: Node3D in rest:
		n.transform = rest[n]
	world.set_visuals(p)
	world.jar.set_time_override(10.0)
	var tip: Transform3D = Transform3D(Basis.IDENTITY, pivot) \
		* Transform3D(Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(float(s["tip"]))), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -pivot)
	var xf: Transform3D = tip * Transform3D(Basis.IDENTITY, ON_SCALE)
	for n: Node3D in rest:
		n.transform = xf * n.transform
	world.rig.fov_deg = OrbitCamera.FOV_DEG
	world.rig.frame_shift = float(s["shift"])
	if s.has("home"):
		world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_distance(),
			OrbitCamera.HOME_TARGET + ON_SCALE)
	else:
		world.rig.set_pose(float(s["yaw"]), float(s["pitch"]), float(s["dist"]), s["target"] as Vector3)
	for i: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	var path: String = "%s/%s.png" % [out_dir, s["name"]]
	var err: Error = img.save_png(path)
	print("SHOT %s %dx%d err=%d cam=%s" % [path, img.get_width(), img.get_height(), err,
		str(world.rig.camera.global_position)])
