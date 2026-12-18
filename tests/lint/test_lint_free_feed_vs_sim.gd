extends TestCase
## QA's free-feed reference lint (test-plan AC-42.4, AC-42.25, AC-42.29, §3C.10; spec v1.3 §22.1, §22.4, §22.7).
## tests/golden/free_feed_ref.json is sim.py's answer for 1,600 feeds on 432 states (jars of 3 to 182 g, culture
## hydration 20 to 1,000%, four flour mixes, with and without hooch, blends, adjusts with no flour, the usual
## range's edges and V37's crumb). It is written by `python3 -I tools/qa/free_feed_ref.py`, and run.sh's
## golden-fresh lint fails when a fresh run differs, so the table can't go stale.
## For every row:
## - FeedLimits.notes() gives sim.py's usual_notes(), same ids, same order (BT-28: the note never disagrees with
##   the jar);
## - Sim.feed() stores sim.py's jar_hydration() as culture_hydration, and JarDraft.hydration_pct() shows the same
##   number for that draft (the live line);
## - Sim.dry_factor() of the fed state equals sim.py's (the dry note, `dormant` cause `dry` and the crumb look).
## T1's own test pins the six FREE constants to sim.py (test_the_6d_limits_equal_the_reference), so this lint
## checks behavior only. Requires T1's p6d_core (spec §22 in the GDScript sim); the table checks run now.

const TABLE: String = "res://tests/golden/free_feed_ref.json"
const SIM_PATH: String = "res://src/sim/sim.gd"
const CASES: int = 1600
const STATES: int = 432
## As DIFF-01: the GDScript sim follows sim.py to 1e-9 relative.
const REL_TOL: float = 1e-9
const ABS_TOL: float = 1e-9
const MAX_REPORTED: int = 8

var _table: Dictionary = {}


func before_each() -> void:
	if _table.is_empty():
		_table = _read_json(TABLE)


func test_free_feed_ref_table_is_committed_and_complete() -> void:
	if not check(not _table.is_empty(), "%s is missing or unreadable (python3 -I tools/qa/free_feed_ref.py %s)"
			% [TABLE, TABLE.trim_prefix("res://")]):
		return
	var states: Array = _table.get("states", [])
	var cases: Array = _table.get("cases", [])
	check_eq(states.size(), STATES, "states in the table")
	check_eq(cases.size(), CASES, "cases in the table")
	var seen: Dictionary[String, int] = {}
	var no_flour: int = 0
	var blends: int = 0
	for c: Variant in cases:
		var row: Dictionary = c
		var key: String = ",".join(PackedStringArray(row.get("notes", [])))
		seen[key] = int(seen.get(key, 0)) + 1
		var flours: Dictionary = row.get("flours", {})
		if flours.is_empty():
			no_flour += 1
		elif flours.size() > 1:
			blends += 1
	# Every note the plate can show, alone and paired, and the silent case (ux §25.7: at most one of each axis).
	for key: String in ["", "small_feed", "big_feed", "dry", "stiff", "runny", "small_feed,runny",
			"small_feed,stiff", "small_feed,dry", "big_feed,stiff", "big_feed,runny", "big_feed,dry"]:
		check(seen.has(key), "the table has a case with notes [%s]" % key)
	check(no_flour >= 100, "adjusts with no flour: %d" % no_flour)
	check(blends >= 100, "blends of 2 to 4 flours: %d" % blends)


func test_notes_hydration_and_dry_factor_equal_sim_py() -> void:
	if not require(&"p6d_core"):
		return
	if not check(not _table.is_empty(), "%s is missing or unreadable" % TABLE):
		return
	var sim: GDScript = load(SIM_PATH)
	var has_dry: bool = check(_has_method(sim, &"dry_factor"),
			"Sim.dry_factor(state) -> float exists (spec v1.3 §22.4; FeedLimits.notes() and the crumb read it)")
	var states: Array = _table.get("states", [])
	var cases: Array = _table.get("cases", [])
	var bad_notes: PackedStringArray = PackedStringArray()
	var bad_hyd: PackedStringArray = PackedStringArray()
	var bad_draft: PackedStringArray = PackedStringArray()
	var bad_dry: PackedStringArray = PackedStringArray()
	for i: int in cases.size():
		var row: Dictionary = cases[i]
		var s: StarterState = _state(states[int(row.get("state", 0))])
		if not check(s != null, "case %d: its state doesn't load" % i):
			return
		var flours: Dictionary[StringName, float] = {}
		var raw: Dictionary = row.get("flours", {})
		for id: Variant in raw:
			flours[StringName(id)] = float(raw[id])
		var kept: float = float(row.get("kept_g"))
		var water: float = float(row.get("water_g"))
		var stir_in: bool = bool(row.get("stir_in"))
		var ctx: String = "case %d (state %d: %.0f g at %.0f%%, hooch %.1f; kept %.3f flours %s water %.3f%s)" % [
			i, int(row.get("state")), s.mass_g, s.culture_hydration, s.hooch, kept, str(raw), water,
			", stir in" if stir_in else ""]
		var a := FeedAction.new()
		a.kept_g = kept
		a.flour_g = flours
		a.water_g = water
		a.hooch_choice = &"stir_in" if stir_in else &"pour_off"
		var want: PackedStringArray = PackedStringArray(row.get("notes", []))
		var got: PackedStringArray = PackedStringArray()
		for n: StringName in FeedLimits.notes(s.copy(), a):
			got.append(String(n))
		if got != want:
			bad_notes.append("%s: notes %s, sim.py %s" % [ctx, str(got), str(want)])
		var fed: StarterState = s.copy()
		Sim.feed(fed, kept, flours, water, 0.5, stir_in)
		var hyd: float = float(row.get("hyd"))
		if not is_close(fed.culture_hydration, hyd, REL_TOL, ABS_TOL):
			bad_hyd.append("%s: culture_hydration %s, sim.py %s" % [ctx, show(fed.culture_hydration), show(hyd)])
		var d: JarDraft = _draft(s, kept, flours, water, stir_in)
		if not is_close(d.hydration_pct(), hyd, REL_TOL, ABS_TOL):
			bad_draft.append("%s: hydration_pct() %s, sim.py %s" % [ctx, show(d.hydration_pct()), show(hyd)])
		var dry: float = float(sim.call(&"dry_factor", fed)) if has_dry else -1.0
		if has_dry and not is_close(dry, float(row.get("dry")), REL_TOL, ABS_TOL):
			bad_dry.append("%s: dry_factor %s, sim.py %s" % [ctx, show(dry), show(float(row.get("dry")))])
	check(bad_notes.is_empty(), "FeedLimits.notes() differs from usual_notes() in %d of %d cases: %s"
			% [bad_notes.size(), cases.size(), "; ".join(bad_notes.slice(0, MAX_REPORTED))])
	check(bad_hyd.is_empty(), "Sim.feed()'s culture_hydration differs from jar_hydration() in %d of %d cases: %s"
			% [bad_hyd.size(), cases.size(), "; ".join(bad_hyd.slice(0, MAX_REPORTED))])
	check(bad_draft.is_empty(), "JarDraft.hydration_pct() differs from jar_hydration() in %d of %d cases: %s"
			% [bad_draft.size(), cases.size(), "; ".join(bad_draft.slice(0, MAX_REPORTED))])
	check(bad_dry.is_empty(), "Sim.dry_factor() differs from sim.py in %d of %d cases: %s"
			% [bad_dry.size(), cases.size(), "; ".join(bad_dry.slice(0, MAX_REPORTED))])


func _has_method(script: GDScript, method: StringName) -> bool:
	for m: Dictionary in script.get_script_method_list():
		if StringName(m.get("name", "")) == method:
			return true
	return false


## The draft the counter would hold for this feed, as Session.begin_feed() builds it, then the feed's grams. A
## stir-in keeps the hooch (stirred); otherwise none is on top or it was poured off with the rest.
func _draft(s: StarterState, kept: float, flours: Dictionary[StringName, float], water: float,
		stir_in: bool) -> JarDraft:
	var d := JarDraft.new()
	d.jar_g = s.mass_g
	d.culture_hydration_pct = s.culture_hydration
	d.state_at_open = s.copy()
	if stir_in:
		d.hooch_g = FeedLimits.hooch_g(s)
		d.hooch_state = JarDraft.HOOCH_STIRRED
	d.kept_g = kept
	d.flours_g = flours.duplicate()
	d.water_g = water
	d.stirred = true
	return d


## A row of the table as a StarterState (the stored fields of data-models §2, plus the bookkeeping keys
## from_dict() wants).
func _state(raw: Variant) -> StarterState:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = (raw as Dictionary).duplicate()
	d["id"] = "qa_free_feed"
	d["name"] = "QA"
	d["born_unix"] = 0
	d["sim_time_unix"] = 0
	return StarterState.from_dict(d)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	return parser.data
