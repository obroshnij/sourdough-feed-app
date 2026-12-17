extends TestCase
## HF-07b and HF-07c (architecture §16.7, AC-42.14 and AC-42.15): a real kill of the game mid hand feed and at
## its commit. Both boot the game itself in a child process (QaChild.spawn_game) with T1's debug-only
## `--qa-hand-feed=<step>`, which drives a feed with T3's assists, prints `QA_HAND_FEED at <step>` (or
## `QA_HAND_FEED commit`) and idles. The test SIGKILLs it and loads its folder. They join this file when T3's
## lines and T2's view land (director, 2026-12-17). Until then it proves the seam they stand on: the child
## boots main.tscn into a QA folder the test seeded, its stdout reaches the test while it runs, a kill ends it,
## and the real save is never touched. Times are Mac estimates.

const REAL_SAVE_DIR: String = "user://saves"
const SETTINGS: String = "user://settings.cfg"
const QA_KILL_DIR: String = "user://saves_qa_kill"
const BOOT_WAIT_MS: int = 20000
const HOUR: int = 3600


func test_qa_child_refuses_to_boot_the_game_without_a_qa_folder_flag() -> void:
	var cases: Array[Array] = [
		[["--qa-hand-feed=flour"], true],
		[["--qa-hand-feed=commit"], true],
		[["--qa-hand-feed="], false],
		[["--qa-save-loop"], true],
		[["--qa-save-loop=1"], false],
		[["--fixture=res://tests/fixtures/x.json"], true],
		[["--time-scale=2"], false],
		[[], false],
	]
	for c: Array in cases:
		var args: PackedStringArray = PackedStringArray(c[0])
		check_eq(QaChild.picks_qa_folder(args), c[1], "picks_qa_folder(%s)" % args)
	var child: Dictionary = QaChild.spawn_game(PackedStringArray(["--time-scale=2"]))
	check_eq(int(child.get("pid", 0)), -1, "spawn_game() boots nothing without a QA folder flag")
	check(String(child.get("error", "")).begins_with("no QA save folder flag"), "it says why: %s" % child)


## A save from 1 minute ago: a short catch-up, run as boot() does, then the save loop.
func test_qa_child_boots_the_game_into_a_qa_folder_and_reads_its_lines_while_it_runs() -> void:
	_boot_and_kill(60, "a 1-minute-old save")


## QA-P6-32: a save 3 h old makes the boot catch-up run on the worker thread (ASYNC_MIN_STEPS, 2 h), and
## _finish_job() switches _process off after start_qa_save_loop() switched it on, so the loop never saves.
## MAN-P5.4's relaunch-after-kill rounds never wait 2 h, which is why the iPhone runs passed. T1's fix lands
## with the milestone p6c_qa_child, together with --qa-hand-feed's own settings.cfg (HF-07b).
func test_qa_save_loop_still_saves_after_a_worker_thread_catch_up() -> void:
	if not require(&"p6c_qa_child"):
		return
	_boot_and_kill(3 * HOUR, "a 3-hour-old save")


func _boot_and_kill(age_s: int, label: String) -> void:
	var before: Dictionary = _snapshot()
	var now: int = int(Time.get_unix_time_from_system())
	if not check_eq(seed_save(QA_KILL_DIR, now - age_s), OK, "%s seeded in %s" % [label, QA_KILL_DIR]):
		return
	var t0: int = Time.get_ticks_msec()
	var child: Dictionary = QaChild.spawn_game(PackedStringArray(["--qa-save-loop"]))
	var pid: int = int(child.get("pid", -1))
	if not check(pid > 0, "the game started: %s" % child.get("error", "")):
		return
	var device: String = QaChild.read_until(child, "[device] user dir:", BOOT_WAIT_MS)
	var loaded: String = QaChild.read_until(child, "QA_KILL_SAVE loaded", BOOT_WAIT_MS)
	var saved: String = QaChild.read_until(child, "QA_KILL_SAVE saved", BOOT_WAIT_MS)
	var boot_ms: int = Time.get_ticks_msec() - t0
	var alive: bool = OS.is_process_running(pid)
	var gone: bool = QaChild.kill_hard(pid)
	var after: Dictionary = _snapshot()
	var settings_changed: bool = after["settings"] != before["settings"]
	_restore_settings(before)
	var tail: String = String(child["text"]).right(600)
	check(device != "", "%s: the game printed its device report (Main ran Session.start()). Output: %s" % [label, tail])
	check_eq(device.trim_prefix("[device] user dir: "), GameSession.masked_path(OS.get_user_data_dir()),
		"%s: the child's user:// is the test's, so the test can seed and read its folder" % label)
	check(loaded.begins_with("QA_KILL_SAVE loaded ok=true source=save.json"),
		"%s: the child loaded the seeded save from its QA folder: %s" % [label, loaded])
	check(saved != "", "%s: --qa-save-loop saves in a loop within %d ms. Output: %s" % [label, BOOT_WAIT_MS, tail])
	check(alive, "%s: the child was still running when the line came (it runs until killed)" % label)
	check(gone, "%s: SIGKILL ended it" % label)
	check(after["save"] == before["save"], "%s: %s/save.json is byte-equal after the child" % [label, REAL_SAVE_DIR])
	check(after["prev"] == before["prev"], "%s: %s/save.prev is byte-equal after the child" % [label, REAL_SAVE_DIR])
	print("  QA_CHILD_GAME %s: boot to '%s' in %d ms, settings.cfg %s by the child (restored), Mac estimate" % [
		label, saved.left(24) if saved != "" else "nothing", boot_ms, "changed" if settings_changed else "unchanged"])


## A named, adopted MATURE starter at `sim_unix` in `dir`, the payload SliceHarness.seed_save() writes. HF-07b
## seeds user://saves_qa_hand_feed the same way.
static func seed_save(dir: String, sim_unix: int, rng_seed: int = 1) -> Error:
	var s: StarterState = SliceHarness.mature().copy()
	s.id = SliceHarness.STARTER_ID
	s.name = SliceHarness.STARTER_NAME
	s.sim_time_unix = Sim.grid(sim_unix)
	s.born_unix = s.sim_time_unix - 30 * 24 * HOUR
	var e: EnvironmentState = EnvironmentState.at_location(&"counter")
	e.changed_unix = s.sim_time_unix
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var meta := SaveMeta.new()
	meta.created_unix = s.born_unix
	var payload: Dictionary = {
		"environment": e.to_dict(),
		"events": EventLedger.new().to_dict(),
		"history": PlayerHistory.new().to_dict(),
		"journal": [],
		"memorials": [],
		"meta": meta.to_dict(),
		"rng": {"sim_seed": str(rng_seed), "sim_state": str(rng.state)},
		"starter": s.to_dict(),
	}
	DirAccess.make_dir_recursive_absolute(dir)
	return SaveStore.new(dir).save(payload)


func _snapshot() -> Dictionary:
	return {
		"save": _bytes(REAL_SAVE_DIR.path_join("save.json")),
		"prev": _bytes(REAL_SAVE_DIR.path_join("save.prev")),
		"settings": _bytes(SETTINGS),
		"settings_exists": FileAccess.file_exists(SETTINGS),
	}


## The child shares the test's user://, so it reads and may write the Mac's settings.cfg: put the bytes back.
func _restore_settings(before: Dictionary) -> void:
	if _bytes(SETTINGS) == before["settings"] and FileAccess.file_exists(SETTINGS) == before["settings_exists"]:
		return
	if not bool(before["settings_exists"]):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
		return
	var f: FileAccess = FileAccess.open(SETTINGS, FileAccess.WRITE)
	if f != null:
		f.store_buffer(before["settings"])
		f.close()


func _bytes(path: String) -> PackedByteArray:
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)
