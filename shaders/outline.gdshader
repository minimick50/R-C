shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float thickness = 0.04;
uniform vec4 color : source_color = vec4(0.09, 0.07, 0.12, 1.0);

void vertex() {
	VERTEX += normalize(NORMAL) * thickness;
}

void fragment() {
	ALBEDO = color.rgb;
}
