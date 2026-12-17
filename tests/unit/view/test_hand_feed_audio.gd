extends TestCase
## 6C sounds (audio-direction §10.2, D-108, D-111): the hand feed's files, the round robin, one spoonful or
## scoop per SPOON_GAP_S, the pour loops (never stolen, faded on release, POUR_TAP_S for a 1 g tap), the beep
## on the target, the silent hold, tick and bound, SNUG_CLEAR_S before band_snap on the settle and on the
## quick feed's Skip, and a missing file staying silent.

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


func test_every_6c_file_exists() -> void:
	var files: Array[String] = [JarAudio.SCALE_BEEP, JarAudio.SCRAPE]
	files.append_array(JarAudio.LOOPS)
	for base: String in JarAudio.VARIANTS:
		for i: int in JarAudio.VARIANTS[base]:
			files.append("%s_%d" % [base, i + 1])
	for f: String in files:
		check(ResourceLoader.exists(JarAudio.DIR + f + ".wav"), "%s.wav imports" % f)
	check(JarAudio.VARIANTS.has("stir_circle"), "the stir circles are stir_circle_1 and _2 (D-111)")
	check(not JarAudio.VARIANTS.has("feed_stir"), "feed_stir stays the quick feed's one beat")
	check_eq(JarAudio.FEED[&"stir"], "feed_stir", "the quick feed's stir beat is unchanged")


func test_feedback_beeps_on_the_target_and_the_hold_tick_and_bound_are_silent() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	for m: StringName in [&"feed_hold", &"feed_tick", &"feed_bound", &"stir_circle", &"stir_done", &"settle"]:
		a.on_feedback(m)
	check_eq(got, [] as Array[String], "feed_hold, feed_tick, feed_bound, stir_circle, stir_done, settle: no sound")
	a.on_feedback(&"feed_target")
	check_eq(got, ["scale_beep"] as Array[String], "the target beeps once")
	a.free()


func test_variants_round_robin_never_repeat() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	for i: int in 4:
		a.play_variant("stir_circle")
		a.tick(1.0)
	check_eq(got, ["stir_circle_1", "stir_circle_2", "stir_circle_1", "stir_circle_2"] as Array[String], "1, 2, 1, 2")
	got.clear()
	for i: int in 3:
		a.play_land("feed_spoon")
		a.tick(0.3)
	check_eq(got, ["feed_spoon_1", "feed_spoon_2", "feed_spoon_3"] as Array[String], "the spoon's three in turn")
	a.free()


func test_spoon_gap_drops_extra_landings_and_is_shared() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	check(a.play_land("feed_spoon"), "the first landing plays")
	a.tick(JarAudio.SPOON_GAP_S * 0.5)
	check(not a.play_land("feed_flour"), "a scoop inside the gap is dropped (shared with the spoon)")
	a.tick(JarAudio.SPOON_GAP_S * 0.6)
	check(a.play_land("feed_flour"), "after the gap it plays")
	check_eq(got.size(), 2, "two sounds, none queued")
	a.free()


func test_pour_loop_runs_until_stopped_fades_and_is_never_stolen() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	a.start_loop("feed_water")
	check(a.loop_live("feed_water"), "the loop pours")
	a.tick(5.0)
	check(a.loop_live("feed_water"), "a loop has no natural end")
	for i: int in JarAudio.SFX_POOL + 2:
		a.play("feed_spoon_1")
	check(a.loop_live("feed_water"), "a full pool steals one-shots, never the loop")
	a.stop_loop("feed_water")
	check(not a.loop_live("feed_water"), "stopping it starts the fade")
	a.tick(JarAudio.POUR_FADE_S + 0.01)
	var still: bool = false
	for v: JarAudio.Voice in a._sfx:
		if v.file == "feed_water":
			still = true
	check(not still, "its voice is free once the %.2f s fade ends" % JarAudio.POUR_FADE_S)
	a.free()


func test_a_1_g_tap_pours_pour_tap_s_then_fades() -> void:
	await U.tree_ready()
	var a: JarAudio = _audio()
	a.tap_loop("feed_water")
	a.tick(JarAudio.POUR_TAP_S * 0.5)
	check(a.loop_live("feed_water"), "still pouring inside POUR_TAP_S")
	a.tick(JarAudio.POUR_TAP_S * 0.6)
	check(not a.loop_live("feed_water"), "fading after POUR_TAP_S")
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
	# The quick feed's Skip (D-111): its band_snap waits SKIP_FADE_S, and never sooner than the snug clear.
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
	check(a.play("no_such_sound_6c") == null, "no player for a file not in the build")
	check(asked.has("no_such_sound_6c"), "sound_requested still reports it")
	check(not got.has("no_such_sound_6c"), "and voice_started doesn't")
	a.free()
