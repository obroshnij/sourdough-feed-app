class_name VisualParams
extends RefCounted
## The sim to view contract (data-models.md §7, architecture.md §14.2). Frozen: T2 requests changes from T1.
## Every name in UNIFORMS is a starter-shader uniform with the same name and type, so the view can do
## `for u in VisualParams.UNIFORMS: material.set_shader_parameter(u, params.get(u))`.

const UNIFORMS: Array[StringName] = [
	&"level_m", &"rise", &"dome", &"activity", &"bubble_density", &"peak_line", &"lumps",
	&"hooch_depth", &"bubble_size", &"streak_amount", &"surface_dryness", &"sheen", &"tint",
	&"fleck", &"dullness", &"mold", &"big_bubble", &"time_override", &"crack",
]
## Fields that are real in the sim but not yet shader uniforms. T2 declares each in the starter shaders, then
## T1 moves it into UNIFORMS in one small commit (T2's test_starter_uniforms checks every UNIFORMS name against
## the shaders). copy() and to_dict() carry them. Empty from `crack`'s move (Phase 4) until 6C.
## 6C (architecture §16.3, data-models §7): the hand feed in progress, from VisualMapper.during_feed(). All 0 and
## false outside a hand feed, so every existing trace and golden is unchanged.
const PENDING_UNIFORMS: Array[StringName] = [&"feed_active", &"feed_flour_m", &"feed_water_m", &"feed_mix"]

## 0..0.042 m. Fed level above the starter floor at rise 1.0. Also the rubber band height.
var level_m: float = 0.030
## 1.0..3.0. Surface height is level_m * rise.
var rise: float = 1.0
## -1 collapsed, 0 flat, +1 domed.
var dome: float = 0.0
## 0..1. Breathing and bubble motion speed.
var activity: float = 0.0
## 0..1.
var bubble_density: float = 0.0
## 0 = no streak line, else 1.0..3.0 in rise units.
var peak_line: float = 0.0
## 0..1.
var lumps: float = 0.0
## 0..1. 1 = hooch_max in the shader (about 1 cm).
var hooch_depth: float = 0.0
## 0..1. Small and even to large and irregular.
var bubble_size: float = 0.0
## 0..1. Liner streak opacity below peak_line.
var streak_amount: float = 0.0
## 0..1. Skin or crust look.
var surface_dryness: float = 0.0
## 0..1.
var sheen: float = 0.0
var tint: Color = Color(1.0, 1.0, 1.0)
## 0..1. Bran flecks.
var fleck: float = 0.0
## 0..1. The unhealthy look, before any mold.
var dullness: float = 0.0
## 0..1. Nonzero only when the state is moldy (hard rule 2).
var mold: float = 0.0
## 0..1. The cycle's big bubble (spec §14.1).
var big_bubble: float = 0.0
## -1 = use shader TIME. Tests and captures set a fixed value.
var time_override: float = -1.0
## Phase 4. 0..1, rye's fissured top (art-direction §20). Invariant (spec v1.1 §14): crack > 0 exactly when
## Inspection.read(..., &"surface") lists `cracked` or `sunken_cracked`.
var crack: float = 0.0
## 6C. A hand feed is drawing (0 or 1 in the shader). False everywhere else, and then every feed_* field is 0.
var feed_active: bool = false
## 6C. 0..0.03 m. The dry flour layer on top, from the draft's flour grams over the jar's inner area.
var feed_flour_m: float = 0.0
## 6C. 0..0.03 m. The water layer.
var feed_water_m: float = 0.0
## 6C. 0..1, the draft's stir: 0 in layers, 1 one paste. At 1 every other field equals from_state() of the state
## right after the feed, within 0.001 (HF-04), so the commit can't pop.
var feed_mix: float = 0.0
## Not a uniform: which lid node is visible.
var cover: StringName = &"loose_lid"


func copy() -> VisualParams:
	var v := VisualParams.new()
	for u: StringName in UNIFORMS:
		v.set(u, get(u))
	for u: StringName in PENDING_UNIFORMS:
		v.set(u, get(u))
	v.cover = cover
	return v


func to_dict() -> Dictionary:
	var d: Dictionary = {}
	for u: StringName in UNIFORMS:
		if u == &"tint":
			d["tint"] = [tint.r, tint.g, tint.b, tint.a]
		else:
			d[String(u)] = get(u)
	for u: StringName in PENDING_UNIFORMS:
		d[String(u)] = get(u)
	d["cover"] = String(cover)
	return d
