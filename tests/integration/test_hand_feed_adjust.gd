extends SliceCase
## 6D, AC-42.26, BT-31, HF-20 and HF-21 (spec v1.3 §22.2, §22.3; architecture §17.6; mechanics §16.7), through the
## real Session on a FakeClock with no UI. The test holds the draft as T3's HandFeedFlow does: begin_feed(), the lid
## off, JarDraft's ops, then one apply(draft.to_action()) at the same second.
## - An adjust (a pour-out only, water only, or a stir only) is one FeedAction with an empty flour map, applied once
##   with no RNG draw: the saved `rng` is equal before and after. Every adjust stirs (rise, peak_rise, peak_rate,
##   hooch and dryness reset). Spec §22.2's table holds field by field. `mass_g` drops by exactly the grams poured.
##   The saved `history` is equal before and after, so no record_feed, timing class, comeback, routine gap, trait
##   bucket or last_feed. The journal gains one `adjust` entry and nothing else, and no feed event fires.
## - The journal line is the one game-copy §11 picks: `_OUT`, `_OUT_STIR` (QA-P6-45: the Session reads `stirred` from
##   the draft begin_feed() returned), `_WATER`, `_OUT_WATER` or `_STIR`, with whole-gram args.
## - Nothing done and no stir: no action at all.
## - A pinch (1 g or 2 g of flour into 150 g) is a feed: the RNG draws, `last_feed` is the pinch, the timing class
##   and the day's feed count move, and the journal gains a feed line. It adds no comeback, from 30 starved hours
##   or from `unhealthy`. A full-strength feed (a fresh share of 0.40 or more) adds one (HF-21).
## The toast and the result card are T3's (int/hand_feed_endings, int/hand_feed_commit). Requires T1's p6d_core.

const FLOUR: StringName = &"white_bread"
const TOL: float = 1e-9
## Spec §22.2's stir reset.
const STIR_RESET: Dictionary[String, float] = {
	"rise": 1.0, "peak_rise": 1.0, "peak_rate": 0.0, "hooch": 0.0, "dryness": 0.0,
}
## Fields spec §22.2 leaves alone, per adjust.
const CLOCKS: Array[String] = [
	"starved_h", "mold_risk", "since_feed_s", "maturity", "vigor", "food_at_feed", "vigor_at_feed", "feed_u",
	"feed_jitter",
]
const CONCENTRATIONS: Array[String] = ["yeast", "lab", "acid", "food", "culture_hydration"]
const FEED_EVENTS: Array[StringName] = [&"getting_stretchy", &"fed_before_peak", &"stage_toast"]


func _ready_for_6d() -> bool:
	return ready_for_integration() and require(&"p6d_core")


## BT-31: a pour-out only. Every concentration, clock and marker stays; the mass drops by the grams poured.
func test_bt_31_a_pour_out_only_is_an_adjust() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = _three_hours_in("pour_only")
	var d: JarDraft = _open(h, "pour_only")
	if d == null:
		return
	check_close(d.pour_out(50.0), 50.0, 0.0, TOL, "50 g poured out")
	var before: StarterState = h.session.get_starter().copy()
	if not _adjust(h, d, "pour only", {"key": &"JOURNAL_LOG_ADJUST_OUT", "grams": 50, "stirred": false}):
		return
	var s: StarterState = h.session.get_starter()
	check_close(s.mass_g, before.mass_g - 50.0, 0.0, TOL, "pour only: mass_g drops by exactly 50 g")
	_same(before, s, _fields(CLOCKS, CONCENTRATIONS), "pour only")
	check(s.flour_mix == before.flour_mix, "pour only: the flour mix is unchanged")


## BT-31: water only. Yeast, lab and acid dilute by kept / total, hydration rises, the rest stays (V30).
func test_bt_31_water_only_is_an_adjust() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = _three_hours_in("water_only")
	var d: JarDraft = _open(h, "water_only")
	if d == null:
		return
	var kept: float = d.kept_g
	check_close(d.pour_water(40.0), 40.0, 0.0, TOL, "40 g of water in")
	var before: StarterState = h.session.get_starter().copy()
	if not _adjust(h, d, "water only", {"key": &"JOURNAL_LOG_ADJUST_WATER", "water_g": 40}):
		return
	var s: StarterState = h.session.get_starter()
	var p: float = kept / (kept + 40.0)
	check_close(s.mass_g, kept + 40.0, 0.0, TOL, "water only: the mass is the scale")
	for f: String in ["yeast", "lab", "acid"]:
		check_close(float(s.get(f)), float(before.get(f)) * p, TOL, 1e-12, "water only: %s x kept / total" % f)
	check(s.culture_hydration > before.culture_hydration, "water only: hydration rises")
	_same(before, s, _fields(CLOCKS, ["food"]), "water only")


## BT-31: a stir only. The stir reset and nothing else.
func test_bt_31_a_stir_only_is_an_adjust() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = _three_hours_in("stir_only")
	var d: JarDraft = _open(h, "stir_only")
	if d == null:
		return
	d.stir_by(2.0)
	var before: StarterState = h.session.get_starter().copy()
	if not _adjust(h, d, "stir only", {"key": &"JOURNAL_LOG_ADJUST_STIR"}):
		return
	var s: StarterState = h.session.get_starter()
	check_close(s.mass_g, before.mass_g, 0.0, TOL, "stir only: the mass is unchanged")
	_same(before, s, _fields(CLOCKS, CONCENTRATIONS), "stir only")


## BT-31: a pour-out and water, no flour. One adjust, `_OUT_WATER` with both amounts (game-copy §11 rule 1).
func test_bt_31_a_pour_out_and_water_is_one_adjust() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = _three_hours_in("out_water")
	var d: JarDraft = _open(h, "out_water")
	if d == null:
		return
	var mass: float = h.session.get_starter().mass_g
	check_close(d.pour_out(60.0), 60.0, 0.0, TOL, "60 g poured out")
	check_close(d.pour_water(25.0), 25.0, 0.0, TOL, "25 g of water in")
	d.stir_to(1.0)
	if not _adjust(h, d, "out and water", {"key": &"JOURNAL_LOG_ADJUST_OUT_WATER", "grams": 60, "water_g": 25}):
		return
	check_close(h.session.get_starter().mass_g, mass - 60.0 + 25.0, 0.0, TOL, "out and water: the mass is the scale")


## QA-P6-45: a pour-out, then a stir, no water. `_OUT_STIR` (game-copy §11 rule 3).
func test_qa_p6_45_a_pour_out_then_a_stir_reads_out_stir() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = _three_hours_in("out_stir")
	var d: JarDraft = _open(h, "out_stir")
	if d == null:
		return
	check_close(d.pour_out(30.0), 30.0, 0.0, TOL, "30 g poured out")
	d.stir_by(1.0)
	check(d.stirred, "out_stir: the draft says stirred")
	_adjust(h, d, "out and stir", {"key": &"JOURNAL_LOG_ADJUST_OUT_STIR", "grams": 30, "stirred": true})


## AC-42.26: lid off and on with nothing done is no action.
func test_bt_31_nothing_done_is_no_action() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = _three_hours_in("nothing")
	var d: JarDraft = _open(h, "nothing")
	if d == null:
		return
	check_eq(d.commit_kind(), JarDraft.COMMIT_NONE, "Nothing done: no commit")
	check(d.to_action() == null, "Nothing done: no action to apply")


## HF-21, spec §22.3: a pinch is a feed for every rule, but claims no recovery. A full-strength feed does.
func test_hf_21_a_pinch_is_a_feed_but_no_comeback() -> void:
	if not _ready_for_6d():
		return
	var cases: Array[Dictionary] = [
		{"name": "1 g into 150 g, 30 starved hours", "fixture": &"starved", "kept": 150.0, "flour": 1.0, "water": 0.0,
			"comeback": false},
		{"name": "2 g into 150 g, 30 starved hours", "fixture": &"starved", "kept": 150.0, "flour": 2.0, "water": 0.0,
			"comeback": false},
		{"name": "2 g into 150 g, unhealthy", "fixture": &"unhealthy", "kept": 150.0, "flour": 2.0, "water": 0.0,
			"comeback": false},
		{"name": "1:1:1, 30 starved hours", "fixture": &"starved", "kept": 50.0, "flour": 50.0, "water": 50.0,
			"comeback": true},
		{"name": "1:1:1, unhealthy", "fixture": &"unhealthy", "kept": 50.0, "flour": 50.0, "water": 50.0,
			"comeback": true},
	]
	for i: int in cases.size():
		var c: Dictionary = cases[i]
		var name: String = c["name"]
		var s0: StarterState = SliceHarness.mature()
		if c["fixture"] == &"starved":
			s0.starved_h = 30.0
		else:
			s0.mold_risk = 0.55
		var h: SliceHarness = phone("pinch_%d" % i)
		check_eq(h.seed_save(s0, null, SliceHarness.seed_for_draw(0.5)), OK, name + ": seed save written")
		h.launch()
		var d: JarDraft = _open(h, name)
		if d == null:
			return
		var kept: float = c["kept"]
		if kept < d.kept_g:
			d.pour_out_to_kept(kept)
		d.pick_bag(FLOUR)
		check_eq(d.bag, FLOUR, "%s: %s in hand" % [name, FLOUR])
		d.pour_flour(c["flour"])
		if c["water"] > 0.0:
			d.pour_water(c["water"])
		check_eq(d.commit_kind(), JarDraft.COMMIT_FEED, "%s: flour makes it a feed" % name)
		var a: FeedAction = d.to_action()
		var rng_before: Dictionary = h.disk_payload()["rng"]
		var comebacks: int = _comebacks(h)
		var feeds: int = h.journal_of(&"feed").size()
		var r: ActionResult = h.apply(a)
		if not check(r.ok, "%s: applied (%s)" % [name, r.reason_key]):
			continue
		check(await h.settle_save(), "%s: the deferred lid-on save lands within 5 frames" % name)
		check(h.disk_payload()["rng"] != rng_before, "%s: a feed draws feed_u (the saved rng moves)" % name)
		check_eq(h.journal_of(&"feed").size(), feeds + 1, "%s: one feed line" % name)
		var last: FeedAction = FeedAction.from_dict(h.session.get_history().last_feed)
		check(last.kept_g == a.kept_g and last.flour_g == a.flour_g and last.water_g == a.water_g,
			"%s: last_feed is this feed, got kept %s, flours %s, water %s" % [name, show(last.kept_g),
			str(last.flour_g), show(last.water_g)])
		check(h.session.get_history().last_feed_timing != &"", "%s: a timing class" % name)
		var want: int = comebacks + (1 if c["comeback"] else 0)
		check_eq(_comebacks(h), want, "%s: comebacks (feed strength %s)" % [name,
			show(_strength(s0, a))])


## A launched MATURE phone, fed 1:1:1 (keep 50 g) and 3 h on, rising.
func _three_hours_in(label: String) -> SliceHarness:
	var h: SliceHarness = mature_phone(label, SliceHarness.seed_for_draw(0.5))
	var r: ActionResult = h.apply(FeedAction.from_ratio(1.0, 1.0, FLOUR))
	check(r.ok, "%s: the 1:1:1 feed applied" % label)
	h.play(3 * HOUR)
	check(h.session.get_starter().rise > 1.1, "%s: rising 3 h after the feed, so the stir reset shows" % label)
	return h


func _open(h: SliceHarness, label: String) -> JarDraft:
	var d: JarDraft = h.session.begin_feed()
	if not check(d != null and not d.is_refused(), "%s: begin_feed() opens (%s)" % [label,
			"null" if d == null else String(d.reason_key)]):
		return null
	d.lid_off = true
	d.was_opened = true
	return d


## Applies the draft as an adjust and checks what every adjust shares. False when it didn't apply.
## `line` is the journal line game-copy §11 picks: {"key", and "grams", "water_g" and "stirred" when it has them}.
## QA-P6-45 (t1-6d's option C): the Session reads `stirred` from the draft begin_feed() returned, so the test
## applies that same object, never a copy.
func _adjust(h: SliceHarness, d: JarDraft, label: String, line: Dictionary) -> bool:
	check_eq(d.commit_kind(), JarDraft.COMMIT_ADJUST, "%s: an adjust" % label)
	var a: FeedAction = d.to_action()
	if not check(a != null and a.flour_g.is_empty(), "%s: an action with an empty flour map" % label):
		return false
	check_eq(a.validate(h.session.get_starter(), null, null), &"", "%s: validate() accepts it" % label)
	var payload: Dictionary = h.disk_payload()
	var journal: int = h.session.get_journal().size()
	var adjusts: int = h.journal_of(&"adjust").size()
	var r: ActionResult = h.apply(a)
	if not check(r.ok, "%s: applied (%s)" % [label, r.reason_key]):
		return false
	var after: Dictionary = h.disk_payload()
	check(after["rng"] == payload["rng"], "%s: no RNG draw (the saved rng is unchanged)" % label)
	check(after["history"] == payload["history"],
		"%s: the saved history is unchanged (no feed rule ran): %s" % [label,
		str(dict_diff(after["history"], payload["history"]))])
	var entries: Array[JournalEntry] = h.journal_of(&"adjust")
	check_eq(entries.size(), adjusts + 1, "%s: one adjust entry" % label)
	if not line.is_empty() and not entries.is_empty():
		var e: JournalEntry = entries[entries.size() - 1]
		check_eq(e.text_key, line["key"], "%s: the journal line (game-copy §11)" % label)
		for arg: String in ["grams", "water_g"]:
			if line.has(arg):
				check_eq(int(e.args.get(arg, -1)), int(line[arg]), "%s: {%s} in whole grams" % [label, arg])
		if line.has("stirred"):
			check_eq(e.data.get("stirred", null), line["stirred"], "%s: the entry's data says whether it was stirred" % label)
	check_eq(h.session.get_journal().size(), journal + 1, "%s: and nothing else in the journal" % label)
	for e: SimEvent in r.events:
		check(not FEED_EVENTS.has(e.id), "%s: no feed event, got %s" % [label, e.id])
	var s: StarterState = h.session.get_starter()
	for f: String in STIR_RESET:
		check_eq(float(s.get(f)), STIR_RESET[f], "%s: the stir resets %s" % [label, f])
	return true


func _same(before: StarterState, after: StarterState, fields: Array[String], label: String) -> void:
	for f: String in fields:
		check(values_equal(after.get(f), before.get(f)), "%s: %s unchanged (%s, was %s)" % [label, f,
			show(after.get(f)), show(before.get(f))])


static func _fields(a: Array[String], b: Array[String]) -> Array[String]:
	var out: Array[String] = a.duplicate()
	out.append_array(b)
	return out


func _comebacks(h: SliceHarness) -> int:
	var n: int = 0
	for b: DailyBucket in h.session.get_history().daily:
		n += b.comebacks
	return n


## spec §22.3's q, for the failure message only.
static func _strength(s: StarterState, a: FeedAction) -> float:
	var kept_flour: float = minf(a.kept_g, s.mass_g) * 100.0 / (100.0 + s.culture_hydration)
	var flour: float = a.flour_total_g()
	return clampf(flour / (kept_flour + flour) / 0.40, 0.0, 1.0)
