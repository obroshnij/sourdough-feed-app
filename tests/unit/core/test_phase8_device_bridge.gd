extends CoreCase
## Phase 8 wave 1 (D-128, architecture §18.1 to §18.3, ADR-021 to ADR-023): DeviceNativeBridgeBackend over the
## SourdoughIOS plugin and the notification plugin, with fakes in their place. The choice of backend, the share
## sheet and its completion, the text size category, and the native notification ids mapped back to our kinds for
## every POOL_BASE pool. No device needed. Owner: T1.


## SourdoughIOS as the backend sees it: share_image(path), text_size_category() and share_finished(completed).
class FakeShare:
	extends RefCounted

	signal share_finished(completed: bool)

	var paths: Array[String] = []
	var answer: int = OK
	var category: String = "UICTContentSizeCategoryL"

	func share_image(path: String) -> int:
		paths.append(path)
		return answer

	func text_size_category() -> String:
		return category

	## The sheet closes (the real plugin emits deferred, on the main thread).
	func close(completed: bool) -> void:
		share_finished.emit(completed)


## NotificationSchedulerPlugin's tap signal (v6.0): the tapped notification's data, with its native id.
class FakeNotifications:
	extends RefCounted

	signal notification_opened(notification_data: Dictionary)

	func tap(data: Dictionary) -> void:
		notification_opened.emit(data)


## An object with neither API (another plugin version, or the wrong singleton).
class Unrelated:
	extends RefCounted

	func share(_path: String) -> int:
		return OK


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


# ------------------------------------------------------------------ the choice
func test_off_ios_it_is_the_stand_in() -> void:
	var b: NativeBridgeBackend = DeviceNativeBridgeBackend.for_platform()
	check(not (b is DeviceNativeBridgeBackend), "on the Mac and in tests: the stand-in")
	check(not b.is_supported(), "nothing is supported")
	check_eq(b.share_image(OS.get_cache_dir().path_join("card.jpg")), ERR_UNAVAILABLE, "sharing is unavailable")
	check_eq(b.text_size_category(), "", "no system text size")


func test_the_choice_follows_the_singletons() -> void:
	check(not (DeviceNativeBridgeBackend.choose(null, null) is DeviceNativeBridgeBackend), "neither: the stand-in")
	check(not (DeviceNativeBridgeBackend.choose(Unrelated.new(), Unrelated.new()) is DeviceNativeBridgeBackend),
		"neither answers our API: the stand-in")
	var both: NativeBridgeBackend = DeviceNativeBridgeBackend.choose(FakeShare.new(), FakeNotifications.new())
	check(both is DeviceNativeBridgeBackend and both.is_supported(), "both: the device backend, supported")
	var only_notes: NativeBridgeBackend = DeviceNativeBridgeBackend.choose(null, FakeNotifications.new())
	check(only_notes is DeviceNativeBridgeBackend, "the notification plugin alone still maps taps")
	check(not only_notes.is_supported(), "but sharing isn't supported without SourdoughIOS")
	check_eq(only_notes.share_image(OS.get_cache_dir().path_join("card.jpg")), ERR_UNAVAILABLE, "unavailable")
	check_eq(only_notes.text_size_category(), "", "and no text size")
	var only_share: NativeBridgeBackend = DeviceNativeBridgeBackend.choose(FakeShare.new(), Unrelated.new())
	check(only_share is DeviceNativeBridgeBackend and only_share.is_supported(), "SourdoughIOS alone: supported")
	check(DeviceNativeBridgeBackend.has_api(FakeShare.new()), "the fake has the plugin's three members")
	check(not DeviceNativeBridgeBackend.has_api(null), "null has no API")


# ------------------------------------------------------------------ the share sheet (§18.2)
func test_share_goes_to_the_plugin_with_an_absolute_path() -> void:
	var share := FakeShare.new()
	var b: NativeBridgeBackend = DeviceNativeBridgeBackend.choose(share, null)
	var card: String = OS.get_cache_dir().path_join("share/card.jpg")
	check_eq(b.share_image(card), OK, "the sheet opens")
	check_eq(share.paths, [card] as Array[String], "the path alone, no caption")
	check_eq(b.share_image("user://card.jpg"), OK, "a user:// path (NativeBridge refuses it before this)")
	check_eq(share.paths[1], ProjectSettings.globalize_path("user://card.jpg"), "is made absolute for iOS")
	share.answer = ERR_BUSY
	check_eq(b.share_image(card), ERR_BUSY, "the plugin's ERR_BUSY comes back as it is")
	share.answer = ERR_FILE_NOT_FOUND
	check_eq(b.share_image(card), ERR_FILE_NOT_FOUND, "and so does a missing file")


func test_the_completion_crosses_as_a_boolean() -> void:
	var share := FakeShare.new()
	var bridge := NativeBridge.new(DeviceNativeBridgeBackend.choose(share, null))
	check(bridge.supported, "the bridge is supported over the plugin")
	var got: Array = []
	bridge.share_finished.connect(func(done: bool) -> void: got.append(done))
	var card: String = OS.get_cache_dir().path_join("share/card.jpg")
	check_eq(bridge.share_image(card), OK, "opens")
	check(bridge.is_sharing(), "a sheet is open")
	share.close(true)
	check(not bridge.is_sharing() and got == [true], "sent or saved: true")
	check_eq(bridge.share_image(card), OK, "opens again")
	share.close(false)
	check_eq(got, [true, false], "cancelled: false")


func test_the_session_records_a_share_through_the_device_backend() -> void:
	var dir: String = fresh_dir("device_share")
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	s.boot()
	var share := FakeShare.new()
	s.use_native_bridge(NativeBridge.new(DeviceNativeBridgeBackend.choose(share, FakeNotifications.new())))
	check(s.share_file(OS.get_cache_dir().path_join("share/card.jpg")), "Session's share opens the sheet")
	share.close(true)
	check_eq(s.get_settings().last_share_unix, T0, "a completed share is stored")
	s.free()


func test_text_size_category_is_the_raw_value() -> void:
	var share := FakeShare.new()
	var b: NativeBridgeBackend = DeviceNativeBridgeBackend.choose(share, null)
	check_eq(b.text_size_category(), "UICTContentSizeCategoryL", "the raw UIContentSizeCategory value")
	share.category = "UICTContentSizeCategoryAccessibilityXL"
	check_eq(TextSizeMap.step_for(b.text_size_category()), 1.5, "which TextSizeMap reads")


# ------------------------------------------------------------------ notification taps (§18.3)
func test_native_ids_map_back_to_our_kinds() -> void:
	var pools: Dictionary[String, int] = {
		Notifier.WARNING_ID: 4100, Notifier.TEST_ID: 4200, Notifier.SHARE_ID: 4300,
	}
	var rows: Array = [
		[4100, &"warning_signs"], [4101, &"warning_signs"], [4102, &"warning_signs"],
		[4200, &"warning_signs"], [4202, &"warning_signs"],
		[4300, &"share_nudge"], [4301, &"share_nudge"], [4302, &"share_nudge"],
		[4099, &""], [4103, &""], [4303, &""], [0, &""], [-1, &""],
	]
	for r: Array in rows:
		check_eq(DeviceNativeBridgeBackend.kind_for_native_id(r[0], pools), r[1], "native id %d" % r[0])


func test_every_live_pool_is_covered() -> void:
	# A copy, so the test reads whatever pools exist (t1-p8 adds share_nudge's in wave 1).
	var live: Dictionary[String, int] = DeviceNotifierBackend.POOL_BASE.duplicate()
	var seen: Dictionary[StringName, bool] = {}
	for id: String in live:
		for i: int in DeviceNotifierBackend.POOL_SIZE:
			var kind: StringName = DeviceNativeBridgeBackend.kind_for_native_id(live[id] + i)
			check(kind == &"warning_signs" or kind == &"share_nudge", "%s's native id %d maps to a Bus kind" % [id, i])
			seen[kind] = true
	check(seen.has(&"warning_signs"), "the warning's pool is covered")
	if live.has(Notifier.SHARE_ID):
		check_eq(DeviceNativeBridgeBackend.kind_for_native_id(live[Notifier.SHARE_ID]), &"share_nudge",
			"and the share nudge's, once its pool is in POOL_BASE")


func test_native_id_of_reads_the_plugins_dictionary() -> void:
	check_eq(DeviceNativeBridgeBackend.native_id_of({"notification_id": 4301, "channel_id": "share_nudge"}), 4301,
		"an int, as v6.0 sends it")
	check_eq(DeviceNativeBridgeBackend.native_id_of({"notification_id": "4101"}), 4101, "a numeric string")
	check_eq(DeviceNativeBridgeBackend.native_id_of({"notification_id": 4102.0}), 4102, "a float")
	check_eq(DeviceNativeBridgeBackend.native_id_of({"notification_id": "x"}), -1, "not a number")
	check_eq(DeviceNativeBridgeBackend.native_id_of({}), -1, "no id")


func test_a_tap_reaches_the_bridge_on_the_next_frame() -> void:
	var notes := FakeNotifications.new()
	var pools: Dictionary[String, int] = {Notifier.WARNING_ID: 4100, Notifier.SHARE_ID: 4300}
	var backend: NativeBridgeBackend = DeviceNativeBridgeBackend.choose(null, notes, pools)
	var bridge := NativeBridge.new(backend)
	var got: Array[StringName] = []
	bridge.notification_opened.connect(func(kind: StringName) -> void: got.append(kind))
	notes.tap({"notification_id": 4301, "channel_id": "share_nudge", "title": "T", "content": "B"})
	notes.tap({"notification_id": 9999})
	check(got.is_empty(), "deferred: nothing during the plugin's own call (its initialize() may be running)")
	await _tree().process_frame
	check_eq(got, [&"share_nudge"] as Array[StringName], "the next frame: the kind, and the foreign id is dropped")


func test_a_cold_start_tap_during_setup_reaches_session() -> void:
	# The order asked of Session.start() (§18.3): the device bridge is built first, so it is connected to the
	# notification plugin before the notifier backend calls its initialize(), which emits a queued cold-start tap.
	# Then setup() runs and the bridge is wired in. The tap, emitted before Session listens, still reaches it.
	var notes := FakeNotifications.new()
	var pools: Dictionary[String, int] = {Notifier.WARNING_ID: 4100, Notifier.SHARE_ID: 4300}
	var bridge := NativeBridge.new(DeviceNativeBridgeBackend.choose(FakeShare.new(), notes, pools))
	var dir: String = fresh_dir("cold_tap")
	var s := GameSession.new()
	s.async_catch_up = false
	notes.tap({"notification_id": 4300})
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	s.use_native_bridge(bridge)
	check_eq(s.pending_notification_open(), &"", "not yet: the kind is on its way")
	await _tree().process_frame
	check_eq(s.pending_notification_open(), &"share_nudge", "held until session_ready")
	s.boot()
	check_eq(s.pending_notification_open(), &"", "sent right after session_ready")
	s.free()
