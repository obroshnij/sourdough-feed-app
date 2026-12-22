extends SliceUiCase
## QA, Phase 6A (test-plan AC-38.3, 38.4, 38.9, 38.12, 38.13 and EC-43; D-086, D-091, ux §22): the info line
## on the real UiRoot bound to a real Session. T3's test_phase6_info_line.gd checks the templates, the ladder
## and the crossfade one change at a time; these follow the line frame by frame through a move and a Mix,
## across the plate's variants, across every state fixture's colors, and through the real viewport's input
## routing. Mac estimate: headless layout, no device numbers here.

const DEVICE: String = "iphone_17e_390x844"
const MAX_FRAMES: int = 20000
## 6D (D-115): Feed opens the counter. AC-38.4 feeds there once T3's counter has replaced this sheet.
const FEED_SHEET: String = "res://src/ui/sheets/feed_sheet.gd"


func before_each() -> void:
	await super.before_each()
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0


func after_each() -> void:
	UiMotion.reduce = false
	await super.after_each()


func _ready_6a() -> bool:
	return require(&"p6a_readings") and require(&"p6a_amounts")


## AC-38.3: a move changes the line once. Every frame shows the old reading or the new one, never the new
## place with the old temperature. A quick move back ends on the last place.
func test_ac38_3_a_move_never_shows_a_mixed_reading() -> void:
	if not _ready_6a():
		return
	await boot("at_peak", DEVICE)
	var old: String = ui.hud.info_text()
	check(old.contains(tr(Keys.location(&"counter"))), "starts at the counter: " + old)
	check(session.apply(SetEnvironmentAction.to_location(&"fridge")).ok, "moved to the fridge")
	var want: String = _expected_now()
	var seen: Dictionary[String, int] = {}
	var stray: PackedStringArray = PackedStringArray()
	var t_end: int = Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < t_end:
		await tree.process_frame
		# The target text, and what the nodes show (InfoText, then InfoTail while trending; the icon sits between).
		for text: String in [ui.hud.info_text(), _on_screen()]:
			seen[text] = seen.get(text, 0) + 1
			var bare: String = text.replace(" ", "")
			if bare != old.replace(" ", "") and bare != want.replace(" ", "") and not stray.has(text):
				stray.append(text)
	check(stray.is_empty(), "every frame shows the old or the new reading, never a mix: " + " | ".join(stray))
	check_eq(ui.hud.info_text(), want, "it ends on the fridge reading")
	check(want.contains(tr(Keys.location(&"fridge"))) and want.contains("4 °C"), "the fridge at 4 °C: " + want)
	print("[info line] a move: %d distinct texts over the crossfade" % seen.size())
	clock.advance(30)
	check(session.apply(SetEnvironmentAction.to_location(&"counter")).ok, "moved back 30 s later")
	await wait(0.6)
	check_eq(ui.hud.info_text(), _expected_now(), "a quick move back ends on the counter")
	check(ui.hud.info_text().contains(tr(Keys.location(&"counter"))), "the counter again")


## AC-38.4: through a real feed (since 6D the lid on at the counter), every frame shows the weight before (M0) or after (M1), the line changes once,
## and on the same frame as the pill. Then with reduce motion, it ends on M1.
func test_ac38_4_mix_changes_the_line_once_with_the_pill() -> void:
	if not _ready_6a() or not require(&"p6d_core"):
		return
	if FileAccess.file_exists(FEED_SHEET):
		skip("waits for T3's counter (6D wave 2): %s is still in the tree" % FEED_SHEET)
		return
	for reduce: bool in [false, true]:
		var tag: String = "reduce motion" if reduce else "full motion"
		UiMotion.reduce = reduce
		await boot("at_peak", DEVICE)
		# Every fixture weighs 150 g, as a tile's feed does, so first a 100 g feed (40/30/30), then 3 h on.
		var small := FeedAction.new()
		small.kept_g = 40.0
		small.flour_g = {&"white_bread": 30.0}
		small.water_g = 30.0
		check(session.apply(small).ok, "%s: a 100 g feed first" % tag)
		clock.advance(3 * 3600)
		session.tick()
		await wait(0.6)
		var m0: int = roundi(session.get_snapshot().mass_g)
		check_eq(m0, 100, "%s: M0 is 100 g" % tag)
		var before: String = ui.hud.info_text()
		var pill0: StringName = ui.hud.status_pill.state_id
		await tap_action(&"feed")
		# 6D: Feed opens the counter. "Do it for me" would repeat 40/30/30 and leave 100 g, so play the view on the
		# Bus instead: lid off, pour out to 50 g, 50 g white flour, 50 g water, lid on. 150 g, so the weight moves.
		if not check(bool(ui.call(&"hand_feeding")), "%s: Feed opened the counter" % tag):
			continue
		var flow: Object = ui.call(&"hand_feed_flow") as Object
		var bus: Node = tree.root.get_node(^"Bus")
		bus.emit_signal(&"lid_changed", &"off", &"player")
		flow.call(&"apply_op", JarDraft.OP_POUR_OUT, 50.0)
		flow.call(&"pick_bag", &"white_bread")
		flow.call(&"apply_op", JarDraft.OP_POUR_FLOUR, 50.0)
		flow.call(&"apply_op", JarDraft.OP_POUR_WATER, 50.0)
		var done: Array[bool] = [false]
		ui.feed_sequence_finished.connect(func() -> void: done[0] = true, CONNECT_ONE_SHOT)
		bus.emit_signal(&"lid_changed", &"on", &"player")
		var texts: Array[String] = []
		var pills: Array[StringName] = []
		var frames: int = 0
		while not done[0] and frames < MAX_FRAMES:
			await tree.process_frame
			texts.append(ui.hud.info_text())
			pills.append(ui.hud.status_pill.state_id)
			frames += 1
		if not check(done[0], "%s: the feed sequence finished in %d frames" % [tag, frames]):
			continue
		var m1: int = roundi(session.get_snapshot().mass_g)
		var after: String = _expected_now()
		check(m1 != m0, "%s: the weight changed (%d g to %d g)" % [tag, m0, m1])
		check(before.contains("%d g" % m0) and after.contains("%d g" % m1), "%s: M0 then M1 on the line" % tag)
		var text_flip: int = -1
		var pill_flip: int = -1
		var flips: int = 0
		for i: int in texts.size():
			if texts[i] != before and texts[i] != after:
				fail("%s: frame %d shows neither M0 nor M1: %s" % [tag, i, texts[i]])
				break
			if i > 0 and texts[i] != texts[i - 1]:
				flips += 1
			if text_flip < 0 and texts[i] == after:
				text_flip = i
			if pill_flip < 0 and pills[i] != pill0:
				pill_flip = i
		check_eq(flips, 1 if text_flip > 0 else 0, "%s: the line changes once" % tag)
		check_eq(ui.hud.info_text(), after, "%s: it ends on M1" % tag)
		if not reduce:
			check(text_flip > 0, "%s: the line held M0 for %d frames after the lid on" % [tag, text_flip])
		check_eq(text_flip, pill_flip, "%s: the line and the pill change on the same frame" % tag)
		print("[info line] %s: lid on, %d frames, the line and pill changed at frames %d and %d" % [tag, frames,
			text_flip, pill_flip])
		ui.get_parent().free()
		ui = null
		session.queue_free()
		session = null
		await tree.process_frame


## AC-38.9 and EC-45, EC-47: the unnamed plate hides it; moldy shows it and opens the card; the empty jar shows
## only the place and its temperature and can't be tapped; "Start again" brings the full line back at Day 1.
func test_ac38_9_unnamed_moldy_empty_and_start_again() -> void:
	if not (_ready_6a() and require(&"p4_contracts")):
		return
	await boot_new(DEVICE)
	check(session.is_first_run(), "a first run, no name yet")
	check_eq(ui.hud.info_text(), "", "unnamed: no line")
	ui.get_parent().free()
	ui = null
	session.queue_free()
	session = null
	await tree.process_frame
	await boot("moldy", DEVICE)
	var moldy: String = ui.hud.info_text()
	check(moldy.contains(Keys.format(&"INFO_AGE", {"day": session.get_snapshot().day_number})), "moldy: " + moldy)
	check_eq(ui.hud.name_block.mouse_filter, Control.MOUSE_FILTER_STOP, "moldy: the name block is a button")
	ui.hud.readings_pressed.emit()
	await wait(0.4)
	check(ui.card.is_shown() and ui.card.kind == &"readings", "moldy: the readings card opens (EC-47)")
	ui.card.dismiss(true)
	await wait(0.4)
	check(session.apply(DiscardStarterAction.to_empty_jar()).ok, "discard to the empty jar")
	await wait(0.6)
	var env: EnvironmentState = session.get_environment()
	var place: String = Keys.format(&"INFO_PLACE", {"place": tr(Keys.location(env.location)),
		"temp_text": Keys.format(&"PLACE_TEMP_C", {"temp": roundi(env.temperature_c)})})
	check_eq(ui.hud.info_text(), place, "empty jar: only the place and its temperature")
	check_eq(ui.hud.info_ladder().size(), 1, "empty jar: one rung")
	check_eq(ui.hud.name_block.mouse_filter, Control.MOUSE_FILTER_IGNORE, "empty jar: not a button")
	check(not ui.hud.info_text().contains("Day") and not ui.hud.info_text().contains(" g"), "no day, no weight")
	check(session.apply(StartAgainAction.new("Crumb")).ok, "start again")
	await wait(0.6)
	var snap: StarterSnapshot = session.get_snapshot()
	check_eq(snap.day_number, 1, "the new starter is Day 1")
	check_eq(ui.hud.info_text(), _expected_now(), "the full line is back: " + ui.hud.info_text())
	check(ui.hud.info_text().contains(Keys.format(&"INFO_AGE", {"day": 1})), "with Day 1")


## AC-38.12 (rule 7): one color for the whole line in every state fixture and place; no reading is tinted.
func test_ac38_12_one_color_in_every_state_and_place() -> void:
	if not _ready_6a():
		return
	var first: Array = []
	var first_tag: String = ""
	var compared: int = 0
	for file: String in DirAccess.get_files_at(FIXTURES):
		if not file.ends_with(".json"):
			continue
		await boot(file.get_basename(), DEVICE)
		for place: StringName in [&"warm_spot", &"fridge"]:
			if session.get_starter().moldy:
				break
			session.apply(SetEnvironmentAction.to_location(place))
			await wait(0.4)
			var line: Label = ui.hud.info_line
			var ink: Color = line.get_theme_color(&"font_color")
			var look: Array = [ink, line.modulate, line.self_modulate, line.get_theme_color(&"font_outline_color")]
			var tag: String = "%s at %s (%s)" % [file.get_basename(), place, session.get_snapshot().temperature_trend]
			# T3 b4a1157: while trending the line is InfoText, the icon and InfoTail. All one ink.
			var tail: Label = ui.hud.get(&"info_tail") as Label
			if tail != null and tail.is_visible_in_tree():
				check_eq(tail.get_theme_color(&"font_color"), ink, tag + ": InfoTail is the same ink")
				check_eq(tail.modulate, line.modulate, tag + ": InfoTail is not tinted")
			var icon: Control = ui.hud.get(&"info_icon") as Control
			if icon != null and icon.is_visible_in_tree():
				check_eq(icon.get(&"_color"), ink, tag + ": the trend icon is the same ink")
				check_eq(icon.modulate, line.modulate, tag + ": the trend icon is not tinted")
			if first.is_empty():
				first = look
				first_tag = tag
			else:
				check_eq(look, first, "%s: the same colors as %s" % [tag, first_tag])
			check(ui.hud.info_text().contains("°C"), "%s: the temperature carries its unit" % tag)
			compared += 1
		ui.get_parent().free()
		ui = null
		session.queue_free()
		session = null
		await tree.process_frame
	check(compared >= 20, "compared %d fixture and place pairs" % compared)


## AC-38.13: through the real viewport. A tap (press and lift within 10 pt) on the name block opens the
## readings card. A drag that starts on the name block never reaches the camera; one that starts on the
## plate's IGNORE area (the hint row) does.
func test_ac38_13_the_name_block_is_stop_and_the_hint_row_orbits() -> void:
	if not _ready_6a():
		return
	await boot("at_peak", DEVICE)
	# H.mount's holder is a plain Control (STOP by default); in the game the UI sits on a CanvasLayer with nothing
	# behind it, so the holder must let touches through for this to model the phone.
	(ui.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rig := OrbitCamera.new()
	tree.root.add_child(rig)
	rig.set_process(false)
	var pressed: Array[int] = [0]
	ui.hud.readings_pressed.connect(func() -> void: pressed[0] += 1)
	var block: Vector2 = ui.hud.name_block.get_global_rect().get_center()
	_mouse(block, true)
	_mouse(block + Vector2(6.0, 0.0), false)
	await H.settle(tree)
	check_eq(pressed[0], 1, "a tap that moves 6 pt opens the readings card")
	await wait(0.4)
	check(ui.card.is_shown() and ui.card.kind == &"readings", "the readings card is open")
	ui.card.dismiss(true)
	await wait(0.5)
	check(not ui.card.is_visible_in_tree(), "dismissed")
	_mouse(block, true)
	_mouse(block + Vector2(14.0, 0.0), false)
	await H.settle(tree)
	check_eq(pressed[0], 1, "a press that moves 14 pt is not a tap")
	var yaw0: float = rig.yaw
	# Phase 8 (D-128, ux §26.8): a one-finger horizontal drag turns the jar (jar_turned) and the yaw stays home.
	# Before T2's free turn it orbits the yaw. Either counts as the drag reaching the camera.
	var turned_pt: Array[float] = [0.0]
	if rig.has_signal(&"jar_turned"):
		rig.connect(&"jar_turned", func(dx_pt: float) -> void: turned_pt[0] += absf(dx_pt))
	_touch(0, block, true)
	check(not rig.gestures.is_claimed(0), "a finger that starts on the name block is never the camera's")
	for i: int in 12:
		_drag(0, block + Vector2(10.0 * (i + 1), 4.0 * (i + 1)))
	_touch(0, block + Vector2(120.0, 48.0), false)
	check_eq(rig.yaw, yaw0, "a drag from the name block doesn't orbit")
	check_eq(turned_pt[0], 0.0, "or turn the jar")
	var jar: Vector2 = ui.jar_region().get_center()
	_touch(2, jar, true)
	check(rig.gestures.is_claimed(2), "control: a finger on the jar region is the camera's; under it: %s" % _catchers(jar))
	_touch(2, jar, false)
	var hint: Control = ui.hud.hint_slot
	if check(hint != null and hint.is_visible_in_tree(), "the hint row shows at the peak"):
		var p: Vector2 = hint.get_global_rect().get_center()
		_touch(1, p, true)
		check(rig.gestures.is_claimed(1), "a finger that starts on the hint row is the camera's; under it: %s" % _catchers(p))
		for i: int in 12:
			_drag(1, p + Vector2(10.0 * (i + 1), 0.0))
		_touch(1, p + Vector2(120.0, 0.0), false)
		check(rig.yaw != yaw0 or turned_pt[0] > 1.0, "a drag from the hint row turns the jar or orbits (yaw %.2f to %.2f, "
			% [yaw0, rig.yaw] + "turn %.1f pt)" % turned_pt[0])
	rig.free()


## EC-43 and AC-38.15 (OD-59): a 5-digit day while trending on the SE at 150% keeps one line that fits.
func test_ec43_a_five_digit_day_while_trending_fits_on_the_se() -> void:
	if not _ready_6a():
		return
	ui = H.mount(tree.root, "iphone_se_375x667", 1.5)
	await H.settle(tree, 3)
	for trend: StringName in [&"warming", &"cooling", &"steady"]:
		var s: StarterSnapshot = H.snapshot(&"active")
		s.location = &"proofing_box"
		s.temperature_c = 40.0
		s.temperature_trend = trend
		s.day_number = 27000
		s.mass_g = 999.0
		ui.apply_snapshot(s)
		await wait(0.4)
		# Measured from the nodes on screen (InfoText, the icon's box, InfoTail), not from T3's own info_widths().
		var row: Control = ui.hud.get(&"info_row") as Control
		var w: float = _shown_width(row if row != null else ui.hud.info_line)
		var room: float = ui.hud.name_block.size.x
		if ui.hud.has_method(&"info_widths"):
			var widths: PackedFloat32Array = ui.hud.call(&"info_widths")
			check(absf(widths[ui.hud.info_rung()] - w) <= 1.0, "%s: info_widths() %.1f agrees with the nodes %.1f" % [
				trend, widths[ui.hud.info_rung()], w])
		print("[info line] SE 150%%, Day 27000, %s: rung %d of %d, %.0f of %.0f pt: %s" % [trend,
			ui.hud.info_rung(), ui.hud.info_ladder().size() - 1, w, room, ui.hud.info_text()])
		check(w <= room + 0.5, "%s: the shown rung fits (%.0f of %.0f pt)" % [trend, w, room])
		check(ui.hud.info_text().contains("27000"), "%s: the day never drops" % trend)


## The line's width on screen: each visible Label's text in its font, each other visible child's width (the
## icon's box), and the row's separations.
func _shown_width(line: Control) -> float:
	var parts: Array[Control] = []
	if line is Label:
		parts.append(line)
	else:
		for c: Node in line.get_children():
			if c is Control and (c as Control).visible:
				parts.append(c as Control)
	var w: float = 0.0
	var shown: int = 0
	for c: Control in parts:
		var l: Label = c as Label
		if l != null:
			if l.text.is_empty():
				continue
			w += l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				l.get_theme_font_size(&"font_size")).x
		else:
			w += maxf(c.size.x, c.get_combined_minimum_size().x)
		shown += 1
	var sep: int = 0 if line is Label else line.get_theme_constant(&"separation")
	return w + float(maxi(shown - 1, 0) * sep)


## What the line's Labels show now: InfoText, then InfoTail when it's visible (T3 b4a1157).
func _on_screen() -> String:
	var text: String = ui.hud.info_line.text
	var tail: Label = ui.hud.get(&"info_tail") as Label
	if tail != null and tail.is_visible_in_tree():
		text += " " + tail.text
	return text


## The visible Controls under `p` that don't ignore the mouse, for a failing routing check.
func _catchers(p: Vector2) -> String:
	var out: PackedStringArray = PackedStringArray()
	for c: Control in H.visible_controls(tree.root):
		if c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(p):
			out.append("%s(%s)" % [c.get_path(), ["STOP", "PASS", "IGNORE"][c.mouse_filter]])
	return ", ".join(out) if not out.is_empty() else "none"


func _expected_now() -> String:
	var ladder: PackedStringArray = ui.hud.info_ladder()
	return ladder[ui.hud.info_rung()] if not ladder.is_empty() else ""


func _mouse(pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.global_position = pos
	e.pressed = pressed
	tree.root.push_input(e)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	tree.root.push_input(e)


func _drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	tree.root.push_input(e)
