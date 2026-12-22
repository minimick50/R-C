shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Painted clouds on a dome that follows the camera: soft banks with a lit side and a shaded side.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 lit : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform vec4 shade : source_color = vec4(0.62, 0.7, 0.82, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.4);
uniform float cover : hint_range(0.0, 1.0) = 0.45;
uniform float speed = 1.0;
uniform float opacity = 0.9;
uniform float stars = 0.0;

varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

float bank(vec2 uv) {
	float a = texture(noise, uv * 0.09).r;
	float b = texture(noise, uv * 0.23 + 0.31).r;
	float c = texture(noise, uv * 0.61 + 0.17).r;
	return a * 0.56 + b * 0.29 + c * 0.15;
}

void fragment() {
	vec3 d = normalize(dir);
	vec2 uv = d.xz / (max(d.y, 0.0) + 0.16);
	vec2 drift = vec2(TIME * 0.006, TIME * 0.0023) * speed;
	float cut = mix(0.68, 0.36, cover);
	float m = bank(uv + drift);
	float toward = bank(uv + drift + normalize(sun_dir.xz + 1e-3) * 0.22);
	float body = smoothstep(cut, cut + 0.09, m);
	float light = clamp(0.55 + (m - toward) * 5.0 + (1.0 - smoothstep(cut, cut + 0.2, m)) * 0.35, 0.0, 1.0);
	float glow = pow(max(dot(d, normalize(sun_dir)), 0.0), 6.0);
	vec3 col = mix(shade.rgb, lit.rgb, light) + lit.rgb * glow * 0.35;
	float a = body * opacity * smoothstep(0.015, 0.14, d.y);
	if (stars > 0.0) {
		vec2 g = d.xz / (abs(d.y) + 0.4) * 60.0;
		vec2 id = floor(g);
		float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
		float tw = 0.7 + 0.3 * sin(TIME * (1.0 + h * 3.0) + h * 40.0);
		float s = step(0.965, h) * smoothstep(0.32, 0.0, length(fract(g) - 0.5)) * tw * stars * smoothstep(0.05, 0.4, d.y) * (1.0 - a);
		col = mix(col, vec3(1.5), s / max(a + s, 1e-3));
		a = a + s;
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
