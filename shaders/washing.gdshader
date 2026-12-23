shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// A sheet on a line: held along its top edge and blown about below it.

#include "res://shaders/weather.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 stripe : source_color = vec4(1.0, 1.0, 1.0, 0.0);

varying vec3 at;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float down = UV.y;
	float t = TIME * 1.7 + home.x * 0.7 + home.z * 0.9;
	float push = (0.55 + 0.45 * sin(t * 0.37)) * down * down;
	VERTEX.z += (sin(t + UV.x * 3.0) * 0.16 + 0.34) * push;
	VERTEX.z += sin(t * 2.3 - down * 5.0 + UV.x * 6.0) * 0.045 * down;
	VERTEX.y += push * 0.12;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = n * sign(dot(n, VIEW));
	float band = step(0.5, fract(UV.x * 5.0)) * stripe.a;
	vec3 c = mix(tint.rgb, stripe.rgb, band) * (0.9 + 0.1 * sin(UV.x * 90.0) * sin(UV.y * 90.0));
	ALBEDO = c * under_clouds(at);
	ROUGHNESS = 0.92;
	BACKLIGHT = c * 0.45;
}
