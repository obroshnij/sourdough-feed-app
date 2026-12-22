extends RulesCase
## RuleIndex (the list T1's EventRules.registry() returns): the catalog's ids, tiers, cooldowns and copy
## keys, the tie order, and that rules are pure and deterministic (architecture.md §7). Owner: T4, and T1 for
## the D-073 stage toasts (Phase 5).

## id -> [tier, cooldown_s, one_time, on_steps, background] (events-catalog §2 to §4, game-mechanics §7.4,
## D-061). Per-starter and per-cycle limits are in the rules themselves. Only first_acetone ("one-time per
## player", OD-35) uses the scheduler's per-save one_time flag, because the ledger is kept across starters.
const CATALOG: Dictionary = {
	&"mold_found": [&"attention", 0, false, true, true],
	&"warning_signs": [&"attention", 0, false, true, true],
	&"waking_up": [&"info", 0, false, true, true],
	&"first_rise": [&"info", 0, false, true, true],
	&"getting_stretchy": [&"info", 0, false, false, true],
	&"trait_revealed": [&"info", 0, false, true, false],
	&"first_acetone": [&"info", 0, true, false, true],
	&"peak_now": [&"info", 0, false, true, false],
	&"peaked_while_away": [&"info", 0, false, true, true],
	&"hungry_again": [&"nudge", 12 * 3600, false, true, true],
	&"hooch_forming": [&"info", 24 * 3600, false, true, true],
	&"back_to_strength": [&"info", 24 * 3600, false, true, true],
	&"warm_and_quick": [&"info", 72 * 3600, false, true, true],
	&"off_to_nap": [&"info", 24 * 3600, false, false, true],
	&"fed_before_peak": [&"nudge", 72 * 3600, false, false, true],
	&"big_bubble": [&"info", 48 * 3600, false, true, false],
	&"stage_mature": [&"info", 0, false, false, false],
	&"stage_seasoned": [&"info", 0, false, false, false],
	&"rose_over_top": [&"info", 0, false, true, true],
}
## The tie order: D-048 for the slice rules, D-061 and rule_index.gd for where the Phase 4 rules go, D-073 for
## the stage toasts at the very end.
const ORDER: Array[StringName] = [&"mold_found", &"warning_signs", &"waking_up", &"first_rise",
	&"getting_stretchy", &"trait_revealed", &"first_acetone", &"peak_now", &"peaked_while_away",
	&"hungry_again", &"hooch_forming", &"back_to_strength", &"warm_and_quick", &"off_to_nap",
	&"fed_before_peak", &"big_bubble", &"stage_mature", &"stage_seasoned", &"rose_over_top"]

## The copy each event needs (events-catalog §1, §3 and §4, narrative §9 for the mold sheet). Events that
## only follow a player action (first_acetone, fed_before_peak, getting_stretchy, off_to_nap) or only fire
## in the foreground (big_bubble, trait_revealed) never reach the return summary, so they have no _AWAY line.
## trait_revealed's keys are by trait (TRAIT_KEYS below), not by its id.
const KEYS: Dictionary = {
	&"first_acetone": ["TOAST", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"waking_up": ["TOAST", "AWAY", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"fed_before_peak": ["TITLE", "BODY", "BTN", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"getting_stretchy": ["TOAST", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"big_bubble": ["TOAST_1", "TOAST_2", "TOAST_3", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"warm_and_quick": ["TOAST", "AWAY", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"off_to_nap": ["TOAST", "JOURNAL_TITLE", "JOURNAL_BODY", "PATIENT", "ENERGETIC", "SENSITIVE", "RESILIENT"],
	&"trait_drift": ["TOAST", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"first_rise": ["TOAST", "AWAY", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"peak_now": ["TOAST", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"peaked_while_away": ["AWAY_SMALL", "AWAY_NEAR", "AWAY_DOUBLE", "AWAY_BIG", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"hungry_again": ["TITLE", "BODY", "BTN", "DISMISS", "AWAY", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"hooch_forming": ["TOAST", "AWAY", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"back_to_strength": ["TOAST", "AWAY", "JOURNAL_TITLE", "JOURNAL_BODY"],
	&"warning_signs": ["TITLE", "BODY", "BTN_FEED", "BTN_LOOK", "OUTCOME_FED", "AWAY_HOURS", "AWAY_DAYS",
		"JOURNAL_TITLE", "JOURNAL_BODY"],
	&"mold_found": ["AWAY", "JOURNAL_TITLE", "JOURNAL_BODY"],
}
## D-073: every stage line needs its title and body. The stage toasts reuse their milestone's copy
## (SimEvent.key_for), checked below for the toast rules only: steady has no toast, and its key is gone (D-073).
const STAGE_KEYS: Array[String] = ["TITLE", "BODY"]
const MOLD_SHEET_KEYS: Array[String] = ["MOLD_SHEET_TITLE", "MOLD_SHEET_BODY", "MOLD_CONFIRM_TITLE",
	"MOLD_CONFIRM_BODY", "MOLD_CONFIRM_YES", "MOLD_CONFIRM_NO"]


func test_ids_tiers_and_cooldowns_match_the_catalog() -> void:
	var rules: Array[EventRule] = RuleIndex.all()
	var seen: Dictionary = {}
	var order: Array[StringName] = []
	for r: EventRule in rules:
		check(CATALOG.has(r.id), "%s is a catalog id" % r.id)
		check(not seen.has(r.id), "%s is listed once" % r.id)
		seen[r.id] = true
		order.append(r.id)
		if CATALOG.has(r.id):
			var row: Array = CATALOG[r.id]
			check_eq(r.tier, row[0], "%s tier" % r.id)
			check_eq(r.cooldown_s, row[1], "%s cooldown" % r.id)
			check_eq(r.one_time, row[2], "%s per-save one_time flag" % r.id)
			check_eq(r.on_steps, row[3], "%s on_steps (D-061)" % r.id)
			check_eq(r.background, row[4], "%s background (D-061)" % r.id)
		check(SimConstants.TIERS.has(r.tier), "%s tier is canonical" % r.id)
	check_eq(seen.size(), CATALOG.size(), "every rule is listed")
	check_eq(order, ORDER, "the tie order (attention first)")
	check(RuleIndex.all()[0] != rules[0], "each call returns fresh instances")


func test_every_copy_key_exists() -> void:
	var text: String = FileAccess.get_file_as_string("res://src/i18n/en.csv")
	check(not text.is_empty(), "en.csv is readable")
	var keys: Dictionary = {}
	for line: String in text.split("\n"):
		keys[line.get_slice(",", 0)] = true
	for id: StringName in KEYS:
		for part: String in KEYS[id]:
			var key: String = "EVENT_%s_%s" % [String(id).to_upper(), part]
			check(keys.has(key), "%s is in en.csv" % key)
	for key: String in MOLD_SHEET_KEYS:
		check(keys.has(key), "%s is in en.csv" % key)
	for stage: StringName in [&"steady", &"mature", &"seasoned"]:
		for part: String in STAGE_KEYS:
			var key: String = "MILESTONE_STAGE_%s_%s" % [String(stage).to_upper(), part]
			check(keys.has(key), "%s is in en.csv" % key)
	for r: EventRule in RuleIndex.all():
		if SimEvent.STAGE_TOAST_IDS.has(r.id):
			var e := SimEvent.new()
			e.id = r.id
			check(keys.has(String(e.key_for("TOAST"))), "%s's toast key %s is in en.csv" % [r.id, e.key_for("TOAST")])
	check(not keys.has("MILESTONE_STAGE_STEADY_TOAST"), "steady has no toast (D-073)")
	# trait_revealed: the reveal toast and journal page per trait (narrative §7.3).
	for t: StringName in Traits.IDS:
		for part: String in ["REVEAL_TOAST", "JOURNAL_TITLE", "JOURNAL_BODY"]:
			var key: String = "TRAIT_%s_%s" % [String(t).to_upper(), part]
			check(keys.has(key), "%s is in en.csv" % key)


func test_step_registry_leaves_out_only_rules_that_cannot_fire_on_a_step() -> void:
	# D-061: catch-up's step loop skips action-only rules, and in the background the foreground-only ones.
	var back: Array[StringName] = []
	for r: EventRule in EventRules.step_registry(false):
		back.append(r.id)
	var front: Array[StringName] = []
	for r: EventRule in EventRules.step_registry(true):
		front.append(r.id)
	var want_back: Array[StringName] = []
	var want_front: Array[StringName] = []
	for id: StringName in ORDER:
		var row: Array = CATALOG[id]
		if row[3]:
			want_front.append(id)
			if row[4]:
				want_back.append(id)
	check_eq(front, want_front, "foreground steps: every rule but the action-only ones, in order")
	check_eq(back, want_back, "background steps: also without peak_now, big_bubble and trait_revealed")


func test_rules_are_pure_and_deterministic() -> void:
	if not require(&"m5_catchup"):
		return
	# Contexts from real runs at the steps where each rule fires, then every rule evaluated twice.
	var probe: World = new_game(T0 + 7 * H)
	probe.feed()
	probe.away_to(T0 + 7 * H + 10 * DAY)
	var times: Array[int] = []
	for e: SimEvent in probe.events:
		if not times.has(e.created_unix):
			times.append(e.created_unix)
	check(times.size() >= 6, "the probe run fires at %d distinct steps" % times.size())
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	for t: int in times:
		w.away_to(t - SimConstants.GRID_S)
		var prev: StarterState = w.state.copy()
		var prev_d: DerivedState = w.derived()
		w.rules = []
		w.away_to(t)
		w.rules = RuleIndex.all()
		var ctx := EventContext.new()
		ctx.prev_state = prev
		ctx.prev_derived = prev_d
		ctx.state = w.state
		ctx.derived = w.derived()
		ctx.env = w.env
		ctx.history = w.history
		ctx.ledger = w.ledger
		ctx.now_unix = t
		ctx.local_minute_of_day = LocalDay.minute_of_day(t, 0)
		ctx.app_foreground = false
		ctx.catalog = w.catalog
		var before: String = _snapshot(ctx)
		var first: Array = _evaluate_all(ctx)
		var second: Array = _evaluate_all(ctx)
		check(not first.is_empty(), "something fires at %s" % hours(t))
		check_eq(second, first, "same context, same events at %s" % hours(t))
		check_eq(_snapshot(ctx), before, "evaluating changes nothing at %s" % hours(t))
		# Admit what fired, as the engine would, so the next context sees the same ledger as the probe.
		EventRules.process(ctx, w.rules)


func test_action_rules_are_pure_and_deterministic() -> void:
	if not require(&"m5_catchup"):
		return
	# Every action context of a real run evaluated twice before admission: same events, nothing changed.
	var fired: Dictionary = {}
	var w: World = new_game(T0 + 7 * H)
	w.before_admit = func(ctx: EventContext) -> void:
		var before: String = _snapshot(ctx)
		var first: Array = _evaluate_all(ctx)
		check_eq(_evaluate_all(ctx), first, "same action context, same events at %s" % hours(ctx.now_unix))
		check_eq(_snapshot(ctx), before, "evaluating an action changes nothing at %s" % hours(ctx.now_unix))
		for r: EventRule in RuleIndex.all():
			if r.evaluate(ctx) != null:
				fired[r.id] = true
	w.feed()
	for i: int in 3:
		w.away_to(w.state.sim_time_unix + 3 * H)
		w.feed()
	w.away_to(w.state.sim_time_unix + 30 * H)
	w.smell()
	w.move(&"fridge")
	w.move(&"counter")
	for i: int in 16:
		w.feed(2.0)
		w.away_to(w.state.sim_time_unix + 12 * H)
	for id: StringName in [&"fed_before_peak", &"first_acetone", &"off_to_nap", &"getting_stretchy",
			&"trait_revealed"]:
		check(fired.has(id), "%s fired on an action in this run" % id)


func test_payloads_hold_only_primitives_and_round_trip_through_the_ledger() -> void:
	if not require(&"m5_catchup"):
		return
	var w: World = new_game(T0 + 7 * H)
	w.feed()
	w.away_to(T0 + 7 * H + 10 * DAY)
	check(w.events.size() >= 6, "a 10-day neglect raises at least 6 events, got %d" % w.events.size())
	_check_payloads(w)
	# The Phase 4 payloads: big_bubble (ints), off_to_nap (int), trait_revealed (String and bool).
	var p4: World = new_game(T0 + 7 * H)
	p4.state.name = "Bubbles"
	p4.feed_u = 0.9
	p4.feed(2.0)
	p4.live_to(p4.state.sim_time_unix + 10 * H)
	p4.move(&"fridge")
	p4.move(&"counter")
	for i: int in 16:
		p4.away_to(p4.state.sim_time_unix + 12 * H)
		p4.feed(2.0)
	for id: StringName in [&"big_bubble", &"off_to_nap", &"trait_revealed"]:
		check_eq(p4.of(id).size(), 1, "%s fired in the Phase 4 run" % id)
	_check_payloads(p4)


func _check_payloads(w: World) -> void:
	for e: SimEvent in w.events:
		for k: Variant in e.payload:
			check(typeof(k) == TYPE_STRING, "%s payload key %s is a String" % [e.id, str(k)])
			check(typeof(e.payload[k]) in [TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_BOOL],
				"%s payload %s is a primitive" % [e.id, str(k)])
	var text: String = JSON.stringify(w.ledger.to_dict(), "", true, true)
	var back: EventLedger = EventLedger.from_dict(JSON.parse_string(text))
	check(back != null, "the ledger with these events parses back")
	if back != null:
		check_eq(JSON.stringify(back.to_dict(), "", true, true), text, "and round-trips exactly")


static func _evaluate_all(ctx: EventContext) -> Array:
	var out: Array = []
	for r: EventRule in RuleIndex.all():
		var e: SimEvent = r.evaluate(ctx)
		if e != null:
			out.append(JSON.stringify(e.to_dict(), "", true, true))
	return out


static func _snapshot(ctx: EventContext) -> String:
	return JSON.stringify([ctx.prev_state.to_dict(), ctx.state.to_dict(), ctx.env.to_dict(),
		ctx.history.to_dict(), ctx.ledger.to_dict()], "", true, true)
