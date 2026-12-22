shader_type spatial;
render_mode unshaded;
// Pip's one big eye: a dark glass screen that draws his mood. UV: centre 0.5, edge of the glass at 0 and 1.
// mood: 0 calm ring, 1 happy arc, 2 cross, 3 sleepy, 4 love, 5 startled. blend goes from mood_a to mood_b.

uniform vec4 glow : source_color = vec4(0.25, 0.92, 1.0, 1.0);
uniform int mood_a = 0;
uniform int mood_b = 0;
uniform float blend : hint_range(0.0, 1.0) = 0.0;
uniform vec2 gaze = vec2(0.0);
uniform float squint : hint_range(0.0, 1.0) = 0.0;
uniform float power = 1.0;

float line(float d, float w) {
	return smoothstep(w, w * 0.35, abs(d)) + 0.45 * exp(-abs(d) * 14.0);
}

float heart(vec2 p) {
	p.y -= 0.08;
	p *= 1.9;
	float a = atan(p.x, p.y) / PI;
	float r = length(p);
	float h = abs(a);
	float d = (13.0 * h - 22.0 * h * h + 10.0 * h * h * h) / (6.0 - 5.0 * h);
	return smoothstep(0.03, -0.03, r - d) + 0.35 * exp(-max(r - d, 0.0) * 7.0);
}

float ringed(vec2 p, float s) {
	float r = length(p) / s;
	float o = line(r - 0.62, 0.15);
	o += smoothstep(0.34, 0.28, r) * 0.9 + 0.3 * exp(-r * r * 9.0);
	float a = atan(p.y, p.x);
	o += line(r - 0.86, 0.03) * step(0.35, fract(a / TAU * 12.0 + TIME * 0.05)) * 0.5;
	return o;
}

float face(int m, vec2 p) {
	if (m == 1) {
		return line(length(p - vec2(0.0, -0.42)) - 0.62, 0.13) * smoothstep(-0.12, 0.02, p.y) * smoothstep(0.62, 0.52, abs(p.x));
	}
	if (m == 2) {
		return ringed(p, 0.95) * smoothstep(0.02, -0.05, p.y - 0.12 + abs(p.x) * -0.35 - 0.05);
	}
	if (m == 3) {
		return ringed(p, 0.95) * smoothstep(0.02, -0.05, p.y + 0.02);
	}
	if (m == 4) {
		return heart(p * (1.0 + 0.09 * sin(TIME * 9.0)));
	}
	if (m == 5) {
		return ringed(p, 0.66);
	}
	return ringed(p, 1.0);
}

void fragment() {
	vec2 q = (vec2(UV.x, 1.0 - UV.y) - 0.5) * 2.0;
	vec2 p = q - gaze;
	p.y /= max(1.0 - squint * 0.93, 0.05);
	float v = mix(face(mood_a, p), face(mood_b, p), blend);
	v *= smoothstep(1.0, 0.9, length(q));
	v *= 0.93 + 0.07 * sin(UV.y * 260.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = vec3(0.006, 0.014, 0.024) + glow.rgb * 0.05 * exp(-dot(q, q) * 2.0);
	c += glow.rgb * v * 1.9 * power;
	c = mix(c, vec3(1.0), clamp(v - 0.95, 0.0, 1.0) * 0.55);
	// A window's shine across the glass
	vec2 g = q - vec2(-0.42, 0.5);
	c += vec3(0.5, 0.6, 0.7) * smoothstep(0.24, 0.16, length(g * vec2(1.0, 1.6))) * 0.5;
	c += vec3(0.35, 0.5, 0.65) * pow(1.0 - facing, 3.0) * 0.8;
	ALBEDO = c;
}
