extends SimVectorCase
## Phase 8 wave 0 on the pure sim side (D-128; spec v1.4 §23; data-models §11; architecture §18): the jar to the
## brim (Sim.jar_g(), overflow_g(), the keep clamp and hooch_g on jar_g), spec §23.5's V38 cases as sim.py v1.4
## has them (sci-p8-w1 at 4d1a06c), the classic jar's fill table (JarFill), the VisualParams fields that wait
## for a shader, the rose_over_top rule, and the retired discard and memorial. Owner: T1.

const W: StringName = &"white_bread"
## sim.py: "Repeat the same float operations and the values match to 1e-9."
const EXACT: float = 1e-9
## sci's case table gives step times rounded to 0.01 h; one 60 s step is 0.0167 h.
const STEP_H_TOL: float = 0.005
const FILL_JSON: String = "res://assets/3d/classic_jar_fill_table.json"


## sim.py feed(s, kept, {flour: g}, water, u) on a copy.
static func _fed(s: StarterState, kept: float, flours: Dictionary, water: float, u: float = 0.5) -> StarterState:
	var c: StarterState = s.copy()
	Sim.feed(c, kept, flours, water, u, false)
	return c


static func _start() -> StarterState:
	return at_temp(SimFixtures.mature(), 22.0)


## Case 1's start: MATURE's culture with more of it in the jar (mass_g raised to BRIM_G).
static func _big() -> StarterState:
	var s: StarterState = _start()
	s.mass_g = SimConstants.BRIM_G
	return s


static func _k3() -> float:
	return SimConstants.BRIM_G / 3.0


static func _brim(u: float) -> StarterState:
	var k3: float = _k3()
	return _fed(_big(), k3, {W: k3}, k3, u)


## sim.py _spill_run(): steps through [[hours, env], ...] checking the rose_over_top rule on every step. Returns
## [end state, event times in h, every-step invariants held]. `marks` (optional) gets h -> [jar_g, overflow_g,
## peak_rise] on whole hours; `on_step` (optional) is called with (h, state) after every step.
static func _spill_run(s: StarterState, segments: Array, marks: Dictionary = {},
		on_step: Callable = Callable()) -> Array:
	var x: StarterState = s.copy()
	var t: int = 0
	var events: Array[float] = []
	var ok: bool = true
	for seg: Array in segments:
		var env: EnvironmentState = seg[1]
		for i: int in roundi(float(seg[0]) * 3600.0 / SimConstants.DT_S):
			var b: StarterState = x.copy()
			Sim.step(x, env)
			t += 1
			var h: float = float(t) * SimConstants.DT_S / 3600.0
			if Sim.overflow_g(b) < SimConstants.SPILL_LINE_G and Sim.overflow_g(x) >= SimConstants.SPILL_LINE_G:
				events.append(snappedf(h, 0.0001))
			ok = ok and x.mass_g == b.mass_g and Sim.overflow_g(x) >= Sim.overflow_g(b) and Sim.jar_g(x) <= Sim.jar_g(b)
			if t % 60 == 0:
				marks[t / 60] = [Sim.jar_g(x), Sim.overflow_g(x), x.peak_rise]
			if on_step.is_valid():
				on_step.call(h, x)
	return [x, events, ok]


# ------------------------------------------------------------------ constants and the two derived reads
func test_brim_constants_are_the_specs_literals() -> void:
	check_eq([SimConstants.BRIM_ML, SimConstants.PASTE_G_PER_ML, SimConstants.BRIM_G, SimConstants.SPILL_LINE_G],
		[723.0, 1.074, 776.5, 5.0], "spec §23.1: BRIM_G is its own literal, never the product")
	check_between(SimConstants.LITTLE_ROOM_G, 258.83, 258.84, "V38.11 LITTLE_ROOM_G = BRIM_G / RISE_MAX")
	check_eq(SimConstants.LITTLE_ROOM_G, SimConstants.BRIM_G / SimConstants.RISE_MAX, "computed as sim.py does")


func test_jar_g_equals_mass_g_until_the_rise_reaches_the_brim() -> void:
	var s: StarterState = _start()
	s.mass_g = 200.0
	s.peak_rise = 3.0
	check_eq([Sim.jar_g(s), Sim.overflow_g(s)], [200.0, 0.0], "200 g at RISE_MAX stays under the brim")
	s.mass_g = 400.0
	s.peak_rise = 2.0
	check_eq([Sim.jar_g(s), Sim.overflow_g(s)], [388.25, 11.75], "min(mass_g, BRIM_G / peak_rise)")
	check_eq(Sim.kept(s, 500.0), 388.25, "the keep clamp reads jar_g (v1.4)")
	s.hooch = 0.5
	check_eq(FeedLimits.hooch_g(s), SimConstants.HOOCH_MASS_FRAC * 0.5 * 388.25, "hooch_g reads jar_g (v1.4)")


# ------------------------------------------------------------------ spec §23.5 V38 (sim.py v1.4, 4d1a06c)
func test_v38_1_brim_full_spills_and_the_jar_never_refills() -> void:
	var f: StarterState = _brim(0.5)
	check(f.mass_g == SimConstants.BRIM_G and Sim.jar_g(f) == SimConstants.BRIM_G and Sim.overflow_g(f) == 0.0,
		"V38.1 brim-full 1:1:1 is exactly 776.5 g, all in the jar at rise 1")
	var first: Array[float] = []
	var marks: Dictionary = {}
	var run: Array = _spill_run(f, [[24.0, counter()]], marks,
		func(h: float, x: StarterState) -> void:
			if first.is_empty():
				first.append(Sim.overflow_g(x)))
	check_close(first[0], 1.787, 0.0, 0.001, "V38.1 overflow after step 1")
	check_close(float(marks[1][0]), 675.2972, 0.0, 0.0001, "V38.1 jar_g at 1 h")
	check_close(float(marks[4][0]), 443.6405, 0.0, 0.0001, "V38.1 jar_g at 4 h")
	check_close(float(marks[24][0]), 356.7442, 0.0, 0.0001, "V38.1 jar_g at 24 h")
	check_close(float(marks[24][1]), 419.7558, 0.0, 0.0001, "V38.1 overflow at 24 h")
	check_close(float(marks[24][2]), 2.176630, 0.0, 0.000001, "V38.1 peak_rise")
	check(run[2], "V38.1 mass_g never changes between steps, overflow_g never falls, jar_g never rises")
	check_eq(run[1], [0.05] as Array[float], "V38.1 rose_over_top exactly once, on step 3 (0.05 h)")


func test_v38_2_brim_full_at_feed_u_0_and_1() -> void:
	for row: Array in [[0.0, 357.9849, 2.169086], [1.0, 355.5808, 2.183751]]:
		var run: Array = _spill_run(_brim(row[0]), [[24.0, counter()]])
		var e: StarterState = run[0]
		check_close(Sim.jar_g(e), row[1], 0.0, 0.0001, "V38.2 u %s: jar_g at 24 h" % row[0])
		check_close(e.peak_rise, row[2], 0.0, 0.000001, "V38.2 u %s: peak" % row[0])
		check_eq(run[1], [0.05] as Array[float], "V38.2 u %s: one event at 0.05 h" % row[0])
		check(run[2], "V38.2 u %s: jar_g never rises" % row[0])


func test_v38_3_a_spill_changes_no_state() -> void:
	var a: StarterState = _brim(0.5)
	var k9: float = SimConstants.BRIM_G / 9.0
	var b: StarterState = _fed(_start(), k9, {W: k9}, k9, 0.5)
	var env: EnvironmentState = counter()
	var same: bool = true
	for hour: int in 49:
		var da: DerivedState = StateDeriver.derive(a, env)
		var db: DerivedState = StateDeriver.derive(b, env)
		if da.state != db.state or da.rise_phase != db.rise_phase or smells(a, env) != smells(b, env) \
				or absf(a.rise - b.rise) > 1e-12:
			same = false
			fail("V38.3 differs at %d h: %s/%s vs %s/%s" % [hour, da.state, da.rise_phase, db.state, db.rise_phase])
			break
		a = advance(a, 1.0, env)
		b = advance(b, 1.0, env)
	check(same, "V38.3 brim-full vs 3 x 86.28 g: derive(), smells and rise identical every hour for 48 h")
	check_eq(Sim.overflow_g(b), 0.0, "V38.3 the small feed never spills")


func test_v38_4_and_5_hooch_and_the_keep_read_jar_g() -> void:
	var f: StarterState = _brim(0.5)
	var end: StarterState = advance(f, 72.0, counter())
	check_eq(end.hooch, 1.0, "V38.4 72 h: hooch 1.0")
	check_close(FeedLimits.hooch_g(end), 107.0232, 0.0, 0.0001, "V38.4 hooch_g on jar_g (232.95 on mass_g)")
	var s24: StarterState = advance(f, 24.0, counter())
	var kept_all: StarterState = _fed(s24, 500.0, {}, 0.0)
	check_eq(kept_all.mass_g, Sim.jar_g(s24), "V38.5 a keep of 500 g after 24 h is clamped to jar_g exactly")
	check_close(Sim.jar_g(s24), 356.7442, 0.0, 0.0001, "V38.5 jar_g(s24)")
	check(Sim.overflow_g(kept_all) == 0.0 and Sim.jar_g(kept_all) == kept_all.mass_g,
		"V38.5 after the action the loss is permanent: overflow 0, mass_g = jar_g")
	var kf: float = Sim.jar_g(s24) * 100.0 / (100.0 + s24.culture_hydration)
	check_eq(Sim.feed_strength(s24, 500.0, 50.0), clampf((50.0 / (kf + 50.0)) / SimConstants.FRESH_FULL, 0.0, 1.0),
		"V38.5 feed strength reads the clamped keep")


func test_v38_6_fits_or_spills_under_the_line() -> void:
	var peaks: Array[float] = []
	for u: float in U3:
		var run: Array = _spill_run(_fed(_start(), 50.0, {W: 100.0}, 100.0, u), [[48.0, counter()]])
		var e: StarterState = run[0]
		check(Sim.overflow_g(e) == 0.0 and (run[1] as Array).is_empty() and run[2],
			"V38.6 50 + 100 + 100 g, u %s: no overflow, no event in 48 h" % u)
		peaks.append(e.peak_rise)
	check_close(peaks[0], 2.3406, 0.0, 0.0001, "V38.6 peak u 0")
	check_close(peaks[1], 2.3526, 0.0, 0.0001, "V38.6 peak u 0.5")
	check_close(peaks[2], 2.3638, 0.0, 0.0001, "V38.6 peak u 1")
	var near: StarterState = _start()
	near.mass_g = 400.0
	for row: Array in [[361.0, 4.256, []], [362.0, 5.256, [6.15]]]:
		var third: float = float(row[0]) / 3.0
		var run: Array = _spill_run(_fed(near, third, {W: third}, third, 0.5), [[48.0, counter()]])
		check_close(Sim.overflow_g(run[0]), row[1], 0.0, 0.001, "V38.6 1:1:1 of %s g: spill at 48 h" % row[0])
		var want: Array[float] = []
		want.assign(row[2])
		check_eq(run[1], want, "V38.6 1:1:1 of %s g: events" % row[0])


func test_v38_7_a_550_g_feed_spills_from_about_5_4_h() -> void:
	var want: Array = [[5.55, 5.65, 235.22], [5.40, 5.50, 237.32], [5.27, 5.37, 239.24]]
	for i: int in U3.size():
		var first: Array[float] = []
		var run: Array = _spill_run(_fed(_start(), 50.0, {W: 250.0}, 250.0, U3[i]), [[48.0, counter()]], {},
			func(h: float, x: StarterState) -> void:
				if first.is_empty() and Sim.overflow_g(x) > 0.0:
					first.append(snappedf(h, 0.0001)))
		check_close(first[0], want[i][0], 0.0, STEP_H_TOL, "V38.7 u %s: first step with overflow" % U3[i])
		check_eq((run[1] as Array).size(), 1, "V38.7 u %s: one event" % U3[i])
		check_close(float(run[1][0]), want[i][1], 0.0, STEP_H_TOL, "V38.7 u %s: the event's step" % U3[i])
		check_close(Sim.overflow_g(run[0]), want[i][2], 0.0, 0.005, "V38.7 u %s: overflow at 48 h" % U3[i])
		check(run[2], "V38.7 u %s: jar_g never rises" % U3[i])


func test_v38_8_and_9_the_fridge_and_back() -> void:
	var want8: Array = [[181.75, 1.3056], [183.58, 1.3096], [185.42, 1.3137]]
	var want9: Array = [[1.7433, 5.40, 331.08], [1.7404, 5.28, 330.33], [1.7371, 5.18, 329.48]]
	for i: int in U3.size():
		var a1: Array = _spill_run(_brim(U3[i]), [[1.0, counter()]])
		check_between(Sim.overflow_g(a1[0]), 100.64, 101.77, "V38.8 u %s: overflow at 1 h" % U3[i])
		var a24: Array = _spill_run(a1[0], [[24.0, fridge()]])
		var a48: Array = _spill_run(a24[0], [[24.0, fridge()]])
		check_close(Sim.overflow_g(a24[0]), want8[i][0], 0.0, 0.005, "V38.8 u %s: overflow at 24 h in the fridge" % U3[i])
		check_close(Sim.overflow_g(a48[0]), Sim.overflow_g(a24[0]), 0.0, EXACT, "V38.8 u %s: final by 24 h" % U3[i])
		check_close((a48[0] as StarterState).peak_rise, want8[i][1], 0.0, 0.0001, "V38.8 u %s: peak" % U3[i])
		check(a1[2] and a24[2] and a48[2], "V38.8 u %s: jar_g never rises" % U3[i])
		check_eq([a1[1], a24[1], a48[1]], [[0.05] as Array[float], [] as Array[float], [] as Array[float]],
			"V38.8 u %s: one event, at the counter" % U3[i])
		var top: Array[float] = [0.0, (a24[0] as StarterState).rise]
		var back: Array = _spill_run(a24[0], [[12.0, counter()]], {},
			func(h: float, x: StarterState) -> void:
				if x.rise > top[1]:
					top[0] = h
					top[1] = x.rise)
		check_close(top[1], want9[i][0], 0.0, 0.0001, "V38.9 u %s: second peak" % U3[i])
		check_close(top[0], want9[i][1], 0.0, STEP_H_TOL, "V38.9 u %s: hours after the move" % U3[i])
		check_close(Sim.overflow_g(back[0]), want9[i][2], 0.0, 0.005, "V38.9 u %s: overflow 12 h after" % U3[i])
		check((back[1] as Array).is_empty() and back[2], "V38.9 u %s: no second event, jar_g never rises" % U3[i])


func test_v38_10_brim_full_at_30_c() -> void:
	var want: Array = [[348.97, 2.2251], [348.14, 2.2305], [347.35, 2.2355]]
	var k3: float = _k3()
	for i: int in U3.size():
		var e: StarterState = advance(_fed(at_temp(_big(), 30.0), k3, {W: k3}, k3, U3[i]), 24.0, env_at(30.0, 60.0))
		check_close(Sim.jar_g(e), want[i][0], 0.0, 0.005, "V38.10 u %s: jar_g at 24 h" % U3[i])
		check_close(e.peak_rise, want[i][1], 0.0, 0.0001, "V38.10 u %s: peak" % U3[i])


## Case 11 runs 108 actions in sim.py. Here a spread of 12 of them (every start, keep, mix and the two hydration
## extremes) keeps the suite fast; sim.py vectors runs all 108 in the gate.
func test_v38_11_at_or_under_little_room_nothing_spills() -> void:
	var start: StarterState = _start()
	var rye3: StarterState = converted(start, &"rye")
	var hun: StarterState = advance(fed(start), 36.0, counter())
	var mixes: Array[Dictionary] = [{W: 1.0}, {&"rye": 1.0}, {&"rye": 0.5, &"whole_wheat": 0.25, &"spelt": 0.25}]
	var cases: Array = [
		[start, 5.0, 0, 40.0], [start, 50.0, 1, 200.0], [start, 150.0, 2, 100.0],
		[rye3, 5.0, 1, 200.0], [rye3, 50.0, 2, 40.0], [rye3, 150.0, 0, 60.0],
		[hun, 5.0, 2, 60.0], [hun, 50.0, 0, 100.0], [hun, 150.0, 1, 40.0],
		[start, 150.0, 0, 200.0], [rye3, 5.0, 2, 100.0], [hun, 50.0, 1, 60.0],
	]
	var bad: Array = []
	for c: Array in cases:
		var kept: float = c[1]
		var hyd: float = c[3]
		var room: float = 258.8 - kept
		var fl: float = room / (1.0 + hyd / 100.0)
		var flours: Dictionary = {}
		var mix: Dictionary = mixes[c[2]]
		for id: StringName in mix:
			flours[id] = fl * float(mix[id])
		var n: StarterState = _fed(c[0], kept, flours, room - fl)
		for seg: Array in [[48.0, counter()], [24.0, env_at(30.0)]]:
			var run: Array = _spill_run(n, [seg], {},
				func(h: float, x: StarterState) -> void:
					if Sim.overflow_g(x) != 0.0 and bad.size() < 5:
						bad.append([kept, hyd, h]))
			if not (run[1] as Array).is_empty():
				bad.append([kept, hyd, "event"])
	check_eq(bad, [], "V38.11 actions of 258.8 g in all: overflow_g exactly 0 at every step, no event")


func test_v38_12_split_runs_agree() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 38
	var f: StarterState = _brim(0.5)
	for case: Array in [["brim-full 5 d at the counter", [[120.0, counter()]]],
			["the fridge case", [[1.0, counter()], [24.0, fridge()], [95.0, counter()]]]]:
		var one: Array = _spill_run(f, case[1])
		var cut: StarterState = f
		var n_ev: int = 0
		for seg: Array in case[1]:
			var left: int = roundi(float(seg[0]) * 60.0)
			while left > 0:
				var k: int = mini(left, rng.randi_range(1, 180))
				var part: Array = _spill_run(cut, [[float(k) / 60.0, seg[1]]])
				cut = part[0]
				n_ev += (part[1] as Array).size()
				left -= k
		var a: StarterState = one[0]
		check_eq(a.to_dict(), cut.to_dict(), "V38.12 %s: one run equals random splits, every field" % case[0])
		check(Sim.jar_g(a) == Sim.jar_g(cut) and Sim.overflow_g(a) == Sim.overflow_g(cut),
			"V38.12 %s: jar_g and overflow_g" % case[0])
		check_eq([(one[1] as Array).size(), n_ev], [1, 1], "V38.12 %s: one event either way" % case[0])


# ------------------------------------------------------------------ the fill table (art §25.2, D-128)
func test_fill_table_is_a_copy_of_arts_json() -> void:
	var text: String = FileAccess.get_file_as_string(FILL_JSON)
	if not check(not text.is_empty(), "the JSON is in the project"):
		return
	var d: Dictionary = JSON.parse_string(text)
	check_eq(d.get("container"), "classic_jar", "the classic jar")
	check_eq([float(d.get("step_ml")), float(d.get("brim_snap_ml"))], [JarFill.STEP_ML, JarFill.BRIM_SNAP_ML],
		"step and snap")
	check_eq(JarFill.BRIM_SNAP_ML, SimConstants.BRIM_ML, "the snap is the sim's brim")
	var heights: Array = d.get("heights_m")
	var table: PackedFloat64Array = JarFill.classic_jar_table()
	check_eq(table.size(), heights.size(), "146 heights")
	var same: bool = table.size() == heights.size()
	for i: int in mini(table.size(), heights.size()):
		if table[i] != float(heights[i]):
			same = false
			fail("height %d: %s in code, %s in the JSON" % [i, table[i], heights[i]])
			break
	check(same, "every height equals the JSON's exactly")
	check_eq(SimCatalog.builtin().containers[&"classic_jar"].fill_table, table, "the catalog carries it")


func test_fill_heights() -> void:
	var t: PackedFloat64Array = JarFill.classic_jar_table()
	check_close(JarFill.height_m(300.0, t), 0.0649, 0.0, 0.00005, "300 ml")
	check_close(JarFill.height_m(600.0, t), 0.1295, 0.0, 0.00005, "600 ml")
	check_close(JarFill.height_m(700.0, t), 0.1556, 0.0, 0.00005, "700 ml")
	check_eq([JarFill.height_m(723.0, t), JarFill.height_m(900.0, t)], [t[t.size() - 1], t[t.size() - 1]],
		"at and past the snap: the lip")
	var brim_ml: float = SimConstants.BRIM_G / SimConstants.PASTE_G_PER_ML
	check_eq(JarFill.height_m(brim_ml, t), t[t.size() - 1], "BRIM_G's 722.998 ml is the lip too (wave 1 snap)")
	check(JarFill.height_m(722.99, t) < t[t.size() - 1], "under it, the table")
	check_close(t[t.size() - 1], 0.162, 0.0, 0.0005, "the lip is about 0.162 m")
	check_eq(JarFill.height_m(-5.0, t), t[0], "under 0: the floor")
	check_eq(JarFill.height_m(302.5, t), lerpf(t[60], t[61], 0.5), "linear between 5 ml entries")
	check_eq(JarFill.height_m(100.0, PackedFloat64Array()), 0.0, "no table, no height")
	for v: float in [0.0, 2.5, 300.0, 512.3, 722.9, 723.0, 800.0]:
		check_eq(JarFill.classic_height_m(v), JarFill.height_m(v, t), "classic_height_m(%s) is the same read" % v)


# ------------------------------------------------------------------ VisualParams (arch #6)
func test_visual_params_phase_8_fields() -> void:
	var s: StarterState = _start()
	var env: EnvironmentState = counter()
	var v: VisualParams = VisualMapper.from_state(s, env)
	var risen_ml: float = Sim.jar_g(s) * clampf(s.rise, 1.0, 3.0) / SimConstants.PASTE_G_PER_ML
	check_close(v.surface_m, JarFill.classic_height_m(risen_ml), 0.0, EXACT, "surface_m is the fill height of the risen paste")
	check_eq(v.spill_g, 0.0, "nothing ran over")
	var rising: StarterState = advance(_brim(0.5), 1.0, env)
	check_eq(rising.rise, rising.peak_rise, "still rising at 1 h")
	var w: VisualParams = VisualMapper.from_state(rising, env)
	check_eq(w.spill_g, Sim.overflow_g(rising), "spill_g is overflow_g")
	check_close(w.surface_m, JarFill.classic_height_m(SimConstants.BRIM_ML), 0.0, 0.0005,
		"a spilling jar's paste stands at the lip while it rises")
	var fallen: StarterState = advance(_brim(0.5), 24.0, env)
	var w24: VisualParams = VisualMapper.from_state(fallen, env)
	check(w24.surface_m < w.surface_m and w24.spill_g > w.spill_g, "it falls back from the lip; the spill stays")
	check_eq(VisualMapper.from_state(_brim(0.5), env).hooch_m, 0.0, "no hooch, no band")
	check_eq(w24.hooch_m, VisualMapper.hooch_m_of(fallen, w24.hooch_depth), "hooch_m is hooch_m_of()")
	var hooched: StarterState = advance(_brim(0.5), 72.0, env)
	var hv: VisualParams = VisualMapper.from_state(hooched, env)
	check_between(hv.hooch_m, VisualMapper.HOOCH_M_FLOOR, VisualMapper.HOOCH_M_MAX, "a hooch band with height")
	var empty := StarterState.new()
	empty.empty = true
	var ev: VisualParams = VisualMapper.from_state(empty, env)
	check_eq([ev.surface_m, ev.spill_g, ev.hooch_m], [0.0, 0.0, 0.0], "the empty jar has none")


## data-models §11.5 as art fixed it: v at the risen top, fix 1 (the inner clamp) and fix 2 (the floor ramps in as
## the shader's hooch_th() does, so the band never pops on).
func test_hooch_m_follows_arts_two_fixes() -> void:
	var s: StarterState = _start()
	s.mass_g = 200.0
	s.rise = 1.8
	s.hooch = 0.6
	check_eq(VisualMapper.hooch_m_of(s, 0.5), minf(_hooch_geo(s), VisualMapper.HOOCH_M_MAX),
		"measured down from the risen top")
	for mass: float in [0.5, 2.0, 5.0]:
		var tiny: StarterState = s.copy()
		tiny.mass_g = mass
		tiny.rise = 1.0
		tiny.hooch = 1.0
		var got: float = VisualMapper.hooch_m_of(tiny, 0.2)
		check(got >= 0.0 and got == minf(maxf(_hooch_geo(tiny), VisualMapper.HOOCH_M_FLOOR), VisualMapper.HOOCH_M_MAX),
			"fix 1: %s g, the inner term clamped at 0, never negative (%s)" % [mass, got])
	var thin: StarterState = s.copy()
	thin.hooch = 0.0001
	var geo_thin: float = _hooch_geo(thin)
	check(geo_thin < 0.0004, "a trace of hooch is thinner than the floor (%s)" % geo_thin)
	check_eq(VisualMapper.hooch_m_of(thin, 0.04), geo_thin, "fix 2: no floor under 0.05")
	check_close(VisualMapper.hooch_m_of(thin, 0.075), 0.0004, 0.0, 1e-12, "half the floor at 0.075 (smoothstep)")
	check_close(VisualMapper.hooch_m_of(thin, 0.1), 0.0008, 0.0, 1e-12, "the full 0.8 mm from 0.10")
	check_close(VisualMapper.hooch_m_of(thin, 0.6), 0.0008, 0.0, 1e-12, "and above")
	var last: float = 0.0
	var steady: bool = true
	for i: int in 101:
		var m: float = VisualMapper.hooch_m_of(thin, float(i) * 0.002)
		steady = steady and m >= last and m - last <= 0.00005
		last = m
	check(steady, "it ramps in with no jump between 0 and 0.2")
	check_eq(VisualMapper.hooch_m_of(s, 0.0), 0.0, "no hooch, no band")


## The band's geometric height: height_m(v) - height_m(max(v - hooch_ml, 0)), v at the risen top.
static func _hooch_geo(s: StarterState) -> float:
	var v: float = Sim.jar_g(s) * s.rise / SimConstants.PASTE_G_PER_ML
	var h: float = SimConstants.HOOCH_MASS_FRAC * s.hooch * Sim.jar_g(s) / SimConstants.PASTE_G_PER_ML
	return JarFill.classic_height_m(v) - JarFill.classic_height_m(maxf(v - h, 0.0))


# ------------------------------------------------------------------ the rule (game-mechanics §17.4)
func test_rose_over_top_fires_once_between_actions() -> void:
	var rule := RuleRoseOverTop.new()
	check_eq([rule.id, rule.tier], [&"rose_over_top", &"info"], "id and tier")
	var prev: StarterState = _brim(0.5)
	prev.id = "s1"
	var x: StarterState = prev.copy()
	var env: EnvironmentState = counter()
	var fired: Array[int] = []
	for i: int in 60:
		var b: StarterState = x.copy()
		Sim.step(x, env)
		var ctx := EventContext.new()
		ctx.prev_state = b
		ctx.state = x
		ctx.env = env
		ctx.catalog = SimCatalog.builtin()
		var e: SimEvent = rule.evaluate(ctx)
		if e != null:
			fired.append(i + 1)
			check_eq(e.payload.get("grams"), roundi(Sim.overflow_g(x)), "grams is the overflow at the crossing")
	check_eq(fired, [3], "fires on step 3 only")
	var other: StarterState = x.copy()
	other.id = "s2"
	var ctx2 := EventContext.new()
	ctx2.prev_state = _brim(0.5)
	ctx2.state = other
	ctx2.env = env
	check(rule.evaluate(ctx2) == null, "a new starter never fires it")


# ------------------------------------------------------------------ the retired discard and memorial
func test_discard_cause_validates() -> void:
	var s: StarterState = _start()
	var env: EnvironmentState = counter()
	var cat: SimCatalog = SimCatalog.builtin()
	var mold: DiscardStarterAction = DiscardStarterAction.to_empty_jar()
	check_eq(mold.cause, &"mold", "the default cause")
	check_eq(mold.validate(s, env, cat), DiscardStarterAction.REASON_NOT_MOLDY, "mold needs a moldy starter")
	var retire: DiscardStarterAction = DiscardStarterAction.to_empty_jar(&"retired")
	check_eq(retire.validate(s, env, cat), &"", "a start over on a living starter")
	s.moldy = true
	check_eq(retire.validate(s, env, cat), DiscardStarterAction.REASON_MOLDY, "never retire a moldy starter")
	check_eq(mold.validate(s, env, cat), &"", "mold on a moldy starter")
	var gone := StarterState.new()
	gone.empty = true
	check_eq(retire.validate(gone, env, cat), DiscardStarterAction.REASON_EMPTY_JAR, "nothing to retire")
	var odd: DiscardStarterAction = DiscardStarterAction.to_empty_jar(&"lost")
	check_eq(odd.validate(_start(), env, cat), DiscardStarterAction.REASON_NOT_MOLDY, "an unknown cause is refused")
	check(not mold.to_dict().has("cause"), "mold writes no cause (old saves stay byte-identical)")
	check_eq(retire.to_dict().get("cause"), "retired", "retired writes it")


func test_memorial_cause_keys() -> void:
	var m := Memorial.new()
	m.cause = &"mold"
	check_eq([m.cause_key(), m.shows_tip()], [&"MEMORIAL_CAUSE_UNFED", true], "mold: the unfed line and the tip")
	m.cause = &"retired"
	check_eq([m.cause_key(), m.cause_args(), m.shows_tip()], [&"MEMORIAL_CAUSE_RETIRED", {}, false],
		"retired: its own line, no tip (narr-p8)")
	var d: Dictionary = m.to_dict()
	check_eq(Memorial.from_dict(d).cause, &"retired", "the cause round-trips")
	d["cause"] = "exploded"
	check(Memorial.from_dict(d) == null, "an unknown cause is refused")
	d.erase("cause")
	check_eq(Memorial.from_dict(d).cause, &"mold", "an old memorial with no cause reads as mold")
	check(JournalEntry.KINDS.has(&"spill"), "the spill journal kind")
