class_name PlaceSheet
extends Sheet
## "Where it lives" (ux-design §13, game-copy §13, D-018, D-062): a fit sheet of option cards, cool to warm so
## the grid reads like a thermometer, 3 across (2 across at the largest text). Only unlocked places show
## (progression §3). A choice applies at once through Session.apply(SetEnvironmentAction), with no
## confirmation. Selected: 3 pt accent border and a check badge. The place with a temperature range (the
## proofing box) gets a Warmth stepper under the grid while selected: 1 °C steps, applied 300 ms after the
## last step, so holding + sends one action. The order and the dial come from SimConstants.LOCATIONS.

signal refused(reason_key: StringName)

## ux §13: the dial's new value applies this long after the last step.
const DIAL_APPLY_S: float = 0.3

var cards: Dictionary[StringName, ChoiceButton] = {}
var dial: Stepper = null
## The dial's value: the proofing box's last temperature this session, 26 by default (ux §13).
var dial_value: int = 26
var current: StringName = &""

var _grid: GridContainer = null
var _dial_row: HBoxContainer = null
var _dial_label: Label = null
var _dial_timer: Timer = null
var _group := ButtonGroup.new()
var _syncing: bool = false


func _init() -> void:
	sheet_id = &"environment"
	title_key = &"PLACE_TITLE"
	height_kind = Sheet.Height.FIT


## Every place, coolest first (ties: the narrower range first), as the grid shows them.
static func places_by_warmth() -> Array[StringName]:
	var out: Array[StringName] = SimConstants.LOCATION_IDS.duplicate()
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ra: Array = SimConstants.LOCATIONS[a]
		var rb: Array = SimConstants.LOCATIONS[b]
		var ta: float = ra[0]
		var tb: float = rb[0]
		if not is_equal_approx(ta, tb):
			return ta < tb
		var ma: float = ra[3]
		var mb: float = rb[3]
		return ma < mb)
	return out


## True for a place whose temperature the player sets (a min-max range in SimConstants.LOCATIONS).
static func has_dial(place: StringName) -> bool:
	var row: Array = SimConstants.LOCATIONS[place]
	var lo: float = row[2]
	var hi: float = row[3]
	return hi > lo


func _build_content(box: VBoxContainer) -> void:
	_grid = GridContainer.new()
	_grid.name = "Places"
	_grid.columns = 3
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	box.add_child(_grid)
	for p: StringName in places_by_warmth():
		var card := ChoiceButton.new(p, ChoiceButton.Style.CARD)
		card.name = "Place_" + String(p)
		card.button_group = _group
		card.toggled.connect(func(on: bool) -> void:
			if on and not _syncing:
				choose(p))
		_grid.add_child(card)
		cards[p] = card
	_dial_row = HBoxContainer.new()
	_dial_row.name = "Dial"
	_dial_row.visible = false
	box.add_child(_dial_row)
	_dial_label = Label.new()
	_dial_label.theme_type_variation = &"SectionLabel"
	_dial_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_dial_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dial_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dial_row.add_child(_dial_label)
	dial = Stepper.new()
	dial.name = "Warmth"
	dial.format_key = &"PLACE_TEMP_C"
	dial.value_arg = "temp"
	_dial_row.add_child(dial)
	dial.value_changed.connect(_on_dial_changed)
	_dial_timer = Timer.new()
	_dial_timer.one_shot = true
	_dial_timer.timeout.connect(_apply_dial)
	add_child(_dial_timer)


func _ready() -> void:
	super._ready()
	for p: StringName in cards:
		if has_dial(p):
			var row: Array = SimConstants.LOCATIONS[p]
			var lo: float = row[2]
			var hi: float = row[3]
			var base: float = row[0]
			dial.min_value = roundi(lo)
			dial.max_value = roundi(hi)
			dial_value = roundi(base)
			dial.value = dial_value


func _refresh_text() -> void:
	super._refresh_text()
	if _dial_label != null:
		_dial_label.text = tr(&"PLACE_DIAL_LABEL")
	for p: StringName in cards:
		cards[p].set_texts(tr(Keys.location(p)), tr(StringName("%s_SUB" % Keys.location(p))))
		# AC-06.4: the temperature is read-only and derived from the place (D-018); a whole number. The dial's
		# place shows the dial's value.
		cards[p].detail_text = temp_text(p)


func temp_text(place: StringName) -> String:
	var row: Array = SimConstants.LOCATIONS[place]
	var temp: float = row[0]
	var shown: int = dial_value if has_dial(place) else roundi(temp)
	return tr(&"PLACE_TEMP_C").format({"temp": str(shown)})


func _notification(what: int) -> void:
	super._notification(what)
	if (what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_RESIZED) and _grid != null:
		_relayout_grid.call_deferred()


## ux §13: 3 across at 100% and 125%, 2 across at the largest text. Also 2 across when a shown card's longest
## word can't fit a third of the row, so a card never runs off a narrow phone (QA AC-24.2).
func _relayout_grid() -> void:
	if _grid == null or not is_inside_tree():
		return
	var cols: int = 2 if get_theme_font_size(&"font_size", &"BodyLabel") >= 24 else 3
	var width: float = content_width()
	var gap: float = float(_grid.get_theme_constant(&"h_separation"))
	if cols == 3:
		var card_w: float = (width - 2.0 * gap) / 3.0
		for p: StringName in cards:
			if cards[p].visible and cards[p].longest_word_width() + 2.0 * ChoiceButton.PAD > card_w + 0.5:
				cols = 2
	if _grid.columns != cols:
		_grid.columns = cols
	# The cards' heights are measured at this width, which already leaves room for the scrollbar, so
	# the scrollbar showing or hiding never changes them (it used to loop forever at 150% on the SE).
	var wrap: float = floorf((width - float(cols - 1) * gap) / float(cols))
	for p: StringName in cards:
		cards[p].wrap_width = wrap


func _on_open() -> void:
	for p: StringName in cards:
		cards[p].visible = session == null or session.is_unlocked(p)
	_relayout_grid()
	var env: EnvironmentState = session.get_environment() if session != null else EnvironmentState.new()
	if has_dial(env.location):
		dial_value = roundi(env.temperature_c)
	_select(env.location)


func close() -> void:
	if _dial_timer != null and not _dial_timer.is_stopped():
		_dial_timer.stop()
		_apply_dial()
	super.close()


func choose(place: StringName) -> void:
	if session == null:
		return
	var temp: float = float(dial_value) if has_dial(place) else NAN
	var result: ActionResult = session.apply(SetEnvironmentAction.to_location(place, temp))
	if result.ok:
		_select(place)
	else:
		_select(session.get_environment().location)
		refused.emit(result.reason_key)


func _select(place: StringName) -> void:
	current = place
	_syncing = true
	for p: StringName in cards:
		cards[p].set_pressed_no_signal(p == place)
		cards[p].detail_text = temp_text(p)
		cards[p].queue_redraw()
	_dial_row.visible = cards.has(place) and has_dial(place)
	dial.value = dial_value
	_syncing = false


## A step updates the card and the value at once; the move applies after the last step (ux §13).
func _on_dial_changed(v: int) -> void:
	dial_value = v
	if cards.has(current):
		cards[current].detail_text = temp_text(current)
	_dial_timer.start(DIAL_APPLY_S * UiMotion.time_scale)


func _apply_dial() -> void:
	if session == null or not has_dial(current):
		return
	var env: EnvironmentState = session.get_environment()
	if env.location == current and roundi(env.temperature_c) == dial_value:
		return
	var result: ActionResult = session.apply(SetEnvironmentAction.to_location(current, float(dial_value)))
	if not result.ok:
		refused.emit(result.reason_key)
