class_name FlourTray
extends PanelContainer
## The flour tray (ux-design §25.6, D-116): a card over the pill row with one chip per bag, 2 by 2. Hold a chip:
## that flour pours and becomes current. Tap a chip: it becomes current and the tray closes. The current chip
## shows a check and the accent fill, so it's never color alone. The tray closes on any touch outside it (the
## controls' job) and when a pour from it ends.

## The tray wants to close (a tap on a chip, or a pour from it ended).
signal close_requested()

const HEIGHT: float = 136.0
const CHIP_H: float = 56.0

var flow: HandFeedFlow = null
var _chips: Dictionary[StringName, Button] = {}
var _grid: GridContainer = null


func _ready() -> void:
	name = "Tray"
	theme_type_variation = &"HudPlate"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_grid = GridContainer.new()
	_grid.name = "Chips"
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	add_child(_grid)


func chip(flour_id: StringName) -> Button:
	return _chips.get(flour_id, null)


func is_open() -> bool:
	return visible


func open() -> void:
	_build()
	refresh()
	visible = true


func close() -> void:
	visible = false


## The chips follow the counter's bags (all four, D-116) and the current bag.
func refresh() -> void:
	if flow == null or flow.draft == null:
		return
	for id: StringName in _chips:
		var c: Button = _chips[id]
		var current: bool = id == flow.draft.bag
		c.set_pressed_no_signal(current)
		c.icon = UiIcon.texture(&"ui_check") if current else UiIcon.optional(StringName("bag_%s" % id))
		c.text = tr(CounterText.flour_key(id))
		c.accessibility_name = c.text


func _build() -> void:
	if flow == null or flow.draft == null:
		return
	var bags: Array[StringName] = flow.draft.bags
	if _chips.keys() == bags:
		return
	for c: Node in _grid.get_children():
		c.queue_free()
	_chips.clear()
	for id: StringName in bags:
		var c := Button.new()
		c.name = String(id).to_pascal_case()
		c.theme_type_variation = &"ChipButton"
		c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		c.toggle_mode = true
		c.custom_minimum_size = Vector2(Chip.MIN_WIDTH, CHIP_H)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.button_down.connect(_on_down.bind(id))
		c.button_up.connect(_on_up.bind(id))
		_grid.add_child(c)
		_chips[id] = c


func _on_down(id: StringName) -> void:
	if flow == null or flow.draft == null:
		return
	UiMotion.press(_chips[id], true)
	flow.pick_bag(id)
	flow.press(JarDraft.OP_POUR_FLOUR)
	refresh()


func _on_up(id: StringName) -> void:
	if flow == null:
		return
	UiMotion.press(_chips[id], false)
	flow.release(JarDraft.OP_POUR_FLOUR)
	refresh()
	close_requested.emit()
