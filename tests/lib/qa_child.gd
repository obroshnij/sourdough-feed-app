class_name QaChild
extends RefCounted
## Runs a second Godot process on this project, for tests that need a real process boundary:
## SAVE-21 kills one mid-save, and the UTF-8 probe keeps its expected stderr noise out of the gate log.
## Child scripts live next to their tests, are never named test_*.gd (so the runner never discovers
## them) and extend SceneTree, like the runner. tests/ is excluded from every export preset.
## HF-07b and HF-07c boot the game itself instead (spawn_game): main.tscn, Main and Session.start(), as on a
## phone, with a debug flag that picks a QA save folder, and read its stdout through a pipe while it runs.

const MAIN_SCENE: String = "res://src/main/main.tscn"
## The debug flags that make Session.start() pick a folder other than the real user://saves (DevFlags).
## spawn_game() refuses to boot the game without one, so a QA run never touches the player's save.
## `--qa-hand-feed=` is T1's 6C flag (architecture §16.7, HF-07b): until it lands, DevFlags ignores it.
const FOLDER_FLAGS: PackedStringArray = ["--qa-save-loop", "--qa-hand-feed=", "--fixture="]


## The arguments that start `script` on this project, headless, with `user_args` after `--`.
static func command(script: String, user_args: PackedStringArray) -> PackedStringArray:
	var args: PackedStringArray = ["--headless", "--no-header", "--path", ProjectSettings.globalize_path("res://"),
		"-s", script, "--"]
	args.append_array(user_args)
	return args


## Runs `script` to the end. Returns {"exit": int, "text": String}, with stdout and stderr together.
## Nothing reaches the gate's own stdout or stderr.
static func run(script: String, user_args: PackedStringArray) -> Dictionary:
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), command(script, user_args), output, true)
	var text: String = ""
	for chunk: Variant in output:
		text += str(chunk)
	return {"exit": code, "text": text}


## Starts `script` and returns its pid (-1 on failure). The child must keep quiet: anything it prints
## goes to the gate's own output.
static func spawn(script: String, user_args: PackedStringArray) -> int:
	return OS.create_process(OS.get_executable_path(), command(script, user_args))


## SIGKILL, as iOS does to a suspended app or a swipe from the app switcher: no handler, no flush.
## Then waits up to `wait_ms` for the process to be gone (is_process_running also reaps it).
static func kill_hard(pid: int, wait_ms: int = 3000) -> bool:
	OS.execute("/bin/kill", ["-9", str(pid)], [], false)
	var deadline: int = Time.get_ticks_msec() + wait_ms
	while OS.is_process_running(pid):
		if Time.get_ticks_msec() > deadline:
			return false
		OS.delay_msec(5)
	return true


## The value of `--<key>=` in this process's user arguments, or `fallback`.
static func arg(key: String, fallback: String = "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return fallback


## The arguments that boot the game's own scene headless, with `user_args` after `--`.
static func game_command(user_args: PackedStringArray, scene: String = MAIN_SCENE) -> PackedStringArray:
	var args: PackedStringArray = ["--headless", "--no-header", "--path", ProjectSettings.globalize_path("res://"),
		scene, "--"]
	args.append_array(user_args)
	return args


## True when `user_args` holds a flag from FOLDER_FLAGS: a bare flag exactly, a `--key=` flag with a value.
static func picks_qa_folder(user_args: PackedStringArray) -> bool:
	for a: String in user_args:
		for f: String in FOLDER_FLAGS:
			if f.ends_with("="):
				if a.begins_with(f) and a.length() > f.length():
					return true
			elif a == f:
				return true
	return false


## Boots the game headless with a non-blocking pipe on its stdout and stderr. Returns {"pid": int,
## "stdio": FileAccess, "stderr": FileAccess, "text": String}, or {"pid": -1, "error": String} when it refuses
## (no QA folder flag) or fails to start. Read it with read_until(); end it with kill_hard(child["pid"]).
static func spawn_game(user_args: PackedStringArray, scene: String = MAIN_SCENE) -> Dictionary:
	if not picks_qa_folder(user_args):
		return {"pid": -1, "error": "no QA save folder flag in %s (one of %s)" % [user_args, FOLDER_FLAGS]}
	var p: Dictionary = OS.execute_with_pipe(OS.get_executable_path(), game_command(user_args, scene), false)
	if p.is_empty() or int(p.get("pid", -1)) <= 0:
		return {"pid": -1, "error": "OS.execute_with_pipe failed"}
	return {"pid": int(p["pid"]), "stdio": p["stdio"], "stderr": p["stderr"], "text": ""}


## Drains the child's stdout and stderr into child["text"] every 0.5 ms (so a kill can land within a save, HF-07c)
## until a line begins with `prefix`, the child exits, or `wait_ms` runs out. Returns that line, or "" if none came. Draining stderr too keeps a
## chatty child from blocking on a full pipe.
static func read_until(child: Dictionary, prefix: String, wait_ms: int = 20000) -> String:
	var deadline: int = Time.get_ticks_msec() + wait_ms
	var pid: int = int(child.get("pid", -1))
	while true:
		var got: bool = _drain(child, "stdio")
		got = _drain(child, "stderr") or got
		var text: String = child["text"]
		for line: String in text.split("\n"):
			if line.begins_with(prefix):
				return line
		if Time.get_ticks_msec() > deadline:
			return ""
		if not got:
			if pid <= 0 or not OS.is_process_running(pid):
				_drain(child, "stdio")
				_drain(child, "stderr")
				var last: String = child["text"]
				for line: String in last.split("\n"):
					if line.begins_with(prefix):
						return line
				return ""
			OS.delay_usec(500)
	return ""


static func _drain(child: Dictionary, key: String) -> bool:
	var f: FileAccess = child.get(key)
	if f == null or not f.is_open():
		return false
	var buf: PackedByteArray = f.get_buffer(65536)
	if buf.is_empty():
		return false
	child["text"] = String(child["text"]) + buf.get_string_from_utf8()
	return true
