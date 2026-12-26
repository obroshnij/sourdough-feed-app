// A few clumps falling in the flour curtain (art-direction §25.1 "Flour"): 6 instances of a 20-triangle sphere in
// one MultiMesh, r 0.7 to 1.4 mm, squashed 0.75, each riding the curtain's path inside its width on its own cycle.
// The instance transforms stay identity. Opaque (D-009).
shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_back;

#include "res://src/view/shaders/noise.gdshaderinc"
#include "res://src/view/shaders/pour_common.gdshaderinc"

uniform vec3 flour_color : source_color = vec3(0.957, 0.937, 0.902);
uniform float grade_value = 1.0;

void vertex() {
	vec2 w = pour_window();
	float tf = max(fall_time(), 1e-3);
	float id = float(INSTANCE_ID);
	vec2 h0 = hash22(vec2(id, 2.9));
	vec2 h1 = hash22(vec2(id, 8.1));
	// Each clump leaves the lip on its own beat and falls the whole way.
	float tau = fract(t_now / tf * 0.8 + h0.x) * tf;
	float shown = step(w.x, tau) * step(tau, w.y);
	vec3 p = path_at(tau);
	vec3 t = normalize(vel_at(tau));
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 side = cross(t, normalize(cam - p));
	side = length(side) > 1e-5 ? normalize(side) : side_axis();
	float width = (0.015 + 0.010 * pow(tau / tf, 0.8)) * clamp(sqrt(max(rate, 0.5) / 20.0), 0.6, 1.4);
	float r = mix(0.0007, 0.0014, h0.y) * shown;
	VERTEX = p + side * (h1.x - 0.5) * 0.6 * width + VERTEX * r * vec3(1.0, 0.75, 1.0);
}

void fragment() {
	ALBEDO = flour_color * 0.94 * grade_value;
	ROUGHNESS = 1.0;
}
