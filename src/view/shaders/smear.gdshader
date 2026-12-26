// Overflow smear (Overflow_Smear, art-direction §25.8.1, D-131): starter that rose over the brim and ran down the
// outside of the glass. Three runs on one thin shell, revealed from the sim's spilled grams, wet cream drying to
// the liner's dried color. Only the paste's own tint: never mold, streak colors or fuzz (hard rules 2 and 5).
// Alpha scissor keeps it in the opaque pass (D-009). Mesh UV: u = (run + 0.02 + 0.96 x across) / 3, across 0..1
// left to right seen from outside; v = 0 under the lid skirt to 1 on the counter, by arc length.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

#include "res://src/view/shaders/noise.gdshaderinc"

// State, set only by StarterUniforms.apply_smear() from VisualParams (same names).
uniform vec3 tint : source_color = vec3(0.96, 0.92, 0.84);
uniform float spill_g = 0.0;
uniform float spill_dry = 0.0;
// View only: the per-renderer grade and clearcoat (ViewLook), as on the starter.
uniform float grade_saturation = 1.0;
uniform float grade_value = 1.0;
uniform float clearcoat_on = 1.0;
// Look checks only (the dev scrubber's --smear-pinholes=0 A/B): 1 in the game.
uniform float pinholes : hint_range(0.0, 1.0) = 1.0;

// The mesh contract (art §25.8.1). Mirror these in jar_geometry.gd (tests/unit/view/test_smear.gd).
const float SMEAR_LENGTH_M = 0.16576;
const float SMEAR_RUN_WIDTH_RAD = 0.5235988;
// The reveal, accepted by the scientist: run k reaches v = L_k x clamp((spill_g - s_k) / span_k, 0, 1).
const vec3 SMEAR_L = vec3(0.90, 0.575, 0.30);
const vec3 SMEAR_START_G = vec3(0.0, 10.0, 30.0);
const vec3 SMEAR_SPAN_G = vec3(40.0, 60.0, 80.0);
const float SMEAR_BIG_FROM_G = 150.0;
const float SMEAR_BIG_SPAN_G = 150.0;
// The liner's dried film (art §16.5e), and the paste's wet height for the rounded profile.
const vec3 DRIED = vec3(0.7605, 0.6939, 0.5776);
const float WET_H_M = 0.0012;
// Pinholes read lighter than the paste, never darker (art §25.9.7): dark specks on starter look like mold spores.
// A hole's core is wet paste catching the light, so its albedo is lifted a little, never cut. While wet the dent
// leans the normal half as far as the first build (0.8 at 8fc3aa1): the lower wall leans up into the light and its
// glossy rim is the bright lip, the side walls lean half that, and the upper wall stays flat, so no side of a hole
// sinks into a speck at any turn. Dry, the pits are flat and only a touch lighter. Art's floor, measured lit: a
// hole at 0.80 of the paste wet and 0.90 dry, or lighter.
const float PIT_CORE_GAIN = 1.06;
const float PIT_DENT = 0.4;
const float PIT_SIDE = 0.5;

varying vec3 v_t;
varying vec3 v_d;
varying float v_w;

void vertex() {
	// The across direction (to the right seen from outside) and the down-the-glass direction, in view space.
	vec3 n = normalize(NORMAL);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-6, 0.0, 0.0));
	vec3 d = normalize(cross(t, n));
	v_t = normalize((MODELVIEW_MATRIX * vec4(t, 0.0)).xyz);
	v_d = normalize((MODELVIEW_MATRIX * vec4(d, 0.0)).xyz);
	// One run's physical width at this radius, in m.
	v_w = 0.96 * SMEAR_RUN_WIDTH_RAD * length(VERTEX.xz);
}

float reach(int k) {
	float l = SMEAR_L[k];
	if (k == 0) {
		l += 0.10 * clamp((spill_g - SMEAR_BIG_FROM_G) / SMEAR_BIG_SPAN_G, 0.0, 1.0);
	}
	return l * clamp((spill_g - SMEAR_START_G[k]) / SMEAR_SPAN_G[k], 0.0, 1.0);
}

vec3 grade(vec3 c) {
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return mix(vec3(l), c, grade_saturation) * grade_value;
}

void fragment() {
	float ur = UV.x * 3.0;
	int k = clamp(int(floor(ur)), 0, 2);
	float across = (fract(ur) - 0.02) / 0.96;
	float v = UV.y;
	float l = reach(k);
	float seed = float(k) * 7.31;
	// Shape (art §25.8.1's table), with r along the run's current reach, so the bulb and the round end ride the
	// front as it grows. The squeeze under the skirt stays at the top, in v.
	float r = v / max(l, 1e-4);
	float x = across - 0.5 - 0.08 * (vnoise(vec2(v * 7.0, seed)) - 0.5);
	float hw = 0.24 - 0.12 * clamp(r, 0.0, 1.0)
			+ 0.20 * (1.0 - smoothstep(0.0, 0.11, v))
			+ 0.05 * exp(-pow((r - 0.92) / 0.05, 2.0))
			+ 0.07 * (vnoise(vec2(v * 90.0, seed + 3.0)) - 0.5);
	float hw_m = hw * v_w;
	// A round end: a half disc as long as the run is wide at its front.
	float cap_v = hw_m / SMEAR_LENGTH_M;
	float e = max(v - (l - cap_v), 0.0) / max(cap_v, 1e-5);
	float xn = x / hw;
	float d2 = xn * xn + e * e;
	float inside = step(d2, 1.0) * step(1e-4, l);

	// Wet profile sqrt(1 - d^2): slopes along across and down, in m per m.
	float prof = sqrt(max(1.0 - d2, 0.02));
	float flat_k = 1.0 - 0.4 * spill_dry;
	float sx = -WET_H_M * flat_k * xn / (hw_m * prof);
	float sy = -WET_H_M * flat_k * e / (max(cap_v, 1e-5) * SMEAR_LENGTH_M * prof);

	// Pinholes while wet: about 2 mm cells, a hole in about 1 cell in 4, radius 0.25 to 0.45 mm, only where the run
	// is over 2 mm wide and away from its ragged edge. Dry, they stay as faint pits at half the strength.
	vec2 pm = vec2(x * v_w, v * SMEAR_LENGTH_M) / 0.002;
	vec2 cell = floor(pm);
	float pit = 0.0;
	vec2 pit_slope = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			if (hash12(c + vec2(seed + 5.0, 3.0)) > 0.25) {
				continue;
			}
			vec2 rel = (pm - (c + 0.2 + 0.6 * hash22(c + vec2(seed, 11.0)))) * 0.002;
			float rad = mix(0.00025, 0.00045, hash12(c + vec2(19.0, seed)));
			float q = length(rel) / rad;
			if (q < 1.0 && 1.0 - q * q > pit) {
				pit = 1.0 - q * q;
				// The bowl's wall: flat at the center, steepest at the rim, pointing out of the hole.
				pit_slope = q * rel / max(length(rel), 1e-6);
			}
		}
	}
	float where = step(0.002, 2.0 * hw_m) * (1.0 - smoothstep(0.55, 0.7, sqrt(d2)));
	where *= pinholes;
	pit *= where;
	float dry_half = mix(1.0, 0.5, spill_dry);
	float pit_k = pit * dry_half;
	// A shallow dent while wet: the height rises away from the hole's center, so the normal leans into it. Only the
	// lower wall (pit_slope.y > 0, further down the glass) leans, up; the side walls at PIT_SIDE.
	// Faded where the run wraps out of sight: a hole seen edge-on can't be seen, and a leaning normal there turned
	// away from the camera and shaded a black pixel.
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float dent = PIT_DENT * where * (1.0 - spill_dry) * smoothstep(0.15, 0.35, facing);
	sx += dent * PIT_SIDE * pit_slope.x;
	sy += dent * max(pit_slope.y, 0.0);

	vec3 col = mix(tint, DRIED, spill_dry);
	col *= 1.0 + (PIT_CORE_GAIN - 1.0) * pit_k;
	// Glossy toward the rim, the bright lip; the core keeps the paste's own sheen.
	float lip = length(pit_slope) * where;
	float rough = mix(mix(0.22, 0.8, spill_dry), 0.12, lip * (1.0 - spill_dry));

	vec3 n = normalize(NORMAL - sx * v_t - sy * v_d);
	NORMAL = FRONT_FACING ? n : -n;
	ALPHA = inside;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = grade(col);
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	CLEARCOAT = clearcoat_on * 0.35 * (1.0 - spill_dry);
	CLEARCOAT_ROUGHNESS = 0.1;
}
