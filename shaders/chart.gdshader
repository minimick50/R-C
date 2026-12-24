shader_type canvas_item;
// The map screen: a surveyor's chart drawn from the lie of the land - shaded hills, contour lines, inked coasts, old paper.

uniform sampler2D tint : filter_linear, repeat_disable;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform float water = -1000.0;      // height of the sea, or far below for a dry world
uniform float rise = 4.0;           // metres between contour lines
uniform float span = 300.0;         // metres across the map

vec4 soft(sampler2D t, vec2 uv) {
	// Smooth cubic filter out of four ordinary samples, so that no grid of squares shows
	vec2 size = vec2(textureSize(t, 0));
	vec2 p = uv * size - 0.5;
	vec2 f = fract(p);
	p -= f;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 a = w0 + w1;
	vec2 b = w2 + w3;
	vec2 pa = (p - 0.5 + w1 / a) / size;
	vec2 pb = (p + 1.5 + w3 / b) / size;
	return (texture(t, vec2(pa.x, pa.y)) * a.x + texture(t, vec2(pb.x, pa.y)) * b.x) * a.y
		+ (texture(t, vec2(pa.x, pb.y)) * a.x + texture(t, vec2(pb.x, pb.y)) * b.x) * b.y;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float line(float d, float wide) {
	return 1.0 - smoothstep(wide * 0.5, wide * 0.5 + 1.0, d);
}

void fragment() {
	// A hand-drawn wobble
	vec2 uv = UV + (vec2(grain(UV * 34.0), grain(UV * 34.0 + 9.0)) - 0.5) * 0.004;
	vec3 land = soft(tint, uv).rgb;
	float h = soft(relief, uv).r;
	vec2 e = vec2(1.2 / float(textureSize(relief, 0).x), 0.0);
	float metre = span / float(textureSize(relief, 0).x) * 2.4;
	vec2 slope = vec2(soft(relief, uv + e.xy).r - soft(relief, uv - e.xy).r, soft(relief, uv + e.yx).r - soft(relief, uv - e.yx).r) / metre;
	slope = clamp(slope, -2.5, 2.5);
	float light = dot(normalize(vec3(-slope * 1.5, 1.0)), normalize(vec3(-0.6, -0.7, 0.75)));
	bool blank = h < -150.0;          // never surveyed: bare paper
	bool sky = h < -50.0 && !blank;
	bool sea = !sky && h < water;
	float grey = dot(land, vec3(0.3, 0.59, 0.11));
	vec3 paper = vec3(0.93, 0.85, 0.68);
	vec3 col = mix(vec3(grey), land, 1.15);
	col = mix(col, paper, 0.20);
	vec3 ink = vec3(0.16, 0.11, 0.10);
	float px = max(fwidth(h), 0.0001);
	if (blank) {
		// Little hills in ink, as people used to draw where they had not been
		vec2 q = uv * vec2(22.0, 26.0);
		q.x += step(0.5, fract(floor(q.y) * 0.5)) * 0.5;
		vec2 cell = floor(q);
		vec2 p = fract(q) - vec2(0.5, 0.62);
		float hill = line(abs(p.y + 0.26 - 0.9 * abs(p.x + (hash(cell) - 0.5) * 0.1)) / fwidth(q.y), 1.2) * step(abs(p.x), 0.26 + hash(cell + 3.0) * 0.08) * step(-0.27, p.y);
		float shade = step(0.0, p.x) * step(0.9 * p.x, p.y + 0.26) * step(p.y, 0.02) * step(p.x, 0.26) * step(0.5, fract((p.x - p.y) * 9.0));
		col = paper * mix(0.90, 1.02, grain(uv * 60.0));
		col = mix(col, ink, (hill * 0.42 + shade * 0.16) * step(0.42, hash(cell + 7.0)) * step(h, -390.0));
	} else if (sky) {
		// Open sky: rows of cloud
		vec2 q = uv * vec2(16.0, 26.0);
		float row = floor(q.y);
		float bump = abs(sin((q.x + hash(vec2(row, 3.0)) * 6.0) * 1.7)) * 0.42;
		float puff = line(abs(fract(q.y) - 0.35 - bump) / fwidth(q.y), 1.2) * step(0.45, grain(vec2(q.x * 0.35, row * 1.7)));
		col = mix(col, vec3(1.0, 0.95, 0.92), 0.12 + puff * 0.45);
	} else if (sea) {
		float deep = water - h;
		col = mix(vec3(0.42, 0.70, 0.72), vec3(0.16, 0.38, 0.52), smoothstep(0.0, 6.0, deep));
		col = mix(col, land, 0.25);
		float ring = line(abs(fract(deep / 1.1) - 0.5) * 1.1 / px, 1.2) * (1.0 - smoothstep(0.5, 3.6, deep));
		vec2 q = uv * vec2(20.0, 34.0);
		float wave = line(abs(fract(q.y) - 0.5 - sin(q.x * 5.0) * 0.12) / fwidth(q.y), 1.0) * step(0.62, grain(vec2(q.x * 0.5, floor(q.y) * 1.3)));
		col = mix(col, vec3(0.88, 0.97, 0.95), max(ring * 0.5, wave * 0.35));
	} else {
		col *= mix(0.55, 1.22, smoothstep(0.1, 1.0, light));
		float k = h / rise;
		float steep = fwidth(k);
		float c = line(abs(fract(k - 0.5) - 0.5) / max(steep, 0.0001), 0.9);
		float major = step(abs(mod(floor(k + 0.5), 5.0)), 0.1);
		col = mix(col, ink, c * mix(0.22, 0.42, major) * (1.0 - smoothstep(0.25, 0.6, steep)));
	}
	// The edge of the land
	float coast = max(line(abs(h - water) / px, 2.0), line(abs(h + (h < -115.0 || water < -900.0 && px > 8.0 ? 150.0 : 50.0)) / px, 2.2));
	col = mix(col, ink, coast * 0.85);
	// Survey grid, paper and worn edges
	vec2 g = abs(fract(UV * 8.0) - 0.5);
	float grid = max(line((0.5 - g.x) / fwidth(UV.x * 8.0), 0.6), line((0.5 - g.y) / fwidth(UV.y * 8.0), 0.6));
	col = mix(col, ink, grid * 0.14);
	col *= 0.92 + 0.10 * grain(UV * 260.0) + 0.06 * grain(UV * 18.0);
	float rim = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	col = mix(col, vec3(0.32, 0.20, 0.12), (1.0 - smoothstep(0.0, 0.09 + 0.03 * grain(UV * 9.0), rim)) * 0.55);
	COLOR = vec4(col, 1.0);
}
