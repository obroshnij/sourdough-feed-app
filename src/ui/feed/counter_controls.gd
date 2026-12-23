class_name CounterControls
extends Control
## The counter's UI layer (ux-design §25.3 to §25.7): the live plate with ✕ at the top, and at the bottom the
## controls (the pill row, the counter bar, the flour tray when open) or, while they hide, the handle. The pour tag
## and the 3D tap tooltip float over the props. The layer itself takes no touch, so everything else reaches 3D.
## The controls rule (§25.5): HandFeedFlow hides them on feed_manual(true) (180 ms down and out, the touch off at
## once) and shows them on a tap in 3D or on the handle (220 ms). No timer ever brings them back.

## ✕ was pressed.
signal close_pressed()

const PILL_H: float = 56.0
const PILL_GAP: float = 12.0
const PILL_SPACING: float = 8.0
## The free region stays this far from the plate and the pill row (ux §25.3).
const REGION_GAP: float = 8.0
const REGION_PILL_GAP: float = 12.0
## The plate's lines the free region leaves room for (line 1, the shares, one note line).
const REGION_PLATE_LINES: int = 3
const HIDE_S: float = 0.18
const SHOW_S: float = 0.22
const HIDE_DROP: float = 24.0
## The handle: drawn 36, a 44 hit, 64 to 160 wide, chevron 16 (§25.14).
const HANDLE_DRAWN_H: float = 36.0
const HANDLE_HIT_H: float = 44.0
const HANDLE_MIN_W: float = 64.0
const HANDLE_MAX_W: float = 160.0
const HANDLE_ICON: int = 16
## The handle says "Tap for buttons" for the first visits, then the chevron alone.
const HANDLE_WORD_VISITS: int = 3
const HANDLE_PULSE_S: float = 0.4
const HANDLE_PULSE: float = 1.06
## The pour tag stays this long after the pour, then fades (§25.7). A tooltip shows for TOOLTIP_S.
const TAG_STAY_S: float = 0.8
const TOOLTIP_S: float = 1.5
## Tooltip keys by 3D target (§25.5). Bags read COUNTER_TIP_BAG with the flour's name; the lid by where it is.
const TIP_KEYS: Dictionary[StringName, StringName] = {
	&"jar": &"COUNTER_TIP_JAR", &"jug": &"COUNTER_TIP_JUG", &"spoon": &"COUNTER_TIP_SPOON",
	&"band": &"COUNTER_TIP_BAND",
}
## Which prop each pour's tag sits over.
const TAG_PROPS: Dictionary[StringName, StringName] = {
	JarDraft.OP_POUR_OUT: &"jar", JarDraft.OP_POUR_WATER: &"jug",
}

var flow: HandFeedFlow = null
var plate: CounterPlate = null
var bar: CounterBar = null
var tray: FlourTray = null
var pills: HBoxContainer = null
var left_pill: SdButton = null
var right_pill: SdButton = null
var handle: Button = null
var pour_tag: PropTag = null
var tip_tag: PropTag = null
## The bag and jug names (ux §26.10). Inside the controls box, so they show and hide with the controls.
var bag_tags: BagTags = null
## The controls' box (pills, bar, tray): it slides and fades as one.
var box: Control = null
## The counter visits so far, this one included (the handle's words, §25.5). UiRoot sets it.
var visit: int = 1
## The first time ever the controls hide: the handle pulses once. UiRoot sets it and saves the flag.
var pulse_handle: bool = false
## WorldView.prop_rect(id) -> Rect2, in this layer's coordinates. Rect2() when the prop is hidden.
var prop_rect: Callable = Callable()

var _insets: SafeInsets = SafeInsets.new()
var _tween: Tween = null
var _pour_prop: StringName = &""
var _tip_prop: StringName = &""


func _ready() -> void:
	name = "Counter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate = CounterPlate.new()
	add_child(plate)
	plate.close_pressed.connect(func() -> void: close_pressed.emit())
	box = Control.new()
	box.name = "Controls"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	bag_tags = BagTags.new()
	box.add_child(bag_tags)
	bag_tags.prop_rect = _rect
	pills = HBoxContainer.new()
	pills.name = "Pills"
	pills.add_theme_constant_override(&"separation", int(PILL_SPACING))
	pills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pills)
	# Phase 8 (B's b_feed, the coordinator's ruling on T3a's report): the lid pill is Primary and "Do it for me" is
	# Secondary. The lid is the real step that starts and ends the feed; an assist never outranks working by hand
	# (D-115).
	left_pill = _pill(&"FEED_BTN_DO_IT", SdButton.Variant.SECONDARY, "Left")
	left_pill.pressed.connect(_on_left)
	right_pill = _pill(&"COUNTER_BTN_LID_OFF", SdButton.Variant.PRIMARY, "Right")
	right_pill.pressed.connect(_on_right)
	bar = CounterBar.new()
	box.add_child(bar)
	bar.flour_tapped.connect(_on_flour_tapped)
	tray = FlourTray.new()
	box.add_child(tray)
	tray.close_requested.connect(tray.close)
	_build_handle()
	pour_tag = PropTag.new()
	pour_tag.name = "PourTag"
	add_child(pour_tag)
	tip_tag = PropTag.new()
	tip_tag.name = "TipTag"
	add_child(tip_tag)
	visible = false
	apply_insets(_insets)


## Connects the flow and opens the counter's look: the controls shown, the tray closed, the tags gone.
func bind(f: HandFeedFlow) -> void:
	flow = f
	plate.flow = f
	bar.flow = f
	tray.flow = f
	if not f.changed.is_connected(refresh):
		f.changed.connect(refresh)
		f.controls_changed.connect(_on_controls_changed)
		f.pour_changed.connect(_on_pour_changed)
		f.tapped.connect(_on_tapped)


func open() -> void:
	visible = true
	tray.close()
	pour_tag.hide_now()
	tip_tag.hide_now()
	_set_shown(true, false)
	refresh()


func close() -> void:
	visible = false
	tray.close()
	pour_tag.hide_now()
	tip_tag.hide_now()
	if _tween != null:
		_tween.kill()


func is_shown() -> bool:
	return box.visible and box.modulate.a > 0.0 and box.mouse_behavior_recursive != Control.MOUSE_BEHAVIOR_DISABLED


func apply_insets(insets: SafeInsets) -> void:
	_insets = insets
	if not is_node_ready():
		return
	plate.anchor_left = 0.0
	plate.anchor_right = 1.0
	plate.anchor_top = 0.0
	plate.anchor_bottom = 0.0
	plate.offset_left = insets.gutter_left()
	plate.offset_right = -insets.gutter_right()
	plate.offset_top = insets.hud_top()
	plate.offset_bottom = insets.hud_top()
	_bottom(bar, insets.bar_gap(), Hud.BAR_HEIGHT)
	_bottom(pills, pill_row_gap(), PILL_H)
	_bottom(tray, pill_row_gap(), FlourTray.HEIGHT)
	handle.anchor_left = 0.5
	handle.anchor_right = 0.5
	handle.anchor_top = 1.0
	handle.anchor_bottom = 1.0
	handle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	handle.offset_bottom = -insets.bar_gap() + (HANDLE_HIT_H - HANDLE_DRAWN_H) * 0.5
	handle.offset_top = handle.offset_bottom - HANDLE_HIT_H
	handle.offset_left = -HANDLE_MIN_W * 0.5
	handle.offset_right = HANDLE_MIN_W * 0.5


## From the screen bottom to the pill row's bottom edge.
func pill_row_gap() -> float:
	return _insets.bar_gap() + Hud.BAR_HEIGHT + PILL_GAP


## The pill row's top, in this layer's coordinates.
func pill_row_top() -> float:
	return size.y - pill_row_gap() - PILL_H


## The free region (ux §25.3): under a 3-line plate, over the pill row. It never moves while the controls hide.
func free_region() -> Rect2:
	var top: float = _insets.hud_top() + plate_height(REGION_PLATE_LINES) + REGION_GAP
	var bottom: float = pill_row_top() - REGION_PILL_GAP
	return Rect2(0.0, top, size.x, maxf(bottom - top, 1.0))


## The plate's height with `lines` lines: line 1 (the ratio and ✕) plus that many more note lines.
func plate_height(lines: int) -> float:
	var h: float = 0.0
	var panel: StyleBox = plate.get_theme_stylebox(&"panel")
	if panel != null:
		h += panel.get_minimum_size().y
	h += maxf(plate.ratio_label.get_combined_minimum_size().y, IconButton.SIZE)
	var note_font: Font = plate.note_label.get_theme_font(&"font")
	var note_pt: int = plate.note_label.get_theme_font_size(&"font_size")
	var line_h: float = note_font.get_height(note_pt) + float(plate.note_label.get_theme_constant(&"line_spacing"))
	h += float(maxi(lines - 1, 0)) * (line_h + 2.0)
	return h


## The pill row's words and enabled state by the flow's state (ux §25.6). Phase 8: the lid pill is always Primary and
## "Do it for me" always Secondary (b_feed; the coordinator's ruling replaces §25.6's emphasis swap).
func refresh() -> void:
	if flow == null or flow.draft == null or not is_node_ready():
		return
	var assisting: bool = flow.is_assisting()
	if assisting:
		_set_pill(left_pill, &"COUNTER_BTN_SKIP", SdButton.Variant.SECONDARY)
		left_pill.visible = flow.skip_allowed
		left_pill.disabled = false
		_set_pill(right_pill, &"COUNTER_BTN_LID_ON", SdButton.Variant.SECONDARY)
		right_pill.disabled = true
	else:
		var on: bool = flow.lid_state == &"on"
		_set_pill(left_pill, &"FEED_BTN_DO_IT", SdButton.Variant.SECONDARY)
		left_pill.visible = true
		left_pill.disabled = not flow.can_do_it()
		_set_pill(right_pill, &"COUNTER_BTN_LID_OFF" if on else &"COUNTER_BTN_LID_ON", SdButton.Variant.PRIMARY)
		right_pill.disabled = flow.is_closing() or flow.lid_state in [&"opening", &"closing"]
	bar.refresh()
	tray.refresh()
	plate.refresh()


func _process(_delta: float) -> void:
	if not visible or flow == null or flow.draft == null:
		return
	# The Do it pill wakes 150 ms after the Feed tap; the props move every frame, and the tags follow them. The pour
	# tag and the tooltip go first, so the bag names keep clear of where they are this frame (QA-P8-14).
	if not flow.is_assisting():
		left_pill.disabled = not flow.can_do_it()
	if pour_tag.visible and _pour_prop != &"":
		pour_tag.follow(_rect(_pour_prop), free_region())
	if tip_tag.visible and _tip_prop != &"":
		tip_tag.follow(_rect(_tip_prop), free_region())
	if box.visible:
		place_bag_tags()


## Any touch outside the open tray closes it (§25.6). The touch goes on to whatever is under it.
func _input(event: InputEvent) -> void:
	if not visible or not tray.is_open():
		return
	var at: Vector2 = Vector2.INF
	var touch := event as InputEventScreenTouch
	var mb := event as InputEventMouseButton
	if touch != null and touch.pressed:
		at = touch.position
	elif mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		at = mb.position
	if at != Vector2.INF and not tray.get_global_rect().has_point(at) \
			and not bar.button(&"flour").get_global_rect().has_point(at):
		tray.close()


func _on_left() -> void:
	if flow == null:
		return
	if flow.is_assisting():
		flow.skip()
	else:
		tray.close()
		flow.do_it()
	refresh()


func _on_right() -> void:
	if flow == null:
		return
	tray.close()
	if flow.lid_state == &"on":
		flow.lid_off()
	else:
		flow.lid_on()
	refresh()


func _on_flour_tapped() -> void:
	if tray.is_open():
		tray.close()
	else:
		tray.open()


func _on_controls_changed(shown: bool) -> void:
	if not shown:
		tray.close()
	_set_shown(shown, true)


## Hide: the touch goes at once, then 180 ms down and out. Show: 220 ms up and in, the touch back at once.
func _set_shown(shown: bool, animate: bool) -> void:
	if _tween != null:
		_tween.kill()
	box.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if shown else Control.MOUSE_BEHAVIOR_DISABLED
	handle.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if shown else Control.MOUSE_BEHAVIOR_INHERITED
	_refresh_handle()
	var box_to := Vector2(0.0, 0.0 if shown else HIDE_DROP)
	var box_a: float = 1.0 if shown else 0.0
	var handle_a: float = 0.0 if shown else 1.0
	if not animate or UiMotion.reduce:
		box.position = box_to
		box.modulate.a = box_a
		box.visible = shown
		handle.modulate.a = handle_a
		handle.visible = not shown
		if not shown:
			_pulse_handle()
		return
	box.visible = true
	handle.visible = true
	var secs: float = (SHOW_S if shown else HIDE_S) * UiMotion.time_scale
	_tween = create_tween().set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if shown else Tween.EASE_IN)
	_tween.tween_property(box, ^"position", box_to, secs)
	_tween.tween_property(box, ^"modulate:a", box_a, secs)
	_tween.tween_property(handle, ^"modulate:a", handle_a, secs)
	_tween.chain().tween_callback(func() -> void:
		box.visible = shown
		handle.visible = not shown
		if not shown:
			_pulse_handle())


func _pulse_handle() -> void:
	if not pulse_handle or UiMotion.reduce:
		return
	pulse_handle = false
	handle.pivot_offset = handle.size * 0.5
	var tw: Tween = handle.create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var half: float = HANDLE_PULSE_S * 0.5 * UiMotion.time_scale
	tw.tween_property(handle, ^"scale", Vector2.ONE * HANDLE_PULSE, half)
	tw.tween_property(handle, ^"scale", Vector2.ONE, half)


func _refresh_handle() -> void:
	var words: bool = visit <= HANDLE_WORD_VISITS
	handle.text = tr(&"COUNTER_HANDLE") if words else ""
	handle.accessibility_name = tr(&"COUNTER_HANDLE")
	handle.reset_size()
	var w: float = clampf(handle.get_combined_minimum_size().x, HANDLE_MIN_W, HANDLE_MAX_W)
	handle.offset_left = -w * 0.5
	handle.offset_right = w * 0.5


func _on_pour_changed(op: StringName, flour_id: StringName, grams: float, hooch: bool, active: bool) -> void:
	if not active:
		pour_tag.hide_later(TAG_STAY_S)
		return
	var text: String = ""
	var g: int = int(roundf(grams))
	if hooch:
		text = tr(&"COUNTER_TAG_HOOCH")
	elif op == JarDraft.OP_POUR_OUT:
		text = Keys.format(&"COUNTER_TAG_OUT", {"grams": g})
	elif op == JarDraft.OP_POUR_WATER:
		text = Keys.format(&"COUNTER_TAG_WATER", {"grams": g})
	elif op == JarDraft.OP_POUR_FLOUR:
		text = Keys.format(&"COUNTER_TAG_ADD", {"flour": String(CounterText.flour_key(flour_id)), "grams": g})
	if text == "":
		return
	_pour_prop = StringName("bag_%s" % flour_id) if op == JarDraft.OP_POUR_FLOUR else TAG_PROPS.get(op, &"jar")
	var region: Rect2 = free_region()
	pour_tag.show_text(text, _rect(_pour_prop), region, Vector2(region.get_center().x, region.position.y + 40.0))
	if box.visible:
		place_bag_tags()


## The bag names follow their props every frame the controls show: inside the free region, clear of the plate, and
## clear of the pour tag and the tooltip while either shows (ux §26.10: tags never overlap each other; QA-P8-14).
## A blocked name takes its prop's other side or is nudged clear, and hides only with nowhere to go (BagTags.place).
## The prop a shown pour tag or tooltip sits over hides its own name: that tag already names it ("Rye +23 g",
## "Rye. Hold the bag to pour.", ux §26.10's Touch row), and both anchor to the same spot above the prop.
func place_bag_tags() -> void:
	var keep_out: Array[Rect2] = [plate.get_rect()]
	var named: Array[StringName] = []
	if pour_tag.visible:
		keep_out.append(_layer_rect(pour_tag))
		named.append(_pour_prop)
	if tip_tag.visible:
		keep_out.append(_layer_rect(tip_tag))
		named.append(_tip_prop)
	bag_tags.place(free_region(), keep_out, box.position, named)


## A top-level tag's rect in this layer's coordinates (the bag names' frame).
func _layer_rect(tag: Control) -> Rect2:
	var r: Rect2 = tag.get_global_rect()
	return Rect2(r.position - global_position, r.size)


## A 3D tap while the controls show: the prop's name and verb for 1.5 s. Elsewhere nothing (§25.5).
func _on_tapped(target: StringName, _at: Vector2) -> void:
	var text: String = tip_text(target)
	if text == "":
		return
	_tip_prop = target
	var region: Rect2 = free_region()
	tip_tag.show_text(text, _rect(target), region, Vector2(region.get_center().x, region.position.y + 40.0))
	tip_tag.hide_later(TOOLTIP_S)
	if box.visible:
		place_bag_tags()


## The tooltip for a 3D target, or "" for a target that has none (the counter, the scale, the bowl).
func tip_text(target: StringName) -> String:
	if String(target).begins_with("bag_"):
		var id: String = String(target).trim_prefix("bag_")
		return Keys.format(&"COUNTER_TIP_BAG", {"flour": String(CounterText.flour_key(StringName(id)))})
	if target == &"lid":
		return tr(&"COUNTER_TIP_LID_ON_JAR" if flow != null and flow.lid_state == &"on" else &"COUNTER_TIP_LID_RESTING")
	var key: StringName = TIP_KEYS.get(target, &"")
	return tr(key) if key != &"" else ""


## A prop's screen rect from the view (the coach marks point at it), or Rect2() when hidden or without the view.
func prop_screen_rect(prop: StringName) -> Rect2:
	return _rect(prop)


func _rect(prop: StringName) -> Rect2:
	if not prop_rect.is_valid():
		return Rect2()
	var r: Variant = prop_rect.call(prop)
	return r if r is Rect2 else Rect2()


## A pill's words and emphasis; both pills keep the row's 56 pt height whatever the variant.
func _set_pill(b: SdButton, key: StringName, kind: SdButton.Variant) -> void:
	if b.text_key != key:
		b.text_key = key
	if b.variant != kind:
		b.variant = kind
	b.custom_minimum_size = Vector2(SdButton.MIN_WIDTH, PILL_H)


func _pill(key: StringName, kind: SdButton.Variant, node_name: String) -> SdButton:
	var b := SdButton.new(key, kind)
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(SdButton.MIN_WIDTH, PILL_H)
	pills.add_child(b)
	return b


func _build_handle() -> void:
	handle = Button.new()
	handle.name = "Handle"
	handle.theme_type_variation = &"LidPill"
	handle.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	handle.icon = UiIcon.optional(&"ui_chevron_up")
	handle.add_theme_constant_override(&"icon_max_width", HANDLE_ICON)
	handle.custom_minimum_size = Vector2(HANDLE_MIN_W, HANDLE_HIT_H)
	handle.visible = false
	handle.pressed.connect(func() -> void:
		if flow != null:
			flow.show_controls())
	add_child(handle)


## Anchors `c` to the bottom, `gap` above the screen's bottom edge, `h` tall, between the gutters.
func _bottom(c: Control, gap: float, h: float) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = _insets.gutter_left()
	c.offset_right = -_insets.gutter_right()
	c.offset_bottom = -gap
	c.offset_top = -gap - h
