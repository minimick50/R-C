class_name Receiver
extends Node3D
## The Receiver: the Krell Board's bankruptcy machine. When the Board went insolvent, its receivership
## protocol woke up on its own and began repossessing every asset the Board had ever written down.
## Verdance was the Board's first claim, so it came here first: a strongroom the size of a house on
## six legs, with a vault door for a face and claws to take things with. It speaks politely and never stops.
## Its core sits in the vault, behind a round door, and a firewall dome sits over all of it. Two data ports hang on its flanks: Pip's Uplink hacks a port
## open, and it stays open for a while. With both ports open the firewall drops, the walker kneels, the
## vault swings open and the core can be hurt for a few seconds.
## Phase 1: "final notice" missile strikes (red circles; get out) and stomp shockwaves (jump them).
## Phase 2 (two thirds health): repossession drones, and the repo sweep, a floor beam that goes all the
## way round (jump it). Phase 3 (one third): everything faster, double shockwaves, shorter port windows.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const MAX_HP := 4200.0
const EXPOSED_TIME := 8.0
const STAND_H := 6.5
const KNEEL_H := 2.6
const CORE_AT := Vector3(0, -0.1, 4.2)      # in the vault, just behind its door

var display_name := "THE RECEIVER"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "FIREWALL  -  get Pip (H) into both data ports"
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 32.0
var floor_y := 0.0
var exposed := false

var _player: Player
var _rig: Node3D
var _hull: Node3D
var _legs: Stride
var _claws: Array = []         # [arm, its jaw, which side]
var _eye: MeshInstance3D
var _core: MeshInstance3D
var _core_light: OmniLight3D
var _firewall: MeshInstance3D
var _pods: Array[Node3D] = []
var _body: StaticBody3D
var _front: StaticBody3D
var _door: Node3D
var _swing: Tween
var _core_target: Node3D
var _ports: Array = []
var _anim := 0.0
var _state := "idle"
var _state_t := 0.0
var _attack_i := 0
var _exposed_t := 0.0
var _dead := false
var _hint_t := 0.0
var _walk_a := 0.0
var _height := STAND_H
var _beams: Array = []
var _beam_pivot: Node3D
var _beam_hit := false
var _waves: Array = []         # [mesh, radius, hit]

class CoreTarget extends Node3D:
	## The core inside the firewall: hits pass to the Receiver, which ignores them unless it's open.
	var boss: Receiver
	var hit_radius := 2.6
	var forwarder := true
	func take_damage(amount: float, from: Vector3, kind := "") -> void:
		boss.take_damage(amount, from, kind)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead
	func seeker_aim_point() -> Vector3:
		return global_position

class Port extends Node3D:
	## One data port on the Receiver's flank. Pip hacks it open; it relocks after a while.
	var boss: Receiver
	var open := false
	var open_t := 0.0
	var lamp: MeshInstance3D
	var ring: MeshInstance3D
	func hack_enabled() -> bool:
		return not open and boss.active and not boss.exposed and not boss._dead
	func hack_point() -> Vector3:
		return global_position
	func hack_time() -> float:
		return 1.3
	func hack_done(_by: Node3D) -> void:
		boss._port_opened(self)

func _ready() -> void:
	add_to_group("boss")
	_build()

func _home() -> Vector3:
	return arena_center + Vector3(0, 0, -(arena_radius - 14.0))

func _build() -> void:
	var red := Build.glow(Color(1.0, 0.3, 0.2), 3.0)
	_rig = Node3D.new()
	add_child(_rig)
	var h := _home()
	_rig.global_position = Vector3(h.x, floor_y, h.z)
	_hull = Build.pivot(_rig, Vector3(0, STAND_H, 0))
	# The strongroom, a sensor head and two missile pods
	Models.skin(_hull, "boss_receiver", "hull")
	var head := Build.pivot(_hull, Vector3(0, 2.75, 3.0))
	Models.skin(head, "boss_receiver", "head")
	_eye = Build.box(head, Vector3(2.2, 0.45, 0.12), red, Vector3(0, 0.1, 1.22))
	_eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.label(_hull, "KRELL BOARD  -  OFFICE OF THE RECEIVER", Vector3(0, 4.3, 0), Color(1.0, 0.8, 0.3), 56)
	for side in [-1, 1]:
		var pod := Build.pivot(_hull, Vector3(2.6 * side, 2.0, -1.8))
		Models.skin(pod, "boss_receiver", "pod_r" if side > 0 else "pod_l")
		_pods.append(pod)
	_legs = Stride.new()
	_legs.hull = _hull
	_legs.upper = 3.6
	_legs.lower = 7.0
	_legs.ankle = 0.4
	_legs.reach = 1.3
	_legs.lift = 1.3
	_legs.pace = 0.34
	_legs.floor_y = floor_y
	_legs.slump = Vector3(1.4, 0, 0)
	_rig.add_child(_legs)
	# The gap in the middle is for the data ports. The order is the one they step in: never two neighbours at once
	for q in [[1.0, 3.4, 6.6], [-1.0, 1.6, 2.7], [1.0, -2.9, -5.8], [-1.0, 3.4, 6.6], [1.0, 1.6, 2.7], [-1.0, -2.9, -5.8]]:
		_legs.add_leg("boss_receiver", "r", Vector3(3.9 * q[0], -0.6, q[1]), Vector3(7.7 * q[0], 0, q[2]), Vector3(q[0], 1.5, 0))
	_legs.settle()
	_legs.landed.connect(_footfall)
	for side in [-1.0, 1.0]:
		var arm := Build.pivot(_hull, Vector3(2.9 * side, -0.75, 4.4))
		Models.skin(arm, "boss_receiver", "arm_r" if side > 0.0 else "arm_l")
		var jaw := Build.pivot(arm, Vector3(0.1 * side, 0.12, 3.05))
		Models.skin(jaw, "boss_receiver", "jaw_r" if side > 0.0 else "jaw_l")
		_claws.append([arm, jaw, side])
	# The core, behind the vault door
	_door = Build.pivot(_hull, Vector3(-1.75, -0.1, 5.2))
	Models.skin(_door, "boss_receiver", "door")
	_core = Build.sphere(_hull, 1.2, Build.glow(Color(1.0, 0.5, 0.2), 1.2), CORE_AT, Vector3.ONE, 24)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_light = Build.light(_hull, Vector3(0, -2.6, -0.6), Color(1.0, 0.5, 0.2), 1.0, 14.0)
	_firewall = Ward.bubble(_hull, 6.4, Color(1.0, 0.42, 0.18), Vector3(0, -0.4, 0.3), Vector3(1, 0.75, 1.05), 1.2)
	# Two data ports on the flanks, just outside the firewall, low enough to see from the floor
	for side in [-1, 1]:
		var p := Port.new()
		p.boss = self
		_hull.add_child(p)
		p.position = Vector3(6.6 * side, -1.6, -0.5)
		Models.skin(p, "boss_receiver", "port_r" if side > 0 else "port_l")
		p.ring = Build.torus(p, 0.42, 0.56, Build.glow(Color(1.0, 0.6, 0.25), 3.0), Vector3(0.12 * side, 0, 0), Vector3(0, 0, 90))
		p.ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.lamp = Build.sphere(p, 0.26, Build.glow(Color(1.0, 0.3, 0.2), 3.0), Vector3(0.15 * side, 0, 0), Vector3.ONE, 8)
		p.lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_to_group("hackable")
		_ports.append(p)
	_body = StaticBody3D.new()
	_body.collision_layer = 8
	_body.collision_mask = 0
	_hull.add_child(_body)
	Build.collider_box(_body, Vector3(7.0, 3.0, 7.0), Vector3(0, 0.3, -0.7))
	_front = StaticBody3D.new()                 # out of the way while the door is open
	_front.collision_layer = 8
	_front.collision_mask = 0
	_hull.add_child(_front)
	Build.collider_box(_front, Vector3(7.0, 3.0, 3.0), Vector3(0, 0.3, 4.3))
	_core_target = CoreTarget.new()
	_core_target.boss = self
	_hull.add_child(_core_target)
	_core_target.position = CORE_AT
	_core_target.add_to_group("damageable")
	_beam_pivot = Node3D.new()
	add_child(_beam_pivot)

func body_position() -> Vector3:
	return _hull.global_position

func core_position() -> Vector3:
	return _core_target.global_position

func ports() -> Array:
	return _ports

func port_positions() -> Array:
	var out := []
	for p in _ports:
		if not (p as Port).open:
			out.append((p as Port).global_position)
	return out

func wreck_position() -> Vector3:
	return Vector3(_rig.global_position.x, floor_y, _rig.global_position.z)

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("alarm", body_position(), 2.0, 0.6)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

func _port_window() -> float:
	return 16.0 if phase == 1 else (13.0 if phase == 2 else 10.0)

# ------------------------------------------------------------------ firewall
func _port_opened(p: Port) -> void:
	if p.open or _dead or exposed or not active:
		return
	p.open = true
	p.open_t = _port_window()
	p.remove_from_group("hackable")
	p.lamp.material_override = Build.glow(Color(0.4, 1.0, 0.85), 4.0)
	p.ring.material_override = Build.glow(Color(0.4, 1.0, 0.85), 3.0)
	FX.sparks(p.global_position, Color(0.4, 1.0, 0.85), 16, 5.0)
	Sfx.play_at("shield", p.global_position, 0.0, 1.4)
	var open := 0
	for o in _ports:
		if (o as Port).open:
			open += 1
	shield = 1.0 - float(open) / 2.0
	if open >= 2:
		_expose()
	elif _hint_t <= 3.0:
		_hint_t = 6.0
		Game.say("Pip", ["One port's mine! The other one, quick, before it relocks!", "I'm in! That's one. Get me a line on the other side!"].pick_random())

func _relock(p: Port) -> void:
	p.open = false
	p.add_to_group("hackable")
	p.lamp.material_override = null
	p.ring.material_override = null
	FX.flash(p.global_position, Color(1.0, 0.4, 0.2), 1.0, 0.2)
	Sfx.play_at("shield", p.global_position, -4.0, 0.8)
	var open := 0
	for o in _ports:
		if (o as Port).open:
			open += 1
	shield = 1.0 - float(open) / 2.0

func _expose() -> void:
	exposed = true
	shield = 0.0
	_exposed_t = EXPOSED_TIME
	_clear_beams()
	_set_state("kneel")
	Ward.down(_firewall)
	_core.material_override = Build.glow(Color(1.0, 0.85, 0.5), 6.0)
	_core_light.light_energy = 3.0
	_core_light.position = CORE_AT + Vector3(0, 0, 2.4)
	_swing_door(true)
	Sfx.play_at("shield", body_position(), 4.0, 0.5)
	Sfx.play("explode", -2.0, 0.6)
	if _player:
		_player.shake(0.5)
	if _hint_t <= 3.0:
		_hint_t = 10.0
		Game.say("Pip", ["Firewall's down! It's kneeling - hit the core, the big glowing thing in the vault!",
			"Both ports! It's open! Everything at the core, Jax!", "I own its legs for eight seconds. Make them count!"].pick_random())

func _swing_door(wide: bool) -> void:
	if _swing:
		_swing.kill()
	_front.collision_layer = 0 if wide else 8
	_swing = create_tween()
	_swing.tween_property(_door, "rotation:y", -1.8 if wide else 0.0,
		0.5 if wide else 0.35).set_trans(Tween.TRANS_BACK if wide else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _close() -> void:
	exposed = false
	shield = 1.0
	Ward.up(_firewall)
	_core.material_override = null
	_core_light.light_energy = 1.0
	_core_light.position = Vector3(0, -2.6, -0.6)
	_swing_door(false)
	for p in _ports:
		var pt := p as Port
		if pt.open:
			_relock(pt)
	shield = 1.0
	_set_state("idle")

# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	_anim += delta
	_hint_t -= delta
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	_state_t += delta
	_legs.walk(delta)
	if _dead:
		return
	_firewall.rotation.y += delta * 0.5
	var want_h := KNEEL_H if exposed else STAND_H
	_height = lerpf(_height, want_h, clampf(delta * 3.0, 0.0, 1.0))
	_hull.position.y = _height + sin(_anim * 2.0) * 0.08
	_update_claws()
	if exposed:
		_exposed_t -= delta
		# It comes round to face whoever broke in, door open, and goes on dragging itself after them
		var way := _player.global_position - _rig.global_position
		_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(way.x, way.z), clampf(delta * (5.0 if _state_t < 1.0 else 1.2), 0.0, 1.0))
		if int(_anim * 8.0) % 3 == 0:
			FX.sparks(core_position(), Color(1.0, 0.75, 0.4), 2, 3.0)
		if _exposed_t <= 0.0:
			_close()
		return
	if active:
		for p in _ports:
			var pt := p as Port
			if pt.open:
				pt.open_t -= delta
				if pt.open_t <= 0.0:
					_relock(pt)
					if _hint_t <= 2.0:
						_hint_t = 5.0
						Game.say("Pip", "It relocked the port! Both of them, Jax - closer together!")
	# Turn to face Jax and pace the field
	var to := _player.global_position - _rig.global_position
	_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(to.x, to.z), clampf(delta * (0.9 if phase < 3 else 1.3), 0.0, 1.0))
	match _state:
		"idle":
			_walk_a += delta * (0.18 if phase == 1 else (0.24 if phase == 2 else 0.32))
			var h := _home()
			var want := arena_center + (h - arena_center).rotated(Vector3.UP, sin(_walk_a) * 1.4)
			var flat := Vector3(want.x, floor_y, want.z)
			_rig.global_position = _rig.global_position.lerp(flat, clampf(delta * 0.5, 0.0, 1.0))
			var wait := 2.6 if phase == 1 else (2.1 if phase == 2 else 1.6)
			if active and _state_t > wait:
				_choose_attack()
		"strike":
			if _state_t > 2.4:
				_set_state("idle")
		"stomp":
			_hull.position.y = _height + (sin(clampf(_state_t / 0.7, 0.0, 1.0) * PI) * 1.6 if _state_t < 0.7 else 0.0)
			if _state_t > (2.2 if phase < 3 else 3.0):
				_set_state("idle")
		"sweep":
			if _state_t > 4.4:
				_clear_beams()
				_set_state("idle")

func _physics_process(delta: float) -> void:
	if _dead or _player == null or not is_instance_valid(_player):
		return
	_update_beams(delta)
	_update_waves(delta)

## The claws weigh the air while it walks and hang when it kneels; the jaws snap now and then, one after the other.
func _update_claws() -> void:
	var kneel := clampf((STAND_H - _height) / (STAND_H - KNEEL_H), 0.0, 1.0)
	for c in _claws:
		var side: float = c[2]
		var snap := maxf(0.0, sin(_anim * 1.7 + side * 1.2)) ** 12.0
		(c[0] as Node3D).rotation = Vector3(-0.1 + sin(_anim * 1.1 + side) * 0.12 + kneel * 0.2,
			side * (0.22 + sin(_anim * 0.8 + side * 2.0) * 0.12 + kneel * 0.7), 0)
		(c[1] as Node3D).rotation.y = side * (-0.42 * (1.0 - kneel * 0.4) + 0.42 * snap)

func _footfall(at: Vector3) -> void:
	if _dead:
		return
	FX.dust(Vector3(at.x, floor_y + 0.15, at.z), 4, 0.8)
	Sfx.play_at("land_hard", at, -9.0, 0.85)

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["strike", "stomp", "strike", "stomp"]
	elif phase == 2:
		pattern = ["strike", "sweep", "stomp", "strike", "sweep"]
	else:
		pattern = ["sweep", "stomp", "strike", "stomp", "sweep", "strike"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"strike":
			_strike()
		"stomp":
			_stomp()
		"sweep":
			_sweep()

func _floor_point(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	if flat.length() > arena_radius - 1.5:
		flat = flat.normalized() * (arena_radius - 1.5)
	return Vector3(arena_center.x + flat.x, floor_y + 0.05, arena_center.z + flat.y)

# ------------------------------------------------------------------ attacks
func _strike() -> void:
	## "Final notice": missiles from the pods, each landing on a red circle round Jax.
	_set_state("strike")
	var count := 5 if phase == 1 else (7 if phase == 2 else 9)
	for i in count:
		get_tree().create_timer(0.15 + i * 0.2, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null or exposed:
				return
			var pod: Node3D = _pods[i % 2]
			var lead := Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.6
			var spread := 0.0 if i == 0 else 4.5
			var at := _floor_point(_player.global_position + lead + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread)))
			_missile(pod.global_position + Vector3.UP * 1.0, at))
	if not Game.flags.has("receiver_strike_hint"):
		Game.flags["receiver_strike_hint"] = true
		Game.say("Pip", "Missiles! Red circles are where they land - don't stand in them!")

func _missile(from: Vector3, at: Vector3) -> void:
	var marker := Build.cyl(get_parent(), 2.6, 0.05, Build.glow(Color(1.0, 0.3, 0.2, 0.5), 2.0), at + Vector3.UP * 0.07, Vector3.ZERO, -1.0, 18)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := Node3D.new()
	get_parent().add_child(m)
	m.global_position = from
	var shell := Build.sphere(m, 0.3, Build.glow(Color(1.0, 0.6, 0.25), 4.0), Vector3.ZERO, Vector3(1, 1, 1.8), 8)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FX.flash(from, Color(1.0, 0.6, 0.25), 0.6, 0.1)
	Sfx.play_at("boost", from, -6.0, 1.3)
	var top := from.lerp(at, 0.5) + Vector3.UP * 12.0
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", top, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "global_position", at, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		if is_instance_valid(marker):
			marker.queue_free()
		m.queue_free()
		if _dead or not is_inside_tree():
			return
		FX.explosion(at + Vector3.UP * 0.5, 1.8, Color(1.0, 0.55, 0.25))
		Sfx.play_at("explode", at, -6.0, 1.0)
		if _player and not _player.dead:
			var d := Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length()
			if d < 2.8 and _player.global_position.y < at.y + 2.5:
				_player.take_damage(15.0, at, "missile")
				_player.velocity += Vector3.UP * 5.0)

func _stomp() -> void:
	## Rears up and slams down: a shockwave ring rolls out across the floor. Jump it.
	_set_state("stomp")
	Sfx.play_at("alarm", body_position(), -2.0, 0.6)
	var rings := 1 if phase < 3 else 2
	for k in rings:
		get_tree().create_timer(0.7 + k * 0.9, false).timeout.connect(func():
			if _dead or not is_inside_tree() or exposed:
				return
			var c := Vector3(_rig.global_position.x, floor_y + 0.15, _rig.global_position.z)
			var ring := Build.torus(get_parent(), 0.93, 1.0, Build.glow(Color(1.0, 0.55, 0.2, 0.9), 4.0), c)
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.scale = Vector3(3.0, 1.0, 3.0)
			_waves.append([ring, 3.0, false, c])
			FX.ring(c, Color(1.0, 0.6, 0.25), 6.0, 0.4)
			Sfx.play_at("explode", c, 0.0, 0.5)
			if _player:
				_player.shake(0.6))
	if not Game.flags.has("receiver_stomp_hint"):
		Game.flags["receiver_stomp_hint"] = true
		Game.say("Pip", "It's stomping! Jump the shockwave when it reaches you!")

func _update_waves(delta: float) -> void:
	var speed := 13.0 if phase < 3 else 15.0
	for w in _waves.duplicate():
		var ring: MeshInstance3D = w[0]
		var r: float = w[1] + speed * delta
		w[1] = r
		var c: Vector3 = w[3]
		if not is_instance_valid(ring):
			_waves.erase(w)
			continue
		ring.scale = Vector3(r, 1.0, r)
		if r > arena_radius + 2.0:
			ring.queue_free()
			_waves.erase(w)
			continue
		if w[2] or _player == null or _player.dead:
			continue
		var d := Vector2(_player.global_position.x - c.x, _player.global_position.z - c.z).length()
		if absf(d - r * 0.975) < 0.7 and _player.global_position.y < floor_y + 0.35:
			w[2] = true
			_player.take_damage(16.0, c, "shockwave")
			_player.velocity += Vector3.UP * 6.0

func _sweep() -> void:
	## The repo sweep: a floor beam that turns a full circle round the walker. Jump it.
	_set_state("sweep")
	_clear_beams()
	_beam_hit = false
	_beam_pivot.global_position = Vector3(_rig.global_position.x, floor_y + 0.55, _rig.global_position.z)
	_beam_pivot.rotation.y = atan2(_player.global_position.x - _beam_pivot.global_position.x,
		_player.global_position.z - _beam_pivot.global_position.z) + PI * 0.6
	var length := arena_radius * 2.2
	for k in (2 if phase >= 3 else 1):
		var b := Build.box(_beam_pivot, Vector3(0.5, 0.5, length), Build.glow(Color(1.0, 0.45, 0.2, 0.35), 1.2),
			Vector3(0, 0, length * 0.5).rotated(Vector3.UP, k * PI), Vector3(0, k * 180.0, 0))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beams.append(b)
	Sfx.play_at("alarm", body_position(), 0.0, 1.3)
	if not Game.flags.has("receiver_sweep_hint"):
		Game.flags["receiver_sweep_hint"] = true
		Game.say("Pip", "Repo beam on the floor! It goes all the way round - jump it!")

func _update_beams(delta: float) -> void:
	if _beams.is_empty():
		return
	var live := _state_t > 0.9
	for b in _beams:
		(b as MeshInstance3D).material_override = Build.glow(Color(1.0, 0.4, 0.15, 0.85), 4.0) if live else null
	if not live:
		return
	var speed := TAU / (3.4 if phase < 3 else 2.9)
	_beam_pivot.rotation.y += speed * delta
	if _player == null or _player.dead or _beam_hit:
		return
	var rel := _player.global_position - _beam_pivot.global_position
	if _player.global_position.y > floor_y + 0.6:
		return
	for k in _beams.size():
		var a := _beam_pivot.rotation.y + k * PI
		var dir := Vector3(sin(a), 0, cos(a))
		var along := Vector3(rel.x, 0, rel.z).dot(dir)
		var side := absf(Vector3(rel.x, 0, rel.z).cross(dir).y)
		if along > 0.0 and along < arena_radius * 2.2 and side < 0.8:
			_beam_hit = true
			_player.take_damage(18.0, _beam_pivot.global_position, "laser")
			_player.velocity += Vector3.UP * 5.0
			get_tree().create_timer(0.6, false).timeout.connect(func(): _beam_hit = false)
			break

func _clear_beams() -> void:
	for b in _beams:
		if is_instance_valid(b):
			(b as Node).queue_free()
	_beams.clear()

func _clear_waves() -> void:
	for w in _waves:
		if is_instance_valid(w[0]):
			(w[0] as Node).queue_free()
	_waves.clear()

# ------------------------------------------------------------------ damage
func take_damage(amount: float, from: Vector3, _kind := "") -> void:
	if _dead or not active:
		return
	var at := core_position()
	if not exposed:
		get_tree().call_group("hud", "damage_number", at + Vector3.UP * 3.0, 0.0, false)
		Ward.struck(_firewall, from)
		FX.sparks(at + (from - at).normalized() * 5.0, Color(1.0, 0.6, 0.3), 4, 3.0)
		Sfx.play_at("shield", at, -12.0, 1.6)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			Game.say("Pip", "Firewall! Bullets just bounce. Point me at the ports on its sides - press H - and I'll open it up." if Game.flags.has("uplink") else "It's behind a firewall.")
		return
	hp = maxf(0.0, hp - amount)
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.6, amount, false)
	FX.sparks(at, Color(1.0, 0.75, 0.4), 6, 4.0)
	Sfx.play_at("hit", at, -2.0, 0.8)
	if hp <= 0.0:
		_fall()
		return
	var want := 1 if hp > MAX_HP * 0.6667 else (2 if hp > MAX_HP * 0.3333 else 3)
	if want > phase:
		phase = want
		_attack_i = 0
		_close()
		phase_changed.emit(phase)
		call_reinforcements.emit()

func _fall() -> void:
	_dead = true
	active = false
	exposed = false
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	_clear_beams()
	_clear_waves()
	for p in _ports:
		(p as Node3D).remove_from_group("hackable")
	Game.add_xp(1800)
	Rogues.beat("receiver")
	var tw := create_tween()
	tw.tween_callback(func():
		FX.explosion(body_position(), 4.0, Color(1.0, 0.6, 0.25))
		Sfx.play("explode", 0.0, 0.5))
	tw.tween_property(_hull, "position:y", 1.6, 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hull, "rotation:z", 0.18, 1.4)
	tw.parallel().tween_property(_hull, "rotation:x", 0.12, 1.4)
	tw.parallel().tween_property(_legs, "splay", 1.0, 0.9)
	tw.tween_callback(func():
		FX.ring(wreck_position() + Vector3.UP * 0.2, Color(1.0, 0.6, 0.3), 16.0, 0.8)
		FX.explosion(body_position(), 3.0, Color(1.0, 0.55, 0.25))
		Sfx.play("explode", 3.0, 0.35)
		if _player:
			_player.shake(1.0)
		_firewall.visible = false
		_eye.material_override = Build.mat(Color(0.15, 0.12, 0.12), 0.7)
		_core.material_override = Build.mat(Color(0.2, 0.18, 0.16), 0.6)
		_core_light.light_color = Color(1.0, 0.4, 0.2)
		_core_light.light_energy = 0.6)
	tw.tween_interval(1.4)
	tw.tween_callback(func(): defeated.emit())

## For a reload after the fight: the wreck lies kneeling on the field.
func rest_wrecked() -> void:
	_dead = true
	active = false
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	for p in _ports:
		(p as Node3D).remove_from_group("hackable")
	_hull.position.y = 1.6
	_hull.rotation.z = 0.18
	_hull.rotation.x = 0.12
	_legs.splay = 1.0
	_legs.settle()
	_door.rotation.y = -1.8
	_firewall.visible = false
	_eye.material_override = Build.mat(Color(0.15, 0.12, 0.12), 0.7)
	_core.material_override = Build.mat(Color(0.2, 0.18, 0.16), 0.6)
	_core_light.light_color = Color(1.0, 0.4, 0.2)
	_core_light.light_energy = 0.6
