shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// An engine flame: hot at the nozzle, fading along its length, brighter where you look through its middle.
uniform vec4 color : source_color = vec4(0.3, 0.75, 1.0, 1.0);
uniform float power = 1.6;

void fragment() {
	float along = clamp(UV.y, 0.0, 1.0);
	float body = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float flick = 0.88 + 0.12 * sin(TIME * 47.0 + UV.y * 21.0);
	float k = pow(1.0 - along, 1.7) * body * flick;
	ALBEDO = mix(color.rgb, vec3(1.0), pow(1.0 - along, 5.0) * 0.75) * k * power;
}
