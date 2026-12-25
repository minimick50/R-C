shader_type spatial;
render_mode cull_back, diffuse_burley;
// Somebody at the far end of the street: all of their clothes in one piece, each corner carrying its own colour.

uniform float rim : hint_range(0.0, 1.0) = 0.25;

instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 fx_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

#include "res://shaders/weather.gdshaderinc"

void fragment() {
	// Along the edge of a shape a colour can come out a hair below nothing, and has no power then: a black dot, and a glow round it
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = c * under_clouds((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * (1.0 - fx.x * 0.6);
	EMISSION = fx_tint.rgb * fx.x * 1.6;
	ROUGHNESS = clamp(COLOR.a, 0.05, 1.0);
	SPECULAR = 0.4;
	RIM = rim;
	RIM_TINT = 0.45;
}
