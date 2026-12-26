extends CounterWorldCase
## QA, 6D (test-plan AC-42.18, AC-21.5's 6D pairs; ux §25.11; audio-direction §11.2, §11.3): what a feed by hand
## sends to the haptics (Bus.feedback, then Session's Haptics on the recording backend) and the World's JarAudio
## (sound_requested), with real gestures into the real World and the counter UI on top.

## Silent moments: a haptic, never a file (D-112).
const SILENT: Array[StringName] = [&"feed_hold", &"feed_tick", &"feed_bound", &"stir_circle", &"stir_done"]


func test_ac_42_18_a_whole_feed_by_hand_sends_each_moment_and_its_sound() -> void:
	if not await mount_feed():
		return
	var backend: HapticsBackend = session.get_haptics().backend
	session.get_settings().haptics = true
	check_eq(_count(sounds, JarAudio.SCALE_BEEP), 1, "scale_beep once, as the scale's display comes on: %s" % str(sounds))
	var from: int = order.size()
	var pulses0: int = backend.pulses.size()
	# Lid on: a held bag and the held spoon meet the lid. lid_bump each, the light pulse and the knock.
	await _hold(&"bag_rye", 700)
	await _hold(&"spoon", 700)
	check(_moments(from).count(&"lid_bump") >= 2, "lid_bump from the bag and the spoon: %s" % str(_moments(from)))
	check(_count(sounds, "lid_bump") >= 2, "and its sound each time: %s" % str(sounds))
	check(rows(&"feed_op", from).is_empty(), "nothing pours or stirs through the lid")
	# Lid off. The jug held: feed_hold as it starts flowing, feed_tick every 5 g, the water loop only while it flows.
	if not check(await open_lid(), "the lid comes off by its assist"):
		return
	await frames(10)
	var f_jug: int = order.size()
	var loop_seen: bool = await _hold(&"jug", 2500, "feed_water")
	var water: float = draft().water_g
	var m_jug: Array[StringName] = _moments(f_jug)
	check_eq(m_jug.count(&"feed_hold"), 1, "feed_hold once when the water starts: %s" % str(m_jug))
	var ticks: int = m_jug.count(&"feed_tick")
	check(water > 10.0 and absi(ticks - floori(water / 5.0)) <= 1, "feed_tick every 5 g: %d for %.1f g" % [ticks, water])
	check(loop_seen, "the feed_water loop plays while the jug pours")
	await frames(30)
	check_eq(String(world.hand_feed.get(&"_loop")), "", "and stops once nothing flows")
	# A bag tips: its own tip sound and the flour loop.
	var s_bag: int = sounds.size()
	var flour_loop: bool = await _hold(&"bag_whole_wheat", 900, "flour_pour")
	check(sounds.slice(s_bag).has(JarAudio.BAG_TIP % "whole_wheat"), "bag_tip_whole_wheat as that bag tips: %s" % str(sounds.slice(s_bag)))
	check(flour_loop, "the flour_pour loop while it pours")
	# The spoon: two circles, stir_circle and a stir_circle_ file each; the scrape on the way out.
	var f_stir: int = order.size()
	var s_stir: int = sounds.size()
	await _stir(at(&"spoon"), 2.3)
	await frames(60)
	var m_stir: Array[StringName] = _moments(f_stir)
	check_eq(m_stir.count(&"stir_circle"), 2, "stir_circle per circle: %s" % str(m_stir))
	var circle_files: int = 0
	for f: String in sounds.slice(s_stir):
		if f.begins_with("stir_circle_"):
			circle_files += 1
	check_eq(circle_files, 2, "a stir_circle_1 or _2 file with each: %s" % str(sounds.slice(s_stir)))
	check(sounds.slice(s_stir).has(JarAudio.SCRAPE), "feed_scrape on the way out: %s" % str(sounds.slice(s_stir)))
	# Water to the top by the jug: feed_bound once at the stop. The room is staged down to its last 15 g through
	# the flow's own op path first (the jug's 30 g/s would take about 25 s to fill the brim's 776.5 g, D-128), so
	# only the last grams and the stop are poured by the held jug.
	flow.apply_op(JarDraft.OP_POUR_WATER, maxf(draft().room_g() - 15.0, 0.0))
	await frames(10)
	check_between(draft().room_g(), 2.0, 16.0, "at most 15 g of room left before the jug's last pour")
	var f_full: int = order.size()
	await _hold(&"jug", 0, "", func() -> bool: return draft().room_g() <= 1e-6, 8.0)
	await frames(10)
	check_eq(_moments(f_full).count(&"feed_bound"), 1, "feed_bound once at the capacity's stop: %s" % str(_moments(f_full)))
	# Lid on: the close stir, then the applied ending's moment as the lid snugs.
	var f_end: int = order.size()
	ui.counter.right_pill.pressed.emit()
	check(await until(func() -> bool: return rows(&"hand_feed_ended", f_end).size() > 0, 6.0), "the feed commits")
	await frames(30)
	check(_moments(f_end).has(&"stir_done"), "stir_done when the close stir leaves nothing loose: %s" % str(_moments(f_end)))
	# D-120 (QA-P6-37): the applied ending's one pulse is lid_snug's own, with no success or settle pulse on top.
	check_eq(_moments(f_end).count(&"lid_snug"), 1, "one lid_snug pulse as the lid snugs: %s" % str(_moments(f_end)))
	check(not _moments(f_end).has(&"settle") and not _moments(f_end).has(&"success"), "no settle or success pulse on top")
	check_eq(rows(&"feed_moment", f_end).size(), 1, "the settle beat once (feed_moment): %s" % str(rows(&"feed_moment", f_end)))
	# The whole feed: never feed_target; every moment a haptic pattern, each pulse on the backend; silent ones silent.
	var all: Array[StringName] = _moments(from)
	check(not all.has(&"feed_target"), "feed_target is never sent")
	for m: StringName in all:
		check(Haptics.PATTERNS.has(m), "%s is in Haptics.PATTERNS" % m)
	check_eq(backend.pulses.size() - pulses0, all.size(), "haptics on: one pulse per feedback moment")
	for m: StringName in SILENT:
		check(not JarAudio.FEEDBACK.has(m), "%s maps to no file" % m)


func test_ac_42_18_with_haptics_off_none_reach_the_device() -> void:
	if not await mount_feed():
		return
	var backend: HapticsBackend = session.get_haptics().backend
	session.get_settings().haptics = false
	if not check(await open_lid(), "the lid comes off by its assist"):
		return
	await frames(10)
	var from: int = order.size()
	var p0: int = backend.pulses.size()
	await _hold(&"jug", 1200)
	await _stir(at(&"spoon"), 1.3)
	await frames(30)
	check(_moments(from).size() >= 3, "the feed still sends its moments: %s" % str(_moments(from)))
	check_eq(backend.pulses.size() - p0, 0, "haptics off: no pulse reaches the device")


# ------------------------------------------------------------------ helpers

func _moments(from: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Array in rows(&"feedback", from):
		out.append(row[1])
	return out


func _count(list: Array[String], file: String) -> int:
	var n: int = 0
	for f: String in list:
		if f == file:
			n += 1
	return n


## Holds `id` still for `hold_ms` of real time (or, with `until_cond`, until it holds plus 20 frames, up to `max_s`),
## then lets go.
## True when the view's loop was `loop` on some frame while the finger was down.
func _hold(id: StringName, hold_ms: int, loop: String = "", until_cond: Callable = Callable(), max_s: float = 0.0) -> bool:
	var p: Vector2 = at(id)
	var seen: bool = false
	touch(0, p, true, ms + 10)
	var t_end: int = Time.get_ticks_msec() + (int(max_s * 1000.0) if until_cond.is_valid() else hold_ms)
	while Time.get_ticks_msec() < t_end:
		await frames(1)
		if loop != "" and String(world.hand_feed.get(&"_loop")) == loop:
			seen = true
		if until_cond.is_valid() and until_cond.call():
			# The finger stays down past the stop, as a thumb does.
			await frames(20)
			break
	touch(0, p, false, ms)
	await frames(20)
	return seen


## The spoon turned `circles` times: a press on it, then a circle of 40 pt radius traced in 24 steps a circle.
func _stir(p: Vector2, circles: float) -> void:
	var c: Vector2 = p + Vector2(0.0, -60.0)
	touch(0, p, true, ms + 10)
	await frames(2)
	var start: Vector2 = c + Vector2(40.0, 0.0)
	drag(0, start, ms + 16)
	await frames(1)
	var steps: int = int(circles * 24.0)
	for i: int in steps:
		var a: float = TAU * float(i + 1) / 24.0
		drag(0, c + Vector2(cos(a), sin(a)) * 40.0, ms + 16)
		await frames(1)
	touch(0, c + Vector2(cos(TAU * circles), sin(TAU * circles)) * 40.0, false, ms + 16)
	await frames(2)
