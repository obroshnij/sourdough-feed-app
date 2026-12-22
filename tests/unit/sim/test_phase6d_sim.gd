extends TestCase
## Phase 6D on the pure sim side, contracts commit (D-115, D-116; architecture §17.2 to §17.5; data-models §4.3;
## spec v1.3 §22.1, §22.7): FeedLimits.check() and its helpers, FeedRecipe (HF-16's repeat() cases and a seeded
## sweep of its rules), JarDraft's arithmetic reads, survives_resume(), and the stubs that wait for p6d_core.
## Owner: T1.

const SEED: int = 61816
## data-models §4.3: hydration_pct() equals Sim.feed()'s culture_hydration within this.
const HYD_TOL: float = 1e-9


func _feed(kept: float, flours: Dictionary[StringName, float], water: float,
		choice: StringName = &"pour_off") -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	a.flour_g = flours
	a.water_g = water
	a.hooch_choice = choice
	return a


func _jar(mass: float, hooch: float = 0.0, ch: float = 100.0) -> StarterState:
	var s: StarterState = SimFixtures.mature()
	s.mass_g = mass
	s.hooch = hooch
	s.culture_hydration = ch
	return s


func _gram_row(a: FeedAction) -> Array:
	var flours: Dictionary = {}
	for id: StringName in a.flour_g:
		flours[String(id)] = a.flour_g[id]
	return [a.kept_g, flours, a.water_g, a.hooch_choice]


# ------------------------------------------------------------------ FeedLimits (architecture §17.3)
func test_feed_limits_check_has_only_physical_limits() -> void:
	if not require(&"p6d_contracts"):
		return
	var jar: StarterState = _jar(50.0)
	var wb: Dictionary[StringName, float] = {&"white_bread": 50.0}
	var none: Dictionary[StringName, float] = {}
	check_eq(FeedLimits.check(_feed(50.0, wb, 50.0), jar), &"", "the first feed fits a 50 g jar")
	check_eq(FeedLimits.check(_feed(30.0, none, 0.0), jar), &"", "a pour-out alone (an adjust) is valid")
	check_eq(FeedLimits.check(_feed(50.0, none, 0.0), jar), &"", "a stir alone is valid")
	check_eq(FeedLimits.check(_feed(5.0, none, 0.0), jar), &"", "down to the 5 g scrape")
	check_eq(FeedLimits.check(_feed(4.995, none, 0.0), jar), &"", "within the 0.01 g tolerance")
	check_eq(FeedLimits.check(_feed(4.9, none, 0.0), jar), GameAction.REASON_KEEP_RANGE, "under the scrape")
	check_eq(FeedLimits.check(_feed(50.02, wb, 0.0), jar), GameAction.REASON_KEEP_RANGE, "more than the jar")
	check_eq(FeedLimits.check(_feed(-0.02, wb, 50.0), jar), GameAction.REASON_KEEP_RANGE, "a negative keep")
	check_eq(FeedLimits.check(_feed(0.001, {&"rye": 10.0}, 0.0), jar), &"", "a pinch of starter: no ratio cap")
	check_eq(FeedLimits.check(_feed(10.0, wb, 0.0), jar), &"", "flour with no water: no hydration range")
	# Phase 8 wave 1: the total stops at the brim, BRIM_G (200 g in 6D).
	var to_brim: float = SimConstants.BRIM_G - 150.0
	check_eq(FeedLimits.check(_feed(50.0, {&"white_bread": 100.0}, to_brim), jar), &"", "exactly BRIM_G")
	check_eq(FeedLimits.check(_feed(50.0, {&"white_bread": 100.0}, to_brim + 0.02), jar), GameAction.REASON_MASS,
		"over BRIM_G")
	check_eq(FeedLimits.check(_feed(50.0, {&"white_bread": 100.0}, 50.02), jar), &"", "over 6D's 200 g is fine now")
	# A jar under the scrape keeps all of it; a jar at the brim may still be stirred or poured from.
	check_eq(FeedLimits.check(_feed(3.0, none, 0.0), _jar(3.0)), &"", "a 3 g jar: the scrape is the jar")
	var brim: StarterState = _jar(SimConstants.BRIM_G)
	brim.peak_rise = 1.0
	check_eq(FeedLimits.check(_feed(SimConstants.BRIM_G, none, 0.0), brim), &"", "a full jar can be stirred")
	check_eq(FeedLimits.check(_feed(SimConstants.BRIM_G, none, 1.0), brim), GameAction.REASON_MASS,
		"but not added to")
	# The hooch: a pour-off lowers the jar, a stir-in keeps it.
	var hooched: StarterState = _jar(100.0, 0.5)
	check_eq(FeedLimits.hooch_g(hooched), 0.3 * 0.5 * 100.0, "hooch_g = HOOCH_MASS_FRAC x hooch x mass")
	check_eq(FeedLimits.jar_g(hooched, &"pour_off"), 85.0, "a pour-off lowers the jar")
	check_eq(FeedLimits.jar_g(hooched, &"stir_in"), 100.0, "a stir-in keeps it")
	check_eq(FeedLimits.check(_feed(3.0, none, 0.0), _jar(4.0, 1.0)), &"", "the scrape against the poured jar")


func test_every_6a_amount_and_6c_bound_passes_feed_limits() -> void:
	if not require(&"p6d_contracts"):
		return
	var bad: PackedStringArray = []
	# 6A's amounts (light 50/50/50, medium 30/60/60, hearty 14/70/70 at 100%, the same ratio through from_preset()
	# at the other presets) live on in old saves' last_feed, so "Do it for me" must still accept them.
	var ratios: Dictionary[StringName, float] = {&"light": 1.0, &"medium": 2.0, &"hearty": 5.0}
	for id: StringName in ratios:
		for h: StringName in FeedPlanner.HYDRATION_IDS:
			var a: FeedAction = FeedAction.from_preset(ratios[id], &"white_bread", FeedPlanner.HYDRATION_PRESETS[h])
			var why: StringName = FeedLimits.check(a, _jar(a.kept_g))
			if why != &"":
				bad.append("%s at %s: %s" % [id, h, why])
	# 6C's extremes: 5 g kept with 1:1:1 flour at 50%, 100 g kept with 100 g at 150%... all at most 200 g.
	for row: Array in [[5.0, 5.0, 2.5], [100.0, 40.0, 60.0], [40.0, 80.0, 80.0], [20.0, 100.0, 50.0]]:
		var a: FeedAction = _feed(row[0], {&"white_bread": row[1]}, row[2])
		if FeedLimits.check(a, _jar(a.kept_g)) != &"":
			bad.append(str(row))
	check(bad.is_empty(), "every 6A amount and 6C extreme passes:\n    " + "\n    ".join(bad))


## sim.py's usual_notes() (spec §22.7): at most one ratio note, then dry, stiff or runny from the fed copy. Both
## ends of the usual range are inclusive, and nothing is said before flour or water goes in.
func test_feed_limits_notes_are_usual_notes() -> void:
	if not require(&"p6d_contracts"):
		return
	check_eq(FeedLimits.NOTES, [&"small_feed", &"big_feed", &"dry", &"stiff", &"runny"],
		"sim.py's usual_notes() ids in display order")
	check_eq(FeedLimits.CHECK_TOL_G, 0.01, "check()'s tolerance (architecture §17.3)")
	var cases: Array[Array] = [
		# [kept, flours, water, notes]: the jar is 100 g at 100%, white_bread.
		[50.0, {&"white_bread": 2.0}, 2.0, [&"small_feed"]],
		[10.0, {&"white_bread": 120.0}, 0.0, [&"big_feed", &"dry"]],
		[50.0, {&"white_bread": 50.0}, 20.0, []],
		[50.0, {&"white_bread": 50.0}, 10.0, [&"stiff"]],
		[50.0, {&"white_bread": 500.0}, 500.0, []],
		[50.0, {&"white_bread": 50.0}, 68.75, []],
		[50.0, {&"white_bread": 50.0}, 69.0, [&"runny"]],
		[50.0, {}, 100.0, [&"runny"]],
		[30.0, {}, 0.0, []],
		[50.0, {&"white_bread": 25.0, &"rye": 25.0}, 0.0, [&"stiff"]],
	]
	for c: Array in cases:
		var flours: Dictionary[StringName, float] = {}
		flours.assign(c[1])
		var want: Array[StringName] = []
		want.assign(c[3])
		check_eq(FeedLimits.notes(_jar(100.0), _feed(c[0], flours, c[2])), want, "%s" % [c.slice(0, 3)])


## QA-P6-51: a pour-out scales every part by a float, so a 150 g jar poured to 50 g keeps 50.00000000000001 g and
## one poured to 10 g keeps 9.999999999999998 g. The usual range's edges stay inclusive within USUAL_EPS (spec
## §22.7, FREE['usual_eps']), for the ratio and the hydration alike, and a real step past an edge still notes.
func test_qa_p6_51_the_usual_edges_hold_after_a_pour_out() -> void:
	if not require(&"p6d_contracts"):
		return
	check_eq(SimConstants.USUAL_EPS, 1e-9, "FREE['usual_eps'], agreed with sim.py")
	var cases: Array[Array] = [
		# [grams poured out of 150 g, flour, water, notes, tag]: the jar is 150 g at 100%, white_bread.
		[100.0, 50.0, 50.0, [], "1:1 at 100%"],
		[140.0, 100.0, 80.0, [], "1:10 at 81%"],
		[100.0, 75.0, 35.0, [], "1:1.5 at 60%"],
		[100.0, 55.0, 75.0, [], "1:1.1 at 125%"],
		[100.0, 49.9, 50.0, [&"small_feed"], "1:0.998, a real step under 1:1"],
		[140.0, 100.1, 80.0, [&"big_feed"], "1:10.01, a real step over 1:10"],
		[100.0, 75.0, 34.9, [&"stiff"], "59.95%, a real step under 60%"],
		[100.0, 55.0, 75.1, [&"runny"], "125.1%, a real step over 125%"],
	]
	for c: Array in cases:
		var tag: String = c[4]
		var d := JarDraft.new()
		d.jar_g = 150.0
		d.culture_hydration_pct = 100.0
		d.kept_g = 150.0
		d.lid_off = true
		d.bags = [&"white_bread"]
		d.state_at_open = _jar(150.0)
		d.pour_out(float(c[0]))
		d.pour_flour(float(c[1]))
		d.pour_water(float(c[2]))
		var want: Array[StringName] = []
		want.assign(c[3])
		check_eq(d.notes(), want, "%s (kept %.17f g, hydration %.17f%%)" % [tag, d.kept_g, d.hydration_pct()])
	# sim.py V36's edge tolerance cases (cff6510), on MATURE: [kept, white_bread, water, notes, why].
	var v36: Array[Array] = [
		[50.00000000000001, 50.0, 50.0, [], "ratio 0.9999999999999999"],
		[9.999999999999998, 100.0, 80.0, [], "ratio 10.000000000000002"],
		[9.99999999999998, 10.0, 4.0, [], "hydration 59.99999999999998%"],
		[9.99999999999998, 10.0, 13.75, [], "hydration 125.00000000000003%"],
		[5.0, 4.999, 4.999, [&"small_feed"], "a 0.001 g step under 1:1"],
		[10.0, 100.01, 80.0, [&"big_feed"], "a 0.01 g step over 1:10"],
		[10.0, 100.0 + 1e-7, 80.0, [&"big_feed"], "ratio 10 + 1e-8, past eps"],
	]
	for c: Array in v36:
		var flours: Dictionary[StringName, float] = {&"white_bread": float(c[1])}
		var want: Array[StringName] = []
		want.assign(c[3])
		check_eq(FeedLimits.notes(SimFixtures.mature(), _feed(float(c[0]), flours, float(c[2]))), want,
			"V36 edge tolerance, %s" % c[4])


func test_hf16_repeat_first_feed_and_hooch_choice() -> void:
	if not require(&"p6d_contracts"):
		return
	var r: FeedRecipe = FeedRecipe.builtin()
	check_eq(_gram_row(r.repeat(null, 150.0, 200.0, 5.0)), [50.0, {"white_bread": 50.0}, 50.0, &"pour_off"],
		"the first feed: 50 g kept, 50 g white_bread, 50 g water, pour off")
	check_eq(_gram_row(r.repeat(null, 50.0, 200.0, 5.0)), [50.0, {"white_bread": 50.0}, 50.0, &"pour_off"],
		"a new starter's 50 g jar")
	var last: FeedAction = _feed(30.0, {&"whole_wheat": 60.0}, 60.0, &"stir_in")
	check_eq(_gram_row(r.repeat(last, 150.0, 200.0, 5.0)), [30.0, {"whole_wheat": 60.0}, 60.0, &"stir_in"],
		"exactly last time's grams and hooch choice")
	check(r.repeat(last, 150.0, 200.0, 5.0) != last, "a new action, never last itself")
	check_eq(last.kept_g, 30.0, "last is left as it was")


func test_hf16_keep_larger_than_the_jar() -> void:
	if not require(&"p6d_contracts"):
		return
	var r: FeedRecipe = FeedRecipe.builtin()
	var last: FeedAction = _feed(50.0, {&"whole_wheat": 100.0}, 100.0)
	check_eq(_gram_row(r.repeat(last, 30.0, 200.0, 5.0)), [30.0, {"whole_wheat": 60.0}, 60.0, &"pour_off"],
		"keep all 30 g and scale flour and water by 30 / 50")
	var odd: FeedAction = r.repeat(_feed(50.0, {&"white_bread": 50.0}, 50.0), 47.6, 200.0, 5.0)
	check_eq(_gram_row(odd), [47.6, {"white_bread": 48.0}, 48.0, &"pour_off"],
		"keep-all stays the jar's exact grams, so nothing is poured out; flour and water round")


func test_hf16_over_capacity_and_whole_grams() -> void:
	if not require(&"p6d_contracts"):
		return
	var r: FeedRecipe = FeedRecipe.builtin()
	var big: FeedAction = r.repeat(_feed(100.0, {&"white_bread": 100.0}, 100.0), 150.0, 200.0, 5.0)
	check_eq(_gram_row(big), [67.0, {"white_bread": 67.0}, 66.0, &"pour_off"],
		"300 g scaled to 200 g: 66.67 rounds to 67 each, and the extra gram comes off the water")
	check_eq(big.mass_after_g(), 200.0, "never past capacity")
	check_eq(_gram_row(r.repeat(_feed(33.3, {&"white_bread": 66.6}, 66.6), 100.0, 200.0, 5.0)),
		[33.0, {"white_bread": 67.0}, 67.0, &"pour_off"], "whole grams")
	check_eq(_gram_row(r.repeat(_feed(12.5, {&"white_bread": 24.5}, 30.5), 100.0, 200.0, 5.0)),
		[13.0, {"white_bread": 25.0}, 31.0, &"pour_off"], "half a gram rounds away from zero")
	# Water first, then the largest flour, never under 1 g, then the keep.
	var tight: FeedAction = r.repeat(_feed(10.0, {&"rye": 1.0, &"spelt": 1.0}, 0.0), 10.0, 11.0, 5.0)
	check_eq(_gram_row(tight), [9.0, {"rye": 1.0, "spelt": 1.0}, 0.0, &"pour_off"],
		"no water to take from and the flours at 1 g: the keep gives the gram")


func test_hf16_one_gram_per_flour_the_scrape_and_unknown_ids() -> void:
	if not require(&"p6d_contracts"):
		return
	var r: FeedRecipe = FeedRecipe.builtin()
	var blend: FeedAction = r.repeat(_feed(50.0, {&"white_bread": 50.0, &"rye": 0.3}, 50.0), 150.0, 200.0, 5.0)
	check_eq(blend.flour_g.get(&"rye", 0.0), 1.0, "a flour in the recipe keeps at least 1 g")
	check_eq(_gram_row(r.repeat(_feed(2.0, {&"white_bread": 10.0}, 10.0), 100.0, 200.0, 5.0)),
		[5.0, {"white_bread": 10.0}, 10.0, &"pour_off"], "the keep is at least the 5 g scrape")
	check_eq(_gram_row(r.repeat(null, 3.0, 200.0, 5.0)), [3.0, {"white_bread": 3.0}, 3.0, &"pour_off"],
		"a 3 g jar: keep all of it, under the scrape")
	var odd: Dictionary[StringName, float] = {&"barley": 20.0, &"white_bread": 30.0, &"rye": 0.0}
	check_eq(_gram_row(r.repeat(_feed(50.0, odd, 50.0), 150.0, 200.0, 5.0)),
		[50.0, {"white_bread": 50.0}, 50.0, &"pour_off"], "an unknown id's grams go to white_bread; 0 g drops")


func test_hf16_repeat_holds_its_rules_on_a_seeded_sweep() -> void:
	if not require(&"p6d_contracts"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var r: FeedRecipe = FeedRecipe.builtin()
	var bad: PackedStringArray = []
	for i: int in 3000:
		var flours: Dictionary[StringName, float] = {}
		for id: StringName in SimConstants.FLOUR_IDS:
			if rng.randf() < 0.5:
				flours[id] = rng.randf_range(0.1, 120.0)
		if flours.is_empty():
			flours[&"white_bread"] = rng.randf_range(0.1, 120.0)
		var last: FeedAction = _feed(rng.randf_range(0.5, 150.0), flours, rng.randf_range(0.0, 150.0),
			&"stir_in" if rng.randf() < 0.3 else &"pour_off")
		var avail: float = rng.randf_range(0.5, 220.0)
		var cap: float = SimConstants.JAR_CAPACITY_G
		var a: FeedAction = r.repeat(last if rng.randf() < 0.9 else null, avail, cap, SimConstants.SCRAPE_G)
		var why: PackedStringArray = []
		if a.mass_after_g() > cap + 1e-9:
			why.append("total %.4f over %.0f" % [a.mass_after_g(), cap])
		if a.kept_g > avail + 1e-9 or a.kept_g < minf(SimConstants.SCRAPE_G, avail) - 1e-9:
			why.append("keep %.4f outside min(scrape, %.4f)..avail" % [a.kept_g, avail])
		if a.kept_g != avail and a.kept_g != roundf(a.kept_g):
			why.append("keep %.4f isn't whole or the whole jar" % a.kept_g)
		if a.water_g != roundf(a.water_g) or a.water_g < 0.0:
			why.append("water %.4f" % a.water_g)
		if a.flour_g.is_empty():
			why.append("no flour")
		for id: StringName in a.flour_g:
			if a.flour_g[id] != roundf(a.flour_g[id]) or a.flour_g[id] < 1.0 or not SimConstants.FLOURS.has(id):
				why.append("%s %.4f" % [id, a.flour_g[id]])
		if FeedLimits.check(a, _jar(avail)) != &"":
			why.append("FeedLimits refuses it: %s" % FeedLimits.check(a, _jar(avail)))
		if not why.is_empty():
			bad.append("#%d %s avail %.3f: %s" % [i, str(_gram_row(last)), avail, "; ".join(why)])
	check(bad.is_empty(), "%d of 3000 break a rule:\n    %s" % [bad.size(), "\n    ".join(bad.slice(0, 8))])


func test_feed_recipe_from_dict_refuses_a_bad_file() -> void:
	if not require(&"p6d_contracts"):
		return
	var good: Dictionary = FeedRecipe.builtin().to_dict()
	var r: FeedRecipe = FeedRecipe.from_dict(good)
	if check(r != null, "builtin() round-trips through to_dict() and from_dict()"):
		check_eq(r.to_dict(), good, "field by field")
	var cases: Dictionary[String, Dictionary] = {
		"a wrong version": {"version": 2},
		"no first_feed": {"first_feed": "light"},
		"a zero ratio": {"routine_big_ratio": 0},
		"a text ratio": {"routine_big_ratio": "3.2"},
		"an unknown flour": {"first_feed": {"kept_g": 50, "flour_g": {"cake": 50}, "water_g": 50,
			"hooch_choice": "pour_off"}},
		"no flour": {"first_feed": {"kept_g": 50, "flour_g": {}, "water_g": 50, "hooch_choice": "pour_off"}},
		"a keep larger than a new jar": {"first_feed": {"kept_g": 60, "flour_g": {"white_bread": 50},
			"water_g": 50, "hooch_choice": "pour_off"}},
		"over capacity": {"first_feed": {"kept_g": 50, "flour_g": {"white_bread": 700}, "water_g": 60,
			"hooch_choice": "pour_off"}},
		"an unknown hooch choice": {"first_feed": {"kept_g": 50, "flour_g": {"white_bread": 50}, "water_g": 50,
			"hooch_choice": "keep"}},
		"negative water": {"first_feed": {"kept_g": 50, "flour_g": {"white_bread": 50}, "water_g": -1,
			"hooch_choice": "pour_off"}},
	}
	for label: String in cases:
		var d: Dictionary = good.duplicate(true)
		d.merge(cases[label], true)
		check(FeedRecipe.from_dict(d) == null, "refused: %s" % label)


# ------------------------------------------------------------------ JarDraft's reads (architecture §17.2)
## A jar of 100 g at 100% opened, 40 g poured out, 40 g white_bread and 20 g rye added, 50 g water, part loose.
func _draft() -> JarDraft:
	var d := JarDraft.new()
	d.jar_g = 100.0
	d.culture_hydration_pct = 100.0
	d.kept_g = 60.0
	d.flours_g = {&"white_bread": 40.0, &"rye": 20.0}
	d.water_g = 50.0
	d.loose_flours_g = {&"white_bread": 10.0}
	d.loose_water_g = 5.0
	d.poured = true
	d.bags = [&"white_bread", &"whole_wheat", &"rye", &"spelt"]
	d.state_at_open = _jar(100.0)
	return d


func test_jar_draft_reads_are_exact_arithmetic() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _draft()
	check_eq(d.total_g(), 170.0, "kept, flours and water")
	check_eq(d.room_g(), SimConstants.BRIM_G - 170.0, "BRIM_G less the total (Phase 8 wave 1)")
	check_eq(d.flour_total_g(), 60.0, "both flours")
	check_eq(d.loose_g(), 15.0, "loose flour and water")
	check_eq(d.mixed_k(), 1.0 - 15.0 / 110.0, "the stirred share of what was added")
	check_eq(d.ratio_parts(), PackedFloat64Array([1.0, 1.0, 50.0 / 60.0]), "[1, flour / kept, water / kept]")
	check_eq(d.shares(), {&"white_bread": 40.0 / 60.0, &"rye": 20.0 / 60.0}, "each flour's share")
	check(d.body_changed(), "a pour-out changed the body")
	check_eq(d.commit_kind(), JarDraft.COMMIT_FEED, "flour went in: a feed")
	var a: FeedAction = d.to_action()
	check_eq(_gram_row(a), [60.0, {"white_bread": 40.0, "rye": 20.0}, 50.0, &"pour_off"], "exact grams")
	a.flour_g[&"spelt"] = 1.0
	check(not d.flours_g.has(&"spelt"), "the action's flour map is a copy")
	var full := JarDraft.new()
	full.jar_g = SimConstants.BRIM_G + 50.0
	full.kept_g = SimConstants.BRIM_G + 50.0
	check_eq(full.room_g(), 0.0, "never a negative room")
	check_eq(full.mixed_k(), 1.0, "nothing added: all mixed")
	check(full.shares().is_empty(), "no flour, no shares")


func test_jar_draft_commit_kinds_and_hooch_choice() -> void:
	if not require(&"p6d_contracts"):
		return
	var d := JarDraft.new()
	d.jar_g = 80.0
	d.kept_g = 80.0
	check_eq(d.commit_kind(), JarDraft.COMMIT_NONE, "nothing changed")
	check(d.to_action() == null, "no action for none")
	d.stirred = true
	check_eq(d.commit_kind(), JarDraft.COMMIT_ADJUST, "a stir alone is an adjust")
	check_eq(_gram_row(d.to_action()), [80.0, {}, 0.0, &"pour_off"], "the whole jar, no flour, no water")
	d.stirred = false
	d.water_g = 10.0
	check_eq(d.commit_kind(), JarDraft.COMMIT_ADJUST, "water alone is an adjust")
	d.water_g = 0.0
	d.poured = true
	d.kept_g = 30.0
	check_eq(d.commit_kind(), JarDraft.COMMIT_ADJUST, "a pour-out alone is an adjust")
	check_eq(d.to_action().kept_g, 30.0, "a smaller keep, nothing added")
	var want: Dictionary[StringName, StringName] = {
		JarDraft.HOOCH_NONE: &"pour_off", JarDraft.HOOCH_POURED: &"pour_off",
		JarDraft.HOOCH_STIRRED: &"stir_in", JarDraft.HOOCH_ON_TOP: &"stir_in",
	}
	for st: StringName in want:
		d.hooch_state = st
		check_eq(d.to_action().hooch_choice, want[st], "hooch %s gives %s" % [st, want[st]])


## data-models §4.3: hydration_pct() equals the culture_hydration Sim.feed() stores for to_action(), spec §22's
## 0.001 g floor included.
func test_jar_draft_hydration_equals_sim_feed() -> void:
	if not require(&"p6d_contracts"):
		return
	var cases: Array[Array] = [
		# [culture %, hooch, hooch_state, kept, flours, water]
		[100.0, 0.0, JarDraft.HOOCH_NONE, 60.0, {&"white_bread": 40.0, &"rye": 20.0}, 50.0],
		[100.0, 0.0, JarDraft.HOOCH_NONE, 50.0, {&"white_bread": 50.0}, 50.0],
		[65.0, 0.0, JarDraft.HOOCH_NONE, 20.0, {&"whole_wheat": 100.0}, 40.0],
		[140.0, 0.4, JarDraft.HOOCH_ON_TOP, 100.0, {&"spelt": 30.0}, 60.0],
		[100.0, 0.6, JarDraft.HOOCH_STIRRED, 90.0, {}, 0.0],
		[100.0, 0.6, JarDraft.HOOCH_POURED, 40.0, {&"white_bread": 10.0}, 0.0],
		[80.0, 0.0, JarDraft.HOOCH_NONE, 10.0, {}, 90.0],
	]
	for c: Array in cases:
		var s: StarterState = _jar(100.0, c[1], c[0])
		var d := JarDraft.new()
		d.jar_g = s.mass_g
		d.culture_hydration_pct = s.culture_hydration
		d.hooch_state = c[2]
		d.hooch_g = FeedLimits.hooch_g(s) if c[2] != JarDraft.HOOCH_NONE else 0.0
		d.kept_g = c[3]
		var flours: Dictionary[StringName, float] = {}
		flours.assign(c[4])
		d.flours_g = flours
		d.water_g = c[5]
		d.stirred = true
		d.state_at_open = s.copy()
		var a: FeedAction = d.to_action()
		var fed: StarterState = s.copy()
		Sim.feed(fed, a.kept_g, a.flour_g, a.water_g, 0.5, a.hooch_choice == &"stir_in")
		check_close(d.hydration_pct(), fed.culture_hydration, HYD_TOL, HYD_TOL, "case %s" % str(c))
		d.state_at_open = null
		check_close(d.hydration_pct(), fed.culture_hydration, HYD_TOL, HYD_TOL, "case %s from hooch_g" % str(c))


func test_jar_draft_copy_is_deep() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _draft()
	d.plan = _feed(50.0, {&"white_bread": 50.0}, 50.0)
	d.reason_key = &""
	var c: JarDraft = d.copy()
	for f: String in ["jar_g", "culture_hydration_pct", "hooch_g", "hooch_state", "kept_g", "flours_g", "water_g",
			"loose_flours_g", "loose_water_g", "stirred", "poured", "bag", "bags", "lid_off", "was_opened", "band_k",
			"last_limit", "reason_key"]:
		check_eq(c.get(f), d.get(f), "copy() carries %s" % f)
	check_eq(c.plan.to_dict(), d.plan.to_dict(), "and the plan")
	check_eq(c.state_at_open.mass_g, d.state_at_open.mass_g, "and the opening state")
	c.flours_g[&"spelt"] = 1.0
	c.loose_flours_g[&"rye"] = 1.0
	c.bags.clear()
	c.plan.kept_g = 1.0
	c.state_at_open.mass_g = 1.0
	check(not d.flours_g.has(&"spelt") and not d.loose_flours_g.has(&"rye"), "its maps are its own")
	check(d.bags.size() == 4 and d.plan.kept_g == 50.0 and d.state_at_open.mass_g == 100.0, "and its objects")


func test_jar_draft_survives_resume_is_the_10_minute_rule() -> void:
	if not require(&"p6d_contracts"):
		return
	check(JarDraft.survives_resume(null), "no time away")
	for row: Array in [[599, false, true], [600, false, false], [30, true, false]]:
		var r := CatchUpResult.new()
		r.from_unix = 1000
		r.to_unix = 1000 + int(row[0])
		r.reanchored = row[1]
		check_eq(JarDraft.survives_resume(r), row[2], "%d s away, reanchored %s" % [row[0], row[1]])


# ------------------------------------------------------------------ VisualMapper.during_jar() (§17.5)
## The fuller during_jar() tests (HF-04, the loose layers) are in test_phase6d_looks.gd.
func test_during_jar_shows_the_live_jar_before_anything_changes() -> void:
	if not require(&"p6d_contracts"):
		return
	var env := EnvironmentState.new()
	var s: StarterState = SimFixtures.mature()
	var plain: Dictionary = VisualMapper.from_state(s, env).to_dict()
	check_eq(VisualMapper.during_jar(s, env, null).to_dict(), plain, "no draft")
	var refused := JarDraft.new()
	refused.reason_key = GameAction.REASON_MOLDY
	check_eq(VisualMapper.during_jar(s, env, refused).to_dict(), plain, "a refused draft")
	var fresh := JarDraft.new()
	fresh.jar_g = s.mass_g
	fresh.kept_g = s.mass_g
	var live: Dictionary = VisualMapper.during_jar(s, env, fresh).to_dict()
	check_eq([live.get("feed_active"), live.get("feed_mix")], [true, 1.0], "the counter is open, nothing loose")
	live["feed_active"] = plain.get("feed_active")
	live["feed_mix"] = plain.get("feed_mix")
	check_eq(live, plain, "and otherwise the jar as it is (§17.5)")
