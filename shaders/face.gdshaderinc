// Faces are painted by the shader on the front of a sculpted head, in metres
// from the middle of the face (UV). That lets every eye blink, glance and talk.
uniform bool has_face = false;
// Eye: distance from the nose line, height, half width, half height.
uniform vec4 eye_shape = vec4(0.108, 0.0, 0.051, 0.068);
uniform vec4 iris_color : source_color = vec4(0.25, 0.5, 0.55, 1.0);
uniform vec4 line_color : source_color = vec4(0.12, 0.07, 0.07, 1.0);
uniform vec4 brow_color : source_color = vec4(0.2, 0.12, 0.08, 1.0);
// Brow: height above the eye, tilt (+ is stern), half thickness, half length.
uniform vec4 brow_shape = vec4(0.094, 0.0, 0.0125, 0.058);
// Mouth: height, half width, smile, lip fullness.
uniform vec4 mouth_shape = vec4(-0.118, 0.048, 0.35, 0.0);
uniform vec4 lip_color : source_color = vec4(0.72, 0.3, 0.27, 1.0);
uniform vec4 blush_color : source_color = vec4(0.93, 0.42, 0.33, 0.45);
// How far the top lid hangs (0 wide awake, 1 shut) and its slant (+ is angry).
uniform vec2 lid = vec2(0.1, 0.0);
uniform float lashes = 0.0;
// 1 draws the eyes as happy closed arcs.
uniform float squint = 0.0;
uniform float age = 0.0;
uniform float freckles = 0.0;
uniform float stubble = 0.0;
uniform float talk = 0.0;
uniform float face_seed = 0.0;
uniform vec2 look = vec2(0.0);
uniform float eye_glow = 0.0;

float face_h(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

float face_line(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

vec3 face_paint(vec3 skin, vec2 q, float t, out float glow) {
	glow = 0.0;
	float aa = clamp(max(fwidth(q.x), fwidth(q.y)), 0.0004, 0.02) * 0.75;
	vec3 col = skin;
	vec2 p = vec2(abs(q.x), q.y);
	float side = sign(q.x);
	// Rosy cheeks and nose.
	float ck = length((p - vec2(eye_shape.x * 1.32, eye_shape.y - 0.078)) / vec2(0.062, 0.044));
	float ns = length((q - vec2(0.0, eye_shape.y - 0.052)) / vec2(0.05, 0.04));
	col = mix(col, blush_color.rgb, blush_color.a * (exp(-ck * ck * 1.4) + 0.45 * exp(-ns * ns * 1.6)));
	if (stubble > 0.0) {
		float jaw = smoothstep(eye_shape.y - 0.06, eye_shape.y - 0.1, q.y) * smoothstep(0.0, 0.06, p.x * 0.55 + abs(q.y - mouth_shape.x) - 0.018);
		col = mix(col, col * vec3(0.72, 0.72, 0.78), jaw * stubble);
	}
	if (freckles > 0.0) {
		vec2 c = floor(q * 62.0);
		vec2 o = vec2(face_h(c.x + c.y * 13.0), face_h(c.x * 7.0 + c.y)) - 0.5;
		float spot = length(fract(q * 62.0) - 0.5 - o * 0.5) - 0.2;
		float zone = exp(-ck * ck * 1.1) + exp(-ns * ns * 1.0);
		col = mix(col, col * vec3(0.78, 0.6, 0.5), face_line(spot, aa * 62.0) * step(0.35, face_h(c.x * 3.1 + c.y * 5.7)) * clamp(zone, 0.0, 1.0) * freckles);
	}
	if (age > 0.0) {
		// Laughter lines at the eyes and beside the mouth.
		vec2 e = p - vec2(eye_shape.x + eye_shape.z * 1.25, eye_shape.y);
		for (int i = -1; i <= 1; i++) {
			float d = abs(e.y - float(i) * 0.012 - e.x * float(i) * 0.5) - 0.0016;
			col = mix(col, skin * vec3(0.72, 0.62, 0.6), face_line(max(d, abs(e.x - 0.014) - 0.013), aa) * age * 0.8);
		}
		float bag = abs(length((p - vec2(eye_shape.x, eye_shape.y - eye_shape.w * 0.72)) / vec2(1.25, 0.8)) - eye_shape.z * 0.82) - 0.0016;
		col = mix(col, skin * vec3(0.76, 0.66, 0.64), face_line(bag, aa) * step(p.y, eye_shape.y - eye_shape.w * 0.95) * age * 0.7);
	}
	// Mouth: a drawn stroke that opens when talking.
	vec2 m = q - vec2(0.0, mouth_shape.x);
	float mw = max(mouth_shape.y, 0.0);
	if (mw > 0.0) {
		float u = clamp(m.x / mw, -1.2, 1.2);
		float mid = mouth_shape.z * mw * (u * u - 0.35);
		float gape = talk * (0.35 + 0.65 * abs(sin(t * 9.0 + 2.0 * sin(t * 3.7)))) * 0.034 * sqrt(max(1.0 - u * u, 0.0));
		if (mouth_shape.w > 0.0) {
			float bow = 0.0025 * cos(u * 9.0) * step(abs(u), 0.5);
			float up = mid + mouth_shape.w * 0.011 * sqrt(max(1.0 - u * u, 0.0)) + bow;
			float dn = mid - gape - mouth_shape.w * 0.014 * sqrt(max(1.0 - u * u, 0.0));
			col = mix(col, lip_color.rgb, face_line(max(max(m.y - up, dn - m.y), abs(m.x) - mw * 0.96), aa) * lip_color.a);
		}
		float inside = max(max(m.y - mid, mid - gape - m.y), abs(m.x) - mw);
		vec3 deep = mix(vec3(0.34, 0.08, 0.09), vec3(0.8, 0.36, 0.34), smoothstep(mid - gape * 0.55, mid - gape, m.y));
		deep = mix(deep, vec3(0.97, 0.95, 0.9), step(mid - gape * 0.3, m.y));
		col = mix(col, deep, face_line(inside, aa) * step(0.002, gape));
		float th = 0.0042 * (1.0 - 0.45 * u * u);
		float stroke = max(abs(m.y - mid) - th, abs(m.x) - mw);
		stroke = min(stroke, length(vec2(abs(m.x) - mw, m.y - mouth_shape.z * mw * 0.65)) - 0.0052);
		col = mix(col, line_color.rgb, face_line(stroke, aa) * 0.92);
	}
	// Eyes.
	vec2 e = p - eye_shape.xy;
	float w = eye_shape.z;
	float h = eye_shape.w;
	float beat = t * 0.29 + face_seed * 7.13;
	float cyc = fract(beat);
	float twice = step(0.7, face_h(floor(beat) + face_seed));
	float blink = 1.0 - smoothstep(0.012, 0.03, abs(cyc - 0.5));
	blink = max(blink, twice * (1.0 - smoothstep(0.012, 0.03, abs(cyc - 0.57))));
	float arch = sqrt(max(1.0 - (e.x / w) * (e.x / w), 0.0));
	float top = min(h * arch, h * (1.0 - lid.x * 2.0) + (e.x + w * 0.2) * lid.y);
	float bot = -h * 0.94 * arch;
	top = mix(max(top, bot), bot + 0.003, blink);
	float in_x = abs(e.x) - w;
	if (squint > 0.5) {
		float arc = h * 0.42 * (1.0 - (e.x / w) * (e.x / w)) - h * 0.18;
		float d = max(abs(e.y - arc) - 0.0075 * (1.0 - 0.4 * abs(e.x / w)), abs(e.x) - w * 1.05);
		col = mix(col, line_color.rgb, face_line(d, aa));
	} else {
		float open = max(max(e.y - top, bot - e.y), in_x);
		float k = floor(t * 0.63 + face_seed * 3.0);
		float f = smoothstep(0.86, 0.94, fract(t * 0.63 + face_seed * 3.0));
		vec2 g0 = vec2(face_h(k + face_seed), face_h(k * 1.7 + 4.0)) - 0.5;
		vec2 g1 = vec2(face_h(k + 1.0 + face_seed), face_h((k + 1.0) * 1.7 + 4.0)) - 0.5;
		vec2 gaze = clamp(look + mix(g0, g1, f) * vec2(0.55, 0.3), vec2(-1.0), vec2(1.0));
		vec2 ic = vec2(gaze.x * side * w * 0.3 - w * 0.06, gaze.y * h * 0.24 - h * 0.05);
		vec2 iv = (e - ic) / vec2(w * 0.82, h * 0.93);
		float ir = length(iv);
		vec3 white = vec3(0.975, 0.965, 0.94) * mix(0.7, 1.0, smoothstep(0.0, h * 0.5, top - e.y));
		vec3 iris = mix(iris_color.rgb * 0.38, min(iris_color.rgb * 1.45 + 0.05, vec3(1.0)), smoothstep(0.55, -0.85, iv.y));
		iris = mix(iris, iris_color.rgb * 0.22, smoothstep(0.78, 0.96, ir));
		float ia = aa / w;
		vec3 ball = mix(white, iris, 1.0 - smoothstep(1.0 - ia, 1.0 + ia, ir));
		ball = mix(ball, vec3(0.035, 0.025, 0.045), 1.0 - smoothstep(0.52 - ia, 0.52 + ia, length(iv * vec2(1.0, 0.92))));
		// Catchlights sit on the same side of both eyes.
		vec2 r = vec2(e.x * side, e.y) - vec2(ic.x * side, ic.y);
		float g_big = length((r - vec2(-w * 0.26, h * 0.3)) / vec2(1.0, 1.15)) - w * 0.23;
		float g_small = length(r - vec2(w * 0.28, -h * 0.32)) - w * 0.11;
		ball = mix(ball, vec3(1.0), face_line(g_big, aa));
		ball = mix(ball, vec3(1.0), face_line(g_small, aa) * 0.7);
		float a_in = face_line(open, aa);
		col = mix(col, ball, a_in);
		glow = a_in * (0.22 + eye_glow);
		// Upper lash line, heavier toward the outer corner; a fine lower line.
		float th = (0.0055 + 0.0045 * smoothstep(-w, w, e.x)) * smoothstep(1.03, 0.9, abs(e.x) / w);
		float lash = max(max(e.y - top - th, top - e.y - 0.001), in_x);
		if (lashes > 0.0) {
			vec2 wv = e - vec2(w * 0.86, h * 0.2 * (1.0 - blink));
			float wing = max(abs(wv.y - wv.x * 0.55) - 0.0062 * (1.0 - wv.x / 0.026), max(-wv.x, wv.x - 0.026));
			lash = min(lash, wing + (1.0 - lashes));
		}
		float under = max(max(bot - e.y - 0.0028, e.y - bot), in_x);
		col = mix(col, mix(skin, line_color.rgb, 0.45), face_line(under, aa));
		col = mix(col, line_color.rgb, face_line(lash, aa));
		float crease = max(abs(e.y - h * 1.2 * sqrt(max(1.0 - pow(e.x / (w * 1.2), 2.0), 0.0)) - 0.004) - 0.0014, abs(e.x) - w * 0.95);
		col = mix(col, skin * vec3(0.74, 0.62, 0.6), face_line(crease, aa) * 0.6 * (1.0 - blink));
	}
	// Brows ride above everything and lift a little with the lids.
	vec2 b = e - vec2(w * 0.08, brow_shape.x - blink * 0.004);
	float bu = clamp(b.x / brow_shape.w, -1.0, 1.0);
	float by = brow_shape.y * b.x + 0.012 * (1.0 - bu * bu);
	float bt = brow_shape.z * (1.0 - 0.6 * smoothstep(-0.4, 1.0, bu)) * smoothstep(-1.0, -0.8, bu);
	float brow = max(abs(b.y - by) - bt, abs(b.x) - brow_shape.w);
	col = mix(col, brow_color.rgb, face_line(brow, aa) * step(0.0005, brow_shape.z));
	return col;
}
