class_name Pace
extends RefCounted
## Keeps the game smooth on slower machines: draws the 3D picture a little smaller while the frame rate is suffering, and
## full size again when there is room. The writing on screen always stays sharp.

const LEAST := 0.6

var value := 1.0              # share of the full resolution, from LEAST to 1
var target := 60.0            # frames a second worth having: what the screen can show, up to 60
var _low := 0.0
var _high := 0.0
var _since_up := 1000.0
var _top := 1.0               # a size that proved too much is not tried again for a while
var _rest := 0.0              # how long until it is
var _before := 0.0            # the frame rate at full size, when it first stepped in
var _trial := false           # the first step down is a trial: does a smaller picture help at all?
var _useless := 0             # how many times it did not

## Feed it the frame rate; true means `value` has changed.
func step(fps: float, delta: float) -> bool:
	_since_up += delta
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_top = 1.0
	_low = _low + delta if fps < target * 0.86 else maxf(0.0, _low - delta * 2.0)
	_high = _high + delta if fps > target * 0.95 else 0.0
	if _low > 1.5:
		_low = 0.0
		if _trial:
			_trial = false
			if fps < _before * 1.08:
				# The picture is not what is slow here, so give it back in full and wait longer each time
				value = 1.0
				_useless += 1
				_rest = 180.0 * _useless
				return true
		if value >= 1.0:
			if _useless > 0 and _rest > 0.0:
				return false
			_before = fps
			_trial = true
		elif value <= LEAST + 0.001:
			return false
		if _since_up < 10.0:
			_top = value - 0.05
			_rest = 120.0
		value = maxf(LEAST, value - (0.15 if fps < target * 0.62 or _trial else 0.1))
		return true
	if _high > 8.0 and value < _top - 0.001:
		_high = 0.0
		_trial = false
		_since_up = 0.0
		value = minf(_top, value + 0.05)
		return true
	return false
