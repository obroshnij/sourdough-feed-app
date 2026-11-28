class_name Clock
extends RefCounted
## The time seam (architecture.md §5.2). Session owns one; tests pass a FakeClock.


## Unix seconds, UTC.
func now_unix() -> int:
	return 0


## The device's wall clock, Unix seconds UTC, for anything that happens outside the game: the warning-signs
## notification fires on it (D-068). The same as now_unix() except in a debug time-travel run, where a
## DebugClock's now_unix() runs ahead of it (time scale, jumps).
func real_now_unix() -> int:
	return now_unix()


## Local offset from UTC in seconds. Read for quiet hours and day keys only, never by the sim equations.
func local_utc_offset_s() -> int:
	return 0


## Monotonic milliseconds for the in-session guard (architecture §5.3). Never saved.
func monotonic_msec() -> int:
	return 0
