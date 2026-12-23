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
## The iPhone 13 Pro's --max-fps=120 applied feed (build 5278b89, 2026-12-19), rebuilt in the trace's format from
## the numbers in test-plan §7 PERF-6D (the 0 counts over 33.4 and 50 ms follow from 0 over 17.5 ms). OD-65's bars.
const DEVICE_120_LINE: String = "[feed] device 120, rebuilt from test-plan §7: 2904 frames in 24.3 s, p50 8.3 p95 9.5 p99 11.5 max 16.2 ms, commit n/a, entry max 12.9 ms, after entry over 17.5 ms 0, over 33.4 ms 0, over 50 ms 0; cap 120 24.3 s (refreshes 1x2888 2x16); cap changes 0; 120 Hz screen; prop step max 11.5 mm (Prop_Jug); jar region changes 0; render CPU p50 0.33 p95 0.45 max 0.81 ms, GPU n/a"
## t2-smooth's synthetic sample of the 5c025cc line (OD-67), as sent through the director on 2026-12-21.
const T2_OD67_LINE: String = "[feed] applied #1: 1 frames in 0.0 s, p50 16.7 p95 16.7 p99 16.7 max 16.7 ms, commit n/a, staged yes, entry max 16.7 ms, after entry over 17.5 ms 0, over 33.4 ms 0, over 50 ms 0; cap 120 0.0 s (refreshes 2x1); cap changes 0; 120 Hz screen; prop step max 22.0 mm (Prop_Jug); prop step per refresh max 11.0 mm (Prop_Jug); jar region changes 0; render CPU p50 0.00 p95 0.00 max 0.00 ms, GPU n/a, crumb 1.00 liquid 0.00"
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
	var b: Dictionary = (f["refreshes"] as Dictionary).get(60, {})
	check_eq(b, FeedFrameTrace.refresh_buckets(t.intervals_at_cap(60), 60.0), "the refresh buckets at 60, as the trace counts them")
	check(Line.one_refresh_share(f, 60) > 0.97 and Line.one_refresh_share(f, 60) < 1.0,
		"two of about 120 frames took 2 refreshes: %.3f" % Line.one_refresh_share(f, 60))
	check(Line.failures(f, 60, true).is_empty(), "a clean trace passes: %s" % str(Line.failures(f, 60, true)))


## D-124: the feed's cap is the screen's rate when it reports 120 Hz or more, else 60, and a debug --max-fps wins.
## At 120 the prop step bar is 12.5 mm (the same 1.5 m/s, OD-65), and the one-refresh share reads the 120 bucket.
func test_perf_6d_mac_applies_d124s_cap_and_its_bars() -> void:
	check_eq(Line.feed_cap(120.0), 120, "a 120 Hz screen: 120")
	check_eq(Line.feed_cap(119.6), 120, "a screen reporting 119.6 Hz rounds to 120")
	check_eq(Line.feed_cap(144.0), 120, "a 144 Hz screen: 120 (T1's ceiling, the rate measured on a device)")
	for hz: float in [-1.0, 0.0, 60.0, 90.0, 119.4, 119.6, 119.88, 120.0, 144.0, 240.0]:
		check_eq(Line.feed_cap(hz), GameSession.feed_fps_for(hz), "QA's rule and T1's agree at %.2f Hz" % hz)
	check_eq(Line.feed_cap(90.0), GameSession.ACTIVE_FPS, "a 90 Hz screen: 60 (D-124 starts at 120)")
	check_eq(Line.feed_cap(60.0), GameSession.ACTIVE_FPS, "a 60 Hz screen: 60")
	check_eq(Line.feed_cap(-1.0), GameSession.ACTIVE_FPS, "headless, no rate: 60")
	check_eq(Line.feed_cap(120.0, 60), 60, "--max-fps=60 wins on a 120 Hz screen")
	check_eq(Line.feed_cap(60.0, 120), 120, "--max-fps=120 wins on a 60 Hz screen")
	check_close(Line.step_bar_mm(60), 25.0, 0.0, 0.0001, "25 mm at 60")
	check_close(Line.step_bar_mm(120), 12.5, 0.0, 0.0001, "12.5 mm at 120")
	# The device's 120 run (OD-65's numbers) passes the 120 cap and its bars.
	var d: Dictionary = Line.parse(DEVICE_120_LINE)
	if not check(not d.is_empty(), "the device 120 line parses"):
		return
	check_eq(d["refreshes"], {120: {1: 2888, 2: 16}}, "its buckets")
	check_close(Line.one_refresh_share(d, 120), 2888.0 / 2904.0, 0.0, 0.00001, "99.45% in one refresh")
	check(Line.one_refresh_share(d, 120) >= Line.ONE_REFRESH_MIN, "at or over OD-65's 99%")
	check_eq(Line.feed_cap(float(d["hz"])), 120, "its 120 Hz screen gives a 120 feed")
	check(Line.failures(d, 120, true).is_empty(), "it passes at 120: %s" % str(Line.failures(d, 120, true)))
	var step13: PackedStringArray = Line.failures(Line.parse(DEVICE_120_LINE.replace("11.5 mm (Prop_Jug)", "13.0 mm (Prop_Jug)")), 120, true)
	check(step13.size() == 1 and step13[0].contains("12.5 mm"), "a 13 mm step fails at 120: %s" % str(step13))
	check(Line.failures(d, 60, true).size() == 1, "and a 120 feed where D-124 says 60 fails on its cap")
	var judder: PackedStringArray = Line.failures(Line.parse(DEVICE_120_LINE.replace("1x2888 2x16", "1x2870 2x34")), 120, true)
	check(judder.size() == 1 and judder[0].contains("one refresh 98.83%"), "98.8%% in one refresh fails at 120: %s" % str(judder))
	# A synthetic 120 trace, through FeedFrameTrace's own line: 1 frame in 300 slips to 2 refreshes.
	var t := FeedFrameTrace.new("qa synthetic 120", 120.0)
	var us: int = 1_000_000
	for i: int in 300:
		var step_us: int = 16_667 if i == 199 else 8_333
		us += step_us
		var pos: Dictionary[StringName, Vector3] = {&"Prop_Spoon": Vector3(0.012 * i, 0.0, 0.0)}
		t.record(us, float(step_us) / 1_000_000.0, 120, &"qa", pos)
	var f: Dictionary = Line.parse(t.line())
	if not check(not f.is_empty(), "the 120 trace's line parses: %s" % t.line()):
		return
	check_eq((f["caps"] as Dictionary).keys(), [120], "one cap, 120")
	check_close(float(f["hz"]), 120.0, 0.0, 0.001, "on a 120 Hz screen")
	var share: float = Line.one_refresh_share(f, 120)
	check(share >= Line.ONE_REFRESH_MIN and share < 1.0, "about 99.7%% in one refresh: %.4f" % share)
	check(Line.failures(f, 120, true).is_empty(), "a 12 mm step passes at 120: %s" % str(Line.failures(f, 120, true)))
	check_eq(Line.one_refresh_share(f, 60), -1.0, "no frames at 60: no share")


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
	var at120: PackedStringArray = Line.failures(f, 120, true)
	check(at120.size() == 2 and at120[0].contains("caps") and at120[1].contains("12.5 mm"),
		"judged at 120 it fails on its cap and on its 20.8 mm step: %s" % str(at120))
	check_eq(Line.feed_cap(float(f["hz"])), 120, "after D-124 this Mac's 120 Hz screen gives a 120 feed, so this 60 line fails there")
	check_eq(f["refreshes"], {60: {1: 16, 2: 2651, 3: 5, 6: 1}}, "its buckets at 60 on the 120 Hz screen")
	check_close(Line.share_in(f, 60, 2), 2651.0 / 2673.0, 0.0, 0.00001, "99.18% took 2 refreshes, the even cadence at 60 there")
	check(Line.parse("FEED_PACE at the counter").is_empty(), "other lines are not [feed] lines")
	check(Line.failures({}, 60, true).size() == 1, "no line fails")


## OD-67 (decided 2026-12-21): the gate judges the prop step per refresh when the [feed] line has t2-smooth's field
## (5c025cc), and per frame when it doesn't. A step that is over the bar per frame only because its frame slipped a
## refresh is the slip, logged as a note, not a speed bug.
func test_perf_6d_mac_judges_the_step_per_refresh_when_the_line_has_it() -> void:
	var s: Dictionary = Line.parse(T2_OD67_LINE)
	if not check(not s.is_empty(), "t2-smooth's sample parses"):
		return
	check_close(float(s["step_mm"]), 22.0, 0.0, 0.001, "the per-frame step still reads 22.0")
	check_close(float(s["step_refresh_mm"]), 11.0, 0.0, 0.001, "the per-refresh step reads 11.0")
	check_eq(s["step_refresh_prop"], "Prop_Jug", "and its prop")
	check_eq(s["staged"], 1, "staged yes")
	check_eq(s["region_changes"], 0, "the fields after it still read")
	check_eq(s["gpu"], "GPU n/a", "the GPU text stops before the look")
	check_close(Line.step_refresh_bar_mm(120.0), 12.5, 0.0, 0.0001, "12.5 mm per refresh on a 120 Hz screen")
	check_close(Line.step_refresh_bar_mm(60.0), 25.0, 0.0, 0.0001, "25 mm per refresh on a 60 Hz screen")
	var no_step: Callable = func(bad: PackedStringArray) -> bool:
		for b: String in bad:
			if b.contains("prop step"):
				return false
		return true
	check(no_step.call(Line.failures(s, 120, true)), "11.0 mm per refresh passes the step bar: %s" % str(Line.failures(s, 120, true)))
	var old: Dictionary = Line.parse(T2_OD67_LINE.replace("prop step per refresh max 11.0 mm (Prop_Jug); ", "").replace(" staged yes,", ""))
	check_eq(old["step_refresh_mm"], -1.0, "an older line has no per-refresh step")
	check_eq(old["staged"], -1, "and no staged field")
	check(not no_step.call(Line.failures(old, 120, true)), "so its 22.0 mm per frame fails at 120: %s" % str(Line.failures(old, 120, true)))
	# FeedFrameTrace's own line at 120: 11 mm a refresh, and one slipped frame that carries 22 mm.
	var t := FeedFrameTrace.new("qa od-67", 120.0)
	var us: int = 1_000_000
	var x: float = 0.0
	for i: int in 200:
		var slip: bool = i == 150
		var step_us: int = 16_667 if slip else 8_333
		us += step_us
		x += 0.022 if slip else 0.011
		var pos: Dictionary[StringName, Vector3] = {&"Prop_Spoon": Vector3(x, 0.0, 0.0)}
		t.record(us, float(step_us) / 1_000_000.0, 120, &"qa", pos)
	var f: Dictionary = Line.parse(t.line())
	if not check(not f.is_empty(), "the OD-67 trace's line parses: %s" % t.line()):
		return
	check_close(float(f["step_mm"]), 22.0, 0.0, 0.05, "22 mm in the slipped frame")
	check_close(float(f["step_refresh_mm"]), 11.0, 0.0, 0.05, "11 mm per refresh")
	check_eq(f["staged"], 0, "staged no")
	check(Line.failures(f, 120, true).is_empty(), "it passes at 120, judged per refresh: %s" % str(Line.failures(f, 120, true)))
	var note: String = Line.slip_note(f, 120)
	check(note.contains("a slipped frame") and note.contains("22.0 mm"), "and the gate notes the slip: %s" % note)
	check_eq(Line.slip_note(Line.parse(DEVICE_120_LINE), 120), "", "no note when the per-refresh step is absent")
	var fast: PackedStringArray = Line.failures(Line.parse(t.line().replace("per refresh max 11.0 mm", "per refresh max 13.0 mm")), 120, true)
	check(fast.size() == 1 and fast[0].contains("13.0 mm") and fast[0].contains("per refresh"),
		"13 mm per refresh fails, a speed bug: %s" % str(fast))


## Phase 7 (t2-smooth 8716831, QA-P6-57 and QA-P6-58): the tap frame and the two cuts, last on the line. Built from
## FeedFrameTrace's own line, with no look so the GPU text must stop at ", tap " (it ran to the line's end before).
func test_perf_6d_mac_reads_the_tap_and_cut_fields() -> void:
	var pos: Dictionary[StringName, Vector3] = {}
	var t := FeedFrameTrace.new("qa p7", 120.0)
	t.start_after(1_000_000)
	var us: int = 1_067_600
	t.record(us, 0.0676, 120, &"counter", pos)
	for i: int in 70:
		us += 8_333
		t.record(us, 0.008333, 120, &"counter", pos)
	t.staged = true
	t.cut_begin = CutCost.new()
	t.cut_begin.cuts = 1
	t.cut_begin.gpu = true
	t.cut_begin.copy_ms = 0.12
	t.cut_begin.swaps = 1
	t.cut_begin.set_ms = 0.21
	t.cut_end = CutCost.new()
	t.cut_end.cuts = 1
	t.cut_end.read_ms = 4.5
	t.cut_end.convert_ms = 1.0
	t.cut_end.upload_ms = 0.5
	var line: String = t.line()
	var f: Dictionary = Line.parse(line)
	if not check(not f.is_empty(), "the line parses: %s" % line):
		return
	check_eq(String(f["gpu"]), "GPU n/a", "with no look, the GPU text stops at the tap: %s" % line)
	check_close(float(f["tap_ms"]), 67.6, 0.0, 0.05, "the tap's frame")
	check_close(float(f["max_ms"]), 8.333, 0.0, 0.05, "and it stays out of the max")
	check_eq(String(f["begin_cut"]), "gpu", "the begin cut copied on the GPU")
	check_close(float(f["begin_cut_ms"]), 0.33, 0.0, 0.005, "its total")
	var b: Dictionary = f["begin_cut_parts"]
	check_close(float(b.get("copy", -1.0)), 0.12, 0.0, 0.005, "its copy")
	check_close(float(b.get("set", -1.0)), 0.21, 0.0, 0.005, "its set swap")
	check_eq(String(f["end_cut"]), "cpu", "the end cut read back")
	check_close(float((f["end_cut_parts"] as Dictionary).get("read", -1.0)), 4.5, 0.0, 0.005, "its read")
	var bad: PackedStringArray = Line.failures(f, 120, true)
	check(bad.size() == 1 and bad[0].begins_with("end cut 6.00 ms on cpu"), "a readback cut fails the gate: %s" % str(bad))
	check_eq(Line.phase7_text(f), "tap 67.6 ms, begin cut 0.33 ms on gpu (copy 0.12, set 0.21), end cut 6.00 ms on cpu "
		+ "(read 4.50, convert 1.00, upload 0.50)", "the gate's report text")
	t.cut_end = null
	var g: Dictionary = Line.parse(t.line())
	check_eq(String(g["end_cut"]), "", "\"end cut none\" reads as no cut")
	check_close(float(g["end_cut_ms"]), -1.0, 0.0, 0.0, "with no total")
	check(Line.failures(g, 120, true).is_empty(), "and a GPU begin cut passes: %s" % str(Line.failures(g, 120, true)))
	# T2's sample tail (8716831), after a look: the look still stops the GPU text, and the fields read the same.
	var t2: Dictionary = Line.parse(DEVICE_120_LINE + ", crumb 0.50 liquid 0.25, tap 9.1 ms, begin cut 0.30 ms on gpu "
		+ "(copy 0.10, read 0.00, convert 0.00, upload 0.00, set 0.20), end cut none")
	check_eq(String(t2["gpu"]), "GPU n/a", "a look still ends the GPU text")
	check_close(float(t2["tap_ms"]), 9.1, 0.0, 0.0001, "tap")
	check_eq(String(t2["begin_cut"]), "gpu", "begin on gpu")
	check_close(float((t2["begin_cut_parts"] as Dictionary)["read"]), 0.0, 0.0, 0.0, "read 0")
	# A line from before Phase 7 has none of the fields, and nothing about them fails it.
	var old: Dictionary = Line.parse(DEVICE_120_LINE)
	check_close(float(old["tap_ms"]), -1.0, 0.0, 0.0, "no tap on an old line")
	check(String(old["begin_cut"]).is_empty() and String(old["end_cut"]).is_empty(), "no cuts on an old line")
	check_eq(Line.phase7_text(old), "tap n/a, begin cut none, end cut none", "the old line's report text")
	var none: Dictionary = Line.parse(DEVICE_120_LINE + ", tap n/a, begin cut none, end cut none")
	check_eq(String(none["gpu"]), "GPU n/a", "\"tap n/a\" ends the GPU text too")
	check_close(float(none["tap_ms"]), -1.0, 0.0, 0.0, "tap n/a")


func test_perf_6d_mac_scene_gate_and_script_are_wired() -> void:
	check(ResourceLoader.exists(SCENE), "feed_pace.tscn exists")
	var gate: GDScript = load(GATE) as GDScript
	check(gate != null and gate.can_instantiate(), "feed_pace_gate.gd parses")
	var pace: String = FileAccess.get_file_as_string("res://src/view/dev/feed_pace.gd")
	for flag: String in ["--pace=", "--mode=", "--csv=", "FEED_PACE done", "active fps", "feed fps", "NOT VALID",
			"trace.line()"]:
		check(pace.contains(flag), "feed_pace.gd still has %s" % flag)
	var sh: String = FileAccess.get_file_as_string(SCRIPT_SH)
	check(sh.contains("res://src/view/dev/feed_pace.tscn"), "perf_6d_mac.sh runs feed_pace")
	check(sh.contains("--qa-hand-feed=open") and sh.contains("--fixture="), "on the QA folder, from a fixture")
	check(sh.contains("--ignore-focus-loss"), "with T1's focus flag")
	check(sh.contains("res://tests/perf/feed_pace_gate.gd"), "and judges each log with the gate")
	check(sh.contains("mac-estimate") and sh.contains("Mac estimate"), "and labels its output a Mac estimate")
	check(sh.contains(".godot/qa_home"), "in this checkout's own user:// (QA-P6-48)")
	check(sh.contains("--max-fps=") and sh.contains('-- --log="$log" --mode="$mode" \\\n\t\t${extra[@]'),
		"--max-fps reaches the game and the gate alike")
	var gate_text: String = FileAccess.get_file_as_string(GATE)
	check(gate_text.contains("var cap: int = chosen if chosen > 0 else rule") and gate_text.contains("D-124 says"),
		"the gate takes the Session's feed fps when printed, else D-124's rule, and checks one against the other")
	check(gate_text.contains("Line.judged_step(") and gate_text.contains("Line.slip_note("),
		"and judges the prop step per refresh when the line has it (OD-67)")
	check(gate_text.contains("Line.phase7_text(f)"), "and prints the tap frame and the cuts (QA-P6-57, QA-P6-58)")


## D-135 (2026-12-23): the Mac hand gate is load-sensitive. perf_6d_mac.sh calls a fail NOISY, never PASS, only when
## the run was busy and every reason is a frame-time bar; any code-path reason keeps the FAIL. The bars don't move.
func test_perf_6d_mac_calls_only_frame_time_misses_load_sensitive() -> void:
	var f: Dictionary = Line.parse(DEVICE_120_LINE)
	check(Line.failures(f, 120, true).is_empty(), "the device line passes at 120")
	check(not Line.load_sensitive_only(PackedStringArray()), "a pass is not a load-sensitive fail")
	var slow: Dictionary = Line.parse(DEVICE_120_LINE.replace("refreshes 1x2888 2x16", "refreshes 1x2800 2x104"))
	var bad: PackedStringArray = Line.failures(slow, 120, true)
	check(bad.size() == 1 and bad[0].begins_with("one refresh "), "96.4%% in one refresh fails the 99%% bar: %s" % str(bad))
	check(Line.load_sensitive_only(bad), "and that miss alone is load-sensitive")
	var both: PackedStringArray = Line.failures(Line.parse(DEVICE_120_LINE.replace("refreshes 1x2888 2x16",
		"refreshes 1x2800 2x104").replace("prop step max 11.5 mm", "prop step max 17.0 mm")), 120, true)
	check(both.size() == 2 and Line.load_sensitive_only(both), "one refresh and the prop step together: %s" % str(both))
	for code: Array in [["cap changes 0", "cap changes 1"], ["jar region changes 0", "jar region changes 1"]]:
		var mixed: PackedStringArray = Line.failures(Line.parse(DEVICE_120_LINE.replace("refreshes 1x2888 2x16",
			"refreshes 1x2800 2x104").replace(code[0], code[1])), 120, true)
		check(mixed.size() == 2 and not Line.load_sensitive_only(mixed), "%s with the miss stays a code fail: %s"
			% [code[1], str(mixed)])
	check(not Line.load_sensitive_only(Line.failures(f, 120, false)), "a lost focus is never load")
	var sh: String = FileAccess.get_file_as_string(SCRIPT_SH)
	for want: String in ["PERF_6D_LOAD", "PERF_6D_FAIL_KIND", "PERF_6D_RESULT NOISY", "PERF_6D_BUSY_FAIL",
			"PERF_6D_AB_BUSY", "PERF_6D_MACHINE", "BUSY_CPU=50", "TRIES=3", "hw.perflevel0.physicalcpu", "WindowServer", "Not a PASS"]:
		check(sh.contains(want), "perf_6d_mac.sh has %s" % want)
	var code: PackedStringArray = PackedStringArray()
	for l: String in sh.split("\n"):
		if not l.strip_edges().begins_with("#"):
			code.append(l)
	var body: String = "\n".join(code)
	check(not body.contains("0.99") and not body.contains("12.5") and not body.contains("ONE_REFRESH"),
		"and no bar of its own outside its comments: the bars live in feed_pace_line.gd only")
	var gate: String = FileAccess.get_file_as_string(GATE)
	check(gate.contains("PERF_6D_FAIL_KIND") and gate.contains("Line.load_sensitive_only(bad)"),
		"the gate prints the fail's kind from Line.load_sensitive_only")
