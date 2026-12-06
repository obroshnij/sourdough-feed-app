class_name HoldBarButton
extends ActionBarButton
## A hold bar button (ux-design §23.4): an ActionBarButton with the hold bar's labels, icons and actions, so it
## keeps the bar's 72 pt slot layout, its press scale and its 500 ms long-press label popup.
## `action_id` is the action it sends: &"turn_left", &"zoom_out", &"put_back", &"zoom_in" or &"turn_right".
## At a zoom limit (Farther at 1x, Closer at the top) it dims to the disabled style and a tap sends a light
## tick instead of the action, so the limit is never shown by color alone (ux §23.4, §17 Stepper).
## Art's `hold_*` icons: mirrored turntable arrows (the only thing that tells the two Turn buttons apart), a
## magnifier with − and +, and an arrow down onto a line (keep its label: it looks like a download arrow).

## A tap at a zoom limit: no action, a light tick only.
signal limit_pressed(action_id: StringName)

const ACTIONS: Array[StringName] = [&"turn_left", &"zoom_out", &"put_back", &"zoom_in", &"turn_right"]
## ux §24.11: "Turn" sits under both turn buttons; the mirrored arrows and the accessibility names tell them apart.
const LABEL_KEYS: Dictionary[StringName, StringName] = {
	&"turn_left": &"HOLD_BAR_TURN", &"zoom_out": &"HOLD_BAR_FARTHER", &"put_back": &"HOLD_BAR_PUT_BACK",
	&"zoom_in": &"HOLD_BAR_CLOSER", &"turn_right": &"HOLD_BAR_TURN",
}
const A11Y_KEYS: Dictionary[StringName, StringName] = {
	&"turn_left": &"HOLD_A11Y_TURN_LEFT", &"zoom_out": &"HOLD_A11Y_FARTHER", &"put_back": &"HOLD_A11Y_PUT_BACK",
	&"zoom_in": &"HOLD_A11Y_CLOSER", &"turn_right": &"HOLD_A11Y_TURN_RIGHT",
}
const ICONS: Dictionary[StringName, StringName] = {
	&"turn_left": &"hold_turn_left", &"zoom_out": &"hold_farther", &"put_back": &"hold_put_back",
	&"zoom_in": &"hold_closer", &"turn_right": &"hold_turn_right",
}
## The side slots are 63 pt on the SE (ux §23.4), under ActionBarButton's 64: the touch target floor is 44.
const HOLD_MIN_SIZE := Vector2(44, 64)

## Dimmed at a zoom limit; a tap ticks and does nothing else.
var at_limit: bool = false:
	set(v):
		if at_limit == v:
			return
		at_limit = v
		theme_type_variation = &"ActionBarButtonLocked" if v else &"ActionBarButton"
		queue_redraw()


func _init(id: StringName = &"turn_left") -> void:
	action_id = id


func _ready() -> void:
	super._ready()
	name = String(action_id).to_pascal_case()
	custom_minimum_size = HOLD_MIN_SIZE


func label_key() -> StringName:
	return LABEL_KEYS.get(action_id, &"")


func a11y_key() -> StringName:
	return A11Y_KEYS.get(action_id, &"")


## The icon the button draws (art's, by ICONS).
func icon_texture() -> Texture2D:
	return _icon


func _refresh_icon() -> void:
	if is_node_ready():
		_icon = UiIcon.texture(ICONS.get(action_id, &""))
		queue_redraw()


func _on_pressed() -> void:
	if _long_pressed:
		_long_pressed = false
		return
	if at_limit:
		UiFeedback.send(self, &"tick")
		limit_pressed.emit(action_id)
		return
	UiFeedback.send(self, &"tap")
	activated.emit(action_id)
