class_name LinkRow
extends Button
## LinkRow (ux-design §21.1, §17): a full-width row that opens a page, the journal trait row's pattern as one
## button. A title (17 semibold, ink), an optional sub line (16, ink_muted, wraps, never ellipsized) and a
## 24 pt `ui_chevron_right` in ink_muted at the right. At least 52 tall, or 64 with a sub line. Pressed: a
## surface_alt fill that fades in over 80 ms and out over 120 ms. Focused: the theme's 2 pt ink ring.
## A row that opens nothing (`opens` false, the Sounds credit) has no chevron and takes no touches or focus.
## Text comes from tr() keys, or verbatim from the engine for Godot's parts (`set_plain_title`).

const MIN_H: float = 52.0
const MIN_H_SUB: float = 64.0
const CHEVRON: float = 24.0
const RADIUS: int = 12

@export var title_key: StringName = &"":
	set(v):
		title_key = v
		_refresh_text()
@export var sub_key: StringName = &"":
	set(v):
		sub_key = v
		_refresh_text()
var opens: bool = true

var title_label: Label = null
var sub_label: Label = null
var chevron: TextureRect = null
var _box: HBoxContainer = null
var _plain_title: String = ""
var _press: float = 0.0
var _press_tween: Tween = null


func _init(title: StringName = &"", sub: StringName = &"", opens_page: bool = true) -> void:
	title_key = title
	sub_key = sub
	opens = opens_page


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"LinkRow"
	text = ""
	clip_text = false
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_ALL if opens else Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP if opens else Control.MOUSE_FILTER_IGNORE
	_box = HBoxContainer.new()
	_box.name = "Row"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override(&"separation", 8)
	add_child(_box)
	var col := VBoxContainer.new()
	col.name = "Text"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override(&"separation", 2)
	_box.add_child(col)
	title_label = _label(&"LinkTitleLabel")
	title_label.name = "Title"
	col.add_child(title_label)
	sub_label = _label(&"HintLabel")
	sub_label.name = "Sub"
	col.add_child(sub_label)
	chevron = TextureRect.new()
	chevron.name = "Chevron"
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chevron.texture = UiIcon.texture(&"ui_chevron_right")
	chevron.custom_minimum_size = Vector2(CHEVRON, CHEVRON)
	chevron.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chevron.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chevron.visible = opens
	_box.add_child(chevron)
	_box.minimum_size_changed.connect(_refit)
	resized.connect(_layout_box)
	button_down.connect(_fade_press.bind(true))
	button_up.connect(_fade_press.bind(false))
	pressed.connect(func() -> void: UiFeedback.send(self, &"tap"))
	_refresh_text()
	_apply_colors()
	_layout_box()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()
	elif what == NOTIFICATION_THEME_CHANGED and chevron != null:
		_apply_colors()
		_layout_box()


## A title shown verbatim (a Godot part's name from Engine.get_copyright_info(), not a catalog key).
func set_plain_title(t: String) -> void:
	_plain_title = t
	title_key = &""
	_refresh_text()


func title_text() -> String:
	return title_label.text if title_label != null else ""


func _label(type: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _refresh_text() -> void:
	# Theme and translation changes arrive while _ready() is still building the children.
	if title_label == null or sub_label == null:
		return
	title_label.text = tr(title_key) if title_key != &"" else _plain_title
	sub_label.text = tr(sub_key) if sub_key != &"" else ""
	sub_label.visible = sub_key != &""
	accessibility_name = title_label.text
	accessibility_description = sub_label.text
	_refit()


func _apply_colors() -> void:
	if chevron == null:
		return
	chevron.modulate = get_theme_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)


func _margins() -> Rect2:
	var box: StyleBox = get_theme_stylebox(&"normal")
	if box == null:
		return Rect2()
	return Rect2(box.get_margin(SIDE_LEFT), box.get_margin(SIDE_TOP), box.get_margin(SIDE_RIGHT),
		box.get_margin(SIDE_BOTTOM))


func _layout_box() -> void:
	if _box == null:
		return
	var m: Rect2 = _margins()
	_box.position = m.position
	_box.size = Vector2(maxf(size.x - m.position.x - m.size.x, 0.0), maxf(size.y - m.position.y - m.size.y, 0.0))
	_refit()


## Button's own minimum size ignores children, so the row's height follows its wrapped text through
## custom_minimum_size.
func _refit() -> void:
	if _box == null:
		return
	var m: Rect2 = _margins()
	var floor_h: float = MIN_H_SUB if sub_label.visible else MIN_H
	var h: float = ceilf(maxf(floor_h, _box.get_combined_minimum_size().y + m.position.y + m.size.y))
	if absf(custom_minimum_size.y - h) > 0.5:
		custom_minimum_size = Vector2(0.0, h)


func _fade_press(down: bool) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	_press_tween = create_tween()
	_press_tween.tween_method(_set_press, _press, 1.0 if down else 0.0, UiMotion.PRESS_IN if down else UiMotion.PRESS_OUT)


func _set_press(v: float) -> void:
	_press = v
	queue_redraw()


func is_animating() -> bool:
	return _press_tween != null and _press_tween.is_running()


func _draw() -> void:
	if _press <= 0.0:
		return
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiPalette.faded(get_theme_color(&"surface_alt", ThemeBuilder.PALETTE_TYPE), _press)
	fill.set_corner_radius_all(RADIUS)
	fill.corner_detail = 8
	fill.anti_aliasing = true
	draw_style_box(fill, Rect2(Vector2.ZERO, size))
