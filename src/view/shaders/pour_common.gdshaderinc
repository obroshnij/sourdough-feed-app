// Shared by the pour streams (art-direction §25.1, architecture §18.8): one static mesh per stream, bent here from
// uniforms. The path is ballistic, P(tau) = spout + exit_vel tau + 1/2 g tau^2, and every path lies in the plane of
// exit_vel and g, so the side axis is constant. The mesh's rings (UV.y, s 0 to 1) map onto the visible window of fall
// time: it grows down from the lip as the pour starts and leaves the lip when it stops. Positions are in the mesh's
// own space: the stream nodes sit at identity under HandFeedView, whose space PourStreams' callers use.
// Only PourStreams writes these uniforms.

uniform vec3 spout = vec3(0.0, 0.2, 0.0);
uniform vec3 exit_vel = vec3(0.0, -0.1, 0.0);
uniform float gravity = 9.81;
uniform float land_y = 0.0;
// The nominal exit speed, m/s (art §25.1), for the stream's thickness. exit_vel can differ: PourStreams aims the
// landing inside the jar or the bowl, a stylized cheat.
uniform float exit_speed = 0.3;
// The shown flow, g/s (HandFeedView's smoothed rate).
uniform float rate = 20.0;
// Seconds since the pour started, and since it stopped (below 0 while pouring).
uniform float t_start = 0.0;
uniform float t_stop = -1.0;
// The stream's clock, s (set by PourStreams each frame, so tests and captures can hold it).
uniform float t_now = 0.0;

// Fall time from the spout to land_y.
float fall_time() {
	float h = max(spout.y - land_y, 0.0);
	float vy = -exit_vel.y;
	return (-vy + sqrt(vy * vy + 2.0 * gravity * h)) / gravity;
}

vec3 path_at(float tau) {
	return spout + exit_vel * tau + vec3(0.0, -0.5 * gravity * tau * tau, 0.0);
}

vec3 vel_at(float tau) {
	return exit_vel + vec3(0.0, -gravity * tau, 0.0);
}

// The visible window of fall time: [tail, head].
vec2 pour_window() {
	float tf = fall_time();
	float a = t_stop >= 0.0 ? min(t_stop, tf) : 0.0;
	float b = min(tf, max(t_start, 0.0));
	return vec2(a, max(a, b));
}

// Constant side axis, normal to the path's plane.
vec3 side_axis() {
	vec3 s = cross(exit_vel, vec3(0.0, -1.0, 0.0));
	return length(s) > 1e-6 ? normalize(s) : vec3(1.0, 0.0, 0.0);
}

// A liquid stream's radius at the spout: continuity, r0 = sqrt(Q / (rho pi v0)), Q in g/s of water.
float spout_radius() {
	return sqrt(max(rate, 0.5) * 1e-6 / (PI * max(exit_speed, 0.05)));
}

// The radius after necking at fall time tau: r0 sqrt(v0 / |v|).
float necked_radius(float tau) {
	float v0 = max(exit_speed, 0.05);
	return spout_radius() * sqrt(v0 / max(length(vel_at(tau)), v0));
}
