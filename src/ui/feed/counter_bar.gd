class_name CounterBar
extends PanelContainer
## The counter bar (ux-design §25.6): the action bar's plate and place, four hold buttons. Each runs the same draft
## op as its gesture through HandFeedFlow.press() and release(): a hold pours (10 g/s, then 30 g/s) or stirs (one
## circle per 0.75 s); a tap moves 1 g, one circle, or for Flour opens the tray. The Flour button shows the
## current bag's icon. While "Do it for me" runs the bar shows the disabled style and a tap does nothing.

## A tap on Flour: the controls open the flour tray.
signal flour_tapped()

const IDS: Array[StringName] = [&"pour_out", &"flour", &"water", &"stir"]

var flow: HandFeedFlow = null
var _buttons: Dictionary[StringName, CounterBarButton] = {}


func _ready() -> void:
	name = "Bar"
	theme_type_variation = &"BarPlate"
	var row := HBoxContainer.new()
	row.name = "Slots"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 0)
	add_child(row)
	for id: StringName in IDS:
		var b := CounterBarButton.new(id)
		b.button_down.connect(_on_down.bind(id))
		b.button_up.connect(_on_up.bind(id))
		row.add_child(b)
		_buttons[id] = b
	refresh()


func button(id: StringName) -> CounterBarButton:
	return _buttons.get(id, null)


func buttons() -> Array[CounterBarButton]:
	var out: Array[CounterBarButton] = []
	for id: StringName in IDS:
		out.append(_buttons[id])
	return out


## The disabled look while "Do it for me" runs or the lid is going on; the current bag's icon on Flour.
func refresh() -> void:
	if not is_node_ready():
		return
	var busy: bool = flow != null and (flow.is_assisting() or flow.is_closing())
	for id: StringName in IDS:
		_buttons[id].dimmed = busy
	if flow != null and flow.draft != null:
		_buttons[&"flour"].bag = flow.draft.bag


func _on_down(id: StringName) -> void:
	if flow == null or _buttons[id].dimmed:
		return
	flow.press(id)


func _on_up(id: StringName) -> void:
	if flow == null:
		return
	if flow.release(id) and id == &"flour":
		flour_tapped.emit()
