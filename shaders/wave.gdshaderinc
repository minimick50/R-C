// Shared wave function. Must match wave_height() in scripts/main.gd.
// squall: x, z = centre, z = radius, w = strength. Swells rise inside it.
uniform vec4 squall = vec4(0.0, 0.0, 1.0, 0.0);

float squall_f(vec2 p) {
	return squall.w * (1.0 - smoothstep(squall.z * 0.4, squall.z, distance(p, squall.xy)));
}

float wave_h(vec2 p, float time) {
	float f = squall_f(p);
	float base = sin(p.x * 0.09 + time * 0.7) * 0.3
		+ sin(p.y * 0.12 + time * 0.55) * 0.24
		+ sin((p.x + p.y) * 0.07 + time * 0.9) * 0.16
		+ sin((p.x - p.y) * 0.21 + time * 1.6) * 0.07;
	return base * (1.0 + f * 1.3) + f * sin(p.x * 0.045 + p.y * 0.03 + time * 1.05) * 0.7;
}
