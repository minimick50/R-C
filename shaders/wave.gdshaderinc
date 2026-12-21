// Shared wave function. Must match wave_height() in scripts/main.gd.
float wave_h(vec2 p, float time) {
	return sin(p.x * 0.09 + time * 0.7) * 0.3
		+ sin(p.y * 0.12 + time * 0.55) * 0.24
		+ sin((p.x + p.y) * 0.07 + time * 0.9) * 0.16
		+ sin((p.x - p.y) * 0.21 + time * 1.6) * 0.07;
}
