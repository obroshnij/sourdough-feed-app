extends SliceUiCase
## AC-35.4, the feed sheet's open cost: the Feed button's touch-down computes the opening preview (its peak
## forecast simulates hours ahead), so the open frame reuses it. A state change or a new minute makes the open
## compute its own; the tour never prewarms. Owner: T3.


func _boot_unlocked() -> void:
	await boot_new()
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	await H.settle(tree, 3)


func _release(b: ActionBarButton) -> void:
	b.button_up.emit()
	b.pressed.emit()
	await wait(0.4)


func test_touch_down_prewarms_and_the_open_reuses_it() -> void:
	await _boot_unlocked()
	var sheet: FeedSheet = ui.feed_sheet
	var b: ActionBarButton = ui.hud.bar_button(&"feed")
	b.button_down.emit()
	var warm: FeedPreview = sheet._warm
	check(warm != null, "touch-down computes the opening preview")
	b.button_down.emit()
	check(sheet._warm == warm, "a second touch-down in the same minute reuses it")
	await _release(b)
	check(sheet.is_open(), "the tap opens the feed sheet")
	check(sheet.preview == warm, "the open uses the warm preview")
	check(sheet._warm == null, "once")
	var fresh: FeedPreview = session.preview_feed(session.last_feed_action().copy(), sheet.answer)
	for field: String in ["kept_g", "flour_g", "water_g", "discard_g", "window_key", "timing", "fit_key"]:
		check_eq(sheet.preview.get(field), fresh.get(field), "the same %s as an open without it" % field)
	sheet.close()
	await wait(0.4)


func test_a_state_change_or_a_new_minute_drops_it() -> void:
	await _boot_unlocked()
	var sheet: FeedSheet = ui.feed_sheet
	var b: ActionBarButton = ui.hud.bar_button(&"feed")
	b.button_down.emit()
	check(sheet._warm != null, "warm")
	clock.advance(3600)
	session.tick()
	check(sheet._warm == null, "a sim step (state_changed) drops it")
	b.button_down.emit()
	var warm: FeedPreview = sheet._warm
	check(warm != null, "warm again")
	clock.advance(120)
	await _release(b)
	check(sheet.is_open(), "open")
	check(sheet.preview != null and sheet.preview != warm, "a new minute: the open computes its own")
	sheet.close()
	await wait(0.4)


func test_the_tour_never_prewarms() -> void:
	await _boot_unlocked()
	var sheet: FeedSheet = ui.feed_sheet
	sheet.tour = true
	sheet.prewarm()
	check(sheet._warm == null, "no prewarm in the tour (its open plans a fixed feed)")
	sheet.tour = false
