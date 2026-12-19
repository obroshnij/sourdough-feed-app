extends TestCase
## QA, 6D (test-plan §7 PERF-6D-mac, QA-P6-35): feed_pace needs a window, so the gate can't run it; tools/qa/
## perf_6d_mac.sh does, and judges each run's `[feed]` line with feed_pace_line.gd. This keeps that judge in step
## with FeedFrameTrace's real line (built here from synthetic frames, no window), checks each gate fails when it
## should, and keeps the scene, the gate script and the shell script wired together.

const Line := preload("res://tests/perf/feed_pace_line.gd")
const SCENE: String = "res://src/view/dev/feed_pace.tscn"
const GATE: String = "res://tests/perf/feed_pace_gate.gd"
const SCRIPT_SH: String = "res://tools/qa/perf_6d_mac.sh"
## A real line from tools/qa/perf_6d_mac.sh on this Mac, 2026-12-19, on t2's QA-P6-52 fix f32a02b (Mac estimate).
const MAC_LINE: String = "[feed] paced hand, 4.0 s pauses, ended applied: 2673 frames in 44.5 s, p50 16.7 p95 18.4 p99 19.3 max 50.6 ms, commit 54.0 ms, entry max 21.1 ms, after entry over 17.5 ms 460, over 33.4 ms 1, over 50 ms 1; cap 60 44.5 s (refreshes 1x16 2x2651 3x5 6x1); cap changes 0; 120 Hz screen; prop step max 20.8 mm (Prop_Spoon); jar region changes 0; render CPU p50 0.37 p95 0.46 max 0.62 ms, GPU n/a (Mac estimate)"


func test_perf_6d_mac_reads_feed_frame_traces_own_line() -> void:
	# 120 frames at 60, one of them a 30 ms hitch, a prop moving 2 mm a frame, a commit frame of 40 ms.
	var t := FeedFrameTrace.new("qa synthetic", 60.0)
	var us: int = 1_000_000
	for i: int in 121:
		if i == 101:
			# The next frame recorded is the commit's (the 40 ms one).
			t.mark_commit()
		var step_us: int = 40_000 if i == 101 else (30_000 if i == 50 else 16_667)
		us += step_us
		var pos: Dictionary[StringName, Vector3] = {&"Prop_Jug": Vector3(0.002 * i, 0.0, 0.0)}
		t.record(us, float(step_us) / 1_000_000.0, 60, &"qa", pos)
	var f: Dictionary = Line.parse(t.line())
	if not check(not f.is_empty(), "the trace's own line parses: %s" % t.line()):
		return
	check_eq(f["label"], "qa synthetic", "label")
	check_eq(f["frames"], t.frames(), "frames")
	check_close(float(f["commit_ms"]), 40.0, 0.0, 0.05, "the commit frame on its own")
	check_close(float(f["max_ms"]), 30.0, 0.0, 0.05, "the hitch is the max")
	check_eq(f["over_17"], 1, "one frame over 17.5 ms after the entry")
	check_eq(f["cap_changes"], 0, "no cap change")
	check_eq((f["caps"] as Dictionary).keys(), [60], "one cap, 60")
	check_close(float(f["step_mm"]), 2.0, 0.0, 0.05, "the prop step in mm")
	check_eq(f["step_prop"], "Prop_Jug", "and which prop")
	check_eq(f["region_changes"], 0, "no region change")
	check(String(f["gpu"]).begins_with("GPU"), "the GPU part: %s" % f["gpu"])
	check(Line.failures(f, 60, true).is_empty(), "a clean trace passes: %s" % str(Line.failures(f, 60, true)))


func test_perf_6d_mac_judges_a_real_mac_line_and_each_gate_fails_when_it_should() -> void:
	var f: Dictionary = Line.parse(MAC_LINE)
	if not check(not f.is_empty(), "the Mac line parses"):
		return
	check_eq(f["frames"], 2673, "frames")
	check_close(float(f["p95"]), 18.4, 0.0, 0.001, "p95")
	check_eq(f["over_33"], 1, "over 33.4 ms")
	check_eq(f["caps"], {60: 44.5}, "caps")
	check_close(float(f["hz"]), 120.0, 0.0, 0.001, "screen Hz")
	check_close(float(f["cpu_p95"]), 0.46, 0.0, 0.001, "render CPU p95")
	check(Line.failures(f, 60, true).is_empty(), "it passes: %s" % str(Line.failures(f, 60, true)))
	var cases: Array[Array] = [
		["cap changes 0", "cap changes 2", "cap changes 2"],
		["cap 60 44.5 s (refreshes", "cap 30 4.0 s (refreshes 2x1); cap 60 40.5 s (refreshes", "caps"],
		["prop step max 20.8 mm", "prop step max 25.1 mm", "prop step 25.1 mm"],
		["jar region changes 0", "jar region changes 1", "jar region changes 1"],
		["2673 frames", "12 frames", "only 12 frames"],
	]
	for c: Array in cases:
		var bad: PackedStringArray = Line.failures(Line.parse(MAC_LINE.replace(c[0], c[1])), 60, true)
		check(bad.size() == 1 and bad[0].contains(c[2]), "%s fails with '%s': %s" % [c[1], c[2], str(bad)])
	check(Line.failures(f, 60, false).size() == 1, "a run that lost focus fails")
	check(Line.failures(f, 120, true).size() == 1, "a --max-fps=120 run must hold 120, not 60")
	check(Line.parse("FEED_PACE at the counter").is_empty(), "other lines are not [feed] lines")
	check(Line.failures({}, 60, true).size() == 1, "no line fails")


func test_perf_6d_mac_scene_gate_and_script_are_wired() -> void:
	check(ResourceLoader.exists(SCENE), "feed_pace.tscn exists")
	var gate: GDScript = load(GATE) as GDScript
	check(gate != null and gate.can_instantiate(), "feed_pace_gate.gd parses")
	var pace: String = FileAccess.get_file_as_string("res://src/view/dev/feed_pace.gd")
	for flag: String in ["--pace=", "--mode=", "--csv=", "FEED_PACE done", "active fps", "NOT VALID", "trace.line()"]:
		check(pace.contains(flag), "feed_pace.gd still has %s" % flag)
	var sh: String = FileAccess.get_file_as_string(SCRIPT_SH)
	check(sh.contains("res://src/view/dev/feed_pace.tscn"), "perf_6d_mac.sh runs feed_pace")
	check(sh.contains("--qa-hand-feed=open") and sh.contains("--fixture="), "on the QA folder, from a fixture")
	check(sh.contains("--ignore-focus-loss"), "with T1's focus flag")
	check(sh.contains("res://tests/perf/feed_pace_gate.gd"), "and judges each log with the gate")
	check(sh.contains("mac-estimate") and sh.contains("Mac estimate"), "and labels its output a Mac estimate")
	check(sh.contains(".godot/qa_home"), "in this checkout's own user:// (QA-P6-48)")
