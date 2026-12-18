extends Node
## Dev only, never in the game (main.tscn never instances it): a hand feed played the way a person plays it,
## with a pause before each step, to see what the frame cap and the motion do between touches (D-115's
## smoothness lead). It runs the real main scene as a child and records every drawn frame with FeedFrameTrace.
## Mac numbers are estimates (D-004).
##
## Windowed (the headless renderer draws nothing), with T1's QA save folder so the real save never changes.
## T3's driver opens the feed and stops at Open lid; this scene takes over from there:
##   Godot --path . res://src/view/dev/feed_pace.tscn -- --qa-hand-feed=open_lid [--pace=4] [--mode=hand|assist]
##     [--csv=<file name in user://>] [--keep-open]
## --pace     seconds of no input before each step (over GameSession.IDLE_AFTER_S lets the cap drop), default 4
## --mode     hand: holds on the jar for the gram steps and the hooch, circles for Stir (touch events through
##            Input, the real routing); assist: "Do it for me" on every step. Lid and Band use the assist in both.
## --csv      every frame (FeedFrameTrace.CSV_HEADER), default feed_pace_<mode>_<pace>.csv
## Prints the [feed] line and `FEED_PACE done <csv path>`, then quits unless --keep-open.

const MAIN: String = "res://src/main/main.tscn"
const STEP_WAIT_S: float = 20.0
## One stir circle (HandFeedView.STIR_CIRCLE_S) and its radius around the jar's center, in pt.
const STIR_CIRCLE_S: float = 0.75
const STIR_R_PT: float = 40.0
## After the feed ends: wait for the exit, then this much more.
const TAIL_S: float = 1.0

var pace_s: float = 4.0
var mode: String = "hand"
var csv_name: String = ""
var keep_open: bool = false

var world: WorldView
var ui: UiRoot
var trace: FeedFrameTrace = null
var _delta_s: float = 0.0
var _ended: bool = false
var _touch_down: bool = false
var _touch_pos: Vector2 = Vector2.ZERO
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
		elif arg == "--keep-open":
			keep_open = true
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
	bus.connect(&"hand_feed_changed", _on_changed)
	bus.connect(&"hand_feed_ended", func(_e: StringName) -> void: _ended = true)
	bus.connect(&"jar_region_changed", func(_r: Rect2) -> void:
		if trace != null:
			trace.region_changes += 1)
	_run.call_deferred()


func _process(delta: float) -> void:
	_delta_s = delta


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and trace != null:
		_focus_lost += 1
		print("FEED_PACE focus lost at %.0f ms: Session backgrounds, so this run is not valid" % trace.t_ms[-1]
			if trace.frames() > 0 else "FEED_PACE focus lost: this run is not valid")


func _on_changed(_d: FeedDraft, _v: VisualParams) -> void:
	if trace == null and world.hand_feed.active:
		trace = FeedFrameTrace.new("paced %s, %.1f s pauses" % [mode, pace_s], DisplayServer.screen_get_refresh_rate())
		trace.keep_rows = true
		FeedFrameTrace.set_measuring(get_viewport(), true)


func _on_post_draw() -> void:
	if trace == null:
		return
	var hf: HandFeedView = world.hand_feed
	var r: Vector2 = FeedFrameTrace.render_ms(get_viewport())
	var flags: Dictionary = {
		"props_in": hf.lift_m() / HandFeedView.SCALE_H_M, "cam_move": world.rig.is_animating(),
		"reframe": world.rig.is_reframing(), "hf_anim": hf.is_animating(), "busy": world.is_busy(),
		"jar_y_mm": world.jar.position.y * 1000.0,
	}
	trace.record(Time.get_ticks_usec(), _delta_s, Engine.max_fps, hf.step, FeedFrameTrace.prop_positions(hf), flags,
		r.x, r.y)


func _run() -> void:
	var flow: HandFeedFlow = ui.hand_flow
	flow.step_changed.connect(func(st: StringName) -> void:
		print("FEED_PACE step %s at %d ms (view step %s)" % [String(st), Time.get_ticks_msec(), String(world.hand_feed.step)]))
	if not await _until(func() -> bool: return flow.is_active() and not flow.is_busy() \
			and flow.step == FeedDraft.STEP_OPEN_LID, 60.0):
		print("FEED_PACE no feed at open_lid (run with -- --qa-hand-feed=open_lid)")
		_finish()
		return
	while flow.is_active():
		var was: StringName = flow.step
		await _wait(pace_s)
		match was:
			FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER:
				if mode == "hand":
					var g0: float = _grams(was)
					await _hold_to_target()
					var hold: HandFeedHold = world.hand_feed.hold
					print("FEED_PACE hold %s: %.1f g to %.1f g, caught %s, stopped %s, limit '%s', target %d" % [
						String(was), g0, _grams(was), hold.caught, hold.stopped, String(flow.draft.limit_key()),
						flow.draft.target_g(was)])
					await _wait(pace_s)
					if flow.step == was and flow.next_waits():
						flow.do_it()
					elif flow.step == was:
						flow.next()
				else:
					flow.do_it()
			FeedDraft.STEP_HOOCH:
				if mode == "hand" and flow.draft.hooch_g > 0.0:
					await _hold_until(func() -> bool: return flow.draft.hooch_poured_g >= flow.draft.hooch_g - 1e-6)
					await _wait(pace_s)
					if flow.step == was:
						flow.next()
				else:
					flow.do_it()
			FeedDraft.STEP_STIR:
				if mode == "hand":
					await _stir_until_done()
				else:
					flow.do_it()
			_:
				flow.do_it()
		if not await _until(func() -> bool: return flow.step != was or not flow.is_active(), STEP_WAIT_S):
			print("FEED_PACE stuck at %s" % String(was))
			break
	await _until(func() -> bool: return _ended and not world.hand_feed.showing() and not world.rig.is_animating(), 10.0)
	await _wait(TAIL_S)
	_finish()


func _finish() -> void:
	if trace != null:
		trace.label = "paced %s, %.1f s pauses" % [mode, pace_s]
		print(trace.line())
		var path: String = "user://" + csv_name
		trace.write_csv(path)
		FeedFrameTrace.set_measuring(get_viewport(), false)
		print("FEED_PACE done %s%s" % [ProjectSettings.globalize_path(path),
			"" if _focus_lost == 0 else " (NOT VALID: focus lost %d times)" % _focus_lost])
	if not keep_open:
		get_tree().quit()


## Holds on the jar until the hold catches at the step's target (HandFeedHold.caught) or a bound stops it.
func _hold_to_target() -> void:
	var hold: HandFeedHold = world.hand_feed.hold
	await _hold_until(func() -> bool: return hold.caught or hold.stopped)


func _hold_until(done: Callable) -> void:
	_press(_jar_center())
	await _until(done, STEP_WAIT_S)
	_release()


## Circles around the jar's center at one per STIR_CIRCLE_S until the flow leaves Stir (the scrape, then Band).
func _stir_until_done() -> void:
	var flow: HandFeedFlow = ui.hand_flow
	var c: Vector2 = _jar_center()
	var a: float = 0.0
	_press(c + Vector2(STIR_R_PT, 0.0))
	var t_end: float = Time.get_ticks_msec() / 1000.0 + STEP_WAIT_S
	while flow.step == FeedDraft.STEP_STIR and flow.draft != null and flow.draft.stir < 1.0 \
			and Time.get_ticks_msec() / 1000.0 < t_end:
		await get_tree().process_frame
		a += TAU * _delta_s / STIR_CIRCLE_S
		_drag(c + Vector2(cos(a), sin(a)) * STIR_R_PT)
	_release()


func _grams(s: StringName) -> float:
	var d: FeedDraft = ui.hand_flow.draft
	match s:
		FeedDraft.STEP_DISCARD:
			return d.kept_g
		FeedDraft.STEP_FLOUR:
			return d.flour_g
		FeedDraft.STEP_WATER:
			return d.water_g
	return 0.0


func _jar_center() -> Vector2:
	return world.jar_hit_rect().get_center()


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
