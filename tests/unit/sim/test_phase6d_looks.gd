extends TestCase
## Phase 6D looks (art §24.7.2, D-116, D-118; AC-42.29): VisualMapper's crumb and liquid terms against art's
## looks_6d.json at 58c6148 (copied to looks_6d_58c6148.json), and during_jar() (architecture §17.5, HF-04).
## Owner: T1.

const LOOKS_PATH: String = "res://tests/unit/sim/looks_6d_58c6148.json"
const TOL: float = 1e-6
## Phase 8 wave 1: how far the table's level may sit above art's 0.2 mm per g in the straight body (the floor
## fillet lifts it by about 0.37 mm; JarFill.CLASSIC_JAR_M).
const LEVEL_FILLET_M: float = 0.0005
## Every field art's rows carry but `crack`: art's port leaves rye's cracked top out, T1's mapper keeps it.
const FIELDS: Array[StringName] = [&"level_m", &"rise", &"dome", &"activity", &"bubble_density", &"bubble_size",
	&"peak_line", &"streak_amount", &"lumps", &"hooch_depth", &"surface_dryness", &"dullness", &"sheen", &"fleck",
	&"mold", &"big_bubble", &"crumb", &"liquid"]
const W: StringName = &"white_bread"


## looks_6d.py's scenarios: [kept, {flour: g}, water, hours (-1 for the row's peak_h), mold (-1 to leave it)].
func _scenarios() -> Dictionary:
	var crumb_35: float = 25.0 / 0.35 - 25.0
	var crumb_29: float = 25.0 / 0.29 - 25.0
	var out: Dictionary = {
		"crumb_35": [50.0, {W: crumb_35}, 0.0, 2.0, -1.0],
		"crumb_29": [50.0, {W: crumb_29}, 0.0, 2.0, -1.0],
		"crumb_20": [50.0, {W: 100.0}, 0.0, 2.0, -1.0],
		"crumb_flour_only": [5.0, {W: 120.0}, 0.0, 2.0, -1.0],
		"crumb_20_rye": [50.0, {&"rye": 100.0}, 0.0, 2.0, -1.0],
		"crumb_20_ww": [50.0, {&"whole_wheat": 100.0}, 0.0, 2.0, -1.0],
		"crumb_20_watch": [50.0, {W: 100.0}, 0.0, 75.0, -1.0],
		"crumb_20_unhealthy": [50.0, {W: 100.0}, 0.0, 105.0, -1.0],
		"crumb_20_moldy": [50.0, {W: 100.0}, 0.0, 105.0, 1.0],
	}
	for row: Array in [["normal_100", 50.0, 50.0, 50.0], ["runny_167", 50.0, 50.0, 100.0],
			["watery_300", 20.0, 20.0, 80.0], ["watery_567", 20.0, 20.0, 160.0]]:
		var nm: String = row[0]
		out[nm + "_peak"] = [row[1], {W: row[2]}, row[3], -1.0, -1.0]
		out[nm + "_48h"] = [row[1], {W: row[2]}, row[3], 48.0, -1.0]
		out[nm + "_fed"] = [row[1], {W: row[2]}, row[3], 0.25, -1.0]
	return out


## looks_6d.py's scenario(): mature, fed with feed_u 0.5, `hours` at 22 C, then mold pushed if asked.
func _state(sc: Array, peak_h: float) -> StarterState:
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var s: StarterState = SimFixtures.mature()
	var kept: float = sc[0]
	var flours: Dictionary = sc[1]
	var water: float = sc[2]
	var hours: float = sc[3]
	var mold: float = sc[4]
	Sim.feed(s, kept, flours, water, 0.5, false)
	if hours < 0.0:
		hours = peak_h
	for i: int in roundi(hours * 60.0):
		Sim.step(s, env)
	if mold >= 0.0:
		s.mold_risk = mold
		s.moldy = mold >= 1.0
	return s


func test_the_mapper_matches_arts_rows() -> void:
	if not require(&"p6d_contracts"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LOOKS_PATH))
	check(parsed is Dictionary, "the fixture parses")
	if not parsed is Dictionary:
		return
	var root: Dictionary = parsed
	var looks: Dictionary = root["looks"]
	var scenarios: Dictionary = _scenarios()
	check_eq(looks.size(), scenarios.size(), "every row of art's file has a scenario")
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var bad: PackedStringArray = []
	for name: String in scenarios:
		var row: Dictionary = looks[name]
		var want: Dictionary = row["proposed"]
		var peak_h: float = row.get("peak_h", -1.0)
		var s: StarterState = _state(scenarios[name], peak_h)
		var d: DerivedState = StateDeriver.derive(s, env)
		var cause: Variant = row["cause"]
		var want_cause: StringName = &"" if cause == null else StringName(String(cause))
		if d.state != StringName(String(row["state"])) or d.dormant_cause != want_cause:
			bad.append("%s state %s/%s, art %s/%s" % [name, d.state, d.dormant_cause, row["state"], cause])
		var v: VisualParams = VisualMapper.from_state(s, env)
		for f: StringName in FIELDS:
			var got: float = v.get(f)
			var exp_v: float = want[String(f)]
			if f == &"level_m":
				# Phase 8 wave 1: level_m comes from JarFill's table, not art's 0.2 mm per g. In the straight body
				# the two differ by the floor fillet's offset only, under LEVEL_FILLET_M.
				if absf(got - exp_v) > LEVEL_FILLET_M:
					bad.append("%s level_m: ours %.6f, art's 0.2 mm/g %.6f" % [name, got, exp_v])
				exp_v = JarFill.classic_height_m(Sim.jar_g(s) / SimConstants.PASTE_G_PER_ML)
			if absf(got - exp_v) > TOL:
				bad.append("%s %s: ours %.9f, art %.9f" % [name, f, got, exp_v])
		var tint: Array = want["tint"]
		for i: int in 3:
			var t: float = tint[i]
			if absf(v.tint[i] - t) > 1e-6:
				bad.append("%s tint[%d]: ours %.6f, art %.6f" % [name, i, v.tint[i], t])
	check(bad.is_empty(), "%d differences from art's rows:\n    %s" % [bad.size(), "\n    ".join(bad.slice(0, 12))])


func test_a_crumb_is_matte_and_still_and_never_dull_by_hydration() -> void:
	if not require(&"p6d_contracts"):
		return
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var paste: StarterState = SimFixtures.mature()
	var base: VisualParams = VisualMapper.from_state(paste, env)
	check_eq([base.crumb, base.liquid], [0.0, 0.0], "a usual paste: no crumb, no liquid")
	# Only the hydration moves: the dullness never does (D-118, QA's ask 7), even when the state turns dormant (dry).
	for mold: float in [0.0, 0.35, 0.45]:
		var ref: StarterState = paste.copy()
		ref.mold_risk = mold
		var r: VisualParams = VisualMapper.from_state(ref, env)
		for h: float in [10.0, 25.0, 29.0, 31.0, 60.0, 100.0, 300.0, 1200.0]:
			var s: StarterState = ref.copy()
			s.culture_hydration = h
			var v: VisualParams = VisualMapper.from_state(s, env)
			check_eq(v.dullness, r.dullness, "dullness at mold %.2f, %d%%" % [mold, h])
			check(v.crumb >= 0.0 and v.crumb <= 1.0 and v.liquid >= 0.0 and v.liquid <= 1.0, "0..1 at %d%%" % h)
			if v.crumb >= 0.5:
				check_eq([v.activity, v.bubble_density, v.sheen], [0.0, 0.0, 0.0], "a crumb at %d%%: still and matte" % h)
	var soup: StarterState = paste.copy()
	soup.culture_hydration = 260.0
	check_eq(VisualMapper.from_state(soup, env).liquid, 1.0, "liquid is 1 from an effective 250%")


# ------------------------------------------------------------------ during_jar()
func _draft(s: StarterState) -> JarDraft:
	var d := JarDraft.new()
	d.jar_g = s.mass_g
	d.culture_hydration_pct = s.culture_hydration
	d.kept_g = s.mass_g
	if s.hooch >= CatchUp.HOOCH_VISIBLE:
		d.hooch_g = FeedLimits.hooch_g(s)
		d.hooch_state = JarDraft.HOOCH_ON_TOP
	d.bags.assign(SimConstants.FLOUR_IDS)
	d.state_at_open = s.copy()
	d.lid_off = true
	d.was_opened = true
	return d


## "" when every look field but the feed_* ones, tint and time_override is within 0.001; else the worst one.
func _max_diff(a: VisualParams, b: VisualParams) -> String:
	var worst: float = 0.0
	var at: String = ""
	for u: StringName in VisualParams.UNIFORMS + VisualParams.PENDING_FIELDS:
		if String(u).begins_with("feed_") or u == &"tint" or u == &"time_override":
			continue
		var x: float = a.get(u)
		var y: float = b.get(u)
		if absf(x - y) > worst:
			worst = absf(x - y)
			at = String(u)
	return "" if worst <= 0.001 else "%s off by %.4f" % [at, worst]


func test_during_jar_has_no_pop_at_the_commit() -> void:
	if not require(&"p6d_contracts"):
		return
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6104
	var bad: PackedStringArray = []
	for i: int in 300:
		var s: StarterState = SimFixtures.mature()
		for k: int in rng.randi_range(0, 900):
			Sim.step(s, env)
		s.hooch = rng.randf_range(0.0, 0.6) if i % 3 == 0 else 0.0
		var d: JarDraft = _draft(s)
		if i % 2 == 0:
			d.stir_by(0.2)
		d.pour_out(rng.randf_range(0.0, s.mass_g))
		d.bag = SimConstants.FLOUR_IDS[rng.randi_range(0, 3)]
		d.pour_flour(rng.randf_range(0.0, 120.0))
		d.pour_water(rng.randf_range(0.0, 150.0))
		d.stir_to(1.0)
		var live: VisualParams = VisualMapper.during_jar(s, env, d)
		var after: StarterState = s.copy()
		var a: FeedAction = d.to_action()
		Sim.feed(after, a.kept_g, a.flour_g, a.water_g, VisualMapper.FEED_LOOK_U, a.hooch_choice == &"stir_in")
		var why: String = _max_diff(live, VisualMapper.from_state(after, env))
		if why != "":
			bad.append("#%d %s: %s" % [i, str(a.to_dict()), why])
		if live.feed_flour_m != 0.0 or live.feed_water_m != 0.0 or live.feed_mix != 1.0 or not live.feed_active:
			bad.append("#%d layers %.4f %.4f mix %.3f" % [i, live.feed_flour_m, live.feed_water_m, live.feed_mix])
	check(bad.is_empty(), "%d of 300 pop at the commit (HF-04):\n    %s" % [bad.size(), "\n    ".join(bad.slice(0, 6))])


func test_during_jar_shows_the_live_jar_and_the_loose_layers() -> void:
	if not require(&"p6d_contracts"):
		return
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var s: StarterState = SimFixtures.mature()
	s.hooch = 0.4
	var d: JarDraft = _draft(s)
	var now: VisualParams = VisualMapper.from_state(s, env)
	var live: VisualParams = VisualMapper.during_jar(s, env, d)
	check_eq(_max_diff(live, now), "", "untouched: the live jar")
	check_eq(live.hooch_depth, now.hooch_depth, "the hooch on top")
	d.pour_flour(30.0)
	d.pour_water(20.0)
	live = VisualMapper.during_jar(s, env, d)
	check_eq(live.rise, now.rise, "added only: the body is the live jar")
	# Phase 8 wave 1: the layers go through JarFill above the body's risen top. In the straight body that is still
	# the old 0.2 mm per g, to the table's rounding.
	var top_ml: float = Sim.jar_g(s) * s.rise / SimConstants.PASTE_G_PER_ML
	var want: Vector2 = VisualMapper.layers_m(top_ml, 30.0, 20.0)
	check_close(live.feed_flour_m, want.x, 1e-12, 1e-12, "the flour layer, through the table")
	check_close(live.feed_water_m, want.y, 1e-12, 1e-12, "the water layer, on the flour")
	check_close(live.feed_flour_m, 30.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 1e-4, "about 0.2 mm per g in the body")
	check_close(live.feed_water_m, 20.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 1e-4, "about 0.2 mm per g in the body")
	check_eq(live.feed_mix, 0.0, "nothing mixed")
	d.stir_by(0.25)
	live = VisualMapper.during_jar(s, env, d)
	check_eq(live.hooch_depth, 0.0, "a stir takes the hooch in")
	check_eq(live.rise, 1.0, "a stir knocks the rise down (spec §22.2)")
	check_close(live.feed_mix, d.mixed_k(), 1e-12, 1e-12, "feed_mix is mixed_k()")
	check_close(live.feed_flour_m + live.feed_water_m, 40.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 1e-4,
		"the 40 g still loose")
	var moldy: StarterState = s.copy()
	moldy.moldy = true
	check_eq(_max_diff(VisualMapper.during_jar(moldy, env, d), VisualMapper.from_state(moldy, env)), "",
		"never a moldy starter being fed")
	check_eq(VisualMapper.during_jar(s, env, null).feed_active, false, "no draft: the live jar")
