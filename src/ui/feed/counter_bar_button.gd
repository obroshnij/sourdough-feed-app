class_name CounterBarButton
extends ActionBarButton
## A counter bar button (ux-design §25.6): an ActionBarButton's slot, icon and label, but a press is a hold, so
## the 500 ms label popup and the tap feedback are off (the flow sends feed_hold, feed_tick and stir_circle).
## `action_id` is the button id: &"pour_out", &"flour", &"water" or &"stir". Flour draws the current bag's icon.
## Art's icons (counter_*, bag_*) load through UiIcon.optional(): without one the label shows alone.

const LABEL_KEYS: Dictionary[StringName, StringName] = {
	&"pour_out": &"COUNTER_BTN_POUR_OUT", &"flour": &"COUNTER_BTN_FLOUR", &"water": &"COUNTER_BTN_WATER",
	&"stir": &"COUNTER_BTN_STIR",
}
const ICONS: Dictionary[StringName, StringName] = {
	&"pour_out": &"counter_pour_out", &"water": &"counter_water", &"stir": &"counter_stir",
}
## About 84 pt each on the SE (ux §25.6); the floor is the action bar's.
const COUNTER_MIN_SIZE := Vector2(64, 64)

## The disabled style while "Do it for me" runs: a press does nothing.
var dimmed: bool = false:
	set(v):
		if dimmed == v:
			return
		dimmed = v
		theme_type_variation = &"ActionBarButtonLocked" if v else &"ActionBarButton"
		queue_redraw()
## Flour only: the current bag, whose icon it draws.
var bag: StringName = &"white_bread":
	set(v):
		if bag == v:
			return
		bag = v
		_refresh_icon()


func _init(id: StringName = &"pour_out") -> void:
	action_id = id


func _ready() -> void:
	super._ready()
	name = String(action_id).to_pascal_case()
	custom_minimum_size = COUNTER_MIN_SIZE


func label_key() -> StringName:
	return LABEL_KEYS.get(action_id, &"")


## The label is the accessible name too (no new accessibility work, D-109).
func a11y_key() -> StringName:
	return label_key()


func icon_texture() -> Texture2D:
	return _icon


func icon_id() -> StringName:
	if action_id == &"flour":
		return StringName("bag_%s" % bag)
	return ICONS.get(action_id, &"")


func _refresh_icon() -> void:
	if is_node_ready():
		_icon = UiIcon.optional(icon_id())
		queue_redraw()


## A hold pours: no label popup.
func _on_hold() -> void:
	pass


## The flow sends this button's haptics.
func _on_pressed() -> void:
	pass
