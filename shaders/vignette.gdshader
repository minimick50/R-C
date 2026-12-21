shader_type canvas_item;

uniform float strength = 0.3;
uniform vec4 tint : source_color = vec4(0.05, 0.08, 0.2, 1.0);

void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.25, 1.0);
	float v = smoothstep(0.42, 0.85, length(d));
	COLOR = vec4(tint.rgb, v * strength);
}
