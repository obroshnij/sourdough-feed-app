extends TestCase
## The hold on the jar (ux §24.2 "The hold"; T3's HandHold has the same numbers): the tap window, a tap is
## exactly 1 g, 10 then 30 g/s, 5 g/s within 10 g of the target, the 400 ms catch, 5 g/s after it, a bound
## stops it until the next press.

const DT: float = 1.0 / 120.0


func _run(h: HandFeedHold, seconds: float, target_ahead: float) -> float:
	var g: float = 0.0
	for i: int in int(round(seconds / DT)):
		g += h.step(DT, target_ahead - g)
	return g


func test_a_tap_is_exactly_1_g_and_the_window_moves_nothing() -> void:
	var h := HandFeedHold.new()
	h.press()
	var g: float = _run(h, 0.2, INF)
	check_eq(g, 0.0, "nothing moves in the first %d ms" % HandFeedHold.TAP_MAX_MS)
	check_eq(h.release(), 1.0, "released inside the window: a 1 g tap")
	h.press()
	_run(h, 0.3, INF)
	check_eq(h.release(), 0.0, "a hold is not a tap")


func test_rates_start_then_fast() -> void:
	var h := HandFeedHold.new()
	h.press()
	var first: float = _run(h, 1.0, INF)
	check_close(first, HandFeedHold.RATE_START_G_S * 0.75, 0.0, 0.2, "10 g/s from 250 ms to 1 s (%.2f g)" % first)
	var next: float = _run(h, 1.0, INF)
	check_close(next, HandFeedHold.RATE_FAST_G_S, 0.0, 0.3, "30 g/s after 1 s (%.2f g)" % next)


func test_near_the_target_slow_then_the_catch_then_slow() -> void:
	var h := HandFeedHold.new()
	h.press()
	var moved: float = 0.0
	var to: float = 25.0
	var near_rate_seen: bool = false
	var t: float = 0.0
	var caught_at: float = -1.0
	while t < 8.0:
		var g: float = h.step(DT, to - moved)
		if to - moved <= HandFeedHold.NEAR_G and to - moved > 0.0 and g > 0.0:
			near_rate_seen = near_rate_seen or absf(g - HandFeedHold.RATE_NEAR_G_S * DT) < 1e-6
		moved += g
		t += DT
		if caught_at < 0.0 and h.caught:
			caught_at = t
	check(near_rate_seen, "5 g/s within 10 g of the target")
	check(caught_at > 0.0, "the hold caught the target")
	var h2 := HandFeedHold.new()
	h2.press()
	var m2: float = 0.0
	while not h2.caught:
		m2 += h2.step(DT, 25.0 - m2)
	check_eq(m2, 25.0, "it lands exactly on the target")
	var during: float = _run(h2, float(HandFeedHold.CATCH_MS) / 1000.0 - 0.02, -1.0)
	check_eq(during, 0.0, "the catch holds %d ms" % HandFeedHold.CATCH_MS)
	var after: float = _run(h2, 1.0, -1.0)
	check_close(after, HandFeedHold.RATE_NEAR_G_S, 0.0, 0.25, "then 5 g/s while still held (%.2f)" % after)


func test_a_bound_stops_it_until_the_next_press() -> void:
	var h := HandFeedHold.new()
	h.press()
	_run(h, 0.5, INF)
	h.stop()
	check_eq(_run(h, 1.0, INF), 0.0, "stopped at the bound")
	h.release()
	h.press()
	check(_run(h, 0.5, INF) > 0.0, "a new press moves again")
	check_eq(HandFeedView.HOLD_CATCH_S, float(HandFeedHold.CATCH_MS) / 1000.0, "HOLD_CATCH_S matches CATCH_MS")
