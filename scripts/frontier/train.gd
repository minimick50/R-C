class_name Train
extends Node3D
## A railway that goes round and round, and the train on it. The coaches can be ridden, on the roof for choice.

signal stopped(which: int)

const LONG := [9.5, 8.9]         # loco to first coach, coach to coach

var curve := Curve3D.new()
var length := 0.0
var cars: Array = []             # AnimatableBody3Ds, the loco first
var stops: Array = []            # how far along the loco stands at each
var running := false
var top_speed := 11.0
var wait := 9.0
var v := 0.0
var s := 0.0
var _pause := 0.0
var _next := 0
var _player: Player
var _puff := 0.0
var _hit := 0.0

static func make(parent: Node3D, pts: Array, coaches: int) -> Train:
	var t := Train.new()
	parent.add_child(t)
	var n := pts.size()
	for i in n + 1:
		var k := i % n
		var d: Vector3 = (pts[(k + 1) % n] - pts[(k + n - 1) % n]) / 6.0
		t.curve.add_point(pts[k], -d, d)
	t.length = t.curve.get_baked_length()
	t._lay_track()
	for i in coaches + 1:
		var c := AnimatableBody3D.new()
		c.sync_to_physics = false
		t.add_child(c)
		Models.place(c, "outlands/loco" if i == 0 else "outlands/mail_coach", Vector3.ZERO, 0.0, 1.0,
			{"paint_red": Color(0.66, 0.17, 0.15) if i % 2 == 0 else Color(0.2, 0.34, 0.42)})
		if i == 0:
			Build.collider_box(c, Vector3(2.3, 2.6, 6.2), Vector3(0, 1.75, 1.4))
			Build.collider_box(c, Vector3(3.2, 3.5, 3.6), Vector3(0, 2.15, -2.9))
			Build.light(c, Vector3(0, 3.4, 5.6), Color(1.0, 0.85, 0.55), 4.0, 22.0)
		else:
			Build.collider_box(c, Vector3(3.2, 3.2, 8.7), Vector3(0, 2.0, 0))
			Build.light(c, Vector3(0, 2.4, 0), Color(1.0, 0.8, 0.5), 1.2, 9.0)
		t.cars.append(c)
	t._place()
	return t

func point(d: float) -> Vector3:
	return curve.sample_baked(fposmod(d, length))

func way(d: float) -> Vector3:
	return (point(d + 0.8) - point(d - 0.8)).normalized()

func _lay_track() -> void:
	var ties := []
	var rails := []
	var bed := []
	var legs := []
	var n := int(length / 0.95)
	for i in n:
		var d := i * length / n
		var at := point(d)
		var f := way(d)
		var side := f.cross(Vector3.UP).normalized()
		var up := side.cross(f)
		var b := Basis(side, up, -f)
		ties.append(Transform3D(b * Basis.from_scale(Vector3(3.0, 0.16, 0.36)), at - up * 0.06))
		if i % 2 == 0:
			for k in [-1.0, 1.0]:
				rails.append(Transform3D(b * Basis.from_scale(Vector3(0.12, 0.16, 2.0 * length / n + 0.06)),
					at + side * 1.1 * k + up * 0.08 + f * length / n * 0.5))
		var g := Terrain.height_at(at.x, at.z)
		if at.y - g < 1.4:
			if i % 2 == 0:
				bed.append(Transform3D(b * Basis.from_scale(Vector3(4.4, 0.7, 2.2 * length / n)), at - up * 0.46))
		elif i % 5 == 0 and g > -60.0:
			for k in [-1.0, 1.0]:
				legs.append(Timber._between(Vector3(at.x, g - 0.5, at.z) + side * (1.3 + (at.y - g) * 0.16) * k, at + side * 1.2 * k - up * 0.2, 0.34))
			legs.append(Timber._between(at - side * 1.7 - up * 0.3, at + side * 1.7 - up * 0.3, 0.3))
			if at.y - g > 4.0:
				legs.append(Timber._between(Vector3(at.x, lerpf(g, at.y, 0.2), at.z) - side * 1.6, Vector3(at.x, lerpf(g, at.y, 0.85), at.z) + side * 1.4, 0.2))
	var wood := Build.mat(Color(0.34, 0.24, 0.17), 0.9)
	Timber._shapes()
	Timber._batch(self, Timber._plank, ties, wood, 220.0)
	Timber._batch(self, Timber._plank, rails, Build.mat(Color(0.62, 0.6, 0.6), 0.3, 0.9))
	Timber._batch(self, Timber._plank, bed, Build.mat(Color(0.46, 0.4, 0.36), 0.95))
	Timber._batch(self, Timber._stick, legs, wood)
	# Where the ground falls away the track is a bridge, and can be walked on
	var body := StaticBody3D.new()
	add_child(body)
	var m := int(length / 3.0)
	for i in m:
		var d := (i + 0.5) * length / m
		var at := point(d)
		if at.y - Terrain.height_at(at.x, at.z) < 0.7:
			continue
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(3.2, 0.3, 3.3)
		cs.shape = bx
		body.add_child(cs)
		cs.global_transform = Transform3D(Basis.looking_at(way(d), Vector3.UP), at - Vector3.UP * 0.15)

func _place() -> void:
	var d := s
	for i in cars.size():
		if i > 0:
			d -= LONG[mini(i - 1, 1)]
		var a := point(d + 2.8)
		var b := point(d - 2.8)
		(cars[i] as Node3D).global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5 + Vector3.UP * 0.16)

func start() -> void:
	running = true
	_pause = 1.5
	Sfx.play_at("arena_horn", cars[0].global_position, 0.0, 1.6)

## Is he on it?
func aboard(who: Node3D) -> bool:
	for c in cars:
		var l: Vector3 = (c as Node3D).to_local(who.global_position)
		if absf(l.x) < 2.0 and absf(l.z) < 5.0 and l.y > 1.0 and l.y < 8.0:
			return true
	return false

func _physics_process(delta: float) -> void:
	if not running:
		return
	if _pause > 0.0:
		_pause -= delta
		v = 0.0
		if _pause <= 0.0:
			Sfx.play_at("arena_horn", cars[0].global_position, -4.0, 1.7)
		return
	var gap := 1e9
	if not stops.is_empty():
		gap = fposmod(float(stops[_next]) - s, length)
	v = move_toward(v, minf(top_speed, sqrt(gap * 3.0) + 0.25), delta * 3.5)
	if gap <= v * delta + 0.02:
		s = stops[_next]
		_pause = wait
		_place()
		stopped.emit(_next)
		_next = (_next + 1) % stops.size()
		return
	s = fposmod(s + v * delta, length)
	_place()
	_puff -= delta * v
	var loco: Node3D = cars[0]
	if _puff < 0.0:
		_puff = 5.0
		if loco.global_position.distance_to(get_viewport().get_camera_3d().global_position) < 90.0:
			FX.dust(loco.to_global(Vector3(0, 5.2, 3.1)), 3, 1.1, Color(0.9, 0.88, 0.86, 0.5), 1.2)
	# Out of the way!
	_hit -= delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	elif _hit <= 0.0 and v > 3.0:
		var l := loco.to_local(_player.global_position)
		if absf(l.x) < 1.9 and l.z > 3.0 and l.z < 6.4 and l.y > -1.5 and l.y < 2.4:
			_hit = 1.0
			var side := signf(l.x) if absf(l.x) > 0.2 else 1.0
			_player.take_damage(12.0, loco.global_position)
			_player.bounce(loco.global_basis.x * side * 11.0 + Vector3.UP * 9.0)
