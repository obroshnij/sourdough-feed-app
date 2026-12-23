extends SliceUiCase
## Phase 8 share preview and card (ux §26.4, §26.4.1, architecture §18.2, D-128): the preview opens on the live card
## only, asks T2's ShareCapture for a fresh picture and drops an answer for an older request, keeps Share disabled
## until the card is drawn, fails after 5 s with no picture, writes the JPEG to the share cache and hands it to iOS,
## shows SHARE_FAILED when the hand-off fails (the desktop stand-in always does), closes with a toast when the share
## completed, stays put when it was canceled, and closes when the card goes away. The honest card and the moldy lock.
## The UI is mounted alone here (no ShareCapture), so the tests answer jar_picture_requested themselves. Owner: T3b.


## Plays iOS's share sheet: share_image() opens it; the test plays its close with share_finished. NativeBridge only
## takes files under OS.get_cache_dir(), and these tests write under user://, so the path check is left out here.
class ShareOkBridge:
	extends NativeBridge

	var paths: PackedStringArray = []

	func share_image(path: String) -> Error:
		paths.append(path)
		_sharing = true
		return OK


var _cache_dir: String = ""


## The base's Bus recorder handles signals of up to 2 arguments; jar_picture_requested has 3. This file emits it,
## so its recorder link is dropped here (slice_ui_case.gd is shared by T3a and T3b).
func before_each() -> void:
	await super()
	var bus: Node = tree.root.get_node_or_null(^"Bus")
	for link: Array in _links.duplicate():
		if link[1] == &"jar_picture_requested" and bus != null and bus.is_connected(link[1], link[2]):
			bus.disconnect(link[1], link[2])
			_links.erase(link)


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


func _boot_share(fixture: String) -> void:
	await boot(fixture)
	_cache_dir = "%s/share_cache_%d/share" % [TMP, Time.get_ticks_usec()]
	session.share_cache_dir_override = _cache_dir


## The jar picture T2 would send: the card size, flat backdrop color (as ShareCapture does headless).
func _jar_image() -> Image:
	var img: Image = Image.create_empty(ShareCardView.PX.x, ShareCardView.PX.y, false, Image.FORMAT_RGB8)
	img.fill(ShareCapture.CARD_COLOR)
	return img


func _open() -> ShareSheet:
	check(ui.open_share(), "the preview opens")
	await wait(0.45)
	return ui.share_sheet


func _answer(sheet: ShareSheet, id: int = -1) -> void:
	_bus().emit_signal(&"jar_picture_ready", sheet.request_id if id < 0 else id, _jar_image())
	await H.settle(tree, 3)


func _wait_phase_not(sheet: ShareSheet, phase: ShareSheet.Phase) -> void:
	for i: int in 120:
		if sheet.phase != phase:
			return
		await tree.process_frame


# ------------------------------------------------------------------ opening and the picture
func test_preview_opens_on_the_live_card_and_waits_for_the_picture() -> void:
	await _boot_share("active")
	check_eq(ui.share_state(), &"enabled", "a living starter can share")
	var sheet: ShareSheet = await _open()
	check(sheet.is_open(), "the preview is open")
	check_eq(ui.sheets.current_id(), &"share", "it is the current sheet")
	var card: ShareCardData = session.share_card()
	check_eq(sheet.title_label.text, tr(&"SHARE_TITLE").format({"name": card.name}), "titled Share {name}")
	check_eq(sheet.phase, ShareSheet.Phase.WAITING, "waiting for the jar picture")
	check(sheet.done_button.disabled, "Share is disabled until the card is ready")
	check(sheet.request_id > 0, "a picture was requested")
	check(not sheet.failed_label.is_visible_in_tree(), "no failure line yet")
	var r: Rect2 = sheet.frame.get_global_rect()
	check(absf(r.size.y / r.size.x - 1.25) < 0.01, "the card frame is 4:5 (%s)" % r.size)
	check(r.size.x >= 300.0, "the card is wide on the 390 pt phone (%s)" % r.size)
	await _answer(sheet)
	check_eq(sheet.phase, ShareSheet.Phase.READY, "the card is ready")
	check(not sheet.done_button.disabled, "Share is enabled")
	check(sheet.card_image != null and sheet.card_image.get_size() == ShareCardView.PX, "the card is 1080 x 1350")
	check(sheet.preview.texture != null, "the preview shows the card")
	check(not sheet.honest_row.visible, "no honest note on a healthy card")


func test_an_answer_for_an_older_request_is_dropped() -> void:
	await _boot_share("active")
	var sheet: ShareSheet = await _open()
	await _answer(sheet, sheet.request_id - 1)
	check_eq(sheet.phase, ShareSheet.Phase.WAITING, "an old id changes nothing")
	check(sheet.done_button.disabled, "Share stays disabled")
	ui.sheets.close_current()
	await wait(0.4)
	var id: int = sheet.request_id
	_bus().emit_signal(&"jar_picture_ready", id, _jar_image())
	await H.settle(tree, 2)
	check(sheet.card_image == null, "an answer after closing is dropped")


func test_the_ring_after_600_ms_and_the_5_s_timeout() -> void:
	await _boot_share("active")
	var sheet: ShareSheet = await _open()
	check(not sheet.ring.visible, "no ring at first")
	sheet._requested_ms = Time.get_ticks_msec() - 700
	await H.settle(tree, 2)
	check(sheet.ring.visible, "the ring shows after 600 ms")
	sheet._requested_ms = Time.get_ticks_msec() - 5100
	await H.settle(tree, 2)
	check_eq(sheet.phase, ShareSheet.Phase.NO_PICTURE, "no picture in 5 s")
	check(not sheet.ring.visible, "the ring stops")
	check(sheet.failed_label.is_visible_in_tree(), "the failure line shows")
	check_eq(sheet.failed_label.text, tr(&"SHARE_FAILED"), "it says SHARE_FAILED")
	check(not sheet.done_button.disabled, "Share is the retry")
	var before: int = sheet.request_id
	sheet.done_button.pressed.emit()
	await H.settle(tree, 2)
	check_eq(sheet.request_id, before + 1, "a tap asks for a new picture")
	check_eq(sheet.phase, ShareSheet.Phase.WAITING, "waiting again")
	check(not sheet.failed_label.is_visible_in_tree(), "the line goes on the next tap")
	await _answer(sheet)
	check_eq(sheet.phase, ShareSheet.Phase.READY, "the new picture makes the card")


# ------------------------------------------------------------------ sharing
func test_desktop_share_writes_the_jpeg_and_shows_the_failure() -> void:
	await _boot_share("active")
	var sheet: ShareSheet = await _open()
	await _answer(sheet)
	sheet.done_button.pressed.emit()
	await _wait_phase_not(sheet, ShareSheet.Phase.ENCODING)
	await H.settle(tree, 2)
	var path: String = _cache_dir.path_join(ShareSheet.CARD_FILE)
	check_eq(sheet.last_path, path, "the card goes to <cache>/share/card.jpg")
	check(FileAccess.file_exists(path), "the JPEG was written")
	var back := Image.new()
	check_eq(back.load(path), OK, "the JPEG loads")
	check_eq(back.get_size(), ShareCardView.PX, "1080 x 1350")
	check(sheet.is_open(), "the stand-in's false keeps the preview open")
	check(sheet.failed_label.is_visible_in_tree(), "SHARE_FAILED shows above Share")
	check(sheet.failed_label.get_global_rect().end.y <= sheet.done_button.get_global_rect().position.y + 0.5,
		"the line sits above the button")
	check(not sheet.done_button.disabled, "Share stays enabled as the retry")
	check(not ui.toast.is_shown(), "no done toast")
	sheet.done_button.pressed.emit()
	check(not sheet.failed_label.visible, "the line goes on the next tap")
	await _wait_phase_not(sheet, ShareSheet.Phase.ENCODING)
	check(sheet.failed_label.is_visible_in_tree(), "and comes back when it fails again")


func test_completed_closes_with_the_toast_and_canceled_stays() -> void:
	await _boot_share("active")
	var bridge := ShareOkBridge.new()
	var backend: NativeBridgeBackend = bridge.backend
	session.use_native_bridge(bridge)
	var sheet: ShareSheet = await _open()
	await _answer(sheet)
	sheet.done_button.pressed.emit()
	await _wait_phase_not(sheet, ShareSheet.Phase.ENCODING)
	check_eq(sheet.phase, ShareSheet.Phase.SHARING, "handed to iOS")
	check_eq(bridge.paths, PackedStringArray([_cache_dir.path_join(ShareSheet.CARD_FILE)]), "the JPEG's path")
	check(sheet.done_button.disabled, "no second tap while iOS's sheet is up")
	backend.share_finished.emit(false)
	await H.settle(tree, 2)
	check(sheet.is_open(), "canceled: back on the preview")
	check(not sheet.done_button.disabled and not sheet.failed_label.is_visible_in_tree(), "canceled: nothing else")
	check(not ui.toast.is_shown(), "canceled: no toast")
	sheet.done_button.pressed.emit()
	await _wait_phase_not(sheet, ShareSheet.Phase.ENCODING)
	backend.share_finished.emit(true)
	await wait(0.45)
	check(not sheet.is_open(), "completed: the preview closes")
	check(ui.toast.is_shown(), "completed: a toast")
	check_eq(ui.toast.label.text, tr(&"SHARE_DONE_TOAST"), "it says SHARE_DONE_TOAST")
	check(session.get_settings().last_share_unix > 0, "the Session stored the share")


# ------------------------------------------------------------------ live state
func test_the_preview_closes_when_the_card_goes_away() -> void:
	await _boot_share("active")
	var sheet: ShareSheet = await _open()
	await _answer(sheet)
	var r: ActionResult = session.apply(DiscardStarterAction.to_empty_jar(DiscardStarterAction.CAUSE_RETIRED))
	check(r.ok, "the starter is retired")
	await wait(0.45)
	check(not sheet.is_open(), "no card, no preview")
	check_eq(ui.share_state(), &"hidden", "the empty jar has no share")
	check(not ui.open_share(), "and it can't open")


func test_moldy_is_locked_with_the_reason() -> void:
	await _boot_share("moldy")
	check_eq(ui.share_state(), &"locked", "moldy locks share")
	check(not ui.open_share(), "nothing opens")
	await H.settle(tree, 2)
	check(not ui.share_sheet.is_open(), "the preview is closed")
	check(ui.toast.is_shown(), "a reason toast")
	check_eq(ui.toast.label.text, tr(&"SHARE_REASON_MOLD"), "it says SHARE_REASON_MOLD")
	check(tr(&"SHARE_REASON_MOLD").to_lower().contains("discard"), "the reason says discard (ux §26.4)")


func test_the_attention_sheet_wins() -> void:
	await _boot_share("active")
	ui.presenter.queue.append(event(&"mold_suspected", &"attention", 990001))
	check(not ui.open_share(), "the preview never opens before an attention sheet")
	ui.presenter.queue.clear()


# ------------------------------------------------------------------ the card
func test_the_card_slots() -> void:
	await _boot_share("active")
	var sheet: ShareSheet = await _open()
	await _answer(sheet)
	var v: ShareCardView = sheet.card_view
	var c: ShareCardData = sheet.card
	check_eq(v.name_label.text, c.name, "the name")
	check(v.line_label.text.ends_with(Keys.format(&"CARD_SINCE", {"start_unix": c.born_unix},
		session.local_utc_offset_s())), "the line ends with since {date} (%s)" % v.line_label.text)
	if c.stage_key() != &"":
		check(v.line_label.text.begins_with(tr(c.stage_key()) + ShareCardView.JOIN), "the stage word leads the line")
	check(v.sticker.visible and v.day_label.uppercase, "the Day sticker, uppercase by the label")
	check_eq(v.day_label.text, tr(&"CARD_DAY_BADGE"), "the catalog's Day")
	check_eq(v.numeral_label.text, str(c.day_number), "the day numeral")
	check_eq(v.status_pill.text, tr(Keys.status_word(c.state_id, c.dormant_cause)), "the status word")
	check(v.status_pill.icon != null, "the status icon too (rule 7)")
	var rows: Array[PackedStringArray] = ShareCardView.tile_texts(c)
	var tile_count: int = 0
	for child: Node in v.tiles.get_children():
		if child is VBoxContainer:
			tile_count += 1
	check_eq(tile_count, rows.size(), "one tile per stat with data")
	check_eq(v.wordmark.text, tr(&"CARD_WORDMARK"), "the wordmark")
	var pt := Rect2(Vector2.ZERO, Vector2(ShareCardView.PT))
	for n: Control in [v.name_label, v.line_label, v.sticker, v.status_pill, v.panel, v.wordmark] as Array[Control]:
		check(pt.encloses(Rect2(n.position, n.size)), "%s stays on the card (%s)" % [n.name, Rect2(n.position, n.size)])
	check(Rect2(v.name_label.position, v.name_label.size).end.x <= v.sticker.position.x, "the name stops before the sticker")
	check(v.status_pill.position.y + v.status_pill.size.y <= v.panel.position.y, "the pill sits above the stats")
	check(v.panel.position.y + v.panel.size.y <= v.wordmark.position.y + 2.0, "the stats sit above the wordmark")


func test_tile_rules_and_the_round_day_ribbon() -> void:
	var c := ShareCardData.new()
	c.name = "Bramble"
	c.day_number = 7
	c.state_id = &"active"
	c.maturity_stage = &"young"
	c.best_rise = 2.43
	c.last_ratio_text = "1:2:2"
	c.last_flours = [&"rye", &"whole_wheat"] as Array[StringName]
	c.location = &"counter"
	c.temperature_c = 22.6
	c.round_day = true
	var rows: Array[PackedStringArray] = ShareCardView.tile_texts(c)
	check_eq(rows.size(), 3, "three tiles with data")
	check_eq(rows[0][0], "2.4×", "the tallest rise, one decimal")
	check_eq(rows[0][1], tr(&"MEMORIAL_STAT_BEST"), "its label")
	check_eq(rows[1][0], "1:2:2 · " + tr(&"FLOUR_SHORT_BLEND"), "two flours make a blend")
	check_eq(rows[2][0], tr(&"PLACE_TEMP_C").format({"temp": 23}), "the place's temperature, rounded")
	check_eq(rows[2][1], tr(Keys.location(&"counter")), "labeled with the place")
	check_eq(ShareCardView.ribbon_key(c), &"CARD_RIBBON_7", "day 7's ribbon")
	c.last_flours = [&"rye"] as Array[StringName]
	check_eq(ShareCardView.tile_texts(c)[1][0], "1:2:2 · " + tr(&"FLOUR_SHORT_RYE"), "one flour by name")
	c.best_rise = 0.0
	c.last_ratio_text = ""
	check_eq(ShareCardView.tile_texts(c).size(), 1, "tiles with no data are left out")
	c.honest = true
	c.best_rise = 2.0
	check_eq(ShareCardView.tile_texts(c).size(), 1, "the honest card has no tallest rise")
	check_eq(ShareCardView.ribbon_key(c), &"", "and no ribbon")


func test_the_honest_card() -> void:
	await _boot_share("unhealthy")
	var c: ShareCardData = session.share_card()
	check(c != null and c.honest, "unhealthy shares the honest card")
	var sheet: ShareSheet = await _open()
	await _answer(sheet)
	check(sheet.honest_row.visible, "the note under the card")
	check_eq(sheet.honest_label.text, tr(&"SHARE_NOTE_HONEST").format({"name": c.name}), "SHARE_NOTE_HONEST")
	check(sheet.honest_icon.texture != null, "with the care icon")
	var v: ShareCardView = sheet.card_view
	check(not v.sticker.visible and not v.ribbon.visible, "no sticker or ribbon")
	check(v.line_label.text.begins_with(tr(&"INFO_AGE").format({"day": c.day_number})), "Day N leads the line")
	check_eq(v.status_pill.text, tr(&"STATUS_UNHEALTHY_WORD"), "the HUD's own word: At risk")
	for row: PackedStringArray in ShareCardView.tile_texts(c):
		check(row[1] != tr(&"MEMORIAL_STAT_BEST"), "no tallest rise tile")
	var r: Rect2 = sheet.frame.get_global_rect()
	check(sheet.honest_row.get_global_rect().position.y >= r.end.y, "the note sits under the card")
