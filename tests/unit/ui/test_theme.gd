extends TestCase
## The one Theme (architecture §9.1, AC-12.3 to AC-12.5, ux-design §16.1 and §17): fresh against its
## builder, the palette and type scale from the docs, and no Control in the UI resolving to Godot's default
## theme. WCAG contrast lives in test_palette_contrast.gd (U1, architecture §18.10).

const H := preload("res://tests/unit/ui/ui_harness.gd")

## Direction B, "Cobalt Morning" (ux-design §26.2.1, D-128). Disabled has no B value in §26.2.1 (T3a's pick).
const HEX: Dictionary[StringName, String] = {
	&"surface": "#FFFFFF", &"surface_alt": "#EDF1F7", &"ink": "#13213A", &"ink_muted": "#475673",
	&"accent": "#F4C542", &"on_accent": "#13213A", &"select": "#2B4FA0", &"on_select": "#FFFFFF",
	&"outline": "#7A879F", &"disabled": "#7E8AA0", &"on_tone": "#FFFFFF",
	&"tone_good": "#1F7A4A", &"tone_watch": "#8A6400", &"tone_care": "#6E4F12", &"tone_stop": "#A3261B",
	&"tone_rest": "#2D5C9E", &"care_fill": "#F4E4BE",
}


func test_theme_file_is_fresh() -> void:
	var saved: Theme = load(ThemeBuilder.THEME_PATH) as Theme
	check(saved != null, "sourdough_theme.tres loads as a Theme")
	if saved == null:
		return
	# A UiRoot elsewhere may have merged runtime values into the cached copy; read the file itself.
	var disk: Theme = ResourceLoader.load(ThemeBuilder.THEME_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as Theme
	var fresh: Theme = ThemeBuilder.build(UiPalette.new(0.0), 1.0)
	var diffs: PackedStringArray = _diff(disk, fresh)
	check(diffs.is_empty(), "the .tres matches ThemeBuilder (run tests/unit/ui/tools/build_theme.gd): %s" % ", ".join(diffs.slice(0, 8)))
	check(disk.default_font is FontVariation, "the default font is our Figtree face")


func test_palette_matches_the_docs() -> void:
	var t: Theme = ThemeBuilder.build(UiPalette.new(0.0), 1.0)
	for role: StringName in HEX:
		check_eq(t.get_color(role, ThemeBuilder.PALETTE_TYPE).to_html(false).to_upper(), HEX[role].trim_prefix("#"), String(role))
	var night: Theme = ThemeBuilder.build(UiPalette.new(1.0), 1.0)
	check_eq(night.get_color(&"surface", ThemeBuilder.PALETTE_TYPE).to_html(false).to_upper(), "E6EBF3", "surface_night")
	check_close(night.get_color(&"plate", ThemeBuilder.PALETTE_TYPE).a, 0.95, 0.0, 0.001, "night plate alpha 0.95")
	check_close(t.get_color(&"plate", ThemeBuilder.PALETTE_TYPE).a, 0.95, 0.0, 0.001, "day plate alpha 0.95")
	check_close(UiPalette.new(0.5).plate().a, 0.95, 0.0, 0.001, "mid fade plate alpha follows the night factor")
	check_eq(UiPalette.new(0.5).surface().to_html(false).to_upper(),
		UiPalette.SURFACE.lerp(UiPalette.SURFACE_NIGHT, 0.5).to_html(false).to_upper(), "mid fade surface")
	check_close(t.get_color(&"scrim", ThemeBuilder.PALETTE_TYPE).a, 0.42, 0.0, 0.001, "B's scrim is ink at 0.42")


func test_type_scale_matches_ux_17() -> void:
	var expect: Dictionary[float, Array] = {1.0: [20, 17, 16, 14], 1.25: [25, 21, 20, 16], 1.5: [30, 26, 24, 16]}
	for scale: float in expect:
		var t: Theme = ThemeBuilder.build(UiPalette.new(0.0), scale)
		var row: Array = expect[scale]
		var tag: String = "@%d%%" % roundi(scale * 100)
		check_eq(t.get_font_size(&"font_size", &"TitleLabel"), row[0], tag + " title")
		check_eq(t.get_font_size(&"font_size", &"NameLabel"), row[0], tag + " name")
		check_eq(t.get_font_size(&"font_size", &"StatusPill"), row[1], tag + " status word")
		check_eq(t.get_font_size(&"font_size", &"PrimaryButton"), row[1], tag + " button")
		check_eq(t.get_font_size(&"font_size", &"Label"), row[2], tag + " body")
		check_eq(t.get_font_size(&"font_size", &"HintLabel"), row[2], tag + " hint")
		check_eq(t.get_font_size(&"font_size", &"ChipButton"), row[2], tag + " chip")
		check_eq(t.get_font_size(&"font_size", &"ToastLabel"), row[2], tag + " toast")
		check_eq(t.get_font_size(&"font_size", &"ActionBarButton"), row[3], tag + " bar label (capped at 16)")
		check(t.get_font_size(&"font_size", &"BodyLabel") >= 16, tag + " body >= 16 pt")
		check_eq(t.get_font_size(&"font_size", &"BarPopupLabel"), 28, tag + " long-press label 28")


func test_no_control_uses_the_default_theme() -> void:
	I18nLoader.load_all()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	# Run alone (--filter=test_theme), this is the first test that waits: before one frame the root window
	# isn't in the tree yet (SceneTree._initialize), so nothing added to it would be ready.
	await tree.process_frame
	var ui: UiRoot = H.mount(tree.root, "iphone_17e_390x844")
	ui.apply_snapshot(H.snapshot(&"at_peak"))
	ui.sheets.open(&"settings")
	await H.settle(tree, 12)
	var default_theme: Theme = ThemeDB.get_default_theme()
	var checked: int = 0
	for c: Control in H.visible_controls(ui):
		var font: Font = c.get_theme_font(&"font")
		check(font != default_theme.default_font and font != ThemeDB.fallback_font,
			"%s (%s) resolves its font from our Theme" % [c.name, c.get_class()])
		var b: Button = c as Button
		if b != null:
			for slot: StringName in [&"normal", &"pressed", &"focus"]:
				var mine: StyleBox = b.get_theme_stylebox(slot)
				check(mine != default_theme.get_stylebox(slot, &"Button"), "%s %s stylebox is ours" % [c.name, slot])
		checked += 1
	check(checked > 30, "walked %d controls" % checked)
	check_eq((ui.theme as Theme).resource_path, ThemeBuilder.THEME_PATH, "one Theme: the UI root uses sourdough_theme.tres")
	ui.get_parent().queue_free()
	await tree.process_frame


func _diff(a: Theme, b: Theme) -> PackedStringArray:
	var out := PackedStringArray()
	if a.default_font_size != b.default_font_size:
		out.append("default_font_size")
	var kinds: Array[int] = [Theme.DATA_TYPE_COLOR, Theme.DATA_TYPE_CONSTANT, Theme.DATA_TYPE_FONT_SIZE,
		Theme.DATA_TYPE_STYLEBOX, Theme.DATA_TYPE_FONT]
	var types_a: PackedStringArray = a.get_type_list()
	var types_b: PackedStringArray = b.get_type_list()
	types_a.sort()
	types_b.sort()
	if types_a != types_b:
		out.append("type list")
		return out
	for type: String in types_b:
		if a.get_type_variation_base(type) != b.get_type_variation_base(type):
			out.append(type + " base")
		for kind: int in kinds:
			var names_a: PackedStringArray = a.get_theme_item_list(kind, type)
			var names_b: PackedStringArray = b.get_theme_item_list(kind, type)
			names_a.sort()
			names_b.sort()
			if names_a != names_b:
				out.append("%s items %d" % [type, kind])
				continue
			for item: String in names_b:
				var va: Variant = a.get_theme_item(kind, item, type)
				var vb: Variant = b.get_theme_item(kind, item, type)
				if not _same(va, vb):
					out.append("%s.%s" % [type, item])
	return out


func _same(x: Variant, y: Variant) -> bool:
	if typeof(x) != typeof(y):
		return false
	if typeof(x) != TYPE_OBJECT:
		return x == y
	var ox: Object = x
	var oy: Object = y
	if ox == null or oy == null:
		return ox == oy
	if ox.get_class() != oy.get_class():
		return false
	for prop: Dictionary in oy.get_property_list():
		var usage: int = prop.get("usage", 0)
		if usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var pname: StringName = prop.get("name", &"")
		var px: Variant = ox.get(pname)
		var py: Variant = oy.get(pname)
		if typeof(px) == TYPE_OBJECT and typeof(py) == TYPE_OBJECT:
			var rx: Resource = px as Resource
			var ry: Resource = py as Resource
			if rx != null and ry != null and rx.resource_path != "" and rx.resource_path == ry.resource_path:
				continue
			if not _same(px, py):
				return false
		elif typeof(px) == TYPE_FLOAT and typeof(py) == TYPE_FLOAT:
			if not is_equal_approx(float(px), float(py)):
				return false
		elif px != py:
			return false
	return true
