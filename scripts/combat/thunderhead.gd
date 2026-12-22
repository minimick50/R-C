class_name Thunderhead
extends Node3D
## The Thunderhead: Captain Maren Vex's storm engine, a hovering armoured disc with four lightning coils
## that drinks power from the Stormwell under the Eye. Its belly is solid armour: shots from below just
## spark off. Its storm core sits in a well on top. To hurt it, Jax rides one of the Eye's updraft vents
## up with the Gust Glider, gets above it, and shoots down into the core.
## Attacks: lightning strikes (rings mark where they'll land, round Jax even in mid-air; move out),
## gale blasts (it glows and turns to aim, then blows a cone of wind that throws Jax off his line; side-
## step), and from phase 2 it chokes the vent nearest Jax for a few seconds. Phase 3: everything faster,
## double gales, Syndicate skiffs.

signal defeated
signal phase_changed(phase: int)
signal call_reinforcements

const MAX_HP := 4000.0
const HOVER_H := 12.0

var display_name := "THE THUNDERHEAD"
var max_hp := MAX_HP
var hp := MAX_HP
var shield := 1.0
var max_shield := 1.0
var shield_hint := "ARMOURED BELOW  -  ride an updraft and shoot down into the core"
var phase := 1
var active := false
var arena_center := Vector3.ZERO
var arena_radius := 30.0
var floor_y := 0.0
var vents: Array = []

var _player: Player
var _rig: Node3D
var _hull: Node3D
var _core: MeshInstance3D
var _core_light: OmniLight3D
var _coils: Array[MeshInstance3D] = []
var _rotor: Node3D
var _body: StaticBody3D
var _core_target: Node3D
var _cone: MeshInstance3D
var _cone_pivot: Node3D
var _anim := 0.0
var _state := "idle"
var _state_t := 0.0
var _attack_i := 0
var _dead := false
var _hint_t := 0.0
var _orbit := 0.0
var _gust_dir := Vector3.FORWARD
var _gusts_left := 0
var _gust_hit := false
var _choked: Array = []         # [vent, time left]

class CoreTarget extends Node3D:
	## The storm core on top of the hull: hits pass to the Thunderhead.
	var boss: Thunderhead
	var hit_radius := 2.4
	var forwarder := true
	func take_damage(amount: float, from: Vector3, kind := "") -> void:
		boss.take_damage(amount, from, kind)
	func seeker_lockable() -> bool:
		return boss.active and not boss._dead and boss.player_above()
	func seeker_aim_point() -> Vector3:
		return global_position

func _ready() -> void:
	add_to_group("boss")
	_build()

func _build() -> void:
	var hull_mat := Build.mat(Color(0.3, 0.3, 0.33), 0.45, 0.65)
	var red := Stormfront.m_syndicate()
	var dark := Build.mat(Color(0.1, 0.1, 0.12), 0.5, 0.6)
	var brass := Stormfront.m_brass()
	_rig = Node3D.new()
	add_child(_rig)
	_rig.global_position = arena_center + Vector3(0, floor_y + HOVER_H, -10.0)
	_hull = Build.pivot(_rig, Vector3.ZERO)
	# The disc: a thick armoured saucer, red bands, a raised rim round the core well
	Build.cyl(_hull, 6.4, 1.6, hull_mat, Vector3(0, 0, 0), Vector3.ZERO, 5.6, 20)
	Build.cyl(_hull, 5.4, 1.4, dark, Vector3(0, -1.4, 0), Vector3.ZERO, 6.2, 20)
	Build.torus(_hull, 6.2, 6.7, red, Vector3(0, 0.2, 0))
	Build.torus(_hull, 2.2, 2.9, brass, Vector3(0, 0.85, 0))
	for k in 8:
		var a := k * TAU / 8.0
		Build.box(_hull, Vector3(0.5, 0.5, 2.2), red, Vector3(cos(a) * 4.0, 0.85, sin(a) * 4.0), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	# The cockpit dome at the front, with Vex's chair inside
	Build.sphere(_hull, 1.6, Build.mat(Color(0.5, 0.75, 0.9, 0.55), 0.1, 0.3), Vector3(0, 1.0, 4.2), Vector3(1, 0.7, 1), 14)
	Build.box(_hull, Vector3(0.8, 0.9, 0.6), red, Vector3(0, 1.0, 4.0))
	# Four lightning coils on outrigger arms
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var arm := Build.pivot(_hull, Vector3(cos(a) * 6.4, 0.2, sin(a) * 6.4))
		Build.box(arm, Vector3(2.4, 0.5, 0.6), hull_mat, Vector3(-cos(a) * 1.0, 0, -sin(a) * 1.0), Vector3(0, -rad_to_deg(a), 0))
		Build.cyl(arm, 0.5, 3.0, brass, Vector3(0, 1.2, 0), Vector3.ZERO, 0.3, 10)
		for j in 3:
			Build.torus(arm, 0.55, 0.8, dark, Vector3(0, 0.4 + j * 0.9, 0))
		var g := Build.sphere(arm, 0.45, Build.glow(Color(0.6, 0.85, 1.0), 3.0), Vector3(0, 2.9, 0), Vector3.ONE, 10)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_coils.append(g)
	# The turbine underneath
	_rotor = Build.pivot(_hull, Vector3(0, -2.2, 0))
	for k in 6:
		Build.box(_rotor, Vector3(7.0, 0.12, 0.7), dark, Vector3.ZERO, Vector3(0, k * 30.0, 12))
	var under := Build.cyl(_hull, 2.0, 0.3, Build.glow(Color(0.5, 0.8, 1.0, 0.8), 2.0), Vector3(0, -2.2, 0), Vector3.ZERO, -1.0, 14)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.label(_hull, "GALE SYNDICATE  -  THUNDERHEAD", Vector3(0, 4.2, 0), Color(1.0, 0.5, 0.4), 56)
	# The storm core, in the well on top
	_core = Build.sphere(_hull, 1.5, Build.glow(Color(0.55, 0.85, 1.0), 2.5), Vector3(0, 1.3, 0), Vector3.ONE, 14)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_light = Build.light(_hull, Vector3(0, 3.0, 0), Color(0.55, 0.85, 1.0), 2.0, 16.0)
	_body = StaticBody3D.new()
	_body.collision_layer = 8
	_body.collision_mask = 0
	_hull.add_child(_body)
	Build.collider_cyl(_body, 6.4, 3.4, Vector3(0, -0.7, 0))
	_core_target = CoreTarget.new()
	_core_target.boss = self
	_hull.add_child(_core_target)
	_core_target.position = Vector3(0, 1.3, 0)
	_core_target.add_to_group("damageable")
	# The gale cone, shown while it charges and blows
	_cone_pivot = Node3D.new()
	add_child(_cone_pivot)
	_cone = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 16.0
	cm.bottom_radius = 0.5
	cm.height = 40.0
	cm.radial_segments = 20
	_cone.mesh = cm
	_cone.material_override = Build.glow(Color(0.8, 0.9, 1.0, 0.12), 0.8)
	_cone.rotation_degrees = Vector3(90, 0, 0)
	_cone.position = Vector3(0, 0, 20.0)
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone_pivot.add_child(_cone)
	_cone_pivot.visible = false

func body_position() -> Vector3:
	return _hull.global_position

func core_position() -> Vector3:
	return _core_target.global_position

func top_y() -> float:
	return _hull.global_position.y

## Jax is high enough to see into the core well.
func player_above() -> bool:
	return _player != null and _player.global_position.y > top_y() - 0.5

func wreck_position() -> Vector3:
	return Vector3(_rig.global_position.x, floor_y, _rig.global_position.z)

func activate() -> void:
	active = true
	_set_state("idle")
	Sfx.play_at("alarm", body_position(), 2.0, 0.8)

func _set_state(s: String) -> void:
	_state = s
	_state_t = 0.0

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
	_rotor.rotation.y += delta * 9.0
	shield = 0.0 if player_above() else 1.0
	for k in _coils.size():
		_coils[k].scale = Vector3.ONE * (1.0 + sin(_anim * 6.0 + k) * 0.15)
	for c in _choked.duplicate():
		c[1] -= delta
		if c[1] <= 0.0:
			if is_instance_valid(c[0]):
				(c[0] as Updraft).set_active(true)
			_choked.erase(c)
	# Orbit the Stormwell slowly, bobbing, turning to face Jax
	var speed := 0.16 if phase == 1 else (0.22 if phase == 2 else 0.3)
	if _state != "gust":
		_orbit += delta * speed
	var want := arena_center + Vector3(sin(_orbit) * 10.0, floor_y + HOVER_H + sin(_anim * 1.3) * 0.6, cos(_orbit) * 10.0)
	_rig.global_position = _rig.global_position.lerp(want, clampf(delta * 0.8, 0.0, 1.0))
	var to := _player.global_position - _rig.global_position
	_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(to.x, to.z), clampf(delta * 1.2, 0.0, 1.0))
	_hull.rotation.z = sin(_anim * 0.9) * 0.04
	if not active:
		return
	match _state:
		"idle":
			var wait := 2.8 if phase == 1 else (2.2 if phase == 2 else 1.7)
			if _state_t > wait:
				_choose_attack()
		"bolts":
			if _state_t > 2.2:
				_set_state("idle")
		"gust":
			_update_gust()
		"choke":
			if _state_t > 1.0:
				_set_state("idle")

func _physics_process(_delta: float) -> void:
	if _dead or not active or _player == null or _state != "gust":
		return
	if _state_t < 1.2 or _state_t > 1.7 or _gust_hit or _player.dead:
		return
	var origin := _cone_pivot.global_position
	var rel := _player.global_position + Vector3.UP * 0.9 - origin
	var along := rel.dot(_gust_dir)
	if along <= 0.0 or along > 42.0:
		return
	var off := (rel - _gust_dir * along).length()
	if off < 1.5 + along * 0.38:
		_gust_hit = true
		_player.take_damage(12.0, origin, "gale")
		_player.velocity += Vector3(_gust_dir.x, 0, _gust_dir.z).normalized() * 18.0 + Vector3.UP * 3.0
		_player.shake(0.7)

func _choose_attack() -> void:
	var pattern: Array
	if phase == 1:
		pattern = ["bolts", "gust", "bolts", "gust"]
	elif phase == 2:
		pattern = ["bolts", "choke", "gust", "bolts", "gust"]
	else:
		pattern = ["gust", "bolts", "choke", "gust", "bolts"]
	var a: String = pattern[_attack_i % pattern.size()]
	_attack_i += 1
	match a:
		"bolts":
			_bolts()
		"gust":
			_gust()
		"choke":
			_choke()

# ------------------------------------------------------------------ attacks
func _bolts() -> void:
	## Lightning from the coils: rings round Jax (and round him in mid-air if he's gliding).
	_set_state("bolts")
	var count := 4 if phase == 1 else (6 if phase == 2 else 8)
	for i in count:
		get_tree().create_timer(0.1 + i * 0.22, false).timeout.connect(func():
			if _dead or not is_inside_tree() or _player == null or _player.dead:
				return
			var airborne := not _player.is_on_floor()
			var lead := Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.5
			var spread := 0.0 if i == 0 else 4.0
			var at := _player.global_position + lead + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
			if airborne:
				at.y = _player.global_position.y + 0.9
			else:
				at = _floor_point(at)
			var coil: MeshInstance3D = _coils[i % _coils.size()]
			FX.flash(coil.global_position, Color(0.7, 0.9, 1.0), 1.2, 0.15)
			Stormfront.lightning(get_parent(), at, 1.1, 14.0, 2.6, airborne))
	if not Game.flags.has("thunder_bolt_hint"):
		Game.flags["thunder_bolt_hint"] = true
		Game.say("Pip", "Lightning! The rings show where it'll hit - even up in the air. Move!")

func _floor_point(p: Vector3) -> Vector3:
	var flat := Vector2(p.x - arena_center.x, p.z - arena_center.z)
	if flat.length() > arena_radius - 1.5:
		flat = flat.normalized() * (arena_radius - 1.5)
	return Vector3(arena_center.x + flat.x, floor_y + 0.05, arena_center.z + flat.y)

func _gust() -> void:
	## A gale blast: it glows, aims at Jax, then blows a cone of wind down that line. Sidestep.
	_set_state("gust")
	_gusts_left = 2 if phase >= 3 else 1
	_start_gust_aim()
	if not Game.flags.has("thunder_gust_hint"):
		Game.flags["thunder_gust_hint"] = true
		Game.say("Pip", "It's winding up a gale! Get out of that cone - sideways!")

func _start_gust_aim() -> void:
	_state_t = 0.0
	_gust_hit = false
	_cone_pivot.global_position = body_position() + Vector3.DOWN * 0.5
	var to := (_player.global_position + Vector3.UP * 0.9) - _cone_pivot.global_position
	_gust_dir = to.normalized()
	_cone_pivot.look_at(_cone_pivot.global_position + _gust_dir, Vector3.UP if absf(_gust_dir.y) < 0.95 else Vector3.RIGHT)
	_cone_pivot.rotate_object_local(Vector3.UP, PI)
	_cone_pivot.visible = true
	_cone.material_override = Build.glow(Color(0.8, 0.9, 1.0, 0.1), 0.8)
	Sfx.play_at("alarm", body_position(), -2.0, 1.6)

func _update_gust() -> void:
	if _state_t > 1.2 and _state_t < 1.25:
		_cone.material_override = Build.glow(Color(0.85, 0.95, 1.0, 0.35), 2.0)
		Sfx.play_at("boost", body_position(), 4.0, 0.4)
		if _player:
			_player.shake(0.3)
	if _state_t > 1.8:
		_cone_pivot.visible = false
		_gusts_left -= 1
		if _gusts_left > 0:
			_start_gust_aim()
		else:
			_set_state("idle")

func _choke() -> void:
	## Turns its turbine on the vent nearest Jax and kills the updraft for a few seconds.
	_set_state("choke")
	var best: Updraft = null
	var bd := 1e9
	for v in vents:
		var u := v as Updraft
		if u == null or not u.active:
			continue
		var d := Vector2(u.global_position.x - _player.global_position.x, u.global_position.z - _player.global_position.z).length()
		if d < bd:
			bd = d
			best = u
	if best == null:
		return
	best.set_active(false)
	_choked.append([best, 6.0 if phase < 3 else 7.0])
	FX.ring(best.global_position + Vector3.UP * 0.5, Color(1.0, 0.5, 0.4), 6.0, 0.5)
	Sfx.play_at("shield", best.global_position, 0.0, 0.5)
	if not Game.flags.has("thunder_choke_hint"):
		Game.flags["thunder_choke_hint"] = true
		Game.say("Pip", "It's choking the vents! That one's dead for a few seconds - use another!")

# ------------------------------------------------------------------ damage
func take_damage(amount: float, _from: Vector3, _kind := "") -> void:
	if _dead or not active:
		return
	var at := core_position()
	if not player_above():
		get_tree().call_group("hud", "damage_number", body_position() + Vector3.DOWN * 2.0, 0.0, false)
		FX.sparks(body_position() + Vector3.DOWN * 2.2, Color(1.0, 0.7, 0.4), 4, 3.0)
		Sfx.play_at("shield", at, -12.0, 1.7)
		if _hint_t <= 0.0:
			_hint_t = 8.0
			Game.say("Pip", "Its belly's solid armour! Get above it - glide into a vent, ride it up, and shoot down into the core!")
		return
	hp = maxf(0.0, hp - amount)
	FX.hit_flash(self)
	get_tree().call_group("hud", "damage_number", at + Vector3.UP * 1.6, amount, false)
	FX.sparks(at, Color(0.6, 0.9, 1.0), 6, 4.0)
	Sfx.play_at("hit", at, -2.0, 0.8)
	if hp <= 0.0:
		_fall()
		return
	var want := 1 if hp > MAX_HP * 0.6667 else (2 if hp > MAX_HP * 0.3333 else 3)
	if want > phase:
		phase = want
		_attack_i = 0
		phase_changed.emit(phase)
		call_reinforcements.emit()

func _release_vents() -> void:
	for c in _choked:
		if is_instance_valid(c[0]):
			(c[0] as Updraft).set_active(true)
	_choked.clear()

func _fall() -> void:
	_dead = true
	active = false
	shield = 0.0
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	_cone_pivot.visible = false
	_release_vents()
	Game.add_xp(2000)
	Game.enemies_defeated += 1
	var land := Vector3(_rig.global_position.x, floor_y + 1.4, _rig.global_position.z)
	var tw := create_tween()
	tw.tween_callback(func():
		FX.explosion(body_position(), 4.0, Color(0.6, 0.85, 1.0))
		Sfx.play("explode", 0.0, 0.5))
	tw.tween_property(_rig, "global_position", land, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_hull, "rotation:y", _hull.rotation.y + TAU * 1.5, 2.0)
	tw.parallel().tween_property(_hull, "rotation:z", 0.22, 2.0)
	tw.tween_callback(func():
		FX.ring(wreck_position() + Vector3.UP * 0.2, Color(0.6, 0.85, 1.0), 18.0, 0.8)
		FX.explosion(body_position(), 3.0, Color(1.0, 0.6, 0.3))
		Sfx.play("explode", 3.0, 0.35)
		if _player:
			_player.shake(1.0)
		_set_dark())
	tw.tween_interval(1.2)
	tw.tween_callback(func(): defeated.emit())

func _set_dark() -> void:
	_core.material_override = Build.mat(Color(0.2, 0.22, 0.25), 0.6)
	_core_light.light_energy = 0.4
	for c in _coils:
		c.material_override = Build.mat(Color(0.2, 0.22, 0.25), 0.6)

## For a reload after the fight: the wreck lies on the floor of the Eye.
func rest_wrecked() -> void:
	_dead = true
	active = false
	shield = 0.0
	remove_from_group("boss")
	_core_target.remove_from_group("damageable")
	_rig.global_position = arena_center + Vector3(4.0, floor_y + 1.4, -6.0)
	_hull.rotation.z = 0.22
	_set_dark()
