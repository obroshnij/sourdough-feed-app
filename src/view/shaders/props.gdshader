// M_Prop: the 6C hand-feed props (art-direction.md §24.4), one shared material, no new textures.
// Vertex color alpha is a code, decoded with thresholds (8-bit storage): 1 oak (lid_oak_detail.png,
// triplanar in object space as lid_wood), 0.5 the flour surface (flour_tint), 0.25 the discard in the bowl
// (fill_tint), 0 plain. RGB is the albedo with AO for plain faces, a gray AO factor for the coded ones.
// UV.x is roughness, UV.y the glaze speckle amount (dark dots about 0.5 to 1 mm).
// Opaque, so the props never sort against the glass (D-009).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://src/view/shaders/noise.gdshaderinc"

uniform vec3 oak_light : source_color = vec3(0.678, 0.588, 0.439);   // #AD9670
uniform vec3 oak_dark : source_color = vec3(0.431, 0.357, 0.247);    // #6E5B3F
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// The plan's dry flour (art §9), set by HandFeedView per flour.
uniform vec3 flour_tint : source_color = vec3(0.957, 0.937, 0.902);
// The starter's tint for the discard, mixed toward hooch by the hooch's share.
uniform vec3 fill_tint : source_color = vec3(0.96, 0.92, 0.84);
// Per-renderer grade, as the lid (ViewLook.dressing_value).
uniform float grade_value = 1.0;
uniform float grade_saturation = 1.0;
// 0..1: the props coming in and going out (HandFeedView), drawn as a screen-door dither so they stay opaque.
uniform float fade = 1.0;

const vec3 SPECKLE = vec3(0.1946, 0.1441, 0.0908);   // #7A6A55, linear

varying vec3 v_pos;
varying vec3 v_nrm;

void vertex() {
	v_pos = VERTEX;
	v_nrm = NORMAL;
}

void fragment() {
	if (fade < 0.999 && hash12(floor(FRAGCOORD.xy)) >= fade) {
		discard;
	}
	float code = COLOR.a;
	// COLOR arrives linear (the GLB's values, 8 bits a channel; art-director measured it), as the
	// placeholders write it.
	vec3 rgb = COLOR.rgb;
	vec3 albedo = rgb;
	float rough = clamp(UV.x, 0.04, 1.0);
	float spec = 0.4;
	if (code > 0.75) {
		vec3 w = pow(abs(v_nrm), vec3(4.0));
		w /= w.x + w.y + w.z;
		float d = texture(grain, v_pos.zy / 0.064).r * w.x
				+ texture(grain, v_pos.xz / 0.064).r * w.y
				+ texture(grain, v_pos.xy / 0.064).r * w.z;
		albedo = mix(oak_dark, oak_light, d) * rgb;
		rough = mix(0.6, 0.4, d);
	} else if (code > 0.375) {
		float g = 0.95 + 0.07 * vnoise(v_pos.xz * 1400.0) + 0.03 * vnoise(v_pos.xz * 120.0);
		albedo = flour_tint * g * rgb;
		rough = 0.95;
		spec = 0.2;
	} else if (code > 0.125) {
		albedo = fill_tint * (0.96 + 0.05 * vnoise(v_pos.xz * 600.0)) * rgb;
		rough = 0.45;
		spec = 0.5;
	} else if (UV.y > 0.0) {
		// Round dots, 0.5 to 1 mm, about 5 per square cm: a sphere per 1.2 mm cell cut by the surface, faded
		// out under a pixel so it never sparkles (art-director's reference decode, art/godot/props_capture.gd).
		vec3 cell = floor(v_pos / 0.0012);
		float h = hash12(cell.xz + cell.y * 17.13);
		float r = length(fract(v_pos / 0.0012) - 0.5);
		float dotm = step(0.93, h) * (1.0 - smoothstep(0.26, 0.40, r));
		float far = clamp(2.0 - length(fwidth(v_pos)) / 0.0006, 0.0, 1.0);
		albedo = mix(albedo, SPECKLE * rgb, dotm * UV.y * 0.85 * far);
	}
	float l = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), albedo, grade_saturation) * grade_value;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
