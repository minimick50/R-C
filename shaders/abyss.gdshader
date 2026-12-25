shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The light at the bottom of the Sounding. The lowest sheet is solid and looks deeper than it is: four veils of cloud slide over one another
// as one moves. With `mist` above nothing it is one of the thin sheets that hang over it.

#include "res://shaders/weather.gdshaderinc"

uniform float mist = 0.0;
uniform float lie = 0.0;            // sets the sheets apart from one another
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cloud(vec2 p) {
	return w_noise(p) * 0.55 + w_noise(p * 2.1 + 9.0) * 0.3 + w_noise(p * 4.3 + 3.0) * 0.15;
}

void fragment() {
	vec3 look = normalize(wpos - CAMERA_POSITION_WORLD);
	vec2 slip = look.xz / max(-look.y, 0.25);
	vec2 q = wpos.xz * 0.09 + lie * 7.3;
	if (mist > 0.0) {
		vec2 warp = vec2(cloud(q * 0.7 + TIME * 0.025), cloud(q.yx * 0.7 - TIME * 0.02));
		float c = cloud(q + warp * 1.6 + vec2(TIME * 0.03, 0.0));
		float edge = smoothstep(0.0, 0.22, UV.y) * smoothstep(1.0, 0.78, UV.y);
		ALBEDO = mix(vec3(0.16, 0.42, 0.85), vec3(0.55, 0.85, 1.0), smoothstep(0.45, 0.75, c));
		ALPHA = smoothstep(0.38, 0.72, c) * mist * edge;
	} else {
		vec3 sum = vec3(0.012, 0.03, 0.10);
		for (int i = 0; i < 4; i++) {
			float far = float(i) * 5.0;
			vec2 p = (wpos.xz + slip * far) * (0.075 + 0.02 * float(i)) + float(i) * 11.0;
			vec2 warp = vec2(cloud(p * 0.6 + TIME * 0.02), cloud(p.yx * 0.6 - TIME * 0.017)) * 2.0;
			float c = cloud(p + warp);
			vec3 tone = mix(vec3(0.10, 0.62, 1.0), vec3(0.62, 0.34, 1.0), smoothstep(0.35, 0.7, w_noise(p * 0.45 + 40.0)));
			sum += tone * pow(smoothstep(0.42, 0.86, c), 2.0) * (1.15 - float(i) * 0.2);
			// Small lights drifting up from below
			vec2 g = p * 6.0 + vec2(0.0, TIME * 0.05);
			vec2 cell = floor(g);
			float r = w_noise(cell * 3.7 + 0.5);
			float d = length(fract(g) - 0.5);
			sum += vec3(0.8, 0.95, 1.0) * step(0.72, r) * smoothstep(0.16, 0.0, d) * (0.5 + 0.5 * sin(TIME * 1.3 + r * 60.0));
		}
		ALBEDO = sum;
	}
}
