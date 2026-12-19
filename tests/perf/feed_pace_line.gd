extends RefCounted
## QA, 6D (test-plan §7 PERF-6D-mac, QA-P6-35): reads FeedFrameTrace's `[feed]` line, as feed_pace prints it, and
## judges it by what the Mac can show honestly: 0 cap changes and one cap, the active one; no prop step over
## 25 mm (ux §25.11); no jar region change before the ending (REGION_CHANGES_MAX); a run that kept the window's
## focus. Frame times are Mac estimates and are only printed: the 20% regression rule needs a baseline run first
## (test-plan §7). Used by feed_pace_gate.gd (tools/qa/perf_6d_mac.sh) and tested headless by test_feed_pace.gd.

## ux §25.11: no prop moves more than 25 mm in one frame.
const STEP_MAX_MM: float = 25.0
## The trace counts region changes up to the end of the props' exit, so it also counts the main region coming back
## when the counter closes after the ending (seen on every run, QA-P6-52). 1 is that one; any change during the
## feed makes 2 or more. Drop to 0 once the trace counts only up to the ending.
const REGION_CHANGES_MAX: int = 1
const NUMBER: String = "(-?[0-9]+(?:\\.[0-9]+)?)"


## The line's fields: label, frames, total_s, p50, p95, p99, max_ms, commit_ms (-1 for n/a), entry_max_ms,
## over_17, over_33, over_50, caps ({cap: seconds}), cap_changes, hz, step_mm, step_prop, region_changes,
## cpu_p50, cpu_p95, cpu_max, gpu. Empty when the line isn't a `[feed]` line.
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
	var caps: Dictionary = {}
	for c: RegExMatch in RegEx.create_from_string("cap ([0-9]+) %s s \\(refreshes" % NUMBER).search_all(s):
		caps[int(c.get_string(1))] = c.get_string(2).to_float()
	out["caps"] = caps
	out["gpu"] = s.substr(s.rfind("GPU"))
	return out


## What fails the Mac gate for one run, empty when it passes. `active` is the cap the feed must hold.
static func failures(f: Dictionary, active: int, valid: bool) -> PackedStringArray:
	var out := PackedStringArray()
	if f.is_empty():
		out.append("no [feed] line")
		return out
	if not valid:
		out.append("the run lost the window's focus (NOT VALID)")
	if int(f["cap_changes"]) != 0:
		out.append("cap changes %d (want 0)" % int(f["cap_changes"]))
	var caps: Dictionary = f["caps"]
	if caps.size() != 1 or not caps.has(active):
		out.append("caps %s (want only %d)" % [str(caps), active])
	if float(f["step_mm"]) > STEP_MAX_MM:
		out.append("prop step %.1f mm on %s (want %.0f mm or less)" % [float(f["step_mm"]), f["step_prop"], STEP_MAX_MM])
	if int(f["region_changes"]) > REGION_CHANGES_MAX:
		out.append("jar region changes %d (want %d, the main region's return after the ending)" % [
			int(f["region_changes"]), REGION_CHANGES_MAX])
	if int(f["frames"]) < 60:
		out.append("only %d frames" % int(f["frames"]))
	return out
