extends SliceUiCase
## Phase 3 items 1 to 3 through the real UI and a real Session: the feed sheet (AC-05.2, 05.3, 05.5,
## 05.7, 05.9), the place sheet (AC-06.1, 06.6, 06.7), the smell moment and card (AC-07.2, 07.6) and the
## inspect chips (AC-08.4), plus the moldy locks (AC-08.5) and the jar region while a sheet is open.

const DIGITS: String = "[0-9]"


func test_feed_like_last_time_is_two_taps() -> void:
	await boot("at_peak")
	var before: Dictionary = session.last_feed_action().to_dict()
	var feeds: int = session.get_history().real_feeds
	await tap_action(&"feed")
	var sheet: FeedSheet = ui.feed_sheet
	check(sheet.is_open(), "tap 1 opens the feed sheet")
	var last_amount: StringName = session.amount_for(session.last_feed_action())
	check(last_amount != &"", "last time's feed (1:1:1) is one of the amounts")
	check_eq(sheet.amount, last_amount, "last time's amount is preselected")
	check(sheet.amount_tiles[last_amount].button_pressed, "its tile shows selected")
	check(sheet.flour_chips[&"white_bread"].button_pressed, "last time's flour is preselected")
	check(sheet.same_as_last, "'Same as last time' shows")
	check(sheet.preview != null and sheet.preview.discard_g >= 0, "the discard comes from the preview")
	check_eq(sheet.done_button.text, tr(&"FEED_BTN_DO_IT"), "the footer's quick finish is \"Do it for me\" (ux §24.1)")
	sheet.done_button.pressed.emit()
	await wait(0.6)
	check_eq(session.get_history().real_feeds, feeds + 1, "tap 2 (\"Do it for me\") feeds once")
	var after: Dictionary = session.last_feed_action().to_dict()
	after.erase("at_unix")
	before.erase("at_unix")
	check_eq(after, before, "the stored feed equals last time's, field by field (AC-05.3)")
	check_eq(session.get_snapshot().state, &"freshly_fed", "the starter is freshly fed")


func test_mix_spam_feeds_once() -> void:
	await boot("at_peak")
	var feeds: int = session.get_history().real_feeds
	await tap_action(&"feed")
	for i: int in 20:
		ui.feed_sheet.done_button.pressed.emit()
	await wait(0.6)
	check_eq(session.get_history().real_feeds, feeds + 1, "20 taps on Mix give exactly 1 feed (AC-05.9)")


func test_amount_and_flour_change_the_preview() -> void:
	await boot("at_peak")
	await tap_action(&"feed")
	var sheet: FeedSheet = ui.feed_sheet
	var ids: Array[StringName] = session.get_feed_amounts().ids()
	check_eq(sheet.amount_tiles.keys(), ids, "one tile per amount, in the designer's order (D-087)")
	var most: StringName = ids.back()
	sheet.amount_tiles[most].button_pressed = true
	await tree.process_frame
	check_eq(sheet.amount, most, "picking an amount selects it")
	check(not sheet.same_as_last, "'Same as last time' hides once anything changes")
	check_eq(sheet.preview.amount_id, most, "the preview is for that amount")
	var grams: FeedAmount = session.get_feed_amounts().find(most)
	check_eq(sheet.preview.kept_g, roundi(grams.kept_g), "the amount's starter kept, in grams")
	check_eq(sheet.preview.flour_g, roundi(grams.flour_g), "its flour")
	check_eq(sheet.preview.water_g, roundi(grams.water_g), "its water")
	sheet.flour_chips[&"whole_wheat"].button_pressed = true
	await tree.process_frame
	check_eq(sheet.preview.action.main_flour(), &"whole_wheat", "the flour chip changes the planned feed")
	check_eq(sheet.preview.amount_id, most, "and keeps the amount")
	check(sheet.amount_tiles[most].text_fits(), "the tile's title and sub-line fit")
	var forecast: Label = sheet.forecast_label
	check(not RegEx.create_from_string(DIGITS).search(forecast.text), "the forecast line has no digits: " + forecast.text)


func test_hooch_step_and_choice() -> void:
	await boot("dormant_starved")
	await tap_action(&"feed")
	var sheet: FeedSheet = ui.feed_sheet
	check(sheet.preview.hooch_step, "hooch is visible in this fixture")
	check(sheet.hooch_chips[&"pour_off"].button_pressed, "Pour off is preselected (AC-05.5)")
	sheet.hooch_chips[&"stir_in"].button_pressed = true
	await tree.process_frame
	sheet.done_button.pressed.emit()
	await wait(0.6)
	check_eq(session.last_feed_action().hooch_choice, &"stir_in", "Stir in reached the applied feed")


func test_feed_sequence_beats_skip_and_result() -> void:
	UiMotion.reduce = false
	await boot("at_peak")
	await tap_action(&"feed")
	ui.feed_sheet.done_button.pressed.emit()
	await tree.process_frame
	check(ui.feed_running, "the sequence runs after Mix")
	check(not ui.skip_pill.visible, "the first feed has no Skip")
	await ui.feed_sequence_finished
	check_eq(heard(&"feed_moment"), [&"discard", &"scoop", &"pour", &"stir", &"settle"],
		"Bus.feed_moment at each beat, then the settle (D-083)")
	check(ui.card.is_shown() and ui.card.kind == &"feed_result", "the result card follows")
	check(not RegEx.create_from_string(DIGITS).search(ui.card.body_label.text), "the forecast card has no digits")
	# Second feed: Skip shows and jumps to the end.
	ui.card.dismiss()
	bus_heard.clear()
	await tap_action(&"feed")
	ui.feed_sheet.done_button.pressed.emit()
	await tree.process_frame
	check(ui.skip_pill.visible, "from the second feed on, Skip shows")
	ui.skip_pill.pressed.emit()
	await ui.feed_sequence_finished
	var beats: Array = heard(&"feed_moment")
	check(beats.size() < 5, "Skip ends the beats early: %s" % [beats])
	check(beats.count(&"settle") == 1 and beats[-1] == &"settle", "and ends them with one settle (D-083): %s" % [beats])
	check(not ui.skip_pill.visible, "Skip hides at the end")


# ------------------------------------------------------------------ D-083

## Every beat in order, with hooch first when the hooch step plays.
const D083_BEATS: Array = [&"hooch", &"discard", &"scoop", &"pour", &"stir", &"settle"]


## D-083: a feed through the real sheet with the hooch step sends hooch, the four beats, then exactly one
## settle and one firm settle haptic (the discard pulse, D-059), and no feed_skipped.
func test_d_083_a_normal_feed_sends_hooch_every_beat_and_one_settle() -> void:
	UiMotion.reduce = false
	await boot("dormant_starved")
	await tap_action(&"feed")
	check(ui.feed_sheet.preview.hooch_step, "this fixture shows the hooch step")
	ui.feed_sheet.done_button.pressed.emit()
	await ui.feed_sequence_finished
	check_eq(heard(&"feed_moment"), D083_BEATS, "hooch, discard, scoop, pour, stir, settle")
	check_eq(heard(&"feedback").count(&"settle"), 1, "one firm settle haptic")
	check_eq(heard(&"feed_skipped").size(), 0, "no feed_skipped without a Skip")
	check_eq(Haptics.PATTERNS.get(&"settle", Vector2.ZERO), Haptics.PATTERNS[&"discard"], "the settle pulse is the firm one")
	check(not JarAudio.FEEDBACK.has(&"settle"), "feedback(&\"settle\") adds no second sound")


## D-083: a Skip at each beat (hooch included) gives the beats so far, then feed_skipped and exactly one
## settle at once. A Skip after the settle sends nothing more. Every path has one settle haptic.
func test_d_083_skip_at_each_beat_ends_with_exactly_one_settle() -> void:
	UiMotion.reduce = false
	await boot("at_peak")
	var bus: Node = tree.root.get_node(^"Bus")
	var preview := FeedPreview.new()
	preview.hooch_step = true
	for i: int in D083_BEATS.size():
		var at: StringName = D083_BEATS[i]
		bus_heard.clear()
		var skip_on := func(step: StringName) -> void:
			if step == at:
				ui.skip_pill.pressed.emit()
		bus.connect(&"feed_moment", skip_on)
		await ui.play_feed_sequence(preview)
		bus.disconnect(&"feed_moment", skip_on)
		var want: Array = D083_BEATS.slice(0, i + 1)
		if at != &"settle":
			want.append(&"settle")
		check_eq(heard(&"feed_moment"), want, "Skip at %s" % at)
		check_eq(heard(&"feedback").count(&"settle"), 1, "Skip at %s: one settle haptic" % at)
		check_eq(heard(&"feed_skipped").size(), 0 if at == &"settle" else 1, "Skip at %s: feed_skipped" % at)
		if at != &"settle":
			check_eq(_row_before_settle(), &"feed_skipped", "Skip at %s: feed_skipped comes right before the settle" % at)
		check(not ui.feed_running, "Skip at %s: the sequence ended" % at)
		ui.card.dismiss()


## D-083: under reduce motion the only beat is the settle, sent once the 600 ms crossfade ends, with one
## settle haptic. A Skip during the crossfade sends feed_skipped and the settle at once, still only once.
func test_d_083_reduce_motion_sends_only_the_settle() -> void:
	await boot("at_peak")
	# After boot: binding the Session applies the saved setting (off in this fixture).
	ui.set_reduce_motion(true)
	check(UiMotion.reduce, "reduce motion is on")
	var preview := FeedPreview.new()
	preview.hooch_step = true
	bus_heard.clear()
	ui.play_feed_sequence(preview)
	check_eq(heard(&"feed_moment"), [], "nothing before the crossfade ends")
	await ui.feed_sequence_finished
	check_eq(heard(&"feed_moment"), [&"settle"], "reduce motion: only the settle")
	check_eq(heard(&"feedback").count(&"settle"), 1, "one settle haptic")
	check_eq(heard(&"feed_skipped").size(), 0, "no Skip, no feed_skipped")
	ui.card.dismiss()
	bus_heard.clear()
	ui.play_feed_sequence(preview)
	ui.skip_pill.pressed.emit()
	check_eq(heard(&"feed_moment"), [&"settle"], "Skip under reduce motion: the settle at once")
	await ui.feed_sequence_finished
	check_eq(heard(&"feed_moment"), [&"settle"], "and only once")
	check_eq(heard(&"feed_skipped").size(), 1, "one feed_skipped")
	check_eq(heard(&"feedback").count(&"settle"), 1, "one settle haptic")


## The Bus signal recorded just before feed_moment(&"settle"), or &"" with no settle.
func _row_before_settle() -> StringName:
	for i: int in range(1, bus_heard.size()):
		if bus_heard[i][0] == &"feed_moment" and bus_heard[i][1] == &"settle":
			return bus_heard[i - 1][0]
	return &""


func test_place_sheet_applies_at_once() -> void:
	await boot("at_peak")
	await tap_action(&"environment")
	var sheet: PlaceSheet = ui.place_sheet
	check(sheet.is_open(), "Place opens the place sheet")
	# D-062: a fit sheet, under the jar band's cap (ux §3, §13).
	check_close(sheet.sheet_height(), minf(sheet.fit_height(), sheet.max_height()), 0.0, 0.51, "the place sheet fits its cards")
	check(sheet.open_top() >= 47.0 + 8.0 + 160.0 - 0.51, "at least 160 pt of jar stays visible above it")
	var shown: Array[StringName] = []
	for p: StringName in sheet.cards:
		if sheet.cards[p].visible:
			shown.append(p)
	var unlocked: Array[StringName] = []
	for p: StringName in PlaceSheet.places_by_warmth():
		if session.is_unlocked(p):
			unlocked.append(p)
	check_eq(shown, unlocked, "only the unlocked places, coolest first (ux §13), no cover or container")
	check_eq(PlaceSheet.places_by_warmth().slice(0, 3), [&"fridge", SimConstants.LOCATION_IDS[3], &"counter"],
		"the grid reads like a thermometer")
	check(sheet.cards[&"counter"].button_pressed, "the current place is selected")
	var region: Rect2 = ui.jar_region()
	check_close(region.end.y, sheet.open_top(), 0.0, 0.51, "the jar region ends at the sheet's top while it's open")
	sheet.cards[&"fridge"].button_pressed = true
	await tree.process_frame
	check_eq(session.get_environment().location, &"fridge", "a tap applies at once, with no confirm")
	sheet.close()
	await wait(0.4)
	check_close(ui.jar_region().end.y, ui.hud.bar_top(), 0.0, 0.51, "the region goes back to the bar when it closes")
	var regions: Array = heard(&"jar_region_changed")
	check(regions.size() >= 2, "jar_region_changed fired on open and on close")


func test_smell_moment_and_card() -> void:
	await boot("at_peak")
	await tap_action(&"smell")
	await wait(0.3)
	check_eq(heard(&"smell_moment_started").size(), 1, "the moment starts")
	check_eq(heard(&"smell_moment_finished").size(), 1, "and finishes")
	check(ui.card.is_shown() and ui.card.kind == &"smell", "the smell card shows")
	var readout: SmellReadout = SmellModel.read(session.get_starter(), session.get_environment())
	var text: SmellCardText = SmellCardText.build(readout, false, session.get_history().real_feeds, 1)
	check_eq(ui.card.title_label.text, tr(text.title_key), "the title is the sim's primary descriptor")
	check(not RegEx.create_from_string(DIGITS).search(ui.card.title_label.text + ui.card.body_label.text),
		"no digits on the card (AC-07.6)")
	var first_title: String = ui.card.title_label.text
	var first_body: String = ui.card.body_label.text
	ui.card.dismiss()
	await tap_action(&"smell")
	await wait(0.3)
	check_eq(ui.card.body_label.text, first_body, "smelling again in the same cycle gives the same line (AC-07.2)")
	check_eq(ui.card.title_label.text, first_title, "and the same title")


func test_inspect_chip_moves_the_camera_and_reads_the_sim() -> void:
	await boot("active")
	await tap_action(&"inspect")
	var sheet: InspectSheet = ui.inspect_sheet
	var shown: Array[StringName] = []
	for k: StringName in sheet.chips:
		if sheet.chips[k].visible:
			shown.append(k)
	var expect: Array[StringName] = []
	for k: StringName in InspectSheet.all_kinds():
		if InspectSheet.KINDS.has(k) or session.is_unlocked(k):
			expect.append(k)
	check_eq(shown, expect, "the P0 chips, then the P1 kinds only once unlocked (AC-08.4, ux §10)")
	check_eq(InspectSheet.all_kinds().slice(0, 3), [&"bubbles", &"height", &"surface"], "P0 first")
	sheet.chips[&"bubbles"].pressed.emit()
	await wait(0.3)
	var targets: Array = heard(&"camera_focus_requested")
	check_eq(targets, [sheet.readout.camera_target], "the chip asks the camera for the readout's target")
	var obs: String = session.format_text(sheet.readout.text_key)
	check_eq((sheet.content.get_node(^"Result").get_child(1) as Label).text, obs, "the observation is the readout's text")
	sheet.close()
	await wait(0.3)
	check(heard(&"camera_focus_released").size() >= 1, "closing releases the camera")


func test_moldy_locks_feed_smell_and_place() -> void:
	await boot("moldy")
	for id: StringName in [&"feed", &"smell", &"environment"]:
		check(ui.hud.bar_button(id).locked_reason_key != &"", "%s is locked while moldy" % id)
	for id: StringName in [&"inspect", &"journal"]:
		check_eq(ui.hud.bar_button(id).locked_reason_key, &"", "%s still works" % id)
	await tap_action(&"feed")
	check(not ui.sheets.has_open_sheet(), "a locked Feed opens nothing")
	check_eq(ui.toast.label.text, tr(&"MOLD_FEED_BLOCKED"), "Feed shows its reason")
	await tap_action(&"smell")
	check(ui.card.is_shown() and ui.card.title_label.text == tr(&"SMELL_MOLDY_TITLE"), "Smell shows the 'Best not' card")
	check_eq(heard(&"smell_moment_started").size(), 0, "with no smell moment")
	await tap_action(&"environment")
	check_eq(ui.toast.label.text, tr(&"REASON_MOLDY_LOCKED"), "Place shows its reason")
	await tap_action(&"inspect")
	check(ui.inspect_sheet.is_open(), "Inspect opens")
