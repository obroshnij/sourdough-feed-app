extends SliceUiCase
## Phase 8 wave 3, start a new starter (ux §26.7, b_start_over): the Settings row above Erase (hidden on the empty jar
## and before naming, the mold discard flow while moldy), the one-step confirm page (the story, what you keep, what
## starts fresh, the Erase hint, "Start a new starter" guarded 500 ms above "Keep {name}"), ‹ and Keep go back, and
## yes runs the beats: the STOP layer and Settings closes, the old chapter closes as `retired`, restart naming opens
## with "Pick for me", and the new name's toast. Owner: T3b.


func _open_settings() -> SettingsSheet:
	ui.open_sheet(&"settings")
	await wait(0.4)
	return ui.settings_sheet


func _settle(sheet: SettingsSheet) -> void:
	for i: int in 90:
		if not sheet.is_animating() and not sheet.is_filling():
			break
		await tree.process_frame


func _texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	for c: Node in node.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	return out


func test_the_row_follows_the_session() -> void:
	await boot("active")
	var sheet: SettingsSheet = await _open_settings()
	check_eq(sheet.start_over_mode, GameSession.START_OVER_ROW, "a named, living starter: the confirm page")
	check(sheet.start_over_row.visible, "the row shows")
	check_eq(sheet.start_over_row.get_index() + 1, sheet.erase_row.get_index(), "right above Erase all data")
	check(sheet.erase_divider.visible, "under group 5's divider")
	await after_each()
	await before_each()
	await boot_new()
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	await wait(0.3)
	sheet = await _open_settings()
	check(not sheet.start_over_row.visible, "before naming: hidden")
	sheet.close()
	await wait(0.3)
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted")
	check(session.apply(DiscardStarterAction.to_empty_jar(DiscardStarterAction.CAUSE_RETIRED)).ok, "emptied")
	await H.settle(tree, 2)
	ui.flow_sheet.close()
	ui.card.dismiss(true)
	await wait(0.3)
	sheet = await _open_settings()
	check(not sheet.start_over_row.visible, "the empty jar: hidden, it has Start again")


func test_while_moldy_the_row_opens_the_mold_flow() -> void:
	await boot("moldy")
	await wait(0.3)
	ui.sheets.close_current()
	ui.card.dismiss(true)
	await wait(0.4)
	var sheet: SettingsSheet = await _open_settings()
	check_eq(sheet.start_over_mode, GameSession.START_OVER_MOLD_FLOW, "moldy: the mold flow")
	check(sheet.start_over_row.visible, "the row shows")
	sheet.start_over_row.pressed.emit()
	var opened: bool = false
	for i: int in 150:
		if ui.flow_sheet.is_open():
			opened = true
			break
		await tree.process_frame
	check(not sheet.is_open(), "Settings closes")
	check(opened, "the mold discard flow opens")
	check([&"event", &"confirm"].has(ui.flow_sheet.page), "the mold sheet or its discard confirm (%s)" % ui.flow_sheet.page)
	check(not session.is_jar_empty(), "nothing is thrown out before its own confirm")


func test_the_confirm_page() -> void:
	await boot("active")
	var name: String = session.get_starter().name
	var sheet: SettingsSheet = await _open_settings()
	sheet.start_over_row.pressed.emit()
	await _settle(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_START_OVER, "the confirm page")
	check_eq(sheet.title_label.text, tr(&"START_OVER_TITLE"), "its title")
	check(sheet.back_button.visible and not sheet.close_button.visible, "‹ in the header")
	var page: Control = sheet.pages.current
	var texts: Array[String] = _texts(page)
	check(texts.has(session.format_text(&"START_OVER_BODY", {"name": name})), "the story, with the name")
	check(texts.has(tr(&"START_OVER_KEEP_HEAD")) and texts.has(tr(&"START_OVER_FRESH_HEAD")), "the two heads")
	check(texts.has(session.format_text(&"START_OVER_KEEP_1", {"name": name})), "what you keep, with the name")
	for key: StringName in [&"START_OVER_KEEP_2", &"START_OVER_KEEP_3", &"START_OVER_FRESH_1", &"START_OVER_FRESH_2",
			&"START_OVER_ERASE_HINT"]:
		check(texts.has(tr(key)), "%s" % key)
	check(sheet.start_over_box.visible and not sheet.erase_box.visible, "its own two buttons")
	check(not sheet.done_button.visible, "no Back button")
	check(sheet.start_over_yes.get_index() < sheet.start_over_no.get_index(), "Start a new starter above Keep")
	check_eq(sheet.start_over_yes.variant, SdButton.Variant.SECONDARY, "the destructive one is Secondary")
	check_eq(sheet.start_over_no.variant, SdButton.Variant.PRIMARY, "Keep is Primary")
	check_eq(sheet.start_over_no.text, session.format_text(&"START_OVER_NO", {"name": name}), "'Keep {name}'")
	sheet.start_over_no.pressed.emit()
	await _settle(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "Keep goes back to the root")
	check(not session.is_jar_empty(), "and keeps the starter")
	sheet.start_over_row.pressed.emit()
	await _settle(sheet)
	sheet.go_back()
	await _settle(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "‹ goes back to the root")


func test_yes_is_guarded_then_starts_over() -> void:
	# The beats at their real times (after_each puts the test scale back).
	UiMotion.time_scale = 1.0
	await boot("active")
	var old_name: String = session.get_starter().name
	var sheet: SettingsSheet = await _open_settings()
	await _settle(sheet)
	sheet.start_over_row.pressed.emit()
	sheet.start_over_yes.pressed.emit()
	await H.settle(tree, 2)
	check(not ui.start_over_running and not session.is_jar_empty(), "a tap in the first 500 ms does nothing")
	await _settle(sheet)
	await wait(0.6)
	check(sheet.is_erase_armed(), "armed 500 ms after the page settled")
	sheet.start_over_yes.pressed.emit()
	await H.settle(tree, 2)
	check(ui.start_over_running, "it runs")
	check(ui._stop_layer.visible, "the STOP layer takes every touch")
	check(not session.is_jar_empty(), "the old chapter stays until 220 ms")
	await wait(0.35)
	check(session.is_jar_empty(), "then the jar is empty")
	check_eq(session.restart_preset(), &"restart", "closed as retired, not mold")
	check(heard(&"feedback").has(&"discard"), "with the discard moment")
	await wait(0.5)
	check(not sheet.is_open(), "Settings closed")
	check(ui.flow_sheet.is_open() and ui.flow_sheet.page == &"naming", "restart naming opens")
	check(ui.flow_sheet._secondary.visible, "with Pick for me")
	check(not ui._stop_layer.visible and not ui.start_over_running, "the STOP layer is gone")
	var pick: String = ui.flow_sheet._suggestion()
	ui.flow_sheet._secondary.pressed.emit()
	await wait(0.5)
	check(not session.is_jar_empty(), "StartAgainAction: a new starter")
	check_eq(session.get_starter().name, pick, "named in one tap")
	check(pick != "" and old_name != "", "two names")
	check_eq(ui.toast.label.text, session.format_text(&"NAME_DONE_TOAST", {"name": pick}),
		"the new name's toast, not the washed jar's")
