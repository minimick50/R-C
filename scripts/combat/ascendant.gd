class_name Ascendant
extends Node3D
## Director Vance's last card: the Ascendant, a hovering war-frame grown from forty tonnes of
## starglass, with Vance strapped into its open cockpit. A prism barrier wraps the whole frame and
## turns every shot, except a full-charge Prism Cannon blast, which shatters it and leaves Vance
## open for a few seconds before it grows back.
## Phase 1: shard volleys and dashes round the arena. Phase 2 (two thirds health): Krell
## reinforcements land, and the volleys get wider. Phase 3 (one third): crystal rain and
## beam rings rolling across the floor that have to be jumped.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const MAX_HP := 2400.0
const EXPOSED_TIME := 6.0

var display_name := "DIRECTOR VANCE  -  THE ASCENDANT"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "PRISM BARRIER  -  full-charge Prism shot"
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 26.0
var floor_y := 0.0
var exposed := false

var _player: Player
var _frame: Node3D
var _barrier: MeshInstance3D
var _barrier_mat: StandardMaterial3D
var _body: StaticBody3D
var _target_node: Node3D
var _vance: Humanoid
var _blades: Array[Node3D] = []
var _core: MeshInstance3D
var _light: OmniLight3D
var _anim := 0.0
var _state := "idle"
var _state_t := 0.0
var _attack_i := 0
var _angle := 0.0
var _goal := Vector3.ZERO
var _waves: Array = []
var _dead := false
var _hint_t := 0.0
var _exposed_t := 0.0
var _dash_marker: MeshInstance3D

class FrameTarget extends Node3D:
	## What weapons aim at: sits in the cockpit and passes hits on to the frame.
	var boss: Ascendant
	var hit_radius := 2.4
	var forwarder := true
	func take_damage(amount: float, from: Vector3, kind := "") -> void:
		boss.take_damage(amount, from, kind)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead
	func seeker_aim_point() -> Vector3:
		return global_position

func _ready() -> void:
	add_to_group("boss")
	_build()
	_goal = _hover_point(0.0)
	_frame.global_position = arena_center + Vector3(0, floor_y - arena_center.y + 30.0, -10.0)

func _build() -> void:
	_frame = Node3D.new()
	add_child(_frame)
	var hull := Build.mat(Color(0.93, 0.93, 0.95), 0.25, 0.6)
	var dark := Build.mat(Color(0.14, 0.15, 0.2), 0.4, 0.7)
	var krell := Build.mat(Color(0.95, 0.72, 0.15), 0.4, 0.5)
	var glass := Build.plain(Color(0.5, 0.95, 1.0, 0.7), 0.05, 0.3)
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.85, 1.0)
	glass.emission_energy_multiplier = 1.4
	# The cradle Vance sits in: a hull with a gold collar and a glass canopy frame
	Build.sphere(_frame, 1.6, hull, Vector3(0, -0.6, 0), Vector3(1.3, 0.8, 1.2), 16)
	Build.box(_frame, Vector3(3.4, 0.5, 2.6), dark, Vector3(0, -0.1, 0))
	Build.torus(_frame, 1.55, 1.8, krell, Vector3(0, 0.1, 0))
	Build.box(_frame, Vector3(1.2, 1.4, 0.3), dark, Vector3(0, 0.6, -1.0))
	for side in [-1, 1]:
		Build.cyl(_frame, 0.08, 2.2, krell, Vector3(1.2 * side, 1.0, 0.2), Vector3(0, 0, 25 * side), -1.0, 6)
	_core = Build.sphere(_frame, 0.6, Build.glow(Color(0.4, 0.95, 1.0), 5.0), Vector3(0, -1.3, 0), Vector3.ONE, 12)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Crystal wings: six starglass blades fanned behind, slowly turning
	for k in 6:
		var b := Build.pivot(_frame, Vector3(0, 0.6, -1.2))
		b.rotation.z = -1.25 + k * 0.5
		var blade := Build.cyl(b, 0.35, 4.2, glass, Vector3(0, 2.6, 0), Vector3.ZERO, 0.0, 4)
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_blades.append(b)
	# Two gun-arms with crystal lenses
	for side in [-1, 1]:
		var arm := Build.pivot(_frame, Vector3(2.0 * side, -0.3, 0.4))
		Build.box(arm, Vector3(0.7, 0.7, 2.4), hull, Vector3(0, 0, 0.6))
		Build.box(arm, Vector3(0.75, 0.2, 2.45), krell, Vector3(0, 0.3, 0.6))
		Build.cyl(arm, 0.32, 0.6, glass, Vector3(0, 0, 1.9), Vector3(90, 0, 0), 0.0, 6)
	# Vance himself, in his good suit
	_vance = Humanoid.new()
	_frame.add_child(_vance)
	_vance.build({
		"skin": Color(0.86, 0.74, 0.66), "hair": Color(0.42, 0.42, 0.44), "hair_style": "short",
		"top": Color(0.18, 0.19, 0.24), "top2": Color(0.92, 0.92, 0.95), "pants": Color(0.16, 0.17, 0.21),
		"boots": Color(0.08, 0.08, 0.1), "gloves": Color(0.08, 0.08, 0.1),
	})
	_vance.position = Vector3(0, -0.85, -0.1)
	_vance.grounded = true
	# The prism barrier
	_barrier_mat = Build.plain(Color(1.0, 0.85, 0.97, 0.22), 0.05, 0.4)
	_barrier_mat.emission_enabled = true
	_barrier_mat.emission = Color(0.9, 0.7, 1.0)
	_barrier_mat.emission_energy_multiplier = 0.5
	_barrier = Build.sphere(_frame, 3.6, _barrier_mat, Vector3(0, 0.6, 0), Vector3(1.0, 0.9, 1.0), 24)
	_barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = Build.light(_frame, Vector3(0, -1.5, 0.5), Color(0.6, 0.9, 1.0), 2.5, 16.0)
	_body = StaticBody3D.new()
	_body.collision_layer = 8
	_body.collision_mask = 0
	_frame.add_child(_body)
	Build.collider_box(_body, Vector3(4.0, 3.4, 3.4), Vector3(0, 0.2, 0))
	_target_node = FrameTarget.new()
	_target_node.boss = self
	_frame.add_child(_target_node)
	_target_node.position = Vector3(0, 0.4, 0)
	_target_node.add_to_group("damageable")

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("engine", _frame.global_position, 2.0, 0.5)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

func _hover_point(angle: float) -> Vector3:
	var r := arena_radius * 0.55
	return Vector3(arena_center.x + sin(angle) * r, floor_y + 5.5, arena_center.z + cos(angle) * r)

func _process(delta: float) -> void:
	_anim += delta
	_hint_t -= delta
	_update_waves(delta)
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	_state_t += delta
	for i in _blades.size():
		_blades[i].rotation.y = sin(_anim * 1.3 + i * 0.6) * 0.35
	_core.scale = Vector3.ONE * (1.0 + sin(_anim * 6.0) * 0.12)
	_barrier.rotation.y += delta * 0.6
	_barrier_mat.emission_energy_multiplier = 0.4 + sin(_anim * 3.0) * 0.15
	if _dead:
		return
	if exposed:
		_exposed_t -= delta
		if _exposed_t <= 0.0:
			_restore_barrier()
	match _state:
		"idle":
			if not active:
				_goal = _hover_point(_angle)
			else:
				_angle += delta * (0.35 if phase == 1 else 0.5)
				_goal = _hover_point(_angle)
				var wait := 2.0 if phase == 1 else (1.6 if phase == 2 else 1.25)
				if _state_t > wait and not exposed:
					_choose_attack()
		"volley":
			if _state_t > 1.4:
				_set_state("idle")
		"dash_wind":
			if _state_t > 0.7:
				_set_state("dash")
				Sfx.play_at("engine", _frame.global_position, 2.0, 1.4)
		"dash":
			if _frame.global_position.distance_to(_goal) < 1.0 or _state_t > 1.0:
				if is_instance_valid(_dash_marker):
					_dash_marker.queue_free()
				_set_state("idle")
		"rain":
			if _state_t > 2.4:
				_set_state("idle")
		"ring":
			_goal = Vector3(arena_center.x, floor_y + 3.0, arena_center.z)
			if _state_t > 1.0 and _state_t - delta <= 1.0:
				_spawn_wave()
			if _state_t > 2.1 and _state_t - delta <= 2.1:
				_spawn_wave()
			if _state_t > 2.9:
				_set_state("idle")
		"stunned":
			_goal = Vector3(_frame.global_position.x, floor_y + 2.4, _frame.global_position.z)
			if not exposed:
				_set_state("idle")
	var speed := 7.0 if _state == "dash" else 2.0
	_frame.global_position = _frame.global_position.lerp(_goal, clampf(delta * speed, 0.0, 1.0))
	if _state != "stunned":
		_frame.global_position.y += sin(_anim * 2.0) * 0.01
	var look := _player.global_position + Vector3.UP
	var to := look - _frame.global_position
	to.y *= 0.3
	if to.length() > 0.5:
		var want := Basis.looking_at(to.normalized(), Vector3.UP, true)
		var roll := 0.25 if _state == "dash" else (0.12 if _state == "stunned" else 0.0)
		want = want * Basis(Vector3.FORWARD, sin(_anim * 9.0) * roll)
		_frame.global_basis = _frame.global_basis.orthonormalized().slerp(want, clampf(delta * 4.0, 0.0, 1.0))
	_vance.aiming = _state == "volley"
	_vance.aim_pitch = -0.3
	# Nobody stands inside the frame: anything there is shoved clear
	var rel := _player.global_position - _frame.global_position
	if Vector2(rel.x, rel.z).length() < 2.8 and rel.y > -3.5 and rel.y < 1.5:
		var out := Vector3(rel.x, 0, rel.z)
		if out.length() < 0.2:
			out = _frame.global_basis.x
		_player.velocity = out.normalized() * 10.0 + Vector3.UP * 4.0

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["volley", "dash", "volley", "volley", "dash"]
	elif phase == 2:
		pattern = ["volley", "dash", "rain", "volley", "dash"]
	else:
		pattern = ["ring", "volley", "rain", "dash", "ring", "volley", "rain"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"volley":
			_volley()
		"dash":
			_begin_dash()
		"rain":
			_rain()
		"ring":
			_set_state("ring")
			Sfx.play_at("alarm", _frame.global_position, -4.0, 0.7)

func _muzzle(side: int) -> Vector3:
	return _frame.global_position + _frame.global_basis * Vector3(2.0 * side, -0.3, 2.6)

func _volley() -> void:
	_set_state("volley")
	var count := 5 if phase == 1 else (7 if phase == 2 else 9)
	Sfx.play_at("phaser", _frame.global_position, -2.0, 0.6)
	for i in count:
		get_tree().create_timer(0.3 + i * 0.09, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null or exposed:
				return
			var side := -1 if i % 2 == 0 else 1
			var from := _muzzle(side)
			var aim := _player.global_position + Vector3(0, 1.0, 0) + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.25
			var dir := (aim - from).normalized()
			var right := dir.cross(Vector3.UP).normalized()
			var spread := (float(i) - (count - 1) * 0.5) * 0.06
			dir = (dir + right * spread).normalized()
			var p := Projectile.spawn(get_parent(), from, dir * 34.0, 11.0, "frost", "enemy", Color(1.0, 0.75, 0.95))
			p.exclude = [_body.get_rid()]
			p.life = 2.2
			FX.flash(from, Color(1.0, 0.8, 0.95), 0.3, 0.06)
			Sfx.play_at("blaster", from, -8.0, 1.6))

func _begin_dash() -> void:
	_angle += randf_range(1.6, 2.6) * (1.0 if randf() > 0.5 else -1.0)
	_goal = _hover_point(_angle)
	# A sweeping dash: it skims low across the arena, and burns anything in the way
	var low := Vector3(_goal.x, floor_y + 1.6, _goal.z)
	_dash_marker = Build.cyl(get_parent(), 0.6, 0.05, Build.glow(Color(1.0, 0.5, 0.8, 0.5), 2.0), Vector3(_goal.x, floor_y + 0.08, _goal.z), Vector3.ZERO, -1.0, 16)
	_dash_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dash_marker.scale = Vector3(3.0, 1, 3.0)
	_goal = low
	_set_state("dash_wind")
	Sfx.play_at("alarm", _frame.global_position, -6.0, 1.1)
	var from := _frame.global_position
	get_tree().create_timer(0.95, false).timeout.connect(func():
		if _dead or _player == null or not is_inside_tree():
			return
		var a := Vector2(from.x, from.z)
		var b := Vector2(_goal.x, _goal.z)
		var pp := Vector2(_player.global_position.x, _player.global_position.z)
		var ab := b - a
		var t: float = clampf((pp - a).dot(ab) / maxf(0.01, ab.length_squared()), 0.0, 1.0)
		if pp.distance_to(a + ab * t) < 2.6 and _player.global_position.y < floor_y + 3.0 and not _player.dead:
			_player.take_damage(20.0, _frame.global_position, "dash")
			_player.velocity += Vector3.UP * 6.0
		_goal = _hover_point(_angle))

func _rain() -> void:
	_set_state("rain")
	Sfx.play_at("crystal", _frame.global_position, 0.0, 0.5)
	var count := 4 if phase == 2 else 6
	for i in count:
		get_tree().create_timer(0.2 + i * 0.25, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null:
				return
			var target := _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.7
			if i > 0:
				target += Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			target = _clamp_to_arena(target)
			var marker := Build.cyl(get_parent(), 2.1, 0.05, Build.glow(Color(0.5, 0.95, 1.0, 0.5), 2.0), target + Vector3.UP * 0.07, Vector3.ZERO, -1.0, 18)
			marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var from := target + Vector3(randf_range(-3, 3), 26.0, randf_range(-3, 3))
			var tt := 1.2
			var g := 10.0
			var vel := (target - from) / tt - Vector3.UP * 0.5 * g * tt
			var p := Projectile.spawn(get_parent(), from, vel, 16.0, "frost", "enemy", Color(0.5, 0.95, 1.0))
			p.gravity = g
			p.explode_radius = 2.3
			p.life = 3.0
			p.exclude = [_body.get_rid()]
			p.target_marker = marker)

func _clamp_to_arena(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	if flat.length() > arena_radius - 1.5:
		flat = flat.normalized() * (arena_radius - 1.5)
	return Vector3(arena_center.x + flat.x, floor_y + 0.05, arena_center.z + flat.y)

func _spawn_wave() -> void:
	var c := Vector3(arena_center.x, floor_y + 0.15, arena_center.z)
	var ring := Build.torus(get_parent(), 0.85, 1.0, Build.glow(Color(1.0, 0.7, 0.95, 0.85), 3.5), c)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waves.append({"node": ring, "centre": c, "r": 2.0, "hit": false})
	Sfx.play_at("phaser", c, 0.0, 0.4)

func _update_waves(delta: float) -> void:
	for w in _waves.duplicate():
		w["r"] += delta * 10.0
		var ring: MeshInstance3D = w["node"]
		var r: float = w["r"]
		ring.scale = Vector3(r, 1.4, r)
		if r > arena_radius + 2.0:
			ring.queue_free()
			_waves.erase(w)
			continue
		if _player == null or w["hit"] or _player.dead:
			continue
		var c: Vector3 = w["centre"]
		var d := Vector2(_player.global_position.x - c.x, _player.global_position.z - c.z).length()
		if absf(d - r) < 1.0 and _player.global_position.y < floor_y + 0.9:
			w["hit"] = true
			_player.take_damage(18.0, c, "shockwave")
			_player.velocity += Vector3.UP * 7.0

func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var at := _frame.global_position + Vector3.UP * 0.5
	if not exposed:
		if kind == "prism_full":
			_break_barrier()
			_hurt(amount, at, kind)
			return
		get_tree().call_group("hud", "damage_number", at + Vector3.UP * 2.0, 0.0, false)
		FX.sparks(at + (from - at).normalized() * 3.4, Color(1.0, 0.85, 0.97), 4, 3.0)
		Sfx.play_at("shield", at, -6.0, 1.4)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			if kind == "prism":
				Game.say("Pip", "Not enough! Hold the trigger until the cannon's FULLY charged, then let go.")
			elif Game.weapons.has("prism"):
				Game.say("Pip", "That's a prism barrier - it bends everything round him. A full-charge Prism shot will crack it!")
			else:
				Game.say("Pip", "Everything just bends round that barrier!")
		return
	_hurt(amount, at, kind)

func _hurt(amount: float, at: Vector3, kind: String) -> void:
	hp = maxf(0.0, hp - amount)
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.6, amount, false)
	FX.sparks(at, Color(1.0, 0.8, 0.4), 6, 4.0)
	Sfx.play_at("clang" if kind.begins_with("wrench") else "hit", at, -2.0, 0.8)
	if hp <= 0.0:
		_fall()
		return
	var want := 1 if hp > MAX_HP * 0.6667 else (2 if hp > MAX_HP * 0.3333 else 3)
	if want > phase:
		phase = want
		_restore_barrier()
		_set_state("idle")
		_attack_i = 0
		phase_changed.emit(phase)
		call_reinforcements.emit()

func _break_barrier() -> void:
	exposed = true
	shield = 0.0
	_exposed_t = EXPOSED_TIME
	_barrier.visible = false
	FX.sparks(_frame.global_position, Color(1.0, 0.85, 0.97), 40, 9.0)
	FX.flash(_frame.global_position, Color(1.0, 0.9, 1.0), 3.0, 0.2)
	FX.ring(_frame.global_position, Color(1.0, 0.8, 0.95), 6.0, 0.4)
	Sfx.play_at("crystal", _frame.global_position, 4.0, 0.7)
	Sfx.play("explode", -4.0, 1.4)
	_light.light_color = Color(1.0, 0.5, 0.3)
	if is_instance_valid(_dash_marker):
		_dash_marker.queue_free()
	_set_state("stunned")
	if _hint_t <= 2.0:
		_hint_t = 10.0
		Game.say("Pip", ["Barrier's down! Everything you've got - now!", "He's open! Light him up!", "Cracked it! Six seconds, Jax!"].pick_random())

func _restore_barrier() -> void:
	exposed = false
	shield = 1.0
	_barrier.visible = true
	_light.light_color = Color(0.6, 0.9, 1.0)
	FX.ring(_frame.global_position, Color(1.0, 0.8, 0.95), 4.0, 0.3)
	Sfx.play_at("shield", _frame.global_position, 0.0, 0.7)
	if _state == "stunned":
		_set_state("idle")

func _fall() -> void:
	_dead = true
	active = false
	exposed = false
	remove_from_group("boss")
	_target_node.remove_from_group("damageable")
	_body.collision_layer = 0
	Game.add_xp(1000)
	Game.enemies_defeated += 1
	_barrier.visible = false
	for w in _waves:
		if is_instance_valid(w["node"]):
			w["node"].queue_free()
	_waves.clear()
	if is_instance_valid(_dash_marker):
		_dash_marker.queue_free()
	var land := Vector3(arena_center.x, floor_y + 0.9, arena_center.z + 6.0)
	var t := create_tween()
	t.tween_callback(func():
		FX.explosion(_frame.global_position, 3.0, Color(1.0, 0.8, 0.95))
		Sfx.play("explode", 0.0, 0.7))
	t.tween_property(_frame, "global_position", land + Vector3.UP * 3.0, 1.2).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_frame, "rotation:z", 0.6, 1.2)
	t.tween_property(_frame, "global_position", land, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		FX.explosion(land, 4.0, Color(1.0, 0.7, 0.9))
		FX.ring(land, Color(1.0, 0.8, 0.95), 8.0, 0.6)
		Sfx.play("explode", 2.0, 0.5)
		for b in _blades:
			b.visible = false
		_core.material_override = Build.mat(Color(0.2, 0.22, 0.28), 0.5)
		_light.visible = false)
	t.tween_interval(1.0)
	t.tween_callback(func(): defeated.emit())

## Where the level points markers at during the fight, and where Vance ends up.
func frame_position() -> Vector3:
	return _frame.global_position

## Hides the pilot (the level puts a standing Vance NPC in his place once he climbs out).
func eject_pilot() -> void:
	_vance.visible = false
