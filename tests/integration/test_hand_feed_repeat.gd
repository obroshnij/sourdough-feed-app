extends CounterCase
## QA, 6D (test-plan AC-42.22, BT-24, BT-25; architecture §17.4; mechanics §16.3; HF-14, HF-16): "Do it for me"
## through T3's own button (CounterControls.left_pill), on T1's real Session, with the view's lid played on the
## Bus (answer_lids). The flow's clock is the fake one, so every assist step is stepped, never waited on.
##
## The expected actions are worked out here by hand from the rules in AC-42.22 and BT-25 (scale by J / K, whole
## grams half away from zero, flours at least 1 g, the water first off when rounding passes the jar's capacity),
## never by calling FeedRecipe.repeat(): T1's unit test sweeps repeat() itself (HF-16).
## The capacity is read from the code (an empty JarDraft's room_g()): 200 g through Phase 7, the brim's 776.5 g
## from Phase 8 (D-128, spec §23). Cases that depend on it carry hand-worked answers for both. These check what the player gets
## through the button: the action history records, and the starter equal to a twin that applied that action.
##
## The "last time" for the clamp cases is a history block in the seeded fixture (CounterCase.seeded_fixture),
## because a jar lighter than its own last keep, or a last feed over the capacity, can't come from a feed in this
## jar.

const LAST_MAX_MS: int = 30_000
## A hand-made X lands within float noise (150 - 50 is 100.00000000000001 after the draft's scaling); the
## assist's whole grams are within it too.
const GRAM_TOL: float = 1e-6


# ------------------------------------------------------------------ BT-24: what it repeats

func test_bt_24_with_no_last_feed_it_feeds_the_recipes_first_feed_in_2_taps() -> void:
	if not ready_6d() or not await mount_counter(FIXTURE, true):
		return
	# The data file is the built-in recipe (AC-42.22), so a missing file changes nothing the player sees.
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameSession.FEED_RECIPE_PATH))
	check(raw is Dictionary, "data/feed_recipe.json parses")
	if raw is Dictionary:
		var from_file: FeedRecipe = FeedRecipe.from_dict(raw as Dictionary)
		check(from_file != null and from_file.to_dict() == FeedRecipe.builtin().to_dict(),
			"data/feed_recipe.json equals FeedRecipe.builtin()")
	var taps: int = 0
	check(await open_counter(), "tap 1, Feed, opens the counter")
	taps += 1
	tick_ms(160)
	await press_left()
	taps += 1
	check(bool(flow.call(&"is_assisting")), "tap 2, Do it for me, starts the assist")
	check(not ui.counter.left_pill.visible, "the first feed ever shows no Skip while it runs")
	check(await run_until_closed(LAST_MAX_MS), "the assist ends the feed with no other touch")
	check_eq(taps, 2, "Feed like last time takes 2 taps (ux §25.12)")
	if not check_eq(endings.size(), 1, "one ending"):
		return
	check_eq(endings[0]["ending"], JarDraft.ENDING_APPLIED, "it applied")
	var got: FeedAction = last_feed()
	_check_action(got, _feed(50.0, {&"white_bread": 50.0}, 50.0, &"pour_off"), "the first feed is 50 / 50 / 50")
	if got != null:
		twin.apply(got)
		check(starters_equal(), "the starter equals the twin's after the same action")


func test_bt_24_after_a_feed_x_it_repeats_x_field_by_field_and_offers_skip() -> void:
	if not ready_6d() or not await mount_counter(FIXTURE, true):
		return
	# X by hand: 150 g at the peak, poured out to 90, then 40 whole wheat, 20 rye and 45 water, stirred in.
	var x: FeedAction = _feed(90.0, {&"whole_wheat": 40.0, &"rye": 20.0}, 45.0, &"pour_off")
	check(await open_counter(), "Feed opens the counter")
	await lid_off()
	op(JarDraft.OP_POUR_OUT, 60.0)
	pick(&"whole_wheat")
	op(JarDraft.OP_POUR_FLOUR, 40.0)
	pick(&"rye")
	op(JarDraft.OP_POUR_FLOUR, 20.0)
	op(JarDraft.OP_POUR_WATER, 45.0)
	op(JarDraft.OP_STIR_TO, 1.0, false)
	var first: Array[Dictionary] = await lid_on()
	if not check(first.size() == 1 and first[0]["ending"] == JarDraft.ENDING_APPLIED, "X applies"):
		return
	_check_action(last_feed(), x, "X as recorded")
	await _wait_result()
	# The same feed again, through the button.
	check(await open_counter(), "Feed opens the counter again")
	tick_ms(160)
	await press_left()
	check(bool(flow.call(&"is_assisting")), "Do it for me runs")
	check(bool(flow.get(&"skip_allowed")) and ui.counter.left_pill.visible,
		"from the second feed ever the button becomes Skip while it runs")
	check(await run_until_closed(LAST_MAX_MS), "the assist ends the feed")
	check(endings.size() == 2 and endings[1]["ending"] == JarDraft.ENDING_APPLIED, "it applied")
	_check_action(last_feed(), x, "Do it for me repeats X field by field (BT-24)")
	twin.apply(x)
	twin.apply(x)
	check(starters_equal(), "the starter equals a twin fed X twice")


func test_bt_24_the_hooch_choice_repeats() -> void:
	if not ready_6d():
		return
	for choice: StringName in [&"stir_in", &"pour_off"]:
		var x: FeedAction = _feed(50.0, {&"white_bread": 50.0}, 50.0, choice)
		if not await mount_counter(&"dormant_starved", false, DEVICE, _history(x, 1)):
			return
		check(FeedLimits.hooch_g(session.get_starter()) > 0.0, "%s: the jar shows hooch" % choice)
		check(await open_counter(), "%s: Feed opens the counter" % choice)
		tick_ms(160)
		await press_left()
		check(await run_until_closed(LAST_MAX_MS), "%s: the assist ends the feed" % choice)
		var got: FeedAction = last_feed()
		check(got != null and got.hooch_choice == choice, "%s: the applied feed keeps last time's choice (got %s)" %
			[choice, got.hooch_choice if got != null else &"none"])
		_check_action(got, x, "%s: and the grams" % choice)
		await _remount()


## AC-42.22: a broken data file never reaches the player. T1's contract test covers a missing file and the
## committed one; these are the broken shapes. Each reads as null, so get_feed_recipe() falls back to builtin()
## with its one push_error (that path reads the fixed res:// file, so it has no seam here: test-plan §3C.11).
func test_ac_42_22_a_broken_recipe_file_reads_as_null() -> void:
	if not ready_6d():
		return
	var ok: String = FileAccess.get_file_as_string(GameSession.FEED_RECIPE_PATH)
	var cases: Dictionary[String, String] = {
		"not JSON": "{\"version\": 1,",
		"a list": "[1, 2]",
		"version 2": ok.replace("\"version\": 1", "\"version\": 2"),
		"no ratio": "{\"version\": 1, \"first_feed\": {\"kept_g\": 50, \"flour_g\": {\"white_bread\": 50}, " +
			"\"water_g\": 50, \"hooch_choice\": \"pour_off\"}}",
		"ratio 0": ok.replace("3.2", "0"),
		"unknown flour": ok.replace("white_bread", "cake_flour"),
		"over the capacity": ok.replace("\"water_g\": 50", "\"water_g\": %d" % ceili(capacity_g())),
		"bad hooch choice": ok.replace("pour_off", "drink_it"),
	}
	check(ok.contains("\"version\": 1") and ok.contains("3.2") and ok.contains("\"water_g\": 50"),
		"the committed file has the fields these cases change")
	DirAccess.make_dir_recursive_absolute(TMP)
	for label: String in cases:
		var path: String = "%s/recipe_%s.json" % [TMP, label.replace(" ", "_")]
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		f.store_string(cases[label])
		f.close()
		check(cases[label] != ok, "%s: the case changes the file" % label)
		check(GameSession.read_feed_recipe(path) == null, "%s: reads as null" % label)


# ------------------------------------------------------------------ BT-25: the clamps

func test_bt_25_a_jar_lighter_than_the_keep_keeps_all_of_it_and_scales_the_rest() -> void:
	if not ready_6d():
		return
	# Last time kept 200 g; the jar holds 150, so J / K = 0.75.
	var x: FeedAction = _feed(200.0, {&"white_bread": 20.0, &"rye": 9.0, &"spelt": 1.0}, 31.0, &"pour_off")
	if not await mount_counter(FIXTURE, true, DEVICE, _history(x, 1)):
		return
	var jar: float = session.get_starter().mass_g
	check_eq(jar, 150.0, "the jar holds 150 g, under last time's 200 g keep")
	# 20 x 0.75 = 15, 9 x 0.75 = 6.75 -> 7, 1 x 0.75 = 0.75 -> 1, 31 x 0.75 = 23.25 -> 23. Total 196, under the capacity.
	var want: FeedAction = _feed(150.0, {&"white_bread": 15.0, &"rye": 7.0, &"spelt": 1.0}, 23.0, &"pour_off")
	check(await open_counter(), "Feed opens the counter")
	tick_ms(160)
	await press_left()
	check(await run_until_closed(LAST_MAX_MS), "the assist ends the feed")
	var got: FeedAction = last_feed()
	_check_action(got, want, "kept all 150 g, each part scaled by 150 / 200 and rounded half away from zero")
	if got != null:
		check_eq(got.kept_g, jar, "the keep is exactly the jar (QA-P6-34: nothing poured out)")
		_check_ratio(got, x, "the lighter jar")


func test_bt_25_over_the_capacity_scales_everything_to_fit_and_takes_water_first() -> void:
	if not ready_6d():
		return
	# Last time: 100 / 350 / 350, 800 g. The jar holds 150, so the keep fits, but 800 g passes the capacity C:
	# scale everything by C / 800, round half away from zero, and if the sum still passes C the water gives the
	# grams back first (BT-25, rule 5). Worked by hand for both capacities:
	# - C = 200 (through Phase 7): x 0.25 is 25 / 87.5 / 87.5, rounded 25 + 88 + 88 = 201, so 25 / 88 / 87.
	# - C = 776.5 (the brim, D-128): x 0.970625 is 97.06 / 339.72 / 339.72, rounded 97 + 340 + 340 = 777, over
	#   776.5, so 97 / 340 / 339 (776 g: whole grams can't reach the half gram).
	var cap: float = capacity_g()
	var answers: Dictionary = {200.0: [25.0, 88.0, 87.0], 776.5: [97.0, 340.0, 339.0]}
	if not check(answers.has(cap), "a hand-worked answer exists for the capacity %.1f g" % cap):
		return
	var want: Array = answers[cap]
	var x: FeedAction = _feed(100.0, {&"white_bread": 350.0}, 350.0, &"pour_off")
	if not await mount_counter(FIXTURE, true, DEVICE, _history(x, 1)):
		return
	check(await open_counter(), "Feed opens the counter")
	tick_ms(160)
	await press_left()
	check(await run_until_closed(LAST_MAX_MS), "the assist ends the feed")
	var got: FeedAction = last_feed()
	_check_action(got, _feed(float(want[0]), {&"white_bread": float(want[1])}, float(want[2]), &"pour_off"),
		"%d / %d / %d" % [int(want[0]), int(want[1]), int(want[2])])
	if got != null:
		check(got.kept_g + got.flour_total_g() + got.water_g <= cap, "the total is at most the capacity, %.1f g" % cap)
		_check_ratio(got, x, "over capacity")


func test_bt_24_after_a_lost_starter_and_start_again_it_is_still_x_clamped() -> void:
	if not ready_6d():
		return
	# X was the moldy starter's last feed: kept 180, 10 white bread, 10 water. Mold is the way a starter is lost
	# (to_empty_jar() needs it); the history keeps last_feed through Start again, and real_feeds starts over. The
	# restart preset is 150 g with hooch on top (0.355, 16 g), and X pours hooch off, so the jar X starts from is
	# FeedLimits.jar_g() (134 g): lighter than X's keep, so X comes back clamped by J / 180.
	var x: FeedAction = _feed(180.0, {&"white_bread": 10.0}, 10.0, &"pour_off")
	if not await mount_counter(&"moldy", false, DEVICE, _history(x, 3)):
		return
	var gone: ActionResult = session.apply(DiscardStarterAction.to_empty_jar())
	check(gone.ok, "the starter is discarded (%s)" % gone.reason_key)
	var again: ActionResult = session.apply(StartAgainAction.new("Crumb"))
	check(again.ok, "and started again (%s)" % again.reason_key)
	await H.settle(tree, 3)
	var j: float = FeedLimits.jar_g(session.get_starter(), &"pour_off")
	check(j > 0.0 and j < x.kept_g, "the new starter's jar after its hooch (%.2f g) is lighter than X's keep" % j)
	check(await open_counter(), "Feed opens the counter on the new starter")
	tick_ms(160)
	await press_left()
	check(not ui.counter.left_pill.visible, "a new starter's first feed shows no Skip (real_feeds starts over)")
	check(await run_until_closed(LAST_MAX_MS), "the assist ends the feed")
	var k: float = j / x.kept_g
	var want: FeedAction = _feed(j, {&"white_bread": maxf(_round(10.0 * k), 1.0)}, _round(10.0 * k), &"pour_off")
	_check_action(last_feed(), want, "still X, clamped to the new jar")


# ------------------------------------------------------------------ HF-14: mid-feed

func test_hf_14_mid_feed_it_only_lowers_the_keep_and_only_raises_the_rest() -> void:
	if not ready_6d() or not await mount_counter(FIXTURE, true):
		return
	# No last feed, so the plan is 50 / 50 white bread / 50. By hand first: poured out to 60, 30 white bread
	# (under the plan) and 70 water (over it). The assist may only raise the flour to 50; the keep stays 60
	# (something is in, so it pours nothing back) and the water stays 70.
	check(await open_counter(), "Feed opens the counter")
	await lid_off()
	op(JarDraft.OP_POUR_OUT, 90.0)
	op(JarDraft.OP_POUR_FLOUR, 30.0)
	op(JarDraft.OP_POUR_WATER, 70.0)
	tick_ms(200)
	await press_left()
	check(bool(flow.call(&"is_assisting")), "Do it for me runs mid-feed")
	var d: JarDraft = draft()
	var seen: Dictionary = {"kept": d.kept_g, "flour": d.flours_g.duplicate(), "water": d.water_g, "bad": []}
	var watch: Callable = func() -> void:
		var now: JarDraft = draft()
		if now == null:
			return
		var bad: Array = seen["bad"]
		if now.kept_g > float(seen["kept"]) + 1e-9:
			bad.append("kept rose to %.3f" % now.kept_g)
		var was: Dictionary = seen["flour"]
		for id: StringName in was:
			if now.flours_g.get(id, 0.0) < float(was[id]) - 1e-9:
				bad.append("%s fell to %.3f" % [id, now.flours_g.get(id, 0.0)])
		if now.water_g < float(seen["water"]) - 1e-9:
			bad.append("water fell to %.3f" % now.water_g)
		if now.total_g() > capacity_g() + 1e-9:
			bad.append("total %.3f over the capacity" % now.total_g())
		seen["kept"] = now.kept_g
		seen["flour"] = now.flours_g.duplicate()
		seen["water"] = now.water_g
	check(await run_until_closed(LAST_MAX_MS, watch), "the assist ends the feed")
	var bad: Array = seen["bad"]
	check(bad.is_empty(), "never pours starter back, takes flour or water out, or passes the capacity: %s" % str(bad))
	_check_action(last_feed(), _feed(60.0, {&"white_bread": 50.0}, 70.0, &"pour_off"),
		"it lands 60 / 50 / 70: the flour up to the plan, the rest left as the player had it")


func test_hf_14_near_the_top_it_never_passes_the_capacity() -> void:
	if not ready_6d() or not await mount_counter(FIXTURE, true):
		return
	# By hand: 150 kept, 40 white bread and water to 5 g under the capacity C (5 g of water at C = 200, 581.5 g
	# at the brim's 776.5). The plan wants 50 flour and 50 water, but only 5 g of room is left: the flour takes
	# it (canonical order, the room stops the pour) and ends at 45, and the water stays where the player left it.
	var cap: float = capacity_g()
	var water: float = cap - 5.0 - 150.0 - 40.0
	check(await open_counter(), "Feed opens the counter")
	await lid_off()
	op(JarDraft.OP_POUR_FLOUR, 40.0)
	op(JarDraft.OP_POUR_WATER, water)
	tick_ms(200)
	await press_left()
	check(await run_until_closed(LAST_MAX_MS), "the assist ends the feed")
	var got: FeedAction = last_feed()
	if check(got != null, "a feed was recorded"):
		check_close(got.kept_g + got.flour_total_g() + got.water_g, cap, 0.0, 1e-6,
			"it fills to the capacity, %.1f g, no more" % cap)
		check_eq(got.kept_g, 150.0, "the keep stays 150")
		check_close(got.flour_total_g(), 45.0, 0.0, 1e-6, "the flour takes the last 5 g")
		check(got.water_g >= water - 1e-6, "the water never goes down (%.1f g by hand)" % water)


# ------------------------------------------------------------------ the button's rules

func test_ac_42_22_the_button_wakes_150_ms_after_feed() -> void:
	if not ready_6d() or not await mount_counter():
		return
	# The flow scales its timings by UiMotion.time_scale (0.05 in these cases); this one checks the real 150 ms.
	UiMotion.time_scale = 1.0
	check(await open_counter(), "Feed opens the counter")
	await tree.process_frame
	check(ui.counter.left_pill.disabled, "Do it for me is disabled at once")
	await press_left()
	check(not bool(flow.call(&"is_assisting")), "a press before 150 ms does nothing")
	tick_ms(144, 16)
	await tree.process_frame
	check(not bool(flow.call(&"can_do_it")), "at 144 ms it still waits")
	tick_ms(16, 16)
	await tree.process_frame
	check(bool(flow.call(&"can_do_it")) and not ui.counter.left_pill.disabled, "at 160 ms it takes a tap")


func test_ac_42_22_while_it_runs_the_bar_and_lid_take_nothing() -> void:
	if not ready_6d() or not await mount_counter():
		return
	check(await open_counter(), "Feed opens the counter")
	tick_ms(160)
	answer_lids()
	await press_left()
	# Step until the lid is off and a pour is under way.
	var t: int = 0
	while draft() != null and not draft().lid_off and t < 5000:
		tick_ms(16)
		await tree.process_frame
		t += 16
	check(bool(flow.call(&"is_assisting")), "it runs")
	check(ui.counter.right_pill.disabled, "the lid button is disabled")
	flow.call(&"press", &"water")
	var hold: HandHold = flow.get(&"hold") as HandHold
	check(hold != null and not hold.held, "a bar press takes nothing while it runs (the bar is disabled)")
	check(not bool(flow.call(&"release", &"water")), "and its release is no tap")
	check(bool(flow.call(&"is_assisting")), "and it doesn't stop the assist")


func test_ac_42_22_skip_lands_every_remaining_op_at_once() -> void:
	if not ready_6d():
		return
	var x: FeedAction = _feed(80.0, {&"white_bread": 40.0, &"whole_wheat": 10.0}, 45.0, &"pour_off")
	if not await mount_counter(FIXTURE, true, DEVICE, _history(x, 3)):
		return
	check(await open_counter(), "Feed opens the counter")
	tick_ms(160)
	answer_lids()
	await press_left()
	# Let the first step get going: the lid off and part of the pour-out.
	var t: int = 0
	while draft() != null and (not draft().lid_off or draft().kept_g >= 150.0) and t < 5000:
		tick_ms(16)
		await tree.process_frame
		t += 16
	if not check(draft() != null and draft().kept_g < 150.0 and draft().kept_g > 80.0,
			"the pour-out is under way (kept %.1f)" % (draft().kept_g if draft() != null else -1.0)):
		return
	check(ui.counter.left_pill.visible, "Skip shows")
	await press_left()
	check(not bool(flow.call(&"is_assisting")), "Skip ends the assist at once")
	var d: JarDraft = draft()
	if d != null:
		check_eq(d.kept_g, 80.0, "the keep landed")
		check_eq(d.flours_g.get(&"white_bread", 0.0), 40.0, "white bread landed")
		check_eq(d.flours_g.get(&"whole_wheat", 0.0), 10.0, "whole wheat landed")
		check_eq(d.water_g, 45.0, "the water landed")
		check_eq(d.loose_g(), 0.0, "and it is stirred in")
	check(await run_until_closed(5000), "then the lid goes on and it commits")
	_check_action(last_feed(), x, "Skip applies the same feed as the full assist")


func test_ac_42_22_skip_never_shows_on_the_first_feed_ever() -> void:
	if not ready_6d() or not await mount_counter():
		return
	check(await open_counter(), "Feed opens the counter")
	tick_ms(160)
	answer_lids()
	await press_left()
	check(bool(flow.call(&"is_assisting")), "it runs")
	check(not bool(flow.get(&"skip_allowed")) and not ui.counter.left_pill.visible, "no Skip on the first feed")
	var before: float = draft().total_g()
	flow.call(&"skip")
	check(bool(flow.call(&"is_assisting")), "skip() does nothing then")
	check_close(draft().total_g(), before, 0.0, 1e-9, "and lands nothing")


func test_ac_42_22_a_manual_press_stops_it_where_it_is() -> void:
	if not ready_6d() or not await mount_counter():
		return
	check(await open_counter(), "Feed opens the counter")
	tick_ms(160)
	answer_lids()
	await press_left()
	var t: int = 0
	while draft() != null and (not draft().lid_off or draft().kept_g >= 150.0) and t < 5000:
		tick_ms(16)
		await tree.process_frame
		t += 16
	tree.root.get_node(^"Bus").emit_signal(&"feed_manual", true)
	await tree.process_frame
	check(not bool(flow.call(&"is_assisting")), "a manual press stops the assist")
	var d: JarDraft = draft()
	var at: Array[float] = [d.kept_g, d.flour_total_g(), d.water_g]
	tick_ms(3000)
	await tree.process_frame
	d = draft()
	check(d != null and is_open(), "the counter stays open")
	if d != null:
		check_eq([d.kept_g, d.flour_total_g(), d.water_g], at, "nothing more lands after the stop")
	check_eq(endings.size(), 0, "and nothing commits")


# ------------------------------------------------------------------ helpers

## Presses the left pill ("Do it for me", or Skip while it runs) the way a finger's tap reaches it.
func press_left() -> void:
	ui.counter.left_pill.pressed.emit()
	await tree.process_frame


## Steps the flow's clock 16 ms a frame until the counter closes or `max_ms` of fake time passes. `each` runs
## after every step. The view's lid answers a frame later (answer_lids()).
func run_until_closed(max_ms: int, each: Callable = Callable()) -> bool:
	answer_lids()
	var t: int = 0
	while is_open() and t < max_ms:
		tick_ms(16)
		if each.is_valid():
			each.call()
		await tree.process_frame
		t += 16
	return not is_open()


## The feed the history recorded last, or null.
func last_feed() -> FeedAction:
	var h: PlayerHistory = session.get_history()
	return FeedAction.from_dict(h.last_feed) if not h.last_feed.is_empty() else null


func _feed(kept: float, flours: Dictionary, water: float, choice: StringName) -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept
	var f: Dictionary[StringName, float] = {}
	for id: Variant in flours:
		f[StringName(id)] = float(flours[id])
	a.flour_g = f
	a.water_g = water
	a.hooch_choice = choice
	return a


## A whole history block (PlayerHistory.from_dict needs every field, or the fixture boot falls back to a new
## starter) with `real_feeds` feeds and `last` as the last one.
func _history(last: FeedAction, real_feeds: int) -> Dictionary:
	var h := PlayerHistory.new()
	h.real_feeds = real_feeds
	h.last_feed = last.to_dict()
	return {"history": h.to_dict()}


## Half away from zero, as BT-25 and QA-P6-34 say (GDScript's roundf does this too; spelled out here).
## The jar's capacity as the code has it: an empty draft's room. 200 g through Phase 7, BRIM_G from Phase 8.
static func capacity_g() -> float:
	return JarDraft.new().room_g()


static func _round(g: float) -> float:
	return floorf(g + 0.5) if g >= 0.0 else -floorf(-g + 0.5)


func _check_action(got: FeedAction, want: FeedAction, label: String) -> void:
	if not check(got != null, "%s: a feed was recorded" % label):
		return
	check_close(got.kept_g, want.kept_g, 0.0, GRAM_TOL, "%s: kept" % label)
	var gf: Array[String] = []
	for id: StringName in got.flour_g:
		if got.flour_g[id] > 0.0:
			gf.append(String(id))
	var wf: Array[String] = []
	for id: StringName in want.flour_g:
		wf.append(String(id))
	gf.sort()
	wf.sort()
	check_eq(gf, wf, "%s: the flours" % label)
	for id: StringName in want.flour_g:
		check_close(got.flour_g.get(id, 0.0), want.flour_g[id], 0.0, GRAM_TOL, "%s: %s" % [label, id])
	check_close(got.water_g, want.water_g, 0.0, GRAM_TOL, "%s: water" % label)
	check_eq(got.hooch_choice, want.hooch_choice, "%s: hooch choice" % label)


## BT-25's "within rounding": each part within 0.5 g of the exact scaled value, plus at most the 1 g correction.
func _check_ratio(got: FeedAction, x: FeedAction, label: String) -> void:
	var k: float = got.kept_g / x.kept_g
	var total_x: float = x.kept_g + x.flour_total_g() + x.water_g
	if total_x * k > SimConstants.JAR_CAPACITY_G:
		k = SimConstants.JAR_CAPACITY_G / total_x
	for id: StringName in x.flour_g:
		var exact: float = x.flour_g[id] * k
		var allow: float = 0.5 + 1.0 + (1.0 if exact < 1.0 else 0.0)
		check(absf(got.flour_g.get(id, 0.0) - exact) <= allow, "%s: %s %.2f within rounding of %.2f" %
			[label, id, got.flour_g.get(id, 0.0), exact])
	check(absf(got.water_g - x.water_g * k) <= 1.5, "%s: water %.2f within rounding of %.2f" % [label, got.water_g,
		x.water_g * k])


func _wait_result() -> void:
	var end_ms: int = Time.get_ticks_msec() + 8000
	while ui.feed_running and Time.get_ticks_msec() < end_ms:
		await tree.process_frame
	await H.settle(tree, 3)


## A fresh phone for the next round of a loop.
func _remount() -> void:
	if flow != null and flow.is_connected(&"ended", _on_ended):
		flow.disconnect(&"ended", _on_ended)
	endings.clear()
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await H.settle(tree, 3)
