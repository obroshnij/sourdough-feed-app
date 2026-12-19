extends TestCase
## HF-07b and HF-07c (architecture §16.7 and §17.7, AC-42.2, AC-42.5 and AC-42.15): a real kill of the game mid
## hand feed and at its commit. Both boot the game itself in a child process (QaChild.spawn_game) with T1's
## debug-only `--qa-hand-feed=<point>` (p6d_qa_child), which drives a 6D counter feed with T3's assists to one of
## DevFlags.QA_HAND_FEED_POINTS, prints `QA_HAND_FEED at <point> ...` and idles. With `commit` it goes on to the lid:
## `QA_HAND_FEED commit ...` just before Session.apply(), then `QA_HAND_FEED saved` once the deferred lid-on save
## is written on the next frame (D-116, QA-P6-40). The test SIGKILLs it and loads its folder,
## user://saves_qa_hand_feed. The first tests prove the seam they stand on: the child boots main.tscn into a QA
## folder the test seeded, its stdout reaches the test while it runs, a kill ends it, and the real save is never
## touched. Times are Mac estimates.

const REAL_SAVE_DIR: String = "user://saves"
const SETTINGS: String = "user://settings.cfg"
const QA_KILL_DIR: String = "user://saves_qa_kill"
const BOOT_WAIT_MS: int = 20000
const HOUR: int = 3600
const QA_HAND_FEED_DIR: String = "user://saves_qa_hand_feed"
## T3's driver gives up after 30 s at most and prints why, so 40 s covers a slow boot as well.
const STEP_WAIT_MS: int = 40000
## The 6D points short of the commit (DevFlags.QA_HAND_FEED_POINTS less `commit`), in the order the driver reaches
## them. Each one adds to the last: the counter open, a pour-out, white flour, rye (a blend), water, a stir.
const POINTS: Array[StringName] = [&"open", &"pour", &"flour", &"blend", &"water", &"stir"]
const COMMIT: StringName = &"commit"
const FEED_SHEET: String = "res://src/ui/sheets/feed_sheet.gd"
const DEV_FLAGS: String = "res://src/core/dev/dev_flags.gd"
## The payload keys a save holds (SaveStore). A hand-feed draft is never one of them (AC-42.2).
const FEED_KEYS: Array[String] = ["environment", "events", "history", "journal", "memorials", "meta", "rng", "starter"]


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
static func seed_save(dir: String, sim_unix: int, rng_seed: int = 1, hooch: float = -1.0) -> Error:
	var s: StarterState = SliceHarness.mature().copy()
	if hooch >= 0.0:
		s.hooch = hooch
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


## HF-07b (AC-42.2): a real SIGKILL at each 6D point leaves the save from before the feed, with no draft anywhere:
## no feed, no adjust, and the jar's grams unchanged, the pour-out's included.
func test_hf_07b_a_real_kill_at_each_point_leaves_the_save_from_before_the_feed() -> void:
	if not _ready_for_child_feeds():
		return
	var before: Dictionary = _snapshot()
	for point: StringName in POINTS:
		var seeded: StarterState = _seed_hand_feed_folder(0.0)
		var payload0: Dictionary = SaveStore.new(QA_HAND_FEED_DIR).load_latest().payload
		var child: Dictionary = QaChild.spawn_game(PackedStringArray(["--qa-hand-feed=" + String(point)]))
		var pid: int = int(child.get("pid", -1))
		if not check(pid > 0, "%s: the game started" % point):
			return
		var line: String = QaChild.read_until(child, "QA_HAND_FEED ", STEP_WAIT_MS)
		check(QaChild.kill_hard(pid), "%s: SIGKILL ended it" % point)
		if not check(line.begins_with("QA_HAND_FEED at %s" % point), "%s: the driver stopped there: '%s'. Output: %s" % [
				point, line, String(child["text"]).right(600)]):
			continue
		var r: SaveLoadReport = SaveStore.new(QA_HAND_FEED_DIR).load_latest()
		check(r.ok and r.quarantined.is_empty(), "%s: the folder loads, 0 quarantined (%s)" % [point, r.quarantined])
		var keys: Array = r.payload.keys()
		keys.sort()
		check_eq(keys, FEED_KEYS, "%s: the save holds only the usual payload, no draft" % point)
		var h: PlayerHistory = PlayerHistory.from_dict(r.payload.get("history", {}))
		check(h.last_feed.is_empty() and h.last_feed_unix == 0, "%s: no feed was applied" % point)
		check_eq(_entries(r.payload, "feed"), _entries(payload0, "feed"), "%s: no feed line" % point)
		check_eq(_entries(r.payload, "adjust"), _entries(payload0, "adjust"), "%s: no adjust line" % point)
		var s: StarterState = StarterState.from_dict(r.payload.get("starter", {}))
		check_close(s.mass_g, seeded.mass_g, 0.0, 1e-9, "%s: the jar weighs what it did before the feed" % point)
		check(_extra_files(QA_HAND_FEED_DIR).is_empty(), "%s: no other file in the folder: %s" % [point,
			_extra_files(QA_HAND_FEED_DIR)])
	_check_real_save_untouched(before, "HF-07b")


## HF-07c (AC-42.15, D-116): a SIGKILL at the commit is all or none. Odd rounds kill 0 to 6 ms after
## `QA_HAND_FEED commit`, before or after the deferred save: each load is the whole feed or none of it. Even rounds
## kill 0 to 6 ms after `QA_HAND_FEED saved`: each load is the whole feed (the save is on disk when it says so).
func test_hf_07c_a_kill_at_the_commit_is_all_or_none() -> void:
	if not _ready_for_child_feeds():
		return
	var before: Dictionary = _snapshot()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219
	var tally: Dictionary[String, int] = {"commit whole": 0, "commit none": 0, "saved whole": 0, "saved none": 0}
	for round_i: int in clampi(int(seeds() / 10.0), 8, 60):
		var after_saved: bool = round_i % 2 == 0
		var wait_for: String = "QA_HAND_FEED saved" if after_saved else "QA_HAND_FEED commit"
		var label: String = "round %d (kill after '%s')" % [round_i, wait_for]
		var seeded: StarterState = _seed_hand_feed_folder(0.0)
		var feeds0: int = _entries(SaveStore.new(QA_HAND_FEED_DIR).load_latest().payload, "feed")
		check(feeds0 >= 0, "%s: the seeded journal is a list" % label)
		var child: Dictionary = QaChild.spawn_game(PackedStringArray(["--qa-hand-feed=" + String(COMMIT)]))
		var pid: int = int(child.get("pid", -1))
		if not check(pid > 0, "%s: the game started" % label):
			return
		var line: String = QaChild.read_until(child, "QA_HAND_FEED commit", STEP_WAIT_MS)
		var saved: String = QaChild.read_until(child, "QA_HAND_FEED saved", STEP_WAIT_MS) if after_saved else ""
		OS.delay_usec(rng.randi_range(0, 6000))
		check(QaChild.kill_hard(pid), "%s: SIGKILL ended it" % label)
		if not check(line.begins_with("QA_HAND_FEED commit"), "%s: '%s'. Output: %s" % [label, line,
				String(child["text"]).right(600)]):
			continue
		if after_saved and not check(saved != "", "%s: the saved line came within %d ms" % [label, STEP_WAIT_MS]):
			continue
		var grams: Dictionary[String, float] = _grams(line)
		var r: SaveLoadReport = SaveStore.new(QA_HAND_FEED_DIR).load_latest()
		check(r.ok and r.quarantined.is_empty(), "%s: loads, 0 quarantined" % label)
		var h: PlayerHistory = PlayerHistory.from_dict(r.payload.get("history", {}))
		var s: StarterState = StarterState.from_dict(r.payload.get("starter", {}))
		var feeds1: int = _entries(r.payload, "feed")
		var key: String = ("saved " if after_saved else "commit ") + ("none" if h.last_feed.is_empty() else "whole")
		tally[key] += 1
		if h.last_feed.is_empty():
			check(not after_saved, "%s: the feed is on disk once the saved line printed" % label)
			check_close(s.mass_g, seeded.mass_g, 0.0, 1e-9, "%s: none of it" % label)
			check_eq(feeds1, feeds0, "%s: none of it, so no new feed line in the journal" % label)
			continue
		check_eq(feeds1, feeds0 + 1, "%s: the whole feed, with exactly one new feed line" % label)
		var a: FeedAction = FeedAction.from_dict(h.last_feed)
		var saved_parts: Dictionary[String, float] = {"kept": a.kept_g, "flour": a.flour_total_g(), "water": a.water_g}
		for id: StringName in a.flour_g:
			saved_parts[String(id)] = a.flour_g[id]
		for part: String in grams:
			# The driver prints every bag it can pick; a bag left unused is printed 0.0 and isn't in flour_g.
			var have: float = saved_parts.get(part, 0.0)
			check((saved_parts.has(part) or grams[part] == 0.0) and absf(have - grams[part]) <= _tolerance(line, part),
				"%s: the saved feed's %s is what the driver printed (%s, printed %s)" % [label, part,
				str(saved_parts.get(part, "none")), grams[part]])
		check(grams.has("kept") and grams.has("water"), "%s: the commit line prints kept and water: %s" % [label, line])
		check_close(s.mass_g, a.kept_g + a.flour_total_g() + a.water_g, 0.0, 1e-6,
			"%s: the saved starter weighs what the saved feed made" % label)
	check(tally["saved whole"] > 0, "at least one round loaded the whole feed after the saved line: %s" % str(tally))
	check_eq(tally["saved none"], 0, "no round lost the feed after the saved line: %s" % str(tally))
	_check_real_save_untouched(before, "HF-07c")
	print("  HF-07c: %s (Mac estimate)" % str(tally))


## --qa-hand-feed keeps its own save and settings.cfg (90d39c6), so the player's files never change.
func _check_real_save_untouched(before: Dictionary, label: String) -> void:
	var after: Dictionary = _snapshot()
	check(after["save"] == before["save"] and after["prev"] == before["prev"],
		"%s: %s/save.json and save.prev are byte-equal after the children" % [label, REAL_SAVE_DIR])
	check(after["settings"] == before["settings"], "%s: %s is byte-equal after the children" % [label, SETTINGS])
	_restore_settings(before)


func _ready_for_child_feeds() -> bool:
	if not require(&"p6d_qa_child"):
		return false
	if ResourceLoader.exists(FEED_SHEET):
		skip("waits for T3's counter (the 6C feed sheet still exists)")
		return false
	var flags: Script = load(DEV_FLAGS)
	var points: Variant = flags.get_script_constant_map().get("QA_HAND_FEED_POINTS", [])
	var want: Array[StringName] = POINTS.duplicate()
	want.append(COMMIT)
	if not check(typeof(points) == TYPE_ARRAY and points == want, "DevFlags.QA_HAND_FEED_POINTS is %s, got %s" % [
			str(want), str(points)]):
		return false
	return true


## The named, adopted MATURE starter 1 minute old, and settings with every first-time card already seen.
func _seed_hand_feed_folder(hooch: float) -> StarterState:
	var now: int = int(Time.get_unix_time_from_system())
	check_eq(seed_save(QA_HAND_FEED_DIR, now - 60, 1, hooch), OK, "seeded %s" % QA_HAND_FEED_DIR)
	var st := SettingsStore.new(GameSession.QA_HAND_FEED_SETTINGS)
	st.notifications_asked = true
	st.hold_coach_seen = true
	st.hold_invite_seen = true
	check_eq(st.save_settings(), OK, "seeded its settings.cfg")
	var r: SaveLoadReport = SaveStore.new(QA_HAND_FEED_DIR).load_latest()
	return StarterState.from_dict(r.payload.get("starter", {}))


func _entries(payload: Dictionary, kind: String) -> int:
	var n: int = 0
	var journal: Variant = payload.get("journal", [])
	if typeof(journal) != TYPE_ARRAY:
		return -1
	for e: Variant in journal:
		if typeof(e) == TYPE_DICTIONARY and String((e as Dictionary).get("kind", "")) == kind:
			n += 1
	return n


## Every `name=number` in the driver's line: kept, water, the flour total and each bag, whole or to 3 places.
static func _grams(line: String) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for part: String in line.split(" "):
		var kv: PackedStringArray = part.split("=")
		if kv.size() == 2 and kv[1].is_valid_float():
			out[kv[0]] = kv[1].to_float()
	return out


## Half a unit of the last place the driver printed for `part`, plus float noise.
static func _tolerance(line: String, part: String) -> float:
	for token: String in line.split(" "):
		if token.begins_with(part + "="):
			var value: String = token.trim_prefix(part + "=")
			var dot: int = value.find(".")
			return 0.5 * pow(10.0, -(value.length() - dot - 1)) + 1e-9 if dot >= 0 else 0.5 + 1e-9
	return 0.0


func _extra_files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for f: String in DirAccess.get_files_at(dir):
		if not ["save.json", "save.prev", "settings.cfg"].has(f):
			out.append(f)
	return out
