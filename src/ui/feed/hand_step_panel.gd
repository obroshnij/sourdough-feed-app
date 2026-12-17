class_name HandStepPanel
extends PanelContainer
## The hand feed's step panel (ux-design §24.3). It replaces the action bar in the thumb zone while a hand feed
## is open: surface, top radius 24, no grabber and no swipe (✕ is the only way out). From the top: the step
## dots, the header (‹, the title, ✕), the prompt, the readout (the scale's grams and the target), the scale
## bar, the note slot, the action button (hold, or tap for 1 g) and the bottom row ("Do it for me" and Next).
## It shows HandFeedFlow's draft and sends every tap to the flow; it never changes the draft itself.
## Status is never color alone (hard rule 7): the dots are three shapes, the target marker turns into a check
## shape, a waiting Next always has its note, and past the target the bar just goes on (no red).

## ux §24.3: the readout's display role, 34 / 40 / 44 pt SemiBold with tabular figures, at 100 / 125 / 150%.
const READOUT_PT: Array[int] = [34, 40, 44]
## The header's buttons.
const HEADER_BUTTON: float = 44.0
const HEADER_H: float = 48.0
## Both bottom buttons are 56 tall (ux §24.3).
const BUTTON_H: float = 56.0
const ROW_GAP: int = 8
const NOTE_PULSE_S: float = 0.3
## The bar's full scale where the reading is the jar's total (Open, Hooch, Stir, Band, Close): the 200 g top
## (mechanics §15.4).
const TOTAL_BAR_G: float = 200.0

var flow: HandFeedFlow = null
var dots: HandStepDots = null
var back_button: IconButton = null
var close_button: IconButton = null
var title_label: Label = null
var prompt_label: Label = null
var readout_label: Label = null
var target_label: Label = null
var scale_bar: HandScaleBar = null
var note_label: Label = null
var more_flour_button: SdButton = null
var action_button: SdButton = null
var do_it_button: SdButton = null
var next_button: SdButton = null
## The keys on screen now (QA reads them).
var shown_title_key: StringName = &""
var shown_prompt_key: StringName = &""
var shown_note_key: StringName = &""
## Next is waiting on the draft: it looks disabled but stays tappable.
var next_waiting: bool = false

var _insets: SafeInsets = SafeInsets.new()
var _bottom_row: BoxContainer = null
var _back_spacer: Control = null
var _bottom_pad: Control = null
var _note_box: VBoxContainer = null
var _readout_font: FontVariation = null
var _pulse: Tween = null


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"SheetPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		if is_node_ready():
			_apply_fonts()
			refresh()
	elif what == NOTIFICATION_RESIZED and is_node_ready():
		_fit_bottom_row.call_deferred()


func set_insets(insets: SafeInsets) -> void:
	_insets = insets
	if is_node_ready():
		_place()


## The panel's height at rest: its content's minimum (the jar region's bottom is the screen less this).
func panel_height() -> float:
	return get_combined_minimum_size().y


## Shows the flow's state: called on every flow change.
func refresh() -> void:
	if flow == null or flow.draft == null:
		return
	var d: FeedDraft = flow.draft
	dots.set_steps(flow.steps, flow.step)
	dots.accessibility_name = tr(&"HAND_A11Y_PROGRESS").format({"n": dots.current_index() + 1,
		"total": flow.steps.size()})
	shown_title_key = flow.title_key()
	title_label.text = tr(shown_title_key)
	var back: bool = flow.can_go_back()
	back_button.visible = back
	_back_spacer.visible = not back
	shown_prompt_key = flow.prompt_key()
	prompt_label.text = tr(shown_prompt_key).format(flow.prompt_args())
	var g: int = d.scale_g()
	readout_label.text = tr(&"INFO_WEIGHT").format({"grams": g})
	var tkey: StringName = flow.target_key()
	var t: int = flow.target_g()
	target_label.visible = tkey != &"" and t >= 0
	if target_label.visible:
		target_label.text = tr(tkey).format({"grams": t})
	scale_bar.set_reading(g, t, _bar_max(d, g, t))
	shown_note_key = flow.note_key()
	note_label.visible = shown_note_key != &""
	note_label.text = tr(shown_note_key).format(flow.note_args(shown_note_key)) if note_label.visible else ""
	more_flour_button.visible = shown_note_key == FeedDraft.NOTE_TOTAL_MIN
	var akey: StringName = flow.action_key()
	action_button.visible = akey != &""
	if akey != &"":
		action_button.text_key = akey
	action_button.queue_redraw()
	next_button.visible = flow.has_next()
	_set_next_waiting(flow.next_waits())
	do_it_button.disabled = flow.do_it_dimmed()
	var busy: bool = flow.is_busy()
	action_button.disabled = busy
	back_button.disabled = busy
	more_flour_button.disabled = busy
	_fit_bottom_row()


## A tap on a waiting Next: the note pulses once (the flow sends the two light haptics).
func pulse_note() -> void:
	if not note_label.visible:
		return
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	note_label.pivot_offset = Vector2(0.0, note_label.size.y * 0.5)
	_pulse = create_tween()
	var secs: float = NOTE_PULSE_S * 0.5 * UiMotion.time_scale
	_pulse.tween_property(note_label, "scale", Vector2(1.04, 1.04), secs)
	_pulse.tween_property(note_label, "scale", Vector2.ONE, secs)


func _build() -> void:
	var body := VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override(&"separation", ROW_GAP)
	add_child(body)

	dots = HandStepDots.new()
	dots.name = "Dots"
	body.add_child(dots)

	var header := HBoxContainer.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, HEADER_H)
	body.add_child(header)
	back_button = IconButton.new(&"ui_back", &"HAND_A11Y_BACK")
	back_button.name = "Back"
	back_button.pressed.connect(func() -> void: flow.back())
	header.add_child(back_button)
	_back_spacer = Control.new()
	_back_spacer.name = "BackSpacer"
	_back_spacer.custom_minimum_size = Vector2(HEADER_BUTTON, HEADER_BUTTON)
	_back_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_back_spacer)
	title_label = _label(&"TitleLabel")
	title_label.name = "Title"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title_label)
	close_button = IconButton.new(&"ui_close", &"HAND_A11Y_CLOSE")
	close_button.name = "Close"
	close_button.pressed.connect(func() -> void: flow.cancel())
	header.add_child(close_button)
	for b: IconButton in [back_button, close_button]:
		b.ready.connect(func() -> void: b.custom_minimum_size = Vector2(HEADER_BUTTON, HEADER_BUTTON))

	prompt_label = _label(&"BodyLabel")
	prompt_label.name = "Prompt"
	body.add_child(prompt_label)

	var readout_row := HBoxContainer.new()
	readout_row.name = "Readout"
	body.add_child(readout_row)
	readout_label = _label(&"ValueLabel")
	readout_label.name = "Grams"
	readout_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	readout_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	readout_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	readout_row.add_child(readout_label)
	target_label = _label(&"LinkTitleLabel")
	target_label.name = "Target"
	target_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	target_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	readout_row.add_child(target_label)

	scale_bar = HandScaleBar.new()
	scale_bar.name = "ScaleBar"
	body.add_child(scale_bar)

	_note_box = VBoxContainer.new()
	_note_box.name = "NoteSlot"
	_note_box.add_theme_constant_override(&"separation", 0)
	body.add_child(_note_box)
	note_label = _label(&"HintLabel")
	note_label.name = "Note"
	_note_box.add_child(note_label)
	more_flour_button = SdButton.new(&"HAND_BTN_MORE_FLOUR", SdButton.Variant.TEXT)
	more_flour_button.name = "MoreFlour"
	more_flour_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more_flour_button.pressed.connect(func() -> void: flow.more_flour())
	_note_box.add_child(more_flour_button)

	action_button = SdButton.new(&"HAND_ACTION_DISCARD", SdButton.Variant.PRIMARY)
	action_button.name = "Action"
	action_button.feedback_moment = &""
	action_button.button_down.connect(func() -> void: flow.press_action())
	action_button.button_up.connect(func() -> void: flow.release_action())
	action_button.draw.connect(_draw_hold_fill)
	body.add_child(action_button)

	_bottom_row = BoxContainer.new()
	_bottom_row.name = "BottomRow"
	_bottom_row.add_theme_constant_override(&"separation", ROW_GAP)
	body.add_child(_bottom_row)
	do_it_button = SdButton.new(&"FEED_BTN_DO_IT", SdButton.Variant.SECONDARY)
	do_it_button.name = "DoIt"
	do_it_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	do_it_button.pressed.connect(func() -> void: flow.do_it())
	_bottom_row.add_child(do_it_button)
	next_button = SdButton.new(&"HAND_BTN_NEXT", SdButton.Variant.PRIMARY)
	next_button.name = "Next"
	next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_button.pressed.connect(func() -> void: flow.next())
	_bottom_row.add_child(next_button)
	for b: SdButton in [action_button, do_it_button, next_button]:
		b.ready.connect(func() -> void: b.custom_minimum_size = Vector2(SdButton.MIN_WIDTH, BUTTON_H))

	_bottom_pad = Control.new()
	_bottom_pad.name = "BottomInset"
	_bottom_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_bottom_pad)
	_apply_fonts()


## Bottom wide, its height its content's minimum, its bottom padding the home indicator's gap (as a sheet's).
func _place() -> void:
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = _insets.left
	offset_right = -_insets.right
	offset_bottom = 0.0
	offset_top = 0.0
	_bottom_pad.custom_minimum_size = Vector2(0.0, maxf(_insets.bar_gap() - float(ROW_GAP), 0.0))


func _apply_fonts() -> void:
	if readout_label == null:
		return
	var body_pt: int = get_theme_font_size(&"font_size", &"BodyLabel")
	var idx: int = 0
	for i: int in TypeScale.SCALES.size():
		if TypeScale.size(TypeScale.Role.BODY, TypeScale.SCALES[i]) == body_pt:
			idx = i
	if _readout_font == null:
		_readout_font = UiFonts.figtree(UiFonts.WEIGHT_SEMIBOLD)
		var tag: int = TextServerManager.get_primary_interface().name_to_tag("tnum")
		_readout_font.opentype_features = {tag: 1}
	readout_label.add_theme_font_override(&"font", _readout_font)
	readout_label.add_theme_font_size_override(&"font_size", READOUT_PT[idx])


## The bar's full scale: the jar's starter on Discard, the target and a half on Flour and Water, 200 g after.
func _bar_max(d: FeedDraft, g: int, t: int) -> float:
	if flow.step == FeedDraft.STEP_DISCARD:
		return maxf(d.available_g(), 1.0)
	if t > 0:
		return maxf(float(t) * 1.5, float(g))
	return maxf(TOTAL_BAR_G, float(g))


## Side by side when both labels fit half the width, "Do it for me" first; stacked otherwise (ux §24.1).
func _fit_bottom_row() -> void:
	if _bottom_row == null or not is_inside_tree():
		return
	var width: float = _bottom_row.size.x if _bottom_row.size.x > 0.0 else size.x
	var half: float = (width - float(ROW_GAP)) * 0.5
	var stack: bool = false
	if next_button.visible:
		for b: SdButton in [do_it_button, next_button]:
			if _text_width(b) > half:
				stack = true
	if _bottom_row.vertical != stack:
		_bottom_row.vertical = stack


## A button's one-line width: its label plus its stylebox's padding.
func _text_width(b: SdButton) -> float:
	var font: Font = b.get_theme_font(&"font")
	var pt: int = b.get_theme_font_size(&"font_size")
	var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x if font != null else 0.0
	var box: StyleBox = b.get_theme_stylebox(&"normal")
	return ceilf(w + (box.get_minimum_size().x if box != null else 0.0))


## A waiting Next shows the disabled style but stays tappable (ux §24.4); its note says why.
func _set_next_waiting(on: bool) -> void:
	next_waiting = on
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
		if on:
			next_button.add_theme_stylebox_override(state, next_button.get_theme_stylebox(&"disabled"))
		elif next_button.has_theme_stylebox_override(state):
			next_button.remove_theme_stylebox_override(state)
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		if on:
			next_button.add_theme_color_override(c, next_button.get_theme_color(&"font_disabled_color"))
		elif next_button.has_theme_color_override(c):
			next_button.remove_theme_color_override(c)


## The action button's fill tracks the press (ux §24.3): a lighter band from the left, as far as the step's
## amount has gone toward its end.
func _draw_hold_fill() -> void:
	if flow == null or not flow.hold.held:
		return
	var f: float = flow.action_fill()
	if f <= 0.0:
		return
	var w: float = action_button.size.x * f
	var h: float = action_button.size.y
	var box := StyleBoxFlat.new()
	box.bg_color = Color(get_theme_color(&"on_accent", ThemeBuilder.PALETTE_TYPE), 0.24)
	box.set_corner_radius_all(int(minf(h, w) * 0.5))
	action_button.draw_style_box(box, Rect2(Vector2.ZERO, Vector2(w, h)))


func _process(_delta: float) -> void:
	if visible and flow != null and flow.hold.held:
		action_button.queue_redraw()


func _label(type: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
