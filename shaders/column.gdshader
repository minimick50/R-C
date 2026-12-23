shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A column of light in the air: strongest at the ground, gone at the top, and with no edge to it from any side.
uniform vec4 tint : source_color = vec4(0.65, 0.5, 1.0, 1.0);
uniform float strength = 0.30;
uniform float height = 30.0;
varying float v_y;
varying vec2 v_xz;

void vertex() {
	v_y = VERTEX.y / height + 0.5;
	v_xz = VERTEX.xz;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float wave = 0.75 + 0.25 * sin(v_y * height * 0.9 - TIME * 2.2 + sin(atan(v_xz.y, v_xz.x) * 3.0) * 0.8);
	ALBEDO = tint.rgb;
	ALPHA = strength * pow(facing, 2.4) * pow(clamp(1.0 - v_y, 0.0, 1.0), 1.8) * wave * smoothstep(1.0, 9.0, length(VERTEX));
}
