shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Fire: tongues that lick upwards, tear off and go out. One upright card that always faces whoever looks, the fire's foot at its lower edge.
// The colour goes from the heart outwards: heart, body, tip. Every fire has its own rhythm, by where it stands.

uniform vec4 heart : source_color = vec4(1.0, 0.93, 0.62, 1.0);
uniform vec4 body : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform vec4 tip : source_color = vec4(0.75, 0.12, 0.03, 1.0);
uniform float power = 1.7;
uniform float cover = 0.55;       // how much of what is behind it a flame hides: more by daylight

varying flat float own;

void vertex() {
	own = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.731, 0.397, 0.517))) * 40.0;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 to = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 side = cross(up, to);
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	mat4 turned = mat4(vec4(side * length(MODEL_MATRIX[0].xyz), 0.0), MODEL_MATRIX[1], vec4(normalize(cross(side, up)), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = TIME + own;
	// The whole of it sways, more towards the top
	x += (soft(vec2(own, t * 1.3)) - 0.5) * 0.7 * h * h + (soft(vec2(h * 2.4 - t * 2.2, own)) - 0.5) * 0.42 * h;
	float n = soft(vec2(x * 2.6 + own, h * 2.3 - t * 2.5)) * 0.6 + soft(vec2(x * 5.7 - own, h * 4.8 - t * 4.3)) * 0.4;
	// A teardrop, eaten away from the edges and the top
	float wide = mix(0.62, 0.05, pow(h, 0.85)) * smoothstep(-0.10, 0.16, h) * 1.25;
	float d = 1.0 - abs(x) / max(wide, 0.01);
	float fire = d + (n - 0.5) * (0.9 + 1.7 * h) - h * h * 0.75;
	float a = smoothstep(0.02, 0.22, fire) * smoothstep(1.0, 0.82, h) * smoothstep(0.0, 0.07, h);
	float hot = smoothstep(0.25, 1.05, fire + (0.35 - h) * 0.5);
	vec3 c = mix(mix(tip.rgb, body.rgb, smoothstep(0.02, 0.45, fire)), heart.rgb, hot);
	ALBEDO = c * a * (power * (0.75 + 0.6 * hot));
	ALPHA = a * cover;
}
