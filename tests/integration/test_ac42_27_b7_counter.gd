extends CounterCase
## QA, 6D (test-plan AC-42.27, AC-13.7, AC-13.8; D-115, D-116, D-121): B7's feed is what the player commits at the
## counter, through the real Session and UI on the skip path (I know starters, That's its name: the counter opens
## by itself). T3 tests the coaches (test_onboarding, test_phase6d_counter); the Session half is in
## test_ac13_onboarding. Here: "Do it for me" commits the repeat's first feed, a player's own feed commits exactly
## its draft (not 50/50/50 g), and either way it is on time, with one day-one entry, and the tour is over.


func test_ac_42_27_do_it_for_me_commits_the_repeats_first_feed() -> void:
	if not await _skip_to_counter():
		return
	var want: Dictionary = session.repeat_feed_action().to_dict()
	check_eq(want, session.get_feed_recipe().first_feed.to_dict(), "the repeat's first feed is the recipe's")
	await do_it_at_counter()
	check_eq(session.get_history().real_feeds, 1, "one feed in 3 taps")
	_check_feed(want, "Do it for me")


func test_ac_42_27_a_players_own_feed_in_b7_commits_exactly_that() -> void:
	if not await _skip_to_counter():
		return
	var default: Dictionary = session.repeat_feed_action().to_dict()
	await lid_off()
	op(JarDraft.OP_POUR_OUT, 20.0)
	pick(&"whole_wheat")
	op(JarDraft.OP_POUR_FLOUR, 30.0)
	op(JarDraft.OP_POUR_WATER, 24.0)
	await tree.process_frame
	var d: JarDraft = draft()
	if not check(d != null and d.commit_kind() == JarDraft.COMMIT_FEED, "the draft is a feed"):
		return
	var want: Dictionary = d.to_action().to_dict()
	check(want != default, "not the default 50/50/50 g: %s" % str(want))
	var ends: Array[Dictionary] = await lid_on()
	check(ends.size() == 1 and ends[0]["ending"] == JarDraft.ENDING_APPLIED and ends[0]["ok"], "applied: %s" % str(ends))
	await H.settle(tree)
	check_eq(session.get_history().real_feeds, 1, "one feed")
	_check_feed(want, "the player's own")


# ------------------------------------------------------------------ helpers

## A first run on the skip path: the note's "I know starters", then "That's its name". The counter opens by itself.
func _skip_to_counter() -> bool:
	if not require(&"p6d_core"):
		return false
	await boot_new()
	await wait(0.3)
	var fs: FlowSheet = ui.flow_sheet
	if not check(fs.is_open() and fs.page == &"note", "M.'s note shows first"):
		return false
	fs._secondary.pressed.emit()
	await wait(0.3)
	if not check(fs.page == &"naming", "'I know starters' goes to naming"):
		return false
	fs.done_button.pressed.emit()
	await wait(0.5)
	check_eq(session.get_history().onboarding_path, &"skip", "the skip path")
	if not check(ui.hand_feeding(), "the counter opens by itself"):
		return false
	# The flow keeps its real clock: "Do it for me" plays in real time (UiMotion.time_scale).
	flow = ui.get(&"hand_flow") as Node
	flow.connect(&"ended", _on_ended)
	return true


## The last feed is `want` field by field, on time, with one day-one entry (the skip body), and the tour is over.
func _check_feed(want: Dictionary, tag: String) -> void:
	var h: PlayerHistory = session.get_history()
	var last: FeedAction = FeedAction.from_dict(h.last_feed) if not h.last_feed.is_empty() else null
	check_eq(last.to_dict() if last != null else {}, want, "%s: the feed applied is the one committed" % tag)
	var feeds: Array[JournalEntry] = []
	var day_one: Array[JournalEntry] = []
	for e: JournalEntry in session.get_journal():
		if e.kind == &"feed":
			feeds.append(e)
		if String(e.data.get("milestone", "")) == "day_one":
			day_one.append(e)
	if check_eq(feeds.size(), 1, "%s: one feed entry" % tag):
		check_eq(String(feeds[0].data.get("timing", "")), "on_time", "%s: B7's feed is on time (AC-13.7)" % tag)
	if check_eq(day_one.size(), 1, "%s: one day-one entry (AC-13.8)" % tag):
		check_eq(String(day_one[0].data.get("body_key", "")), "JOURNAL_DAY_ONE_SKIP_BODY", "%s: the skip body" % tag)
	check(not ui.onboarding.active, "%s: the tour is over" % tag)
	check(not ui.hand_feeding(), "%s: the counter is closed" % tag)
