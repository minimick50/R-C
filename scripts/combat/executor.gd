class_name Executor
extends Node3D
## The Executor: Chairwoman Crane's personal war-walker, a four-legged Krell Board chassis with a
## glass command cockpit, standing guard at the foot of the Lantern. Crane rides it herself this time.
## A hardlight shield covers it, fed by three orbiting Auditor drones. Hit one drone and the others
## cover for it; the shield only drops if all three are shorted together, which takes one Ricochet
## Disc throw bouncing between them. Then the walker stalls, cockpit open, for a few seconds.
## Phase 1: cannon volleys and "invoice" strikes from orbit (watch the gold rings). Phase 2 (two thirds
## health): Board reinforcements, faster drones, and a ram charge down a marked lane (step aside).
## Phase 3 (one third): every ram ends in a shockwave ring (jump it).

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const MAX_HP := 3000.0
const EXPOSED_TIME := 7.0
const SHORT_TIME := 2.6

var display_name := "THE EXECUTOR"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "AUDITOR SHIELD  -  disc all three drones"
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 30.0
var floor_y := 0.0
var exposed := false

var _player: Player
var _rig: Node3D
var _hull: Node3D
var _legs: Array[Node3D] = []
var _cockpit: MeshInstance3D
var _bubble: MeshInstance3D
var _light: OmniLight3D
var _body: StaticBody3D
var _core_target: Node3D
var _drones: Array = []
var _cannons: Array[Node3D] = []
var _anim := 0.0
var _state := "idle"
var _state_t := 0.0
var _attack_i := 0
var _exposed_t := 0.0
var _dead := false
var _hint_t := 0.0
var _waves: Array = []
var _home := Vector3.ZERO
var _ram_from := Vector3.ZERO
var _ram_to := Vector3.ZERO
var _ram_hit := false
var _ram_marker: MeshInstance3D
var _orbit := 0.0

class CoreTarget extends Node3D:
	## The cockpit: passes hits to the walker, which shrugs them off unless the shield is down.
	var boss: Executor
	var hit_radius := 2.2
	var forwarder := true
	func take_damage(amount: float, from: Vector3, kind := "") -> void:
		boss.take_damage(amount, from, kind)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead
	func seeker_aim_point() -> Vector3:
		return global_position

class Drone extends Node3D:
	## An Auditor drone. Shorts out for a moment when the disc strikes it.
	var boss: Executor
	var hit_radius := 1.0
	var shorted_at := -100.0
	var body_mesh: MeshInstance3D
	var eye: MeshInstance3D
	func take_damage(_amount: float, _from: Vector3, kind := "") -> void:
		if boss:
			boss._drone_hit(self, kind)
	func is_shorted() -> bool:
		return Time.get_ticks_msec() * 0.001 - shorted_at < Executor.SHORT_TIME

func _ready() -> void:
	add_to_group("boss")
	_home = arena_center + Vector3(0, 0, -(arena_radius - 11.0))
	_build()

func _build() -> void:
	var hull_mat := Build.mat(Color(0.26, 0.27, 0.31), 0.45, 0.6)
	var krell := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)
	var dark := Build.mat(Color(0.1, 0.1, 0.12), 0.5, 0.6)
	_rig = Node3D.new()
	add_child(_rig)
	_rig.global_position = Vector3(_home.x, floor_y, _home.z)
	_hull = Build.pivot(_rig, Vector3(0, 6.5, 0))
	Build.box(_hull, Vector3(7.0, 2.6, 8.0), hull_mat, Vector3(0, 0, 0))
	Build.box(_hull, Vector3(7.2, 0.5, 8.2), krell, Vector3(0, 1.1, 0))
	Build.box(_hull, Vector3(5.0, 1.6, 5.0), hull_mat, Vector3(0, 2.0, -0.8))
	for k in 5:
		Build.box(_hull, Vector3(0.6, 0.12, 8.1), dark, Vector3(-2.4 + k * 1.2, -1.25, 0))
	# The cockpit, with Crane inside: a gold-tinted glass dome
	_cockpit = Build.sphere(_hull, 1.7, Build.mat(Color(0.95, 0.8, 0.4, 0.55), 0.05, 0.4), Vector3(0, 2.6, 2.4), Vector3(1.2, 0.8, 1.0), 16)
	var crane := Build.pivot(_hull, Vector3(0, 2.4, 2.4))
	Build.box(crane, Vector3(0.5, 0.8, 0.4), Build.mat(Color(0.92, 0.92, 0.94), 0.6), Vector3(0, 0.1, 0))
	Build.sphere(crane, 0.22, Build.mat(Color(0.78, 0.6, 0.5), 0.8), Vector3(0, 0.7, 0), Vector3.ONE, 8)
	Build.box(crane, Vector3(0.3, 0.12, 0.3), Build.mat(Color(0.75, 0.75, 0.78), 0.6), Vector3(0, 0.88, -0.02))
	for side in [-1, 1]:
		var can := Build.pivot(_hull, Vector3(4.1 * side, 0.6, 1.0))
		Build.box(can, Vector3(1.4, 1.4, 2.4), hull_mat, Vector3.ZERO)
		for b in 2:
			Build.cyl(can, 0.18, 2.4, dark, Vector3(0.35 * (b * 2 - 1), 0, 1.8), Vector3(90, 0, 0), -1.0, 8)
		Build.box(can, Vector3(1.45, 0.3, 2.45), krell, Vector3(0, 0.55, 0))
		_cannons.append(can)
	for ix in [-1, 1]:
		for iz in [-1, 1]:
			var leg := Build.pivot(_rig, Vector3(3.2 * ix, 6.0, 3.2 * iz))
			Build.box(leg, Vector3(1.0, 1.0, 4.0), hull_mat, Vector3(1.6 * ix, 0.6, 1.6 * iz), Vector3(0, rad_to_deg(atan2(ix, iz)), 0))
			Build.box(leg, Vector3(0.9, 6.6, 0.9), hull_mat, Vector3(3.0 * ix, -2.8, 3.0 * iz))
			Build.box(leg, Vector3(1.6, 0.4, 1.6), krell, Vector3(3.0 * ix, -6.0, 3.0 * iz))
			_legs.append(leg)
	_bubble = Build.sphere(_rig, 7.2, Build.mat(Color(0.95, 0.8, 0.35, 0.16), 0.05, 0.3), Vector3(0, 6.5, 0), Vector3(1.0, 0.85, 1.0), 24)
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.label(_hull, "KRELL BOARD  -  EXECUTIVE", Vector3(0, 3.4, -3.6), Color(1.0, 0.8, 0.3), 48)
	_light = Build.light(_rig, Vector3(0, 9.0, 5.0), Color(1.0, 0.8, 0.4), 2.4, 20.0)
	_body = StaticBody3D.new()
	_body.collision_layer = 8
	_body.collision_mask = 0
	_hull.add_child(_body)
	Build.collider_box(_body, Vector3(7.0, 4.4, 8.0), Vector3(0, 0.8, 0))
	_core_target = CoreTarget.new()
	_core_target.boss = self
	_hull.add_child(_core_target)
	_core_target.position = Vector3(0, 2.6, 3.0)
	_core_target.add_to_group("damageable")
	for i in 3:
		var d := Drone.new()
		d.boss = self
		add_child(d)
		d.body_mesh = Build.sphere(d, 0.6, Build.mat(Color(0.9, 0.88, 0.85), 0.3, 0.5), Vector3.ZERO, Vector3(1, 0.7, 1), 12)
		Build.torus(d, 0.7, 0.85, krell, Vector3.ZERO)
		d.eye = Build.sphere(d, 0.2, Build.glow(Color(1.0, 0.8, 0.3), 4.0), Vector3(0, 0, 0.5), Vector3.ONE, 8)
		d.eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hb := StaticBody3D.new()
		hb.collision_layer = 8
		hb.collision_mask = 0
		d.add_child(hb)
		Build.collider_box(hb, Vector3(1.4, 1.0, 1.4), Vector3.ZERO)
		d.add_to_group("damageable")
		d.add_to_group("disc_priority")
		_drones.append(d)
	_place_drones(0.0)

## Where the level points markers at during the fight.
func walker_position() -> Vector3:
	return _rig.global_position + Vector3(0, 7.0, 0)

func core_position() -> Vector3:
	return _core_target.global_position

func drone_positions() -> Array:
	var out := []
	for d in _drones:
		out.append((d as Node3D).global_position)
	return out

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("engine", walker_position(), 2.0, 0.5)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

# ------------------------------------------------------------------ drones and shield
func _drone_radius() -> float:
	return 6.5 if phase == 1 else (7.0 if phase == 2 else 7.5)

func _place_drones(delta: float) -> void:
	_orbit += delta * (0.5 if phase == 1 else (0.75 if phase == 2 else 1.0))
	var c := _rig.global_position + Vector3(0, 11.0, 0)
	for i in _drones.size():
		var d: Drone = _drones[i]
		if exposed:
			# Shield's down: the drones sag, sparking, to the floor beside the walker
			var rest := c + Vector3(cos(i * TAU / 3.0) * 6.0, -9.5, sin(i * TAU / 3.0) * 6.0)
			d.global_position = d.global_position.lerp(rest, clampf(delta * 3.0, 0.0, 1.0))
			continue
		var a := _orbit + i * TAU / 3.0
		var bob := sin(_anim * 2.0 + i) * 0.6
		d.global_position = c + Vector3(cos(a) * _drone_radius(), bob + (i - 1) * 0.5, sin(a) * _drone_radius())
		d.rotation.y = -a
		var hot := d.is_shorted()
		d.eye.material_override = Build.glow(Color(0.5, 1.0, 0.85), 4.0) if hot else Build.glow(Color(1.0, 0.8, 0.3), 4.0)

func _drone_hit(d: Drone, kind: String) -> void:
	if _dead or not active or exposed:
		return
	if kind != "disc":
		FX.sparks(d.global_position, Color(1.0, 0.85, 0.4), 4, 3.0)
		Sfx.play_at("shield", d.global_position, -8.0, 1.5)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			Game.say("Pip", "The drones are covering for each other! Disc them - one throw, all three!" if Game.weapons.has("disc") else "Those drones just shrug it off.")
		return
	d.shorted_at = Time.get_ticks_msec() * 0.001
	FX.sparks(d.global_position, Color(0.5, 1.0, 0.85), 16, 6.0)
	Sfx.play_at("crystal", d.global_position, 0.0, 0.9)
	var shorted := 0
	for o in _drones:
		if (o as Drone).is_shorted():
			shorted += 1
	shield = 1.0 - float(shorted) / 3.0
	if shorted >= 3:
		_drop_shield()
	elif _hint_t <= 2.0:
		_hint_t = 6.0
		Game.say("Pip", ["One drone's down - but the others are rebooting it! All three in one throw!", "Shorted! %d of 3 - get the rest before it comes back!" % shorted].pick_random())

func _drop_shield() -> void:
	exposed = true
	shield = 0.0
	_exposed_t = EXPOSED_TIME
	_bubble.visible = false
	_clear_ram()
	_set_state("stalled")
	var tw := create_tween()
	tw.tween_property(_hull, "position:y", 4.4, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_hull, "rotation:x", 0.2, 0.5)
	tw.tween_callback(func():
		FX.ring(Vector3(_rig.global_position.x, floor_y + 0.2, _rig.global_position.z), Color(1.0, 0.8, 0.4), 9.0, 0.5)
		Sfx.play("explode", 0.0, 0.6)
		if _player:
			_player.shake(0.6))
	_cockpit.material_override = Build.glow(Color(1.0, 0.85, 0.5, 0.8), 2.5)
	Sfx.play_at("shield", walker_position(), 4.0, 0.5)
	if _hint_t <= 2.0:
		_hint_t = 10.0
		Game.say("Pip", ["Shield's down! It's stalled - hit the cockpit!", "All three drones out! The cockpit, Jax, now!", "Seven seconds! Everything at the glass!"].pick_random())

func _raise_shield() -> void:
	exposed = false
	shield = 1.0
	_bubble.visible = true
	_cockpit.material_override = null
	for d in _drones:
		(d as Drone).shorted_at = -100.0
	var tw := create_tween()
	tw.tween_property(_hull, "position:y", 6.5, 0.7).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_hull, "rotation:x", 0.0, 0.7)
	Sfx.play_at("shield", walker_position(), 0.0, 0.8)
	_set_state("idle")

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
	if _dead:
		return
	_place_drones(delta)
	_bubble.scale = Vector3(1.0, 0.85, 1.0) * (1.0 + sin(_anim * 3.0) * 0.015)
	if exposed:
		_exposed_t -= delta
		if _exposed_t <= 0.0:
			_raise_shield()
		return
	# The walker turns to face Jax and paces side to side
	var to := _player.global_position - _rig.global_position
	var want_yaw := atan2(to.x, to.z)
	if _state != "ram":
		_rig.rotation.y = lerp_angle(_rig.rotation.y, want_yaw, clampf(delta * 1.6, 0.0, 1.0))
	for i in _legs.size():
		_legs[i].rotation.x = sin(_anim * 2.2 + i * 1.6) * 0.06
	_hull.position.y = 6.5 + sin(_anim * 1.5) * 0.15
	match _state:
		"idle":
			var pace := Vector3(_home.x + sin(_anim * 0.35) * 9.0, floor_y, _home.z)
			_rig.global_position = _rig.global_position.lerp(pace, clampf(delta * 1.2, 0.0, 1.0))
			var wait := 2.3 if phase == 1 else (1.9 if phase == 2 else 1.5)
			if active and _state_t > wait:
				_choose_attack()
		"volley":
			if _state_t > 2.2:
				_set_state("idle")
		"invoice":
			if _state_t > 2.4:
				_set_state("idle")
		"ram_wind":
			if _state_t > 1.3:
				_set_state("ram")
				Sfx.play_at("boost", walker_position(), 4.0, 0.5)
		"ram":
			_update_ram(delta)
		"ram_back":
			_rig.global_position = _rig.global_position.lerp(Vector3(_home.x, floor_y, _home.z), clampf(delta * 1.5, 0.0, 1.0))
			if _state_t > 2.0:
				_set_state("idle")

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["volley", "invoice", "volley", "invoice"]
	elif phase == 2:
		pattern = ["volley", "ram", "invoice", "volley", "ram"]
	else:
		pattern = ["ram", "invoice", "volley", "ram", "invoice", "volley"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"volley":
			_volley()
		"invoice":
			_invoice()
		"ram":
			_begin_ram()

func _floor_point(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	if flat.length() > arena_radius - 1.5:
		flat = flat.normalized() * (arena_radius - 1.5)
	return Vector3(arena_center.x + flat.x, floor_y + 0.05, arena_center.z + flat.y)

func _volley() -> void:
	_set_state("volley")
	var count := 4 if phase == 1 else (6 if phase == 2 else 8)
	for i in count:
		get_tree().create_timer(0.3 + i * 0.2).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null or exposed:
				return
			var can: Node3D = _cannons[i % 2]
			var from := can.global_position + can.global_basis * Vector3(0, 0, 3.0)
			var target := _player.global_position + Vector3(0, 1.0, 0) + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.25
			target += Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
			var p := Projectile.spawn(get_parent(), from, (target - from).normalized() * 34.0, 9.0, "cannon", "enemy", Color(1.0, 0.75, 0.25))
			p.exclude = [_body.get_rid()]
			FX.flash(from, Color(1.0, 0.8, 0.3), 0.6, 0.08)
			Sfx.play_at("blaster", from, -2.0, 0.7))

func _invoice() -> void:
	## Orbital "invoice" strikes: gold rings on the floor, then a beam from the Ledger in orbit.
	_set_state("invoice")
	Sfx.play_at("alarm", walker_position(), -2.0, 1.1)
	var count := 3 if phase == 1 else (5 if phase == 2 else 7)
	for i in count:
		var target := _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.8
		if i > 0:
			target += Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
		target = _floor_point(target)
		var marker := Build.cyl(get_parent(), 2.6, 0.05, Build.glow(Color(1.0, 0.82, 0.3, 0.5), 2.0), target + Vector3.UP * 0.07, Vector3.ZERO, -1.0, 20)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_tree().create_timer(1.2 + i * 0.12).timeout.connect(func():
			if is_instance_valid(marker):
				marker.queue_free()
			if _dead or not is_inside_tree():
				return
			var beam := Build.cyl(get_parent(), 1.0, 80.0, Build.glow(Color(1.0, 0.9, 0.55, 0.8), 4.0), target + Vector3(0, 40.0, 0), Vector3.ZERO, -1.0, 10)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tw := beam.create_tween()
			tw.tween_property(beam, "scale", Vector3(0.05, 1.0, 0.05), 0.35)
			tw.tween_callback(beam.queue_free)
			FX.ring(target + Vector3.UP * 0.1, Color(1.0, 0.85, 0.4), 3.0, 0.3)
			Sfx.play_at("explode", target, -4.0, 1.1)
			if _player and not _player.dead:
				var d := Vector2(_player.global_position.x - target.x, _player.global_position.z - target.z).length()
				if d < 2.8:
					_player.take_damage(18.0, target, "invoice")
					_player.velocity += Vector3.UP * 5.0)

func _begin_ram() -> void:
	_set_state("ram_wind")
	_ram_from = Vector3(_rig.global_position.x, floor_y, _rig.global_position.z)
	var aim := _floor_point(_player.global_position)
	var dir := (aim - _ram_from)
	dir.y = 0.0
	dir = dir.normalized()
	_ram_to = _floor_point(_ram_from + dir * (arena_radius * 1.5))
	_ram_to.y = floor_y
	_ram_hit = false
	_rig.rotation.y = atan2(dir.x, dir.z)
	var length := _ram_from.distance_to(_ram_to)
	var mid := (_ram_from + _ram_to) * 0.5
	_clear_ram()
	_ram_marker = Build.box(get_parent(), Vector3(5.0, 0.05, length), Build.glow(Color(1.0, 0.3, 0.2, 0.45), 2.0), mid + Vector3.UP * 0.08, Vector3(0, rad_to_deg(atan2(dir.x, dir.z)), 0))
	_ram_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Sfx.play_at("alarm", walker_position(), 0.0, 0.7)
	if not Game.flags.has("executor_ram_hint"):
		Game.flags["executor_ram_hint"] = true
		Game.say("Pip", "It's lining up a charge! Get out of the red lane!")

func _clear_ram() -> void:
	if _ram_marker != null and is_instance_valid(_ram_marker):
		_ram_marker.queue_free()
	_ram_marker = null

func _update_ram(_delta: float) -> void:
	var k := clampf(_state_t / 1.1, 0.0, 1.0)
	_rig.global_position = _ram_from.lerp(_ram_to, k * k)
	if int(_state_t * 20.0) % 2 == 0:
		FX.sparks(_rig.global_position + Vector3.UP * 0.3, Color(1.0, 0.7, 0.3), 3, 4.0)
	if not _ram_hit and _player and not _player.dead:
		var rel := _player.global_position - _rig.global_position
		if Vector2(rel.x, rel.z).length() < 4.5 and rel.y < 6.0:
			_ram_hit = true
			_player.take_damage(22.0, _rig.global_position, "ram")
			var push := (_ram_to - _ram_from).normalized()
			_player.velocity += push * 10.0 + Vector3.UP * 6.0
			_player.shake(0.7)
	if k >= 1.0:
		_clear_ram()
		FX.ring(Vector3(_rig.global_position.x, floor_y + 0.2, _rig.global_position.z), Color(1.0, 0.7, 0.3), 6.0, 0.4)
		Sfx.play_at("explode", _rig.global_position, 0.0, 0.5)
		if phase >= 3:
			_spawn_wave(Vector3(_rig.global_position.x, floor_y, _rig.global_position.z))
		_set_state("ram_back")

func _spawn_wave(at: Vector3) -> void:
	var ring := Build.torus(get_parent(), 0.85, 1.0, Build.glow(Color(1.0, 0.8, 0.35, 0.85), 3.5), at + Vector3.UP * 0.15)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waves.append({"node": ring, "centre": at, "r": 2.0, "hit": false})

func _update_waves(delta: float) -> void:
	for w in _waves.duplicate():
		w["r"] += delta * 10.0
		var ring: MeshInstance3D = w["node"]
		var r: float = w["r"]
		ring.scale = Vector3(r, 1.4, r)
		if r > 20.0:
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
		FX.sparks(at + (from - at).normalized() * 2.5, Color(1.0, 0.85, 0.4), 4, 3.0)
		Sfx.play_at("shield", at, -10.0, 1.2)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			Game.say("Pip", "Hardlight shield! It's fed by those three drones - disc them all in one throw." if Game.weapons.has("disc") else "Hardlight shield!")
		return
	hp = maxf(0.0, hp - amount)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.6, amount, false)
	FX.sparks(at, Color(1.0, 0.8, 0.4), 6, 4.0)
	Sfx.play_at("clang" if kind.begins_with("wrench") else "hit", at, -2.0, 0.9)
	if hp <= 0.0:
		_fall()
		return
	var want := 1 if hp > MAX_HP * 0.6667 else (2 if hp > MAX_HP * 0.3333 else 3)
	if want > phase:
		phase = want
		_attack_i = 0
		_raise_shield()
		phase_changed.emit(phase)
		call_reinforcements.emit()

func _fall() -> void:
	_dead = true
	active = false
	exposed = false
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	_clear_ram()
	for w in _waves:
		if is_instance_valid(w["node"]):
			w["node"].queue_free()
	_waves.clear()
	for d in _drones:
		(d as Node3D).remove_from_group("damageable")
		var tw2 := (d as Node3D).create_tween()
		tw2.tween_property(d, "global_position", (d as Node3D).global_position + Vector3(randf_range(-3, 3), -8.0, randf_range(-3, 3)), 0.8).set_ease(Tween.EASE_IN)
		tw2.tween_callback(func():
			FX.explosion((d as Node3D).global_position, 1.4, Color(1.0, 0.75, 0.3))
			(d as Node3D).visible = false)
	_bubble.visible = false
	Game.add_xp(1300)
	Game.enemies_defeated += 1
	var tw := create_tween()
	tw.tween_callback(func():
		FX.explosion(walker_position(), 4.0, Color(1.0, 0.7, 0.3))
		Sfx.play("explode", 0.0, 0.5))
	tw.tween_property(_hull, "position:y", 2.4, 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hull, "rotation:z", 0.25, 1.2)
	for l in _legs:
		tw.parallel().tween_property(l, "rotation:x", 0.5, 1.2)
	tw.tween_callback(func():
		FX.ring(Vector3(_rig.global_position.x, floor_y + 0.2, _rig.global_position.z), Color(1.0, 0.7, 0.3), 14.0, 0.8)
		Sfx.play("explode", 2.0, 0.4)
		_light.light_color = Color(1.0, 0.4, 0.2))
	tw.tween_interval(1.0)
	tw.tween_callback(func(): defeated.emit())

## Crane's escape pod blasts out of the wreck and streaks for orbit.
func eject() -> void:
	var pod := Build.sphere(get_parent(), 0.9, Build.mat(Color(0.95, 0.75, 0.2), 0.4, 0.5), core_position(), Vector3.ONE, 12)
	var trail := Build.light(pod, Vector3.ZERO, Color(1.0, 0.75, 0.35), 3.0, 10.0)
	trail.visible = true
	_cockpit.visible = false
	FX.explosion(core_position(), 2.0, Color(1.0, 0.85, 0.5))
	Sfx.play("boost", 2.0, 0.6)
	var tw := pod.create_tween()
	tw.tween_property(pod, "global_position", core_position() + Vector3(20, 160, -60), 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(pod.queue_free)

## For a reload after the fight: the wreck sits dead in the plaza.
func rest_wrecked() -> void:
	_dead = true
	active = false
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	for d in _drones:
		(d as Node3D).remove_from_group("damageable")
		(d as Node3D).visible = false
	_bubble.visible = false
	_cockpit.visible = false
	_hull.position.y = 2.4
	_hull.rotation.z = 0.25
	for l in _legs:
		l.rotation.x = 0.5
	_light.light_color = Color(1.0, 0.4, 0.2)
	_light.light_energy = 0.8
