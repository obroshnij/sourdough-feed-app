extends CoreCase
## Every journal and event entry Session writes renders to finished text: the key exists, nested keys
## (flour, smell) are translated, and no `{placeholder}` is left for the player to see (game-copy §1.3, §11).
## Owner: T1.

var _key_shape: RegEx = RegEx.create_from_string("\\b[A-Z][A-Z0-9]*_[A-Z0-9_]+\\b")


func before_each() -> void:
	I18nLoader.load_all()


func _check_rendered(e: JournalEntry) -> void:
	var where: String = "%s entry %s" % [e.kind, e.text_key]
	if not check(e.text_key != &"", where + ": has a text key"):
		return
	for key: StringName in [e.text_key, e.body_key()]:
		if key == &"":
			continue
		check(TranslationServer.translate(key) != key, "%s: %s exists in the catalogs" % [where, key])
		var text: String = Keys.format(key, e.args)
		check(not text.contains("{") and not text.contains("}"), "%s: no leftover placeholder in \"%s\"" % [where, text])
		check(_key_shape.search(text) == null, "%s: no untranslated key in \"%s\"" % [where, text])


func test_every_journal_entry_renders() -> void:
	if not require(&"m4_save"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = session(fresh_dir("journal_copy"), clock)
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "naming the gifted starter")
	var feed: FeedAction = FeedAction.from_ratio(1.0, 1.0, &"whole_wheat")
	s.apply(feed)
	clock.advance(2 * 3600)
	s.apply(FeedAction.from_ratio(2.0, 2.0, &"white_bread"))
	clock.advance(3600)
	# 6D: a blend (a share list in {flours}) and an adjust (pour-out with no flour, kind `adjust`).
	var blend := FeedAction.new()
	blend.kept_g = 40.0
	blend.flour_g[&"white_bread"] = 35.0
	blend.flour_g[&"rye"] = 15.0
	blend.water_g = 50.0
	s.apply(blend)
	clock.advance(3600)
	var out := FeedAction.new()
	out.kept_g = s.get_starter().mass_g - 10.0
	out.water_g = 0.0
	s.apply(out)
	clock.advance(3600)
	s.apply(SmellAction.new())
	for kind: StringName in SimConstants.INSPECT_KINDS:
		s.apply(InspectAction.new(kind))
	s.apply(RenameAction.new("Bubbles"))
	for place: StringName in [&"warm_spot", &"window_sill", &"proofing_box", &"fridge"]:
		s.apply(SetEnvironmentAction.to_location(place))
		clock.advance(3 * 3600)
		s.tick()
	s.apply(SetEnvironmentAction.to_location(&"counter"))
	# The first fridge move fires off_to_nap, whose own journal line replaces the move line (game-copy §11). A
	# second one inside its 24 h cooldown writes the plain JOURNAL_LOG_MOVE_FRIDGE line (T4's fix).
	clock.advance(3600)
	s.tick()
	s.apply(SetEnvironmentAction.to_location(&"fridge"))
	clock.advance(3600)
	s.tick()
	s.apply(SetEnvironmentAction.to_location(&"counter"))
	s.on_background()
	clock.set_now(clock.now_unix() + 5 * 86400)
	s.on_resume()
	check_eq(s.get_snapshot().state, &"unhealthy", "5 days unfed at the counter")
	var rescue: FeedAction = FeedAction.from_ratio(1.0, 1.0, &"white_bread")
	rescue.hooch_choice = &"stir_in"
	s.apply(rescue)
	s.on_background()
	clock.set_now(clock.now_unix() + 14 * 86400)
	s.on_resume()
	check_eq(s.get_snapshot().state, &"moldy", "14 days unfed")
	s.apply(DiscardStarterAction.new("Second"))
	var kinds: Dictionary = {}
	var keys: Dictionary = {}
	for e: JournalEntry in s.get_journal():
		kinds[e.kind] = true
		keys[e.text_key] = true
		_check_rendered(e)
	for kind: StringName in [&"feed", &"environment", &"smell", &"inspect", &"state_change", &"rename", &"memorial",
			&"hooch", &"milestone", &"adjust"]:
		check(kinds.has(kind), "the script wrote a %s entry" % kind)
	for key: StringName in [&"JOURNAL_LOG_FEED_FREE", &"JOURNAL_LOG_FEED_FREE_AT_PEAK", &"JOURNAL_LOG_FEED_RESCUE",
			&"JOURNAL_LOG_ADJUST_OUT",
			&"JOURNAL_LOG_MOVE_FRIDGE", &"JOURNAL_LOG_MOVE_PROOFING_BOX", &"STATUS_DORMANT_COLD_WORD",
			&"STATUS_DORMANT_STARVED_WORD", &"JOURNAL_LOG_HOOCH_STIRRED", &"JOURNAL_DAY_ONE_TITLE",
			&"EVENT_OFF_TO_NAP_JOURNAL_TITLE"]:
		check(keys.has(key), "covered %s" % key)
	s.free()


func test_every_event_journal_entry_renders() -> void:
	if not require(&"m4_save"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = session(fresh_dir("event_copy"), clock)
	s.boot()
	var ids: Array[StringName] = []
	var f: FileAccess = FileAccess.open("res://src/i18n/en.csv", FileAccess.READ)
	f.get_csv_line()
	var title := RegEx.create_from_string("^EVENT_([A-Z0-9_]+)_JOURNAL_TITLE$")
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() > 0:
			var m: RegExMatch = title.search(row[0])
			if m != null:
				ids.append(StringName(m.get_string(1).to_lower()))
	check(ids.size() >= 6, "the catalog has the slice events, found %d" % ids.size())
	var events: Array[SimEvent] = []
	for id: StringName in ids:
		var e := SimEvent.new()
		e.id = id
		e.created_unix = T0
		# The payload convention agreed with T4 (SimEvent): time_unix fills {time}.
		e.payload = {"time_unix": T0 - 3600, "began_unix": T0 - 30 * 3600, "peak_rise": 2.1, "rise_word": "DOUBLE"}
		events.append(e)
	var before: int = s.get_journal().size()
	s._record_events(events)
	var journal: Array[JournalEntry] = s.get_journal()
	check_eq(journal.size() - before, ids.size(), "one journal entry per event")
	for i: int in range(before, journal.size()):
		_check_rendered(journal[i])
	s.free()


func test_feed_and_smell_args_use_the_copy_names() -> void:
	if not require(&"m4_save"):
		return
	var clock := FakeClock.new(T0)
	var s: GameSession = session(fresh_dir("args"), clock)
	s.boot()
	var r: ActionResult = s.apply(FeedAction.from_ratio(1.0, 1.0, &"whole_wheat"))
	check_eq(r.journal_entry.args, {"ratio": "1:1:1", "pct": 100, "flours": "FLOUR_WHOLE_WHEAT", "keep_g": 50},
		"feed args (6D's free line, game-copy §11)")
	check_eq(Keys.format(r.journal_entry.text_key, r.journal_entry.args).contains(String(TranslationServer.translate(&"FLOUR_WHOLE_WHEAT"))),
		true, "the flour's display name is shown")
	clock.advance(600)
	var smell: ActionResult = s.apply(SmellAction.new())
	check(smell.journal_entry != null and smell.journal_entry.args.has("smell"), "smell args")
	check_eq(GameAction.NAME_MAX_CHARS, 16, "names are 1 to 16 characters (ux-design §18)")
	check(not s.apply(RenameAction.new("Seventeen chars!!")).ok, "17 characters are refused")
	s.free()
