shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// A star whale: a dark back like the sky it swims in, a pale belly, and lights under the skin that run from nose to tail when it
// sings. Vertex colour: R = open to the sky, G = how far under the belly, B = where the lights are thickest. The nose is at -Z.

uniform vec4 back : source_color = vec4(0.10, 0.12, 0.30, 1.0);
uniform vec4 belly : source_color = vec4(0.46, 0.5, 0.64, 1.0);
uniform vec4 lights : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform vec4 lights2 : source_color = vec4(1.0, 0.75, 0.4, 1.0);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float beat = 0.0;            // where it is in its stroke
uniform float song = 0.0;            // 0 quiet, 1 in full voice

varying vec3 v_at;

void vertex() {
	v_at = VERTEX;
	float back_ = smoothstep(-22.0, 62.0, VERTEX.z);
	// The stroke runs down the body, growing towards the tail, and the fins row a little behind it
	float wave = sin(beat - VERTEX.z * 0.045);
	VERTEX.y += wave * back_ * back_ * 11.0;
	float fin = smoothstep(15.0, 46.0, abs(VERTEX.x)) * (1.0 - smoothstep(20.0, 36.0, VERTEX.z));
	VERTEX.y += sin(beat - 0.9) * fin * 9.0;
	VERTEX.z += cos(beat - 0.9) * fin * 3.0;
}

vec2 cell(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void fragment() {
	float mottle = texture(noise, v_at.xz * 0.006 + v_at.y * 0.004).r * 0.6 + texture(noise, v_at.xz * 0.034 + v_at.y * 0.02).r * 0.4;
	vec3 c = mix(back.rgb * (0.65 + 0.9 * mottle), belly.rgb * (0.75 + 0.4 * mottle), smoothstep(0.25, 0.85, COLOR.g + (mottle - 0.5) * 0.3));
	ALBEDO = c * mix(0.45, 1.0, COLOR.r);
	ROUGHNESS = 0.42;
	SPECULAR = 0.6;
	RIM = 0.7;
	RIM_TINT = 0.4;
	// Constellations: a dot or none in each patch of skin
	vec2 p = vec2(v_at.z * 0.30, atan(v_at.x, v_at.y + 2.0) * 7.0);
	vec2 id = floor(p);
	vec2 h = cell(id);
	float r = length(fract(p) - 0.25 - h * 0.5);
	float dot_ = smoothstep(0.17, 0.03, r) * step(0.42, fract(h.x * 17.0 + h.y * 5.0)) * COLOR.b * (1.0 - smoothstep(16.0, 22.0, abs(v_at.x)));
	float run = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(v_at.z * 0.09 - TIME * 2.4 + h.x * 0.8), 3.0);
	EMISSION = mix(lights.rgb, lights2.rgb, step(0.8, h.y)) * dot_ * (0.9 + 3.2 * song * run) * 1.5 + back.rgb * 0.10;
}
