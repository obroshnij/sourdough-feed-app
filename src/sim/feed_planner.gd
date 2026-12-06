class_name FeedPlanner
extends RefCounted
## The feed sheet's preview (game-mechanics §2.1 to §2.5). Pure: the state, environment and history arrive as
## arguments, and nothing here mutates them. Session.preview_feed() and preview_amount() wrap preview().
## The grams come from the fixed amounts (FeedAmounts, D-087, D-090) or from last time's feed. Nothing here
## ever blocks a feed: a refusal is only reported, in reason_key.

## Flours offered in the slice (D-020). All four exist in the sim; rye and spelt unlock in P1.
const SLICE_FLOURS: Array[StringName] = [&"white_bread", &"whole_wheat"]
## Hydration is fixed at 100% in the slice. P1 presets (game-mechanics §2.1, spec §5 and V6), keyed like the
## catalog's HYDRATION_<ID> and HYDRATION_<ID>_NOTE strings. The `hydration` unlock opens stiff and loose.
const SLICE_HYDRATION_PCT: float = 100.0
const HYDRATION_PRESETS: Dictionary[StringName, float] = {&"stiff": 60.0, &"standard": 100.0, &"loose": 125.0}
const HYDRATION_IDS: Array[StringName] = [&"stiff", &"standard", &"loose"]
const ROUTINE_GAP_S: int = 20 * 3600
const ROUTINE_PEAK_S: float = 10.0 * 3600.0
const ROUTINE_EVERY_S: int = 7 * 86400


## What `action` would do if applied now: grams, discard, forecast, notes and the reason it would be refused.
## One forecast, so call it when the sheet opens or a choice changes, not every frame. `now_unix` and
## `utc_offset_s` only pick the {window} words.
static func preview(state: StarterState, env: EnvironmentState, history: PlayerHistory, action: FeedAction,
		now_unix: int, utc_offset_s: int) -> FeedPreview:
	var p := FeedPreview.new()
	p.action = action
	p.reason_key = action.validate(state, env, null)
	p.kept_g = roundi(action.kept_g)
	p.flour_g = roundi(action.flour_total_g())
	p.water_g = roundi(action.water_g)
	p.discard_g = roundi(maxf(state.mass_g - action.kept_g, 0.0))
	p.ratio_text = action.ratio_text()
	var d: DerivedState = StateDeriver.derive(state, env)
	p.timing = PlayerHistory.feed_timing_class(d)
	if p.timing == &"early":
		p.note_key = &"FEED_EARLY_NOTE"
	elif p.timing == &"rescue":
		p.note_key = &"FEED_RESCUE_NOTE"
	p.hooch_step = state.hooch >= CatchUp.HOOCH_VISIBLE
	p.forecast = Forecast.peak_window(state, env, action) if p.reason_key == &"" else PeakForecast.new()
	p.window_key = ForecastWindow.for_forecast(p.forecast, state.sim_time_unix, now_unix, utc_offset_s)
	if env.location == &"fridge":
		p.fit_key = &"FEED_FIT_FRIDGE"
	p.routine_hint = routine_hint(history, p.forecast, now_unix)
	return p


## game-mechanics §2.2: the last 3 feeds were each at least 20 h apart, this feed's forecast peak is under
## 10 h, and the hint wasn't shown in the last 7 days. `now_unix` is real time, like recent_feed_unix.
## Session adds D-090's fourth condition, that the feed isn't the heartiest amount.
static func routine_hint(history: PlayerHistory, forecast: PeakForecast, now_unix: int) -> bool:
	if history == null or forecast == null or not forecast.has_window:
		return false
	if history.recent_feed_unix.size() < PlayerHistory.RECENT_FEEDS_CAP:
		return false
	for i: int in range(1, history.recent_feed_unix.size()):
		if history.recent_feed_unix[i] - history.recent_feed_unix[i - 1] < ROUTINE_GAP_S:
			return false
	if (forecast.peak_min_s + forecast.peak_max_s) * 0.5 >= ROUTINE_PEAK_S:
		return false
	return history.routine_hint_unix == 0 or now_unix - history.routine_hint_unix >= ROUTINE_EVERY_S
