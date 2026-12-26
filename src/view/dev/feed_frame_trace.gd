class_name FeedFrameTrace
extends RefCounted
## Debug only: the frames of one feed at the counter, from its first Bus.feed_draft_changed (T3 sends it in the
## Feed tap's frame) to the end of the props' exit (PERF-6D, QA-P6-35). DeviceProbe keeps one per feed on the device and prints its `[feed]` line; the
## feed_pace dev scene uses the same class on the Mac and also writes every frame to a CSV. Numbers from the Mac
## are estimates (D-004); only the iPhone's are device numbers.
##
## Each frame records the interval between drawn frames, the process delta, the frame cap (Engine.max_fps), a
## phase label, what moved (the camera's move or reframe, the props' entry, the props' own motion) and how far
## each prop moved since the last frame (HandFeedView.tracked_points(): each bag's pour lip, the jug's spout, the
## spoon's bowl). The commit's frame (the first after mark_commit()) is kept apart. The `[feed]` line reads:
##   p50/p95/p99/max     frame intervals over the whole window, without the commit's frame
##   commit              the commit's frame on its own, in ms
##   entry max           the worst frame in the first ENTRY_S (the props' first draw, PERF-6D allows one hitch)
##   after entry         frames over 17.5 ms (a missed 60 fps frame), 33.4 ms and 50 ms (PERF-6D's bars)
##   at cap              seconds spent at each Engine.max_fps value, and how often it changed
##   refreshes           each interval in display refreshes (DisplayServer.screen_get_refresh_rate()), by cap:
##                       an even cadence puts every frame in one bucket, mixed buckets are judder
##   prop step           the largest per-frame move of any prop, and which one, in mm (25 mm is ux §25.11's bound)
##   render              the viewport's measured render CPU ms per frame (RenderingServer's render time, on
##                       while the trace runs), p50, p95 and max. GPU ms only where the driver has timestamp
##                       queries: Godot 4.7.2's Metal driver has none (timestamp_query_pool_get_results zeroes
##                       the results), so on the Mac and the iPhone the line says "GPU n/a"
##   (look)              the starter's crumb and liquid when the trace ends (DeviceProbe only, QA-P6-55)
## Phase 7 fields, appended after all of those so older parsers read the rest unchanged:
##   tap                 the Feed tap's own frame (QA-P6-58): from the frame drawn before the tap to the tap's
##                       frame, in ms, kept out of the stats like the commit's; "tap n/a" when the caller gave no
##                       previous frame (start_after)
##   begin cut, end cut  the CPU cost of the cut at the Feed tap (staging the counter away from it) and at the
##                       ending (QA-P6-57), from WorldView's CutCost: "begin cut 0.42 ms on gpu (copy 0.12, read
##                       0.00, convert 0.00, upload 0.00, set 0.30)", or "begin cut none" when no cut ran
## Phase 9 field, after those (QA-P8-16, PERF-P8-DRAWS), left off when no draw calls were given (headless):
##   most draw calls     the largest 3D (shadows included) and UI draw calls of any frame, the commit's included

## The props' entry: the counter view's 700 ms (HandFeedView.ENTRY_S), the frames PERF-6D lets hitch once.
const ENTRY_S: float = 0.7
## A frame over this missed 60 fps (16.7 ms plus timer slack).
const MISS_60_MS: float = 17.5
## PERF-6D's bars (test-plan §7): p95 33.4 ms or less, no frame over 50 ms after the entry.
const BAR_P95_MS: float = 33.4
const BAR_MAX_MS: float = 50.0
## Phase 8 (architecture §18.9): `stream` is the pour flowing that frame (HandFeedView.stream_name(): water, flour,
## starter or hooch, empty when none), appended last. It names the pour even while QualityTier's dbg_streams_off
## hides it, so both arms of QA's A/B count the same frames.
const CSV_HEADER: String = "t_ms,interval_ms,delta_ms,cap,step,props_in,cam_move,reframe,hf_anim,busy,prop,prop_mm,jar_y_mm,cpu_ms,gpu_ms,stream"

var label: String = ""
var refresh_hz: float = 60.0
## One row per drawn frame (PackedFloat64Array columns keep it cheap on the device).
var t_ms := PackedFloat64Array()
var interval_ms := PackedFloat64Array()
var delta_ms := PackedFloat64Array()
var caps := PackedInt32Array()
var steps: Array[StringName] = []
## The largest per-frame move of any prop each frame (mm), and each prop's own largest.
var prop_mm := PackedFloat64Array()
var prop_max_mm: Dictionary[StringName, float] = {}
## OD-67: the largest step of any prop divided by the display refreshes its frame took, and that prop. At 120 a
## frame that slips one refresh carries two refreshes' motion: this reads it as a speed, against the 60 fps bar
## per refresh at any cap (12.5 mm on a 120 Hz screen).
var prop_refresh_max_mm: float = 0.0
var prop_refresh_max_id: StringName = &""
## The feed ran away from the counter, staged there (World.staged_place()): its ending is a cut, the props go at
## once. The caller sets it; the line says "staged yes" or "staged no".
var staged: bool = false
## The commit's frame interval (ms), -1 until one is recorded.
var commit_ms: float = -1.0
## The starter's look when the trace ends, look_text()'s "crumb 1.00 liquid 0.00" (QA-P6-55). Empty leaves it
## off the line.
var look: String = ""
## QA-P6-58: the Feed tap's own frame interval (ms), -1 until recorded. The first record() measures it from the
## previous drawn frame given to start_after().
var tap_ms: float = -1.0
## QA-P6-57: the cuts' CPU cost at the Feed tap and at the ending (WorldView.feed_cut_begin and feed_cut_end), or
## null when the caller has none.
var cut_begin: CutCost = null
var cut_end: CutCost = null
var cpu_ms_list := PackedFloat64Array()
var gpu_ms_list := PackedFloat64Array()
## The CSV rows, only when `keep_rows` (the Mac tool): flags and render times the summary doesn't need.
var keep_rows: bool = false
var rows: PackedStringArray = PackedStringArray()
## Bus.jar_region_changed between the feed's start and its ending (PERF-6D: 0). The main region coming back
## after the ending belongs to the way home, not to the feed (QA-P6-52), so region_changed() stops counting there.
var region_changes: int = 0
## The most draw calls in one frame: 3D (shadows included) and UI (QA-P8-16).
var draws_max: Vector2i = Vector2i.ZERO

var _start_us: int = -1
var _last_us: int = -1
var _before_us: int = -1
var _last_pos: Dictionary[StringName, Vector3] = {}
var _commit_next: bool = false
var _ended: bool = false


func _init(p_label: String = "", p_refresh_hz: float = 60.0) -> void:
	label = p_label
	refresh_hz = p_refresh_hz if p_refresh_hz > 1.0 else 60.0


func started() -> bool:
	return _start_us >= 0


## QA-P6-58: the time of the frame drawn before the Feed tap's (DeviceProbe's and feed_pace's last post-draw), so
## the first record(), the tap's frame, measures its interval as tap_ms. Call it before that first record().
func start_after(prev_us: int) -> void:
	if _start_us < 0:
		_before_us = prev_us


func frames() -> int:
	return interval_ms.size()


## The commit happened this frame (Bus.hand_feed_ended applied): the next drawn frame is its own.
func mark_commit() -> void:
	_commit_next = true


## A commit is marked and its frame not drawn yet. A caller that ends the trace waits for it (QA-P6-53).
func commit_pending() -> bool:
	return _commit_next


## The feed ended (Bus.hand_feed_ended, any ending). Frames go on to the end of the props' exit; region changes
## stop counting.
func mark_ending() -> void:
	_ended = true


func ended() -> bool:
	return _ended


## A Bus.jar_region_changed: counted only until the ending.
func region_changed() -> void:
	if not _ended:
		region_changes += 1


## One drawn frame at `now_us`. `pos` holds the props' global positions by name (missing ones skip). `flags`
## and the render times go into the CSV row only. `draws` is the frame's draw calls (3D, UI), from draw_calls().
func record(now_us: int, delta_s: float, cap: int, step: StringName, pos: Dictionary[StringName, Vector3],
		flags: Dictionary = {}, cpu_ms: float = 0.0, gpu_ms: float = 0.0, draws: Vector2i = Vector2i.ZERO) -> void:
	draws_max = draws_max.max(draws)
	if _start_us < 0:
		_start_us = now_us
		_last_us = now_us
		_last_pos = pos.duplicate()
		if _before_us >= 0 and now_us > _before_us:
			tap_ms = float(now_us - _before_us) / 1000.0
		return
	var t: float = float(now_us - _start_us) / 1000.0
	var iv: float = float(now_us - _last_us) / 1000.0
	_last_us = now_us
	var worst: float = 0.0
	var worst_id: StringName = &""
	for n: StringName in pos:
		if not _last_pos.has(n):
			continue
		var d: float = (pos[n] - _last_pos[n]).length() * 1000.0
		prop_max_mm[n] = maxf(float(prop_max_mm.get(n, 0.0)), d)
		if d > worst:
			worst = d
			worst_id = n
	_last_pos = pos.duplicate()
	var per_refresh: float = worst / float(refreshes(iv, refresh_hz))
	if per_refresh > prop_refresh_max_mm:
		prop_refresh_max_mm = per_refresh
		prop_refresh_max_id = worst_id
	if _commit_next:
		_commit_next = false
		commit_ms = iv
		return
	t_ms.append(t)
	interval_ms.append(iv)
	delta_ms.append(delta_s * 1000.0)
	caps.append(cap)
	steps.append(step)
	prop_mm.append(worst)
	cpu_ms_list.append(cpu_ms)
	gpu_ms_list.append(gpu_ms)
	if keep_rows:
		rows.append("%.2f,%.3f,%.3f,%d,%s,%.3f,%d,%d,%d,%d,%s,%.2f,%.2f,%.3f,%.3f,%s" % [t, iv, delta_s * 1000.0,
			cap, String(step), float(flags.get("props_in", 0.0)), int(flags.get("cam_move", false)),
			int(flags.get("reframe", false)), int(flags.get("hf_anim", false)), int(flags.get("busy", false)),
			String(worst_id), worst, float(flags.get("jar_y_mm", 0.0)), cpu_ms, gpu_ms, String(flags.get("stream", ""))])


## The prop that moved farthest in one frame, and how far (mm): [id, mm], [&"", 0] when none moved.
func prop_step_max() -> Array:
	var best: StringName = &""
	var mm: float = 0.0
	for n: StringName in prop_max_mm:
		if prop_max_mm[n] > mm:
			mm = prop_max_mm[n]
			best = n
	return [best, mm]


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
	for iv: float in intervals:
		var k: int = refreshes(iv, hz)
		out[k] = int(out.get(k, 0)) + 1
	return out


## The display refreshes an interval of `iv_ms` took on an `hz` screen, at least 1.
static func refreshes(iv_ms: float, hz: float) -> int:
	return maxi(roundi(iv_ms * maxf(hz, 1.0) / 1000.0), 1)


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


## "cap 120 24.3 s (refreshes 1x2888 2x16)", one per cap seen, lowest first.
func caps_text() -> String:
	var out: PackedStringArray = PackedStringArray()
	var secs: Dictionary[int, float] = cap_seconds()
	var keys: Array[int] = secs.keys()
	keys.sort()
	for c: int in keys:
		out.append("cap %d %.1f s (refreshes %s)" % [c, secs[c], buckets_text(intervals_at_cap(c), refresh_hz)])
	return ", ".join(out)


## The refresh buckets as "1x2888 2x16", fewest refreshes first.
static func buckets_text(intervals: PackedFloat64Array, hz: float) -> String:
	var b: Dictionary[int, int] = refresh_buckets(intervals, hz)
	var keys: Array[int] = b.keys()
	keys.sort()
	var out: PackedStringArray = PackedStringArray()
	for k: int in keys:
		out.append("%dx%d" % [k, b[k]])
	return " ".join(out)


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
		"entry_max": percentile(entry, 1.0), "over_17": over.x, "over_33": over.y, "over_50": over.z,
		"prop_max_mm": float(prop_step_max()[1]), "prop_max_id": prop_step_max()[0], "commit_ms": commit_ms,
		"tap_ms": tap_ms,
		"prop_refresh_max_mm": prop_refresh_max_mm, "prop_refresh_max_id": prop_refresh_max_id, "staged": staged,
		"gpu_p50": percentile(gpu_ms_list, 0.50), "gpu_p95": percentile(gpu_ms_list, 0.95),
		"gpu_max": percentile(gpu_ms_list, 1.0), "cpu_p50": percentile(cpu_ms_list, 0.50),
		"cpu_p95": percentile(cpu_ms_list, 0.95), "cpu_max": percentile(cpu_ms_list, 1.0),
	}


func line() -> String:
	var s: Dictionary = summary()
	var commit_text: String = "commit %.1f ms" % commit_ms if commit_ms >= 0.0 else "commit n/a"
	return ("[feed] %s: %d frames in %.1f s, p50 %.1f p95 %.1f p99 %.1f max %.1f ms, %s, staged %s, entry max %.1f"
		+ " ms, after entry over 17.5 ms %d, over 33.4 ms %d, over 50 ms %d; %s; cap changes %d; %.0f Hz screen; prop"
		+ " step max %.1f mm (%s); prop step per refresh max %.1f mm (%s); jar region changes %d; render CPU p50 %.2f"
		+ " p95 %.2f max %.2f ms, %s") % [label,
		int(s["frames"]), float(s["total_s"]), float(s["p50"]), float(s["p95"]), float(s["p99"]), float(s["max"]),
		commit_text, "yes" if staged else "no", float(s["entry_max"]), int(s["over_17"]), int(s["over_33"]),
		int(s["over_50"]), caps_text(), cap_changes(), refresh_hz, float(s["prop_max_mm"]),
		String(s["prop_max_id"]) if s["prop_max_id"] != &"" else "none", prop_refresh_max_mm,
		String(prop_refresh_max_id) if prop_refresh_max_id != &"" else "none", region_changes,
		float(s["cpu_p50"]), float(s["cpu_p95"]), float(s["cpu_max"]), gpu_text(s)] \
		+ (", " + look if not look.is_empty() else "") + ", " + phase7_text() \
		+ (", " + draws_text() if draws_max != Vector2i.ZERO else "")


## The Phase 7 fields, last on the line: "tap 9.1 ms, begin cut ..., end cut ..." (QA-P6-58, QA-P6-57). "tap"
## shows once on the line, so ", tap " finds it.
func phase7_text() -> String:
	return "%s, %s, %s" % ["tap %.1f ms" % tap_ms if tap_ms >= 0.0 else "tap n/a",
		CutCost.text_of(cut_begin, "begin"), CutCost.text_of(cut_end, "end")]


## "most draw calls 3D 27, UI 14", or "draw calls n/a" with no renderer.
func draws_text() -> String:
	return "draw calls n/a" if draws_max == Vector2i.ZERO else "most draw calls 3D %d, UI %d" % [draws_max.x, draws_max.y]


## The last drawn frame's draw calls for record(): 3D (visible and shadow) and UI.
static func draw_calls(vp: Viewport) -> Vector2i:
	return Vector2i(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		+ vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))


## "GPU p50 .. ms" when the driver gave any GPU time, else "GPU n/a" (Metal: no timestamp queries).
## The jar's dry crumb and wet end as shown (VisualParams, art §24.7.2), for DeviceProbe's lines (QA-P6-55):
## PERF-6D point 7 needs a feed that ends with crumb over 0.35, where the lumps' hashing is on.
static func look_text(v: VisualParams) -> String:
	return "crumb %.2f liquid %.2f" % [v.crumb, v.liquid]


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


## The props' points for record(), by node name: each bag's pour lip, the jug's spout and the spoon's bowl
## (HandFeedView.tracked_points(), the points ux §25.11's 25 mm bound is measured at), in global space.
static func prop_positions(hf: HandFeedView) -> Dictionary[StringName, Vector3]:
	var out: Dictionary[StringName, Vector3] = {}
	if hf == null or hf.props == null or not hf.showing():
		return out
	var pts: Dictionary[StringName, Vector3] = hf.tracked_points()
	for n: StringName in pts:
		out[n] = hf.props.global_transform * pts[n]
	return out
