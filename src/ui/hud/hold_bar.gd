class_name HoldBar
extends HBoxContainer
## The hold bar (ux-design §23.4; architecture §15.6 and §15.8): while the jar is held it replaces the action
## bar's five buttons on the same 72 pt plate. Left to right: Turn (left), Farther, Put back, Closer, Turn
## (right). The turn and zoom buttons ask the view through Bus.jar_hold_nudge; Put back through
## Bus.jar_hold_requested(false). UiRoot does the sending, from this row's two signals.
## Farther and Closer dim at their limits from Bus.jar_hold_zoom_changed (D-099): the disabled style plus a
## light tick on tap, never color alone. The row itself takes no touches; the plate around it STOPs them, so
## a press on the bar never reaches the jar (ux §23.2, "STOP controls").

## A turn or zoom button: &"turn_left", &"turn_right", &"zoom_in" or &"zoom_out".
signal nudge_requested(action: StringName)
signal put_back_requested()

## ux §23.4: the slot widths on the SE's 335 pt plate. They are stretch ratios, so a wider phone keeps the
## proportions and the center slot stays the widest.
const SIDE_SLOT: float = 63.0
const CENTER_SLOT: float = 83.0

## What the view last said (Bus.jar_hold_zoom_changed). A lift starts at 1x: Closer works, Farther doesn't.
var can_zoom_in: bool = true
var can_zoom_out: bool = false
## False while the jar is being set down: the buttons tick nothing and send nothing then.
var active: bool = true

var _buttons: Dictionary[StringName, HoldBarButton] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 0)
	for id: StringName in HoldBarButton.ACTIONS:
		var b := HoldBarButton.new(id)
		b.size_flags_stretch_ratio = CENTER_SLOT if id == &"put_back" else SIDE_SLOT
		b.activated.connect(_on_activated)
		add_child(b)
		_buttons[id] = b
	_apply_limits()


## The button that sends `action`: &"turn_left", &"zoom_out", &"put_back", &"zoom_in" or &"turn_right".
func button(action: StringName) -> HoldBarButton:
	return _buttons.get(action, null)


## The five buttons, left to right.
func buttons() -> Array[HoldBarButton]:
	var out: Array[HoldBarButton] = []
	for id: StringName in HoldBarButton.ACTIONS:
		out.append(_buttons[id])
	return out


## Bus.jar_hold_zoom_changed: Closer dims when the view can't zoom in, Farther when it can't zoom out.
func set_zoom_limits(zoom_in_ok: bool, zoom_out_ok: bool) -> void:
	can_zoom_in = zoom_in_ok
	can_zoom_out = zoom_out_ok
	_apply_limits()


## A new lift starts at 1x (ux §23.4: Farther dims at 1x) until the view says otherwise.
func reset_zoom() -> void:
	set_zoom_limits(true, false)


func _apply_limits() -> void:
	if _buttons.is_empty():
		return
	_buttons[&"zoom_in"].at_limit = not can_zoom_in
	_buttons[&"zoom_out"].at_limit = not can_zoom_out


func _on_activated(action: StringName) -> void:
	if not active:
		return
	if action == &"put_back":
		put_back_requested.emit()
	else:
		nudge_requested.emit(action)
