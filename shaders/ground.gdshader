shader_type spatial;
render_mode cull_back, diffuse_burley;
// The land in every world. The painted vertex colours stay in charge of colour; packed surface textures (see tools/textures:
// RG = relief, B = brightness, A = height) add grass, soil, rock, sand or snow. Three layers: flat ground, a second flat
// surface for paths and patches (picked out of the vertex colour), and cliffs on steep slopes.

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D flat_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D path_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D steep_tex : filter_linear_mipmap, repeat_enable;
uniform float flat_tile = 0.35;
uniform float path_tile = 0.35;
uniform float steep_tile = 0.12;
uniform float flat_bump = 1.0;
uniform float path_bump = 1.0;
uniform float steep_bump = 1.4;
uniform float vary = 0.7;
// The path layer shows where dot(vertex colour, path_pick.rgb) + path_pick.a rises above zero
uniform vec4 path_pick = vec4(0.0, 0.0, 0.0, -1.0);
uniform float path_soft = 0.06;
uniform vec4 steep_tint : source_color = vec4(1.0);
uniform float steep_mix : hint_range(0.0, 1.0) = 0.35;   // how far cliffs lean towards steep_tint
uniform float steep_from = 0.80;                          // world normal y where cliffs begin
uniform float steep_to = 0.62;
uniform float rough_flat = 0.95;
uniform float rough_steep = 0.9;
uniform float saturation = 1.0;
uniform float brightness = 1.0;
uniform float glint = 0.0;                                // snow and sand sparkle
uniform vec4 crack_glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float crack_energy = 0.0;
uniform float snowy = 0.0;                               // clean white, blue in the hollows, carved by the wind

// The rock of this world's cliffs, for whatever is nearly upright
uniform float rocky = 0.0;
uniform vec4 rock_tint : source_color = vec4(0.6, 0.5, 0.4, 1.0);
uniform vec4 rock_pale : source_color = vec4(0.8, 0.7, 0.6, 1.0);
uniform vec4 rock_deep : source_color = vec4(0.4, 0.3, 0.25, 1.0);
uniform float rock_strata = 0.8;
uniform float rock_bed = 0.2;
uniform float rock_streaks = 0.4;

global uniform float biome_wet;

#include "res://shaders/weather.gdshaderinc"
#include "res://shaders/rock.gdshaderinc"

varying vec3 world_pos;
varying vec3 world_nrm;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Close up one copy of the pattern is enough; further off a second, larger copy hides the repeats.
vec4 two_scale(sampler2D t, vec2 uv, vec2 dx, vec2 dy, float far) {
	vec4 m = vec4(0.0);
	if (far < 0.97) {
		m = textureGrad(t, uv, dx, dy);
	}
	if (far > 0.03) {
		vec4 b = textureGrad(t, uv.yx * vec2(-0.23, 0.23) + 0.37, dx.yx * vec2(-0.23, 0.23), dy.yx * vec2(-0.23, 0.23));
		m = mix(m, b, far);
	}
	return m;
}

void fragment() {
	vec3 n = normalize(world_nrm);
	float dist = length(VERTEX);
	float far = smoothstep(9.0, 45.0, dist);
	vec2 qx = dFdx(world_pos.xz);
	vec2 qy = dFdy(world_pos.xz);
	vec3 wx3 = dFdx(world_pos);
	vec3 wy3 = dFdy(world_pos);
	vec2 q = world_pos.xz;
	float macro = texture(detail_noise, q * 0.011).r;
	float mid = texture(detail_noise, q * 0.053 + 0.31).r;
	vec3 base = COLOR.rgb;

	vec4 fl = two_scale(flat_tex, q * flat_tile, qx * flat_tile, qy * flat_tile, far);
	float pick = dot(base, path_pick.rgb) + path_pick.a;
	float path = smoothstep(-path_soft, path_soft, pick + (fl.a - 0.5) * path_soft * 1.6 + (mid - 0.5) * path_soft);
	vec4 top = fl;
	float bump_top = flat_bump;
	if (path > 0.004) {
		vec4 pa = two_scale(path_tex, q * path_tile, qx * path_tile, qy * path_tile, far);
		float k = clamp((path - 0.5) * 2.2 + 0.5 + (pa.a - fl.a) * 0.6, 0.0, 1.0);
		top = mix(fl, pa, k);
		bump_top = mix(flat_bump, path_bump, k);
	}
	float steep = 1.0 - smoothstep(steep_to, steep_from, n.y + (fl.a - 0.5) * 0.14 + (macro - 0.5) * 0.08);

	vec2 slope_top = (top.rg * 2.0 - 1.0) * bump_top;
	vec3 grad = vec3(slope_top.x, 0.0, -slope_top.y);
	float shade = top.b;
	float height = top.a;
	float rough = rough_flat;
	float cliff = 0.0;
	if (steep > 0.004) {
		vec3 w = abs(n);
		w.y = 0.0;
		w = w * w * w * w;
		w /= max(w.x + w.z, 1e-4);
		w.x = smoothstep(0.12, 0.88, w.x);
		w.z = 1.0 - w.x;
		vec4 sx = vec4(0.5);
		vec4 sz = vec4(0.5);
		if (w.x > 0.004) {
			sx = two_scale(steep_tex, vec2(world_pos.z, -world_pos.y) * steep_tile, vec2(wx3.z, -wx3.y) * steep_tile, vec2(wy3.z, -wy3.y) * steep_tile, far);
		}
		if (w.z > 0.004) {
			sz = two_scale(steep_tex, vec2(world_pos.x, -world_pos.y) * steep_tile, vec2(wx3.x, -wx3.y) * steep_tile, vec2(wy3.x, -wy3.y) * steep_tile, far);
		}
		vec4 st = sx * w.x + sz * w.z;
		vec2 tx = sx.rg * 2.0 - 1.0;
		vec2 tz = sz.rg * 2.0 - 1.0;
		vec3 gs = (vec3(0.0, tx.y, tx.x) * w.x + vec3(tz.x, tz.y, 0.0) * w.z) * steep_bump;
		float k = clamp((steep - 0.5) * 1.8 + 0.5 + (st.a - height) * 0.5, 0.0, 1.0);
		cliff = k;
		// Beds of rock: each layer a little lighter or darker, jutting or set back
		float bed = texture(detail_noise, vec2(world_pos.y * 0.045 + (macro - 0.5) * 0.12, 0.37)).r;
		float ledge = texture(detail_noise, vec2(world_pos.y * 0.16 + (mid - 0.5) * 0.10, 0.71)).r;
		gs.y += (ledge - 0.5) * 1.6;
		grad = mix(grad, gs, k);
		shade = mix(shade, st.b, k);
		height = mix(height, st.a, k);
		rough = mix(rough_flat, rough_steep, k);
		base = mix(base, steep_tint.rgb * mix(0.8, 1.2, macro), k * steep_mix);
		base *= mix(1.0, 0.62 + 0.5 * bed + 0.26 * ledge, k);
	}

	vec3 c = base;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grey), c, mix(saturation, min(saturation, 1.25), cliff) * mix(0.9, 1.12, mid)) * mix(brightness, max(brightness, 0.9), cliff * 0.8);
	c *= mix(1.0, shade * 2.0, vary);
	c *= mix(0.86, 1.14, macro) * mix(0.93, 1.07, mid);
	c *= mix(0.78, 1.0, smoothstep(0.0, 0.45, height));     // the low spots sit in shade
	float sheer = rocky * cliff * smoothstep(0.86, 0.64, n.y);
	if (sheer > 0.004) {
		float wander = rock_noise(world_pos * vec3(0.045, 0.02, 0.045));
		c = mix(c, rock_paint(world_pos, n, shade, smoothstep(14.0, 75.0, dist), wander, rock_tint.rgb, rock_pale.rgb, rock_deep.rgb, rock_strata, rock_bed,
			rock_streaks, 1.0), sheer);
	}
	if (snowy > 0.0) {
		float lay = snowy * (1.0 - cliff) * (1.0 - path * 0.6);
		// Ridges the wind has cut, long one way and short the other
		vec2 cut = vec2(dot(q, vec2(0.92, 0.39)) * 0.042, dot(q, vec2(-0.39, 0.92)) * 0.105) + (mid - 0.5) * 0.09;
		float ridge = texture(detail_noise, cut).r;
		float beyond = texture(detail_noise, cut + vec2(0.0, 0.028)).r;
		grad += vec3(-0.39, 0.0, 0.92) * (ridge - beyond) * 1.5 * lay * mix(0.35, 1.0, macro);
		float light = dot(c, vec3(0.299, 0.587, 0.114));
		float hollow = 1.0 - smoothstep(0.26, 0.74, ridge * 0.55 + shade * 0.45);
		c = mix(c, mix(vec3(0.98, 1.0, 1.03), vec3(0.74, 0.86, 1.05), hollow) * light * mix(1.12, 1.0, hollow), lay * 0.85);
	}
	float r = clamp(rough + (0.5 - height) * 0.08, 0.05, 1.0);

	float relief = mix(1.0, 0.35, far);
	vec3 wn = normalize(n + grad * relief);

	float mirror = 0.0;
	// Rain: everything darkens, and level hollows fill with puddles that catch the sky
	if (biome_wet > 0.01) {
		float level = smoothstep(0.90, 0.985, n.y);
		float pool = smoothstep(0.52, 0.66, mid * 0.55 + macro * 0.35 + (0.5 - height) * 0.35 + 0.05) * level * biome_wet;
		c *= mix(1.0, 0.68, biome_wet);
		c = mix(c, vec3(0.62, 0.68, 0.78), pool * 0.8);
		mirror = pool * 0.86;
		r = mix(mix(r, 0.45, biome_wet * 0.8), 0.04, pool);
		vec2 rp = q * 2.4;
		vec2 cell = floor(rp);
		vec2 f = fract(rp) - 0.5;
		float t = fract(TIME * 1.1 + hash(cell));
		float d = length(f - (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.5);
		float ring = sin((d - t * 0.5) * 42.0) * smoothstep(0.07, 0.0, abs(d - t * 0.5)) * (1.0 - t);
		wn = normalize(mix(wn, vec3(ring * 0.25 * f.x / max(d, 0.02), 1.0, ring * 0.25 * f.y / max(d, 0.02)), pool * 0.92));
	}

	vec3 e = vec3(0.0);
	if (crack_energy > 0.0) {
		// Cracks in the crust: black at the lips, red in the depth and nearly white where it is widest
		float thin = smoothstep(0.45, 0.66, mid * 0.5 + macro * 0.5) * (1.0 - cliff);
		if (thin > 0.0) {
			vec2 at = q + vec2(height - 0.5, shade - 0.5) * 0.9 + vec2(mid, macro) * 5.0;
			float seam = min(abs(w_noise(at * 0.34) - 0.5) * 2.0, abs(w_noise(at * 0.71 + 9.0) - 0.5) * 2.6 + 0.05);
			float wide = mix(0.015, 0.10, thin * thin) + dist * 0.0012;
			float heat = smoothstep(wide, wide * 0.1, seam) * thin;
			c *= 1.0 - 0.7 * thin * smoothstep(wide + 0.26, wide, seam);
			e += mix(crack_glow.rgb * 0.7, vec3(1.0, 0.62, 0.2), heat * heat * heat) * heat * crack_energy * (0.8 + 0.2 * sin(TIME * 1.3 + macro * 20.0));
		}
	}
	if (glint > 0.0 && dist < 45.0) {
		vec2 gp = q * 26.0;
		vec2 gc = floor(gp);
		float h1 = hash(gc);
		vec3 facet = normalize(vec3(hash(gc + 1.7) - 0.5, 0.9, hash(gc + 9.2) - 0.5));
		vec3 view_w = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		float s = pow(clamp(dot(facet, normalize(view_w + vec3(0.3, 0.8, 0.2))), 0.0, 1.0), 220.0);
		e += vec3(1.0) * s * step(0.86, h1) * glint * (1.0 - dist / 45.0) * smoothstep(0.35, 0.1, length(fract(gp) - 0.5));
	}

	ALBEDO = c * under_clouds(world_pos);
	EMISSION = e;
	// Upright rock sheds the rain, just as the pieces of cliff do
	ROUGHNESS = mix(r, mix(0.94, 0.68, biome_wet), sheer);
	SPECULAR = mix(mix(0.25, 0.5, biome_wet), 0.3, sheer);
	METALLIC = mirror;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	AO = mix(0.6, 1.0, smoothstep(0.0, 0.5, height));
	AO_LIGHT_AFFECT = 0.25;
}
