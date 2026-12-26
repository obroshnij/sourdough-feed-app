extends SliceUiCase
## Phase 5 Settings (ux-design §21.1 to §21.5): the 6 groups in order, sub-pages that replace the content with
## ‹ and a pinned Back, scroll restore, Privacy, Credits and the license pages (verbatim text, laid out over
## frames, a missing file falls back to its credit line), the warning alert's permission states, and the two
## erase steps with their 500 ms tap guard. The Session's Phase 5 calls go through SessionSeam, so a stand-in
## plays the Session here. Owner: T3.


## Plays T1's Phase 5 Session API (39b58f2) for the UI: permission states, intent, erase and the offer.
class FakeSession:
	extends RefCounted
	signal notification_permission_changed(state: StringName)
	signal data_erased()

	var state: StringName = SessionSeam.NOT_ASKED
	var on: bool = false
	## What a tap on the toggle moves the permission to (iOS's dialog is up).
	var state_after_ask: StringName = SessionSeam.ASKING
	var calls: Array[String] = []
	var erase_result: Error = OK
	var offer: StringName = &""

	func notification_permission() -> StringName:
		return state

	func alert_intent() -> bool:
		return on

	func set_notifications_enabled(value: bool) -> bool:
		calls.append("set:%s" % value)
		on = value
		if value and state == SessionSeam.NOT_ASKED:
			state = state_after_ask
		return value and state == SessionSeam.GRANTED

	func open_notification_settings() -> bool:
		calls.append("open_settings")
		return true

	func erase_all_data() -> Error:
		calls.append("erase")
		if erase_result == OK:
			data_erased.emit()
		return erase_result

	func alert_offer_pending() -> StringName:
		return offer

	func mark_alert_offered() -> void:
		calls.append("offered")
		offer = &""

	func answer(new_state: StringName) -> void:
		state = new_state
		notification_permission_changed.emit(new_state)


func after_each() -> void:
	SessionSeam.override = null
	await super()


func _boot_unlocked(device: String = "iphone_17e_390x844", text_scale: float = 1.0) -> void:
	await boot_new(device)
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	ui.set_text_scale(text_scale)
	await H.settle(tree, 3)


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


func _names(box: Node) -> Array[String]:
	var out: Array[String] = []
	for c: Node in box.get_children():
		out.append(String(c.name))
	return out


func _texts(box: Node) -> Array[String]:
	var out: Array[String] = []
	for c: Node in box.get_children():
		var l: Label = c as Label
		if l != null:
			out.append(l.text)
	return out


# ------------------------------------------------------------------ §21.1 order and header
func test_settings_root_order_and_header() -> void:
	var fake := FakeSession.new()
	SessionSeam.override = fake
	await _boot_unlocked()
	var sheet: SettingsSheet = await _open_settings()
	# Phase 8 (ux §26.6): the share reminder rows lead, the text size row is gone (its note follows group 3).
	check_eq(_names(sheet.root_page), ["ShareReminder", "ShareTime", "Divider1", "WarningAlert", "AlertDivider",
		"Haptics", "ReduceMotion", "KeepMessages", "ShowTimeLapse", "TextSizeNote", "Divider4", "Privacy", "Credits",
		"EraseDivider", "StartOver", "Erase"],
		"§26.6: 5 groups, the share reminder first, the warning alert at row 2, start over then erase last (§26.7)")
	# D-081: no Sound or Volume row. The phone's volume buttons and silent switch control the sound.
	for gone: String in ["Sound", "VolumeLabel", "Volume"]:
		check(sheet.find_child(gone, true, false) == null, "no %s node in the sheet (D-081)" % gone)
	check(sheet.find_children("*", "HSlider", true, false).is_empty(), "no slider in the sheet")
	var shown: Array[String] = []
	for c: Node in sheet.root_page.find_children("*", "Control", true, false):
		if c is Button:
			shown.append((c as Button).text)
		elif c is Label:
			shown.append((c as Label).text)
	check(not shown.has("Sound") and not shown.has("Volume"), "no root row reads Sound or Volume")
	check(shown.has(tr(&"SETTINGS_HAPTICS")), "Vibration stays")
	check(sheet.alert_row.visible and sheet.alert_row.divider.visible, "the alert row shows when the plugin answers")
	check(sheet.erase_row.visible and sheet.erase_divider.visible, "Erase all data shows once a starter is adopted")
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "opens on the root")
	check(sheet.close_button.visible and not sheet.back_button.visible, "Close on the root, no ‹")
	check_eq(sheet.done_button.text, tr(&"UI_DONE_BTN"), "Done only on the root")
	check_eq(sheet.title_label.text, tr(&"SETTINGS_TITLE"), "titled Settings")
	for row: LinkRow in [sheet.privacy_row, sheet.credits_row, sheet.erase_row]:
		check(row.size.y >= LinkRow.MIN_H - 0.5, "%s is at least 52 tall" % row.name)
		check(row.chevron.visible, "%s has its chevron" % row.name)
	check_eq(sheet.privacy_row.title_text(), tr(&"SETTINGS_PRIVACY"), "Privacy row text")
	check_eq(sheet.credits_row.title_text(), tr(&"SETTINGS_CREDITS"), "Credits row text")
	check_eq(sheet.erase_row.title_text(), tr(&"SETTINGS_ERASE"), "Erase row text")


func test_first_run_hides_erase_and_no_plugin_hides_the_alert() -> void:
	await boot_new()
	await wait(0.3)
	check(session.is_first_run(), "a first run")
	ui.flow_sheet.close()
	await wait(0.3)
	var sheet: SettingsSheet = await _open_settings()
	check(not sheet.erase_row.visible and not sheet.erase_divider.visible, "no Erase all data before a starter is adopted")
	var shown: bool = SessionSeam.permission(session) != SessionSeam.UNAVAILABLE
	check_eq(sheet.alert_row.visible, shown, "the alert row shows only when the plugin is there")
	check_eq(sheet.alert_row.divider.visible, shown, "and its divider with it")


# ------------------------------------------------------------------ §21.5 warning alert states
func test_warning_alert_states() -> void:
	var fake := FakeSession.new()
	SessionSeam.override = fake
	await _boot_unlocked()
	var sheet: SettingsSheet = await _open_settings()
	var row: AlertRow = sheet.alert_row
	# 1 not asked.
	check(not row.toggle.button_pressed and not row.toggle.disabled, "1: off and enabled")
	check_eq(row.note.text, tr(&"SETTINGS_WARNING_ALERT_NOTE"), "1: the plain note")
	check(not row.button_slot.present, "1: no Open iOS Settings button")
	# 2 asking: the tap asks; the thumb is on and the row is inert.
	row.toggle.button_pressed = true
	await H.settle(tree, 3)
	check(fake.calls.has("set:true"), "the tap calls set_notifications_enabled(true)")
	check(row.toggle.button_pressed and row.is_inert(), "2: on and inert while iOS asks")
	# 3 granted with the intent on.
	fake.answer(SessionSeam.GRANTED)
	await _settle_pages(sheet)
	check(row.toggle.button_pressed and not row.is_inert() and not row.toggle.disabled, "3: on, live")
	check(not row.button_slot.present, "3: no button")
	# 3b granted, intent off.
	row.toggle.button_pressed = false
	await _settle_pages(sheet)
	check(fake.calls.has("set:false"), "turning it off calls set_notifications_enabled(false)")
	check(not row.toggle.button_pressed and not row.toggle.disabled, "3b: off and enabled")
	# 4 denied, with motion: the thumb slides back, the note crossfades, the button grows in.
	row.toggle.button_pressed = true
	await _settle_pages(sheet)
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	fake.on = true
	fake.answer(SessionSeam.DENIED)
	await tree.process_frame
	check(row.toggle.is_sliding(), "4: the thumb slides back (200 ms)")
	check(row.button_slot.is_animating(), "4: the button's slot grows (180 ms)")
	await wait(0.35)
	UiMotion.reduce = true
	UiMotion.time_scale = 0.05
	check(not row.toggle.button_pressed and row.toggle.disabled, "4: off and disabled")
	check_eq(row.note.text, tr(&"NOTIF_PERM_DENIED_NOTE"), "4: the note says so in words")
	check(row.button_slot.present and row.open_button.is_visible_in_tree(), "4: Open iOS Settings shows")
	row.open_button.pressed.emit()
	check(fake.calls.has("open_settings"), "the button opens iOS Settings")
	# Back to 3 from iOS Settings.
	fake.answer(SessionSeam.GRANTED)
	await _settle_pages(sheet)
	check(row.toggle.button_pressed and not row.toggle.disabled, "back to 3: on")
	check(not row.button_slot.present, "back to 3: the button collapses")
	check_eq(row.note.text, tr(&"SETTINGS_WARNING_ALERT_NOTE"), "back to 3: the plain note")
	# 5 denied earlier (on opening): drawn at once.
	sheet.close()
	await wait(0.3)
	fake.state = SessionSeam.DENIED
	sheet = await _open_settings()
	check(not row.toggle.button_pressed and row.toggle.disabled and row.button_slot.present, "5: denied on open")
	check(not row.is_animating(), "5: no motion on open")
	# No plugin: hidden with its divider.
	fake.state = SessionSeam.UNAVAILABLE
	sheet.sync_alert(false)
	check(not row.visible and not row.divider.visible, "unavailable: the row and its divider hide")


# ------------------------------------------------------------------ §21.1 sub-pages and §21.3 privacy
func test_privacy_page_and_back_restores_scroll() -> void:
	await _boot_unlocked("iphone_se_375x667", 1.5)
	var sheet: SettingsSheet = await _open_settings()
	var bar: VScrollBar = sheet.scroll.get_v_scroll_bar()
	var room: float = bar.max_value - bar.page
	check(room > 40.0, "Settings scrolls on the SE at 150%% (%.0f)" % room)
	var at: int = int(minf(room, 160.0))
	sheet.scroll.scroll_vertical = at
	await H.settle(tree, 2)
	sheet.privacy_row.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_PRIVACY, "Privacy replaces the content")
	check_eq(sheet.title_label.text, tr(&"PRIVACY_TITLE"), "with its title")
	check(sheet.back_button.visible and not sheet.close_button.visible, "‹ and no Close on a sub-page")
	check_eq(sheet.done_button.text, tr(&"UI_BACK_BTN"), "Back is pinned")
	check(not sheet.root_page.visible, "the root is gone, never a sheet over a sheet")
	check_eq(sheet.scroll.scroll_vertical, 0, "the page starts at its top")
	var page: Control = sheet.page_node()
	var expected: Array[String] = []
	for i: int in range(1, 7):
		expected.append(tr(StringName("PRIVACY_BODY_%d" % i)))
	check_eq(_texts(page), expected, "the lead then 5 paragraphs, all from the catalog")
	check_eq((page.get_child(0) as Label).theme_type_variation, &"TitleLabel", "the lead in the title style")
	check_eq((page.get_child(1) as Label).theme_type_variation, &"BodyLabel", "the paragraphs in body ink")
	sheet.done_button.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "Back goes up one level")
	check_eq(sheet.scroll.scroll_vertical, at, "and restores the root's scroll")
	check(sheet.is_open(), "Back never closes the sheet")
	check(not is_instance_valid(page) or page.is_queued_for_deletion(), "the page it left is freed")
	# Swipe down on the header and Android back both go one level up from a sub-page.
	sheet.privacy_row.pressed.emit()
	await _settle_pages(sheet)
	check(sheet.back_one_level(), "a swipe on a sub-page goes back")
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "to the root")
	sheet.privacy_row.pressed.emit()
	await _settle_pages(sheet)
	ui.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle_pages(sheet)
	check(sheet.is_open() and sheet.page == SettingsSheet.PAGE_ROOT, "Android back goes up one level")
	check(not sheet.back_one_level(), "on the root a swipe closes as before")


func test_page_motion_crossfades_and_slides() -> void:
	await _boot_unlocked()
	var sheet: SettingsSheet = await _open_settings()
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	sheet.privacy_row.pressed.emit()
	await tree.process_frame
	check(sheet.pages.is_animating(), "the push animates")
	var page: Control = sheet.page_node()
	check(page.modulate.a < 1.0 and page.position.x > 0.0, "the new page fades in from the right")
	check(sheet.root_page.visible and sheet.root_page.modulate.a <= 1.0, "the root fades out under it")
	await wait(0.3)
	check(not sheet.pages.is_animating() and not sheet.root_page.visible, "done in 200 ms")
	check_close(page.position.x, 0.0, 0.0, 0.5, "settled at x 0")
	sheet.go_back()
	await tree.process_frame
	check(sheet.root_page.position.x < 0.0, "Back slides in from the left")
	await wait(0.3)
	UiMotion.reduce = true
	UiMotion.time_scale = 0.05
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "back on the root")


# ------------------------------------------------------------------ §21.4 credits and licenses
func test_credits_and_license_pages() -> void:
	await _boot_unlocked()
	var sheet: SettingsSheet = await _open_settings()
	sheet.credits_row.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_CREDITS, "Credits replaces the content")
	var credits: Control = sheet.page_node()
	var version: Label = credits.get_node(^"Version") as Label
	var v: String = str(ProjectSettings.get_setting("application/config/version"))
	check(v != "" and version.text.contains(v), "the version from project.godot (%s)" % version.text)
	var rows: Node = credits.get_node(^"Rows")
	check_eq(rows.get_child_count(), SettingsSheet.CREDIT_ROWS.size(), "one row per credit")
	var sounds: LinkRow = rows.get_child(rows.get_child_count() - 1) as LinkRow
	check(not sounds.chevron.visible and sounds.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"the Sounds row opens nothing and isn't a button")
	for c: Node in rows.get_children():
		var r: LinkRow = c as LinkRow
		check(r.size.y >= LinkRow.MIN_H_SUB - 0.5, "%s with its line is at least 64 tall" % r.name)
	# Godot: the copyright lines, then the license text, verbatim.
	(rows.get_child(0) as LinkRow).pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_LICENSE, "Godot Engine opens a license page")
	check_eq(sheet.title_label.text, tr(&"CREDITS_GODOT_NAME"), "titled by its row")
	var godot_text: String = " ".join(PackedStringArray(_texts(sheet.page_node())))
	var mit_first: String = Engine.get_license_text().strip_edges().split("\n")[0].strip_edges()
	check(godot_text.contains(mit_first), "the engine's own license text")
	check(godot_text.contains("Godot"), "with the copyright lines")
	sheet.go_back()
	await _settle_pages(sheet)
	# Parts inside Godot: every entry but Godot's own, by name, in the engine's order, 3 levels deep at most.
	(rows.get_child(1) as LinkRow).pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_PARTS, "the parts list")
	var names: PackedStringArray = LicenseText.part_names()
	check(names.size() > 5, "the engine lists its parts (%d)" % names.size())
	var list: Control = sheet.page_node()
	check_eq(list.get_child_count(), names.size(), "one row per part")
	check_eq((list.get_child(0) as LinkRow).title_text(), names[0], "named verbatim, in order")
	(list.get_child(0) as LinkRow).pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_PART, "a part's page")
	check_eq(sheet.title_label.text, names[0], "titled by the part's name")
	check(sheet.page_node().get_child_count() > 0, "with its lines")
	check_eq(sheet._stack.size(), 4, "Settings, Credits, Parts, the part: 3 below Settings")
	sheet.go_back()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_PARTS, "back to the list")
	sheet.go_back()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_CREDITS, "back to Credits")
	# The fonts' OFL files, verbatim and reflowed.
	(rows.get_child(2) as LinkRow).pressed.emit()
	await _settle_pages(sheet)
	var ofl: Array[String] = _texts(sheet.page_node())
	check(ofl.size() > 10, "the Figtree OFL is laid out (%d blocks)" % ofl.size())
	check(" ".join(PackedStringArray(ofl)).contains("SIL OPEN FONT LICENSE"), "verbatim, case kept")
	check(ofl.has("PREAMBLE"), "an all-caps line is a heading")
	sheet.go_back()
	await _settle_pages(sheet)
	# The plugin's license: a missing file falls back to the credit line, never an empty page.
	(rows.get_child(4) as LinkRow).pressed.emit()
	await _settle_pages(sheet)
	var plugin: Array[String] = _texts(sheet.page_node())
	if FileAccess.file_exists(LicenseText.NOTIF_PLUGIN_LICENSE):
		check(plugin.size() > 1, "the plugin's LICENSE is shown")
	else:
		check_eq(plugin, [tr(&"CREDITS_NOTIF_PLUGIN_LINE")], "no LICENSE file yet: the credit line, not an empty page")
	sheet.done_button.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_CREDITS, "the pinned Back goes up one level")


func test_license_text_is_laid_out_over_frames() -> void:
	await _boot_unlocked("iphone_se_375x667", 1.5)
	var sheet: SettingsSheet = await _open_settings()
	var blocks: Array[Dictionary] = LicenseText.file_blocks(LicenseText.FIGTREE_OFL, "")
	check(LicenseText.char_count(blocks) > SettingsSheet.FIRST_FRAME_CHARS, "the OFL is longer than one frame's share")
	sheet.open_license(blocks, &"CREDITS_FIGTREE_NAME", "")
	var first: int = sheet.page_node().get_child_count()
	check(first > 0 and first < blocks.size(), "the first frame lays out about a screen (%d of %d)" % [first, blocks.size()])
	check(sheet.is_filling(), "the rest follows over frames")
	await _settle_pages(sheet)
	check_eq(sheet.page_node().get_child_count(), blocks.size(), "then every block is there")
	check(not sheet.is_filling(), "and the filling stops")
	# Leaving mid-fill stops it.
	sheet.go_back()
	await _settle_pages(sheet)
	sheet.open_license(blocks, &"CREDITS_FIGTREE_NAME", "")
	sheet.go_back()
	check(not sheet.is_filling(), "going back drops the page's fill")


func test_license_reflow_rules() -> void:
	var text: String = "Copyright (c) 2020 Someone\n\nPREAMBLE\nThe goals of the Open Font License (OFL) are\n" \
		+ "to stimulate worldwide\n   development.\n\n1. First item that\nwraps here.\n2) Second item\n" \
		+ "- a dash item\n(a) a letter item\n-----\nlowercase line stays text"
	var b: Array[Dictionary] = LicenseText.reflow(text)
	var kinds: Array[StringName] = []
	var texts: Array[String] = []
	for d: Dictionary in b:
		kinds.append(d["kind"])
		texts.append(str(d["text"]))
	check_eq(kinds, [LicenseText.KIND_PARAGRAPH, LicenseText.KIND_HEADING, LicenseText.KIND_PARAGRAPH,
		LicenseText.KIND_PARAGRAPH, LicenseText.KIND_PARAGRAPH, LicenseText.KIND_PARAGRAPH, LicenseText.KIND_PARAGRAPH,
		LicenseText.KIND_RULE, LicenseText.KIND_PARAGRAPH], "headings, paragraphs, list items and a rule")
	check_eq(texts[2], "The goals of the Open Font License (OFL) are to stimulate worldwide development.",
		"a line break inside a paragraph is a space; indents dropped; words unchanged")
	check_eq(texts[3], "1. First item that wraps here.", "a numbered item starts a paragraph")
	check_eq(texts[4], "2) Second item", "so does 2)")
	check_eq(texts[5], "- a dash item", "and a dash")
	check_eq(texts[6], "(a) a letter item", "and (a)")
	check(LicenseText.is_heading("DEFINITIONS") and not LicenseText.is_heading("A".repeat(41)),
		"all caps up to 40 characters is a heading")
	check_eq(LicenseText.file_blocks("res://no/such/LICENSE.txt", "The line"),
		[{"kind": LicenseText.KIND_PARAGRAPH, "text": "The line"}], "a missing file falls back to the given line")
	check_eq(LicenseText.read_file("res://no/such/LICENSE.txt"), "", "and reads as empty")
	for path: String in [LicenseText.FIGTREE_OFL, LicenseText.FRAUNCES_OFL]:
		check(LicenseText.read_file(path).contains("SIL OPEN FONT LICENSE"), "%s ships" % path)


# ------------------------------------------------------------------ §21.2 erase steps
func test_erase_two_steps_and_tap_guard() -> void:
	await _boot_unlocked()
	var sheet: SettingsSheet = await _open_settings()
	var confirmed: Array[int] = [0]
	sheet.erase_confirmed.connect(func() -> void: confirmed[0] += 1)
	sheet.erase_row.pressed.emit()
	check_eq(sheet.page, SettingsSheet.PAGE_ERASE_1, "step 1 replaces the content")
	check(not sheet.is_erase_armed(), "the destructive button ignores taps until its page settles")
	sheet.erase_yes.pressed.emit()
	check_eq(sheet.page, SettingsSheet.PAGE_ERASE_1, "a tap before the guard does nothing")
	await _settle_pages(sheet)
	check_eq(sheet.title_label.text, tr(&"ERASE_CONFIRM_TITLE"), "step 1's title")
	check(sheet.erase_box.visible and not sheet.done_button.visible, "the erase pages pin their two buttons")
	check_eq(sheet.erase_yes.text, tr(&"ERASE_CONFIRM_YES"), "the destructive choice")
	check_eq(sheet.erase_no.text, tr(&"ERASE_CONFIRM_NO"), "the safe choice")
	check(sheet.erase_no.get_index() > sheet.erase_yes.get_index(), "safe is the PrimaryButton at the bottom")
	check_eq(sheet.erase_no.variant, SdButton.Variant.PRIMARY, "Keep is primary")
	check_eq(sheet.erase_yes.variant, SdButton.Variant.SECONDARY, "Erase is secondary")
	var lost: Node = sheet.page_node().get_node(^"Lost")
	check_eq(lost.get_child_count(), 3, "3 things lost, as bullets")
	await wait(SettingsSheet.ERASE_GUARD_S * UiMotion.time_scale + 0.05)
	check(sheet.is_erase_armed(), "armed 500 ms after the page settled")
	# Keep everything goes back to the root.
	sheet.erase_no.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "Keep everything: back to the root, nothing changed")
	# Step 1 then step 2; a fast double tap never reaches step 2's button.
	sheet.erase_row.pressed.emit()
	await _settle_pages(sheet)
	await wait(SettingsSheet.ERASE_GUARD_S * UiMotion.time_scale + 0.05)
	sheet.erase_yes.pressed.emit()
	sheet.erase_yes.pressed.emit()
	check_eq(sheet.page, SettingsSheet.PAGE_ERASE_2, "step 2 replaces step 1")
	check_eq(confirmed[0], 0, "the double tap's second half is ignored")
	await _settle_pages(sheet)
	check_eq(sheet._stack.size(), 2, "step 2 replaced step 1 in the stack")
	check_eq(sheet.title_label.text, tr(&"ERASE_FINAL_TITLE"), "step 2's title")
	check_eq(sheet.erase_yes.text, tr(&"ERASE_FINAL_YES"), "Erase everything")
	check_eq(sheet.erase_no.text, tr(&"ERASE_FINAL_NO"), "Keep everything")
	check_eq(sheet.erase_yes.feedback_moment, &"", "no sound or haptic for the erase")
	# ‹ on step 2 goes straight to the root.
	sheet.back_button.pressed.emit()
	await _settle_pages(sheet)
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "‹ on step 2: the root")
	# Through to the confirmation.
	sheet.erase_row.pressed.emit()
	await _settle_pages(sheet)
	await wait(SettingsSheet.ERASE_GUARD_S * UiMotion.time_scale + 0.05)
	sheet.erase_yes.pressed.emit()
	await _settle_pages(sheet)
	await wait(SettingsSheet.ERASE_GUARD_S * UiMotion.time_scale + 0.05)
	sheet.erase_yes.pressed.emit()
	sheet.erase_yes.pressed.emit()
	check_eq(confirmed[0], 1, "Erase everything confirms once")
	sheet.show_erase_failed()
	check(sheet.erase_failed.visible and sheet.erase_failed.text == tr(&"ERASE_FAILED"), "an error shows in words")
	check(not sheet.is_erase_armed(), "and the retry waits out the guard again")
	await wait(SettingsSheet.ERASE_GUARD_S * UiMotion.time_scale + 0.05)
	sheet.erase_yes.pressed.emit()
	check_eq(confirmed[0], 2, "Erase everything retries")
	# Reopening starts on the root.
	sheet.close()
	await wait(0.3)
	sheet = await _open_settings()
	check_eq(sheet.page, SettingsSheet.PAGE_ROOT, "Settings always opens on its root")
	check(not sheet.erase_box.visible and sheet.done_button.visible, "with Done back")
