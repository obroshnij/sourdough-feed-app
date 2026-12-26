extends SceneTree
## QA, 6D (PERF-6D-mac): judges one feed_pace run log (tools/qa/perf_6d_mac.sh runs it headless after each windowed
## run). Prints `PERF_6D <mode> ...` with the [feed] line's numbers (Mac estimate) and `PERF_6D_RESULT PASS|FAIL`.
##   Godot --headless --path . -s res://tests/perf/feed_pace_gate.gd -- --log=<abs path> --mode=<hand|assist>
##     [--max-fps=<n>]   the --max-fps the run was given, if any (D-124: it wins over the screen's rate)
## The cap the feed must hold is the Session's own "feed fps N" from the FEED_PACE done line (t2-smooth's 5c025cc),
## and D-124's rule from the line's "Hz screen" (feed_pace_line.gd feed_cap(): the screen's rate when it reports
## 120 Hz or more, at most 120, else 60, and a --max-fps wins) when the line has no "feed fps". N must equal the
## rule either way. The prop step is judged per refresh when the [feed] line has it, else per frame (OD-67).
## Exit 0 on PASS, 1 on FAIL, 2 when the log has no [feed] line or can't be read. A FAIL also prints
## `PERF_6D_FAIL_KIND <mode> load|code`: "load" when every reason is a frame-time bar a busy Mac can miss (D-135).

const Line := preload("res://tests/perf/feed_pace_line.gd")


func _initialize() -> void:
	var log_path: String = ""
	var mode: String = "?"
	var max_fps: int = 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--log="):
			log_path = a.trim_prefix("--log=")
		elif a.begins_with("--mode="):
			mode = a.trim_prefix("--mode=")
		elif a.begins_with("--max-fps="):
			max_fps = a.trim_prefix("--max-fps=").to_int()
	var text: String = FileAccess.get_file_as_string(log_path) if log_path != "" else ""
	if text == "":
		print("PERF_6D_RESULT ERROR %s: no log at %s" % [mode, log_path])
		quit(2)
		return
	var f: Dictionary = {}
	var active: int = GameSession.ACTIVE_FPS
	var chosen: int = 0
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
			var c: RegExMatch = RegEx.create_from_string("feed fps ([0-9]+)").search(line)
			if c != null:
				chosen = c.get_string(1).to_int()
	if f.is_empty() or not done:
		print("PERF_6D_RESULT ERROR %s: no [feed] line or no FEED_PACE done line" % mode)
		quit(2)
		return
	print(("PERF_6D %s (Mac estimate): %d frames in %.1f s, p50 %.1f p95 %.1f p99 %.1f max %.1f ms, commit %.1f ms,"
		+ " entry max %.1f ms, over 17.5/33.4/50 ms %d/%d/%d, caps %s, cap changes %d, prop step %.1f mm (%s),"
		+ " region changes %d") % [mode, f["frames"], f["total_s"], f["p50"], f["p95"], f["p99"], f["max_ms"],
		f["commit_ms"], f["entry_max_ms"], f["over_17"], f["over_33"], f["over_50"], str(f["caps"]),
		f["cap_changes"], f["step_mm"], f["step_prop"], f["region_changes"]])
	# active_fps() is ACTIVE_FPS unless the run had --max-fps, so a log from a hand-run --max-fps feed still reads
	# right without the flag here.
	if max_fps <= 0 and active != GameSession.ACTIVE_FPS:
		max_fps = active
	var rule: int = Line.feed_cap(float(f["hz"]), max_fps)
	var cap: int = chosen if chosen > 0 else rule
	var even: int = maxi(roundi(float(f["hz"]) / float(maxi(cap, 1))), 1)
	var even_share: float = Line.share_in(f, cap, even)
	var step: Array = Line.judged_step(f, cap)
	var cadence: String = ("%.2f%% of frames at %d took %d refresh(es), an even cadence" % [even_share * 100.0, cap,
		even]) if even_share >= 0.0 else "no frames at %d" % cap
	print(("PERF_6D %s feed cap %d (D-124's; the Session's: active fps %d, feed fps %s; on a %.0f Hz screen with"
		+ " --max-fps %s: %d); %s (gated at 120 and up: %.0f%% in one); prop step judged %s: %.1f mm on %s, bar"
		+ " %.1f mm; staged %s")
		% [mode, cap, active, str(chosen) if chosen > 0 else "not printed", float(f["hz"]),
		str(max_fps) if max_fps > 0 else "none", rule, cadence, Line.ONE_REFRESH_MIN * 100.0, step[3], float(step[0]),
		step[1], float(step[2]), ["no", "yes"][int(f["staged"])] if int(f["staged"]) >= 0 else "not printed"])
	print("PERF_6D %s %s (QA-P6-58's tap frame is a watch item, not a bar; QA-P6-57's cuts must be on gpu)"
		% [mode, Line.phase7_text(f)])
	var slip: String = Line.slip_note(f, cap)
	if not slip.is_empty():
		print("PERF_6D %s note: %s" % [mode, slip])
	var bad: PackedStringArray = Line.failures(f, cap, valid)
	if chosen > 0 and chosen != rule:
		bad.append("the Session chose %d for the feed on a %.0f Hz screen (D-124 says %d)" % [chosen, float(f["hz"]), rule])
	if bad.is_empty():
		print("PERF_6D_RESULT PASS %s (Mac estimate)" % mode)
		quit(0)
	else:
		print("PERF_6D_RESULT FAIL %s: %s (Mac estimate)" % [mode, "; ".join(bad)])
		# D-135: perf_6d_mac.sh calls a fail NOISY, never PASS, only when the machine was busy and this says "load".
		print("PERF_6D_FAIL_KIND %s %s" % [mode, "load" if Line.load_sensitive_only(bad) else "code"])
		quit(1)
