extends TestCase
## Phase 6D core, pure side (p6d_core): progression §5's change rule and the 3.2 split, mechanics §16.4's ratio
## text and shares, spec §14's dry_crumb, watery and crumbly with game-copy §6's keys, D-119's copy cause, the
## crumb's smell meaning, and an adjust firing no feed rule. Owner: T1.


static func _feed(kept: float, flours: Dictionary, water: float) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	for id: Variant in flours:
		a.flour_g[StringName(str(id))] = float(flours[id])
	a.water_g = water
	return a


static func _crumb() -> StarterState:
	var s: StarterState = SimFixtures.mature()
	Sim.feed(s, 50.0, {&"white_bread": 100.0}, 0.0, 0.5, false)  # V37: 20%
	return s


static func _hyd(h: float) -> StarterState:
	var s: StarterState = SimFixtures.mature()
	s.culture_hydration = h
	return s


func test_the_change_rule() -> void:
	if not require(&"p6d_core"):
		return
	var base: FeedAction = _feed(50.0, {&"white_bread": 50.0}, 50.0)
	var cases: Array[Array] = [
		[null, base, false, "no last feed"],
		[base, _feed(50.0, {}, 30.0), false, "an adjust counts for nothing"],
		[base, _feed(50.0, {&"white_bread": 55.0}, 55.0), false, "a pour 10% off"],
		[base, _feed(25.0, {&"white_bread": 50.0}, 50.0), true, "1:1 to 1:2"],
		[base, _feed(50.0, {&"white_bread": 75.0}, 75.0), false, "exactly 1.5 times is not over"],
		[base, _feed(50.0, {&"white_bread": 76.0}, 76.0), true, "over 1.5 times"],
		[base, _feed(75.0, {&"white_bread": 50.0}, 50.0), false, "exactly 2/3 is not under"],
		[base, _feed(50.0, {&"white_bread": 50.0}, 57.0), false, "14 points"],
		[base, _feed(50.0, {&"white_bread": 50.0}, 57.5), true, "15 points"],
		[base, _feed(50.0, {&"white_bread": 50.0}, 42.5), true, "15 points down"],
		[base, _feed(50.0, {&"white_bread": 37.5, &"rye": 12.5}, 50.0), true, "a 25% rye share starts"],
		[base, _feed(50.0, {&"white_bread": 38.0, &"rye": 12.0}, 50.0), false, "24%"],
		[base, _feed(50.0, {&"whole_wheat": 50.0}, 50.0), true, "another main flour"],
	]
	for c: Array in cases:
		var last: FeedAction = c[0]
		var feed: FeedAction = c[1]
		check_eq(Traits.feed_changed(last, feed), c[2], c[3])


func test_energetic_under_and_patient_at_3_2() -> void:
	if not require(&"p6d_core"):
		return
	var busy := DailyBucket.new()
	busy.feeds = 2
	busy.ratio_sum = 2.0 * 3.19
	var slow := DailyBucket.new()
	slow.feeds = 1
	slow.ratio_sum = 3.2
	var days: Array[DailyBucket] = [busy, slow]
	var sc: Dictionary[StringName, float] = Traits.scores(days)
	check_eq(sc[&"energetic"], 1.0 / Traits.BUSY_DAYS, "a day of two feeds at 3.19 is busy")
	check_eq(sc[&"patient"], 0.5 / Traits.SLOW_SHARE, "one feed at 3.2 is slow")
	check_eq(Traits.ROUTINE_RATIO, FeedRecipe.builtin().routine_big_ratio, "pinned equal to routine_big_ratio")


func test_ratio_text_and_shares() -> void:
	if not require(&"p6d_core"):
		return
	var texts: Array[Array] = [
		[50.0, 100.0, 100.0, "1:2:2"], [100.0, 50.0, 50.0, "1:0.5:0.5"], [5.0, 95.0, 100.0, "1:19:20"],
		[100.0, 4.0, 200.0, "1:<0.1:2"], [20.0, 47.0, 48.0, "1:2.4:2.4"], [10.0, 99.6, 0.0, "1:10:0"],
	]
	for t: Array in texts:
		check_eq(_feed(t[0], {&"white_bread": t[1]}, t[2]).ratio_text_free(), t[3], t[3])
	var shares: Array[Array] = [
		[{&"white_bread": 35.0, &"rye": 15.0}, [[70, &"white_bread"], [30, &"rye"]]],
		[{&"white_bread": 1.0, &"rye": 1.0, &"spelt": 1.0}, [[34, &"white_bread"], [33, &"rye"], [33, &"spelt"]]],
		[{&"white_bread": 199.0, &"rye": 0.5}, [[99, &"white_bread"], [1, &"rye"]]],
		[{&"spelt": 12.0}, [[100, &"spelt"]]],
		[{}, []],
	]
	for row: Array in shares:
		var flours: Dictionary = row[0]
		var got: Array[Array] = FeedAction.share_pcts(flours)
		check_eq(got, row[1], str(flours))
		var sum: int = 0
		for r: Array in got:
			sum += int(r[0])
		check(got.is_empty() or sum == 100, "sums to 100")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6116
	for i: int in 500:
		var m: Dictionary = {}
		for id: StringName in SimConstants.FLOUR_IDS:
			if rng.randf() < 0.6:
				m[id] = rng.randf() * 120.0 + 0.01
		var got: Array[Array] = FeedAction.share_pcts(m)
		var sum: int = 0
		for r: Array in got:
			sum += int(r[0])
			if int(r[0]) < 1:
				fail("a flour present under 1%%: %s" % str(m))
		if not got.is_empty() and sum != 100:
			fail("shares %s sum to %d" % [str(got), sum])


func test_a_crumb_reads_as_a_crumb_in_every_state() -> void:
	if not require(&"p6d_core"):
		return
	var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
	var fridge: EnvironmentState = EnvironmentState.at_location(&"fridge")
	var c: StarterState = _crumb()
	check(Sim.is_crumb(c), "V37's crumb")
	var d: DerivedState = StateDeriver.derive(c, counter)
	check_eq([d.state, d.dormant_cause, StateDeriver.copy_cause(c, d)], [&"dormant", &"dry", &"dry"], "dormant dry")
	var cold: StarterState = c.copy()
	cold.temp_c = 4.0
	var dc: DerivedState = StateDeriver.derive(cold, fridge)
	check_eq([dc.dormant_cause, StateDeriver.copy_cause(cold, dc)], [&"cold", &"dry"], "fridge: cold cause, dry copy")
	check_eq(StarterSnapshot.make(cold, dc, fridge).dormant_cause, &"dry", "the status reads STATUS_DORMANT_DRY_*")
	check_eq(Keys.status_word(&"dormant", StateDeriver.copy_cause(cold, dc)), &"STATUS_DORMANT_DRY_WORD", "the word")
	for env: EnvironmentState in [counter, fridge]:
		var s: StarterState = c if env == counter else cold
		var want: Dictionary = {
			&"consistency": ["INSPECT_CONSISTENCY_DRY_CRUMB_OBS", "INSPECT_CONSISTENCY_DORMANT_MEAN_DRY", &"dry_crumb"],
			&"surface": ["INSPECT_SURFACE_CRUMBLY_OBS", "INSPECT_SURFACE_DORMANT_MEAN_DRY", &"crumbly"],
			&"bubbles": ["INSPECT_BUBBLES_CRUMB_OBS", "INSPECT_BUBBLES_DORMANT_MEAN_DRY", &"none"],
			&"height": ["INSPECT_HEIGHT_CRUMB_OBS", "INSPECT_HEIGHT_DORMANT_MEAN_DRY", &"at_mark"],
		}
		for kind: StringName in want:
			var r: InspectionReadout = Inspection.read(s, env, kind)
			var w: Array = want[kind]
			check_eq([String(r.text_key), String(r.meaning_key), r.observations[0]], w,
				"%s %s" % [env.location, kind])
	var sick: StarterState = c.copy()
	sick.mold_risk = 0.6
	var r2: InspectionReadout = Inspection.read(sick, counter, &"consistency")
	check_eq([String(r2.text_key), String(r2.meaning_key)],
		["INSPECT_CONSISTENCY_DRY_CRUMB_OBS", "INSPECT_CONSISTENCY_UNHEALTHY_MEAN"], "unhealthy keeps its warning")
	var moldy: StarterState = c.copy()
	moldy.moldy = true
	check_eq(Inspection.read(moldy, counter, &"surface").observations[0], &"fuzzy_spots", "mold always wins")
	var smell: SmellReadout = SmellModel.read(c, counter)
	check(smell.crumb, "the smell knows it's a crumb")
	if smell.primary != &"" and smell.primary != &"musty":
		check_eq(smell.meaning_key, &"SMELL_DRY_MEANING", "a crumb's smell meaning")


func test_watery_reads_after_slack_soupy() -> void:
	if not require(&"p6d_core"):
		return
	var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
	var s: StarterState = SimFixtures.mature()
	Sim.feed(s, 50.0, {&"white_bread": 50.0}, 200.0, 0.5, false)  # 300%
	var r: InspectionReadout = Inspection.read(s, counter, &"consistency")
	check_eq([r.observations[0], String(r.text_key), String(r.meaning_key)],
		[&"watery", "INSPECT_CONSISTENCY_WATERY_OBS", "INSPECT_CONSISTENCY_WATERY_MEAN"], "a 300% feed")
	var under: StarterState = SimFixtures.mature()
	Sim.feed(under, 50.0, {&"white_bread": 50.0}, 100.0, 0.5, false)
	check(Inspection.read(under, counter, &"consistency").observations[0] != &"watery", "200% is not watery")
	var sour: StarterState = s.copy()
	sour.acid = 0.9
	sour.starved_h = 30.0
	var d: DerivedState = StateDeriver.derive(sour, counter)
	if d.state == &"dormant" or d.rise_phase == &"hungry":
		check_eq(Inspection.read(sour, counter, &"consistency").observations[0], &"slack_soupy",
			"hungry and sour stays slack_soupy")


func test_an_adjust_fires_no_feed_rule() -> void:
	if not require(&"p6d_core"):
		return
	var adjust: FeedAction = _feed(40.0, {}, 0.0)
	check(not adjust.is_feed() and not GameAction.new().is_feed(), "is_feed() is false for an adjust and others")
	for path: String in ["res://src/sim/events/rules/rule_getting_stretchy.gd",
			"res://src/sim/events/rules/rule_fed_before_peak.gd", "res://src/sim/events/rules/rule_stage_toast.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		check(src.contains("ctx.last_action == null or not ctx.last_action.is_feed()"), path)
	var h := PlayerHistory.new()
	var s: StarterState = SimFixtures.mature()
	var d: DerivedState = StateDeriver.derive(s, EnvironmentState.at_location(&"counter"))
	h.record_action(adjust, s, d, null, s.copy())
	check_eq([h.real_feeds, h.last_feed.is_empty(), h.recent_feed_unix.size()], [0, true, 0], "no feed rule ran")
	var starved: StarterState = s.copy()
	starved.starved_h = 30.0
	var pinch: FeedAction = _feed(150.0, {&"white_bread": 2.0}, 2.0)
	var h2 := PlayerHistory.new()
	h2.record_action(pinch, starved, d, null, starved.copy())
	var comebacks: int = 0
	for b: DailyBucket in h2.daily:
		comebacks += b.comebacks
	check_eq([h2.real_feeds, comebacks], [1, 0], "a pinch is a feed, but no comeback (q under 1)")
