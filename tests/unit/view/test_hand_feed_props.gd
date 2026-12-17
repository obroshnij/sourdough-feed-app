extends TestCase
## The hand feed's props (art §24.4 and art-director's contract): the node names, rest positions and extras
## the code reads, the vertex codes, one shared material, and the budget (Mac estimate, placeholders until
## kitchen_props.glb lands). With the GLB in the build, the same checks run on it.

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
		if n != HandFeedProps.SCOOP and n != HandFeedProps.SPOON:
			check(mi.position.distance_to(HandFeedProps.POS[n]) < 0.002, "%s: %s rests at %s (%s)" % [what, n, HandFeedProps.POS[n], mi.position])
		tris += _tris(mi)
		surfaces += mi.mesh.get_surface_count()
	for s: StringName in HandFeedProps.SPOTS:
		var spot: Node3D = HandFeedProps.find(root, s)
		check(spot != null, "%s: %s" % [what, s])
	var tip: Node3D = HandFeedProps.find(root, HandFeedProps.SPOT_TIP_PIVOT)
	if tip != null:
		check(tip.position.distance_to(Vector3(-0.035, 0.027, 0.0)) < 0.001, "%s: the tip pivot at the fillet center" % what)
	var fill: Dictionary = HandFeedProps.extras(HandFeedProps.find(root, HandFeedProps.FILL))
	check(fill.has("fill_scale_table"), "%s: the fill's fill_scale_table" % what)
	var table: Array = fill.get("fill_scale_table", []) as Array
	check_close(HandFeedProps.fill_scale(table, 200.0), 1.0, 0.0, 1e-4, "%s: s is 1 at 200 g" % what)
	check_eq(HandFeedProps.fill_scale(table, 0.5), 0.0, "%s: hidden under 1 g" % what)
	for n: StringName in [HandFeedProps.SCOOP, HandFeedProps.SPOON]:
		check(HandFeedProps.extras(HandFeedProps.find(root, n)).has("handle_dir"), "%s: %s handle_dir" % [what, n])
	check(HandFeedProps.extras(HandFeedProps.find(root, HandFeedProps.JUG)).has("spout_dir"), "%s: the jug's spout_dir" % what)
	check(HandFeedProps.extras(HandFeedProps.find(root, HandFeedProps.SPOT_SPOUT)).has("dir"), "%s: the spout's dir" % what)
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
	for want: int in [0, 1, 2, 4]:
		check(codes.has(want), "vertex code %.2f is used" % (float(want) / 4.0))
	root.free()


func test_the_glb_meets_the_contract_when_it_lands() -> void:
	if not ResourceLoader.exists(HandFeedProps.GLB):
		var stand_in: Node3D = HandFeedProps.load_root()
		check(HandFeedProps.is_placeholder(stand_in), "kitchen_props.glb not in the build yet: placeholders stand in")
		check_eq(String(stand_in.name), "HandFeedProps", "named HandFeedProps either way")
		stand_in.free()
		return
	var root: Node3D = HandFeedProps.load_root()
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
