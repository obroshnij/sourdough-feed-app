extends RulesCase
## fed_before_peak (events-catalog §4.4, game-mechanics §2.4 and §7.4): consecutive_early_feeds reaches 3
## (fed while rise_phase is freshly_fed, developing or active). nudge, 72 h cooldown. Owner: T4.

const ID: StringName = &"fed_before_peak"
const GAP_S: int = 3 * 3600


## Waits `gap_s` (catch-up), checks the next feed is early, and feeds. Returns the feed's admitted events.
func _early_feed(w: World, gap_s: int = GAP_S, live: bool = false) -> Array[SimEvent]:
	if live:
		w.live_to(w.state.sim_time_unix + gap_s)
	else:
		w.away_to(w.state.sim_time_unix + gap_s)
	check_eq(PlayerHistory.feed_timing_class(w.derived()), &"early",
		"fed while %s, at %s" % [w.derived().rise_phase, hours(w.state.sim_time_unix)])
	return w.feed()


## The new game's at_peak starter fed on time, then waits until the next peak so the run starts at 0.
func _on_time_start(t: int = T0 + 7 * H) -> World:
	var w: World = new_game(t)
	check_eq(PlayerHistory.feed_timing_class(w.derived()), &"on_time", "the new game starts at its peak")
	w.feed()
	return w


func test_fires_on_the_third_early_feed_in_a_row() -> void:
	if not require(&"m5_catchup"):
		return
	# Spec §15: three feeds 3 h apart, before peak.
	var w: World = _on_time_start()
	_early_feed(w)
	var second: Array[SimEvent] = _early_feed(w)
	check_eq(w.history.consecutive_early_feeds, 2, "two early feeds")
	check_eq(only(second, [ID]).size(), 0, "nothing on the second early feed")
	var third: Array[SimEvent] = _early_feed(w)
	check_eq(w.history.consecutive_early_feeds, 3, "three early feeds")
	check_eq(only(third, [ID]).size(), 1, "fires on the third early feed")
	check_eq(w.times(ID), [w.state.sim_time_unix], "stamped with that feed's time")
	check_eq(w.of(ID)[0].tier, &"nudge", "tier")
	check_eq(w.of(ID)[0].expires_if, &"", "no staleness condition (reading)")


func test_an_on_time_feed_resets_the_run() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = _on_time_start()
	_early_feed(w)
	_early_feed(w)
	var peak: int = first_time(w, w.state.sim_time_unix + 30 * H, enters_phase(&"at_peak"))
	w.away_to(peak)
	check_eq(PlayerHistory.feed_timing_class(w.derived()), &"on_time", "fed at the peak")
	w.feed()
	check_eq(w.history.consecutive_early_feeds, 0, "an on-time feed ends the run")
	_early_feed(w)
	_early_feed(w)
	check_eq(w.of(ID).size(), 0, "two plus two early feeds with an on-time feed between never reach 3")


func test_72_hour_cooldown() -> void:
	if not require(&"m5_catchup"):
		return
	# EC-04: 12 feeds 10 minutes apart. Every feed is early, and the nudge fires once.
	var w: World = _on_time_start()
	for i: int in 12:
		_early_feed(w, 10 * 60)
	check_eq(w.history.consecutive_early_feeds, 12, "12 early feeds")
	check_eq(w.of(ID).size(), 1, "fires once in the run (72 h cooldown)")
	var first: int = w.times(ID)[0]
	# The run goes on, 3 h apart, until just before the cooldown ends.
	while w.state.sim_time_unix + GAP_S < first + RuleFedBeforePeak.COOLDOWN_S:
		_early_feed(w)
	check_eq(w.of(ID).size(), 1, "still once, %s after the first" % hours(T0 + w.state.sim_time_unix - first))
	var due: int = first + RuleFedBeforePeak.COOLDOWN_S
	_early_feed(w, due - w.state.sim_time_unix)
	check_eq(w.times(ID), [first, due], "the next early feed once 72 h have passed fires it again")


func test_quiet_hours_defer_it_to_8_am() -> void:
	if not require(&"m5_catchup"):
		return
	# Fed at its peak at 16:00 UTC; the third early feed lands at 01:00, in quiet hours (22:00 to 08:00).
	var w: World = _on_time_start(T0 + 16 * H)
	_early_feed(w)
	_early_feed(w)
	_early_feed(w)
	var e: SimEvent = w.of(ID)[0] if w.of(ID).size() == 1 else null
	check(e != null, "fires at %s" % hours(w.state.sim_time_unix))
	if e != null:
		check_eq(e.not_before_unix, T0 + DAY + 8 * H, "shown at 08:00, not at 01:00")


func test_same_in_live_play_and_catch_up() -> void:
	if not require(&"m5_catchup"):
		return
	var worlds: Array[World] = []
	for live: bool in [true, false]:
		var w: World = _on_time_start()
		for i: int in 3:
			_early_feed(w, GAP_S, live)
		worlds.append(w)
	check_eq(worlds[0].of(ID).size(), 1, "live fires once")
	check_eq(worlds[1].times(ID), worlds[0].times(ID), "catch-up fires on the same feed")
