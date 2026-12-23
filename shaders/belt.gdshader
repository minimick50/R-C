shader_type spatial;
// A rubber belt: slats and chevrons that travel along the box's own Z, at `speed` metres a second.
uniform vec4 rubber : source_color = vec4(0.09, 0.09, 0.1, 1.0);
uniform vec4 mark : source_color = vec4(0.9, 0.66, 0.24, 1.0);
uniform float speed = 4.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float z = at.z - TIME * speed;
	float slat = abs(fract(z / 0.55) - 0.5) * 2.0;
	float chev = fract((z - abs(at.x) * 0.75 * sign(speed)) / 4.4);
	float arrow = smoothstep(0.0, 0.02, chev) * (1.0 - smoothstep(0.13, 0.15, chev)) * (1.0 - smoothstep(1.35, 1.45, abs(at.x)));
	vec3 c = mix(rubber.rgb * (0.65 + 0.5 * smoothstep(0.0, 0.25, slat)), mark.rgb, arrow * 0.85);
	ALBEDO = c;
	ROUGHNESS = 0.75;
	EMISSION = mark.rgb * arrow * 0.18;
	NORMAL_MAP = vec3(0.5, 0.5, 1.0);
}
