extends SliceUiCase
## Phase 6B "Hold the jar", the UI half (ux §23, architecture §15.6 and §15.8, D-099). The view owns the jar
## and the lid and reports their states on the Bus; these tests play the view's part there. Covered: the hold
## bar (its swap, signals, dimming and label fit), the hold region, Inspect's "Pick it up", the "Put lid on"
## pill, events while the jar is held, mold_found waiting for the lid, Bus.jar_hold_allowed and the tap
## budgets of ux §23.8. Owner: T3.

const SE: String = "iphone_se_375x667"
## ux §23.4: the slot widths on the SE's 335 pt plate.
const SLOTS: Dictionary[StringName, float] = {
	&"turn_left": 63.0, &"zoom_out": 63.0, &"put_back": 83.0, &"zoom_in": 63.0, &"turn_right": 63.0,
}


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


## The view's jar state, as it sends it.
func _jar(state: StringName) -> void:
	_bus().emit_signal(&"jar_hold_changed", state)
	await H.settle(tree)


func _lid(state: StringName, cause: StringName = &"player") -> void:
	_bus().emit_signal(&"lid_changed", state, cause)
	await H.settle(tree)


## Lifted and held, as a double tap or "Pick it up" runs it, with the bars' crossfade done.
func _hold() -> void:
	await _jar(&"lifting")
	await _jar(&"held")
	await wait(0.1)


## Set down and back on the counter, with the crossfade done.
func _put_down() -> void:
	await _jar(&"setting_down")
	await _jar(&"on_counter")
	await wait(0.1)


## The view's zoom limits (D-099), as it sends them on held and on each change.
func _zoom(can_in: bool, can_out: bool) -> void:
	_bus().emit_signal(&"jar_hold_zoom_changed", can_in, can_out)
	await H.settle(tree)


## A tap the way a finger does it (press, release, pressed).
func _press(b: BaseButton) -> void:
	b.button_down.emit()
	b.button_up.emit()
	b.pressed.emit()
	await H.settle(tree)


func _last(signal_name: StringName) -> Variant:
	var all: Array = heard(signal_name)
	return null if all.is_empty() else all.back()


func _unmount() -> void:
	ui.get_parent().queue_free()
	ui = null
	await tree.process_frame


# ------------------------------------------------------------------ the hold bar
func test_the_hold_bar_replaces_the_action_bar_while_held() -> void:
	await boot("active", SE)
	var bar: HoldBar = ui.hud.hold_bar
	check(not bar.visible and ui.hud.action_slots.visible and not ui.hud.is_holding(), "the action bar on the counter")
	check_eq(bar.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_DISABLED, "the hidden hold bar takes no touches")
	check(bar.get_parent() == ui.hud.action_bar, "the hold bar sits on the action bar's plate (ux §23.4)")
	await _jar(&"lifting")
	check(ui.hud.is_holding(), "lifting swaps the bars at once")
	check_eq(ui.hud.action_slots.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_DISABLED,
		"the five actions stop taking touches at once")
	check(ui.hud.is_tucked(), "the top plate tucks, as for a sheet (ux §23.1)")
	await wait(0.1)
	check(bar.visible and bar.modulate.a > 0.99, "the hold bar crossfades in")
	check(not ui.hud.action_slots.visible, "and the five actions out")
	check_eq(bar.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_INHERITED, "the hold bar takes touches")
	await _jar(&"held")
	var ids: Array[StringName] = []
	for b: HoldBarButton in bar.buttons():
		ids.append(b.action_id)
		check_eq(b.label_text(), tr(HoldBarButton.LABEL_KEYS[b.action_id]), "%s's label" % b.action_id)
		check_eq(b.accessibility_name, tr(HoldBarButton.A11Y_KEYS[b.action_id]), "%s's accessible name" % b.action_id)
		check(b.icon_texture() != null, "%s draws art's icon" % b.action_id)
		check(absf(b.size.x - SLOTS[b.action_id]) <= 1.0,
			"%s's slot is %.0f pt on the SE (%.1f)" % [b.action_id, SLOTS[b.action_id], b.size.x])
		check(b.size.y >= 64.0, "%s is at least 64 tall" % b.action_id)
	check_eq(ids, [&"turn_left", &"zoom_out", &"put_back", &"zoom_in", &"turn_right"],
		"Turn, Farther, Put back, Closer, Turn, left to right")
	check(bar.button(&"turn_left").accessibility_name != bar.button(&"turn_right").accessibility_name,
		"the two Turn buttons have different accessible names")
	await _put_down()
	check(not ui.hud.is_holding() and ui.hud.action_slots.visible and not bar.visible, "back on the counter: the action bar")
	check(not ui.hud.is_tucked(), "and the plate untucks")


func test_the_hold_bar_sends_turns_zooms_and_put_back() -> void:
	await boot("active")
	await _hold()
	var bar: HoldBar = ui.hud.hold_bar
	bus_heard.clear()
	await _press(bar.button(&"turn_left"))
	await _press(bar.button(&"turn_right"))
	await _press(bar.button(&"zoom_in"))
	check_eq(heard(&"jar_hold_nudge"), [&"turn_left", &"turn_right", &"zoom_in"], "Turn and Closer ask the view")
	check_eq(heard(&"feedback"), [&"tap", &"tap", &"tap"], "with a tap each")
	check(heard(&"jar_hold_requested").is_empty(), "none of them puts the jar back")
	await _zoom(true, true)
	await _press(bar.button(&"zoom_out"))
	check_eq(heard(&"jar_hold_nudge").back(), &"zoom_out", "Farther asks the view once past 1x")
	await _press(bar.button(&"put_back"))
	check_eq(heard(&"jar_hold_requested"), [false], "Put back asks for the put back")
	await _jar(&"setting_down")
	bus_heard.clear()
	for b: HoldBarButton in bar.buttons():
		await _press(b)
	check(heard(&"jar_hold_nudge").is_empty() and heard(&"jar_hold_requested").is_empty(),
		"during the set-down the hold bar sends nothing")


func test_farther_and_closer_dim_at_their_limits() -> void:
	await boot("active")
	await _hold()
	var bar: HoldBar = ui.hud.hold_bar
	var far: HoldBarButton = bar.button(&"zoom_out")
	var near: HoldBarButton = bar.button(&"zoom_in")
	check(far.at_limit and not near.at_limit, "a lift starts at 1x: Farther is at its limit, Closer isn't")
	check_eq(far.theme_type_variation, &"ActionBarButtonLocked", "Farther takes the disabled style")
	check(far.get_theme_color(&"font_color") != near.get_theme_color(&"font_color"), "it looks dimmed")
	check(far.visible and far.label_text() == tr(&"HOLD_BAR_FARTHER") and far.icon_texture() != null,
		"its label and icon stay: never color alone")
	bus_heard.clear()
	await _press(far)
	check(heard(&"jar_hold_nudge").is_empty(), "a tap at the limit sends no zoom")
	check_eq(heard(&"feedback"), [&"tick"], "only a light tick")
	await _zoom(false, true)
	check(near.at_limit and not far.at_limit, "at the top Closer dims and Farther comes back")
	check_eq(near.theme_type_variation, &"ActionBarButtonLocked", "in the disabled style")
	check_eq(far.theme_type_variation, &"ActionBarButton", "Farther looks like the others again")
	bus_heard.clear()
	await _press(near)
	check(heard(&"jar_hold_nudge").is_empty() and heard(&"feedback") == [&"tick"], "Closer at the top only ticks")
	await _press(bar.button(&"put_back"))
	await _put_down()
	await _hold()
	check(far.at_limit and not near.at_limit, "the next lift starts at 1x again")


func test_the_hold_labels_fit_on_the_se_at_every_text_size() -> void:
	for scale: float in [1.0, 1.25, 1.5]:
		ui = H.mount(tree.root, SE, scale)
		await H.settle(tree, 3)
		await _hold()
		for b: HoldBarButton in ui.hud.hold_bar.buttons():
			var fsize: int = b.get_theme_font_size(&"font_size")
			check_eq(fsize, 14 if scale == 1.0 else 16, "%s at %d%%: the bar label role (ux §23.4)" % [
				b.action_id, int(scale * 100.0)])
			var w: float = b.label_rect().size.x
			check(w <= b.size.x, "'%s' fits its %.0f pt slot at %d pt on the SE (%.1f)" % [b.label_text(),
				b.size.x, fsize, w])
			check(b.size.x >= 44.0, "%s keeps a 44 pt touch target" % b.action_id)
		await _unmount()


# ------------------------------------------------------------------ the hold region and the card
func test_the_jar_region_is_the_hold_region_while_held() -> void:
	await boot("active", SE)
	var base: Rect2 = _last(&"jar_region_changed")
	ui.card.present(&"notice", tr(&"RECOVERED_TITLE"), tr(&"RECOVERED_BODY"))
	await H.settle(tree)
	var sent: int = heard(&"jar_region_changed").size()
	await _jar(&"lifting")
	var r: Rect2 = _last(&"jar_region_changed")
	check_eq(r, ui.hold_region(), "lifting sends the hold region")
	check(is_equal_approx(r.position.y, H.device_insets(SE).hud_top()), "from safe top + 8 (the plate is tucked)")
	check(is_equal_approx(r.end.y, ui.hud.bar_top()), "down to the hold bar's top")
	check(absf(r.size.y - 559.0) <= 1.0, "about 559 pt on the SE (ux §23.2: %.1f)" % r.size.y)
	check(not ui.card_slot.visible, "the card waits out of sight while the jar is away")
	await _jar(&"held")
	check_eq(heard(&"jar_region_changed").size(), sent + 1, "held sends no second region")
	await _jar(&"setting_down")
	check_eq(_last(&"jar_region_changed"), base, "the set-down gives the camera the main screen's region back")
	await _jar(&"on_counter")
	check_eq(heard(&"jar_region_changed").size(), sent + 2, "on the counter: nothing more to send")
	check(ui.card_slot.visible and ui.card.is_shown(), "the card is back")


# ------------------------------------------------------------------ Inspect's "Pick it up"
func test_pick_it_up_closes_inspect_then_asks_for_the_lift() -> void:
	await boot("active")
	await tap_action(&"inspect")
	var sheet: InspectSheet = ui.inspect_sheet
	check(sheet.is_open(), "Inspect is open")
	var chip: Chip = sheet.hold_chip
	check(chip != null and chip.is_visible_in_tree(), "the grid has a Pick it up chip")
	check_eq(chip.get_index(), chip.get_parent().get_child_count() - 1, "the grid's last chip")
	check_eq(chip.text, tr(&"INSPECT_CHIP_HOLD"), "with its label")
	check(chip.icon != null, "and art's hand icon")
	check_eq(_last(&"jar_hold_allowed"), false, "no lift while the sheet is open")
	bus_heard.clear()
	await _press(chip)
	var order: Array = []
	for row: Array in bus_heard:
		if row[0] in [&"sheet_closed", &"jar_hold_allowed", &"jar_hold_requested"]:
			order.append(row)
	check_eq(order, [[&"sheet_closed", &"inspect"], [&"jar_hold_allowed", true], [&"jar_hold_requested", true]],
		"the sheet closes, holding is allowed again, then the lift is asked for (architecture §15.6)")
	check(not sheet.is_open(), "Inspect is closed")


func test_pick_it_up_is_inert_in_the_tour() -> void:
	await boot("active")
	ui.inspect_sheet.tour_only = &"bubbles"
	ui.open_sheet(&"inspect")
	await wait(0.2)
	var chip: Chip = ui.inspect_sheet.hold_chip
	check(is_equal_approx(chip.modulate.a, Hud.TOUR_DIM), "dimmed like the other chips (ux §14.4)")
	bus_heard.clear()
	await _press(chip)
	check(heard(&"jar_hold_requested").is_empty(), "a tap does nothing")
	check(ui.inspect_sheet.is_open(), "and the sheet stays")
	ui.inspect_sheet.tour_only = &""


# ------------------------------------------------------------------ the "Put lid on" pill
func test_the_put_lid_on_pill() -> void:
	await boot("active", SE)
	var pill: SdButton = ui.hud.lid_pill
	check(not pill.visible, "hidden while the lid is on (it starts on)")
	await _lid(&"opening")
	check(pill.visible, "shows once the lid isn't on")
	check_eq(pill.text, tr(&"LID_BTN_CLOSE"), "Put lid on")
	var r: Rect2 = pill.get_global_rect()
	check(is_equal_approx(r.size.y, 44.0), "44 tall (%.1f)" % r.size.y)
	# U5: 12 pt above B's status strip, the jar region's bottom right (bar_top() is the strip's top), so it's clear
	# of the strip and the raised Feed under it.
	var strip: Rect2 = ui.hud.status_pill.get_global_rect()
	check(ui.hud.status_strip.visible, "the SE shows the strip")
	check(is_equal_approx(r.end.y, strip.position.y - 12.0), "12 pt above the strip (%.1f, %.1f)" % [r.end.y, strip.position.y])
	check(is_equal_approx(r.end.y, ui.hud.bar_top() - 12.0), "12 pt above bar_top()")
	check(not r.intersects(strip), "clear of the strip (%s, %s)" % [r, strip])
	var feed: ActionBarButton = ui.hud.bar_button(&"feed")
	if feed.raised:
		var disc: Rect2 = feed.disc_rect()
		disc.position += feed.global_position
		check(not r.intersects(disc), "clear of the raised Feed (%s, %s)" % [r, disc])
	check(is_equal_approx(r.end.x, ui.size.x - H.device_insets(SE).gutter_right()), "at the jar region's right")
	check(r.position.y >= ui.hud.plate_bottom(), "inside the jar region")
	bus_heard.clear()
	await _press(pill)
	check_eq(heard(&"lid_requested"), [false], "one tap asks the view to close it")
	await _lid(&"off")
	ui.card.present(&"notice", tr(&"RECOVERED_TITLE"), tr(&"RECOVERED_BODY"))
	await H.settle(tree)
	check(not pill.visible, "hidden while a card shows")
	ui.card.dismiss()
	await wait(0.3)
	check(pill.visible, "back when it's gone")
	await _hold()
	check(not pill.visible, "hidden while the jar is held")
	await _jar(&"setting_down")
	check(not pill.visible, "and while it's set down")
	await _jar(&"on_counter")
	check(pill.visible, "back on the counter")
	ui.open_sheet(&"journal")
	await wait(0.2)
	check(not pill.visible, "hidden while a sheet owns the screen")
	ui.sheets.close_current()
	await wait(0.3)
	check(pill.visible, "back when it closes")
	await _lid(&"closing", &"assist")
	check(pill.visible, "still there while the lid closes")
	await _lid(&"on", &"assist")
	check(not pill.visible, "gone once the lid is on")


# ------------------------------------------------------------------ events while held (ux §23.5)
func test_info_and_nudge_wait_while_the_jar_is_held() -> void:
	await boot("at_peak")
	await _hold()
	ui.presenter.enqueue(event(&"first_rise", &"info", 9601))
	ui.presenter.enqueue(event(&"hungry_again", &"nudge", 9602))
	await wait(0.5)
	check(not ui.toast.is_shown() and not ui.card.is_shown(), "info and nudge wait while the jar is held")
	check(heard(&"jar_hold_requested").is_empty(), "and never put it back")
	await _put_down()
	await wait(0.5)
	check(ui.card.is_shown() and ui.card.kind == &"nudge", "the nudge shows once the jar is back")


func test_an_attention_event_puts_the_jar_back_first() -> void:
	await boot("unhealthy")
	UiMotion.time_scale = 0.5
	await _hold()
	await wait(0.2)
	ui.presenter.enqueue(event(&"warning_signs", &"attention", 9701))
	await wait(0.3)
	check_eq(heard(&"jar_hold_requested"), [false], "the jar is asked back, once")
	check(not ui.flow_sheet.is_open(), "the sheet waits for it")
	await _jar(&"setting_down")
	await wait(0.2)
	check(not ui.flow_sheet.is_open(), "through the set-down")
	check_eq(heard(&"jar_hold_requested"), [false], "still asked only once")
	await _jar(&"on_counter")
	check(not ui.flow_sheet.is_open(), "on the counter it waits the usual 600 ms (x time scale)")
	await wait(0.8)
	check(ui.flow_sheet.is_open() and ui.flow_sheet.page == &"event", "then the attention sheet shows")


# ------------------------------------------------------------------ mold and the lid (ux §23.6)
func test_mold_found_waits_for_the_lid_to_go_back_on() -> void:
	await boot("moldy")
	UiMotion.time_scale = 1.0
	await _lid(&"off")
	ui.presenter.enqueue(event(&"mold_found", &"attention", 9801))
	await wait(1.0)
	check(not ui.flow_sheet.is_open(), "mold_found waits while the lid is off")
	await _lid(&"closing", &"auto")
	await wait(0.3)
	check(not ui.flow_sheet.is_open(), "and while it closes")
	await _lid(&"on", &"auto")
	await wait(0.9)
	check(ui.flow_sheet.is_open() and ui.flow_sheet.page == &"event", "it shows once the lid is on")


func test_the_mold_sheet_never_waits_forever() -> void:
	await boot("moldy")
	await _lid(&"off")
	ui.presenter.enqueue(event(&"mold_found", &"attention", 9802))
	await wait(0.6)
	check(ui.flow_sheet.is_open() and ui.flow_sheet.page == &"event",
		"if the lid never comes back on, it shows after MOLD_LID_WAIT_MAX_S (x time scale)")


# ------------------------------------------------------------------ Bus.jar_hold_allowed (D-099)
func test_holding_is_allowed_only_on_the_free_main_screen() -> void:
	await boot("active")
	check_eq(_last(&"jar_hold_allowed"), true, "the idle main screen: allowed")
	ui.open_sheet(&"journal")
	await H.settle(tree)
	check_eq(_last(&"jar_hold_allowed"), false, "a sheet: not allowed")
	ui.sheets.close_current()
	await wait(0.3)
	check_eq(_last(&"jar_hold_allowed"), true, "closed: allowed again")
	ui.start_smell()
	await H.settle(tree)
	check_eq(_last(&"jar_hold_allowed"), false, "the smell moment: not allowed")
	await ui.smell_finished
	await H.settle(tree)
	check_eq(_last(&"jar_hold_allowed"), true, "after it: allowed")
	ui.card.dismiss(true)
	await wait(0.3)
	ui.hud.status_pressed.emit()
	await H.settle(tree)
	check(ui.card.is_shown() and ui.card.kind == &"explainer", "the explainer card is up")
	check_eq(_last(&"jar_hold_allowed"), true, "a card alone doesn't block (a moldy or empty jar can be held)")
	var show_me: SdButton = ui.card.find_child("ShowMe", true, false) as SdButton
	await _press(show_me)
	check_eq(_last(&"jar_hold_allowed"), false, "its Show me camera preset does")
	ui.card.dismiss()
	await wait(0.3)
	check_eq(_last(&"jar_hold_allowed"), true, "dismissed: allowed again")
	var n: int = heard(&"jar_hold_allowed").size()
	await wait(0.3)
	check_eq(heard(&"jar_hold_allowed").size(), n, "sent on a change only")


func test_holding_is_never_allowed_during_the_tour() -> void:
	await boot_new()
	await H.settle(tree)
	check(ui.onboarding.active, "the tour runs")
	check(not heard(&"jar_hold_allowed").has(true), "holding is never allowed while it runs")
	check(not ui.hud.lid_pill.visible, "and the lid pill never shows")


# ------------------------------------------------------------------ tap budgets (ux §23.8)
func test_the_tap_budgets() -> void:
	await boot("active")
	bus_heard.clear()
	var taps: int = 0
	await tap_action(&"inspect")
	taps += 1
	await _press(ui.inspect_sheet.hold_chip)
	taps += 1
	check_eq(heard(&"jar_hold_requested"), [true], "Inspect, then Pick it up, lifts")
	check_eq(taps, 2, "lift: 2 taps")
	await _hold()
	bus_heard.clear()
	await _press(ui.hud.hold_bar.button(&"put_back"))
	check_eq(heard(&"jar_hold_requested"), [false], "put back: 1 tap")
	await _put_down()
	await _lid(&"off")
	bus_heard.clear()
	await _press(ui.hud.lid_pill)
	check_eq(heard(&"lid_requested"), [false], "close the lid: 1 tap on the pill")
