shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform float inner = 0.55;
uniform float shore_seed = 0.0;
uniform float shore_jit = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_h(w.xz, t) + 0.06;
}

void fragment() {
	// Broken, lacy surf that washes in and out, plus a pale shallows tint.
	vec2 uv = UV * 2.0 - 1.0;
	float a = atan(uv.y, uv.x);
	float wob = (sin(a * 3.0 + shore_seed) * 0.5 + sin(a * 7.0 + shore_seed * 2.3) * 0.3 + sin(a * 13.0 + shore_seed * 4.1) * 0.2) * shore_jit;
	float r = length(uv) - wob;
	float wash = sin(t * 0.8) * 0.02;
	float edge = smoothstep(inner - 0.03 + wash, inner + 0.02 + wash, r) * (1.0 - smoothstep(inner + 0.02 + wash, inner + 0.14, r));
	float lace = vnoise(uv * 28.0 + vec2(t * 0.2, -t * 0.15)) * vnoise(uv * 11.0 - t * 0.1);
	float foam = edge * smoothstep(0.18, 0.4, lace + edge * 0.15);
	float shallow = smoothstep(inner, inner + 0.03, r) * (1.0 - smoothstep(inner + 0.05, 0.85, r));
	ALBEDO = mix(vec3(0.3, 0.55, 0.5), vec3(0.88, 0.92, 0.9), clamp(foam * 1.4, 0.0, 1.0));
	ALPHA = clamp(foam * 0.65 + shallow * 0.25, 0.0, 0.8);
}
