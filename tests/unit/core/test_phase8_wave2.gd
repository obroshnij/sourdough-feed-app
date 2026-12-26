extends CoreCase
## Phase 8 wave 2, core side (D-128; architecture §18.2, §18.3 and §18.6; mechanics §17.5; ux §26.7): the start
## over (the row, the retired discard and what goes with it), the share card folder that Erase all data and every
## discard delete, the share plan's [timing] line, and the result card's spill forecast through Session. Owner: T1.

const H: int = 3600
const NOW: int = T0 + 10 * H


func _session(case_name: String, b: NotifierBackend = null, adopt: bool = true) -> GameSession:
	var dir: String = fresh_dir(case_name)
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(FakeClock.new(NOW), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"), b)
	s.share_cache_dir_override = dir.path_join("cache").path_join(GameSession.SHARE_CACHE_FOLDER)
	s.boot()
	if adopt:
		check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	return s


static func _granted() -> NotifierBackend:
	var b := NotifierBackend.new()
	b.supported = true
	b.request_permission()
	return b


## A card in the share folder, as T3b writes it (OS.get_cache_dir() + "/share/card.jpg").
static func _write_card(s: GameSession) -> String:
	var dir: String = s.share_cache_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join("card.jpg")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("not really a jpeg")
	f.close()
	return path


func _close(s: GameSession) -> void:
	if s.is_inside_tree():
		s.get_parent().remove_child(s)
	s.free()


# ------------------------------------------------------------------ the row (ux §26.7)
func test_the_start_over_row_shows_only_for_a_named_starter() -> void:
	var cold := GameSession.new()
	check_eq(cold.start_over_row(), GameSession.START_OVER_HIDDEN, "before setup and boot")
	cold.free()
	var first: GameSession = _session("row_first", null, false)
	check_eq(first.start_over_row(), GameSession.START_OVER_HIDDEN, "before naming")
	check(first.begin_demo(), "the tour starts")
	check_eq(first.start_over_row(), GameSession.START_OVER_HIDDEN, "in the tour")
	_close(first)
	var s: GameSession = _session("row")
	check_eq(s.start_over_row(), GameSession.START_OVER_ROW, "a named starter")
	check(s.can_start_over(), "and the action would be accepted")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	check_eq(s.start_over_row(), GameSession.START_OVER_HIDDEN, "during a feed")
	check(not s.can_start_over(), "not during a feed")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, false)
	s._starter.moldy = true
	check_eq(s.start_over_row(), GameSession.START_OVER_MOLD_FLOW, "moldy: the row opens the mold flow")
	check(not s.can_start_over(), "the retired discard waits for the mold to be dealt with")
	check_eq(s.apply(DiscardStarterAction.to_empty_jar(&"retired")).reason_key, DiscardStarterAction.REASON_MOLDY,
		"and apply() agrees")
	s._starter.moldy = false
	check(s.apply(DiscardStarterAction.to_empty_jar(&"retired")).ok, "start over")
	check_eq(s.start_over_row(), GameSession.START_OVER_HIDDEN, "the empty jar has Start again instead")
	check(not s.can_start_over(), "nothing to start over on the empty jar")
	_close(s)


# ------------------------------------------------------------------ the flow (architecture §18.6, mechanics §17.5)
func test_start_over_retires_the_starter_and_keeps_the_rest() -> void:
	var b: NotifierBackend = _granted()
	var s: GameSession = _session("flow", b)
	var settings: SettingsStore = s.get_settings()
	settings.share_offer_seen = true
	settings.share_time_min = 20 * 60
	settings.share_unanswered = 2
	settings.notifications = true
	s.save_settings()
	var old_id: String = s.get_starter().id
	var journal_before: int = s.get_journal().size()
	var memorials_before: int = s.get_memorials().size()
	check(s.begin_feed().reason_key == &"", "a feed draft the player left open")
	check(s._open_draft != null, "the draft is held")
	s.on_background()
	check(b.pending.has(Notifier.SHARE_ID), "a share nudge is pending (the app went to the background)")
	check(settings.share_planned_unix > 0, "and planned")
	s._on_native_notification_opened(&"share_nudge")
	check_eq(s.pending_notification_open(), &"share_nudge", "a nudge tap waits (the app is in the background)")
	var card: String = _write_card(s)
	check(FileAccess.file_exists(card), "a card in the share folder")
	var r: ActionResult = s.apply(DiscardStarterAction.to_empty_jar(&"retired"))
	check(r.ok, "start over")
	check(s.get_starter().empty, "the jar is empty, straight to naming")
	var m: Memorial = s.get_memorials()[s.get_memorials().size() - 1]
	check_eq([s.get_memorials().size(), m.cause, m.cause_key(), m.shows_tip()],
		[memorials_before + 1, &"retired", &"MEMORIAL_CAUSE_RETIRED", false], "a retired memorial, no unfed line")
	check(s.get_journal().size() > journal_before, "the journal keeps the old chapter and adds the memorial")
	check(s._open_draft == null, "the old starter's draft goes")
	check_eq(s.pending_notification_open(), &"", "a waiting nudge tap is dropped")
	check(not b.pending.has(Notifier.SHARE_ID), "the share nudge is canceled")
	check_eq(s.share_nudge_plan().skip_reason, &"not_planned", "its plan is dropped")
	check_eq([settings.share_planned_unix, settings.share_unanswered, settings.share_pause_until_unix], [0, 2, 0],
		"a canceled nudge doesn't count toward the backoff, and the count stays")
	check(not FileAccess.file_exists(card) and not DirAccess.dir_exists_absolute(s.share_cache_dir()),
		"the share folder is gone")
	var reread := SettingsStore.new(settings.path)
	reread.load_settings()
	check_eq([reread.share_offer_seen, reread.share_time_min, reread.share_unanswered, reread.notifications],
		[true, 20 * 60, 2, true], "settings are kept")
	check_eq(s.restart_preset(), &"restart", "a friend's starter next")
	check(s.apply(StartAgainAction.new("Pip")).ok, "naming")
	var n: StarterState = s.get_starter()
	check(n.id != old_id and n.name == "Pip", "a new starter with its own id and name")
	check_close(n.mass_g, 150.0, 0.0, 0.5, "150 g")
	check_close(n.maturity, StarterPresets.PRESET_MATURITY, 0.0, 1e-9, "maturity 0.2")
	check_eq([s.get_environment().location, s.get_derived().rise_phase], [&"counter", &"at_peak"],
		"at its peak, on the counter")
	check_eq(s.get_snapshot().day_number, 1, "Day 1")
	_close(s)


func test_start_over_refused_before_naming_and_mid_feed_changes_nothing() -> void:
	var s: GameSession = _session("refused")
	var card: String = _write_card(s)
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, true)
	check_eq(s.apply(DiscardStarterAction.to_empty_jar(&"retired")).reason_key, GameSession.NOT_READY_KEY,
		"never during a feed")
	check(FileAccess.file_exists(card), "a refused start over keeps the card")
	check(not s.get_starter().empty, "and the starter")
	s.on_frame_cap_held(GameSession.UI_CAP_SOURCE, false)
	_close(s)


func test_a_mold_discard_deletes_the_share_folder_too() -> void:
	var s: GameSession = _session("mold_discard")
	var card: String = _write_card(s)
	s._starter.moldy = true
	check(s.apply(DiscardStarterAction.to_empty_jar(&"mold")).ok, "the mold discard")
	check(not FileAccess.file_exists(card) and not DirAccess.dir_exists_absolute(s.share_cache_dir()),
		"every discard deletes the folder (the coordinator's wave 2 ruling 3)")
	_close(s)


# ------------------------------------------------------------------ the share folder (architecture §18.2)
func test_erase_all_data_deletes_the_share_folder() -> void:
	var s: GameSession = _session("erase_cache")
	var card: String = _write_card(s)
	check_eq(s.erase_all_data(), OK, "erase")
	check(not FileAccess.file_exists(card) and not DirAccess.dir_exists_absolute(s.share_cache_dir()),
		"the share folder is gone")
	check_eq(s.erase_all_data(), OK, "a second erase with no folder is fine")
	_close(s)


func test_delete_share_cache_touches_only_a_share_folder() -> void:
	var s: GameSession = _session("cache_guard")
	check_eq(s.delete_share_cache(), OK, "no folder: nothing to do")
	var other: String = fresh_dir("cache_guard_other")
	var keep: String = other.path_join("keep.txt")
	var f: FileAccess = FileAccess.open(keep, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	s.share_cache_dir_override = other
	check_eq(s.delete_share_cache(), OK, "a folder not named share")
	check(FileAccess.file_exists(keep), "is never deleted")
	s.share_cache_dir_override = ""
	check(s.share_cache_dir().begins_with(OS.get_cache_dir()) and s.share_cache_dir().ends_with("/share"),
		"the real folder is OS.get_cache_dir() + /share")
	check(NativeBridge.is_share_path(s.share_cache_dir().path_join("card.jpg")), "where the bridge accepts a card")
	_close(s)


# ------------------------------------------------------------------ the [timing] line (wave 1 ruling 6)
func test_the_share_plan_timing_line_says_why() -> void:
	check_eq(GameSession.share_timing_text(ShareNudgePlan.none(&"offer_not_seen"), false),
		"share nudge plan (background, not run: offer_not_seen)", "stopped by the gate")
	var plan := ShareNudgePlan.new()
	plan.fire_unix = NOW + 8 * H
	plan.variant = &"at_peak"
	check_eq(GameSession.share_timing_text(plan, true),
		"share nudge plan (background, fires at %d, at_peak)" % (NOW + 8 * H), "planned")
	check_eq(GameSession.share_timing_text(ShareNudgePlan.none(&"honest"), true),
		"share nudge plan (background, none: honest)", "ran, and every day was skipped")


# ------------------------------------------------------------------ the spill forecast (ruling 5)
func test_preview_feed_carries_the_spill_forecast() -> void:
	var s: GameSession = _session("spill_preview")
	var jar: float = Sim.jar_g(s.get_starter())
	var room: float = SimConstants.BRIM_G - jar
	var brim := FeedAction.new()
	brim.kept_g = jar
	brim.flour_g = {&"white_bread": room / 2.0}
	brim.water_g = room / 2.0
	var p: FeedPreview = s.preview_feed(brim)
	check(p.forecast.has_window, "a forecast")
	check(p.spill_forecast_g >= SimConstants.SPILL_LINE_G, "a brim-full feed spills at its peak: %.1f g"
		% p.spill_forecast_g)
	check_eq(p.spill_forecast_key, &"RESULT_SPILL_FORECAST", "the result card's line")
	var small: FeedPreview = s.preview_feed(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
	check_eq([small.spill_forecast_g, small.spill_forecast_key], [0.0, &""], "a 1:1:1 feed fits")
	_close(s)


# ------------------------------------------------------------------ the debug fire time (QA's P8-Q1, MAN-P8.5)
func test_share_nudge_in_fires_seconds_after_the_background_in_a_debug_build() -> void:
	check_eq(DevFlags.parse_args(PackedStringArray(["--share-nudge-in=90"]), true).share_nudge_in_s, 90, "parsed")
	for bad: String in ["0", "-5", "1.5", "x", str(DevFlags.SHARE_NUDGE_IN_MAX_S + 1)]:
		check_eq(DevFlags.parse_args(PackedStringArray(["--share-nudge-in=" + bad]), true).share_nudge_in_s, 0,
			"ignored: %s" % bad)
	check_eq(DevFlags.parse_args(PackedStringArray(["--share-nudge-in=90"]), false).share_nudge_in_s, 0,
		"a release build reads nothing")
	var b: NotifierBackend = _granted()
	var s: GameSession = _session("debug_nudge", b)
	check_eq(s.share_nudge_debug_in_s(), 0, "no flag: the player's time")
	s.get_settings().share_offer_seen = true
	s._flags = DevFlags.parse_args(PackedStringArray(["--share-nudge-in=120"]), true)
	check_eq(s.share_nudge_debug_in_s(), 120 if OS.is_debug_build() else 0, "the flag, in a debug build only")
	s.on_background()
	var plan: ShareNudgePlan = s.share_nudge_plan()
	check_eq(plan.fire_unix, NOW + 120, "fires 2 min after the background, not at 18:00")
	var item: Dictionary = b.pending.get(Notifier.SHARE_ID, {})
	check_eq(int(item.get("fire_unix", 0)), NOW + 120, "pending at that time")
	check_eq(s.get_settings().share_planned_unix, NOW + 120, "and counted by the backoff like any nudge")
	check_eq(GameSession.share_timing_text(plan, true, 120),
		"share nudge plan (background, debug fire in 120 s, fires at %d, %s)" % [NOW + 120, plan.variant],
		"the [timing] line says it was the debug time")
	s.on_resume()
	check(not b.pending.has(Notifier.SHARE_ID), "canceled on resume as usual")
	_close(s)


# ------------------------------------------------------------------ the card's Best rise (the coordinator's check)
## The at_peak fixture is a bare payload (starter and environment only, no history and no journal), and boot_from_fixture
## replays nothing, so PlayerHistory.best_rise read 0.0 and the card had no Best rise until the next tick recorded the
## rise (0.0 to 2.2 with the preview open). The card now never shows less than the rise in its own picture.
func test_the_cards_best_rise_is_never_below_the_rise_it_shows() -> void:
	var dir: String = fresh_dir("best_rise_fixture")
	var clock := FakeClock.new(NOW)
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	s.boot_from_fixture("res://tests/unit/ui/fixtures/at_peak.json")
	check_eq(s.get_snapshot().rise_phase, &"at_peak", "the fixture is at its peak")
	var card: ShareCardData = s.share_card()
	check(card != null and not card.honest, "a proud card")
	check_close(card.best_rise, s.get_starter().rise, 0.0, 1e-12, "Best rise is at least the rise shown")
	check(card.best_rise > 2.0, "about 2.2, not 0.0")
	check_eq(card.last_ratio_text, "", "no journal in the fixture, so no last feed tile: that part is the fixture")
	clock.advance(60)
	s.tick()
	var after: ShareCardData = s.share_card()
	check(after.best_rise >= s.get_starter().rise, "still never below the jar after a tick")
	check_close(after.best_rise, card.best_rise, 0.0, 0.05, "and it doesn't jump while the preview is open")
	_close(s)
	# A new starter: adoption resets the history to 0, and the gifted starter's rise counts before the first tick.
	var fresh: GameSession = _session("best_rise_adopt")
	var c: ShareCardData = fresh.share_card()
	check(c != null and c.best_rise >= fresh.get_starter().rise and c.best_rise >= 1.0, "a new starter's card too")
	_close(fresh)


# ------------------------------------------------------------------ the share ask (T3b's ask, wave 3 ruling 1)
func test_the_share_ask_never_turns_the_warning_alert_on() -> void:
	# iOS-like: the prompt is out until the player answers.
	var b := NotifierBackend.new()
	b.supported = true
	b.defer_answer = true
	var s: GameSession = _session("share_ask", b)
	s.get_settings().share_reminder = false
	s.get_settings().notifications_asked = false
	check_eq(s.notification_permission(), GameSession.NOTIFY_NOT_ASKED, "never asked")
	var answers: Array[StringName] = []
	s.notification_permission_changed.connect(func(p: StringName) -> void: answers.append(p))
	check(not s.request_share_permission(), "the prompt is out")
	check(s.get_settings().share_reminder and s.get_settings().share_offer_seen, "the share reminder is on")
	check(s.get_settings().notifications_asked, "asked, as request_notifications() records it")
	check_eq(s.notification_permission(), GameSession.NOTIFY_ASKING, "asking")
	b.deliver_answer()
	check_eq(s.notification_permission(), GameSession.NOTIFY_GRANTED, "granted")
	check_eq(answers.back(), GameSession.NOTIFY_GRANTED, "notification_permission_changed says so")
	check(not s.get_settings().notifications, "a late grant never turns the warning alert on")
	var cfg := ConfigFile.new()
	check_eq(cfg.load(s.get_settings().path), OK, "settings saved")
	check(cfg.get_value(SettingsStore.SECTION, "share_reminder", false) == true
		and cfg.get_value(SettingsStore.SECTION, "notifications", true) == false, "on disk: share on, alert off")
	# Answered at once (a second ask, or a desktop stand-in that grants): the same, with no prompt.
	check(s.request_share_permission(), "granted at once")
	check(not s.get_settings().notifications, "still no warning alert")
	_close(s)
	# The warning alert's own ask still turns it on, so the two never mix.
	var w: GameSession = _session("warning_ask", _granted())
	check(w.request_notifications() and w.get_settings().notifications, "request_notifications() turns the alert on")
	_close(w)
