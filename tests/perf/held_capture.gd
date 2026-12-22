extends Node
## QA, Phase 6B (test-plan §7 PERF-6B-mac, architecture §15.9): frame times with the jar held at full zoom
## while it turns, in a Mac window. Every number is a Mac estimate, never a device result: the phone's numbers
## come from MAN-P6B.4. Lives under tests/ so the iOS export leaves it out. Not a test file (no test_ prefix);
## the gate only parses it (tests/perf/test_held_capture_parses.gd). Run it with tools/qa/perf_6b_mac.sh.
##
##   Godot --path . res://tests/perf/held_capture.tscn -- --perf-log=build/qa/perf/x/held_6b.csv
##     --fixture=res://tests/unit/ui/fixtures/at_peak.json   read by Session (DevFlags), the starter shown
##     --seconds=60       the 3x capture (half Turn nudges, half a scripted one-finger drag)
##     --base-seconds=10  the 1x held capture it's compared with
##
## Steps: boot the real main.tscn at the iPhone 17e's 390 x 844 pt (the screen's scale when it fits), wait out
## the launch cover, lift with Bus.jar_hold_requested(true), capture 1x held while turning, step Closer until
## Bus.jar_hold_zoom_changed says it can't zoom in, then capture 3x while turning. Frames are uncapped and vsync
## is off, so the numbers are the frame's cost, not the 60 fps pacing.
##
## Output: one CSV row per frame in PerfLog's columns (test-plan §7; gpu_ms empty when the driver can't measure
## it, PERF-01b), a "PERF_6B ..." summary line per phase, and "PERF_6B_RESULT PASS|FAIL ... (Mac estimate)".
## The gate is a regression gate on the same run: 3x p95 within 20% (plus 1 ms) of 1x p95, no more 3D draw
## calls at 3x than at 1x, and under 16k visible triangles. Exit 0 on PASS, 1 on FAIL, 2 when it can't run.

const MAIN_SCENE: String = "res://src/main/main.tscn"
const SAVE_DIR: String = "user://qa_perf_saves"
## The iPhone 17e in pt, and its safe top and bottom (test-plan §9.2).
const DEVICE_PT: Vector2i = Vector2i(390, 844)
const SAFE: Vector2 = Vector2(47.0, 34.0)
const SECONDS: float = 60.0
const BASE_SECONDS: float = 10.0
const MAX_ZOOM_STEPS: int = 8
const CSV_COLUMNS: PackedStringArray = ["unix_ms", "scene", "renderer", "driver", "tier", "frame_ms", "cpu_ms",
	"gpu_ms", "draw_calls", "primitives"]
## Regression gate (Mac estimate): 3x against 1x on the same run.
const P95_RATIO_MAX: float = 1.2
const P95_SLACK_MS: float = 1.0
const TRIANGLES_MAX: int = 16000
## Architecture §15.9's phone targets, printed for reference only on the Mac.
const TARGET_MAX_FRAME_MS: float = 16.7
const TARGET_HITCH_MS: float = 20.0
const WINDOW_S: float = 2.0

var args: Dictionary[String, String] = {}
var world: WorldView = null
var _csv: FileAccess = null
var _can_zoom_in: bool = true
var _zoom_reports: int = 0


func _ready() -> void:
	_parse_args()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var session: GameSession = get_node(^"/root/Session") as GameSession
	session.setup(DebugClock.new(1.0), SaveStore.new(SAVE_DIR), SettingsStore.new(""))
	ProjectSettings.set_setting("display/window/size/viewport_width", DEVICE_PT.x)
	ProjectSettings.set_setting("display/window/size/viewport_height", DEVICE_PT.y)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	var px_per_pt: float = _apply_window()
	var ui: UiRoot = main.get_node(^"UI/Root") as UiRoot
	world = main.get_node(^"World") as WorldView
	ui.set_insets_override(SafeInsets.make(SAFE.x, SAFE.y))
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(&"jar_hold_zoom_changed"):
		bus.connect(&"jar_hold_zoom_changed", _on_zoom_changed)
	await _wait(3.5)
	var driver: String = RenderingServer.get_current_rendering_driver_name()
	print("PERF_6B_ENV pt=%dx%d px_per_pt=%.0f window_px=%s renderer=%s driver=%s tier=%s godot=%s (Mac estimate)" % [
		DEVICE_PT.x, DEVICE_PT.y, px_per_pt, str(DisplayServer.window_get_size()), world.renderer, driver,
		QualityTier.tier_name(world.tier), Engine.get_version_info()["string"]])
	if DisplayServer.get_name() == "headless":
		_finish(2, "headless draws nothing; run it windowed")
		return
	var hold: Object = world.get(&"hold") as Object
	if hold == null or bus == null:
		_finish(2, "WorldView.hold is missing (t2-view's 6B code isn't in this tree)")
		return
	var path: String = _arg("perf-log", "")
	if path != "":
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		_csv = FileAccess.open(path, FileAccess.WRITE)
		if _csv == null:
			_finish(2, "can't write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
			return
		_csv.store_line(",".join(CSV_COLUMNS))
	bus.emit_signal(&"jar_hold_requested", true)
	if not await _until_held(hold, 4.0):
		_finish(1, "the jar never got to held (state %s)" % str(hold.get(&"state")))
		return
	await _wait(0.5)
	var base: Dictionary = await _capture("held_1x", _arg("base-seconds", str(BASE_SECONDS)).to_float(), px_per_pt)
	var steps: int = 0
	while _can_zoom_in and steps < MAX_ZOOM_STEPS:
		bus.emit_signal(&"jar_hold_nudge", &"zoom_in")
		steps += 1
		await _wait(0.4)
	print("PERF_6B zoom steps=%d zoom=%.2f can_zoom_in=%s reports=%d" % [steps, _zoom(), str(_can_zoom_in), _zoom_reports])
	var full: Dictionary = await _capture("held_3x", _arg("seconds", str(SECONDS)).to_float(), px_per_pt)
	if _csv != null:
		_csv.close()
	var problems: PackedStringArray = PackedStringArray()
	if _can_zoom_in:
		problems.append("Closer never reported the top (jar_hold_zoom_changed)")
	var p95_cap: float = float(base["p95"]) * P95_RATIO_MAX + P95_SLACK_MS
	if float(full["p95"]) > p95_cap:
		problems.append("3x p95 %.2f ms is over %.2f (1x p95 %.2f x %.1f + %.1f)" % [full["p95"], p95_cap, base["p95"],
			P95_RATIO_MAX, P95_SLACK_MS])
	if int(full["draw_calls"]) > int(base["draw_calls"]):
		problems.append("3D draw calls rose from %d at 1x to %d at 3x" % [base["draw_calls"], full["draw_calls"]])
	if int(full["primitives"]) >= TRIANGLES_MAX or int(base["primitives"]) >= TRIANGLES_MAX:
		problems.append("visible triangles %d / %d reach %d" % [base["primitives"], full["primitives"], TRIANGLES_MAX])
	if absf(float(full["turned_deg"])) < 30.0:
		problems.append("the jar turned only %.1f degrees during the 3x capture" % full["turned_deg"])
	bus.emit_signal(&"jar_hold_requested", false)
	await _wait(1.0)
	main.queue_free()
	for i: int in 3:
		await get_tree().process_frame
	_finish(0 if problems.is_empty() else 1, "; ".join(problems))


## Captures `seconds` of drawn frames while turning: the first half with Turn nudges, the second with a
## scripted one-finger drag. Returns the phase's summary.
func _capture(scene: String, seconds: float, px_per_pt: float) -> Dictionary:
	var bus: Node = get_node(^"/root/Bus")
	var rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var driver: String = RenderingServer.get_current_rendering_driver_name()
	var tier: String = QualityTier.tier_name(world.tier)
	var frames := PackedFloat64Array()
	var cpu := PackedFloat64Array()
	var gpu_seen: bool = false
	var calls: int = 0
	var prims: int = 0
	var turn0: float = _turn()
	var turned: float = 0.0
	var last_turn: float = turn0
	var t: float = 0.0
	var next_nudge: float = 0.0
	var dragging: bool = false
	var finger := Vector2(DEVICE_PT) * Vector2(0.3, 0.45)
	var last_us: int = Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	last_us = Time.get_ticks_usec()
	while t < seconds:
		Engine.max_fps = 0
		if t < seconds * 0.5:
			if t >= next_nudge:
				bus.emit_signal(&"jar_hold_nudge", &"turn_right")
				next_nudge += 0.3
		else:
			if not dragging:
				_touch(finger, true, px_per_pt)
				dragging = true
			finger.x += 2.0
			_drag(finger, px_per_pt)
			if finger.x > float(DEVICE_PT.x) * 0.7:
				_touch(finger, false, px_per_pt)
				dragging = false
				finger.x = float(DEVICE_PT.x) * 0.3
		await RenderingServer.frame_post_draw
		var now_us: int = Time.get_ticks_usec()
		var frame_ms: float = float(now_us - last_us) / 1000.0
		last_us = now_us
		t += frame_ms / 1000.0
		var cpu_ms: float = RenderingServer.viewport_get_measured_render_time_cpu(rid)
		var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(rid)
		gpu_seen = gpu_seen or gpu_ms > 0.0
		var vp: Viewport = get_viewport()
		calls = vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME) \
			+ vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		prims = vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		frames.append(frame_ms)
		cpu.append(cpu_ms)
		var now_turn: float = _turn()
		turned += absf(now_turn - last_turn)
		last_turn = now_turn
		if _csv != null:
			_csv.store_line(",".join(PackedStringArray([str(int(Time.get_unix_time_from_system() * 1000.0)), scene,
				world.renderer, driver, tier, "%.3f" % frame_ms, "%.3f" % cpu_ms, "%.3f" % gpu_ms if gpu_ms > 0.0 else "",
				str(calls), str(prims)])))
	if dragging:
		_touch(finger, false, px_per_pt)
	var s: Dictionary = {"frames": frames.size(), "p50": _pct(frames, 0.5), "p95": _pct(frames, 0.95),
		"p99": _pct(frames, 0.99), "max": _pct(frames, 1.0), "draw_calls": calls, "primitives": prims,
		"turned_deg": turned}
	var over_target: int = 0
	var over_hitch: int = 0
	for ms: float in frames:
		over_target += 1 if ms > TARGET_MAX_FRAME_MS else 0
		over_hitch += 1 if ms > TARGET_HITCH_MS else 0
	print("PERF_6B %s frames=%d frame_ms p50/p95/p99/max %.2f/%.2f/%.2f/%.2f over_16.7=%d over_20=%d worst_%.0fs_max=%.2f cpu_ms p50/p95 %.2f/%.2f gpu_ms %s draw_calls_3d=%d primitives=%d zoom=%.2f turned=%.0fdeg (Mac estimate, uncapped)" % [
		scene, frames.size(), s["p50"], s["p95"], s["p99"], s["max"], over_target, over_hitch, WINDOW_S,
		_worst_window(frames, WINDOW_S), _pct(cpu, 0.5), _pct(cpu, 0.95), "not measured" if not gpu_seen else "see csv",
		calls, prims, _zoom(), turned])
	return s


func _on_zoom_changed(can_zoom_in: bool, _can_zoom_out: bool) -> void:
	_can_zoom_in = can_zoom_in
	_zoom_reports += 1


func _until_held(hold: Object, max_s: float) -> bool:
	var t_end: int = Time.get_ticks_msec() + int(max_s * 1000.0)
	while Time.get_ticks_msec() < t_end:
		if StringName(hold.get(&"state")) == &"held":
			return true
		await get_tree().process_frame
	return false


func _turn() -> float:
	var hold: Object = world.get(&"hold") as Object
	return float(hold.get(&"turn_deg")) if hold != null else 0.0


## The held zoom (1x is the held framing): JarHold's if t2-view put it there, else the rig's.
func _zoom() -> float:
	var hold: Object = world.get(&"hold") as Object
	var z: Variant = hold.get(&"zoom") if hold != null and &"zoom" in hold else world.rig.zoom
	return float(z)


func _touch(pt: Vector2, pressed: bool, px_per_pt: float) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pt * px_per_pt
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(pt: Vector2, px_per_pt: float) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pt * px_per_pt
	e.relative = Vector2(2.0, 0.0) * px_per_pt
	Input.parse_input_event(e)


## The largest frame in the worst `window_s` stretch: architecture §15.9's "max frame over 2 s".
static func _worst_window(frames: PackedFloat64Array, window_s: float) -> float:
	var worst: float = 0.0
	var start: int = 0
	var span: float = 0.0
	for i: int in frames.size():
		span += frames[i]
		while span > window_s * 1000.0 and start < i:
			span -= frames[start]
			start += 1
		var m: float = 0.0
		for j: int in range(start, i + 1):
			m = maxf(m, frames[j])
		worst = maxf(worst, m)
	return worst


static func _pct(values: PackedFloat64Array, q: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat64Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(q * float(sorted.size())) - 1, 0, sorted.size() - 1)]


## The window at the device's size in pt, at the screen's scale when it fits, else 1x. Returns px per pt.
func _apply_window() -> float:
	var win: Window = get_window()
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_scale: float = maxf(DisplayServer.screen_get_scale(screen), 1.0)
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var s: float = screen_scale if float(DEVICE_PT.y + 40) * screen_scale <= float(usable.size.y) else 1.0
	win.size = Vector2i(roundi(DEVICE_PT.x * s), roundi(DEVICE_PT.y * s))
	win.content_scale_factor = s
	win.position = usable.position + Vector2i(roundi(20.0 * screen_scale), roundi(40.0 * screen_scale))
	return s


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish(code: int, why: String) -> void:
	var verdict: String = "PASS" if code == 0 else ("FAIL" if code == 1 else "ERROR")
	print("PERF_6B_RESULT %s%s (Mac estimate)" % [verdict, "" if why.is_empty() else " " + why])
	if _csv != null and _csv.is_open():
		_csv.close()
	get_tree().quit(code)


func _parse_args() -> void:
	for a: String in OS.get_cmdline_user_args():
		var clean: String = a.trim_prefix("--")
		var eq: int = clean.find("=")
		if eq >= 0:
			args[clean.substr(0, eq)] = clean.substr(eq + 1)
		else:
			args[clean] = "1"


func _arg(key: String, fallback: String) -> String:
	return args[key] if args.has(key) else fallback
