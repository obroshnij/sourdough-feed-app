class_name PromoClock
extends Clock
## Art, Phase 9 (D-139): the capture driver's clock. It starts at the moment a promo save was made and runs on the
## frames' own time (the driver adds each frame's delta), so a movie rendered slower than real time still shows one
## second per second. The local offset is 0, the same as make_saves.gd's FakeClock.

var _now: float = 0.0


func _init(start_unix: int) -> void:
	_now = float(start_unix)


func add(delta: float) -> void:
	_now += delta


func now_unix() -> int:
	return int(_now)


func monotonic_msec() -> int:
	return int(_now * 1000.0)
