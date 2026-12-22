extends SliceUiCase
## Phase 6D "Free feeding", the UI half (D-115 to D-120; architecture §17, ux §25). The Session, its JarDraft, the
## HUD and the Bus are real. The view's part (answering lid_requested with lid_changed, feed_manual, feed_tapped)
## is played here on the Bus, and the flow runs on a scripted clock. Covered: Feed opens the counter at once (no
## sheet) and sends the free region once; the controls rule (hide on a manual press, show on any 3D tap or the
## handle, never on a timer); the button path (the lid-off assist first, the 1 g tap, the hold rates and the prop
## lead); "Do it for me" and Skip; the close stir; the commit only on the player's or the assist's lid; ✕ and
## Android back; the endings (feed card, adjust toast, quiet cancel, mold); the live plate's lines; B7 on the
## counter; QA's seams; and the layout on the SE and the 17 Pro Max (D-109). Owner: T3.

const SE: String = "iphone_se_375x667"
const MAX: String = "iphone_17_pro_max_440x956"

## The scripted clock the flow, its hold and its notes read (ms).
var _ms: int = 0


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


func _flow() -> HandFeedFlow:
	return ui.hand_feed_flow()


## Opens the counter from the Feed button on the scripted clock.
func _open(fixture: String = "active", device: String = "iphone_17e_390x844") -> void:
	await boot(fixture, device)
	_ms = 1000
	_flow().now_ms = func() -> int: return _ms
	ui.lid_state = &"on"
	await tap_action(&"feed")
	await H.settle(tree)


func _advance(ms: int) -> void:
	_ms += ms
	_flow().tick()


func _run_until(done: Callable, limit_ms: int = 20000) -> void:
	var spent: int = 0
	while spent < limit_ms:
		if bool(done.call()):
			return
		_advance(50)
		spent += 50


func _lid(state: StringName, cause: StringName) -> void:
	_bus().emit_signal(&"lid_changed", state, cause)
	await H.settle(tree)


func _count(signal_name: StringName, arg: Variant) -> int:
	var n: int = 0
	for a: Variant in heard(signal_name):
		if a == arg:
			n += 1
	return n


## Runs "Do it for me" to the end, answering the lid as the view would.
func _do_it_all() -> void:
	var f: HandFeedFlow = _flow()
	_advance(HandFeedFlow.ENTRY_S * 1000.0 * UiMotion.time_scale + 50)
	f.do_it()
	_advance(50)
	await _lid(&"off", &"assist")
	_run_until(func() -> bool: return not f.is_assisting() or heard(&"lid_requested").has(false))
	await _lid(&"on", &"assist")


# ------------------------------------------------------------------ entry (ux §25.2, §25.3)
func test_feed_opens_the_counter_at_once_and_sends_the_free_region_once() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	check(f.is_active(), "Feed opens the counter")
	check(not FileAccess.file_exists("res://src/ui/sheets/feed_sheet.gd"), "there is no feed sheet")
	check(not ui.sheets.has_open_sheet(), "no sheet opens")
	check(ui.counter.visible and not ui.hud.action_bar.visible, "the counter's controls replace the bar")
	check(heard(&"feed_draft_changed").size() >= 1, "the first draft goes to the view")
	var regions: Array = heard(&"jar_region_changed")
	check(regions.size() >= 1, "a region goes out")
	var region: Rect2 = regions[regions.size() - 1]
	check_eq(region, ui.counter.free_region(), "the region is the free region")
	var before: int = regions.size()
	_bus().emit_signal(&"feed_manual", true)
	await H.settle(tree)
	_bus().emit_signal(&"feed_tapped", &"jar", Vector2(100, 300))
	await H.settle(tree)
	check_eq(heard(&"jar_region_changed").size(), before, "hiding or showing the controls never moves the camera")
	check_eq(ui.counter.plate.line_texts()[0], tr(&"COUNTER_LINE_START"), "the plate reads Just starter")


func test_a_refused_open_shows_the_reason_and_nothing_moves() -> void:
	await boot("moldy")
	check_eq(ui.open_counter(), GameAction.REASON_MOLDY, "moldy refuses")
	check(not _flow().is_active() and not ui.counter.visible, "no counter")


func test_a_locked_feed_records_its_refusal() -> void:
	await boot("moldy")
	await tap_action(&"feed")
	check(not _flow().is_active(), "a locked Feed opens no counter")
	check_eq(_flow().last_refusal, GameAction.REASON_MOLDY, "the refusal reads as open_counter()'s")
	check(ui.toast.is_shown() and ui.toast.label.text == tr(GameAction.REASON_MOLDY), "and its toast shows")


func test_the_background_reaches_the_flow_through_the_ui() -> void:
	await _open()
	ui.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(_flow().suspended and _flow().is_active(), "paused: the draft stays, suspended")
	ui.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(_flow().draft == null, "a desktop quit drops it")
	check_eq(heard(&"hand_feed_ended").size(), 0, "quietly, with no ending")


func test_the_ui_holds_the_frame_cap_while_the_counter_is_open() -> void:
	# Bus.frame_cap_held is T1's (50a7a41); before that merge the test adds a stand-in user signal.
	var bus: Node = _bus()
	var added: bool = not bus.has_signal(&"frame_cap_held")
	if added:
		bus.add_user_signal("frame_cap_held", [{"name": "source", "type": TYPE_STRING_NAME}, {"name": "held", "type": TYPE_BOOL}])
	var seen: Array[bool] = []
	var on_cap: Callable = func(source: StringName, held: bool) -> void:
		if source == &"ui":
			seen.append(held)
	bus.connect(&"frame_cap_held", on_cap)
	await _open()
	check_eq(seen, [true] as Array[bool], "held once when the counter opens")
	_flow().cancel()
	await tree.process_frame
	check_eq(seen, [true, false] as Array[bool], "let go once when it ends")
	bus.disconnect(&"frame_cap_held", on_cap)
	if added:
		bus.remove_user_signal("frame_cap_held")


# ------------------------------------------------------------------ the controls rule (ux §25.5)
func test_a_manual_press_hides_the_controls_and_only_a_tap_brings_them_back() -> void:
	await _open()
	var c: CounterControls = ui.counter
	check(c.is_shown(), "shown at the entry")
	_bus().emit_signal(&"feed_manual", true)
	await H.settle(tree, 6)
	check(not c.is_shown(), "a manual press hides them")
	check(c.box.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED, "their touch goes at once")
	check(c.handle.visible, "the handle sits where the bar was")
	_bus().emit_signal(&"feed_manual", false)
	_advance(60000)
	await H.settle(tree)
	check(not c.is_shown(), "no timer brings them back")
	_bus().emit_signal(&"feed_tapped", &"counter", Vector2(10, 400))
	await H.settle(tree, 6)
	check(c.is_shown(), "any tap in 3D brings them back")
	check(not c.tip_tag.visible, "the tap that brought them back names nothing")
	_bus().emit_signal(&"feed_tapped", &"jug", Vector2(10, 400))
	await H.settle(tree)
	check(c.is_shown(), "a tap while shown never hides them")
	check(c.tip_tag.visible and c.tip_tag.label.text == tr(&"COUNTER_TIP_JUG"), "it shows the prop's tooltip")
	_bus().emit_signal(&"feed_manual", true)
	await H.settle(tree, 6)
	c.handle.pressed.emit()
	await H.settle(tree, 6)
	check(c.is_shown(), "the handle brings them back too")


func test_the_handle_says_tap_for_buttons_for_three_visits() -> void:
	await _open()
	var c: CounterControls = ui.counter
	c.visit = 3
	c._refresh_handle()
	check_eq(c.handle.text, tr(&"COUNTER_HANDLE"), "words on the third visit")
	c.visit = 4
	c._refresh_handle()
	check_eq(c.handle.text, "", "the chevron alone after")


# ------------------------------------------------------------------ the button path (ux §25.6)
func test_a_button_with_the_lid_on_takes_the_lid_off_first() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	var water: CounterBarButton = ui.counter.bar.button(&"water")
	water.button_down.emit()
	check(heard(&"lid_requested").has(true), "the lid-off assist runs first")
	await _lid(&"off", &"assist")
	_advance(50)
	water.button_up.emit()
	check_eq(f.draft.water_g, HandHold.TAP_G, "a tap is 1 g of water")
	var out: CounterBarButton = ui.counter.bar.button(&"pour_out")
	var total: float = f.draft.total_g()
	out.button_down.emit()
	_advance(50)
	out.button_up.emit()
	check_close(f.draft.total_g(), total - HandHold.TAP_G, 0.0, 0.001, "a tap pours 1 g out")


func test_the_hold_rates_and_the_prop_lead() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	await _lid(&"off", &"player")
	f.prop_lead = func(_op: StringName, _id: StringName) -> float: return 0.4
	f.press(&"water")
	_advance(HandHold.TAP_MAX_MS)
	_advance(400)
	check_eq(f.draft.water_g, 0.0, "nothing pours during the dead zone and the prop's approach")
	_advance(1000)
	check_close(f.draft.water_g, HandHold.RATE_START_G_S, 0.0, 0.6, "10 g in the first second")
	_advance(1000)
	check_close(f.draft.water_g, HandHold.RATE_START_G_S + HandHold.RATE_FAST_G_S, 0.0, 1.2, "then 30 g/s")
	check(not f.release(&"water"), "a hold is not a tap")
	check(heard(&"feedback").has(&"feed_hold") and heard(&"feedback").has(&"feed_tick"), "the hold's haptics")
	check(not heard(&"feedback").has(&"success"), "no success haptic from the UI (D-120)")


## Holds `button` in 16 ms frames until `done` holds; returns how long the last gram before the limit took, in ms.
func _hold_to_limit(f: HandFeedFlow, button: StringName, left: Callable, limit_ms: int = 30000) -> int:
	f.press(button)
	var last_gram_at: int = -1
	var spent: int = 0
	while float(left.call()) > 1e-6 and spent < limit_ms:
		_advance(16)
		spent += 16
		if last_gram_at < 0 and float(left.call()) <= 1.0:
			last_gram_at = _ms
	var took: int = _ms - last_gram_at if last_gram_at >= 0 else -1
	f.release(button)
	return took


func test_a_held_button_eases_into_the_full_and_scrape_limits() -> void:
	# ux §25.8: "Over the last 10 g, the pour eases down to 3 g/s ... The hold buttons stop the same way" (QA-P6-50).
	await _open()
	var f: HandFeedFlow = _flow()
	await _lid(&"off", &"player")
	var took: int = _hold_to_limit(f, &"water", func() -> float: return f.draft.room_g())
	check_close(f.draft.total_g(), SimConstants.JAR_CAPACITY_G, 0.0, 0.001, "the water stops at 200 g")
	# 30 g/s eased linearly to 3 g/s over the last 10 g: the last gram takes about 240 ms (48 ms uneased).
	check(took >= 200 and took <= 300, "the last gram before 200 g takes about 240 ms: %d ms" % took)
	check_eq(_count(&"feedback", &"feed_bound"), 1, "one feed_bound at the full jar")
	took = _hold_to_limit(f, &"pour_out", func() -> float: return f.draft.total_g() - SimConstants.SCRAPE_G)
	check_close(f.draft.total_g(), SimConstants.SCRAPE_G, 0.0, 0.001, "the pour-out stops at the scrape")
	# 30 g/s eased to 3 g/s over the last 5 g: the last gram takes about 176 ms.
	check(took >= 150 and took <= 250, "the last gram before the scrape takes about 176 ms: %d ms" % took)
	check_eq(_count(&"feedback", &"feed_bound"), 2, "one feed_bound at the scrape")


func test_flour_tap_opens_the_tray_and_a_chip_picks_the_bag() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	# D-116: all four bags on the counter (the fixture predates it).
	f.draft.bags.assign(SimConstants.FLOUR_IDS)
	var flour: CounterBarButton = ui.counter.bar.button(&"flour")
	flour.button_down.emit()
	await _lid(&"off", &"assist")
	flour.button_up.emit()
	await H.settle(tree)
	check(ui.counter.tray.is_open(), "a Flour tap opens the tray")
	check_eq(f.draft.flour_total_g(), 0.0, "and pours nothing")
	for id: StringName in f.draft.bags:
		check(ui.counter.tray.chip(id) != null, "a chip for %s" % id)
	var other: StringName = &""
	for id: StringName in f.draft.bags:
		if id != f.draft.bag:
			other = id
	if not check(other != &"", "more than one bag on the shelf: %s" % [f.draft.bags]):
		return
	var chip: Button = ui.counter.tray.chip(other)
	chip.button_down.emit()
	chip.button_up.emit()
	await H.settle(tree)
	check_eq(f.draft.bag, other, "the chip makes its bag current")
	check(not ui.counter.tray.is_open(), "and closes the tray")
	check(ui.counter.tray.chip(other).button_pressed, "the current chip is checked (not color alone)")


# ------------------------------------------------------------------ "Do it for me" and the commit (ux §25.6, §25.9)
func test_do_it_for_me_feeds_once_with_one_settle_and_the_result_card() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	var before: int = session.get_history().real_feeds
	await _do_it_all()
	await wait(HandFeedFlow.LID_ASSIST_S)
	await H.settle(tree, 6)
	check(not f.is_active(), "the lid going on finishes it")
	check_eq(f.last_ending, JarDraft.ENDING_APPLIED, "applied")
	check_eq(session.get_history().real_feeds, before + 1, "one feed")
	check_eq(_count(&"feed_moment", &"settle"), 1, "one settle")
	check(not heard(&"feedback").has(&"settle"), "no feedback at the settle (D-120)")
	check(ui.card.is_shown() and ui.card.kind == &"feed_result", "the result card")
	check(ui.hud.action_bar.visible and not ui.counter.visible, "the bar comes back")


func test_the_lids_own_snap_or_auto_close_never_applies() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	await _lid(&"off", &"player")
	f.apply_op(JarDraft.OP_POUR_WATER, 20.0)
	await _lid(&"on", &"snap")
	await _lid(&"on", &"auto")
	check(f.is_active(), "snap and auto never commit (HF-15)")
	await _lid(&"off", &"player")
	await _lid(&"on", &"player")
	check(not f.is_active(), "the player's lid commits")


func test_lid_on_with_loose_flour_runs_the_close_stir_first() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	await _lid(&"off", &"player")
	f.apply_op(JarDraft.OP_POUR_FLOUR, 30.0)
	f.apply_op(JarDraft.OP_POUR_WATER, 30.0)
	check(f.draft.loose_g() > 0.0, "something is loose")
	ui.counter.right_pill.pressed.emit()
	check(not heard(&"lid_requested").has(false), "the lid waits for the stir")
	_advance(int(HandFeedFlow.CLOSE_STIR_S * 1000.0 * UiMotion.time_scale) + 50)
	check_eq(f.draft.loose_g(), 0.0, "the close stir mixes it in")
	check(heard(&"lid_requested").has(false), "then the lid goes on")


func test_an_adjust_shows_its_journal_line_and_no_card() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	await _lid(&"off", &"player")
	f.apply_op(JarDraft.OP_POUR_WATER, 5.0)
	f.apply_op(JarDraft.OP_STIR, 2.0)
	check_eq(f.draft.commit_kind(), JarDraft.COMMIT_ADJUST, "water and a stir with no flour is an adjust")
	_advance(int(HandFeedFlow.CLOSE_STIR_S * 1000.0 * UiMotion.time_scale) + 50)
	await _lid(&"on", &"player")
	await wait(HandFeedFlow.LID_ASSIST_S)
	await H.settle(tree, 6)
	check_eq(f.last_ending, JarDraft.ENDING_APPLIED, "it applies")
	check(not (ui.card.is_shown() and ui.card.kind == &"feed_result"), "no result card")
	# This fixture's commit also opens unlocks and lessons, journaled after the adjust: the toast must still be the
	# adjust's own line, not the newest entry.
	var e: JournalEntry = null
	var adjusts: int = 0
	for j: JournalEntry in session.get_journal():
		if j.kind == &"adjust":
			e = j
			adjusts += 1
	check_eq(adjusts, 1, "one adjust entry")
	if e == null:
		return
	check_eq(e.text_key, &"JOURNAL_LOG_ADJUST_WATER", "water with no pour out")
	var args: Dictionary = e.data.duplicate()
	args.merge(e.args, true)
	check(ui.toast.is_shown() and ui.toast.label.text == session.format_text(e.text_key, args),
		"the toast is the adjust's journal line: %s" % ui.toast.label.text)


func test_close_and_back_cancel_with_the_toast_only_when_the_jar_reverts() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	ui.counter.plate.close_button.pressed.emit()
	await H.settle(tree)
	check_eq(f.last_ending, JarDraft.ENDING_CANCELED, "✕ cancels")
	check(not ui.toast.is_shown(), "nothing changed: no toast")
	check_eq(_count(&"hand_feed_ended", JarDraft.ENDING_CANCELED), 1, "one ending")
	check_eq(ui.open_counter(), &"", "it opens again")
	await H.settle(tree)
	await _lid(&"off", &"player")
	f.apply_op(JarDraft.OP_POUR_OUT, 10.0)
	ui.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await H.settle(tree)
	check_eq(f.last_ending, JarDraft.ENDING_CANCELED, "Android back is ✕")
	check(ui.toast.is_shown() and ui.toast.label.text == tr(&"HAND_TOAST_STOPPED"), "the jar reverts: the toast")


func test_mold_mid_feed_ends_with_no_toast() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	var snap: StarterSnapshot = H.snapshot(&"moldy")
	f._on_state_changed(snap, VisualParams.new())
	await H.settle(tree)
	check_eq(f.last_ending, JarDraft.ENDING_MOLD, "mold ends it")
	check(not ui.toast.is_shown(), "with no toast")


# ------------------------------------------------------------------ the live plate (ux §25.7)
func test_the_plate_reads_the_ratio_water_and_shares() -> void:
	await _open()
	var f: HandFeedFlow = _flow()
	await _lid(&"off", &"player")
	f.draft.bags.assign(SimConstants.FLOUR_IDS)
	f.draft.pour_out_to_kept(20.0)
	var kept: float = f.draft.kept_g
	f.apply_op(JarDraft.OP_POUR_WATER, kept)
	_advance(50)
	await H.settle(tree)
	var lines: PackedStringArray = ui.counter.plate.line_texts()
	check(lines[0].begins_with("1 : 0 : 1"), "the ratio with water alone: %s" % lines[0])
	check(not lines[0].contains(" · "), "no hydration while there's no flour: %s" % lines[0])
	f.apply_op(JarDraft.OP_POUR_FLOUR, kept)
	_advance(50)
	await H.settle(tree)
	lines = ui.counter.plate.line_texts()
	check(lines[0].begins_with("1 : 1 : 1"), "the ratio: %s" % lines[0])
	var water: String = Keys.format(&"COUNTER_LINE_WATER", {"pct": CounterText.pct(f.draft.hydration_pct())})
	check(lines[0].ends_with(CounterPlate.JOIN + water), "then the jar's hydration: %s" % lines[0])
	check(not ui.counter.plate.share_label.visible, "no shares line with one flour")
	var other: StringName = &""
	for id: StringName in f.draft.bags:
		if id != f.draft.bag:
			other = id
	f.pick_bag(other)
	f.apply_op(JarDraft.OP_POUR_FLOUR, kept)
	_advance(50)
	await H.settle(tree)
	check(ui.counter.plate.share_label.visible, "a blend shows the shares")
	check(ui.counter.plate.share_label.text.contains(tr(CounterText.flour_key(other))), "with the flour's name")
	check(ui.counter.plate.share_label.text.contains("50"), "half and half: %s" % ui.counter.plate.share_label.text)
	# A third flour at a third: the plate shows the journal line's own split (FeedAction.share_pcts), 34, 33, 33.
	var third: StringName = &""
	for id: StringName in f.draft.bags:
		if float(f.draft.flours_g.get(id, 0.0)) <= 0.0:
			third = id
			break
	f.pick_bag(third)
	f.apply_op(JarDraft.OP_POUR_FLOUR, kept)
	_advance(50)
	await H.settle(tree)
	var want := PackedStringArray()
	for p: Array in FeedAction.share_pcts(f.draft.flours_g):
		want.append(Keys.format(&"COUNTER_LINE_SHARE", {"flour": String(CounterText.flour_key(p[1])), "pct": int(p[0])}))
	check_eq(want.size(), 3, "three flours in the split")
	check_eq(ui.counter.plate.share_label.text, CounterPlate.JOIN.join(want), "the plate reads the journal's split")


# ------------------------------------------------------------------ B7 on the counter (ux §25.10)
func test_b7_coaches_follow_the_next_move() -> void:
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
	_ms = 1000
	_flow().now_ms = func() -> int: return _ms
	await tap_action(&"feed")
	var f: HandFeedFlow = _flow()
	check(f.is_active() and f.tour, "B7's counter")
	check(not f.skip_allowed, "no Skip in B7")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_COUNTER_INTRO"), "the intro read first")
	check(not ob.catcher.visible, "never blocking")
	ob.advance_read()
	await H.settle(tree)
	check_eq(ob.coach.label.text, tr(&"ONBOARD_COUNTER_LID_OFF"), "then the lid-off coach")
	await _lid(&"off", &"player")
	_advance(50)
	await H.settle(tree)
	check_eq(ob.coach.label.text, tr(&"ONBOARD_COUNTER_POUR_OUT").format(CounterNotes.hint_args(f.draft)),
		"then pour out, with the keep")
	ui.counter.plate.close_button.pressed.emit()
	await H.settle(tree, 4)
	check_eq(ob.beat, &"b7", "a stopped feed stays in B7")
	check_eq(ob.coach.label.text, tr(&"ONBOARD_FEED_COACH"), "the Feed coach comes back")
	ob.skip_tour()
	await H.settle(tree)
	check(not ob.coach.is_shown(), "Skip removes the coaches")


# ------------------------------------------------------------------ layout (D-109: the SE and the 17 Pro Max)
func test_layout_on_the_se() -> void:
	await _check_layout(SE)


func test_layout_on_the_17_pro_max() -> void:
	await _check_layout(MAX)


func _check_layout(device: String) -> void:
	await _open("active", device)
	var c: CounterControls = ui.counter
	var view: Rect2 = Rect2(Vector2.ZERO, ui.size)
	for part: Control in [c.plate, c.pills, c.bar] as Array[Control]:
		check(view.encloses(part.get_global_rect()), "%s: %s on screen" % [device, part.name])
	check(c.plate.get_global_rect().end.y <= c.free_region().position.y, "%s: the plate is above the region" % device)
	check(c.free_region().end.y <= c.pills.get_global_rect().position.y, "%s: the region is above the pills" % device)
	check(c.pills.get_global_rect().end.y <= c.bar.get_global_rect().position.y, "%s: pills over the bar" % device)
	check(c.free_region().size.y >= 300.0, "%s: the free region is %.0f tall" % [device, c.free_region().size.y])
	check_close(c.pills.size.y, CounterControls.PILL_H, 0.0, 0.5, "%s: the pill row is 56" % device)
	check_close(c.bar.size.y, Hud.BAR_HEIGHT, 0.0, 0.5, "%s: the bar is 72" % device)
	for b: CounterBarButton in c.bar.buttons():
		check(b.size.x >= 64.0 and b.size.y >= 64.0, "%s: %s is a 64 pt target" % [device, b.name])


# ------------------------------------------------------------------ QA's seams (QA-P6-33, QA-P6-39)
func test_the_qa_seams() -> void:
	await _open("active", SE)
	check(ui.hand_flow == ui.hand_feed_flow(), "ui.hand_flow")
	for id: StringName in [&"pour_out", &"flour", &"water", &"stir"] as Array[StringName]:
		check(ui.counter.bar.button(id) != null, "ui.counter.bar.button(%s)" % id)
	check(ui.counter.plate.line_texts().size() >= 1, "ui.counter.plate.line_texts()")
	var points: Array[StringName] = [&"open", &"pour", &"flour", &"blend", &"water", &"stir", &"commit"]
	check_eq(HandFeedQa.POINTS, points, "the driver's points")
	var line: String = HandFeedFlow.qa_grams(_flow().draft)
	check(line.begins_with("kept=") and line.contains(" water="), "the QA line's fields: %s" % line)
	for id: StringName in _flow().draft.bags:
		check(line.contains("%s=" % id), "every bag in the line: %s" % id)
