extends TestCase
## Component behavior (ux-design §11, §16, §17): status never by color alone, care and stop pills, safe-area
## floors, the long-press label, the stepper limits and the toggle.

const H := preload("res://tests/unit/ui/ui_harness.gd")

var _tree: SceneTree = null
var _ui: UiRoot = null


func before_each() -> void:
	I18nLoader.load_all()
	UiMotion.reduce = true
	_tree = Engine.get_main_loop() as SceneTree
	# The root only takes children once the first frame has run.
	await _tree.process_frame


func after_each() -> void:
	UiMotion.reduce = false
	if _ui != null:
		_ui.get_parent().queue_free()
		_ui = null
	await _tree.process_frame


func test_status_pill_icon_word_and_kind() -> void:
	# U5: B's status strip on tall screens, the pill in the tag on 360 x 640. Both carry an icon shape and a word.
	for device: String in ["iphone_17e_390x844", "android_360x640"]:
		_ui = H.mount(_tree.root, device)
		await H.settle(_tree)
		var pill: StatusPill = _ui.hud.status_pill
		var strip: bool = device != "android_360x640"
		check_eq(pill.strip, strip, device + " strip look only on tall screens")
		var icons: Dictionary[String, StringName] = {}
		for snap: StarterSnapshot in H.all_snapshots():
			_ui.apply_snapshot(snap)
			await _tree.process_frame
			var tag: String = "%s %s/%s" % [device, snap.state, snap.dormant_cause]
			var shape: Texture2D = pill.disc_icon() if strip else pill.icon
			check(shape != null, tag + " has an icon")
			check(pill.text != "" and pill.text != String(Keys.status_word(snap.state, snap.dormant_cause)), tag + " has a translated word")
			check(pill.accessibility_description.contains(pill.text), tag + " a11y description reads the word")
			if shape == null:
				continue
			icons[shape.resource_path] = snap.state
			var box: StyleBoxFlat = pill.get_theme_stylebox(&"normal") as StyleBoxFlat
			var tone: Color = UiPalette.tone(StatusStyle.tone(snap.state))
			var kind: StatusStyle.Kind = StatusStyle.kind(snap.state)
			var filled: bool = shape.resource_path.ends_with("_filled.svg")
			if strip:
				check_eq(pill.disc_color(), tone, tag + " the disc takes the tone")
				check_eq(pill.disc_icon_color(), UiPalette.ON_TONE, tag + " a white icon on the disc")
				check_eq(pill.get_theme_color(&"font_color"), UiPalette.INK, tag + " the word is ink on the white plate")
				check_eq(box.shadow_size, ThemeBuilder.SHADOW_SIZE, tag + " the plate's shadow, no glow")
				if kind == StatusStyle.Kind.CARE or kind == StatusStyle.Kind.STOP:
					check_eq(box.border_width_left, StatusPill.STRIP_CARE_BORDER, tag + " 3 pt tone border (ux §26.3)")
					check_eq(box.border_color, tone, tag + " in the tone")
					check(filled, tag + " filled icon")
				else:
					check_eq(box.border_width_left, 0, tag + " no border: the disc carries the tone")
					check(not filled, tag + " outline icon")
				continue
			match kind:
				StatusStyle.Kind.CARE:
					check_eq(box.border_width_left, 3, tag + " care: 3 pt border")
					check_eq(box.bg_color, UiPalette.CARE_FILL, tag + " care: honey fill")
					check(filled, tag + " care: filled icon")
				StatusStyle.Kind.STOP:
					check_eq(box.bg_color, UiPalette.TONE_STOP, tag + " stop: filled pill")
					check_eq(pill.get_theme_color(&"font_color"), UiPalette.ON_TONE, tag + " stop: on_tone word")
					check(filled, tag + " stop: filled icon")
				StatusStyle.Kind.PEAK:
					check(box.shadow_size > 0, tag + " peak: glow")
				_:
					check_eq(box.border_width_left, 2, tag + " 2 pt tone border")
					check_eq(pill.get_theme_color(&"font_color"), UiPalette.INK, tag + " word in ink, not the tone")
					check(not filled, tag + " outline icon")
		check_eq(icons.size(), StatusStyle.STATES.size(), device + " each of the 11 states has its own icon shape")
		await after_each()


## U5: the strip lays out its parts as b_home does: the disc on the left, the chevron on the right, the word and
## the hint between them, the new dot inside the plate, and a tap anywhere on it is one press.
func test_status_strip_parts() -> void:
	_ui = H.mount(_tree.root, "iphone_17e_390x844")
	_ui.apply_snapshot(H.snapshot(&"at_peak"))
	await H.settle(_tree)
	var strip: StatusPill = _ui.hud.status_pill
	var r: Rect2 = Rect2(Vector2.ZERO, strip.size)
	var disc: Rect2 = strip.disc_rect()
	var chev: Rect2 = strip.chevron_rect()
	check_close(disc.size.x, StatusPill.DISC, 0.0, 0.01, "the disc is 38 round")
	check_close(disc.position.x, StatusPill.STRIP_PAD, 0.0, 0.01, "12 pt in from the left")
	check_close(disc.get_center().y, r.get_center().y, 0.0, 0.51, "vertically centered")
	check_close(r.end.x - chev.end.x, StatusPill.STRIP_PAD, 0.0, 0.01, "the chevron 12 pt in from the right")
	var hint: Label = _ui.hud.hint_label
	check(hint.get_parent() == strip and hint.is_visible_in_tree(), "the hint sits inside the strip at 100%")
	check_eq(hint.mouse_filter, Control.MOUSE_FILTER_IGNORE, "and a tap on it is the strip's")
	check(hint.position.x >= disc.end.x + StatusPill.STRIP_PAD - 0.51, "the hint starts right of the disc")
	check(hint.position.x + hint.size.x <= chev.position.x - StatusPill.STRIP_PAD + 0.51, "and ends left of the chevron")
	check(hint.position.y + hint.size.y <= r.end.y + 0.51, "inside the plate")
	var box: StyleBox = strip.get_theme_stylebox(&"normal")
	check(hint.position.y >= box.get_margin(SIDE_TOP) + 0.0, "under the word")
	var presses: Array[bool] = []
	_ui.hud.status_pressed.connect(func() -> void: presses.append(true))
	strip.show_new_dot = true
	check(strip.accessibility_description.contains(tr(&"STATUS_NEW_A11Y")), "the new dot is in the description too")
	strip.pressed.emit()
	await H.settle(_tree)
	check_eq(presses.size(), 1, "a tap sends status_pressed (the explainer)")
	check(not strip.show_new_dot, "and clears the new dot")


## T3b's share card pill (U5): `on_card` gives the normal and peak pills the surface fill and the filled icon, so
## the pill reads on the card's photo; care and stop keep their own fills. Still an icon and a word (rule 7).
func test_status_pill_on_card() -> void:
	var holder := Control.new()
	holder.theme = ThemeBuilder.build(UiPalette.new(0.0), 1.0)
	_tree.root.add_child(holder)
	var pill := StatusPill.new()
	pill.on_card = true
	holder.add_child(pill)
	await _tree.process_frame
	for st: StringName in StatusStyle.STATES:
		pill.set_status(st, &"cold" if st == &"dormant" else &"")
		var box: StyleBoxFlat = pill.get_theme_stylebox(&"normal") as StyleBoxFlat
		check(pill.icon != null and pill.icon.resource_path.ends_with("_filled.svg"), "%s: a filled icon on the card" % st)
		check(pill.text != "", "%s: and the word" % st)
		match StatusStyle.kind(st):
			StatusStyle.Kind.CARE:
				check_eq(box.bg_color, UiPalette.CARE_FILL, "%s: care keeps the honey fill" % st)
			StatusStyle.Kind.STOP:
				check_eq(box.bg_color, UiPalette.TONE_STOP, "%s: stop keeps its fill" % st)
			_:
				check_eq(box.bg_color, UiPalette.SURFACE, "%s: the surface fill" % st)
	holder.queue_free()
	await _tree.process_frame


func test_no_red_outside_moldy() -> void:
	for st: StringName in StatusStyle.STATES:
		var stop: bool = StatusStyle.tone(st) == &"stop"
		check_eq(stop, st == &"moldy", "%s uses the stop tone only if moldy" % st)


func test_safe_inset_floors() -> void:
	check_eq(SafeInsets.make(20, 0).with_floors("iOS").bar_gap(), 8.0, "iPhone SE bar gap 8")
	check_eq(SafeInsets.make(47, 34).with_floors("iOS").bar_gap(), 42.0, "iPhone 17e bar gap 42")
	check_eq(SafeInsets.make(24, 0).with_floors("Android").bar_gap(), 56.0, "Android bar gap floor 56")
	check_eq(SafeInsets.make(24, 63).with_floors("Android").bar_gap(), 71.0, "Android keeps a larger reported inset")
	check_eq(SafeInsets.make(62, 34).hud_top(), 70.0, "HUD top = safe top + 8")
	check_eq(SafeInsets.make(0, 0, 12, 0).gutter_left(), 28.0, "gutter 16 + side inset")
	check_eq(SafeInsets.from_display(2.0).top, 0.0, "desktop runs get no insets")


func test_long_press_shows_the_large_label() -> void:
	_ui = H.mount(_tree.root, "iphone_se_375x667")
	await H.settle(_tree)
	var smell: ActionBarButton = _ui.hud.bar_button(&"smell")
	var acted: Array[StringName] = []
	smell.activated.connect(func(id: StringName) -> void: acted.append(id))
	smell.button_down.emit()
	await _tree.create_timer(0.6).timeout
	check(smell.is_popup_visible(), "after 500 ms the label popup shows")
	var popup_label: Label = smell.get_node(^"LabelPopup").get_child(0) as Label
	check_eq(popup_label.get_theme_font_size(&"font_size"), 28, "the popup label is 28 pt (200%)")
	check_eq(popup_label.text, smell.label_text(), "the popup shows the button label")
	smell.button_up.emit()
	smell.pressed.emit()
	check(not smell.is_popup_visible(), "release hides it")
	check(acted.is_empty(), "a long-press doesn't act")
	smell.button_down.emit()
	smell.button_up.emit()
	smell.pressed.emit()
	check_eq(acted, [&"smell"], "a tap acts")


func test_stepper_limits_and_toggle() -> void:
	var holder := Control.new()
	holder.theme = load(ThemeBuilder.THEME_PATH) as Theme
	_tree.root.add_child(holder)
	var st := Stepper.new()
	st.min_value = 24
	st.max_value = 30
	holder.add_child(st)
	st.value = 30
	await _tree.process_frame
	check(st.plus.disabled, "+ disables at the max")
	check(not st.minus.disabled, "- stays on")
	check(st.minus.size.x >= 48.0 and st.minus.size.y >= 48.0, "stepper buttons are 48")
	check(st.minus.accessibility_name != "" and st.plus.accessibility_name != "", "stepper buttons have names")
	st.step(-1)
	check_eq(st.value, 29, "step down")
	st.value = 10
	check_eq(st.value, 24, "clamped to min")
	check(st.minus.disabled, "- disables at the min")
	var row := ToggleRow.new(&"SETTINGS_REDUCE_MOTION")
	holder.add_child(row)
	await _tree.process_frame
	check(row.size.y >= 52.0, "toggle row >= 52 tall")
	check_eq(row.text, tr(&"SETTINGS_REDUCE_MOTION"), "toggle label from its key")
	holder.queue_free()
	await _tree.process_frame


## B's sticker press (ux §26.3, U3): Primary and Secondary take the Theme's 3 pt move, not the 0.96 scale; with
## reduce motion on they wear the *Still twin (no move, the fill darker), picked again at each press. A TextButton
## keeps the scale press, and an owner's own type (the HUD's LidPill) is left alone.
func test_sticker_press_and_reduce_motion() -> void:
	var holder := Control.new()
	holder.theme = load(ThemeBuilder.THEME_PATH) as Theme
	_tree.root.add_child(holder)
	var primary := SdButton.new(&"UI_CLOSE_A11Y", SdButton.Variant.PRIMARY)
	var secondary := SdButton.new(&"UI_CLOSE_A11Y", SdButton.Variant.SECONDARY)
	var pill := SdButton.new(&"UI_CLOSE_A11Y", SdButton.Variant.SECONDARY)
	for b: SdButton in [primary, secondary, pill]:
		holder.add_child(b)
	pill.theme_type_variation = &"LidPill"
	await _tree.process_frame
	# before_each turns reduce motion on.
	check_eq(primary.theme_type_variation, &"PrimaryButtonStill", "reduce motion: Primary wears its still twin")
	check_eq(secondary.theme_type_variation, &"SecondaryButtonStill", "reduce motion: Secondary wears its still twin")
	UiMotion.reduce = false
	primary.button_down.emit()
	check_eq(primary.theme_type_variation, &"PrimaryButton", "motion back on: the next press moves")
	check_eq(primary.scale, Vector2.ONE, "a sticker button never scales")
	primary.button_up.emit()
	pill.button_down.emit()
	check_eq(pill.theme_type_variation, &"LidPill", "an owner's type is kept")
	UiMotion.reduce = true
	secondary.button_down.emit()
	check_eq(secondary.theme_type_variation, &"SecondaryButtonStill", "reduce motion on again: still at the next press")
	secondary.button_up.emit()
	var down: StyleBoxFlat = primary.get_theme_stylebox(&"pressed") as StyleBoxFlat
	var still: StyleBoxFlat = secondary.get_theme_stylebox(&"pressed") as StyleBoxFlat
	check(down != null and down.expand_margin_top < 0.0, "Primary's pressed box moves down")
	check(still != null and is_zero_approx(still.expand_margin_top), "the still twin's pressed box stays put")
	holder.queue_free()
	await _tree.process_frame
