extends SliceCase
## AC-10.7 for the Phase 4 pairs (§3A.14): an event and a milestone at the same moment show one toast, the
## event's, and the milestone is journal-only. Pairs: `getting_stretchy` with `stage_steady`, `trait_revealed`
## with its milestone, `off_to_nap` with `first_nap`, `waking_up` with `first_wake`.
## game-copy §14.1: a milestone that fires with an event "shows the event and writes no extra entry" (first_nap,
## first_wake, trait_revealed), so the event's own journal entry is the milestone's record. The MVP journal has
## no separate stage milestone line (mvp-scope's minimal journal, D-068), so for `stage_steady` the record is
## the getting_stretchy entry plus the unlock lines that open at `steady` (milestone kind, never a toast).
## Toasts are what the UI draws from event_raised; a milestone has no way onto the screen but the journal.
##
## One phone plays it all through the real Session: the feed that crosses `steady`, a peak, the first fridge
## move, two days in the fridge, out, a feed, and the first rise after it.

const PAIRS: Dictionary[StringName, String] = {
	&"getting_stretchy": "stage_steady", &"trait_revealed": "trait", &"off_to_nap": "first_nap",
	&"waking_up": "first_wake",
}


func test_ac_10_7_each_phase_4_pair_shows_one_toast() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = phone("pairs")
	var s: StarterState = SliceHarness.mature()
	s.maturity = 0.329
	check_eq(h.seed_save(s, null, SliceHarness.seed_for_draw(0.5)), OK, "seeded just below steady")
	h.launch()
	# The steady moment: getting_stretchy and the trait reveal on the same feed.
	var steady: ActionResult = h.apply(feed_111())
	check(_ids(steady.events).has(&"getting_stretchy"), "the feed that crosses steady fires getting_stretchy")
	check(_ids(steady.events).has(&"trait_revealed"), "and reveals the trait")
	var unlock_lines: int = 0
	for e: JournalEntry in h.journal_of(&"milestone"):
		if str(e.data.get("milestone", "")) == "unlock":
			unlock_lines += 1
	check(unlock_lines >= 1, "the steady unlocks are journal lines (%d)" % unlock_lines)
	# The steady day already used its 4 info events (getting_stretchy, trait_revealed, first_rise, peak_now), so
	# the fridge move waits for the next local day, as a player's would.
	h.play(26 * HOUR)
	# The first fridge move: off_to_nap, and no move line of its own (D-067).
	var moves_before: int = h.journal_of(&"environment").size()
	var nap: ActionResult = h.apply(SetEnvironmentAction.to_location(&"fridge"))
	check(_ids(nap.events).has(&"off_to_nap"), "the first fridge move fires off_to_nap")
	check_eq(h.journal_of(&"environment").size(), moves_before, "no separate move line for first_nap")
	h.play_irregular(2 * DAY)
	check(h.apply(SetEnvironmentAction.to_location(&"counter")).ok, "out of the fridge")
	h.play(2 * HOUR)
	check(h.apply(feed_111()).ok, "the wake feed")
	var mark: int = _raised(h).size()
	var woke: int = h.play_until(func() -> bool: return _ids(_raised(h).slice(mark)).has(&"waking_up"), 12 * HOUR)
	check(woke > 0, "waking_up within 12 h of the wake feed")
	check(not _ids(_raised(h).slice(mark)).has(&"first_rise"), "first_rise yields to waking_up at that moment (D-061)")
	h.play(HOUR)
	# Over the whole run: one toast and one journal entry per pair's event, and nothing raised or written under a
	# milestone's own name.
	var raised: Dictionary[StringName, int] = {}
	var all_raised: Array[SimEvent] = _raised(h)
	for e: SimEvent in all_raised:
		raised[e.id] = raised.get(e.id, 0) + 1
	for id: StringName in PAIRS:
		var journaled: int = 0
		for e: JournalEntry in h.journal_of(&"event"):
			if str(e.data.get("event_id", "")) == String(id):
				journaled += 1
		check_eq(journaled, 1, "%s: one journal entry (the record of %s)" % [id, PAIRS[id]])
		check_eq(raised.get(id, 0), 1, "%s: one toast" % id)
	for e: SimEvent in all_raised:
		if PAIRS.has(e.id):
			check_eq(e.presentation(), &"toast", "%s shows as a toast" % e.id)
	for milestone: String in ["first_nap", "first_wake", "stage_steady"]:
		check(not raised.has(StringName(milestone)), "%s is never raised" % milestone)
		for e: JournalEntry in h.session.get_journal():
			if str(e.data.get("milestone", "")) == milestone:
				fail("%s wrote an extra journal entry (game-copy §14.1)" % milestone)
	check(h.session.get_trait() != &"", "a trait was revealed")


static func _ids(events: Array[SimEvent]) -> Array[StringName]:
	var out: Array[StringName] = []
	for e: SimEvent in events:
		out.append(e.id)
	return out


## Every event raised on the Session (what the UI turns into a toast, card or sheet), oldest first.
static func _raised(h: SliceHarness) -> Array[SimEvent]:
	var out: Array[SimEvent] = []
	for rec: Dictionary in h.heard_of(&"event_raised"):
		var args: Array = rec["args"]
		var e: SimEvent = args[0] as SimEvent
		if e != null:
			out.append(e)
	return out
