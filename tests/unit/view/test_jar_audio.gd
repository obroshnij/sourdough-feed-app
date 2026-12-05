extends TestCase
## Audio rules (audio-direction.md §3, §5, §6): which file plays for which beat, buses, that every
## mapped file exists, that JarAudio leaves Master alone (D-081), and that an idle game is silent (D-082).

const U := preload("res://tests/unit/view/view_test_util.gd")


func test_every_mapped_file_exists_and_imports() -> void:
	var files: Array[String] = []
	files.append_array(JarAudio.FEEDBACK.values())
	files.append_array(JarAudio.FEED.values())
	files.append_array(["glass_tink", "starter_poke", "lid_lift", "lid_set", "sheet_open", "sheet_close",
			"smell_swell", "event_chime", "event_chime_soft", "mold_found", "starter_new"])
	for i: int in 6:
		files.append("bubble_pop_%d" % (i + 1))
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


## One idle stretch of the view, frame by frame: World, the camera and JarAudio, never wall time.
func _idle(world: WorldView, seconds: float) -> void:
	var dt: float = 1.0 / 60.0
	for i: int in int(round(seconds / dt)):
		world._process(dt)
		world.rig._process(dt)
		world.audio._process(dt)
