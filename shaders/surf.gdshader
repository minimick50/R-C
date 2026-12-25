shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The material on nearly every solid thing in the game: buildings, props, ships, characters and machines.
// Colour comes from the tint; one packed texture per surface kind adds grain, joints and relief (see tools/textures).
// It is mapped by position, so nothing needs hand-made UVs:
//   mode 0  shapes made in code (Build): object-space metres. UV and UV2 hold the distance to each face's border.
//   mode 1  Blender models: the rest position is stored in UV and UV2, so the pattern stays put on moving skin. Where it is
//           not (UV2.y = 0, see tools/dev/slim.py) the model is rigid and the point itself will do.
//   mode 2  many of the first kind welded into one (scripts/world/weld.gd): where each corner was on its own piece is in CUSTOM0,
//           and which way it faced in CUSTOM1.
//           Vertex colour: R = baked ambient occlusion, G = convex edges (wear), B = second-colour mask, A = 1 less the blush.

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 tint2 : source_color = vec4(1.0);
uniform vec4 blush : source_color = vec4(1.0, 0.4, 0.35, 0.0);        // lips, cheeks and ears
uniform vec4 spots : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float rough : hint_range(0.0, 1.0) = 0.7;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float spec : hint_range(0.0, 1.0) = 0.5;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int mode = 0;
uniform float tile = 0.5;
uniform float bump = 1.0;
uniform float vary = 0.6;
uniform float grit = 0.5;
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float wear_width = 0.03;
uniform vec4 wear_tint : source_color = vec4(0.62, 0.64, 0.67, 1.0);
uniform float wear_metal : hint_range(0.0, 1.0) = 0.8;
uniform float wear_rough : hint_range(0.0, 1.0) = 0.35;
uniform float ao_power : hint_range(0.0, 1.0) = 0.8;
uniform float rim : hint_range(0.0, 1.0) = 0.15;
uniform float sheen : hint_range(0.0, 1.0) = 0.0;
uniform float dressing : hint_range(0.0, 1.0) = 0.0;
uniform float soak : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float glow_energy = 0.0;

// What the current world settles on upward faces: snow, sand, moss, ash (alpha = how much), and how rain-soaked it is
global uniform vec4 biome_top;
global uniform float biome_wet;

#include "res://shaders/weather.gdshaderinc"
#include "res://shaders/thin.gdshaderinc"

// Per-object effects set from code (see Surf.fx): x = hit flash, y = frost, z = dissolve, w = highlight
instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 fx_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 v_pos;
varying vec4 v_face;
varying vec3 v_onrm;

void vertex() {
	if (mode == 0) {
		vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		v_pos = VERTEX * s;
		v_face = vec4(UV, UV2);
	} else if (mode == 2) {
		v_pos = CUSTOM0.xyz;
		v_face = vec4(UV, UV2);
	} else {
		v_pos = UV2.y > 0.5 ? vec3(UV.x, 1.0 - UV.y, UV2.x) : VERTEX;
		v_face = vec4(0.0);
	}
	v_onrm = mode == 2 ? CUSTOM1.xyz : NORMAL;
}

void fragment() {
	if (thinned(FRAGCOORD.xy, fx_tint.a)) {
		discard;
	}
	vec3 dpx = dFdx(v_pos);
	vec3 dpy = dFdy(v_pos);
	vec3 n = v_onrm;
	if (mode == 1) {
		n = cross(dpx, dpy);
	}
	vec3 w = abs(normalize(n + vec3(1e-5)));
	w = w * w * w * w;
	w /= (w.x + w.y + w.z);
	vec3 p = v_pos * tile;
	vec3 tx = dpx * tile;
	vec3 ty = dpy * tile;
	vec4 s = vec4(0.0);
	vec3 g = vec3(0.0);
	if (w.x > 0.03) {
		vec4 t = textureGrad(surface, vec2(p.z, -p.y), vec2(tx.z, -tx.y), vec2(ty.z, -ty.y));
		s += t * w.x;
		vec2 tn = t.xy * 2.0 - 1.0;
		g += vec3(0.0, tn.y, tn.x) * w.x;
	}
	if (w.y > 0.03) {
		vec4 t = textureGrad(surface, vec2(p.x, p.z), vec2(tx.x, tx.z), vec2(ty.x, ty.z));
		s += t * w.y;
		vec2 tn = t.xy * 2.0 - 1.0;
		g += vec3(tn.x, 0.0, -tn.y) * w.y;
	}
	if (w.z > 0.03) {
		vec4 t = textureGrad(surface, vec2(p.x, -p.y), vec2(tx.x, -tx.y), vec2(ty.x, -ty.y));
		s += t * w.z;
		vec2 tn = t.xy * 2.0 - 1.0;
		g += vec3(tn.x, tn.y, 0.0) * w.z;
	}
	float shade = s.b;
	float aux = s.a;

	// Relief without tangents: turn the slope of the pattern into a slope of the surface on screen
	vec3 vn = normalize(NORMAL);
	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 r1 = cross(sy, vn);
	vec3 r2 = cross(vn, sx);
	float det = dot(sx, r1);
	vec3 slope = (sign(det) / max(abs(det), 1e-9)) * (dot(g, dpx) * r1 + dot(g, dpy) * r2);
	float far = clamp(1.0 - length(VERTEX) / 70.0, 0.0, 1.0);
	float sl = length(slope);
	slope *= min(1.0, 1.5 / max(sl, 1e-4));
	NORMAL = normalize(vn + slope * bump * far);

	float ao = 1.0;
	float edge = 0.0;
	vec3 c = tint.rgb;
	if (mode == 1) {
		ao = clamp(COLOR.r, 0.0, 1.0);
		c = mix(c, tint2.rgb, clamp(COLOR.b, 0.0, 1.0) * tint2.a);
		c = mix(c, blush.rgb, (1.0 - clamp(COLOR.a, 0.0, 1.0)) * blush.a);
		edge = smoothstep(0.42, 0.75, COLOR.g + (shade - 0.5) * 0.9);
	} else if (v_face.z > 0.0) {
		float d = min(v_face.z - abs(v_face.x), v_face.w - abs(v_face.y));
		edge = 1.0 - smoothstep(0.0, wear_width, d + (shade - 0.42) * wear_width * 3.0);
	} else if (v_face.z < 0.0) {
		edge = smoothstep(0.30, 0.48, shade);
	}
	if (spots.a > 0.0) {
		c = mix(c, spots.rgb, spots.a * smoothstep(0.62, 0.74, texture(surface, v_pos.xy * 0.9 + v_pos.zz * 0.7).b));
	}
	float r = rough;
	float m = metal;
	c *= mix(1.0, shade * 2.0, vary);
	r = clamp(r + (aux - 0.5) * grit * 1.4, 0.04, 1.0);
	float ew = edge * wear;
	c = mix(c, wear_tint.rgb * mix(1.0, shade * 2.0, 0.5), ew);
	m = mix(m, wear_metal, ew);
	r = mix(r, wear_rough, ew);

	// Creases go darker and richer rather than grey
	vec3 crease = mix(c * c * 0.55 + c * 0.2, c, ao);
	c = mix(c, crease, ao_power);

	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float top = 0.0;
	if (biome_top.a * dressing > 0.01 && wn.y > 0.2) {
		// It lies thick on roofs and in patches where people walk
		float lie = w_noise(at.xz * 0.6) * 0.42 + w_noise(at.xz * 1.9 + 9.0) * 0.34 + w_noise(at.xz * 6.0 + 3.0) * 0.24;
		float much = biome_top.a * dressing;
		top = smoothstep(0.32, 0.66, wn.y + (shade - 0.5) * 0.5) * smoothstep(1.0 - much - 0.16, 1.0 - much + 0.16, lie * 0.8 + shade * 0.2);
	}
	c = mix(c, biome_top.rgb * mix(0.85, 1.15, shade), top);
	r = mix(r, 0.92, top);
	m *= 1.0 - top;
	float wet = biome_wet * soak;
	c *= 1.0 - 0.3 * wet * (1.0 - m);
	r = mix(r, 0.16 + 0.2 * aux, wet * 0.75 * smoothstep(-0.6, 0.6, wn.y));

	vec3 e = glow_tint.rgb * glow_energy;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);

	// Frost creeps over from the upward faces and grain first
	if (fx.y > 0.001) {
		float f = smoothstep(1.02 - fx.y * 1.3, 1.25 - fx.y * 1.3, shade * 0.7 + wn.y * 0.25 + 0.25);
		c = mix(c, vec3(0.5, 0.76, 0.96) * (0.7 + shade * 0.6), f * 0.9);
		r = mix(r, 0.12, f);
		m = mix(m, 0.0, f);
		e += vec3(0.25, 0.6, 0.95) * f * pow(1.0 - facing, 2.0) * 0.9;
	}
	if (fx.z > 0.001) {
		float k = shade * 0.75 + aux * 0.25;
		float cut = fx.z * 1.1 - 0.05;
		if (k < cut) {
			discard;
		}
		e += fx_tint.rgb * smoothstep(cut + 0.05, cut, k) * 5.0;
	}
	e += fx_tint.rgb * fx.x * (0.9 + 1.6 * pow(1.0 - facing, 1.5));
	e += fx_tint.rgb * fx.w * pow(1.0 - facing, 2.5) * 2.0;

	ALBEDO = c * (1.0 - fx.x * 0.6) * under_clouds(at);
	EMISSION = e;
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = spec;
	AO = mix(1.0, ao, ao_power);
	AO_LIGHT_AFFECT = 0.35;
	RIM = rim;
	RIM_TINT = 0.45;
	if (sheen > 0.0) {
		EMISSION += c * pow(1.0 - facing, 3.0) * sheen * 0.35;
	}
}
