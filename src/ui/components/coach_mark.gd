class_name CoachMark
extends PanelContainer
## CoachMark (ux-design §14.4 and §17): an ink plate, at most 280 wide, padding 16, radius 16, with surface
## text 16 and a "Skip tour" TextButton at the bottom right (surface label, 13.85:1 on ink). A 12 pt pointer
## points at the target when the mark sits on the main screen; none when it sits above a sheet.
## In 220 ms (fade + 8 pt rise), out 160 ms; reduce motion fades only. A tap on a dimmed control shakes it
## (6 pt, 200 ms); reduce motion: no shake.

signal skip_pressed()
## A tap on the mark itself (a read coach advances on it).
signal tapped()

const MAX_W: float = 280.0
const POINTER: float = 12.0
const IN_S: float = 0.22
const OUT_S: float = 0.16
const SHAKE_PT: float = 6.0
const SHAKE_S: float = 0.2

var label: Label = null
var skip_button: SdButton = null
## Local x of the pointer's tip, and +1 (below the mark, pointing down), -1 (above) or 0 (none).
var pointer_x: float = 0.0
var pointer_dir: int = 0
var _shown: bool = false
var _tween: Tween = null


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"ToastPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var box := VBoxContainer.new()
	box.name = "Rows"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 4)
	add_child(box)
	label = Label.new()
	label.name = "Text"
	label.theme_type_variation = &"ToastLabel"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	skip_button = SdButton.new(&"ONBOARD_SKIP_TOUR_BTN", SdButton.Variant.TEXT)
	skip_button.name = "SkipTour"
	skip_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip_button.pressed.connect(func() -> void: skip_pressed.emit())
	box.add_child(skip_button)
	_recolor()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and skip_button != null:
		_recolor()


## The skip label is surface on the ink plate (ux §17), not the TextButton's usual ink_muted.
func _recolor() -> void:
	var surface: Color = get_theme_color(&"surface", ThemeBuilder.PALETTE_TYPE)
	for slot: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color",
			&"font_hover_pressed_color"]:
		skip_button.add_theme_color_override(slot, surface)
	var down := StyleBoxFlat.new()
	down.bg_color = UiPalette.faded(surface, 0.15)
	down.set_corner_radius_all(12)
	skip_button.add_theme_stylebox_override(&"pressed", down)
	skip_button.add_theme_stylebox_override(&"hover_pressed", down)


func is_shown() -> bool:
	return _shown


func is_animating() -> bool:
	return _tween != null and _tween.is_running()


func present(text: String, with_skip: bool) -> void:
	label.text = text
	skip_button.visible = with_skip
	queue_redraw()
	if _shown:
		return
	_shown = true
	visible = true
	_animate(true)


func dismiss() -> void:
	if not _shown:
		return
	_shown = false
	_animate(false)


func shake() -> void:
	if not _shown or UiMotion.reduce:
		return
	var x0: float = position.x
	var tw: Tween = create_tween()
	var step: float = SHAKE_S * UiMotion.time_scale / 4.0
	for dx: float in [SHAKE_PT, -SHAKE_PT, SHAKE_PT * 0.5, 0.0]:
		tw.tween_property(self, "position:x", x0 + dx, step)


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		tapped.emit()
		accept_event()


func _animate(entering: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	var secs: float = (IN_S if entering else OUT_S) * UiMotion.time_scale
	if entering:
		modulate.a = 0.0
		_tween.tween_property(self, "modulate:a", 1.0, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(self, "modulate:a", 0.0, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_tween.tween_callback(func() -> void:
			if not _shown:
				visible = false)


func _draw() -> void:
	if pointer_dir == 0:
		return
	var c: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var x: float = clampf(pointer_x, 20.0, size.x - 20.0)
	var y: float = size.y if pointer_dir > 0 else 0.0
	var tip: float = y + POINTER * float(pointer_dir)
	draw_colored_polygon(PackedVector2Array([Vector2(x - POINTER, y), Vector2(x + POINTER, y), Vector2(x, tip)]), c)
