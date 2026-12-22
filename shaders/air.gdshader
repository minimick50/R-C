shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// The glow of air round a planet: drawn on a slightly bigger shell, brightest at the limb and on the sunny side.
uniform vec4 air : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.3, 0.8);
uniform float edge = 0.32;

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float f = clamp(dot(NORMAL, -VIEW) * -1.0, 0.0, 1.0);
	f = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float g = pow(smoothstep(0.0, edge, f), 2.2);
	float day = smoothstep(-0.35, 0.5, dot(wn, normalize(sun_dir)));
	ALBEDO = air.rgb * g * (0.04 + day) * 0.9;
}
