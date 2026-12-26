extends Node
## Art, Phase 9 (D-139): the App Store pictures and the preview video's takes, from the real game. It boots main.tscn
## on a save that make_saves.gd played with real actions, then does what a player does: real touches through Input on
## the jar, the bags, the jug, the spoon and the buttons. It never sets a look, a light, a color or a layout: only
## the window's size, the 3D scale and the MSAA go up (the same game on a good phone). Every picture is a Mac
## estimate of the look, never a device measurement.
## Windowed only (the headless renderer draws nothing). Lives under tests/ so the iOS export leaves it out. Not a
## test file (no test_ prefix). art/store/build.sh runs it for every shot; see art/store/README.md.
##
##   Godot --path . res://tests/promo/promo_capture.tscn -- --shot=hero --saves=<dir> --out=<dir>
##   Godot --path . --write-movie <dir>/f.png --fixed-fps 30 res://tests/promo/promo_capture.tscn -- --shot=v_hero
##     --saves=<dir> --width=886 --height=1590 --safe=20,0
##
## --shot     one of the names in _shots()
## --width, --height   the window in pixels, borderless, so macOS doesn't clamp it. Default 1320 x 2868, the
##            iPhone 17 Pro Max's own pixels (440 x 956 pt at 3x)
## --safe     the safe areas in pt, top,bottom. Default 62,34, the iPhone 17 Pro Max's
## --scale3d  the viewport's 3D scale, default 1.5 (the phone runs 0.75)

const MAIN_SCENE: String = "res://src/main/main.tscn"
const PT_W: float = 440.0
## The iPhone 17 Pro Max's safe areas in pt (tests/layout/layout_capture.gd's row).
const SAFE_DEFAULT: String = "62,34"
const WAIT_MAX_S: float = 40.0

var args: Dictionary[String, String] = {}
var clock: PromoClock
var session: GameSession
var settings: SettingsStore
var main: Node
var world: WorldView
var ui: UiRoot
var bus: Node
var frame: int = 0
var draft: JarDraft = null
var _t: float = 0.0
var _touches: Dictionary[int, Vector2] = {}
var _movie: bool = false
## The iPhone's texture files, held so the resource cache keeps them (see _phone_textures()).
var _textures: Array[Texture2D] = []


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_movie = OS.has_feature("movie")
	process_priority = -100
	bus = get_node(^"/root/Bus")
	bus.connect(&"time_lapse_started", _mark.bind("lapse"))
	bus.connect(&"time_lapse_finished", _mark.bind("lapse_end"))
	bus.connect(&"feed_draft_changed", func(d: JarDraft, _v: VisualParams) -> void: draft = d)
	_run.call_deferred()


func _process(delta: float) -> void:
	frame += 1
	_t += delta
	if clock != null:
		clock.add(delta)


func _run() -> void:
	var shot: String = _arg("shot", "")
	var shots: Dictionary[String, Callable] = _shots()
	if DisplayServer.get_name() == "headless" or not shots.has(shot):
		printerr("PROMO_ERROR needs a window and --shot=%s" % "|".join(shots.keys()))
		get_tree().quit(2)
		return
	await shots[shot].call()
	print("PROMO done %s at %.2f s, frame %d" % [shot, _t, frame])
	main.queue_free()
	for i: int in 3:
		await get_tree().process_frame
	get_tree().quit()


func _shots() -> Dictionary[String, Callable]:
	return {
		"hero": _hero,
		"pour": _pour,
		"rising": _rising,
		"bubbles": _bubbles,
		"place": _place,
		"share": _share,
		"signs": _signs,
		"v_hero": _v_hero,
		"v_feed": _v_feed,
		"v_rise": _v_rise,
		"v_hold": _v_hold,
		"v_place": _v_place,
		"v_share": _v_share,
		"v_end": _v_end,
	}


# ------------------------------------------------------------------ stills

func _hero() -> void:
	await _boot("peak_morning")
	await _wait(1.0)
	await _shoot("hero")


## A real pour of water into the open jar, after pouring some starter out and adding white bread flour.
func _pour() -> void:
	await _boot("before_feed")
	await _open_counter()
	await _lid(true)
	await _pour_out(95.0)
	await _hold_on(&"bag_white_bread", func() -> bool: return draft.flour_total_g() >= 94.0)
	await _wait(1.2)
	_press(0, world.prop_rect(&"jug").get_center())
	for g: int in [15, 30, 45, 60, 75] as Array[int]:
		await _until(func() -> bool: return draft.water_g >= float(g))
		await _shoot("pour_%d" % g)
	_release(0)


## The same day's rise, hours after the feed, at a few times on the clock.
func _rising() -> void:
	await _boot(_arg("save", "rising_1440"))
	await _wait(1.0)
	await _shoot(_arg("save", "rising_1440"))


## The jar in hand, zoomed in step by step with the + button.
func _bubbles() -> void:
	await _boot(_arg("save", "peak_morning"))
	await _hold_jar()
	await _shoot("held_1")
	for i: int in 5:
		bus.emit_signal(&"jar_hold_nudge", &"zoom_in")
		await _wait(0.8)
		await _shoot("held_%d_zoom_%.2f" % [i + 2, world.rig.zoom])


## A sign explained: a smell, with the game's own words for what it is and what it means.
func _signs() -> void:
	await _boot(_arg("save", "rising_1440"))
	await _wait(0.5)
	# The first smell of the visit also brings up the game's news, over the lid. Let both pass, then smell again.
	await _tap(ui.hud.bar_button(&"smell"))
	await _until(func() -> bool: return ui.card.is_shown())
	await _quiet()
	if ui.card.is_shown():
		ui.card.dismiss(true)
	await _until(func() -> bool: return not ui.card.is_shown() and not ui.card.is_animating())
	await _wait(0.5)
	await _tap(ui.hud.bar_button(&"smell"))
	await _until(func() -> bool: return ui.card.is_shown())
	await _wait(0.8)
	var why: Button = ui.card.find_child("ShowMeaning", true, false) as Button
	if why != null and why.is_visible_in_tree():
		await _tap(why)
		await _wait(0.6)
	await _shoot("smell_%s" % _arg("save", "rising_1440"))


## Another place, and the place choice open over it.
func _place() -> void:
	await _boot(_arg("save", "sill_evening"))
	var tag: String = _arg("save", "sill_evening")
	for to: String in _arg("to", "window_sill").split(","):
		if String(session.get_snapshot().location) != to:
			await _tap(ui.hud.bar_button(&"environment"))
			await _wait(1.0)
			await _tap(ui.place_sheet.cards[StringName(to)])
			await _wait(2.5)
			ui.sheets.close_current()
			await _wait(1.5)
		await _shoot("place_%s_%s" % [tag, to])
		await _tap(ui.hud.bar_button(&"environment"))
		await _wait(1.5)
		await _shoot("place_%s_%s_sheet" % [tag, to])
		ui.sheets.close_current()
		await _wait(1.0)


## The share preview with its card, from the plate's Share button.
func _share() -> void:
	await _boot(_arg("save", "peak_morning"))
	await _wait(0.5)
	await _tap(ui.hud.share_button)
	await _wait(3.0)
	await _shoot("share")


# ------------------------------------------------------------------ video takes (cut.py cuts at the marks)

## A finger turns the jar slowly on the counter.
func _v_hero() -> void:
	await _boot("peak_morning")
	await _turn_slowly("turn", -300.0, 4.0)


## A whole feed by hand: lid off, some starter out, water, flour, stirred, lid on.
func _v_feed() -> void:
	await _boot("before_feed")
	await _open_counter()
	await _wait(0.6)
	_mark("lid_off")
	await _lid(true)
	_mark("pour_out")
	await _pour_out(95.0)
	_mark("water")
	await _hold_on(&"jug", func() -> bool: return draft.water_g >= 94.0)
	await _wait(1.2)
	_mark("flour")
	await _hold_on(&"bag_white_bread", func() -> bool: return draft.flour_total_g() >= 94.0)
	await _wait(1.0)
	_mark("stir")
	await _stir()
	_mark("stirred")
	await _wait(1.4)
	_mark("lid_on")
	await _lid(false)
	await _wait(3.5)


## The game's own time-lapse, played because the player comes back 6 h 10 min after the feed.
func _v_rise() -> void:
	await _boot("just_fed", 22200)
	await _until(func() -> bool: return ui.card.is_shown())
	_mark("card")
	await _wait(1.0)


## A double tap lifts the jar, a finger turns it, two fingers zoom in, and it turns on past the bubbles.
func _v_hold() -> void:
	await _boot("peak_morning")
	await _wait(0.5)
	var c: Vector2 = world.jar_hit_rect().get_center()
	_mark("lift")
	for i: int in 2:
		_press(0, c)
		await _wait(0.07)
		_release(0)
		await _wait(0.1)
	await _until(func() -> bool: return world.hold.state == &"held")
	_mark("held")
	_press(0, c + Vector2(150.0, 0.0))
	await _slide(0, c + Vector2(-150.0, 0.0), 0.9)
	_release(0)
	await _wait(0.1)
	_mark("zoom")
	_press(0, c + Vector2(-30.0, 40.0))
	_press(1, c + Vector2(30.0, -40.0))
	_slide(0, c + Vector2(-78.0, 104.0), 1.3)
	await _slide(1, c + Vector2(78.0, -104.0), 1.3)
	_release(1)
	_release(0)
	await _wait(0.1)
	_mark("zoomed")
	_press(0, c + Vector2(120.0, 0.0))
	await _slide(0, c + Vector2(-120.0, 0.0), 2.4)
	_release(0)
	await _wait(0.6)


## The place choice in the evening: from the counter to the window sill.
func _v_place() -> void:
	await _boot("sill_evening")
	await _tap(ui.hud.bar_button(&"environment"))
	await _wait(0.8)
	await _tap(ui.place_sheet.cards[&"counter"])
	await _wait(2.0)
	ui.sheets.close_current()
	await _wait(1.5)
	_mark("open")
	await _tap(ui.hud.bar_button(&"environment"))
	await _wait(1.1)
	_mark("choose")
	await _tap(ui.place_sheet.cards[&"window_sill"])
	await _wait(1.0)
	_mark("done")
	ui.sheets.close_current()
	await _wait(1.2)
	await _turn_slowly("turn", 90.0, 4.0)


## The share card, from the plate's Share button.
func _v_share() -> void:
	await _boot("peak_morning")
	await _wait(0.5)
	_mark("tap")
	await _tap(ui.hud.share_button)
	await _wait(4.0)


## The last look: the jar on the window sill in the morning.
func _v_end() -> void:
	await _boot("sill_morning")
	await _turn_slowly("turn", 130.0, 6.0)


func _turn_slowly(mark: String, by_pt: float, secs: float) -> void:
	var c: Vector2 = world.jar_hit_rect().get_center()
	_press(0, c - Vector2(by_pt * 0.5, 0.0))
	await _wait(0.1)
	_mark(mark)
	await _slide(0, c + Vector2(by_pt * 0.5, 0.0), secs)
	_release(0)
	await _wait(0.5)


# ------------------------------------------------------------------ what a player does

func _open_counter() -> void:
	await _tap(ui.hud.bar_button(&"feed"))
	await _until(func() -> bool: return world.hand_feed.active and not world.hand_feed.is_animating() and draft != null)
	await _wait(0.4)


func _lid(off: bool) -> void:
	bus.emit_signal(&"lid_requested", off)
	if off:
		await _until(func() -> bool: return world.hand_feed.lid_off)
	await _wait(0.5)


## Tips the jar toward the bowl and holds it there until `keep_g` is left.
func _pour_out(keep_g: float) -> void:
	var c: Vector2 = world.jar_hit_rect().get_center()
	var to: Vector2 = (world.prop_rect(&"bowl").get_center() - c).normalized()
	_press(0, c)
	await _slide(0, c + to * 90.0, 0.4)
	await _until(func() -> bool: return draft.total_g() <= keep_g)
	_release(0)
	await _until(func() -> bool: return world.hand_feed.tip_deg() <= 0.01)
	await _wait(0.5)


## Holds a finger on a prop until `done`.
func _hold_on(id: StringName, done: Callable) -> void:
	_press(0, world.prop_rect(id).get_center())
	await _until(done)
	_release(0)


## Round and round with the spoon until nothing is loose, as a finger circles on the glass.
func _stir() -> void:
	var c: Vector2 = world.prop_rect(&"spoon").get_center()
	_press(0, c)
	var a: float = 0.0
	var start: float = _t
	while draft.loose_g() > 0.0 and _t - start < 14.0:
		await get_tree().process_frame
		a += TAU * get_process_delta_time() / 0.75
		_drag(0, c + Vector2(cos(a) - 1.0, sin(a)) * 40.0)
	_release(0)


## Lifts the jar into the hand, as the double tap does.
func _hold_jar() -> void:
	bus.emit_signal(&"jar_hold_requested", true)
	await _until(func() -> bool: return world.hold.state == &"held")
	await _wait(1.0)


# ------------------------------------------------------------------ boot

## Starts the real game on a copy of a promo save, `away_s` seconds after it was made (0: no return flow).
func _boot(save_id: String, away_s: int = 0) -> void:
	var from: String = _arg("saves", "").path_join(save_id)
	var dir: String = _arg("saves", "").path_join("run")
	DirAccess.make_dir_recursive_absolute(dir)
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	for f: String in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), dir.path_join(f))
	var at: int = FileAccess.get_file_as_string(from.path_join("at_unix.txt")).to_int()
	clock = PromoClock.new(at + away_s)
	session = get_node(^"/root/Session") as GameSession
	# A player of three weeks: the coach marks, the first visits and the offers are behind them.
	settings = SettingsStore.new("")
	settings.hold_invite_seen = true
	settings.hold_coach_seen = true
	settings.share_offer_seen = true
	settings.alert_offer = SettingsStore.ALERT_OFFER_DONE
	settings.counter_visits = 40
	settings.routine_note_unix = at
	session.setup(clock, SaveStore.new(dir), settings)
	_phone_textures("res://assets")
	main = (load(MAIN_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(main)
	world = main.get_node(^"World") as WorldView
	ui = main.get_node(^"UI/Root") as UiRoot
	if _movie:
		ui.skip_pill.visibility_changed.connect(_stretch_lapse_wait)
	_size_window()
	var safe: PackedStringArray = _arg("safe", SAFE_DEFAULT).split(",")
	ui.set_insets_override(SafeInsets.make(float(safe[0]), float(safe[1])))
	var ms: Callable = func() -> int: return int(_t * 1000.0)
	world.rig.now_ms = ms
	world.hand_feed.now_ms = ms
	ui.hand_flow.now_ms = ms
	# The launch cover's own lift, then the camera's first framing.
	await _wait(4.0)
	var snap: StarterSnapshot = session.get_snapshot()
	print("PROMO textures: %d in the iPhone's format" % _textures.size())
	print("PROMO boot %s: day %d, %s at %s, %.0f g, rise %.2f, %s local, window %s, viewport %s, pt %s, 3D scale %.2f, msaa %d" % [
		save_id, snap.day_number, snap.state, snap.location, Sim.jar_g(session.get_starter()), session.get_starter().rise,
		Time.get_time_string_from_unix_time(clock.now_unix()), str(DisplayServer.window_get_size()),
		str(get_viewport().get_texture().get_size()), str(get_viewport().get_visible_rect().size),
		get_viewport().scaling_3d_scale, get_viewport().msaa_3d])


## The UI waits at most 12 s of real time for the time-lapse, and a movie records slower than it plays, so the wait
## would end mid-rise, which a player never sees. The Skip pill shows right before the UI works out that limit:
## the limit gets 20 times longer for this one frame, and nothing else does.
func _stretch_lapse_wait() -> void:
	if not ui.skip_pill.visible:
		return
	UiMotion.time_scale = 20.0
	await get_tree().process_frame
	UiMotion.time_scale = 1.0


## Godot keeps two files of every compressed texture: ETC2 for the iPhone and S3TC for the Mac. The S3TC one has a
## dot pattern the phone never shows (neighbor noise on the kitchen wall: source 0.23, ETC2 0.37, S3TC 2.93 of 255),
## so the pictures use the phone's files. Apple's GPUs read both.
func _phone_textures(dir: String) -> void:
	for d: String in DirAccess.get_directories_at(dir):
		_phone_textures(dir.path_join(d))
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".import"):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(dir.path_join(f)) != OK or not cfg.has_section_key("remap", "path.etc2"):
			continue
		if str(cfg.get_value("remap", "type", "")) != "CompressedTexture2D":
			continue
		var t := CompressedTexture2D.new()
		if t.load(str(cfg.get_value("remap", "path.etc2"))) == OK:
			t.take_over_path(dir.path_join(f.trim_suffix(".import")))
			_textures.append(t)


## The phone's pixels in a borderless window (a titled one is clamped to the screen), and more samples per pixel.
func _size_window() -> void:
	var px := Vector2i(int(_arg("width", "1320")), int(_arg("height", "2868")))
	var win: Window = get_window()
	win.borderless = true
	win.unresizable = true
	win.size = px
	win.position = DisplayServer.screen_get_position(DisplayServer.window_get_current_screen())
	win.content_scale_factor = float(px.x) / PT_W
	# World turns the window's pixels into pt with the screen's scale; this window has the phone's.
	world.screen_h_pt = float(px.y) / win.content_scale_factor
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = float(_arg("scale3d", "1.5"))
	vp.msaa_3d = Viewport.MSAA_4X


# ------------------------------------------------------------------ helpers

func _arg(key: String, fallback: String) -> String:
	return args[key] if args.has(key) else fallback


## A moment for cut.py: the movie writer saves one picture per frame, so the frame number is the film's.
func _mark(what: String) -> void:
	print("PROMO_MARK %s %d" % [what, Engine.get_process_frames()])


func _shoot(file: String) -> void:
	await RenderingServer.frame_post_draw
	if ui.toast.is_shown():
		push_error("PROMO a passing message is in %s" % file)
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var dir: String = _arg("out", "res://build/promo/shots")
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join(file + ".png")
	img.save_png(path)
	print("PROMO shot %s %dx%d, state %s, rise %.2f, zoom %.2f" % [path, img.get_width(), img.get_height(),
		session.get_snapshot().state, session.get_starter().rise, world.rig.zoom])


## Waits until nothing is queued or showing at the top for 2 s.
func _quiet() -> void:
	var since: float = _t
	while _t - since < 2.0:
		if ui.toast.is_shown() or ui.toast.is_animating() or not ui.presenter.queue.is_empty():
			since = _t
		Engine.max_fps = 0
		await get_tree().process_frame


## Waits in frame time, so a movie's seconds are the film's own.
func _wait(secs: float) -> void:
	var end: float = _t + secs
	while _t < end:
		Engine.max_fps = 0
		await get_tree().process_frame


func _until(done: Callable, secs: float = WAIT_MAX_S) -> bool:
	var end: float = _t + secs
	while not bool(done.call()):
		if _t > end:
			push_error("PROMO timed out")
			return false
		Engine.max_fps = 0
		await get_tree().process_frame
	return true


## A button's own press and release, at its center, like a fingertip.
func _tap(c: Control) -> void:
	_press(0, c.get_global_rect().get_center())
	await _wait(0.07)
	_release(0)
	await get_tree().process_frame


## Touches in viewport units (pt here), sent as the phone sends them.
func _press(i: int, p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.pressed = true
	e.position = p * get_window().content_scale_factor
	_touches[i] = p
	Input.parse_input_event(e)


func _drag(i: int, p: Vector2) -> void:
	var k: float = get_window().content_scale_factor
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p * k
	e.relative = (p - _touches[i]) * k
	e.screen_relative = e.relative
	_touches[i] = p
	Input.parse_input_event(e)


## A smooth drag to `to` over `secs`, easing in and out like a hand.
func _slide(i: int, to: Vector2, secs: float) -> void:
	var from: Vector2 = _touches[i]
	var start: float = _t
	while _t - start < secs:
		await get_tree().process_frame
		_drag(i, from.lerp(to, smoothstep(0.0, 1.0, minf((_t - start) / secs, 1.0))))


func _release(i: int) -> void:
	if not _touches.has(i):
		return
	var e := InputEventScreenTouch.new()
	e.index = i
	e.pressed = false
	e.position = _touches[i] * get_window().content_scale_factor
	_touches.erase(i)
	Input.parse_input_event(e)
