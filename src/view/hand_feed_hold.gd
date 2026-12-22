class_name HandFeedHold
extends RefCounted
## A press and hold on the jar in a 6C gram step (ux §24.2 "The hold"): how many grams each frame moves.
## Pure: time comes in as `dt`, the distance to the target as an argument. The same rates and names as T3's
## HandHold on the action button (src/ui/feed/hand_hold.gd), so a hold feels the same on the button and on the
## jar. They are tuning knobs for T2 on the iPhone.
##
## A press moves nothing for TAP_MAX_MS (the tap window, the rate clock starts at the press). Released inside
## it, the press is a tap: exactly 1 g. Held past it: RATE_START_G_S, then RATE_FAST_G_S after HOLD_FAST_MS,
## RATE_NEAR_G_S within NEAR_G of the target. At the target the reading stops CATCH_MS (the catch), then goes
## on at RATE_NEAR_G_S while still held. A bound stops it (stop()) until the next press.

const TAP_MAX_MS: int = 250
const TAP_G: float = 1.0
const HOLD_FAST_MS: int = 1000
const RATE_START_G_S: float = 10.0
const RATE_FAST_G_S: float = 30.0
const NEAR_G: float = 10.0
const RATE_NEAR_G_S: float = 5.0
const CATCH_MS: int = 400

## s since the press, -1 when not pressed.
var held_s: float = -1.0
## Past the tap window: a hold, not a tap.
var holding: bool = false
## The target's catch has happened in this hold (the rest goes at RATE_NEAR_G_S).
var caught: bool = false
## s of catch left.
var catch_left: float = 0.0
## A bound stopped this hold.
var stopped: bool = false


func pressed() -> bool:
	return held_s >= 0.0


func press() -> void:
	held_s = 0.0
	holding = false
	caught = false
	catch_left = 0.0
	stopped = false


## The grams to move this frame. `to_target` is how far the reading still is from the target in the direction
## it moves (grams), or INF with no target ahead. Zero, or less, means at or past it.
func step(dt: float, to_target: float) -> float:
	if held_s < 0.0 or stopped:
		if held_s >= 0.0:
			held_s += dt
		return 0.0
	var was: float = held_s
	held_s += dt
	var window: float = float(TAP_MAX_MS) / 1000.0
	if held_s < window:
		return 0.0
	holding = true
	var run: float = held_s - maxf(was, window)
	if catch_left > 0.0:
		catch_left -= run
		if catch_left > 0.0:
			return 0.0
		run = -catch_left
		catch_left = 0.0
	var rate: float = RATE_FAST_G_S if held_s * 1000.0 >= float(HOLD_FAST_MS) else RATE_START_G_S
	if caught or to_target <= NEAR_G:
		rate = RATE_NEAR_G_S
	var g: float = rate * run
	if not caught and to_target > 0.0 and g >= to_target:
		g = to_target
		caught = true
		catch_left = float(CATCH_MS) / 1000.0
	elif not caught and to_target <= 0.0:
		# Pressed at or past the target: no catch, the slow rate.
		caught = true
	return g


## A bound took less than was sent: nothing more moves until the next press.
func stop() -> void:
	stopped = true


## The release. Returns TAP_G for a tap (released inside the window), else 0.
func release() -> float:
	var tap: bool = held_s >= 0.0 and held_s * 1000.0 < float(TAP_MAX_MS)
	held_s = -1.0
	holding = false
	catch_left = 0.0
	return TAP_G if tap else 0.0
