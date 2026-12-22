class_name Korr
extends CharacterBody3D
## Commander Silas Korr, Krell Consolidated's head of "asset security", in a powered combat rig.
## Rifle bursts, grenade volleys and jet-dashes. At 60% he calls in drones; at 30% he raises a
## kinetic barrier that shrugs off gunfire but cracks under the Impact Wrench.

signal defeated
signal phase_changed(phase: int)
signal call_drones(count: int)

var display_name := "COMMANDER SILAS KORR"
var max_hp := 1500.0
var hp := 1500.0
var shield := 0.0
var max_shield := 120.0
var shield_hint := "KINETIC BARRIER  -  crack it with the wrench (F)"
var hit_radius := 0.9
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 18.0

var _player: Player
var _model: Humanoid
var _rig: Node3D
var _gun: Node3D
var _jets: Array[MeshInstance3D] = []
var _barrier: MeshInstance3D
var _state := "idle"
var _t := 0.0
var _next_attack := 2.0
var _attack_index := 0
var _burst := 0
var _burst_t := 0.0
var _dash_from := Vector3.ZERO
var _dash_to := Vector3.ZERO
var _strafe := 1.0
var _dead := false
var _stun := 0.0

func _ready() -> void:
	add_to_group("boss")
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.6
	cap.height = 2.5
	cs.shape = cap
	cs.position.y = 1.25
	add_child(cs)
	_build()

func _build() -> void:
	_model = Humanoid.new()
	add_child(_model)
	_model.build({
		"skin": Color(0.72, 0.55, 0.45), "hair": Color(0.6, 0.6, 0.62), "hair_style": "short", "stubble": true,
		"top": Color(0.16, 0.17, 0.2), "top2": Color(0.08, 0.08, 0.1), "pants": Color(0.14, 0.15, 0.18),
		"boots": Color(0.1, 0.1, 0.12), "gloves": Color(0.1, 0.1, 0.12),
		"pauldrons": true, "plate": Color(0.85, 0.6, 0.12), "scale": 1.32,
	})
	# A scar and a commander's crest
	Build.box(_model.head, Vector3(0.012, 0.09, 0.01), Build.mat(Color(0.55, 0.3, 0.28)), Vector3(0.07, 0.2, 0.15), Vector3(0, 0, 15))
	# Powered rig on his back with twin jets
	_rig = Build.box(_model.torso, Vector3(0.5, 0.5, 0.22), Build.mat(Color(0.25, 0.26, 0.3), 0.35, 0.7), Vector3(0, 0.42, -0.24))
	Build.box(_rig, Vector3(0.4, 0.06, 0.03), Build.glow(Color(1.0, 0.5, 0.15), 3.0), Vector3(0, 0.1, -0.12))
	for side in [-1, 1]:
		var jet := Build.cyl(_rig, 0.08, 0.32, Build.mat(Color(0.2, 0.2, 0.22), 0.4, 0.8), Vector3(0.2 * side, -0.25, -0.06))
		var flame := Build.cyl(jet, 0.06, 0.5, Build.glow(Color(1.0, 0.55, 0.2), 6.0), Vector3(0, -0.4, 0), Vector3.ZERO, 0.0)
		flame.visible = false
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_jets.append(flame)
	# Heavy rifle
	_gun = Node3D.new()
	var body := Build.mat(Color(0.18, 0.18, 0.2), 0.35, 0.7)
	Build.box(_gun, Vector3(0.12, 0.16, 0.6), body, Vector3(0, 0.02, 0.2))
	Build.cyl(_gun, 0.045, 0.4, body, Vector3(0, 0.05, 0.62), Vector3(90, 0, 0))
	Build.box(_gun, Vector3(0.13, 0.04, 0.4), Build.glow(Color(1.0, 0.45, 0.15), 2.5), Vector3(0, 0.12, 0.2))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.05, 0.85)
	_gun.add_child(m)
	_model.hand_r.add_child(_gun)
	_gun.rotation_degrees = Vector3(90, 0, 0)
	# Kinetic barrier
	_barrier = Build.sphere(self, 2.0, _barrier_material(), Vector3(0, 1.5, 0), Vector3(1, 1.15, 1), 24)
	_barrier.visible = false
	_barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _barrier_material() -> Material:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shield.gdshader")
	sm.set_shader_parameter("color", Color(1.0, 0.55, 0.2, 1.0))
	return sm

func activate() -> void:
	active = true
	_next_attack = 1.5
	Sfx.play("alarm", -2.0, 0.8)

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	if not is_on_floor() and _state != "dash":
		velocity.y -= 22.0 * delta
	elif velocity.y < 0.0:
		velocity.y = -1.0
	var to := _player.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	_face(flat, delta, 8.0)
	_model.aiming = active and _state != "dash"
	_model.aim_pitch = atan2(to.y, max(dist, 0.1)) * 0.6
	if not active:
		_model.speed = 0.0
		return
	_t += delta
	if _stun > 0.0:
		_stun -= delta
		velocity.x = 0
		velocity.z = 0
		_model.speed = 0.0
		_model.torso.rotation.x = 0.35
		move_and_slide()
		return
	# Bursts continue whatever he's doing
	if _burst > 0:
		_burst_t -= delta
		if _burst_t <= 0.0:
			_burst -= 1
			_burst_t = 0.11 if phase < 3 else 0.09
			_fire_round()
	var move := Vector3.ZERO
	match _state:
		"idle":
			# Circle the player at mid range
			var want := 11.0
			if dist > want + 3.0:
				move = flat.normalized() * 5.0
			elif dist < want - 4.0:
				move = -flat.normalized() * 4.5
			else:
				move = flat.normalized().rotated(Vector3.UP, PI * 0.5) * _strafe * 4.0
			var next_pos := global_position + move.normalized() * 2.0
			if Vector2(next_pos.x - arena_center.x, next_pos.z - arena_center.z).length() > arena_radius - 2.0:
				_strafe *= -1.0
				move = (arena_center - global_position).normalized() * 4.0
			_next_attack -= delta
			if _next_attack <= 0.0:
				_choose_attack(dist)
		"windup":
			if _t > 0.5:
				_state = "idle"
				_t = 0.0
				_next_attack = randf_range(1.6, 2.4) if phase < 3 else randf_range(1.0, 1.6)
		"dash":
			var k: float = clamp(_t / 0.45, 0.0, 1.0)
			var p := _dash_from.lerp(_dash_to, k)
			p.y = _dash_from.y + sin(k * PI) * 3.0
			velocity = (p - global_position) / max(delta, 0.001)
			if k >= 1.0:
				velocity = Vector3.ZERO
				_set_jets(false)
				_state = "idle"
				_t = 0.0
				_next_attack = 0.6
				FX.ring(global_position + Vector3.UP * 0.1, Color(1.0, 0.6, 0.2), 3.5, 0.35)
			move_and_slide()
			_model.speed = 0.0
			_model.grounded = false
			return
	var hv := Vector3(velocity.x, 0, velocity.z).lerp(move, clamp(delta * 6.0, 0.0, 1.0))
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	_model.speed = hv.length()
	_model.grounded = is_on_floor()
	# Fell off his own platform? His jets bring him back.
	if global_position.y < arena_center.y - 4.0:
		global_position = arena_center + Vector3(0, 1.0, 0)
		velocity = Vector3.ZERO
		FX.ring(global_position, Color(1.0, 0.6, 0.2), 4.0, 0.4)

func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length() < 0.05:
		return
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir.x, dir.z), clamp(rate * delta, 0.0, 1.0))

func _choose_attack(dist: float) -> void:
	_attack_index += 1
	var pattern := ["burst", "grenades", "burst", "dash"]
	if phase >= 2:
		pattern = ["burst", "dash", "grenades", "burst", "charged"]
	var kind: String = pattern[_attack_index % pattern.size()]
	if dist < 4.0:
		kind = "dash"
	_t = 0.0
	match kind:
		"burst":
			_burst = 5 if phase == 1 else 7
			_burst_t = 0.3
			_state = "windup"
			Game.say("Korr", ["Hold still, courier.", "Suppressing fire!", "You're trespassing on company property."].pick_random())
		"grenades":
			_throw_grenades()
			_state = "windup"
		"charged":
			_charged_shot()
			_state = "windup"
		"dash":
			_start_dash()

func _fire_round() -> void:
	var from: Vector3 = _gun.get_node("Muzzle").global_position
	var aim := _player.global_position + Vector3(0, 1.0, 0) + _player.velocity * 0.25
	var dir := (aim - from).normalized()
	dir = (dir + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * 0.03).normalized()
	var p := Projectile.spawn(get_parent(), from, dir * 36.0, 8.0, "blaster", "enemy", Color(1.0, 0.45, 0.15))
	p.exclude = [get_rid()]
	p.life = 2.0
	FX.flash(from, Color(1.0, 0.6, 0.2), 0.18, 0.05)
	Sfx.play_at("blaster", from, -2.0, 0.7)

func _charged_shot() -> void:
	FX.flash(_gun.get_node("Muzzle").global_position, Color(1.0, 0.4, 0.15), 0.6, 0.5)
	Sfx.play_at("phaser", global_position, 0.0, 0.5)
	get_tree().create_timer(0.55, false).timeout.connect(func():
		if _dead or _player == null:
			return
		var from: Vector3 = _gun.get_node("Muzzle").global_position
		var dir := (_player.global_position + Vector3.UP - from).normalized()
		var p := Projectile.spawn(get_parent(), from, dir * 26.0, 22.0, "plasma", "enemy", Color(1.0, 0.35, 0.1))
		p.exclude = [get_rid()]
		p.explode_radius = 2.8
		p.life = 3.0
		Sfx.play_at("explode", from, -6.0, 1.6))

func _throw_grenades() -> void:
	var count := 3 if phase == 1 else 5
	Game.say("Korr", ["Fire in the hole!", "Catch."].pick_random())
	for i in count:
		var target := _player.global_position + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-4.5, 4.5))
		if i == 0:
			target = _player.global_position + _player.velocity * 0.8
		target.y = Terrain.height_at(target.x, target.z) + 0.1
		var from := global_position + Vector3(0, 2.6, 0)
		var flight := 1.1 + i * 0.15
		var g := 16.0
		var vel := (target - from) / flight
		vel.y = (target.y - from.y + 0.5 * g * flight * flight) / flight
		var p := Projectile.spawn(get_parent(), from, vel, 16.0, "mortar", "enemy", Color(1.0, 0.5, 0.2))
		p.gravity = g
		p.life = flight + 1.0
		p.explode_radius = 3.0
		p.exclude = [get_rid()]
		var marker := Build.cyl(get_parent(), 3.0, 0.05, Build.glow(Color(1.0, 0.35, 0.15, 0.45), 2.0), target + Vector3.UP * 0.05, Vector3.ZERO, -1.0, 24)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.target_marker = marker
	_model.attack(0)
	Sfx.play_at("crossbow", global_position, 0.0, 0.6)

func _start_dash() -> void:
	var a := randf() * TAU
	var r := randf_range(arena_radius * 0.35, arena_radius * 0.75)
	_dash_from = global_position
	_dash_to = arena_center + Vector3(cos(a) * r, 0, sin(a) * r)
	_dash_to.y = arena_center.y
	_state = "dash"
	_t = 0.0
	_set_jets(true)
	Sfx.play_at("boost", global_position, 2.0, 0.7)

func _set_jets(on: bool) -> void:
	for j in _jets:
		j.visible = on

func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var head := global_position + Vector3.UP * 3.4
	if shield > 0.0:
		var mult := 3.0 if kind.begins_with("wrench") else 0.08
		shield -= amount * mult
		get_tree().call_group("hud", "damage_number", head, amount * mult, mult > 1.0)
		Sfx.play_at("shield" if mult < 1.0 else "clang", global_position, -2.0)
		if shield <= 0.0:
			shield = 0.0
			_barrier.visible = false
			_stun = 3.5
			_burst = 0
			FX.explosion(global_position + Vector3.UP * 1.5, 4.0, Color(1.0, 0.6, 0.2))
			Game.say("Pip", "Barrier's cracked! He's reeling - unload on him!")
		return
	var mult2 := 1.5 if _stun > 0.0 else 1.0
	hp -= amount * mult2
	FX.hit_flash(self)
	_model.hurt()
	get_tree().call_group("hud", "damage_number", head, amount * mult2, mult2 > 1.0)
	Sfx.play_at("clang" if kind.begins_with("wrench") else "hit", global_position, -2.0)
	if phase == 1 and hp <= max_hp * 0.6:
		phase = 2
		phase_changed.emit(2)
		call_drones.emit(2)
	elif phase == 2 and hp <= max_hp * 0.3:
		phase = 3
		_raise_barrier()
		phase_changed.emit(3)
	if hp <= 0.0:
		_beaten()

func _raise_barrier() -> void:
	shield = max_shield
	_barrier.visible = true
	_state = "idle"
	_next_attack = 1.0
	Sfx.play("shield", 0.0, 0.5)
	call_drones.emit(2)

## Korr doesn't die: he drops to a knee, then bails out. He'll be back.
func _beaten() -> void:
	_dead = true
	hp = 0.0
	_burst = 0
	remove_from_group("damageable")
	remove_from_group("boss")
	_barrier.visible = false
	_set_jets(false)
	Game.add_xp(400)
	Game.enemies_defeated += 1
	FX.explosion(global_position + Vector3.UP * 1.5, 3.0)
	_model.aiming = false
	_model.speed = 0.0
	var t := create_tween()
	t.tween_property(_model.hips, "position:y", 0.6, 0.4)
	t.parallel().tween_property(_model.torso, "rotation:x", 0.5, 0.4)
	defeated.emit()

## Called by the level once the post-fight exchange is over.
func escape() -> void:
	_set_jets(true)
	Sfx.play("boost", 0.0, 0.6)
	_model.hips.position.y = 0.95
	_model.torso.rotation.x = 0.0
	var t := create_tween()
	t.tween_property(self, "global_position", global_position + Vector3(0, 6, 0), 0.8).set_ease(Tween.EASE_IN)
	t.tween_property(self, "global_position", global_position + Vector3(40, 60, -80), 2.0).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)
