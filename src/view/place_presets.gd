class_name PlacePresets
extends RefCounted
## Where the jar lives (art-direction.md §19, architecture §8.1 "Places"). The view reads
## StarterSnapshot.location; each place is a light preset (§19.5) plus a set. The jar never moves:
## only a transient 18 mm lift while the set changes (§19.4). Pure.

const IDS: Array[StringName] = [&"counter", &"warm_spot", &"fridge", &"window_sill", &"proofing_box"]
const LIFT_M: float = 0.018
const BOUNCE_M: float = 0.0015
## The lift ends here; the jar root is snapped back to the origin (§19.4).
const MOVE_S: float = 1.30
const REDUCED_S: float = 0.4

const KITCHEN_WALL: String = "res://assets/textures/kitchen_wall.png"
const KITCHEN_NIGHT: String = "res://assets/textures/kitchen_wall_night.png"
const WINDOW_WALL: String = "res://assets/textures/place_window_sill.png"
const WINDOW_NIGHT: String = "res://assets/textures/place_window_sill_night.png"


## An unknown or empty id falls back to the counter.
static func resolve(id: StringName) -> StringName:
	return id if id in IDS else &"counter"


## Direction B's base rig by day (art-direction §25.4 and §25.9.4, D-128): the counter row. Each place's own
## §19.5 multipliers ride on these, and the baked place textures assume them. Godot has no fill or top light: the
## sky does that job. At night every place keeps the signed-off pre-B night look (§18.6): World lerps the
## multipliers to 1 and the colors to the night's.
const B_KEY: float = 1.30
const B_RIM: float = 1.25
const B_SKY: float = 1.10
const B_KEY_COLOR: Color = Color("#FAF3E8")
const B_RIM_COLOR: Color = Color("#F2F6FC")
const B_SKY_TOP: Color = Color("#EEF0F2")
const B_SKY_BOTTOM: Color = Color("#4E545C")
## The kitchen sky's own colors (kitchen_sky.gdshader's defaults), the night's.
const NIGHT_SKY_TOP: Color = Color("#F3E8D8")
const NIGHT_SKY_BOTTOM: Color = Color("#5A554E")


## Day values (§19.5 on B's base rig), as multipliers on the signed-off ViewLook plus colors and set switches.
static func preset(id: StringName) -> Dictionary:
	var p: Dictionary = {
		"key_color": B_KEY_COLOR, "key": 1.0, "rim": 1.0, "rim_color": B_RIM_COLOR, "sky": 1.0,
		"sky_top": B_SKY_TOP, "sky_bottom": B_SKY_BOTTOM,
		"window": 1.0, "glass": 1.0, "fog": 0.0, "sat": 1.0, "window_set": 0.0, "sill": 0.0, "box": 0.0,
		"night_floor": Color("#1A1310"),
	}
	match resolve(id):
		&"warm_spot":
			p["key_color"] = Color("#FFF0E2")
		&"fridge":
			p["key_color"] = Color("#EEF3F8")
			p["key"] = 0.95
			p["rim_color"] = Color("#EEF3F8")
			p["sky"] = 0.9
			p["window"] = 0.6
			p["fog"] = 0.3
			p["sat"] = 0.8
		&"window_sill":
			p["key_color"] = Color("#FBF7F1")
			p["rim"] = 1.6
			p["rim_color"] = Color("#EEF3F8")
			p["sky"] = 1.1
			p["window"] = 1.4
			p["window_set"] = 1.0
			p["sill"] = 1.0
			p["night_floor"] = Color("#15181C")
		&"proofing_box":
			p["key_color"] = Color("#FFF0E2")
			p["key"] = 0.9
			p["rim"] = 0.4
			p["sky"] = 0.8
			p["window"] = 0.3
			p["glass"] = 0.7
			p["box"] = 1.0
	p["key"] = float(p["key"]) * B_KEY
	p["rim"] = float(p["rim"]) * B_RIM
	p["sky"] = float(p["sky"]) * B_SKY
	return p


static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out: Dictionary = {}
	for k: String in a:
		var va: Variant = a[k]
		if va is Color:
			out[k] = (va as Color).lerp(b[k] as Color, t)
		else:
			out[k] = lerpf(float(va), float(b[k]), t)
	return out


## Jar root height above the origin at time t of a place change (§19.4). 0 with reduce motion.
static func lift_offset(t: float, reduce_motion: bool) -> float:
	if reduce_motion or t <= 0.0 or t >= MOVE_S:
		return 0.0
	if t < 0.30:
		var a: float = t / 0.30
		return LIFT_M * (1.0 - pow(1.0 - a, 3.0))
	if t < 0.75:
		return LIFT_M
	if t < 1.05:
		var d: float = (t - 0.75) / 0.30
		return LIFT_M * (1.0 - d * d * d)
	var s: float = (t - 1.05) / 0.25
	return BOUNCE_M * sin(PI * s) * (1.0 - s)


## Set and light progress 0..1 at time t: lights over 0.15 to 1.05 s, the set over 0.15 to 0.75 s.
static func set_progress(t: float, reduce_motion: bool) -> float:
	var x: float = clampf(t / REDUCED_S, 0.0, 1.0) if reduce_motion else clampf((t - 0.15) / 0.6, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


static func light_progress(t: float, reduce_motion: bool) -> float:
	var x: float = clampf(t / REDUCED_S, 0.0, 1.0) if reduce_motion else clampf((t - 0.15) / 0.9, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


static func duration(reduce_motion: bool) -> float:
	return REDUCED_S if reduce_motion else MOVE_S
