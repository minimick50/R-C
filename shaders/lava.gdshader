shader_type spatial;
render_mode cull_disabled;
// Molten rock: dark plates of crust drifting on a bright flow, with white-hot seams between them. crust = 1 freezes it over.

uniform float crust = 0.0;
uniform vec2 flow = vec2(1.6, 0.0);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * (1.0 - crust);
	vec2 p = wpos.xz - flow * t * 0.5;
	vec2 warp = vec2(texture(noise, p * 0.021 + t * 0.004).r, texture(noise, p * 0.021 + 0.5 - t * 0.003).r) - 0.5;
	float a = texture(noise, p * 0.035 + warp * 0.35).r;
	float b = texture(noise, p * 0.09 - warp * 0.25 + 0.3).r;
	float c = texture(noise, p * 0.31 + 0.7).r;
	float h = a * 0.6 + b * 0.3 + c * 0.1;
	float seam = 1.0 - smoothstep(0.0, 0.06, abs(h - 0.5));
	float plate = max(smoothstep(0.5, 0.56, h), 1.0 - smoothstep(0.34, 0.41, h));
	vec3 hot = mix(vec3(0.85, 0.1, 0.01), vec3(1.0, 0.36, 0.04), smoothstep(0.38, 0.5, h));
	hot += vec3(1.0, 0.55, 0.15) * seam * 0.45;
	vec3 rock = mix(vec3(0.02, 0.012, 0.014), vec3(0.09, 0.06, 0.06), c);
	float cool = max(plate * 0.96, crust * (1.0 - seam * 0.5));
	ALBEDO = rock;
	ROUGHNESS = 0.9;
	EMISSION = mix(hot * (1.35 + 0.2 * sin(TIME * 1.3 + a * 12.0)), hot * 0.05, cool);
}
