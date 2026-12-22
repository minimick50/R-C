class_name ForgeTitan
extends Node3D
## The Forge Titan: the Builders' foundry-keeper, fifteen metres of stone and brass standing waist-deep
## in the Great Forge's slag pit. Chairwoman Crane has driven Krell override clamps into it and works it
## from orbit like a puppet. Its stone hide turns every shot. The clamps only come out to a Grav Sling
## well's collapse: rip them all and the Titan drops to one knee, chest-core open, for a few seconds.
## Phase 1: hammer slams (watch the red marker) and slag lobs. Phase 2 (two thirds health): new
## clamps, Krell reinforcements, and a forge-beam that sweeps the floor (jump it). Phase 3 (one
## third): three clamps, and every slam sends out a shockwave ring.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const MAX_HP := 2700.0
const EXPOSED_TIME := 7.0
const SLOTS := {
	"shoulder_l": Vector3(-5.6, 12.6, 1.2), "shoulder_r": Vector3(5.6, 12.6, 1.2),
	"chest_l": Vector3(-2.4, 10.2, 2.9), "chest_r": Vector3(2.4, 10.2, 2.9), "head": Vector3(0, 16.4, 2.4),
}
const PHASE_CLAMPS := [["shoulder_l", "shoulder_r"], ["chest_l", "chest_r", "head"], ["shoulder_l", "shoulder_r", "head"]]

var display_name := "THE FORGE TITAN"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "OVERRIDE CLAMPS  -  Grav Sling wells"
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 28.0
var floor_y := 0.0
var exposed := false

var _player: Player
var _rig: Node3D
var _torso: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _core: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _seams: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _body: StaticBody3D
var _core_target: Node3D
var _clamps: Array = []
var _anim := 0.0
var _state := "idle"
var _state_t := 0.0
var _attack_i := 0
var _exposed_t := 0.0
var _dead := false
var _hint_t := 0.0
var _waves: Array = []
var _beam: Node3D
var _beam_mesh: MeshInstance3D
var _beam_from := 0.0
var _beam_to := 0.0
var _beam_hit := false
var _slam_arm := 0
var _base_pos := Vector3.ZERO

class CoreTarget extends Node3D:
	## The chest-core: passes hits to the Titan, which ignores them unless it's kneeling.
	var boss: ForgeTitan
	var hit_radius := 2.4
	var forwarder := true
	func take_damage(amount: float, from: Vector3, kind := "") -> void:
		boss.take_damage(amount, from, kind)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead
	func seeker_aim_point() -> Vector3:
		return global_position

class Clamp extends Node3D:
	## A Krell override clamp spiked into the Titan's hide. Only a grav-well collapse close by tears it out.
	var boss: ForgeTitan
	var slot := ""
	var hit_radius := 1.6
	var torn := false
	func take_damage(_amount: float, from: Vector3, kind := "") -> void:
		if torn or boss == null:
			return
		if kind == "grav" and from.distance_to(global_position) < 7.0:
			boss._tear(self)
			return
		boss._clamp_resists(self, kind)

func _ready() -> void:
	add_to_group("boss")
	_base_pos = arena_center + Vector3(0, 0, -(arena_radius - 6.0))
	_build()

func _build() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_rig.global_position = _base_pos
	var stone := Build.mat(Color(0.36, 0.31, 0.29), 0.85, 0.1)
	var stone2 := Build.mat(Color(0.27, 0.24, 0.24), 0.9, 0.05)
	var brass := Build.mat(Color(0.82, 0.6, 0.3), 0.3, 0.85)
	var dim := Build.mat(Color(0.5, 0.12, 0.08), 0.5)
	# Legs, sunk into the slag
	for side in [-1, 1]:
		Build.box(_rig, Vector3(3.2, 6.0, 3.4), stone2, Vector3(2.6 * side, 2.4, -0.5))
		Build.box(_rig, Vector3(3.4, 0.6, 3.6), brass, Vector3(2.6 * side, 4.6, -0.5))
	_torso = Build.pivot(_rig, Vector3(0, 6.0, 0))
	Build.box(_torso, Vector3(6.0, 2.0, 4.0), stone2, Vector3(0, 0.6, 0))
	Build.box(_torso, Vector3(9.0, 7.0, 5.0), stone, Vector3(0, 4.6, 0))
	Build.box(_torso, Vector3(9.3, 0.6, 5.3), brass, Vector3(0, 1.4, 0))
	Build.box(_torso, Vector3(9.3, 0.6, 5.3), brass, Vector3(0, 7.8, 0))
	Build.box(_torso, Vector3(5.2, 4.4, 0.5), brass, Vector3(0, 4.4, 2.55))
	_core = Build.sphere(_torso, 1.6, dim, Vector3(0, 4.2, 2.6), Vector3(1, 1, 0.55), 18)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		var s1 := Build.box(_torso, Vector3(0.3, 6.0, 0.3), dim, Vector3(3.4 * side, 4.6, 2.55))
		_seams.append(s1)
		Build.sphere(_torso, 2.4, stone, Vector3(5.6 * side, 6.6, 0), Vector3.ONE, 14)
		Build.torus(_torso, 2.0, 2.5, brass, Vector3(5.6 * side, 6.6, 0), Vector3(0, 0, 90))
		var arm := Build.pivot(_torso, Vector3(5.8 * side, 6.4, 0))
		Build.box(arm, Vector3(2.2, 4.6, 2.2), stone, Vector3(0, -2.6, 0))
		Build.torus(arm, 1.0, 1.35, brass, Vector3(0, -4.9, 0))
		Build.box(arm, Vector3(2.0, 3.8, 2.0), stone2, Vector3(0, -6.8, 0.6))
		Build.box(arm, Vector3(3.0, 2.4, 3.0), stone, Vector3(0, -9.2, 0.8))
		var s2 := Build.box(arm, Vector3(0.25, 4.0, 0.25), dim, Vector3(0, -6.8, 1.65))
		_seams.append(s2)
		_arms.append(arm)
	_head = Build.pivot(_torso, Vector3(0, 8.4, 0.4))
	Build.box(_head, Vector3(4.0, 3.6, 3.8), stone, Vector3(0, 1.8, 0))
	Build.box(_head, Vector3(4.3, 0.6, 4.1), brass, Vector3(0, 3.5, 0))
	Build.box(_head, Vector3(3.2, 1.6, 0.4), stone2, Vector3(0, 1.2, 1.95))
	for side in [-1, 1]:
		_eyes.append(Build.box(_head, Vector3(1.0, 0.35, 0.2), Build.glow(Color(1.0, 0.25, 0.15), 5.0), Vector3(0.85 * side, 2.2, 1.95)))
	# A brass crown-ring behind the head, the Builders' mark
	var halo := Build.torus(_head, 3.0, 3.4, brass, Vector3(0, 2.4, -2.2), Vector3(90, 0, 0))
	halo.name = "Halo"
	_light = Build.light(_rig, Vector3(0, 10.0, 5.0), Color(1.0, 0.35, 0.2), 3.0, 22.0)
	_body = StaticBody3D.new()
	_body.collision_layer = 8
	_body.collision_mask = 0
	_rig.add_child(_body)
	Build.collider_box(_body, Vector3(9.0, 9.0, 5.0), Vector3(0, 10.6, 0))
	Build.collider_box(_body, Vector3(8.0, 6.0, 4.0), Vector3(0, 3.0, -0.5))
	Build.collider_box(_body, Vector3(4.0, 3.6, 3.8), Vector3(0, 16.6, 0.4))
	_core_target = CoreTarget.new()
	_core_target.boss = self
	_torso.add_child(_core_target)
	_core_target.position = Vector3(0, 4.2, 3.0)
	_core_target.add_to_group("damageable")
	_beam = Node3D.new()
	add_child(_beam)
	_beam.global_position = Vector3(_base_pos.x, floor_y + 0.8, _base_pos.z + 3.0)
	_beam_mesh = Build.box(_beam, Vector3(0.5, 0.5, arena_radius * 2.2), Build.glow(Color(1.0, 0.45, 0.15), 4.0), Vector3(0, 0, arena_radius * 1.1))
	_beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_drive_clamps(PHASE_CLAMPS[0], false)

## Where the level points markers at during the fight.
func titan_position() -> Vector3:
	return _rig.global_position + Vector3(0, 10.0, 0)

func core_position() -> Vector3:
	return _core_target.global_position

func clamp_positions() -> Array:
	var out := []
	for c in _clamps:
		if is_instance_valid(c) and not c.torn:
			out.append(c.global_position)
	return out

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("engine", titan_position(), 4.0, 0.35)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

# ------------------------------------------------------------------ clamps
func _drive_clamps(slots: Array, loud: bool) -> void:
	for c in _clamps:
		if is_instance_valid(c):
			c.queue_free()
	_clamps.clear()
	var krell := Build.mat(Color(0.95, 0.72, 0.15), 0.4, 0.5)
	var dark := Build.mat(Color(0.12, 0.12, 0.14), 0.5, 0.6)
	for slot in slots:
		var c := Clamp.new()
		c.boss = self
		c.slot = slot
		_torso.add_child(c)
		c.position = SLOTS[slot] - Vector3(0, 6.0, 0)
		Build.box(c, Vector3(1.6, 1.6, 1.0), krell, Vector3.ZERO)
		Build.box(c, Vector3(1.7, 0.3, 1.05), dark, Vector3(0, 0.3, 0))
		for k in 4:
			var a := k * TAU / 4.0 + PI * 0.25
			Build.cyl(c, 0.12, 1.4, dark, Vector3(cos(a) * 0.6, sin(a) * 0.6, -0.6), Vector3(90, 0, 0), 0.02, 6)
		var lamp := Build.sphere(c, 0.28, Build.glow(Color(1.0, 0.2, 0.15), 5.0), Vector3(0, 0, 0.55), Vector3.ONE, 8)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.light(c, Vector3(0, 0, 1.0), Color(1.0, 0.3, 0.2), 1.2, 5.0)
		var hit_body := StaticBody3D.new()
		hit_body.collision_layer = 8
		hit_body.collision_mask = 0
		c.add_child(hit_body)
		Build.collider_box(hit_body, Vector3(2.4, 2.4, 1.8), Vector3.ZERO)
		c.add_to_group("damageable")
		_clamps.append(c)
		if loud:
			var end := c.position
			c.position = end + Vector3(0, 14.0, 6.0)
			var tw := c.create_tween()
			tw.tween_property(c, "position", end, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				if is_instance_valid(c):
					FX.sparks(c.global_position, Color(1.0, 0.7, 0.3), 16, 6.0)
					Sfx.play_at("clang", c.global_position, 2.0, 0.6))
	shield = 1.0
	max_shield = 1.0
	_set_eyes(false)

func _clamps_left() -> int:
	var n := 0
	for c in _clamps:
		if is_instance_valid(c) and not c.torn:
			n += 1
	return n

func _tear(c: Clamp) -> void:
	if _dead or not active or exposed:
		return
	c.torn = true
	c.remove_from_group("damageable")
	for ch in c.get_children():
		if ch is StaticBody3D:
			(ch as StaticBody3D).collision_layer = 0
	var start := c.global_position
	var away := (start - titan_position())
	away.y = 0.0
	away = away.normalized() * 6.0 + Vector3(0, 4.0, 4.0)
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", start + away, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "rotation", Vector3(2.5, 1.8, 0.9), 0.5)
	tw.tween_callback(func():
		FX.explosion(c.global_position, 1.8, Color(1.0, 0.7, 0.3))
		c.queue_free())
	FX.sparks(start, Color(1.0, 0.75, 0.3), 30, 9.0)
	FX.flash(start, Color(1.0, 0.8, 0.5), 2.0, 0.2)
	Sfx.play_at("clang", start, 4.0, 0.45)
	Sfx.play_at("explode", start, -2.0, 1.2)
	var left := _clamps_left()
	shield = float(left) / float(maxi(1, _clamps.size()))
	if left == 0:
		_kneel()
	elif _hint_t <= 4.0:
		_hint_t = 7.0
		Game.say("Pip", ["Clamp's out! %d to go!" % left, "That's one! It's still twitching - %d more!" % left].pick_random())

func _clamp_resists(c: Clamp, kind: String) -> void:
	FX.sparks(c.global_position, Color(1.0, 0.8, 0.4), 4, 3.0)
	if kind == "grav_tick" or (kind == "grav"):
		if _hint_t <= 0.0:
			_hint_t = 6.0
			Game.say("Pip", "Closer! The well has to collapse right on top of the clamp.")
		return
	if _hint_t <= 0.0:
		_hint_t = 8.0
		Game.say("Pip", "Those clamps are bolted deep. Grav Sling - drop a well right on one and let it collapse!" if Game.weapons.has("grav") else "Nothing we've got is pulling those clamps out.")

func _kneel() -> void:
	exposed = true
	shield = 0.0
	_exposed_t = EXPOSED_TIME
	_beam.visible = false
	_set_state("kneel")
	var tw := create_tween()
	tw.tween_property(_rig, "global_position", _base_pos + Vector3(0, -4.0, 1.5), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_torso, "rotation:x", 0.35, 0.6)
	tw.tween_callback(func():
		FX.ring(Vector3(_base_pos.x, floor_y + 0.2, _base_pos.z + 4.0), Color(1.0, 0.6, 0.2), 10.0, 0.5)
		Sfx.play("explode", 0.0, 0.5)
		if _player:
			_player.shake(0.7))
	_core.material_override = Build.glow(Color(1.0, 0.75, 0.3), 5.0)
	_light.light_color = Color(1.0, 0.8, 0.4)
	_set_eyes(false)
	if _hint_t <= 2.0:
		_hint_t = 10.0
		Game.say("Pip", ["It's down! The core - hit the core with everything!", "Clamps are out - it's kneeling! Chest-core, now!", "Seven seconds, Jax! Light that core up!"].pick_random())

func _stand(new_clamps: bool) -> void:
	exposed = false
	_core.material_override = Build.mat(Color(0.5, 0.12, 0.08), 0.5)
	_light.light_color = Color(1.0, 0.35, 0.2)
	var tw := create_tween()
	tw.tween_property(_rig, "global_position", _base_pos, 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_torso, "rotation:x", 0.0, 0.8)
	_set_state("idle")
	if new_clamps:
		_drive_clamps(PHASE_CLAMPS[phase - 1], true)
		Game.say("Crane", ["(over the Krell band) Re-clamp it. Keep it on its feet.", "(over the Krell band) Fresh clamps. Bill the courier.", "(over the Krell band) Again. It obeys, or it's scrap."].pick_random())

func _set_eyes(free: bool) -> void:
	var col := Color(0.55, 0.85, 1.0) if free else Color(1.0, 0.25, 0.15)
	for e in _eyes:
		e.material_override = Build.glow(col, 5.0)

# ------------------------------------------------------------------ frame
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
	var halo: Node3D = _head.get_node("Halo")
	halo.rotation.z += delta * (0.2 if not _dead else 0.6)
	if _dead:
		return
	_core.scale = Vector3(1, 1, 0.55) * (1.0 + sin(_anim * (6.0 if exposed else 2.0)) * 0.08)
	if exposed:
		_exposed_t -= delta
		if _exposed_t <= 0.0:
			_stand(true)
		return
	# Head and torso track Jax
	var to := _player.global_position - _rig.global_position
	var want_yaw := clampf(atan2(to.x, to.z), -0.6, 0.6)
	_rig.rotation.y = lerp_angle(_rig.rotation.y, want_yaw, clampf(delta * 1.5, 0.0, 1.0))
	_head.rotation.x = sin(_anim * 0.7) * 0.05
	match _state:
		"idle":
			for a in _arms:
				a.rotation.x = lerpf(a.rotation.x, sin(_anim * 0.8 + a.position.x) * 0.08, clampf(delta * 3.0, 0.0, 1.0))
			var wait := 2.4 if phase == 1 else (1.9 if phase == 2 else 1.5)
			if active and _state_t > wait:
				_choose_attack()
		"slam_wind":
			var arm: Node3D = _arms[_slam_arm]
			arm.rotation.x = lerpf(arm.rotation.x, -2.4, clampf(delta * 4.0, 0.0, 1.0))
			if _state_t > 1.2:
				_set_state("slam")
		"slam":
			var arm2: Node3D = _arms[_slam_arm]
			arm2.rotation.x = lerpf(arm2.rotation.x, 0.9, clampf(delta * 14.0, 0.0, 1.0))
			if _state_t > 0.9:
				_set_state("idle")
		"slag":
			for a in _arms:
				a.rotation.x = lerpf(a.rotation.x, -1.2, clampf(delta * 5.0, 0.0, 1.0))
			if _state_t > 1.8:
				_set_state("idle")
		"sweep":
			_update_sweep()
	# Nobody climbs into the slag pit: anything too close gets shoved back out
	var rel := _player.global_position - _base_pos
	if Vector2(rel.x, rel.z).length() < 6.5 and rel.y < 18.0:
		var out := Vector3(rel.x, 0, rel.z + 3.0)
		_player.velocity = out.normalized() * 10.0 + Vector3.UP * 4.0

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["slam", "slag", "slam", "slag"]
	elif phase == 2:
		pattern = ["slam", "sweep", "slag", "slam", "sweep"]
	else:
		pattern = ["sweep", "slam", "slag", "sweep", "slam", "slag"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"slam":
			_begin_slam()
		"slag":
			_slag()
		"sweep":
			_begin_sweep()

func _floor_point(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	if flat.length() > arena_radius - 1.5:
		flat = flat.normalized() * (arena_radius - 1.5)
	var q := Vector3(arena_center.x + flat.x, floor_y + 0.05, arena_center.z + flat.y)
	if Vector2(q.x - _base_pos.x, q.z - _base_pos.z).length() < 8.0:
		q.z = _base_pos.z + 8.0
	return q

func _begin_slam() -> void:
	_slam_arm = 0 if (_player.global_position.x < _base_pos.x) else 1
	_set_state("slam_wind")
	var at := _floor_point(_player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.5)
	var marker := Build.cyl(get_parent(), 4.0, 0.05, Build.glow(Color(1.0, 0.25, 0.15, 0.55), 2.5), at + Vector3.UP * 0.06, Vector3.ZERO, -1.0, 24)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Sfx.play_at("alarm", titan_position(), -2.0, 0.6)
	var fist := Build.box(get_parent(), Vector3(3.2, 2.6, 3.2), Build.mat(Color(0.36, 0.31, 0.29), 0.85, 0.1), at + Vector3(0, 30.0, 0))
	fist.visible = false
	get_tree().create_timer(1.15, false).timeout.connect(func():
		if not is_instance_valid(fist):
			return
		fist.visible = not _dead
		var tw := fist.create_tween()
		tw.tween_property(fist, "global_position", at + Vector3(0, 1.3, 0), 0.22).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			if is_instance_valid(marker):
				marker.queue_free()
			if _dead or not is_inside_tree():
				fist.queue_free()
				return
			FX.explosion(at + Vector3.UP * 0.5, 3.5, Color(1.0, 0.55, 0.2))
			FX.ring(at + Vector3.UP * 0.1, Color(1.0, 0.5, 0.2), 5.0, 0.4)
			Sfx.play_at("explode", at, 2.0, 0.6)
			if _player and not _player.dead:
				_player.shake(0.8)
				var d := Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length()
				if d < 4.2 and _player.global_position.y < floor_y + 2.0:
					_player.take_damage(24.0, at, "slam")
					_player.velocity += Vector3.UP * 7.0
			if phase >= 3:
				_spawn_wave(at)
		)
		tw.tween_interval(0.5)
		tw.tween_property(fist, "scale", Vector3.ONE * 0.05, 0.3)
		tw.tween_callback(fist.queue_free))

func _slag() -> void:
	_set_state("slag")
	Sfx.play_at("explode", titan_position(), -6.0, 0.35)
	var count := 3 if phase == 1 else (5 if phase == 2 else 7)
	for i in count:
		get_tree().create_timer(0.4 + i * 0.22, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null or exposed:
				return
			var hand: Node3D = _arms[i % 2]
			var from := hand.global_position + Vector3(0, -8.0, 2.0)
			var target := _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.6
			if i > 0:
				target += Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
			target = _floor_point(target)
			var marker := Build.cyl(get_parent(), 2.2, 0.05, Build.glow(Color(1.0, 0.5, 0.15, 0.5), 2.0), target + Vector3.UP * 0.07, Vector3.ZERO, -1.0, 18)
			marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tt := 1.3
			var g := 14.0
			var vel := (target - from) / tt + Vector3.UP * 0.5 * g * tt
			var p := Projectile.spawn(get_parent(), from, vel, 15.0, "mortar", "enemy", Color(1.0, 0.5, 0.15))
			p.gravity = g
			p.explode_radius = 2.4
			p.life = 3.0
			p.exclude = [_body.get_rid()]
			p.target_marker = marker
			Sfx.play_at("blaster", from, -4.0, 0.4))

func _begin_sweep() -> void:
	_set_state("sweep")
	var start_left := randf() > 0.5
	_beam_from = -1.15 if start_left else 1.15
	_beam_to = -_beam_from
	_beam.rotation.y = _beam_from
	_beam.visible = true
	_beam_hit = false
	_beam_mesh.scale = Vector3(0.2, 0.2, 1.0)
	Sfx.play_at("alarm", titan_position(), 0.0, 0.9)
	if not Game.flags.has("titan_sweep_hint"):
		Game.flags["titan_sweep_hint"] = true
		Game.say("Pip", "Forge-beam! It's sweeping the floor - jump it!")

func _update_sweep() -> void:
	# 0.9s of warning flicker, then a 2.6s sweep from one side to the other
	if _state_t < 0.9:
		_beam_mesh.scale = Vector3(0.2, 0.2, 1.0) * (1.0 if fmod(_state_t, 0.2) < 0.1 else 0.6)
		_beam_mesh.scale.z = 1.0
		return
	_beam_mesh.scale = Vector3(1.0, 1.0, 1.0)
	var k := clampf((_state_t - 0.9) / 2.6, 0.0, 1.0)
	_beam.rotation.y = lerpf(_beam_from, _beam_to, k)
	if int(_state_t * 10.0) % 3 == 0:
		Sfx.play_at("phaser", _beam.global_position, -10.0, 0.5)
	if not _beam_hit and _player and not _player.dead:
		var o := _beam.global_position
		var dir := _beam.global_basis * Vector3(0, 0, 1)
		var rel := _player.global_position - o
		var along := rel.dot(dir)
		var side := (rel - dir * along)
		side.y = 0.0
		if along > 0.0 and side.length() < 1.0 and _player.global_position.y < floor_y + 1.4:
			_beam_hit = true
			_player.take_damage(20.0, o, "beam")
			_player.velocity += Vector3.UP * 6.0
	if k >= 1.0:
		_beam.visible = false
		_set_state("idle")

func _spawn_wave(at: Vector3) -> void:
	var ring := Build.torus(get_parent(), 0.85, 1.0, Build.glow(Color(1.0, 0.55, 0.2, 0.85), 3.5), at + Vector3.UP * 0.15)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waves.append({"node": ring, "centre": at, "r": 2.0, "hit": false})

func _update_waves(delta: float) -> void:
	for w in _waves.duplicate():
		w["r"] += delta * 10.0
		var ring: MeshInstance3D = w["node"]
		var r: float = w["r"]
		ring.scale = Vector3(r, 1.4, r)
		if r > 18.0:
			ring.queue_free()
			_waves.erase(w)
			continue
		if _player == null or w["hit"] or _player.dead:
			continue
		var c: Vector3 = w["centre"]
		var d := Vector2(_player.global_position.x - c.x, _player.global_position.z - c.z).length()
		if absf(d - r) < 1.0 and _player.global_position.y < floor_y + 0.9:
			w["hit"] = true
			_player.take_damage(16.0, c, "shockwave")
			_player.velocity += Vector3.UP * 7.0

# ------------------------------------------------------------------ damage
func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var at := core_position()
	if not exposed:
		get_tree().call_group("hud", "damage_number", at + Vector3.UP * 2.0, 0.0, false)
		FX.sparks(at + (from - at).normalized() * 2.0, Color(0.8, 0.7, 0.6), 4, 3.0)
		Sfx.play_at("clang", at, -8.0, 0.6)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			Game.say("Pip", "It's solid stone, Jax! The yellow Krell clamps - rip them out with the Grav Sling and it'll go down." if Game.weapons.has("grav") else "It's solid stone!")
		return
	if kind.begins_with("grav"):
		amount *= 0.5
	hp = maxf(0.0, hp - amount)
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.6, amount, false)
	FX.sparks(at, Color(1.0, 0.8, 0.4), 6, 4.0)
	Sfx.play_at("clang" if kind.begins_with("wrench") else "hit", at, -2.0, 0.7)
	if hp <= 0.0:
		_fall()
		return
	var want := 1 if hp > MAX_HP * 0.6667 else (2 if hp > MAX_HP * 0.3333 else 3)
	if want > phase:
		phase = want
		_attack_i = 0
		_stand(true)
		phase_changed.emit(phase)
		call_reinforcements.emit()

func _fall() -> void:
	_dead = true
	active = false
	exposed = false
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	for c in _clamps:
		if is_instance_valid(c):
			c.queue_free()
	_clamps.clear()
	for w in _waves:
		if is_instance_valid(w["node"]):
			w["node"].queue_free()
	_waves.clear()
	_beam.visible = false
	Game.add_xp(1100)
	Game.enemies_defeated += 1
	var tw := create_tween()
	tw.tween_callback(func():
		FX.explosion(core_position(), 4.0, Color(1.0, 0.7, 0.3))
		Sfx.play("explode", 0.0, 0.5))
	tw.tween_property(_rig, "global_position", _base_pos + Vector3(0, -5.0, 1.5), 1.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_torso, "rotation:x", 0.5, 1.4)
	for a in _arms:
		tw.parallel().tween_property(a, "rotation:x", 0.3, 1.4)
	tw.tween_callback(func():
		FX.ring(Vector3(_base_pos.x, floor_y + 0.2, _base_pos.z + 5.0), Color(1.0, 0.7, 0.3), 14.0, 0.8)
		Sfx.play("explode", 2.0, 0.4)
		_core.material_override = Build.mat(Color(0.2, 0.18, 0.18), 0.6)
		for e in _eyes:
			e.material_override = Build.mat(Color(0.15, 0.15, 0.15), 0.6)
		_light.visible = false)
	tw.tween_interval(1.0)
	tw.tween_callback(func(): defeated.emit())

## After the fight: the Titan wakes free of the Krell, eyes and seams in Builder blue and gold.
func set_freed() -> void:
	_set_eyes(true)
	_core.material_override = Build.glow(Color(0.55, 0.85, 1.0), 4.0)
	for s in _seams:
		s.material_override = Build.glow(Color(1.0, 0.8, 0.45), 3.5)
	_light.visible = true
	_light.light_color = Color(0.6, 0.85, 1.0)
	var tw := create_tween()
	tw.tween_property(_torso, "rotation:x", 0.15, 2.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_head, "rotation:x", -0.2, 2.0)

## For a reload after the fight: the Titan already kneels free in the Forge, and takes no part in anything.
func rest_freed() -> void:
	_dead = true
	active = false
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	for c in _clamps:
		if is_instance_valid(c):
			c.queue_free()
	_clamps.clear()
	_rig.global_position = _base_pos + Vector3(0, -5.0, 1.5)
	_torso.rotation.x = 0.15
	_head.rotation.x = -0.2
	for a in _arms:
		a.rotation.x = 0.3
	set_freed()
	_torso.rotation.x = 0.15
