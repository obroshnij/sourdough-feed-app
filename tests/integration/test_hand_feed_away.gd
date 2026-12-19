extends CounterWorldCase
## QA, 6D (test-plan AC-42.17; D-095; architecture §17.5, World._stage_counter): a feed with the jar away from the
## counter, end to end through the real World, the counter UI and a real Session. The props are the counter's, so
## the view stages the feed there with a crossfade cut and unstages it with another on every ending. It is view
## only: the Session's environment, World.place and the info line's place and temperature stay the real ones on
## every frame, and an applied feed is applied at the real place.

## Each frame: [Session location, Session temperature_c, World.place, World.staged_place(), World.cut_left,
## the info line's place key, its temperature].
var _rows: Array[Array] = []


func after_each() -> void:
	if tree != null and tree.process_frame.is_connected(_record):
		tree.process_frame.disconnect(_record)
	await super()


func test_ac_42_17_an_applied_feed_at_the_warm_spot_is_staged_on_the_counter_and_applied_there() -> void:
	if not await _away(&"warm_spot"):
		return
	var feeds: int = session.get_history().real_feeds
	var f_tap: int = _rows.size()
	if not await open_feed():
		return
	_check_staged_in(f_tap)
	if not check(await open_lid(), "the lid comes off by its assist"):
		return
	await frames(5)
	emit(&"feed_manual", [true])
	emit(&"feed_op", [JarDraft.OP_POUR_FLOUR, 30.0])
	emit(&"feed_op", [JarDraft.OP_POUR_WATER, 30.0])
	emit(&"feed_manual", [false])
	await frames(5)
	var from: int = order.size()
	var f_end: int = _rows.size()
	ui.counter.right_pill.pressed.emit()
	if not check(await until(func() -> bool: return rows(&"hand_feed_ended", from).size() > 0, 6.0), "the feed commits"):
		return
	var ends: Array[Array] = rows(&"hand_feed_ended", from)
	check_eq(ends[0][1], JarDraft.ENDING_APPLIED, "applied")
	await _check_unstaged(f_end, &"warm_spot")
	check_eq(session.get_history().real_feeds, feeds + 1, "one feed in the history")
	var env: EnvironmentState = session.get_environment()
	check(env.location == &"warm_spot" and is_equal_approx(env.temperature_c, 26.0),
		"the feed is applied at the real place: %s at %.1f °C" % [env.location, env.temperature_c])
	_check_rows_real(&"warm_spot", 26.0)


func test_ac_42_17_a_canceled_feed_in_the_fridge_crossfades_back_with_nothing_applied() -> void:
	if not await _away(&"fridge"):
		return
	var feeds: int = session.get_history().real_feeds
	var f_tap: int = _rows.size()
	if not await open_feed():
		return
	_check_staged_in(f_tap)
	emit(&"feed_op", [JarDraft.OP_POUR_WATER, 0.0])
	var from: int = order.size()
	var f_end: int = _rows.size()
	ui.counter.plate.close_button.pressed.emit()
	if not check(await until(func() -> bool: return rows(&"hand_feed_ended", from).size() > 0, 4.0), "✕ ends the feed"):
		return
	check_eq(rows(&"hand_feed_ended", from)[0][1], JarDraft.ENDING_CANCELED, "canceled")
	await _check_unstaged(f_end, &"fridge")
	check_eq(session.get_history().real_feeds, feeds, "nothing applied")
	_check_rows_real(&"fridge", 4.0)


# ------------------------------------------------------------------ helpers

## The World, UI and Session on at_peak, the jar moved to `place` by the Session and settled there, and the
## frame log started.
func _away(place: StringName) -> bool:
	if not await mount_world_ui():
		return false
	var r: ActionResult = session.apply(SetEnvironmentAction.to_location(place))
	if not check(r != null and r.ok, "the jar moves to %s" % place):
		return false
	if not check(await until(func() -> bool: return world.place == place and not world.is_busy(), 6.0),
			"the view moves the jar to %s and settles" % place):
		return false
	await frames(5)
	_rows.clear()
	tree.process_frame.connect(_record)
	return true


func _record() -> void:
	var env: EnvironmentState = session.get_environment() if session != null else null
	var args: Dictionary = ui.hud.reading_args() if ui != null else {}
	_rows.append([env.location if env != null else &"", env.temperature_c if env != null else NAN,
		world.place, world.staged_place(), world.cut_left, args.get("place", ""), args.get("temp", NAN)])


## From the Feed tap: a crossfade cut, then staged on the counter, with the props in.
func _check_staged_in(from: int) -> void:
	check_eq(world.staged_place(), &"counter", "the feed is staged on the counter")
	check(world.hand_feed_active() and world.hand_feed.showing(), "the props are in")
	check(_cut_in(from), "a crossfade cut carries the jar to the counter")


## After the ending: a crossfade cut back, unstaged, the jar at `place` with the props gone.
func _check_unstaged(from: int, place: StringName) -> void:
	# ✕ ends the feed in the same frame: let a few frames log the cut.
	await frames(3)
	check(await until(func() -> bool: return world.staged_place() == &"" and not world.hand_feed.showing(), 4.0),
		"unstaged and the props gone (staged %s)" % world.staged_place())
	check(_cut_in(from), "a crossfade cut carries the jar back")
	check_eq(world.place, place, "the jar is back at %s" % place)


func _cut_in(from: int) -> bool:
	for i: int in range(from, _rows.size()):
		if float(_rows[i][4]) > 0.0:
			return true
	return false


## On every frame logged: the Session's place and temperature, World.place and the info line's place and
## temperature are the real ones.
func _check_rows_real(place: StringName, temp_c: float) -> void:
	if not check(_rows.size() > 30, "frames on record: %d" % _rows.size()):
		return
	var info_place: Variant = _rows[0][5]
	var info_temp: Variant = _rows[0][6]
	check(String(info_place).to_lower().ends_with(String(place)), "the info line shows %s before the feed: %s" % [place, info_place])
	var bad: PackedStringArray = PackedStringArray()
	var staged: int = 0
	for i: int in _rows.size():
		var r: Array = _rows[i]
		if r[3] == &"counter":
			staged += 1
		if r[0] != place or not is_equal_approx(float(r[1]), temp_c) or r[2] != place or r[5] != info_place \
				or r[6] != info_temp:
			if bad.size() < 4:
				bad.append("frame %d: %s" % [i, str(r)])
	check(staged > 10, "staged for %d of %d frames" % [staged, _rows.size()])
	check(bad.is_empty(), "the real place and temperature on every frame: %s" % ", ".join(bad))
