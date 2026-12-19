extends TestCase
## LID-01 (architecture §15.7, ux §23.6, D-093, D-099, D-101): JarLid on its own, stepped with fixed deltas.
## Holders, the trip and its states, the assist from each state, the twist, the carry and the self-screw,
## the refusals (locked, other holders, blocked), the events sound plays from, snap_on, reduce motion and
## the pose. World's own refusals (held, sheets) are in test_world_hold.gd.
## QA-P6-25: a carry let go at or past the mouth still screws itself on. QA-P6-26: hand twists made of whole
## pt or whole pixel drags always reach their ends and make free and snug.

const DT: float = 1.0 / 60.0


func _run(l: JarLid, seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		l.step(DT)


## Steps until `done` holds or `cap` seconds pass. Returns the seconds taken (-1 on the cap).
func _until(l: JarLid, done: Callable, cap: float) -> float:
	var t: float = 0.0
	while t < cap:
		if done.call():
			return t
		l.step(DT)
		t += DT
	return -1.0


func _ticks(l: JarLid) -> Array[StringName]:
	var out: Array[StringName] = []
	for e: StringName in l.events:
		if String(e).begins_with("tick_"):
			out.append(e)
	return out


func _others(l: JarLid) -> Array[StringName]:
	var out: Array[StringName] = []
	for e: StringName in l.events:
		if not String(e).begins_with("tick_"):
			out.append(e)
	return out


func test_lid_01_holders_take_it_off_and_the_last_to_let_go_puts_it_on() -> void:
	var l := JarLid.new()
	check(l.is_on() and l.t == 0.0, "on at the start")
	check(l.hold(&"view"), "a holder asks")
	check_eq(l.state, JarLid.OPENING, "opening")
	check_eq(l.cause, JarLid.CAUSE_AUTO, "a holder's trip is auto")
	var took: float = _until(l, func() -> bool: return l.is_off(), 2.0)
	check_close(took, JarLid.UNSCREW_S + JarLid.CARRY_S, 0.0, 2.0 * DT, "off after the 0.7 s automatic trip (D-101)")
	check_eq(_ticks(l), [&"tick_1", &"tick_2", &"tick_3", &"tick_4", &"tick_5", &"tick_6", &"tick_7"] as Array[StringName],
		"a tick each 45 degrees, in order")
	check_eq(_others(l), [&"free", &"rest"] as Array[StringName], "free at one turn, rest on its spot")
	l.clear_events()
	check(l.hold(&"spoon"), "a second holder finds it off")
	l.let_go(&"view")
	_run(l, 1.0)
	check(l.is_off(), "still off while the spoon holds it")
	l.let_go(&"spoon")
	check_eq(l.state, JarLid.CLOSING, "the last one lets go: closing")
	took = _until(l, func() -> bool: return l.is_on(), 2.0)
	check_close(took, JarLid.UNSCREW_S + JarLid.CARRY_S, 0.0, 2.0 * DT, "on after the same trip")
	check_eq(_ticks(l), [&"tick_7", &"tick_6", &"tick_5", &"tick_4", &"tick_3", &"tick_2", &"tick_1"] as Array[StringName],
		"the ticks in the direction of travel")
	check_eq(_others(l), [&"set", &"snug"] as Array[StringName], "set on the mouth, snug at one turn")
	check(l.holders.is_empty(), "no holder left")
	l.let_go(&"view")
	check(l.is_on() and not l.is_busy(), "a let go from no holder does nothing")


func test_lid_01_the_assist_from_each_state() -> void:
	var l := JarLid.new()
	check(l.tap_direction_open(), "from on, a tap opens")
	check(l.assist(true), "the assist opens")
	check_eq(l.cause, JarLid.CAUSE_ASSIST, "cause assist")
	check(l.holders.has(JarLid.PLAYER), "the player holds it now")
	var took: float = _until(l, func() -> bool: return l.is_off(), 2.0)
	check_close(took, JarLid.ASSIST_S, 0.0, 2.0 * DT, "the whole trip in 0.8 s (D-101)")
	check(not l.tap_direction_open(), "from off, a tap closes")
	check(l.assist(false), "the assist closes")
	took = _until(l, func() -> bool: return l.is_on(), 2.0)
	check_close(took, JarLid.ASSIST_S, 0.0, 2.0 * DT, "back on in 0.8 s")
	check(l.holders.is_empty(), "the player let go")
	# A partial trip finishes the way it was going.
	l.assist(true)
	_run(l, 0.2)
	check_eq(l.state, JarLid.OPENING, "part way")
	check(l.tap_direction_open(), "a tap while opening keeps opening")
	l.assist(false)
	_run(l, 0.1)
	check_eq(l.state, JarLid.CLOSING, "the pill turns it around")
	check(not l.tap_direction_open(), "a tap while closing keeps closing")
	_until(l, func() -> bool: return l.is_on(), 2.0)
	# Closing is refused while another holder needs the mouth open.
	l.hold(&"smell")
	_until(l, func() -> bool: return l.is_off(), 2.0)
	check(not l.assist(false), "no closing while smell holds it")
	check(l.is_off(), "still off")


func test_lid_01_the_twist_scrubs_and_comes_free_at_one_turn() -> void:
	var l := JarLid.new()
	var full_pt: float = 360.0 * l.unscrew_turns / JarLid.TWIST_DEG_PER_PT
	check_close(full_pt, 240.0, 0.0, 1e-6, "one turn is 240 pt of drag (ux §23.6)")
	check(l.twist(full_pt * 0.5), "a rightward drag unscrews")
	check_close(l.t, 0.5, 0.0, 1e-6, "half a turn")
	check_eq(l.cause, JarLid.CAUSE_PLAYER, "cause player")
	check_eq(_ticks(l).size(), 4, "a tick at 45, 90, 135 and 180 degrees")
	l.release_twist()
	_run(l, 1.0)
	check_close(l.t, 0.5, 0.0, 1e-6, "released before a full turn, it stays at that angle")
	check(l.holders.has(JarLid.PLAYER), "the player holds it")
	l.clear_events()
	l.twist(-full_pt)
	check_eq(l.t, 0.0, "a leftward drag screws it back, never past snug")
	check_eq(_others(l), [&"snug"] as Array[StringName], "snug at one turn")
	check(l.holders.is_empty(), "screwed on: the player let go")
	l.clear_events()
	l.twist(5.0)
	l.twist(-5.0)
	check(not _others(l).has(&"snug"), "a nudge at the closed lid never snugs")
	l.clear_events()
	l.twist(full_pt)
	check_close(l.t, 1.0, 0.0, 1e-6, "one full turn")
	check(_others(l).has(&"free"), "comes free")
	l.release_twist()
	var took: float = _until(l, func() -> bool: return l.is_off(), 2.0)
	check_close(took, JarLid.ARC_S, 0.0, 2.0 * DT, "and arcs to its spot in 0.6 s")
	check(_others(l).has(&"rest"), "rest as it lands")


func test_lid_01_the_carry_seats_and_screws_itself_on() -> void:
	var l := JarLid.new()
	l.assist(true)
	_until(l, func() -> bool: return l.is_off(), 2.0)
	l.clear_events()
	check(l.carry(0.6), "a drag from its spot carries it")
	check_close(l.t, 1.4, 0.0, 1e-6, "60% of the way to the mouth")
	l.release_carry(false)
	var took: float = _until(l, func() -> bool: return l.at_rest(), 2.0)
	check_between(took, 0.0, JarLid.CARRY_BACK_S + 2.0 * DT, "dropped away from the rim: back to its spot in 300 ms")
	check(_others(l).has(&"rest"), "rest")
	l.clear_events()
	l.carry(0.8)
	l.release_carry(true)
	took = _until(l, func() -> bool: return is_equal_approx(l.t, 1.0) and not l.is_animating(), 2.0)
	check_between(took, 0.0, JarLid.CARRY_BACK_S + 2.0 * DT, "dropped at the rim: it seats in 300 ms")
	check(_others(l).has(&"set"), "set on the mouth")
	check(not l.holders.has(JarLid.PLAYER), "seating lets go")
	_run(l, JarLid.AUTO_SCREW_WAIT_S - 0.1)
	check_close(l.t, 1.0, 0.0, 1e-6, "it waits for a twist")
	took = _until(l, func() -> bool: return l.is_on(), 2.0)
	check_close(took + JarLid.AUTO_SCREW_WAIT_S - 0.1, JarLid.AUTO_SCREW_WAIT_S + JarLid.AUTO_SCREW_S, 0.0, 3.0 * DT,
		"no twist within 1.0 s: it screws itself on in 0.5 s (D-101)")
	check(_others(l).has(&"snug"), "snug")
	# A twist during the wait takes over (released over the mouth, so the wait was armed: QA-P6-25).
	l.assist(true)
	_until(l, func() -> bool: return l.is_off(), 2.0)
	l.carry(1.0)
	l.release_carry(true)
	check(l.is_busy(), "the screw-on wait is armed")
	_run(l, 0.5)
	l.twist(-60.0)
	var left: float = l.t
	_run(l, 2.0)
	check_close(l.t, left, 0.0, 1e-6, "a twist cancels the self-screw; it stays where the finger left it")


## 6D (architecture §17.5, D-120): while anything is loose, a lid carried back to the mouth hovers HOVER_M above it,
## makes `hover` once, takes no gesture and makes no `set` yet. When the hover ends it drops, seats with `set`,
## and screws itself on after the wait. A hover that runs HOVER_WAIT_S seats anyway.
func test_6d_the_lid_hovers_over_the_mouth_while_anything_is_loose() -> void:
	var l := JarLid.new()
	l.assist(true)
	_until(l, func() -> bool: return l.is_off(), 2.0)
	l.hover = true
	_run(l, 0.2)
	check_eq(l.hover_k, 0.0, "nothing rises at rest on its spot")
	l.clear_events()
	l.carry(0.5)
	_run(l, JarLid.HOVER_EASE_S + DT)
	check_close(l.hover_k, 1.0, 0.0, 1e-6, "a carry back toward the jar rises to the hover")
	l.carry(1.0)
	l.release_carry(true)
	_run(l, DT)
	check(l.hovering(), "held over the mouth")
	check(not l.can_gesture(), "no gesture while it hovers (OD-64)")
	check_eq(_others(l).count(&"hover"), 1, "hover once: %s" % [l.events])
	check(not _others(l).has(&"set"), "no set yet")
	_run(l, 1.0)
	check(l.hovering() and l.t == 1.0, "still waiting at 1 s")
	l.hover = false
	var took: float = _until(l, func() -> bool: return _others(l).has(&"set"), 1.0)
	check_between(took, 0.0, JarLid.HOVER_EASE_S + 2.0 * DT, "it drops and seats in %.2f s" % JarLid.HOVER_EASE_S)
	check(not l.hovering(), "no longer hovering")
	took = _until(l, func() -> bool: return l.is_on(), 3.0)
	check_close(took, JarLid.AUTO_SCREW_WAIT_S + JarLid.AUTO_SCREW_S, 0.0, 3.0 * DT, "then screws itself on")
	check(_others(l).has(&"snug"), "snug")
	# A hover that never clears seats after HOVER_WAIT_S.
	l.assist(true)
	_until(l, func() -> bool: return l.is_off(), 2.0)
	l.hover = true
	l.clear_events()
	l.carry(1.0)
	l.release_carry(true)
	took = _until(l, func() -> bool: return _others(l).has(&"set"), 4.0)
	check_close(took, JarLid.HOVER_WAIT_S + JarLid.HOVER_EASE_S, 0.0, 3.0 * DT, "the wait runs out and it seats")
	# A twist off is never a hover, and the assist screws on through it.
	_until(l, func() -> bool: return l.is_on(), 3.0)
	l.twist(10000.0)
	l.release_twist()
	_run(l, 0.1)
	check_eq(l.hover_k, 0.0, "a lid going off doesn't rise")
	_until(l, func() -> bool: return l.is_off(), 2.0)
	l.carry(1.0)
	l.release_carry(true)
	_run(l, 0.3)
	check(l.hovering(), "hovering again on a new trip")
	check(l.assist(false), "the assist puts it on")
	check(_until(l, func() -> bool: return l.is_on(), 3.0) >= 0.0, "on, straight through the hover")
	check_eq(l.hover_k, 0.0, "and the hover is down")


func test_qa_p6_25_a_carry_let_go_at_or_past_the_mouth_screws_itself_on() -> void:
	for rm: bool in [false, true]:
		for progress: float in [1.0, 1.2, 0.999999, 0.97]:
			var l := JarLid.new()
			l.reduce_motion = rm
			l.assist(true)
			_until(l, func() -> bool: return l.is_off(), 2.0)
			l.clear_events()
			var tag: String = "progress %s%s" % [progress, ", reduce motion" if rm else ""]
			check(l.carry(progress), "%s: carried" % tag)
			l.release_carry(true)
			check(not l.holders.has(JarLid.PLAYER), "%s: seating lets go" % tag)
			check(l.is_busy(), "%s: it lands and the screw-on wait is armed" % tag)
			var took: float = _until(l, func() -> bool: return l.is_on(), 4.0)
			check(took > 0.0, "%s: it screws itself on (took %.2f s; t %.6f, state %s)" % [tag, took, l.t, l.state])
			check_eq(l.cause, JarLid.CAUSE_PLAYER, "%s: the player's screw-on (D-106)" % tag)
			check_eq(l.t, 0.0, "%s: exactly snug" % tag)
			check(_others(l).has(&"set") and _others(l).has(&"snug"), "%s: set and snug (%s)" % [tag, _others(l)])


## Twists one way with whole-number drags (pt, or pixels at 3x: k/3 pt) until the finger is `past` pt beyond
## the end, as one drag event per frame would.
func _drag_to_end(l: JarLid, rng: RandomNumberGenerator, sign: float, px: bool, past: float) -> void:
	var need: float = 360.0 * l.unscrew_turns / JarLid.TWIST_DEG_PER_PT + past
	var went: float = 0.0
	while went < need:
		var d: float = float(rng.randi_range(1, 36)) / 3.0 if px else float(rng.randi_range(1, 12))
		l.twist(sign * d)
		went += d


func test_qa_p6_26_hand_twists_of_whole_pt_and_whole_pixels_always_reach_their_ends() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6026
	var runs: int = 2000
	for px: bool in [false, true]:
		var stuck_off: int = 0
		var stuck_on: int = 0
		var bad_events: int = 0
		for i: int in runs:
			var l := JarLid.new()
			_drag_to_end(l, rng, 1.0, px, float(rng.randi_range(0, 80)))
			if l.t != 1.0:
				stuck_off += 1
			if _others(l).count(&"free") != 1:
				bad_events += 1
			l.clear_events()
			_drag_to_end(l, rng, -1.0, px, float(rng.randi_range(0, 80)))
			if l.t != 0.0 or not l.is_on():
				stuck_on += 1
			if _others(l) != ([&"snug"] as Array[StringName]):
				bad_events += 1
		var unit: String = "whole pixels at 3x" if px else "whole pt"
		check_eq(stuck_off, 0, "%s: %d unscrews all reach one full turn" % [unit, runs])
		check_eq(stuck_on, 0, "%s: %d screw-ons all end on and snug" % [unit, runs])
		check_eq(bad_events, 0, "%s: one free up and one snug down every time" % unit)


func test_lid_01_refusals() -> void:
	var l := JarLid.new()
	l.locked = true
	check(not l.hold(&"view"), "locked: a holder's trip is refused")
	check(l.is_on() and not l.is_animating(), "it doesn't move")
	l.let_go(&"view")
	check(not l.assist(true), "locked: the assist is refused")
	check(l.is_rattling(), "it rattles instead")
	check_eq(_others(l), [&"rattle"] as Array[StringName], "one rattle event")
	var peak: float = 0.0
	var knocks: int = 0
	var t: float = 0.0
	while l.is_rattling() and t < 1.0:
		l.step(DT)
		t += DT
		peak = maxf(peak, l.rattle_deg())
	for e: StringName in l.events:
		if e == &"knock":
			knocks += 1
	check_close(peak, JarLid.RATTLE_DEG, 0.0, 0.05, "3 degrees and back")
	check_between(t, JarLid.RATTLE_S, JarLid.RATTLE_S + 2.0 * DT, "over 200 ms")
	check_eq(knocks, 2, "two knocks for the two light haptics")
	check(not l.twist(100.0), "locked: no twist")
	check_eq(l.t, 0.0, "still on")
	l.locked = false
	l.blocked = true
	check(not l.twist(100.0), "blocked (held, a sheet, a time-lapse): no twist")
	check(not l.can_gesture(), "no gesture at all")
	l.blocked = false
	l.hold(&"view")
	check(not l.twist(10.0), "no twist while another holder's trip runs")
	_until(l, func() -> bool: return l.is_off(), 2.0)
	check(not l.carry(0.5), "no carry while another holder holds it")


func test_lid_01_mold_force_close_snap_on_and_reduce_motion() -> void:
	var l := JarLid.new()
	l.assist(true)
	l.hold(&"smell")
	_until(l, func() -> bool: return l.is_off(), 2.0)
	check(l.force_close(), "mold or a place move closes it")
	check(l.holders.is_empty(), "every holder cleared")
	check_eq(l.cause, JarLid.CAUSE_AUTO, "cause auto")
	_until(l, func() -> bool: return l.is_on(), 2.0)
	check(l.is_on(), "on")
	l.assist(true)
	_run(l, 0.3)
	l.clear_events()
	check(l.snap_on(), "the background snaps it on")
	check(l.is_on() and l.t == 0.0 and l.holders.is_empty() and not l.is_busy(), "on at once, nothing left")
	check_eq(l.cause, JarLid.CAUSE_SNAP, "cause snap")
	check(l.events.is_empty(), "no events: a snap is silent")
	l.reduce_motion = true
	l.hold(&"view")
	check(l.is_off(), "reduce motion: off at once")
	check(l.cut_pending, "with a crossfade cut")
	check_eq(l.events, [&"free"] as Array[StringName], "one event for where it ends, no ticks")
	l.clear_events()
	l.cut_pending = false
	l.let_go(&"view")
	check(l.is_on(), "on at once")
	check_eq(l.events, [&"snug"] as Array[StringName], "snug")
	l.clear_events()
	l.twist(60.0)
	check_eq(_ticks(l).size(), 2, "the twist still follows the finger, with its ticks")


func test_lid_01_extras_and_the_pose() -> void:
	var l := JarLid.new()
	l.set_extras({"unscrew_turns": 1.25, "thread_pitch_m": 0.005, "lift_clear_m": 0.01})
	check(l.twist(240.0), "a twist")
	check_close(l.t, 0.8, 0.0, 1e-6, "with 1.25 turns, 240 pt is 80% of the unscrew")
	var seated := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0))
	var rest := Transform3D(Basis.IDENTITY, Vector3(0.095, 0.0, -0.085))
	check(l.world_pose(0.0, seated, rest).is_equal_approx(seated), "t 0: seated")
	var one: Transform3D = l.world_pose(1.0, seated, rest)
	# Transform3D is single precision: 1e-7 m is a ten-thousandth of a millimeter.
	check_close(one.origin.y - seated.origin.y, 1.25 * 0.005, 0.0, 1e-7, "t 1: up one pitch per turn")
	check_close(Vector2(one.origin.x, one.origin.z).length(), 0.0, 0.0, 1e-7, "still on the axis")
	var clear: Transform3D = l.world_pose(1.0 + JarLid.LIFT_U, seated, rest)
	check_close(clear.origin.y - one.origin.y, 0.01, 0.0, 1e-7, "lifted lift_clear_m straight up")
	check(l.world_pose(2.0, seated, rest).origin.is_equal_approx(rest.origin), "t 2: on its spot")
	var b: Basis = l.world_pose(2.0, seated, rest).basis
	check(b.y.is_equal_approx(Vector3.UP), "set down upright")
