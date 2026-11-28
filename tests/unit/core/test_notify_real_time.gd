extends CoreCase
## AC-20.6's time-scale case (D-068, QA's OD-40): the warning-signs notification is always scheduled on the
## device's wall clock, never on a debug time scale or jump. Clock.real_now_unix() is the wall clock;
## FakeClock.time_travel() runs the session clock ahead of it the way a DebugClock does. Owner: T1.

const H: int = 3600
const DAY: int = 86400


func before_each() -> void:
	I18nLoader.load_all()


func _session(dir: String, clock: Clock, notes: NotifierBackend) -> GameSession:
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"), notes)
	s.boot()
	return s


## The pending warning's fire time, or 0.
static func _pending_fire(notes: NotifierBackend) -> int:
	var p: Dictionary = notes.pending.get(Notifier.WARNING_ID, {})
	return int(p.get("fire_unix", 0))


## Seconds of sim time left until the warning signs, as of the session clock's `now`.
static func _left_s(s: GameSession, now: int) -> int:
	var st: StarterState = s.get_starter()
	return st.sim_time_unix + Forecast.warning_signs_after_s(st, s.get_environment()) - now


func test_clocks_report_the_wall_clock() -> void:
	var fake := FakeClock.new(T0)
	check_eq(fake.real_now_unix(), T0, "a normal run: the wall clock is the session clock")
	fake.advance(H)
	fake.set_now(fake.now_unix() + 60)
	check_eq(fake.real_now_unix(), fake.now_unix(), "real time passing and clock changes move both")
	fake.time_travel(3 * DAY)
	check_eq(fake.now_unix() - fake.real_now_unix(), 3 * DAY, "time travel runs the session clock ahead")
	fake.advance(H)
	check_eq(fake.now_unix() - fake.real_now_unix(), 3 * DAY, "and both move on together after it")
	var sys := SystemClock.new()
	check(absi(sys.real_now_unix() - sys.now_unix()) <= 1, "the system clock is the wall clock")
	var dc := DebugClock.new(1.0)
	dc.advance(3.0 * DAY)
	dc.set_time_scale(3600.0)
	var wall: int = int(Time.get_unix_time_from_system())
	check(absi(dc.real_now_unix() - wall) <= 1, "a DebugClock's wall clock ignores jumps and the scale")
	check(dc.now_unix() - dc.real_now_unix() >= 3 * DAY - 1, "while its session clock is 3 days ahead")


func test_plan_counts_the_time_left_from_the_wall_clock() -> void:
	if not require(&"p4_contracts"):
		return
	var s: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(s)
	var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
	# The session clock is 10 days ahead of the wall clock (a scaled run). The state is at the session time.
	var now: int = T0 + 10 * DAY
	s.sim_time_unix = now
	var left: int = Forecast.warning_signs_after_s(s, counter)
	check(left > DAY, "the warning is %.1f h away" % (left / 3600.0))
	var scaled: int = Notifier.plan(s, counter, now, 0)
	check_eq(scaled, Notifier.after_quiet_hours(now + left, 0), "without a wall clock: the session clock")
	check_eq(Notifier.plan(s, counter, now, 0, now), scaled, "a wall clock equal to the session clock: the same")
	# Wall clock chosen so the real fire time is 23:00: quiet hours move it to 08:00 the next real morning.
	var real: int = T0 + 2 * DAY + 23 * H - left
	check_eq(Notifier.plan(s, counter, now, 0, real), T0 + 3 * DAY + 8 * H,
		"wall clock plus the time left, then quiet hours on the real time")
	var noon: int = T0 + 2 * DAY + 12 * H - left
	check_eq(Notifier.plan(s, counter, now, 0, noon), noon + left, "a real noon stays at noon")
	check(scaled - (noon + left) >= 7 * DAY, "days away from what the scaled clock would give")


func test_after_time_travel_the_notification_lands_on_the_wall_clock() -> void:
	if not require(&"p4_contracts"):
		return
	var clock := FakeClock.new(T0 + 9 * H)
	var notes := NotifierBackend.new()
	var s: GameSession = _session(fresh_dir("notify_real"), clock, notes)
	s.apply(AdoptStarterAction.new("Bramble", &"skip"))
	s.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
	check(s.set_notifications_enabled(true), "on")
	s.on_background()
	var normal: int = _pending_fire(notes)
	check_eq(normal, Notifier.after_quiet_hours(clock.real_now_unix() + _left_s(s, clock.now_unix()), 0),
		"a normal run: wall clock and session clock agree")
	# Away while time travels 2 days ahead (F3's jump or a time scale), back, then away again.
	clock.time_travel(2 * DAY)
	s.on_resume()
	check(notes.pending.is_empty(), "cancelled on return")
	s.on_background()
	var left: int = _left_s(s, clock.now_unix())
	check(left > 0 and left < 3 * DAY, "the warning is %.1f h away in sim time" % (left / 3600.0))
	var fire: int = _pending_fire(notes)
	check_eq(fire, Notifier.after_quiet_hours(clock.real_now_unix() + left, 0),
		"the wall clock plus the time left, never the scaled clock")
	check_ne(fire, Notifier.after_quiet_hours(clock.now_unix() + left, 0), "not the session clock's time")
	check(fire - clock.real_now_unix() <= left + 10 * H, "it fires within the time left (plus quiet hours)")
	# Far enough ahead that the starter shows warning signs: nothing to warn about (AC-20.6).
	clock.time_travel(3 * DAY)
	s.on_resume()
	check_eq(s.get_snapshot().state, &"unhealthy", "5 days unfed: warning signs")
	s.on_background()
	check(notes.pending.is_empty(), "unhealthy already: nothing scheduled")
	s.free()


func test_the_f3_time_scale_schedules_on_the_wall_clock() -> void:
	if not require(&"p4_contracts"):
		return
	# The real dev-overlay path: a DebugClock, F3's 600x and its +2 d jump (debug builds only).
	var notes := NotifierBackend.new()
	var dir: String = fresh_dir("notify_f3")
	var s: GameSession = _session(dir, DebugClock.new(1.0), notes)
	s.apply(AdoptStarterAction.new("Bramble", &"skip"))
	s.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
	check(s.set_notifications_enabled(true), "on")
	check(s.set_debug_time_scale(600.0), "600x (debug builds have a DebugClock)")
	s.debug_advance(2 * DAY)
	var wall_before: int = int(Time.get_unix_time_from_system())
	s.on_background()
	var wall_after: int = int(Time.get_unix_time_from_system())
	var st: StarterState = s.get_starter()
	var after_s: int = Forecast.warning_signs_after_s(st, s.get_environment())
	var off: int = s.local_utc_offset_s()
	var fire: int = _pending_fire(notes)
	# The session clock is at most one 60 s step past the state's time, plus 600x the few milliseconds the
	# background call took, so the time left is after_s minus at most about 660 s.
	var lo: int = Notifier.after_quiet_hours(wall_before + after_s - 660, off)
	var hi: int = Notifier.after_quiet_hours(wall_after + after_s + 1, off)
	check(fire >= lo and fire <= hi, "fires on the wall clock: %d in [%d, %d]" % [fire, lo, hi])
	check(fire < s.now_unix() + after_s - DAY, "more than a day before the scaled clock's answer")
	s.free()
