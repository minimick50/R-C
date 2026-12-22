shader_type spatial;
// Material for the Blender-built characters. Vertex colour: R = baked ambient occlusion,
// G = belly/jaw blend and B = speckles (skin only).

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 belly_color : source_color = vec4(1.0);
uniform vec4 spot_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float skin_mode = 0.0;
uniform float roughness_v : hint_range(0.0, 1.0) = 0.6;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.5;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.75;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.3;
uniform float flash = 0.0;

void fragment() {
	vec3 c = albedo.rgb;
	if (skin_mode > 0.5) {
		c = mix(c, belly_color.rgb, clamp(COLOR.g, 0.0, 1.0));
		c = mix(c, spot_color.rgb, clamp(COLOR.b, 0.0, 1.0) * 0.8);
	}
	float ao = clamp(COLOR.r, 0.0, 1.0);
	ALBEDO = c * mix(1.0, ao, ao_strength * 0.55);
	AO = mix(1.0, ao, ao_strength);
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
	SPECULAR = specular_v;
	RIM = rim_amount;
	RIM_TINT = 0.4;
	EMISSION = emission_color.rgb * emission_energy + vec3(1.0, 0.35, 0.3) * flash;
}
