// Shared by the starter body and the liner, so residue always begins exactly
// where the paste meets the glass.
//
// State uniforms: one per VisualParams field, same name and type
// (data-models.md §7). Only StarterUniforms.apply() writes them.
// View uniforms (geometry, grade) are set by JarView and QualityTier.
// Shape math: art-direction.md §5. Mask mapping: §16.3.

uniform float level_m = 0.030;
uniform float rise = 1.0;
uniform float dome = 0.0;
uniform float activity = 0.0;
uniform float bubble_density = 0.0;
uniform float peak_line = 0.0;
uniform float lumps = 0.0;
uniform float hooch_depth = 0.0;
uniform float bubble_size = 0.0;
uniform float streak_amount = 0.0;
uniform float surface_dryness = 0.0;
uniform float sheen = 0.0;
uniform vec3 tint : source_color = vec3(0.96, 0.92, 0.84);
uniform float fleck = 0.0;
uniform float dullness = 0.0;
uniform float mold = 0.0;
uniform float big_bubble = 0.0;
uniform float time_override = -1.0;
// Phase 4: rye's fissured top (art-direction.md §20.2), 0..1.
uniform float crack = 0.0;
// 6C hand feed (architecture §16.3). False outside a hand feed, and then every feed_* field is 0.
// Layer heights in m (0..0.03); T1 folds feed_mix into them, so they shrink to 0 as the stir ends.
uniform bool feed_active = false;
uniform float feed_flour_m = 0.0;
uniform float feed_water_m = 0.0;
uniform float feed_mix = 0.0;
// 6D (art-direction §24.7, D-116): the dry crumb, 1 - Sim.dry_factor(). 0 for any paste.
uniform float crumb = 0.0;
// 6D (§24.7): the wet end, smoothstep(125, 250, h_eff). 1 exactly when consistency reads watery.
uniform float liquid = 0.0;
// Phase 8 (data-models §11.5, art §25.8.1). surface_m: the risen surface without the dome, through the fill table
// (exact in the shoulder). hooch_m: the hooch layer's thickness through the same table, floor and cap included.
// 0 means not given (StateLooks, older params): then u_level() is level_m * rise and hooch_th() keeps 6C's share.
uniform float surface_m = 0.0;
uniform float hooch_m = 0.0;
// Phase 8 wave 2. spill_g and spill_dry drive the overflow smear (smear.gdshader, art §25.8.1); the starter and
// liner only declare them so every VisualParams field has its uniform. side_density and side_size drive the side
// bubble layer (art §25.8.6, D-131); 0 means not given, and the side keeps bubble_density and bubble_size.
uniform float spill_g = 0.0;
uniform float spill_dry = 0.0;
uniform float side_density = 0.0;
uniform float side_size = 0.0;

// View only. authored_h comes from the GLB extras (starter_authored_height_m).
uniform float authored_h = 0.030;
uniform float starter_r = 0.038;
// Per-renderer grade (art-direction.md §16.5b allows it, never a palette change).
uniform float grade_saturation = 1.0;
// Decorative motion (breathing): 1, or 0 with reduce motion. View only.
uniform float motion_k = 1.0;
uniform float grade_value = 1.0;
// View only (6C): the plan's dry flour (art-direction §9), set by HandFeedView. Not a state field.
uniform vec3 feed_flour_tint : source_color = vec3(0.957, 0.937, 0.902);
// 6C view uniform: tan of the jar's tip about its +Z (HandFeedView's hooch pour; a positive tip takes the
// mouth toward -X). The starter tips with the glass, so its surface and the hooch tilt back by this to stay
// level with the world (art note on the tipped jar). 0 whenever the jar stands.
uniform float tip_slope = 0.0;
// Phase 8 (architecture §18.7): the world's +X in the starter's own xz, so a turned jar still levels across the
// world's tip, not its own. (1, 0) at turn 0.
uniform vec2 tip_dir = vec2(1.0, 0.0);

// Art-direction.md §5. Mirror these in jar_geometry.gd.
const float DOME_MAX_M = 0.010;
const float LUMPS_MAX_M = 0.003;
const float HOOCH_MAX_M = 0.025;
// Phase 8 brim (art §25.8.1), heights above the inner floor. Mirror these in jar_geometry.gd.
const float BRIM_H_M = 0.162;
const float SHOULDER_LO_M = 0.129;
const float SHOULDER_HI_M = 0.1412;
const float NECK_INNER_R_M = 0.034;
const float GLASS_INNER_R_M = 0.0385;
const float CLAMP_GAP_M = 0.0005;
const float BREATH_M = 0.0006;
// 6D (§24.7.4). View uniform: Starter_Body's foot top, the GLB extra starter_foot_top_m (JarView sets it).
uniform float foot_top_m = 0.004;
const float LOW_FILL_M = 0.010;     // 50 g: below this fed level the shape amplitudes scale down
const float MENISCUS_W_M = 0.008;   // the corner fillet a thin fill keeps against the glass
const float CRUMB_HEAP_M = 0.0036;  // the crumb pile, peak to trough at crumb 0.5
const float CRUMB_CELL_M = 0.0050;  // big crumbs on the cap
const float CRUMB_FINE_M = 0.0016;  // fine crumbs and flour clumps
const float CRUMB_SIDE_N = 48.0;    // big crumb cells once around the side (0.2388 m / 48 = 5.0 mm)
const float CRUMB_SIDE_FINE_N = 149.0;
const float MENISCUS_LIFT_M = 0.0015; // a batter climbs the glass: up to 1.5 mm within 4 mm of it

// Art-direction.md §16.3. Mirror art/textures/make_starter_masks.py.
const float SIDE_REPEATS = 1.0;
const float SIDE_TILE_M = 0.059690;
const float TOP_TILE_M = 0.048;
const float TOP_ROT = 0.6;
const float LINER_REPEATS = 2.0;
const float LINER_SPAN_M = 0.060240;
const float LINER_EDGE_V = 0.10;
const float GROW_RAMP = 0.08;
const float SIZE_MIN = 0.12;
const float STRETCH_K = 0.35;

const vec3 POCKET_COLOR = vec3(0.6514, 0.5209, 0.3419);    // #D3BF9E, linear
const vec3 HOOCH_COLOR = vec3(0.2542, 0.1878, 0.1170);     // #8A7860, linear
const vec3 HOOCH_OLD_COLOR = vec3(0.1022, 0.0802, 0.0595); // #5A5045, linear
const vec3 CRUST_COLOR = vec3(0.6105, 0.4969, 0.3185);     // #CDBB98, linear

// 6D (§24.7). The full crumb look from crumb 0.5 (dry_f < 0.5, where dry_crumb and crumbly start).
float crumb_on() {
	return smoothstep(0.35, 0.5, crumb);
}

// Damp crumbs at 0.5, floury crumbs with powder in the gaps at 1.
float crumb_dry() {
	return smoothstep(0.5, 1.0, crumb);
}

// Low fills: dome, lumps, the crumb pile and breathing scale with the column under 50 g.
float fill_k() {
	return clamp(level_m / LOW_FILL_M, 0.1, 1.0);
}

// Low fills: nothing above the foot goes under this. A corner fillet against the glass, flat
// toward the middle. Inactive from a 6 mm column (30 g) up, where every vertex is above it.
float low_floor(vec2 xz) {
	return foot_top_m * smoothstep(starter_r - MENISCUS_W_M, starter_r, length(xz));
}

float shape_time(float t) {
	return time_override >= 0.0 ? time_override : t;
}

// The risen surface above the inner floor, the art contract's u_level: surface_m when given, else fed level times
// rise. Never above the brim.
float u_level() {
	return min(surface_m > 0.0 ? surface_m : level_m * rise, BRIM_H_M);
}

// Phase 8 (art §25.8.1): the glass's inner radius at height h above the inner floor. 0.0385 up to the shoulder,
// 0.034 in the neck.
float r_in(float h) {
	return NECK_INNER_R_M + (GLASS_INNER_R_M - NECK_INNER_R_M) * smoothstep(0.0, 1.0, (SHOULDER_HI_M - h) / (SHOULDER_HI_M - SHOULDER_LO_M));
}

// The xz scale that keeps a starter vertex at height h CLAMP_GAP_M inside the glass. 1 below the shoulder.
float neck_scale(float h) {
	return min(1.0, (r_in(h) - CLAMP_GAP_M) / starter_r);
}

// 6C (art-direction §5, §24.3; data-models §7): the band keeps its share of the fed column, so it reads
// at 50 g and at 200 g. It uses the fed level_m, not u_level(). A 0.8 mm floor once hooch_depth is 0.1.
// Phase 8: hooch_m when given (its grams through the fill table, art §25.8.1's two fixes).
float hooch_th() {
	if (hooch_m > 0.0) {
		return min(hooch_m, HOOCH_MAX_M);
	}
	float floor_m = 0.0008 * smoothstep(0.05, 0.10, hooch_depth);
	return min(max(hooch_depth * level_m / 3.0, floor_m), HOOCH_MAX_M);
}

// 6C: the flour and water layers on top of the kept starter, in m. 0 outside a hand feed.
float feed_h() {
	return feed_active ? max(feed_flour_m, 0.0) + max(feed_water_m, 0.0) : 0.0;
}

// A layer of flour or water on top is flat, like hooch.
float feed_flat() {
	return smoothstep(0.0, 0.002, feed_h());
}

// Liquid on top flattens the cap.
float hooch_flat() {
	return smoothstep(0.0, 0.15, hooch_depth);
}

// Height added at the cap center (it fades to 0 at the rim as 1 - r^2).
// Lumps fade out near the pole: the 48-triangle fan shares one center vertex, and lifting it
// alone draws the cap to a point (art review of 293b09c).
float cap_offset(vec2 xz, float t) {
	float c_on = crumb_on();
	float lump = lumps * LUMPS_MAX_M * (fbm3(xz * 70.0) - 0.5) * 0.5 * (1.0 - c_on);
	// 6D: a crumb is a loose pile, not a skin. Lower as it gets floury.
	lump += c_on * CRUMB_HEAP_M * (1.0 - 0.4 * crumb_dry()) * (fbm3(xz * 110.0 + 5.0) - 0.5);
	lump *= smoothstep(0.0, 0.3, length(xz) / starter_r);
	float breath = motion_k * activity * BREATH_M * sin(t * 0.9 + 1.7);
	return (dome * DOME_MAX_M + lump + breath) * (1.0 - hooch_flat()) * (1.0 - feed_flat()) * fill_k();
}

// Height where the starter meets the glass (the rim), over any feed layers.
float edge_height() {
	return u_level() + feed_h();
}

// 6C: what the tip adds to the surface at xz to keep it level with the world: up on the low side (-X), down
// on the high side, never under 1 mm above the floor. 0 when the jar stands.
float tip_term(vec2 xz) {
	return max(-tip_slope * dot(xz, tip_dir), 0.001 - edge_height());
}

// Surface height above the floor on the cap.
// 6D: a batter wets the glass, so the edge climbs it (concave) where a paste rounds over (convex).
float meniscus(vec2 xz) {
	return liquid * (1.0 - hooch_flat()) * MENISCUS_LIFT_M * smoothstep(starter_r - 0.004, starter_r, length(xz));
}

float cap_height(vec2 xz, float t) {
	float r = clamp(length(xz) / starter_r, 0.0, 1.0);
	return max(u_level() + feed_h() + (1.0 - r * r) * cap_offset(xz, t) + tip_term(xz) + meniscus(xz), low_floor(xz));
}

// Same stretch as the art contract (web strands at peak).
float stretch_amount() {
	// No web for rye: it rises as a bubbly paste, not a stretchy web (§20.3).
	return bubble_size * smoothstep(1.5, 2.3, rise) * (1.0 - step(0.001, crack));
}

vec3 grade(vec3 c) {
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return mix(vec3(l), c, grade_saturation) * grade_value;
}
