// Counter: pale oak butcher block (art-direction.md §2.1, §4, §17) with a soft contact ring
// and an analytic drop shadow along the key light. Strips run left to right along world x.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://src/view/shaders/noise.gdshaderinc"

// Art palette #D2C09E / #B19B76, authored here at about half the chroma: the real-time key
// adds warmth the Cycles render doesn't (counter row, art-direction.md §3).
uniform vec3 oak_light : source_color = vec3(0.855, 0.816, 0.745);
uniform vec3 oak_dark : source_color = vec3(0.737, 0.686, 0.596);
uniform sampler2D oak_detail : filter_linear_mipmap, repeat_enable;
uniform float jar_radius = 0.042;
uniform float contact_strength = 0.55;
uniform float grade_value = 1.0;
// Analytic drop shadow of the jar along the key light (world space, toward the light).
// Real shadow maps are off: on Compatibility in 4.7.2 a shadowed DirectionalLight3D lights
// about 5x too hard and clips everything (T2 measurement, Phase 2).
uniform vec3 key_dir = vec3(-0.37, 0.82, 0.44);
uniform float glass_h = 0.170;
uniform float starter_floor = 0.008;
uniform float starter_top = 0.04;
uniform float starter_r = 0.038;
uniform float lid_on = 1.0;
// The seated screw lid, from the GLB (art §24.1): skirt bottom to top, jar space.
uniform float lid_y0 = 0.15905;
uniform float lid_y1 = 0.19735;
// How much of the seated lid's shadow shows: 1 on the jar, 0 once it is carried away (JarLid).
uniform float lid_seated_k = 1.0;
uniform float drop_strength = 0.5;
// 6B, the held jar (architecture §15.4, art §24.2): where the jar stands now and how high it is lifted.
// The contact ring fades over the first 4 mm; the drop shadow follows jar_xz, softer and fainter with
// height, and is gone by 0.15 m.
uniform vec2 jar_xz = vec2(0.0);
uniform float jar_lift_m = 0.0;
// The lid resting on its spot (art §24.1): a foot ring of radius 0.0425 m at strength 0.45, about
// 5 mm wide, faded in by lid_rest_k over the last 4 mm of its set-down.
uniform vec2 lid_rest_xz = vec2(0.095, -0.085);
uniform float lid_rest_r = 0.0425;
uniform float lid_rest_strength = 0.45;
uniform float lid_rest_k = 0.0;
// Places: the painted sill (window_sill) and the proofing box's contact shade.
uniform float sill_k = 0.0;
uniform float sill_value = 1.0;
uniform vec3 sill_light : source_color = vec3(0.827, 0.792, 0.733);   // #D3CABB
uniform vec3 sill_dark : source_color = vec3(0.761, 0.722, 0.651);    // #C2B8A6
uniform float box_k = 0.0;
uniform vec4 box_rect = vec4(-0.300, -0.158, 0.300, 0.274);

float box_shade(vec2 xz) {
	vec2 c = (box_rect.xy + box_rect.zw) * 0.5;
	vec2 h = (box_rect.zw - box_rect.xy) * 0.5;
	float d = length(max(abs(xz - c) - h, 0.0));
	return mix(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.035, d), box_k);
}
uniform float glass_strength = 0.2;

varying vec3 v_world;

// How much a vertical cylinder (radius r, from height y0 to y1, on the y axis) hides the key
// light from counter point p. Soft edge that widens with height (penumbra).
float cylinder_shadow(vec2 p, vec3 l, float r, float y0, float y1, float soft_mul) {
	vec2 step_xz = l.xz / max(l.y, 0.05);
	vec2 a = p + step_xz * y0;
	vec2 b = p + step_xz * y1;
	vec2 ab = b - a;
	float t = clamp(dot(-a, ab) / max(dot(ab, ab), 1e-8), 0.0, 1.0);
	float d = length(a + ab * t);
	float soft = (0.002 + 0.06 * mix(y0, y1, t)) * soft_mul;
	return 1.0 - smoothstep(r - soft, r + soft, d);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world.xz;
	vec2 p = w - jar_xz;
	float dd = texture(oak_detail, v_world.xz / 0.36).r;
	vec3 col = mix(mix(oak_dark, sill_dark * sill_value, sill_k), mix(oak_light, sill_light * sill_value, sill_k), dd);
	float d = length(p);
	// Contact shadow: a soft ring where the glass meets the wood. Under the base the thick glass
	// passes light, so the counter seen through it stays bright. It fades as the jar leaves the wood.
	float ring = smoothstep(jar_radius * 0.55, jar_radius * 0.95, d) * (1.0 - smoothstep(jar_radius * 0.95, jar_radius * 1.7, d));
	ring *= 1.0 - smoothstep(0.0, 0.004, jar_lift_m);
	// The resting lid's foot ring: shade under the rim and about 5 mm past it.
	float d_lid = length(w - lid_rest_xz);
	float ring_lid = (1.0 - smoothstep(lid_rest_r - 0.001, lid_rest_r + 0.005, d_lid)) * lid_rest_strength * lid_rest_k;
	float contact = (1.0 - contact_strength * ring) * (1.0 - ring_lid);
	vec3 l = normalize(key_dir);
	float soft_mul = 1.0 + jar_lift_m / 0.05;
	float s_starter = cylinder_shadow(p, l, starter_r, starter_floor, starter_top, soft_mul);
	float s_glass = cylinder_shadow(p, l, jar_radius, 0.0, glass_h, soft_mul);
	float s_lid = cylinder_shadow(p, l, jar_radius, lid_y0, lid_y1, soft_mul) * lid_on * lid_seated_k;
	float lift_fade = 1.0 / ((1.0 + jar_lift_m / 0.03) * (1.0 + jar_lift_m / 0.03));
	lift_fade *= 1.0 - smoothstep(0.10, 0.15, jar_lift_m);
	float drop = max(max(s_starter, s_lid) * drop_strength, s_glass * glass_strength) * lift_fade;
	// In the box the jar's own drop shadow lies under the heat plate; the bake carries it (§19.3).
	drop *= 1.0 - box_k;
	ALBEDO = col * contact * (1.0 - drop) * box_shade(w) * grade_value;
	ROUGHNESS = mix(0.62, 0.42, dd);
	SPECULAR = 0.35;
	AO = contact;
	AO_LIGHT_AFFECT = 0.6;
}
