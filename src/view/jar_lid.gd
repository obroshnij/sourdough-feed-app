class_name JarLid
extends RefCounted
## The screw lid (architecture §15.7, ux §23.6, art §24.1, D-093, D-096, D-099). Pure and headless: no
## Nodes, time arrives as dt. World owns the one instance, shows world_pose() on the lid node, emits
## Bus.lid_changed on each state change, and turns the events below into sounds and haptics.
## - The trip, t from 0 to 2. 0: on and screwed. 0 to 1: unscrewing unscrew_turns counterclockwise seen from
##   above, rising one thread pitch per turn. 1 to 2: lifted lift_clear_m more so the skirt clears the neck,
##   carried to the counter's Spot_Lid, and set down upright. The lid comes off on the counter only.
## - Holders: player (until the player closes it), view (a camera preset that looks in from above, D-079),
##   spoon, smell, feed_moment. The lid comes off when any holder asks and goes back on when the last one
##   lets go. Never saved: on at every launch and every return from the background.
## - Events, drained by World each frame (with the cause of the motion that made them): tick_1 to tick_7
##   (t crosses k/8, either way), free (t reaches 1 going up), snug (t reaches 0 going down, after t got to
##   1/8 or more since the last snug), set (t reaches 1 from above after 1.1 or more: it seats on the mouth),
##   rest (t reaches 2 after 1.9 or less: it lands on its spot), rattle (a refused open), knock (the
##   rattle's two light taps). A reduce-motion cut makes one event for where it ends (sound-designer).
## - 6D's hover (architecture §17.5, D-120): while World sets `hover` (the feed's draft has something loose), a lid
##   the player carries to the mouth holds HOVER_M above it, ignores touches, makes `hover` once and waits. It
##   seats (`set`, then the screw wait) when `hover` clears, or after HOVER_WAIT_S on its own.
## The times are placeholders until tuned on the iPhone 13 Pro (D-096). ux's one-tap assist (0.8 s) and the
## architecture's automatic trip (0.7 s) are different trips and keep their own constants (D-101 QA-P6-17).

const ON: StringName = &"on"
const OPENING: StringName = &"opening"
const OFF: StringName = &"off"
const CLOSING: StringName = &"closing"

const CAUSE_PLAYER: StringName = &"player"
const CAUSE_ASSIST: StringName = &"assist"
const CAUSE_AUTO: StringName = &"auto"
const CAUSE_SNAP: StringName = &"snap"

const PLAYER: StringName = &"player"
const HOLDERS: Array[StringName] = [&"player", &"view", &"spoon", &"smell", &"feed_moment"]

## Architecture §15.7: a holder's automatic trip, 0.35 s to unscrew plus 0.35 s to carry.
const UNSCREW_S: float = 0.35
const CARRY_S: float = 0.35
## ux §23.6: the one-tap assist, the whole trip either way, half to (un)screw and half to carry.
const ASSIST_S: float = 0.8
## ux §23.6: released at one full turn, it arcs to its resting spot.
const ARC_S: float = 0.6
## ux §23.6: a carry dropped away from the rim goes back to its spot. A seat uses the same time.
const CARRY_BACK_S: float = 0.3
## ux §23.6: if no twist comes within 1.0 s of seating, it screws itself on over 0.5 s.
const AUTO_SCREW_WAIT_S: float = 1.0
const AUTO_SCREW_S: float = 0.5
## ux §23.6: 1.5 degrees of turn per pt of horizontal drag, a tick every 45 degrees.
const TWIST_DEG_PER_PT: float = 1.5
const TICKS_PER_TURN: int = 8
## ux §23.6: a carry dropped within 30 pt of the seated lid seats on the mouth.
const SEAT_PT: float = 30.0
## ux §23.6: a moldy or empty jar's lid rattles 3 degrees and back over 200 ms, with two light haptics. The
## sound's two knocks are 0.10 and 0.20 s into the file (sound-designer).
const RATTLE_S: float = 0.2
const RATTLE_DEG: float = 3.0
const KNOCKS_S: Array[float] = [0.10, 0.20]
## The carry's shape (1 to 2): the first LIFT_U of it lifts lift_clear_m straight up; then the lid moves out
## over CARRY_XZ_U of the rest while rising ARC_H_M, and comes down over the last part.
const LIFT_U: float = 0.25
const CARRY_XZ_U: float = 0.7
const CARRY_DOWN_FROM_U: float = 0.45
const ARC_H_M: float = 0.012
## Below t = 1 + SHADOW_U the seated lid's counter shadow fades out; lid_rest_k fades in over the last
## REST_FADE_M of the set-down (art §24.1).
const SHADOW_U: float = 0.4
const REST_FADE_M: float = 0.004
## Within this of 0, 1 or 2, t is at that end (QA-P6-26). Float drift from many small drags must never strand
## the lid a hair short of an end with its snug, free, set or rest event unplayed. 1e-5 of a turn is 0.004 degrees.
const END_EPS: float = 1e-5
## 6D's hover over the mouth while anything is loose (architecture §17.5): its height, the longest it waits for
## the close stir before it seats anyway, and how long it takes to rise to it or drop from it.
const HOVER_M: float = 0.020
const HOVER_WAIT_S: float = 2.0
const HOVER_EASE_S: float = 0.12

## From the lid's GLB extras (art §24.1). The defaults match art's build.
var unscrew_turns: float = 1.0
var thread_pitch_m: float = 0.0042
var seat_gap_m: float = 0.00105
var lift_clear_m: float = 0.00875

var t: float = 0.0
var state: StringName = ON
## The cause of the last state change.
var cause: StringName = CAUSE_AUTO
var holders: Dictionary[StringName, bool] = {}
## Moldy or empty: it can't be opened (D-093). A tap or twist rattles it.
var locked: bool = false
## Something owns the screen (held, a sheet, a time-lapse, jar_hold_allowed false): no lid gestures.
var blocked: bool = false
var reduce_motion: bool = false
## Set when a reduce-motion cut jumped the lid. World plays its crossfade and clears it.
var cut_pending: bool = false

var events: Array[StringName] = []
var event_causes: Array[StringName] = []

## The animation: where to (-1 none), its rates in trip units per second for the unscrew half and the
## carry half, and its cause.
var _goal: float = -1.0
var _rate_screw: float = 1.0
var _rate_carry: float = 1.0
var _cause: StringName = CAUSE_AUTO
## The last direction moved: +1 toward off, -1 toward on.
var _dir: int = 1
## Seconds left before a seated lid screws itself on (-1 none).
var _screw_wait: float = -1.0
## Seconds into a rattle (-1 none).
var _rattle_t: float = -1.0
var _knocks_done: int = 0
## Event memory: highest t since the last snug, lowest since the last rest, highest since t was last at or
## below 1.
var _hi_since_snug: float = 0.0
var _lo_since_rest: float = 0.0
var _hi_above_seat: float = 0.0
## Set by World each frame of the feed: something is loose, so a carried lid hovers instead of seating.
var hover: bool = false
## The hover's height now, 0..1 of HOVER_M.
var hover_k: float = 0.0
## Seconds the lid has hovered at the mouth, -1 when it isn't.
var _hover_held: float = -1.0
## The hover ran out (HOVER_WAIT_S) on this trip: it won't hover again until the lid is back at its spot.
var _hover_spent: bool = false
## The lid reached the mouth while hovering: `set` and the screw wait come when it drops onto it.
var _set_owed: bool = false
## The hover is up on this carry back to the jar.
var _hover_up: bool = false


## Reads unscrew_turns, thread_pitch_m, seat_gap_m and lift_clear_m from the lid node's GLB extras.
func set_extras(extras: Dictionary) -> void:
	unscrew_turns = maxf(float(extras.get("unscrew_turns", unscrew_turns)), 0.01)
	thread_pitch_m = float(extras.get("thread_pitch_m", thread_pitch_m))
	seat_gap_m = float(extras.get("seat_gap_m", seat_gap_m))
	lift_clear_m = float(extras.get("lift_clear_m", lift_clear_m))


func is_on() -> bool:
	return state == ON


func is_off() -> bool:
	return state == OFF


## On the jar's threads (the unscrew rise included), where a twist works.
func on_jar() -> bool:
	return t <= 1.0 + 1e-6


## Resting on its spot.
func at_rest() -> bool:
	return t >= 2.0 - 1e-6 and _goal < 0.0


func is_animating() -> bool:
	return _goal >= 0.0


## True while anything about the lid moves or waits to: an animation, the seated lid's screw wait, a rattle.
func is_busy() -> bool:
	return _goal >= 0.0 or _screw_wait >= 0.0 or _rattle_t >= 0.0


func is_rattling() -> bool:
	return _rattle_t >= 0.0


func has_other_holder() -> bool:
	for h: StringName in holders:
		if h != PLAYER:
			return true
	return false


## A lid gesture (a twist, a carry, a tap's assist) can start now. Never while it hovers (D-120, OD-64).
func can_gesture() -> bool:
	return not blocked and not has_other_holder() and _goal < 0.0 and not hovering()


## Held over the mouth, or dropping onto it from the hover.
func hovering() -> bool:
	return _hover_held >= 0.0 or _set_owed


## The hover applies now: World asks for it and it hasn't run out on this trip.
func _hover_on() -> bool:
	return hover and not _hover_spent


func clear_events() -> void:
	events.clear()
	event_causes.clear()


# ------------------------------------------------------------------ holders and the assist

## A holder wants the mouth open. Nothing opens while locked. Returns true when the lid is or will be off.
func hold(holder: StringName) -> bool:
	holders[holder] = true
	if locked:
		return false
	if state == OFF or (_goal == 2.0):
		return true
	_screw_wait = -1.0
	_animate(2.0, 1.0 / UNSCREW_S, 1.0 / CARRY_S, CAUSE_AUTO)
	return true


## A holder is done. The last one to let go puts the lid back on (the player holds it until they close it).
func let_go(holder: StringName) -> void:
	if not holders.has(holder):
		return
	holders.erase(holder)
	if not holders.is_empty() or t <= 0.0:
		return
	_screw_wait = -1.0
	_animate(0.0, 1.0 / UNSCREW_S, 1.0 / CARRY_S, CAUSE_AUTO)


## Off the jar with every holder cleared, for mold and a place move (cause auto). Returns true if it moves.
func force_close() -> bool:
	holders.clear()
	_screw_wait = -1.0
	if t <= 0.0 and _goal < 0.0:
		return false
	_animate(0.0, 1.0 / UNSCREW_S, 1.0 / CARRY_S, CAUSE_AUTO)
	return true


## The assist (ux §23.6): a tap on the lid, the "Put lid on" pill or a 6C "do it for me". Opening adds the
## player as a holder, closing removes them. Refused: opening while locked (it rattles instead), closing
## while another holder needs the mouth open. Returns true when it acts.
func assist(open: bool) -> bool:
	if open:
		if locked:
			rattle()
			return false
		holders[PLAYER] = true
		if state == OFF:
			return true
		_screw_wait = -1.0
		_animate(2.0, 2.0 / ASSIST_S, 2.0 / ASSIST_S, CAUSE_ASSIST)
		return true
	if has_other_holder():
		return false
	holders.erase(PLAYER)
	if state == ON:
		return true
	_screw_wait = -1.0
	_animate(0.0, 2.0 / ASSIST_S, 2.0 / ASSIST_S, CAUSE_ASSIST)
	return true


## A single tap's assist: from on it opens, from off it closes, and a partial trip finishes the way it
## was going.
func tap_direction_open() -> bool:
	match state:
		ON:
			return true
		OFF:
			return false
		OPENING:
			return true
	return false


# ------------------------------------------------------------------ the player's hands

## A horizontal drag on the lid on the jar, in pt: rightward unscrews (the front edge moving right, like a
## real screw lid). It scrubs 0 to 1 and stays where it is let go. Returns false when refused.
func twist(dx_pt: float) -> bool:
	if not on_jar() or not can_gesture():
		return false
	if locked:
		return false
	_screw_wait = -1.0
	var to: float = _snap_end(clampf(t + dx_pt * TWIST_DEG_PER_PT / (360.0 * unscrew_turns), 0.0, 1.0))
	if to == t:
		return true
	_dir = 1 if to > t else -1
	_move(to, CAUSE_PLAYER)
	if t > 0.0:
		holders[PLAYER] = true
	else:
		holders.erase(PLAYER)
	_update_state(CAUSE_PLAYER)
	return true


## The twisting finger lifts. At one full turn the lid comes free and arcs to its spot.
func release_twist() -> void:
	if t >= 1.0 - 1e-6 and _goal < 0.0 and not locked:
		holders[PLAYER] = true
		_animate(2.0, 1.0 / ARC_S, 1.0 / ARC_S, CAUSE_PLAYER)


## A drag from the resting lid back toward the jar: progress 0 at its spot to 1 over the mouth (t 2 to 1).
func carry(progress: float) -> bool:
	if t < 1.0 - 1e-6 or not can_gesture():
		return false
	_screw_wait = -1.0
	var to: float = _snap_end(2.0 - clampf(progress, 0.0, 1.0))
	if to == t:
		return true
	_dir = -1 if to < t else 1
	# The player's own trip (6D's hover rises on it while anything is loose). One from the spot is a new trip.
	_cause = CAUSE_PLAYER
	if t >= 2.0 - END_EPS:
		_hover_spent = false
	_move(to, CAUSE_PLAYER)
	_update_state(CAUSE_PLAYER)
	return true


## The carrying finger lifts. seat true: it seats on the mouth at t 1 and screws itself on after
## AUTO_SCREW_WAIT_S unless a twist comes first. Otherwise it goes back to its spot.
func release_carry(seat: bool) -> void:
	if t < 1.0 - 1e-6 or _goal >= 0.0:
		return
	if seat:
		holders.erase(PLAYER)
		if t <= 1.0 + END_EPS:
			# Let go at or past the mouth: World clamps that to t 1, so the lid has already landed and there is
			# no seat animation to arm the screw-on (QA-P6-25). The carry's own move made `set`.
			_move(1.0, CAUSE_PLAYER)
			_dir = -1
			_cause = CAUSE_PLAYER
			if not _set_owed:
				_screw_wait = AUTO_SCREW_WAIT_S
			_update_state(CAUSE_PLAYER)
			return
		_animate(1.0, 1.0, maxf(t - 1.0, 0.001) / CARRY_BACK_S, CAUSE_PLAYER)
	else:
		_animate(2.0, 1.0, maxf(2.0 - t, 0.001) / CARRY_BACK_S, CAUSE_PLAYER)


## A refused open (moldy or empty jar): the lid rattles 3 degrees and back, once per tap or twist.
func rattle() -> void:
	if _rattle_t >= 0.0:
		return
	_rattle_t = 0.0
	_knocks_done = 0
	_event(&"rattle", CAUSE_PLAYER)


## The rattle's turn right now, degrees (0 when none, and under reduce motion).
func rattle_deg() -> float:
	if _rattle_t < 0.0 or reduce_motion:
		return 0.0
	return RATTLE_DEG * sin(PI * clampf(_rattle_t / RATTLE_S, 0.0, 1.0))


## On at once with every holder cleared (the app going to the background). No sound.
func snap_on() -> bool:
	var changed: bool = state != ON
	holders.clear()
	_goal = -1.0
	_screw_wait = -1.0
	_rattle_t = -1.0
	t = 0.0
	_hi_since_snug = 0.0
	_lo_since_rest = 0.0
	_hi_above_seat = 0.0
	_dir = -1
	hover_k = 0.0
	_hover_held = -1.0
	_hover_spent = false
	_set_owed = false
	_hover_up = false
	_update_state(CAUSE_SNAP)
	return changed


# ------------------------------------------------------------------ time

func step(dt: float) -> void:
	_step_hover(dt)
	if _rattle_t >= 0.0:
		_rattle_t += dt
		while _knocks_done < KNOCKS_S.size() and _rattle_t >= KNOCKS_S[_knocks_done]:
			_knocks_done += 1
			_event(&"knock", CAUSE_PLAYER)
		if _rattle_t >= maxf(RATTLE_S, KNOCKS_S[KNOCKS_S.size() - 1]):
			_rattle_t = -1.0
	if _screw_wait >= 0.0:
		_screw_wait -= dt
		if _screw_wait < 0.0:
			_screw_wait = -1.0
			_animate(0.0, 1.0 / AUTO_SCREW_S, 1.0, CAUSE_PLAYER)
	if _goal < 0.0:
		return
	var left: float = dt
	var to: float = t
	# Two phases at their own rates: the unscrew (0..1) and the carry (1..2).
	while left > 1e-9 and not is_equal_approx(to, _goal):
		var in_carry: bool = to > 1.0 + 1e-9 or (is_equal_approx(to, 1.0) and _goal > 1.0)
		var rate: float = _rate_carry if in_carry else _rate_screw
		var edge: float = _goal
		if _goal > to and not in_carry:
			edge = minf(_goal, 1.0)
		elif _goal < to and in_carry:
			edge = maxf(_goal, 1.0)
		var need: float = absf(edge - to) / maxf(rate, 1e-6)
		if need <= left:
			to = edge
			left -= need
		else:
			to = move_toward(to, edge, rate * left)
			left = 0.0
	# Snap before _move, so an arrival a hair short of the goal still crosses it and makes its event
	# (free at 1, set at 1, rest at 2, snug at 0).
	if is_equal_approx(to, _goal):
		to = _goal
	_move(to, _cause)
	if t == _goal:
		var landed_seat: bool = is_equal_approx(_goal, 1.0) and _cause == CAUSE_PLAYER and _dir < 0
		_goal = -1.0
		if landed_seat and not _set_owed:
			_screw_wait = AUTO_SCREW_WAIT_S
	_update_state(_cause)


## The hover (architecture §17.5): rises while World asks for it, holds a lid that reached the mouth and makes
## `hover` once, runs out after HOVER_WAIT_S, and drops when it ends. A lid that drops onto the mouth seats:
## `set`, then the screw wait.
func _step_hover(dt: float) -> void:
	if t >= 2.0 - END_EPS and _goal < 0.0:
		_hover_spent = false
	var at_mouth: bool = _set_owed and t <= 1.0 + END_EPS and _goal < 0.0
	if at_mouth and _hover_on():
		if _hover_held < 0.0:
			_hover_held = 0.0
			_event(&"hover", CAUSE_PLAYER)
		_hover_held += dt
		if _hover_held >= HOVER_WAIT_S:
			_hover_spent = true
	else:
		_hover_held = -1.0
	# It rises only on a carry back toward the jar (never on a twist off or the trip out), and stays up until
	# the hover ends, the lid is back on its spot, or it starts screwing on (an assist through the hover).
	if not _hover_on() or t >= 2.0 - END_EPS or t < 1.0 - END_EPS:
		_hover_up = false
	elif _set_owed or (_cause == CAUSE_PLAYER and _dir < 0 and t > 1.0 + END_EPS):
		_hover_up = true
	var want: float = 1.0 if _hover_up else 0.0
	hover_k = move_toward(hover_k, want, dt / HOVER_EASE_S) if not reduce_motion else want
	if _set_owed and not _hover_on() and hover_k <= 0.0 and t <= 1.0 + END_EPS and _goal < 0.0:
		_set_owed = false
		_event(&"set", CAUSE_PLAYER)
		_screw_wait = AUTO_SCREW_WAIT_S


func _animate(goal: float, rate_screw: float, rate_carry: float, why: StringName) -> void:
	if t == goal and _goal < 0.0:
		return
	if goal < 1.0 and _set_owed:
		# Screwed on from the hover (an assist, mold): it seats on the way, without the hover's `set`.
		_set_owed = false
		_hover_held = -1.0
	_dir = 1 if goal > t else -1
	_cause = why
	if reduce_motion:
		_jump(goal, why)
		return
	_goal = goal
	_rate_screw = rate_screw
	_rate_carry = rate_carry
	_update_state(why)


## Reduce motion: straight to `goal` with one event for where it ends, and a crossfade cut.
func _jump(goal: float, why: StringName) -> void:
	var from: float = t
	_goal = -1.0
	t = goal
	cut_pending = true
	if goal >= 2.0:
		_event(&"free" if from < 1.0 else &"rest", why)
		_lo_since_rest = 2.0
	elif goal <= 0.0:
		_event(&"snug", why)
		_hi_since_snug = 0.0
	elif is_equal_approx(goal, 1.0):
		_event(&"set", why)
		if why == CAUSE_PLAYER and from > 1.0:
			_screw_wait = AUTO_SCREW_WAIT_S
	# The event memory as if it had moved there, so a hand carry back from a jumped-to spot still makes `set`
	# at the mouth, and a later twist still makes snug.
	_hi_above_seat = goal if goal > 1.0 else 0.0
	if goal > 0.0:
		_hi_since_snug = maxf(_hi_since_snug, goal)
	if goal < 2.0:
		_lo_since_rest = minf(_lo_since_rest, goal)
	_update_state(why)


## Moves t and records the crossings it makes on the way.
func _move(to: float, why: StringName) -> void:
	var from: float = t
	t = to
	# Exact: a move of a hair onto an end still crosses it and makes its event (QA-P6-26).
	if from == to:
		return
	# Thread ticks at k/8 of the unscrew, either way, listed in the order they are crossed (sound plays the
	# first one of a frame and drops the rest within JarAudio.THREAD_GAP_S).
	var ks: Array[int] = []
	for k: int in range(1, TICKS_PER_TURN):
		var at: float = float(k) / float(TICKS_PER_TURN)
		if (from < at and to >= at) or (from > at and to <= at):
			ks.append(k)
	if to < from:
		ks.reverse()
	for k: int in ks:
		_event(StringName("tick_%d" % k), why)
	if from < 1.0 and to >= 1.0:
		_event(&"free", why)
	if from > 1.0 and to <= 1.0 and _hi_above_seat >= 1.1:
		if _hover_on() and why == CAUSE_PLAYER:
			_set_owed = true
		else:
			_event(&"set", why)
	if from < 2.0 and to >= 2.0 and _lo_since_rest <= 1.9:
		_event(&"rest", why)
		_lo_since_rest = 2.0
	if from > 0.0 and to <= 0.0 and _hi_since_snug >= 1.0 / float(TICKS_PER_TURN):
		_event(&"snug", why)
		_hi_since_snug = 0.0
	_hi_since_snug = maxf(_hi_since_snug, to)
	_lo_since_rest = minf(_lo_since_rest, to)
	if to <= 1.0:
		_hi_above_seat = 0.0
	else:
		_hi_above_seat = maxf(_hi_above_seat, to)


static func _snap_end(x: float) -> float:
	for e: float in [0.0, 1.0, 2.0]:
		if absf(x - e) <= END_EPS:
			return e
	return x


func _event(e: StringName, why: StringName) -> void:
	events.append(e)
	event_causes.append(why)


func _update_state(why: StringName) -> void:
	var s: StringName
	if _goal < 0.0 and t <= 0.0:
		s = ON
	elif _goal < 0.0 and t >= 2.0:
		s = OFF
	else:
		s = OPENING if _dir > 0 else CLOSING
	if s != state:
		state = s
		cause = why


# ------------------------------------------------------------------ the pose

## The lid relative to its seated pose, in the seat's own space, for t up to 1 + LIFT_U: the unscrew turns
## it counterclockwise seen from above (+Y) while it rises one thread pitch per turn, then it lifts
## lift_clear_m straight up.
func seat_offset(at_t: float) -> Transform3D:
	var screw: float = clampf(at_t, 0.0, 1.0)
	var lift: float = _smooth(clampf((at_t - 1.0) / LIFT_U, 0.0, 1.0))
	var rise: float = screw * unscrew_turns * thread_pitch_m + lift * lift_clear_m
	return Transform3D(Basis(Vector3.UP, screw * unscrew_turns * TAU), Vector3(0.0, rise, 0.0))


## The lid in world space at trip position at_t: on the jar (seated_world, the seated lid's world transform
## now, moving with the jar) up to the end of the lift, then carried over to rest_world (its spot on the
## counter, fixed): out and a little up first, then down, set down upright.
func world_pose(at_t: float, seated_world: Transform3D, rest_world: Transform3D) -> Transform3D:
	var up := Vector3(0.0, HOVER_M * _smooth(hover_k), 0.0)
	if at_t <= 1.0 + LIFT_U:
		return Transform3D(Basis.IDENTITY, up) * seated_world * seat_offset(at_t)
	var start: Transform3D = Transform3D(Basis.IDENTITY, up) * seated_world * seat_offset(1.0 + LIFT_U)
	return _carry(start, at_t, rest_world)


## The carry from `start` (the lid lifted clear of the neck) to rest_world, for at_t from 1 + LIFT_U to 2.
static func _carry(start: Transform3D, at_t: float, rest_world: Transform3D) -> Transform3D:
	var s: float = clampf((at_t - 1.0 - LIFT_U) / (1.0 - LIFT_U), 0.0, 1.0)
	var kxz: float = _smooth(clampf(s / CARRY_XZ_U, 0.0, 1.0))
	var high: float = start.origin.y + ARC_H_M
	var y: float
	if s < CARRY_DOWN_FROM_U:
		y = lerpf(start.origin.y, high, _smooth(s / CARRY_DOWN_FROM_U))
	else:
		y = lerpf(high, rest_world.origin.y, _smooth((s - CARRY_DOWN_FROM_U) / (1.0 - CARRY_DOWN_FROM_U)))
	var pos := Vector3(lerpf(start.origin.x, rest_world.origin.x, kxz), y, lerpf(start.origin.z, rest_world.origin.z, kxz))
	var b: Basis = start.basis.orthonormalized().slerp(rest_world.basis.orthonormalized(), kxz)
	return Transform3D(b, pos)


## D-133 (D-079 amended for the view): the mold close-up's peek on a locked lid. The trip's path at the same
## at_t, with no twist: the first half rises the unscrew's height straight up, then it lifts clear and is carried
## to its spot. World drives at_t itself; t, the state and the events stay as they are, so it makes no sound.
func peek_pose(at_t: float, seated_world: Transform3D, rest_world: Transform3D) -> Transform3D:
	var screw: float = clampf(at_t, 0.0, 1.0)
	var lift: float = _smooth(clampf((at_t - 1.0) / LIFT_U, 0.0, 1.0))
	var rise: float = screw * unscrew_turns * thread_pitch_m + lift * lift_clear_m
	var on_jar: Transform3D = seated_world * Transform3D(Basis.IDENTITY, Vector3(0.0, rise, 0.0))
	if at_t <= 1.0 + LIFT_U:
		return on_jar
	return _carry(on_jar, at_t, rest_world)


## How much of the seated lid's shadow the counter draws: 1 on the jar, 0 once it's carried away.
func seated_shadow_k(at_t: float = -1.0) -> float:
	var x: float = t if at_t < 0.0 else at_t
	return 1.0 - _smooth(clampf((x - 1.0) / SHADOW_U, 0.0, 1.0))


## lid_rest_k for the counter: 0 to 1 over the last REST_FADE_M of the set-down (art §24.1), from the lid's
## height above its spot. at_t is the trip position shown (t when not given).
func rest_shadow_k(height_above_rest_m: float, at_t: float = -1.0) -> float:
	var x: float = t if at_t < 0.0 else at_t
	if x < 1.0 + LIFT_U + (1.0 - LIFT_U) * CARRY_DOWN_FROM_U:
		return 0.0
	return 1.0 - clampf(height_above_rest_m / REST_FADE_M, 0.0, 1.0)


static func _smooth(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)
