shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform vec4 deep : source_color = vec4(0.03, 0.18, 0.28, 1.0);
uniform vec4 crest : source_color = vec4(0.09, 0.42, 0.46, 1.0);
uniform vec4 foam : source_color = vec4(0.9, 0.93, 0.9, 1.0);
uniform vec4 sky : source_color = vec4(0.75, 0.82, 0.86, 1.0);
uniform vec4 sun_col : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3);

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
	VERTEX.y += wave_h(w.xz, t);
	wpos = w;
}

void fragment() {
	float sf = squall_f(wpos.xz);
	float h = wave_h(wpos.xz, t) / (1.0 + sf * 2.2);
	float e = 0.6;
	// Small ripples ride on top of the big swells.
	vec2 rp = wpos.xz * 0.55 + vec2(t * 0.35, t * 0.2);
	float rx = vnoise(rp + vec2(e, 0.0)) - vnoise(rp - vec2(e, 0.0));
	float rz = vnoise(rp + vec2(0.0, e)) - vnoise(rp - vec2(0.0, e));
	vec3 n = normalize(vec3(
		-(wave_h(wpos.xz + vec2(e, 0.0), t) - wave_h(wpos.xz - vec2(e, 0.0), t)) / (2.0 * e) - rx * 0.12,
		1.0,
		-(wave_h(wpos.xz + vec2(0.0, e), t) - wave_h(wpos.xz - vec2(0.0, e), t)) / (2.0 * e) - rz * 0.12));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	// Light glows through the tops of the swells.
	float through = smoothstep(-0.2, 0.7, h) * clamp(dot(-v.xz, sun_dir.xz) * 0.5 + 0.6, 0.0, 1.0);
	vec3 col = mix(deep.rgb, crest.rgb, through * 0.85);
	col = mix(col, sky.rgb, fres * 0.55);
	vec3 l = normalize(sun_dir);
	float glint = pow(max(dot(reflect(-l, n), v), 0.0), 220.0);
	col += sun_col.rgb * glint * 1.4;
	// Wind-blown streaks and whitecaps on the highest crests only.
	float streak = vnoise(vec2(wpos.x * 0.06 + wpos.z * 0.02, wpos.z * 0.5) + vec2(t * 0.05, 0.0));
	float caps = smoothstep(0.52, 0.72, h + (vnoise(wpos.xz * 0.35 + t * 0.15) - 0.5) * 0.35);
	col = mix(col, foam.rgb, caps * 0.75);
	col = mix(col, col * vec3(0.62, 0.68, 0.72), sf * 0.6);
	col = mix(col, crest.rgb * 1.15, smoothstep(0.72, 0.9, streak) * 0.25);
	ALBEDO = col;
}
