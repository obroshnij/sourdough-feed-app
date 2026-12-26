class_name HoldFrameTrace
extends RefCounted
## Debug only: the frames of one held jar, from the lift to the frame that lands it (QA-P8-16, PERF-P8-BUBBLES).
## DeviceProbe keeps one per hold and prints its `[hold]` line when the jar is put back:
##   p50/p95/p99/max, over   frame intervals over the whole hold, the lift and the set-down included, and how many
##                           were over 17.5 ms and over 25 ms (PERF-P8-BUBBLES' bar)
##   at cap, refreshes       as in the `[feed]` line, from the same FeedFrameTrace functions
##   closest                 the frames within CLOSE_SHARE of the closest zoom reached, on their own, so the 3x part
##                           with its close-up bubbles can be judged apart; "not zoomed" under ZOOM_MIN
##   turned                  how far the jar turned in all, and where it faced at the end
##   most draw calls         the largest 3D (shadows included) and UI counts of any frame
## The interval of the hold's first frame isn't counted: that frame only starts the clock.

const BAR_MAX_MS: float = 25.0
const CLOSE_SHARE: float = 0.95
const ZOOM_MIN: float = 1.05

var label: String = ""
## The intervals, the caps and the refresh counts.
var frames := FeedFrameTrace.new()
## Each counted frame's zoom.
var zooms := PackedFloat64Array()
var turned_deg: float = 0.0
var turn_deg: float = 0.0


func _init(p_label: String = "", p_refresh_hz: float = 60.0) -> void:
	label = p_label
	frames = FeedFrameTrace.new(p_label, p_refresh_hz)


## One drawn frame: the cap, the camera's zoom, the jar's turn and the frame's draw calls (3D, UI).
func record(now_us: int, delta_s: float, cap: int, zoom: float, p_turn_deg: float,
		draws: Vector2i = Vector2i.ZERO) -> void:
	var counted: bool = frames.started()
	var nowhere: Dictionary[StringName, Vector3] = {}
	frames.record(now_us, delta_s, cap, &"held", nowhere, {}, 0.0, 0.0, draws)
	if counted:
		zooms.append(zoom)
		turned_deg += absf(p_turn_deg - turn_deg)
	turn_deg = p_turn_deg


## The intervals within CLOSE_SHARE of the closest zoom, or none when the hold never zoomed in.
func close_intervals() -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var top: float = zoom_max()
	if top < ZOOM_MIN:
		return out
	for i: int in zooms.size():
		if zooms[i] >= top * CLOSE_SHARE:
			out.append(frames.interval_ms[i])
	return out


func zoom_max() -> float:
	var top: float = 1.0
	for z: float in zooms:
		top = maxf(top, z)
	return top


static func count_over(intervals: PackedFloat64Array, bar_ms: float) -> int:
	var n: int = 0
	for iv: float in intervals:
		n += 1 if iv > bar_ms else 0
	return n


func close_text() -> String:
	var iv: PackedFloat64Array = close_intervals()
	if iv.is_empty():
		return "not zoomed"
	var total: float = 0.0
	for ms: float in iv:
		total += ms
	return "closest %.2fx to %.2fx %.1f s, max %.1f ms, over 25 ms %d (refreshes %s)" % [zoom_max() * CLOSE_SHARE,
		zoom_max(), total / 1000.0, FeedFrameTrace.percentile(iv, 1.0), count_over(iv, BAR_MAX_MS),
		FeedFrameTrace.buckets_text(iv, frames.refresh_hz)]


func line() -> String:
	var s: Dictionary = frames.summary()
	return ("[hold] %s: %d frames in %.1f s, p50 %.1f p95 %.1f p99 %.1f max %.1f ms, over 17.5 ms %d, over 25 ms %d; %s;"
		+ " cap changes %d; %.0f Hz screen; %s; turned %.0f deg, facing %.0f deg at the end; %s") % [label, int(s["frames"]),
		float(s["total_s"]), float(s["p50"]), float(s["p95"]), float(s["p99"]), float(s["max"]),
		count_over(frames.interval_ms, FeedFrameTrace.MISS_60_MS), count_over(frames.interval_ms, BAR_MAX_MS),
		frames.caps_text(), frames.cap_changes(), frames.refresh_hz, close_text(), turned_deg,
		wrapf(turn_deg, -180.0, 180.0), frames.draws_text()]
