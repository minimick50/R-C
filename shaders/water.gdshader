shader_type spatial;
render_mode depth_draw_always, specular_schlick_ggx;
// Water: clear at the edge and deep in the middle. The bottom shows through it, bent by the ripples and with the light playing on it, until the
// depth swallows it; foam laps along whatever stands in it. The swell in vertex() is shared with ripple.gdshader.

uniform vec4 shallow : source_color = vec4(0.18, 0.62, 0.62, 0.75);
uniform vec4 deep : source_color = vec4(0.05, 0.25, 0.32, 0.9);
uniform float clear = 1.0;                  // how far one sees into it: 2 is twice as far
uniform sampler2D wave_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D behind : hint_screen_texture, filter_linear, repeat_disable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 0.4 + TIME * 1.2) * 0.05 + cos(wpos.z * 0.3 + TIME) * 0.05;
}

// Height and slope of crossing waves, from swells down to ripples, bent a little by noise so that they never line up. `fine` fades the small ones.
vec3 swell(vec2 p, float fine) {
	vec3 o = vec3(0.0);
	vec2 d = vec2(1.0, 0.0);
	float f = 0.5;
	float a = 1.0;
	for (int i = 0; i < 9; i++) {
		float k = dot(p, d) * f + TIME * (0.7 + f * 0.55);
		float w = i < 5 ? a : a * fine;
		o += w * vec3(sin(k), cos(k) * d.x * f, cos(k) * d.y * f);
		d = mat2(vec2(0.42, 0.907), vec2(-0.907, 0.42)) * d;
		f *= 1.62;
		a *= i < 4 ? 0.6 : 0.52;
	}
	return o;
}

// Where in the world the thing is that shows at this place on the screen
vec3 seen_at(vec2 uv, mat4 inv_proj, mat4 inv_view) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return (inv_view * vec4(v.xyz / v.w, 1.0)).xyz;
}

void fragment() {
	float far = length(VERTEX);
	float near = clamp(1.0 - far / 90.0, 0.0, 1.0);
	float fine = 1.0 - smoothstep(8.0, 40.0, far);
	float drift = texture(wave_noise, wpos.xz * 0.012 + TIME * 0.004).r;
	vec3 sw = swell(wpos.xz + drift * 7.0, fine);
	float n = 0.8 + sw.x * 0.16;
	vec3 wn = normalize(vec3(-sw.y * 0.075 * near, 1.0, -sw.z * 0.075 * near));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	// The bottom, seen askew; not where that would show something standing in front of the water
	vec3 bed = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float under = max(0.0, wpos.y - bed.y);
	vec2 bent = SCREEN_UV + wn.xz * vec2(1.0, -1.0) * 0.55 * clamp(under * 1.5, 0.0, 1.0) / (1.0 + far * 0.18);
	vec3 bed2 = seen_at(bent, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if (bed2.y > wpos.y - 0.02) {
		bent = SCREEN_UV;
		bed2 = bed;
	}
	float down = max(0.0, wpos.y - bed2.y);
	float through = length(bed2 - wpos);
	vec3 floor_ = texture(behind, bent).rgb;

	// Light gathered by the waves into a net on the bottom
	vec2 q = bed2.xz * 0.085;
	float a = texture(wave_noise, q + vec2(TIME * 0.011, TIME * 0.007)).r;
	float b = texture(wave_noise, q.yx * 1.13 + vec2(-TIME * 0.009, TIME * 0.012) + 0.37).r;
	float net = 1.0 - smoothstep(0.0, 0.10, abs(a - b));
	floor_ *= 0.94 + net * net * 0.62 * smoothstep(0.04, 0.4, down) * exp(-down * 0.35) * fine;

	// Red goes first, then the rest
	vec3 left = exp(-(min(through, down * 4.0) * 0.4 + down * 0.6) * vec3(0.90, 0.32, 0.27) / clear);
	float dive = 1.0 - exp(-down * 0.42 / clear);
	vec3 body = mix(shallow.rgb, deep.rgb, clamp(dive + (0.8 - n) * 0.3, 0.0, 1.0));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);

	// Foam that comes and goes along the edge, and a thinner line ahead of it. Only where the ground slopes: not all over a flat shoal, and hardly
	// on what stands upright in the water
	float lie = length(vec2(dFdx(under), dFdy(under))) / max(length(fwidth(wpos.xz)), 0.0001);
	float grain = texture(wave_noise, wpos.xz * 0.16 + vec2(TIME * 0.02, -TIME * 0.014)).r;
	float lap = 0.10 + 0.05 * sin(TIME * 1.1 + drift * 26.0) + (grain - 0.5) * 0.15;
	float foam = smoothstep(lap + 0.03, lap - 0.03, under) * 0.85;
	float ahead = lap + 0.13 + 0.04 * sin(TIME * 0.8 + drift * 19.0);
	foam = max(foam, smoothstep(0.035, 0.0, abs(under - ahead)) * 0.4 * smoothstep(0.45, 0.6, grain));
	foam *= smoothstep(0.05, 0.13, lie) * (1.0 - 0.93 * smoothstep(0.7, 1.4, lie)) * (1.0 - smoothstep(45.0, 90.0, far));

	float glint = smoothstep(1.02, 1.14, n) * near;
	vec3 kept = 1.0 - left;
	ALBEDO = mix(body * mix(kept, vec3(1.0), 0.1), vec3(0.95, 0.99, 1.0), foam);
	EMISSION = floor_ * left * (1.0 - foam) * (1.0 - fres * 0.6) + body * 0.05 + vec3(0.5, 0.6, 0.6) * glint * 0.18;
	// Thin where it runs out, so that there is no hard line
	ALPHA = smoothstep(0.0, 0.07, under);
	ROUGHNESS = mix(0.07, 0.7, foam);
	SPECULAR = mix(0.6, 0.2, foam);
}
