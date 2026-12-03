extends SliceUiCase
## Phase 4 exit rows for T3 (test-plan §3A.15, D-069): 13.10, 13.13, 14.7, 23.3 (UI half), 24.2, 24.7, plus
## the tour-page gear, the trait row, the 28 pt volume thumb and the HUD variant ease.


func _boot_unlocked(device: String = "iphone_17e_390x844") -> void:
	await boot_new(device)
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	await H.settle(tree, 3)


func _until(cond: Callable, max_s: float) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(max_s * 1000.0)
	while not cond.call() and Time.get_ticks_msec() < end_ms:
		await tree.process_frame
	return cond.call()


## 13.13: the full tour in its minimum taps (ux §7: 11, budget 15). Read coaches advance on their own timers,
## as in play with "Keep messages on screen" off, so B3's dismissing tap isn't needed.
func test_13_13_tour_minimum_taps() -> void:
	await boot_new()
	var ob: Onboarding = ui.onboarding
	var flow: FlowSheet = ui.flow_sheet
	var taps: int = 0
	await _until(func() -> bool: return flow.is_open() and flow.page == &"note", 2.0)
	flow.done_button.pressed.emit()
	taps += 1
	check(await _until(func() -> bool: return ob.beat == &"b3", 4.0), "B2 advances by itself")
	await tap_action(&"smell")
	taps += 1
	check(await _until(func() -> bool: return ob.beat == &"b5", 4.0), "B3's read coach times out")
	await tap_action(&"inspect")
	taps += 1
	ui.inspect_sheet.chips[&"bubbles"].pressed.emit()
	taps += 1
	await wait(0.3)
	ui.inspect_sheet.done_button.pressed.emit()
	taps += 1
	check(await _until(func() -> bool: return flow.is_open() and flow.page == &"timelapse", 2.0), "B6 page")
	flow.done_button.pressed.emit()
	taps += 1
	await wait(0.1)
	ui.skip_pill.pressed.emit()
	var optional: int = 1
	check(await _until(func() -> bool: return flow.is_open() and flow.page == &"naming", 3.0), "B4 naming")
	flow.done_button.pressed.emit()
	taps += 1
	check(await _until(func() -> bool: return ob.beat == &"b7", 2.0), "B7")
	await tap_action(&"feed")
	taps += 1
	ui.feed_sheet.done_button.pressed.emit()
	taps += 1
	check(await _until(func() -> bool: return flow.is_open() and flow.page == &"handoff", 6.0), "B8 page")
	flow.done_button.pressed.emit()
	taps += 1
	check(await _until(func() -> bool: return ob.beat == &"done", 4.0), "the tour ends")
	check(taps <= 11, "the full tour takes %d taps, at most the 11 of ux §7" % taps)
	check(taps + optional <= 15, "within the 15-tap budget with the optional Skip")
	check_eq(session.get_history().real_feeds, 1, "the tour's first feed happened")


## 13.10: after B4 and before the first feed, a relaunch resumes B7 only while the starter is still at_peak.
func test_13_10_relaunch_resumes_b7_only_at_peak() -> void:
	await boot_new()
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"tour")).ok, "named on the tour path at B4")
	check_eq(session.get_snapshot().state, &"at_peak", "the adopted starter is at its peak")
	var ui2: UiRoot = H.mount(tree.root, "iphone_17e_390x844")
	ui2.bind_session(session)
	await H.settle(tree, 3)
	check(ui2.onboarding.active and ui2.onboarding.beat == &"b7", "a relaunch resumes at B7")
	check_eq(ui2.onboarding.coach.label.text, tr(&"ONBOARD_FEED_COACH"), "with its coach")
	check(ui2.feed_sheet.tour, "and the feed sheet in tour mode")
	ui2.onboarding.finish()
	ui2.get_parent().queue_free()
	clock.advance(8 * 3600)
	session.tick()
	check_ne(session.get_snapshot().state, &"at_peak", "hours later it is past its peak")
	var ui3: UiRoot = H.mount(tree.root, "iphone_17e_390x844")
	ui3.bind_session(session)
	await H.settle(tree, 3)
	check(not ui3.onboarding.active, "then the tour is over: no coach may say 'at its peak'")
	check(not ui3.onboarding.coach.is_shown() and ui3.hud.variant == &"normal", "no coach, the normal HUD")
	ui3.get_parent().queue_free()


## 13.10, more: a skip-path save never resumes the tour, and neither does a tour save after its B7 feed.
func test_13_10_no_resume_after_skip_or_feed() -> void:
	await boot_new()
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "named on the skip path")
	check(not ui.onboarding.resume_if_needed(), "a skip-path save doesn't resume (at_peak or not)")
	await after_each()
	await before_each()
	await boot_new()
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"tour")).ok, "named on the tour path")
	check(session.apply(session.last_feed_action()).ok, "the B7 feed")
	check(not ui.onboarding.resume_if_needed(), "after the first feed the tour never resumes")


## 14.7: the forecast in the result block follows the water preset.
func test_14_7_forecast_follows_the_water_preset() -> void:
	await _boot_unlocked()
	ui.open_sheet(&"feed")
	await wait(0.4)
	var sheet: FeedSheet = ui.feed_sheet
	sheet.water_tiles[&"standard"].button_pressed = true
	await H.settle(tree, 2)
	var standard_peak: float = sheet.preview.forecast.peak_min_s
	sheet.water_tiles[&"stiff"].button_pressed = true
	await H.settle(tree, 2)
	check(not is_equal_approx(sheet.preview.forecast.peak_min_s, standard_peak), "a stiff feed forecasts a different peak")
	check_eq(sheet.forecast_label.text, session.format_text(&"FORECAST_LINE", {"window": String(sheet.preview.window_key)}),
		"and the result block shows the new forecast")


## 24.2: on the iPhone SE, everything unlocked plus hooch scrolls; Mix and the result block stay pinned.
func test_24_2_se_scrolls_with_hooch_and_pins_mix() -> void:
	await _boot_unlocked("iphone_se_375x667")
	session.on_background()
	clock.advance(30 * 3600)
	session.on_resume()
	await wait(1.0)
	ui.card.dismiss(true)
	ui.open_sheet(&"feed")
	await wait(0.5)
	var sheet: FeedSheet = ui.feed_sheet
	check(sheet.preview.hooch_step, "a day unfed leaves hooch, so the Hooch row shows")
	check(sheet.is_scrolling(), "on the SE the tiles scroll (ux §8.1: everything + hooch)")
	check(sheet.sheet_height() <= sheet.max_height() + 0.5, "the sheet stays under the 160 pt jar band")
	var screen := Rect2(Vector2.ZERO, H.device_size("iphone_se_375x667"))
	check(screen.encloses(sheet.done_button.get_global_rect()), "Mix is on screen")
	var scroll_end: float = sheet.scroll.get_global_rect().end.y
	check(sheet.discard_label.get_global_rect().position.y >= scroll_end - 0.5, "the result block is below the scroll area, pinned")


## 24.7: every hint the slot can show is one line at 360 pt and 100% text, the forecast hint with every window.
func test_24_7_every_hint_is_one_line_at_360() -> void:
	ui = H.mount(tree.root, "android_360x640")
	await H.settle(tree, 2)
	for snap: StarterSnapshot in H.all_snapshots():
		ui.hud.set_hint_override("")
		ui.apply_snapshot(snap)
		await tree.process_frame
		check_eq(ui.hud.hint_label.get_line_count(), 1, "%s hint '%s' is one line" % [snap.state, ui.hud.hint_label.text])
	var windows: int = 0
	for line: String in FileAccess.get_file_as_string("res://src/i18n/en.csv").split("\n"):
		if not line.begins_with("WINDOW_"):
			continue
		var key: String = line.get_slice(",", 0)
		ui.hud.set_hint_override(tr(&"FORECAST_HINT").format({"window": tr(StringName(key))}))
		await tree.process_frame
		check_eq(ui.hud.hint_label.get_line_count(), 1, "FORECAST_HINT with %s is one line" % key)
		windows += 1
	check(windows > 5, "checked %d windows" % windows)


## 23.3, the UI half: an opaque full sheet sends a zero-height jar region, and closing it brings the band back.
func test_23_3_full_sheet_covers_the_jar() -> void:
	await _boot_unlocked()
	ui.open_sheet(&"journal")
	await wait(0.4)
	var regions: Array = heard(&"jar_region_changed")
	var last: Rect2 = regions.back()
	check_close(last.size.y, 0.0, 0.0, 0.01, "a full sheet sends a zero-height region: the jar is covered")
	ui.sheets.close_current()
	await wait(0.4)
	regions = heard(&"jar_region_changed")
	var after: Rect2 = regions.back()
	check(after.size.y > 100.0, "closing it sends the jar band again")


func test_tour_page_gear_swaps_to_settings_and_back() -> void:
	await boot_new()
	var flow: FlowSheet = ui.flow_sheet
	await _until(func() -> bool: return flow.is_open() and flow.page == &"note", 2.0)
	flow.gear_button.pressed.emit()
	await wait(0.4)
	check(ui.settings_sheet.is_open() and not flow.is_open(), "the gear swaps the page for Settings, no stack")
	ui.settings_sheet.close()
	await wait(0.4)
	check(flow.is_open() and flow.page == &"note", "closing Settings restores the same page")


func test_trait_row_scrolls_and_flashes() -> void:
	await _boot_unlocked()
	check(session.apply(session.last_feed_action()).ok, "a feed, so the journal has lines")
	session._history.dominant_trait = &"patient"
	session._append_journal(session._make_entry(&"event", &"TRAIT_PATIENT_JOURNAL_TITLE",
		{"event_id": "trait_revealed", "body_key": "TRAIT_PATIENT_JOURNAL_BODY"}))
	ui.open_sheet(&"journal")
	await wait(0.4)
	var sheet: JournalSheet = ui.journal_sheet
	check(sheet.trait_row != null and sheet.trait_row.text == tr(&"TRAIT_PATIENT_JOURNAL_TITLE"), "the trait row after the reveal")
	check(sheet.trait_row.icon != null, "with a › to its entry")
	UiMotion.reduce = false
	sheet.trait_row.pressed.emit()
	await tree.process_frame
	var target: Control = sheet.row_for_uid[sheet._trait_uid]
	check(target.modulate != Color.WHITE, "the entry flashes")
	await wait(0.2)
	check(sheet.scroll.get_global_rect().intersects(target.get_global_rect()), "and is scrolled into view")


func test_volume_thumb_and_variant_ease() -> void:
	await _boot_unlocked()
	ui.open_sheet(&"settings")
	await wait(0.4)
	var thumb: Texture2D = ui.settings_sheet.volume_slider.get_theme_icon(&"grabber")
	check_eq(thumb.get_width(), 28, "a 28 pt thumb (ux §17)")
	check(ui.settings_sheet.volume_slider.size.y >= 48.0 - 0.5, "inside a 48 pt hit area")
	ui.sheets.close_current()
	await wait(0.4)
	UiMotion.reduce = false
	var snap: StarterSnapshot = session.get_snapshot()
	snap.empty_jar = true
	ui.apply_snapshot(snap)
	check(ui.hud.is_animating(), "a variant change eases (ux §4, §21.6)")
	check(ui.hud.is_resizing(), "the plate's height eases with it (ux §21.6; test_phase5_hud.gd samples it)")
	await wait(0.4)
	check(not ui.hud.is_animating(), "and settles")
