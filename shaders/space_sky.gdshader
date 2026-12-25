shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Deep space on a dome round the camera: two layers of coloured nebula with dark lanes, three sizes of stars, and a sun.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 void_color : source_color = vec4(0.012, 0.016, 0.04, 1.0);
uniform vec4 neb_a : source_color = vec4(0.12, 0.25, 0.6, 1.0);
uniform vec4 neb_b : source_color = vec4(0.75, 0.2, 0.45, 1.0);
uniform float density = 0.6;
uniform vec3 sun_dir = vec3(0.4, 0.3, -0.8);
uniform vec4 sun_color : source_color = vec4(1.0, 0.9, 0.75, 1.0);
uniform vec3 band = vec3(0.2, 1.0, 0.3);

varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

float tri(vec3 p, float s) {
	vec3 w = pow(abs(normalize(p)), vec3(3.0));
	w /= w.x + w.y + w.z;
	return texture(noise, p.yz * s).r * w.x + texture(noise, p.zx * s + 0.37).r * w.y + texture(noise, p.xy * s + 0.71).r * w.z;
}

vec3 star_layer(vec3 d, float n, float cut, float size) {
	vec3 a = abs(d);
	vec2 uv;
	float face;
	if (a.x > a.y && a.x > a.z) { uv = d.yz / a.x; face = d.x > 0.0 ? 1.0 : 2.0; }
	else if (a.y > a.z) { uv = d.xz / a.y; face = d.y > 0.0 ? 3.0 : 4.0; }
	else { uv = d.xy / a.z; face = d.z > 0.0 ? 5.0 : 6.0; }
	uv = uv * n;
	vec2 id = floor(uv);
	vec3 h = fract(sin(vec3(dot(id, vec2(127.1, 311.7)) + face * 17.0, dot(id, vec2(269.5, 183.3)) + face * 31.0, dot(id, vec2(419.2, 371.9)) + face * 7.0)) * 43758.5453);
	if (h.z < cut) { return vec3(0.0); }
	float r = length(fract(uv) - 0.25 - h.xy * 0.5);
	float core = smoothstep(size, 0.0, r);
	float tw = 0.75 + 0.25 * sin(TIME * (0.6 + h.x * 2.0) + h.y * 40.0);
	return mix(vec3(0.65, 0.78, 1.0), vec3(1.0, 0.82, 0.62), h.x) * core * core * tw * (0.4 + 1.6 * fract(h.z * 91.0));
}

void fragment() {
	vec3 d = normalize(dir);
	// Each way is bent by a reading of its own: one reading for all three draws the clouds out into smears
	vec3 bend = vec3(tri(d, 0.5), tri(d + 3.1, 0.5), tri(d + 7.7, 0.5)) - 0.5;
	float n1 = tri(d + bend * 0.7, 0.36);
	float n2 = tri(d + bend * 0.45 + 0.2, 0.9);
	float n3 = tri(d + bend * 0.25 + 0.4, 2.3);
	float n4 = tri(d + 0.6, 5.4);
	float across = dot(d, normalize(band)) * 2.1;
	float belt = exp(-across * across);
	float mass = n1 * 0.52 + n2 * 0.3 + n3 * 0.13 + n4 * 0.05 + belt * 0.17;
	float cloud = smoothstep(0.47, 0.86, mass) * min(density, 1.1);
	// Thin bright threads where the cloud folds, and dust lying in front of it
	float thread = pow(max(1.0 - abs(n2 * 0.65 + n3 * 0.35 - 0.5) * 2.0, 0.0), 9.0);
	float lanes = smoothstep(0.52, 0.68, n2 * 0.5 + n3 * 0.36 + n4 * 0.16);
	vec3 hue = mix(neb_a.rgb, neb_b.rgb, smoothstep(0.36, 0.64, n1 * 0.45 + tri(d + 0.8, 0.42) * 0.55));
	vec3 c = void_color.rgb;
	c += hue * cloud * (0.22 + 0.95 * cloud) * (1.0 - lanes * 0.62);
	c += mix(hue, vec3(1.0), 0.25) * thread * cloud * cloud * 0.42;
	vec3 st = star_layer(d, 26.0, 0.9, 0.09) * 1.8 + star_layer(d, 62.0, 0.8, 0.13) * 0.9 + star_layer(d, 130.0, 0.72, 0.2) * 0.45;
	c += st * (1.0 - cloud * 0.55);
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_color.rgb * (smoothstep(0.9993, 0.9997, s) * 14.0 + pow(s, 900.0) * 2.6 + pow(s, 60.0) * 0.26 + pow(s, 8.0) * 0.06);
	ALBEDO = c;
}
