shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_tint : source_color = vec4(0.36, 0.42, 0.56, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float rim_strength = 0.12;
uniform float grain = 0.14;
uniform bool can_fade = true;

#include "res://shaders/occlude.gdshaderinc"

varying vec3 world_pos;
varying vec3 world_nrm;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (can_fade && occluding(world_pos, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy)) {
		discard;
	}
	// Brushy, hand-painted variation: big soft blotches plus finer strokes.
	float n = vnoise(world_pos * 0.35) * 0.65 + vnoise(world_pos * vec3(2.2, 0.7, 2.2)) * 0.35;
	vec3 col = albedo.rgb * (1.0 - grain * 0.5 + grain * n);
	// Warm the tops, cool the undersides a touch.
	col *= mix(vec3(0.88, 0.9, 1.0), vec3(1.04, 1.02, 0.96), clamp(world_nrm.y * 0.5 + 0.5, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission_color.rgb * emission_color.a + flash.rgb * flash.a;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (!LIGHT_IS_DIRECTIONAL) {
		// Lamps and fires: soft falloff, no flat fill across their whole range.
		DIFFUSE_LIGHT += smoothstep(-0.2, 0.4, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	} else {
		// Soft three-step ramp instead of a hard cel band.
		float lit = smoothstep(-0.15, 0.1, ndl) * 0.55 + smoothstep(0.25, 0.6, ndl) * 0.45;
		lit *= mix(0.25, 1.0, smoothstep(0.2, 0.55, ATTENUATION));
		vec3 band = mix(shade_tint.rgb, vec3(1.0), lit);
		DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
		float rim = smoothstep(0.55, 0.8, 1.0 - dot(NORMAL, VIEW)) * smoothstep(0.0, 0.3, ndl) * rim_strength;
		DIFFUSE_LIGHT += vec3(rim) * LIGHT_COLOR / PI;
	}
}
