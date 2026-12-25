// How rock is painted, by position in the world: used by the pieces of cliff (cliff.gdshader) and by ground that is too steep for anything to
// grow on (ground.gdshader), so that the one goes over into the other without a seam.

float rock_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float rock_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rock_hash(i), rock_hash(i + vec3(1, 0, 0)), f.x), mix(rock_hash(i + vec3(0, 1, 0)), rock_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(rock_hash(i + vec3(0, 0, 1)), rock_hash(i + vec3(1, 0, 1)), f.x), mix(rock_hash(i + vec3(0, 1, 1)), rock_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float rock_flat(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.23))) + vec4(0.0, 12.99, 78.23, 91.22)) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// up: which way the face looks. shade: how bright the stone's grain is here, 0 to 1. big: 0 close by, 1 far off. wander: rock_noise(at * vec3(0.045, 0.02, 0.045))
vec3 rock_paint(vec3 at, vec3 up, float shade, float big, float wander, vec3 r_tint, vec3 r_pale, vec3 r_deep, float r_strata, float r_bed, float r_streaks, float r_wobble) {
	// Beds of rock, a little out of level and thicker in some places than others
	float lie = at.y * r_bed + ((wander - 0.5) * 1.7 + (rock_noise(at * 0.16) - 0.5) * 0.4 + (shade - 0.5) * 0.35) * r_wobble;
	float beds = rock_flat(vec2(lie, 3.5));
	float fine = rock_flat(vec2(lie * 4.3, 9.5));
	float level = beds * 0.68 + fine * 0.32;
	vec3 c = mix(r_deep, r_tint, smoothstep(0.22, 0.50, level));
	c = mix(c, r_pale, smoothstep(0.56, 0.74, level));
	c = mix(r_tint, c, r_strata);
	// A thin dark line where one r_bed sits on the next
	float seam = 1.0 - smoothstep(0.0, 0.10 + fwidth(lie) * 1.5, abs(fract(lie * 1.7) - 0.5));
	c *= 1.0 - seam * 0.30 * r_strata * (1.0 - big * 0.6);
	c *= mix(1.0, shade * 2.0, 0.62);
	// Rain has run down the steep faces
	float along = dot(at.xz, normalize(vec2(-up.z, up.x) + 1e-4));
	float run = rock_flat(vec2(along * 0.9, at.y * 0.05)) * rock_flat(vec2(along * 0.27 + 57.0, at.y * 0.02 + 31.0));
	c *= 1.0 - r_streaks * smoothstep(0.30, 0.62, run) * (1.0 - abs(up.y)) * 0.62;
	// Broad patches of warmer and cooler rock
	c *= mix(vec3(0.86, 0.90, 0.98), vec3(1.12, 1.05, 0.96), wander);
	return c;
}
