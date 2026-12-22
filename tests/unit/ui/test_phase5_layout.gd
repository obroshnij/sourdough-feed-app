extends SliceUiCase
## AC-24.2 layout on every harness device at 100%, 125% and 150% text (ux-design §8.1, §13, D-062), from QA's
## Phase 5 layout matrix: every ChoiceTile is as tall as its wrapped text and as wide as its longest word, and
## the place sheet's panel and cards stay on screen. The feed sheet's rows went with it (6D, D-115): the counter's
## layout is in test_phase6d_counter.gd and tools/qa/layout_matrix.sh.
## Owner: T3.


func _boot_unlocked(device: String, text_scale: float) -> void:
	await boot_new(device)
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	ui.set_text_scale(text_scale)
	await H.settle(tree, 3)


func _teardown() -> void:
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await tree.process_frame


func _open(id: StringName) -> Sheet:
	ui.open_sheet(id)
	await wait(0.4)
	return ui.sheets.sheet(id)


func _longest_word(label: Label) -> float:
	var font: Font = label.get_theme_font(&"font")
	var fsize: int = label.get_theme_font_size(&"font_size")
	var widest: float = 0.0
	for word: String in label.text.split(" ", false):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
	return widest


## The panel sits inside the screen less its safe sides (QA: "runs off the 375x667 screen").
func _check_on_screen(sheet: Sheet, tag: String) -> void:
	var insets: SafeInsets = H.device_insets(tag.get_slice(" ", 0))
	var screen: Vector2 = ui.size
	var r: Rect2 = sheet.panel.get_global_rect()
	var origin: Vector2 = ui.get_global_rect().position
	check(r.position.x - origin.x >= insets.left - 0.5, "%s: %s panel starts on screen (%s)" % [tag, sheet.sheet_id, r])
	check(r.end.x - origin.x <= screen.x - insets.right + 0.5,
		"%s: %s panel ends on screen, %.0f <= %.0f" % [tag, sheet.sheet_id, r.end.x - origin.x, screen.x - insets.right])


func _check_tile(t: ChoiceTile, tag: String) -> void:
	check(t.size.y >= t.content_height(t.size.x) - 0.5,
		"%s: %s is as tall as its text, %.0f >= %.0f" % [tag, t.name, t.size.y, t.content_height(t.size.x)])
	check(t.size.y >= ChoiceTile.MIN_HEIGHT - 0.5, "%s: %s is at least 44 tall" % [tag, t.name])
	check(t.longest_word_width() + 2.0 * ChoiceTile.PAD <= t.size.x + 0.5,
		"%s: %s fits its longest word, %.0f <= %.0f" % [tag, t.name, t.longest_word_width() + 2.0 * ChoiceTile.PAD, t.size.x])
	check(t.text_fits(), "%s: %s title stays within its lines" % [tag, t.name])


func test_place_sheet_stays_on_screen_on_every_device_and_size() -> void:
	for device: String in H.DEVICES:
		for sc: float in TypeScale.SCALES:
			var tag: String = "%s %d%%" % [device, roundi(sc * 100.0)]
			await _boot_unlocked(device, sc)
			var sheet: PlaceSheet = await _open(&"environment") as PlaceSheet
			_check_on_screen(sheet, tag)
			var panel: Rect2 = sheet.panel.get_global_rect()
			for p: StringName in sheet.cards:
				var c: ChoiceButton = sheet.cards[p]
				if not c.is_visible_in_tree():
					continue
				var r: Rect2 = c.get_global_rect()
				check(r.position.x >= panel.position.x - 0.5 and r.end.x <= panel.end.x + 0.5,
					"%s: the %s card sits inside the panel" % [tag, p])
				check(c.text_fits(), "%s: the %s card's words fit and its title stays within its lines" % [tag, p])
			var widths: Array[float] = []
			for p: StringName in sheet.cards:
				if sheet.cards[p].is_visible_in_tree():
					widths.append(sheet.cards[p].size.x)
			check(widths.max() - widths.min() <= 1.01, "%s: every card is the same width (ux §13), %s" % [tag, widths])
			if sc >= 1.5:
				check_eq(sheet.content.get_node(^"Places").get(&"columns"), 2, "%s: 2 across at 150%% (ux §13)" % tag)
			sheet.close()
			await _teardown()


## ux §21.1, §21.4: Settings and Credits on every device and text size: the panel and every row stay on screen,
## LinkRows are as tall as their wrapped text and never break inside a word.
func test_settings_and_credits_stay_on_screen_on_every_device_and_size() -> void:
	for device: String in H.DEVICES:
		for sc: float in TypeScale.SCALES:
			var tag: String = "%s %d%%" % [device, roundi(sc * 100.0)]
			await _boot_unlocked(device, sc)
			var sheet: SettingsSheet = await _open(&"settings") as SettingsSheet
			_check_on_screen(sheet, tag)
			_check_rows(sheet, sheet.root_page, tag + " root")
			sheet.credits_row.pressed.emit()
			await wait(0.2)
			await H.settle(tree, 3)
			_check_rows(sheet, sheet.page_node(), tag + " credits")
			check(sheet.title_label.get_line_count() <= 2, "%s: the Credits title takes at most 2 lines" % tag)
			sheet.close()
			await _teardown()


func _check_rows(sheet: SettingsSheet, page: Control, tag: String) -> void:
	var panel: Rect2 = sheet.panel.get_global_rect()
	for c: Control in H.visible_controls(page):
		var r: Rect2 = c.get_global_rect()
		check(r.position.x >= panel.position.x - 0.5 and r.end.x <= panel.end.x + 0.5,
			"%s: %s sits inside the panel" % [tag, c.name])
		var row: LinkRow = c as LinkRow
		if row == null:
			continue
		check(row.size.y >= (LinkRow.MIN_H_SUB if row.sub_label.visible else LinkRow.MIN_H) - 0.5,
			"%s: %s is tall enough" % [tag, row.name])
		check(row.size.y + 0.5 >= row.get_combined_minimum_size().y, "%s: %s holds its wrapped text" % [tag, row.name])
		for l: Label in [row.title_label, row.sub_label]:
			if l.visible and l.text != "":
				check(l.size.x >= _longest_word(l) - 0.5, "%s: %s never breaks inside a word" % [tag, l.text])
