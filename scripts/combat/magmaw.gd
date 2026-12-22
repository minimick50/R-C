class_name Magmaw
extends Node3D
## Magmaw: the great lava serpent of the Embrys caldera, forced to fight by a Krell control collar.
## The collar's three spikes are the real target, and they can only be hurt while the head is down:
## after a slam onto the platform, or while the head is frozen solid by the Frost Lance.
## Phase 1: spit and slam. Phase 2 (one spike gone): magmites crawl out of the lake.
## Phase 3 (two spikes gone): it also sends lava rings rolling across the platform to jump.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const SPIKE_HP := 320.0
const SEGMENTS := 14

var display_name := "MAGMAW  -  BOUND BY A KRELL COLLAR"
var max_hp := SPIKE_HP * 3.0
var hp := SPIKE_HP * 3.0
var shield := 0.0
var max_shield := 1.0
var shield_hint := ""
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 23.0
var lake_radius := 9.0
var floor_y := 0.0
var exposed := false
var frozen := false

var _player: Player
var _head: Node3D
var _jaw: Node3D
var _collar: Node3D
var _spikes: Array[Node3D] = []
var _spike_hp: Array[float] = []
var _segments: Array[MeshInstance3D] = []
var _eyes: Array[MeshInstance3D] = []
var _ice: MeshInstance3D
var _head_body: StaticBody3D
var _target_node: Node3D
var _light: OmniLight3D
var _anim := 0.0
var _state := "submerged"
var _state_t := 0.0
var _attack_i := 0
var _chill := 0.0
var _slam_at := Vector3.ZERO
var _slam_marker: MeshInstance3D
var _head_target := Vector3.ZERO
var _waves: Array = []
var _dead := false
var _hint_t := 0.0

class CollarTarget extends Node3D:
	## What the player's weapons aim at: sits on the collar and forwards hits to the serpent.
	var boss: Magmaw
	var hit_radius := 1.8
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
	for i in 3:
		_spike_hp.append(SPIKE_HP)
	_head_target = _rest_point()
	_head.global_position = arena_center + Vector3(0, -6, 0)
	_update_body()

func _build() -> void:
	var rock := Build.mat(Color(0.16, 0.12, 0.12), 0.85)
	var plate := Build.mat(Color(0.28, 0.2, 0.18), 0.7, 0.2)
	var hot := Build.glow(Color(1.0, 0.45, 0.1), 3.0)
	var krell := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.5)
	var dark := Build.mat(Color(0.14, 0.15, 0.18), 0.45, 0.7)
	# Body segments, largest near the lake
	for i in SEGMENTS:
		var r := lerpf(2.3, 1.45, float(i) / (SEGMENTS - 1))
		var seg := Build.sphere(self, r, rock, Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 12)
		Build.box(seg, Vector3(r * 0.9, r * 0.5, r * 1.2), plate, Vector3(0, r * 0.75, 0), Vector3(0, 0, 0))
		var belly := Build.sphere(seg, r * 0.8, hot, Vector3(0, -r * 0.35, 0), Vector3(0.9, 0.5, 1.0), 8)
		belly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_segments.append(seg)
	_head = Node3D.new()
	add_child(_head)
	Build.sphere(_head, 1.7, rock, Vector3(0, 0, 0.3), Vector3(1.2, 0.85, 1.5), 16)
	Build.box(_head, Vector3(2.6, 0.5, 2.8), plate, Vector3(0, 1.1, 0.2), Vector3(-6, 0, 0))
	for side in [-1, 1]:
		var horn := Build.cyl(_head, 0.35, 2.4, plate, Vector3(1.1 * side, 1.4, -0.9), Vector3(-55, 0, -25 * side), 0.05, 8)
		horn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var eye := Build.sphere(_head, 0.28, Build.glow(Color(1.0, 0.85, 0.3), 5.0), Vector3(0.85 * side, 0.55, 1.6), Vector3(1.0, 0.6, 1.0), 8)
		_eyes.append(eye)
		Build.box(_head, Vector3(0.12, 0.12, 1.6), hot, Vector3(1.4 * side, 0.1, 0.6), Vector3(0, 10 * side, 0))
	for k in 4:
		Build.box(_head, Vector3(0.14, 0.7, 0.6), plate, Vector3(0, 1.45, -0.6 + k * 0.6), Vector3(-20, 0, 0))
	# Upper teeth and the jaw
	for k in 5:
		Build.cyl(_head, 0.12, 0.5, Build.mat(Color(0.95, 0.9, 0.8), 0.4), Vector3(-0.8 + k * 0.4, -0.55, 2.1), Vector3(180, 0, 0), 0.0, 6)
	_jaw = Build.pivot(_head, Vector3(0, -0.4, -0.3))
	Build.sphere(_jaw, 1.3, rock, Vector3(0, -0.35, 1.3), Vector3(1.1, 0.45, 1.3), 12)
	var mouth := Build.sphere(_jaw, 1.0, hot, Vector3(0, 0.0, 1.3), Vector3(1.0, 0.25, 1.2), 10)
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The Krell control collar round the neck, with its three spikes
	_collar = Build.pivot(_head, Vector3(0, 0, -1.9))
	Build.torus(_collar, 1.55, 2.05, krell, Vector3.ZERO, Vector3(90, 0, 0))
	Build.torus(_collar, 1.95, 2.1, dark, Vector3(0, 0, 0.35), Vector3(90, 0, 0))
	Build.box(_collar, Vector3(1.0, 0.6, 0.6), dark, Vector3(0, -2.0, 0))
	Build.sphere(_collar, 0.22, Build.glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(0, -2.3, 0.2), Vector3.ONE, 8)
	for i in 3:
		var a := PI * 0.5 + i * TAU / 3.0
		var sp := Build.pivot(_collar, Vector3(cos(a) * 2.0, sin(a) * 2.0, 0))
		sp.rotation.z = a - PI * 0.5
		Build.cyl(sp, 0.42, 0.6, dark, Vector3(0, 0.2, 0), Vector3.ZERO, -1.0, 8)
		Build.cyl(sp, 0.3, 1.5, krell, Vector3(0, 1.1, 0), Vector3.ZERO, 0.05, 8)
		var tip := Build.sphere(sp, 0.25, Build.glow(Color(1.0, 0.3, 0.2), 5.0), Vector3(0, 1.3, 0), Vector3.ONE, 8)
		tip.name = "Tip"
		_spikes.append(sp)
	_ice = Build.sphere(_head, 2.2, Build.mat(Color(0.7, 0.9, 1.0, 0.5), 0.05, 0.3), Vector3(0, 0.1, 0.2), Vector3(1.25, 0.95, 1.6), 14)
	_ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ice.visible = false
	_light = Build.light(_head, Vector3(0, -1.0, 2.5), Color(1.0, 0.5, 0.2), 2.5, 14.0)
	_head_body = StaticBody3D.new()
	_head_body.collision_layer = 8
	_head_body.collision_mask = 0
	_head.add_child(_head_body)
	Build.collider_box(_head_body, Vector3(3.4, 2.4, 4.6), Vector3(0, 0, 0.0))
	_target_node = CollarTarget.new()
	_target_node.boss = self
	_collar.add_child(_target_node)
	_target_node.add_to_group("damageable")

func _rest_point() -> Vector3:
	return arena_center + Vector3(0, floor_y - arena_center.y + 8.5, 0)

func activate() -> void:
	active = true
	_set_state("rise")
	Sfx.play("explode", 0.0, 0.35)
	Sfx.play_at("engine", arena_center, 0.0, 0.4)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

func _process(delta: float) -> void:
	_anim += delta
	_hint_t -= delta
	_chill = max(0.0, _chill - delta * 0.15)
	_update_waves(delta)
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	_state_t += delta
	if _dead:
		_update_body()
		return
	match _state:
		"submerged":
			_head_target = arena_center + Vector3(0, floor_y - arena_center.y - 6.0, 0)
		"rise":
			_head_target = _rest_point()
			if _state_t > 1.6:
				_set_state("idle")
		"idle":
			_head_target = _sway_point()
			var wait := 2.2 if phase == 1 else (1.7 if phase == 2 else 1.3)
			if _state_t > wait and active:
				_choose_attack()
		"spit":
			_head_target = _sway_point()
			_jaw.rotation.x = lerp(_jaw.rotation.x, 0.6, clamp(delta * 8.0, 0.0, 1.0))
			if _state_t > 1.6:
				_set_state("idle")
		"rear":
			# Telegraph: rears back high, eyes blazing, marker on the platform
			_head_target = arena_center + (_slam_at - arena_center).normalized() * -3.0 + Vector3(0, floor_y - arena_center.y + 14.0, 0)
			if _state_t > 1.1:
				_set_state("slam")
				Sfx.play_at("engine", _head.global_position, 0.0, 0.5)
		"slam":
			_head_target = _slam_at + Vector3.UP * 1.3
			if _head.global_position.distance_to(_head_target) < 1.2 or _state_t > 0.5:
				_impact()
		"down":
			_head_target = _slam_at + Vector3.UP * 1.3
			if _state_t > (2.8 if phase < 3 else 2.2):
				_set_exposed(false)
				_set_state("idle")
		"frozen":
			if _state_t > 3.2:
				_thaw()
		"ring":
			_head_target = arena_center + Vector3(0, floor_y - arena_center.y - 2.0, 0)
			if _state_t > 0.9 and _state_t - delta <= 0.9:
				_spawn_wave()
			if _state_t > 1.9 and _state_t - delta <= 1.9:
				_spawn_wave()
			if _state_t > 2.6:
				_set_state("rise")
	if _state != "spit":
		_jaw.rotation.x = lerp(_jaw.rotation.x, 0.25 if _state == "rear" else 0.08, clamp(delta * 6.0, 0.0, 1.0))
	if _state != "frozen":
		var speed := 9.0 if _state == "slam" else 2.5
		_head.global_position = _head.global_position.lerp(_head_target, clamp(delta * speed, 0.0, 1.0))
		var look := _player.global_position + Vector3.UP
		if _state == "down" or _state == "slam":
			look = _head.global_position + (_slam_at - arena_center).normalized() * 4.0
			look.y = _head.global_position.y - 0.3
		var to := look - _head.global_position
		if to.length() > 0.5:
			var want := Basis.looking_at(to.normalized(), Vector3.UP, true)
			_head.global_basis = _head.global_basis.orthonormalized().slerp(want, clamp(delta * 4.0, 0.0, 1.0))
	for e in _eyes:
		e.scale = Vector3.ONE * (1.6 if _state == "rear" else 1.0)
	# Nobody stands inside the serpent's head: anything there is shoved clear
	if _state == "slam" or _state == "down" or _state == "frozen":
		var rel := _player.global_position - _head.global_position
		if Vector2(rel.x, rel.z).length() < 2.6 and rel.y > -2.5 and rel.y < 2.0:
			var out := Vector3(rel.x, 0, rel.z)
			if out.length() < 0.2:
				out = _head.global_basis.x
			_player.velocity = out.normalized() * 10.0 + Vector3.UP * 4.0
	_update_body()

func _sway_point() -> Vector3:
	var to := _player.global_position - arena_center
	to.y = 0
	var dir := to.normalized() if to.length() > 0.5 else Vector3.FORWARD
	return arena_center + dir * 3.5 + dir.cross(Vector3.UP) * sin(_anim * 0.9) * 2.5 + Vector3(0, floor_y - arena_center.y + 8.5 + sin(_anim * 1.7) * 0.6, 0)

func _update_body() -> void:
	var a := arena_center + Vector3(0, floor_y - arena_center.y - 5.0, 0)
	var h := _head.global_position - _head.global_basis.z * 2.2
	var c := a.lerp(h, 0.5)
	c.y = max(a.y, h.y) + 2.0
	var away := h - arena_center
	away.y = 0
	c -= away * 0.4
	for i in SEGMENTS:
		var t := float(i + 1) / (SEGMENTS + 1)
		var p := a.lerp(c, t).lerp(c.lerp(h, t), t)
		p += Vector3(sin(_anim * 2.0 + i * 0.6), 0, cos(_anim * 1.6 + i * 0.5)) * 0.15
		_segments[i].global_position = p
		var nt: float = minf(t + 0.05, 1.0)
		var pn := a.lerp(c, nt).lerp(c.lerp(h, nt), nt)
		var d := pn - p
		if d.length() > 0.05:
			_segments[i].global_basis = Basis.looking_at(d.normalized(), Vector3.UP if abs(d.normalized().y) < 0.95 else Vector3.FORWARD, true)

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["spit", "slam", "spit", "spit", "slam"]
	elif phase == 2:
		pattern = ["slam", "spit", "slam", "spit"]
	else:
		pattern = ["ring", "slam", "spit", "slam", "ring", "spit"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"spit":
			_spit()
		"slam":
			_begin_slam()
		"ring":
			_set_state("ring")
			Sfx.play_at("explode", arena_center, -2.0, 0.4)

func _spit() -> void:
	_set_state("spit")
	var count := 3 if phase == 1 else (4 if phase == 2 else 5)
	Sfx.play_at("engine", _head.global_position, -2.0, 0.7)
	for i in count:
		get_tree().create_timer(0.35 + i * 0.22, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null:
				return
			var target := _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.6
			if i > 0:
				target += Vector3(randf_range(-4.5, 4.5), 0, randf_range(-4.5, 4.5))
			target = _clamp_to_platform(target)
			var marker := Build.cyl(get_parent(), 2.0, 0.05, Build.glow(Color(1.0, 0.4, 0.1, 0.5), 2.0), target + Vector3.UP * 0.07, Vector3.ZERO, -1.0, 18)
			marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var from := _head.global_position + _head.global_basis.z * 2.4 - Vector3.UP * 0.4
			var t := 1.15
			var g := 16.0
			var vel := (target - from) / t + Vector3.UP * 0.5 * g * t
			var p := Projectile.spawn(get_parent(), from, vel, 14.0, "mortar", "enemy", Color(1.0, 0.45, 0.12))
			p.gravity = g
			p.explode_radius = 2.2
			p.life = 3.0
			p.exclude = [_head_body.get_rid()]
			p.target_marker = marker
			FX.flash(from, Color(1.0, 0.55, 0.2), 0.8, 0.1)
			Sfx.play_at("blaster", from, -2.0, 0.35))

func _clamp_to_platform(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	var r := clampf(flat.length(), lake_radius + 1.5, arena_radius - 1.0)
	flat = flat.normalized() * r if flat.length() > 0.1 else Vector2(0, r)
	return Vector3(arena_center.x + flat.x, floor_y + 0.05, arena_center.z + flat.y)

func _begin_slam() -> void:
	_slam_at = _clamp_to_platform(_player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.3)
	_slam_marker = Build.cyl(get_parent(), 3.4, 0.05, Build.glow(Color(1.0, 0.3, 0.1, 0.55), 2.5), _slam_at + Vector3.UP * 0.08, Vector3.ZERO, -1.0, 24)
	_slam_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set_state("rear")
	Sfx.play_at("alarm", _head.global_position, -4.0, 0.45)

func _impact() -> void:
	_set_state("down")
	if is_instance_valid(_slam_marker):
		_slam_marker.queue_free()
	FX.explosion(_slam_at + Vector3.UP * 0.5, 3.2, Color(1.0, 0.5, 0.15))
	FX.ring(_slam_at + Vector3.UP * 0.2, Color(1.0, 0.5, 0.2), 7.0, 0.5)
	Sfx.play_at("explode", _slam_at, 2.0, 0.5)
	if _player and not _player.dead:
		var d := _player.global_position.distance_to(_slam_at)
		if d < 3.8:
			_player.take_damage(28.0, _slam_at, "slam")
			_player.velocity += Vector3.UP * 6.0
		if d < 18.0:
			_player.shake(0.8)
	_set_exposed(true)
	if _hint_t <= 0.0:
		_hint_t = 14.0
		Game.say("Pip", "Its head's down! Hit the collar spikes - wrench, guns, anything!")

func _set_exposed(on: bool) -> void:
	exposed = on
	for i in 3:
		if _spike_hp[i] > 0.0:
			var tip: MeshInstance3D = _spikes[i].get_node("Tip")
			tip.scale = Vector3.ONE * (1.6 if on else 1.0)

func _freeze() -> void:
	frozen = true
	_chill = 0.0
	_set_state("frozen")
	_ice.visible = true
	_set_exposed(true)
	if is_instance_valid(_slam_marker):
		_slam_marker.queue_free()
	FX.sparks(_head.global_position, Color(0.8, 0.95, 1.0), 24, 6.0)
	Sfx.play_at("crystal", _head.global_position, 0.0, 0.7)
	Game.say("Pip", "Frozen solid! The collar's wide open!")

func _thaw() -> void:
	frozen = false
	_ice.visible = false
	_set_exposed(false)
	FX.sparks(_head.global_position, Color(1.0, 0.6, 0.3), 16, 5.0)
	Sfx.play_at("explode", _head.global_position, -4.0, 0.6)
	_set_state("idle")

func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var at := _collar.global_position
	if kind == "frost" and not frozen and _state != "down" and _state != "ring" and _state != "submerged":
		_chill += (0.09 if phase < 3 else 0.075) * (1.0 + Game.upgrades.get("frost", 0) * 0.25)
		FX.sparks(_head.global_position + Vector3.UP, Color(0.8, 0.95, 1.0), 3, 2.0)
		if _chill >= 1.0:
			_freeze()
		return
	if not exposed:
		get_tree().call_group("hud", "damage_number", at + Vector3.UP, 0.0, false)
		FX.sparks(at, Color(1.0, 0.7, 0.3), 4, 3.0)
		Sfx.play_at("shield", at, -6.0, 1.3)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			Game.say("Pip", "Its hide shrugs that off. Wait for it to slam its head down - or freeze it with the Frost Lance!" if Game.weapons.has("frost") else "Its hide shrugs that off. Wait for it to slam its head down!")
		return
	# Hit the living spike nearest the shot
	var best := -1
	var best_d := 1e9
	for i in 3:
		if _spike_hp[i] <= 0.0:
			continue
		var d := _spikes[i].global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return
	var dealt := amount * (1.0 if not frozen else 1.2)
	_spike_hp[best] -= dealt
	FX.hit_flash(self)
	hp = 0.0
	for v in _spike_hp:
		hp += max(v, 0.0)
	var sp := _spikes[best].global_position
	get_tree().call_group("hud", "damage_number", sp + Vector3.UP * 0.6, dealt, false)
	FX.sparks(sp, Color(1.0, 0.8, 0.3), 6, 4.0)
	Sfx.play_at("clang" if kind.begins_with("wrench") else "hit", sp, -2.0, 0.8)
	if _spike_hp[best] <= 0.0:
		_break_spike(best)

func _break_spike(i: int) -> void:
	_spike_hp[i] = 0.0
	var sp := _spikes[i]
	FX.explosion(sp.global_position, 2.0, Color(1.0, 0.75, 0.3))
	Sfx.play("explode", 0.0, 0.8)
	sp.visible = false
	var broken := 0
	for v in _spike_hp:
		if v <= 0.0:
			broken += 1
	if broken >= 3:
		_free_serpent()
		return
	phase = broken + 1
	phase_changed.emit(phase)
	if frozen:
		_thaw()
	else:
		_set_exposed(false)
	_set_state("rise")
	_head_target = _rest_point()
	Sfx.play_at("engine", _head.global_position, 0.0, 0.35)
	if phase == 2:
		call_reinforcements.emit()

func _spawn_wave() -> void:
	var c := Vector3(arena_center.x, floor_y + 0.15, arena_center.z)
	var ring := Build.torus(get_parent(), 0.85, 1.0, Build.glow(Color(1.0, 0.45, 0.1, 0.85), 3.5), c)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waves.append({"node": ring, "centre": c, "r": lake_radius, "hit": false})
	Sfx.play_at("explode", c, -4.0, 0.5)

func _update_waves(delta: float) -> void:
	for w in _waves.duplicate():
		w["r"] += delta * 9.0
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
		if abs(d - r) < 1.0 and _player.global_position.y < floor_y + 0.9:
			w["hit"] = true
			_player.take_damage(18.0, c, "shockwave")
			_player.velocity += Vector3.UP * 7.0

func _free_serpent() -> void:
	_dead = true
	active = false
	hp = 0.0
	remove_from_group("boss")
	_target_node.remove_from_group("damageable")
	_head_body.collision_layer = 0
	Game.add_xp(700)
	Game.enemies_defeated += 1
	_ice.visible = false
	for w in _waves:
		if is_instance_valid(w["node"]):
			w["node"].queue_free()
	_waves.clear()
	var t := create_tween()
	t.tween_callback(func():
		FX.explosion(_collar.global_position, 3.5, Color(1.0, 0.85, 0.4))
		FX.ring(_collar.global_position, Color(1.0, 0.8, 0.3), 8.0, 0.6)
		Sfx.play("explode", 0.0, 0.6)
		_collar.visible = false)
	t.tween_property(_head, "global_position", _rest_point() + Vector3(0, 5, 0), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): Sfx.play_at("engine", _head.global_position, 4.0, 0.3))
	t.tween_interval(1.2)
	t.tween_property(_head, "global_position", arena_center + Vector3(0, floor_y - arena_center.y - 12.0, 0), 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		FX.explosion(Vector3(arena_center.x, floor_y, arena_center.z), 5.0, Color(1.0, 0.5, 0.15))
		visible = false
		defeated.emit())

## Where the level points the camera and Pip when the fight starts.
func head_position() -> Vector3:
	return _head.global_position
