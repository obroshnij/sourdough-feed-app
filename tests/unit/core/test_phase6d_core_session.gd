extends CoreCase
## Phase 6D core, Session side (p6d_core; architecture §17.6, §17.7; mechanics §16.8, §16.11; game-copy §11;
## progression §3, §5): all four bags, the adjust path, the free feed line, the timing comparison and its
## feed_u, the routine note, the flour lessons, the frame-cap sources, the deferred lid-on save, the new settings
## keys and the --qa-hand-feed points. Owner: T1.

const DAY_S: int = 86400


func _adopted(case_name: String, path: StringName = &"skip", settings: SettingsStore = null) -> GameSession:
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(fresh_dir(case_name)), settings)
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", path)).ok, "adopt")
	return s


static func _feed(kept: float, flours: Dictionary, water: float) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	for id: Variant in flours:
		a.flour_g[StringName(str(id))] = float(flours[id])
	a.water_g = water
	return a


func _clock(s: GameSession) -> FakeClock:
	return s._clock


func _kind_counts(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	for e: JournalEntry in s.get_journal():
		out[e.kind] = int(out.get(e.kind, 0)) + 1
	return out


func _rng_state(s: GameSession) -> String:
	var rng: Dictionary = s.build_payload()["rng"]
	return str(rng["sim_state"])


func test_all_four_bags_stand_on_the_counter() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _adopted("bags", &"tour")
	check_eq(s.counter_bags(), SimConstants.FLOUR_IDS, "all four from the first feed (D-116, QA-P6-38)")
	check_eq(s.begin_feed().bags, SimConstants.FLOUR_IDS, "and the draft's bags")
	s.free()


func test_an_adjust_draws_nothing_and_writes_one_entry() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _adopted("adjust")
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "a feed first")
	_clock(s).advance(2 * 3600)
	var h: PlayerHistory = s.get_history()
	var last: Dictionary = h.last_feed.duplicate(true)
	var feeds: int = h.real_feeds
	var rng: String = _rng_state(s)
	var u: float = s.get_starter().feed_u
	var mass: float = s.get_starter().mass_g
	var out: FeedAction = _feed(mass - 20.0, {}, 0.0)
	var before: Dictionary = _kind_counts(s)
	var r: ActionResult = s.apply(out)
	check(r.ok, "a pour-out with no flour applies")
	check_eq([_rng_state(s), s.get_starter().feed_u], [rng, u], "no RNG draw, feed_u kept")
	check_eq([h.last_feed, h.real_feeds], [last, feeds], "no feed rule: last_feed and the count stay")
	var after: Dictionary = _kind_counts(s)
	check_eq([after.get(&"adjust", 0), after.get(&"feed", 0), after.get(&"hooch", 0)],
		[before.get(&"adjust", 0) + 1, before.get(&"feed", 0), before.get(&"hooch", 0)], "one adjust entry, no feed")
	var e: JournalEntry = r.journal_entry
	check_eq([e.kind, e.text_key, e.args], [&"adjust", &"JOURNAL_LOG_ADJUST_OUT", {"grams": 20, "water_g": 0}],
		"kind adjust, the pour-out line")
	check_eq(s.feed_compare(), {"key": &"", "hours": 0}, "an adjust never compares")
	var water: FeedAction = _feed(s.get_starter().mass_g, {}, 12.4)
	check(s.apply(water).ok, "water alone")
	e = s.get_journal()[s.get_journal().size() - 1]
	check_eq([e.text_key, e.args], [&"JOURNAL_LOG_ADJUST_WATER", {"grams": 0, "water_g": 12}], "the water line")
	# Through the draft: a pour-out and a stir reads _OUT_STIR, a stir alone _STIR (game-copy §11).
	var d: JarDraft = s.begin_feed()
	d.lid_off = true
	d.pour_out(15.0)
	d.stir_to(1.0)
	check(s.apply(d.to_action()).ok, "a pour-out and a stir")
	e = s.get_journal()[s.get_journal().size() - 1]
	check_eq([e.text_key, e.args.get("grams")], [&"JOURNAL_LOG_ADJUST_OUT_STIR", 15], "poured out and stirred")
	d = s.begin_feed()
	d.lid_off = true
	d.stir_to(1.0)
	check(s.apply(d.to_action()).ok, "a stir alone")
	e = s.get_journal()[s.get_journal().size() - 1]
	check_eq(e.text_key, &"JOURNAL_LOG_ADJUST_STIR", "the stir line")
	check(JournalEntry.KINDS.has(&"adjust"), "adjust is a journal kind")
	s.free()


func test_the_free_feed_line_fits_any_grams() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _adopted("free_line")
	var blend: FeedAction = _feed(50.0, {&"white_bread": 35.0, &"rye": 15.0}, 50.0)
	check(s.apply(blend).ok, "a blend applies")
	var e: JournalEntry = null
	for j: JournalEntry in s.get_journal():
		if j.kind == &"feed":
			e = j
	check(e != null and [&"JOURNAL_LOG_FEED_FREE", &"JOURNAL_LOG_FEED_FREE_AT_PEAK"].has(e.text_key),
		"the free line")
	check_eq(e.args, {
		"ratio": "1:1:1", "pct": roundi(s.get_starter().culture_hydration),
		"flours": [[70, "FLOUR_WHITE_BREAD"], [30, "FLOUR_RYE"]], "keep_g": 50,
	}, "ratio, the jar's hydration after the feed, the shares largest first, the keep")
	var one: Dictionary = GameSession.feed_line_args(_feed(5.0, {&"spelt": 97.5}, 0.2), 33.0)
	check_eq(one, {"ratio": "1:20:<0.1", "pct": 33, "flours": "FLOUR_SPELT", "keep_g": 5},
		"one flour is its name, an edge feed fits")
	var shown: String = Keys.format(&"JOURNAL_LOG_FEED_FREE", GameSession.feed_line_args(blend, 100.0))
	check_eq(shown, "Fed 1:1:1 at 100%% water, 70%% %s, 30%% %s. Kept 50 g." % [tr(&"FLOUR_WHITE_BREAD"),
		tr(&"FLOUR_RYE")], "Keys.format joins the shares with JOURNAL_FLOUR_SHARE")
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(e.to_dict()))
	var loaded: JournalEntry = JournalEntry.from_dict(parsed)
	check(loaded != null, "the entry loads")
	if loaded != null:
		check_eq(Keys.format(loaded.text_key, loaded.args), Keys.format(e.text_key, e.args), "the same line after a save")
	s.free()


func test_feed_compare_uses_the_commits_feed_u() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _adopted("compare")
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "the first feed")
	check_eq(s.feed_compare(), {"key": &"", "hours": 0}, "never on the first feed ever")
	_clock(s).advance(13 * 3600)
	s.on_resume()
	var before: StarterState = s.get_starter().copy()
	var env: EnvironmentState = s.get_environment().copy()
	var plan: FeedAction = s.repeat_feed_action()
	var big: FeedAction = _feed(20.0, {&"white_bread": 90.0}, 90.0)
	check(s.apply(big).ok, "a changed feed")
	var u: float = s.get_starter().feed_u
	var got: Dictionary = s.feed_compare()
	check_eq(got, Forecast.compare(before, env, big, plan, u), "this feed and the plan, both at the drawn feed_u")
	check_eq(got.get("key"), &"FEED_COMPARE_LATER", "1:4.5:4.5 peaks later than 1:1:1")
	check(int(got.get("hours", 0)) >= 1, "at least 1 h")
	var e: JournalEntry = null
	for j: JournalEntry in s.get_journal():
		if j.kind == &"feed":
			e = j
	check_eq(DictReader.float_of(e.data.get("feed_u")), u, "the same u the journal records")
	# Same recipe, same u: exactly 0, at any u. Different u alone would move the peak (the jitter), which the
	# comparison must never show.
	for uu: float in [0.0, 0.37, 1.0]:
		check_eq(Forecast.compare(before, env, plan, plan, uu), {"key": &"FEED_COMPARE_SAME", "hours": 0},
			"the plan against itself at u %s" % uu)
	check(Forecast.peak_s_at(before, env, plan, 0.0) != Forecast.peak_s_at(before, env, plan, 1.0),
		"u alone moves the peak, so sharing it matters")
	s.free()


func test_feed_compare_stays_quiet_when_nothing_changed_or_in_the_fridge() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _adopted("compare_quiet")
	var usual: FeedAction = _feed(50.0, {&"white_bread": 50.0}, 50.0)
	check(s.apply(usual).ok, "a feed")
	_clock(s).advance(12 * 3600)
	check(s.apply(_feed(50.0, {&"white_bread": 52.0}, 51.0)).ok, "the same routine, a few grams off")
	check_eq(s.feed_compare().get("key"), &"", "no change by progression §5's rule: no line")
	_clock(s).advance(3600)
	check(s.apply(SetEnvironmentAction.to_location(&"fridge")).ok, "into the fridge")
	check(s.apply(_feed(20.0, {&"white_bread": 90.0}, 90.0)).ok, "a changed feed in the fridge")
	check_eq(s.feed_compare().get("key"), &"", "no line in the fridge")
	s.free()


func test_routine_note_due() -> void:
	if not require(&"p6d_core"):
		return
	var settings := SettingsStore.new(fresh_dir("routine_settings") + "/settings.cfg")
	var s: GameSession = _adopted("routine", &"skip", settings)
	for i: int in 3:
		if i > 0:
			_clock(s).advance(DAY_S)
		check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "feed %d" % i)
	check(s.routine_note_due(), "3 feeds a day apart at 1:1:1: due")
	var now: int = _clock(s).now_unix()
	settings.routine_note_unix = now - DAY_S
	check(not s.routine_note_due(), "shown a day ago: not due")
	settings.routine_note_unix = now - 7 * DAY_S
	check(s.routine_note_due(), "7 days ago: due again")
	settings.routine_note_unix = now + 3600
	check(s.routine_note_due(), "a time later than now is stale (QA-P6-36)")
	settings.routine_note_unix = 0
	_clock(s).advance(DAY_S)
	check(s.apply(_feed(20.0, {&"white_bread": 90.0}, 90.0)).ok, "a big feed")
	check(not s.routine_note_due(), "flour / kept 4.5 is at or over 3.2: not due")
	check_eq(Traits.ROUTINE_RATIO, s.get_feed_recipe().routine_big_ratio, "traits and the note share 3.2")
	s.free()


func test_flour_lessons_come_with_the_first_real_share() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _adopted("lessons", &"tour")
	check(s.is_unlocked(&"rye") and s.is_unlocked(&"hydration"), "lessons are open from the start")
	check(s.apply(_feed(50.0, {&"white_bread": 46.0, &"spelt": 4.0}, 50.0)).ok, "8% spelt")
	check(not s.get_history().unlocks.has(&"spelt"), "under 10%: no lesson")
	_clock(s).advance(12 * 3600)
	check(s.apply(_feed(50.0, {&"white_bread": 45.0, &"rye": 5.0}, 50.0)).ok, "10% rye")
	check(s.get_history().unlocks.has(&"rye"), "10%: the rye lesson")
	var line: JournalEntry = null
	for e: JournalEntry in s.get_journal():
		if e.kind == &"milestone" and str(e.data.get("milestone", "")) == "lesson":
			line = e
	check(line != null, "a lesson line")
	if line != null:
		check_eq([line.text_key, line.data], [&"LESSON_RYE_LINE",
			{"milestone": "lesson", "lesson": "rye", "body_key": "LESSON_RYE_BODY"}], "the lesson's keys and shape")
	var none: Dictionary[StringName, int] = {}
	check(Unlocks.lesson_flours(none, _feed(5.0, {}, 10.0)).is_empty(), "an adjust gives none")
	s.free()


func test_frame_cap_sources() -> void:
	if not require(&"p6d_core"):
		return
	var was: int = Engine.max_fps
	var s := GameSession.new()
	s.on_frame_cap_held(&"view", true)
	check_eq(Engine.max_fps, s.active_fps(), "a held source raises the cap")
	s.on_frame_cap_held(&"ui", true)
	check_eq(Engine.max_fps, s.feed_fps(), "the feed's hold raises it to the feed's rate (D-124)")
	s.on_frame_cap_held(&"view", false)
	check_eq(s.frame_cap_sources(), [&"ui"] as Array[StringName], "one letting go keeps the other")
	s.on_frame_cap_held(GameSession.LEGACY_CAP_SOURCE, true)
	s.on_frame_cap_held(&"ui", false)
	check_eq(s.frame_cap_sources(), [&"legacy"] as Array[StringName], "the legacy pair is a source")
	s.release_frame_caps()
	check(s.frame_cap_sources().is_empty(), "release_frame_caps() empties the set")
	s.free()
	Engine.max_fps = was
	var bus: GDScript = load("res://src/core/bus.gd")
	var found: bool = false
	for sig: Dictionary in bus.get_script_signal_list():
		if sig["name"] == "frame_cap_held":
			found = true
			var args: Array = sig["args"]
			check_eq([args.size(), args[0]["name"], args[1]["name"]], [2, "source", "held"], "its arguments")
	check(found, "Bus.frame_cap_held exists")


## D-124 (OD-65): the rule, pure. The screen's rate, rounded and capped at 120, when it is 120 Hz or more.
func test_d124_feed_fps_for_the_screen_rate() -> void:
	if not require(&"p6d_core"):
		return
	var cases: Array[Array] = [
		[60.0, 60], [90.0, 60], [119.4, 60], [119.88, 120], [120.0, 120], [144.0, 120], [240.0, 120],
		[-1.0, 60], [0.0, 60],
	]
	for c: Array in cases:
		check_eq(GameSession.feed_fps_for(float(c[0])), int(c[1]), "%.2f Hz" % float(c[0]))
	var s := GameSession.new()
	var hz: int = roundi(DisplayServer.screen_get_refresh_rate())
	check_eq(s.screen_refresh_hz(), hz, "the display server's rate, rounded (%d here)" % hz)
	check_eq(s.feed_fps(), GameSession.feed_fps_for(hz), "feed_fps() applies the rule to it")
	s.set_screen_refresh_hz(120.0)
	check_eq(s.feed_fps(), 120, "a 120 Hz screen: 120")
	s.set_screen_refresh_hz(60.0)
	check_eq(s.feed_fps(), GameSession.ACTIVE_FPS, "a 60 Hz screen: 60")
	s.free()


## D-124: from the Feed tap (UiRoot's `ui` hold) until the props have left (World's `view` hold lets go after
## the ending), every hold gets the feed's rate. Before and after, and on a 60 Hz screen, active_fps().
func test_d124_the_feed_window_holds_the_screen_rate() -> void:
	if not require(&"p6d_core"):
		return
	var was: int = Engine.max_fps
	var s := GameSession.new()
	s.set_screen_refresh_hz(120.0)
	s.on_frame_cap_held(GameSession.LEGACY_CAP_SOURCE, true)
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "a touch before the feed: 60")
	s.on_frame_cap_held(GameSession.VIEW_CAP_SOURCE, true)
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "a view animation before the feed: 60")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	check(s.feed_cap_on(), "the Feed tap starts the feed's window")
	check_eq(Engine.max_fps, 120, "the Feed tap: 120")
	s.on_frame_cap_held(GameSession.LEGACY_CAP_SOURCE, false)
	s.on_frame_cap_held(GameSession.LEGACY_CAP_SOURCE, true)
	check_eq(Engine.max_fps, 120, "a touch-down during the feed keeps 120")
	s.on_frame_cap_held(GameSession.LEGACY_CAP_SOURCE, false)
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, false)
	check(s.feed_cap_on(), "the ending, with the props still leaving: still the feed's window")
	check_eq(Engine.max_fps, 120, "still 120 while the props leave")
	s.on_frame_cap_held(GameSession.VIEW_CAP_SOURCE, false)
	check(not s.feed_cap_on(), "the props have left: the window ends")
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "back to active_fps(), then idle as before")
	check(s.frame_cap_sources().is_empty(), "nothing holds")
	s.on_frame_cap_held(GameSession.VIEW_CAP_SOURCE, true)
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "a lift or turn after the feed: 60")
	s.on_frame_cap_held(GameSession.VIEW_CAP_SOURCE, false)
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, false)
	check(not s.feed_cap_on(), "an ending with no view hold ends the window at once")
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "60")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	s.on_frame_cap_held(GameSession.VIEW_CAP_SOURCE, true)
	s.release_frame_caps()
	check(not s.feed_cap_on(), "release_frame_caps() ends the window")
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "60")
	s.set_screen_refresh_hz(60.0)
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	check_eq(Engine.max_fps, GameSession.ACTIVE_FPS, "a feed on a 60 Hz screen: 60")
	s.release_frame_caps()
	s.free()
	Engine.max_fps = was


## D-124's window reads T3's and T2's source names. If either renames its source, the feed's rate would never
## start or would end with the counter, so this pins them.
func test_d124_the_cap_sources_match_the_ui_and_the_view() -> void:
	if not require(&"p6d_core"):
		return
	var ui: String = FileAccess.get_file_as_string("res://src/ui/ui_root.gd")
	check(ui.contains("bus.emit_signal(&\"frame_cap_held\", &\"%s\", held)" % GameSession.UI_CAP_SOURCE),
		"UiRoot holds the counter's cap as `%s`" % GameSession.UI_CAP_SOURCE)
	var world: String = FileAccess.get_file_as_string("res://src/view/world.gd")
	check(world.contains("const FRAME_CAP_SOURCE: StringName = &\"%s\"" % GameSession.VIEW_CAP_SOURCE),
		"World holds the view's cap as `%s`" % GameSession.VIEW_CAP_SOURCE)


func test_the_lid_on_save_waits_only_inside_the_tree() -> void:
	if not require(&"p6d_core"):
		return
	var s: GameSession = _adopted("deferred")
	var count: int = s.build_payload()["meta"]["save_count"]
	check(s.apply(_feed(50.0, {&"white_bread": 50.0}, 50.0)).ok, "a feed")
	check(not s.has_pending_save(), "outside the tree the save is written at once")
	check(int(s.build_payload()["meta"]["save_count"]) > count, "and counted")
	check(not s.flush_pending_save(), "nothing waits")
	s.free()


func test_settings_keys_and_qa_points() -> void:
	if not require(&"p6d_core"):
		return
	var path: String = fresh_dir("settings_6d") + "/settings.cfg"
	var a := SettingsStore.new(path)
	check_eq([a.routine_note_unix, a.counter_visits], [0, 0], "defaults")
	a.routine_note_unix = 1795651200
	a.counter_visits = 7
	check_eq(a.save_settings(), OK, "saved")
	var b := SettingsStore.new(path)
	b.load_settings()
	check_eq([b.routine_note_unix, b.counter_visits], [1795651200, 7], "read back")
	check_eq(b.erase(), OK, "erase")
	check_eq([b.routine_note_unix, b.counter_visits], [0, 0], "Erase all data resets both")
	for p: StringName in DevFlags.QA_HAND_FEED_POINTS:
		check_eq(DevFlags.parse_args(["--qa-hand-feed=%s" % p], true).qa_hand_feed, p, "point %s" % p)
	check_eq(DevFlags.QA_HAND_FEED_POINTS, [&"open", &"pour", &"flour", &"blend", &"water", &"stir", &"commit"]
		as Array[StringName], "QA-P6-39's seven points, in order")
	check_eq(DevFlags.parse_args(["--qa-hand-feed=nope"], true).qa_hand_feed, &"", "anything else is ignored")
	check_eq(DevFlags.parse_args(["--qa-hand-feed=blend"], false).qa_hand_feed, &"", "debug only")
