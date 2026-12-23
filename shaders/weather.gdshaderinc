// What the sky does to the land: the shadows of drifting clouds, and what has settled on everything that faces up.
// Set for each world in scripts/world/grade.gd; both are switched off indoors.

global uniform vec4 cloud_shade;      // how dark, how large (1 / metres), and which way they drift (x and z, metres a second)

float w_noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = vec4(i, i + 1.0) * 0.1031;
	vec4 q = fract(vec4(h.x * 1.37 + h.y * 71.7, h.z * 1.37 + h.y * 71.7, h.x * 1.37 + h.w * 71.7, h.z * 1.37 + h.w * 71.7) * 7.13);
	q = fract(q * (q + 31.71) * 5.37);
	return mix(mix(q.x, q.y, f.x), mix(q.z, q.w, f.x), f.y);
}

// How a place is lit under the clouds just now: white in the open, dimmer and bluer in the shadow of one
vec3 under_clouds(vec3 at) {
	if (cloud_shade.x <= 0.0 || at.y > 500.0) {
		return vec3(1.0);
	}
	vec2 p = (at.xz - cloud_shade.zw * TIME) * cloud_shade.y;
	float n = w_noise(p) * 0.62 + w_noise(p * 2.3 + 17.0) * 0.27 + w_noise(p * 5.1 + 5.0) * 0.11;
	float s = smoothstep(0.50, 0.66, n) * cloud_shade.x;
	return vec3(1.0) - vec3(1.0, 0.86, 0.62) * s;
}
