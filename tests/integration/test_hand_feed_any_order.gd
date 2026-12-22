extends CounterCase
## 6D, BT-26 (mechanics §16.2, ux §25.12 "a feed in any order ... applies exactly the grams the scale showed"),
## through T3's flow and T1's Session with the test as the view (CounterCase). One phone and its twin, then 200
## seeded sequences in a row (or --seeds, if more), each on the jar the last one left:
## - moves in any order and repeated: pour out, a bag and its flour, water, a stir by circles, a stir to a share;
##   half the sequences through the view's Bus.feed_op (gestures), half through the flow's apply_op (the buttons'
##   draft path);
## - the flow's draft equals the twin's JarDraft after the same moves, field for field;
## - FeedLimits.check() accepts every commit (never refused);
## - the lid on ends `applied` for a feed or an adjust and `canceled` for nothing done, and the starter equals the
##   twin's after apply(to_action()), with `==` on every field: exactly the scale's grams, no tolerance.
## Each sequence's seed is in its failure message; the run stops at the first divergence, since every later
## sequence starts from a different jar. Gated on p6d_core and T3's counter (the feed sheet gone).

const SEED_BASE: int = 20_261_219
const MIN_SEQUENCES: int = 200
const MOVES: Array[StringName] = [&"pour_out", &"flour", &"pour_water", &"stir", &"stir_to"]


func test_bt_26_any_order_applies_exactly_the_scale() -> void:
	if not ready_6d():
		return
	if not await mount_counter(FIXTURE, true):
		return
	var n: int = maxi(seeds(), MIN_SEQUENCES)
	var kinds: Dictionary[StringName, int] = {}
	for i: int in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_BASE + i
		var gesture: bool = i % 2 == 0
		var label: String = "seed %d (%s)" % [SEED_BASE + i, "gestures" if gesture else "buttons' path"]
		flow.call(&"start")
		if not check(is_open(), "%s: the counter opens (%s)" % [label, String(flow.get(&"last_refusal"))]):
			return
		await lid_off()
		var t: JarDraft = twin_open()
		if t == null:
			return
		var moves: PackedStringArray = PackedStringArray()
		for k: int in rng.randi_range(1, 12):
			var move: StringName = MOVES[rng.randi_range(0, MOVES.size() - 1)]
			match move:
				&"pour_out":
					var g: float = rng.randf_range(0.1, 80.0)
					op(&"pour_out", g, gesture)
					t.apply_op(&"pour_out", g)
					moves.append("out %.3f" % g)
				&"flour":
					var bag: StringName = SimConstants.FLOUR_IDS[rng.randi_range(0, SimConstants.FLOUR_IDS.size() - 1)]
					var g: float = rng.randf_range(0.1, 60.0)
					pick(bag, gesture)
					t.pick_bag(bag)
					op(&"pour_flour", g, gesture)
					t.apply_op(&"pour_flour", g)
					moves.append("%s %.3f" % [bag, g])
				&"pour_water":
					var g: float = rng.randf_range(0.1, 60.0)
					op(&"pour_water", g, gesture)
					t.apply_op(&"pour_water", g)
					moves.append("water %.3f" % g)
				&"stir":
					var c: float = rng.randf_range(0.1, 3.0)
					op(&"stir", c, gesture)
					t.apply_op(&"stir", c)
					moves.append("stir %.3f" % c)
				&"stir_to":
					var k_to: float = rng.randf()
					op(&"stir_to", k_to, gesture)
					t.apply_op(&"stir_to", k_to)
					moves.append("stir_to %.3f" % k_to)
		await tree.process_frame
		var where: String = "%s, moves [%s]" % [label, ", ".join(moves)]
		var d: JarDraft = draft()
		if not check(d != null and _grams(d) == _grams(t), "%s: the flow's draft equals the twin's: %s vs %s" % [
				where, _grams(d), _grams(t)]):
			return
		var kind: StringName = t.commit_kind()
		var seen: int = kinds.get(kind, 0)
		kinds[kind] = seen + 1
		var a: FeedAction = t.to_action()
		if a != null:
			check_eq(FeedLimits.check(a, twin.get_starter()), &"", "%s: never refused" % where)
		var got: Array[Dictionary] = await lid_on()
		var r: ActionResult = twin_commit(t)
		var want: StringName = JarDraft.ENDING_CANCELED if kind == JarDraft.COMMIT_NONE else JarDraft.ENDING_APPLIED
		if not check(got.size() == 1 and got[0]["ending"] == want and (want == JarDraft.ENDING_CANCELED or got[0]["ok"]),
				"%s: the lid ends %s: %s" % [where, want, str(got)]):
			return
		if r != null:
			check(r.ok, "%s: the twin applied (%s)" % [where, r.reason_key])
		if not check(starters_equal(), "%s: the starter equals the twin's: %s" % [where, dict_diff(
				session.get_starter().to_dict(), twin.get_starter().to_dict())]):
			return
		if a != null:
			check(session.get_starter().mass_g == t.total_g(), "%s: the jar weighs the scale (==)" % where)
	var feeds: int = kinds.get(JarDraft.COMMIT_FEED, 0)
	var adjusts: int = kinds.get(JarDraft.COMMIT_ADJUST, 0)
	var nones: int = kinds.get(JarDraft.COMMIT_NONE, 0)
	check_eq(feeds + adjusts + nones, n, "Every sequence ended")
	check(2 * feeds >= n, "Coverage: most sequences are feeds: %s" % str(kinds))
	check(adjusts >= 5, "Coverage: some adjusts: %s" % str(kinds))

static func _grams(d: JarDraft) -> String:
	if d == null:
		return "null"
	return "jar %.9f kept %.9f flours %s water %.9f loose %s %.9f hooch %s stirred %s poured %s bag %s" % [d.jar_g,
		d.kept_g, str(d.flours_g), d.water_g, str(d.loose_flours_g), d.loose_water_g, d.hooch_state, d.stirred,
		d.poured, d.bag]
