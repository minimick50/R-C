class_name HeroRig
extends Node3D
## Jax's people, built in Blender (tools/blender/jax.py -> assets/models/jax.glb): one skinned body with a
## skeleton and keyed clips (idle, walk, run, jump, fall, glide, land, three hammer swings, hurt, talk, aim, cheer).
## Each frame the clips are mixed from the Humanoid's state, then aim pitch, blinks, the talking mouth and
## springy fins and backpack are layered on top.

const SCENE := preload("res://assets/models/jax.glb")
const SHADER := preload("res://shaders/hero.gdshader")
const EYE := preload("res://shaders/eye.gdshader")
const PALM := Vector3(0.6849, 1.0356, 0.01)
const UPPER := ["spine", "chest", "neck", "head", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "hand_l", "hand_r"]
const ARMS := ["spine", "chest", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "hand_l", "hand_r"]
const SWING_TIME := 0.3

var _mats := {}
var skel: Skeleton3D
var root: Node3D
var head_mesh: MeshInstance3D
var clips := {}
var bone := {}
var _rot: Array[Quaternion] = []
var _pos: Array[Vector3] = []
var _rest_rot: Array[Quaternion] = []
var _rest_pos: Array[Vector3] = []
var _all: Array[int] = []
var _upper: Array[int] = []
var _arms: Array[int] = []
var _talk_shape := -1
var _hurt_shape := -1
var _laugh_shape := -1
var _laugh := 0.0
var _eyes: MeshInstance3D
var _gaze := Vector2.ZERO
var _gaze_to := Vector2.ZERO
var _gaze_t := 0.0
var _watch := Vector2.ZERO      # how far the head is turned, across and up, in radians
var _watch_eye := Vector2.ZERO  # and how far off whoever it is stands, which the eyes make up for
var _watch_w := 0.0
var _close := true              # near enough to the camera for such things to be seen
var _stand_w := 0.0             # how much the feet follow the lie of the ground
var _lift := [0.0, 0.0]         # how far the ground under each foot is above where he stands
var _tilt := [Vector3.UP, Vector3.UP]
var _drop := 0.0
var _heading := INF             # which way the body faced last time
var _shuffle := 0.0             # steps taken on the spot while it turns, as a speed
var _phase := 0.0
var _leg := 0.0                 # hip to ankle, in the world
var _idle_t := 0.0
var _glide_t := 0.0
var _air_w := 0.0
var _glide_w := 0.0
var _talk_w := 0.0
var _aim_w := 0.0
var _land_t := 9.0
var _was_grounded := true
var _last_air := 0.0
var _crest := 0.0
var _crest_v := 0.0
var _pack := 0.0
var _pack_v := 0.0
var _last_hip_y := 0.0
var _squash := 0.0
var _stretch := 0.0
var _blink_t := 2.0
var _cheer_t := -1.0
var _pose_w := 0.0
var _slide_w := 0.0
var _slam_w := 0.0
var _show_w := 0.0              # holding something up for all to see
var _down := 0.0                # how far he has gone over backwards, 1 when he lies there
var _skid_t := 9.0              # since he dug his heels in
var _habit := ""                # what he is doing with himself while nobody moves him
var _habit_t := 0.0
var _habit_w := 0.0
var _habit_in := 6.0            # seconds to the next
var _dice := RandomNumberGenerator.new()
const GO_OVER := 0.5            # seconds from his feet to his back
const GET_UP := 1.25
const HABITS := {"hip": 4.6, "scratch": 2.7, "pack": 2.2, "wrist": 3.4, "look": 3.4, "tap": 3.0}

## Builds the model and points the Humanoid's hips/torso/head/arm/leg/hand nodes at its bones.
func build(style: Dictionary, h: Humanoid) -> void:
	root = SCENE.instantiate()
	add_child(root)
	skel = root.find_child("Skeleton3D", true, false)
	_read_bones()
	var ap: AnimationPlayer = root.find_child("AnimationPlayer", true, false)
	if ap:
		ap.stop()
		for n in ap.get_animation_list():
			_add_clip(String(n), ap.get_animation(n))
		ap.get_parent().remove_child(ap)
		ap.free()
	head_mesh = root.find_child("Jax_head", true, false)
	_eyes = root.find_child("Jax_body", true, false)
	if head_mesh and head_mesh.mesh:
		_talk_shape = head_mesh.find_blend_shape_by_name("talk")
		_hurt_shape = head_mesh.find_blend_shape_by_name("hurt")
		_laugh_shape = head_mesh.find_blend_shape_by_name("laugh")
	_apply_materials(style)
	_show("Jax_pack", style.get("backpack", false))
	_show("Jax_gauntlet", style.get("gauntlet", false))
	_show("Jax_lashes", style.get("lashes", false))
	_show("Jax_crest_long", style.get("crest", "swept") == "long")
	var parts: Array[MeshInstance3D] = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.visible and mi.skin != null and mi.mesh != null:
			parts.append(mi)
	OneShadow.of_figure(parts, 0.2)
	_hang_points(h, PALM, style)
	_update_pose(0.0, h)

func _read_bones() -> void:
	for b in skel.get_bone_count():
		bone[skel.get_bone_name(b)] = b
		var rest := skel.get_bone_rest(b)
		_rot.append(rest.basis.get_rotation_quaternion())
		_pos.append(rest.origin)
		_rest_rot.append(_rot[b])
		_rest_pos.append(rest.origin)
		_all.append(b)
	for n in UPPER:
		_upper.append(bone[n])
	for n in ARMS:
		_arms.append(bone[n])

## Nodes that follow the bones, for weapons, packs and effects.
func _hang_points(h: Humanoid, palm: Vector3, style: Dictionary) -> void:
	h.hips = _attach("hips", Transform3D(Basis(), Vector3(0, 0.95, 0)))
	h.torso = _attach("spine", Transform3D(Basis(), Vector3(0, 0.95, 0)))
	h.head = _attach("head", Transform3D(Basis(), Vector3(0, 1.66, 0)))
	h.arm_r = _attach("upper_arm_r", Transform3D(Basis(Vector3.BACK, deg_to_rad(45.0)), Vector3(0.25, 1.52, 0)))
	h.arm_l = _attach("upper_arm_l", Transform3D(Basis(Vector3.BACK, deg_to_rad(-45.0)), Vector3(-0.25, 1.52, 0)))
	h.hand_r = _attach("hand_r", Transform3D(Basis(Vector3.BACK, deg_to_rad(45.0)), palm))
	h.hand_l = _attach("hand_l", Transform3D(Basis(Vector3.BACK, deg_to_rad(-45.0)), Vector3(-palm.x, palm.y, palm.z)))
	h.leg_r = _attach("thigh_r", Transform3D(Basis(), Vector3(0.12, 0.92, 0)))
	h.leg_l = _attach("thigh_l", Transform3D(Basis(), Vector3(-0.12, 0.92, 0)))
	if style.get("glow", false):
		for side in [-1, 1]:
			var foot := _attach("foot_r" if side > 0 else "foot_l", Transform3D(Basis(), Vector3(0.19 * side, 0.03, 0.10)))
			var g := Build.torus(foot, 0.08, 0.17, Build.glow(Color(0.35, 0.95, 1.0), 5.0))
			g.scale = Vector3(0.95, 1.0, 1.4)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h.boot_glow.append(g)

## Bends the left arm so that its palm meets a point on the gun, whatever the rest of the body is doing.
func _reach(at: Node3D, w: float) -> void:
	var inv := skel.global_transform.affine_inverse()
	_arm(-1.0, inv * at.global_position, (inv.basis * at.global_basis.y).normalized(), w)

## Puts a palm (-1 the left, 1 the right) at a place on or about the body, facing `up`; the elbow finds its own way.
func _arm(side: float, goal: Vector3, up: Vector3, w: float) -> void:
	var which := "l" if side < 0.0 else "r"
	var ua: int = bone["upper_arm_" + which]
	var fa: int = bone["forearm_" + which]
	var ha: int = bone["hand_" + which]
	var s := skel.get_bone_global_pose(ua).origin
	var l1 := skel.get_bone_global_rest(ua).origin.distance_to(skel.get_bone_global_rest(fa).origin)
	var l2 := skel.get_bone_global_rest(fa).origin.distance_to(skel.get_bone_global_rest(ha).origin)
	# The palm turns up under the gun, fingers pointing across it
	var across := goal - s
	across = (across - up * across.dot(up)).normalized()
	var wrist := goal - across * 0.1 - up * 0.05
	var to := wrist - s
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004)
	to = to.normalized()
	var out := Vector3(0.75 * side, -0.65, -0.1)
	out = (out - to * out.dot(to)).normalized()
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var elbow := s + (to * cos(a) + out * sin(a)) * l1
	wrist = s + to * d
	var rest_u := Vector3(0.70711 * side, -0.70711, 0)
	var bend0 := rest_u.cross(Vector3.BACK)
	var u1 := (elbow - s).normalized()
	var u2 := (wrist - elbow).normalized()
	var bend := u1.cross(u2)
	if bend.length() < 0.01:
		return
	bend = bend.normalized()
	_turn(ua, s, _frame(u1, bend) * _frame(rest_u, bend0).inverse(), w)
	_turn(fa, elbow, _frame(u2, bend) * _frame(rest_u, bend0).inverse(), w)
	_turn(ha, wrist, _frame(across, up) * _frame(rest_u, Vector3(-0.70711 * side, -0.70711, 0)).inverse(), w)

func _frame(u: Vector3, v: Vector3) -> Basis:
	return Basis(u, v, u.cross(v))

func _turn(b: int, at: Vector3, turn: Basis, w: float) -> void:
	var now := skel.get_bone_global_pose(b)
	var want := (turn * skel.get_bone_global_rest(b).basis).orthonormalized()
	var q := now.basis.orthonormalized().get_rotation_quaternion().slerp(want.get_rotation_quaternion(), w)
	skel.set_bone_global_pose(b, Transform3D(Basis(q), now.origin.lerp(at, w)))

func cheer() -> void:
	_cheer_t = 0.0

## Stops from a run: heels in, weight back, arms out.
func skid() -> void:
	_skid_t = 0.0

func _skid_pose(delta: float, grounded: bool) -> void:
	_skid_t += delta
	if _skid_t > 0.6 or not grounded:
		return
	var w := smoothstep(0.0, 0.07, _skid_t) * (1.0 - smoothstep(0.24, 0.6, _skid_t))
	_sample("land", 0.06, w * 0.55, _all)
	_premul(bone["hips"], Quaternion(Vector3.UP, 0.3 * w))
	_premul(bone["spine"], Quaternion(Vector3.UP, -0.2 * w) * Quaternion(Vector3.RIGHT, -0.34 * w))
	_premul(bone["head"], Quaternion(Vector3.RIGHT, 0.22 * w))
	_premul(bone["thigh_l"], Quaternion(Vector3.RIGHT, -0.5 * w))
	_premul(bone["shin_l"], Quaternion(Vector3.RIGHT, -0.4 * w))
	_premul(bone["upper_arm_r"], Quaternion(Vector3.BACK, 0.6 * w))
	_premul(bone["upper_arm_l"], Quaternion(Vector3.BACK, -0.7 * w))

## Nobody stands like a post for long. After a while without anything to do he finds something, and drops it the moment he is needed.
func _habits(delta: float, h: Humanoid) -> void:
	var calm := h.grounded and h.speed < 0.05 and _shuffle < 0.15 and _close and not h.talking and not h.aiming and h._attack_t < 0.0 and h._hurt_t <= 0.0 \
			and h.pose == "" and _cheer_t < 0.0 and h.flip_t < 0.0 and not h.sliding and h.plants and (h.watching == null or not hero_like())
	if not calm:
		_habit_in = maxf(_habit_in, 5.0)
	elif _habit == "":
		_habit_in -= delta
		if _habit_in <= 0.0:
			var all := habits(h)
			_habit_in = _dice.randf_range(4.0, 9.0) if hero_like() else _dice.randf_range(9.0, 24.0)
			if all.size():
				_habit = all[_dice.randi() % all.size()]
				_habit_t = 0.0
	if _habit == "":
		return
	_habit_t += delta
	var on: bool = calm and _habit_t < HABITS[_habit]
	_habit_w = move_toward(_habit_w, 1.0 if on else 0.0, delta * (2.6 if calm else 8.0))
	if not on and _habit_w <= 0.0:
		_habit = ""
		return
	var w := smoothstep(0.0, 1.0, _habit_w)
	var t := _habit_t
	match _habit:
		"hip":
			_premul(bone["hips"], Quaternion(Vector3.BACK, -0.07 * w))
			_premul(bone["spine"], Quaternion(Vector3.BACK, 0.11 * w))
			_premul(bone["head"], Quaternion(Vector3.UP, 0.42 * sin(clampf((t - 0.8) / 3.0, 0.0, 1.0) * TAU) * w))
		"scratch":
			_premul(bone["spine"], Quaternion(Vector3.BACK, 0.05 * w))
			_premul(bone["neck"], Quaternion(Vector3.BACK, 0.10 * w))
			_premul(bone["head"], Quaternion(Vector3.BACK, 0.14 * w) * Quaternion(Vector3.RIGHT, -0.08 * w))
		"pack":
			var hitch := sin(clampf((t - 0.75) / 0.5, 0.0, 1.0) * PI)
			_premul(bone["spine"], Quaternion(Vector3.RIGHT, (0.10 - 0.16 * hitch) * w))
			_pos[bone["hips"]] += Vector3(0, 0.025 * hitch * w, 0)
			if t > 0.75 and t - delta <= 0.75:
				_pack_v += 4.0
		"wrist":
			# What the display on his gauntlet has to say; and then, a glance at the way ahead
			var up := smoothstep(2.1, 2.5, t)
			_premul(bone["spine"], Quaternion(Vector3.RIGHT, 0.07 * w))
			_premul(bone["neck"], Quaternion(Vector3.RIGHT, 0.12 * w * (1.0 - up)))
			_premul(bone["head"], Quaternion(Vector3.UP, -0.16 * w * (1.0 - up)) * Quaternion(Vector3.RIGHT, 0.26 * w * (1.0 - up)))
		"look":
			var turn := sin(clampf(t / 3.0, 0.0, 1.0) * TAU) * w
			_premul(bone["spine"], Quaternion(Vector3.UP, 0.22 * turn))
			_premul(bone["neck"], Quaternion(Vector3.UP, 0.25 * turn))
			_premul(bone["head"], Quaternion(Vector3.UP, 0.42 * turn))
		"tap":
			_premul(bone["foot_r"], Quaternion(Vector3.RIGHT, -0.42 * maxf(sin(t * 11.0), 0.0) * w))
			_premul(bone["hips"], Quaternion(Vector3.BACK, 0.05 * w))
			_premul(bone["spine"], Quaternion(Vector3.BACK, -0.08 * w))

## The hands, once the rest of the body is where it is to be.
func _habit_hands() -> void:
	if _habit == "" or _habit_w <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _habit_w)
	match _habit:
		"hip", "tap":
			var hips := skel.get_bone_global_pose(bone["hips"])
			var chest := skel.get_bone_global_pose(bone["chest"]).origin
			_arm(-1.0, hips.origin.lerp(chest, 0.2) + hips.basis.orthonormalized() * Vector3(-_girth, 0, 0.03), Vector3(1, 0, 0), w)
		"scratch":
			var head := skel.get_bone_global_pose(bone["head"]) * skel.get_bone_global_rest(bone["head"]).affine_inverse()
			_arm(-1.0, head * Vector3(-0.31, 1.93, 0.06 + sin(_habit_t * 17.0) * 0.03), Vector3(1, 0, 0), w)
		"pack":
			var chest := skel.get_bone_global_pose(bone["chest"]) * skel.get_bone_global_rest(bone["chest"]).affine_inverse()
			_arm(-1.0, chest * Vector3(-0.17, 1.42 - 0.03 * sin(clampf((_habit_t - 0.75) / 0.5, 0.0, 1.0) * PI), 0.17), Vector3(0.2, 0, -1).normalized(), w)
		"wrist":
			var chest := skel.get_bone_global_pose(bone["chest"]) * skel.get_bone_global_rest(bone["chest"]).affine_inverse()
			_arm(-1.0, chest * Vector3(0.02, 1.36, 0.36), Vector3(0, -0.9, -0.44).normalized(), w)

## Jax, and not one of the people.
func hero_like() -> bool:
	return true

var _girth := 0.21              # from the middle to where a hand rests on the hip

## What this one does while waiting.
func habits(_h: Humanoid) -> Array:
	return HABITS.keys()

func _show(n: String, on: bool) -> void:
	var m := root.find_child(n, true, false) as Node3D
	if m:
		m.visible = on

func _add_clip(n: String, a: Animation) -> void:
	var rot := PackedInt32Array()
	var pos := PackedInt32Array()
	rot.resize(skel.get_bone_count())
	pos.resize(skel.get_bone_count())
	rot.fill(-1)
	pos.fill(-1)
	for t in a.get_track_count():
		var bn := String(a.track_get_path(t)).get_slice(":", 1)
		if not bone.has(bn):
			continue
		var b: int = bone[bn]
		match a.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				rot[b] = t
			Animation.TYPE_POSITION_3D:
				pos[b] = t
	clips[n] = {"anim": a, "rot": rot, "pos": pos, "len": maxf(a.length, 0.001)}

func clip_length(n: String) -> float:
	return clips[n]["len"] if clips.has(n) else 0.0

## A node that follows a bone, set up so it sits at `want` (model space) in the rest pose.
func _attach(bone_name: String, want: Transform3D) -> Node3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone_name
	skel.add_child(ba)
	var skel_to_model := _rel(skel)
	var rest_model := skel_to_model * skel.get_bone_global_rest(bone[bone_name])
	var n := Node3D.new()
	ba.add_child(n)
	n.transform = rest_model.affine_inverse() * want
	return n

func _rel(n: Node3D) -> Transform3D:
	var t := Transform3D()
	var cur: Node = n
	while cur != null and cur != self:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

func _apply_materials(style: Dictionary) -> void:
	var skin: Color = style.get("skin", Color(0.25, 0.44, 0.76))
	var belly: Color = style.get("belly", skin.lerp(Color(0.95, 0.96, 0.98), 0.72))
	var top: Color = style.get("top", Color(0.66, 0.13, 0.09))
	var fleece: Color = style.get("top2", Color(0.8, 0.67, 0.5))
	var hide: Color = style.get("boots", Color(0.36, 0.22, 0.14))
	var mats := {
		"skin": _mat(skin, 0.52, 0.0, {"skin_mode": 1.0, "belly_color": belly,
		"spot_color": skin.darkened(0.5).lerp(Color(0.2, 0.1, 0.5), 0.25), "fin_color": style.get("fin", Color(0.06, 0.1, 0.36)),
			"specular_v": 0.4, "rim_amount": 0.35, "pores": Surf.texture("skin")}),
		"tongue": _mat(Color(0.9, 0.36, 0.42), 0.3, 0.0, {"ao_strength": 0.15}),
		"teeth": _mat(Color(0.97, 0.95, 0.9), 0.2, 0.0, {"ao_strength": 0.1}),
		"eye": eye_material(style.get("iris", Color(0.5, 0.82, 0.1))),
		"shirt": _cloth("cloth", Color(0.15, 0.15, 0.17), 0.9),
		"jacket": _cloth("leather", top, 0.55),
		"jacket2": _cloth("leather", top.darkened(0.35), 0.6),
		"trim": _cloth("fur", fleece, 0.95),
		"pants": _cloth("canvas", style.get("pants", Color(0.5, 0.15, 0.1)), 0.85),
		"leather": _cloth("leather", hide, 0.5),
		"glove": _cloth("leather", style.get("gloves", Color(0.24, 0.15, 0.1)), 0.55),
		"guard": _cloth("metal", Color(0.3, 0.27, 0.27), 0.5),
		"steel": _cloth("steel", Color(0.6, 0.6, 0.63), 0.34),
		"brass": _cloth("brass", Color(0.86, 0.64, 0.28), 0.3),
		"dark": _cloth("rubber", Color(0.1, 0.1, 0.11), 0.75),
		"case": _cloth("paint", style.get("pack", Color(0.92, 0.44, 0.1)), 0.42),
		"cyan": Surf.glow(Color(0.3, 0.95, 1.0), 2.5),
	}
	_mats = mats
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			var key := src.resource_name if src else ""
			if mats.has(key):
				m.set_surface_override_material(i, mats[key])

static var _iris := {}

static func eye_material(iris: Color, iris_size := 0.62, pupil := 0.33) -> ShaderMaterial:
	var key := "%s|%.2f" % [iris.to_html(), iris_size]
	if not _iris.has(key):
		var m := ShaderMaterial.new()
		m.shader = EYE
		m.set_shader_parameter("iris", iris)
		m.set_shader_parameter("iris_size", iris_size)
		m.set_shader_parameter("pupil_size", pupil)
		_iris[key] = m
	return _iris[key]

## Textured clothing, one copy per hero so that a jacket can change colour on its own.
func _cloth(kind: String, c: Color, rough: float) -> ShaderMaterial:
	return Surf.make(kind, c, rough, -1.0, {"model": true, "hero": 1.0}).duplicate() as ShaderMaterial

## Changes the jacket and trousers of a finished hero.
func recolour(top: Color, pants: Color) -> void:
	for pair in [["jacket", top], ["jacket2", top.darkened(0.35)], ["pants", pants]]:
		var m := _mats.get(pair[0]) as ShaderMaterial
		if m:
			m.set_shader_parameter("tint", pair[1])

func _mat(c: Color, rough: float, metal := 0.0, extra := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("roughness_v", rough)
	m.set_shader_parameter("metallic_v", metal)
	for k in extra:
		m.set_shader_parameter(k, extra[k])
	return m

## Mixes clip `n` at time `t` into the pose with weight `w`, for the bones in `mask`.
func _sample(n: String, t: float, w: float, mask: Array[int]) -> void:
	if w <= 0.001 or not clips.has(n):
		return
	var c: Dictionary = clips[n]
	var a: Animation = c["anim"]
	var rt: PackedInt32Array = c["rot"]
	var pt: PackedInt32Array = c["pos"]
	t = clampf(t, 0.0, c["len"])
	for b in mask:
		var r := rt[b]
		if r >= 0:
			var q := a.rotation_track_interpolate(r, t)
			_rot[b] = q if w >= 0.999 else _rot[b].slerp(q, w)
		var p := pt[b]
		if p >= 0:
			var v := a.position_track_interpolate(p, t)
			_pos[b] = v if w >= 0.999 else _pos[b].lerp(v, w)

func _loop(n: String, t: float) -> float:
	return fposmod(t, clip_length(n))

func _premul(b: int, q: Quaternion) -> void:
	_rot[b] = (q * _rot[b]).normalized()

func update(delta: float, h: Humanoid) -> void:
	_update_pose(delta, h)

## Head, neck and shoulders turn to whoever they have an eye on, as far as a neck goes.
func _watch_pose(delta: float, h: Humanoid) -> void:
	var at := h.watching if is_instance_valid(h.watching) and h.watching.is_inside_tree() else null
	var free := h.grounded and h.speed < 5.0 and not h.aiming and not h.sliding and h._attack_t < 0.0 and h._hurt_t <= 0.0 and h.pose == ""
	var on := false
	if at and free:
		var there: Vector3 = at.call("face_at") if at.has_method("face_at") else at.global_position
		var to := h.global_basis.orthonormalized().inverse() * (there - h.face_at())
		var across := atan2(to.x, to.z)
		if absf(across) < 2.0 and to.length() > 0.3:
			on = true
			_watch_eye = Vector2(across, atan2(to.y, Vector2(to.x, to.z).length()))
	_watch_w = move_toward(_watch_w, 1.0 if on else 0.0, delta * 4.0)
	var far := _watch_eye.clamp(Vector2(-1.2, -0.55), Vector2(1.2, 0.5)) if on else Vector2.ZERO
	_watch = _watch.lerp(far, 1.0 - exp(-(6.0 if on else 3.5) * delta))
	if _watch.length_squared() < 0.0001:
		return
	for part in [["spine", 0.14], ["neck", 0.3], ["head", 0.56]]:
		_premul(bone[part[0]], Quaternion(Vector3.UP, _watch.x * part[1]) * Quaternion(Vector3.RIGHT, -_watch.y * part[1]))

## Feet stand on the ground that is there. On a slope or a step the hips sink until the lower foot is down, and the other knee bends.
func _plant(delta: float, h: Humanoid) -> void:
	var on := h.grounded and h.plants and _close and h.pose == "" and not h.gliding and not h.sliding and not h.slamming and h.flip_t < 0.0
	_stand_w = move_toward(_stand_w, 1.0 if on else 0.0, delta * (5.0 if on else 12.0))
	if _stand_w <= 0.0:
		_drop = 0.0
		_lift = [0.0, 0.0]
		return
	var space := h.get_world_3d().direct_space_state
	var frame := skel.global_transform
	var base := h.global_position.y
	var soon := 1.0 - exp(-20.0 * delta)
	var toes := h.global_basis.z.normalized() * 0.2 * _leg / 0.774
	for i in 2:
		var at := frame * skel.get_bone_global_pose(bone["foot_r" if i == 0 else "foot_l"]).origin
		var up := Vector3.UP
		var by := -INF
		# Heel and toes: over the edge of a step either will do to stand on
		for q: Vector3 in [at, at + toes]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, base + 0.6, q.z), Vector3(q.x, base - 0.5, q.z), 1))
			if hit.is_empty() or hit["normal"].y < 0.6:
				continue
			var n: Vector3 = hit["normal"]
			var here: float = hit["position"].y - base + (n.x * (q.x - at.x) + n.z * (q.z - at.z)) / n.y
			if here > by + 0.02:
				by = here
				up = n
		if by == -INF:
			by = 0.0
		_lift[i] = lerpf(_lift[i], by, soon)
		_tilt[i] = (_tilt[i] as Vector3).lerp(up, soon).normalized()
	var tall := frame.basis.get_scale().y
	_drop = clampf(minf(_lift[0], _lift[1]), -0.4, 0.0) * _stand_w / h.scale.y
	if absf(_lift[0]) + absf(_lift[1]) < 0.01:
		return
	for i in 2:
		_bend_leg("r" if i == 0 else "l", (maxf(_lift[i], -0.4) * _stand_w - _drop * h.scale.y) / tall, frame.basis.inverse() * (_tilt[i] as Vector3))

## Raises an ankle by `by`, the knee going the way it bends already, and lays the foot along the ground, whose upright is `up`.
func _bend_leg(side: String, by: float, up: Vector3) -> void:
	var ta: int = bone["thigh_" + side]
	var sa: int = bone["shin_" + side]
	var fa: int = bone["foot_" + side]
	var hip := skel.get_bone_global_pose(ta).origin
	var knee := skel.get_bone_global_pose(sa).origin
	var foot := skel.get_bone_global_pose(fa)
	var l1 := hip.distance_to(knee)
	var l2 := knee.distance_to(foot.origin)
	var to := foot.origin + Vector3.UP * by - hip
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.002)
	to = to.normalized()
	var line := (foot.origin - hip).normalized()
	var out := (knee - hip) - line * (knee - hip).dot(line)
	out = out.normalized() * minf(out.length() * 12.0, 1.0) + Vector3.BACK * 0.25
	out = (out - to * out.dot(to)).normalized()
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var knee2 := hip + (to * cos(a) + out * sin(a)) * l1
	var foot2 := hip + to * d
	_swing(ta, Quaternion((knee - hip).normalized(), (knee2 - hip).normalized()))
	knee = skel.get_bone_global_pose(sa).origin
	var now := skel.get_bone_global_pose(fa).origin
	_swing(sa, Quaternion((now - knee).normalized(), (foot2 - knee).normalized()))
	# A foot in the air points as it likes; one that is down lies flat
	var rest := skel.get_bone_global_rest(fa).origin.y
	var down := 1.0 - smoothstep(rest + 0.04, rest + 0.2, foot.origin.y)
	var flat := Quaternion(Vector3.UP, up) if up.y > 0.1 else Quaternion.IDENTITY
	var turned := Basis(Quaternion.IDENTITY.slerp(flat, down * _stand_w)) * foot.basis
	skel.set_bone_pose_rotation(fa, (skel.get_bone_global_pose(sa).basis.inverse() * turned).get_rotation_quaternion())

## Turns a bone about its own joint, by `q` as the whole body sees it.
func _swing(b: int, q: Quaternion) -> void:
	var up := skel.get_bone_global_pose(skel.get_bone_parent(b)).basis
	skel.set_bone_pose_rotation(b, (up.inverse() * Basis(q) * skel.get_bone_global_pose(b).basis).get_rotation_quaternion())

# Where he can touch the ground: [bone, a place on the standing body that moves with it]
const TOUCH := [["foot_r", Vector3(0.17, 0.0, 0.2)], ["foot_r", Vector3(0.17, 0.0, -0.1)], ["foot_l", Vector3(-0.17, 0.0, 0.2)],
	["foot_l", Vector3(-0.17, 0.0, -0.1)],
	["hips", Vector3(0.0, 0.95, -0.2)], ["chest", Vector3(0.0, 1.25, -0.36)]]

## Over backwards with his legs in the air, arms out where he lands; and up again by way of a crouch. Returns how far over he is, from 0 to 1.
func _down_pose(delta: float, h: Humanoid) -> float:
	var going := h.pose == "down"
	_down = minf(_down + delta / GO_OVER, 1.0) if going else maxf(_down - delta / (GET_UP if h.speed < 1.0 else 0.3), 0.0)
	if _down <= 0.0:
		return 0.0
	var k := pow(_down, 2.2) if going else smoothstep(0.0, 1.0, _down)
	var mid := sin(k * PI)
	if not going:
		_sample("land", 0.0, mid * 0.9, _all)
	_sample("hurt", clip_length("hurt") * 0.4, mid, _upper)
	_premul(bone["thigh_r"], Quaternion(Vector3.RIGHT, -0.75 * k - 0.6 * mid))
	_premul(bone["shin_r"], Quaternion(Vector3.RIGHT, 1.35 * k))
	_premul(bone["thigh_l"], Quaternion(Vector3.RIGHT, -0.12 * k - 0.8 * mid) * Quaternion(Vector3.BACK, 0.16 * k))
	_premul(bone["shin_l"], Quaternion(Vector3.RIGHT, 0.2 * k + 0.5 * mid))
	_premul(bone["upper_arm_r"], Quaternion(Vector3.BACK, 0.7 * k) * Quaternion(Vector3.RIGHT, 0.3 * k))
	_premul(bone["upper_arm_l"], Quaternion(Vector3.BACK, -0.95 * k) * Quaternion(Vector3.RIGHT, 0.3 * k))
	_premul(bone["neck"], Quaternion(Vector3.RIGHT, 0.35 * k))
	_premul(bone["head"], Quaternion(Vector3.BACK, 0.2 * k) * Quaternion(Vector3.RIGHT, 0.45 * k))
	return k

## How high his lowest part is, turned like this.
func _lowest(turn: Basis) -> float:
	var frame := root.global_transform.affine_inverse() * skel.global_transform
	var low := INF
	for t in TOUCH:
		var b: int = bone[t[0]]
		var at := frame * (skel.get_bone_global_pose(b) * (skel.get_bone_global_rest(b).affine_inverse() * (frame.affine_inverse() * (t[1] as Vector3))))
		low = minf(low, (turn * at).y)
	return low

## For other bodies to add to the pose, before it reaches the bones and after.
func _shape_pose(_delta: float, _h: Humanoid) -> void:
	pass

func _late_pose(_h: Humanoid) -> void:
	pass

## Hip to ankle on this body as it was modelled.
func leg_length() -> float:
	var hip := skel.get_bone_global_rest(bone["thigh_r"]).origin
	var knee := skel.get_bone_global_rest(bone["shin_r"]).origin
	return hip.distance_to(knee) + knee.distance_to(skel.get_bone_global_rest(bone["foot_r"]).origin)

func _update_pose(delta: float, h: Humanoid) -> void:
	var speed := h.speed
	var grounded := h.grounded
	# Nobody swivels like a figure on a turntable: turning on the spot is done in small steps
	var yaw := h.global_rotation.y
	var turn := absf(angle_difference(_heading, yaw)) / maxf(delta, 0.001) if _heading != INF else 0.0
	_heading = yaw
	_shuffle = lerpf(_shuffle, clampf(turn * 0.32, 0.0, 0.9) if turn > 0.35 and turn < 12.0 else 0.0, 1.0 - exp(-10.0 * delta))
	if grounded and speed < _shuffle:
		speed = _shuffle
	# Long legs or short: how soon a walk is a full one, and a run a run, and how far a stride takes them (tools/dev/feet.gd measures it)
	if _leg <= 0.0:
		_leg = leg_length() * h.scale.y
	var size := _leg / 0.774
	var walk_w := clampf(speed / (1.6 * size), 0.0, 1.0)
	var run_w := clampf((speed - 3.2 * size) / (3.4 * size), 0.0, 1.0)
	if grounded:
		if not _was_grounded and _last_air > 0.3:
			_land_t = 0.0
			_squash = clampf(_last_air * 1.2, 0.4, 1.0)
			_crest_v -= 6.0
			_pack_v -= 5.0
		var stride := maxf(lerpf(2.4 * pow(walk_w, 1.42), 4.22, run_w), 0.3) * _leg
		var before := _phase
		_phase = fposmod(_phase + delta * speed / stride * (-1.0 if h.backwards else 1.0), 1.0)
		if speed > 1.0 and ((before < 0.5) != (_phase < 0.5)):
			h.stepped.emit(run_w)
	else:
		_last_air = h._air_t
		if _was_grounded:
			_stretch = 1.0
	_was_grounded = grounded
	_idle_t += delta
	_land_t += delta
	_air_w = move_toward(_air_w, 0.0 if grounded or h.gliding else 1.0, delta * 9.0)
	_glide_w = move_toward(_glide_w, 1.0 if h.gliding else 0.0, delta * 6.0)
	if h.gliding:
		_glide_t += delta
	_talk_w = move_toward(_talk_w, 1.0 if h.talking else 0.0, delta * 5.0)
	_aim_w = move_toward(_aim_w, 1.0 if h.aiming else 0.0, delta * 12.0)

	for b in _all:
		_rot[b] = _rest_rot[b]
		_pos[b] = _rest_pos[b]
	# Body: idle -> walk -> run on the ground, jump -> fall in the air, glide, then the landing squat
	_sample("idle", _loop("idle", _idle_t), 1.0, _all)
	_sample("walk", _phase * clip_length("walk"), walk_w, _all)
	_sample("run", _phase * clip_length("run"), run_w, _all)
	if _air_w > 0.001:
		var fall_k := smoothstep(0.28, 0.6, h._air_t)
		_sample("jump", minf(h._air_t, clip_length("jump")), _air_w, _all)
		_sample("fall", _loop("fall", h._air_t), _air_w * fall_k, _all)
	_sample("glide", _loop("glide", _glide_t), _glide_w, _all)
	var land_len := clip_length("land")
	if _land_t < land_len:
		var lw := (1.0 - smoothstep(land_len * 0.55, land_len, _land_t)) * (1.0 - clampf(speed / 7.0, 0.0, 0.8))
		_sample("land", _land_t, lw, _all)
	if _cheer_t >= 0.0:
		_cheer_t += delta
		var cw := 1.0 - smoothstep(1.6, 2.0, _cheer_t)
		_sample("cheer", _loop("cheer", _cheer_t), cw, _upper)
		if _cheer_t > 2.0:
			_cheer_t = -1.0

	# The power slide: low, side on, one boot thrown forward and both arms out for balance
	_slide_w = move_toward(_slide_w, 1.0 if h.sliding else 0.0, delta * 9.0)
	if _slide_w > 0.001:
		_sample("land", 0.05, _slide_w * 0.9, _all)
		var wob := sin(_idle_t * 9.0) * 0.05
		_premul(bone["hips"], Quaternion(Vector3.UP, -0.55 * _slide_w))
		_premul(bone["spine"], Quaternion(Vector3.UP, 0.25 * _slide_w) * Quaternion(Vector3.RIGHT, -0.28 * _slide_w))
		_premul(bone["head"], Quaternion(Vector3.UP, 0.3 * _slide_w) * Quaternion(Vector3.RIGHT, 0.12 * _slide_w))
		_premul(bone["thigh_r"], Quaternion(Vector3.RIGHT, -0.42 * _slide_w))
		_premul(bone["shin_r"], Quaternion(Vector3.RIGHT, -0.75 * _slide_w))
		_premul(bone["thigh_l"], Quaternion(Vector3.BACK, -0.35 * _slide_w))
		_premul(bone["upper_arm_r"], Quaternion(Vector3.BACK, (0.75 + wob) * _slide_w))
		_premul(bone["upper_arm_l"], Quaternion(Vector3.BACK, (-0.85 + wob) * _slide_w))

	_skid_pose(delta, grounded)
	_habits(delta, h)
	var flat := _down_pose(delta, h)
	if h.pose == "kneel":
		_pose_w = move_toward(_pose_w, 1.0, delta * 3.0)
	else:
		_pose_w = move_toward(_pose_w, 0.0, delta * 4.0)
	_sample("land", 0.0, _pose_w, _all)
	_show_w = move_toward(_show_w, 1.0 if h.pose == "show" else 0.0, delta * 3.2)
	if _show_w > 0.0:
		var s := smoothstep(0.0, 1.0, _show_w)
		_premul(bone["hips"], Quaternion(Vector3.BACK, 0.06 * s))
		_premul(bone["spine"], Quaternion(Vector3.BACK, -0.1 * s) * Quaternion(Vector3.RIGHT, -0.1 * s))
		_premul(bone["head"], Quaternion(Vector3.UP, 0.22 * s) * Quaternion(Vector3.RIGHT, -0.12 * s))
	if h.pose == "stun":
		_premul(bone["spine"], Quaternion(Vector3.RIGHT, 0.4 + sin(_idle_t * 7.0) * 0.08))
	# Upper body: talking, aiming, swings and flinches
	_sample("talk", _loop("talk", h._talk_t), _talk_w, _upper)
	_sample("aim", 0.0, _aim_w, _arms)
	_slam_w = move_toward(_slam_w, 1.0 if h.slamming else 0.0, delta * 14.0)
	if _slam_w > 0.001:
		_sample("swing2", 0.36 * clip_length("swing2"), _slam_w, _all)
		_premul(bone["thigh_l"], Quaternion(Vector3.RIGHT, -0.9 * _slam_w))
		_premul(bone["shin_l"], Quaternion(Vector3.RIGHT, 1.3 * _slam_w))
		_premul(bone["thigh_r"], Quaternion(Vector3.RIGHT, -0.5 * _slam_w))
		_premul(bone["shin_r"], Quaternion(Vector3.RIGHT, 1.1 * _slam_w))
	if h._attack_t >= 0.0:
		var k := clampf(h._attack_t / SWING_TIME, 0.0, 1.0)
		var n := "swing%d" % clampi(h._attack_kind, 0, 2)
		var fade := 1.0 - smoothstep(0.82, 1.0, k)
		var mask := _all if (h._attack_kind == 2 and speed < 1.5 and grounded) else _upper
		_sample(n, k * clip_length(n), fade, mask)
	if h._hurt_t > 0.0:
		var hk := 1.0 - h._hurt_t / 0.25
		_sample("hurt", hk * clip_length("hurt") * 0.6, 1.0 - hk * 0.5, _upper)

	_premul(bone["spine"], Quaternion(Vector3.BACK, h.lean) * Quaternion(Vector3.RIGHT, h.pitch_lean))
	if h.arm_kick > 0.05:
		_premul(bone["upper_arm_r"], Quaternion(Vector3.RIGHT, -deg_to_rad(h.arm_kick)))
		_premul(bone["chest"], Quaternion(Vector3.RIGHT, -deg_to_rad(h.arm_kick * 0.35)))
	# Layers on top: aim pitch, fins and backpack on springs, eyelids
	if _aim_w > 0.01:
		var pitch := -h.aim_pitch * _aim_w
		_premul(bone["upper_arm_r"], Quaternion(Vector3.RIGHT, pitch))
		_premul(bone["upper_arm_l"], Quaternion(Vector3.RIGHT, pitch))
		_premul(bone["head"], Quaternion(Vector3.RIGHT, pitch * 0.5))
	_watch_pose(delta, h)
	var hip_y: float = _pos[bone["hips"]].y
	var hip_v := (hip_y - _last_hip_y) / maxf(delta, 0.001)
	_last_hip_y = hip_y
	var crest_target := -0.12 * run_w - (0.25 if (not grounded and not h.gliding) else 0.0) - 0.2 * _glide_w
	_crest_v += ((crest_target - _crest) * 70.0 - _crest_v * 7.0 - hip_v * 1.5) * delta
	_crest += _crest_v * delta
	_crest = clampf(_crest, -0.5, 0.35)
	if bone.has("crest"):
		_premul(bone["crest"], Quaternion(Vector3.RIGHT, _crest * 0.6))
		_premul(bone["crest_tip"], Quaternion(Vector3.RIGHT, _crest))
	_pack_v += ((0.0 - _pack) * 90.0 - _pack_v * 9.0 - hip_v * 2.0) * delta
	_pack += _pack_v * delta
	_pack = clampf(_pack, -0.25, 0.25)
	if bone.has("pack"):
		_premul(bone["pack"], Quaternion(Vector3.RIGHT, _pack * 0.5))
	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink_t = randf_range(2.2, 5.0)
	var lid := 0.0
	if _blink_t < 0.12:
		lid = 0.95
	elif _down > 0.55:
		lid = 0.95 if h.pose == "down" else 0.5
	elif h._hurt_t > 0.0:
		lid = 0.55
	elif _aim_w > 0.5:
		lid = 0.22
	for n in ["lid_l", "lid_r"]:
		_premul(bone[n], Quaternion(Vector3.RIGHT, lid))
	_shape_pose(delta, h)

	for b in _all:
		skel.set_bone_pose_rotation(b, _rot[b])
		skel.set_bone_pose_position(b, _pos[b])
	_late_pose(h)
	_plant(delta, h)
	if h.hold and _aim_w > 0.02 and h._attack_t < 0.0:
		_reach(h.hold, _aim_w)
	_habit_hands()
	if _show_w > 0.0:
		var s := smoothstep(0.0, 1.0, _show_w)
		var chest := skel.get_bone_global_pose(bone["chest"]) * skel.get_bone_global_rest(bone["chest"]).affine_inverse()
		_arm(1.0, chest * Vector3(0.56, 2.02, 0.3), Vector3(-1, 0, 0), s)
		var hips := skel.get_bone_global_pose(bone["hips"])
		_arm(-1.0, hips.origin.lerp(skel.get_bone_global_pose(bone["chest"]).origin, 0.2) + hips.basis.orthonormalized() * Vector3(-_girth,
			0, 0.03), Vector3(1, 0, 0), s)

	# Mouth and squash-and-stretch
	if head_mesh and _talk_shape >= 0:
		var talk_v := absf(sin(h._talk_t * 9.0)) * 0.9 if h.talking else 0.0
		head_mesh.set_blend_shape_value(_talk_shape, talk_v)
		if _hurt_shape >= 0:
			head_mesh.set_blend_shape_value(_hurt_shape, 1.0 if h._hurt_t > 0.0 else 0.0)
		# A big open grin when he is flying, flipping, falling from height or celebrating
		var joy := 0.0
		if _cheer_t >= 0.0 or h.flip_t >= 0.0 or h.pose == "show":
			joy = 1.0
		elif h.gliding or h.sliding:
			joy = 0.8
		elif not grounded and h._air_t > 0.45:
			joy = 0.55
		_laugh = move_toward(_laugh, 0.0 if h.talking or h._hurt_t > 0.0 else joy, delta * 5.0)
		if _laugh_shape >= 0:
			head_mesh.set_blend_shape_value(_laugh_shape, smoothstep(0.0, 1.0, _laugh))
	# The eyes flick about when idle, and settle straight ahead when he is busy. They are on whoever is being watched before the head has turned
	_gaze_t -= delta
	if _gaze_t <= 0.0:
		_gaze_t = randf_range(0.7, 2.6)
		_gaze_to = Vector2(randf_range(-0.3, 0.3), randf_range(-0.14, 0.16)) if randf() < 0.7 else Vector2.ZERO
	var busy := _aim_w > 0.3 or speed > 5.0 or h._attack_t >= 0.0
	var idle := _gaze_to * lerpf(1.0, 0.22, _watch_w) + ((_watch_eye - _watch) * Vector2(-1, 1) / (PI * 0.5) * _watch_w).limit_length(0.32)
	_gaze = _gaze.lerp(Vector2.ZERO if busy else idle, 1.0 - exp(-22.0 * delta))
	if _eyes:
		_eyes.set_instance_shader_parameter("gaze", _gaze)
	_squash = maxf(0.0, _squash - delta * 5.0)
	_stretch = maxf(0.0, _stretch - delta * 4.0)
	var sq := sin(_squash * PI) * _squash * 0.6
	var st := sin(_stretch * PI) * 0.5
	var spin := 0.0
	if h.flip_t >= 0.0:
		h.flip_t += delta
		var fk := clampf(h.flip_t / 0.4, 0.0, 1.0)
		spin = TAU * (1.0 - pow(1.0 - fk, 2.0))
		if fk >= 1.0:
			h.flip_t = -1.0
			spin = 0.0
	root.rotation.x = spin
	root.position = Vector3(0, 1.0 + _drop, 0) - Basis(Vector3.RIGHT, spin) * Vector3(0, 1.0, 0)
	if flat > 0.0:
		root.rotation.x = -PI * 0.5 * flat
		root.position = Vector3(0, _drop - _lowest(root.basis.orthonormalized()), 0.7 * flat)
	root.scale = Vector3(1.0 + 0.08 * sq - 0.03 * st, 1.0 - 0.12 * sq + 0.06 * st, 1.0 + 0.08 * sq - 0.03 * st)
