extends SliceUiCase
## QA-P5-2 (test-plan §3B.11, AC-37.3), T2's regression test. A booted Session and the real UiRoot open
## the feed, place and inspect sheets through their HUD buttons, so the signals arrive in UiRoot's real
## order (sheet_opened, then the band region). The World's camera must keep the whole jar inside the band
## above the sheet (ux-design §3, D-062), and go back to the main region when the sheet closes.
## Headless, so the jar is projected through the camera's own matrix. The real-window check on 4 sizes is
## tools/qa/layout_matrix.sh (a Mac estimate).

const OC := preload("res://tests/unit/view/test_orbit_camera.gd")
const DT: float = 1.0 / 60.0
const SHEETS: Array[StringName] = [&"feed", &"environment", &"inspect"]
## 6D (D-115): the feed button opens the counter, not a sheet. The feed row runs only while 6C's feed sheet
## exists; the counter's fixed region (ux §25.3) is checked in test_hand_feed_world.gd.
const FEED_SHEET_PATH: String = "res://src/ui/sheets/feed_sheet.gd"
## The matrix's three text sizes. The 160 pt minimum band itself is covered in test_orbit_camera.gd,
## because the bands here depend on how the sheets lay out headless.
const TEXTS: Array[float] = [1.0, 1.25, 1.5]

var world: WorldView = null


func after_each() -> void:
	if world != null:
		# Freed now, not queued: a World waiting for the end of the frame still hears Bus.
		world.free()
		world = null
	await super()


func test_qa_p5_2_iphone_se() -> void:
	await _check_device("iphone_se_375x667")


func test_qa_p5_2_iphone_17e() -> void:
	await _check_device("iphone_17e_390x844")


func test_qa_p5_2_iphone_17_pro_max() -> void:
	await _check_device("iphone_17_pro_max_440x956")


## The World goes in first, so it hears UiRoot's first region the way it does in main.tscn.
func _check_device(device: String) -> void:
	var h: float = H.device_size(device).y
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = h
	tree.root.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	await boot("at_peak", device)
	for text: float in TEXTS:
		ui.set_text_scale(text)
		await H.settle(tree, 3)
		_step_rig(0.5)
		var main: Rect2 = ui.jar_region()
		check(main.size.y > 160.0, "%s %d%%: a main region arrived" % [device, roundi(text * 100.0)])
		for id: StringName in SHEETS:
			if id == &"feed" and not ResourceLoader.exists(FEED_SHEET_PATH):
				continue
			var tag: String = "%s %d%% %s" % [device, roundi(text * 100.0), id]
			await tap_action(id)
			if not check(ui.sheets.has_open_sheet() and ui.sheets.current_id() == id, "%s: the sheet opened" % tag):
				continue
			_step_rig(0.5)
			var band: Rect2 = ui.jar_region()
			if band.size.y < 1.0:
				# A full sheet (the feed at the largest text on a small phone): World hides (AC-23.3).
				check(world.covered and not world.visible, "%s: a full sheet hides the jar" % tag)
			else:
				check(band.size.y >= Sheet.JAR_BAND - 0.51, "%s: the band is at least 160 pt (D-062)" % tag)
				check_close(world.rig.frame_shift, 0.5 - band.get_center().y / h, 0.0, 1e-6,
					"%s: the target is centered in the band [%.1f..%.1f]" % [tag, band.position.y, band.end.y])
				var jar: Vector2 = OC.jar_extent_pt(world.rig.camera, h, _cover_points())
				check(jar.x >= band.position.y - 0.5 and jar.y <= band.end.y + 0.5,
					"%s: the jar [%.1f..%.1f] stays inside the band [%.1f..%.1f]" % [tag, jar.x, jar.y,
					band.position.y, band.end.y])
			ui.sheets.close_current()
			await wait(0.4)
			_step_rig(0.5)
			check(world.visible, "%s: the jar shows again after closing" % tag)
			check_close(world.rig.frame_shift, 0.5 - main.get_center().y / h, 0.0, 1e-6,
				"%s: back to the main region after closing" % tag)


func _step_rig(seconds: float) -> void:
	for i: int in int(ceil(seconds / DT)):
		world.rig._process(DT)


## The corners of any visible cover (the lid), as the layout driver measures them.
func _cover_points() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for cover: MeshInstance3D in world.jar.covers.values():
		if cover.is_visible_in_tree():
			var box: AABB = cover.global_transform * cover.get_aabb()
			for k: int in range(8):
				pts.append(box.get_endpoint(k))
	return pts
