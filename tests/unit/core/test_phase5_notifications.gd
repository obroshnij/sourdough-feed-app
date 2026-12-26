extends CoreCase
## Phase 5 notifications (D-057, D-068, D-072, D-074; ux-design §21.5 and §21.10): the backend choice, the
## plugin's schedule() dictionary, native id rotation and the init sweep, the opt-in flow with iOS answering
## later, the silent recheck on resume, cancel on opt-out, the no-answer fallback, the dev test notification and
## the one-time alert offer. FakePlugin stands in for the native singleton. Owner: T1.

const H: int = 3600
const DAY: int = 86400


## The plugin's native singleton as DeviceNotifierBackend sees it (the v6.0 methods and signals). iOS answers a
## permission request only when the test calls answer().
class FakePlugin:
	extends RefCounted

	signal post_notifications_permission_granted(permission_name: String)
	signal post_notifications_permission_denied(permission_name: String)

	var init_result: int = OK
	var allowed: bool = false
	var requests: int = 0
	var scheduled: Array[Dictionary] = []
	var cancelled: Array[int] = []
	var opened: int = 0

	func initialize() -> int:
		return init_result

	func has_post_notifications_permission() -> bool:
		return allowed

	func request_post_notifications_permission() -> int:
		requests += 1
		return OK

	func schedule(data: Dictionary) -> int:
		scheduled.append(data)
		return OK

	func cancel(notification_id: int) -> int:
		cancelled.append(notification_id)
		return OK

	func open_app_info_settings() -> int:
		opened += 1
		return OK

	## iOS answers (the real plugin emits on the main thread, deferred).
	func answer(allow: bool) -> void:
		allowed = allow
		if allow:
			post_notifications_permission_granted.emit("post_notifications")
		else:
			post_notifications_permission_denied.emit("post_notifications")

	func native_ids_scheduled() -> Array[int]:
		var ids: Array[int] = []
		for d: Dictionary in scheduled:
			ids.append(int(d.get("notification_id", -1)))
		return ids


func before_each() -> void:
	I18nLoader.load_all()


func _session(dir: String, clock: Clock, backend: NotifierBackend) -> GameSession:
	var settings := SettingsStore.new(dir + "/settings.cfg")
	settings.load_settings()
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(dir), settings, backend)
	s.boot()
	return s


func _named(dir: String, clock: Clock, backend: NotifierBackend) -> GameSession:
	var s: GameSession = _session(dir, clock, backend)
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	check(s.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread")).ok, "feed")
	return s


func _saved(dir: String) -> SettingsStore:
	var st := SettingsStore.new(dir + "/settings.cfg")
	st.load_settings()
	return st


## A pending warning_signs sheet, as the rule raises it (EventLedger, as test_phase3_session does).
func _warning_sheet(s: GameSession) -> SimEvent:
	var e := SimEvent.new()
	e.id = &"warning_signs"
	e.tier = &"attention"
	e.created_unix = s.now_unix()
	e.uid = s._ledger.take_uid()
	s._ledger.add_pending(e)
	return e


func test_the_plugin_backend_only_when_the_singleton_has_the_api() -> void:
	check(not Engine.has_singleton(DeviceNotifierBackend.SINGLETON_NAME), "no plugin singleton on the desktop")
	check(not (NotifierBackends.for_platform() is DeviceNotifierBackend), "desktop and headless: the stand-in")
	var none: NotifierBackend = NotifierBackends.choose(null)
	check(none != null and not (none is DeviceNotifierBackend) and not none.supported, "no singleton: the stand-in")
	check(not (NotifierBackends.choose(RefCounted.new()) is DeviceNotifierBackend),
		"an object without the v6.0 methods and signals: the stand-in")
	var plugin := FakePlugin.new()
	var b: NotifierBackend = NotifierBackends.choose(plugin, FakeClock.new(T0))
	check(b is DeviceNotifierBackend and b.supported, "the singleton: the plugin backend")
	var again := FakePlugin.new()
	again.init_result = ERR_ALREADY_IN_USE
	check(NotifierBackends.choose(again).supported, "initialize() already done by an earlier Session still works")
	var broken := FakePlugin.new()
	broken.init_result = ERR_CANT_CREATE
	var off: NotifierBackend = NotifierBackends.choose(broken)
	check(off is DeviceNotifierBackend and not off.supported, "a failed initialize(): not supported")
	check(not off.request_permission() and broken.requests == 0, "and it never asks iOS")
	var s: GameSession = _session(fresh_dir("p5_broken"), FakeClock.new(T0), off)
	check_eq(s.notification_permission(), GameSession.NOTIFY_UNAVAILABLE, "the settings row hides")
	check(not s.set_notifications_enabled(true), "turning it on does nothing")
	s.free()


func test_the_schedule_dictionary_matches_the_plugin() -> void:
	var d: Dictionary = DeviceNotifierBackend.to_plugin_data(4101, Notifier.WARNING_ID, T0 + 2 * H, "Title", "Body", T0)
	var want: Dictionary = {
		"notification_id": 4101, "channel_id": Notifier.WARNING_ID, "title": "Title", "content": "Body",
		"delay": 2 * H,
	}
	check_eq(d, want, "the v6.0 keys: a one-time notification 2 h from now")
	for k: String in ["interval", "restart_app", "badge_count", "small_icon_name", "deeplink"]:
		check(not d.has(k), "no '%s' (restart_app turns on by being present)" % k)
	var late: Dictionary = DeviceNotifierBackend.to_plugin_data(4100, Notifier.WARNING_ID, T0 - 50, "T", "B", T0)
	check_eq(int(late["delay"]), 1, "a fire time already past still gets 1 s: iOS rejects 0")
	var keys: Array[String] = []
	keys.assign(DeviceNotifierBackend.POOL_BASE.keys())
	var ours: Array[String] = [Notifier.WARNING_ID, Notifier.TEST_ID, Notifier.SHARE_ID]
	check_eq(keys, ours, "a native id pool for each of our ids")


func test_native_ids_rotate_and_the_init_sweep_clears_ghosts() -> void:
	var plugin := FakePlugin.new()
	var b := DeviceNotifierBackend.new(plugin, FakeClock.new(T0))
	var all: Array[int] = [4100, 4101, 4102, 4200, 4201, 4202, 4300, 4301, 4302]
	check_eq(DeviceNotifierBackend.all_native_ids(), all, "3 native ids per id")
	check_eq(plugin.cancelled, all, "initialize() is followed by one cancel of every native id we own")
	plugin.cancelled.clear()
	for fire: int in [T0 + 100, T0 + 200, T0 + 300, T0 + 400]:
		b.schedule(Notifier.WARNING_ID, fire, "T", "B")
	var rotated: Array[int] = [4100, 4101, 4102, 4100]
	check_eq(plugin.native_ids_scheduled(), rotated, "each replacement goes under the next native id")
	var replaced: Array[int] = [4100, 4101, 4102]
	check_eq(plugin.cancelled, replaced, "and the live one is cancelled first")
	check_eq(int(b.pending[Notifier.WARNING_ID].get("fire_unix", 0)), T0 + 400, "the newest is the pending one")
	b.cancel(Notifier.WARNING_ID)
	check_eq(plugin.cancelled[-1], 4100, "cancel() cancels the live native id")
	check(b.pending.is_empty(), "nothing pending")
	var n: int = plugin.cancelled.size()
	b.cancel(Notifier.WARNING_ID)
	check_eq(plugin.cancelled.size(), n, "nothing live: no native cancel")
	b.schedule(Notifier.TEST_ID, T0 + 10, "T", "B")
	check_eq(plugin.native_ids_scheduled()[-1], 4200, "the test notification has its own pool")
	plugin.cancelled.clear()
	b.cancel_all()
	check_eq(plugin.cancelled, all, "cancel_all() sweeps every native id")
	check(b.calls.has("cancel_all") and b.pending.is_empty(), "and clears the bookkeeping")
	expect_error("no native ids")
	n = plugin.scheduled.size()
	b.schedule("not_ours", T0 + 10, "T", "B")
	check_eq(plugin.scheduled.size(), n, "an id without a pool is never sent")


func test_opt_in_waits_for_ios_and_a_grant_turns_it_on() -> void:
	var clock := FakeClock.new(T0)
	var plugin := FakePlugin.new()
	var dir: String = fresh_dir("p5_grant")
	var s: GameSession = _named(dir, clock, NotifierBackends.choose(plugin, clock))
	var heard: Array[StringName] = []
	s.notification_permission_changed.connect(func(st: StringName) -> void: heard.append(st))
	check_eq(plugin.requests, 0, "never asked at launch (D-025)")
	check_eq(s.notification_permission(), GameSession.NOTIFY_NOT_ASKED, "not asked yet")
	s.on_background()
	check(plugin.scheduled.is_empty(), "nothing planned while off")
	s.on_resume()
	check(not s.set_notifications_enabled(true), "iOS hasn't answered yet")
	check_eq(plugin.requests, 1, "one request")
	check_eq(s.notification_permission(), GameSession.NOTIFY_ASKING, "asking")
	var settings: SettingsStore = s.get_settings()
	check(settings.notifications_asked and not settings.notifications, "asked; the setting waits for the answer")
	check(_saved(dir).notifications_asked, "asked is saved before the prompt")
	plugin.answer(true)
	check_eq(s.notification_permission(), GameSession.NOTIFY_GRANTED, "granted")
	check(settings.notifications and _saved(dir).notifications, "a grant turns the setting on, saved")
	var want: Array[StringName] = [GameSession.NOTIFY_ASKING, GameSession.NOTIFY_GRANTED]
	check_eq(heard, want, "both changes announced")
	s.on_background()
	check_eq(plugin.scheduled.size(), 1, "planned on leaving")
	var data: Dictionary = plugin.scheduled[0]
	check_eq(int(data.get("notification_id", 0)), 4100, "under the warning pool")
	check(int(data.get("delay", 0)) > 90 * H, "days away, as a delay from the wall clock")
	check(str(data.get("content", "")).contains("Bramble"), "the body names the starter")
	check(not s.set_notifications_enabled(false), "opt-out")
	check_eq(plugin.cancelled[-1], 4100, "opt-out cancels the planned alert")
	check(s.set_notifications_enabled(true), "on again: granted at once, no prompt")
	check_eq(plugin.requests, 1, "no second request")
	s.free()


func test_a_denial_leaves_it_off_and_nothing_is_planned() -> void:
	var clock := FakeClock.new(T0)
	var plugin := FakePlugin.new()
	var dir: String = fresh_dir("p5_deny")
	var s: GameSession = _named(dir, clock, NotifierBackends.choose(plugin, clock))
	check(not s.set_notifications_enabled(true), "asks")
	plugin.answer(false)
	check_eq(s.notification_permission(), GameSession.NOTIFY_DENIED, "denied")
	check(not s.get_settings().notifications, "the setting stays off")
	s.on_background()
	check(plugin.scheduled.is_empty(), "nothing planned")
	s.on_resume()
	check(s.open_notification_settings(), "the way out: iOS Settings")
	check_eq(plugin.opened, 1, "the plugin's open_app_info_settings()")
	check(s.get_settings().notifications, "the intent is on, waiting for iOS")
	s.on_background()
	check(plugin.scheduled.is_empty(), "still nothing while iOS says no")
	# The player allows it in iOS Settings, then comes back: the silent re-read finds it.
	plugin.allowed = true
	clock.advance(H)
	var asked: int = plugin.requests
	s.on_resume()
	check_eq(plugin.requests, asked + 1, "the resume re-reads it once, with no prompt (already decided)")
	plugin.answer(true)
	check_eq(s.notification_permission(), GameSession.NOTIFY_GRANTED, "granted now")
	s.on_background()
	check_eq(plugin.scheduled.size(), 1, "and the alert is planned")
	s.free()


func test_turned_off_in_ios_settings_is_found_on_resume() -> void:
	var clock := FakeClock.new(T0)
	var plugin := FakePlugin.new()
	var s: GameSession = _named(fresh_dir("p5_recheck"), clock, NotifierBackends.choose(plugin, clock))
	s.set_notifications_enabled(true)
	plugin.answer(true)
	s.on_background()
	check_eq(plugin.scheduled.size(), 1, "planned")
	plugin.allowed = false
	clock.advance(H)
	s.on_resume()
	check_eq(plugin.requests, 2, "re-read on resume")
	plugin.answer(false)
	check_eq(s.notification_permission(), GameSession.NOTIFY_DENIED, "denied")
	check(s.get_settings().notifications, "the intent stays on, so it comes back by itself")
	s.on_background()
	check_eq(plugin.scheduled.size(), 1, "nothing new planned")
	s.free()


func test_no_answer_falls_back_to_not_asked() -> void:
	var clock := FakeClock.new(T0)
	var plugin := FakePlugin.new()
	var dir: String = fresh_dir("p5_timeout")
	var s: GameSession = _named(dir, clock, NotifierBackends.choose(plugin, clock))
	var heard: Array[StringName] = []
	s.notification_permission_changed.connect(func(st: StringName) -> void: heard.append(st))
	check(not s.expire_permission_request(), "nothing to expire before a request")
	s.set_notifications_enabled(true)
	check_eq(s.notification_permission(), GameSession.NOTIFY_ASKING, "asking")
	check(s.expire_permission_request(), "iOS never answered: falls back")
	check_eq(s.notification_permission(), GameSession.NOTIFY_NOT_ASKED, "the row is tappable again")
	check_eq(heard[-1], GameSession.NOTIFY_NOT_ASKED, "announced")
	check(not s.get_settings().notifications_asked and not _saved(dir).notifications_asked, "asked is cleared")
	check(not s.expire_permission_request(), "only once")
	plugin.answer(true)
	check_eq(s.notification_permission(), GameSession.NOTIFY_GRANTED, "a late answer still counts")
	check(s.get_settings().notifications_asked, "iOS has decided after all")
	check(not s.get_settings().notifications, "but the timed-out request doesn't turn it on")
	check(s.set_notifications_enabled(true), "one tap turns it on, no prompt")
	var stand_in := NotifierBackend.new()
	stand_in.supported = true
	stand_in.defer_answer = true
	var t: GameSession = _named(fresh_dir("p5_timeout_stand_in"), clock, stand_in)
	t.set_notifications_enabled(true)
	check_eq(t.notification_permission(), GameSession.NOTIFY_ASKING, "the stand-in can wait too")
	check(t.expire_permission_request(), "and fall back")
	stand_in.deliver_answer()
	check_eq(t.notification_permission(), GameSession.NOTIFY_NOT_ASKED, "a forgotten request gets no answer")
	s.free()
	t.free()


func test_the_dev_test_notification_uses_the_wall_clock() -> void:
	var clock := FakeClock.new(T0)
	var notes := NotifierBackend.new()
	notes.supported = true
	notes.defer_answer = true
	var s: GameSession = _named(fresh_dir("p5_test_note"), clock, notes)
	clock.time_travel(3 * DAY)
	check_eq(s.debug_send_test_notification(10), 0, "it asks for permission first")
	check(s.get_settings().notifications_asked, "and that counts as asked")
	check(not notes.pending.has(Notifier.TEST_ID), "nothing yet")
	notes.deliver_answer()
	var p: Dictionary = notes.pending.get(Notifier.TEST_ID, {})
	check_eq(int(p.get("fire_unix", 0)), clock.real_now_unix() + 10, "sent on the grant, 10 s out on the wall clock")
	check_eq(str(p.get("title", "")), Keys.format(&"NOTIF_WARNING_TITLE", {"name": "Bramble"}), "the real title")
	check_eq(str(p.get("body", "")), Keys.format(&"NOTIF_WARNING_BODY", {"name": "Bramble"}), "and the real body")
	check(not s.get_settings().notifications, "the player's setting is untouched")
	check_eq(s.debug_send_test_notification(30), clock.real_now_unix() + 30, "granted: sent at once")
	check(not notes.pending.has(Notifier.WARNING_ID), "the warning id is never used for it")
	s.free()


func test_the_alert_offer_arms_once_from_a_warning() -> void:
	var clock := FakeClock.new(T0)
	var notes := NotifierBackend.new()
	notes.supported = true
	var dir: String = fresh_dir("p5_offer_warning")
	var s: GameSession = _session(dir, clock, notes)
	s.on_background()
	clock.advance(2 * DAY)
	s.on_resume()
	check_eq(s.get_settings().alert_offer, SettingsStore.ALERT_OFFER_NONE, "nothing arms while there's no name")
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	check_eq(s.alert_offer_pending(), &"", "nothing armed")
	check(s.apply(AckEventAction.new(_warning_sheet(s).uid, &"look")).ok, "the first warning sheet is acknowledged")
	check_eq(s.get_settings().alert_offer, SettingsStore.ALERT_OFFER_ARMED_WARNING, "armed by the warning")
	check_eq(_saved(dir).alert_offer, SettingsStore.ALERT_OFFER_ARMED_WARNING, "saved")
	check_eq(s.alert_offer_pending(), GameSession.ALERT_OFFER_WARNING, "the warning card is due")
	s.on_background()
	clock.advance(30 * H)
	s.on_resume()
	check_eq(s.alert_offer_pending(), GameSession.ALERT_OFFER_WARNING, "a long absence never replaces it")
	s.mark_alert_offered()
	check_eq(s.get_settings().alert_offer, SettingsStore.ALERT_OFFER_DONE, "shown means done")
	check_eq(_saved(dir).alert_offer, SettingsStore.ALERT_OFFER_DONE, "saved at once")
	check_eq(s.alert_offer_pending(), &"", "never again")
	check(s.apply(AckEventAction.new(_warning_sheet(s).uid)).ok, "another warning")
	s.on_background()
	clock.advance(3 * DAY)
	s.on_resume()
	check_eq(s.get_settings().alert_offer, SettingsStore.ALERT_OFFER_DONE, "nothing arms it again")
	s.free()


func test_the_alert_offer_arms_from_a_day_away() -> void:
	var clock := FakeClock.new(T0)
	var notes := NotifierBackend.new()
	notes.supported = true
	var dir: String = fresh_dir("p5_offer_away")
	var s: GameSession = _named(dir, clock, notes)
	s.on_background()
	clock.advance(23 * H)
	s.on_resume()
	check_eq(s.alert_offer_pending(), &"", "23 h away: no")
	s.on_background()
	clock.advance(DAY)
	s.on_resume()
	check_eq(s.alert_offer_pending(), GameSession.ALERT_OFFER_AWAY, "24 h away: the away card")
	check(s.apply(AckEventAction.new(_warning_sheet(s).uid)).ok, "then a warning in the same session")
	check_eq(s.alert_offer_pending(), GameSession.ALERT_OFFER_WARNING, "the warning trigger wins")
	s.free()
	# A launch counts too.
	var dir2: String = fresh_dir("p5_offer_launch")
	var first: GameSession = _named(dir2, clock, NotifierBackend.new())
	first.on_background()
	first.free()
	clock.advance(30 * H)
	var later := NotifierBackend.new()
	later.supported = true
	var t: GameSession = _session(dir2, clock, later)
	check_eq(t.alert_offer_pending(), GameSession.ALERT_OFFER_AWAY, "a launch after 30 h arms it")
	t.free()


func test_the_alert_offer_waits_for_a_choice_and_a_living_starter() -> void:
	var clock := FakeClock.new(T0)
	var desk: GameSession = _named(fresh_dir("p5_offer_desktop"), clock, NotifierBackend.new())
	desk.apply(AckEventAction.new(_warning_sheet(desk).uid))
	check_eq(desk.get_settings().alert_offer, SettingsStore.ALERT_OFFER_ARMED_WARNING, "armed on any device")
	check_eq(desk.alert_offer_pending(), &"", "but no card without the plugin (unavailable)")
	desk.free()
	var notes := NotifierBackend.new()
	notes.supported = true
	var s: GameSession = _named(fresh_dir("p5_offer_decided"), clock, notes)
	s.apply(AckEventAction.new(_warning_sheet(s).uid))
	check_eq(s.alert_offer_pending(), GameSession.ALERT_OFFER_WARNING, "due")
	check(s.set_notifications_enabled(true), "the player turns it on in Settings first")
	check_eq(s.alert_offer_pending(), &"", "nothing left to offer")
	s.set_notifications_enabled(false)
	check_eq(s.alert_offer_pending(), &"", "granted and off by choice: still nothing (already decided)")
	s.free()
	var denied := NotifierBackend.new()
	denied.supported = true
	denied.grant = false
	var d: GameSession = _named(fresh_dir("p5_offer_denied"), clock, denied)
	d.apply(AckEventAction.new(_warning_sheet(d).uid))
	d.set_notifications_enabled(true)
	check_eq(d.alert_offer_pending(), &"", "iOS said no: nothing")
	d.free()
	# Moldy, then the empty jar.
	var mold := NotifierBackend.new()
	mold.supported = true
	var m: GameSession = _named(fresh_dir("p5_offer_moldy"), clock, mold)
	m.on_background()
	clock.advance(225 * H)
	m.on_resume()
	check_eq(m.get_snapshot().state, &"moldy", "moldy at 225 h")
	check_eq(m.get_settings().alert_offer, SettingsStore.ALERT_OFFER_ARMED_AWAY, "the absence armed it")
	check_eq(m.alert_offer_pending(), &"", "but never at a loss")
	check(m.apply(DiscardStarterAction.to_empty_jar()).ok, "discard")
	check_eq(m.alert_offer_pending(), &"", "or with an empty jar")
	m.free()


func test_alert_offer_settings_round_trip() -> void:
	var dir: String = fresh_dir("p5_offer_cfg")
	var path: String = dir + "/settings.cfg"
	var st := SettingsStore.new(path)
	check_eq(st.alert_offer, SettingsStore.ALERT_OFFER_NONE, "none by default")
	for v: StringName in SettingsStore.ALERT_OFFER_STATES:
		st.alert_offer = v
		check_eq(st.save_settings(), OK, "saved")
		check_eq(_saved(dir).alert_offer, v, "%s round-trips" % v)
	write_text(path, "[prefs]\nalert_offer=\"bogus\"\nnotifications_asked=true\n")
	var bad: SettingsStore = _saved(dir)
	check_eq(bad.alert_offer, SettingsStore.ALERT_OFFER_NONE, "an unknown value reads as none")
	check(bad.notifications_asked, "the other keys still load")
	write_text(path, "[prefs]\nalert_offer=3\n")
	check_eq(_saved(dir).alert_offer, SettingsStore.ALERT_OFFER_NONE, "a wrong type reads as none")
