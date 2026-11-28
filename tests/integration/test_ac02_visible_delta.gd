extends SliceCase
## AC-02.3 (carried from Phase 3, D-052): states the player must tell apart look different in the jar. The 11
## state fixtures are built with test-plan §4.3's recipes through the pure sim, then mapped with
## VisualMapper.from_state (CLAUDE.md rule 2: the jar shows only what the sim produced). A pair passes when at
## least one VisualParams field differs by at least art's visible delta for that field.
##
## The visible deltas are art-director's measured numbers (art-direction §22, 2026-11-28), written out here so a
## change in the mapper can't pass by comparing with itself. `activity` is motion only (AC-02.1), never a
## still tell, so it is left out. `peak_line` counts only when the streaks it rides on show (streak_amount
## >= 0.15 in both states). `mold` and `crack` count at any value above 0.

const VISIBLE: Dictionary[String, float] = {
	"rise": 0.05, "level_m": 0.0015, "dome": 0.15, "lumps": 0.3, "bubble_density": 0.12, "bubble_size": 0.15,
	"peak_line": 0.1, "streak_amount": 0.15, "hooch_depth": 0.1, "surface_dryness": 0.25, "sheen": 0.25,
	"dullness": 0.3, "fleck": 0.2, "big_bubble": 0.5,
}
const TINT_VISIBLE: float = 0.03
const PEAK_LINE_NEEDS_STREAK: float = 0.15
## AC-02.3's pairs. `moldy` against every other state is added in the test.
const PAIRS: Array[Array] = [
	[&"freshly_fed", &"at_peak"], [&"at_peak", &"collapsing"], [&"freshly_fed", &"hungry"],
	[&"hungry", &"unhealthy"],
]


func test_ac_02_3_each_pair_differs_by_a_visible_delta() -> void:
	if not require(&"m2_sim"):
		return
	var fx: Dictionary[StringName, VisualParams] = _fixtures()
	if not check_eq(fx.size(), SimConstants.STATES.size(), "one fixture per canonical state (%s)" % str(fx.keys())):
		return
	var pairs: Array[Array] = []
	pairs.assign(PAIRS)
	for state: StringName in SimConstants.STATES:
		if state != &"moldy":
			pairs.append([&"moldy", state])
	var margins: PackedStringArray = PackedStringArray()
	for pair: Array in pairs:
		var a: StringName = pair[0]
		var b: StringName = pair[1]
		var tells: Dictionary[String, float] = _tells(fx[a], fx[b])
		var best: String = ""
		for field: String in tells:
			if best == "" or tells[field] > tells[best]:
				best = field
		check(not tells.is_empty(), "%s and %s look the same: no field differs by its visible delta" % [a, b])
		if best != "":
			var size: String = "on in one only" if is_inf(tells[best]) else "x%.1f" % tells[best]
			margins.append("%s/%s: %s %s" % [a, b, best, size])
	# The margins (how many visible deltas the largest tell is) go to the log for art and the reviewer.
	print("    AC-02.3 largest tell per pair: " + "; ".join(margins))


## Fields of `b` that differ from `a` by at least their visible delta, each with how many deltas it is.
static func _tells(a: VisualParams, b: VisualParams) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	var da: Dictionary = a.to_dict()
	var db: Dictionary = b.to_dict()
	for field: String in VISIBLE:
		if field == "peak_line" and (a.streak_amount < PEAK_LINE_NEEDS_STREAK or b.streak_amount < PEAK_LINE_NEEDS_STREAK):
			continue
		var delta: float = absf(float(db[field]) - float(da[field]))
		if delta >= VISIBLE[field]:
			out[field] = delta / VISIBLE[field]
	for field: String in ["mold", "crack"]:
		if (float(da[field]) > 0.0) != (float(db[field]) > 0.0):
			out[field] = INF
	for c: int in 3:
		var dt: float = absf(b.tint[c] - a.tint[c])
		if dt >= TINT_VISIBLE:
			out["tint[%d]" % c] = dt / TINT_VISIBLE
	return out


## test-plan §4.3's recipes from the MATURE fixture, 22 °C unless noted, feed_u 0.5. Each check time sits at
## least 0.3 h inside its window. The derived state is checked, so a recipe that misses fails here, not later.
func _fixtures() -> Dictionary[StringName, VisualParams]:
	var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
	var fridge: EnvironmentState = EnvironmentState.at_location(&"fridge")
	var out: Dictionary[StringName, VisualParams] = {}
	var fed: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(fed)
	# [state, minutes after the feed] along one fed-then-unfed run at the counter.
	var marks: Array[Array] = [[&"freshly_fed", 6], [&"developing", 39], [&"active", 180], [&"near_peak", 330],
		[&"at_peak", 408], [&"collapsing", 600], [&"hungry", 14 * 60], [&"dormant", 80 * 60],
		[&"unhealthy", 115 * 60], [&"moldy", 225 * 60]]
	var minute: int = 0
	for mark: Array in marks:
		var want: StringName = mark[0]
		var at: int = mark[1]
		while minute < at:
			Sim.step(fed, counter)
			minute += 1
		_keep(out, want, fed, counter)
	# recovering: 14 days in the fridge, then fed at the counter, checked 2 h later (V7).
	var cold: StarterState = SimFixtures.mature()
	SimFixtures.feed_ratio(cold)
	for i: int in 60:
		Sim.step(cold, counter)
	for i: int in 14 * 1440:
		Sim.step(cold, fridge)
	SimFixtures.feed_ratio(cold)
	for i: int in 120:
		Sim.step(cold, counter)
	_keep(out, &"recovering", cold, counter)
	return out


func _keep(out: Dictionary[StringName, VisualParams], want: StringName, s: StarterState, env: EnvironmentState) -> void:
	var got: StringName = StateDeriver.derive(s, env).state
	if check_eq(got, want, "the §4.3 recipe for %s" % want):
		out[want] = VisualMapper.from_state(s, env)
