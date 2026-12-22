extends SceneTree
## The 6D counter view's layout check (art-direction §24.6, ux §25). Dev only, never part of the game:
## art/ carries .gdignore, so Godot never imports this file. Run it windowed:
##   Godot --path . -s <absolute path>/art/godot/layout_check.gd -- --out=<dir> [--frac=0.40] [--min-pt=0] [--fit=t2]
##     [--yaw=-12] [--pitch=30] [--top-se=156] [--top-pm=198]
## It loads assets/3d/jar_v0.glb and assets/3d/kitchen_props.glb straight from disk (no import needed), puts
## the jar on the scale and the screw lid at Spot_Lid_Feed, and frames the counter view the way ux §25 asks:
## the jar on its scale at --frac of the free region's height (but at least --min-pt tall), centered in it,
## through the orbit camera's off-axis frustum (33.4 degrees, KEEP_HEIGHT). The free regions are T3's built ones
## (ux §25.3 at 8dff08b, QA-P6-46); --top-se and --top-pm move their tops. The default fit uses the jar's and the
## scale's mesh points; --fit=t2 fits them the way HandFeedView.counter_pose does (T2's 0d2fdd6: a 12-gon jar
## and the scale's box), which frames the jar about 1.5% smaller. It renders flat ID colors, no anti-aliasing,
## at 2 px per pt on the SE and the 17 Pro Max, then measures every touchable prop:
## - its visible rect plus 8 pt on each side: at least 60 x 60 pt and inside the free region
## - its own area: the part of that rect not under the jar or another touchable's rect, at least 60 x 60 pt
## - its gap to the jar's outline, at least 12 pt (the glass wins presses, QA-P6-23)
## and the scale's display (fully visible), Spot_Pour_Bowl (the pour lands in sight, in the bowl), the region's
## top 24 pt (free of the jar and every prop, rule 6) and, on the Pro Max, the first bag and the jug below the
## region's top third (rule 7, reach). It also prints the highest prop pixel against the bottom of the tallest
## live plate (5 lines, 168 pt, ux §25.7), which must stay above every prop.
## Prints RECT and RESULT lines and writes layout_<phone>.png with the rects drawn on the ID image.

const SS: int = 2
const FOV: float = 33.4
const NEAR: float = 0.05
const PAD: float = 8.0
const MIN_SIDE: float = 60.0
const JAR_CLEAR: float = 12.0
const TOP_FREE: float = 24.0
const REACH: Array[String] = ["Prop_Flour_Bag_white_bread", "Prop_Water_Jug"]
const ON_SCALE: Vector3 = Vector3(0.0, 0.020, 0.0)
## The built free regions and the 5-line plate's bottom (ux §25.3 and §25.7 at 8dff08b). ux's estimates were
## tops 125 and 167 (382 and 595 pt).
var PHONES: Array[Dictionary] = [
	{"name": "se", "w": 375, "h": 667, "top": 156.0, "bottom": 507.0, "plate_end": 196.0},
	{"name": "promax", "w": 440, "h": 956, "top": 198.0, "bottom": 762.0, "plate_end": 238.0},
]
## T2's counter_pose points (HandFeedView, JarGeometry): the jar's outer radius and height, the scale's height
## and half its footprint.
const T2_JAR_R: float = 0.042
const T2_JAR_H: float = 0.170
const T2_SCALE_H: float = 0.020
const T2_SCALE_HALF: Vector2 = Vector2(0.07, 0.06)
const TOUCH: Array[String] = ["Prop_Flour_Bag_white_bread", "Prop_Flour_Bag_whole_wheat", "Prop_Flour_Bag_rye",
	"Prop_Flour_Bag_spelt", "Prop_Water_Jug", "Prop_Spoon", "Lid"]
## Flat ID colors (sRGB, channels 0, 0.5 or 1 so they decode by rounding).
const IDS: Dictionary[String, Color] = {
	"Jar": Color(0.5, 0.5, 0.5), "Prop_Scale": Color(0.0, 0.0, 1.0), "Prop_Discard_Bowl": Color(0.0, 0.5, 0.0),
	"Display": Color(1.0, 1.0, 1.0), "Prop_Flour_Bag_white_bread": Color(1.0, 0.0, 0.0),
	"Prop_Flour_Bag_whole_wheat": Color(1.0, 0.5, 0.0), "Prop_Flour_Bag_rye": Color(0.5, 0.0, 0.0),
	"Prop_Flour_Bag_spelt": Color(1.0, 0.0, 1.0), "Prop_Water_Jug": Color(0.0, 1.0, 1.0),
	"Prop_Spoon": Color(1.0, 1.0, 0.0), "Lid": Color(0.0, 1.0, 0.0),
}

var out_dir: String = ""
var frac: float = 0.40
var yaw: float = -12.0
var pitch: float = 30.0
var ok_all: bool = true
var min_pt: float = 0.0
var fit_t2: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--frac="):
			frac = float(a.trim_prefix("--frac="))
		elif a.begins_with("--yaw="):
			yaw = float(a.trim_prefix("--yaw="))
		elif a.begins_with("--pitch="):
			pitch = float(a.trim_prefix("--pitch="))
		elif a.begins_with("--min-pt="):
			min_pt = float(a.trim_prefix("--min-pt="))
		elif a == "--fit=t2":
			fit_t2 = true
		elif a.begins_with("--top-se="):
			PHONES[0]["top"] = float(a.trim_prefix("--top-se="))
		elif a.begins_with("--top-pm="):
			PHONES[1]["top"] = float(a.trim_prefix("--top-pm="))
	if out_dir.is_empty():
		push_error("layout_check: pass --out=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	for ph: Dictionary in PHONES:
		await _phone(ph)
	print("LAYOUT %s (frac %.2f, min %.0f pt, fit %s, yaw %.0f, pitch %.0f, tops %.0f and %.0f)" % ["PASS" if ok_all
		else "FAIL", frac, min_pt, "t2" if fit_t2 else "mesh", yaw, pitch, PHONES[0]["top"], PHONES[1]["top"]])
	quit(0 if ok_all else 1)


func _load(res_path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err: Error = doc.append_from_file(ProjectSettings.globalize_path(res_path), st)
	if err != OK:
		push_error("layout_check: cannot load %s (%d)" % [res_path, err])
	return doc.generate_scene(st) as Node3D


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _tag(n: Node, id: String) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = _flat(IDS[id])
	for c: Node in n.get_children():
		_tag(c, id)


func _points(mi: MeshInstance3D, step: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var f: PackedVector3Array = mi.mesh.get_faces()
	var xf: Transform3D = mi.global_transform
	for i: int in range(0, f.size(), step):
		out.append(xf * f[i])
	return out


func _phone(ph: Dictionary) -> void:
	var W: int = int(ph["w"])
	var H: int = int(ph["h"])
	var top: float = float(ph["top"])
	var bottom: float = float(ph["bottom"])
	var vp := SubViewport.new()
	vp.size = Vector2i(W * SS, H * SS)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = false
	vp.scaling_3d_scale = 1.0
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var jar: Node3D = _load("res://assets/3d/jar_v0.glb")
	vp.add_child(jar)
	jar.position = ON_SCALE
	var lid_src: Node3D = _load("res://assets/3d/jar_v0.glb")
	vp.add_child(lid_src)
	var props: Node3D = _load("res://assets/3d/kitchen_props.glb")
	vp.add_child(props)
	for n: Node in jar.find_children("*", "MeshInstance3D", true, false):
		var keep: bool = n.name in [&"Jar_Glass", &"Rubber_Band", &"Starter_Body"]
		(n as Node3D).visible = keep
		if keep:
			_tag(n, "Jar")
	var feed: Node3D = props.find_child("Spot_Lid_Feed", true, false) as Node3D
	for n: Node in lid_src.find_children("*", "MeshInstance3D", true, false):
		var is_lid: bool = n.name == &"Jar_Lid_Loose"
		(n as Node3D).visible = is_lid
		if is_lid:
			_tag(n, "Lid")
			(n as Node3D).position = feed.position if feed != null else Vector3(0.0, 0.011, 0.12)
	for n: Node in props.find_children("*", "MeshInstance3D", true, false):
		var id: String = String(n.name)
		if id == "Prop_Discard_Fill":
			id = "Prop_Discard_Bowl"
		if IDS.has(id):
			_tag(n, id)
		else:
			push_error("layout_check: no ID for %s" % id)
	# The display glass as its own ID, a hair above the glass (Spot_Scale_Display, the label's rotation).
	var disp_spot: Node3D = props.find_child("Spot_Scale_Display", true, false) as Node3D
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.044, 0.016)
	quad.mesh = qm
	quad.material_override = _flat(IDS["Display"])
	vp.add_child(quad)
	quad.position = disp_spot.position + Vector3(0.0, 0.0004, 0.0)
	quad.rotation_degrees = Vector3(-90.0, -12.0, 0.0)

	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.near = NEAR
	cam.far = 20.0
	cam.size = 2.0 * NEAR * tan(deg_to_rad(FOV) * 0.5)
	var center: float = (top + bottom) * 0.5
	cam.frustum_offset = Vector2(0.0, -(0.5 - center / float(H)) * cam.size)
	vp.add_child(cam)
	cam.current = true
	await process_frame

	# Fit the jar on its scale to frac of the region, centered in it.
	var pts := PackedVector3Array()
	for n: Node in jar.find_children("*", "MeshInstance3D", true, false):
		if (n as Node3D).visible:
			pts.append_array(_points(n as MeshInstance3D, 3))
	pts.append_array(_points(props.find_child("Prop_Scale", true, false) as MeshInstance3D, 3))
	var f: float = maxf(frac, min_pt / (bottom - top))
	var want: float = f * (bottom - top)
	var dist: float = 1.4
	var target := Vector3(0.0, 0.10, 0.0)
	var span := Vector2.ZERO
	for it: int in range(12):
		_aim(cam, target, dist)
		span = _span(cam, pts)
		var ext: float = span.y - span.x
		var mid: float = (span.x + span.y) * 0.5
		var m_per_pt: float = dist * 2.0 * tan(deg_to_rad(FOV) * 0.5) / float(H)
		target.y -= (mid - center) * m_per_pt / cos(deg_to_rad(pitch))
		dist *= ext / want
	if fit_t2:
		var tp: Array = _t2_pose((bottom - top) / float(H), f)
		dist = tp[0]
		target = tp[1]
	_aim(cam, target, dist)
	span = _span(cam, pts)
	var pt_per_m: float = float(H) / (dist * 2.0 * tan(deg_to_rad(FOV) * 0.5))
	print("FRAME %s region y %.0f..%.0f (%.0f pt), asked %.1f%% (%.1f pt), fit %s" % [ph["name"], top, bottom,
		bottom - top, 100.0 * f, want, "t2" if fit_t2 else "mesh"])
	print("VIEW %s %dx%d pt: distance %.3f m, target y %.4f, jar on scale %.1f..%.1f pt (%.1f%% of the region), %.0f pt per m at the jar"
		% [ph["name"], W, H, dist, target.y, span.x, span.y, 100.0 * (span.y - span.x) / (bottom - top), pt_per_m])

	for i: int in range(6):
		await process_frame
	# A direct draw: macOS skips the frame loop's draws while the window is hidden, so never wait on one.
	RenderingServer.force_draw(false)
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	_measure(ph, img, cam, props)
	vp.queue_free()
	await process_frame


func _aim(cam: Camera3D, target: Vector3, dist: float) -> void:
	var y: float = deg_to_rad(yaw)
	var p: float = deg_to_rad(pitch)
	var dir := Vector3(cos(p) * sin(y), sin(p), cos(p) * cos(y))
	cam.look_at_from_position(target + dir * dist, target, Vector3.UP)


## Top and bottom (pt) of the points on screen.
func _span(cam: Camera3D, pts: PackedVector3Array) -> Vector2:
	var lo: float = 1e9
	var hi: float = -1e9
	for q: Vector3 in pts:
		var s: Vector2 = cam.unproject_position(q) / float(SS)
		lo = minf(lo, s.y)
		hi = maxf(hi, s.y)
	return Vector2(lo, hi)


func _measure(ph: Dictionary, img: Image, cam: Camera3D, props: Node3D) -> void:
	var W: int = img.get_width()
	var H: int = img.get_height()
	var Wpt: int = int(ph["w"])
	var Hpt: int = int(ph["h"])
	var names: Array[String] = []
	var lut: Dictionary[int, int] = {}
	for id: String in IDS:
		var c: Color = IDS[id]
		lut[roundi(c.r * 2.0) * 9 + roundi(c.g * 2.0) * 3 + roundi(c.b * 2.0)] = names.size()
		names.append(id)
	var n_ids: int = names.size()
	var count := PackedInt32Array()
	count.resize(n_ids)
	var box: Array[Rect2i] = []
	box.resize(n_ids)
	var row_lo: Array[PackedInt32Array] = []
	var row_hi: Array[PackedInt32Array] = []
	for k: int in range(n_ids):
		var a := PackedInt32Array()
		a.resize(H)
		a.fill(1 << 30)
		var b := PackedInt32Array()
		b.resize(H)
		b.fill(-1)
		row_lo.append(a)
		row_hi.append(b)
	var jar_k: int = names.find("Jar")
	var jar_cell := PackedByteArray()
	jar_cell.resize(Wpt * Hpt)
	var ids := PackedInt32Array()
	ids.resize(W * H)
	var data: PackedByteArray = img.get_data()
	var mins := PackedInt32Array([1 << 30, 1 << 30, -1, -1])
	var bx0 := PackedInt32Array()
	var by0 := PackedInt32Array()
	var bx1 := PackedInt32Array()
	var by1 := PackedInt32Array()
	for arr: PackedInt32Array in [bx0, by0]:
		arr.resize(n_ids)
		arr.fill(1 << 30)
	for arr: PackedInt32Array in [bx1, by1]:
		arr.resize(n_ids)
		arr.fill(-1)
	for y: int in range(H):
		var lo_row: int = y * W
		for x: int in range(W):
			var i: int = (lo_row + x) * 3
			var r: int = data[i]
			var g: int = data[i + 1]
			var b: int = data[i + 2]
			if r + g + b < 40:
				ids[lo_row + x] = -1
				continue
			var key: int = ((r + 64) / 128) * 9 + ((g + 64) / 128) * 3 + ((b + 64) / 128)
			var k: int = lut.get(key, -1)
			ids[lo_row + x] = k
			if k < 0:
				continue
			count[k] += 1
			if x < bx0[k]:
				bx0[k] = x
			if x > bx1[k]:
				bx1[k] = x
			if y < by0[k]:
				by0[k] = y
			if y > by1[k]:
				by1[k] = y
			if x < row_lo[k][y]:
				row_lo[k][y] = x
			if x > row_hi[k][y]:
				row_hi[k][y] = x
			if k == jar_k:
				jar_cell[(y / SS) * Wpt + x / SS] = 1
	var top: float = float(ph["top"])
	var bottom: float = float(ph["bottom"])
	var rects: Dictionary[String, Rect2] = {}
	for t: String in TOUCH:
		var k: int = names.find(t)
		if count[k] == 0:
			continue
		var r := Rect2(float(bx0[k]) / SS, float(by0[k]) / SS, float(bx1[k] - bx0[k] + 1) / SS,
			float(by1[k] - by0[k] + 1) / SS)
		rects[t] = r.grow(PAD)
	var ok: bool = true
	var jr := Rect2(float(bx0[jar_k]) / SS, float(by0[jar_k]) / SS, float(bx1[jar_k] - bx0[jar_k] + 1) / SS,
		float(by1[jar_k] - by0[jar_k] + 1) / SS)
	print("JAR %s outline x %.1f..%.1f, y %.1f..%.1f pt" % [ph["name"], jr.position.x, jr.end.x, jr.position.y, jr.end.y])
	for t: String in TOUCH:
		var k: int = names.find(t)
		if not rects.has(t):
			print("RECT %s %-27s NOT VISIBLE" % [ph["name"], t])
			ok = false
			continue
		var pr: Rect2 = rects[t]
		var inside: bool = pr.position.x >= 0.0 and pr.end.x <= float(Wpt) and pr.position.y >= top and pr.end.y <= bottom
		# Own area, in 1 pt cells: in this rect, not on the jar, not in another touchable's rect.
		var own: int = 0
		for cy: int in range(maxi(0, int(pr.position.y)), mini(Hpt, int(ceil(pr.end.y)))):
			for cx: int in range(maxi(0, int(pr.position.x)), mini(Wpt, int(ceil(pr.end.x)))):
				if jar_cell[cy * Wpt + cx] == 1:
					continue
				var p := Vector2(cx + 0.5, cy + 0.5)
				var shared: bool = false
				for o: String in rects:
					if o != t and rects[o].has_point(p):
						shared = true
						break
				if not shared:
					own += 1
		# Gap to the jar's outline (pt), from both pixel sets row by row.
		var gap: float = _row_gap(row_lo[k], row_hi[k], row_lo[jar_k], row_hi[jar_k], 40 * SS) / float(SS)
		var vis: float = float(count[k]) / float(SS * SS)
		var good: bool = inside and pr.size.x >= MIN_SIDE and pr.size.y >= MIN_SIDE and own >= int(MIN_SIDE * MIN_SIDE) and gap >= JAR_CLEAR
		ok = ok and good
		print("RECT %s %-27s visible x %.1f y %.1f w %.1f h %.1f pt (%.0f pt2 of pixels); +8 pt: %.0f x %.0f, in region %s, own %d pt2, jar gap %s pt -> %s"
			% [ph["name"], t, pr.position.x + PAD, pr.position.y + PAD, pr.size.x - 2 * PAD, pr.size.y - 2 * PAD, vis,
			pr.size.x, pr.size.y, str(inside), own, ("%.1f" % gap) if gap < 40.0 else ">40", "ok" if good else "FAIL"])
	# The scale's display: every pixel of the glass quad on screen.
	var dk: int = names.find("Display")
	var disp: Node3D = props.find_child("Spot_Scale_Display", true, false) as Node3D
	var corners: Array[Vector2] = []
	var b := Basis.from_euler(Vector3(deg_to_rad(-90.0), deg_to_rad(-12.0), 0.0), EULER_ORDER_YXZ)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q: Vector3 = disp.position + Vector3(0.0, 0.0004, 0.0) + b * Vector3(s.x * 0.022, s.y * 0.008, 0.0)
		corners.append(cam.unproject_position(q))
	var area: float = 0.0
	for i: int in range(4):
		area += corners[i].x * corners[(i + 1) % 4].y - corners[(i + 1) % 4].x * corners[i].y
	area = absf(area) * 0.5
	var disp_share: float = float(count[dk]) / maxf(area, 1.0)
	var disp_ok: bool = disp_share > 0.93
	ok = ok and disp_ok
	print("DISPLAY %s %.0f of %.0f px visible (%.0f%%) -> %s" % [ph["name"], float(count[dk]), area, 100.0 * disp_share,
		"ok" if disp_ok else "FAIL"])
	# Where the jar's pour lands: Spot_Pour_Bowl on screen, and what's drawn there.
	var pour: Node3D = props.find_child("Spot_Pour_Bowl", true, false) as Node3D
	var ps: Vector2 = cam.unproject_position(pour.position)
	var pk: int = ids[clampi(int(ps.y), 0, H - 1) * W + clampi(int(ps.x), 0, W - 1)]
	var pour_ok: bool = pk >= 0 and names[pk] == "Prop_Discard_Bowl" and ps.y / SS >= top and ps.y / SS <= bottom and ps.x >= 0.0
	ok = ok and pour_ok
	print("POUR %s Spot_Pour_Bowl at (%.1f, %.1f) pt shows %s -> %s" % [ph["name"], ps.x / SS, ps.y / SS,
		names[pk] if pk >= 0 else "nothing", "ok" if pour_ok else "FAIL"])
	# Rule 6: the region's top 24 pt holds nothing (the bowl may crop at the sides, never at the top).
	var highest: float = 1e9
	var high_id: String = ""
	for k: int in range(n_ids):
		if count[k] > 0 and names[k] != "Display" and float(by0[k]) / SS < highest:
			highest = float(by0[k]) / SS
			high_id = names[k]
	var top_ok: bool = highest >= top + TOP_FREE
	ok = ok and top_ok
	print("TOP %s highest pixel y %.1f pt (%s), region top %.0f + %.0f -> %s" % [ph["name"], highest, high_id, top,
		TOP_FREE, "ok" if top_ok else "FAIL"])
	# ux §25.7: the tallest live plate (5 lines) ends above every prop.
	var plate_end: float = float(ph["plate_end"])
	var plate_ok: bool = highest > plate_end
	ok = ok and plate_ok
	print("PLATE %s highest pixel y %.1f pt, the 5-line plate ends %.0f (%.1f pt clear) -> %s" % [ph["name"], highest,
		plate_end, highest - plate_end, "ok" if plate_ok else "FAIL"])
	# Rule 7: on the Pro Max, the first bag and the jug sit below the region's top third.
	if ph["name"] == "promax":
		var third: float = top + (bottom - top) / 3.0
		for t: String in REACH:
			var k: int = names.find(t)
			var cy: float = 0.5 * float(by0[k] + by1[k]) / SS
			var reach_ok: bool = float(by0[k]) / SS >= third
			ok = ok and reach_ok
			print("REACH %s %-27s visible y %.1f..%.1f pt, top third ends %.0f -> %s" % [ph["name"], t,
				float(by0[k]) / SS, float(by1[k]) / SS, third, "ok" if reach_ok else "FAIL"])
	print("RESULT %s %s" % [ph["name"], "PASS" if ok else "FAIL"])
	ok_all = ok_all and ok
	# The picture: the ID image, the free region's edges, each touchable's rect plus 8 pt.
	for y: int in [int(top) * SS, int(bottom) * SS]:
		img.fill_rect(Rect2i(0, clampi(y, 0, H - 2), W, 2), Color(0.35, 0.35, 0.35))
	for t: String in rects:
		var r := Rect2i(Vector2i(rects[t].position * SS), Vector2i(rects[t].size * SS))
		for e: Rect2i in [Rect2i(r.position.x, r.position.y, r.size.x, 2), Rect2i(r.position.x, r.end.y - 2, r.size.x, 2),
				Rect2i(r.position.x, r.position.y, 2, r.size.y), Rect2i(r.end.x - 2, r.position.y, 2, r.size.y)]:
			var c: Rect2i = e.intersection(Rect2i(0, 0, W, H))
			if c.has_area():
				img.fill_rect(c, Color.WHITE)
	var path: String = "%s/layout_%s.png" % [out_dir, ph["name"]]
	img.save_png(path)
	print("WROTE %s" % path)


## The smallest distance (px) between two row-interval shapes, looking `reach` rows up and down.
func _row_gap(alo: PackedInt32Array, ahi: PackedInt32Array, blo: PackedInt32Array, bhi: PackedInt32Array, reach: int) -> float:
	var best: float = float(reach)
	var n: int = alo.size()
	for y: int in range(n):
		if ahi[y] < 0:
			continue
		for dy: int in range(-reach, reach + 1):
			var y2: int = y + dy
			if y2 < 0 or y2 >= n or bhi[y2] < 0:
				continue
			var dx: int = maxi(0, maxi(blo[y2] - ahi[y], alo[y] - bhi[y2]))
			var d: float = sqrt(float(dx * dx + dy * dy))
			if d < best:
				best = d
	return best


## HandFeedView.counter_pose (T2, 0d2fdd6) in closed form: the jar and the scale centered on the optical axis
## (the frustum offset then puts them at the region's center) at `f` of the region. Returns [distance, target].
func _t2_pose(region_frac: float, f: float) -> Array:
	var pts := PackedVector3Array()
	for i: int in 12:
		var a: float = TAU * float(i) / 12.0
		pts.append(Vector3(cos(a) * T2_JAR_R, T2_SCALE_H, sin(a) * T2_JAR_R))
		pts.append(Vector3(cos(a) * T2_JAR_R, T2_SCALE_H + T2_JAR_H, sin(a) * T2_JAR_R))
	for x: float in [-T2_SCALE_HALF.x, T2_SCALE_HALF.x]:
		for z: float in [-T2_SCALE_HALF.y, T2_SCALE_HALF.y]:
			pts.append(Vector3(x, 0.0, z))
			pts.append(Vector3(x, T2_SCALE_H, z))
	var want: float = f * clampf(region_frac, 0.05, 1.0)
	var tan_h: float = tan(deg_to_rad(FOV) * 0.5)
	var d: float = 1.0
	var tgt := Vector3(0.0, 0.10, 0.0)
	for _it: int in 16:
		var sp: Vector2 = _span_ndc(pts, d, tgt, tan_h)
		tgt.y += (sp.x + sp.y) * 0.5 * d * tan_h / cos(deg_to_rad(pitch))
		d *= (sp.y - sp.x) * 0.5 / want
	return [d, tgt]


## The points' lowest and highest screen y in NDC (-1 bottom, +1 top), on the optical axis.
func _span_ndc(pts: PackedVector3Array, d: float, tgt: Vector3, tan_h: float) -> Vector2:
	var y: float = deg_to_rad(yaw)
	var p: float = deg_to_rad(pitch)
	var back := Vector3(cos(p) * sin(y), sin(p), cos(p) * cos(y))
	var eye: Vector3 = tgt + back * d
	var right: Vector3 = Vector3.UP.cross(back).normalized()
	var up: Vector3 = back.cross(right)
	var lo: float = INF
	var hi: float = -INF
	for q: Vector3 in pts:
		var dd: Vector3 = q - eye
		var sv: float = dd.dot(up) / maxf(-dd.dot(back), 1e-4) / tan_h
		lo = minf(lo, sv)
		hi = maxf(hi, sv)
	return Vector2(lo, hi)
