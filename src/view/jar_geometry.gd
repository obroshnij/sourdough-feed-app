class_name JarGeometry
extends RefCounted
## Mirrors the jar_v0 mesh contract (art-direction.md §12) and the starter shader constants (§5).
## check_extras() compares the GLB extras with these numbers, so a re-export that moves one is
## caught at load instead of showing up as a starter that floats or sinks.

const NODE_GLASS: StringName = &"Jar_Glass"
## Phase 8 (art §25.8.1): the brim body and liner, exported hidden. JarView binds these and hides the two below.
const NODE_STARTER: StringName = &"Starter_Body_Brim"
const NODE_LINER: StringName = &"Starter_Liner_Brim"
## The pre-brim starter and liner, still in the GLB. Hidden at bind.
const NODE_STARTER_OLD: StringName = &"Starter_Body"
const NODE_LINER_OLD: StringName = &"Starter_Liner"
const NODE_BAND: StringName = &"Rubber_Band"
const NODE_COUNTER: StringName = &"Counter"
const NODE_FLOOR: StringName = &"StarterFloor"
const NODE_RIM: StringName = &"StarterRim"
## Phase 8 (art §25.8.1): starter that rose over the brim and ran down the outside. Exported hidden; JarView shows it
## while VisualParams.spill_g > 0, except during a feed.
const NODE_SMEAR: StringName = &"Overflow_Smear"
## VisualParams.cover to the lid node that shows it.
const COVER_NODES: Dictionary[StringName, StringName] = {
	&"loose_lid": &"Jar_Lid_Loose",
	&"tight_lid": &"Jar_Lid_Tight",
	&"cloth": &"Cloth_Cover",
}
const REQUIRED_NODES: Array[StringName] = [
	&"Jar_Glass", &"Starter_Body_Brim", &"Starter_Liner_Brim", &"Jar_Lid_Loose", &"Jar_Lid_Tight",
	&"Cloth_Cover", &"Rubber_Band", &"Counter", &"StarterFloor", &"StarterRim", &"Overflow_Smear",
]

const INNER_RADIUS_M: float = 0.0385
const OUTER_RADIUS_M: float = 0.042
const HEIGHT_M: float = 0.170
const FLOOR_Y_M: float = 0.008
const STARTER_RADIUS_M: float = 0.038
const STARTER_AUTHORED_H_M: float = 0.030
## Phase 8 (art §25.8.1): Starter_Liner_Brim's top, where the lip starts to round over (was 0.125).
const LINER_HEIGHT_M: float = 0.16025

## Phase 8 brim (art §25.8.1), heights above the inner floor. The shader clamps every starter vertex to BRIM_H_M,
## then pulls it in to the glass's inner profile r_in(h) less CLAMP_GAP_M. The glass is straight (0.0385) up to
## SHOULDER_LO_M, narrows through the shoulder, and is NECK_INNER_R_M from SHOULDER_HI_M up.
const BRIM_H_M: float = 0.162
const SHOULDER_LO_M: float = 0.129
const SHOULDER_HI_M: float = 0.1412
const NECK_INNER_R_M: float = 0.034
const CLAMP_GAP_M: float = 0.0005
## Below this height the pre-brim meshes (Starter_Body, Starter_Liner) are exact under the brim shader: nothing
## reaches the shoulder, so the clamp and the neck scale do nothing. They keep today's look to the pixel. The brim
## body's 10 side rings sit in its top quarter (w 0.775 to 1.0), which shades the band under the rim up to 13 of 255
## differently and moves the liner's streak edges by a pixel (scrubber captures, Mac estimate). JarView swaps the
## bound nodes' meshes to the brim ones when something drawn passes this height (needs_brim_meshes()).
const BRIM_MESH_FROM_M: float = 0.120
## How far above the surface mold colonies grow on the glass (liner.gdshader, moldy only).
const MOLD_ZONE_M: float = 0.022
## Rubber_Band's park (its extra park_y_m): y = min(floor_y + level_m, BAND_PARK_Y_M), in the model's space. It
## parks from a 127 mm fill, under the outer shoulder.
const BAND_PARK_Y_M: float = 0.135

## Shader constants (starter_common.gdshaderinc).
const DOME_MAX_M: float = 0.010
const LUMPS_MAX_M: float = 0.003
const BREATH_M: float = 0.0006
## Phase 8 (art §25.5, §25.8.1): the hooch layer's cap, VisualMapper.HOOCH_M_MAX (was 0.014, 6C's LEVEL_MAX_M / 3).
const HOOCH_MAX_M: float = 0.025
const HOOCH_FLOOR_M: float = 0.0008
## VisualParams ranges (data-models.md §7). Phase 8: the fed level reaches the brim (T1's LEVEL_M_MAX).
const LEVEL_MAX_M: float = 0.162
const RISE_MAX: float = 3.0

## Expected extras per node: key to value.
const EXTRAS: Dictionary[StringName, Dictionary] = {
	&"Jar_Glass": {
		"inner_radius_m": INNER_RADIUS_M, "outer_radius_m": OUTER_RADIUS_M,
		"height_m": HEIGHT_M, "floor_y_m": FLOOR_Y_M,
	},
	&"Starter_Body_Brim": {
		"starter_radius_m": STARTER_RADIUS_M, "starter_authored_height_m": STARTER_AUTHORED_H_M,
		"floor_y_m": FLOOR_Y_M, "brim_h_m": BRIM_H_M, "neck_inner_r_m": NECK_INNER_R_M, "clamp_gap_m": CLAMP_GAP_M,
	},
	&"Starter_Liner_Brim": {"liner_height_m": LINER_HEIGHT_M, "floor_y_m": FLOOR_Y_M},
	&"Rubber_Band": {"park_y_m": BAND_PARK_Y_M},
	&"Overflow_Smear": {"runs": float(SMEAR_RUNS), "length_m": SMEAR_LENGTH_M, "run_width_deg": SMEAR_RUN_WIDTH_DEG},
}

## The smear (art §25.8.1, D-131). Its mesh: SMEAR_RUNS runs SMEAR_RUN_WIDTH_DEG wide, UV u = (run + 0.02 + 0.96 x
## across) / runs, v = 0 under the lid skirt to 1 on the counter, SMEAR_LENGTH_M of arc. The order is front left,
## front right, back. smear.gdshader mirrors the reveal constants below (tests/unit/view/test_smear.gd).
const SMEAR_RUNS: int = 3
const SMEAR_LENGTH_M: float = 0.16576
const SMEAR_RUN_WIDTH_DEG: float = 30.0
## Run k reaches v = SMEAR_L[k] x clamp((spill_g - SMEAR_START_G[k]) / SMEAR_SPAN_G[k], 0, 1). Accepted by the
## scientist (D-131).
const SMEAR_L: Array[float] = [0.90, 0.575, 0.30]
const SMEAR_START_G: Array[float] = [0.0, 10.0, 30.0]
const SMEAR_SPAN_G: Array[float] = [40.0, 60.0, 80.0]
## Big spills: run 1 (front left) reaches the counter, 0.90 + 0.10 x clamp((spill_g - 150) / 150, 0, 1).
const SMEAR_BIG_FROM_G: float = 150.0
const SMEAR_BIG_SPAN_G: float = 150.0


## How far run k (0 front left, 1 front right, 2 back) reaches down the jar for `spill_g` grams, in v (0 under the
## skirt, 1 on the counter). The shader's reach().
static func smear_reach(spill_g: float, k: int) -> float:
	var l: float = SMEAR_L[k]
	if k == 0:
		l += 0.10 * clampf((spill_g - SMEAR_BIG_FROM_G) / SMEAR_BIG_SPAN_G, 0.0, 1.0)
	return l * clampf((spill_g - SMEAR_START_G[k]) / SMEAR_SPAN_G[k], 0.0, 1.0)
const TOLERANCE_M: float = 0.0001


## The starter's bounds in Starter_Body_Brim local space (origin on the inner floor). The shader clamps every
## vertex to the brim, so the top is BRIM_H_M plus the dome (art §25.8.1: world y 0.180). The low side covers a
## collapsed dome at level 0. D-010: without this the starter vanishes.
static func starter_aabb() -> AABB:
	var r: float = STARTER_RADIUS_M
	var swell: float = DOME_MAX_M + LUMPS_MAX_M * 0.5 + BREATH_M
	var top: float = BRIM_H_M + DOME_MAX_M
	var bottom: float = -swell
	return AABB(Vector3(-r, bottom, -r), Vector3(2.0 * r, top - bottom, 2.0 * r))


## The risen surface without the dome, above the floor (the shader's u_level()): VisualParams.surface_m, T1's
## exact height through the fill table, or level_m x rise where surface_m is 0 (an older VisualParams, a test's,
## and every StateLooks preset). The two agree below the shoulder. Never above the brim, as in the shader.
static func u_level(p: VisualParams) -> float:
	return minf(p.surface_m if p.surface_m > 0.0 else p.level_m * p.rise, BRIM_H_M)


## Highest surface point the shader can produce, above the starter floor: no higher than the brim.
## `surface_m` 0 means level_m x rise (u_level()).
static func surface_top_m(level_m: float, rise: float, dome: float, surface_m: float = 0.0) -> float:
	var u: float = surface_m if surface_m > 0.0 else level_m * rise
	return minf(u + maxf(dome, 0.0) * DOME_MAX_M + LUMPS_MAX_M * 0.5 + BREATH_M, BRIM_H_M)


## The glass's inner radius at height h above the inner floor (art §25.8.1's inner_profile).
static func r_in(h: float) -> float:
	var x: float = clampf((SHOULDER_HI_M - h) / (SHOULDER_HI_M - SHOULDER_LO_M), 0.0, 1.0)
	return NECK_INNER_R_M + (INNER_RADIUS_M - NECK_INNER_R_M) * x * x * (3.0 - 2.0 * x)


## The shader's xz scale for a starter vertex at height h: 1 below the shoulder, then into the neck.
static func neck_scale(h: float) -> float:
	return minf(1.0, (r_in(h) - CLAMP_GAP_M) / STARTER_RADIUS_M)


## True when the starter or its film on the glass can reach BRIM_MESH_FROM_M: the highest surface with the feed's
## layers and the tip's rise on the high side, the residue up to the peak line, and mold colonies above the surface.
static func needs_brim_meshes(p: VisualParams, tip_slope: float = 0.0) -> bool:
	var top: float = surface_top_m(p.level_m, p.rise, p.dome, p.surface_m) + feed_layers_m(p) \
			+ STARTER_RADIUS_M * absf(tip_slope)
	var film: float = maxf(p.peak_line * p.level_m, u_level(p) + (MOLD_ZONE_M if p.mold > 0.0 else 0.0))
	return maxf(top, film) > BRIM_MESH_FROM_M


## The band's y in the model's space: the fed level, parked under the shoulder (art §25.8.1 step 5).
static func band_y(floor_y: float, level_m: float) -> float:
	return minf(floor_y + level_m, BAND_PARK_Y_M)


## The hooch band's thickness (starter_common.gdshaderinc hooch_th()). Phase 8: VisualParams.hooch_m when it is
## above 0 (T1's grams through the fill table, its floor and cap included). Otherwise art §5 and §24.3: its share
## of the fed column, with a 0.8 mm floor from hooch_depth 0.1 (a smoothstep from 0.05), capped at HOOCH_MAX_M.
static func hooch_th(hooch_depth: float, level_m: float, hooch_m: float = 0.0) -> float:
	if hooch_m > 0.0:
		return minf(hooch_m, HOOCH_MAX_M)
	var x: float = clampf((hooch_depth - 0.05) / 0.05, 0.0, 1.0)
	var floor_m: float = HOOCH_FLOOR_M * x * x * (3.0 - 2.0 * x)
	return minf(maxf(hooch_depth * level_m / 3.0, floor_m), HOOCH_MAX_M)


## The 6C flour and water layers on top of the starter (0 outside a hand feed), in m.
static func feed_layers_m(p: VisualParams) -> float:
	return maxf(p.feed_flour_m, 0.0) + maxf(p.feed_water_m, 0.0) if p.feed_active else 0.0


## Mismatches between a node's GLB extras and the contract. Empty when everything matches.
static func check_extras(node_name: StringName, extras: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var want: Dictionary = EXTRAS.get(node_name, {})
	for key: String in want:
		if not extras.has(key):
			out.append("%s: extras has no %s" % [node_name, key])
			continue
		var got: float = float(extras[key])
		var expected: float = float(want[key])
		if absf(got - expected) > TOLERANCE_M:
			out.append("%s: %s is %s, contract says %s" % [node_name, key, got, expected])
	return out
