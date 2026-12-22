class_name Pip
extends Node3D
## Pip, Jax's robot. Flies on little wings by his shoulder, looks where he looks, and points out useful things.
## With the Uplink (Episode 10) Pip can fly to a machine and hack it: anything in the "hackable" group
## (hack_enabled(), hack_point(), hack_time(), hack_done(by)), or an enemy, which he jams for a few seconds.

var player: Player
var _eye: Node3D
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _t := 0.0
var _vel := Vector3.ZERO
var _look_target := Vector3.ZERO
var _comment_cd := 20.0

var hacking: Node3D
var _hack_t := 0.0
var _zap_t := 0.0
var _zap_at := Vector3.INF
var _hack_time := 1.0
var _hack_fly_t := 0.0

var _lid: Node3D
var _wings: Array = []
var _limbs: Array = []
var _antenna: Node3D

## Pip: a small brass robot built in Blender (tools/blender/pip.py -> assets/models/pip.glb) - one big round head
## with a single cyan eye under a hinged lid, an antenna, little swept fins for ears, a cream-and-brass body with
## dangling limbs, and a pair of orange bat-wings on his back that keep him aloft beside Jax.
func _ready() -> void:
	add_to_group("pip")
	var root := Node3D.new()
	add_child(root)
	root.scale = Vector3.ONE * 0.9
	var model: Node3D = (load("res://assets/models/pip.glb") as PackedScene).instantiate()
	root.add_child(model)
	var shader: Shader = load("res://shaders/hero.gdshader")
	var mats := {
		"brass": _pip_mat(shader, Color(0.8, 0.6, 0.31), 0.3, 0.85),
		"brass_dk": _pip_mat(shader, Color(0.47, 0.33, 0.18), 0.38, 0.8),
		"cream": _pip_mat(shader, Color(0.9, 0.85, 0.72), 0.45, 0.1),
		"dark": _pip_mat(shader, Color(0.08, 0.09, 0.11), 0.4, 0.3),
		"lens": _pip_mat(shader, Color(0.02, 0.04, 0.06), 0.08, 0.2),
		"cyan": Build.glow(Color(0.35, 0.95, 1.0), 4.0),
		"cyan_dk": Build.glow(Color(0.1, 0.55, 0.7), 2.0),
		"white_glow": Build.glow(Color(0.85, 1.0, 1.0), 6.0),
		"amber": Build.glow(Color(1.0, 0.55, 0.2), 3.0),
		"cloth": Build.plain(Color(0.92, 0.4, 0.1), 0.75).duplicate(),
		"cloth2": Build.plain(Color(0.78, 0.28, 0.08), 0.75).duplicate(),
	}
	for k in ["cloth", "cloth2"]:
		(mats[k] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src and mats.has(src.resource_name):
				m.set_surface_override_material(i, mats[src.resource_name])
		if m.name.begins_with("Pip_wing"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_eye = model.find_child("Pip_eye", true, false)
	_lid = model.find_child("Pip_lid", true, false)
	_antenna = model.find_child("Pip_antenna", true, false)
	_wings = [model.find_child("Pip_wing_l", true, false), model.find_child("Pip_wing_r", true, false)]
	for n in ["Pip_arm_l", "Pip_leg_l", "Pip_arm_r", "Pip_leg_r"]:
		_limbs.append(model.find_child(n, true, false))
	_limbs[0].rotation.z = -0.2
	_limbs[2].rotation.z = 0.2
	_ring = Build.torus(root, 0.06, 0.1, Build.glow(Color(0.35, 0.95, 1.0, 0.7), 2.0), Vector3(0, -0.47, -0.17), Vector3(90, 0, 0))
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam = Build.cyl(self, 0.03, 1.0, Build.glow(Color(1.0, 0.55, 0.2), 4.0))
	_beam.top_level = true
	_beam.visible = false
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.9, 1.0)
	l.light_energy = 0.6
	l.omni_range = 3.0
	add_child(l)

func _pip_mat(shader: Shader, c: Color, rough: float, metal: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("roughness_v", rough)
	m.set_shader_parameter("metallic_v", metal)
	m.set_shader_parameter("rim_amount", 0.2)
	return m

func _animate_body(delta: float) -> void:
	for k in _wings.size():
		var side := -1.0 if k == 0 else 1.0
		_wings[k].rotation.z = side * (sin(_t * 7.0) * 0.4 - 0.05)
		_wings[k].rotation.y = side * 0.2
	for k in _limbs.size():
		_limbs[k].rotation.x = sin(_t * 2.4 + k) * 0.18 + clampf(_vel.length() * 0.04, 0.0, 0.5)
	_antenna.rotation.z = lerpf(_antenna.rotation.z, clampf(-_vel.x * 0.04, -0.5, 0.5) + sin(_t * 3.0) * 0.06, clampf(delta * 6.0, 0.0, 1.0))
	var blink := fmod(_t, 4.3) < 0.12
	_lid.rotation.x = 1.0 if blink else (0.35 if is_hacking() else 0.0)

# ------------------------------------------------------------------ the Uplink
func is_hacking() -> bool:
	return hacking != null and is_instance_valid(hacking)

func hack_progress() -> float:
	return clampf(_hack_t / _hack_time, 0.0, 1.0) if is_hacking() else 0.0

func hack_speed() -> float:
	return 1.0 + Game.upgrades.get("uplink", 0) * 0.3

func _point_of(n: Node3D) -> Vector3:
	if player:
		return player.uplink_point(n)
	return n.global_position

func start_hack(target: Node3D) -> void:
	if is_hacking() or target == null:
		return
	hacking = target
	_hack_t = 0.0
	_hack_fly_t = 0.0
	if target.has_method("hack_time"):
		_hack_time = float(target.hack_time())
	else:
		_hack_time = 0.5
	_hack_time /= hack_speed()
	Sfx.play("boost", -6.0, 1.6)
	if not Game.flags.has("uplink_first_hack"):
		Game.flags["uplink_first_hack"] = true
		Game.say("Pip", "On it! Hold still, little machine. This won't hurt. Much.")

func cancel_hack() -> void:
	hacking = null
	_hack_t = 0.0
	_beam.visible = false

func _update_hack(delta: float) -> void:
	if not is_hacking():
		cancel_hack()
		return
	var t := hacking
	if t.has_method("hack_enabled") and not t.hack_enabled():
		cancel_hack()
		return
	if t is Enemy and ((t as Enemy)._dead or (t as Enemy).burrowed):
		cancel_hack()
		return
	if player == null or player.dead or player.global_position.distance_to(global_position) > 55.0:
		cancel_hack()
		return
	var point := _point_of(t)
	var hover := point + Vector3(sin(_t * 3.0) * 0.6, 1.3, cos(_t * 3.0) * 0.6)
	var to := hover - global_position
	_hack_fly_t += delta
	_vel = _vel.lerp(to * 7.0, clampf(delta * 6.0, 0.0, 1.0))
	global_position += _vel * delta
	if global_position.distance_to(point) > 0.5:
		look_at(point, Vector3.UP, true)
	_ring.scale = Vector3.ONE * (1.4 + sin(_t * 20.0) * 0.2)
	if to.length() < 2.2 or _hack_fly_t > 2.5:
		_hack_t += delta
		_beam.visible = true
		var from := global_position + Vector3.DOWN * 0.2
		var dir := point - from
		_beam.global_position = (from + point) * 0.5
		if dir.length() > 0.05:
			_beam.look_at(_beam.global_position + dir, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.RIGHT)
			_beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		_beam.scale = Vector3(1.0, dir.length(), 1.0)
		if int(_t * 14.0) % 3 == 0:
			FX.sparks(point, Color(1.0, 0.6, 0.25), 1, 2.0)
		if _hack_t >= _hack_time:
			_finish_hack(t, point)

func _finish_hack(t: Node3D, point: Vector3) -> void:
	hacking = null
	_beam.visible = false
	FX.ring(point, Color(1.0, 0.6, 0.25), 2.4, 0.35)
	FX.sparks(point, Color(0.4, 0.95, 1.0), 10, 4.0)
	Sfx.play_at("crystal", point, -4.0, 1.6)
	if t is Enemy:
		(t as Enemy).uplink_jam(3.0 + Game.upgrades.get("uplink", 0) * 1.0, player.global_position if player else point)
	elif t.has_method("hack_done"):
		t.hack_done(player)

# ------------------------------------------------------------------ frame
## With training, Pip takes a shot of his own at whatever is close and already fighting.
func _zap(delta: float) -> void:
	_zap_t -= delta
	_beam.visible = _zap_t > _zap_every() - 0.09 and _zap_at != Vector3.INF
	var r := Mastery.rank("zapper")
	if r == 0 or _zap_t > 0.0 or player.dead or not player.controls_enabled:
		return
	_zap_t = 0.25
	_zap_at = Vector3.INF
	var best := 14.0
	var who: Node3D = null
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = e.global_position.distance_to(global_position)
		if d < best and e.active and not e.burrowed:
			best = d
			who = e
	if who == null:
		return
	_zap_t = _zap_every()
	_zap_at = who.global_position + Vector3.UP * 0.8
	var from := global_position
	_beam.global_position = (from + _zap_at) * 0.5
	_beam.look_at(_zap_at, Vector3.UP if absf((_zap_at - from).normalized().y) < 0.98 else Vector3.RIGHT)
	_beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_beam.scale = Vector3(1, from.distance_to(_zap_at), 1)
	_beam.visible = true
	Sfx.play_at("pip_chirp", from, -6.0, 1.6)
	FX.sparks(_zap_at, Color(1.0, 0.6, 0.25), 5, 4.0)
	who.take_damage(9.0 * r * Game.damage_multiplier(), from, "zap")

func _zap_every() -> float:
	return 1.5

func _process(delta: float) -> void:
	if player == null:
		return
	_t += delta
	_animate_body(delta)
	if is_hacking():
		_update_hack(delta)
		return
	_zap(delta)
	var side := Basis(Vector3.UP, player.yaw) * Vector3(1.15, 0, -0.9)
	var target := player.global_position + Vector3(0, 2.15 + sin(_t * 2.2) * 0.1, 0) + side * 0.9
	var ground := Terrain.height_at(target.x, target.z)
	target.y = max(target.y, ground + 0.8)
	var to := target - global_position
	if to.length() > 25.0:
		global_position = target
	if player.is_grinding():
		# On a rail he has to work to keep up, well out to one side of the camera
		target += Basis(Vector3.UP, player.yaw) * Vector3(1.1, 0.2, -2.6)
		global_position = global_position.lerp(target, clampf(delta * 14.0, 0.0, 1.0)) + player.velocity * delta * 0.9
		to = Vector3.ZERO
	_vel = _vel.lerp(to * 6.0, clamp(delta * 5.0, 0.0, 1.0))
	global_position += _vel * delta
	# Look where the camera looks, or at the player when idle
	var look := player.global_position + Vector3.UP * 1.5 + Basis(Vector3.UP, player.yaw) * Vector3(0, 0, -12)
	_look_target = _look_target.lerp(look, clamp(delta * 4.0, 0.0, 1.0))
	if global_position.distance_to(_look_target) > 0.5:
		look_at(_look_target, Vector3.UP, true)
	rotation.z = clamp(-_vel.x * 0.05, -0.4, 0.4)
	_ring.scale = Vector3.ONE * (1.0 + sin(_t * 8.0) * 0.08)
