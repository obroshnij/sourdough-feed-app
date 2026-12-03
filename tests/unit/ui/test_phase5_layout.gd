extends SliceUiCase
## AC-24.2 layout on every harness device at 100%, 125% and 150% text (ux-design §8.1, §13, D-062), from QA's
## Phase 5 layout matrix: the feed sheet title keeps whole words on a line, every ChoiceTile is as tall as its
## wrapped text and as wide as its longest word, and the place sheet's panel and cards stay on screen.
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


func test_feed_sheet_title_and_tiles_on_every_device_and_size() -> void:
	for device: String in H.DEVICES:
		for sc: float in TypeScale.SCALES:
			var tag: String = "%s %d%%" % [device, roundi(sc * 100.0)]
			await _boot_unlocked(device, sc)
			var sheet: FeedSheet = await _open(&"feed") as FeedSheet
			var title: Label = sheet.title_label
			check(title.size.x >= _longest_word(title) - 0.5,
				"%s: the title is at least its longest word wide, %.0f >= %.0f" % [tag, title.size.x, _longest_word(title)])
			check(title.get_line_count() <= title.text.split(" ", false).size(),
				"%s: the title never breaks inside a word (%d lines)" % [tag, title.get_line_count()])
			for tiles: Dictionary in [sheet.rows, sheet.flour_chips, sheet.water_tiles, sheet.hooch_chips]:
				for t: ChoiceTile in tiles.values():
					if t.is_visible_in_tree():
						_check_tile(t, tag)
			_check_on_screen(sheet, tag)
			sheet.close()
			await _teardown()


func test_schedule_tiles_stack_only_when_a_word_wont_fit() -> void:
	# "Tomorrow" is 111 pt at 150%: three tiles across the SE leave 92 pt inside each, so the row stacks into
	# one-line full-width tiles, at least 48 tall and 6 apart, never a 2 + 1 split (ux §8.1).
	await _boot_unlocked("iphone_se_375x667", 1.5)
	var sheet: FeedSheet = await _open(&"feed") as FeedSheet
	var grid: GridContainer = sheet.rows[&"tomorrow"].get_parent() as GridContainer
	check_eq(grid.columns, 1, "the SE at 150% stacks the schedule tiles, one per line")
	var prev: Rect2 = Rect2()
	for a: StringName in FeedSheet.ANSWERS:
		var t: ChoiceTile = sheet.rows[a]
		check(t.one_line, "%s is a one-line tile" % a)
		check(t.size.y >= ChoiceTile.ONE_LINE_MIN - 0.5, "%s is at least 48 tall" % a)
		check_close(t.size.x, grid.size.x, 0.0, 1.0, "%s is full width" % a)
		if prev.size.y > 0.0:
			check_close(t.position.y - prev.end.y, 6.0, 0.0, 0.51, "%s sits 6 below the one above" % a)
		prev = Rect2(t.position, t.size)
	var before: Vector2 = sheet.rows[&"later"].size
	sheet.rows[&"later"].button_pressed = true
	await H.settle(tree, 3)
	check_eq(sheet.rows[&"later"].size, before, "a stacked tile's size never changes when selected")
	# Flour's 4 tiles go 2 across before they stack.
	var flour: GridContainer = sheet.flour_chips[&"rye"].get_parent() as GridContainer
	check(flour.columns == 4 or flour.columns == 2 or flour.columns == 1, "flour is 4, 2 or 1 across")
	sheet.close()
	await _teardown()
	await _boot_unlocked("iphone_17e_390x844", 1.0)
	sheet = await _open(&"feed") as FeedSheet
	grid = sheet.rows[&"tomorrow"].get_parent() as GridContainer
	check_eq(grid.columns, 3, "at 100% on the 17e the three tiles stay in one row (ux §8.1)")
	check(not sheet.rows[&"tomorrow"].one_line, "and keep the centered two-line layout")
	check_eq((sheet.flour_chips[&"rye"].get_parent() as GridContainer).columns, 4, "and the 4 flours stay across")
	sheet.close()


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
				check_eq(sheet.get_node(^"Panel/Body/Scroll/Content/Places").get(&"columns"), 2, "%s: 2 across at 150%% (ux §13)" % tag)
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
