extends SliceUiCase
## Phase 6A, ux §22.1 (D-086, D-091, D-092): the info line under the starter's name. The place and its set
## temperature (with a trend word while the starter catches up), the day in the player's care and the
## weight, all from the snapshot (rule 2). One line at every size, picked by the fit ladder. The name block is
## one button for the readings card. While a feed plays the line keeps its last reading until the settle
## beat. Owner: T3.
## U5 (ux §26.3): at 100% the readings show as B's three chips (the same rungs: the weight chip drops first); at
## 125% and 150% they show as this line. ⚙ (and Share) sit at the end of the name row.

const DEVICE: String = "iphone_17e_390x844"
const TREND_WORDS: Dictionary[StringName, StringName] = {
	&"warming": &"INFO_TREND_WARMING", &"cooling": &"INFO_TREND_COOLING",
}


func _mount(device: String = DEVICE, scale: float = 1.0) -> void:
	ui = H.mount(tree.root, device, scale)
	await H.settle(tree, 3)


func _unmount() -> void:
	ui.get_parent().queue_free()
	ui = null
	await tree.process_frame


func _snap(location: StringName, temp: float, day: int, mass: float, trend: StringName = &"steady",
		state: StringName = &"active") -> StarterSnapshot:
	var s: StarterSnapshot = H.snapshot(state)
	s.location = location
	s.temperature_c = temp
	s.temperature_trend = trend
	s.day_number = day
	s.mass_g = mass
	return s


## The line as narrative's templates build it, as info_text() gives it (no icon): `rung` 0 everything, 1
## without the weight, 2 the temperature and the day, 3 that with the short trend word, 4 that with no word.
func _expected(rung: int, location: StringName, temp: int, day: int, grams: int, trend: StringName = &"steady") -> String:
	var word: String = "" if trend == &"steady" or rung == 4 else "INFO_TREND_%s%s" % [String(trend).to_upper(),
		"_SHORT" if rung == 3 else ""]
	var temp_text: String = Keys.format(&"PLACE_TEMP_C" if trend == &"steady" else &"INFO_TEMP_TREND",
		{"temp": temp, "trend": word})
	var key: StringName = [&"INFO_LINE", &"INFO_LINE_NO_WEIGHT", &"INFO_LINE_SHORT", &"INFO_LINE_SHORT",
		&"INFO_LINE_SHORT"][rung]
	return Keys.format(key, {"place": String(Keys.location(location)), "temp_text": temp_text, "day": day,
		"grams": grams})


func _tap(c: Control, moved: float = 0.0) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = c.size * 0.5
	c.gui_input.emit(down)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = c.size * 0.5 + Vector2(moved, 0.0)
	c.gui_input.emit(up)
	await H.settle(tree)


func test_the_line_reads_the_snapshot_in_whole_numbers() -> void:
	await _mount()
	ui.apply_snapshot(_snap(&"counter", 21.6, 3, 148.4))
	await H.settle(tree)
	var line: Label = ui.hud.info_line
	check(ui.hud.info_chips.is_visible_in_tree(), "100%: the readings are B's chips on the main screen")
	check(not line.is_visible_in_tree(), "and the line's text is hidden")
	check_eq(ui.hud.info_row.name, &"InfoLine", "QA's hook name, on the row")
	check(ui.hud.info_row.is_ancestor_of(ui.hud.info_chips), "the chips sit in that row (QA's InfoLine exemptions)")
	check(ui.hud.name_block.is_ancestor_of(ui.hud.info_row)
		and ui.hud.info_row.get_global_rect().position.y >= ui.hud.name_label.get_global_rect().end.y,
		"right under the name, inside the name block (ux §22.1, §26.3)")
	check_close(ui.hud.info_chips.size.x, ui.hud.info_widths()[ui.hud.info_rung()], 0.0, 1.0,
		"the chips on screen measure what info_widths() says")
	check_eq(ui.hud.info_rung(), 0, "100% on the 17e: everything fits")
	check_eq(ui.hud.info_text(), _expected(0, &"counter", 22, 3, 148), "whole °C, Day N, whole grams")
	check_eq(line.text, ui.hud.info_text(), "the hidden line keeps the whole text (QA's AC-38.3)")
	var args: Dictionary = ui.hud.reading_args()
	var want: Array[Array] = [[&"info_thermo", Keys.format(&"INFO_PLACE", args)],
		[&"info_calendar", Keys.format(&"INFO_AGE", args)], [&"info_weight", Keys.format(&"INFO_WEIGHT", args)]]
	for i: int in 3:
		var chip: InfoChip = ui.hud.info_chips.get_child(i) as InfoChip
		check(chip.is_visible_in_tree(), "chip %d shows" % (i + 1))
		check_eq([chip.icon_id, chip.label.text], want[i], "chip %d: art's icon and the reading" % (i + 1))
		check_close(chip.size.y, InfoChip.HEIGHT, 0.0, 0.5, "chip %d is 30 tall" % (i + 1))
	check_eq(ui.hud.name_block.accessibility_name, Keys.format(&"INFO_LINE_A11Y", {
		"place": String(Keys.location(&"counter")), "temp_text": Keys.format(&"PLACE_TEMP_C", {"temp": 22}),
		"day": 3, "grams": 148}), "the block's accessible text is the long form")
	ui.apply_snapshot(_snap(&"fridge", 4.0, 40, 150.0, &"steady", &"dormant"))
	await wait(0.4)
	check_eq(ui.hud.info_text(), _expected(0, &"fridge", 4, 40, 150), "the fridge reads its own 4 °C (D-086)")


func test_the_trend_word_follows_the_temperature() -> void:
	await _mount()
	ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0, &"warming"))
	await wait(0.4)
	var text: String = ui.hud.info_text()
	check(text.contains(tr(&"INFO_TREND_WARMING")), "warming up while the starter catches up (D-091): " + text)
	check_eq(text, _expected(ui.hud.info_rung(), &"counter", 22, 12, 148, &"warming"), "narrative's template")
	ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0, &"cooling"))
	await wait(0.4)
	check(ui.hud.info_text().contains(tr(&"INFO_TREND_COOLING")), "cooling down: " + ui.hud.info_text())
	ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0))
	await wait(0.4)
	check_eq(ui.hud.info_text(), _expected(0, &"counter", 22, 12, 148), "steady adds nothing")
	check(not ui.hud.info_icon.visible and not ui.hud.info_tail.visible, "and no icon")


func test_the_trend_icon_sits_before_the_word_in_a_box_of_the_text_size_plus_4() -> void:
	for sc: float in TypeScale.SCALES:
		await _mount("iphone_17_pro_max_440x956", sc)
		ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0, &"cooling"))
		await H.settle(tree, 4)
		var tag: String = "@%d%%" % roundi(sc * 100.0)
		if ui.hud.info_chips.is_visible_in_tree():
			# U5: the chips carry the trend on the first chip's icon, the word in its text. While trending, the
			# three chips rarely fit, so this runs only where they show.
			var chip: InfoChip = ui.hud.info_chips.get_child(0) as InfoChip
			check_eq(chip.icon_id, &"info_cooling", tag + ": the first chip takes art's cooling icon")
			check(chip.label.text.contains(tr(&"INFO_TREND_COOLING")), tag + ": and the word: " + chip.label.text)
			await _unmount()
			continue
		var icon: Control = ui.hud.info_icon
		var size_pt: int = ui.hud.info_line.get_theme_font_size(&"font_size")
		check(icon.visible and icon.get(&"_texture") != null, tag + ": art's cooling icon shows (ux §22.1)")
		var space: float = ui.hud.info_line.get_theme_font(&"font").get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, size_pt).x
		check_close(icon.size.x, space + size_pt + 4.0, 0.0, 0.5, tag + ": the template's space, the icon, 4 pt")
		check(ui.hud.info_tail.text.begins_with(tr(&"INFO_TREND_COOLING")) or ui.hud.info_rung() == 3,
			tag + ": the word follows the icon: " + ui.hud.info_tail.text)
		check(ui.hud.info_line.position.x + ui.hud.info_line.size.x <= icon.position.x + 0.5
			and icon.position.x + icon.size.x <= ui.hud.info_tail.position.x + 0.5, tag + ": in that order")
		await _unmount()


func test_the_ladder_keeps_one_line_on_every_phone_and_text_size() -> void:
	# ux §22.1's cases: the example line, the longest steady line, and the worst trending lines.
	var cases: Array[Array] = [
		[&"counter", 22.0, 12, 148.0, &"steady"], [&"proofing_box", 30.0, 9999, 999.0, &"steady"],
		[&"counter", 22.0, 12, 148.0, &"warming"], [&"window_sill", 18.0, 120, 154.0, &"cooling"],
		[&"proofing_box", 40.0, 9999, 999.0, &"cooling"],
		# QA's EC-43 (OD-59): a 5-digit day while trending, a clock set decades ahead.
		[&"proofing_box", 40.0, 27000, 999.0, &"warming"], [&"proofing_box", 40.0, 27000, 999.0, &"cooling"],
	]
	# iOS first (D-054): the fit is asserted on the four iPhones. The Android sizes are printed only (the
	# 360 pt phone's 296 pt block is under ux's 307 pt worst case at 150%), for the Android phase.
	for device: String in H.DEVICES:
		var ios: bool = H.DEVICES[device][3] == "iOS"
		for sc: float in TypeScale.SCALES:
			await _mount(device, sc)
			var tag: String = "%s @%d%%" % [device, roundi(sc * 100.0)]
			var rungs: Array[int] = []
			for c: Array in cases:
				ui.apply_snapshot(_snap(c[0], c[1], c[2], c[3], c[4]))
				await H.settle(tree)
				var line: Label = ui.hud.info_line
				var widths: PackedFloat32Array = ui.hud.info_widths()
				var w: float = widths[ui.hud.info_rung()]
				var block: float = ui.hud.name_block.size.x
				for j: int in ui.hud.info_rung():
					check(widths[j] > block, "%s %s: rung %d before it doesn't fit" % [tag, c[0], j + 1])
				if ios:
					check(w <= block + 0.5, "%s %s: the line fits (%.0f of %.0f pt)" % [tag, c[0], w, block])
				elif w > block + 0.5:
					print("    6A %s %s: over by %.0f pt (Android, not asserted)" % [tag, c[0], w - block])
				check_eq(line.get_line_count(), 1, "%s %s: one line" % [tag, c[0]])
				check_eq(ui.hud.info_text(), _expected(ui.hud.info_rung(), c[0], roundi(c[1]), c[2], roundi(c[3]),
					c[4]), "%s %s: the rung's template" % [tag, c[0]])
				check(ui.hud.info_text().contains(Keys.format(&"INFO_AGE", {"day": c[2]})),
					"%s %s: the day never drops" % [tag, c[0]])
				rungs.append(ui.hud.info_rung() + 1)
			if is_equal_approx(sc, 1.0):
				check_eq(rungs[0], 1, "%s: the example is whole at 100%% (ux §22.1)" % tag)
			var plate: Rect2 = ui.hud.top_plate.get_global_rect()
			print("    6A %s: rungs %s, block %.0f pt, plate %.0f pt, jar region %.0f pt (%.1f%%)" % [tag, rungs,
				ui.hud.name_block.size.x, plate.size.y, ui.jar_region().size.y,
				100.0 * ui.jar_region().size.y / H.device_size(device).y])
			await _unmount()


func test_rung_5_keeps_the_icon_and_drops_the_word_for_a_five_digit_day_while_trending() -> void:
	# QA-P6-15: on the SE at 150%, rung 4 is 325 pt warming and 312 pt cooling against 311 (ux §22.1 rung 5).
	await _mount("iphone_se_375x667", 1.5)
	for trend: StringName in [&"warming", &"cooling"]:
		ui.apply_snapshot(_snap(&"proofing_box", 40.0, 27000, 999.0, trend))
		await H.settle(tree)
		var widths: PackedFloat32Array = ui.hud.info_widths()
		var block: float = ui.hud.name_block.size.x
		check_eq(widths.size(), 5, "%s: five rungs while trending" % trend)
		check_eq(ui.hud.info_rung(), 4, "%s: rung 5 (%s pt against %.0f)" % [trend, widths, block])
		check(widths[4] <= block + 0.5, "%s: it fits (%.0f of %.0f pt)" % [trend, widths[4], block])
		check(ui.hud.info_icon.visible and ui.hud.info_icon.get(&"_texture") != null,
			"%s: the icon carries the trend (rule 7)" % trend)
		check_eq(ui.hud.info_tail.text, " · " + Keys.format(&"INFO_AGE", {"day": 27000}),
			"%s: no word after the icon, then the day" % trend)
		check_eq(ui.hud.info_line.text, Keys.format(&"PLACE_TEMP_C", {"temp": 40}), "%s: the temperature" % trend)
		# InfoTail fills the rest of the row, so its text is measured, not the node.
		var tail: float = ui.hud.info_tail.get_theme_font(&"font").get_string_size(ui.hud.info_tail.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, ui.hud.info_tail.get_theme_font_size(&"font_size")).x
		var shown: float = ui.hud.info_line.size.x + ui.hud.info_icon.size.x + tail \
			+ ui.hud.info_row.get_theme_constant(&"separation") * 2.0
		check_close(shown, widths[4], 0.0, 1.0, "%s: on screen as measured" % trend)
		check(ui.hud.info_icon.position.x + ui.hud.info_icon.size.x <= ui.hud.info_tail.position.x + 0.5,
			"%s: the day starts after the icon's box" % trend)
		check(ui.hud.name_block.accessibility_name.contains(tr(TREND_WORDS[trend])),
			"%s: the accessible text keeps the word" % trend)
	ui.apply_snapshot(_snap(&"proofing_box", 40.0, 27000, 999.0))
	await H.settle(tree)
	check_eq(ui.hud.info_widths().size(), 3, "steady: three rungs, no trend to show")
	check(not ui.hud.info_icon.visible, "steady: no icon")
	await _unmount()


## The coordinator's U5 ruling (D-086, "always know"): the chips are all three readings or none; where the three
## don't fit (the SE's 311 pt tag, 324 pt of chips), the readings show as the line. The example's temperature, day
## and weight all show at 100% on every phone. Elsewhere 6A's ladder (ux §22.1) still drops the weight first, while
## trending and at 125% and 150% on narrow phones: printed, not asserted, an open decision for the coordinator.
func test_all_three_readings_show_on_every_profile_and_text_size() -> void:
	for device: String in H.DEVICES:
		for sc: float in TypeScale.SCALES:
			await _mount(device, sc)
			var tag: String = "%s @%d%%" % [device, roundi(sc * 100.0)]
			for trend: StringName in [&"steady", &"warming"]:
				ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0, trend))
				await H.settle(tree)
				var shown: String = _shown_text()
				var args: Dictionary = ui.hud.reading_args()
				var all_three: bool = true
				for want: String in ["22", Keys.format(&"INFO_AGE", args), Keys.format(&"INFO_WEIGHT", args)]:
					all_three = all_three and shown.contains(want)
				if is_equal_approx(sc, 1.0) and trend == &"steady":
					check(all_three, "%s %s: the temperature, day and weight all show (%s)" % [tag, trend, shown])
				var chips: bool = ui.hud.info_chips.is_visible_in_tree()
				if chips:
					var n: int = 0
					for c: Node in ui.hud.info_chips.get_children():
						n += 1 if (c as Control).visible else 0
					check_eq(n, 3, "%s %s: the chips are all three or none" % [tag, trend])
				print("    U5 %s %s: %s, %s%s" % [tag, trend, "chips" if chips else "line", shown,
					"" if all_three else " (6A ladder dropped the weight)"])
			await _unmount()


## What the readings row shows now: the visible chips' texts, or the line's labels.
func _shown_text() -> String:
	var parts: PackedStringArray = []
	if ui.hud.info_chips.is_visible_in_tree():
		for c: Node in ui.hud.info_chips.get_children():
			var chip: InfoChip = c as InfoChip
			if chip.visible:
				parts.append(chip.label.text)
	else:
		parts.append(ui.hud.info_line.text)
		if ui.hud.info_tail.is_visible_in_tree():
			parts.append(ui.hud.info_tail.text)
	return " | ".join(parts)


func test_a_resize_or_text_size_runs_the_ladder_again_without_a_fade() -> void:
	UiMotion.reduce = false
	# U5: B's chips are wider than the line. The Pro Max fits the proofing box's three chips with a 3-digit day
	# at 100% (about 369 of 376 pt), and the line drops a rung at 150%.
	await _mount("iphone_17_pro_max_440x956", 1.0)
	ui.apply_snapshot(_snap(&"proofing_box", 30.0, 120, 999.0))
	await wait(0.4)
	check_eq(ui.hud.info_rung(), 0, "everything at 100%")
	ui.set_text_scale(1.5)
	await H.settle(tree, 4)
	check(ui.hud.info_rung() > 0, "a step down the ladder at 150%")
	check(not ui.hud.is_animating(), "no crossfade for a text size change")
	check_eq(ui.hud.info_line.text, ui.hud.info_text(), "shown at once")
	check(ui.hud.info_line.is_visible_in_tree() and not ui.hud.info_chips.visible, "as the line at 150% (U5)")


func test_a_new_reading_crossfades_in_250_ms() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	await _mount()
	ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0))
	await wait(0.4)
	ui.apply_snapshot(_snap(&"counter", 22.0, 13, 148.0))
	await tree.process_frame
	check(ui.hud.is_animating(), "a new reading crossfades")
	check_eq(ui.hud.info_text(), _expected(0, &"counter", 22, 13, 148), "toward the new day")
	await wait(0.3)
	check(not ui.hud.is_animating(), "done by 250 ms")
	check_eq(ui.hud.info_line.text, ui.hud.info_text(), "showing the new day")
	check_close(ui.hud.info_line.modulate.a, 1.0, 0.0, 0.001, "fully in")


func test_the_name_block_is_one_button_for_the_readings_card() -> void:
	await _mount()
	var snap: StarterSnapshot = _snap(&"counter", 22.0, 12, 148.0, &"warming")
	ui.apply_snapshot(snap)
	await wait(0.4)
	var block: VBoxContainer = ui.hud.name_block
	check_eq(block.mouse_filter, Control.MOUSE_FILTER_STOP, "the block takes the tap (ux §22)")
	check(block.size.y >= Hud.NAME_BLOCK_MIN_H - 0.5, "at least 44 tall (%.0f)" % block.size.y)
	var rows: Control = ui.hud.top_plate.get_node(^"Rows") as Control
	check_close(block.size.x, rows.size.x, 0.0, 0.5, "across the plate's full inner width")
	await _tap(block)
	check(ui.card.is_shown() and ui.card.kind == &"readings", "a tap opens the readings card")
	check_eq(ui.card.title_label.text, snap.name, "titled with the starter's name")
	check_eq(ui.card.rows_box.get_child_count(), 3, "three rows: place, age, weight")
	var values: Array[String] = []
	for row: Node in ui.card.rows_box.get_children():
		values.append((row.get_node(^"Value") as Label).text)
	var args: Dictionary = ui.hud.reading_args()
	check_eq(values, [Keys.format(&"INFO_PLACE", args), Keys.format(&"INFO_AGE", args),
		Keys.format(&"INFO_WEIGHT", args)], "every reading in full")
	check(values[0].contains(tr(&"INFO_TREND_WARMING")), "the place row carries the trend")
	check(ui.card.extra_label.text.contains(tr(&"READINGS_NOTE"))
		and ui.card.extra_label.text.contains(tr(&"READINGS_TREND_NOTE")), "the note, and the trend note while trending")
	await _tap(block)
	await wait(0.3)
	check(not ui.card.is_shown(), "a second tap closes it")
	await _tap(block, 40.0)
	check(not ui.card.is_shown(), "a drag that starts on the block is not a tap")


func test_variants_place_the_gear_and_the_line() -> void:
	await _mount()
	ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0, &"steady", &"moldy"))
	await wait(0.4)
	check(ui.hud.settings_button.get_parent() == ui.hud.name_slot.row(), "normal: the gear ends the name row (U5)")
	check(ui.hud.info_text() != "", "moldy shows the line like normal")
	var unnamed: StarterSnapshot = _snap(&"counter", 22.0, 1, 150.0)
	unnamed.name = ""
	ui.apply_snapshot(unnamed)
	await wait(0.4)
	check_eq(ui.hud.variant, &"unnamed", "the unnamed plate")
	check(ui.hud.settings_button.get_parent() == ui.hud.name_slot.row(), "unnamed: the gear stays in the name row")
	check_eq(ui.hud.info_text(), "", "no line before the name")
	var empty := StarterSnapshot.new()
	empty.empty_jar = true
	empty.can_feed = false
	empty.location = &"window_sill"
	empty.temperature_c = 18.4
	empty.temperature_trend = &"cooling"
	ui.apply_snapshot(empty)
	await wait(0.4)
	check(ui.hud.settings_button.get_parent() == ui.hud.name_slot.row(), "empty: the gear in the name row")
	check(not ui.hud.info_chips.visible and ui.hud.info_line.is_visible_in_tree(), "the empty jar: the line, no chips")
	check_eq(ui.hud.info_text(), Keys.format(&"INFO_PLACE", {"place": String(Keys.location(&"window_sill")),
		"temp_text": Keys.format(&"PLACE_TEMP_C", {"temp": 18})}),
		"the empty jar: the place and its temperature, no trend, day or weight (ux §22.1)")
	check_eq(ui.hud.info_ladder().size(), 1, "one rung there")
	check_eq(ui.hud.name_block.mouse_filter, Control.MOUSE_FILTER_IGNORE, "and no readings card")


func test_held_reading_waits_for_the_settle() -> void:
	await _mount()
	ui.apply_snapshot(_snap(&"counter", 22.0, 4, 120.0))
	await wait(0.4)
	ui.hold_hud(true)
	ui.apply_snapshot(_snap(&"counter", 22.0, 4, 150.0, &"steady", &"freshly_fed"))
	await wait(0.4)
	check_eq(ui.hud.info_text(), _expected(0, &"counter", 22, 4, 120), "held: the reading from before Mix")
	check_eq(ui.hud.status_pill.state_id, &"active", "and the pill with it")
	ui.hold_hud(false)
	check_eq(ui.hud.info_text(), _expected(0, &"counter", 22, 4, 150), "released: the new weight")
	check_eq(ui.hud.status_pill.state_id, &"freshly_fed", "and the new state, together (ux §22.1)")


func test_a_real_feed_holds_the_reading_until_the_settle_beat() -> void:
	UiMotion.reduce = false
	await boot("collapsing")
	var before: String = ui.hud.info_text()
	await tap_action(&"feed")
	# 6D: the counter holds the HUD from the open to the settle (ux §25.9).
	check(ui.hand_feeding() and ui.hud_held, "the HUD is held while the counter is open")
	var f: HandFeedFlow = ui.hand_feed_flow()
	var bus: Node = tree.root.get_node(^"Bus")
	bus.emit_signal(&"lid_changed", &"off", &"player")
	for st: Dictionary in f.draft.assist_ops():
		f.land(st)
	bus.emit_signal(&"lid_changed", &"on", &"player")
	await tree.process_frame
	check(ui.feed_running, "the feed applied and its settle waits for the props")
	check(ui.hud_held, "the HUD stays held until the settle")
	check_eq(ui.hud.info_text(), before, "the line still shows the reading from before the feed")
	check_eq(ui.hud.status_pill.state_id, &"collapsing", "and the pill its state from before the feed")
	await ui.feed_sequence_finished
	check(heard(&"feed_moment").has(&"settle"), "the settle beat was sent")
	check(not ui.hud_held, "released at the settle")
	check_eq(ui.hud.status_pill.state_id, session.get_snapshot().state, "the pill caught up")
	var snap: StarterSnapshot = session.get_snapshot()
	check_eq(ui.hud.info_text(), _expected(ui.hud.info_rung(), snap.location, roundi(snap.temperature_c),
		snap.day_number, roundi(snap.mass_g), snap.temperature_trend), "then the Session's reading")


func test_a_move_updates_the_line_through_state_changed() -> void:
	await boot("at_peak")
	check(ui.hud.info_text().contains(tr(Keys.location(&"counter"))), "the counter: " + ui.hud.info_text())
	check(session.apply(SetEnvironmentAction.to_location(&"fridge")).ok, "moved to the fridge")
	await wait(0.4)
	var snap: StarterSnapshot = session.get_snapshot()
	check_eq(snap.temperature_trend, &"cooling", "a warm starter in the fridge is cooling (D-091)")
	check_eq(ui.hud.info_text(), _expected(ui.hud.info_rung(), &"fridge", roundi(snap.temperature_c),
		snap.day_number, roundi(snap.mass_g), &"cooling"), "the line follows the move: " + ui.hud.info_text())


func test_an_open_readings_card_follows_state_changed() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	await _mount()
	ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0, &"warming"))
	await wait(0.4)
	await _tap(ui.hud.name_block)
	await wait(0.4)
	check(ui.card.is_shown() and ui.card.kind == &"readings", "the card is open")
	var first: Label = ui.card.rows_box.get_child(0).get_node(^"Label") as Label
	var value: Label = ui.card.rows_box.get_child(0).get_node(^"Value") as Label
	check(value.position.y >= first.position.y + first.size.y - 0.5, "the label sits above its value (ux §22.2)")
	check_eq(value.max_lines_visible, 2, "a value wraps to 2 lines at most")
	ui.apply_snapshot(_snap(&"counter", 22.0, 12, 148.0))
	await tree.process_frame
	check(ui.card.is_animating(), "the rows crossfade to the new reading")
	await wait(0.35)
	check_eq(ui.card.row_texts()[0][1], Keys.format(&"INFO_PLACE", ui.hud.reading_args()), "now steady")
	check(not ui.card.extra_label.text.contains(tr(&"READINGS_TREND_NOTE")), "the trend note left with the trend")
