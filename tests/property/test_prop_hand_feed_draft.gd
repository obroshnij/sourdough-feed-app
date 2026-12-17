extends TestCase
## QA property tests on T1's FeedDraft (D-094, D-109, D-110; AC-42.1, AC-42.4, AC-42.5). Pure, no Session.
## - HF-A: random hand feeds (any jar, any hooch, fractional holds, back steps). Next is always reachable, and
##   whatever Next allows applies the grams the scale showed and passes FeedBounds.check().
## - HF-B: "Do it for me" on every gram step, for every built-in amount at every hydration preset and a sweep of
##   jars: it lands on target_g() exactly, Next is allowed there, and the feed passes check(). T3's QA driver
##   (HF-07b) presses it on every step, so a miss here is a `QA_HAND_FEED stuck at <step>` there.
## The draft is built as Session.begin_hand_feed() builds it (4494ac7). Requires T1's p6c_core.

const FLOUR: StringName = &"white_bread"
const JARS: Array[float] = [0.1, 0.5, 1.0, 3.3, 4.1, 4.5, 4.6, 5.0, 7.9, 10.0, 14.0, 20.0, 28.6, 32.0, 49.9, 50.0,
	50.4, 99.6, 100.0, 100.4, 104.6, 126.0, 150.0, 154.0, 200.0, 250.0, 400.0]
const HOOCH: Array[float] = [0.0, 0.05, 0.1, 0.5, 1.0]


func test_prop_hf_a_next_applies_the_shown_grams_and_check_accepts_them() -> void:
	if not require(&"p6c_core"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	var walks: int = seeds() * 20
	var bad: PackedStringArray = PackedStringArray()
	for i: int in walks:
		var s: StarterState = _state(_random_mass(rng), 0.0 if rng.randf() < 0.5 else rng.randf())
		var d: FeedDraft = _draft(s, null)
		var ctx: String = "walk %d: mass %.1f hooch %.2f" % [i, s.mass_g, s.hooch]
		if d.hooch_g > 0.0:
			d.step = FeedDraft.STEP_HOOCH
			if rng.randf() < 0.5:
				for p: int in rng.randi_range(1, 3):
					d.apply_input(FeedDraft.STEP_HOOCH, rng.randf_range(0.0, d.hooch_g))
			d.finish_hooch()
		d.step = FeedDraft.STEP_DISCARD
		for p: int in rng.randi_range(0, 4):
			d.apply_input(FeedDraft.STEP_DISCARD, rng.randf_range(0.1, 80.0))
		for p: int in 3:
			if d.can_advance() != &"":
				d.apply_input(FeedDraft.STEP_DISCARD, d.kept_g - SimConstants.HAND_KEPT_MAX)
		if d.can_advance() != &"":
			bad.append("%s: Discard never allows Next (%s, kept %.2f)" % [ctx, d.can_advance(), d.kept_g])
			continue
		d.step = FeedDraft.STEP_FLOUR
		for p: int in rng.randi_range(1, 4):
			d.apply_input(FeedDraft.STEP_FLOUR, rng.randf_range(0.1, 60.0))
		if not _settle_flour(d):
			bad.append("%s: Flour never allows Next (%s, flour %.2f)" % [ctx, d.can_advance(), d.flour_g])
			continue
		d.step = FeedDraft.STEP_WATER
		for p: int in rng.randi_range(0, 4):
			d.apply_input(FeedDraft.STEP_WATER, rng.randf_range(0.1, 90.0))
		if rng.randf() < 0.2 and d.back_step() == FeedDraft.STEP_FLOUR:
			d.step = FeedDraft.STEP_FLOUR
			d.apply_input(FeedDraft.STEP_FLOUR, rng.randf_range(0.1, 60.0))
			d.step = FeedDraft.STEP_WATER
		if not _settle_water(d):
			bad.append("%s: Water never allows Next (%s, kept %.2f flour %.2f water %.2f)" % [ctx, d.can_advance(),
				d.kept_g, d.flour_g, d.water_g])
			continue
		var why: String = _applied_problem(d, s)
		if why != "":
			bad.append("%s: %s" % [ctx, why])
	check(bad.is_empty(), "%d of %d walks: %s" % [bad.size(), walks, "; ".join(bad.slice(0, 5))])


func test_prop_hf_b_do_it_for_me_lands_on_its_target_and_next_follows() -> void:
	if not require(&"p6c_core"):
		return
	var table: FeedAmounts = FeedAmounts.builtin()
	var cases: int = 0
	var bad: PackedStringArray = PackedStringArray()
	for jar: float in JARS:
		for hooch: float in HOOCH:
			for id: StringName in table.ids():
				for h: StringName in FeedPlanner.HYDRATION_IDS:
					for pour: bool in [false, true]:
						cases += 1
						var s: StarterState = _state(jar, hooch)
						var target: FeedAction = table.action(id, FLOUR, FeedPlanner.HYDRATION_PRESETS[h], s.mass_g)
						var d: FeedDraft = _draft(s, target)
						var ctx: String = "jar %.1f hooch %.2f %s %s pour %s" % [jar, hooch, id, h, pour]
						if d.hooch_g > 0.0:
							d.step = FeedDraft.STEP_HOOCH
							if pour:
								d.apply_input(FeedDraft.STEP_HOOCH, d.hooch_g)
							d.finish_hooch()
						var miss: String = ""
						for step: StringName in [FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER]:
							d.step = step
							var t: int = d.target_g(step)
							# D-109: the plan's grams, half away from zero (34.8 g lands on 35). A built-in amount
							# is inside every bound; only the keep is cut to a lighter jar (all of it).
							var plan: float = minf(target.kept_g, d.available_g())
							if step == FeedDraft.STEP_FLOUR:
								plan = target.flour_total_g()
							elif step == FeedDraft.STEP_WATER:
								plan = target.water_g
							if t != roundi(plan):
								miss = "%s: target_g() is %d for the plan's %.2f g" % [step, t, plan]
								break
							_assist(d, step, t)
							if d.scale_g() != t or d.can_advance() != &"":
								miss = "%s: the scale shows %d for a target of %d, Next waits on '%s'" % [step,
									d.scale_g(), t, d.can_advance()]
								break
						if miss == "":
							miss = _applied_problem(d, s)
						if miss != "":
							bad.append("%s: %s" % [ctx, miss])
	check(cases == JARS.size() * HOOCH.size() * table.ids().size() * 3 * 2, "every case ran (%d)" % cases)
	check(bad.is_empty(), "%d of %d cases: %s" % [bad.size(), cases, "; ".join(bad.slice(0, 5))])


## What "Do it for me" does on a gram step: moves the reading to the target in one input.
func _assist(d: FeedDraft, step: StringName, target: int) -> void:
	match step:
		FeedDraft.STEP_DISCARD:
			d.apply_input(step, d.kept_g - float(target))
		FeedDraft.STEP_FLOUR:
			d.apply_input(step, float(target) - d.flour_g)
		FeedDraft.STEP_WATER:
			d.apply_input(step, float(target) - d.water_g)


## Adds flour until Next allows it, as a player would after a "needs at least" note. False if it never does.
func _settle_flour(d: FeedDraft) -> bool:
	for p: int in 3:
		if d.can_advance() == &"":
			return true
		d.apply_input(FeedDraft.STEP_FLOUR, float(d.bound_g(FeedDraft.NOTE_FLOUR_MIN)) - d.flour_g)
	return d.can_advance() == &""


## Adds water until Next allows it; when water is at its top and the total is still under 50 g, goes back to
## Flour (allowed until stirring) and adds flour. False if Next never allows it.
func _settle_water(d: FeedDraft) -> bool:
	for p: int in 6:
		var wait: StringName = d.can_advance()
		if wait == &"":
			return true
		if wait == FeedDraft.NOTE_WATER_MIN:
			d.apply_input(FeedDraft.STEP_WATER, float(d.bound_g(FeedDraft.NOTE_WATER_MIN)) - d.water_g)
		elif d.apply_input(FeedDraft.STEP_WATER, FeedBounds.TOTAL_MIN_G) <= 0.0:
			if d.back_step() != FeedDraft.STEP_FLOUR:
				return false
			d.step = FeedDraft.STEP_FLOUR
			d.apply_input(FeedDraft.STEP_FLOUR, FeedBounds.TOTAL_MIN_G)
			d.step = FeedDraft.STEP_WATER
	return d.can_advance() == &""


## "" when the feed Next allows is right, else what's wrong. Called on the Water step with Next allowed.
func _applied_problem(d: FeedDraft, s: StarterState) -> String:
	var a: FeedAction = d.to_action()
	var reason: StringName = FeedBounds.check(a, s)
	if reason != &"":
		return "check() refuses %s: kept %.3f flour %.3f water %.3f" % [reason, a.kept_g, a.flour_total_g(), a.water_g]
	if a.flour_total_g() != roundf(d.flour_g) or a.water_g != roundf(d.water_g):
		return "applies flour %.3f water %.3f, the scale showed %d and %d" % [a.flour_total_g(), a.water_g,
			roundi(d.flour_g), roundi(d.water_g)]
	var shown: float = roundf(d.kept_g)
	if a.kept_g > d.available_g() + 1e-9:
		return "keeps %.3f g of a %.3f g jar" % [a.kept_g, d.available_g()]
	if absf(a.kept_g - shown) > 0.5 + 1e-9:
		return "keeps %.3f g, the scale showed %d" % [a.kept_g, roundi(shown)]
	if a.kept_g != shown and not is_equal_approx(a.kept_g, d.available_g()):
		return "keeps %.3f g, not the shown %d nor the whole %.3f g jar" % [a.kept_g, roundi(shown), d.available_g()]
	if d.hooch_poured_g > 0.0 and a.hooch_choice != FeedDraft.HOOCH_POUR_OFF:
		return "poured %.2f g of hooch but applies %s" % [d.hooch_poured_g, a.hooch_choice]
	d.step = FeedDraft.STEP_STIR
	var total: int = d.scale_g()
	d.step = FeedDraft.STEP_WATER
	if total < roundi(FeedBounds.TOTAL_MIN_G) or total > roundi(SimConstants.HAND_TOTAL_MAX):
		return "the scale's total is %d g" % total
	return ""


func _state(mass: float, hooch: float) -> StarterState:
	var s := StarterState.new()
	s.mass_g = mass
	s.hooch = hooch
	return s


## As Session.begin_hand_feed() builds it (4494ac7): the jar, hooch stirred in until any pours, keep all.
func _draft(s: StarterState, target: FeedAction) -> FeedDraft:
	var d := FeedDraft.new()
	d.flour_id = FLOUR
	d.jar_g = s.mass_g
	if s.hooch >= CatchUp.HOOCH_VISIBLE:
		d.hooch_g = FeedBounds.hooch_g(s)
		d.hooch_choice = FeedDraft.HOOCH_STIR_IN
	d.kept_g = d.available_g()
	d.target = target
	return d


func _random_mass(rng: RandomNumberGenerator) -> float:
	var r: float = rng.randf()
	if r < 0.3:
		return snappedf(rng.randf_range(0.1, 10.0), 0.1)
	if r < 0.7:
		return snappedf(rng.randf_range(10.0, 220.0), 0.1)
	return float(rng.randi_range(1, 400))
