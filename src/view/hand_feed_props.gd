class_name HandFeedProps
extends RefCounted
## The hand-feed props (art-direction.md §24.4, and §24.6's 6D contract): the loader and the placeholders.
## load_root() returns kitchen_props.glb when it is in the build, else placeholder meshes built here with the
## same node names, origins, extras and vertex codes, so the GLB drops in with no code change. Every mesh takes
## the one shared material, M_Prop (props.gdshader).
## Nodes are flat and translation only in the GLB (the §12 rules), so a pose a prop takes in the hand feed is
## HandFeedView's, on top of the rest position here.

const GLB: String = "res://assets/3d/kitchen_props.glb"
const SHADER: String = "res://src/view/shaders/props.gdshader"
const OAK: String = "res://assets/textures/lid_oak_detail.png"

const SCALE: StringName = &"Prop_Scale"
const BOWL: StringName = &"Prop_Discard_Bowl"
const FILL: StringName = &"Prop_Discard_Fill"
const JUG: StringName = &"Prop_Water_Jug"
const SPOON: StringName = &"Prop_Spoon"
## One open bag per canonical flour (art §24.6.3), named by its flour id.
const BAG_PREFIX: String = "Prop_Flour_Bag_"
const BAG_WHITE_BREAD: StringName = &"Prop_Flour_Bag_white_bread"
const BAG_WHOLE_WHEAT: StringName = &"Prop_Flour_Bag_whole_wheat"
const BAG_RYE: StringName = &"Prop_Flour_Bag_rye"
const BAG_SPELT: StringName = &"Prop_Flour_Bag_spelt"
const BAGS: Array[StringName] = [BAG_WHITE_BREAD, BAG_WHOLE_WHEAT, BAG_RYE, BAG_SPELT]
## 6C names, gone from the GLB (art §24.6.6). Kept only until the 6D view replaces the 6C one in wave 2.
const CANISTER: StringName = &"Prop_Flour_Canister"
const SCOOP: StringName = &"Prop_Flour_Scoop"
const MESHES: Array[StringName] = [SCALE, BOWL, FILL, BAG_WHITE_BREAD, BAG_WHOLE_WHEAT, BAG_RYE, BAG_SPELT, JUG, SPOON]

const SPOT_SCALE_TOP: StringName = &"Spot_Scale_Top"
const SPOT_TIP_PIVOT: StringName = &"Spot_Tip_Pivot"
const SPOT_POUR_BOWL: StringName = &"Spot_Pour_Bowl"
const SPOT_DISPLAY: StringName = &"Spot_Scale_Display"
const SPOT_SPOUT: StringName = &"Spot_Jug_Spout"
## Where the screw lid rests on the counter during the feed (art §24.6.6), not the 6B Spot_Lid.
const SPOT_LID_FEED: StringName = &"Spot_Lid_Feed"
const SPOTS: Array[StringName] = [SPOT_SCALE_TOP, SPOT_TIP_PIVOT, SPOT_POUR_BOWL, SPOT_DISPLAY, SPOT_SPOUT, SPOT_LID_FEED]

## Rest positions (Godot, counter top y 0): art §24.4 and §24.6.6.
const POS: Dictionary[StringName, Vector3] = {
	SCALE: Vector3(0.0, 0.0, 0.0),
	BOWL: Vector3(-0.150, 0.0, 0.0),
	FILL: Vector3(-0.150, 0.0, 0.0),
	BAG_WHITE_BREAD: Vector3(0.117, 0.0, 0.090),
	BAG_WHOLE_WHEAT: Vector3(-0.128, 0.0, -0.120),
	BAG_RYE: Vector3(0.212, 0.0, -0.380),
	BAG_SPELT: Vector3(-0.080, 0.0, -0.398),
	JUG: Vector3(0.140, 0.0, -0.080),
	SPOON: Vector3(-0.035, 0.008417, 0.120),
	SPOT_SCALE_TOP: Vector3(0.0, 0.020, 0.0),
	SPOT_TIP_PIVOT: Vector3(-0.035, 0.027, 0.0),
	SPOT_POUR_BOWL: Vector3(-0.142, 0.050, 0.0),
	SPOT_DISPLAY: Vector3(-0.0125, 0.0175, 0.0587),
	SPOT_SPOUT: Vector3(0.0993, 0.1115, -0.0567),
	SPOT_LID_FEED: Vector3(-0.130, 0.01095, 0.130),
}
## The jug's spout direction (art §24.6.6): the jug turns this toward the jar to pour.
const SPOUT_DIR: Vector3 = Vector3(-0.86824, 0.0, 0.49614)
## The spoon's extras (art §24.6.6): from the bowl along the handle, out of the bowl, and its length.
const SPOON_HANDLE_DIR: Vector3 = Vector3(0.74303, -0.01769, 0.66903)
const SPOON_UP_DIR: Vector3 = Vector3(0.01315, 0.99984, 0.01184)
const SPOON_LENGTH_M: float = 0.2017
## The bags' extras (art §24.6.3), by flour id: footprint (u, w) and height, the mouth's half size, its axes,
## the pour lip, the flour's top and the grip, as in the GLB.
const BAG_SPECS: Dictionary[StringName, Dictionary] = {
	&"white_bread": {"height_m": 0.129, "footprint_m": [0.074, 0.052], "mouth_half_m": [0.0354, 0.0244],
		"mouth_u": [-0.97587, 0.0, -0.21835], "lip": [-0.00594, 0.0, 0.02654], "flour_y_m": 0.117,
		"grip_y_m": 0.0774, "yaw": -12.61, "color": "F2EBDD"},
	&"whole_wheat": {"height_m": 0.107, "footprint_m": [0.078, 0.056], "mouth_half_m": [0.0374, 0.0264],
		"mouth_u": [-0.98649, 0.0, -0.1638], "lip": [-0.00478, 0.0, 0.02881], "flour_y_m": 0.095,
		"grip_y_m": 0.0642, "yaw": -9.43, "color": "C4A47C"},
	&"rye": {"height_m": 0.080, "footprint_m": [0.088, 0.062], "mouth_half_m": [0.0424, 0.0294],
		"mouth_u": [-0.97627, 0.0, -0.21657], "lip": [-0.00697, 0.0, 0.03144], "flour_y_m": 0.068,
		"grip_y_m": 0.048, "yaw": -12.51, "color": "9A7D5E"},
	&"spelt": {"height_m": 0.0975, "footprint_m": [0.080, 0.080], "mouth_half_m": [0.034, 0.034],
		"mouth_u": [-0.99415, 0.0, -0.108], "lip": [-0.004, 0.0, 0.03678], "flour_y_m": 0.0855,
		"grip_y_m": 0.0585, "yaw": -6.2, "color": "E3D8C3"},
}


## The bag node for a flour id (Prop_Flour_Bag_<id>).
static func bag_node(flour_id: StringName) -> StringName:
	return StringName(BAG_PREFIX + String(flour_id))


## The flour id of a bag node, or &"" when the name is not a bag.
static func bag_flour(node_name: StringName) -> StringName:
	var n: String = String(node_name)
	return StringName(n.substr(BAG_PREFIX.length())) if n.begins_with(BAG_PREFIX) else &""


## The label's basis on the display (art-director): +Z out of the glass, +Y along it away from the home
## camera, +X along the text.
static func display_basis() -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(-90.0), deg_to_rad(-12.0), 0.0))

## Vertex alpha codes (art-director): oak, the flour surface, the discard, plain.
const CODE_OAK: float = 1.0
const CODE_FLOUR: float = 0.5
const CODE_FILL: float = 0.25
const CODE_PLAIN: float = 0.0

const CREAM: Color = Color("EFE7D8")
const OAT: Color = Color("E6DCCA")
const FOOT: Color = Color("CDBB98")
const SAGE: Color = Color("8E9F86")
const GLASS: Color = Color("3B3732")
const JUG_CREAM: Color = Color("F0E9DC")
## The flours' dry colors (art §9 and §24.6.3), the bags' flour and the stream's.
const FLOUR_DRY: Dictionary[StringName, Color] = {
	&"white_bread": Color("F4EFE6"), &"whole_wheat": Color("D9C6A6"), &"rye": Color("C8B9A5"),
	&"spelt": Color("EDE1C6"),
}


## The props' root: the GLB's scene when it is in the build, else the placeholders. Named HandFeedProps.
static func load_root() -> Node3D:
	var root: Node3D = null
	if ResourceLoader.exists(GLB):
		var ps: PackedScene = load(GLB) as PackedScene
		if ps != null:
			root = ps.instantiate() as Node3D
	if root == null:
		root = build_placeholders()
	root.name = "HandFeedProps"
	return root


## True when the root came from the GLB (its placeholder meta is unset).
static func is_placeholder(root: Node3D) -> bool:
	return root.has_meta(&"placeholder")


## The one shared material, M_Prop.
static func make_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER) as Shader
	m.set_shader_parameter(&"grain", load(OAK) as Texture2D)
	return m


## A node of the props by contract name, or null.
static func find(root: Node3D, node_name: StringName) -> Node3D:
	if root == null:
		return null
	return root.find_child(String(node_name), true, false) as Node3D


## A node's glTF extras (Godot imports them as the "extras" meta), or {}.
static func extras(node: Node) -> Dictionary:
	if node == null or not node.has_meta(&"extras"):
		return {}
	var e: Variant = node.get_meta(&"extras")
	return e as Dictionary if e is Dictionary else {}


## The fill's uniform scale for the grams in the bowl: linear in its fill_scale_table, 0 under 1 g.
static func fill_scale(table: Array, grams: float) -> float:
	if grams < 1.0 or table.is_empty():
		return 0.0
	var prev: Array = table[0] as Array
	if grams <= float(prev[0]):
		return float(prev[1])
	for i: int in range(1, table.size()):
		var row: Array = table[i] as Array
		if grams <= float(row[0]):
			var k: float = (grams - float(prev[0])) / maxf(float(row[0]) - float(prev[0]), 1e-6)
			return lerpf(float(prev[1]), float(row[1]), k)
		prev = row
	return float(prev[1])


# ------------------------------------------------------------------ placeholders

## The placeholder set: simple meshes at the contract positions, with the contract's extras and codes.
static func build_placeholders() -> Node3D:
	var root := Node3D.new()
	root.set_meta(&"placeholder", true)
	_mesh(root, SCALE, _scale_mesh(), {})
	_mesh(root, BOWL, _bowl_mesh(), {"rim_y_m": 0.0497, "inner_radius_m": 0.0578})
	_mesh(root, FILL, _fill_mesh(), {"fill_scale_table": [[1.0, 0.3], [25.0, 0.55], [100.0, 0.85], [200.0, 1.0]]})
	for flour: StringName in BAG_SPECS:
		_mesh(root, bag_node(flour), _bag_mesh(flour), bag_extras(flour))
	var spout: Array = [SPOUT_DIR.x, SPOUT_DIR.y, SPOUT_DIR.z]
	_mesh(root, JUG, _jug_mesh(), {"spout_dir": spout})
	_mesh(root, SPOON, _spoon_mesh(SPOON_HANDLE_DIR), {
		"handle_dir": [SPOON_HANDLE_DIR.x, SPOON_HANDLE_DIR.y, SPOON_HANDLE_DIR.z],
		"up_dir": [SPOON_UP_DIR.x, SPOON_UP_DIR.y, SPOON_UP_DIR.z], "length_m": SPOON_LENGTH_M,
	})
	for s: StringName in SPOTS:
		var m := Marker3D.new()
		m.name = String(s)
		m.position = POS[s]
		root.add_child(m)
	# As the GLB: dir on the spout Empty.
	find(root, SPOT_SPOUT).set_meta(&"extras", {"dir": spout})
	return root


## A bag's extras as the GLB has them (art §24.6.3), in Godot space from its rest position.
static func bag_extras(flour: StringName) -> Dictionary:
	var spec: Dictionary = BAG_SPECS[flour]
	var at: Vector3 = POS[bag_node(flour)]
	var h: float = float(spec["height_m"])
	var u: Vector3 = _v3(spec["mouth_u"] as Array)
	var w := Vector3(u.z, 0.0, -u.x)
	var mouth: Vector3 = at + Vector3(0.0, h, 0.0)
	var lip: Vector3 = mouth + _v3(spec["lip"] as Array)
	return {
		"flour": String(flour), "mouth_center_m": [mouth.x, mouth.y, mouth.z],
		"mouth_half_m": spec["mouth_half_m"], "mouth_u": [u.x, u.y, u.z], "mouth_w": [w.x, w.y, w.z],
		"pour_lip_m": [lip.x, lip.y, lip.z], "flour_y_m": spec["flour_y_m"],
		"grip_m": [at.x, float(spec["grip_y_m"]), at.z], "height_m": h, "footprint_m": spec["footprint_m"],
		"front_yaw_deg": spec["yaw"],
	}


## A Vector3 from an extras array ([x, y, z]), or ZERO.
static func v3(a: Variant) -> Vector3:
	if not (a is Array) or (a as Array).size() < 3:
		return Vector3.ZERO
	var arr: Array = a as Array
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


static func _v3(a: Array) -> Vector3:
	return v3(a)


static func _mesh(root: Node3D, node_name: StringName, mesh: ArrayMesh, ex: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	mi.name = String(node_name)
	mi.mesh = mesh
	mi.position = POS[node_name]
	if not ex.is_empty():
		mi.set_meta(&"extras", ex)
	root.add_child(mi)


## One part of a placeholder: a primitive placed by `xf`, with a vertex color and code, roughness and
## speckle in UV. `flip` turns it inside out (a bowl's inner wall).
class Part:
	var mesh: PrimitiveMesh
	var xf: Transform3D
	var color: Color
	var code: float
	var rough: float
	var speckle: float
	var flip: bool

	func _init(p_mesh: PrimitiveMesh, p_xf: Transform3D, p_color: Color, p_code: float, p_rough: float = 0.5,
			p_speckle: float = 0.0, p_flip: bool = false) -> void:
		mesh = p_mesh
		xf = p_xf
		color = p_color
		code = p_code
		rough = p_rough
		speckle = p_speckle
		flip = p_flip


## The parts merged into one surface (one draw call), in linear vertex color.
static func _merge(parts: Array[Part]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Part in parts:
		var arr: Array = part.mesh.get_mesh_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var nb: Basis = part.xf.basis.inverse().transposed()
		var c: Color = part.color.srgb_to_linear()
		c.a = part.code
		var order: Array[int] = [0, 1, 2]
		if part.flip:
			order = [0, 2, 1]
		for t: int in range(0, idx.size(), 3):
			for o: int in order:
				var i: int = idx[t + o]
				var n: Vector3 = (nb * norms[i]).normalized()
				st.set_normal(-n if part.flip else n)
				st.set_color(c)
				st.set_uv(Vector2(part.rough, part.speckle))
				st.add_vertex(part.xf * verts[i])
	return st.commit()


static func _cyl(r_top: float, r_bot: float, h: float, segs: int = 24, top: bool = true, bottom: bool = true) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = segs
	m.rings = 0
	m.cap_top = top
	m.cap_bottom = bottom
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _ring(r_in: float, r_out: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = r_in
	m.outer_radius = r_out
	m.rings = 24
	m.ring_segments = 4
	return m


static func _at(p: Vector3, b: Basis = Basis.IDENTITY) -> Transform3D:
	return Transform3D(b, p)


## A basis whose +X runs along `dir`.
static func _along(dir: Vector3) -> Basis:
	var x: Vector3 = dir.normalized()
	var up: Vector3 = Vector3.UP if absf(x.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	var z: Vector3 = x.cross(up).normalized()
	var y: Vector3 = z.cross(x).normalized()
	return Basis(x, y, z)


static func _scale_mesh() -> ArrayMesh:
	var yaw := Basis(Vector3.UP, deg_to_rad(-12.0))
	var disp: Vector3 = POS[SPOT_DISPLAY] - Vector3(0.0, 0.0012, 0.0)
	var parts: Array[Part] = [
		Part.new(_cyl(0.075, 0.075, 0.017, 32, false, false), _at(Vector3(0.0, 0.0085, 0.0)), CREAM, CODE_PLAIN, 0.45, 0.2),
		Part.new(_cyl(0.074, 0.074, 0.003, 32, true, false), _at(Vector3(0.0, 0.0185, 0.0)), Color(0.92, 0.92, 0.92), CODE_OAK),
		Part.new(_box(Vector3(0.044, 0.0025, 0.016)), _at(disp, yaw), GLASS, CODE_PLAIN, 0.12),
		Part.new(_cyl(0.004, 0.004, 0.0025, 12, true, false), _at(Vector3(0.024, 0.0195, 0.052)), CREAM, CODE_PLAIN, 0.4),
	]
	return _merge(parts)


static func _bowl_mesh() -> ArrayMesh:
	var parts: Array[Part] = [
		Part.new(_cyl(0.0625, 0.046, 0.045, 28, false, false), _at(Vector3(0.0, 0.0275, 0.0)), OAT, CODE_PLAIN, 0.35, 1.0),
		Part.new(_cyl(0.042, 0.042, 0.005, 28, false, true), _at(Vector3(0.0, 0.0025, 0.0)), FOOT, CODE_PLAIN, 0.8),
		Part.new(_cyl(0.0585, 0.041, 0.040, 28, false, true), _at(Vector3(0.0, 0.030, 0.0)), OAT, CODE_PLAIN, 0.35, 1.0, true),
		Part.new(_ring(0.0585, 0.0625), _at(Vector3(0.0, 0.050, 0.0)), OAT, CODE_PLAIN, 0.35, 1.0),
	]
	return _merge(parts)


static func _fill_mesh() -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.04
	s.is_hemisphere = true
	s.radial_segments = 16
	s.rings = 4
	# The origin is the bowl's base center (the GLB's), so the fill scales up from the bottom.
	var parts: Array[Part] = [Part.new(s, _at(Vector3(0.0, 0.010, 0.0), Basis.from_scale(Vector3(1.0, 0.5, 1.0))), Color.WHITE, CODE_FILL)]
	return _merge(parts)


## A bag: a box (a sack for spelt) facing the counter view, its flour 12 mm below the top, plain code.
static func _bag_mesh(flour: StringName) -> ArrayMesh:
	var spec: Dictionary = BAG_SPECS[flour]
	var h: float = float(spec["height_m"])
	var fp: Array = spec["footprint_m"] as Array
	var yaw := Basis(Vector3.UP, deg_to_rad(float(spec["yaw"])))
	var color := Color(String(spec["color"]))
	var top: Color = FLOUR_DRY.get(flour, Color.WHITE)
	var fy: float = float(spec["flour_y_m"])
	var parts: Array[Part] = []
	if flour == &"spelt":
		var r: float = float(fp[0]) * 0.5
		parts.append(Part.new(_cyl(r * 0.9, r, h, 14, false, true), _at(Vector3(0.0, h * 0.5, 0.0)), color, CODE_PLAIN, 0.8, 0.3))
		parts.append(Part.new(_cyl(r * 0.85, r * 0.85, 0.001, 14, true, false), _at(Vector3(0.0, fy, 0.0)), top, CODE_PLAIN, 0.9, 0.5))
	else:
		var size := Vector3(float(fp[0]), h, float(fp[1]))
		parts.append(Part.new(_box(size), _at(Vector3(0.0, h * 0.5, 0.0), yaw), color, CODE_PLAIN, 0.8, 0.3))
		parts.append(Part.new(_box(Vector3(size.x * 0.92, 0.001, size.z * 0.9)), _at(Vector3(0.0, fy, 0.0), yaw), top, CODE_PLAIN, 0.9, 0.5))
	return _merge(parts)


static func _jug_mesh() -> ArrayMesh:
	var to_jar: Vector3 = SPOUT_DIR
	var spout_c: Vector3 = to_jar * 0.040 + Vector3(0.0, 0.103, 0.0)
	var parts: Array[Part] = [
		Part.new(_cyl(0.036, 0.0425, 0.110, 28, false, true), _at(Vector3(0.0, 0.055, 0.0)), JUG_CREAM, CODE_PLAIN, 0.3, 0.2),
		Part.new(_cyl(0.034, 0.034, 0.002, 28, true, false), _at(Vector3(0.0, 0.106, 0.0)), SAGE, CODE_PLAIN, 0.3),
		Part.new(_box(Vector3(0.032, 0.010, 0.020)), _at(spout_c, _along(to_jar + Vector3(0.0, 0.25, 0.0))), JUG_CREAM, CODE_PLAIN, 0.3),
		Part.new(_box(Vector3(0.012, 0.065, 0.012)), _at(-to_jar * 0.050 + Vector3(0.0, 0.062, 0.0)), JUG_CREAM, CODE_PLAIN, 0.3),
	]
	return _merge(parts)


static func _spoon_mesh(handle_dir: Vector3) -> ArrayMesh:
	var bowl := SphereMesh.new()
	bowl.radius = 0.016
	bowl.height = 0.009
	bowl.radial_segments = 12
	bowl.rings = 4
	var b: Basis = _along(handle_dir)
	var parts: Array[Part] = [
		Part.new(bowl, _at(Vector3.ZERO, b * Basis.from_scale(Vector3(1.4, 1.0, 1.0))), Color.WHITE, CODE_OAK),
		Part.new(_cyl(0.004, 0.0045, 0.17, 8, true, true), _at(handle_dir * 0.105, b * Basis(Vector3.BACK, deg_to_rad(90.0))), Color.WHITE, CODE_OAK),
	]
	return _merge(parts)
