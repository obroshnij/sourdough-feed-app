class_name UiFeedback
extends RefCounted
## Bus.feedback(moment) from the UI (ux-design §15, D-059). T2 plays the moment's sound and Session plays its
## pulse through Haptics when Vibration is on, so a control only names the moment. Moments used here: &"tap"
## (buttons, the pill), &"tick" (chips, tiles, steppers, volume steps), &"toggle_on", &"toggle_off", &"mix",
## &"discard", &"name", &"status" (each status change in the B6 demo) and &"preview" (the volume release).

## Every moment the UI sends, for tests.
const MOMENTS: Array[StringName] = [
	&"tap", &"tick", &"toggle_on", &"toggle_off", &"mix", &"discard", &"name", &"status", &"preview",
]


static func send(from: Node, moment: StringName) -> void:
	if from == null or moment == &"" or not from.is_inside_tree():
		return
	var bus: Node = from.get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(&"feedback"):
		bus.emit_signal(&"feedback", moment)
