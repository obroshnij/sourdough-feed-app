class_name Forecast
extends RefCounted
## Peak forecast (game-mechanics.md §6). Runs the same step function forward at jitter 0.95 and 1.05,
## up to 48 h (about 700 steps for a normal feed). Pure; no RNG.

const HORIZON_STEPS: int = 48 * 60
const JITTERS: Array[float] = [0.95, 1.05]
const NO_WINDOW_STATES: Array[StringName] = [&"dormant", &"unhealthy", &"moldy", &"hungry"]
## spec §14.1 `warm_and_quick`: the reference run is the same feed at 22 C.
const REFERENCE_TEMP_C: float = 22.0
## Spec §23.10 (D-129): at_peak needs rise over this (§12.1, StateDeriver.rise_phase()'s literal), and the early
## exit fires at or under it less EXIT_MARGIN, far above float rounding (Phi rose at most 2.2e-16 a step).
const AT_PEAK_RISE_MIN: float = 1.15
const EXIT_MARGIN: float = 1e-6
## mechanics §16.8: a difference under this many hours either way reads FEED_COMPARE_SAME.
const COMPARE_SAME_UNDER_H: float = 0.5


## warm_and_quick's reference (spec §14.1, T4): seconds from a feed to its first at_peak step if the jar sat
## at the counter (22 C) the whole time. `after_feed` is the post-feed state, copied with its own feed_jitter
## and temp_c set to 22. -1 when there is no at_peak within HORIZON_STEPS (or the state is moldy or empty).
## Spec §23.10 (D-129, wave 1): it returns -1 as soon as a bound proves no later step can be at_peak, with the
## identical value the full run gives (reference_at_peak_run()).
static func reference_at_peak_s(after_feed: StarterState) -> int:
	return reference_at_peak_run(after_feed, true).x


## Spec §23.10, sim.py's reference_at_peak_s(after_feed, early_exit): (seconds or -1, steps run). Before deriving
## each step, two upper bounds on every later rise (rise_bounds()); -1 when either is at or under AT_PEAK_RISE_MIN
## less EXIT_MARGIN. The proof needs exactly 22 C and no action, which this run has, so the value never changes; a
## crumb or a pinch now exits at step 0 instead of running 2,880 steps. early_exit false is the full run, for tests.
static func reference_at_peak_run(after_feed: StarterState, early_exit: bool) -> Vector2i:
	if after_feed.moldy or after_feed.empty:
		return Vector2i(-1, 0)
	var s: StarterState = after_feed.copy()
	s.temp_c = REFERENCE_TEMP_C
	var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
	# 64-bit floats throughout, as sim.py (a Vector2 would round them to 32 bits). The check is inlined from
	# rise_bounds() so the loop allocates nothing (PERF-03).
	var ck: PackedFloat64Array = early_exit_bounds(s)
	var c: float = ck[0]
	var k_bound: float = ck[1]
	var floor_rise: float = AT_PEAK_RISE_MIN - EXIT_MARGIN
	for i: int in HORIZON_STEPS:
		if early_exit and (s.rise + c * s.food <= floor_rise
				or maxf(s.rise, 1.0 + k_bound * (s.food / (SimConstants.KS_FOOD + s.food)) / SimConstants.LEAK)
				<= floor_rise):
			return Vector2i(-1, i)
		if StateDeriver.derive(s, counter).rise_phase == &"at_peak":
			return Vector2i(i * SimConstants.GRID_S, i)
		Sim.step(s, counter)
	return Vector2i(-1, HORIZON_STEPS)


## Spec §23.10, sim.py's early_exit_bounds(s): (C, K), constant between actions at REFERENCE_TEMP_C. G <= C x D
## (the gas gain against the food use) and G <= K x sf for every state the run reaches (yeast and lab at most
## SimConstants.CAP, vigor and mat_f at most 1). Pure arithmetic on the flour mix and culture_hydration.
static func early_exit_bounds(s: StarterState) -> PackedFloat64Array:
	var sp: float = 0.0
	var ab: float = 0.0
	var rt: float = 0.0
	for k: StringName in s.flour_mix:
		var w: float = s.flour_mix[k]
		var row: Array = SimConstants.FLOURS[k]
		var f_speed: float = row[0]
		var f_absorb: float = row[2]
		var f_retain: float = row[3]
		sp += w * f_speed
		ab += w * f_absorb
		rt += w * f_retain
	if sp <= 0.0 or ab <= 0.0:
		return PackedFloat64Array([INF, INF])  # no flour mix to bound (never after a feed): the full run decides
	var h: float = clampf(s.culture_hydration / ab, SimConstants.H_EFF_MIN, SimConstants.H_EFF_MAX)
	var dry_k: float = Sim.dry_ferm(Sim.dry_f_at(h))
	var liq_f: float = Sim.liq_f_at(h)
	var thin_f: float = Sim.thin_f_at(h)
	var hyd_ret: float = clampf(pow(100.0 / h, 0.5), 0.6, 1.35)
	var c: float = SimConstants.GAS_GAIN * rt * hyd_ret * liq_f * dry_k / (SimConstants.EAT * sp * thin_f)
	var k_bound: float = SimConstants.GAS_GAIN * rt * hyd_ret * liq_f * dry_k * dry_k * Sim.ferm(REFERENCE_TEMP_C) \
		* (SimConstants.CAP + SimConstants.LAB_GAS * SimConstants.CAP)
	return PackedFloat64Array([c, k_bound])


## Spec §23.10, sim.py's rise_bounds(s, c, k): (Phi, M), two upper bounds on every later rise of the reference run.
## Phi = rise + C x food never rises; M = max(rise, 1 + K x sf / LEAK) is never passed. reference_at_peak_run()
## inlines the same arithmetic.
static func rise_bounds(s: StarterState, c: float, k_bound: float) -> PackedFloat64Array:
	var phi: float = s.rise + c * s.food
	var m: float = maxf(s.rise, 1.0 + k_bound * (s.food / (SimConstants.KS_FOOD + s.food)) / SimConstants.LEAK)
	return PackedFloat64Array([phi, m])


## The "warning signs" forecast (D-057): seconds until mold_risk reaches the warning threshold (the state
## turns unhealthy, spec §12.2) if nothing changes, stepping a copy in `env` for at most `max_steps` (14 days,
## the catch-up cap). 0 when it already has; -1 when it never does in time, or the starter is moldy or empty.
## Only Sim.step runs (no derivation), so 14 days take about a third of a catch-up.
static func warning_signs_after_s(state: StarterState, env: EnvironmentState,
		max_steps: int = SimConstants.CATCH_UP_CAP_STEPS) -> int:
	if state.moldy or state.empty:
		return -1
	if state.mold_risk >= SimConstants.MOLD_WARN:
		return 0
	var s: StarterState = state.copy()
	for i: int in max_steps:
		Sim.step(s, env)
		if s.mold_risk >= SimConstants.MOLD_WARN:
			return (i + 1) * SimConstants.GRID_S
	return -1


## With `feed`, forecasts the state after that feed (feed_u is irrelevant: both jitters are simulated).
## Without, forecasts from `state` as it is. Times are seconds from that starting point.
static func peak_window(state: StarterState, env: EnvironmentState, feed: FeedAction = null) -> PeakForecast:
	var out := PeakForecast.new()
	var start: StarterState = state.copy()
	if feed != null:
		if not Sim.feed(start, feed.kept_g, feed.flour_g, feed.water_g, 0.5, feed.hooch_choice == &"stir_in"):
			return out
	if NO_WINDOW_STATES.has(StateDeriver.derive(start, env).state):
		return out
	var first: bool = true
	for jitter: float in JITTERS:
		var s: StarterState = start.copy()
		s.feed_jitter = jitter
		var at_peak_s: float = -1.0
		var peak_s: float = 0.0
		var peak: float = s.rise
		for i: int in HORIZON_STEPS:
			var d: DerivedState = StateDeriver.derive(s, env)
			var t: float = i * SimConstants.DT_S
			if d.rise_phase == &"at_peak" and at_peak_s < 0.0:
				at_peak_s = t
			if s.rise > peak:
				peak = s.rise
				peak_s = t
			if at_peak_s >= 0.0 and d.rise_phase == &"collapsing":
				break
			Sim.step(s, env)
		if at_peak_s < 0.0:
			return PeakForecast.new()
		if first:
			out.at_peak_start_min_s = at_peak_s
			out.at_peak_start_max_s = at_peak_s
			out.peak_min_s = peak_s
			out.peak_max_s = peak_s
			out.peak_rise_min = peak
			out.peak_rise_max = peak
			first = false
		else:
			out.at_peak_start_min_s = minf(out.at_peak_start_min_s, at_peak_s)
			out.at_peak_start_max_s = maxf(out.at_peak_start_max_s, at_peak_s)
			out.peak_min_s = minf(out.peak_min_s, peak_s)
			out.peak_max_s = maxf(out.peak_max_s, peak_s)
			out.peak_rise_min = minf(out.peak_rise_min, peak)
			out.peak_rise_max = maxf(out.peak_rise_max, peak)
	out.has_window = true
	out.mass_g = start.mass_g
	return out


## 6D (mechanics §16.8, E2): seconds from `feed` to its highest rise, fed from `before` with exactly `feed_u` (so
## the jitter is the draw's, not 0.95 and 1.05), stepping in `env` as peak_window() does. -1 when the feed is
## refused or there is no at_peak within HORIZON_STEPS.
static func peak_s_at(before: StarterState, env: EnvironmentState, feed: FeedAction, feed_u: float) -> float:
	var s: StarterState = before.copy()
	if not Sim.feed(s, feed.kept_g, feed.flour_g, feed.water_g, feed_u, feed.hooch_choice == &"stir_in"):
		return -1.0
	var at_peak_s: float = -1.0
	var peak_s: float = 0.0
	var peak: float = s.rise
	for i: int in HORIZON_STEPS:
		var d: DerivedState = StateDeriver.derive(s, env)
		var t: float = i * SimConstants.DT_S
		if d.rise_phase == &"at_peak" and at_peak_s < 0.0:
			at_peak_s = t
		if s.rise > peak:
			peak = s.rise
			peak_s = t
		if at_peak_s >= 0.0 and d.rise_phase == &"collapsing":
			break
		Sim.step(s, env)
	return peak_s if at_peak_s >= 0.0 else -1.0


## 6D (mechanics §16.8): the result card's timing comparison. This feed's peak against `plan`'s ("Do it for me",
## FeedRecipe.repeat() with its clamps), both from `before` in `env` with the same `feed_u`, so the difference is
## the recipe alone. {"key": FEED_COMPARE_SAME, _LATER or _SOONER, "hours": whole hours, 0 for SAME}. The key is
## &"" when either has no peak. Whether to compare at all (the change rule, the fridge, a crumb, a first feed) is
## the caller's.
static func compare(before: StarterState, env: EnvironmentState, feed: FeedAction, plan: FeedAction,
		feed_u: float) -> Dictionary:
	var out: Dictionary = {"key": &"", "hours": 0}
	if feed == null or plan == null:
		return out
	var a: float = peak_s_at(before, env, feed, feed_u)
	var b: float = peak_s_at(before, env, plan, feed_u)
	if a < 0.0 or b < 0.0:
		return out
	var delta_h: float = (a - b) / 3600.0
	if absf(delta_h) < COMPARE_SAME_UNDER_H:
		out["key"] = &"FEED_COMPARE_SAME"
		return out
	out["key"] = &"FEED_COMPARE_LATER" if delta_h > 0.0 else &"FEED_COMPARE_SOONER"
	out["hours"] = maxi(1, roundi(absf(delta_h)))
	return out
