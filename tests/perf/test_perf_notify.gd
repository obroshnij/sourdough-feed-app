extends TestCase
## AC-20.9 (D-057): the warning-signs forecast that runs when the app goes to the background. Worst case: a
## fed starter in the fridge never reaches warning signs, so the forecast steps the full 14 days (20,160
## steps, no rules). Gated like PERF-03 (OD-26): the fastest of 7 runs at most 250 ms, Mac estimate (D-004).
## iOS gives the pause notification only a few seconds; the iPhone 13 Pro number comes from the [timing]
## log line (MAN-D7).

const BUDGET_MS: float = 250.0
const RUNS: int = 7


func test_ac_20_9_the_background_forecast_fits_its_budget() -> void:
	if not require(&"p4_contracts"):
		return
	var s: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(s)
	s.temp_c = 4.0
	var fridge: EnvironmentState = EnvironmentState.at_location(&"fridge")
	var times: Array[float] = []
	var after: int = 0
	for i: int in RUNS:
		var start: int = Time.get_ticks_usec()
		after = Forecast.warning_signs_after_s(s, fridge)
		times.append(float(Time.get_ticks_usec() - start) / 1000.0)
	check_eq(after, -1, "the fridge never reaches warning signs in 14 days, so this is the full-length forecast")
	times.sort()
	var line: String = "AC-20.9 warning forecast, 14 d in the fridge, Mac estimate (D-004): fastest %.1f ms of %d (median %.1f, slowest %.1f), budget %.0f ms on the fastest" % [
		times[0], RUNS, times[RUNS / 2], times[RUNS - 1], BUDGET_MS]
	print("    " + line)
	check(times[0] <= BUDGET_MS, line)
