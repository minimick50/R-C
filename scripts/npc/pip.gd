class_name Pip
extends Node3D
## Pip, Jax's robot and best mate. He trots along at Jax's left hand, out of the way of the camera, and fights beside him with a
## blaster of his own (pip_gun.gd). His orange wings only come out when there is no floor for him, when Jax takes to the air, or when he
## has been left behind. Stand still for a while and he sits down; stand still next to him and the two can bump fists.
## With the Uplink (Episode 10) Pip can fly to a machine and hack it: anything in the "hackable" group
## (hack_enabled(), hack_point(), hack_time(), hack_done(by)), or an enemy, which he jams for a few seconds.
## His position is the spot between his feet.

const SIZE := 0.84
const HIP := 0.632             # from the middle of his head down to his hips, before SIZE; then thigh, shin and shoe
const THIGH := 0.225
const SHIN := 0.235
const SHOE := 0.078
const TALL := HIP + THIGH + SHIN + SHOE

## Where he may stand, seen from Jax with the camera behind him: to the right, and backwards. The first that is free will do.
## All of them are clear of the line from the camera past Jax's right shoulder; the last is behind the camera, for narrow places.
const SPOTS := [Vector2(-1.45, -0.35), Vector2(-1.35, 0.9), Vector2(-2.1, -1.4), Vector2(2.4, -0.2), Vector2(2.3, 1.1), Vector2(-0.6, 5.9)]

const QUIPS := {
	"won": ["Did you see that? I did that one. That was me.", "Two for you, one for me. We're practically even.", "Small blaster. Big heart.",
		"Pew. That's not me saying it, that's the noise it makes.", "And they said I was only good for carrying the map.", "Nice. Same again?",
		"I'd like it noted that I kept both feet on the floor.", "Teamwork! You did most of it. I did the shouting."],
	"patch": ["Hold still. Patch coming over!", "You're leaking, Jax. Catch!", "First aid! I read the leaflet and everything."],
	"bump": ["Partners.", "Best courier in the galaxy. And you're not bad either.", "Boom. Did you do the 'boom'? You have to do the 'boom'.",
		"Right. Now I could take on anything. Up to about knee height.", "You and me, Jax.", "Careful, that's my good hand.",
		"I've been practising that. With a wall.", "That one goes in the logbook."],
}

var player: Player
var perch := Vector3.INF       # with no player about (the title screen), he stands here
var gun: PipGun
var _body: Node3D
var _eye: Node3D
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _t := 0.0

var hacking: Node3D
var _hack_t := 0.0
var _hack_time := 1.0
var _hack_fly_t := 0.0

enum Mood { CALM, HAPPY, CROSS, SLEEPY, LOVE, STARTLED }

var _lid: Node3D
var _head: Node3D
var _torso: Node3D
var _antenna: Node3D
var _part := {}               # joint name -> node, for arms, legs and wings
var _meshes: Array[MeshInstance3D] = []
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

var _v := Vector3.ZERO
var _spot := 0                # which of SPOTS he is making for
var _spot_ok := true
var _spot_t := 0.0
var _flying := false
var _fly_t := 0.0             # since he took off or came down
var _grounded := true
var _stuck := 0.0
var _aloft := 0.0             # how long Jax has been off the floor
var _jax_floor := 0.0
var _hop_t := -1.0
var _step := 0.0
var _step_round := false
var _foot_was := 0
var _look := Vector2.ZERO     # head, from straight ahead: across, up
var _glance := Vector3.INF
var _glance_t := 0.0
var _fly_k := 0.0             # these run from 0 to 1 as he changes from one way of standing to another
var _wing_k := 0.0
var _aim_k := 0.0
var _sit_k := 0.0
var _bump_k := 0.0
var _bump_t := 0.0
var _bump_cd := 0.0
var _cheer_t := 0.0
var _quip_t := 20.0
var _ghost := 0.0
var _molten := false          # a world with lava to keep off

## Pip, built in Blender from the character sheet (tools/blender/pip.py -> assets/models/pip.glb): ivory plates, brass joints,
## one big glass eye that shows how he feels, and orange sail-wings that open out of his back unit.
func _ready() -> void:
	add_to_group("pip")
	_body = Node3D.new()
	add_child(_body)
	_body.scale = Vector3.ONE * SIZE
	var model: Node3D = (load("res://assets/models/pip.glb") as PackedScene).instantiate()
	_body.add_child(model)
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
		_meshes.append(m)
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
	gun = PipGun.new()
	gun.pip = self
	_part["hand_r"].add_child(gun)
	gun.position = Vector3(0.0, -0.092, 0.016)
	gun.rotation_degrees = Vector3(90, 0, 0)
	gun.belt(_torso)
	for r in [gun, _torso]:
		for m in r.find_children("*", "MeshInstance3D", true, false):
			if not m in _meshes:
				_meshes.append(m)
	if player == null and perch == Vector3.INF:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.9, 1.0)
	l.light_energy = 0.5
	l.omni_range = 2.4
	l.position.y = 0.8
	add_child(l)
	if player:
		Interactable.create(self, Vector3(0, 0.6, 0), "Fist bump", bump, 2.9, _can_bump)
		_spot_t = randf() * 0.2
		_molten = get_parent().has_method("_in_lava")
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
	_idle_t = _idle_t + delta if player.velocity.length() < 0.5 and player.controls_enabled and not gun.is_fighting() else 0.0
	if _mood_t <= 0.0:
		var want := Mood.CALM
		if is_hacking():
			want = Mood.CROSS
		elif _idle_t > 22.0:
			want = Mood.SLEEPY
		elif Engine.get_process_frames() % 15 == 0:
			for e in get_tree().get_nodes_in_group("enemy"):
				if e.active and e.global_position.distance_to(global_position) < 15.0:
					want = Mood.CROSS
					break
			_set_mood(want)
		if want != Mood.CALM or _mood == Mood.SLEEPY:
			_set_mood(want)

## Says one of a handful of lines, but not too often.
func quip(what: String, chance := 0.4) -> void:
	if _quip_t > 0.0 and chance < 1.0 or randf() > chance:
		return
	_quip_t = 50.0
	Game.say("Pip", QUIPS[what][randi() % QUIPS[what].size()])

## He knocked one out himself.
func scored() -> void:
	if player:
		gun.beaten += 1
		feel(Mood.HAPPY, 0.8)

## The last of them is down.
func celebrate() -> void:
	_cheer_t = 1.1
	feel(Mood.HAPPY, 2.6)
	quip("won")

# ------------------------------------------------------------------ fist bumps
func _can_bump() -> bool:
	if _idle_t < 1.1 or _flying or _bump_t > 0.0 or _bump_cd > 0.0 or gun.is_fighting() or is_hacking() or not player.is_on_floor():
		return false
	if global_position.distance_to(player.global_position) > 2.8:
		return false
	for b in get_tree().get_nodes_in_group("boss"):
		if b.get("active"):
			return false
	# Whatever else there is to do here comes first
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.get_parent() != self and n.is_visible_in_tree() and n.global_position.distance_to(player.global_position) < n.radius + 0.4:
			if n.can_interact():
				return false
	return true

## A bump makes him hit harder for a while. It also makes his day.
func bump() -> void:
	_bump_t = 1.5
	_bump_cd = 25.0
	gun.fired_up = 45.0
	player.model.cheer()
	feel(Mood.LOVE, 3.5)
	_quip_t = 0.0
	quip("bump", 1.0)
	Mastery.grow("pip", 6.0)
	Game.flags["pip_bumps"] = int(Game.flags.get("pip_bumps", 0)) + 1
	get_tree().create_timer(0.45, false).timeout.connect(func():
		var at := (global_position + player.global_position) * 0.5 + Vector3.UP * 1.05
		FX.flash(at, Color(1.0, 0.85, 0.4), 0.4, 0.12)
		FX.sparks(at, Color(1.0, 0.8, 0.4), 12, 3.0)
		Sfx.play_at("imp_armour_ping", at, -8.0, 1.2))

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
	var hover := point + Vector3(sin(_t * 3.0) * 0.6, 1.3 - TALL * SIZE, cos(_t * 3.0) * 0.6)
	var to := hover - global_position
	_hack_fly_t += delta
	_take_off()
	_v = _v.lerp(to * 7.0, clampf(delta * 6.0, 0.0, 1.0))
	global_position += _v * delta
	_ring.scale = Vector3.ONE * (1.4 + sin(_t * 20.0) * 0.2)
	if to.length() < 2.2 or _hack_fly_t > 2.5:
		_hack_t += delta
		_beam.visible = true
		var from := gun.global_position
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

# ------------------------------------------------------------------ how he moves
func _process(delta: float) -> void:
	_t += delta
	if player == null:
		if perch != Vector3.INF:
			position = perch
			_look_about(delta)
			_animate_body(delta)
		return
	delta = minf(delta, 0.1)
	_quip_t -= delta
	_bump_t = maxf(0.0, _bump_t - delta)
	_bump_cd -= delta
	_cheer_t = maxf(0.0, _cheer_t - delta)
	_fly_t += delta
	if is_hacking():
		gun.target = null
		_update_hack(delta)
	else:
		_beam.visible = false
		gun.think(delta)
		_follow(delta)
	_turn(delta)
	_look_about(delta)
	_animate_body(delta)
	_keep_clear(delta)
	_ring.scale = Vector3.ONE * (1.0 + sin(_t * 8.0) * 0.08)

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))

## The height of whatever he could stand on here, a step up or a short drop down from `y`; NAN over a gap, deep water or a steep face.
func _floor(p: Vector3, y: float, drop := 1.6) -> float:
	var hit := _ray(Vector3(p.x, y + 1.0, p.z), Vector3(p.x, y - drop, p.z))
	if hit.is_empty() or hit.normal.y < 0.6 or hit.position.y < Terrain.water_level - 0.12:
		return NAN
	if _molten and get_parent().call("_in_lava", hit.position):
		return NAN
	return hit.position.y

## Would he be standing between the camera and what Jax is looking at?
func _in_view(p: Vector3) -> bool:
	var r := Basis(Vector3.UP, -player.yaw) * (p - player.global_position)
	return r.x > -0.95 and r.x < 1.95 and r.z < 5.0 and r.z > -8.0

func _choose(jax: Vector3) -> void:
	var turn := Basis(Vector3.UP, player.yaw)
	var best := 1e9
	_spot_ok = false
	for k in SPOTS.size():
		var p := jax + turn * Vector3(SPOTS[k].x, 0, SPOTS[k].y)
		var y := _floor(p, _jax_floor)
		if is_nan(y) or absf(y - _jax_floor) > 1.5:
			continue
		var cost := k * 0.8 + absf(y - _jax_floor) - (1.0 if k == _spot else 0.0)
		if cost < best and _ray(Vector3(jax.x, _jax_floor + 0.7, jax.z), Vector3(p.x, maxf(_jax_floor, y) + 0.7, p.z)).is_empty():
			best = cost
			_spot = k
			_spot_ok = true

func _follow(delta: float) -> void:
	var jax := player.global_position + player.model.position
	var run := Vector3(player.velocity.x, 0, player.velocity.z)
	if player.is_on_floor():
		_aloft = 0.0
		_jax_floor = jax.y
	else:
		if _aloft == 0.0 and player.velocity.y > 5.0 and _grounded and not _flying and jax.distance_to(global_position) < 6.0:
			_hop_t = 0.07
		_aloft += delta
	if jax.distance_to(global_position) > 26.0:
		_turn_up(jax)
		return
	_spot_t -= delta
	if _spot_t <= 0.0:
		_spot_t = 0.2
		_choose(jax)
	var turn := Basis(Vector3.UP, player.yaw)
	var goal := jax + turn * Vector3(SPOTS[_spot].x, 0, SPOTS[_spot].y) + run * 0.1
	var apart := Vector2(jax.x - global_position.x, jax.z - global_position.z).length()
	# While Jax stands about, or something else has the camera, he stays where he is as long as he is not in the way
	var filmed := get_viewport().get_camera_3d() != player.camera
	if _spot_ok and not _flying and absf(jax.y - global_position.y) < 1.4 and (filmed and apart < 9.0 or run.length() < 0.6
			and apart > 1.2 and apart < 2.6 and not _in_view(global_position)):
		goal = global_position
	if _bump_t > 0.0:
		goal = jax + (global_position - jax).normalized() * 0.95
	if player.dead and player.is_on_floor():
		var by := _fallen()
		goal = by + ((global_position - by) * Vector3(1, 0, 1)).normalized() * 0.85
	if _flying:
		_fly(delta, goal, jax, run, turn)
		if _fly_t > 0.35 and not _needs_wings(jax, run, apart) and apart < 5.0:
			var under := _floor(global_position, global_position.y, 1.3)
			if not is_nan(under):
				_flying = false
				_fly_t = 0.0
				_grounded = false
				_stuck = 0.0
				_v.y = minf(_v.y, 0.0)
	elif _needs_wings(jax, run, apart):
		_take_off()
	else:
		_walk(delta, goal, run)

func _needs_wings(jax: Vector3, run: Vector3, apart: float) -> bool:
	return not _spot_ok or _aloft > 0.8 or _stuck > 0.45 or apart > 8.0 or run.length() > 14.0 or absf(_jax_floor - global_position.y) > 2.0 \
		or player.gliding or player.swimming or player.is_grinding() or player.is_tethered() or player._launch_t > 0.0 or jax.y - _jax_floor > 2.4

func _take_off() -> void:
	if _flying:
		return
	_flying = true
	_fly_t = 0.0
	_grounded = false
	_stuck = 0.0
	_v.y = maxf(_v.y, 2.5)
	Sfx.play_at("jax_jump_spring", global_position, -20.0, 1.5)

## Left far behind (a jump pad, a postmark, a fall): he turns up again, a little out of breath.
func _turn_up(jax: Vector3) -> void:
	global_position = jax + Basis(Vector3.UP, player.yaw) * Vector3(SPOTS[0].x, 0.6, SPOTS[0].y)
	_v = Vector3.ZERO
	_flying = true
	_fly_t = 0.0
	_grounded = false
	_spot_t = 0.0
	FX.ring(global_position + Vector3.UP * 0.5, Color(0.4, 0.95, 1.0), 0.9, 0.25)

func _walk(delta: float, goal: Vector3, run: Vector3) -> void:
	var me := global_position
	var to := Vector3(goal.x - me.x, 0, goal.z - me.z)
	var d := to.length()
	var top := clampf(run.length() * 1.2 + 2.2, 4.8, 14.0)
	var speed := minf(top, d * 4.5) if d > 0.2 and _sit_k < 0.35 else 0.0
	var flat := Vector3(_v.x, 0, _v.z).move_toward(to.normalized() * speed, 46.0 * delta)
	if flat.length() > 0.4:
		var chest := me + Vector3.UP * 0.55
		var hit := _ray(chest, chest + flat.normalized() * (0.34 + flat.length() * delta))
		if hit.is_empty():
			_stuck = maxf(0.0, _stuck - delta * 2.0)
		else:
			flat = flat.slide(Vector3(hit.normal.x, 0, hit.normal.z).normalized())
			_stuck += delta
	var next := me + flat * delta
	# On a lift or a boat he goes where it goes
	if player.is_on_floor():
		var ride := player.get_platform_velocity()
		if ride.length() > 0.05 and absf(me.y - _jax_floor) < 0.6:
			next += ride * delta
	var y := _floor(next, me.y)
	if is_nan(y) or y > me.y + 0.8 and _grounded:
		_take_off()
		return
	if _hop_t >= 0.0:
		_hop_t -= delta
		if _hop_t < 0.0 and _grounded:
			_grounded = false
			_v.y = 6.4
	if _grounded and y < me.y - 0.45:
		_grounded = false
		_v.y = 0.0
	if _grounded:
		_v.y = 0.0
		next.y = lerpf(me.y, y, 1.0 - exp(-22.0 * delta))
	else:
		_v.y = maxf(_v.y - 21.0 * delta, -9.0)
		next.y += _v.y * delta
		if next.y <= y and _v.y <= 0.0:
			next.y = y
			_grounded = true
			if _v.y < -3.0:
				FX.dust(next, 3, 0.2)
				Sfx.play_at("land_soft", next, -14.0, 1.5)
			_v.y = 0.0
	_v = Vector3(flat.x, _v.y, flat.z)
	global_position = next

func _fly(delta: float, goal: Vector3, jax: Vector3, run: Vector3, turn: Basis) -> void:
	var target := goal + Vector3.UP * 0.2
	var pace := Vector3(run.x, player.velocity.y if _aloft > 0.0 else 0.0, run.z)
	if player.is_grinding():
		# On a rail he has to work to keep up, low and well out to the left
		target = jax + turn * Vector3(-2.1, 0.1, -1.6)
	elif _aloft > 0.3 or not _spot_ok or player.swimming:
		target = jax + turn * Vector3(-1.5, 0.05, -0.5)
	var up := Vector3.UP * 0.6
	if not _ray(global_position + up, target + up).is_empty():
		target.y = maxf(target.y, jax.y) + 2.4
	var to := target - global_position
	_v = _v.lerp(pace + to * 6.5, 1.0 - exp(-8.0 * delta))
	var next := global_position + _v * delta
	var under := _floor(next, next.y, 0.1)
	if not is_nan(under):
		next.y = maxf(next.y, under + 0.04)
	next.y = maxf(next.y, Terrain.water_level + 0.15)
	global_position = next

func is_aimed(at: Vector3) -> bool:
	var to := at - global_position
	return _aim_k > 0.75 and absf(angle_difference(rotation.y, atan2(to.x, to.z))) < 0.3

func _turn(delta: float) -> void:
	var face := rotation.y
	var speed := Vector2(_v.x, _v.z).length()
	var at := Vector3.INF
	if player and player.dead:
		at = _fallen()
	elif is_hacking():
		at = _point_of(hacking)
	elif gun.is_fighting():
		at = PipGun.aim_point(gun.target)
	elif _bump_t > 0.0:
		at = player.global_position
	if at != Vector3.INF:
		face = atan2(at.x - global_position.x, at.z - global_position.z)
	elif speed > 0.9:
		face = atan2(_v.x, _v.z)
	elif _sit_k < 0.1:
		var ahead := Basis(Vector3.UP, player.yaw) * Vector3.FORWARD
		var want := atan2(ahead.x, ahead.z)
		# Standing about, he only shuffles round once Jax has properly turned
		if absf(angle_difference(face, want)) > 1.1 or _step_round:
			_step_round = absf(angle_difference(face, want)) > 0.15
			face = want
	rotation = Vector3(0, lerp_angle(rotation.y, face, 1.0 - exp(-(11.0 if speed > 0.9 or at != Vector3.INF else 5.0) * delta)), 0)

## Where his head points: at what he is shooting, at whoever is talking to him, or at whatever takes his fancy.
func _look_about(delta: float) -> void:
	var at := Vector3.INF
	if player:
		if player.dead:
			at = _fallen()
		elif gun.is_fighting():
			at = PipGun.aim_point(gun.target)
		elif is_hacking():
			at = _point_of(hacking)
		elif _bump_t > 0.0 or _talk_t > 0.0:
			at = player.global_position + Vector3.UP * 1.5
		else:
			_glance_t -= delta
			if _glance_t <= 0.0:
				_glance_t = randf_range(1.4, 4.0)
				_glance = _something()
			at = _glance
	var want := Vector2.ZERO
	if at != Vector3.INF:
		var to := at - _head.global_position
		want.x = clampf(angle_difference(rotation.y, atan2(to.x, to.z)), -1.25, 1.25)
		want.y = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.7, 0.8)
	_look = _look.lerp(want, 1.0 - exp(-7.0 * delta))

## Jax is on his back: over to him, at once.
func worry() -> void:
	feel(Mood.STARTLED, 3.0)
	_sit_k = 0.0
	_bump_t = 0.0
	if randf() < 0.7:
		Game.say("Pip", ["Jax? Jax!", "Down he goes. Hang on, I've got you.", "No no no. Up. Up you get.",
			"He's fine. You're fine. Say you're fine."].pick_random())

## Jax's face while he lies there.
func _fallen() -> Vector3:
	return player.global_position - Basis(Vector3.UP, player.model.rotation.y) * Vector3(0, -0.35, 1.05)

func _something() -> Vector3:
	var k := randf()
	if k < 0.35:
		return player.global_position + Vector3.UP * 1.5
	if k < 0.65:
		for n in get_tree().get_nodes_in_group("npc"):
			if n.visible and n.global_position.distance_to(global_position) < 9.0:
				return n.global_position + Vector3.UP * 1.5
	return Vector3.INF if k < 0.85 else global_position + Vector3(randf_range(-6, 6), randf_range(0.5, 5.0), randf_range(-6, 6))

## Where others look to look him in the eye.
func face_at() -> Vector3:
	return global_position + Vector3.UP * 1.02

## Never a wall in front of the camera: too near it, or in the way of the view, he turns to glass until he has moved.
func _keep_clear(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.global_position
	var d := (global_position + Vector3.UP * 0.7).distance_to(from)
	var want := clampf((1.9 - d) / 0.7, 0.0, 1.0)
	if cam == player.camera and d < from.distance_to(player.global_position + Vector3.UP) - 0.2 and _in_view(global_position):
		want = 1.0
	var was := _ghost
	_ghost = move_toward(_ghost, want, delta * 5.0)
	if _ghost != was:
		for m in _meshes:
			m.transparency = _ghost * 0.88

# ------------------------------------------------------------------ how he looks doing it
func _animate_body(delta: float) -> void:
	_think(delta)
	var local := Basis(Vector3.UP, -rotation.y) * _v
	var speed := Vector2(local.x, local.z).length()
	_fly_k = move_toward(_fly_k, 1.0 if _flying else 0.0, delta * 5.0)
	var falling := not _grounded and not _flying and _v.y < -1.0
	_wing_k = move_toward(_wing_k, 1.0 if _flying else 0.55 if falling or _cheer_t > 0.0 else 0.0, delta * 6.0)
	var ready := player != null and not _flying and gun.is_fighting()
	_aim_k = move_toward(_aim_k, 1.0 if player != null and gun.is_fighting() else 0.0, delta * 7.0)
	var resting := player != null and _grounded and not ready and _idle_t > 8.0 and speed < 0.3 and _bump_t <= 0.0 and _cheer_t <= 0.0
	_sit_k = move_toward(_sit_k, 1.0 if resting else 0.0, delta * (1.8 if resting else 5.0))
	_bump_k = move_toward(_bump_k, 1.0 if _bump_t > 0.3 else 0.0, delta * 5.0)
	_talk_t = maxf(0.0, _talk_t - delta)
	var air := _pose_air(delta, local)
	var ground := _pose_ground(delta, local, speed)
	for j in air:
		if j != "lift":
			_part[j].rotation = (ground[j] as Vector3).lerp(air[j], _fly_k)
	_body.position = (ground["lift"] as Vector3).lerp(air["lift"], _fly_k)
	_arms(delta)
	_wings(delta, local)
	# The head keeps level whatever the rest of him is doing
	_head.rotation = Vector3(-_look.y + sin(_t * 1.3) * 0.04 + (sin(_t * 9.0) * 0.05 if _talk_t > 0.0 else 0.0) + (0.32 if _mood == Mood.SLEEPY else 0.0),
		_look.x + sin(_t * 0.7) * 0.06, _lean.y * 0.2 + sin(_t * 0.9) * 0.06)
	_wag_v += (-_wag * 120.0 - _wag_v * 5.0 - Vector2(local.x, local.z + _v.y * 0.5) * 3.0) * delta
	_wag = (_wag + _wag_v * delta).clamp(Vector2(-0.6, -0.6), Vector2(0.6, 0.6))
	_antenna.rotation = Vector3(-_wag.y, 0, _wag.x)
	_face(delta)

## In the air he hangs from his wings: the body tips into the flight, the legs trail and swing.
func _pose_air(delta: float, local: Vector3) -> Dictionary:
	var fast := clampf(local.z / 9.0, -0.5, 1.0)
	_lean = _lean.lerp(Vector2(fast, clampf(local.x / 9.0, -1.0, 1.0)), 1.0 - exp(-5.0 * delta))
	var pose := {"torso": Vector3(0.10 + _lean.x * 0.6, 0, -_lean.y * 0.25), "lift": Vector3(0, TALL * SIZE + sin(_flap) * 0.02, 0)}
	for side in [-1.0, 1.0]:
		var t := "_r" if side > 0 else "_l"
		var sw := sin(_t * 1.9 + side * 1.1)
		pose["leg" + t] = Vector3(0.12 + _lean.x * 0.45 + sw * 0.10, 0, side * 0.06)
		pose["shin" + t] = Vector3(0.38 + absf(_lean.x) * 0.5 + sw * 0.14, 0, 0)
		pose["foot" + t] = Vector3(0.5 + sw * 0.08, 0, 0)
		pose["arm" + t] = Vector3(0.2 + _lean.x * 0.5 - sw * 0.10, 0, side * (0.22 + 0.05 * sw))
		pose["fore" + t] = Vector3(-0.55 + _lean.x * 0.3 + sw * 0.1, 0, 0)
		pose["hand" + t] = Vector3(-0.1, 0, side * 0.1)
	return pose

## On his feet. The legs are worked out first and the body is then set at the height that puts the lower foot on the floor.
func _pose_ground(delta: float, local: Vector3, speed: float) -> Dictionary:
	var way := -1.0 if local.z < -0.3 else 1.0
	var go := clampf(speed / 1.4, 0.0, 1.0)
	var run := clampf((speed - 3.0) / 5.0, 0.0, 1.0)
	_step += delta * PI * way * (speed / lerpf(0.40, 1.05, run) if speed > 0.15 else 0.0)
	if _step_round and speed < 0.3:
		_step += delta * 11.0
		go = 0.5
	var foot := int(floorf(_step / PI))
	if foot != _foot_was:
		_foot_was = foot
		if _grounded and speed > 2.0:
			Sfx.play_at("foot_metal", global_position, -27.0, 1.7)
	var tuck := 0.0 if _grounded else clampf(0.5 + _v.y * 0.08, 0.2, 1.0)
	var stand := 1.0 - go
	var sway := sin(_t * 1.6) * stand * (1.0 - _sit_k)
	var lean := 0.04 + run * 0.34 * way + _aim_k * 0.10 - _sit_k * 0.16 + (0.12 if _mood == Mood.SLEEPY else 0.0) * _sit_k
	var pose := {"torso": Vector3(lean, sin(_step) * 0.12 * go, sway * 0.02 + sin(_step) * 0.05 * go)}
	var reach := 0.0
	for side in [-1.0, 1.0]:
		var t := "_r" if side > 0 else "_l"
		var phi := _step + (PI if side > 0 else 0.0)
		var swing := maxf(0.0, -sin(phi))
		var thigh := -lerpf(0.46, 0.92, run) * go * cos(phi) - run * 0.22
		var knee := 0.10 + lerpf(0.75, 1.55, run) * go * swing + run * 0.15
		# Feet apart and knees bent when he takes aim
		thigh += _aim_k * stand * (-0.42 if side < 0 else 0.02)
		knee += _aim_k * stand * 0.42
		thigh = lerpf(thigh, -1.0 + side * 0.16, tuck)
		knee = lerpf(knee, 1.5, tuck)
		if _cheer_t > 0.0 or _bump_k > 0.0:
			knee += absf(sin(_t * 9.0)) * 0.35 * maxf(_bump_k, minf(1.0, _cheer_t * 3.0))
		thigh = lerpf(thigh, -1.42, _sit_k)
		knee = lerpf(knee, 0.34 + side * 0.12, _sit_k)
		reach = maxf(reach, THIGH * cos(thigh) + SHIN * cos(thigh + knee) + SHOE)
		pose["leg" + t] = Vector3(thigh - lean, 0, side * (0.05 + 0.10 * _aim_k * stand + 0.12 * _sit_k))
		pose["shin" + t] = Vector3(knee, 0, 0)
		pose["foot" + t] = Vector3(-(thigh + knee) * (1.0 - swing * 0.6 * go) + swing * 0.35 * go, 0, 0)
		pose["arm" + t] = Vector3(-lerpf(0.35, 0.85, run) * go * cos(phi) * -1.0 - lean - tuck * 0.5 - _sit_k * 0.55, 0,
			side * (0.16 + 0.03 * sway + tuck * 0.9 + run * 0.12))
		pose["fore" + t] = Vector3(-0.35 - run * 1.0 - tuck * 0.4 - _sit_k * 0.35, 0, 0)
		pose["hand" + t] = Vector3(-0.1, 0, side * 0.1)
	reach = lerpf(reach, 0.085, _sit_k)
	var bounce := absf(sin(_step)) * 0.05 * run * go + absf(sin(_t * 9.0)) * 0.12 * minf(1.0, _cheer_t * 3.0)
	pose["lift"] = Vector3(0, ((HIP - 0.19) * (1.0 - cos(lean)) * -1.0 + HIP + reach) * SIZE + bounce, (HIP - 0.19) * sin(lean) * SIZE)
	return pose

## What his arms are busy with, whatever the legs are doing: aiming, talking, pointing at a machine, bumping fists, showing off.
func _arms(delta: float) -> void:
	var lean: float = _torso.rotation.x
	var up := _look.y
	var arm: Node3D = _part["arm_r"]
	var fore: Node3D = _part["fore_r"]
	var hand: Node3D = _part["hand_r"]
	if _talk_t > 0.0 and _aim_k < 0.1 and _sit_k < 0.5:
		var busy := sin(_t * 7.0) * 0.35
		_part["arm_l"].rotation.x -= 0.5
		_part["fore_l"].rotation.x += busy - 0.6
		_part["hand_l"].rotation.x += busy * 0.5
	_point_k = move_toward(_point_k, 1.0 if is_hacking() else 0.0, delta * 6.0)
	var k := maxf(_aim_k, _point_k)
	if k > 0.0:
		var jolt: float = gun.kick
		arm.rotation = arm.rotation.lerp(Vector3(-PI * 0.5 - lean - up - jolt * 0.22, 0, 0.02), k)
		fore.rotation = fore.rotation.lerp(Vector3(-0.06 - jolt * 0.25, 0, 0), k)
		hand.rotation = hand.rotation.lerp(Vector3(0.06, 0, 0), k)
		_part["arm_l"].rotation = _part["arm_l"].rotation.lerp(Vector3(-1.28 - lean - up, 0, 0.62), _aim_k)
		_part["fore_l"].rotation = _part["fore_l"].rotation.lerp(Vector3(-0.42 - jolt * 0.2, 0, 0.30), _aim_k)
	if _bump_k > 0.0:
		var punch := clampf(1.0 - absf(_bump_t - 1.05) * 4.0, 0.0, 1.0)
		_part["arm_l"].rotation = _part["arm_l"].rotation.lerp(Vector3(-1.5 - lean - punch * 0.3, 0, 0.1), _bump_k)
		_part["fore_l"].rotation = _part["fore_l"].rotation.lerp(Vector3(-1.1 + punch * 1.0, 0, 0), _bump_k)
	if _cheer_t > 0.0:
		var c := minf(1.0, _cheer_t * 4.0)
		arm.rotation = arm.rotation.lerp(Vector3(-2.7, 0, 0.3), c)
		_part["arm_l"].rotation = _part["arm_l"].rotation.lerp(Vector3(-2.7, 0, -0.3), c)
	# The blaster goes round his finger when he has won
	gun.rotation = Vector3(PI * 0.5 + (_cheer_t * 17.0 if _cheer_t > 0.0 else 0.0), 0, 0)

## Folded, the wings are a small bundle on his back; open, a full stroke when he climbs or hurries and a lazy one when he hovers.
func _wings(delta: float, local: Vector3) -> void:
	var effort := clampf(0.55 + absf(_lean.x) * 0.5 + maxf(local.y, 0.0) * 0.12, 0.5, 1.25)
	_flap += delta * lerpf(6.5, 11.0, effort - 0.5) * (1.5 if _cheer_t > 0.0 else 1.0)
	var k := smoothstep(0.0, 1.0, _wing_k)
	for side in [-1.0, 1.0]:
		var t := "_r" if side > 0 else "_l"
		var open := Vector3(0.12 - _lean.x * 0.3, side * (0.2 + 0.1 * cos(_flap)), side * (sin(_flap) * 0.42 * effort + 0.04))
		var shut := Vector3(0.0, side * 0.95, side * (-1.25 + 0.05 * sin(_step * 2.0)))
		_part["wing" + t].rotation = shut.lerp(open, k)
		_part["wing" + t].scale = Vector3.ONE * lerpf(0.44, 1.0, k)
		_part["fan" + t].rotation = Vector3(0, side * 0.12 * cos(_flap - 0.9), side * (sin(_flap - 1.0) * 0.34 * effort - 0.05)) * k
		_part["fan" + t].scale = Vector3(lerpf(0.34, 1.0, k), 1, 1)

func _face(delta: float) -> void:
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
