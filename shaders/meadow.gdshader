shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords, shadows_disabled;
// A carpet of short grass round the player. Every tuft sits on a grid that wraps round as Jax walks, so there is always
// grass under him and never any more of it than can be seen. Height, colour and where it may grow come from textures baked
// out of the level (scripts/world/meadow.gd); the blades start in the colour of the ground, so there is no edge to see.

uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D color_map : filter_linear, repeat_disable;
uniform sampler2D grow_map : filter_linear, repeat_disable;
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;
uniform float half_size = 200.0;
uniform vec2 middle = vec2(0.0);      // where the middle of that land is
uniform float grid = 171.0;
uniform float reach = 20.0;          // half the width of this ring of grass
uniform float inner = 0.0;           // where this ring begins (an inner ring covers the rest)
uniform float cell = 0.3;
uniform float tall = 0.3;
uniform float wide = 1.0;
uniform float patchy = 0.0;          // 0 everywhere, 1 only in clumps
uniform vec4 tip : source_color = vec4(0.6, 0.85, 0.3, 1.0);
uniform float tip_mix = 0.45;
uniform float saturation = 1.0;
uniform float brightness = 1.0;
global uniform vec4 wind;
global uniform vec3 player_pos;

#include "res://shaders/weather.gdshaderinc"

varying vec3 shade;
varying float up;
varying vec3 ground_n;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float land(vec2 p) {
	return texture(height_map, ((p - middle + half_size) / (2.0 * half_size) * (grid - 1.0) + 0.5) / grid).r;
}

void vertex() {
	vec2 home = INSTANCE_CUSTOM.xy;
	vec2 at = home + round((player_pos.xz - home) / (2.0 * reach)) * 2.0 * reach;
	vec2 id = round(at / cell);
	float r1 = hash(id);
	float r2 = hash(id + 71.3);
	float r3 = hash(id + 193.7);
	at += (vec2(r1, r2) - 0.5) * cell * 1.3;
	vec2 uv = (at - middle + half_size) / (2.0 * half_size);
	float d = distance(at, player_pos.xz);
	float macro = textureLod(detail_noise, at * 0.011, 0.0).r;
	float mid = textureLod(detail_noise, at * 0.053 + 0.31, 0.0).r;
	float clump = mix(1.0, smoothstep(0.5, 0.62, mid * 0.6 + macro * 0.4 + (r3 - 0.5) * 0.12), patchy);
	float grow = smoothstep(0.35, 0.8, texture(grow_map, uv).r + (r3 - 0.5) * 0.25) * clump;
	grow *= 1.0 - smoothstep(reach * 0.72, reach * 0.98, d);
	grow *= smoothstep(inner * 0.72, inner * 0.98 + 0.001, d);
	float h = tall * grow * mix(0.55, 1.35, r2) * mix(0.75, 1.3, mid);
	float a = r1 * 6.2831;
	vec3 v = VERTEX;
	v.xz -= INSTANCE_CUSTOM.xy;
	float k = clamp(v.y, 0.0, 1.0);
	v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz * wide * mix(0.8, 1.25, r3) * step(0.02, grow);
	// Wind goes over in waves, and Jax pushes it flat where he stands
	float gust = sin(TIME * (1.1 + wind.w * 0.4) + at.x * 0.21 + at.y * 0.17) * 0.5 + sin(TIME * 2.7 + at.x * 0.7 - at.y * 0.45) * 0.22;
	vec2 lean = (wind.xy * 0.18 + vec2(gust * 0.22)) * k * k * h * 1.6;
	vec2 away = at - player_pos.xz;
	float close = smoothstep(0.85, 0.15, length(away)) * step(abs(land(at) - player_pos.y), 1.0);
	lean += normalize(away + 1e-4) * close * h * k * 1.1;
	float y = land(at);
	VERTEX = vec3(at.x + v.x + lean.x, y - 0.03 + k * h * (1.0 - close * 0.6), at.y + v.z + lean.y);
	float e = 1.2;
	ground_n = normalize(vec3(land(at - vec2(e, 0.0)) - land(at + vec2(e, 0.0)), 2.0 * e, land(at - vec2(0.0, e)) - land(at + vec2(0.0, e))));
	NORMAL = normalize(ground_n + vec3(v.x, 0.0, v.z) * 0.6);
	vec3 c = texture(color_map, ((at - middle + half_size) / (2.0 * half_size) * (grid - 1.0) + 0.5) / grid).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grey), c, saturation * mix(0.9, 1.12, mid)) * brightness * mix(0.86, 1.14, macro) * mix(0.93, 1.07, mid);
	vec3 top = mix(c, tip.rgb * brightness, tip_mix) * mix(0.85, 1.3, r2);
	shade = mix(c * 0.62, top, k) * under_clouds(VERTEX);
	up = k;
}

void fragment() {
	ALBEDO = shade;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(ground_n, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, 0.35)), 0.0)).xyz);
	ROUGHNESS = 0.85;
	SPECULAR = 0.18;
	BACKLIGHT = shade * 0.45 * up;
	AO = mix(0.45, 1.0, up);
	AO_LIGHT_AFFECT = 0.35;
}
