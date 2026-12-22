extends SliceCase
## QA, Phase 6A (test-plan AC-38.1, 38.2, 38.5 to 38.8; D-086, D-090, D-091): the info line's readings as the
## Session publishes them in StarterSnapshot, on a real Session with a FakeClock and real saves. The HUD's
## text is checked against the same snapshot by the layout matrix and test_ac38_info_line.gd; this file
## checks that the snapshot itself is the sim's truth:
##   - temperature_c is the place's set temperature (env.temperature_c), never the starter's own temp_c
##   - mass_g is state.mass_g
##   - day_number is the local calendar day, 1 on the adoption day, turning at local midnight
##   - temperature_trend equals StarterSnapshot.trend_of(state.temp_c, env.temperature_c) at every minute,
##     with V24's settle times (spec v1.2 §18)

const PLACES: Array[Array] = [
	[&"counter", NAN], [&"warm_spot", NAN], [&"window_sill", NAN], [&"fridge", NAN],
	[&"proofing_box", 24.0], [&"proofing_box", 27.0], [&"proofing_box", 30.0],
]
## V24 (spec v1.2 §18): each settle time is ±0.05 h.
const SETTLE_TOL_H: float = 0.05


func _ready_6a() -> bool:
	return ready_for_integration() and require(&"p6a_readings")


## AC-38.1, AC-38.2: at every place the snapshot's readings are the sim's own values.
func test_ac38_1_2_readings_are_the_sims_values_at_every_place() -> void:
	if not _ready_6a():
		return
	var h: SliceHarness = mature_phone("readings_places")
	var saw_lag: bool = false
	for place: Array in PLACES:
		var id: StringName = place[0]
		var r: ActionResult = h.apply(SetEnvironmentAction.to_location(id, float(place[1])))
		if not check(r != null and r.ok, "%s accepted" % id):
			continue
		for sample: int in 3:
			_check_readings(h, "%s %s +%d min" % [id, str(place[1]), sample * 20])
			var snap: StarterSnapshot = h.session.get_snapshot()
			saw_lag = saw_lag or absf(h.session.get_starter().temp_c - snap.temperature_c) > 0.5
			h.play(20 * MIN)
	var fridge: StarterSnapshot = null
	h.apply(SetEnvironmentAction.to_location(&"fridge"))
	fridge = h.session.get_snapshot()
	check_eq(fridge.temperature_c, 4.0, "the fridge reads 4 °C, never the kitchen's 22 (D-086)")
	check(saw_lag, "some sample had the starter's temp_c away from the place, so the test could tell them apart")


## AC-38.5 (BT-19): Day N counts local calendar days, Day 1 on the adoption day, at three UTC offsets.
func test_ac38_5_day_n_turns_at_local_midnight() -> void:
	if not _ready_6a():
		return
	for offset: int in [0, 2 * HOUR, -5 * HOUR]:
		# T0 is 00:00 UTC, so local 00:00 of T0's local day is T0 - offset.
		var local_midnight: int = T0 - offset
		var tag: String = "UTC%+d" % (offset / HOUR)
		# Adopted at 21:00 local.
		var h: SliceHarness = _adopted_at(local_midnight + 21 * HOUR, offset, "day_n_2100_" + str(offset))
		check_eq(h.session.get_snapshot().day_number, 1, "%s: Day 1 at the adoption, never 0" % tag)
		check_eq(h.session.get_snapshot().age_days, 0, "%s: age_days 0 at the adoption" % tag)
		h.play(3 * HOUR - 2 * MIN)
		check_eq(h.session.get_snapshot().day_number, 1, "%s: still Day 1 at 23:58" % tag)
		h.play(MIN)
		check_eq(h.session.get_snapshot().day_number, 1, "%s: still Day 1 at 23:59" % tag)
		h.play(MIN)
		check_eq(h.session.get_snapshot().day_number, 2, "%s: Day 2 on the first snapshot at 00:00" % tag)
		check_eq(h.session.get_snapshot().age_days, 0, "%s: age_days still 0 three hours in" % tag)
		h.play(24 * HOUR)
		check_eq(h.session.get_snapshot().day_number, 3, "%s: Day 3 at the next midnight, with no action" % tag)
		# Adopted at 23:59:30 local: the grid puts sim_time 30 s before born_unix; both clamp, Day 1, then 2.
		var late: SliceHarness = _adopted_at(local_midnight + 24 * HOUR - 30, offset, "day_n_2359_" + str(offset))
		check_eq(late.session.get_snapshot().day_number, 1, "%s: adopted 23:59:30, Day 1" % tag)
		check_eq(late.session.get_snapshot().age_days, 0, "%s: adopted 23:59:30, age 0, not -1" % tag)
		late.play(2 * MIN)
		check_eq(late.session.get_snapshot().day_number, 2, "%s: adopted 23:59:30, Day 2 by 00:01" % tag)


## AC-38.6 (OD-58): Day N runs on the sim clock. A clock set back up to 6 h is held (CLK-03), so the day never
## drops. Past 6 h the sim re-anchors to the new clock (CLK-16, TimePolicy), so Day N reads the new clock's
## calendar day: lower by the local midnights crossed, never below Day 1, age_days never below 0. A month
## away reads the true calendar day.
func test_ac38_6_day_n_on_the_sim_clock() -> void:
	if not _ready_6a():
		return
	# Held: T0 is 00:00 UTC, so 3 h back is yesterday's 21:00 on the wall clock, but the sim stays at T0.
	var held: SliceHarness = mature_phone("day_n_held")
	var d0: int = held.session.get_snapshot().day_number
	check_eq(d0, 31, "MATURE seeded 30 days ago reads Day 31")
	var r: CatchUpResult = held.resume_at(T0 - 3 * HOUR)
	check(not r.reanchored, "3 h back is held, not re-anchored")
	check_eq(held.session.get_snapshot().day_number, d0, "3 h back across midnight: the day doesn't drop")
	held.play(10 * MIN)
	check_eq(held.session.get_snapshot().day_number, d0, "3 h back, then 10 min: the day doesn't drop")
	# Re-anchored across midnight: one day lower, and back up at the next midnight.
	var back: SliceHarness = mature_phone("day_n_reanchor")
	r = back.resume_at(T0 - 8 * HOUR)
	check(r.reanchored, "8 h back re-anchors")
	_check_readings(back, "8 h back")
	check_eq(back.session.get_snapshot().day_number, d0 - 1, "8 h back across one midnight: Day %d" % (d0 - 1))
	back.play(8 * HOUR)
	check_eq(back.session.get_snapshot().day_number, d0, "8 h later the day is back to %d" % d0)
	# Re-anchored within one local day: no change.
	var same: SliceHarness = phone("day_n_same_day", T0 + 20 * HOUR)
	check_eq(same.seed_save(SliceHarness.mature()), OK, "seed written")
	same.launch()
	var d_same: int = same.session.get_snapshot().day_number
	r = same.resume_at(T0 + 12 * HOUR)
	check(r.reanchored, "8 h back (20:00 to 12:00) re-anchors")
	check_eq(same.session.get_snapshot().day_number, d_same, "8 h back within one local day: no change")
	# Set back past the adoption: Day 1 and age 0, never 0 or negative.
	var born: int = T0 + 10 * HOUR
	var early: SliceHarness = _adopted_at(born, 0, "day_n_before_born")
	r = early.resume_at(born - 3 * DAY)
	check(r.reanchored, "3 days back re-anchors")
	check_eq(early.session.get_snapshot().day_number, 1, "3 days back past the adoption: Day 1, never 0 or negative")
	check_eq(early.session.get_snapshot().age_days, 0, "3 days back past the adoption: age 0, never negative")
	_check_readings(early, "3 days back past the adoption")
	early.play(HOUR)
	check_eq(early.session.get_snapshot().day_number, 1, "an hour later: still Day 1")
	# A month away.
	var away: SliceHarness = mature_phone("day_n_month")
	away.reopen_at(T0 + 30 * DAY)
	var s: StarterState = away.session.get_starter()
	var snap: StarterSnapshot = away.session.get_snapshot()
	check_eq(s.sim_time_unix, Sim.grid(away.clock.now_unix()), "30 days away: the capped catch-up ends at now")
	check_eq(snap.day_number, d0 + 30, "30 days away: the true calendar day, Day %d" % (d0 + 30))
	@warning_ignore("integer_division")
	check_eq(snap.age_days, (s.sim_time_unix - s.born_unix) / DAY, "30 days away: age_days agrees")
	_check_readings(away, "30 days away")


## AC-38.7 (OD-58): any offset change moves Day N by at most 1, and Day N is always the calendar count in the
## current zone. The documented case: adopted 23:30, read 00:30 (Day 2), then 1 h west reads Day 1.
func test_ac38_7_an_offset_change_moves_the_day_by_at_most_one() -> void:
	if not _ready_6a():
		return
	var h: SliceHarness = _adopted_at(T0 - 30 * MIN, 0, "day_n_zone")
	h.play(HOUR)
	check_eq(h.session.get_snapshot().day_number, 2, "adopted 23:30, read 00:30: Day 2")
	var base: int = h.session.get_snapshot().day_number
	for hours: int in range(-12, 15):
		h.clock.set_offset(hours * HOUR)
		h.play(MIN)
		var s: StarterState = h.session.get_starter()
		var got: int = h.session.get_snapshot().day_number
		var want: int = maxi(LocalDay.day_index(s.sim_time_unix, hours * HOUR) - LocalDay.day_index(s.born_unix,
			hours * HOUR) + 1, 1)
		check_eq(got, want, "offset %+d h: the calendar count in the new zone" % hours)
		check(absi(got - base) <= 1, "offset %+d h: Day %d is within 1 of Day %d" % [hours, got, base])
	h.clock.set_offset(-HOUR)
	h.play(MIN)
	check_eq(h.session.get_snapshot().day_number, 1, "1 h west at 00:31: Day 1 again (OD-58, documented)")


## AC-38.8 (D-091, spec §21.2, V24): the trend at every minute, and its settle times. Each case starts like
## V24: MATURE with temp_c set to the old place's temperature, moved at t = 0.
func test_ac38_8_trend_follows_the_starter_every_minute() -> void:
	if not _ready_6a():
		return
	_settle_case("fridge_to_counter", &"fridge", NAN, &"counter", NAN, &"warming", 3.30)
	_settle_case("counter_to_fridge", &"counter", NAN, &"fridge", NAN, &"cooling", 3.30)
	_settle_case("counter_to_warm", &"counter", NAN, &"warm_spot", NAN, &"warming", 1.05)
	_settle_case("counter_to_sill", &"counter", NAN, &"window_sill", NAN, &"cooling", 1.05)
	_settle_case("counter_to_box_30", &"counter", NAN, &"proofing_box", 30.0, &"warming", 2.08)
	# The dial from a starter at exactly 24.0 °C: a 2 °C gap is steady (strict >), a 3 °C gap trends.
	_settle_case("dial_24_26_exact", &"proofing_box", 24.0, &"proofing_box", 26.0, &"steady", 0.0)
	_settle_case("dial_24_27_exact", &"proofing_box", 24.0, &"proofing_box", 27.0, &"warming", -1.0)


## QA-P6-14: temp_c only approaches the place (spec §14.2), so after 12 h at 24 °C it sits a hair under 24, and
## a dial to 26 reads `warming` at the move. It must be steady by the first tick and stay steady.
func test_ac38_8b_a_settled_starter_dialed_up_2c_flips_back_within_a_tick() -> void:
	if not _ready_6a():
		return
	var h: SliceHarness = _at_place("trend_dial_settled", &"counter", NAN)
	h.apply(SetEnvironmentAction.to_location(&"proofing_box", 24.0))
	h.play(12 * HOUR)
	var gap_before: float = 24.0 - h.session.get_starter().temp_c
	print("[trend] after 12 h at 24 °C the starter is %.6f °C under the box" % gap_before)
	check(gap_before > 0.0 and gap_before < 0.01, "after 12 h at 24 °C: within 0.01 °C, but not exactly 24")
	h.apply(SetEnvironmentAction.to_location(&"proofing_box", 26.0))
	var at_move: StringName = h.session.get_snapshot().temperature_trend
	print("[trend] dial 24 to 26 on a settled starter reads %s at the move" % at_move)
	check_eq(at_move, StarterSnapshot.trend_of(h.session.get_starter().temp_c, 26.0), "at the move: trend_of()")
	for minute: int in range(1, 121):
		h.play(MIN)
		if h.session.get_snapshot().temperature_trend != &"steady":
			fail("dial 24 to 26 on a settled starter: %s at minute %d" % [h.session.get_snapshot().temperature_trend,
				minute])
			return
	check(true, "steady from the first tick through 2 h")


# ------------------------------------------------------------------ helpers

## A MATURE phone at `place` (dial `temp`, NAN for the preset) with temp_c exactly the place's (V24's setup).
func _at_place(label: String, place: StringName, temp: float) -> SliceHarness:
	var h: SliceHarness = phone(label)
	var env: EnvironmentState = EnvironmentState.at_location(place)
	if not is_nan(temp):
		env.temperature_c = temp
	var s: StarterState = SliceHarness.mature()
	s.temp_c = env.temperature_c
	check_eq(h.seed_save(s, env), OK, label + ": seed save written")
	h.launch()
	return h


## A phone whose starter was adopted at `born` (local offset `offset`), launched at that moment.
func _adopted_at(born: int, offset: int, label: String) -> SliceHarness:
	var h: SliceHarness = phone(label, born, offset)
	var s: StarterState = SliceHarness.mature()
	s.born_unix = born
	check_eq(h.seed_save(s), OK, label + ": seed save written")
	h.launch()
	return h


func _check_readings(h: SliceHarness, where: String) -> void:
	var snap: StarterSnapshot = h.session.get_snapshot()
	var s: StarterState = h.session.get_starter()
	var env: EnvironmentState = h.session.get_environment()
	var off: int = h.clock.local_utc_offset_s()
	check_eq(snap.location, env.location, where + ": location")
	check_eq(snap.temperature_c, env.temperature_c, where + ": temperature_c is the place's, not temp_c %.2f" % s.temp_c)
	check_eq(snap.mass_g, s.mass_g, where + ": mass_g")
	var want_day: int = maxi(LocalDay.day_index(s.sim_time_unix, off) - LocalDay.day_index(s.born_unix, off) + 1, 1)
	check_eq(snap.day_number, want_day, where + ": day_number")
	@warning_ignore("integer_division")
	check_eq(snap.age_days, maxi(s.sim_time_unix - s.born_unix, 0) / DAY, where + ": age_days")
	check_eq(snap.temperature_trend, StarterSnapshot.trend_of(s.temp_c, env.temperature_c), where + ": trend")


## V24's setup: MATURE with temp_c at the `from` place, launched there, then moved to `to` and sampled every
## minute for 6 h. `expect` is the trend right after the move. `settle_h` > 0: it reads steady from that many
## hours (±SETTLE_TOL_H) and stays steady; 0: never trends; < 0: trends, no time checked.
func _settle_case(label: String, from: StringName, from_t: float, to: StringName, to_t: float, expect: StringName,
		settle_h: float) -> void:
	var h: SliceHarness = _at_place("trend_" + label, from, from_t)
	check_eq(h.session.get_snapshot().temperature_trend, &"steady", label + ": steady at the start")
	var r: ActionResult = h.apply(SetEnvironmentAction.to_location(to, to_t))
	if not check(r != null and r.ok, label + ": the move is accepted"):
		return
	check_eq(h.session.get_snapshot().temperature_trend, expect, label + ": the trend right after the move")
	var flipped_at: int = -1
	var mismatches: int = 0
	var place_t: float = h.session.get_environment().temperature_c
	for minute: int in range(1, 6 * 60 + 1):
		h.play(MIN)
		var snap: StarterSnapshot = h.session.get_snapshot()
		var s: StarterState = h.session.get_starter()
		if snap.temperature_trend != StarterSnapshot.trend_of(s.temp_c, h.session.get_environment().temperature_c):
			mismatches += 1
		if snap.temperature_c != place_t:
			mismatches += 1
		if flipped_at < 0 and snap.temperature_trend == &"steady":
			flipped_at = minute
		elif flipped_at >= 0 and snap.temperature_trend != &"steady":
			fail("%s: the trend came back at minute %d after settling at %d" % [label, minute, flipped_at])
			return
	check_eq(mismatches, 0, label + ": every minute, trend == trend_of() and temperature_c is the place's")
	if settle_h > 0.0:
		var got_h: float = float(flipped_at) / 60.0
		check_between(got_h, settle_h - SETTLE_TOL_H, settle_h + SETTLE_TOL_H,
			"%s: steady after %.2f h (V24: %.2f ± %.2f)" % [label, got_h, settle_h, SETTLE_TOL_H])
	elif settle_h == 0.0:
		check_eq(flipped_at, 1, label + ": never trends")
