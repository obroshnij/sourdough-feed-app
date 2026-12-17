class_name HandScaleBar
extends Control
## The step panel's scale bar (ux-design §24.3): an 8 pt track, full width, filled to the reading. A gram step's
## target is a 2 x 16 pt notch with a triangle marker above it; on target the marker becomes a check shape.
## Past the target the fill just goes on: no red, no word, no grade (mechanics §15.3). Track, fill and marks
## keep at least 3:1 against the surface.

const TRACK_H: float = 8.0
const NOTCH := Vector2(2.0, 16.0)
const MARKER_H: float = 8.0
const MARKER_W: float = 10.0
const BAR_H: float = MARKER_H + 2.0 + NOTCH.y

## Whole grams shown, the target (-1 for none) and the bar's full scale.
var reading_g: int = 0
var target_g: int = -1
var full_g: float = 1.0


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, BAR_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_reading(g: int, target: int, full: float) -> void:
	reading_g = g
	target_g = target
	full_g = maxf(full, 1.0)
	queue_redraw()


## The marker's shape: &"check" on target, &"triangle" before or past it, &"" with no target.
func marker_shape() -> StringName:
	if target_g < 0:
		return &""
	return &"check" if reading_g == target_g else &"triangle"


func fill_fraction() -> float:
	return clampf(float(reading_g) / full_g, 0.0, 1.0)


func _draw() -> void:
	var ink: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var track: Color = get_theme_color(&"outline", ThemeBuilder.PALETTE_TYPE)
	var fill: Color = get_theme_color(&"accent", ThemeBuilder.PALETTE_TYPE)
	var notch_top: float = MARKER_H + 2.0
	var track_y: float = notch_top + (NOTCH.y - TRACK_H) * 0.5
	var r: float = TRACK_H * 0.5
	_round_rect(Rect2(0.0, track_y, size.x, TRACK_H), track, r)
	var w: float = size.x * fill_fraction()
	if w > 0.0:
		_round_rect(Rect2(0.0, track_y, maxf(w, TRACK_H), TRACK_H), fill, r)
	if target_g < 0:
		return
	var x: float = clampf(size.x * clampf(float(target_g) / full_g, 0.0, 1.0), NOTCH.x, size.x - NOTCH.x)
	draw_rect(Rect2(x - NOTCH.x * 0.5, notch_top, NOTCH.x, NOTCH.y), ink)
	if marker_shape() == &"check":
		var pts := PackedVector2Array([Vector2(x - 5.0, 3.5), Vector2(x - 1.5, 7.0), Vector2(x + 5.5, -0.5)])
		draw_polyline(pts, ink, 2.0, true)
	else:
		var tri := PackedVector2Array([Vector2(x - MARKER_W * 0.5, 0.0), Vector2(x + MARKER_W * 0.5, 0.0),
			Vector2(x, MARKER_H)])
		draw_colored_polygon(tri, ink)


func _round_rect(rect: Rect2, color: Color, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	draw_style_box(box, rect)
