extends SceneTree
## The consistency inspection's spoon as the phone draws it (art-direction §24.8, Phase 7). Dev only, never
## part of the game: art/ carries .gdignore, so Godot never imports this file. Run it windowed (the headless
## renderer draws nothing), after an import:
##   Godot --path . -s <absolute path>/art/godot/consistency_capture.gd -- --out=<dir> [--sheet=<png>] [--frame=<png>]
## Real sim states, one per consistency key (spec v1.3 §14): a mature starter fed on the counter (or put in the
## fridge), stepped minute by minute until Inspection.read(..., &"consistency") gives the key wanted, then mapped
## by VisualMapper.from_state(). The real world.tscn, at the iPhone 13 Pro's 1170 x 2532 with the project's 3D
## scale and MSAA, framed into the band the inspect sheet leaves (safe top + 8 down to the sheet's top at 42%,
## ux §10). The game's own path runs the view: World._on_focus_requested(&"top") lifts the lid, moves the
## camera and starts InspectSpoon. Once the spoon runs, the world is frozen and the spoon posed at three
## points of its timeline: mid-lift, full stretch and falling. Each pose renders three times (all, no strand,
## no spoon) so the strand's and the spoon's own pixels are measured from the differences.
## Prints ENV, SPOON, CASE, LID, HANDLE, POSE and WROTE lines (P4 and P5 with the options below); writes a crop
## per pose to --out, and optionally a contact sheet (rows are the cases in CASES order, columns the poses) and
## one whole frame with the sheet's area dimmed. All numbers are Mac estimates.
## --polish draws art's Phase 7 polish asks (art-direction §24.8.4, P-1 to P-4) by changing the spoon's nodes and
## materials at run time and posing it here; src/ is never changed. With --compare=<dir of today's crops> the
## sheet puts today (left) beside the polish (right), one row per case and pose. --only=<case,...> and
## --poses=<pose,...> pick rows. --cap=<m> overrides P-4's bowl cap; --pitch=<deg> is P-5's lower view.

const SIZE: Vector2i = Vector2i(1170, 2532)
const PX_PER_PT: float = 3.0
const SCREEN_PT: Vector2 = Vector2(390.0, 844.0)
const SAFE_TOP_PT: float = 47.0
const BAND_TOP_GAP_PT: float = 8.0
const SHEET_FRAC: float = 0.42
const CAPTURE_TIME: float = 10.0
const CROP: int = 540
const TILE: int = 270
## InspectSpoon's timeline: mid-lift, the top of the lift (full stretch), the strand half fallen.
const POSES: Array[Array] = [[&"midlift", 1.40], [&"stretch", 1.899], [&"falling", 2.075]]
## name, flour, feed hydration %, kept g, flour g, place, the state wanted (&"" = any), the key wanted.
const CASES: Array[Array] = [
	[&"fresh_thick", &"white_bread", 100.0, 50.0, 50.0, &"counter", &"freshly_fed", &"thick_batter"],
	[&"peak_webby", &"white_bread", 100.0, 50.0, 50.0, &"counter", &"at_peak", &"airy_webby"],
	[&"hungry_soupy", &"white_bread", 100.0, 50.0, 50.0, &"counter", &"hungry", &"slack_soupy"],
	[&"fridge_cold", &"white_bread", 100.0, 50.0, 50.0, &"fridge", &"dormant", &"firm_cold"],
	[&"stiff", &"white_bread", 40.0, 50.0, 50.0, &"counter", &"", &"stiff_dough"],
	[&"crumb", &"white_bread", 0.0, 50.0, 100.0, &"counter", &"", &"dry_crumb"],
	[&"loose", &"white_bread", 160.0, 50.0, 50.0, &"counter", &"freshly_fed", &"loose_batter"],
	[&"watery", &"white_bread", 400.0, 50.0, 50.0, &"counter", &"", &"watery"],
	[&"rye_peak", &"rye", 100.0, 50.0, 50.0, &"counter", &"", &"airy_pasty"],
]
const MAX_MINUTES: int = 6 * 24 * 60
## Polish asks. P-2: the bowl's long axis runs along the handle, which joins at the bowl's end; the bowl sits 8 mm
## toward the camera so P-4's cap allows more lift. P-4: the bowl's front edge stays below the shoulder seen from
## the top preset's 50 degrees, so the glass's shoulder never bands it.
const P_BOWL_XZ: Vector2 = Vector2(-0.008, 0.012)
const P_BOWL_HALF: Vector2 = Vector2(0.014, 0.010)
const P_NECK_X: float = 0.012
const SHOULDER_Y_M: float = 0.138
const P_SHOULDER_MARGIN_M: float = 0.002
const P_RIM_ABOVE_M: float = 0.0035
const P_LIFT_MIN_M: float = 0.025
## P-3: one steel for bowl and handle that reads light on a thin cylinder too.
const P_METALLIC: float = 0.6
const P_ROUGHNESS: float = 0.35
## P-1: the strand and the spoonful are the starter (its tint), glossy like its sheen.
const P_CREAM_ROUGHNESS: float = 0.35
const NECK_IN_R_M: float = 0.034

var vp: SubViewport
var world: WorldView
var out_dir: String = ""
var sheet_path: String = ""
var frame_path: String = ""
var sheet: Image
var vp_scale: float = 1.0
var polish: bool = false
var compare_dir: String = ""
var only: PackedStringArray = PackedStringArray()
var pose_only: PackedStringArray = PackedStringArray()
var sheet_row: int = 0
## --cap=<m>: the bowl's highest point in jar space for P-4, in place of the computed one (for sweeps).
var cap_override: float = -1.0
## --pitch=<deg>: P-5's lower view, the top preset's yaw and distance at another pitch, aimed at the strand's middle.
var pitch_override: float = -1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--sheet="):
			sheet_path = a.trim_prefix("--sheet=")
		elif a.begins_with("--frame="):
			frame_path = a.trim_prefix("--frame=")
		elif a == "--polish":
			polish = true
		elif a.begins_with("--compare="):
			compare_dir = a.trim_prefix("--compare=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--pitch="):
			pitch_override = float(a.trim_prefix("--pitch="))
		elif a.begins_with("--cap="):
			cap_override = float(a.trim_prefix("--cap="))
		elif a.begins_with("--poses="):
			pose_only = a.trim_prefix("--poses=").split(",")
	if out_dir.is_empty():
		push_error("consistency_capture: pass --out=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	vp = SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.scaling_3d_scale = float(ProjectSettings.get_setting("rendering/scaling_3d/scale", 1.0))
	vp.msaa_3d = int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)) as Viewport.MSAA
	root.add_child(vp)
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	vp.add_child(world)
	for i: int in range(3):
		await process_frame
	world.apply_look(ViewLook.for_renderer(world.renderer))
	world.set_tier(QualityTier.Tier.B)
	vp_scale = float(SIZE.x) / float(vp.get_visible_rect().size.x)
	# The band the inspect sheet leaves on the 13 Pro (390 x 844 pt): Sheet.band_top() to Sheet.open_top().
	var top: float = SAFE_TOP_PT + BAND_TOP_GAP_PT
	var sheet_top: float = SCREEN_PT.y * (1.0 - SHEET_FRAC)
	world.screen_h_pt = SCREEN_PT.y
	world._on_jar_region_changed(Rect2(Vector2(0.0, top), Vector2(SCREEN_PT.x, sheet_top - top)))
	print("ENV renderer=%s adapter=%s viewport=%s scale3d=%.2f msaa=%d region_pt=%.1f..%.1f (Mac estimate)" % [
		world.renderer, RenderingServer.get_video_adapter_name(), str(SIZE), vp.scaling_3d_scale, vp.msaa_3d,
		top, sheet_top])
	print("SPOON steel=%s cream=%s handle_m=%.3f lean_deg=%.1f strand_r_mm=%.1f..%.1f lift_mm=%.0f" % [
		InspectSpoon.STEEL.to_html(false), InspectSpoon.CREAM.to_html(false), InspectSpoon.HANDLE_M,
		InspectSpoon.HANDLE_LEAN_DEG, InspectSpoon.STRAND_BASE_R_M * 1000.0, InspectSpoon.STRAND_TIP_R_M * 1000.0,
		InspectSpoon.LIFT_M * 1000.0])
	for i: int in range(20):
		await process_frame
	var n_cases: int = CASES.size() if only.is_empty() else only.size()
	var n_poses: int = POSES.size() if pose_only.is_empty() else pose_only.size()
	if not sheet_path.is_empty():
		if compare_dir.is_empty():
			sheet = Image.create(TILE * n_poses, TILE * n_cases, false, Image.FORMAT_RGBA8)
		else:
			sheet = Image.create(TILE * 2, TILE * n_cases * n_poses, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.95, 0.93, 0.89))
	var row: int = 0
	for c: Array in CASES:
		if not only.is_empty() and not only.has(String(c[0])):
			continue
		var found: Dictionary = _find(c)
		if found.is_empty():
			print("CASE %s MISSING: no %s / %s within %d minutes" % [c[0], c[6], c[7], MAX_MINUTES])
			row += 1
			continue
		await _capture_case(found, row)
		row += 1
	if sheet != null:
		sheet.save_png(sheet_path)
		print("WROTE %s %dx%d" % [sheet_path, sheet.get_width(), sheet.get_height()])
	quit(0)


## Steps a fed mature starter until the consistency readout is the key wanted (and the state, if named).
func _find(c: Array) -> Dictionary:
	var s: StarterState = SimFixtures.mature()
	var env: EnvironmentState = EnvironmentState.at_location(c[5] as StringName)
	var kept: float = float(c[3])
	var flour_g: float = float(c[4])
	Sim.feed(s, kept, {c[1]: flour_g}, flour_g * float(c[2]) / 100.0, 0.5, false)
	for i: int in MAX_MINUTES:
		var d: DerivedState = StateDeriver.derive(s, env)
		var r: InspectionReadout = Inspection.read(s, env, &"consistency")
		var key: StringName = r.observations[0] if r.observations.size() > 0 else &""
		if key == c[7] and (c[6] == &"" or d.state == c[6]):
			var v: VisualParams = VisualMapper.from_state(s, env)
			return {"name": c[0], "state": d.state, "phase": d.rise_phase, "key": key, "minutes": i,
				"hyd": s.culture_hydration, "acid": s.acid, "v": v}
		Sim.step(s, env)
	return {}


func _capture_case(f: Dictionary, row: int) -> void:
	var v: VisualParams = f["v"] as VisualParams
	v.time_override = CAPTURE_TIME
	world.set_process(true)
	world.rig.set_process(true)
	world.set_visuals(v)
	world.jar.set_time_override(CAPTURE_TIME)
	# Let any earlier trip end: the lid back on and the camera home.
	var waited: float = 0.0
	while (world.lid.t > 0.0 or world.lid.is_busy()) and waited < 4.0:
		await process_frame
		waited += 1.0 / 60.0
	print("CASE %s state=%s phase=%s key=%s after %d min, culture %.0f%%, acid %.2f, level %.1f mm, rise %.2f, dome %.2f, crumb %.2f, liquid %.2f, crack %.2f, tint %s, cover %s" % [
		f["name"], f["state"], f["phase"], f["key"], f["minutes"], f["hyd"], f["acid"], v.level_m * 1000.0,
		v.rise, v.dome, v.crumb, v.liquid, v.crack, v.tint.to_html(false), v.cover])
	world._on_focus_requested(&"top")
	var t0: int = Time.get_ticks_msec()
	while not world.spoon.active() and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
	if not world.spoon.active():
		print("CASE %s NO SPOON (empty=%s mold=%.2f)" % [f["name"], str(world.empty_jar), world.jar.visuals.mold])
		world._on_focus_released()
		return
	var t1: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 650:
		await process_frame
	world.set_process(false)
	world.rig.set_process(false)
	var sp: InspectSpoon = world.spoon
	if polish:
		_apply_polish(sp, v)
	if pitch_override >= 0.0:
		var pose: OrbitCamera.Pose = world.rig.focus_pose(&"top")
		world.rig.set_pose(pose.yaw, pitch_override, world.rig.home_distance() / pose.zoom,
			Vector3(0.0, sp.top_y + InspectSpoon.LIFT_M * 0.5, 0.0))
		print("P5 pitch=%.0f distance=%.3f m target_y=%.1f mm" % [pitch_override, world.rig.home_distance() / pose.zoom,
			(sp.top_y + InspectSpoon.LIFT_M * 0.5) * 1000.0])
	print("LID t=%.2f off=%s lid_pos=%s spoon_t=%.2f top_y=%.1f mm" % [world.lid.t, str(world.lid.is_off()),
		str(_lid_pos()), sp.t, (sp.top_y - sp.floor_y) * 1000.0])
	var col: int = 0
	for p: Array in POSES:
		if not pose_only.is_empty() and not pose_only.has(String(p[0])):
			continue
		var x: float = float(p[1])
		sp.visible = true
		sp.t = x
		if polish:
			_pose_polish(sp, x)
		else:
			sp._pose(x)
		var cam: Camera3D = world.rig.camera
		var base_w: Vector3 = sp.to_global(Vector3(InspectSpoon.BOWL_XZ.x, sp.top_y, InspectSpoon.BOWL_XZ.y))
		var mid_w: Vector3 = sp.to_global(Vector3(InspectSpoon.BOWL_XZ.x, sp.top_y + InspectSpoon.LIFT_M * 0.5,
			InspectSpoon.BOWL_XZ.y))
		var img_all: Image = await _draw()
		var had_strand: bool = sp.strand.visible
		sp.strand.visible = false
		var img_spoon: Image = await _draw()
		sp.strand.visible = had_strand
		sp.visible = false
		var img_none: Image = await _draw()
		sp.visible = true
		var base_px: Vector2 = cam.unproject_position(base_w) * vp_scale
		var mid_px: Vector2 = cam.unproject_position(mid_w) * vp_scale
		var px_mm: float = cam.unproject_position(base_w).distance_to(
			cam.unproject_position(base_w + cam.global_basis.x * 0.010)) * vp_scale / 10.0
		var r := Rect2i(Vector2i(int(mid_px.x) - CROP / 2, int(mid_px.y) - CROP / 2), Vector2i(CROP, CROP))
		r = r.intersection(Rect2i(Vector2i.ZERO, SIZE))
		var strand_m: Dictionary = _mask_stats(img_all, img_spoon, r)
		var spoon_m: Dictionary = _mask_stats(img_spoon, img_none, r)
		var surf: Color = _mean_box(img_none, Rect2i(Vector2i(int(base_px.x) - 20, int(base_px.y) - 6), Vector2i(40, 12)))
		var reserved: float = _reserved_share(img_all, r)
		# The handle 30 mm up from its lower end, and where its axis meets the rim's height (jar space).
		var h_lo: Vector3 = sp.handle.to_global(Vector3(0.0, -InspectSpoon.HANDLE_M * 0.5 + 0.030, 0.0))
		var h_px: Vector2 = cam.unproject_position(h_lo) * vp_scale
		var handle_c: Color = _mean_box(img_spoon, Rect2i(Vector2i(int(h_px.x) - 3, int(h_px.y) - 3), Vector2i(6, 6)))
		var a_j: Vector3 = sp.spoon.transform * (sp.handle.transform * Vector3(0.0, -InspectSpoon.HANDLE_M * 0.5, 0.0))
		var b_j: Vector3 = sp.spoon.transform * (sp.handle.transform * Vector3(0.0, InspectSpoon.HANDLE_M * 0.5, 0.0))
		var k_rim: float = (JarGeometry.HEIGHT_M - a_j.y) / maxf(b_j.y - a_j.y, 1e-6)
		var at_rim: Vector3 = a_j.lerp(b_j, k_rim)
		print("HANDLE %s %s color=%s luma=%.2f; axis at the rim %.1f mm from the jar axis (+%.1f mm radius, neck inside %.1f)" % [
			f["name"], p[0], handle_c.to_html(false), handle_c.get_luminance(),
			Vector2(at_rim.x, at_rim.z).length() * 1000.0, 2.4, NECK_IN_R_M * 1000.0])
		print("POSE %s %s strand_len=%.1f mm strand=%s spoon=%s surface=%s %.2f px/mm (%.2f pt/mm on the 13 Pro) reserved=%.3f%%" % [
			f["name"], p[0], sp.strand_length() * 1000.0, _fmt(strand_m), _fmt(spoon_m), surf.to_html(false),
			px_mm, px_mm / PX_PER_PT, reserved * 100.0])
		var crop: Image = img_all.get_region(r)
		var tag: String = "_polish" if polish else ""
		crop.save_png("%s/cs_%s_%s%s.png" % [out_dir, f["name"], p[0], tag])
		if sheet != null and compare_dir.is_empty():
			sheet.blit_rect(_tile(crop), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)), Vector2i(col * TILE, row * TILE))
		elif sheet != null:
			var today: Image = Image.load_from_file("%s/cs_%s_%s.png" % [compare_dir, f["name"], p[0]])
			if today != null:
				sheet.blit_rect(_tile(today), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)), Vector2i(0, sheet_row * TILE))
			sheet.blit_rect(_tile(crop), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)), Vector2i(TILE, sheet_row * TILE))
			sheet_row += 1
		if not frame_path.is_empty() and f["name"] == &"peak_webby" and p[0] == &"stretch":
			_save_frame(img_all)
		col += 1
	world.set_process(true)
	world.rig.set_process(true)
	world._on_focus_released()
	var t2: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 1600:
		await process_frame


func _tile(img: Image) -> Image:
	var t: Image = img.duplicate() as Image
	t.convert(Image.FORMAT_RGBA8)
	t.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
	return t


## P-1 to P-3 on the live spoon (see the constants). start() set the cream already, so this runs after it.
func _apply_polish(sp: InspectSpoon, v: VisualParams) -> void:
	sp._cream.albedo_color = v.tint
	sp._cream.roughness = P_CREAM_ROUGHNESS
	sp._cream.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	var steel: StandardMaterial3D = (sp.bowl.mesh as SphereMesh).material as StandardMaterial3D
	steel.metallic = P_METALLIC
	steel.roughness = P_ROUGHNESS
	sp.bowl.scale = Vector3(P_BOWL_HALF.x / 0.010, 1.0, P_BOWL_HALF.y / 0.010)
	sp.spoonful.scale = Vector3(1.35 * P_BOWL_HALF.x / 0.014, 1.0, P_BOWL_HALF.y / 0.010)
	sp.handle.position = sp.handle.basis * Vector3(0.0, InspectSpoon.HANDLE_M * 0.5, 0.0) + Vector3(P_NECK_X, 0.002, 0.0)


## P-4: InspectSpoon.shape_at() scaled so the sight line from the bowl's front rim to the camera meets the glass
## below the shoulder (with a margin), and P-2's place. The perspective camera sees the bowl at about 55 degrees,
## steeper than the preset's 50, so the cap is solved from the camera's real position.
func _pose_polish(sp: InspectSpoon, x: float) -> void:
	var front_z: float = P_BOWL_XZ.y + P_BOWL_HALF.y
	var cam_l: Vector3 = sp.to_local(world.rig.camera.global_position)
	var cap_y: float = 0.11
	for i: int in range(3):
		var rim_y: float = cap_y + P_RIM_ABOVE_M
		var slope: float = (cam_l.y - rim_y) / maxf(cam_l.z - front_z, 0.001)
		cap_y = SHOULDER_Y_M - P_SHOULDER_MARGIN_M - (JarGeometry.INNER_RADIUS_M - front_z) * slope - P_RIM_ABOVE_M
	if cap_override > 0.0:
		cap_y = cap_override
	var lift: float = clampf(cap_y - sp.top_y, P_LIFT_MIN_M, InspectSpoon.LIFT_M)
	var k: float = lift / InspectSpoon.LIFT_M
	var s: Vector2 = sp.shape_at(x)
	var h: float = s.x * k if s.x > 0.0 else s.x
	var reach: float = s.y * k
	sp.spoon.position = Vector3(P_BOWL_XZ.x, sp.top_y + h, P_BOWL_XZ.y)
	sp.strand.visible = reach > 0.0005
	if sp.strand.visible:
		var r: float = InspectSpoon.STRAND_BASE_R_M * lerpf(1.0, 0.6, clampf(reach / lift, 0.0, 1.0))
		sp.strand.scale = Vector3(r, reach, r)
		sp.strand.position = Vector3(P_BOWL_XZ.x, sp.top_y + reach * 0.5, P_BOWL_XZ.y)
	print("P4 cap_y=%.1f mm lift=%.1f mm (top %.1f mm, jar space)" % [cap_y * 1000.0, lift * 1000.0, sp.top_y * 1000.0])


func _lid_pos() -> Vector3:
	var n: Node3D = world.get_node_or_null(^"Jar/Model/Jar_Lid_Screw") as Node3D
	if n == null:
		for c: Node in (world.get_node(^"Jar/Model") as Node3D).get_children():
			if String(c.name).begins_with("Jar_Lid") and (c as Node3D).visible:
				n = c as Node3D
	return n.global_position if n != null else Vector3.INF


## Two process frames first: Godot 4 sends changed transforms to the RenderingServer when the tree flushes
## them in a frame, so a draw right after _pose() showed an older pose (seen in the first run). The world and
## the rig are frozen, so the frames move nothing. Then a direct draw: macOS skips the frame loop's draws
## while the window is hidden, so never wait on one.
func _draw() -> Image:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Pixels that differ between two renders inside `r`: count, height and median row width (px), mean
## color (sRGB) and the luma range of `a`'s pixels there.
func _mask_stats(a: Image, b: Image, r: Rect2i) -> Dictionary:
	var da: PackedByteArray = a.get_data()
	var db: PackedByteArray = b.get_data()
	var w: int = a.get_width()
	var n: int = 0
	var sum: Vector3 = Vector3.ZERO
	var lmin: float = 1.0
	var lmax: float = 0.0
	var y0: int = -1
	var y1: int = -1
	var cen: Vector2 = Vector2.ZERO
	var widths: Array[int] = []
	for y: int in range(r.position.y, r.end.y):
		var row_n: int = 0
		for x: int in range(r.position.x, r.end.x):
			var i: int = (y * w + x) * 4
			var d: int = absi(da[i] - db[i]) + absi(da[i + 1] - db[i + 1]) + absi(da[i + 2] - db[i + 2])
			if d <= 12:
				continue
			row_n += 1
			cen += Vector2(x, y)
			var c := Vector3(da[i], da[i + 1], da[i + 2]) / 255.0
			sum += c
			var l: float = 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
			lmin = minf(lmin, l)
			lmax = maxf(lmax, l)
		if row_n > 0:
			n += row_n
			widths.append(row_n)
			if y0 < 0:
				y0 = y
			y1 = y
	if n == 0:
		return {"n": 0}
	var mid: Array[int] = widths.slice(int(widths.size() * 0.2), maxi(int(widths.size() * 0.8), 1))
	mid.sort()
	var m: Vector3 = sum / float(n)
	return {"n": n, "h": y1 - y0 + 1, "c": cen / float(n), "w": mid[mid.size() / 2] if mid.size() > 0 else 0,
		"mean": Color(m.x, m.y, m.z), "lmin": lmin, "lmax": lmax}


func _fmt(m: Dictionary) -> String:
	if int(m.get("n", 0)) == 0:
		return "none"
	return "%dpx at %s h%dpx(%.0fpt) w%dpx(%.1fpt) %s luma %.2f..%.2f" % [m["n"], str((m["c"] as Vector2).round()), m["h"], float(m["h"]) / PX_PER_PT,
		m["w"], float(m["w"]) / PX_PER_PT, (m["mean"] as Color).to_html(false), m["lmin"], m["lmax"]]


func _mean_box(img: Image, r: Rect2i) -> Color:
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var sum: Vector3 = Vector3.ZERO
	var n: int = 0
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var c: Color = img.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b)
			n += 1
	if n == 0:
		return Color.BLACK
	var m: Vector3 = sum / float(n)
	return Color(m.x, m.y, m.z)


## §2.3's reserved range, as build_places.py measures it: red is the top channel, saturation over 50%, hue
## under 25 or over 330 degrees, and not near black.
func _reserved_share(img: Image, r: Rect2i) -> float:
	var data: PackedByteArray = img.get_data()
	var w: int = img.get_width()
	var hit: int = 0
	var n: int = 0
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var i: int = (y * w + x) * 4
			var cr: float = data[i] / 255.0
			var cg: float = data[i + 1] / 255.0
			var cb: float = data[i + 2] / 255.0
			n += 1
			var mx: float = maxf(cr, maxf(cg, cb))
			var mn: float = minf(cr, minf(cg, cb))
			if mx < 0.08 or mx != cr or mx - mn <= 0.0:
				continue
			if (mx - mn) / mx <= 0.5:
				continue
			var hue: float = fposmod(60.0 * (cg - cb) / (mx - mn), 360.0)
			if hue < 25.0 or hue > 330.0:
				hit += 1
	return float(hit) / float(maxi(n, 1))


## The whole frame at 1 px per pt, with the inspect sheet's area dimmed so the band reads.
func _save_frame(img: Image) -> void:
	var f: Image = img.duplicate() as Image
	f.resize(int(SCREEN_PT.x), int(SCREEN_PT.y), Image.INTERPOLATE_LANCZOS)
	var sheet_top: int = int(SCREEN_PT.y * (1.0 - SHEET_FRAC))
	for y: int in range(sheet_top, f.get_height()):
		for x: int in range(f.get_width()):
			var c: Color = f.get_pixel(x, y)
			f.set_pixel(x, y, c.lerp(Color(0.97, 0.95, 0.91), 0.82))
	f.save_png(frame_path)
	print("WROTE %s %dx%d (sheet area dimmed from %d pt)" % [frame_path, f.get_width(), f.get_height(), sheet_top])
