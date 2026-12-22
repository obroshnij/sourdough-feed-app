class_name TouchGestures
extends RefCounted
## Finger tracking for the jar camera (ux-design.md §6 and §23.2, architecture.md §15.2, D-036). Pure:
## positions in pt, time in ms, no engine input, so tests drive it directly. OrbitCamera feeds it only
## fingers it claimed (a press that reached _unhandled_input), so a second finger that landed on a plate
## is never here.
## - One claimed finger: a drag by its relative motion (orbited).
## - Two claimed fingers: our own pinch (iOS sends no pinch event) with the fingers' midpoint, and a pan
##   by the midpoint's movement. Lifting one goes back to a one-finger drag.
## - A press that stays within TAP_SLOP_PT and TAP_MAX_MS is a tap. A finger that passes the slop is a
##   drag from then on, and a drag is never a tap.
## - A double tap: a second tap whose press comes at most DOUBLE_TAP_MS after the first tap's release,
##   at most DOUBLE_TAP_PT from the first press (ux §23.2). It fires on the second release and emits
##   double_tapped only: the first tap was already reported, so a poke never waits and pokes once.

signal orbited(delta_pt: Vector2)
signal pinched(scale: float, center_pt: Vector2)
signal panned(delta_pt: Vector2)
signal tapped(pos_pt: Vector2)
signal double_tapped(first_pt: Vector2, second_pt: Vector2)
signal began()
signal ended()

const TAP_SLOP_PT: float = 10.0
const TAP_MAX_MS: int = 500
const DOUBLE_TAP_MS: int = 300
const DOUBLE_TAP_PT: float = 24.0

## Claimed finger index to its last position (pt).
var fingers: Dictionary[int, Vector2] = {}
var _press_ms: int = 0
var _press_pos: Vector2 = Vector2.ZERO
var _moved_pt: float = 0.0
var _multi: bool = false
var _span: float = 0.0
var _mid: Vector2 = Vector2.ZERO
## The last single tap, which a second tap can pair with: its release time and its press position.
var _last_tap_ms: int = -100000
var _last_tap_press: Vector2 = Vector2.ZERO
## The press now down started inside the double tap window, near the last tap.
var _second: bool = false


func is_claimed(index: int) -> bool:
	return fingers.has(index)


func active() -> bool:
	return not fingers.is_empty()


## True once the finger down has passed the tap slop: it is a drag until release.
func is_drag() -> bool:
	return _moved_pt > TAP_SLOP_PT


## True while a double tap can still form at `now_ms`: inside the window after a tap with no finger down,
## or while a second press that is still a tap is down. World holds a lid tap's assist until this is false.
func could_double(now_ms: int) -> bool:
	if fingers.is_empty():
		return _last_tap_ms > -100000 and now_ms - _last_tap_ms <= DOUBLE_TAP_MS
	return _second and not _multi and not is_drag() and now_ms - _press_ms <= TAP_MAX_MS


func press(index: int, pos_pt: Vector2, now_ms: int) -> void:
	if fingers.has(index):
		return
	fingers[index] = pos_pt
	if fingers.size() == 1:
		_press_ms = now_ms
		_press_pos = pos_pt
		_moved_pt = 0.0
		_multi = false
		_second = now_ms - _last_tap_ms <= DOUBLE_TAP_MS and pos_pt.distance_to(_last_tap_press) <= DOUBLE_TAP_PT
		began.emit()
	elif fingers.size() == 2:
		_multi = true
		_span = _current_span()
		_mid = _current_mid()


func move(index: int, pos_pt: Vector2, _now_ms: int) -> void:
	if not fingers.has(index):
		return
	var delta: Vector2 = pos_pt - fingers[index]
	fingers[index] = pos_pt
	_moved_pt += delta.length()
	if fingers.size() >= 2:
		var span: float = _current_span()
		var mid: Vector2 = _current_mid()
		if _span > 1.0 and span > 1.0:
			pinched.emit(span / _span, mid)
		if mid != _mid:
			panned.emit(mid - _mid)
		_span = span
		_mid = mid
		return
	orbited.emit(delta)


## A lift. `canceled` (the OS took the touch) never counts as a tap.
func release(index: int, pos_pt: Vector2, now_ms: int, canceled: bool = false) -> void:
	if not fingers.has(index):
		return
	fingers.erase(index)
	if fingers.size() == 1:
		_span = 0.0
	if not fingers.is_empty():
		return
	var was_tap: bool = not canceled and not _multi and now_ms - _press_ms <= TAP_MAX_MS and _moved_pt <= TAP_SLOP_PT
	if was_tap and _second:
		var first: Vector2 = _last_tap_press
		_last_tap_ms = -100000
		_second = false
		double_tapped.emit(first, _press_pos)
	elif was_tap:
		_last_tap_ms = now_ms
		_last_tap_press = _press_pos
		tapped.emit(pos_pt)
	else:
		# A drag (or a pinch, or a canceled touch) breaks any pair in progress.
		_last_tap_ms = -100000
	_second = false
	ended.emit()


## A press this class never saw (a STOP control took it, ux §23.2): the tap before it can't pair any more.
func break_pair() -> void:
	_last_tap_ms = -100000
	_second = false


## Drops every finger, for example when a sheet opens over the jar. Breaks a double tap in progress.
func cancel_all() -> void:
	var had: bool = not fingers.is_empty()
	fingers.clear()
	_span = 0.0
	_multi = false
	_second = false
	_last_tap_ms = -100000
	if had:
		ended.emit()


func _two() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for k: int in fingers:
		pts.append(fingers[k])
		if pts.size() == 2:
			break
	return pts


func _current_span() -> float:
	var pts: Array[Vector2] = _two()
	if pts.size() < 2:
		return 0.0
	return pts[0].distance_to(pts[1])


func _current_mid() -> Vector2:
	var pts: Array[Vector2] = _two()
	if pts.size() < 2:
		return Vector2.ZERO
	return (pts[0] + pts[1]) * 0.5
