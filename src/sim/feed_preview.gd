class_name FeedPreview
extends RefCounted
## What a feed would do (game-mechanics §2, game-copy §7), from `FeedPlanner`: the counter's result line reads it.
## Built from the state as it is now; applying `action` through `Session.apply()` is what commits it.
## QA-P6-57 (D-126): `forecast`, `window_key` and `routine_hint` come from one peak forecast that FeedPlanner
## doesn't run (6D's counter asks for the preview on the commit frame and reads it 0.6 s later). It keeps copies of
## that forecast's inputs instead, and the first read of any of the three runs it, unless Session settled it first
## from its worker thread (settle_forecast()). Every reader gets what FeedPlanner.preview() used to fill in.

## Ready to apply. Same instance the UI hands to Session.apply() (it may change hooch_choice first).
var action: FeedAction = null
## Grams to scrape out before feeding: the jar's mass now minus kept_g, rounded (always shown in grams).
var discard_g: int = 0
var kept_g: int = 0
var flour_g: int = 0
var water_g: int = 0
## The {ratio} text, "1:5:5".
var ratio_text: String = ""
## The peak forecast after this feed. has_window is false in the fridge and similar.
var forecast: PeakForecast:
	get:
		_run_forecast()
		return _forecast
	set(value):
		_run_forecast()
		_forecast = value
## WINDOW_* for FORECAST_LINE ({window}), or &"" when the forecast has no window.
var window_key: StringName:
	get:
		_run_forecast()
		return _window_key
	set(value):
		_run_forecast()
		_window_key = value
## &"", or FEED_FIT_FRIDGE in the fridge, where the note slot replaces the forecast line (non-blocking,
## game-mechanics §2.2).
var fit_key: StringName = &""
## The timing class this feed would get: early, on_time, late, very_late, rescue (game-mechanics §2.4).
var timing: StringName = &""
## &"", FEED_EARLY_NOTE (early) or FEED_RESCUE_NOTE (rescue). Non-blocking.
var note_key: StringName = &""
## True when hooch is visible (hooch >= 0.10): the sheet opens on the hooch step, Pour off preselected.
var hooch_step: bool = false
## 6A's routine note test (D-090): the last 3 feeds were each 20 h or more apart, this feed peaks in under 10 h,
## and PlayerHistory.routine_hint_unix is 7 days old or more (game-mechanics §2.2). 6D's counter shows its note
## from Session.routine_note_due() instead, so nothing shows this one.
var routine_hint: bool:
	get:
		_run_forecast()
		return _routine_hint
	set(value):
		_run_forecast()
		_routine_hint = value
## &"" when Mix would be accepted, else the reason key Session.apply() would return (MOLD_FEED_BLOCKED...).
var reason_key: StringName = &""
## Phase 8 wave 2 (D-128, mechanics §17.1): the grams this feed would spill at its forecast's highest peak
## (PeakForecast.spill_g(): mass_g after the feed less BRIM_G / peak_rise_max). 0 where there is no forecast. A read
## runs the waiting forecast, like `forecast`.
var spill_forecast_g: float:
	get:
		_run_forecast()
		return _forecast.spill_g() if _forecast != null else 0.0
## RESULT_SPILL_FORECAST ("It may rise over the top.") for the result card when spill_forecast_g reaches
## SimConstants.SPILL_LINE_G (5 g, the event's and the journal's line) and the card shows a forecast (window_key is
## set), else &"". A read runs the waiting forecast.
var spill_forecast_key: StringName:
	get:
		if window_key == &"" or spill_forecast_g < SimConstants.SPILL_LINE_G:
			return &""
		return SPILL_FORECAST_KEY

const SPILL_FORECAST_KEY: StringName = &"RESULT_SPILL_FORECAST"

var _forecast: PeakForecast = null
var _window_key: StringName = &""
var _routine_hint: bool = false
## QA-P6-57: the forecast's inputs while it waits (copies nobody changes), else null. _wait_state is also the
## token settle_forecast() checks.
var _wait_state: StarterState = null
var _wait_env: EnvironmentState = null
var _wait_feed: FeedAction = null
var _wait_now_unix: int = 0
var _wait_utc_offset_s: int = 0
## FeedPlanner.routine_history_ok() at preview time: the history part of routine_hint, read before the feed.
var _wait_hint_history_ok: bool = false
## Optional: called by the first read while the forecast waits, before running it here. Session passes one that
## waits for its worker thread and settles this preview, so the forecast doesn't run twice.
var _wait_hook: Callable = Callable()


## FeedPlanner.preview(): keeps what Forecast.peak_window(state, env, feed) and the {window} words read, and runs
## nothing. `state`, `env` and `feed` are copied here, so later changes to the originals don't reach the forecast.
func wait_for_forecast(state: StarterState, env: EnvironmentState, feed: FeedAction, now_unix: int,
		utc_offset_s: int, hint_history_ok: bool) -> void:
	_wait_state = state.copy()
	_wait_env = env.copy()
	_wait_feed = feed.copy()
	_wait_now_unix = now_unix
	_wait_utc_offset_s = utc_offset_s
	_wait_hint_history_ok = hint_history_ok


## QA-P6-57: `hook` runs on the first read while the forecast still waits (Session: wait for its thread and
## settle_forecast()). If the forecast still waits after it, the read runs it here.
func wait_with(hook: Callable) -> void:
	_wait_hook = hook


## QA-P6-57: the waiting forecast's inputs as [state, env, feed], or [] when nothing waits. Session runs
## Forecast.peak_window() on copies of them off the main thread. Never change them.
func forecast_inputs() -> Array:
	if _wait_state == null:
		return []
	return [_wait_state, _wait_env, _wait_feed]


## QA-P6-57: Forecast.peak_window() ran on copies of forecast_inputs() (Session's worker thread). Fills in the three
## fields and returns true while `state` (forecast_inputs()[0]) is still the one waiting; false when a read got
## there first.
func settle_forecast(state: StarterState, result: PeakForecast) -> bool:
	if state == null or state != _wait_state or result == null:
		return false
	_fill(result)
	return true


func _run_forecast() -> void:
	if _wait_state == null:
		return
	if _wait_hook.is_valid():
		var hook: Callable = _wait_hook
		_wait_hook = Callable()
		hook.call()
	if _wait_state != null:
		_fill(Forecast.peak_window(_wait_state, _wait_env, _wait_feed))


## What FeedPlanner.preview() filled in before QA-P6-57, in the same order, from `f`.
func _fill(f: PeakForecast) -> void:
	var s: StarterState = _wait_state
	_wait_state = null
	_forecast = f
	_window_key = ForecastWindow.for_forecast(f, s.sim_time_unix, _wait_now_unix, _wait_utc_offset_s)
	_routine_hint = _wait_hint_history_ok and FeedPlanner.routine_forecast_ok(f)
	_wait_env = null
	_wait_feed = null
	_wait_hook = Callable()
