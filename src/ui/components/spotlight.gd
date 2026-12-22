class_name Spotlight
extends Control
## The onboarding spotlight ring (ux-design §14.4, §15, §17): a 3 pt surface ring with a 1 pt ink outer
## stroke around the target, so it holds 3:1 on light and dark scenes. It scales from 1.15x to 1.0x over
## 300 ms, then breathes between 100% and 60% opacity every 1.6 s. Reduce motion: a static ring.
## Never takes a touch.

const GROW: float = 6.0
const RING: float = 3.0
const RADIUS: int = 16
const IN_S: float = 0.3
const PULSE_S: float = 1.6

var target: Control = null
var _t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func point_at(c: Control) -> void:
	target = c
	_t = 0.0
	visible = c != null
	set_process(c != null)
	queue_redraw()


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		point_at(null)
		return
	_t += delta / maxf(UiMotion.time_scale, 0.001)
	queue_redraw()


func _draw() -> void:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	var r: Rect2 = target.get_global_rect()
	r.position -= get_global_rect().position
	r = r.grow(GROW)
	var alpha: float = 1.0
	if not UiMotion.reduce:
		if _t < IN_S:
			var k: float = 1.0 + 0.15 * (1.0 - _t / IN_S)
			r = Rect2(r.get_center() - r.size * k * 0.5, r.size * k)
		else:
			alpha = 0.8 + 0.2 * cos((_t - IN_S) / PULSE_S * TAU)
	var surface: Color = get_theme_color(&"surface", ThemeBuilder.PALETTE_TYPE)
	var ink: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var outer := StyleBoxFlat.new()
	outer.draw_center = false
	outer.set_corner_radius_all(RADIUS + 4)
	outer.set_border_width_all(int(RING) + 1)
	outer.border_color = UiPalette.faded(ink, alpha)
	draw_style_box(outer, r.grow(1.0))
	var inner := StyleBoxFlat.new()
	inner.draw_center = false
	inner.set_corner_radius_all(RADIUS)
	inner.set_border_width_all(int(RING))
	inner.border_color = UiPalette.faded(surface, alpha)
	draw_style_box(inner, r)
