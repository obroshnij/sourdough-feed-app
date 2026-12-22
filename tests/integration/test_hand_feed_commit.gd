extends CounterCase
## 6D, AC-42.5, HF-09 and HF-15 (architecture §17.2, §17.7; ADR-018; ux §25.9): the counter's one commit, through
## T3's flow and T1's Session with the test as the view (CounterCase).
## - HF-09: the lid twisted on applies exactly the draft's grams, once. The flow's result equals the twin's
##   apply(to_action()) of the same ops field for field (==, no tolerance), the journal's facts and last_feed too.
##   A second lid_changed(&"on") applies nothing.
## - HF-15: the lid's own `snap` (the background) and `auto` (after the ✕) never apply, whatever the draft holds.
##   The feed stays open, and the player's twist later commits it once.
## Gated on p6d_core and T3's counter (the feed sheet gone).

## The HF-09 sequence: every op kind, two bags, odd grams, the hooch-free at_peak jar (150 g at 100%).
const OPS: Array[Array] = [
	[&"pour_out", 103.4], [&"pick", &"rye"], [&"pour_flour", 33.3], [&"pick", &"white_bread"],
	[&"pour_flour", 12.7], [&"pour_water", 41.9], [&"stir_to", 1.0],
]


func test_hf_09_one_commit_applies_exactly_the_grams_once() -> void:
	if not ready_6d():
		return
	if not await mount_counter(FIXTURE, true):
		return
	if not check(await open_counter(), "Feed opens the counter"):
		return
	await lid_off()
	var t: JarDraft = twin_open()
	if t == null:
		return
	for o: Array in OPS:
		var id: StringName = o[0]
		if id == &"pick":
			var bag: StringName = o[1]
			pick(bag)
			t.pick_bag(bag)
		else:
			var amount: float = o[1]
			op(id, amount)
			t.apply_op(id, amount)
	await tree.process_frame
	var d: JarDraft = draft()
	if not check(d != null, "The flow holds a draft"):
		return
	check_eq(_grams(d), _grams(t), "The flow's draft holds exactly the twin's grams")
	var journal: int = session.get_journal().size()
	var twin_journal: int = twin.get_journal().size()
	var got: Array[Dictionary] = await lid_on()
	if not check_eq(got.size(), 1, "One ending: %s" % str(got)):
		return
	check(got[0]["ending"] == JarDraft.ENDING_APPLIED and got[0]["ok"], "Applied: %s" % str(got[0]))
	check(got[0]["preview"], "A feed carries its preview for the result card")
	var r: ActionResult = twin_commit(t)
	check(r != null and r.ok, "The twin applied the same draft")
	check(starters_equal(), "The starter equals the twin's, field for field: %s" % dict_diff(
		session.get_starter().to_dict(), twin.get_starter().to_dict()))
	check(session.get_history().last_feed == twin.get_history().last_feed,
		"last_feed equals the twin's: %s" % str(session.get_history().last_feed))
	# One feed line. A first feed can also write milestone and event lines (lessons, unlocks, stage, trait), as the twin
	# writes, so the new lines are compared with the twin's, line for line.
	var added: Array[JournalEntry] = session.get_journal().slice(journal)
	var twin_added: Array[JournalEntry] = twin.get_journal().slice(twin_journal)
	var feeds: Array[JournalEntry] = added.filter(func(e: JournalEntry) -> bool: return e.kind == &"feed")
	var listed: String = str(added.map(func(e: JournalEntry) -> String: return "%s %s" % [e.kind, e.text_key]))
	check_eq(feeds.size(), 1, "One feed line (new lines: %s)" % listed)
	check(added.all(func(e: JournalEntry) -> bool: return e.kind in [&"feed", &"milestone", &"event"]),
		"Every other new line is a milestone or event line: %s" % listed)
	if check_eq(added.size(), twin_added.size(), "As many new lines as the twin"):
		for i: int in added.size():
			check(added[i].kind == twin_added[i].kind and added[i].text_key == twin_added[i].text_key
				and added[i].data == twin_added[i].data, "New line %d equals the twin's: %s %s" % [i,
				added[i].text_key, str(added[i].data)])
	var lines: int = session.get_journal().size()
	check(session.get_starter().mass_g == t.total_g(), "The jar weighs what the scale showed (==): %s and %s" % [
		show(session.get_starter().mass_g), show(t.total_g())])
	# A second "on" (a stray twist, a duplicate signal) applies nothing.
	var before: Dictionary = session.get_starter().to_dict()
	var count: int = ending_count()
	var again: Array[Dictionary] = await lid_on()
	check(again.is_empty(), "A second lid on ends nothing: %s" % str(again))
	check_eq(ending_count(), count, "The ending count holds")
	check_eq(session.get_journal().size(), lines, "No new journal line")
	check(session.get_starter().to_dict() == before, "The starter is unchanged by the second lid on")


func test_hf_15_snap_and_auto_never_apply() -> void:
	if not ready_6d():
		return
	if not await mount_counter():
		return
	if not check(await open_counter(), "Feed opens the counter"):
		return
	await lid_off()
	op(&"pour_out", 100.0)
	pick(&"white_bread")
	op(&"pour_flour", 50.0)
	op(&"pour_water", 50.0)
	op(&"stir_to", 1.0)
	await tree.process_frame
	var held: String = _grams(draft())
	var before: Dictionary = session.get_starter().to_dict()
	var journal: int = session.get_journal().size()
	for cause: StringName in [&"snap", &"auto"]:
		var got: Array[Dictionary] = await lid_on(cause)
		check(got.is_empty(), "Lid on with cause %s ends nothing: %s" % [cause, str(got)])
		check(is_open(), "Lid on with cause %s: the counter stays open" % cause)
		check_eq(_grams(draft()), held, "Lid on with cause %s: the draft is unchanged" % cause)
		check(session.get_starter().to_dict() == before, "Lid on with cause %s: nothing applied" % cause)
		check_eq(session.get_journal().size(), journal, "Lid on with cause %s: no journal entry" % cause)
		await lid_off()
	var done: Array[Dictionary] = await lid_on(&"player")
	check(done.size() == 1 and done[0]["ending"] == JarDraft.ENDING_APPLIED and done[0]["ok"],
		"The player's twist then commits once: %s" % str(done))
	check_close(session.get_starter().mass_g, 150.0, 0.0, 1e-9, "50 + 50 + 50 g")


static func _grams(d: JarDraft) -> String:
	if d == null:
		return "null"
	var a: FeedAction = d.to_action()
	return "kept %.9f flours %s water %.9f loose %s %.9f hooch %s stirred %s poured %s action %s" % [d.kept_g,
		str(d.flours_g), d.water_g, str(d.loose_flours_g), d.loose_water_g, d.hooch_state, d.stirred, d.poured,
		str(a.to_dict()) if a != null else "none"]
