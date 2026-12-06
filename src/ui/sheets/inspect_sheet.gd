class_name InspectSheet
extends Sheet
## Inspect (ux-design §10, game-copy §6, D-021): a peek sheet with a 2-column chip grid, 48 tall: the P0
## kinds, then the P1 kinds once unlocked (progression §3). The sheet is 42% or the grid's height if taller,
## and keeps that height on the result view.
## A chip applies InspectAction, sends Bus.camera_focus_requested(readout.camera_target), holds on the cue
## for 1.0 s (reduce motion: 0.2 s), then shows the observation and the meaning. All text comes from the
## readout's keys, never from UI logic (CLAUDE.md rule 2). Meaning lines show the first 3 views, except
## warning and mold lines, which never fade. After that, "What it means" (SMELL_MEANING_BTN) brings the
## meaning back for this view (Phase 4, ux §10). Opened from warning_signs ("Look first"), it goes straight
## to `surface` and offers "Feed now".
## 6B (ux §23.2): the grid's last chip is "Pick it up" (INSPECT_CHIP_HOLD, a hand icon), styled like the others
## but not an inspection kind. It asks UiRoot to close the sheet and lift the jar: 2 taps for players who can't
## double tap. During the tour it is dimmed and inert like the other chips.

signal feed_requested()
## The observation is on screen (after the camera hold). Onboarding B5 advances on it.
signal result_shown(readout: InspectionReadout)
signal camera_focus(target: StringName)
signal camera_release()
## "Pick it up" was tapped (ux §23.2). UiRoot closes the sheet, then sends Bus.jar_hold_requested(true).
signal hold_requested()

## The P0 kinds first; the rest of SimConstants.INSPECT_KINDS follow in its order, once unlocked.
const KINDS: Array[StringName] = [&"bubbles", &"height", &"surface"]
const HOLD_S: float = 1.0
const HOLD_REDUCED_S: float = 0.2
const MEANING_VIEWS: int = 3

var chips: Dictionary[StringName, Chip] = {}
var current_kind: StringName = &""
var readout: InspectionReadout = null
var from_warning: bool = false
## Onboarding B5: only this kind's chip works; the others are dimmed and inert (ux §14.4). &"" for all.
var tour_only: StringName = &""
var meaning_button: SdButton = null
## The "Pick it up" chip, last in the grid (ux §23.2).
var hold_chip: Chip = null

var _grid: GridContainer = null
var _result: VBoxContainer = null
var _back: SdButton = null
var _obs: Label = null
var _mean: Label = null
var _feed_now: SdButton = null
var _pending_kind: StringName = &""
var _token: int = 0
var _grid_fit: float = 0.0


func _init() -> void:
	sheet_id = &"inspect"
	title_key = &"INSPECT_SHEET_TITLE"
	height_kind = Sheet.Height.PEEK
	grow_to_fit = true


## Every kind in grid order (ux §10): bubbles, height, surface, then the P1 kinds.
static func all_kinds() -> Array[StringName]:
	var out: Array[StringName] = KINDS.duplicate()
	for k: StringName in SimConstants.INSPECT_KINDS:
		if not out.has(k):
			out.append(k)
	return out


## 42%, or the chip grid's height if taller, measured on the grid and kept for the result view.
func sheet_height() -> float:
	if height_kind == Sheet.Height.FULL:
		return super.sheet_height()
	return minf(maxf(size.y * SHARES[Sheet.Height.PEEK], _grid_fit), max_height())


func _build_content(box: VBoxContainer) -> void:
	_grid = GridContainer.new()
	_grid.name = "Chips"
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	box.add_child(_grid)
	for k: StringName in all_kinds():
		var chip := Chip.new(StringName("INSPECT_CHIP_%s" % Keys.up(k)))
		chip.name = "Chip_" + String(k)
		chip.icon_id = StringName("inspect_%s" % k)
		chip.toggles = false
		chip.wrap = true
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.pressed.connect(show_kind.bind(k))
		_grid.add_child(chip)
		chips[k] = chip
	hold_chip = Chip.new(&"INSPECT_CHIP_HOLD")
	hold_chip.name = "Chip_hold"
	hold_chip.icon_id = &"hold_pick_up"
	hold_chip.toggles = false
	hold_chip.wrap = true
	hold_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hold_chip.pressed.connect(_on_hold_chip)
	_grid.add_child(hold_chip)
	_result = VBoxContainer.new()
	_result.name = "Result"
	_result.visible = false
	box.add_child(_result)
	_back = SdButton.new(&"", SdButton.Variant.TEXT)
	_back.name = "Back"
	_back.icon = UiIcon.texture(&"ui_back")
	_back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back.pressed.connect(show_grid)
	_result.add_child(_back)
	_obs = _text(&"BodyLabel")
	meaning_button = SdButton.new(&"SMELL_MEANING_BTN", SdButton.Variant.TEXT)
	meaning_button.name = "ShowMeaning"
	meaning_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	meaning_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	meaning_button.visible = false
	meaning_button.pressed.connect(reveal_meaning)
	_result.add_child(meaning_button)
	_mean = _text(&"HintLabel")
	_feed_now = SdButton.new(&"EVENT_WARNING_SIGNS_BTN_FEED", SdButton.Variant.PRIMARY)
	_feed_now.name = "FeedNow"
	_feed_now.visible = false
	_feed_now.pressed.connect(func() -> void: feed_requested.emit())
	_result.add_child(_feed_now)


func _on_open() -> void:
	for k: StringName in chips:
		chips[k].visible = KINDS.has(k) or session == null or session.is_unlocked(k)
		chips[k].modulate.a = 1.0 if tour_only == &"" or tour_only == k else Hud.TOUR_DIM
	hold_chip.modulate.a = 1.0 if tour_only == &"" else Hud.TOUR_DIM
	_grid.visible = true
	_result.visible = false
	_grid_fit = fit_height()
	if _pending_kind != &"":
		var k: StringName = _pending_kind
		_pending_kind = &""
		show_kind(k)
	else:
		show_grid()


## "Pick it up": inert during the tour (ux §14.4), like a dimmed chip.
func _on_hold_chip() -> void:
	if tour_only != &"":
		return
	hold_requested.emit()


## Opens straight to one kind's result ("Show me", "Look first").
func open_to(kind: StringName, warning: bool = false) -> void:
	from_warning = warning
	_pending_kind = kind
	if is_open():
		_on_open()
	else:
		open()


func close() -> void:
	if is_open() and current_kind != &"":
		camera_release.emit()
	current_kind = &""
	from_warning = false
	super.close()


## "What it means" (ux §10): the meaning line fades in where the button was, until the player leaves this
## result. A reveal is not a view, so it never resets the fade count.
func reveal_meaning() -> void:
	if readout == null or readout.meaning_key == &"":
		return
	meaning_button.visible = false
	_mean.text = session.format_text(readout.meaning_key)
	_mean.visible = true
	if not UiMotion.reduce:
		_mean.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_mean, "modulate:a", 1.0, 0.18 * UiMotion.time_scale) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func show_grid() -> void:
	_token += 1
	if current_kind != &"":
		camera_release.emit()
	current_kind = &""
	_grid.visible = true
	_result.visible = false


func show_kind(kind: StringName) -> void:
	if session == null:
		return
	if tour_only != &"" and kind != tour_only:
		return
	_token += 1
	var token: int = _token
	var result: ActionResult = session.apply(InspectAction.new(kind))
	readout = result.readout as InspectionReadout
	if not result.ok or readout == null:
		return
	current_kind = kind
	camera_focus.emit(readout.camera_target)
	_grid.visible = false
	_result.visible = true
	_back.text = tr(StringName("INSPECT_CHIP_%s" % Keys.up(kind)))
	_back.accessibility_name = tr(&"UI_BACK_A11Y")
	_obs.visible = false
	_mean.visible = false
	meaning_button.visible = false
	_feed_now.visible = false
	await get_tree().create_timer((HOLD_REDUCED_S if UiMotion.reduce else HOLD_S) * UiMotion.time_scale).timeout
	if token != _token or not is_open():
		return
	_show_text()


func _show_text() -> void:
	_obs.text = session.format_text(readout.text_key)
	_obs.visible = true
	var seen: int = session.get_history().seen_counts.get(
		StringName("inspect.%s.level_%d" % [readout.inspect_kind, readout.level]), 0)
	var show_mean: bool = readout.meaning_key != &"" and (readout.is_warning or seen <= MEANING_VIEWS)
	_mean.visible = show_mean
	_mean.modulate.a = 1.0
	_mean.text = session.format_text(readout.meaning_key) if show_mean else ""
	# Warning and mold lines never fade, so they never get the button (ux §10).
	meaning_button.visible = readout.meaning_key != &"" and not show_mean and not readout.is_warning
	result_shown.emit(readout)
	_feed_now.visible = from_warning and session.get_snapshot().can_feed


func _text(type: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.add_child(l)
	return l
