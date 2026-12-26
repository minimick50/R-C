shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Light standing out from behind something in all directions, turning slowly.

uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float on = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float wide = smoothstep(0.35, 1.0, 0.5 + 0.5 * sin(a * 7.0 + TIME * 0.4));
	float thin = smoothstep(0.55, 1.0, 0.5 + 0.5 * sin(a * 12.0 - TIME * 0.55 + 1.0));
	float far = 1.0 - smoothstep(0.1 + 0.15 * on, 0.35 + 0.65 * on, r);
	float v = (wide * 0.42 + thin * 0.3) * far * smoothstep(0.02, 0.2, r) + exp(-r * r * 9.0) * 0.5;
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.25 * exp(-r * r * 14.0)) * 1.3;
	ALPHA = clamp(v * on, 0.0, 1.0);
}
