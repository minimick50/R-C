shader_type spatial;
render_mode unshaded, cull_back;
// Lamps, screens, eyes and energy parts: a hot centre that deepens to the full colour at the rim, so that round
// lights read as round instead of as flat discs.

uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 2.5;
uniform float hot : hint_range(0.0, 1.0) = 0.45;
uniform float flicker = 0.0;

instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 fx_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void vertex() {
	if (fx_tint.a < 0.8) {
		VERTEX = vec3(0.0);        // whoever wears it is thinning out: see thin.gdshaderinc
	}
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec3 c = tint.rgb;
	// Only curved lamps get a hot centre; flat screens and strips keep their full colour
	float curve = length(fwidth(NORMAL)) / max(length(fwidth(VERTEX)), 1e-6);
	float core = pow(facing, 3.0) * hot * smoothstep(0.6, 3.0, energy) * smoothstep(0.3, 2.5, curve);
	vec3 col = mix(c, vec3(1.0), core * 0.55);
	float pulse = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 23.0) * sin(TIME * 17.0));
	// Unshaded surfaces show only their albedo, so the brightness goes there; above 1 it blooms
	ALBEDO = col * (0.85 + energy * 0.2) * mix(0.72, 1.0, facing) * pulse + fx_tint.rgb * fx.x * 2.0;
}
