extends CoreCase
## Phase 6B contracts (D-088, D-089, D-096, D-099, D-104; architecture §14.4, §15.8): the seven hold and lid Bus
## signals, the trend threshold in SimConstants next to the reference model's, the two hold coach "seen" flags in
## settings, and the four lid and hold haptic moments. Owner: T1. T2 and T3 build on these.

const BUS_SCRIPT: String = "res://src/core/bus.gd"
const SIM_PY: String = "res://tools/sim-reference/sim.py"
## §15.8: name, then each argument's name and type.
const SIGNALS_6B: Dictionary[String, Array] = {
	"jar_hold_requested": [["held", TYPE_BOOL]],
	"jar_hold_nudge": [["action", TYPE_STRING_NAME]],
	"jar_hold_changed": [["state", TYPE_STRING_NAME]],
	"jar_hold_allowed": [["allowed", TYPE_BOOL]],
	"lid_requested": [["open", TYPE_BOOL]],
	"lid_changed": [["state", TYPE_STRING_NAME], ["cause", TYPE_STRING_NAME]],
	# D-099: view to ui, so the hold bar dims Closer and Farther (ux §23.4).
	"jar_hold_zoom_changed": [["can_zoom_in", TYPE_BOOL], ["can_zoom_out", TYPE_BOOL]],
}
## The 6B haptic moments: moment -> [its pulse, the existing moment it starts from]. Placeholders until judged on
## the iPhone. D-099: the lid's two, medium (mix). D-104: the lift, medium (lid_free), and the set down, light (tap).
const HAPTICS_6B: Dictionary[StringName, Array] = {
	&"lid_free": [Vector2(18.0, 0.35), &"mix"],
	&"lid_snug": [Vector2(18.0, 0.35), &"mix"],
	&"jar_lift": [Vector2(18.0, 0.35), &"lid_free"],
	&"jar_set_down": [Vector2(10.0, 0.25), &"tap"],
}


func test_the_hold_and_lid_signals_are_declared_as_the_contract_says() -> void:
	if not require(&"p6b_contracts"):
		return
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	if not check(script != null, "bus.gd loads"):
		return
	var declared: Dictionary[String, Array] = {}
	for s: Dictionary in script.get_script_signal_list():
		var args: Array = s["args"]
		declared[String(s["name"])] = args
	for sig: String in SIGNALS_6B:
		if not check(declared.has(sig), "Bus declares %s" % sig):
			continue
		var want: Array = SIGNALS_6B[sig]
		var got: Array = declared[sig]
		if not check_eq(got.size(), want.size(), "%s takes %d arguments" % [sig, want.size()]):
			continue
		for i: int in want.size():
			var w: Array = want[i]
			var g: Dictionary = got[i]
			check_eq([String(g["name"]), int(g["type"])], [w[0], w[1]], "%s argument %d" % [sig, i])


func test_the_signals_carry_their_values_end_to_end() -> void:
	if not require(&"p6b_contracts"):
		return
	# A fresh Bus node: what one side emits is what the other side receives (QA-P5-7's kind of break).
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	var bus: Node = script.new()
	var got: Array = []
	bus.connect(&"jar_hold_requested", func(held: bool) -> void: got.append([&"jar_hold_requested", held]))
	bus.connect(&"jar_hold_nudge", func(action: StringName) -> void: got.append([&"jar_hold_nudge", action]))
	bus.connect(&"jar_hold_changed", func(state: StringName) -> void: got.append([&"jar_hold_changed", state]))
	bus.connect(&"jar_hold_allowed", func(allowed: bool) -> void: got.append([&"jar_hold_allowed", allowed]))
	bus.connect(&"lid_requested", func(open: bool) -> void: got.append([&"lid_requested", open]))
	bus.connect(&"lid_changed", func(state: StringName, cause: StringName) -> void:
		got.append([&"lid_changed", state, cause]))
	bus.connect(&"jar_hold_zoom_changed", func(can_in: bool, can_out: bool) -> void:
		got.append([&"jar_hold_zoom_changed", can_in, can_out]))
	bus.emit_signal(&"jar_hold_requested", true)
	bus.emit_signal(&"jar_hold_nudge", &"zoom_in")
	bus.emit_signal(&"jar_hold_changed", &"lifting")
	bus.emit_signal(&"jar_hold_allowed", false)
	bus.emit_signal(&"lid_requested", false)
	bus.emit_signal(&"lid_changed", &"off", &"assist")
	# Held at 1x: Closer can step, Farther can't. Then at the CLOSE_M stop: the reverse.
	bus.emit_signal(&"jar_hold_zoom_changed", true, false)
	bus.emit_signal(&"jar_hold_zoom_changed", false, true)
	check_eq(got, [
		[&"jar_hold_requested", true], [&"jar_hold_nudge", &"zoom_in"], [&"jar_hold_changed", &"lifting"],
		[&"jar_hold_allowed", false], [&"lid_requested", false], [&"lid_changed", &"off", &"assist"],
		[&"jar_hold_zoom_changed", true, false], [&"jar_hold_zoom_changed", false, true],
	], "each signal arrives once, with its values, in order")
	bus.free()


func test_the_trend_threshold_lives_in_sim_constants_and_matches_the_reference() -> void:
	if not require(&"p6b_contracts"):
		return
	check_eq(SimConstants.TEMP_TREND_C, 2.0, "2 °C (D-091)")
	var snapshot: GDScript = load("res://src/sim/starter_snapshot.gd") as GDScript
	check(not snapshot.get_script_constant_map().has("TREND_THRESHOLD_C"), "StarterSnapshot keeps no copy (D-096)")
	# The same number as sim.py's TEMP_TREND_C, read from the reference model's own source.
	check(FileAccess.file_exists(SIM_PY), "the reference model is in the repo")
	var m: RegExMatch = RegEx.create_from_string("(?m)^TEMP_TREND_C\\s*=\\s*([0-9.]+)").search(
		FileAccess.get_file_as_string(SIM_PY))
	if check(m != null, "sim.py sets TEMP_TREND_C"):
		check_eq(m.get_string(1).to_float(), SimConstants.TEMP_TREND_C, "SimConstants equals sim.py")
	# trend_of reads it: just past the threshold flips, at it stays steady.
	var t: float = SimConstants.TEMP_TREND_C
	check_eq(StarterSnapshot.trend_of(22.0 - t, 22.0), &"steady", "at the threshold: steady")
	check_eq(StarterSnapshot.trend_of(22.0 - t - 0.01, 22.0), &"warming", "just past it: warming")
	check_eq(StarterSnapshot.trend_of(22.0 + t + 0.01, 22.0), &"cooling", "just past it the other way: cooling")


func test_the_hold_coach_flag_is_optional_on_load_and_round_trips() -> void:
	if not require(&"p6b_contracts"):
		return
	var dir: String = fresh_dir("hold_coach")
	# A settings file from before 6B: no hold_coach_seen key, and a text_scale key Phase 8 drops (it loads quietly).
	var old_path: String = dir + "/old.cfg"
	var old := ConfigFile.new()
	old.set_value(SettingsStore.SECTION, "text_scale", 1.25)
	old.set_value(SettingsStore.SECTION, "haptics", false)
	old.set_value(SettingsStore.SECTION, "alert_offer", String(SettingsStore.ALERT_OFFER_DONE))
	check_eq(old.save(old_path), OK, "an old file written")
	var a := SettingsStore.new(old_path)
	a.load_settings()
	check_eq(a.hold_coach_seen, false, "a missing key reads false")
	check_eq([a.haptics, a.alert_offer], [false, SettingsStore.ALERT_OFFER_DONE],
		"and the rest of the old file still loads")
	# Seen, saved, read back.
	a.hold_coach_seen = true
	check_eq(a.save_settings(), OK, "saved")
	var b := SettingsStore.new(old_path)
	b.load_settings()
	check_eq(b.hold_coach_seen, true, "seen survives a relaunch")
	# A wrong type falls back to the default, like every other flag.
	var bad := ConfigFile.new()
	bad.set_value(SettingsStore.SECTION, "hold_coach_seen", "yes")
	check_eq(bad.save(dir + "/bad.cfg"), OK, "a bad file written")
	var c := SettingsStore.new(dir + "/bad.cfg")
	c.load_settings()
	check_eq(c.hold_coach_seen, false, "a string is not a bool: false")
	# Erase all data shows the coach again.
	check_eq(b.erase(), OK, "erased")
	check_eq(b.hold_coach_seen, false, "erase sets it back to false")


func test_the_hold_coach_flag_goes_through_session_and_never_into_the_save() -> void:
	if not require(&"p6b_contracts"):
		return
	var clock := FakeClock.new(T0)
	var cfg: String = fresh_dir("coach_cfg") + "/s.cfg"
	var save_dir: String = fresh_dir("coach_save")
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(save_dir), SettingsStore.new(cfg))
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	check_eq(s.get_settings().hold_coach_seen, false, "not seen on a new game")
	s.get_settings().hold_coach_seen = true
	check_eq(s.save_settings(), OK, "T3 marks it seen")
	var payload: String = payload_text(s.build_payload())
	check(not payload.contains("hold_coach"), "the save never carries it")
	check_eq(SaveCodec.CURRENT_VERSION, 1, "no save version bump (D-096)")
	s.on_background()
	s.free()
	# A relaunch: Session.start() loads settings.cfg right after setup(), so do the same here.
	var settings := SettingsStore.new(cfg)
	settings.load_settings()
	var again := GameSession.new()
	again.setup(clock, SaveStore.new(save_dir), settings)
	again.boot()
	check_eq(again.get_settings().hold_coach_seen, true, "a relaunch remembers it")
	check_eq(again.erase_all_data(), OK, "Erase all data")
	check_eq(again.get_settings().hold_coach_seen, false, "and then the coach shows again")
	again.free()


func test_the_hold_invite_flag_is_optional_on_load_and_round_trips() -> void:
	if not require(&"p6b_contracts"):
		return
	var dir: String = fresh_dir("hold_invite")
	# A settings file from before D-099: hold_coach_seen is there, hold_invite_seen isn't.
	var old_path: String = dir + "/old.cfg"
	var old := ConfigFile.new()
	old.set_value(SettingsStore.SECTION, "text_scale", 1.5)
	old.set_value(SettingsStore.SECTION, "hold_coach_seen", true)
	check_eq(old.save(old_path), OK, "an old file written")
	var a := SettingsStore.new(old_path)
	a.load_settings()
	check_eq(a.hold_invite_seen, false, "a missing key reads false")
	check_eq(a.hold_coach_seen, true, "and the rest of the old file still loads")
	# Seen, saved, read back. The two flags are separate keys: one never sets the other.
	a.hold_invite_seen = true
	a.hold_coach_seen = false
	check_eq(a.save_settings(), OK, "saved")
	var written := ConfigFile.new()
	check_eq(written.load(old_path), OK, "the saved file reads")
	check_eq(written.get_value(SettingsStore.SECTION, "hold_invite_seen", null), true, "its own key in the file")
	var b := SettingsStore.new(old_path)
	b.load_settings()
	check_eq([b.hold_invite_seen, b.hold_coach_seen], [true, false], "invite seen, held not: both survive a relaunch")
	# A wrong type falls back to the default, like every other flag.
	for bad_value: Variant in ["yes", 1, 1.0]:
		var bad := ConfigFile.new()
		bad.set_value(SettingsStore.SECTION, "hold_invite_seen", bad_value)
		check_eq(bad.save(dir + "/bad.cfg"), OK, "a bad file written")
		var c := SettingsStore.new(dir + "/bad.cfg")
		c.load_settings()
		check_eq(c.hold_invite_seen, false, "%s (%s) is not a bool: false" % [str(bad_value),
			type_string(typeof(bad_value))])
	# reset_to_defaults and Erase all data both show the invite again.
	b.reset_to_defaults()
	check_eq(b.hold_invite_seen, false, "reset_to_defaults sets it back to false")
	b.hold_invite_seen = true
	check_eq(b.erase(), OK, "erased")
	check_eq(b.hold_invite_seen, false, "erase sets it back to false")
	check(not FileAccess.file_exists(old_path), "and the file is gone")


func test_the_hold_invite_flag_goes_through_session_and_never_into_the_save() -> void:
	if not require(&"p6b_contracts"):
		return
	var clock := FakeClock.new(T0)
	var cfg: String = fresh_dir("invite_cfg") + "/s.cfg"
	var save_dir: String = fresh_dir("invite_save")
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(save_dir), SettingsStore.new(cfg))
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	check_eq(s.get_settings().hold_invite_seen, false, "not seen on a new game")
	s.get_settings().hold_invite_seen = true
	check_eq(s.save_settings(), OK, "T3 marks it seen")
	var payload: String = payload_text(s.build_payload())
	check(not payload.contains("invite_seen"), "the save never carries it")
	check_eq(SaveCodec.CURRENT_VERSION, 1, "no save version bump (D-099)")
	s.on_background()
	s.free()
	# A relaunch: Session.start() loads settings.cfg right after setup(), so do the same here.
	var settings := SettingsStore.new(cfg)
	settings.load_settings()
	var again := GameSession.new()
	again.setup(clock, SaveStore.new(save_dir), settings)
	again.boot()
	check_eq(again.get_settings().hold_invite_seen, true, "a relaunch remembers it")
	check_eq(again.get_settings().hold_coach_seen, false, "and leaves the held coach unseen")
	check_eq(again.erase_all_data(), OK, "Erase all data")
	check_eq(again.get_settings().hold_invite_seen, false, "and then the invite shows again")
	again.free()


func test_the_lid_and_hold_moments_pulse_through_the_feedback_path() -> void:
	if not require(&"p6b_contracts"):
		return
	var moments: Array[StringName] = []
	moments.assign(HAPTICS_6B.keys())
	for m: StringName in moments:
		if not check(Haptics.PATTERNS.has(m), "Haptics.PATTERNS has %s" % m):
			continue
		var want: Vector2 = HAPTICS_6B[m][0]
		var like: StringName = HAPTICS_6B[m][1]
		check_eq(Haptics.PATTERNS[m], want, "%s is %d ms at %.2f" % [m, roundi(want.x), want.y])
		check_eq(Haptics.PATTERNS[m], Haptics.PATTERNS[like], "%s starts at %s's pulse" % [m, like])
	# What Bus.feedback reaches: Session.on_feedback, a pulse with the table's values when haptics are on.
	var buzz := HapticsBackend.new()
	var dir: String = fresh_dir("haptics_6b")
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"), null, buzz)
	s.boot()
	for m: StringName in moments:
		check(s.on_feedback(m), "%s pulses" % m)
	check_eq(buzz.pulses.size(), moments.size(), "one pulse each")
	for i: int in mini(buzz.pulses.size(), moments.size()):
		var p: Dictionary = buzz.pulses[i]
		var want: Vector2 = HAPTICS_6B[moments[i]][0]
		check_eq([p["moment"], int(p["duration_ms"]), float(p["amplitude"])], [moments[i], roundi(want.x), want.y],
			"pulse %d" % i)
	# Haptics off: none reaches the backend.
	s.get_settings().haptics = false
	for m: StringName in moments:
		check(not s.on_feedback(m), "%s is quiet with haptics off" % m)
	check_eq(buzz.pulses.size(), moments.size(), "still one pulse each")
	s.free()
