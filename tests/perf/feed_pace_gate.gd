extends SceneTree
## QA, 6D (PERF-6D-mac): judges one feed_pace run log (tools/qa/perf_6d_mac.sh runs it headless after each windowed
## run). Prints `PERF_6D <mode> ...` with the [feed] line's numbers (Mac estimate) and `PERF_6D_RESULT PASS|FAIL`.
##   Godot --headless --path . -s res://tests/perf/feed_pace_gate.gd -- --log=<abs path> --mode=<hand|assist>
## Exit 0 on PASS, 1 on FAIL, 2 when the log has no [feed] line or can't be read.

const Line := preload("res://tests/perf/feed_pace_line.gd")


func _initialize() -> void:
	var log_path: String = ""
	var mode: String = "?"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--log="):
			log_path = a.trim_prefix("--log=")
		elif a.begins_with("--mode="):
			mode = a.trim_prefix("--mode=")
	var text: String = FileAccess.get_file_as_string(log_path) if log_path != "" else ""
	if text == "":
		print("PERF_6D_RESULT ERROR %s: no log at %s" % [mode, log_path])
		quit(2)
		return
	var f: Dictionary = {}
	var active: int = GameSession.ACTIVE_FPS
	var valid: bool = true
	var done: bool = false
	for line: String in text.split("\n"):
		if line.contains("[feed] "):
			f = Line.parse(line)
		if line.begins_with("FEED_PACE done "):
			done = true
			valid = not line.contains("NOT VALID")
			var m: RegExMatch = RegEx.create_from_string("active fps ([0-9]+)").search(line)
			if m != null:
				active = m.get_string(1).to_int()
	if f.is_empty() or not done:
		print("PERF_6D_RESULT ERROR %s: no [feed] line or no FEED_PACE done line" % mode)
		quit(2)
		return
	print(("PERF_6D %s (Mac estimate): %d frames in %.1f s, p50 %.1f p95 %.1f p99 %.1f max %.1f ms, commit %.1f ms,"
		+ " entry max %.1f ms, over 17.5/33.4/50 ms %d/%d/%d, caps %s, cap changes %d, prop step %.1f mm (%s),"
		+ " region changes %d") % [mode, f["frames"], f["total_s"], f["p50"], f["p95"], f["p99"], f["max_ms"],
		f["commit_ms"], f["entry_max_ms"], f["over_17"], f["over_33"], f["over_50"], str(f["caps"]),
		f["cap_changes"], f["step_mm"], f["step_prop"], f["region_changes"]])
	var bad: PackedStringArray = Line.failures(f, active, valid)
	if bad.is_empty():
		print("PERF_6D_RESULT PASS %s (Mac estimate)" % mode)
		quit(0)
	else:
		print("PERF_6D_RESULT FAIL %s: %s (Mac estimate)" % [mode, "; ".join(bad)])
		quit(1)
