class_name Stride
extends Node3D
## Legs that really walk. Every foot stays where it was put down until the body has gone too far from it, then takes a step; hip and knee bend to
## reach it. Put it under the part that carries the legs, which turns about the upright only, and call walk() each frame.

signal landed(at: Vector3)

class Leg:
	var hip: Vector3        # in the space of the hull
	var home: Vector3       # where the foot likes to be, in the space of the rig
	var knee: Vector3       # which way the knee points, in the space of the rig
	var thigh: Node3D
	var shin: Node3D
	var foot: Node3D
	var at := Vector3.ZERO  # where the ankle is now
	var from := Vector3.ZERO
	var t := 1.0            # how far through a step, 1 with the foot down
	var yaw := 0.0
	var yaw_from := 0.0
	var turn := 0.0         # how far the toes point out from straight ahead

var hull: Node3D
var legs: Array[Leg] = []
var upper := 1.0            # hip to knee
var lower := 1.0            # knee to ankle
var ankle := 0.5            # ankle above the sole
var reach := 1.2            # how far a foot may be left behind
var lift := 0.9             # how high a step goes
var pace := 0.42            # seconds a step takes when nothing hurries
var floor_y := 0.0
var splay := 0.0            # 1: the feet have slid out from under it, by `slump`
var slump := Vector3(1.8, 0.0, 0.9)
var _was := Vector3.INF
var _vel := Vector3.ZERO

func add_leg(kit: String, side: String, hip: Vector3, home: Vector3, knee: Vector3, turn := 0.0) -> void:
	var l := Leg.new()
	l.hip = hip
	l.home = home
	l.knee = knee
	l.turn = turn
	l.thigh = Models.skin(self, kit, "thigh_" + side)
	l.shin = Models.skin(self, kit, "shin_" + side)
	l.foot = Models.skin(self, kit, "foot_" + side)
	legs.append(l)

## Every foot straight to its place, for the first frame and for a wreck.
func settle() -> void:
	for l in legs:
		l.at = _home(l)
		l.yaw = global_rotation.y
		l.t = 1.0
		_bend(l)

func _home(l: Leg) -> Vector3:
	var p := global_transform * (l.home + Vector3(slump.x * signf(l.home.x), 0, slump.z) * splay)
	return Vector3(p.x, floor_y + ankle, p.z)

func walk(delta: float) -> void:
	if _was == Vector3.INF:
		_was = global_position
		settle()
	if delta > 0.0:
		_vel = _vel.lerp((global_position - _was) / delta, minf(1.0, delta * 12.0))
	_was = global_position
	var speed := Vector2(_vel.x, _vel.z).length()
	var takes := clampf(pace / (1.0 + speed * 0.14), 0.07, pace)
	var up := legs.filter(func(q: Leg) -> bool: return q.t < 1.0).size()
	var worst: Leg = null
	var most := reach
	for l in legs:
		var home := _home(l)
		if l.t < 1.0:
			l.t = minf(1.0, l.t + delta / takes)
			var to := home + Vector3(_vel.x, 0, _vel.z) * takes * 0.8
			var k := smoothstep(0.0, 1.0, l.t)
			l.at = l.from.lerp(to, k) + Vector3.UP * sin(l.t * PI) * lift
			l.yaw = lerp_angle(l.yaw_from, global_rotation.y, k)
			if l.t >= 1.0:
				l.at.y = floor_y + ankle
				landed.emit(l.at)
		else:
			var off := Vector2(l.at.x - home.x, l.at.z - home.z).length() + absf(wrapf(global_rotation.y - l.yaw, -PI, PI)) * reach * 1.2
			if off > most:
				most = off
				worst = l
			# Dragged along rather than torn off
			var far := (l.at - home).limit_length(reach * 2.6)
			l.at = Vector3(home.x + far.x, home.y, home.z + far.z)
	if worst != null and up * 2 < legs.size():
		worst.from = worst.at
		worst.yaw_from = worst.yaw
		worst.t = 0.0
	for l in legs:
		_bend(l)

func _bend(l: Leg) -> void:
	var hip := hull.global_transform * l.hip
	var gap := l.at - hip
	var d := clampf(gap.length(), absf(upper - lower) + 0.05, upper + lower - 0.02)
	var way := gap.normalized()
	var ankle_at := hip + way * d
	var pole := global_basis.orthonormalized() * l.knee
	pole = (pole - way * pole.dot(way)).normalized()
	var a := (upper * upper + d * d - lower * lower) / (2.0 * d)
	var knee_at := hip + way * a + pole * sqrt(maxf(0.0, upper * upper - a * a))
	# The legs are modelled hanging straight down with the way they bend towards -Z, so both bones share the axis across it
	var across := way.cross(pole).normalized()
	l.thigh.global_transform = _bone(hip, knee_at, across)
	l.shin.global_transform = _bone(knee_at, ankle_at, across)
	l.foot.global_transform = Transform3D(Basis(Vector3.UP, l.yaw + l.turn) * Basis(Vector3.RIGHT, 0.55 * sin(l.t * PI) if l.t < 1.0 else 0.0), ankle_at)

func _bone(a: Vector3, b: Vector3, across: Vector3) -> Transform3D:
	var y := (a - b).normalized()
	return Transform3D(Basis(across, y, across.cross(y)), a)
