class_name PerfAb
extends RefCounted
## QA, Phase 8 (test-plan §7 PERF-P8-STREAM-mac and PERF-P8-BUBBLES-mac, architecture §18.9): compares Mac runs of
## the same scene, with a QualityTier debug switch turning a feature off (the "off" arm) and as it ships (the "on"
## arm), one CSV per run. Every number is a Mac estimate, never a device result. tools/qa/perf_6d_mac.sh runs the
## arms and tests/perf/perf_ab_gate.gd calls this; tests/perf/test_perf_ab.gd checks it on made-up tables.
## Each run gives one p50; an arm is the median of its runs' p50s, and the noise is the larger spread of p50s
## within an arm. Over the bar but within the noise is no verdict (INCONCLUSIVE), so one noisy run on a busy Mac
## never passes or fails a feature. In QA's A/A run (a switch that did nothing, 2 pairs, load average 14) the
## per-run GPU p50s spread by up to 0.23 ms within an arm (QA-P8-2).
## - stream: feed_pace CSVs (FeedFrameTrace.CSV_HEADER). Only frames whose `stream` column names a pour count,
##   in both arms, so a 3 to 5 s pour isn't diluted in a 45 s feed. GPU p50 on minus off at most +0.5 ms, CPU
##   p50 at most +0.2 ms. Without a `stream` column the whole runs are printed but the verdict is NOT_AVAILABLE.
## - close_bubbles: held_capture CSVs. Only `held_3x` rows. GPU p50 at most +0.8 ms, and no more draw calls on
##   than off.
## GPU time reads 0 on Metal in Godot 4.7.2 (PERF-01b), so an arm with no GPU time is an ERROR that names the fix:
## run with --rendering-driver vulkan.

const STREAM_GPU_MS: float = 0.5
const STREAM_CPU_MS: float = 0.2
const BUBBLES_GPU_MS: float = 0.8
const MIN_FRAMES: int = 30

const PASS: String = "PASS"
const FAIL: String = "FAIL"
const ERROR: String = "ERROR"
const NOT_AVAILABLE: String = "NOT_AVAILABLE"
const INCONCLUSIVE: String = "INCONCLUSIVE"


## {"header": PackedStringArray, "rows": Array[PackedStringArray]} from CSV text with a header line.
## Empty when there is no header.
static func parse_csv(text: String) -> Dictionary:
	var lines: PackedStringArray = text.strip_edges().split("\n")
	if lines.is_empty() or lines[0].strip_edges() == "":
		return {}
	var header: PackedStringArray = lines[0].strip_edges().split(",")
	var rows: Array[PackedStringArray] = []
	for i: int in range(1, lines.size()):
		var line: String = lines[i].strip_edges()
		if line != "":
			rows.append(line.split(","))
	return {"header": header, "rows": rows}


static func read_csv(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return parse_csv(FileAccess.get_file_as_string(path))


## Rows whose column `col` passes `keep` (a Callable taking the cell's String). All rows when `col` is missing
## and `keep` is invalid.
static func rows_where(table: Dictionary, col: String, keep: Callable) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	if table.is_empty():
		return out
	var i: int = (table["header"] as PackedStringArray).find(col)
	for row: PackedStringArray in table["rows"]:
		if not keep.is_valid():
			out.append(row)
		elif i >= 0 and i < row.size() and bool(keep.call(row[i])):
			out.append(row)
	return out


## The numbers in column `col` of `rows`, skipping empty cells, "n/a" and anything that isn't a number.
static func numbers(table: Dictionary, rows: Array[PackedStringArray], col: String) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	if table.is_empty():
		return out
	var i: int = (table["header"] as PackedStringArray).find(col)
	if i < 0:
		return out
	for row: PackedStringArray in rows:
		if i < row.size() and row[i].is_valid_float():
			out.append(row[i].to_float())
	return out


## The p-th quantile (0..1) by nearest rank; 0.0 for no values.
static func pct(values: PackedFloat64Array, p: float) -> float:
	if values.is_empty():
		return 0.0
	var v: PackedFloat64Array = values.duplicate()
	v.sort()
	return v[clampi(ceili(p * v.size()) - 1, 0, v.size() - 1)]


static func _measured(gpu: PackedFloat64Array) -> bool:
	for g: float in gpu:
		if g > 0.0:
			return true
	return false


static func _has(table: Dictionary, col: String) -> bool:
	return not table.is_empty() and (table["header"] as PackedStringArray).has(col)


## The median of per-run values (the mean of the middle two for an even count); 0.0 for none.
static func median(values: PackedFloat64Array) -> float:
	if values.is_empty():
		return 0.0
	var v: PackedFloat64Array = values.duplicate()
	v.sort()
	var mid: int = v.size() >> 1
	return v[mid] if v.size() % 2 == 1 else (v[mid - 1] + v[mid]) * 0.5


static func _spread(values: PackedFloat64Array) -> float:
	if values.size() < 2:
		return 0.0
	var v: PackedFloat64Array = values.duplicate()
	v.sort()
	return v[v.size() - 1] - v[0]


## One arm's runs: per run, the p50 of `col` over the rows `pick` keeps. {"p50s", "frames", "measured"}.
static func _arm(tables: Array[Dictionary], pick_col: String, pick: Callable, col: String) -> Dictionary:
	var p50s: PackedFloat64Array = PackedFloat64Array()
	var frames: int = 0
	var measured: bool = true
	for t: Dictionary in tables:
		var rows: Array[PackedStringArray] = rows_where(t, pick_col, pick)
		var vals: PackedFloat64Array = numbers(t, rows, col)
		frames += rows.size()
		measured = measured and _measured(vals)
		p50s.append(pct(vals, 0.5))
	return {"p50s": p50s, "frames": frames, "measured": measured and not tables.is_empty()}


## The verdict for one bar: PASS when on minus off (medians of the per-run p50s) is at most `bar`; FAIL when it is
## over the bar and over the noise (the larger spread of per-run p50s within an arm); else INCONCLUSIVE, so a
## noisy Mac never passes or fails a feature on its own (test-plan QA-P8-2).
static func _judge(off: Dictionary, on: Dictionary, bar: float) -> Dictionary:
	var off_p50s: PackedFloat64Array = off["p50s"]
	var on_p50s: PackedFloat64Array = on["p50s"]
	var d: float = median(on_p50s) - median(off_p50s)
	var noise: float = maxf(_spread(off_p50s), _spread(on_p50s))
	var status: String = PASS if d <= bar else (FAIL if d > noise else INCONCLUSIVE)
	return {"delta": d, "noise": noise, "status": status}


static func _worst(a: String, b: String) -> String:
	for s: String in [ERROR, FAIL, INCONCLUSIVE, NOT_AVAILABLE]:
		if a == s or b == s:
			return s
	return PASS


static func _runs(arm: Dictionary) -> String:
	var out: PackedStringArray = PackedStringArray()
	for v: float in (arm["p50s"] as PackedFloat64Array):
		out.append("%.2f" % v)
	return "/".join(out)


## {"status": PASS|FAIL|ERROR|NOT_AVAILABLE, "line": "PERF_P8 stream ..."} for the feed_pace tables of each arm
## (one per run).
static func compare_stream(offs: Array[Dictionary], ons: Array[Dictionary]) -> Dictionary:
	for t: Dictionary in offs + ons:
		if t.is_empty():
			return {"status": ERROR, "line": "PERF_P8 stream: a run wrote no CSV (%d off, %d on)" % [offs.size(), ons.size()]}
	if offs.is_empty() or ons.is_empty():
		return {"status": ERROR, "line": "PERF_P8 stream: an arm has no runs"}
	var has_col: bool = true
	for t: Dictionary in offs + ons:
		has_col = has_col and _has(t, "stream")
	var poured: Callable = func(cell: String) -> bool: return cell.strip_edges() != ""
	var pick: Callable = poured if has_col else Callable()
	var g_off: Dictionary = _arm(offs, "stream", pick, "gpu_ms")
	var g_on: Dictionary = _arm(ons, "stream", pick, "gpu_ms")
	var c_off: Dictionary = _arm(offs, "stream", pick, "cpu_ms")
	var c_on: Dictionary = _arm(ons, "stream", pick, "cpu_ms")
	var g: Dictionary = _judge(g_off, g_on, STREAM_GPU_MS)
	var c: Dictionary = _judge(c_off, c_on, STREAM_CPU_MS)
	var line: String = ("PERF_P8 stream %s, %d+%d runs, frames off/on %d/%d; gpu p50 per run off %s on %s: %+.2f ms " +
		"(bar +%.2f, noise %.2f); cpu p50 per run off %s on %s: %+.2f ms (bar +%.2f, noise %.2f)") % [
		"frames with a stream" if has_col else "whole feed (diluted)", offs.size(), ons.size(), int(g_off["frames"]),
		int(g_on["frames"]), _runs(g_off), _runs(g_on), float(g["delta"]), STREAM_GPU_MS, float(g["noise"]),
		_runs(c_off), _runs(c_on), float(c["delta"]), STREAM_CPU_MS, float(c["noise"])]
	if not bool(g_off["measured"]) or not bool(g_on["measured"]):
		return {"status": ERROR, "line": line + ": GPU time not measured (Metal reads 0 in 4.7.2, PERF-01b): run " +
			"with --rendering-driver vulkan"}
	if not has_col:
		return {"status": NOT_AVAILABLE, "line": line + ": the CSV has no stream column yet (FeedFrameTrace, T2 " +
			"wave 2), so the pour frames can't be picked out"}
	if int(g_off["frames"]) < MIN_FRAMES * offs.size() or int(g_on["frames"]) < MIN_FRAMES * ons.size():
		return {"status": ERROR, "line": line + ": under %d frames with a stream in a run" % MIN_FRAMES}
	var status: String = _worst(String(g["status"]), String(c["status"]))
	return {"status": status, "line": line + (": over the bar but within the noise, rerun with more --ab-runs"
		if status == INCONCLUSIVE else "")}


## {"status", "line"} for the held_capture tables of each arm: the held_3x rows only.
static func compare_bubbles(offs: Array[Dictionary], ons: Array[Dictionary]) -> Dictionary:
	for t: Dictionary in offs + ons:
		if t.is_empty():
			return {"status": ERROR, "line": "PERF_P8 close_bubbles: a run wrote no CSV (%d off, %d on)" % [offs.size(),
				ons.size()]}
	if offs.is_empty() or ons.is_empty():
		return {"status": ERROR, "line": "PERF_P8 close_bubbles: an arm has no runs"}
	var at_3x: Callable = func(cell: String) -> bool: return cell == "held_3x"
	var g_off: Dictionary = _arm(offs, "scene", at_3x, "gpu_ms")
	var g_on: Dictionary = _arm(ons, "scene", at_3x, "gpu_ms")
	var draws_off: float = 0.0
	var draws_on: float = 0.0
	for t: Dictionary in offs:
		draws_off = maxf(draws_off, pct(numbers(t, rows_where(t, "scene", at_3x), "draw_calls"), 1.0))
	for t: Dictionary in ons:
		draws_on = maxf(draws_on, pct(numbers(t, rows_where(t, "scene", at_3x), "draw_calls"), 1.0))
	var g: Dictionary = _judge(g_off, g_on, BUBBLES_GPU_MS)
	var line: String = ("PERF_P8 close_bubbles held_3x, %d+%d runs, frames off/on %d/%d; gpu p50 per run off %s on %s: " +
		"%+.2f ms (bar +%.2f, noise %.2f); draw_calls max off/on %d/%d") % [offs.size(), ons.size(),
		int(g_off["frames"]), int(g_on["frames"]), _runs(g_off), _runs(g_on), float(g["delta"]), BUBBLES_GPU_MS,
		float(g["noise"]), int(draws_off), int(draws_on)]
	if int(g_off["frames"]) < MIN_FRAMES * offs.size() or int(g_on["frames"]) < MIN_FRAMES * ons.size():
		return {"status": ERROR, "line": line + ": under %d held_3x frames in a run" % MIN_FRAMES}
	if not bool(g_off["measured"]) or not bool(g_on["measured"]):
		return {"status": ERROR, "line": line + ": GPU time not measured (Metal reads 0 in 4.7.2, PERF-01b): run " +
			"with --rendering-driver vulkan"}
	if draws_on > draws_off:
		return {"status": FAIL, "line": line + ": the close-up adds draw calls (shader only, §18.9)"}
	var status: String = String(g["status"])
	return {"status": status, "line": line + (": over the bar but within the noise, rerun with more --ab-runs"
		if status == INCONCLUSIVE else "")}
