extends RulesCase
## AC-19.11 (D-048, extended to the Phase 4 rules): no good-news event fires while the starter is `unhealthy`
## or `moldy` (CLAUDE.md rule 5). Each info rule is caught at a real step or action where it fires. Then the
## same context is evaluated again with only the danger added, and the rule must return nothing.
## Owner: T4, and T1 for the D-073 stage toasts (Phase 5).

## The Phase 4 good-news rules that AC-19.11 adds to D-048's list.
const PHASE4: Array[StringName] = [&"waking_up", &"warm_and_quick", &"big_bubble", &"getting_stretchy",
	&"trait_revealed"]
## D-073's stage toasts (Phase 5): "Ready to bake" must never sit next to warning signs.
const PHASE5: Array[StringName] = [&"stage_mature", &"stage_seasoned"]
## D-048's good news, plus the two neutral Phase 4 info rules (already guarded, checked again here).
const SLICE_AND_NEUTRAL: Array[StringName] = [&"first_rise", &"peak_now", &"peaked_while_away",
	&"hooch_forming", &"back_to_strength", &"first_acetone", &"off_to_nap"]

## Phase 8 (D-128, spec §23.6): info rules that are not good news and fire in danger too. A spill is a neutral
## physical fact with no health effect, and its toast never says the starter is fine (rule 5 holds).
const NEUTRAL_IN_DANGER: Array[StringName] = [&"rose_over_top"]

## The scenarios run once per file (one instance runs every test here).
var _found: Dictionary[StringName, Catch] = {}


## Wraps a real rule without changing what it returns. Keeps a deep copy of the first context it fires on,
## and counts firings on a step or action that already showed danger.
class Catch extends EventRule:
	var inner: EventRule = null
	var caught: EventContext = null
	var fired: int = 0
	var fired_in_danger: Array[String] = []

	func _init(rule: EventRule) -> void:
		inner = rule
		id = rule.id
		tier = rule.tier
		cooldown_s = rule.cooldown_s
		one_time = rule.one_time
		on_steps = rule.on_steps
		background = rule.background

	func evaluate(ctx: EventContext) -> SimEvent:
		var e: SimEvent = inner.evaluate(ctx)
		if e != null:
			fired += 1
			if RuleFacts.shows_danger(ctx.derived):
				fired_in_danger.append("%s at %d" % [ctx.derived.state, ctx.state.sim_time_unix])
			if caught == null:
				caught = copy_context(ctx)
		return e

	## A deep copy: catch-up reuses its context and state buffers on every step.
	static func copy_context(ctx: EventContext) -> EventContext:
		var c := EventContext.new()
		c.prev_state = ctx.prev_state.copy()
		c.state = ctx.state.copy()
		c.derived = copy_derived(ctx.derived)
		c.prev_derived = copy_derived(ctx.prev_derived)
		c.env = ctx.env.copy()
		c.prev_env = ctx.prev_env.copy() if ctx.prev_env != null else null
		c.history = ctx.history.copy()
		c.ledger = ctx.ledger.copy()
		c.now_unix = ctx.now_unix
		c.local_minute_of_day = ctx.local_minute_of_day
		c.utc_offset_s = ctx.utc_offset_s
		c.app_foreground = ctx.app_foreground
		c.last_action = ctx.last_action
		c.catalog = ctx.catalog
		c.day_index = ctx.day_index
		return c

	static func copy_derived(d: DerivedState) -> DerivedState:
		var c := DerivedState.new()
		c.state = d.state
		c.rise_phase = d.rise_phase
		c.ferm = d.ferm
		c.dormant_cause = d.dormant_cause
		c.activity = d.activity
		c.rise_rate = d.rise_rate
		c.gas = d.gas
		return c


## Wraps the full registry for `w`. Returns the wrappers by id.
static func _watch(w: World) -> Dictionary[StringName, Catch]:
	var by_id: Dictionary[StringName, Catch] = {}
	var rules: Array[EventRule] = []
	for r: EventRule in RuleIndex.all():
		var c := Catch.new(r)
		by_id[r.id] = c
		rules.append(c)
	w.rules = rules
	return by_id


## Plays the scenarios that fire every info rule, and returns the first firing context of each, with its rule.
## Also checks that no rule fired on a step or action that already showed danger. Played once per run.
func _catch_all() -> Dictionary[StringName, Catch]:
	if not _found.is_empty():
		return _found
	var found: Dictionary[StringName, Catch] = _found
	var worlds: Array[Dictionary] = []
	# 1. A neglected new game: first_rise, peaked_while_away and hooch_forming in catch-up, first_acetone on a
	# smell at 30 h, then a feed at 84 h and twice-daily feeds until a strong cycle: back_to_strength.
	var neglect: World = new_game(T0 + 7 * H)
	worlds.append(_watch(neglect))
	neglect.feed()
	neglect.away_to(neglect.state.sim_time_unix + 30 * H)
	neglect.smell()
	neglect.away_to(T0 + 7 * H + 84 * H)
	neglect.feed()
	for i: int in 12:
		neglect.away_to(neglect.state.sim_time_unix + 12 * H)
		if not neglect.of(&"back_to_strength").is_empty():
			break
		neglect.feed()
	# 2. A lucky feed played live: first_rise, big_bubble at near_peak, peak_now at at_peak. Then the fridge
	# (off_to_nap), 3 days there, back to the counter and a feed: waking_up.
	var live: World = new_game(T0 + 7 * H)
	worlds.append(_watch(live))
	live.feed_u = 0.9
	live.feed()
	live.live_to(live.state.sim_time_unix + 10 * H)
	live.move(&"fridge")
	live.away_to(live.state.sim_time_unix + 3 * DAY)
	live.move(&"counter")
	live.away_to(live.state.sim_time_unix + 3 * H)
	live.feed()
	live.away_to(live.state.sim_time_unix + 24 * H)
	# 3. Twice-daily 1:2:2 until stage steady: getting_stretchy and trait_revealed on the steady feed.
	var steady: World = new_game(T0 + 7 * H)
	steady.state.name = "Bubbles"
	worlds.append(_watch(steady))
	steady.feed(2.0)
	for i: int in 20:
		steady.away_to(steady.state.sim_time_unix + 12 * H)
		steady.feed(2.0)
		if steady.state.maturity >= SimConstants.MATURITY_STAGE_MIN[1]:
			break
	# 4. A feed at the warm spot (26 C), caught up to its peak: warm_and_quick.
	var warm: World = new_game(T0 + 7 * H)
	worlds.append(_watch(warm))
	warm.move(&"warm_spot")
	warm.away_to(warm.state.sim_time_unix + 6 * H)
	warm.feed()
	warm.away_to(warm.state.sim_time_unix + 20 * H)
	# 5. D-073: a settled steady starter (its first-days toasts spent on earlier days) with maturity set just
	# under 0.50, fed across it: stage_mature. Then just under 0.83: stage_seasoned. Maturity only changes in
	# Sim.feed, so the real feed does the crossing.
	var stages: World = new_game(T0 + 7 * H)
	worlds.append(_watch(stages))
	stages.feed(2.0)
	stages.state.maturity = 0.40
	for i: int in 3:
		stages.away_to(stages.state.sim_time_unix + 12 * H)
		stages.feed(2.0)
	for threshold: float in [SimConstants.MATURITY_STAGE_MIN[2], SimConstants.MATURITY_STAGE_MIN[3]]:
		stages.away_to(stages.state.sim_time_unix + 12 * H)
		stages.state.maturity = threshold - 0.001
		stages.feed(2.0)
	for by_id: Dictionary in worlds:
		for id: StringName in by_id:
			var c: Catch = by_id[id]
			check(c.fired_in_danger.is_empty(), "%s never fired while unhealthy or moldy: %s" %
				[id, ", ".join(c.fired_in_danger)])
			if c.caught != null and not found.has(id):
				found[id] = c
	return found


## Evaluates `c`'s rule on fresh copies of its caught context: unchanged, unhealthy, moldy.
func _check_guarded(c: Catch) -> void:
	var id: StringName = c.id
	var ctx: EventContext = c.caught
	if not check(ctx != null, "%s fired in the scenarios" % id):
		return
	check(c.inner.evaluate(Catch.copy_context(ctx)) != null, "%s fires again on the caught context (%s, %s)" %
		[id, ctx.derived.state, hours(ctx.state.sim_time_unix)])
	# Unhealthy: mold_risk at the warning level (spec §10). Everything else, the rise phase included, unchanged.
	var sick: EventContext = Catch.copy_context(ctx)
	sick.state.mold_risk = maxf(sick.state.mold_risk, SimConstants.MOLD_WARN)
	check_eq(StateDeriver.derive(sick.state, sick.env).state, &"unhealthy", "%s: the sim reads this as unhealthy" % id)
	sick.derived.state = &"unhealthy"
	check(c.inner.evaluate(sick) == null, "%s never fires while unhealthy" % id)
	# Moldy. The rise phase is kept from the caught step, so only the guard can stop it.
	var moldy: EventContext = Catch.copy_context(ctx)
	moldy.state.moldy = true
	check_eq(StateDeriver.derive(moldy.state, moldy.env).state, &"moldy", "%s: the sim reads this as moldy" % id)
	moldy.derived.state = &"moldy"
	check(c.inner.evaluate(moldy) == null, "%s never fires while moldy" % id)
	# The label alone stops it: the guard reads the derived state, whatever else the step shows.
	var label: EventContext = Catch.copy_context(ctx)
	label.derived.state = &"unhealthy"
	check(c.inner.evaluate(label) == null, "%s: the unhealthy label alone stops it" % id)


func test_the_phase_4_good_news_never_fires_while_unhealthy_or_moldy() -> void:
	if not require(&"p4_contracts"):
		return
	var found: Dictionary[StringName, Catch] = _catch_all()
	for id: StringName in PHASE4:
		if check(found.has(id), "%s was caught at a real firing" % id):
			_check_guarded(found[id])


func test_the_slice_good_news_and_the_neutral_info_rules_too() -> void:
	if not require(&"p4_contracts"):
		return
	var found: Dictionary[StringName, Catch] = _catch_all()
	for id: StringName in SLICE_AND_NEUTRAL:
		if check(found.has(id), "%s was caught at a real firing" % id):
			_check_guarded(found[id])


func test_the_phase_5_stage_toasts_too() -> void:
	var found: Dictionary[StringName, Catch] = _catch_all()
	for id: StringName in PHASE5:
		if check(found.has(id), "%s was caught at a real firing" % id):
			_check_guarded(found[id])


func test_every_info_rule_is_listed_here() -> void:
	# A new info rule must join one of the lists above, so its guard is tested.
	var listed: Array[StringName] = PHASE4.duplicate()
	listed.append_array(SLICE_AND_NEUTRAL)
	listed.append_array(PHASE5)
	for r: EventRule in RuleIndex.all():
		if NEUTRAL_IN_DANGER.has(r.id):
			check(r.tier == &"info" and not listed.has(r.id), "%s is a neutral info rule, not guarded" % r.id)
		elif r.tier == &"info":
			check(listed.has(r.id), "%s is an info rule with a guard test" % r.id)
		else:
			check(not listed.has(r.id), "%s (%s) is not good news" % [r.id, r.tier])
