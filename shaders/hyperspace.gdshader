shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// The lane at lightspeed: ropes of light streaming past down a long tube.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 col_a : source_color = vec4(0.2, 0.55, 1.0, 1.0);
uniform vec4 col_b : source_color = vec4(0.8, 0.4, 1.0, 1.0);
uniform float speed = 1.0;

void fragment() {
	vec2 uv = vec2(UV.x * 5.0 + UV.y * 1.2, UV.y * 1.1 - TIME * 1.1 * speed);
	float a = texture(noise, uv * vec2(1.0, 0.16)).r;
	float b = texture(noise, uv * vec2(3.0, 0.1) + vec2(0.3, -TIME * 0.7 * speed)).r;
	float s = pow(clamp(a * 0.6 + b * 0.55, 0.0, 1.0), 4.5) * 2.6;
	float line = pow(texture(noise, vec2(UV.x * 23.0, UV.y * 0.05 - TIME * 0.6 * speed)).r, 13.0) * 40.0;
	vec3 c = mix(col_a.rgb, col_b.rgb, smoothstep(0.35, 0.65, b)) * s + mix(col_a.rgb, vec3(1.0), 0.75) * line;
	float depth = UV.y;
	float far = smoothstep(1.0, 0.8, depth);
	ALBEDO = c * smoothstep(0.0, 0.12, depth) * far + mix(col_a.rgb, vec3(1.0), 0.55) * pow(smoothstep(0.55, 1.0, depth), 3.0) * 1.7 + mix(col_a.rgb, vec3(1.0), 0.55) * pow(smoothstep(0.45, 0.0, depth), 3.0) * 1.7;
}
