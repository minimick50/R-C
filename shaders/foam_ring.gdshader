shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform float inner = 0.55;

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
	float r = length(uv);
	float wash = sin(t * 0.8) * 0.02;
	float edge = smoothstep(inner - 0.03 + wash, inner + 0.02 + wash, r) * (1.0 - smoothstep(inner + 0.02 + wash, inner + 0.14, r));
	float lace = vnoise(uv * 28.0 + vec2(t * 0.2, -t * 0.15)) * vnoise(uv * 11.0 - t * 0.1);
	float foam = edge * smoothstep(0.12, 0.35, lace + edge * 0.25);
	float shallow = smoothstep(inner, inner + 0.03, r) * (1.0 - smoothstep(inner + 0.05, 0.85, r));
	ALBEDO = mix(vec3(0.35, 0.72, 0.66), vec3(0.95, 0.97, 0.95), clamp(foam * 1.4, 0.0, 1.0));
	ALPHA = clamp(foam * 0.9 + shallow * 0.35, 0.0, 0.95);
}
