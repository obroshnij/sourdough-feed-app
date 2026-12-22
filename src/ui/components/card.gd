class_name Card
extends PanelContainer
## Card (ux-design §12 and §17): full width - 32, padding 20, surface, radius 20, a soft shadow. It rises
## above the action bar: in 280 ms, out 200 ms, with a 24 pt slide and a fade (reduce motion: fade only).
## It blocks touches only inside its own rect. A tap on the card body dismisses it, unless the card is not
## `dismissable` (the moldy discard card stays until acted on).
## One card at a time (ux-design §1.4): present() replaces whatever was shown. `kind` says what it is
## (explainer, smell, feed_result, nudge, away, discard, notice), so the UI knows what to dismiss.
## Text arrives already translated (through tr() or Session.format_text()).

signal dismissed(kind: StringName)

var title_label: Label = null
var body_label: Label = null
var extra_label: Label = null
## The readings card's rows (ux §22.2): each a label (ink_muted) above its value (ink, semibold), under the body.
var rows_box: VBoxContainer = null
var _rows_tween: Tween = null
var ribbon_label: Label = null
## A row, or a column when `stacked` (a plain BoxContainer, so its orientation can change).
var buttons: BoxContainer = null
var kind: StringName = &""
var dismissable: bool = true
## Stacks the buttons of the next present() one above the other, full width (the alert offer, ux §21.10).
## present() clears it, so every other card keeps its row.
var stacked: bool = false
## Holds the button row, so it can collapse (ux §21.10: the offer's buttons collapse after iOS answers).
var buttons_slot: ClipSlot = null
var _body_tween: Tween = null

var _shown: bool = false
var _tween: Tween = null
var _hide_timer: Timer = null


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"CardPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	_set_slide(0.0)
	var box := VBoxContainer.new()
	box.name = "Rows"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	ribbon_label = _label(&"SectionLabel", "Ribbon")
	ribbon_label.visible = false
	box.add_child(ribbon_label)
	title_label = _label(&"TitleLabel", "Title")
	box.add_child(title_label)
	body_label = _label(&"BodyLabel", "Body")
	box.add_child(body_label)
	rows_box = VBoxContainer.new()
	rows_box.name = "Readings"
	rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows_box.visible = false
	box.add_child(rows_box)
	extra_label = _label(&"HintLabel", "Extra")
	extra_label.visible = false
	box.add_child(extra_label)
	buttons = BoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 8)
	buttons.name = "Buttons"
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.visible = false
	buttons_slot = ClipSlot.new(buttons, 0.0)
	buttons_slot.name = "ButtonsSlot"
	buttons_slot.present = false
	box.add_child(buttons_slot)
	_hide_timer = Timer.new()
	_hide_timer.one_shot = true
	_hide_timer.timeout.connect(dismiss)
	add_child(_hide_timer)


func is_shown() -> bool:
	return _shown


## The in or out animation is running (AC-23.2).
func is_animating() -> bool:
	return (_tween != null and _tween.is_running()) or (_body_tween != null and _body_tween.is_running()) \
		or buttons_slot.is_animating() or (_rows_tween != null and _rows_tween.is_running())


## Shows a card. `extra` is the optional ink_muted line (a smell meaning). `hold_s` > 0 auto-hides it after
## that long unless "keep messages on screen" is on.
func present(card_kind: StringName, title: String, body: String, extra: String = "",
		card_buttons: Array[Button] = [], can_dismiss: bool = true, hold_s: float = 0.0, ribbon: String = "") -> void:
	kind = card_kind
	dismissable = can_dismiss
	title_label.text = title
	title_label.visible = title != ""
	body_label.text = body
	body_label.visible = body != ""
	extra_label.text = extra
	extra_label.visible = extra != ""
	ribbon_label.text = ribbon
	ribbon_label.visible = ribbon != ""
	set_rows([])
	for child: Node in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	buttons.vertical = stacked
	buttons.alignment = BoxContainer.ALIGNMENT_BEGIN if stacked else BoxContainer.ALIGNMENT_END
	stacked = false
	for b: Button in card_buttons:
		buttons.add_child(b)
	buttons.visible = not card_buttons.is_empty()
	buttons_slot.animate = false
	buttons_slot.present = buttons.visible
	buttons_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _body_tween != null and _body_tween.is_valid():
		_body_tween.kill()
	body_label.modulate.a = 1.0
	_hide_timer.stop()
	if hold_s > 0.0 and not Toast.keep_messages:
		_hide_timer.start(hold_s)
	if _shown:
		return
	_shown = true
	visible = true
	_animate(true)


## Replaces the label and value rows under the body (the readings card). present() clears them. ux §22.2:
## the label sits above its value, and the value wraps at words, 2 lines at most.
func set_rows(pairs: Array[PackedStringArray]) -> void:
	if _rows_tween != null and _rows_tween.is_valid():
		_rows_tween.kill()
	rows_box.modulate.a = 1.0
	_fill_rows(pairs)


## The rows' texts now, label and value per row.
func row_texts() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for row: Node in rows_box.get_children():
		out.append(PackedStringArray([(row.get_node(^"Label") as Label).text, (row.get_node(^"Value") as Label).text]))
	return out


## Swaps the rows with a crossfade over `secs` when their text changed (the readings card updating live,
## ux §22.2). Off screen, or with nothing changed, it's at once.
func crossfade_rows(pairs: Array[PackedStringArray], secs: float) -> void:
	if pairs == row_texts():
		return
	if _rows_tween != null and _rows_tween.is_valid():
		_rows_tween.kill()
	if secs <= 0.0 or not is_visible_in_tree() or rows_box.get_child_count() == 0:
		rows_box.modulate.a = 1.0
		_fill_rows(pairs)
		return
	var half: float = secs * 0.5 * UiMotion.time_scale
	_rows_tween = create_tween()
	_rows_tween.tween_property(rows_box, "modulate:a", 0.0, half)
	_rows_tween.tween_callback(func() -> void: _fill_rows(pairs))
	_rows_tween.tween_property(rows_box, "modulate:a", 1.0, half)


func _fill_rows(pairs: Array[PackedStringArray]) -> void:
	for child: Node in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()
	for i: int in pairs.size():
		var row := VBoxContainer.new()
		row.name = "Row%d" % i
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", 0)
		var label: Label = _label(&"HintLabel", "Label")
		label.text = pairs[i][0]
		row.add_child(label)
		var value: Label = _label(&"SectionLabel", "Value")
		value.max_lines_visible = 2
		value.text = pairs[i][1]
		row.add_child(value)
		rows_box.add_child(row)
	rows_box.visible = not pairs.is_empty()


## Swaps the body text with a crossfade over `secs` (reduce motion: at once).
func crossfade_body(text: String, secs: float) -> void:
	if _body_tween != null and _body_tween.is_valid():
		_body_tween.kill()
	if UiMotion.reduce or secs <= 0.0 or not is_visible_in_tree():
		body_label.text = text
		body_label.modulate.a = 1.0
		return
	var half: float = secs * 0.5 * UiMotion.time_scale
	_body_tween = create_tween()
	_body_tween.tween_property(body_label, "modulate:a", 0.0, half)
	_body_tween.tween_callback(func() -> void: body_label.text = text)
	_body_tween.tween_property(body_label, "modulate:a", 1.0, half)


## The button row closes over `secs` (reduce motion: at once).
func collapse_buttons(secs: float) -> void:
	buttons_slot.tween_s = secs
	buttons_slot.animate = not UiMotion.reduce
	buttons_slot.present = false


## Leaves after `secs` unless "Keep messages on screen" is on (then only on a tap).
func hold_for(secs: float) -> void:
	_hide_timer.stop()
	if not Toast.keep_messages:
		_hide_timer.start(secs)


## The explainer form: a title key and a body key, translated here.
func show_keys(title_key: StringName, body_key: StringName, args: Dictionary = {}) -> void:
	var keep: Array[Button] = []
	for child: Node in buttons.get_children():
		var b: Button = child as Button
		if b != null:
			keep.append(b)
			buttons.remove_child(b)
	present(&"explainer", tr(title_key), tr(body_key).format(args) if body_key != &"" else "", "", keep)


## Hides the card unless it is a card that must stay (pass force to remove it anyway).
func dismiss(force: bool = false) -> void:
	if not _shown or (not dismissable and not force):
		return
	_shown = false
	_hide_timer.stop()
	_animate(false)
	var was: StringName = kind
	dismissed.emit(was)


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and dismissable:
		dismiss()
		accept_event()


func _animate(entering: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var slide: float = 0.0 if UiMotion.reduce else UiMotion.CARD_SLIDE
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC)
	if entering:
		modulate.a = 0.0
		_tween.set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "modulate:a", 1.0, UiMotion.CARD_IN)
		_tween.tween_method(_set_slide, slide, 0.0, UiMotion.CARD_IN)
	else:
		_tween.set_ease(Tween.EASE_IN)
		_tween.tween_property(self, "modulate:a", 0.0, UiMotion.CARD_OUT)
		_tween.tween_method(_set_slide, 0.0, slide, UiMotion.CARD_OUT)
		_tween.chain().tween_callback(hide)


## The card is anchored to the bottom of its slot and grows upward; the slide moves that bottom edge down.
func _set_slide(v: float) -> void:
	offset_top = v
	offset_bottom = v


func _label(type: StringName, label_name: String) -> Label:
	var l := Label.new()
	l.name = label_name
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
