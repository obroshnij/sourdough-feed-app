class_name ShareTrace
extends RefCounted
## Debug only: where the time of one Share open goes (PERF-P8-SHARE, Phase 9). The share sheet starts one as it opens,
## when DeviceProbe has armed it, and ends it when the card is ready or the sheet closes. DeviceProbe then prints it as
## one `[share] open #n` line. ShareCapture (the jar picture) and the share sheet (the card) time their own parts with
## now() and part(); with no trace running (`active` null, always so in a release build) both do nothing. So this file
## ships, and must not name a class from a dev folder.
##
## Two kinds of numbers, so the slow part has a name:
##   frames   each drawn frame's interval, and how much of it was drawing (RenderingServer.frame_pre_draw to
##            frame_post_draw: the renderer, with any render pipeline Metal builds then)
##   parts    the main thread's own steps, by name, with the frame each fell in
##   pipelines  render pipelines built since the open, by Godot's own counters (Performance.PIPELINE_COMPILATIONS_*)
## Mac numbers are estimates (D-004). The Mac keeps the pipelines it built for earlier runs, the phone may not.

## A trace that never gets its card stops here.
const MAX_S: float = 6.0
## Frames at or over this are named on the line, with the parts inside them.
const LONG_MS: float = 33.4
## Frames recorded after the ending.
const TAIL_FRAMES: int = 8
const PIPE_MONITORS: Array[int] = [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
	Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
	Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
const PIPE_NAMES: PackedStringArray = ["canvas", "mesh", "surface", "draw", "specialization"]

## The trace that runs now, or null.
static var active: ShareTrace = null
## Set by DeviceProbe, in debug builds only: the share sheet then starts one per open.
static var armed: bool = false
## The last drawn frame's time, kept by the same owner, so an open's first interval starts there.
static var last_draw_us: int = -1

var label: String = ""
var start_us: int = 0
## One entry per drawn frame: when it ended, its interval, and the drawing inside it.
var frame_end_us := PackedInt64Array()
var frame_ms := PackedFloat64Array()
var frame_draw_ms := PackedFloat64Array()
## The main thread's steps, in order.
var part_names := PackedStringArray()
var part_from_us := PackedInt64Array()
var part_to_us := PackedInt64Array()

## Why it ended (&"ready", &"closed", &"no picture"), and the frames still to record after that.
var ending: String = ""
var tail: int = -1

var _last_us: int = 0
var _pre_us: int = -1
var _pipes_from: PackedInt64Array = PackedInt64Array()


## Starts a trace at `now_us`. `prev_draw_us` is the last frame drawn before the open, so the first interval holds
## the open's own frame.
func _init(p_label: String = "", now_us: int = 0, prev_draw_us: int = -1) -> void:
	label = p_label
	start_us = now_us
	_last_us = prev_draw_us if prev_draw_us >= 0 else now_us
	_pipes_from = pipelines()


## The share sheet starts opening (its first line of work). Does nothing unless armed.
static func begin() -> void:
	if armed and active == null:
		active = ShareTrace.new("", Time.get_ticks_usec(), last_draw_us)


## The open is over: the card is up (&"ready"), or the sheet closed or gave up first. The first call counts. The
## trace then records TAIL_FRAMES more, so the frame that uploads and shows the card is in it.
static func end(why: String) -> void:
	if active != null and active.ending == "":
		active.ending = why
		active.tail = TAIL_FRAMES


## True when the owner may print the line and drop the trace.
func done(now_us: int) -> bool:
	return tail == 0 or now_us - start_us > int(MAX_S * 1e6)


## A step's start for part(), or -1 with no trace running.
static func now() -> int:
	return Time.get_ticks_usec() if active != null else -1


## The step `name` ran on the main thread from `from_us` (now()) until this call.
static func part(name: String, from_us: int) -> void:
	if active == null or from_us < 0:
		return
	active.add_part(name, from_us, Time.get_ticks_usec())


func add_part(name: String, from_us: int, to_us: int) -> void:
	part_names.append(name)
	part_from_us.append(from_us)
	part_to_us.append(to_us)


func pre_draw(now_us: int) -> void:
	_pre_us = now_us


func post_draw(now_us: int) -> void:
	frame_end_us.append(now_us)
	frame_ms.append(float(now_us - _last_us) / 1000.0)
	frame_draw_ms.append(float(now_us - _pre_us) / 1000.0 if _pre_us >= 0 else 0.0)
	_last_us = now_us
	_pre_us = -1
	if tail > 0:
		tail -= 1


static func pipelines() -> PackedInt64Array:
	var out := PackedInt64Array()
	for m: int in PIPE_MONITORS:
		out.append(int(Performance.get_monitor(m as Performance.Monitor)))
	return out


## "canvas 3, draw 1", or "none".
func pipelines_text() -> String:
	var now_n: PackedInt64Array = pipelines()
	var out: PackedStringArray = PackedStringArray()
	for i: int in now_n.size():
		var d: int = now_n[i] - _pipes_from[i]
		if d != 0:
			out.append("%s %d" % [PIPE_NAMES[i], d])
	return "none" if out.is_empty() else ", ".join(out)


## The frame (1 is the open's own) the time falls in; one past the last drawn frame when it isn't drawn yet.
func frame_of(us: int) -> int:
	for i: int in frame_end_us.size():
		if us <= frame_end_us[i]:
			return i + 1
	return frame_end_us.size() + 1


## The step's ms inside frame `i` (from 0).
func part_ms_in(p: int, i: int) -> float:
	var to_us: int = frame_end_us[i]
	var from_us: int = to_us - int(frame_ms[i] * 1000.0)
	return maxf(float(mini(part_to_us[p], to_us) - maxi(part_from_us[p], from_us)) / 1000.0, 0.0)


func line(where: String) -> String:
	var total: float = 0.0
	var longest: float = 0.0
	var long: PackedStringArray = PackedStringArray()
	for i: int in frame_ms.size():
		total += frame_ms[i]
		longest = maxf(longest, frame_ms[i])
		if frame_ms[i] < LONG_MS:
			continue
		var inside: PackedStringArray = PackedStringArray()
		for p: int in part_names.size():
			var ms: float = part_ms_in(p, i)
			if ms >= 0.5:
				inside.append("%s %.1f" % [part_names[p], ms])
		inside.append("drawing %.1f" % frame_draw_ms[i])
		long.append("frame %d %.1f ms (%s)" % [i + 1, frame_ms[i], ", ".join(inside)])
	var steps: PackedStringArray = PackedStringArray()
	for p: int in part_names.size():
		steps.append("%s %.1f" % [part_names[p], float(part_to_us[p] - part_from_us[p]) / 1000.0])
	return "[share] open %s: %s, %d frames in %.0f ms, longest %.1f ms; long: %s; parts ms: %s; pipelines built: %s (%s)" % [
		label, ending if ending != "" else "not done", frame_ms.size(), total, longest, "none" if long.is_empty() else ", ".join(long),
		"none" if steps.is_empty() else ", ".join(steps), pipelines_text(), where]
