shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// A sheet on a line: held along its top edge and blown about below it.

#include "res://shaders/weather.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 stripe : source_color = vec4(1.0, 1.0, 1.0, 0.0);

varying vec3 at;

// How far out of its own plane a point of the cloth is
float billow(vec2 uv, float t) {
	float push = (0.55 + 0.45 * sin(t * 0.37)) * uv.y * uv.y;
	return (sin(t + uv.x * 3.0) * 0.16 + 0.34) * push + sin(t * 2.3 - uv.y * 5.0 + uv.x * 6.0) * 0.045 * uv.y;
}

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.7 + home.x * 0.7 + home.z * 0.9;
	float z = billow(UV, t);
	float across = (billow(UV + vec2(0.05, 0.0), t) - z) / 0.05;
	float down = (billow(UV + vec2(0.0, 0.05), t) - z) / 0.05;
	VERTEX.z += z;
	VERTEX.y += (0.55 + 0.45 * sin(t * 0.37)) * UV.y * UV.y * 0.12;
	NORMAL = normalize(vec3(-across, down, 1.0));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	NORMAL = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	float band = step(0.5, fract(UV.x * 5.0)) * stripe.a;
	float fine = 1.0 - smoothstep(0.004, 0.02, fwidth(UV.x) + fwidth(UV.y));
	vec3 c = mix(tint.rgb, stripe.rgb, band) * (0.94 + 0.08 * sin(UV.x * 90.0) * sin(UV.y * 90.0) * fine);
	ALBEDO = c * under_clouds(at);
	ROUGHNESS = 0.92;
	BACKLIGHT = c * 0.45;
}
