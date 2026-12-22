extends CoreCase
## Phase 8 wave 1, Session side of the brim (D-128; architecture §18.5; mechanics §17.4): the counter opens on what
## is in the jar (Sim.jar_g()), "Do it for me" fills up to BRIM_G, the info line's weight falls with a spill, and
## an erase drops an open draft (the architect's pass). Owner: T1.


func _session(case_name: String) -> GameSession:
	var dir: String = fresh_dir(case_name)
	var s := GameSession.new()
	s.async_catch_up = false
	s.setup(FakeClock.new(T0), SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	s.boot()
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	return s


func _close(s: GameSession) -> void:
	if s.is_inside_tree():
		s.get_parent().remove_child(s)
	s.free()


## The starter now holds `mass` g after its last action and has risen to `peak`.
func _spill(s: GameSession, mass: float, peak: float) -> void:
	s._starter.mass_g = mass
	s._starter.rise = peak
	s._starter.peak_rise = peak
	s._refresh()


func test_the_counter_opens_on_what_is_in_the_jar() -> void:
	var s: GameSession = _session("brim_counter")
	_spill(s, 400.0, 2.5)
	var in_jar: float = SimConstants.BRIM_G / 2.5
	check_close(s.get_snapshot().mass_g, in_jar, 0.0, 1e-9, "the info line's weight is what is left")
	var d: JarDraft = s.begin_feed()
	check(d != null and not d.is_refused(), "a feed opens")
	if d == null:
		_close(s)
		return
	check_close(d.jar_g, in_jar, 0.0, 1e-9, "the counter starts from jar_g")
	check_close(d.kept_g, in_jar, 0.0, 1e-9, "and keeps all of it until a pour-out")
	check_close(d.room_g(), SimConstants.BRIM_G - in_jar, 0.0, 1e-9, "room to the lip")
	_close(s)


func test_do_it_for_me_fits_the_brim_and_the_jar() -> void:
	var s: GameSession = _session("brim_repeat")
	_spill(s, 700.0, 2.0)
	var a: FeedAction = s.repeat_feed_action()
	check(a.kept_g <= Sim.jar_g(s._starter) + 1e-9, "the keep fits what is left (%.2f g)" % a.kept_g)
	check(a.mass_after_g() <= SimConstants.BRIM_G + 1e-9, "the total fits the brim (%.2f g)" % a.mass_after_g())
	check_eq(FeedLimits.check(a, s._starter), &"", "and the limits pass it")
	_close(s)


func test_an_erase_drops_an_open_draft() -> void:
	var s: GameSession = _session("brim_erase_draft")
	var d: JarDraft = s.begin_feed()
	check(d != null, "a feed opens")
	check(s.get(&"_open_draft") != null, "the session holds the draft")
	check_eq(s.erase_all_data(), OK, "erase")
	check(s.get(&"_open_draft") == null, "the erase dropped it, so no stale stir reaches a later adjust")
	_close(s)
