extends TestCase
## Phase 6D JarDraft ops (architecture §17.2; mechanics §16.2, §16.3, §16.6; HF-02's and HF-14's T1 side; QA-P6-33,
## QA-P6-38): pour-out in proportion down to the scrape, the hooch's all-or-nothing pour, capacity, stirs and the
## snap, the exact landings, the bag pick, the lid rule, the usual-move hint and "Do it for me". Owner: T1.

const SEED: int = 61817
const EPS: float = 1e-9


## A jar opened on `mass` g at 100%, lid off, the four bags, planning 50 + {white_bread: 50} + 50.
func _open(mass: float = 100.0, hooch: float = 0.0, choice: StringName = &"pour_off") -> JarDraft:
	var s: StarterState = SimFixtures.mature()
	s.mass_g = mass
	s.hooch = hooch
	var d := JarDraft.new()
	d.jar_g = mass
	d.culture_hydration_pct = s.culture_hydration
	d.kept_g = mass
	if hooch >= CatchUp.HOOCH_VISIBLE:
		d.hooch_g = FeedLimits.hooch_g(s)
		d.hooch_state = JarDraft.HOOCH_ON_TOP
	d.bags.assign(SimConstants.FLOUR_IDS)
	d.bag = &"white_bread"
	d.state_at_open = s
	d.lid_off = true
	d.was_opened = true
	var p := FeedAction.new()
	p.kept_g = 50.0
	p.flour_g = {&"white_bread": 50.0} as Dictionary[StringName, float]
	p.water_g = 50.0
	p.hooch_choice = choice
	d.plan = p
	return d


func _run(d: JarDraft, step: Dictionary) -> void:
	var to: float = step["to"]
	match step["op"]:
		&"open_lid":
			d.lid_off = true
			d.was_opened = true
		&"pour_out":
			d.pour_out_to_kept(to)
		&"pour_flour":
			d.pour_flour_to(step["flour_id"], to)
		&"pour_water":
			d.pour_water_to(to)
		&"stir_to":
			d.stir_to(to)
		&"band":
			d.set_band(to)
		&"close_lid":
			d.lid_off = false


func _ops(d: JarDraft) -> Array[StringName]:
	var out: Array[StringName] = []
	for st: Dictionary in d.assist_ops():
		out.append(st["op"])
	return out


# ------------------------------------------------------------------ pour out
func test_pour_out_keeps_the_ratio_and_stops_at_the_scrape() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _open(100.0)
	check_close(d.pour_out(40.0), 40.0, EPS, EPS, "nothing added yet: only the kept starter goes down")
	check_close(d.kept_g, 60.0, EPS, EPS, "60 g kept")
	check(d.poured and d.body_changed(), "a pour-out changes the body")
	d.pour_flour(30.0)
	d.bag = &"rye"
	d.pour_flour(10.0)
	d.pour_water(40.0)
	d.stir_by(0.5)
	var parts: PackedFloat64Array = d.ratio_parts()
	var shares: Dictionary = d.shares()
	var loose_k: float = d.loose_g() / d.total_g()
	check_close(d.pour_out(70.0), 70.0, EPS, EPS, "70 g of the mix")
	check_close(d.total_g(), 70.0, EPS, EPS, "140 g less 70")
	for i: int in 3:
		check_close(d.ratio_parts()[i], parts[i], EPS, EPS, "ratio part %d holds" % i)
	for id: Variant in shares:
		check_close(d.shares()[id], shares[id], EPS, EPS, "%s's share holds" % id)
	check_close(d.loose_g() / d.total_g(), loose_k, EPS, EPS, "the loose layers come out in proportion too")
	check_eq(d.last_limit, &"", "no limit yet")
	check_close(d.pour_out(500.0), 65.0, EPS, EPS, "a big pour stops at the scrape")
	check_close(d.total_g(), SimConstants.SCRAPE_G, EPS, EPS, "5 g stays")
	check_eq(d.last_limit, JarDraft.LIMIT_SCRAPE, "the limit is the scrape")
	check_eq(d.pour_out(1.0), 0.0, "a jar at the scrape pours nothing")
	var tiny: JarDraft = _open(4.0)
	check_eq(tiny.pour_out(2.0), 0.0, "a 4 g jar pours nothing")
	check(not tiny.poured, "and isn't poured")
	for bad: float in [0.0, -3.0, NAN]:
		check_eq(_open().pour_out(bad), 0.0, "pour_out(%s) accepts 0" % bad)


func test_hooch_leaves_whole_then_the_scrape_applies() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _open(100.0, 0.5)
	check_close(d.hooch_g, 15.0, EPS, EPS, "0.3 x 0.5 x 100 g of hooch")
	check_close(d.pour_out(1.0), 15.0, EPS, EPS, "the first pour takes the whole layer, even for 1 g")
	check_eq(d.hooch_state, JarDraft.HOOCH_POURED, "poured")
	check_eq(d.to_action().hooch_choice, &"pour_off", "pour_off")
	check_close(d.kept_g, 85.0, EPS, EPS, "the keep loses the hooch")
	check_close(d.pour_out(5.0), 5.0, EPS, EPS, "then starter")
	# QA-P6-33: a 6 g jar at hooch 1 pours to 4.2 g. All the hooch goes, then the scrape stops the rest.
	var six: JarDraft = _open(6.0, 1.0)
	check_close(six.pour_out(3.0), 1.8, EPS, EPS, "1.8 g of hooch, past the scrape")
	check_close(six.total_g(), 4.2, EPS, EPS, "4.2 g left")
	check_eq(six.last_limit, JarDraft.LIMIT_SCRAPE, "the scrape stops the rest")
	var s: StarterState = six.state_at_open.copy()
	var a: FeedAction = six.to_action()
	check_eq(FeedLimits.check(a, s), &"", "check() passes the 4.2 g adjust")
	Sim.feed(s, a.kept_g, a.flour_g, a.water_g, 0.5, a.hooch_choice == &"stir_in")
	check_close(s.mass_g, six.total_g(), EPS, EPS, "the sim's mass equals the scale")
	var st: JarDraft = _open(100.0, 0.5)
	st.stir_by(0.1)
	check_eq([st.hooch_state, st.to_action().hooch_choice], [JarDraft.HOOCH_STIRRED, &"stir_in"], "a stir first: stir_in")
	st.pour_out(10.0)
	check_close(st.kept_g, 90.0, EPS, EPS, "stirred hooch is starter now")
	var left: JarDraft = _open(100.0, 0.5)
	left.pour_flour(20.0)
	check_eq(left.to_action().hooch_choice, &"stir_in", "never handled: stir_in, whatever went in sits on it")


# ------------------------------------------------------------------ add, stir, band, bags
func test_pours_stop_at_capacity_and_stirs_mix_the_loose_layers() -> void:
	if not require(&"p6d_contracts"):
		return
	# Phase 8 wave 1: pours stop at the brim, BRIM_G (200 g in 6D). A jar 100 g under it, just fed (peak_rise 1).
	var d: JarDraft = _open(SimConstants.BRIM_G - 100.0)
	d.state_at_open.peak_rise = 1.0
	check_close(d.pour_flour(30.0), 30.0, EPS, EPS, "30 g of white_bread")
	check_close(d.pour_water(80.0), 70.0, EPS, EPS, "the water stops at the brim")
	check_eq(d.last_limit, JarDraft.LIMIT_FULL, "the limit is full")
	check_close(d.total_g(), SimConstants.BRIM_G, EPS, EPS, "exactly BRIM_G")
	check_eq(d.pour_flour(1.0), 0.0, "nothing more fits")
	check_close(d.loose_g(), 100.0, EPS, EPS, "all of it loose")
	check_eq(d.stir_by(1.0), 1.0, "one circle")
	check_close(d.loose_g(), 60.0, EPS, EPS, "40 g mixed")
	check_close(d.loose_flours_g[&"white_bread"] / d.loose_water_g, 30.0 / 70.0, EPS, EPS, "in proportion")
	d.stir_by(1.49)
	check_eq(d.loose_g(), 0.0, "a 0.4 g remainder snaps to 0")
	check(d.stirred, "stirred")
	var k: JarDraft = _open(100.0)
	k.pour_flour(40.0)
	k.pour_water(40.0)
	check_close(k.stir_to(0.25), 0.25, EPS, EPS, "stir_to lands mixed_k on 0.25")
	check_close(k.mixed_k(), 0.25, 1e-12, 1e-12, "exactly")
	check_eq(k.stir_to(0.1), 0.0, "only up")
	k.stir_to(1.0)
	check_eq([k.loose_g(), k.mixed_k()], [0.0, 1.0], "stir_to(1) leaves nothing loose")
	check(k.pick_bag(&"spelt") and k.bag == &"spelt", "any bag on the counter (D-116, QA-P6-38)")
	check(not k.pick_bag(&"spelt"), "the same bag changes nothing")
	check(not k.pick_bag(&"barley"), "not a bag")
	check_eq(k.set_band(1.7), 1.0, "the band clamps to 1")


func test_apply_op_needs_the_lid_off_except_the_band() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _open(100.0)
	d.lid_off = false
	for op: StringName in JarDraft.LID_OFF_OPS:
		check_eq(d.apply_op(op, 5.0), 0.0, "%s with the lid on accepts 0" % op)
	check_close(d.total_g(), 100.0, EPS, EPS, "nothing changed")
	check(not d.stirred and not d.poured, "not stirred or poured")
	check_eq(d.apply_op(&"band", 0.4), 0.4, "the band moves with the lid on")
	check_eq(d.apply_op(&"shake", 5.0), 0.0, "an unknown op")
	d.lid_off = true
	check_eq(d.apply_op(&"pour_flour", 12.0), 12.0, "pour_flour into the selected bag")
	check_eq(d.apply_op(&"pour_water", 10.0), 10.0, "pour_water")
	check_eq(d.apply_op(&"stir", 0.1), 0.1, "stir in circles")
	check_close(d.apply_op(&"pour_out", 20.0), 20.0, EPS, EPS, "pour_out")
	check_eq(d.apply_op(&"pour_water", -4.0), 0.0, "a negative amount accepts 0")
	# QA-P6-42: a stir_to (or stir) of 0, less or NaN changes nothing, so a canceled feed never becomes an adjust.
	var h: JarDraft = _open(5.0, 0.1)
	for bad: float in [0.0, -19.2, NAN]:
		for op: StringName in [&"stir_to", &"stir"]:
			check_eq(h.apply_op(op, bad), 0.0, "%s(%s) accepts 0" % [op, bad])
	check_eq([h.stirred, h.hooch_state, h.commit_kind()], [false, JarDraft.HOOCH_ON_TOP, JarDraft.COMMIT_NONE],
		"nothing stirred, the hooch still on top, nothing to commit")
	# QA-P6-43: a NaN band is ignored.
	h.set_band(0.3)
	check_eq(h.apply_op(&"band", NAN), 0.0, "a NaN band accepts 0")
	check_eq(h.band_k, 0.3, "and keeps where it was")
	# QA-P6-44: hooch the jar doesn't show stays in the keep, so a jar over 200 g can still commit a stir.
	var big: JarDraft = _open(230.0)
	big.state_at_open.hooch = 0.05
	big.stir_to(0.93)
	var a: FeedAction = big.to_action()
	check_eq([a.kept_g, a.hooch_choice], [230.0, &"pour_off"], "kept 230 g, pour_off")
	check_eq(FeedLimits.jar_g(big.state_at_open, &"pour_off"), 230.0, "no hooch taken off below HOOCH_VISIBLE")
	check_eq(FeedLimits.check(a, big.state_at_open), &"", "check() passes the stir")


func test_the_landings_are_exact_and_one_way() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _open(147.3, 0.4)
	d.pour_out_to_kept(51.7)
	check_eq(d.kept_g, 51.7, "the keep lands exactly, after the hooch")
	check_eq(d.hooch_state, JarDraft.HOOCH_POURED, "the landing pours the hooch first")
	check_eq(d.pour_out_to_kept(60.0), 0.0, "only down")
	d.pour_flour_to(&"rye", 33.3)
	check_eq(d.flours_g[&"rye"], 33.3, "rye lands exactly")
	check_eq(d.bag, &"rye", "and is the selected bag")
	check_eq(d.pour_flour_to(&"rye", 20.0), 0.0, "only up")
	d.pour_water_to(41.9)
	check_eq(d.water_g, 41.9, "water lands exactly")
	check_eq(d.pour_water_to(10.0), 0.0, "only up")
	check_eq(d.pour_flour_to(&"barley", 5.0), 0.0, "not a bag")
	d.pour_water_to(SimConstants.BRIM_G)
	check_close(d.total_g(), SimConstants.BRIM_G, EPS, EPS, "a landing stops at capacity, the brim")
	check_eq(d.last_limit, JarDraft.LIMIT_FULL, "full")
	var low: JarDraft = _open(20.0)
	low.pour_flour(10.0)
	low.pour_out_to_kept(1.0)
	check_close(low.total_g(), SimConstants.SCRAPE_G, EPS, EPS, "a landing under the scrape stops at 5 g")
	check_eq(low.last_limit, JarDraft.LIMIT_SCRAPE, "scrape")


func test_a_seeded_run_of_10000_ops_keeps_every_limit() -> void:
	if not require(&"p6d_contracts"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var bad: PackedStringArray = []
	var ops: Array[StringName] = [&"pour_out", &"pour_flour", &"pour_water", &"stir", &"stir_to", &"band", &"bag",
		&"lid"]
	var d: JarDraft = null
	for i: int in 10000:
		if i % 200 == 0:
			d = _open(rng.randf_range(1.0, 230.0), rng.randf_range(0.0, 1.0))
		var op: StringName = ops[rng.randi_range(0, ops.size() - 1)]
		match op:
			&"bag":
				d.pick_bag(SimConstants.FLOUR_IDS[rng.randi_range(0, 3)])
			&"lid":
				d.lid_off = not d.lid_off
			_:
				d.apply_op(op, rng.randf_range(-5.0, 90.0) if op != &"stir_to" and op != &"band" else rng.randf())
		var why: PackedStringArray = []
		var cap: float = maxf(SimConstants.JAR_CAPACITY_G, d.jar_g)
		if d.total_g() > cap + 1e-6:
			why.append("total %.6f over %.1f" % [d.total_g(), cap])
		if d.kept_g < -EPS or d.water_g < -EPS or d.loose_water_g > d.water_g + 1e-6:
			why.append("kept %.6f water %.6f loose %.6f" % [d.kept_g, d.water_g, d.loose_water_g])
		for id: StringName in d.flours_g:
			if d.loose_flours_g.get(id, 0.0) > d.flours_g[id] + 1e-6 or d.flours_g[id] < 0.0:
				why.append("%s %.6f loose %.6f" % [id, d.flours_g[id], d.loose_flours_g.get(id, 0.0)])
		if d.mixed_k() < 0.0 or d.mixed_k() > 1.0 or is_nan(d.hydration_pct()):
			why.append("mixed %.4f hyd %s" % [d.mixed_k(), d.hydration_pct()])
		var a: FeedAction = d.to_action()
		if a != null and FeedLimits.check(a, d.state_at_open) != &"":
			why.append("check() %s on %s" % [FeedLimits.check(a, d.state_at_open), str(a.to_dict())])
		if not why.is_empty():
			bad.append("#%d after %s: %s" % [i, op, "; ".join(why)])
	check(bad.is_empty(), "%d of 10000 break a limit:\n    %s" % [bad.size(), "\n    ".join(bad.slice(0, 8))])


# ------------------------------------------------------------------ the hint and "Do it for me"
func test_the_hint_walks_the_usual_order_and_never_corrects() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _open(150.0)
	d.lid_off = false
	check_eq(d.next_hint(), &"open_lid", "lid on")
	d.lid_off = true
	check_eq(d.next_hint(), &"pour_out", "150 g over a 50 g keep")
	d.pour_out(98.5)
	check_eq(d.next_hint(), &"pour_flour", "51.5 g is within 2 g of the keep")
	d.pour_flour(49.0)
	check_eq(d.next_hint(), &"pour_water", "49 g of flour is within 2 g")
	d.pour_water(30.0)
	check_eq(d.next_hint(), &"pour_water", "water short")
	d.pour_water(30.0)
	check_eq(d.next_hint(), &"stir", "past the water: stir, never a correction")
	d.stir_to(1.0)
	check_eq(d.next_hint(), &"close_lid", "then the lid")
	var own: JarDraft = _open(150.0)
	own.pour_water(10.0)
	check_eq(own.next_hint(), &"pour_flour", "something added: no pour-out hint")
	var h: JarDraft = _open(100.0, 0.5)
	check_eq(h.next_hint(), &"pour_out", "hooch on a pour_off plan")
	check_eq(_open(100.0, 0.5, &"stir_in").next_hint(), &"stir", "hooch on a stir_in plan")
	var blend: JarDraft = _open(100.0)
	blend.plan.flour_g = {&"white_bread": 30.0, &"rye": 20.0} as Dictionary[StringName, float]
	blend.pour_flour(30.0)
	check_eq([blend.next_hint(), blend.hint_bag()], [&"pour_flour", &"rye"], "a blend names the first bag short")
	check_eq(JarDraft.new().next_hint(), &"", "no plan, no hint")


func test_do_it_for_me_lands_exactly_on_the_plan() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _open(150.0, 0.5)
	d.lid_off = false
	check_eq(_ops(d), [&"open_lid", &"pour_out", &"pour_flour", &"pour_water", &"stir_to", &"band", &"close_lid"],
		"from a fresh draft with hooch, pour_off")
	for st: Dictionary in d.assist_ops():
		_run(d, st)
	var a: FeedAction = d.to_action()
	check_eq([a.kept_g, a.flour_g, a.water_g, a.hooch_choice], [50.0, {&"white_bread": 50.0}, 50.0, &"pour_off"],
		"exactly the plan (HF-14)")
	check_eq(d.loose_g(), 0.0, "nothing loose")
	check_close(d.band_k, JarFill.classic_height_m(150.0 / SimConstants.PASTE_G_PER_ML) / VisualMapper.LEVEL_M_MAX,
		EPS, EPS, "the band at the fed surface (JarFill, Phase 8 wave 1)")
	var si: JarDraft = _open(150.0, 0.5, &"stir_in")
	check_eq(_ops(si), [&"stir_to", &"pour_out", &"pour_flour", &"pour_water", &"stir_to", &"band", &"close_lid"],
		"a stir_in plan stirs first")
	for st: Dictionary in si.assist_ops():
		_run(si, st)
	check_eq(si.to_action().hooch_choice, &"stir_in", "and keeps the hooch")
	check_eq(si.kept_g, 50.0, "then pours to the keep")


func test_do_it_for_me_mid_feed_moves_only_the_way_physics_allows() -> void:
	if not require(&"p6d_contracts"):
		return
	var d: JarDraft = _open(120.0)
	d.pour_out(90.0)
	d.pour_flour(70.0)
	d.pour_water(10.0)
	d.set_band(0.3)
	var before: Dictionary = {"kept": d.kept_g, "flour": d.flours_g[&"white_bread"], "water": d.water_g}
	check_eq(_ops(d), [&"pour_water", &"stir_to", &"close_lid"], "past the keep and the flour: only the water")
	for st: Dictionary in d.assist_ops():
		_run(d, st)
	check_eq([d.kept_g, d.flours_g[&"white_bread"]], [before["kept"], before["flour"]], "keep and flour stay")
	check_eq(d.water_g, 50.0, "water up to the plan")
	check_eq(d.band_k, 0.3, "a band the player placed stays")
	# Water up to 5 g under the brim (BRIM_G since Phase 8 wave 1; 200 g in 6D), so the flour has 5 g left.
	var water_to: float = SimConstants.BRIM_G - 105.0
	var full: JarDraft = _open(100.0)
	full.pour_water(water_to)
	for st: Dictionary in full.assist_ops():
		_run(full, st)
	check(full.total_g() <= SimConstants.BRIM_G + EPS, "never past capacity")
	check_eq(full.water_g, water_to, "the water never goes down")
	check_eq(full.kept_g, 100.0, "something was added: no pour-out, which would take the water too")
	check_close(full.flours_g[&"white_bread"], 5.0, EPS, EPS, "the flour fills the 5 g left")
	var hooch: JarDraft = _open(100.0, 0.5)
	hooch.pour_flour(10.0)
	check_eq(_ops(hooch), [&"pour_out", &"pour_flour", &"pour_water", &"stir_to", &"band", &"close_lid"],
		"hooch still tips off after an addition")
	for st: Dictionary in hooch.assist_ops():
		_run(hooch, st)
	check_eq([hooch.kept_g, hooch.flours_g[&"white_bread"]], [85.0, 50.0], "only the hooch left the keep")
