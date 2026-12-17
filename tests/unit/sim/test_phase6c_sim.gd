extends TestCase
## Phase 6C on the pure sim side (D-088, D-094, D-107, D-109; architecture §16; data-models §4.2): the hand feed's
## journal match (FeedAmounts.matches_any). Owner: T1.


func _feed(kept: float, flour: float, water: float, flour_id: StringName = &"white_bread") -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	a.flour_g = {flour_id: flour}
	a.water_g = water
	return a


# ------------------------------------------------------------------ the journal and "Last time" match (§15.6)
func test_matches_any_is_within_a_gram_of_an_amount_at_any_hydration() -> void:
	var t: FeedAmounts = FeedAmounts.builtin()
	# Every amount at every preset and flour matches itself, and so do its whole-gram roundings (D-109).
	for id: StringName in t.ids():
		for flour: StringName in SimConstants.FLOUR_IDS:
			for h: StringName in FeedPlanner.HYDRATION_IDS:
				var a: FeedAction = t.action(id, flour, FeedPlanner.HYDRATION_PRESETS[h])
				check(t.matches_any(a), "%s %s %s matches" % [id, flour, h])
				var whole: FeedAction = _feed(roundf(a.kept_g), roundf(a.flour_total_g()), roundf(a.water_g), flour)
				check(t.matches_any(whole), "%s %s %s in whole grams matches" % [id, flour, h])
	# 1 g off on any one of keep, flour and water still matches; just over 1 g doesn't.
	check(t.matches_any(_feed(51.0, 49.0, 51.0)), "light, 1 g off on each")
	check(not t.matches_any(_feed(51.5, 50.0, 50.0)), "keep 1.5 g off")
	check(not t.matches_any(_feed(50.0, 51.5, 50.0)), "flour 1.5 g off")
	check(not t.matches_any(_feed(50.0, 50.0, 48.5)), "water 1.5 g off")
	check(t.matches_any(_feed(58.0, 58.0, 35.0)), "light at 60% as the scale shows it (34.8 to 35)")
	check(t.matches_any(_feed(27.0, 54.0, 68.0)), "medium at 125% (67.5 to 68)")
	# Hand feeds that match no amount get the grams line and the "Last time" row (mechanics §15.6, §15.7).
	for g: Array in [[5.0, 97.0, 98.0], [25.0, 13.0, 12.0], [66.0, 67.0, 67.0], [16.0, 17.0, 17.0], [20.0, 90.0, 90.0]]:
		check(not t.matches_any(_feed(g[0], g[1], g[2])), "%d + %d + %d g matches nothing" % [g[0], g[1], g[2]])
	# The flour type and a two-flour mix don't matter, only the grams.
	var mix := FeedAction.new()
	mix.kept_g = 30.0
	mix.flour_g = {&"white_bread": 40.0, &"rye": 20.0}
	mix.water_g = 60.0
	check(t.matches_any(mix), "30 + 40 white + 20 rye + 60 is medium")
	check(t.matches_any(_feed(14.0, 70.0, 70.0, &"rye")), "hearty in rye")
	# A keep-all from a light jar keeps less than the amount, so it matches nothing (the literal rule).
	check(not t.matches_any(_feed(32.0, 50.0, 50.0)), "a 32 g keep-all of light matches nothing")
	check(not t.matches_any(null), "no feed matches nothing")
