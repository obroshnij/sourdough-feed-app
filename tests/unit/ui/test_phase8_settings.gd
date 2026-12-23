extends SliceUiCase
## Phase 8 Settings (ux §26.5, §26.6, D-128): the daily share reminder's toggle and its time row lead the sheet, the
## time picker sub-page (28 times, the chosen one marked by fill and a ✓ badge, one tap picks and goes back), iOS's
## denied answer, the text size note in place of the size row, and the text step that follows the iPhone through the
## Session and the Bus. Owner: T3b.


## Plays iOS's permission answer for the share rows (SessionSeam reads it).
class DeniedSession:
	extends RefCounted
	signal notification_permission_changed(state: StringName)

	var state: StringName = SessionSeam.DENIED

	func notification_permission() -> StringName:
		return state


## The iPhone at its XL Text Size (TextSizeMap: 125%).
class LargeTextBridge:
	extends NativeBridgeBackend

	func text_size_category() -> String:
		return "UICTContentSizeCategoryXL"


func after_each() -> void:
	SessionSeam.override = null
	await super()


func _open_settings() -> SettingsSheet:
	ui.open_sheet(&"settings")
	await wait(0.4)
	return ui.settings_sheet


func _settle_pages(sheet: SettingsSheet) -> void:
	for i: int in 60:
		if not sheet.is_animating() and not sheet.is_filling():
			break
		await tree.process_frame
	await H.settle(tree, 2)


func _time_text(minutes: int) -> String:
	return Keys.format_time(minutes * 60, 0)


# ------------------------------------------------------------------ the root rows
func test_share_rows_and_the_text_size_note() -> void:
	await boot("active")
	var sheet: SettingsSheet = await _open_settings()
	check(sheet.share_row.button_pressed and not sheet.share_row.disabled, "the reminder is on by default (§26.5)")
	check_eq(sheet.share_row.text, tr(&"SETTINGS_SHARE_REMINDER"), "the toggle's label")
	check(sheet.share_time_row.is_visible_in_tree(), "the time row shows while the reminder is on")
	check_eq(sheet.share_time_row.value_text(), _time_text(1080), "the time row shows 6:00 PM")
	check(not sheet.share_note.visible, "no denied note while iOS hasn't said no")
	check(sheet.find_child("TextSizes", true, false) == null and sheet.find_child("TextSizeLabel", true, false) == null,
		"no text size row (D-128)")
	var note: Label = sheet.text_size_note.get_node(^"Text") as Label
	check_eq(note.text, tr(&"SETTINGS_TEXT_SIZE_NOTE"), "the text size note says where text size comes from")
	check(not note.is_class("BaseButton") and sheet.text_size_note.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"the note is not a control")
	var r_time: Rect2 = sheet.share_time_row.get_global_rect()
	check(r_time.size.y >= 43.5, "the time row is a 44 pt target (%s)" % r_time.size)
	var value: Label = sheet.share_time_row.value_label
	check(value.get_global_rect().end.x <= sheet.share_time_row.chevron.get_global_rect().position.x + 0.5,
		"the value sits before the chevron")


func test_the_toggle_saves_intent_and_hides_the_time() -> void:
	await boot("active")
	var sheet: SettingsSheet = await _open_settings()
	sheet.share_row.button_pressed = false
	await wait(0.2)
	var st: SettingsStore = session.get_settings()
	check(not st.share_reminder and st.share_offer_seen, "off: saved, and the offer card won't ask again")
	check(not sheet.share_time_row.visible, "off: the time row hides")
	var saved := SettingsStore.new(st.path)
	saved.load_settings()
	check(not saved.share_reminder, "off is in the settings file")
	sheet.share_row.button_pressed = true
	await wait(0.2)
	check(st.share_reminder and sheet.share_time_row.visible, "on again: the time row is back")


func test_denied_shows_off_disabled_with_the_note() -> void:
	await boot("active")
	var fake := DeniedSession.new()
	SessionSeam.override = fake
	var sheet: SettingsSheet = await _open_settings()
	check(not sheet.share_row.button_pressed and sheet.share_row.disabled, "denied: the toggle shows off and disabled")
	check(sheet.share_note.visible and sheet.share_note.text == tr(&"NOTIF_PERM_DENIED_NOTE"),
		"denied: the warning alert's note says why")
	check(not sheet.share_time_row.visible, "denied: no time row")
	check(session.get_settings().share_reminder, "the stored intent is kept for when iOS says yes")
	fake.state = SessionSeam.GRANTED
	fake.notification_permission_changed.emit(SessionSeam.GRANTED)
	await wait(0.1)
	check(sheet.share_row.button_pressed and not sheet.share_row.disabled and sheet.share_time_row.visible,
		"granted in iOS Settings: the row comes back on")


# ------------------------------------------------------------------ the time picker
func test_the_time_picker_lists_picks_and_goes_back() -> void:
	await boot("active")
	var sheet: SettingsSheet = await _open_settings()
	sheet.share_time_row.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_SHARE_TIME, "the time page is open")
	check_eq(sheet.title_label.text, tr(&"SETTINGS_SHARE_TIME"), "its title is the row's")
	check_eq(sheet.time_chips.size(), 28, "28 times, 8:00 AM to 9:30 PM in 30 minute steps")
	check_eq(sheet.time_chips[0].text, _time_text(480), "the first is 8:00 AM")
	check_eq(sheet.time_chips[27].text, _time_text(1290), "the last is 9:30 PM")
	var chosen: TimeChip = sheet.chosen_time_chip()
	check(chosen != null and chosen.minutes == 1080, "6:00 PM is chosen")
	check(chosen.icon == null, "the ✓ is the badge, not an icon that takes label width")
	check(not sheet.done_button.visible and not sheet.footer_box.visible, "nothing pinned: a tap goes back")
	var grid: GridContainer = chosen.get_parent() as GridContainer
	check_eq(grid.columns, 3, "3 across at 100%")
	for chip: TimeChip in sheet.time_chips:
		var r: Rect2 = chip.get_global_rect()
		check(r.size.y >= 43.5 and r.size.x >= 43.5, "%s is a 44 pt target (%s)" % [chip.name, r.size])
		check(chip.accessibility_name == chip.text, "%s reads its time" % chip.name)
	var view: Rect2 = sheet.scroll.get_global_rect()
	check(view.encloses(chosen.get_global_rect()), "the chosen time is in view when the page opens")
	var pick: TimeChip = sheet.time_chips[23]
	check_eq(pick.minutes, 1170, "chip 24 is 7:30 PM")
	pick.button_pressed = true
	pick.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "one tap picks and goes back")
	var st: SettingsStore = session.get_settings()
	check_eq(st.share_time_min, 1170, "7:30 PM is stored")
	var saved := SettingsStore.new(st.path)
	saved.load_settings()
	check_eq(saved.share_time_min, 1170, "and saved")
	check_eq(sheet.share_time_row.value_text(), _time_text(1170), "the row shows the new time")
	check(sheet.done_button.visible, "Done is back on the root")


func test_the_time_picker_at_150_percent() -> void:
	await boot("active", "iphone_se_375x667")
	ui.set_text_scale(1.5)
	await H.settle(tree, 2)
	var sheet: SettingsSheet = await _open_settings()
	sheet.share_time_row.pressed.emit()
	await _settle_pages(sheet)
	var chosen: TimeChip = sheet.chosen_time_chip()
	var grid: GridContainer = chosen.get_parent() as GridContainer
	check_eq(grid.columns, 2, "2 across at 150%")
	for chip: TimeChip in sheet.time_chips:
		var l_w: float = chip.get_theme_font(&"font").get_string_size(chip.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			chip.get_theme_font_size(&"font_size")).x
		check(l_w + TimeChip.BADGE * 2.0 <= chip.size.x + 0.5, "%s fits its label and the badge (%.0f of %.0f)" % [
			chip.name, l_w, chip.size.x])
	check(sheet.scroll.get_global_rect().encloses(chosen.get_global_rect()), "the chosen time is in view at 150%")
	sheet.go_back()
	await _settle_pages(sheet)
	check_eq(session.get_settings().share_time_min, 1080, "Back keeps the time")


# ------------------------------------------------------------------ the text step (D-128)
func test_the_text_step_follows_the_session() -> void:
	await boot("active")
	check_eq(ui.text_scale, 1.0, "the stand-in bridge gives 100%")
	var bus: Node = tree.root.get_node_or_null(^"Bus")
	check(bus != null, "the Bus autoload is there")
	if bus == null:
		return
	bus.emit_signal(&"text_scale_changed", 1.25)
	await H.settle(tree, 2)
	check_eq(ui.text_scale, 1.25, "Bus.text_scale_changed moves the UI to 125%")
	check_eq(ui.hud.hint_label.get_theme_font_size(&"font_size"), 20, "the hint is 20 pt at 125%")
	session.use_native_bridge(NativeBridge.new(LargeTextBridge.new()))
	check_eq(session.check_text_size(), 1.25, "the Session reads XL as 125%")
	ui.set_text_scale(1.5)
	# A resume reapplies the settings: a forced step (the layout matrix's --texts=) must stay (QA-P6-29).
	session.resumed.emit(session.get_last_catch_up())
	await H.settle(tree, 2)
	check_eq(ui.text_scale, 1.5, "a resume keeps the step it was given")
	bus.emit_signal(&"text_scale_changed", 1.0)
	await H.settle(tree, 2)
	check_eq(ui.text_scale, 1.0, "back to 100% when the iPhone says so")
