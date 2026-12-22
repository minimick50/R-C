shader_type spatial;
render_mode unshaded, fog_disabled;
// A planet from orbit: continents, seas that shine, drifting cloud with shadows, ice caps, a lit night side, or gas bands.

uniform vec4 sea : source_color = vec4(0.05, 0.2, 0.45, 1.0);
uniform vec4 low : source_color = vec4(0.2, 0.5, 0.25, 1.0);
uniform vec4 high : source_color = vec4(0.6, 0.55, 0.45, 1.0);
uniform vec4 cloud : source_color = vec4(1.0);
uniform vec4 air : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec4 lights : source_color = vec4(1.0, 0.75, 0.4, 1.0);
uniform float level = 0.5;
uniform float cover = 0.5;
uniform float caps = 0.12;
uniform float gas = 0.0;
uniform float night_glow = 0.6;
uniform float seedling = 0.0;
uniform vec3 sun_dir = vec3(0.4, 0.3, 0.8);

varying vec3 ln;

void vertex() {
	ln = normalize(VERTEX);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p, int n) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < n; i++) {
		s += a * vnoise(p);
		p = p * 2.07 + 3.1;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec3 d = normalize(ln);
	vec3 p = d * 2.6 + seedling;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 sd = normalize(sun_dir);
	float ndl = dot(wn, sd);
	float day = smoothstep(-0.12, 0.35, ndl);
	vec3 c;
	float spec = 0.0;
	float land = 0.0;
	if (gas > 0.5) {
		float w = fbm(p * vec3(1.2, 2.4, 1.2), 4);
		float b = sin(d.y * 17.0 + w * 5.0 + sin(d.y * 7.0) * 2.0) * 0.5 + 0.5;
		c = mix(low.rgb, high.rgb, b);
		c = mix(c, sea.rgb, smoothstep(0.62, 0.8, fbm(p * vec3(2.0, 7.0, 2.0), 4)));
	} else {
		float warp = fbm(p * 1.6 + 7.0, 3);
		float h = fbm(p + warp * 0.9, 9);
		land = smoothstep(level - 0.012, level + 0.012, h);
		vec3 ground = mix(low.rgb, high.rgb, smoothstep(level + 0.02, level + 0.17, h + (vnoise(p * 9.0) - 0.5) * 0.06));
		// Ridges and valleys: the ground is shaded by which way its height falls from the sun
		float h2 = fbm(p + warp * 0.9 + sd * 0.018, 9);
		ground *= clamp(0.95 + (h - h2) * 26.0, 0.3, 1.6);
		ground = mix(ground, ground * vec3(0.42, 0.52, 0.45), smoothstep(0.4, 0.62, fbm(p * 21.0, 5)) * 0.85);
		vec3 water = mix(sea.rgb * 1.5, sea.rgb, smoothstep(0.0, 0.1, level - h));
		c = mix(water, ground, land);
		float ice = smoothstep(1.0 - caps, 1.04 - caps, abs(d.y) + (h - 0.5) * 0.25);
		c = mix(c, vec3(0.93, 0.97, 1.0), ice);
		spec = (1.0 - land) * (1.0 - ice);
	}
	float drift = TIME * 0.004;
	mat3 turn = mat3(vec3(cos(drift), 0.0, -sin(drift)), vec3(0.0, 1.0, 0.0), vec3(sin(drift), 0.0, cos(drift)));
	vec3 q = turn * d * 3.4 + seedling * 2.0;
	float swirl = fbm(q * 0.9 + 2.0, 3);
	float cl = smoothstep(0.66 - cover * 0.26, 0.84 - cover * 0.2, fbm(q + swirl * 1.7, 8) + 0.06);
	float cs = smoothstep(0.62 - cover * 0.3, 0.8 - cover * 0.22, fbm(q + swirl * 1.7 + sd * 0.03, 5) + 0.06);
	// Clouds have thick and thin parts
	float thick = smoothstep(0.3, 0.7, fbm(q * 7.0 + swirl * 4.0, 5));
	cl *= mix(0.25, 1.0, thick);
	c *= 1.0 - cs * 0.5;
	c = mix(c, cloud.rgb * mix(0.6, 0.98, thick), cl * cloud.a);
	vec3 lit = c * (day * 1.15 + 0.012);
	lit += vec3(1.0, 0.9, 0.7) * pow(max(dot(reflect(-sd, wn), wv), 0.0), 160.0) * spec * (1.0 - cl) * 0.45 * day;
	float town = smoothstep(0.6, 0.78, vnoise(p * 16.0)) * smoothstep(0.55, 0.75, vnoise(p * 55.0));
	lit += lights.rgb * town * land * (1.0 - day) * (1.0 - cl * 0.8) * night_glow * 1.6;
	float rim = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 2.6);
	lit += air.rgb * rim * (0.05 + 0.95 * smoothstep(-0.25, 0.5, ndl)) * 0.95;
	ALBEDO = lit;
}
