class_name ShaderBakeList
extends RefCounted
## Dev only: the materials the iOS shader baker must see (D-084). Godot's baker visits only materials saved in
## exported files, and the game builds its own in code, so src/main/shader_bake.tscn holds one bare material per
## shader the game can draw. The game never loads that scene. It is generated:
##
##   Godot --headless --path . -s res://tools/build/shader_bake.gd -- --write    # after a new shader or stock material
##   Godot --headless --path . -s res://tools/build/shader_bake.gd -- --check    # tests/unit/core/test_shader_bake.gd too
##
## Our own shaders are listed by file. Stock materials (StandardMaterial3D, Label3D) are found by walking the real
## world and the share card's rig: Godot writes one shader per combination of their modes and flags, so only those
## count, never colors, numbers or textures. Owner: T1.

const SCENE: String = "res://src/main/shader_bake.tscn"
const WORLD: String = "res://src/view/world.tscn"
const SHADER_DIRS: Array[String] = ["res://src/view/shaders"]
## Whole-number properties that are values, not modes: they never change the generated shader.
const VALUES: Array[StringName] = [&"render_priority", &"heightmap_min_layers", &"heightmap_max_layers"]


## Every shader file of ours that draws in 3D or as the sky, sorted.
static func shader_paths() -> Array[String]:
	var out: Array[String] = []
	for dir: String in SHADER_DIRS:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gdshader"):
				out.append(dir.path_join(f))
	out.sort()
	return out


## The modes and flags of a stock material, as text. Two materials with the same key share one shader.
static func stock_key(m: BaseMaterial3D) -> String:
	var parts: PackedStringArray = PackedStringArray([m.get_class()])
	var plain: BaseMaterial3D = ClassDB.instantiate(m.get_class()) as BaseMaterial3D
	for p: StringName in _modes(m):
		if m.get(p) != plain.get(p):
			parts.append("%s=%s" % [p, str(m.get(p))])
	return " ".join(parts)


## The stock material Godot draws this label with (BaseMaterial3D::get_material_for_2d, 4.7.2). The bake scene holds
## the material, not a Label3D: the baker reads every property of a label out of the tree, which prints 5 errors each,
## and bakes a second copy for signed distance field fonts, which the game doesn't use.
static func label_material(l: Label3D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if l.shaded else BaseMaterial3D.SHADING_MODE_UNSHADED
	match l.alpha_cut:
		Label3D.ALPHA_CUT_DISCARD:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		Label3D.ALPHA_CUT_OPAQUE_PREPASS:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		Label3D.ALPHA_CUT_HASH:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
		_:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if l.double_sided else BaseMaterial3D.CULL_BACK
	m.vertex_color_is_srgb = true
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = l.no_depth_test
	m.fixed_size = l.fixed_size
	m.texture_repeat = false
	m.alpha_antialiasing_mode = l.alpha_antialiasing_mode
	m.texture_filter = l.texture_filter
	if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
		m.billboard_keep_scale = true
		m.billboard_mode = l.billboard
	return m


static func _modes(m: BaseMaterial3D) -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Dictionary in m.get_property_list():
		var type: int = p["type"]
		var usage: int = p["usage"]
		var id := StringName(p["name"] as String)
		if (type == TYPE_BOOL or type == TYPE_INT) and usage & PROPERTY_USAGE_STORAGE and not VALUES.has(id):
			out.append(id)
	return out


## Adds the stock material of every mesh, particle and label under `node` to `found`, by key.
static func collect(node: Node, found: Dictionary[String, BaseMaterial3D]) -> void:
	if node is WorldEnvironment:
		var env: Environment = (node as WorldEnvironment).environment
		if env != null and env.sky != null:
			_add(env.sky.sky_material, found)
	if node is Label3D:
		_add(label_material(node as Label3D), found)
	if node is GeometryInstance3D:
		_add((node as GeometryInstance3D).material_override, found)
		_add((node as GeometryInstance3D).material_overlay, found)
	var mesh: Mesh = null
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		mesh = mi.mesh
		for i: int in mi.get_surface_override_material_count():
			_add(mi.get_surface_override_material(i), found)
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
	elif node is CPUParticles3D:
		mesh = (node as CPUParticles3D).mesh
	if mesh != null:
		for i: int in mesh.get_surface_count():
			_add(mesh.surface_get_material(i), found)
	for child: Node in node.get_children(true):
		collect(child, found)


static func _add(m: Material, found: Dictionary[String, BaseMaterial3D]) -> void:
	if m is BaseMaterial3D:
		found[stock_key(m as BaseMaterial3D)] = m


## The keys the bake scene must hold for these stock materials, sorted.
static func wanted(stock: Dictionary[String, BaseMaterial3D]) -> Array[String]:
	var out: Array[String] = shader_paths()
	var keys: Array[String] = stock.keys()
	keys.sort()
	out.append_array(keys)
	return out


## The keys the committed bake scene holds, sorted the same way.
static func held(scene_root: Node) -> Array[String]:
	var files: Array[String] = []
	var stock: Dictionary[String, BaseMaterial3D] = {}
	collect(scene_root, stock)
	for n: Node in scene_root.get_children():
		var m: ShaderMaterial = null
		if n is WorldEnvironment:
			m = (n as WorldEnvironment).environment.sky.sky_material as ShaderMaterial
		elif n is GeometryInstance3D:
			m = (n as GeometryInstance3D).material_override as ShaderMaterial
		if m != null:
			files.append(m.shader.resource_path)
	files.sort()
	var keys: Array[String] = stock.keys()
	keys.sort()
	files.append_array(keys)
	return files


## The world and the share card's rig, as the game builds them. `world` must be in the tree and ready.
static func collect_game(world: WorldView) -> Dictionary[String, BaseMaterial3D]:
	var stock: Dictionary[String, BaseMaterial3D] = {}
	collect(world, stock)
	var card: SubViewport = world.share.build(Vector2i(8, 8), StateLooks.look_for(&"at_peak"))
	collect(card, stock)
	card.free()
	return stock


## A bare scene with one node per material: no textures, no numbers, only what picks the shader.
static func make_scene(stock: Dictionary[String, BaseMaterial3D]) -> Node3D:
	var root := Node3D.new()
	root.name = "ShaderBake"
	for path: String in shader_paths():
		var mat := ShaderMaterial.new()
		mat.shader = load(path) as Shader
		var node: Node
		if mat.shader.get_mode() == Shader.MODE_SKY:
			var we := WorldEnvironment.new()
			we.environment = Environment.new()
			we.environment.sky = Sky.new()
			we.environment.sky.sky_material = mat
			node = we
		else:
			var mi := MeshInstance3D.new()
			mi.material_override = mat
			node = mi
		_own(root, node, path.get_file().get_basename().to_pascal_case())
	var keys: Array[String] = stock.keys()
	keys.sort()
	for i: int in keys.size():
		var src: BaseMaterial3D = stock[keys[i]]
		var m: BaseMaterial3D = ClassDB.instantiate(src.get_class()) as BaseMaterial3D
		for p: StringName in _modes(src):
			if m.get(p) != src.get(p):
				m.set(p, src.get(p))
		var mi := MeshInstance3D.new()
		mi.material_override = m
		_own(root, mi, "Stock%02d" % i)
	return root


static func _own(root: Node, node: Node, id: String) -> void:
	node.name = id
	root.add_child(node)
	node.owner = root
