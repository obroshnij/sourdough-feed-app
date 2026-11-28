extends SliceCase
## Phase 4, AC-20.1 to AC-20.8: the warning-signs notification (D-025, D-057) through the real Session, with
## T1's recording NotifierBackend standing in for the iOS plugin. The expected fire time comes from an
## independent loop here: step the saved starter in its place until the sim derives `unhealthy`, then apply
## quiet hours (22:00 to 08:00 local moves to 08:00, D-063). Synthetic data only.

const ID: String = "warning_signs"


func test_ac_20_1_off_by_default_and_no_permission_until_opted_in() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = phone("ac20_1")
	h.seed_save(SliceHarness.mature())
	var s: GameSession = h.launch()
	check(not h.settings.notifications, "off by default")
	s.on_background()
	s.on_resume()
	h.play(HOUR)
	s.on_background()
	check(not _has_call(h, "permission"), "no permission request while off")
	check(not _has_call(h, "schedule:"), "nothing scheduled while off")
	h.notifier_backend.grant = false
	check(not s.set_notifications_enabled(true), "a refused permission leaves it off")
	check(not h.settings.notifications, "still off")
	h.notifier_backend.grant = true
	check(s.set_notifications_enabled(true), "allowed")
	check_eq(_count(h, "permission"), 2, "one permission request per opt-in attempt")


func test_ac_20_2_one_schedule_at_the_warning_forecast() -> void:
	if not require(&"p4_contracts"):
		return
	# The raw forecast lands near 23:18 UTC (about 86 h after the background). At UTC that is quiet hours, so it
	# moves to 08:00 the next morning; at UTC-10 it is 13:18 local and stays. Both branches run here.
	for offset: int in [0, -10 * HOUR]:
		var start: int = T0 + 9 * HOUR
		var h: SliceHarness = phone("ac20_2_%d" % offset, T0, offset)
		h.seed_save(SliceHarness.mature())
		var s: GameSession = h.launch()
		s.set_notifications_enabled(true)
		h.clock.set_now(start)
		s.on_resume()
		s.on_background()
		var want: int = _expected_fire(h.disk_starter(), s.get_environment(), h.clock.local_utc_offset_s())
		check(want > 0, "the counter starter does reach warning signs")
		check_eq(h.notifier_backend.pending.size(), 1, "exactly one pending")
		if not h.notifier_backend.pending.has(ID):
			fail("the pending notification is not %s" % ID)
			return
		var got: Dictionary = h.notifier_backend.pending[ID]
		check(absi(int(got["fire_unix"]) - want) <= MIN, "fires at %d, the forecast says %d (± 60 s)" % [got["fire_unix"], want])
		check_eq(String(got["title"]), TranslationServer.translate("NOTIF_WARNING_TITLE"), "the title key")
		check(String(got["body"]).contains(SliceHarness.STARTER_NAME), "the body names the starter")
		print("    AC-20.2: UTC%+d h, background at +9 h, fires %.1f h later at %s local" % [
			offset / HOUR, (int(got["fire_unix"]) - start) / 3600.0, _clock_text(int(got["fire_unix"]), offset)])


func test_ac_20_3_never_more_than_one_pending() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = phone("ac20_3")
	h.seed_save(SliceHarness.mature())
	var s: GameSession = h.launch()
	s.set_notifications_enabled(true)
	var worst: int = 0
	for i: int in 12:
		s.on_background()
		s.on_background()
		worst = maxi(worst, h.notifier_backend.pending.size())
		match i % 4:
			0:
				s.on_resume()
				h.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
			1:
				s.on_resume()
				h.apply(SetEnvironmentAction.to_location(&"warm_spot" if i % 8 == 1 else &"counter"))
			2:
				h.kill()
				h.clock.advance(3 * HOUR)
				s = h.launch()
			3:
				h.clock.advance(HOUR)
				s.on_resume()
		worst = maxi(worst, h.notifier_backend.pending.size())
	check(worst <= 1, "at most 1 pending at any time (saw %d)" % worst)


func test_ac_20_4_cancelled_before_the_return_flow() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = phone("ac20_4")
	h.seed_save(SliceHarness.mature())
	var s: GameSession = h.launch()
	s.set_notifications_enabled(true)
	s.on_background()
	check_eq(h.notifier_backend.pending.size(), 1, "pending while away")
	var seen: Array[int] = []
	var probe: Callable = func(_summary: CatchUpResult) -> void: seen.append(h.notifier_backend.pending.size())
	s.resumed.connect(probe)
	h.clock.advance(2 * HOUR)
	s.on_resume()
	s.resumed.disconnect(probe)
	check_eq(seen.size(), 1, "resumed fired once")
	if not seen.is_empty():
		check_eq(seen[0], 0, "cancelled before resumed fires")
	s.on_background()
	check_eq(h.notifier_backend.pending.size(), 1, "pending again after the next background")
	h.kill()
	h.clock.advance(HOUR)
	h.launch()
	check_eq(h.notifier_backend.pending.size(), 0, "a relaunch cancels it")


func test_ac_20_5_quiet_hours_move_to_eight_in_the_morning() -> void:
	if not require(&"p4_contracts"):
		return
	for offset: int in [0, 3600, -5 * 3600, 9 * 3600]:
		var day: int = T0 - offset  # local midnight
		var rows: Array[Array] = [[21 * 60 + 59, 21 * 60 + 59], [22 * 60, 24 * 60 + 8 * 60], [23 * 60 + 30, 24 * 60 + 8 * 60],
			[3 * 60, 8 * 60], [7 * 60 + 59, 8 * 60], [8 * 60, 8 * 60], [13 * 60, 13 * 60]]
		for row: Array in rows:
			var at: int = day + int(row[0]) * 60
			check_eq(Notifier.after_quiet_hours(at, offset), day + int(row[1]) * 60,
				"offset %+d h, %s local" % [offset / 3600, _clock_text(at, offset)])


func test_ac_20_6_nothing_scheduled_when_there_is_nothing_to_warn_about() -> void:
	if not require(&"p4_contracts"):
		return
	var cases: Array[Array] = [["fridge", &"fridge", 0.0, false], ["already unhealthy", &"counter", 0.6, false],
		["moldy", &"counter", 1.0, true]]
	for c: Array in cases:
		var h: SliceHarness = phone("ac20_6_%s" % String(c[0]).replace(" ", "_"))
		var st: StarterState = SliceHarness.mature()
		st.mold_risk = c[2]
		st.moldy = c[3]
		if c[1] == &"fridge":
			st.temp_c = 4.0
		h.seed_save(st, EnvironmentState.at_location(c[1]))
		var s: GameSession = h.launch()
		s.set_notifications_enabled(true)
		s.on_background()
		check_eq(h.notifier_backend.pending.size(), 0, "%s: nothing scheduled" % c[0])
	# The empty jar after a discard.
	var e: SliceHarness = phone("ac20_6_empty")
	var moldy: StarterState = SliceHarness.mature()
	moldy.mold_risk = 1.0
	moldy.moldy = true
	e.seed_save(moldy)
	var se: GameSession = e.launch()
	se.set_notifications_enabled(true)
	check(e.apply(DiscardStarterAction.to_empty_jar()).ok, "discarded to the empty jar")
	se.on_background()
	check_eq(e.notifier_backend.pending.size(), 0, "empty jar: nothing scheduled")
	# A gifted starter with no name yet (onboarding).
	var u: SliceHarness = phone("ac20_6_unnamed")
	var su: GameSession = u.launch()
	su.set_notifications_enabled(true)
	su.on_background()
	check_eq(u.notifier_backend.pending.size(), 0, "no name yet: nothing scheduled")


func test_ac_20_7_and_20_8_only_the_warning_and_the_same_time_every_run() -> void:
	if not require(&"p4_contracts"):
		return
	var fires: Array[int] = []
	for i: int in 2:
		var h: SliceHarness = phone("ac20_8_%d" % i)
		h.seed_save(SliceHarness.mature(), null, 7)
		var s: GameSession = h.launch()
		s.set_notifications_enabled(true)
		var rng_before: String = str(h.disk_payload().get("rng", {}))
		s.on_background()
		check_eq(str(h.disk_payload().get("rng", {})), rng_before, "the forecast takes no RNG draw")
		for call: String in h.notifier_backend.calls:
			if call.begins_with("schedule:"):
				check(call.begins_with("schedule:%s@" % ID), "only the warning is ever scheduled (%s)" % call)
		if h.notifier_backend.pending.has(ID):
			fires.append(int(h.notifier_backend.pending[ID]["fire_unix"]))
	check_eq(fires.size(), 2, "both phones scheduled it")
	if fires.size() == 2:
		check_eq(fires[0], fires[1], "the same save and clock give the same time")


# ------------------------------------------------------------------ oracle and helpers

## Independent of Notifier: step a copy in its place until the sim derives unhealthy, then quiet hours.
static func _expected_fire(st: StarterState, env: EnvironmentState, offset: int) -> int:
	var s: StarterState = st.copy()
	for i: int in 14 * 1440:
		Sim.step(s, env)
		if StateDeriver.derive(s, env).state == &"unhealthy":
			var fire: int = st.sim_time_unix + (i + 1) * 60
			var minute: int = posmod(fire + offset, 86400) / 60
			var midnight: int = fire - posmod(fire + offset, 86400)
			if minute >= 22 * 60:
				return midnight + 86400 + 8 * 3600
			if minute < 8 * 60:
				return midnight + 8 * 3600
			return fire
	return 0


static func _clock_text(unix: int, offset: int) -> String:
	var m: int = posmod(unix + offset, 86400) / 60
	return "%02d:%02d" % [m / 60, m % 60]


static func _has_call(h: SliceHarness, prefix: String) -> bool:
	return _count(h, prefix) > 0


static func _count(h: SliceHarness, prefix: String) -> int:
	var n: int = 0
	for c: String in h.notifier_backend.calls:
		if c.begins_with(prefix):
			n += 1
	return n
