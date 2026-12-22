extends HoldCase
## QA, Phase 6B: HOLD-08 (architecture §15.10), AC-41.1, BT-20 (game-mechanics §13).
## Holding the jar changes nothing in the sim. Two runs from the same seeded save and the same FakeClock T0,
## each with the real World bound to the Session, each 10 minutes of the app open (10 ticks of 60 s). One run
## lifts, turns, zooms, pinches, twists and taps the lid, pokes, double taps and puts back between the ticks,
## with ticks landing mid-lift, while held at full zoom, mid put-back and with the lid off. The other run
## touches nothing. Both saves must be byte-equal, and so must the Session's signal timeline.
##
## The sim time only moves in SliceHarness.play(), so both runs tick at the same unix times whatever the
## frames did. A difference can only come from the view or UI reaching into the sim (an action, the sim's
## RNG, a paused or skipped tick, a withheld event).

const PLAY_S: int = 60
const RNG_SEED: int = 7
## How much the touched run must have done, or the comparison proves nothing.
const MIN_LIFTS: int = 5
const MIN_ZOOM: float = 1.5

var _phones: Array[SliceHarness] = []
## Filled by the touched run: the largest zoom and turn the view reached.
var _max_zoom: float = 0.0
var _max_turn: float = 0.0


func after_each() -> void:
	await super()
	for h: SliceHarness in _phones:
		h.dispose()
	_phones.clear()


func test_hold_08_ten_minutes_of_holding_change_nothing_in_the_sim() -> void:
	if not require(&"p6b_contracts"):
		return
	var plain: Dictionary = await _run("hold08_plain", false)
	if plain.is_empty():
		return
	var touched: Dictionary = await _run("hold08_touched", true)
	if touched.is_empty():
		return
	var did: Dictionary = touched["did"]
	print("    HOLD-08 touched run: %s" % str(did))
	check(int(did["lifts"]) >= MIN_LIFTS, "the touched run lifted at least %d times (%d)" % [MIN_LIFTS, did["lifts"]])
	check(int(did["held"]) >= 3, "and was held at least 3 times (%d)" % did["held"])
	check(float(did["max_zoom"]) >= MIN_ZOOM, "and zoomed to %.1fx or more (%.2f)" % [MIN_ZOOM, did["max_zoom"]])
	check(float(did["max_turn"]) >= 30.0, "and turned the jar at least 30 degrees (%.1f)" % did["max_turn"])
	check(int(did["lid_off"]) >= 1, "and had the lid off at least once (%d)" % did["lid_off"])
	check(int(did["ticks_away"]) >= 4, "and ticked at least 4 times off the counter or lid off (%d)" % did["ticks_away"])
	check_eq(touched["states"], plain["states"], "the starter's state after every tick")
	check_eq(touched["timeline"], plain["timeline"], "the Session's signals, in order, at the same unix times")
	var a: PackedByteArray = touched["bytes"]
	var b: PackedByteArray = plain["bytes"]
	check(not b.is_empty(), "the plain run saved")
	if not check(a == b, "save.json byte for byte (%d and %d bytes)" % [a.size(), b.size()]):
		# Say which sections differ, so a failure names the system that leaked.
		var pa: Dictionary = touched["payload"]
		var pb: Dictionary = plain["payload"]
		for key: String in pb:
			check_eq(SaveCodec.payload_text({key: pa.get(key)}), SaveCodec.payload_text({key: pb[key]}),
				"save section %s" % key)


## One run. Returns {} when the 6B view isn't there (the test is skipped).
func _run(label: String, touch_it: bool) -> Dictionary:
	var h := SliceHarness.new(label)
	_phones.append(h)
	if not check_eq(h.seed_save(SliceHarness.mature(), null, RNG_SEED), OK, "%s: the seed save is written" % label):
		return {}
	h.launch()
	if not await mount_on(h.session):
		return {}
	_max_zoom = 0.0
	_max_turn = 0.0
	var states: Array[String] = []
	var ticks_away: int = 0
	for minute: int in 10:
		if touch_it:
			await _block(minute)
		else:
			await frames(2)
		if hold_state() != &"on_counter" or lid_state() != &"on":
			ticks_away += 1
		h.play(PLAY_S)
		await frames(1)
		states.append("%s %.4f" % [h.state(), h.since_feed_h()])
		if touch_it:
			await _after_tick(minute)
	if touch_it:
		await _tidy()
	var lifts: int = 0
	var held: int = 0
	for row: Dictionary in hold_log:
		lifts += 1 if row["state"] == &"lifting" else 0
		held += 1 if row["state"] == &"held" else 0
	var lid_off: int = 0
	for row: Dictionary in lid_log:
		lid_off += 1 if row["state"] == &"off" else 0
	var did: Dictionary = {"lifts": lifts, "held": held, "max_zoom": _max_zoom, "max_turn": _max_turn,
		"lid_off": lid_off, "ticks_away": ticks_away, "lid_changes": lid_changes().size()}
	unmount()
	h.close()
	var timeline: Array[String] = []
	for row: Dictionary in h.heard:
		if row["source"] != &"session":
			continue
		var line: String = "%s@%d" % [row["signal"], int(row["at_unix"]) - SliceHarness.T0]
		var args: Array = row["args"]
		if not args.is_empty() and args[0] is SimEvent:
			line += " " + String((args[0] as SimEvent).id)
		elif not args.is_empty() and args[0] is JournalEntry:
			line += " " + String((args[0] as JournalEntry).kind)
		timeline.append(line)
	return {"bytes": h.bytes_of(SaveStore.FILE_MAIN), "payload": h.disk_payload(), "states": states,
		"timeline": timeline, "did": did}


## What the player does before tick `minute`. Every wait is bounded, so a broken view fails, never hangs.
func _block(minute: int) -> void:
	var jar: Vector2 = jar_rect().get_center()
	match minute:
		0:
			# Full motion. A double tap lifts; the tick lands mid-lift.
			world.set_reduce_motion(false)
			await _double(jar)
			await until(func() -> bool: return hold_state() == &"lifting", 1.0)
		1:
			await until(func() -> bool: return hold_state() == &"held", 3.0)
			swipe(jar, Vector2(-140.0, 0.0))
			await frames(4)
			for i: int in 4:
				emit(&"jar_hold_nudge", [&"zoom_in"])
				await frames(3)
			emit(&"jar_hold_nudge", [&"turn_left"])
			emit(&"jar_hold_nudge", [&"turn_left"])
			await seconds(0.4)
			_note_pose()
		2:
			await _pinch(jar, 160.0, 60.0)
			await _pinch(jar, 60.0, 220.0)
			_note_pose()
		3:
			# A double tap anywhere while held puts it back; the tick lands mid put-back.
			await _double(off_jar())
			await until(func() -> bool: return hold_state() == &"setting_down", 1.0)
		4:
			await until(func() -> bool: return hold_state() == &"on_counter", 3.0)
			world.set_reduce_motion(true)
			# One lid tap is the assist; the tick lands with the lid off, on the counter.
			tap(lid_rect().get_center(), ms + 400)
			await until(func() -> bool: return lid_state() == &"off", 4.0)
		5:
			# Held with the lid off (it stays as it was, ux §23.5): look down into the mouth, turn, zoom.
			await lift()
			swipe(jar, Vector2(0.0, 160.0))
			await frames(4)
			emit(&"jar_hold_nudge", [&"turn_right"])
			emit(&"jar_hold_nudge", [&"zoom_in"])
			await seconds(0.3)
			_note_pose()
		6:
			await put_back()
			# The "Put lid on" pill's path.
			emit(&"lid_requested", [false])
			await until(func() -> bool: return lid_state() == &"on", 3.0)
			# A poke on the glass.
			tap(Vector2(jar.x, jar_rect().end.y - 24.0), ms + 400)
			await seconds(0.5)
		7:
			await _twist()
			emit(&"lid_requested", [false])
			await until(func() -> bool: return lid_state() == &"on", 3.0)
			# A lift turned back one frame later.
			emit(&"jar_hold_requested", [true])
			await frames(1)
			emit(&"jar_hold_requested", [false])
			await until(func() -> bool: return hold_state() == &"on_counter", 3.0)
		8:
			# EC-50: six double taps as fast as allowed (pairs 310 ms apart).
			for i: int in 6:
				var r: int = tap(jar, ms + 310)
				tap(jar, r + 120)
				await frames(1)
				_note_pose()
		9:
			await lift()
			await seconds(0.2)


## What the player does right after tick `minute`, while the view is in the state the tick saw.
func _after_tick(minute: int) -> void:
	if minute == 2:
		_note_pose()


## Back on the counter with the lid on, the way the next launch shows it anyway.
func _tidy() -> void:
	if hold_state() != &"on_counter":
		await put_back()
	if lid_state() != &"on":
		emit(&"lid_requested", [false])
		await until(func() -> bool: return lid_state() == &"on", 3.0)


func _double(p: Vector2) -> void:
	var r: int = tap(p, ms + 400)
	tap(p, r + 150)
	await frames(2)


## Two fingers around `c`, from `from_gap` to `to_gap` pt apart, in 8 moves.
func _pinch(c: Vector2, from_gap: float, to_gap: float) -> void:
	var half := Vector2(from_gap * 0.5, 0.0)
	touch(0, c - half, true, ms + 400)
	touch(1, c + half, true, ms + 8)
	for i: int in 8:
		half = Vector2(lerpf(from_gap, to_gap, float(i + 1) / 8.0) * 0.5, 0.0)
		drag(0, c - half, ms + 16)
		drag(1, c + half, ms + 1)
		await frames(1)
	touch(0, c - half, false, ms + 120)
	touch(1, c + half, false, ms + 1)
	await frames(3)


## A twist on the lid (LID-02's drag): it starts unscrewing by hand.
func _twist() -> void:
	var p: Vector2 = lid_rect().get_center()
	touch(0, p, true, ms + 400)
	for i: int in 12:
		drag(0, p + Vector2(10.0 * (i + 1), 6.0 * (i + 1)), ms + 16)
		await frames(1)
	touch(0, p + Vector2(120.0, 72.0), false, ms + 120)
	await frames(4)


func _note_pose() -> void:
	var h: Object = world.get(&"hold") as Object
	# The held zoom (1x is the held framing) lives on JarHold if T2 put it there, else on the rig.
	var z: Variant = h.get(&"zoom") if h != null and &"zoom" in h else world.rig.zoom
	_max_zoom = maxf(_max_zoom, float(z))
	if h != null:
		_max_turn = maxf(_max_turn, absf(float(h.get(&"turn_deg"))))
