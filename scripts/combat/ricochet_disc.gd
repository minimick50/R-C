class_name RicochetDisc
extends Node3D
## The Ricochet Disc: a Wayfarer throwing-blade of Builder starglass. Thrown, it flies straight until it
## strikes something, then seeks the next target in reach and the next, up to its hit limit, before it
## curves home to Jax's hand. Every strike is "disc" damage. Builder chime-locks and the Board's
## Auditor drones only answer to a disc chain: all their pieces struck in one throw. The disc prefers
## those ("disc_priority" group) over anything else in reach. It bounces off walls once.

signal returned

const SPEED := 34.0
const RETURN_SPEED := 42.0
const CHAIN_RANGE := 16.0
const ASSIST_DEG := 7.0

var owner_player: Node3D
var damage := 26.0
var max_hits := 3
var velocity := Vector3.ZERO
var exclude: Array[RID] = []
var hits := 0
var _struck: Array = []
var _target: Node3D
var _returning := false
var _life := 0.0
var _wall_bounces := 0
var _spin: Node3D
var _trail_t := 0.0

static func throw(parent: Node, from: Vector3, dir: Vector3, thrower: Node3D, p_exclude: Array[RID], rank: int) -> RicochetDisc:
	var d := RicochetDisc.new()
	d.owner_player = thrower
	d.velocity = dir.normalized() * SPEED
	d.exclude = p_exclude
	d.max_hits = 3 + rank + (4 if Mastery.evolved("disc") else 2 if Mastery.trick("disc") else 0)
	d.damage = Game.weapon_damage("disc", 26.0)
	parent.add_child(d)
	d.global_position = from
	d._target = d._assist_target(from, dir.normalized())
	return d

func _assist_target(from: Vector3, dir: Vector3) -> Node3D:
	## Aim assist: a target close to the crosshair is locked on, so the disc curves to meet it.
	var best: Node3D = null
	var best_score := INF
	for e in get_tree().get_nodes_in_group("damageable"):
		var n3 := e as Node3D
		if n3 == null or n3 == owner_player or n3 is Player:
			continue
		if not n3.is_visible_in_tree() and not n3.get("forwarder"):
			continue
		if n3.get("disc_ignore"):
			continue
		var to := _aim_point(n3) - from
		var dist := to.length()
		if dist < 1.0 or dist > 48.0:
			continue
		var ang := rad_to_deg(dir.angle_to(to / dist))
		if ang > ASSIST_DEG:
			continue
		var score := ang - (3.0 if n3.is_in_group("disc_priority") else 0.0)
		if score < best_score and _clear_line(from, _aim_point(n3)):
			best = n3
			best_score = score
	return best

func _ready() -> void:
	_spin = Node3D.new()
	add_child(_spin)
	Build.cyl(_spin, 0.42, 0.06, Build.glow(Color(0.55, 0.95, 0.85, 0.9), 2.4), Vector3.ZERO, Vector3.ZERO, -1.0, 16)
	Build.torus(_spin, 0.38, 0.48, Build.mat(Color(0.82, 0.6, 0.3), 0.3, 0.85), Vector3.ZERO)
	for k in 3:
		var a := k * TAU / 3.0
		Build.box(_spin, Vector3(0.22, 0.05, 0.1), Build.mat(Color(0.9, 0.88, 0.82), 0.3, 0.6), Vector3(cos(a) * 0.5, 0, sin(a) * 0.5),
			Vector3(0, -rad_to_deg(a), 0))
	Build.light(self, Vector3.ZERO, Color(0.5, 1.0, 0.85), 1.4, 5.0)

func _physics_process(delta: float) -> void:
	_life += delta
	_spin.rotation.y += delta * 28.0
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = 0.04
		FX.flash(global_position, Color(0.5, 1.0, 0.85), 0.16, 0.12)
	if _life > 5.0 or owner_player == null or not is_instance_valid(owner_player):
		_finish()
		return
	if _returning:
		var home := owner_player.global_position + Vector3(0, 1.3, 0)
		var to := home - global_position
		if to.length() < 1.3:
			_finish()
			return
		velocity = velocity.lerp(to.normalized() * RETURN_SPEED, clampf(delta * 8.0, 0.0, 1.0))
		global_position += velocity * delta
		return
	if _target != null:
		if not is_instance_valid(_target) or not _target.is_inside_tree() or not _target.is_in_group("damageable"):
			_target = null
			_next_or_return()
			if _returning:
				return
		else:
			var to_t := _aim_point(_target) - global_position
			velocity = to_t.normalized() * SPEED
	var step := velocity * delta
	# Close passes count as strikes: chimes and drones are small and the disc is quick
	var near := _touching(step.length())
	if near != null:
		_strike(near)
		return
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step * 1.2)
	q.exclude = exclude
	q.collision_mask = 1 | 4 | 8
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		var t := FX.damage_target(hit.collider)
		if (t != null and (t in _struck or t == owner_player)) or (hits > 0 and hit.collider.is_in_group("disc_pass")) or (t != null and _target != null and t != _target):
			exclude.append(hit.rid)
			global_position += step
			return
		if t != null and t is Node3D:
			global_position = hit.position
			_strike(t as Node3D)
			return
		_wall_bounces += 1
		FX.sparks(hit.position, Color(0.6, 1.0, 0.85), 6, 4.0)
		Sfx.play_at("clang", hit.position, -8.0, 1.8)
		if _wall_bounces > 1 or hits > 0 or t != null:
			_returning = true
			return
		velocity = velocity.bounce(hit.normal)
		global_position = hit.position + hit.normal * 0.3
		return
	global_position += step
	if _life > 1.1 and _target == null:
		_returning = true

func _aim_point(n: Node3D) -> Vector3:
	if n.has_method("seeker_aim_point"):
		return n.seeker_aim_point()
	if n is Enemy:
		var e := n as Enemy
		return e.global_position + Vector3.UP * float(e.cfg.get("height", 1.4)) * 0.55
	return n.global_position

func _hit_radius(n: Node3D) -> float:
	var hr = n.get("hit_radius")
	return float(hr) if hr != null else 0.6

func _touching(reach: float) -> Node3D:
	var p := global_position
	for e in get_tree().get_nodes_in_group("damageable"):
		var n3 := e as Node3D
		if n3 == null or n3 == owner_player or n3 is Player or n3 in _struck:
			continue
		if _target != null and n3 != _target:
			continue
		if not n3.is_visible_in_tree() and not n3.get("forwarder"):
			continue
		if _aim_point(n3).distance_to(p) < _hit_radius(n3) + 0.5 + reach * 0.5:
			return n3
	return null

func _strike(t: Node3D) -> void:
	_struck.append(t)
	hits += 1
	var at := _aim_point(t)
	if t.has_method("take_damage"):
		t.take_damage(damage, global_position, "disc")
	FX.sparks(at, Color(0.6, 1.0, 0.85), 10, 5.0)
	FX.flash(at, Color(0.6, 1.0, 0.9), 0.6, 0.12)
	Sfx.play_at("crystal", at, -6.0, 1.5 + hits * 0.12)
	if hits >= max_hits:
		_returning = true
		return
	_next_or_return()

func _next_or_return() -> void:
	var p := global_position
	var best: Node3D = null
	var best_d := CHAIN_RANGE
	var best_pri := false
	for e in get_tree().get_nodes_in_group("damageable"):
		var n3 := e as Node3D
		if n3 == null or n3 == owner_player or n3 is Player or n3 in _struck:
			continue
		if not n3.is_visible_in_tree() and not n3.get("forwarder"):
			continue
		if n3.get("disc_ignore"):
			continue
		var pri := n3.is_in_group("disc_priority")
		var d := _aim_point(n3).distance_to(p)
		if d > CHAIN_RANGE:
			continue
		if best_pri and not pri:
			continue
		if (pri and not best_pri) or d < best_d:
			if not _clear_line(p, _aim_point(n3)):
				continue
			best = n3
			best_d = d
			best_pri = pri
	_target = best
	if best == null:
		_returning = true

func _clear_line(a: Vector3, b: Vector3) -> bool:
	var skip: Array[RID] = exclude.duplicate()
	for k in 4:
		var q := PhysicsRayQueryParameters3D.create(a, b)
		q.exclude = skip
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return true
		if not hit.collider.is_in_group("disc_pass"):
			return false
		skip.append(hit.rid)
	return false

func _finish() -> void:
	returned.emit()
	queue_free()
