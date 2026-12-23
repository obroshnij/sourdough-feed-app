class_name ValueLinkRow
extends LinkRow
## A LinkRow that shows its current value before the chevron (ux §26.5: "Reminder time  6:00 PM ›"). The value is
## ink_muted body text, already formatted by the owner (Keys.format_time()), and it never wraps.

var value_label: Label = null


func _ready() -> void:
	super()
	value_label = Label.new()
	value_label.name = "Value"
	value_label.theme_type_variation = &"HintLabel"
	value_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_box.add_child(value_label)
	_box.move_child(value_label, chevron.get_index())


## Shows `text` as the row's value, and reads it after the title.
func set_value(text: String) -> void:
	if value_label == null:
		return
	value_label.text = text
	accessibility_description = text


func value_text() -> String:
	return value_label.text if value_label != null else ""
