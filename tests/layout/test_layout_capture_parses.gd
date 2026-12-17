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
## The driver's ids against the headless harness's ids. The harness must have these 3. T3 adds
## iphone_17_pro_402x874 (df5a16a); until that merges, the size match below checks it when it exists.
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
	# Any harness device with one of the driver's point sizes must use the same safe areas, so the
	# headless tests and the Mac window measure the same phone.
	var matched: int = 0
	for h_id: String in h_devices:
		var h_row: Array = h_devices[h_id]
		var h_size: Vector2i = Vector2i(h_row[0] as Vector2)
		for id: String in EXPECTED:
			var want: Array = EXPECTED[id]
			if h_size != want[0]:
				continue
			matched += 1
			check_eq(float(h_row[1]), float(want[1]), "%s (size of %s): safe top matches" % [h_id, id])
			check_eq(float(h_row[2]), float(want[2]), "%s (size of %s): safe bottom matches" % [h_id, id])
	check(matched >= SHARED.size(), "the harness has at least %d of the driver's sizes" % SHARED.size())
	var views: Array = consts.get("VIEWS", [])
	for v: String in ["main", "feed", "environment", "inspect", "settings", "journal", "held", "lid_off", "held_coach"]:
		check(views.has(v), "driver checks the %s view" % v)
	# Phase 6B (AC-41.9): the held, lid-off and first-lift coach views run last, after every sheet, so earlier rows
	# don't move, and the coach view (hold_coach_seen false) comes after the plain held view.
	check(views.size() >= 3 and views.slice(-3) == ["held", "lid_off", "held_coach"],
		"held, lid_off and held_coach run last: %s" % str(views))
	check_eq(String(consts.get("HELD_COACH_KEY", &"")), "HOLD_COACH_HELD", "the coach view looks for ux §23.7's key")
	check_eq(float(consts.get("PILL_H", 0.0)), 44.0, "the pill is 44 pt tall (ux §23.6)")
	check_eq(float(consts.get("PILL_GAP", 0.0)), 12.0, "12 pt above the bar (ux §23.6)")
	var matrix: String = FileAccess.get_file_as_string("res://tools/qa/layout_matrix.sh")
	check(matrix.contains("held lid_off held_coach"), "layout_matrix.sh makes contact sheets of the 6B views")
	check(matrix.contains("[a-z_]+ FAIL"), "layout_matrix.sh counts a failed lid_off view (underscore in the name)")


## Phase 6A (D-086, AC-38.15, AC-38.17): the driver checks T3's info line by the agreed hook names, and the matrix runs
## the 6A exit's three text sizes by default (roadmap: 100, 125 and 150%).
func test_layout_driver_checks_the_info_line_at_three_text_sizes() -> void:
	var script: GDScript = load(DRIVER) as GDScript
	if not check(script != null and script.can_instantiate(), "layout_capture.gd parses"):
		return
	var consts: Dictionary = script.get_script_constant_map()
	check_eq(consts.get("INFO_LINE_PROP", &""), &"info_line", "the driver reads Hud.info_line")
	check_eq(consts.get("INFO_TEXT_METHOD", &""), &"info_text", "and Hud.info_text()")
	var names: Array[String] = []
	for m: Dictionary in script.get_script_method_list():
		names.append(str(m.get("name", "")))
	for want: String in ["_check_info_line", "_check_info_numbers", "_check_info_rung", "_check_hints"]:
		check(names.has(want), "the driver has %s" % want)
	# ux §22 ladder hooks (asked of T3) and t1-core's trend values (D-091).
	check_eq(consts.get("INFO_LADDER_METHOD", &""), &"info_ladder", "the driver reads Hud.info_ladder()")
	check_eq(consts.get("INFO_RUNG_METHOD", &""), &"info_rung", "and Hud.info_rung()")
	var trends: Dictionary = consts.get("TREND_KEYS", {})
	check_eq(trends.get(&"warming", &""), &"INFO_TREND_WARMING", "warming shows INFO_TREND_WARMING")
	check_eq(trends.get(&"cooling", &""), &"INFO_TREND_COOLING", "cooling shows INFO_TREND_COOLING")
	var sh: String = FileAccess.get_file_as_string("res://tools/qa/layout_matrix.sh")
	check(sh.contains("TEXTS=\"1.0,1.25,1.5\""), "layout_matrix.sh defaults to 100, 125 and 150% text")
	# The hooks the driver reads, once T3's line exists (it reads them through get(), so a rename would
	# otherwise only show in a windowed run).
	var hud: GDScript = load("res://src/ui/hud/hud.gd") as GDScript
	var has_line: bool = false
	for p: Dictionary in hud.get_script_property_list():
		if str(p.get("name", "")) == "info_line":
			has_line = true
	if has_line:
		var methods: Array[String] = []
		for m: Dictionary in hud.get_script_method_list():
			methods.append(str(m.get("name", "")))
		check(methods.has("info_text"), "Hud has info_line, so it has info_text() too (T3's agreed hook)")


## QA-P6-27: the matrix's first fresh-clone run lost one tap ("sheet feed did not open" on the SE's cold first
## boot). The old tap held its press for 2 frames, and a cursor motion or a focus loss in that gap cancels it.
## The driver's tap now parses the press and the release in the same frame, waits for the sheet's own open
## state, prints what the button heard, and never retries, so a lost tap still fails its view.
func test_layout_driver_taps_atomically_and_never_retries() -> void:
	var script: GDScript = load(DRIVER) as GDScript
	if not check(script != null and script.can_instantiate(), "layout_capture.gd parses"):
		return
	var consts: Dictionary = script.get_script_constant_map()
	var wait_s: float = float(consts.get("OPEN_WAIT_S", 0.0))
	check(wait_s >= 1.0 and wait_s <= 3.0, "the wait for the sheet's open state (%.1f s) is 1 to 3 s" % wait_s)
	var names: Array[String] = []
	for m: Dictionary in script.get_script_method_list():
		names.append(str(m.get("name", "")))
	for want: String in ["_tap", "_mouse_button", "_until_open"]:
		check(names.has(want), "the driver has %s" % want)
	var src: String = FileAccess.get_file_as_string(DRIVER)
	# In _tap, the release follows the press with no frame between them, except in the repro branch.
	var body: String = src.get_slice("func _tap(", 1).get_slice("\nfunc ", 0)
	var press_at: int = body.find("_mouse_button(at, true)")
	var repro_at: int = body.find("if repro != \"\":")
	var release_at: int = body.find("_mouse_button(at, false)")
	check(press_at >= 0 and repro_at > press_at and release_at > repro_at,
			"the press, the repro branch and the release, in that order")
	check(not body.substr(press_at, repro_at - press_at).contains("await"), "no frame between the press and the release")
	var open_body: String = src.get_slice("func _open(", 1).get_slice("\nfunc ", 0)
	check(open_body.contains("_until_open(ui, view)"), "_open waits for the sheet's open state")
	check(open_body.count("await _tap(") == 1, "_open taps once: no retry")
	check(src.contains("LAYOUT_TAP"), "each sheet tap prints a LAYOUT_TAP line")
	var sh: String = FileAccess.get_file_as_string("res://tools/qa/layout_matrix.sh")
	check(sh.contains("LAYOUT_TAP .* opened=false"), "layout_matrix.sh copies a lost tap's line into the summary")
	check(sh.contains("TAPS: "), "and prints a TAPS line")
