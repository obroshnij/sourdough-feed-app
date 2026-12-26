extends SceneTree
## Art, Phase 9 (D-139): the saves behind the App Store pictures and the preview video. Headless, no window:
##   Godot --headless --path . -s res://tests/promo/make_saves.gd [-- --out=<dir>]
## It plays a starter called Bramble from its first day with the real GameSession and real actions (feeds, smells,
## inspections, moves), minute by minute on a FakeClock, and copies the save folder at the moments the pictures
## need. Nothing sets a look by hand: every rise, bubble, journal line and event comes from the sim (hard rule 2).
## Lives under tests/ so the iOS export leaves it out. Not a test file (no test_ prefix).
##
## Writes <out>/<id>/ (a real save folder plus at_unix.txt, the moment) and prints one PROMO_SAVE line per moment.

const DEFAULT_OUT: String = "res://build/promo/saves"
## Bramble's first morning: Friday 2026-12-04, 09:30, with a local offset of 0 (the capture driver uses the same).
const DAY_ONE: int = 1796376600
const DAY_S: int = 86400
const STARTER_NAME: String = "Bramble"

var clock: FakeClock
var session: GameSession
var out_dir: String = DEFAULT_OUT
var work_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	out_dir = ProjectSettings.globalize_path(out_dir)
	work_dir = out_dir.path_join("work")
	_wipe(out_dir)
	_wipe(work_dir)
	clock = FakeClock.new(DAY_ONE, 0)
	var settings := SettingsStore.new("")
	session = GameSession.new()
	session.async_catch_up = false
	root.add_child(session)
	session.setup(clock, SaveStore.new(work_dir), settings)
	session.boot()
	_do(AdoptStarterAction.new(STARTER_NAME, &"skip"))
	_weeks()
	_moments()
	print("PROMO_SAVES done %s" % out_dir)
	quit()


## Three weeks of ordinary care: a morning look, an evening feed, a few other flours, a night in the fridge.
func _weeks() -> void:
	_feed(50.0, {&"white_bread": 50.0}, 50.0)
	for day: int in range(1, 21):
		_to(day, 8, 20 + (day * 7) % 35)
		if day % 3 == 0:
			_do(SmellAction.new())
		if day % 4 == 1:
			_do(InspectAction.new(&"bubbles"))
		if day == 9:
			_do(SetEnvironmentAction.to_location(&"warm_spot"))
		if day == 13:
			_do(SetEnvironmentAction.to_location(&"counter"))
		if day % 2 == 0 and day < 12:
			_feed(50.0, {&"white_bread": 50.0}, 50.0)
		_to(day, 20, 5 + (day * 11) % 50)
		if day % 5 == 0:
			_do(InspectAction.new(&"height"))
		match day:
			6, 11:
				_feed(35.0, {&"white_bread": 45.0, &"whole_wheat": 15.0}, 60.0)
			8, 16:
				_feed(35.0, {&"white_bread": 45.0, &"rye": 20.0}, 65.0)
			14:
				_feed(40.0, {&"white_bread": 60.0, &"spelt": 20.0}, 80.0)
			_:
				_feed(35.0, {&"white_bread": 70.0}, 70.0)


## The moments the pictures need, each from the same starter on its last days.
func _moments() -> void:
	# Day 21, breakfast: last night's rise has sunk, time to feed. The counter pictures start here.
	_to(21, 8, 30)
	_keep("before_feed")
	# The feed that fills the jar at its peak: equal parts, 290 g. The time-lapse starts here.
	_feed(97.0, {&"white_bread": 97.0}, 97.0)
	_keep("just_fed")
	# The same day on the real clock: well over the band, still going up.
	for hhmm: int in [1240, 1320, 1400, 1440] as Array[int]:
		@warning_ignore("integer_division")
		_to(21, hhmm / 100, hhmm % 100)
		_keep("rising_%d" % hhmm)
	# The next day on the window sill, with some rye in the mix: rising by daylight, tall by the evening.
	_to(22, 9, 0)
	_do(SetEnvironmentAction.to_location(&"window_sill"))
	_feed(90.0, {&"white_bread": 75.0, &"rye": 20.0}, 95.0)
	_to(22, 15, 30)
	_keep("sill_day")
	_to(22, 18, 0)
	_keep("sill_evening")
	_to(22, 22, 40)
	_do(SetEnvironmentAction.to_location(&"counter"))
	_feed(51.0, {&"white_bread": 102.0}, 102.0)
	_to(23, 8, 0)
	_keep("peak_morning")
	# One more night, this time on the window sill. At 07:00 the level is at its very top: at its peak, tangy, and
	# no dried film on the glass yet. That film shows as soon as the level drops, about 15 minutes later.
	_to(23, 21, 40)
	_do(SetEnvironmentAction.to_location(&"window_sill"))
	_feed(84.0, {&"white_bread": 98.0}, 98.0)
	_to(24, 7, 0)
	_keep("sill_morning")


func _feed(keep: float, flours: Dictionary[StringName, float], water: float) -> void:
	var a := FeedAction.new()
	a.kept_g = minf(keep, FeedLimits.jar_g(session.get_starter(), a.hooch_choice))
	a.flour_g = flours
	a.water_g = water
	_do(a)


func _do(a: GameAction) -> void:
	var r: ActionResult = session.apply(a)
	if not r.ok:
		push_error("PROMO refused %s at %s: %s" % [a.kind, _hhmm(clock.now_unix()), r.reason_key])


## Moves to a local time on Bramble's day `day` (0 is the first). The app is closed in between, as a player's is.
func _to(day: int, hour: int, minute: int) -> void:
	@warning_ignore("integer_division")
	var midnight: int = DAY_ONE / DAY_S * DAY_S
	_until(midnight + day * DAY_S + hour * 3600 + minute * 60)


func _until(unix: int) -> void:
	session.on_background()
	clock.advance(unix - clock.now_unix())
	session.on_resume()
	for e: SimEvent in session.get_pending_events():
		session.apply(AckEventAction.new(e.uid, &"dismiss"))
	# They tap the status to read it, as players do, so its "new" dot is gone for states they have met.
	session.mark_state_seen(session.get_snapshot().state)


## Saves now and copies the save folder to <out>/<id>.
func _keep(id: String) -> void:
	session.on_background()
	var to: String = out_dir.path_join(id)
	DirAccess.make_dir_recursive_absolute(to)
	for f: String in DirAccess.get_files_at(work_dir):
		DirAccess.copy_absolute(work_dir.path_join(f), to.path_join(f))
	var at: FileAccess = FileAccess.open(to.path_join("at_unix.txt"), FileAccess.WRITE)
	at.store_string(str(clock.now_unix()))
	at.close()
	session.on_resume()
	var snap: StarterSnapshot = session.get_snapshot()
	var s: StarterState = session.get_starter()
	print("PROMO_SAVE %s unix %d %s day %d %s at %s, %.0f g, rise %.2f, maturity %.2f, %d journal lines" % [id,
		clock.now_unix(), _hhmm(clock.now_unix()), snap.day_number, snap.state, snap.location, Sim.jar_g(s), s.rise,
		s.maturity, session.get_journal().size()])


func _wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
		return
	for d: String in DirAccess.get_directories_at(dir):
		_wipe(dir.path_join(d))
		DirAccess.remove_absolute(dir.path_join(d))
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))


static func _hhmm(unix: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix, true).substr(5, 11)
