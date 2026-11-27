extends RulesCase
## off_to_nap (events-catalog §4.2, game-mechanics §7.4): moved into the fridge from another place. info,
## 24 h cooldown. Not on re-choosing the fridge, not while unhealthy (readings). Owner: T4.

const ID: StringName = &"off_to_nap"


func test_fires_on_the_move_into_the_fridge() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	w.away_to(T0 + 8 * H)
	check_eq(only(w.move(&"warm_spot"), [ID]).size(), 0, "a move to the warm spot is not a nap")
	w.away_to(T0 + 9 * H - SimConstants.GRID_S)
	check_eq(w.of(ID).size(), 0, "time passing never fires it")
	w.away_to(T0 + 9 * H)
	var admitted: Array[SimEvent] = w.move(&"fridge")
	check_eq(only(admitted, [ID]).size(), 1, "the move into the fridge fires it")
	check_eq(w.times(ID), [T0 + 9 * H], "at the move's grid time")
	var e: SimEvent = w.of(ID)[0] if w.of(ID).size() == 1 else null
	if e != null:
		check_eq(e.tier, &"info", "tier")
		check_eq(e.payload.get("time_unix"), T0 + 9 * H, "payload time for {time}")


func test_choosing_the_fridge_again_is_not_a_move() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.move(&"fridge")
	w.away_to(w.state.sim_time_unix + 2 * DAY)
	check_eq(w.of(ID).size(), 1, "the first move fires it")
	w.move(&"fridge")
	check_eq(w.of(ID).size(), 1, "re-applying the fridge 2 days later (the place sheet does) doesn't fire it")


func test_24_hour_cooldown() -> void:
	if not require(&"p4_contracts"):
		return
	# AC-06.5: 50 moves between the fridge and the counter in a minute.
	var w: World = new_game(T0 + 7 * H)
	for i: int in 25:
		w.move(&"fridge")
		w.move(&"counter")
	check_eq(w.times(ID), [T0 + 7 * H], "one nap event for 25 fridge moves at once")
	w.away_to(T0 + 7 * H + DAY - SimConstants.GRID_S)
	w.move(&"fridge")
	w.move(&"counter")
	check_eq(w.of(ID).size(), 1, "still none a minute before 24 h")
	w.away_to(T0 + 7 * H + DAY)
	w.move(&"fridge")
	check_eq(w.times(ID), [T0 + 7 * H, T0 + 7 * H + DAY], "at 24 h it fires again")


func test_not_while_unhealthy() -> void:
	if not require(&"p4_contracts"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	var unhealthy: int = first_time(w, w.state.sim_time_unix + 7 * DAY, enters_state(&"unhealthy"))
	check(unhealthy > 0, "V9: warning signs after about 4.5 days unfed")
	w.away_to(unhealthy)
	w.move(&"fridge")
	check_eq(w.of(ID).size(), 0, "no 'it can wait days or weeks' next to warning signs")
	# After a rescue feed it is a normal move again.
	w.move(&"counter")
	w.feed()
	check_ne(w.derived().state, &"unhealthy", "a feed ends the warning signs (L-9)")
	w.move(&"fridge")
	check_eq(w.of(ID).size(), 1, "then the fridge move fires it")


func test_same_after_live_play_and_catch_up() -> void:
	if not require(&"p4_contracts"):
		return
	var worlds: Array[World] = []
	for live: bool in [true, false]:
		var w: World = new_game(T0 + 7 * H)
		w.feed()
		if live:
			w.live_to(T0 + 10 * H)
		else:
			w.away_to(T0 + 10 * H)
		w.move(&"fridge")
		worlds.append(w)
	check_eq(worlds[0].of(ID).size(), 1, "fires after live play")
	check_eq(worlds[1].times(ID), worlds[0].times(ID), "and at the same time after a catch-up")
