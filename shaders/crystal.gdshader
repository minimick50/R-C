shader_type spatial;
render_mode cull_back, diffuse_burley;
// Starglass: hard facets, bright edges, and light that moves about inside. It is not see-through; the look of depth comes from
// following the view a little way in and finding flaws there.

#include "res://shaders/weather.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.35, 0.9, 1.0, 1.0);
uniform float energy = 1.0;

instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 fx_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float flaw(vec3 p) {
	float a = w_noise(p.xy * vec2(3.1, 0.9) + p.z * 1.7);
	float b = w_noise(p.zy * vec2(3.7, 1.3) - p.x * 1.3 + 11.0);
	return a * b;
}

void fragment() {
	vec3 look = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 n = normalize(cross(dFdx(at), dFdy(at)));
	n *= -sign(dot(n, look));
	float facing = min(abs(dot(n, look)), 1.0);
	// Each face catches the light differently
	float face = 0.5 + 0.5 * dot(n, normalize(vec3(0.45, 0.75, 0.4)));
	face = mix(face, fract(sin(dot(floor(n * 5.0), vec3(12.9, 78.2, 37.7))) * 43758.5), 0.35);
	vec3 in_way = refract(look, n, 0.68);
	float slow = TIME * 0.12;
	float near = flaw(at * 1.6 + in_way * 0.35 + vec3(0.0, slow, 0.0));
	float deep = flaw(at * 1.1 + in_way * 1.1 - vec3(0.0, slow * 0.7, 0.0) + 5.0);
	float glint = smoothstep(0.34, 0.62, near) * 0.9 + smoothstep(0.26, 0.6, deep) * 0.7;
	float edge = pow(1.0 - facing, 2.5);
	vec3 dark = tint.rgb * tint.rgb * vec3(0.06, 0.15, 0.36);
	vec3 rich = pow(tint.rgb, vec3(1.7)) * vec3(0.7, 0.9, 1.0);
	vec3 c = mix(dark, rich, clamp(face * face * 0.9 + glint * 0.45, 0.0, 1.0));
	c = mix(c, mix(tint.rgb, vec3(1.0), 0.45), clamp(glint * glint * 0.4 + edge * 0.6, 0.0, 0.8));
	ALBEDO = c * 0.3;
	EMISSION = c * (0.5 + 0.4 * face + glint * 0.9) * energy + fx_tint.rgb * fx.x * 2.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
}
