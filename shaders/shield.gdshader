shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// An energy shield: honeycomb that shows most at the rim, a bright line where it meets the ground, and ripples where it is hit.
// See scripts/combat/ward.gd.

uniform vec4 color : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float strength = 1.0;
uniform float cell = 0.9;                   // width of one honeycomb cell, in metres
uniform float open : hint_range(0.0, 1.0) = 1.0;   // cells light up one by one from 0 to 1
uniform vec4 hit0 = vec4(0.0, 0.0, 0.0, 9.0);      // where it was struck, and how many seconds ago
uniform vec4 hit1 = vec4(0.0, 0.0, 0.0, 9.0);
uniform vec4 hit2 = vec4(0.0, 0.0, 0.0, 9.0);
uniform vec4 hit3 = vec4(0.0, 0.0, 0.0, 9.0);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	face = NORMAL;
}

// x: how far from the nearest edge (0 at the edge), y: a number of its own for every cell
vec2 comb(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 id = floor((p - g) * 4.0 + 0.5);
	g = abs(g);
	return vec2(0.5 - max(dot(g, s * 0.5), g.x), fract(sin(dot(id, vec2(12.99, 78.23))) * 43758.5));
}

vec2 ripple(vec4 hit) {
	float d = distance(at, hit.xyz) / cell;
	float r = hit.w * 11.0;
	float ring = exp(-(d - r) * (d - r) * 0.7) * max(0.0, 1.0 - hit.w * 1.5);
	return vec2(ring, exp(-d * d * 0.22) * max(0.0, 1.0 - hit.w * 3.2));
}

void fragment() {
	vec3 w = pow(abs(normalize(face)), vec3(8.0));
	w /= w.x + w.y + w.z;
	vec3 p = at / cell;
	vec2 cx = comb(p.zy);
	vec2 cy = comb(p.xz);
	vec2 cz = comb(p.xy);
	float wide = 0.045 + fwidth(p.x + p.y + p.z) * 0.6;
	vec3 e = 1.0 - smoothstep(vec3(0.0), vec3(wide), vec3(cx.x, cy.x, cz.x));
	float line = dot(e, w) * clamp(0.16 / wide, 0.0, 1.0);
	float own = w.x > w.y && w.x > w.z ? cx.y : (w.y > w.z ? cy.y : cz.y);

	float rim = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.0), 2.5);
	float beat = pow(sin(TIME * 0.9 + own * 40.0) * 0.5 + 0.5, 6.0);
	vec2 hits = ripple(hit0) + ripple(hit1) + ripple(hit2) + ripple(hit3);

	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	float ground = 1.0 - smoothstep(0.0, 0.45, abs(gap));

	float glow = rim * 1.05 + 0.025;
	glow += line * (0.13 + rim * 0.7 + hits.x * 1.8 + hits.y * 1.6);
	glow += beat * 0.07 + hits.x * 0.35 + hits.y * 0.5 + ground * 0.8;
	float lit = smoothstep(own - 0.08, own + 0.08, open * 1.2 - 0.1);
	glow = glow * lit + lit * (1.0 - lit) * 5.0 * (1.0 - open);
	ALBEDO = mix(color.rgb, vec3(1.0), clamp(hits.y * 0.6 + hits.x * 0.25, 0.0, 0.7)) * glow * strength;
}
