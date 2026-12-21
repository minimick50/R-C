// Shared painted-toon look for toon.gdshader and toon_double.gdshader.
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_tint : source_color = vec4(0.42, 0.45, 0.68, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float rim_strength = 0.22;
uniform float grain = 0.14;
uniform int surface = 0;
uniform bool can_fade = true;
uniform vec4 emblem_color : source_color = vec4(0.0);
uniform float seam_count = 7.0;
// 0 gull crest, 1 crossed bones on a disc, 2 diamond, 3 disc and ring, 4 ring and cross, -1 none.
uniform int emblem_kind = 0;
uniform vec4 emblem_color2 : source_color = vec4(0.1, 0.09, 0.11, 1.0);
uniform float band_on = 1.0;
// Island banks (surface 6): grass drapes over the edge down to about grass_line.
uniform vec4 albedo2 : source_color = vec4(0.42, 0.58, 0.3, 1.0);
uniform float grass_line = 1.45;
uniform vec2 emblem_at = vec2(0.5, 0.4);
// Sculpted models keep a palette slot in COLOR.r, baked soft shadow in COLOR.g
// and brightness in COLOR.b (0.5 is as painted). Plain meshes read as white.
uniform bool use_pal = false;
uniform vec4 pal[16] : source_color;
uniform float bake_depth = 1.0;
// One palette slot can shine: slot number, strength.
uniform vec2 pal_glow = vec2(-1.0, 0.0);

#include "res://shaders/occlude.gdshaderinc"
#include "res://shaders/face.gdshaderinc"

varying vec3 world_pos;
varying vec3 world_nrm;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

uniform float sway = 0.0;
uniform float sway_floor = 0.0;
// Flags ripple away from the pole edge (UV.x = 0).
uniform float flutter = 0.0;

void vertex() {
	if (sway > 0.0) {
		vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float h = max(VERTEX.y - sway_floor, 0.0);
		float gust = sin(TIME * 1.7 + base.x * 0.35 + base.z * 0.21) * 0.6 + sin(TIME * 3.1 + base.z * 0.5) * 0.4;
		VERTEX.x += gust * sway * h;
		VERTEX.z += gust * sway * h * 0.5;
	}
	if (flutter > 0.0) {
		vec3 fb = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float ph = TIME * 6.5 - UV.x * 5.5 + UV.y * 0.8 + fb.x * 0.7 + fb.z * 0.4;
		VERTEX.z += (sin(ph) + 0.35 * sin(ph * 1.7 + 1.0)) * flutter * UV.x;
		VERTEX.y -= UV.x * UV.x * flutter * (0.6 + 0.3 * sin(TIME * 1.3 + fb.x));
		NORMAL = normalize(NORMAL + vec3(cos(ph) * 0.75 * UV.x, 0.0, 0.0));
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float gull_crest(vec2 uv) {
	// A ring with a seabird in it, centred on the cloth. 1 inside the paint.
	vec2 p = (uv - emblem_at) / 0.2;
	p.y = -p.y;
	float ring = abs(length(p) - 1.0) - 0.055;
	vec2 w = vec2(-abs(p.x), p.y + 0.12);
	vec2 c = vec2(-0.4, -0.18);
	float d;
	if (w.y > c.y && w.x > -0.82) {
		d = abs(length(w - c) - 0.4);
	} else {
		d = min(length(w - vec2(-0.8, c.y)), length(w - vec2(0.0, c.y)));
	}
	float thick = mix(0.09, 0.03, clamp(-w.x / 0.8, 0.0, 1.0));
	float bird = d - thick;
	return 1.0 - smoothstep(-0.015, 0.015, min(ring, bird));
}

vec3 cloth(vec3 col, vec2 uv) {
	// Sailcloth: stitched panels, a darker hem, a row of reef points, the crest.
	float su = fract(uv.x * seam_count);
	float seam = 1.0 - smoothstep(0.0, 0.025, min(su, 1.0 - su));
	col *= 1.0 - seam * 0.12;
	float stitch = step(0.5, fract(uv.y * 60.0)) * (1.0 - smoothstep(0.0, 0.01, abs(su - 0.05)));
	col *= 1.0 - stitch * 0.08;
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	col *= 1.0 - (1.0 - smoothstep(0.018, 0.026, edge)) * 0.22;
	if (flutter <= 0.0) {
		vec2 rp = vec2(fract(uv.x * 14.0) - 0.5, (uv.y - 0.2) * 14.0);
		col *= 1.0 - (1.0 - smoothstep(0.12, 0.18, length(rp))) * 0.35;
		col *= 1.0 - (1.0 - smoothstep(0.0, 0.006, abs(uv.y - 0.2))) * 0.08;
	}
	if (emblem_color.a > 0.0) {
		float aa = fwidth(uv.y) * 1.5;
		float band = band_on * smoothstep(0.72 - aa, 0.72 + aa, uv.y) * (1.0 - smoothstep(0.85 - aa, 0.85 + aa, uv.y));
		vec2 ep = (uv - emblem_at) / 0.2;
		ep.y = -ep.y;
		float ea = fwidth(ep.x) * 1.2;
		float shape = 0.0;
		float inner = 0.0;
		if (emblem_kind == 0) {
			shape = gull_crest(uv);
		} else if (emblem_kind == 1) {
			shape = 1.0 - smoothstep(1.0 - ea, 1.0 + ea, length(ep));
			float bones = min(abs(ep.x - ep.y), abs(ep.x + ep.y)) * 0.7071;
			float ends = length(abs(ep) - vec2(0.52)) - 0.13;
			inner = (1.0 - smoothstep(0.1 - ea, 0.1 + ea, min(bones, ends))) * step(length(ep), 0.78);
		} else if (emblem_kind == 2) {
			shape = 1.0 - smoothstep(1.0 - ea, 1.0 + ea, abs(ep.x) * 1.15 + abs(ep.y));
			inner = 1.0 - smoothstep(0.32 - ea, 0.32 + ea, abs(ep.x) * 1.15 + abs(ep.y));
		} else if (emblem_kind == 3) {
			shape = 1.0 - smoothstep(1.0 - ea, 1.0 + ea, length(ep));
			inner = 1.0 - smoothstep(0.06 - ea, 0.06 + ea, abs(length(ep) - 0.62));
		} else if (emblem_kind == 4) {
			float ring = abs(length(ep) - 1.0) - 0.08;
			float cross_ = min(abs(ep.x - ep.y), abs(ep.x + ep.y)) * 0.7071 - 0.09;
			cross_ = max(cross_, length(ep) - 0.92);
			shape = 1.0 - smoothstep(-ea, ea, min(ring, cross_));
		}
		col = mix(col, emblem_color.rgb * (1.0 - seam * 0.12), max(band, shape) * emblem_color.a);
		col = mix(col, emblem_color2.rgb, inner * shape);
		float edge_line = (1.0 - smoothstep(0.0, aa * 1.5, abs(uv.y - 0.735))) + (1.0 - smoothstep(0.0, aa * 1.5, abs(uv.y - 0.835)));
		col = mix(col, col * 1.25 + 0.08, edge_line * 0.5 * emblem_color.a * band_on);
	}
	return col;
}

vec3 grass_paint(vec3 col, vec3 p, float up, float near) {
	// Sunny and shady patches, then little painted blade flecks.
	float patch = vnoise(p * vec3(0.13, 0.0, 0.13) + 3.1);
	col = mix(col * vec3(0.84, 0.9, 0.9), col * vec3(1.08, 1.06, 0.88), smoothstep(0.3, 0.7, patch));
	float fleck = vnoise(p * vec3(6.0, 1.0, 1.6)) * vnoise(p * vec3(1.4, 1.0, 5.0) + 7.0);
	col = mix(col, col * vec3(1.14, 1.13, 0.96), smoothstep(0.42, 0.6, fleck) * up * near * 0.75);
	col = mix(col, col * vec3(0.8, 0.86, 0.9), smoothstep(0.5, 0.75, vnoise(p * 3.3 + 11.0)) * up * near * 0.4);
	return col;
}

vec3 painted(vec3 base, vec3 p, vec3 nrm, float dist) {
	// Fine detail fades out with distance so far isles stay clean, not noisy.
	float near = 1.0 - smoothstep(25.0, 70.0, dist);
	float n = vnoise(p * 0.35) * 0.65 + vnoise(p * vec3(2.2, 0.7, 2.2)) * 0.35;
	float gr = surface == 4 ? grain * 0.5 : grain;
	vec3 col = base * (1.0 - gr * 0.5 + gr * n);
	float up = clamp(nrm.y, 0.0, 1.0);
	if (surface == 1) {
		col = grass_paint(col, p, up, near);
	} else if (surface == 2) {
		// Sand: wind ripples, speckles, and a darker wet band at the waterline.
		float rip = sin(p.x * 2.6 + p.z * 1.1 + vnoise(p * 0.8) * 4.0) * 0.5 + 0.5;
		col *= 1.0 + (rip - 0.5) * 0.07 * up * near;
		vec3 cell = floor(p * 9.0);
		float spk = hash3(cell);
		float dot_ = 1.0 - smoothstep(0.12, 0.2, length(fract(p * 9.0) - 0.5));
		col *= 1.0 - step(0.88, spk) * dot_ * 0.14 * near + step(0.97, spk) * dot_ * 0.14 * near;
		float wet = 1.0 - smoothstep(0.35, 0.95, p.y);
		col = mix(col, col * vec3(0.68, 0.72, 0.78), wet * 0.8);
	} else if (surface == 3) {
		// Stone: soft strata and cracks; tops catch moss-green light.
		float strata = sin(p.y * 3.2 + vnoise(p * 0.6) * 3.0) * 0.5 + 0.5;
		col *= 0.93 + strata * 0.1;
		float crack = smoothstep(0.018, 0.0, abs(vnoise(p * vec3(2.8, 5.5, 2.8)) - 0.5));
		crack *= smoothstep(0.45, 0.7, vnoise(p * 0.7 + 5.0));
		col *= 1.0 - crack * 0.25 * near;
		col = mix(col, col * vec3(0.86, 1.05, 0.8), smoothstep(0.7, 0.95, up) * smoothstep(0.45, 0.7, vnoise(p * 0.9)) * 0.7);
	} else if (surface == 6) {
		// A grassy lip with ragged drips over a bank of layered earth and stone.
		vec3 flat_p = vec3(p.x, 0.0, p.z);
		float line = grass_line + (vnoise(flat_p * 0.8) - 0.5) * 0.45 + (vnoise(flat_p * 3.2 + 4.0) - 0.5) * 0.18;
		line -= smoothstep(0.6, 0.82, vnoise(flat_p * 4.5 + 9.0)) * 0.3;
		if (p.y > line) {
			col = grass_paint(albedo2.rgb * (1.0 - gr * 0.5 + gr * n), p, max(up, 0.5), near);
			col *= 1.0 - (1.0 - smoothstep(0.0, 0.07, p.y - line)) * 0.12;
		} else {
			float strata = sin(p.y * 7.5 + vnoise(p * 0.9) * 2.5) * 0.5 + 0.5;
			col *= 0.9 + strata * 0.14;
			float stone = smoothstep(0.62, 0.7, vnoise(p * vec3(1.6, 2.6, 1.6)));
			col = mix(col, col * vec3(0.95, 0.97, 1.04) * 1.12, stone * 0.6);
			col *= mix(0.62, 1.0, smoothstep(0.0, 0.22, line - p.y));
		}
	} else if (surface == 4) {
		// Wood: long grain streaks.
		vec3 an = abs(nrm);
		vec2 q = an.y > 0.6 ? p.xz : (an.x > an.z ? p.zy : p.xy);
		float g = vnoise(vec3(q.x * 0.8, q.y * 14.0, 0.0)) * 0.6 + vnoise(vec3(q.x * 2.5, q.y * 30.0, 3.0)) * 0.4;
		col *= 0.95 + smoothstep(0.3, 0.8, g) * 0.08 * near;
	}
	// Warm the tops, cool the undersides a touch.
	col *= mix(vec3(0.86, 0.9, 1.02), vec3(1.05, 1.02, 0.95), clamp(nrm.y * 0.5 + 0.5, 0.0, 1.0));
	return col;
}

void fragment() {
	if (can_fade && occluding(world_pos, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy)) {
		discard;
	}
	float dist = length(world_pos - INV_VIEW_MATRIX[3].xyz);
	vec3 base = albedo.rgb;
	if (use_pal) {
		vec4 slot = pal[clamp(int(COLOR.r * 15.9375), 0, 15)];
		if (slot.a < 0.5) {
			discard;
		}
		base = slot.rgb * COLOR.b * 2.0;
	}
	float shine = use_pal && abs(COLOR.r * 15.9375 - pal_glow.x - 0.5) < 0.45 ? pal_glow.y : 0.0;
	vec3 col = painted(base, world_pos, world_nrm, dist);
	if (surface == 5) {
		col = cloth(albedo.rgb, UV);
	}
	float lit_up = 0.0;
	if (has_face && abs(UV.x) < 1.0) {
		col = face_paint(col, UV, TIME, lit_up);
	}
	ALBEDO = col * mix(vec3(1.0), mix(vec3(0.34, 0.31, 0.46), vec3(1.0), COLOR.g), bake_depth);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission_color.rgb * emission_color.a + flash.rgb * flash.a + ALBEDO * (lit_up + shine);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (!LIGHT_IS_DIRECTIONAL) {
		// Lamps and fires: soft falloff, no flat fill across their whole range.
		DIFFUSE_LIGHT += smoothstep(-0.2, 0.4, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	} else {
		// A crisp painted terminator with a soft half-tone band, shadows tinted cool.
		float lit = smoothstep(-0.02, 0.08, ndl) * 0.7 + smoothstep(0.35, 0.55, ndl) * 0.3;
		lit *= mix(0.0, 1.0, smoothstep(0.3, 0.6, ATTENUATION));
		vec3 band = mix(shade_tint.rgb, vec3(1.08, 1.04, 0.98), lit);
		DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
		// Back rim of light on silhouettes so characters pop off the background.
		float rim = smoothstep(0.6, 0.85, 1.0 - dot(NORMAL, VIEW)) * smoothstep(-0.2, 0.3, ndl) * rim_strength;
		DIFFUSE_LIGHT += vec3(rim) * LIGHT_COLOR / PI;
		if (surface == 5) {
			// Sun through the cloth: the shaded side of a sail glows warm.
			DIFFUSE_LIGHT += smoothstep(0.0, -0.5, ndl) * 0.45 * vec3(1.0, 0.95, 0.85) * LIGHT_COLOR / PI;
		}
	}
}
