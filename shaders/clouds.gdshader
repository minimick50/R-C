shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// A sea of cloud, and the heaps that stand on it (`heap`), lit by the world's own sun and lost in haze far off.

uniform sampler2D billows : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool heap = false;
uniform vec4 top_color : source_color = vec4(1.0, 0.9, 0.82, 1.0);
uniform vec4 mid_color : source_color = vec4(0.93, 0.74, 0.74, 1.0);
uniform vec4 low_color : source_color = vec4(0.55, 0.46, 0.68, 1.0);
uniform vec4 haze_color : source_color = vec4(0.93, 0.74, 0.68, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.5, 0.3);
uniform float tile = 330.0;
uniform float tall = 15.0;
uniform float level = -8.0;
uniform float haze_from = 160.0;
uniform float haze_to = 1250.0;
uniform float drift = 1.6;

varying vec3 world_pos;
varying vec3 world_normal;

vec2 first(vec2 p) {
	return (p + vec2(TIME * drift, TIME * drift * 0.35)) / tile;
}

vec2 second(vec2 p) {
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	return (q - vec2(TIME * drift * 0.6, TIME * drift * 0.9)) / (tile * 0.37);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (!heap) {
		float h = textureLod(billows, first(world_pos.xz), 1.0).r * 0.76 + textureLod(billows, second(world_pos.xz), 2.0).r * 0.24;
		world_pos.y += (h - 0.5) * tall;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world_pos, 1.0)).xyz;
	}
}

void fragment() {
	vec3 n;
	float open;
	float height;
	if (heap) {
		// The model holds the shape; the billows give it a finer grain, seen from above and from both sides
		vec3 w = abs(normalize(world_normal));
		w /= w.x + w.y + w.z;
		vec4 a = texture(billows, world_pos.xz / 46.0);
		vec4 b = texture(billows, world_pos.xy / 46.0);
		vec4 c = texture(billows, world_pos.zy / 46.0);
		vec2 sa = (a.gb - 0.5) * w.y;
		vec2 sb = (b.gb - 0.5) * w.z;
		vec2 sc = (c.gb - 0.5) * w.x;
		n = normalize(normalize(world_normal) - vec3(sa.x + sb.x, sb.y + sc.y, sa.y + sc.x) * 0.75);
		open = mix(0.75, a.a * w.y + b.a * w.z + c.a * w.x, 0.6);
		height = clamp((world_pos.y - level) / 14.0, 0.0, 1.0);
	} else {
		vec4 a = texture(billows, first(world_pos.xz));
		vec4 b = texture(billows, second(world_pos.xz));
		vec2 s = (a.gb - 0.5) * 52.0 * 0.76 * tall / tile;
		vec2 t = transpose(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8))) * (b.gb - 0.5) * 52.0 * 0.24 * tall / (tile * 0.37);
		n = normalize(vec3(-s.x - t.x, 1.0, -s.y - t.y));
		open = a.a * 0.7 + b.a * 0.3;
		height = a.r * 0.76 + b.r * 0.24;
	}
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - world_pos);
	float lit = clamp(dot(n, sun_dir) * 0.72 + 0.26, 0.0, 1.0);
	lit *= mix(0.42, 1.0, smoothstep(0.25, 0.9, open));
	vec3 c = mix(low_color.rgb, mid_color.rgb, smoothstep(0.04, 0.44, lit));
	c = mix(c, top_color.rgb, smoothstep(0.4, 0.98, lit));
	if (heap) {
		// Its foot takes the colour of the sea it stands in
		c = mix(mix(mid_color.rgb, top_color.rgb, 0.3), c, smoothstep(0.0, 0.85, height));
	} else {
		c = mix(mix(low_color.rgb, mid_color.rgb, 0.45), c, smoothstep(0.05, 0.5, height));
	}
	// Thin edges let the sun through
	float thin = pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 3.0);
	float behind = pow(clamp(dot(-to_eye, sun_dir), 0.0, 1.0), 6.0);
	c += top_color.rgb * thin * (0.05 + 0.5 * behind);
	float far = distance((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz, world_pos.xz);
	c = mix(c, haze_color.rgb, pow(smoothstep(haze_from, haze_to, far), 0.7));
	ALBEDO = c;
}
