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
	check(sheet.discard_label.get_parent() == sheet.footer_box, "the result block is pinned in the footer")
	# Tiles in a row share one width and one height, and selecting one never changes its size.
	var tiles: Array[ChoiceTile] = []
	for a: StringName in FeedSheet.ANSWERS:
		tiles.append(sheet.rows[a])
	var w: float = tiles[0].size.x
	for t: ChoiceTile in tiles:
		check_close(t.size.x, w, 0.0, 1.0, "%s tile is equal width" % t.name)
		check(t.size.y >= 44.0 - 0.5, "%s tile is at least 44 tall" % t.name)
		check(t.text_fits(), "%s title fits without ellipsis" % t.name)
	var before: Vector2 = sheet.rows[&"later"].size
	sheet.rows[&"later"].button_pressed = true
	await H.settle(tree, 3)
	check_eq(sheet.rows[&"later"].size, before, "a tile's size never changes when selected")
	check_eq(sheet.answer, &"later", "the tap picks the answer")
	# Water: Stiff plans a 60% feed through Session.plan_feed (OD-25).
	sheet.water_tiles[&"stiff"].button_pressed = true
	await H.settle(tree, 2)
	check_close(sheet.preview.action.hydration_pct(), 60.0, 0.0, 0.6, "Stiff plans 60% hydration")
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
	var first: StringName = sheet.answer
	var other: StringName = &"tomorrow" if first != &"tomorrow" else &"soon"
	sheet.rows[other].button_pressed = true
	await H.settle(tree, 2)
	check(not sheet.same_as_last, "changing a choice hides it")
	sheet.rows[first].button_pressed = true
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
