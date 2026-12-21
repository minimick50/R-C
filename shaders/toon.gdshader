shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_tint : source_color = vec4(0.42, 0.45, 0.68, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float rim_strength = 0.18;
uniform bool can_fade = true;

#include "res://shaders/occlude.gdshaderinc"

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (can_fade && occluding(world_pos, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = albedo.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission_color.rgb * emission_color.a + flash.rgb * flash.a;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.0, 0.04, ndl);
	lit *= smoothstep(0.3, 0.45, ATTENUATION);
	vec3 band = mix(shade_tint.rgb, vec3(1.0), lit);
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
	float rim = smoothstep(0.62, 0.68, 1.0 - dot(NORMAL, VIEW)) * lit * rim_strength;
	DIFFUSE_LIGHT += vec3(rim) * LIGHT_COLOR / PI;
}
