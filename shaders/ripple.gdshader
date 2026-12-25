shader_type spatial;
render_mode world_vertex_coords, depth_draw_never, shadows_disabled, cull_disabled;
// Rings spreading over water. Each has its birth, its life, how wide it gets and how strong it is in INSTANCE_CUSTOM (see wade.gd).

uniform float now = 0.0;
varying float age;
varying flat float power;
varying float thin;

void vertex() {
	age = clamp((now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.01), 0.0, 1.0);
	power = INSTANCE_CUSTOM.w;
	vec3 c = MODEL_MATRIX[3].xyz;
	float wide = age >= 1.0 ? 0.0 : INSTANCE_CUSTOM.z * (0.18 + 0.82 * sqrt(age));
	thin = clamp(1.3 / max(wide, 0.01), 0.25, 1.0);
	VERTEX = c + (VERTEX - c) * wide;
	// Rides on the same swell as water.gdshader
	VERTEX.y += sin(VERTEX.x * 0.4 + TIME * 1.2) * 0.05 + cos(VERTEX.z * 0.3 + TIME) * 0.05 + 0.03;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

// As wide on the water for a big ring as for a small one
float line(float r, float at, float w) {
	return smoothstep(w * thin, 0.0, abs(r - at));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p) + 0.01 * sin(atan(p.y, p.x) * 3.0 + power * 40.0);
	float a = line(r, 0.93, 0.07) + 0.45 * line(r, 0.69, 0.06) + 0.2 * line(r, 0.44, 0.05);
	ALBEDO = vec3(0.88, 0.97, 1.0);
	ROUGHNESS = 0.35;
	ALPHA = clamp(a * power * pow(max(1.0 - age, 0.0), 1.4), 0.0, 0.8);
}
