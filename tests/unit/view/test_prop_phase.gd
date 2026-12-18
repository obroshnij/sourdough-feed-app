extends TestCase
## The trip phase the spoon and the scoop show (D-115's smoothness check): it follows the grams' phase at most one
## trip per PropPhase.MIN_TRIP_S, skips whole trips unseen when the grams get more than a trip ahead, counts the
## landings it shows, and a small change still moves it.

const DT: float = 1.0 / 60.0


func test_slow_grams_are_followed_exactly() -> void:
	var p := PropPhase.new()
	p.snap(0.0)
	# 10 g/s at 15 g a trip is 0.67 trips a second, under the pace: the shown phase keeps up every frame.
	var goal: float = 0.0
	for i: int in 60:
		goal += 10.0 / 15.0 * DT
		p.follow(goal, DT)
		check_close(p.shown, goal, 0.0, 1e-6, "frame %d keeps up" % i)
	check(p.settled(), "settled when caught up")


func test_fast_grams_never_move_it_faster_than_the_pace() -> void:
	var p := PropPhase.new()
	p.snap(0.0)
	var goal: float = 0.0
	var landings: int = 0
	var worst: float = 0.0
	# The assist's 60 g/s for 2 s: 8 trips of grams.
	for i: int in 120:
		goal += 60.0 / 15.0 * DT
		var before: float = p.shown
		p.follow(goal, DT)
		var step: float = p.shown - before
		if step < 0.5:
			worst = maxf(worst, step)
		landings += p.take_landings()
		check(goal - p.shown < 1.0 + 1e-6, "frame %d: never more than one trip behind (%.3f)" % [i, goal - p.shown])
	check_close(worst, DT / PropPhase.MIN_TRIP_S, 0.0, 1e-6, "the most a frame moves is one frame of the pace")
	check(landings <= ceili(2.0 / PropPhase.MIN_TRIP_S) + 1, "landings follow the shown pace, not the grams (%d)" % landings)
	check(not p.settled(), "still behind when the grams stop")
	var frames: int = 0
	while not p.settled() and frames < 600:
		p.follow(goal, DT)
		frames += 1
	check(frames <= ceili(PropPhase.MIN_TRIP_S / DT) + 1, "it catches up within one trip's time (%d frames)" % frames)


func test_skipped_trips_keep_the_pose() -> void:
	var p := PropPhase.new()
	p.snap(0.25)
	p.follow(3.6, DT)
	var frac: float = p.shown - floorf(p.shown)
	check_close(frac, 0.25 + DT / PropPhase.MIN_TRIP_S, 0.0, 1e-6, "whole trips skipped, the fraction moved one frame")
	check_eq(p.take_landings(), 0, "a skipped trip is not a landing")


func test_a_1_g_tap_moves_it_at_the_pace_and_it_goes_back_too() -> void:
	var p := PropPhase.new()
	p.snap(1.0)
	var goal: float = 1.0 + 1.0 / 15.0
	p.follow(goal, DT)
	var frames: int = 1
	while not p.settled() and frames < 60:
		p.follow(goal, DT)
		frames += 1
	check(frames > 1, "a 1 g tap is eased over frames, not snapped (%d frames)" % frames)
	check_close(p.shown, goal, 0.0, 1e-6, "and arrives")
	p.follow(1.0, DT)
	check(p.shown < goal and p.shown > 1.0, "a lower goal moves it back at the same pace")


func test_snap_shows_the_goal_at_once() -> void:
	var p := PropPhase.new()
	p.follow(5.0, DT)
	p.snap(7.5)
	check_eq(p.shown, 7.5, "snap shows the goal")
	check(p.settled(), "settled")
	check_eq(p.take_landings(), 0, "and lands nothing")
