extends HoldCase
## QA, Phase 6B: how a held jar meets everything else (test-plan AC-41.3, AC-41.7, AC-41.9, HOLD-05,
## HOLD-06; architecture §15.6 and §15.7, ux §23.5, game-mechanics §13).
## - The view's safety net (World only, T3's part played by the test through Bus): every screen request that
##   arrives while held puts the jar back first and runs once it's on the counter.
## - The UI's rules (World and UiRoot): an attention event puts the jar back, waits for on_counter, then the
##   usual 600 ms; info and nudge wait; Inspect then "Pick it up" lifts once, after sheet_closed.
## - The background: APPLICATION_PAUSED and WM_CLOSE_REQUEST snap the jar back and the lid on; FOCUS_OUT
##   changes nothing.
## Headless and Mac only: orders and states, not frame times.


const FEED_TOUCH: String = "res://src/view/feed_touch.gd"


## HOLD-05: a sheet that opens anyway (the UI swaps the bar, so it shouldn't) snaps the jar back with no
## set-down animation (architecture §15.6).
func test_hold_05_a_sheet_snaps_the_jar_back() -> void:
	if not await _held_world():
		return
	var rest: Transform3D = _rest
	var h0: int = hold_log.size()
	emit(&"sheet_opened", [&"feed"])
	await frames(2)
	check_eq(hold_state(), &"on_counter", "on the counter within 2 frames")
	check_eq(hold_states(h0), [&"on_counter"] as Array[StringName], "a snap, not the set-down animation")
	var off: Vector2 = off_by(world.jar.global_transform, rest)
	check(off.x <= LAND_POS_M and off.y <= LAND_BASIS, "in its place (%.5f m, basis %.5f)" % [off.x, off.y])
	emit(&"sheet_closed", [&"feed"])


## HOLD-05: an inspect framing waits for the counter, then runs.
func test_hold_05_a_camera_focus_waits_for_the_counter() -> void:
	if not await _held_world():
		return
	var h0: int = hold_log.size()
	emit(&"camera_focus_requested", [&"bubbles"])
	check(await until(func() -> bool: return hold_state() == &"on_counter", 2.0), "put back first")
	var row: Dictionary = _first(&"on_counter", h0)
	check(not row.is_empty() and row["focus"] != &"bubbles", "the framing hadn't started at on_counter")
	check(await until(func() -> bool: return world.rig.focus_target == &"bubbles", 2.0), "then the bubbles framing runs")
	emit(&"camera_focus_released")


## HOLD-05: the smell moment opens the lid only after the jar is back on the counter.
func test_hold_05_smell_opens_the_lid_after_the_put_back() -> void:
	var trigger: StringName = &"smell_moment_started"
	if not await _held_world():
		return
	var n0: int = order.size()
	emit(trigger)
	check(await until(func() -> bool: return hold_state() == &"on_counter", 2.0), "%s: put back first" % trigger)
	check(await until(func() -> bool: return lid_state() != &"on", 2.0), "%s: then the lid comes off" % trigger)
	check(await until(func() -> bool: return lid_state() == &"off", 3.0), "%s: and gets to off" % trigger)
	# D-101: a holder's own trip is the architecture's 0.7 s (full motion).
	var trip: int = lid_trip_ms(&"opening", &"off")
	check_between(float(trip), HOLDER_TRIP_MS * 0.9, HOLDER_TRIP_MS + SLACK_MS, "%s: the trip took %d ms" % [trigger, trip])
	var down: int = order_index(&"jar_hold_changed", &"on_counter", n0)
	var opening: int = order_index(&"lid_changed", &"opening", n0)
	check(down >= 0 and opening > down, "%s: the lid opened after on_counter (%d, %d)" % [trigger, down, opening])
	if opening >= 0:
		check_eq(order[opening][2], &"auto", "%s: an automatic trip" % trigger)
	await _unmount()


## HOLD-05, 6D (D-115, D-116; architecture §17.5): a feed starts on the first Bus.feed_draft_changed, and
## FeedMoment is settle-only, so the 6C feed_moment(&"discard") trigger is gone. With the jar held, the jar snaps
## onto the counter in that frame (no set-down animation) and the lid stays on: the player twists it off, or
## "Do it for me" does. Gated on p6d_core and T2's 6D view (src/view/feed_touch.gd), t2-smooth 0d2fdd6.
func test_hold_05_a_6d_feed_snaps_the_jar_down_and_keeps_the_lid_on() -> void:
	if not require(&"p6d_core"):
		return
	if not ResourceLoader.exists(FEED_TOUCH):
		skip("waits for T2's 6D view (%s)" % FEED_TOUCH)
		return
	if not await _held_world():
		return
	var h0: int = hold_log.size()
	var draft: JarDraft = session.begin_feed()
	if not check(draft != null and not draft.is_refused(), "the held, mature jar can start a feed"):
		return
	emit(&"feed_draft_changed", [draft, session.get_visuals()])
	await frames(2)
	check_eq(hold_state(), &"on_counter", "on the counter within 2 frames")
	check_eq(hold_states(h0), [&"on_counter"] as Array[StringName], "a snap, not the set-down animation")
	check(not await until(func() -> bool: return lid_state() != &"on", 1.0), "the lid stays on for 1 s (%s)" %
		lid_state())
	emit(&"hand_feed_ended", [JarDraft.ENDING_CANCELED])
	await _unmount()


## HOLD-05: a place move waits for the counter, then moves the jar.
func test_hold_05_a_place_move_waits_for_the_counter() -> void:
	if not await _held_world():
		return
	var h0: int = hold_log.size()
	var moved: Array[bool] = [false]
	var watch: Callable = func() -> bool:
		moved[0] = moved[0] or world.is_moving()
		return hold_state() == &"on_counter" and world.place == &"warm_spot" and not world.is_moving()
	check(session.apply(SetEnvironmentAction.to_location(&"warm_spot")).ok, "the move applies")
	check(await until(watch, 4.0), "back on the counter, then moved to the warm spot")
	var row: Dictionary = _first(&"on_counter", h0)
	check(not row.is_empty() and not bool(row["moving"]), "the jar wasn't moving yet at on_counter")
	check(moved[0], "the move animated after the put back")


## HOLD-05: a return with a time-lapse (the safety net; a background snaps the jar first in the app).
func test_hold_05_a_time_lapse_waits_for_the_counter() -> void:
	if not await _held_world():
		return
	var n0: int = order.size()
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var result: CatchUpResult = Demo.playback(SliceHarness.mature(), env)
	check(TimeLapsePlayer.can_play(result), "the test's time-lapse can play")
	session.resumed.emit(result)
	check(await until(func() -> bool: return order_index(&"time_lapse_started", null, n0) >= 0, 3.0),
		"the time-lapse starts")
	var down: int = order_index(&"jar_hold_changed", &"on_counter", n0)
	var started: int = order_index(&"time_lapse_started", null, n0)
	check(down >= 0 and started > down, "it started after on_counter (%d, %d)" % [down, started])
	emit(&"time_lapse_skip_requested")


## HOLD-05: the screen cover (launch or erase) puts the jar back.
func test_hold_05_the_screen_cover_puts_the_jar_back() -> void:
	if not await _held_world():
		return
	emit(&"screen_cover", [true, 0.4])
	check(await until(func() -> bool: return hold_state() == &"on_counter", 1.0), "on the counter under the cover")
	emit(&"screen_cover", [false, 0.2])


## HOLD-05 and AC-41.3: an attention event while held puts the jar back by itself (one request), waits for
## on_counter, then the usual 600 ms idle wait, then shows. Real UI timing (time_scale 1).
func test_hold_05_attention_puts_back_then_waits_600_ms() -> void:
	if not await mount("unhealthy", true):
		return
	UiMotion.time_scale = 1.0
	UiMotion.reduce = false
	if not check(await lift(), "held"):
		return
	check(await until(func() -> bool: return bool(ui.hud.call(&"is_holding")), 2.0), "the hold bar shows")
	var shown_ms: Array[int] = [-1]
	ui.presenter.present_sheet.connect(func(_e: SimEvent) -> void: shown_ms[0] = Time.get_ticks_msec())
	var n0: int = order.size()
	var h0: int = hold_log.size()
	ui.presenter.enqueue(event(&"warning_signs", &"attention", 9601))
	check(await until(func() -> bool: return shown_ms[0] >= 0, 4.0), "the attention sheet shows")
	var asks: int = 0
	for i: int in range(n0, order.size()):
		if order[i][0] == &"jar_hold_requested" and order[i][1] == false:
			asks += 1
	check_eq(asks, 1, "the UI asked to put the jar back once")
	var row: Dictionary = _first(&"on_counter", h0)
	if check(not row.is_empty(), "the jar went back: %s" % str(hold_states(h0))):
		var waited: int = shown_ms[0] - int(row["real_ms"])
		check_between(float(waited), 600.0 - 20.0, 600.0 + 400.0,
			"the sheet came %d ms after on_counter (600 ms idle wait, ux §12)" % waited)
	check(hold_states(h0).has(&"setting_down"), "an animated put back (450 ms in ux, 0.40 s in D-096)")
	check(not bool(ui.hud.call(&"is_holding")), "the action bar is back")


## HOLD-05 and AC-41.3: info and nudge events wait while the jar is held, and show once the hold bar's Put
## back has put it on the counter (nudge first, then the toast).
func test_hold_05_info_and_nudge_wait_while_held() -> void:
	if not await mount("at_peak", true):
		return
	if not check(await lift(), "held"):
		return
	var n0: int = order.size()
	ui.presenter.enqueue(event(&"first_rise", &"info", 9701))
	ui.presenter.enqueue(event(&"hungry_again", &"nudge", 9702))
	await seconds(1.0)
	check(not ui.toast.is_shown() and not ui.card.is_shown(), "nothing shows while held")
	check_eq(hold_state(), &"held", "and nothing puts the jar back for them")
	check_eq(order_index(&"jar_hold_requested", false, n0), -1, "no put back request")
	var bar: Object = ui.hud.get(&"hold_bar") as Object
	var put: BaseButton = bar.call(&"button", &"put_back") as BaseButton
	if not check(put != null, "the hold bar has Put back"):
		return
	put.pressed.emit()
	check(await until(func() -> bool: return hold_state() == &"on_counter", 2.0), "Put back puts it on the counter")
	check(await until(func() -> bool: return ui.card.is_shown() and ui.card.kind == &"nudge", 3.0), "then the nudge shows")
	check(await until(func() -> bool: return ui.toast.is_shown(), 3.0), "and the info toast")


## HOLD-05 and ux §23.8: Inspect, then "Pick it up" closes the sheet and lifts once, after sheet_closed. 2 taps.
func test_hold_05_inspect_then_pick_it_up() -> void:
	if not await mount("at_peak", true):
		return
	await tap_action(&"inspect")
	check(ui.sheets.has_open_sheet() and ui.sheets.current_id() == &"inspect", "tap 1 opens Inspect")
	var chip: BaseButton = ui.inspect_sheet.get(&"hold_chip") as BaseButton
	if not check(chip != null and chip.is_visible_in_tree(), "Inspect shows the Pick it up chip"):
		return
	var n0: int = order.size()
	var h0: int = hold_log.size()
	chip.pressed.emit()
	check(await until(func() -> bool: return hold_state() == &"held", 3.0), "tap 2 lifts the jar")
	var closed: int = order_index(&"sheet_closed", null, n0)
	var asked: int = order_index(&"jar_hold_requested", true, n0)
	check(closed >= 0 and asked > closed, "the lift was asked after sheet_closed (%d, %d)" % [closed, asked])
	check_eq(order_index(&"jar_hold_requested", true, asked + 1), -1, "asked once")
	check_eq(hold_states(h0).count(&"lifting"), 1, "one lift: %s" % str(hold_states(h0)))
	check(not ui.sheets.has_open_sheet(), "the sheet is closed")


## HOLD-06 and AC-41.3, AC-41.5: APPLICATION_PAUSED and WM_CLOSE_REQUEST snap a held jar back to its place,
## with no set-down, and the lid on (cause snap), and the UI shows the action bar with no lid pill.
## FOCUS_OUT (Control Center, a banner) changes nothing.
func test_hold_06_background_snaps_the_jar_and_the_lid() -> void:
	if not await mount("at_peak", true):
		return
	var rest: Transform3D = world.jar.global_transform
	for what: int in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_WM_CLOSE_REQUEST]:
		var tag: String = "paused" if what == Node.NOTIFICATION_APPLICATION_PAUSED else "close request"
		if not check(await open_lid(), "%s: the lid is off" % tag) or not check(await lift(), "%s: held" % tag):
			return
		var turn: Callable = func() -> void: emit(&"jar_hold_nudge", [&"turn_right"])
		turn.call()
		emit(&"jar_hold_nudge", [&"zoom_in"])
		await seconds(0.4)
		var h0: int = hold_log.size()
		var l0: int = lid_log.size()
		world.propagate_notification(what)
		ui.propagate_notification(what)
		check_eq(hold_state(), &"on_counter", "%s: on the counter at once" % tag)
		check_eq(lid_state(), &"on", "%s: the lid on at once" % tag)
		check(not hold_states(h0).has(&"setting_down"), "%s: no set-down animation: %s" % [tag, str(hold_states(h0))])
		check(lid_changes(l0).has("on/snap"), "%s: the lid snapped on: %s" % [tag, str(lid_changes(l0))])
		var off: Vector2 = off_by(world.jar.global_transform, rest)
		check(off.x <= LAND_POS_M and off.y <= LAND_BASIS, "%s: in its place, facing home (%.5f m, basis %.5f)" % [
			tag, off.x, off.y])
		await frames(3)
		check(at_home(), "%s: the camera at home %s" % [tag, str(pose())])
		check(await until(func() -> bool: return not bool(ui.hud.call(&"is_holding")), 1.0), "%s: the action bar is back" % tag)
		var pill: Control = ui.hud.get(&"lid_pill") as Control
		check(pill != null and not pill.is_visible_in_tree(), "%s: no lid pill" % tag)
		await seconds(0.3)
	if not check(await open_lid(), "focus out: the lid is off") or not check(await lift(), "focus out: held"):
		return
	var h1: int = hold_log.size()
	var l1: int = lid_log.size()
	world.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	ui.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await seconds(0.5)
	check(hold_states(h1).is_empty() and hold_state() == &"held", "focus out: still held: %s" % str(hold_states(h1)))
	check(lid_changes(l1).is_empty() and lid_state() == &"off", "focus out: the lid stays off: %s" % str(lid_changes(l1)))


## AC-41.11 and D-106 (a 6C contract): the player carries the resting lid to the mouth by a real drag and lets
## go 3% short of it, inside the 30 pt seat. It seats, waits for a twist, and with none screws itself on, which
## counts as the player's. 6C commits a feed on lid_changed(on) with cause player or assist, so this screw-on
## must never report auto.
func test_ac41_11_a_carried_lid_that_screws_itself_on_is_the_players() -> void:
	await _carry_seats_and_screws_on(0.97, "3% short of the mouth")


## QA-P6-25: a finger that ends at or past the mouth (World clamps the carry there, so t is exactly 1.0) must
## seat and screw on the same way. Before T2's c5ae709 it stayed `closing` on the mouth with no holder.
func test_ac41_11_a_carry_past_the_mouth_still_screws_itself_on() -> void:
	await _carry_seats_and_screws_on(1.2, "20% past the mouth")


## Drags the resting lid along World's own carry path (spot to mouth on screen) by `fraction` of it, a frame per
## step so the lid's pose follows the finger, lets go, and checks the seat, the wait and the self screw-on.
func _carry_seats_and_screws_on(fraction: float, tag: String) -> void:
	if not await mount("at_peak", false):
		return
	if not check(await open_lid(), "%s: the lid is off" % tag):
		return
	await seconds(0.2)
	if not check(world.has_method(&"_carry_path"), "%s: World._carry_path() gives the carry's screen path" % tag):
		return
	var path: PackedVector2Array = world.call(&"_carry_path")
	var rest: Vector2 = lid_rest_rect().get_center()
	if not check(rest.is_finite() and not jar_rect().has_point(rest), "%s: the resting lid's center is off the jar %s" % [tag, str(rest)]):
		return
	var before: Vector3 = pose()
	var l0: int = lid_log.size()
	var by: Vector2 = (path[1] - path[0]) * fraction
	touch(0, rest, true, ms + 1000)
	for i: int in 12:
		drag(0, rest + by * float(i + 1) / 12.0, ms + 16)
		await frames(1)
	await frames(2)
	var lid: Object = world.get(&"lid") as Object
	var t_let_go: float = float(lid.get(&"t"))
	touch(0, rest + by, false, ms + 16)
	check(await until(func() -> bool: return is_equal_approx(float(lid.get(&"t")), 1.0), 1.0),
		"%s: let go at t %.3f, it seats (t %.3f)" % [tag, t_let_go, float(lid.get(&"t"))])
	check(lid_state() != &"on", "%s: seated, it waits for a twist: %s" % [tag, lid_state()])
	check(await until(func() -> bool: return lid_state() == &"on", JarLid.AUTO_SCREW_WAIT_S + JarLid.AUTO_SCREW_S + 1.5),
		"%s: with no twist it screws itself on (let go at t %.3f): %s" % [tag, t_let_go, str(lid_changes(l0))])
	var seen: PackedStringArray = lid_changes(l0)
	check(not seen.is_empty() and seen[seen.size() - 1] == "on/player", "%s: on, and the player's (D-106): %s" % [tag, str(seen)])
	for row: String in seen:
		check(not row.ends_with("/auto"), "%s: no auto cause anywhere in the trip: %s" % [tag, str(seen)])
	check_eq(pose(), before, "%s: a carry never orbits" % tag)


## AC-41.7: turned and zoomed, then put back, the jar lands where it was, facing the way art composed it
## (the turn eases the short way to a whole turn), and the camera ends at home. With full motion and with
## reduce motion.
func test_ac41_7_put_back_lands_where_it_was() -> void:
	if not await mount("at_peak", false):
		return
	var rest: Transform3D = world.jar.global_transform
	for reduce: bool in [false, true]:
		var tag: String = "reduce motion" if reduce else "full motion"
		world.set_reduce_motion(reduce)
		var h0: int = hold_log.size()
		var t0: int = Time.get_ticks_msec()
		if not check(await lift(), "%s: held" % tag):
			return
		var lift_ms: int = Time.get_ticks_msec() - t0
		check(absf(zoom() - 1.0) <= HOME_ZOOM, "%s: each lift starts at 1x (D-101): %.3f" % [tag, zoom()])
		for i: int in 3:
			emit(&"jar_hold_nudge", [&"turn_right"])
			await seconds(0.35)
		emit(&"jar_hold_nudge", [&"zoom_in"])
		await seconds(0.35)
		swipe(jar_rect().get_center(), Vector2(37.0, 0.0))
		await seconds(0.6)
		var turn: float = _turn()
		check(absf(fmod(turn, 360.0)) > 1.0, "%s: turned away from home (%.1f deg)" % [tag, turn])
		check(zoom() > 1.2, "%s: zoomed in (%.2fx)" % [tag, zoom()])
		t0 = Time.get_ticks_msec()
		if not check(await put_back(), "%s: back on the counter" % tag):
			return
		var down_ms: int = Time.get_ticks_msec() - t0
		var off: Vector2 = off_by(world.jar.global_transform, rest)
		check(off.x <= LAND_POS_M and off.y <= LAND_BASIS, "%s: lands in place (%.5f m, basis %.5f)" % [tag, off.x, off.y])
		await frames(3)
		check(at_home(), "%s: the camera at home %s" % [tag, str(pose())])
		check(bad_hold_steps().is_empty(), "%s: legal changes only: %s" % [tag, ", ".join(bad_hold_steps())])
		var states: Array[StringName] = hold_states(h0)
		if reduce:
			check(lift_ms <= 400 and down_ms <= 400, "%s: lift %d ms, put back %d ms (a 200 ms cut)" % [tag, lift_ms, down_ms])
		else:
			check(states.has(&"lifting") and states.has(&"setting_down"), "%s: animated both ways: %s" % [tag, str(states)])
			# D-101: ux's 500 ms up and 450 ms down. From the request to the end state, real frames (Mac
			# estimate): 90% of the time below for a first frame's partial delta, 300 ms above for a loaded machine.
			check_between(float(lift_ms), LIFT_MS * 0.9, LIFT_MS + SLACK_MS, "%s: the lift took %d ms" % [tag, lift_ms])
			check_between(float(down_ms), DOWN_MS * 0.9, DOWN_MS + SLACK_MS, "%s: the put back took %d ms" % [tag, down_ms])


# ------------------------------------------------------------------ helpers

var _rest: Transform3D = Transform3D.IDENTITY


## World only, the at_peak fixture, full motion, the jar lifted and held. Records its resting transform first.
func _held_world() -> bool:
	if world == null:
		if not await mount("at_peak", false):
			return false
	world.set_reduce_motion(false)
	_rest = world.jar.global_transform
	return check(await lift(), "held")


## Frees the World and the Session for a loop that needs a fresh phone each round.
func _unmount() -> void:
	await after_each()
	await before_each()


## The first hold_log row in `state` at or after index `from`, or {}.
func _first(state: StringName, from: int) -> Dictionary:
	for i: int in range(from, hold_log.size()):
		if hold_log[i]["state"] == state:
			return hold_log[i]
	return {}


func _turn() -> float:
	var h: Object = world.get(&"hold") as Object
	return float(h.get(&"turn_deg")) if h != null else 0.0
