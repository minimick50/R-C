class_name GolfBall
extends RigidBody3D
## A golf ball the size of a cannonball. Hit it with anything: it goes the way it was hit. The hammer drives, a shot putts. If it
## leaves the course it comes back to where it last lay still.

signal struck
signal holed

const R := 0.42

var hit_radius := 0.8
var cup := Vector3.ZERO
var tee := Vector3.ZERO
var strokes := 0
var done := false
var lie := Vector3.ZERO
var on_course := Callable()      # is this place on the course?
var _quiet := 0.0
var _out := 0.0
var _still := 0.0
var _arrow: Node3D

static func make(parent: Node3D, pos: Vector3, p_cup: Vector3, tint := Color(0.97, 0.96, 0.92)) -> GolfBall:
	var b := GolfBall.new()
	b.cup = p_cup
	b.tee = pos
	b.lie = pos
	b.collision_layer = 8
	b.collision_mask = 1 | 16
	b.continuous_cd = true
	b.mass = 1.0
	b.linear_damp = 0.42
	b.angular_damp = 0.6
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.55
	pm.friction = 0.35
	b.physics_material_override = pm
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("damageable")
	b.add_to_group("golf_ball")
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = R
	cs.shape = s
	b.add_child(cs)
	var m := Build.sphere(b, R, Build.mat(tint, 0.35), Vector3.ZERO, Vector3.ONE, 20)
	m.name = "Shell"
	# Dimples, so that it can be seen to roll
	for k in 26:
		var y := 1.0 - 2.0 * (k + 0.5) / 26.0
		var a := k * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		Build.sphere(b, 0.075, Build.mat(tint.darkened(0.22), 0.6), d * (R - 0.035), Vector3.ONE, 6)
	var ring := Node3D.new()
	ring.top_level = true
	b.add_child(ring)
	Build.torus(ring, 0.62, 0.74, Build.glow(Color(1.0, 0.9, 0.4), 2.2), Vector3.ZERO)
	b._arrow = ring
	return b

func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if done or _quiet > 0.0:
		return
	_quiet = 0.3
	var d := (global_position - from) * Vector3(1, 0, 1)
	if d.length() < 0.05:
		d = Vector3.FORWARD
	var power := 15.5 if kind.begins_with("hammer") else clampf(4.5 + amount * 0.18, 5.0, 10.0)
	sleeping = false
	linear_velocity = d.normalized() * power + Vector3.UP * (0.6 if kind.begins_with("hammer") else 0.0)
	angular_velocity = Vector3.UP.cross(d.normalized()) * power / R
	strokes += 1
	Sfx.play_at("land_hard" if power > 12.0 else "imp_robot", global_position, 0.0, 1.5)
	FX.ring(global_position, Color(1.0, 0.95, 0.7), 1.6, 0.25)
	struck.emit()

func seeker_lockable() -> bool:
	return false

func rest() -> bool:
	return linear_velocity.length() < 0.25

func put_back(at: Vector3) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_position = at + Vector3.UP * 0.1
	reset_physics_interpolation()
	_out = 0.0

func _physics_process(delta: float) -> void:
	_quiet -= delta
	if done:
		return
	var v := linear_velocity.length()
	linear_damp = 0.42 if v > 2.5 else lerpf(2.6, 0.42, v / 2.5)
	_arrow.global_position = global_position - Vector3.UP * (R - 0.06)
	_arrow.visible = v < 0.4
	var d := cup - global_position
	var near := Vector2(d.x, d.z).length()
	if near < 0.62 and absf(d.y) < 1.2 and v < 12.0:
		_sink()
		return
	if near < 2.2 and absf(d.y) < 1.2 and v < 4.0:
		# The last stretch falls towards the hole
		linear_velocity += Vector3(d.x, 0, d.z).normalized() * delta * 3.2
	if on_course.is_valid() and not on_course.call(global_position):
		_out += delta
		if _out > 1.4:
			FX.dust(global_position, 6, 0.6)
			put_back(lie)
			Sfx.play_at("pip_chirp", lie, -2.0, 0.7)
			Game.notify.emit("Off the green. Back to where it lay.", Color(1.0, 0.85, 0.5))
	else:
		_out = 0.0
		_still = _still + delta if v < 0.3 else 0.0
		if _still > 0.4:
			lie = global_position

func _sink() -> void:
	done = true
	freeze = true
	_arrow.visible = false
	remove_from_group("damageable")
	var t := create_tween()
	t.tween_property(self, "global_position", cup + Vector3.UP * 0.05, 0.1)
	t.tween_property(self, "global_position", cup - Vector3.UP * 0.7, 0.25)
	Sfx.play_at("crystal", cup, 2.0, 0.8)
	FX.ring(cup + Vector3.UP * 0.2, Color(1.0, 0.9, 0.4), 4.0, 0.5)
	FX.flash(cup + Vector3.UP * 0.6, Color(1.0, 0.9, 0.5), 2.0, 0.3)
	holed.emit()
