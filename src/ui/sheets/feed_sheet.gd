class_name FeedSheet
extends Sheet
## The compact feed sheet (ux-design §8.1 and §8.2, game-copy §7, D-020, D-062). A fit sheet of equal-width
## ChoiceTiles: the Hooch row (only while hooch shows), the schedule question, the Flour row (2 or more flours
## unlocked) and the Water row (hydration unlocked), then one note line. The result block (discard grams and
## the forecast) and Mix are pinned at the bottom. Past the jar band's cap the tiles scroll; at the largest
## text the sheet opens full height. It opens on last time's choices, so "feed like last time" is Feed then
## Mix: 2 taps (AC-05.3). Everything shown comes from Session.preview_feed() or plan_feed(); Mix applies
## preview.action through Session.apply(). Nothing here does sim math.

signal mixed(result: ActionResult, preview: FeedPreview)

const ANSWERS: Array[StringName] = [&"soon", &"later", &"tomorrow"]
const HOOCH: Array[StringName] = [&"pour_off", &"stir_in"]
const HOOCH_KEYS: Dictionary[StringName, StringName] = {&"pour_off": &"FEED_HOOCH_POUR", &"stir_in": &"FEED_HOOCH_STIR"}
## ux §8.1: blocks 16 apart, tiles 6 apart, inline label column then 12 pt.
const BLOCK_GAP: int = 16
const TILE_GAP: int = 6
const LABEL_GAP: float = 12.0
## The largest text opens the sheet full height (D-062).
const FULL_AT_SCALE_PT: int = 24

var preview: FeedPreview = null
var answer: StringName = &""
var flour: StringName = &"white_bread"
var hooch: StringName = &"pour_off"
var hydration: StringName = &"standard"
var same_as_last: bool = true
## The onboarding B7 sheet: schedule tiles only, "In a few hours" preselected (ux §14.4).
var tour: bool = false
var rows: Dictionary[StringName, ChoiceTile] = {}
var flour_chips: Dictionary[StringName, ChoiceTile] = {}
var hooch_chips: Dictionary[StringName, ChoiceTile] = {}
var water_tiles: Dictionary[StringName, ChoiceTile] = {}
var discard_label: Label = null
var forecast_label: Label = null
var note_label: Label = null

var _last: FeedAction = null
var _hooch_box: BoxContainer = null
var _flour_box: VBoxContainer = null
var _water_box: BoxContainer = null
var _schedule_box: VBoxContainer = null
var _hooch_label: Label = null
var _water_label: Label = null
var _same_row: HBoxContainer = null
var _same_label: Label = null
var _labels: Dictionary[StringName, Label] = {}
var _answer_group := ButtonGroup.new()
var _flour_group := ButtonGroup.new()
var _hooch_group := ButtonGroup.new()
var _water_group := ButtonGroup.new()
var _syncing: bool = false
## Mix applies once per opening, however fast it is tapped (AC-05.9).
var _mixing: bool = false
## AC-35.4: the opening preview, computed on the Feed button's touch-down (prewarm()), so the open frame only
## reuses it. Its peak forecast simulates hours ahead, the costliest part of opening this sheet. Any state
## change drops it.
var _warm: FeedPreview = null
var _warm_key: String = ""


func _init() -> void:
	sheet_id = &"feed"
	title_key = &"FEED_SHEET_TITLE"
	height_kind = Sheet.Height.FIT
	done_key = &"FEED_MIX_BTN"
	done_primary = true


func _build_content(box: VBoxContainer) -> void:
	box.add_theme_constant_override(&"separation", BLOCK_GAP)
	var pad := Control.new()
	pad.name = "TopPad"
	pad.custom_minimum_size = Vector2(0, 4)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pad)
	box.move_child(pad, 0)
	# 1. Hooch: the first physical step, an inline row.
	_hooch_box = BoxContainer.new()
	_hooch_box.name = "Hooch"
	box.add_child(_hooch_box)
	_hooch_label = _label(&"FEED_STEP_HOOCH", &"SectionLabel")
	var hrow: GridContainer = _tile_row("HoochTiles")
	for h: StringName in HOOCH:
		var t: ChoiceTile = _tile(hrow, h, _hooch_group, "Hooch_")
		t.toggled.connect(func(on: bool) -> void:
			if on and not _syncing:
				_choose_hooch(h))
		hooch_chips[h] = t
	_inline(_hooch_box, _hooch_label, hrow)
	# 2. Schedule: the question above 3 tiles, title over the ratio.
	_schedule_box = VBoxContainer.new()
	_schedule_box.name = "Schedule"
	_schedule_box.add_theme_constant_override(&"separation", 8)
	box.add_child(_schedule_box)
	_schedule_box.add_child(_label(&"FEED_SCHEDULE_QUESTION", &"SectionLabel"))
	var srow: GridContainer = _tile_row("ScheduleTiles")
	_schedule_box.add_child(srow)
	for a: StringName in ANSWERS:
		var t: ChoiceTile = _tile(srow, a, _answer_group, "Answer_")
		t.toggled.connect(func(on: bool) -> void:
			if on and not _syncing:
				_choose_answer(a))
		rows[a] = t
	# 3. Flour: one row of equal tiles, white_bread, whole_wheat, rye, spelt; only the unlocked ones.
	_flour_box = VBoxContainer.new()
	_flour_box.name = "Flours"
	_flour_box.add_theme_constant_override(&"separation", 8)
	box.add_child(_flour_box)
	_flour_box.add_child(_label(&"FEED_STEP_FLOUR", &"SectionLabel"))
	var frow: GridContainer = _tile_row("FlourTiles")
	_flour_box.add_child(frow)
	for f: StringName in SimConstants.FLOUR_IDS:
		var t: ChoiceTile = _tile(frow, f, _flour_group, "Flour_")
		t.toggled.connect(func(on: bool) -> void:
			if on and not _syncing:
				_choose_flour(f))
		flour_chips[f] = t
	# 4. Water: an inline row of the 3 hydration presets.
	_water_box = BoxContainer.new()
	_water_box.name = "Water"
	box.add_child(_water_box)
	_water_label = _label(&"FEED_STEP_HYDRATION", &"SectionLabel")
	var wrow: GridContainer = _tile_row("WaterTiles")
	for w: StringName in FeedPlanner.HYDRATION_IDS:
		var t: ChoiceTile = _tile(wrow, w, _water_group, "Water_")
		t.toggled.connect(func(on: bool) -> void:
			if on and not _syncing:
				_choose_water(w))
		water_tiles[w] = t
	_inline(_water_box, _water_label, wrow)
	# 5. One note line.
	note_label = _label(&"", &"HintLabel")
	note_label.name = "Note"
	box.add_child(note_label)
	# 6. The pinned result block.
	footer_box.visible = true
	discard_label = _label(&"", &"BodyLabel")
	discard_label.name = "Discard"
	footer_box.add_child(discard_label)
	forecast_label = _label(&"", &"BodyLabel")
	forecast_label.name = "Forecast"
	footer_box.add_child(forecast_label)
	done_button.feedback_moment = &"mix"
	_build_same_caption()


## The "✓ Same as last time" caption sits in the title row, or on its own header line when it doesn't fit.
func _build_same_caption() -> void:
	_same_row = HBoxContainer.new()
	_same_row.name = "SameAsLast"
	_same_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_same_row.add_theme_constant_override(&"separation", 4)
	var check := TextureRect.new()
	check.texture = UiIcon.texture(&"ui_check")
	check.custom_minimum_size = Vector2(16, 16)
	check.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	check.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	check.modulate = UiPalette.ACCENT
	_same_row.add_child(check)
	_same_label = Label.new()
	_same_label.theme_type_variation = &"HintLabel"
	_same_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_same_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_same_row.add_child(_same_label)
	var title_row: Node = title_label.get_parent()
	title_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title_row.add_child(_same_row)
	title_row.move_child(_same_row, title_label.get_index() + 1)
	var spacer := Control.new()
	spacer.name = "TitleSpacer"
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(spacer)
	title_row.move_child(spacer, _same_row.get_index() + 1)
	(title_row as HBoxContainer).add_theme_constant_override(&"separation", int(LABEL_GAP))


func _refresh_text() -> void:
	super._refresh_text()
	for key: StringName in _labels:
		_labels[key].text = tr(key)
	if _same_label != null:
		_same_label.text = tr(&"FEED_SAME_AS_LAST")
	for h: StringName in hooch_chips:
		hooch_chips[h].set_texts(tr(HOOCH_KEYS[h]))
	for f: StringName in flour_chips:
		flour_chips[f].set_texts(tr(Keys.flour(f)))
	for w: StringName in water_tiles:
		water_tiles[w].set_texts(tr(StringName("HYDRATION_%s" % Keys.up(w))))
	if preview != null:
		_refresh()


func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_THEME_CHANGED and _hooch_box != null:
		_relayout_inline.call_deferred()
	elif what == NOTIFICATION_RESIZED and _hooch_box != null:
		_relayout_inline.call_deferred()


func _on_open() -> void:
	height_kind = Sheet.Height.FULL if _largest_text() else Sheet.Height.FIT
	if session == null:
		return
	_mixing = false
	_last = session.last_feed_action()
	var unlocked: Array[StringName] = unlocked_flours()
	flour = _last.main_flour() if unlocked.has(_last.main_flour()) else unlocked[0]
	hooch = _last.hooch_choice if HOOCH.has(_last.hooch_choice) else &"pour_off"
	hydration = hydration_for(_last) if session.is_unlocked(&"hydration") else &"standard"
	answer = answer_for(_last)
	same_as_last = not tour
	if tour:
		answer = &"soon"
		flour = unlocked[0]
		hydration = &"standard"
		preview = session.plan_feed(answer, flour, hooch, FeedPlanner.HYDRATION_PRESETS[hydration])
	elif _warm != null and _warm_key == _preview_key(_last, answer):
		preview = _warm
	else:
		preview = session.preview_feed(_last.copy(), answer)
	_warm = null
	_refresh_new_dots()
	_refresh()


## Computes the opening preview ahead of the tap's release (the Feed button's touch-down), the same one
## _on_open() would compute, from the same Session state.
func prewarm() -> void:
	if session == null or tour or is_open():
		return
	if not session.state_changed.is_connected(_drop_warm):
		session.state_changed.connect(_drop_warm)
	var last: FeedAction = session.last_feed_action()
	var a: StringName = answer_for(last)
	var key: String = _preview_key(last, a)
	if _warm != null and _warm_key == key:
		return
	_warm_key = key
	_warm = session.preview_feed(last.copy(), a)


func _drop_warm(_snapshot: StarterSnapshot, _visuals: VisualParams) -> void:
	_warm = null


## The inputs of the opening preview: the last feed, the answer, and the wall-clock minute (the forecast's
## window words read the time of day). Sim state changes drop the cache through state_changed.
func _preview_key(last: FeedAction, a: StringName) -> String:
	return "%s|%s|%d" % [JSON.stringify(last.to_dict()), a, floori(session.now_unix() / 60.0)]


## The flours the player may pick now, in canonical order (progression §3).
func unlocked_flours() -> Array[StringName]:
	var out: Array[StringName] = []
	for f: StringName in SimConstants.FLOUR_IDS:
		if session == null or session.is_unlocked(f):
			out.append(f)
	if out.is_empty():
		out.append(&"white_bread")
	return out


## The schedule answer whose own preset matches `feed`'s ratio, or &"" (an exact ratio from elsewhere).
static func answer_for(feed: FeedAction) -> StringName:
	var r: Vector2 = feed.ratio()
	for a: StringName in ANSWERS:
		var p: Vector2 = FeedPlanner.ANSWER_RATIO[a]
		if absf(p.x - r.x) < 0.25 and absf(p.y - r.y) < 0.25:
			return a
	return &""


## The hydration preset closest to `feed`'s water share.
static func hydration_for(feed: FeedAction) -> StringName:
	var pct: float = feed.hydration_pct()
	var best: StringName = &"standard"
	var dist: float = INF
	for id: StringName in FeedPlanner.HYDRATION_IDS:
		var d: float = absf(FeedPlanner.HYDRATION_PRESETS[id] - pct)
		if d < dist:
			dist = d
			best = id
	return best


func _choose_answer(a: StringName) -> void:
	answer = a
	_replan()


func _choose_flour(f: StringName) -> void:
	flour = f
	_replan()


func _choose_water(w: StringName) -> void:
	hydration = w
	_replan()


## The contract lets the UI change hooch_choice on the preview's action before Mix.
func _choose_hooch(h: StringName) -> void:
	hooch = h
	if preview != null and preview.action != null:
		preview.action.hooch_choice = h
	_refresh()


## A new plan for the current answer, flour and water. With no answer (an exact ratio from elsewhere) the
## last ratio is kept.
func _replan() -> void:
	var pct: float = FeedPlanner.HYDRATION_PRESETS[hydration]
	if answer != &"":
		preview = session.plan_feed(answer, flour, hooch, pct)
	else:
		var r: Vector2 = _last.ratio()
		var feed: FeedAction = FeedAction.from_ratio(r.x, r.y, flour, pct)
		feed.hooch_choice = hooch
		preview = session.preview_feed(feed)
	_refresh()


## ux §8.2: the caption shows while the choices equal last time's (ratio, flour, water, hooch).
func _matches_last() -> bool:
	if tour or _last == null or preview == null or preview.action == null:
		return false
	var a: FeedAction = preview.action
	var same_ratio: bool = a.ratio().distance_to(_last.ratio()) < 0.25
	var same_water: bool = absf(a.hydration_pct() - _last.hydration_pct()) < 1.0
	var same_hooch: bool = not preview.hooch_step or hooch == _last.hooch_choice
	return same_ratio and a.main_flour() == _last.main_flour() and same_water and same_hooch


func _refresh() -> void:
	if preview == null or rows.is_empty():
		return
	_syncing = true
	for a: StringName in ANSWERS:
		var ratio_text: String
		if a == answer:
			ratio_text = preview.ratio_text
		else:
			var p: Vector2 = FeedPlanner.ANSWER_RATIO[a]
			ratio_text = FeedAction.from_ratio(p.x, p.y, flour).ratio_text()
		rows[a].set_texts(tr(StringName("FEED_OPTION_%s_TITLE" % Keys.up(a))), ratio_text)
		rows[a].set_pressed_no_signal(a == answer)
		rows[a].queue_redraw()
	var unlocked: Array[StringName] = unlocked_flours()
	_flour_box.visible = not tour and unlocked.size() >= 2
	for f: StringName in flour_chips:
		flour_chips[f].visible = unlocked.has(f)
		flour_chips[f].set_pressed_no_signal(f == flour)
		flour_chips[f].queue_redraw()
	_water_box.visible = not tour and session != null and session.is_unlocked(&"hydration")
	for w: StringName in water_tiles:
		water_tiles[w].set_pressed_no_signal(w == hydration)
		water_tiles[w].queue_redraw()
	_hooch_box.visible = preview.hooch_step
	for h: StringName in hooch_chips:
		hooch_chips[h].set_pressed_no_signal(h == hooch)
		hooch_chips[h].queue_redraw()
	discard_label.text = _fmt(&"FEED_DISCARD_LINE", {"grams": preview.discard_g})
	forecast_label.visible = preview.window_key != &""
	if forecast_label.visible:
		forecast_label.text = _fmt(&"FORECAST_LINE", {"window": String(preview.window_key)})
	var note: StringName = note_key()
	note_label.visible = note != &""
	note_label.text = tr(note) if note != &"" else ""
	same_as_last = _matches_last()
	_same_row.visible = same_as_last
	done_button.disabled = preview.reason_key != &""
	_syncing = false
	_relayout_inline.call_deferred()


## ux §8.1 note slot, one line at most: the refusal reason, the fit line, the early or rescue note, the
## routine hint, then the hooch note (only while the hooch row shows).
func note_key() -> StringName:
	for k: StringName in [preview.reason_key, preview.fit_key, preview.note_key]:
		if k != &"":
			return k
	if preview.routine_hint:
		return &"FEED_ROUTINE_HINT"
	return &"FEED_HOOCH_NOTE" if preview.hooch_step else &""


## A "new" dot on flour and water tiles unlocked since the last feed, until one is picked (ux §8.2).
## Not on the first feed: the tour and "I know starters" open them before anything was ever chosen.
func _refresh_new_dots() -> void:
	var h: PlayerHistory = session.get_history()
	var fresh: bool = h.real_feeds > 0 and not tour
	for f: StringName in flour_chips:
		flour_chips[f].show_new_dot = fresh and f != flour and h.unlocks.get(f, 0) > h.last_feed_unix
	var water_new: bool = fresh and h.unlocks.get(&"hydration", 0) > h.last_feed_unix
	for w: StringName in water_tiles:
		water_tiles[w].show_new_dot = water_new and w != hydration


## Mix: one plain tap (ux-design §8: never a hold).
func _on_done() -> void:
	if preview == null or session == null or _mixing:
		return
	_mixing = true
	var action: FeedAction = preview.action
	if preview.hooch_step:
		action.hooch_choice = hooch
	var result: ActionResult = session.apply(action)
	if result.ok:
		close()
		mixed.emit(result, preview)
	else:
		_mixing = false
		note_label.visible = true
		note_label.text = tr(result.reason_key)


func close() -> void:
	super.close()
	tour = false


func _largest_text() -> bool:
	return get_theme_font_size(&"font_size", &"BodyLabel") >= FULL_AT_SCALE_PT


## ux §8.1 inline rows: Hooch and Water share one label column, as wide as the wider label, then 12 pt, then
## the tiles. When a row's tiles at their label width + 16 don't fit beside the column, or at the largest
## text, that row's label goes above it instead. The caption moves to its own header line when the title
## row can't hold it.
func _relayout_inline() -> void:
	if _hooch_box == null or not is_inside_tree():
		return
	var width: float = content_width()
	var col: float = 0.0
	for l: Label in [_hooch_label, _water_label]:
		col = maxf(col, l.get_combined_minimum_size().x)
	var largest: bool = _largest_text()
	for pair: Array in [[_hooch_box, _hooch_label, hooch_chips], [_water_box, _water_label, water_tiles]]:
		var row_box: BoxContainer = pair[0]
		var label: Label = pair[1]
		var tiles: Dictionary = pair[2]
		var need: float = col + LABEL_GAP
		for t: ChoiceTile in tiles.values():
			need += t.longest_word_width() + 2.0 * ChoiceTile.PAD + 16.0
		var above: bool = largest or need > width
		row_box.vertical = above
		label.custom_minimum_size = Vector2(0.0 if above else col, 0.0)
		_fit_columns(tiles, width - (0.0 if above else col + LABEL_GAP))
	_fit_columns(rows, width)
	_fit_columns(flour_chips, width)
	_place_caption(largest)


## ux §8.1 (Phase 5): tile labels never ellipsize or shrink. A row breaks when a tile's longest word, measured,
## is wider than its equal share of the row. Flour's 4 tiles go 2 across first; any row then stacks, one
## full-width one-line tile per line (QA AC-24.2: "Tomorrow" is 111 pt at 150%, the SE's tile is 108).
## Schedule never splits 2 + 1, so it still reads soonest to latest.
func _fit_columns(tiles: Dictionary, width: float) -> void:
	var shown: Array[ChoiceTile] = []
	for t: ChoiceTile in tiles.values():
		if t.visible:
			shown.append(t)
	if shown.is_empty():
		return
	var grid: GridContainer = shown[0].get_parent() as GridContainer
	var n: int = shown.size()
	var choices: Array[int] = [n]
	if n == 4:
		choices.append(2)
	choices.append(1)
	var cols: int = 1
	for c: int in choices:
		var tile_w: float = (width - TILE_GAP * (c - 1)) / float(c)
		var fits: bool = true
		for t: ChoiceTile in shown:
			if t.longest_word_width() + 2.0 * ChoiceTile.PAD > tile_w + 0.5:
				fits = false
		if fits:
			cols = c
			break
	if grid.columns != cols:
		grid.columns = cols
	for t: ChoiceTile in shown:
		t.one_line = cols == 1 and n > 1


## The title's one-line width. An autowrapping Label reports almost no minimum width, so the row can't use it.
func _title_width() -> float:
	var font: Font = title_label.get_theme_font(&"font")
	var fsize: int = title_label.get_theme_font_size(&"font_size")
	return ceilf(font.get_string_size(title_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)


## The caption sits beside the title when both fit on one line, else on its own header line. The title keeps
## its one-line width beside the caption (QA AC-24.2: it wrapped one letter per line at 1 pt wide), and fills
## the row when the caption is below it.
func _place_caption(largest: bool) -> void:
	var title_row: Node = title_label.get_parent()
	var header: Node = title_row.get_parent()
	var title_w: float = _title_width()
	var need: float = title_w + LABEL_GAP + _same_row.get_combined_minimum_size().x + LABEL_GAP \
		+ close_button.get_combined_minimum_size().x
	var own_line: bool = largest or need > inner_width()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if own_line else Control.SIZE_SHRINK_BEGIN
	title_label.custom_minimum_size = Vector2(0.0 if own_line else title_w, 0.0)
	var spacer: Control = title_row.get_node_or_null(^"TitleSpacer") as Control
	if spacer != null:
		spacer.visible = not own_line
	var want_parent: Node = header if own_line else title_row
	if _same_row.get_parent() != want_parent:
		_same_row.reparent(want_parent, false)
		if not own_line:
			title_row.move_child(_same_row, title_label.get_index() + 1)


func _tile_row(row_name: String) -> GridContainer:
	var r := GridContainer.new()
	r.columns = 4
	r.name = row_name
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_constant_override(&"h_separation", TILE_GAP)
	r.add_theme_constant_override(&"v_separation", TILE_GAP)
	return r


func _tile(row: GridContainer, id: StringName, group: ButtonGroup, prefix: String) -> ChoiceTile:
	var t := ChoiceTile.new(id)
	t.name = prefix + String(id)
	t.button_group = group
	row.add_child(t)
	return t


## An inline row: the label column (vertically centered), then the tiles. `_relayout_inline` may stack them.
func _inline(row_box: BoxContainer, label: Label, tiles: GridContainer) -> void:
	row_box.add_theme_constant_override(&"separation", int(LABEL_GAP))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row_box.add_child(label)
	row_box.add_child(tiles)


func _fmt(key: StringName, args: Dictionary) -> String:
	return session.format_text(key, args) if session != null else tr(key).format(args)


func _label(key: StringName, type: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if key != &"":
		_labels[key] = l
		l.text = tr(key)
	return l
