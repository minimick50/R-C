shader_type spatial;
render_mode cull_disabled;
// Molten rock: plates of dark, wrinkled crust riding a bright flow, with white-hot seams between them. crust = 1 freezes it over.

uniform float crust = 0.0;
uniform vec2 flow = vec2(1.6, 0.0);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float swell(vec2 p, vec2 warp) {
	return texture(noise, p * 0.035 + warp * 0.35).r * 0.6 + texture(noise, p * 0.09 - warp * 0.25 + 0.3).r * 0.3 + texture(noise, p * 0.31 + 0.7).r * 0.1;
}

void fragment() {
	float t = TIME * (1.0 - crust);
	vec2 p = wpos.xz - flow * t * 0.5;
	vec2 warp = vec2(texture(noise, p * 0.021 + t * 0.004).r, texture(noise, p * 0.021 + 0.5 - t * 0.003).r) - 0.5;
	float h = swell(p, warp);
	float fine = texture(noise, p * 0.31 + 0.7).r;
	float grain = texture(noise, p * 0.93 + warp).r;
	// How far on to a plate: 0 in the open flow, 1 well in from its edge
	float plate = max(smoothstep(0.50, 0.60, h), 1.0 - smoothstep(0.30, 0.41, h));
	float seam = 1.0 - smoothstep(0.0, 0.06, abs(h - 0.5));
	// Cracks that wander over the plates, still glowing underneath
	float crack = 1.0 - smoothstep(0.0, 0.045, abs(fine * 0.6 + grain * 0.4 - 0.5));
	float cool = max(plate, crust * (1.0 - seam * 0.5));

	vec3 hot = mix(vec3(0.80, 0.07, 0.005), vec3(1.0, 0.34, 0.03), smoothstep(0.40, 0.5, h));
	hot += vec3(1.0, 0.62, 0.2) * seam * 0.5;
	float beat = 1.25 + 0.2 * sin(TIME * 1.3 + warp.x * 24.0);
	vec3 rock = mix(vec3(0.012, 0.010, 0.012), vec3(0.085, 0.066, 0.068), fine * 0.6 + grain * 0.5);
	rock *= mix(0.55, 1.0, smoothstep(0.35, 0.65, grain));

	// The crust stands proud and is wrinkled like cooling skin; the flow is smooth and wet
	float e = 0.45;
	vec2 slope = vec2(swell(p + vec2(e, 0.0), warp) - h, swell(p + vec2(0.0, e), warp) - h) * 9.0;
	slope += (vec2(texture(noise, (p + vec2(0.16, 0.0)) * 0.93 + warp).r, texture(noise, (p + vec2(0.0, 0.16)) * 0.93 + warp).r) - grain) * 2.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y) * vec3(cool, 1.0, cool)), 0.0)).xyz);

	ALBEDO = rock * cool;
	ROUGHNESS = mix(0.35, 0.78, cool);
	SPECULAR = 0.4;
	float edge = cool * (1.0 - smoothstep(0.55, 1.0, plate)) * (1.0 - crust);
	EMISSION = hot * beat * (1.0 - cool) + vec3(1.0, 0.16, 0.02) * (crack * 0.55 * cool * (1.0 - crust * 0.8) + edge * 0.35);
}
