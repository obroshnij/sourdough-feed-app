extends TestCase
## Phase 8 wave 1 on the pure sim side (D-128; spec v1.4 §23.2, §23.3; data-models §11.5; architecture §18.5): the
## pour limit is the brim, every reader of "what is in the jar" reads Sim.jar_g(), and every height comes from
## the classic jar's fill table (level_m, the band's surface_k(), the loose layers). Owner: T1.

const W: StringName = &"white_bread"
const EXACT: float = 1e-9


static func _feed(kept: float, flours: Dictionary, water: float, choice: StringName = &"stir_in") -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	for id: Variant in flours:
		a.flour_g[StringName(str(id))] = float(flours[id])
	a.water_g = water
	a.hooch_choice = choice
	return a


## A mature starter holding `mass` g after its last action, risen to `peak`: what ran over is mass - BRIM_G / peak.
static func _spilled(mass: float, peak: float) -> StarterState:
	var s: StarterState = SimFixtures.mature()
	s.mass_g = mass
	s.rise = peak
	s.peak_rise = peak
	return s


func test_the_pour_limit_is_the_brim() -> void:
	check_eq(SimConstants.JAR_CAPACITY_G, SimConstants.BRIM_G, "the 6D name now reads the brim")
	check_eq(SimConstants.BRIM_G, 776.5, "776.5 g")
	var d := JarDraft.new()
	d.jar_g = 100.0
	d.kept_g = 100.0
	check_eq(d.room_g(), SimConstants.BRIM_G - 100.0, "room to the lip")
	d.lid_off = true
	d.bags.assign(SimConstants.FLOUR_IDS)
	d.bag = W
	check_close(d.pour_water(1000.0), SimConstants.BRIM_G - 100.0, 0.0, EXACT, "a pour stops only at the lip")
	check_eq(d.last_limit, JarDraft.LIMIT_FULL, "full")
	var jar: StarterState = _spilled(50.0, 1.0)
	check_eq(FeedLimits.check(_feed(50.0, {W: 300.0}, SimConstants.BRIM_G - 350.0), jar), &"", "to the brim")
	check_eq(FeedLimits.check(_feed(50.0, {W: 300.0}, SimConstants.BRIM_G - 349.98), jar), GameAction.REASON_MASS,
		"past it, over the 0.01 g tolerance")


func test_every_reader_reads_what_is_in_the_jar_after_a_spill() -> void:
	# 400 g risen to 2.5x: BRIM_G / 2.5 = 310.6 g left, 89.4 g ran down the outside.
	var s: StarterState = _spilled(400.0, 2.5)
	var in_jar: float = SimConstants.BRIM_G / 2.5
	check_close(Sim.jar_g(s), in_jar, 0.0, EXACT, "Sim.jar_g()")
	check_close(Sim.overflow_g(s), 400.0 - in_jar, 0.0, EXACT, "the spill")
	check_close(FeedLimits.jar_g(s, &"stir_in"), in_jar, 0.0, EXACT, "the jar a feed starts from")
	check_eq(FeedLimits.check(_feed(in_jar, {}, 0.0), s), &"", "a stir keeps all that is left")
	check_eq(FeedLimits.check(_feed(in_jar + 0.02, {}, 0.0), s), GameAction.REASON_KEEP_RANGE,
		"the keep clamp is jar_g, not mass_g")
	s.hooch = 0.5
	check_close(FeedLimits.hooch_g(s), SimConstants.HOOCH_MASS_FRAC * 0.5 * in_jar, 0.0, EXACT, "hooch on jar_g")
	check_close(FeedLimits.jar_g(s, &"pour_off"), in_jar - FeedLimits.hooch_g(s), 0.0, EXACT,
		"a pour-off lowers jar_g, not mass_g")
	s.hooch = 0.0
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var d: DerivedState = StateDeriver.derive(s, env)
	check_close(StarterSnapshot.make(s, d, env).mass_g, in_jar, 0.0, EXACT, "the info line's weight falls with a spill")
	var p: FeedPreview = FeedPlanner.preview(s, env, PlayerHistory.new(), _feed(50.0, {W: 50.0}, 50.0), 0, 0)
	check_eq(p.discard_g, roundi(in_jar - 50.0), "the preview's discard is what is left less the keep")
	check_close(VisualMapper.from_state(s, env).level_m,
		JarFill.classic_height_m(in_jar / SimConstants.PASTE_G_PER_ML), 0.0, EXACT, "the level sits lower")
	var unspilled: StarterState = _spilled(200.0, 2.5)
	check_eq(Sim.jar_g(unspilled), 200.0, "no spill: jar_g is mass_g")
	check_eq(StarterSnapshot.make(unspilled, StateDeriver.derive(unspilled, env), env).mass_g, 200.0,
		"and the weight is mass_g")


func test_the_level_comes_from_the_fill_table() -> void:
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	check_eq(VisualMapper.LEVEL_M_MAX, 0.162, "the brim above the floor")
	var full: StarterState = _spilled(SimConstants.BRIM_G, 1.0)
	check_eq(VisualMapper.from_state(full, env).level_m, VisualMapper.LEVEL_M_MAX, "a full jar meets the lip exactly")
	var body: StarterState = _spilled(150.0, 1.0)
	var lv: float = VisualMapper.from_state(body, env).level_m
	check_close(lv, JarFill.classic_height_m(150.0 / SimConstants.PASTE_G_PER_ML), 0.0, EXACT, "150 g by the table")
	check_between(lv - 150.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 0.0005, "within the fillet's 0.4 mm of 0.2 mm per g")
	var shoulder: StarterState = _spilled(700.0, 1.0)
	var top_body: float = JarFill.classic_height_m(642.0 / SimConstants.PASTE_G_PER_ML)
	var lv700: float = VisualMapper.from_state(shoulder, env).level_m
	check(lv700 > top_body and lv700 < VisualMapper.LEVEL_M_MAX, "700 g sits in the shoulder: %.4f m" % lv700)
	check(lv700 - top_body > 58.0 * VisualMapper.LEVEL_M_PER_G,
		"the narrower neck rises faster than 0.2 mm per g (%.4f m for 58 g)" % [lv700 - top_body])
	check_eq(VisualMapper.from_state(_spilled(0.0, 1.0), env).level_m, 0.0, "0 g, 0 m")


func test_the_band_and_the_loose_layers_go_through_the_table() -> void:
	var d := JarDraft.new()
	d.jar_g = SimConstants.BRIM_G
	d.kept_g = SimConstants.BRIM_G
	check_eq(d.surface_k(), 1.0, "a full jar's band share is 1")
	d.kept_g = 150.0
	check_close(d.surface_k(), JarFill.classic_height_m(150.0 / SimConstants.PASTE_G_PER_ML) / VisualMapper.LEVEL_M_MAX,
		0.0, EXACT, "150 g")
	# In the straight body a layer is about 0.2 mm per g; in the neck it is taller; the top never passes the lip.
	var body: Vector2 = VisualMapper.layers_m(100.0, 30.0, 20.0)
	check_close(body.x, 30.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 1e-4, "30 g of flour in the body")
	check_close(body.y, 20.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 1e-4, "20 g of water on it")
	var neck: Vector2 = VisualMapper.layers_m(650.0, 30.0, 20.0)
	check(neck.x > body.x and neck.y > body.y, "the same grams stand taller in the neck")
	var over: Vector2 = VisualMapper.layers_m(700.0, 100.0, 100.0)
	var top: float = JarFill.classic_height_m(700.0) + over.x + over.y
	check_close(top, VisualMapper.LEVEL_M_MAX, 0.0, EXACT, "layers past the brim stop at the lip")
	check_eq(VisualMapper.layers_m(100.0, 0.0, 0.0), Vector2.ZERO, "nothing loose, no layers")


func test_the_little_room_note() -> void:
	check_close(SimConstants.LITTLE_ROOM_G, SimConstants.BRIM_G / SimConstants.RISE_MAX, 0.0, EXACT, "BRIM_G / 3")
	check([FeedLimits.little_room(258.8), FeedLimits.little_room(258.9)] == [false, true],
		"258.8 g no, 258.9 g yes (V38.11)")
	var d := JarDraft.new()
	d.jar_g = 200.0
	d.kept_g = 200.0
	check(not d.little_room(), "200 g: room to rise")
	d.water_g = 60.0
	check(d.little_room(), "260 g: little room")
