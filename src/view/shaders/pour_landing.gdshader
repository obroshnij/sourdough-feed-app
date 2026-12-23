// Where a liquid pour lands (art-direction §25.1 "Water"): a thin ragged crown just outside the stream, three
// ripple rings expanding and fading by scale, and a thin puddle disc. One disc mesh (UV.x angle, UV.y radius), the
// crown in the vertex shader, the ripples in the normal. Opaque with alpha scissor for the puddle's edge (D-009).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

#include "res://src/view/shaders/noise.gdshaderinc"
#include "res://src/view/shaders/pour_common.gdshaderinc"

uniform vec3 facing_color : source_color = vec3(0.639, 0.722, 0.757);
uniform vec3 grazing_color : source_color = vec3(0.392, 0.502, 0.553);
uniform float grade_value = 1.0;
// 0 with reduce motion: no crown and no ripples, only the puddle.
uniform float splash_on = 1.0;

const float DISC_R_M = 0.0185;
const float PUDDLE_R_M = 0.0175;
const vec3 RIPPLE_R_M = vec3(0.006, 0.010, 0.015);

varying float v_rho;
varying float v_puddle;
varying float v_splash;

// How much splash shows: from the head landing until a beat after the tail lands.
float splash_k(float tf) {
	float on = smoothstep(0.0, 0.08, t_start - tf);
	float off = t_stop >= 0.0 ? 1.0 - smoothstep(tf, tf + 0.25, t_stop) : 1.0;
	return on * off;
}

float puddle_k(float tf) {
	float grow = smoothstep(0.0, 0.4, t_start - tf);
	float soak = t_stop >= 0.0 ? 1.0 - smoothstep(tf, tf + 0.6, t_stop) : 1.0;
	return grow * soak;
}

void vertex() {
	float tf = fall_time();
	vec3 land = path_at(tf);
	float r_land = necked_radius(tf);
	float rho = DISC_R_M * pow(UV.y, 1.4);
	float a = UV.x * TAU;
	float k = splash_k(tf) * splash_on;
	// The crown: 2.1 r_land + 0.6 mm across, 1.1 mm high, ragged.
	float crown_r = 1.05 * r_land + 0.0003;
	float crown_w = 0.0003 + 0.35 * r_land;
	float rag = 0.7 + 0.6 * vnoise(vec2(a * 1.4 + t_now * 3.0, t_now * 17.0));
	float h = 0.0011 * k * rag * exp(-pow((rho - crown_r) / crown_w, 2.0));
	VERTEX = vec3(land.x + rho * cos(a), land_y + 0.0003 + h, land.z + rho * sin(a));
	NORMAL = vec3(0.0, 1.0, 0.0);
	v_rho = rho;
	v_puddle = puddle_k(tf);
	v_splash = k;
}

void fragment() {
	float a = UV.x * TAU;
	// Ripples: three rings drifting outward over a 0.6 s cycle, flattening as they go (0.4 mm high).
	float slope = 0.0;
	for (int i = 0; i < 3; i++) {
		float ph = fract(t_now / 0.6 + float(i) / 3.0);
		float rr = RIPPLE_R_M[i] * (0.8 + 0.4 * ph);
		float hh = 0.0004 * (1.0 - ph) * v_splash;
		float x = (v_rho - rr) / 0.0012;
		slope += hh * (-2.0 * x / 0.0012) * exp(-x * x);
	}
	vec3 n_obj = normalize(vec3(-slope * cos(a), 1.0, -slope * sin(a)));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n_obj, 0.0)).xyz);
	float edge = PUDDLE_R_M * v_puddle * (0.88 + 0.12 * vnoise(vec2(a * 1.6, 3.0)));
	ALPHA = step(v_rho, edge);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(facing_color, grazing_color, fres) * grade_value;
	ROUGHNESS = 0.03;
	SPECULAR = 0.75;
}
