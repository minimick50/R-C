shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Skin and simple surfaces of the characters sculpted in Blender (tools/blender/jax_head.py, pip.py).
// Vertex colour: R = baked shade, G = pale underside, B = speckles.  UV.x over 0.5 = inside of the mouth.  UV.y = along a fin.
// UV2 = where the fine skin texture lies.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 belly_color : source_color = vec4(1.0);
uniform vec4 spot_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 fin_color : source_color = vec4(0.05, 0.07, 0.3, 1.0);
uniform vec4 mouth_color : source_color = vec4(0.36, 0.05, 0.08, 1.0);
uniform float skin_mode = 0.0;
uniform float roughness_v : hint_range(0.0, 1.0) = 0.6;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.5;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.75;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.3;
uniform sampler2D pores : filter_linear_mipmap, repeat_enable;

instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 fx_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

#include "res://shaders/thin.gdshaderinc"

void fragment() {
	if (thinned(FRAGCOORD.xy, fx_tint.a)) {
		discard;
	}
	vec3 c = albedo.rgb;
	float ao = clamp(COLOR.r, 0.0, 1.0);
	float r = roughness_v;
	float wet = 0.0;
	if (skin_mode > 0.5) {
		vec2 q = UV2 * 3.4;
		vec4 p = texture(pores, q);
		float fin = clamp(1.0 - UV.y, 0.0, 1.0);      // glTF turns V upside down
		float pale = clamp(COLOR.g, 0.0, 1.0);
		c = mix(c, belly_color.rgb, pale);
		c = mix(c, spot_color.rgb, smoothstep(0.25, 0.75, COLOR.b + (p.b - 0.5) * 0.5) * 0.75);
		c = mix(c, fin_color.rgb, fin * 0.92);
		c = mix(c, vec3(0.42, 0.16, 0.6), smoothstep(0.25, 0.0, abs(fin - 0.45)) * 0.28);
		c *= mix(0.86, 1.14, p.b);
		r = clamp(r + (p.b - 0.5) * 0.35, 0.2, 1.0);
		wet = smoothstep(0.42, 0.58, UV.x);
		// The shade was baked with the mouth shut, so an open mouth has to be lit back up
		ao = mix(ao, 0.75, wet);
		c = mix(c, mouth_color.rgb, wet);
		r = mix(r, 0.25, wet);
		vec2 tn = (p.rg * 2.0 - 1.0) * (1.0 - wet) * clamp(1.0 - length(VERTEX) / 14.0, 0.0, 1.0);
		vec3 sx = dFdx(VERTEX);
		vec3 sy = dFdy(VERTEX);
		vec3 r1 = cross(sy, NORMAL);
		vec3 r2 = cross(NORMAL, sx);
		float det = dot(sx, r1);
		vec3 slope = (sign(det) / max(abs(det), 1e-9)) * (dot(tn, dFdx(UV2)) * r1 + dot(tn, dFdy(UV2)) * r2);
		NORMAL = normalize(NORMAL + slope * min(1.0, 1.2 / max(length(slope), 1e-4)) * 0.45);
		BACKLIGHT = c * 0.22 * (0.4 + fin);
	}
	// Creases go richer rather than grey
	c = mix(c * c * 0.5 + c * 0.2, c, mix(1.0, ao, ao_strength));
	c = mix(c, fx_tint.rgb, fx.x * 0.8);
	ALBEDO = c;
	AO = mix(1.0, ao, ao_strength * 0.7);
	ROUGHNESS = r;
	METALLIC = metallic_v;
	SPECULAR = specular_v;
	RIM = rim_amount;
	RIM_TINT = 0.5;
	EMISSION = emission_color.rgb * emission_energy + fx_tint.rgb * fx.x * 0.6;
}
