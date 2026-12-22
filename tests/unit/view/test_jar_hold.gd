extends TestCase
## HOLD-01 (architecture §15.3, D-089, D-096, D-101) and the free turn (§18.7, D-128): JarHold on its own,
## stepped with fixed deltas. The four states, k's sine easing, the unbounded turn and its inertia on the counter
## and held, the Turn buttons, the turn kept over a lift and a put back, spot turns and the reset, a request
## turning a move around, snap_down(), and the reduce-motion jumps.

const DT: float = 1.0 / 60.0


func _run(h: JarHold, seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		h.step(DT)


func test_hold_01_lift_and_put_back_follow_the_d_101_times_with_sine_easing() -> void:
	var h := JarHold.new()
	check_eq(h.state, JarHold.ON_COUNTER, "starts on the counter")
	check_eq(h.k, 0.0, "k 0")
	check_close(JarHold.LIFT_S, 0.5, 0.0, 1e-9, "D-101: 500 ms up")
	check_close(JarHold.SET_DOWN_S, 0.45, 0.0, 1e-9, "D-101: 450 ms down")
	check(h.request(true, false), "a lift starts")
	check_eq(h.state, JarHold.LIFTING, "lifting")
	check_close(h.seconds_left(), JarHold.LIFT_S, 0.0, 1e-9, "the whole lift is left")
	check(not h.request(true, false), "a second lift request changes nothing")
	h.step(JarHold.LIFT_S * 0.25)
	check_close(h.k, JarHold.ease_sine(0.25), 0.0, 1e-6, "k eases in (%.4f at a quarter)" % h.k)
	h.step(JarHold.LIFT_S * 0.25)
	check_close(h.k, 0.5, 0.0, 1e-6, "k 0.5 at half time")
	var changed: bool = false
	var steps: int = 0
	while h.state == JarHold.LIFTING and steps < 100:
		changed = h.step(DT)
		steps += 1
	check(changed, "step() reports the change to held")
	check_eq(h.state, JarHold.HELD, "held")
	check_close(float(steps) * DT + JarHold.LIFT_S * 0.5, JarHold.LIFT_S, 0.0, DT + 1e-6, "held after LIFT_S")
	check_eq(h.k, 1.0, "k 1")
	var up: Vector3 = h.offset()
	# Vector3 is single precision.
	check_close(up.y, JarHold.LIFT_UP_M, 0.0, 1e-7, "35 mm up")
	check_close(Vector2(up.x, up.z).length(), JarHold.LIFT_TOWARD_M, 0.0, 1e-7, "80 mm toward the player")
	check(h.basis().is_equal_approx(Basis.IDENTITY), "no tilt and no turn yet")
	check(h.request(false, false), "a put back starts")
	check_eq(h.state, JarHold.SETTING_DOWN, "setting down")
	check_close(h.seconds_left(), JarHold.SET_DOWN_S, 0.0, 1e-9, "the whole set-down is left")
	_run(h, JarHold.SET_DOWN_S + DT)
	check_eq(h.state, JarHold.ON_COUNTER, "back on the counter after SET_DOWN_S")
	check(h.offset().is_equal_approx(Vector3.ZERO), "on its spot")
	check(not h.request(false, false), "a put back on the counter changes nothing")


func test_hold_01_the_turn_is_unbounded_and_coasts() -> void:
	var h := JarHold.new()
	h.drag_turn(100.0)
	check_close(h.turn_deg, 50.0, 0.0, 1e-6, "§18.7: the jar turns on the counter too")
	h.drag_turn(-100.0)
	h.request(true, true)
	h.drag_turn(1000.0)
	check_close(h.turn_deg, 500.0, 0.0, 1e-6, "0.5 degrees per pt, past a whole turn")
	h.drag_turn(-3000.0)
	check_close(h.turn_deg, -1000.0, 0.0, 1e-6, "and the other way, unbounded")
	h.reduce_motion = false
	h.release_turn(400.0)
	check_close(h.turn_vel_deg_s, 200.0, 0.0, 1e-6, "a fling of 400 pt/s turns at 200 deg/s")
	var from: float = h.turn_deg
	_run(h, 3.0)
	var coast: float = h.turn_deg - from
	# Exponential decay: the whole coast is v * tau, less the tail under TURN_REST_DEG_S.
	# Stepped at 60 fps the sum runs about 3% over the continuous 50 degrees.
	check_close(coast, 200.0 * JarHold.TURN_TAU_S, 0.05, 0.0, "it coasts about v x tau (%.1f deg)" % coast)
	check_eq(h.turn_vel_deg_s, 0.0, "and stops")
	h.release_turn(400.0)
	h.drag_turn(2.0)
	check_eq(h.turn_vel_deg_s, 0.0, "a new drag stops the coast")
	h.reduce_motion = true
	h.release_turn(400.0)
	check_eq(h.turn_vel_deg_s, 0.0, "no inertia under reduce motion")


func test_hold_01_turn_buttons_step_45_degrees_over_300_ms() -> void:
	var h := JarHold.new()
	h.request(true, true)
	h.reduce_motion = false
	h.nudge_turn(JarHold.NUDGE_DEG)
	h.step(JarHold.NUDGE_S * 0.5)
	var half: float = h.turn_deg
	check_close(half, 45.0 * (1.0 - pow(0.5, 3.0)), 0.0, 1e-4, "a cubic ease out (%.2f at half time)" % half)
	h.nudge_turn(JarHold.NUDGE_DEG)
	_run(h, JarHold.NUDGE_S + DT)
	check_close(h.turn_deg, 90.0, 0.0, 1e-4, "a second press adds to the step in progress")
	h.reduce_motion = true
	h.nudge_turn(-JarHold.NUDGE_DEG)
	check_close(h.turn_deg, 45.0, 0.0, 1e-6, "reduce motion: at once")


## §18.7 refines D-096: the set-down no longer eases to a whole turn. The turn survives a lift and a put back,
## with or without reduce motion, and a snap down.
func test_free_turn_is_kept_over_lift_and_put_back() -> void:
	for start: float in [500.0, 190.0, -170.0, 30.0, 720.0]:
		for rm: bool in [false, true]:
			var h := JarHold.new()
			h.drag_turn(start / JarHold.TURN_DEG_PER_PT)
			check_close(h.turn_deg, start, 0.0, 1e-4, "%.0f: turned on the counter" % start)
			h.request(true, rm)
			_run(h, JarHold.LIFT_S + DT)
			check_eq(h.state, JarHold.HELD, "%.0f: held" % start)
			check_close(h.turn_deg, start, 0.0, 1e-4, "%.0f (reduce motion %s): kept over the lift" % [start, rm])
			h.request(false, rm)
			_run(h, JarHold.SET_DOWN_S + DT)
			check_eq(h.state, JarHold.ON_COUNTER, "%.0f: back on the counter" % start)
			check_close(h.turn_deg, start, 0.0, 1e-4, "%.0f (reduce motion %s): kept over the put back" % [start, rm])
			h.request(true, true)
			h.snap_down()
			check_close(h.turn_deg, start, 0.0, 1e-4, "%.0f: kept over a snap down" % start)


## The counter's inertia coasts like the held one, and a lift or a stop_turn() ends it.
func test_free_turn_coasts_on_the_counter_and_stops() -> void:
	var h := JarHold.new()
	h.drag_turn(20.0)
	h.release_turn(400.0)
	check_close(h.turn_vel_deg_s, 200.0, 0.0, 1e-6, "a fling on the counter turns at 200 deg/s")
	check(h.is_moving() and h.is_turning(), "it moves")
	h.step(DT)
	check(h.turn_deg > 10.0, "and coasts on the counter")
	h.stop_turn()
	check_eq(h.turn_vel_deg_s, 0.0, "stop_turn() ends it")
	check(not h.is_moving(), "nothing moves")
	h.release_turn(400.0)
	h.request(true, false)
	check_eq(h.turn_vel_deg_s, 0.0, "a lift stops the coast")
	_run(h, 0.1)
	h.drag_turn(50.0)
	var mid: float = h.turn_deg
	check_eq(h.state, JarHold.LIFTING, "lifting")
	h.drag_turn(50.0)
	check_eq(h.turn_deg, mid, "no drag turn while it lifts")


## Spot turns (§18.7): to any whole turn of the goal, the short way, with the camera's cubic ease over its time,
## ending wrapped to -180..180. A cut with reduce motion. The reset (§18.6) is a spot turn to 0.
func test_spot_turn_takes_the_short_way_and_reset_ends_at_zero() -> void:
	for start: float in [500.0, 190.0, -170.0, 30.0, 720.0, -539.0]:
		var h := JarHold.new()
		h.drag_turn(start / JarHold.TURN_DEG_PER_PT)
		var goal: float = start + wrapf(0.0 - start, -180.0, 180.0)
		h.turn_to(0.0, 0.5)
		check(h.is_moving() or is_equal_approx(goal, start), "%.0f: a spot turn moves" % start)
		h.step(0.25)
		if not is_equal_approx(goal, start):
			var half: float = lerpf(start, goal, JarHold.ease_cubic(0.5))
			check_close(h.turn_deg, half, 0.0, 1e-3, "%.0f: half way at half time (%.2f)" % [start, h.turn_deg])
			check(absf(h.turn_deg - start) <= 90.0 + 1e-3, "%.0f: the short way" % start)
		_run(h, 0.3)
		check(not h.is_moving(), "%.0f: done" % start)
		check_close(h.turn_deg, 0.0, 0.0, 1e-4, "%.0f: ends at 0, art's composed facing" % start)
		check(h.basis().is_equal_approx(Basis.IDENTITY), "%.0f: facing home" % start)
	var r := JarHold.new()
	r.drag_turn(400.0)
	r.reduce_motion = true
	r.reset_turn(0.3)
	check_eq(r.turn_deg, 0.0, "reduce motion: the reset is a cut")
	check(not r.is_moving(), "and nothing moves after it")
	var d := JarHold.new()
	d.drag_turn(100.0)
	d.turn_to(0.0, 0.5)
	d.step(DT)
	d.drag_turn(10.0)
	check(not d.is_moving(), "a drag ends a spot turn")


func test_hold_01_a_request_mid_move_turns_around_without_a_jump() -> void:
	var h := JarHold.new()
	h.request(true, false)
	_run(h, JarHold.LIFT_S * 0.5)
	var k_mid: float = h.k
	check(h.request(false, false), "a put back mid-lift")
	check_eq(h.state, JarHold.SETTING_DOWN, "sets down from where it is")
	check_close(h.k, k_mid, 0.0, 1e-9, "no jump")
	check_close(h.seconds_left(), JarHold.SET_DOWN_S * 0.5, 0.0, 1e-6, "with half the set-down left")
	h.step(DT)
	check(h.k < k_mid, "and goes down")
	check(h.request(true, false), "a lift mid-set-down")
	check_eq(h.state, JarHold.LIFTING, "lifts from where it is")
	var k_now: float = h.k
	h.step(DT)
	check(h.k > k_now, "and goes up")


func test_hold_01_snap_down_and_reduce_motion_jumps() -> void:
	var h := JarHold.new()
	h.request(true, false)
	_run(h, 0.2)
	h.turn_vel_deg_s = 50.0
	check(h.snap_down(), "snap_down reports a change")
	check_eq(h.state, JarHold.ON_COUNTER, "on the counter at once")
	check_eq(h.k, 0.0, "k 0")
	check(not h.is_moving(), "nothing moving")
	check(not h.snap_down(), "a second snap changes nothing")
	check(h.request(true, true), "reduce motion: a lift")
	check_eq(h.state, JarHold.HELD, "held at once")
	check_eq(h.k, 1.0, "k 1 at once")
	var t0: float = h.turn_deg
	h.drag_turn(100.0)
	check(h.request(false, true), "reduce motion: a put back")
	check_eq(h.state, JarHold.ON_COUNTER, "on the counter at once")
	check_close(h.turn_deg, t0 + 50.0, 0.0, 1e-6, "keeping its turn (§18.7)")
