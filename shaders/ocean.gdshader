shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform vec4 deep : source_color = vec4(0.04, 0.30, 0.70, 1.0);
uniform vec4 crest : source_color = vec4(0.14, 0.50, 0.88, 1.0);
uniform vec4 foam : source_color = vec4(0.94, 0.98, 1.0, 1.0);

varying vec3 wpos;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float voronoi_edge(vec2 x, float time) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g);
			o = 0.5 + 0.4 * sin(time * 0.6 + 6.2831 * o);
			float d = length(g + o - f);
			if (d < f1) { f2 = f1; f1 = d; }
			else if (d < f2) { f2 = d; }
		}
	}
	return f2 - f1;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_h(w.xz, t);
	wpos = w;
}

void fragment() {
	float e = voronoi_edge(wpos.xz * 0.07, t);
	float lines = 1.0 - smoothstep(0.018, 0.04, e);
	float n1 = sin(wpos.x * 0.043 + t * 0.3 + sin(wpos.z * 0.031) * 2.0) * 0.5 + 0.5;
	float n2 = sin(wpos.z * 0.057 - t * 0.2 + sin(wpos.x * 0.027) * 2.0) * 0.5 + 0.5;
	float mask = smoothstep(0.55, 0.8, n1 * n2 * 1.6);
	float h = wave_h(wpos.xz, t);
	vec3 col = mix(deep.rgb, crest.rgb, smoothstep(-0.2, 0.45, h));
	col = mix(col, foam.rgb, lines * mask);
	ALBEDO = col;
}
