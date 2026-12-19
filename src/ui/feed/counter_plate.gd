class_name CounterPlate
extends PanelContainer
## The live plate (ux-design §25.7): the HUD plate's style at safe top + 8, full width less the gutters, with ✕
## at the top right. It never hides during the feed.
## - Line 1: the ratio "1 : 2 : 2" (button size, SemiBold, tabular figures) then " · 100% water" (body), or
##   "Just starter" before anything is added. No water part while there's no flour.
## - Line 2: a blend's shares, largest first, only with 2 or more flours (up to 2 lines).
## - The note slot: CounterNotes' one note (up to 3 lines). While a usual-range word shows it is a button: a tap
##   swaps it for its _TAP line (game-copy §7.4). The tap is UI: it never shows or hides the controls.
## Numbers only as an indication: no color, no icon, no sound.

## ✕ was pressed (UiRoot cancels the feed).
signal close_pressed()

## The note slot's hit area is at least this tall while it explains a word (ux §25.7).
const NOTE_TAP_MIN_H: float = 44.0
const JOIN: String = " · "

## The note slot's first key (&"" when empty) and all of them (two words show joined).
var note_key: StringName = &""
var note_keys: Array[StringName] = []
var flow: HandFeedFlow = null

var ratio_label: Label = null
var rest_label: Label = null
var share_label: Label = null
var note_label: Label = null
var close_button: IconButton = null
var _tnum_font: FontVariation = null
var _note_tap_from: Vector2 = Vector2(-1.0, -1.0)


func _ready() -> void:
	name = "Plate"
	theme_type_variation = &"HudPlate"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var row := HBoxContainer.new()
	row.name = "Line1"
	row.add_theme_constant_override(&"separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	ratio_label = _label(&"LinkTitleLabel", "Ratio")
	ratio_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ratio_label)
	rest_label = _label(&"BodyLabel", "Rest")
	rest_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rest_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest_label.clip_text = true
	row.add_child(rest_label)
	close_button = IconButton.new(&"ui_close", &"HAND_A11Y_CLOSE")
	close_button.name = "Close"
	close_button.pressed.connect(func() -> void: close_pressed.emit())
	row.add_child(close_button)
	share_label = _label(&"HintLabel", "Shares")
	share_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	share_label.max_lines_visible = 2
	box.add_child(share_label)
	note_label = _label(&"HintLabel", "Note")
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_label.max_lines_visible = 3
	note_label.mouse_filter = Control.MOUSE_FILTER_STOP
	note_label.gui_input.connect(_on_note_input)
	box.add_child(note_label)
	_apply_tnum()
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()
	elif what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_apply_tnum()


func _process(_delta: float) -> void:
	# The note slot changes with time (the settle, a limit's 3 s, the hint after 3 s), not only with the draft.
	if visible and flow != null and flow.is_active():
		var keys: Array[StringName] = flow.notes.keys
		if keys != note_keys:
			refresh()


## The visible lines exactly as drawn (QA): line 1, the shares line with 2+ flours, the note when it shows.
func line_texts() -> PackedStringArray:
	var out := PackedStringArray([ratio_label.text + rest_label.text])
	if share_label.visible:
		out.append(share_label.text)
	if note_label.visible:
		out.append(note_label.text)
	return out


## True while the note slot explains a word on tap.
func note_tappable() -> bool:
	return note_label.visible and flow != null and flow.notes.is_tappable()


func refresh() -> void:
	if not is_node_ready():
		return
	var d: JarDraft = flow.draft if flow != null else null
	_fill_line1(d)
	_fill_shares(d)
	_fill_note()


func _fill_line1(d: JarDraft) -> void:
	if d == null or d.flour_total_g() + d.water_g <= 0.0:
		ratio_label.text = ""
		rest_label.text = tr(&"COUNTER_LINE_START")
		return
	ratio_label.text = CounterText.ratio(d.ratio_parts())
	if d.flour_total_g() > 0.0:
		rest_label.text = JOIN + Keys.format(&"COUNTER_LINE_WATER", {"pct": CounterText.pct(d.hydration_pct())})
	else:
		rest_label.text = ""


func _fill_shares(d: JarDraft) -> void:
	# The journal's own split (FeedAction.share_pcts: [pct, flour_id] rows, largest first, summing to 100), so the
	# plate and the feed's journal line never differ.
	var pcts: Array[Array] = []
	if d != null:
		pcts = FeedAction.share_pcts(d.flours_g)
	share_label.visible = pcts.size() >= 2
	if not share_label.visible:
		share_label.text = ""
		return
	var parts := PackedStringArray()
	for p: Array in pcts:
		parts.append(Keys.format(&"COUNTER_LINE_SHARE",
			{"flour": String(CounterText.flour_key(p[1])), "pct": int(p[0])}))
	share_label.text = JOIN.join(parts)


func _fill_note() -> void:
	note_keys.clear()
	if flow != null:
		note_keys.assign(flow.notes.keys)
	note_key = note_keys[0] if not note_keys.is_empty() else &""
	note_label.visible = not note_keys.is_empty()
	if note_keys.is_empty():
		note_label.text = ""
		return
	var args: Dictionary = flow.notes.args.duplicate()
	if args.has("flour_id"):
		args["flour"] = String(CounterText.flour_key(args["flour_id"]))
	var parts := PackedStringArray()
	for k: StringName in note_keys:
		parts.append(Keys.format(k, args))
	note_label.text = JOIN.join(parts)
	note_label.custom_minimum_size.y = NOTE_TAP_MIN_H if flow.notes.is_tappable() else 0.0
	note_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## A tap on the words (a release within the tap slop): the next _TAP line. Never touches the controls.
func _on_note_input(event: InputEvent) -> void:
	var pos: Vector2 = Vector2.INF
	var pressed: bool = false
	var mb := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		pos = mb.position
		pressed = mb.pressed
	elif touch != null:
		pos = touch.position
		pressed = touch.pressed
	if pos == Vector2.INF:
		return
	if pressed:
		_note_tap_from = pos
		return
	if _note_tap_from.x >= 0.0 and pos.distance_to(_note_tap_from) <= HandHold.TAP_SLOP_PT:
		tap_note()
	_note_tap_from = Vector2(-1.0, -1.0)


## The note slot's tap (tests call it too): swaps the words for their _TAP line, then back.
func tap_note() -> bool:
	if flow == null or flow.draft == null or not flow.notes.tap_words(flow.draft):
		return false
	flow.notes.touch()
	flow.notes.slot(flow.draft)
	refresh()
	return true


func _label(variation: StringName, node_name: String) -> Label:
	var l := Label.new()
	l.name = node_name
	l.theme_type_variation = variation
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The ratio's tabular figures (ux §24.3), so the parts never jitter while they count.
func _apply_tnum() -> void:
	if ratio_label == null:
		return
	if _tnum_font == null:
		_tnum_font = UiFonts.figtree(UiFonts.WEIGHT_SEMIBOLD)
		var tag: int = TextServerManager.get_primary_interface().name_to_tag("tnum")
		_tnum_font.opentype_features = {tag: 1}
	ratio_label.add_theme_font_override(&"font", _tnum_font)
