class_name Sim
extends RefCounted
## The starter model, spec v1.3 (docs/starter-simulation-spec.md), free feeding's §22 included.
## A line-by-line port of tools/sim-reference/sim.py. It repeats the same float operations in the same order
## (integer powers as plain multiplication, fractional powers with pow, the lag with exp, the maturity weight
## as log(x) / log(3)), so qa-engineer's DIFF-01 can match the reference traces at 1e-9.
## Pure: no engine state. Time arrives as arguments; the only randomness is the RNG passed to apply_feed.

static var _ferm_ref: float = ctmi(24.0, -2.0, 34.0, 45.0)


## The 60 s grid point at or before t (architecture.md §5.1).
static func grid(t: int) -> int:
	return t - posmod(t, SimConstants.GRID_S)


# ------------------------------------------------------------------ temperature (spec §3)
static func ctmi(t: float, tmin: float, topt: float, tmax: float) -> float:
	if t <= tmin or t >= tmax:
		return 0.0
	var dmin: float = t - tmin
	var num: float = (t - tmax) * dmin * dmin
	var den: float = (topt - tmin) * ((topt - tmin) * (t - topt) - (topt - tmax) * (topt + tmin - 2.0 * t))
	return maxf(0.0, num / den)


static func ferm(t: float) -> float:
	return ctmi(t, -2.0, 34.0, 45.0) / _ferm_ref


static func dec(t: float) -> float:
	var m: float = pow(2.2, (t - 24.0) / 10.0)
	if t > 34.0:
		m *= maxf(0.0, (45.0 - t) / 11.0)
	return m


static func mold_t(t: float) -> float:
	if t > 3.0:
		return clampf(0.05 + 0.05 * (t - 3.0), 0.0, 1.6)
	return maxf(0.0, 0.05 * t / 3.0)


# ------------------------------------------------------------------ rates (spec §5, §7, §10, §11)
static func rates(s: StarterState, env: EnvironmentState) -> SimRates:
	var r := SimRates.new()
	var t: float = s.temp_c
	var sp: float = 0.0
	var ac: float = 0.0
	var ab: float = 0.0
	var rt: float = 0.0
	for k: StringName in s.flour_mix:
		var w: float = s.flour_mix[k]
		var row: Array = SimConstants.FLOURS[k]
		var f_speed: float = row[0]
		var f_acid: float = row[1]
		var f_absorb: float = row[2]
		var f_retain: float = row[3]
		sp += w * f_speed
		ac += w * f_acid
		ab += w * f_absorb
		rt += w * f_retain
	var h_eff: float = clampf(s.culture_hydration / ab, SimConstants.H_EFF_MIN, SimConstants.H_EFF_MAX)
	# §22.4, §22.5: each factor is exactly 1.0 from an effective 40 to 200%, the usual jar, so the step computes
	# them only outside that band. Scalars, not an array: no allocation per step (PERF-03).
	var dry_f: float = 1.0
	var dry_k: float = 1.0
	var liq_f: float = 1.0
	var thin_f: float = 1.0
	if h_eff < SimConstants.DRY_FULL:
		dry_f = dry_f_at(h_eff)
		dry_k = dry_ferm(dry_f)
	elif h_eff > SimConstants.WET_FROM:
		liq_f = liq_f_at(h_eff)
		thin_f = thin_f_at(h_eff)
	var hyd_speed: float = clampf(pow(h_eff / 100.0, 0.6), 0.6, 1.2)
	var hyd_ret: float = clampf(pow(100.0 / h_eff, 0.5), 0.6, 1.35)
	var hyd_acid: float = clampf(pow(100.0 / h_eff, 0.3), 0.85, 1.2)
	var hyd_hooch: float = clampf((h_eff - 55.0) / 45.0, 0.0, 1.6)
	var mat_f: float = 0.7 + 0.3 * minf(1.0, s.maturity / 0.5)
	var f: float = ferm(t)
	var d: float = dec(t)
	var phy: float = ctmi(t, SimConstants.Y_TMIN, SimConstants.Y_TOPT, SimConstants.Y_TMAX)
	var phl: float = ctmi(t, SimConstants.L_TMIN, SimConstants.L_TOPT, SimConstants.L_TMAX)
	var sf: float = s.food / (SimConstants.KS_FOOD + s.food)
	var hunger: float = maxf(0.0, 1.0 - sf * (1.0 + SimConstants.KS_FOOD))
	var starving: bool = s.food < SimConstants.HUNGRY_FOOD
	var k: float = s.vigor * sp * hyd_speed * s.feed_jitter * mat_f * dry_k
	var al: float = s.acid / SimConstants.L_ACID_STOP
	var ay: float = s.acid / SimConstants.Y_ACID_STOP
	var inh_l: float = maxf(0.0, 1.0 - al * al * al * al)
	var inh_y: float = maxf(0.0, 1.0 - ay * ay * ay)
	var g_y: float = SimConstants.MU_Y * phy * k * sf * inh_y * (1.0 - s.yeast / SimConstants.CAP)
	var g_l: float = SimConstants.MU_L * phl * k * sf * inh_l * (1.0 - s.lab / SimConstants.CAP)
	var act: float = (s.yeast + 0.6 * s.lab) * f * sf * minf(1.0, 0.5 + 0.5 * s.vigor) * dry_k * thin_f
	var gas: float = (s.yeast + SimConstants.LAB_GAS * s.lab) * f * sf * s.vigor * mat_f * dry_k
	r.gas = gas
	r.starving = starving
	r.dry_f = dry_f
	r.yeast = g_y * s.yeast - SimConstants.DEATH_Y * d * s.yeast * hunger
	r.lab = g_l * s.lab - SimConstants.DEATH_L * d * s.lab * hunger
	r.food = -SimConstants.EAT * act * sp
	r.rise = SimConstants.GAS_GAIN * gas * rt * hyd_ret * liq_f * dry_k \
		- SimConstants.LEAK * (s.rise - 1.0) * (1.0 + SimConstants.LEAK_ACID * s.acid)
	r.acid = (SimConstants.ACID_RATE * s.lab * f * sf + SimConstants.ACID_STARVE * s.lab * f * hunger) \
		* ac * hyd_acid * (1.0 - s.acid) * dry_k
	# §22.4: too dry to reach its food, the culture starves with food left, in proportion to (1 - dry_f).
	if starving:
		r.starved_h = d
	elif dry_f < 1.0:
		r.starved_h = d * (1.0 - dry_f)
	else:
		r.starved_h = 0.0
	if s.starved_h > SimConstants.HOOCH_DELAY_H:
		r.hooch = SimConstants.HOOCH_RATE * f * hyd_hooch * hunger
	else:
		r.hooch = 0.0
	if starving and s.starved_h > SimConstants.VIGOR_GRACE_H:
		r.vigor = -SimConstants.VIGOR_LOSS * d
	elif not starving:
		r.vigor = SimConstants.VIGOR_GAIN * (1.0 - s.vigor) * sf * minf(1.0, phy + phl) * dry_k
		if dry_f < 1.0 and s.starved_h > SimConstants.VIGOR_GRACE_H:
			r.vigor -= SimConstants.VIGOR_LOSS * d * (1.0 - dry_f)
	else:
		r.vigor = 0.0
	var cover_dry: float = SimConstants.COVER_DRY[env.cover]
	var container_dry: float = SimConstants.CONTAINER_DRY[env.container]
	r.dryness = (SimConstants.DRY_RATE * cover_dry * container_dry
		* (1.0 - env.humidity_pct / 100.0) * (1.0 - s.dryness) * minf(1.5, d))
	if starving and s.starved_h > SimConstants.MOLD_ONSET_H:
		var mult: float = minf(SimConstants.MOLD_MULT_CAP, mold_t(t) * (1.0 + 0.4 * s.dryness))
		r.mold_risk = SimConstants.MOLD_RATE * mult * (1.0 - SimConstants.MOLD_SLOW * s.mold_risk)
	elif not starving:
		if dry_f < 1.0:
			var grow: float = 0.0
			if s.starved_h > SimConstants.MOLD_ONSET_H:
				var m: float = minf(SimConstants.MOLD_MULT_CAP, mold_t(t) * (1.0 + 0.4 * s.dryness))
				grow = SimConstants.MOLD_RATE * m * (1.0 - SimConstants.MOLD_SLOW * s.mold_risk) * (1.0 - dry_f)
			r.mold_risk = grow - SimConstants.MOLD_DECAY * sf * dry_k
		else:
			r.mold_risk = -SimConstants.MOLD_DECAY * sf
	else:
		r.mold_risk = 0.0
	return r


# ------------------------------------------------------------------ step (spec §7 per-step procedure)
## Advances `s` by one grid step, in place. Also advances `sim_time_unix` by dt_s.
## `pre`: rates already computed for exactly this `s` and `env`, unchanged since (DerivedState.rates from
## StateDeriver.derive()), so a loop that derives every step computes the rates once per step (PERF-03). Any
## other caller passes null and the step computes them.
static func step(s: StarterState, env: EnvironmentState, dt_s: float = SimConstants.DT_S,
		pre: SimRates = null) -> void:
	var dt_h: float = dt_s / 3600.0
	var t_env: float = clampf(env.temperature_c, SimConstants.T_ENV_MIN, SimConstants.T_ENV_MAX)  # 1
	s.sim_time_unix += int(dt_s)
	if s.moldy:
		s.since_feed_s = s.since_feed_s + dt_s
		return
	var r: SimRates = pre if pre != null else rates(s, env)  # 2
	var old_temp: float = s.temp_c
	s.food = clampf(s.food + r.food * dt_h, 0.0, 1.0)  # 3, 4
	s.yeast = clampf(s.yeast + r.yeast * dt_h, SimConstants.POP_FLOOR, SimConstants.CAP)
	s.lab = clampf(s.lab + r.lab * dt_h, SimConstants.POP_FLOOR, SimConstants.CAP)
	s.acid = clampf(s.acid + r.acid * dt_h, 0.0, 1.0)
	var old_peak_rise: float = s.peak_rise
	s.rise = clampf(s.rise + r.rise * dt_h, SimConstants.RISE_MIN, SimConstants.RISE_MAX)
	s.hooch = clampf(s.hooch + r.hooch * dt_h, 0.0, 1.0)
	s.dryness = clampf(s.dryness + r.dryness * dt_h, 0.0, 1.0)
	s.vigor = clampf(s.vigor + r.vigor * dt_h, SimConstants.VIGOR_FLOOR, 1.0)
	s.starved_h = clampf(s.starved_h + r.starved_h * dt_h, 0.0, SimConstants.STARVED_H_MAX)
	s.mold_risk = clampf(s.mold_risk + r.mold_risk * dt_h, 0.0, 1.0)
	if s.mold_risk >= 1.0:  # 5
		s.moldy = true
	s.peak_rise = maxf(old_peak_rise, s.rise)  # 6
	s.peak_rate = maxf(s.peak_rate, r.rise)
	s.temp_c = old_temp + (t_env - old_temp) * (1.0 - exp(-dt_h / SimConstants.TAU_H))  # 7
	s.since_feed_s = s.since_feed_s + dt_s  # 8


# ------------------------------------------------------------------ feeding (spec §6, §22)
## Spec §22.3, sim.py's feed_strength(): q in [0, 1], the fresh flour's share of all flour after the action over
## FRESH_FULL. 1 from about 1:0.33 (flour over kept, 100% starter) up; 0 with no flour.
static func feed_strength(s: StarterState, kept_g: float, flour_g: float) -> float:
	var kept_flour: float = _kept(s, kept_g) * 100.0 / (100.0 + s.culture_hydration)
	return clampf((flour_g / (kept_flour + flour_g)) / SimConstants.FRESH_FULL, 0.0, 1.0)


## Feeds `s` in place: any action that changed the jar (keep, flours, water, stir; spec §6, §22). `flours` maps
## flour id (StringName or String) to grams and may be empty. `feed_u` is used only when flour > 0. Feed strength
## q scales the resets only food can earn (§22.3); every action stirs, so the rise, hooch and dry skin reset
## (§22.2). Returns false and changes nothing when the starter is moldy (a refused feed).
static func feed(s: StarterState, kept_g: float, flours: Dictionary, water_g: float, feed_u: float,
		stir_in: bool) -> bool:
	if s.moldy:
		return false
	var flour_g: float = 0.0
	for k: Variant in flours:
		var g: float = flours[k]
		flour_g += g
	var q: float = feed_strength(s, kept_g, flour_g)
	var kept: float = _kept(s, kept_g)
	var total: float = kept + flour_g + water_g
	var p: float = kept / total
	if s.peak_rise >= 1.5 and s.vigor >= SimConstants.RECOVER_VIGOR:
		var w: float = q * minf(SimConstants.MAT_W_CAP, log(total / kept) / log(3.0))
		s.maturity = minf(1.0, s.maturity + SimConstants.MAT_STEP * w * (1.0 - s.maturity))
	var kept_flour: float = kept * 100.0 / (100.0 + s.culture_hydration)
	var kept_water: float = kept - kept_flour
	if stir_in:
		kept_water += 5.0 * s.hooch * kept_flour / 100.0
	var new_flour: float = kept_flour + flour_g
	s.food = (kept_flour * s.food + flour_g) / new_flour
	var mix: Dictionary[StringName, float] = {}
	for k: StringName in s.flour_mix:
		mix[k] = s.flour_mix[k] * kept_flour
	for k: Variant in flours:
		var id: StringName = StringName("%s" % [k])
		var g: float = flours[k]
		mix[id] = mix.get(id, 0.0) + g
	var shares: Dictionary[StringName, float] = {}
	for k: StringName in mix:
		shares[k] = mix[k] / new_flour
	s.set_flour_mix(shares)
	s.yeast = maxf(SimConstants.POP_FLOOR, s.yeast * p)
	s.lab = maxf(SimConstants.POP_FLOOR, s.lab * p)
	s.acid = s.acid * p
	s.culture_hydration = minf(SimConstants.CULTURE_HYD_MAX, (kept_water + water_g) / new_flour * 100.0)
	s.mass_g = total
	s.rise = 1.0
	s.peak_rise = 1.0
	s.peak_rate = 0.0
	s.hooch = 0.0
	s.dryness = 0.0
	s.starved_h = s.starved_h * (1.0 - q)
	s.mold_risk *= SimConstants.MOLD_FEED_KEEP + (1.0 - SimConstants.MOLD_FEED_KEEP) * (1.0 - q)
	s.food_at_feed = (1.0 - q) * s.food_at_feed + q * s.food
	s.vigor_at_feed = (1.0 - q) * s.vigor_at_feed + q * s.vigor
	if flour_g > 0.0:  # a feed starts the clock and draws feed_u; water, a pour-out or a stir does neither
		s.since_feed_s = 0.0
		s.feed_u = feed_u
		s.feed_jitter = 0.95 + 0.10 * feed_u
	return true


## The game path: exactly one draw from `rng` per feed with flour (spec §17, D-030). An adjust (no flour) and a
## refused feed (moldy) draw nothing.
static func apply_feed(s: StarterState, action: FeedAction, rng: RandomNumberGenerator) -> bool:
	if s.moldy:
		return false
	var u: float = 0.5
	if action.flour_total_g() > 0.0:
		# The float32 draw can round up to exactly 1.0; the spec's range is [0, 1).
		u = minf(rng.randf(), 0.9999999)
	return feed(s, action.kept_g, action.flour_g, action.water_g, u, action.hooch_choice == &"stir_in")


# ------------------------------------------------------------------ hydration ends (spec §22.4, §22.5, §22.9)
## sim.py's hyd_extremes(), one scalar each (no array, so no allocation per step: PERF-03). Each is exactly 1.0
## for an effective 40 to 200%. GDScript floats are 64-bit, as in sim.py.
## dry_f: 0 at an effective 20% and below, 1 from 40% (§22.4).
static func dry_f_at(h_eff: float) -> float:
	return clampf((h_eff - SimConstants.DRY_ZERO) / (SimConstants.DRY_FULL - SimConstants.DRY_ZERO), 0.0, 1.0)


## liq_f: the share of gas held, 1 up to an effective 200%, down to WET_RET_MIN at 500% (§22.5).
static func liq_f_at(h_eff: float) -> float:
	if h_eff <= SimConstants.WET_FROM:
		return 1.0
	return maxf(SimConstants.WET_RET_MIN, 1.0 - (1.0 - SimConstants.WET_RET_MIN)
		* (h_eff - SimConstants.WET_FROM) / (SimConstants.WET_TO - SimConstants.WET_FROM))


## thin_f: food use per culture gram, 1 up to an effective 200%, then (100 + h_eff) / THIN_REF (§22.5).
static func thin_f_at(h_eff: float) -> float:
	if h_eff <= SimConstants.WET_FROM:
		return 1.0
	return (100.0 + h_eff) / SimConstants.THIN_REF


## sim.py's dry_ferm(): fermentation's share at the dry end. Exactly dry_f from dry_f 0.6 up; 0 in a crumb
## (dry_f under 0.5), so a crumb never rises, eats or sours; a ramp between (an effective 30 to 32%).
static func dry_ferm(dry_f: float) -> float:
	return dry_f * clampf((dry_f - SimConstants.DRY_DORMANT) / SimConstants.DRY_RAMP, 0.0, 1.0)


## The effective hydration as the rates read it: the jar's hydration over the mix's absorb, clamped (§22.4).
static func h_eff(s: StarterState) -> float:
	var ab: float = 0.0
	for k: StringName in s.flour_mix:
		var w: float = s.flour_mix[k]
		var row: Array = SimConstants.FLOURS[k]
		var f_absorb: float = row[2]
		ab += w * f_absorb
	return clampf(s.culture_hydration / ab, SimConstants.H_EFF_MIN, SimConstants.H_EFF_MAX)


## dry_f for `s`: 0 at an effective 20% and below, 1 from 40% (spec §22.4).
static func dry_factor(s: StarterState) -> float:
	return dry_f_at(h_eff(s))


## Spec §22.9: how much of a crumb the jar shows, 1 - dry_f.
static func crumb_amount(s: StarterState) -> float:
	return 1.0 - dry_factor(s)


## Spec §14, §22.9 (D-116, D-117, D-119): a crumb. The dormant (dry) test, read in every state and for every
## dormant cause. A moldy starter shows `fuzzy_spots` first; callers check moldy before this.
static func is_crumb(s: StarterState) -> bool:
	return dry_factor(s) < SimConstants.DRY_DORMANT


## Spec v1.4 §23.2 (ADR-025): what is in the jar now. A risen starter above the brim spills, and peak_rise is the
## highest rise since the last action, so the grams left are min(mass_g, BRIM_G / peak_rise). Derived, never stored:
## mass_g keeps its meaning (grams after the last action), so old saves need no migration and any split of a
## catch-up gives the same value (V17). Never rises between actions. Every reader of "what is in the jar" reads it
## (Phase 8 wave 1): the keep clamp, FeedLimits, JarDraft, the info line's weight and VisualMapper's heights.
static func jar_g(s: StarterState) -> float:
	return minf(s.mass_g, SimConstants.BRIM_G / s.peak_rise)


## Spec v1.4 §23.2: the grams that ran down the outside since the last action. 0 or more, never falls between
## actions; the next action resets it (it resets peak_rise and sets mass_g).
static func overflow_g(s: StarterState) -> float:
	return s.mass_g - jar_g(s)


## Grams kept, clamped to what is in the jar (jar_g(), spec v1.4 §23.2). KEPT_MIN_G is a numeric guard; the
## scrape is a UI limit (§22.1). Sim.feed() and FeedLimits.notes() both read it, so a note's ratio is the sim's.
static func kept(s: StarterState, kept_g: float) -> float:
	return _kept(s, kept_g)


static func _kept(s: StarterState, kept_g: float) -> float:
	return maxf(SimConstants.KEPT_MIN_G, minf(kept_g, jar_g(s)))
