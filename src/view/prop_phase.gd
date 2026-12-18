class_name PropPhase
extends RefCounted
## The phase a prop's trip is shown at (whole numbers are landings), following the grams' phase with a speed
## limit, so a prop never runs faster than one trip per MIN_TRIP_S however fast the grams go (the 6D
## smoothness check: at the assist's 60 g/s the 6C spoon ran a whole 15 g trip in 0.25 s and jumped up to
## 160 mm between two frames, Mac estimate). The pose only reads the fractional part, so when the grams get
## more than a trip ahead the whole trips are skipped, unseen: the prop keeps its own pace and is never more
## than one trip behind. A small change (a 1 g tap) still moves the prop, at the same pace. Pure: no nodes.

## The shortest trip shown, in seconds: the 6C spoon's dip, its fastest part, then peaks at 1.3 m/s, under
## HandFeedView.PROP_STEP_MAX_MM (ux §25's 350 ms cubic arc over 15 cm peaks at the same speed). The hold's
## first rate (10 g/s, 1.5 s a trip) is slower, so a slow hold is followed exactly.
const MIN_TRIP_S: float = 1.4

## The phase shown. Its whole-number crossings are the landings (take_landings() counts them).
var shown: float = 0.0
var _goal: float = 0.0
var _landed: int = 0


## Shows `goal` at once (a feed or step begins, or the reading jumped while the prop was away).
func snap(goal: float) -> void:
	shown = goal
	_goal = goal
	_landed = 0


## One frame: moves toward `goal` by at most delta / MIN_TRIP_S trips. Returns the shown phase.
func follow(goal: float, delta: float) -> float:
	_goal = goal
	var lag: float = goal - shown
	if absf(lag) > 1.0:
		# Skip whole trips: the pose reads only the fraction, so this is not seen.
		shown += signf(lag) * floorf(absf(lag))
	var before: float = shown
	shown = move_toward(shown, goal, maxf(delta, 0.0) / MIN_TRIP_S)
	if floorf(shown) > floorf(before):
		_landed += 1
	return shown


## True when the shown phase has reached the grams' phase.
func settled() -> bool:
	return is_equal_approx(shown, _goal)


## The landings shown since the last call (0 or 1 a frame): the land sound plays on these, so it matches
## what the player sees, not the grams.
func take_landings() -> int:
	var n: int = _landed
	_landed = 0
	return n
