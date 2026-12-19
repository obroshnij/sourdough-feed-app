extends SliceUiCase
## QA-P5-6 (ux §3, D-062): once a sheet has settled, the last jar band sent ends exactly at the shown panel's
## top, on the first open of each sheet, on every harness device at 100%, 125% and 150% text. A fit sheet
## whose content settles after the open frame (the place grid, wrapped card text) re-sends the band. Owner: T3.

## The feed sheet went with 6D (D-115): the counter's region is test_phase6d_counter.gd's.
const SHEETS: Array[StringName] = [&"environment", &"inspect", &"journal", &"settings"]


func _boot_unlocked(device: String, text_scale: float) -> void:
	await boot_new(device)
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	ui.set_text_scale(text_scale)
	await H.settle(tree, 3)


func _teardown() -> void:
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await tree.process_frame


func _until_settled(sheet: Sheet, max_frames: int = 120) -> void:
	for i: int in max_frames:
		if not sheet.is_animating() and not ui.hud.is_animating():
			break
		await tree.process_frame
	await H.settle(tree, 2)


func _check_band(sheet: Sheet, tag: String) -> void:
	var bands: Array = heard(&"jar_region_changed")
	check(not bands.is_empty(), "%s: a band was sent" % tag)
	if bands.is_empty():
		return
	var band: Rect2 = bands.back()
	var top: float = sheet.panel.get_global_rect().position.y - ui.get_global_rect().position.y
	if sheet.height_kind == Sheet.Height.FULL:
		check_close(band.size.y, 0.0, 0.0, 0.5, "%s: a full sheet sends a zero-height band" % tag)
		return
	check_close(band.end.y, top, 0.0, 0.5, "%s: the band ends at the panel's top (%.1f vs %.1f)" % [tag, band.end.y, top])


func test_the_band_meets_the_first_opened_sheet_everywhere() -> void:
	for device: String in H.DEVICES:
		for sc: float in TypeScale.SCALES:
			await _boot_unlocked(device, sc)
			for id: StringName in SHEETS:
				var tag: String = "%s %d%% %s" % [device, roundi(sc * 100.0), id]
				ui.open_sheet(id)
				var sheet: Sheet = ui.sheets.sheet(id)
				await _until_settled(sheet)
				_check_band(sheet, tag)
				sheet.close()
				await _until_settled(sheet)
			await _teardown()
