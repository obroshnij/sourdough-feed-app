extends TestCase
## Phase 6C on the pure sim side (D-088, D-094, D-107, D-109, D-110; architecture §16; data-models §4.2; spec
## §21.4 to §21.7): the caps against the reference (HF-01), the draft in whole grams (HF-02), validate through
## FeedBounds.check (HF-03), the look while feeding (HF-04), the resume window (HF-06c) and the journal match.
## Owner: T1.

const SIM_PY: String = "res://tools/sim-reference/sim.py"
const PYTHONS: Array[String] = ["/opt/homebrew/bin/python3", "/usr/local/bin/python3", "/usr/bin/python3"]
## DIFF-01's tolerance (test-plan §3C.6, HF-01).
const REL: float = 1e-9
const ABS: float = 1e-12
const T0: int = 1795651200


func _feed(kept: float, flour: float, water: float, flour_id: StringName = &"white_bread") -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	a.flour_g = {flour_id: flour}
	a.water_g = water
	return a


# ------------------------------------------------------------------ the journal and "Last time" match (§15.6)
func test_matches_any_is_within_a_gram_of_an_amount_at_any_hydration() -> void:
	var t: FeedAmounts = FeedAmounts.builtin()
	# Every amount at every preset and flour matches itself, and so do its whole-gram roundings (D-109).
	for id: StringName in t.ids():
		for flour: StringName in SimConstants.FLOUR_IDS:
			for h: StringName in FeedPlanner.HYDRATION_IDS:
				var a: FeedAction = t.action(id, flour, FeedPlanner.HYDRATION_PRESETS[h])
				check(t.matches_any(a), "%s %s %s matches" % [id, flour, h])
				var whole: FeedAction = _feed(roundf(a.kept_g), roundf(a.flour_total_g()), roundf(a.water_g), flour)
				check(t.matches_any(whole), "%s %s %s in whole grams matches" % [id, flour, h])
	# 1 g off on any one of keep, flour and water still matches; just over 1 g doesn't. A keep may be less.
	check(t.matches_any(_feed(51.0, 49.0, 51.0)), "light, 1 g off on each")
	check(not t.matches_any(_feed(51.5, 50.0, 50.0)), "keep 1.5 g over")
	check(not t.matches_any(_feed(50.0, 51.5, 50.0)), "flour 1.5 g off")
	check(not t.matches_any(_feed(50.0, 50.0, 48.5)), "water 1.5 g off")
	check(t.matches_any(_feed(58.0, 58.0, 35.0)), "light at 60% as the scale shows it (34.8 to 35)")
	check(t.matches_any(_feed(27.0, 54.0, 68.0)), "medium at 125% (67.5 to 68)")
	# Hand feeds that match no amount get the grams line and the "Last time" row (mechanics §15.6, §15.7).
	for g: Array in [[5.0, 97.0, 98.0], [25.0, 13.0, 12.0], [66.0, 67.0, 67.0], [16.0, 17.0, 17.0], [20.0, 90.0, 90.0],
			[60.0, 70.0, 70.0], [100.0, 50.0, 50.0]]:
		check(not t.matches_any(_feed(g[0], g[1], g[2])), "%d + %d + %d g matches nothing" % [g[0], g[1], g[2]])
	# The flour type and a two-flour mix don't matter, only the grams.
	var mix := FeedAction.new()
	mix.kept_g = 30.0
	mix.flour_g = {&"white_bread": 40.0, &"rye": 20.0}
	mix.water_g = 60.0
	check(t.matches_any(mix), "30 + 40 white + 20 rye + 60 is medium")
	check(t.matches_any(_feed(14.0, 70.0, 70.0, &"rye")), "hearty in rye")
	# D-110: a keep-all of a jar lighter than the amount's keep is a quick feed, so it matches (D-090).
	check(t.matches_any(_feed(32.0, 50.0, 50.0)), "a 32 g keep-all of light matches")
	for id: StringName in t.ids():
		for h: StringName in FeedPlanner.HYDRATION_IDS:
			for jar: float in [1.0, 9.5, 13.0, 32.0, 49.9]:
				var quick: FeedAction = t.action(id, &"rye", FeedPlanner.HYDRATION_PRESETS[h], jar)
				check(t.matches_any(quick), "%s at %s from a %s g jar matches" % [id, h, jar])
	# The same rule makes a hand feed with an amount's flour and water and a smaller keep a match; it is what
	# the quick path would make from that lighter jar.
	check(t.matches_any(_feed(20.0, 50.0, 50.0)), "20 + 50 + 50 is light from a 20 g jar")
	check(not t.matches_any(_feed(20.0, 50.0, 52.0)), "but not with water 2 g off")
	check(not t.matches_any(null), "no feed matches nothing")


# ------------------------------------------------------------------ HF-01: FeedBounds.cap() is the reference's
func _names(a: Array[StringName]) -> String:
	return ",".join(PackedStringArray(a))


func _cap_eq(c: PackedFloat64Array, want: Array) -> bool:
	return c.size() == 3 and c[0] == float(want[0]) and c[1] == float(want[1]) and c[2] == float(want[2])


func test_hf01_cap_and_notes_match_the_v22_and_v26_vectors() -> void:
	# Spec §21.4 V22: (jar, kept, flour, water) -> (kept, flour, water), exactly.
	var v22: Array = [
		[150.0, 150.0, 10.0, 100.0, 100.0, 50.0, 50.0], [150.0, 2.0, 200.0, 0.0, 5.0, 97.5, 48.75],
		[40.0, 50.0, 50.0, 50.0, 40.0, 50.0, 50.0], [150.0, 50.0, 50.0, 50.0, 50.0, 50.0, 50.0],
		[150.0, 37.0, 63.0, 58.0, 37.0, 63.0, 58.0], [150.0, 100.0, 20.0, 200.0, 100.0, 50.0, 50.0],
		[3.0, 50.0, 50.0, 50.0, 3.0, 50.0, 50.0], [120.0, 60.0, 300.0, 300.0, 60.0, 70.0, 70.0],
	]
	for v: Array in v22:
		var c: PackedFloat64Array = FeedBounds.cap(v[0], v[1], v[2], v[3])
		check(_cap_eq(c, v.slice(4)), "V22 cap%s gives %s, want %s" % [str(v.slice(0, 4)), str(c), str(v.slice(4))])
	check_eq(_names(FeedBounds.notes(100.0, 50.0)), "thin_feed", "V22 100 kept, 50 flour")
	check_eq(_names(FeedBounds.notes(5.0, 97.5)), "big_feed", "V22 5 kept, 97.5 flour")
	check_eq(_names(FeedBounds.notes(50.0, 50.0)), "", "V22 50, 50")
	check_eq(_names(FeedBounds.notes(10.0, 100.0)), "", "V22 10, 100 is 1:10, not over")
	# V26: whole-gram hand feeds, each a fixed point of the cap at a 150 g jar.
	for v: Array in [[5.0, 97.0, 98.0, "big_feed"], [25.0, 13.0, 12.0, "thin_feed"], [66.0, 67.0, 67.0, ""],
			[16.0, 17.0, 17.0, ""]]:
		check(_cap_eq(FeedBounds.cap(150.0, v[0], v[1], v[2]), v.slice(0, 3)), "V26 %s is a fixed point" % str(v.slice(0, 3)))
		check_eq(_names(FeedBounds.notes(v[0], v[1])), v[3], "V26 %s notes" % str(v.slice(0, 3)))


func _python() -> String:
	for p: String in PYTHONS:
		if FileAccess.file_exists(p):
			return p
	return ""


## Runs `sim.py caps <args> --out <file>` and returns its cases, or [] after a failed check.
func _reference_caps(args: PackedStringArray, out_name: String) -> Array:
	var py: String = _python()
	if not check(py != "", "python3 at one of " + str(PYTHONS)):
		return []
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://test_hf01"))
	var out_path: String = ProjectSettings.globalize_path("user://test_hf01/" + out_name)
	var full: PackedStringArray = PackedStringArray(["-I", ProjectSettings.globalize_path(SIM_PY), "caps"])
	full.append_array(args)
	full.append_array(PackedStringArray(["--out", out_path]))
	var output: Array = []
	var code: int = OS.execute(py, full, output, true)
	var said: String = "".join(PackedStringArray(output)).strip_edges()
	if not check(code == 0 and said.ends_with("0 problems"), "sim.py caps %s: exit %d, %s" % [" ".join(args), code, said]):
		return []
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(out_path))
	if not check(doc is Dictionary, "sim.py caps wrote JSON"):
		return []
	var cases: Variant = (doc as Dictionary).get("cases")
	return cases if cases is Array else []


## Compares FeedBounds with each reference case. Whole-gram inputs must match exactly, others within DIFF-01's
## tolerance; notes always exactly. Returns [cases, whole, capped] and checks once.
func _compare_caps(cases: Array, label: String) -> Array[int]:
	var bad: PackedStringArray = PackedStringArray()
	var whole: int = 0
	var capped: int = 0
	for item: Variant in cases:
		var c: Dictionary = item
		var out: Dictionary = c["out"]
		var jar: float = float(c["jar_g"])
		var x: PackedFloat64Array = PackedFloat64Array([float(c["kept"]), float(c["flour"]), float(c["water"])])
		var want: PackedFloat64Array = PackedFloat64Array([float(out["kept"]), float(out["flour"]), float(out["water"])])
		var got: PackedFloat64Array = FeedBounds.cap(jar, x[0], x[1], x[2])
		var is_whole: bool = jar == roundf(jar) and x[0] == roundf(x[0]) and x[1] == roundf(x[1]) and x[2] == roundf(x[2])
		whole += 1 if is_whole else 0
		capped += 1 if want != x else 0
		for i: int in 3:
			var ok: bool = got[i] == want[i] if is_whole else is_close(got[i], want[i], REL, ABS)
			if not ok:
				bad.append("jar %s in %s: got %s, want %s" % [jar, str(x), str(got), str(want)])
				break
		var notes: Array = c["notes"]
		if _names(FeedBounds.notes(got[0], got[1])) != ",".join(PackedStringArray(notes)):
			bad.append("jar %s in %s: notes %s, want %s" % [jar, str(x), str(FeedBounds.notes(got[0], got[1])), str(notes)])
	check(bad.is_empty(), "%s: %d of %d differ:\n    %s" % [label, bad.size(), cases.size(), "\n    ".join(bad.slice(0, 8))])
	return [cases.size(), whole, capped]


func test_hf01_cap_matches_sim_py_over_a_seeded_sweep() -> void:
	var cases: Array = _reference_caps(PackedStringArray(["--seed", "1", "--count", "10000"]), "seed1.json")
	var n: Array[int] = _compare_caps(cases, "seed 1")
	check_eq(n[0], 10000, "10,000 cases")
	check_eq(n[2], 5748, "seed 1 caps 5,748 of them (test-plan §3C.6)")
	check(n[1] > 4000, "%d have whole-gram inputs, compared exactly" % n[1])
	print("    HF-01 seed 1: %d cases, %d whole-gram exact, %d capped, all match" % n)


func test_hf01_cap_matches_sim_py_on_godot_made_inputs() -> void:
	# The scale's whole grams and the bounds' own edges, from Godot's side, through `caps --in`.
	var rng := RandomNumberGenerator.new()
	rng.seed = 6107
	var inputs: Array = []
	for i: int in 3000:
		var jar: float = float(rng.randi_range(1, 210))
		var k: float = float(rng.randi_range(0, 120))
		var f_lo: float = maxf(10.0, 0.5 * clampf(k, minf(5.0, jar), minf(100.0, jar)))
		var f: float = [f_lo, f_lo - 0.5, f_lo + 0.5, float(rng.randi_range(0, 120)), (200.0 - k) / 2.0][i % 5]
		var w: float = [f * 0.5, f * 1.5, 200.0 - k - f, float(rng.randi_range(0, 160)), f][(i / 5) % 5]
		if i % 3 == 0:
			jar += rng.randf()
		inputs.append({"jar_g": jar, "kept": maxf(0.0, k), "flour": maxf(0.0, f), "water": maxf(0.0, w)})
	var in_path: String = ProjectSettings.globalize_path("user://test_hf01/godot_in.json")
	DirAccess.make_dir_recursive_absolute(in_path.get_base_dir())
	var fh: FileAccess = FileAccess.open(in_path, FileAccess.WRITE)
	fh.store_string(JSON.stringify({"cases": inputs}, "", false, true))
	fh.close()
	var cases: Array = _reference_caps(PackedStringArray(["--in", in_path]), "godot_out.json")
	var n: Array[int] = _compare_caps(cases, "caps --in")
	check_eq(n[0], 3000, "3,000 cases")
	print("    HF-01 --in: %d cases, %d whole-gram exact, %d capped, all match" % n)


# ------------------------------------------------------------------ HF-02: the draft in whole grams (D-109)
func _draft(jar: float, target: FeedAction = null) -> FeedDraft:
	var d := FeedDraft.new()
	d.jar_g = jar
	d.kept_g = jar
	d.target = target
	d.step = FeedDraft.STEP_DISCARD
	return d


func _light() -> FeedAction:
	return FeedAmounts.builtin().action(&"light", &"white_bread", FeedPlanner.SLICE_HYDRATION_PCT)


func test_hf02_discard_only_goes_down_to_the_keep_floor() -> void:
	var d: FeedDraft = _draft(150.0, _light())
	check_eq(d.scale_g(), 150, "the scale shows the jar")
	check_eq(d.can_advance(), FeedDraft.NOTE_KEEP_MAX, "150 g kept waits on 100 g")
	check_eq(d.bound_g(FeedDraft.NOTE_KEEP_MAX), 100, "{grams} 100")
	check_eq(d.set_kept(200.0), 150.0, "starter can't be put back")
	check_eq(d.apply_input(FeedDraft.STEP_DISCARD, 49.5), 49.5, "a spoonful of 49.5 g")
	check_eq(d.can_advance(), FeedDraft.NOTE_KEEP_MAX, "100.5 g shows as 101")
	d.set_kept(100.4)
	check_eq(d.can_advance(), &"", "100.4 g shows as 100")
	check_eq(d.apply_input(FeedDraft.STEP_FLOUR, 10.0), 0.0, "a stale flour input does nothing on Discard")
	check_eq(d.apply_input(FeedDraft.STEP_DISCARD, 500.0), 95.4, "down to the floor and no further")
	check_eq(d.kept_g, 5.0, "5 g kept")
	check_eq(d.limit_key(), FeedDraft.NOTE_KEEP_MIN, "the spoon comes up empty")
	check_eq(d.bound_g(FeedDraft.NOTE_KEEP_MIN), 5, "{grams} 5")
	check_eq(d.target_g(FeedDraft.STEP_DISCARD), 50, "the target is still light's 50 g")
	var small: FeedDraft = _draft(3.4)
	check_eq(small.set_kept(1.0), 3.4, "a jar under 5 g keeps all of it")
	check_eq(small.limit_key(), &"", "and no keep note: there's nothing to spoon")


func test_hf02_flour_water_and_the_whole_gram_edges() -> void:
	# qa-6c's edges: keep 5 tops out at flour 97 and water 98; keep 21 needs 11 then 6; keep 33 needs 17 then 9.
	for e: Array in [[5.0, 97, 98, 3, 49], [21.0, 89, 90, 11, 6], [33.0, 83, 84, 17, 9], [50.0, 75, 75, 25, 13]]:
		var d: FeedDraft = _draft(150.0)
		d.set_kept(e[0])
		d.step = FeedDraft.STEP_FLOUR
		check_eq(d.can_advance(), FeedDraft.NOTE_FLOUR_MIN, "keep %d: no flour yet" % e[0])
		check_eq(d.bound_g(FeedDraft.NOTE_FLOUR_MIN), e[3] if e[0] != 5.0 else 10, "keep %d: flour {grams}" % e[0])
		check_eq(d.back_step(), FeedDraft.STEP_DISCARD, "keep %d: back to Discard before flour" % e[0])
		d.add_flour(500.0)
		check_eq(roundi(d.flour_g), e[1], "keep %d: flour tops out at %d" % [e[0], e[1]])
		check_eq(d.limit_key(), FeedDraft.NOTE_FLOUR_MAX, "keep %d: on the flour's own cap" % e[0])
		check_eq(d.back_step(), &"", "keep %d: no going back once flour is in" % e[0])
		check_eq(d.set_kept(1.0), e[0], "keep %d: and the keep is fixed" % e[0])
		d.step = FeedDraft.STEP_WATER
		check_eq(d.can_advance(), FeedDraft.NOTE_WATER_MIN, "keep %d: no water yet" % e[0])
		d.add_water(500.0)
		check_eq(roundi(d.water_g), e[2], "keep %d: water tops out at %d" % [e[0], e[2]])
		check_eq(d.limit_key(), FeedDraft.NOTE_TOTAL_MAX, "keep %d: the 200 g total stops water first" % e[0])
		check_eq(d.can_advance(), &"", "keep %d: ready to stir" % e[0])
		check_eq(d.scale_g(), roundi(d.water_g), "keep %d: the scale shows the water" % e[0])
		var a: FeedAction = d.to_action()
		check_eq([a.kept_g, a.flour_total_g(), a.water_g], [e[0], float(e[1]), float(e[2])], "keep %d: applied as shown" % e[0])
		check_eq(FeedBounds.check(a, _probe_state(150.0)), &"", "keep %d: check() accepts it" % e[0])
		# The minimums, one gram under and on.
		var m: FeedDraft = _draft(150.0)
		m.set_kept(e[0])
		m.step = FeedDraft.STEP_FLOUR
		var f_min: int = maxi(10, e[3]) if e[0] != 5.0 else 10
		m.add_flour(f_min - 1.0)
		check_eq(m.can_advance(), FeedDraft.NOTE_FLOUR_MIN, "keep %d: %d g flour is 1 under" % [e[0], f_min - 1])
		m.add_flour(1.0)
		check_eq(m.can_advance(), &"", "keep %d: %d g flour is enough" % [e[0], f_min])
		if e[0] == 21.0 or e[0] == 33.0:
			m.step = FeedDraft.STEP_WATER
			m.add_water(e[4] - 1.0)
			check_eq(m.can_advance(), FeedDraft.NOTE_WATER_MIN, "keep %d: %d g water is 1 under" % [e[0], e[4] - 1])
			check_eq(m.bound_g(FeedDraft.NOTE_WATER_MIN), e[4], "keep %d: water {grams}" % e[0])
			m.add_water(1.0)
			check_eq(m.can_advance(), FeedDraft.NOTE_TOTAL_MIN if e[0] + f_min + e[4] < 50 else &"",
				"keep %d: %d g water" % [e[0], e[4]])


func test_hf02_total_minimum_stir_band_and_notes() -> void:
	var d: FeedDraft = _draft(20.0)
	d.set_kept(5.0)
	d.step = FeedDraft.STEP_FLOUR
	d.add_flour(10.0)
	d.step = FeedDraft.STEP_WATER
	d.add_water(5.0)
	check_eq(d.can_advance(), FeedDraft.NOTE_TOTAL_MIN, "5 + 10 + 5 g is under 50 g")
	check_eq(d.bound_g(FeedDraft.NOTE_TOTAL_MIN), 50, "{grams} 50")
	check_eq(d.back_step(), FeedDraft.STEP_FLOUR, "Water goes back to Flour before stirring")
	var t: FeedDraft = _draft(150.0)
	t.set_kept(100.0)
	t.step = FeedDraft.STEP_FLOUR
	t.add_flour(50.0)
	check_eq(t.notes().size(), 0, "no soft note while flour is still going in")
	t.step = FeedDraft.STEP_WATER
	t.add_water(50.0)
	check_eq(_names(t.notes()), String(FeedDraft.NOTE_THIN), "100 + 50 + 50 is a thin feed")
	t.step = FeedDraft.STEP_STIR
	check_eq(t.can_advance(), FeedDraft.WAIT_STIR, "Stir waits for the stirring")
	check_eq(t.apply_input(FeedDraft.STEP_STIR, 0.6), 0.6, "a circle and a bit")
	check_eq(t.apply_input(FeedDraft.STEP_STIR, 0.6), 0.4, "progress stops at 1")
	check_eq(t.can_advance(), &"", "stirred")
	check_eq(t.add_water(5.0), 0.0, "no water once stirring starts")
	check_eq(t.add_flour(5.0), 0.0, "nor flour")
	t.step = FeedDraft.STEP_WATER
	check_eq(t.back_step(), &"", "and no going back")
	t.step = FeedDraft.STEP_BAND
	check_eq(t.apply_input(FeedDraft.STEP_BAND, 1.4), 1.0, "the band stays in the jar")
	check_eq(t.set_band(-1.0), FeedDraft.BAND_SKIPPED, "or is skipped")
	check_eq(t.scale_g(), 200, "the scale shows the total")
	var b: FeedDraft = _draft(150.0)
	b.set_kept(5.0)
	b.step = FeedDraft.STEP_FLOUR
	b.add_flour(97.0)
	b.step = FeedDraft.STEP_WATER
	b.add_water(98.0)
	check_eq(_names(b.notes()), String(FeedDraft.NOTE_BIG), "5 + 97 + 98 is a big feed")


func test_hf02_hooch_pour_off_and_stir_in() -> void:
	var p: FeedDraft = _draft(120.0)
	p.hooch_g = 6.3
	p.step = FeedDraft.STEP_HOOCH
	p.hooch_choice = FeedDraft.HOOCH_STIR_IN
	check_eq(p.apply_input(FeedDraft.STEP_HOOCH, 2.0), 2.0, "tip off 2 g")
	check_eq(p.hooch_choice, FeedDraft.HOOCH_POUR_OFF, "any pouring is a pour-off")
	check_eq(p.scale_g(), 118, "the scale drops by it")
	p.finish_hooch()
	check(is_equal_approx(p.hooch_poured_g, 6.3), "Next pours off the rest")
	check(is_equal_approx(p.available_g(), 113.7) and is_equal_approx(p.kept_g, 113.7), "113.7 g left to keep")
	check_eq(p.pour_hooch(1.0), 0.0, "nothing left to pour")
	var s: FeedDraft = _draft(120.0)
	s.hooch_g = 6.3
	s.step = FeedDraft.STEP_HOOCH
	s.finish_hooch()
	check_eq(s.hooch_choice, FeedDraft.HOOCH_STIR_IN, "Next before any pouring stirs it in")
	check_eq(s.available_g(), 120.0, "and the jar keeps its weight")
	var late: FeedDraft = _draft(120.0)
	late.hooch_g = 6.3
	late.set_kept(50.0)
	late.add_flour(25.0)
	check_eq(late.pour_hooch(3.0), 0.0, "no pouring once flour is in")


func test_hf02_the_fractional_jar_keeps_its_exact_weight() -> void:
	# The one exception to whole grams (D-109): a jar of 37.8 g kept whole shows 38 g but applies 37.8 g.
	var d: FeedDraft = _draft(37.8)
	d.step = FeedDraft.STEP_FLOUR
	d.add_flour(40.0)
	d.step = FeedDraft.STEP_WATER
	d.add_water(40.0)
	check_eq(d.scale_g(), 40, "the scale shows whole grams")
	var a: FeedAction = d.to_action()
	check_eq([a.kept_g, a.flour_total_g(), a.water_g], [37.8, 40.0, 40.0], "never more than is in the jar")
	check_eq(FeedBounds.check(a, _probe_state(37.8)), &"", "check() accepts it")
	# Under 5 g the whole jar is the floor too, so the flour and water tops come from the exact 4.1 g.
	var tiny: FeedDraft = _draft(4.1)
	tiny.step = FeedDraft.STEP_FLOUR
	tiny.add_flour(500.0)
	check_eq(tiny.flour_g, 97.0, "flour tops out at floor((200 - 4.1) / 2) = 97 g")
	tiny.step = FeedDraft.STEP_WATER
	tiny.add_water(500.0)
	check_eq(tiny.water_g, 98.0, "water at floor(200 - 4.1 - 97) = 98 g")
	var ta: FeedAction = tiny.to_action()
	check_eq([ta.kept_g, ta.flour_total_g(), ta.water_g], [4.1, 97.0, 98.0], "applied as shown, keep exact")
	check_eq(FeedBounds.check(ta, _probe_state(4.1)), &"", "check() accepts it")


func test_hf02_target_is_the_quick_path_in_whole_grams() -> void:
	# D-109: "Do it for me" lands on the quick path's grams rounded half away from zero (34.8 g is 35 g).
	var t: FeedAmounts = FeedAmounts.builtin()
	for id: StringName in t.ids():
		for h: StringName in FeedPlanner.HYDRATION_IDS:
			for jar: float in [150.0, 120.0, 32.0, 3.0]:
				var plan: FeedAction = t.action(id, &"rye", FeedPlanner.HYDRATION_PRESETS[h], jar)
				var d: FeedDraft = _draft(jar, plan)
				d.flour_id = &"rye"
				d.set_kept(d.target_g(FeedDraft.STEP_DISCARD))
				d.step = FeedDraft.STEP_FLOUR
				d.add_flour(d.target_g(FeedDraft.STEP_FLOUR))
				d.step = FeedDraft.STEP_WATER
				d.add_water(d.target_g(FeedDraft.STEP_WATER))
				var label: String = "%s at %s, %s g jar" % [id, h, jar]
				var a: FeedAction = d.to_action()
				check_eq([a.kept_g, a.flour_total_g(), a.water_g],
					[minf(roundf(plan.kept_g), jar), roundf(plan.flour_total_g()), roundf(plan.water_g)], label)
				check_eq(d.can_advance(), &"", label + " can go on")
				check(t.matches_any(a), label + " logs its ratio (D-110)")
	check_eq(_draft(150.0).target_g(FeedDraft.STEP_FLOUR), -1, "no target, no number")


func test_hf02_seeded_drafts_apply_as_shown_and_always_pass_check() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var bad: PackedStringArray = PackedStringArray()
	var shown: int = 0
	for i: int in 10000:
		var s := StarterState.new()
		s.mass_g = float(rng.randi_range(1, 210)) + (rng.randf() if i % 4 == 0 else 0.0)
		s.hooch = rng.randf() if i % 5 == 0 else 0.0
		var d: FeedDraft = _draft(s.mass_g)
		d.hooch_g = FeedBounds.hooch_g(s) if s.hooch >= CatchUp.HOOCH_VISIBLE else 0.0
		d.hooch_choice = FeedDraft.HOOCH_STIR_IN if d.hooch_g > 0.0 else FeedDraft.HOOCH_POUR_OFF
		d.step = FeedDraft.STEP_HOOCH
		if d.hooch_g > 0.0 and rng.randf() < 0.5:
			d.apply_input(FeedDraft.STEP_HOOCH, rng.randf() * d.hooch_g)
			d.finish_hooch()
		d.step = FeedDraft.STEP_DISCARD
		d.apply_input(FeedDraft.STEP_DISCARD, rng.randf() * d.kept_g)
		if d.can_advance() != &"":
			d.set_kept(100.0)
		d.step = FeedDraft.STEP_FLOUR
		d.apply_input(FeedDraft.STEP_FLOUR, float(rng.randi_range(0, 150)))
		if d.can_advance() != &"":
			d.add_flour(d.bound_g(FeedDraft.NOTE_FLOUR_MIN) - roundf(d.flour_g))
		d.step = FeedDraft.STEP_WATER
		d.apply_input(FeedDraft.STEP_WATER, float(rng.randi_range(0, 200)))
		if d.can_advance() == FeedDraft.NOTE_WATER_MIN:
			d.add_water(d.bound_g(FeedDraft.NOTE_WATER_MIN) - roundf(d.water_g))
		var a: FeedAction = d.to_action()
		var c: PackedFloat64Array = FeedBounds.cap(d.available_g(), a.kept_g, a.flour_total_g(), a.water_g)
		var label: String = "case %d jar %s hooch %s" % [i, s.mass_g, d.hooch_poured_g]
		if c != PackedFloat64Array([a.kept_g, a.flour_total_g(), a.water_g]):
			bad.append("%s: %s is not a fixed point (%s)" % [label, str([a.kept_g, a.flour_total_g(), a.water_g]), str(c)])
		var why: StringName = FeedBounds.check(a, s)
		if why != &"":
			bad.append("%s: check() says %s" % [label, why])
		if d.can_advance() == &"":
			shown += 1
			var whole: bool = a.flour_total_g() == roundf(d.flour_g) and a.water_g == roundf(d.water_g) \
					and (a.kept_g == roundf(d.kept_g) or a.kept_g == d.available_g())
			if not whole:
				bad.append("%s: applied %s, scale showed %s" % [label, str([a.kept_g, a.flour_total_g(), a.water_g]),
					str([roundf(d.kept_g), roundf(d.flour_g), roundf(d.water_g)])])
	check(bad.is_empty(), "%d problems:\n    %s" % [bad.size(), "\n    ".join(bad.slice(0, 10))])
	check(shown > 9000, "%d of 10,000 drafts could go on to Stir and applied exactly what the scale showed" % shown)


func _probe_state(mass_g: float) -> StarterState:
	var s := StarterState.new()
	s.mass_g = mass_g
	return s


# ------------------------------------------------------------------ HF-03: validate through FeedBounds.check
func test_hf03_every_quick_feed_and_every_cap_passes_validate() -> void:
	var t: FeedAmounts = FeedAmounts.builtin()
	var catalog: SimCatalog = SimCatalog.builtin()
	var env: EnvironmentState = EnvironmentState.make(24.0, 0.5)
	var bad: PackedStringArray = PackedStringArray()
	for id: StringName in t.ids():
		for flour: StringName in SimConstants.FLOUR_IDS:
			for h: StringName in FeedPlanner.HYDRATION_IDS:
				for jar: float in [1.0, 3.0, 4.9, 13.0, 32.0, 49.9, 80.0, 150.0, 155.0, 200.0]:
					var a: FeedAction = t.action(id, flour, FeedPlanner.HYDRATION_PRESETS[h], jar)
					var why: StringName = a.validate(_probe_state(jar), env, catalog)
					if why != &"":
						bad.append("%s %s %s from %s g: %s" % [id, flour, h, jar, why])
	check(bad.is_empty(), "6A amounts refused:\n    " + "\n    ".join(bad.slice(0, 10)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var refused: int = 0
	for i: int in 5000:
		var jar: float = 1.0 + rng.randf() * 209.0
		var c: PackedFloat64Array = FeedBounds.cap(jar, rng.randf() * 250.0, rng.randf() * 300.0, rng.randf() * 400.0)
		var a := FeedAction.new()
		a.kept_g = c[0]
		a.flour_g = {&"whole_wheat": c[1]}
		a.water_g = c[2]
		refused += 1 if a.validate(_probe_state(jar), env, catalog) != &"" else 0
	check_eq(refused, 0, "every cap() result of 5,000 passes validate()")
	# 6D (D-115): outside the 6C box only FeedLimits' physical limits refuse (the box's own reasons are gone).
	var out := FeedAction.new()
	out.flour_g = {&"white_bread": 50.0}
	out.water_g = 50.0
	out.kept_g = 101.0
	check_eq(out.validate(_probe_state(150.0), env, catalog), GameAction.REASON_MASS, "101 + 50 + 50 is over 200 g")
	out.kept_g = 151.0
	out.water_g = 0.0
	out.flour_g = {}
	check_eq(out.validate(_probe_state(150.0), env, catalog), GameAction.REASON_KEEP_RANGE, "a keep over the jar")
	out.kept_g = 50.0
	for w: float in [24.0, 76.0]:
		out.flour_g = {&"white_bread": 50.0}
		out.water_g = w
		check_eq(out.validate(_probe_state(150.0), env, catalog), &"", "water %d g is the player's call" % w)
	out.flour_g = {&"white_bread": 9.0}
	out.kept_g = 5.0
	out.water_g = 9.0
	check_eq(out.validate(_probe_state(150.0), env, catalog), &"", "9 g of flour is a feed")
	var moldy: StarterState = _probe_state(150.0)
	moldy.moldy = true
	check_eq(_light().validate(moldy, env, catalog), GameAction.REASON_MOLDY, "moldy first")


# ------------------------------------------------------------------ HF-04: the look while feeding
func _states() -> Array[StarterState]:
	var env: EnvironmentState = EnvironmentState.make(24.0, 0.5)
	var out: Array[StarterState] = []
	var s: StarterState = StarterPresets.make(&"new_game", T0)
	for hours: int in [0, 3, 7, 12, 30]:
		var x: StarterState = s.copy()
		for i: int in hours * 60:
			Sim.step(x, env)
		out.append(x)
	return out


func test_hf04_during_feed_at_full_mix_is_the_fed_look() -> void:
	var env: EnvironmentState = EnvironmentState.make(24.0, 0.5)
	var states: Array[StarterState] = _states()
	check(states[4].hooch >= CatchUp.HOOCH_VISIBLE, "the 30 h starter has visible hooch (%.2f)" % states[4].hooch)
	var worst: float = 0.0
	var worst_at: String = ""
	for s: StarterState in states:
		for choice: StringName in [FeedDraft.HOOCH_POUR_OFF, FeedDraft.HOOCH_STIR_IN]:
			var d: FeedDraft = _draft(s.mass_g, _light())
			d.hooch_g = FeedBounds.hooch_g(s) if s.hooch >= CatchUp.HOOCH_VISIBLE else 0.0
			d.hooch_choice = choice
			if choice == FeedDraft.HOOCH_POUR_OFF and d.hooch_g > 0.0:
				d.step = FeedDraft.STEP_HOOCH
				d.apply_input(FeedDraft.STEP_HOOCH, d.hooch_g)
			d.set_kept(d.target_g(FeedDraft.STEP_DISCARD))
			d.add_flour(d.target_g(FeedDraft.STEP_FLOUR))
			d.add_water(d.target_g(FeedDraft.STEP_WATER))
			d.add_stir(1.0)
			var during: VisualParams = VisualMapper.during_feed(s, env, d)
			check(during.feed_active and during.feed_mix == 1.0, "feeding, fully mixed")
			check(during.feed_flour_m == 0.0 and during.feed_water_m == 0.0, "the layers are mixed in")
			var a: FeedAction = d.to_action()
			for u: float in [0.0, 0.5, 1.0]:
				var fed: StarterState = s.copy()
				Sim.feed(fed, a.kept_g, a.flour_g, a.water_g, u, a.hooch_choice == FeedDraft.HOOCH_STIR_IN)
				var after: Dictionary = VisualMapper.from_state(fed, env).to_dict()
				var now: Dictionary = during.to_dict()
				for k: String in after:
					if k.begins_with("feed_"):
						continue
					var x: Array = after[k] if after[k] is Array else [after[k]]
					var y: Array = now[k] if now[k] is Array else [now[k]]
					for j: int in x.size():
						var diff: float = absf(float(x[j]) - float(y[j]))
						if diff > worst:
							worst = diff
							worst_at = "%s (rise %.2f, %s, feed_u %s)" % [k, s.rise, choice, u]
	check(worst <= 0.001, "at full mix every field is within 0.001 of the fed look; worst %.6f at %s" % [worst, worst_at])
	print("    HF-04 worst field difference at full mix: %.6f (%s)" % [worst, worst_at])


func test_hf04_layers_level_and_hooch_before_stirring() -> void:
	var env: EnvironmentState = EnvironmentState.make(24.0, 0.5)
	var s: StarterState = _states()[4]
	var live: VisualParams = VisualMapper.from_state(s, env)
	var d: FeedDraft = _draft(s.mass_g, _light())
	d.hooch_g = FeedBounds.hooch_g(s)
	d.step = FeedDraft.STEP_HOOCH
	d.apply_input(FeedDraft.STEP_HOOCH, d.hooch_g / 2.0)
	var v: VisualParams = VisualMapper.during_feed(s, env, d)
	check(is_equal_approx(v.hooch_depth, live.hooch_depth * 0.5), "half the hooch poured, half the band")
	d.finish_hooch()
	d.set_kept(50.0)
	d.add_flour(50.0)
	d.add_water(50.0)
	v = VisualMapper.during_feed(s, env, d)
	check_eq(v.hooch_depth, 0.0, "all poured off")
	check(is_equal_approx(v.level_m, 50.0 * VisualMapper.LEVEL_M_PER_G), "the level is the starter kept")
	check(is_equal_approx(v.feed_flour_m, 50.0 * VisualMapper.LEVEL_M_PER_G), "a flour layer")
	check(is_equal_approx(v.feed_water_m, 50.0 * VisualMapper.LEVEL_M_PER_G), "a water layer")
	check_eq(v.feed_mix, 0.0, "not stirred")
	check_eq(v.rise, live.rise, "the live state's rise")
	d.add_stir(0.5)
	v = VisualMapper.during_feed(s, env, d)
	check(is_equal_approx(v.feed_flour_m, 25.0 * VisualMapper.LEVEL_M_PER_G), "half stirred, half the layer")
	check(absf(v.level_m - 100.0 * VisualMapper.LEVEL_M_PER_G) < 0.0005, "and the level halfway to 150 g")
	var big: FeedDraft = _draft(150.0)
	big.set_kept(5.0)
	big.add_flour(97.0)
	big.add_water(98.0)
	check(is_equal_approx(VisualMapper.during_feed(_states()[1], env, big).feed_water_m, 98.0 * VisualMapper.LEVEL_M_PER_G),
		"the most water a feed can hold, 98 g, stays under the layer's top")
	big.water_g = 300.0
	check_eq(VisualMapper.during_feed(_states()[1], env, big).feed_water_m, VisualMapper.FEED_LAYER_M_MAX,
		"a layer stops at its top")


func test_hf04_a_refused_draft_or_a_moldy_starter_shows_the_plain_jar() -> void:
	var env: EnvironmentState = EnvironmentState.make(24.0, 0.5)
	var s: StarterState = _states()[2]
	var plain: Dictionary = VisualMapper.from_state(s, env).to_dict()
	var refused: FeedDraft = _draft(s.mass_g)
	refused.reason_key = GameAction.REASON_MOLDY
	check_eq(VisualMapper.during_feed(s, env, null).to_dict(), plain, "no draft")
	check_eq(VisualMapper.during_feed(s, env, refused).to_dict(), plain, "a refused draft")
	check(not VisualMapper.during_feed(s, env, refused).feed_active, "feed_active stays false")
	var moldy: StarterState = s.copy()
	moldy.moldy = true
	var d: FeedDraft = _draft(s.mass_g)
	check_eq(VisualMapper.during_feed(moldy, env, d).to_dict(), VisualMapper.from_state(moldy, env).to_dict(), "moldy")
	check(not VisualMapper.during_feed(moldy, env, d).feed_active, "and not feeding")


# ------------------------------------------------------------------ HF-06c: the resume window, grid to grid
func _summary(span_s: int, reanchored: bool = false) -> CatchUpResult:
	var r := CatchUpResult.new()
	r.from_unix = T0
	r.to_unix = T0 + span_s
	r.reanchored = reanchored
	return r


func test_hf06c_survives_resume_spans() -> void:
	check(FeedDraft.survives_resume(null), "nothing caught up")
	check(FeedDraft.survives_resume(CatchUpResult.empty(T0)), "a hold")
	check(FeedDraft.survives_resume(_summary(0)), "0 s")
	check(FeedDraft.survives_resume(_summary(540)), "540 s: an absence of 9:00 at most (D-110)")
	check(FeedDraft.survives_resume(_summary(599)), "599 s")
	check(not FeedDraft.survives_resume(_summary(600)), "600 s drops")
	check(not FeedDraft.survives_resume(_summary(601)), "601 s drops")
	check(FeedDraft.survives_resume(_summary(-3600)), "a clock that went back resumes")
	check(not FeedDraft.survives_resume(_summary(0, true)), "a reanchored clock drops")
