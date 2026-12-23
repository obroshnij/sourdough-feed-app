extends SliceUiCase
## Phase 5, ux-design §21.6: the HUD plate's height tween. The row tweens are held (ClipSlot.manual_steps) and
## stepped one 60 Hz frame at a time, so the ease is sampled in its own time and a busy machine's long frames
## can't skip part of it: the plate starts at H0, is between H0 and H1 mid-tween, ends at H1 by 280 ms plus a
## frame, and never goes past either end. One jar_region_changed per change, with the end region. No row draws
## outside the plate. Reduce motion takes H1 on the first frame. While tucked, a growing change waits for the
## plate to come back, then grows, and B4's toast waits for the grow.
## U5 (ux §26.3): B's tag has the name row (with Share and ⚙) and the readings; the status and its hint live in the
## strip under the jar, one line, so a hint never grows the plate.

const EPS: float = 0.51
const FRAME_SLACK_MS: int = 50
## One frame of tween time at 60 Hz.
const STEP_S: float = 1.0 / 60.0
## The most tween time a sample run steps before it gives up (the ease is 280 ms).
const MAX_EASE_MS: float = 1000.0
## _until() only stops a broken test from hanging; it never decides a pass.
const UNTIL_CAP_MS: int = 5000


func _mount_plain(scale: float = 1.0) -> void:
	ui = H.mount(tree.root, "iphone_17e_390x844", scale)
	ui.apply_snapshot(H.snapshot(&"at_peak"))
	await H.settle(tree, 4)


func _regions() -> int:
	return heard(&"jar_region_changed").size()


## Waits a frame at a time until `cond` holds (the end condition, not a frame count or a wall time). The cap
## only stops a broken test from hanging, and fails it.
func _until(cond: Callable, what: String) -> void:
	var t0: int = Time.get_ticks_msec()
	while not bool(cond.call()):
		if Time.get_ticks_msec() - t0 > UNTIL_CAP_MS:
			fail("%s: not reached in %d ms" % [what, UNTIL_CAP_MS])
			return
		await tree.process_frame


## Holds every new row tween at its start: from here only _step() moves it, never the frame time.
func _hold() -> void:
	ClipSlot.manual_steps = true


## Moves every row tween by one 60 Hz frame of its own time, then lets the layout follow for one real frame.
func _step() -> void:
	for s: ClipSlot in ui.hud.slots():
		s.step(STEP_S)
	await tree.process_frame


## Steps the held row tweens by `secs` of their own time.
func _step_for(secs: float) -> void:
	for i: int in ceili(secs / STEP_S):
		await _step()


## Samples the plate at the held ease's start, then after each step, until no row tween runs (the ease's own end,
## at most MAX_EASE_MS of tween time): [ms into the ease, live height, target].
func _sample() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ms: float = 0.0
	out.append(Vector3(ms, ui.hud.top_plate.size.y, ui.hud.plate_target_height()))
	_check_rows_inside_plate()
	while ui.hud.is_resizing() and ms < MAX_EASE_MS:
		await _step()
		ms += STEP_S * 1000.0
		out.append(Vector3(ms, ui.hud.top_plate.size.y, ui.hud.plate_target_height()))
		_check_rows_inside_plate()
	return out


func _check_rows_inside_plate() -> void:
	var plate: Rect2 = ui.hud.top_plate.get_global_rect().grow(EPS)
	for s: ClipSlot in ui.hud.slots():
		if not s.visible:
			continue
		if not plate.encloses(s.get_global_rect()):
			fail("slot %s %s is outside the plate %s" % [s.name, s.get_global_rect(), plate])
		var r: Control = s.row()
		# At rest a slot doesn't clip, so its row must sit inside it; while easing it clips.
		if not s.clip_contents and r != null and not s.get_global_rect().grow(EPS).encloses(r.get_global_rect()):
			fail("row %s spills out of its slot at rest" % r.name)


func _check_tween(samples: Array[Vector3], h0: float, h1: float, tag: String) -> void:
	check(samples.size() >= 4, "%s: sampled %d frames" % [tag, samples.size()])
	# The first sample is the held tween's start.
	check_close(samples[0].y, h0, 0.0, EPS, tag + ": starts at H0")
	var lo: float = minf(h0, h1) - EPS
	var hi: float = maxf(h0, h1) + EPS
	var mid_seen: bool = false
	var end_ms: int = -1
	for v: Vector3 in samples:
		if v.y < lo or v.y > hi:
			fail("%s: %.1f pt at %d ms is past an end (%.1f to %.1f)" % [tag, v.y, int(v.x), h0, h1])
		if v.x >= 100 and v.x <= 200 and absf(v.y - h0) > 1.0 and absf(v.y - h1) > 1.0:
			mid_seen = true
		if end_ms < 0 and absf(v.y - h1) <= EPS:
			end_ms = int(v.x)
	check(mid_seen, tag + ": between H0 and H1 around 140 ms")
	check(end_ms >= 0 and end_ms <= int(ClipSlot.TWEEN_S * 1000.0) + FRAME_SLACK_MS,
		"%s: reaches H1 by 280 ms (+1 frame), at %d ms" % [tag, end_ms])
	check_close(samples[samples.size() - 1].y, h1, 0.0, EPS, tag + ": ends at H1")


func test_variant_change_eases_the_plate_height() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	await _mount_plain()
	var h0: float = ui.hud.top_plate.size.y
	var before: int = _regions()
	_hold()
	var snap: StarterSnapshot = H.snapshot(&"at_peak")
	snap.empty_jar = true
	ui.apply_snapshot(snap)
	await tree.process_frame
	check(ui.hud.is_resizing(), "the empty variant shrinks the plate with a tween")
	var h1: float = ui.hud.plate_target_height()
	# The chips (30 tall) give way to the empty jar's place line (20 tall at 100%).
	check(h1 < h0 - 5.0, "the empty plate is shorter (%.0f to %.0f)" % [h0, h1])
	check_close(ui.hud.plate_bottom(), ui.insets().hud_top() + h1, 0.0, EPS, "plate_bottom() is the target mid-tween")
	var samples: Array[Vector3] = await _sample()
	_check_tween(samples, h0, h1, "normal to empty")
	await H.settle(tree, 2)
	check_eq(_regions() - before, 1, "one jar_region_changed for the change: %s" % [heard(&"jar_region_changed").slice(before)])
	check_close(ui.jar_region().position.y, ui.insets().hud_top() + h1, 0.0, EPS, "with the end region")
	check(not ui.hud.status_strip.visible, "the empty jar has no strip (ux §26.3)")
	check(not ui.hud.info_chips.visible and ui.hud.info_line.visible, "the chips give way to the place line")
	# Back to normal on screen: it grows the same way.
	before = _regions()
	ui.apply_snapshot(H.snapshot(&"at_peak"))
	await tree.process_frame
	samples = await _sample()
	_check_tween(samples, h1, h0, "empty to normal")
	check_eq(_regions() - before, 1, "one jar_region_changed for the grow")
	check_eq(ui.hud.status_pill.mouse_filter, Control.MOUSE_FILTER_STOP, "the pill is tappable again at the end")


func test_entering_row_fades_in_late_and_leaving_row_fades_out_early() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	await _mount_plain()
	_hold()
	ui.hud.set_variant(&"unnamed")
	await tree.process_frame
	# U5: before the name the readings leave; the name row stays with ⚙ alone (ux §26.3).
	var info_row: Control = ui.hud.info_slot.row()
	await _step_for(0.11)
	check(info_row.modulate.a < 0.05, "a leaving row has faded out by 100 ms (%.2f)" % info_row.modulate.a)
	check(ui.hud.info_slot.visible, "but its slot is still closing")
	check(ui.hud.settings_button.get_parent() == ui.hud.name_slot.row(), "the gear stays in the name row")
	check_eq(ui.hud.settings_button.mouse_filter, Control.MOUSE_FILTER_STOP, "and stays tappable mid-change")
	await _sample()
	check(not ui.hud.info_slot.visible, "the readings' slot closed")
	check(ui.hud.name_slot.visible, "the name row stays, with the gear")
	check_eq(ui.hud.settings_button.mouse_filter, Control.MOUSE_FILTER_STOP, "the gear is tappable at the end")
	ui.hud.set_variant(&"normal")
	await tree.process_frame
	await _step_for(0.08)
	check(info_row.modulate.a < 0.05, "an entering row is still clear before 120 ms (%.2f)" % info_row.modulate.a)
	check(ui.hud.name_label.modulate.a < 0.05, "and the name with it (B4)")
	await _sample()
	check_close(info_row.modulate.a, 1.0, 0.0, 0.001, "and fully in at the end")
	await _until(func() -> bool: return ui.hud.name_label.modulate.a >= 0.999, "the name fades in")


func test_a_long_hint_never_grows_the_strip_or_the_plate() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	await _mount_plain()
	var plate0: float = ui.hud.top_plate.size.y
	var strip0: float = ui.hud.status_pill.size.y
	var region0: Rect2 = ui.jar_region()
	var before: int = _regions()
	ui.hud.set_hint_override(tr(&"STATUS_AT_PEAK_HINT") + " " + tr(&"STATUS_AT_PEAK_HINT"))
	await H.settle(tree, 3)
	check(not ui.hud.is_resizing(), "no plate tween for a hint (it lives in the strip, U5)")
	check_close(ui.hud.top_plate.size.y, plate0, 0.0, EPS, "the plate keeps its height")
	check_close(ui.hud.status_pill.size.y, strip0, 0.0, EPS, "the strip keeps its height: one line, clipped")
	check_eq(ui.hud.hint_label.autowrap_mode, TextServer.AUTOWRAP_OFF, "the hint never wraps")
	check_eq(ui.jar_region(), region0, "the jar region stays")
	check_eq(_regions() - before, 0, "no jar_region_changed")


func test_reduce_motion_takes_the_end_height_at_once() -> void:
	UiMotion.reduce = true
	UiMotion.time_scale = 1.0
	await _mount_plain()
	var snap: StarterSnapshot = H.snapshot(&"at_peak")
	snap.empty_jar = true
	ui.apply_snapshot(snap)
	await tree.process_frame
	check(not ui.hud.is_resizing(), "no height tween with reduce motion")
	await tree.process_frame
	check_close(ui.hud.top_plate.size.y, ui.hud.plate_target_height(), 0.0, EPS, "H1 on the first frame")
	var rows: Control = ui.hud.top_plate.get_node(^"Rows") as Control
	check(rows.modulate.a < 1.0, "the content swaps with a crossfade")
	check_close(Hud.REDUCED_SWAP_S, 0.12, 0.0, 0.001, "the crossfade is 120 ms")
	await _until(func() -> bool: return not ui.hud.is_animating(), "the crossfade ends")
	check_close(rows.modulate.a, 1.0, 0.0, 0.001, "and ends fully shown")


func test_first_layout_and_tucked_changes_take_no_tween() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	ui = H.mount(tree.root, "iphone_17e_390x844")
	ui.apply_snapshot(H.snapshot(&"at_peak", ""))
	await tree.process_frame
	check(not ui.hud.is_resizing(), "the first layout at launch takes no tween")
	await H.settle(tree, 3)
	ui.hud.set_tucked(true)
	await _until(func() -> bool: return ui.hud.is_tucked() and not ui.hud.is_animating(), "the plate tucks")
	var snap: StarterSnapshot = H.snapshot(&"at_peak")
	snap.empty_jar = true
	ui.apply_snapshot(snap)
	await tree.process_frame
	check(not ui.hud.is_resizing(), "a shrinking change while tucked applies at once")
	check_eq(ui.hud.shown_variant, &"empty", "and shows the new variant")


func test_growing_change_waits_for_the_plate_then_the_b4_toast_waits() -> void:
	await boot("at_peak")
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	_hold()
	ui.hud.set_variant(&"unnamed")
	await tree.process_frame
	await _sample()
	var unnamed_h: float = ui.hud.top_plate.size.y
	ui.hud.set_tucked(true)
	await _until(func() -> bool: return ui.hud.is_tucked() and not ui.hud.is_animating(), "the plate tucks")
	ui.hud.set_variant(&"normal")
	check(ui.hud.is_growing(), "a growing change while tucked waits")
	check_eq(ui.hud.shown_variant, &"unnamed", "the plate keeps its old shape behind the sheet")
	var grown: Array[bool] = [false]
	ui.hud.grow_finished.connect(func() -> void: grown[0] = true)
	ui._on_flow_finished(&"adopted")
	ui.hud.set_tucked(false)
	# The plate comes back (its own tuck tween), then the grow starts, held at its start.
	await _until(func() -> bool: return not ui.hud.is_tucked() and ui.hud.is_resizing(), "the grow starts")
	check_close(ui.hud.top_plate.size.y, unnamed_h, 0.0, EPS, "the plate comes back unnamed first")
	check(not ui.toast.is_shown(), "NAME_DONE_TOAST waits")
	check(not grown[0], "the grow hasn't ended yet")
	await _sample()
	check(grown[0], "then the plate grows")
	check(ui.hud.top_plate.size.y > unnamed_h + 10.0, "to the named plate")
	await H.settle(tree, 3)
	check(ui.toast.is_shown(), "and the toast enters after the grow")
	check_eq(ui.toast.label.text, session.format_text(&"NAME_DONE_TOAST", {"name": session.get_starter().name}),
		"with the name line")


func test_toast_follows_the_live_plate_edge() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	await _mount_plain()
	_hold()
	var snap: StarterSnapshot = H.snapshot(&"at_peak")
	snap.empty_jar = true
	ui.apply_snapshot(snap)
	await tree.process_frame
	var seen: int = 0
	var ms: float = 0.0
	while ui.hud.is_resizing() and ms < MAX_EASE_MS:
		await _step()
		ms += STEP_S * 1000.0
		var live: float = ui.hud.plate_live_bottom()
		var slot_y: float = ui.toast_slot.get_global_rect().position.y - ui.get_global_rect().position.y
		if absf(slot_y - (live + UiRoot.TOAST_GAP)) > 1.5:
			fail("the toast slot is at %.1f, the live plate edge + gap is %.1f" % [slot_y, live + UiRoot.TOAST_GAP])
		seen += 1
	check(seen >= 3, "checked the toast slot on %d frames" % seen)
