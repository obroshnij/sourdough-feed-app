extends SliceCase
## 6D, AC-42.6 and BT-30 (mechanics §16.2, architecture §17.2, spec §22.2): hooch in any order, through the real
## Session on a FakeClock with no UI. The test holds the draft as T3's HandFeedFlow does: Session.begin_feed(), the
## lid off, JarDraft's ops, then one apply(draft.to_action()) at the same second.
## - A first pour-out takes the whole layer before any starter: hooch_state `poured`, and kept_g and the scale drop
##   by FeedLimits.hooch_g(s) within 1e-9. The choice is `pour_off`.
## - A first stir stirs it in: `stir_in`. Hooch never handled: `stir_in`, since it is still in the jar's mass.
## - The choice never changes after the first of the two.
## - QA-P6-33: a 6 g jar at full hooch pours its whole 1.8 g layer and keeps 4.2 g, under the 5 g scrape.
## - Hooch too thin to show (under CatchUp.HOOCH_VISIBLE) stays in the keep: no layer, `pour_off`, and the check
##   passes at any jar weight (QA-P6-44).
## After every commit the sim's mass equals the scale and its culture_hydration equals hydration_pct(), within
## 1e-9, and the journal gains exactly one feed line. Requires T1's p6d_core.

const FLOUR: StringName = &"white_bread"
const TOL: float = 1e-9


func _ready_for_6d() -> bool:
	return ready_for_integration() and require(&"p6d_core")


## BT-30: the first move a pour. 100 g at hooch 0.6 holds an 18 g layer.
func test_bt_30_a_first_pour_takes_the_whole_layer_and_pours_it_off() -> void:
	if not _ready_for_6d():
		return
	var made: Array = _open("pour_first", 100.0, 0.6)
	var h: SliceHarness = made[0]
	var d: JarDraft = made[1]
	if d == null:
		return
	var layer: float = FeedLimits.hooch_g(h.session.get_starter())
	check_close(layer, 18.0, 0.0, TOL, "HOOCH_MASS_FRAC 0.3 x hooch 0.6 x 100 g")
	check_eq(d.hooch_state, JarDraft.HOOCH_ON_TOP, "Visible hooch opens on top")
	check_close(d.hooch_g, layer, 0.0, TOL, "The draft's layer is FeedLimits.hooch_g()")
	check_close(d.pour_out(1.0), layer, 0.0, TOL, "A 1 g pour takes the whole layer, and only the layer")
	check_close(d.total_g(), 100.0 - layer, 0.0, TOL, "The scale drops by the layer")
	check_close(d.kept_g, 100.0 - layer, 0.0, TOL, "kept_g drops by the layer")
	check_eq(d.hooch_state, JarDraft.HOOCH_POURED, "The layer is poured")
	check_close(d.pour_out(32.0), 32.0, 0.0, TOL, "Then starter pours out")
	d.stir_by(1.0)
	check_eq(d.hooch_state, JarDraft.HOOCH_POURED, "A stir after the pour changes nothing (the first of the two wins)")
	_add(d, 50.0, 50.0)
	_commit(h, d, JarDraft.CHOICE_POUR_OFF, 150.0, "pour first")


## BT-30: the first move a stir, then a pour-out keeps the stirred-in hooch in proportion.
func test_bt_30_a_first_stir_stirs_it_in_and_a_later_pour_never_pours_it_off() -> void:
	if not _ready_for_6d():
		return
	var made: Array = _open("stir_first", 100.0, 0.6)
	var h: SliceHarness = made[0]
	var d: JarDraft = made[1]
	if d == null:
		return
	d.stir_by(1.0)
	check_eq(d.hooch_state, JarDraft.HOOCH_STIRRED, "A first stir stirs the layer in")
	check_close(d.total_g(), 100.0, 0.0, TOL, "Stirring weighs nothing")
	check_close(d.pour_out(50.0), 50.0, 0.0, TOL, "A pour after the stir takes exactly what was asked")
	check_eq(d.hooch_state, JarDraft.HOOCH_STIRRED, "Still stirred in (the first of the two wins)")
	_add(d, 50.0, 50.0)
	_commit(h, d, JarDraft.CHOICE_STIR_IN, 150.0, "stir first")


## BT-30: neither before the lid. The layer is still in the jar's mass, so it goes in.
func test_bt_30_hooch_never_handled_is_stirred_in() -> void:
	if not _ready_for_6d():
		return
	var made: Array = _open("neither", 100.0, 0.6)
	var h: SliceHarness = made[0]
	var d: JarDraft = made[1]
	if d == null:
		return
	_add(d, 50.0, 50.0)
	check_eq(d.hooch_state, JarDraft.HOOCH_ON_TOP, "Pouring flour and water leaves the layer on top")
	_commit(h, d, JarDraft.CHOICE_STIR_IN, 200.0, "neither")


## AC-42.6: a pour-out after flour went in still takes the layer first, whole, and nothing else.
func test_bt_30_a_pour_after_flour_takes_the_layer_first() -> void:
	if not _ready_for_6d():
		return
	var made: Array = _open("flour_then_pour", 100.0, 0.6)
	var h: SliceHarness = made[0]
	var d: JarDraft = made[1]
	if d == null:
		return
	check_close(d.pour_flour(30.0), 30.0, 0.0, TOL, "30 g of flour in")
	var layer: float = d.hooch_g
	check_close(d.pour_out(1.0), layer, 0.0, TOL, "The pour takes the whole layer")
	check_close(d.flour_total_g(), 30.0, 0.0, TOL, "The flour stays: the layer leaves before anything else")
	check_close(d.kept_g, 100.0 - layer, 0.0, TOL, "kept_g drops by the layer only")
	check_close(d.pour_water(30.0), 30.0, 0.0, TOL, "30 g of water in")
	_commit(h, d, JarDraft.CHOICE_POUR_OFF, 100.0 - layer + 60.0, "flour, then a pour")


## QA-P6-33, EC-65: a 6 g jar at full hooch. The layer leaves whole (1.8 g), the keep is 4.2 g, under the scrape,
## and nothing more pours out.
func test_qa_p6_33_a_6_g_jar_at_full_hooch_keeps_4_2_g() -> void:
	if not _ready_for_6d():
		return
	var made: Array = _open("six_grams", 6.0, 1.0)
	var h: SliceHarness = made[0]
	var d: JarDraft = made[1]
	if d == null:
		return
	check_close(d.hooch_g, 1.8, 0.0, TOL, "0.3 x 1.0 x 6 g")
	check_close(d.pour_out(0.5), 1.8, 0.0, TOL, "The whole layer leaves, past the 0.5 g asked")
	check_close(d.total_g(), 4.2, 0.0, TOL, "4.2 g stays")
	check_eq(d.pour_out(1.0), 0.0, "Under the scrape nothing more pours out")
	check_eq(d.last_limit, JarDraft.LIMIT_SCRAPE, "The pour names the scrape")
	_add(d, 4.2, 4.2)
	check_eq(FeedLimits.check(d.to_action(), h.session.get_starter()), &"", "check() takes the 4.2 g keep")
	_commit(h, d, JarDraft.CHOICE_POUR_OFF, 12.6, "6 g at full hooch")


## QA-P6-44: hooch under HOOCH_VISIBLE is no layer. It stays in the keep, at 100 g and in a 230 g jar.
func test_qa_p6_44_hooch_too_thin_to_show_stays_in_the_keep() -> void:
	if not _ready_for_6d():
		return
	for jar: float in [100.0, 230.0]:
		var made: Array = _open("thin_%d" % int(jar), jar, 0.05)
		var h: SliceHarness = made[0]
		var d: JarDraft = made[1]
		if d == null:
			return
		var label: String = "%s g at hooch 0.05" % show(jar)
		check(d.hooch_state == JarDraft.HOOCH_NONE and d.hooch_g == 0.0,
			"%s: no layer (%s, %s g)" % [label, d.hooch_state, show(d.hooch_g)])
		if jar <= 200.0:
			check_close(d.pour_out(50.0), 50.0, 0.0, TOL, "%s: a pour takes what was asked" % label)
			_add(d, 50.0, 50.0)
			_commit(h, d, JarDraft.CHOICE_POUR_OFF, 150.0, label)
		else:
			d.stir_to(0.93)
			check_eq(d.commit_kind(), JarDraft.COMMIT_ADJUST, "%s: a stir alone is an adjust" % label)
			check_eq(FeedLimits.check(d.to_action(), h.session.get_starter()), &"",
				"%s: an over-capacity jar commits (max(200, jar))" % label)


## A launched phone holding MATURE at `jar_g` grams and `hooch`, and a draft with the lid off.
func _open(label: String, jar_g: float, hooch: float) -> Array:
	var s: StarterState = SliceHarness.mature()
	s.mass_g = jar_g
	s.hooch = hooch
	var h: SliceHarness = phone(label)
	check_eq(h.seed_save(s, null, SliceHarness.seed_for_draw(0.5)), OK, label + ": seed save written")
	h.launch()
	var d: JarDraft = h.session.begin_feed()
	if not check(d != null and not d.is_refused(), "%s: begin_feed() opens (%s)" % [label,
			"null" if d == null else String(d.reason_key)]):
		return [h, null]
	d.lid_off = true
	d.was_opened = true
	check_close(d.jar_g, jar_g, 0.0, TOL, "%s: the draft opens on the jar's weight" % label)
	return [h, d]


func _add(d: JarDraft, flour: float, water: float) -> void:
	d.pick_bag(FLOUR)
	check_eq(d.bag, FLOUR, "%s is in hand" % FLOUR)
	check_close(d.pour_flour(flour), flour, 0.0, TOL, "%s g of flour in" % show(flour))
	check_close(d.pour_water(water), water, 0.0, TOL, "%s g of water in" % show(water))


## Applies the draft once, at the same second, and checks the sim stores what the scale and the plate showed.
func _commit(h: SliceHarness, d: JarDraft, choice: StringName, total: float, label: String) -> void:
	var a: FeedAction = d.to_action()
	if not check(a != null, "%s: a feed to commit" % label):
		return
	check_eq(a.hooch_choice, choice, "%s: the hooch choice" % label)
	check_close(d.total_g(), total, 0.0, TOL, "%s: the scale" % label)
	var hyd: float = d.hydration_pct()
	var feeds_before: int = h.journal_of(&"feed").size()
	var r: ActionResult = h.apply(a)
	if not check(r.ok, "%s: applied (%s)" % [label, r.reason_key]):
		return
	var s: StarterState = h.session.get_starter()
	check_close(s.mass_g, total, 0.0, TOL, "%s: the sim's mass equals the scale" % label)
	check_close(s.culture_hydration, hyd, 0.0, TOL, "%s: the sim's hydration equals the plate's" % label)
	check_eq(s.hooch, 0.0, "%s: a feed leaves no hooch" % label)
	check_eq(h.journal_of(&"feed").size(), feeds_before + 1, "%s: one feed line" % label)
