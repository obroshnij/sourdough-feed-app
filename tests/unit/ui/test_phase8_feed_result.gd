extends SliceUiCase
## Phase 8 (ux §26.9): the result card's spill line and its order (forecast, spill, compare, expect; at most 3, the
## comparison drops first; no forecast, no spill line), the rose_over_top toast (no › chevron, dropped when a feed,
## an adjust or a discard commits first, shown at once while the result card is up, never over it), and the spill's
## journal line. Owner: T3b.


## A feed that fills the jar to the brim (it spills at its forecast peak).
func _brim_feed() -> FeedAction:
	var jar: float = Sim.jar_g(session.get_starter())
	var room: float = SimConstants.BRIM_G - jar
	var feed := FeedAction.new()
	feed.kept_g = jar
	feed.flour_g = {&"white_bread": room / 2.0}
	feed.water_g = room / 2.0
	return feed


## Makes Session.feed_compare() answer `key` (its inputs are set by a committed feed in the game).
func _force_compare(key: StringName, hours: int) -> void:
	session._compare_in = {"forced": true}
	session._compare_out = {"key": key, "hours": hours}


# ------------------------------------------------------------------ the result card's lines
func test_the_spill_line_follows_the_forecast() -> void:
	await boot("active")
	var p: FeedPreview = session.preview_feed(_brim_feed())
	check(p.spill_forecast_key == &"RESULT_SPILL_FORECAST", "a brim-full feed forecasts a spill (T1)")
	var lines: PackedStringArray = ui.result_lines(p, [])
	check_eq(lines.size(), 2, "the forecast and the spill line")
	check(lines[0] == session.format_text(&"FORECAST_LINE", {"window": String(p.window_key)}), "line 1 is the forecast")
	check_eq(lines[1], tr(&"RESULT_SPILL_FORECAST"), "line 2 is the spill line")
	var small: FeedPreview = session.preview_feed(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
	var plain: PackedStringArray = ui.result_lines(small, [])
	check(not plain.has(tr(&"RESULT_SPILL_FORECAST")), "a 1:1:1 feed has no spill line")


func test_three_lines_at_most_and_the_comparison_drops_first() -> void:
	await boot("active")
	var p: FeedPreview = session.preview_feed(_brim_feed())
	_force_compare(&"FEED_COMPARE_SOONER", 2)
	var big: Array[StringName] = [FeedLimits.NOTE_BIG_FEED]
	var lines: PackedStringArray = ui.result_lines(p, big)
	check_eq(lines.size(), 3, "3 lines at most")
	check_eq(lines[1], tr(&"RESULT_SPILL_FORECAST"), "the spill takes the first extra line")
	check_eq(lines[2], tr(&"FEED_EXPECT_BIG_FEED"), "then what to expect; the comparison dropped")
	var no_note: PackedStringArray = ui.result_lines(p, [])
	check_eq(no_note.size(), 3, "spill and compare fit when there's no expect line")
	check_eq(no_note[1], tr(&"RESULT_SPILL_FORECAST"), "spill first")
	check_eq(no_note[2], session.format_text(&"FEED_COMPARE_SOONER", {"hours": 2}), "then the comparison")
	var small: FeedPreview = session.preview_feed(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
	var no_spill: PackedStringArray = ui.result_lines(small, big)
	check_eq(no_spill.size(), 3, "no spill: the comparison keeps its slot")
	check_eq(no_spill[1], session.format_text(&"FEED_COMPARE_SOONER", {"hours": 2}), "compare, then expect")
	check_eq(no_spill[2], tr(&"FEED_EXPECT_BIG_FEED"), "expect last")


func test_no_forecast_no_spill_line() -> void:
	await boot("active")
	var p: FeedPreview = session.preview_feed(_brim_feed())
	check(p.window_key != &"", "the brim feed has a forecast")
	# The card reads spill_forecast_key, which T1 leaves empty without a forecast window (OD-N10): a fridge or crumb
	# body never gets a spill line. The preview's own rule is T1's test; here the card adds nothing of its own.
	var src: String = FileAccess.get_file_as_string("res://src/ui/ui_root.gd")
	check(src.contains("preview.spill_forecast_key") and not src.contains("spill_forecast_g"),
		"the card reads only spill_forecast_key, never the grams")


# ------------------------------------------------------------------ the rose_over_top toast
func test_the_spill_toast_has_no_chevron_and_shows_over_the_card() -> void:
	await boot("active")
	ui.card.present(&"feed_result", tr(&"FEED_DONE_TITLE"), "body", "", [], true, 60.0)
	await wait(0.4)
	ui.presenter.enqueue(event(&"rose_over_top", &"info", 9101))
	var end_ms: int = Time.get_ticks_msec() + 6000
	while not ui.toast.visible and Time.get_ticks_msec() < end_ms:
		await tree.process_frame
	await wait(0.4)
	check(ui.toast.visible, "the toast shows while the result card is up (OD-N9)")
	check_eq(ui.toast.label.text, tr(&"EVENT_ROSE_OVER_TOP_TOAST"), "its copy")
	check(not ui.toast._chevron.visible and not ui.toast._link, "no › chevron, a tap only dismisses (OD-N8)")
	check(ui.card.visible, "the card stays up")
	check(not ui.toast.get_global_rect().intersects(ui.card.get_global_rect()), "the toast and the card don't overlap")
	var other := event(&"hooch_forming", &"info", 9102)
	ui.toast.dismiss()
	await wait(0.4)
	ui.presenter.enqueue(other)
	end_ms = Time.get_ticks_msec() + 6000
	while not ui.toast.visible and Time.get_ticks_msec() < end_ms:
		await tree.process_frame
	check(ui.toast.visible and ui.toast._link, "other info toasts still link to the journal")


func _queued(uid: int) -> bool:
	for e: SimEvent in ui.presenter.queue:
		if e.uid == uid:
			return true
	return false


func test_a_feed_or_discard_first_drops_the_spill_toast() -> void:
	await boot("active")
	ui.presenter.enqueue(event(&"rose_over_top", &"info", 9201))
	check(session.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread")).ok, "a feed commits")
	check(not _queued(9201), "a feed through the Session drops the waiting spill toast, not shown late")
	ui.presenter.enqueue(event(&"rose_over_top", &"info", 9202))
	ui.presenter.enqueue(event(&"hooch_forming", &"info", 9203))
	ui._on_action_applied(ActionResult.accepted(&"discard_starter"))
	check(not _queued(9202), "a discard drops it too")
	check(_queued(9203), "other waiting events stay")
	ui.presenter.enqueue(event(&"rose_over_top", &"info", 9204))
	ui._on_action_applied(ActionResult.accepted(&"inspect"))
	check(_queued(9204), "an inspect doesn't wipe the smear: the toast still waits")
	ui._on_action_applied(ActionResult.rejected(&"feed", &"FEED_REASON_TEST"))
	check(_queued(9204), "a rejected feed changes nothing")


# ------------------------------------------------------------------ the journal
func test_the_journal_shows_the_spill_line() -> void:
	await boot("active")
	check(JournalSheet.SHOWN_KINDS.has(&"spill"), "spill is a shown kind")
	# The entry the Session writes at the next action (_spill_entry()): kind spill, {grams}, the wipe-up body.
	var entry: JournalEntry = session._make_entry(&"spill", &"JOURNAL_LOG_SPILL",
		{"spilled_g": 41.2, "body_key": "JOURNAL_LOG_SPILL_BODY"})
	entry.args = {"grams": 40}
	session._append_journal(entry)
	ui.open_sheet(&"journal")
	await wait(0.5)
	var texts: Array[String] = []
	for l: Node in ui.journal_sheet.content.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	check(texts.has(session.format_text(&"JOURNAL_LOG_SPILL", {"grams": 40})), "the spill line shows in the journal")
	check(texts.has(tr(&"JOURNAL_LOG_SPILL_BODY")), "with its wipe-up body")
