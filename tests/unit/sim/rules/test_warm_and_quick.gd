extends RulesCase
## warm_and_quick (events-catalog §4.5, game-mechanics §7.4, spec §14.1): at a place warmer than the counter,
## the cycle reaches at_peak in at most 0.85 x the time the same feed takes at 22 C
## (PlayerHistory.feed_ref_at_peak_s, T1). info, 72 h cooldown, once per cycle. Owner: T4.

const ID: StringName = &"warm_and_quick"


## The new game moved to `place` (at `temp_c` for the proofing box), left 6 h so the jar reaches the
## place's temperature (1.5 h lag, spec §3), then fed 1:1:1.
func _warm_feed(place: StringName, temp_c: float = NAN) -> World:
	var w: World = new_game(T0 + 7 * H)
	w.act(SetEnvironmentAction.to_location(place, temp_c))
	w.away_to(w.state.sim_time_unix + 6 * H)
	w.feed()
	return w


func test_fires_as_a_warm_spot_cycle_reaches_at_peak() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = _warm_feed(&"warm_spot")
	var ref: int = w.history.feed_ref_at_peak_s
	check(ref > 0, "the 22 C reference for this feed: %.2f h" % (ref / 3600.0))
	var fed: int = w.state.sim_time_unix
	var peak: int = first_time(w, fed + 20 * H, enters_phase(&"at_peak"))
	var took: int = peak - fed
	check(took <= RuleWarmAndQuick.QUICK_SHARE * ref, "at 26 C at_peak comes after %.2f h, %.2f of the 22 C time"
		% [took / 3600.0, float(took) / ref] + " (spec §14.1: about 0.80)")
	w.away_to(peak - SimConstants.GRID_S)
	check_eq(w.of(ID).size(), 0, "nothing one step before at_peak")
	w.away_to(peak)
	check_eq(w.times(ID), [peak], "fires on the step at_peak begins (%s)" % hours(peak))
	var e: SimEvent = w.of(ID)[0] if w.of(ID).size() == 1 else null
	if e != null:
		check_eq(e.tier, &"info", "tier")
		check_eq(e.payload.get("time_unix"), peak, "payload time for the journal")
	w.away_to(peak + 6 * H)
	check_eq(w.of(ID).size(), 1, "once per cycle")


func test_the_reference_is_the_same_feed_at_22_c() -> void:
	if not require(&"p4_contracts"):
		return
	# The same new game fed at the counter: its real at_peak time is the reference.
	var w: World = _warm_feed(&"counter")
	var peak: int = first_time(w, w.state.sim_time_unix + 20 * H, enters_phase(&"at_peak"))
	check_eq(peak - w.state.sim_time_unix, w.history.feed_ref_at_peak_s,
		"at the counter, the cycle reaches at_peak exactly at the reference time")
	w.away_to(w.state.sim_time_unix + 24 * H)
	check(w.history.peaks >= 1, "the counter cycle peaked")
	check_eq(w.of(ID).size(), 0, "and the counter never fires it")


func test_never_somewhere_cooler() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = _warm_feed(&"window_sill")
	w.away_to(w.state.sim_time_unix + 24 * H)
	check(w.history.peaks >= 1, "the window_sill cycle peaked")
	check_eq(w.of(ID).size(), 0, "no warm_and_quick at 18 C")


func test_the_proofing_box_fires_only_when_it_is_quick_enough() -> void:
	if not require(&"p4_contracts"):
		return
	# Spec §14.1: ratios 0.80 / 0.76 / 0.73 at 26 / 28 / 30 C. At 24 C it is about 0.89 of the 22 C time.
	var mild: World = _warm_feed(&"proofing_box", 24.0)
	mild.away_to(mild.state.sim_time_unix + 20 * H)
	check(mild.history.peaks >= 1, "the 24 C cycle peaked")
	check_eq(mild.of(ID).size(), 0, "24 C is warmer, but not 15% quicker")
	var hot: World = _warm_feed(&"proofing_box", 28.0)
	hot.away_to(hot.state.sim_time_unix + 20 * H)
	check_eq(hot.of(ID).size(), 1, "28 C is")


func test_72_hour_cooldown() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = _warm_feed(&"warm_spot")
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(ID).size(), 1, "the first warm cycle fires it")
	var first: int = w.times(ID)[0] if w.of(ID).size() == 1 else 0
	var feeds: int = 0
	while w.state.sim_time_unix + 12 * H < first + RuleWarmAndQuick.COOLDOWN_S:
		w.feed()
		w.away_to(w.state.sim_time_unix + 12 * H)
		feeds += 1
	check(feeds >= 4, "%d more warm cycles inside the 72 h" % feeds)
	check_eq(w.of(ID).size(), 1, "none of them fires it")
	w.away_to(first + RuleWarmAndQuick.COOLDOWN_S)
	w.feed()
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(ID).size(), 2, "a warm cycle after 72 h fires it again")


func test_same_in_live_play_and_catch_up() -> void:
	if not require(&"p4_contracts"):
		return
	var worlds: Array[World] = []
	for live: bool in [true, false]:
		var w: World = _warm_feed(&"warm_spot")
		if live:
			w.live_to(w.state.sim_time_unix + 8 * H)
		else:
			w.away_to(w.state.sim_time_unix + 8 * H)
		worlds.append(w)
	check_eq(worlds[0].of(ID).size(), 1, "live fires once")
	check_eq(worlds[1].times(ID), worlds[0].times(ID), "catch-up fires on the same step")
