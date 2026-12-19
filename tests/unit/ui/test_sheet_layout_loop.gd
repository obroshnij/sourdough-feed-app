extends SliceUiCase
## QA-P5-2's crash (test_jar_band.gd on the Phase 5 merge): on the SE at 150% text, opening the feed sheet (full)
## then the place sheet never left the frame. A place card's height follows its wrapped text at its own width
## (AC-24.2), the width hung on whether the scrollbar showed, the fit sheet followed the content's height, and a
## 1 pt rounding miss mid-slide flipped the bar on every step, until the engine's message queue overflowed.
## Sheet now keeps the bar's width free (content is always content_width() wide), and a sheet that changes
## height more than MAX_REMEASURES_PER_FRAME times in a frame stops and reports one error. Owner: T3.

const SE: String = "iphone_se_375x667"


## The sequence that crashed, through the HUD buttons like a finger. The feed sheet went with 6D (D-115), so the
## full journal sheet stands in for it before Place.
func test_full_sheet_then_place_at_150_on_the_se_settles() -> void:
	await boot("at_peak", SE)
	ui.set_text_scale(1.5)
	await H.settle(tree, 3)
	await tap_action(&"journal")
	check(ui.sheets.current_id() == &"journal", "the journal sheet opened")
	check(ui.sheets.sheet(&"journal").height_kind == Sheet.Height.FULL, "the journal sheet is full")
	ui.sheets.close_current()
	await wait(0.4)
	await tap_action(&"environment")
	var place: Sheet = ui.sheets.sheet(&"environment")
	if not check(ui.sheets.current_id() == &"environment", "the place sheet opened after the full sheet"):
		return
	await _until_settled(place)
	var h: float = place.panel.size.y
	await H.settle(tree, 10)
	check_close(place.panel.size.y, h, 0.0, 0.01, "the place sheet keeps its height once settled")
	check_close(place.content.size.x, place.content_width(), 0.0, 0.5,
		"the place content is content_width() wide (%.1f)" % place.content.size.x)


## The invariant that breaks the loop: a sheet's content width never depends on whether it scrolls.
func test_content_keeps_its_width_whether_or_not_it_scrolls() -> void:
	var seen_scrolling: bool = false
	var seen_still: bool = false
	for device: String in [SE, "iphone_17e_390x844"]:
		for sc: float in [1.0, 1.5]:
			await boot("at_peak", device)
			ui.set_text_scale(sc)
			await H.settle(tree, 3)
			for id: StringName in [&"environment", &"inspect", &"journal", &"settings"]:
				var tag: String = "%s %d%% %s" % [device, roundi(sc * 100.0), id]
				ui.open_sheet(id)
				var sheet: Sheet = ui.sheets.sheet(id)
				await _until_settled(sheet)
				if sheet.is_scrolling():
					seen_scrolling = true
				else:
					seen_still = true
				check_close(sheet.content.size.x, sheet.content_width(), 0.0, 0.5,
					"%s: content %.1f wide, content_width() %.1f, scrolling %s" % [tag, sheet.content.size.x,
					sheet.content_width(), sheet.is_scrolling()])
				sheet.close()
				await wait(0.4)
			ui.get_parent().queue_free()
			ui = null
			session.queue_free()
			session = null
			await tree.process_frame
	check(seen_scrolling and seen_still, "both a scrolling and a still sheet were checked")


## A content whose height flips every time the sheet's height changes: the same loop, built on purpose. The
## sheet must stop it inside its frame with one error. The flipper gives up after 400 flips, so a missing
## guard fails this test instead of hanging the suite.
func test_a_height_feedback_loop_ends_in_its_frame_with_one_error() -> void:
	var holder := Control.new()
	holder.size = H.device_size("iphone_17e_390x844")
	tree.root.add_child(holder)
	var sheet := Sheet.new()
	sheet.sheet_id = &"loop_probe"
	sheet.height_kind = Sheet.Height.FIT
	holder.add_child(sheet)
	var flipper := Control.new()
	flipper.custom_minimum_size = Vector2(0.0, 100.0)
	sheet.content.add_child(flipper)
	sheet.open()
	await _until_settled(sheet)
	var flips: Array[int] = [0]
	sheet.height_changed.connect(func(_id: StringName) -> void:
		if flips[0] < 400:
			flips[0] += 1
			flipper.custom_minimum_size.y = 130.0 if flipper.custom_minimum_size.y < 115.0 else 100.0)
	expect_error("a layout feedback loop")
	var frame: int = Engine.get_process_frames()
	flipper.custom_minimum_size.y = 130.0
	await tree.process_frame
	check(Engine.get_process_frames() > frame, "the frame ended")
	check_eq(flips[0], Sheet.MAX_REMEASURES_PER_FRAME,
		"the sheet followed its content %d times, then stopped" % Sheet.MAX_REMEASURES_PER_FRAME)
	await H.settle(tree, 2)
	check_eq(flips[0], Sheet.MAX_REMEASURES_PER_FRAME, "nothing restarted the loop in the next frames")
	holder.free()


func _until_settled(sheet: Sheet, max_frames: int = 120) -> void:
	for i: int in max_frames:
		if not sheet.is_animating():
			break
		await tree.process_frame
	await H.settle(tree, 2)
