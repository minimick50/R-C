class_name Liquidator
extends Node3D
## The Liquidator: Chairwoman Crane's last ship, a Krell Board asset-recovery barge that hovers over the
## Heart Garden draining the Heartseed's light. Crane flies it herself from the bridge tower.
## Its reactor hangs underneath, sealed behind three armour plates. Each plate has a tether ring: pull
## it off with the Lumen Tether. A pulled plate grows back after a few seconds unless all three are off
## together; then the reactor is open, the barge sags low, and it can be hurt for a few seconds.
## Phase 1: turret barrages and "foreclosure" bombing runs (a line of markers; get off it).
## Phase 2 (two thirds health): Board reinforcements, and a sweeping floor laser (jump it).
## Phase 3 (one third): faster everything, and the sweep comes as two beams.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const MAX_HP := 3600.0
const EXPOSED_TIME := 7.5
const REGROW := 8.0
const HOVER := 13.0
const LOW := 5.5

var display_name := "THE LIQUIDATOR"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "AUDIT ARMOUR  -  tether off all three plates"
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 29.0
var floor_y := 0.0
var exposed := false

var _player: Player
var _rig: Node3D
var _hull: Node3D
var _turrets: Array[Node3D] = []
var _core: MeshInstance3D
var _core_light: OmniLight3D
var _bridge_glass: MeshInstance3D
var _body: StaticBody3D
var _core_target: Node3D
var _plates: Array = []
var _engines: Array[MeshInstance3D] = []
var _anim := 0.0
var _state := "idle"
var _state_t := 0.0
var _attack_i := 0
var _exposed_t := 0.0
var _dead := false
var _hint_t := 0.0
var _drift := 0.0
var _height := HOVER
var _run_from := Vector3.ZERO
var _run_to := Vector3.ZERO
var _bomb_t := 0.0
var _beams: Array = []
var _beam_pivot: Node3D
var _beam_hit := false

class CoreTarget extends Node3D:
	## The reactor under the barge: hits pass to the Liquidator, which ignores them unless it's open.
	var boss: Liquidator
	var hit_radius := 2.4
	var forwarder := true
	func take_damage(amount: float, from: Vector3, kind := "") -> void:
		boss.take_damage(amount, from, kind)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead
	func seeker_aim_point() -> Vector3:
		return global_position

class Plate extends Node3D:
	## One armour plate over the reactor, with a tether ring on its underside.
	var boss: Liquidator
	var attached := true
	var regrow_t := 0.0
	var mesh_root: Node3D
	func tether_enabled() -> bool:
		return attached and boss.active and not boss.exposed and not boss._dead
	func tether_point() -> Vector3:
		return global_position + Vector3.DOWN * 0.5
	func tether_pull(by: Node3D) -> void:
		boss._pull_plate(self, by)

func _ready() -> void:
	add_to_group("boss")
	_build()

func _home() -> Vector3:
	return arena_center + Vector3(0, 0, -(arena_radius - 12.0))

func _build() -> void:
	var hull_mat := Build.mat(Color(0.3, 0.31, 0.34), 0.45, 0.6)
	var krell := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)
	var dark := Build.mat(Color(0.1, 0.1, 0.12), 0.5, 0.6)
	_rig = Node3D.new()
	add_child(_rig)
	var h := _home()
	_rig.global_position = Vector3(h.x, floor_y + HOVER, h.z)
	_hull = Build.pivot(_rig, Vector3.ZERO)
	Build.box(_hull, Vector3(10.0, 2.4, 15.0), hull_mat, Vector3(0, 0, 0))
	Build.prism(_hull, Vector3(10.0, 2.4, 3.0), hull_mat, Vector3(0, 0, 9.0), Vector3(90, 0, 0))
	Build.box(_hull, Vector3(10.2, 0.4, 15.2), krell, Vector3(0, 1.0, 0))
	for k in 6:
		Build.box(_hull, Vector3(10.3, 0.12, 0.5), dark, Vector3(0, -0.4, -6.0 + k * 2.4))
	# The bridge tower, with Crane at the glass
	Build.box(_hull, Vector3(4.6, 3.4, 4.4), hull_mat, Vector3(0, 2.9, -3.0))
	_bridge_glass = Build.box(_hull, Vector3(4.2, 1.0, 0.2), Build.mat(Color(0.95, 0.8, 0.4, 0.6), 0.05, 0.4), Vector3(0, 3.6, -0.75))
	var crane := Build.pivot(_hull, Vector3(0, 3.0, -1.4))
	Build.box(crane, Vector3(0.5, 0.8, 0.4), Build.mat(Color(0.92, 0.92, 0.94), 0.6), Vector3(0, 0.1, 0))
	Build.sphere(crane, 0.22, Build.mat(Color(0.78, 0.6, 0.5), 0.8), Vector3(0, 0.7, 0), Vector3.ONE, 8)
	Build.box(crane, Vector3(0.3, 0.12, 0.3), Build.mat(Color(0.75, 0.75, 0.78), 0.6), Vector3(0, 0.88, -0.02))
	Build.cyl(_hull, 0.12, 3.0, dark, Vector3(1.4, 6.0, -3.6))
	Build.box(_hull, Vector3(1.6, 0.9, 0.08), krell, Vector3(1.4, 7.0, -3.6))
	Build.label(_hull, "KRELL BOARD  -  ASSET RECOVERY", Vector3(0, 5.4, -3.0), Color(1.0, 0.8, 0.3), 52)
	for side in [-1, 1]:
		var tur := Build.pivot(_hull, Vector3(5.6 * side, 0.2, 3.0))
		Build.box(tur, Vector3(1.6, 1.4, 1.8), hull_mat, Vector3.ZERO)
		for b in 2:
			Build.cyl(tur, 0.16, 2.2, dark, Vector3(0.35 * (b * 2 - 1), -0.1, 1.6), Vector3(90, 0, 0), -1.0, 8)
		Build.box(tur, Vector3(1.65, 0.3, 1.85), krell, Vector3(0, 0.55, 0))
		_turrets.append(tur)
		for k in 2:
			var eng := Build.cyl(_hull, 0.8, 0.4, Build.glow(Color(1.0, 0.6, 0.25), 3.0), Vector3(3.6 * side, -1.35, -4.5 + k * 9.0), Vector3.ZERO, 0.6, 12)
			eng.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_engines.append(eng)
	# The reactor, and the three armour plates over it
	_core = Build.sphere(_hull, 1.5, Build.glow(Color(0.6, 1.0, 0.85), 1.2), Vector3(0, -1.6, 1.0), Vector3(1, 0.7, 1), 14)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_light = Build.light(_hull, Vector3(0, -2.6, 1.0), Color(0.5, 1.0, 0.85), 1.0, 14.0)
	for i in 3:
		var pl := Plate.new()
		pl.boss = self
		_hull.add_child(pl)
		pl.position = [Vector3(-1.7, -2.2, 0.0), Vector3(1.7, -2.2, 0.0), Vector3(0.0, -2.2, 2.8)][i]
		pl.rotation_degrees = Vector3(0, i * 120.0, 0)
		pl.mesh_root = Build.pivot(pl, Vector3.ZERO)
		Build.box(pl.mesh_root, Vector3(2.4, 0.5, 2.4), hull_mat, Vector3.ZERO)
		Build.box(pl.mesh_root, Vector3(2.5, 0.12, 2.5), krell, Vector3(0, 0.2, 0))
		var ring := Build.torus(pl.mesh_root, 0.42, 0.55, Garden.m_teal_glow(3.0), Vector3(0, -0.3, 0))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pl.add_to_group("tether_pull")
		_plates.append(pl)
	_body = StaticBody3D.new()
	_body.collision_layer = 8
	_body.collision_mask = 0
	_hull.add_child(_body)
	Build.collider_box(_body, Vector3(10.0, 3.0, 16.0), Vector3(0, 0.3, 0.5))
	Build.collider_box(_body, Vector3(4.6, 3.4, 4.4), Vector3(0, 2.9, -3.0))
	_core_target = CoreTarget.new()
	_core_target.boss = self
	_hull.add_child(_core_target)
	_core_target.position = Vector3(0, -2.0, 1.0)
	_core_target.add_to_group("damageable")
	_beam_pivot = Node3D.new()
	add_child(_beam_pivot)

func barge_position() -> Vector3:
	return _rig.global_position + Vector3(0, 2.0, 0)

func core_position() -> Vector3:
	return _core_target.global_position

func plate_positions() -> Array:
	var out := []
	for p in _plates:
		if (p as Plate).attached:
			out.append((p as Plate).tether_point())
	return out

func plates() -> Array:
	return _plates

func wreck_position() -> Vector3:
	return Vector3(_rig.global_position.x, floor_y, _rig.global_position.z)

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("engine", barge_position(), 4.0, 0.45)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

# ------------------------------------------------------------------ armour
func _pull_plate(p: Plate, by: Node3D) -> void:
	if not p.attached or _dead or exposed or not active:
		return
	p.attached = false
	p.regrow_t = REGROW
	p.remove_from_group("tether_pull")
	p.mesh_root.visible = false
	# A copy of the plate tumbles down toward Jax and smashes
	var from := p.global_position
	var junk := Node3D.new()
	get_parent().add_child(junk)
	junk.global_position = from
	Build.box(junk, Vector3(2.4, 0.5, 2.4), Build.mat(Color(0.3, 0.31, 0.34), 0.45, 0.6), Vector3.ZERO)
	Build.box(junk, Vector3(2.5, 0.12, 2.5), Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4), Vector3(0, 0.2, 0))
	var land := from.lerp(by.global_position, 0.55)
	land.y = floor_y + 0.3
	var mid := from.lerp(by.global_position, 0.3) + Vector3.UP * 2.0
	var tw := junk.create_tween()
	tw.tween_property(junk, "global_position", mid, 0.3).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(junk, "rotation", Vector3(2.0, 1.0, 0.8), 0.7)
	tw.tween_property(junk, "global_position", land, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		FX.explosion(junk.global_position, 1.4, Color(1.0, 0.75, 0.3))
		Sfx.play_at("clang", junk.global_position, 0.0, 0.6))
	tw.tween_interval(1.5)
	tw.tween_callback(junk.queue_free)
	FX.sparks(from, Color(0.5, 1.0, 0.85), 18, 6.0)
	Sfx.play_at("clang", from, 2.0, 0.5)
	var off := 0
	for o in _plates:
		if not (o as Plate).attached:
			off += 1
	shield = 1.0 - float(off) / 3.0
	if off >= 3:
		_expose()
	elif _hint_t <= 2.0:
		_hint_t = 6.0
		Game.say("Pip", ["One plate off! It's growing another - quick, the rest!", "%d of 3! Keep pulling before they grow back!" % off].pick_random())

func _regrow(p: Plate) -> void:
	p.attached = true
	p.add_to_group("tether_pull")
	p.mesh_root.visible = true
	FX.flash(p.global_position, Color(1.0, 0.8, 0.35), 1.2, 0.2)
	Sfx.play_at("shield", p.global_position, -4.0, 1.2)
	var off := 0
	for o in _plates:
		if not (o as Plate).attached:
			off += 1
	shield = 1.0 - float(off) / 3.0

func _expose() -> void:
	exposed = true
	shield = 0.0
	_exposed_t = EXPOSED_TIME
	_clear_beams()
	_set_state("stalled")
	_core.material_override = Build.glow(Color(0.7, 1.0, 0.9), 5.0)
	_core_light.light_energy = 3.0
	Sfx.play_at("shield", barge_position(), 4.0, 0.5)
	Sfx.play("explode", -2.0, 0.6)
	if _player:
		_player.shake(0.5)
	if _hint_t <= 2.0:
		_hint_t = 10.0
		Game.say("Pip", ["Reactor's open! It's sagging - hit the glowing bit underneath!", "All three plates gone! The reactor, Jax!", "It's coming down! Everything at the reactor!"].pick_random())

func _close() -> void:
	exposed = false
	shield = 1.0
	_core.material_override = null
	_core_light.light_energy = 1.0
	for p in _plates:
		var pl := p as Plate
		if not pl.attached:
			_regrow(pl)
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
	if _dead:
		return
	for e in _engines:
		e.scale = Vector3.ONE * (1.0 + sin(_anim * 20.0 + e.position.z) * 0.08)
	var want_h := LOW if exposed else HOVER
	_height = lerpf(_height, want_h, clampf(delta * 2.0, 0.0, 1.0))
	_rig.global_position.y = floor_y + _height + sin(_anim * 1.3) * 0.3
	_hull.rotation.z = sin(_anim * 0.9) * 0.03 + (0.12 if exposed else 0.0)
	_update_beams(delta)
	if exposed:
		_exposed_t -= delta
		if int(_anim * 8.0) % 3 == 0:
			FX.sparks(core_position(), Color(0.6, 1.0, 0.85), 2, 3.0)
		if _exposed_t <= 0.0:
			_close()
		return
	if active:
		for p in _plates:
			var pl := p as Plate
			if not pl.attached:
				pl.regrow_t -= delta
				if pl.regrow_t <= 0.0:
					_regrow(pl)
	# Turn to face Jax
	var to := _player.global_position - _rig.global_position
	if _state != "run":
		_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(to.x, to.z), clampf(delta * 1.2, 0.0, 1.0))
	match _state:
		"idle":
			_drift += delta * (0.25 if phase == 1 else 0.35)
			var h := _home()
			var a := sin(_drift) * 0.9
			var want := arena_center + (h - arena_center).rotated(Vector3.UP, a)
			var flat := Vector3(want.x, _rig.global_position.y, want.z)
			_rig.global_position = _rig.global_position.lerp(flat, clampf(delta * 0.9, 0.0, 1.0))
			var wait := 2.4 if phase == 1 else (2.0 if phase == 2 else 1.6)
			if active and _state_t > wait:
				_choose_attack()
		"barrage":
			if _state_t > 2.6:
				_set_state("idle")
		"run":
			_update_run(delta)
		"sweep":
			if _state_t > 4.2:
				_clear_beams()
				_set_state("idle")

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["barrage", "foreclosure", "barrage", "foreclosure"]
	elif phase == 2:
		pattern = ["barrage", "sweep", "foreclosure", "barrage", "sweep"]
	else:
		pattern = ["sweep", "foreclosure", "barrage", "sweep", "foreclosure", "barrage"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"barrage":
			_barrage()
		"foreclosure":
			_foreclosure()
		"sweep":
			_sweep()

func _floor_point(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	if flat.length() > arena_radius - 1.5:
		flat = flat.normalized() * (arena_radius - 1.5)
	return Vector3(arena_center.x + flat.x, floor_y + 0.05, arena_center.z + flat.y)

func _barrage() -> void:
	_set_state("barrage")
	var count := 5 if phase == 1 else (7 if phase == 2 else 9)
	for i in count:
		get_tree().create_timer(0.3 + i * 0.22, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null or exposed:
				return
			var tur: Node3D = _turrets[i % 2]
			var from := tur.global_position + tur.global_basis * Vector3(0, -0.1, 2.6)
			var target := _player.global_position + Vector3(0, 1.0, 0) + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.3
			target += Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
			var p := Projectile.spawn(get_parent(), from, (target - from).normalized() * 32.0, 9.0, "cannon", "enemy", Color(1.0, 0.75, 0.25))
			p.exclude = [_body.get_rid()]
			FX.flash(from, Color(1.0, 0.8, 0.3), 0.6, 0.08)
			Sfx.play_at("blaster", from, -2.0, 0.65))

func _foreclosure() -> void:
	## A bombing run: the barge sweeps across the garden on a line through Jax, dropping charges.
	_set_state("run")
	var here := Vector3(_rig.global_position.x, 0, _rig.global_position.z)
	var aim := _floor_point(_player.global_position)
	var dir := Vector3(aim.x - here.x, 0, aim.z - here.z)
	if dir.length() < 2.0:
		dir = Vector3(1, 0, 0)
	dir = dir.normalized()
	_run_from = here
	_run_to = _floor_point(aim + dir * 16.0)
	_run_to.y = 0.0
	_bomb_t = 0.0
	_rig.rotation.y = atan2(dir.x, dir.z)
	Sfx.play_at("alarm", barge_position(), 0.0, 0.8)
	if not Game.flags.has("liquidator_run_hint"):
		Game.flags["liquidator_run_hint"] = true
		Game.say("Pip", "Bombing run! Get off the line of markers!")

func _update_run(delta: float) -> void:
	var dur := 2.4 if phase == 1 else 2.0
	var k := clampf(_state_t / dur, 0.0, 1.0)
	var p := _run_from.lerp(_run_to, k)
	_rig.global_position = Vector3(p.x, _rig.global_position.y, p.z)
	_bomb_t -= delta
	if _bomb_t <= 0.0 and k > 0.08 and k < 0.98:
		_bomb_t = 0.2 if phase == 1 else 0.16
		_drop_bomb(_floor_point(_rig.global_position))
	if k >= 1.0:
		_set_state("idle")

func _drop_bomb(at: Vector3) -> void:
	var marker := Build.cyl(get_parent(), 2.4, 0.05, Build.glow(Color(1.0, 0.45, 0.25, 0.5), 2.0), at + Vector3.UP * 0.07, Vector3.ZERO, -1.0, 18)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().create_timer(0.85, false).timeout.connect(func():
		if is_instance_valid(marker):
			marker.queue_free()
		if _dead or not is_inside_tree():
			return
		FX.explosion(at + Vector3.UP * 0.5, 1.6, Color(1.0, 0.6, 0.25))
		Sfx.play_at("explode", at, -6.0, 1.1)
		if _player and not _player.dead:
			var d := Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length()
			if d < 2.6 and _player.global_position.y < at.y + 2.5:
				_player.take_damage(16.0, at, "bomb")
				_player.velocity += Vector3.UP * 5.0)

func _sweep() -> void:
	## A floor laser that sweeps a full circle round the barge. Jump it.
	_set_state("sweep")
	_clear_beams()
	_beam_hit = false
	_beam_pivot.global_position = Vector3(_rig.global_position.x, floor_y + 0.55, _rig.global_position.z)
	_beam_pivot.rotation.y = atan2(_player.global_position.x - _beam_pivot.global_position.x, _player.global_position.z - _beam_pivot.global_position.z) + PI * 0.6
	var length := arena_radius * 2.2
	for k in (2 if phase >= 3 else 1):
		var b := Build.box(_beam_pivot, Vector3(0.35, 0.35, length), Build.glow(Color(1.0, 0.35, 0.25, 0.35), 1.2), Vector3(0, 0, length * 0.5).rotated(Vector3.UP, k * PI), Vector3(0, k * 180.0, 0))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beams.append(b)
	Sfx.play_at("alarm", barge_position(), 0.0, 1.3)
	if not Game.flags.has("liquidator_sweep_hint"):
		Game.flags["liquidator_sweep_hint"] = true
		Game.say("Pip", "Floor laser! It's going to sweep round - jump it when it reaches you!")

func _update_beams(delta: float) -> void:
	if _beams.is_empty():
		return
	var live := _state_t > 0.9
	for b in _beams:
		(b as MeshInstance3D).material_override = Build.glow(Color(1.0, 0.3, 0.2, 0.85), 4.0) if live else null
	if not live:
		return
	var speed := TAU / (3.2 if phase < 3 else 2.8)
	_beam_pivot.rotation.y += speed * delta
	if _player == null or _player.dead or _beam_hit:
		return
	var rel := _player.global_position - _beam_pivot.global_position
	if _player.global_position.y > floor_y + 1.05:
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

# ------------------------------------------------------------------ damage
func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if _dead or not active:
		return
	var at := core_position()
	if not exposed:
		get_tree().call_group("hud", "damage_number", at + Vector3.UP * 2.0, 0.0, false)
		FX.sparks(at + (from - at).normalized() * 2.0, Color(1.0, 0.85, 0.4), 4, 3.0)
		Sfx.play_at("clang", at, -10.0, 1.3)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			Game.say("Pip", "Armour plates over the reactor! See the rings underneath? Tether them off - all three!" if Game.flags.has("tether") else "It's armoured underneath.")
		return
	hp = maxf(0.0, hp - amount)
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.6, amount, false)
	FX.sparks(at, Color(0.6, 1.0, 0.85), 6, 4.0)
	Sfx.play_at("hit", at, -2.0, 0.85)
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
	for p in _plates:
		(p as Node3D).remove_from_group("tether_pull")
	Game.add_xp(1500)
	Game.enemies_defeated += 1
	var land := _floor_point(_rig.global_position)
	if _player:
		# Crash clear of Jax: never on top of him
		var away := Vector3(land.x - _player.global_position.x, 0, land.z - _player.global_position.z)
		if away.length() < 14.0:
			var dir := away.normalized() if away.length() > 0.5 else Vector3(arena_center.x - _player.global_position.x, 0, arena_center.z - _player.global_position.z).normalized()
			if dir.length() < 0.5:
				dir = Vector3(0, 0, -1)
			land = _floor_point(Vector3(_player.global_position.x, 0, _player.global_position.z) + dir * 14.0)
	var tw := create_tween()
	tw.tween_callback(func():
		FX.explosion(barge_position(), 4.0, Color(1.0, 0.7, 0.3))
		Sfx.play("explode", 0.0, 0.5))
	tw.tween_property(_rig, "global_position", Vector3(land.x, floor_y + 1.6, land.z), 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_hull, "rotation:z", 0.22, 1.6)
	tw.parallel().tween_property(_hull, "rotation:x", -0.08, 1.6)
	tw.tween_callback(func():
		FX.ring(Vector3(land.x, floor_y + 0.2, land.z), Color(1.0, 0.7, 0.3), 16.0, 0.8)
		FX.explosion(barge_position(), 3.0, Color(1.0, 0.6, 0.25))
		Sfx.play("explode", 3.0, 0.35)
		if _player:
			_player.shake(1.0)
		for e in _engines:
			e.material_override = Build.mat(Color(0.15, 0.15, 0.17), 0.7)
		_core.material_override = Build.mat(Color(0.2, 0.25, 0.25), 0.6)
		_core_light.light_color = Color(1.0, 0.4, 0.2))
	tw.tween_interval(1.2)
	tw.tween_callback(func(): defeated.emit())

## For a reload after the fight: the wreck lies on the garden floor.
func rest_wrecked() -> void:
	_dead = true
	active = false
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	for p in _plates:
		(p as Node3D).remove_from_group("tether_pull")
	var h := _home()
	_rig.global_position = Vector3(h.x, floor_y + 1.6, h.z)
	_hull.rotation.z = 0.22
	_hull.rotation.x = -0.08
	for e in _engines:
		e.material_override = Build.mat(Color(0.15, 0.15, 0.17), 0.7)
	_core.material_override = Build.mat(Color(0.2, 0.25, 0.25), 0.6)
	_core_light.light_color = Color(1.0, 0.4, 0.2)
	_core_light.light_energy = 0.6
