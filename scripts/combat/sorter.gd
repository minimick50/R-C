class_name GrandSorter
extends Node3D
## The Grand Sorter: the Builders' postmaster, a red cabinet the size of a house that has decided that everything in the
## galaxy is undelivered. Shots spark off its casing. It can be hurt in two ways: through its throat, while the shutters
## are open; and, far worse, from the inside. When it breathes in, Jax can stamp a postmark, let himself be swallowed, wreck
## the works, and snap back out before he is sorted, which leaves it stunned with its mouth hanging open.
## Attacks: its two arms stamp the ground (rings show where), it lobs volleys of parcels, it sprays fans of letters, and
## it breathes in. It calls more lost post as it weakens.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements
signal swallowed
signal released(by_postmark: bool)

const MAX_HP := 8400.0
const INSIDE_TIME := 9.0

var display_name := "THE GRAND SORTER"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "SHUTTERS DOWN  -  shoot its throat when it breathes in, or stamp a postmark and get swallowed"
var phase := 1
var active := false
var inside := false
var arena_center := Vector3.ZERO
var arena_radius := 30.0
var home := Vector3.ZERO
var facing := 0.0

var _player: Player
var _rig: Node3D
var _parts := {}
var _chamber: Node3D
var _core: Node3D
var _throat_hit: Hittable
var _core_hit: Hittable
var _streaks: Array[MeshInstance3D] = []
var _state := "idle"
var _state_t := 0.0
var _attack_i := 0
var _dead := false
var _open := 0.0
var _t := 0.0
var _hint_t := 0.0
var _inside_t := 0.0
var _press_t := 0.0
var _shots := 0
var _arm_t := [9.0, 9.0]

class Hittable extends StaticBody3D:
	## A part of the machine that can be shot. part: "casing", "throat" or "core".
	var boss: GrandSorter
	var part := "casing"
	var hit_radius := 1.6
	func take_damage(amount: float, _from: Vector3, _kind := "") -> void:
		boss.hit(part, amount)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead and collision_layer != 0
	func seeker_aim_point() -> Vector3:
		return global_position

func _ready() -> void:
	add_to_group("boss")
	_build()
	_build_chamber()

func _part(name: String) -> Node3D:
	return _rig.find_child(name, true, false) as Node3D

func _hittable(parent: Node3D, part: String, pos: Vector3, size: Vector3) -> Hittable:
	var h := Hittable.new()
	h.boss = self
	h.part = part
	h.collision_layer = 8
	h.collision_mask = 0
	parent.add_child(h)
	h.position = pos
	Build.collider_box(h, size, Vector3.ZERO)
	return h

func _build() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_rig.global_position = home
	_rig.rotation.y = facing
	_rig.add_child(Models.make("boss_sorter"))
	for n in ["base", "body", "throat", "jaw_top", "jaw_bottom", "head", "arm_l", "arm_r", "hand_long", "hand_short"]:
		_parts[n] = _part(n)
	_hittable(_rig, "casing", Vector3(0, 4.6, -0.8), Vector3(6.8, 9.2, 4.2))
	_hittable(_rig, "casing", Vector3(0, 0.8, 0), Vector3(8.6, 1.6, 6.4))
	var solid := StaticBody3D.new()
	_rig.add_child(solid)
	Build.collider_box(solid, Vector3(8.4, 9.0, 5.6), Vector3(0, 4.5, -0.6))
	_throat_hit = _hittable(_rig, "throat", Vector3(0, 4.1, 1.95), Vector3(4.2, 3.2, 1.5))
	_set_hittable(_throat_hit, false)
	for k in 14:
		var s := Build.box(self, Vector3(0.07, 0.07, 2.6), Build.glow(Color(1.0, 0.95, 0.8, 0.5), 1.5))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		_streaks.append(s)

## The sorting works inside it: a room kept far above the arena, where the core sits in its cage.
func _build_chamber() -> void:
	_chamber = Node3D.new()
	add_child(_chamber)
	_chamber.global_position = arena_center + Vector3(0, 130.0, 0)
	var w := 11.0
	Build.solid_box(_chamber, Vector3(w * 2 + 2, 1.0, w * 2 + 2), Build.mat(Color(0.32, 0.24, 0.2), 0.6, 0.5, 0.0, "deck"), Vector3(0, -0.5, 0))
	Build.solid_box(_chamber, Vector3(w * 2 + 2, 1.0, w * 2 + 2), Postlands.m_blue(), Vector3(0, 10.5, 0))
	for k in 4:
		var a := k * PI * 0.5
		var d := Vector3(sin(a), 0, cos(a)) * (w + 0.5)
		Build.solid_box(_chamber, Vector3(w * 2 + 2, 11, 1) if k % 2 == 0 else Vector3(1, 11, w * 2 + 2), Postlands.m_red(), d + Vector3(0, 5, 0))
		for j in 4:
			var side := Vector3(cos(a), 0, -sin(a)) * (-7.5 + j * 5.0)
			Build.cyl(_chamber, 0.9 + (j % 2) * 0.5, 0.4, Postlands.m_brass(), d * 0.94 + side + Vector3(0, 4.0 + (j % 3) * 1.6, 0),
				Vector3(90, rad_to_deg(a), 0), -1.0, 16).name = "Cog%d%d" % [k, j]
		for j in 2:
			Build.box(_chamber, Vector3(0.2, 9.0, 0.2), Build.glow(Color(1.0, 0.7, 0.4), 1.5),
				d * 0.93 + Vector3(cos(a), 0, -sin(a)) * (-9.8 + j * 19.6) + Vector3(0, 5,
				0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p in [Vector3(-6, 8, -6), Vector3(6, 8, 6)]:
		Build.light(_chamber, p, Color(1.0, 0.8, 0.55), 5.0, 20.0)
	_core = Models.make("sorter_core")
	_chamber.add_child(_core)
	Build.light(_core, Vector3(0, 2.3, 0), Color(1.0, 0.55, 0.25), 3.0, 9.0)
	var solid := StaticBody3D.new()
	_core.add_child(solid)
	Build.collider_cyl(solid, 1.7, 0.6, Vector3(0, 0.3, 0))
	_core_hit = _hittable(_core, "core", Vector3(0, 2.3, 0), Vector3(2.4, 3.2, 2.4))
	_set_hittable(_core_hit, false)

func _set_hittable(h: Hittable, on: bool) -> void:
	h.collision_layer = 8 if on else 0
	if on:
		h.add_to_group("damageable")
	else:
		h.remove_from_group("damageable")

func throat_position() -> Vector3:
	return _throat_hit.global_position

func body_position() -> Vector3:
	return _rig.global_position + Vector3.UP * 4.5

func core_position() -> Vector3:
	return _core_hit.global_position

func chamber_position() -> Vector3:
	return _chamber.global_position

func forward() -> Vector3:
	return Basis(Vector3.UP, _rig.rotation.y) * Vector3(0, 0, 1)

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("alarm", body_position(), 2.0, 0.6)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	_t += delta
	_hint_t -= delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
		_player.postmark_used.connect(_on_postmark_used)
	_state_t += delta
	_animate(delta)
	if _dead or not active:
		return
	if inside:
		_run_chamber(delta)
		return
	var to := _player.global_position - _rig.global_position
	if _state != "stunned":
		_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(to.x, to.z), clampf(delta * (0.5 if _state == "inhale" else 1.4), 0.0, 1.0))
	match _state:
		"idle":
			if _state_t > [2.2, 1.7, 1.2][phase - 1]:
				_choose_attack()
		"stamps", "parcels":
			if _state_t > 3.2:
				_set_state("idle")
		"letters":
			var gap: float = [0.32, 0.26, 0.2][phase - 1]
			if _state_t > 0.6 + _shots * gap and _shots < [7, 9, 13][phase - 1]:
				_shots += 1
				_letter_fan()
			if _state_t > 1.2 + [7, 9, 13][phase - 1] * gap:
				_set_state("idle")
		"stunned":
			if _state_t > 5.5:
				_close()

func _physics_process(_delta: float) -> void:
	if _dead or not active or inside or _player == null or _player.dead or _state != "inhale":
		return
	if _state_t > 5.0:
		_close()
		return
	if _state_t < 0.9:
		return
	var mouth := throat_position()
	var to := mouth - _player.global_position
	to.y = 0.0
	if _player._dash_t <= 0.0:
		_player._impulse = to.normalized() * ([5.6, 6.4, 7.2][phase - 1] if to.length() < 34.0 else 0.0)
	if to.length() < 3.6 and absf(_player.global_position.y - arena_center.y) < 5.0:
		_swallow()

func _choose_attack() -> void:
	var pattern: Array = [["stamps", "parcels", "inhale"], ["letters", "stamps", "inhale", "parcels"],
		["letters", "stamps", "parcels", "inhale", "stamps"]][phase - 1]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	call("_" + a)

func _animate(delta: float) -> void:
	var want := 1.0 if _state in ["inhale", "stunned"] and not _dead else 0.0
	_open = move_toward(_open, want, delta * 2.2)
	var shake := sin(_t * 38.0) * 0.05 if _state == "inhale" and _state_t > 0.7 else 0.0
	_parts["jaw_top"].position.y = lerpf(5.8, 7.25, _open) - 1.4 + shake
	_parts["jaw_bottom"].position.y = lerpf(2.5, 1.0, _open) - 1.4 - shake
	_parts["body"].rotation.z = sin(_t * (22.0 if _state == "inhale" else 1.6)) * 0.012 + (sin(_t * 9.0) * 0.05 if _state == "stunned" else 0.0)
	var head: Node3D = _parts["head"]
	head.rotation.y = sin(_t * 0.8) * 0.18 if not _dead else 0.0
	head.rotation.x = lerpf(head.rotation.x, 0.3 if _dead or _state == "stunned" else 0.0, clampf(delta * 3.0, 0.0, 1.0))
	if not _dead:
		_parts["hand_long"].rotation.z -= delta * (1.5 + phase * 1.5)
		_parts["hand_short"].rotation.z -= delta * 0.4 * phase
	for i in 2:
		_arm_t[i] += delta
		var k: float = _arm_t[i]
		var arm: Node3D = _parts["arm_r" if i == 0 else "arm_l"]
		var pose := 0.0
		if k < 0.7:
			pose = -1.1 * smoothstep(0.0, 0.5, k)
		elif k < 0.85:
			pose = lerpf(-1.1, 0.55, (k - 0.7) / 0.15)
		elif k < 1.6:
			pose = lerpf(0.55, 0.0, (k - 0.85) / 0.75)
		arm.rotation.x = pose + (0.45 if _dead else sin(_t * 1.6 + i * PI) * 0.05)
	var pull := _state == "inhale" and _state_t > 0.8 and not inside
	var mouth := throat_position()
	var fwd := forward()
	var side := Vector3(fwd.z, 0, -fwd.x)
	for k in _streaks.size():
		var s := _streaks[k]
		s.visible = pull
		if pull:
			var q := minf(fmod(_t * 0.9 + k * 0.137, 1.0), 0.99)
			var spread := (1.0 - q) * 9.0
			s.global_position = mouth + fwd * (1.0 - q) * 20.0 + side * cos(k * 2.4) * spread + Vector3.UP * (sin(k * 2.4) * spread * 0.4 - (1.0 - q) * 1.5)
			s.look_at(mouth, Vector3.UP)
	if _core:
		(_core.find_child("ring_a", true, false) as Node3D).rotation.y += delta * 1.8
		(_core.find_child("ring_b", true, false) as Node3D).rotation.x += delta * 2.4
		(_core.find_child("heart", true, false) as Node3D).scale = Vector3.ONE * (1.0 + sin(_t * 8.0) * 0.07)
	if inside:
		for c in _chamber.get_children():
			if String(c.name).begins_with("Cog"):
				c.rotate_object_local(Vector3.UP, delta)

# ------------------------------------------------------------------ attacks
func _floor_point(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z).limit_length(arena_radius - 1.5)
	return Vector3(arena_center.x + flat.x, arena_center.y + 0.06, arena_center.z + flat.y)

func _stamps() -> void:
	_set_state("stamps")
	var n: int = [3, 4, 6][phase - 1]
	for i in n:
		get_tree().create_timer(0.1 + i * (0.75 if phase < 3 else 0.45), false).timeout.connect(func():
			if _dead or inside or not is_inside_tree() or _player == null or _player.dead:
				return
			_arm_t[i % 2] = 0.0
			var at := _floor_point(_player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.45)
			stamp_at(at, 3.4, 0.85, 17.0))

## A ring on the ground, then a great rubber stamp comes down on it.
func stamp_at(at: Vector3, radius: float, delay: float, damage: float) -> void:
	var level := get_parent()
	var warn := Build.cyl(level, radius, 0.05, Build.glow(Color(1.0, 0.3, 0.25, 0.5), 1.6), at, Vector3.ZERO, -1.0, 32)
	warn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warn.scale = Vector3(0.3, 1, 0.3)
	var block := Build.pivot(level, at + Vector3.UP * 22.0)
	Build.cyl(block, radius * 0.92, 0.5, Build.mat(Color(0.12, 0.1, 0.24), 0.6, 0.0, 0.0, "rubber"), Vector3(0, 0.3, 0), Vector3.ZERO, radius * 0.92, 32)
	Build.cyl(block, radius * 0.95, 1.1, Build.mat(Color(0.5, 0.3, 0.16), 0.55, 0.0, 0.0, "wood"), Vector3(0, 1.1, 0), Vector3.ZERO, radius * 0.8, 32)
	Build.cyl(block, 0.6, 3.4, Postlands.m_brass(), Vector3(0, 3.2, 0), Vector3.ZERO, 0.5, 20)
	block.visible = false
	var tw := warn.create_tween()
	tw.tween_property(warn, "scale", Vector3.ONE, delay * 0.75)
	tw.tween_callback(func(): block.visible = true)
	tw.tween_property(block, "global_position", at, delay * 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		warn.visible = false
		FX.ring(at + Vector3.UP * 0.1, Color(1.0, 0.4, 0.3), radius * 1.5, 0.35)
		FX.dust(at, 10, 0.9, Color(0.85, 0.75, 0.55, 0.6), 5.0)
		Sfx.play_at("land_hard", at, 4.0, 0.8)
		if is_instance_valid(_player) and not _dead:
			_player.add_trauma(0.35, at)
			var d := _player.global_position - at
			if Vector2(d.x, d.z).length() < radius and absf(d.y) < 2.6:
				_player.take_damage(damage, at, "stamp"))
	tw.tween_interval(0.35)
	tw.tween_property(block, "global_position", at + Vector3.UP * 24.0, 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		block.queue_free()
		warn.queue_free())

func _parcels() -> void:
	_set_state("parcels")
	var n: int = [5, 7, 10][phase - 1]
	for i in n:
		get_tree().create_timer(0.3 + i * 0.2, false).timeout.connect(func():
			if _dead or inside or not is_inside_tree() or _player == null or _player.dead:
				return
			var from: Vector3 = _parts["head"].global_position + Vector3.UP * 2.6
			var spread := 0.0 if i % 3 == 0 else 6.0
			var target := _floor_point(_player.global_position + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread)))
			var t := 1.5
			var p := Projectile.spawn(get_parent(), from, (target - from) / t + Vector3.UP * 0.5 * 15.0 * t, 11.0, "mortar", "enemy", Color(1.0, 0.6, 0.3))
			var box := Build.box(p, Vector3.ONE * 0.9, Postlands.m_card(), Vector3.ZERO, Vector3(randf() * 90.0, randf() * 90.0, 0))
			Build.box(box, Vector3(0.12, 0.93, 0.93), Postlands.m_string())
			p.gravity = 15.0
			p.explode_radius = 2.4
			p.life = 4.0
			Sfx.play_at("grav_throw" if Sfx.has("grav_throw") else "boost", from, -3.0, 0.9))

func _letters() -> void:
	_set_state("letters")
	_shots = 0

func _letter_fan() -> void:
	var from := _rig.global_position + Vector3.UP * 1.6 + forward() * 3.6
	var to := _player.global_position + Vector3.UP * 0.9 - from
	var base := atan2(to.x, to.z) + sin(_shots * 1.1) * 0.5
	for k in range(-2, 3):
		var a := base + k * 0.24
		var dir := Vector3(sin(a), clampf(to.normalized().y, -0.15, 0.15), cos(a)).normalized()
		var p := Projectile.spawn(get_parent(), from + dir * 1.5, dir * 17.0, 8.0, "plasma", "enemy", Color(1.0, 0.85, 0.55))
		Build.box(p, Vector3(0.75, 0.05, 0.5), Build.mat(Color(0.98, 0.95, 0.86), 0.8), Vector3.ZERO, Vector3(0, rad_to_deg(a), 0))
		p.life = 3.0
	Sfx.play_at("en_trooper_shot", from, -6.0, 1.5)

func _inhale() -> void:
	_set_state("inhale")
	shield = 0.0
	_set_hittable(_throat_hit, true)
	Sfx.play_at("boost", throat_position(), 4.0, 0.35)
	if not Game.flags.has("sorter_inhale_hint"):
		Game.flags["sorter_inhale_hint"] = true
		Game.say("Pip", "It's breathing in! Its mouth is open, so shoot down its throat. Or... stamp a postmark and let it swallow you. You heard me.")
	elif _player.postmark == null and _hint_t <= 0.0:
		_hint_t = 20.0
		Game.say("Pip", "No postmark down! If you go in there without one, you're coming out the hard way.")

func _close() -> void:
	shield = 1.0
	_set_hittable(_throat_hit, false)
	_set_state("idle")

# ------------------------------------------------------------------ inside
func _swallow() -> void:
	inside = true
	_inside_t = INSIDE_TIME
	_press_t = 1.2
	_set_hittable(_throat_hit, false)
	_set_hittable(_core_hit, true)
	_player._impulse = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	_player.postmark_locked = true
	var at := chamber_position() + Vector3(0, 0.3, 8.0)
	FX.flash(_player.global_position + Vector3.UP, Color(1.0, 0.8, 0.5), 2.5, 0.3)
	Sfx.play("land_hard", 2.0, 0.6)
	_player.global_position = at
	_player._clear_motion()
	_player.yaw = 0.0
	_player.pitch = 0.0
	_player._cam_target = at + Vector3(0, 1.65, 0)
	_player.add_trauma(0.6)
	swallowed.emit()

func inside_left() -> float:
	return _inside_t

func _run_chamber(delta: float) -> void:
	if _player.dead:
		return
	_inside_t -= delta
	_press_t -= delta
	if _press_t <= 0.0:
		_press_t = [1.5, 1.2, 0.95][phase - 1]
		var p := _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.4
		var c := chamber_position()
		stamp_at(Vector3(clampf(p.x, c.x - 9.5, c.x + 9.5), c.y + 0.06, clampf(p.z, c.z - 9.5, c.z + 9.5)), 2.4, 0.9, 14.0)
	if _inside_t <= 0.0:
		_leave(false)

func _on_postmark_used(_from: Vector3, _to: Vector3) -> void:
	if inside:
		_leave(true)

func _leave(by_postmark: bool) -> void:
	inside = false
	_set_hittable(_core_hit, false)
	_player.postmark_locked = false
	if by_postmark:
		Game.flags["inside_job"] = true
		# Hiccups: it stands there with its mouth open
		_set_state("stunned")
		shield = 0.0
		_set_hittable(_throat_hit, true)
		Sfx.play_at("en_die_robot", body_position(), 2.0, 0.6)
		FX.explosion(throat_position(), 2.5)
	else:
		var from := throat_position() + forward() * 3.0
		_player.global_position = Vector3(from.x, arena_center.y + 2.0, from.z)
		_player._clear_motion()
		_player._cam_target = _player.global_position + Vector3(0, 1.65, 0)
		_player.take_damage(26.0, body_position(), "sorted")
		_player.launch_to(_floor_point(_rig.global_position + forward() * 20.0), 1.1)
		_close()
	released.emit(by_postmark)

# ------------------------------------------------------------------ damage
func hit(part: String, amount: float) -> void:
	if _dead or not active:
		return
	if part == "casing" or (part == "throat" and _open < 0.4):
		get_tree().call_group("hud", "damage_number", body_position() + Vector3.UP * 2.0, 0.0, false)
		FX.sparks(throat_position(), Color(1.0, 0.8, 0.4), 4, 3.0)
		Sfx.play_at("clang", body_position(), -10.0, 0.7)
		if _hint_t <= 0.0:
			_hint_t = 10.0
			Game.say("Pip", "That casing's stamped steel! Wait until it opens its mouth.")
		return
	var at := throat_position() if part == "throat" else core_position()
	if part == "core":
		amount *= 1.4
	elif _state == "stunned":
		amount *= 1.4
	hp = maxf(0.0, hp - amount)
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.4, amount, part == "core")
	FX.sparks(at, Color(1.0, 0.7, 0.35), 6, 4.0)
	Sfx.play_at("hit", at, -2.0, 0.8)
	if hp <= 0.0:
		_stop()
		return
	var want := 1 if hp > MAX_HP * 0.6667 else (2 if hp > MAX_HP * 0.3333 else 3)
	if want > phase:
		phase = want
		_attack_i = 0
		phase_changed.emit(phase)
		call_reinforcements.emit()

func _stop() -> void:
	_dead = true
	active = false
	shield = 0.0
	remove_from_group("boss")
	_set_hittable(_throat_hit, false)
	_set_hittable(_core_hit, false)
	if inside:
		inside = false
		_player.postmark_locked = false
		_player.clear_postmark()
		var out := _rig.global_position + forward() * 9.0
		_player.global_position = Vector3(out.x, arena_center.y + 0.3, out.z)
		_player._clear_motion()
		_player.velocity = Vector3.ZERO
		_player._cam_target = _player.global_position + Vector3(0, 1.65, 0)
	Game.add_xp(2200)
	Rogues.beat("sorter")
	var tw := create_tween()
	for k in 4:
		tw.tween_callback(func():
			FX.explosion(body_position() + Vector3(randf_range(-3, 3), randf_range(-2, 4), 0) + forward() * 3.0, 2.2)
			Sfx.play("explode", -4.0, randf_range(0.6, 0.9)))
		tw.tween_interval(0.35)
	tw.tween_property(_parts["body"], "position:y", _parts["body"].position.y - 0.35, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.8)
	tw.tween_callback(func(): defeated.emit())

## For a reload after the fight: the postmaster is off duty, clock stopped, shutters shut.
func rest_retired() -> void:
	_dead = true
	active = false
	shield = 0.0
	remove_from_group("boss")
