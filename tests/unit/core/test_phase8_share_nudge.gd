extends CoreCase
## Phase 8 wave 1: the daily share nudge (mechanics §17.3, BT-39; architecture §18.3). Notifier.plan_share() as table
## tests over a fake forward run, the forward run itself, and Session's side: planned at background, canceled at
## launch and on resume, the 3-then-7-days backoff, a completed share's reset, and an erase. Owner: T1.

const H: int = 3600
const D: int = 86400
## 10:00 local (offset 0): T0 is a UTC midnight. The candidates are today 18:00 and tomorrow 18:00.
const NOW: int = T0 + 10 * H
const TODAY: int = T0 + 18 * H
const TOMORROW: int = T0 + 42 * H


static func _prefs() -> ShareNudgePrefs:
	var p := ShareNudgePrefs.new()
	p.enabled = true
	p.offer_seen = true
	p.permission_granted = true
	p.time_min = SettingsStore.SHARE_TIME_DEFAULT
	return p


static func _named() -> StarterState:
	var s: StarterState = SimFixtures.mature()
	s.name = "Bubbles"
	return s


static func _counter() -> EnvironmentState:
	return EnvironmentState.at_location(&"counter")


## A fake run with a healthy, rising sample at each of `at`, on Day `day`.
static func _fwd(at: Array[int], day: int = 12) -> ForwardRun:
	var f := ForwardRun.new()
	for t: int in at:
		f.add(t, &"active", &"rising", 0.0, day)
	return f


static func _plan(fwd: ForwardRun, prefs: ShareNudgePrefs = null, now: int = NOW, offset: int = 0,
		warning: int = 0, state: StarterState = null, env: EnvironmentState = null) -> ShareNudgePlan:
	return Notifier.plan_share(state if state != null else _named(), env if env != null else _counter(), fwd,
		prefs if prefs != null else _prefs(), now, offset, warning)


# ------------------------------------------------------------------ when
func test_it_fires_at_the_players_time_on_the_first_good_day() -> void:
	var p: ShareNudgePlan = _plan(_fwd([TODAY, TOMORROW]))
	check_eq([p.fire_unix, p.variant, p.day, p.skip_reason], [TODAY, &"plain", 12, &""], "today at 18:00")
	check_eq(Notifier.share_candidates(NOW, 0, 1080), PackedInt64Array([TODAY, TOMORROW]), "two days within 48 h")
	check_eq(Notifier.share_candidates(T0 + 18 * H + 60, 0, 1110),
		PackedInt64Array([T0 + 18 * H + 1800, T0 + 42 * H + 1800]), "18:30 in 29 min: today and tomorrow")
	check_eq(Notifier.share_candidates(TODAY, 0, 1080), PackedInt64Array([TOMORROW, T0 + 66 * H]),
		"exactly at 18:00: not now; the day after is exactly 48 h out")
	check_eq(Notifier.share_candidates(T0 + 19 * H, 0, 1080), PackedInt64Array([TOMORROW, T0 + 66 * H]),
		"today's time has passed: tomorrow and the day after")


func test_the_time_stays_in_08_00_to_21_30_and_never_in_quiet_hours() -> void:
	check_eq(Notifier.share_candidates(NOW, 0, 300)[0], T0 + 32 * H, "05:00 reads as 08:00 (tomorrow, 08:00 passed)")
	check_eq(Notifier.share_candidates(NOW, 0, 1400)[0], T0 + 21 * H + 1800, "23:20 reads as 21:30")
	var bad: PackedStringArray = []
	for offset: int in [0, -5 * H, 2 * H, 9 * H + 1800]:
		for minute: int in range(SettingsStore.SHARE_TIME_MIN, SettingsStore.SHARE_TIME_MAX + 1,
				SettingsStore.SHARE_TIME_STEP):
			for now_h: int in [0, 7, 13, 21, 23]:
				var now: int = T0 + now_h * H
				for fire: int in Notifier.share_candidates(now, offset, minute):
					if LocalDay.minute_of_day(fire, offset) != minute or Notifier.after_quiet_hours(fire, offset) != fire \
							or fire <= now or fire - now > ForwardRun.HORIZON_S:
						bad.append("offset %d, %d min, now %d h: %d" % [offset, minute, now_h, fire])
	check(bad.is_empty(), "every candidate is at the player's time, out of quiet hours, within 48 h: %s" % [bad])


# ------------------------------------------------------------------ the rules that rule out every day
func test_the_gates() -> void:
	var f: ForwardRun = _fwd([TODAY, TOMORROW])
	var empty: StarterState = _named()
	empty.empty = true
	var unnamed: StarterState = SimFixtures.mature()
	unnamed.name = "  "
	check_eq(_plan(f, null, NOW, 0, 0, empty).skip_reason, &"empty", "an empty jar")
	check_eq(_plan(f, null, NOW, 0, 0, unnamed).skip_reason, &"unnamed", "the first run: no name yet")
	var cases: Dictionary[StringName, ShareNudgePrefs] = {}
	for reason: StringName in [&"off", &"offer_not_seen", &"no_permission"]:
		cases[reason] = _prefs()
	cases[&"off"].enabled = false
	cases[&"offer_not_seen"].offer_seen = false
	cases[&"no_permission"].permission_granted = false
	for reason: StringName in cases:
		var p: ShareNudgePlan = _plan(f, cases[reason])
		check_eq([p.fire_unix, p.skip_reason], [0, reason], "nothing planned: %s" % reason)
	check_eq(_plan(f, null, NOW, 0, 0, null, EnvironmentState.at_location(&"fridge")).skip_reason, &"fridge",
		"the fridge")
	check_eq(Notifier.share_gate(_named(), _counter(), _prefs()), &"", "no gate for a named starter on the counter")


# ------------------------------------------------------------------ the rules that skip a day
func test_a_share_within_20_h_skips_that_day() -> void:
	var f: ForwardRun = _fwd([TODAY, TOMORROW])
	var p := _prefs()
	p.last_share_unix = TODAY - 20 * H + 1
	check_eq(_plan(f, p).fire_unix, TOMORROW, "19 h 59 min 59 s before: tomorrow")
	p.last_share_unix = TODAY - 20 * H
	check_eq(_plan(f, p).fire_unix, TODAY, "exactly 20 h before: today")
	p.last_share_unix = NOW - 60
	check_eq(_plan(f, p).fire_unix, TOMORROW, "shared this morning: tomorrow")
	p.last_share_unix = TOMORROW - H
	check_eq([_plan(f, p).fire_unix, _plan(f, p).skip_reason], [0, &"shared_recently"],
		"every day within 20 h of a share: none")


func test_honest_days_are_skipped() -> void:
	for row: Array in [[&"unhealthy", 0.0, &"honest"], [&"moldy", 0.0, &"honest"], [&"active", 0.3, &"honest"],
			[&"sluggish", SimConstants.MOLD_WATCH, &"honest"], [&"active", 0.29, &""]]:
		var f := ForwardRun.new()
		f.add(TODAY, row[0], &"rising", row[1], 12)
		f.add(TOMORROW, &"active", &"rising", 0.0, 13)
		var p: ShareNudgePlan = _plan(f)
		var want: int = TOMORROW if row[2] == &"honest" else TODAY
		check_eq(p.fire_unix, want, "%s with mold_risk %s today" % [row[0], row[1]])
	var all := ForwardRun.new()
	all.add(TODAY, &"unhealthy", &"flat", 0.6, 12)
	all.add(TOMORROW, &"unhealthy", &"flat", 0.7, 13)
	check_eq([_plan(all).fire_unix, _plan(all).skip_reason], [0, &"honest"], "warning signs both days: none")
	check_eq(_plan(_fwd([TOMORROW])).fire_unix, TOMORROW, "no sample today: tomorrow")
	check_eq(_plan(ForwardRun.new()).skip_reason, &"no_forecast", "no samples: none")


func test_the_warning_alert_wins_its_local_day() -> void:
	var f: ForwardRun = _fwd([TODAY, TOMORROW])
	check_eq(_plan(f, null, NOW, 0, T0 + 9 * H).fire_unix, TOMORROW, "a warning at 09:00 today")
	check_eq(_plan(f, null, NOW, 0, T0 + 23 * H + 3599).fire_unix, TOMORROW, "a warning at 23:59 today")
	check_eq(_plan(f, null, NOW, 0, T0 + 24 * H).fire_unix, TODAY, "a warning at 00:00 tomorrow")
	check_eq(_plan(f, null, NOW, 0, TOMORROW).fire_unix, TODAY, "a warning tomorrow")
	# Local days: offset -5 h. Now is 10:00 local (15:00 UTC); 18:00 local is 23:00 UTC.
	var off: int = -5 * H
	var now: int = T0 + 15 * H
	var at: PackedInt64Array = Notifier.share_candidates(now, off, 1080)
	check_eq(at, PackedInt64Array([T0 + 23 * H, T0 + 47 * H]), "18:00 local in UTC")
	var lf: ForwardRun = _fwd([at[0], at[1]])
	check_eq(_plan(lf, null, now, off, T0 + 28 * H).fire_unix, at[1], "23:00 local, the next UTC day: skipped")
	check_eq(_plan(lf, null, now, off, T0 + 29 * H).fire_unix, at[0], "00:00 local the next day: today fires")


func test_the_pause_skips_days_until_it_ends() -> void:
	var f: ForwardRun = _fwd([TODAY, TOMORROW])
	var p := _prefs()
	p.pause_until_unix = TODAY + 1
	check_eq(_plan(f, p).fire_unix, TOMORROW, "paused past today's time")
	p.pause_until_unix = TODAY
	check_eq(_plan(f, p).fire_unix, TODAY, "the pause ends at the fire time")
	p.pause_until_unix = TOMORROW + D
	check_eq(_plan(f, p).skip_reason, &"paused", "paused through the horizon")


# ------------------------------------------------------------------ the body
func test_round_day_then_at_peak_then_plain() -> void:
	for row: Array in [[7, &"at_peak", &"round_day"], [30, &"rising", &"round_day"], [100, &"flat", &"round_day"],
			[365, &"near_peak", &"round_day"], [8, &"at_peak", &"at_peak"], [8, &"near_peak", &"at_peak"],
			[31, &"rising", &"plain"], [6, &"falling", &"plain"]]:
		var f := ForwardRun.new()
		f.add(TODAY, &"active", row[1], 0.0, row[0])
		check_eq(_plan(f).variant, row[2], "Day %d, %s" % [row[0], row[1]])
	var b := NotifierBackend.new()
	var n := Notifier.new(b)
	var f7 := ForwardRun.new()
	f7.add(TODAY, &"active", &"at_peak", 0.0, 7)
	check_eq(n.update_share(_plan(f7), "Bubbles"), TODAY, "scheduled")
	var item: Dictionary = b.pending.get(Notifier.SHARE_ID, {})
	check_eq(item.get("title", ""), Keys.format(&"NOTIF_SHARE_TITLE", {"name": "Bubbles", "day": 7}), "the title")
	check_eq(item.get("body", ""), Keys.format(&"NOTIF_SHARE_BODY_ROUND_DAY", {"day": 7}), "the round-day body")
	check_eq(n.update_share(ShareNudgePlan.none(&"off"), "Bubbles"), 0, "none cancels")
	check(not b.pending.has(Notifier.SHARE_ID), "nothing pending")


# ------------------------------------------------------------------ the forward run
func test_the_forward_run_samples_the_sim_at_wall_clock_times() -> void:
	var s: StarterState = _named()
	s.sim_time_unix = NOW
	var env: EnvironmentState = _counter()
	var f: ForwardRun = ForwardRun.run(s, env, PackedInt64Array([TOMORROW, TODAY, NOW, NOW + 49 * H]), NOW, 0)
	check_eq(f.times, PackedInt64Array([TODAY, TOMORROW]), "now and past 48 h are never sampled; sorted")
	var c: StarterState = s.copy()
	for i: int in roundi(float(TODAY - NOW) / SimConstants.GRID_S):
		Sim.step(c, env)
	var d: DerivedState = StateDeriver.derive(c, env)
	check_eq([f.labels[0], f.phases[0]], [d.state, d.rise_phase], "the state 8 h on, stepped as the sim does")
	check_close(f.mold_risks[0], c.mold_risk, 0.0, 0.0, "the same mold_risk")
	check_eq(f.days[0], StarterSnapshot.day_number_of(c, 0), "the Day")
	check_eq(s.sim_time_unix, NOW, "the state itself is untouched")
	# A debug clock 3 h ahead of the wall clock: only the time left carries over.
	var ahead: ForwardRun = ForwardRun.run(s, env, PackedInt64Array([NOW - 3 * H + 8 * H]), NOW - 3 * H, 0)
	check_eq([ahead.labels[0], ahead.phases[0]], [d.state, d.rise_phase], "8 h of sim for 8 h of wall clock")
	var empty: StarterState = s.copy()
	empty.empty = true
	check_eq(ForwardRun.run(empty, env, PackedInt64Array([TODAY]), NOW, 0).times.size(), 0, "an empty jar: none")


# ------------------------------------------------------------------ Session
func _session(case_name: String, clock: FakeClock, b: NotifierBackend) -> GameSession:
	var dir: String = fresh_dir(case_name)
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"), b)
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	return s


static func _granted() -> NotifierBackend:
	var b := NotifierBackend.new()
	b.supported = true
	b.request_permission()
	return b


func _close(s: GameSession) -> void:
	if s.is_inside_tree():
		s.get_parent().remove_child(s)
	s.free()


func test_session_plans_at_background_and_cancels_on_resume() -> void:
	var clock := FakeClock.new(NOW)
	var b: NotifierBackend = _granted()
	var s: GameSession = _session("share_bg", clock, b)
	s.on_background()
	check_eq(s.share_nudge_plan().skip_reason, &"offer_not_seen", "nothing before the offer card")
	check(not b.pending.has(Notifier.SHARE_ID), "nothing pending")
	s.on_resume()
	s.get_settings().share_offer_seen = true
	s.on_background()
	var plan: ShareNudgePlan = s.share_nudge_plan()
	check_eq(plan.fire_unix, TODAY, "today at 18:00")
	var item: Dictionary = b.pending.get(Notifier.SHARE_ID, {})
	check_eq(int(item.get("fire_unix", 0)), TODAY, "pending under share_nudge")
	check_eq(s.get_settings().share_planned_unix, TODAY, "share_planned_unix")
	var reread := SettingsStore.new(s.get_settings().path)
	reread.load_settings()
	check_eq(reread.share_planned_unix, TODAY, "saved")
	clock.advance(H)
	s.on_resume()
	check(not b.pending.has(Notifier.SHARE_ID), "canceled on resume")
	check_eq([s.get_settings().share_planned_unix, s.get_settings().share_unanswered], [0, 0],
		"back before its time: not delivered")
	_close(s)


func test_three_delivered_with_no_share_pause_7_days_and_a_share_resets() -> void:
	var clock := FakeClock.new(NOW)
	var b: NotifierBackend = _granted()
	var s: GameSession = _session("share_backoff", clock, b)
	var st: SettingsStore = s.get_settings()
	st.share_offer_seen = true
	s.on_background()
	check_eq(st.share_planned_unix, TODAY, "planned")
	clock.set_now(TODAY + 60)
	s.on_resume()
	check_eq([st.share_unanswered, st.share_planned_unix, st.share_pause_until_unix], [1, 0, 0], "1 delivered")
	for k: int in 2:
		var fire: int = clock.real_now_unix() - 30
		st.share_planned_unix = fire
		clock.advance(60)
		s.on_resume()
		if k == 0:
			check_eq(st.share_unanswered, 2, "2 delivered")
		else:
			check_eq([st.share_unanswered, st.share_pause_until_unix], [0, fire + Notifier.SHARE_PAUSE_S],
				"the third pauses 7 days from its time, and the count starts again")
	s.on_background()
	check_eq(s.share_nudge_plan().skip_reason, &"paused", "nothing during the pause")
	check(not b.pending.has(Notifier.SHARE_ID), "nothing pending")
	s.on_resume()
	st.share_unanswered = 2
	s._on_native_share_finished(true)
	check_eq([st.share_unanswered, st.share_pause_until_unix], [0, 0], "a completed share resets both")
	_close(s)


func test_an_erase_cancels_the_nudge() -> void:
	var clock := FakeClock.new(NOW)
	var b: NotifierBackend = _granted()
	var s: GameSession = _session("share_erase", clock, b)
	s.get_settings().share_offer_seen = true
	s.on_background()
	check(b.pending.has(Notifier.SHARE_ID), "pending")
	s.on_resume()
	s.get_settings().share_planned_unix = TODAY
	check_eq(s.erase_all_data(), OK, "erase")
	check(not b.pending.has(Notifier.SHARE_ID), "nothing pending")
	check_eq([s.get_settings().share_planned_unix, s.get_settings().share_offer_seen], [0, false], "settings reset")
	check_eq(s.share_nudge_plan().fire_unix, 0, "no plan")
	_close(s)
