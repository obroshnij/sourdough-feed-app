extends TestCase
## Places (art-direction.md §19): presets, the 18 mm lift and its five conditions (§19.4).

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0

var world: WorldView


func before_each() -> void:
	await U.tree_ready()
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	world.set_process(false)


func after_each() -> void:
	world.free()


func _run(seconds: float) -> void:
	for i: int in int(ceil(seconds / DT)):
		world._process(DT)


func test_unknown_place_falls_back_to_counter_and_presets_differ() -> void:
	check_eq(PlacePresets.resolve(&""), &"counter", "empty id")
	check_eq(PlacePresets.resolve(&"attic"), &"counter", "unknown id")
	check_eq(float(PlacePresets.preset(&"window_sill")["window_set"]), 1.0, "window sill shows the bay")
	check_eq(float(PlacePresets.preset(&"proofing_box")["box"]), 1.0, "the box shows in the proofing box")
	check_eq(float(PlacePresets.preset(&"fridge")["fog"]), 0.3, "fridge glass fog")
	check_eq(PlacePresets.preset(&"window_sill")["night_floor"], Color("#15181C"), "cool night floor at the window")


func test_lift_peaks_at_18_mm_and_ends_at_exactly_zero() -> void:
	var peak: float = 0.0
	var t: float = 0.0
	while t < 1.4:
		peak = maxf(peak, PlacePresets.lift_offset(t, false))
		t += 0.01
	check_close(peak, 0.018, 0.0, 1e-4, "lifts 18 mm")
	check_eq(PlacePresets.lift_offset(PlacePresets.MOVE_S, false), 0.0, "back at the origin at 1.30 s")
	check_eq(PlacePresets.lift_offset(0.5, true), 0.0, "reduce motion: no lift")


func test_move_ends_with_the_jar_root_at_the_origin() -> void:
	world.set_place(&"proofing_box", true)
	check(world.is_moving(), "a move starts")
	_run(0.5)
	check(world.jar.position.y > 0.01, "lifted mid-move, got %s" % world.jar.position.y)
	_run(1.0)
	check(not world.is_moving(), "the move ends by 1.3 s")
	check_eq(world.jar.position, Vector3.ZERO, "root snapped to (0, 0, 0)")
	check(world.jar.box.visible, "the box shows")
	check_eq(float(world._place_now["box"]), 1.0, "the counter shade is on")


func test_second_move_retargets_without_stacking() -> void:
	world.set_place(&"window_sill", true)
	_run(0.4)
	world.set_place(&"proofing_box", true)
	var highest: float = 0.0
	for i: int in 100:
		world._process(DT)
		highest = maxf(highest, world.jar.position.y)
	check(highest <= PlacePresets.LIFT_M + 1e-6, "offsets never stack, max %s" % highest)
	check_eq(world.place, &"proofing_box", "retargeted")
	check_eq(world.jar.position, Vector3.ZERO, "ends at the origin")


func test_focus_waits_for_the_lift() -> void:
	world.set_place(&"window_sill", true)
	world._on_focus_requested(&"bubbles")
	check_eq(world.rig.focus_target, &"", "no focus during the lift")
	_run(1.4)
	check_eq(world.rig.focus_target, &"bubbles", "focus applied when the lift ends")


func test_reduce_motion_is_a_short_crossfade_without_lift() -> void:
	world.set_reduce_motion(true)
	world.set_place(&"window_sill", true)
	var highest: float = 0.0
	for i: int in 30:
		world._process(DT)
		highest = maxf(highest, world.jar.position.y)
	check_eq(highest, 0.0, "no lift")
	check(not world.is_moving(), "done in 0.4 s")


func test_empty_jar_hides_the_starter_and_refills() -> void:
	world.set_empty(true)
	check(not world.jar.starter.visible and not world.jar.liner.visible and not world.jar.band.visible, "empty jar")
	world.set_empty(false)
	check(world.jar.starter.visible and world.jar.band.visible, "refilled")


func test_demo_plays_with_input_on_and_bracketing_signals() -> void:
	var seen: Array[StringName] = []
	var bus: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Bus")
	if bus != null:
		bus.connect(&"time_lapse_started", func() -> void: seen.append(&"started"))
		bus.connect(&"time_lapse_finished", func() -> void: seen.append(&"finished"))
	var r := CatchUpResult.new()
	var a := TimeLapseKeyframe.new()
	a.at_unix = 0
	a.visuals = VisualParams.new()
	var b := TimeLapseKeyframe.new()
	b.at_unix = 3600
	b.visuals = VisualParams.new()
	b.visuals.rise = 2.3
	r.keyframes = [a, b]
	world.play_demo(r)
	check(world.time_lapse != null, "the demo plays")
	check(world.rig.input_enabled, "orbit and pinch stay on during the demo (ux B6)")
	check(world.is_busy(), "busy while it plays (the idle cap waits)")
	_run(10.0)
	check(world.time_lapse == null, "the demo ends")
	check(not world.is_busy(), "idle afterward")
	if bus != null:
		check_eq(seen, [&"started", &"finished"] as Array[StringName], "started and finished around the demo")


## Art §25.9.4: the places by day ride on B's base rig, so the live lights match the textures baked under it.
func test_the_places_by_day_ride_on_bs_base_rig() -> void:
	var c: Dictionary = PlacePresets.preset(&"counter")
	check_eq(c["key_color"], Color("#FAF3E8"), "the counter's key is B's #FAF3E8")
	check_eq(c["rim_color"], Color("#F2F6FC"), "its rim B's #F2F6FC")
	check_eq([c["sky_top"], c["sky_bottom"]], [Color("#EEF0F2"), Color("#4E545C")], "the sky's top and bottom in B")
	var want: Dictionary = {
		&"counter": [1.30, 1.25, 1.10], &"window_sill": [1.30, 2.0, 1.21], &"proofing_box": [1.17, 0.50, 0.88],
	}
	for id: StringName in want:
		var p: Dictionary = PlacePresets.preset(id)
		var w: Array = want[id]
		check_close(float(p["key"]), float(w[0]), 0.0, 1e-6, "%s: key x%.2f" % [id, w[0]])
		check_close(float(p["rim"]), float(w[1]), 0.0, 1e-6, "%s: rim x%.2f" % [id, w[1]])
		check_close(float(p["sky"]), float(w[2]), 0.0, 1e-6, "%s: sky x%.2f" % [id, w[2]])
	check_eq(PlacePresets.preset(&"window_sill")["key_color"], Color("#FBF7F1"), "a place keeps its own key color")
	check_eq(PlacePresets.preset(&"proofing_box")["rim_color"], PlacePresets.B_RIM_COLOR, "or B's when it has none")
	var src: String = FileAccess.get_file_as_string("res://src/view/world.gd")
	check(src.contains("lerp(PlacePresets.NIGHT_SKY_TOP, night)") and src.contains("lerp(PlacePresets.NIGHT_SKY_BOTTOM, night)"),
			"at night the sky goes back to the signed-off night look")

