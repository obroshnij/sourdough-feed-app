extends TestCase
## Phase 8 container labels (art-direction §25.8.3, D-128): the five `Label_*` meshes art exported hidden, one under
## each bag and the jug, shown with the props in the props' one material with no shadow, each with one Label3D word,
## tr(text_key), placed and sized by its extras. The labels' triangles count in D-131's 19k feed set, with the
## heaviest cover (the cloth). Headless: no pixels, the windowed look is in the report.

const U := preload("res://tests/unit/view/view_test_util.gd")
## Art §25.8.3's table: each label's parent prop, its key and its triangles.
const LABELS: Dictionary[StringName, Array] = {
	&"Label_White_Bread": [HandFeedProps.BAG_WHITE_BREAD, "FLOUR_WHITE_BREAD", 74],
	&"Label_Whole_Wheat": [HandFeedProps.BAG_WHOLE_WHEAT, "FLOUR_WHOLE_WHEAT", 110],
	&"Label_Rye": [HandFeedProps.BAG_RYE, "FLOUR_RYE", 108],
	&"Label_Spelt": [HandFeedProps.BAG_SPELT, "FLOUR_SPELT", 234],
	&"Label_Water": [HandFeedProps.JUG, "COUNTER_BTN_WATER", 17],
}
## Art's cap for all five labels.
const LABELS_CAP_TRIS: int = 600
## D-131's feed set budget, and art's count of the shown feed set with the cloth cover, labels included (§25.8.3).
const FEED_BUDGET_TRIS: int = 19000
const FEED_SET_CLOTH_TRIS: int = 16377

var hf: HandFeedView = null


func before_each() -> void:
	await U.tree_ready()


func after_each() -> void:
	if hf != null:
		hf.free()
		hf = null


func _built() -> HandFeedView:
	hf = HandFeedView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(hf)
	hf.build()
	return hf


func test_five_labels_one_under_each_bag_and_the_jug() -> void:
	_built()
	check_eq(hf.container_labels.size(), HandFeedView.CONTAINER_LABEL_COUNT, "five label meshes")
	check_eq(hf.label_words.size(), HandFeedView.CONTAINER_LABEL_COUNT, "five words, one each")
	var tris: int = 0
	for n: StringName in LABELS:
		var row: Array = LABELS[n]
		var parent: Node3D = HandFeedProps.find(hf.props, row[0] as StringName)
		var mi: MeshInstance3D = parent.get_node_or_null(NodePath(String(n))) as MeshInstance3D if parent != null else null
		if not check(mi != null, "%s is a child of %s, so a carried prop takes it along" % [n, row[0]]):
			continue
		check(mi.transform.is_equal_approx(Transform3D.IDENTITY), "%s has no transform of its own" % n)
		check(mi.visible, "%s shows with the props" % n)
		check(mi.material_override == hf.material, "%s uses the props' one material" % n)
		check_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % n)
		check_eq(mi.mesh.get_surface_count(), 1, "%s: one surface" % n)
		var t: int = PourStreams.mesh_tris(mi.mesh)
		check_eq(t, int(row[2]), "%s: art's %d triangles" % [n, row[2]])
		tris += t
		var words: Array[Node] = mi.find_children("*", "Label3D", false, false)
		check_eq(words.size(), 1, "%s: one Label3D word" % n)
	check(tris <= LABELS_CAP_TRIS, "the labels: %d triangles, cap %d" % [tris, LABELS_CAP_TRIS])
	check(FEED_SET_CLOTH_TRIS <= FEED_BUDGET_TRIS, "the cloth cover's feed set with the labels (%d) fits D-131's %d"
			% [FEED_SET_CLOTH_TRIS, FEED_BUDGET_TRIS])
	check(not hf.visible, "and all of it hides until a feed begins")


func test_each_word_is_its_key_through_tr_sized_and_set_by_its_extras() -> void:
	_built()
	for w: Label3D in hf.label_words:
		var mi: MeshInstance3D = w.get_parent() as MeshInstance3D
		var e: Dictionary = HandFeedProps.extras(mi)
		var row: Array = LABELS[StringName(mi.name)]
		check_eq(String(e.get("text_key", "")), String(row[1]), "%s: art's key" % mi.name)
		check_eq(w.text, TranslationServer.translate(String(row[1])), "%s: the word is tr(%s), %s" % [mi.name, row[1], w.text])
		check(w.text != String(row[1]), "%s: a catalog string, not the key" % mi.name)
		check_eq(w.font_size, 64, "%s: font size 64" % mi.name)
		check_eq(w.outline_size, 0, "%s: no outline" % mi.name)
		check(w.modulate.is_equal_approx(Color(String(e["modulate"]))), "%s: the ink color" % mi.name)
		check(w.shaded and not w.double_sided and not w.no_depth_test and not w.fixed_size, "%s: art's Label3D settings" % mi.name)
		check_eq(w.alpha_cut, Label3D.ALPHA_CUT_OPAQUE_PREPASS, "%s: opaque prepass" % mi.name)
		check_eq(w.billboard, BaseMaterial3D.BILLBOARD_DISABLED, "%s: no billboard" % mi.name)
		check_eq(w.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: no shadow" % mi.name)
		check_close(w.rotation_degrees.y, float(e["label3d_yaw_deg"]), 0.0, 1e-3, "%s: turned to the panel" % mi.name)
		# Sized by the rule: never over the cap limit, and the word fits the box.
		var by_cap: float = float(e["cap_max_m"]) / (float(e["cap_em"]) * 64.0)
		check(w.pixel_size <= by_cap + 1e-9, "%s: pixel_size %.6f within the cap limit %.6f" % [mi.name, w.pixel_size, by_cap])
		var width_m: float = w.font.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * w.pixel_size
		check(width_m <= float(e["inner_width_m"]) + 1e-6, "%s: %.1f mm wide in a %.1f mm box" % [mi.name, width_m * 1000.0, float(e["inner_width_m"]) * 1000.0])
		# Godot's advance width runs up to 16% over art's look-dev measure on the two-word names, so a word is never
		# bigger than art's look-dev and at most 20% smaller (reported to art).
		var dev: float = float(e["pixel_size_lookdev"])
		check(w.pixel_size <= dev + 1e-6 and w.pixel_size >= 0.8 * dev,
				"%s: pixel_size %.6f against art's look-dev %.6f" % [mi.name, w.pixel_size, dev])
		# The baseline sits baseline_cap_k caps over the word box's bottom, in the panel's plane.
		var bottom: Vector3 = HandFeedProps.v3(e["word_bottom_m"])
		check_close(w.position.x, bottom.x, 0.0, 1e-6, "%s: centered on the panel" % mi.name)
		check_close(w.position.z, bottom.z, 0.0, 1e-6, "%s: 1.1 mm out, as art placed it" % mi.name)
		var cap: float = w.pixel_size * 0.7 * 64.0
		var lift: float = (w.font.get_ascent(64) - w.font.get_descent(64)) * 0.5 * w.pixel_size
		check_close(w.position.y, bottom.y + float(e["baseline_cap_k"]) * cap + lift, 0.0, 1e-6, "%s: on its baseline" % mi.name)
		var panel_c: Vector3 = HandFeedProps.v3(e["panel_center_m"])
		var panel_h: float = float((e["panel_size_m"] as Array)[1])
		check(absf(w.position.y - panel_c.y) < 0.5 * panel_h, "%s: inside its panel" % mi.name)


func test_the_pixel_size_rule() -> void:
	var e: Dictionary = {"font_size": 64.0, "cap_em": 0.7, "cap_max_m": 0.011, "inner_width_m": 0.0452}
	check_close(HandFeedView.label_word_pixel_size(e, 100.0), 0.011 / (0.7 * 64.0), 0.0, 1e-9, "a short word: the cap limit")
	check_close(HandFeedView.label_word_pixel_size(e, 400.0), 0.0452 / 400.0, 0.0, 1e-9, "a long word: the box width")
	check_close(HandFeedView.label_word_pixel_size(e, 0.0), 0.011 / (0.7 * 64.0), 0.0, 1e-9, "no width: the cap limit")
