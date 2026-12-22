class_name Notifier
extends RefCounted
## The opt-in "warning signs" notification (D-025, D-057), behind a backend so the third-party iOS plugin
## stays swappable (D-007). The scheduling logic is pure (plan()) and tested with the stand-in backend.
## Phase 8 adds a second kind, the daily share nudge (SHARE_ID, plan_share(), mechanics §17.3), on the same model:
## at most one pending of each kind, planned at background, canceled at launch and on resume.
##
## Rules:
## - Opt-in: nothing is ever scheduled unless SettingsStore.notifications is on.
## - One notification, at most one pending (one id, replaced on every update).
## - When: the sim's forecast of when warning signs would appear if nothing changes
##   (Forecast.warning_signs_after_s: mold_risk reaches 0.5, the state turns unhealthy), stepping the starter
##   in its current place. None when that never happens within 14 days (the fridge), when the signs are
##   already there (the in-app warning_signs sheet covers it), or for a moldy starter or an empty jar.
## - Quiet hours (22:00 to 08:00 local, the event scheduler's): a time inside them moves to 08:00. Later, never
##   earlier: the warning-to-mold gap is at least 60 h (spec §10), so a few hours' wait is safe.
## - Session updates it when the app goes to the background, and cancels it at launch, on resume and on
##   opt-out. A feed, a move, a discard or a new start while one is pending re-plans it at once.
## - Real time only (D-068, QA's OD-40): the fire time is on the device's wall clock (Clock.real_now_unix()).
##   A debug time scale or jump runs the session clock ahead of it, so only the time left until the signs
##   carries over, in real seconds, never divided by the scale. Quiet hours apply to that real time.
## - The dev overlay's test (MAN-D6, D-068) sends the same title and body under TEST_ID, a few seconds out, so
##   the planned warning is never replaced by it. Debug builds only (Session.debug_send_test_notification()).

const WARNING_ID: String = "warning_signs"
## Phase 8 (D-128, P8-OD-1): the daily share nudge's id. Its native pool is 4300 to 4302
## (DeviceNotifierBackend.POOL_BASE).
const SHARE_ID: String = "share_nudge"
const TEST_ID: String = "warning_signs_test"
## Mechanics §17.3: a completed share less than this before the fire time skips that day.
const SHARE_RECENT_S: int = 20 * 3600
## Mechanics §17.3: the pause after SettingsStore.SHARE_UNANSWERED_MAX nudges with no share, from the last one.
const SHARE_PAUSE_S: int = 7 * 86400
## How far out the dev overlay's test notification fires.
const TEST_DELAY_S: int = 10
const QUIET_START_MIN: int = 22 * 60
const QUIET_END_MIN: int = 8 * 60

var backend: NotifierBackend = null
## The fire time of the pending notification, 0 when none is pending.
var scheduled_unix: int = 0
## The fire time of the pending share nudge (SHARE_ID), 0 when none is pending.
var share_scheduled_unix: int = 0


func _init(notifier_backend: NotifierBackend = null) -> void:
	backend = notifier_backend if notifier_backend != null else NotifierBackend.new()


## Pure: when the warning-signs notification should fire on the wall clock (Unix seconds), or 0 for none.
## `now_unix` is the session clock; the forecast starts from the state's own sim time, which Session keeps at
## grid(now). `real_now_unix` is the device's wall clock (Clock.real_now_unix()), 0 when it equals now_unix.
## With a debug time scale or jump the two differ, and the fire time is the wall clock plus the time left.
static func plan(state: StarterState, env: EnvironmentState, now_unix: int, utc_offset_s: int,
		real_now_unix: int = 0) -> int:
	if state == null or env == null or state.empty or state.moldy:
		return 0
	var after_s: int = Forecast.warning_signs_after_s(state, env)
	if after_s <= 0:
		return 0
	var fire: int = state.sim_time_unix + after_s
	if fire <= now_unix:
		return 0
	if real_now_unix > 0:
		fire = real_now_unix + (fire - now_unix)
	return after_quiet_hours(fire, utc_offset_s)


## Phase 8 (mechanics §17.3, BT-39, architecture §18.3): the share nudge's plan. Pure: reads no singletons, and the
## forward run (ForwardRun.run() at share_candidates()) is passed in, so tests use a fake one. All times are on the
## wall clock (`now_unix` is Clock.real_now_unix()), as the warning's fire time is.
##
## It fires at the player's time (prefs.time_min, clamped to 08:00 to 21:30, so never in quiet hours) on the first
## candidate day that passes every rule, or not at all. Nothing is planned (skip_reason, from share_gate()) for an
## empty jar, an unnamed starter (the first run), the setting off, the offer not seen, no permission, or the fridge.
## A candidate day is skipped when:
## - a completed share was less than SHARE_RECENT_S before the fire time (&"shared_recently");
## - the fire time is before the backoff pause ends (&"paused");
## - the warning alert fires the same local day (&"warning_day"): at most one game notification a day;
## - the card would be honest at the fire time by the forward run (&"honest"): unhealthy or moldy, or mold_risk at
##   SimConstants.MOLD_WATCH or more in any state (director's ruling, on top of D-128's skips);
## - the forward run has no sample there (&"no_forecast", never in the game).
## When every candidate is skipped, skip_reason is the last one's. The body (variant) is &"round_day" on Days 7, 30,
## 100 and 365 (ShareCardData.ROUND_DAYS), else &"at_peak" when the run says at_peak or near_peak, else &"plain".
static func plan_share(state: StarterState, env: EnvironmentState, forward: ForwardRun, prefs: ShareNudgePrefs,
		now_unix: int, utc_offset_s: int, warning_fire_unix: int,
		candidates: PackedInt64Array = PackedInt64Array()) -> ShareNudgePlan:
	var gate: StringName = share_gate(state, env, prefs)
	if gate != &"":
		return ShareNudgePlan.none(gate)
	var reason: StringName = &"no_candidate"
	# `candidates` replaces share_candidates() only for the debug fire time (DevFlags --share-nudge-in, P8-Q1).
	var at: PackedInt64Array = candidates if not candidates.is_empty() \
		else share_candidates(now_unix, utc_offset_s, prefs.time_min)
	for fire: int in at:
		if prefs.last_share_unix > 0 and fire - prefs.last_share_unix < SHARE_RECENT_S:
			reason = &"shared_recently"
			continue
		if fire < prefs.pause_until_unix:
			reason = &"paused"
			continue
		if warning_fire_unix > 0 and LocalDay.day_index(warning_fire_unix, utc_offset_s) \
				== LocalDay.day_index(fire, utc_offset_s):
			reason = &"warning_day"
			continue
		var i: int = forward.find(fire) if forward != null else -1
		if i < 0:
			reason = &"no_forecast"
			continue
		if forward.labels[i] == &"unhealthy" or forward.labels[i] == &"moldy" \
				or forward.mold_risks[i] >= SimConstants.MOLD_WATCH:
			reason = &"honest"
			continue
		var plan := ShareNudgePlan.new()
		plan.fire_unix = fire
		plan.day = forward.days[i]
		if ShareCardData.is_round_day(plan.day, false):
			plan.variant = &"round_day"
		elif forward.phases[i] == &"at_peak" or forward.phases[i] == &"near_peak":
			plan.variant = &"at_peak"
		else:
			plan.variant = &"plain"
		return plan
	return ShareNudgePlan.none(reason)


## The rules that rule out every day, cheapest first, so Session skips the forward run: &"" when none applies.
## Nothing changes while the app is closed, so the place now is the place at any fire time.
static func share_gate(state: StarterState, env: EnvironmentState, prefs: ShareNudgePrefs) -> StringName:
	if state == null or env == null or prefs == null or state.empty:
		return &"empty"
	if state.name.strip_edges().is_empty():
		return &"unnamed"
	if not prefs.enabled:
		return &"off"
	if not prefs.offer_seen:
		return &"offer_not_seen"
	if not prefs.permission_granted:
		return &"no_permission"
	if env.location == &"fridge":
		return &"fridge"
	return &""


## The candidate fire times, in order: the player's time on the next local days, after `now_unix` and within
## ForwardRun.HORIZON_S of it. Always two: today and tomorrow, or tomorrow and the day after once today's has passed.
static func share_candidates(now_unix: int, utc_offset_s: int, time_min: int) -> PackedInt64Array:
	var minute: int = clampi(time_min, SettingsStore.SHARE_TIME_MIN, SettingsStore.SHARE_TIME_MAX)
	var day_start: int = now_unix - posmod(now_unix + utc_offset_s, 86400)
	var out := PackedInt64Array()
	for k: int in 3:
		var fire: int = day_start + k * 86400 + minute * 60
		if fire > now_unix and fire - now_unix <= ForwardRun.HORIZON_S:
			out.append(fire)
	return out


## Moves a time inside quiet hours (22:00 to 08:00 local) to the 08:00 that ends them.
static func after_quiet_hours(unix: int, utc_offset_s: int) -> int:
	var minute: int = LocalDay.minute_of_day(unix, utc_offset_s)
	var into_day_s: int = posmod(unix + utc_offset_s, 86400)
	var day_start: int = unix - into_day_s
	if minute >= QUIET_START_MIN:
		return day_start + 86400 + QUIET_END_MIN * 60
	if minute < QUIET_END_MIN:
		return day_start + QUIET_END_MIN * 60
	return unix


## Replaces the pending notification with a fresh plan (or none). `enabled` is the opt-in setting; `name`
## fills {name} in the body. `real_now_unix` as in plan(). Returns the new fire time, 0 for none.
func update(state: StarterState, env: EnvironmentState, now_unix: int, utc_offset_s: int, enabled: bool,
		starter_name: String, real_now_unix: int = 0) -> int:
	var fire: int = plan(state, env, now_unix, utc_offset_s, real_now_unix) if enabled else 0
	if fire == 0:
		cancel()
		return 0
	if fire == scheduled_unix and backend.pending.has(WARNING_ID):
		return fire
	var args: Dictionary = {"name": starter_name}
	backend.schedule(WARNING_ID, fire, Keys.format(&"NOTIF_WARNING_TITLE", args),
		Keys.format(&"NOTIF_WARNING_BODY", args))
	scheduled_unix = fire
	return fire


## Cancels the pending notification, if any.
func cancel() -> void:
	if scheduled_unix != 0 or backend.pending.has(WARNING_ID):
		backend.cancel(WARNING_ID)
	scheduled_unix = 0


func is_pending() -> bool:
	return scheduled_unix != 0


## The dev overlay's test (MAN-D6): the warning's real title and body, `delay_s` after `real_now_unix` on the
## wall clock, under TEST_ID. No quiet hours. Returns the fire time.
func schedule_test(starter_name: String, real_now_unix: int, delay_s: int = TEST_DELAY_S) -> int:
	var fire: int = real_now_unix + maxi(1, delay_s)
	var args: Dictionary = {"name": starter_name}
	backend.schedule(TEST_ID, fire, Keys.format(&"NOTIF_WARNING_TITLE", args),
		Keys.format(&"NOTIF_WARNING_BODY", args))
	return fire


## Phase 8: replaces the pending share nudge with `plan` (none when plan.fire_unix is 0). The title names the
## starter and the fire time's Day; the body is the plan's variant (game-copy §15.1). Returns the fire time, 0 none.
func update_share(plan: ShareNudgePlan, starter_name: String) -> int:
	if plan == null or plan.fire_unix <= 0:
		cancel_share()
		return 0
	var args: Dictionary = {"name": starter_name, "day": plan.day}
	var body_key: StringName = &"NOTIF_SHARE_BODY_PLAIN"
	match plan.variant:
		&"round_day":
			body_key = &"NOTIF_SHARE_BODY_ROUND_DAY"
		&"at_peak":
			body_key = &"NOTIF_SHARE_BODY_AT_PEAK"
	backend.schedule(SHARE_ID, plan.fire_unix, Keys.format(&"NOTIF_SHARE_TITLE", args), Keys.format(body_key, args))
	share_scheduled_unix = plan.fire_unix
	return plan.fire_unix


## Cancels the pending share nudge, if any.
func cancel_share() -> void:
	if share_scheduled_unix != 0 or backend.pending.has(SHARE_ID):
		backend.cancel(SHARE_ID)
	share_scheduled_unix = 0


## Every notification this game ever scheduled, gone ("Erase all data", D-062).
func cancel_all() -> void:
	backend.cancel_all()
	scheduled_unix = 0
	share_scheduled_unix = 0
