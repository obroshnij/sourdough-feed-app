extends CoreCase
## Phase 7, AC-35.5 (D-126): every dev flag is inert in a release build. DevFlags.parse() reads no argument when
## OS.is_debug_build() is false, the Session's only DevFlags comes from it, and the few dev scenes that read the
## command line themselves are pinned here, so a new reader shows up in review. Owner: T1.

## Every flag DevFlags knows, each set to a value a debug build accepts.
const ALL_FLAGS: PackedStringArray = [
	"--fixture=res://x.json", "--time-scale=60", "--perf-log=user://p.csv", "--capture=user://c.png",
	"--qa-save-loop", "--qa-hand-feed=commit", "--max-fps=120", "--ignore-focus-loss", "--share-nudge-in=120",
]
## The scripts that call OS.get_cmdline_user_args() themselves. DevFlags gates its own read. The others are dev
## scenes and a dev SceneTree script that main.tscn never instances: they run only when a debug run names them.
## Phase 8: T2's share_check.gd (a windowed -s SceneTree script for the share card, never instanced by main.tscn)
## arrives with T2's wave 1. An entry whose file isn't in the tree yet is left out of the comparison, so this branch
## and the combined tree both pass.
const CMDLINE_READERS: PackedStringArray = [
	"res://src/core/dev/dev_flags.gd", "res://src/main/dev/integrated_capture.gd", "res://src/view/dev/cut_timing.gd",
	"res://src/view/dev/feed_pace.gd", "res://src/view/dev/look_probe.gd", "res://src/view/dev/scrubber.gd",
	"res://src/view/dev/share_check.gd",
]


func _fields(f: DevFlags) -> Dictionary:
	return {
		"fixture": f.fixture, "time_scale": f.time_scale, "perf_log": f.perf_log, "capture": f.capture,
		"qa_save_loop": f.qa_save_loop, "qa_hand_feed": f.qa_hand_feed, "max_fps": f.max_fps,
		"ignore_focus_loss": f.ignore_focus_loss, "share_nudge_in_s": f.share_nudge_in_s,
	}


func test_a_release_build_ignores_every_dev_flag() -> void:
	var empty: Dictionary = _fields(DevFlags.new())
	check_eq(_fields(DevFlags.parse_args(ALL_FLAGS, false)), empty, "release: every field stays at its default")
	var debug: Dictionary = _fields(DevFlags.parse_args(ALL_FLAGS, true))
	for key: String in empty:
		check_ne(debug[key], empty[key], "debug reads the flag behind `%s`, so the release check means something" % key)
	var flags_src: String = FileAccess.get_file_as_string("res://src/core/dev/dev_flags.gd")
	check(flags_src.contains("static func parse() -> DevFlags:\n\tif not OS.is_debug_build():\n\t\treturn DevFlags.new()"),
		"parse() returns an empty DevFlags before reading anything in a release build")


func test_the_session_gets_its_flags_only_from_parse() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/core/game_session.gd")
	check_eq(src.count("_flags = "), 1, "one assignment to Session._flags")
	check(src.contains("\t_flags = DevFlags.parse()\n"), "and it is DevFlags.parse()")
	check(src.contains("var _flags: DevFlags = DevFlags.new()"), "the default is empty")
	# Every use of a flag also checks the build itself (a second gate, AC-35.5; QA's mutation run showed --fixture
	# and --time-scale had only the first).
	for line: String in [
		"return _flags.qa_hand_feed if OS.is_debug_build() else &\"\"",
		"if OS.is_debug_build() and _flags.max_fps > 0:",
		"return _flags.share_nudge_in_s if OS.is_debug_build() else 0",
		"return OS.is_debug_build() and _flags.ignore_focus_loss and not OS.has_feature(\"mobile\")",
		"if OS.is_debug_build() and _flags.qa_save_loop:",
		"elif OS.is_debug_build() and _flags.qa_hand_feed != &\"\":",
		"var dir: String = FIXTURE_SAVE_DIR if OS.is_debug_build() and _flags.fixture != \"\" else SAVE_DIR",
		"elif OS.is_debug_build() and _flags.fixture == \"\" and not is_equal_approx(_flags.time_scale, 1.0):",
		"if OS.is_debug_build() and _flags.fixture != \"\":\n\t\tboot_from_fixture(_flags.fixture)",
		"if OS.is_debug_build():\n\t\t\tclock = DebugClock.new(_flags.time_scale)",
	]:
		check(src.contains(line), "second gate: " + line)


func test_the_command_line_readers_are_known() -> void:
	var found: PackedStringArray = PackedStringArray()
	var engine_args: PackedStringArray = PackedStringArray()
	for path: String in _gd_files("res://src"):
		var text: String = FileAccess.get_file_as_string(path)
		if text.contains("OS.get_cmdline_user_args()"):
			found.append(path)
		if text.contains("OS.get_cmdline_args()"):
			engine_args.append(path)
	found.sort()
	var known: PackedStringArray = PackedStringArray()
	for path: String in CMDLINE_READERS:
		if FileAccess.file_exists(path):
			known.append(path)
	known.sort()
	check_eq(found, known, "only these scripts read the command line (a new one needs a release gate or a reason)")
	check_eq(engine_args, PackedStringArray(), "nothing reads the engine's own arguments")
	var main_src: String = FileAccess.get_file_as_string("res://src/main/main.tscn")
	for path: String in CMDLINE_READERS:
		if path.contains("/dev/") and not path.ends_with("dev_flags.gd"):
			check(not main_src.contains(path.get_basename()), "main.tscn never instances " + path.get_file())


func _gd_files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_gd_files(dir.path_join(sub)))
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
