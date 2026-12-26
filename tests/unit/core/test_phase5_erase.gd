extends CoreCase
## "Erase all data" (D-062, ux-design §21.2): Session.erase_all_data(), SaveStore.erase_all() and
## SettingsStore.erase(). The files are gone, every notification is cancelled, and the game is at its first
## launch in the same run. Owner: T1.

const H: int = 3600


func before_each() -> void:
	I18nLoader.load_all()


func _boot(save_dir: String, settings_path: String, clock: Clock, notes: NotifierBackend = null) -> GameSession:
	var settings := SettingsStore.new(settings_path)
	settings.load_settings()
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(save_dir), settings, notes)
	s.boot()
	return s


func test_erase_all_data_returns_to_a_first_launch() -> void:
	var clock := FakeClock.new(T0)
	var dir: String = fresh_dir("p5_erase")
	var save_dir: String = dir + "/saves"
	var cfg: String = dir + "/settings.cfg"
	var notes := NotifierBackend.new()
	notes.supported = true
	var s: GameSession = _boot(save_dir, cfg, clock, notes)
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	check(s.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread")).ok, "feed")
	s.on_background()
	clock.advance(225 * H)
	s.on_resume()
	check_eq(s.get_snapshot().state, &"moldy", "a loss, for a memorial")
	check(s.apply(DiscardStarterAction.new("Juniper")).ok, "discard and restart")
	check(s.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread")).ok, "feed the new one")
	check(s.set_notifications_enabled(true), "alert on")
	var settings: SettingsStore = s.get_settings()
	settings.haptics = false
	settings.reduce_motion = true
	settings.alert_offer = SettingsStore.ALERT_OFFER_ARMED_AWAY
	s.save_settings()
	s.on_background()
	check(notes.pending.has(Notifier.WARNING_ID), "an alert is planned")
	clock.advance(H)
	s.on_resume()
	s.debug_send_test_notification(10)
	check(notes.pending.has(Notifier.TEST_ID), "and a dev test one")
	check_eq(s.get_memorials().size(), 1, "one memorial before")
	check(not s.get_journal().is_empty(), "a journal before")
	# Leftovers it must take too: a stray save.tmp, a quarantine set and the time-travel sandbox.
	write_text(save_dir + "/save.tmp", "partial")
	DirAccess.make_dir_recursive_absolute(save_dir + "/quarantine")
	write_text(save_dir + "/quarantine/1795651200_save.json", "bad")
	var sandbox: String = save_dir + GameSession.TIME_TRAVEL_SUFFIX
	DirAccess.make_dir_recursive_absolute(sandbox)
	write_text(sandbox + "/save.json", "x")
	check(FileAccess.file_exists(save_dir + "/save.prev") and FileAccess.file_exists(cfg), "files before")
	var order: Array[String] = []
	s.state_changed.connect(func(_snap: StarterSnapshot, _v: VisualParams) -> void: order.append("state"))
	s.data_erased.connect(func() -> void: order.append("erased"))
	check_eq(s.erase_all_data(), OK, "erased")
	check(notes.calls.has("cancel_all") and notes.pending.is_empty(), "every notification cancelled")
	for f: String in ["save.prev", "save.tmp", "quarantine"]:
		check(not FileAccess.file_exists(save_dir + "/" + f) and not DirAccess.dir_exists_absolute(save_dir + "/" + f),
			"%s is gone" % f)
	check(not DirAccess.dir_exists_absolute(sandbox), "the time-travel sandbox is gone")
	check(not FileAccess.file_exists(cfg), "settings.cfg is gone")
	var defaults := SettingsStore.new()
	check(settings.haptics == defaults.haptics and settings.reduce_motion == defaults.reduce_motion,
		"settings at defaults")
	check(not settings.notifications and not settings.notifications_asked, "the alert is off and never asked")
	check_eq(settings.alert_offer, SettingsStore.ALERT_OFFER_NONE, "the offer can come again")
	check(s.is_first_run() and not s.is_jar_empty(), "a new gifted starter with no name")
	check(s.get_journal().is_empty() and s.get_memorials().is_empty(), "no journal, no memorials")
	check(s.get_pending_events().is_empty(), "no events")
	var want: Array[String] = ["state", "erased"]
	check_eq(order, want, "state_changed, then data_erased, once each")
	check(FileAccess.file_exists(save_dir + "/save.json"), "one new save, as a first launch writes")
	check(not FileAccess.file_exists(save_dir + "/save.prev"), "and nothing older beside it")
	check_eq(s.save_settings(), OK, "the next settings change saves again")
	check(FileAccess.file_exists(cfg), "settings.cfg is back, with defaults")
	var erased_history: Dictionary = s.get_history().to_dict()
	s.free()
	# The relaunch is a first launch too, and matches a fresh install at the same moment.
	var again: GameSession = _boot(save_dir, cfg, clock)
	check(again.is_first_run(), "relaunch: still a first run")
	check(again.get_journal().is_empty() and again.get_memorials().is_empty(), "nothing came back")
	var fresh: GameSession = _boot(fresh_dir("p5_erase_fresh") + "/saves", dir + "/fresh.cfg", clock)
	check_eq(again.get_journal().size(), fresh.get_journal().size(), "the same journal as a fresh install")
	check_eq(erased_history, fresh.get_history().to_dict(), "the same player history as a fresh install")
	again.free()
	fresh.free()


func test_erase_with_nothing_saved_is_fine() -> void:
	var clock := FakeClock.new(T0)
	var dir: String = fresh_dir("p5_erase_empty")
	var s: GameSession = _boot(dir + "/saves", dir + "/settings.cfg", clock)
	CoreCase.rm_tree(dir + "/saves")
	check_eq(s.erase_all_data(), OK, "no files at all: OK")
	check(s.is_first_run(), "a first run")
	s.free()
	var unset := GameSession.new()
	check_eq(unset.erase_all_data(), ERR_UNCONFIGURED, "before setup(): ERR_UNCONFIGURED")
	unset.free()


func test_a_failed_erase_reports_it_and_a_retry_finishes() -> void:
	var clock := FakeClock.new(T0)
	var dir: String = fresh_dir("p5_erase_fail")
	var save_dir: String = dir + "/saves"
	var s: GameSession = _boot(save_dir, dir + "/settings.cfg", clock)
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	s.on_background()
	s.on_resume()
	# A folder inside the quarantine: erase_all() only removes files there, so removing the quarantine fails.
	DirAccess.make_dir_recursive_absolute(save_dir + "/quarantine/stuck")
	write_text(save_dir + "/quarantine/stuck/x", "x")
	var erased: Array[int] = [0]
	s.data_erased.connect(func() -> void: erased[0] += 1)
	check_ne(s.erase_all_data(), OK, "the error comes back")
	check_eq(erased[0], 0, "nothing is announced")
	check(not FileAccess.file_exists(save_dir + "/save.json"), "the save files went first")
	CoreCase.rm_tree(save_dir + "/quarantine/stuck")
	check_eq(s.erase_all_data(), OK, "a retry finishes")
	check_eq(erased[0], 1, "announced once")
	check(s.is_first_run(), "a first run")
	s.free()


func test_save_store_erase_keeps_foreign_files_and_loads_nothing() -> void:
	var dir: String = fresh_dir("p5_store_erase") + "/saves"
	var store := SaveStore.new(dir)
	check_eq(store.erase_all(), OK, "no folder: OK")
	check_eq(store.save({"a": 1}), OK, "save")
	check_eq(store.save({"a": 2}), OK, "save again: save.prev")
	check(FileAccess.file_exists(store.path_of(SaveStore.FILE_PREV)), "prev exists")
	check_eq(store.erase_all(), OK, "erase")
	check(not DirAccess.dir_exists_absolute(dir), "an emptied folder is removed")
	check(store.load_latest().first_run, "and the next load is a first run")
	check_eq(store.save({"a": 3}), OK, "save")
	write_text(dir + "/notes.txt", "not ours")
	check_eq(store.erase_all(), OK, "erase")
	check(FileAccess.file_exists(dir + "/notes.txt"), "a file it didn't write stays, so the folder stays")
	check(not store.has_any_save(), "no save left")


func test_settings_erase_deletes_the_file_and_resets_fields() -> void:
	var path: String = fresh_dir("p5_settings_erase") + "/settings.cfg"
	var st := SettingsStore.new(path)
	check_eq(st.erase(), OK, "no file: OK")
	st.haptics = false
	st.notifications = true
	st.notifications_asked = true
	st.keep_messages = true
	st.alert_offer = SettingsStore.ALERT_OFFER_DONE
	check_eq(st.save_settings(), OK, "saved")
	check_eq(st.erase(), OK, "erased")
	check(not FileAccess.file_exists(path), "the file is gone")
	check(st.haptics and not st.notifications and not st.notifications_asked, "fields at defaults")
	check(not st.keep_messages, "keep messages at default")
	check_eq(st.alert_offer, SettingsStore.ALERT_OFFER_NONE, "offer at none")
