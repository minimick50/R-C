shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform vec4 color_a : source_color = vec4(0.95, 0.6, 0.35, 1.0);
uniform vec4 color_b : source_color = vec4(0.75, 0.35, 0.5, 1.0);
uniform vec3 light_dir = vec3(0.6, 0.3, 0.7);
uniform float bands = 9.0;

varying vec3 local_n;

void vertex() {
	local_n = normalize(VERTEX);
}

void fragment() {
	float b = sin(local_n.y * bands + sin(local_n.x * 4.0) * 0.6) * 0.5 + 0.5;
	vec3 c = mix(color_a.rgb, color_b.rgb, b);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float lit = clamp(dot(wn, normalize(light_dir)) * 0.9 + 0.25, 0.08, 1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = c * lit + vec3(0.7, 0.85, 1.0) * rim * 0.5;
}
