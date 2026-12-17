extends CoreCase
## Phase 6C contracts (D-088, D-094, D-107; architecture §14.4, §16.2, §16.3, §16.6; data-models §4.2, §7): the
## three hand-feed Bus signals, FeedDraft and FeedBounds with their fields, constants and signatures, the
## reference model's hand-feed numbers in SimConstants, VisualParams' feed fields, the Session calls and the six
## feed haptic moments. Owner: T1. T2 and T3 build on these; the bodies arrive with the core commit.

const BUS_SCRIPT: String = "res://src/core/bus.gd"
const SIM_PY: String = "res://tools/sim-reference/sim.py"

## §16.6: name, then each argument's name and type (a class name for objects).
const SIGNALS_6C: Dictionary[String, Array] = {
	"hand_feed_changed": [["draft", "FeedDraft"], ["visuals", "VisualParams"]],
	"hand_feed_input": [["step", "StringName"], ["amount", "float"]],
	"hand_feed_ended": [["ending", "StringName"]],
}

## Signatures as "name(arg: Type = default, ...) -> Return", with "static " in front for static methods.
const FEED_DRAFT_METHODS: Array[String] = [
	"static survives_resume(summary: CatchUpResult) -> bool",
	"is_refused() -> bool",
	"available_g() -> float",
	"set_kept(g: float) -> float",
	"add_flour(g: float) -> float",
	"add_water(g: float) -> float",
	"pour_hooch(g: float) -> float",
	"finish_hooch() -> void",
	"add_stir(amount: float) -> float",
	"set_band(k: float) -> float",
	"apply_input(input_step: StringName, amount: float) -> float",
	"can_advance() -> StringName",
	"limit_key() -> StringName",
	"bound_g(note_key: StringName) -> int",
	"notes() -> Array[StringName]",
	"back_step() -> StringName",
	"scale_g() -> int",
	"target_g(for_step: StringName) -> int",
	"to_action() -> FeedAction",
	"copy() -> FeedDraft",
]
const FEED_BOUNDS_METHODS: Array[String] = [
	"static hooch_g(s: StarterState) -> float",
	"static jar_g(s: StarterState, hooch_choice: StringName) -> float",
	"static cap(jar: float, kept_g: float, flour_g: float, water_g: float) -> PackedFloat64Array",
	"static check(action: FeedAction, state: StarterState) -> StringName",
	"static notes(kept_g: float, flour_g: float) -> Array[StringName]",
]
const OTHER_METHODS: Dictionary[String, Array] = {
	"res://src/sim/visual_mapper.gd": [
		"static during_feed(s: StarterState, env: EnvironmentState, draft: FeedDraft) -> VisualParams",
	],
	"res://src/sim/feed_amounts.gd": ["matches_any(feed: FeedAction) -> bool"],
	"res://src/core/game_session.gd": [
		"begin_hand_feed(flour_id: StringName, hydration_pct: float = 100.0, target_amount_id: StringName = &\"\")"
			+ " -> FeedDraft",
		"feed_draft_visuals(draft: FeedDraft) -> VisualParams",
	],
}
## data-models §4.2: field -> [type, default].
const FEED_DRAFT_FIELDS: Dictionary[String, Array] = {
	"step": ["StringName", &"open_lid"],
	"jar_g": ["float", 0.0],
	"hooch_g": ["float", 0.0],
	"hooch_poured_g": ["float", 0.0],
	"hooch_choice": ["StringName", &"pour_off"],
	"kept_g": ["float", 0.0],
	"flour_g": ["float", 0.0],
	"water_g": ["float", 0.0],
	"flour_id": ["StringName", &"white_bread"],
	"target": ["FeedAction", null],
	"stir": ["float", 0.0],
	"band_k": ["float", -1.0],
	"reason_key": ["StringName", &""],
}
## sim.py's HAND dict key -> the SimConstants name.
const HAND_KNOBS: Dictionary[String, String] = {
	"kept_min": "HAND_KEPT_MIN", "kept_max": "HAND_KEPT_MAX", "flour_min": "HAND_FLOUR_MIN",
	"flour_per_kept_min": "HAND_FLOUR_PER_KEPT_MIN", "hyd_min": "HAND_HYD_MIN", "hyd_max": "HAND_HYD_MAX",
	"total_max": "HAND_TOTAL_MAX", "note_ratio_min": "HAND_NOTE_RATIO_MIN", "note_ratio_max": "HAND_NOTE_RATIO_MAX",
}
## D-107: moment -> [its pulse, the existing moment it starts from]. Placeholders until the iPhone check.
const HAPTICS_6C: Dictionary[StringName, Array] = {
	&"feed_hold": [Vector2(10.0, 0.25), &"tap"],
	&"feed_tick": [Vector2(6.0, 0.15), &"tick"],
	&"feed_target": [Vector2(18.0, 0.35), &"mix"],
	&"feed_bound": [Vector2(10.0, 0.25), &"tap"],
	&"stir_circle": [Vector2(10.0, 0.25), &"tap"],
	&"stir_done": [Vector2(18.0, 0.35), &"mix"],
}


func test_the_hand_feed_signals_are_declared_as_the_contract_says() -> void:
	if not require(&"p6c_contracts"):
		return
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	if not check(script != null, "bus.gd loads"):
		return
	var declared: Dictionary[String, Array] = {}
	for s: Dictionary in script.get_script_signal_list():
		var args: Array = s["args"]
		declared[String(s["name"])] = args
	for sig: String in SIGNALS_6C:
		if not check(declared.has(sig), "Bus declares %s" % sig):
			continue
		var want: Array = SIGNALS_6C[sig]
		var got: Array = declared[sig]
		if not check_eq(got.size(), want.size(), "%s takes %d arguments" % [sig, want.size()]):
			continue
		for i: int in want.size():
			var w: Array = want[i]
			var g: Dictionary = got[i]
			check_eq([String(g["name"]), _type_name(g)], [w[0], w[1]], "%s argument %d" % [sig, i])


func test_the_signals_carry_their_values_end_to_end() -> void:
	if not require(&"p6c_contracts"):
		return
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	var bus: Node = script.new()
	var got: Array = []
	bus.connect(&"hand_feed_changed", func(d: FeedDraft, v: VisualParams) -> void:
		got.append([&"hand_feed_changed", d, v]))
	bus.connect(&"hand_feed_input", func(step: StringName, amount: float) -> void:
		got.append([&"hand_feed_input", step, amount]))
	bus.connect(&"hand_feed_ended", func(ending: StringName) -> void: got.append([&"hand_feed_ended", ending]))
	var draft := FeedDraft.new()
	var visuals := VisualParams.new()
	bus.emit_signal(&"hand_feed_changed", draft, visuals)
	bus.emit_signal(&"hand_feed_input", &"flour", 2.5)
	bus.emit_signal(&"hand_feed_ended", FeedDraft.ENDING_CANCELED)
	check_eq(got.size(), 3, "each signal arrives once")
	if got.size() == 3:
		check(got[0][1] == draft and got[0][2] == visuals, "hand_feed_changed carries the same draft and visuals")
		check_eq(got[1], [&"hand_feed_input", &"flour", 2.5], "hand_feed_input carries the step and amount")
		check_eq(got[2], [&"hand_feed_ended", &"canceled"], "hand_feed_ended carries the ending")
	bus.free()


func test_feed_draft_has_its_fields_constants_and_methods() -> void:
	if not require(&"p6c_contracts"):
		return
	var script: GDScript = load("res://src/sim/feed_draft.gd") as GDScript
	check_eq(script.get_global_name(), &"FeedDraft", "class_name FeedDraft")
	check_eq(script.get_instance_base_type(), &"RefCounted", "a RefCounted, never a Node (pure, never saved)")
	var props: Dictionary[String, String] = {}
	for p: Dictionary in script.get_script_property_list():
		props[String(p["name"])] = _type_name(p)
	var d := FeedDraft.new()
	for f: String in FEED_DRAFT_FIELDS:
		var want: Array = FEED_DRAFT_FIELDS[f]
		if check(props.has(f), "FeedDraft.%s exists" % f):
			check_eq(props[f], want[0], "FeedDraft.%s is %s" % [f, want[0]])
			check_eq(d.get(f), want[1], "FeedDraft.%s starts at %s" % [f, str(want[1])])
	_check_methods(script, FEED_DRAFT_METHODS, "FeedDraft")
	# The steps in mechanics §15.2's order, the endings of §16.5, and the 10-minute window.
	var steps: Array[StringName] = [&"open_lid", &"hooch", &"discard", &"flour", &"water", &"stir", &"band",
		&"close_lid"]
	check_eq(FeedDraft.STEPS, steps, "the eight steps in order")
	check_eq([FeedDraft.STEP_OPEN_LID, FeedDraft.STEP_HOOCH, FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR,
		FeedDraft.STEP_WATER, FeedDraft.STEP_STIR, FeedDraft.STEP_BAND, FeedDraft.STEP_CLOSE_LID], steps,
		"one constant per step")
	check_eq(FeedDraft.STEP_DONE, &"done", "the flow's end (§16.5)")
	var endings: Array[StringName] = [&"applied", &"canceled", &"refused", &"mold", &"expired"]
	check_eq(FeedDraft.ENDINGS, endings, "the five endings")
	check_eq([FeedDraft.ENDING_APPLIED, FeedDraft.ENDING_CANCELED, FeedDraft.ENDING_REFUSED, FeedDraft.ENDING_MOLD,
		FeedDraft.ENDING_EXPIRED], endings, "one constant per ending")
	check_eq(FeedDraft.RESUME_MAX_S, 600, "10 minutes (D-094)")
	check_eq(FeedDraft.BAND_SKIPPED, -1.0, "a skipped band is -1")
	check_eq([FeedDraft.HOOCH_POUR_OFF, FeedDraft.HOOCH_STIR_IN], FeedAction.HOOCH_CHOICES, "the hooch choices")
	check_eq(FeedDraft.WAIT_STIR, &"stir_unfinished", "Stir's wait, not a copy key")


func test_the_draft_keys_are_narratives_copy_keys() -> void:
	if not require(&"p6c_contracts"):
		return
	var keys: Array[StringName] = [FeedDraft.NOTE_KEEP_MIN, FeedDraft.NOTE_KEEP_MAX, FeedDraft.NOTE_FLOUR_MIN,
		FeedDraft.NOTE_FLOUR_MAX, FeedDraft.NOTE_WATER_MIN, FeedDraft.NOTE_WATER_MAX, FeedDraft.NOTE_TOTAL_MIN,
		FeedDraft.NOTE_TOTAL_MAX, FeedDraft.NOTE_THIN, FeedDraft.NOTE_BIG]
	var csv: String = FileAccess.get_file_as_string("res://src/i18n/en.csv")
	for k: StringName in keys:
		check(String(k).begins_with("HAND_NOTE_"), "%s is a hand note" % k)
		check(csv.contains("\n%s," % k), "%s is in en.csv" % k)


func test_feed_bounds_mirrors_the_reference_numbers() -> void:
	if not require(&"p6c_contracts"):
		return
	var script: GDScript = load("res://src/sim/feed_bounds.gd") as GDScript
	check_eq(script.get_global_name(), &"FeedBounds", "class_name FeedBounds")
	check_eq(script.get_instance_base_type(), &"RefCounted", "a RefCounted")
	_check_methods(script, FEED_BOUNDS_METHODS, "FeedBounds")
	check_eq(FeedBounds.TOTAL_MIN_G, 50.0, "the 50 g visual floor")
	check(FeedBounds.CHECK_TOL_G > 0.0 and FeedBounds.CHECK_TOL_G < 0.5, "check()'s tolerance is under 0.5 g")
	check_eq([FeedBounds.NOTE_THIN, FeedBounds.NOTE_BIG], [&"thin_feed", &"big_feed"], "the reference's note ids")
	# Every HAND knob and HOOCH_MASS_FRAC equal sim.py's, read from the reference model's own source.
	var src: String = FileAccess.get_file_as_string(SIM_PY)
	var frac: RegExMatch = RegEx.create_from_string("(?m)^HOOCH_MASS_FRAC\\s*=\\s*([0-9.]+)").search(src)
	if check(frac != null, "sim.py sets HOOCH_MASS_FRAC"):
		check_eq(frac.get_string(1).to_float(), SimConstants.HOOCH_MASS_FRAC, "HOOCH_MASS_FRAC equals sim.py")
	var hand: RegExMatch = RegEx.create_from_string("(?ms)^HAND\\s*=\\s*dict\\((.*?)\\)").search(src)
	if not check(hand != null, "sim.py sets HAND"):
		return
	var found: Dictionary[String, float] = {}
	for m: RegExMatch in RegEx.create_from_string("(\\w+)=([0-9.]+)").search_all(hand.get_string(1)):
		found[m.get_string(1)] = m.get_string(2).to_float()
	check_eq(found.size(), HAND_KNOBS.size(), "sim.py's HAND has %d knobs" % HAND_KNOBS.size())
	var consts: Dictionary = (load("res://src/sim/sim_constants.gd") as GDScript).get_script_constant_map()
	for k: String in HAND_KNOBS:
		var cname: String = HAND_KNOBS[k]
		if check(consts.has(cname), "SimConstants.%s exists" % cname) and check(found.has(k), "sim.py HAND.%s" % k):
			check_eq(float(consts[cname]), found[k], "SimConstants.%s equals sim.py's HAND['%s']" % [cname, k])


func test_visual_params_carry_the_feed_fields_at_rest() -> void:
	if not require(&"p6c_contracts"):
		return
	var feed_fields: Array[StringName] = [&"feed_active", &"feed_flour_m", &"feed_water_m", &"feed_mix"]
	for f: StringName in feed_fields:
		check(VisualParams.UNIFORMS.has(f) or VisualParams.PENDING_UNIFORMS.has(f),
			"%s is a uniform or pending one (T2 declares it, then T1 moves it)" % f)
	var v := VisualParams.new()
	check_eq([v.feed_active, v.feed_flour_m, v.feed_water_m, v.feed_mix], [false, 0.0, 0.0, 0.0],
		"all false and 0 outside a hand feed")
	v.feed_active = true
	v.feed_flour_m = 0.01
	v.feed_water_m = 0.02
	v.feed_mix = 0.5
	var c: VisualParams = v.copy()
	check_eq([c.feed_active, c.feed_flour_m, c.feed_water_m, c.feed_mix], [true, 0.01, 0.02, 0.5], "copy() carries them")
	var d: Dictionary = v.to_dict()
	check_eq([d.get("feed_active"), d.get("feed_mix")], [true, 0.5], "to_dict() carries them")
	# from_state() never sets them: every existing look is unchanged.
	var s: StarterState = SimFixtures.mature()
	var rest: VisualParams = VisualMapper.from_state(s, EnvironmentState.new())
	check_eq([rest.feed_active, rest.feed_flour_m, rest.feed_water_m, rest.feed_mix], [false, 0.0, 0.0, 0.0],
		"from_state() leaves them at rest")


func test_the_other_calls_exist_with_their_signatures() -> void:
	if not require(&"p6c_contracts"):
		return
	for path: String in OTHER_METHODS:
		var script: GDScript = load(path) as GDScript
		if check(script != null, "%s loads" % path):
			var sigs: Array[String] = []
			sigs.assign(OTHER_METHODS[path])
			_check_methods(script, sigs, path.get_file())
	# The Session calls answer on a booted game, read-only.
	var dir: String = fresh_dir("p6c_contracts")
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(dir))
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	var before: String = payload_text(s.build_payload())
	var draft: FeedDraft = s.begin_hand_feed(&"white_bread")
	check(draft != null, "begin_hand_feed() returns a draft")
	check(s.feed_draft_visuals(draft) != null, "feed_draft_visuals() returns visuals")
	check(s.feed_draft_visuals(null) != null, "and the live visuals without a draft")
	check_eq(payload_text(s.build_payload()), before, "neither changes the game")
	s.free()


func test_the_feed_moments_pulse_through_the_feedback_path() -> void:
	if not require(&"p6c_contracts"):
		return
	var moments: Array[StringName] = []
	moments.assign(HAPTICS_6C.keys())
	for m: StringName in moments:
		if not check(Haptics.PATTERNS.has(m), "Haptics.PATTERNS has %s" % m):
			continue
		var want: Vector2 = HAPTICS_6C[m][0]
		var like: StringName = HAPTICS_6C[m][1]
		check_eq(Haptics.PATTERNS[m], want, "%s is %d ms at %.2f" % [m, roundi(want.x), want.y])
		check_eq(Haptics.PATTERNS[m], Haptics.PATTERNS[like], "%s starts at %s's pulse" % [m, like])
	check(Haptics.PATTERNS.has(&"settle"), "the applied feed keeps settle")
	var buzz := HapticsBackend.new()
	var dir: String = fresh_dir("haptics_6c")
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"), null, buzz)
	s.boot()
	for m: StringName in moments:
		check(s.on_feedback(m), "%s pulses" % m)
	check_eq(buzz.pulses.size(), moments.size(), "one pulse each")
	s.get_settings().haptics = false
	for m: StringName in moments:
		check(not s.on_feedback(m), "%s is quiet with haptics off" % m)
	check_eq(buzz.pulses.size(), moments.size(), "still one pulse each")
	s.free()


# ---------------------------------------------------------------- helpers

func _check_methods(script: GDScript, want: Array[String], owner_name: String) -> void:
	var got: Dictionary[String, String] = {}
	for m: Dictionary in script.get_script_method_list():
		got[String(m["name"])] = _signature(m)
	for sig: String in want:
		var mname: String = sig.trim_prefix("static ").get_slice("(", 0)
		if check(got.has(mname), "%s.%s exists" % [owner_name, mname]):
			check_eq(got[mname], sig, "%s.%s signature" % [owner_name, mname])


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


## A readable type from a property, argument or return dictionary: the class for objects, Array[T] for typed
## arrays, void for a NIL return, else the Variant type's name.
static func _type_name(d: Dictionary) -> String:
	var t: int = int(d.get("type", TYPE_NIL))
	if t == TYPE_OBJECT:
		return String(d.get("class_name", "Object"))
	if t == TYPE_ARRAY and int(d.get("hint", 0)) == PROPERTY_HINT_ARRAY_TYPE:
		return "Array[%s]" % d.get("hint_string", "")
	if t == TYPE_NIL:
		return "void"
	return type_string(t)
