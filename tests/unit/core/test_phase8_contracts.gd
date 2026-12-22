extends CoreCase
## Phase 8 wave 0, core side (D-128; data-models §11; architecture §18, as tech-architect corrected them for wave
## 0): the five Bus signals, the share settings, ShareCardData from Session.share_card(), NativeBridge with its
## stand-in and a fake, the buffered notification tap, the text step, the spill line in the journal, the retired
## discard and restart_preset(), the share nudge stub, and D-129's settle in _start_job(). Owner: T1.

const H: int = 3600


## A backend that answers like the plugin: supported, records calls, and lets the test close the sheet.
class FakeBridge extends NativeBridgeBackend:
	var calls: Array[String] = []
	var category: String = ""

	func is_supported() -> bool:
		return true

	func share_image(path: String) -> Error:
		calls.append(path)
		return OK

	func text_size_category() -> String:
		return category

	func close_sheet(completed: bool) -> void:
		share_finished.emit(completed)

	func tap(kind: StringName) -> void:
		notification_opened.emit(kind)


static func _feed(kept: float, flours: Dictionary, water: float) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	for id: Variant in flours:
		a.flour_g[StringName(str(id))] = float(flours[id])
	a.water_g = water
	return a


func _session(case_name: String, adopt: bool = true) -> GameSession:
	var dir: String = fresh_dir(case_name)
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	s.boot()
	if adopt:
		check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	return s


func _clock(s: GameSession) -> FakeClock:
	return s._clock


func _close(s: GameSession) -> void:
	if s.is_inside_tree():
		s.get_parent().remove_child(s)
	s.free()


# ------------------------------------------------------------------ the Bus (architecture §18.5)
func test_bus_has_the_phase_8_signals() -> void:
	var bus: Node = (load("res://src/core/bus.gd") as GDScript).new()
	var want: Dictionary = {
		"jar_picture_requested": ["request_id", "size", "visuals"],
		"jar_picture_ready": ["request_id", "image"],
		"share_finished": ["completed"],
		"notification_opened": ["kind"],
		"text_scale_changed": ["step"],
	}
	var seen: Dictionary = {}
	for sig: Dictionary in bus.get_signal_list():
		var names: Array = []
		for a: Dictionary in sig["args"]:
			names.append(a["name"])
		seen[sig["name"]] = names
	for name: String in want:
		check_eq(seen.get(name), want[name], "Bus.%s and its arguments" % name)
	check(not seen.has("jar_turned"), "jar_turned stays OrbitCamera's own signal (tech-architect)")
	check(not seen.has("feed_prop_anchors_changed"), "the bag tags reuse WorldView.prop_rect() (tech-architect)")
	bus.free()


# ------------------------------------------------------------------ settings (data-models §11.1)
func test_share_settings_defaults_round_trip_and_old_files() -> void:
	var dir: String = fresh_dir("share_settings")
	var path: String = dir + "/settings.cfg"
	var st := SettingsStore.new(path)
	check_eq([st.share_reminder, st.share_time_min, st.share_offer_seen, st.last_share_unix, st.share_unanswered,
		st.share_pause_until_unix, st.share_planned_unix], [true, 1080, false, 0, 0, 0, 0], "the defaults")
	st.share_reminder = false
	st.share_time_min = 1290
	st.share_offer_seen = true
	st.last_share_unix = T0
	st.share_unanswered = 2
	st.share_pause_until_unix = T0 + 7 * 86400
	st.share_planned_unix = T0 + H
	check_eq(st.save_settings(), OK, "saved")
	var back := SettingsStore.new(path)
	back.load_settings()
	check_eq([back.share_reminder, back.share_time_min, back.share_offer_seen, back.last_share_unix,
		back.share_unanswered, back.share_pause_until_unix, back.share_planned_unix],
		[false, 1290, true, T0, 2, T0 + 7 * 86400, T0 + H], "every field round-trips")
	write_text(path, "[%s]\nnotifications=true\n" % SettingsStore.SECTION)
	var old := SettingsStore.new(path)
	old.load_settings()
	check_eq([old.share_reminder, old.share_time_min, old.share_offer_seen, old.share_unanswered],
		[true, 1080, false, 0], "a file from before Phase 8 loads the defaults")
	for bad: Array in [[485, 1080], [450, 1080], [1320, 1080], [480, 480], [1290, 1290], [600, 600]]:
		write_text(path, "[%s]\nshare_time_min=%d\nshare_unanswered=4\n" % [SettingsStore.SECTION, bad[0]])
		var b := SettingsStore.new(path)
		b.load_settings()
		check_eq([b.share_time_min, b.share_unanswered], [bad[1], 0],
			"share_time_min %d: 480 to 1290 in 30 min steps, else the default; 4 unanswered reads 0" % bad[0])
	st.last_share_unix = T0 + 100
	check_eq([st.last_share_at(T0 + 200), st.last_share_at(T0)], [T0 + 100, 0], "a share later than now reads 0")
	check_eq(st.erase(), OK, "erase")
	check_eq([st.share_reminder, st.share_time_min, st.last_share_unix, st.share_offer_seen], [true, 1080, 0, false],
		"erase resets them")


func test_set_share_reminder_marks_the_offer_seen_and_saves() -> void:
	var s: GameSession = _session("share_reminder")
	s.set_share_reminder(false)
	var back := SettingsStore.new(s.get_settings().path)
	back.load_settings()
	check_eq([back.share_reminder, back.share_offer_seen], [false, true], "saved, and the offer counts as seen")
	_close(s)


# ------------------------------------------------------------------ the share card (data-models §11.2)
func test_share_card_is_null_when_there_is_nothing_to_share() -> void:
	var dir: String = fresh_dir("card_null")
	var cold := GameSession.new()
	cold.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	check(cold.share_card() == null, "before boot")
	cold.free()
	var s: GameSession = _session("card_null_first", false)
	check(s.is_first_run() and s.share_card() == null, "before naming")
	check(s.begin_demo() and s.share_card() == null, "in the tour")
	_close(s)
	var t: GameSession = _session("card_null_feed")
	check(t.share_card() != null, "a named starter has a card")
	t.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	check(t.is_feeding() and t.share_card() == null, "during a feed")
	t.on_frame_cap_held(GameSession.UI_CAP_SOURCE, false)
	check(not t.is_feeding() and t.share_card() != null, "after it")
	t._starter.moldy = true
	t._refresh()
	check(t.share_card() == null, "while moldy")
	check(t.apply(DiscardStarterAction.to_empty_jar()).ok, "discard")
	check(t.is_jar_empty() and t.share_card() == null, "on the empty jar")
	_close(t)


func test_share_card_reads_the_same_state_as_the_info_line_and_the_jar() -> void:
	var s: GameSession = _session("card_fields")
	check(s.apply(_feed(25.0, {&"white_bread": 30.0, &"rye": 20.0}, 50.0)).ok, "a blended feed")
	_clock(s).advance(4 * H)
	s.tick()
	var card: ShareCardData = s.share_card()
	var snap: StarterSnapshot = s.get_snapshot()
	check_eq([card.starter_id, card.name, card.day_number, card.born_unix], [s._starter.id, "Bramble",
		snap.day_number, s._starter.born_unix], "who and Day N (the info line's count)")
	check_eq([card.state_id, card.dormant_cause], [s._derived.state, snap.dormant_cause], "the HUD's state")
	check(not card.honest, "a healthy starter")
	check_eq(card.maturity_stage, SimConstants.maturity_stage(s._starter.maturity), "the stage")
	check_eq(card.best_rise, s.get_history().best_rise, "Best rise")
	check_eq(card.last_ratio_text, "1:2:2", "this starter's last feed: 25 g kept, 50 g flour, 50 g water")
	check_eq(card.last_flours, [&"white_bread", &"rye"] as Array[StringName], "its flours, largest first")
	check_eq([card.location, card.temperature_c], [s._env.location, s._env.temperature_c], "Lives in")
	check_eq(card.round_day, ShareCardData.ROUND_DAYS.has(card.day_number), "the round-day ribbon")
	check_eq(card.visuals.to_dict(), s.get_visuals().to_dict(), "the picture is the jar's own look")
	check_eq(card.made_unix, _clock(s).real_now_unix(), "made now, on the wall clock")
	s._starter.mold_risk = SimConstants.MOLD_WATCH
	s._refresh()
	var honest: ShareCardData = s.share_card()
	check(honest.honest, "mold_risk at MOLD_WATCH makes the honest card")
	check_eq([honest.maturity_stage, honest.best_rise, honest.round_day], [&"", 0.0, false],
		"no stage, no Best rise, no ribbon on the honest card (rule 5)")
	_close(s)


func test_share_card_stage_keys_come_from_a_table() -> void:
	var card := ShareCardData.new()
	for row: Array in [[&"young", &"CARD_STAGE_YOUNG"], [&"steady", &"CARD_STAGE_STEADY"],
			[&"mature", &"CARD_STAGE_MATURE"], [&"seasoned", &"CARD_STAGE_MATURE"], [&"", &""]]:
		card.maturity_stage = row[0]
		check_eq(card.stage_key(), row[1], "stage %s" % row[0])
	var stages: Array = []
	stages.assign(SimConstants.MATURITY_STAGES)
	check_eq(ShareCardData.STAGE_KEYS.keys(), stages, "every stage id has a key, in order")


func test_share_card_round_days_and_the_honest_rule() -> void:
	for day: int in [1, 6, 7, 8, 30, 100, 365, 366]:
		check_eq(ShareCardData.is_round_day(day, false), day in [7, 30, 100, 365], "day %d" % day)
		check(not ShareCardData.is_round_day(day, true), "never on the honest card, day %d" % day)


func test_a_new_starter_has_no_last_feed_tile() -> void:
	var s: GameSession = _session("card_new_starter")
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "a feed")
	check(s.apply(DiscardStarterAction.to_empty_jar(&"retired")).ok, "start over")
	check(s.apply(StartAgainAction.new("Pip")).ok, "the next starter")
	var card: ShareCardData = s.share_card()
	check(not s.get_history().last_feed.is_empty(), "PlayerHistory.last_feed carries over")
	check_eq([card.name, card.last_ratio_text, card.last_flours], ["Pip", "", [] as Array[StringName]],
		"but the card reads only this starter's own chapter")
	_close(s)


# ------------------------------------------------------------------ NativeBridge (architecture §18.2)
func test_native_bridge_stand_in() -> void:
	var b := NativeBridge.new()
	check(not b.supported, "the stand-in is not supported")
	check_eq(b.share_image(OS.get_cache_dir().path_join("card.png")), ERR_UNAVAILABLE, "nothing opens")
	check_eq(b.text_size_category(), "", "no system text size")
	var s: GameSession = _session("bridge_stand_in")
	check(not s.get_native_bridge().supported, "Session's bridge is the stand-in in tests")
	check(not s.share_file(OS.get_cache_dir().path_join("card.png")), "share_file says no")
	_close(s)


func test_native_bridge_paths_and_busy() -> void:
	var dir: String = "/tmp/cache_dir"
	check(NativeBridge.is_under("/tmp/cache_dir/share/card.png", dir), "a file in the cache")
	for bad: String in ["/tmp/cache_dir", "/tmp/cache_dir/", "/tmp/cache_dirx/card.png", "/tmp/other/card.png",
			"/tmp/cache_dir/../card.png", "/tmp/cache_dir/./card.png", "/tmp/cache_dir//card.png", ""]:
		check(not NativeBridge.is_under(bad, dir), "refused: %s" % bad)
	check(not NativeBridge.is_share_path("user://card.png"), "user:// is not the cache")
	var fake := FakeBridge.new()
	var b := NativeBridge.new(fake)
	var card: String = OS.get_cache_dir().path_join("card.png")
	check(b.supported, "the fake is supported")
	check_eq(b.share_image("user://card.png"), ERR_FILE_BAD_PATH, "a path outside the cache")
	check_eq(b.share_image(card), OK, "the sheet opens")
	check_eq(b.share_image(card), ERR_BUSY, "one sheet at a time")
	check_eq(fake.calls, [card] as Array[String], "the backend saw one call, the path alone (no caption)")
	var got: Array = []
	b.share_finished.connect(func(done: bool) -> void: got.append(done))
	fake.close_sheet(false)
	check(not b.is_sharing() and got == [false], "closed with nothing sent")
	check_eq(b.share_image(card), OK, "and it can open again")


func test_session_records_a_completed_share() -> void:
	var s: GameSession = _session("bridge_share")
	var fake := FakeBridge.new()
	s.use_native_bridge(NativeBridge.new(fake))
	var st: SettingsStore = s.get_settings()
	st.share_unanswered = 2
	st.share_pause_until_unix = T0 + 86400
	var card: String = OS.get_cache_dir().path_join("card.png")
	check(s.share_file(card), "the sheet opens")
	fake.close_sheet(false)
	check_eq([st.last_share_unix, st.share_unanswered], [0, 2], "a cancel changes nothing")
	_clock(s).advance(H)
	check(s.share_file(card), "again")
	fake.close_sheet(true)
	check_eq([st.last_share_unix, st.share_unanswered, st.share_pause_until_unix],
		[_clock(s).real_now_unix(), 0, 0], "a completed share: last_share_unix, and the backoff clears")
	var back := SettingsStore.new(st.path)
	back.load_settings()
	check_eq(back.last_share_unix, _clock(s).real_now_unix(), "and it is saved")
	_close(s)


func test_a_notification_tap_waits_for_session_ready() -> void:
	var dir: String = fresh_dir("tap_cold")
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	var fake := FakeBridge.new()
	s.use_native_bridge(NativeBridge.new(fake))
	fake.tap(&"warning_signs")
	fake.tap(&"share_nudge")
	check_eq(s.pending_notification_open(), &"share_nudge", "a cold start's tap waits, the latest one")
	s.boot()
	check_eq(s.pending_notification_open(), &"", "sent right after session_ready")
	fake.tap(&"share_nudge")
	check_eq(s.pending_notification_open(), &"", "in the foreground it goes at once")
	s.on_background()
	fake.tap(&"share_nudge")
	check_eq(s.pending_notification_open(), &"share_nudge", "in the background it waits")
	s.on_resume()
	check_eq(s.pending_notification_open(), &"", "sent right after resumed")
	s.on_background()
	fake.tap(&"share_nudge")
	check_eq(s.erase_all_data(), OK, "erase")
	check_eq(s.pending_notification_open(), &"", "erase drops it")
	_close(s)


# ------------------------------------------------------------------ the text step (architecture §18.4)
func test_text_size_map() -> void:
	var rows: Array = [
		["", 1.0], ["nonsense", 1.0], ["UICTContentSizeCategoryXS", 1.0], ["UICTContentSizeCategoryL", 1.0],
		["UICTContentSizeCategoryXL", 1.25], ["UICTContentSizeCategoryXXL", 1.25],
		["UICTContentSizeCategoryXXXL", 1.5], ["UICTContentSizeCategoryAccessibilityM", 1.5],
		["UICTContentSizeCategoryAccessibilityXXXL", 1.5],
	]
	for r: Array in rows:
		check_eq(TextSizeMap.step_for(r[0]), r[1], "step for \"%s\"" % r[0])
	var s: GameSession = _session("text_step")
	check_eq(s.text_size_step(), 1.0, "the stand-in gives 1.0")
	var fake := FakeBridge.new()
	s.use_native_bridge(NativeBridge.new(fake))
	fake.category = "UICTContentSizeCategoryXXL"
	check_eq(s.check_text_size(), 1.25, "read again (boot and focus-in)")
	check_eq(s.text_size_step(), 1.25, "kept")
	_close(s)


# ------------------------------------------------------------------ the spill line (mechanics §17.4)
func test_the_spill_line_comes_before_the_next_actions_own_entries() -> void:
	check_eq([GameSession.spill_grams(10.0), GameSession.spill_grams(14.9), GameSession.spill_grams(15.0),
		GameSession.spill_grams(235.22), GameSession.spill_grams(419.7558)], [10, 10, 20, 240, 420],
		"rounded to 10 g, half up")
	var s: GameSession = _session("spill_line")
	var n0: int = s.get_journal().size()
	s._starter.mass_g = 400.0
	s._starter.rise = 2.0
	s._starter.peak_rise = 2.0
	var r: ActionResult = s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0))
	check(r.ok, "the next feed")
	var new: Array[JournalEntry] = s.get_journal().slice(n0)
	check_eq(new[0].kind, &"spill", "the spill line first")
	check_eq([new[0].text_key, new[0].args, new[0].data.get("body_key")],
		[&"JOURNAL_LOG_SPILL", {"grams": 10}, "JOURNAL_LOG_SPILL_BODY"], "11.75 g reads as about 10 g")
	check_close(DictReader.float_of(new[0].data.get("spilled_g")), 11.75, 0.0, 1e-9, "the exact total in data")
	var kinds: Array = []
	for e: JournalEntry in new:
		kinds.append(e.kind)
	check(kinds.find(&"feed") > 0 and kinds.count(&"spill") == 1, "then the feed's own entry: %s" % [kinds])
	var m: int = s.get_journal().size()
	s._starter.mass_g = 400.0
	s._starter.rise = 1.97
	s._starter.peak_rise = 1.97
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "a feed after 5.84 g ran over")
	var little: JournalEntry = s.get_journal()[m]
	check_eq([little.kind, little.text_key, little.args], [&"spill", &"JOURNAL_LOG_SPILL_LITTLE", {}],
		"from 5 g to under 10 g: a little")
	var k: int = s.get_journal().size()
	s._starter.mass_g = 400.0
	s._starter.rise = 1.96
	s._starter.peak_rise = 1.96
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "a feed after 3.83 g")
	check_eq(s.get_journal()[k].kind, &"feed", "under the line: no spill line")
	var j: int = s.get_journal().size()
	s._starter.mass_g = 400.0
	s._starter.peak_rise = 2.0
	s._starter.moldy = true
	s._refresh()
	check(s.apply(DiscardStarterAction.to_empty_jar()).ok, "a discard")
	check_eq(s.get_journal()[j].kind, &"spill", "a discard gets the spill line before its own entry too")
	_close(s)


func test_rose_over_top_has_no_journal_line_at_admission() -> void:
	var s: GameSession = _session("rose_over_top")
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "a feed")
	s._starter.mass_g = SimConstants.BRIM_G
	var n0: int = s.get_journal().size()
	for i: int in 90:
		_clock(s).advance(60)
		s.tick()
	check(Sim.overflow_g(s._starter) >= SimConstants.SPILL_LINE_G, "it ran over the line")
	check(s._ledger.last_fired_unix.has(&"rose_over_top"), "rose_over_top was admitted")
	var journal_ids: Array = []
	for e: JournalEntry in s.get_journal().slice(n0):
		journal_ids.append(e.data.get("event_id", ""))
	check(not journal_ids.has("rose_over_top"), "no journal line at admission")
	var n1: int = s.get_journal().size()
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "the next feed")
	check_eq(s.get_journal()[n1].kind, &"spill", "the line comes with the next action")
	_close(s)


# ------------------------------------------------------------------ the retired discard (architecture §18.6)
func test_a_start_over_keeps_ms_spare_for_the_first_loss() -> void:
	var first: GameSession = _session("retire_first_run", false)
	check_eq(first.apply(DiscardStarterAction.to_empty_jar(&"retired")).reason_key, GameSession.NOT_READY_KEY,
		"never before naming")
	_close(first)
	var s: GameSession = _session("retire")
	check(not s.can_start_over(), "wave 0 stub: the flow lands in wave 2")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	check_eq(s.apply(DiscardStarterAction.to_empty_jar(&"retired")).reason_key, GameSession.NOT_READY_KEY,
		"never during a feed")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, false)
	check_eq(s.restart_preset(), &"first_restart", "no loss yet: M.'s spare waits")
	check(s.apply(DiscardStarterAction.to_empty_jar(&"retired")).ok, "start over")
	var m: Memorial = s.get_memorials()[s.get_memorials().size() - 1]
	check_eq([m.cause, m.cause_key(), m.shows_tip()], [&"retired", &"MEMORIAL_CAUSE_RETIRED", false],
		"a retired memorial")
	check_eq(s.restart_preset(), &"restart", "a start over always restarts from a friend's starter")
	check(s.apply(StartAgainAction.new("Pip")).ok, "the next starter")
	check_eq(s.restart_preset(), &"first_restart", "the first mold loss still gets M.'s spare")
	_close(s)


func test_share_nudge_defaults_plan_nothing_before_the_offer() -> void:
	var prefs := ShareNudgePrefs.from_settings(SettingsStore.new("user://nowhere.cfg"), true, T0)
	check_eq([prefs.enabled, prefs.time_min, prefs.permission_granted, prefs.offer_seen], [true, 1080, true, false],
		"prefs from settings")
	var s: StarterState = SimFixtures.mature()
	s.name = "Bubbles"
	var plan: ShareNudgePlan = Notifier.plan_share(s, EnvironmentState.at_location(&"counter"), ForwardRun.new(),
		prefs, T0, 0, 0)
	check_eq([plan.fire_unix, plan.skip_reason], [0, &"offer_not_seen"], "wave 1: nothing before the offer card")
	check_eq(Notifier.SHARE_ID, "share_nudge", "its id")


# ------------------------------------------------------------------ D-129
func test_a_catch_up_job_settles_the_feeds_reference_first() -> void:
	if not require(&"p6d_core"):
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if not tree.root.is_inside_tree():
		await tree.process_frame
	var dir: String = fresh_dir("d129")
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	tree.root.add_child(s)
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	check(s.apply(_feed(50.0, {&"spelt": 100.0}, 0.0)).ok, "a crumb feed starts its reference on a thread")
	check(s._ref_run != null, "the reference is still out")
	var waiting: StarterState = s._history.feed_ref_pending()
	var eager: int = Forecast.reference_at_peak_s(waiting.copy())
	s._foreground = false
	_clock(s).advance(4 * H)
	s.resume_async()
	check(s.is_catching_up(), "a long absence starts a job")
	check(s._ref_run == null, "the reference settled before the job copied the history")
	check_eq(s._job.history.feed_ref_at_peak_s, eager, "the job's history carries its value")
	s.wait_for_catch_up()
	check_eq(s._history.feed_ref_at_peak_s, eager, "and the history after the job")
	_close(s)
