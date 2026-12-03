class_name QaChild
extends RefCounted
## Runs a second Godot process on this project, for tests that need a real process boundary:
## SAVE-21 kills one mid-save, and the UTF-8 probe keeps its expected stderr noise out of the gate log.
## Child scripts live next to their tests, are never named test_*.gd (so the runner never discovers
## them) and extend SceneTree, like the runner. tests/ is excluded from every export preset.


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
