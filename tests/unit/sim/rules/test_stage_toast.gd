extends RulesCase
## stage_mature and stage_seasoned (D-073, progression §4.1, events-catalog §4.10 and §4.11): one info toast on
## the accepted feed that leaves the starter at that maturity stage (spec §9: mature 0.50, seasoned 0.83). Once
## per starter, never on a catch-up or live step, never on another action, never while the starter shows
## warning signs or mold. A toast the daily info cap blocks is due again on the next feed. Owner: T1 (Phase 5).
##
## Reaching 0.50 from the new game's 0.2 takes weeks of feeds, so the tests set maturity just under a threshold
## on a real, healthy starter and let the real Sim.feed cross it (maturity only changes there, spec §6). The
## starter first lives two days at steady, so the new game's first-day toasts (first_rise, getting_stretchy and
## the others) have used their info cap on earlier days, as they would in play.

const MATURE: float = 0.50
const SEASONED: float = 0.83


## A new game fed 1:2:2, then 12 h later (risen and healthy) with maturity set to `threshold - gap`.
func _near(threshold: float, gap: float = 0.002) -> World:
	var w: World = new_game(T0 + 7 * H)
	w.feed(2.0)
	_settle(w)
	w.state.maturity = threshold - gap
	return w


## From just after a feed: steady (0.40) for three more 1:2:2 feeds 12 h apart, then 12 h on, risen. The
## starter's one-time info toasts come on those feeds, two days before the test's own feed.
func _settle(w: World) -> void:
	w.state.maturity = 0.40
	for i: int in 3:
		w.away_to(w.state.sim_time_unix + 12 * H)
		w.feed(2.0)
	w.away_to(w.state.sim_time_unix + 12 * H)


## Feeds 1:2:2 every 12 h until maturity reaches `threshold`. Checks `id` fires on that feed and not on the
## feeds before it. Returns the crossing feed's time, or -1 after `max_feeds`.
func _feed_until(w: World, threshold: float, id: StringName, max_feeds: int = 6) -> int:
	for i: int in max_feeds:
		var before: float = w.state.maturity
		var admitted: Array[SimEvent] = w.feed(2.0)
		if w.state.maturity >= threshold:
			check(before < threshold, "crossed on this feed: %.4f -> %.4f" % [before, w.state.maturity])
			check_eq(only(admitted, [id]).size(), 1, "%s on the feed that reaches it (%s)" %
				[id, hours(w.state.sim_time_unix)])
			return w.state.sim_time_unix
		check_eq(only(admitted, [id]).size(), 0, "no %s at maturity %.4f" % [id, w.state.maturity])
		w.away_to(w.state.sim_time_unix + 12 * H)
	return -1


## Four more 1:2:2 feeds, 12 h apart.
func _keep_feeding(w: World, feeds: int = 4) -> void:
	for i: int in feeds:
		w.away_to(w.state.sim_time_unix + 12 * H)
		w.feed(2.0)


func test_mature_fires_once_on_the_feed_that_reaches_it() -> void:
	var w: World = _near(MATURE)
	check_eq(SimConstants.maturity_stage(w.state.maturity), &"steady", "steady before")
	var crossed: int = _feed_until(w, MATURE, &"stage_mature")
	check(crossed > 0, "a feed reaches mature")
	check_eq(SimConstants.maturity_stage(w.state.maturity), &"mature", "the stage is mature")
	_keep_feeding(w)
	check(SimConstants.maturity_stage(w.state.maturity) == &"mature", "still mature (%.4f)" % w.state.maturity)
	check_eq(w.times(&"stage_mature"), [crossed], "exactly once")
	check_eq(w.of(&"stage_seasoned").size(), 0, "no seasoned toast at mature")
	var e: SimEvent = w.of(&"stage_mature")[0] if w.of(&"stage_mature").size() == 1 else null
	if check(e != null, "the event"):
		check_eq(e.tier, &"info", "an info toast")
		check_eq(e.presentation(), SimEvent.PRESENT_TOAST, "presented as a toast")
		check_eq(e.key_for("TOAST"), &"MILESTONE_STAGE_MATURE_TOAST", "its copy is the milestone's toast")
		check_eq(e.key_for("TITLE"), &"MILESTONE_STAGE_MATURE_TITLE", "and title")


func test_seasoned_fires_once_and_a_starter_that_lands_past_mature_gets_only_seasoned() -> void:
	# An older save at 0.829 never had the mature toast: the feed that lands at seasoned tells only that stage.
	var w: World = _near(SEASONED, 0.001)
	var crossed: int = _feed_until(w, SEASONED, &"stage_seasoned", 1)
	check(crossed > 0, "the first feed reaches seasoned")
	_keep_feeding(w)
	check_eq(w.times(&"stage_seasoned"), [crossed], "exactly once")
	check_eq(w.of(&"stage_mature").size(), 0, "mature's toast is no longer due once past it")
	var e: SimEvent = w.of(&"stage_seasoned")[0] if w.of(&"stage_seasoned").size() == 1 else null
	if check(e != null, "the event"):
		check_eq(e.key_for("TOAST"), &"MILESTONE_STAGE_SEASONED_TOAST", "its copy is the milestone's toast")


func test_only_a_feed_and_never_a_step() -> void:
	# An older save already mature with no toast yet: live steps, catch-up, a smell and a move don't fire it.
	var w: World = new_game(T0 + 7 * H)
	w.feed(2.0)
	_settle(w)
	w.feed(2.0)
	w.state.maturity = 0.6
	w.live_to(w.state.sim_time_unix + 2 * H)
	w.away_to(w.state.sim_time_unix + 8 * H)
	w.smell()
	w.move(&"window_sill")
	w.move(&"counter")
	w.away_to(w.state.sim_time_unix + 2 * H)
	check_eq(w.of(&"stage_mature").size(), 0, "nothing until a feed")
	w.feed(2.0)
	check_eq(w.times(&"stage_mature"), [w.state.sim_time_unix], "the next feed tells it")
	for r: EventRule in EventRules.step_registry(true):
		check(not SimEvent.STAGE_TOAST_IDS.has(r.id), "%s is not a step rule" % r.id)


func test_never_while_it_shows_danger_or_on_an_empty_jar() -> void:
	# CLAUDE.md rule 5. A feed keeps only 0.3 of the mold risk (MOLD_FEED_KEEP), so a fed starter can't read
	# unhealthy in real play: the crossing feed's own context, with only the derived state or the jar changed.
	var rule := RuleStageToast.new(&"mature")
	var w: World = _near(MATURE)
	var seen: Array[bool] = []
	w.before_admit = func(ctx: EventContext) -> void:
		if not seen.is_empty() or ctx.state.maturity < MATURE:
			return
		var real: StringName = ctx.derived.state
		for st: StringName in [real, &"unhealthy", &"moldy"]:
			ctx.derived.state = st
			seen.append(rule.evaluate(ctx) != null)
		ctx.derived.state = real
		ctx.state.empty = true
		seen.append(rule.evaluate(ctx) != null)
		ctx.state.empty = false
		var action: GameAction = ctx.last_action
		ctx.last_action = SmellAction.new()
		seen.append(rule.evaluate(ctx) != null)
		ctx.last_action = null
		seen.append(rule.evaluate(ctx) != null)
		ctx.last_action = action
	_feed_until(w, MATURE, &"stage_mature")
	check_eq(seen, [true, false, false, false, false, false] as Array[bool],
		"due on the clean feed; not when unhealthy, moldy, empty, on a smell or on a step")


func test_once_per_starter_and_a_new_starter_earns_it_again() -> void:
	var w: World = _near(MATURE)
	var first: int = _feed_until(w, MATURE, &"stage_mature")
	check(first > 0, "the first starter reaches mature")
	w.away_to(w.state.sim_time_unix + H)
	w.new_starter(&"restart")
	w.feed(2.0)
	_settle(w)
	w.state.maturity = MATURE - 0.002
	var second: int = _feed_until(w, MATURE, &"stage_mature")
	check(second > first, "the new starter reaches mature too")
	check_eq(w.times(&"stage_mature"), [first, second], "each starter gets its own")


func test_a_toast_the_info_cap_blocks_comes_on_the_next_feed() -> void:
	# Four info events already admitted today (EventScheduler.DAILY_CAPS): the crossing feed's toast is blocked,
	# a second feed the same day too (the cap is the local day's), and the next day's feed, still at mature,
	# brings it.
	var w: World = _near(MATURE)
	var filled: Array[bool] = []
	w.before_admit = func(ctx: EventContext) -> void:
		if not filled.is_empty() or ctx.state.maturity < MATURE:
			return
		ctx.ledger.roll_day(LocalDay.day_key(ctx.state.sim_time_unix, ctx.utc_offset_s))
		ctx.ledger.day_counts[&"info"] = EventScheduler.DAILY_CAPS[&"info"]
		filled.append(true)
	for i: int in 6:
		w.feed(2.0)
		if not filled.is_empty():
			break
		w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(filled.size(), 1, "a feed reached mature")
	check_eq(w.of(&"stage_mature").size(), 0, "the cap blocked it")
	var day: int = LocalDay.day_index(w.state.sim_time_unix, 0)
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(LocalDay.day_index(w.state.sim_time_unix, 0), day, "the same local day")
	w.feed(2.0)
	check_eq(w.of(&"stage_mature").size(), 0, "still blocked that day")
	w.away_to(w.state.sim_time_unix + 12 * H)
	check_eq(LocalDay.day_index(w.state.sim_time_unix, 0), day + 1, "the next day")
	w.feed(2.0)
	check(SimConstants.maturity_stage(w.state.maturity) == &"mature", "still mature")
	check_eq(w.times(&"stage_mature"), [w.state.sim_time_unix], "the next day's feed brings it")
