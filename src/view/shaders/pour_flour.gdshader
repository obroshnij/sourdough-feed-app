// Flour from a bag (art-direction §25.1 "Flour"): a soft powdery curtain, 15 mm wide at the lip to 25 mm at the
// landing, turned toward the camera about its path, with frayed edges, streaks and gaps carried down with the flow.
// Alpha scissor keeps it in the opaque pass (D-009). Procedural noise, no texture.
shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;

#include "res://src/view/shaders/noise.gdshaderinc"
#include "res://src/view/shaders/pour_common.gdshaderinc"

uniform vec3 flour_color : source_color = vec3(0.957, 0.937, 0.902);
uniform float grade_value = 1.0;

varying float v_dep;
varying float v_f;

// The curtain's width at fall fraction f, by the flow.
float curtain_w(float f) {
	return (0.015 + 0.010 * pow(f, 0.8)) * clamp(sqrt(max(rate, 0.5) / 20.0), 0.6, 1.4);
}

void vertex() {
	vec2 w = pour_window();
	float tau = mix(w.x, w.y, UV.y);
	float tf = max(fall_time(), 1e-3);
	vec3 p = path_at(tau);
	vec3 t = normalize(vel_at(tau));
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 to_cam = normalize(cam - p);
	vec3 side = cross(t, to_cam);
	side = length(side) > 1e-5 ? normalize(side) : side_axis();
	vec3 face = normalize(cross(side, t));
	float f = tau / tf;
	float width = curtain_w(f);
	float x = UV.x - 0.5;
	float d = distance(p, spout);
	// A slight bow toward the camera (22% of the width) and a 1.2 mm sway on an 18 mm wavelength.
	float bow = 0.22 * width * (1.0 - 4.0 * x * x);
	float sway = 0.0012 * sin(TAU * d / 0.018 - t_now * 7.0);
	VERTEX = p + side * (x * width + sway) + face * bow;
	NORMAL = normalize(face - side * (8.0 * x * 0.22));
	v_dep = t_now - tau;
	v_f = f;
}

void fragment() {
	// Along the flow in about cm, keyed by when it left the lip, so the pattern falls with the flour.
	float c = v_dep * 90.0;
	float ax = abs(UV.x - 0.5) * 2.0;
	float edge = vnoise(vec2(UV.x * 4.0, c * 0.35));
	float streak = vnoise(vec2(UV.x * 24.0, c * 0.9));
	float gaps = vnoise(vec2(UV.x * 9.0, c * 2.2));
	// The solid core: 42% of the width at the lip to 10% at the bottom; the fray widens as it falls.
	float core = mix(0.42, 0.10, v_f);
	float fray = ax + (edge - 0.5) * mix(0.3, 0.9, v_f);
	float a = 1.0 - smoothstep(core, 1.0, fray);
	a *= mix(1.0, smoothstep(0.15, 0.45, gaps), smoothstep(0.1, 0.8, v_f) * smoothstep(0.2, 0.7, ax + 0.3));
	ALPHA = a + 0.25 * (streak - 0.5);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = flour_color * (1.0 - 0.12 * smoothstep(0.4, 0.9, streak)) * grade_value;
	ROUGHNESS = 1.0;
}
