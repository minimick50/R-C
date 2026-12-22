shader_type spatial;
render_mode depth_draw_always, specular_schlick_ggx;
// Water that is clear at the edge and deep in the middle, with two sets of ripples, foam along the shore, and sparkle.

uniform vec4 shallow : source_color = vec4(0.18, 0.62, 0.62, 0.75);
uniform vec4 deep : source_color = vec4(0.05, 0.25, 0.32, 0.9);
uniform sampler2D wave_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 0.4 + TIME * 1.2) * 0.05 + cos(wpos.z * 0.3 + TIME) * 0.05;
}

// Height and slope of six crossing swells, bent a little by noise so that they never line up.
vec3 swell(vec2 p) {
	vec3 o = vec3(0.0);
	vec2 d = vec2(1.0, 0.0);
	float f = 0.5;
	float a = 1.0;
	for (int i = 0; i < 6; i++) {
		float k = dot(p, d) * f + TIME * (0.7 + f * 0.55);
		o += a * vec3(sin(k), cos(k) * d.x * f, cos(k) * d.y * f);
		d = mat2(vec2(0.42, 0.907), vec2(-0.907, 0.42)) * d;
		f *= 1.62;
		a *= 0.6;
	}
	return o;
}

void fragment() {
	float drift = texture(wave_noise, wpos.xz * 0.012 + TIME * 0.004).r;
	vec3 sw = swell(wpos.xz + drift * 7.0);
	float n = 0.8 + sw.x * 0.16;
	float near = clamp(1.0 - length(VERTEX) / 90.0, 0.0, 1.0);
	vec3 wn = normalize(vec3(-sw.y * 0.075 * near, 1.0, -sw.z * 0.075 * near));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float thick = max(0.0, VERTEX.z - v.z / v.w);
	float dive = clamp(1.0 - exp(-thick * 0.42), 0.0, 1.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(shallow.rgb, deep.rgb, clamp(dive + (0.8 - n) * 0.35, 0.0, 1.0));
	float line = thick * 1.5 + (n - 0.8) * 1.1;
	float foam = (1.0 - smoothstep(0.12, 0.5, line)) * smoothstep(0.0, 0.05, thick) * (0.55 + 0.45 * sin(thick * 9.0 - TIME * 1.6 + n * 6.0));
	float glint = smoothstep(1.02, 1.14, n) * near;
	ALBEDO = mix(c, vec3(0.95, 0.99, 1.0), clamp(foam, 0.0, 0.85));
	ALPHA = clamp(mix(0.35, max(shallow.a, 0.9), dive) + fres * 0.4 + foam * 0.5, 0.0, 0.97);
	ROUGHNESS = mix(0.06, 0.6, foam);
	SPECULAR = 0.7;
	EMISSION = c * 0.06 + vec3(0.5, 0.6, 0.6) * glint * 0.25;
}
