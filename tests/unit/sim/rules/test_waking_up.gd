extends RulesCase
## waking_up (events-catalog §4.3, game-mechanics §7.4, spec §14.1): the first rise after leaving the
## fridge, rise crossing 1.25 upward after PlayerHistory.fridge_left_unix. info, once per fridge stay.
## Never while back in the fridge; first_rise yields to it for the same starter (readings). Owner: T4.

const ID: StringName = &"waking_up"


static func _crosses_noticeable() -> Callable:
	return func(p: StarterState, _pd: DerivedState, s: StarterState, _d: DerivedState) -> bool:
		return p.rise < RuleFacts.RISE_NOTICEABLE and s.rise >= RuleFacts.RISE_NOTICEABLE


## V7's path: `days` in the fridge from the current time, then back to the counter, warmed for 3 h, fed.
## Returns the step rise then crosses 1.25 (from a rules-free copy), or -1.
func _nap_then_feed(w: World, days: int) -> int:
	w.move(&"fridge")
	w.away_to(w.state.sim_time_unix + days * DAY)
	check_eq(w.derived().dormant_cause, &"cold", "cold-dormant after %d days in the fridge" % days)
	w.move(&"counter")
	check_eq(w.history.fridge_left_unix, w.state.sim_time_unix, "leaving cold is a fridge wake")
	w.away_to(w.state.sim_time_unix + 3 * H)
	w.feed()
	return first_time(w, w.state.sim_time_unix + 24 * H, _crosses_noticeable())


## The new game, fed, an hour on the counter (V7), ready for the fridge.
func _fed_new_game() -> World:
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	w.away_to(T0 + 8 * H)
	return w


func test_fires_on_the_first_rise_after_the_fridge_not_one_step_before() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = _fed_new_game()
	var cross: int = _nap_then_feed(w, 3)
	check(cross > 0, "the first feed after 3 days in the fridge rises past 1.25 (%s)" % hours(cross))
	w.away_to(cross - SimConstants.GRID_S)
	check_eq(w.of(ID).size(), 0, "nothing one step before the crossing")
	w.away_to(cross)
	check_eq(w.times(ID), [cross], "fires on the crossing step (%s)" % hours(cross))
	check_eq(w.of(ID)[0].tier if w.of(ID).size() == 1 else &"", &"info", "tier")


func test_once_per_fridge_stay() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = _fed_new_game()
	_nap_then_feed(w, 3)
	w.away_to(w.state.sim_time_unix + 12 * H)
	w.feed()
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(ID).size(), 1, "the next cycle's rise is not a wake")
	var second: int = _nap_then_feed(w, 3)
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.times(ID).size(), 2, "the next fridge stay fires it again")
	check_eq(w.times(ID)[1] if w.times(ID).size() == 2 else -1, second, "on that stay's first rise")


func test_a_short_fridge_visit_does_not_arm_it() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = _fed_new_game()
	w.move(&"fridge")
	w.away_to(w.state.sim_time_unix + 10 * 60)
	w.move(&"counter")
	check_eq(w.history.fridge_left_unix, 0, "ten minutes in the fridge never got it cold")
	w.away_to(w.state.sim_time_unix + 12 * H)
	w.feed()
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(ID).size(), 0, "so no wake")


func test_never_while_back_in_the_fridge() -> void:
	if not require(&"m5_catchup"):
		return
	# Out of the fridge and fed, then back in just before the rise reaches 1.25. It still crosses as it cools.
	var w: World = _fed_new_game()
	var cross: int = _nap_then_feed(w, 3)
	w.away_to(cross - 5 * 60)
	w.move(&"fridge")
	var cold_cross: int = first_time(w, w.state.sim_time_unix + 2 * H, _crosses_noticeable())
	check(cold_cross > 0, "the warm paste still crosses 1.25 in the fridge (%s)" % hours(cold_cross))
	w.away_to(w.state.sim_time_unix + 3 * DAY)
	check_eq(w.of(ID).size(), 0, "no 'the nap is over' while it is back in the fridge")
	# Leaving cold again starts a new stay, and its first rise fires it.
	w.move(&"counter")
	w.away_to(w.state.sim_time_unix + 3 * H)
	w.feed()
	var wake: int = first_time(w, w.state.sim_time_unix + 24 * H, _crosses_noticeable())
	w.away_to(w.state.sim_time_unix + 24 * H)
	check_eq(w.times(ID), [wake], "the next stay's first rise fires it")


func test_first_rise_yields_when_the_first_rise_is_a_wake() -> void:
	if not require(&"m5_catchup"):
		return
	# The gifted starter goes into the fridge before its first feed, so its first rise is a wake.
	var w: World = new_game(T0 + 7 * H)
	var cross: int = _nap_then_feed(w, 3)
	w.away_to(cross)
	check_eq(w.times(ID), [cross], "the wake fires")
	check_eq(w.of(&"first_rise").size(), 0, "first_rise yields on the same step: one toast for one rise")
	for i: int in 2:
		w.away_to(w.state.sim_time_unix + 12 * H)
		w.feed()
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(&"first_rise").size(), 0, "and never fires later for this starter")


func test_the_first_restart_starter_wakes_up_instead_of_a_first_rise() -> void:
	if not require(&"p4_contracts"):
		return
	# Mechanics §8.2: M.'s spare comes out of the fridge cold, so its first rise is a wake. T1 marks it as a
	# fridge wake when the starter starts (GameSession._new_starter_from; World.new_starter mirrors it).
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	w.away_to(T0 + 20 * H)
	check_eq(w.of(&"first_rise").size(), 1, "the first starter had its first rise")
	w.new_starter(&"first_restart")
	check_eq(w.derived().dormant_cause, &"cold", "M.'s spare is cold-dormant on the counter")
	check_eq(w.history.fridge_left_unix, Sim.grid(w.state.born_unix), "a fridge wake at its start")
	w.feed()
	var cross: int = first_time(w, w.state.sim_time_unix + 24 * H, _crosses_noticeable())
	check(cross > 0, "its first feed rises past 1.25 (%s)" % hours(cross))
	w.away_to(cross - SimConstants.GRID_S)
	check_eq(w.of(ID).size(), 0, "nothing one step before")
	w.away_to(cross)
	check_eq(w.times(ID), [cross], "the wake fires on the crossing step")
	for i: int in 3:
		w.away_to(w.state.sim_time_unix + 12 * H)
		w.feed()
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(&"first_rise").size(), 1, "no first_rise for M.'s spare: one toast for its first rise")
	check_eq(w.of(ID).size(), 1, "and one wake")


func test_same_in_live_play_and_catch_up() -> void:
	if not require(&"m5_catchup"):
		return
	var worlds: Array[World] = []
	for live: bool in [true, false]:
		var w: World = _fed_new_game()
		var cross: int = _nap_then_feed(w, 3)
		if live:
			w.live_to(cross + H)
		else:
			w.away_to(cross + H)
		worlds.append(w)
	check_eq(worlds[0].of(ID).size(), 1, "live fires once")
	check_eq(worlds[1].times(ID), worlds[0].times(ID), "catch-up fires on the same step")
