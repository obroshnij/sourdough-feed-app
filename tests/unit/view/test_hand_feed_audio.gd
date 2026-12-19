extends TestCase
## 6D sounds at the counter (audio-direction §11.2, D-116): the counter's files, the stir circles' round robin
## and their SPOON_GAP_S, the four pour loops (never stolen, faded over POUR_FADE_S, POUR_TAP_S for a tap, the
## level from the stream's rate), lid_bump through FEEDBACK, the silent hold, tick and bound, SNUG_CLEAR_S before
## band_snap on the settle and the Skip, the retired quick-feed beats staying silent, and a missing file staying
## silent.

const U := preload("res://tests/unit/view/view_test_util.gd")

var got: Array[String] = []
var asked: Array[String] = []


func _audio() -> JarAudio:
	var a := JarAudio.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	a.set_process(false)
	got.clear()
	asked.clear()
	a.voice_started.connect(func(f: String) -> void: got.append(f))
	a.sound_requested.connect(func(f: String) -> void: asked.append(f))
	a.tick(1.0)
	return a


## The counter's files (moved from 6C's test_every_6c_file_exists for sound-6d's retire, ab4b20a).
func test_every_6d_file_exists() -> void:
	var files: Array[String] = [JarAudio.SCALE_BEEP, JarAudio.SCRAPE, JarAudio.FEEDBACK[&"lid_bump"],
			JarAudio.FEED[&"settle"]]
	files.append_array(JarAudio.LOOPS)
	for base: String in JarAudio.VARIANTS:
		for i: int in JarAudio.VARIANTS[base]:
			files.append("%s_%d" % [base, i + 1])
	for flour: StringName in SimConstants.FLOURS:
		files.append(JarAudio.BAG_TIP % String(flour))
	for f: String in files:
		check(ResourceLoader.exists(JarAudio.DIR + f + ".wav"), "%s.wav imports" % f)
	check_eq(JarAudio.LOOPS, ["hooch_pour", "feed_water", "starter_pour", "flour_pour"] as Array[String],
		"the jar's hooch and starter, the jug's water, the bags' flour")
	check_eq(JarAudio.VARIANTS, {"stir_circle": 2} as Dictionary[String, int], "only the stir circles have variants")
	check_eq(JarAudio.FEED, {&"settle": "band_snap"} as Dictionary[StringName, String], "6D keeps only the settle")
	check_close(JarAudio.POUR_FADE_S, 0.12, 0.0, 1e-9, "a loop fades with the stream's 120 ms tail")
	for gone: String in ["feed_hooch", "feed_discard", "feed_scoop", "feed_pour", "feed_stir", "feed_spoon",
			"feed_flour"]:
		check(not JarAudio.FEED.values().has(gone) and not JarAudio.VARIANTS.has(gone), "%s is not played" % gone)


func test_feedback_lid_bump_sounds_and_the_hold_tick_and_bound_are_silent() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	for m: StringName in [&"feed_hold", &"feed_tick", &"feed_bound", &"stir_circle", &"stir_done", &"settle",
			&"feed_target"]:
		a.on_feedback(m)
	check_eq(got, [] as Array[String], "feed_hold, feed_tick, feed_bound, stir_circle, stir_done, settle, feed_target: none")
	a.on_feedback(&"lid_bump")
	check_eq(got, ["lid_bump"] as Array[String], "a prop meeting the lid bumps once")
	a.free()


func test_the_retired_quick_feed_beats_play_nothing() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	for step: StringName in [&"hooch", &"discard", &"scoop", &"pour", &"stir"]:
		a.on_feed(step)
	a.tick(0.5)
	check_eq(got, [] as Array[String], "the quick feed's five beats are gone (D-116)")
	a.free()


## Moved from 6C's test for sound-6d's retire (ab4b20a): the stir circles alone now.
func test_variants_round_robin_never_repeat() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	for i: int in 4:
		a.play_variant("stir_circle")
		a.tick(1.0)
	check_eq(got, ["stir_circle_1", "stir_circle_2", "stir_circle_1", "stir_circle_2"] as Array[String], "1, 2, 1, 2")
	got.clear()
	for i: int in 3:
		a.play_land("stir_circle")
		a.tick(JarAudio.SPOON_GAP_S + 0.05)
	check_eq(got, ["stir_circle_1", "stir_circle_2", "stir_circle_1"] as Array[String], "play_land takes turns too")
	a.free()


## Moved from 6C's test for sound-6d's retire (ab4b20a): a fast stir drops circles inside the gap.
func test_spoon_gap_drops_extra_circles() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	check(a.play_land("stir_circle"), "the first circle plays")
	a.tick(JarAudio.SPOON_GAP_S * 0.5)
	check(not a.play_land("stir_circle"), "a circle inside the gap is dropped, never queued")
	a.tick(JarAudio.SPOON_GAP_S * 0.6)
	check(a.play_land("stir_circle"), "after the gap it plays")
	check_eq(got.size(), 2, "two sounds, none queued")
	a.free()


func test_every_pour_loop_runs_until_stopped_fades_and_is_never_stolen() -> void:
	await U.tree_ready()
	for f: String in JarAudio.LOOPS:
		var a: JarAudio = _audio()
		a.start_loop(f)
		check(a.loop_live(f), "%s pours" % f)
		a.tick(5.0)
		check(a.loop_live(f), "%s has no natural end" % f)
		for i: int in JarAudio.SFX_POOL + 2:
			a.play("stir_circle_1")
		check(a.loop_live(f), "a full pool steals one-shots, never %s" % f)
		a.stop_loop(f)
		check(not a.loop_live(f), "stopping %s starts the fade" % f)
		a.tick(JarAudio.POUR_FADE_S - 0.01)
		check(Array(a.voices(&"Sfx")).has(f), "%s still fading just before %.2f s" % [f, JarAudio.POUR_FADE_S])
		a.tick(0.02)
		check(not Array(a.voices(&"Sfx")).has(f), "%s's voice is free once the fade ends" % f)
		a.free()


func test_a_tap_pours_pour_tap_s_then_fades() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	a.tap_loop("flour_pour")
	a.tick(JarAudio.POUR_TAP_S * 0.5)
	check(a.loop_live("flour_pour"), "still pouring inside POUR_TAP_S")
	a.tick(JarAudio.POUR_TAP_S * 0.6)
	check(not a.loop_live("flour_pour"), "fading after POUR_TAP_S")
	a.free()


## audio-direction §11.2: a loop's level is clamp(10 log10(rate / 30), -12, 0) dB, and a fade works under it.
func test_a_loops_level_follows_its_streams_rate() -> void:
	check_close(JarAudio.loop_rate_db(30.0), 0.0, 0.0, 1e-6, "30 g/s is full")
	check_close(JarAudio.loop_rate_db(60.0), 0.0, 0.0, 1e-6, "never louder than full")
	check_close(JarAudio.loop_rate_db(3.0), -10.0, 0.0, 1e-4, "3 g/s is -10 dB")
	check_close(JarAudio.loop_rate_db(1.0), -12.0, 0.0, 1e-6, "1 g/s sits on the -12 dB floor")
	check_close(JarAudio.loop_rate_db(0.0), -12.0, 0.0, 1e-6, "no rate is the floor, not silence")
	await U.tree_ready()
	var a: JarAudio = _audio()
	a.start_loop("starter_pour")
	var i: int = a.voices(&"Sfx").find("starter_pour")
	check(i >= 0, "the starter pours")
	a.set_loop_rate("starter_pour", 10.0)
	check_close(a.voice_db(&"Sfx", i), JarAudio.loop_rate_db(10.0), 0.0, 1e-3, "10 g/s is %.2f dB" % a.voice_db(&"Sfx", i))
	a.set_loop_rate("feed_water", 30.0)
	check_close(a.voice_db(&"Sfx", i), JarAudio.loop_rate_db(10.0), 0.0, 1e-3, "another loop's rate leaves it alone")
	a.stop_loop("starter_pour")
	a.tick(JarAudio.POUR_FADE_S * 0.5)
	check(a.voice_db(&"Sfx", i) < JarAudio.loop_rate_db(10.0) - 3.0, "the fade starts from its level (%.1f dB)" %
		a.voice_db(&"Sfx", i))
	a.free()


func test_snug_clear_holds_band_snap_on_the_settle_and_on_the_skip() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	a.on_lid(&"snug", JarLid.CAUSE_PLAYER)
	a.tick(0.01)
	a.on_feed(&"settle")
	check(not got.has("band_snap"), "the settle 10 ms after lid_snug waits")
	a.tick(JarAudio.SNUG_CLEAR_S)
	check(got.has("band_snap"), "band_snap starts SNUG_CLEAR_S after lid_snug")
	got.clear()
	a.tick(1.0)
	# "Do it for me"'s Skip: its band_snap waits SKIP_FADE_S, and never sooner than the snug clear.
	a.on_lid(&"snug", JarLid.CAUSE_ASSIST)
	a.on_feed_skip()
	a.on_feed(&"settle")
	var wait: float = maxf(JarAudio.SKIP_FADE_S, JarAudio.SNUG_CLEAR_S)
	a.tick(wait - 0.005)
	check(not got.has("band_snap"), "the Skip's snap waits")
	a.tick(0.01)
	check(got.has("band_snap"), "then it plays")
	a.free()


func test_a_missing_file_is_asked_for_and_silent() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	check(a.play("no_such_sound_6d") == null, "no player for a file not in the build")
	check(asked.has("no_such_sound_6d"), "sound_requested still reports it")
	check(not got.has("no_such_sound_6d"), "and voice_started doesn't")
	a.free()
