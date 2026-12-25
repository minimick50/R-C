shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, shadows_disabled;
// The rings of a giant: thousands of grooves, some gaps, and the shadow of the planet across the far side.
uniform vec4 tone : source_color = vec4(0.95, 0.85, 0.7, 1.0);
uniform vec2 ring = vec2(1.25, 1.65);              // from where to where, in radii of the planet
uniform vec3 light_dir = vec3(0.6, 0.3, 0.7);
uniform float strength = 0.8;

varying vec3 at;                                   // in radii
varying vec3 sun;

void vertex() {
	at = VERTEX;
	sun = normalize(transpose(mat3(MODEL_MATRIX)) * light_dir);
}

float line(float x) {
	float i = floor(x);
	float f = fract(x);
	float a = fract(sin(i * 91.7) * 4371.3);
	float b = fract(sin((i + 1.0) * 91.7) * 4371.3);
	return mix(a, b, f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float r = length(at.xz);
	float u = (r - ring.x) / (ring.y - ring.x);
	float d = line(u * 9.0) * 0.45 + line(u * 31.0 + 5.0) * 0.35 + line(u * 97.0 + 9.0) * 0.2;
	float gap = smoothstep(0.012, 0.03, abs(u - 0.62)) * (0.4 + 0.6 * smoothstep(0.0, 0.02, abs(u - 0.27)));
	// Behind the planet, seen from the sun, there is none
	float k = -dot(at, sun);
	float off = length(at + sun * k);
	float dark = step(0.0, k) * smoothstep(1.03, 0.97, off);
	float back = 0.65 + 0.35 * clamp(abs(sun.y) * 1.6, 0.0, 1.0);
	ALBEDO = tone.rgb * (0.55 + 0.6 * d) * back * (1.0 - dark * 0.93);
	ALPHA = strength * gap * smoothstep(0.0, 0.03, u) * smoothstep(1.0, 0.95, u) * (0.25 + 0.75 * smoothstep(0.18, 0.7, d)) * (1.0 - dark * 0.55);
}
