extends TestCase
## QA, Phase 6B (test-plan §7 PERF-6B-mac): the held-at-3x capture (tests/perf/held_capture.gd, run by
## tools/qa/perf_6b_mac.sh) needs a window, so the gate can't run it. This keeps it compiling against the view
## and UI classes it reads, and keeps its CSV in PerfLog's columns and its device in step with the matrix.

const DRIVER: String = "res://tests/perf/held_capture.gd"
const SCENE: String = "res://tests/perf/held_capture.tscn"
const SCRIPT_SH: String = "res://tools/qa/perf_6b_mac.sh"
## Test-plan §7's PerfLog columns, in order.
const COLUMNS: Array[String] = ["unix_ms", "scene", "renderer", "driver", "tier", "frame_ms", "cpu_ms", "gpu_ms",
	"draw_calls", "primitives"]


func test_perf_6b_mac_driver_parses_and_logs_perflog_columns() -> void:
	var script: GDScript = load(DRIVER) as GDScript
	if not check(script != null and script.can_instantiate(), "held_capture.gd parses"):
		return
	var consts: Dictionary = script.get_script_constant_map()
	var cols: PackedStringArray = consts.get("CSV_COLUMNS", PackedStringArray())
	check_eq(Array(cols), Array(COLUMNS), "the CSV has PerfLog's columns in order")
	check_eq(float(consts.get("SECONDS", 0.0)), 60.0, "60 s at 3x (architecture §15.9, MAN-P6B.4)")
	check_eq(int(consts.get("TRIANGLES_MAX", 0)), 16000, "under 16k visible triangles (§15.9)")
	check_eq(float(consts.get("TARGET_MAX_FRAME_MS", 0.0)), 16.7, "the phone's 60 fps frame")
	check_eq(float(consts.get("TARGET_HITCH_MS", 0.0)), 20.0, "and its 20 ms hitch line")
	check_eq(float(consts.get("WINDOW_S", 0.0)), 2.0, "the max frame is over a 2 s window")
	# The 17e in the driver is the matrix's 17e.
	var layout: GDScript = load("res://tests/layout/layout_capture.gd") as GDScript
	var devices: Dictionary = layout.get_script_constant_map().get("DEVICES", {})
	var row: Array = devices.get("iphone_17e", [])
	if check(row.size() == 3, "the layout driver has the 17e"):
		check_eq(consts.get("DEVICE_PT", Vector2i.ZERO), row[0], "the same size in pt")
		check_eq(consts.get("SAFE", Vector2.ZERO), Vector2(float(row[1]), float(row[2])), "the same safe areas")
	check(ResourceLoader.exists(SCENE), "held_capture.tscn exists")
	var sh: String = FileAccess.get_file_as_string(SCRIPT_SH)
	check(sh.contains("res://tests/perf/held_capture.tscn"), "perf_6b_mac.sh runs the capture scene")
	check(sh.contains("--perf-log="), "and writes the PerfLog CSV")
	check(sh.contains("mac-estimate"), "and labels its output a Mac estimate")
