extends TestCase
## T2's last Phase 4 rows (test-plan §3A, D-069 final round):
## - AC-22.7 voice limits, AC-22.8 pop sounds only for drawn pops, D-081 Master stays unmuted at 0 dB (AC-22.4
##   and AC-22.5 removed) while haptics follow their own setting, AC-22.9 the event chime waits for
##   Bus.event_presented.
## - AC-17.5 the consistency spoon and the development orbit, AC-23.3 World hidden under an opaque sheet.
## A headless run skips real playback (OD-44), so the sound checks read JarAudio's own voice books
## (its clock, each voice's file, start, end and fade), which govern playback on the phone too.
## World, camera, audio and pops are stepped by hand with fixed deltas.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
const FEED_STEPS: Array[StringName] = [&"hooch", &"discard", &"scoop", &"pour", &"stir", &"settle"]
const CHIMES: Array[String] = ["event_chime", "event_chime_soft", "mold_found"]
## T3's AC-23.3 seam: a zero-height jar region while a full sheet covers the jar.
const COVERED: Rect2 = Rect2(0.0, 52.0, 390.0, 0.0)
const FREE: Rect2 = Rect2(0.0, 120.0, 390.0, 520.0)

var world: WorldView
var bus: Node
var started: Array[String] = []
var drawn: int = 0
var harness: SliceHarness = null


func before_each() -> void:
	await U.tree_ready()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	bus = tree.root.get_node(^"Bus")
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	tree.root.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	started.clear()
	drawn = 0
	world.audio.voice_started.connect(_on_voice)
	world.jar.pops.popped.connect(_on_popped)


func after_each() -> void:
	if harness != null:
		harness.dispose()
		harness = null
	# Freed now, not queued: a World waiting for the end of the frame still hears Bus.
	world.free()
	var m: int = AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(m, false)
	AudioServer.set_bus_volume_db(m, 0.0)


func _on_voice(file: String) -> void:
	started.append(file)


func _on_popped(_serial: int) -> void:
	drawn += 1


## One frame for everything this view runs.
func _frame(dt: float = DT) -> void:
	world._process(dt)
	world.rig._process(dt)
	world.jar.pops.advance(dt)
	world.audio._process(dt)


func _frames(seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		_frame()


func _count(prefix: String) -> int:
	var n: int = 0
	for f: String in started:
		if f.begins_with(prefix):
			n += 1
	return n


static func _active() -> VisualParams:
	var v := VisualParams.new()
	v.level_m = 0.030
	v.rise = 1.6
	v.dome = 0.4
	v.activity = 1.0
	v.bubble_density = 1.0
	v.bubble_size = 0.5
	v.time_override = 0.0
	return v


## A 20 s time-lapse of the active starter (the onboarding demo's path, which keeps orbit on).
static func _lapse() -> CatchUpResult:
	var r := CatchUpResult.new()
	for i: int in 2:
		var k := TimeLapseKeyframe.new()
		k.at_unix = 1795651200 + i * 3600
		k.visuals = _active()
		k.state = &"active"
		r.keyframes.append(k)
	r.playback_s = 20.0
	r.play_time_lapse = true
	return r


func _length(file: String) -> float:
	return (load(JarAudio.DIR + file + ".wav") as AudioStream).get_length()


# ------------------------------------------------------------------ AC-22.7

func test_ac_22_7_pools_never_exceed_6_sfx_2_ui_under_100_pokes_then_a_feed() -> void:
	var a: JarAudio = world.audio
	var poke_s: float = _length("starter_poke")
	print("    starter_poke %.3f s, ui_tap %.3f s" % [poke_s, _length("ui_tap")])
	var max_sfx: int = 0
	var max_ui: int = 0
	for i: int in 100:
		bus.emit_signal(&"starter_tapped", &"starter" if i % 4 != 3 else &"glass")
		bus.emit_signal(&"feedback", &"tap")
		a.tick(0.01)
		max_sfx = maxi(max_sfx, a.live_count(&"Sfx"))
		max_ui = maxi(max_ui, a.live_count(&"Ui"))
	check(_count("starter_poke") + _count("glass_tink") > 0, "pokes sound")
	check(max_sfx <= JarAudio.SFX_POOL, "Sfx never above 6 at once, max %d" % max_sfx)
	check(max_ui <= JarAudio.UI_POOL, "Ui never above 2 at once, max %d" % max_ui)
	check_eq(max_sfx, mini(JarAudio.SFX_POOL, ceili(poke_s / 0.01)), "100 pokes in 1 s fill the Sfx pool")
	check_eq(max_ui, JarAudio.UI_POOL, "a tap every 10 ms fills the Ui pool")
	var max_pops: int = 0
	for s: StringName in FEED_STEPS:
		bus.emit_signal(&"feed_moment", s)
		for j: int in 30:
			world.jar.pops.popped.emit(j)
			_frame(0.01)
			max_sfx = maxi(max_sfx, a.live_count(&"Sfx"))
			max_pops = maxi(max_pops, a.live_pops())
	check(max_sfx <= JarAudio.SFX_POOL, "the feed on top of the pokes stays within 6, max %d" % max_sfx)
	check(max_pops <= JarAudio.MAX_POPS, "never more than 2 pops, max %d" % max_pops)
	check_eq(AudioServer.get_bus_index("Room"), -1, "no Room bus (D-082)")
	var players: int = 0
	for c: Node in a.get_children():
		if c is AudioStreamPlayer:
			players += 1
	check_eq(players, JarAudio.SFX_POOL + JarAudio.UI_POOL, "every player is in the Sfx or Ui pool")
	check_eq(a.player_count(&"Sfx"), JarAudio.SFX_POOL, "no Sfx player was added")
	check_eq(a.player_count(&"Ui"), JarAudio.UI_POOL, "no Ui player was added")


func test_ac_22_7_a_full_pool_stops_its_oldest_voice_with_a_40_ms_fade() -> void:
	var a: JarAudio = world.audio
	var fill: Array[String] = ["feed_stir", "feed_pour", "smell_swell", "mold_found", "starter_new", "feed_scoop"]
	for f: String in fill:
		check(_length(f) > 0.2, "%s outlasts the test (%.2f s)" % [f, _length(f)])
		a.play(f)
		a.tick(0.001)
	check_eq(a.live_count(&"Sfx"), 6, "pool full")
	check_eq(a.voices(&"Sfx")[0], "feed_stir", "voice 0 is the oldest")
	started.clear()
	a.play("glass_tink")
	check_eq(a.live_count(&"Sfx"), 6, "still 6 voices: the new one waits for the fade")
	check(not started.has("glass_tink"), "the new sound doesn't start on top of a full pool")
	a.tick(0.02)
	var db: float = a.voice_db(&"Sfx", 0)
	check(db < -1.0 and db > JarAudio.SILENT_DB, "the oldest is fading at 20 ms, %.1f dB" % db)
	check_eq(a.voices(&"Sfx")[0], "feed_stir", "and still sounding")
	for i: int in range(1, 6):
		check_close(a.voice_db(&"Sfx", i), 0.0, 0.0, 1e-6, "voice %d untouched" % i)
	a.tick(0.021)
	check_eq(a.voices(&"Sfx")[0], "glass_tink", "after 40 ms the oldest is gone and the new sound has its player")
	check_eq(started, ["glass_tink"] as Array[String], "it started once")
	check_eq(a.voices(&"Sfx").slice(1), PackedStringArray(fill.slice(1)), "the other 5 play on")
	check_eq(a.live_count(&"Sfx"), 6, "never more than 6")


func test_ac_22_7_at_most_two_bubble_pops_at_once() -> void:
	var a: JarAudio = world.audio
	a.pops_muted = false
	var max_pops: int = 0
	for i: int in 40:
		a.play_pop(i)
		a.tick(0.005)
		max_pops = maxi(max_pops, a.live_pops())
	check_eq(max_pops, JarAudio.MAX_POPS, "pops cap at 2")
	check(_count("bubble_pop") >= 2, "pops did play (%d)" % _count("bubble_pop"))


# ------------------------------------------------------------------ AC-22.8

func test_ac_22_8_a_pop_sounds_only_for_a_pop_the_view_draws() -> void:
	world.set_visuals(_active())
	_frames(30.0)
	print("    active: %d pops drawn, %d pop sounds in 30 s" % [drawn, _count("bubble_pop")])
	check(drawn >= 5, "an active starter draws pops (%d)" % drawn)
	check_eq(_count("bubble_pop"), drawn, "one sound per drawn pop")
	var cases: Dictionary[String, VisualParams] = {}
	var hooch: VisualParams = _active()
	hooch.hooch_depth = 0.5
	cases["hooch"] = hooch
	var mold: VisualParams = _active()
	mold.mold = 1.0
	cases["mold"] = mold
	var still: VisualParams = _active()
	still.activity = 0.0
	cases["still"] = still
	for label: String in cases:
		world.set_visuals(cases[label])
		drawn = 0
		started.clear()
		_frames(30.0)
		check_eq(drawn, 0, "%s: no pop drawn" % label)
		check_eq(_count("bubble_pop"), 0, "%s: no pop sound" % label)


func test_ac_22_8_no_pop_sound_under_a_sheet_the_feed_the_smell_or_the_time_lapse() -> void:
	world.set_visuals(_active())
	var conditions: Array[String] = ["sheet", "feed", "smell", "time_lapse"]
	for label: String in conditions:
		match label:
			"sheet":
				bus.emit_signal(&"sheet_opened", &"inspect")
			"feed":
				bus.emit_signal(&"feed_moment", &"scoop")
			"smell":
				bus.emit_signal(&"smell_moment_started")
			"time_lapse":
				world.play_demo(_lapse())
		check(world.audio.pops_muted, "%s: pops muted at once" % label)
		drawn = 0
		started.clear()
		for i: int in 10:
			if label == "feed":
				bus.emit_signal(&"feed_moment", &"stir")
			world.jar.pops.popped.emit(i)
			_frames(1.0)
		check(drawn >= 10, "%s: pops are still drawn (%d)" % [label, drawn])
		check_eq(_count("bubble_pop"), 0, "%s: no pop sound" % label)
		match label:
			"sheet":
				bus.emit_signal(&"sheet_closed", &"inspect")
			"feed":
				bus.emit_signal(&"feed_moment", &"settle")
				_frames(10.0)
			"smell":
				bus.emit_signal(&"smell_moment_finished")
				# 6B: no new pop while the lid goes back on (audio-direction §9.2).
				check(world.audio.pops_muted, "smell: still muted while the lid goes back on")
				_frames(JarLid.UNSCREW_S + JarLid.CARRY_S)
			"time_lapse":
				world.skip_time_lapse()
				_frame()
		_frame()
		check(not world.audio.pops_muted, "%s: pops sound again after it ends" % label)
		started.clear()
		world.jar.pops.popped.emit(99)
		check_eq(_count("bubble_pop"), 1, "%s: a drawn pop sounds again" % label)


# ------------------------------------------------------------------ D-081 (AC-22.4 and AC-22.5 removed)

## D-081: the phone controls the sound, so nothing in the game mutes or turns down Master. A settings.cfg from
## before D-081 that still says sound off boots with Master unmuted at 0 dB, and Master stays there through a
## feed, a smell, pokes, the time-lapse and a settings save. Haptics follow their own setting,
## and haptics off keeps every sound.
func test_d_081_master_stays_at_0_db_and_haptics_are_separate() -> void:
	harness = SliceHarness.new("t2_d081")
	check_eq(harness.seed_save(SliceHarness.mature()), OK, "seed save")
	var old := ConfigFile.new()
	old.set_value(SettingsStore.SECTION, "sound", false)
	old.set_value(SettingsStore.SECTION, "haptics", true)
	check_eq(old.save(harness.path("settings.cfg")), OK, "an older settings.cfg that says sound off")
	var s: GameSession = harness.launch()
	check(harness.settings.haptics, "its haptics value loads")
	world.bind_session(s)
	var master: int = AudioServer.get_bus_index(&"Master")
	check(not AudioServer.is_bus_mute(master), "Master is unmuted after boot, whatever the old file said")
	check_close(AudioServer.get_bus_volume_db(master), 0.0, 0.0, 1e-6, "Master is at 0 dB after boot")
	for b: StringName in [&"Sfx", &"Ui"]:
		check_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(b)), &"Master", "%s routes into Master" % b)
	started.clear()
	var pulses: int = harness.haptics_backend.pulses.size()
	bus.emit_signal(&"feedback", &"mix")
	for step: StringName in FEED_STEPS:
		bus.emit_signal(&"feed_moment", step)
		_frames(0.3)
	bus.emit_signal(&"smell_moment_started")
	_frames(0.6)
	bus.emit_signal(&"smell_moment_finished")
	for i: int in 3:
		bus.emit_signal(&"starter_tapped", &"starter")
		bus.emit_signal(&"feedback", &"poke")
	bus.emit_signal(&"feedback", &"tap")
	world.play_demo(_lapse())
	_frames(3.0)
	check(not AudioServer.is_bus_mute(master) and is_zero_approx(AudioServer.get_bus_volume_db(master)),
		"Master stays unmuted at 0 dB through a feed, a smell, pokes and the time-lapse")
	check(started.size() >= 8, "the sounds run (%d)" % started.size())
	check_eq(harness.haptics_backend.pulses.size() - pulses, 5, "haptics fire: mix, 3 pokes, tap")
	# Haptics off keeps every sound.
	harness.settings.haptics = false
	check_eq(s.save_settings(), OK, "settings saved")
	check(not AudioServer.is_bus_mute(master) and is_zero_approx(AudioServer.get_bus_volume_db(master)),
		"a settings save (Bus.settings_changed) leaves Master alone")
	pulses = harness.haptics_backend.pulses.size()
	started.clear()
	bus.emit_signal(&"feedback", &"tap")
	bus.emit_signal(&"starter_tapped", &"starter")
	check_eq(started, ["ui_tap", "starter_poke"] as Array[String], "haptics off: the sounds still play")
	check_eq(harness.haptics_backend.pulses.size(), pulses, "and no pulse")
	var saved := SettingsStore.new(harness.path("settings.cfg"))
	saved.load_settings()
	check(not saved.haptics, "the haptics setting persists in settings.cfg")
	var cfg := ConfigFile.new()
	check_eq(cfg.load(harness.path("settings.cfg")), OK, "settings.cfg reads")
	check(not cfg.has_section_key(SettingsStore.SECTION, "sound"), "the save dropped the old sound key")


# ------------------------------------------------------------------ D-083

## D-083: with the settle beat at its place in UiRoot's timeline (after the stir beat), the lid is back on
## within one automatic trip (JarLid.UNSCREW_S + CARRY_S, 6B) of the settle and the feed visuals end long
## before FeedMoment.TIMEOUT_S. Without it (the old sequence) the lid stays off until the timeout. The beats
## go out at UiRoot's own times (FEED_BEATS, a later feed with no hooch) and the view is stepped by hand
## with fixed deltas.
func test_d_083_the_settle_lowers_the_lid_long_before_the_timeout() -> void:
	var settle_at: float = 0.0
	for beat: Array in UiRoot.FEED_BEATS:
		settle_at += float(beat[1])
	var fixed: Vector3 = _run_feed(true)
	var old: Vector3 = _run_feed(false)
	print("    with settle: lid down at %.2f s, done at %.2f s; without: lid down at %.2f s, done at %.2f s"
		% [fixed.y, fixed.z, old.y, old.z])
	var trip: float = JarLid.UNSCREW_S + JarLid.CARRY_S
	check(fixed.x >= 2.0 - 1e-6, "the lid comes off during the feed (t %.2f)" % fixed.x)
	check_between(fixed.y, settle_at, settle_at + trip + 2.0 * DT,
		"the lid is back on %.1f s after the settle beat" % trip)
	check_between(fixed.z, settle_at, FeedMoment.TIMEOUT_S - 1.0, "the feed visuals end well before the timeout")
	check(old.y >= FeedMoment.TIMEOUT_S, "without the settle beat the lid waits for the 8 s timeout (%.2f s)" % old.y)


## D-083 under reduce motion: the settle (the only beat UiRoot sends) plays band_snap at once and leaves
## the feed visuals off: no band overshoot, no level wobble, and the lid stays down (ux §8).
func test_d_083_reduce_motion_settle_plays_band_snap_and_moves_nothing() -> void:
	world.set_reduce_motion(true)
	started.clear()
	bus.emit_signal(&"feed_moment", &"settle")
	check_eq(started, ["band_snap"] as Array[String], "band_snap plays at once")
	check(not world.feed.active(), "the feed visuals don't start")
	var moved: bool = false
	for i: int in 60:
		_frame()
		var f: FeedMoment = world.feed
		if f.active() or world.lid.t > 0.0 or not is_equal_approx(f.rise_mul, 1.0) or not is_equal_approx(f.band_t, 1.0):
			moved = true
	check(not moved, "nothing moves for a second after the settle")


## Emits the feed beats at UiRoot's times, plus the settle after the stir beat when asked, and steps the
## view for 12 s. Returns x: the lid's furthest trip (JarLid.t, 2 = off), y: when it is back on after the
## last beat, z: when the feed visuals end, in seconds from the first beat (-1 when it never happens).
func _run_feed(with_settle: bool) -> Vector3:
	var times: Array[float] = []
	var steps: Array[StringName] = []
	var t: float = 0.0
	for beat: Array in UiRoot.FEED_BEATS:
		times.append(t)
		steps.append(beat[0])
		t += float(beat[1])
	if with_settle:
		times.append(t)
		steps.append(&"settle")
	var next: int = 0
	var now: float = 0.0
	var out := Vector3(0.0, -1.0, -1.0)
	while now < 12.0:
		while next < steps.size() and times[next] <= now + 1e-6:
			bus.emit_signal(&"feed_moment", steps[next])
			next += 1
		_frame()
		now += DT
		var f: FeedMoment = world.feed
		out.x = maxf(out.x, world.lid.t)
		if next == steps.size() and out.y < 0.0 and out.x > 0.5 and world.lid.is_on():
			out.y = now
		if next == steps.size() and out.z < 0.0 and not f.active():
			out.z = now
	return out


# ------------------------------------------------------------------ AC-22.9

func test_ac_22_9_no_chime_until_the_event_is_presented() -> void:
	harness = SliceHarness.new("t2_ac22_9")
	check_eq(harness.seed_save(SliceHarness.mature()), OK, "seed save")
	var s: GameSession = harness.launch()
	world.bind_session(s)
	started.clear()
	var summary: CatchUpResult = harness.resume_at(SliceHarness.T0 + 3 * SliceHarness.DAY)
	_frames(1.0)
	var raised: int = harness.count(&"event_raised")
	print("    catch-up: %d events in the summary, %d event_raised" % [summary.events.size(), raised])
	check(summary.events.size() + raised > 0, "the catch-up raised events")
	for c: String in CHIMES:
		check_eq(_count(c), 0, "no %s during the catch-up" % c)
	var ev := SimEvent.new()
	ev.id = &"hungry_again"
	ev.tier = &"nudge"
	bus.emit_signal(&"sheet_opened", &"journal")
	s.event_raised.emit(ev)
	_frames(0.5)
	check_eq(_count("event_chime"), 0, "no chime for an event raised behind an open sheet")
	bus.emit_signal(&"sheet_closed", &"journal")
	_frames(0.5)
	check_eq(_count("event_chime"), 0, "nor when the sheet closes, before the card shows")
	started.clear()
	bus.emit_signal(&"event_presented", ev.id, ev.tier)
	check_eq(started, ["event_chime"] as Array[String], "one chime when the card is presented")
	started.clear()
	bus.emit_signal(&"event_presented", &"first_rise", &"info")
	bus.emit_signal(&"event_presented", &"mold_found", &"attention")
	check_eq(started, ["event_chime_soft", "mold_found"] as Array[String], "the soft chime for info, the dark swell for mold")


# ------------------------------------------------------------------ AC-17.5

## 6B (architecture §15.7, D-079): the view into the jar holds the lid, and the camera leaves once the lid is
## JarLid trip LID_LEAD_T along, so the move takes FOCUS_S after that lead instead of from the tap. The spoon
## holds the lid too and starts once it is off.
func test_ac_17_5_consistency_reaches_the_mouth_500_ms_after_the_lid_lead_and_a_spoon_lifts_a_strand() -> void:
	check_eq(Inspection.CAMERA_TARGETS[&"consistency"], &"top", "the consistency chip asks for the jar mouth")
	world.set_visuals(_active())
	var rig: OrbitCamera = world.rig
	rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, rig.home_dist, rig.home_target)
	bus.emit_signal(&"camera_focus_requested", &"top")
	var spoon: InspectSpoon = world.spoon
	check(world.lid.holders.has(&"spoon") and world.lid.state == JarLid.OPENING, "the lid starts coming off for the spoon")
	# The camera waits for the lid only when its view of the top crosses the seated lid (the view holder).
	var waits: bool = world.lid.holders.has(&"view")
	var lead: float = JarLid.UNSCREW_S + (WorldView.LID_LEAD_T - 1.0) * JarLid.CARRY_S if waits else 0.0
	var off_at: float = JarLid.UNSCREW_S + JarLid.CARRY_S
	var t: float = 0.0
	var left_at: float = -1.0
	var there_at: float = -1.0
	var spoon_at: float = -1.0
	while t < 2.0 and (there_at < 0.0 or spoon_at < 0.0):
		_frame()
		t += DT
		if left_at < 0.0 and rig.focus_target == &"top":
			left_at = t
		if spoon_at < 0.0 and spoon.active():
			spoon_at = t
		if there_at < 0.0 and absf(rig.pitch - 50.0) < 0.01:
			there_at = t
	print("    the view %s for the lid; camera leaves at %.3f s, at the mouth at %.3f s, spoon from %.3f s (lid off %.3f)"
		% ["waits" if waits else "doesn't wait", left_at, there_at, spoon_at, off_at])
	check_close(left_at, maxf(lead, DT), 0.0, 2.0 * DT, "the camera leaves at once, or once the lid is LID_LEAD_T along")
	check_close(there_at, lead + OrbitCamera.FOCUS_S, 0.0, 2.0 * DT, "50 degrees above 500 ms later")
	check_close(spoon_at, off_at, 0.0, 2.0 * DT, "the spoon starts once the lid is off")
	check_close(rig.target.y, 0.15, 0.0, 1e-4, "aimed at the jar mouth")
	check(world.lid.is_off(), "the lid is off for the spoon")
	var top: float = spoon.top_y
	var v: VisualParams = world.jar.visuals
	check_close(top, world.jar.floor_y + JarGeometry.surface_top_m(v.level_m, v.rise, v.dome), 0.0, 1e-6, "the spoon works at the real surface")
	var lowest: float = 1.0
	var longest: float = 0.0
	var fell: bool = false
	while spoon.active() and t < 6.0:
		_frame()
		t += DT
		if not spoon.active():
			break
		lowest = minf(lowest, spoon.spoon.position.y - top)
		var reach: float = spoon.strand_length()
		longest = maxf(longest, reach)
		if longest > 0.04 and reach == 0.0 and spoon.spoon.position.y - top > 0.04:
			fell = true
		if reach > 0.0:
			check_close(spoon.strand.position.y - reach * 0.5, top, 0.0, 1e-6, "the strand hangs from the surface")
	print("    spoon: dips %.1f mm, strand up to %.1f mm, done at %.2f s" % [lowest * 1000.0, longest * 1000.0, t])
	check(lowest < 0.0, "the spoon dips into the starter")
	check(longest >= 0.04, "it lifts a strand of at least 40 mm")
	check(fell, "the strand falls while the spoon stays up")
	check(not spoon.active() and not spoon.visible, "the spoon leaves")
	check_close(t - spoon_at, InspectSpoon.duration(), 0.0, 2.0 * DT, "in about 3 s")
	check(not world.lid.holders.has(&"spoon"), "the spoon lets go of the lid")
	bus.emit_signal(&"camera_focus_released")
	_frames(0.6 + JarLid.UNSCREW_S + JarLid.CARRY_S)
	check_close(rig.pitch, OrbitCamera.HOME_PITCH, 0.0, 0.01, "release goes back")
	check(world.lid.is_on(), "and the lid is back on")


func test_ac_17_5_the_spoon_handle_clears_the_rim_at_every_surface_height() -> void:
	var spoon: InspectSpoon = world.spoon
	var worst: float = 0.0
	# From the lowest cap art measured (about 36 mm, unhealthy and moldy at rise 0.95) to a full jar.
	var top: float = 0.036
	while top <= 0.15:
		spoon.start(top, Color.WHITE, false)
		for x: float in [InspectSpoon.WAIT_S + InspectSpoon.DIP_S, InspectSpoon.duration() - 0.01]:
			spoon._pose(x)
			var tr: Transform3D = world.jar.global_transform.affine_inverse() * spoon.handle.global_transform
			var axis: Vector3 = tr.basis.y.normalized()
			var low: Vector3 = tr.origin - axis * InspectSpoon.HANDLE_M * 0.5
			if low.y < JarGeometry.HEIGHT_M:
				var at_rim: Vector3 = low + axis * ((JarGeometry.HEIGHT_M - low.y) / axis.y)
				worst = maxf(worst, Vector2(at_rim.x, at_rim.z).length())
		spoon.stop()
		top += 0.01
	print("    handle at the rim: at most %.1f mm from the axis (inner radius %.1f mm)" % [worst * 1000.0,
			JarGeometry.INNER_RADIUS_M * 1000.0])
	check(worst + 0.0026 < JarGeometry.INNER_RADIUS_M, "the handle passes inside the rim")


func test_ac_17_5_development_orbits_40_degrees_over_3_s_at_1_2_x_home() -> void:
	var rig: OrbitCamera = world.rig
	rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, rig.home_dist, rig.home_target)
	world._focus(&"development")
	check(not world.spoon.active(), "no spoon for development")
	_frames(0.5)
	var start: float = OrbitCamera.HOME_YAW - OrbitCamera.DEV_ORBIT_DEG * 0.5
	check_close(rig.yaw, start, 0.0, 0.01, "at the orbit's start after the 500 ms move")
	var prev: float = rig.yaw
	var steady: bool = true
	var mono: bool = true
	for i: int in int(round(OrbitCamera.DEV_ORBIT_S / DT)):
		_frame()
		mono = mono and rig.yaw >= prev - 1e-6
		prev = rig.yaw
		steady = steady and absf(rig.distance() - 1.2 * rig.home_dist) < 1e-6 \
				and absf(rig.pitch - OrbitCamera.HOME_PITCH) < 1e-6
	check(mono, "one slow turn, never back")
	check(steady, "1.2 x the home distance and the home pitch all the way")
	check_close(rig.yaw - start, 40.0, 0.0, 0.01, "40 degrees over 3 s")
	_frame()
	check(not rig.is_animating(), "and it stops there")
	check_close(rig.yaw - start, 40.0, 0.0, 0.01, "holding the end")
	world._on_focus_released()
	_frames(0.6)
	check_close(rig.yaw, OrbitCamera.HOME_YAW, 0.0, 0.01, "release goes back")


func test_ac_17_5_reduce_motion_cuts_in_200_ms_with_a_still_spoon_and_a_still_3_4_view() -> void:
	world.set_visuals(_active())
	world.set_reduce_motion(true)
	var rig: OrbitCamera = world.rig
	rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, rig.home_dist, rig.home_target)
	bus.emit_signal(&"camera_focus_requested", &"top")
	check_close(rig.pitch, 50.0, 0.0, 1e-6, "consistency: the camera is there at once")
	check_close(world.cut_left, OrbitCamera.CUT_S, 0.0, 1e-6, "with a 200 ms crossfade cut")
	check(world.is_busy(), "the cut keeps 60 fps while it fades")
	var reach: float = world.spoon.strand_length()
	var y: float = world.spoon.spoon.position.y
	check(reach >= 0.04, "a still spoon holds the strand (%.1f mm)" % (reach * 1000.0))
	_frames(1.0)
	check_eq(world.cut_left, 0.0, "the cut is over by 200 ms")
	check_eq(world.spoon.strand_length(), reach, "the strand doesn't move")
	check_eq(world.spoon.spoon.position.y, y, "nor the spoon")
	check(not world.is_busy(), "a still spoon is not an animation")
	check(world.lid.is_off(), "the lid is off at once (a cut)")
	bus.emit_signal(&"camera_focus_released")
	check(not world.spoon.visible, "the spoon goes with the release")
	check(world.lid.is_on(), "the lid is back on at once")
	world._focus(&"development")
	check_close(rig.yaw, OrbitCamera.DEV_STILL_YAW, 0.0, 1e-6, "development: a 3/4 view at once")
	check_close(rig.distance(), 1.2 * rig.home_dist, 0.0, 1e-6, "wide, at 1.2 x home")
	check_close(world.cut_left, OrbitCamera.CUT_S, 0.0, 1e-6, "with a 200 ms cut")
	_frames(3.0)
	check_close(rig.yaw, OrbitCamera.DEV_STILL_YAW, 0.0, 1e-6, "and it stays still")


# ------------------------------------------------------------------ AC-23.3

func test_ac_23_3_world_hidden_under_an_opaque_sheet_and_back_within_a_frame() -> void:
	world.set_visuals(_active())
	bus.emit_signal(&"jar_region_changed", FREE)
	var home: float = world.rig.home_dist
	bus.emit_signal(&"sheet_opened", &"journal")
	bus.emit_signal(&"jar_region_changed", COVERED)
	check(world.covered and not world.visible, "World is hidden while the full sheet is open")
	var drawing: PackedStringArray = PackedStringArray()
	for n: Node in world.find_children("*", "VisualInstance3D", true, false):
		if (n as VisualInstance3D).is_visible_in_tree():
			drawing.append(String(n.name))
	check(drawing.is_empty(), "no 3D node draws, so 3D draw calls are 0: %s" % ", ".join(drawing))
	check_eq(world.world_env.environment.background_mode, Environment.BG_CLEAR_COLOR, "and no sky")
	check_close(world.rig.home_dist, home, 0.0, 1e-9, "the camera keeps its framing")
	_frames(1.0)
	check(not world.visible, "it stays hidden while the sheet is open")
	bus.emit_signal(&"sheet_closed", &"journal")
	bus.emit_signal(&"jar_region_changed", FREE)
	check(world.visible and not world.covered, "shown again on the closing region, 0 frames later")
	check_eq(world.world_env.environment.background_mode, Environment.BG_SKY, "with its sky")
	# During a place move the hide still applies at once.
	world.set_place(&"window_sill", true)
	bus.emit_signal(&"jar_region_changed", COVERED)
	check(not world.visible, "hidden at once during a place move")
	_frames(1.5)
	bus.emit_signal(&"jar_region_changed", FREE)
	check(world.visible, "and back")
	check(not OS.low_processor_usage_mode, "low-processor mode stays off (D-065)")
	check(not bool(ProjectSettings.get_setting("application/run/low_processor_mode", false)), "in the project too")
