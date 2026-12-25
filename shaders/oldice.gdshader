shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// A sheet of glacier with something in it. Whatever stands behind it is seen blurred, bent and, the deeper it lies, the more like the ice itself:
// so things a little way in are dark shapes against the light that comes down from above.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 deep : source_color = vec4(0.07, 0.24, 0.42, 1.0);
uniform vec4 bright : source_color = vec4(0.42, 0.82, 0.96, 1.0);
uniform float height = 9.0;       // of the sheet, in metres: the light comes in at the top
uniform float reach = 4.2;        // how far in one can see

varying vec3 at;
varying flat vec2 salt;

void vertex() {
	at = VERTEX;
	salt = MODEL_MATRIX[3].xz * 0.37;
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

// A long thin crack wherever a slow wave crosses the middle, for as far as another one lets it
float crack(vec2 p, float thin) {
	float n = soft(p * 0.6 + vec2(soft(p * 1.9), soft(p * 1.9 + 9.0)) * 0.42);
	return smoothstep(thin, 0.0, abs(n - 0.5)) * smoothstep(0.35, 0.7, soft(p * 0.45 + 31.0));
}

void fragment() {
	vec2 p = at.xy + salt;
	vec2 fine = texture(grain, p * 0.21).rg - 0.5;
	vec2 wave = vec2(soft(p * 0.8), soft(p * 0.8 + 17.0)) - 0.5;
	vec3 v = normalize(VIEW);
	float up = clamp(at.y / height + 0.5, 0.0, 1.0);
	// How much ice lies between the face and what is behind it
	vec2 uv = SCREEN_UV + wave * 0.028 + fine * 0.02;
	vec4 back = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, texture(depths, uv).r, 1.0);
	float thick = max(0.0, VERTEX.z - back.z / back.w);
	float clear = exp(-thick * thick / (reach * reach) * 1.35);
	vec3 seen = textureLod(screen, uv, 1.2 + 1.5 * (1.0 - clear)).rgb;
	vec3 glow = mix(deep.rgb, bright.rgb, pow(up, 1.5) * (0.72 + 0.56 * soft(vec2(p.x * 0.9, 3.0)))) * (0.62 + 0.42 * up);
	// The cracks lie at two depths: they slide past each other as one walks by. Bubbles rise in strings behind them
	vec3 t = (INV_VIEW_MATRIX * vec4(v, 0.0)).xyz * mat3(MODEL_MATRIX);
	vec2 slide = t.xy / max(t.z, 0.3);
	float c1 = crack(p, 0.016);
	float c2 = crack(p - slide * 0.7 + 4.0, 0.022);
	vec2 b = p - slide * 0.4;
	vec2 cell = floor(b * vec2(3.0, 4.0));
	vec2 spot = fract(b * vec2(3.0, 4.0)) - 0.5 - (vec2(hash(cell), hash(cell + 5.0)) - 0.5) * 0.5;
	float bubble = smoothstep(0.17, 0.10, length(spot * vec2(1.33, 1.0)) / (0.3 + hash(cell + 2.0))) * step(0.86, hash(cell + 8.0));
	vec3 c = mix(glow, seen * vec3(0.55, 0.8, 0.95) + deep.rgb * 0.22, clear * 0.96);
	c *= 1.0 + (fine.x + fine.y) * 0.9;
	c += bright.rgb * (c1 * 0.5 + c2 * 0.22 + bubble * 0.16) * (0.35 + 0.65 * up);
	float edge = pow(1.0 - clamp(dot(NORMAL, v), 0.0, 1.0), 4.0);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(wave * 0.25 + fine * 0.5, 0.0, 0.0)).xyz);
	ALBEDO = vec3(0.03, 0.05, 0.07) + vec3(0.25) * c1;
	ROUGHNESS = 0.16 + 0.4 * c1;
	SPECULAR = 0.55;
	EMISSION = c * (1.0 - edge * 0.4) + bright.rgb * edge * 0.2;
}
