extends RulesCase
## first_acetone (events-catalog §4.1, game-mechanics §7.4): the first smell result whose primary descriptor
## is acetone or alcohol. info, one-time per player (the per-save one_time flag). Owner: T4.

const ID: StringName = &"first_acetone"


static func _sharp(env: EnvironmentState) -> Callable:
	return func(_p: StarterState, _pd: DerivedState, s: StarterState, _d: DerivedState) -> bool:
		var primary: StringName = SmellModel.read(s, env).primary
		return primary == &"acetone" or primary == &"alcohol"


func test_fires_on_the_first_sharp_smell_not_one_step_before() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	var sharp: int = first_time(w, w.state.sim_time_unix + 48 * H, _sharp(w.env))
	check(sharp > 0, "after a 1:1:1 feed the smell turns sharp within 48 h (spec §13: alcohol from about 16 h)")
	w.away_to(sharp - SimConstants.GRID_S)
	var before: StringName = SmellModel.read(w.state, w.env).primary
	check(before != &"alcohol" and before != &"acetone", "one step before, the smell is %s" % before)
	w.smell()
	check_eq(w.of(ID).size(), 0, "a smell one step before doesn't fire it")
	w.away_to(sharp)
	check_eq(w.of(ID).size(), 0, "time passing alone never fires it")
	w.smell()
	check_eq(w.times(ID), [sharp], "the first sharp smell fires it (%s)" % hours(sharp))
	check_eq(w.of(ID)[0].tier, &"info", "tier")
	check(w.ledger.once_flags.get(ID, false), "admitted with the per-save one_time flag")


func test_one_time_per_player_across_starters() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	w.away_to(w.state.sim_time_unix + 30 * H)
	w.smell()
	check_eq(w.of(ID).size(), 1, "30 h unfed smells sharp")
	w.away_to(w.state.sim_time_unix + 30 * H)
	check_eq(SmellModel.read(w.state, w.env).primary in [&"acetone", &"alcohol"], true, "still sharp at 60 h")
	w.smell()
	check_eq(w.of(ID).size(), 1, "the second sharp smell doesn't fire it again")
	# A new starter keeps the ledger: the player already knows this lesson (progression §3).
	w.new_starter(&"restart")
	w.feed()
	w.away_to(w.state.sim_time_unix + 30 * H)
	w.smell()
	check_eq(SmellModel.read(w.state, w.env).primary in [&"acetone", &"alcohol"], true,
		"the new starter smells sharp too")
	check_eq(w.of(ID).size(), 1, "but the player already had it: one per player, not per starter")


func test_never_at_the_watch_stage_or_with_warning_signs() -> void:
	if not require(&"m5_catchup"):
		return
	# V9: unfed at the counter. Smell first at the watch stage (mold_risk 0.3, musty first), then at warning.
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	var watch: int = first_time(w, w.state.sim_time_unix + 6 * DAY,
		func(_p: StarterState, _pd: DerivedState, s: StarterState, _d: DerivedState) -> bool:
			return s.mold_risk >= 0.3)
	check(watch > 0, "the watch stage arrives (spec §10)")
	w.away_to(watch)
	check_eq(SmellModel.read(w.state, w.env).primary, &"musty", "musty is listed first at the watch stage")
	w.smell()
	check_eq(w.of(ID).size(), 0, "a musty smell never fires the 'that's hunger' toast")
	var unhealthy: int = first_time(w, w.state.sim_time_unix + 3 * DAY, enters_state(&"unhealthy"))
	w.away_to(unhealthy)
	w.smell()
	check_eq(w.of(ID).size(), 0, "nor with warning signs")


func test_same_after_live_play_and_catch_up() -> void:
	if not require(&"m5_catchup"):
		return
	var worlds: Array[World] = []
	for live: bool in [true, false]:
		var w: World = new_game(T0 + 7 * H)
		w.feed()
		var t: int = w.state.sim_time_unix + 20 * H
		if live:
			w.live_to(t)
		else:
			w.away_to(t)
		w.smell()
		worlds.append(w)
	check_eq(worlds[0].of(ID).size(), 1, "a smell after 20 h of live play fires it")
	check_eq(worlds[1].times(ID), worlds[0].times(ID), "the same smell after a catch-up fires it at the same time")
