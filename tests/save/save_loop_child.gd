extends SceneTree
## Child process for test_save_kill_mid_save.gd (SAVE-21). Not a test file. Prints nothing.
## Loads --dir= the way the app does (SaveStore.load_latest), then saves in a tight loop through the
## real SaveStore.save() until it is killed. Each payload is the frozen v1 fixture plus a counter and
## about 96 KB of filler (a late-game save is about 100 KB, SAVE-13), so most of the loop's time is
## spent inside save() and a random SIGKILL lands mid-write.
## After each completed save it appends "<count>\n" to --progress=, so the test knows the last save
## that finished. The first line is "start <count>", the count it loaded. It stops on its own after
## --max-s= seconds (default 20), so a missed kill can't hang the gate.

const FIXTURE: String = "res://tests/fixtures/saves/v1_slice.json"
const PAD_BYTES: int = 96 * 1024


func _initialize() -> void:
	var dir: String = QaChild.arg("dir")
	var progress: String = QaChild.arg("progress")
	var max_ms: int = int(QaChild.arg("max-s", "20").to_float() * 1000.0)
	if dir.is_empty() or progress.is_empty():
		quit(2)
		return
	var store := SaveStore.new(dir)
	var report: SaveLoadReport = store.load_latest()
	var count: int = 0
	var payload: Dictionary = SaveStore.new().load_from_path(FIXTURE)
	if payload.is_empty():
		quit(3)
		return
	if report.ok:
		count = str((report.payload.get("qa", {}) as Dictionary).get("count", "0")).to_int()
	_append(progress, "start %d\n" % count)
	var filler: String = "x".repeat(PAD_BYTES)
	var stop_at: int = Time.get_ticks_msec() + max_ms
	while Time.get_ticks_msec() < stop_at:
		count += 1
		payload["qa"] = {"count": str(count), "filler": filler}
		if store.save(payload) != OK:
			quit(4)
			return
		_append(progress, "%d\n" % count)
	quit(0)


static func _append(path: String, line: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_string(line)
	f.close()
