shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, depth_draw_always, shadows_disabled;
// A world in the sky. A giant has bands of cloud that drag at each other, and a storm; a moon has dark seas and craters, and may be cracked
// open and glowing. It is lit from where the sun is, has a dark side, and by day the sky lies over it.

uniform vec4 color_a : source_color = vec4(0.95, 0.6, 0.35, 1.0);
uniform vec4 color_b : source_color = vec4(0.75, 0.35, 0.5, 1.0);
uniform vec3 light_dir = vec3(0.6, 0.3, 0.7);     // towards the light, in the world
uniform float bands = 9.0;
uniform float rock = 0.0;                          // 0 a giant, 1 a moon
uniform float haze = 0.0;                          // how much of the sky lies before it
uniform float cracks = 0.0;
uniform vec4 crack_color : source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform vec2 ring = vec2(0.0);                     // from where to where its rings reach, in radii
uniform float salt = 0.0;

varying vec3 at;
varying vec3 sun;

void vertex() {
	at = normalize(VERTEX);
	sun = normalize(transpose(mat3(MODEL_MATRIX)) * light_dir);
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 toss(vec3 p) {
	return vec3(hash(p), hash(p + 19.7), hash(p + 41.3));
}

float soft(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	vec4 top = vec4(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)));
	vec4 z = mix(low, top, f.z);
	vec2 y = mix(z.xy, z.zw, f.y);
	return mix(y.x, y.y, f.x);
}

float cloud(vec3 p) {
	return soft(p) * 0.5 + soft(p * 2.03 + 7.1) * 0.27 + soft(p * 4.1 + 3.7) * 0.15 + soft(p * 8.3 + 1.9) * 0.08;
}

// Craters of one size: how the ground leans, and in w how dark their floors are
vec4 craters(vec3 p, float size, float many) {
	vec4 o = vec4(0.0);
	vec3 q = p * size;
	vec3 i = floor(q - 0.5);
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 r = toss(c);
		if (r.x > many) {
			continue;
		}
		vec3 v = q - (c + 0.5 + (r - 0.5) * 0.5);
		float d = length(v) / mix(0.2, 0.46, r.y);
		float wall = smoothstep(0.45, 0.85, d) * smoothstep(1.0, 0.9, d) - smoothstep(0.9, 1.0, d) * smoothstep(1.35, 1.0, d) * 0.6;
		o.xyz -= normalize(v + 1e-4) * wall;
		o.w += smoothstep(0.9, 0.6, d) * 0.6 - smoothstep(0.8, 0.95, d) * smoothstep(1.15, 1.0, d) * 0.35;
	}
	return o;
}

void fragment() {
	vec3 p = normalize(at);
	vec3 n = p;
	vec3 s = p + salt;
	vec3 c;
	float hot = 0.0;
	if (rock > 0.5) {
		float land = cloud(s * 2.1);
		float seas = smoothstep(0.44, 0.56, cloud(s * 1.35 + 5.0));
		c = mix(color_b.rgb, color_a.rgb, 1.0 - seas * 0.75) * (0.72 + 0.5 * land + 0.16 * (soft(s * 26.0) - 0.5));
		vec4 pits = craters(s, 3.1, 0.55) * 0.9 + craters(s + 2.3, 6.7, 0.6) * 0.7 + craters(s + 5.9, 14.0, 0.55) * 0.5;
		n = normalize(p + pits.xyz * 0.55);
		c *= 1.0 - clamp(pits.w, -0.4, 0.8) * 0.3;
		if (cracks > 0.0) {
			vec3 w = s * 2.2 + vec3(soft(s * 5.0), soft(s * 5.0 + 9.0), soft(s * 5.0 + 17.0)) * 0.55;
			float a = abs(soft(w) - 0.5);
			float b = abs(soft(w * 2.1 + 4.0) - 0.5);
			hot = smoothstep(0.035, 0.0, a) + smoothstep(0.03, 0.0, b) * 0.6 * smoothstep(0.16, 0.05, a);
			c *= 1.0 - smoothstep(0.14, 0.0, a) * 0.5;
		}
	} else {
		float t = TIME * 0.004;
		float lat = p.y * bands * 0.5;
		// Each band runs at its own pace, and rolls up where it meets the next
		float pace = (hash(vec3(floor(lat + 0.5), 1.0, salt)) - 0.5) * 2.0;
		float turn = atan(p.z, p.x) + pace * t;
		vec3 q = vec3(cos(turn), p.y, sin(turn));
		float roll = cloud(q * vec3(3.2, 7.0, 3.2) + salt) - 0.5;
		float fine = cloud(q * vec3(6.0, 26.0, 6.0) + salt + roll * 2.0);
		float y = lat + roll * 0.95;
		float b = soft(vec3(y * 1.5, 3.0, salt)) * 0.65 + fine * 0.35;
		c = mix(color_b.rgb, color_a.rgb, smoothstep(0.3, 0.7, b));
		c = mix(c, mix(color_a.rgb, vec3(1.0), 0.55), smoothstep(0.62, 0.85, fine) * 0.55);
		c *= 0.82 + 0.36 * soft(vec3(y * 3.7, 9.0, salt));
		// The great storm
		vec2 e = vec2(atan(p.x, p.z) - 0.35, p.y + 0.26) * vec2(1.0, 1.9);
		float far = length(e) / 0.27;
		float whirl = soft(vec3(far * 6.0 - atan(e.y, e.x) * 0.95, far * 2.0, 5.0));
		c = mix(c, mix(color_b.rgb * 0.75, color_a.rgb * 1.15, whirl), smoothstep(1.0, 0.72, far));
		c = mix(c, vec3(1.0, 0.95, 0.88), smoothstep(0.16, 0.0, abs(far - 1.0)) * 0.3);
	}
	float day = dot(n, sun);
	float lit = smoothstep(-0.12, 0.75, day) * (rock > 0.5 ? smoothstep(-0.12, 0.12, dot(p, sun)) : 1.0);
	if (ring.y > 0.0 && abs(sun.y) > 0.01) {
		// The shadow of its own rings
		float k = -p.y / sun.y;
		float r = length((p + sun * k).xz);
		lit *= 1.0 - 0.6 * step(0.0, k) * smoothstep(ring.x, ring.x + 0.05, r) * smoothstep(ring.y, ring.y - 0.05, r) * (0.55 + 0.45 * soft(vec3(r * 26.0, 0.0, 0.0)));
	}
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 o = c * (0.05 + 1.0 * lit);
	if (rock < 0.5) {
		o += mix(color_a.rgb, vec3(0.75, 0.88, 1.0), 0.6) * pow(edge, 3.0) * (0.12 + 0.6 * lit);
	}
	ALBEDO = o + crack_color.rgb * hot * cracks * 1.6;
	ALPHA = mix(1.0, clamp(0.10 + lit * 0.9 + hot * cracks, 0.0, 1.0) * 0.9, haze) * (1.0 - 0.75 * smoothstep(0.8, 1.0, haze)) * smoothstep(0.0, 0.06, 1.0 - edge);
}
