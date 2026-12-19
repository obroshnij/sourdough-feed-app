class_name FeedMoment
extends RefCounted
## The settle beat's visuals (Bus.feed_moment, art-direction.md §8). Pure: the caller passes dt and reads the
## outputs. It only animates between sim states: the fed state itself still comes from Session.
## 6D (D-116, architecture §17.9) keeps one beat: T3 sends `settle` after the counter's commit, and the band
## snaps from where the feed left it to the fed level (0.35 s, ease-out back, 6% overshoot). The quick feed's
## hooch, discard, scoop, pour and stir beats retired with the sequence; a stray one is ignored.

const SETTLE: StringName = &"settle"
const BAND_S: float = 0.35
const BAND_OVERSHOOT: float = 0.06

## Band move progress with overshoot, 0..1+ (1 = at the new level).
var band_t: float = 1.0

var _t: float = -1.0


func active() -> bool:
	return _t >= 0.0


## The settle has come: the feed no longer needs the mouth open (always true while active).
func settling() -> bool:
	return active()


## A feed_moment beat. Only the settle does anything (6D).
func begin(step: StringName) -> void:
	if step == SETTLE:
		settle()


## The fed state arrived from Session: snap the band.
func settle() -> void:
	_t = 0.0
	band_t = 0.0


func step(dt: float) -> void:
	if not active():
		return
	_t += dt
	band_t = _ease_out_back(clampf(_t / BAND_S, 0.0, 1.0))
	if _t >= BAND_S:
		band_t = 1.0
		_t = -1.0


static func _ease_out_back(k: float) -> float:
	# Penner's ease-out-back peaks at 4 s^3 / (27 (s + 1)^2) past 1: s = 1.285 gives the 6% of §8.
	var s: float = 1.285
	var x: float = k - 1.0
	return 1.0 + x * x * ((s + 1.0) * x + s)
