shader_type spatial;
render_mode cull_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform float sway = 0.12;
uniform float emission_strength = 0.0;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float t = TIME * 1.3 + wp.x * 0.13 + wp.z * 0.11;
	VERTEX.x += sin(t) * sway * h * 0.15;
	VERTEX.z += cos(t * 0.8) * sway * h * 0.1;
}

void fragment() {
	vec3 c = COLOR.rgb * tint.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.35;
	EMISSION = c * emission_strength;
}
