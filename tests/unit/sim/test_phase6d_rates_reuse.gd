extends TestCase
## PERF-03 after spec §22 (p6d_core): the rates take the hydration ends as scalars, with a fast band from an
## effective 40 to 200%, and a catch-up step reuses the rates StateDeriver.derive() computed for the same state.
## Both must leave every result bit for bit as before: these cases compare against a step that computes its own
## rates. Owner: T1.

const T0: int = 1795651200


static func _fed(h: float) -> StarterState:
	var s: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(s)
	s.sim_time_unix = T0
	s.culture_hydration = h
	return s


static func _crumb() -> StarterState:
	var s: StarterState = SimFixtures.mature()
	Sim.feed(s, 50.0, {&"white_bread": 100.0}, 0.0, 0.5, false)  # V37: 20%
	s.sim_time_unix = T0
	return s


func _same(a: StarterState, b: StarterState, label: String) -> bool:
	var da: Dictionary = a.to_dict()
	var db: Dictionary = b.to_dict()
	for k: Variant in da:
		if da[k] != db[k]:
			return check(false, "%s: %s differs (%s vs %s)" % [label, k, da[k], db[k]])
	return check(da == db, label + ": the same state")


func test_the_hydration_ends_are_exactly_one_in_the_band() -> void:
	if not require(&"p6d_core"):
		return
	check_eq(Sim.dry_f_at(SimConstants.DRY_FULL), 1.0, "dry_f is 1 at an effective 40%")
	check(Sim.dry_f_at(SimConstants.DRY_FULL - 0.01) < 1.0, "dry_f under 1 just below 40%")
	check_eq(Sim.dry_f_at(SimConstants.DRY_ZERO), 0.0, "dry_f is 0 at 20%")
	check_eq(Sim.dry_ferm(1.0), 1.0, "dry_k is 1 when dry_f is 1")
	check_eq(Sim.liq_f_at(SimConstants.WET_FROM), 1.0, "liq_f is 1 at 200%")
	check_eq(Sim.thin_f_at(SimConstants.WET_FROM), 1.0, "thin_f is 1 at 200%")
	check(Sim.liq_f_at(SimConstants.WET_FROM + 0.01) < 1.0, "liq_f under 1 just above 200%")
	check(Sim.thin_f_at(SimConstants.WET_FROM + 0.01) > 1.0, "thin_f over 1 just above 200%")
	check_eq(Sim.liq_f_at(SimConstants.WET_TO), SimConstants.WET_RET_MIN, "liq_f at its floor at 500%")


func test_the_rates_carry_dry_f_and_the_crumb_test() -> void:
	if not require(&"p6d_core"):
		return
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	for h: float in [12.0, 20.0, 25.0, 29.99, 30.0, 30.01, 31.0, 39.99, 40.0, 100.0, 200.0, 350.0, 600.0]:
		var s: StarterState = _fed(h)
		var d: DerivedState = StateDeriver.derive(s, env)
		check_eq(d.rates.dry_f, Sim.dry_factor(s), "dry_f at %.2f%%" % h)
		var dormant_dry: bool = d.state == &"dormant" and d.dormant_cause == &"dry"
		if Sim.is_crumb(s) and d.dormant_cause != &"cold":
			check(dormant_dry, "a crumb at %.2f%% reads dormant, dry" % h)
		if not Sim.is_crumb(s):
			check(d.dormant_cause != &"dry", "no crumb at %.2f%%, no dry cause" % h)
	var moldy: StarterState = _fed(100.0)
	moldy.moldy = true
	check(StateDeriver.derive(moldy, env).rates == null, "a moldy starter carries no rates")


func test_a_step_with_derived_rates_matches_a_step_without() -> void:
	if not require(&"p6d_core"):
		return
	var cases: Array[Array] = [
		[_fed(100.0), &"counter", "the usual jar"],
		[_crumb(), &"counter", "a crumb"],
		[_fed(31.0), &"counter", "the dry ramp"],
		[_fed(36.0), &"counter", "dry, still fermenting"],
		[_fed(400.0), &"counter", "the wet end"],
		[_fed(100.0), &"fridge", "the fridge"],
		[_fed(100.0), &"window_sill", "the window sill"],
	]
	for c: Array in cases:
		var a: StarterState = c[0]
		var b: StarterState = StarterState.new()
		b.copy_from(a)
		var env: EnvironmentState = EnvironmentState.at_location(c[1])
		# 3,000 steps: through the rise, the peak, hunger and, at the counter, mold.
		for i: int in 3000:
			var d: DerivedState = StateDeriver.derive(a, env)
			Sim.step(a, env, SimConstants.DT_S, d.rates)
			Sim.step(b, env)
		_same(a, b, c[2])


func test_a_catch_up_ends_where_plain_steps_end() -> void:
	if not (require(&"p6d_core") and require(&"m5_catchup") and require(&"p3_rules")):
		return
	for h: float in [100.0, 33.0, 300.0]:
		var a: StarterState = _fed(h)
		a.born_unix = T0 - 30 * 86400
		var b: StarterState = StarterState.new()
		b.copy_from(a)
		var env: EnvironmentState = EnvironmentState.at_location(&"counter")
		var r: CatchUpResult = CatchUp.run(a, env, PlayerHistory.new(), EventLedger.new(), SimCatalog.builtin(),
			T0 + 14 * 86400, 0, false)
		for i: int in r.steps:
			Sim.step(b, env)
		check_eq(r.steps, 14 * 1440, "14 days of steps at %.0f%%" % h)
		_same(a, b, "a 14-day catch-up with every rule at %.0f%%" % h)
