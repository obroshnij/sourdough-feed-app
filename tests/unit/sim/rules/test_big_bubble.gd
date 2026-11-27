extends RulesCase
## big_bubble (events-catalog §4.7, game-mechanics §7.4, spec §14.1, D-030): on the step rise_phase enters
## near_peak, if the cycle's feed_u >= 0.85. info, 48 h cooldown. Foreground only (reading). Owner: T4.

const ID: StringName = &"big_bubble"
const LUCKY_U: float = 0.9


## The new game fed 1:1:1 with feed_u `u`.
func _fed(u: float, t: int = T0 + 7 * H) -> World:
	var w: World = new_game(t)
	w.feed_u = u
	w.feed()
	return w


func test_fires_as_near_peak_begins_when_feed_u_is_high() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = _fed(LUCKY_U)
	var near: int = first_time(w, w.state.sim_time_unix + 20 * H, enters_phase(&"near_peak"))
	check(near > 0, "the cycle reaches near_peak (%s)" % hours(near))
	w.live_to(near - SimConstants.GRID_S)
	check_eq(w.of(ID).size(), 0, "nothing one step before near_peak")
	check_eq(VisualMapper.from_state(w.state, w.env).big_bubble, 0.0, "and no bubble in the jar yet")
	w.live_to(near)
	check_eq(w.times(ID), [near], "fires on the step near_peak begins (%s)" % hours(near))
	check_eq(VisualMapper.from_state(w.state, w.env).big_bubble, 1.0,
		"the jar shows the bubble on that step (CLAUDE.md rule 2)")
	var e: SimEvent = w.of(ID)[0]
	check_eq(e.tier, &"info", "tier")
	check_eq(e.payload.get("time_unix"), near, "payload time for {time}")
	check_eq(e.payload.get("variant"), 1 + w.history.real_feeds % 3, "toast variant 1 + feed_count % 3")
	w.live_to(near + 3 * H)
	check_eq(w.of(ID).size(), 1, "once per cycle")


func test_never_when_feed_u_is_under_0_85() -> void:
	if not require(&"m5_catchup"):
		return
	for u: float in [0.0, 0.5, 0.84]:
		var w: World = _fed(u)
		w.live_to(w.state.sim_time_unix + 12 * H)
		check_eq(w.of(ID).size(), 0, "no big bubble at feed_u %.2f" % u)
		check(w.history.peaks >= 1, "even though the cycle peaked")


func test_variant_follows_the_feed_count() -> void:
	if not require(&"m5_catchup"):
		return
	var variants: Array = []
	for feeds: int in [1, 2, 3]:
		var w: World = new_game(T0 + 7 * H)
		w.feed_u = LUCKY_U
		for i: int in feeds:
			if i > 0:
				w.away_to(w.state.sim_time_unix + 12 * H)
			w.feed()
		w.live_to(w.state.sim_time_unix + 8 * H)
		check_eq(w.of(ID).size(), 1, "fires after feed %d" % feeds)
		if w.of(ID).size() == 1:
			variants.append(w.of(ID)[0].payload.get("variant"))
	check_eq(variants, [2, 3, 1], "feeds 1, 2, 3 pick toasts 2, 3, 1 (1 + feed_count % 3)")


func test_48_hour_cooldown() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = _fed(LUCKY_U)
	w.live_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(ID).size(), 1, "the first lucky cycle fires it")
	var first: int = w.times(ID)[0]
	w.feed()
	w.live_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(ID).size(), 1, "a lucky cycle 12 h later is inside the 48 h cooldown")
	# Wait out the cooldown, then a lucky cycle fires again.
	w.away_to(first + 46 * H)
	w.feed()
	w.live_to(w.state.sim_time_unix + 12 * H)
	check_eq(w.of(ID).size(), 2, "after 48 h a lucky cycle fires it again")
	if w.of(ID).size() == 2:
		check(w.times(ID)[1] - first >= RuleBigBubble.COOLDOWN_S, "at least 48 h apart")


func test_foreground_only() -> void:
	if not require(&"m5_catchup"):
		return
	# Reading: the catalog has no EVENT_BIG_BUBBLE_AWAY row, and the toast says "just".
	var away: World = _fed(LUCKY_U)
	away.away_to(away.state.sim_time_unix + 12 * H)
	check_eq(away.of(ID).size(), 0, "a big bubble while away is not an event")
	check(away.history.peaks >= 1, "though the cycle peaked")
	var live: World = _fed(LUCKY_U)
	live.live_to(live.state.sim_time_unix + 12 * H)
	check_eq(live.of(ID).size(), 1, "the same cycle watched live fires it")
