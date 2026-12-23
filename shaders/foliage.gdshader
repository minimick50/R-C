shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Plants and scattered rocks. Vertex colour is the finished colour with shading baked in; its alpha says what it is:
// 1 = leaf (light shines through, leafy grain), 0.5 = bark, 0 = stone and petals.

uniform vec4 tint : source_color = vec4(1.0);
uniform float sway = 0.12;
uniform float emission_strength = 0.0;
uniform float push = 0.0;                       // how much it bends away from Jax
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_tex : filter_linear_mipmap, repeat_enable;
uniform float detail = 1.0;
uniform sampler2D sprig_tex : filter_linear_mipmap, repeat_disable;   // leaf cards: R = light and shade, A = shape
global uniform vec4 wind;
global uniform vec3 player_pos;
global uniform vec4 biome_top;

#include "res://shaders/weather.gdshaderinc"

varying vec3 pos;
varying vec3 onrm;
varying float kind;
varying float far;
varying vec3 sky;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	pos = VERTEX;
	onrm = NORMAL;
	sky = under_clouds((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	kind = COLOR.a;
	far = clamp((distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD) - 12.0) / 90.0, 0.0, 1.0);
	float h = max(VERTEX.y, 0.0);
	float t = TIME * (0.9 + wind.w * 0.5) + wp.x * 0.13 + wp.z * 0.11;
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 + wp.x * 0.02);
	VERTEX.x += (sin(t) + 0.35 * sin(t * 2.7 + VERTEX.z * 2.0)) * sway * h * 0.15 * gust;
	VERTEX.z += cos(t * 0.8) * sway * h * 0.1 * gust;
	if (push > 0.0) {
		vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 d = v.xz - player_pos.xz;
		float near = smoothstep(1.3, 0.2, length(d)) * smoothstep(1.6, 0.4, abs(wp.y - player_pos.y));
		vec3 bend = vec3(normalize(d + 1e-4) * near * h * push, -near * h * 0.5 * push).xzy;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(bend, 0.0)).xyz;
	}
}

void fragment() {
	vec3 c = COLOR.rgb * tint.rgb;
	float leaf = smoothstep(0.7, 0.9, kind);
	float stone = 1.0 - smoothstep(0.1, 0.35, kind);
	vec3 a = abs(onrm);
	vec2 uv = a.y > max(a.x, a.z) ? pos.xz : (a.x > a.z ? pos.zy : pos.xy);
	bool card = UV.x > -0.5;
	float shape = 1.0;
	if (card) {
		vec4 sp = texture(sprig_tex, UV);
		shape = sp.a * (1.0 + far * 1.4);
		c *= 0.55 + sp.r * 0.95;
	} else if (detail > 0.0) {
		vec4 t;
		if (leaf > 0.5) {
			t = texture(leaf_tex, uv * 0.33);
		} else if (stone > 0.5) {
			t = texture(stone_tex, uv * 0.3);
		} else {
			t = texture(bark_tex, uv * 0.35);
		}
		c *= mix(1.0, 0.45 + t.b * 1.1, detail * (leaf > 0.5 ? 0.75 : 0.9));
		vec2 n = (t.rg * 2.0 - 1.0) * detail;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(a.y > 0.6 ? vec3(n.x, 0.0, -n.y) : vec3(n.x, n.y, n.x), 0.0)).xyz * 0.8);
	}
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	c = mix(c, biome_top.rgb, smoothstep(0.55, 0.85, wn.y) * biome_top.a * stone * detail);
	if (!FRONT_FACING && !card) {
		NORMAL = -NORMAL;
	}
	ALBEDO = c * sky;
	ALPHA = shape;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = mix(0.9, 0.72, leaf);
	SPECULAR = 0.25;
	BACKLIGHT = c * (card ? 0.75 : 0.5) * leaf;
	EMISSION = c * emission_strength * mix(1.0, 0.25, leaf);
}
