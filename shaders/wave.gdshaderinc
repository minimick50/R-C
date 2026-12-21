// Shared wave function. Must match wave_height() in scripts/main.gd.
float wave_h(vec2 p, float time) {
	return sin(p.x * 0.18 + time * 1.1) * 0.22
		+ sin(p.y * 0.23 + time * 0.8) * 0.18
		+ sin((p.x + p.y) * 0.11 + time * 1.4) * 0.12;
}
