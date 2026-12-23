class_name Pip
extends Node3D
## Pip, Jax's robot. Flies on little wings by his shoulder, looks where he looks, and points out useful things.
## With the Uplink (Episode 10) Pip can fly to a machine and hack it: anything in the "hackable" group
## (hack_enabled(), hack_point(), hack_time(), hack_done(by)), or an enemy, which he jams for a few seconds.

var player: Player
var perch := Vector3.INF       # with no player about (the title screen), he hovers here
var _eye: Node3D
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _t := 0.0
var _vel := Vector3.ZERO
var _look_target := Vector3.ZERO

var hacking: Node3D
var _hack_t := 0.0
var _zap_t := 0.0
var _zap_at := Vector3.INF
var _hack_time := 1.0
var _hack_fly_t := 0.0

enum Mood { CALM, HAPPY, CROSS, SLEEPY, LOVE, STARTLED }

var _lid: Node3D
var _head: Node3D
var _torso: Node3D
var _antenna: Node3D
var _part := {}               # joint name -> node, for arms, legs and wings
var _glass: ShaderMaterial
var _mood := Mood.CALM
var _mood_was := Mood.CALM
var _mood_k := 1.0
var _mood_t := 0.0            # how long a passing mood lasts
var _idle_t := 0.0
var _talk_t := 0.0
var _gaze := Vector2.ZERO
var _gaze_to := Vector2.ZERO
var _gaze_t := 0.0
var _flap := 0.0
var _wag := Vector2.ZERO      # antenna spring
var _wag_v := Vector2.ZERO
var _lean := Vector2.ZERO
var _point_k := 0.0

## Pip, built in Blender from the character sheet (tools/blender/pip.py -> assets/models/pip.glb): ivory plates, brass joints,
## one big glass eye that shows how he feels, and orange sail-wings that open out of his back unit.
func _ready() -> void:
	add_to_group("pip")
	var root := Node3D.new()
	add_child(root)
	root.scale = Vector3.ONE * 0.84
	var model: Node3D = (load("res://assets/models/pip.glb") as PackedScene).instantiate()
	root.add_child(model)
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://shaders/pip_eye.gdshader")
	var o := {"model": true}
	var mats := {
		"ivory": Surf.make("enamel", Color(0.93, 0.85, 0.7), 0.36, 0.08, {"model": true, "wear_tint": Color(0.62, 0.45, 0.24), "wear": 0.75}),
		"brass": Surf.make("brass", Color(0.86, 0.62, 0.26), 0.3, 0.9, o),
		"bronze": Surf.make("copper", Color(0.42, 0.26, 0.15), 0.42, 0.75, o),
		"dark": Surf.make("rubber", Color(0.09, 0.09, 0.11), 0.6, 0.2, o),
		"cyan": Surf.glow(Color(0.35, 0.95, 1.0), 4.0),
		"eye": _glass,
		"cloth": _sail(Color(0.93, 0.36, 0.08)),
		"cloth2": _sail(Color(0.97, 0.58, 0.2)),
	}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		_part[String(m.name).trim_prefix("Pip_")] = m
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src and mats.has(src.resource_name):
				m.set_surface_override_material(i, mats[src.resource_name])
	for n in ["head", "torso"]:
		Models.give_shade(_part[n])
	_head = _part["head"]
	_torso = _part["torso"]
	_eye = _part["eye"]
	_lid = _part["lid"]
	_antenna = _part["antenna"]
	_part["eye"].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring = Build.torus(_torso, 0.045, 0.075, Build.glow(Color(0.35, 0.95, 1.0, 0.7), 2.0), Vector3(0, -0.375, -0.145), Vector3(12, 0, 0))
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
	Game.subtitle.connect(_on_line)
	Game.level_up.connect(func(_l: int) -> void: feel(Mood.HAPPY, 4.0))
	Game.quest_updated.connect(_on_quest)

func _on_quest(id: String) -> void:
	if Game.quests.get(id, {}).get("done", false):
		feel(Mood.LOVE, 4.0)

func on_player_hurt(_amount: float) -> void:
	feel(Mood.STARTLED, 0.9)

func _sail(c: Color) -> StandardMaterial3D:
	var m := Build.plain(c, 0.75).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(c.r * 0.5, c.g * 0.4, c.b * 0.3)
	return m

func _on_line(who: String, text: String) -> void:
	if who == "Pip":
		chat(clampf(text.length() * 0.055, 1.0, 5.0))

## Talks (flickering eye, busy hands) for this many seconds.
func chat(secs: float) -> void:
	_talk_t = secs

## Shows a feeling for a few seconds.
func feel(m: int, secs := 2.0) -> void:
	_mood_t = secs
	_set_mood(m)

func _set_mood(m: int) -> void:
	if m == _mood:
		return
	_mood_was = _mood
	_mood = m
	_mood_k = 0.0

func _think(delta: float) -> void:
	_mood_t -= delta
	if player == null:
		if _mood_t <= 0.0:
			_set_mood(Mood.CALM)
		return
	_idle_t = _idle_t + delta if player.velocity.length() < 0.5 and player.controls_enabled else 0.0
	if _mood_t <= 0.0:
		var want := Mood.CALM
		if is_hacking():
			want = Mood.CROSS
		elif _idle_t > 22.0:
			want = Mood.SLEEPY
		elif Engine.get_process_frames() % 15 == 0:
			for e in get_tree().get_nodes_in_group("enemy"):
				if e.active and e.global_position.distance_to(global_position) < 13.0:
					want = Mood.CROSS
					break
			_set_mood(want)
		if want != Mood.CALM or _mood == Mood.SLEEPY:
			_set_mood(want)

func _animate_body(delta: float) -> void:
	_think(delta)
	var local := global_basis.inverse() * _vel
	var fast := clampf(local.z / 9.0, -0.5, 1.0)
	_lean = _lean.lerp(Vector2(fast, clampf(local.x / 9.0, -1.0, 1.0)), 1.0 - exp(-5.0 * delta))
	# Wings: a full stroke when he climbs or hurries, a lazy one when he hovers; the fan lags behind the arm
	var effort := clampf(0.55 + absf(_lean.x) * 0.5 + maxf(local.y, 0.0) * 0.12, 0.5, 1.25)
	_flap += delta * lerpf(6.5, 11.0, effort - 0.5)
	for side in [-1.0, 1.0]:
		var t := "_r" if side > 0 else "_l"
		_part["wing" + t].rotation = Vector3(0.12 - _lean.x * 0.3, side * (0.2 + 0.1 * cos(_flap)), side * (sin(_flap) * 0.42 * effort + 0.04))
		_part["fan" + t].rotation = Vector3(0, side * 0.12 * cos(_flap - 0.9), side * (sin(_flap - 1.0) * 0.34 * effort - 0.05))
	# He hangs from his wings: body tips into the flight, legs trail and swing
	var bob := sin(_flap) * 0.02
	_torso.rotation = Vector3(0.10 + _lean.x * 0.75, 0, -_lean.y * 0.25)
	_torso.position.y = -0.19 + bob
	for side in [-1.0, 1.0]:
		var t := "_r" if side > 0 else "_l"
		var sw := sin(_t * 1.9 + side * 1.1)
		_part["leg" + t].rotation = Vector3(0.12 + _lean.x * 0.45 + sw * 0.10, 0, side * 0.06)
		_part["shin" + t].rotation = Vector3(0.38 + absf(_lean.x) * 0.5 + sw * 0.14, 0, 0)
		_part["foot" + t].rotation = Vector3(0.5 + sw * 0.08, 0, 0)
		var chat := sin(_t * 7.0 + side) * 0.35 if _talk_t > 0.0 else 0.0
		_part["arm" + t].rotation = Vector3(0.2 + _lean.x * 0.5 - sw * 0.10 - (0.5 if _talk_t > 0.0 and side > 0 else 0.0), 0, side * (0.22 + 0.05 * sw))
		_part["fore" + t].rotation = Vector3(-0.55 + _lean.x * 0.3 + sw * 0.1 + chat - (0.6 if _talk_t > 0.0 and side > 0 else 0.0), 0, 0)
		_part["hand" + t].rotation = Vector3(-0.1 + chat * 0.5, 0, side * 0.1)
	# An arm out at whatever he is hacking or zapping
	_point_k = move_toward(_point_k, 1.0 if is_hacking() or _beam.visible else 0.0, delta * 6.0)
	if _point_k > 0.0:
		_part["arm_r"].rotation = _part["arm_r"].rotation.lerp(Vector3(-1.45, 0, 0.1), _point_k)
		_part["fore_r"].rotation = _part["fore_r"].rotation.lerp(Vector3(-0.1, 0, 0), _point_k)
	# The head keeps level, and tilts when he is curious or talking
	_talk_t = maxf(0.0, _talk_t - delta)
	_head.rotation = Vector3(sin(_t * 1.3) * 0.05 + (sin(_t * 9.0) * 0.05 if _talk_t > 0.0 else 0.0), sin(_t * 0.7) * 0.12,
		_lean.y * 0.2 + sin(_t * 0.9) * 0.07)
	_wag_v += (-_wag * 120.0 - _wag_v * 5.0 - Vector2(local.x, local.z) * 3.0) * delta
	_wag = (_wag + _wag_v * delta).clamp(Vector2(-0.6, -0.6), Vector2(0.6, 0.6))
	_antenna.rotation = Vector3(-_wag.y, 0, _wag.x)
	# Eye and lid
	_gaze_t -= delta
	if _gaze_t <= 0.0:
		_gaze_t = randf_range(0.8, 2.8)
		_gaze_to = Vector2(randf_range(-0.2, 0.2), randf_range(-0.12, 0.12)) if randf() < 0.65 else Vector2.ZERO
	_gaze = _gaze.lerp(_gaze_to, 1.0 - exp(-18.0 * delta))
	_mood_k = minf(1.0, _mood_k + delta * 7.0)
	var blink := fmod(_t, 4.3) < 0.13 and _mood != Mood.LOVE and _mood != Mood.HAPPY
	var lid: float = {Mood.CROSS: 0.12, Mood.SLEEPY: 0.34, Mood.STARTLED: -0.62}.get(_mood, -0.42)
	_lid.rotation.x = lerpf(_lid.rotation.x, 1.0 if blink else lid, 1.0 - exp(-26.0 * delta))
	_glass.set_shader_parameter("mood_a", _mood_was)
	_glass.set_shader_parameter("mood_b", _mood)
	_glass.set_shader_parameter("blend", _mood_k)
	_glass.set_shader_parameter("gaze", _gaze)
	_glass.set_shader_parameter("squint", 1.0 if blink else 0.0)
	_glass.set_shader_parameter("power", 1.0 + (0.35 * sin(_t * 21.0) * sin(_t * 13.0) if _talk_t > 0.0 else 0.0))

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
		if perch != Vector3.INF:
			_t += delta
			_animate_body(delta)
			position = perch + Vector3(sin(_t * 0.9) * 0.10, sin(_t * 1.7) * 0.09, cos(_t * 0.7) * 0.06)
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
