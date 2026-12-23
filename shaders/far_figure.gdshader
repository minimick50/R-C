shader_type spatial;
render_mode cull_back, diffuse_burley;
// Somebody at the far end of the street: all of their clothes in one piece, each corner carrying its own colour.

uniform float rim : hint_range(0.0, 1.0) = 0.25;

instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 fx_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

#include "res://shaders/weather.gdshaderinc"

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c * under_clouds((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * (1.0 - fx.x * 0.6);
	EMISSION = fx_tint.rgb * fx.x * 1.6;
	ROUGHNESS = COLOR.a;
	SPECULAR = 0.4;
	RIM = rim;
	RIM_TINT = 0.45;
}
