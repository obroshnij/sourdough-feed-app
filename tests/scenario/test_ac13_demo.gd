extends TestCase
## Phase 4, AC-13.2, AC-13.3, AC-13.6 and AC-13.7 (BT-12): the B6 demo is the real sim on a copy
## (architecture §5.5), from T1's B1 preset `demo_start`, and the tour and skip paths start from the same
## at-peak state (game-mechanics §8.1, §8.2).

const PHASES: Array[StringName] = [&"freshly_fed", &"developing", &"active", &"near_peak", &"at_peak"]


func test_ac_13_2_demo_frames_are_plain_60_s_steps_on_a_copy() -> void:
	if not require(&"m2_sim"):
		return
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var start: StarterState = _b1()
	var before: String = _text(start)
	var frames: Array[VisualParams] = Demo.run(start, env, 480)
	check_eq(_text(start), before, "the demo leaves its input state untouched")
	check_eq(frames.size(), 480, "one frame per step")
	var s: StarterState = start.copy()
	var differ: int = 0
	var first: int = -1
	for i: int in frames.size():
		Sim.step(s, env, 60.0)
		var want: Dictionary = VisualMapper.from_state(s, env).to_dict()
		if var_to_str(frames[i].to_dict()) != var_to_str(want):
			differ += 1
			if first < 0:
				first = i
	check_eq(differ, 0, "frames equal VisualMapper over plain 60 s steps (first difference at step %d)" % first)
	var sparse: Array[VisualParams] = Demo.run(start, env, 480, 30)
	check_eq(sparse.size(), 16, "every 30th step gives 16 frames")
	check_eq(var_to_str(sparse[15].to_dict()), var_to_str(frames[479].to_dict()), "the sparse run ends on the same frame")


func test_ac_13_3_demo_rises_through_the_phases_in_order_and_stops_at_peak() -> void:
	if not require(&"m2_sim"):
		return
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var start: StarterState = _b1()
	var s: StarterState = start.copy()
	var seen: Array[StringName] = [StateDeriver.derive(s, env).rise_phase]
	var steps: int = 0
	while steps < 48 * 60 and seen[seen.size() - 1] != &"at_peak":
		Sim.step(s, env)
		steps += 1
		var p: StringName = StateDeriver.derive(s, env).rise_phase
		if p != seen[seen.size() - 1]:
			seen.append(p)
	check_eq(seen, PHASES, "rise_phase goes freshly_fed, developing, active, near_peak, at_peak and never back")
	var end: StarterState = Demo.run_to_peak(start, env)
	check_eq(StateDeriver.derive(end, env).rise_phase, &"at_peak", "run_to_peak ends at_peak")
	check_eq(_text(end), _text(s), "run_to_peak stops on the first at_peak step")
	print("    AC-13.3/BT-12: %d steps (%.2f h) from feed to at_peak; 90 to 120 s of playback is %.1f to %.1f steps a second" % [
		steps, steps / 60.0, steps / 120.0, steps / 90.0])
	check_between(steps / 60.0, 5.5, 8.0, "a young starter at 22 °C reaches at_peak in a normal cycle (spec §14: about 6.7 h)")


func _b1() -> StarterState:
	# T1's B1 preset (p4_contracts): just mixed, young, at the counter.
	return StarterPresets.make(&"demo_start", SliceHarness.T0)


static func _text(s: StarterState) -> String:
	return SaveCodec.payload_text({"starter": s.to_dict()})


func test_ac_13_6_and_13_7_tour_and_skip_start_from_the_same_state() -> void:
	if not require(&"p4_contracts"):
		return
	var env: EnvironmentState = EnvironmentState.at_location(&"counter")
	var b1: StarterState = _b1()
	check_eq(StateDeriver.derive(b1, env).rise_phase, &"freshly_fed", "B1 is just mixed")
	check_close(b1.maturity, 0.2, 0.0, 1e-12, "B1 maturity 0.2")
	var tour: StarterState = Demo.run_to_peak(b1, env)
	tour.rebase_to(SliceHarness.T0)
	var skip: StarterState = StarterPresets.make(&"new_game", SliceHarness.T0)
	tour.id = ""
	tour.name = ""
	check_eq(_text(tour), _text(skip), "the demo's end state is exactly the skip path's new_game preset")
	check_close(skip.maturity, 0.2, 0.0, 1e-12, "both at maturity 0.2")


func test_ac_13_4_the_demo_lasts_90_to_120_seconds() -> void:
	if not require(&"p4_contracts"):
		return
	check_between(Demo.DURATION_S, 90.0, 120.0, "the demo plays %.0f s (BT-12: 90 to 120 s, D-064)" % Demo.DURATION_S)
	var result: CatchUpResult = Demo.playback(_b1(), EnvironmentState.at_location(&"counter"))
	check_eq(result.playback_s, Demo.DURATION_S, "the playback asks for that length")
	check(result.keyframes.size() >= 2, "it has frames to play (%d)" % result.keyframes.size())
