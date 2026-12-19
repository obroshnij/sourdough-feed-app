// PROTOTYPE, art-director (art-direction §24.7, D-116). Never loaded by the game: art/ has .gdignore,
// and art/godot/look_6d_capture.gd builds a Shader from this text. It is today's starter.gdshader with
// starter_common.gdshaderinc inlined, plus the 6D terms: the dry crumb, the wet end and low fills.
// Every addition is marked "6D". T2 ports them into the real shader and include.
// Starter body (Starter_Body). One opaque shader for every state (D-010).
// Vertex: art-direction.md §5. Fragment: the art masks with §16.4 and §16.5.
// Everything inside the glass is opaque (D-009).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://src/view/shaders/noise.gdshaderinc"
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

// Art-direction.md §5. Mirror these in jar_geometry.gd.
const float DOME_MAX_M = 0.010;
const float LUMPS_MAX_M = 0.003;
const float HOOCH_MAX_M = 0.014;
const float BREATH_M = 0.0006;
// 6D (§24.7). FOOT_TOP_M is the GLB extra starter_foot_top_m (a view uniform in T2's version).
const float FOOT_TOP_M = 0.004;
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
	return FOOT_TOP_M * smoothstep(starter_r - MENISCUS_W_M, starter_r, length(xz));
}

float shape_time(float t) {
	return time_override >= 0.0 ? time_override : t;
}

// Fed level times rise: the art contract's u_level, above the inner floor.
float u_level() {
	return level_m * rise;
}

// 6C (art-direction §5, §24.3; data-models §7): the band keeps its share of the fed column, so it reads
// at 50 g and at 200 g. It uses the fed level_m, not u_level(). A 0.8 mm floor once hooch_depth is 0.1.
float hooch_th() {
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
	return max(-tip_slope * xz.x, 0.001 - edge_height());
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


// Masks are data, not color (art-direction.md §16.3): no source_color.
uniform sampler2D side_mask : filter_linear_mipmap, repeat_enable;
uniform sampler2D top_mask : filter_linear_mipmap, repeat_enable;

// Fake translucency (§16.5b). backlight_k is a per-renderer grade.
uniform vec3 scatter_color : source_color = vec3(0.890, 0.749, 0.561);   // #E3BF8F
uniform float backlight_k = 0.35;
uniform float rim_k = 0.10;
// 1 on renderers with clearcoat. 0 drops it and lowers the cap roughness (§16.5c).
uniform float clearcoat_on = 1.0;
// Pocket normal tilt toward the pocket center (§16.4 cue 3). A per-renderer grade.
uniform float pocket_tilt = 0.35;
// Pocket contrast and cap specular: per-renderer grades. Compatibility has no AgX, and its
// Filmic curve shows more contrast in the pockets and clips the cap highlight.
uniform float pocket_k = 1.0;
uniform float cap_spec = 1.0;
uniform float cap_value = 1.0;
// Hooch is mostly sky reflection, which Compatibility draws weaker.
uniform float hooch_value = 1.0;
uniform float hooch_desat = 0.0;
// Extra lift for the dark old hooch only (weighted by dullness), so R12 moves and R10 doesn't.
uniform float hooch_dark_lift = 1.0;
// Bran flake grade (per renderer): Compatibility's Filmic pushes dark brown flakes under hue 25.
uniform float flake_k = 1.0;
uniform float flake_desat = 0.0;

const float TAP = 1.5 / 512.0;
const vec2 LIGHT_UV = vec2(-0.35, 0.94);
const vec3 FLECK_COLOR = vec3(0.2086, 0.1104, 0.0482);   // #7E5E3E, linear, every flour (§20.3)
const vec3 TINT_WHITE = vec3(0.9131, 0.8308, 0.6724);    // white_bread tint, linear
// Mold, art-direction.md §2.1 (moldy only).
const vec3 MOLD_HALO = vec3(0.9047, 0.9047, 0.8550);
const vec3 MOLD_RING = vec3(0.2747, 0.4342, 0.3712);
const vec3 MOLD_CORE = vec3(0.0284, 0.1779, 0.1301);
const vec3 MOLD_SPORE = vec3(0.0137, 0.0232, 0.0203);

varying vec3 v_pos;
varying vec3 v_nrm;
varying vec3 v_tan;
// How far the tip moved this point up the jar (tip_term, weighted as the level is), so the fragment works in
// the standing jar's heights.
varying float v_tip;

void vertex() {
	float t = shape_time(TIME);
	float w = UV2.y;
	float cap = w * (1.0 - UV2.x * UV2.x);
	float tip = w * tip_term(VERTEX.xz);
	VERTEX.y += w * (u_level() + feed_h() - authored_h) + cap * cap_offset(VERTEX.xz, t) + tip;
	// 6D low fills: under a 6 mm column the side and rim would fold under the foot. Clamp them to a
	// corner fillet instead (inactive from 30 g up).
	if (w > 0.0) {
		VERTEX.y = max(VERTEX.y + w * meniscus(VERTEX.xz), low_floor(VERTEX.xz));
	}
	v_tip = tip;
	vec3 n = NORMAL;
	if (NORMAL.y > 0.7 && w > 0.99) {
		// Macro normal of the displaced cap, from the height function.
		float e = 0.002;
		float hx = cap_height(VERTEX.xz + vec2(e, 0.0), t) - cap_height(VERTEX.xz - vec2(e, 0.0), t);
		float hz = cap_height(VERTEX.xz + vec2(0.0, e), t) - cap_height(VERTEX.xz - vec2(0.0, e), t);
		n = normalize(vec3(-hx, 2.0 * e, -hz));
		NORMAL = n;
	}
	v_pos = VERTEX;
	v_nrm = n;
	v_tan = TANGENT;
}

// m.r = F, m.a = P. Returns (air, depth 0 at the outline to 1 at the center, lip).
vec3 feature(vec4 m, float density, float size) {
	float grow = smoothstep(m.a, m.a + GROW_RAMP, density);
	float frac = (SIZE_MIN + (1.0 - SIZE_MIN) * size) * grow;
	if (frac < 0.002) {
		return vec3(0.0);
	}
	float thr = 1.0 - frac;
	float aa = min(max(fwidth(m.r), 0.01), frac * 0.5);
	float air = smoothstep(thr - aa, thr + aa, m.r);
	float depth = clamp((m.r - thr) / frac, 0.0, 1.0);
	float lip = smoothstep(thr - 0.35 * frac, thr, m.r) * (1.0 - air);
	return vec3(air, depth, lip);
}

// 6D: crumb blobs. Rounded, slightly squashed lumps of random size and turn on a jittered grid,
// allowed to overlap their neighbors; the highest dome wins, so lumps sit on and against each other
// with round, irregular outlines (never a polygon tiling, which reads as cracked mud).
// p in cells; period_x > 0 wraps x around the side. Returns the dome height 0..1 (0 = no crumb),
// the direction from the winning lump's center and its normalized radius rho (0 center, 1 edge).
float crumb_blob(vec2 p, float period_x, float rmin, float rmax, float seed, out vec2 dir, out float rho_o, out float id) {
	vec2 ip = floor(p);
	vec2 fp = p - ip;
	float best = 0.0;
	dir = vec2(0.0);
	rho_o = 1.0;
	id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = vec2(float(i), float(j));
			vec2 hid = ip + cell;
			if (period_x > 0.0) {
				hid.x = mod(hid.x, period_x);
			}
			hid += vec2(seed * 7.13, seed * 3.71);
			vec2 h = hash22(hid);
			vec2 h2 = hash22(hid + vec2(41.3, 17.9));
			float r = mix(rmin, rmax, h.y);
			vec2 dv = fp - (cell + 0.5 + (h - 0.5) * 0.8);
			// A random turn without sin or cos: a random unit vector from the hash.
			vec2 cs = normalize(hash22(hid + vec2(61.7, 23.1)) * 2.0 - 1.0 + vec2(1e-3, 0.0));
			vec2 rot = vec2(dv.x * cs.x + dv.y * cs.y, dv.y * cs.x - dv.x * cs.y);
			rot.y /= 0.72 + 0.28 * h2.y;
			float rho = length(rot) / r;
			if (rho < 1.0) {
				float hgt = sqrt(1.0 - rho * rho) * (0.75 + 0.25 * h.x);
				if (hgt > best) {
					best = hgt;
					dir = dv / max(length(dv), 1e-4);
					rho_o = rho;
					id = hash12(hid + 3.7);
				}
			}
		}
	}
	return best;
}

// Mold colonies on the cap: frayed white halo, gray-green ring, blue-green core,
// dark spores (art-direction.md §6). Returns color in rgb, coverage in a.
vec4 mold_colony(vec2 xz) {
	if (mold <= 0.0) {
		return vec4(0.0);
	}
	float f;
	float rank;
	vec2 rel;
	feature_field(xz / 0.012, 0.0, 0.22, 0.42, 3.0, f, rank, rel);
	float show = smoothstep(rank, rank + 0.1, mold * 0.9);
	float fray = 0.12 * (vnoise(xz * 2400.0) - 0.5);
	float g = f + fray;
	float halo = smoothstep(0.0, 0.12, g);
	float ring = smoothstep(0.35, 0.45, g);
	float core = smoothstep(0.62, 0.72, g);
	vec3 c = mix(MOLD_HALO, MOLD_RING, ring);
	c = mix(c, MOLD_CORE, core);
	float spores = step(0.78, vnoise(xz * 3000.0)) * ring;
	c = mix(c, MOLD_SPORE, spores * 0.8);
	return vec4(c, halo * show);
}

void fragment() {
	float t = shape_time(TIME);
	vec3 p = v_pos;
	p.y -= v_tip;
	float lvl = u_level();

	// Side vs cap, from the normal of the displaced surface (§16.3).
	vec3 n_obj = normalize(v_nrm);
	// The rounded foot is pressed into the glass corner and lit through the thick base:
	// keep its normals near horizontal so it doesn't go dark.
	if (n_obj.y < 0.0) {
		vec3 radial = normalize(vec3(p.x, 0.0, p.z) + vec3(1e-5, 0.0, 0.0));
		n_obj = normalize(mix(n_obj, radial, 0.8));
	}
	float top_w = smoothstep(0.55, 0.85, n_obj.y);
	if (top_w > 0.0) {
		float e = 0.0006;
		float hx = cap_height(p.xz + vec2(e, 0.0), t) - cap_height(p.xz - vec2(e, 0.0), t);
		float hz = cap_height(p.xz + vec2(0.0, e), t) - cap_height(p.xz - vec2(0.0, e), t);
		vec3 n_cap = normalize(vec3(-hx, 2.0 * e, -hz));
		n_obj = normalize(mix(n_obj, n_cap, top_w));
	}

	// Hooch: a liquid band on the side, a flat disc on the cap.
	float th = hooch_th();
	float band = smoothstep(lvl - th - 0.0003, lvl - th + 0.0003, p.y) * step(0.0004, th);
	float in_hooch = max(band * (1.0 - top_w), top_w * hooch_flat());
	float band_frac = clamp((p.y - (lvl - th)) / max(th, 0.0004), 0.0, 1.0);
	float hooch_mix = mix(mix(0.45, 1.0, band_frac), 1.0, top_w);

	// 6C hand feed (architecture §16.3): dry flour, then water, on the kept starter. On the side each is a
	// band above the paste; the cap shows the top one. Stirring shrinks both (T1 folds feed_mix into the
	// heights) and leaves dry streaks in the paste mid-stir.
	float fl_side = 0.0;
	float wa_side = 0.0;
	float fl_cap = 0.0;
	float wa_cap = 0.0;
	float mixing = 0.0;
	if (feed_active) {
		float f_m = max(feed_flour_m, 0.0);
		float w_m = max(feed_water_m, 0.0);
		float f_top = lvl + f_m;
		float above_paste = smoothstep(lvl - 0.0002, lvl + 0.0002, p.y);
		float above_flour = smoothstep(f_top - 0.0002, f_top + 0.0002, p.y);
		fl_side = (1.0 - top_w) * step(0.0002, f_m) * above_paste * (1.0 - above_flour);
		wa_side = (1.0 - top_w) * step(0.0002, w_m) * mix(above_paste, above_flour, step(0.0002, f_m));
		wa_cap = top_w * smoothstep(0.0002, 0.0012, w_m);
		fl_cap = top_w * smoothstep(0.0002, 0.0012, f_m) * (1.0 - wa_cap);
		mixing = 4.0 * feed_mix * (1.0 - feed_mix);
		// Under a layer the cap is flour or water, not hooch.
		in_hooch *= 1.0 - (fl_cap + wa_cap);
	}
	float layer = fl_side + wa_side + fl_cap + wa_cap;

	// Side features (bubbles pressed against the glass), §16.4.
	float stretch = stretch_amount();
	vec2 uv_side = vec2(UV.x * SIDE_REPEATS, -p.y / (SIDE_TILE_M * (1.0 + STRETCH_K * stretch)));
	vec4 ms = texture(side_mask, uv_side);
	float hfrac = clamp(p.y / max(lvl, 0.001), 0.0, 1.0);
	float big = big_bubble * (1.0 - smoothstep(0.02, 0.10, ms.a)) * 0.5;
	float size_s = clamp(bubble_size * (0.85 + 0.3 * hfrac) + big, 0.0, 1.0);
	vec3 fs = feature(ms, bubble_density, size_s);
	// 6D: no bubbles in a crumb (it can't hold gas, spec §22.4).
	float c_on = crumb_on();
	float c_dry = crumb_dry();
	float liq = liquid;
	fs.x *= 1.0 - c_on;
	float gx = texture(side_mask, uv_side + vec2(TAP, 0.0)).r - ms.r;
	float gy = texture(side_mask, uv_side - vec2(0.0, TAP)).r - ms.r;
	float facing = dot(vec2(gx, gy), LIGHT_UV) / max(length(vec2(gx, gy)), 1e-4);
	float cav_s = (0.82 + 0.22 * facing * (1.0 - fs.y * fs.y)) * (1.0 - 0.5 * fs.x * (1.0 - fs.x));
	// Small bubbles are shallow: less cavity shade.
	float depth_k = smoothstep(0.15, 0.6, size_s);
	cav_s = mix(1.0, cav_s, mix(0.55, 1.0, depth_k));
	// 6D: a soup's bubbles are shallow, clinging to the glass.
	cav_s = mix(cav_s, 1.0, 0.5 * liq);

	// Cap features (open pits), §16.4.
	float cr = cos(TOP_ROT);
	float sr = sin(TOP_ROT);
	vec2 uv_top = vec2(p.x * cr + p.z * sr, p.z * cr - p.x * sr) / TOP_TILE_M;
	vec4 mt = texture(top_mask, uv_top);
	// 6D: a batter shows its bubbles at the surface (spec §22.9): more, smaller open pinholes.
	vec3 ft = feature(mt, clamp(bubble_density * mix(0.9, 1.8, liq) + 0.08 * liq, 0.0, 1.0), bubble_size * mix(0.8, 0.45, liq));
	ft.x *= 1.0 - c_on;
	// A dry skin hides the pits (§20.3): no open pits through it.
	ft.x *= 1.0 - surface_dryness;
	float cav_t = mix(0.86 - 0.28 * ft.y, 0.97, 0.7 * liq);

	float air = mix(fs.x, ft.x, top_w) * (1.0 - in_hooch) * (1.0 - layer);
	float dep = mix(fs.y, ft.y, top_w);
	float cav = mix(cav_s, cav_t, top_w);

	// Paste: flour tint, a 0.96 to 1.02 tone from fine noise and a low mottle (§16.5a).
	vec2 tone_p = mix(vec2(UV.x * 0.2388, p.y), p.xz, top_w);
	float tone = 0.96 + 0.035 * vnoise(tone_p * 900.0) + 0.025 * vnoise(tone_p * 80.0);
	vec3 paste = tint * tone;
	vec3 flour_ratio = tint / TINT_WHITE;
	float dry = surface_dryness * top_w;
	paste = mix(paste, CRUST_COLOR * flour_ratio, dry * 0.85);
	// Fine crackle on a dry skin.
	float crackle = (1.0 - smoothstep(0.02, 0.06, cell_edge(p.xz / 0.0025))) * dry;
	paste *= 1.0 - 0.07 * crackle * (1.0 - c_on);
	// 6D: a thin batter is a little paler and grayer than the paste.
	float l_paste = dot(paste, vec3(0.2126, 0.7152, 0.0722));
	paste = mix(paste, vec3(l_paste) * 1.03, 0.14 * liq);
	// Bran flakes, 0.8 to 1.2 mm on 2.4 mm cells (§20.3). Never inside a pocket (applied below).
	vec2 fc = tone_p / 0.0024;
	vec2 fi = floor(fc);
	vec2 fo = fract(fc) - (0.25 + 0.5 * hash22(fi));
	float flake = (1.0 - smoothstep(0.16, 0.25, length(fo * vec2(1.0, 1.6)))) * step(hash12(fi + 7.0), fleck * 0.45);
	// Unhealthy: a little grayer and duller, never a new hue.
	float l = dot(paste, vec3(0.2126, 0.7152, 0.0722));
	paste = mix(paste, vec3(l) * 0.97, 0.15 * dullness);

	paste *= mix(1.0, cap_value, top_w);
	vec3 pocket = POCKET_COLOR * flour_ratio;
	pocket = mix(vec3(dot(pocket, vec3(0.2126, 0.7152, 0.0722))), pocket, 1.25);
	// 6D: pinholes in a batter are shallow, lighter than a paste's pits.
	pocket = mix(pocket, paste * 0.97, 0.45 * liq * top_w);
	vec3 flake_col = mix(FLECK_COLOR, vec3(dot(FLECK_COLOR, vec3(0.2126, 0.7152, 0.0722))), flake_desat);
	paste = mix(paste, flake_col, flake * 0.85 * flake_k * (1.0 - air));
	vec3 albedo = mix(paste, pocket, air * (0.55 + 0.35 * dep) * pocket_k);
	albedo *= mix(1.0, cav, air * pocket_k);

	// 6D: the dry crumb (art-direction §24.7). Rounded lumps of 2 to 6 mm piled on each other, two
	// sizes, with shadowed gaps between them. The damp end (crumb 0.5) has the darkest gaps; at the
	// floury end (crumb 1) loose flour fills the gaps and dusts the tops. On the side the lumps press
	// flat against the glass, so their domes are lower there.
	vec2 crumb_n = vec2(0.0);
	if (c_on > 0.0) {
		// The two layers sit on grids turned against each other, so no rows line up.
		vec2 cp_cap = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * p.xz / CRUMB_CELL_M;
		vec2 cp_side = vec2(UV.x * CRUMB_SIDE_N, -p.y / (0.2388 / CRUMB_SIDE_N));
		vec2 fp_cap = mat2(vec2(0.57, -0.82), vec2(0.82, 0.57)) * p.xz / CRUMB_FINE_M + 11.0;
		vec2 fp_side = vec2(UV.x * CRUMB_SIDE_FINE_N, -p.y / (0.2388 / CRUMB_SIDE_FINE_N)) + vec2(0.0, 11.0);
		bool on_cap = top_w > 0.5;
		vec2 d1; float rho1; float id1;
		vec2 d2; float rho2; float id2;
		float h1 = crumb_blob(on_cap ? cp_cap : cp_side, on_cap ? 0.0 : CRUMB_SIDE_N, 0.42, 0.66, 1.0, d1, rho1, id1);
		float h2 = 0.5 * crumb_blob(on_cap ? fp_cap : fp_side, on_cap ? 0.0 : CRUMB_SIDE_FINE_N, 0.45, 0.70, 2.0, d2, rho2, id2);
		bool big = h1 >= h2;
		float hc = max(h1, h2);
		vec2 dc = big ? d1 : d2;
		float rc = big ? rho1 : rho2;
		float idc = big ? id1 : id2;
		// Dome slope for the normal (a sphere cap, clamped), lower on the side.
		float slope = rc / sqrt(max(1.0 - rc * rc, 0.08));
		crumb_n = dc * min(slope, 2.2) * mix(0.30, 0.80, top_w) * (big ? 1.0 : 0.6) * (1.0 - 0.25 * c_dry);
		// Dry dough color: the paste's own tint, a touch warmer at the damp end and paler as it gets
		// floury (never gray, never white). Each lump varies a little.
		vec3 crumb_col = tint * tone * mix(vec3(0.95, 0.925, 0.88), vec3(1.03), c_dry) * (0.95 + 0.09 * idc);
		crumb_col *= mix(1.0, cap_value, top_w);
		float cl = dot(crumb_col, vec3(0.2126, 0.7152, 0.0722));
		// Unhealthy on a crumb: grayer and duller than on a paste, never a new hue.
		crumb_col = mix(crumb_col, vec3(cl) * 0.94, 0.30 * dullness);
		crumb_col = mix(crumb_col, CRUST_COLOR * flour_ratio, surface_dryness * top_w * 0.4);
		crumb_col = mix(crumb_col, flake_col, flake * 0.85 * flake_k);
		// Crevice shading: darker low on each dome, where lumps meet.
		float ao = mix(mix(0.66, mix(0.80, 0.74, top_w), c_dry), 1.0, smoothstep(0.0, 0.55, hc));
		vec3 crumb_alb = crumb_col * ao;
		// Gaps between the lumps: a warm shadow at the damp end, pale loose flour at the floury end.
		float gap = 1.0 - smoothstep(0.0, 0.08, hc);
		vec3 gap_col = mix(tint * mix(0.46, 0.52, top_w) * (1.0 - 0.2 * dullness), tint * 1.0, 0.75 * c_dry);
		crumb_alb = mix(crumb_alb, gap_col, gap);
		// Loose flour dusting the tops at the floury end.
		float dust = c_dry * smoothstep(0.5, 0.85, vnoise(tone_p * 1600.0)) * mix(0.35, 1.0, top_w);
		crumb_alb = mix(crumb_alb, tint * 1.08, dust * 0.45);
		crumb_n *= 1.0 - gap;
		albedo = mix(albedo, crumb_alb, c_on);
	}

	// Hooch ignores the flour (§20.3): dark hooch stays a time cue on every flour.
	vec3 hooch_col = mix(HOOCH_COLOR, HOOCH_OLD_COLOR, 0.6 * dullness);
	hooch_col = mix(hooch_col, vec3(dot(hooch_col, vec3(0.2126, 0.7152, 0.0722))), hooch_desat) * mix(hooch_value, hooch_value * hooch_dark_lift, dullness);
	albedo = mix(albedo, hooch_col, in_hooch * hooch_mix);

	// Rye cracks on the cap: a few wide, moist splits in pocket tone, about 16 mm apart (§20.3).
	vec2 cp = p.xz + (vec2(vnoise(p.xz * 90.0), vnoise(p.xz * 90.0 + 17.0)) - 0.5) * 0.012;
	float ce = cell_edge(cp / 0.016);
	float cw = crack * 0.075 * mix(0.12, 1.0, smoothstep(0.38, 0.62, vnoise(p.xz * 70.0)));
	float con = step(0.001, crack) * top_w * (1.0 - in_hooch);
	float fissure = (1.0 - smoothstep(cw * 0.35, cw, ce)) * con;
	float shoulder = (1.0 - smoothstep(cw, cw * 2.2, ce)) * con;
	albedo = mix(albedo, pocket, fissure * 0.85 + shoulder * 0.25);
	albedo *= mix(1.0, cav_t, fissure);

	vec4 colony = mold_colony(p.xz) * top_w;
	albedo = mix(albedo, colony.rgb, colony.a);

	// The feed layers (6C). Dry flour is matte with a fine grain; water over flour reads as wet flour.
	float dry_flour = fl_side + fl_cap;
	float water = wa_side + wa_cap;
	if (feed_active) {
		float grain = 0.95 + 0.07 * vnoise(tone_p * 1400.0) + 0.03 * vnoise(tone_p * 120.0);
		vec3 flour_col = feed_flour_tint * grain;
		vec3 wet_col = mix(feed_flour_tint * 0.74, vec3(0.60, 0.58, 0.54), 0.2) * (0.98 + 0.04 * vnoise(tone_p * 300.0));
		// Mid-stir: dry streaks and clumps in the paste, gone as the stir ends.
		float streak = mixing * smoothstep(0.52, 0.72, vnoise(tone_p * 240.0 + 13.0)) * (1.0 - layer) * (1.0 - in_hooch);
		albedo = mix(albedo, flour_col, max(dry_flour, streak * 0.8));
		albedo = mix(albedo, wet_col, water);
	}

	// Gloss (§16.5a and c). The side touches the glass, its gloss lives in the pockets.
	float r_cap = mix(0.55, 0.24, sheen) - 0.06 * (1.0 - clearcoat_on);
	float rough = mix(0.62, r_cap, top_w);
	rough = mix(rough, 0.18, air);
	rough = mix(rough, 0.8, dry);
	rough = mix(rough, 0.04, in_hooch);
	rough = mix(rough, 0.9, colony.a);
	rough = mix(rough, 0.92, dry_flour);
	rough = mix(rough, 0.08, water);
	// 6D: a soup is wet glass-smooth; a crumb is matte.
	rough = mix(rough, mix(0.34, 0.10, top_w), liq * (1.0 - in_hooch) * (1.0 - layer));
	rough = mix(rough, mix(0.82, 0.93, top_w), c_on * (1.0 - colony.a) * (1.0 - layer));

	// Pocket normal tilt toward the pocket center (§16.4 cue 3): the glint lands on the lower
	// wall and follows the camera. TANGENT points along +UV.x, the mask's +u.
	float g_len = length(vec2(gx, gy));
	if (top_w < 1.0 && g_len > 1e-4) {
		vec2 g = vec2(gx, gy) / g_len;
		vec3 t_raw = v_tan - n_obj * dot(v_tan, n_obj);
		vec3 tan_u = dot(t_raw, t_raw) > 1e-6 ? normalize(t_raw) : normalize(vec3(-n_obj.z, 0.0, n_obj.x));
		vec3 up_t = normalize(vec3(0.0, 1.0, 0.0) - n_obj * n_obj.y);
		float tilt = pocket_tilt * fs.x * (1.0 - fs.y) * (1.0 - top_w) * (1.0 - in_hooch) * smoothstep(0.0, 0.03, g_len) * mix(0.3, 1.0, depth_k);
		n_obj = normalize(n_obj + (tan_u * g.x + up_t * g.y) * tilt);
	}
	// 6D: each crumb is a low dome (crumb_n from the lumps above). Gone under a feed layer.
	if (c_on > 0.0) {
		vec3 t_raw2 = v_tan - n_obj * dot(v_tan, n_obj);
		vec3 tan_c = dot(t_raw2, t_raw2) > 1e-6 ? normalize(t_raw2) : normalize(vec3(-n_obj.z, 0.0, n_obj.x));
		vec3 up_c = normalize(vec3(0.0, 1.0, 0.0) - n_obj * n_obj.y + vec3(0.0, 1e-4, 0.0));
		vec2 dsum = crumb_n * c_on * (1.0 - layer);
		vec3 side_t = tan_c * dsum.x - up_c * dsum.y;
		vec3 cap_t = vec3(dsum.x, 0.0, dsum.y);
		n_obj = normalize(n_obj + mix(side_t, cap_t, top_w));
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * n_obj));
	ALBEDO = grade(albedo);
	ROUGHNESS = rough;
	SPECULAR = mix(mix(mix(mix(0.3, 0.5 * cap_spec, top_w), 0.5, max(max(air, in_hooch), water)), 0.2, dry_flour), 0.22, c_on);
	CLEARCOAT = clearcoat_on * sheen * mix(0.25, 0.6, top_w) * (1.0 - dry) * (1.0 - colony.a) * (1.0 - layer) * (1.0 - c_on);
	CLEARCOAT_ROUGHNESS = 0.08;
	float thru = (1.0 - 0.75 * air) * (1.0 - in_hooch) * (1.0 - dry) * (1.0 - colony.a);
	// 6D: a crumb is opaque (no scatter); a soup lets more light through.
	thru *= (1.0 - 0.6 * c_on) * (1.0 + 0.6 * liq);
	BACKLIGHT = scatter_color * backlight_k * thru;
	RIM = rim_k * (1.0 - 0.75 * air) * (1.0 - in_hooch) * (1.0 - 0.6 * c_on);
	RIM_TINT = 0.5;
}
