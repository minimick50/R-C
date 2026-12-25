shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
// Snow, worked out here like the rain: flakes that swirl down in a box about the camera, or, with `blows`, wisps of loose snow that the wind
// drives along the ground in gusts. `tops` holds how high the first thing is that it meets, a metre to a pixel, repeating (see rain.gd).

#include "res://shaders/weather.gdshaderinc"

uniform bool blows = false;
uniform sampler2D tops : filter_linear, repeat_enable;
uniform float grid = 40.0;
uniform vec2 gale = vec2(2.6, 0.9);       // metres a second, x and z
uniform vec4 tint : source_color = vec4(0.94, 0.97, 1.0, 0.9);

varying float fade;
varying flat float odd;

vec3 rnd(float n) {
	vec3 p = fract(vec3(n * 0.1031, n * 0.1130, n * 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

vec2 about(vec2 p, vec2 c) {
	return c + mod(p - c + grid * 0.5, grid) - grid * 0.5;
}

// How hard it blows at a place just now: gusts that travel with the wind
float gust(vec2 p) {
	return smoothstep(0.42, 0.72, w_noise(p * 0.06 - gale * TIME * 0.13)) * smoothstep(0.25, 0.6, w_noise(vec2(TIME * 0.11, 3.0)) + 0.18);
}

void vertex() {
	vec3 cam = CAMERA_POSITION_WORLD;
	float id = float(INSTANCE_ID);
	vec3 r = rnd(id + 3.0);
	odd = r.z;
	if (blows) {
		vec2 way = normalize(gale);
		vec2 q = about(r.xy * grid + gale * TIME * (2.0 + 1.1 * r.z), cam.xz);
		float h = texture(tops, q / grid).r;
		float e = 1.0 / grid;
		float a = texture(tops, q / grid + way * e).r - h;
		float b = texture(tops, q / grid + vec2(-way.y, way.x) * e).r - h;
		float far = length(q - cam.xz);
		fade = gust(q) * (1.0 - smoothstep(grid * 0.3, grid * 0.46, far)) * smoothstep(1.2, 3.5, length(vec3(q.x, h, q.y) - cam));
		float ok = step(abs(a) + abs(b), 1.3) * step(0.01, fade);
		vec2 side = vec2(-way.y, way.x);
		float along = VERTEX.x * (2.6 + 2.4 * r.x);
		float over = VERTEX.y * (0.5 + 0.7 * r.y);
		vec2 flat_ = way * along + side * over;
		VERTEX = vec3(q.x, h, q.y) + ok * vec3(flat_.x, a * along + b * over + 0.10 + 0.75 * r.z * r.z * r.z + (0.10 + 0.3 * r.z * r.z) * (UV.x - 0.5), flat_.y);
	} else {
		float slow = 0.75 + 0.5 * r.z;
		float tall = 15.0;
		float low = cam.y - 6.0;
		float t = TIME * slow;
		float y = low + mod(r.y * tall - t * 1.5 - low, tall);
		vec2 sway = vec2(sin(t * 1.7 + id), cos(t * 1.3 + id * 1.7)) * 0.35;
		vec2 q = about(rnd(id + 91.0).xy * grid + gale * t + sway, cam.xz);
		vec3 at = vec3(q.x, y, q.y);
		float far = length(at - cam);
		fade = smoothstep(0.5, 1.6, far) * (1.0 - smoothstep(grid * 0.36, grid * 0.48, far));
		float size = (0.014 + 0.026 * r.x * r.x + far * 0.0011) * step(texture(tops, q / grid).r, y);
		vec3 fwd = normalize(at - cam);
		vec3 right = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)));
		VERTEX = at + (right * VERTEX.x + cross(right, fwd) * VERTEX.y) * size * 2.0;
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float a;
	if (blows) {
		// Torn along the wind, and gone at both ends
		vec2 p = vec2(UV.x * 3.0 - TIME * 0.5, UV.y * 5.0) + odd * 37.0;
		a = smoothstep(0.35, 0.8, w_noise(p) * 0.6 + w_noise(p * vec2(2.0, 3.1)) * 0.4);
		a *= smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.55, UV.x) * smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.6, UV.y) * 0.75;
	} else {
		a = smoothstep(0.5, 0.12, length(UV - 0.5));
	}
	ALBEDO = blows ? tint.rgb * vec3(0.80, 0.89, 1.0) : tint.rgb;
	ALPHA = a * tint.a * fade;
}
