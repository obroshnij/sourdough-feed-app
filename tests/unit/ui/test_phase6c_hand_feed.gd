extends SliceUiCase
## Phase 6C "Feed by hand", the UI half (D-088, D-107, D-109; architecture §16, ux §24.1 to §24.7, mechanics
## §15). The flow runs on a fixed-bounds FeedDraft (fake_feed_draft.gd) so these tests don't depend on T1's
## FeedBounds math; the Session, the sheets, the HUD and the Bus are real. The view's part (answering
## lid_requested with lid_changed) is played here on the Bus. Covered: the compact sheet's two finishes and
## "Last time", the start (the sheet closes before the first hand_feed_changed, the panel replaces the bar,
## the jar region), "Do it for me" on every step landing on the target, the commit order and its one apply,
## the lid's snap and auto causes, ✕, a waiting Next, Back, the endings and the resume rules, the hold rates,
## B7's coaches, the QA driver's seams and the layout on the SE and the 17 Pro Max (D-109). Owner: T3.

const FakeDraft := preload("res://tests/unit/ui/fake_feed_draft.gd")
const SE: String = "iphone_se_375x667"
const MAX: String = "iphone_17_pro_max_440x956"
## ux §24.3: the jar keeps at least this band above the panel.
const JAR_BAND: float = 160.0

## The scripted clock the flow and its hold read (ms).
var _ms: int = 0


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


func _flow() -> HandFeedFlow:
	return ui.hand_feed_flow()


## The light amount's plan at standard water, as the sheet would make it.
func _plan() -> FeedAction:
	return session.preview_amount(&"light", &"white_bread", FeedDraft.HOOCH_POUR_OFF, 100.0).action.copy()


## Starts a hand feed on a fake draft over the live jar, with the flow on the scripted clock.
func _start(hooch: float = 0.0, lid: StringName = &"on") -> FeedDraft:
	_ms = 1000
	var f: HandFeedFlow = _flow()
	f.now_ms = func() -> int: return _ms
	f.hold.now_ms = func() -> int: return _ms
	ui.lid_state = lid
	var d: FeedDraft = FakeDraft.make(session.get_snapshot().mass_g + hooch, _plan(), hooch)
	ui.begin_hand_feed(d, _plan())
	await H.settle(tree)
	return d


## Moves the scripted clock and runs one flow frame.
func _advance(ms: int) -> void:
	_ms += ms
	_flow().tick()


## Runs the flow's clock until `done` or 20 s of scripted time.
func _run_until(done: Callable) -> void:
	for i: int in 400:
		if bool(done.call()):
			return
		_advance(50)


## The view's lid, as it reports it.
func _lid(state: StringName, cause: StringName) -> void:
	_bus().emit_signal(&"lid_changed", state, cause)
	await H.settle(tree)


## "Do it for me" on the step now, then the flow runs until the step changes.
func _do_it_step() -> void:
	var f: HandFeedFlow = _flow()
	var was: StringName = f.step
	f.do_it()
	if was == FeedDraft.STEP_OPEN_LID:
		await _lid(&"off", &"assist")
	elif was == FeedDraft.STEP_CLOSE_LID:
		await _lid(&"on", &"assist")
	else:
		_run_until(func() -> bool: return f.step != was)
	await H.settle(tree)


func _count(signal_name: StringName, arg: Variant) -> int:
	var n: int = 0
	for a: Variant in heard(signal_name):
		if a == arg:
			n += 1
	return n


func _index_of(signal_name: StringName, from: int = 0) -> int:
	for i: int in range(from, bus_heard.size()):
		if bus_heard[i][0] == signal_name:
			return i
	return -1


# ------------------------------------------------------------------ the compact sheet (ux §24.1)
func test_the_sheet_has_two_finishes_do_it_for_me_and_by_hand() -> void:
	await boot("active", SE)
	await tap_action(&"feed")
	var sheet: FeedSheet = ui.feed_sheet
	check(sheet.is_open(), "Feed opens the sheet")
	check(sheet.do_it_for_me_button == sheet.done_button, "\"Do it for me\" is the old Mix button")
	check_eq(sheet.do_it_for_me_button.text, tr(&"FEED_BTN_DO_IT"), "its label")
	check_eq(sheet.by_hand_button.text, tr(&"FEED_BTN_BY_HAND"), "By hand's label")
	check(sheet.by_hand_button.theme_type_variation == &"PrimaryButton", "By hand is the primary finish")
	check(sheet.do_it_for_me_button.theme_type_variation == &"SecondaryButton", "\"Do it for me\" is secondary")
	var row: BoxContainer = sheet.by_hand_button.get_parent() as BoxContainer
	check(row != null and row == sheet.done_button.get_parent(), "both finishes share one row")
	check(sheet.done_button.get_index() < sheet.by_hand_button.get_index(), "\"Do it for me\" comes first")
	check(not row.vertical, "side by side on the SE at the default size")
	for b: SdButton in [sheet.done_button, sheet.by_hand_button]:
		check(b.size.y >= 44.0, "%s is a 44 pt target" % b.name)


func test_last_time_shows_only_for_grams_that_match_no_amount() -> void:
	await boot("active", SE)
	var amounts: FeedAmounts = session.get_feed_amounts()
	await tap_action(&"feed")
	var sheet: FeedSheet = ui.feed_sheet
	check_eq(sheet.last_time_row.visible, not amounts.matches_any(session.last_feed_action()),
		"the fixture's last feed follows matches_any()")
	check(not sheet.last_time_row.visible, "a 1:1:1 last feed is one of the amounts: no Last time")
	sheet.close()
	await wait(0.2)
	var odd := FeedAction.new()
	odd.kept_g = 40.0
	odd.flour_g = {&"white_bread": 55.0}
	odd.water_g = 50.0
	odd.hooch_choice = FeedDraft.HOOCH_POUR_OFF
	check(not amounts.matches_any(odd), "40, 55, 50 g is no amount at any water")
	check(session.apply(odd).ok, "a hand feed's grams are applied")
	await wait(0.2)
	await tap_action(&"feed")
	check(sheet.last_time_row.visible, "Last time shows")
	check(sheet.last_time_row.button_pressed and sheet.last_time, "and is preselected")
	check(sheet.last_time_row.sub_text.contains("40") and sheet.last_time_row.sub_text.contains("55"),
		"its line is last time's grams")
	var water: Control = sheet.content.get_node_or_null(^"Water") as Control
	check(water == null or not water.visible, "its water is part of the recipe: the water row hides")
	check_eq(roundi(sheet.preview.action.flour_total_g()), 55, "the plan is last time's flour")
	check_eq(roundi(sheet.preview.action.water_g), 50, "and water")
	var light: ChoiceTile = sheet.amount_tiles[&"light"]
	light.pressed.emit()
	light.button_pressed = true
	await H.settle(tree)
	check(not sheet.last_time, "a tile replaces Last time")


func test_by_hand_closes_the_sheet_then_the_panel_replaces_the_bar() -> void:
	await boot("active", SE)
	await tap_action(&"feed")
	bus_heard.clear()
	ui.feed_sheet.by_hand_button.pressed.emit()
	await H.settle(tree)
	var f: HandFeedFlow = _flow()
	check(f.is_active(), "By hand starts the flow")
	check(not ui.sheets.has_open_sheet(), "the sheet closed")
	var closed: int = _index_of(&"sheet_closed")
	var first: int = _index_of(&"hand_feed_changed")
	check(closed >= 0 and first > closed, "sheet_closed comes before the first hand_feed_changed (T2's 3D input)")
	check_eq(heard(&"sheet_opened").size(), 0, "the panel is no sheet")
	check(ui.step_panel.visible and not ui.hud.action_bar.visible, "the panel replaces the action bar")
	check(ui.hud.is_tucked(), "the plate stays tucked")
	check_eq(f.step, FeedDraft.STEP_OPEN_LID, "the lid is on: Open first")
	var region: Rect2 = heard(&"jar_region_changed").back()
	check_eq(region, ui.hand_region(), "the jar region runs to the panel's top")
	check_close(region.position.y, ui.insets().hud_top(), 0.0, 0.5, "from safe top + 8")
	check(region.size.y >= JAR_BAND, "the jar keeps 160 pt or more (%.0f)" % region.size.y)
	check(not ui.is_idle() and not ui.hold_allowed(), "events and holding wait")
	check(not ui.hud.lid_pill.visible, "no lid pill during the feed")


func test_a_refused_start_shows_the_reason_in_the_sheet() -> void:
	await boot("active", SE)
	await tap_action(&"feed")
	var d: FeedDraft = FakeDraft.make(100.0, _plan())
	d.reason_key = &"MOLD_FEED_BLOCKED"
	ui._start_or_refuse(d, _plan())
	await H.settle(tree)
	check(not _flow().is_active(), "nothing starts")
	check(ui.feed_sheet.is_open(), "the sheet stays")
	check(ui.feed_sheet.note_label.visible and ui.feed_sheet.note_label.text == tr(&"MOLD_FEED_BLOCKED"),
		"its note line says why")
	check_eq(ui.feed_sheet.last_refusal, &"MOLD_FEED_BLOCKED", "QA's driver can print the key")


# ------------------------------------------------------------------ a whole feed (HF-02)
func test_a_whole_feed_by_do_it_for_me_applies_once_in_order() -> void:
	await boot("active", SE)
	var feeds: int = session.get_history().real_feeds
	var d: FeedDraft = await _start()
	var f: HandFeedFlow = _flow()
	check_eq(f.steps, [&"open_lid", &"discard", &"flour", &"water", &"stir", &"band", &"close_lid"] as Array[StringName],
		"no hooch: seven steps")
	f.do_it()
	check_eq(heard(&"lid_requested").back(), true, "Open's assist asks the view to open the lid")
	await _lid(&"off", &"assist")
	check_eq(f.step, FeedDraft.STEP_DISCARD, "the lid off: Discard")
	await _do_it_step()
	check_eq(roundi(d.kept_g), d.target_g(FeedDraft.STEP_DISCARD), "Discard lands on the keep exactly")
	check_eq(f.step, FeedDraft.STEP_FLOUR, "then Flour")
	await _do_it_step()
	check_eq(roundi(d.flour_g), roundi(d.target.flour_total_g()), "Flour lands on its target")
	await _do_it_step()
	check_eq(roundi(d.water_g), roundi(d.target.water_g), "Water lands on its target")
	check_eq(f.step, FeedDraft.STEP_STIR, "then Stir")
	await _do_it_step()
	check(heard(&"feedback").has(&"stir_done"), "a full ring sends stir_done")
	check_eq(f.step, FeedDraft.STEP_BAND, "the scrape-down, then Band")
	await _do_it_step()
	check_close(d.band_k, f.surface_k(), 0.0, 0.001, "the band's assist lands at the surface")
	check_eq(f.step, FeedDraft.STEP_CLOSE_LID, "then Lid on")
	check(heard(&"feedback").count(&"feed_target") >= 2, "the target haptic on Flour and Water")
	bus_heard.clear()
	f.do_it()
	check_eq(heard(&"lid_requested").back(), false, "Lid on's assist asks the view to close")
	check_eq(session.get_history().real_feeds, feeds, "nothing applied before the lid is on")
	await _lid(&"on", &"assist")
	check_eq(session.get_history().real_feeds, feeds + 1, "the lid on applies the feed, once")
	check_eq(heard(&"hand_feed_ended"), [&"applied"], "hand_feed_ended(applied), once")
	var lid_at: int = _index_of(&"lid_changed")
	var ended_at: int = _index_of(&"hand_feed_ended")
	check(lid_at >= 0 and ended_at > lid_at, "lid_changed(on) comes before hand_feed_ended")
	check_eq(f.ending_count, 1, "one ending")
	check(not f.is_active() and f.last_draft.step == FeedDraft.STEP_DONE, "the draft left close_lid for done")
	await wait(UiRoot.HAND_SETTLE_DELAY_S * UiMotion.time_scale + 0.3)
	check(_index_of(&"feed_moment") > ended_at, "the settle comes after the ending")
	check_eq(_count(&"feed_moment", &"settle"), 1, "one settle beat")
	check_eq(_count(&"feedback", &"settle"), 1, "one settle haptic")
	check(ui.card.is_shown() and ui.card.kind == &"feed_result", "then the result card")
	check(ui.hud.action_bar.visible and not ui.step_panel.visible, "the bar is back")
	check(not ui.hud.is_tucked(), "the plate is back")
	check(not ui.hud_held, "the info line follows the snapshot again")


func test_a_hooch_step_pours_off_or_stirs_in() -> void:
	await boot("active", SE)
	var d: FeedDraft = await _start(8.0, &"off")
	var f: HandFeedFlow = _flow()
	check_eq(f.steps[0], FeedDraft.STEP_HOOCH, "the lid already off: no Open; hooch: the Hooch step first")
	check_eq(f.prompt_key(), &"HAND_STEP_HOOCH_PROMPT", "the plain prompt before pouring")
	f.press_action()
	_advance(HandHold.TAP_MAX_MS + 300)
	check(d.hooch_poured_g > 0.0 and d.hooch_poured_g < d.hooch_g, "a hold pours some")
	f.release_action()
	await H.settle(tree)
	check_eq(f.prompt_key(), &"HAND_STEP_HOOCH_POURING_PROMPT", "once pouring starts, the prompt changes")
	f.next()
	_run_until(func() -> bool: return f.step != FeedDraft.STEP_HOOCH)
	check_close(d.hooch_poured_g, d.hooch_g, 0.0, 0.001, "Next after a partial pour pours the rest")
	check_eq(d.hooch_choice, FeedDraft.HOOCH_POUR_OFF, "poured off")
	check_eq(f.step, FeedDraft.STEP_DISCARD, "then Discard")
	f.cancel()
	await H.settle(tree)
	var d2: FeedDraft = await _start(8.0, &"off")
	_flow().next()
	await H.settle(tree)
	check_eq(d2.hooch_choice, FeedDraft.HOOCH_STIR_IN, "Next with nothing poured stirs it in")
	check_eq(_flow().step, FeedDraft.STEP_DISCARD, "and goes on")


# ------------------------------------------------------------------ the commit's causes (HF-15)
func test_the_lids_own_snap_or_auto_close_never_applies() -> void:
	await boot("active", SE)
	var feeds: int = session.get_history().real_feeds
	await _start(0.0, &"off")
	var f: HandFeedFlow = _flow()
	while f.step != FeedDraft.STEP_CLOSE_LID:
		await _do_it_step()
	await _lid(&"on", &"snap")
	await _lid(&"on", &"auto")
	check(f.is_active() and f.step == FeedDraft.STEP_CLOSE_LID, "snap and auto leave the feed open")
	check_eq(session.get_history().real_feeds, feeds, "and apply nothing")
	await _lid(&"on", &"player")
	check_eq(session.get_history().real_feeds, feeds + 1, "the player's own close applies it")
	check_eq(f.last_ending, FeedDraft.ENDING_APPLIED, "applied")


# ------------------------------------------------------------------ the other endings (architecture §16.5)
func test_close_ends_with_nothing_changed_and_the_toast() -> void:
	await boot("active", SE)
	var mass: float = session.get_snapshot().mass_g
	var state: StringName = session.get_snapshot().state
	var feeds: int = session.get_history().real_feeds
	await _start()
	await _do_it_step()
	await _do_it_step()
	ui.step_panel.close_button.pressed.emit()
	await H.settle(tree)
	check(not _flow().is_active(), "✕ ends the feed at once, no confirm")
	check_eq(heard(&"hand_feed_ended"), [&"canceled"], "hand_feed_ended(canceled)")
	check_eq(session.get_history().real_feeds, feeds, "nothing applied")
	check_eq(session.get_snapshot().mass_g, mass, "the jar is just as it was")
	check_eq(session.get_snapshot().state, state, "its state too")
	check(ui.toast.is_shown() and ui.toast.label.text == tr(&"HAND_TOAST_STOPPED"), "the \"nothing changed\" toast")
	check(ui.hud.action_bar.visible and not ui.step_panel.visible and not ui.hud.is_tucked(), "the bar is back")
	check(ui.is_idle(), "events are released")


func test_mold_mid_feed_ends_with_no_toast() -> void:
	await boot("active", SE)
	await _start()
	await _do_it_step()
	var moldy: StarterSnapshot = session.get_snapshot()
	moldy.can_feed = false
	session.state_changed.emit(moldy, session.get_visuals())
	await H.settle(tree)
	check_eq(heard(&"hand_feed_ended"), [&"mold"], "hand_feed_ended(mold)")
	check(not ui.toast.is_shown(), "no toast: the mold sheet says it (after the lid)")
	check(not _flow().is_active() and ui.hud.action_bar.visible, "the panel goes")


func test_a_refused_commit_shows_the_reason() -> void:
	await boot("active", SE)
	var d: FeedDraft = await _start(0.0, &"off")
	var f: HandFeedFlow = _flow()
	while f.step != FeedDraft.STEP_CLOSE_LID:
		await _do_it_step()
	d.flour_id = &"not_a_flour"
	await _lid(&"on", &"player")
	check_eq(heard(&"hand_feed_ended"), [&"refused"], "apply() refused: hand_feed_ended(refused)")
	check(ui.toast.is_shown(), "the refusal's toast shows")


func test_the_background_keeps_the_draft_and_a_short_resume_goes_on() -> void:
	await boot("active", SE)
	var d: FeedDraft = await _start()
	await _do_it_step()
	var f: HandFeedFlow = _flow()
	f.suspend()
	bus_heard.clear()
	session.state_changed.emit(session.get_snapshot(), session.get_visuals())
	check_eq(heard(&"hand_feed_changed").size(), 0, "state_changed is ignored while suspended")
	var short := CatchUpResult.new()
	session.resumed.emit(short)
	await H.settle(tree)
	check(f.is_active() and f.draft == d and f.step == FeedDraft.STEP_DISCARD, "a short resume: the same draft and step")
	check(not f.suspended, "no longer suspended")
	check(heard(&"hand_feed_changed").size() >= 1, "the view hears the draft again")
	check_eq(heard(&"hand_feed_ended").size(), 0, "no ending")


func test_an_expired_resume_ends_with_the_toast_after_the_return_flow() -> void:
	await boot("active", SE)
	await _start()
	_flow().suspend()
	# The rule is T1's (FeedDraft.survives_resume, architecture §16.5); this test only checks what the flow does
	# with a summary that rule drops. An 11-minute catch-up drops under the real rule, a missing one under the stub.
	var long := CatchUpResult.new()
	long.from_unix = 1_000_000
	long.to_unix = long.from_unix + FeedDraft.RESUME_MAX_S + 60
	var expired: CatchUpResult = long if not FeedDraft.survives_resume(long) else null
	check(not FeedDraft.survives_resume(expired), "the summary is one the draft doesn't survive")
	session.resumed.emit(expired)
	await H.settle(tree, 6)
	check_eq(heard(&"hand_feed_ended"), [&"expired"], "hand_feed_ended(expired)")
	check(ui.toast.is_shown() and ui.toast.label.text == tr(&"HAND_TOAST_STOPPED"), "the toast, after the return flow")
	check(ui.hud.action_bar.visible and not ui.step_panel.visible, "the bar is back")


# ------------------------------------------------------------------ Next, Back and the notes (ux §24.4, §24.5)
func test_a_waiting_next_pulses_its_note_with_two_light_haptics() -> void:
	await boot("active", SE)
	await _start(0.0, &"off")
	var f: HandFeedFlow = _flow()
	await _do_it_step()
	check_eq(f.step, FeedDraft.STEP_FLOUR, "at Flour with none in")
	await H.settle(tree)
	var p: HandStepPanel = ui.step_panel
	check(p.next_waiting and not p.next_button.disabled, "Next looks disabled but stays tappable")
	check_eq(p.shown_note_key, FeedDraft.NOTE_FLOUR_MIN, "the note says why it waits")
	check(p.note_label.text.contains("10"), "with its grams")
	bus_heard.clear()
	p.next_button.pressed.emit()
	await H.settle(tree)
	check_eq(_count(&"feedback", &"feed_bound"), 2, "two light haptics")
	check_eq(f.step, FeedDraft.STEP_FLOUR, "and no step change")


func test_back_follows_the_rules() -> void:
	await boot("active", SE)
	var d: FeedDraft = await _start(0.0, &"off")
	var f: HandFeedFlow = _flow()
	var p: HandStepPanel = ui.step_panel
	check(not p.back_button.visible, "no Back on the first step")
	await _do_it_step()
	check(p.back_button.visible, "Flour with no flour in goes back")
	p.back_button.pressed.emit()
	await H.settle(tree)
	check_eq(f.step, FeedDraft.STEP_DISCARD, "to Discard")
	await _do_it_step()
	f.press_action()
	_advance(1)
	f.release_action()
	await H.settle(tree)
	check_eq(roundi(d.flour_g), 1, "a tap adds exactly 1 g")
	check(not p.back_button.visible, "flour in: no going back")
	await _do_it_step()
	check_eq(f.step, FeedDraft.STEP_WATER, "at Water")
	check(p.back_button.visible, "Water goes back to Flour")
	await _do_it_step()
	check(not p.back_button.visible, "nothing goes back once stirring starts")


func test_a_bound_stops_the_hold_with_its_note_and_two_haptics() -> void:
	await boot("active", SE)
	var d: FeedDraft = await _start(0.0, &"off")
	var f: HandFeedFlow = _flow()
	await _do_it_step()
	bus_heard.clear()
	f.press_action()
	for i: int in 200:
		_advance(50)
	await H.settle(tree)
	check_close(d.flour_g, FakeDraft.FLOUR_MAX_G, 0.0, 0.001, "the hold stops at the bound")
	check(f.hold.stopped, "and moves nothing more")
	check_eq(_count(&"feedback", &"feed_bound"), 2, "two light haptics at the bound")
	check_eq(ui.step_panel.shown_note_key, FeedDraft.NOTE_FLOUR_MAX, "its note shows")
	check(heard(&"feedback").has(&"feed_hold"), "the hold sends feed_hold")
	check(_count(&"feedback", &"feed_tick") >= 20, "and a tick every 5 g")
	check(ui.step_panel.do_it_button.disabled, "past the target, \"Do it for me\" dims")
	f.release_action()


# ------------------------------------------------------------------ the hold rates (ux §24.2)
func test_the_hold_rates() -> void:
	var h := HandHold.new()
	var now: Array[int] = [0]
	h.now_ms = func() -> int: return now[0]
	h.press(&"flour")
	now[0] = 200
	check_eq(h.pull(100.0), 0.0, "nothing moves in the tap window")
	now[0] = 1000
	check_close(h.pull(100.0), 7.5, 0.0, 0.001, "10 g/s from 250 ms to 1 s")
	now[0] = 2000
	check_close(h.pull(92.5), 30.0, 0.0, 0.001, "then 30 g/s")
	now[0] = 3000
	check_close(h.pull(8.0), 5.0, 0.0, 0.001, "5 g/s within 10 g of the target")
	now[0] = 4000
	check_close(h.pull(3.0), 3.0, 0.0, 0.001, "it lands on the target exactly")
	check(h.is_caught(), "and catches there")
	now[0] = 4300
	check_eq(h.pull(0.0), 0.0, "for 400 ms")
	now[0] = 4600
	check_close(h.pull(0.0), 1.0, 0.0, 0.001, "then goes on at 5 g/s")
	check_eq(h.release(), 0.0, "a long press is no tap")
	h.press(&"water")
	now[0] = 4700
	check_eq(h.release(), HandHold.TAP_G, "a tap under 250 ms is exactly 1 g")
	h.press(&"stir")
	now[0] = 4750
	check_eq(h.release(), 0.0, "a tap on Stir adds nothing")
	h.press(&"hooch", 6.0)
	now[0] += HandHold.TAP_MAX_MS + 1500
	check_close(h.pull(), 6.0, 0.0, 0.001, "hooch pours its grams over 1.5 s")
	h.cancel()
	h.press(&"stir")
	now[0] += HandHold.TAP_MAX_MS + 3000
	check_close(h.pull(), 1.0, 0.0, 0.001, "the stir ring fills over 3 s")


# ------------------------------------------------------------------ the step panel (ux §24.3)
func test_the_panel_shows_the_step_and_never_color_alone() -> void:
	await boot("active", SE)
	await _start(0.0, &"off")
	var f: HandFeedFlow = _flow()
	var p: HandStepPanel = ui.step_panel
	check_eq(p.title_label.text, tr(&"HAND_STEP_DISCARD_TITLE"), "the title")
	check_eq(p.shown_prompt_key, &"HAND_STEP_DISCARD_PROMPT", "the prompt")
	check(p.prompt_label.text.contains(str(f.draft.target_g(FeedDraft.STEP_DISCARD))), "with the keep's grams")
	check_eq(p.readout_label.text, tr(&"INFO_WEIGHT").format({"grams": f.draft.scale_g()}), "the readout")
	check_eq(p.readout_label.get_theme_font_size(&"font_size"), 34, "34 pt at the default size")
	check(p.target_label.visible and p.target_label.text == tr(&"HAND_TARGET_KEEP").format(
		{"grams": f.draft.target_g(FeedDraft.STEP_DISCARD)}), "the target line")
	check_eq(p.scale_bar.marker_shape(), &"triangle", "off target: a triangle marker")
	check_eq(p.action_button.text, tr(&"HAND_ACTION_DISCARD"), "the action button")
	check_eq(p.dots.shape_at(0), &"current", "the current dot is ringed")
	check_eq(p.dots.shape_at(1), &"to_come", "the next ones hollow")
	check_eq(p.dots.accessibility_name, tr(&"HAND_A11Y_PROGRESS").format({"n": 1, "total": f.steps.size()}),
		"step n of total")
	check_eq(p.close_button.accessibility_name, tr(&"HAND_A11Y_CLOSE"), "✕ is named")
	await _do_it_step()
	check_eq(p.dots.shape_at(0), &"done", "a done step is filled")
	f.back()
	await H.settle(tree)
	check_eq(p.scale_bar.marker_shape(), &"check", "on target the marker becomes a check")
	check_eq(p.shown_note_key, &"HAND_ON_TARGET", "and the note says so in words")
	await _do_it_step()
	await _do_it_step()
	await _do_it_step()
	check(not p.next_button.visible and p.action_button.visible, "Stir: no Next, the action button")
	await _do_it_step()
	check(p.next_button.visible and not p.action_button.visible, "Band: Next, no action button")
	await _do_it_step()
	check(not p.next_button.visible and not p.action_button.visible, "Lid on: neither")


func _check_layout(device: String) -> void:
	await boot("active", device)
	await _start()
	var f: HandFeedFlow = _flow()
	var p: HandStepPanel = ui.step_panel
	for i: int in f.steps.size():
		await H.settle(tree)
		check(ui.get_global_rect().grow(0.5).encloses(p.get_global_rect()),
			"%s %s: the panel is on screen" % [device, f.step])
		check(ui.hand_region().size.y >= JAR_BAND, "%s %s: the jar keeps %.0f pt (160 or more)" % [device, f.step,
			ui.hand_region().size.y])
		for b: Control in [p.action_button, p.do_it_button, p.next_button, p.back_button, p.close_button]:
			if b.is_visible_in_tree():
				check(b.size.y >= 44.0 and b.size.x >= 44.0, "%s %s: %s is 44 pt or more" % [device, f.step, b.name])
		check(p.prompt_label.get_line_count() <= 3, "%s %s: the prompt fits" % [device, f.step])
		if f.step != FeedDraft.STEP_CLOSE_LID:
			await _do_it_step()


func test_layout_on_the_se() -> void:
	await _check_layout(SE)


func test_layout_on_the_17_pro_max() -> void:
	await _check_layout(MAX)


# ------------------------------------------------------------------ B7, the coached hand feed (ux §24.7)
func test_b7_coaches_the_hand_feed() -> void:
	await boot_new()
	await wait(0.3)
	Toast.keep_messages = true
	var ob: Onboarding = ui.onboarding
	ob.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"tour")).ok, "named on the tour path, as after B4")
	await wait(0.3)
	ob.active = true
	ob.path = &"tour"
	ob._b7(true)
	await H.settle(tree)
	await tap_action(&"feed")
	check(ui.feed_sheet.is_open() and ui.feed_sheet.tour, "the tour feed sheet")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_FEED_DISCARD"), "the discard read first")
	ob.advance_read()
	await H.settle(tree)
	check_eq(ob.coach.label.text, tr(&"ONBOARD_FEED_AMOUNT"), "then the amount read")
	ob.advance_read()
	await H.settle(tree)
	check_eq(ob.coach.label.text, tr(&"ONBOARD_FEED_BY_HAND"), "then the By hand do coach")
	check(ob.spotlight.target == ui.feed_sheet.by_hand_button, "ringing By hand")
	check(not ob.catcher.visible, "never blocking")
	ui.feed_sheet.by_hand_button.pressed.emit()
	await H.settle(tree, 4)
	var f: HandFeedFlow = _flow()
	check(f.is_active(), "the hand feed starts")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_HAND_OPEN"), "the Open coach")
	check(ob.spotlight.target == null, "nothing rung for the lid")
	var coach_bottom: float = ob.coach.position.y + ob.coach.size.y
	check(coach_bottom <= ui.step_panel_top() + 0.5, "the coach sits above the panel")
	f.draft.target = _plan()
	f.do_it()
	await _lid(&"off", &"assist")
	await H.settle(tree)
	check_eq(ob.coach.label.text, tr(&"ONBOARD_HAND_DISCARD").format(f.prompt_args()), "the Discard coach, with grams")
	check(ob.spotlight.target == ui.step_panel.action_button, "ringing the action button")
	ui.step_panel.close_button.pressed.emit()
	await H.settle(tree, 4)
	check_eq(ob.beat, &"b7", "a stopped feed stays in B7")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_FEED_COACH"), "the Feed coach comes back")
	check(ui.feed_sheet.tour, "the sheet keeps the tour amount")
	ob.skip_tour()
	await H.settle(tree)
	check(not ob.coach.is_shown(), "Skip removes the coaches")


# ------------------------------------------------------------------ QA's seams (HF-07b, HF-07c)
func test_the_qa_seams() -> void:
	await boot("active", SE)
	var f: HandFeedFlow = ui.hand_feed_flow()
	check(f != null and not f.is_active() and f.draft == null, "the flow node is always there")
	check(ui.step_panel.action_button != null and ui.step_panel.more_flour_button != null, "the panel's buttons")
	check(ui.feed_sheet.by_hand_button != null and ui.feed_sheet.last_time_row != null, "the sheet's seams")
	var qa := HandFeedQa.new()
	check_eq(qa.COMMIT, &"commit", "the driver's commit step")
	qa.free()
