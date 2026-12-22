class_name Juggernaut
extends Node3D
## Director Vance's Juggernaut: a four-legged Krell assault walker with Vance in the cockpit.
## Phase 1: three aegis drones hold a shield over it, so damage barely scratches the hull.
## Phase 2: shield down. It stalks the plaza with cannon volleys, missile barrages and stomp
## shockwaves that ripple outward and have to be jumped.
## Phase 3 (below 40%): it relaunches two drones and calls troopers in by drop pod.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

var display_name := "DIRECTOR VANCE  -  JUGGERNAUT"
var max_hp := 2400.0
var hp := 2400.0
var shield := 0.0
var max_shield := 1.0
var shield_hint := "AEGIS SHIELD  -  shoot down the drones (Seeker Swarm locks on)"
var hit_radius := 2.5
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 20.0

var drones: Array = []
var _player: Player
var _root: Node3D
var _hull: Node3D
var _body: StaticBody3D
var _legs: Array[Node3D] = []
var _cannons: Array[Node3D] = []
var _vance: Humanoid
var _eye: MeshInstance3D
var _anim := 0.0
var _walk_angle := 0.0
var _next_attack := 2.5
var _attack_i := 0
var _busy := false
var _dead := false
var _waves: Array = []

func _ready() -> void:
	add_to_group("boss")
	add_to_group("damageable")
	_build()

func _build() -> void:
	var paint := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)
	var dark := Build.mat(Color(0.14, 0.15, 0.18), 0.45, 0.7)
	var metal := Build.mat(Color(0.38, 0.4, 0.44), 0.35, 0.8)
	var red := Build.mat(Color(0.75, 0.18, 0.15), 0.5, 0.3)
	_root = Node3D.new()
	add_child(_root)
	_hull = Build.pivot(_root, Vector3(0, 5.2, 0))
	Build.box(_hull, Vector3(4.4, 1.8, 5.0), paint, Vector3(0, 0, 0))
	Build.box(_hull, Vector3(4.6, 0.3, 5.2), dark, Vector3(0, -0.9, 0))
	for i in 4:
		Build.box(_hull, Vector3(4.42, 0.12, 0.25), dark, Vector3(0, 0.3, -1.8 + i * 1.2), Vector3(0, 0, 0))
	# Cockpit with Vance inside
	Build.box(_hull, Vector3(2.2, 1.4, 1.8), dark, Vector3(0, 1.2, 1.6))
	var glass := Build.mat(Color(0.5, 0.8, 1.0, 0.35), 0.05, 0.3)
	Build.box(_hull, Vector3(1.9, 1.0, 0.08), glass, Vector3(0, 1.3, 2.52), Vector3(-15, 0, 0))
	_vance = Humanoid.new()
	_hull.add_child(_vance)
	_vance.build({
		"skin": Color(0.85, 0.7, 0.6), "hair": Color(0.85, 0.85, 0.82), "hair_style": "short",
		"top": Color(0.95, 0.95, 0.92), "top2": Color(0.75, 0.18, 0.15), "pants": Color(0.2, 0.2, 0.24),
		"boots": Color(0.1, 0.1, 0.12), "gloves": Color(0.1, 0.1, 0.12), "pauldrons": true, "plate": Color(0.95, 0.72, 0.15),
	})
	_vance.scale = Vector3.ONE * 0.62
	_vance.position = Vector3(0, 0.55, 1.75)
	_eye = Build.box(_hull, Vector3(2.6, 0.12, 0.05), Build.glow(Color(1.0, 0.35, 0.2), 4.0), Vector3(0, 0.25, 2.52))
	# Missile racks on the back
	for side in [-1, 1]:
		var rack := Build.box(_hull, Vector3(1.2, 1.0, 1.6), metal, Vector3(1.4 * side, 1.4, -1.4))
		for k in 6:
			Build.sphere(rack, 0.12, red, Vector3(-0.35 + (k % 3) * 0.35, 0.25 - floor(k / 3) * 0.4, 0.82), Vector3.ONE, 6)
	Build.cyl(_hull, 0.05, 2.0, dark, Vector3(-1.6, 2.2, -2.0))
	Build.sphere(_hull, 0.12, Build.glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(-1.6, 3.2, -2.0), Vector3.ONE, 6)
	Build.label(_hull, "KRELL CONSOLIDATED", Vector3(0, 0.3, -2.55), Color(0.15, 0.15, 0.17), 40, false).rotation_degrees = Vector3(0, 180, 0)
	# Cannon arms
	for side in [-1, 1]:
		var arm := Build.pivot(_hull, Vector3(2.6 * side, -0.1, 0.8))
		Build.sphere(arm, 0.6, dark, Vector3.ZERO, Vector3.ONE, 10)
		Build.box(arm, Vector3(0.8, 0.8, 2.4), paint, Vector3(0, 0, 0.9))
		Build.cyl(arm, 0.22, 1.4, metal, Vector3(0, 0, 2.6), Vector3(90, 0, 0))
		Build.torus(arm, 0.22, 0.32, dark, Vector3(0, 0, 3.3), Vector3(90, 0, 0))
		var m := Node3D.new()
		m.name = "Muzzle"
		m.position = Vector3(0, 0, 3.4)
		arm.add_child(m)
		_cannons.append(arm)
	# Four legs
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sz := -1.0 if i < 2 else 1.0
		var hip := Build.pivot(_root, Vector3(2.1 * sx, 4.6, 1.8 * sz))
		Build.sphere(hip, 0.6, dark, Vector3.ZERO, Vector3.ONE, 10)
		var thigh := Build.box(hip, Vector3(0.6, 0.6, 3.0), paint, Vector3(1.0 * sx, 0.5, 0.0), Vector3(0, 0, -30 * sx))
		thigh.rotation_degrees = Vector3(0, 90 * sx, -25)
		Build.box(hip, Vector3(0.5, 4.8, 0.5), metal, Vector3(2.2 * sx, -1.8, 0.4 * sz))
		Build.box(hip, Vector3(1.4, 0.4, 1.6), dark, Vector3(2.2 * sx, -4.4, 0.4 * sz))
		Build.box(hip, Vector3(0.7, 0.8, 0.7), red, Vector3(2.2 * sx, 0.6, 0.4 * sz))
		_legs.append(hip)
	Build.light(_hull, Vector3(0, -1.5, 2.5), Color(1.0, 0.6, 0.35), 2.0, 14.0)
	_body = StaticBody3D.new()
	_body.collision_layer = 4
	_body.collision_mask = 0
	_hull.add_child(_body)
	Build.collider_box(_body, Vector3(4.6, 3.6, 5.4), Vector3(0, 0.4, 0.2))

## Where drone tethers attach, and where seekers aim.
func shield_point() -> Vector3:
	return _hull.global_position + Vector3.UP * 1.2

func spawn_drones(count := 3) -> void:
	for d in drones:
		if is_instance_valid(d):
			d.queue_free()
	drones.clear()
	for i in count:
		var d := JuggernautDrone.new()
		d.boss = self
		d.index = i
		get_parent().add_child(d)
		d.global_position = _drone_spot(i, count)
		drones.append(d)
	max_shield = 0.0
	for d in drones:
		max_shield += d.max_hp
	_update_shield()

func _drone_spot(i: int, count: int) -> Vector3:
	var a := _anim * 0.8 + i * TAU / count
	return _hull.global_position + Vector3(sin(a) * 7.0, 3.8 + sin(_anim * 2.0 + i) * 0.5, cos(a) * 7.0)

func _update_shield() -> void:
	shield = 0.0
	for d in drones:
		if is_instance_valid(d) and not d.broken:
			shield += d.hp
	if shield <= 0.0 and phase == 1:
		_set_phase(2)

func drone_down(_d: JuggernautDrone) -> void:
	_update_shield()
	if shield > 0.0:
		Game.say("Pip", ["Drone down! Keep popping them!", "That's one fewer shield drone. Nice shooting."].pick_random())
	elif phase == 3:
		Game.say("Pip", "Shield's down again - unload on it!")

func activate() -> void:
	active = true
	_next_attack = 2.0
	Sfx.play("alarm", -2.0, 0.6)

func _process(delta: float) -> void:
	_anim += delta
	_update_waves(delta)
	if _dead:
		return
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	var count := drones.size()
	for i in count:
		var d: JuggernautDrone = drones[i]
		if is_instance_valid(d) and not d.broken:
			d.global_position = d.global_position.lerp(_drone_spot(i, count), clamp(delta * 3.0, 0.0, 1.0))
	# Nobody rides the Juggernaut: anything standing on the hull gets thrown off
	var rel := _player.global_position - _hull.global_position
	if active and Vector2(rel.x, rel.z).length() < 4.0 and rel.y > -1.2 and rel.y < 4.0:
		var out := Vector3(rel.x, 0, rel.z)
		if out.length() < 0.2:
			out = _root.global_transform.basis.z
		_player.velocity = out.normalized() * 14.0 + Vector3.UP * 5.0
	var to := _player.global_position - _root.global_position
	to.y = 0
	_root.rotation.y = lerp_angle(_root.rotation.y, atan2(to.x, to.z), clamp(delta * (1.2 if phase == 1 else 2.0), 0.0, 1.0))
	for c in _cannons:
		var aim := _player.global_position + Vector3.UP - c.global_position
		c.rotation.x = lerp(c.rotation.x, -atan2(aim.y, Vector2(aim.x, aim.z).length()), clamp(delta * 4.0, 0.0, 1.0))
	var moving := false
	if active and not _busy:
		_walk_angle += delta * (0.08 if phase == 1 else (0.14 if phase == 2 else 0.2))
		var r := 8.0 if phase == 1 else 11.0
		var target := arena_center + Vector3(sin(_walk_angle) * r, 0, cos(_walk_angle) * r)
		var step := target - global_position
		step.y = 0
		if step.length() > 0.3:
			moving = true
			global_position += step.normalized() * min(step.length(), delta * 3.2)
	global_position.y = Terrain.height_at(global_position.x, global_position.z)
	var gait := _anim * 4.0 if moving else 0.0
	for i in _legs.size():
		var ph := gait + (PI if i == 1 or i == 2 else 0.0)
		_legs[i].rotation.x = sin(ph) * 0.22
		_legs[i].position.y = 4.6 + max(0.0, sin(ph)) * 0.25
	_hull.position.y = 5.2 + abs(sin(gait)) * 0.12
	_vance.rotation.y = sin(_anim * 0.7) * 0.4
	_eye.visible = fmod(_anim, 1.6) < 1.3 or not active
	if not active or _busy:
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
		shield = 0.0
		Sfx.play("explode", 0.0, 0.5)
		FX.ring(shield_point(), Color(0.4, 0.9, 1.0), 9.0, 0.6)
		_next_attack = 2.0
	elif p == 3:
		Sfx.play("alarm", 0.0, 0.5)
		spawn_drones(2)
		call_reinforcements.emit()
		_next_attack = 1.5

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["volley", "stomp", "volley", "missiles"]
	elif phase == 2:
		pattern = ["missiles", "stomp", "volley", "stomp", "missiles", "volley"]
	else:
		pattern = ["stomp", "missiles", "volley", "stomp", "missiles"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"volley":
			_volley()
			_next_attack = randf_range(1.8, 2.4) if phase < 3 else randf_range(1.3, 1.8)
		"missiles":
			_missiles()
			_next_attack = randf_range(2.6, 3.2) if phase < 3 else 2.2
		"stomp":
			_stomp()

func _volley() -> void:
	var shots := 6 if phase == 1 else 8
	for k in shots:
		get_tree().create_timer(k * 0.14, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null:
				return
			var c: Node3D = _cannons[k % 2]
			var from := c.get_node("Muzzle").global_position as Vector3
			var aim := _player.global_position + Vector3.UP + _player.velocity * 0.35
			var dir := ((aim - from).normalized() + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * 0.03).normalized()
			var p := Projectile.spawn(get_parent(), from, dir * 30.0, 10.0, "plasma", "enemy", Color(1.0, 0.45, 0.2))
			p.exclude = [_body.get_rid()]
			p.life = 3.0
			FX.flash(from, Color(1.0, 0.6, 0.3), 0.4, 0.08)
			Sfx.play_at("blaster", from, -2.0, 0.55))

func _missiles() -> void:
	var count := 5 if phase == 1 else (7 if phase == 2 else 9)
	Sfx.play_at("engine", shield_point(), -4.0, 1.8)
	for i in count:
		var target := _player.global_position + Vector3(randf_range(-6.0, 6.0), 0, randf_range(-6.0, 6.0))
		if i == 0:
			target = _player.global_position + _player.velocity * 0.7
		var flat := Vector2(target.x - arena_center.x, target.z - arena_center.z)
		if flat.length() > arena_radius - 1.0:
			flat = flat.normalized() * (arena_radius - 1.0)
			target = Vector3(arena_center.x + flat.x, target.y, arena_center.z + flat.y)
		target.y = Terrain.height_at(target.x, target.z) + 0.05
		var marker := Build.cyl(get_parent(), 2.4, 0.05, Build.glow(Color(1.0, 0.3, 0.2, 0.45), 2.0), target + Vector3.UP * 0.06, Vector3.ZERO, -1.0, 20)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var from := shield_point() + Vector3(randf_range(-1.5, 1.5), 1.5, -1.4)
		FX.flash(from, Color(1.0, 0.6, 0.3), 0.3, 0.1)
		get_tree().create_timer(0.5 + i * 0.16, false).timeout.connect(func():
			if _dead or not is_inside_tree():
				if is_instance_valid(marker):
					marker.queue_free()
				return
			var p := Projectile.spawn(get_parent(), target + Vector3(randf_range(-3, 3), 22.0, randf_range(-3, 3)), Vector3.ZERO, 15.0, "seeker", "enemy", Color(1.0, 0.4, 0.2))
			p.velocity = (target - p.global_position).normalized() * 30.0
			p._orient()
			p.explode_radius = 2.6
			p.life = 2.0
			p.target_marker = marker)

func _stomp() -> void:
	_busy = true
	var t := create_tween()
	t.tween_property(_hull, "position:y", 6.4, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_hull, "position:y", 4.6, 0.14).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		var c := global_position + Vector3.UP * 0.15
		_spawn_wave(c)
		if phase == 3:
			get_tree().create_timer(0.6, false).timeout.connect(func():
				if not _dead and is_inside_tree():
					_spawn_wave(global_position + Vector3.UP * 0.15))
		Sfx.play_at("explode", c, 0.0, 0.6)
		FX.sparks(c, Color(1.0, 0.8, 0.5), 24, 9.0)
		if _player.global_position.distance_to(c) < 16.0:
			_player.shake(0.7))
	t.tween_interval(0.7)
	t.tween_callback(func():
		_busy = false
		_next_attack = randf_range(1.0, 1.6))

func _spawn_wave(c: Vector3) -> void:
	var ring := Build.torus(get_parent(), 0.85, 1.0, Build.glow(Color(1.0, 0.55, 0.25, 0.8), 3.0), c)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waves.append({"node": ring, "centre": c, "r": 1.0, "hit": false})

func _update_waves(delta: float) -> void:
	for w in _waves.duplicate():
		w["r"] += delta * 11.0
		var ring: MeshInstance3D = w["node"]
		var r: float = w["r"]
		ring.scale = Vector3(r, 1.0, r)
		if r > arena_radius + 2.0:
			ring.queue_free()
			_waves.erase(w)
			continue
		if _player == null or w["hit"] or _player.dead:
			continue
		var c: Vector3 = w["centre"]
		var d := Vector2(_player.global_position.x - c.x, _player.global_position.z - c.z).length()
		var floor_y := Terrain.height_at(_player.global_position.x, _player.global_position.z)
		if abs(d - r) < 0.9 and _player.global_position.y < floor_y + 0.8:
			w["hit"] = true
			_player.take_damage(20.0, c, "shockwave")
			_player.velocity += Vector3.UP * 7.0

func take_damage(amount: float, _from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var warded := shield > 0.0
	var dealt := amount * (0.1 if warded else 1.0)
	hp -= dealt
	FX.hit_flash(self)
	var head := shield_point() + Vector3.UP * 2.0
	get_tree().call_group("hud", "damage_number", head, dealt, false)
	if warded:
		Sfx.play_at("shield", head, -4.0, 1.2)
	else:
		Sfx.play_at("clang" if kind.begins_with("wrench") else "hit", head, -2.0, 0.6)
		FX.sparks(shield_point(), Color(1.0, 0.7, 0.3), 6, 4.0)
	if phase == 2 and hp < max_hp * 0.4:
		_set_phase(3)
	if hp <= 0.0:
		_wreck()

func _wreck() -> void:
	_dead = true
	active = false
	hp = 0.0
	remove_from_group("boss")
	remove_from_group("damageable")
	Game.add_xp(650)
	Game.enemies_defeated += 1
	for d in drones:
		if is_instance_valid(d):
			d.queue_free()
	_body.collision_layer = 0
	var t := create_tween()
	for k in 5:
		t.tween_callback(func():
			FX.explosion(shield_point() + Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2)), 3.0, Color(1.0, 0.6, 0.3))
			Sfx.play("explode", -2.0, randf_range(0.7, 1.1)))
		t.tween_interval(0.3)
	t.tween_property(_hull, "position:y", 2.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_hull, "rotation_degrees:z", 12.0, 0.6)
	t.tween_callback(func():
		FX.explosion(shield_point(), 6.0, Color(1.0, 0.6, 0.3))
		FX.ring(global_position + Vector3.UP * 0.3, Color(1.0, 0.6, 0.3), 14.0, 0.8)
		Sfx.play("explode", 0.0, 0.5)
		_vance.visible = false
		_eye.visible = false
		defeated.emit())

## Where the level puts the escaping Director for the cutscene.
func cockpit_position() -> Vector3:
	return _hull.global_position + _hull.global_transform.basis * Vector3(0, 1.2, 1.6)
