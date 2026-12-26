extends SliceUiCase
## Phase 7, D-080's two leftovers, on every sheet page, not only one (T3):
## 1. Still or scrolling, the header, the content and the footer end at the panel's padding, 20 pt from the
##    screen's right edge, the same gap as on the left.
## 2. A sliding sheet is never 1 pt short. At every slide step the panel is exactly its settled height, and when
##    the body re-sorts mid-slide (a content change, as on a first open or a settings page filling in) the scroll
##    area keeps its settled height, so the bar and the fade never show on a still sheet. Before the fix the engine's
##    edge math made a 283 pt panel 282.99994 at some steps, the body's box layout cut it to a whole point, and the
##    place sheet stayed 1 pt short after the slide ended (scroll 133 for 134 of content, bar and fade shown).
## The gate's sizes (D-109): the SE 3 and the 17 Pro Max, at 100% and 150% for the edges, at 100% for the slide.

const DEVICES: Array[String] = ["iphone_se_375x667", "iphone_17_pro_max_440x956"]
const SCALES: Array[float] = [1.0, 1.5]
## Slide steps per page; the offset spreads them over uneven fractions of the sheet's height.
const SLIDE_STEPS: int = 40
const SLIDE_OFFSET: float = 0.37


func _teardown() -> void:
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await tree.process_frame


func _settled(sheet: Sheet) -> void:
	for i: int in 200:
		var filling: bool = sheet is SettingsSheet and (sheet as SettingsSheet).is_filling()
		if not sheet.is_animating() and not filling:
			break
		await tree.process_frame
	await H.settle(tree, 3)


## Every sheet and every page a player can reach in one: [tag, opener returning the open sheet].
func _pages() -> Array[Array]:
	var flow: FlowSheet = ui.flow_sheet
	return [
		["environment", func() -> Sheet: ui.open_sheet(&"environment"); return ui.place_sheet],
		["inspect", func() -> Sheet: ui.open_sheet(&"inspect"); return ui.inspect_sheet],
		["inspect result", func() -> Sheet: ui.inspect_sheet.open_to(&"bubbles"); return ui.inspect_sheet],
		["journal", func() -> Sheet: ui.open_sheet(&"journal"); return ui.journal_sheet],
		["journal rename", func() -> Sheet:
			ui.open_sheet(&"journal")
			ui.journal_sheet.show_rename()
			return ui.journal_sheet],
		["settings", func() -> Sheet: ui.open_sheet(&"settings"); return ui.settings_sheet],
		["settings privacy", func() -> Sheet:
			ui.open_sheet(&"settings")
			ui.settings_sheet.open_privacy()
			return ui.settings_sheet],
		["settings credits", func() -> Sheet:
			ui.open_sheet(&"settings")
			ui.settings_sheet.open_credits()
			return ui.settings_sheet],
		["settings parts", func() -> Sheet:
			ui.open_sheet(&"settings")
			ui.settings_sheet.open_parts()
			return ui.settings_sheet],
		["settings erase", func() -> Sheet:
			ui.open_sheet(&"settings")
			ui.settings_sheet.open_erase()
			return ui.settings_sheet],
		["flow note", func() -> Sheet: flow.start_new_game(); return flow],
		["flow naming", func() -> Sheet: flow._show(&"naming"); return flow],
		["flow mold", func() -> Sheet: flow.show_event(event(&"mold_found", &"attention", 9001)); return flow],
		["flow confirm", func() -> Sheet: flow.start_discard(); return flow],
		["flow restart", func() -> Sheet: flow._show(&"restart"); return flow],
		["flow timelapse", func() -> Sheet: flow.show_tour_page(&"timelapse"); return flow],
		["flow handoff", func() -> Sheet: flow.show_tour_page(&"handoff"); return flow],
	]


func _right(c: Control) -> float:
	return c.get_global_rect().end.x


## Returns 1 when the page scrolls, 0 when it holds still.
func _check_edges(sheet: Sheet, screen_w: float, tag: String) -> int:
	var pad: float = sheet.panel.get_theme_stylebox(&"panel").get_margin(SIDE_RIGHT)
	var edge: float = sheet.panel.get_global_rect().end.x - pad
	var left_gap: float = sheet.content.get_global_rect().position.x - sheet.get_global_rect().position.x
	check_close(screen_w - _right(sheet.content), 20.0, 0.0, 0.5, "%s: the content ends 20 pt from the right (%.1f)" % [
		tag, screen_w - _right(sheet.content)])
	check_close(screen_w - _right(sheet.content), left_gap, 0.0, 0.5, "%s: the right gap matches the left (%.1f)" % [tag,
		left_gap])
	var header: Control = sheet.get_node(^"Panel/Body/Header") as Control
	check_close(_right(header), edge, 0.0, 0.5, "%s: the header ends at the padding" % tag)
	if sheet.close_button.is_visible_in_tree():
		check_close(_right(sheet.close_button), edge, 0.0, 0.5, "%s: the close button ends at the padding" % tag)
	if sheet.done_button.is_visible_in_tree():
		check_close(_right(sheet.done_button), edge, 0.0, 0.5, "%s: the footer button ends at the padding" % tag)
	if sheet.footer_box.is_visible_in_tree():
		check_close(_right(sheet.footer_box), edge, 0.0, 0.5, "%s: the footer ends at the padding" % tag)
	check_close(sheet.content.size.x, sheet.inner_width(), 0.0, 0.5, "%s: the content is inner_width() wide" % tag)
	# The panel settles exactly at open_top(), so the jar band (which ends at open_top()) meets it.
	check_eq(sheet.panel.position.y, sheet.open_top(), "%s: the panel rests at open_top()" % tag)
	return 1 if sheet.is_scrolling() else 0


## Steps the slide through the open's range. Each step re-sorts the body, as a content change mid-slide does.
func _check_slide(sheet: Sheet, tag: String) -> void:
	var body: VBoxContainer = sheet.get_node(^"Panel/Body") as VBoxContainer
	var want_panel: float = sheet.panel.size.y
	var want_scroll: float = sheet.scroll.size.y
	var want_scrolling: bool = sheet.is_scrolling()
	var bar: VScrollBar = sheet.scroll.get_v_scroll_bar()
	var exact: int = 0
	var short: int = 0
	var flips: int = 0
	var first: String = ""
	UiMotion.reduce = false
	for i: int in SLIDE_STEPS:
		var v: float = 1.0 - (float(i) + SLIDE_OFFSET) / float(SLIDE_STEPS)
		sheet._set_slide(v)
		sheet.panel.queue_sort()
		body.queue_sort()
		await tree.process_frame
		if sheet.panel.size.y == want_panel:
			exact += 1
		if sheet.scroll.size.y != want_scroll:
			short += 1
		var cue: bool = sheet.is_scrolling() or bar.visible or sheet._fade.visible
		if not want_scrolling and cue:
			flips += 1
		if first == "" and (sheet.panel.size.y != want_panel or sheet.scroll.size.y != want_scroll):
			first = " (first at slide %.3f: panel %.5f, scroll %.1f)" % [v, sheet.panel.size.y, sheet.scroll.size.y]
	sheet._set_slide(0.0)
	await H.settle(tree, 2)
	UiMotion.reduce = true
	check_eq(exact, SLIDE_STEPS, "%s: the panel is exactly %.2f pt at every slide step%s" % [tag, want_panel, first])
	check_eq(short, 0, "%s: the scroll area keeps its %.0f pt at every step%s" % [tag, want_scroll, first])
	if not want_scrolling:
		check_eq(flips, 0, "%s: a still sheet shows no bar or fade mid-slide" % tag)
	check_eq(sheet.scroll.size.y, want_scroll, "%s: the slide ends with the scroll area at rest" % tag)
	check_eq(sheet.is_scrolling(), want_scrolling, "%s: and the same overflow cue as at rest" % tag)


## One boot per device, both text sizes in it (OD-57: the gate's time).
func test_every_sheet_page_ends_20_pt_from_the_right_and_never_slides_short() -> void:
	for device: String in DEVICES:
		await boot("at_peak", device)
		var screen_w: float = ui.get_global_rect().end.x
		for sc: float in SCALES:
			ui.set_text_scale(sc)
			await H.settle(tree, 3)
			var counts: Array[int] = [0, 0]
			for row: Array in _pages():
				var tag: String = "%s %d%% %s" % [device, roundi(sc * 100.0), row[0]]
				var opener: Callable = row[1]
				var sheet: Sheet = opener.call()
				await _settled(sheet)
				check(sheet.is_open(), "%s: opens" % tag)
				counts[_check_edges(sheet, screen_w, tag)] += 1
				if is_equal_approx(sc, 1.0):
					await _check_slide(sheet, tag)
				sheet.close()
				await _settled(sheet)
			check(counts[0] >= 10 and counts[1] >= 1, "%s %d%%: still and scrolling pages both checked (%d, %d)" % [
				device, roundi(sc * 100.0), counts[0], counts[1]])
		await _teardown()
