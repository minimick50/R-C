shader_type spatial;
render_mode cull_back, diffuse_burley;
// A window with somebody's room behind it: walls, floor, a lamp, shelves or a picture, curtains, and a pot plant on some sills. None
// of it is there. The view ray is followed into an imaginary box behind the glass, and the glass itself holds the sky.

uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.54, 1.0);
uniform float energy = 1.0;

instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 fx_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 at;
varying vec3 out_n;
varying flat vec3 mid;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	mid = MODEL_MATRIX[3].xyz;
	if (CUSTOM0.w > 0.5) {     // several windows in one piece: each corner knows the middle of its own, and which way it faces
		mid = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
		out_n = normalize(MODEL_NORMAL_MATRIX * CUSTOM1.xyz);
	}
}

float roll(vec3 p, float k) {
	return fract(sin(dot(floor(p * 4.0 + 0.5), vec3(12.99, 78.23, 37.72)) + k * 17.31) * 43758.5453);
}

void fragment() {
	vec3 n = normalize(out_n);
	vec3 c = tint.rgb;
	vec3 room = c * 0.55;
	if (abs(n.y) < 0.6) {
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));
		vec3 look = -(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		vec3 d = vec3(dot(look, t), look.y, max(-dot(look, n), 0.05));
		vec3 o = at - mid;
		vec2 p = vec2(dot(o, t), o.y);
		float r1 = roll(mid, 1.0);
		float r2 = roll(mid, 2.0);
		float r3 = roll(mid, 3.0);
		vec3 half_room = vec3(1.7, 1.55, 2.3 + r1);
		vec2 q = clamp(p, -half_room.xy * 0.98, half_room.xy * 0.98);
		vec3 far = vec3((sign(d.x) * half_room.x - q.x) / (abs(d.x) > 1e-4 ? d.x : 1e-4), (sign(d.y) * half_room.y - q.y) / (abs(d.y) > 1e-4 ? d.y : 1e-4), half_room.z / d.z);
		float s = min(far.x, min(far.y, far.z));
		vec3 h = vec3(q, 0.0) + d * s;
		vec3 paper = mix(c, mix(vec3(0.55, 0.75, 0.72), vec3(0.9, 0.6, 0.5), r2), 0.38);
		if (far.z <= s + 1e-4) {
			room = paper * (0.86 + 0.14 * step(0.5, fract(h.x * 2.6))) * (h.y < -0.55 ? 0.62 : 1.0);
			if (r3 < 0.45) {
				// Shelves, with things on them
				float row = fract(h.y * 2.1);
				float book = roll(vec3(floor(h.x * 9.0), floor(h.y * 2.1), r1 * 9.0), 4.0);
				float shelf = step(abs(h.x + 0.3), 0.85) * step(-0.9, h.y) * step(h.y, 1.0);
				vec3 spine = mix(vec3(0.62, 0.22, 0.18), mix(vec3(0.2, 0.42, 0.46), vec3(0.85, 0.7, 0.4), step(0.6, book)), step(0.3, book));
				room = mix(room, mix(vec3(0.26, 0.15, 0.09), spine, step(0.12, row) * step(row, 0.45 + book * 0.4)), shelf);
			} else {
				vec2 f = abs(h.xy - vec2(0.35 - r1 * 0.7, 0.3)) - vec2(0.42, 0.3);
				float frame = step(max(f.x, f.y), 0.0);
				float inside = step(max(f.x, f.y), -0.06);
				room = mix(room, mix(vec3(0.42, 0.26, 0.12), mix(vec3(0.3, 0.5, 0.62), vec3(0.75, 0.66, 0.4), step(h.y - 0.3, sin(h.x * 5.0) * 0.08)), inside), frame);
			}
		} else if (far.y <= s + 1e-4) {
			room = d.y < 0.0 ? vec3(0.34, 0.2, 0.12) * (0.8 + 0.2 * step(0.5, fract(h.x * 2.2))) : mix(c * 0.62, vec3(0.3, 0.19, 0.12), step(0.72, fract(h.z * 1.7 + 0.2)));
		} else {
			room = paper * 0.72;
		}
		// One lamp, hung a little way in, and everything lit by it
		vec3 lamp = vec3(0.25 - r2 * 0.5, half_room.y * 0.55, half_room.z * 0.5);
		float fall = 1.0 / (1.0 + 0.55 * dot(h - lamp, h - lamp));
		room *= 0.26 + 1.75 * fall;
		vec3 to = lamp - vec3(q, 0.0);
		float miss = length(to - d * dot(to, d));
		room += vec3(1.0, 0.9, 0.7) * (smoothstep(0.17, 0.12, miss) * 0.9 + exp(-miss * 5.0) * 0.25);
		// Curtains just inside the glass, and a plant in a pot on some of the sills
		vec2 near = q + d.xy / d.z * 0.12;
		float fold = 0.82 + 0.18 * sin(near.x * 34.0);
		float drawn = smoothstep(0.66 + r3 * 0.35, 0.70 + r3 * 0.35, abs(near.x));
		room = mix(room, mix(vec3(0.75, 0.3, 0.26), vec3(0.88, 0.82, 0.66), step(0.5, r1)) * fold * 0.62, drawn);
		if (r2 > 0.55) {
			vec2 k = q + d.xy / d.z * 0.28 - vec2((r1 - 0.5) * 0.4, -0.42);
			float pot = step(abs(k.x), 0.085 - k.y * -0.12) * step(-0.12, k.y) * step(k.y, 0.03);
			float leaf = step(length(vec2(k.x * 1.1, k.y - 0.17) * (1.0 + 0.35 * sin(atan(k.y - 0.15, k.x) * 7.0))), 0.15);
			room = mix(room, vec3(0.12, 0.26, 0.1), leaf);
			room = mix(room, vec3(0.5, 0.22, 0.13), pot);
		}
	}
	ALBEDO = vec3(0.02, 0.025, 0.03);
	EMISSION = room * (0.62 + energy * 0.28) + fx_tint.rgb * fx.x * 2.0;
	ROUGHNESS = 0.06;
	SPECULAR = 0.65;
	METALLIC = 0.0;
}
