shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Rock in space, from boulders to mountains. The texture is laid on by true size, coarse and fine together, so that a great rock
// looks great and not just near. Vertex colour, from the sculptor: R = how open to the sky, G = worn edges.

uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.5, 0.45, 0.42, 1.0);
uniform vec4 dust : source_color = vec4(0.66, 0.6, 0.55, 1.0);
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);      // what shows in the cracks: ice light, or fire
uniform float glow_power = 0.0;
uniform vec4 rim : source_color = vec4(0.3, 0.5, 0.8, 1.0);       // the nebula's light round the edges
uniform float rough = 0.95;
uniform float spin = 0.0;                                        // the small ones tumble

varying vec3 v_at;
varying vec3 v_n;
varying float v_size;
varying float v_odd;
varying mat3 v_turn;

void vertex() {
	float odd = fract(float(INSTANCE_ID) * 0.61803 + 0.13);
	v_size = length(MODEL_MATRIX[0].xyz);
	v_at = VERTEX * v_size;
	v_n = NORMAL;
	mat3 tumble = mat3(1.0);
	if (spin > 0.0) {
		vec3 ax = normalize(vec3(odd - 0.5, fract(odd * 7.0) - 0.5, fract(odd * 31.0) - 0.5) + 1e-3);
		float a = TIME * spin * (0.4 + odd);
		float c = cos(a);
		float s = sin(a);
		for (int i = 0; i < 3; i++) {
			tumble[i] = tumble[i] * c + cross(ax, tumble[i]) * s + ax * ax[i] * (1.0 - c);
		}
		VERTEX = tumble * VERTEX;
		NORMAL = tumble * NORMAL;
	}
	v_turn = mat3(MODELVIEW_MATRIX) * tumble;
	v_odd = odd;
}

vec4 lay(vec3 at, vec3 w, vec3 ddx, vec3 ddy, float t, out vec3 g) {
	vec3 p = at * t;
	vec3 dx = ddx * t;
	vec3 dy = ddy * t;
	vec4 a = textureGrad(surface, vec2(p.z, -p.y), vec2(dx.z, -dx.y), vec2(dy.z, -dy.y));
	vec4 b = textureGrad(surface, p.xz, dx.xz, dy.xz);
	vec4 c = textureGrad(surface, vec2(p.x, -p.y), vec2(dx.x, -dx.y), vec2(dy.x, -dy.y));
	vec2 ta = a.xy * 2.0 - 1.0;
	vec2 tb = b.xy * 2.0 - 1.0;
	vec2 tc = c.xy * 2.0 - 1.0;
	g = vec3(0.0, ta.y, ta.x) * w.x + vec3(tb.x, 0.0, -tb.y) * w.y + vec3(tc.x, tc.y, 0.0) * w.z;
	return a * w.x + b * w.y + c * w.z;
}

void fragment() {
	vec3 n = normalize(v_n);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = v_at + v_odd * 90.0;
	vec3 dx = dFdx(v_at);
	vec3 dy = dFdy(v_at);
	vec3 g1;
	vec3 g2;
	float far = clamp(1.0 - length(VERTEX) / 260.0, 0.0, 1.0);
	vec4 big = lay(p, w, dx, dy, 0.028, g1);
	vec4 fine = lay(p, w, dx, dy, 0.16, g2);
	vec3 bent = normalize(n + g1 * 1.15 + g2 * 1.0 * far);
	NORMAL = normalize(v_turn * bent);
	float shade = mix(big.b, big.b * 0.45 + fine.b * 0.55, 0.35 + 0.65 * far);
	float patchy = texture(noise, p.xy * 0.0021 + p.z * 0.0013).r;
	float open = COLOR.r;
	vec3 c = mix(tint.rgb, dust.rgb, clamp(smoothstep(0.42, 0.68, patchy) * 0.75 + COLOR.g * 0.5, 0.0, 1.0));
	c *= mix(0.42, 1.34, shade) * (0.86 + 0.28 * v_odd);
	c *= mix(0.35, 1.0, open);
	ALBEDO = c;
	AO = open;
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	EMISSION = rim.rgb * edge * 0.22 * open;
	if (glow_power > 0.0) {
		float crack = smoothstep(0.42, 0.12, big.b) * smoothstep(0.5, 0.62, texture(noise, p.zy * 0.004 + p.x * 0.003).r);
		EMISSION += glow.rgb * crack * glow_power * (0.8 + 0.2 * sin(TIME * 1.3 + p.x * 0.05));
	}
}
