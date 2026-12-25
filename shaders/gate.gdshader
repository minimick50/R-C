shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// What stands in the Builders' gate. Asleep: dark glass with a slow breath of light and stars far behind it. Awake: a whirl that draws in, bright at the
// rim and at the heart, and the stars streaming towards whoever looks.

uniform vec4 tone : source_color = vec4(0.5, 0.35, 1.0, 1.0);
uniform vec4 spark : source_color = vec4(0.75, 0.95, 1.0, 1.0);
uniform float awake : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 6.2;

varying vec3 at;

void vertex() {
	at = VERTEX / radius;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return soft(p) * 0.55 + soft(p * 2.1 + 5.0) * 0.28 + soft(p * 4.3 + 9.0) * 0.17;
}

// Stars at one depth: they drift outwards when it is awake
float stars(vec2 p, float size, float many, float t) {
	float z = fract(t);
	vec2 q = p * mix(size, size * 0.35, z);
	vec2 c = floor(q);
	vec2 f = fract(q) - 0.5 - (vec2(hash(c), hash(c + 7.0)) - 0.5) * 0.7;
	return smoothstep(0.09, 0.0, length(f)) * step(1.0 - many, hash(c + 3.0)) * sin(z * 3.14159);
}

void fragment() {
	vec2 p = at.xz;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;
	// Seen from the side the depths slide against each other
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz * mat3(MODEL_MATRIX);
	vec2 slide = v.xz / max(abs(v.y), 0.35);
	float turn = a + (1.0 - r) * mix(1.2, 4.5, awake) + t * mix(0.05, 0.55, awake);
	vec2 w = vec2(cos(turn), sin(turn)) * r;
	float arms = 0.5 + 0.5 * sin(turn * 3.0 + cloud(w * 3.0 + t * 0.1) * 5.0);
	float mist = cloud(w * 2.6 + vec2(t * 0.05, -t * 0.04));
	vec3 c = tone.rgb * mix(0.10 + 0.32 * mist * mist, 0.25 + 1.1 * arms * mist, awake);
	c += spark.rgb * pow(1.0 - clamp(r, 0.0, 1.0), 3.0) * mix(0.10 + 0.05 * sin(t * 0.8), 1.5, awake);
	float sky = 0.0;
	for (int k = 0; k < 3; k++) {
		float d = float(k);
		sky += stars(p + slide * (0.10 + 0.13 * d) + d * 3.1, 9.0 + d * 5.0, 0.32, t * 0.22 * awake + 0.33 * d + 0.17);
	}
	c += spark.rgb * sky * mix(0.8, 1.7, awake);
	float rim = smoothstep(0.80, 1.0, r);
	c += tone.rgb * rim * mix(0.35, 2.2, awake) * (0.8 + 0.2 * sin(a * 8.0 + t * 2.0 * awake));
	ALBEDO = c;
	ALPHA = mix(0.90, 0.97, awake) * smoothstep(1.0, 0.985, r);
}
