extends RefCounted
## QA, 6D (test-plan §7 PERF-6D-mac, QA-P6-35): reads FeedFrameTrace's `[feed]` line, as feed_pace prints it, and
## judges it by what the Mac can show honestly: 0 cap changes and one cap, the feed's (D-124: the screen's refresh
## rate when it reports 120 Hz or more, else 60, and a debug --max-fps wins); no prop step over 1.5 m/s at that cap
## (ux §25.11: 25 mm at 60, 12.5 mm at 120, OD-65), read per refresh when the line has t2-smooth's field (OD-67,
## 5c025cc) and per frame when it doesn't; no jar region change before the ending (REGION_CHANGES_MAX); a
## run that kept the window's focus; at a cap of 120 or more, at least 99% of frames in one refresh (D-124's bar,
## measured on this Mac at 99.89 to 99.96% with --max-fps=120, Mac estimate). Frame times are Mac estimates and are
## only printed: the 20% regression rule needs a baseline run first (test-plan §7). Phase 7: a cut that read its
## frame back on the CPU fails (QA-P6-57); the Feed tap's own frame is printed as a watch item (QA-P6-58).
## Used by feed_pace_gate.gd (tools/qa/perf_6d_mac.sh) and tested headless by test_feed_pace.gd.

## ux §25.11: no prop moves more than 25 mm in one frame at 60 fps, which is 1.5 m/s (HandFeedView.PROP_STEP_MAX_MM).
const STEP_MAX_MM: float = 25.0
const STEP_SPEED_MM_S: float = STEP_MAX_MM * 60.0
## PERF-6D: the jar region never changes during a feed. The trace counts region changes only until the feed's
## ending (t2's f32a02b, QA-P6-52), so the main region coming back after it doesn't count.
const REGION_CHANGES_MAX: int = 0
## D-124: a feed runs at the screen's rate when the screen reports at least this many Hz, and never above
## FEED_FPS_MAX (T1's 122ccd3: 120, the rate measured on the device). QA's own copy of the rule, checked against
## GameSession.feed_fps_for() by test_feed_pace.gd.
const FEED_HZ_MIN: int = 120
const FEED_FPS_MAX: int = 120
## D-124 and OD-65, the bar at 120: at least 99% of a feed's frames take one refresh. Gated at FEED_HZ_MIN and up.
const ONE_REFRESH_MIN: float = 0.99
const NUMBER: String = "(-?[0-9]+(?:\\.[0-9]+)?)"


## The line's fields: label, frames, total_s, p50, p95, p99, max_ms, commit_ms (-1 for n/a), entry_max_ms,
## over_17, over_33, over_50, caps ({cap: seconds}), refreshes ({cap: {refreshes: frames}}), cap_changes, hz,
## step_mm, step_prop, region_changes, cpu_p50, cpu_p95, cpu_max, gpu. Empty when the line isn't a `[feed]` line.
## t2-smooth's optional fields (5c025cc): step_refresh_mm and step_refresh_prop (-1 and "" without "prop step per
## refresh max"), staged (1 for "staged yes", 0 for "staged no", -1 without it).
## Phase 7 fields (t2-smooth 8716831, QA-P6-57 and QA-P6-58), last on the line and optional: tap_ms (the Feed tap's
## own frame, kept out of every statistic; -1 for "tap n/a" or a line without it), and for "begin" and "end" the
## cut's CPU cost: <what>_cut ("gpu", "cpu" or "none" as the line says it, "" for "<what> cut none" or no field),
## <what>_cut_ms (the total, -1 without a cost) and <what>_cut_parts ({copy, read, convert, upload, set} in ms).
static func parse(line: String) -> Dictionary:
	var at: int = line.find("[feed] ")
	if at < 0:
		return {}
	var s: String = line.substr(at)
	var out: Dictionary = {}
	out["label"] = s.substr(7, s.find(":") - 7)
	var head := RegEx.create_from_string(
		"%s frames in %s s, p50 %s p95 %s p99 %s max %s ms" % [NUMBER, NUMBER, NUMBER, NUMBER, NUMBER, NUMBER])
	var m: RegExMatch = head.search(s)
	if m == null:
		return {}
	for i: int in 6:
		out[["frames", "total_s", "p50", "p95", "p99", "max_ms"][i]] = m.get_string(i + 1).to_float()
	out["frames"] = int(out["frames"])
	var commit: RegExMatch = RegEx.create_from_string("commit %s ms" % NUMBER).search(s)
	out["commit_ms"] = commit.get_string(1).to_float() if commit != null else -1.0
	var pairs: Array[Array] = [
		["entry_max_ms", "entry max %s ms"], ["over_17", "over 17.5 ms %s"], ["over_33", "over 33.4 ms %s"],
		["over_50", "over 50 ms %s"], ["cap_changes", "cap changes %s"], ["hz", "%s Hz screen"],
		["region_changes", "jar region changes %s"], ["cpu_p50", "render CPU p50 %s"], ["cpu_p95", "p95 %s max"],
		["cpu_max", "max %s ms, GPU"]]
	for p: Array in pairs:
		var r: RegExMatch = RegEx.create_from_string(String(p[1]) % NUMBER).search(s)
		if r == null:
			return {}
		out[p[0]] = r.get_string(1).to_float()
	for k: String in ["over_17", "over_33", "over_50", "cap_changes", "region_changes"]:
		out[k] = int(out[k])
	var step: RegExMatch = RegEx.create_from_string("prop step max %s mm \\(([^)]*)\\)" % NUMBER).search(s)
	if step == null:
		return {}
	out["step_mm"] = step.get_string(1).to_float()
	out["step_prop"] = step.get_string(2)
	var per: RegExMatch = RegEx.create_from_string("prop step per refresh max %s mm \\(([^)]*)\\)" % NUMBER).search(s)
	out["step_refresh_mm"] = per.get_string(1).to_float() if per != null else -1.0
	out["step_refresh_prop"] = per.get_string(2) if per != null else ""
	var staged: RegExMatch = RegEx.create_from_string(", staged (yes|no), ").search(s)
	out["staged"] = (1 if staged.get_string(1) == "yes" else 0) if staged != null else -1
	var caps: Dictionary = {}
	var refreshes: Dictionary = {}
	var bucket := RegEx.create_from_string("([0-9]+)x([0-9]+)")
	for c: RegExMatch in RegEx.create_from_string("cap ([0-9]+) %s s \\(refreshes([^)]*)\\)" % NUMBER).search_all(s):
		var cap: int = int(c.get_string(1))
		caps[cap] = c.get_string(2).to_float()
		var b: Dictionary = {}
		for k: RegExMatch in bucket.search_all(c.get_string(3)):
			b[k.get_string(1).to_int()] = k.get_string(2).to_int()
		refreshes[cap] = b
	out["caps"] = caps
	out["refreshes"] = refreshes
	var tap: RegExMatch = RegEx.create_from_string(", tap %s ms" % NUMBER).search(s)
	out["tap_ms"] = tap.get_string(1).to_float() if tap != null else -1.0
	var cut := RegEx.create_from_string(
		"(begin|end) cut %s ms on (gpu|cpu|none) \\(copy %s, read %s, convert %s, upload %s, set %s\\)"
		% [NUMBER, NUMBER, NUMBER, NUMBER, NUMBER, NUMBER])
	for what: String in ["begin", "end"]:
		out[what + "_cut"] = ""
		out[what + "_cut_ms"] = -1.0
		out[what + "_cut_parts"] = {}
	for c: RegExMatch in cut.search_all(s):
		var what: String = c.get_string(1)
		out[what + "_cut"] = c.get_string(3)
		out[what + "_cut_ms"] = c.get_string(2).to_float()
		var parts: Dictionary = {}
		for i: int in 5:
			parts[["copy", "read", "convert", "upload", "set"][i]] = c.get_string(i + 4).to_float()
		out[what + "_cut_parts"] = parts
	# The GPU text runs to the next field: the look (", crumb ") or, on a line with no look, the Phase 7 fields
	# (", tap "), whichever comes first.
	var gpu: String = s.substr(s.rfind("GPU"))
	var stop: int = gpu.length()
	for after: String in [", crumb ", ", tap "]:
		var i: int = gpu.find(after)
		if i >= 0:
			stop = mini(stop, i)
	out["gpu"] = gpu.substr(0, stop)
	return out


## D-124: the cap a feed holds on a screen that reports `hz`. A debug --max-fps=<n> (`max_fps` above 0) wins.
## Otherwise the screen's rate, rounded and at most FEED_FPS_MAX, when it is FEED_HZ_MIN or more, else ACTIVE_FPS.
## Headless reports no rate (FeedFrameTrace then says 60), so it gets ACTIVE_FPS.
static func feed_cap(hz: float, max_fps: int = 0) -> int:
	if max_fps > 0:
		return max_fps
	var r: int = roundi(hz)
	return mini(r, FEED_FPS_MAX) if r >= FEED_HZ_MIN else GameSession.ACTIVE_FPS


## The largest prop step allowed at `cap`, in mm: the same 1.5 m/s (25 mm at 60, 12.5 mm at 120).
static func step_bar_mm(cap: int) -> float:
	return STEP_SPEED_MM_S / float(maxi(cap, 1))


## OD-67: the largest prop step allowed in one refresh of a `hz` screen, in mm: the same 1.5 m/s (12.5 mm on a
## 120 Hz screen at any cap, 25 mm on a 60 Hz one). FeedFrameTrace counts a frame's refreshes on the same rate.
static func step_refresh_bar_mm(hz: float) -> float:
	return STEP_SPEED_MM_S / maxf(hz, 1.0)


## OD-67: the step the gate judges, as [mm, prop, bar mm, what]: per refresh when the line has it, else per frame.
static func judged_step(f: Dictionary, cap: int) -> Array:
	var per: float = float(f.get("step_refresh_mm", -1.0))
	if per >= 0.0:
		return [per, String(f["step_refresh_prop"]), step_refresh_bar_mm(float(f["hz"])),
			"per refresh on a %.0f Hz screen" % float(f["hz"])]
	return [float(f["step_mm"]), String(f["step_prop"]), step_bar_mm(cap), "per frame at %d" % cap]


## OD-67: a note when the per-frame step is over the cap's bar but the per-refresh step isn't. That step fell in a
## slipped frame, which carried two refreshes' motion: the slip, logged as one, not a speed bug. Empty otherwise.
static func slip_note(f: Dictionary, cap: int) -> String:
	var per: float = float(f.get("step_refresh_mm", -1.0))
	var bar: float = step_bar_mm(cap)
	if per < 0.0 or float(f["step_mm"]) <= bar + 0.001 or per > step_refresh_bar_mm(float(f["hz"])) + 0.001:
		return ""
	return "prop step %.1f mm on %s is over %.1f mm per frame at %d, but %.1f mm per refresh: a slipped frame (OD-67)" \
		% [float(f["step_mm"]), f["step_prop"], bar, cap, per]


## The share of the frames at `cap` that took exactly one refresh, 0 to 1 (-1 when the line has none at that cap).
static func one_refresh_share(f: Dictionary, cap: int) -> float:
	return share_in(f, cap, 1)


## The share of the frames at `cap` that took exactly `refreshes` refreshes, 0 to 1 (-1 when there are none at `cap`).
## An even cadence at `cap` puts them all in roundi(hz / cap): 1 at 120 on a 120 Hz screen, 2 at 60 on it.
static func share_in(f: Dictionary, cap: int, refreshes: int) -> float:
	var all: Dictionary = f.get("refreshes", {})
	var b: Dictionary = all.get(cap, {})
	var total: int = 0
	for k: int in b:
		total += int(b[k])
	return float(int(b.get(refreshes, 0))) / float(total) if total > 0 else -1.0


## What fails the Mac gate for one run, empty when it passes. `cap` is the cap the feed must hold (feed_cap()),
## and the one-refresh bar at 120 and up follows it. The prop step bar is judged_step()'s (OD-67).
static func failures(f: Dictionary, cap: int, valid: bool) -> PackedStringArray:
	var out := PackedStringArray()
	if f.is_empty():
		out.append("no [feed] line")
		return out
	if not valid:
		out.append("the run lost the window's focus (NOT VALID)")
	if int(f["cap_changes"]) != 0:
		out.append("cap changes %d (want 0)" % int(f["cap_changes"]))
	var caps: Dictionary = f["caps"]
	if caps.size() != 1 or not caps.has(cap):
		out.append("caps %s (want only %d)" % [str(caps), cap])
	var step: Array = judged_step(f, cap)
	if float(step[0]) > float(step[2]) + 0.001:
		out.append("prop step %.1f mm on %s (want %.1f mm or less %s)" % [float(step[0]), step[1], float(step[2]), step[3]])
	var share: float = one_refresh_share(f, cap)
	if cap >= FEED_HZ_MIN and share >= 0.0 and share < ONE_REFRESH_MIN:
		out.append("one refresh %.2f%% of frames at %d (want %.0f%% or more)" % [share * 100.0, cap, ONE_REFRESH_MIN * 100.0])
	if int(f["region_changes"]) > REGION_CHANGES_MAX:
		out.append("jar region changes %d (want %d)" % [int(f["region_changes"]), REGION_CHANGES_MAX])
	if int(f["frames"]) < 60:
		out.append("only %d frames" % int(f["frames"]))
	# QA-P6-57 (t2-smooth 8716831): with a RenderingDevice (the Mobile renderer, on the Mac and the iPhone) a cut
	# copies its frame on the GPU. "on cpu" means it fell back to the readback that cost the commit frame 46.9 ms.
	for what: String in ["begin", "end"]:
		if String(f.get(what + "_cut", "")) == "cpu":
			out.append("%s cut %.2f ms on cpu, a readback (want on gpu, QA-P6-57)" % [what, float(f[what + "_cut_ms"])])
	return out


## D-135 (2026-12-23): which of failures()' reasons a busy Mac can cause. Only the frame-time bars move with load: the
## prop step (a frame that slips a refresh carries a longer step) and the one-refresh share. Cap changes, the caps,
## a lost focus, region changes, too few frames and a cut on the CPU are code paths, not load, so a run that fails
## one of them fails whatever the machine was doing. True when `bad` is not empty and every reason is load-sensitive.
static func load_sensitive_only(bad: PackedStringArray) -> bool:
	if bad.is_empty():
		return false
	for reason: String in bad:
		if not (reason.begins_with("prop step ") or reason.begins_with("one refresh ")):
			return false
	return true


## The Phase 7 fields as one report text: "tap 9.1 ms, begin cut 0.30 ms on gpu (copy 0.10, set 0.20), end cut none".
## Parts at 0 are left out. The tap's frame is a watch item, not a bar (QA-P6-58).
static func phase7_text(f: Dictionary) -> String:
	var parts := PackedStringArray()
	parts.append("tap %.1f ms" % float(f["tap_ms"]) if float(f.get("tap_ms", -1.0)) >= 0.0 else "tap n/a")
	for what: String in ["begin", "end"]:
		var how: String = String(f.get(what + "_cut", ""))
		if how.is_empty():
			parts.append("%s cut none" % what)
			continue
		var costs := PackedStringArray()
		var by: Dictionary = f[what + "_cut_parts"]
		for k: String in ["copy", "read", "convert", "upload", "set"]:
			if float(by.get(k, 0.0)) > 0.0:
				costs.append("%s %.2f" % [k, float(by[k])])
		parts.append("%s cut %.2f ms on %s (%s)" % [what, float(f[what + "_cut_ms"]), how,
			", ".join(costs) if not costs.is_empty() else "no part over 0"])
	return ", ".join(parts)
