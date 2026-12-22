shader_type canvas_item;
// Streaks at the edges of the screen when Jax is really moving.

uniform float amount : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x) / TAU + 0.5;
	float n = 150.0;
	float id = floor(a * n);
	float h = hash(id + floor(TIME * 13.0 + hash(id) * 7.0) * 3.1);
	float across = abs(fract(a * n) - 0.5) * 2.0;
	float start = mix(0.92, 0.52, amount) + h * 0.22;
	float line = smoothstep(1.0, 0.2, across) * smoothstep(start, start + 0.35, r) * step(0.72, h);
	COLOR = vec4(0.86, 0.97, 1.0, line * amount * 0.34);
}
