extends TestCase
## DeviceProbe, the debug-only device capture lines (test-plan AC-35): it never runs in tests, its frame
## stats call a 30 fps frame normal and a missed frame a hitch, and the jar's draw surfaces stay under the
## AC-01.5 budget. Also the idle frame cap waits for the camera's reframe (QA's OD-27, D-065).

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0

var world: WorldView


func before_each() -> void:
	await U.tree_ready()
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = 844.0
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)


func after_each() -> void:
	world.free()


func test_never_added_outside_the_game() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	check(not DeviceProbe.wanted(tree), "the test runner's tree is not the game, so no probe")
	await tree.process_frame
	check(world.find_children("*", "DeviceProbe", true, false).is_empty(), "World added no probe after its deferred check")
	check(world.get_node_or_null(^"DeviceProbe") == null, "by name either")


func test_frame_stats() -> void:
	var at_60 := PackedFloat64Array([16.7, 16.6, 16.8, 16.7, 16.7, 16.6, 16.7, 16.8, 16.7, 16.7,
		16.6, 16.7, 16.8, 16.7, 16.7, 16.6, 16.7, 16.8, 16.7, 50.1])
	var s: Dictionary = DeviceProbe.frame_stats(at_60)
	check_eq(int(s["frames"]), 20, "20 intervals")
	check_close(float(s["max_ms"]), 50.1, 0.0, 1e-9, "the max")
	check_close(float(s["p95_ms"]), 16.8, 0.0, 1e-9, "p95 by nearest rank: the 19th of 20")
	check_eq(int(s["hitches"]), 1, "one frame over 33 ms")
	var at_30 := PackedFloat64Array([33.3, 33.4, 33.2, 33.3])
	check_eq(int(DeviceProbe.frame_stats(at_30)["hitches"]), 0, "a frame paced at the 30 fps idle cap is not a hitch")
	var empty: Dictionary = DeviceProbe.frame_stats(PackedFloat64Array())
	check_eq(int(empty["frames"]), 0, "no frames")
	check_eq(int(empty["hitches"]), 0, "and no hitches")


## AC-01.5's slice configuration: the loose lid, no cloth. A bare World shows all three covers until it
## gets a look, so the look comes first.
func test_ac_01_5_jar_surfaces_under_10() -> void:
	world.set_visuals(StateLooks.look_for(&"at_peak"))
	check_eq(world.jar.covers[&"loose_lid"].is_visible_in_tree(), true, "the loose lid shows")
	var n: int = DeviceProbe.jar_surfaces(world.jar)
	check(n > 0, "the jar has visible surfaces (%d)" % n)
	check(n < 10, "fewer than 10 jar draw surfaces (AC-01.5), got %d" % n)


func test_the_idle_cap_waits_for_the_reframe() -> void:
	world.rig.set_jar_region(Rect2(0, 199, 390, 531), 844.0)
	check(not world.is_busy(), "settled after the first region")
	world.rig.set_jar_region(Rect2(0, 55, 390, 388), 844.0)
	check(world.is_busy(), "busy while the camera reframes, so Session keeps 60 fps")
	for i: int in int(ceil(OrbitCamera.REFRAME_S / DT)) + 1:
		world.rig._process(DT)
	check(not world.is_busy(), "idle again once the reframe ends")
