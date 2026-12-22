shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Fills a hidden second picture with how far away everything is, for the lens blur of photo mode.
// Written as d / (d + 20), so that near things get most of the precision.

uniform sampler2D depth : hint_depth_texture, filter_nearest;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).x, 1.0);
	float d = -v.z / v.w;
	ALBEDO = vec3(clamp(d / (d + 20.0), 0.0, 1.0));
}
