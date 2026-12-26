extends TestCase
## ShareTrace, the `[share] open #n` line (PERF-P8-SHARE, Phase 9): nothing runs unless something armed it, each
## long frame names the steps inside it, and the trace ends a few frames after the card is ready.

const MS: int = 1000


func after_each() -> void:
	ShareTrace.active = null
	ShareTrace.armed = false
	ShareTrace.last_draw_us = -1


func test_nothing_runs_unless_armed() -> void:
	ShareTrace.armed = false
	ShareTrace.begin()
	check(ShareTrace.active == null, "not armed: an open starts no trace")
	check_eq(ShareTrace.now(), -1, "so a step has no start")
	ShareTrace.part("jar scene", ShareTrace.now())
	ShareTrace.end("ready")
	check(ShareTrace.active == null, "and ending one does nothing")
	ShareTrace.armed = true
	ShareTrace.begin()
	var t: ShareTrace = ShareTrace.active
	check(t != null, "armed: the open starts one")
	ShareTrace.begin()
	check(ShareTrace.active == t, "a second open keeps the first trace")
	check(ShareTrace.now() >= 0, "and a step has a start")


## The iPhone's shape: a short frame with the jar's scene in it, then a long one with the readback and the cleanup.
func test_a_long_frame_names_its_steps() -> void:
	var t := ShareTrace.new("#1", 1000 * MS, 990 * MS)
	t.add_part("jar scene", 1001 * MS, 1007 * MS)
	t.pre_draw(1008 * MS)
	t.post_draw(1012 * MS)
	t.add_part("jar readback", 1012 * MS, 1030 * MS)
	t.add_part("jar cleanup", 1031 * MS, 1431 * MS)
	t.pre_draw(1433 * MS)
	t.post_draw(1440 * MS)
	check_close(t.frame_ms[0], 22.0, 0.0, 1e-6, "the first interval starts at the last frame drawn before the open")
	check_close(t.frame_draw_ms[1], 7.0, 0.0, 1e-6, "drawing is pre-draw to post-draw")
	check_close(t.part_ms_in(2, 1), 400.0, 0.0, 1e-6, "the cleanup is inside frame 2")
	check_eq(t.part_ms_in(2, 0), 0.0, "and not in frame 1")
	var s: String = t.line("device")
	check(s.begins_with("[share] open #1: not done, 2 frames in 450 ms, longest 428.0 ms; "), "the head: %s" % s)
	check(s.contains("long: frame 2 428.0 ms (jar readback 18.0, jar cleanup 400.0, drawing 7.0);"), "the long frame: %s" % s)
	check(s.contains("parts ms: jar scene 6.0, jar readback 18.0, jar cleanup 400.0;"), "every step: %s" % s)
	check(s.ends_with("(device)"), "and where it ran: %s" % s)


func test_it_ends_a_few_frames_after_the_card() -> void:
	ShareTrace.armed = true
	ShareTrace.begin()
	var t: ShareTrace = ShareTrace.active
	var now: int = t.start_us
	for i: int in 3:
		now += 16 * MS
		t.post_draw(now)
	check(not t.done(now), "no card yet")
	ShareTrace.end("ready")
	ShareTrace.end("closed")
	check_eq(t.ending, "ready", "the first ending counts")
	for i: int in ShareTrace.TAIL_FRAMES:
		check(not t.done(now), "still recording (%d)" % i)
		now += 16 * MS
		t.post_draw(now)
	check(t.done(now), "done after the tail")
	check_eq(t.frame_ms.size(), 3 + ShareTrace.TAIL_FRAMES, "with the tail's frames in it")
	var stuck := ShareTrace.new("", 0)
	check(not stuck.done(int(ShareTrace.MAX_S * 1e6)), "a card that never comes")
	check(stuck.done(int(ShareTrace.MAX_S * 1e6) + 1), "stops at MAX_S")
