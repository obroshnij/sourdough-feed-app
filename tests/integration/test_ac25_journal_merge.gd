extends SliceCase
## AC-25.3 and AC-25.5 (OD-22, GameSession.MOVE_MERGE_S): quick place moves share one journal line.
## - 25.3: the merge window lives in the journal itself (the newest line's time), so a merged line survives a
##   close, a kill, and a kill inside the save; a move inside the window after a relaunch still merges, and a
##   move after it starts a new line.
## - 25.5: SAVE-13 under flipping. A day of 50 flips a minute: the window slides, so the journal grows by a
##   constant, and the save stays inside 128 KB. The worst spacing for the journal is a burst just past the
##   window (every 301 s): each starts a line, so two days of it push the journal into its caps, which must hold
##   without dropping the Day one page or the memorial.

const SIZE_BUDGET: int = 128 * 1024
## A full day of flips (72,000 moves) takes about 74 s on the Mac, so the every-commit gate plays 6 h of it
## (18,000) and a nightly run (--seeds=1000) the whole day. QA ran the full day on 2026-11-28: 10 journal lines
## added (5 of them moves), save.json 13,364 bytes.
const FLIP_MINUTES_GATE: int = 6 * 60
const FLIP_MINUTES_NIGHTLY: int = 24 * 60
const PLACES: Array[StringName] = [&"warm_spot", &"window_sill", &"counter", &"proofing_box"]


func test_ac_25_3_a_merged_move_line_survives_a_reload_and_a_kill() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = mature_phone("merge_reload", 21)
	# The seeded mature starter has earned every unlock, and the first move journals them (one line each). Get
	# that done, an hour before the moves under test.
	check(h.apply(SetEnvironmentAction.to_location(&"warm_spot")).ok, "the first move opens the earned unlocks")
	h.play(HOUR)
	var lines0: int = h.journal_of(&"environment").size()
	check(h.apply(SetEnvironmentAction.to_location(&"window_sill")).ok, "move 1")
	h.clock.advance(40)
	check(h.apply(SetEnvironmentAction.to_location(&"counter")).ok, "move 2, 40 s later")
	var line: JournalEntry = _last_move(h)
	if not check(line != null, "a move line exists"):
		return
	check_eq(h.journal_of(&"environment").size(), lines0 + 1, "two moves, one line")
	var uid: int = line.uid
	var before: String = _journal_text(h.session.build_payload())
	# A close, then a relaunch inside the window: the line is back, bit for bit.
	h.reopen_at(h.clock.now_unix() + 30)
	check_eq(_journal_text(h.session.build_payload()), before, "the journal after a close and relaunch is identical")
	check(h.apply(SetEnvironmentAction.to_location(&"proofing_box")).ok, "move 3 after the relaunch, inside the window")
	line = _last_move(h)
	check_eq(h.journal_of(&"environment").size(), lines0 + 1, "still one line after the relaunch")
	check_eq(line.uid, uid, "the same line (uid kept)")
	check_eq(line.text_key, &"JOURNAL_LOG_MOVE_PROOFING_BOX", "it names the last place")
	check_eq(str(line.data.get("from_location", "")), "warm_spot", "and keeps where the run started")
	check_eq(roundi(DictReader.float_of(line.data.get("merged_moves", 0))), 3, "three moves merged")
	# A kill with no background save, right after a merged move: the save already holds the merged line.
	h.clock.advance(20)
	check(h.apply(SetEnvironmentAction.to_location(&"counter")).ok, "move 4")
	before = _journal_text(h.session.build_payload())
	h.kill()
	h.clock.advance(15)
	h.launch()
	check_eq(_journal_text(h.session.build_payload()), before, "a kill keeps the merged line exactly")
	check_eq(h.journal_of(&"environment").size(), lines0 + 1, "one line after the kill")
	# A kill inside the save of a merged move, at each fault point: one line, naming the place the save holds.
	for fault: StringName in SaveStore.FAULT_POINTS:
		h.clock.advance(10)
		h.store.fault_point = fault
		var to: StringName = &"warm_spot" if h.session.get_environment().location != &"warm_spot" else &"counter"
		h.apply(SetEnvironmentAction.to_location(to))
		h.kill()
		h.clock.advance(5)
		h.launch()
		var moves: Array[JournalEntry] = h.journal_of(&"environment")
		check_eq(moves.size(), lines0 + 1, "%s: still one line for the window" % fault)
		var place: StringName = h.session.get_environment().location
		check_eq(_last_move(h).text_key, StringName("JOURNAL_LOG_MOVE_%s" % String(place).to_upper()),
			"%s: the line names the place the save holds (%s)" % [fault, place])
	# After the window, a new line.
	h.clock.advance(GameSession.MOVE_MERGE_S + 1)
	var away: StringName = &"warm_spot" if h.session.get_environment().location != &"warm_spot" else &"counter"
	check(h.apply(SetEnvironmentAction.to_location(away)).ok, "a move after the window")
	check_eq(h.journal_of(&"environment").size(), lines0 + 2, "a move after the window starts a new line")


func test_ac_25_5_a_day_of_flips_stays_inside_save_13() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = _named_phone("flips_day")
	var j0: int = h.session.get_journal().size()
	var started: int = Time.get_ticks_msec()
	var flips: int = 0
	# 50 flips a minute between the counter and the warm spot, then the minute's grid tick.
	var minutes: int = FLIP_MINUTES_NIGHTLY if seeds() >= 1000 else FLIP_MINUTES_GATE
	for minute: int in minutes:
		for i: int in 50:
			h.apply(SetEnvironmentAction.to_location(&"warm_spot" if i % 2 == 0 else &"counter"))
			h.clock.advance(1)
			flips += 1
		h.clock.advance(10)
		h.session.tick()
	var ms: int = Time.get_ticks_msec() - started
	var journal: Array[JournalEntry] = h.session.get_journal()
	var moves: int = h.journal_of(&"environment").size()
	var added: int = journal.size() - j0
	print("    AC-25.5 %d flips in %d min: %d journal lines added (%d move lines), save %d bytes, %d ms" % [flips,
		minutes, added, moves, h.bytes_of(SaveStore.FILE_MAIN).size(), ms])
	# The window slides, so only another journal line (a state change, an event) can end a run of moves.
	check(moves <= added - moves + 1, "a new move line only after another line: %d move lines, %d others"
		% [moves, added - moves])
	check(added <= 60, "a day of flips adds a few dozen lines at most (%d)" % added)
	_check_caps(h, "a day of flips")


func test_ac_25_5_bursts_just_past_the_window_hold_the_caps() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = _named_phone("flips_bursts")
	var bursts: int = 0
	var t: int = h.clock.now_unix()
	var end: int = t + 2 * DAY
	while t < end:
		for i: int in 5:
			h.apply(SetEnvironmentAction.to_location(PLACES[(bursts + i) % PLACES.size()]))
			h.clock.advance(1)
		bursts += 1
		# The next burst starts 301 s after this burst's last move: just past the window.
		t = h.clock.now_unix() - 1 + GameSession.MOVE_MERGE_S + 1
		h.play(t - h.clock.now_unix())
	var moves: int = h.journal_of(&"environment").size()
	print("    AC-25.5 %d bursts in 2 days: %d move lines kept, journal %d entries, save %d bytes" % [bursts, moves,
		h.session.get_journal().size(), h.bytes_of(SaveStore.FILE_MAIN).size()])
	check(bursts >= 500, "enough bursts to reach the caps (%d)" % bursts)
	check(h.session.get_journal().size() >= JournalEntry.CAP - 5 or _journal_bytes(h) >= JournalEntry.BYTE_CAP * 9 / 10,
		"the journal reached a cap, so the cap is what holds it")
	_check_caps(h, "2 days of bursts")
	h.reopen_at(h.clock.now_unix() + MIN)
	_check_caps(h, "after a relaunch")


## A named starter (skip path) with a Day one page, a memorial from a lost first starter and a new chapter, so
## the caps have entries they must never drop.
func _named_phone(label: String) -> SliceHarness:
	var h: SliceHarness = phone(label)
	h.launch()
	check(h.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, label + ": named")
	h.apply(feed_111())
	h.reopen_at(T0 + 12 * DAY)
	check_eq(h.state(), &"moldy", label + ": left 12 days, it molds")
	check(h.apply(DiscardStarterAction.new("Juniper")).ok, label + ": a memorial and a new starter")
	h.apply(feed_111())
	return h


func _check_caps(h: SliceHarness, where: String) -> void:
	var journal: Array[JournalEntry] = h.session.get_journal()
	var kinds: Dictionary[StringName, int] = {}
	for e: JournalEntry in journal:
		kinds[e.kind] = kinds.get(e.kind, 0) + 1
	check(journal.size() <= JournalEntry.CAP, "%s: at most %d entries (%d)" % [where, JournalEntry.CAP, journal.size()])
	var bytes: int = _journal_bytes(h)
	check(bytes <= JournalEntry.BYTE_CAP, "%s: journal bytes %d within %d" % [where, bytes, JournalEntry.BYTE_CAP])
	check_eq(kinds.get(&"memorial", 0), 1, "%s: the memorial is never dropped" % where)
	var day_one: int = 0
	for e: JournalEntry in journal:
		if e.kind == &"milestone" and str(e.data.get("milestone", "")) == "day_one":
			day_one += 1
	# One page: the adopted starter's. Its replacement after the loss gets none (AC-27.4, D-070).
	check_eq(day_one, 1, "%s: the Day one page is never dropped, and there is only one" % where)
	var size: int = h.bytes_of(SaveStore.FILE_MAIN).size()
	check(size <= SIZE_BUDGET, "%s: save.json %d bytes within %d" % [where, size, SIZE_BUDGET])


static func _journal_bytes(h: SliceHarness) -> int:
	var n: int = 0
	for e: JournalEntry in h.session.get_journal():
		n += e.saved_bytes()
	return n


static func _last_move(h: SliceHarness) -> JournalEntry:
	var moves: Array[JournalEntry] = h.journal_of(&"environment")
	return moves.back() if not moves.is_empty() else null


static func _journal_text(payload: Dictionary) -> String:
	return SaveCodec.payload_text({"journal": payload.get("journal", [])})
