extends SimVectorCase
## Phase 8 wave 2, the sim side (D-128, D-131). The side layer's side_density and side_size from art §25.8.6's
## rise path on side mask v2, and the result card's spill forecast (mechanics §17.1; the coordinator's wave 1
## ruling 5: mass_g after the feed less BRIM_G / peak_rise_max, shown at 5 g or more). Owner: T1.

const W: StringName = &"white_bread"
const SIDE_JSON: String = "res://art/textures/side_mask_v2_coverage.json"
## Art §25.8.6's published rows: rise, side_density, side_size.
const ART_ROWS: Array = [
	[1.0, 0.150, 0.000], [1.2, 0.263, 0.661], [1.4, 0.377, 0.764], [1.7, 0.547, 0.844],
	[2.0, 0.717, 0.866], [2.3, 0.887, 0.880], [2.6, 1.000, 0.924], [3.0, 1.000, 0.973],
]


static func _start() -> StarterState:
	return at_temp(SimFixtures.mature(), 22.0)


static func _feed(kept: float, flour: float, water: float) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	a.flour_g = {W: flour}
	a.water_g = water
	return a


static func _with_mass(mass: float) -> StarterState:
	var s: StarterState = _start()
	s.mass_g = mass
	return s


static func _preview(s: StarterState, env: EnvironmentState, feed: FeedAction) -> FeedPreview:
	var p := FeedPreview.new()
	p.action = feed
	p.wait_for_forecast(s, env, feed, s.sim_time_unix, 0, false)
	return p


# ------------------------------------------------------------------ the side layer (art §25.8.6)
func test_side_layer_follows_arts_rise_table() -> void:
	for row: Array in ART_ROWS:
		var rise: float = row[0]
		check_close(VisualMapper.side_density_of(rise), row[1], 0.0, 0.0005, "side_density at rise %s" % rise)
		check_close(VisualMapper.side_size_of(rise), row[2], 0.0, 1e-9, "side_size at rise %s" % rise)
	check_close(VisualMapper.side_size_of(1.25), (0.661 + 0.742) / 2.0, 0.0, 1e-9, "linear between rows")
	check_eq([VisualMapper.side_size_of(0.8), VisualMapper.side_size_of(3.4)], [0.0, 0.973], "clamped to the table")
	check_eq([VisualMapper.side_density_of(0.8), VisualMapper.side_density_of(3.4)], [0.15, 1.0],
		"density clamped below 1.0 and above 2.5")


## The copy against art's JSON. The JSON is art's (art/textures/, on phase-8-share-refresh since art's wave 1); this
## branch was cut before that merge, so here the published rows above stand in until the merge brings the file.
func test_side_table_is_a_copy_of_arts_json() -> void:
	check_eq(VisualMapper.SIDE_SIZE_BY_RISE.size(), 21, "one row per 0.1 from rise 1.0 to 3.0")
	if not FileAccess.file_exists(SIDE_JSON):
		for row: Array in ART_ROWS:
			var i: int = roundi((float(row[0]) - 1.0) / VisualMapper.SIDE_RISE_STEP)
			check_eq(VisualMapper.SIDE_SIZE_BY_RISE[i], row[2], "row %d is art's published size" % i)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SIDE_JSON))
	check(parsed is Dictionary, "art's JSON parses")
	if not parsed is Dictionary:
		return
	var doc: Dictionary = parsed
	var table: Dictionary = doc.get("rise_table", {})
	var rows: Array = table.get("rows", [])
	check_eq(rows.size(), VisualMapper.SIDE_SIZE_BY_RISE.size(), "same row count as the JSON")
	for i: int in mini(rows.size(), VisualMapper.SIDE_SIZE_BY_RISE.size()):
		var row: Dictionary = rows[i]
		var rise: float = DictReader.float_of(row.get("rise", 0.0))
		check_close(rise, 1.0 + VisualMapper.SIDE_RISE_STEP * i, 0.0, 1e-9, "row %d's rise" % i)
		check_eq(VisualMapper.SIDE_SIZE_BY_RISE[i], DictReader.float_of(row.get("bubble_size", -1.0)),
			"row %d's size is the JSON's" % i)
		check_close(VisualMapper.side_density_of(rise), DictReader.float_of(row.get("bubble_density", -1.0)), 0.0,
			0.0005, "row %d's density is the JSON's" % i)


func test_side_rise_keeps_a_little_of_the_peak() -> void:
	for row: Array in [[1.9, 2.3, 2.1], [1.5, 3.0, 1.7], [2.0, 2.0, 2.0], [1.4, 1.0, 1.4], [3.0, 3.5, 3.0]]:
		var s: StarterState = _start()
		s.rise = row[0]
		s.peak_rise = row[1]
		check_close(VisualMapper.side_rise_of(s), row[2], 0.0, 1e-9,
			"rise %s, peak %s reads %s" % [row[0], row[1], row[2]])
	var collapsing: StarterState = _start()
	collapsing.rise = 1.9
	collapsing.peak_rise = 2.3
	check_close(VisualMapper.side_density_of(VisualMapper.side_rise_of(collapsing)), 0.773, 0.0, 0.0005,
		"art's collapsing example reads the rise 2.1 row")


func test_from_state_sets_the_side_layer() -> void:
	var env: EnvironmentState = counter()
	var s: StarterState = advance(fed(_start()), 5.0, env)
	var v: VisualParams = VisualMapper.from_state(s, env)
	var rise_eff: float = VisualMapper.side_rise_of(s)
	check(s.flour_mix.get(W, 0.0) == 1.0 and v.crumb == 0.0 and v.liquid == 0.0, "white bread, no crumb, no liquid")
	check_close(v.side_density, VisualMapper.side_density_of(rise_eff), 0.0, 1e-12, "side_density from the rise")
	check_close(v.side_size, VisualMapper.side_size_of(rise_eff), 0.0, 1e-12, "side_size from the table")
	check(v.side_density > 0.15 and v.side_size > 0.5, "a risen starter shows pockets on the side")
	var rye: StarterState = s.copy()
	rye.flour_mix = {&"rye": 1.0}
	check_close(VisualMapper.from_state(rye, env).side_size,
		VisualMapper.side_size_of(rise_eff) * SimCatalog.SIZE_K[&"rye"], 0.0, 1e-9, "today's flour factor on the size")
	var moldy: StarterState = s.copy()
	moldy.moldy = true
	check_eq(VisualMapper.from_state(moldy, env).side_density, 0.0, "no pockets drawn while moldy, as bubble_density")
	var empty: VisualParams = VisualMapper.empty_jar(env)
	check_eq([empty.side_density, empty.side_size], [0.0, 0.0], "the empty jar shows none")
	check(VisualParams.UNIFORMS.has(&"side_density") and VisualParams.UNIFORMS.has(&"side_size")
		and not VisualParams.PENDING_FIELDS.has(&"side_density"), "both are uniforms since T2's side layer (wave 3)")
	var c: VisualParams = v.copy()
	check_eq([c.side_density, c.side_size], [v.side_density, v.side_size], "copy() carries them")
	var d: Dictionary = v.to_dict()
	check_eq([d.get("side_density"), d.get("side_size")], [v.side_density, v.side_size], "to_dict() carries them")


# ------------------------------------------------------------------ the spill forecast (mechanics §17.1)
func test_a_brim_full_feed_forecasts_its_spill() -> void:
	var env: EnvironmentState = counter()
	var k3: float = SimConstants.BRIM_G / 3.0
	var s: StarterState = _with_mass(SimConstants.BRIM_G)
	var feed: FeedAction = _feed(k3, k3, k3)
	var f: PeakForecast = Forecast.peak_window(s, env, feed)
	check(f.has_window, "a window")
	check_close(f.mass_g, SimConstants.BRIM_G, 0.0, 1e-9, "the forecast starts from the fed mass")
	check_close(f.spill_g(), f.mass_g - SimConstants.BRIM_G / f.peak_rise_max, 0.0, 1e-9,
		"mass after the feed less BRIM_G / peak_rise_max")
	check(f.spill_g() > 400.0, "about 420 g runs down the outside (V38.1's 24 h overflow is 417 to 422 g): %.1f"
		% f.spill_g())
	var run: StarterState = advance(_feed_state(s, feed), 48.0, env)
	check(f.spill_g() >= Sim.overflow_g(run) - 1e-9, "the higher run spills at least the u 0.5 run's %.2f g"
		% Sim.overflow_g(run))
	var p: FeedPreview = _preview(s, env, feed)
	check_close(p.spill_forecast_g, f.spill_g(), 0.0, 1e-9, "the preview reads the same forecast")
	check_eq(p.spill_forecast_key, FeedPreview.SPILL_FORECAST_KEY, "the result card's line")
	check_eq(FeedPreview.SPILL_FORECAST_KEY, &"RESULT_SPILL_FORECAST", "game-copy's key")


func test_a_small_feed_forecasts_no_spill() -> void:
	var env: EnvironmentState = counter()
	var p: FeedPreview = _preview(_start(), env, _feed(50.0, 100.0, 100.0))
	check(p.forecast.has_window, "a window")
	check_eq([p.spill_forecast_g, p.spill_forecast_key], [0.0, &""], "50 + 100 + 100 g fits: no line")


func test_the_line_starts_at_5_g() -> void:
	var env: EnvironmentState = counter()
	var near: StarterState = _with_mass(400.0)
	var below: int = 0
	var above: int = 0
	for total: int in range(330, 400, 2):
		var third: float = float(total) / 3.0
		var p: FeedPreview = _preview(near, env, _feed(third, third, third))
		var g: float = p.spill_forecast_g
		check_eq(p.spill_forecast_key, FeedPreview.SPILL_FORECAST_KEY if g >= SimConstants.SPILL_LINE_G else &"",
			"1:1:1 of %d g spills %.3f g" % [total, g])
		if g > 0.0 and g < SimConstants.SPILL_LINE_G:
			below += 1
		elif g >= SimConstants.SPILL_LINE_G:
			above += 1
	check(below > 0 and above > 0, "the scan crosses the line (%d smears under 5 g, %d at or over)" % [below, above])


func test_no_forecast_no_spill_line() -> void:
	var k3: float = SimConstants.BRIM_G / 3.0
	var moldy: StarterState = _with_mass(SimConstants.BRIM_G)
	moldy.moldy = true
	var p: FeedPreview = _preview(moldy, counter(), _feed(k3, k3, k3))
	check(not p.forecast.has_window, "no window while moldy")
	check_eq([p.spill_forecast_g, p.spill_forecast_key], [0.0, &""], "no line where the card has no forecast")
	check_eq(PeakForecast.new().spill_g(), 0.0, "an empty forecast spills nothing")
	# In the fridge the brim-full jar still rises over the top (V38.8). The line follows the card's forecast line.
	var cold: FeedPreview = _preview(_with_mass(SimConstants.BRIM_G), fridge(), _feed(k3, k3, k3))
	check(cold.spill_forecast_g >= SimConstants.SPILL_LINE_G, "the fridge forecast spills %.1f g"
		% cold.spill_forecast_g)
	check_eq(cold.spill_forecast_key, FeedPreview.SPILL_FORECAST_KEY if cold.window_key != &"" else &"",
		"shown only with the forecast line (window_key %s)" % cold.window_key)


static func _feed_state(s: StarterState, feed: FeedAction) -> StarterState:
	var c: StarterState = s.copy()
	Sim.feed(c, feed.kept_g, feed.flour_g, feed.water_g, 0.5, false)
	return c


func test_forward_run_counts_its_steps() -> void:
	var s: StarterState = _start()
	var now: int = s.sim_time_unix
	var run: ForwardRun = ForwardRun.run(s, counter(), PackedInt64Array([now + 3600, now + 7200]), now, 0)
	check_eq(run.steps, roundi(7200.0 / SimConstants.DT_S), "two hours of steps, once")
	check_eq(ForwardRun.new().steps, 0, "a fake has none")


# ------------------------------------------------------------------ the smear's drying (art §25.8.1, T2's ask)
func test_the_smear_dries_from_7_to_12_hours_after_the_feed() -> void:
	var env: EnvironmentState = counter()
	var s: StarterState = fed(_start())
	for row: Array in [[0.0, 0.0], [6.0, 0.0], [7.0, 0.0], [9.5, 0.5], [12.0, 1.0], [30.0, 1.0]]:
		s.since_feed_s = float(row[0]) * 3600.0
		check_close(VisualMapper.spill_dry_of(s), float(row[1]), 0.0, 1e-9, "spill_dry at %s h" % row[0])
	check_close(VisualMapper.spill_dry_of(s), smoothstep(7.0 * 3600.0, 12.0 * 3600.0, s.since_feed_s), 0.0, 1e-12,
		"Godot's smoothstep(from, to, x)")
	var later: StarterState = advance(fed(_start()), 10.0, env)
	var v: VisualParams = VisualMapper.from_state(later, env)
	check_close(v.spill_dry, VisualMapper.spill_dry_of(later), 0.0, 1e-12, "from_state sets it from since_feed_s")
	check(v.spill_dry > 0.5 and v.spill_dry < 1.0, "10 h after a feed: mostly dry")
	check(VisualParams.UNIFORMS.has(&"spill_dry") and VisualParams.UNIFORMS.has(&"spill_g")
		and not VisualParams.PENDING_FIELDS.has(&"spill_dry"), "a uniform with spill_g since T2's smear (wave 3)")
	check_eq(v.copy().spill_dry, v.spill_dry, "copy() carries it")
	check_eq(v.to_dict().get("spill_dry"), v.spill_dry, "to_dict() carries it")
	check_eq(VisualMapper.empty_jar(env).spill_dry, 0.0, "the empty jar: 0")
