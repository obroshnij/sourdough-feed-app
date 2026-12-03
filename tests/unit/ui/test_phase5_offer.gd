extends SliceUiCase
## The one-time warning-alert offer (ux-design §21.10, D-074): a card at the next idle main screen, after
## attention and before nudge, never during the tour; marked done when it appears; "Not now" leaves; "Turn on
## alert" asks through the Settings toggle's call, goes inert, and iOS's answer crossfades the body, collapses
## the buttons and lets the card leave on the toast timing; no answer leaves quietly. Owner: T3.

const FakeSession := preload("res://tests/unit/ui/test_phase5_settings.gd").FakeSession


func after_each() -> void:
	SessionSeam.override = null
	await super()


func _boot_unlocked() -> void:
	await boot_new()
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	await H.settle(tree, 3)


func _until(cond: Callable, max_frames: int = 180) -> bool:
	for i: int in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return cond.call()


func _offer_up() -> bool:
	return ui.card.is_shown() and ui.card.kind == &"offer"


func test_offer_shows_once_at_idle_and_not_now_ends_it() -> void:
	var fake := FakeSession.new()
	SessionSeam.override = fake
	await _boot_unlocked()
	await wait(0.2)
	check(not _offer_up(), "nothing armed, no offer")
	fake.offer = &"warning"
	check(await _until(_offer_up), "the offer rises at the next idle main screen")
	check(fake.calls.has("offered"), "marked done when it appears, before any answer")
	check_eq(ui.card.title_label.text, tr(&"ALERT_OFFER_TITLE"), "its title")
	check_eq(ui.card.body_label.text, session.format_text(&"ALERT_OFFER_BODY_WARNING", {"name": "Bramble"}),
		"the warning trigger's body, with the starter's name")
	var no: SdButton = ui.card.buttons.get_node(^"OfferNo") as SdButton
	var yes: SdButton = ui.card.buttons.get_node(^"OfferYes") as SdButton
	check(ui.card.buttons.vertical, "the two buttons are stacked")
	check(no.get_index() < yes.get_index(), "Not now above Turn on alert")
	check_eq(no.variant, SdButton.Variant.TEXT, "Not now is a TextButton")
	check_eq(yes.variant, SdButton.Variant.PRIMARY, "Turn on alert is primary, at the bottom")
	check_close(yes.size.x, ui.card.buttons.size.x, 0.0, 1.0, "full width")
	no.pressed.emit()
	check(await _until(func() -> bool: return not ui.card.visible), "Not now: the card leaves")
	check(not fake.calls.has("set:true"), "and nothing else happens")
	await wait(0.3)
	check(not _offer_up(), "never shown again")


func test_offer_ranks_before_a_nudge_and_waits_for_the_tour() -> void:
	var fake := FakeSession.new()
	fake.offer = &"away"
	SessionSeam.override = fake
	await boot_new()
	await wait(0.4)
	check(ui.onboarding.active, "the tour is on")
	check(not _offer_up(), "never during the tour")
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted")
	ui.presenter.enqueue(event(&"hungry_again", &"nudge", 9001))
	check(await _until(func() -> bool: return ui.card.is_shown()), "a card rises")
	check_eq(ui.card.kind, &"offer", "the offer before the nudge (ux §21.10)")
	check_eq(ui.card.body_label.text, session.format_text(&"ALERT_OFFER_BODY_AWAY", {"name": "Bramble"}),
		"the away trigger's body")
	(ui.card.buttons.get_node(^"OfferNo") as SdButton).pressed.emit()
	check(await _until(func() -> bool: return ui.card.is_shown() and ui.card.kind == &"nudge", 240),
		"then the nudge takes its turn")


func test_turn_on_alert_allow_deny_and_no_answer() -> void:
	var fake := FakeSession.new()
	SessionSeam.override = fake
	await _boot_unlocked()
	Toast.keep_messages = true
	# Allow.
	ui._present_offer(&"warning")
	await H.settle(tree, 2)
	var yes: SdButton = ui.card.buttons.get_node(^"OfferYes") as SdButton
	var no: SdButton = ui.card.buttons.get_node(^"OfferNo") as SdButton
	yes.pressed.emit()
	check(fake.calls.has("set:true"), "Turn on alert uses the Settings toggle's call")
	check(yes.mouse_filter == Control.MOUSE_FILTER_IGNORE and no.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"both buttons go inert while iOS asks")
	check(not ui.card.dismissable, "and the card stays")
	fake.answer(SessionSeam.GRANTED)
	check(await _until(func() -> bool: return not ui.card.is_animating()), "the change settles")
	check_eq(ui.card.body_label.text, tr(&"ALERT_OFFER_ON"), "Allow: the body says it's on")
	check(not ui.card.buttons_slot.visible, "and the buttons are gone")
	check(ui.card.is_shown() and ui.card.dismissable, "with keep messages on, it waits for a tap")
	ui.card.dismiss()
	check(await _until(func() -> bool: return not ui.card.visible), "a tap takes it away")
	# Don't Allow, with the toast timing.
	Toast.keep_messages = false
	fake.state = SessionSeam.NOT_ASKED
	fake.on = false
	ui._present_offer(&"away")
	await H.settle(tree, 2)
	(ui.card.buttons.get_node(^"OfferYes") as SdButton).pressed.emit()
	fake.answer(SessionSeam.DENIED)
	await _until(func() -> bool: return not ui.card.is_animating())
	check_eq(ui.card.body_label.text, tr(&"ALERT_OFFER_OFF"), "Don't Allow: the calm line")
	check(ui.card.buttons.get_node_or_null(^"OpenSettings") == null, "no Open iOS Settings here")
	var left: float = ui.card._hide_timer.time_left
	check(left > 0.0 and left <= UiMotion.TOAST_MAX + 0.01, "it leaves on the toast timing (%.1f s left)" % left)
	ui.card.dismiss(true)
	await _until(func() -> bool: return not ui.card.visible)
	# No answer: T1's fallback clears the ask; the card leaves quietly.
	fake.state = SessionSeam.NOT_ASKED
	fake.on = false
	ui._present_offer(&"warning")
	await H.settle(tree, 2)
	(ui.card.buttons.get_node(^"OfferYes") as SdButton).pressed.emit()
	fake.answer(SessionSeam.NOT_ASKED)
	check(await _until(func() -> bool: return not ui.card.visible), "no answer: the card leaves quietly")
