class_name Warden
extends Node3D
## The Warden: the Veil-builders' guardian under the Tessaly ice. A floating crystal core with two
## giant fists. While either fist survives, its ward turns most damage aside. Smash both fists and
## the core is exposed. Below 40% it adds a low sweeping beam that has to be jumped.

signal defeated
signal phase_changed(phase: int)

var display_name := "THE WARDEN"
var max_hp := 1800.0
var hp := 1800.0
var shield := 0.0
var max_shield := 1.0
var shield_hint := "CRYSTAL WARD  -  smash both of its fists first"
var hit_radius := 1.4
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 16.0

var hands: Array = []
var _player: Player
var _body: StaticBody3D
var _core: Node3D
var _heart: MeshInstance3D
var _rings: Array[Node3D] = []
var _beam: MeshInstance3D
var _t := 0.0
var _anim := 0.0
var _next_attack := 2.5
var _attack_i := 0
var _busy := false
var _dead := false
var _sweep_t := -1.0
var _sweep_angle := 0.0
var _sweep_hit_cd := 0.0
var _hover_y := 5.5
var _orbit := 0.0

func _ready() -> void:
	add_to_group("boss")
	add_to_group("damageable")
	_build()

func _crystal(alpha := 0.85) -> Material:
	return Build.glow(Color(0.45, 0.85, 1.0, alpha), 1.6)

func _build() -> void:
	_core = Node3D.new()
	add_child(_core)
	var shell := Build.mat(Color(0.82, 0.9, 1.0, 0.75), 0.1, 0.3)
	var dark := Build.mat(Color(0.16, 0.18, 0.26), 0.3, 0.7)
	Build.cyl(_core, 1.3, 1.9, shell, Vector3(0, 0.95, 0), Vector3.ZERO, 0.0, 6)
	Build.cyl(_core, 0.0, 1.9, shell, Vector3(0, -0.95, 0), Vector3.ZERO, 1.3, 6)
	_heart = Build.sphere(_core, 0.6, Build.glow(Color(0.55, 0.95, 1.0), 5.0), Vector3.ZERO, Vector3.ONE, 14)
	for i in 3:
		var r := Build.torus(_core, 1.75 + i * 0.35, 1.85 + i * 0.35, Build.glow(Color(0.6, 0.9, 1.0), 2.5))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(r)
	# A mask-like face plate
	Build.box(_core, Vector3(1.0, 0.25, 0.1), dark, Vector3(0, 0.35, 1.05), Vector3(-30, 0, 0))
	Build.box(_core, Vector3(0.8, 0.08, 0.05), Build.glow(Color(1.0, 0.95, 0.7), 4.0), Vector3(0, 0.38, 1.12), Vector3(-30, 0, 0))
	Build.light(_core, Vector3.ZERO, Color(0.5, 0.9, 1.0), 3.0, 14.0)
	_body = StaticBody3D.new()
	_body.collision_layer = 4
	_body.collision_mask = 0
	_core.add_child(_body)
	Build.collider_box(_body, Vector3(2.0, 3.4, 2.0), Vector3.ZERO)
	_beam = Build.box(self, Vector3(0.25, 0.25, arena_radius * 2.2), Build.glow(Color(1.0, 0.45, 0.6), 5.0), Vector3.ZERO)
	_beam.top_level = true
	_beam.visible = false
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Called by the level once the Warden is in place (hands need world positions).
func spawn_hands() -> void:
	for side in [-1, 1]:
		var h := WardenHand.new()
		h.warden = self
		h.side = side
		get_parent().add_child(h)
		h.global_position = _hand_home(side)
		hands.append(h)
	max_shield = 0.0
	for h in hands:
		max_shield += h.max_hp
	_update_shield()

func _hand_home(side: int) -> Vector3:
	var fwd := Vector3(sin(_core.rotation.y), 0, cos(_core.rotation.y))
	var right := fwd.cross(Vector3.UP)
	return _core.global_position + right * 3.6 * side + fwd * 0.8 + Vector3(0, -1.6 + sin(_anim * 1.6 + side) * 0.3, 0)

func _update_shield() -> void:
	shield = 0.0
	for h in hands:
		if not h.broken:
			shield += h.hp
	if shield <= 0.0 and phase == 1:
		_set_phase(2)

func activate() -> void:
	active = true
	_next_attack = 2.0
	Sfx.play("shield", 0.0, 0.4)

func _process(delta: float) -> void:
	_anim += delta
	_heart.scale = Vector3.ONE * (1.0 + sin(_anim * 4.0) * 0.08)
	for i in _rings.size():
		_rings[i].rotation = Vector3(_anim * (0.7 + i * 0.3), _anim * 0.4 * (i - 1), _anim * 0.5)
	if _dead:
		return
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	# Hover over the arena, slowly orbiting and always facing Jax
	var want_y := arena_center.y + _hover_y + sin(_anim * 1.3) * 0.35
	if active:
		_orbit += delta * (0.12 if phase == 1 else 0.2)
	var ring_r := 4.0 if phase == 1 else 6.0
	var target := arena_center + Vector3(sin(_orbit) * ring_r, 0, cos(_orbit) * ring_r)
	target.y = want_y
	_core.global_position = _core.global_position.lerp(target, clamp(delta * 1.5, 0.0, 1.0))
	var to := _player.global_position - _core.global_position
	_core.rotation.y = lerp_angle(_core.rotation.y, atan2(to.x, to.z), clamp(delta * 3.0, 0.0, 1.0))
	for h in hands:
		if not h.broken and not h.busy:
			h.global_position = h.global_position.lerp(_hand_home(h.side), clamp(delta * 4.0, 0.0, 1.0))
			h.rotation.y = _core.rotation.y
	if not active:
		return
	_update_sweep(delta)
	if _busy:
		return
	_next_attack -= delta
	if _next_attack <= 0.0:
		_choose_attack()

func _set_phase(p: int) -> void:
	if p <= phase:
		return
	phase = p
	phase_changed.emit(p)
	if p == 2:
		_hover_y = 3.2
		shield = 0.0
		Sfx.play("explode", 0.0, 0.5)
		FX.ring(_core.global_position, Color(0.5, 0.9, 1.0), 8.0, 0.6)
		_next_attack = 2.5
	elif p == 3:
		_hover_y = 2.2
		Sfx.play("alarm", 0.0, 0.6)

func _choose_attack() -> void:
	var live := hands.filter(func(h): return not h.broken)
	var pattern: Array
	if phase == 1:
		pattern = ["slam", "volley", "slam", "slam"]
	elif phase == 2:
		pattern = ["volley", "rain", "volley", "rain"]
	else:
		pattern = ["sweep", "rain", "volley", "rain", "volley"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	if a == "slam" and live.is_empty():
		a = "volley"
	match a:
		"slam":
			_slam(live.pick_random())
		"volley":
			_volley()
			_next_attack = randf_range(1.6, 2.4) if phase == 1 else randf_range(1.2, 1.8)
		"rain":
			_rain()
			_next_attack = randf_range(1.8, 2.4)
		"sweep":
			_start_sweep()
			_next_attack = 4.5

func _slam(h: WardenHand) -> void:
	_busy = true
	h.busy = true
	var target := _player.global_position
	target.y = Terrain.height_at(target.x, target.z)
	var marker := Build.cyl(get_parent(), 3.2, 0.05, Build.glow(Color(1.0, 0.25, 0.3, 0.45), 2.0), target + Vector3.UP * 0.06, Vector3.ZERO, -1.0, 24)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Sfx.play_at("alarm", target, -6.0, 1.2)
	var t := h.create_tween()
	t.tween_property(h, "global_position", target + Vector3.UP * 6.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35 if phase == 1 else 0.2)
	t.tween_property(h, "global_position", target + Vector3.UP * 0.9, 0.18).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		if is_instance_valid(marker):
			marker.queue_free()
		FX.ring(target + Vector3.UP * 0.2, Color(0.6, 0.9, 1.0), 5.0, 0.4)
		FX.sparks(target + Vector3.UP * 0.5, Color(0.8, 0.95, 1.0), 24, 8.0)
		Sfx.play_at("explode", target, 0.0, 0.8)
		if _player.global_position.distance_to(target) < 9.0:
			_player.shake(0.6)
		var d := Vector2(_player.global_position.x - target.x, _player.global_position.z - target.z).length()
		if d < 3.4 and _player.global_position.y < target.y + 2.2:
			_player.take_damage(24.0, target, "slam"))
	t.tween_interval(1.1)
	t.tween_callback(func():
		h.busy = false
		_busy = false
		_next_attack = randf_range(0.8, 1.4))

func _volley() -> void:
	var count := 5 if phase == 1 else 7
	var from := _core.global_position + Vector3(0, 0.3, 0)
	var aim := _player.global_position + Vector3.UP + _player.velocity * 0.2
	var base := (aim - from).normalized()
	var right := base.cross(Vector3.UP).normalized()
	for i in count:
		var off := (i - (count - 1) * 0.5) * 0.09
		var p := Projectile.spawn(get_parent(), from, (base + right * off).normalized() * 24.0, 11.0, "plasma", "enemy", Color(0.5, 0.9, 1.0))
		p.exclude = [_body.get_rid()]
		p.life = 3.0
	Sfx.play_at("phaser", from, 0.0, 0.7)
	FX.flash(from, Color(0.6, 0.95, 1.0), 0.6, 0.15)

func _rain() -> void:
	var count := 4 if phase == 2 else 6
	for i in count:
		var target := _player.global_position + Vector3(randf_range(-5.0, 5.0), 0, randf_range(-5.0, 5.0))
		if i == 0:
			target = _player.global_position + _player.velocity * 0.6
		var flat := Vector2(target.x - arena_center.x, target.z - arena_center.z)
		if flat.length() > arena_radius - 1.0:
			flat = flat.normalized() * (arena_radius - 1.0)
			target = Vector3(arena_center.x + flat.x, target.y, arena_center.z + flat.y)
		target.y = Terrain.height_at(target.x, target.z) + 0.05
		var delay := 0.25 + i * 0.18
		var marker := Build.cyl(get_parent(), 2.2, 0.05, Build.glow(Color(0.5, 0.85, 1.0, 0.4), 2.0), target + Vector3.UP * 0.06, Vector3.ZERO, -1.0, 20)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_tree().create_timer(delay, false).timeout.connect(func():
			if _dead or not is_inside_tree():
				if is_instance_valid(marker):
					marker.queue_free()
				return
			var p := Projectile.spawn(get_parent(), target + Vector3.UP * 16.0, Vector3(0, -26.0, 0), 16.0, "mortar", "enemy", Color(0.55, 0.9, 1.0))
			p.explode_radius = 2.4
			p.life = 2.0
			p.target_marker = marker)
	Sfx.play_at("shield", _core.global_position, 0.0, 0.5)

func _start_sweep() -> void:
	_sweep_t = 0.0
	_sweep_angle = _core.rotation.y + PI * 0.5
	_beam.visible = true
	Sfx.play("alarm", -2.0, 1.4)
	Game.say("Pip", ["Beam! Jump it!", "Low beam incoming - jump!"].pick_random())

func _update_sweep(delta: float) -> void:
	if _sweep_t < 0.0:
		return
	_sweep_t += delta
	_sweep_hit_cd -= delta
	var centre := Vector3(_core.global_position.x, arena_center.y + 0.75, _core.global_position.z)
	if _sweep_t < 0.8:
		# Wind-up: the beam flickers in place
		_beam.visible = int(_sweep_t * 20.0) % 2 == 0
	else:
		_beam.visible = true
		_sweep_angle += delta * 1.15
		var pp := _player.global_position - centre
		var dir := Vector3(sin(_sweep_angle), 0, cos(_sweep_angle))
		var across := Vector3(pp.x, 0, pp.z).cross(dir).length()
		var floor_y := Terrain.height_at(_player.global_position.x, _player.global_position.z)
		if across < 0.7 and _player.global_position.y < floor_y + 1.0 and _sweep_hit_cd <= 0.0 and not _player.dead:
			_sweep_hit_cd = 0.8
			_player.take_damage(18.0, centre, "beam")
			_player.velocity += Vector3.UP * 6.0
	_beam.global_position = centre
	_beam.rotation = Vector3(0, _sweep_angle, 0)
	if _sweep_t > 0.8 + PI / 1.15:
		_sweep_t = -1.0
		_beam.visible = false

func take_damage(amount: float, _from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var warded := phase == 1
	var dealt := amount * (0.1 if warded else 1.0)
	hp -= dealt
	FX.hit_flash(self)
	var head := _core.global_position + Vector3.UP * 2.2
	get_tree().call_group("hud", "damage_number", head, dealt, false)
	if warded:
		Sfx.play_at("shield", head, -4.0, 1.3)
	else:
		Sfx.play_at("clang" if kind.begins_with("wrench") else "hit", head, -2.0, 0.8)
		FX.sparks(_core.global_position, Color(0.7, 0.95, 1.0), 6, 4.0)
	if phase == 2 and hp < max_hp * 0.4:
		_set_phase(3)
	if hp <= 0.0:
		_shatter()

func hand_broken(_h: WardenHand) -> void:
	_update_shield()
	if phase == 1:
		Game.say("Pip", "One fist down! Keep going!")

func _shatter() -> void:
	_dead = true
	active = false
	hp = 0.0
	_beam.visible = false
	remove_from_group("boss")
	remove_from_group("damageable")
	Game.add_xp(500)
	Game.enemies_defeated += 1
	for h in hands:
		if is_instance_valid(h):
			h.queue_free()
	var t := create_tween()
	t.tween_property(_core, "global_position", arena_center + Vector3(0, 1.2, 0), 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		FX.explosion(_core.global_position, 6.0, Color(0.6, 0.95, 1.0))
		FX.ring(_core.global_position, Color(0.6, 0.95, 1.0), 14.0, 0.8)
		Sfx.play("explode", 0.0, 0.6)
		_core.visible = false
		_body.collision_layer = 0
		defeated.emit())
