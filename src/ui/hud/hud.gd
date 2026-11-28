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
const VARIANT_S: float = 0.28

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


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	status_pill.pressed.connect(_on_status_pressed)
	for b: ActionBarButton in bar_buttons():
		b.activated.connect(func(id: StringName) -> void: action_requested.emit(id))
		b.locked_pressed.connect(func(id: StringName, key: StringName) -> void: locked_pressed.emit(id, key))
	_build_status_row()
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


## The bottom of the top plate, in this control's coordinates, where it rests when not tucked away.
func plate_bottom() -> float:
	return _insets.hud_top() + top_plate.size.y


func bar_top() -> float:
	return action_bar.position.y


func set_snapshot(snap: StarterSnapshot) -> void:
	snapshot = snap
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


## ux §4: normal, unnamed (no name row; the gear sits at the end of the pill row; the pill is inert) or
## empty (EMPTY_JAR_TITLE in the name row, no pill, no hint). Sends layout_changed through the plate.
func set_variant(v: StringName) -> void:
	if not VARIANTS.has(v):
		return
	if v != variant and is_node_ready() and not UiMotion.reduce:
		# ux §4: a variant change eases in over 280 ms, cubic out (reduce motion: instant). The rows cross-fade;
		# the plate takes its new height at once and layout_changed re-sends the jar region.
		var rows: Control = top_plate.get_node(^"Rows") as Control
		rows.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(rows, "modulate:a", 1.0, VARIANT_S * UiMotion.time_scale) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_variant_tween = tw
	variant = v
	name_label.visible = v != &"unnamed"
	status_row.visible = v != &"empty"
	hint_label.visible = v != &"empty"
	var gear_parent: Node = status_row if v == &"unnamed" else _name_row
	if settings_button.get_parent() != gear_parent:
		settings_button.reparent(gear_parent, false)
	_name_row.visible = v != &"unnamed"
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE if v == &"unnamed" else Control.MOUSE_FILTER_STOP
	if v == &"unnamed":
		status_pill.show_new_dot = false
	if v == &"empty":
		name_label.set_fit_text(tr(&"EMPTY_JAR_TITLE"))


## ux §3: tucks the top plate away while a sheet is open (fade + 12 pt rise), and brings it back.
func set_tucked(on: bool) -> void:
	var target: float = 1.0 if on else 0.0
	if _tuck_tween != null and _tuck_tween.is_valid():
		_tuck_tween.kill()
	if is_equal_approx(_tuck, target):
		_set_tuck(target)
		return
	var secs: float = TUCK_REDUCED_S if UiMotion.reduce else (TUCK_OUT_S if on else TUCK_BACK_S)
	_tuck_tween = create_tween()
	_tuck_tween.tween_method(_set_tuck, _tuck, target, secs * UiMotion.time_scale) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if on else Tween.EASE_OUT)


func is_tucked() -> bool:
	return _tuck > 0.5


## The tuck animation is running (AC-23.2).
func is_animating() -> bool:
	return (_tuck_tween != null and _tuck_tween.is_running()) \
		or (_variant_tween != null and _variant_tween.is_running())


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
	hint_label.text = _hint_override if _hint_override != "" else tr(Keys.status_hint(snapshot.state, snapshot.dormant_cause))


func _on_status_pressed() -> void:
	status_pill.show_new_dot = false
	status_pressed.emit()
