extends TestCase
## QA property tests on T1's JarDraft (test-plan HF-01 and HF-02, QA side, §3C.10; architecture §17.2, §17.3;
## D-115, D-116, QA-P6-33). Pure, no Session: the draft is built as Session.begin_feed() builds it.
## Seeded random walks of ops in any order (seeds() walks of 100 ops, 10,000 by default) from jars of 0.5 to
## 230 g, hooch from none to a full layer (visible and not), culture hydration 40 to 250%, and amounts from
## negative, 0, NaN and INF to 10^6 g. After every op:
## - the scale is honest: total_g() equals the jar less every gram poured plus every gram added (1e-6 g);
## - the limits hold: total_g() from min(SCRAPE_G, the jar less any hooch poured) to max(JAR_CAPACITY_G, the jar);
## - every part and loose part is finite and at least 0, loose at most its part, ids canonical, mixed_k() 0..1;
## - hooch moves only from on_top: to poured (the whole layer, by the first accepted pour) or to stirred (a stir);
## - a pour-out keeps every part's share and every loose share (1e-9), the hooch it tipped off aside;
## - a pour cut short names its limit (full or scrape), and one that isn't names none;
## - with the lid on, a lid-off op accepts 0 and changes nothing. Through apply_op() (Bus.feed_op), an amount
##   that isn't above 0 (NaN too) accepts 0 and changes nothing; the band takes 0 and never holds NaN;
## - a stir leaves nothing loose or at least LOOSE_SNAP_G, stir_to(1) leaves nothing loose, and the *_to
##   landings are exact when the target is inside the limits;
## - commit_kind() follows its rule; to_action() carries the exact grams and hooch choice, passes
##   FeedLimits.check() and FeedAction.validate(), and Sim.feed() of it stores hydration_pct() (1e-9) and a mass
##   within KEPT_MIN_G of total_g(); notes() equals FeedLimits.notes() once something was added;
## - the same seed replays the same draft.
## T1's own test_phase6d_draft_ops.gd pins the named examples. This keeps the invariants across sequences.
## Requires T1's p6d_core (JarDraft's ops, FeedLimits.notes(), spec §22 in Sim.feed() and validate()).

const SEED: int = 20261218
const OPS_PER_WALK: int = 100
const GRAM_TOL: float = 1e-6
const TOL: float = 1e-9
const JARS: Array[float] = [0.5, 3.0, 4.9, 5.0, 5.1, 6.0, 12.0, 50.0, 100.0, 150.0, 182.0, 199.5, 200.0, 230.0]
## 0.05 is hooch the player can't see: begin_feed() leaves it in the keep (hooch_state none).
const HOOCH: Array[float] = [0.0, 0.0, 0.05, 0.1, 0.5, 1.0]
const CULTURE: Array[float] = [40.0, 100.0, 250.0]
const MOVES: Array[StringName] = [&"lid", &"pour_out", &"pour_flour", &"pour_water", &"stir", &"stir_to", &"band",
	&"pick_bag", &"out_to_kept", &"flour_to", &"water_to"]
const WEIGHTS: Array[float] = [0.06, 0.16, 0.18, 0.14, 0.12, 0.06, 0.04, 0.08, 0.06, 0.05, 0.05]
## The moves that go through apply_op() (Bus.feed_op), by their op id.
const BUS_OPS: Dictionary[StringName, StringName] = {
	&"pour_out": JarDraft.OP_POUR_OUT, &"pour_flour": JarDraft.OP_POUR_FLOUR,
	&"pour_water": JarDraft.OP_POUR_WATER, &"stir": JarDraft.OP_STIR, &"stir_to": JarDraft.OP_STIR_TO,
	&"band": JarDraft.OP_BAND,
}
const BAG_PICKS: Array[StringName] = [&"white_bread", &"whole_wheat", &"rye", &"spelt", &"corn", &""]

var _mature: StarterState = null


func before_each() -> void:
	if _mature == null and T1Api.landed(&"m2_sim"):
		_mature = SimFixtures.mature()


func test_prop_jar_draft_invariants_hold_over_any_op_order() -> void:
	if not require(&"p6d_core"):
		return
	var result: Dictionary = _run(SEED, seeds(), true)
	var bad: PackedStringArray = result["bad"]
	var counts: Dictionary = result["counts"]
	var total: int = int(result["ops"])
	for move: StringName in MOVES:
		check(int(counts.get(move, 0)) >= floori(total / 50.0), "the walks ran %s %d times" % [move, int(counts.get(move, 0))])
	check(int(result["scrape"]) > 0 and int(result["full"]) > 0 and int(result["hooch_poured"]) > 0
			and int(result["hooch_stirred"]) > 0, "the walks reached the scrape (%d), the capacity (%d), a hooch pour (%d) and a hooch stir (%d)"
			% [int(result["scrape"]), int(result["full"]), int(result["hooch_poured"]), int(result["hooch_stirred"])])
	check(bad.is_empty(), "%d of %d walks broke an invariant (%d ops in all):\n  %s"
			% [bad.size(), seeds(), total, "\n  ".join(bad.slice(0, 6))])


func test_prop_jar_draft_same_seed_replays_the_same_draft() -> void:
	if not require(&"p6d_core"):
		return
	var walks: int = maxi(floori(seeds() / 10.0), 5)
	var a: Dictionary = _run(SEED + 1, walks, false)
	var b: Dictionary = _run(SEED + 1, walks, false)
	var first: Array = a["finals"]
	var second: Array = b["finals"]
	check_eq(first.size(), walks, "walks run")
	for i: int in first.size():
		check(values_equal(first[i], second[i]), "walk %d replays to the same draft: %s" % [i,
				dict_diff(second[i] as Dictionary, first[i] as Dictionary)])


# ---------------------------------------------------------------- the walk
## Runs `walks` walks from `seed_value`. With `checking`, records the first broken invariant of each walk.
func _run(seed_value: int, walks: int, checking: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bad: PackedStringArray = PackedStringArray()
	var counts: Dictionary = {}
	var finals: Array = []
	var ops: int = 0
	var scrape: int = 0
	var full: int = 0
	var hooch_poured: int = 0
	var hooch_stirred: int = 0
	for w: int in walks:
		var s: StarterState = _state(rng)
		var d: JarDraft = _draft(s, rng.randf() < 0.7)
		var ledger: float = d.jar_g
		var trail: PackedStringArray = PackedStringArray()
		var start: String = "jar %s g, hooch %s, culture %s%%, lid %s" % [_n(s.mass_g), _n(s.hooch),
				_n(s.culture_hydration), "off" if d.lid_off else "on"]
		var why: String = _whole(d, s, ledger) if checking else ""
		for i: int in OPS_PER_WALK:
			if why != "":
				break
			var move: StringName = _pick(rng)
			var op: Dictionary = _op(rng, move, d)
			var prev: JarDraft = d.copy()
			var got: float = _apply(d, op)
			trail.append("%s(%s%s)=%s" % [move, "" if String(op["id"]).is_empty() else String(op["id"]) + ", ",
					_n(float(op["amount"])), _n(got)])
			ops += 1
			counts[move] = int(counts.get(move, 0)) + 1
			if [&"pour_out", &"out_to_kept"].has(move) and got == got:
				ledger -= got
			elif [&"pour_flour", &"pour_water", &"flour_to", &"water_to"].has(move) and got == got:
				ledger += got
			if d.last_limit == JarDraft.LIMIT_SCRAPE:
				scrape += 1
			elif d.last_limit == JarDraft.LIMIT_FULL:
				full += 1
			if prev.hooch_state == JarDraft.HOOCH_ON_TOP and d.hooch_state == JarDraft.HOOCH_POURED:
				hooch_poured += 1
			elif prev.hooch_state == JarDraft.HOOCH_ON_TOP and d.hooch_state == JarDraft.HOOCH_STIRRED:
				hooch_stirred += 1
			if checking:
				why = _step(prev, d, op, got)
				if why == "":
					why = _whole(d, s, ledger)
				if why != "":
					bad.append("walk %d (%s), op %d: %s. Last ops: %s"
							% [w, start, i, why, ", ".join(trail.slice(maxi(trail.size() - 5, 0)))])
		finals.append(_fields(d))
	return {"bad": bad, "counts": counts, "ops": ops, "finals": finals, "scrape": scrape, "full": full,
		"hooch_poured": hooch_poured, "hooch_stirred": hooch_stirred}


func _pick(rng: RandomNumberGenerator) -> StringName:
	var r: float = rng.randf()
	for i: int in MOVES.size():
		r -= WEIGHTS[i]
		if r < 0.0:
			return MOVES[i]
	return MOVES[MOVES.size() - 1]


## One move: {move, amount, id}. Bus ops get adversarial amounts; the *_to landings get targets near the jar's.
func _op(rng: RandomNumberGenerator, move: StringName, d: JarDraft) -> Dictionary:
	var id: StringName = BAG_PICKS[rng.randi_range(0, BAG_PICKS.size() - 1)] if move in [&"pick_bag", &"flour_to"] else &""
	var amount: float = 0.0
	var r: float = rng.randf()
	match move:
		&"lid", &"pick_bag":
			amount = 0.0
		&"out_to_kept":
			amount = d.kept_g * rng.randf_range(-0.1, 1.2) if r < 0.8 else rng.randf_range(-5.0, 120.0)
		&"flour_to":
			amount = float(d.flours_g.get(id, 0.0)) + rng.randf_range(-5.0, 80.0)
		&"water_to":
			amount = d.water_g + rng.randf_range(-5.0, 80.0)
		_:
			if r < 0.03:
				amount = -rng.randf_range(0.1, 20.0)
			elif r < 0.05:
				amount = 0.0
			elif r < 0.06:
				amount = NAN
			elif r < 0.07:
				amount = INF
			elif r < 0.09:
				amount = 1e6
			elif move == &"stir":
				amount = rng.randf_range(0.01, 3.0)
			elif move == &"stir_to" or move == &"band":
				amount = rng.randf_range(-0.2, 1.2)
			else:
				var g: float = rng.randf()
				amount = rng.randf_range(0.001, 0.6) if g < 0.2 else (rng.randf_range(0.5, 60.0) if g < 0.85
						else rng.randf_range(60.0, 250.0))
	return {"move": move, "amount": amount, "id": id}


func _apply(d: JarDraft, op: Dictionary) -> float:
	var move: StringName = op["move"]
	var amount: float = op["amount"]
	var id: StringName = op["id"]
	if BUS_OPS.has(move):
		return d.apply_op(BUS_OPS[move], amount)
	match move:
		&"lid":
			d.lid_off = not d.lid_off
			if d.lid_off:
				d.was_opened = true
			return 0.0
		&"pick_bag":
			return 1.0 if d.pick_bag(id) else 0.0
		&"out_to_kept":
			return d.pour_out_to_kept(amount)
		&"flour_to":
			return d.pour_flour_to(id, amount)
		&"water_to":
			return d.pour_water_to(amount)
	return 0.0


# ---------------------------------------------------------------- the checks
## What this op must have done, against the draft before it. "" when it did.
func _step(prev: JarDraft, d: JarDraft, op: Dictionary, got: float) -> String:
	var move: StringName = op["move"]
	var amount: float = op["amount"]
	var id: StringName = op["id"]
	if move == &"lid":
		return "" if _same(prev, d, true) else "the lid toggle changed the jar"
	if not got >= 0.0:
		return "accepted %s, not a number at least 0" % _n(got)
	if BUS_OPS.has(move) and move != &"band":
		if JarDraft.LID_OFF_OPS.has(BUS_OPS[move]) and not prev.lid_off:
			return "" if got == 0.0 and _same(prev, d) else "a lid-off op with the lid on accepted %s or changed the jar" % _n(got)
		if not amount > 0.0:
			return "" if got == 0.0 and _same(prev, d) else \
					"an amount of %s through apply_op() accepted %s or changed the jar: %s" % [_n(amount), _n(got),
					dict_diff(_fields(d), _fields(prev))]
	match move:
		&"pour_out":
			return _check_pour_out(prev, d, amount, got)
		&"pour_flour":
			return _check_add(prev, d, prev.bag, amount, got)
		&"pour_water":
			return _check_add(prev, d, &"", amount, got)
		&"stir":
			return _check_stir(prev, d, amount)
		&"stir_to":
			return _check_stir_to(prev, d, amount, got)
		&"band":
			var want: float = clampf(amount, 0.0, 1.0) if amount == amount else prev.band_k
			if not (d.band_k == d.band_k and (d.band_k == JarDraft.BAND_NOT_MOVED or (d.band_k >= 0.0 and d.band_k <= 1.0))):
				return "set_band(%s) left band_k %s" % [_n(amount), _n(d.band_k)]
			if amount == amount and (d.band_k != want or got != want):
				return "set_band(%s) gave band_k %s, accepted %s" % [_n(amount), _n(d.band_k), _n(got)]
			var a: JarDraft = prev.copy()
			a.band_k = d.band_k
			a.last_limit = d.last_limit
			return "" if _same(a, d) else "the band changed more than the band"
		&"pick_bag":
			var takes: bool = prev.bags.has(id) and id != prev.bag
			if (got == 1.0) != takes or d.bag != (id if takes else prev.bag):
				return "pick_bag(%s) from %s returned %s, bag %s" % [id, prev.bag, got == 1.0, d.bag]
			var b: JarDraft = prev.copy()
			b.bag = d.bag
			return "" if _same(b, d) else "pick_bag changed more than the bag"
		&"out_to_kept":
			return _check_out_to_kept(prev, d, amount, got)
		&"flour_to":
			return _check_to(prev, d, id, false, amount, got)
		&"water_to":
			return _check_to(prev, d, &"", true, amount, got)
	return ""


func _check_pour_out(prev: JarDraft, d: JarDraft, amount: float, got: float) -> String:
	var hooch: float = 0.0
	if prev.hooch_state == JarDraft.HOOCH_ON_TOP:
		hooch = minf(prev.hooch_g, prev.kept_g)
		if d.hooch_state != JarDraft.HOOCH_POURED or got < hooch - TOL:
			return "the first pour (%s) with hooch on top poured %s, hooch %s, state %s" % [_n(amount), _n(got),
					_n(hooch), d.hooch_state]
	if absf((prev.total_g() - d.total_g()) - got) > GRAM_TOL:
		return "pour_out(%s) returned %s but the scale fell %s" % [_n(amount), _n(got), _n(prev.total_g() - d.total_g())]
	if got > 0.0 and not d.poured:
		return "a pour-out of %s didn't set poured" % _n(got)
	if got < amount - TOL and d.last_limit != JarDraft.LIMIT_SCRAPE:
		return "pour_out(%s) took %s without last_limit scrape (%s)" % [_n(amount), _n(got), d.last_limit]
	if got >= amount - TOL and d.last_limit != &"":
		return "pour_out(%s) took all of it but last_limit is %s" % [_n(amount), d.last_limit]
	if hooch == 0.0 and got > amount + TOL:
		return "pour_out(%s) took %s" % [_n(amount), _n(got)]
	if prev.total_g() - hooch <= SimConstants.SCRAPE_G and got > hooch + TOL:
		return "a jar of %s g (hooch %s) poured %s past the scrape" % [_n(prev.total_g()), _n(hooch), _n(got)]
	return _check_shares(prev, d, prev.kept_g - hooch, "pour_out(%s)" % _n(amount))


## pour_flour (id = bag) or pour_water (id = &"").
func _check_add(prev: JarDraft, d: JarDraft, id: StringName, amount: float, got: float) -> String:
	var what: String = "pour_water" if id == &"" else "pour_flour(%s)" % id
	var room: float = prev.room_g()
	if got > amount + TOL or got > room + TOL:
		return "%s(%s) added %s with room %s" % [what, _n(amount), _n(got), _n(room)]
	var before: float = prev.water_g if id == &"" else float(prev.flours_g.get(id, 0.0))
	var after: float = d.water_g if id == &"" else float(d.flours_g.get(id, 0.0))
	var loose_before: float = prev.loose_water_g if id == &"" else float(prev.loose_flours_g.get(id, 0.0))
	var loose_after: float = d.loose_water_g if id == &"" else float(d.loose_flours_g.get(id, 0.0))
	if absf(after - before - got) > GRAM_TOL or absf(loose_after - loose_before - got) > GRAM_TOL:
		return "%s(%s) returned %s but the part rose %s and its loose part %s" % [what, _n(amount), _n(got),
				_n(after - before), _n(loose_after - loose_before)]
	if got < amount - TOL and d.last_limit != JarDraft.LIMIT_FULL:
		return "%s(%s) took %s of room %s without last_limit full (%s)" % [what, _n(amount), _n(got), _n(room), d.last_limit]
	if got >= amount - TOL and d.last_limit != &"":
		return "%s(%s) took all of it but last_limit is %s" % [what, _n(amount), d.last_limit]
	var a: JarDraft = prev.copy()
	if id == &"":
		a.water_g = d.water_g
		a.loose_water_g = d.loose_water_g
	elif got > 0.0:
		a.flours_g[id] = d.flours_g[id]
		a.loose_flours_g[id] = d.loose_flours_g[id]
	a.last_limit = d.last_limit
	return "" if _same(a, d) else "%s changed another part: %s" % [what, dict_diff(_fields(d), _fields(a))]


func _check_stir(prev: JarDraft, d: JarDraft, circles: float) -> String:
	if not d.stirred:
		return "stir_by(%s) didn't set stirred" % _n(circles)
	if prev.hooch_state == JarDraft.HOOCH_ON_TOP and d.hooch_state != JarDraft.HOOCH_STIRRED:
		return "a stir left the hooch %s" % d.hooch_state
	var why: String = _same_grams(prev, d, "stir_by(%s)" % _n(circles))
	if why != "":
		return why
	var loose: float = d.loose_g()
	if loose > prev.loose_g() + TOL:
		return "stir_by(%s) raised loose from %s to %s" % [_n(circles), _n(prev.loose_g()), _n(loose)]
	if loose > 0.0 and loose < JarDraft.LOOSE_SNAP_G - TOL:
		return "stir_by(%s) left %s g loose, under the %s g snap" % [_n(circles), _n(loose), _n(JarDraft.LOOSE_SNAP_G)]
	if is_finite(circles) and prev.loose_g() - loose > circles * JarDraft.STIR_G_PER_CIRCLE + JarDraft.LOOSE_SNAP_G + TOL:
		return "stir_by(%s) mixed %s g" % [_n(circles), _n(prev.loose_g() - loose)]
	if loose > 0.0:
		# In proportion: every loose part shrinks by the same factor.
		var f: float = loose / prev.loose_g()
		if absf(d.loose_water_g - prev.loose_water_g * f) > GRAM_TOL:
			return "stir_by(%s) mixed the water out of proportion" % _n(circles)
		for id: StringName in prev.loose_flours_g:
			if absf(float(d.loose_flours_g.get(id, 0.0)) - prev.loose_flours_g[id] * f) > GRAM_TOL:
				return "stir_by(%s) mixed %s out of proportion" % [_n(circles), id]
	return ""


func _check_stir_to(prev: JarDraft, d: JarDraft, k: float, got: float) -> String:
	if not d.stirred:
		return "stir_to(%s) didn't set stirred" % _n(k)
	var why: String = _same_grams(prev, d, "stir_to(%s)" % _n(k))
	if why != "":
		return why
	if absf(got - maxf(d.mixed_k() - prev.mixed_k(), 0.0)) > TOL:
		return "stir_to(%s) returned %s, mixed_k rose %s" % [_n(k), _n(got), _n(d.mixed_k() - prev.mixed_k())]
	if k >= 1.0 and d.loose_g() != 0.0:
		return "stir_to(%s) left %s g loose" % [_n(k), _n(d.loose_g())]
	if k > prev.mixed_k() and d.mixed_k() < minf(k, 1.0) - TOL:
		return "stir_to(%s) from %s landed on %s" % [_n(k), _n(prev.mixed_k()), _n(d.mixed_k())]
	if k <= prev.mixed_k() and d.loose_g() != prev.loose_g() and not (prev.loose_g() < JarDraft.LOOSE_SNAP_G and d.loose_g() == 0.0):
		return "stir_to(%s) under mixed_k %s moved loose from %s to %s" % [_n(k), _n(prev.mixed_k()),
				_n(prev.loose_g()), _n(d.loose_g())]
	return ""


func _check_out_to_kept(prev: JarDraft, d: JarDraft, g: float, got: float) -> String:
	var hooch: float = minf(prev.hooch_g, prev.kept_g) if prev.hooch_state == JarDraft.HOOCH_ON_TOP else 0.0
	if hooch > 0.0 and d.hooch_state != JarDraft.HOOCH_POURED:
		return "pour_out_to_kept(%s) left the hooch %s" % [_n(g), d.hooch_state]
	if absf((prev.total_g() - d.total_g()) - got) > GRAM_TOL:
		return "pour_out_to_kept(%s) returned %s but the scale fell %s" % [_n(g), _n(got), _n(prev.total_g() - d.total_g())]
	var base_kept: float = prev.kept_g - hooch
	var base_total: float = prev.total_g() - hooch
	var target: float = maxf(g, 0.0)
	if target >= base_kept - JarDraft.SAME_G:
		return "" if absf(d.total_g() - base_total) <= GRAM_TOL else \
				"pour_out_to_kept(%s) above the keep %s still poured %s" % [_n(g), _n(base_kept), _n(base_total - d.total_g())]
	if base_total * target / base_kept >= SimConstants.SCRAPE_G:
		if d.kept_g != target:
			return "pour_out_to_kept(%s) landed on %s, not exactly" % [_n(g), _n(d.kept_g)]
	elif base_total > SimConstants.SCRAPE_G:
		if absf(d.total_g() - SimConstants.SCRAPE_G) > TOL or d.last_limit != JarDraft.LIMIT_SCRAPE:
			return "pour_out_to_kept(%s) past the scrape left %s g, last_limit %s" % [_n(g), _n(d.total_g()), d.last_limit]
	return _check_shares(prev, d, base_kept, "pour_out_to_kept(%s)" % _n(g))


## pour_flour_to(id, g) or pour_water_to(g).
func _check_to(prev: JarDraft, d: JarDraft, id: StringName, water: bool, g: float, got: float) -> String:
	var what: String = "pour_water_to(%s)" % _n(g) if water else "pour_flour_to(\"%s\", %s)" % [id, _n(g)]
	if not water and not prev.bags.has(id):
		return "" if got == 0.0 and _same(prev, d) else "%s with a bag not on the counter changed the jar" % what
	var have: float = prev.water_g if water else float(prev.flours_g.get(id, 0.0))
	var now: float = d.water_g if water else float(d.flours_g.get(id, 0.0))
	if not g > have:
		return "" if got == 0.0 and _same_grams(prev, d, what) == "" else "%s below %s changed the jar" % [what, _n(have)]
	if absf(now - have - got) > GRAM_TOL:
		return "%s returned %s but the part rose %s" % [what, _n(got), _n(now - have)]
	if g - have <= prev.room_g():
		if now != g or d.last_limit != &"":
			return "%s landed on %s (last_limit %s), not exactly" % [what, _n(now), d.last_limit]
	elif prev.room_g() > 0.0 and (absf(d.total_g() - SimConstants.JAR_CAPACITY_G) > TOL or d.last_limit != JarDraft.LIMIT_FULL):
		return "%s past the room %s left %s g, last_limit %s" % [what, _n(prev.room_g()), _n(d.total_g()), d.last_limit]
	return ""


## After a pour-out: every flour and the water keep their share of the keep, and every loose part its share of
## its part (architecture §17.2: "so the ratio doesn't change"). `base_kept` is the keep before, less any hooch.
func _check_shares(prev: JarDraft, d: JarDraft, base_kept: float, what: String) -> String:
	if d.kept_g <= 0.0 or base_kept <= 0.0:
		return ""
	var pairs: Array[Array] = [[prev.water_g / base_kept, d.water_g / d.kept_g, "water/kept"]]
	if prev.water_g > 0.0:
		pairs.append([prev.loose_water_g / prev.water_g, d.loose_water_g / maxf(d.water_g, 1e-300), "loose water"])
	for id: StringName in prev.flours_g:
		pairs.append([prev.flours_g[id] / base_kept, float(d.flours_g.get(id, 0.0)) / d.kept_g, "%s/kept" % id])
		if prev.flours_g[id] > 0.0:
			pairs.append([float(prev.loose_flours_g.get(id, 0.0)) / prev.flours_g[id],
					float(d.loose_flours_g.get(id, 0.0)) / maxf(float(d.flours_g.get(id, 0.0)), 1e-300), "loose %s" % id])
	for p: Array in pairs:
		if not is_close(float(p[1]), float(p[0]), TOL, 1e-12):
			return "%s moved %s from %s to %s" % [what, p[2], _n(float(p[0])), _n(float(p[1]))]
	return ""


## Invariants of the draft itself, after any op.
func _whole(d: JarDraft, s: StarterState, ledger: float) -> String:
	var total: float = d.total_g()
	if not is_finite(total) or absf(total - ledger) > GRAM_TOL:
		return "the scale shows %s g but the jar less every pour plus every addition is %s g" % [_n(total), _n(ledger)]
	var poured_hooch: float = d.hooch_g if d.hooch_state == JarDraft.HOOCH_POURED else 0.0
	var floor_g: float = minf(SimConstants.SCRAPE_G, d.jar_g - poured_hooch)
	if total < floor_g - TOL or total > maxf(SimConstants.JAR_CAPACITY_G, d.jar_g) + TOL:
		return "total %s g outside %s to %s" % [_n(total), _n(floor_g), _n(maxf(SimConstants.JAR_CAPACITY_G, d.jar_g))]
	if not (d.kept_g >= 0.0 and d.water_g >= 0.0 and d.loose_water_g >= 0.0 and d.loose_water_g <= d.water_g + TOL):
		return "kept %s, water %s, loose water %s" % [_n(d.kept_g), _n(d.water_g), _n(d.loose_water_g)]
	for id: StringName in d.flours_g:
		if not SimConstants.FLOUR_IDS.has(id) or not (d.flours_g[id] >= 0.0 and is_finite(d.flours_g[id])):
			return "flour %s holds %s" % [id, _n(d.flours_g[id])]
	for id: StringName in d.loose_flours_g:
		if not d.flours_g.has(id) or not (d.loose_flours_g[id] >= 0.0 and d.loose_flours_g[id] <= d.flours_g[id] + TOL):
			return "loose %s is %s of %s" % [id, _n(d.loose_flours_g[id]), _n(float(d.flours_g.get(id, -1.0)))]
	var mk: float = d.mixed_k()
	if not (mk >= 0.0 and mk <= 1.0):
		return "mixed_k() %s" % _n(mk)
	if not (d.band_k == JarDraft.BAND_NOT_MOVED or (d.band_k >= 0.0 and d.band_k <= 1.0)):
		return "band_k %s" % _n(d.band_k)
	if not d.bags.has(d.bag):
		return "bag %s isn't on the counter" % d.bag
	if d.body_changed() != (d.poured or d.stirred):
		return "body_changed() %s with poured %s, stirred %s" % [d.body_changed(), d.poured, d.stirred]
	var flour: float = d.flour_total_g()
	var kind: StringName = JarDraft.COMMIT_FEED if flour > 0.0 else (JarDraft.COMMIT_ADJUST
			if d.poured or d.stirred or d.water_g > 0.0 else JarDraft.COMMIT_NONE)
	if d.commit_kind() != kind:
		return "commit_kind() %s, want %s" % [d.commit_kind(), kind]
	var shares: Dictionary[StringName, float] = d.shares()
	if flour > 0.0:
		var sum: float = 0.0
		for id: StringName in shares:
			sum += shares[id]
		if shares.size() != d.flours_g.size() or absf(sum - 1.0) > TOL:
			return "shares() %s for flours %s" % [str(shares), str(d.flours_g)]
	elif not shares.is_empty():
		return "shares() %s with no flour" % str(shares)
	var a: FeedAction = d.to_action()
	if kind == JarDraft.COMMIT_NONE:
		if a != null:
			return "to_action() isn't null for commit_kind none"
		return "" if d.notes().is_empty() else "notes() %s with nothing changed" % str(d.notes())
	if a == null:
		return "to_action() is null for commit_kind %s" % kind
	var choice: StringName = JarDraft.CHOICE_STIR_IN if d.hooch_state in [JarDraft.HOOCH_ON_TOP,
			JarDraft.HOOCH_STIRRED] else JarDraft.CHOICE_POUR_OFF
	if a.kept_g != d.kept_g or a.water_g != d.water_g or not values_equal(a.flour_g, d.flours_g) or a.hooch_choice != choice:
		return "to_action() kept %s flours %s water %s %s, the draft %s %s %s %s" % [_n(a.kept_g), str(a.flour_g),
				_n(a.water_g), a.hooch_choice, _n(d.kept_g), str(d.flours_g), _n(d.water_g), choice]
	var limit: StringName = FeedLimits.check(a, s)
	var valid: StringName = a.validate(s, null, null)
	if limit != &"" or valid != &"":
		return "to_action() (kept %s, flour %s, water %s, %s) is refused: check %s, validate %s" % [_n(a.kept_g),
				_n(flour), _n(a.water_g), a.hooch_choice, limit, valid]
	var fed: StarterState = s.copy()
	Sim.feed(fed, a.kept_g, a.flour_g, a.water_g, 0.5, a.hooch_choice == JarDraft.CHOICE_STIR_IN)
	if not is_close(d.hydration_pct(), fed.culture_hydration, TOL, TOL):
		return "hydration_pct() %s, Sim.feed() stores %s" % [_n(d.hydration_pct()), _n(fed.culture_hydration)]
	if absf(fed.mass_g - total) > SimConstants.KEPT_MIN_G + TOL:
		return "Sim.feed() makes the jar %s g, the scale shows %s g" % [_n(fed.mass_g), _n(total)]
	var notes: Array[StringName] = d.notes()
	var want_notes: Array[StringName] = []
	if flour + d.water_g > 0.0:
		want_notes = FeedLimits.notes(s.copy(), a)
	if notes != want_notes:
		return "notes() %s, FeedLimits.notes() %s" % [str(notes), str(want_notes)]
	return ""


## Kept, flours and water unchanged (a stir moves no grams).
func _same_grams(prev: JarDraft, d: JarDraft, what: String) -> String:
	if d.kept_g != prev.kept_g or d.water_g != prev.water_g or not values_equal(d.flours_g, prev.flours_g):
		return "%s moved grams: %s" % [what, dict_diff(_fields(d), _fields(prev))]
	return ""


## Every field but last_limit, which every op sets (an op that accepts 0 may clear it).
func _same(a: JarDraft, b: JarDraft, ignore_lid: bool = false) -> bool:
	var fa: Dictionary = _fields(a)
	var fb: Dictionary = _fields(b)
	fa.erase("last_limit")
	fb.erase("last_limit")
	if ignore_lid:
		fa.erase("lid_off")
		fb.erase("lid_off")
		fa.erase("was_opened")
		fb.erase("was_opened")
	return values_equal(fa, fb)


## The draft's fields as values. A NaN band shows as the text "nan", so two NaN bands compare equal (the band
## check names a NaN band itself).
func _fields(d: JarDraft) -> Dictionary:
	var out: Dictionary = {
		"kept_g": d.kept_g, "flours_g": d.flours_g.duplicate(), "water_g": d.water_g,
		"loose_flours_g": d.loose_flours_g.duplicate(), "loose_water_g": d.loose_water_g,
		"hooch_state": d.hooch_state, "stirred": d.stirred, "poured": d.poured, "bag": d.bag,
		"band_k": d.band_k, "lid_off": d.lid_off, "was_opened": d.was_opened, "last_limit": d.last_limit,
	}
	if is_nan(d.band_k):
		out["band_k"] = "nan"
	return out


## A float for messages: full precision, and NaN and INF as words (JSON.stringify() warns on them).
static func _n(v: float) -> String:
	if is_nan(v):
		return "nan"
	if is_inf(v):
		return "inf" if v > 0.0 else "-inf"
	return show(v)


# ---------------------------------------------------------------- fixtures
func _state(rng: RandomNumberGenerator) -> StarterState:
	var s: StarterState = _mature.copy()
	s.mass_g = JARS[rng.randi_range(0, JARS.size() - 1)] if rng.randf() < 0.7 else rng.randf_range(0.2, 230.0)
	s.hooch = HOOCH[rng.randi_range(0, HOOCH.size() - 1)]
	s.culture_hydration = CULTURE[rng.randi_range(0, CULTURE.size() - 1)]
	return s


## As Session.begin_feed() builds it (architecture §17.2): the jar, the visible hooch on top, keep all, all four
## bags, the opening state's copy. The plan isn't needed here.
func _draft(s: StarterState, lid_off: bool) -> JarDraft:
	var d := JarDraft.new()
	d.jar_g = s.mass_g
	d.culture_hydration_pct = s.culture_hydration
	if s.hooch >= CatchUp.HOOCH_VISIBLE:
		d.hooch_g = FeedLimits.hooch_g(s)
		d.hooch_state = JarDraft.HOOCH_ON_TOP
	d.kept_g = d.jar_g
	d.bags.assign(SimConstants.FLOUR_IDS)
	d.bag = &"white_bread"
	d.state_at_open = s.copy()
	d.lid_off = lid_off
	d.was_opened = lid_off
	return d
