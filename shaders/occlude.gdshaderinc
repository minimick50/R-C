// Dissolves geometry that sits between the camera and the player,
// so palm trees and pillars never hide the hero.
global uniform vec3 player_pos;

const float BAYER4[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

bool occluding(vec3 wpos, vec3 cam, vec2 frag) {
	vec3 target = player_pos + vec3(0.0, 1.0, 0.0);
	vec3 seg = target - cam;
	float len = length(seg);
	if (len < 2.0) {
		return false;
	}
	vec3 dir = seg / len;
	float along = dot(wpos - cam, dir);
	float near_cam = 1.0 - smoothstep(0.7, 1.5, length(wpos - cam));
	float fade = near_cam;
	if (along > 0.0 && along < len - 1.6 && wpos.y > player_pos.y + 0.3 && wpos.y > cam.y + dir.y * along - 0.9) {
		float r = 1.8;
		float dist = length(wpos - cam - dir * along);
		fade = max(fade, 1.0 - smoothstep(r * 0.5, r, dist));
	}
	ivec2 p = ivec2(frag) % 4;
	float threshold = (BAYER4[p.y * 4 + p.x] + 0.5) / 16.0;
	return fade * 0.85 > threshold;
}
