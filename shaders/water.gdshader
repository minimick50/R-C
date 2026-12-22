shader_type spatial;
render_mode cull_disabled, depth_draw_always;

uniform vec4 shallow : source_color = vec4(0.18, 0.62, 0.62, 0.75);
uniform vec4 deep : source_color = vec4(0.05, 0.25, 0.32, 0.9);
uniform sampler2D wave_noise : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 0.4 + TIME * 1.2) * 0.05 + cos(wpos.z * 0.3 + TIME) * 0.05;
}

void fragment() {
	vec2 uv1 = wpos.xz * 0.05 + vec2(TIME * 0.02, TIME * 0.01);
	vec2 uv2 = wpos.xz * 0.08 - vec2(TIME * 0.015, -TIME * 0.02);
	float n = texture(wave_noise, uv1).r * 0.5 + texture(wave_noise, uv2).r * 0.5;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(deep.rgb, shallow.rgb, n);
	ALBEDO = c;
	ALPHA = mix(shallow.a, 0.95, fres);
	ROUGHNESS = 0.05;
	METALLIC = 0.1;
	SPECULAR = 0.8;
	NORMAL_MAP = vec3(n * 0.4 + 0.3, n * 0.4 + 0.3, 1.0);
	EMISSION = vec3(0.0, 0.05, 0.05) + smoothstep(0.62, 0.7, n) * vec3(0.15, 0.25, 0.25);
}
