extends TestCase
## Recovering readouts (spec §14, game-copy §6): `recovering` overlaps every rise phase, so `bubbles`,
## `height`, `surface` and `consistency` show the observation for the current rise phase with
## INSPECT_RECOVERING_MEAN as the meaning line. `development` keeps its own lines (WEAKENED when vigor is
## under 0.6). The director's call after the scientist's copy review. Owner: T1.

const H: int = 3600
const MEAN: StringName = &"INSPECT_RECOVERING_MEAN"


## A mature starter fed 1:1:1, left 60 h at the counter, fed again: the rescue cycle is `recovering`. Returns
## one [state, env] per rise phase it shows while recovering, in the order they come.
static func _recovering_samples() -> Array:
	var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
	var s: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(s)
	for i: int in 60 * 60:
		Sim.step(s, counter)
	SimFixtures.feed_ratio(s)
	var out: Array = []
	var seen: Dictionary[StringName, bool] = {}
	for i: int in 24 * 60:
		var d: DerivedState = StateDeriver.derive(s, counter)
		if d.state == &"recovering" and not seen.has(d.rise_phase):
			seen[d.rise_phase] = true
			out.append([s.copy(), counter])
		Sim.step(s, counter)
	return out


## The same readout on a healthy starter in the same rise phase: the meaning a recovering one must not show.
static func _phases(samples: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for sample: Array in samples:
		out.append(StateDeriver.derive(sample[0], sample[1]).rise_phase)
	return out


func _check_kind(kind: StringName) -> void:
	var samples: Array = _recovering_samples()
	var phases: Array[StringName] = _phases(samples)
	for p: StringName in [&"freshly_fed", &"developing", &"active", &"near_peak", &"at_peak", &"collapsing"]:
		check(phases.has(p), "the rescue cycle is recovering at %s" % p)
	var catalog: String = FileAccess.get_file_as_string("res://src/i18n/en.csv")
	check(catalog.contains("\n%s," % MEAN), "%s is in en.csv" % MEAN)
	for sample: Array in samples:
		var s: StarterState = sample[0]
		var env: EnvironmentState = sample[1]
		var d: DerivedState = StateDeriver.derive(s, env)
		var r: InspectionReadout = Inspection.read(s, env, kind)
		var tag: String = "%s at %s" % [kind, d.rise_phase]
		check(s.mold_risk < SimConstants.MOLD_WATCH, tag + ": below the watch stage, so no surface warning")
		check_eq(r.meaning_key, MEAN, tag + ": the meaning says weaker than usual")
		check(String(r.text_key).contains(String(d.rise_phase).to_upper()),
			tag + ": the observation follows the rise phase (%s)" % r.text_key)
		check(not r.is_warning, tag + ": not a warning")
		# A healthy starter in the same phase keeps its own meaning line.
		var healthy: StarterState = s.copy()
		healthy.vigor = 1.0
		healthy.vigor_at_feed = 1.0
		var hd: DerivedState = StateDeriver.derive(healthy, env)
		if hd.state == d.rise_phase:
			var hr: InspectionReadout = Inspection.read(healthy, env, kind)
			check_ne(hr.meaning_key, MEAN, tag + ": a healthy starter reads %s" % hr.meaning_key)
			check_eq(hr.text_key, r.text_key, tag + ": and the same observation")


func test_recovering_bubbles() -> void:
	if not require(&"p4_contracts"):
		return
	_check_kind(&"bubbles")


func test_recovering_height() -> void:
	if not require(&"p4_contracts"):
		return
	_check_kind(&"height")


func test_recovering_surface() -> void:
	if not require(&"p4_contracts"):
		return
	_check_kind(&"surface")


func test_recovering_consistency() -> void:
	if not require(&"p4_contracts"):
		return
	_check_kind(&"consistency")
	# The case the scientist found: at its peak a recovering starter never reads "strong and ready".
	for sample: Array in _recovering_samples():
		var s: StarterState = sample[0]
		var env: EnvironmentState = sample[1]
		if StateDeriver.derive(s, env).rise_phase == &"at_peak":
			check_ne(Inspection.read(s, env, &"consistency").meaning_key, &"INSPECT_CONSISTENCY_AT_PEAK_MEAN",
				"at_peak: not the healthy peak meaning")


func test_recovering_development_keeps_its_own_lines() -> void:
	if not require(&"p4_contracts"):
		return
	for sample: Array in _recovering_samples():
		var s: StarterState = sample[0]
		var env: EnvironmentState = sample[1]
		var r: InspectionReadout = Inspection.read(s, env, &"development")
		check_ne(r.meaning_key, MEAN, "development at %s: its own line" % StateDeriver.derive(s, env).rise_phase)
		var tag: String = "WEAKENED" if s.vigor < 0.6 else String(SimConstants.maturity_stage(s.maturity)).to_upper()
		check_eq(r.meaning_key, StringName("INSPECT_DEVELOPMENT_%s_MEAN" % tag), "development by vigor and stage")
	# A weakened starter (vigor under 0.6) gets the WEAKENED pair.
	var weak: StarterState = SimFixtures.mature()
	weak.vigor = 0.5
	var r: InspectionReadout = Inspection.read(weak, EnvironmentState.at_location(&"counter"), &"development")
	check_eq([r.text_key, r.meaning_key], [&"INSPECT_DEVELOPMENT_WEAKENED_OBS", &"INSPECT_DEVELOPMENT_WEAKENED_MEAN"],
		"weakened")


func test_the_watch_stage_surface_warning_still_wins() -> void:
	if not require(&"p4_contracts"):
		return
	var samples: Array = _recovering_samples()
	if not check(not samples.is_empty(), "a recovering sample"):
		return
	var s: StarterState = samples[0][0]
	var env: EnvironmentState = samples[0][1]
	s.mold_risk = SimConstants.MOLD_WATCH
	check_eq(StateDeriver.derive(s, env).state, &"recovering", "still recovering at the watch stage")
	var r: InspectionReadout = Inspection.read(s, env, &"surface")
	check(r.is_warning, "the surface warns from the watch stage on")
	check_eq(r.meaning_key, &"INSPECT_SURFACE_UNHEALTHY_MEAN", "with the warning meaning, not weaker than usual")
