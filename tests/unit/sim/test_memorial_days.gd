extends TestCase
## AC-27.5's `{days}` (MEMORIAL_CAUSE_UNFED, narrative §9.3): whole days at 11 C or warmer from the last feed
## to mold, as PlayerHistory.warm_unfed_s counts them through CatchUp. Every new-starter preset, fed once or
## never, at the warmest place in play (the proofing box at 30 C), where mold comes soonest. Owner: T1.
##
## Measured (2026-11-28, every preset at counter, warm_spot, window_sill and the proofing box at 26 and 30 C):
## a starter fed at least once never goes under 6, and the 30 C proofing box is the lowest in every group.
## M.'s spare (`first_restart`) left unfed is the exception: it comes out of the fridge with some mold risk
## already, so it reaches 5 at the warm spot and 4 in a 30 C proofing box. The plural ("days") still holds.

const T0: int = 1795651200
const DAY: int = 86400
## [place, proofing box temperature or NAN].
const WARMEST: Array = [&"proofing_box", 30.0]
const PRESETS: Array[StringName] = [&"new_game", &"first_restart", &"restart"]


## {days} for `preset` adopted at T0 in `place`, fed 1:1:1 once at adoption or never. -1 if no mold in 12 days
## (the slowest here molds at about 9.2 days).
static func _days(preset: StringName, place: Array, fed: bool) -> int:
	var s: StarterState = StarterPresets.make(preset, T0)
	var env: EnvironmentState = SetEnvironmentAction.to_location(place[0], place[1]).env.copy()
	var h := PlayerHistory.new()
	if fed:
		var feed: FeedAction = FeedAction.from_ratio(1.0, 1.0, &"white_bread")
		feed.at_unix = T0
		var before: StarterState = s.copy()
		var d_before: DerivedState = StateDeriver.derive(s, env)
		Sim.feed(s, feed.kept_g, feed.flour_g, feed.water_g, 0.5, false)
		h.record_action(feed, before, d_before, env, s, 0)
	var ledger := EventLedger.new()
	var catalog: SimCatalog = SimCatalog.builtin()
	for day: int in range(1, 13):
		CatchUp.run_with_rules(s, env, h, ledger, catalog, T0 + day * DAY, 0, false, [])
		if s.moldy:
			break
	if not s.moldy:
		return -1
	@warning_ignore("integer_division")
	return h.warm_unfed_s / DAY


func test_a_fed_starter_always_gets_at_least_6_days() -> void:
	if not require(&"p4_contracts"):
		return
	for preset: StringName in PRESETS:
		var days: int = _days(preset, WARMEST, true)
		check(days >= 6, "%s fed once, proofing box at 30 C: {days} %d" % [preset, days])


func test_an_unfed_starter_still_reads_as_plural_days() -> void:
	if not require(&"p4_contracts"):
		return
	var lowest: int = 99
	for preset: StringName in PRESETS:
		var days: int = _days(preset, WARMEST, false)
		check(days >= 2, "%s never fed, proofing box at 30 C: {days} %d, plural" % [preset, days])
		lowest = mini(lowest, days)
	# The spare left unfed in a 30 C proofing box (see the header).
	check_eq(lowest, 4, "the lowest {days} in play")
	check_eq(_days(&"new_game", [&"counter", NAN], false), 8, "the new game at the counter, never fed (V9 path)")
