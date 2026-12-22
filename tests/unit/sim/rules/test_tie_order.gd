extends RulesCase
## AC-19.10: one fixed tie order over all 19 rules. D-048 set it for the 8 slice rules; D-061 and
## rule_index.gd place the 8 Phase 4 rules, D-073 appends the 2 stage toasts (Phase 5), and D-128 appends
## rose_over_top (Phase 8). When two or more
## rules fire on one step or action, they are admitted in this order: it sets their uids, the order Session
## raises and journals them, and which one gets a daily cap's last place. The same input gives the same order
## (PROP-12). Owner: T4, and T1 for the stage toasts.

## The full tie order, written down once (rule_index.gd explains each place).
const ORDER: Array[StringName] = [&"mold_found", &"warning_signs", &"waking_up", &"first_rise",
	&"getting_stretchy", &"trait_revealed", &"first_acetone", &"peak_now", &"peaked_while_away",
	&"hungry_again", &"hooch_forming", &"back_to_strength", &"warm_and_quick", &"off_to_nap",
	&"fed_before_peak", &"big_bubble", &"stage_mature", &"stage_seasoned", &"rose_over_top"]
## D-048's tie order for the slice rules. Extending it never reorders these.
const D048: Array[StringName] = [&"mold_found", &"warning_signs", &"first_rise", &"peak_now",
	&"peaked_while_away", &"hungry_again", &"hooch_forming", &"back_to_strength"]
## A noon context, outside quiet hours.
const NOON_MIN: int = 12 * 60


## Fires on every evaluation, with a real rule's id, tier, cooldown and one-time flag.
class Always extends EventRule:
	func _init(rule: EventRule) -> void:
		id = rule.id
		tier = rule.tier
		cooldown_s = rule.cooldown_s
		one_time = rule.one_time

	func evaluate(ctx: EventContext) -> SimEvent:
		return make_event(ctx)


## Marks the start of each evaluation pass (one step or one action). Never fires.
class Marker extends EventRule:
	var passes: int = 0

	func evaluate(_ctx: EventContext) -> SimEvent:
		passes += 1
		return null


## Wraps a real rule, unchanged, and remembers which pass each of its events came from.
class Trace extends EventRule:
	var inner: EventRule = null
	var marker: Marker = null
	## SimEvent instance id -> pass number.
	var pass_of: Dictionary[int, int] = {}

	func _init(rule: EventRule, pass_marker: Marker, shared: Dictionary[int, int]) -> void:
		inner = rule
		marker = pass_marker
		pass_of = shared
		id = rule.id
		tier = rule.tier
		cooldown_s = rule.cooldown_s
		one_time = rule.one_time
		on_steps = rule.on_steps
		background = rule.background

	func evaluate(ctx: EventContext) -> SimEvent:
		var e: SimEvent = inner.evaluate(ctx)
		if e != null:
			pass_of[e.get_instance_id()] = marker.passes
		return e


static func _ids(rules: Array[EventRule]) -> Array[StringName]:
	var out: Array[StringName] = []
	for r: EventRule in rules:
		out.append(r.id)
	return out


static func _event_ids(events: Array[SimEvent]) -> Array[StringName]:
	var out: Array[StringName] = []
	for e: SimEvent in events:
		out.append(e.id)
	return out


## True when `sub` appears in `list` in the same relative order.
static func _in_order(sub: Array[StringName], list: Array[StringName]) -> bool:
	var at: int = -1
	for id: StringName in sub:
		var i: int = list.find(id)
		if i <= at:
			return false
		at = i
	return true


## A fresh noon context on the new game, for forced rules.
static func _noon_context() -> EventContext:
	var ctx := EventContext.new()
	var s: StarterState = StarterPresets.make(&"new_game", T0 + NOON_MIN * 60)
	ctx.state = s
	ctx.prev_state = s.copy()
	ctx.env = StarterPresets.environment_for(&"new_game", s.sim_time_unix)
	ctx.derived = StateDeriver.derive(s, ctx.env)
	ctx.prev_derived = ctx.derived
	ctx.history = PlayerHistory.new()
	ctx.ledger = EventLedger.new()
	ctx.now_unix = s.sim_time_unix
	ctx.local_minute_of_day = NOON_MIN
	ctx.app_foreground = true
	ctx.catalog = SimCatalog.builtin()
	return ctx


## What the scheduler admits when `ids` all fire at once on a fresh day, in the given order: each tier's
## daily cap (EventScheduler.DAILY_CAPS) goes to the first comers, and a second attention event waits.
static func _expected_admissions(ids: Array[StringName]) -> Array[StringName]:
	var by_id: Dictionary[StringName, EventRule] = {}
	for r: EventRule in RuleIndex.all():
		by_id[r.id] = r
	var used: Dictionary[StringName, int] = {}
	var out: Array[StringName] = []
	for id: StringName in ids:
		var t: StringName = by_id[id].tier
		var cap: int = EventScheduler.DAILY_CAPS.get(t, 0)
		if used.get(t, 0) < cap:
			used[t] = used.get(t, 0) + 1
			out.append(id)
	return out


## Runs `rules` wrapped in Always on a fresh noon context. Returns the admitted events.
static func _fire_together(ids: Array[StringName]) -> Array[SimEvent]:
	var by_id: Dictionary[StringName, EventRule] = {}
	for r: EventRule in RuleIndex.all():
		by_id[r.id] = r
	var rules: Array[EventRule] = []
	for id: StringName in ids:
		rules.append(Always.new(by_id[id]))
	return EventRules.process(_noon_context(), rules)


func test_one_order_over_all_19_rules() -> void:
	check_eq(_ids(RuleIndex.all()), ORDER, "RuleIndex lists all 19 in the tie order")
	check_eq(_ids(EventRules.registry()), ORDER, "the shared registry is the same list")
	check(_in_order(D048, ORDER), "D-048's slice order is kept inside the full order")
	check_eq(ORDER.find(&"waking_up") + 1, ORDER.find(&"first_rise"), "waking_up just before first_rise (D-061)")
	check_eq(ORDER.slice(0, 2), [&"mold_found", &"warning_signs"] as Array[StringName], "attention first")
	check_eq(ORDER.slice(15, 18), [&"big_bubble", &"stage_mature", &"stage_seasoned"] as Array[StringName],
		"the ambient one after the Phase 4 rules, then the D-073 stage toasts")
	check_eq(ORDER[ORDER.size() - 1], &"rose_over_top", "Phase 8's rose_over_top last, so no earlier place moves")
	check(_in_order(_ids(EventRules.step_registry(true)), ORDER), "foreground steps keep the order")
	check(_in_order(_ids(EventRules.step_registry(false)), ORDER), "background steps keep the order")


func test_rules_firing_together_are_admitted_in_the_tie_order() -> void:
	# All 19 at once on one step. The order decides each cap's places: the first attention, the first four
	# info events and the first two nudges. The stage toasts come last, so the info cap is already full.
	var admitted: Array[SimEvent] = _fire_together(ORDER)
	var want: Array[StringName] = [&"mold_found", &"waking_up", &"first_rise", &"getting_stretchy",
		&"trait_revealed", &"hungry_again", &"fed_before_peak"]
	check_eq(_event_ids(admitted), want, "admitted in the tie order, caps filled first come first served")
	check_eq(_expected_admissions(ORDER), want, "the same as the caps predict")
	for i: int in range(1, admitted.size()):
		check(admitted[i].uid > admitted[i - 1].uid, "uids follow the order (%s after %s)" %
			[admitted[i].id, admitted[i - 1].id])
	# Same input, same order (PROP-12).
	var again: Array[SimEvent] = _fire_together(ORDER)
	check_eq(_event_ids(again), _event_ids(admitted), "the same step twice gives the same order")


func test_any_two_rules_keep_the_order() -> void:
	var pairs: int = 0
	for i: int in ORDER.size():
		for j: int in range(i + 1, ORDER.size()):
			var ids: Array[StringName] = [ORDER[i], ORDER[j]]
			var admitted: Array[SimEvent] = _fire_together(ids)
			check_eq(_event_ids(admitted), _expected_admissions(ids), "%s with %s" % [ORDER[i], ORDER[j]])
			pairs += 1
	check_eq(pairs, 171, "every pair of the 19")
	# The one pair that can't both be admitted: mold replaces a waiting warning, never the other way round.
	check_eq(_event_ids(_fire_together([&"mold_found", &"warning_signs"] as Array[StringName])),
		[&"mold_found"] as Array[StringName], "mold first, and the warning waits")


func test_real_ties_come_out_in_the_tie_order() -> void:
	if not require(&"p4_contracts"):
		return
	# The steady feed: getting_stretchy and the trait reveal on the same action (rule_index.gd).
	var w: World = new_game(T0 + 7 * H)
	w.state.name = "Bubbles"
	w.feed(2.0)
	var both: Array[SimEvent] = []
	for i: int in 20:
		w.away_to(w.state.sim_time_unix + 12 * H)
		var admitted: Array[SimEvent] = w.feed(2.0)
		if w.state.maturity >= SimConstants.MATURITY_STAGE_MIN[1]:
			both = only(admitted, [&"getting_stretchy", &"trait_revealed"])
			break
	check_eq(_event_ids(both), [&"getting_stretchy", &"trait_revealed"] as Array[StringName],
		"the steady feed admits both, in the tie order")
	if both.size() == 2:
		check_eq(both[1].uid, both[0].uid + 1, "one after the other")
		check_eq(both[1].created_unix, both[0].created_unix, "on the same action")
	# A live cycle at the warm spot: peak_now and warm_and_quick on the step at_peak begins.
	var warm: World = new_game(T0 + 7 * H)
	warm.move(&"warm_spot")
	warm.away_to(warm.state.sim_time_unix + 6 * H)
	warm.feed()
	var peak: int = first_time(warm, warm.state.sim_time_unix + 20 * H, enters_phase(&"at_peak"))
	warm.live_to(peak)
	var at_peak: Array[SimEvent] = []
	for e: SimEvent in only(warm.events, [&"peak_now", &"warm_and_quick"]):
		if e.created_unix == peak:
			at_peak.append(e)
	check_eq(_event_ids(at_peak), [&"peak_now", &"warm_and_quick"] as Array[StringName],
		"at_peak in the foreground: the peak toast, then warm and quick")
	if at_peak.size() == 2:
		check_eq([at_peak[0].created_unix, at_peak[1].created_unix], [peak, peak], "both on the at_peak step")
		check_eq(at_peak[1].uid, at_peak[0].uid + 1, "one after the other")


## A 16-day mixed schedule from `seed`: feeds of 1:1:1 to 1:5:5 with random feed_u, moves between places,
## smells, and some stretches played live. Returns the world; `pass_of` gets each event's pass.
func _mixed_run(seed: int, pass_of: Dictionary[int, int]) -> World:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var w: World = new_game(T0 + 7 * H)
	w.state.name = "Bubbles"
	var marker := Marker.new()
	var rules: Array[EventRule] = [marker]
	for r: EventRule in RuleIndex.all():
		rules.append(Trace.new(r, marker, pass_of))
	w.rules = rules
	var places: Array[StringName] = [&"counter", &"counter", &"warm_spot", &"fridge", &"window_sill"]
	var end: int = T0 + 16 * DAY
	while w.state.sim_time_unix < end:
		var roll: float = rng.randf()
		if roll < 0.6:
			w.feed_u = rng.randf()
			w.feed([1.0, 2.0, 5.0][rng.randi_range(0, 2)])
		elif roll < 0.8:
			w.move(places[rng.randi_range(0, places.size() - 1)])
		else:
			w.smell()
		var t: int = w.state.sim_time_unix + rng.randi_range(2, 14) * H
		if rng.randf() < 0.3:
			w.live_to(w.state.sim_time_unix + rng.randi_range(1, 3) * H)
		w.away_to(maxi(t, w.state.sim_time_unix))
	return w


func test_in_long_play_every_tie_keeps_the_order_and_repeats_exactly() -> void:
	if not require(&"p4_contracts"):
		return
	var ties: int = 0
	for seed: int in [11, 29]:
		var pass_of: Dictionary[int, int] = {}
		var w: World = _mixed_run(seed, pass_of)
		check(w.events.size() >= 10, "seed %d raises events (%d)" % [seed, w.events.size()])
		for i: int in range(1, w.events.size()):
			var a: SimEvent = w.events[i - 1]
			var b: SimEvent = w.events[i]
			check(b.uid > a.uid, "seed %d: admission order is uid order" % seed)
			if pass_of.get(a.get_instance_id(), -1) == pass_of.get(b.get_instance_id(), -2):
				ties += 1
				check(ORDER.find(a.id) < ORDER.find(b.id), "seed %d: %s before %s on one step (%s)" %
					[seed, a.id, b.id, hours(b.created_unix)])
		# PROP-12: the same schedule again gives the same events, times, uids and order.
		var again: World = _mixed_run(seed, {})
		check_eq(_signature_with_uids(again.events), _signature_with_uids(w.events),
			"seed %d: the same run gives the same order" % seed)
	check(ties >= 1, "the long runs include steps where two rules fire together (%d)" % ties)


static func _signature_with_uids(events: Array[SimEvent]) -> Array:
	var out: Array = []
	for e: SimEvent in events:
		out.append("%d:%s@%d" % [e.uid, e.id, e.created_unix])
	return out
