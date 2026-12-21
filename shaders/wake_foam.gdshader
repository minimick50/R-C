shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
// 0 = trail ribbon behind a hull, 1 = collar of foam hugging the waterline.
uniform int mode = 0;
uniform float speed_k = 0.0;
uniform vec4 tint : source_color = vec4(0.55, 0.8, 0.82, 1.0);
uniform vec4 foam_col : source_color = vec4(0.93, 0.96, 0.96, 1.0);

varying vec3 wpos;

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
	w.y = wave_h(w.xz, t) + 0.05;
	wpos = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float lace = vnoise(wpos.xz * 1.7 + vec2(0.0, t * 0.12)) * 0.55 + vnoise(wpos.xz * 4.8 - t * 0.25) * 0.45;
	float d;
	float tint_a;
	if (mode == 0) {
		float a = UV.y;
		float k = COLOR.a;
		float s = abs(UV.x - 0.5) * 2.0;
		float arm = smoothstep(0.55, 0.85, s) * (1.0 - smoothstep(0.93, 1.0, s));
		float churn = (1.0 - smoothstep(0.1, 0.6 + a * 0.3, s)) * (1.0 - smoothstep(0.0, 0.4, a));
		d = max(arm * (1.0 - a * 0.7), churn) * pow(1.0 - a, 1.3) * k;
		tint_a = (1.0 - smoothstep(0.6, 1.0, s)) * (1.0 - a) * k * 0.22;
	} else {
		float out_ = UV.y;
		float bow = COLOR.r;
		float k = speed_k;
		d = pow(1.0 - out_, 1.4) * (0.42 + k * (0.4 + bow * 0.9));
		d = max(d, (1.0 - smoothstep(0.08, 0.16, out_)) * 0.85);
		tint_a = (1.0 - out_) * 0.18;
	}
	float foam = smoothstep(1.0 - d, 1.0 - d + 0.14, lace);
	ALBEDO = mix(tint.rgb, foam_col.rgb, clamp(foam * 1.3, 0.0, 1.0));
	ALPHA = clamp(max(foam * 0.9, tint_a), 0.0, 0.92);
}
