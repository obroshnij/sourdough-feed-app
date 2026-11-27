extends RulesCase
## trait_revealed (events-catalog §4.8, progression §5), P1: the dominant trait is first set at stage steady,
## or another trait becomes dominant (drift). info, one-time per trait, per starter, foreground only
## (reading: no _AWAY line). T1's PlayerHistory sets dominant_trait, trait_since_unix and past_traits.
## Owner: T4.

const ID: StringName = &"trait_revealed"
const STEADY: float = 0.33


## True when a 1:2:2 feed now would bring maturity to steady (a rules-free copy).
static func _next_feed_reaches_steady(w: World) -> bool:
	var s: StarterState = w.state.copy()
	var feed: FeedAction = FeedAction.from_ratio(2.0, 2.0, &"white_bread")
	Sim.feed(s, feed.kept_g, feed.flour_g, feed.water_g, 0.5, false)
	return s.maturity >= STEADY


## Twice-daily 1:2:2 at the counter, caught up, until the next feed is the one that reaches steady.
func _grow_to_one_feed_before_steady(w: World) -> void:
	w.feed(2.0)
	for i: int in 20:
		w.away_to(w.state.sim_time_unix + 12 * H)
		if _next_feed_reaches_steady(w):
			return
		w.feed(2.0)
		check_eq(w.history.dominant_trait, &"", "no trait before steady (maturity %.4f)" % w.state.maturity)
	check(false, "steady within 20 feeds")


## Feeds 1:f:f every `gap_s`, caught up, until the dominant trait changes or `feeds` feeds pass.
## Returns true when it changed.
func _feeds_until_drift(w: World, feeds: int, f: float, gap_s: int) -> bool:
	var since: int = w.history.trait_since_unix
	for i: int in feeds:
		w.feed(f)
		w.away_to(w.state.sim_time_unix + gap_s)
		if w.history.trait_since_unix != since:
			return true
	return false


func test_revealed_on_the_feed_that_reaches_steady() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.state.name = "Bubbles"
	_grow_to_one_feed_before_steady(w)
	check_eq(w.of(ID).size(), 0, "nothing before the steady feed")
	var admitted: Array[SimEvent] = only(w.feed(2.0), [ID])
	check(w.state.maturity >= STEADY, "this feed reaches steady")
	check(w.history.dominant_trait != &"", "every starter gets a trait (progression §5): %s" %
		w.history.dominant_trait)
	check_eq(w.history.trait_since_unix, w.state.sim_time_unix, "set at this feed")
	check_eq(admitted.size(), 1, "the steady feed reveals it")
	if admitted.size() == 1:
		var e: SimEvent = admitted[0]
		check_eq(e.created_unix, w.state.sim_time_unix, "stamped with the feed's time")
		check_eq(e.tier, &"info", "tier")
		check_eq(e.payload.get("trait"), String(w.history.dominant_trait), "payload trait")
		check_eq(e.payload.get("drift"), false, "a reveal, not a drift")
		check_eq(e.payload.get("name"), "Bubbles", "payload name for {name}")
	check_eq(only(w.events, [&"getting_stretchy"]).size(), 1, "getting_stretchy comes on the same feed")
	w.live_to(w.state.sim_time_unix + 2 * H)
	w.away_to(w.state.sim_time_unix + 2 * DAY)
	check_eq(w.of(ID).size(), 1, "once")


func test_a_reveal_the_daily_cap_held_back_comes_on_the_next_day() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = new_game(T0 + 7 * H)
	_grow_to_one_feed_before_steady(w)
	# Four toasts already today (the info cap, game-mechanics §7.2).
	w.ledger.roll_day(LocalDay.day_key(w.state.sim_time_unix, 0))
	w.ledger.day_counts[&"info"] = EventScheduler.DAILY_CAPS[&"info"]
	w.feed(2.0)
	check(w.history.dominant_trait != &"", "the trait is set")
	check_eq(w.of(ID).size(), 0, "but the toast is held by the cap")
	var midnight: int = w.state.sim_time_unix - posmod(w.state.sim_time_unix, DAY) + DAY
	w.live_to(midnight - SimConstants.GRID_S)
	check_eq(w.of(ID).size(), 0, "still held until the local day rolls")
	w.live_to(midnight)
	check_eq(w.times(ID), [midnight], "the first step of the next day tells it")


func test_drift_is_told_once_and_a_trait_is_never_told_twice() -> void:
	if not require(&"p4_contracts"):
		return
	# Reveal on the reference routine, then 7 weeks on the window sill once a day at 1:5:5 (patient), then
	# back to the counter twice a day at 1:2:2 for 7 weeks. All caught up: a drift waits for the player.
	var w: World = new_game(T0 + 7 * H)
	_grow_to_one_feed_before_steady(w)
	w.feed(2.0)
	var first: StringName = w.history.dominant_trait
	check_eq(w.of(ID).size(), 1, "revealed: %s" % first)
	w.away_to(w.state.sim_time_unix + 12 * H)
	w.move(&"window_sill")
	var drifted: bool = _feeds_until_drift(w, 49, 5.0, DAY)
	check(drifted, "the trait drifts within 7 weeks on the window sill")
	var second: StringName = w.history.dominant_trait
	check(second != first, "to %s" % second)
	check(w.state.sim_time_unix - w.history.trait_since_unix < DAY, "the drift was today")
	check_eq(w.of(ID).size(), 1, "not told during the catch-up (foreground only)")
	var t: int = w.state.sim_time_unix + SimConstants.GRID_S
	w.live_to(t)
	check_eq(w.times(ID).size(), 2, "the first live step tells the drift")
	if w.of(ID).size() == 2:
		var e: SimEvent = w.of(ID)[1]
		check_eq(e.created_unix, t, "on that step")
		check_eq(e.payload.get("trait"), String(second), "payload trait")
		check_eq(e.payload.get("drift"), true, "a drift")
	# Back to the old routine until the first trait leads again.
	w.move(&"counter")
	var back: bool = _feeds_until_drift(w, 98, 2.0, 12 * H)
	check(back, "the trait drifts back within 7 weeks at the counter")
	check_eq(w.history.dominant_trait, first, "back to %s" % first)
	check(w.history.past_traits.has(first), "which this starter already had")
	w.live_to(w.state.sim_time_unix + H)
	check_eq(w.of(ID).size(), 2, "a trait it already had is not told again (one-time per trait)")


func test_each_starter_gets_its_own_reveal() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = new_game(T0 + 7 * H)
	_grow_to_one_feed_before_steady(w)
	w.feed(2.0)
	check_eq(w.of(ID).size(), 1, "the first starter's reveal")
	w.away_to(w.state.sim_time_unix + 12 * H)
	w.new_starter(&"restart")
	check_eq(w.history.dominant_trait, &"", "a new starter has no trait yet")
	_grow_to_one_feed_before_steady(w)
	w.feed(2.0)
	check_eq(w.of(ID).size(), 2, "the new starter gets its own, even if it is the same trait")
