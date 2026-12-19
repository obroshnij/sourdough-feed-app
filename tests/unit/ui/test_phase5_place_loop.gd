extends SliceUiCase
## The place sheet's layout loop (T2's bisect of QA's test_jar_band crash, from df5a16a): on the SE at 150%,
## the place sheet opened right after the full feed sheet never settled. The cards measured their height at
## their own width, so the scrollbar showing made them wrap taller, the fit sheet grew, the scrollbar hid, the
## cards wrapped shorter, the sheet shrank and the scrollbar showed again, until the message queue ran out and
## Godot crashed (a hang on a phone). The cards now measure at a width from the sheet's geometry that already
## leaves room for the scrollbar. Owner: T3.

## More scrollbar flips than this in one open is the loop. The handler then pins the scrollbar on, which
## breaks the cycle, so a regression fails this test instead of crashing the whole run.
const LOOP_LIMIT: int = 40

var _flips: int = 0
var _broke_loop: bool = false
var _place: PlaceSheet = null


func _on_bar_flip() -> void:
	_flips += 1
	if _flips > LOOP_LIMIT and not _broke_loop:
		_broke_loop = true
		_place.scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS


func _teardown() -> void:
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await tree.process_frame


func _watch_place() -> void:
	_place = ui.sheets.sheet(&"environment") as PlaceSheet
	_flips = 0
	_broke_loop = false
	_place.scroll.get_v_scroll_bar().visibility_changed.connect(_on_bar_flip)


## Once open, the layout holds still: no more scrollbar flips over 10 frames.
func _check_still(tag: String) -> void:
	var before: int = _flips
	await H.settle(tree, 10)
	check_eq(_flips, before, "%s: the scrollbar holds still once the sheet is open" % tag)


func _check_band(tag: String) -> void:
	var band: Rect2 = ui.jar_region()
	var top: float = _place.panel.get_global_rect().position.y - ui.get_global_rect().position.y
	check_close(band.end.y, top, 0.0, 0.5, "%s: the band ends at the place sheet's top (%.1f vs %.1f)" % [tag,
		band.end.y, top])


## The sequence from T2's repro and QA's test_jar_band, with 6D's counter in place of the full feed sheet: Feed
## opens the counter, ✕ closes it, then Place.
func test_place_after_the_counter_on_the_se_at_150() -> void:
	await boot("at_peak", "iphone_se_375x667")
	ui.set_text_scale(1.5)
	await H.settle(tree, 3)
	_watch_place()
	await tap_action(&"feed")
	check(ui.hand_feeding(), "Feed opens the counter at 150% on the SE")
	ui.counter.plate.close_button.pressed.emit()
	await wait(0.4)
	check(not ui.hand_feeding() and ui.hud.action_bar.visible, "✕ closes it and the bar is back")
	_flips = 0
	await tap_action(&"environment")
	await H.settle(tree, 3)
	check(not _broke_loop, "the place sheet settles (the scrollbar flipped %d times, the loop pinned it)" % _flips)
	await _check_still("SE 150%")
	check(ui.sheets.current_id() == &"environment", "the place sheet is open")
	_check_band("SE 150%")


## Everywhere: a card's height doesn't depend on the scrollbar, and with the scrollbar showing every card is
## still at least as wide as the width it was measured at, so its text fits.
func test_card_heights_ignore_the_scrollbar_on_every_device_and_size() -> void:
	for device: String in H.DEVICES:
		for sc: float in TypeScale.SCALES:
			var tag: String = "%s %d%%" % [device, roundi(sc * 100.0)]
			await boot("at_peak", device)
			ui.set_text_scale(sc)
			await H.settle(tree, 3)
			_watch_place()
			await tap_action(&"feed")
			# 6D: Feed opens the counter (D-115); ✕ closes it.
			ui.counter.plate.close_button.pressed.emit()
			await wait(0.4)
			_flips = 0
			await tap_action(&"environment")
			await H.settle(tree, 3)
			check(not _broke_loop, "%s: the place sheet settles (%d flips)" % [tag, _flips])
			await _check_still(tag)
			_check_band(tag)
			var heights: Dictionary[StringName, float] = {}
			for p: StringName in _place.cards:
				heights[p] = _place.cards[p].custom_minimum_size.y
			var mode: ScrollContainer.ScrollMode = _place.scroll.vertical_scroll_mode
			_place.scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
			await H.settle(tree, 3)
			for p: StringName in _place.cards:
				var c: ChoiceButton = _place.cards[p]
				if not c.is_visible_in_tree():
					continue
				check_eq(c.custom_minimum_size.y, heights[p], "%s: the %s card's height with the scrollbar" % [tag, p])
				check(c.size.x >= c.wrap_width - 0.5, "%s: the %s card is at least its measured width (%.1f, %.1f)" % [
					tag, p, c.size.x, c.wrap_width])
				check(c.text_fits(), "%s: the %s card's text fits with the scrollbar showing" % [tag, p])
			_place.scroll.vertical_scroll_mode = mode
			_place.scroll.get_v_scroll_bar().visibility_changed.disconnect(_on_bar_flip)
			ui.sheets.close_current()
			await wait(0.4)
			await _teardown()
