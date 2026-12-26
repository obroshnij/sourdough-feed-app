extends Node
## QA, AC-35.5 (OD-51, D-077): run by tools/qa/release_flags_check.py, never by the game or the test runner.
## The check adds it as an autoload through an override.cfg beside the export template (the official templates
## ignore `-s` and refuse `--main-pack`, so this is the one way in that leaves the pack exactly as exported:
## this script is not in it, tools/ has a .gdignore). The game's own main scene runs as it would for a player.
##
## After the game has run a few seconds it prints one line and quits:
##   RELEASE_PROBE debug=<bool> key=value ...
## Every value is read from the live game: the parsed DevFlags, what Session answers for each flag, the clock's
## class, the save folder, the frame cap, the dev nodes in the tree and the QA folders in user://. The Python check
## decides what is live and what is inert. It uses no class_name types, so it parses the same way in a debug and a
## release export template.

## How long the game runs before the probe reads it. The save loop and the hand-feed driver need a few frames.
const RUN_MS := 3000
const MIN_FRAMES := 20
## The user:// folders only a dev flag creates (Session's QA_KILL_SAVE_DIR, QA_HAND_FEED_SAVE_DIR,
## FIXTURE_SAVE_DIR and the time-travel sandbox).
const DEV_DIRS: Array[String] = [
	"user://saves_qa_kill", "user://saves_qa_hand_feed", "user://fixture_saves", "user://saves_time_travel",
]
## Dev nodes the game adds only in debug builds (main.gd, world.gd).
const DEV_NODES: Array[String] = ["DevOverlay", "DeviceProbe"]

var _started_ms: int = 0
var _frames: int = 0
var _done: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started_ms = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if _done:
		return
	_frames += 1
	if _frames < MIN_FRAMES or Time.get_ticks_msec() - _started_ms < RUN_MS:
		return
	_done = true
	print(_line())
	get_tree().quit(0)


func _line() -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("debug=%s" % OS.is_debug_build())
	parts.append("user_dir=%s" % OS.get_user_data_dir().uri_encode())
	var root: Window = get_tree().root
	var session: Node = root.get_node_or_null(^"Session")
	if session == null:
		parts.append("session=missing")
		return "RELEASE_PROBE " + " ".join(parts)
	var flags: Object = session.get("_flags") as Object
	for key: String in ["fixture", "time_scale", "perf_log", "capture", "qa_save_loop", "qa_hand_feed", "max_fps",
			"ignore_focus_loss", "share_nudge_in_s"]:
		var v: Variant = flags.get(key) if flags != null else null
		parts.append("flag_%s=%s" % [key, str(v).uri_encode()])
	parts.append("active_fps=%d" % int(session.call("active_fps")))
	# Phase 8 (P8-Q1): the share nudge's debug fire time as Session answers it, 0 in a release build.
	parts.append("share_nudge_in=%d" % int(session.call("share_nudge_debug_in_s")))
	parts.append("feed_fps=%d" % int(session.call("feed_fps")))
	parts.append("qa_step=%s" % str(session.call("qa_hand_feed_step")))
	parts.append("ignores_focus=%s" % bool(session.call("ignores_focus_loss")))
	parts.append("time_travel=%s" % bool(session.get("_time_travel")))
	parts.append("save_loop=%s" % bool(session.get("_qa_save_loop")))
	var clock: Object = session.get("_clock") as Object
	parts.append("clock=%s" % _class_of(clock))
	var store: Object = session.get("_store") as Object
	parts.append("save_dir=%s" % (str(store.get("base_dir")) if store != null else "none"))
	parts.append("max_fps=%d" % Engine.max_fps)
	for n: String in DEV_NODES:
		parts.append("node_%s=%d" % [n, _count_nodes(root, n)])
	for d: String in DEV_DIRS:
		parts.append("dir_%s=%s" % [d.trim_prefix("user://"), DirAccess.dir_exists_absolute(d)])
	parts.append("frames=%d" % _frames)
	return "RELEASE_PROBE " + " ".join(parts)


## The script's class_name, else its file name, else the native class.
func _class_of(o: Object) -> String:
	if o == null:
		return "none"
	var s: Script = o.get_script() as Script
	if s == null:
		return o.get_class()
	if s.get_global_name() != &"":
		return String(s.get_global_name())
	return s.resource_path.get_file().get_basename()


## Nodes whose name or script class is `what`.
func _count_nodes(node: Node, what: String) -> int:
	var n: int = 0
	if String(node.name) == what or _class_of(node) == what:
		n += 1
	for child: Node in node.get_children(true):
		n += _count_nodes(child, what)
	return n
