class_name Mover
extends AnimatableBody3D
## A platform that travels: a lift, a cable car, a ferry, a carriage. It goes along its points and back again (or round and
## round), waits at each stop, and carries whoever stands on it.

signal arrived(stop: int)

var points: Array = []           # Vector3s in the world
var speed := 5.0
var wait := 1.6
var round_trip := false          # true: from the last point straight on to the first
var running := true
var turns := false               # faces the way it goes
var stop_at := {}                # only waits at these points, if any are given
var _i := 0
var _dir := 1
var _pause := 0.0
var _v := 0.0

static func make(parent: Node3D, pts: Array, size: Vector3, opts := {}) -> Mover:
	var m := Mover.new()
	m.points = pts
	m.speed = opts.get("speed", 5.0)
	m.wait = opts.get("wait", 1.6)
	m.round_trip = opts.get("round", false)
	m.running = opts.get("running", true)
	m.turns = opts.get("turns", false)
	for k in opts.get("stops", []):
		m.stop_at[k] = true
	m.sync_to_physics = false
	parent.add_child(m)
	m.global_position = pts[0]
	if size != Vector3.ZERO:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		cs.shape = b
		cs.position.y = -size.y * 0.5
		m.add_child(cs)
	m._pause = m.wait
	return m

func _physics_process(delta: float) -> void:
	if not running or points.size() < 2:
		return
	if _pause > 0.0:
		_pause -= delta
		_v = 0.0
		return
	var n := points.size()
	var next := _i + _dir
	if round_trip:
		next = posmod(next, n)
	elif next < 0 or next >= n:
		_dir = -_dir
		next = _i + _dir
	var goal: Vector3 = points[next]
	var gap := global_position.distance_to(goal)
	var stops := stop_at.is_empty() or stop_at.has(next)
	# Pull away gently, and slow down before a stop
	var top := speed if not stops else minf(speed, sqrt(gap * 6.0) + 0.4)
	_v = move_toward(_v, top, delta * maxf(speed, 4.0))
	var step := _v * delta
	if turns and gap > 0.05:
		var d := goal - global_position
		if Vector2(d.x, d.z).length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), clampf(delta * 3.0, 0.0, 1.0))
	if step >= gap:
		global_position = goal
		_i = next
		if stops:
			_pause = wait
			arrived.emit(_i)
	else:
		global_position += (goal - global_position) / gap * step
