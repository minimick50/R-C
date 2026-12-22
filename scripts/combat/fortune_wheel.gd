class_name FortuneWheel
extends Node3D
## Dandy Fairweather's Wheel of Fortune, twenty-three metres of rigged big wheel. It spins, and whatever stops under the
## pointer is what Jax gets: fireworks, bowling balls, or the limbo bar. One cabin says JACKPOT, and it never comes up,
## because Dandy has his foot on the brake. The way to win is to cheat back: ride the ring rail round the tent and ring the
## bells beside it. With enough of them ringing the brake jams, the wheel stops on the jackpot, and the doors on its hub
## swing open. That is the only time it can be hurt.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const MAX_HP := 7000.0
const NAMES := ["FIREWORKS", "BOWLING", "LIMBO", "FIREWORKS", "JACKPOT", "BOWLING", "LIMBO", "BOWLING"]
const TINT := {"FIREWORKS": Color(0.92, 0.3, 0.3), "BOWLING": Color(0.2, 0.55, 0.75), "LIMBO": Color(0.6, 0.35, 0.8), "JACKPOT": Color(1.0, 0.78, 0.2)}
const HUB := 11.0

var display_name := "THE WHEEL OF FORTUNE"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "DOORS SHUT  -  ride the ring rail and ring the bells to jam the brake"
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 34.0
var facing := 0.0
var ring_rail: GrindRail

var _player: Player
var _rig: Node3D
var _wheel: Node3D
var _doors: Array[Node3D] = []
var _cabins: Array[Node3D] = []
var _dandy: Node3D
var _hub_hit: Hittable
var _state := "idle"
var _state_t := 0.0
var _t := 0.0
var _dead := false
var _spin_from := 0.0
var _spin_to := 0.0
var _spin_time := 3.0
var _landed := ""
var _bag: Array = []
var _open := 0.0
var _bells: Array = []         # {node, rung, t}
var _bell_t := 0.0
var _jam := false
var _beams: Array[Node3D] = []
var _beam_hit := 0.0
var _balls: Array = []
var _hint_t := 0.0
var _said := 0.0
var _shots := 0

class Hittable extends StaticBody3D:
	var boss: FortuneWheel
	var part := "hub"
	var hit_radius := 2.0
	func take_damage(amount: float, _from: Vector3, _kind := "") -> void:
		boss.hit(part, amount)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead and part == "hub" and boss._open > 0.5
	func seeker_aim_point() -> Vector3:
		return global_position

func _ready() -> void:
	add_to_group("boss")
	_rig = Node3D.new()
	add_child(_rig)
	_rig.global_position = arena_center
	_rig.rotation.y = facing
	var m := Models.make("fair/boss_wheel")
	_rig.add_child(m)
	_wheel = m.find_child("wheel", true, false)
	_doors = [m.find_child("door_l", true, false), m.find_child("door_r", true, false)]
	# The doors hinge at their outer edges
	for i in 2:
		var d := _doors[i]
		var side := -1.0 if i == 0 else 1.0
		var hinge := Node3D.new()
		m.add_child(hinge)
		hinge.position = d.position + Vector3(side * 1.75, 0, 0)
		d.reparent(hinge)
		_doors[i] = hinge
	for i in 8:
		var c := Models.make("fair/wheel_cabin", {"paint_body": TINT[NAMES[i]], "glow_sign": (TINT[NAMES[i]] as Color).lightened(0.5)})
		_rig.add_child(c)
		_cabins.append(c)
	_dandy = Models.make("fair/dandy")
	_rig.add_child(_dandy)
	_dandy.position = Vector3(0, HUB + 12.75, 0)
	_dandy.scale = Vector3.ONE * 1.25
	var solid := StaticBody3D.new()
	_rig.add_child(solid)
	Build.collider_cyl(solid, 5.2, 1.3, Vector3(0, 0.65, 0))
	for s in [-1.0, 1.0]:
		Build.collider_box(solid, Vector3(1.6, 11.0, 6.0), Vector3(s * 2.6, 5.5, 0), Vector3(0, 0, s * 17.0))
	_hit("hub", Vector3(0, HUB, 1.5), Vector3(4.0, 4.0, 3.2))
	_hit("frame", Vector3(0, 5.0, 0), Vector3(6.0, 9.0, 5.0))
	Build.light(_rig, Vector3(0, HUB, 6.0), Color(1.0, 0.6, 0.35), 4.0, 26.0)
	_place_cabins()
	_build_bells()
	_build_beams()

func _hit(part: String, pos: Vector3, size: Vector3) -> void:
	var h := Hittable.new()
	h.boss = self
	h.part = part
	h.collision_layer = 8
	h.collision_mask = 0
	_rig.add_child(h)
	h.position = pos
	Build.collider_box(h, size, Vector3.ZERO)
	if part == "hub":
		_hub_hit = h
		h.add_to_group("damageable")

func _place_cabins() -> void:
	for i in 8:
		var a := _wheel.rotation.z + i * TAU / 8.0
		_cabins[i].position = Vector3(cos(a) * 9.0, HUB + sin(a) * 9.0, 0)
		_cabins[i].rotation.z = sin(_t * 1.7 + i) * 0.05

## Bells on posts beside the ring rail. Passing one while grinding rings it.
func _build_bells() -> void:
	if ring_rail == null:
		return
	for i in 4:
		var s := ring_rail.length * (i + 0.5) / 4.0
		var p := ring_rail.at(s)
		var out := (p - arena_center) * Vector3(1, 0, 1)
		var at := p + out.normalized() * 1.5
		var n := Build.pivot(get_parent(), Vector3(at.x, arena_center.y, at.z))
		var h := p.y - arena_center.y + 2.6
		Build.cyl(n, 0.16, h, Fairground.m_navy(), Vector3(0, h * 0.5, 0), Vector3.ZERO, 0.12, 12)
		var b := Build.pivot(n, Vector3(0, h, 0))
		b.name = "Bell"
		Build.cyl(b, 0.62, 0.8, Fairground.m_gold(), Vector3(0, -0.4, 0), Vector3.ZERO, 0.24, 24)
		var lamp := Build.sphere(b, 0.32, Build.glow(Color(0.4, 0.42, 0.5), 0.6), Vector3(0, 0.3, 0), Vector3.ONE, 14)
		lamp.name = "Lamp"
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bells.append({"node": n, "at": p, "rung": false})

func _build_beams() -> void:
	for i in 2:
		var n := Build.pivot(self, Vector3.ZERO)
		n.global_position = arena_center + Vector3(0, 0.95 if i == 0 else 4.6, 0)
		for side in [-1.0, 1.0]:
			var b := Build.cyl(n, 0.2, arena_radius - 5.0, Build.glow(Color(1.0, 0.35, 0.6) if i == 0 else Color(0.4, 0.9, 1.0), 5.0), Vector3(0, 0, side * (arena_radius + 5.0) * 0.5), Vector3(90, 0, 0), -1.0, 10)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_beams.append(n)

func hub_position() -> Vector3:
	return _hub_hit.global_position

func forward() -> Vector3:
	return Basis(Vector3.UP, _rig.rotation.y) * Vector3(0, 0, 1)

func bells_needed() -> int:
	return [2, 3, 4][phase - 1]

func bells_rung() -> int:
	var n := 0
	for b in _bells:
		if b["rung"]:
			n += 1
	return n

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("arena_horn", hub_position(), 4.0)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0
	_shots = 0

func _process(delta: float) -> void:
	_t += delta
	_hint_t -= delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	_state_t += delta
	_place_cabins()
	_open = move_toward(_open, 1.0 if _state == "jackpot" or _dead else 0.0, delta * 2.0)
	for i in 2:
		_doors[i].rotation.y = (-1.0 if i == 0 else 1.0) * _open * 1.9
	_dandy.rotation.y = sin(_t * 0.9) * 0.3
	_dandy.position.y = HUB + 12.75 + absf(sin(_t * (7.0 if _state == "spin" else 2.5))) * 0.12
	(_dandy.find_child("arm_l", true, false) as Node3D).rotation.x = -2.2 + sin(_t * 6.0) * 0.4 if _state in ["spin", "jackpot"] else sin(_t * 2.0) * 0.2
	for b in _bells:
		var bell: Node3D = b["node"].get_node("Bell")
		bell.rotation.z = sin(_t * 16.0) * 0.35 if b["rung"] else lerpf(bell.rotation.z, 0.0, clampf(delta * 4.0, 0.0, 1.0))
	_run_balls(delta)
	if _dead or not active or _player.dead:
		for b in _beams:
			b.visible = false
		return
	_run_bells(delta)
	var to := _player.global_position - _rig.global_position
	_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(to.x, to.z), clampf(delta * (1.8 if _state == "jackpot" else 1.1), 0.0, 1.0))
	match _state:
		"idle":
			if _state_t > [1.6, 1.2, 0.8][phase - 1]:
				_spin()
		"spin":
			var k := clampf(_state_t / _spin_time, 0.0, 1.0)
			_wheel.rotation.z = lerpf(_spin_from, _spin_to, 1.0 - pow(1.0 - k, 3.0))
			if k >= 1.0:
				_land()
		"FIREWORKS":
			var n: int = [6, 9, 13][phase - 1]
			if _shots < n and _state_t > 0.3 + _shots * [0.42, 0.34, 0.26][phase - 1]:
				_shots += 1
				_firework(_shots)
			elif _shots >= n and _state_t > n * 0.42 + 1.8:
				_set_state("idle")
		"BOWLING":
			var n: int = [4, 6, 9][phase - 1]
			if _shots < n and _state_t > 0.4 + _shots * [0.7, 0.55, 0.42][phase - 1]:
				_shots += 1
				_bowl()
			elif _shots >= n and _balls.is_empty():
				_set_state("idle")
		"LIMBO":
			_run_limbo(delta)
			if _state_t > [6.5, 7.5, 9.0][phase - 1]:
				for b in _beams:
					b.visible = false
				_set_state("idle")
		"jackpot":
			if _state_t > 8.5:
				_close()

# ------------------------------------------------------------------ the wheel
func _spin() -> void:
	_set_state("spin")
	_spin_time = [3.0, 2.5, 2.1][phase - 1]
	if _bag.is_empty():
		_bag = [0, 1, 2, 5, 6] if phase > 1 else [0, 1, 0, 5, 2]
		_bag.shuffle()
	var pick: int = 4 if _jam else _bag.pop_back()
	# The pointer is at the top: turn until that cabin is there, after a few times round
	_spin_from = _wheel.rotation.z
	var want := PI * 0.5 - pick * TAU / 8.0
	_spin_to = _spin_from - TAU * 2.0 - fposmod(_spin_from - want, TAU)
	_landed = NAMES[pick]
	Sfx.play_at("mach_door_hydraulic", hub_position(), 2.0, 1.3)

func _land() -> void:
	_wheel.rotation.z = fposmod(_spin_to, TAU)
	FX.ring(_rig.global_position + Vector3.UP * (HUB + 9.5), TINT[_landed], 5.0, 0.4)
	Sfx.play_at("crystal_ring", hub_position(), 4.0, 1.0)
	get_tree().call_group("hud", "show_area", _landed)
	if _landed == "JACKPOT":
		_jackpot()
		return
	_set_state(_landed)
	if _landed == "LIMBO":
		_beam_hit = 0.0

func _jackpot() -> void:
	_set_state("jackpot")
	_jam = false
	shield = 0.0
	for b in _bells:
		_ring(b, false)
	Sfx.play("crowd_cheer", -2.0)
	Game.say("Dandy Fairweather", ["No. No no no. That's not... it NEVER lands on that!", "Who's been touching my brake?!", "Fixed! It's fixed! I should know, I FIXED it!"][phase - 1])

func _close() -> void:
	shield = 1.0
	_set_state("idle")

func _ring(b: Dictionary, on: bool) -> void:
	b["rung"] = on
	(b["node"].get_node("Bell/Lamp") as MeshInstance3D).material_override = Build.glow(Color(1.0, 0.75, 0.25), 5.0) if on else Build.glow(Color(0.4, 0.42, 0.5), 0.6)

func _run_bells(delta: float) -> void:
	if _jam or _state == "jackpot":
		return
	_bell_t -= delta
	if _bell_t <= 0.0 and bells_rung() > 0:
		for b in _bells:
			_ring(b, false)
		Game.notify.emit("The bells have stopped. Ride round again.", Color(1.0, 0.7, 0.5))
	if _player.rail != ring_rail or ring_rail == null:
		if _hint_t <= 0.0 and _state_t > 1.0:
			_hint_t = 26.0
			Game.say("Pip", "Jump on the ring rail and ride past the bells! %d of them will jam his brake." % bells_needed())
		return
	for b in _bells:
		if not b["rung"] and _player.global_position.distance_to(b["at"]) < 2.6:
			_ring(b, true)
			_bell_t = 16.0
			Sfx.play_at("crystal_ring", b["at"], 6.0, 0.6 + 0.12 * bells_rung())
			FX.ring(b["at"], Color(1.0, 0.8, 0.35), 4.0, 0.4)
			if bells_rung() >= bells_needed():
				_jam = true
				_bag.clear()
				Game.notify.emit("BRAKE JAMMED!  The next spin is a jackpot.", Color(1.0, 0.85, 0.3))
				Sfx.play("power_up", 0.0)
			else:
				Game.notify.emit("Bell %d of %d" % [bells_rung(), bells_needed()], Color(1.0, 0.85, 0.5))

# ------------------------------------------------------------------ prizes
func _floor_point(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	flat = flat.limit_length(arena_radius - 1.5)
	if flat.length() < 6.5:
		flat = (flat.normalized() if flat.length() > 0.1 else Vector2.RIGHT) * 6.5
	return Vector3(arena_center.x + flat.x, arena_center.y + 0.08, arena_center.z + flat.y)

func _firework(i: int) -> void:
	var from := _rig.global_position + Vector3.UP * (HUB + 9.0)
	var spread := 0.0 if i % 3 == 0 else 7.0
	var at := _floor_point(_player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.7 + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread)))
	var t := 1.5
	var tint: Color = Fairground.TINTS[i % 5].lightened(0.2)
	var warn := Build.cyl(get_parent(), 2.7, 0.05, Build.glow(Color(tint, 0.5), 1.8), at, Vector3.ZERO, -1.0, 28)
	warn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := Projectile.spawn(get_parent(), from, (at - from) / t + Vector3.UP * 0.5 * 15.0 * t, 14.0, "mortar", "enemy", tint)
	p.gravity = 15.0
	p.explode_radius = 2.8
	p.life = 4.0
	p.target_marker = warn
	Sfx.play_at("boost", from, -2.0, 1.4)
	get_tree().create_timer(t, false).timeout.connect(func():
		for k in 3:
			FX.sparks(at + Vector3.UP * (0.6 + k * 0.8), Fairground.TINTS[(i + k) % 5].lightened(0.3), 14, 9.0))

func _bowl() -> void:
	var fwd := (_player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.5 - arena_center) * Vector3(1, 0, 1)
	if fwd.length() < 0.5:
		fwd = forward()
	fwd = fwd.normalized().rotated(Vector3.UP, randf_range(-0.12, 0.12))
	var n := Node3D.new()
	get_parent().add_child(n)
	n.global_position = arena_center + fwd * 5.6 + Vector3.UP * 1.45
	var b := Build.sphere(n, 1.4, Build.mat(Fairground.TINTS[randi() % 5].darkened(0.25), 0.12, 0.2, 0.0, "enamel"), Vector3.ZERO, Vector3.ONE, 28)
	for h in [Vector3(-0.3, 1.18, 0.65), Vector3(0.3, 1.18, 0.65), Vector3(0, 0.85, 1.05)]:
		Build.sphere(b, 0.16, Build.plain(Color(0.03, 0.03, 0.05), 0.9), h, Vector3.ONE, 8)
	_balls.append({"node": n, "ball": b, "dir": fwd, "hit": false})
	Sfx.play_at("land_hard", n.global_position, 0.0, 0.8)

func _run_balls(delta: float) -> void:
	for e in _balls.duplicate():
		var n: Node3D = e["node"]
		var d: Vector3 = e["dir"]
		n.global_position += d * delta * (15.0 + phase * 2.5)
		(e["ball"] as Node3D).rotate(Vector3(d.z, 0, -d.x), delta * 11.0)
		if not e["hit"] and _player and not _player.dead and n.global_position.distance_to(_player.global_position + Vector3.UP * 0.9) < 2.05:
			e["hit"] = true
			_player.take_damage(18.0, n.global_position, "bowl")
			_player.shove(d * 12.0)
		if n.global_position.distance_to(arena_center) > arena_radius + 1.0 or _dead:
			FX.debris(n.global_position, Color(0.4, 0.4, 0.5), 12, 7.0, 0.25)
			Sfx.play_at("exp_debris_rock", n.global_position, -2.0)
			n.queue_free()
			_balls.erase(e)

## Two bars of light sweeping the ring: jump the low one. From the second round a high one comes the other way.
func _run_limbo(delta: float) -> void:
	_beam_hit -= delta
	for i in 2:
		var b := _beams[i]
		b.visible = i == 0 or phase >= 2
		if not b.visible:
			continue
		var warm := clampf(_state_t / 1.1, 0.0, 1.0)
		b.scale = Vector3(warm, warm, 1.0)
		b.rotation.y += delta * [0.75, 0.9, 1.1][phase - 1] * (1.0 if i == 0 else -0.8) * warm
		if warm < 1.0 or _beam_hit > 0.0:
			continue
		var rel := _player.global_position - b.global_position
		var fwd := Basis(Vector3.UP, b.rotation.y) * Vector3(0, 0, 1)
		var flat := Vector3(rel.x, 0, rel.z)
		var off := (flat - fwd * flat.dot(fwd)).length()
		if off < 0.55 and flat.length() < arena_radius and flat.length() > 5.0 and rel.y < 0.15 and rel.y > -1.7:
			_beam_hit = 0.9
			_player.take_damage(16.0, _player.global_position + Vector3(0, 0, 1), "laser")

# ------------------------------------------------------------------ damage
func hit(part: String, amount: float) -> void:
	if _dead or not active:
		return
	if part != "hub" or _open < 0.4:
		get_tree().call_group("hud", "damage_number", hub_position() + Vector3.UP * 2.4, 0.0, false)
		FX.sparks(hub_position() + forward(), Color(1.0, 0.8, 0.4), 4, 3.0)
		Sfx.play_at("clang", hub_position(), -10.0, 1.2)
		return
	hp = maxf(0.0, hp - amount)
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", hub_position() + Vector3.UP * 1.8, amount, true)
	FX.sparks(hub_position() + forward() * 0.8, Color(1.0, 0.6, 0.3), 7, 6.0)
	Sfx.play_at("hit", hub_position(), -2.0, 0.8)
	if hp <= 0.0:
		_stop()
		return
	var want := 1 if hp > MAX_HP * 0.6667 else (2 if hp > MAX_HP * 0.3333 else 3)
	if want > phase:
		phase = want
		_bag.clear()
		_close()
		phase_changed.emit(phase)
		call_reinforcements.emit()

func _stop() -> void:
	_dead = true
	active = false
	shield = 0.0
	remove_from_group("boss")
	_hub_hit.remove_from_group("damageable")
	Game.add_xp(2600)
	Game.enemies_defeated += 1
	var tw := create_tween()
	for k in 5:
		tw.tween_callback(func():
			FX.explosion(hub_position() + Vector3(randf_range(-5, 5), randf_range(-5, 6), 1.0), 2.6, Fairground.TINTS[randi() % 5])
			Sfx.play("explode", -4.0, randf_range(0.7, 1.0)))
		tw.tween_interval(0.3)
	# The wheel runs down, and Dandy comes down the quick way
	tw.parallel().tween_property(_wheel, "rotation:z", _wheel.rotation.z - 7.0, 3.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(_dandy, "position", Vector3(0, 1.3, 8.5), 1.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_interval(0.6)
	tw.tween_callback(func(): defeated.emit())

## After the story: a big wheel again, going gently round.
func rest_retired() -> void:
	_dead = true
	active = false
	shield = 0.0
	remove_from_group("boss")
	_hub_hit.remove_from_group("damageable")
	_dandy.visible = false

func turn_gently(delta: float) -> void:
	if _dead and not _dandy.visible:
		_wheel.rotation.z -= delta * 0.16
