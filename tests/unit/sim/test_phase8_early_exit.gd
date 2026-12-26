extends SimVectorCase
## Spec §23.10 (D-129, accepted for Phase 8 wave 1): Forecast.reference_at_peak_s()'s early exit. Each of the
## spec's 17 tests runs the reference with and without the exit and expects the identical value, and the exit at
## the step listed (sim.py's V39 at 32a896c). Plus the pinned bounds of tests 1, 3 and 4. Owner: T1.

const W: StringName = &"white_bread"
## No exit: the run's steps equal the full run's.
const NEVER: int = -2
const BOUND_TOL: float = 1e-4


## The start states of the spec's tests, all at 22 C (sim.py's _v39_starts()).
func _starts() -> Dictionary[String, StarterState]:
	var start: StarterState = at_temp(SimFixtures.mature(), 22.0)
	var vig: StarterState = start.copy()
	vig.vigor = 0.15
	vig.vigor_at_feed = 0.15
	return {
		"MATURE": start,
		"36 h unfed": advance(fed(start), 36.0, counter()),
		"120 h unfed": advance(fed(start), 120.0, counter()),
		"14 d fridge": advance(advance(fed(start), 1.0, counter()), 336.0, fridge()),
		"rye": converted(start, &"rye"),
		"vigor 0.15": vig,
	}


static func _after(s0: StarterState, kept: float, flours: Dictionary, water: float, u: float) -> StarterState:
	var s: StarterState = s0.copy()
	var f: Dictionary[StringName, float] = {}
	for id: Variant in flours:
		f[StringName(str(id))] = float(flours[id])
	Sim.feed(s, kept, f, water, u, false)
	return s


func test_the_seventeen_tests_return_the_same_value_with_and_without_the_exit() -> void:
	var st: Dictionary[String, StarterState] = _starts()
	# (#, start, [kept, flours, water], values per draw, exit steps per draw; NEVER = the exit never fires)
	var rows: Array = [
		[1, "MATURE", [50.0, {W: 100.0}, 0.0], [-1, -1, -1], [0, 0, 0]],
		[2, "MATURE", [50.0, {W: 100.0}, 12.0], [-1, -1, -1], [0, 0, 0]],
		[3, "MATURE", [50.0, {W: 100.0}, 13.0], [-1, -1, -1], [0, 0, 0]],
		[4, "MATURE", [150.0, {W: 2.0}, 2.0], [-1, -1, -1], [0, 0, 0]],
		[5, "36 h unfed", [150.0, {W: 2.0}, 2.0], [-1, -1, -1], [0, 0, 0]],
		[6, "MATURE", [150.0, {}, 0.0], [-1, -1, -1], [0, 0, 0]],
		[7, "MATURE", [100.0, {}, 50.0], [-1, -1, -1], [0, 0, 0]],
		[8, "MATURE", [20.0, {W: 20.0}, 160.0], [-1, -1, -1], [0, 0, 0]],
		[9, "MATURE", [0.001, {}, 199.999], [-1, -1, -1], [0, 0, 0]],
		[10, "vigor 0.15", [100.0, {W: 10.0}, 10.0], [-1, -1, -1], [140, 140, 140]],
		[11, "rye", [20.0, {W: 20.0}, 0.0], [-1, -1, -1], [1478, 1465, 1453]],
		[12, "MATURE", [50.0, {W: 50.0}, 50.0], [22380, 21960, 21600], [NEVER, NEVER, NEVER]],
		[13, "MATURE", [10.0, {W: 100.0}, 100.0], [49200, 47640, 46200], [NEVER, NEVER, NEVER]],
		[14, "MATURE", [100.0, {W: 10.0}, 10.0], [5280, 5280, 5220], [NEVER, NEVER, NEVER]],
		[15, "14 d fridge", [50.0, {W: 100.0}, 14.0], [-1, 171120, 167220], [NEVER, NEVER, NEVER]],
		[16, "120 h unfed", [50.0, {W: 100.0}, 14.0], [-1, -1, -1], [NEVER, NEVER, NEVER]],
	]
	var bad: PackedStringArray = []
	for row: Array in rows:
		var n: int = row[0]
		var act: Array = row[2]
		var values: Array = row[3]
		var exits: Array = row[4]
		for j: int in 3:
			var after: StarterState = _after(st[String(row[1])], act[0], act[1], act[2], U3[j])
			var on: Vector2i = Forecast.reference_at_peak_run(after, true)
			var off: Vector2i = Forecast.reference_at_peak_run(after, false)
			var want: int = values[j]
			var ex: int = exits[j]
			if on.x != want or off.x != want:
				bad.append("#%d u=%s: with %d, without %d, spec %d" % [n, U3[j], on.x, off.x, want])
			if ex == NEVER and on.y != off.y:
				bad.append("#%d u=%s: the exit fired at %d (full run %d)" % [n, U3[j], on.y, off.y])
			if ex != NEVER and (on.y != ex or off.y != Forecast.HORIZON_STEPS):
				bad.append("#%d u=%s: exit at %d, spec %d (full run %d)" % [n, U3[j], on.y, ex, off.y])
			if Forecast.reference_at_peak_s(after) != on.x:
				bad.append("#%d u=%s: reference_at_peak_s() is the run with the exit" % [n, U3[j]])
	check(bad.is_empty(), "%d differences from spec §23.10:\n    %s" % [bad.size(), "\n    ".join(bad)])
	var moldy: StarterState = st["MATURE"].copy()
	moldy.moldy = true
	check_eq([Forecast.reference_at_peak_run(moldy, true), Forecast.reference_at_peak_run(moldy, false)],
		[Vector2i(-1, 0), Vector2i(-1, 0)], "#17 moldy: -1 before the loop")


func test_the_pinned_bounds() -> void:
	var start: StarterState = at_temp(SimFixtures.mature(), 22.0)
	var floor_rise: float = Forecast.AT_PEAK_RISE_MIN - Forecast.EXIT_MARGIN
	var crumb: StarterState = _after(start, 50.0, {W: 100.0}, 0.0, 0.5)
	check_eq(Forecast.early_exit_bounds(crumb), PackedFloat64Array([0.0, 0.0]), "#1 the crumb: C = K = 0")
	var a3: StarterState = _after(start, 50.0, {W: 100.0}, 13.0, 0.5)
	var ck3: PackedFloat64Array = Forecast.early_exit_bounds(a3)
	var b3: PackedFloat64Array = Forecast.rise_bounds(a3, ck3[0], ck3[1])
	check_close(ck3[0], 0.3949, 0.0, BOUND_TOL, "#3 C")
	check_close(ck3[1], 0.0118, 0.0, BOUND_TOL, "#3 K")
	check_close(b3[0], 1.3159, 0.0, BOUND_TOL, "#3 Phi 1.3159")
	check_close(b3[1], 1.1338, 0.0, BOUND_TOL, "#3 M 1.1338")
	check(b3[0] > floor_rise and b3[1] <= floor_rise, "#3 exits by M only")
	var a4: StarterState = _after(start, 150.0, {W: 2.0}, 2.0, 0.5)
	var ck4: PackedFloat64Array = Forecast.early_exit_bounds(a4)
	var b4: PackedFloat64Array = Forecast.rise_bounds(a4, ck4[0], ck4[1])
	check_close(b4[0], 1.0731, 0.0, BOUND_TOL, "#4 Phi 1.0731")
	check_close(b4[1], 5.41, 0.0, 0.01, "#4 M 5.41")
	check(b4[0] <= floor_rise and b4[1] > floor_rise, "#4 exits by Phi only")
	var a8: StarterState = _after(start, 20.0, {W: 20.0}, 160.0, 0.5)
	var ck8: PackedFloat64Array = Forecast.early_exit_bounds(a8)
	var b8: PackedFloat64Array = Forecast.rise_bounds(a8, ck8[0], ck8[1])
	check_close(ck8[0], 0.0759, 0.0, BOUND_TOL, "#8 C")
	check_close(b8[0], 1.0506, 0.0, BOUND_TOL, "#8 Phi 1.0506")
	check_close(b8[1], 1.546, 0.0, 0.001, "#8 M 1.546")
	var a12: StarterState = _after(start, 50.0, {W: 50.0}, 50.0, 0.5)
	var ck12: PackedFloat64Array = Forecast.early_exit_bounds(a12)
	check_close(Forecast.rise_bounds(a12, ck12[0], ck12[1])[0], 2.875, 0.0, 0.001, "#12 Phi 2.875: never fires")
