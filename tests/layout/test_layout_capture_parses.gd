extends TestCase
## QA, Phase 5 (test-plan AC-37.1): the Mac layout driver (tests/layout/layout_capture.gd, run by
## tools/qa/layout_matrix.sh) needs a window, so the gate can't run it. This keeps it compiling against the UI
## and view classes it reads, and keeps its device table in step with the headless harness and UX §2.

const DRIVER: String = "res://tests/layout/layout_capture.gd"
const HARNESS: String = "res://tests/unit/ui/ui_harness.gd"
## UX §2 sizes and safe areas, and the Xcode 27.2 simulator profiles for the sizes (test-plan §9).
const EXPECTED: Dictionary[String, Array] = {
	"iphone_se_3": [Vector2i(375, 667), 20.0, 0.0],
	"iphone_17e": [Vector2i(390, 844), 47.0, 34.0],
	"iphone_17_pro": [Vector2i(402, 874), 62.0, 34.0],
	"iphone_17_pro_max": [Vector2i(440, 956), 62.0, 34.0],
}
## The driver's ids against the headless harness's ids for the 3 sizes both have.
const SHARED: Dictionary[String, String] = {
	"iphone_se_3": "iphone_se_375x667", "iphone_17e": "iphone_17e_390x844",
	"iphone_17_pro_max": "iphone_17_pro_max_440x956",
}


func test_layout_driver_parses_and_matches_the_device_table() -> void:
	var script: GDScript = load(DRIVER) as GDScript
	if not check(script != null and script.can_instantiate(), "layout_capture.gd parses"):
		return
	var consts: Dictionary = script.get_script_constant_map()
	var devices: Dictionary = consts.get("DEVICES", {})
	check_eq(devices.size(), EXPECTED.size(), "4 iPhone sizes")
	for id: String in EXPECTED:
		if not check(devices.has(id), "driver has %s" % id):
			continue
		var row: Array = devices[id]
		var want: Array = EXPECTED[id]
		check_eq(row[0], want[0], "%s size in pt" % id)
		check_eq(float(row[1]), float(want[1]), "%s safe top" % id)
		check_eq(float(row[2]), float(want[2]), "%s safe bottom" % id)
	var harness: GDScript = load(HARNESS) as GDScript
	var h_devices: Dictionary = harness.get_script_constant_map().get("DEVICES", {})
	for id: String in SHARED:
		var h_id: String = SHARED[id]
		if not check(h_devices.has(h_id), "harness has %s" % h_id):
			continue
		var h_row: Array = h_devices[h_id]
		var want: Array = EXPECTED[id]
		var h_size: Vector2 = h_row[0]
		check_eq(Vector2i(h_size), want[0], "%s: harness size matches the driver" % h_id)
		check_eq(float(h_row[1]), float(want[1]), "%s: harness safe top matches" % h_id)
		check_eq(float(h_row[2]), float(want[2]), "%s: harness safe bottom matches" % h_id)
	var views: Array = consts.get("VIEWS", [])
	for v: String in ["main", "feed", "environment", "inspect", "settings", "journal"]:
		check(views.has(v), "driver checks the %s view" % v)
