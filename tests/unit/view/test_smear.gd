extends TestCase
## Phase 8 overflow smear (art-direction §25.8.1, D-131): Overflow_Smear bound hidden, one draw call, shown while
## the sim has spilled grams, except during a feed and in the empty jar; the reveal table mirrored in the shader;
## only the paste's own tint and dryness reach it (hard rules 2 and 5); a spill now eases in, an old one snaps (the
## ruling of 2026-12-23), and the feed wipes it (test_hand_feed_world).

const U := preload("res://tests/unit/view/view_test_util.gd")
const SHADER: String = "res://src/view/shaders/smear.gdshader"
const DT: float = 1.0 / 60.0

var jar: JarView = null
var world: WorldView = null


func before_each() -> void:
	await U.tree_ready()


func after_each() -> void:
	if jar != null:
		jar.free()
		jar = null
	if world != null:
		world.free()
		world = null


static func _spilled(g: float, dry: float = 0.0) -> VisualParams:
	var p := StateLooks.look_for(&"collapsing")
	p.spill_g = g
	p.spill_dry = dry
	return p


## `const vec3 <name> = vec3(a, b, c);` in the smear shader.
static func _vec3_const(name: String) -> Vector3:
	var re := RegEx.new()
	re.compile("const\\s+vec3\\s+" + name + "\\s*=\\s*vec3\\(([^)]*)\\)")
	var m: RegExMatch = re.search(U.source(SHADER))
	if m == null:
		return Vector3(NAN, NAN, NAN)
	var parts: PackedStringArray = m.get_string(1).split(",")
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))


func test_the_jar_binds_the_smear_hidden_in_one_draw_call() -> void:
	jar = U.make_jar()
	check_eq(jar.contract_errors.size(), 0, "contract matches: %s" % ", ".join(jar.contract_errors))
	check(jar.smear != null, "Overflow_Smear bound")
	if jar.smear == null:
		return
	check(not jar.smear.visible, "hidden with nothing spilled")
	check_eq(jar.smear.mesh.get_surface_count(), 1, "one surface, one draw call")
	var idx: PackedInt32Array = jar.smear.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var tris: int = idx.size() / 3
	check_eq(tris, 408, "art's 408 triangles")
	check_eq(jar.smear.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "shadows off")
	check(jar.smear.material_override == jar.smear_mat and jar.smear_mat.shader.resource_path == SHADER,
			"the smear shader")
	var src: String = U.source(SHADER)
	check(src.contains("cull_disabled"), "double sided")
	check(src.contains("ALPHA_SCISSOR_THRESHOLD"), "alpha scissor: the opaque pass (D-009)")


func test_shown_while_spilled_except_during_a_feed_and_in_the_empty_jar() -> void:
	jar = U.make_jar()
	jar.apply_visuals(_spilled(20.0))
	check(jar.smear.visible, "20 g spilled: shown")
	jar.set_smear_blocked(true)
	check(not jar.smear.visible, "a feed hides it")
	jar.set_smear_blocked(false)
	check(jar.smear.visible, "back after the feed (canceled)")
	jar.set_empty(true)
	check(not jar.smear.visible, "the empty jar has none")
	jar.set_empty(false)
	jar.apply_visuals(_spilled(0.0))
	check(not jar.smear.visible, "0 g: hidden")


func test_the_reveal_follows_art_table_and_the_shader_mirrors_it() -> void:
	var rows: Array[Array] = [
		# spill_g, front left, front right, back
		[0.0, 0.0, 0.0, 0.0],
		[10.0, 0.225, 0.0, 0.0],
		[40.0, 0.90, 0.2875, 0.0375],
		[110.0, 0.90, 0.575, 0.30],
		[150.0, 0.90, 0.575, 0.30],
		[225.0, 0.95, 0.575, 0.30],
		[300.0, 1.0, 0.575, 0.30],
		[600.0, 1.0, 0.575, 0.30],
	]
	for r: Array in rows:
		for k: int in 3:
			check_close(JarGeometry.smear_reach(float(r[0]), k), float(r[k + 1]), 0.0, 1e-6,
					"%s g, run %d" % [r[0], k])
	var l: Vector3 = _vec3_const("SMEAR_L")
	var s: Vector3 = _vec3_const("SMEAR_START_G")
	var sp: Vector3 = _vec3_const("SMEAR_SPAN_G")
	for k: int in 3:
		check_close(l[k], JarGeometry.SMEAR_L[k], 0.0, 1e-6, "SMEAR_L %d" % k)
		check_close(s[k], JarGeometry.SMEAR_START_G[k], 0.0, 1e-6, "SMEAR_START_G %d" % k)
		check_close(sp[k], JarGeometry.SMEAR_SPAN_G[k], 0.0, 1e-6, "SMEAR_SPAN_G %d" % k)
	check_close(U.shader_const(SHADER, "SMEAR_LENGTH_M"), JarGeometry.SMEAR_LENGTH_M, 0.0, 1e-9, "SMEAR_LENGTH_M")
	check_close(U.shader_const(SHADER, "SMEAR_RUN_WIDTH_RAD"), deg_to_rad(JarGeometry.SMEAR_RUN_WIDTH_DEG), 0.0, 1e-6,
			"SMEAR_RUN_WIDTH_RAD")
	check_close(U.shader_const(SHADER, "SMEAR_BIG_FROM_G"), JarGeometry.SMEAR_BIG_FROM_G, 0.0, 1e-9, "BIG_FROM")
	check_close(U.shader_const(SHADER, "SMEAR_BIG_SPAN_G"), JarGeometry.SMEAR_BIG_SPAN_G, 0.0, 1e-9, "BIG_SPAN")
	var dried: Vector3 = _vec3_const("DRIED")
	check(dried.is_equal_approx(Vector3(0.7605, 0.6939, 0.5776)), "dries toward the liner's dried color")


## Hard rules 2 and 5: only the sim's tint, spilled grams and dryness reach the smear, and it has no mold, streak
## or fuzz path. StarterUniforms.apply_smear() is its only writer.
func test_only_the_paste_tint_spill_and_dryness_reach_it() -> void:
	var declared: Dictionary[String, String] = U.uniforms(SHADER)
	var fields: Array[StringName] = VisualParams.UNIFORMS
	var state: PackedStringArray = []
	for u: String in declared:
		if StringName(u) in fields:
			state.append(u)
	state.sort()
	check_eq(",".join(state), "spill_dry,spill_g,tint", "state uniforms")
	check_eq(StarterUniforms.SMEAR_FIELDS, [&"tint", &"spill_g", &"spill_dry"] as Array[StringName], "apply_smear's fields")
	# The code only: the comments name what it must never show.
	var code := PackedStringArray()
	for line: String in U.source(SHADER).split("\n"):
		code.append(line.get_slice("//", 0))
	var src: String = "\n".join(code).to_lower()
	for word: String in ["mold", "streak", "fuzz", "colony"]:
		check(not src.contains(word), "no %s in the smear shader's code" % word)
	jar = U.make_jar()
	var p: VisualParams = _spilled(60.0, 0.4)
	p.tint = Color(0.85, 0.74, 0.6)
	jar.apply_visuals(p)
	check_eq(jar.smear_mat.get_shader_parameter(&"spill_g"), 60.0, "spill_g")
	check_eq(jar.smear_mat.get_shader_parameter(&"spill_dry"), 0.4, "spill_dry")
	check_eq(jar.smear_mat.get_shader_parameter(&"tint"), Color(0.85, 0.74, 0.6), "tint")


func _settled_world(g: float) -> void:
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	world.set_visuals(_spilled(g))
	for i: int in 120:
		world._process(DT)


func _smear_g() -> float:
	return float(world.jar.smear_mat.get_shader_parameter(&"spill_g"))


func _smear_dry() -> float:
	return float(world.jar.smear_mat.get_shader_parameter(&"spill_dry"))


## The ruling of 2026-12-23, live: a spill that happens while you watch (the rise pushes it over the top) eases in
## and flows down over VisualEaser.SETTLE_S, never in one frame, and its dryness moves with it.
func test_a_spill_now_eases_in_and_flows_down() -> void:
	_settled_world(0.0)
	check(world.easer.is_settled(), "settled")
	check(not world.jar.smear.visible, "nothing spilled")
	world.follow_visuals(_spilled(35.0, 0.4))
	check(not world.jar.smear.visible, "not in the same frame: it flows in")
	world._process(DT)
	check(world.jar.smear.visible, "showing from the next frame")
	check(_smear_g() > 0.0 and _smear_g() < 5.0, "a little at first (%.2f g)" % _smear_g())
	check(_smear_dry() > 0.0 and _smear_dry() < 0.4, "its dryness moves with it (%.3f)" % _smear_dry())
	var prev: float = _smear_g()
	var grows: bool = true
	for i: int in int(round(VisualEaser.SETTLE_S / DT)):
		world._process(DT)
		grows = grows and _smear_g() >= prev - 1e-6
		prev = _smear_g()
	check(grows, "it only grows on the way")
	check_close(_smear_g(), 35.0, 0.0, 35.0 * 0.06, "about there after SETTLE_S")
	check_close(_smear_dry(), 0.4, 0.0, 0.4 * 0.06, "and its dryness")


## The ruling of 2026-12-23: on boot, resume, a place change and the end of a time-lapse the smear snaps to the
## sim's state, its dryness with it, so an old spill never plays as new.
func test_an_old_spill_snaps_on_boot_resume_a_place_change_and_a_time_lapse_end() -> void:
	# Boot (Session's first state, set_visuals): at once.
	_settled_world(0.0)
	world.set_visuals(_spilled(35.0, 0.3))
	check(world.jar.smear.visible and _smear_g() == 35.0 and _smear_dry() == 0.3, "boot: at once")
	world.free()
	# Resume: Session sends the caught-up state, then resumed().
	_settled_world(0.0)
	world.follow_visuals(_spilled(35.0, 0.3))
	world._on_resumed(CatchUpResult.empty(0))
	check(world.jar.smear.visible and _smear_g() == 35.0 and _smear_dry() == 0.3, "resume: at once")
	world._process(DT)
	check_eq(_smear_g(), 35.0, "and it stays there")
	world.free()
	# A place change from the sim: the state with the new place.
	_settled_world(0.0)
	var snap := StarterSnapshot.new()
	snap.location = &"window_sill"
	world._on_state_changed(snap, _spilled(35.0, 0.3))
	check(world.jar.smear.visible and _smear_g() == 35.0 and _smear_dry() == 0.3, "a place change: at once")
	world.free()
	# A place change on its own, mid-ease.
	_settled_world(0.0)
	world.follow_visuals(_spilled(35.0, 0.3))
	world._process(DT)
	world.set_place(&"fridge", true)
	check_eq(_smear_g(), 35.0, "a move mid-ease: at once")
	world.free()
	world = null
	# The time-lapse's end shows Session's state with set_visuals, as boot does.
	var src: String = U.source("res://src/view/world.gd")
	check(src.contains("\t\tif session != null and session.get_visuals() != null:\n\t\t\tset_visuals(session.get_visuals())"),
			"the time-lapse's end snaps with set_visuals")


## Either spill field snapped brings the other: spill_dry never snaps or eases on its own.
func test_the_two_spill_fields_snap_together() -> void:
	var e := VisualEaser.new()
	e.set_goal(_spilled(0.0))
	e.snap()
	e.set_goal(_spilled(35.0, 0.5))
	e.snap_fields([&"spill_g"])
	check(e.shown.spill_g == 35.0 and e.shown.spill_dry == 0.5, "spill_g brings spill_dry")
	e.set_goal(_spilled(0.0))
	e.snap_fields([&"spill_dry"])
	check(e.shown.spill_g == 0.0 and e.shown.spill_dry == 0.0, "spill_dry brings spill_g")
	check_eq(VisualEaser.SPILL_FIELDS, [&"spill_g", &"spill_dry"] as Array[StringName], "the pair")
	check(VisualEaser.eased_fields().has(&"spill_g") and VisualEaser.eased_fields().has(&"spill_dry"),
			"both ease with the same spring when they don't snap")


## Art §25.9.7: a pinhole reads at or above the paste around it, never as a dark speck (dark specks on starter look
## like mold spores). Its core's albedo is lifted, never cut, wet and dry; the dent is half 8fc3aa1's 0.8, wet only,
## its lower wall leaning up (the bright lip) and its side walls at half that; the pinholes are on in the game. The
## lit floor (0.80 of the paste wet, 0.90 dry) is a windowed look check: headless draws nothing.
func test_a_pinhole_reads_at_or_above_the_paste() -> void:
	var gain: float = U.shader_const(SHADER, "PIT_CORE_GAIN")
	check(gain >= 1.0 and gain <= 1.12, "the core's albedo is lifted a little, never cut (%.2f)" % gain)
	check_close(U.shader_const(SHADER, "PIT_DENT"), 0.4, 0.0, 1e-6, "the dent is half the first build's 0.8")
	check_close(U.shader_const(SHADER, "PIT_SIDE"), 0.5, 0.0, 1e-6, "the side walls lean half as far")
	var src: String = U.source(SHADER)
	check(src.contains("col *= 1.0 + (PIT_CORE_GAIN - 1.0) * pit_k;"), "the albedo follows the gain")
	check(not src.contains("1.0 - 0.15 * pit_k"), "the old darkening is gone")
	check(src.contains("float dent = PIT_DENT * where * (1.0 - spill_dry) * smoothstep(0.15, 0.35, facing);"),
			"the dent is wet only, and fades where the run wraps out of sight")
	check(src.contains("sy += dent * max(pit_slope.y, 0.0);"), "only the lower wall leans, up into the light")
	check(src.contains("sx += dent * PIT_SIDE * pit_slope.x;"), "the side walls at PIT_SIDE")
	# The core (pit_k at its most, wet and dry) against the paste (pit_k 0), as the shader computes it.
	for dry: float in [0.0, 1.0]:
		var pit_k: float = 1.0 * lerpf(1.0, 0.5, dry)
		var core: float = 1.0 + (gain - 1.0) * pit_k
		check(core >= 1.0, "a hole's core at or above the paste, dry %.0f (%.3f)" % [dry, core])
	check_eq(U.uniforms(SHADER).get("pinholes", ""), "float", "the A/B switch is a float")
	check(src.contains("uniform float pinholes : hint_range(0.0, 1.0) = 1.0;"), "pinholes on by default")
	jar = U.make_jar()
	jar.apply_visuals(_spilled(60.0))
	var on: Variant = jar.smear_mat.get_shader_parameter(&"pinholes")
	check(on == null or float(on) == 1.0, "the game never turns them off")
