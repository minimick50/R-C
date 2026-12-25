shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The rock round the edge of every world. Everything is placed by position in the world, never by the model, so that the
// same few pieces of cliff never show the same face twice: beds of coloured rock run level from one to the next, big
// shapes take over from fine grain in the distance, water has streaked it, and sand or snow has drifted against its foot.

uniform vec4 tint : source_color = vec4(0.6, 0.5, 0.4, 1.0);
uniform vec4 pale : source_color = vec4(0.8, 0.7, 0.6, 1.0);     // the light beds
uniform vec4 deep : source_color = vec4(0.4, 0.3, 0.25, 1.0);    // the dark ones
uniform float strata : hint_range(0.0, 1.0) = 0.8;               // how clearly the beds show
uniform float bed = 0.30;                                        // beds to the metre
uniform float streaks : hint_range(0.0, 1.0) = 0.4;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 0.13;
uniform float wobble = 1.0;                                      // how far the beds stray from level: less for a whole mountain
uniform float bump = 1.4;
uniform float dressing : hint_range(0.0, 1.0) = 0.6;

global uniform vec4 biome_top;
global uniform float biome_wet;

#include "res://shaders/weather.gdshaderinc"

varying vec3 v_at;
varying vec3 v_up;
varying float v_foot;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float flat_noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.23))) + vec4(0.0, 12.99, 78.23, 91.22)) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_foot = VERTEX.y * length(MODEL_MATRIX[1].xyz);
}

// One look at the rock from the side it faces: relief in xyz, brightness in w
vec4 rock(vec3 p, vec3 dx, vec3 dy, vec3 w) {
	vec4 o = vec4(0.0);
	if (w.x > 0.04) {
		vec4 t = textureGrad(surface, vec2(p.z, -p.y), vec2(dx.z, -dx.y), vec2(dy.z, -dy.y));
		o += vec4(0.0, t.y * 2.0 - 1.0, t.x * 2.0 - 1.0, t.b) * w.x;
	}
	if (w.y > 0.04) {
		vec4 t = textureGrad(surface, p.xz, dx.xz, dy.xz);
		o += vec4(t.x * 2.0 - 1.0, 0.0, 1.0 - t.y * 2.0, t.b) * w.y;
	}
	if (w.z > 0.04) {
		vec4 t = textureGrad(surface, vec2(p.x, -p.y), vec2(dx.x, -dx.y), vec2(dy.x, -dy.y));
		o += vec4(t.x * 2.0 - 1.0, t.y * 2.0 - 1.0, 0.0, t.b) * w.z;
	}
	return o;
}

void fragment() {
	vec3 dx = dFdx(v_at);
	vec3 dy = dFdy(v_at);
	vec3 up = normalize(v_up);
	vec3 w = abs(up);
	w = w * w * w * w;
	w /= (w.x + w.y + w.z);
	float away = length(VERTEX);
	float big = smoothstep(14.0, 75.0, away);
	float wander = noise(v_at * vec3(0.045, 0.02, 0.045));
	// Fine grain close to, the same rock five times larger behind it, turned and stretched so that neither repeats with the other
	vec4 a = rock(v_at * tile, dx * tile, dy * tile, w);
	vec3 far_tile = vec3(tile * 0.19, tile * 0.27, tile * 0.19);
	vec3 shift = vec3(wander * 0.35, wander * 0.2, 0.37);
	vec4 b = rock((v_at.zyx * vec3(-1.0, 1.0, 1.0)) * far_tile + shift, dx.zyx * vec3(-1.0, 1.0, 1.0) * far_tile, dy.zyx * vec3(-1.0, 1.0, 1.0) * far_tile, w.zyx);
	b.xyz = b.zyx * vec3(1.0, 1.0, -1.0);
	float shade = mix(a.w, b.w, mix(0.35, 0.72, big));

	// Beds of rock, a little out of level and thicker in some places than others
	float lie = v_at.y * bed + ((wander - 0.5) * 1.7 + (noise(v_at * 0.16) - 0.5) * 0.4 + (shade - 0.5) * 0.35) * wobble;
	float beds = flat_noise(vec2(lie, 3.5));
	float fine = flat_noise(vec2(lie * 4.3, 9.5));
	float level = beds * 0.68 + fine * 0.32;
	vec3 c = mix(deep.rgb, tint.rgb, smoothstep(0.22, 0.50, level));
	c = mix(c, pale.rgb, smoothstep(0.56, 0.74, level));
	c = mix(tint.rgb, c, strata);
	// A thin dark line where one bed sits on the next
	float seam = 1.0 - smoothstep(0.0, 0.10 + fwidth(lie) * 1.5, abs(fract(lie * 1.7) - 0.5));
	c *= 1.0 - seam * 0.30 * strata * (1.0 - big * 0.6);
	c *= mix(1.0, shade * 2.0, 0.62);
	// Rain has run down the steep faces
	float along = dot(v_at.xz, normalize(vec2(-up.z, up.x) + 1e-4));
	float run = flat_noise(vec2(along * 0.9, v_at.y * 0.05)) * flat_noise(vec2(along * 0.27 + 57.0, v_at.y * 0.02 + 31.0));
	c *= 1.0 - streaks * smoothstep(0.30, 0.62, run) * (1.0 - abs(up.y)) * 0.62;
	// Broad patches of warmer and cooler rock
	c *= mix(vec3(0.86, 0.90, 0.98), vec3(1.12, 1.05, 0.96), wander);

	float ao = clamp(COLOR.r, 0.0, 1.0);
	float edge = smoothstep(0.45, 0.8, COLOR.g + (shade - 0.5) * 0.8);
	c = mix(c, pale.rgb * mix(0.8, 1.15, shade), edge * 0.45);
	c = mix(c * c * 0.6 + c * 0.22, c, mix(1.0, ao, 0.9));

	// Relief from both scales; the soft beds are cut back under the hard ones
	vec3 vn = normalize(NORMAL);
	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 r1 = cross(sy, vn);
	vec3 r2 = cross(vn, sx);
	float det = dot(sx, r1);
	vec3 g = a.xyz * (1.0 - big) + b.xyz * 1.1;
	vec3 slope = (sign(det) / max(abs(det), 1e-9)) * (dot(g, dx) * r1 + dot(g, dy) * r2);
	slope *= min(1.0, 1.4 / max(length(slope), 1e-4));
	NORMAL = normalize(vn + slope * bump * (1.0 - smoothstep(120.0, 260.0, away)));

	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float top = smoothstep(0.42, 0.78, wn.y + (shade - 0.5) * 0.6) * biome_top.a * dressing;
	float drift = (1.0 - smoothstep(0.4, 2.0 + wander * 1.8, v_foot + (shade - 0.5) * 1.6)) * smoothstep(-1.6, -0.3, v_foot) * 0.3 * dressing;
	c = mix(c, biome_top.rgb * mix(0.85, 1.15, shade), max(top, drift));
	float wet = biome_wet * 0.8;
	c *= 1.0 - 0.3 * wet;
	ALBEDO = c * under_clouds(v_at);
	ROUGHNESS = mix(mix(0.94, 0.42, gloss * (1.0 - top)), 0.3, wet * 0.6);
	SPECULAR = 0.4;
	AO = mix(1.0, ao, 0.8);
	AO_LIGHT_AFFECT = 0.35;
	RIM = 0.12;
	RIM_TINT = 0.5;
}
