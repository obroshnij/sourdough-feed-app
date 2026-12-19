extends SceneTree
## QA, 6D (test-plan AC-42.29's look side, EC-61; art-direction §24.7.6; D-118): measures art's look_6d_capture
## shots (taken with --game-6d, so the "6d" shots are the game's own shader) against §24.7.6's rows. Mac estimate.
## tools/ carries .gdignore, so run it by absolute path, headless (it only reads PNGs):
##   Godot --headless --path . -s <abs>/tools/qa/crumb_look_metrics.gd -- --shots=<dir> [--proto=<dir>]
## --proto is a capture without --game-6d: then every "6d" shot must match art's prototype (PORT, mean |V| within
## 0.5 points), which carries the rows art judged on the prototype's sheets (CR7, CR9, W2, LF1) over to the game.
## tools/qa/crumb_look_check.sh runs the capture, then this. Prints a CRUMB_LOOK line per row, MANUAL lines for the
## rows a person judges from the sheets, and `CRUMB_LOOK_RESULT PASS|FAIL`. Exit 0 PASS, 1 FAIL, 2 missing shots.
##
## CR1 compares the stiff paste with today's render, as art measured it. The other measures, as §24.7.6 and
## §16.1 define them, on a crop of a 640 x 800 shot (side x 180..460, y 390..480; top x 230..410, y 380..520):
## V in points (0 to 100); "V sd" is its standard deviation; "dark" is the share at
## least 15 V points under the crop's 80th percentile; the "paste" is the mean color of the pixels within 10 V
## points of it (§16.1's split), given as H in degrees, S and V in percent. Pink is hue 330 to 20 with S over 25%.

const SIDE: Rect2i = Rect2i(180, 390, 280, 90)
const TOP: Rect2i = Rect2i(230, 380, 180, 140)
const SIZE: Vector2i = Vector2i(640, 800)

## One crop's measures.
class Look:
	var vsd: float = 0.0
	var dark: float = 0.0
	var h: float = 0.0
	var s: float = 0.0
	var v: float = 0.0
	var hex: String = ""
	var pink: float = 0.0


var shots: String = ""
var proto: String = ""
var fails: PackedStringArray = PackedStringArray()
var missing: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		elif a.begins_with("--proto="):
			proto = a.trim_prefix("--proto=")
	if shots == "" or not DirAccess.dir_exists_absolute(shots):
		print("CRUMB_LOOK_RESULT ERROR no shots folder (pass --shots=<dir>)")
		quit(2)
		return
	_rows()
	if not missing.is_empty():
		print("CRUMB_LOOK_RESULT ERROR missing shots: %s" % ", ".join(missing))
		quit(2)
	elif fails.is_empty():
		print("CRUMB_LOOK_RESULT PASS (Mac estimate)")
		quit(0)
	else:
		print("CRUMB_LOOK_RESULT FAIL %d: %s (Mac estimate)" % [fails.size(), "; ".join(fails)])
		quit(1)


func _rows() -> void:
	for tier: String in ["", "tierA_"]:
		var t: String = "Tier A" if tier != "" else "Tier B"
		var paste: Look = _m(tier, "normal_100_fed", "side") if tier == "" else null
		var cr2: Look = _m(tier, "crumb_29", "side")
		var cr3: Look = _m(tier, "crumb_20", "side")
		if cr2 == null or cr3 == null:
			continue
		_row("CR2 %s damp crumb side" % t, cr2, [
			[cr2.vsd >= 5.5, "V sd %.1f, want 5.5 or more" % cr2.vsd],
			[cr2.dark >= 8.0 and cr2.dark <= 20.0, "dark %.1f%%, want 8 to 20%%" % cr2.dark]])
		_row("CR3 %s floury crumb side" % t, cr3, [
			[cr3.vsd >= 4.0, "V sd %.1f, want 4.0 or more" % cr3.vsd],
			[cr3.dark < 6.0, "dark %.1f%%, want under 6%%" % cr3.dark]])
		for n: String in ["crumb_29", "crumb_20"]:
			var top: Look = _m(tier, n, "top")
			if top != null:
				_row("CR4 %s %s top" % [t, n], top, [[top.vsd >= 2.5, "V sd %.1f, want 2.5 or more" % top.vsd]])
		if tier != "":
			continue
		_row("CR2 paste color", cr2, [
			[_in(cr2.h, 33, 40) and _in(cr2.s, 11, 18) and _in(cr2.v, 78, 88),
				"H %.0f S %.0f%% V %.0f%%, want H 33 to 40, S 11 to 18%%, V 78 to 88%%" % [cr2.h, cr2.s, cr2.v]]])
		_row("CR3 at least as light as CR2", cr3, [[cr3.v >= cr2.v - 0.5, "V %.1f against CR2's %.1f" % [cr3.v, cr2.v]]])
		# CR1 as art measured it ("same render as today at crumb 0.25"): at rise 1.32 the level band sits inside the
		# fixed side crop, so the crop's V sd measures the band, not the paste.
		for view: String in ["side", "top"]:
			var d1: float = _diff("crumb_35_6d_%s.png" % view, "crumb_35_today_%s.png" % view)
			if d1 >= 0.0:
				print("CRUMB_LOOK CR1 stiff paste %s: mean |V 6d - V today| %.2f points %s" % [view, d1,
					"PASS" if d1 <= 1.0 else "FAIL (want 1 or less, the same render as today)"])
				if d1 > 1.0:
					fails.append("CR1 stiff paste %s differs from today by %.2f V points" % [view, d1])
		var ww: Look = _m(tier, "crumb_20_ww", "side")
		if ww != null:
			_row("CR5 whole wheat crumb", ww, [[_in(ww.h, 30, 38) and _in(ww.s, 16, 24) and _in(ww.v, 74, 84),
				"H %.0f S %.0f%% V %.0f%%, want H 30 to 38, S 16 to 24%%, V 74 to 84%%" % [ww.h, ww.s, ww.v]]])
		var rye: Look = _m(tier, "crumb_20_rye", "side")
		if rye != null:
			_row("CR5 rye crumb", rye, [[_in(rye.h, 30, 36) and _in(rye.s, 16, 24) and _in(rye.v, 66, 78) and rye.v >= 64.0,
				"H %.0f S %.0f%% V %.0f%%, want H 30 to 36, S 16 to 24%%, V 66 to 78%%" % [rye.h, rye.s, rye.v]]])
		var sick: Look = _m(tier, "crumb_20_unhealthy", "side")
		if sick != null:
			_row("CR6 unhealthy crumb", sick, [[sick.s <= cr3.s - 1.0 and absf(sick.h - cr3.h) <= 3.0,
				"S %.1f%% H %.0f against CR3's S %.1f%% H %.0f, want 1 S point grayer, same hue" % [sick.s, sick.h, cr3.s, cr3.h]]])
		if paste != null:
			for n: String in ["watery_300_fed", "watery_567_fed"]:
				var w: Look = _m(tier, n, "side")
				if w == null:
					continue
				_row("W1 batter %s" % n, w, [
					[w.vsd <= paste.vsd + 0.05, "V sd %.1f against the paste's %.1f, want no higher" % [w.vsd, paste.vsd]],
					[_in(w.v - paste.v, 1.0, 3.0), "V %.1f against the paste's %.1f, want 1 to 3 points lighter" % [w.v, paste.v]]])
		for g: String in ["030g", "050g"]:
			for n: String in ["normal_100_fed", "normal_100_peak"]:
				var d: float = _diff("%s_%s_6d_low.png" % [n, g], "%s_%s_today_low.png" % [n, g])
				if d >= 0.0:
					print("CRUMB_LOOK LF2 %s %s: mean |V 6d - V today| %.2f points" % [n, g, d])
					if d > 1.0:
						fails.append("LF2 %s %s differs from today by %.2f V points (want 1 or less)" % [n, g, d])
	_pink()
	if proto != "":
		_port()
	for m: String in ["CR7 moldy crumb: the moldy tells over the lumps (starter_6d_crumb_check.png)",
			"CR9 home pose: lumps, not a paste (starter_6d_home_check.png)",
			"W2 batter edge: about 1.5 mm up the glass (starter_6d_wet_check.png, top)",
			"LF1 5, 10, 20 g: one edge, no second ring (starter_6d_lowfill_check.png)",
			"CR4 no clear-coat highlight on the cap (starter_6d_crumb_check.png, top)"]:
		print("CRUMB_LOOK MANUAL %s%s" % [m, ", the same pixels as the prototype's (PORT)" if proto != "" else ""])


## PORT: the game shader draws what art's prototype drew, shot for shot.
func _port() -> void:
	var worst: float = 0.0
	var worst_at: String = ""
	var count: int = 0
	for f: String in DirAccess.get_files_at(shots):
		if not f.ends_with(".png") or not f.contains("_6d_"):
			continue
		if not FileAccess.file_exists(proto.path_join(f)):
			missing.append("prototype " + f)
			continue
		var d: float = _diff_paths(shots.path_join(f), proto.path_join(f))
		count += 1
		if d > worst:
			worst = d
			worst_at = f
		if d > 0.5:
			fails.append("PORT %s differs from the prototype by %.2f V points (want 0.5 or less)" % [f, d])
	print("CRUMB_LOOK PORT game shader against art's prototype: worst %.2f V points (%s) over %d shots %s" % [worst,
		worst_at if worst_at != "" else "none", count, "PASS" if worst <= 0.5 and count > 0 else "FAIL"])
	if count == 0:
		missing.append("any prototype shot in " + proto)


## S1: no pink on any crop of any "6d" shot.
func _pink() -> void:
	var worst: float = 0.0
	var worst_at: String = ""
	var count: int = 0
	for f: String in DirAccess.get_files_at(shots):
		if not f.ends_with(".png") or not f.contains("_6d_") or f.ends_with("_low.png") or f.ends_with("_home.png"):
			continue
		var img: Image = Image.load_from_file(shots.path_join(f))
		if img == null or img.get_size() != SIZE:
			continue
		var crop: Rect2i = TOP if f.ends_with("_top.png") else SIDE
		var share: float = _stats(img, crop).pink
		count += 1
		if share > worst:
			worst = share
			worst_at = f
	print("CRUMB_LOOK S1 no pink: worst %.2f%% (%s) over %d crops" % [worst, worst_at if worst_at != "" else "none", count])
	if count == 0:
		missing.append("any *_6d_* side or top shot")
	elif worst > 0.0:
		fails.append("S1 pink %.2f%% in %s" % [worst, worst_at])


func _row(label: String, m: Look, checks: Array) -> void:
	var bad: PackedStringArray = PackedStringArray()
	for c: Array in checks:
		if not bool(c[0]):
			bad.append(String(c[1]))
	print("CRUMB_LOOK %s: %s H %.0f S %.0f%% V %.0f%%, V sd %.1f, dark %.1f%% %s" % [label, m.hex, m.h, m.s, m.v, m.vsd,
		m.dark, "PASS" if bad.is_empty() else "FAIL (" + "; ".join(bad) + ")"])
	for b: String in bad:
		fails.append("%s: %s" % [label, b])


func _in(x: float, lo: float, hi: float) -> bool:
	return x >= lo and x <= hi


## The crop's measures for shot <tier><look>_6d_<view>.png, or null (and a missing note) when it isn't there.
func _m(tier: String, look: String, view: String) -> Look:
	var f: String = "%s%s_6d_%s.png" % [tier, look, view]
	var p: String = shots.path_join(f)
	if not FileAccess.file_exists(p):
		missing.append(f)
		return null
	var img: Image = Image.load_from_file(p)
	if img == null or img.get_size() != SIZE:
		missing.append("%s (not %dx%d)" % [f, SIZE.x, SIZE.y])
		return null
	return _stats(img, TOP if view == "top" else SIDE)


static func _stats(img: Image, r: Rect2i) -> Look:
	var vs := PackedFloat64Array()
	var cols: Array[Color] = []
	var pink: int = 0
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var c: Color = img.get_pixel(x, y)
			cols.append(c)
			vs.append(c.v * 100.0)
			var h: float = c.h * 360.0
			if (h >= 330.0 or h <= 20.0) and c.s > 0.25:
				pink += 1
	var n: int = vs.size()
	var mean: float = 0.0
	for v: float in vs:
		mean += v
	mean /= float(n)
	var var_sum: float = 0.0
	for v: float in vs:
		var_sum += (v - mean) * (v - mean)
	var sorted: PackedFloat64Array = vs.duplicate()
	sorted.sort()
	var p80: float = sorted[mini(int(floor(0.8 * float(n - 1))), n - 1)]
	var dark: int = 0
	var paste := Color(0, 0, 0)
	var paste_n: int = 0
	for i: int in n:
		if vs[i] <= p80 - 15.0:
			dark += 1
		if vs[i] >= p80 - 10.0:
			paste.r += cols[i].r
			paste.g += cols[i].g
			paste.b += cols[i].b
			paste_n += 1
	paste = Color(paste.r / float(paste_n), paste.g / float(paste_n), paste.b / float(paste_n))
	var out := Look.new()
	out.vsd = sqrt(var_sum / float(n))
	out.dark = 100.0 * float(dark) / float(n)
	out.h = paste.h * 360.0
	out.s = paste.s * 100.0
	out.v = paste.v * 100.0
	out.hex = "#" + paste.to_html(false).to_upper()
	out.pink = 100.0 * float(pink) / float(n)
	return out


## Mean |V| difference between two whole shots, in V points; -1 when either is missing.
func _diff(a: String, b: String) -> float:
	var pa: String = shots.path_join(a)
	var pb: String = shots.path_join(b)
	if not FileAccess.file_exists(pa) or not FileAccess.file_exists(pb):
		missing.append(a if not FileAccess.file_exists(pa) else b)
		return -1.0
	return _diff_paths(pa, pb)


static func _diff_paths(pa: String, pb: String) -> float:
	var ia: Image = Image.load_from_file(pa)
	var ib: Image = Image.load_from_file(pb)
	if ia == null or ib == null or ia.get_size() != ib.get_size():
		return 100.0
	var total: float = 0.0
	for y: int in ia.get_height():
		for x: int in ia.get_width():
			total += absf(ia.get_pixel(x, y).v - ib.get_pixel(x, y).v) * 100.0
	return total / float(ia.get_width() * ia.get_height())
