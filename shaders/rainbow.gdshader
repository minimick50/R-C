shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength = 0.0;
uniform float inner_r = 230.0;
uniform float outer_r = 262.0;

varying float radius;

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void vertex() {
	radius = length(VERTEX.xz);
}

void fragment() {
	float band = clamp((outer_r - radius) / (outer_r - inner_r), 0.0, 1.0);
	vec3 col = hsv2rgb(vec3(band * 0.75, 0.9, 1.0));
	float edge = smoothstep(0.0, 0.2, band) * smoothstep(1.0, 0.8, band);
	ALBEDO = col;
	ALPHA = strength * edge * 0.35;
}
