class_name FloatField
extends Node3D
## A column of weak gravity: inside it Jax jumps higher, falls slower and hangs about. Motes drift up it so that it can be seen.

var radius := 9.0
var height := 34.0
var heft := 0.42                 # how much of his weight it leaves him
var active := true
var _player: Player
var _glow: MeshInstance3D
var _motes: CPUParticles3D

static func make(parent: Node3D, pos: Vector3, r: float, h: float, on := true) -> FloatField:
	var f := FloatField.new()
	f.radius = r
	f.height = h
	parent.add_child(f)
	f.global_position = pos
	var air := ShaderMaterial.new()
	air.shader = preload("res://shaders/column.gdshader")
	air.set_shader_parameter("height", h)
	var tube := CylinderMesh.new()
	tube.top_radius = r
	tube.bottom_radius = r
	tube.height = h
	tube.radial_segments = 40
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	tube.material = air
	f._glow = MeshInstance3D.new()
	f._glow.mesh = tube
	f._glow.position.y = h * 0.5
	f.add_child(f._glow)
	f._glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := Build.torus(f, r - 0.2, r, Build.glow(Color(0.75, 0.55, 1.0), 2.4), Vector3(0, 0.15, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := CPUParticles3D.new()
	m.amount = int(clampf(r * 7.0, 20, 110))
	m.lifetime = 6.0
	m.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = r
	m.emission_ring_inner_radius = 0.0
	m.emission_ring_height = h * 0.6
	m.direction = Vector3.UP
	m.spread = 4.0
	m.gravity = Vector3.ZERO
	m.initial_velocity_min = 1.2
	m.initial_velocity_max = 3.0
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	m.mesh = q
	m.material_override = FX.sprite("glow", Color(0.8, 0.65, 1.0), 1.6)
	m.position.y = h * 0.35
	f.add_child(m)
	f._motes = m
	f.set_active(on)
	return f

func set_active(on: bool) -> void:
	active = on
	visible = on
	_motes.emitting = on

func _physics_process(_delta: float) -> void:
	if not active:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var d := _player.global_position - global_position
	if d.y < -1.0 or d.y > height or Vector2(d.x, d.z).length() > radius or _player.is_on_floor() or _player.slamming:
		return
	_player.weight = minf(_player.weight, heft)
