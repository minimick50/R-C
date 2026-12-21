shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform float inner = 0.55;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_h(w.xz, t) + 0.06;
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float band = fract(r * 5.0 - t * 0.35);
	float ring = smoothstep(0.0, 0.06, band) * (1.0 - smoothstep(0.14, 0.22, band));
	float fade = (1.0 - smoothstep(0.75, 1.0, r)) * smoothstep(inner - 0.04, inner + 0.04, r);
	ALBEDO = vec3(1.0);
	ALPHA = ring * fade * 0.85;
}
