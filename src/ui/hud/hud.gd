class_name Hud
extends Control
## The main-screen HUD (ux-design §4): the top plate (the name block, status pill, settings and hint) and the
## bottom action bar in the thumb zone. Reads StarterSnapshot only (CLAUDE.md rule 2): no meters. The only
## digits are the info line's three real readings (D-086, D-091): temperature, day and weight.
## Touch routing (ux-design §6, 6A): the top plate and every layout node IGNORE touches, so a drag that
## starts on the plate still orbits the jar. Only the name block (the readings card), the pill and the
## settings button STOP. The action bar plate STOPs across its whole area.
## 6B (ux §23.4, §23.6): while the jar is held the hold bar replaces the five actions on the same plate (a 200 ms
## crossfade), and the "Put lid on" pill sits at the bottom right of the jar region, 12 pt above the bar.
## UiRoot decides when each shows.
## U4, direction B (ux §26.3, §26.4, D-128): the top plate gets Share left of ⚙, and the dock reads Smell, Inspect,
## Feed, Place, Journal on screen, with Feed raised in the center. ACTIONS keeps the canonical order (vision.md);
## only the screen order changes. The raised Feed's disc counts as the bar's top (bar_top()), so the jar region,
## the card slot and the coach marks all stay above it.
## U5, B's home (ux §26.3): the top plate is B's tag, the name with Share and ⚙, then the readings as 3 info chips
## at 100% text when all three fit, or else as the 6A info line, as at 125% and 150% and on the empty jar (the
## coordinator's U5 ruling: the chips never drop a reading, D-086). The status leaves the tag for B's
## status strip above the dock (StatusPill in its strip look, with the hint at 100%), and bar_top() is the strip's
## top, so the camera frames the jar between the tag and the strip. Screens under STRIP_MIN_SCREEN_H keep the pill
## in the tag instead (360 x 640: the strip would take the jar region under D-043's 51%). Feed rises only on screens
## at least FEED_RISE_MIN_H tall, so the SE keeps a real margin over its 55% floor with the strip.

signal action_requested(action_id: StringName)
signal locked_pressed(action_id: StringName, reason_key: StringName)
signal status_pressed()
signal settings_pressed()
## The name block was tapped: the readings card opens or closes (ux 6A, D-092).
signal readings_pressed()
## ux §26.4: Share was tapped while it's enabled. UiRoot opens the share preview (T3b wires it). A tap while it's
## locked (moldy) sends locked_pressed(SHARE_ID, SHARE_MOLD_REASON) instead, which shows the reason toast.
signal share_pressed()
## The plate or the bar changed size or place.
signal layout_changed()
## A plate grow that waited for the plate to come back (a name at B4, a new starter) has finished (ux §21.6).
signal grow_finished()

const ACTIONS: Array[StringName] = [&"feed", &"smell", &"inspect", &"environment", &"journal"]
## B's dock, left to right (ux §26.3, D-128). The canonical ids and their order (ACTIONS) don't change.
const SCREEN_ORDER: Array[StringName] = [&"smell", &"inspect", &"feed", &"environment", &"journal"]
## ux §26.3 rule 3: Feed rises above the dock on screens at least this tall, at every text size. U5: with the
## strip, the SE (667 pt) keeps Feed in the dock at 100% too: raised, its jar region would be 369 pt, 2 pt over
## D-043's 55%; in the dock it's 395 pt (59%).
const FEED_RISE_MIN_H: float = 700.0
## U5 (ux §26.3): the strip sits 8 pt above the dock, or above the raised Feed's disc.
const STRIP_GAP: float = 8.0
## Screens shorter than this keep the status pill in the tag (word only), with no strip: on 360 x 640 the strip
## would leave a 316 pt jar region (49%), under D-043's 51%. The coordinator's rule for U5.
const STRIP_MIN_SCREEN_H: float = 660.0
## B's chips (ux §26.3): art's icons for the place and its temperature, the day and the weight. While the starter
## catches up with its place, the first chip takes the trend icon instead (TREND_ICONS).
const THERMO_ICON: StringName = &"info_thermo"
const AGE_ICON: StringName = &"info_calendar"
const WEIGHT_ICON: StringName = &"info_weight"
const AGE_KEY: StringName = &"INFO_AGE"
const WEIGHT_KEY: StringName = &"INFO_WEIGHT"
## ux §26.4: Share's id in locked_pressed, and its reason while moldy.
const SHARE_ID: StringName = &"share"
const SHARE_MOLD_REASON: StringName = &"SHARE_REASON_MOLD"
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
## ux 6A (D-086, D-091, D-092): the info line sits under the name, 2 pt apart, in a name block at least 44 tall.
const INFO_GAP: int = 2
const NAME_BLOCK_MIN_H: float = 44.0
## A press that moves further than this before it lifts is a drag, not a tap on the name block.
const TAP_SLOP: float = 10.0
## The line's fit ladder (ux §22.1, game-copy §3.7), first that fits the block's width at the current text
## size: everything, then without the weight, then the temperature and the day, then that with the short trend
## word, then that with the trend icon and no word (the last two only while trending). Each rung: its key, and
## the form of {temp_text} (a key of the reading args). The temperature, the trend and the day never drop.
## Rung 5 is only reached with a 5-digit day while trending, a clock set decades ahead (ux §22.1, QA's OD-59):
## the icon still carries the trend, and the readings card and the block's accessible text have the word.
const INFO_LADDER: Array[Array] = [
	[&"INFO_LINE", &"icon_text"], [&"INFO_LINE_NO_WEIGHT", &"icon_text"], [&"INFO_LINE_SHORT", &"icon_text"],
	[&"INFO_LINE_SHORT", &"icon_text_short"], [&"INFO_LINE_SHORT", &"icon_text_only"],
]
## The {temp_text} form of the rungs that show at any trend. The others need a trend to show.
const INFO_ANY_TREND: StringName = &"icon_text"
## The block's accessible text: always the long form with every reading.
const INFO_A11Y_KEY: StringName = &"INFO_LINE_A11Y"
## ux §22.1: the empty jar's line, "Counter, 22 °C".
const EMPTY_KEY: StringName = &"INFO_PLACE"
## `{temp_text}`: the place's temperature, with the trend word while the starter catches up (D-091).
const TEMP_KEY: StringName = &"PLACE_TEMP_C"
const TEMP_TREND_KEY: StringName = &"INFO_TEMP_TREND"
## D-091: the word for a starter still catching up with its place. Steady says nothing.
const TREND_KEYS: Dictionary[StringName, StringName] = {
	&"warming": &"INFO_TREND_WARMING", &"cooling": &"INFO_TREND_COOLING",
}
## ux §22.1: art's trend icons (a thermometer with an arrow), drawn before the word.
const TREND_ICONS: Dictionary[StringName, StringName] = {&"warming": &"info_warming", &"cooling": &"info_cooling"}
## Where the trend icon sits in a laid-out line (U+FFFC, the object replacement character).
const ICON_MARK: String = "\uFFFC"
## ux §22.1 rung 4: the short trend words.
const TREND_SHORT_KEYS: Dictionary[StringName, StringName] = {
	&"warming": &"INFO_TREND_WARMING_SHORT", &"cooling": &"INFO_TREND_COOLING_SHORT",
}
## ux 6A: a new reading crossfades in 250 ms (120 ms with reduce motion), with no pulse, sound or haptic.
const INFO_FADE_S: float = 0.25
const INFO_FADE_REDUCED_S: float = 0.12
## ux §23.2: the action bar crossfades to the hold bar and back on the same plate in 200 ms. A fade, not motion,
## so reduce motion keeps it.
const HOLD_SWAP_S: float = 0.2
## ux §23.6: the "Put lid on" pill, 44 tall, 12 pt above the bar, at the jar region's bottom right.
const LID_PILL_H: float = 44.0
const LID_PILL_GAP: float = 12.0

@onready var top_plate: PanelContainer = $TopPlate
@onready var name_label: FitLabel = $TopPlate/Rows/NameRow/Name
@onready var settings_button: IconButton = $TopPlate/Rows/NameRow/Settings
## ux §26.4: built here, left of ⚙ in the name row. Shown only on the normal plate, outside the tour.
var share_button: IconButton = null
## False while the share card can't be made yet (a catch-up job, ux §26.4): Share dims and does nothing.
var share_ready: bool = true
@onready var status_pill: StatusPill = $TopPlate/Rows/Status
@onready var hint_label: Label = $TopPlate/Rows/Hint
@onready var action_bar: PanelContainer = $ActionBar
@onready var action_slots: HBoxContainer = $ActionBar/Slots

var snapshot: StarterSnapshot = null
var variant: StringName = &"normal"
## The tour's allowed bar actions; empty means every button works (ux §14.4).
var tour_allowed: Array[StringName] = []
## The pill's row in the tag, on screens under STRIP_MIN_SCREEN_H only (U5).
var status_row: HBoxContainer = null
## U5: B's status strip above the dock. It holds status_pill (in its strip look) on taller screens.
var status_strip: MarginContainer = null
var _hint_override: String = ""
var _insets: SafeInsets = SafeInsets.new()
var _tuck: float = 0.0
var _tuck_tween: Tween = null
var _name_row: HBoxContainer = null
var _variant_tween: Tween = null
## ux §21.6: each row sits in a clipping slot whose height eases. U5: the name row (the name, Share and ⚙), the
## info (chips or line) and, on short screens only, the pill row.
var name_slot: ClipSlot = null
var info_slot: ClipSlot = null
var status_slot: ClipSlot = null
## U5: the hint moved into the strip, so it has no slot of its own. Always null.
var hint_slot: ClipSlot = null
## ux 6A: the name row over the readings, across the tag. One button: a tap opens the readings card. Share and ⚙
## sit inside it and take their own taps.
var name_block: VBoxContainer = null
## D-086: the readings, one row at every text size (the fit ladder picks the form). The row "InfoLine" holds B's
## chips (InfoChips, U5) at 100% text on the normal plate, else the 6A line: InfoText (`info_line`, the whole line,
## or the part before the trend icon), the TrendIcon and InfoTail (the rest after the icon). While the chips show,
## the line's parts are hidden and InfoText keeps the whole line's text (QA's hooks read it).
var info_row: HBoxContainer = null
## The info slot's row, holding `info_row`: the slot fades this one, the crossfade fades `info_row`.
var info_area: VBoxContainer = null
## U5: B's three chips, all three or none. Hidden at 125% and 150%, on the empty jar, and where the three don't fit.
var info_chips: InfoChipRow = null
var info_line: Label = null
var info_icon: TrendIcon = null
var info_tail: Label = null
## The text size the line was last laid out at (the icon box follows it).
var _info_size: int = 0
## The ladder rung on show: 0 everything, 1 without the weight, 2 the temperature and the day, 3 that with
## the short trend word, 4 that with the trend icon and no word.
var _info_rung: int = 0
## The line's text once its crossfade ends.
var _info_target: String = ""
## The chips are on show (true) or the line (false).
var _info_chips: bool = false
var _info_tween: Tween = null
## The readings the line shows, as Keys.format() args (the readings card shows the same).
var _info_args: Dictionary = {}
var _tap_from: Vector2 = Vector2(-1.0, -1.0)
## The variant the plate shows now. It trails `variant` while a growing change waits for the plate to
## come back from its tuck.
var shown_variant: StringName = &"normal"
var _laid_out: bool = false
var _grow_pending: bool = false
var _grow_running: bool = false
var _batching: bool = false
## 6B: the hold bar's row, on the action bar's plate (ux §23.4). Hidden until the jar leaves the counter.
var hold_bar: HoldBar = null
## 6B: the "Put lid on" pill (ux §23.6). UiRoot shows it while the lid isn't on and the screen is free.
var lid_pill: SdButton = null
var _holding: bool = false
var _hold_tween: Tween = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	status_pill.pressed.connect(_on_status_pressed)
	for b: ActionBarButton in bar_buttons():
		b.activated.connect(func(id: StringName) -> void: action_requested.emit(id))
		b.locked_pressed.connect(func(id: StringName, key: StringName) -> void: locked_pressed.emit(id, key))
	# B's top plate (U4): its own type, 10 pt above and below, so B's bigger name costs the jar less.
	top_plate.theme_type_variation = &"HudTopPlate"
	# B's plate buttons are 44 (b.css .ib), so the name row is 44 tall too.
	settings_button.side = IconButton.PLATE_SIZE
	_build_tag()
	_build_strip()
	_build_hold_bar()
	_build_lid_pill()
	_build_dock()
	# Share, then the gear, at the end of the name row (ux §26.3, §26.4).
	_build_share()
	top_plate.resized.connect(func() -> void: layout_changed.emit())
	action_bar.resized.connect(func() -> void: layout_changed.emit())
	apply_insets(_insets)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and snapshot != null:
		_apply_hint()
		_apply_info(false)
	elif what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_RESIZED:
		if is_node_ready():
			_apply_feed_rise()
			_apply_strip()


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
	_apply_feed_rise(false)
	_apply_strip(false)
	_place_lid_pill()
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
	for s: ClipSlot in [name_slot, info_slot, status_slot]:
		if s != null:
			out.append(s)
	return out


## The top of what sits under the jar: B's status strip (U5, ux §26.3) on the main screen, else the bar's tallest
## part, the raised Feed's disc while it shows, else the bar's plate. The jar region, the card slot and the coach
## marks end here. While the jar is held there's no strip and the hold bar has no disc, so the hold region ends at
## the plate (ux §23.2). On the empty jar there's no strip, so the empty-jar card sits above the dock.
func bar_top() -> float:
	return action_bar.position.y - feed_rise() - strip_space()


## The room the strip takes above the dock now: its height and its gap, or 0 with no strip (a short screen, the
## empty jar, the jar held). Its resting height, so the region frames the end state at once.
func strip_space() -> float:
	if not _strip_on():
		return 0.0
	return status_pill.get_combined_minimum_size().y + STRIP_GAP


## The strip belongs on screen: a tall enough screen, a starter in the jar (named or not) and the jar on the counter.
func _strip_on() -> bool:
	return status_strip != null and not _is_compact() and shown_variant != &"empty" and not _holding


## True on screens too short for the strip: the pill stays in the tag (STRIP_MIN_SCREEN_H).
func _is_compact() -> bool:
	return _screen_h() < STRIP_MIN_SCREEN_H


func _screen_h() -> float:
	return size.y if size.y > 0.0 else get_viewport_rect().size.y


## How far the raised Feed's disc rises above the bar's plate now: 0 when Feed sits in the dock or the jar is held.
func feed_rise() -> float:
	return ActionBarButton.RISE if is_feed_raised() and not _holding else 0.0


## ux §26.3: Feed rises above the dock unless the screen is short (rule 3, FEED_RISE_MIN_H).
func is_feed_raised() -> bool:
	return bar_button(&"feed").raised


## The rule, for this screen height (every text size).
func _wants_feed_raised() -> bool:
	return _screen_h() >= FEED_RISE_MIN_H


## The text size is above 100% (the Theme's body size is bigger than TypeScale's standard).
func _larger_text() -> bool:
	return get_theme_font_size(&"font_size", &"Label") > TypeScale.size(TypeScale.Role.BODY, TypeScale.SCALES[0])


func _apply_feed_rise(notify: bool = true) -> void:
	var feed: ActionBarButton = bar_button(&"feed")
	var want: bool = _wants_feed_raised()
	if feed.raised == want:
		return
	feed.raised = want
	_place_strip()
	_place_lid_pill()
	if notify:
		layout_changed.emit()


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
	_apply_share()
	_apply_info(true)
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


## ux §4 and §26.3: normal; unnamed (no name and no readings, only ⚙ in the name row; the strip is inert); or
## empty (EMPTY_JAR_TITLE with ⚙, the place line, no Share, no strip). ux §21.6: the plate's height eases to the
## new variant (280 ms) when it's on screen. While it's tucked behind a sheet, a shrinking change applies at once;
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
	# ux §22.1: the readings show in the normal variant (moldy included), and on the empty jar as the place and its
	# temperature under EMPTY_JAR_TITLE. Not before the name.
	info_slot.present = v != &"unnamed"
	status_slot.present = _is_compact() and v != &"empty"
	_apply_info(false)
	_apply_strip(false)
	# The readings' row changed height this frame (chips to the empty jar's line): its slot eases now, in the batch.
	for s: ClipSlot in slots():
		s.refresh()
	_batching = false
	layout_changed.emit()
	name_block.mouse_filter = Control.MOUSE_FILTER_STOP if v == &"normal" else Control.MOUSE_FILTER_IGNORE
	_apply_share()
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE if v == &"unnamed" else Control.MOUSE_FILTER_STOP
	if v == &"unnamed":
		status_pill.show_new_dot = false
	if animated and was != v:
		# ux §21.6: the pill isn't tappable while its own row moves (short screens, to or from the empty jar).
		if (was == &"empty") != (v == &"empty") and _is_compact():
			status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# A grow with no height change (125% and 150% from the empty jar: the line stays) has nothing to wait for.
		if _grows(was, v) and is_resizing():
			_grow_running = true
		if was == &"unnamed":
			_fade_in(name_label)
	elif was != v and is_node_ready() and _laid_out and UiMotion.reduce and is_visible_in_tree() and not is_tucked():
		# Reduce motion: the height jumps; the content swaps with a 120 ms crossfade (a fade, not motion).
		var rows: Control = top_plate.get_node(^"Rows") as Control
		rows.modulate.a = 0.0
		if _variant_tween != null and _variant_tween.is_valid():
			_variant_tween.kill()
		_variant_tween = create_tween()
		_variant_tween.tween_property(rows, "modulate:a", 1.0, REDUCED_SWAP_S * UiMotion.time_scale)


## B4: the name enters with the readings row's own fade (ClipSlot: clear until 120 ms, in by 280 ms).
func _fade_in(c: Control) -> void:
	c.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_interval(ClipSlot.ENTER_FADE_FROM_S * UiMotion.time_scale)
	tw.tween_property(c, "modulate:a", 1.0, (ClipSlot.TWEEN_S - ClipSlot.ENTER_FADE_FROM_S) * UiMotion.time_scale) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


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
		or (_variant_tween != null and _variant_tween.is_running()) or is_resizing() \
		or (_info_tween != null and _info_tween.is_running()) or (_hold_tween != null and _hold_tween.is_running())


func _set_tuck(v: float) -> void:
	_tuck = v
	top_plate.modulate.a = 1.0 - v
	var rise: float = 0.0 if UiMotion.reduce else TUCK_RISE * v
	top_plate.offset_top = _insets.hud_top() - rise
	top_plate.offset_bottom = _insets.hud_top() - rise
	top_plate.visible = v < 0.999
	# U5: the strip fades with the tag (a sheet, the held jar, the counter).
	if status_strip != null:
		status_strip.modulate.a = 1.0 - v
		_show_strip()


## ux §14.4: only `allowed` bar buttons work during a tour beat; the rest are dimmed to 40%. Empty: all.
func set_tour_allowed(allowed: Array[StringName]) -> void:
	tour_allowed = allowed.duplicate()
	for b: ActionBarButton in bar_buttons():
		b.modulate.a = TOUR_DIM if not allowed.is_empty() and not allowed.has(b.action_id) else 1.0
	_apply_share()


# ------------------------------------------------------------------ U4: Share (ux §26.4)
## Share sits left of ⚙ in the name row: B's 44 pt disc with art's ui_share icon.
func _build_share() -> void:
	share_button = IconButton.new(&"ui_share", &"SHARE_A11Y")
	share_button.name = "Share"
	share_button.side = IconButton.PLATE_SIZE
	var row: Node = settings_button.get_parent()
	row.add_child(share_button)
	row.move_child(share_button, settings_button.get_index())
	share_button.pressed.connect(_on_share_pressed)
	_apply_share()


## ux §26.4's table. Hidden on the empty jar, before the name and during the tour. Locked while moldy (dimmed, the
## lock badge, a tap gives the reason). Dimmed and inert while the card can't be made yet (set_share_ready).
func _apply_share() -> void:
	if share_button == null:
		return
	share_button.visible = shown_variant == &"normal" and variant == &"normal" and tour_allowed.is_empty()
	var moldy: bool = snapshot != null and snapshot.state == &"moldy"
	share_button.locked = moldy
	share_button.disabled = not moldy and not share_ready
	share_button.accessibility_description = tr(SHARE_MOLD_REASON) if moldy else ""


## UiRoot (T3b) says whether the share card can be made now. False dims Share with no badge; a tap does nothing.
func set_share_ready(on: bool) -> void:
	share_ready = on
	_apply_share()


func is_share_shown() -> bool:
	return share_button != null and share_button.visible


func _on_share_pressed() -> void:
	if share_button.disabled:
		return
	if share_button.locked:
		locked_pressed.emit(SHARE_ID, SHARE_MOLD_REASON)
		return
	share_pressed.emit()


# ------------------------------------------------------------------ U4: B's dock (ux §26.3)
## The five slots in B's screen order. The nodes keep their names, so bar_button(id) still finds each.
func _build_dock() -> void:
	for i: int in SCREEN_ORDER.size():
		action_slots.move_child(bar_button(SCREEN_ORDER[i]), i)
	_apply_feed_rise(false)


func is_tour_allowed(action_id: StringName) -> bool:
	return tour_allowed.is_empty() or tour_allowed.has(action_id)


## ux §26.3 (U5): B's tag. The name block spans the tag: the name row (the name, then Share and ⚙) over the readings,
## each row in its own ClipSlot (ux §21.6). The block is one button (STOP) for the readings card (ux 6A, D-092);
## Share and ⚙ stop their own touches inside it. On short screens the pill's row follows the block.
## The readings: B's chips at 100% (InfoChips), or the 6A line (InfoLine): body role, ink_muted, one line,
## left-aligned, never wrapped or ellipsized (the fit ladder picks a form that fits). Both clip, so a long reading
## can never widen the plate. The line's row holds InfoText (the whole line, or while trending the part before the
## trend icon), the TrendIcon (art's icon in a box of the text size plus a 4 pt gap, ux §22.1) and InfoTail.
func _build_tag() -> void:
	var rows: VBoxContainer = top_plate.get_node(^"Rows") as VBoxContainer
	rows.add_theme_constant_override(&"separation", 0)
	_name_row = settings_button.get_parent() as HBoxContainer
	name_block = VBoxContainer.new()
	name_block.name = "NameBlock"
	name_block.add_theme_constant_override(&"separation", 0)
	name_block.custom_minimum_size = Vector2(0.0, NAME_BLOCK_MIN_H)
	name_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_block.mouse_filter = Control.MOUSE_FILTER_STOP
	rows.add_child(name_block)
	rows.move_child(name_block, _name_row.get_index())
	rows.remove_child(_name_row)
	name_slot = ClipSlot.new(_name_row, 0.0)
	name_slot.name = "NameRowSlot"
	name_block.add_child(name_slot)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Beside Share and ⚙, a 16-character name fits whole at every text size (the coordinator's wave 2 ruling 2): at
	# 125% and 150% it may shrink to 85% of the 100% size.
	name_label.floor_pt = ceili(TypeScale.size(TypeScale.Role.NAME, TypeScale.SCALES[0]) * FitLabel.MIN_FIT)
	info_area = VBoxContainer.new()
	info_area.name = "InfoArea"
	info_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_slot = ClipSlot.new(info_area, ROW_GAP)
	info_slot.name = "InfoSlot"
	name_block.add_child(info_slot)
	info_row = HBoxContainer.new()
	info_row.name = "InfoLine"
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_row.clip_contents = true
	info_row.add_theme_constant_override(&"separation", 0)
	info_area.add_child(info_row)
	info_chips = InfoChipRow.new()
	info_chips.name = "InfoChips"
	info_chips.visible = false
	for i: int in 3:
		var chip := InfoChip.new()
		chip.name = "Chip%d" % (i + 1)
		info_chips.add_child(chip)
	info_row.add_child(info_chips)
	info_line = _info_label("InfoText")
	info_row.add_child(info_line)
	info_icon = TrendIcon.new()
	info_icon.name = "TrendIcon"
	info_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_icon.visible = false
	info_row.add_child(info_icon)
	info_tail = _info_label("InfoTail")
	info_tail.visible = false
	info_row.add_child(info_tail)
	name_block.gui_input.connect(_on_name_block_input)
	# The ladder runs again on a resize and a text size change (ux 6A), with no crossfade.
	name_block.resized.connect(func() -> void: _apply_info(false))
	info_line.theme_changed.connect(func() -> void: _apply_info(false))
	# Short screens only: the pill's own row, the gear's height, under the readings (U5).
	status_row = HBoxContainer.new()
	status_row.name = "StatusRow"
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.custom_minimum_size = Vector2(0.0, settings_button.get_combined_minimum_size().y)
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(spacer)
	status_slot = ClipSlot.new(status_row, ROW_GAP)
	status_slot.name = "StatusRowSlot"
	status_slot.present = false
	rows.add_child(status_slot)
	for s: ClipSlot in slots():
		s.retargeted.connect(_on_slot_retargeted)
		# Deferred: the slot's tween still counts as running inside its own last callback.
		s.settled.connect(_on_slot_settled, CONNECT_DEFERRED)


## U5 (ux §26.3): B's status strip, full width between the gutters, 8 pt above the dock or the raised Feed's disc.
## It holds the status pill in its strip look, with the hint inside it. It ignores touches itself; the pill stops
## them. It fades with the tag's tuck (a sheet, the held jar, the counter).
func _build_strip() -> void:
	status_strip = MarginContainer.new()
	status_strip.name = "StatusStrip"
	status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_strip)
	move_child(status_strip, action_bar.get_index())
	(top_plate.get_node(^"Rows") as Node).remove_child(status_pill)
	status_strip.add_child(status_pill)
	status_pill.attach_hint(hint_label)
	status_pill.resized.connect(_on_strip_resized)
	_apply_strip(false)


## Where the pill lives and how it looks: the strip on tall screens (the hint at 100% only, ux §26.3 rule 2), the
## tag's pill row on short ones (word only). Then the strip's place and visibility. `notify` sends layout_changed.
func _apply_strip(notify: bool = true) -> void:
	if status_strip == null:
		return
	var compact: bool = _is_compact()
	var home: Control = status_row if compact else status_strip
	if status_pill.get_parent() != home:
		status_pill.get_parent().remove_child(status_pill)
		home.add_child(status_pill)
		if compact:
			status_row.move_child(status_pill, 0)
	status_pill.strip = not compact
	status_pill.hint_shown = not compact and not _larger_text()
	if status_slot != null:
		status_slot.present = compact and shown_variant != &"empty"
	_place_plate_buttons()
	_place_strip()
	_show_strip()
	_place_lid_pill()
	if notify:
		layout_changed.emit()


## Where Share and ⚙ sit: the end of the name row (ux §26.3), or on short screens the end of the pill row, U4's
## shape, so the name keeps the whole row on the narrowest phone. The empty jar has no pill row: ⚙ joins the title.
func _place_plate_buttons() -> void:
	var home: HBoxContainer = status_row if _is_compact() and shown_variant != &"empty" else _name_row
	for b: Control in [share_button, settings_button]:
		if b != null and b.get_parent() != home:
			b.reparent(home, false)


## The strip's rect: the gutters, its bottom STRIP_GAP above the dock, or above the raised Feed's disc. It grows up
## to its own height.
func _place_strip() -> void:
	if status_strip == null:
		return
	status_strip.anchor_left = 0.0
	status_strip.anchor_right = 1.0
	status_strip.anchor_top = 1.0
	status_strip.anchor_bottom = 1.0
	status_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	status_strip.offset_left = _insets.gutter_left()
	status_strip.offset_right = -_insets.gutter_right()
	var bottom: float = -_insets.bar_gap() - BAR_HEIGHT - _disc_rise() - STRIP_GAP
	status_strip.offset_bottom = bottom
	status_strip.offset_top = bottom


## Shown while it belongs on screen and the tag isn't tucked. While the jar is held it fades out with the tuck,
## and it's gone once the tuck ends (or at once, if nothing tucks).
func _show_strip() -> void:
	if status_strip == null:
		return
	var held_gone: bool = _holding and _tuck <= 0.001
	status_strip.visible = not _is_compact() and shown_variant != &"empty" and _tuck < 0.999 and not held_gone


## How far the raised Feed's disc rises above the dock, held or not (the strip's place doesn't move while held).
func _disc_rise() -> float:
	return ActionBarButton.RISE if is_feed_raised() else 0.0


## The hint showing or hiding, or the text size, changed the strip's height: the jar region and the lid pill follow.
func _on_strip_resized() -> void:
	if not status_pill.strip:
		return
	_place_lid_pill()
	layout_changed.emit()


func _info_label(label_name: String) -> Label:
	var l := Label.new()
	l.name = label_name
	l.theme_type_variation = &"HintLabel"
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A tap on the name block (a press that lifts within TAP_SLOP of where it started) opens the readings card.
func _on_name_block_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_tap_from = mb.position
		return
	var tapped: bool = _tap_from.x >= 0.0 and mb.position.distance_to(_tap_from) <= TAP_SLOP
	_tap_from = Vector2(-1.0, -1.0)
	if tapped and shown_variant == &"normal":
		readings_pressed.emit()


## The readings' text (QA's hook), or "" when they aren't on the plate. During a crossfade, the text it is
## fading to. The trend icon is not in the text: the word after it is. The chips show the same readings as the
## line's rung of the same index (ux §22.1), so this is always the line's text, chips or not.
func info_text() -> String:
	if info_row == null or not info_slot.present or shown_variant == &"unnamed":
		return ""
	return _info_target.replace(ICON_MARK, "")


## The readings the line shows now, as Keys.format() args: place (a LOC_ key), temp, day, grams, trend (an
## INFO_TREND_ key or ""), temp_text (the temperature with its trend word, no icon), temp_text_short (with the
## short word) and temp_text_steady (no trend). The readings card shows the same values.
func reading_args() -> Dictionary:
	return _info_args.duplicate()


## QA's hook: every rung's text at the current snapshot, the full line first, without the icon (the mark is
## dropped, so rung 5 reads "40 °C  · Day 27000" with two spaces). Rungs 4 (the short trend word) and 5 (the
## icon, no word) are there only while trending.
func info_ladder() -> PackedStringArray:
	var out := PackedStringArray()
	for raw: String in _ladder_raw():
		out.append(raw.replace(ICON_MARK, ""))
	return out


## QA's hook: the width each rung of info_ladder() takes on screen in pt, as the chips (their pills and gaps) or
## as the line (the trend icon's box included), whichever shows. A rung is shown when it's the first whose width is
## within name_block's width.
func info_widths() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var ladder: PackedStringArray = _ladder_raw()
	for i: int in ladder.size():
		out.append(_rung_width(i, ladder[i], _info_chips))
	return out


## B's chips at 100% text on the normal plate (ux §26.3 rule 1). The line otherwise, the empty jar's included.
func _use_chips() -> bool:
	return shown_variant == &"normal" and not _larger_text()


## The three chips (rung 0: the place and temperature, the day, the weight) fit the tag. The chips never drop a
## reading: where they don't fit, the readings show as the line instead (the coordinator's U5 ruling, D-086).
## Before the first layout (width 0) the chips stand; the resize runs this again.
func _chips_fit(width: float, ladder: PackedStringArray) -> bool:
	return width <= 0.0 or _rung_width(0, ladder[0], true) <= width


## A rung's width on screen, as chips or as the line.
func _rung_width(rung: int, raw: String, chips: bool) -> float:
	if not chips:
		return _line_width(raw)
	var w: float = 0.0
	var readings: Array[Array] = _chip_set(rung)
	var probe: InfoChip = info_chips.get_child(0) as InfoChip
	for chip: Array in readings:
		w += probe.width_for(chip[1])
	return w + float(maxi(readings.size() - 1, 0) * info_chips.get_theme_constant(&"separation"))


## The chips of a rung, each [art's icon, its text]. The same readings as the line's rung (ux §22.1): everything,
## then without the weight, then the temperature (with its trend) and the day, then the short trend word, then the
## trend icon alone. Only rung 0 ever shows as chips (_chips_fit()); the others give info_widths() its chip widths.
## The first chip's icon is the trend's while the starter catches up with its place. INFO_PLACE, INFO_AGE and
## INFO_WEIGHT are the readings card's own keys.
func _chip_set(rung: int) -> Array[Array]:
	var out: Array[Array] = []
	if _info_args.is_empty():
		return out
	var temp_icon: StringName = _info_args["trend_icon"]
	if temp_icon == &"":
		temp_icon = THERMO_ICON
	var temp_text: String = _info_args["temp_text"]
	match rung:
		2:
			out.append([temp_icon, temp_text])
		3:
			out.append([temp_icon, String(_info_args["temp_text_short"])])
		4:
			out.append([temp_icon, String(_info_args["temp_text_steady"])])
		_:
			out.append([temp_icon, Keys.format(EMPTY_KEY, _info_args)])
	out.append([AGE_ICON, Keys.format(AGE_KEY, _info_args)])
	if rung == 0:
		out.append([WEIGHT_ICON, Keys.format(WEIGHT_KEY, _info_args)])
	return out


## QA's hook: the index in info_ladder() of the rung on show.
func info_rung() -> int:
	return _info_rung


## The ladder with ICON_MARK where the trend icon goes.
func _ladder_raw() -> PackedStringArray:
	var out := PackedStringArray()
	if _info_args.is_empty():
		return out
	if snapshot != null and snapshot.empty_jar:
		# ux §22.1: the empty jar's line is the place and its temperature, never a trend, one rung.
		var steady: Dictionary = _info_args.duplicate()
		steady["temp_text"] = _info_args["temp_text_steady"]
		out.append(Keys.format(EMPTY_KEY, steady))
		return out
	var trending: bool = not String(_info_args["trend"]).is_empty()
	for rung: Array in INFO_LADDER:
		var form: StringName = rung[1]
		if form != INFO_ANY_TREND and not trending:
			break
		var args: Dictionary = _info_args.duplicate()
		args["temp_text"] = _info_args[form]
		out.append(Keys.format(rung[0], args))
	return out


## A line's width on screen: its text, plus the icon's box in place of ICON_MARK (ux §22.1).
func _line_width(raw: String) -> float:
	var font: Font = info_line.get_theme_font(&"font")
	var font_size: int = info_line.get_theme_font_size(&"font_size")
	if font == null:
		return 0.0
	var parts: PackedStringArray = raw.split(ICON_MARK, true, 1)
	var w: float = font.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	if parts.size() > 1:
		w += TrendIcon.box_width(font_size) + font.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			font_size).x
	return w


## D-086, D-091: the place and its set temperature (whole °C) with the trend icon and word while the starter
## catches up, the calendar day in the player's care and the weight in whole grams, all from the snapshot
## (rule 2). Raw numbers: units and separators live in the copy. `fade`: a value change crossfades (ux 6A); a
## resize, a text size change or a switch between chips and line doesn't. The room is the name block's width.
func _apply_info(fade: bool) -> void:
	if snapshot == null or info_line == null or name_block == null:
		return
	_info_args = _reading_args(snapshot)
	var width: float = name_block.size.x
	var ladder: PackedStringArray = _ladder_raw()
	var chips: bool = _use_chips() and _chips_fit(width, ladder)
	var raw: String = ""
	for i: int in ladder.size():
		_info_rung = i
		raw = ladder[i]
		# Before the first layout (width 0) the full form stands; the resize runs the ladder again.
		if width <= 0.0 or _rung_width(i, raw, chips) <= width:
			break
	name_block.accessibility_name = raw if snapshot.empty_jar else Keys.format(INFO_A11Y_KEY, _info_args)
	var font_size: int = info_line.get_theme_font_size(&"font_size")
	var rung: int = _info_rung
	if raw == _info_target and font_size == _info_size and chips == _info_chips:
		return
	var switched: bool = chips != _info_chips
	_info_target = raw
	if _info_tween != null and _info_tween.is_valid():
		_info_tween.kill()
	if not fade or switched or not _can_fade_info():
		_show_info(raw, rung, chips)
		info_row.modulate.a = 1.0
		return
	var half: float = (INFO_FADE_REDUCED_S if UiMotion.reduce else INFO_FADE_S) * 0.5 * UiMotion.time_scale
	_info_tween = create_tween()
	_info_tween.tween_property(info_row, "modulate:a", 0.0, half)
	_info_tween.tween_callback(func() -> void: _show_info(raw, rung, chips))
	_info_tween.tween_property(info_row, "modulate:a", 1.0, half)


## Shows a rung: as B's chips, or as the line. The chips: one per reading of the rung. The line: all of it in
## InfoText, or, with a trend icon, the part before it (its trailing space becomes the icon box's lead), the icon,
## and the rest in InfoTail. While the chips show, the hidden line keeps the whole text in InfoText.
func _show_info(raw: String, rung: int, chips: bool) -> void:
	var parts: PackedStringArray = raw.split(ICON_MARK, true, 1)
	var font: Font = info_line.get_theme_font(&"font")
	var font_size: int = info_line.get_theme_font_size(&"font_size")
	var iconed: bool = parts.size() > 1 and not chips
	_info_size = font_size
	_info_chips = chips
	info_chips.visible = chips
	if chips:
		var readings: Array[Array] = _chip_set(rung)
		for i: int in info_chips.get_child_count():
			var chip: InfoChip = info_chips.get_child(i) as InfoChip
			chip.visible = i < readings.size()
			if chip.visible:
				chip.set_reading(readings[i][0], readings[i][1])
		info_line.visible = false
		info_line.clip_text = true
		info_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_line.text = raw.replace(ICON_MARK, "")
		info_icon.visible = false
		info_tail.visible = false
		return
	info_icon.visible = iconed
	info_tail.visible = iconed
	if not iconed:
		info_line.visible = true
		info_line.clip_text = true
		info_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_line.text = raw
		return
	var head: String = parts[0]
	var lead: float = 0.0
	if head.ends_with(" ") and font != null:
		lead = font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		head = head.left(head.length() - 1)
	info_line.clip_text = false
	info_line.size_flags_horizontal = Control.SIZE_FILL
	info_line.visible = not head.is_empty()
	info_line.text = head
	info_icon.set_icon(_info_args["trend_icon"], font_size, lead, info_line.get_theme_color(&"font_color"))
	info_tail.text = parts[1]


## Crossfades only on a plate that's on screen and laid out. Behind a sheet the plate comes back already
## showing the new reading (ux 6A: a place change happens behind the place sheet).
func _can_fade_info() -> bool:
	return is_node_ready() and _laid_out and is_visible_in_tree() and top_plate.visible and not is_tucked() \
		and info_row.is_visible_in_tree()


static func _reading_args(snap: StarterSnapshot) -> Dictionary:
	var trend_key: StringName = TREND_KEYS.get(snap.temperature_trend, &"")
	var short_key: StringName = TREND_SHORT_KEYS.get(snap.temperature_trend, &"")
	var temp: int = roundi(snap.temperature_c)
	var temp_key: StringName = TEMP_KEY if trend_key == &"" else TEMP_TREND_KEY
	var word: String = String(TranslationServer.translate(trend_key)) if trend_key != &"" else ""
	var short_word: String = String(TranslationServer.translate(short_key)) if short_key != &"" else ""
	var mark: String = ICON_MARK if trend_key != &"" else ""
	return {"place": String(Keys.location(snap.location)), "temp": temp,
		"temp_text": Keys.format(temp_key, {"temp": temp, "trend": word}),
		"temp_text_short": Keys.format(temp_key, {"temp": temp, "trend": short_word}),
		"temp_text_steady": Keys.format(TEMP_KEY, {"temp": temp}),
		"icon_text": Keys.format(temp_key, {"temp": temp, "trend": mark + word}),
		"icon_text_short": Keys.format(temp_key, {"temp": temp, "trend": mark + short_word}),
		"icon_text_only": Keys.format(temp_key, {"temp": temp, "trend": mark}),
		"trend_icon": TREND_ICONS.get(snap.temperature_trend, &""),
		"day": snap.day_number, "grams": roundi(snap.mass_g), "trend": String(trend_key)}


## ux §22.1: art's trend icon in a box of the text size plus a 4 pt gap before the word, after `lead` (the
## space the template puts before the trend). Tinted like the text (ink_muted), vertically centered.
class TrendIcon:
	extends Control

	const GAP: float = 4.0

	var font_size: int = 0
	var _texture: Texture2D = null
	var _lead: float = 0.0
	var _color: Color = UiPalette.NO_TINT

	static func box_width(size_pt: int) -> float:
		return float(size_pt) + GAP

	func set_icon(icon_id: StringName, size_pt: int, lead: float, color: Color) -> void:
		_texture = UiIcon.texture(icon_id) if icon_id != &"" else null
		font_size = size_pt
		_lead = lead
		_color = color
		custom_minimum_size = Vector2(lead + box_width(size_pt), float(size_pt))
		queue_redraw()

	func _draw() -> void:
		if _texture == null:
			return
		var s: float = float(font_size)
		draw_texture_rect(_texture, Rect2(Vector2(_lead, (size.y - s) * 0.5), Vector2(s, s)), false, _color)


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


# ------------------------------------------------------------------ 6B: the hold bar and the lid pill
## The hold bar's row joins the action bar's plate, over the five actions, hidden. The plate keeps STOPping
## touches, so a press anywhere on it never reaches the jar.
func _build_hold_bar() -> void:
	hold_bar = HoldBar.new()
	hold_bar.name = "HoldSlots"
	hold_bar.visible = false
	hold_bar.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	action_bar.add_child(hold_bar)


## ux §23.6: a pill button over the jar region, sized by its label, hidden until UiRoot shows it.
func _build_lid_pill() -> void:
	lid_pill = SdButton.new(&"LID_BTN_CLOSE", SdButton.Variant.SECONDARY)
	lid_pill.name = "LidPill"
	lid_pill.visible = false
	add_child(lid_pill)
	# The plate look over the jar (ThemeBuilder LidPill: the IconButton plate and ink label), 44 tall at 100%.
	lid_pill.theme_type_variation = &"LidPill"
	lid_pill.custom_minimum_size = Vector2(SdButton.MIN_WIDTH, LID_PILL_H)
	_place_lid_pill()


## Bottom right of the jar region: its right edge on the bar's right edge, its bottom 12 pt above the bar. If a
## wide label (large text on a narrow phone) would reach the raised Feed's disc, it sits 12 pt above the disc.
## U5: with B's status strip on screen, it sits 12 pt above the strip instead (the jar region's bottom right).
func _place_lid_pill() -> void:
	if lid_pill == null:
		return
	var lift: float = 0.0
	var feed: ActionBarButton = bar_button(&"feed")
	if _strip_on():
		lift = _disc_rise() + strip_space()
	elif feed.raised:
		var w: float = size.x if size.x > 0.0 else get_viewport_rect().size.x
		var pill_left: float = w - _insets.gutter_right() - lid_pill.get_combined_minimum_size().x
		var disc_right: float = w * 0.5 + ActionBarButton.DISC * 0.5
		if pill_left < disc_right + LID_PILL_GAP:
			lift = ActionBarButton.RISE
	lid_pill.anchor_left = 1.0
	lid_pill.anchor_right = 1.0
	lid_pill.anchor_top = 1.0
	lid_pill.anchor_bottom = 1.0
	lid_pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lid_pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lid_pill.offset_right = -_insets.gutter_right()
	lid_pill.offset_bottom = -_insets.bar_gap() - BAR_HEIGHT - LID_PILL_GAP - lift
	lid_pill.offset_left = lid_pill.offset_right
	lid_pill.offset_top = lid_pill.offset_bottom


## True while the hold bar shows (or is fading in) instead of the five actions.
func is_holding() -> bool:
	return _holding


## Swaps the action bar's five buttons for the hold bar (true) and back, a 200 ms crossfade on the same plate.
## The outgoing row stops taking touches at once. Off screen or before the first layout it's at once.
func set_holding(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	# U5: the strip leaves with the tuck while held and comes back after, and bar_top() drops it at once.
	_show_strip()
	_place_lid_pill()
	if not on and (is_feed_raised() or _strip_on()):
		# bar_top() leaves out the disc while held, so the hold region ends at the hold bar's plate (ux §23.2). A
		# layout change while held (a hint row growing) measured the main region without the disc, so it's measured
		# again once the five actions are back. Deferred: UiRoot sends the main region right after this call, and
		# when nothing changed while held, the second measure finds the same region and sends nothing.
		layout_changed.emit.call_deferred()
	var incoming: Control = hold_bar if on else action_slots
	var outgoing: Control = action_slots if on else hold_bar
	outgoing.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	incoming.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	for b: ActionBarButton in bar_buttons():
		b.release_focus()
	if _hold_tween != null and _hold_tween.is_valid():
		_hold_tween.kill()
	incoming.visible = true
	if not is_node_ready() or not _laid_out or not is_visible_in_tree():
		incoming.modulate.a = 1.0
		outgoing.modulate.a = 1.0
		outgoing.visible = false
		return
	var secs: float = HOLD_SWAP_S * UiMotion.time_scale
	incoming.modulate.a = 0.0 if outgoing.visible else incoming.modulate.a
	_hold_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hold_tween.tween_property(incoming, "modulate:a", 1.0, secs)
	_hold_tween.tween_property(outgoing, "modulate:a", 0.0, secs)
	_hold_tween.chain().tween_callback(func() -> void:
		outgoing.visible = false
		outgoing.modulate.a = 1.0)
