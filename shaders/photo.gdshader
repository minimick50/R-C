shader_type canvas_item;
// Looks for photo mode, laid over the finished picture.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform int look = 0;           // 0 plain, 1 warm film, 2 night blue, 3 noir, 4 comic, 5 daydream, 6 old postcard
uniform float corner = 0.35;    // how dark the corners go
uniform sampler2D away : filter_nearest;   // distances, see distance.gdshader
uniform bool blur = false;
uniform float focus = 4.0;      // what the lens is set to, in metres
uniform float aperture = 1.0;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float metres(vec2 uv) {
	float k = min(texture(away, uv).r, 0.998);
	return 20.0 * k / (1.0 - k);
}

// How wide a point spreads, in pixels: nothing near the focus, more and more behind it, and in front of it
float spread(float d, float most) {
	float soft = max(abs(d - focus) - focus * 0.14, 0.0) / max(d, 0.05);
	return clamp(soft * aperture * 1.25, 0.0, 1.0) * most;
}

vec3 lens(vec2 uv, vec2 px) {
	float most = 0.016 / px.y;
	float here = metres(uv);
	float mine = spread(here, most);
	vec3 sum = textureLod(screen, uv, 0.0).rgb;
	float total = 1.0;
	for (int i = 1; i < 60; i++) {
		float r = sqrt(float(i) / 60.0) * most;
		float a = float(i) * 2.399963;
		vec2 at = uv + vec2(cos(a), sin(a)) * r * px;
		float d = metres(at);
		float theirs = spread(d, most);
		// Something sharp in front never bleeds into the blur behind it
		float reach = d > here ? min(theirs, mine * 1.2) : theirs;
		float w = smoothstep(r - 1.5, r + 0.5, reach);
		vec3 c = textureLod(screen, at, 0.0).rgb;
		sum += c * w * (1.0 + 2.0 * smoothstep(0.75, 1.0, luma(c)));
		total += w * (1.0 + 2.0 * smoothstep(0.75, 1.0, luma(c)));
	}
	return sum / total;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = blur ? lens(uv, px) : textureLod(screen, uv, 0.0).rgb;
	float l = luma(c);
	if (look == 1) {
		c = mix(vec3(l), c, 1.12);
		c = pow(max(c, vec3(0.0)), vec3(0.94, 1.0, 1.10)) * vec3(1.06, 1.0, 0.92) + vec3(0.02, 0.008, 0.0);
	} else if (look == 2) {
		c = mix(vec3(l), c, 0.75) * vec3(0.72, 0.88, 1.18);
		c = c * c * 0.35 + c * 0.68;
	} else if (look == 3) {
		c = vec3(smoothstep(0.04, 0.92, l));
	} else if (look == 4) {
		float gx = luma(textureLod(screen, uv + vec2(px.x * 1.5, 0.0), 0.0).rgb) - luma(textureLod(screen, uv - vec2(px.x * 1.5, 0.0), 0.0).rgb);
		float gy = luma(textureLod(screen, uv + vec2(0.0, px.y * 1.5), 0.0).rgb) - luma(textureLod(screen, uv - vec2(0.0, px.y * 1.5), 0.0).rgb);
		float edge = smoothstep(0.10, 0.28, length(vec2(gx, gy)));
		float step_ = (floor(l * 5.0) + smoothstep(0.35, 0.65, fract(l * 5.0))) / 5.0;
		c = mix(vec3(step_), c * (step_ + 0.08) / max(l, 0.04), 1.25);
		vec2 g = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * (uv / px) / 5.0;
		float dots = smoothstep(0.32, 0.22, length(fract(g) - 0.5) + l * 0.45);
		c = mix(c, c * 0.72, dots);
		c = mix(c, vec3(0.05, 0.04, 0.08), edge * 0.9);
	} else if (look == 5) {
		vec3 soft = vec3(0.0);
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 2.4;
			soft += textureLod(screen, uv + vec2(cos(a), sin(a)) * px * (4.0 + float(i) * 2.2), 2.0).rgb;
		}
		soft /= 12.0;
		c = 1.0 - (1.0 - c) * (1.0 - soft * 0.55);
		c = mix(vec3(luma(c)), c, 1.1) * vec3(1.03, 0.97, 1.02);
	} else if (look == 6) {
		c = mix(vec3(l), c, 0.45) * vec3(1.08, 0.98, 0.80) + vec3(0.06, 0.045, 0.03);
		c = mix(c, vec3(0.92, 0.84, 0.70), 0.08);
	}
	vec2 v = (uv - 0.5) * vec2(1.0, 0.85);
	c *= 1.0 - smoothstep(0.30, 0.72, length(v)) * corner;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
