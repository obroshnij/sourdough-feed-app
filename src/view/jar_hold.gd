class_name JarHold
extends RefCounted
## Holding and turning the jar (architecture §15.3, §18.7, D-089, D-096, D-128): the lift off the counter
## toward the player, the put back, and the jar's turn about its own axis. Pure and headless: no Nodes, time
## arrives as dt. World owns the one instance, writes JarAnchor's transform from offset() and JarTurn's from
## basis(), and emits Bus.jar_hold_changed.
## Nothing here is game state: it is never saved, and every launch starts on the counter at turn 0.
## - The lift has no tilt, so the paste and any hooch never slosh (D-088).
## - The free turn (§18.7, ux §26.8): a one-finger drag turns the jar on the counter and held alike, unbounded,
##   with inertia. The turn survives a lift, a put back and a move (it refines D-096: no ease to a whole turn).
## - Spot turns: a view that frames a spot turns the jar to it the short way, over the camera's own move.
## - A request in the middle of a move turns it around from where it is, so it never jumps or sticks.
## - Reduce motion: request() jumps k, and a spot turn jumps. World plays the crossfade cut. No inertia.
## The lift numbers are placeholders until tuned on the iPhone 13 Pro (D-096, D-101).

const ON_COUNTER: StringName = &"on_counter"
const LIFTING: StringName = &"lifting"
const HELD: StringName = &"held"
const SETTING_DOWN: StringName = &"setting_down"

## D-096 placeholders: 35 mm up and 80 mm toward the player, sine in and out.
const LIFT_UP_M: float = 0.035
const LIFT_TOWARD_M: float = 0.08
## D-101 (QA-P6-16): ux §23.2's 500 ms up and 450 ms down. These are the ones used.
const LIFT_S: float = 0.5
const SET_DOWN_S: float = 0.45
## ux §23.3 and §26.8: 0.5 degrees per pt of horizontal drag, unbounded both ways, inertia tau 250 ms.
const TURN_DEG_PER_PT: float = 0.5
const TURN_TAU_S: float = 0.25
## Below this the inertia stops (degrees per second).
const TURN_REST_DEG_S: float = 0.5
## ux §23.4: the hold bar's Turn buttons step 45 degrees over 300 ms with a cubic ease out.
const NUDGE_DEG: float = 45.0
const NUDGE_S: float = 0.3

var state: StringName = ON_COUNTER
## 0 on the counter, 1 held, eased (sine in and out of the linear progress).
var k: float = 0.0
## The turn about the jar's own axis, degrees, unbounded.
var turn_deg: float = 0.0
var turn_vel_deg_s: float = 0.0
## Unit, horizontal, toward the camera's held pose. Set by World before a lift from the counter; fixed
## for that lift.
var toward: Vector3 = Vector3(0.0, 0.0, 1.0)
var reduce_motion: bool = false

## Linear progress 0..1 that k eases from.
var _p: float = 0.0
## A spot turn in progress: from, to, its time 0..1 (1 when none) and its length in seconds.
var _spot_from: float = 0.0
var _spot_to: float = 0.0
var _spot_t: float = 1.0
var _spot_s: float = 0.5
## A Turn button step in progress: from, to, and its time 0..1 (1 when none).
var _nudge_from: float = 0.0
var _nudge_to: float = 0.0
var _nudge_t: float = 1.0


func is_on_counter() -> bool:
	return state == ON_COUNTER


func is_held() -> bool:
	return state == HELD


## True while anything moves: the lift, the set-down, the turn's inertia, a Turn step or a spot turn.
func is_moving() -> bool:
	return state == LIFTING or state == SETTING_DOWN or turn_vel_deg_s != 0.0 or _nudge_t < 1.0 or _spot_t < 1.0


## True while the turn moves by itself: inertia, a Turn step or a spot turn.
func is_turning() -> bool:
	return turn_vel_deg_s != 0.0 or _nudge_t < 1.0 or _spot_t < 1.0


## The time left of the lift or the set-down in progress (0 when neither), for the camera's matching move.
func seconds_left() -> float:
	match state:
		LIFTING:
			return (1.0 - _p) * LIFT_S
		SETTING_DOWN:
			return _p * SET_DOWN_S
	return 0.0


## Lift (true) or put back (false). Returns true when the state changed. A lift from a set-down, or a
## put back from a lift, turns around from where it is.
func request(held: bool, p_reduce_motion: bool) -> bool:
	reduce_motion = p_reduce_motion
	if held:
		if state == HELD or state == LIFTING:
			return false
		turn_vel_deg_s = 0.0
		if reduce_motion:
			_p = 1.0
			k = 1.0
			state = HELD
			return true
		state = LIFTING
		return true
	if state == ON_COUNTER or state == SETTING_DOWN:
		return false
	turn_vel_deg_s = 0.0
	_nudge_t = 1.0
	if reduce_motion:
		_land()
		return true
	state = SETTING_DOWN
	return true


## Back on the counter at once with no animation (the app going to the background).
func snap_down() -> bool:
	var changed: bool = state != ON_COUNTER
	_land()
	return changed


## Advances the lift, the set-down, the turn's inertia, a Turn step and a spot turn. Returns true when the
## state changed.
func step(dt: float) -> bool:
	var before: StringName = state
	match state:
		LIFTING:
			_p = minf(_p + dt / LIFT_S, 1.0)
			if _p >= 1.0 - 1e-6:
				_p = 1.0
				state = HELD
		SETTING_DOWN:
			_p = maxf(_p - dt / SET_DOWN_S, 0.0)
			if _p <= 1e-6:
				_land()
	k = ease_sine(_p)
	_step_turn(dt)
	return state != before


func _step_turn(dt: float) -> void:
	if _spot_t < 1.0:
		_spot_t = minf(_spot_t + dt / _spot_s, 1.0)
		turn_deg = lerpf(_spot_from, _spot_to, ease_cubic(_spot_t))
		if _spot_t >= 1.0:
			_end_spot()
		return
	if _nudge_t < 1.0:
		_nudge_t = minf(_nudge_t + dt / NUDGE_S, 1.0)
		var x: float = 1.0 - pow(1.0 - _nudge_t, 3.0)
		turn_deg = lerpf(_nudge_from, _nudge_to, x)
		return
	if turn_vel_deg_s == 0.0:
		return
	turn_deg += turn_vel_deg_s * dt
	turn_vel_deg_s *= exp(-dt / TURN_TAU_S)
	if absf(turn_vel_deg_s) < TURN_REST_DEG_S:
		turn_vel_deg_s = 0.0


## On the counter. The turn stays where it is (§18.7); only its inertia stops.
func _land() -> void:
	state = ON_COUNTER
	_p = 0.0
	k = 0.0
	turn_vel_deg_s = 0.0
	_nudge_t = 1.0


## A drag can turn the jar on the counter and while held, not while it lifts or sets down.
func can_turn() -> bool:
	return state == ON_COUNTER or state == HELD


## The horizontal part of a one-finger drag, in pt. Stops any inertia, Turn step or spot turn.
func drag_turn(dx_pt: float) -> void:
	if not can_turn():
		return
	_nudge_t = 1.0
	_spot_t = 1.0
	turn_vel_deg_s = 0.0
	turn_deg += dx_pt * TURN_DEG_PER_PT


## The drag's release with its horizontal speed in pt per second: the turn coasts on (none with reduce motion).
func release_turn(vel_pt_s: float) -> void:
	if not can_turn() or reduce_motion or _spot_t < 1.0:
		turn_vel_deg_s = 0.0
		return
	turn_vel_deg_s = vel_pt_s * TURN_DEG_PER_PT
	if absf(turn_vel_deg_s) < TURN_REST_DEG_S:
		turn_vel_deg_s = 0.0


## Stops the turn's inertia (a press, or a camera move about to start: §18.7). A Turn step or a spot turn
## keeps going.
func stop_turn() -> void:
	turn_vel_deg_s = 0.0


## Turns to `goal_deg` (any whole turn of it), the short way, over `seconds` with a cubic ease in and out, the
## camera's focus ease. At once with reduce motion or 0 seconds. Stops inertia and a Turn step. Ends with
## turn_deg wrapped to -180..180, so the number stays small.
func turn_to(goal_deg: float, seconds: float) -> void:
	turn_vel_deg_s = 0.0
	_nudge_t = 1.0
	var goal: float = turn_deg + wrapf(goal_deg - turn_deg, -180.0, 180.0)
	if reduce_motion or seconds <= 0.0 or is_equal_approx(goal, turn_deg):
		_spot_to = goal
		_end_spot()
		return
	_spot_from = turn_deg
	_spot_to = goal
	_spot_s = seconds
	_spot_t = 0.0


## Back to art's composed facing, turn 0 (a start over, §18.6), over `seconds`, the short way.
func reset_turn(seconds: float) -> void:
	turn_to(0.0, seconds)


func _end_spot() -> void:
	_spot_t = 1.0
	turn_deg = wrapf(_spot_to, -180.0, 180.0)


## A Turn button: `deg` more over NUDGE_S, added to a step in progress. Reduce motion: at once.
func nudge_turn(deg: float) -> void:
	if state != HELD:
		return
	turn_vel_deg_s = 0.0
	_spot_t = 1.0
	var goal: float = (_nudge_to if _nudge_t < 1.0 else turn_deg) + deg
	if reduce_motion:
		_nudge_t = 1.0
		turn_deg = goal
		return
	_nudge_from = turn_deg
	_nudge_to = goal
	_nudge_t = 0.0


## Where the jar is, relative to its place on the counter.
func offset() -> Vector3:
	return toward * LIFT_TOWARD_M * k + Vector3.UP * LIFT_UP_M * k


## The jar's turn about its own (vertical) axis: JarTurn's basis.
func basis() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(turn_deg))


## The whole turn nearest `deg`, the short way: the result differs from deg by at most 180 degrees.
static func nearest_whole_turn(deg: float) -> float:
	return deg - wrapf(deg, -180.0, 180.0)


static func ease_sine(x: float) -> float:
	return -(cos(PI * clampf(x, 0.0, 1.0)) - 1.0) * 0.5


## Cubic in and out, as Tween's EASE_IN_OUT with TRANS_CUBIC (OrbitCamera's focus move).
static func ease_cubic(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5
