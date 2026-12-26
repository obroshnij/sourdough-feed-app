class_name StarterSnapshot
extends RefCounted
## What the HUD reads (data-models.md §8). The HUD shows the state as an icon plus a word, never color alone.

var name: String = ""
var state: StringName = &""
var rise_phase: StringName = &""
## &"cold", &"dry" or &"starved" when dormant, else &"". Copy picks STATUS_DORMANT_<CAUSE>_* from it. It is the
## copy's cause (StateDeriver.copy_cause(), D-119): a dormant crumb reads &"dry" even in the fridge.
var dormant_cause: StringName = &""
var since_feed_s: float = 0.0
## unhealthy or moldy.
var is_warning: bool = false
## False when moldy.
var can_feed: bool = true
var maturity_stage: StringName = &"young"
var location: StringName = &"counter"
## Phase 4. The jar holds no starter (after "Discard", until "Start again"). Then state, rise_phase and name
## are empty, can_feed is false, and the HUD shows the empty-jar screen (EMPTY_JAR_TITLE, EMPTY_JAR_BODY).
var empty_jar: bool = false
## Phase 4. The revealed trait (Traits.IDS), &"" before the reveal: picks the trait copy variants.
var trait_id: StringName = &""
## Phase 6 (D-086, D-090, D-091), the info line's readings. The HUD shows roundi() of the two floats.
## The set temperature of the place the jar is in (EnvironmentState.temperature_c): the fridge reads 4, the
## proofing box the player's setting. Raw, so a later °F setting converts from it. Set for an empty jar too.
var temperature_c: float = 22.0
## D-091: &"warming" or &"cooling" while the starter's own temperature (StarterState.temp_c) is more than
## SimConstants.TEMP_TREND_C away from the place's, by sign, else &"steady" (and for an empty jar). The line says
## "warming up" or "cooling down" next to temperature_c. A sim step can flip it back to steady (about 3.3 h
## after leaving the fridge), and tick() sends that with the next state_changed.
var temperature_trend: StringName = &"steady"
## The starter's own weight in grams, not counting the jar: what is in the jar now, Sim.jar_g() (Phase 8 wave 1,
## mechanics §17.4). An action sets it; between actions only a spill over the brim lowers it (StarterState.mass_g
## less Sim.overflow_g()). The info line's weight (D-086). 0 for an empty jar.
var mass_g: float = 0.0
## Whole days since adoption (born_unix), measured on the sim clock (sim_time_unix), so daylight saving or a
## time zone change never changes it. A clock set back more than 6 h re-anchors the sim clock and lowers it,
## as it does day_number (D-098). The same count as Memorial.days_together(). 0 for an empty jar. The line
## shows day_number instead; nothing reads this one yet (kept by the director's ruling).
var age_days: int = 0
## game-designer's "Day N" (D-090): the local calendar day in the player's care, 1 on the adoption day
## (LocalDay with the session's UTC offset, in step with the journal's dates), at least 1. 0 for an empty jar.
## Session pins it to 1 during the onboarding demo.
var day_number: int = 0

## The trend's threshold is SimConstants.TEMP_TREND_C (moved there by D-096, next to the reference model's).
const TRENDS: Array[StringName] = [&"warming", &"cooling", &"steady"]


## `utc_offset_s` is the device's local offset (Session.local_utc_offset_s()); only day_number reads it.
static func make(s: StarterState, d: DerivedState, env: EnvironmentState, utc_offset_s: int = 0) -> StarterSnapshot:
	var snap := StarterSnapshot.new()
	snap.name = s.name
	snap.location = env.location
	snap.temperature_c = env.temperature_c
	if s.empty:
		snap.empty_jar = true
		snap.state = &""
		snap.can_feed = false
		snap.maturity_stage = &""
		return snap
	snap.mass_g = Sim.jar_g(s)
	snap.temperature_trend = trend_of(s.temp_c, env.temperature_c)
	snap.age_days = age_days_of(s)
	snap.day_number = day_number_of(s, utc_offset_s)
	snap.state = d.state
	snap.rise_phase = d.rise_phase
	snap.dormant_cause = StateDeriver.copy_cause(s, d)
	snap.since_feed_s = s.since_feed_s
	snap.is_warning = d.state == &"unhealthy" or d.state == &"moldy"
	snap.can_feed = not s.moldy
	snap.maturity_stage = SimConstants.maturity_stage(s.maturity)
	snap.location = env.location
	return snap


## Whole days from born_unix to sim_time_unix, never negative: born_unix is the adoption second while
## sim_time_unix sits on the 60 s grid, so the first minute would otherwise floor to -1.
static func age_days_of(s: StarterState) -> int:
	@warning_ignore("integer_division")
	return maxi(s.sim_time_unix - s.born_unix, 0) / 86400


## The local calendar day of sim_time_unix, counted from born_unix's local day as day 1. Never below 1.
static func day_number_of(s: StarterState, utc_offset_s: int) -> int:
	return maxi(LocalDay.day_index(s.sim_time_unix, utc_offset_s) - LocalDay.day_index(s.born_unix, utc_offset_s)
		+ 1, 1)


## D-091, spec §21.2 (temp_trend in sim.py, V24): &"warming" when the starter is more than
## SimConstants.TEMP_TREND_C colder than its place, &"cooling" when it is more than that warmer, else &"steady".
## The place's temperature is clamped to T_ENV_MIN..T_ENV_MAX first, as Sim.step does, so the trend settles
## where the starter does.
static func trend_of(starter_temp_c: float, place_temp_c: float) -> StringName:
	var gap: float = clampf(place_temp_c, SimConstants.T_ENV_MIN, SimConstants.T_ENV_MAX) - starter_temp_c
	if gap > SimConstants.TEMP_TREND_C:
		return &"warming"
	if gap < -SimConstants.TEMP_TREND_C:
		return &"cooling"
	return &"steady"
