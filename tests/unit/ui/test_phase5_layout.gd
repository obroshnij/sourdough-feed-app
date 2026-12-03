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
	# "Tomorrow" is 111 pt at 150%: three tiles across the SE leave 92 pt inside each, so the row stacks.
	await _boot_unlocked("iphone_se_375x667", 1.5)
	var sheet: FeedSheet = await _open(&"feed") as FeedSheet
	var row: BoxContainer = sheet.rows[&"tomorrow"].get_parent() as BoxContainer
	check(row.vertical, "the SE at 150% stacks the schedule tiles, one full-width tile per line")
	check_close(sheet.rows[&"tomorrow"].size.x, sheet.content.size.x, 0.0, 1.0, "a stacked tile is full width")
	sheet.close()
	await _teardown()
	await _boot_unlocked("iphone_17e_390x844", 1.0)
	sheet = await _open(&"feed") as FeedSheet
	row = sheet.rows[&"tomorrow"].get_parent() as BoxContainer
	check(not row.vertical, "at 100% on the 17e the three tiles stay in one row (ux §8.1)")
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
			if sc >= 1.5:
				check_eq(sheet.get_node(^"Panel/Body/Scroll/Content/Places").get(&"columns"), 2, "%s: 2 across at 150%% (ux §13)" % tag)
			sheet.close()
			await _teardown()
