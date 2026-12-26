// The splash's droplets (art-direction §25.1 "Water"): 8 instances of a 20-triangle sphere in one MultiMesh, each
// hopping 3 to 9 mm out and 2 to 8 mm up from the landing on its own cycle. The instance transforms stay identity;
// everything moves here. Opaque (D-009).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

#include "res://src/view/shaders/noise.gdshaderinc"
#include "res://src/view/shaders/pour_common.gdshaderinc"

uniform vec3 facing_color : source_color = vec3(0.639, 0.722, 0.757);
uniform vec3 grazing_color : source_color = vec3(0.392, 0.502, 0.553);
uniform float grade_value = 1.0;

const float HOP_S = 0.26;

void vertex() {
	float tf = fall_time();
	vec3 land = path_at(tf);
	float k = smoothstep(0.0, 0.08, t_start - tf) * (t_stop >= 0.0 ? 1.0 - smoothstep(tf, tf + 0.2, t_stop) : 1.0);
	float id = float(INSTANCE_ID);
	vec2 h0 = hash22(vec2(id, 1.7));
	vec2 h1 = hash22(vec2(id, 5.3));
	float cyc = t_now / HOP_S + h0.x;
	float u = fract(cyc);
	vec2 h2 = hash22(vec2(id, floor(cyc)));
	float ang = TAU * h2.x;
	float out_m = mix(0.003, 0.009, h1.x);
	float up_m = mix(0.002, 0.008, h1.y);
	float r = mix(0.00045, 0.0009, h0.y) * k * (1.0 - 0.3 * u);
	vec3 c = vec3(land.x, land_y, land.z) + vec3(cos(ang), 0.0, sin(ang)) * out_m * u
			+ vec3(0.0, up_m * 4.0 * u * (1.0 - u) + r, 0.0);
	VERTEX = c + VERTEX * r;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(facing_color, grazing_color, fres) * grade_value;
	ROUGHNESS = 0.03;
	SPECULAR = 0.75;
}
