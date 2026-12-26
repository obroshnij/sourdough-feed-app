extends TestCase
## U1 (architecture §18.10, ux-design §26.2.1, direction B "Cobalt Morning"): WCAG 2.2 contrast computed from
## the palette tokens, never eyeballed, at every night blend the game uses (Session.get_night_factor(), D-043).
## Body text holds 4.5:1. Large text, icons and the marks that carry meaning hold 3:1. B's butter accent is
## decorative (1.63:1 on white), so every butter fill carries an ink edge that holds 3:1 instead. Status is never
## shown by color alone (CLAUDE.md rule 7): each state has its own icon shape and a word, and the word's color
## never depends on the tone. Disabled text is exempt (WCAG 1.4.3, inactive components), so it isn't checked.

const H := preload("res://tests/unit/ui/ui_harness.gd")

## Day, the middle of the fade, and night.
const BLENDS: Array[float] = [0.0, 0.5, 1.0]
const TEXT_MIN: float = 4.5
const GRAPHIC_MIN: float = 3.0
## B's sticker edge (ux §26.3): 2 pt of ink around every butter control.
const EDGE_MIN: int = 2

var _tree: SceneTree = null
var _ui: UiRoot = null


func before_each() -> void:
	I18nLoader.load_all()
	_tree = Engine.get_main_loop() as SceneTree
	# The root only takes children once the first frame has run.
	await _tree.process_frame


func after_each() -> void:
	if _ui != null:
		# set_night_blend() merges into the one shared Theme: put it back to day for the tests after this one.
		_ui.set_night_blend(0.0)
		_ui.get_parent().queue_free()
		_ui = null
	await _tree.process_frame


## ux §26.2.1's table, so a value can't drift from the doc it was checked against.
func test_palette_is_direction_b() -> void:
	var day := UiPalette.new(0.0)
	var want: Dictionary[StringName, String] = {
		&"surface": "FFFFFF", &"surface_alt": "EDF1F7", &"ink": "13213A", &"ink_muted": "475673",
		&"outline": "7A879F", &"accent": "F4C542", &"on_accent": "13213A", &"select": "2B4FA0",
		&"on_select": "FFFFFF", &"on_tone": "FFFFFF", &"care_fill": "F4E4BE", &"tone_good": "1F7A4A",
		&"tone_watch": "8A6400", &"tone_care": "6E4F12", &"tone_stop": "A3261B", &"tone_rest": "2D5C9E",
	}
	for role: StringName in want:
		check_eq(day.role(role).to_html(false).to_upper(), want[role], String(role))
	check_eq(UiPalette.new(1.0).role(&"surface").to_html(false).to_upper(), "E6EBF3", "B's night surface (ux §26.3)")
	check_close(day.role(&"plate").a, 0.95, 0.0, 0.001, "B's plates are 0.95 white by day")
	check(UiPalette.new(1.0).role(&"plate").a >= day.role(&"plate").a - 0.0001, "plates never thin out at night")
	for role: StringName in UiPalette.ROLES:
		check(day.role(role).a > 0.0, "%s is a real color" % role)


func test_body_text_holds_4_5_to_1() -> void:
	for night: float in BLENDS:
		var p := UiPalette.new(night)
		var tag: String = "night %.1f:" % night
		var ink: Color = p.role(&"ink")
		var muted: Color = p.role(&"ink_muted")
		for bg: StringName in [&"surface", &"surface_alt"]:
			_text(ink, p.role(bg), "%s ink on %s" % [tag, bg])
			_text(muted, p.role(bg), "%s ink_muted on %s" % [tag, bg])
		_text(p.role(&"on_accent"), p.role(&"accent"), tag + " on_accent on accent (the butter button's label)")
		_text(p.role(&"on_accent"), UiPalette.pressed(p.role(&"accent")), tag + " on_accent on the pressed accent")
		_text(p.role(&"on_select"), p.role(&"select"), tag + " on_select on select (a chosen chip or tile)")
		_text(p.role(&"surface"), ink, tag + " surface on ink (toast, long-press label)")
		_text(ink, p.role(&"care_fill"), tag + " ink on care_fill (the unhealthy pill)")
		_text(muted, p.role(&"care_fill"), tag + " ink_muted on care_fill")
		for tone: StringName in UiPalette.TONES:
			_text(p.role(&"on_tone"), UiPalette.tone(tone), "%s on_tone on tone %s" % [tag, tone])
		# AC-12.4: plates over the 3D scene, with the worst case behind them, pure black and pure white.
		var plate: Color = p.role(&"plate")
		for behind: Color in [Color.BLACK, Color.WHITE]:
			var shown: Color = behind.lerp(UiPalette.faded(plate, 1.0), plate.a)
			_text(ink, shown, "%s ink on a plate over %s" % [tag, behind.to_html(false)])
			_text(muted, shown, "%s ink_muted on a plate over %s" % [tag, behind.to_html(false)])


func test_large_text_icons_and_marks_hold_3_to_1() -> void:
	for night: float in BLENDS:
		var p := UiPalette.new(night)
		var tag: String = "night %.1f:" % night
		for bg: StringName in [&"surface", &"surface_alt"]:
			var under: Color = p.role(bg)
			_graphic(p.role(&"outline"), under, "%s outline on %s (edges, the toggle off)" % [tag, bg])
			_graphic(p.role(&"select"), under, "%s select on %s (toggle on, chosen border, open bar, new dot)" % [tag, bg])
			_graphic(p.role(&"ink"), under, "%s ink on %s (icons, the butter button's edge)" % [tag, bg])
			for tone: StringName in UiPalette.TONES:
				_graphic(UiPalette.tone(tone), under, "%s tone %s on %s (status icon and border)" % [tag, tone, bg])
		_graphic(p.role(&"on_select"), p.role(&"select"), tag + " on_select on select (the check, the knob)")
		_graphic(UiPalette.tone(&"care"), p.role(&"care_fill"), tag + " care icon and border on care_fill")
		_graphic(p.role(&"ink"), p.role(&"accent"), tag + " ink icon on accent")


## ux §26.2.1: B's butter is 1.63:1 on white, so it is decoration, never the only edge of a control. Every themed
## box filled with the accent (rest or pressed) carries an ink border of 2 pt or more, and that border holds 3:1.
func test_the_accent_fill_always_has_an_ink_edge() -> void:
	for night: float in [0.0, 1.0]:
		var p := UiPalette.new(night)
		var t: Theme = ThemeBuilder.build(p, 1.0)
		var fills: Array[Color] = [p.role(&"accent"), UiPalette.pressed(p.role(&"accent"))]
		var found: int = 0
		for type: String in t.get_type_list():
			for slot: String in t.get_stylebox_list(type):
				var box: StyleBoxFlat = t.get_stylebox(slot, type) as StyleBoxFlat
				if box == null or not box.draw_center or not fills.has(box.bg_color):
					continue
				found += 1
				var tag: String = "night %.1f: %s.%s" % [night, type, slot]
				if ratio(box.bg_color, p.role(&"surface")) >= GRAPHIC_MIN:
					check(true, tag + " holds 3:1 by its fill")
					continue
				check(box.border_width_left >= EDGE_MIN and box.border_width_right >= EDGE_MIN
					and box.border_width_top >= EDGE_MIN and box.border_width_bottom >= EDGE_MIN,
					"%s has a %d pt edge all round" % [tag, EDGE_MIN])
				_graphic(box.border_color, p.role(&"surface"), tag + " edge on surface")
				_graphic(box.border_color, p.role(&"surface_alt"), tag + " edge on surface_alt")
		check(found >= 2, "night %.1f: found the accent boxes (%d)" % [night, found])


## Rule 7 on the real pill, by day and at night: 11 icon shapes for 11 states, a translated word on each, the word
## in ink (or on_tone on the moldy fill, never the tone itself), and the word and icon hold their contrast on the
## pill's own fill. U5: B's strip too (17e): the word in ink on the plate, the white icon on the tone's disc.
func test_status_is_never_color_alone() -> void:
	for device: String in ["iphone_17e_390x844", "android_360x640"]:
		_ui = H.mount(_tree.root, device)
		await H.settle(_tree)
		var pill: StatusPill = _ui.hud.status_pill
		for night: float in [0.0, 1.0]:
			_ui.set_night_blend(night)
			var p := UiPalette.new(night)
			var shapes: Dictionary[String, StringName] = {}
			for snap: StarterSnapshot in H.all_snapshots():
				_ui.apply_snapshot(snap)
				await _tree.process_frame
				var tag: String = "%s night %.0f: %s/%s" % [device, night, snap.state, snap.dormant_cause]
				var tone: Color = UiPalette.tone(StatusStyle.tone(snap.state))
				var shape: Texture2D = pill.disc_icon() if pill.strip else pill.icon
				check(shape != null, tag + " has an icon")
				check(pill.text != "" and pill.text != String(Keys.status_word(snap.state, snap.dormant_cause)),
					tag + " has a translated word")
				if shape != null:
					shapes[shape.resource_path] = snap.state
				var word: Color = pill.get_theme_color(&"font_color")
				var fill: Color = (pill.get_theme_stylebox(&"normal") as StyleBoxFlat).bg_color
				# The pill sits on the HUD plate (the strip is its own plate, over the scene): what shows through is
				# the fill over the plate.
				var plate: Color = p.role(&"plate")
				var under: Color = Color.BLACK.lerp(UiPalette.faded(plate, 1.0), plate.a)
				var shown: Color = under.lerp(UiPalette.faded(fill, 1.0), fill.a)
				check(word != tone, tag + " word color never is the tone")
				_text(word, shown, tag + " word on the pill")
				if pill.strip:
					check_eq(word, p.role(&"ink"), tag + " the strip's word is ink")
					check_eq(pill.disc_color(), tone, tag + " the disc is the tone")
					_graphic(pill.disc_icon_color(), tone, tag + " the white icon on the disc")
					_graphic(tone, shown, tag + " the disc on the plate")
					continue
				var icon_c: Color = pill.get_theme_color(&"icon_normal_color")
				if StatusStyle.kind(snap.state) == StatusStyle.Kind.STOP:
					check_eq(word, p.role(&"on_tone"), tag + " word is on_tone on the stop fill")
				else:
					check_eq(word, p.role(&"ink"), tag + " word is ink, not the tone")
					check_eq(icon_c, tone, tag + " icon is the tone")
				_graphic(icon_c, shown, tag + " icon on the pill")
			check_eq(shapes.size(), StatusStyle.STATES.size(),
				"%s night %.0f: each of the 11 states has its own icon shape" % [device, night])
		await after_each()


## Every class keeps working at night: the live Theme's Palette roles follow set_night_blend() at every blend,
## and the HUD plate and the pill restyle with it (D-043, ux §16.1).
func test_night_reaches_every_role() -> void:
	_ui = H.mount(_tree.root, "iphone_17e_390x844")
	_ui.apply_snapshot(H.snapshot(&"unhealthy"))
	await H.settle(_tree)
	for night: float in BLENDS:
		_ui.set_night_blend(night)
		await _tree.process_frame
		var p := UiPalette.new(night)
		var t: Theme = _ui.theme
		for role: StringName in UiPalette.ROLES:
			check(t.get_color(role, ThemeBuilder.PALETTE_TYPE).is_equal_approx(p.role(role)),
				"night %.1f: live role %s" % [night, role])
		var plate: StyleBoxFlat = t.get_stylebox(&"panel", &"HudPlate") as StyleBoxFlat
		check(plate.bg_color.is_equal_approx(p.role(&"plate")), "night %.1f: the HUD plate" % night)
		# U5: on the 17e the status is B's strip: the plate's fill with the care tone's 3 pt border.
		var box: StyleBoxFlat = _ui.hud.status_pill.get_theme_stylebox(&"normal") as StyleBoxFlat
		check(box.bg_color.is_equal_approx(p.role(&"plate")), "night %.1f: the care strip's plate" % night)
		check(box.border_color.is_equal_approx(p.role(&"tone_care")) and box.border_width_left == 3,
			"night %.1f: the care strip's tone border" % night)
		check(_ui.hud.status_pill.get_theme_color(&"font_color").is_equal_approx(p.role(&"ink")),
			"night %.1f: the pill's word" % night)


static func luminance(c: Color) -> float:
	var ch: Array[float] = []
	for v: float in [c.r, c.g, c.b]:
		ch.append(v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2]


static func ratio(a: Color, b: Color) -> float:
	var la: float = luminance(a)
	var lb: float = luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _text(fg: Color, bg: Color, what: String) -> void:
	var r: float = ratio(fg, bg)
	check(r >= TEXT_MIN, "%s: %.2f >= 4.5" % [what, r])


func _graphic(fg: Color, bg: Color, what: String) -> void:
	var r: float = ratio(fg, bg)
	check(r >= GRAPHIC_MIN, "%s: %.2f >= 3" % [what, r])
