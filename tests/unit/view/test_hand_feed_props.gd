extends TestCase
## The hand feed's props (art §24.4 and §24.6's 6D contract): the node names, rest positions and extras the
## code reads, the vertex codes, one shared material, and the budget (Mac estimate). The same checks run on
## the placeholders and on kitchen_props.glb.

const BUDGET_TRIS: int = 2600


func _tris(mi: MeshInstance3D) -> int:
	var n: int = 0
	for s: int in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var count: int = verts.size()
		if arr[Mesh.ARRAY_INDEX] != null:
			count = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		n += count / 3
	return n


func _check_root(root: Node3D, what: String) -> void:
	var tris: int = 0
	var surfaces: int = 0
	for n: StringName in HandFeedProps.MESHES:
		var mi: MeshInstance3D = HandFeedProps.find(root, n) as MeshInstance3D
		if not check(mi != null and mi.mesh != null, "%s: %s is a mesh" % [what, n]):
			continue
		check(mi.transform.basis.is_equal_approx(Basis.IDENTITY), "%s: %s has no rotation or scale" % [what, n])
		check(mi.position.distance_to(HandFeedProps.POS[n]) < 0.002, "%s: %s rests at %s (%s)" % [what, n, HandFeedProps.POS[n], mi.position])
		tris += _tris(mi)
		surfaces += mi.mesh.get_surface_count()
	for s: StringName in HandFeedProps.SPOTS:
		var spot: Node3D = HandFeedProps.find(root, s)
		if check(spot != null, "%s: %s" % [what, s]):
			check(spot.position.distance_to(HandFeedProps.POS[s]) < 0.002, "%s: %s at %s (%s)" % [what, s, HandFeedProps.POS[s], spot.position])
	var tip: Node3D = HandFeedProps.find(root, HandFeedProps.SPOT_TIP_PIVOT)
	if tip != null:
		check(tip.position.distance_to(Vector3(-0.035, 0.027, 0.0)) < 0.001, "%s: the tip pivot at the fillet center" % what)
	var fill: Dictionary = HandFeedProps.extras(HandFeedProps.find(root, HandFeedProps.FILL))
	check(fill.has("fill_scale_table"), "%s: the fill's fill_scale_table" % what)
	var table: Array = fill.get("fill_scale_table", []) as Array
	check_close(HandFeedProps.fill_scale(table, 200.0), 1.0, 0.0, 1e-4, "%s: s is 1 at 200 g" % what)
	check_eq(HandFeedProps.fill_scale(table, 0.5), 0.0, "%s: hidden under 1 g" % what)
	var spoon: Dictionary = HandFeedProps.extras(HandFeedProps.find(root, HandFeedProps.SPOON))
	for k: String in ["handle_dir", "up_dir", "length_m"]:
		check(spoon.has(k), "%s: the spoon's %s" % [what, k])
	check(HandFeedProps.v3(spoon.get("handle_dir")).distance_to(HandFeedProps.SPOON_HANDLE_DIR) < 0.01,
			"%s: the spoon's handle_dir is the contract's" % what)
	var spout: Vector3 = HandFeedProps.v3(HandFeedProps.extras(HandFeedProps.find(root, HandFeedProps.JUG)).get("spout_dir"))
	check(spout.distance_to(HandFeedProps.SPOUT_DIR) < 0.01, "%s: the jug's spout_dir %s" % [what, spout])
	check(HandFeedProps.extras(HandFeedProps.find(root, HandFeedProps.SPOT_SPOUT)).has("dir"), "%s: the spout's dir" % what)
	for flour: StringName in [&"white_bread", &"whole_wheat", &"rye", &"spelt"]:
		var bag: Node3D = HandFeedProps.find(root, HandFeedProps.bag_node(flour))
		var ex: Dictionary = HandFeedProps.extras(bag)
		check_eq(String(ex.get("flour", "")), String(flour), "%s: the %s bag's flour" % [what, flour])
		check_eq(HandFeedProps.bag_flour(HandFeedProps.bag_node(flour)), flour, "bag_flour() reads %s back" % flour)
		var want: Dictionary = HandFeedProps.bag_extras(flour)
		for k: String in ["mouth_center_m", "pour_lip_m", "grip_m", "mouth_u", "mouth_w"]:
			var got: Vector3 = HandFeedProps.v3(ex.get(k))
			check(got.distance_to(HandFeedProps.v3(want[k])) < 0.002, "%s: %s %s %s (contract %s)" % [what, flour, k, got, want[k]])
		check_close(float(ex.get("flour_y_m", 0.0)), float(want["flour_y_m"]), 0.0, 0.002, "%s: %s flour_y_m" % [what, flour])
	check(HandFeedProps.find(root, &"Prop_Flour_Canister") == null and HandFeedProps.find(root, &"Prop_Flour_Scoop") == null,
			"%s: no canister or scoop (art §24.6.6)" % what)
	check(tris <= BUDGET_TRIS, "%s: %d triangles, within %d (PERF-6C, Mac estimate)" % [what, tris, BUDGET_TRIS])
	check_eq(surfaces, HandFeedProps.MESHES.size(), "%s: one surface per prop, %d draw calls before the reading" % [what, surfaces])
	print("PROPS %s: %d triangles, %d surfaces + 1 Label3D" % [what, tris, surfaces])


func test_placeholders_meet_the_contract() -> void:
	var root: Node3D = HandFeedProps.build_placeholders()
	_check_root(root, "placeholders")
	var codes: Dictionary[int, int] = {}
	for n: StringName in HandFeedProps.MESHES:
		var mi: MeshInstance3D = HandFeedProps.find(root, n) as MeshInstance3D
		var cols: PackedColorArray = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray
		for c: Color in cols:
			codes[roundi(c.a * 4.0)] = 1
	# Code 0.5 stays in the shader's contract, unused since the bags' flour is plain (art §24.6.6).
	for want: int in [0, 1, 4]:
		check(codes.has(want), "vertex code %.2f is used" % (float(want) / 4.0))
	root.free()


func test_the_glb_meets_the_contract() -> void:
	if not check(ResourceLoader.exists(HandFeedProps.GLB), "kitchen_props.glb is in the build"):
		return
	var root: Node3D = HandFeedProps.load_root()
	check_eq(String(root.name), "HandFeedProps", "named HandFeedProps")
	check(not HandFeedProps.is_placeholder(root), "load_root() takes the GLB")
	_check_root(root, "kitchen_props.glb")
	root.free()


func test_one_material_and_its_codes() -> void:
	var m: ShaderMaterial = HandFeedProps.make_material()
	var src: String = (m.shader as Shader).code
	for u: String in ["flour_tint", "fill_tint", "grain", "fade", "grade_value"]:
		check(src.contains("uniform") and src.contains(u), "props.gdshader has %s" % u)
	check(src.contains("code > 0.75") and src.contains("code > 0.375") and src.contains("code > 0.125"),
			"it decodes 1, 0.5, 0.25 and 0 at the contract's thresholds")
