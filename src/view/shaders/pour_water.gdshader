// Water from the jug, and the hooch from the tipped jar (art-direction §25.1 "Water"): a ballistic tube that leaves
// the spout flattened, necks as it speeds up and wobbles more toward the bottom. Opaque (D-009). The hooch uses the
// same tube in its own colors.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

#include "res://src/view/shaders/noise.gdshaderinc"
#include "res://src/view/shaders/pour_common.gdshaderinc"

// Wobble gain, 0 to 1.
uniform float wobble = 1.0;
// Albedo by fresnel, facing to grazing, and the flow streaks' color (art: #A3B8C1, #64808D, #EEF4F6).
uniform vec3 facing_color : source_color = vec3(0.639, 0.722, 0.757);
uniform vec3 grazing_color : source_color = vec3(0.392, 0.502, 0.553);
uniform vec3 streak_color : source_color = vec3(0.933, 0.957, 0.965);
uniform float grade_value = 1.0;

varying float v_dep;
varying vec3 v_side;

void vertex() {
	vec2 w = pour_window();
	float tau = mix(w.x, w.y, UV.y);
	vec3 p = path_at(tau);
	vec3 v = vel_at(tau);
	vec3 t = normalize(v);
	vec3 s = side_axis();
	vec3 b = normalize(cross(t, s));
	float speed = max(length(v), max(exit_speed, 0.05));
	float r = necked_radius(tau);
	float d = distance(p, spout);
	// Flattened off the spout: 1.45 x by 0.70 x, easing to round over about 16 mm.
	float flat_k = exp(-d / 0.016);
	vec2 sc = vec2(mix(1.0, 1.45, flat_k), mix(1.0, 0.70, flat_k));
	// Rayleigh-Plateau wobble: wavelength 9 r, traveling down at the local speed, 0 at the spout to 0.11.
	float tf = max(fall_time(), 1e-3);
	float amp = 0.11 * smoothstep(0.0, 1.0, tau / tf) * clamp(10.0 / max(rate, 0.5), 0.5, 1.5) * wobble;
	float wl = 9.0 * r;
	r *= 1.0 + amp * sin(TAU * (d - speed * t_now) / wl);
	float a = UV.x * TAU;
	VERTEX = p + r * (cos(a) * s * sc.x + sin(a) * b * sc.y);
	NORMAL = normalize(cos(a) * s / sc.x + sin(a) * b / sc.y);
	v_dep = t_now - tau;
	v_side = (MODELVIEW_MATRIX * vec4(t, 0.0)).xyz;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 col = mix(facing_color, grazing_color, fres);
	// Flow streaks, carried with the water: keyed by when it left the spout.
	float n = vnoise(vec2(UV.x * 6.0, v_dep * 28.0));
	col = mix(col, streak_color, 0.4 * smoothstep(0.55, 0.9, n));
	NORMAL = normalize(NORMAL + 0.12 * (n - 0.5) * normalize(v_side));
	ALBEDO = col * grade_value;
	ROUGHNESS = 0.03;
	SPECULAR = 0.75;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.02;
}
