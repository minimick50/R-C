shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform, cull_disabled;
// Wisps of the nebula near enough to fly through. They fill a repeating box round the camera, thin out before they reach the lens,
// and melt into whatever solid thing they touch.

uniform vec3 centre;
uniform float reach = 640.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint_a : source_color = vec4(0.2, 0.35, 0.6, 1.0);
uniform vec4 tint_b : source_color = vec4(0.6, 0.3, 0.5, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float thick = 0.2;

varying float v_k;
varying float v_odd;
varying float v_sun;

void vertex() {
	float odd = fract(float(INSTANCE_ID) * 0.61803);
	vec3 r = mod(MODEL_MATRIX[3].xyz - centre + reach, 2.0 * reach) - reach;
	float d = length(r);
	float big = length(MODEL_MATRIX[0].xyz);
	float a = odd * 40.0;
	vec2 q = vec2(VERTEX.x * cos(a) - VERTEX.y * sin(a), VERTEX.x * sin(a) + VERTEX.y * cos(a)) * big;
	VERTEX = (VIEW_MATRIX * vec4(centre + r, 1.0)).xyz + vec3(q, 0.0);
	v_k = (1.0 - smoothstep(0.62, 0.95, d / reach)) * smoothstep(30.0, 170.0, d);
	v_odd = odd;
	v_sun = pow(max(dot(normalize(r), sun_dir), 0.0), 5.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = texture(noise, UV * 0.33 + v_odd * vec2(5.1, 2.3) + TIME * 0.0016).r * 0.65 + texture(noise, UV * 0.9 - v_odd * 3.7).r * 0.35;
	float a = smoothstep(0.0, 0.75, (1.0 - r) * 1.1 + (n - 0.55) * 1.3) * smoothstep(1.0, 0.75, r);
	float z = texture(depth, SCREEN_UV).r;
	vec4 at = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	a *= clamp((-at.z / at.w + VERTEX.z) / 45.0, 0.0, 1.0);
	vec3 c = mix(tint_a.rgb, tint_b.rgb, smoothstep(0.3, 0.7, v_odd + (n - 0.5))) * (0.55 + 0.8 * n);
	// Lit from behind it glows in its own colour. White light alone over the dark of space is a dirty grey.
	ALBEDO = c * (1.0 + v_sun * 2.6) + sun_color.rgb * v_sun * 0.16;
	ALPHA = a * v_k * thick;
}
