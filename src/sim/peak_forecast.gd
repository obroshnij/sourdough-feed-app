class_name PeakForecast
extends RefCounted
## `Forecast.peak_window()` output (game-mechanics.md §6). Times are seconds after the feed, simulated at
## jitter 0.95 and 1.05. The UI turns them into time-of-day words, never a countdown.

## False for dormant, unhealthy, moldy and hungry, or when no peak comes within 48 h.
var has_window: bool = false
var at_peak_start_min_s: float = 0.0
var at_peak_start_max_s: float = 0.0
var peak_min_s: float = 0.0
var peak_max_s: float = 0.0
var peak_rise_min: float = 0.0
var peak_rise_max: float = 0.0
## Phase 8 wave 2 (D-128, mechanics §17.1): the starter's mass_g as the forecast starts, after the feed when there is
## one. 0 when has_window is false.
var mass_g: float = 0.0


## Phase 8 wave 2: the grams that would run down the outside at the forecast's highest peak (peak_rise_max, the run
## that spills more), as Sim.overflow_g() reads it then: mass_g less SimConstants.BRIM_G / peak_rise_max, never
## below 0. 0 when there is no window.
func spill_g() -> float:
	if not has_window or peak_rise_max <= 0.0:
		return 0.0
	return maxf(mass_g - SimConstants.BRIM_G / peak_rise_max, 0.0)
