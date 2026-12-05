class_name LidOpener
extends RefCounted
## The lid's way off the jar mouth for a camera preset that looks in from above (D-079). The same path
## as the consistency spoon's (InspectSpoon.lid_at): over the first half the lid lifts 8 mm with its
## 10 degree turn, over the second it slides JarView.LID_ASIDE_M to the side. Closing runs it back.
## A new request turns it around from where it is, so a quick close or a switch never jumps or sticks.
## World combines it with the spoon, the smell moment and the feed (the highest lift wins), so the
## lid has one owner and its sounds play once per trip.

## One full trip, either way: the spoon's own (InspectSpoon.WAIT_S).
const MOVE_S: float = 0.5

## 0 on the jar, 1 lifted and aside.
var k: float = 0.0
## Where it is heading.
var opening: bool = false


func open() -> void:
	opening = true


func close() -> void:
	opening = false


## Reduce motion: straight to where it is heading.
func snap() -> void:
	k = 1.0 if opening else 0.0


## Takes over a lid another mover left part way (the spoon at a release): never lower than it is now.
func take_over(at_k: float) -> void:
	if at_k > k:
		k = clampf(at_k, 0.0, 1.0)
	opening = k > 0.0


func moving() -> bool:
	return k != (1.0 if opening else 0.0)


func step(dt: float) -> void:
	k = move_toward(k, 1.0 if opening else 0.0, dt / MOVE_S)


## Lift and aside (0..1 each) right now.
func lid() -> Vector2:
	return pose_for(k)


## Lift and aside for a trip position: the first half lifts, the second slides it aside.
static func pose_for(x: float) -> Vector2:
	var lift: float = clampf(x * 2.0, 0.0, 1.0)
	var s: float = clampf(x * 2.0 - 1.0, 0.0, 1.0)
	return Vector2(lift, s * s * (3.0 - 2.0 * s))
