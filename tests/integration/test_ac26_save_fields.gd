extends SliceCase
## AC-26.1: every Phase 4 saved field survives save and load bit for bit (SAVE-01), and the save.prev fallback
## (SAVE-03), and a corrupt value in any of them is quarantined like any other (SAVE-05), with no logged error
## (SAVE-20: the runner's logger fails the test on any).
## Three real game moments, each closed and relaunched at the same instant, then relaunched from save.prev with
## save.json made corrupt:
## - just named on the tour path (history.onboarding_path),
## - a rich mid-game: the 14-day trait ring with warm and cool hours, a revealed trait, the unlocks, the feed
##   reference time, an open merge window (the newest journal line is a merged move), notifications on,
## - the empty jar after a discard, with its memorial.
## The notification's pending id is the constant Notifier.WARNING_ID and lives in the OS (the stand-in backend),
## never in the save: the opt-in persists in settings.cfg, and a relaunch cancels the pending one (AC-20.4).

const RNG_SEED: int = 2626


func test_ac_26_1_tour_adoption_round_trip() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = phone("rt_tour")
	h.launch()
	h.session.begin_demo()
	h.session.play_demo()
	check(h.session.adopt_starter(null, SliceHarness.STARTER_NAME).ok, "named on the tour")
	check_eq(h.session.get_history().onboarding_path, &"tour", "precondition: the path is set")
	_round_trip(h, "tour")
	check_eq(h.session.get_history().onboarding_path, &"tour", "the path is back after both relaunches")


func test_ac_26_1_rich_mid_game_round_trip_and_corrupt_new_fields() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = _rich_phone("rt_rich")
	var hist: PlayerHistory = h.session.get_history()
	check(hist.daily.size() >= 13, "precondition: the trait ring (%d days)" % hist.daily.size())
	check(hist.daily.any(func(b: DailyBucket) -> bool: return b.hours_warm > 0.0), "precondition: warm hours")
	check(hist.daily.any(func(b: DailyBucket) -> bool: return b.hours_cool > 0.0), "precondition: cool hours")
	check(hist.dominant_trait != &"" and hist.trait_since_unix > 0, "precondition: a revealed trait")
	check(hist.unlocks.size() >= 4, "precondition: the steady unlocks (%s)" % str(hist.unlocks.keys()))
	check(hist.feed_ref_at_peak_s > 0, "precondition: a feed reference time")
	var newest: JournalEntry = h.session.get_journal().back()
	check(newest.kind == &"environment" and DictReader.float_of(newest.data.get("merged_moves", 1)) >= 2.0,
		"precondition: the newest line is a merged move (the merge window is open)")
	check(h.settings.notifications, "precondition: notifications on")
	_round_trip(h, "rich")
	check(h.settings.notifications, "notifications still on after the relaunches")
	check(not h.notifier_backend.pending.has(Notifier.WARNING_ID), "and the pending one was cancelled on return")
	# After the relaunch inside the window, a move still merges into the reloaded line.
	var lines: int = h.session.get_journal().size()
	check(h.apply(SetEnvironmentAction.to_location(&"counter")).ok, "a move after the round trip")
	check_eq(h.session.get_journal().size(), lines, "it merges into the reloaded line")
	# Corrupt values in the new fields: each save.json is quarantined and save.prev loads, with no error.
	var good: String = SliceHarness.payload_text(h.session.build_payload())
	h.close()
	var stored: Dictionary = _stored_payload(h)
	# The control: the same payload, unchanged, written the same way, loads from save.json with nothing quarantined.
	var ctl: SliceHarness = phone("corrupt_control")
	QaTemp.copy_files(h.dir, ctl.dir)
	QaTemp.remove(ctl.path(SaveStore.QUARANTINE_DIR))
	ctl.clock.set_now(h.clock.now_unix())
	QaTemp.write(ctl.path(SaveStore.FILE_MAIN), SaveCodec.encode(stored.duplicate(true)))
	ctl.launch()
	check_eq(ctl.quarantined().size(), 0, "control: an unchanged payload written this way loads from save.json")
	check_eq(SliceHarness.payload_text(ctl.session.build_payload()), good, "control: bit for bit")
	var cases: Dictionary[String, Callable] = {
		"an unknown dominant trait": func(p: Dictionary) -> void: p["history"]["dominant_trait"] = "grumpy",
		"an unknown past trait": func(p: Dictionary) -> void: p["history"]["past_traits"] = ["grumpy"],
		"an unknown trait challenger": func(p: Dictionary) -> void: p["history"]["trait_challenger"] = "moody",
		"trait_since_unix as text": func(p: Dictionary) -> void: p["history"]["trait_since_unix"] = "soon",
		"an unknown unlock": func(p: Dictionary) -> void: p["history"]["unlocks"]["saffron"] = T0,
		"an unlock time as text": func(p: Dictionary) -> void: p["history"]["unlocks"]["rye"] = "today",
		"an unknown onboarding path": func(p: Dictionary) -> void: p["history"]["onboarding_path"] = "sideways",
		"warm hours as text": func(p: Dictionary) -> void: p["history"]["daily"][0]["hours_warm"] = "lots",
		"a bucket as a number": func(p: Dictionary) -> void: p["history"]["daily"][0] = 7,
		"the feed reference as text": func(p: Dictionary) -> void: p["history"]["feed_ref_at_peak_s"] = "later",
		"the empty flag as text": func(p: Dictionary) -> void: p["starter"]["empty"] = "yes",
	}
	for label: String in cases:
		var c: SliceHarness = phone("corrupt_%d" % c_index(cases, label))
		QaTemp.copy_files(h.dir, c.dir)
		QaTemp.remove(c.path(SaveStore.QUARANTINE_DIR))
		c.clock.set_now(h.clock.now_unix())
		var p: Dictionary = stored.duplicate(true)
		cases[label].call(p)
		QaTemp.write(c.path(SaveStore.FILE_MAIN), SaveCodec.encode(p))
		c.launch()
		check(not c.session.is_first_run(), "%s: not a new game" % label)
		var q: PackedStringArray = c.quarantined()
		check(q.size() == 1 and q[0].ends_with("_" + SaveStore.FILE_MAIN), "%s: save.json quarantined (%s)" % [label, str(q)])
		check_eq(SliceHarness.payload_text(c.session.build_payload()), good, "%s: save.prev loads bit for bit" % label)
		c.dispose()


func test_ac_26_1_empty_jar_round_trip() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = phone("rt_empty")
	h.launch_fixture("res://tests/unit/ui/fixtures/moldy.json")
	check(h.apply(DiscardStarterAction.to_empty_jar()).ok, "discarded to the empty jar")
	check(h.session.is_jar_empty() and h.session.get_memorials().size() == 1, "precondition: empty, one memorial")
	_round_trip(h, "empty jar")
	check(h.session.is_jar_empty(), "still the empty jar after both relaunches")
	# A memorial with an unknown trait is quarantined like any other bad value.
	var good: String = SliceHarness.payload_text(h.session.build_payload())
	h.close()
	var p: Dictionary = _stored_payload(h)
	var m: Dictionary = p["memorials"][0]
	m["trait_id"] = "grumpy"
	var c: SliceHarness = phone("rt_empty_corrupt")
	QaTemp.copy_files(h.dir, c.dir)
	QaTemp.remove(c.path(SaveStore.QUARANTINE_DIR))
	c.clock.set_now(h.clock.now_unix())
	QaTemp.write(c.path(SaveStore.FILE_MAIN), SaveCodec.encode(p))
	c.launch()
	check_eq(c.quarantined().size(), 1, "an unknown memorial trait: save.json quarantined")
	check_eq(SliceHarness.payload_text(c.session.build_payload()), good, "and save.prev loads bit for bit")


## Close and relaunch at the same instant: the payload without meta is identical, and so are the settings.
## Then make save.json corrupt and relaunch: save.prev holds the same payload.
func _round_trip(h: SliceHarness, label: String) -> void:
	var before: String = SliceHarness.payload_text(h.session.build_payload())
	var settings_before: String = FileAccess.get_file_as_string(h.path("settings.cfg"))
	h.close()
	h.reopen_at(h.clock.now_unix())
	check_eq(SliceHarness.payload_text(h.session.build_payload()), before, "%s: save and load, bit for bit" % label)
	check_eq(FileAccess.get_file_as_string(h.path("settings.cfg")), settings_before, "%s: settings unchanged" % label)
	h.kill()
	var bad: PackedByteArray = h.bytes_of(SaveStore.FILE_MAIN)
	bad[bad.size() / 2] = bad[bad.size() / 2] ^ 0x08
	QaTemp.write(h.path(SaveStore.FILE_MAIN), bad)
	h.launch()
	check_eq(SliceHarness.payload_text(h.session.build_payload()), before, "%s: the save.prev fallback, bit for bit" % label)
	check_eq(h.quarantined().size(), 1, "%s: the corrupt save.json quarantined" % label)


## The payload as Session saves it (build_payload's object form), from a launch at the phone's clock, deep-copied
## for editing. The launch leaves save.json and save.prev holding the same state.
func _stored_payload(h: SliceHarness) -> Dictionary:
	var s: GameSession = h.launch()
	var p: Dictionary = s.build_payload().duplicate(true)
	h.kill()
	return p


static func c_index(cases: Dictionary, label: String) -> int:
	return cases.keys().find(label)


## A mid-game phone: a starter just below steady with a 13-day ring of warm and cool days, notifications on,
## then a feed that reveals the trait and opens the steady unlocks, a window-sill stay, and two quick moves.
func _rich_phone(label: String) -> SliceHarness:
	var h: SliceHarness = phone(label)
	var s: StarterState = SliceHarness.mature()
	s.maturity = 0.329
	check_eq(h.seed_save(s, null, RNG_SEED), OK, label + ": seeded")
	var p: Dictionary = _stored_payload(h)
	var hist := PlayerHistory.new()
	for k: int in range(13, 0, -1):
		var b := DailyBucket.new()
		b.day_key = LocalDay.day_key(T0 - k * DAY, 0)
		b.hours = 24.0
		b.hours_warm = 14.0 if k % 2 == 0 else 0.0
		b.hours_cool = 0.0 if k % 2 == 0 else 9.0
		b.feeds = 2
		b.ratio_sum = 2.0
		b.changes = k % 3
		hist.daily.append(b)
	p["history"] = hist.to_dict()
	QaTemp.remove(h.dir)
	DirAccess.make_dir_recursive_absolute(h.dir)
	check_eq(SaveStore.new(h.dir).save(p), OK, label + ": the ring written")
	h.launch()
	check(h.session.set_notifications_enabled(true), label + ": notifications on")
	check(h.apply(feed_111()).ok, label + ": the feed that crosses steady")
	h.play(2 * HOUR)
	check(h.apply(SetEnvironmentAction.to_location(&"window_sill")).ok, label + ": to the sill")
	h.play(HOUR)
	check(h.apply(SetEnvironmentAction.to_location(&"proofing_box", 27.0)).ok, label + ": to the box")
	h.clock.advance(30)
	check(h.apply(SetEnvironmentAction.to_location(&"warm_spot")).ok, label + ": and on, inside the window")
	return h
