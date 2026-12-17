class_name FeedSheet
extends Sheet
## The compact feed sheet (ux-design §8.1 and §8.2, game-copy §7, D-020, D-062, D-087). A fit sheet of
## equal-width ChoiceTiles: the Hooch row (only while hooch shows), the amount tiles (how much to feed, in
## grams, the designer's fixed amounts from Session.get_feed_amounts()), the Flour row (2 or more flours
## unlocked) and the Water row (hydration unlocked), then one note line. The result block (discard grams and
## the forecast) and the two finishes are pinned at the bottom (ux §24.1, D-095): "Do it for me" (secondary,
## today's Mix and its tactile sequence) and "By hand" (primary, UiRoot starts the hand feed on this plan).
## Past the jar band's cap the tiles scroll; at the largest text the sheet opens full height. It opens on last
## time's feed, so "feed like last time" is Feed then "Do it for me": 2 taps (AC-05.3, BT-13). A last feed whose
## grams match no amount (FeedAmounts.matches_any(), mechanics §15.6) adds a preselected "Last time" option
## above the tiles. Feeding is always now: nothing here schedules anything for later (D-087).
## Everything shown comes from Session.preview_feed() or preview_amount(); "Do it for me" applies
## preview.action through Session.apply(). Nothing here does sim math.

signal mixed(result: ActionResult, preview: FeedPreview)
## Mix was tapped and the feed is about to go to Session.apply(). The HUD holds the info line's weight from
## here to the feed's settle beat (D-086).
signal mix_started()
## Session.apply() refused the feed: the weight goes back to following the snapshot.
signal mix_refused()
## "By hand" (ux §24.1): UiRoot starts the hand feed with `plan` as its target (the hooch choice included).
signal by_hand(plan: FeedAction, flour_id: StringName, hydration_pct: float, amount_id: StringName)

const HOOCH: Array[StringName] = [&"pour_off", &"stir_in"]
const HOOCH_KEYS: Dictionary[StringName, StringName] = {&"pour_off": &"FEED_HOOCH_POUR", &"stir_in": &"FEED_HOOCH_STIR"}
## The amount block's label (D-087, game-copy).
const AMOUNT_LABEL_KEY: StringName = &"FEED_AMOUNT_QUESTION"
## The routine hint (D-090, game-copy): a once-a-day player is pointed at the heartiest amount.
const ROUTINE_HINT_KEY: StringName = &"FEED_ROUTINE_NOTE"
## ux §8.1: blocks 16 apart, tiles 6 apart, inline label column then 12 pt.
const BLOCK_GAP: int = 16
const TILE_GAP: int = 6
const LABEL_GAP: float = 12.0
## The largest text opens the sheet full height (D-062).
const FULL_AT_SCALE_PT: int = 24
## Between the two finishes, side by side or stacked.
const FINISH_GAP: int = 8

var preview: FeedPreview = null
## The selected amount id (Session.get_feed_amounts().ids()), or &"" when last time's feed matches none.
var amount: StringName = &""
var flour: StringName = &"white_bread"
var hooch: StringName = &"pour_off"
var hydration: StringName = &"standard"
var same_as_last: bool = true
## The onboarding B7 sheet: the amount tiles only, the tour amount preselected (ux §14.4).
var tour: bool = false
## One tile per amount, in the designer's order. Built on the first open, from the Session's list.
var amount_tiles: Dictionary[StringName, ChoiceTile] = {}
var flour_chips: Dictionary[StringName, ChoiceTile] = {}
var hooch_chips: Dictionary[StringName, ChoiceTile] = {}
var water_tiles: Dictionary[StringName, ChoiceTile] = {}
## D-087, D-092: the pinned result block's first line, the grams to keep and add (FEED_AMOUNT_LINE). The
## discard line left the sheet: "Keep 50 g" says it.
var amount_label: Label = null
var forecast_label: Label = null
var note_label: Label = null
## The primary finish (ux §24.1).
var by_hand_button: SdButton = null
## The secondary finish, today's Mix: the same node as done_button.
var do_it_for_me_button: SdButton = null
## The "Last time" option above the amount tiles (ux §24.1): shown only when the last feed's grams match no
## amount at any water preset, and then preselected. It and the tiles are one single-choice group.
var last_time_row: ChoiceTile = null
## The "Last time" option is offered this opening.
var last_time_offered: bool = false
## The "Last time" option is the choice (its water is part of the recipe, so the water row hides).
var last_time: bool = false
## The last By hand refusal's key (QA's driver prints it).
var last_refusal: StringName = &""

var _last: FeedAction = null
var _finish_row: BoxContainer = null
var _hooch_box: BoxContainer = null
var _flour_box: VBoxContainer = null
var _water_box: BoxContainer = null
var _amount_box: VBoxContainer = null
var _amount_row: GridContainer = null
var _hooch_label: Label = null
var _water_label: Label = null
var _same_row: HBoxContainer = null
var _same_label: Label = null
var _labels: Dictionary[StringName, Label] = {}
var _amount_group := ButtonGroup.new()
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
	done_key = &"FEED_BTN_DO_IT"
	done_primary = false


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
	# 2. Amount: the label above one tile per amount (D-087). The tiles come from the Session on open.
	_amount_box = VBoxContainer.new()
	_amount_box.name = "Amount"
	_amount_box.add_theme_constant_override(&"separation", 8)
	box.add_child(_amount_box)
	_amount_box.add_child(_label(AMOUNT_LABEL_KEY, &"SectionLabel"))
	last_time_row = ChoiceTile.new(&"last_time")
	last_time_row.name = "LastTime"
	last_time_row.button_group = _amount_group
	last_time_row.visible = false
	last_time_row.toggled.connect(func(on: bool) -> void:
		if on and not _syncing:
			_choose_last_time())
	_amount_box.add_child(last_time_row)
	_amount_row = _tile_row("AmountTiles")
	_amount_box.add_child(_amount_row)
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
	amount_label = _label(&"", &"BodyLabel")
	amount_label.name = "AmountLine"
	footer_box.add_child(amount_label)
	forecast_label = _label(&"", &"BodyLabel")
	forecast_label.name = "Forecast"
	footer_box.add_child(forecast_label)
	done_button.feedback_moment = &"mix"
	_build_finishes()
	_build_same_caption()


## ux §24.1: "Do it for me" (done_button, secondary) and "By hand" (primary) share the footer, side by side or
## stacked ("Do it for me" first either way).
func _build_finishes() -> void:
	var body: Node = done_button.get_parent()
	_finish_row = BoxContainer.new()
	_finish_row.name = "Finishes"
	_finish_row.add_theme_constant_override(&"separation", FINISH_GAP)
	body.add_child(_finish_row)
	body.move_child(_finish_row, done_button.get_index())
	done_button.reparent(_finish_row, false)
	done_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	do_it_for_me_button = done_button
	by_hand_button = SdButton.new(&"FEED_BTN_BY_HAND", SdButton.Variant.PRIMARY)
	by_hand_button.name = "ByHand"
	by_hand_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	by_hand_button.pressed.connect(_on_by_hand)
	_finish_row.add_child(by_hand_button)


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
	_ensure_amount_tiles()
	amount = session.amount_for(_last)
	same_as_last = not tour
	last_time_offered = not tour and not session.get_feed_amounts().matches_any(_last)
	last_time = last_time_offered
	if tour:
		amount = session.get_feed_amounts().tour_id
		flour = unlocked[0]
		hydration = &"standard"
		preview = session.preview_amount(amount, flour, hooch, FeedPlanner.HYDRATION_PRESETS[hydration])
	elif last_time:
		# mechanics §15.6: the last feed's own grams, preselected.
		amount = &""
		preview = session.preview_feed(_last_time_action())
	elif not is_exact_amount(_last, amount):
		# game-mechanics (D-087): a last feed that matches no tile opens on the nearest one, without the caption.
		preview = session.preview_amount(amount, flour, hooch, FeedPlanner.HYDRATION_PRESETS[hydration])
	elif _warm != null and _warm_key == _preview_key(_last):
		preview = _warm
	else:
		preview = session.preview_feed(_last.copy())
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
	if not is_exact_amount(last, session.amount_for(last)) or not session.get_feed_amounts().matches_any(last):
		return
	var key: String = _preview_key(last)
	if _warm != null and _warm_key == key:
		return
	_warm_key = key
	_warm = session.preview_feed(last.copy())


func _drop_warm(_snapshot: StarterSnapshot, _visuals: VisualParams) -> void:
	_warm = null


## The inputs of the opening preview: the last feed and the wall-clock minute (the forecast's window words
## read the time of day). Sim state changes drop the cache through state_changed.
func _preview_key(last: FeedAction) -> String:
	return "%s|%d" % [JSON.stringify(last.to_dict()), floori(session.now_unix() / 60.0)]


## True when `feed` is exactly what tile `id` gives at the feed's own flour and water (or no tile matched, so
## the last ratio is kept): the sheet then opens on the feed itself, so "feed like last time" applies it field
## by field (AC-05.3). False when the Session picked the nearest tile for a feed that matches none.
func is_exact_amount(feed: FeedAction, id: StringName) -> bool:
	if id == &"":
		return true
	var pct: float = FeedPlanner.HYDRATION_PRESETS[hydration_for(feed)]
	var tile: FeedAction = session.get_feed_amounts().action(id, feed.main_flour(), pct)
	return tile.ratio().distance_to(feed.ratio()) < 0.25


## The flours the player may pick now, in canonical order (progression §3).
func unlocked_flours() -> Array[StringName]:
	var out: Array[StringName] = []
	for f: StringName in SimConstants.FLOUR_IDS:
		if session == null or session.is_unlocked(f):
			out.append(f)
	if out.is_empty():
		out.append(&"white_bread")
	return out


## One tile per amount, in the designer's order (Session.get_feed_amounts().ids()). Rebuilt only when the
## list changes, so the open frame normally reuses the tiles.
func _ensure_amount_tiles() -> void:
	var ids: Array[StringName] = session.get_feed_amounts().ids()
	if ids == amount_tiles.keys():
		return
	for t: ChoiceTile in amount_tiles.values():
		_amount_row.remove_child(t)
		t.queue_free()
	amount_tiles.clear()
	for id: StringName in ids:
		var t: ChoiceTile = _tile(_amount_row, id, _amount_group, "Amount_")
		t.toggled.connect(func(on: bool) -> void:
			if on and not _syncing:
				_choose_amount(id))
		amount_tiles[id] = t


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


func _choose_amount(id: StringName) -> void:
	amount = id
	last_time = false
	_replan()


## The "Last time" option: the last feed's grams again, at the flour now picked.
func _choose_last_time() -> void:
	last_time = true
	amount = &""
	_replan()


## The last feed's own grams (keep, flour and water), with the flour and hooch now picked.
func _last_time_action() -> FeedAction:
	var a: FeedAction = _last.copy()
	var total: float = _last.flour_total_g()
	a.flour_g = {flour: total}
	a.hooch_choice = hooch
	return a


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


## A new preview for the current amount, flour and water. With no amount (last time's feed matched none) the
## last ratio is kept.
func _replan() -> void:
	var pct: float = FeedPlanner.HYDRATION_PRESETS[hydration]
	if last_time:
		preview = session.preview_feed(_last_time_action())
	elif amount != &"":
		preview = session.preview_amount(amount, flour, hooch, pct)
	else:
		var r: Vector2 = _last.ratio()
		var feed: FeedAction = FeedAction.from_ratio(r.x, r.y, flour, pct)
		feed.hooch_choice = hooch
		preview = session.preview_feed(feed)
	_refresh()


## An amount tile (D-087, game-copy): its title (FEED_AMOUNT_<ID>_TITLE) over its ratio, a value like the
## grams with no key. The grams themselves are in the pinned result block.
func _set_amount_texts(t: ChoiceTile, id: StringName, feed: FeedAction) -> void:
	t.set_texts(tr(StringName("FEED_AMOUNT_%s_TITLE" % Keys.up(id))), feed.ratio_text())


## The amount tiles' grid (the B7 coach rings it, ux §14.4).
func amount_row() -> GridContainer:
	return _amount_row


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
	if preview == null or amount_tiles.is_empty():
		return
	_syncing = true
	var pct: float = FeedPlanner.HYDRATION_PRESETS[hydration]
	var amounts: FeedAmounts = session.get_feed_amounts()
	for id: StringName in amount_tiles:
		# The selected tile shows the preview's own grams; the others the same amount at this flour and water.
		var feed: FeedAction = preview.action if id == amount and preview.action != null \
			else amounts.action(id, flour, pct)
		_set_amount_texts(amount_tiles[id], id, feed)
		amount_tiles[id].set_pressed_no_signal(id == amount)
		amount_tiles[id].queue_redraw()
	var unlocked: Array[StringName] = unlocked_flours()
	_flour_box.visible = not tour and unlocked.size() >= 2
	for f: StringName in flour_chips:
		flour_chips[f].visible = unlocked.has(f)
		flour_chips[f].set_pressed_no_signal(f == flour)
		flour_chips[f].queue_redraw()
	# ux §24.1: while "Last time" is the choice, its water is part of the recipe, so the water row hides.
	_water_box.visible = not tour and session != null and session.is_unlocked(&"hydration") and not last_time
	last_time_row.visible = last_time_offered
	if last_time_offered:
		last_time_row.set_texts(tr(&"FEED_LAST_TIME_TITLE"), _fmt(&"FEED_LAST_TIME_VALUE", {
			"keep_g": roundi(_last.kept_g), "flour_g": roundi(_last.flour_total_g()), "water_g": roundi(_last.water_g)}))
		last_time_row.set_pressed_no_signal(last_time)
		last_time_row.queue_redraw()
	for w: StringName in water_tiles:
		water_tiles[w].set_pressed_no_signal(w == hydration)
		water_tiles[w].queue_redraw()
	_hooch_box.visible = preview.hooch_step
	for h: StringName in hooch_chips:
		hooch_chips[h].set_pressed_no_signal(h == hooch)
		hooch_chips[h].queue_redraw()
	# D-090: a starter lighter than the amount to keep keeps all of it (Session's kept_g says so).
	amount_label.text = _fmt(&"FEED_AMOUNT_LINE", {"keep_g": preview.kept_g, "flour_g": preview.flour_g,
		"water_g": preview.water_g})
	forecast_label.visible = preview.window_key != &""
	if forecast_label.visible:
		forecast_label.text = _fmt(&"FORECAST_LINE", {"window": String(preview.window_key)})
	var note: StringName = note_key()
	note_label.visible = note != &""
	note_label.text = tr(note) if note != &"" else ""
	same_as_last = _matches_last()
	_same_row.visible = same_as_last
	done_button.disabled = preview.reason_key != &""
	by_hand_button.disabled = preview.reason_key != &""
	_syncing = false
	_relayout_inline.call_deferred()


## ux §8.1 note slot, one line at most: the refusal reason, the fit line, the early or rescue note, the
## routine hint, then the hooch note (only while the hooch row shows). The routine hint (D-090) comes from the
## preview: the once-a-day condition, and never for the heartiest amount (Session's rule, not the UI's).
func note_key() -> StringName:
	for k: StringName in [preview.reason_key, preview.fit_key, preview.note_key]:
		if k != &"":
			return k
	if preview.routine_hint:
		return ROUTINE_HINT_KEY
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


## "Do it for me": today's Mix, one plain tap (ux-design §8: never a hold).
func _on_done() -> void:
	if preview == null or session == null or _mixing:
		return
	_mixing = true
	var action: FeedAction = preview.action
	if preview.hooch_step:
		action.hooch_choice = hooch
	mix_started.emit()
	var result: ActionResult = session.apply(action)
	if result.ok:
		close()
		mixed.emit(result, preview)
	else:
		mix_refused.emit()
		_mixing = false
		note_label.visible = true
		note_label.text = tr(result.reason_key)


## "By hand" (ux §24.1): UiRoot starts the hand feed on this plan, or shows its refusal here (show_refusal()).
func _on_by_hand() -> void:
	if preview == null or session == null or _mixing or preview.action == null:
		return
	var plan: FeedAction = preview.action.copy()
	if preview.hooch_step:
		plan.hooch_choice = hooch
	var pct: float = plan.hydration_pct() if last_time else FeedPlanner.HYDRATION_PRESETS[hydration]
	by_hand.emit(plan, flour, pct, amount)


## The hand feed was refused (Session.begin_hand_feed()): the reason shows in the note line, the sheet stays.
func show_refusal(reason_key: StringName) -> void:
	last_refusal = reason_key
	note_label.visible = true
	note_label.text = tr(reason_key)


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
	_fit_columns(amount_tiles, width)
	_fit_columns(flour_chips, width)
	_place_caption(largest)
	_fit_finishes(width)


## ux §24.1: side by side when both labels fit half the width, else stacked.
func _fit_finishes(width: float) -> void:
	if _finish_row == null:
		return
	var half: float = (width - float(FINISH_GAP)) * 0.5
	var stack: bool = false
	for b: SdButton in [done_button, by_hand_button]:
		var font: Font = b.get_theme_font(&"font")
		var pt: int = b.get_theme_font_size(&"font_size")
		var box: StyleBox = b.get_theme_stylebox(&"normal")
		var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x if font != null else 0.0
		if ceilf(w + (box.get_minimum_size().x if box != null else 0.0)) > half:
			stack = true
	if _finish_row.vertical != stack:
		_finish_row.vertical = stack


## ux §8.1 (Phase 5): tile labels never ellipsize or shrink. A row breaks when a tile's longest word, measured,
## is wider than its equal share of the row. Flour's 4 tiles go 2 across first; any row then stacks, one
## full-width one-line tile per line (QA AC-24.2: "Tomorrow" is 111 pt at 150%, the SE's tile is 108).
## The amount row never splits 2 + 1, so it still reads from least to most.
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
