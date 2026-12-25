shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What warns him on the ground. 0: a circle, 1: a wave rolling outwards, 2: a lane. All have a low curtain of light standing on their edge, so
// that they can be read from Jax's height, and everything is measured in metres whatever the size.

uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform int kind = 0;
uniform float power = 1.25;
instance uniform float fill = 0.0;      // how much of the time has gone
varying vec2 q;
varying float up;
varying vec2 size;

void vertex() {
	q = VERTEX.xz;
	up = UV2.x;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	float r = length(q);
	float a = atan(q.y, q.x);
	float late = fill > 0.78 ? 0.5 + 0.5 * sin(TIME * 34.0) : 0.0;
	float alpha;
	float hot;
	if (kind == 0) {
		float m = (1.0 - r) * size.x;
		if (up > 0.0) {
			alpha = pow(max(1.0 - up, 0.0), 1.8) * (0.34 + 0.4 * fill) * (0.8 + 0.2 * sin(a * round(size.x * 7.0) + TIME * 4.0));
			hot = 0.0;
		} else {
			float rim = smoothstep(0.3, 0.2, m) * smoothstep(0.0, 0.05, m);
			float n = max(6.0, round(size.x * 5.0));
			float dash = smoothstep(0.3, 0.36, fract(a / TAU * n - TIME * 0.35)) ;
			float gone = fill > 0.0 ? smoothstep(fill + 0.015, fill - 0.015, r) : 0.0;
			float front = fill > 0.0 ? smoothstep(0.2, 0.0, abs(r - fill) * size.x) : 0.0;
			float hatch = smoothstep(0.42, 0.5, abs(fract((q.x + q.y) * size.x * 0.6 - TIME * 0.35) - 0.5) * 1.6);
			alpha = 0.3 + 0.1 * hatch + gone * 0.34 + rim * (0.3 + 0.5 * dash) + front * 0.45 + late * 0.18;
			hot = rim * 0.25 * dash + front * 0.55 + late * 0.2;
		}
	} else if (kind == 1) {
		float behind = (1.0 - r) * size.x;
		float lick = 0.5 + 0.25 * sin(a * 37.0 + TIME * 11.0) + 0.25 * sin(a * 61.0 - TIME * 17.0);
		if (up > 0.0) {
			alpha = smoothstep(0.45 + 0.55 * lick, 0.0, up) * 0.95;
			hot = pow(max(1.0 - up, 0.0), 3.0) * 0.6;
		} else {
			float crest = smoothstep(0.45, 0.1, behind);
			alpha = exp(-behind * 1.1) * (0.45 + 0.25 * lick) + crest * 0.5;
			alpha *= step(0.0, behind);
			hot = crest * 0.55;
		}
	} else {
		float along = q.y * 0.5 + 0.5;
		float m = (1.0 - abs(q.x)) * size.x;
		if (up > 0.0) {
			alpha = pow(max(1.0 - up, 0.0), 1.8) * (0.3 + 0.4 * fill);
			hot = 0.0;
		} else {
			float rim = smoothstep(0.3, 0.2, m);
			float c = fract(along * size.y * 2.0 / 2.6 - TIME * 1.9 + abs(q.x) * size.x * 0.32);
			float arrow = smoothstep(0.0, 0.08, c) * smoothstep(0.5, 0.42, c);
			float gone = fill > 0.0 ? smoothstep(fill + 0.01, fill - 0.01, along) : 0.0;
			alpha = 0.26 + arrow * 0.3 + gone * 0.2 + rim * 0.6 + late * 0.18;
			hot = arrow * 0.2 + late * 0.2;
		}
	}
	// Deep colour in the body and light only where it is hot: on a sunlit floor anything brighter goes pink
	vec3 deep = tint.rgb * tint.rgb * 0.85;
	ALBEDO = mix(mix(deep, tint.rgb, clamp(hot * 3.0 + (up > 0.0 ? 0.7 : 0.25), 0.0, 1.0)), vec3(1.0), clamp(hot, 0.0, 1.0)) * power;
	ALPHA = clamp(alpha * tint.a, 0.0, 0.96);
}
