shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform, cull_disabled;
// Specks of dust that draw out into lines as the ship gathers speed. Like drift.gdshader, they fill a repeating box round the camera.

uniform vec3 centre;
uniform vec3 way = vec3(0.0, 0.0, -1.0);
uniform float stretch = 1.0;
uniform float reach = 80.0;
uniform vec4 tint : source_color = vec4(0.7, 0.82, 1.0, 0.4);

varying float v_k;

void vertex() {
	vec3 r = mod(MODEL_MATRIX[3].xyz - centre + reach, 2.0 * reach) - reach;
	float d = length(r);
	vec3 side = normalize(cross(way, abs(way.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 up = cross(side, way);
	vec3 v = side * VERTEX.x + up * VERTEX.y + way * VERTEX.z * stretch;
	VERTEX = (VIEW_MATRIX * vec4(centre + r + v, 1.0)).xyz;
	v_k = (1.0 - smoothstep(0.7, 1.0, d / reach)) * smoothstep(4.0, 14.0, d);
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * v_k;
}
