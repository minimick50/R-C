shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Everything soft in a space fight, all in one draw. INSTANCE_CUSTOM: x = how much of its life has gone, y = a number of its own,
// z = what it is (0 a glow, 1 fire that turns to smoke, 2 a shock wave lying the way the instance lies), w = how far it is turned.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

varying vec4 v_is;

void vertex() {
	v_is = INSTANCE_CUSTOM;
	if (INSTANCE_CUSTOM.z < 1.5) {
		float c = cos(INSTANCE_CUSTOM.w);
		float s = sin(INSTANCE_CUSTOM.w);
		float big = length(MODEL_MATRIX[0].xyz);
		vec2 q = vec2(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c) * big;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		VERTEX = vec3(q, 0.0);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float age = v_is.x;
	if (r > 1.0) {
		discard;
	}
	if (v_is.z < 0.5) {
		float k = 1.0 - r;
		k = k * k * (0.55 + 0.45 * k) + 0.6 * pow(k, 6.0);
		ALBEDO = COLOR.rgb * COLOR.a * k * 1.8 * (1.0 - age) * (1.0 - age * 0.3);
		ALPHA = 0.0;
	} else if (v_is.z < 1.5) {
		float n = texture(noise, UV * 0.42 + v_is.y * vec2(7.3, 3.1) + vec2(0.0, age * 0.08)).r * 0.6
			+ texture(noise, UV * 1.15 - v_is.y * vec2(2.7, 5.9) - vec2(age * 0.1, 0.0)).r * 0.4;
		float body = smoothstep(0.02, 0.42, (1.0 - r) * 0.95 + (n - 0.5) * 1.5 - age * 0.62);
		float heat = clamp(1.0 - age * 2.3 + (n - 0.5) * 2.2 - r * 0.6, 0.0, 1.0);
		vec3 fire = mix(COLOR.rgb * vec3(0.9, 0.7, 0.7), COLOR.rgb * 1.7 + vec3(0.35, 0.2, 0.05), smoothstep(0.2, 0.75, heat));
		fire = mix(fire, vec3(2.6, 2.1, 1.4), heat * heat * heat * heat);
		vec3 smoke = COLOR.rgb * 0.07 + vec3(0.035, 0.032, 0.04) + COLOR.rgb * 0.16 * n;
		float a = body * COLOR.a * (1.0 - smoothstep(0.6, 1.0, age));
		// Whatever is right in front of the lens thins out, so that nobody has to fly blind
		a *= smoothstep(10.0, 48.0, -VERTEX.z);
		ALBEDO = mix(smoke, fire, smoothstep(0.05, 0.5, heat)) * a;
		ALPHA = a * mix(0.85, 0.75, heat);
	} else {
		float band = smoothstep(0.78, 0.96, r) * smoothstep(1.0, 0.97, r);
		ALBEDO = COLOR.rgb * COLOR.a * (band * 1.1 + 0.03 * r) * (1.0 - age) * (1.0 - age);
		ALPHA = 0.0;
	}
}
