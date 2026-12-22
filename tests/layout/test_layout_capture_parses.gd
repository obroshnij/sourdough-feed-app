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
	for v: String in ["main", "counter", "environment", "inspect", "settings", "journal", "held", "lid_off",
			"held_coach"]:
		check(views.has(v), "driver checks the %s view" % v)
	# 6D (D-115): Feed opens the counter, so the feed sheet's view is gone and the counter's measures ux §25.3.
	check(not views.has("feed"), "the feed sheet view is retired (6D)")
	var region: Dictionary = consts.get("COUNTER_REGION", {})
	check(region.get("iphone_se_3", Vector2.ZERO) == Vector2(156, 507)
		and region.get("iphone_17_pro_max", Vector2.ZERO) == Vector2(198, 762),
		"the counter view checks ux §25.3's free region on the SE and the Pro Max: %s" % str(region))
	check_eq(float(consts.get("PLATE_REGION_GAP", 0.0)), 8.0, "the region starts 8 pt under the 3-line plate (ux §25.3)")
	# QA-P6-46 (decided 2026-12-19, art 74c493b, T2's COUNTER_MIN_PT): art's measured framing at 100% text.
	var framing: Dictionary = consts.get("COUNTER_FRAMING", {})
	check(framing.get("iphone_se_3", Vector2.ZERO) == Vector2(45.6, 206.0)
		and framing.get("iphone_17_pro_max", Vector2.ZERO) == Vector2(40.0, 302.5),
		"the counter view checks art's jar share and highest prop on the SE and the Pro Max: %s" % str(framing))
	check_eq(float(consts.get("FRAMING_SHARE_TOL_PCT", 0.0)), 1.0, "the jar share is checked within 1 point")
	check_eq(float(consts.get("FRAMING_TOP_TOL_PT", 0.0)), 3.0, "the highest prop is checked within 3 pt")
	check(FileAccess.get_file_as_string("res://tools/qa/layout_matrix.sh").contains("main counter environment"),
		"layout_matrix.sh runs the counter view")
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
func test_layout_driver_checks_the_info_line_and_defaults_to_three_runs() -> void:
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
	# D-109 (the user's call) as adjusted by D-128: the gate runs a small and a large phone at the default text size,
	# plus the SE 3 at 150% (system text size, architecture §18.4). The other devices and sizes stay available as flags.
	check(sh.contains("DEFAULT_RUNS=\"iphone_se_3:1.0,iphone_17_pro_max:1.0,iphone_se_3:1.5\""),
		"layout_matrix.sh defaults to the SE 3 and the 17 Pro Max at 100%, and the SE 3 at 150%")
	check(sh.contains("--runs=") and sh.contains("--devices=") and sh.contains("--texts="),
		"and takes --runs, --devices and --texts for other sizes")
	check(sh.contains("--texts=1.0,1.25,1.5") or sh.contains("1.0,1.25,1.5"), "and documents the larger sizes as a flag")
	# QA-P6-48 (R-11): the windowed runs use this checkout's own user://, the same folder run.sh's Godot uses, so a
	# layout run never reads or writes another checkout's saves, or the game's real ones.
	var run_sh: String = FileAccess.get_file_as_string("res://tests/run.sh")
	check(sh.contains("QA_HOME=\"$ROOT/.godot/qa_home\"") and run_sh.contains("QA_HOME=\"$ROOT/.godot/qa_home\""),
		"layout_matrix.sh and run.sh share the checkout's .godot/qa_home")
	check(sh.contains("godot_qa --path \"$ROOT\" res://tests/layout/layout_capture.tscn"),
		"the windowed capture runs through godot_qa (the checkout's user://)")
	check(not sh.contains("\t\"$GODOT\" --path"), "no Godot run bypasses godot_qa")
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


## QA-P6-29: the 6C fresh-clone matrix failed 17e t150 held_coach with "UiRoot.text_scale reads 1.00 after the
## driver set 1.50", right after a "[timing] catch-up" line. The Mac window lost and regained focus, Session
## resumed, and UiRoot.apply_settings() put back the stored size, which the driver had never written. The
## settings sheet writes the store first (UiRoot._on_text_scale_chosen); the driver must too. QA's headless repro
## (--focus-cycle-before) passes with this and fails with the store line removed.
func test_layout_driver_keeps_its_text_size_and_motion_in_the_settings_store() -> void:
	var src: String = FileAccess.get_file_as_string(DRIVER)
	var store_at: int = src.find("ui.settings.text_scale = t.to_float()")
	var set_at: int = src.find("ui.set_text_scale(t.to_float())")
	check(store_at >= 0 and set_at > store_at, "the driver stores the text size before it sets it")
	var motion_at: int = src.find("ui.settings.reduce_motion = ")
	check(motion_at >= 0 and src.find("ui.set_reduce_motion(ui.settings.reduce_motion)") > motion_at,
			"and stores reduce motion before it sets it")
	var cycle: String = src.get_slice("func _focus_cycle(", 1).get_slice("\nfunc ", 0)
	check(cycle.contains("NOTIFICATION_APPLICATION_FOCUS_OUT") and cycle.contains("NOTIFICATION_APPLICATION_FOCUS_IN"),
			"the repro sends the app-level focus pair, which Session treats as background and resume")
	check(src.contains("_arg(\"focus-cycle-before\", \"\")"), "--focus-cycle-before reaches the view loop")


## Phase 7 (QA-P5-6, wave 1 task 5): run headless, the driver measured nothing real. The SE at 125% printed
## "buttons=0 labels=0" and a tap that "heard=nothing", and failed 2 views, while the same row passed in a window.
## The driver now refuses a headless run before it boots anything: exit 2 and a LAYOUT_ERROR line, no LAYOUT line,
## so a headless run can never read as a layout result. This runs it headless for real (about 1 s).
func test_layout_driver_refuses_a_headless_run() -> void:
	var scene: String = "res://tests/layout/layout_capture.tscn"
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), QaChild.game_command(
			PackedStringArray(["--device=iphone_se_3", "--texts=1.25", "--views=main"]), scene), output, true)
	var text: String = ""
	for chunk: Variant in output:
		text += str(chunk)
	check_eq(code, 2, "a headless run exits 2 (bad usage), not 0 or 1")
	check(text.contains("LAYOUT_ERROR headless"), "and says why: %s" % text.strip_edges().right(300))
	check(not text.contains("LAYOUT_ENV") and not text.contains("LAYOUT_RESULT"),
			"before it boots the game or prints any layout line")
