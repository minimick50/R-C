class_name SteamJet
extends Node3D
## A burst pipe under a walkway: hisses, blows, stops. `flame` for the worlds where it is not steam that comes out.

var on_for := 1.1
var off_for := 1.6
var phase := 0.0
var damage := 9.0
var _t := 0.0
var _puff: CPUParticles3D
var _hint: CPUParticles3D
var _lamp: MeshInstance3D
var _player: Player
var _was := false

static func make(parent: Node3D, pos: Vector3, p_on: float, p_off: float, p_phase: float, tint := Color(0.92, 0.95, 1.0)) -> SteamJet:
	var j := SteamJet.new()
	j.on_for = p_on
	j.off_for = p_off
	j.phase = p_phase
	j.position = pos
	parent.add_child(j)
	Build.cyl(j, 0.62, 0.1, Build.mat(Color(0.2, 0.2, 0.23), 0.5, 0.7, 0.0, "grate"), Vector3(0, 0.03, 0), Vector3.ZERO, -1.0, 18)
	Build.torus(j, 0.58, 0.72, Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85), Vector3(0, 0.06, 0))
	j._lamp = Build.torus(j, 0.74, 0.82, Build.glow(Color(1.0, 0.35, 0.15), 2.6), Vector3(0, 0.04, 0))
	j._puff = _steam(j, 46, 0.55, 8.5, 0.95, Color(tint.r, tint.g, tint.b, 0.55))
	j._hint = _steam(j, 7, 0.4, 2.4, 0.35, Color(tint.r, tint.g, tint.b, 0.35))
	return j

static func _steam(parent: Node3D, amount: int, life: float, speed: float, size: float, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3.UP
	p.spread = 7.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.8
	p.initial_velocity_max = speed * 1.15
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	p.mesh = q
	var m := FX.sprite("puff", Color.WHITE, 1.0).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	p.material_override = m
	parent.add_child(p)
	return p

func blowing() -> bool:
	return fposmod(_t + phase * (on_for + off_for), on_for + off_for) < on_for

## Seconds until it stops, or until it next starts.
func left() -> float:
	var t := fposmod(_t + phase * (on_for + off_for), on_for + off_for)
	return on_for - t if t < on_for else on_for + off_for - t

func _physics_process(delta: float) -> void:
	_t += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var on := blowing()
	_puff.emitting = on
	_hint.emitting = not on and left() < 0.55
	_lamp.visible = on or left() < 0.55
	if on and not _was and _player.global_position.distance_to(global_position) < 22.0:
		Sfx.play_at("gust", global_position, -9.0, 1.5)
	_was = on
	if on:
		var q := to_local(_player.global_position)
		if Vector2(q.x, q.z).length() < 0.95 and q.y > -0.4 and q.y < 3.6:
			_player.take_damage(damage, global_position)
