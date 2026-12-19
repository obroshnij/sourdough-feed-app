extends SliceCase
## 6D, AC-42.8: mold blocks a feed (hard rule 5), through the real Session on a FakeClock with no UI.
## - HF-13's order on the session: begin_feed() refuses with only reason_key set, REASON_NOT_READY first (the
##   demo), then MOLD_FEED_BLOCKED, then REASON_EMPTY_JAR, so the safety message is never hidden. QA's half is the
##   order between them with real launches; T1's unit test has every case, the catch-up included.
## - HF-10's sim half: mold arriving mid-feed, the draft held in memory. The snapshot says can_feed false, and the
##   draft's action is refused with MOLD_FEED_BLOCKED: nothing applies, no journal feed line, no last_feed.
## - HF-06d's sim half: mold arriving in a resume's catch-up, both inside the 10 minutes (survives_resume() true,
##   so only the mold ends the feed) and after them.
## The flow's half (the `mold` ending, the props leave, the lid goes on with cause `auto`, mold_found shows, no
## toast) is T3's and is checked through ui.hand_flow in batch 2. Requires T1's p6d_core.

const FLOUR: StringName = &"white_bread"

## The last 30 minutes before mold, filled by _before_mold(). An instance var on purpose: a `static var` here
## (even empty, never run) kept this script and every script SliceCase reaches alive at exit, which is the
## "leaked at exit" that failed --strict from 1eafd00 on (366 ObjectDB instances, 224 resources).
var _near_mold: Array[StarterState] = []


func _ready_for_6d() -> bool:
	return ready_for_integration() and require(&"p6d_core")


## HF-13: the refusal order across real launches.
func test_hf_13_not_ready_then_mold_then_the_empty_jar() -> void:
	if not _ready_for_6d():
		return
	var first: SliceHarness = phone("first_run")
	first.launch()
	check(first.session.begin_demo(), "A first run can start the demo")
	var d: JarDraft = first.session.begin_feed()
	check(d != null and d.reason_key == GameSession.NOT_READY_KEY, "In the demo: REASON_NOT_READY first, got %s" % (
		"null" if d == null else String(d.reason_key)))
	var cases: Array[Dictionary] = [
		{"name": "moldy", "moldy": true, "empty": false, "want": GameAction.REASON_MOLDY},
		{"name": "empty", "moldy": false, "empty": true, "want": GameAction.REASON_EMPTY_JAR},
		{"name": "moldy and empty (a fixture; the order still holds)", "moldy": true, "empty": true,
			"want": GameAction.REASON_MOLDY},
	]
	for i: int in cases.size():
		var c: Dictionary = cases[i]
		var s: StarterState = SliceHarness.mature()
		s.moldy = c["moldy"]
		if c["moldy"]:
			s.mold_risk = 1.0
		s.empty = c["empty"]
		var h: SliceHarness = phone("refuse_%d" % i)
		check_eq(h.seed_save(s), OK, "%s: seed save written" % c["name"])
		h.launch()
		var r: JarDraft = h.session.begin_feed()
		if not check(r != null, "%s: a draft comes back" % c["name"]):
			continue
		check_eq(r.reason_key, c["want"], "%s: the refusal" % c["name"])
		check(r.is_refused() and r.bags.is_empty() and r.plan == null and r.state_at_open == null,
			"%s: only reason_key is set" % c["name"])


## HF-10: mold arrives while the counter is open. Nothing the player did applies.
func test_hf_10_mold_mid_feed_blocks_the_commit() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = _phone_before_mold("mid_feed", 10)
	var d: JarDraft = _open_and_feed(h, "mid_feed")
	if d == null:
		return
	h.play(12 * MIN)
	check(h.session.get_starter().moldy, "mid_feed: moldy 10 minutes in")
	check(not h.session.get_snapshot().can_feed, "mid_feed: the snapshot says can_feed false")
	_check_refused(h, d, "mid_feed")


## HF-06d: mold in a resume's catch-up, inside the 10 minutes and after them.
func test_hf_06d_mold_in_a_resumes_catch_up() -> void:
	if not _ready_for_6d():
		return
	var cases: Array[Dictionary] = [
		{"name": "6 minutes away (the feed survives the span, not the mold)", "away": 6 * MIN, "survives": true},
		{"name": "3 hours away", "away": 3 * HOUR, "survives": false},
	]
	for i: int in cases.size():
		var c: Dictionary = cases[i]
		var label: String = c["name"]
		var h: SliceHarness = _phone_before_mold("resume_%d" % i, 5)
		var d: JarDraft = _open_and_feed(h, label)
		if d == null:
			return
		var away: int = c["away"]
		var summary: CatchUpResult = h.resume_at(h.clock.now_unix() + away)
		check_eq(JarDraft.survives_resume(summary), c["survives"], "%s: survives_resume()" % label)
		check(h.session.get_starter().moldy and not h.session.get_snapshot().can_feed,
			"%s: moldy after the catch-up, can_feed false" % label)
		_check_refused(h, d, label)


func _check_refused(h: SliceHarness, d: JarDraft, label: String) -> void:
	var a: FeedAction = d.to_action()
	if not check(a != null, "%s: the draft holds a feed" % label):
		return
	var mass: float = h.session.get_starter().mass_g
	var feeds: int = h.journal_of(&"feed").size()
	var last: Dictionary = h.session.get_history().last_feed.duplicate(true)
	var r: ActionResult = h.apply(a)
	check(not r.ok and r.reason_key == GameAction.REASON_MOLDY,
		"%s: the commit is refused with MOLD_FEED_BLOCKED, got ok %s, %s" % [label, r.ok, r.reason_key])
	check_eq(h.session.get_starter().mass_g, mass, "%s: nothing applied (the mass)" % label)
	check_eq(h.journal_of(&"feed").size(), feeds, "%s: no feed line" % label)
	check(h.session.get_history().last_feed == last, "%s: last_feed unchanged" % label)
	var again: JarDraft = h.session.begin_feed()
	check(again != null and again.reason_key == GameAction.REASON_MOLDY, "%s: a new feed is refused too" % label)


## A launched phone holding MATURE left unfed at the counter until `minutes` minutes before the mold latch.
func _phone_before_mold(label: String, minutes: int) -> SliceHarness:
	var s: StarterState = _before_mold(minutes)
	var h: SliceHarness = phone(label)
	check_eq(h.seed_save(s, null, SliceHarness.seed_for_draw(0.5)), OK, label + ": seed save written")
	h.launch()
	check(not h.session.get_starter().moldy, "%s: not moldy yet" % label)
	return h


func _open_and_feed(h: SliceHarness, label: String) -> JarDraft:
	var d: JarDraft = h.session.begin_feed()
	if not check(d != null and not d.is_refused(), "%s: begin_feed() opens on an unhealthy starter (%s)" % [label,
			"null" if d == null else String(d.reason_key)]):
		return null
	d.lid_off = true
	d.was_opened = true
	d.pour_out_to_kept(50.0)
	d.pick_bag(FLOUR)
	check_eq(d.bag, FLOUR, "%s: %s in hand" % [label, FLOUR])
	d.pour_flour(50.0)
	d.pour_water(50.0)
	return d


## MATURE stepped at the counter, `minutes` minutes before it turns moldy. Computed once per test instance.
func _before_mold(minutes: int) -> StarterState:
	if _near_mold.is_empty():
		var s: StarterState = SimFixtures.mature()
		var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
		var steps: int = 0
		while not s.moldy and steps < 400 * 60:
			_near_mold.append(s.copy())
			if _near_mold.size() > 30:
				_near_mold.pop_front()
			Sim.step(s, counter)
			steps += 1
	var copy: StarterState = _near_mold[_near_mold.size() - minutes].copy()
	copy.sim_time_unix = 0
	return copy
