extends Node
## QA, Phase 5 (test-plan §9.3): the layout check for one iPhone size in a Mac window, at the device's point
## size and safe areas. The simulator can't render (D-044), so every number and capture here is a
## Mac estimate, never a device result. Windowed only: the headless renderer draws nothing, so a headless run
## stops at once with LAYOUT_ERROR and exit 2 (Phase 7, QA-P5-6).
## Lives under tests/ so the iOS export leaves it out. Not a test file (no test_ prefix); the gate only
## parses it (tests/layout/test_layout_capture_parses.gd). Run it with tools/qa/layout_matrix.sh: the SE 3 and
## the 17 Pro Max at 100% by default (D-109), any of the four sizes and three text sizes by flag.
##
##   Godot --path . res://tests/layout/layout_capture.tscn -- --device=iphone_17_pro --out=build/qa/layout/x
##     --fixture=res://tests/unit/ui/fixtures/at_peak.json   read by Session (DevFlags), the starter shown
##     --texts=1.0,1.5                                       text sizes (TypeScale.SCALES)
##     --views=main,counter,environment,inspect,settings,journal,held,lid_off
##     --scale=auto|1|2   window px per pt. auto = the screen's scale if the tallest window fits, else 1
##     --first-tap-repro=held|motion|stall|focus_out   QA-P6-27's repro: the boot's first sheet tap uses the
##                        old held tap (see _tap), with that event between the press and the release
##     --focus-cycle-before=<view>   QA-P6-29's repro: the app loses and regains focus before that view opens,
##                        as the Mac does when another window takes focus. Session resumes, and UiRoot applies
##                        the stored settings again. The text size follows the system's (D-128), so it isn't
##                        stored; the driver stores reduce motion, which a resume applies again
##
## For each text size and view it prints one LAYOUT line, a CHECK line per failed rule, saves a PNG, and
## ends with "LAYOUT_RESULT device=... views=N failed=K". Exit 0 when K is 0, 1 otherwise, 2 on bad args or a
## headless run.
## Each sheet tap prints a LAYOUT_TAP line: the button's signals, the longest frame in the tap and whether
## the sheet opened (QA-P6-27). A tap that opens nothing fails its view. There is no retry.
##
## Rules (ux-design §2, §15, D-043, D-062, test-plan §9.3):
##   main view: plate top = safe top + 8; bar bottom = H - (safe bottom + 8); gutters 16; bar 72 pt;
##              jar region >= 55% of H; the jar's rims inside the region.
##   a sheet:   band above a non-full sheet >= 160 pt (Sheet.JAR_BAND) and the jar inside it.
##   both:      every fully shown button >= 44 x 44, on screen, clear of the safe areas, hit areas apart;
##              every label's text fits (one-line width, or all wrapped lines shown).
##   info line (Phase 6A, D-086, D-091, D-092, ux §22, test-plan AC-38.15, AC-38.17): on the main screen T3's
##              `Hud.info_line` is shown, on screen and clear of the safe areas, inside the top plate, overlaps
##              no other HUD text or button, never wraps or trims, and its numbers are exactly the snapshot's
##              rounded place temperature and day_number, plus its weight unless the fit ladder dropped it.
##              The trend word shows exactly while the snapshot's temperature_trend isn't steady. When T3
##              exposes the ladder (info_ladder(), info_rung()), the shown rung is the first that fits. Over a
##              sheet it never covers the sheet's panel. Read through get() and call(), so the driver still
##              parses on a tree without the line, and a missing line fails the matrix, not the gate.
##              U5 (ux §26.3, ruling A of 2026-12-23, AC-50.6): B's chips show all three readings or none, each
##              chip whole inside the row and the plate; at 100% with a steady reading the weight shows.
##   hints (D-092, AC-38.16, U5): at 100% the hint is a line inside B's status strip, and every STATUS_*_HINT
##              and FORECAST_HINT with every WINDOW_* fits it on one line. At 125% and 150% the strip shows
##              the word only (ux §26.3), so the hint must be hidden.
##   held (Phase 6B, ux §23.4, architecture §15.5, test-plan AC-41.9): opened by Bus.jar_hold_requested(true)
##              and measured once the view says `held`. The hold bar replaces the action bar on its plate (bar
##              bottom, 72 pt, gutters 16), the top plate is tucked, the hold region runs from safe top + 8 to
##              the hold bar's top, the held jar is inside it, and the 5 buttons pass the button and label rules.
##   lid_off (Phase 6B, ux §23.6, AC-41.9): opened by Bus.lid_requested(true), measured once the view says
##              `off`. The "Put lid on" pill is 44 pt tall and at least 44 wide, right of center, 12 pt above
##              B's status strip (U5: the strip's top is Hud.bar_top()) or, with no strip, above the action bar
##              (1 pt slack), inside the gutter, and clear of the resting lid's hit rect.
##   Both read the 6B names through get() and call(), so the driver parses before t2-view's and t3-ui's code;
##   a missing name fails the view, not the gate. A control faded to alpha 0 counts as not shown.

const MAIN_SCENE: String = "res://src/main/main.tscn"
const SAVE_DIR: String = "user://qa_layout_saves"
const EPS: float = 0.5
## ux §8.1: a stacked tile (one a row) is at least 48 pt tall.
const STACKED_MIN: int = 48
## Equal widths in a tile row: a grid hands its leftover whole points to the first cells.
const ROW_WIDTH_TOL: float = 1.0 + EPS
const MIN_TARGET: float = 44.0
const REGION_FLOOR: float = 0.55
const RIM_SAMPLES: int = 32
## Size in pt, safe top, safe bottom (ux-design §2; sizes match the Xcode 27.2 simulator profiles).
const DEVICES: Dictionary[String, Array] = {
	"iphone_se_3": [Vector2i(375, 667), 20.0, 0.0],
	"iphone_17e": [Vector2i(390, 844), 47.0, 34.0],
	"iphone_17_pro": [Vector2i(402, 874), 62.0, 34.0],
	"iphone_17_pro_max": [Vector2i(440, 956), 62.0, 34.0],
}
## ux-design §2 "Stage budget" (T3, 5ef89e9): the jar region in pt at 100% and 150% text. Reported, not
## enforced; the 55% floor is the rule.
const UX_REGION: Dictionary[String, Vector2] = {
	"iphone_se_3": Vector2(415, 406), "iphone_17e": Vector2(531, 522), "iphone_17_pro_max": Vector2(628, 619),
}
const VIEWS: Array[String] = ["main", "counter", "environment", "inspect", "settings", "journal", "held", "lid_off",
	"held_coach"]
## 6D (D-115, ux §25.3): Feed opens the counter, not a sheet. The view taps Feed like the sheets, waits for
## UiRoot.hand_feeding(), measures CounterControls (ui.counter, read through get() and call()) and leaves with the
## flow's ✕. Every size: the live plate's top is safe top + 8, the bar's bottom is safe bottom + 8, and the free
## region starts 8 pt under the 3-line plate (ux §25.3's rule, from the real plate: plate_height(1) must be the live
## plate's height when it shows 1 line). At 100% text on the D-109 phones the region's bottom must be ux §25.3's
## [region top, region bottom] y. QA-P6-46 (decided 2026-12-19, option A): the table's first tops (125 and 167) came
## from a 64 pt plate estimate; the built 3-line plate is taller, so §25.3 takes the measured tops, 156 and 198
## (regions of 351 and 564 pt, over the 300 pt floor).
const COUNTER_VIEW: String = "counter"
const COUNTER_REGION: Dictionary[String, Vector2] = {
	"iphone_se_3": Vector2(156, 507), "iphone_17_pro_max": Vector2(198, 762),
}
const PLATE_REGION_GAP: float = 8.0
## QA-P6-46's framing (decided 2026-12-19; art 74c493b, T2's COUNTER_MIN_PT): the jar on its scale takes 40% of the
## free region but at least 160 pt, so art measured [the jar on its scale as % of the region, the highest prop's
## top y in pt] at 100% text, Mac estimates. "The jar on its scale" is the shape art and T2 fit (art §24.4): a
## 12-gon of the glass at its outer radius and height (no lid), on a 140 x 120 x 20 mm scale box under it, here
## projected through the live camera. The highest prop is the highest projected mesh vertex of the bowl, jug, spoon
## and bags. Both are asserted within the tolerances below once the view has HandFeedView.counter_share().
const COUNTER_FRAMING: Dictionary[String, Vector2] = {
	"iphone_se_3": Vector2(45.6, 206.0), "iphone_17_pro_max": Vector2(40.0, 302.5),
}
const FRAMING_SHARE_TOL_PCT: float = 1.0
const FRAMING_TOP_TOL_PT: float = 3.0
const COUNTER_PROPS: Array[StringName] = [&"bowl", &"jug", &"spoon", &"bag_white_bread", &"bag_whole_wheat",
	&"bag_rye", &"bag_spelt"]
## The scale's height (art §24.4; HandFeedView.SCALE_H_M).
const SCALE_H_M: float = 0.020
## The 6B views: opened through Bus, not a sheet (agreed with t3-ui, 2026-12-06). held_coach is the first lift
## with hold_coach_seen false (ux §23.7's HOLD_COACH_HELD, the director's ask). It runs last, so the other rows
## never see a coach.
const VIEWS_6B: Array[String] = ["held", "lid_off", "held_coach"]
## T3's HoldCoach: the held mark's key, its gap above the bar, and CoachMark's widest plate.
const HELD_COACH_KEY: StringName = &"HOLD_COACH_HELD"
const COACH_GAP: float = 12.0
const COACH_MAX_W: float = 280.0
## QA-P6-27: a sheet view waits for the sheet host to report its sheet open, for at most this long in wall
## time, instead of trusting the settle. The host opens a sheet in the same call as the button's `activated`,
## so this only bounds a slow frame.
const OPEN_WAIT_S: float = 2.0
## ux §23.6: the "Put lid on" pill's height and its gap above the bar.
const PILL_H: float = 44.0
const PILL_GAP: float = 12.0
## T3's hook names for the info line (agreed 2026-12-06): the node "InfoLine" as `Hud.info_line`, and
## `Hud.info_text()`, the line's shown text as one string.
const INFO_LINE_PROP: StringName = &"info_line"
## T3 b4a1157: with art's trend icons the line is an HBox, `Hud.info_row` (node "InfoLine"), holding InfoText,
## the TrendIcon and InfoTail. `Hud.info_widths()` gives each rung's on-screen width with the icon's box.
const INFO_ROW_PROP: StringName = &"info_row"
const INFO_WIDTHS_METHOD: StringName = &"info_widths"
const INFO_TEXT_METHOD: StringName = &"info_text"
## ux §22 fit ladder (asked of T3): every rung's text at the current snapshot, full first, and the index shown.
const INFO_LADDER_METHOD: StringName = &"info_ladder"
const INFO_RUNG_METHOD: StringName = &"info_rung"
## ux §22.1 (a02b835, OD-59): the fifth rung, index 4, keeps the trend icon and drops the word.
const ICON_ONLY_RUNG: int = 4
## D-091 (t1-core): StarterSnapshot.temperature_trend is &"warming", &"cooling" or &"steady".
const TREND_KEYS: Dictionary[StringName, StringName] = {
	&"warming": &"INFO_TREND_WARMING", &"cooling": &"INFO_TREND_COOLING",
}
const CSVS: Array[String] = ["res://src/i18n/en.csv", "res://src/i18n/pending_core.csv",
	"res://src/i18n/pending_view.csv", "res://src/i18n/pending_ui.csv"]

var args: Dictionary[String, String] = {}
var failures: int = 0
var views_done: int = 0
var _view_failures: int = 0
## QA-P6-27: the boot's taps. The first sheet tap is the one --first-tap-repro changes. _last_tap is the
## last LAYOUT_TAP line, added to a "did not open" failure. The slowest frame in any tap goes on LAYOUT_RESULT.
var _tapped_once: bool = false
var _last_tap: String = ""
var _taps: int = 0
var _taps_lost: int = 0
var _tap_frame_max_ms: float = 0.0
var _tap_frame_max_at: String = "none"
## WorldView turns window pixels into pt with the screen scale, so its framing is only right when the window
## runs at the screen's scale. At 1x on a 2x screen the jar checks are skipped and the LAYOUT line says so.
var framing_valid: bool = true
var session: GameSession = null
var _world: WorldView = null


func _ready() -> void:
	_parse_args()
	# Phase 7 (QA-P5-6): windowed only. Headless, the renderer draws nothing and Controls never lay out the same
	# way: the SE at 125% gave "buttons=0 labels=0" and a tap that "heard=nothing", false failures of a driver run
	# the wrong way, never of the game. Refuse at once, before any boot, so a headless run can't read as a result.
	if DisplayServer.get_name() == "headless":
		printerr("LAYOUT_ERROR headless: this driver needs a window (the headless renderer draws nothing, so its "
				+ "counts and taps mean nothing). Run tools/qa/layout_matrix.sh, which runs it windowed.")
		get_tree().quit(2)
		return
	var device: String = _arg("device", "")
	if not DEVICES.has(device):
		printerr("LAYOUT_ERROR unknown --device=%s (one of %s)" % [device, ", ".join(DEVICES.keys())])
		get_tree().quit(2)
		return
	var row: Array = DEVICES[device]
	var pt: Vector2i = row[0]
	var safe := Vector2(float(row[1]), float(row[2]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	session = get_node(^"/root/Session") as GameSession
	var clock := DebugClock.new(1.0)
	var cur_min: int = LocalDay.minute_of_day(clock.now_unix(), clock.local_utc_offset_s())
	clock.advance(float(posmod(13 * 60 - cur_min, 24 * 60) * 60))  # 13:00 local: the day palette
	# An empty path: load_settings() finds no file and keeps these. The two 6B coach marks (ux §23.7) are seen,
	# so the invite never covers the main view and the held view has no coach. Their fit is T3's test.
	var settings := SettingsStore.new("")
	settings.hold_invite_seen = true
	settings.hold_coach_seen = true
	session.setup(clock, SaveStore.new(SAVE_DIR), settings)
	ProjectSettings.set_setting("display/window/size/viewport_width", pt.x)
	ProjectSettings.set_setting("display/window/size/viewport_height", pt.y)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	var px_per_pt: float = _apply_window(pt)
	framing_valid = is_equal_approx(px_per_pt, DisplayServer.screen_get_scale()) \
			and DisplayServer.get_name() != "headless"
	var ui: UiRoot = main.get_node(^"UI/Root") as UiRoot
	var world: WorldView = main.get_node(^"World") as WorldView
	_world = world
	ui.set_insets_override(SafeInsets.make(safe.x, safe.y))
	# Reduce motion goes into the store first, as the settings sheet does: a resume (the Mac window losing and
	# regaining focus) applies the stored settings again (QA-P6-29). The text size isn't stored (D-128).
	ui.settings.reduce_motion = _arg("reduce-motion", "1") == "1"
	ui.set_reduce_motion(ui.settings.reduce_motion)
	# T3's launch cover (2490310) lifts at session_ready plus a 0.5 s reveal, or at its 3 s cap. Wait past
	# the cap so no branch measures or shoots it.
	await _settle(3.5)
	var out: String = _arg("out", "build/qa/layout")
	DirAccess.make_dir_recursive_absolute(out)
	print("LAYOUT_ENV device=%s pt=%dx%d px_per_pt=%.0f window_px=%s screen_scale=%.2f renderer=%s godot=%s (Mac estimate)" % [
		device, pt.x, pt.y, px_per_pt, str(DisplayServer.window_get_size()), DisplayServer.screen_get_scale(),
		world.renderer, Engine.get_version_info()["string"]])
	var shown: Vector2 = ui.get_global_rect().size
	if absf(shown.x - pt.x) > EPS or absf(shown.y - pt.y) > EPS:
		_fail("window", "UI is %s pt, expected %dx%d (window clamped by the screen?)" % [str(shown), pt.x, pt.y])
	for t: String in _arg("texts", "1.0,1.5").split(","):
		if _arg("set-text", "1") == "1":
			ui.set_text_scale(t.to_float())
		await _settle(0.6)
		for view: String in _arg("views", ",".join(VIEWS)).split(","):
			if not VIEWS.has(view):
				_fail("args", "unknown view %s" % view)
				continue
			if view == _arg("focus-cycle-before", ""):
				await _focus_cycle(ui)
			if view != "main":
				await _open(ui, view, px_per_pt)
			await _settle(float(_arg("settle", "0.8")))
			if view == COUNTER_VIEW:
				await _until_props_in()
			# Tag by the size the driver set, and fail if the UI no longer reports it (t2-view saw lines
			# tagged t100 with a 150% layout on the Pro Max).
			var want_text: float = t.to_float()
			_measure(device, pt, safe, want_text, view, ui, world)
			await _shoot("%s/%s_t%d_%s.png" % [out, device, roundi(want_text * 100.0), view])
			if VIEWS_6B.has(view):
				await _close_6b(view)
			elif view == COUNTER_VIEW:
				await _close_counter(ui)
			elif view != "main":
				ui.sheets.close_current()
				await _settle(0.5)
	print("LAYOUT_RESULT device=%s views=%d failed=%d taps=%d taps_lost=%d tap_frame_max_ms=%.0f at=%s (Mac estimate)" % [
		device, views_done, failures, _taps, _taps_lost, _tap_frame_max_ms, _tap_frame_max_at])
	# Free the game before quitting, so its tweens and sheets don't show up as resources leaked at exit.
	main.queue_free()
	for i: int in 3:
		await get_tree().process_frame
	get_tree().quit(0 if failures == 0 else 1)


## QA-P6-29's repro: the app-level focus pair the OS sends when another window takes focus and gives it back.
## Session treats FOCUS_IN as a resume (catch-up, then resumed), and UiRoot answers with apply_settings().
func _focus_cycle(ui: UiRoot) -> void:
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await get_tree().process_frame
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	for i: int in 3:
		await get_tree().process_frame
	print("LAYOUT_FOCUS_CYCLE done, text_scale now %.2f (Mac estimate)" % ui.text_scale)


## Opens a sheet the way a player does: a mouse press and release at the center of its HUD button
## (the settings gear for settings), in window pixels. --open=call uses UiRoot.open_sheet() instead.
## Then waits for the sheet host to report the sheet open (QA-P6-27) and prints a LAYOUT_TAP line with what
## the button heard. A tap that opens nothing isn't retried: _measure fails the view and quotes the line.
func _open(ui: UiRoot, view: String, px_per_pt: float) -> void:
	_last_tap = ""
	if VIEWS_6B.has(view):
		await _open_6b(view)
		return
	# T3b's 1a8cd4c (wave 3d): the reminder toggle shows on only once the offer is answered, so a fresh boot's
	# Settings hides the reminder time row. Answer it with the reminder on, as the player's tap would, so the
	# capture and the button and label rules include that row (the Mac has no notifications, so it reads as allowed).
	if view == "settings" and session != null:
		session.set_share_reminder(true)
	if _arg("open", "tap") == "call":
		if view == COUNTER_VIEW:
			ui.call(&"open_counter")
		else:
			ui.open_sheet(StringName(view))
		await _until_open(ui, view)
		return
	var target: Control = ui.hud.settings_button if view == "settings" else ui.hud.bar_button(
		&"feed" if view == COUNTER_VIEW else StringName(view))
	if target == null:
		_fail(view, "no HUD button opens %s" % view)
		return
	# What the button hears, in order. A tap that acted is "down,activated,pressed,up" (ActionBarButton's own
	# pressed handler, connected first, sends activated). A press the cursor's motion cancelled is "down,up",
	# and one a focus loss dropped is "down" (QA-P6-27). A long press would be "down,pressed,up".
	var heard: Array[String] = []
	var hooks: Dictionary[StringName, Callable] = {
		&"button_down": func() -> void: heard.append("down"),
		&"button_up": func() -> void: heard.append("up"),
		&"pressed": func() -> void: heard.append("pressed"),
		&"activated": func(_id: StringName) -> void: heard.append("activated"),
	}
	for sig: StringName in hooks:
		if target.has_signal(sig):
			target.connect(sig, hooks[sig])
	var tap: Dictionary = await _tap(target.get_global_rect().get_center() * px_per_pt)
	var opened: bool = await _until_open(ui, view)
	for sig: StringName in hooks:
		if target.has_signal(sig) and target.is_connected(sig, hooks[sig]):
			target.disconnect(sig, hooks[sig])
	var frames: Array[float] = tap["frames"]
	var worst: float = frames.max() if not frames.is_empty() else 0.0
	var where: String = "%s t%d %s" % [_arg("device", ""), roundi(ui.text_scale * 100.0), view]
	_taps += 1
	if not opened:
		_taps_lost += 1
	if worst > _tap_frame_max_ms:
		_tap_frame_max_ms = worst
		_tap_frame_max_at = where.replace(" ", "/")
	_last_tap = "LAYOUT_TAP %s shape=%s heard=%s frames_ms=[%s] longest=%.0f opened=%s current=%s" % [
		where, tap["shape"], ",".join(heard) if not heard.is_empty() else "nothing",
		",".join(frames.map(func(f: float) -> String: return "%.0f" % f)), worst, opened, ui.sheets.current_id()]
	print(_last_tap)


## One tap at `at` in window pixels. The press and the release are parsed in the same frame, so the GUI gets
## both in one input flush, then 2 frames pass. The OS's own events are flushed after them, so nothing can
## land between the two (QA-P6-27). The old tap held the press for 2 frames, and two OS events in that gap
## lose it: the real cursor moving (BaseButton marks the press as left the button, "down,up") or the window
## losing focus (the Viewport drops the press, "down"). A long frame doesn't: the engine caps a frame's delta
## at about 150 ms (QA's probe: 139 to 150 ms after stalls of 300, 700 and 2,000 ms), so 2 frames can't fill
## ActionBarButton's 500 ms long-press Timer.
## --first-tap-repro=held|motion|stall|focus_out puts the boot's first tap back to the old held shape, with
## that event in the gap: none, the cursor moving to the top of the window, a 700 ms frame, or a focus out
## and back in. Returns {"shape": String, "frames": Array[float]}, each frame's delta in ms.
func _tap(at: Vector2) -> Dictionary:
	var repro: String = _arg("first-tap-repro", "") if not _tapped_once else ""
	_tapped_once = true
	var frames: Array[float] = []
	_mouse_button(at, true)
	if repro != "":
		await get_tree().process_frame
		frames.append(get_process_delta_time() * 1000.0)
		if repro == "stall":
			OS.delay_msec(700)
		elif repro == "motion":
			var mv := InputEventMouseMotion.new()
			mv.position = Vector2(at.x, 4.0)
			mv.global_position = mv.position
			mv.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(mv)
		elif repro == "focus_out":
			get_window().notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			await get_tree().process_frame
			frames.append(get_process_delta_time() * 1000.0)
			get_window().notification(NOTIFICATION_WM_WINDOW_FOCUS_IN)
		await get_tree().process_frame
		frames.append(get_process_delta_time() * 1000.0)
	_mouse_button(at, false)
	for i: int in 2:
		await get_tree().process_frame
		frames.append(get_process_delta_time() * 1000.0)
	return {"shape": "atomic" if repro == "" else "held+%s" % repro, "frames": frames}


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = at
	ev.global_position = at
	Input.parse_input_event(ev)


## True once the sheet host reports `view` open, checked each frame for up to OPEN_WAIT_S of wall time.
func _until_open(ui: UiRoot, view: String) -> bool:
	var end_ms: int = Time.get_ticks_msec() + roundi(OPEN_WAIT_S * 1000.0)
	if view == COUNTER_VIEW:
		while not _counter_open(ui) and Time.get_ticks_msec() < end_ms:
			await get_tree().process_frame
		return _counter_open(ui)
	while ui.sheets.current_id() != StringName(view) and Time.get_ticks_msec() < end_ms:
		await get_tree().process_frame
	return ui.sheets.current_id() == StringName(view)


## Sizes the window to the device in pt. 2x when the tallest device fits the screen, else 1x (same layout in
## pt, a lower-resolution capture). Main already sized it from the project settings at the screen scale.
func _apply_window(pt: Vector2i) -> float:
	var win: Window = get_window()
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_scale: float = maxf(DisplayServer.screen_get_scale(screen), 1.0)
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var want: String = _arg("scale", "auto")
	var s: float = 1.0
	if want == "2":
		s = 2.0
	elif want == "auto":
		# The title bar is about 28 pt; keep 40 pt spare.
		s = screen_scale if float(956) * screen_scale + 40.0 * screen_scale <= float(usable.size.y) else 1.0
	win.size = Vector2i(roundi(pt.x * s), roundi(pt.y * s))
	win.content_scale_factor = s
	win.position = usable.position + Vector2i(roundi(20.0 * screen_scale), roundi(40.0 * screen_scale))
	return s


func _measure(device: String, pt: Vector2i, safe: Vector2, text: float, view: String, ui: UiRoot,
		world: WorldView) -> void:
	_view_failures = 0
	views_done += 1
	var tag: String = "%s t%d %s" % [device, roundi(text * 100.0), view]
	if _arg("set-text", "1") == "1" and absf(ui.text_scale - text) > 0.001:
		_fail(tag, "UiRoot.text_scale reads %.2f after the driver set %.2f" % [ui.text_scale, text])
	var h: float = float(pt.y)
	var w: float = float(pt.x)
	var region: Rect2 = ui.jar_region()
	var jar: Vector2 = _jar_extent_pt(world)
	var detail: String = ""
	var scope: Node = ui.hud
	if view == "main":
		var plate: Rect2 = ui.hud.top_plate.get_global_rect()
		var bar: Rect2 = ui.hud.action_bar.get_global_rect()
		_expect(tag, "plate top", plate.position.y, safe.x + 8.0)
		_expect(tag, "bar bottom", bar.end.y, h - (safe.y + 8.0))
		_expect(tag, "plate gutter left", plate.position.x, 16.0)
		_expect(tag, "plate gutter right", w - plate.end.x, 16.0)
		_expect(tag, "bar gutter left", bar.position.x, 16.0)
		_expect(tag, "bar gutter right", w - bar.end.x, 16.0)
		_expect(tag, "bar height", bar.size.y, Hud.BAR_HEIGHT)
		var share: float = region.size.y / h
		if share < REGION_FLOOR - 0.0005:
			_fail(tag, "jar region %.1f pt is %.1f%% of %d, under the 55%% floor" % [region.size.y, share * 100.0, pt.y])
		_check_jar_inside(tag, region, jar)
		var ux: String = "n/a"
		if UX_REGION.has(device):
			var ref: Vector2 = UX_REGION[device]
			ux = "%.0f" % (ref.x if text < 1.2 else (ref.y if text > 1.4 else -1.0))
		detail = "plate=[%.1f..%.1f] bar=[%.1f..%.1f] region=[%.1f..%.1f] %.1fpt %.1f%% ux_table=%s jar=[%.1f..%.1f] center_off=%.1f" % [
			plate.position.y, plate.end.y, bar.position.y, bar.end.y, region.position.y, region.end.y,
			region.size.y, share * 100.0, ux, jar.x, jar.y, (jar.x + jar.y) * 0.5 - region.get_center().y]
		detail += " " + _check_info_line(tag, ui, Rect2(Vector2.ZERO, Vector2(w, h)), safe)
		detail += " " + _check_hints(tag, ui)
	elif view == "held":
		detail = _measure_held(tag, ui, world, Vector2(w, h), safe, jar)
	elif view == "lid_off":
		detail = _measure_lid_off(tag, ui, world, Vector2(w, h), safe, text)
	elif view == "held_coach":
		detail = _measure_held_coach(tag, ui, Vector2(w, h), safe, jar)
	elif view == COUNTER_VIEW:
		var counter: Control = ui.get(&"counter") as Control
		if counter == null or not _counter_open(ui):
			_fail(tag, "the counter did not open%s" % ((". " + _last_tap) if _last_tap != "" else ""))
			_line(tag, "counter missing")
			return
		scope = counter
		detail = _measure_counter(tag, counter, device, Vector2(w, h), safe, text, region, jar)
	else:
		var s: Sheet = ui.sheets.sheet(StringName(view))
		if s == null or ui.sheets.current_id() != StringName(view):
			_fail(tag, "sheet %s did not open (current: %s)%s" % [view, ui.sheets.current_id(),
					(". " + _last_tap) if _last_tap != "" else ""])
			_line(tag, "sheet missing")
			return
		scope = s
		var kind: String = str(Sheet.Height.keys()[s.height_kind])
		var top: float = s.get_global_rect().position.y + s.open_top()
		# The panel the player sees. After the settle it must sit at open_top(), and the band the view frames
		# the jar in must end exactly there (t2-view saw a 160 pt band ending 206 pt above a sheet's top).
		var shown: float = s.panel.get_global_rect().position.y if s.panel != null else top
		if absf(shown - top) > EPS:
			_fail(tag, "the %s panel shows its top at %.1f pt, open_top() says %.1f" % [view, shown, top])
		if s.height_kind == Sheet.Height.FULL:
			detail = "sheet=%s top=%.1f band=covered" % [kind, top]
		else:
			if region.size.y < Sheet.JAR_BAND - EPS:
				_fail(tag, "jar band %.1f pt is under %.0f (D-062)" % [region.size.y, Sheet.JAR_BAND])
			if absf(region.end.y - shown) > EPS:
				_fail(tag, "the jar band ends at %.1f pt but the sheet's top is at %.1f: the view frames a stale band" % [
					region.end.y, shown])
			_check_jar_inside(tag, region, jar)
			detail = "sheet=%s top=%.1f band=[%.1f..%.1f] %.1fpt jar=[%.1f..%.1f]" % [kind, top, region.position.y,
				region.end.y, region.size.y, jar.x, jar.y]
		# The info line tucks with the HUD or stays clear of the panel; it never covers the sheet.
		var line: Control = _info_line(ui)
		if line != null and line.is_visible_in_tree() and s.panel != null \
				and line.get_global_rect().grow(-EPS).intersects(s.panel.get_global_rect()):
			_fail(tag, "the info line %s covers the %s panel %s" % [_rect(line.get_global_rect()), view,
				_rect(s.panel.get_global_rect())])
	var counts: Vector3i = _check_controls(tag, scope, Rect2(Vector2.ZERO, Vector2(w, h)), safe)
	_line(tag, "%s buttons=%d labels=%d smallest_button=%s%s" % [detail, counts.x, counts.y,
		"none" if counts.z < 0 else "%dpt" % counts.z, "" if framing_valid else " jar_checks=skipped(1x window)"])


## Returns (buttons checked, labels checked, smallest button side in pt or -1).
func _check_controls(tag: String, scope: Node, screen: Rect2, safe: Vector2) -> Vector3i:
	var buttons: Array[Control] = []
	var labels: int = 0
	var smallest: float = INF
	var safe_rect := Rect2(0.0, safe.x, screen.size.x, screen.size.y - safe.x - safe.y)
	for c: Control in _visible_controls(scope):
		var r: Rect2 = c.get_global_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var clip: Rect2 = _clip_rect(c, r)
		var fully_shown: bool = clip.size.x >= r.size.x - EPS and clip.size.y >= r.size.y - EPS
		if c is BaseButton and fully_shown:
			buttons.append(c)
			smallest = minf(smallest, minf(r.size.x, r.size.y))
			if r.size.x < MIN_TARGET - EPS or r.size.y < MIN_TARGET - EPS:
				_fail(tag, "button %s is %.1f x %.1f, under 44 x 44" % [_name(c), r.size.x, r.size.y])
			if not safe_rect.grow(EPS).encloses(r):
				_fail(tag, "button %s %s reaches into the safe area (%s)" % [_name(c), _rect(r), _rect(safe_rect)])
		if fully_shown and not screen.grow(EPS).encloses(r):
			_fail(tag, "%s %s runs off the %dx%d screen" % [_name(c), _rect(r), int(screen.size.x), int(screen.size.y)])
		var label: Label = c as Label
		if label != null and label.text != "":
			labels += 1
			_check_label(tag, label)
		var button: Button = c as Button
		if button != null and button.text != "":
			_check_button_text(tag, button)
		var tile: ChoiceTile = c as ChoiceTile
		if tile != null and tile.title_text != "":
			labels += 1
			_check_tile(tag, tile)
	_check_tile_rows(tag, scope)
	for i: int in buttons.size():
		for j: int in range(i + 1, buttons.size()):
			if buttons[i].is_ancestor_of(buttons[j]) or buttons[j].is_ancestor_of(buttons[i]):
				continue
			var a: Rect2 = buttons[i].get_global_rect().grow(-EPS)
			var b: Rect2 = buttons[j].get_global_rect().grow(-EPS)
			if a.intersects(b):
				_fail(tag, "hit areas %s and %s overlap" % [_name(buttons[i]), _name(buttons[j])])
	return Vector3i(buttons.size(), labels, -1 if smallest == INF else floori(smallest + 0.001))


## The part of `r` left after every clipping ancestor (scroll areas). Content scrolled out of view is not a
## layout failure, so only fully shown controls get the size and screen checks.
func _clip_rect(c: Control, r: Rect2) -> Rect2:
	var out: Rect2 = r
	var p: Node = c.get_parent()
	while p != null:
		var pc: Control = p as Control
		if pc != null and pc.clip_contents:
			out = out.intersection(pc.get_global_rect())
		p = p.get_parent()
	return out


func _check_label(tag: String, label: Label) -> void:
	var font: Font = label.get_theme_font(&"font")
	var fsize: int = label.get_theme_font_size(&"font_size")
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var tw: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		if tw > label.size.x + EPS:
			_fail(tag, "label %s '%s' is cut: %.1f pt of text in %.1f pt" % [_name(label), _short(label.text), tw,
				label.size.x])
	else:
		var lines: int = label.get_line_count()
		var shown: int = label.get_visible_line_count()
		if lines > shown:
			_fail(tag, "label %s '%s' shows %d of %d lines" % [_name(label), _short(label.text), shown, lines])
		# A wrapped label narrower than its longest word breaks inside words ("F e e d", one letter a line).
		var longest: float = 0.0
		for word: String in label.text.replace("\n", " ").split(" ", false):
			longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
		if longest > label.size.x + EPS:
			_fail(tag, "label %s '%s' breaks inside a word: longest word %.1f pt, label %.1f pt wide" % [
				_name(label), _short(label.text), longest, label.size.x])
	# Text drawn past the edge of the tile, chip or plate that holds it.
	var box: Control = _box_of(label)
	if box != null and not box.get_global_rect().grow(EPS).encloses(label.get_global_rect()):
		_fail(tag, "label %s '%s' %s spills out of %s %s" % [_name(label), _short(label.text),
			_rect(label.get_global_rect()), _name(box), _rect(box.get_global_rect())])


## The nearest button or panel around a label, the shape the player reads its text inside.
func _box_of(c: Control) -> Control:
	var p: Node = c.get_parent()
	while p != null:
		if p is BaseButton or p is PanelContainer:
			return p as Control
		if p is Sheet or p is UiRoot:
			return null
		p = p.get_parent()
	return null


func _check_button_text(tag: String, b: Button) -> void:
	var font: Font = b.get_theme_font(&"font")
	var fsize: int = b.get_theme_font_size(&"font_size")
	var box: StyleBox = b.get_theme_stylebox(&"normal")
	var tw: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var room: float = b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
	if b.icon != null and b.vertical_icon_alignment != VERTICAL_ALIGNMENT_TOP:
		room -= b.get_theme_constant(&"icon_max_width") + b.get_theme_constant(&"h_separation")
	if b.autowrap_mode == TextServer.AUTOWRAP_OFF and tw > room + EPS:
		_fail(tag, "button %s text '%s' is cut: %.1f pt in %.1f pt" % [_name(b), _short(b.text), tw, room])


## ux §8.1 and §13 (9307b38): a row of choice tiles or place cards that can't fit a word changes layout
## as a whole. Every tile or card in a group has the same width (within a point of rounding), so a short
## last row keeps the column width and is never stretched (ux §13). Every row of a ChoiceTile group holds
## the same number (never 2 + 1), and stacked tiles (one a row) are at least STACKED_MIN pt tall. The
## place grid may end on a short row (ux §13: 3 cards 2 across, 5 cards 3 across).
func _check_tile_rows(tag: String, scope: Node) -> void:
	var groups: Dictionary[Node, Array] = {}
	for c: Control in _visible_controls(scope):
		var card: ChoiceButton = c as ChoiceButton
		if not (c is ChoiceTile or (card != null and card.style == ChoiceButton.Style.CARD)):
			continue
		var r: Rect2 = c.get_global_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var parent: Node = c.get_parent()
		if not groups.has(parent):
			groups[parent] = []
		groups[parent].append(c)
	for parent: Node in groups:
		var tiles: Array = groups[parent]
		if tiles.size() < 2:
			continue
		var rows: Dictionary[int, Array] = {}
		for t: Control in tiles:
			var y: int = roundi(t.get_global_rect().position.y)
			if not rows.has(y):
				rows[y] = []
			rows[y].append(t)
		var w0: float = (tiles[0] as Control).size.x
		for t: Control in tiles:
			if absf(t.size.x - w0) > ROW_WIDTH_TOL:
				_fail(tag, "tiles of %s differ in width (%.1f and %.1f pt): a short row is stretched or a row is uneven" % [
					_name(parent), w0, t.size.x])
				break
		var counts: PackedInt32Array = PackedInt32Array()
		for y: int in rows:
			counts.append(rows[y].size())
			if not (rows[y][0] is ChoiceTile):
				continue
			if rows[y].size() == 1 and (rows[y][0] as Control).size.y < STACKED_MIN - EPS:
				_fail(tag, "stacked tile %s is %.1f pt tall, under %d" % [_name(rows[y][0] as Node),
					(rows[y][0] as Control).size.y, STACKED_MIN])
		for n: int in counts:
			if (tiles[0] is ChoiceTile) and n != counts[0]:
				_fail(tag, "%s rows hold %s tiles: every row must hold the same number" % [_name(parent),
					str(Array(counts))])
				break


## A ChoiceTile draws its own text: it must fit the tile's width (no word breaks) and its height.
func _check_tile(tag: String, tile: ChoiceTile) -> void:
	if not tile.text_fits():
		_fail(tag, "tile %s '%s' text doesn't fit its width (longest word %.1f pt, tile %.1f pt)" % [_name(tile),
			_short(tile.title_text), tile.longest_word_width(), tile.size.x])
	var need: float = tile.content_height(tile.size.x)
	if need > tile.size.y + EPS:
		_fail(tag, "tile %s '%s' needs %.1f pt of height, has %.1f: text is cut" % [_name(tile),
			_short(tile.title_text), need, tile.size.y])


func _check_jar_inside(tag: String, region: Rect2, jar: Vector2) -> void:
	if not framing_valid:
		return
	if jar.x < region.position.y - EPS or jar.y > region.end.y + EPS:
		_fail(tag, "jar [%.1f..%.1f] leaves the region [%.1f..%.1f]" % [jar.x, jar.y, region.position.y, region.end.y])


## T3's info line, or null on a tree without it.
func _info_line(ui: UiRoot) -> Control:
	var row: Control = ui.hud.get(INFO_ROW_PROP) as Control
	return row if row != null else ui.hud.get(INFO_LINE_PROP) as Control


## The line's Labels: the line itself, or every Label in the row (InfoText and InfoTail).
func _info_labels(line: Control) -> Array[Label]:
	var out: Array[Label] = []
	if line is Label:
		out.append(line as Label)
	for c: Node in line.get_children():
		if c is Label:
			out.append(c as Label)
	return out


## The shown line's width measured from the nodes on screen, independent of T3's own measure: each visible
## Label's text in its font, each other visible child's width, and the row's separations.
func _shown_width(line: Control) -> float:
	if line is Label:
		var l: Label = line as Label
		return l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			l.get_theme_font_size(&"font_size")).x
	var w: float = 0.0
	var shown: int = 0
	for c: Node in line.get_children():
		var ctl: Control = c as Control
		if ctl == null or not ctl.visible:
			continue
		var l: Label = ctl as Label
		if l != null:
			if l.text.is_empty():
				continue
			w += l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				l.get_theme_font_size(&"font_size")).x
		else:
			w += maxf(ctl.size.x, ctl.get_combined_minimum_size().x)
		shown += 1
	return w + float(maxi(shown - 1, 0) * line.get_theme_constant(&"separation"))


## The line's shown text: `Hud.info_text()` when T3 provides it, else the line's own Label text.
func _info_text(ui: UiRoot, line: Control) -> String:
	if ui.hud.has_method(INFO_TEXT_METHOD):
		return str(ui.hud.call(INFO_TEXT_METHOD))
	var label: Label = line as Label
	return label.text if label != null else ""


## Phase 6A (D-086, AC-38.17): the info line on the main screen. Returns the LAYOUT line's fragment.
func _check_info_line(tag: String, ui: UiRoot, screen: Rect2, safe: Vector2) -> String:
	var line: Control = _info_line(ui)
	if line == null:
		_fail(tag, "no info line on the main screen (Hud.%s, D-086)" % INFO_LINE_PROP)
		return "info=missing"
	if not line.is_visible_in_tree():
		_fail(tag, "the info line is hidden on the main screen (D-086)")
		return "info=hidden"
	var r: Rect2 = line.get_global_rect()
	var safe_rect := Rect2(0.0, safe.x, screen.size.x, screen.size.y - safe.x - safe.y)
	if not safe_rect.grow(EPS).encloses(r):
		_fail(tag, "the info line %s leaves the screen or reaches into a safe area %s" % [_rect(r), _rect(safe_rect)])
	var plate: Control = ui.hud.top_plate
	if plate.is_ancestor_of(line) and not plate.get_global_rect().grow(EPS).encloses(r):
		_fail(tag, "the info line %s spills out of the top plate %s" % [_rect(r), _rect(plate.get_global_rect())])
	var min_w: float = line.get_combined_minimum_size().x
	if min_w > r.size.x + EPS:
		_fail(tag, "the info line is %.1f pt wide, under its minimum %.1f: its parts overflow" % [r.size.x, min_w])
	# No other HUD text or button may sit on it (the plate rows, the pill, the gear, the bar).
	for c: Control in _visible_controls(ui.hud):
		if c == line or line.is_ancestor_of(c) or c.is_ancestor_of(line):
			continue
		var label: Label = c as Label
		if not (c is BaseButton or (label != null and label.text != "")):
			continue
		var cr: Rect2 = c.get_global_rect()
		if cr.size.x > 0.0 and cr.size.y > 0.0 and cr.grow(-EPS).intersects(r.grow(-EPS)):
			_fail(tag, "the info line %s overlaps %s %s" % [_rect(r), _name(c), _rect(cr)])
	for label: Label in _info_labels(line):
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF or label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			_fail(tag, "the info line's %s may wrap or trim (autowrap %d, overrun %d): ux §22 says never" % [
				label.name, label.autowrap_mode, label.text_overrun_behavior])
	var text: String = _info_text(ui, line)
	# ux §22.1 (a02b835): rung index 4 shows the trend by its icon only (a 5-digit day while trending).
	var icon_only: bool = ui.hud.has_method(INFO_RUNG_METHOD) and int(ui.hud.call(INFO_RUNG_METHOD)) >= ICON_ONLY_RUNG
	var weight_shown: bool = _check_info_numbers(tag, text, icon_only)
	var rung: String = _check_info_rung(tag, ui, line, text, weight_shown)
	var chips: String = _check_info_chips(tag, ui, line)
	# Ruling A (2026-12-23, D-086's "always know"): at 100% with a steady reading the weight always shows.
	var steady: bool = str(session.get_snapshot().get(&"temperature_trend")) == "steady"
	if absf(ui.text_scale - 1.0) < 0.001 and steady and not weight_shown:
		_fail(tag, "at 100%% with a steady reading the weight must show (ruling A, AC-50.6): '%s'" % _short(text))
	return "info=[%.1f..%.1f] %.1fx%.1fpt rung=%s chips=%s \"%s\"" % [r.position.y, r.end.y, r.size.x, r.size.y,
		rung, chips, text.replace("\n", " / ")]


## U5 (ux §26.3, AC-50.6): B's chips (Hud.info_chips) show all three readings or none. Each shown chip's labels
## never wrap or trim, their text fits, and the chip sits whole inside the row (which clips) and the top plate.
## Returns the count shown, or "n/a" on a tree without the chips.
func _check_info_chips(tag: String, ui: UiRoot, line: Control) -> String:
	var row: Control = ui.hud.get(&"info_chips") as Control
	if row == null:
		return "n/a"
	var shown: Array[Control] = []
	for c: Node in row.get_children():
		var chip: Control = c as Control
		if chip != null and chip.is_visible_in_tree() and chip.modulate.a > 0.0:
			shown.append(chip)
	if not row.is_visible_in_tree():
		shown.clear()
	if shown.size() != 0 and shown.size() != 3:
		_fail(tag, "%d chips show: B's chips are all three readings or none (ruling A, AC-50.6)" % shown.size())
	var line_r: Rect2 = line.get_global_rect().grow(EPS)
	var plate_r: Rect2 = ui.hud.top_plate.get_global_rect().grow(EPS)
	for chip: Control in shown:
		var cr: Rect2 = chip.get_global_rect()
		if not line_r.encloses(cr):
			_fail(tag, "chip %s %s is cut by the readings row %s" % [_name(chip), _rect(cr), _rect(line.get_global_rect())])
		if not plate_r.encloses(cr):
			_fail(tag, "chip %s %s spills out of the top plate" % [_name(chip), _rect(cr)])
		for c: Control in _visible_controls(chip):
			var l: Label = c as Label
			if l == null or l.text.is_empty():
				continue
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
				_fail(tag, "chip label %s '%s' may wrap or trim (autowrap %d, overrun %d)" % [_name(l), l.text,
					l.autowrap_mode, l.text_overrun_behavior])
	return str(shown.size())


## The line's numbers are exactly the snapshot's rounded place temperature and day_number (D-090), plus
## its rounded weight unless the ladder dropped it (ux §22). The temperature carries its degree sign, and
## the trend word shows exactly while temperature_trend isn't steady (D-091). Returns whether the weight
## shows. On the icon-only rung the word is gone and the icon node carries the trend, so the word isn't
## required there. Read through get(), so the driver parses on a tree without T1's p6a_readings.
func _check_info_numbers(tag: String, text: String, icon_only: bool = false) -> bool:
	var snap: StarterSnapshot = session.get_snapshot()
	var temp: Variant = snap.get(&"temperature_c")
	var mass: Variant = snap.get(&"mass_g")
	var day: Variant = snap.get(&"day_number")
	var trend: Variant = snap.get(&"temperature_trend")
	if temp == null or mass == null or day == null:
		_fail(tag, "the snapshot has no info line readings (T1 p6a_readings: temperature_c, mass_g, day_number)")
		return false
	if not text.contains("°"):
		_fail(tag, "the info line '%s' shows no degree sign: the temperature needs its unit, not a color" % _short(text))
	var got: Array[int] = []
	for m: RegExMatch in RegEx.create_from_string("[0-9]+").search_all(text):
		got.append(m.get_string().to_int())
	var left: Array[int] = got.duplicate()
	for want: int in [roundi(float(temp)), int(day)]:
		if left.has(want):
			left.erase(want)
		else:
			_fail(tag, "the info line '%s' lacks %d (numbers %s; temperature_c %.2f, day_number %d)" % [
				_short(text), want, str(got), float(temp), int(day)])
	var weight_shown: bool = left.has(roundi(float(mass)))
	if weight_shown:
		left.erase(roundi(float(mass)))
	if not left.is_empty():
		_fail(tag, "the info line '%s' shows numbers the snapshot doesn't explain: %s (mass_g %.2f; never temp_c)" % [
			_short(text), str(left), float(mass)])
	if trend == null:
		_fail(tag, "the snapshot has no temperature_trend (D-091, T1)")
	else:
		for t: StringName in TREND_KEYS:
			# Rung 4 uses the short word (INFO_TREND_*_SHORT, narrative aceb105); either form counts.
			var words: Array[String] = []
			for key: StringName in [TREND_KEYS[t], StringName(String(TREND_KEYS[t]) + "_SHORT")]:
				var word: String = String(TranslationServer.translate(key))
				if word != String(key):
					words.append(word)
			if words.is_empty():
				continue
			var shown: bool = false
			for word: String in words:
				shown = shown or text.contains(word)
			var want_shown: bool = StringName(str(trend)) == t
			if icon_only and want_shown:
				continue
			if shown != want_shown:
				_fail(tag, "the info line '%s' %s the trend word %s while temperature_trend is %s (D-091)" % [
					_short(text), "lacks" if want_shown else "shows", str(words), str(trend)])
	return weight_shown


## ux §22's fit ladder: full, then without the weight, then temperature (with trend) and day, then the same
## with the short trend word, then (a 5-digit day while trending) the trend icon without a word. With T3's info_ladder() and info_rung(), the shown rung is the first whose text
## fits the line's room, and every earlier rung doesn't fit. Without them, only the weight drop is logged.
func _check_info_rung(tag: String, ui: UiRoot, line: Control, text: String, weight_shown: bool) -> String:
	if not (ui.hud.has_method(INFO_LADDER_METHOD) and ui.hud.has_method(INFO_RUNG_METHOD)):
		return "?(weight %s)" % ("shown" if weight_shown else "dropped")
	var ladder: PackedStringArray = ui.hud.call(INFO_LADDER_METHOD)
	var rung: int = int(ui.hud.call(INFO_RUNG_METHOD))
	if rung < 0 or rung >= ladder.size():
		_fail(tag, "info_rung() %d is outside info_ladder()'s %d rungs" % [rung, ladder.size()])
		return str(rung)
	if ladder[rung] != text:
		_fail(tag, "info_text() '%s' isn't rung %d of info_ladder() '%s'" % [_short(text), rung, _short(ladder[rung])])
	var labels: Array[Label] = _info_labels(line)
	if labels.is_empty():
		return str(rung)
	var label: Label = labels[0]
	var font: Font = label.get_theme_font(&"font")
	var fsize: int = label.get_theme_font_size(&"font_size")
	var block: Control = ui.hud.get(&"name_block") as Control
	var room: float = block.size.x if block != null and line is not Label else _room(label)
	# With the icon, T3's info_widths() is each rung's width including the icon's box; text alone undercounts.
	var widths: PackedFloat32Array = PackedFloat32Array()
	if ui.hud.has_method(INFO_WIDTHS_METHOD):
		widths = ui.hud.call(INFO_WIDTHS_METHOD)
		if widths.size() != ladder.size():
			_fail(tag, "info_widths() has %d rungs, info_ladder() %d" % [widths.size(), ladder.size()])
			widths = PackedFloat32Array()
	var shown_w: float = _shown_width(line)
	if shown_w > room + EPS:
		_fail(tag, "the info line on screen is %.1f pt, over its %.1f pt (measured from the nodes)" % [shown_w, room])
	if not widths.is_empty() and absf(widths[rung] - shown_w) > 1.0:
		_fail(tag, "info_widths()[%d] is %.1f pt, but the nodes on screen measure %.1f pt" % [rung, widths[rung], shown_w])
	for i: int in rung + 1:
		var w: float = widths[i] if not widths.is_empty() else font.get_string_size(ladder[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		if i < rung and w <= room + EPS:
			_fail(tag, "the info line dropped to rung %d, but rung %d '%s' fits (%.1f of %.1f pt)" % [rung, i,
				_short(ladder[i]), w, room])
		if i == rung and w > room + EPS:
			_fail(tag, "the info line's rung %d '%s' doesn't fit (%.1f of %.1f pt)" % [rung, _short(ladder[i]), w, room])
	return str(rung)


## D-092: every hint the plate can show fits one line in the live hint label, so the plate never grows a
## row and the jar region keeps its 55% floor. U5 (ux §26.3): the hint is a line in B's status strip at 100%,
## laid out to the strip's text column, and at 125% and 150% the strip shows the word only, so the hint must be
## hidden there and the fit check is skipped. Returns the LAYOUT line's fragment.
func _check_hints(tag: String, ui: UiRoot) -> String:
	var hint: Label = ui.hud.hint_label
	if hint == null:
		return "hints=n/a"
	var strip: Control = ui.hud.get(&"status_pill") as Control
	var in_strip: bool = strip != null and strip.get(&"strip") == true and strip.is_ancestor_of(hint)
	var seen: bool = hint.is_visible_in_tree() and hint.modulate.a > 0.0 and hint.text != ""
	if in_strip and ui.text_scale > 1.0 + 0.001:
		if seen:
			_fail(tag, "the hint '%s' shows at %d%% text: the strip shows the word only there (ux §26.3)" % [
				_short(hint.text), roundi(ui.text_scale * 100.0)])
		return "hints=hidden(word only)"
	if in_strip:
		if not seen:
			_fail(tag, "the strip shows no hint at 100%% text (ux §26.3; text '%s')" % _short(hint.text))
		elif not strip.get_global_rect().grow(EPS).encloses(hint.get_global_rect()):
			_fail(tag, "the hint %s spills out of the strip %s" % [_rect(hint.get_global_rect()),
				_rect(strip.get_global_rect())])
	var font: Font = hint.get_theme_font(&"font")
	var fsize: int = hint.get_theme_font_size(&"font_size")
	# In the strip the hint is placed by hand in the text column, so its own width is the room.
	var room: float = hint.size.x if in_strip else _room(hint)
	var texts: Dictionary[String, String] = {}
	for k: String in _catalog_keys():
		if k.begins_with("STATUS_") and k.ends_with("_HINT"):
			texts[k] = String(TranslationServer.translate(StringName(k)))
		elif k.begins_with("WINDOW_"):
			texts["FORECAST_HINT+" + k] = session.format_text(&"FORECAST_HINT", {"window": k})
	var widest: float = 0.0
	var over: int = 0
	for id: String in texts:
		var w: float = font.get_string_size(texts[id], HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		widest = maxf(widest, w)
		if w > room + EPS:
			over += 1
			_fail(tag, "hint %s '%s' needs %.1f pt, the hint has %.1f: it would wrap or be cut (D-092)" % [id,
				_short(texts[id]), w, room])
	return "hints=%d%s widest=%.1f/%.1fpt over=%d" % [texts.size(), "(strip)" if in_strip else "", widest, room, over]


## The width a one-line label can use: its own when it fills its row, else its parent's (a label sized to
## its text says nothing about the room a longer text would get).
func _room(label: Label) -> float:
	var holder: Control = label.get_parent_control()
	if holder != null and (label.size_flags_horizontal & Control.SIZE_FILL) == 0:
		return holder.size.x
	return label.size.x


## Every key in the catalog and the pending CSVs, once each.
func _catalog_keys() -> PackedStringArray:
	var out := PackedStringArray()
	for path: String in CSVS:
		if not FileAccess.file_exists(path):
			continue
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var header: bool = true
		while not f.eof_reached():
			var row: PackedStringArray = f.get_csv_line()
			if header:
				header = false
				continue
			var key: String = row[0].strip_edges() if row.size() > 0 else ""
			if key != "" and not out.has(key):
				out.append(key)
	return out


## Top and bottom of the jar on screen in pt: the glass rims plus any visible cover.
func _jar_extent_pt(world: WorldView) -> Vector2:
	var cam: Camera3D = world.rig.camera
	var xf: Transform3D = world.jar.global_transform
	var pts: Array[Vector3] = []
	for i: int in range(RIM_SAMPLES):
		var a: float = TAU * float(i) / float(RIM_SAMPLES)
		var p := Vector3(sin(a) * JarGeometry.OUTER_RADIUS_M, 0.0, cos(a) * JarGeometry.OUTER_RADIUS_M)
		pts.append(xf * p)
		pts.append(xf * (p + Vector3(0.0, JarGeometry.HEIGHT_M, 0.0)))
	for cover: MeshInstance3D in world.jar.covers.values():
		if cover.is_visible_in_tree():
			var box: AABB = cover.global_transform * cover.get_aabb()
			for k: int in range(8):
				pts.append(box.get_endpoint(k))
	var lo: float = INF
	var hi: float = -INF
	for p: Vector3 in pts:
		var sp: Vector2 = cam.unproject_position(p)
		lo = minf(lo, sp.y)
		hi = maxf(hi, sp.y)
	return Vector2(lo, hi)


# ------------------------------------------------------------------ the 6B views (AC-41.9)

## The view's hold or lid state, or "" when t2-view's names aren't there.
## Waits (up to 3 s) until the counter's props have finished sliding in (HandFeedView.phase() past "entry").
func _until_props_in() -> void:
	var hf: Object = _world.get(&"hand_feed") as Object if _world != null else null
	if hf == null or not hf.has_method(&"phase"):
		return
	var end_ms: int = Time.get_ticks_msec() + 3000
	while StringName(hf.call(&"phase")) == &"entry" and Time.get_ticks_msec() < end_ms:
		await get_tree().process_frame
	await _settle(0.2)


func _counter_open(ui: UiRoot) -> bool:
	return ui.has_method(&"hand_feeding") and bool(ui.call(&"hand_feeding"))


## ux §25.3 at the counter view: the jar inside the free region, which the view frames (ui.jar_region()); at 100%
## on the SE and the Pro Max, the region, the live plate's top (safe top + 8) and the bar's bottom (safe bottom
## + 8) where the fixed geometry puts them.
func _measure_counter(tag: String, counter: Control, device: String, screen: Vector2, safe: Vector2, text: float,
		region: Rect2, jar: Vector2) -> String:
	var free: Rect2 = counter.call(&"free_region")
	var plate: Control = counter.get(&"plate") as Control
	var bar: Control = counter.get(&"bar") as Control
	if absf(region.position.y - free.position.y) > EPS or absf(region.end.y - free.end.y) > EPS:
		_fail(tag, "the view frames %s but the counter's free region is %s" % [_rect(region), _rect(free)])
	_check_jar_inside(tag, free, jar)
	if plate != null and plate.is_visible_in_tree():
		var plate_top: float = plate.get_global_rect().position.y
		_expect(tag, "live plate top", plate_top, safe.x + 8.0)
		var one: float = float(counter.call(&"plate_height", 1))
		var note: Control = plate.get(&"note_label") as Control
		if note == null or not note.visible or String(note.get(&"text")).is_empty():
			_expect(tag, "the 1-line plate's height (plate_height(1))", plate.size.y, one)
		_expect(tag, "free region top (8 pt under the 3-line plate)", free.position.y,
			plate_top + float(counter.call(&"plate_height", 3)) + PLATE_REGION_GAP)
	else:
		_fail(tag, "the live plate is not shown")
	if bar != null and bar.is_visible_in_tree():
		_expect(tag, "counter bar bottom", bar.get_global_rect().end.y, screen.y - (safe.y + 8.0))
	else:
		_fail(tag, "the counter bar is not shown")
	if absf(text - 1.0) < 0.001 and COUNTER_REGION.has(device):
		var want: Vector2 = COUNTER_REGION[device]
		_expect(tag, "free region top (ux §25.3, QA-P6-46)", free.position.y, want.x)
		_expect(tag, "free region bottom", free.end.y, want.y)
	var framing: String = _check_counter_framing(tag, device, text, free)
	return "free=[%.1f..%.1f] %.1fpt jar=[%.1f..%.1f] jar_share=%.1f%% %s plate=%s bar=%s" % [free.position.y,
		free.end.y, free.size.y, jar.x, jar.y, (jar.y - jar.x) / maxf(free.size.y, 1.0) * 100.0, framing,
		_rect(plate.get_global_rect()) if plate != null else "none", _rect(bar.get_global_rect()) if bar != null else "none"]


## QA-P6-46's framing at the counter view: the jar on its scale's share of the free region and the highest prop's
## top, against art's numbers (COUNTER_FRAMING) at 100% text on the D-109 phones. Returns the detail for the line.
## Before T2's COUNTER_MIN_PT (no HandFeedView.counter_share()) it only reports.
func _check_counter_framing(tag: String, device: String, text: float, free: Rect2) -> String:
	var hf: Object = _world.get(&"hand_feed") as Object if _world != null else null
	var props: Node3D = hf.get(&"props") as Node3D if hf != null else null
	if props == null:
		return "framing=n/a"
	var cam: Camera3D = _world.rig.camera
	var base: Vector3 = _world.jar.global_transform.origin
	var pts: Array[Vector3] = []
	for i: int in 12:
		var a: float = TAU * float(i) / 12.0
		var ring := Vector3(cos(a) * JarGeometry.OUTER_RADIUS_M, 0.0, sin(a) * JarGeometry.OUTER_RADIUS_M)
		pts.append(base + ring)
		pts.append(base + ring + Vector3(0.0, JarGeometry.HEIGHT_M, 0.0))
	for x: float in [-0.07, 0.07]:
		for z: float in [-0.06, 0.06]:
			pts.append(base + Vector3(x, -SCALE_H_M, z))
			pts.append(base + Vector3(x, 0.0, z))
	var lo: float = INF
	var hi: float = -INF
	for q: Vector3 in pts:
		var sp: Vector2 = cam.unproject_position(q)
		lo = minf(lo, sp.y)
		hi = maxf(hi, sp.y)
	var share: float = (hi - lo) / maxf(free.size.y, 1.0) * 100.0
	var top: float = INF
	var top_id: StringName = &""
	# The prop ids' node names, from the view itself (HandFeedView.PROP_IDS, the map prop_rect() reads).
	var nodes: Dictionary = (hf.get_script() as Script).get_script_constant_map().get("PROP_IDS", {})
	for id: StringName in COUNTER_PROPS:
		if not nodes.has(id):
			continue
		var y: float = _mesh_top(cam, HandFeedProps.find(props, StringName(nodes[id])) as MeshInstance3D)
		if y < top:
			top = y
			top_id = id
	var detail: String = "jar_on_scale=[%.1f..%.1f] %.1fpt share=%.1f%% top_prop=%s@%.1f" % [lo, hi, hi - lo, share,
		top_id, top]
	if absf(text - 1.0) > 0.001 or not COUNTER_FRAMING.has(device) or not hf.has_method(&"counter_share"):
		return detail
	var want: Vector2 = COUNTER_FRAMING[device]
	if absf(share - want.x) > FRAMING_SHARE_TOL_PCT:
		_fail(tag, "the jar on its scale is %.1f%% of the free region, art measured %.1f%% (QA-P6-46, 160 pt floor)" % [
			share, want.x])
	if top == INF or absf(top - want.y) > FRAMING_TOP_TOL_PT:
		_fail(tag, "the highest prop (%s) tops at y %.1f, art measured %.1f (QA-P6-46)" % [top_id, top, want.y])
	return detail


## The highest projected vertex of a visible prop's mesh, in pt (INF when hidden or missing).
func _mesh_top(cam: Camera3D, mi: MeshInstance3D) -> float:
	if mi == null or not mi.is_visible_in_tree() or mi.mesh == null:
		return INF
	var top: float = INF
	var xf: Transform3D = mi.global_transform
	for k: int in mi.mesh.get_surface_count():
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
		for v: Vector3 in verts:
			top = minf(top, cam.unproject_position(xf * v).y)
	return top


## Leaves the counter with its ✕ (nothing was done, so it ends `canceled` with no toast) and waits for it to close.
func _close_counter(ui: UiRoot) -> void:
	var flow: Object = (ui.call(&"hand_feed_flow") as Object) if ui.has_method(&"hand_feed_flow") else null
	if flow != null:
		flow.call(&"cancel")
	var t_end: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < t_end and _counter_open(ui):
		await get_tree().process_frame
	await _settle(0.5)


func _state_6b(view: String) -> StringName:
	var part: Object = _world.get(&"lid" if view == "lid_off" else &"hold") as Object
	return StringName(part.get(&"state")) if part != null else &""


func _bus_emit(sig: StringName, arg: bool) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(sig):
		bus.emit_signal(sig, arg)


## Lifts the jar or takes the lid off the way the hold bar's and the pill's buttons do, and waits up to 4 s
## for the view to say so.
func _open_6b(view: String) -> void:
	var lid: bool = view == "lid_off"
	if view == "held_coach":
		_settings().hold_coach_seen = false
	var want: StringName = &"off" if lid else &"held"
	_bus_emit(&"lid_requested" if lid else &"jar_hold_requested", true)
	var t_end: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < t_end and _state_6b(view) != want:
		await get_tree().process_frame


func _close_6b(view: String) -> void:
	var lid: bool = view == "lid_off"
	var want: StringName = &"on" if lid else &"on_counter"
	_bus_emit(&"lid_requested" if lid else &"jar_hold_requested", false)
	var t_end: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < t_end and _state_6b(view) != want:
		await get_tree().process_frame
	await _settle(0.5)
	if view == "held_coach":
		_settings().hold_coach_seen = true


func _settings() -> SettingsStore:
	return session.get_settings()


## True when `c` is drawn: visible in the tree and not faded out anywhere above it.
func _seen(c: CanvasItem) -> bool:
	if c == null or not c.is_visible_in_tree():
		return false
	var n: Node = c
	while n != null:
		var ci: CanvasItem = n as CanvasItem
		if ci != null and ci.modulate.a <= 0.01:
			return false
		n = n.get_parent()
	return true


func _measure_held(tag: String, ui: UiRoot, world: WorldView, screen: Vector2, safe: Vector2, jar: Vector2) -> String:
	var state: StringName = _state_6b("held")
	if state != &"held":
		_fail(tag, "the jar never got to held (state %s; WorldView.hold missing?)" % ("none" if state == &"" else state))
		return "hold=%s" % state
	# ux §23.4: the hold bar sits on the action bar's own 72 pt plate, which stays. Only the five actions
	# (Hud.action_slots) fade out.
	var r: Rect2 = ui.hud.action_bar.get_global_rect()
	_expect(tag, "plate bottom", r.end.y, screen.y - (safe.y + 8.0))
	_expect(tag, "plate height", r.size.y, Hud.BAR_HEIGHT)
	_expect(tag, "plate gutter left", r.position.x, 16.0)
	_expect(tag, "plate gutter right", screen.x - r.end.x, 16.0)
	var bar: Control = ui.hud.get(&"hold_bar") as Control
	if bar == null or not _seen(bar):
		_fail(tag, "the hold bar isn't shown (Hud.hold_bar %s)" % ("missing" if bar == null else "hidden"))
		return "hold_bar=missing"
	var slots: CanvasItem = ui.hud.get(&"action_slots") as CanvasItem
	if slots == null:
		_fail(tag, "Hud.action_slots is missing")
	elif _seen(slots):
		_fail(tag, "the five actions still show under the hold bar")
	var tucked: Variant = ui.hud.call(&"is_tucked") if ui.hud.has_method(&"is_tucked") else null
	if typeof(tucked) == TYPE_BOOL and not bool(tucked):
		_fail(tag, "the top plate isn't tucked while held (ux §23.1)")
	var buttons: PackedStringArray = PackedStringArray()
	for id: StringName in [&"turn_left", &"zoom_out", &"put_back", &"zoom_in", &"turn_right"]:
		var b: Control = bar.call(&"button", id) as Control if bar.has_method(&"button") else null
		if b == null or not _seen(b):
			_fail(tag, "hold bar button %s isn't shown" % id)
			continue
		var br: Rect2 = b.get_global_rect()
		if not r.grow(EPS).encloses(br):
			_fail(tag, "hold bar button %s %s sticks out of the plate %s" % [id, _rect(br), _rect(r)])
		if br.size.x < MIN_TARGET - EPS or br.size.y < MIN_TARGET - EPS:
			_fail(tag, "hold bar button %s is %.1fx%.1f pt, under 44" % [id, br.size.x, br.size.y])
		buttons.append("%s=%.0fx%.0f" % [id, br.size.x, br.size.y])
	var region: Rect2 = ui.jar_region()
	if ui.has_method(&"hold_region"):
		region = ui.call(&"hold_region")
	else:
		_fail(tag, "UiRoot.hold_region() is missing")
	_expect(tag, "hold region top", region.position.y, safe.x + 8.0)
	_expect(tag, "hold region bottom", region.end.y, r.position.y)
	_check_jar_inside(tag, region, jar)
	return "plate=[%.1f..%.1f] region=[%.1f..%.1f] %.1fpt jar=[%.1f..%.1f] %s" % [r.position.y, r.end.y,
		region.position.y, region.end.y, region.size.y, jar.x, jar.y, " ".join(buttons)]


func _measure_lid_off(tag: String, ui: UiRoot, world: WorldView, screen: Vector2, safe: Vector2,
		text: float) -> String:
	var state: StringName = _state_6b("lid_off")
	if state != &"off":
		_fail(tag, "the lid never got to off (state %s; WorldView.lid missing?)" % ("none" if state == &"" else state))
		return "lid=%s" % state
	var bar: Rect2 = ui.hud.action_bar.get_global_rect()
	_expect(tag, "bar bottom", bar.end.y, screen.y - (safe.y + 8.0))
	_expect(tag, "bar height", bar.size.y, Hud.BAR_HEIGHT)
	var pill: Control = ui.hud.get(&"lid_pill") as Control
	if pill == null or not _seen(pill):
		_fail(tag, "the Put lid on pill isn't shown (Hud.lid_pill %s)" % ("missing" if pill == null else "hidden"))
		return "pill=missing"
	var r: Rect2 = pill.get_global_rect()
	# 44 pt at 100% text. At 125% and 150% it grows to fit its label (T3), never below 44.
	if text < 1.1:
		_expect(tag, "pill height", r.size.y, PILL_H)
	elif r.size.y < PILL_H - EPS:
		_fail(tag, "the pill is %.1f pt tall at %d%% text, under 44" % [r.size.y, roundi(text * 100.0)])
	if r.size.x < MIN_TARGET - EPS:
		_fail(tag, "the pill is %.1f pt wide, under 44" % r.size.x)
	# U5: with B's status strip on screen the pill sits 12 pt above the strip, whose top is Hud.bar_top().
	var base: float = bar.position.y
	var under: String = "bar"
	var strip: Control = ui.hud.get(&"status_pill") as Control
	var strip_box: Control = ui.hud.get(&"status_strip") as Control
	if strip != null and strip_box != null and strip.get(&"strip") == true and _seen(strip_box) and _seen(strip):
		base = strip.get_global_rect().position.y
		under = "strip"
		if ui.hud.has_method(&"bar_top"):
			var top: float = float(ui.hud.call(&"bar_top"))
			if absf(top - base) > 1.0 + EPS:
				_fail(tag, "Hud.bar_top() is %.1f, but the strip's top is %.1f" % [top, base])
		else:
			_fail(tag, "Hud.bar_top() is missing")
	if absf(base - r.end.y - PILL_GAP) > 1.0 + EPS:
		_fail(tag, "the pill ends %.1f pt above the %s, expected %.0f" % [base - r.end.y, under, PILL_GAP])
	_expect(tag, "pill gutter right", screen.x - r.end.x, 16.0)
	if r.position.x < 16.0 - EPS:
		_fail(tag, "the pill %s reaches into the left gutter" % _rect(r))
	var rest: Rect2 = Rect2()
	if world.has_method(&"lid_rest_hit_rect"):
		rest = world.call(&"lid_rest_hit_rect")
		if rest.has_area() and rest.intersects(r.grow(-EPS)):
			_fail(tag, "the pill %s covers the resting lid's hit rect %s" % [_rect(r), _rect(rest)])
	else:
		_fail(tag, "WorldView.lid_rest_hit_rect() is missing")
	return "pill=%s above_%s=%.1f lid_rest=%s" % [_rect(r), under, base - r.end.y, _rect(rest)]


## ux §23.7: the first lift shows HOLD_COACH_HELD above the hold bar, pointing at Put back, with its text. It sits
## inside the free region (safe top + 8 down to 12 pt above the bar's plate) and inside the 16 pt gutters, covers
## no hold bar button, and shows its whole message. Reported, not enforced: how much of the held jar it covers.
func _measure_held_coach(tag: String, ui: UiRoot, screen: Vector2, safe: Vector2, jar: Vector2) -> String:
	var state: StringName = _state_6b("held_coach")
	if state != &"held":
		_fail(tag, "the jar never got to held (state %s)" % ("none" if state == &"" else state))
		return "hold=%s" % state
	var hc: Object = ui.get(&"hold_coach") as Object
	if hc == null:
		_fail(tag, "UiRoot.hold_coach is missing")
		return "coach=missing"
	var key: StringName = StringName(hc.get(&"shown_key"))
	if key != HELD_COACH_KEY:
		_fail(tag, "the held coach didn't show on a first lift with hold_coach_seen false (shown_key %s)" % key)
		return "coach=%s" % key
	var coach: Control = hc.get(&"coach") as Control
	if coach == null or not _seen(coach):
		_fail(tag, "the held coach's mark isn't drawn")
		return "coach=hidden"
	var r: Rect2 = coach.get_global_rect()
	var plate: Rect2 = ui.hud.action_bar.get_global_rect()
	if r.position.y < safe.x + 8.0 - EPS:
		_fail(tag, "the coach %s starts above the free region (top %.1f, safe top + 8 is %.1f)" % [_rect(r),
			r.position.y, safe.x + 8.0])
	if r.end.y > plate.position.y - COACH_GAP + EPS:
		_fail(tag, "the coach %s reaches within 12 pt of the hold bar (bar top %.1f)" % [_rect(r), plate.position.y])
	if r.size.x > COACH_MAX_W + EPS or r.position.x < 16.0 - EPS or r.end.x > screen.x - 16.0 + EPS:
		_fail(tag, "the coach %s breaks the 280 pt width or the 16 pt gutters" % _rect(r))
	var bar: Object = ui.hud.get(&"hold_bar") as Object
	var put_back: Control = bar.call(&"button", &"put_back") as Control if bar != null else null
	for id: StringName in [&"turn_left", &"zoom_out", &"put_back", &"zoom_in", &"turn_right"]:
		var b: Control = bar.call(&"button", id) as Control if bar != null else null
		if b != null and r.intersects(b.get_global_rect().grow(-EPS)):
			_fail(tag, "the coach %s covers hold bar button %s" % [_rect(r), id])
	var point_at: float = NAN
	if put_back != null:
		var target: float = put_back.get_global_rect().get_center().x
		point_at = r.position.x + float(coach.get(&"pointer_x"))
		if absf(point_at - target) > 1.0 + EPS:
			_fail(tag, "the coach points at x %.1f, Put back's center is %.1f" % [point_at, target])
	var label: Label = coach.get(&"label") as Label
	var lines: int = 0
	if label == null or not _seen(label):
		_fail(tag, "the coach has no visible label (an empty card)")
	elif label.text != tr(HELD_COACH_KEY):
		_fail(tag, "the coach reads %s, expected the text of %s" % [label.text.c_escape(), HELD_COACH_KEY])
	else:
		lines = label.get_line_count()
		if label.get_visible_line_count() < lines:
			_fail(tag, "the coach shows %d of its %d lines" % [label.get_visible_line_count(), lines])
	var cover: float = 0.0
	if jar.y > jar.x:
		cover = clampf((minf(r.end.y, jar.y) - maxf(r.position.y, jar.x)) / (jar.y - jar.x), 0.0, 1.0)
	return "coach=%s lines=%d points_at=%.1f covers_jar_height=%.0f%%" % [_rect(r), lines, point_at, cover * 100.0]


func _shoot(path: String) -> void:
	# Headless (a smoke run of the control checks only): nothing is drawn, so frame_post_draw never comes.
	if DisplayServer.get_name() == "headless":
		print("SHOT skipped (headless) %s" % path)
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(path)
	print("SHOT %s %dx%d err=%s" % [path, img.get_width(), img.get_height(), error_string(err)])


func _settle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	for i: int in range(3):
		await get_tree().process_frame


func _expect(tag: String, what: String, got: float, want: float) -> void:
	if absf(got - want) > EPS:
		_fail(tag, "%s is %.1f, expected %.1f" % [what, got, want])


func _fail(tag: String, msg: String) -> void:
	failures += 1
	_view_failures += 1
	print("CHECK FAIL %s: %s" % [tag, msg])


func _line(tag: String, detail: String) -> void:
	print("LAYOUT %s %s %s" % [tag, "PASS" if _view_failures == 0 else "FAIL(%d)" % _view_failures, detail])


func _visible_controls(node: Node) -> Array[Control]:
	var out: Array[Control] = []
	_collect(node, out)
	return out


func _collect(node: Node, out: Array[Control]) -> void:
	var c: Control = node as Control
	if c != null:
		# Faded out (a crossfade's far end, the action bar under the hold bar) is not shown.
		if not c.is_visible_in_tree() or c.modulate.a <= 0.01:
			return
		out.append(c)
	for child: Node in node.get_children():
		_collect(child, out)


static func _name(c: Node) -> String:
	return "%s/%s" % [c.get_parent().name, c.name] if c.get_parent() != null else String(c.name)


static func _rect(r: Rect2) -> String:
	return "[%.0f,%.0f %.0fx%.0f]" % [r.position.x, r.position.y, r.size.x, r.size.y]


static func _short(s: String) -> String:
	var one: String = s.replace("\n", " ")
	return one if one.length() <= 32 else one.substr(0, 31) + "..."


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
