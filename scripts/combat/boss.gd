class_name Boss
extends CharacterBody3D
## The Krell Excavator: a mining machine on caterpillar tracks. Mortar barrages, drill charges and shockwaves.
## Below half health it raises a phase shield that only the phaser can break quickly.

signal defeated
signal phase_changed(phase: int)

var display_name := "KRELL EXCAVATOR"
var max_hp := 1200.0
var hp := 1200.0
var shield := 0.0
var max_shield := 140.0
var shield_hint := "PHASE SHIELD  -  use the phaser (3)"
var hit_radius := 2.6
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 22.0

var _player: Player
var _model: Node3D
var _body: Node3D
var _drill: Node3D
var _tracks: Array[TrackRun] = []
var _was := Vector3.INF
var _was_yaw := 0.0
var _shield_mesh: MeshInstance3D
var _eye: MeshInstance3D
var _state := "idle"
var _t := 0.0
var _next_attack := 2.0
var _attack_index := 0
var _charge_dir := Vector3.ZERO
var _anim := 0.0
var _wave_r := -1.0
var _wave_hit := false
var _wave: MeshInstance3D
var _wave_origin := Vector3.ZERO
var _stun := 0.0
var _dead := false
var _hits_charge := false

func _ready() -> void:
	add_to_group("boss")
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 2.2
	cap.height = 5.0
	cs.shape = cap
	cs.position.y = 2.6
	add_child(cs)
	_build()

## The machine itself, standing at the origin of `root`: for the fight, and for the ones that lie about in Kaldra's dust.
static func assemble(root: Node3D, palette := {}) -> Dictionary:
	Models.skin(root, "boss_excavator", "chassis", palette)
	var body := Build.pivot(root, Vector3(0, 3.2, 0))
	Models.skin(body, "boss_excavator", "body", palette)
	var drill := Build.pivot(body, Vector3(0, -0.2, 2.3))
	Models.skin(drill, "boss_excavator", "drill", palette)
	var tracks: Array[TrackRun] = []
	for side in [-1.0, 1.0]:
		tracks.append(TrackRun.make(root, "boss_excavator", Vector3(2.75 * side, 1.18, 0), 1.95, 1.0, palette))
	return {"body": body, "drill": drill, "tracks": tracks}

func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	var parts := assemble(_model)
	_body = parts["body"]
	_drill = parts["drill"]
	_tracks = parts["tracks"]
	_eye = Build.box(_body, Vector3(1.8, 0.35, 0.1), Build.glow(Color(1.0, 0.45, 0.15), 4.0), Vector3(0, 1.3, 1.92))
	# Exhaust and warning lights
	for side in [-1, 1]:
		Build.light(_body, Vector3(1.85 * side, 0.4, 2.0), Color(1.0, 0.5, 0.2), 1.5, 6.0)
	# Phase shield (hidden until phase 2)
	_shield_mesh = Ward.bubble(self, 4.2, Color(0.3, 0.8, 1.0), Vector3(0, 3.0, 0), Vector3(1.0, 0.86, 1.0))
	_shield_mesh.visible = false

func activate() -> void:
	active = true
	_next_attack = 2.5
	Sfx.play("alarm", -2.0, 0.7)

func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim += delta
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -1.0
	_update_wave(delta)
	if not active or _player.dead:
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		_animate(0.0)
		return
	var to := _player.global_position - global_position
	to.y = 0
	var move := Vector3.ZERO
	_t += delta
	if _stun > 0.0:
		_stun -= delta
		_body.rotation.z = sin(_anim * 30.0) * 0.03
		_eye.visible = fmod(_anim, 0.3) < 0.15
		if _stun <= 0.0:
			_eye.visible = true
	else:
		match _state:
			"idle":
				_face(to, delta, 1.5)
				if to.length() > 9.0:
					move = to.normalized() * 2.2
				_next_attack -= delta
				if _next_attack <= 0.0:
					_choose_attack(to.length())
			"barrage":
				_face(to, delta, 1.5)
				if _t > 0.6 and _t - delta <= 0.6:
					_fire_barrage()
				if _t > 2.2:
					_end_attack()
			"charge_windup":
				_face(to, delta, 3.0)
				_drill.rotation.z += delta * 30.0
				if _t > 1.1:
					_state = "charge"
					_t = 0.0
					_charge_dir = Basis(Vector3.UP, _model.rotation.y) * Vector3(0, 0, 1)
					_hits_charge = false
					Sfx.play_at("boost", global_position, 2.0, 0.5)
			"charge":
				_drill.rotation.z += delta * 40.0
				move = _charge_dir * 16.0
				if not _hits_charge and _player.global_position.distance_to(global_position + Vector3.UP * 1.0) < 4.2:
					_hits_charge = true
					_player.take_damage(20.0, global_position, "drill")
				if _t > 1.2 or global_position.distance_to(arena_center) > arena_radius:
					FX.sparks(global_position + _charge_dir * 3.0 + Vector3.UP, Color(1, 0.7, 0.3), 20, 8.0)
					_end_attack()
			"slam_windup":
				_body.position.y = 3.2 + clamp(_t / 0.9, 0.0, 1.0) * 1.2
				if _t > 0.9:
					_body.position.y = 3.2
					_wave_r = 0.5
					_wave_hit = false
					_wave_origin = global_position
					if is_instance_valid(_wave):
						_wave.queue_free()
					_wave = Danger.wave(get_parent(), global_position + Vector3.UP * 0.15, Color(1.0, 0.5, 0.2))
					FX.sparks(global_position + Vector3.UP * 0.3, Color(1, 0.7, 0.3), 30, 10.0)
					Sfx.play_at("explode", global_position, 2.0, 0.7)
					_player.shake(0.8)
					_end_attack()
	if is_on_wall() and _state == "charge":
		_end_attack()
	velocity.x = move.x
	velocity.z = move.z
	move_and_slide()
	# Keep inside the arena
	var off := global_position - arena_center
	off.y = 0
	if off.length() > arena_radius:
		global_position -= off.normalized() * (off.length() - arena_radius)
	_animate(Vector3(velocity.x, 0, velocity.z).length())

func _choose_attack(dist: float) -> void:
	var order := ["barrage", "charge_windup", "slam_windup"]
	# Up on a block no stamping reaches him, and he would be safe there for ever
	var high := _player.is_on_floor() and _player.global_position.y - global_position.y > 0.9
	if dist < 7.0:
		_state = "barrage" if high else "slam_windup"
	else:
		_state = order[_attack_index % order.size()]
		_attack_index += 1
	_t = 0.0
	if _state == "charge_windup":
		Sfx.play_at("alarm", global_position, -2.0, 1.2)

func _end_attack() -> void:
	_state = "idle"
	_t = 0.0
	_next_attack = randf_range(2.0, 2.8) if phase == 1 else randf_range(1.3, 2.0)

func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length() < 0.1:
		return
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir.x, dir.z), clamp(rate * delta, 0.0, 1.0))

func _fire_barrage() -> void:
	var count := 5 if phase == 1 else 8
	for i in count:
		var target := _player.global_position + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
		if i == 0:
			target = _player.global_position + _player.velocity * 0.9
		target = Danger.under(self, target) + Vector3.UP * 0.1
		var from := _body.global_position + Vector3(randf_range(-1.3, 1.3), 2.0, -1.2)
		var flight := 1.4 + i * 0.12
		var g := 14.0
		var vel := (target - from) / flight
		vel.y = (target.y - from.y + 0.5 * g * flight * flight) / flight
		var p := Projectile.spawn(get_parent(), from, vel, 13.0, "mortar", "enemy", Color(1.0, 0.45, 0.2))
		p.gravity = g
		p.life = flight + 1.0
		p.explode_radius = 2.7
		p.exclude = [get_rid()]
		var marker := Danger.circle(get_parent(), target + Vector3.UP * 0.05, 2.7, Color(1.0, 0.3, 0.15), flight)
		p.target_marker = marker
	Sfx.play_at("crossbow", global_position, 2.0, 0.5)

func _update_wave(delta: float) -> void:
	if _wave_r < 0.0:
		return
	_wave_r += delta * 12.0
	if is_instance_valid(_wave):
		_wave.scale = Vector3(_wave_r, 1.4, _wave_r)
	if _player and not _wave_hit:
		var d := Vector2(_player.global_position.x - _wave_origin.x, _player.global_position.z - _wave_origin.z).length()
		if abs(d - _wave_r) < 1.2 and _player.global_position.y - Terrain.height_at(_player.global_position.x, _player.global_position.z) < 0.9:
			_wave_hit = true
			_player.take_damage(15.0, _wave_origin, "shockwave")
	if _wave_r > 18.0:
		_wave_r = -1.0
		if is_instance_valid(_wave):
			_wave.queue_free()

func _animate(speed: float) -> void:
	# Each track goes as far as the ground under it went by: one forward and one back when it turns on the spot
	if _was != Vector3.INF:
		var ahead := (global_position - _was).dot(Basis(Vector3.UP, _model.rotation.y) * Vector3.BACK)
		var turned := wrapf(_model.rotation.y - _was_yaw, -PI, PI) * 2.75
		for i in 2:
			var by := ahead + turned * (1.0 if i == 0 else -1.0)
			if absf(by) > 0.0004:
				_tracks[i].roll(by)
	_was = global_position
	_was_yaw = _model.rotation.y
	if _state != "slam_windup":
		_body.position.y = 3.2 + sin(_anim * 2.0) * 0.04 + sin(_anim * 31.0) * 0.012 * minf(speed, 4.0)
	if _shield_mesh.visible:
		_shield_mesh.rotation.y += 0.01

func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var head := global_position + Vector3.UP * 5.0
	if shield > 0.0:
		var mult := 4.0 if kind == "phaser" else 0.15
		shield -= amount * mult
		Ward.struck(_shield_mesh, from)
		get_tree().call_group("hud", "damage_number", head, amount * mult, false)
		Sfx.play_at("shield", global_position, -2.0)
		if shield <= 0.0:
			shield = 0.0
			Ward.down(_shield_mesh)
			_stun = 4.0
			FX.explosion(global_position + Vector3.UP * 3.0, 6.0, Color(0.4, 0.8, 1.0))
			Game.say("Pip", "Shield's down and it's stunned! Hit it with everything!")
		return
	var mult2 := 1.5 if _stun > 0.0 else 1.0
	hp -= amount * mult2
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", head, amount * mult2, mult2 > 1.0)
	Sfx.play_at("clang" if kind.begins_with("hammer") else "hit", global_position, -2.0)
	if phase == 1 and hp <= max_hp * 0.5:
		phase = 2
		_raise_shield()
	if hp <= 0.0:
		_die()

func _raise_shield() -> void:
	shield = max_shield
	Ward.up(_shield_mesh)
	_state = "idle"
	_next_attack = 1.5
	Sfx.play("shield", 0.0, 0.6)
	phase_changed.emit(2)

func _die() -> void:
	_dead = true
	remove_from_group("damageable")
	remove_from_group("boss")
	for i in 6:
		get_tree().create_timer(i * 0.25, false).timeout.connect(func():
			FX.explosion(global_position + Vector3(randf_range(-2, 2), randf_range(1, 5), randf_range(-2, 2)), 4.0))
	Game.add_xp(300)
	Rogues.beat("excavator")
	var parent := get_parent()
	get_tree().create_timer(1.6, false).timeout.connect(func():
		for i in 6:
			Pickup.drop(parent, global_position + Vector3.UP * 2.0, "credits", 12)
		Pickup.drop(parent, global_position + Vector3.UP * 2.0, "health", 40)
		defeated.emit()
		var t := create_tween()
		# The body drops on to its own tracks, and the drill goes down on its nose
		t.tween_property(_body, "position:y", 2.75, 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(_body, "rotation", Vector3(0.13, 0.0, 0.1), 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_eye.visible = false
		collision_layer = 1)
