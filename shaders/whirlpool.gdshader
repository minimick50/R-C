shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float spin = 0.0;
uniform vec4 deep : source_color = vec4(0.02, 0.12, 0.35, 1.0);
uniform vec4 foam : source_color = vec4(0.92, 0.97, 1.0, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float arms = sin(a * 4.0 + log(r + 0.04) * 7.0 + spin);
	float line = smoothstep(0.82, 0.97, arms) * smoothstep(0.08, 0.3, r);
	float fine = smoothstep(0.9, 1.0, sin(a * 9.0 + log(r + 0.04) * 13.0 + spin * 1.6)) * 0.5;
	float edge = 1.0 - smoothstep(0.7, 1.0, r);
	vec3 col = mix(deep.rgb, foam.rgb, clamp(line + fine * r, 0.0, 1.0));
	col *= mix(0.35, 1.0, smoothstep(0.0, 0.45, r));
	ALBEDO = col;
	ALPHA = edge * mix(0.95, 0.75, r) * clamp(0.35 + line + (1.0 - r), 0.0, 1.0);
}
