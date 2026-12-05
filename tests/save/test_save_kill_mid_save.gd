extends TestCase
## SAVE-21 (Phase 5): a real process killed mid-save. SAVE-08 stops save() at four named points in the
## same process; this kills a second Godot process with SIGKILL at a random moment while it saves
## about 100 KB in a tight loop through the real SaveStore (save_loop_child.gd), then loads the folder
## the way the app does. Every round must load cleanly, lose no save that had finished, and never
## fall back past the one that was being written. The device version is MAN-P5.4 on the iPhone
## (tools/qa/ios_kill_mid_save.sh), on the same file system type (APFS). Mac numbers are estimates.

const CHILD: String = "res://tests/save/save_loop_child.gd"
const BOOT_TIMEOUT_MS: int = 15000

var _dir: String = ""


func before_each() -> void:
	_dir = QaTemp.make("kill_mid_save")


func after_each() -> void:
	QaTemp.remove(_dir)


## 6 rounds per gate, about 62 at --seeds=1000.
func test_save_21_a_sigkill_mid_save_loads_the_new_or_the_previous_save() -> void:
	var rounds: int = clampi(int(seeds() / 16.0), 6, 100)
	var saves: String = ProjectSettings.globalize_path(_dir.path_join("saves"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203
	var phases: Dictionary[String, int] = {}
	var previous: int = 0
	for round_i: int in rounds:
		var progress: String = ProjectSettings.globalize_path(_dir.path_join("progress_%d.txt" % round_i))
		var pid: int = QaChild.spawn(CHILD, ["--dir=" + saves, "--progress=" + progress, "--max-s=20"])
		if not check(pid > 0, "round %d: child started" % round_i):
			return
		# Kill only once the child is in its loop, after 1 to 5 finished saves, plus 0 to 6 ms.
		var need: int = rng.randi_range(1, 5)
		var deadline: int = Time.get_ticks_msec() + BOOT_TIMEOUT_MS
		while _done_count(progress) < need and Time.get_ticks_msec() < deadline:
			OS.delay_usec(500)
		OS.delay_usec(rng.randi_range(0, 6000))
		var gone: bool = QaChild.kill_hard(pid)
		if not check(gone, "round %d: the child is gone after SIGKILL" % round_i):
			return
		var p: Dictionary = _progress(progress)
		var done: PackedInt64Array = p["done"]
		if not check(done.size() >= need, "round %d: the child reached %d saves before the kill (%d)" % [round_i, need, done.size()]):
			return
		var start: int = p["start"]
		check_eq(start, previous, "round %d: the child started from the last round's loaded count" % round_i)
		var phase: String = _phase(saves)
		phases[phase] = phases.get(phase, 0) + 1
		check(phase != "unexpected", "round %d: files on disk after the kill: %s" % [round_i, _listing(saves)])
		var report: SaveLoadReport = SaveStore.new(saves).load_latest()
		if not check(report.ok, "round %d: loads after a kill %s" % [round_i, phase]):
			return
		check_eq(report.quarantined.size(), 0, "round %d: nothing quarantined (%s)" % [round_i, phase])
		var count: int = str((report.payload.get("qa", {}) as Dictionary).get("count", "-1")).to_int()
		var last_done: int = done[done.size() - 1]
		# The last finished save, or the one being written when the kill came. Never older, never a mix
		# (a mix fails the sha256 check and would have been quarantined above).
		check_between(count, last_done, last_done + 1,
				"round %d: loaded save %d, last finished %d (%s, from %s)" % [round_i, count, last_done, phase, report.source])
		check(FileAccess.file_exists(saves.path_join(SaveStore.FILE_MAIN)), "round %d: save.json exists after the load" % round_i)
		previous = count
	var parts: PackedStringArray = []
	for k: String in phases:
		parts.append("%s %d" % [k, phases[k]])
	print("  SAVE-21: %d SIGKILLs, every reload clean (Mac estimate). Kill landed: %s" % [rounds, ", ".join(parts)])


func _done_count(path: String) -> int:
	var done: PackedInt64Array = _progress(path)["done"]
	return done.size()


## {"start": int, "done": PackedInt64Array} from complete lines only (a kill can cut the last line).
func _progress(path: String) -> Dictionary:
	var out: Dictionary = {"start": -1, "done": PackedInt64Array()}
	if not FileAccess.file_exists(path):
		return out
	var text: String = FileAccess.get_file_as_string(path)
	var lines: PackedStringArray = text.split("\n")
	lines.resize(lines.size() - 1)  # the piece after the last newline is incomplete or empty
	var done: PackedInt64Array = []
	for line: String in lines:
		if line.begins_with("start "):
			out["start"] = line.trim_prefix("start ").to_int()
		elif line.is_valid_int():
			done.append(line.to_int())
	out["done"] = done
	return out


## Where in save() the kill landed, read from the files before anything loads them.
func _phase(saves: String) -> String:
	var main_ok: bool = _decodes(saves.path_join(SaveStore.FILE_MAIN))
	var tmp_path: String = saves.path_join(SaveStore.FILE_TMP)
	var has_tmp: bool = FileAccess.file_exists(tmp_path)
	var tmp_ok: bool = _decodes(tmp_path)
	if main_ok and not has_tmp:
		return "between saves"
	if main_ok and has_tmp and not tmp_ok:
		return "mid tmp write"
	if main_ok and tmp_ok:
		return "tmp written, before rotate"
	if not FileAccess.file_exists(saves.path_join(SaveStore.FILE_MAIN)) and tmp_ok:
		return "after rotate, before rename"
	return "unexpected"


func _decodes(path: String) -> bool:
	return FileAccess.file_exists(path) and SaveCodec.decode(QaTemp.read(path)).ok


func _listing(saves: String) -> String:
	var parts: PackedStringArray = []
	for f: String in DirAccess.get_files_at(saves):
		parts.append("%s (%d bytes, %s)" % [f, QaTemp.read(saves.path_join(f)).size(),
				"ok" if _decodes(saves.path_join(f)) else "bad"])
	return ", ".join(parts)
