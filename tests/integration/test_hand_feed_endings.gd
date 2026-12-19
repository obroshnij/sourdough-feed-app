extends CounterCase
## 6D, AC-42.2, AC-42.8 (the UI half) and the endings in ux §25.9 and §25.12, through T3's flow and T1's Session
## with the test as the view (CounterCase):
## - HF-12: ✕ at every point (open, pour, flour, blend, water, stir) ends `canceled` and applies nothing.
##   HAND_TOAST_STOPPED shows only when the jar visibly reverts (grams moved, or a stir), so never at `open`.
## - The quiet lid: the lid back on with nothing done ends `canceled`, with no toast. Feed then ✕ with the lid
##   never off is the same (the 2-tap "open and leave" budget).
## - An adjust applies, shows its journal line as the toast, and no result card (game-copy §11, ux §25.9).
## - HF-13 on the UI: a moldy jar's Feed opens nothing and says MOLD_FEED_BLOCKED.
## - HF-10's UI half: mold arriving while the counter is open ends `mold`, nothing applies, and Feed stays locked.
## - HF-06b's UI half: 10 minutes or more in the background ends `expired`, with HAND_TOAST_STOPPED after the
##   return; under 10 minutes the feed resumes as it was and still commits.
## - HF-07: a desktop quit (WM_CLOSE_REQUEST) drops the feed with no ending and no toast.
## Gated on p6d_core and T3's counter (the feed sheet gone).

const POINTS: Array[StringName] = [&"open", &"pour", &"flour", &"blend", &"water", &"stir"]
## Long enough for the ending's toast at UiMotion.time_scale 0.05, with room for a loaded machine.
const TOAST_WAIT_S: float = 1.0


func test_hf_12_the_x_at_every_point_applies_nothing() -> void:
	if not ready_6d():
		return
	for point: StringName in POINTS:
		if not await mount_counter():
			return
		if not check(await open_counter(), "%s: Feed opens the counter" % point):
			return
		await lid_off()
		for p: StringName in POINTS.slice(0, POINTS.find(point) + 1):
			_do(p)
		await tree.process_frame
		var before: Dictionary = session.get_starter().to_dict()
		var journal: int = session.get_journal().size()
		flow.call(&"cancel")
		await tree.process_frame
		check(endings.size() == 1 and endings[0]["ending"] == JarDraft.ENDING_CANCELED,
			"%s: ✕ ends canceled: %s" % [point, str(endings)])
		check(not is_open(), "%s: the counter closed" % point)
		check(session.get_starter().to_dict() == before, "%s: nothing applied" % point)
		check_eq(session.get_journal().size(), journal, "%s: no journal entry" % point)
		var toast: String = await _toast_after(TOAST_WAIT_S)
		var want: String = "" if point == &"open" else tr(&"HAND_TOAST_STOPPED")
		check_eq(toast, want, "%s: the stop toast only when the jar visibly reverts" % point)
		await after_each()
		await before_each()


func test_the_quiet_lid_and_the_two_tap_leave_show_no_toast() -> void:
	if not ready_6d():
		return
	if not await mount_counter():
		return
	var journal: int = session.get_journal().size()
	var before: Dictionary = session.get_starter().to_dict()
	# Feed, ✕: the lid never came off.
	check(await open_counter(), "Feed opens the counter")
	flow.call(&"cancel")
	await tree.process_frame
	check_eq(await _toast_after(TOAST_WAIT_S), "", "Feed then ✕: no toast")
	# Feed, lid off, lid on with nothing done.
	check(await open_counter(), "Feed opens the counter again")
	await lid_off()
	var got: Array[Dictionary] = await lid_on()
	check(got.size() == 1 and got[0]["ending"] == JarDraft.ENDING_CANCELED, "Lid on, nothing done: canceled: %s" %
		str(got))
	check_eq(await _toast_after(TOAST_WAIT_S), "", "Lid on, nothing done: no toast")
	check(session.get_starter().to_dict() == before, "Nothing applied")
	check_eq(session.get_journal().size(), journal, "No journal entry")


func test_an_adjust_shows_its_line_as_a_toast_and_no_result_card() -> void:
	if not ready_6d():
		return
	if not await mount_counter():
		return
	if not check(await open_counter(), "Feed opens the counter"):
		return
	await lid_off()
	op(&"pour_out", 40.0)
	await tree.process_frame
	var got: Array[Dictionary] = await lid_on()
	check(got.size() == 1 and got[0]["ending"] == JarDraft.ENDING_APPLIED and got[0]["ok"],
		"A pour-out alone applies: %s" % str(got))
	check(got.size() == 1 and not got[0]["preview"], "An adjust has no preview")
	check_close(session.get_starter().mass_g, 110.0, 0.0, 1e-9, "150 g less 40 g")
	var want: String = session.format_text(&"JOURNAL_LOG_ADJUST_OUT", {"grams": 40})
	var seen: Array[String] = []
	var t_end: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < t_end:
		var text: String = toast_text()
		if text != "" and not seen.has(text):
			seen.append(text)
		check(not (ui.card.is_shown() and ui.card.kind == &"feed_result"), "No result card for an adjust")
		if seen.has(want):
			break
		await tree.process_frame
	check(seen.has(want), "The adjust's journal line shows as the toast (%s), saw %s" % [want, str(seen)])


func test_hf_13_a_moldy_jar_opens_no_counter() -> void:
	if not ready_6d():
		return
	if not await mount_counter("moldy"):
		return
	check(not await open_counter(), "Feed opens nothing on a moldy jar")
	check_eq(StringName(flow.get(&"last_refusal")), GameAction.REASON_MOLDY, "The refusal is MOLD_FEED_BLOCKED")
	check_eq(await _toast_after(TOAST_WAIT_S), tr(GameAction.REASON_MOLDY), "MOLD_FEED_BLOCKED shows")
	check(endings.is_empty(), "No ending: nothing opened")


func test_hf_10_mold_arriving_mid_feed_ends_mold() -> void:
	if not ready_6d():
		return
	if not await mount_counter("unhealthy"):
		return
	var hours: int = _hours_to_mold(session.get_starter(), session.get_environment())
	if not check(hours > 0, "The unhealthy fixture turns moldy within 400 h (%d h)" % hours):
		return
	if not check(await open_counter(), "Feed opens the counter on an unhealthy jar"):
		return
	await lid_off()
	_do(&"pour")
	_do(&"flour")
	_do(&"water")
	var journal: int = session.get_journal().filter(func(e: JournalEntry) -> bool: return e.kind == &"feed").size()
	clock.advance(hours * 3600)
	session.tick()
	await tree.process_frame
	check(session.get_starter().moldy, "Moldy after %d h" % hours)
	check(endings.size() == 1 and endings[0]["ending"] == JarDraft.ENDING_MOLD, "The feed ends mold: %s" %
		str(endings))
	check(not is_open(), "The counter closed")
	check_eq(session.get_journal().filter(func(e: JournalEntry) -> bool: return e.kind == &"feed").size(), journal,
		"No feed applied")
	check(not await open_counter(), "Feed stays locked after mold")
	check_eq(StringName(flow.get(&"last_refusal")), GameAction.REASON_MOLDY, "The refusal is MOLD_FEED_BLOCKED")


func test_hf_06b_ten_minutes_away_expires_and_nine_resumes() -> void:
	if not ready_6d():
		return
	for away_min: int in [9, 10]:
		if not await mount_counter():
			return
		if not check(await open_counter(), "%d min: Feed opens the counter" % away_min):
			return
		await lid_off()
		_do(&"pour")
		_do(&"flour")
		await tree.process_frame
		var held: String = "%s" % str(draft().to_action().to_dict())
		ui.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		session.on_background()
		clock.advance(away_min * 60)
		session.on_resume()
		await tree.process_frame
		if away_min < 10:
			check(endings.is_empty() and is_open(), "9 min: the feed resumes as it was: %s" % str(endings))
			check_eq(str(draft().to_action().to_dict()), held, "9 min: the draft is unchanged")
			_do(&"water")
			var got: Array[Dictionary] = await lid_on()
			check(got.size() == 1 and got[0]["ok"], "9 min: the feed still commits: %s" % str(got))
		else:
			check(endings.size() == 1 and endings[0]["ending"] == JarDraft.ENDING_EXPIRED,
				"10 min: the feed expires: %s" % str(endings))
			check_eq(await _toast_after(3.0), tr(&"HAND_TOAST_STOPPED"), "10 min: the stop toast after the return")
		await after_each()
		await before_each()


func test_hf_07_a_desktop_quit_drops_the_feed_quietly() -> void:
	if not ready_6d():
		return
	if not await mount_counter():
		return
	if not check(await open_counter(), "Feed opens the counter"):
		return
	await lid_off()
	_do(&"pour")
	_do(&"flour")
	_do(&"water")
	var journal: int = session.get_journal().size()
	ui.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await tree.process_frame
	check(endings.is_empty(), "No ending signal on a quit: %s" % str(endings))
	check(not is_open(), "The draft is gone")
	check_eq(session.get_journal().size(), journal, "Nothing applied")
	check_eq(await _toast_after(TOAST_WAIT_S), "", "No toast")


## What `point` adds, through the view's Bus path. The at_peak jar weighs 150 g with no hooch.
func _do(point: StringName) -> void:
	match point:
		&"pour":
			op(&"pour_out", 100.0)
		&"flour":
			pick(&"white_bread")
			op(&"pour_flour", 30.0)
		&"blend":
			pick(&"rye")
			op(&"pour_flour", 20.0)
		&"water":
			op(&"pour_water", 50.0)
		&"stir":
			op(&"stir_to", 1.0)


## The first toast text seen within `max_s`, or "" when none shows.
func _toast_after(max_s: float) -> String:
	var t_end: int = Time.get_ticks_msec() + int(max_s * 1000.0)
	while Time.get_ticks_msec() < t_end:
		var text: String = toast_text()
		if text != "":
			return text
		await tree.process_frame
	return toast_text()


## Hours of counter time until `s` latches moldy, or -1 past 400 h. Steps a copy; the Session is untouched.
static func _hours_to_mold(s: StarterState, env: EnvironmentState) -> int:
	var c: StarterState = s.copy()
	for h: int in range(1, 401):
		for m: int in 60:
			Sim.step(c, env)
		if c.moldy:
			return h
	return -1
