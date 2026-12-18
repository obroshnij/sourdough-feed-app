class_name FeedFrameTrace
extends RefCounted
## Debug only: the frames of one hand feed, from the props coming in to the end of their exit (PERF-6C, the
## 6D smoothness check). DeviceProbe keeps one per feed on the device and prints its `[feed]` line; the
## feed_pace dev scene uses the same class on the Mac and also writes every frame to a CSV. Numbers from the Mac
## are estimates (D-004); only the iPhone's are device numbers.
##
## Each frame records the interval between drawn frames, the process delta, the frame cap (Engine.max_fps), the
## step, what moved (the camera's move or reframe, the props' entry, the props' own motion) and how far the
## spoon, scoop and jug moved since the last frame. The `[feed]` line reads:
##   p50/p95/p99/max     frame intervals over the whole window
##   entry max           the worst frame in the first ENTRY_S (the props' first draw, PERF-6C allows one hitch)
##   after entry         frames over 17.5 ms (a missed 60 fps frame), 34 ms and 50 ms (PERF-6C's bars)
##   at cap              seconds spent at each Engine.max_fps value, and how often it changed
##   refreshes           each interval in display refreshes (DisplayServer.screen_get_refresh_rate()), by cap:
##                       an even cadence puts every frame in one bucket, mixed buckets are judder
##   prop step           the largest per-frame move of the spoon, scoop and jug, in mm
##   render              the viewport's measured render CPU ms per frame (RenderingServer's render time, on
##                       while the trace runs), p50, p95 and max. GPU ms only where the driver has timestamp
##                       queries: Godot 4.7.2's Metal driver has none (timestamp_query_pool_get_results zeroes
##                       the results), so on the Mac and the iPhone the line says "GPU n/a"

## The props' entry: ENTRY_S of HandFeedView, the frames PERF-6C lets hitch once.
const ENTRY_S: float = 0.6
## A frame over this missed 60 fps (16.7 ms plus timer slack).
const MISS_60_MS: float = 17.5
## PERF-6C's bars (test-plan §7): p95 34 ms or less, no frame over 50 ms after the entry.
const BAR_P95_MS: float = 34.0
const BAR_MAX_MS: float = 50.0
const CSV_HEADER: String = "t_ms,interval_ms,delta_ms,cap,step,props_in,cam_move,reframe,hf_anim,busy,spoon_mm,scoop_mm,jug_mm,jar_y_mm,cpu_ms,gpu_ms"

var label: String = ""
var refresh_hz: float = 60.0
## One row per drawn frame (PackedFloat64Array columns keep it cheap on the device).
var t_ms := PackedFloat64Array()
var interval_ms := PackedFloat64Array()
var delta_ms := PackedFloat64Array()
var caps := PackedInt32Array()
var steps: Array[StringName] = []
var spoon_mm := PackedFloat64Array()
var scoop_mm := PackedFloat64Array()
var jug_mm := PackedFloat64Array()
var cpu_ms_list := PackedFloat64Array()
var gpu_ms_list := PackedFloat64Array()
## The CSV rows, only when `keep_rows` (the Mac tool): flags and render times the summary doesn't need.
var keep_rows: bool = false
var rows: PackedStringArray = PackedStringArray()
var region_changes: int = 0

var _start_us: int = -1
var _last_us: int = -1
var _last_pos: Dictionary[StringName, Vector3] = {}


func _init(p_label: String = "", p_refresh_hz: float = 60.0) -> void:
	label = p_label
	refresh_hz = p_refresh_hz if p_refresh_hz > 1.0 else 60.0


func started() -> bool:
	return _start_us >= 0


func frames() -> int:
	return interval_ms.size()


## One drawn frame at `now_us`. `pos` holds the props' global positions by name (missing ones skip). `flags`
## and the render times go into the CSV row only.
func record(now_us: int, delta_s: float, cap: int, step: StringName, pos: Dictionary[StringName, Vector3],
		flags: Dictionary = {}, cpu_ms: float = 0.0, gpu_ms: float = 0.0) -> void:
	if _start_us < 0:
		_start_us = now_us
		_last_us = now_us
		_last_pos = pos.duplicate()
		return
	var t: float = float(now_us - _start_us) / 1000.0
	var iv: float = float(now_us - _last_us) / 1000.0
	_last_us = now_us
	t_ms.append(t)
	interval_ms.append(iv)
	delta_ms.append(delta_s * 1000.0)
	caps.append(cap)
	steps.append(step)
	var moved: Dictionary[StringName, float] = {}
	for n: StringName in [HandFeedProps.SPOON, HandFeedProps.SCOOP, HandFeedProps.JUG]:
		var d: float = 0.0
		if pos.has(n) and _last_pos.has(n):
			d = (pos[n] - _last_pos[n]).length() * 1000.0
		moved[n] = d
	spoon_mm.append(moved[HandFeedProps.SPOON])
	scoop_mm.append(moved[HandFeedProps.SCOOP])
	jug_mm.append(moved[HandFeedProps.JUG])
	cpu_ms_list.append(cpu_ms)
	gpu_ms_list.append(gpu_ms)
	_last_pos = pos.duplicate()
	if keep_rows:
		rows.append("%.2f,%.3f,%.3f,%d,%s,%.3f,%d,%d,%d,%d,%.2f,%.2f,%.2f,%.2f,%.3f,%.3f" % [t, iv, delta_s * 1000.0,
			cap, String(step), float(flags.get("props_in", 0.0)), int(flags.get("cam_move", false)),
			int(flags.get("reframe", false)), int(flags.get("hf_anim", false)), int(flags.get("busy", false)),
			moved[HandFeedProps.SPOON], moved[HandFeedProps.SCOOP], moved[HandFeedProps.JUG],
			float(flags.get("jar_y_mm", 0.0)), cpu_ms, gpu_ms])


## Nearest-rank percentile of `values` (0 when empty).
static func percentile(values: PackedFloat64Array, p: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat64Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(p * float(sorted.size())) - 1, 0, sorted.size() - 1)]


## Each interval in whole display refreshes (at least 1), counted: {refreshes: count}.
static func refresh_buckets(intervals: PackedFloat64Array, hz: float) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	var period: float = 1000.0 / maxf(hz, 1.0)
	for iv: float in intervals:
		var k: int = maxi(roundi(iv / period), 1)
		out[k] = int(out.get(k, 0)) + 1
	return out


## The intervals recorded while the cap was `cap`.
func intervals_at_cap(cap: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i: int in caps.size():
		if caps[i] == cap:
			out.append(interval_ms[i])
	return out


## Seconds at each cap: {cap: s}, and how often the cap changed.
func cap_seconds() -> Dictionary[int, float]:
	var out: Dictionary[int, float] = {}
	for i: int in caps.size():
		out[caps[i]] = float(out.get(caps[i], 0.0)) + interval_ms[i] / 1000.0
	return out


func cap_changes() -> int:
	var n: int = 0
	for i: int in range(1, caps.size()):
		if caps[i] != caps[i - 1]:
			n += 1
	return n


## The summary numbers (tests read them; line() prints them).
func summary() -> Dictionary:
	var entry := PackedFloat64Array()
	var after := PackedFloat64Array()
	for i: int in interval_ms.size():
		if t_ms[i] <= ENTRY_S * 1000.0:
			entry.append(interval_ms[i])
		else:
			after.append(interval_ms[i])
	var over: Vector3i = Vector3i.ZERO
	for iv: float in after:
		over.x += 1 if iv > MISS_60_MS else 0
		over.y += 1 if iv > BAR_P95_MS else 0
		over.z += 1 if iv > BAR_MAX_MS else 0
	var total: float = 0.0
	for iv: float in interval_ms:
		total += iv
	return {
		"frames": interval_ms.size(), "total_s": total / 1000.0,
		"p50": percentile(interval_ms, 0.50), "p95": percentile(interval_ms, 0.95),
		"p99": percentile(interval_ms, 0.99), "max": percentile(interval_ms, 1.0),
		"entry_max": percentile(entry, 1.0), "over_17": over.x, "over_34": over.y, "over_50": over.z,
		"spoon_max_mm": percentile(spoon_mm, 1.0), "scoop_max_mm": percentile(scoop_mm, 1.0),
		"jug_max_mm": percentile(jug_mm, 1.0),
		"gpu_p50": percentile(gpu_ms_list, 0.50), "gpu_p95": percentile(gpu_ms_list, 0.95),
		"gpu_max": percentile(gpu_ms_list, 1.0), "cpu_p50": percentile(cpu_ms_list, 0.50),
		"cpu_p95": percentile(cpu_ms_list, 0.95), "cpu_max": percentile(cpu_ms_list, 1.0),
	}


func line() -> String:
	var s: Dictionary = summary()
	var caps_text: PackedStringArray = PackedStringArray()
	var secs: Dictionary[int, float] = cap_seconds()
	var keys: Array[int] = secs.keys()
	keys.sort()
	for c: int in keys:
		var b: Dictionary[int, int] = refresh_buckets(intervals_at_cap(c), refresh_hz)
		var bk: Array[int] = b.keys()
		bk.sort()
		var parts: PackedStringArray = PackedStringArray()
		for k: int in bk:
			parts.append("%dx%d" % [k, b[k]])
		caps_text.append("cap %d %.1f s (refreshes %s)" % [c, secs[c], " ".join(parts)])
	return ("[feed] %s: %d frames in %.1f s, p50 %.1f p95 %.1f p99 %.1f max %.1f ms, entry max %.1f ms, after entry"
		+ " over 17.5 ms %d, over 34 ms %d, over 50 ms %d; %s; cap changes %d; %.0f Hz screen; prop step max spoon"
		+ " %.1f scoop %.1f jug %.1f mm; jar region changes %d; render CPU p50 %.2f p95 %.2f max %.2f ms, %s") % [label, int(s["frames"]), float(s["total_s"]),
		float(s["p50"]), float(s["p95"]), float(s["p99"]), float(s["max"]), float(s["entry_max"]), int(s["over_17"]),
		int(s["over_34"]), int(s["over_50"]), ", ".join(caps_text), cap_changes(), refresh_hz,
		float(s["spoon_max_mm"]), float(s["scoop_max_mm"]), float(s["jug_max_mm"]), region_changes,
		float(s["cpu_p50"]), float(s["cpu_p95"]), float(s["cpu_max"]), gpu_text(s)]


## "GPU p50 .. ms" when the driver gave any GPU time, else "GPU n/a" (Metal: no timestamp queries).
static func gpu_text(s: Dictionary) -> String:
	if float(s["gpu_max"]) <= 0.0:
		return "GPU n/a"
	return "GPU p50 %.2f p95 %.2f max %.2f ms" % [float(s["gpu_p50"]), float(s["gpu_p95"]), float(s["gpu_max"])]


func write_csv(path: String) -> Error:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_line(CSV_HEADER)
	for r: String in rows:
		f.store_line(r)
	f.close()
	return OK


## The viewport's measured render times for record(), in ms: Vector2(cpu, gpu). Measuring is on while a trace
## runs (set_measuring).
static func render_ms(vp: Viewport) -> Vector2:
	var rid: RID = vp.get_viewport_rid()
	return Vector2(RenderingServer.viewport_get_measured_render_time_cpu(rid),
		RenderingServer.viewport_get_measured_render_time_gpu(rid))


static func set_measuring(vp: Viewport, on: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), on)


## The props' global positions for record(): the spoon, scoop and jug of a showing hand feed.
static func prop_positions(hf: HandFeedView) -> Dictionary[StringName, Vector3]:
	var out: Dictionary[StringName, Vector3] = {}
	if hf == null or hf.props == null or not hf.showing():
		return out
	for n: StringName in [HandFeedProps.SPOON, HandFeedProps.SCOOP, HandFeedProps.JUG]:
		var node: Node3D = HandFeedProps.find(hf.props, n)
		if node != null:
			out[n] = node.global_position
	return out
