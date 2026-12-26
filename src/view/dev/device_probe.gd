class_name DeviceProbe
extends Node
## Debug builds only: the device capture lines for the carried waivers (test-plan AC-35, D-052). World adds
## it only when the game itself runs (main.tscn is the current scene), so tests and captures stay quiet,
## and a release export never builds it. tools/build/export_ios_device.sh keeps every console line in
## build/logs/. Numbers from the Mac are estimates (D-004); only the iPhone's are device numbers.
##   [timing] first jar frame  AC-35.2 (AC-09.7, PERF-05): engine start to the first drawn frame with the
##                             jar in it. It draws under T3's launch cover (D-076), so this times the jar.
##   [timing] resume to jar    AC-35.2: the app resumed, to the next drawn frame with the jar in it.
##   [render] main idle        AC-35.1 (AC-01.5): draw calls, triangles and jar surfaces once the main
##                             screen's frame cap is idle (AC-34.3 reads the cap and low-processor mode here),
##                             and last the jar's crumb and liquid (QA-P6-55).
##   [sheet] open|close <id>   AC-35.4 (AC-12.12, PERF-07): frame times from the signal for SHEET_WINDOW_S.
##                             #1 is that sheet's first open in this run.
##   [layout] view             AC-35.3, the view's half: screen, safe area and the jar region in pt.
##   [feed] <ending> #n        PERF-6C and the 6D smoothness check: every frame from the props coming in to the
##                             end of their exit (FeedFrameTrace), with the time at each frame cap and each frame
##                             in display refreshes, and after the GPU times the jar's crumb and liquid once the
##                             props are out (QA-P6-55, PERF-6D point 7). Last, the Feed tap's own frame
##                             (QA-P6-58), the CPU cost of the feed's cuts (QA-P6-57) and the most draw calls of
##                             any frame, 3D and UI (QA-P8-16).
##   [hold] put back #n        PERF-P8-BUBBLES: every frame from the lift to the landing (HoldFrameTrace), with the
##                             `[feed]` line's refresh counts, and the closest zoom's frames on their own.
##   [share] open #n           PERF-P8-SHARE: where one Share open's time goes (ShareTrace): each long frame with
##                             the steps inside it, every step's ms and the render pipelines built.
## A pause (Save Image, another app) isn't a frame: the interval after it starts at the resume, a `[sheet]` line
## it fell in says "app paused in it", and a hold it cuts short ends as "paused".

## A sheet slides in over 0.30 s and the camera reframes over 0.3 s after it.
const SHEET_WINDOW_S: float = 0.6
## AC-35.4: a frame over this is a hitch. At the 30 fps idle cap a frame is 33.3 ms, which is not one.
const HITCH_MS: float = 33.4
## When the main screen stays this long without reaching the idle cap, say so anyway.
const NOT_IDLE_S: float = 10.0
## At most one [render] line per this many seconds.
const RENDER_REPEAT_S: float = 30.0
## The [render] line times this many seconds of frames first, so it shows the rate the cap really gives.
const RENDER_MEASURE_S: float = 2.0
const MAIN_SCENE: String = "res://src/main/main.tscn"

var world: WorldView

var _first_logged: bool = false
var _resume_us: int = -1
var _last_us: int = -1
var _sheets_open: int = 0
var _region: Rect2 = Rect2()
var _has_region: bool = false
var _main_s: float = 0.0
var _render_pending: bool = false
var _render_end_us: int = -1
var _render_ms: PackedFloat64Array = PackedFloat64Array()
var _render_logged_main: bool = false
var _last_render_us: int = -1
var _sheet_counts: Dictionary[String, int] = {}
var _window_label: String = ""
var _window_end_us: int = -1
var _window_ms: PackedFloat64Array = PackedFloat64Array()
var _window_caps: Vector2i = Vector2i.ZERO
## The feed being traced (from its first Bus.feed_draft_changed, the Feed tap's frame, to the end of the exit),
## or null.
var _feed: FeedFrameTrace = null
var _feed_ending: StringName = &""
var _feed_counts: Dictionary[String, int] = {}
var _delta_s: float = 0.0
## The jar being held (from its lift to the frame it lands in), or null.
var _hold: HoldFrameTrace = null
var _hold_landed: bool = false
var _hold_count: int = 0
var _share_count: int = 0
var _window_paused: bool = false


## True only in a debug build whose current scene is the game's main scene.
static func wanted(tree: SceneTree) -> bool:
	if not OS.is_debug_build() or tree == null:
		return false
	return tree.current_scene != null and tree.current_scene.scene_file_path == MAIN_SCENE


func _init(p_world: WorldView = null) -> void:
	world = p_world
	name = "DeviceProbe"


func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	ShareTrace.armed = true
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		bus.connect(&"sheet_opened", _on_sheet_opened)
		bus.connect(&"sheet_closed", _on_sheet_closed)
		bus.connect(&"jar_region_changed", _on_region)
		bus.connect(&"feed_draft_changed", _on_feed_draft_changed)
		bus.connect(&"hand_feed_ended", _on_hand_feed_ended)
		bus.connect(&"jar_hold_changed", _on_hold_changed)


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_on_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	if RenderingServer.frame_pre_draw.is_connected(_on_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	ShareTrace.armed = false
	ShareTrace.active = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_resume_us = Time.get_ticks_usec()
		if _last_us >= 0:
			_last_us = _resume_us
		_window_paused = _window_end_us >= 0
	elif what == NOTIFICATION_APPLICATION_PAUSED and _hold != null:
		_flush_hold("paused")


func _process(delta: float) -> void:
	if world == null:
		return
	_delta_s = delta
	# QA-P6-53: not before the commit's frame is drawn and recorded. Away from the counter an applied feed cuts at
	# once, and the ending arrives in World's _process, just before this one, so without the wait the flush came
	# before frame_post_draw and every staged applied feed said "commit n/a".
	if _feed != null and _feed_ending != &"" and not _feed.commit_pending() and not world.hand_feed.showing() \
			and not world.rig.is_animating():
		_flush_feed()
	var on_main: bool = _sheets_open == 0 and world.visible and not world.covered
	if not on_main:
		_main_s = 0.0
		_render_logged_main = false
		_render_pending = false
		return
	_main_s += delta
	if _render_logged_main or _render_pending:
		return
	var idle: bool = Engine.max_fps > 0 and Engine.max_fps <= GameSession.IDLE_FPS
	var since_last: float = INF if _last_render_us < 0 else float(Time.get_ticks_usec() - _last_render_us) / 1e6
	if (idle or _main_s >= NOT_IDLE_S) and since_last >= RENDER_REPEAT_S:
		# Time RENDER_MEASURE_S of drawn frames, then read the counters of the last one.
		_render_pending = true
		_render_end_us = Time.get_ticks_usec() + int(RENDER_MEASURE_S * 1e6)
		_render_ms = PackedFloat64Array()


func _on_pre_draw() -> void:
	if ShareTrace.active != null:
		ShareTrace.active.pre_draw(Time.get_ticks_usec())


func _on_post_draw() -> void:
	if world == null:
		return
	var now: int = Time.get_ticks_usec()
	var interval_ms: float = float(now - _last_us) / 1000.0 if _last_us >= 0 else 0.0
	_last_us = now
	var jar_drawn: bool = _jar_drawn()
	if not _first_logged and jar_drawn:
		_first_logged = true
		print("[timing] first jar frame: %.1f ms after engine start (frame %d, 3D draw calls %d, framed %s, %s)" % [
			float(now) / 1000.0, Engine.get_frames_drawn(), _draw_calls_3d(), "yes" if _has_region else "no",
			world.renderer])
		_log_layout()
	if _resume_us >= 0 and jar_drawn:
		print("[timing] resume to jar frame: %.1f ms" % (float(now - _resume_us) / 1000.0))
		_resume_us = -1
	if _render_pending:
		_render_ms.append(interval_ms)
		if now >= _render_end_us:
			_render_pending = false
			_render_logged_main = true
			_last_render_us = now
			print(render_line(_render_ms))
	if _feed != null:
		var r: Vector2 = FeedFrameTrace.render_ms(get_viewport())
		_feed.record(now, _delta_s, Engine.max_fps, world.hand_feed.phase(),
			FeedFrameTrace.prop_positions(world.hand_feed), {}, r.x, r.y, FeedFrameTrace.draw_calls(get_viewport()))
	if _hold != null:
		_hold.record(now, _delta_s, Engine.max_fps, world.rig.zoom, world.hold.turn_deg,
			FeedFrameTrace.draw_calls(get_viewport()))
		if _hold_landed:
			_flush_hold("put back")
	_step_share(now)
	if _window_end_us >= 0:
		_window_ms.append(interval_ms)
		_window_caps.x = mini(_window_caps.x, Engine.max_fps)
		_window_caps.y = maxi(_window_caps.y, Engine.max_fps)
		if now >= _window_end_us:
			_flush_window()


func _jar_drawn() -> bool:
	return world.visible and not world.covered and world.jar.is_visible_in_tree() and _draw_calls_3d() > 0


func _draw_calls_3d() -> int:
	return FeedFrameTrace.draw_calls(get_viewport()).x


## The `[render] main` line for these frame intervals, with the last drawn frame's counters.
func render_line(intervals_ms: PackedFloat64Array) -> String:
	var s: Dictionary = frame_stats(intervals_ms)
	var measured_fps: float = 1000.0 * float(s["frames"]) / maxf(float(s["total_ms"]), 0.001)
	var vp: Viewport = get_viewport()
	var vis_calls: int = vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var shadow_calls: int = vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var canvas_calls: int = vp.get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var tris: int = vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var shadow_tris: int = vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var objects: int = vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
	var idle: bool = Engine.max_fps > 0 and Engine.max_fps <= GameSession.IDLE_FPS
	return ("[render] main %s: 3D draw calls %d (visible %d, shadow %d), UI draw calls %d, objects %d, triangles %d (shadow %d), jar surfaces %d, cap %d fps, measured %.1f fps over %.1f s (max frame %.1f ms), low-processor %s, %s, %s" % [
		"idle" if idle else "not idle after %.0f s" % _main_s, vis_calls + shadow_calls, vis_calls, shadow_calls,
		canvas_calls, objects, tris, shadow_tris, jar_surfaces(world.jar), Engine.max_fps, measured_fps,
		float(s["total_ms"]) / 1000.0, float(s["max_ms"]), "on" if OS.low_processor_usage_mode else "off", world.renderer,
		FeedFrameTrace.look_text(world.jar.visuals)])


## Draw surfaces of the jar's visible geometry: a mesh's surfaces, or 1 for any other geometry node.
static func jar_surfaces(jar: Node3D) -> int:
	var n: int = 0
	for g: Node in jar.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var mi := gi as MeshInstance3D
		n += mi.mesh.get_surface_count() if mi != null and mi.mesh != null else 1
	return n


## The safe area the same way SafeInsets.from_display reads it: on a phone, the screen minus the display's
## safe area. A desktop window has none (the display's safe area is the Mac screen's, not the window's).
func _log_layout() -> void:
	var scale: float = maxf(DisplayServer.screen_get_scale(), 0.01)
	var win: Vector2i = DisplayServer.window_get_size()
	var safe_text: String = "safe area n/a on desktop"
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var screen: Vector2i = DisplayServer.screen_get_size()
		var top_px: int = maxi(safe.position.y, 0)
		var bottom_px: int = maxi(screen.y - safe.end.y, 0)
		safe_text = "screen %dx%d px, safe top %d px (%.1f pt), bottom %d px (%.1f pt)" % [screen.x, screen.y, top_px,
			float(top_px) / scale, bottom_px, float(bottom_px) / scale]
	print("[layout] view: window %dx%d px, scale %.2f, %.1fx%.1f pt, %s, jar region pt %s" % [win.x, win.y, scale,
		float(win.x) / scale, float(win.y) / scale, safe_text, _region_text()])


func _region_text() -> String:
	if not _has_region:
		return "none yet"
	if _region.size.y < 1.0:
		return "covered"
	return "[%.1f..%.1f]" % [_region.position.y, _region.end.y]


func _on_region(region: Rect2) -> void:
	_region = region
	_has_region = true
	if _feed != null:
		_feed.region_changed()


func _on_feed_draft_changed(_draft: JarDraft, _visuals: VisualParams) -> void:
	if _feed == null and world.hand_feed.active:
		_feed = FeedFrameTrace.new("", DisplayServer.screen_get_refresh_rate())
		_feed_ending = &""
		FeedFrameTrace.set_measuring(get_viewport(), true)
		# QA-P6-58: this is the Feed tap's frame, so its interval runs from the last frame drawn before it.
		_feed.start_after(_last_us)
		# QA-P6-57: World began the feed on this same signal and made the feed's two cut records.
		_feed.cut_begin = world.feed_cut_begin
		_feed.cut_end = world.feed_cut_end
	# World begins the feed (and stages it) on this same signal, before this probe hears it.
	if _feed != null and world.staged_place() != &"":
		_feed.staged = true


func _on_hand_feed_ended(ending: StringName) -> void:
	if _feed != null and ending == JarDraft.ENDING_APPLIED:
		_feed.mark_commit()
	if _feed != null:
		_feed.mark_ending()
		_feed_ending = ending


func _flush_feed() -> void:
	var key: String = String(_feed_ending)
	_feed_counts[key] = int(_feed_counts.get(key, 0)) + 1
	_feed.label = "%s #%d" % [key, _feed_counts[key]]
	_feed.look = FeedFrameTrace.look_text(world.jar.visuals)
	print(_feed.line())
	FeedFrameTrace.set_measuring(get_viewport(), false)
	_feed = null
	_feed_ending = &""


## Bus.jar_hold_changed. A lift from a set-down carries on the same hold.
func _on_hold_changed(state: StringName) -> void:
	if state == JarHold.ON_COUNTER:
		_hold_landed = _hold != null
		return
	_hold_landed = false
	if _hold == null:
		_hold = HoldFrameTrace.new("", DisplayServer.screen_get_refresh_rate())


func _flush_hold(ending: String) -> void:
	_hold_count += 1
	_hold.label = "%s #%d" % [ending, _hold_count]
	print(_hold.line())
	_hold = null
	_hold_landed = false


## The share sheet starts and ends the trace (ShareTrace.begin, end); this gives it the drawn frames and prints it.
func _step_share(now_us: int) -> void:
	var t: ShareTrace = ShareTrace.active
	ShareTrace.last_draw_us = now_us
	if t == null:
		return
	t.post_draw(now_us)
	if t.done(now_us):
		_share_count += 1
		t.label = "#%d" % _share_count
		ShareTrace.active = null
		print(t.line(ShareCapture.timing_label(OS.get_name())))


func _on_sheet_opened(sheet_id: StringName) -> void:
	_sheets_open += 1
	_start_window("open", sheet_id)


func _on_sheet_closed(sheet_id: StringName) -> void:
	_sheets_open = maxi(_sheets_open - 1, 0)
	_start_window("close", sheet_id)


func _start_window(kind: String, sheet_id: StringName) -> void:
	if _window_end_us >= 0:
		_flush_window()
	var key: String = "%s %s" % [kind, sheet_id]
	_sheet_counts[key] = int(_sheet_counts.get(key, 0)) + 1
	_window_label = "%s #%d" % [key, _sheet_counts[key]]
	_window_end_us = Time.get_ticks_usec() + int(SHEET_WINDOW_S * 1e6)
	_window_ms = PackedFloat64Array()
	_window_paused = false
	_window_caps = Vector2i(Engine.max_fps, Engine.max_fps)


func _flush_window() -> void:
	var s: Dictionary = frame_stats(_window_ms)
	print("[sheet] %s: %d frames in %.0f ms, max %.1f ms, p95 %.1f ms, over %.0f ms: %d, cap %s fps, jar region pt %s%s" % [
		_window_label, int(s["frames"]), float(s["total_ms"]), float(s["max_ms"]), float(s["p95_ms"]), HITCH_MS,
		int(s["hitches"]), str(_window_caps.x) if _window_caps.x == _window_caps.y else "%d..%d" % [_window_caps.x, _window_caps.y],
		_region_text(), ", app paused in it" if _window_paused else ""])
	_window_end_us = -1
	_window_label = ""


## Frame interval stats in ms: frames, total, max, p95 (nearest rank) and the count over HITCH_MS.
static func frame_stats(intervals_ms: PackedFloat64Array) -> Dictionary:
	var out: Dictionary = {"frames": intervals_ms.size(), "total_ms": 0.0, "max_ms": 0.0, "p95_ms": 0.0, "hitches": 0}
	if intervals_ms.is_empty():
		return out
	var sorted: PackedFloat64Array = intervals_ms.duplicate()
	sorted.sort()
	var total: float = 0.0
	var hitches: int = 0
	for ms: float in intervals_ms:
		total += ms
		if ms > HITCH_MS:
			hitches += 1
	out["total_ms"] = total
	out["max_ms"] = sorted[sorted.size() - 1]
	out["p95_ms"] = sorted[clampi(ceili(0.95 * float(sorted.size())) - 1, 0, sorted.size() - 1)]
	out["hitches"] = hitches
	return out
