class_name PipGun
extends Node3D
## Pip's blaster, and the rest of what he takes into a fight. It grows like Jax's weapons do (Mastery, "pip"): from every fight the two
## of them are in, and most from what he beats himself. The shops sell the rest: harder peas, a quicker trigger, a first aid pouch and
## poppers. All of it can be seen on him.

const REACH := 17.0
const PEA := Color(0.55, 1.0, 0.45)
const GOLD := Color(1.0, 0.85, 0.35)

var pip: Pip
var target: Node3D
var kick := 0.0                # recoil, 1 down to 0
var fired_up := 0.0            # seconds left of hitting harder, after a fist bump
var beaten := 0                # how many he has knocked out in this fight
var _cd := 0.6
var _left := 0                 # shots still to come in this volley
var _volley := 0
var _look_t := 0.0
var _patch_cd := 0.0
var _pop_cd := 4.0
var _seen_t := 0.0             # since he last had something to shoot at
var _muzzle: Node3D
var _drum: Node3D
var _crown: Node3D
var _pouch: Node3D
var _poppers: Node3D

func _ready() -> void:
	var g := Models.make("gun_pip")
	add_child(g)
	_drum = Models.part(g, "Drum")
	_crown = Models.part(g, "Crown")
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0, 0.034, 0.22)
	add_child(_muzzle)
	if pip.player == null:
		dress()
		return
	if not Game.flags.has("mx_pip"):
		# Somebody who has been playing for a while already gets a Pip who has been learning all along
		var known := 0
		for id in Mastery.WEAPONS:
			known += Mastery.weapon_xp(id)
		Game.flags["mx_pip"] = mini(int(known * Mastery.PIP_SHARE), Mastery.STEPS[4] - 1)
	Game.stats_changed.connect(dress)
	dress()

## Hangs the pouch and the poppers on his hips.
func belt(torso: Node3D) -> void:
	_pouch = Models.place(torso, "pip_pouch", Vector3(-0.120, -0.405, 0.0), 180.0, 1.1)
	_poppers = Models.place(torso, "pip_poppers", Vector3(0.122, -0.410, 0.005), 0.0, 1.0)
	for n in [_pouch, _poppers, _drum, _crown]:
		for m in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dress()

func dress() -> void:
	_drum.visible = Mastery.trick("pip")
	_crown.visible = Mastery.evolved("pip")
	_muzzle.position.z = 0.26 if _crown.visible else 0.22
	if _pouch:
		_pouch.visible = Game.upgrades.get("pip_patch", 0) > 0
		_poppers.visible = Game.upgrades.get("pip_pop", 0) > 0

static func damage() -> float:
	return Game.weapon_damage("pip", 5.0) * (1.0 + 0.25 * Mastery.rank("zapper"))

static func rest() -> float:
	return (1.3 if Mastery.trick("pip") else 0.95) * pow(0.85, Game.upgrades.get("pip_trigger", 0))

func is_fighting() -> bool:
	return target != null and is_instance_valid(target)

## 0 to 1: how nearly the first aid pouch is ready again.
func patch_ready() -> float:
	return 1.0 - clampf(_patch_cd / 45.0, 0.0, 1.0)

func think(delta: float) -> void:
	kick = move_toward(kick, 0.0, delta * 7.0)
	fired_up = maxf(0.0, fired_up - delta)
	_cd -= delta
	_patch_cd -= delta
	_pop_cd -= delta
	var jax := pip.player
	if jax.dead or not jax.controls_enabled:
		target = null
		return
	if target != null or jax._since_hurt < 4.0:
		_care()
	_look_t -= delta
	if target != null and not _good(target):
		target = null
		_look_t = minf(_look_t, 0.1)
	if _look_t <= 0.0:
		_look_t = 0.3
		target = _pick()
	if target == null:
		_seen_t += delta
		_left = 0
		if beaten > 0 and _seen_t > 1.2:
			pip.celebrate()
			beaten = 0
		return
	_seen_t = 0.0
	_pop()
	if _cd > 0.0 or not pip.is_aimed(aim_point(target)):
		return
	if _left <= 0:
		_left = 3 if Mastery.trick("pip") else 1
		_volley += 1
	_shoot(Mastery.evolved("pip") and _volley % 4 == 0 and _left == 3)
	_left -= 1
	_cd = 0.11 if _left > 0 else rest()

static func aim_point(n: Node3D) -> Vector3:
	if n.has_method("seeker_aim_point"):
		return n.seeker_aim_point()
	if n is Enemy:
		return n.global_position + Vector3.UP * float((n as Enemy).cfg["height"]) * 0.55
	var body = n.get("_body")
	return (body as Node3D).global_position if body is Node3D else n.global_position + Vector3.UP

func _good(n: Node3D) -> bool:
	if not is_instance_valid(n) or not n.is_inside_tree() or n.get("_dead") or n.get("burrowed") or not n.is_visible_in_tree():
		return false
	return n.global_position.distance_to(pip.global_position) < REACH + 5.0

## Anything that is already fighting, nearest first, and best of all whatever Jax is shooting at. Machines that Jax has to deal with
## himself (generators, locks, towers) he leaves alone.
func _pick() -> Node3D:
	var best := 1e9
	var who: Node3D = null
	for n in get_tree().get_nodes_in_group("damageable"):
		var n3 := n as Node3D
		if n3 == null or not _good(n3):
			continue
		if n3.is_in_group("enemy"):
			if not n3.get("active"):
				continue
		else:
			var boss: Node = n3 if n3.is_in_group("boss") else n3.get("boss")
			if boss == null or not is_instance_valid(boss) or not boss.get("active"):
				continue
			if n3.has_method("seeker_lockable") and not n3.seeker_lockable():
				continue
		var at := aim_point(n3)
		var d := at.distance_to(pip.global_position)
		var score := d + at.distance_to(pip.player.global_position) * 0.4
		var hit_at = n3.get("last_hit")
		if hit_at != null and Game.clock - float(hit_at) < 1.5:
			score -= 6.0
		if n3 == target:
			score -= 2.0
		if d < REACH and score < best and _clear(at, n3):
			best = score
			who = n3
	return who

func _clear(at: Vector3, n: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pip.global_position + Vector3.UP * 0.75, at, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or FX.damage_target(hit.collider) == n

func _shoot(big: bool) -> void:
	var from := _muzzle.global_position
	var at := aim_point(target)
	var speed := 46.0
	if target is CharacterBody3D:
		at += (target as CharacterBody3D).velocity * (from.distance_to(at) / speed) * 0.8
	var dir := (at - from).normalized()
	var power := damage() * (1.25 if fired_up > 0.0 else 1.0)
	var tint := GOLD if Mastery.evolved("pip") else PEA
	var p := Projectile.spawn(pip.player.get_parent(), from, dir * speed, power * (4.0 if big else 1.0), "pip_big" if big else "pip", "player", tint)
	p.life = 0.9
	if big:
		p.explode_radius = 2.4
	if not target.is_in_group("enemy"):
		p.at_bosses = true
		var boss = target.get("boss")
		if boss != null and is_instance_valid(boss) and boss.get("_body") is CollisionObject3D:
			p.exclude.append((boss.get("_body") as CollisionObject3D).get_rid())
	kick = 1.6 if big else 1.0
	FX.muzzle(_muzzle, tint, 0.2 if big else 0.12)
	Sfx.play_at("blaster", from, -5.0 if big else -10.0, 1.05 if big else 1.8)
	if not Game.flags.has("pip_first_shot"):
		Game.flags["pip_first_shot"] = true
		Game.say("Pip", "Yes, I've got one as well. It's small. So am I. Don't laugh.")

# ------------------------------------------------------------------ the pouch and the poppers
## Throws something in an arc, then calls `landed` with where it came down.
func _throw(id: String, from: Vector3, to: Callable, time: float, landed: Callable) -> void:
	var thing := Models.place(pip.player.get_parent(), id, from, 0.0, 0.9)
	thing.top_level = true
	thing.global_position = from
	var t := thing.create_tween()
	t.tween_method(func(k: float):
		var end: Vector3 = to.call()
		thing.global_position = from.lerp(end, k) + Vector3.UP * sin(k * PI) * 1.3
		thing.rotation = Vector3(k * 9.0, k * 4.0, 0), 0.0, 1.0, time)
	t.tween_callback(func():
		landed.call(thing.global_position)
		thing.queue_free())

## Badly hurt, Jax gets a patch thrown to him.
func _care() -> void:
	var r: int = Game.upgrades.get("pip_patch", 0)
	if r == 0 or _patch_cd > 0.0 or Game.health > Game.max_health * 0.35:
		return
	_patch_cd = 45.0
	var jax := pip.player
	Sfx.play_at("pip_chirp", pip.global_position, -4.0, 1.3)
	pip.quip("patch", 1.0)
	_throw("pip_pouch", pip.global_position + Vector3.UP * 0.8, func(): return jax.global_position + Vector3.UP * 1.1, 0.4, func(at: Vector3):
		if jax.dead:
			return
		Game.health = minf(Game.max_health, Game.health + Game.max_health * (0.15 + 0.1 * r))
		Game.stats_changed.emit()
		FX.ring(at, Color(0.5, 1.0, 0.6), 1.8, 0.4)
		FX.sparks(at, Color(0.6, 1.0, 0.7), 12, 3.0)
		Sfx.play_at("pick_health", at, -2.0, 1.1))

## Robots that crowd in get a popper: a bang and a flash that leaves them standing there for a moment.
func _pop() -> void:
	var r: int = Game.upgrades.get("pip_pop", 0)
	if r == 0 or _pop_cd > 0.0:
		return
	var foes := get_tree().get_nodes_in_group("enemy").filter(func(e): return e.active and _good(e) and e.frozen_t <= 0.0)
	var most := 1
	var at := Vector3.INF
	for e in foes:
		if e.global_position.distance_to(pip.global_position) > 13.0:
			continue
		var n := 0
		for f in foes:
			if f.global_position.distance_to(e.global_position) < 3.4:
				n += 1
		if e.global_position.distance_to(pip.player.global_position) < 4.5:
			n += 1
		if n > most:
			most = n
			at = e.global_position
	if at == Vector3.INF:
		return
	_pop_cd = 18.0 - r * 2.0
	Sfx.play_at("pip_chirp", pip.global_position, -6.0, 0.8)
	_throw("pip_poppers", pip.global_position + Vector3.UP * 0.8, func(): return at + Vector3.UP * 0.4, 0.45, func(bang: Vector3):
		FX.flash(bang, Color(0.8, 1.0, 0.7), 1.6, 0.16)
		FX.ring(bang, PEA, 3.4, 0.35)
		FX.sparks(bang, PEA, 18, 6.0)
		Sfx.play_at("exp_small", bang, -6.0, 1.5)
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(bang) < 3.6:
				e.uplink_jam(0.9 + 0.4 * r, bang))
