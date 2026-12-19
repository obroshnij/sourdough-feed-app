extends SliceCase
## Phase 4, AC-21.1, AC-21.2 and AC-21.4: every haptic goes through T1's hook (D-059).
## - AC-21.1 lint: Input.vibrate_handheld appears only in DeviceHapticsBackend. T2 moved the pinch-limit tick
##   to Bus.feedback(&"tick") (e41f4a5), so there are no exceptions left.
## - AC-21.5: every haptic moment also makes a sound (ux §15, audio-direction §3), except the three silent
##   hand-feed moments (D-111, D-112).
## - AC-21.2: with haptics off, no Bus.feedback moment reaches the backend; with them on, each does.
## - AC-21.4: one pure table of short, soft pulses.

const HOOK: String = "res://src/core/device_haptics_backend.gd"
## Files allowed to call vibrate_handheld besides the hook, with the reason. Empty since T2's e41f4a5.
const KNOWN: Dictionary[String, String] = {}
## D-111 and D-112: the hand feed's silent moments. The scale shows every gram, and a sound every 5 g, or a "no"
## sound at a bound, would hurt the feel (audio-direction §10.1). Every other moment keeps its sound.
const SILENT: Array[StringName] = [&"feed_hold", &"feed_tick", &"feed_bound"]
## D-112: the hand feed's other moments, played by T2's hand-feed view rather than the feedback id (the same
## shape as the lid and the held jar), with the merged files from audio-direction §10.1. Each file must exist.
## 6C's feed_target is gone (D-121); scale_beep now plays once at the counter's entry, not from a haptic.
const HAND_FEED_SOUNDS: Dictionary[StringName, Array] = {
	&"stir_circle": ["stir_circle_1", "stir_circle_2"],
	&"stir_done": ["feed_scrape"],
}


func test_ac_21_1_only_the_hook_calls_vibrate_handheld() -> void:
	var callers: Dictionary[String, bool] = {}
	for path: String in QaFiles.find("res://src", ".gd"):
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			if line.contains("vibrate_handheld("):
				callers[path] = true
	check(callers.has(HOOK), "DeviceHapticsBackend calls vibrate_handheld")
	var stray: PackedStringArray = PackedStringArray()
	for path: String in callers:
		if path != HOOK and not KNOWN.has(path):
			stray.append(path)
	check(stray.is_empty(), "vibrate_handheld outside the haptics hook: %s" % ", ".join(stray))
	for path: String in KNOWN:
		if callers.has(path):
			print("    AC-21.1 known exception still open: %s (%s)" % [path, KNOWN[path]])
		else:
			fail("%s no longer calls vibrate_handheld: remove it from KNOWN in this test" % path)


func test_ac_21_2_haptics_off_reaches_nothing_and_on_reaches_every_moment() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = phone("ac21_2")
	h.seed_save(SliceHarness.mature())
	var s: GameSession = h.launch()
	var bus: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Bus")
	if not check(bus != null, "the Bus autoload is running"):
		return
	var moments: Array[StringName] = []
	moments.assign(Haptics.PATTERNS.keys())
	h.settings.haptics = false
	for m: StringName in moments:
		bus.emit_signal(&"feedback", m)
	check_eq(h.haptics_backend.pulses.size(), 0, "haptics off: no pulse reaches the backend")
	h.settings.haptics = true
	for m: StringName in moments:
		bus.emit_signal(&"feedback", m)
	check_eq(h.haptics_backend.pulses.size(), moments.size(), "haptics on: one pulse per moment")
	for i: int in mini(moments.size(), h.haptics_backend.pulses.size()):
		var p: Dictionary = h.haptics_backend.pulses[i]
		var want: Vector2 = Haptics.PATTERNS[moments[i]]
		check_eq(p["moment"], moments[i], "pulse %d is %s" % [i, moments[i]])
		check_eq(int(p["duration_ms"]), roundi(want.x), "%s duration" % moments[i])
	check(not s.on_feedback(&"no_such_moment"), "an unknown moment never vibrates")


func test_ac_21_4_one_table_of_short_soft_pulses() -> void:
	if not require(&"p4_contracts"):
		return
	check(Haptics.PATTERNS.size() >= 5, "the table has the moments (%d)" % Haptics.PATTERNS.size())
	for m: StringName in Haptics.PATTERNS:
		var p: Vector2 = Haptics.PATTERNS[m]
		check_between(p.x, 1.0, 35.0, "%s lasts 1 to 35 ms (ux §15's firm is the longest)" % m)
		check_between(p.y, 0.05, 1.0, "%s amplitude in (0, 1]" % m)


func test_ac_21_5_every_haptic_moment_also_makes_a_sound() -> void:
	if not require(&"p4_contracts"):
		return
	var silent: PackedStringArray = PackedStringArray()
	for m: StringName in SILENT:
		check(Haptics.PATTERNS.has(m), "%s, exempt by D-112, is still a haptic moment (drop it from SILENT if not)" % m)
		# Silent on purpose: no feedback entry, so on_feedback() plays nothing (feed_tick never becomes ui_tick).
		check(not JarAudio.FEEDBACK.has(m), "%s is silent by D-111 but JarAudio.FEEDBACK maps it to '%s'" % [
			m, JarAudio.FEEDBACK.get(m, "")])
	for m: StringName in Haptics.PATTERNS:
		if SILENT.has(m):
			continue
		if HAND_FEED_SOUNDS.has(m):
			for f: Variant in HAND_FEED_SOUNDS[m]:
				if not FileAccess.file_exists(JarAudio.DIR + f + ".wav"):
					silent.append("%s (%s)" % [m, f])
			continue
		var file: String = JarAudio.FEEDBACK.get(m, "")
		if m == &"poke":
			# The poke's sound comes from Bus.starter_tapped(&"starter"), not the feedback id
			# (audio-direction §3: starter_poke.wav, plus a bubble_pop for each pop it draws).
			file = "starter_poke"
		elif m == &"settle":
			# The settle's sound comes from Bus.feed_moment(&"settle"), not the feedback id (D-083).
			file = JarAudio.FEED[&"settle"]
		elif m == &"lid_free" or m == &"lid_snug" or m == &"jar_lift" or m == &"jar_set_down":
			# D-099: T2 plays lid_free.wav and lid_snug.wav from JarLid's state changes, and D-104:
			# jar_lift.wav and jar_set_down.wav from JarHold's, not from the feedback id, so
			# JarAudio.FEEDBACK doesn't list them (the same shape as settle).
			file = String(m)
		if file.is_empty() or not FileAccess.file_exists(JarAudio.DIR + file + ".wav"):
			silent.append("%s (%s)" % [m, file])
	check(silent.is_empty(), "haptic moments with no sound file: %s" % ", ".join(silent))
