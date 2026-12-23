class_name PropTag
extends PanelContainer
## A small tag above a prop (ux-design §25.7): the pour tag ("Rye +23 g", "Water +40 g", "−40 g", "Hooch") and the
## tooltip a 3D tap shows (ux §25.5). Toast style, body text with tabular figures, at most MAX_W wide. It fades in
## over 120 ms, and after hide_later() stays, then fades out over 200 ms. It never takes a touch.

const MAX_W: float = 280.0
const IN_S: float = 0.12
const OUT_S: float = 0.2
## Above the prop's screen rect.
const GAP: float = 8.0

var label: Label = null
var _tween: Tween = null
var _hide_at_ms: int = -1
var _tnum_font: FontVariation = null


func _ready() -> void:
	theme_type_variation = &"ToastPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	visible = false
	modulate.a = 0.0
	label = Label.new()
	label.name = "Text"
	label.theme_type_variation = &"ToastLabel"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tnum_font = UiFonts.figtree(UiFonts.WEIGHT_REGULAR)
	_tnum_font.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	label.add_theme_font_override(&"font", _tnum_font)
	add_child(label)


## Shows `text` centered over `prop` (a screen rect; an empty rect uses `fallback`), kept inside `bounds`. It cancels
## a pending hide_later(): a new pour or tap starts the tag's stay again.
func show_text(text: String, prop: Rect2, bounds: Rect2, fallback: Vector2) -> void:
	label.text = text
	_hide_at_ms = -1
	_place(prop, bounds, fallback)
	if not visible or modulate.a < 1.0:
		_fade(1.0, IN_S)
	visible = true


## Keeps the shown tag over `prop` as the prop moves, with its text, fade and pending hide untouched. An empty rect
## keeps it where it is. The counter calls this every frame; show_text() there would cancel hide_later(), and the tag
## would never leave (found with QA-P8-14).
func follow(prop: Rect2, bounds: Rect2) -> void:
	_place(prop, bounds, global_position + Vector2(size.x * 0.5, size.y))


func _place(prop: Rect2, bounds: Rect2, fallback: Vector2) -> void:
	reset_size()
	var w: float = minf(get_combined_minimum_size().x, MAX_W)
	size = Vector2(w, get_combined_minimum_size().y)
	var anchor: Vector2 = fallback
	if prop.has_area():
		anchor = Vector2(prop.get_center().x, prop.position.y - GAP)
	var pos := Vector2(anchor.x - size.x * 0.5, anchor.y - size.y)
	if bounds.has_area():
		pos.x = clampf(pos.x, bounds.position.x, maxf(bounds.end.x - size.x, bounds.position.x))
		pos.y = clampf(pos.y, bounds.position.y, maxf(bounds.end.y - size.y, bounds.position.y))
	global_position = pos


## Fades out after `stay_s` (0: now).
func hide_later(stay_s: float) -> void:
	if not visible:
		return
	_hide_at_ms = Time.get_ticks_msec() + int(stay_s * UiMotion.time_scale * 1000.0)


func hide_now() -> void:
	_hide_at_ms = -1
	if _tween != null:
		_tween.kill()
	modulate.a = 0.0
	visible = false


func _process(_delta: float) -> void:
	if _hide_at_ms >= 0 and Time.get_ticks_msec() >= _hide_at_ms:
		_hide_at_ms = -1
		_fade(0.0, OUT_S)


func _fade(to: float, secs: float) -> void:
	if _tween != null:
		_tween.kill()
	visible = true
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", to, secs * UiMotion.time_scale)
	if to <= 0.0:
		_tween.tween_callback(func() -> void: visible = false)
