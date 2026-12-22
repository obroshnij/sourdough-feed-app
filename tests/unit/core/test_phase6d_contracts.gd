extends CoreCase
## Phase 6D contracts (D-115, D-116; architecture §17.2 to §17.7; data-models §4.3, §7): the six free-feeding Bus
## signals, JarDraft, FeedLimits and FeedRecipe with their fields, constants and signatures, SimConstants' 6D
## limits against the reference, the recipe file, VisualParams' crumb and liquid, the Session calls and their
## refusals, and the two debug flags (--max-fps, --ignore-focus-loss). Owner: T1. T2 and T3 build on these; the
## ops and notes arrive with the core commit (p6d_core).

const BUS_SCRIPT: String = "res://src/core/bus.gd"
const SIM_PY: String = "res://tools/sim-reference/sim.py"

## §17.7: name, then each argument's name and type (a class name for objects).
const SIGNALS_6D: Dictionary[String, Array] = {
	"feed_draft_changed": [["draft", "JarDraft"], ["visuals", "VisualParams"]],
	"feed_op": [["op", "StringName"], ["amount", "float"]],
	"feed_bag_picked": [["flour_id", "StringName"]],
	"feed_manual": [["active", "bool"]],
	"feed_tapped": [["target", "StringName"], ["at", "Vector2"]],
	"feed_close_held": [],
}
## Signatures as "name(arg: Type = default, ...) -> Return", with "static " in front for static methods.
const JAR_DRAFT_METHODS: Array[String] = [
	"static survives_resume(summary: CatchUpResult) -> bool",
	"is_refused() -> bool",
	"pour_out(_g: float) -> float",
	"pour_flour(_g: float) -> float",
	"pour_water(_g: float) -> float",
	"stir_by(_circles: float) -> float",
	"stir_to(_k: float) -> float",
	"pick_bag(_id: StringName) -> bool",
	"set_band(_k: float) -> float",
	"apply_op(_op: StringName, _amount: float) -> float",
	"pour_out_to_kept(_g: float) -> float",
	"pour_flour_to(_id: StringName, _g: float) -> float",
	"pour_water_to(_g: float) -> float",
	"total_g() -> float",
	"room_g() -> float",
	"flour_total_g() -> float",
	"loose_g() -> float",
	"mixed_k() -> float",
	"body_changed() -> bool",
	"ratio_parts() -> PackedFloat64Array",
	"hydration_pct() -> float",
	"shares() -> Dictionary[StringName, float]",
	"notes() -> Array[StringName]",
	"next_hint() -> StringName",
	"assist_ops() -> Array[Dictionary]",
	"commit_kind() -> StringName",
	"to_action() -> FeedAction",
	"copy() -> JarDraft",
]
## The contracts commit's stubs had parameters starting with "_"; the names compare without it, so the real
## methods from p6d_core match the same list.
const OTHER_METHODS: Dictionary[String, Array] = {
	"res://src/sim/feed_limits.gd": [
		"static hooch_g(s: StarterState) -> float",
		"static jar_g(s: StarterState, hooch_choice: StringName) -> float",
		"static check(action: FeedAction, state: StarterState) -> StringName",
		"static notes(s: StarterState, action: FeedAction) -> Array[StringName]",
	],
	"res://src/sim/feed_recipe.gd": [
		"static builtin() -> FeedRecipe",
		"static from_dict(d: Dictionary) -> FeedRecipe",
		"to_dict() -> Dictionary",
		"repeat(last: FeedAction, avail_g: float, capacity_g: float, scrape_g: float) -> FeedAction",
	],
	"res://src/sim/visual_mapper.gd": [
		"static during_jar(s: StarterState, env: EnvironmentState, draft: JarDraft) -> VisualParams",
	],
	"res://src/core/game_session.gd": [
		"begin_feed() -> JarDraft",
		"repeat_feed_action() -> FeedAction",
		"get_feed_recipe() -> FeedRecipe",
		"static read_feed_recipe(path: String) -> FeedRecipe",
		"jar_draft_visuals(draft: JarDraft) -> VisualParams",
		"counter_bags() -> Array[StringName]",
		"active_fps() -> int",
		"ignores_focus_loss() -> bool",
	],
}
## Architecture §17.2: field -> [type, default].
const JAR_DRAFT_FIELDS: Dictionary[String, Array] = {
	"jar_g": ["float", 0.0],
	"culture_hydration_pct": ["float", 100.0],
	"hooch_g": ["float", 0.0],
	"hooch_state": ["StringName", &"none"],
	"kept_g": ["float", 0.0],
	"flours_g": ["Dictionary[StringName, float]", {}],
	"water_g": ["float", 0.0],
	"loose_flours_g": ["Dictionary[StringName, float]", {}],
	"loose_water_g": ["float", 0.0],
	"stirred": ["bool", false],
	"poured": ["bool", false],
	"bag": ["StringName", &"white_bread"],
	"bags": ["Array[StringName]", []],
	"lid_off": ["bool", false],
	"was_opened": ["bool", false],
	"band_k": ["float", -1.0],
	"plan": ["FeedAction", null],
	"last_limit": ["StringName", &""],
	"reason_key": ["StringName", &""],
	"state_at_open": ["StarterState", null],
}
## sim.py's FREE dict key (and P's two guards) -> the SimConstants name.
const FREE_KNOBS: Dictionary[String, String] = {
	"capacity_g": "JAR_CAPACITY_G", "scrape_g": "SCRAPE_G", "usual_ratio_min": "USUAL_RATIO_MIN",
	"usual_ratio_max": "USUAL_RATIO_MAX", "usual_hyd_min": "USUAL_HYD_MIN", "usual_hyd_max": "USUAL_HYD_MAX",
	"usual_eps": "USUAL_EPS",
}
const P_GUARDS: Dictionary[String, String] = {"kept_min_g": "KEPT_MIN_G", "culture_hyd_max": "CULTURE_HYD_MAX"}

var _fps_before: int = 0


func before_each() -> void:
	I18nLoader.load_all()
	_fps_before = Engine.max_fps


func after_each() -> void:
	Engine.max_fps = _fps_before
	super.after_each()


# ------------------------------------------------------------------ Bus (§17.7)
func test_the_free_feeding_signals_are_declared_as_the_contract_says() -> void:
	if not require(&"p6d_contracts"):
		return
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	if not check(script != null, "bus.gd loads"):
		return
	var declared: Dictionary[String, Array] = {}
	for s: Dictionary in script.get_script_signal_list():
		var args: Array = s["args"]
		declared[String(s["name"])] = args
	for sig: String in SIGNALS_6D:
		if not check(declared.has(sig), "Bus declares %s" % sig):
			continue
		var want: Array = SIGNALS_6D[sig]
		var got: Array = declared[sig]
		if not check_eq(got.size(), want.size(), "%s takes %d arguments" % [sig, want.size()]):
			continue
		for i: int in want.size():
			var w: Array = want[i]
			var g: Dictionary = got[i]
			check_eq([String(g["name"]), _type_name(g)], [w[0], w[1]], "%s argument %d" % [sig, i])
	check(declared.has("hand_feed_ended"), "6C's hand_feed_ended stays for 6D")
	for gone: String in ["hand_feed_changed", "hand_feed_input"]:
		check(not declared.has(gone), "6C's %s went in wave 3" % gone)


func test_the_signals_carry_their_values_end_to_end() -> void:
	if not require(&"p6d_contracts"):
		return
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	var bus: Node = script.new()
	var got: Array = []
	bus.connect(&"feed_draft_changed", func(d: JarDraft, v: VisualParams) -> void:
		got.append([&"feed_draft_changed", d, v]))
	bus.connect(&"feed_op", func(op: StringName, amount: float) -> void: got.append([&"feed_op", op, amount]))
	bus.connect(&"feed_bag_picked", func(id: StringName) -> void: got.append([&"feed_bag_picked", id]))
	bus.connect(&"feed_manual", func(active: bool) -> void: got.append([&"feed_manual", active]))
	bus.connect(&"feed_tapped", func(target: StringName, at: Vector2) -> void:
		got.append([&"feed_tapped", target, at]))
	bus.connect(&"feed_close_held", func() -> void: got.append([&"feed_close_held"]))
	var draft := JarDraft.new()
	var visuals := VisualParams.new()
	bus.emit_signal(&"feed_draft_changed", draft, visuals)
	bus.emit_signal(&"feed_op", JarDraft.OP_POUR_FLOUR, 2.5)
	bus.emit_signal(&"feed_bag_picked", &"rye")
	bus.emit_signal(&"feed_manual", true)
	bus.emit_signal(&"feed_tapped", &"spoon", Vector2(120.0, 640.0))
	bus.emit_signal(&"feed_close_held")
	check_eq(got.size(), 6, "each signal arrives once")
	if got.size() == 6:
		check(got[0][1] == draft and got[0][2] == visuals, "feed_draft_changed carries the same draft and visuals")
		check_eq(got[1], [&"feed_op", &"pour_flour", 2.5], "feed_op carries the op and amount")
		check_eq(got[2], [&"feed_bag_picked", &"rye"], "feed_bag_picked carries the flour")
		check_eq(got[3], [&"feed_manual", true], "feed_manual carries the flag")
		check_eq(got[4], [&"feed_tapped", &"spoon", Vector2(120.0, 640.0)], "feed_tapped carries target and point")
		check_eq(got[5], [&"feed_close_held"], "feed_close_held carries nothing")
	bus.free()


# ------------------------------------------------------------------ JarDraft (§17.2)
func test_jar_draft_has_its_fields_constants_and_methods() -> void:
	if not require(&"p6d_contracts"):
		return
	var script: GDScript = load("res://src/sim/jar_draft.gd") as GDScript
	check_eq(script.get_global_name(), &"JarDraft", "class_name JarDraft")
	check_eq(script.get_instance_base_type(), &"RefCounted", "a RefCounted, never a Node (pure, never saved)")
	var props: Dictionary[String, String] = {}
	for p: Dictionary in script.get_script_property_list():
		props[String(p["name"])] = _type_name(p)
	var d := JarDraft.new()
	for f: String in JAR_DRAFT_FIELDS:
		var want: Array = JAR_DRAFT_FIELDS[f]
		if check(props.has(f), "JarDraft.%s exists" % f):
			check_eq(props[f], want[0], "JarDraft.%s is %s" % [f, want[0]])
			check_eq(d.get(f), want[1], "JarDraft.%s starts at %s" % [f, str(want[1])])
	_check_methods(script, JAR_DRAFT_METHODS, "JarDraft")
	check_eq(JarDraft.OPS, [&"pour_out", &"pour_flour", &"pour_water", &"stir", &"stir_to", &"band"],
		"the Bus.feed_op ids (§17.2)")
	check(not JarDraft.LID_OFF_OPS.has(JarDraft.OP_BAND), "the band moves with the lid on")
	check_eq(JarDraft.HINTS, [&"open_lid", &"pour_out", &"pour_flour", &"pour_water", &"stir", &"close_lid"],
		"next_hint()'s ids")
	check_eq(JarDraft.HOOCH_STATES, [&"none", &"on_top", &"poured", &"stirred"], "the hooch states")
	check_eq([JarDraft.CHOICE_POUR_OFF, JarDraft.CHOICE_STIR_IN], FeedAction.HOOCH_CHOICES, "the hooch choices")
	check_eq([JarDraft.COMMIT_FEED, JarDraft.COMMIT_ADJUST, JarDraft.COMMIT_NONE], [&"feed", &"adjust", &"none"],
		"commit_kind()'s ids")
	check_eq([JarDraft.LIMIT_FULL, JarDraft.LIMIT_SCRAPE], [&"full", &"scrape"], "last_limit's ids")
	check_eq(JarDraft.ENDINGS, [&"applied", &"canceled", &"refused", &"mold", &"expired"],
		"the five endings, kept (§16.5)")
	check_eq(JarDraft.RESUME_MAX_S, 600, "the 10 minutes, kept")
	check_eq(JarDraft.BAND_NOT_MOVED, -1.0, "a band not moved is -1")
	check_eq(JarDraft.LOOSE_SNAP_G, 0.5, "a loose remainder under 0.5 g snaps to 0")
	check(JarDraft.STIR_G_PER_CIRCLE > 0.0, "a stir circle mixes something (placeholder %.0f g)" % JarDraft.STIR_G_PER_CIRCLE)


func test_the_other_calls_exist_with_their_signatures() -> void:
	if not require(&"p6d_contracts"):
		return
	for path: String in OTHER_METHODS:
		var script: GDScript = load(path) as GDScript
		if check(script != null, "%s loads" % path):
			var sigs: Array[String] = []
			sigs.assign(OTHER_METHODS[path])
			_check_methods(script, sigs, path.get_file())


# ------------------------------------------------------------------ SimConstants and the recipe file
func test_the_6d_limits_equal_the_reference() -> void:
	if not require(&"p6d_contracts"):
		return
	var src: String = FileAccess.get_file_as_string(SIM_PY)
	var consts: Dictionary = (load("res://src/sim/sim_constants.gd") as GDScript).get_script_constant_map()
	var free: RegExMatch = RegEx.create_from_string("(?ms)^FREE\\s*=\\s*dict\\((.*?)\\)").search(src)
	if not check(free != null, "sim.py sets FREE"):
		return
	var found: Dictionary[String, float] = {}
	# A number may use an exponent: usual_eps is 1e-9 (QA-P6-51). Since spec v1.4 a knob may name a module constant
	# (capacity_g=BRIM_G); its value is that constant's own literal in sim.py.
	var knob: RegEx = RegEx.create_from_string("(\\w+)=([0-9.]+(?:[eE][-+]?[0-9]+)?|[A-Z][A-Z0-9_]*)")
	for m: RegExMatch in knob.search_all(free.get_string(1)):
		var value: String = m.get_string(2)
		if value.is_valid_float():
			found[m.get_string(1)] = value.to_float()
			continue
		var named: RegExMatch = RegEx.create_from_string("(?m)^%s\\s*=\\s*([0-9.]+)\\b" % value).search(src)
		if check(named != null, "sim.py sets %s as a number" % value):
			found[m.get_string(1)] = named.get_string(1).to_float()
	check_eq(found.size(), FREE_KNOBS.size(), "sim.py's FREE has %d knobs" % FREE_KNOBS.size())
	for k: String in FREE_KNOBS:
		var cname: String = FREE_KNOBS[k]
		if check(consts.has(cname), "SimConstants.%s exists" % cname) and check(found.has(k), "sim.py FREE.%s" % k):
			check_eq(float(consts[cname]), found[k], "SimConstants.%s equals sim.py's FREE['%s']" % [cname, k])
	check_eq(float(consts["JAR_CAPACITY_G"]), float(consts["BRIM_G"]), "the pour limit is the brim (Phase 8 wave 1)")
	for k: String in P_GUARDS:
		var m: RegExMatch = RegEx.create_from_string("\\b%s=([0-9.]+)" % k).search(src)
		var cname: String = P_GUARDS[k]
		if check(m != null, "sim.py's P sets %s" % k) and check(consts.has(cname), "SimConstants.%s exists" % cname):
			check_eq(float(consts[cname]), m.get_string(1).to_float(), "SimConstants.%s equals P['%s']" % [cname, k])


func test_the_recipe_file_equals_builtin() -> void:
	if not require(&"p6d_contracts"):
		return
	var file: FeedRecipe = GameSession.read_feed_recipe(GameSession.FEED_RECIPE_PATH)
	if not check(file != null, "data/feed_recipe.json reads and is valid"):
		return
	var code: FeedRecipe = FeedRecipe.builtin()
	check_eq(file.to_dict(), code.to_dict(), "builtin() equals the file field by field")
	check_eq(file.first_feed.journal_facts(), {"kept_g": 50.0, "flour_g": {"white_bread": 50.0}, "water_g": 50.0,
		"hooch_choice": "pour_off"}, "the first feed: 50 g kept, 50 g white_bread, 50 g water, pour off (§16.3)")
	# Mechanics §11 and progression §5: the 3.2 boundary. Traits keeps its own copy (sim code reads no file), and
	# the two are pinned equal here.
	check_eq(file.routine_big_ratio, 3.2, "routine_big_ratio is mechanics' 3.2")
	check_eq(Traits.ROUTINE_RATIO, file.routine_big_ratio, "Traits' energetic and patient split is the same 3.2")
	check(GameSession.read_feed_recipe("res://data/no_such_recipe.json") == null, "a missing file reads as null")
	var s := GameSession.new()
	check_eq(s.get_feed_recipe().to_dict(), code.to_dict(), "Session reads the file once")
	check(s.get_feed_recipe() == s.get_feed_recipe(), "and keeps it")
	s.free()
	var presets: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	check(presets.contains("data/*.json"), "every export preset ships data/*.json")


# ------------------------------------------------------------------ VisualParams' crumb and liquid (art-6d)
func test_visual_params_carry_crumb_and_liquid_at_rest() -> void:
	if not require(&"p6d_contracts"):
		return
	check_eq(VisualParams.PENDING_FIELDS,
		[&"surface_m", &"spill_g", &"hooch_m", &"side_density", &"side_size"] as Array[StringName],
		"only the Phase 8 fields wait for a shader")
	for f: StringName in [&"crumb", &"liquid"]:
		check(VisualParams.UNIFORMS.has(f) and not VisualParams.PENDING_UNIFORMS.has(f),
			"%s is a uniform since T2's shader declares it" % f)
	var v := VisualParams.new()
	check_eq([v.crumb, v.liquid], [0.0, 0.0], "both 0 by default")
	v.crumb = 0.5
	v.liquid = 0.25
	var c: VisualParams = v.copy()
	check_eq([c.crumb, c.liquid], [0.5, 0.25], "copy() carries them")
	var d: Dictionary = v.to_dict()
	check_eq([d.get("crumb"), d.get("liquid")], [0.5, 0.25], "to_dict() carries them")
	var vals: Dictionary[StringName, Variant] = StarterUniforms.values(v)
	check_eq([vals.get(&"crumb"), vals.get(&"liquid")], [0.5, 0.25], "StarterUniforms sets them")
	# p6d_core maps them (art §24.7.2): 0 on a usual paste, the crumb at 15%, the soup at its end.
	var env := EnvironmentState.new()
	var paste: VisualParams = VisualMapper.from_state(SimFixtures.mature(), env)
	check_eq([paste.crumb, paste.liquid], [0.0, 0.0], "a usual paste: both 0")
	var dry: VisualParams = VisualMapper.from_state(_dry(), env)
	check_eq([dry.crumb, dry.liquid], [1.0, 0.0], "15%: a full crumb")
	var soup: VisualParams = VisualMapper.from_state(_soup(), env)
	check_eq([soup.crumb, soup.liquid], [0.0, 1.0], "the soup: all liquid")


static func _dry() -> StarterState:
	var s: StarterState = SimFixtures.mature()
	s.culture_hydration = 15.0
	return s


static func _soup() -> StarterState:
	var s: StarterState = SimFixtures.mature()
	s.culture_hydration = 400.0
	return s


# ------------------------------------------------------------------ Session (§17.6)
func _adopted(case_name: String) -> GameSession:
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(fresh_dir(case_name)))
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	return s


## A session booted from `s`'s payload after `edits` changed it: {section: {key: value}}.
func _edited(s: GameSession, case_name: String, edits: Dictionary) -> GameSession:
	var payload: Dictionary = s.build_payload()
	for section: String in edits:
		var part: Dictionary = payload[section]
		var changes: Dictionary = edits[section]
		for k: String in changes:
			part[k] = changes[k]
	var fixture: String = fresh_dir(case_name + "_fixture") + "/fixture.json"
	write_text(fixture, JSON.stringify(payload))
	var m := GameSession.new()
	m.setup(FakeClock.new(T0), SaveStore.new(fresh_dir(case_name)))
	m.boot_from_fixture(fixture)
	return m


func test_begin_feed_refuses_in_the_contract_order() -> void:
	if not require(&"p6d_contracts"):
		return
	var unbooted := GameSession.new()
	var r: JarDraft = unbooted.begin_feed()
	check_eq(r.reason_key, GameSession.NOT_READY_KEY, "not booted")
	check(r.is_refused() and r.plan == null and r.jar_g == 0.0 and r.bags.is_empty(), "only the reason is set")
	unbooted.free()
	var first := GameSession.new()
	first.setup(FakeClock.new(T0), SaveStore.new(fresh_dir("p6d_demo")))
	first.boot()
	check(first.begin_demo(), "the tour's demo starter")
	check_eq(first.begin_feed().reason_key, GameSession.NOT_READY_KEY, "not during the demo")
	first.free()
	var s: GameSession = _adopted("p6d_refusals")
	check_eq(s.begin_feed().reason_key, &"", "an adopted starter can be fed")
	var moldy: GameSession = _edited(s, "p6d_moldy", {"starter": {"moldy": true}})
	check_eq(moldy.begin_feed().reason_key, GameAction.REASON_MOLDY, "moldy: discard, don't feed")
	var both: GameSession = _edited(s, "p6d_both", {"starter": {"moldy": true, "empty": true}})
	check_eq(both.begin_feed().reason_key, GameAction.REASON_MOLDY, "mold comes before the empty jar (hard rule 5)")
	var empty: GameSession = _edited(s, "p6d_empty", {"starter": {"empty": true}})
	var e: JarDraft = empty.begin_feed()
	check_eq(e.reason_key, GameAction.REASON_EMPTY_JAR, "an empty jar")
	check_eq(empty.jar_draft_visuals(e).to_dict(), empty.get_visuals().to_dict(), "a refused draft shows the live jar")
	check_eq(empty.jar_draft_visuals(null).to_dict(), empty.get_visuals().to_dict(), "and so does no draft")
	for m: GameSession in [moldy, both, empty, s]:
		m.free()


func test_begin_feed_measures_the_jar_and_writes_nothing() -> void:
	if not require(&"p6d_contracts"):
		return
	var s: GameSession = _adopted("p6d_begin")
	var before: String = payload_text(s.build_payload())
	var st: StarterState = s.get_starter()
	var d: JarDraft = s.begin_feed()
	check_eq([d.jar_g, d.kept_g, d.culture_hydration_pct], [st.mass_g, st.mass_g, st.culture_hydration],
		"the jar as it is")
	check_eq([d.hooch_state, d.hooch_g], [JarDraft.HOOCH_NONE, 0.0], "no visible hooch")
	check_eq([d.flours_g.size(), d.water_g, d.loose_g(), d.stirred, d.poured], [0, 0.0, 0.0, false, false],
		"nothing added")
	check_eq([d.lid_off, d.was_opened, d.band_k, d.last_limit], [false, false, JarDraft.BAND_NOT_MOVED, &""],
		"lid on, band where it was")
	check_eq(d.bags, s.counter_bags(), "the counter's bags")
	check_eq(s.counter_bags(), SimConstants.FLOUR_IDS, "all four flours in canonical order from the first feed (D-116)")
	check_eq(d.plan.to_dict(), s.repeat_feed_action().to_dict(), "the plan is the repeat plan")
	check(d.bags.has(d.bag) and d.bag == d.plan.main_flour(), "the bag is the plan's main flour")
	check(d.state_at_open != null and d.state_at_open.mass_g == st.mass_g, "a copy of the opening state")
	check_eq(d.commit_kind(), JarDraft.COMMIT_NONE, "a fresh draft commits nothing")
	check_eq(d.hydration_pct(), st.culture_hydration, "and its hydration is the starter's")
	var look: Dictionary = s.jar_draft_visuals(d).to_dict()
	check_eq([look.get("feed_active"), look.get("feed_mix")], [true, 1.0], "the counter is open, nothing loose")
	var plain: Dictionary = s.get_visuals().to_dict()
	look["feed_active"] = plain.get("feed_active")
	look["feed_mix"] = plain.get("feed_mix")
	check_eq(look, plain, "the jar looks as it is")
	check_eq(payload_text(s.build_payload()), before, "begin_feed() and the reads change nothing")
	s.free()


func test_begin_feed_with_visible_hooch_and_the_repeat_plan() -> void:
	if not require(&"p6d_contracts"):
		return
	var s: GameSession = _adopted("p6d_hooch")
	var fresh: GameSession = _edited(s, "p6d_fresh", {"starter": {"mass_g": 120.0, "hooch": 0.0},
		"history": {"last_feed": {}}})
	check_eq(fresh.repeat_feed_action().journal_facts(), {"kept_g": 50.0, "flour_g": {"white_bread": 50.0},
		"water_g": 50.0, "hooch_choice": "pour_off"}, "no feed with flour yet: the recipe's first feed")
	var last: Dictionary = {"kept_g": 30, "flour_g": {"rye": 60}, "water_g": 45, "hooch_choice": "pour_off"}
	var h: GameSession = _edited(s, "p6d_hooch_on", {"starter": {"mass_g": 100.0, "hooch": 0.5},
		"history": {"last_feed": last}})
	var d: JarDraft = h.begin_feed()
	check_eq(d.hooch_state, JarDraft.HOOCH_ON_TOP, "visible hooch sits on top")
	check_eq(d.hooch_g, 15.0, "0.3 x 0.5 x 100 g")
	check_eq(d.kept_g, 100.0, "the keep includes the hooch until it is poured")
	check_eq(d.to_action() == null, true, "nothing done yet")
	check_eq(h.repeat_feed_action().journal_facts(), {"kept_g": 30.0, "flour_g": {"rye": 60.0}, "water_g": 45.0,
		"hooch_choice": "pour_off"}, "last time's grams")
	var low: GameSession = _edited(s, "p6d_hooch_low", {"starter": {"mass_g": 40.0, "hooch": 0.5},
		"history": {"last_feed": last}})
	# A pour-off leaves 40 - 6 = 34 g, more than the 30 g keep; a stir-in plan would keep the hooch's grams too.
	check_eq(low.repeat_feed_action().kept_g, 30.0, "34 g after the pour-off still holds the 30 g keep")
	var tiny: GameSession = _edited(s, "p6d_hooch_tiny", {"starter": {"mass_g": 25.0, "hooch": 0.5},
		"history": {"last_feed": last}})
	check_eq(tiny.repeat_feed_action().journal_facts(), {"kept_g": 21.25, "flour_g": {"rye": 43.0},
		"water_g": 32.0, "hooch_choice": "pour_off"}, "25 g less 3.75 g of hooch: keep all 21.25 g, scaled")
	for m: GameSession in [fresh, h, low, tiny, s]:
		m.free()


# ------------------------------------------------------------------ debug flags (§17.7 point 4, D-116)
func test_max_fps_flag_is_debug_only_and_replaces_the_active_cap() -> void:
	if not require(&"p6d_contracts"):
		return
	check_eq(DevFlags.parse_args(["--max-fps=120"], true).max_fps, 120, "a debug build reads it")
	check_eq(DevFlags.parse_args(["--max-fps=120"], false).max_fps, 0, "a release build ignores it")
	for bad: String in ["0", "-30", "241", "120.5", "fast", ""]:
		check_eq(DevFlags.parse_args(["--max-fps=" + bad], true).max_fps, 0, "--max-fps=%s is ignored" % bad)
	check_eq(DevFlags.parse_args(["--max-fps=240"], true).max_fps, DevFlags.MAX_FPS_LIMIT, "up to 240")
	var was: int = Engine.max_fps
	var s := GameSession.new()
	check_eq(s.active_fps(), GameSession.ACTIVE_FPS, "no flag: ACTIVE_FPS")
	s._flags = DevFlags.parse_args(["--max-fps=120"], true)
	check_eq(s.active_fps(), 120, "the flag replaces it")
	s._on_interaction_started()
	check_eq(Engine.max_fps, 120, "and an interaction raises the cap to it")
	# D-124: the flag overrides the feed's rate too, on any screen.
	s.set_screen_refresh_hz(60.0)
	check_eq(s.feed_fps(), 120, "the flag replaces the feed's rate on a 60 Hz screen")
	s._flags = DevFlags.parse_args(["--max-fps=90"], true)
	s.set_screen_refresh_hz(120.0)
	check_eq(s.feed_fps(), 90, "and on a 120 Hz screen")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	check_eq(Engine.max_fps, 90, "a feed's hold raises the cap to it")
	s.free()
	Engine.max_fps = was
	var src: String = FileAccess.get_file_as_string("res://src/core/game_session.gd")
	check(src.contains("func active_fps() -> int:\n\tif OS.is_debug_build() and _flags.max_fps > 0:"),
		"active_fps() reads the flag only in a debug build")
	check(src.contains("func feed_fps() -> int:\n\tif OS.is_debug_build() and _flags.max_fps > 0:"),
		"feed_fps() reads the flag only in a debug build (D-124)")
	check(src.contains("\t\t_cap_held[source] = true\n\t\tif source == UI_CAP_SOURCE:\n\t\t\t_feed_cap = true\n"
		+ "\t\tEngine.max_fps = feed_fps() if _feed_cap else active_fps()"),
		"every held source, legacy included, gets feed_fps() during a feed and active_fps() otherwise")


func test_ignore_focus_loss_flag_keeps_a_windowed_run_in_the_foreground() -> void:
	if not require(&"p6d_contracts"):
		return
	check(DevFlags.parse_args(["--ignore-focus-loss"], true).ignore_focus_loss, "a debug build reads it")
	check(not DevFlags.parse_args(["--ignore-focus-loss"], false).ignore_focus_loss, "a release build ignores it")
	var plain: GameSession = _adopted("p6d_focus_plain")
	check(not plain.ignores_focus_loss(), "off by default")
	plain._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not plain._foreground, "without the flag, focus out is a background, as before")
	plain.free()
	var s: GameSession = _adopted("p6d_focus_flag")
	s._flags = DevFlags.parse_args(["--ignore-focus-loss"], true)
	check_eq(s.ignores_focus_loss(), not OS.has_feature("mobile"), "on on desktop")
	var before: String = payload_text(s.build_payload())
	s._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(s._foreground, "focus out is ignored")
	s._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(s._foreground, "and so is focus in")
	check_eq(payload_text(s.build_payload()), before, "nothing ran")
	s._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not s._foreground, "a pause is still a background")
	s.free()
	var src: String = FileAccess.get_file_as_string("res://src/core/game_session.gd")
	check(src.contains("return OS.is_debug_build() and _flags.ignore_focus_loss and not OS.has_feature(\"mobile\")"),
		"ignores_focus_loss() is debug and desktop only")


func test_the_contracts_milestone_landed() -> void:
	check(Milestones.has(&"p6d_contracts"), "p6d_contracts is in Milestones.LANDED")


# ---------------------------------------------------------------- helpers

func _check_methods(script: GDScript, want: Array[String], owner_name: String) -> void:
	var got: Dictionary[String, String] = {}
	for m: Dictionary in script.get_script_method_list():
		got[String(m["name"])] = _signature(m)
	for sig: String in want:
		var mname: String = sig.trim_prefix("static ").get_slice("(", 0)
		if check(got.has(mname), "%s.%s exists" % [owner_name, mname]):
			check_eq(got[mname].replace("(_", "(").replace(", _", ", "), sig.replace("(_", "(").replace(", _", ", "),
				"%s.%s signature" % [owner_name, mname])


static func _signature(m: Dictionary) -> String:
	var args: Array = m["args"]
	var defaults: Array = m["default_args"]
	var first_default: int = args.size() - defaults.size()
	var parts: PackedStringArray = []
	for i: int in args.size():
		var a: Dictionary = args[i]
		var text: String = "%s: %s" % [a["name"], _type_name(a)]
		if i >= first_default:
			var dv: Variant = defaults[i - first_default]
			text += " = %s" % (("&\"%s\"" % dv) if typeof(dv) == TYPE_STRING_NAME else str(dv))
		parts.append(text)
	var ret: Dictionary = m["return"]
	var prefix: String = "static " if int(m["flags"]) & METHOD_FLAG_STATIC else ""
	return "%s%s(%s) -> %s" % [prefix, m["name"], ", ".join(parts), _type_name(ret)]


## A readable type from a property, argument or return dictionary: the class for objects, Array[T] and
## Dictionary[K, V] for typed collections, void for a NIL return, else the Variant type's name.
static func _type_name(d: Dictionary) -> String:
	var t: int = int(d.get("type", TYPE_NIL))
	if t == TYPE_OBJECT:
		return String(d.get("class_name", "Object"))
	if t == TYPE_ARRAY and int(d.get("hint", 0)) == PROPERTY_HINT_ARRAY_TYPE:
		return "Array[%s]" % d.get("hint_string", "")
	if t == TYPE_DICTIONARY and int(d.get("hint", 0)) == PROPERTY_HINT_DICTIONARY_TYPE:
		return "Dictionary[%s]" % String(d.get("hint_string", "")).replace(";", ", ")
	if t == TYPE_NIL:
		return "void"
	return type_string(t)
