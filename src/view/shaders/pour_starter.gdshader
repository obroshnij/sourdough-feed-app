// The discard: starter poured from the tipped jar into the bowl (art-direction §25.1 "Starter"). A heavy glossy rope,
// a flat tongue over the lip, slow bulges, stretched bubbles, and a coil on the pile. One tube: the first 3/4 of the
// rings follow the fall, the last 1/4 lie on the coil once it lands, and the last ring closes the end. Opaque (D-009).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

#include "res://src/view/shaders/noise.gdshaderinc"
#include "res://src/view/shaders/pour_common.gdshaderinc"

// The paste's own color (HandFeedView's FILL_BASE x the state's tint, as the bowl's pile), and its bubbles.
uniform vec3 paste_color : source_color = vec3(0.898, 0.827, 0.663);
uniform vec3 bubble_color : source_color = vec3(0.769, 0.667, 0.502);
// Coil turns on the pile, 0 to 1.8, growing with the grams poured.
uniform float coil_turns = 0.0;
uniform float clearcoat_on = 1.0;
uniform float grade_value = 1.0;

const float FALL_RINGS = 0.75;

varying float v_dep;
varying float v_circ;

void vertex() {
	vec2 w = pour_window();
	float tf = fall_time();
	float v0 = max(exit_speed, 0.03);
	// 11 mm thick at the lip whatever the rate (art §25.1), a little fuller at a fast pour.
	float r_lip = 0.0055 * clamp(sqrt(max(rate, 0.5) / 20.0), 0.95, 1.15);
	vec3 s_ax = side_axis();
	float a = UV.x * TAU;
	float k = UV.y / FALL_RINGS;
	vec3 p;
	vec3 t;
	vec3 sa;
	vec3 ba;
	float r;
	vec2 sc = vec2(1.0);
	if (UV.y <= FALL_RINGS) {
		float tau = mix(w.x, w.y, k);
		p = path_at(tau);
		vec3 v = vel_at(tau);
		t = normalize(v);
		sa = s_ax;
		ba = normalize(cross(t, sa));
		// A viscous rope thins less than water: exponent 0.35, floor 0.66.
		r = r_lip * max(pow(v0 / max(length(v), v0), 0.35), 0.66);
		float d = distance(p, spout);
		// The tongue over the lip: 1.40 x wide, 0.72 x thick, easing out over about 14 mm.
		float tongue = exp(-d / 0.014);
		sc = vec2(mix(1.0, 1.40, tongue), mix(1.0, 0.72, tongue));
		// Slow bulges: 9% at 31 mm and 6% at 13 mm, traveling down, plus 5% noise.
		r *= 1.0 + 0.09 * sin(TAU * (d / 0.031) - t_now * 2.2) + 0.06 * sin(TAU * (d / 0.013) - t_now * 4.1)
				+ 0.10 * (vnoise(vec2((t_now - tau) * 6.0, 1.3)) - 0.5);
		v_dep = t_now - tau;
	} else {
		// The coil, once the head has landed: a helix from the landing point, radius 6.8 to 9 mm, sinking 1.3 rope
		// radii per turn, flattened 18%.
		float c = (UV.y - FALL_RINGS) / (1.0 - FALL_RINGS);
		float landed = step(tf - 1e-4, w.y);
		float turns = coil_turns * landed;
		vec3 land = path_at(w.y);
		vec3 vin = vel_at(w.y);
		vec2 hin = length(vin.xz) > 1e-5 ? normalize(vin.xz) : vec2(1.0, 0.0);
		float rr = mix(0.0068, 0.009, c);
		float th = c * turns * TAU;
		vec2 dir0 = vec2(-hin.y, hin.x);
		vec2 center = land.xz - dir0 * 0.0068;
		float ang0 = atan(dir0.y, dir0.x);
		vec2 radial = vec2(cos(ang0 + th), sin(ang0 + th));
		r = r_lip * 0.66;
		float y = land_y + r * 0.82 - 1.3 * r * c * turns;
		vec3 coil_p = vec3(center.x + radial.x * rr, y, center.y + radial.y * rr);
		// Before it lands, these rings close the head where it is, across the fall.
		p = mix(land, coil_p, landed);
		vec3 t_head = normalize(vin);
		sa = landed > 0.5 ? vec3(radial.x, 0.0, radial.y) : s_ax;
		ba = landed > 0.5 ? vec3(0.0, 1.0, 0.0) : normalize(cross(t_head, s_ax));
		sc = landed > 0.5 ? vec2(1.0, 0.82) : vec2(1.0);
		// The end closes: the last rings shrink to a point.
		r *= 1.0 - smoothstep(0.85, 1.0, c);
		r *= mix(1.0 - c, 1.0, landed);
		// After the tail lands, the coil sinks into the pile over 0.4 s.
		float sink = t_stop >= 0.0 ? smoothstep(tf, tf + 0.4, t_stop) : 0.0;
		r *= 1.0 - sink;
		p.y -= sink * r_lip;
		v_dep = t_now - w.y - c * 0.3;
	}
	VERTEX = p + r * (cos(a) * sa * sc.x + sin(a) * ba * sc.y);
	NORMAL = normalize(cos(a) * sa / sc.x + sin(a) * ba / sc.y);
	v_circ = TAU * r_lip;
}

void fragment() {
	// Stretched bubbles: cells about 2.5 mm around by 18 mm along, carried with the paste.
	vec2 q = vec2(UV.x * v_circ / 0.0025, v_dep * 0.9 / 0.018);
	vec2 cell = floor(q);
	vec2 f = fract(q) - 0.5;
	float h = hash12(cell + vec2(4.0, 9.0));
	float bub = (1.0 - smoothstep(0.25, 0.38, length(f * vec2(1.0, 1.3)))) * step(h, 0.3);
	vec3 col = mix(paste_color, bubble_color, 0.85 * bub);
	NORMAL = normalize(NORMAL - 0.25 * bub * normalize(vec3(f.x, f.y, 0.0) + vec3(1e-4)));
	ALBEDO = col * grade_value;
	ROUGHNESS = mix(0.26, 0.10, bub);
	SPECULAR = 0.5;
	CLEARCOAT = 0.3 * clearcoat_on;
	CLEARCOAT_ROUGHNESS = 0.12;
}
