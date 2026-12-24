shader_type spatial;
render_mode skip_vertex_transform, cull_back;
// Gravel that is always all round the camera: each piece belongs to a box of space that repeats for ever, so none ever needs moving
// by hand. It is what tells the eye how fast the ship is going.

uniform vec3 centre;
uniform float reach = 150.0;
uniform vec4 tint : source_color = vec4(0.5, 0.45, 0.42, 1.0);

varying float v_shade;

void vertex() {
	float odd = fract(float(INSTANCE_ID) * 0.61803);
	vec3 r = mod(MODEL_MATRIX[3].xyz - centre + reach, 2.0 * reach) - reach;
	float d = length(r);
	float size = (1.0 - smoothstep(0.75, 0.98, d / reach)) * smoothstep(7.0, 20.0, d);
	vec3 ax = normalize(vec3(odd - 0.5, fract(odd * 7.0) - 0.5, fract(odd * 31.0) - 0.5) + 1e-3);
	float a = TIME * (0.3 + 1.4 * odd);
	mat3 turn = mat3(MODEL_MATRIX);
	vec3 v = turn * VERTEX;
	vec3 n = normalize(turn * NORMAL);
	v = v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a));
	n = n * cos(a) + cross(ax, n) * sin(a) + ax * dot(ax, n) * (1.0 - cos(a));
	VERTEX = (VIEW_MATRIX * vec4(centre + r + v * size, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	v_shade = 0.7 + 0.6 * odd;
}

void fragment() {
	ALBEDO = tint.rgb * v_shade;
	ROUGHNESS = 0.95;
}
