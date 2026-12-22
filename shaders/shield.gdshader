shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 color : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float strength = 1.0;

void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float lines = smoothstep(0.85, 1.0, sin(UV.y * 80.0 + TIME * 4.0) * 0.5 + 0.5);
	ALBEDO = color.rgb * (fres * 1.5 + lines * 0.3) * strength;
}
