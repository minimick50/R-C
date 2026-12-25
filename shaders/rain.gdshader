shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
// Rain, all of it worked out here: streaks that fall in a box about the camera, or, with `lands`, what happens where drops come down: a ring on
// the ground and a little crown of water. `tops` holds how high the first thing is that rain meets, a metre to a pixel, repeating (see rain.gd).

uniform bool lands = false;
uniform sampler2D tops : filter_linear, repeat_enable;
uniform float grid = 40.0;
uniform vec3 fall = vec3(3.5, -27.0, 2.5);
uniform vec4 tint : source_color = vec4(0.80, 0.86, 0.96, 0.36);
uniform float share = 1.0;             // 0 to 1: how much of it comes down

varying float fade;
varying float age;
varying flat float crown;

vec3 rnd(float n) {
	vec3 p = fract(vec3(n * 0.1031, n * 0.1130, n * 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

vec2 about(vec2 p, vec2 c) {
	return c + mod(p - c + grid * 0.5, grid) - grid * 0.5;
}

void vertex() {
	vec3 cam = CAMERA_POSITION_WORLD;
	float id = float(INSTANCE_ID);
	float size = step(rnd(id + 7.0).x, share);
	if (lands) {
		float beat = TIME * 2.2 + rnd(id).z;
		age = fract(beat);
		vec3 r = rnd(id * 1.37 + floor(beat) * 17.0);
		vec2 q = about(r.xy * grid * 0.7, cam.xz);
		q = cam.xz + (q - cam.xz) * 0.7;
		float h = texture(tops, q / grid).r;
		// Not in the air beside the edge of a roof
		float e = 1.0 / grid;
		float a = texture(tops, q / grid + vec2(e, 0.0)).r;
		float b = texture(tops, q / grid + vec2(0.0, e)).r;
		size *= step(abs(a - h) + abs(b - h), 1.4);
		crown = UV2.x;
		float wide = mix(0.02 + 0.075 * age, 0.05, crown) * (0.6 + 0.7 * r.z);
		vec3 right = normalize(vec3(cam.z - q.y, 0.0, q.x - cam.x));
		vec3 at = vec3(q.x, h + 0.025, q.y);
		vec3 flat_ = vec3(VERTEX.x, (a - h) * VERTEX.x + (b - h) * VERTEX.z, VERTEX.z) * wide;
		vec3 up = (right * VERTEX.x + vec3(0.0, VERTEX.y + 0.5, 0.0) * 1.5) * wide;
		float far = length(at - cam);
		fade = 1.0 - smoothstep(9.0, 14.0, far);
		VERTEX = at + mix(flat_, up, crown) * size;
	} else {
		vec3 r = rnd(id);
		float tall = 17.0;
		float low = cam.y - 6.0;
		float y = low + mod(r.y * tall + TIME * fall.y * (0.85 + 0.3 * r.z) - low, tall);
		vec2 q = about(r.xz * grid + fall.xz * (TIME * (0.85 + 0.3 * r.z)), cam.xz);
		vec3 at = vec3(q.x, y, q.y);
		size *= step(texture(tops, q / grid).r, y);
		vec3 along = normalize(fall);
		vec3 right = normalize(cross(along, at - cam));
		float far = length(at - cam);
		fade = smoothstep(0.7, 2.2, far) * (1.0 - smoothstep(grid * 0.34, grid * 0.48, far));
		crown = 0.0;
		age = 0.0;
		VERTEX = at + (right * VERTEX.x * (0.012 + far * 0.0011) + along * VERTEX.y * (0.55 + 0.35 * r.z)) * size;
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float a;
	if (!lands) {
		a = (1.0 - abs(UV.x - 0.5) * 2.0) * smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.8, UV.y);
	} else if (crown < 0.5) {
		float r = length(UV - 0.5) * 2.0;
		a = smoothstep(0.6, 0.84, r) * smoothstep(1.0, 0.88, r) * (1.0 - age) * (1.0 - age);
	} else {
		// Drops thrown up and out, and falling back
		vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
		a = 0.0;
		for (int i = -2; i <= 2; i++) {
			float s = float(i) * 0.3 + sin(float(i) * 7.0) * 0.1;
			vec2 q = vec2(s * (0.3 + age * 1.2), (0.85 - abs(s) * 0.7) * 4.0 * age * (1.0 - age));
			a += smoothstep(1.0, 0.2, length((p - q) * vec2(14.0, 7.0)));
		}
		a *= 1.2 * (1.0 - age * age);
	}
	ALBEDO = tint.rgb;
	ALPHA = clamp(a * tint.a * fade * (lands ? 2.0 : 1.0), 0.0, 1.0);
}
