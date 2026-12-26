extends SliceUiCase
## The launch cover (ux-design §21.11) and the erase flow under the same cover (§21.2): the cover holds until
## session_ready and 2 drawn frames (at most 3 s), takes every touch while it holds and none from the moment it
## lifts; the launch path (B1's note) starts at the reveal. Erase: the cover fades in, only then the Session
## erases; on an error it fades back onto step 2; on success Settings closes, the HUD hides, B1 is set up behind
## it and M.'s note follows the reveal. Headless runs count processed frames as drawn frames. Owner: T3.

const FakeSession := preload("res://tests/unit/ui/test_phase5_settings.gd").FakeSession


func after_each() -> void:
	SessionSeam.override = null
	await super()


## A first launch with the launch cover on, the UI mounted before the Session boots (as main.tscn does).
func _mount_with_cover(device: String = "iphone_17e_390x844") -> void:
	var dir: String = "%s/cover_%d" % [TMP, Time.get_ticks_usec()]
	clock = FakeClock.new()
	session = GameSession.new()
	tree.root.add_child(session)
	session.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	# UiRoot binds /root/Session in _ready; the autoload steps aside so this test's Session is the only one.
	var auto: Node = tree.root.get_node_or_null(^"Session")
	if auto != null:
		auto.name = "SessionAside"
	ui = H.mount(tree.root, device, 1.0, 0.0, true)
	if auto != null:
		auto.name = "Session"


func _boot_unlocked() -> void:
	await boot_new()
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	await H.settle(tree, 3)


func _until(cond: Callable, max_frames: int = 120) -> bool:
	for i: int in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return cond.call()


func test_launch_cover_holds_then_reveals_onto_b1() -> void:
	# Real time here: a fresh UI's first frames can take longer than the cap at 5% speed (0.15 s).
	UiMotion.time_scale = 1.0
	await _mount_with_cover()
	var cover: ScreenCover = ui.cover
	check(cover.is_holding() and cover.modulate.a >= 0.999, "the cover is up from the first frame")
	check_eq(cover.color, UiPalette.LAUNCH_BG, "in launch_bg")
	# D-130, D-131: the same B color as the boot splash, the clear color and the iOS storyboard.
	check_eq(UiPalette.LAUNCH_BG.to_html(false).to_upper(), "B1B4B5", "launch_bg is direction B's #B1B4B5")
	check_eq(cover.mouse_filter, Control.MOUSE_FILTER_STOP, "and takes every touch while it holds")
	check_eq(cover.get_index(), ui.get_child_count() - 1, "on top of everything in the UI")
	var order: Array[String] = []
	cover.reveal_started.connect(func() -> void: order.append("reveal"))
	ui.flow_sheet.opened.connect(func(_id: StringName) -> void: order.append("note"))
	await H.settle(tree, 4)
	check(cover.is_holding(), "no session_ready yet: it keeps holding")
	ui.bind_session(session)
	session.boot()
	check(session.is_first_run(), "a first launch")
	check_eq(ui.onboarding.beat, &"b1", "B1 is set up under the cover, so the jar it draws is B1's")
	check(not ui.hud.visible, "no HUD or bar")
	check(cover.is_holding(), "still holding until the jar has drawn")
	check(await _until(func() -> bool: return not ui.launch_holding), "then it starts to lift")
	check_eq(cover.mouse_filter, Control.MOUSE_FILTER_IGNORE, "touches pass through from the start of the reveal")
	check(await _until(func() -> bool: return not cover.visible), "and it's gone after the reveal")
	check(await _until(func() -> bool: return ui.flow_sheet.is_open(), 240), "M.'s note follows")
	check_eq(order, ["reveal", "note"], "the note's wait starts at the reveal, never under the cover")
	if tree.root.get_node_or_null(^"Bus") != null and tree.root.get_node(^"Bus").has_signal(&"screen_cover"):
		var heard_cover: Array = heard(&"screen_cover")
		check(heard_cover.size() >= 1 and heard_cover.back()[0] == false, "Bus.screen_cover(false, secs) at the reveal")
	# A resume from the background shows no cover (iOS shows the last frame).
	ui.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await H.settle(tree, 3)
	check(not cover.visible, "no cover on resume")


func test_launch_cover_lifts_at_its_cap() -> void:
	# Half speed (a 1.5 s cap), so a slow first frame can't pass for the cap.
	UiMotion.time_scale = 0.5
	await _mount_with_cover()
	check(ui.cover.is_holding(), "up with no Session")
	await wait(UiRoot.COVER_CAP_S * UiMotion.time_scale * 0.5)
	check(ui.cover.is_holding(), "still holding before the 3 s cap")
	await wait(UiRoot.COVER_CAP_S * UiMotion.time_scale * 0.5 + 0.05)
	check(not ui.launch_holding, "at 3 s it lifts anyway, so nobody waits behind a blank screen")
	check(await _until(func() -> bool: return not ui.cover.visible), "and is gone")


func test_harness_and_headless_runs_have_no_launch_cover() -> void:
	await boot_new()
	check(not ui.cover.visible and not ui.launch_holding, "the harness mounts with the cover off")
	check_eq(UiRoot.launch_cover_mode, UiRoot.CoverMode.AUTO, "and leaves the mode as it found it")


## Settings to step 2, armed, then "Erase everything".
func _confirm_erase() -> SettingsSheet:
	ui.open_sheet(&"settings")
	await wait(0.4)
	var sheet: SettingsSheet = ui.settings_sheet
	var guard: float = SettingsSheet.ERASE_GUARD_S * UiMotion.time_scale + 0.05
	sheet.erase_row.pressed.emit()
	await wait(0.1)
	await wait(guard)
	sheet.erase_yes.pressed.emit()
	await wait(0.1)
	await wait(guard)
	check_eq(sheet.page, SettingsSheet.PAGE_ERASE_2, "on step 2")
	sheet.erase_yes.pressed.emit()
	return sheet


func test_erase_error_fades_back_onto_step_2() -> void:
	var fake := FakeSession.new()
	fake.erase_result = ERR_FILE_CANT_WRITE
	SessionSeam.override = fake
	await _boot_unlocked()
	var sheet: SettingsSheet = await _confirm_erase()
	check(ui.erase_running and ui.cover.visible, "the cover goes up")
	check_eq(ui.cover.mouse_filter, Control.MOUSE_FILTER_STOP, "a STOP layer takes every touch")
	check(not fake.calls.has("erase"), "the Session isn't called until the cover is up")
	check(await _until(func() -> bool: return not ui.erase_running), "the attempt ends")
	check(fake.calls.has("erase"), "erase_all_data() was called once the cover was up")
	check(await _until(func() -> bool: return not ui.cover.visible), "the cover fades back out")
	check(sheet.is_open() and sheet.page == SettingsSheet.PAGE_ERASE_2, "onto step 2")
	check(sheet.erase_failed.visible and sheet.erase_failed.text == tr(&"ERASE_FAILED"), "which says so in words")
	check(ui.hud.visible, "nothing else changed")
	# The retry finishes the job.
	fake.erase_result = OK
	await wait(SettingsSheet.ERASE_GUARD_S * UiMotion.time_scale + 0.05)
	sheet.erase_yes.pressed.emit()
	check(await _until(func() -> bool: return fake.calls.count("erase") == 2), "Erase everything retries")


func test_erase_success_restarts_at_b1_behind_the_cover() -> void:
	var fake := FakeSession.new()
	SessionSeam.override = fake
	await _boot_unlocked()
	var feedback_before: int = heard(&"feedback").size()
	var sheet: SettingsSheet = await _confirm_erase()
	var taps: Array = heard(&"feedback").slice(feedback_before)
	check(taps.count(&"tap") <= 2, "Continue taps; Erase everything makes no sound or haptic (%s)" % [taps])
	var order: Array[String] = []
	var cover: ScreenCover = ui.cover
	fake.data_erased.connect(func() -> void:
		order.append("erased under a full cover" if cover.modulate.a >= 0.999 and cover.visible else "erased early"))
	ui.cover.reveal_started.connect(func() -> void: order.append("reveal"))
	ui.flow_sheet.opened.connect(func(_id: StringName) -> void: order.append("note"))
	check(await _until(func() -> bool: return fake.calls.has("erase")), "the Session erases")
	check(not sheet.is_open() or sheet.is_animating(), "Settings closes behind the cover")
	check(not ui.hud.visible, "the HUD and the bar hide")
	check_eq(ui.onboarding.beat, &"b1", "B1 is set up")
	check(ui.cover.is_holding(), "the cover holds while the new jar draws")
	check(await _until(func() -> bool: return not ui.erase_running), "then it lifts")
	check(await _until(func() -> bool: return not ui.cover.visible), "and is gone")
	check(await _until(func() -> bool: return ui.flow_sheet.is_open(), 240), "M.'s note follows, as on a first launch")
	check_eq(order, ["erased under a full cover", "reveal", "note"], "cover, erase, reveal, then the note")
	check(not sheet.is_open(), "Settings stays closed")
