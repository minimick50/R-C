shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

uniform float t = 0.0;
uniform vec4 deep : source_color = vec4(0.03, 0.18, 0.28, 1.0);
uniform vec4 crest : source_color = vec4(0.09, 0.42, 0.46, 1.0);
uniform vec4 foam : source_color = vec4(0.9, 0.93, 0.9, 1.0);
uniform vec4 sky : source_color = vec4(0.75, 0.82, 0.86, 1.0);
uniform vec4 shallow : source_color = vec4(0.2, 0.72, 0.7, 1.0);
uniform vec4 sun_col : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3);
// Islands: x, z = centre, z = shoreline radius.
uniform vec4 isles[40];
uniform int isle_count = 0;
// The player's boat: x, z = stern position, z, w = forward direction; wake_k = 0..1 by speed.
uniform vec4 wake_at = vec4(0.0, 0.0, 0.0, -1.0);
uniform float wake_k = 0.0;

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
	vec2 rp = wpos.xz * 0.55 + vec2(t * 0.35, t * 0.2);
	float rx = vnoise(rp + vec2(e, 0.0)) - vnoise(rp - vec2(e, 0.0));
	float rz = vnoise(rp + vec2(0.0, e)) - vnoise(rp - vec2(0.0, e));
	vec3 n = normalize(vec3(
		-(wave_h(wpos.xz + vec2(e, 0.0), t) - wave_h(wpos.xz - vec2(e, 0.0), t)) / (2.0 * e) - rx * 0.12,
		1.0,
		-(wave_h(wpos.xz + vec2(0.0, e), t) - wave_h(wpos.xz - vec2(0.0, e), t)) / (2.0 * e) - rz * 0.12));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float dist = length(CAMERA_POSITION_WORLD - wpos);
	float near = 1.0 - smoothstep(40.0, 140.0, dist);
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);

	// Shallows: turquoise water fanning out from each shore.
	float shoal = 0.0;
	for (int i = 0; i < isle_count; i++) {
		float d = distance(wpos.xz, isles[i].xy) - isles[i].z;
		shoal = max(shoal, 1.0 - smoothstep(0.0, 6.0 + isles[i].z * 0.55, d));
	}
	shoal *= shoal;

	// Light glows through the tops of the swells.
	float through = smoothstep(-0.2, 0.7, h) * clamp(dot(-v.xz, sun_dir.xz) * 0.5 + 0.6, 0.0, 1.0);
	vec3 col = mix(deep.rgb, crest.rgb, through * 0.75 + near * 0.15);
	col = mix(col, shallow.rgb, shoal * 0.85);
	col = mix(col, sky.rgb, fres * 0.5);

	// Painted swirl lines that drift with the swell.
	vec2 sp = wpos.xz * 0.045 + vec2(t * 0.012, t * 0.006);
	vec2 warp = vec2(vnoise(sp * 1.7 + 4.0), vnoise(sp * 1.7 + 9.0)) * 1.6;
	float iso = vnoise(sp * 2.0 + warp + vec2(t * 0.02, 0.0));
	float band = abs(fract(iso * 3.0) - 0.5);
	float line = 1.0 - smoothstep(0.035, 0.07, band);
	line *= smoothstep(0.3, 0.6, vnoise(sp * 3.0 - warp)) * near;
	col = mix(col, mix(col, foam.rgb, 0.55), line * (0.55 + shoal * 0.3));

	// A foam V and a churned trail behind the boat.
	if (wake_k > 0.01) {
		vec2 rel = wpos.xz - wake_at.xy;
		vec2 fwd = normalize(wake_at.zw);
		float back = -dot(rel, fwd);
		float side = abs(dot(rel, vec2(-fwd.y, fwd.x)));
		if (back > -1.0 && back < 45.0) {
			float fade = (1.0 - smoothstep(4.0, 45.0, back)) * smoothstep(-1.0, 0.5, back) * wake_k;
			float arm = abs(side - (0.9 + back * 0.32));
			float churn = vnoise(vec2(back * 1.3 - t * 2.0, side * 2.0));
			float v_line = (1.0 - smoothstep(0.15, 0.55 + back * 0.03, arm)) * smoothstep(0.25, 0.6, churn + 0.25);
			float trail = (1.0 - smoothstep(0.4, 1.1 + back * 0.06, side)) * smoothstep(0.45, 0.7, churn) * (1.0 - smoothstep(2.0, 22.0, back));
			col = mix(col, foam.rgb, clamp(v_line * 0.85 + trail * 0.7, 0.0, 1.0) * fade);
		}
	}

	// Whitecaps on the highest crests.
	float caps = smoothstep(0.55, 0.72, h + (vnoise(wpos.xz * 0.35 + t * 0.15) - 0.5) * 0.35);
	caps *= smoothstep(0.35, 0.6, vnoise(wpos.xz * vec2(1.1, 0.7) + vec2(t * 0.4, -t * 0.2))) * 0.6 + 0.25 * smoothstep(0.6, 0.75, vnoise(wpos.xz * 2.4 - t * 0.3));
	col = mix(col, foam.rgb, caps * 0.8);

	// Crisp sun sparkles rather than a smooth smear.
	vec3 l = normalize(sun_dir);
	float spec = max(dot(reflect(-l, n), v), 0.0);
	float twinkle = vnoise(wpos.xz * 2.2 + t * 1.3);
	float glint = smoothstep(0.985, 0.995, spec) * smoothstep(0.45, 0.65, twinkle);
	col += sun_col.rgb * (glint * 1.6 + pow(spec, 60.0) * 0.25);

	col = mix(col, col * vec3(0.62, 0.68, 0.72), sf * 0.6);
	ALBEDO = col;
}
