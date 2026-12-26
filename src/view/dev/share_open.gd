extends Node
## Dev only, never in the game: opens the real Share preview from the real main scene a few times and prints where
## the time goes, the first open next to the later ones (PERF-P8-SHARE), with DeviceProbe's own `[share]` line, the
## one the phone prints. Mac numbers are estimates.
##   Godot --path . res://src/view/dev/share_open.tscn -- --fixture=res://tests/unit/ui/fixtures/at_peak.json
##       [--opens=3] [--wait=6] [--out=<dir>] [--cold] [--hold]
## --wait  seconds on the main screen before the first open (the idle warm-up needs a few), default 6
## --cold  gives every 3D shader an unused uniform with a new name, so neither Godot nor macOS has a pipeline for it
##         from an earlier run. The nearest the Mac gets to a phone that builds its pipelines
## --hold  first lifts the jar, zooms in to the end, turns it and puts it back, for the `[hold]` line (QA-P8-16)
## --out   saves each open's card as card_<n>.png, for a picture comparison

const MAIN: String = "res://src/main/main.tscn"
const SAVE_DIR: String = "user://saves_share_open"
const SHADER_DIR: String = "res://src/view/shaders"

var args: Dictionary[String, String] = {}
## --cold: the changed shaders, held so the game's own load() gets them from the cache.
var _shaders: Array[Shader] = []


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var session: GameSession = get_node(^"/root/Session") as GameSession
	session.setup(DebugClock.new(1.0), SaveStore.new(SAVE_DIR), SettingsStore.new(""))
	DisplayServer.window_move_to_foreground()
	if args.has("cold"):
		_make_cold()
	var main: Node = (load(MAIN) as PackedScene).instantiate()
	add_child(main)
	var ui: UiRoot = main.get_node(^"UI/Root") as UiRoot
	var world: WorldView = main.get_node(^"World") as WorldView
	# World adds its own probe only when main.tscn is the current scene.
	world.add_child(DeviceProbe.new(world))
	await _wait(float(args.get("wait", "6")))
	if args.has("hold"):
		await _hold()
	for i: int in int(args.get("opens", "3")):
		if not ui.open_share():
			print("SHARE_OPEN #%d didn't open (%s)" % [i + 1, ui.share_state()])
			break
		var sheet: ShareSheet = ui.share_sheet
		while ShareTrace.active != null:
			await get_tree().process_frame
		if args.has("out") and sheet.card_image != null:
			DirAccess.make_dir_recursive_absolute(args["out"])
			sheet.card_image.save_png(args["out"].path_join("card_%d.png" % (i + 1)))
			print("SHARE_OPEN card %d, look %s" % [i + 1, str(sheet.card.visuals.to_dict()).md5_text()])
		sheet.close()
		await _wait(1.5)
	print("SHARE_OPEN done (Mac estimate)")
	main.queue_free()
	await _wait(0.2)
	get_tree().quit()


func _make_cold() -> void:
	var tag: String = str(Time.get_ticks_usec() + int(Time.get_unix_time_from_system() * 1000.0))
	for file: String in DirAccess.get_files_at(SHADER_DIR):
		if not file.ends_with(".gdshader"):
			continue
		var sh: Shader = load(SHADER_DIR.path_join(file)) as Shader
		var at: int = sh.code.find("\n", sh.code.find(";", sh.code.find("shader_type")))
		sh.code = sh.code.insert(at + 1, "uniform float cold_%s = 0.0;\n" % tag)
		_shaders.append(sh)
	print("SHARE_OPEN cold: %d shaders changed" % _shaders.size())


func _hold() -> void:
	var bus: Node = get_node(^"/root/Bus")
	bus.emit_signal(&"jar_hold_requested", true)
	await _wait(1.0)
	for i: int in 5:
		bus.emit_signal(&"jar_hold_nudge", &"zoom_in")
		await _wait(0.5)
	for i: int in 4:
		bus.emit_signal(&"jar_hold_nudge", &"turn_right")
		await _wait(0.5)
	bus.emit_signal(&"jar_hold_requested", false)
	await _wait(1.5)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
