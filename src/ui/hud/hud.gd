class_name Hud
extends Control
## The main-screen HUD (ux-design §4): the top plate (name, status pill, hint, settings) and the bottom
## action bar in the thumb zone. Reads StarterSnapshot only (CLAUDE.md rule 2): no digits, no meters.
## Touch routing (ux-design §6): the top plate and every layout node IGNORE touches, so a drag that starts
## on the plate still orbits the jar. Only the pill and the settings button inside it STOP. The action bar
## plate STOPs across its whole area.

signal action_requested(action_id: StringName)
signal locked_pressed(action_id: StringName, reason_key: StringName)
signal status_pressed()
signal settings_pressed()
## The plate or the bar changed size or place.
signal layout_changed()
## A plate grow that waited for the plate to come back (a name at B4, a new starter) has finished (ux §21.6).
signal grow_finished()

const ACTIONS: Array[StringName] = [&"feed", &"smell", &"inspect", &"environment", &"journal"]
const BAR_HEIGHT: float = 72.0
## D-043 and narrative §9.2: what a locked button says. Smell shows the "Best not" card instead of a toast.
const MOLDY_LOCKS: Dictionary[StringName, StringName] = {
	&"feed": &"MOLD_FEED_BLOCKED", &"smell": &"SMELL_MOLDY_BODY", &"environment": &"REASON_MOLDY_LOCKED",
}
## ux §14.5: in the empty jar Feed, Smell, Inspect and Place are locked with one reason. Journal works.
const EMPTY_LOCKS: Array[StringName] = [&"feed", &"smell", &"inspect", &"environment"]
const EMPTY_REASON: StringName = &"REASON_EMPTY_JAR"
## ux §4 HUD variants: normal, unnamed (the tour before B4) and empty (the empty jar, §14.5).
const VARIANTS: Array[StringName] = [&"normal", &"unnamed", &"empty"]
## ux §3 and §15: the plate tucks away (fade + 12 pt rise, 180 ms in) while a sheet is open, back in 240 ms.
const TUCK_RISE: float = 12.0
const TUCK_OUT_S: float = 0.18
const TUCK_BACK_S: float = 0.24
const TUCK_REDUCED_S: float = 0.12
## ux §14.4: bar buttons the current tour beat doesn't use are dimmed to 40% and inert.
const TOUR_DIM: float = 0.4
## ux §21.6: the plate's height eases over 280 ms, cubic out (ClipSlot), growing or shrinking. With reduce
## motion the height jumps and the rows crossfade in 120 ms.
const VARIANT_S: float = ClipSlot.TWEEN_S
const REDUCED_SWAP_S: float = 0.12
## The gap between the plate's rows, kept inside each row's slot so a closing row takes its gap with it.
const ROW_GAP: float = 4.0

@onready var top_plate: PanelContainer = $TopPlate
@onready var name_label: FitLabel = $TopPlate/Rows/NameRow/Name
@onready var settings_button: IconButton = $TopPlate/Rows/NameRow/Settings
@onready var status_pill: StatusPill = $TopPlate/Rows/Status
@onready var hint_label: Label = $TopPlate/Rows/Hint
@onready var action_bar: PanelContainer = $ActionBar

var snapshot: StarterSnapshot = null
var variant: StringName = &"normal"
## The tour's allowed bar actions; empty means every button works (ux §14.4).
var tour_allowed: Array[StringName] = []
var status_row: HBoxContainer = null
var _hint_override: String = ""
var _insets: SafeInsets = SafeInsets.new()
var _tuck: float = 0.0
var _tuck_tween: Tween = null
var _name_row: HBoxContainer = null
var _variant_tween: Tween = null
## ux §21.6: each row sits in a clipping slot whose height eases.
var name_slot: ClipSlot = null
var status_slot: ClipSlot = null
var hint_slot: ClipSlot = null
## The variant the plate shows now. It trails `variant` while a growing change waits for the plate to
## come back from its tuck.
var shown_variant: StringName = &"normal"
var _laid_out: bool = false
var _grow_pending: bool = false
var _grow_running: bool = false
var _batching: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	status_pill.pressed.connect(_on_status_pressed)
	for b: ActionBarButton in bar_buttons():
		b.activated.connect(func(id: StringName) -> void: action_requested.emit(id))
		b.locked_pressed.connect(func(id: StringName, key: StringName) -> void: locked_pressed.emit(id, key))
	_build_status_row()
	_build_slots()
	top_plate.resized.connect(func() -> void: layout_changed.emit())
	action_bar.resized.connect(func() -> void: layout_changed.emit())
	apply_insets(_insets)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and snapshot != null:
		_apply_hint()


func bar_buttons() -> Array[ActionBarButton]:
	var out: Array[ActionBarButton] = []
	for id: StringName in ACTIONS:
		out.append(bar_button(id))
	return out


func bar_button(action_id: StringName) -> ActionBarButton:
	return action_bar.get_node("Slots/%s" % String(action_id).capitalize().replace(" ", "")) as ActionBarButton


func apply_insets(insets: SafeInsets) -> void:
	_insets = insets
	top_plate.anchor_left = 0.0
	top_plate.anchor_right = 1.0
	top_plate.anchor_top = 0.0
	top_plate.anchor_bottom = 0.0
	top_plate.grow_vertical = Control.GROW_DIRECTION_END
	top_plate.offset_left = insets.gutter_left()
	top_plate.offset_right = -insets.gutter_right()
	top_plate.offset_top = insets.hud_top() - TUCK_RISE * _tuck
	top_plate.offset_bottom = insets.hud_top() - TUCK_RISE * _tuck
	action_bar.anchor_left = 0.0
	action_bar.anchor_right = 1.0
	action_bar.anchor_top = 1.0
	action_bar.anchor_bottom = 1.0
	action_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	action_bar.custom_minimum_size = Vector2(0, BAR_HEIGHT)
	action_bar.offset_left = insets.gutter_left()
	action_bar.offset_right = -insets.gutter_right()
	action_bar.offset_bottom = -insets.bar_gap()
	action_bar.offset_top = -insets.bar_gap() - BAR_HEIGHT
	layout_changed.emit()


## The bottom of the top plate, in this control's coordinates, where it rests when not tucked away. During a
## height tween this is the target, so the camera frames the end state at once (ux §21.6 "Jar region").
func plate_bottom() -> float:
	# At rest the plate's size is its minimum size; the minimum is current a frame before the size is.
	return _insets.hud_top() + (plate_target_height() if is_resizing() else top_plate.get_combined_minimum_size().y)


## The plate's bottom edge this frame (a toast or coach mark under the plate follows it, ux §21.6).
func plate_live_bottom() -> float:
	return _insets.hud_top() + top_plate.size.y


## The plate's height once every running row tween ends: its padding plus each slot's end height.
func plate_target_height() -> float:
	var h: float = 0.0
	var box: StyleBox = top_plate.get_theme_stylebox(&"panel")
	if box != null:
		h += box.get_minimum_size().y
	for s: ClipSlot in slots():
		h += s.target_height()
	return h


## A row slot is easing its height (ux §21.6).
func is_resizing() -> bool:
	for s: ClipSlot in slots():
		if s.is_animating():
			return true
	return false


## A growing variant change is waiting for the plate to come back, or running (B4's toast waits for it).
func is_growing() -> bool:
	return _grow_pending or _grow_running


func slots() -> Array[ClipSlot]:
	var out: Array[ClipSlot] = []
	for s: ClipSlot in [name_slot, status_slot, hint_slot]:
		if s != null:
			out.append(s)
	return out


func bar_top() -> float:
	return action_bar.position.y


func set_snapshot(snap: StarterSnapshot) -> void:
	snapshot = snap
	_sync_animate()
	if snap.empty_jar:
		set_variant(&"empty")
	elif snap.name.strip_edges().is_empty():
		set_variant(&"unnamed")
	else:
		set_variant(&"normal")
	if variant != &"empty":
		name_label.set_fit_text(snap.name)
		status_pill.set_status(snap.state, snap.dormant_cause)
		_apply_hint()
	var feed: ActionBarButton = bar_button(&"feed")
	feed.emphasized = StatusStyle.FEED_EMPHASIS.has(snap.state) and snap.can_feed and not snap.empty_jar
	# D-043: while moldy, Feed, Smell and Place are locked, each with its reason. Inspect and Journal work.
	# ux §14.5: in the empty jar, Inspect is locked too, all with REASON_EMPTY_JAR.
	for id: StringName in ACTIONS:
		var key: StringName = &""
		if snap.empty_jar and EMPTY_LOCKS.has(id):
			key = EMPTY_REASON
		elif not snap.can_feed and MOLDY_LOCKS.has(id):
			key = MOLDY_LOCKS[id]
		bar_button(id).locked_reason_key = key
	if not _laid_out:
		# ux §21.6: the first layout at launch takes no tween; later changes do.
		set_deferred(&"_laid_out", true)


## ux §4: normal, unnamed (no name row; the gear sits at the end of the pill row; the pill is inert) or
## empty (EMPTY_JAR_TITLE in the name row, no pill, no hint). ux §21.6: the plate's height eases to the new
## variant (280 ms) when it's on screen. While it's tucked behind a sheet, a shrinking change applies at once;
## a growing one (a name, a new starter: the good-news beats) waits until the plate is back, then grows.
func set_variant(v: StringName) -> void:
	if not VARIANTS.has(v):
		return
	variant = v
	if v == &"empty":
		name_label.set_fit_text(tr(&"EMPTY_JAR_TITLE"))
	if v == shown_variant:
		_grow_pending = false
		return
	if is_node_ready() and _laid_out and is_tucked() and _grows(shown_variant, v):
		_grow_pending = true
		return
	_show_variant(v)


## A change toward the normal plate adds rows: a name at B4, a starter after "Start again".
static func _grows(from: StringName, to: StringName) -> bool:
	return to == &"normal" and from != &"normal"


func _show_variant(v: StringName) -> void:
	var was: StringName = shown_variant
	shown_variant = v
	_sync_animate()
	var animated: bool = name_slot.animate
	# One jar_region_changed for the whole change, sent once every slot has its new target.
	_batching = true
	name_slot.present = v != &"unnamed"
	status_slot.present = v != &"empty"
	hint_slot.present = v != &"empty"
	# The first row carries no gap above it.
	status_slot.gap = 0.0 if v == &"unnamed" else ROW_GAP
	_batching = false
	if is_resizing():
		layout_changed.emit()
	var gear_parent: Node = status_row if v == &"unnamed" else _name_row
	if settings_button.get_parent() != gear_parent:
		settings_button.reparent(gear_parent, false)
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE if v == &"unnamed" else Control.MOUSE_FILTER_STOP
	if v == &"unnamed":
		status_pill.show_new_dot = false
	if animated and was != v:
		# ux §21.6: the gear isn't tappable while it changes rows; the pill isn't while its own row moves.
		if (was == &"unnamed") != (v == &"unnamed"):
			settings_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if (was == &"empty") != (v == &"empty"):
			status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _grows(was, v):
			_grow_running = true
	elif was != v and is_node_ready() and _laid_out and UiMotion.reduce and is_visible_in_tree() and not is_tucked():
		# Reduce motion: the height jumps; the content swaps with a 120 ms crossfade (a fade, not motion).
		var rows: Control = top_plate.get_node(^"Rows") as Control
		rows.modulate.a = 0.0
		if _variant_tween != null and _variant_tween.is_valid():
			_variant_tween.kill()
		_variant_tween = create_tween()
		_variant_tween.tween_property(rows, "modulate:a", 1.0, REDUCED_SWAP_S * UiMotion.time_scale)


## ux §3: tucks the top plate away while a sheet is open (fade + 12 pt rise), and brings it back.
func set_tucked(on: bool) -> void:
	var target: float = 1.0 if on else 0.0
	if _tuck_tween != null and _tuck_tween.is_valid():
		_tuck_tween.kill()
	if on:
		# ux §21.6 "Interruptions": a sheet opening mid-tween jumps the plate to its end state, then tucks.
		var was_resizing: bool = is_resizing()
		for s: ClipSlot in slots():
			s.finish_now()
			s.animate = false
		if was_resizing:
			_on_slot_settled()
	if is_equal_approx(_tuck, target):
		_set_tuck(target)
		if not on:
			_on_untucked()
		return
	var secs: float = TUCK_REDUCED_S if UiMotion.reduce else (TUCK_OUT_S if on else TUCK_BACK_S)
	_tuck_tween = create_tween()
	_tuck_tween.tween_method(_set_tuck, _tuck, target, secs * UiMotion.time_scale) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if on else Tween.EASE_OUT)
	if not on:
		_tuck_tween.tween_callback(_on_untucked)


## The plate is back in its old shape: a growing change that waited now runs (ux §21.6).
func _on_untucked() -> void:
	_sync_animate()
	if shown_variant == variant:
		_grow_pending = false
		return
	var grows: bool = _grow_pending
	_grow_pending = false
	_show_variant(variant)
	if grows and not _grow_running:
		# No tween ran (reduce motion): the grow is done at once.
		grow_finished.emit.call_deferred()


func is_tucked() -> bool:
	return _tuck > 0.5


## The tuck, a plate height tween or the reduced crossfade is running (AC-23.2).
func is_animating() -> bool:
	return (_tuck_tween != null and _tuck_tween.is_running()) \
		or (_variant_tween != null and _variant_tween.is_running()) or is_resizing()


func _set_tuck(v: float) -> void:
	_tuck = v
	top_plate.modulate.a = 1.0 - v
	var rise: float = 0.0 if UiMotion.reduce else TUCK_RISE * v
	top_plate.offset_top = _insets.hud_top() - rise
	top_plate.offset_bottom = _insets.hud_top() - rise
	top_plate.visible = v < 0.999


## ux §14.4: only `allowed` bar buttons work during a tour beat; the rest are dimmed to 40%. Empty: all.
func set_tour_allowed(allowed: Array[StringName]) -> void:
	tour_allowed = allowed.duplicate()
	for b: ActionBarButton in bar_buttons():
		b.modulate.a = TOUR_DIM if not allowed.is_empty() and not allowed.has(b.action_id) else 1.0


func is_tour_allowed(action_id: StringName) -> bool:
	return tour_allowed.is_empty() or tour_allowed.has(action_id)


## The pill sits in its own row so the gear can join it in the unnamed variant (ux §4).
func _build_status_row() -> void:
	_name_row = settings_button.get_parent() as HBoxContainer
	var rows: Node = status_pill.get_parent()
	status_row = HBoxContainer.new()
	status_row.name = "StatusRow"
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(status_row)
	rows.move_child(status_row, status_pill.get_index())
	status_pill.reparent(status_row, false)
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(spacer)


## ux §21.6: the name row, the pill row and the hint each sit in a ClipSlot. The gaps between rows live
## inside the slots (the row box has none), so a closing row takes its gap with it and the plate's end height
## is the sum of the slots' end heights.
func _build_slots() -> void:
	var rows: VBoxContainer = top_plate.get_node(^"Rows") as VBoxContainer
	rows.add_theme_constant_override(&"separation", 0)
	name_slot = _wrap(rows, _name_row, 0.0)
	status_slot = _wrap(rows, status_row, ROW_GAP)
	hint_slot = _wrap(rows, hint_label, ROW_GAP)
	for s: ClipSlot in slots():
		s.retargeted.connect(_on_slot_retargeted)
		# Deferred: the slot's tween still counts as running inside its own last callback.
		s.settled.connect(_on_slot_settled, CONNECT_DEFERRED)


func _wrap(rows: VBoxContainer, row: Control, gap: float) -> ClipSlot:
	var at: int = row.get_index()
	rows.remove_child(row)
	var slot := ClipSlot.new(row, gap)
	slot.name = "%sSlot" % row.name
	rows.add_child(slot)
	rows.move_child(slot, at)
	return slot


## Row tweens run only on a plate that's on screen, laid out, not tucked, and with motion on (ux §21.6).
func _sync_animate() -> void:
	var on: bool = is_node_ready() and _laid_out and not UiMotion.reduce and not is_tucked() \
		and is_visible_in_tree() and top_plate.visible
	for s: ClipSlot in slots():
		s.animate = on


## A tween started: the jar region moves to the end state now, once (plate_bottom() returns the target).
func _on_slot_retargeted(_target: float) -> void:
	if not _batching:
		layout_changed.emit()


func _on_slot_settled() -> void:
	if is_resizing():
		return
	settings_button.mouse_filter = Control.MOUSE_FILTER_STOP
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE if shown_variant == &"unnamed" else Control.MOUSE_FILTER_STOP
	layout_changed.emit()
	if _grow_running:
		_grow_running = false
		grow_finished.emit()


## D-050: disabled and quiet while the Session catches up on a worker thread.
func set_actions_enabled(on: bool) -> void:
	for b: ActionBarButton in bar_buttons():
		if b.disabled == on:
			b.disabled = not on
			b.queue_redraw()


## Marks the button whose sheet is open (filled icon and the accent pill), or none.
func set_open_action(action_id: StringName) -> void:
	for b: ActionBarButton in bar_buttons():
		b.is_open = b.action_id == action_id


## ux §8: the forecast line stands in for the hint after a feed. Empty goes back to the state's hint.
func set_hint_override(text: String) -> void:
	_hint_override = text
	if snapshot != null:
		_apply_hint()


func _apply_hint() -> void:
	_sync_animate()
	hint_label.text = _hint_override if _hint_override != "" else tr(Keys.status_hint(snapshot.state, snapshot.dormant_cause))


func _on_status_pressed() -> void:
	status_pill.show_new_dot = false
	status_pressed.emit()
