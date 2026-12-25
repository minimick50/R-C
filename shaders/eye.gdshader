shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A big cartoon eye. UV holds the direction each point faces (centre 0.5, a quarter = 90 degrees), so the iris can look about.

uniform vec4 iris : source_color = vec4(0.45, 0.8, 0.12, 1.0);
// Slot 4: the clothes on the same mesh keep their hit flash in the first slots
instance uniform vec2 gaze : instance_index(4) = vec2(0.0);
instance uniform vec4 fx_tint : source_color, instance_index(1) = vec4(1.0);
uniform float iris_size = 0.62;
uniform float pupil_size = 0.33;

void vertex() {
	if (fx_tint.a < 0.8) {
		VERTEX = vec3(0.0);        // see thin.gdshaderinc
	}
}

void fragment() {
	vec2 q = (vec2(UV.x, 1.0 - UV.y) - 0.5) * 4.0;      // glTF turns V upside down
	vec2 p = q - gaze;
	float r = length(p);
	float a = atan(p.y, p.x);
	float aa = fwidth(r) * 1.2;
	float rays = 0.5 + 0.5 * sin(a * 34.0 + sin(a * 9.0) * 2.0);
	vec3 white = mix(vec3(0.93, 0.93, 0.9), vec3(0.72, 0.7, 0.74), smoothstep(0.75, 1.15, length(q)));
	float k = r / iris_size;
	vec3 ring = mix(iris.rgb * vec3(1.5, 1.35, 0.9), iris.rgb * 0.75, smoothstep(0.5, 0.95, k)) * mix(0.82, 1.12, rays);
	ring = mix(ring, iris.rgb * 0.16, smoothstep(0.84, 1.0, k));
	ring *= mix(0.62, 1.25, smoothstep(0.35, -0.45, p.y / iris_size));      // light pools at the bottom of an iris
	vec3 c = mix(white, ring, smoothstep(iris_size + aa, iris_size - aa, r));
	c = mix(c, vec3(0.008), smoothstep(pupil_size + aa, pupil_size - aa, r));
	// painted catchlights, so the eyes stay alive in shade
	vec2 g = p - vec2(-0.20, 0.24);
	float hi = smoothstep(0.125, 0.10, length(g)) + 0.6 * smoothstep(0.06, 0.04, length(p - vec2(0.2, -0.22)));
	ALBEDO = mix(c, vec3(1.0), clamp(hi, 0.0, 1.0));
	EMISSION = vec3(0.75) * clamp(hi, 0.0, 1.0) + ring * smoothstep(iris_size, iris_size * 0.8, r) * smoothstep(pupil_size, pupil_size * 1.2, r) * 0.12;
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	AO = mix(1.0, COLOR.r, 0.6);
}
