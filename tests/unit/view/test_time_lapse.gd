extends TestCase
## Time-lapse playback from CatchUpResult.keyframes (art-direction.md §8, ux-design.md §12).


func _frame(at: int, rise: float) -> TimeLapseKeyframe:
	var k := TimeLapseKeyframe.new()
	k.at_unix = at
	k.visuals = VisualParams.new()
	k.visuals.rise = rise
	return k


func _frames() -> Array[TimeLapseKeyframe]:
	return [_frame(1000, 1.0), _frame(4600, 2.3), _frame(8200, 1.9)]


func test_plays_from_first_to_last_keyframe() -> void:
	var p := TimeLapsePlayer.new(_frames(), 3.0, false)
	check_close(p.sample().rise, 1.0, 0.0, 1e-6, "starts at the first keyframe")
	check_close(p.unix_now(), 1000.0, 0.0, 1e-6, "at the first keyframe's time")
	var prev_u: float = p.unix_now()
	for i: int in 180:
		p.advance(1.0 / 60.0)
		check(p.unix_now() >= prev_u - 1e-6, "time never runs backward")
		prev_u = p.unix_now()
	check(p.done(), "done after its duration")
	check_close(p.sample().rise, 1.9, 0.0, 1e-6, "ends at the last keyframe")


func test_passes_through_the_peak_keyframe() -> void:
	var p := TimeLapsePlayer.new(_frames(), 3.0, false)
	var best: float = 0.0
	for i: int in 180:
		p.advance(1.0 / 60.0)
		best = maxf(best, p.sample().rise)
	check_close(best, 2.3, 0.0, 0.05, "shows the peak in between")


func test_reduce_motion_shows_two_stills() -> void:
	var p := TimeLapsePlayer.new(_frames(), 4.0, true)
	p.advance(1.0)
	check_close(p.sample().rise, 1.0, 0.0, 1e-6, "first still")
	p.advance(2.0)
	check_close(p.sample().rise, 1.9, 0.0, 1e-6, "last still, no in-between frames")


func test_plays_only_when_the_sim_asks() -> void:
	var r := CatchUpResult.new()
	r.keyframes = _frames()
	r.play_time_lapse = false
	check(not TimeLapsePlayer.can_play(r), "play_time_lapse false")
	r.play_time_lapse = true
	check(TimeLapsePlayer.can_play(r), "play_time_lapse true with frames")
	check(not TimeLapsePlayer.can_play(null), "no result")


## Every float field the jar shows blends, the Phase 8 side amounts and spill included (they sit in
## VisualParams.PENDING_FIELDS until T1 moves them into UNIFORMS), so a time-lapse never draws one at 0.
func test_every_float_field_blends() -> void:
	var a := VisualParams.new()
	var b := VisualParams.new()
	var fields: Array[StringName] = []
	for prop: Dictionary in a.get_property_list():
		if (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or int(prop["type"]) != TYPE_FLOAT:
			continue
		var f := StringName(prop["name"])
		if f == &"time_override":
			continue
		fields.append(f)
		a.set(f, 0.2)
		b.set(f, 0.6)
	check(fields.has(&"side_density") and fields.has(&"side_size"), "the side amounts are among them")
	var mid: VisualParams = TimeLapsePlayer.lerp_params(a, b, 0.5)
	for f: StringName in fields:
		check_close(float(mid.get(f)), 0.4, 0.0, 1e-6, "%s blends" % f)

