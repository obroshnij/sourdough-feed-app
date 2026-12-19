extends CounterWorldCase
## QA, 6D (test-plan AC-42.21's close stir, HF-04b; architecture §17.5; D-120): closing a jar with flour or water
## still loose on top, end to end through T3's flow, T2's view and the lid, at full UI speed (UiMotion.time_scale
## 1.0, so CLOSE_STIR_S is the real 1.0 s on the case's clock).
## - By "Lid on": the flow stirs for 1.0 s, then asks for the lid. The lid never closes while anything is loose.
## - By a carry: the lid waits 20 mm over the mouth (Bus.feed_close_held, once), T3 stirs, and the lid seats only
##   once loose_g() is 0. With nobody stirring, the fallback seats it after HOVER_WAIT_S (2.0 s).
## - Either way the feed commits once.

const STIR_MS: int = int(HandFeedFlow.CLOSE_STIR_S * 1000.0)
## One frame of slack each side of the 1.0 s stir (Mac estimate, real frames).
const FRAME_SLACK_MS: int = 60


func test_hf_04b_lid_on_with_loose_flour_and_water_stirs_1_s_before_the_lid_closes() -> void:
	if not await _loose_jar():
		return
	var feeds: int = session.get_history().real_feeds
	var from: int = order.size()
	var t0: int = ms
	ui.counter.right_pill.pressed.emit()
	var loose_at_ask: float = -1.0
	var ask_ms: int = -1
	var t_end: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < t_end and ask_ms < 0:
		await frames(1)
		check(lid_state() == &"off" or order_index(&"lid_requested", false, from) >= 0,
			"the lid stays off until the flow asks for it (now %s)" % lid_state())
		if order_index(&"lid_requested", false, from) >= 0:
			ask_ms = ms
			loose_at_ask = draft().loose_g() if draft() != null else 0.0
	if not check(ask_ms >= 0, "Lid on asks for the lid (lid_requested false)"):
		return
	check(ask_ms - t0 >= STIR_MS - FRAME_SLACK_MS and ask_ms - t0 <= STIR_MS + 2 * FRAME_SLACK_MS,
		"the stir runs 1.0 s first: %d ms (Mac estimate)" % (ask_ms - t0))
	check(loose_at_ask <= 1e-9, "nothing loose when the lid is asked for: %.4f g" % loose_at_ask)
	check(order_index(&"feedback", &"stir_done", from) >= 0, "stir_done when all is mixed: %s" % str(rows(&"feedback", from)))
	await _check_one_commit(from, feeds)


func test_hf_04b_a_carried_lid_waits_over_the_mouth_until_nothing_is_loose() -> void:
	if not await _loose_jar():
		return
	var feeds: int = session.get_history().real_feeds
	var from: int = order.size()
	var lid_from: int = lid_log.size()
	await _carry_to_mouth()
	if not check(await until(func() -> bool: return rows(&"feed_close_held", from).size() > 0, 2.0),
			"the carried lid reaches the mouth and holds (feed_close_held)"):
		return
	var held_ms: int = ms
	check(world.lid.hovering(), "the lid hovers over the mouth")
	var seat: Vector2 = await _descent()
	if not check(seat.x >= 0.0, "the lid comes down onto the mouth (lid log %s)" % str(lid_log.slice(lid_from))):
		return
	var seat_ms: int = int(seat.x)
	var seat_loose: float = seat.y
	check_eq(rows(&"feed_close_held", from).size(), 1, "feed_close_held goes out once")
	check(seat_loose <= 1e-9, "the lid seats only with nothing loose: %.4f g" % seat_loose)
	check(seat_ms - held_ms >= STIR_MS - FRAME_SLACK_MS and seat_ms - held_ms < int(JarLid.HOVER_WAIT_S * 1000.0),
		"it waits for the 1.0 s stir, not the 2.0 s fallback: %d ms (Mac estimate)" % (seat_ms - held_ms))
	await _check_one_commit(from, feeds)


func test_hf_04b_with_nobody_stirring_the_fallback_seats_it_after_2_s() -> void:
	if not await _loose_jar():
		return
	# Nobody answers feed_close_held: the flow's link to it is cut for this test.
	var bus: Node = tree.root.get_node(^"Bus")
	var link: Callable = Callable(flow, &"_on_close_held")
	if not check(bus.is_connected(&"feed_close_held", link), "the flow listens to feed_close_held"):
		return
	bus.disconnect(&"feed_close_held", link)
	var from: int = order.size()
	var lid_from: int = lid_log.size()
	await _carry_to_mouth()
	if not check(await until(func() -> bool: return rows(&"feed_close_held", from).size() > 0, 2.0), "the lid holds"):
		bus.connect(&"feed_close_held", link)
		return
	var held_ms: int = ms
	var seat: Vector2 = await _descent()
	bus.connect(&"feed_close_held", link)
	check(seat.x >= 0.0, "the fallback seats it (lid log %s)" % str(lid_log.slice(lid_from)))
	check(seat.y > 0.0, "with flour and water still loose (%.2f g): nobody stirred" % seat.y)
	var wait: int = int(seat.x) - held_ms
	check(wait >= int(JarLid.HOVER_WAIT_S * 1000.0) - FRAME_SLACK_MS, "only after HOVER_WAIT_S: %d ms (Mac estimate)" % wait)


# ------------------------------------------------------------------ helpers

## A fed jar at full UI speed, lid off by its assist, with 20 g of flour and 20 g of water loose on top.
func _loose_jar() -> bool:
	if not await mount_feed():
		return false
	UiMotion.time_scale = 1.0
	if not check(await open_lid(), "the lid comes off by its assist"):
		return false
	await frames(10)
	emit(&"feed_manual", [true])
	emit(&"feed_op", [JarDraft.OP_POUR_FLOUR, 20.0])
	emit(&"feed_op", [JarDraft.OP_POUR_WATER, 20.0])
	emit(&"feed_manual", [false])
	await frames(5)
	return check(draft().loose_g() >= 39.9, "40 g loose on top (%.2f g)" % draft().loose_g())


## Waits (up to 4 s) for the hovering lid to start down onto the mouth: (the case's ms then, grams loose then), or
## (-1, -1). The hover holds hover_k at 1; it leaves 1 on the frame the hover clears or runs out.
func _descent() -> Vector2:
	var t_end: int = Time.get_ticks_msec() + 4000
	var was_up: bool = false
	while Time.get_ticks_msec() < t_end:
		var k: float = world.lid.hover_k
		if k >= 0.999:
			was_up = true
		elif was_up:
			return Vector2(float(ms), draft().loose_g() if draft() != null else 0.0)
		await frames(1)
	return Vector2(-1.0, -1.0)


## A finger carries the resting lid along its path to the mouth and lets go there.
func _carry_to_mouth() -> void:
	var path: PackedVector2Array = world.call(&"_carry_path") as PackedVector2Array
	var from_pt: Vector2 = path[0]
	var to_pt: Vector2 = path[1]
	check(world.feed_target(from_pt) == FeedTouch.LID, "the resting lid is the target at its spot")
	var t: int = ms + 10
	touch(0, from_pt, true, t)
	for i: int in 20:
		t += 16
		drag(0, from_pt.lerp(to_pt, float(i + 1) / 20.0), t)
		await frames(1)
	touch(0, to_pt, false, t + 30)
	await frames(1)


## The feed commits once: one hand_feed_ended (applied), one more real feed in the history.
func _check_one_commit(from: int, feeds_before: int) -> void:
	var ended: bool = await until(func() -> bool: return rows(&"hand_feed_ended", from).size() > 0, 4.0)
	check(ended, "the feed ends")
	await frames(10)
	var ends: Array[Array] = rows(&"hand_feed_ended", from)
	check(ends.size() == 1 and ends[0][1] == JarDraft.ENDING_APPLIED, "one ending, applied: %s" % str(ends))
	check_eq(session.get_history().real_feeds, feeds_before + 1, "one feed in the history")
