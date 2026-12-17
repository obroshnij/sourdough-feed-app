class_name HandHold
extends RefCounted
## The hand feed's press-and-hold on the step panel's action button (ux-design §24.2). T2's
## src/view/hand_feed_hold.gd runs the same table for a press on the jar, with the same constant names, so QA
## can compare the two. The rates are tuning knobs (ux §24.2).
##
## A press under TAP_MAX_MS is a tap: exactly TAP_G grams on release, on the gram steps. Held longer, it moves
## RATE_START_G_S until HOLD_FAST_MS into the press, then RATE_FAST_G_S, and RATE_NEAR_G_S within NEAR_G of the
## target. Reaching the target it stops there for CATCH_MS (a catch), then goes on at RATE_NEAR_G_S. At a bound
## the caller calls stop(). Hooch pours the whole hooch over HOOCH_POUR_S; Stir fills its ring over STIR_FILL_S.
## Amounts are always in the step's own direction: grams removed on Discard, grams added on Flour and Water,
## grams poured on Hooch, progress on Stir (FeedDraft.apply_input()).

const TAP_MAX_MS: int = 250
const TAP_G: float = 1.0
## The first second of a press moves at the start rate.
const HOLD_FAST_MS: int = 1000
const RATE_START_G_S: float = 10.0
const RATE_FAST_G_S: float = 30.0
const NEAR_G: float = 10.0
const RATE_NEAR_G_S: float = 5.0
const CATCH_MS: int = 400
const HOOCH_POUR_S: float = 1.5
const STIR_FILL_S: float = 3.0
## Gram steps: a tap gives TAP_G, and the target catches.
const GRAM_STEPS: Array[StringName] = [&"discard", &"flour", &"water"]

## The clock, in ms. Tests replace it to script a long hold without waiting (like OrbitCamera.now_ms).
var now_ms: Callable = Time.get_ticks_msec
## A press is down.
var held: bool = false
## The step the press belongs to.
var step: StringName = &""
## The amount moved during this press, in the step's unit.
var moved: float = 0.0
## A bound stopped this press: nothing more moves until the next press.
var stopped: bool = false

var _start_ms: int = 0
var _last_ms: int = 0
var _catch_until_ms: int = -1
## Hooch: the grams of the whole pour.
var _total: float = 0.0


## A press starts on `for_step`. `total` is the hooch's grams on Hooch (the pour's length), else unused.
func press(for_step: StringName, total: float = 0.0) -> void:
	held = true
	step = for_step
	moved = 0.0
	stopped = false
	_total = total
	_start_ms = int(now_ms.call())
	_last_ms = _start_ms
	_catch_until_ms = -1


## True once the press has lasted past a tap: the hold is moving (or caught, or stopped).
func is_holding() -> bool:
	return held and int(now_ms.call()) - _start_ms >= TAP_MAX_MS


## True during a target catch.
func is_caught() -> bool:
	return held and int(now_ms.call()) < _catch_until_ms


## The amount to propose since the last call. `distance` is how far the reading still is from the target in
## the step's direction (positive before it, 0 on it, negative past it), or INF with no target.
func pull(distance: float = INF) -> float:
	if not held or stopped:
		return 0.0
	var now: int = int(now_ms.call())
	var from_ms: int = maxi(_last_ms, _start_ms + TAP_MAX_MS)
	_last_ms = now
	if now <= from_ms:
		return 0.0
	if now < _catch_until_ms:
		return 0.0
	from_ms = maxi(from_ms, _catch_until_ms)
	var amount: float = 0.0
	match step:
		&"hooch":
			amount = _total / HOOCH_POUR_S * float(now - from_ms) / 1000.0
		&"stir":
			amount = float(now - from_ms) / 1000.0 / STIR_FILL_S
		_:
			amount = _grams(from_ms, now, distance)
			if distance > 0.0 and amount >= distance:
				# The catch: land on the target exactly, then wait.
				amount = distance
				_catch_until_ms = now + CATCH_MS
	moved += amount
	return amount


## Ends the press. Returns TAP_G for a tap on a gram step that moved nothing, else 0.
func release() -> float:
	if not held:
		return 0.0
	held = false
	var short: bool = int(now_ms.call()) - _start_ms < TAP_MAX_MS
	if short and moved <= 0.0 and not stopped and GRAM_STEPS.has(step):
		moved = TAP_G
		return TAP_G
	return 0.0


## A bound was reached: the press moves nothing more.
func stop() -> void:
	stopped = true


## Drops the press with no tap (a step change, an ending, the background).
func cancel() -> void:
	held = false
	stopped = false
	moved = 0.0
	_catch_until_ms = -1


## Grams between from_ms and now_ms: the start rate until HOLD_FAST_MS into the press, then the fast rate;
## the near rate within NEAR_G of the target, on either side of it.
func _grams(from_ms: int, now: int, distance: float) -> float:
	if absf(distance) <= NEAR_G:
		return RATE_NEAR_G_S * float(now - from_ms) / 1000.0
	var fast_at: int = _start_ms + HOLD_FAST_MS
	var slow_ms: int = clampi(fast_at - from_ms, 0, now - from_ms)
	var fast_ms: int = (now - from_ms) - slow_ms
	var g: float = (RATE_START_G_S * float(slow_ms) + RATE_FAST_G_S * float(fast_ms)) / 1000.0
	# Crossing into the near zone mid-frame: never jump past it at the fast rate.
	if distance != INF and distance > NEAR_G and g > distance - NEAR_G:
		var over: float = g - (distance - NEAR_G)
		var rate: float = RATE_FAST_G_S if fast_ms > 0 else RATE_START_G_S
		g = (distance - NEAR_G) + over * RATE_NEAR_G_S / rate
	return g
