extends TestCase
## AC-42.9 (mechanics §15.4 and §16.5, spec v1.2 §21.4 and v1.3 §22.7): 14 days in the fridge, then at the counter
## keep 5 g and add 97 g white flour and 98 g water (BT-29's 1:19:20, 200 g). A weak, cold starter given a huge
## dilution is honestly slow: the peak takes 23 to 25 h at 100% water and about 30 h at 50%. That's expected, not a
## bug, and the usual-range word says `big_feed` (and `stiff` at 50%), never a refusal.
## sim.py (2026-12-18), MATURE fed 1:1:1, 1 h at the counter, 14 d in the fridge, then fed at the counter with
## feed_u 0.5: 98 g of water gives 101.0%, at_peak from 23.85 h, the top at 23.95 h; 47.25 g gives 50.0% and a
## top near 29.6 h. Pure sim, minute steps. Requires T1's p6d_core (FeedLimits.check() and notes() of 6D).

const FLOUR: StringName = &"white_bread"
const STEPS_PER_H: int = 60
const HORIZON_H: int = 48

var _counter: EnvironmentState = null
var _fridge: EnvironmentState = null


func before_each() -> void:
	_counter = EnvironmentState.at_location(&"counter")
	_fridge = EnvironmentState.at_location(&"fridge")


func test_ac_42_9_a_1_19_20_feed_after_14_days_in_the_fridge_is_slow_and_allowed() -> void:
	if not (require(&"m2_sim") and require(&"p6d_core")):
		return
	var cold: StarterState = _out_of_the_fridge()
	var cases: Array[Dictionary] = [
		{"name": "100% water", "water": 98.0, "lo": 23.0, "hi": 25.0, "notes": [&"big_feed"]},
		{"name": "50% water", "water": 47.25, "lo": 28.0, "hi": 32.0, "notes": [&"big_feed", &"stiff"]},
	]
	for c: Dictionary in cases:
		var name: String = c["name"]
		var a := FeedAction.new()
		a.kept_g = 5.0
		a.flour_g = {FLOUR: 97.0}
		a.water_g = c["water"]
		a.hooch_choice = &"pour_off"
		check_eq(FeedLimits.check(a, cold.copy()), &"", "%s: allowed, inside the physical limits" % name)
		var notes: Array[StringName] = FeedLimits.notes(cold.copy(), a)
		check(notes == Array(c["notes"], TYPE_STRING_NAME, &"", null),
			"%s: the usual-range word says %s, got %s" % [name, str(c["notes"]), str(notes)])
		var s: StarterState = cold.copy()
		check(Sim.feed(s, a.kept_g, a.flour_g, a.water_g, 0.5, false), "%s: fed" % name)
		var hyd: float = s.culture_hydration
		var at_peak_h: float = -1.0
		var top_h: float = 0.0
		var top: float = s.rise
		for i: int in HORIZON_H * STEPS_PER_H:
			var h: float = float(i) / STEPS_PER_H
			if at_peak_h < 0.0 and StateDeriver.derive(s, _counter).rise_phase == &"at_peak":
				at_peak_h = h
			if s.rise > top:
				top = s.rise
				top_h = h
			Sim.step(s, _counter)
		var lo: float = c["lo"]
		var hi: float = c["hi"]
		var seen: String = "%.1f%% water, at_peak from %s h, top %sx at %s h" % [hyd, show(at_peak_h), show(top),
			show(top_h)]
		check(at_peak_h >= lo and at_peak_h <= hi and top_h >= lo and top_h <= hi,
			"%s: the peak takes %s to %s h (mechanics §15.4); %s" % [name, show(lo), show(hi), seen])
		_check_forecast(cold, a, top_h, name)


## The forecast never contradicts the peak. Forecast.peak_window() gives no window when the fed state reads
## dormant, unhealthy, moldy or hungry (a starter just out of the fridge is still cold), and then nothing to check.
func _check_forecast(cold: StarterState, a: FeedAction, top_h: float, name: String) -> void:
	var f: PeakForecast = Forecast.peak_window(cold.copy(), _counter, a)
	var fed: StarterState = cold.copy()
	Sim.feed(fed, a.kept_g, a.flour_g, a.water_g, 0.5, false)
	var state: StringName = StateDeriver.derive(fed, _counter).state
	if not f.has_window:
		check(Forecast.NO_WINDOW_STATES.has(state),
			"%s: no forecast window only when the fed state is %s, got %s" % [name, str(Forecast.NO_WINDOW_STATES),
			state])
		return
	var lo_h: float = f.peak_min_s / 3600.0
	var hi_h: float = f.peak_max_s / 3600.0
	check(top_h >= lo_h - 0.5 and top_h <= hi_h + 0.5,
		"%s: the forecast's peak %s to %s h holds the sim's %s h" % [name, show(lo_h), show(hi_h), show(top_h)])


## sim.py's base: MATURE fed 1:1:1 (keep 50 g, feed_u 0.5), 1 h at the counter, 14 days in the fridge.
func _out_of_the_fridge() -> StarterState:
	var s: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(s)
	for i: int in STEPS_PER_H:
		Sim.step(s, _counter)
	for i: int in 14 * 24 * STEPS_PER_H:
		Sim.step(s, _fridge)
	return s
