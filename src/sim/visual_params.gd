class_name VisualParams
extends RefCounted
## The sim to view contract (data-models.md §7, architecture.md §14.2). Frozen: T2 requests changes from T1.
## Every name in UNIFORMS is a starter-shader uniform with the same name and type, so the view can do
## `for u in VisualParams.UNIFORMS: material.set_shader_parameter(u, params.get(u))`.

const UNIFORMS: Array[StringName] = [
	&"level_m", &"rise", &"dome", &"activity", &"bubble_density", &"peak_line", &"lumps",
	&"hooch_depth", &"bubble_size", &"streak_amount", &"surface_dryness", &"sheen", &"tint",
	&"fleck", &"dullness", &"mold", &"big_bubble", &"time_override", &"crack",
	&"feed_active", &"feed_flour_m", &"feed_water_m", &"feed_mix",
	&"crumb", &"liquid", &"surface_m", &"hooch_m", &"spill_g", &"spill_dry", &"side_density", &"side_size",
]
## Fields the starter shaders declare that T1 hasn't moved into UNIFORMS yet. StarterUniforms.apply() sets them,
## and T2's test_starter_uniforms checks them against the shaders (since fb6163a). copy() and to_dict() carry
## them. Empty again since 6C's feed_* fields moved into UNIFORMS. The view-only tip_slope is not a field, so it
## never comes here.
const PENDING_UNIFORMS: Array[StringName] = []
## Contract fields that no shader declares yet. copy() and to_dict() carry them; StarterUniforms never sets them.
## T2 declares each in the starter shaders, then T1 moves it into UNIFORMS in one small commit. 6D's crumb and
## liquid moved into UNIFORMS with T2's shader. Phase 8 (data-models §11.5, wave 0) added surface_m, spill_g and
## hooch_m, and wave 2 (art §25.8.6, D-131) side_density and side_size, then spill_dry (art §25.8.1, T2's ask).
## surface_m and hooch_m moved into UNIFORMS in wave 2, and the other four in wave 3, each once T2's
## starter_common.gdshaderinc declared it. Empty again.
const PENDING_FIELDS: Array[StringName] = []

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
## 6D. 0..1, the dry crumb: 1 - Sim.dry_factor() of the state (spec v1.3 §22.9). 0 from an effective 40% hydration
## up, 0.5 at 30% (where the readings `dry_crumb` and `crumbly` start), 1 at 20% and below. The same in every
## state, the fridge and unhealthy included; mold draws on top. Never drives dullness (the unhealthy tell).
var crumb: float = 0.0
## 6D. 0..1, the wet end: smoothstep(125, 250, h_eff). Exactly 1 when consistency reads `watery` (h_eff >= 250).
var liquid: float = 0.0
## Phase 8. 0..0.162 m above the inner floor: the risen surface without the dome, JarFill's height of
## Sim.jar_g() * rise / PASTE_G_PER_ML. Exact in the shoulder; JarGeometry and the shader read it instead of
## level_m * rise once T2 declares it. Equal to level_m * rise (within the table's step) below the 129 mm shoulder.
var surface_m: float = 0.0
## Phase 8. Grams that ran down the outside since the last action, Sim.overflow_g(). 0 hides the smear. It clears at
## the next commit, because the action resets peak_rise.
var spill_g: float = 0.0
## Phase 8 wave 2 (art §25.8.1, D-131, the scientist's option 2). 0 wet to 1 dry: how far the overflow smear has
## dried, smoothstep(7 h, 12 h) of the time since the feed (VisualMapper.spill_dry_of()). Read only while spill_g > 0.
var spill_dry: float = 0.0
## Phase 8. 0..0.025 m: the hooch layer's thickness, measured down from the risen top through the fill table (hooch
## grams at PASTE_G_PER_ML), with art §24's 0.8 mm floor once hooch_depth >= 0.1. 0 with no hooch. hooch_depth stays
## for the look.
var hooch_m: float = 0.0
## Phase 8 wave 2 (art §25.8.6, D-131). 0..1: the side layer's pocket density on side mask v2, from the rise
## (VisualMapper.side_density_of()). The cap and the pops keep bubble_density.
var side_density: float = 0.0
## Phase 8 wave 2 (art §25.8.6). 0..1: the side layer's pocket size on side mask v2, read from art's rise table
## with today's flour and liquid factors on top (VisualMapper.side_size_of()). The cap and the pops keep bubble_size.
var side_size: float = 0.0
## Not a uniform: which lid node is visible.
var cover: StringName = &"loose_lid"


func copy() -> VisualParams:
	var v := VisualParams.new()
	for u: StringName in UNIFORMS:
		v.set(u, get(u))
	for u: StringName in PENDING_UNIFORMS + PENDING_FIELDS:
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
	for u: StringName in PENDING_UNIFORMS + PENDING_FIELDS:
		d[String(u)] = get(u)
	d["cover"] = String(cover)
	return d
