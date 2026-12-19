class_name JarAudio
extends Node
## Sound playback (audio-direction.md §3, §5, §6). Buses Sfx and Ui under Master, both at 0 dB: the mix
## is baked into the files. Pools: Sfx 6, Ui 2; a full pool stops its oldest voice. Plain AudioStreamPlayers,
## no 3D. Every sound answers something (a feed step, the jar lifted or put back, the lid, a smell, a chime,
## a UI tick, a drawn pop).
## There is no background loop and no Room bus: when nothing happens, nothing plays (D-082).
## Nothing here touches Master: it stays unmuted at 0 dB, so the mix plays as mixed. The phone's volume buttons
## set the level and iOS's Ambient session follows the silent switch (D-081). Haptics are Session's, never here.
## The pools keep their own books on an internal clock (each voice's start, end and fade), never on
## AudioStreamPlayer.playing, so the voice limits hold the same way in a headless run, where play() is
## skipped (OD-44), and tests can step the clock with tick().

## Each one-shot that starts, by file name (no extension). Tests listen to it.
signal voice_started(file: String)
## Every sound asked for, found in the build or not, by file name. voice_started is only for files that play.
signal sound_requested(file: String)

const DIR: String = "res://assets/audio/"
const SFX_POOL: int = 6
const UI_POOL: int = 2
const MAX_POPS: int = 2
## A full pool stops its oldest voice with this fade, then starts the new sound on that player (§5).
const STEAL_FADE_S: float = 0.04
## A Skip (D-083): every pour loop still playing fades out over this, and band_snap starts as the fade ends,
## 80 ms after the tap.
const SKIP_FADE_S: float = 0.08
const PITCH_CYCLE: Array[float] = [1.0, 1.03, 0.97]
## At most one stir circle per SPOON_GAP_S: extra ones are dropped, never queued (audio-direction §11.2).
const SPOON_GAP_S: float = 0.2
## A pour loop's fade out when the grams stop (the release, a limit, a Skip, an ending): the stream's 120 ms
## tail (audio-direction §11.2, ux §25.11).
const POUR_FADE_S: float = 0.12
## How long a 1 g tap pours before its fade.
const POUR_TAP_S: float = 0.15
## The settle's band_snap starts no sooner than this after lid_snug started (D-111), for the quick feed's
## Skip too: the two stacked over full scale 14 ms apart.
const SNUG_CLEAR_S: float = 0.05
## The one-shots with variants: base name to count, played base_1 .. base_N round robin.
const VARIANTS: Dictionary[String, int] = {"stir_circle": 2}
## The pour loops (a smpl chunk loops them; Detect From WAV): the jar's hooch and starter, the bags' flour, the
## jug's water (audio-direction §11.1).
const LOOPS: Array[String] = ["hooch_pour", "feed_water", "starter_pour", "flour_pour"]
## A loop's volume follows its stream (audio-direction §11.2): clamp(10 log10(rate / RATE_FULL_G_S),
## RATE_FLOOR_DB, 0) dB.
const RATE_FULL_G_S: float = 30.0
const RATE_FLOOR_DB: float = -12.0
## A flour bag's tip, by canonical flour id: play(BAG_TIP % flour).
const BAG_TIP: String = "bag_tip_%s"
const SCALE_BEEP: String = "scale_beep"
const SCRAPE: String = "feed_scrape"
const SILENT_DB: float = -60.0

## Bus.feedback moment to file (audio-direction.md §3). &"poke" has no sound.
const FEEDBACK: Dictionary[StringName, String] = {
	&"tap": "ui_tap", &"mix": "ui_tap", &"tick": "ui_tick", &"toggle_on": "ui_toggle_on",
	&"toggle_off": "ui_toggle_off", &"name": "event_chime_soft",
	&"status": "status_tick", &"discard": "mold_discard",
	# 6D: a bag, the jug or the spoon meeting the lid while it is on, one id for the sound and the haptic.
	# feed_hold, feed_tick, feed_bound, stir_circle and stir_done play nothing: the streams play their loops and
	# the spoon its circles and the scrape (audio-direction §11.2, §11.3).
	&"lid_bump": "lid_bump",
}
## Bus.feed_moment step to file. 6D keeps only the settle, the band snap (D-116).
const FEED: Dictionary[StringName, String] = {&"settle": "band_snap"}
const UI_FILES: Array[String] = ["ui_tap", "ui_tick", "ui_toggle_on", "ui_toggle_off", "sheet_open", "sheet_close"]
## The held jar (audio-direction §9.1): the lift as it leaves the counter, the set-down as it lands back.
const JAR_LIFT: String = "jar_lift"
const JAR_SET_DOWN: String = "jar_set_down"
## JarLid's events to files (audio-direction §9.2). tick_k plays lid_thread_tick_(k % 4 + 1), so each spot on
## the thread always sounds the same. knock has no file: the two knocks are in lid_rattle.
const LID: Dictionary[StringName, String] = {
	&"free": "lid_free", &"snug": "lid_snug", &"set": "lid_set", &"rest": "lid_rest", &"rattle": "lid_rattle",
}
const THREAD_TICK: String = "lid_thread_tick_%d"
const THREAD_TICKS: int = 4
## At most one thread tick per this (seconds): extra crossings are dropped, never queued, so a fast flick
## plays a sparser ratchet instead of a burst.
const THREAD_GAP_S: float = 0.03

var reduce_motion: bool = false
## Pops are off while a sheet is open, during a feed, the smell moment and the time-lapse (§5).
var pops_muted: bool = false
## Set by World around its own Bus.feedback moments (the lid's ticks, knocks, free and snug): Session gives
## the haptic and nothing plays here, because the lid plays its own sounds (audio-direction §9.2).
var quiet_feedback: bool = false
## The clock of the last thread tick (for THREAD_GAP_S), -1 when none.
var _tick_at: float = -1.0
var _streams: Dictionary[String, AudioStream] = {}
var _sfx: Array[Voice] = []
var _ui: Array[Voice] = []
## Seconds since this node started, advanced by tick(). Voice books are kept on it.
var _clock: float = 0.0
var _pitch_i: Dictionary[String, int] = {}
## The clock of the last feed_skipped. The settle in the same tick is that Skip's settle. -1 when none.
var _skip_at: float = -1.0
## When a Skip's band_snap starts (tick() starts it). -1 when none waits.
var _snap_at: float = -1.0
## The clock lid_snug last started (SNUG_CLEAR_S), -1 when none.
var _snug_at: float = -1.0
## The clock of the last spoonful or scoop sound (SPOON_GAP_S), -1 when none.
var _land_at: float = -1.0
## The next variant index per VARIANTS base.
var _variant_i: Dictionary[String, int] = {}
## Whether a file is in the build: a 6C sound missing before its set lands is silent.
var _exists: Dictionary[String, bool] = {}
## A pour loop fades at this clock (a 1 g tap's POUR_TAP_S): file to clock.
var _loop_stop_at: Dictionary[String, float] = {}


## One pooled player and its books, in JarAudio's clock seconds.
class Voice:
	var player: AudioStreamPlayer
	## The sound on the player now, "" when free.
	var file: String = ""
	var started: float = 0.0
	var ends: float = 0.0
	## A fade out in progress: it ends (and the player stops) at fade_end. -1 when not fading.
	var fade_end: float = -1.0
	var fade_len: float = 0.0
	## A steal: the sound that starts on this player once the fade ends.
	var next: String = ""
	## A pour loop: no natural end, never stolen (audio-direction §10.2).
	var loop: bool = false
	## A loop's level from its stream's rate (set_loop_rate), under any fade.
	var gain_db: float = 0.0

	func _init(p: AudioStreamPlayer) -> void:
		player = p

	## Sounding (fading out counts) at clock `now`.
	func live(now: float) -> bool:
		return file != "" and now < ends and (fade_end < 0.0 or now < fade_end)

	## Holds or is about to hold a sound: live, or waiting to start a stolen one.
	func busy(now: float) -> bool:
		return live(now) or next != ""


## File name to the bus it plays on.
static func bus_for(file: String) -> StringName:
	return &"Ui" if file in UI_FILES else &"Sfx"


## Event tier to chime. mold_found has its own dark swell.
static func event_file(event_id: StringName, tier: StringName) -> String:
	if event_id == &"mold_found":
		return "mold_found"
	return "event_chime_soft" if tier == &"info" else "event_chime"


func _ready() -> void:
	for b: StringName in [&"Sfx", &"Ui"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, &"Master")
	for i: int in SFX_POOL:
		_sfx.append(Voice.new(_player(&"Sfx")))
	for i: int in UI_POOL:
		_ui.append(Voice.new(_player(&"Ui")))


func _player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _load(file: String) -> AudioStream:
	if not _streams.has(file):
		_streams[file] = load(DIR + file) as AudioStream
	return _streams[file]


## Plays a one-shot by file name (no extension) on its bus's pool. A free player starts it at once.
## With the pool full, the oldest voice fades out over STEAL_FADE_S and the sound starts on that
## player when the fade ends, so the pool never sounds more than its size. Returns the player.
func play(file: String) -> AudioStreamPlayer:
	if file.is_empty():
		return null
	sound_requested.emit(file)
	if not has_file(file):
		return null
	var pool: Array[Voice] = _ui if bus_for(file) == &"Ui" else _sfx
	for v: Voice in pool:
		if not v.busy(_clock):
			_start(v, file)
			return v.player
	var oldest: Voice = _oldest(pool)
	_fade(oldest, STEAL_FADE_S)
	oldest.next = file
	return oldest.player


## True when res://assets/audio/<file>.wav is in the build. Cached.
func has_file(file: String) -> bool:
	if not _exists.has(file):
		_exists[file] = ResourceLoader.exists(DIR + file + ".wav")
	return _exists[file]


## The voice a steal takes: the oldest that isn't already waiting to start a stolen sound and isn't a pour
## loop. When every such voice is waiting, the oldest one's waiting sound is replaced.
func _oldest(pool: Array[Voice]) -> Voice:
	var best: Voice = null
	for v: Voice in pool:
		if v.next == "" and not v.loop and (best == null or v.started < best.started):
			best = v
	if best != null:
		return best
	for v: Voice in pool:
		if not v.loop and (best == null or v.started < best.started):
			best = v
	if best != null:
		return best
	for v: Voice in pool:
		if best == null or v.started < best.started:
			best = v
	return best


func _start(v: Voice, file: String) -> void:
	var p: AudioStreamPlayer = v.player
	p.stream = _load(file + ".wav")
	p.volume_db = 0.0
	p.pitch_scale = 1.0
	if file == "glass_tink" or file == "ui_tap":
		var i: int = _pitch_i.get(file, 0)
		p.pitch_scale = PITCH_CYCLE[i % PITCH_CYCLE.size()]
		_pitch_i[file] = i + 1
	var length: float = p.stream.get_length() if p.stream != null else 0.0
	v.gain_db = 0.0
	v.file = file
	v.next = ""
	v.loop = file in LOOPS
	v.started = _clock
	# A loop's voice stays open until its fade ends.
	v.ends = INF if v.loop else _clock + length / p.pitch_scale
	v.fade_end = -1.0
	if _can_sound():
		p.play()
	voice_started.emit(file)


## Starts a fade out on a live voice, or shortens one already running. A free voice needs none.
func _fade(v: Voice, seconds: float) -> void:
	if not v.live(_clock):
		return
	var end: float = _clock + maxf(seconds, 0.001)
	if v.fade_end < 0.0 or end < v.fade_end:
		v.fade_end = end
		v.fade_len = maxf(seconds, 0.001)


## Headless playback is never released and leaks at exit (QA, OD-44); iOS is never headless.
static func _can_sound() -> bool:
	return DisplayServer.get_name() != "headless"


## A pop the view drew (BubblePops.popped). Off while pops_muted; at most MAX_POPS at once.
func play_pop(serial: int) -> void:
	if pops_muted or live_pops() >= MAX_POPS:
		return
	play("bubble_pop_%d" % (posmod(serial, 6) + 1))


## Fades out every live Sfx voice of a file over `seconds`.
func fade_out(file: String, seconds: float) -> void:
	for v: Voice in _sfx:
		if v.file == file and v.next == "":
			_fade(v, seconds)


## Players under a bus, live or not: always SFX_POOL and UI_POOL, and 0 on any other bus.
func player_count(bus: StringName) -> int:
	var n: int = 0
	for c: Node in get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).bus == bus:
			n += 1
	return n


## Voices sounding now on Sfx or Ui (fading ones count).
func live_count(bus: StringName) -> int:
	var n: int = 0
	for v: Voice in (_ui if bus == &"Ui" else _sfx):
		if v.live(_clock):
			n += 1
	return n


## Players holding a bubble pop, sounding or about to start one.
func live_pops() -> int:
	var n: int = 0
	for v: Voice in _sfx:
		if (v.live(_clock) and v.file.begins_with("bubble_pop")) or v.next.begins_with("bubble_pop"):
			n += 1
	return n


## The live file on each Sfx or Ui player, "" for a free one (for tests and the dev overlay).
func voices(bus: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for v: Voice in (_ui if bus == &"Ui" else _sfx):
		out.append(v.file if v.live(_clock) else "")
	return out


## A voice's volume in dB right now (a steal or fade_out lowers it).
func voice_db(bus: StringName, i: int) -> float:
	return (_ui if bus == &"Ui" else _sfx)[i].player.volume_db


## Moves the voice clock on: fades, ends, and stolen sounds that wait for their fade.
func tick(delta: float) -> void:
	_clock += delta
	for v: Voice in _sfx + _ui:
		if v.fade_end >= 0.0:
			if _clock >= v.fade_end or _clock >= v.ends:
				v.player.stop()
				v.file = ""
				v.fade_end = -1.0
			else:
				var k: float = (v.fade_end - _clock) / v.fade_len
				v.player.volume_db = maxf(v.gain_db + linear_to_db(maxf(k, 0.0001)), SILENT_DB)
		elif v.file != "" and _clock >= v.ends:
			v.file = ""
		if v.file == "":
			v.loop = false
		if v.file == "" and v.next != "":
			_start(v, v.next)
	for f: String in _loop_stop_at.keys():
		if _clock >= _loop_stop_at[f]:
			_loop_stop_at.erase(f)
			stop_loop(f)
	# After the voices, so the Skip fade has freed its players when the snap starts.
	if _snap_at >= 0.0 and _clock >= _snap_at:
		_snap_at = -1.0
		play(FEED[&"settle"])


func on_feedback(moment: StringName) -> void:
	if quiet_feedback:
		return
	play(FEEDBACK.get(moment, ""))


## JarHold's state changes from World (never a snap, architecture §15.6): jar_lift as it leaves the counter,
## jar_set_down as it lands from setting_down. A move turned around mid-way plays neither.
func on_hold(state: StringName, from: StringName) -> void:
	if state == JarHold.LIFTING and from == JarHold.ON_COUNTER:
		play(JAR_LIFT)
	elif state == JarHold.ON_COUNTER and from == JarHold.SETTING_DOWN:
		play(JAR_SET_DOWN)


## One of JarLid's events, with the cause of the motion that made it (audio-direction §9.2). Every cause
## sounds but a snap. Ticks keep THREAD_GAP_S apart; in one frame only the first crossed plays.
func on_lid(event: StringName, cause: StringName) -> void:
	if cause == JarLid.CAUSE_SNAP:
		return
	var e: String = String(event)
	if e.begins_with("tick_"):
		if _tick_at >= 0.0 and _clock - _tick_at < THREAD_GAP_S:
			return
		_tick_at = _clock
		play(THREAD_TICK % (posmod(e.substr(5).to_int(), THREAD_TICKS) + 1))
		return
	if event == &"snug":
		_snug_at = _clock
	play(LID.get(event, ""))


## Bus.feed_moment: 6D's only step is the settle, band_snap (D-116). It starts no sooner than SNUG_CLEAR_S after
## lid_snug (D-111), and the settle right after on_feed_skip() starts it when the Skip's fade ends, SKIP_FADE_S
## later (D-083).
func on_feed(step: StringName) -> void:
	if step != &"settle":
		return
	if _skip_at >= 0.0 and _skip_at == _clock:
		_skip_at = -1.0
		_snap_at = maxf(_clock + SKIP_FADE_S, _snug_clear_at())
		return
	if _snug_clear_at() > _clock:
		_snap_at = _snug_clear_at()
		return
	play(FEED[&"settle"])


## The earliest clock band_snap may start after the last lid_snug (SNUG_CLEAR_S), or -1.
func _snug_clear_at() -> float:
	return _snug_at + SNUG_CLEAR_S if _snug_at >= 0.0 else -1.0


## Bus.feed_skipped (D-083), sent right before the Skip's settle: every pour loop still playing fades out over
## SKIP_FADE_S, and one waiting to start after a pool steal never starts.
func on_feed_skip() -> void:
	_skip_at = _clock
	for f: String in LOOPS:
		stop_loop(f, SKIP_FADE_S)


# ------------------------------------------------------------------ the hand feed (audio-direction §10.2, §11.2)

## One of a VARIANTS base's files, round robin (never the same twice in a row).
func play_variant(base: String) -> AudioStreamPlayer:
	var n: int = VARIANTS.get(base, 1)
	var i: int = _variant_i.get(base, 0)
	_variant_i[base] = (i + 1) % n
	return play("%s_%d" % [base, i + 1])


## A stir circle (play_land("stir_circle")), round robin: one closer than SPOON_GAP_S to the last plays nothing.
## True when it played.
func play_land(base: String) -> bool:
	if _land_at >= 0.0 and _clock - _land_at < SPOON_GAP_S:
		return false
	_land_at = _clock
	play_variant(base)
	return true


## Starts a pour loop from the file's start, unless it is already pouring (a fade in progress restarts it).
func start_loop(file: String) -> void:
	_loop_stop_at.erase(file)
	if loop_live(file):
		return
	play(file)


## A 1 g tap on the jug: the loop pours POUR_TAP_S, then fades.
func tap_loop(file: String) -> void:
	start_loop(file)
	_loop_stop_at[file] = _clock + POUR_TAP_S


## Fades a pour loop out over `seconds` (POUR_FADE_S by default).
func stop_loop(file: String, seconds: float = POUR_FADE_S) -> void:
	_loop_stop_at.erase(file)
	for v: Voice in _sfx:
		if v.file == file and v.loop and v.next == "":
			_fade(v, seconds)
		if v.next == file:
			v.next = ""


## Every pour loop fades (an ending, the background). One-shots finish.
func stop_loops() -> void:
	for f: String in LOOPS:
		stop_loop(f)


## A loop's volume from its stream's shown rate in g/s (audio-direction §11.2): full from RATE_FULL_G_S up,
## 10 log10 below it, never under RATE_FLOOR_DB. The caller smooths the rate, so it never zippers.
func set_loop_rate(file: String, g_per_s: float) -> void:
	var db: float = loop_rate_db(g_per_s)
	for v: Voice in _sfx:
		if v.file == file and v.loop and v.next == "":
			v.gain_db = db
			if v.fade_end < 0.0:
				v.player.volume_db = db


static func loop_rate_db(g_per_s: float) -> float:
	if g_per_s <= 0.0:
		return RATE_FLOOR_DB
	return clampf(10.0 * log(g_per_s / RATE_FULL_G_S) / log(10.0), RATE_FLOOR_DB, 0.0)


## A pour loop is sounding and not fading out.
func loop_live(file: String) -> bool:
	for v: Voice in _sfx:
		if v.file == file and v.loop and v.live(_clock) and v.fade_end < 0.0:
			return true
	return false


func on_event(event_id: StringName, tier: StringName) -> void:
	play(event_file(event_id, tier))


func on_sheet(opened: bool) -> void:
	play("sheet_open" if opened else "sheet_close")


func on_smell(started: bool) -> void:
	if started:
		play("smell_swell")
	else:
		fade_out("smell_swell", 0.15)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		for v: Voice in _sfx + _ui:
			v.player.stop()
			v.file = ""
			v.next = ""
			v.fade_end = -1.0
		_skip_at = -1.0
		_snap_at = -1.0
		_tick_at = -1.0
		_snug_at = -1.0
		_land_at = -1.0
		_loop_stop_at.clear()


func _process(delta: float) -> void:
	tick(delta)
