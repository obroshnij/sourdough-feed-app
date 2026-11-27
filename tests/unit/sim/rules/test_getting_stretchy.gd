extends RulesCase
## getting_stretchy (events-catalog §4.6, game-mechanics §7.4, progression §2), P1: maturity reaches the
## steady threshold (0.33, spec §9). info, one-time per starter. Maturity changes only at a feed (spec §6),
## so it fires on the feed that crosses. Owner: T4.

const ID: StringName = &"getting_stretchy"
const STEADY: float = 0.33


## Feeds 1:2:2 every 12 h (the reference routine, progression §2: steady on day 6 from 0.2) until a feed
## lifts maturity to steady. Checks nothing fires on the feeds before it. Returns the crossing feed's time,
## or -1 after `max_feeds`.
func _feed_until_steady(w: World, max_feeds: int = 20) -> int:
	for i: int in max_feeds:
		w.away_to(w.state.sim_time_unix + 12 * H)
		var before: float = w.state.maturity
		var admitted: Array[SimEvent] = w.feed(2.0)
		if w.state.maturity >= STEADY:
			check(before < STEADY, "maturity crossed on this feed: %.4f -> %.4f" % [before, w.state.maturity])
			check_eq(only(admitted, [ID]).size(), 1, "fires on the feed that reaches steady (%s)" %
				hours(w.state.sim_time_unix))
			return w.state.sim_time_unix
		check_eq(only(admitted, [ID]).size(), 0, "nothing at maturity %.4f" % w.state.maturity)
	return -1


func test_fires_on_the_feed_that_reaches_steady() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = new_game(T0 + 7 * H)
	check(w.state.maturity < STEADY, "the new game starts young (%.2f)" % w.state.maturity)
	w.feed(2.0)
	var crossed: int = _feed_until_steady(w)
	check(crossed > 0, "steady within 20 twice-daily 1:2:2 feeds")
	# Spec §9 and progression §2: day 6 on this routine from 0.2. The sim gives 5.5 days of feeds (139 h).
	check(crossed - T0 >= 5 * DAY and crossed - T0 <= 7 * DAY,
		"around day 6 (spec §9, progression §2), got %s" % hours(crossed))
	check_eq(SimConstants.maturity_stage(w.state.maturity), &"steady", "the stage is steady")
	check_eq(w.times(ID), [crossed], "exactly once")
	check_eq(w.of(ID)[0].tier if w.of(ID).size() == 1 else &"", &"info", "tier")


func test_one_time_per_starter() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.feed(2.0)
	_feed_until_steady(w)
	for i: int in 6:
		w.away_to(w.state.sim_time_unix + 12 * H)
		w.feed(2.0)
	check_eq(w.of(ID).size(), 1, "later feeds at steady don't fire it again")
	# The next starter starts young again (restart preset, maturity 0.2) and gets its own.
	w.new_starter(&"restart")
	w.feed(2.0)
	var crossed: int = _feed_until_steady(w)
	check(crossed > 0, "the new starter reaches steady too")
	check_eq(w.of(ID).size(), 2, "a new starter gets its own")


func test_a_starter_steady_before_the_rule_existed_gets_it_on_its_next_feed() -> void:
	if not require(&"m5_catchup"):
		return
	# An older save: the starter grew up with no getting_stretchy rule (Phase 3). Real sim, no rule.
	var w: World = new_game(T0 + 7 * H, [RuleFirstRise.new()])
	w.feed(2.0)
	for i: int in 20:
		w.away_to(w.state.sim_time_unix + 12 * H)
		w.feed(2.0)
		if w.state.maturity >= STEADY:
			break
	check(w.state.maturity >= STEADY, "steady without the rule")
	w.rules = RuleIndex.all()
	w.away_to(w.state.sim_time_unix + 6 * H)
	check_eq(w.of(ID).size(), 0, "time passing doesn't fire it")
	w.away_to(w.state.sim_time_unix + 6 * H)
	w.feed(2.0)
	check_eq(w.times(ID), [w.state.sim_time_unix], "the next feed does")


func test_same_in_live_play_and_catch_up() -> void:
	if not require(&"m5_catchup"):
		return
	# A probe finds how many 12 h feeds reach steady; then the last 12 h is played live or caught up.
	var probe: World = new_game(T0 + 7 * H)
	probe.feed(2.0)
	var feeds: int = 0
	while probe.state.maturity < STEADY and feeds < 20:
		probe.away_to(probe.state.sim_time_unix + 12 * H)
		probe.feed(2.0)
		feeds += 1
	check(probe.state.maturity >= STEADY, "the probe reaches steady after %d feeds" % feeds)
	var worlds: Array[World] = []
	for live: bool in [true, false]:
		var w: World = new_game(T0 + 7 * H)
		w.feed(2.0)
		for i: int in feeds:
			var t: int = w.state.sim_time_unix + 12 * H
			if live and i == feeds - 1:
				w.live_to(t)
			else:
				w.away_to(t)
			w.feed(2.0)
		worlds.append(w)
	check_eq(worlds[0].of(ID).size(), 1, "live play fires once")
	check_eq(worlds[1].times(ID), worlds[0].times(ID), "catch-up fires on the same feed")
	check_eq(worlds[0].times(ID), probe.times(ID), "as the probe did")
