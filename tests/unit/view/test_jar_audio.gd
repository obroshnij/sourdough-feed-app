extends TestCase
## Audio rules (audio-direction.md §3, §5, §6): which file plays for which beat, buses, that every
## mapped file exists, that JarAudio leaves Master alone (D-081), that an idle game is silent (D-082), and
## the settle and Skip fades (D-083).

const U := preload("res://tests/unit/view/view_test_util.gd")


func test_every_mapped_file_exists_and_imports() -> void:
	var files: Array[String] = []
	files.append_array(JarAudio.FEEDBACK.values())
	files.append_array(JarAudio.FEED.values())
	files.append_array(JarAudio.LID.values())
	files.append_array([JarAudio.JAR_LIFT, JarAudio.JAR_SET_DOWN])
	files.append_array(["glass_tink", "starter_poke", "sheet_open", "sheet_close",
			"smell_swell", "event_chime", "event_chime_soft", "mold_found", "starter_new"])
	for i: int in 6:
		files.append("bubble_pop_%d" % (i + 1))
	for i: int in JarAudio.THREAD_TICKS:
		files.append(JarAudio.THREAD_TICK % (i + 1))
	for f: String in files:
		check(ResourceLoader.exists(JarAudio.DIR + f + ".wav"), "%s.wav imports" % f)


func test_beats_map_to_their_sounds() -> void:
	check_eq(JarAudio.FEED[&"settle"], "band_snap", "settle snaps the band")
	check_eq(JarAudio.FEED[&"scoop"], "feed_scoop", "scoop")
	check_eq(JarAudio.FEEDBACK[&"tick"], "ui_tick", "tick")
	check(not JarAudio.FEEDBACK.has(&"preview"), "no volume preview: the slider is gone (D-081)")
	check(not JarAudio.FEEDBACK.has(&"poke"), "a poke's pulse has no sound")
	check_eq(JarAudio.event_file(&"mold_found", &"attention"), "mold_found", "mold has its own swell")
	check_eq(JarAudio.event_file(&"first_rise", &"info"), "event_chime_soft", "info chime")
	check_eq(JarAudio.event_file(&"hungry_again", &"nudge"), "event_chime", "nudge chime")
	check_eq(JarAudio.bus_for("ui_tap"), &"Ui", "clicks on Ui")
	check_eq(JarAudio.bus_for("sheet_open"), &"Ui", "sheet air on Ui")
	check_eq(JarAudio.bus_for("feed_pour"), &"Sfx", "feed on Sfx")


## 6B (audio-direction §9.2, D-099): JarHold's lift and set-down, JarLid's events by cause, the thread
## ticks' variant per spot and their 30 ms gap, and the view's own feedback ticks staying quiet.
func test_6b_hold_and_lid_events_play_their_files() -> void:
	await U.tree_ready()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var a := JarAudio.new()
	tree.root.add_child(a)
	a.set_process(false)
	var got: Array[String] = []
	a.voice_started.connect(func(f: String) -> void: got.append(f))
	a.on_hold(JarHold.LIFTING, JarHold.ON_COUNTER)
	a.on_hold(JarHold.HELD, JarHold.LIFTING)
	a.on_hold(JarHold.SETTING_DOWN, JarHold.HELD)
	a.on_hold(JarHold.LIFTING, JarHold.SETTING_DOWN)
	a.on_hold(JarHold.SETTING_DOWN, JarHold.LIFTING)
	a.on_hold(JarHold.ON_COUNTER, JarHold.SETTING_DOWN)
	check_eq(got, ["jar_lift", "jar_set_down"] as Array[String], "one lift, one set-down; a turnaround plays neither")
	got.clear()
	a.tick(1.0)
	for e: StringName in [&"free", &"snug", &"set", &"rest", &"rattle", &"knock"]:
		a.on_lid(e, JarLid.CAUSE_AUTO)
	check_eq(got, ["lid_free", "lid_snug", "lid_set", "lid_rest", "lid_rattle"] as Array[String],
		"each event its file; the knocks are in lid_rattle")
	got.clear()
	a.tick(1.0)
	for e: StringName in [&"free", &"snug", &"tick_3"]:
		a.on_lid(e, JarLid.CAUSE_SNAP)
	check(got.is_empty(), "a snap is silent")
	for e: StringName in [&"free", &"tick_1"]:
		a.on_lid(e, JarLid.CAUSE_PLAYER)
		a.on_lid(e, JarLid.CAUSE_ASSIST)
	check_eq(got.size(), 3, "player and assist trips sound too (the second tick in the same moment is dropped)")
	got.clear()
	a.tick(1.0)
	for k: int in range(1, 8):
		a.tick(JarAudio.THREAD_GAP_S + 0.001)
		a.on_lid(StringName("tick_%d" % k), JarLid.CAUSE_PLAYER)
	check_eq(got, ["lid_thread_tick_2", "lid_thread_tick_3", "lid_thread_tick_4", "lid_thread_tick_1",
		"lid_thread_tick_2", "lid_thread_tick_3", "lid_thread_tick_4"] as Array[String], "tick k plays variant k % 4 + 1")
	got.clear()
	a.tick(1.0)
	a.tick(1.0)
	a.on_lid(&"tick_5", JarLid.CAUSE_AUTO)
	a.on_lid(&"tick_4", JarLid.CAUSE_AUTO)
	a.tick(JarAudio.THREAD_GAP_S * 0.5)
	a.on_lid(&"tick_3", JarLid.CAUSE_AUTO)
	a.tick(JarAudio.THREAD_GAP_S * 0.6)
	a.on_lid(&"tick_2", JarLid.CAUSE_AUTO)
	check_eq(got, ["lid_thread_tick_2", "lid_thread_tick_3"] as Array[String],
		"the first crossing plays; others within THREAD_GAP_S are dropped, never queued")
	got.clear()
	a.tick(1.0)
	a.quiet_feedback = true
	a.on_feedback(&"tick")
	a.quiet_feedback = false
	check(got.is_empty(), "the view's own feedback tick plays no ui_tick")
	a.on_feedback(&"tick")
	check_eq(got, ["ui_tick"] as Array[String], "a UI tick still does")
	check(not JarAudio.FEEDBACK.has(&"lid_free") and not JarAudio.FEEDBACK.has(&"lid_snug"),
		"lid_free and lid_snug come from JarLid, not from FEEDBACK (director)")
	a.free()


## D-081: no in-app sound or volume setting. JarAudio has no way to mute or turn down Master, and a running
## JarAudio leaves it unmuted at 0 dB. The phone's buttons and silent switch do the rest.
func test_d_081_jar_audio_leaves_master_at_0_db() -> void:
	await U.tree_ready()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var a := JarAudio.new()
	check(not a.has_method(&"apply_settings") and not a.has_method(&"master_db"), "no settings or volume API")
	tree.root.add_child(a)
	a.play("ui_tap")
	for i: int in 30:
		a._process(1.0 / 60.0)
	var master: int = AudioServer.get_bus_index(&"Master")
	check(not AudioServer.is_bus_mute(master), "Master unmuted")
	check_close(AudioServer.get_bus_volume_db(master), 0.0, 0.0, 1e-6, "Master at 0 dB")
	for b: StringName in [&"Sfx", &"Ui"]:
		var i: int = AudioServer.get_bus_index(b)
		check(i >= 0 and not AudioServer.is_bus_mute(i), "%s unmuted" % b)
		check_close(AudioServer.get_bus_volume_db(i), 0.0, 0.0, 1e-6, "%s at 0 dB" % b)
	a.free()


## D-082: no background room tone. When nothing happens, nothing plays. JarAudio makes only the Sfx and Ui
## buses and their pools, and World's session_ready path and a resume with no events start no voice: a few
## seconds of frames before and after the resume leave every pool empty. The view is stepped by hand with
## fixed deltas (JarAudio's own clock), never wall time. BubblePops isn't stepped: a pop sounds only when
## the jar draws one, which is something happening on screen (AC-22.8 covers that).
func test_d_082_idle_is_silent() -> void:
	await U.tree_ready()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var world := (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	tree.root.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	var a: JarAudio = world.audio
	var started: Array[String] = []
	a.voice_started.connect(func(file: String) -> void: started.append(file))
	# Only Master, Sfx and Ui exist: no Room bus, and no player on any other bus.
	var names: Array[String] = []
	for i: int in AudioServer.bus_count:
		names.append(String(AudioServer.get_bus_name(i)))
	names.sort()
	check_eq(names, ["Master", "Sfx", "Ui"] as Array[String], "buses are Master, Sfx and Ui only (no Room bus)")
	var players: int = 0
	for c: Node in a.get_children():
		if c is AudioStreamPlayer:
			players += 1
	check_eq(players, JarAudio.SFX_POOL + JarAudio.UI_POOL, "JarAudio has only its Sfx and Ui pools")
	check_eq(a.player_count(&"Sfx"), JarAudio.SFX_POOL, "Sfx pool")
	check_eq(a.player_count(&"Ui"), JarAudio.UI_POOL, "Ui pool")
	# Launch: the Session boots, and binding a booted Session runs World's session_ready path.
	var harness := SliceHarness.new("t2_d082")
	check_eq(harness.seed_save(SliceHarness.mature()), OK, "seed save")
	var s: GameSession = harness.launch()
	check(s.is_booted(), "the Session booted")
	world.bind_session(s)
	_idle(world, 3.0)
	# Back after 10 minutes: no event to answer.
	var summary: CatchUpResult = harness.resume_at(SliceHarness.T0 + 600)
	check(summary.events.is_empty(), "the resume has no events")
	check_eq(harness.count(&"event_raised"), 0, "no event raised")
	_idle(world, 3.0)
	check_eq(started, [] as Array[String], "no voice started after session_ready and a resume")
	check_eq(a.live_count(&"Sfx"), 0, "nothing sounding on Sfx")
	check_eq(a.live_count(&"Ui"), 0, "nothing sounding on Ui")
	for c: Node in a.get_children():
		var p: AudioStreamPlayer = c as AudioStreamPlayer
		if p != null:
			check(p.stream == null, "no stream was ever loaded on a %s player" % p.bus)
	harness.dispose()
	world.free()


## D-083, a normal settle (audio-direction §5): feed_stir (1.8 s) is still sounding when the settle comes
## 1.2 s in, and band_snap starts at the settle while the stir fades out over 120 ms.
func test_d_083_a_normal_settle_snaps_at_once_over_the_stir_fade() -> void:
	var a: JarAudio = await _audio()
	var started: Array[String] = []
	a.voice_started.connect(func(file: String) -> void: started.append(file))
	a.on_feed(&"stir")
	a.tick(1.2)
	var i: int = a.voices(&"Sfx").find("feed_stir")
	check(i >= 0, "the stir is still sounding at the settle")
	a.on_feed(&"settle")
	check_eq(started, ["feed_stir", "band_snap"] as Array[String], "band_snap starts at the settle")
	a.tick(JarAudio.SETTLE_FADE_S * 0.5)
	if i >= 0:
		check(a.voice_db(&"Sfx", i) < -3.0, "the stir is fading (%.1f dB)" % a.voice_db(&"Sfx", i))
	a.tick(JarAudio.SETTLE_FADE_S * 0.5 + 0.001)
	check_eq(a.voices(&"Sfx").count("feed_stir"), 0, "the stir is gone 120 ms after the settle")
	check_eq(a.voices(&"Sfx").count("band_snap"), 1, "the snap plays on")
	a.free()


## D-083, Skip at its worst moment (audio-direction §5): 0.53 s in, on the discard plop, before the stir.
## The plop fades out over 80 ms and band_snap starts as the fade ends, never at the tap, so the two
## never sound together.
func test_d_083_skip_on_the_discard_plop_snaps_80_ms_later() -> void:
	var a: JarAudio = await _audio()
	var started: Array[String] = []
	a.voice_started.connect(func(file: String) -> void: started.append(file))
	a.on_feed(&"discard")
	a.tick(0.53)
	var i: int = a.voices(&"Sfx").find("feed_discard")
	check(i >= 0, "the plop is sounding 0.53 s in")
	a.on_feed_skip()
	a.on_feed(&"settle")
	check(not started.has("band_snap"), "no band_snap at the tap")
	var waited: float = 0.0
	var mid_db: float = 0.0
	var overlap: bool = false
	while not started.has("band_snap") and waited < 0.5:
		a.tick(0.001)
		waited += 0.001
		if i >= 0 and absf(waited - 0.04) < 0.0005:
			mid_db = a.voice_db(&"Sfx", i)
		var v: PackedStringArray = a.voices(&"Sfx")
		if v.has("band_snap") and v.has("feed_discard"):
			overlap = true
	check(started.has("band_snap"), "band_snap starts")
	check_between(waited, JarAudio.SKIP_FADE_S - 1e-6, JarAudio.SKIP_FADE_S + 0.0015,
		"band_snap starts 80 ms after the tap")
	check(mid_db < -3.0, "the plop fades rather than cuts (%.1f dB halfway)" % mid_db)
	check(not a.voices(&"Sfx").has("feed_discard"), "the plop is gone when the snap starts")
	check(not overlap, "the plop and the snap never sound together")
	a.free()


## D-083: on a Skip every feed sound still playing fades (hooch, discard, scoop, pour and stir), not only
## the stir. A Skip with nothing playing still snaps 80 ms after the tap.
func test_d_083_skip_fades_every_feed_sound() -> void:
	var a: JarAudio = await _audio()
	var started: Array[String] = []
	a.voice_started.connect(func(file: String) -> void: started.append(file))
	for step: StringName in [&"hooch", &"discard", &"scoop", &"pour", &"stir"]:
		a.on_feed(step)
	a.tick(0.1)
	check_eq(a.live_count(&"Sfx"), 5, "five feed sounds at once")
	a.on_feed_skip()
	a.on_feed(&"settle")
	a.tick(JarAudio.SKIP_FADE_S - 0.001)
	check_eq(a.live_count(&"Sfx"), 5, "all five are still fading just before 80 ms")
	var louder: int = 0
	for k: int in JarAudio.SFX_POOL:
		if a.voices(&"Sfx")[k] != "" and a.voice_db(&"Sfx", k) > -20.0:
			louder += 1
	check_eq(louder, 0, "every one of them has faded below -20 dB")
	check(not started.has("band_snap"), "no snap yet")
	a.tick(0.002)
	check_eq(Array(a.voices(&"Sfx")).filter(func(f: String) -> bool: return f != ""), ["band_snap"],
		"at 80 ms the feed sounds are gone and only the snap plays")
	a.tick(2.0)
	started.clear()
	a.on_feed_skip()
	a.on_feed(&"settle")
	a.tick(JarAudio.SKIP_FADE_S - 0.001)
	check(started.is_empty(), "nothing playing: still no snap before 80 ms")
	a.tick(0.002)
	check_eq(started, ["band_snap"] as Array[String], "and the snap at 80 ms")
	a.free()


## A JarAudio in the tree with its own processing off, so only tick() moves its clock.
func _audio() -> JarAudio:
	await U.tree_ready()
	var a := JarAudio.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	a.set_process(false)
	return a


## One idle stretch of the view, frame by frame: World, the camera and JarAudio, never wall time.
func _idle(world: WorldView, seconds: float) -> void:
	var dt: float = 1.0 / 60.0
	for i: int in int(round(seconds / dt)):
		world._process(dt)
		world.rig._process(dt)
		world.audio._process(dt)
