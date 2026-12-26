extends Node
## Dev only, never in the game (main.tscn never instances it): a feed at the counter played the way a person
## plays it, with a pause before each move, to see what the frame cap and the motion do between touches (PERF-6D-mac,
## QA-P6-35). It runs the real main scene as a child and records every drawn frame with FeedFrameTrace, from the
## first Bus.feed_draft_changed (the Feed tap's frame) to the end of the props' exit. Mac numbers are estimates
## (D-004).
##
## Windowed (the headless renderer draws nothing), with T1's QA save folder so the real save never changes.
## T3's driver opens the counter and stops at a point; this scene takes over from there:
##   Godot --path . res://src/view/dev/feed_pace.tscn -- --qa-hand-feed=open [--pace=4] [--mode=hand|assist]
##     [--csv=<file name in user://>] [--keep-open] [--ignore-focus-loss] [--max-fps=<n>] [--cut=readback]
## --pace     seconds of no input before each move (over GameSession.IDLE_AFTER_S lets a cap drop), default 4
## --mode     hand: real touches through Input on the props (the real routing): pour out by tipping the jar,
##            hold the white bread bag, hold the jug, circle with the spoon, slide the band, then carry the lid
##            back (the close stir runs if anything is loose). The lid's twist off uses its button (lid_requested).
##            assist: T3's "Do it for me" (HandFeedFlow.do_it()), from the point where the driver stopped.
## --csv      every frame (FeedFrameTrace.CSV_HEADER), default feed_pace_<mode>_<pace>.csv
## --shots=<dir>  Phase 8 look checks, not for timing: a PNG of each pour SHOT_AFTER_S after it starts
##            (<dir>/<n>_<stream>.png, art §25.1), and of its tail just after the release (<n>_<stream>_tail.png).
## --pipelines  every frame that compiled a render pipeline (Performance.PIPELINE_COMPILATIONS_*): what kind, the
##            frame's interval, the feed step and the stream, to find first-use compiles (a first pour, a label's word).
##            Prints `FEED_PACE pipelines ...` lines only; the CSV and the [feed] line are unchanged.
## --cut=readback  QA-P6-57: the cuts take their frame by a readback, as before Phase 7, to time it against the GPU
##            copy (WorldView.cut_by_readback). A feed away from the counter (a fixture whose location isn't the
##            counter) cuts at the tap and at the end; at the counter only an ending other than applied cuts.
## Prints FEED_PACE lines for each move, the [feed] line, and `FEED_PACE done <csv path>`, then quits unless
## --keep-open. A run that lost the window's focus is marked NOT VALID, unless Session ignores focus loss
## (T1's --ignore-focus-loss, debug and desktop only).

const MAIN: String = "res://src/main/main.tscn"
const MOVE_WAIT_S: float = 20.0
## One stir circle and its radius on screen, in viewport units.
const STIR_CIRCLE_S: float = 0.75
const STIR_R: float = 40.0
## The jar's tip: how far the finger drags toward the bowl (viewport units, past 12 degrees at 0.3 per pt).
const TIP_DRAG: float = 90.0
## Pour out down to this, then flour and water up by these (grams). The jar holds 200 g at most.
const KEEP_G: float = 50.0
const FLOUR_G: float = 50.0
const WATER_G: float = 50.0
## After the feed ends: wait for the exit, then this much more.
const TAIL_S: float = 1.0
## --shots: a pour's picture this long after it starts (it has landed), its tail this long after it stops.
const SHOT_AFTER_S: float = 0.6
const SHOT_TAIL_S: float = 0.08
## --pipelines: the monitors read each frame, and their names on the log line. DRAW compiles stall the frame they
## happen in; the others compile ahead of the draw (on a mesh or surface, or a specialization in the background).
const PIPE_MONITORS: Array[int] = [Performance.PIPELINE_COMPILATIONS_DRAW,
	Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_CANVAS]
const PIPE_NAMES: PackedStringArray = ["draw", "specialization", "surface", "mesh", "canvas"]

var pace_s: float = 4.0
var mode: String = "hand"
var csv_name: String = ""
var keep_open: bool = false
var shots_dir: String = ""
var _shot_stream: String = ""
var _shot_t: float = 0.0
var _shot_n: int = 0
var _shot_done: bool = false
var _tail_t: float = -1.0
var log_pipelines: bool = false
var _pipe_last: PackedInt64Array = PackedInt64Array()

var world: WorldView
var ui: UiRoot
var trace: FeedFrameTrace = null
var draft: JarDraft = null
var _delta_s: float = 0.0
var _ended: bool = false
var _ending: StringName = &""
var _touch_down: bool = false
var _touch_pos: Vector2 = Vector2.ZERO
## The last drawn frame's time, for the Feed tap's own frame (QA-P6-58).
var _last_draw_us: int = -1
## The window lost focus during the run: Session backgrounds, the flow pauses and the run is not valid.
var _focus_lost: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pace="):
			pace_s = arg.trim_prefix("--pace=").to_float()
		elif arg.begins_with("--mode="):
			mode = arg.trim_prefix("--mode=")
		elif arg.begins_with("--csv="):
			csv_name = arg.trim_prefix("--csv=")
		elif arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots_dir)
		elif arg == "--keep-open":
			keep_open = true
		elif arg == "--pipelines":
			log_pipelines = true
		elif arg == "--cut=readback":
			WorldView.cut_by_readback = true
	if csv_name == "":
		csv_name = "feed_pace_%s_%s.csv" % [mode, String.num(pace_s, 1)]
	# Session backgrounds on a focus loss (the flow pauses), so ask for the front first.
	DisplayServer.window_move_to_foreground()
	var main: Node = (load(MAIN) as PackedScene).instantiate()
	add_child(main)
	world = main.get_node(^"World") as WorldView
	ui = main.get_node(^"UI/Root") as UiRoot
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	var bus: Node = get_node_or_null(^"/root/Bus")
	bus.connect(&"feed_draft_changed", _on_draft)
	bus.connect(&"hand_feed_ended", func(e: StringName) -> void:
		_ending = e
		if trace != null:
			if e == JarDraft.ENDING_APPLIED:
				trace.mark_commit()
			trace.mark_ending()
		_ended = true)
	bus.connect(&"jar_region_changed", func(_r: Rect2) -> void:
		if trace != null:
			trace.region_changed())
	_run.call_deferred()


func _process(delta: float) -> void:
	_delta_s = delta
	if shots_dir != "" and world != null and world.hand_feed != null:
		_step_shots(delta)


## --shots: one picture per pour once it has landed, one of its tail.
func _step_shots(delta: float) -> void:
	var now: String = world.hand_feed.stream_name()
	if now != "" and now != _shot_stream:
		_shot_stream = now
		_shot_t = 0.0
		_shot_done = false
		_tail_t = -1.0
		_shot_n += 1
	elif now != "":
		_shot_t += delta
		if not _shot_done and _shot_t >= SHOT_AFTER_S:
			_shot_done = true
			_shoot("%02d_%s" % [_shot_n, _shot_stream])
	elif _shot_stream != "":
		_tail_t = 0.0 if _tail_t < 0.0 else _tail_t + delta
		if _tail_t >= SHOT_TAIL_S:
			_shoot("%02d_%s_tail" % [_shot_n, _shot_stream])
			_shot_stream = ""


func _shoot(file: String) -> void:
	var path: String = shots_dir.path_join(file + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("FEED_PACE shot %s" % path)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and trace != null and not _session_ignores_focus_loss():
		_focus_lost += 1
		print("FEED_PACE focus lost at %.0f ms: Session backgrounds, so this run is not valid" % trace.t_ms[-1]
			if trace.frames() > 0 else "FEED_PACE focus lost: this run is not valid")


func _session() -> Node:
	return get_node_or_null(^"/root/Session")


func _session_ignores_focus_loss() -> bool:
	var s: Node = _session()
	return s != null and s.has_method(&"ignores_focus_loss") and bool(s.call(&"ignores_focus_loss"))


## The main screen's active cap (Session.active_fps(), 60 unless a debug --max-fps). Not the feed's since D-124.
func _active_fps() -> int:
	var s: Node = _session()
	return int(s.call(&"active_fps")) if s != null and s.has_method(&"active_fps") else 60


## The cap the Session picks for a feed (D-124's Session.feed_fps(): the screen's rate on a 120 Hz screen, else
## the active cap). -1 when the Session has none, and the done line leaves it off.
func _feed_fps() -> int:
	var s: Node = _session()
	return int(s.call(&"feed_fps")) if s != null and s.has_method(&"feed_fps") else -1


func _on_draft(d: JarDraft, _v: VisualParams) -> void:
	draft = d
	if trace == null:
		trace = FeedFrameTrace.new("paced %s, %.1f s pauses" % [mode, pace_s], DisplayServer.screen_get_refresh_rate())
		trace.keep_rows = true
		FeedFrameTrace.set_measuring(get_viewport(), true)
		# QA-P6-58 and QA-P6-57, as DeviceProbe: the tap's frame from the last one drawn, and the feed's cuts.
		trace.start_after(_last_draw_us)
		trace.cut_begin = world.feed_cut_begin
		trace.cut_end = world.feed_cut_end
	if trace != null and world != null and world.staged_place() != &"":
		trace.staged = true


func _on_post_draw() -> void:
	var now: int = Time.get_ticks_usec()
	if log_pipelines:
		_log_pipelines(now)
	_last_draw_us = now
	if trace == null:
		return
	var hf: HandFeedView = world.hand_feed
	var r: Vector2 = FeedFrameTrace.render_ms(get_viewport())
	var flags: Dictionary = {
		"props_in": hf.lift_m() / HandFeedView.SCALE_H_M, "cam_move": world.rig.is_animating(),
		"reframe": world.rig.is_reframing(), "hf_anim": hf.is_animating(), "busy": world.is_busy(),
		"jar_y_mm": world.jar.position.y * 1000.0, "stream": hf.stream_name(),
	}
	trace.record(now, _delta_s, Engine.max_fps, hf.phase(), FeedFrameTrace.prop_positions(hf), flags, r.x, r.y,
		FeedFrameTrace.draw_calls(get_viewport()))


## --pipelines: one line for a frame whose pipeline compile counts went up, with the totals so far.
func _log_pipelines(now_us: int) -> void:
	var counts: PackedInt64Array = PackedInt64Array()
	for m: int in PIPE_MONITORS:
		counts.append(int(Performance.get_monitor(m as Performance.Monitor)))
	if _pipe_last.size() == counts.size():
		var parts: PackedStringArray = PackedStringArray()
		for i: int in counts.size():
			if counts[i] != _pipe_last[i]:
				parts.append("%s %+d" % [PIPE_NAMES[i], counts[i] - _pipe_last[i]])
		if not parts.is_empty():
			var hf: HandFeedView = world.hand_feed if world != null else null
			var stream: String = hf.stream_name() if hf != null else ""
			var totals: PackedStringArray = PackedStringArray()
			for i: int in counts.size():
				totals.append("%s %d" % [PIPE_NAMES[i], counts[i]])
			print("FEED_PACE pipelines at %d ms: %s; frame %.1f ms, step %s, stream %s, in a feed %s (totals: %s)" % [
				now_us / 1000, ", ".join(parts), (now_us - _last_draw_us) / 1000.0 if _last_draw_us >= 0 else 0.0,
				str(hf.phase()) if hf != null else "-", stream if stream != "" else "none",
				"yes" if trace != null else "no", ", ".join(totals)])
	_pipe_last = counts


func _run() -> void:
	var hf: HandFeedView = world.hand_feed
	if not await _until(func() -> bool: return hf.active and not hf.is_animating() and draft != null, 60.0):
		print("FEED_PACE no feed at the counter (run with -- --qa-hand-feed=open)")
		_finish()
		return
	print("FEED_PACE at the counter, %d g in the jar, cap %d (active %d)" % [roundi(draft.total_g()), Engine.max_fps,
		_active_fps()])
	if mode == "assist":
		await _assist()
	else:
		await _by_hand()
	await _until(func() -> bool: return _ended and not hf.showing() and not world.rig.is_animating(), MOVE_WAIT_S)
	await _wait(TAIL_S)
	_finish()


## T3's "Do it for me" from here, then the commit (the assist asks for the lid itself).
func _assist() -> void:
	await _wait(pace_s)
	var flow: Object = ui.get(&"hand_flow") as Object
	if flow == null or not flow.has_method(&"do_it"):
		print("FEED_PACE no assist on this build (UiRoot.hand_flow.do_it)")
		return
	flow.call(&"do_it")
	print("FEED_PACE assist at %d ms" % Time.get_ticks_msec())


func _by_hand() -> void:
	var hf: HandFeedView = world.hand_feed
	# The lid off (its button; the twist by touch is the lid's own tests).
	await _wait(pace_s)
	_bus_emit(&"lid_requested", [true])
	if not await _until(func() -> bool: return hf.lid_off, MOVE_WAIT_S):
		print("FEED_PACE the lid never came off")
		return
	_move("lid off")
	# Pour out: tip the jar toward the bowl and hold it until the jar holds KEEP_G.
	await _wait(pace_s)
	if draft.total_g() > KEEP_G + 1.0:
		var c: Vector2 = world.prop_rect(&"jar").get_center()
		var dir: Vector2 = _bowl_dir(c)
		_press(c)
		await _drag_to(c + dir * TIP_DRAG, 0.3)
		await _until(func() -> bool: return draft.total_g() <= KEEP_G, MOVE_WAIT_S)
		_release()
		await _until(func() -> bool: return hf.tip_deg() <= 0.01, 3.0)
		_move("pour out")
	# Flour from the white bread bag, then water from the jug: hold each until the grams arrive.
	await _wait(pace_s)
	await _hold_on(&"bag_white_bread", func() -> bool: return draft.flour_total_g() >= FLOUR_G)
	_move("flour")
	await _wait(pace_s)
	await _hold_on(&"jug", func() -> bool: return draft.water_g >= WATER_G)
	_move("water")
	# Stir: circles with the spoon until nothing is loose.
	await _wait(pace_s)
	await _stir_until(func() -> bool: return draft.loose_g() <= 0.0)
	_move("stir")
	# The band: drag it up to the surface.
	await _wait(pace_s)
	var j: Rect2 = world.prop_rect(&"jar")
	_press(j.get_center())
	await _drag_to(j.get_center() + Vector2(0.0, -j.size.y * 0.3), 0.4)
	_release()
	_move("band")
	# The lid on: its button (T3 runs the close stir first if anything is loose).
	await _wait(pace_s)
	_bus_emit(&"lid_requested", [false])
	_move("lid on")


func _move(what: String) -> void:
	print("FEED_PACE %s at %d ms: %d g (kept %.1f, flour %.1f, water %.1f, loose %.1f), cap %d" % [what,
		Time.get_ticks_msec(), roundi(draft.total_g()), draft.kept_g, draft.flour_total_g(), draft.water_g,
		draft.loose_g(), Engine.max_fps])


## The jar's screen direction toward the bowl (the tip pours there).
func _bowl_dir(from: Vector2) -> Vector2:
	var b: Rect2 = world.prop_rect(&"bowl")
	var d: Vector2 = b.get_center() - from if b.has_area() else Vector2.LEFT
	return d.normalized() if d.length() > 1.0 else Vector2.LEFT


## Holds still on a prop (a bag or the jug) until `done` or a bound stops it.
func _hold_on(id: StringName, done: Callable) -> void:
	var r: Rect2 = world.prop_rect(id)
	if not r.has_area():
		print("FEED_PACE no %s on screen" % String(id))
		return
	_press(r.get_center())
	await _until(done, MOVE_WAIT_S)
	_release()


## Circles with a finger that pressed the spoon, one per STIR_CIRCLE_S, until `done`.
func _stir_until(done: Callable) -> void:
	var r: Rect2 = world.prop_rect(&"spoon")
	if not r.has_area():
		print("FEED_PACE no spoon on screen")
		return
	var c: Vector2 = r.get_center()
	var a: float = 0.0
	_press(c + Vector2(STIR_R, 0.0))
	var t_end: float = Time.get_ticks_msec() / 1000.0 + MOVE_WAIT_S
	while not bool(done.call()) and Time.get_ticks_msec() / 1000.0 < t_end:
		await get_tree().process_frame
		a += TAU * _delta_s / STIR_CIRCLE_S
		_drag(c + Vector2(cos(a), sin(a)) * STIR_R)
	_release()


func _drag_to(p: Vector2, secs: float) -> void:
	var from: Vector2 = _touch_pos
	var t: float = 0.0
	while t < secs:
		await get_tree().process_frame
		t += _delta_s
		_drag(from.lerp(p, minf(t / secs, 1.0)))


func _finish() -> void:
	if trace != null:
		trace.label = "paced %s, %.1f s pauses, ended %s" % [mode, pace_s, String(_ending) if _ending != &"" else "no"]
		# The device's form (DeviceProbe): the look, then the Phase 7 fields, so QA's parser stops the GPU text there.
		trace.look = FeedFrameTrace.look_text(world.jar.visuals)
		print(trace.line() + " (Mac estimate)")
		var path: String = "user://" + csv_name
		trace.write_csv(path)
		FeedFrameTrace.set_measuring(get_viewport(), false)
		print(done_line(ProjectSettings.globalize_path(path), _active_fps(), _feed_fps(), _focus_lost))
	if not keep_open:
		get_tree().quit()


## The FEED_PACE done line. QA's gate (tests/perf/feed_pace_gate.gd) reads "active fps N", and "feed fps N" when
## the Session gives one (`feed_fps` -1 leaves it off).
static func done_line(csv_path: String, active_fps: int, feed_fps: int, focus_lost: int) -> String:
	return "FEED_PACE done %s, active fps %d%s%s" % [csv_path, active_fps,
		", feed fps %d" % feed_fps if feed_fps > 0 else "",
		"" if focus_lost == 0 else " (NOT VALID: focus lost %d times)" % focus_lost]


func _bus_emit(sig: StringName, args: Array) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(sig):
		bus.callv(&"emit_signal", [sig] + args)


## Touch events in window pixels: the viewport's units times the content scale (main.gd: stretch disabled).
func _to_window(p: Vector2) -> Vector2:
	return p * get_window().content_scale_factor


func _press(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = true
	e.position = _to_window(p)
	_touch_down = true
	_touch_pos = p
	Input.parse_input_event(e)


func _drag(p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = _to_window(p)
	e.relative = _to_window(p - _touch_pos)
	e.screen_relative = e.relative
	_touch_pos = p
	Input.parse_input_event(e)


func _release() -> void:
	if not _touch_down:
		return
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = false
	e.position = _to_window(_touch_pos)
	_touch_down = false
	Input.parse_input_event(e)


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _until(done: Callable, secs: float) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while not bool(done.call()):
		if Time.get_ticks_msec() > end_ms:
			return false
		await get_tree().process_frame
	return true
