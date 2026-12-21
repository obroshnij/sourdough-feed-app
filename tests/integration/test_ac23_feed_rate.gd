extends CounterWorldCase
## QA, 6D (test-plan AC-23.6, HF-19; architecture §17.7, ADR-020): a feed by hand holds the full frame rate, end to
## end through the real World, the counter UI and a real Session (spy_session.gd, which logs each forecast). The
## frame cap follows real frames, so this waits about 16 s of real time (Mac estimate).
## - Engine.max_fps is Session.active_fps() on every frame from the Feed tap until World.is_busy() turns false
##   after the props leave, with no change in between, even after 10 s with no input (6C dropped to 30).
## - A touch-down on a counter button raises the cap before the release.
## - No forecast runs from the Feed tap to the commit; one preview_feed() runs at the commit.
## - 30 comes back IDLE_AFTER_S after the props leave, not before.
## D-124 (test b, EC-73, QA-P6-56): on a screen that reports 120 Hz (T1's set_screen_refresh_hz() seam; headless has
## no rate), the feed holds feed_fps(), 120, from the Feed tap until the props leave, through a real touch-down on a
## counter button and a legacy pair; a hold that outlasts the feed gets active_fps(), 60; 30 comes back 3 s after it.

const SPY: GDScript = preload("res://tests/integration/spy_session.gd")
const IDLE_S: float = 10.0
## One frame of slack on the 3 s idle timer (Mac estimate).
const IDLE_SLACK_MS: int = 50
## D-124: the screen rate test b sets, and a frame-cap source of QA's own for a hold that outlasts the feed (a finger
## left on the jar). Its own name, because the legacy pair is one source that UiRoot also ends.
const FAST_HZ: float = 120.0
const QA_HOLD: StringName = &"qa_outlasting_hold"

## Each frame: [frame, real ms, Engine.max_fps, World.is_busy(), UiRoot.hand_feeding(), forced, feed_cap_on()].
var _rows: Array[Array] = []
## True while the test holds the cap down itself, to watch the touch-down raise it.
var _forced: bool = false
var _fps_before: int = 0
## Test b's QA_HOLD is on (after_each lets it go if a check stopped the test early).
var _qa_hold_on: bool = false


func before_each() -> void:
	await super()
	_fps_before = Engine.max_fps


func after_each() -> void:
	if tree != null and tree.process_frame.is_connected(_record):
		tree.process_frame.disconnect(_record)
	if _qa_hold_on:
		emit(&"frame_cap_held", [QA_HOLD, false])
		_qa_hold_on = false
	# Both Sessions on the Bus (the autoload and the case's) read the real screen again.
	var auto: GameSession = tree.root.get_node_or_null(^"Session") as GameSession if tree != null else null
	if auto != null:
		auto.set_screen_refresh_hz(GameSession.SCREEN_HZ_UNREAD)
	if session != null and is_instance_valid(session):
		session.set_screen_refresh_hz(GameSession.SCREEN_HZ_UNREAD)
	await super()
	Engine.max_fps = _fps_before


func test_ac_23_6_a_feed_holds_the_full_rate() -> void:
	# Another test's World may have left a hold on the autoload: start from none.
	var auto: GameSession = tree.root.get_node_or_null(^"Session") as GameSession
	if auto != null:
		auto.release_frame_caps()
	session_script = SPY
	_rows.clear()
	tree.process_frame.connect(_record)
	if not await mount_feed():
		return
	var spy: Node = session
	var active: int = session.active_fps()
	check_eq(active, GameSession.ACTIVE_FPS, "active_fps() is ACTIVE_FPS with no --max-fps")
	# 1. Ten seconds with no input at all.
	await seconds(IDLE_S)
	check(Engine.max_fps == active, "still %d after %.0f s with no input (6C dropped to 30): %d" % [active, IDLE_S, Engine.max_fps])
	# 2. The cap held down by hand, then a finger down on Lid off: up again before the finger lifts.
	var from: int = order.size()
	_forced = true
	Engine.max_fps = GameSession.IDLE_FPS
	var p: Vector2 = ui.counter.right_pill.get_global_rect().get_center()
	var down := InputEventScreenTouch.new()
	down.position = p
	down.pressed = true
	Input.parse_input_event(down)
	await tree.process_frame
	check_eq(Engine.max_fps, active, "the touch-down raises the cap before the release")
	check(rows(&"interaction_started", from).size() >= 1, "UiRoot sends interaction_started on the touch-down")
	_forced = false
	await frames(2)
	var up := InputEventScreenTouch.new()
	up.position = p
	up.pressed = false
	Input.parse_input_event(up)
	if not check(await until(func() -> bool: return lid_state() == &"off", 4.0), "Lid off takes the lid off (%s)" % lid_state()):
		return
	await frames(5)
	# 3. Flour and water in by hand (a feed, not an adjust, so it has a preview), then Lid on: the close stir, the
	# lid, the commit.
	emit(&"feed_manual", [true])
	emit(&"feed_op", [JarDraft.OP_POUR_FLOUR, 30.0])
	emit(&"feed_op", [JarDraft.OP_POUR_WATER, 30.0])
	emit(&"feed_manual", [false])
	await frames(5)
	check_eq(draft().commit_kind(), JarDraft.COMMIT_FEED, "the draft commits as a feed")
	var lid_on_frame: int = Engine.get_process_frames()
	var f_end: int = order.size()
	ui.counter.right_pill.pressed.emit()
	if not check(await until(func() -> bool: return rows(&"hand_feed_ended", f_end).size() > 0, 6.0), "the feed commits"):
		return
	# 4. The props leave, the view settles, and the cap is let go: 30 after IDLE_AFTER_S.
	check(await until(func() -> bool: return not world.is_busy(), 10.0), "the view settles after the props leave")
	await until(func() -> bool: return Engine.max_fps == GameSession.IDLE_FPS, GameSession.IDLE_AFTER_S + 4.0)
	await frames(2)
	tree.process_frame.disconnect(_record)
	_check_rows(active)
	_check_forecasts(spy, lid_on_frame)


func _record() -> void:
	var busy: bool = world != null and world.is_busy()
	var feeding: bool = ui != null and ui.hand_feeding()
	var window: bool = session != null and session.feed_cap_on()
	_rows.append([Engine.get_process_frames(), Time.get_ticks_msec(), Engine.max_fps, busy, feeding, _forced, window])


## D-124 on a 120 Hz screen (EC-73, QA-P6-56): 120 from the Feed tap until the props leave, through a real
## touch-down on a counter button (UiRoot's legacy pair) and a camera-style legacy pair; a hold that outlasts the feed
## gets 60; 30 comes back IDLE_AFTER_S after the last hold. Interaction outside the feed stays 60.
func test_ac_23_6_b_a_120_hz_screen_holds_120_through_every_touch() -> void:
	var auto: GameSession = tree.root.get_node_or_null(^"Session") as GameSession
	if auto != null:
		auto.release_frame_caps()
	_rows.clear()
	if not await mount_world_ui():
		return
	# Every Session on the Bus sets Engine.max_fps on each hold, so both see a 120 Hz screen.
	session.set_screen_refresh_hz(FAST_HZ)
	if auto != null:
		auto.set_screen_refresh_hz(FAST_HZ)
	var fast: int = session.feed_fps()
	var active: int = session.active_fps()
	check_eq(fast, GameSession.feed_fps_for(FAST_HZ), "feed_fps() follows the screen rate the seam set")
	check_eq(fast, 120, "a 120 Hz screen gives the feed 120 (D-124)")
	check_eq(active, GameSession.ACTIVE_FPS, "interaction outside a feed stays ACTIVE_FPS")
	# Outside a feed a touch gets 60, not 120.
	emit(&"interaction_started")
	await frames(1)
	check_eq(Engine.max_fps, active, "a camera drag before the feed gets %d, not %d" % [active, fast])
	check(not session.feed_cap_on(), "no feed window before the Feed tap")
	emit(&"interaction_ended")
	await frames(1)
	tree.process_frame.connect(_record)
	if not await open_feed():
		return
	check(session.feed_cap_on(), "the Feed tap opens the feed window")
	# 1. A real finger down on Lid off (UiRoot's legacy pair), held 3 frames, then up: still 120.
	var from: int = order.size()
	var p: Vector2 = ui.counter.right_pill.get_global_rect().get_center()
	var down := InputEventScreenTouch.new()
	down.position = p
	down.pressed = true
	Input.parse_input_event(down)
	await frames(3)
	check(rows(&"interaction_started", from).size() >= 1, "UiRoot sends interaction_started on the touch-down")
	check_eq(Engine.max_fps, fast, "the touch-down inside the feed keeps %d (QA-P6-56)" % fast)
	var up := InputEventScreenTouch.new()
	up.position = p
	up.pressed = false
	Input.parse_input_event(up)
	if not check(await until(func() -> bool: return lid_state() == &"off", 4.0), "Lid off takes the lid off (%s)" % lid_state()):
		return
	# 2. A camera-style legacy pair inside the feed, then flour and water by hand.
	emit(&"interaction_started")
	await frames(3)
	emit(&"interaction_ended")
	emit(&"feed_manual", [true])
	emit(&"feed_op", [JarDraft.OP_POUR_FLOUR, 30.0])
	emit(&"feed_op", [JarDraft.OP_POUR_WATER, 30.0])
	emit(&"feed_manual", [false])
	await frames(5)
	# 3. Lid on (the close stir, the lid, the commit). A hold that outlasts the feed starts before the props leave.
	var f_end: int = order.size()
	ui.counter.right_pill.pressed.emit()
	if not check(await until(func() -> bool: return rows(&"hand_feed_ended", f_end).size() > 0, 6.0), "the feed commits"):
		return
	emit(&"frame_cap_held", [QA_HOLD, true])
	_qa_hold_on = true
	if not check(await until(func() -> bool: return not session.feed_cap_on(), 10.0), "the feed window closes after the props leave"):
		return
	# 4. The outlasting hold gets 60, well past IDLE_AFTER_S; then 30 IDLE_AFTER_S after it lets go.
	await seconds(GameSession.IDLE_AFTER_S + 0.5)
	var released_ms: int = Time.get_ticks_msec()
	emit(&"frame_cap_held", [QA_HOLD, false])
	_qa_hold_on = false
	await until(func() -> bool: return Engine.max_fps == GameSession.IDLE_FPS, GameSession.IDLE_AFTER_S + 4.0)
	await frames(2)
	tree.process_frame.disconnect(_record)
	_check_fast_rows(fast, active, released_ms)


## Test b's frames: `fast` on every frame of the feed window (the Feed tap to the last frame feed_cap_on() is true),
## with no change; the window ends only once the feed is over and the World is still; `active` after it while the
## outlasting hold is on; 30 no sooner than IDLE_AFTER_S after the hold lets go.
func _check_fast_rows(fast: int, active: int, released_ms: int) -> void:
	var tap: int = -1
	var end: int = -1
	for i: int in _rows.size():
		if tap < 0 and _rows[i][4]:
			tap = i
		elif tap >= 0 and not _rows[i][6]:
			end = i
			break
	if not check(tap >= 0 and end > tap, "the feed window's frames are on record (tap %d, end %d of %d)" % [tap, end, _rows.size()]):
		return
	var off: PackedStringArray = PackedStringArray()
	var changes: int = 0
	for i: int in range(tap, end):
		var fps: int = _rows[i][2]
		if fps != fast and off.size() < 5:
			off.append("frame %d: %d" % [_rows[i][0], fps])
		if i > tap and fps != int(_rows[i - 1][2]):
			changes += 1
	check(off.is_empty(), "%d on every frame of the feed window: %s" % [fast, ", ".join(off)])
	check_eq(changes, 0, "no cap change in the feed window's %d frames (%.1f s, Mac estimate)" % [end - tap,
		(_rows[end][1] - _rows[tap][1]) / 1000.0])
	check(not _rows[end][4] and not _rows[end][3], "the window closes only once the feed is over and the World is still")
	var held_off: PackedStringArray = PackedStringArray()
	var after: int = 0
	var drop: int = -1
	for i: int in range(end, _rows.size()):
		if int(_rows[i][1]) < released_ms:
			after += 1
			if int(_rows[i][2]) != active and held_off.size() < 5:
				held_off.append("frame %d: %d" % [_rows[i][0], _rows[i][2]])
		elif drop < 0 and int(_rows[i][2]) == GameSession.IDLE_FPS:
			drop = i
	check(after > 0 and held_off.is_empty(), "%d while a hold outlasts the feed (%d frames): %s" % [active, after,
		", ".join(held_off)])
	if not check(drop >= 0, "30 comes back after the last hold lets go"):
		return
	var wait_ms: int = int(_rows[drop][1]) - released_ms
	check(wait_ms >= int(GameSession.IDLE_AFTER_S * 1000.0) - IDLE_SLACK_MS,
		"30 comes back IDLE_AFTER_S after the last hold, not before: %d ms (Mac estimate)" % wait_ms)
	print("    [ac23.6b] %d frames at %d in the feed window (%.1f s), %d at %d after it, then 30 after %d ms (Mac estimate)"
		% [end - tap, fast, (_rows[end][1] - _rows[tap][1]) / 1000.0, after, active, wait_ms])


## The cap from the Feed tap (the first frame hand_feeding() is true) to the first frame after it where the feed is
## over and World.is_busy() is false; then the idle drop.
func _check_rows(active: int) -> void:
	var tap: int = -1
	var end: int = -1
	for i: int in _rows.size():
		if tap < 0 and _rows[i][4]:
			tap = i
		elif tap >= 0 and not _rows[i][4] and not _rows[i][3]:
			end = i
			break
	if not check(tap >= 0 and end > tap, "the feed's frames are on record (tap %d, end %d of %d)" % [tap, end, _rows.size()]):
		return
	var low: PackedStringArray = PackedStringArray()
	var changes: int = 0
	var last: int = -1
	for i: int in range(tap, end):
		if _rows[i][5]:
			continue
		var fps: int = _rows[i][2]
		if fps != active and low.size() < 5:
			low.append("frame %d: %d" % [_rows[i][0], fps])
		if last >= 0 and fps != last:
			changes += 1
		last = fps
	check(low.is_empty(), "%d on every frame from the Feed tap until the view settles: %s" % [active, ", ".join(low)])
	check_eq(changes, 0, "no cap change in %d frames (%.1f s, Mac estimate)" % [end - tap, (_rows[end][1] - _rows[tap][1]) / 1000.0])
	var drop: int = -1
	for i: int in range(end, _rows.size()):
		if _rows[i][2] == GameSession.IDLE_FPS:
			drop = i
			break
	if not check(drop >= 0, "30 comes back after the props leave"):
		return
	var wait_ms: int = _rows[drop][1] - _rows[end][1]
	check(wait_ms >= int(GameSession.IDLE_AFTER_S * 1000.0) - IDLE_SLACK_MS,
		"30 comes back IDLE_AFTER_S after the view settles, not before: %d ms (Mac estimate)" % wait_ms)
	print("    [ac23.6] %d frames at %d from the Feed tap to the settle (%.1f s), then 30 after %d ms (Mac estimate)" % [
		end - tap, active, (_rows[end][1] - _rows[tap][1]) / 1000.0, wait_ms])


## No forecast from the Feed tap to the commit, and one preview_feed() at the commit, after Lid on.
func _check_forecasts(spy: Node, lid_on_frame: int) -> void:
	var tap_frame: int = -1
	for r: Array in _rows:
		if r[4]:
			tap_frame = r[0]
			break
	var log: Array[Array] = spy.call(&"calls_between", tap_frame, Engine.get_process_frames()) as Array[Array]
	var previews: Array[Array] = []
	var early: Array[Array] = []
	for c: Array in log:
		if c[0] == &"preview_feed":
			previews.append(c)
		elif previews.is_empty():
			early.append(c)
	check(early.is_empty(), "no forecast between the Feed tap and the commit: %s" % str(early))
	check_eq(previews.size(), 1, "one preview_feed() for the feed: %s" % str(previews))
	if previews.size() >= 1:
		check(int(previews[0][1]) >= lid_on_frame, "and it runs at the commit, after Lid on (frame %d, Lid on %d)" % [previews[0][1], lid_on_frame])
