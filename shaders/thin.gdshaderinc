// Somebody who stands too near the camera thins out in a fine pattern of dots. Only the side one looks at is there at all, so nobody ever sees the
// inside of a head. How solid he still is comes in the alpha of fx_tint, which nothing else uses (Player._stand_aside).
bool thinned(vec2 px, float solid) {
	return solid < 0.995 && fract(52.9829189 * fract(dot(floor(px), vec2(0.06711056, 0.00583715)))) > solid;
}
