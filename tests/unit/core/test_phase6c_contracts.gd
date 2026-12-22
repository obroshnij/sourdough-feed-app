extends CoreCase
## Phase 6C contracts (D-088, D-094, D-107; architecture §14.4, §16.3, §16.5; data-models §7), what 6D kept: the
## hand_feed_ended signal, the reference model's HOOCH_MASS_FRAC in SimConstants, VisualParams' feed fields and
## the hand feed's haptic moments. 6D's wave 3 (architecture §17.9) deleted the rest; the last test proves it is
## gone. Owner: T1.

const BUS_SCRIPT: String = "res://src/core/bus.gd"
const SIM_PY: String = "res://tools/sim-reference/sim.py"

## D-107: moment -> [its pulse, the existing moment it starts from]. Placeholders until the iPhone check.
## feed_target went with 6C's targets (D-121).
const HAPTICS_6C: Dictionary[StringName, Array] = {
	&"feed_hold": [Vector2(10.0, 0.25), &"tap"],
	&"feed_tick": [Vector2(6.0, 0.15), &"tick"],
	&"feed_bound": [Vector2(10.0, 0.25), &"tap"],
	&"stir_circle": [Vector2(10.0, 0.25), &"tap"],
	&"stir_done": [Vector2(18.0, 0.35), &"mix"],
}
## What wave 3 deleted: files, then script -> methods or constants that must be gone.
const GONE_FILES: Array[String] = [
	"res://src/sim/feed_draft.gd", "res://src/sim/feed_bounds.gd", "res://src/sim/feed_amounts.gd",
	"res://src/sim/feed_amount.gd", "res://data/feed_amounts.json",
]
const GONE_METHODS: Dictionary[String, Array] = {
	"res://src/core/game_session.gd": [
		"begin_hand_feed", "feed_draft_visuals", "get_feed_amounts", "read_feed_amounts", "preview_amount",
		"amount_for", "_routine_note_allowed", "_note_routine_hint",
	],
	"res://src/sim/visual_mapper.gd": ["during_feed", "_blend_look"],
}
const GONE_CONSTANTS: Dictionary[String, Array] = {
	"res://src/core/game_session.gd": ["FEED_AMOUNTS_PATH"],
	"res://src/sim/sim_constants.gd": [
		"HAND_KEPT_MIN", "HAND_KEPT_MAX", "HAND_FLOUR_MIN", "HAND_FLOUR_PER_KEPT_MIN", "HAND_HYD_MIN",
		"HAND_HYD_MAX", "HAND_TOTAL_MAX", "HAND_NOTE_RATIO_MIN", "HAND_NOTE_RATIO_MAX",
	],
}


func test_hand_feed_ended_is_declared_and_carries_its_ending() -> void:
	if not require(&"p6c_contracts"):
		return
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	if not check(script != null, "bus.gd loads"):
		return
	var declared: Dictionary[String, Array] = {}
	for s: Dictionary in script.get_script_signal_list():
		var args: Array = s["args"]
		declared[String(s["name"])] = args
	if check(declared.has("hand_feed_ended"), "Bus declares hand_feed_ended"):
		var args: Array = declared["hand_feed_ended"]
		if check_eq(args.size(), 1, "hand_feed_ended takes one argument"):
			var a: Dictionary = args[0]
			check_eq([String(a["name"]), _type_name(a)], ["ending", "StringName"], "hand_feed_ended(ending)")
	for gone: String in ["hand_feed_changed", "hand_feed_input"]:
		check(not declared.has(gone), "6C's %s went in wave 3" % gone)
	var bus: Node = script.new()
	var got: Array = []
	bus.connect(&"hand_feed_ended", func(ending: StringName) -> void: got.append(ending))
	bus.emit_signal(&"hand_feed_ended", JarDraft.ENDING_CANCELED)
	check_eq(got, [&"canceled"], "hand_feed_ended arrives once with the ending")
	bus.free()


func test_hooch_mass_frac_mirrors_the_reference() -> void:
	if not require(&"p6c_contracts"):
		return
	var src: String = FileAccess.get_file_as_string(SIM_PY)
	var frac: RegExMatch = RegEx.create_from_string("(?m)^HOOCH_MASS_FRAC\\s*=\\s*([0-9.]+)").search(src)
	if check(frac != null, "sim.py sets HOOCH_MASS_FRAC"):
		check_eq(frac.get_string(1).to_float(), SimConstants.HOOCH_MASS_FRAC, "HOOCH_MASS_FRAC equals sim.py")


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


func test_wave_3_removed_the_6a_and_6c_code() -> void:
	if not require(&"p6d_core"):
		return
	for path: String in GONE_FILES:
		check(not FileAccess.file_exists(path), "%s is gone" % path)
	for path: String in GONE_METHODS:
		var script: GDScript = load(path) as GDScript
		if not check(script != null, "%s loads" % path):
			continue
		var names: Dictionary[String, bool] = {}
		for m: Dictionary in script.get_script_method_list():
			names[String(m["name"])] = true
		for mname: String in GONE_METHODS[path]:
			check(not names.has(mname), "%s.%s is gone" % [path.get_file(), mname])
	for path: String in GONE_CONSTANTS:
		var consts: Dictionary = (load(path) as GDScript).get_script_constant_map()
		for cname: String in GONE_CONSTANTS[path]:
			check(not consts.has(cname), "%s.%s is gone" % [path.get_file(), cname])
	check(not Haptics.PATTERNS.has(&"feed_target"), "the feed_target haptic is gone (D-121)")
	var fields: Array[String] = []
	for p: Dictionary in (load("res://src/sim/feed_preview.gd") as GDScript).get_script_property_list():
		fields.append(String(p["name"]))
	check(not fields.has("amount_id"), "FeedPreview.amount_id is gone")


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
