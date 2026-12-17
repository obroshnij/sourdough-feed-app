class_name HandStepDots
extends Control
## The step panel's progress dots (ux-design §24.3): one per step this feed shows. Done is a filled dot, the
## current step a dot inside a ring, a step to come a hollow circle: three shapes, never color alone.

const ROW_H: float = 16.0
const DOT_R: float = 4.5
const RING_R: float = 7.0
const GAP: float = 10.0
const STROKE: float = 1.5

var steps: Array[StringName] = []
var current: StringName = &""


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, ROW_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func set_steps(shown: Array[StringName], now: StringName) -> void:
	if shown == steps and now == current:
		return
	steps = shown.duplicate()
	current = now
	queue_redraw()


func current_index() -> int:
	return maxi(steps.find(current), 0)


## &"done", &"current" or &"to_come" for the step at `i` (tests read the shapes).
func shape_at(i: int) -> StringName:
	var at: int = steps.find(current)
	if i < at:
		return &"done"
	return &"current" if i == at else &"to_come"


func _draw() -> void:
	var n: int = steps.size()
	if n == 0:
		return
	var ink: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var muted: Color = get_theme_color(&"outline", ThemeBuilder.PALETTE_TYPE)
	var pitch: float = RING_R * 2.0 + GAP
	var x0: float = (size.x - pitch * float(n - 1)) * 0.5
	var y: float = size.y * 0.5
	for i: int in n:
		var c := Vector2(x0 + pitch * float(i), y)
		match shape_at(i):
			&"done":
				draw_circle(c, DOT_R, ink)
			&"current":
				draw_circle(c, DOT_R - 1.0, ink)
				draw_arc(c, RING_R, 0.0, TAU, 32, ink, STROKE * 1.4, true)
			_:
				draw_arc(c, DOT_R, 0.0, TAU, 24, muted, STROKE, true)
