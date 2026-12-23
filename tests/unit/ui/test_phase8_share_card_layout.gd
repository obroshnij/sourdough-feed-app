extends TestCase
## Phase 8 share card layout (coordinator, wave 3; ux §26.4.1): no words ever sit on the jar. The name, its line, the
## sticker, the ribbon, the status pill, the stats and the wordmark never meet the jar's rect on the card, for a short
## name, a long name on 2 lines and the honest card. The jar's bounds the card uses (ShareCardView.JAR_PX) are checked
## against T2's real card rig: every cover's projected glass, band and cover, through the card camera, headless.
## Owner: T3b.

## The rig's bounds may be this far inside JAR_PX (projection and rounding), in picture pixels.
const RIG_SLACK_PX: float = 3.0
## Text keeps at least this much air from the jar, in points.
const AIR_PT: float = 4.0

var tree: SceneTree = null
var _nodes: Array[Node] = []


func before_each() -> void:
	I18nLoader.load_all()
	tree = Engine.get_main_loop() as SceneTree
	await tree.process_frame


func after_each() -> void:
	for n: Node in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	await tree.process_frame


func _view() -> ShareCardView:
	var v := ShareCardView.new()
	tree.root.add_child(v)
	_nodes.append(v)
	await tree.process_frame
	return v


static func card(card_name: String, honest: bool, state: StringName) -> ShareCardData:
	var c := ShareCardData.new()
	c.name = card_name
	c.day_number = 100
	c.state_id = state
	c.maturity_stage = &"mature"
	c.best_rise = 2.4
	c.last_ratio_text = "1:2:2"
	c.last_flours = [&"rye"] as Array[StringName]
	c.location = &"counter"
	c.temperature_c = 22.0
	c.round_day = not honest
	c.honest = honest
	c.born_unix = 1794000000
	return c


func _check_clear(v: ShareCardView, label: String) -> void:
	var jar: Rect2 = v.jar_rect
	check(jar.size.x > 0.0 and jar.size.y > 0.0, "%s: the jar has a rect (%s)" % [label, jar])
	var rects: Dictionary[String, Rect2] = v.text_rects()
	check(rects.has("Name") and rects.has("Line") and rects.has("Status") and rects.has("Wordmark"),
		"%s: the words are all measured (%s)" % [label, rects.keys()])
	for key: String in rects:
		check(not rects[key].grow(AIR_PT).intersects(jar), "%s: %s %s stays off the jar %s" % [label, key, rects[key], jar])
	var pt := Rect2(Vector2.ZERO, Vector2(ShareCardView.PT))
	check(pt.encloses(jar), "%s: the jar stays on the card (%s)" % [label, jar])
	check(jar.position.y >= v.title_bottom() + ShareCardView.JAR_GAP_TOP - 0.01, "%s: the jar starts under the title" % label)
	check(jar.end.y <= v.status_pill.position.y - ShareCardView.JAR_GAP_BOTTOM + 0.01, "%s: and ends above the pill" % label)
	check_close(jar.get_center().x, ShareCardView.PT.x * 0.5, 0.0, 2.0, "%s: the jar is centered" % label)


func test_a_short_name_keeps_its_words_off_the_jar() -> void:
	var v: ShareCardView = await _view()
	v.show_card(card("Bramble", false, &"near_peak"), null)
	await tree.process_frame
	check_eq(v.name_label.get_line_count(), 1, "a short name on one line")
	check_eq(v.name_label.get_theme_font_size(&"font_size"), ShareCardView.NAME_PT, "at full size")
	check(v.sticker.visible and v.ribbon.visible, "the sticker and the day 100 ribbon are measured too")
	_check_clear(v, "short name")
	check_between(v.jar_scale, 0.7, 1.0, "the jar keeps most of its size (%.3f)" % v.jar_scale)


func test_a_long_name_wraps_to_two_lines_and_the_jar_moves_down() -> void:
	var v: ShareCardView = await _view()
	v.show_card(card("Bramble", false, &"active"), null)
	await tree.process_frame
	var one_line_top: float = v.jar_rect.position.y
	# NAME_MAX_CHARS (16) with spaces, and the widest single word, which breaks inside the word.
	for long_name: String in ["Sir Crumbleworth", "Wwwwwwwwwwwwwwww"]:
		v.show_card(card(long_name, false, &"recovering"), null)
		await tree.process_frame
		check_eq(v.name_label.get_line_count(), ShareCardView.NAME_LINES, "%s wraps to 2 lines" % long_name)
		check_eq(v.name_label.get_theme_font_size(&"font_size"), ceili(ShareCardView.NAME_PT * FitLabel.MIN_FIT),
			"%s at 85%%" % long_name)
		check(v.jar_rect.position.y > one_line_top + 20.0, "%s: the jar starts lower (%.1f, was %.1f)" %
			[long_name, v.jar_rect.position.y, one_line_top])
		_check_clear(v, long_name)


func test_the_honest_card_keeps_its_words_off_the_jar() -> void:
	var v: ShareCardView = await _view()
	for honest_name: String in ["Bramble", "Bubbles McFlour"]:
		v.show_card(card(honest_name, true, &"unhealthy"), null)
		await tree.process_frame
		check(not v.sticker.visible and not v.ribbon.visible, "%s: no sticker or ribbon" % honest_name)
		check(v.line_label.size.x > ShareCardView.PT.x - ShareCardView.MARGIN * 2.0 - 1.0,
			"%s: the honest line runs the full width" % honest_name)
		_check_clear(v, "honest " + honest_name)


func test_every_status_word_fits_under_the_jar() -> void:
	var v: ShareCardView = await _view()
	for state: StringName in [&"active", &"at_peak", &"collapsing", &"developing", &"freshly_fed", &"hungry", &"near_peak",
			&"recovering", &"unhealthy"]:
		v.show_card(card("Sir Crumbleworth", false, state), null)
		await tree.process_frame
		check(not Rect2(v.status_pill.position, v.status_pill.size).intersects(v.jar_rect), "%s's pill is off the jar" % state)
		check(v.status_pill.position.x + v.status_pill.size.x <= ShareCardView.PT.x - ShareCardView.MARGIN,
			"%s's pill stays on the card" % state)


## Ruling 4 (b_share_card_1080): on the card, normal and peak pills are white (the surface role) with the filled icon;
## care and stop look exactly as on the HUD, so the card never softens them. Moldy never makes a card, but its pill is
## checked too.
func test_the_card_pill_is_white_with_a_filled_icon_for_normal_and_peak() -> void:
	var v: ShareCardView = await _view()
	# The HUD's pill for the same state, beside the card's so both read the card's theme.
	var hud_pill := StatusPill.new()
	v.status_pill.get_parent().add_child(hud_pill)
	var surface: Color = v.status_pill.get_theme_color(&"surface", ThemeBuilder.PALETTE_TYPE)
	for state: StringName in StatusStyle.TONES:
		v.show_card(card("Bramble", state == &"unhealthy", state), null)
		hud_pill.set_status(state)
		await tree.process_frame
		var pill: StatusPill = v.status_pill
		check(pill.on_card, "%s: the card's pill is on_card" % state)
		var box: StyleBoxFlat = pill.get_theme_stylebox(&"normal") as StyleBoxFlat
		var hud_box: StyleBoxFlat = hud_pill.get_theme_stylebox(&"normal") as StyleBoxFlat
		var kind: StatusStyle.Kind = StatusStyle.kind(state)
		if kind == StatusStyle.Kind.NORMAL or kind == StatusStyle.Kind.PEAK:
			check_eq(box.bg_color, surface, "%s: a white fill" % state)
			check(hud_box.bg_color != surface, "%s: which the HUD's pill doesn't have (%s)" % [state, hud_box.bg_color])
			check(pill.icon == UiIcon.status(state, true), "%s: the filled icon" % state)
			check(hud_pill.icon == UiIcon.status(state, false), "%s: the HUD keeps the outline icon" % state)
		else:
			check_eq(box.bg_color, hud_box.bg_color, "%s: the HUD's fill, unchanged" % state)
			check_eq(box.border_color, hud_box.border_color, "%s: the HUD's border" % state)
			check_eq(box.get_border_width(SIDE_LEFT), hud_box.get_border_width(SIDE_LEFT), "%s: the HUD's border width" % state)
			check(pill.icon == hud_pill.icon, "%s: the HUD's icon, unchanged" % state)
			check_eq(pill.get_theme_color(&"font_color"), hud_pill.get_theme_color(&"font_color"), "%s: the HUD's word color" % state)
		check_eq(box.border_color, hud_box.border_color, "%s: the tone border stays" % state)
		check_eq(pill.text, hud_pill.text, "%s: the same word" % state)


func test_the_picture_scales_about_the_jar_and_the_card_takes_its_edge_color() -> void:
	var v: ShareCardView = await _view()
	var img: Image = Image.create_empty(ShareCardView.PX.x, ShareCardView.PX.y, false, Image.FORMAT_RGB8)
	var edge := Color8(52, 80, 124)
	img.fill(edge)
	v.show_card(card("Bramble", false, &"active"), img)
	await tree.process_frame
	check(v.backdrop.color.is_equal_approx(edge), "the card around the picture is the picture's own edge (%s)" % v.backdrop.color)
	check(v.picture.texture != null, "the picture is shown")
	var px_per_pt: float = float(ShareCardView.PX.x) / float(ShareCardView.PT.x)
	var mapped := Rect2(v.picture.position + ShareCardView.JAR_PX.position / px_per_pt * v.jar_scale,
		ShareCardView.JAR_PX.size / px_per_pt * v.jar_scale)
	check(mapped.position.is_equal_approx(v.jar_rect.position) and mapped.size.is_equal_approx(v.jar_rect.size),
		"jar_rect is where the picture puts the jar (%s, %s)" % [mapped, v.jar_rect])
	check(absf(v.picture.size.x / v.picture.size.y - float(ShareCardView.PT.x) / ShareCardView.PT.y) < 0.001,
		"the picture keeps its 4:5 shape")
	v.show_card(card("Bramble", false, &"active"), null)
	await tree.process_frame
	check(v.backdrop.color.is_equal_approx(ShareCapture.CARD_COLOR), "with no picture, the card color")


## T2's rig, headless: each cover's glass, band and cover (not the starter, which is inside the glass), projected
## through CardCamera, sits inside JAR_PX, and together they reach its edges.
func test_jar_px_matches_the_card_rig_for_every_cover() -> void:
	var cap := ShareCapture.new()
	tree.root.add_child(cap)
	_nodes.append(cap)
	await tree.process_frame
	var union := Rect2()
	var first: bool = true
	for cover: StringName in [&"loose_lid", &"tight_lid", &"cloth", &"none"]:
		var v := VisualParams.new()
		v.cover = cover
		var vp: SubViewport = cap.build(ShareCardView.PX, v)
		await tree.process_frame
		var r: Rect2 = _projected_jar(vp)
		check(r.size.x > 100.0 and r.size.y > 500.0, "%s: the jar was found (%s)" % [cover, r])
		check(ShareCardView.JAR_PX.grow(RIG_SLACK_PX).encloses(r), "%s's jar %s is inside JAR_PX %s" %
			[cover, r, ShareCardView.JAR_PX])
		check_close((r.position.x + r.end.x) * 0.5, ShareCardView.JAR_AXIS_PX, 0.0, 8.0, "%s: the jar's axis" % cover)
		union = r if first else union.merge(r)
		first = false
		vp.queue_free()
		await tree.process_frame
	var jp: Rect2 = ShareCardView.JAR_PX
	check(union.position.x <= jp.position.x + RIG_SLACK_PX and union.position.y <= jp.position.y + RIG_SLACK_PX
		and union.end.x >= jp.end.x - RIG_SLACK_PX and union.end.y >= jp.end.y - RIG_SLACK_PX,
		"the covers together reach JAR_PX's edges (%s vs %s): update it if the rig moved" % [union, jp])


func _projected_jar(vp: SubViewport) -> Rect2:
	var cam: Camera3D = vp.get_node(^"CardCamera") as Camera3D
	var jar: Node3D = vp.get_node(^"CardJar") as Node3D
	var out := Rect2()
	var first: bool = true
	for n: Node in jar.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or String(mi.name).begins_with("Starter"):
			continue
		for si: int in mi.mesh.get_surface_count():
			for p3: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var p: Vector2 = cam.unproject_position(mi.global_transform * p3)
				out = Rect2(p, Vector2.ZERO) if first else out.expand(p)
				first = false
	return out
