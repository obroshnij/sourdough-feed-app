extends CoreCase
## D-073 (progression §4.1): the stage lines Session writes on an accepted feed, and that the stage toasts
## write no event line of their own. OD-47 (D-071): a new move line keeps only the place, its temperature and
## where a merged run started. Owner: T1 (Phase 5).
##
## The starters come from a fixture of the skip-path starter, fed 1:2:2 for a day and a half, with only its
## maturity changed: the fixture boot rebases it to now, and 12 h later it has risen, so the real feed moves
## maturity (spec §6). The first day's info toasts have used that day's cap by then, as in play.
## A new game seeds its sim RNG and its starter id from random bytes, so the fixtures pin both: every run draws
## the same feeds and the same trait, and the info cap fills the same way.

const H: int = 3600
const SIM_SEED: int = 20261203
const FIRST_ID: String = "0000000000000a01"
const SECOND_ID: String = "0000000000000a02"
const V1_FIXTURE: String = "res://tests/fixtures/saves/v1_slice.json"
const MOVE_KEYS: Array[String] = ["from_location", "location", "temperature_c"]


func before_each() -> void:
	I18nLoader.load_all()


## A booted session on the skip-path starter (id FIRST_ID, sim seed SIM_SEED), fed 1:2:2 four times 12 h
## apart, just after the last feed, with `maturity` set.
func _session_at(case_name: String, maturity: float, clock: FakeClock) -> GameSession:
	var adopt: GameSession = session(fresh_dir(case_name + "_adopt"), clock)
	adopt.boot()
	adopt.apply(AdoptStarterAction.new("Bramble", &"skip"))
	var adopted: Dictionary = _pinned(adopt.build_payload(), adopt.get_starter().id, FIRST_ID, true)
	adopt.free()
	var seed: GameSession = _boot_payload(case_name + "_seed", adopted, -1.0, clock)
	seed.apply(FeedAction.from_ratio(2.0, 2.0, &"white_bread"))
	for i: int in 3:
		clock.advance(12 * H)
		seed.apply(FeedAction.from_ratio(2.0, 2.0, &"white_bread"))
	var payload: Dictionary = seed.build_payload()
	seed.free()
	return _boot_payload(case_name, payload, maturity, clock)


## `payload` with the starter id `from` replaced by `to` everywhere (the starter, its journal lines), and, when
## `reseed`, the sim RNG set to SIM_SEED.
static func _pinned(payload: Dictionary, from: String, to: String, reseed: bool) -> Dictionary:
	var out: Dictionary = JSON.parse_string(JSON.stringify(payload).replace(from, to))
	if reseed:
		var rng := RandomNumberGenerator.new()
		rng.seed = SIM_SEED
		out["rng"] = {"sim_seed": str(SIM_SEED), "sim_state": str(rng.state)}
	return out


## A session booted from `payload` with its starter's maturity set (unless negative) and, when `moldy`, the
## starter moldy.
func _boot_payload(case_name: String, payload: Dictionary, maturity: float, clock: FakeClock,
		moldy: bool = false) -> GameSession:
	var starter: Dictionary = payload["starter"]
	if maturity >= 0.0:
		starter["maturity"] = maturity
	if moldy:
		starter["moldy"] = true
		starter["mold_risk"] = 1.0
	var fixture: String = fresh_dir(case_name + "_fixture") + "/fixture.json"
	write_text(fixture, JSON.stringify(payload))
	var s: GameSession = session(fresh_dir(case_name), clock)
	s.boot_from_fixture(fixture)
	return s


## What one 1:2:2 feed, 12 h on, sends with journal_appended (in order), and its result.
class FeedRun:
	var heard: Array[JournalEntry] = []
	var result: ActionResult = null

	func stage_lines() -> Array[String]:
		var out: Array[String] = []
		for e: JournalEntry in heard:
			if e.kind == &"milestone" and str(e.data.get("milestone", "")) == "stage":
				out.append(str(e.data.get("stage", "")))
		return out

	func toasts() -> Array[StringName]:
		var out: Array[StringName] = []
		for e: SimEvent in result.events:
			if SimEvent.STAGE_TOAST_IDS.has(e.id):
				out.append(e.id)
		return out

	## The feed line's index in `heard`, or -1.
	func feed_at() -> int:
		for i: int in heard.size():
			if heard[i].kind == &"feed":
				return i
		return -1


func _feed(s: GameSession, clock: FakeClock) -> FeedRun:
	clock.advance(12 * H)
	var run := FeedRun.new()
	var listen: Callable = func(e: JournalEntry) -> void: run.heard.append(e)
	s.journal_appended.connect(listen)
	run.result = s.apply(FeedAction.from_ratio(2.0, 2.0, &"white_bread"))
	s.journal_appended.disconnect(listen)
	return run


## Checks the stage lines sit right after the feed line, in stage order, with their keys.
func _check_lines_follow_the_feed(run: FeedRun, want: Array[String], label: String) -> void:
	check_eq(run.stage_lines(), want, "%s: the stage lines" % label)
	var at: int = run.feed_at()
	check(at >= 0, "%s: a feed line" % label)
	for i: int in want.size():
		if at < 0 or at + 1 + i >= run.heard.size():
			check(false, "%s: line %d missing" % [label, i])
			continue
		var e: JournalEntry = run.heard[at + 1 + i]
		var up: String = want[i].to_upper()
		check_eq(e.kind, &"milestone", "%s: right after the feed line" % label)
		check_eq(e.text_key, StringName("MILESTONE_STAGE_%s_TITLE" % up), "%s: %s title" % [label, want[i]])
		check_eq(str(e.data.get("body_key", "")), "MILESTONE_STAGE_%s_BODY" % up, "%s: %s body" % [label, want[i]])
		check_ne(TranslationServer.translate(e.text_key), String(e.text_key), "%s: a catalog string" % label)


func _stage_count(s: GameSession, stage: String, starter_id: String) -> int:
	var n: int = 0
	for e: JournalEntry in s.get_journal():
		if e.kind == &"milestone" and e.starter_id == starter_id and str(e.data.get("stage", "")) == stage:
			n += 1
	return n


func test_the_crossing_feed_writes_its_line_after_the_feed_line() -> void:
	var clock := FakeClock.new(T0)
	var s: GameSession = _session_at("cross", 0.49, clock)
	var id: String = s.get_starter().id
	# The first feed: still steady, and this older save has no steady line yet, so it gets one now.
	var first: FeedRun = _feed(s, clock)
	check(s.get_starter().maturity < 0.5, "still steady (%.4f)" % s.get_starter().maturity)
	_check_lines_follow_the_feed(first, ["steady"] as Array[String], "first feed")
	check(first.toasts().is_empty(), "steady has no toast")
	var crossing: FeedRun = null
	for i: int in 4:
		var before: float = s.get_starter().maturity
		var run: FeedRun = _feed(s, clock)
		check(s.get_starter().maturity > before, "a feed after a rise lifts maturity")
		if s.get_starter().maturity >= 0.5:
			crossing = run
			break
		check(run.stage_lines().is_empty(), "no line before the crossing")
	if not check(crossing != null, "a feed reaches mature"):
		s.free()
		return
	_check_lines_follow_the_feed(crossing, ["mature"] as Array[String], "crossing feed")
	check_eq(crossing.toasts(), [&"stage_mature"] as Array[StringName], "and the mature toast")
	for e: JournalEntry in crossing.heard:
		check(str(e.data.get("event_id", "")) != "stage_mature", "no event line for the toast")
	var later: FeedRun = _feed(s, clock)
	check(later.stage_lines().is_empty() and later.toasts().is_empty(), "the next feed writes nothing more")
	check_eq([_stage_count(s, "steady", id), _stage_count(s, "mature", id)], [1, 1], "one line each")
	s.free()


func test_an_older_save_past_a_threshold_gets_its_missing_lines_and_one_toast() -> void:
	var clock := FakeClock.new(T0)
	var m: GameSession = _session_at("old_mature", 0.6, clock)
	var run: FeedRun = _feed(m, clock)
	_check_lines_follow_the_feed(run, ["steady", "mature"] as Array[String], "mature save")
	check_eq(run.toasts(), [&"stage_mature"] as Array[StringName], "only the mature toast")
	var again: FeedRun = _feed(m, clock)
	check(again.stage_lines().is_empty() and again.toasts().is_empty(), "once")
	m.free()
	var s: GameSession = _session_at("old_seasoned", 0.9, clock)
	var run2: FeedRun = _feed(s, clock)
	_check_lines_follow_the_feed(run2, ["steady", "mature", "seasoned"] as Array[String], "seasoned save")
	check_eq(run2.toasts(), [&"stage_seasoned"] as Array[StringName], "only the seasoned toast")
	s.free()


func test_only_an_accepted_feed_writes_them() -> void:
	var clock := FakeClock.new(T0)
	var s: GameSession = _session_at("other_actions", 0.6, clock)
	var id: String = s.get_starter().id
	clock.advance(H)
	s.apply(SmellAction.new())
	s.apply(InspectAction.new(&"surface"))
	s.apply(SetEnvironmentAction.to_location(&"window_sill"))
	s.on_background()
	clock.advance(6 * H)
	s.on_resume()
	s.tick()
	check_eq(_stage_count(s, "steady", id) + _stage_count(s, "mature", id), 0, "no line without a feed")
	var payload: Dictionary = s.build_payload()
	s.free()
	# A moldy starter refuses the feed, and so does the empty jar after the discard: no line either way.
	var m: GameSession = _boot_payload("other_actions_moldy", payload, 0.6, clock, true)
	clock.advance(H)
	check(not m.apply(FeedAction.from_ratio(2.0, 2.0, &"white_bread")).ok, "a moldy starter refuses the feed")
	check(m.apply(DiscardStarterAction.to_empty_jar()).ok, "discard to the empty jar")
	check(not m.apply(FeedAction.from_ratio(2.0, 2.0, &"white_bread")).ok, "an empty jar refuses the feed")
	check_eq(_stage_count(m, "steady", id) + _stage_count(m, "mature", id), 0, "and nothing writes a line")
	m.free()


func test_a_new_starter_after_a_memorial_earns_them_again() -> void:
	var clock := FakeClock.new(T0)
	var s: GameSession = _session_at("memorial", 0.6, clock)
	var first_id: String = s.get_starter().id
	var first: FeedRun = _feed(s, clock)
	check_eq(first.stage_lines(), ["steady", "mature"] as Array[String], "the first starter's lines")
	var payload: Dictionary = s.build_payload()
	s.free()
	# The first starter goes moldy (only that changed), is discarded, and a new one is started.
	var m: GameSession = _boot_payload("memorial_moldy", payload, 0.6, clock, true)
	clock.advance(H)
	check(m.apply(DiscardStarterAction.to_empty_jar()).ok, "discard (a memorial)")
	clock.advance(H)
	check(m.apply(StartAgainAction.new("Juniper")).ok, "start again")
	check_ne(m.get_starter().id, first_id, "a new starter")
	var restarted: Dictionary = _pinned(m.build_payload(), m.get_starter().id, SECOND_ID, false)
	m.free()
	var second_id: String = SECOND_ID
	# Three 12 h feeds, so its own first-days toasts are spent before the test's feed (like _session_at).
	var g: GameSession = _boot_payload("memorial_grow", restarted, -1.0, clock)
	for i: int in 3:
		clock.advance(12 * H)
		g.apply(FeedAction.from_ratio(2.0, 2.0, &"white_bread"))
	var payload2: Dictionary = g.build_payload()
	g.free()
	# The new starter, grown up (only its maturity changed), with the first one's lines still in the journal.
	var t: GameSession = _boot_payload("memorial_2", payload2, 0.6, clock)
	check_eq(_stage_count(t, "mature", first_id), 1, "the first starter's line is kept")
	var run: FeedRun = _feed(t, clock)
	check_eq(run.stage_lines(), ["steady", "mature"] as Array[String], "the new starter's own lines")
	check_eq(run.toasts(), [&"stage_mature"] as Array[StringName], "and its own toast")
	check_eq(_stage_count(t, "mature", second_id), 1, "kept per starter")
	t.free()


func test_od_47_a_new_move_line_keeps_only_the_place() -> void:
	var clock := FakeClock.new(T0)
	var s: GameSession = session(fresh_dir("od47"), clock)
	s.boot()
	s.apply(AdoptStarterAction.new("Bramble", &"skip"))
	# Freshly fed for the next 18 min, so no state change line lands between the moves (as the OD-22 test).
	s.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
	var moved: ActionResult = s.apply(SetEnvironmentAction.to_location(&"warm_spot"))
	var line: JournalEntry = moved.journal_entry
	if check(line != null and line.kind == &"environment", "a move line"):
		var keys: Array = line.data.keys()
		keys.sort()
		check_eq(keys, MOVE_KEYS, "only the place, its temperature and where it started")
		check_eq(str(line.data.get("location", "")), "warm_spot", "the place")
		check_eq(str(line.data.get("from_location", "")), "counter", "from the counter")
		check(not line.data.has("env"), "no environment record")
	clock.advance(60)
	var merged: ActionResult = s.apply(SetEnvironmentAction.to_location(&"window_sill"))
	if check(merged.journal_entry == line, "a quick move merges into it"):
		var keys2: Array = line.data.keys()
		keys2.sort()
		check_eq(keys2, ["from_location", "location", "merged_moves", "temperature_c"], "plus the merge count")
		check_eq(str(line.data.get("from_location", "")), "counter", "the run still starts at the counter")
	s.free()


func test_od_47_an_old_move_line_loads_as_it_was_and_still_merges() -> void:
	# No migration: the frozen v1 save's last line is a Phase 3 move line with the whole environment record.
	var clock := FakeClock.new(1796191200 + 60)
	var dir: String = fresh_dir("od47_v1")
	write_bytes(dir + "/" + SaveStore.FILE_MAIN, FileAccess.get_file_as_bytes(V1_FIXTURE))
	var s: GameSession = session(dir, clock)
	s.boot()
	var journal: Array[JournalEntry] = s.get_journal()
	var old: JournalEntry = journal.back() if not journal.is_empty() else null
	if not check(old != null and old.kind == &"environment", "the v1 move line loads"):
		s.free()
		return
	check(old.data.has("env"), "with its environment record, untouched")
	var moved: ActionResult = s.apply(SetEnvironmentAction.to_location(&"counter"))
	check(moved.ok, "a move a minute later")
	check(moved.journal_entry == old, "merges onto the old line")
	check_eq(old.text_key, &"JOURNAL_LOG_MOVE_COUNTER", "naming the latest place")
	check_eq(str(old.data.get("location", "")), "counter", "in the new shape")
	check_eq(int(DictReader.float_of(old.data.get("merged_moves", 0))), 2, "two moves")
	s.free()
