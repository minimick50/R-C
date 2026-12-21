shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float thickness = 0.04;
uniform vec4 color : source_color = vec4(0.09, 0.07, 0.12, 1.0);
uniform bool can_fade = true;

#include "res://shaders/occlude.gdshaderinc"

varying vec3 world_pos;

void vertex() {
	VERTEX += normalize(NORMAL) * thickness;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (can_fade && occluding(world_pos, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = color.rgb;
}
