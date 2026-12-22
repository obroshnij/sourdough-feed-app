extends SliceUiCase
## Onboarding beats B1 to B8 and the skip paths (ux-design §14.4, §7 tap budgets, D-062, EC-26), driven
## through the real UI over a first-launch Session and its demo seam.


func _note() -> FlowSheet:
	await wait(0.3)
	var flow: FlowSheet = ui.flow_sheet
	check(flow.is_open() and flow.page == &"note", "M.'s note shows first")
	return flow


## "Do it for me" at the counter (6D, ux §25.10), then the feed's settle.
func _mix_and_finish() -> void:
	await do_it_at_counter()
	await wait(0.3)


func test_full_tour_b1_to_b8() -> void:
	await boot_new()
	# "Keep messages on screen": read coaches advance only on a tap, so the test sets the pace.
	Toast.keep_messages = true
	var ob: Onboarding = ui.onboarding
	check(ob.active and session.is_in_demo(), "a first run starts the tour on the demo starter")
	check(not ui.hud.visible, "B1: no HUD and no bar at first")
	var flow: FlowSheet = await _note()
	check(not flow.close_button.visible and flow.gear_button.visible, "tour pages have the gear, no Close")
	flow.done_button.pressed.emit()
	await wait(0.2)
	check_eq(ob.beat, &"b2", "'Show me around' starts B2")
	check(ui.hud.visible and ui.hud.variant == &"unnamed", "the unnamed HUD fades in")
	check(ob.coach.is_shown() and ob.coach.label.text == tr(&"ONBOARD_LOOK_COACH"), "the look coach")
	check(not ui.is_idle(), "events wait while the tour runs")
	await tap_action(&"feed")
	check(not ui.sheets.has_open_sheet(), "a dimmed button is inert")
	ob._b2_done()
	await wait(0.1)
	check(ob.catcher.visible, "a read coach takes the next tap")
	ob.advance_read()
	await wait(0.1)
	check_eq(ob.beat, &"b3", "B3 smell")
	check(ob.spotlight.target == ui.hud.bar_button(&"smell"), "the spotlight is on Smell")
	await tap_action(&"smell")
	await wait(0.6)
	check(ui.card.is_shown() and ui.card.kind == &"smell", "the smell card shows")
	await wait(0.3)
	check_eq(ob.coach.label.text, tr(&"ONBOARD_SMELL_AFTER"), "then the read coach")
	ob.advance_read()
	await wait(0.1)
	check_eq(ob.beat, &"b5", "B5 inspect")
	check(not ui.card.is_shown(), "the tap dismissed the card too")
	await tap_action(&"inspect")
	check(ui.inspect_sheet.is_open(), "Inspect opens")
	ui.inspect_sheet.chips[&"height"].pressed.emit()
	await wait(0.1)
	check_eq(ui.inspect_sheet.current_kind, &"", "other chips are inert in B5")
	ui.inspect_sheet.chips[&"bubbles"].pressed.emit()
	await wait(0.3)
	ui.inspect_sheet.close()
	await wait(0.3)
	check_eq(ob.beat, &"b6", "B6 after the bubbles result")
	check(flow.is_open() and flow.page == &"timelapse", "the time-lapse page")
	flow.done_button.pressed.emit()
	await wait(0.1)
	check(ob.demo_running and ob.badge.visible and ui.skip_pill.visible, "the demo plays with its badge and Skip")
	ui.skip_pill.pressed.emit()
	await wait(0.1)
	check(not ob.demo_running, "Skip jumps to the peak")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_TIMELAPSE_PEAK"), "the peak coach")
	ob.advance_read()
	await wait(0.3)
	check(flow.is_open() and flow.page == &"naming", "B4 naming")
	check_eq(flow.height_kind, Sheet.Height.FIT, "the peak stays in view")
	flow.done_button.pressed.emit()
	await wait(0.3)
	check(not session.is_first_run(), "named")
	check_eq(session.get_history().onboarding_path, &"tour", "on the tour path")
	check(heard(&"feedback").has(&"name"), "naming sends the name moment")
	check_eq(ob.beat, &"b7", "B7 first feed")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_FEED_COACH"), "the feed coach")
	await tap_action(&"feed")
	check(ui.hand_feeding() and ui.hand_feed_flow().tour, "Feed opens the counter in tour mode (6D)")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_COUNTER_INTRO"), "the counter's intro read coach")
	check(not ob.catcher.visible, "it never blocks the counter")
	check(ui.counter.left_pill.is_visible_in_tree(), "Do it for me shows")
	await _mix_and_finish()
	check_eq(session.get_history().real_feeds, 1, "the first feed")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_FEED_DONE"), "then the done coach")
	ob.advance_read()
	await wait(0.3)
	check(flow.is_open() and flow.page == &"handoff", "B8 handoff page")
	flow.done_button.pressed.emit()
	await wait(0.2)
	check(ob.spotlight.target == ui.hud.bar_button(&"environment"), "the fridge coach rings Place")
	ob.advance_read()
	await wait(0.1)
	check(ob.spotlight.target == ui.hud.bar_button(&"journal"), "the journal coach rings Journal")
	check(ui.hud.is_tour_allowed(&"feed"), "the bar is fully active with the second coach")
	ob.advance_read()
	await wait(0.1)
	check(not ob.active and ob.beat == &"done", "the tour ends")
	check(ui.is_idle(), "and events are released")


func test_skip_path_is_three_taps() -> void:
	await boot_new()
	var flow: FlowSheet = await _note()
	flow._secondary.pressed.emit()
	await wait(0.3)
	check(flow.page == &"naming", "'I know starters' goes to naming")
	flow.done_button.pressed.emit()
	await wait(0.5)
	check_eq(session.get_history().onboarding_path, &"skip", "the skip path")
	check(session.is_unlocked(SimConstants.FLOUR_IDS[2]), "every P1 option unlocks (progression §3)")
	check(ui.hand_feeding(), "the counter opens by itself, with no tour coaches")
	check_eq(ui.onboarding.coach.label.text, tr(&"COUNTER_COACH_FIRST"), "only the first-visit read coach")
	await _mix_and_finish()
	check_eq(session.get_history().real_feeds, 1, "3 taps: I know starters, That's its name, Do it for me")
	check_eq(ui.toast.label.text, tr(&"ONBOARD_SKIP_DONE"), "the skip toast")
	check(not ui.onboarding.active, "the tour is over")


func test_mid_tour_skip_keeps_unlocks_closed() -> void:
	await boot_new()
	var flow: FlowSheet = await _note()
	flow.done_button.pressed.emit()
	await wait(0.2)
	check(ui.onboarding.coach.skip_button.visible, "every coach has Skip tour")
	ui.onboarding.coach.skip_button.pressed.emit()
	await wait(0.3)
	check(flow.is_open() and flow.page == &"naming", "skip goes to naming")
	flow.done_button.pressed.emit()
	await wait(0.5)
	check_eq(session.get_history().onboarding_path, &"skip", "the skip path")
	# D-116: all four flours are open from the start (flour lessons aren't gates), so D-062 is checked on unlocks
	# that are still earned: a location and an inspection.
	check(not session.is_unlocked(&"window_sill") and not session.is_unlocked(&"consistency"),
		"a mid-tour skip opens no unlocks (D-062)")
	check(ui.hand_feeding(), "then the counter with no tour coaches")
