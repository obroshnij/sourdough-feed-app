extends CoreCase
## Phase 6C on Session (D-088, D-107, D-110; architecture §16), what 6D kept: the journal line for any grams,
## --qa-hand-feed, the resume window's edges on a real Session (HF-06, HF-06b, now JarDraft's) and the QA runs'
## own folders (HF-07c). begin_hand_feed() and FeedDraft went in 6D's wave 3. Owner: T1.

const H: int = 3600

var _save_dir: String = ""
var _cfg_path: String = ""


func before_each() -> void:
	I18nLoader.load_all()


func _boot(case_name: String, clock: Clock) -> GameSession:
	_save_dir = fresh_dir(case_name)
	_cfg_path = fresh_dir(case_name + "_cfg") + "/s.cfg"
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(_save_dir), SettingsStore.new(_cfg_path))
	s.boot()
	return s


func _adopted(case_name: String, clock: FakeClock) -> GameSession:
	var s: GameSession = _boot(case_name, clock)
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	return s


## A session booted from `s`'s payload after `edits` changed its starter.
func _edited(s: GameSession, case_name: String, clock: FakeClock, edits: Dictionary) -> GameSession:
	var payload: Dictionary = s.build_payload()
	var starter: Dictionary = payload["starter"]
	for k: String in edits:
		starter[k] = edits[k]
	var fixture: String = fresh_dir(case_name + "_fixture") + "/fixture.json"
	write_text(fixture, JSON.stringify(payload))
	var m := GameSession.new()
	m.setup(clock, SaveStore.new(fresh_dir(case_name)))
	m.boot_from_fixture(fixture)
	return m


func _disk() -> String:
	return FileAccess.get_file_as_string(_save_dir + "/save.json")


## Applies a feed of exactly `keep`, `flour` (white bread) and `water` g, as the counter's commit does.
func _hand_feed(s: GameSession, keep: float, flour: float, water: float) -> ActionResult:
	var a := FeedAction.new()
	a.kept_g = keep
	a.flour_g = {&"white_bread": flour}
	a.water_g = water
	return s.apply(a)


# ------------------------------------------------------------------ the journal line (architecture §16.6, D-110)
## From p6d_core every feed writes 6D's free line (game-copy §11, mechanics §16.11), whatever its grams: the _GRAMS
## lines are no longer written, though old entries keep them.
func test_hand_feed_journal_lines() -> void:
	if not require(&"p6c_core"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = _adopted("journal", clock)
	var peak: ActionResult = _hand_feed(s, 5.0, 97.0, 98.0)
	check(peak.ok, "5 + 97 + 98 g applies")
	check_eq(peak.journal_entry.text_key, &"JOURNAL_LOG_FEED_FREE_AT_PEAK", "fed at its peak")
	var pct: int = roundi(s.get_starter().culture_hydration)
	check_eq(peak.journal_entry.args, {"ratio": "1:19:20", "pct": pct, "flours": "FLOUR_WHITE_BREAD", "keep_g": 5},
		"the ratio by §16.4's rounding, the jar's hydration after, the flour and the keep")
	check_eq(s.get_history().last_feed_timing, &"on_time", "on time")
	clock.advance(30 * 60)
	var early: ActionResult = _hand_feed(s, 25.0, 13.0, 12.0)
	check(early.ok, "25 + 13 + 12 g applies")
	check_eq(early.journal_entry.text_key, &"JOURNAL_LOG_FEED_FREE", "an early feed")
	check_eq(early.journal_entry.args.get("keep_g"), 25, "keep_g")
	clock.advance(30 * 60)
	var quick: ActionResult = s.apply(FeedAction.from_preset(2.0, &"white_bread"))
	check_eq(quick.journal_entry.text_key, &"JOURNAL_LOG_FEED_FREE", "6A's medium, the same line")
	check_eq(quick.journal_entry.args.get("ratio"), "1:2:2", "{ratio}")
	clock.advance(30 * 60)
	var same: ActionResult = _hand_feed(s, 30.0, 60.0, 60.0)
	check_eq(same.journal_entry.text_key, &"JOURNAL_LOG_FEED_FREE", "a hand feed, the same line")
	var light_jar: GameSession = _edited(s, "journal_light", clock, {"mass_g": 32.0})
	var keep_all: ActionResult = _hand_feed(light_jar, 32.0, 50.0, 50.0)
	check(keep_all.ok and keep_all.journal_entry.text_key == &"JOURNAL_LOG_FEED_FREE",
		"a keep-all of a 32 g jar (%s)" % keep_all.journal_entry.text_key)
	var text: String = s.format_text(peak.journal_entry.text_key, peak.journal_entry.args)
	check(text.begins_with("Fed at its peak. 1:19:20 at %d%% water, " % pct), "the line reads: " + text)
	light_jar.free()
	s.free()


# ------------------------------------------------------------------ --qa-hand-feed (HF-07b, HF-07c)
func test_qa_hand_feed_flag_is_debug_only() -> void:
	if not require(&"p6c_core"):
		return
	check_eq(DevFlags.parse_args(["--qa-hand-feed=flour"], true).qa_hand_feed, &"flour", "a point")
	check_eq(DevFlags.parse_args(["--qa-hand-feed=commit"], true).qa_hand_feed, &"commit", "or commit")
	check_eq(DevFlags.parse_args(["--qa-hand-feed=bake"], true).qa_hand_feed, &"", "anything else is ignored")
	check_eq(DevFlags.parse_args(["--qa-hand-feed=flour"], false).qa_hand_feed, &"", "a release build ignores it")
	for point: StringName in DevFlags.QA_HAND_FEED_POINTS:
		check_eq(DevFlags.parse_args(["--qa-hand-feed=" + point], true).qa_hand_feed, point, "%s parses" % point)
	# 6C's step ids went in 6D's wave 3; the ones 6D shares (flour, water, stir) are 6D points now.
	for old: StringName in [&"open_lid", &"hooch", &"discard", &"band", &"close_lid", &"done"]:
		check_eq(DevFlags.parse_args(["--qa-hand-feed=" + old], true).qa_hand_feed, &"", "6C's %s is ignored" % old)
	var s := GameSession.new()
	check_eq(s.qa_hand_feed_step(), &"", "no flag, no step")
	s.free()
	var src: String = FileAccess.get_file_as_string("res://src/core/game_session.gd")
	check(src.contains("elif OS.is_debug_build() and _flags.qa_hand_feed != &\"\":\n\t\t\tdir = QA_HAND_FEED_SAVE_DIR"),
		"start() picks the QA folder only in a debug build")
	check(src.contains("return _flags.qa_hand_feed if OS.is_debug_build() else &\"\""), "the accessor is debug only")
	check_eq(GameSession.QA_HAND_FEED_SAVE_DIR, "user://saves_qa_hand_feed", "QA's folder")


# ------------------------------------------------------------------ HF-06, HF-06b: the window's edges, grid to grid
## Backgrounds `lead_s` after a grid point, comes back `away_s` later, and returns the resume's summary.
func _away(case_name: String, lead_s: int, away_s: int) -> CatchUpResult:
	var clock := FakeClock.new(T0)
	var s: GameSession = _adopted(case_name, clock)
	clock.advance(lead_s)
	s.on_background()
	clock.advance(away_s)
	var summary: CatchUpResult = s.on_resume()
	check(s.get_last_catch_up() == summary, "%s: get_last_catch_up() is the resume's" % case_name)
	s.free()
	return summary


func test_hf06_the_window_runs_grid_to_grid() -> void:
	if not require(&"p6c_core"):
		return
	check_eq(T0 % SimConstants.GRID_S, 0, "T0 is a grid point")
	var cases: Array = [
		["9:00 at grid+59", 59, 540, 540, true], ["9:00 at grid+0", 0, 540, 540, true],
		["9:59 at grid+0", 0, 599, 540, true], ["9:01 at grid+59", 59, 541, 600, false],
		["10:00 at grid+0", 0, 600, 600, false], ["10:00 at grid+59", 59, 600, 600, false],
	]
	for c: Array in cases:
		var r: CatchUpResult = _away("hf06", c[1], c[2])
		check_eq(r.to_unix - r.from_unix, c[3], "%s: span" % c[0])
		check(not r.reanchored, "%s: not reanchored" % c[0])
		check_eq(JarDraft.survives_resume(r), c[4], "%s: %s" % [c[0], "resumes" if c[4] else "drops"])


# ------------------------------------------------------------------ HF-07c: apply() saves before it emits
func test_hf07c_apply_saves_before_it_returns_or_emits() -> void:
	if not require(&"p6c_core"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = _adopted("hf07c", clock)
	var seen: Array[float] = []
	var on_disk := func(_r: ActionResult) -> void:
		var report: SaveLoadReport = SaveStore.new(_save_dir).load_latest()
		var starter: Dictionary = report.payload.get("starter", {})
		seen.append(DictReader.float_of(starter.get("mass_g", -1.0)))
	s.action_applied.connect(on_disk)
	var r: ActionResult = _hand_feed(s, 5.0, 97.0, 98.0)
	check(r.ok, "applied")
	check_eq(seen, [200.0], "action_applied found the 200 g feed already on disk")
	check_eq(DictReader.float_of(SaveStore.new(_save_dir).load_latest().payload["starter"]["mass_g"]), 200.0,
		"and it's there when apply() returns")
	s.free()


# ------------------------------------------------------------------ QA-P6-32: the QA children (p6c_qa_child)
func _save_count() -> int:
	var meta: Dictionary = SaveStore.new(_save_dir).load_latest().payload.get("meta", {})
	return int(meta.get("save_count", 0))


func test_qa_save_loop_keeps_saving_after_a_worker_thread_boot() -> void:
	if not require(&"p6c_qa_child"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = _adopted("qa_loop_async", clock)
	s.on_background()
	s.free()
	clock.advance(3 * H)
	var t := GameSession.new()
	t.setup(clock, SaveStore.new(_save_dir), SettingsStore.new(_cfg_path))
	t.boot_async()
	check(t.is_catching_up(), "3 h away: the boot catches up on a worker thread")
	check(t.start_qa_save_loop(), "start() starts the save loop while it runs")
	var count: int = _save_count()
	t.wait_for_catch_up()
	check(not t.is_catching_up(), "caught up")
	check(t.is_processing(), "_process stays on for the save loop when the job ends")
	t._process(0.0)
	var after: int = _save_count()
	check(after > count + 1, "and the next frame saves through the real path (%d to %d)" % [count, after])
	t.shutdown()
	t.free()


func test_qa_hand_feed_run_keeps_its_own_settings() -> void:
	if not require(&"p6c_qa_child"):
		return
	check_eq(GameSession.QA_HAND_FEED_SETTINGS, "user://saves_qa_hand_feed/settings.cfg", "in QA's folder")
	var src: String = FileAccess.get_file_as_string("res://src/core/game_session.gd")
	check(src.contains("\t\t\tdir = QA_HAND_FEED_SAVE_DIR\n\t\t\tsettings = SettingsStore.new(QA_HAND_FEED_SETTINGS)"),
		"start() reads QA's settings with QA's folder")
	check(src.contains("setup(clock, SaveStore.new(dir), settings,"), "and passes them to setup()")
	var flags_src: String = FileAccess.get_file_as_string("res://src/core/dev/dev_flags.gd")
	check(flags_src.contains("static func parse() -> DevFlags:\n\tif not OS.is_debug_build():"),
		"a release build reads no flags, so never QA's folder")
