extends Node
## Hit-stop, slow motion and controller rumble. This is the only code that may change Engine.time_scale.

const MAX_STOP := 0.16
const STOP_BUDGET := 0.12        # most hit-stop allowed in any half second

var enabled := true
var _stop := 0.0
var _spent := 0.0
var _slow := 1.0
var _slow_hold := 0.0
var _slow_out := 0.0
var _slow_len := 0.3

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mode := OS.get_environment("CC_TEST")
	enabled = mode == "" or mode == "script" or mode == "off"

## Freezes the action for a moment (seconds of real time) so that a blow lands with weight.
func hitstop(seconds: float) -> void:
	if not enabled:
		return
	seconds = minf(seconds, STOP_BUDGET - _spent)
	if seconds <= 0.01:
		return
	_spent += seconds
	_stop = minf(MAX_STOP, maxf(_stop, seconds))

## Slows everything to `scale` for `hold` real seconds, then eases back over `ease_out`.
func slowmo(scale: float, hold: float, ease_out := 0.3) -> void:
	if not enabled:
		return
	_slow = clampf(scale, 0.05, 1.0)
	_slow_hold = hold
	_slow_len = maxf(ease_out, 0.01)
	_slow_out = _slow_len

func rumble(weak: float, strong: float, time: float) -> void:
	if not enabled:
		return
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), time)

func reset() -> void:
	_stop = 0.0
	_slow_hold = 0.0
	_slow_out = 0.0
	Engine.time_scale = 1.0

func _process(delta: float) -> void:
	if not enabled:
		return
	var real := delta / maxf(Engine.time_scale, 0.001)
	_spent = maxf(0.0, _spent - real * STOP_BUDGET / 0.5)
	if get_tree().paused:
		Engine.time_scale = 1.0
		return
	var s := 1.0
	if _slow_hold > 0.0:
		_slow_hold -= real
		s = _slow
	elif _slow_out > 0.0:
		_slow_out = maxf(0.0, _slow_out - real)
		s = lerpf(1.0, _slow, _slow_out / _slow_len)
	if _stop > 0.0:
		_stop -= real
		s = 0.05
	Engine.time_scale = s
