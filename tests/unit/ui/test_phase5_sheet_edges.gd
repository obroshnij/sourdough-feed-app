extends SliceUiCase
## D-080 (ux's call): the scroll area keeps the scrollbar's width free (SCROLL_MODE_RESERVE) and reaches that
## far into the panel's right padding, so the header, the content and the footer all end at the panel's
## padding (20 pt from the sheet's edge), the content is inner_width() wide, and the bar sits in the padding.
## Checked for still sheets and scrolling ones on every harness device at 100% and 150%. Owner: T3.

const SHEETS: Array[StringName] = [&"environment", &"inspect", &"feed", &"journal", &"settings"]
const SCALES: Array[float] = [1.0, 1.5]


func _teardown() -> void:
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await tree.process_frame


func _until_settled(sheet: Sheet, max_frames: int = 120) -> void:
	for i: int in max_frames:
		var filling: bool = sheet is SettingsSheet and (sheet as SettingsSheet).is_filling()
		if not sheet.is_animating() and not filling:
			break
		await tree.process_frame
	await H.settle(tree, 2)


func _right(c: Control) -> float:
	return c.get_global_rect().end.x


## Returns 1 when the sheet scrolls, 0 when it holds still.
func _check_edges(sheet: Sheet, tag: String) -> int:
	var panel: Rect2 = sheet.panel.get_global_rect()
	var pad: float = sheet.panel.get_theme_stylebox(&"panel").get_margin(SIDE_RIGHT)
	var edge: float = panel.end.x - pad
	var left_gap: float = sheet.content.get_global_rect().position.x - panel.position.x
	var header: Control = sheet.get_node(^"Panel/Body/Header") as Control
	check_close(_right(header), edge, 0.0, 0.5, "%s: the header ends at the padding" % tag)
	if sheet.close_button.is_visible_in_tree():
		check_close(_right(sheet.close_button), edge, 0.0, 0.5, "%s: the ✕ ends at the padding" % tag)
	check_close(_right(sheet.content), edge, 0.0, 0.5, "%s: the content ends at the padding (%.1f vs %.1f)" % [tag,
		_right(sheet.content), edge])
	check_close(panel.end.x - _right(sheet.content), left_gap, 0.0, 0.5,
		"%s: the content's right gap matches its left gap (%.1f)" % [tag, left_gap])
	check_close(sheet.content.size.x, sheet.content_width(), 0.0, 0.5, "%s: the content is content_width() wide" % tag)
	check_close(sheet.content_width(), sheet.inner_width(), 0.0, 0.01, "%s: content_width() is inner_width()" % tag)
	if sheet.done_button.is_visible_in_tree():
		# 6C (ux §24.1): the feed sheet's two finishes share a row; its last button ends at the padding.
		var footer_button: Control = sheet.done_button
		var feed: FeedSheet = sheet as FeedSheet
		if feed != null and feed.by_hand_button.is_visible_in_tree():
			footer_button = feed.by_hand_button
		check_close(_right(footer_button), edge, 0.0, 0.5, "%s: the footer button ends at the padding" % tag)
	if sheet.footer_box.is_visible_in_tree():
		check_close(_right(sheet.footer_box), edge, 0.0, 0.5, "%s: the footer ends at the padding" % tag)
	if not sheet.is_scrolling():
		return 0
	var bar: VScrollBar = sheet.scroll.get_v_scroll_bar()
	check(bar.is_visible_in_tree(), "%s: a scrolling sheet shows its bar" % tag)
	var r: Rect2 = bar.get_global_rect()
	check(r.position.x >= edge - 0.5 and r.end.x <= edge + sheet.scrollbar_width() + 0.5,
		"%s: the bar sits in the padding [%.1f..%.1f], %.1f pt from the edge" % [tag, r.position.x, r.end.x,
		panel.end.x - r.end.x])
	return 1


func test_header_content_and_footer_end_together_still_or_scrolling() -> void:
	for device: String in H.DEVICES:
		for sc: float in SCALES:
			await boot("at_peak", device)
			ui.set_text_scale(sc)
			await H.settle(tree, 3)
			var counts: Array[int] = [0, 0]
			for id: StringName in SHEETS:
				var tag: String = "%s %d%% %s" % [device, roundi(sc * 100.0), id]
				ui.open_sheet(id)
				var sheet: Sheet = ui.sheets.sheet(id)
				await _until_settled(sheet)
				counts[_check_edges(sheet, tag)] += 1
				if sheet is SettingsSheet:
					# A license page always scrolls.
					var settings := sheet as SettingsSheet
					settings.open_license(LicenseText.file_blocks(LicenseText.FIGTREE_OFL, ""),
						&"CREDITS_FIGTREE_NAME", "")
					await _until_settled(sheet)
					counts[_check_edges(sheet, tag + " license")] += 1
				sheet.close()
				await _until_settled(sheet)
			var tag2: String = "%s %d%%" % [device, roundi(sc * 100.0)]
			check(counts[0] >= 1 and counts[1] >= 1, "%s: still and scrolling sheets both checked (%d, %d)" % [tag2,
				counts[0], counts[1]])
			await _teardown()
