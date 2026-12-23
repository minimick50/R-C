shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Streaks of air running along a ribbon: UV.x is metres along it, UV.y across, UV2.x a number of its own for each ribbon.
uniform vec4 tint : source_color = vec4(0.7, 0.95, 1.0, 1.0);
uniform float speed = 20.0;
uniform float strength = 0.55;
varying float v_id;

void vertex() {
	v_id = UV2.x;
}

void fragment() {
	float s = UV.x - TIME * speed * (0.85 + 0.3 * fract(v_id * 7.31));
	float k = fract(s / 26.0 + v_id * 3.7);
	float dash = smoothstep(0.0, 0.32, k) * (1.0 - smoothstep(0.36, 0.42, k));
	float soft = 1.0 - pow(abs(UV.y * 2.0 - 1.0), 2.0);
	ALBEDO = tint.rgb;
	ALPHA = strength * dash * soft * smoothstep(1.5, 10.0, length(VERTEX)) * COLOR.a;
}
