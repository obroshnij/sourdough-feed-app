extends SliceUiCase
## Phase 5, ux-design §21.6: the HUD plate's height tween. Sampled every frame at real speed (time scale 1):
## the plate starts at H0, is between H0 and H1 mid-tween, ends at H1 by 280 ms plus a frame, and never goes
## past either end. One jar_region_changed per change, with the end region. No row draws outside the plate.
## Reduce motion takes H1 on the first frame. While tucked, a growing change waits for the plate to come
## back, then grows, and B4's toast waits for the grow.

const EPS: float = 0.51
const FRAME_SLACK_MS: int = 50


func _mount_plain(scale: float = 1.0) -> void:
	ui = H.mount(tree.root, "iphone_17e_390x844", scale)
	ui.apply_snapshot(H.snapshot(&"at_peak"))
	await H.settle(tree, 4)


func _regions() -> int:
	return heard(&"jar_region_changed").size()


## Samples the plate each frame until no row tween runs (or 1 s): [ms since start, live height, target].
func _sample() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1000:
		out.append(Vector3(Time.get_ticks_msec() - t0, ui.hud.top_plate.size.y, ui.hud.plate_target_height()))
		_check_rows_inside_plate()
		if not ui.hud.is_resizing() and out.size() > 2:
			break
		await tree.process_frame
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
	# The first sample is one frame into the tween.
	check_close(samples[0].y, h0, 0.0, maxf(1.0, 0.25 * absf(h1 - h0)), tag + ": starts at H0")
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
	var snap: StarterSnapshot = H.snapshot(&"at_peak")
	snap.empty_jar = true
	ui.apply_snapshot(snap)
	await tree.process_frame
	check(ui.hud.is_resizing(), "the empty variant shrinks the plate with a tween")
	var h1: float = ui.hud.plate_target_height()
	check(h1 < h0 - 10.0, "the empty plate is shorter (%.0f to %.0f)" % [h0, h1])
	check_close(ui.hud.plate_bottom(), ui.insets().hud_top() + h1, 0.0, EPS, "plate_bottom() is the target mid-tween")
	var samples: Array[Vector3] = await _sample()
	_check_tween(samples, h0, h1, "normal to empty")
	await H.settle(tree, 2)
	check_eq(_regions() - before, 1, "one jar_region_changed for the change: %s" % [heard(&"jar_region_changed").slice(before)])
	check_close(ui.jar_region().position.y, ui.insets().hud_top() + h1, 0.0, EPS, "with the end region")
	check(not ui.hud.status_slot.visible and not ui.hud.hint_slot.visible, "the pill and hint rows close")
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
	ui.hud.set_variant(&"unnamed")
	await tree.process_frame
	var name_row: Control = ui.hud.name_slot.row()
	await tree.create_timer(0.11).timeout
	check(name_row.modulate.a < 0.05, "a leaving row has faded out by 100 ms (%.2f)" % name_row.modulate.a)
	check(ui.hud.name_slot.visible, "but its slot is still closing")
	# ux 6A: the gear sits at the end of the pill row in both variants, so it never changes rows at B4.
	check(ui.hud.settings_button.get_parent() == ui.hud.status_row, "the gear stays in the pill row")
	check_eq(ui.hud.settings_button.mouse_filter, Control.MOUSE_FILTER_STOP, "and stays tappable mid-change")
	await _sample()
	check(not ui.hud.name_slot.visible, "the name row's slot closed")
	check_eq(ui.hud.settings_button.mouse_filter, Control.MOUSE_FILTER_STOP, "the gear is tappable at the end")
	ui.hud.set_variant(&"normal")
	await tree.process_frame
	await tree.create_timer(0.08).timeout
	check(name_row.modulate.a < 0.05, "an entering row is still clear before 120 ms (%.2f)" % name_row.modulate.a)
	await _sample()
	check_close(name_row.modulate.a, 1.0, 0.0, 0.001, "and fully in at the end")


func test_hint_gaining_a_line_eases() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	await _mount_plain(1.5)
	var h0: float = ui.hud.top_plate.size.y
	var before: int = _regions()
	ui.hud.set_hint_override(tr(&"STATUS_AT_PEAK_HINT") + " " + tr(&"STATUS_AT_PEAK_HINT"))
	await tree.process_frame
	check(ui.hud.is_resizing(), "a hint that gains a line at Largest eases the plate")
	var h1: float = ui.hud.plate_target_height()
	check(h1 > h0 + 10.0, "the plate grows by a line (%.0f to %.0f)" % [h0, h1])
	var samples: Array[Vector3] = await _sample()
	_check_tween(samples, h0, h1, "hint wrap")
	check_eq(_regions() - before, 1, "one jar_region_changed")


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
	await tree.create_timer(0.15).timeout
	check_close(rows.modulate.a, 1.0, 0.0, 0.001, "done within 120 ms (+1 frame)")


func test_first_layout_and_tucked_changes_take_no_tween() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	ui = H.mount(tree.root, "iphone_17e_390x844")
	ui.apply_snapshot(H.snapshot(&"at_peak", ""))
	await tree.process_frame
	check(not ui.hud.is_resizing(), "the first layout at launch takes no tween")
	await H.settle(tree, 3)
	ui.hud.set_tucked(true)
	await tree.create_timer(0.25).timeout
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
	ui.hud.set_variant(&"unnamed")
	await H.settle(tree, 2)
	await _sample()
	var unnamed_h: float = ui.hud.top_plate.size.y
	ui.hud.set_tucked(true)
	await tree.create_timer(0.25).timeout
	ui.hud.set_variant(&"normal")
	check(ui.hud.is_growing(), "a growing change while tucked waits")
	check_eq(ui.hud.shown_variant, &"unnamed", "the plate keeps its old shape behind the sheet")
	var grown: Array[bool] = [false]
	ui.hud.grow_finished.connect(func() -> void: grown[0] = true)
	ui._on_flow_finished(&"adopted")
	ui.hud.set_tucked(false)
	await tree.create_timer(0.2).timeout
	check_close(ui.hud.top_plate.size.y, unnamed_h, 0.0, EPS, "the plate comes back unnamed first")
	check(not ui.toast.is_shown(), "NAME_DONE_TOAST waits")
	var t0: int = Time.get_ticks_msec()
	while not grown[0] and Time.get_ticks_msec() - t0 < 1500:
		await tree.process_frame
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
	var snap: StarterSnapshot = H.snapshot(&"at_peak")
	snap.empty_jar = true
	ui.apply_snapshot(snap)
	await tree.process_frame
	var seen: int = 0
	var t0: int = Time.get_ticks_msec()
	while ui.hud.is_resizing() and Time.get_ticks_msec() - t0 < 1000:
		await tree.process_frame
		var live: float = ui.hud.plate_live_bottom()
		var slot_y: float = ui.toast_slot.get_global_rect().position.y - ui.get_global_rect().position.y
		if absf(slot_y - (live + UiRoot.TOAST_GAP)) > 1.5:
			fail("the toast slot is at %.1f, the live plate edge + gap is %.1f" % [slot_y, live + UiRoot.TOAST_GAP])
		seen += 1
	check(seen >= 3, "checked the toast slot on %d frames" % seen)
