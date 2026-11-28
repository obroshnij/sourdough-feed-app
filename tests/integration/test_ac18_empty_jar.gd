extends SliceCase
## Phase 4, AC-18.1, AC-18.3 to AC-18.5 and EC-25 (rewritten): the empty jar through the real Session (T1's
## Phase 4 contracts: DiscardStarterAction.to_empty_jar() commits at "Discard", StartAgainAction(name)).


func test_ac_18_1_discard_commits_the_memorial_and_the_empty_jar_in_one_save() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = _moldy_phone("ac18_1")
	var s: GameSession = h.launch()
	var saves_before: int = int(h.disk_meta().get("save_count", 0))
	check(h.apply(DiscardStarterAction.to_empty_jar()).ok, "Discard applies")
	check_eq(int(h.disk_meta().get("save_count", 0)), saves_before + 1, "one save")
	check(s.is_jar_empty(), "the jar is empty")
	var saved: Dictionary = h.disk_payload().get("starter", {})
	check(bool(saved.get("empty", false)), "the save marks the jar empty")
	check_eq(s.get_memorials().size(), 1, "one memorial")
	check_eq(s.get_pending_events().size(), 0, "the old starter's waiting events are gone")
	check_eq(h.journal_of(&"memorial").size(), 1, "one memorial page in the journal")
	var again: ActionResult = h.apply(DiscardStarterAction.to_empty_jar())
	check(not again.ok, "an empty jar can't be discarded again")


func test_ac_18_3_the_empty_jar_stays_empty_across_any_absence() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = _moldy_phone("ac18_3")
	var s: GameSession = h.launch()
	s.set_notifications_enabled(true)
	h.apply(DiscardStarterAction.to_empty_jar())
	var journal: int = s.get_journal().size()
	var t: int = h.clock.now_unix()
	for gap: int in [MIN, 8 * HOUR, 30 * DAY]:
		t += gap
		s = h.reopen_at(t)
		check(s.is_jar_empty(), "+%d s: still the empty jar" % gap)
		check_eq(s.get_last_catch_up().steps, 0, "+%d s: no catch-up" % gap)
		check(not s.get_return_summary().show, "+%d s: no return flow" % gap)
		check_eq(s.get_journal().size(), journal, "+%d s: no journal entries" % gap)
		check_eq(s.get_pending_events().size(), 0, "+%d s: no events" % gap)
		s.on_background()
		check_eq(h.notifier_backend.pending.size(), 0, "+%d s: no notification" % gap)
	h.clock.set_now(t - DAY)
	s = h.reopen_at(t - DAY)
	check(s.is_jar_empty(), "a clock set back a day: still the empty jar, no crash")


func test_ac_18_4_and_18_5_start_again_from_the_empty_jar() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = _moldy_phone("ac18_4")
	var s: GameSession = h.launch()
	var old_id: String = s.get_starter().id
	h.apply(DiscardStarterAction.to_empty_jar())
	s = h.reopen_at(h.clock.now_unix() + 3 * DAY)
	check_eq(s.restart_preset(), &"first_restart", "after the first loss: M.'s spare")
	check(not h.apply(StartAgainAction.new("")).ok, "a name is needed")
	check(h.apply(StartAgainAction.new("Crumb")).ok, "Start again applies")
	var st: StarterState = h.disk_starter()
	check(not st.empty, "a starter again")
	check_eq(st.sim_time_unix, Sim.grid(h.clock.now_unix()), "at grid(now), not 3 days of catch-up")
	check_eq(st.name, "Crumb", "named")
	check_ne(st.id, old_id, "a new starter id")
	check_eq(s.get_snapshot().state, &"dormant", "M.'s spare comes out of the fridge cold (mechanics §8.2)")
	var old_entries: int = 0
	for e: JournalEntry in s.get_journal():
		if e.starter_id == old_id:
			old_entries += 1
	check(old_entries >= 1, "the old chapter is kept")
	# A second loss by real neglect (V15: moldy about 160 to 170 h after leaving the fridge), then a friend's
	# spoonful, and one memorial per loss.
	s = h.reopen_at(h.clock.now_unix() + 8 * DAY)
	if not check(s.get_starter().moldy, "8 days unfed at the counter: moldy again"):
		return
	check(h.apply(DiscardStarterAction.to_empty_jar()).ok, "the second discard")
	check_eq(s.get_memorials().size(), 2, "one memorial per loss")
	check_eq(s.restart_preset(), &"restart", "after a later loss: a friend's spoonful")
	check(h.apply(StartAgainAction.new("Loaf")).ok, "Start again")
	check_eq(StateDeriver.derive(s.get_starter(), s.get_environment()).rise_phase, &"at_peak", "a friend's spoonful is at its peak")


func test_ec_25_a_kill_around_discard_never_brings_the_mold_back() -> void:
	if not require(&"p4_contracts"):
		return
	# (a) Killed with the confirmation showing: nothing was saved, so it's the moldy jar.
	var a: SliceHarness = _moldy_phone("ec25_a")
	a.launch()
	a.kill()
	var sa: GameSession = a.launch()
	check(sa.get_starter().moldy and not sa.is_jar_empty(), "(a) still the moldy jar")
	check_eq(sa.get_memorials().size(), 0, "(a) no memorial")
	# (b) and (c) Killed after Discard, on the memorial or restart page or during naming.
	var b: SliceHarness = _moldy_phone("ec25_b")
	b.launch()
	b.apply(DiscardStarterAction.to_empty_jar())
	b.kill()
	var sb: GameSession = b.launch()
	check(sb.is_jar_empty(), "(b, c) the relaunch is the empty jar, never the moldy jar")
	check_eq(sb.get_memorials().size(), 1, "(b, c) exactly one memorial")
	check(b.apply(StartAgainAction.new("Crumb")).ok, "(b, c) Start again works from there")
	b.kill()
	var sd: GameSession = b.launch()
	check(not sd.is_jar_empty() and sd.get_starter().name == "Crumb", "(d) the new starter")
	check_eq(sd.get_memorials().size(), 1, "(d) still exactly one memorial")


func _moldy_phone(label: String) -> SliceHarness:
	var h: SliceHarness = phone(label)
	var st: StarterState = SliceHarness.mature()
	st.mold_risk = 1.0
	st.moldy = true
	h.seed_save(st)
	return h
