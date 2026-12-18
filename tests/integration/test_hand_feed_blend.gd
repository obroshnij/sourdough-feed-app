extends SliceCase
## 6D, AC-42.28 and HF-17 (spec v1.3 §22.6, D-116, QA-P6-38), through the real Session on a FakeClock with no UI.
## - begin_feed()'s `bags` holds all four canonical flours in canonical order from the first feed, with nothing
##   unlocked (D-116). pick_bag() takes only those ids; an unknown or empty id changes nothing, and it
##   returns whether the bag changed (architecture §17.2).
## - The action carries one key per bag poured, in exact grams. The sim's flour_mix shares by grams with the kept
##   flour counted (V32): kept_flour = kept x 100 / (100 + hydration).
## - The journal's feed line keeps each bag's grams. `last_feed` round-trips the map through a save and load, and
##   "Do it for me" (repeat_feed_action()) pours each bag again, field by field (BT-24).
## The journal's shares and their largest-remainder rounding are the view's (OD-63), checked with the plate in
## int/hand_feed_plate. Requires T1's p6d_core.

const TOL: float = 1e-9


func _ready_for_6d() -> bool:
	return ready_for_integration() and require(&"p6d_core")


## D-116, QA-P6-38: four bags on the very first feed.
func test_hf_17_all_four_bags_are_on_the_counter_from_the_first_feed() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = mature_phone("bags")
	check(h.session.get_history().unlocks.is_empty() or not h.session.get_history().unlocks.has(&"rye"),
		"The fixture has rye still locked")
	var d: JarDraft = _open(h, "bags")
	if d == null:
		return
	check_eq(d.bags, SimConstants.FLOUR_IDS, "All four flours, in canonical order")
	var bag: StringName = d.bag
	for id: StringName in [&"corn", &"", &"White_Bread"]:
		check(not d.pick_bag(id), "pick_bag(%s) refuses an id that isn't on the counter" % id)
		check_eq(d.bag, bag, "pick_bag(%s) leaves the bag" % id)
	for id: StringName in SimConstants.FLOUR_IDS:
		var before: StringName = d.bag
		check_eq(d.pick_bag(id), id != before, "pick_bag(%s) from %s says whether the bag changed" % [id, before])
		check_eq(d.bag, id, "pick_bag(%s) takes it" % id)


## HF-17, V32: three bags in one feed (T31's first feed), then a save and load, then "Do it for me".
func test_hf_17_three_bags_share_by_grams_and_repeat_after_a_reload() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = mature_phone("three_bags", SliceHarness.seed_for_draw(0.5))
	var pours: Dictionary[StringName, float] = {&"rye": 25.0, &"whole_wheat": 15.0, &"white_bread": 10.0}
	var a: FeedAction = _feed(h, 50.0, pours, 50.0, "three bags")
	if a == null:
		return
	var feed: Array[JournalEntry] = h.journal_of(&"feed")
	if check(not feed.is_empty(), "three bags: a feed line"):
		var facts: Dictionary = feed[feed.size() - 1].data.get("flour_g", {})
		for id: StringName in pours:
			check(is_close(float(facts.get(String(id), -1.0)), pours[id], 0.0, TOL),
				"three bags: the journal keeps %s g of %s, got %s" % [show(pours[id]), id, str(facts)])
	h.reopen_at(h.clock.now_unix())
	var last: FeedAction = FeedAction.from_dict(h.session.get_history().last_feed)
	check(last.flour_g == a.flour_g, "After a reload, last_feed holds every bag's grams: %s" % str(last.flour_g))
	var plan: FeedAction = h.session.repeat_feed_action()
	check(plan.kept_g == a.kept_g and plan.flour_g == a.flour_g and plan.water_g == a.water_g
		and plan.hooch_choice == a.hooch_choice,
		"Do it for me pours each bag again (BT-24): kept %s, flours %s, water %s, %s" % [show(plan.kept_g),
		str(plan.flour_g), show(plan.water_g), plan.hooch_choice])


## HF-17: all four bags in one feed.
func test_hf_17_four_bags_in_one_feed() -> void:
	if not _ready_for_6d():
		return
	var h: SliceHarness = mature_phone("four_bags", SliceHarness.seed_for_draw(0.5))
	var pours: Dictionary[StringName, float] = {}
	for id: StringName in SimConstants.FLOUR_IDS:
		pours[id] = 12.5
	_feed(h, 50.0, pours, 50.0, "four bags")


## Opens the counter, pours out to `kept`, pours each bag and the water, commits, and checks the action and the
## sim's flour_mix. Returns the applied action, or null.
func _feed(h: SliceHarness, kept: float, pours: Dictionary[StringName, float], water: float,
		label: String) -> FeedAction:
	var d: JarDraft = _open(h, label)
	if d == null:
		return null
	var before: StarterState = h.session.get_starter().copy()
	check_close(d.pour_out_to_kept(kept), before.mass_g - kept, 0.0, TOL, "%s: poured out to %s g" % [label,
		show(kept)])
	for id: StringName in pours:
		d.pick_bag(id)
		check_eq(d.bag, id, "%s: %s in hand" % [label, id])
		check_close(d.pour_flour(pours[id]), pours[id], 0.0, TOL, "%s: %s g of %s" % [label, show(pours[id]), id])
	check_close(d.pour_water(water), water, 0.0, TOL, "%s: %s g of water" % [label, show(water)])
	var a: FeedAction = d.to_action()
	if not check(a != null, "%s: a feed" % label):
		return null
	check(a.flour_g == pours, "%s: one key per bag, in exact grams: %s" % [label, str(a.flour_g)])
	var r: ActionResult = h.apply(a)
	if not check(r.ok, "%s: applied (%s)" % [label, r.reason_key]):
		return null
	var s: StarterState = h.session.get_starter()
	var kept_flour: float = kept * 100.0 / (100.0 + before.culture_hydration)
	var all_flour: float = kept_flour + a.flour_total_g()
	var want: Dictionary[StringName, float] = {}
	for id: StringName in before.flour_mix:
		want[id] = before.flour_mix[id] * kept_flour
	for id: StringName in pours:
		want[id] = want.get(id, 0.0) + pours[id]
	for id: StringName in want:
		check(is_close(float(s.flour_mix.get(id, -1.0)), want[id] / all_flour, 0.0, TOL),
			"%s: %s's share is its grams over all the flour, kept flour counted (V32): %s, got %s" % [label, id,
			show(want[id] / all_flour), show(s.flour_mix.get(id, -1.0))])
	check_eq(s.flour_mix.size(), want.size(), "%s: no other flour in the mix" % label)
	return a


func _open(h: SliceHarness, label: String) -> JarDraft:
	var d: JarDraft = h.session.begin_feed()
	if not check(d != null and not d.is_refused(), "%s: begin_feed() opens (%s)" % [label,
			"null" if d == null else String(d.reason_key)]):
		return null
	d.lid_off = true
	d.was_opened = true
	return d
