extends TestCase
## Audio rules (audio-direction.md §3, §5, §6): which file plays for which beat, buses, the room
## crossfade, that every mapped file exists, and that JarAudio leaves Master alone (D-081).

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
	for f: String in ["room_day.ogg", "room_night.ogg"]:
		var s: AudioStreamOggVorbis = load(JarAudio.DIR + f) as AudioStreamOggVorbis
		check(s != null and s.loop, "%s loops" % f)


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
	check_eq(JarAudio.bus_for("room_day"), &"Room", "room tone on Room")


func test_room_crossfade_is_equal_power_at_every_night_factor() -> void:
	for n: float in [0.0, 0.25, 0.5, 1.0]:
		var g: Vector2 = JarAudio.room_gains(n)
		check_close(g.x * g.x + g.y * g.y, 1.0, 0.0, 1e-6, "equal power at n=%s" % n)
	check_close(JarAudio.room_gains(0.0).y, 0.0, 0.0, 1e-6, "day: night loop silent")
	check_close(JarAudio.room_gains(1.0).x, 0.0, 0.0, 1e-6, "night: day loop silent")


## D-081: no in-app sound or volume setting. JarAudio has no way to mute or turn down Master, and a running
## JarAudio, room tone included, leaves it unmuted at 0 dB. The phone's buttons and silent switch do the rest.
func test_d_081_jar_audio_leaves_master_at_0_db() -> void:
	await U.tree_ready()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var a := JarAudio.new()
	check(not a.has_method(&"apply_settings") and not a.has_method(&"master_db"), "no settings or volume API")
	tree.root.add_child(a)
	a.room_fade(true, 0.1)
	a.play("ui_tap")
	for i: int in 30:
		a._process(1.0 / 60.0)
	var master: int = AudioServer.get_bus_index(&"Master")
	check(not AudioServer.is_bus_mute(master), "Master unmuted")
	check_close(AudioServer.get_bus_volume_db(master), 0.0, 0.0, 1e-6, "Master at 0 dB")
	for b: StringName in [&"Room", &"Sfx", &"Ui"]:
		var i: int = AudioServer.get_bus_index(b)
		check(i >= 0 and not AudioServer.is_bus_mute(i), "%s unmuted" % b)
		check_close(AudioServer.get_bus_volume_db(i), 0.0, 0.0, 1e-6, "%s at 0 dB" % b)
	a.free()
