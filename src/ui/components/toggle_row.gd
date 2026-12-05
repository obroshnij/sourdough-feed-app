class_name ToggleRow
extends Button
## Toggle row (ux-design §17, settings): a row at least 52 tall with the label on the left and a 51 x 31
## switch on the right. On: accent track with a check in the knob. Off: outline track. The check makes "on"
## readable without color. Disabled (the warning alert when iOS said no, ux §21.5): the switch draws in the
## disabled color and the label dims, with the reason shown below it by the owner. `slide_to()` moves the knob
## over time (the alert row's 120 ms and 200 ms slides); a plain tap still flips at once.

const MIN_HEIGHT: float = 52.0
const SWITCH := Vector2(51, 31)
const KNOB: float = 25.0

## The knob's drawn position, 0 off to 1 on, while a slide runs; -1 follows button_pressed.
var _knob: float = -1.0
var _knob_tween: Tween = null

@export var text_key: StringName = &"":
	set(v):
		text_key = v
		_refresh_text()


func _init(key: StringName = &"") -> void:
	text_key = key


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"ToggleRow"
	toggle_mode = true
	custom_minimum_size = Vector2(0, MIN_HEIGHT)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_text()
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	pressed.connect(func() -> void: UiFeedback.send(self, &"toggle_on" if button_pressed else &"toggle_off"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()


func _refresh_text() -> void:
	if not is_node_ready():
		return
	text = tr(text_key) if text_key != &"" else ""
	accessibility_name = text


## Sets the state without a signal and slides the knob there over `secs` (0: at once).
func slide_to(on: bool, secs: float, trans: Tween.TransitionType = Tween.TRANS_QUAD,
		ease_type: Tween.EaseType = Tween.EASE_OUT) -> void:
	var from: float = knob_position()
	if on == button_pressed and _knob < 0.0:
		return
	set_pressed_no_signal(on)
	_run_slide(from, on, secs, trans, ease_type)


## A tap already flipped the state: draws the knob sliding to it from the other side over `secs`.
func slide_after_tap(secs: float) -> void:
	_run_slide(0.0 if button_pressed else 1.0, button_pressed, secs, Tween.TRANS_QUAD, Tween.EASE_OUT)


func _run_slide(from: float, on: bool, secs: float, trans: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	if _knob_tween != null and _knob_tween.is_valid():
		_knob_tween.kill()
	if secs <= 0.0 or UiMotion.reduce or not is_visible_in_tree():
		_knob = -1.0
		queue_redraw()
		return
	_knob = from
	_knob_tween = create_tween()
	_knob_tween.tween_method(_set_knob, from, 1.0 if on else 0.0, secs * UiMotion.time_scale) \
		.set_trans(trans).set_ease(ease_type)
	_knob_tween.tween_callback(func() -> void:
		_knob = -1.0
		queue_redraw())


## Where the knob is drawn: 0 off, 1 on.
func knob_position() -> float:
	if _knob >= 0.0:
		return _knob
	return 1.0 if button_pressed else 0.0


func is_sliding() -> bool:
	return _knob_tween != null and _knob_tween.is_running()


func _set_knob(v: float) -> void:
	_knob = v
	queue_redraw()


func _draw() -> void:
	var accent: Color = get_theme_color(&"accent", ThemeBuilder.PALETTE_TYPE)
	var outline: Color = get_theme_color(&"outline", ThemeBuilder.PALETTE_TYPE)
	var knob_c: Color = get_theme_color(&"on_accent", ThemeBuilder.PALETTE_TYPE)
	if disabled:
		accent = get_theme_color(&"disabled", ThemeBuilder.PALETTE_TYPE)
		outline = accent
	var k: float = knob_position()
	var shows_on: bool = k >= 0.5
	var r := Rect2(Vector2(size.x - 16.0 - SWITCH.x, (size.y - SWITCH.y) * 0.5), SWITCH)
	var track := StyleBoxFlat.new()
	track.set_corner_radius_all(int(SWITCH.y * 0.5))
	track.anti_aliasing = true
	track.corner_detail = 12
	if shows_on:
		track.bg_color = accent
	else:
		track.bg_color = get_theme_color(&"surface_alt", ThemeBuilder.PALETTE_TYPE)
		track.border_color = outline
		track.set_border_width_all(2)
	draw_style_box(track, r)
	var pad: float = (SWITCH.y - KNOB) * 0.5
	var x_off: float = r.position.x + pad + KNOB * 0.5
	var x_on: float = r.end.x - pad - KNOB * 0.5
	var center := Vector2(lerpf(x_off, x_on, k), r.get_center().y)
	draw_circle(center, KNOB * 0.5, knob_c if shows_on else outline)
	if button_pressed and k >= 0.999:
		var check: Texture2D = UiIcon.texture(&"ui_check")
		if check != null:
			var s: float = 16.0
			draw_texture_rect(check, Rect2(center - Vector2(s, s) * 0.5, Vector2(s, s)), false, accent)
