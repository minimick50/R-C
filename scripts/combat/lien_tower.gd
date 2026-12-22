class_name LienTower
extends Node3D
## A Krell Board lien tower: an armoured auto-turret that guards repossessed ground and powers the
## Receiver's lien fields. Weapons only scratch its plating. Pip's Uplink hacks it: once hacked it
## stops shooting at Jax, turns its eye teal, and fires on any Board robot that comes near.

signal hacked(tower: LienTower)

const RANGE := 30.0

var label_text := "LIEN TOWER"
var is_hacked := false
var _head: Node3D
var _eye: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D
var _fire_cd := 1.5
var _hint_t := 0.0
var _t := 0.0
var _body: StaticBody3D
var _player: Player

class Plating extends StaticBody3D:
	## The tower's armour. Shots spark off it and Pip suggests the Uplink.
	var tower: LienTower
	func take_damage(_amount: float, from: Vector3, _kind := "") -> void:
		tower._armour_hit(from)

func _ready() -> void:
	add_to_group("hackable")
	var dark := Build.mat(Color(0.2, 0.21, 0.24), 0.4, 0.8)
	var krell := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)
	_body = Plating.new()
	_body.tower = self
	_body.collision_layer = 1 | 8
	_body.collision_mask = 0
	add_child(_body)
	_body.add_to_group("damageable")
	Build.cyl(self, 1.6, 0.6, dark, Vector3(0, 0.3, 0), Vector3.ZERO, 1.4, 8)
	Build.cyl(self, 0.7, 6.0, dark, Vector3(0, 3.6, 0), Vector3.ZERO, 0.5, 8)
	for k in 3:
		var a := k * TAU / 3.0
		Build.box(self, Vector3(0.3, 4.0, 0.9), krell, Vector3(cos(a) * 0.75, 2.2, sin(a) * 0.75), Vector3(0, -rad_to_deg(a), 8))
	Build.torus(self, 0.8, 1.0, krell, Vector3(0, 5.2, 0))
	_head = Build.pivot(self, Vector3(0, 7.0, 0))
	Build.box(_head, Vector3(1.8, 1.2, 1.8), dark, Vector3.ZERO)
	Build.box(_head, Vector3(1.85, 0.2, 1.85), krell, Vector3(0, 0.5, 0))
	for side in [-1, 1]:
		Build.cyl(_head, 0.14, 1.6, dark, Vector3(0.4 * side, -0.1, 1.4), Vector3(90, 0, 0), -1.0, 8)
	_eye = Build.box(_head, Vector3(1.0, 0.3, 0.1), Build.glow(Color(1.0, 0.3, 0.2), 3.5), Vector3(0, 0.15, 0.92))
	_eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var port := Build.torus(_head, 0.22, 0.32, Build.glow(Color(1.0, 0.6, 0.25), 2.5), Vector3(0, 0, -0.95), Vector3(90, 0, 0))
	port.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = Build.light(self, Vector3(0, 7.4, 0), Color(1.0, 0.35, 0.2), 1.6, 9.0)
	Build.collider_cyl(_body, 1.2, 7.8, Vector3(0, 3.9, 0))
	_label = Build.label(self, label_text, Vector3(0, 9.2, 0), Color(1.0, 0.75, 0.3), 44)

func hack_enabled() -> bool:
	return not is_hacked

func hack_point() -> Vector3:
	return _head.global_position

func hack_time() -> float:
	return 1.6

func hack_done(_by: Node3D) -> void:
	if is_hacked:
		return
	set_hacked(true)
	FX.flash(_head.global_position, Color(0.4, 1.0, 0.85), 3.0, 0.4)
	FX.ring(global_position + Vector3.UP * 0.2, Color(0.4, 1.0, 0.85), 8.0, 0.6)
	Sfx.play_at("shield", global_position, 0.0, 1.3)
	hacked.emit(self)

func set_hacked(on: bool) -> void:
	is_hacked = on
	if on:
		remove_from_group("hackable")
		_eye.material_override = Build.glow(Color(0.4, 1.0, 0.85), 3.5)
		_light.light_color = Color(0.4, 1.0, 0.85)
		_label.text = "LIEN TOWER  (OURS)"
		_label.modulate = Color(0.6, 1.0, 0.9)

func _armour_hit(from: Vector3) -> void:
	var at := _head.global_position
	FX.sparks(at + (from - at).normalized() * 1.0, Color(1.0, 0.85, 0.4), 4, 3.0)
	Sfx.play_at("clang", at, -10.0, 1.4)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.2, 0.0, false)
	if _hint_t <= 0.0 and not is_hacked:
		_hint_t = 9.0
		Game.say("Pip", "That's lien plating - bullets won't touch it. Point me at it and press H. I'll have a word with its software." if Game.flags.has("uplink") else "Armoured. Shooting it is a waste of bolts.")

func _process(delta: float) -> void:
	_t += delta
	_hint_t -= delta
	_fire_cd -= delta
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	var target: Node3D = null
	var aim := Vector3.ZERO
	if is_hacked:
		var best := RANGE
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Enemy
			if en == null or en._dead or en.burrowed:
				continue
			var d := en.global_position.distance_to(global_position)
			if d < best:
				best = d
				target = en
				aim = en.global_position + Vector3.UP * float(en.cfg.get("height", 1.4)) * 0.6
	elif not _player.dead and _player.global_position.distance_to(global_position) < RANGE:
		target = _player
		aim = _player.global_position + Vector3.UP * 1.1
	if target == null:
		_head.rotation.y += delta * 0.4
		return
	var to := aim - _head.global_position
	_head.rotation.y = lerp_angle(_head.rotation.y, atan2(to.x, to.z), clampf(delta * 4.0, 0.0, 1.0))
	if _fire_cd > 0.0:
		return
	if not _clear(_head.global_position, aim):
		_fire_cd = 0.4
		return
	_fire_cd = 0.7 if is_hacked else 1.5
	var from := _head.global_position + _head.global_basis * Vector3(0, -0.1, 1.9)
	var dir := (aim - from).normalized()
	if not is_hacked:
		dir = (aim + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.25 - from).normalized()
	var p := Projectile.spawn(get_parent(), from, dir * 34.0, 16.0 * Game.toughness() if is_hacked else 8.0, "plasma", "player" if is_hacked else "enemy", Color(0.4, 1.0, 0.85) if is_hacked else Color(1.0, 0.4, 0.25))
	p.exclude = [_body.get_rid()]
	FX.flash(from, Color(0.4, 1.0, 0.85) if is_hacked else Color(1.0, 0.4, 0.25), 0.5, 0.08)
	Sfx.play_at("blaster", from, -4.0, 0.8)

func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.exclude = [_body.get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(b) < 1.5
