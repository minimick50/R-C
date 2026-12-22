shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A wall of force: a slow-moving honeycomb, brighter along its edges, where it meets the ground, and near whoever is close.

uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float power = 1.0;
uniform vec3 extent = vec3(8.0, 5.0, 0.2);
global uniform vec3 player_pos;
varying vec3 p;
varying vec3 wp;

void vertex() {
	p = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hex(vec2 q) {
	q.x *= 1.1547;
	q.y += mod(floor(q.x), 2.0) * 0.5;
	q = abs(mod(q, 1.0) - 0.5);
	return abs(max(q.x * 1.5 + q.y, q.y * 2.0) - 1.0);
}

void fragment() {
	bool wide_x = extent.x > extent.z;
	vec2 q = vec2(wide_x ? p.x : p.z, p.y);
	vec2 half_e = vec2((wide_x ? extent.x : extent.z) * 0.5, extent.y * 0.5);
	float line = smoothstep(0.1, 0.02, hex(q * 0.85));
	float cell = 0.5 + 0.5 * sin(TIME * 1.4 + floor(q.x * 0.98) * 2.3 + floor(q.y * 0.85) * 1.7);
	vec2 e = half_e - abs(q);
	float rim = smoothstep(0.7, 0.0, min(e.x, e.y));
	float sweep = pow(0.5 + 0.5 * sin(q.y * 1.1 - TIME * 1.8), 14.0);
	float near = smoothstep(7.0, 0.5, distance(wp, player_pos + vec3(0.0, 1.0, 0.0)));
	float a = 0.05 + line * (0.2 + 0.25 * cell) + rim * 0.55 + sweep * 0.16 + near * (0.12 + line * 0.6);
	a *= 0.92 + 0.08 * sin(TIME * 31.0);
	ALBEDO = mix(tint.rgb, vec3(1.0), clamp(rim * 0.4 + line * near * 0.5, 0.0, 1.0)) * a * power * 1.5;
}
