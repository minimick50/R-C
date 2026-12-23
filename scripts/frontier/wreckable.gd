class_name Wreckable
extends StaticBody3D
## A machine that can be smashed: a saw rig, a pump, a jammer. It keeps its own model, shows how much is left of it, and comes
## apart into its own pieces.

signal wrecked(what: Wreckable)

var hp := 160.0
var max_hp := 160.0
var broken := false
var tall := 3.0
var hit_radius := 1.6
var model: Node3D
var spins: Array = []            # [part, axis, turns a second]
var _label: Label3D
var _bar: MeshInstance3D

static func make(parent: Node3D, id: String, pos: Vector3, yaw: float, title: String, health: float, size: Vector3, opts := {}) -> Wreckable:
	var m := Wreckable.new()
	m.max_hp = health
	m.hp = health
	m.tall = size.y
	m.hit_radius = maxf(size.x, size.z) * 0.5
	m.collision_layer = 1 | 8
	m.collision_mask = 0
	parent.add_child(m)
	m.global_position = pos
	m.rotation_degrees.y = yaw
	m.add_to_group("damageable")
	m.model = Models.place(m, id, Vector3.ZERO, 0.0, opts.get("scale", 1.0), opts.get("palette", {}))
	Build.collider_box(m, size, Vector3(0, size.y * 0.5, float(opts.get("fore", 0.0))))
	for k in opts.get("spin", []):
		m.spins.append([m.model.find_child(k[0], true, false), k[1], k[2]])
	m._label = Build.label(m, title, Vector3(0, size.y + 1.3, 0), Color(1.0, 0.75, 0.3), 36)
	m._bar = Build.box(m, Vector3(1.6, 0.12, 0.05), Build.glow(Color(1.0, 0.45, 0.25), 1.6), Vector3(0, size.y + 0.85, 0))
	m._bar.visible = false
	return m

func seeker_lockable() -> bool:
	return not broken

func seeker_aim_point() -> Vector3:
	return global_position + Vector3.UP * tall * 0.6

func _process(delta: float) -> void:
	if broken:
		return
	for s in spins:
		if s[0]:
			(s[0] as Node3D).rotate_object_local(s[1], delta * TAU * float(s[2]))
	if _bar.visible:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_bar.look_at(cam.global_position, Vector3.UP)
			_bar.scale = Vector3(maxf(hp / max_hp, 0.02), 1, 1)

func take_damage(amount: float, from: Vector3, _kind := "") -> void:
	if broken:
		return
	hp -= amount
	_bar.visible = true
	get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * (tall + 0.6), amount, false)
	Sfx.play_at("clang", global_position, -6.0, 1.1)
	FX.sparks(global_position + Vector3.UP * tall * 0.6 + (from - global_position).normalized() * hit_radius, Color(1.0, 0.8, 0.4), 5, 4.0)
	if hp <= 0.0:
		var at := global_position + Vector3.UP * tall * 0.5
		FX.explosion(at, 4.0)
		FX.debris(at, Color(0.9, 0.68, 0.15), 14, 9.0, 0.3)
		FX.shake_near(global_position, 0.5)
		Wreck.burst(get_parent(), model, global_position - from, 7.0)
		gone()
		wrecked.emit(self)

## Broken for good: nothing left but the scorch.
func gone() -> void:
	broken = true
	hp = 0.0
	visible = false
	remove_from_group("damageable")
	collision_layer = 0
