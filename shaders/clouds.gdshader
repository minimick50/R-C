shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 top_color : source_color = vec4(1.0, 0.86, 0.78, 1.0);
uniform vec4 low_color : source_color = vec4(0.55, 0.5, 0.7, 1.0);
uniform float scale = 0.012;
uniform float speed = 0.01;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * scale + vec2(TIME * speed, TIME * speed * 0.4);
	float n = fbm(p);
	float billows = smoothstep(0.3, 0.75, n);
	ALBEDO = mix(low_color.rgb, top_color.rgb, billows);
}
