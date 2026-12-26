extends SliceUiCase
## Phase 8 wave 3 (ux §26.4, §26.5, architecture §18.3, coordinator's ruling 1): the HUD's Share opens the preview,
## is ready only when a card can be made, and while moldy shows the reason; the Settings reminder toggle asks iOS in
## context only when iOS hasn't been asked; the share reminder's offer card (after the first share or from Day 3, once,
## never in the run that showed the warning alert's offer, "Not now" turns it off, "Turn on reminder" asks and
## crossfades); and a tap on the share nudge opens the preview at an idle main screen or is dropped. Owner: T3b.


## Plays iOS and T1's Session.request_share_permission() (which turns the reminder on and marks the offer seen) for
## the seam. The real Session's settings still hold the intent.
class ShareFake:
	extends RefCounted
	signal notification_permission_changed(state: StringName)

	var state: StringName = SessionSeam.NOT_ASKED
	var state_after_ask: StringName = SessionSeam.ASKING
	var offer: StringName = &""
	var calls: Array[String] = []
	var session: GameSession = null

	func notification_permission() -> StringName:
		return state

	func alert_intent() -> bool:
		return false

	func alert_offer_pending() -> StringName:
		return offer

	func mark_alert_offered() -> void:
		calls.append("offered")
		offer = &""

	func request_share_permission() -> bool:
		calls.append("ask")
		if session != null:
			session.set_share_reminder(true)
		if state == SessionSeam.NOT_ASKED:
			state = state_after_ask
		return state == SessionSeam.GRANTED

	func answer(new_state: StringName) -> void:
		state = new_state
		notification_permission_changed.emit(new_state)


func after_each() -> void:
	SessionSeam.override = null
	await super()


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


func _fake(state: StringName = SessionSeam.NOT_ASKED) -> ShareFake:
	var fake := ShareFake.new()
	fake.state = state
	fake.session = session
	SessionSeam.override = fake
	return fake


func _until(cond: Callable, max_frames: int = 240) -> bool:
	for i: int in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return cond.call()


func _share_offer_up() -> bool:
	return ui.card.is_shown() and ui.card.kind == &"share_offer"


# ------------------------------------------------------------------ the HUD's Share
func test_share_opens_the_preview_and_is_ready_only_with_a_card() -> void:
	await boot("active")
	check(ui.hud.share_ready, "a card can be made: Share is ready")
	check(not ui.hud.share_button.disabled, "and takes taps")
	ui.hud.share_button.pressed.emit()
	await wait(0.45)
	check_eq(ui.sheets.current_id(), &"share", "a tap opens the preview")


func test_moldy_share_shows_the_reason() -> void:
	await boot("moldy")
	await wait(0.3)
	ui.sheets.close_current()
	ui.card.dismiss(true)
	await wait(0.3)
	check(ui.hud.share_button.locked, "moldy: Share shows its lock")
	ui.hud.share_button.pressed.emit()
	await H.settle(tree, 2)
	check_eq(ui.toast.label.text, tr(&"SHARE_REASON_MOLD"), "a tap shows SHARE_REASON_MOLD")
	check(ui.sheets.current_id() != &"share", "and nothing opens")


# ------------------------------------------------------------------ the Settings toggle asks iOS (ruling 1)
func test_turning_the_reminder_on_asks_ios_only_when_not_asked() -> void:
	await boot("active")
	var fake: ShareFake = _fake(SessionSeam.NOT_ASKED)
	ui.open_sheet(&"settings")
	await wait(0.4)
	var sheet: SettingsSheet = ui.settings_sheet
	sheet.share_row.toggled.emit(false)
	check(not session.get_settings().share_reminder, "off: the intent is saved")
	check(session.get_settings().share_offer_seen, "and the offer is marked seen")
	check(not fake.calls.has("ask"), "turning it off never asks")
	sheet.share_row.toggled.emit(true)
	check(fake.calls.has("ask"), "on while iOS hasn't been asked: iOS is asked in context")
	check(session.get_settings().share_reminder, "the reminder is on")
	fake.answer(SessionSeam.DENIED)
	await H.settle(tree, 2)
	check(sheet.share_row.disabled and sheet.share_note.visible, "iOS said no: off and disabled with the note")
	fake.calls.clear()
	sheet.share_row.toggled.emit(true)
	check(not fake.calls.has("ask"), "never asked again")


func test_with_ios_allowed_the_toggle_only_saves() -> void:
	await boot("active")
	var fake: ShareFake = _fake(SessionSeam.GRANTED)
	ui.open_sheet(&"settings")
	await wait(0.4)
	var sheet: SettingsSheet = ui.settings_sheet
	sheet.share_row.toggled.emit(false)
	sheet.share_row.toggled.emit(true)
	check(not fake.calls.has("ask"), "allowed already: no ask")
	check(session.get_settings().share_reminder and session.get_settings().share_offer_seen, "the intent is saved")


# ------------------------------------------------------------------ the offer card (ux §26.5)
func test_the_offer_is_due_after_a_share_or_from_day_3_once() -> void:
	await boot("active")
	var fake: ShareFake = _fake(SessionSeam.NOT_ASKED)
	var st: SettingsStore = session.get_settings()
	var day: int = session.get_snapshot().day_number
	check_eq(ui.share_offer_due(), day >= UiRoot.SHARE_OFFER_DAY, "Day %d with no share" % day)
	st.last_share_unix = 1
	check(ui.share_offer_due(), "after a completed share")
	fake.state = SessionSeam.DENIED
	check(not ui.share_offer_due(), "not once iOS said no")
	fake.state = SessionSeam.UNAVAILABLE
	check(not ui.share_offer_due(), "not with no notifications at all")
	fake.state = SessionSeam.GRANTED
	check(ui.share_offer_due(), "allowed already: still offered")
	ui.alert_offer_this_run = true
	check(not ui.share_offer_due(), "not in the run that showed the warning alert's offer")
	ui.alert_offer_this_run = false
	st.share_offer_seen = true
	check(not ui.share_offer_due(), "once per player")


func test_the_offer_card_and_not_now() -> void:
	await boot("active")
	_fake(SessionSeam.NOT_ASKED)
	session.get_settings().last_share_unix = 1
	check(await _until(_share_offer_up), "the offer rises at the next idle main screen")
	var st: SettingsStore = session.get_settings()
	check_eq(ui.card.title_label.text, tr(&"SHARE_OFFER_TITLE"), "its title")
	check_eq(ui.card.body_label.text, session.format_text(&"SHARE_OFFER_BODY",
		{"time": Keys.format_time(st.share_time_min * 60, 0), "name": session.get_starter().name}), "the body with the time")
	check(not ui.card.dismissable, "it waits for an answer")
	var no: SdButton = ui.card.buttons.get_node(^"ShareOfferNo") as SdButton
	var yes: SdButton = ui.card.buttons.get_node(^"ShareOfferYes") as SdButton
	check(ui.card.buttons.vertical and no.get_index() < yes.get_index(), "Not now above Turn on reminder")
	check_eq(no.variant, SdButton.Variant.TEXT, "Not now is a TextButton")
	check_eq(yes.variant, SdButton.Variant.PRIMARY, "Turn on reminder is primary")
	no.pressed.emit()
	check(await _until(func() -> bool: return not ui.card.visible), "Not now: the card leaves")
	check(not st.share_reminder, "and turns the reminder off")
	check(st.share_offer_seen, "the offer is seen")
	await wait(0.3)
	check(not _share_offer_up(), "never shown again")


func test_turn_on_reminder_asks_and_crossfades() -> void:
	for answer: StringName in [SessionSeam.GRANTED, SessionSeam.DENIED]:
		await boot("active")
		var fake: ShareFake = _fake(SessionSeam.NOT_ASKED)
		session.get_settings().last_share_unix = 1
		check(await _until(_share_offer_up), "the offer is up")
		(ui.card.buttons.get_node(^"ShareOfferYes") as SdButton).pressed.emit()
		check(fake.calls.has("ask"), "Turn on reminder asks iOS in context")
		check(session.get_settings().share_reminder and session.get_settings().share_offer_seen, "on, and seen")
		check(_share_offer_up() and not ui.card.dismissable, "the card waits for iOS")
		fake.answer(answer)
		await H.settle(tree, 3)
		var line: String = tr(&"SHARE_OFFER_ON" if answer == SessionSeam.GRANTED else &"SHARE_OFFER_OFF")
		check(await _until(func() -> bool: return ui.card.body_label.text == line), "%s: the body says %s" % [answer, line])
		check(ui.card.dismissable, "then it can leave")
		await after_each()
		await before_each()


func test_the_warning_offer_wins_and_takes_the_run() -> void:
	await boot("active")
	var fake: ShareFake = _fake(SessionSeam.NOT_ASKED)
	fake.offer = &"warning"
	session.get_settings().last_share_unix = 1
	check(await _until(func() -> bool: return ui.card.is_shown()), "a card rises")
	check_eq(ui.card.kind, &"offer", "the warning alert's offer first")
	(ui.card.buttons.get_node(^"OfferNo") as SdButton).pressed.emit()
	check(await _until(func() -> bool: return not ui.card.visible), "it leaves")
	await wait(0.4)
	check(not _share_offer_up(), "no share offer in the same run")
	check(not session.get_settings().share_offer_seen, "it waits for another run")


# ------------------------------------------------------------------ the share nudge tap (architecture §18.3)
func test_a_share_nudge_tap_opens_the_preview_at_an_idle_screen() -> void:
	await boot("active")
	await wait(0.2)
	_bus().emit_signal(&"notification_opened", &"share_nudge")
	check(await _until(func() -> bool: return ui.last_share_tap != &""), "the tap is decided")
	check_eq(ui.last_share_tap, &"opened", "opened")
	await wait(0.4)
	check_eq(ui.sheets.current_id(), &"share", "the preview is up")


func test_a_share_nudge_tap_is_dropped_not_queued() -> void:
	await boot("active")
	await wait(0.2)
	ui.card.present(&"away", "Away", "While you were away", "", [], true)
	_bus().emit_signal(&"notification_opened", &"share_nudge")
	check(await _until(func() -> bool: return ui.last_share_tap != &""), "the tap is decided")
	check_eq(ui.last_share_tap, &"dropped", "the return flow's card came first: dropped")
	ui.card.dismiss(true)
	await wait(0.6)
	check(ui.sheets.current_id() != &"share", "and not opened later")
	ui.last_share_tap = &""
	ui.return_running = true
	_bus().emit_signal(&"notification_opened", &"share_nudge")
	check(await _until(func() -> bool: return ui.last_share_tap != &""), "decided again")
	check_eq(ui.last_share_tap, &"dropped", "the time-lapse came first: dropped")
	ui.return_running = false
	ui.last_share_tap = &""
	_bus().emit_signal(&"notification_opened", &"warning")
	await wait(0.2)
	check_eq(ui.last_share_tap, &"", "another kind only opens the game")
	check(ui.sheets.current_id() != &"share", "no preview")
