extends SliceUiCase
## Phase 4 sheets (ux-design §3, §8.1, §8.2, §10, §13, D-062): the jar band and HUD tuck, the compact feed
## sheet with every option unlocked, the five places with the proofing-box dial, the five inspect chips and
## "What it means". Everything is unlocked through the skip path's AdoptStarterAction (progression §3).


## A first launch named on the skip path: every P0 and P1 option is open, the starter is at its peak.
func _boot_unlocked(device: String = "iphone_17e_390x844") -> void:
	await boot_new(device)
	await wait(0.3)
	# The tour itself is tested in test_onboarding.gd; here it ends at once.
	ui.onboarding.finish()
	ui.flow_sheet.close()
	var r: ActionResult = session.apply(AdoptStarterAction.new("Bramble", &"skip"))
	check(r.ok, "adopted on the skip path")
	await H.settle(tree, 3)


func _open(id: StringName) -> Sheet:
	ui.open_sheet(id)
	var s: Sheet = ui.sheets.sheet(id)
	await wait(0.4)
	return s


func test_jar_band_and_hud_tuck() -> void:
	await _boot_unlocked()
	var s: Sheet = await _open(&"environment")
	check(ui.hud.is_tucked(), "the HUD plate tucks away while a sheet is open (ux §3)")
	var region: Rect2 = ui.jar_region()
	check_close(region.position.y, 47.0 + 8.0, 0.0, 0.51, "the band starts at safe top + 8")
	check_close(region.end.y, s.open_top(), 0.0, 0.51, "and ends at the sheet's top edge")
	check(region.size.y >= 160.0 - 0.51, "at least 160 pt of jar stays visible (D-062)")
	s.close()
	await wait(0.4)
	check(not ui.hud.is_tucked(), "the HUD comes back when the sheet closes")
	check_close(ui.jar_region().position.y, ui.hud.plate_bottom(), 0.0, 0.51, "the region goes back under the plate")


func test_compact_feed_sheet_everything_unlocked() -> void:
	await _boot_unlocked()
	var sheet: FeedSheet = await _open(&"feed") as FeedSheet
	check(sheet.is_open(), "Feed opens")
	var visible_flours: int = 0
	for f: StringName in sheet.flour_chips:
		if sheet.flour_chips[f].visible:
			visible_flours += 1
	check_eq(visible_flours, 4, "all 4 flours once unlocked")
	check((sheet.content.get_node(^"Water") as Control).visible, "the Water row once hydration is unlocked")
	check(sheet.sheet_height() <= sheet.max_height() + 0.5, "under the jar band's cap")
	check(not sheet.is_scrolling(), "everything fits above the fold on 390 x 844 at 100% (ux §8.1)")
	check(sheet.amount_label.get_parent() == sheet.footer_box, "the result block is pinned in the footer")
	# Tiles in a row share one width and one height, and selecting one never changes its size.
	var tiles: Array[ChoiceTile] = []
	for id: StringName in sheet.amount_tiles:
		tiles.append(sheet.amount_tiles[id])
	check_eq(tiles.size(), session.get_feed_amounts().ids().size(), "one tile per amount")
	var w: float = tiles[0].size.x
	for t: ChoiceTile in tiles:
		check_close(t.size.x, w, 0.0, 1.0, "%s tile is equal width" % t.name)
		check(t.size.y >= 44.0 - 0.5, "%s tile is at least 44 tall" % t.name)
		check(t.text_fits(), "%s title fits without ellipsis" % t.name)
	var other: StringName = _other_amount(sheet)
	var before: Vector2 = sheet.amount_tiles[other].size
	sheet.amount_tiles[other].button_pressed = true
	await H.settle(tree, 3)
	check_eq(sheet.amount_tiles[other].size, before, "a tile's size never changes when selected")
	check_eq(sheet.amount, other, "the tap picks the amount")
	# Water: Stiff plans a 60% feed through Session.preview_amount (OD-25).
	sheet.water_tiles[&"stiff"].button_pressed = true
	await H.settle(tree, 2)
	# D-090's whole grams: Hearty at 60% is 17/85/50, which is 58.8%.
	check_close(sheet.preview.action.hydration_pct(), 60.0, 0.0, 1.5, "Stiff plans about 60% hydration")
	check_eq(sheet.preview.reason_key, &"", "and the 60% feed is not refused")
	sheet.done_button.pressed.emit()
	await wait(0.5)
	check(session.get_history().real_feeds >= 1, "Mix feeds")
	check(heard(&"feedback").has(&"mix"), "Mix sends the mix feedback moment (ux §15)")


func test_same_as_last_caption_follows_the_choices() -> void:
	await _boot_unlocked()
	var sheet: FeedSheet = await _open(&"feed") as FeedSheet
	sheet.done_button.pressed.emit()
	await wait(1.0)
	ui.card.dismiss(true)
	sheet = await _open(&"feed") as FeedSheet
	check(sheet.same_as_last, "a second feed opens on last time's choices, with the caption")
	var first: StringName = sheet.amount
	check(first != &"", "last time's amount is selected")
	var other: StringName = _other_amount(sheet)
	sheet.amount_tiles[other].button_pressed = true
	await H.settle(tree, 2)
	check(not sheet.same_as_last, "changing a choice hides it")
	sheet.amount_tiles[first].button_pressed = true
	await H.settle(tree, 2)
	check(sheet.same_as_last, "changing it back brings it back (ux §8.2)")


func test_feed_sheet_full_at_largest_text() -> void:
	await _boot_unlocked()
	ui.set_text_scale(1.5)
	await H.settle(tree, 2)
	var sheet: FeedSheet = await _open(&"feed") as FeedSheet
	check_eq(sheet.height_kind, Sheet.Height.FULL, "the feed sheet opens full height at Largest (D-062)")
	check((sheet.content.get_node(^"Water") as BoxContainer).vertical, "at 150% every label goes above its row")
	ui.set_text_scale(1.0)


## AC-23.2: a sheet's slide and the card's fade report busy to the idle frame cap, then stop.
func test_ui_tweens_report_busy_to_the_frame_cap() -> void:
	UiMotion.reduce = false
	await _boot_unlocked()
	await wait(0.6)
	bus_heard.clear()
	ui.open_sheet(&"environment")
	await H.settle(tree, 2)
	check(ui.is_animating(), "the sheet's open animation counts as busy")
	check(heard(&"interaction_started").size() >= 1, "Bus.interaction_started while it runs")
	await wait(0.6)
	check(not ui.is_animating(), "settled")
	check(heard(&"interaction_ended").size() >= 1, "Bus.interaction_ended once it stops")
	session._on_interaction_ended()
	ui.sheets.close_current()
	await H.settle(tree, 2)
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "the cap stays at 60 while the close animation runs")
	await wait(0.6)
	ui.card.present(&"notice", "", "x", "", [], true)
	await H.settle(tree, 2)
	check(ui.card.is_animating() and ui.is_animating(), "a card's fade counts too")


static func _readout(check_id: StringName, cause: StringName, primary: StringName, value: float) -> SmellReadout:
	var r := SmellReadout.new()
	r.check = check_id
	r.faint_cause = cause
	r.primary = primary
	if primary != &"":
		r.intensities[primary] = value
	return r


## D-060, spec v1.1 §13.1: faint picks the cold or mild set and offers the line and the button; musty gets
## the button only, never "Hard to say"; a clear smell gets neither.
func test_smell_check_drives_the_card() -> void:
	var cold: SmellCardText = SmellCardText.build(_readout(&"faint", &"cold", &"wet_flour", 0.2), false, 0, 1)
	check(str(cold.body_key).begins_with("SMELL_FAINT_") and not str(cold.body_key).contains("MILD"), "cold: the cold lines")
	check_eq(cold.meaning_key, &"SMELL_FAINT_MEANING", "cold meaning")
	check(cold.try_inspect_line and cold.inspect_button, "faint: the line and the button")
	var mild: SmellCardText = SmellCardText.build(_readout(&"faint", &"mild", &"wet_flour", 0.2), false, 1, 1)
	check(str(mild.body_key).begins_with("SMELL_FAINT_MILD_"), "mild: SMELL_FAINT_MILD_*")
	check_eq(mild.meaning_key, &"SMELL_FAINT_MILD_MEANING", "mild meaning")
	var musty: SmellCardText = SmellCardText.build(_readout(&"musty", &"", &"musty", 0.4), false, 0, 9)
	check(musty.inspect_button and not musty.try_inspect_line, "musty: the Inspect button only")
	check(not musty.meaning_hidden, "and its meaning never fades")
	var clear: SmellCardText = SmellCardText.build(_readout(&"", &"", &"yogurt", 0.6), false, 0, 1)
	check(not clear.inspect_button and not clear.try_inspect_line, "a clear smell: neither")
	for k: StringName in [cold.body_key, cold.meaning_key, mild.body_key, mild.meaning_key, &"SMELL_TRY_INSPECT", &"SMELL_TRY_INSPECT_BTN"]:
		check(tr(k) != String(k), "%s is in the catalog" % k)


func test_faint_smell_inspect_button_opens_the_surface() -> void:
	await boot("active")
	# The card for a cold faint readout (the readout-to-card rule is test_smell_check_drives_the_card).
	ui._present_smell(SmellCardText.build(_readout(&"faint", &"cold", &"wet_flour", 0.2), false, 0, 1), false)
	await wait(0.3)
	var look: Button = ui.card.buttons.get_node_or_null(^"TryInspect") as Button
	check(look != null, "a faint smell offers Inspect")
	if look == null:
		return
	check(ui.card.body_label.text.ends_with(tr(&"SMELL_TRY_INSPECT")), "and the 'Hard to say' line last")
	look.pressed.emit()
	await wait(0.4)
	check(ui.inspect_sheet.is_open() and ui.inspect_sheet.current_kind == &"surface", "straight to the surface result")


## ux §14.3: the Phase 4 rows save through the Session. D-081: no Sound or Volume row, the phone controls both.
func test_settings_time_lapse_and_no_sound_rows() -> void:
	await _boot_unlocked()
	var sheet: SettingsSheet = await _open(&"settings") as SettingsSheet
	var store: SettingsStore = session.get_settings()
	check(sheet.time_lapse_row.button_pressed, "Time-lapse defaults on")
	check(not ("sound_row" in sheet) and not ("volume_slider" in sheet), "the sheet has no Sound or Volume row (D-081)")
	check(sheet.find_children("*", "HSlider", true, false).is_empty(), "and no slider")
	sheet.time_lapse_row.button_pressed = false
	sheet.time_lapse_row.pressed.emit()
	await H.settle(tree, 2)
	check(not store.show_time_lapse, "Time-lapse on return off is saved")
	check(heard(&"feedback").has(&"toggle_off"), "the toggle sends toggle_off")
	check(not heard(&"feedback").has(&"preview"), "nothing sends the old volume preview")


## ux §14.1 and §14.2: the starter card, Rename replacing the journal's content, OD-22's merged rows.
func test_journal_card_rename_and_merge() -> void:
	await _boot_unlocked()
	check(session.apply(session.last_feed_action()).ok, "a feed, so the journal has lines")
	await wait(0.2)
	var sheet: JournalSheet = await _open(&"journal") as JournalSheet
	check(sheet.content.get_node_or_null(^"StarterCard") != null, "the starter card on top")
	check_eq(sheet.starter_name_label.text, "Bramble", "with the name")
	check(sheet.trait_row == null, "no trait row before the reveal, never a placeholder")
	var rows_before: int = sheet.rows
	session.journal_appended.emit(session.get_journal().back())
	await H.settle(tree, 2)
	check_eq(sheet.rows, rows_before, "a repeated uid replaces its row (OD-22)")
	var size_before: int = session.get_journal().size()
	sheet.show_rename()
	await H.settle(tree, 2)
	check_eq(sheet.page, &"rename", "Rename replaces the journal's content")
	check_eq(sheet.rename_field.text, "Bramble", "prefilled with the current name")
	check_eq(sheet.rename_field.max_length, 16, "16 characters at most (D-063)")
	sheet.done_button.pressed.emit()
	await H.settle(tree, 2)
	check_eq(session.get_journal().size(), size_before, "unchanged: nothing written")
	check_eq(sheet.page, &"journal", "and back to the journal")
	sheet.show_rename()
	sheet.rename_field.text = "  Crumb  "
	sheet.done_button.pressed.emit()
	await H.settle(tree, 2)
	check_eq(session.get_starter().name, "Crumb", "RenameAction, trimmed")
	check_eq(sheet.starter_name_label.text, "Crumb", "the card shows the new name")
	check(heard(&"feedback").has(&"name"), "with the name moment")


func test_trait_reveal_toast_uses_the_trait_line() -> void:
	await _boot_unlocked()
	var e: SimEvent = event(&"trait_revealed", &"info", 9901)
	e.payload = {"trait": "patient"}
	ui._present_event_toast(e)
	await H.settle(tree, 2)
	check_eq(ui.toast.label.text, session.format_text(&"TRAIT_PATIENT_REVEAL_TOAST", {"name": "Bramble"}),
		"the trait's own reveal line, with the name")
	check(heard(&"event_presented").has([&"trait_revealed", &"info"]), "event_presented tells the view it's on screen")


## ux §14.5, D-047, D-059: Discard commits an empty jar; "Not today" shows its card and locks; "Start again"
## then "Pick for me" is 2 taps to a new starter.
func test_empty_jar_screen() -> void:
	await boot("moldy")
	var flow: FlowSheet = ui.flow_sheet
	flow.start_discard()
	await wait(0.3)
	flow._secondary.pressed.emit()
	await wait(0.2)
	check(session.is_jar_empty(), "'Discard' empties the jar at once")
	check(heard(&"feedback").has(&"discard"), "with the discard moment")
	flow.done_button.pressed.emit()
	await wait(0.2)
	check_eq(flow.page, &"restart", "memorial, then the restart page")
	flow._secondary.pressed.emit()
	await wait(0.5)
	check(not flow.is_open(), "'Not today' closes the flow")
	check_eq(ui.hud.variant, &"empty", "the empty HUD variant")
	check(ui.card.is_shown() and ui.card.kind == &"empty" and not ui.card.dismissable, "a card that can't be dismissed")
	for id: StringName in [&"feed", &"smell", &"inspect", &"environment"]:
		check_eq(ui.hud.bar_button(id).locked_reason_key, &"REASON_EMPTY_JAR", "%s is locked" % id)
	check_eq(ui.hud.bar_button(&"journal").locked_reason_key, &"", "Journal works")
	await tap_action(&"smell")
	check_eq(ui.toast.label.text, tr(&"REASON_EMPTY_JAR"), "a locked tap shows the reason")
	(ui.card.buttons.get_node(^"StartAgain") as Button).pressed.emit()
	await wait(0.3)
	check(flow.is_open() and flow.page == &"naming" and flow._secondary.visible, "naming with 'Pick for me'")
	var pick: String = flow._suggestion()
	flow._secondary.pressed.emit()
	await wait(0.4)
	check(not session.is_jar_empty(), "StartAgainAction: a new starter")
	check_eq(session.get_starter().name, pick, "named in one tap")
	check_eq(ui.hud.variant, &"normal", "the HUD returns to normal")
	check(not ui.card.is_shown(), "the empty card is gone")


func test_five_places_and_the_warmth_dial() -> void:
	await _boot_unlocked()
	var sheet: PlaceSheet = await _open(&"environment") as PlaceSheet
	var shown: Array[StringName] = []
	for p: StringName in sheet.cards:
		if sheet.cards[p].visible:
			shown.append(p)
	check_eq(shown.size(), 5, "all five places once unlocked")
	check_eq(shown, PlaceSheet.places_by_warmth(), "coolest first")
	var dial_place: StringName = shown[4]
	check(PlaceSheet.has_dial(dial_place), "the warmest has the dial")
	var h0: float = sheet.sheet_height()
	var regions_before: int = heard(&"jar_region_changed").size()
	sheet.cards[dial_place].button_pressed = true
	await wait(0.5)
	check_eq(session.get_environment().location, dial_place, "a tap applies at once")
	check((sheet.content.get_node(^"Dial") as Control).visible, "the Warmth row shows while it's selected")
	check(sheet.sheet_height() > h0 + 1.0, "the fit sheet grows for the dial")
	check(heard(&"jar_region_changed").size() > regions_before, "and jar_region_changed is sent again (ux §3)")
	check_close(ui.jar_region().end.y, sheet.open_top(), 0.0, 0.51, "to the new top edge")
	var start: int = sheet.dial_value
	sheet.dial.plus.button_down.emit()
	sheet.dial.plus.button_up.emit()
	sheet.dial.plus.button_down.emit()
	sheet.dial.plus.button_up.emit()
	check_eq(sheet.cards[dial_place].detail_text, tr(&"PLACE_TEMP_C").format({"temp": str(start + 2)}),
		"the card shows the dial's value at once")
	await wait(0.2)
	check_close(session.get_environment().temperature_c, float(start + 2), 0.0, 0.01,
		"the value applies after the last step, as one action")
	check(heard(&"feedback").has(&"tick"), "each step ticks (ux §15)")


func test_inspect_five_chips_and_what_it_means() -> void:
	await _boot_unlocked()
	var sheet: InspectSheet = await _open(&"inspect") as InspectSheet
	var shown: int = 0
	for k: StringName in sheet.chips:
		if sheet.chips[k].visible:
			shown += 1
	check_eq(shown, 5, "five chips once consistency and development are unlocked")
	check(sheet.sheet_height() >= 844.0 * 0.42 - 0.5, "at least 42%")
	check(not sheet.is_scrolling(), "the grid fits without scrolling")
	var h_grid: float = sheet.sheet_height()
	# Four views of the same reading: the fourth hides the meaning behind "What it means".
	for i: int in 4:
		sheet.show_grid()
		sheet.chips[&"height"].pressed.emit()
		await wait(0.3)
	check_close(sheet.sheet_height(), h_grid, 0.0, 0.51, "the result keeps the grid's height")
	if sheet.readout.is_warning:
		check(not sheet.meaning_button.visible, "never on a warning line")
	else:
		check(sheet.meaning_button.visible, "after 3 views the meaning is one tap away (ux §10)")
		sheet.meaning_button.pressed.emit()
		await H.settle(tree, 2)
		check(not sheet.meaning_button.visible, "the button hides on tap")
		var mean: Label = sheet.content.get_node(^"Result").get_child(3) as Label
		check(mean.visible and mean.text == session.format_text(sheet.readout.meaning_key), "and the meaning shows")
		sheet.show_grid()
		sheet.chips[&"height"].pressed.emit()
		await wait(0.3)
		check(sheet.meaning_button.visible, "coming back shows the button again")
	sheet.close()
	await wait(0.3)


## An amount other than the selected one: the last in the designer's order, or the first if that's selected.
func _other_amount(sheet: FeedSheet) -> StringName:
	var ids: Array[StringName] = session.get_feed_amounts().ids()
	return ids.back() if ids.back() != sheet.amount else ids.front()
