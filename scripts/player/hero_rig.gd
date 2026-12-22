class_name HeroRig
extends Node3D
## Jax's people, built in Blender (tools/blender/jax.py -> assets/models/jax.glb): one skinned body with a
## skeleton and keyed clips (idle, walk, run, jump, fall, glide, land, three wrench swings, hurt, talk, aim, cheer).
## Each frame the clips are mixed from the Humanoid's state, then aim pitch, blinks, the talking mouth and
## springy fins and backpack are layered on top.

const SCENE := preload("res://assets/models/jax.glb")
const SHADER := preload("res://shaders/hero.gdshader")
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
var _phase := 0.0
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
	if head_mesh and head_mesh.mesh:
		_talk_shape = head_mesh.find_blend_shape_by_name("talk")
		_hurt_shape = head_mesh.find_blend_shape_by_name("hurt")
	_apply_materials(style)
	_show("Jax_pack", style.get("backpack", false))
	_show("Jax_gauntlet", style.get("gauntlet", false))
	_show("Jax_lashes", style.get("lashes", false))
	_show("Jax_crest_long", style.get("crest", "swept") == "long")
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
	h.leg_r = _attach("thigh_r", Transform3D(Basis(), Vector3(0.13, 0.92, 0)))
	h.leg_l = _attach("thigh_l", Transform3D(Basis(), Vector3(-0.13, 0.92, 0)))
	if style.get("glow", false):
		for side in [-1, 1]:
			var foot := _attach("foot_r" if side > 0 else "foot_l", Transform3D(Basis(), Vector3(0.135 * side, 0.04, 0.07)))
			var g := Build.torus(foot, 0.08, 0.17, Build.glow(Color(0.35, 0.95, 1.0), 5.0))
			g.scale = Vector3(0.95, 1.0, 1.4)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h.boot_glow.append(g)

func cheer() -> void:
	_cheer_t = 0.0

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
	var skin: Color = style.get("skin", Color(0.2, 0.4, 0.8))
	var belly: Color = style.get("belly", skin.lerp(Color(0.75, 0.82, 0.95), 0.45))
	var top: Color = style.get("top", Color(0.66, 0.17, 0.12))
	var mats := {
		"skin": _mat(skin, 0.5, 0.0, {"skin_mode": 1.0, "belly_color": belly, "spot_color": skin.darkened(0.4), "specular_v": 0.45}),
		"mouth": _mat(Color(0.3, 0.05, 0.07), 0.6, 0.0, {"ao_strength": 1.0}),
		"tongue": _mat(Color(0.86, 0.38, 0.44), 0.45),
		"teeth": _mat(Color(0.97, 0.96, 0.92), 0.3, 0.0, {"ao_strength": 0.5}),
		"eye_white": _mat(Color(0.97, 0.97, 0.94), 0.12, 0.0, {"specular_v": 0.8, "ao_strength": 0.6}),
		"iris": _mat(style.get("iris", Color(0.45, 0.8, 0.2)), 0.1, 0.0, {"specular_v": 0.8}),
		"pupil": _mat(Color(0.03, 0.03, 0.04), 0.06, 0.0, {"specular_v": 0.9}),
		"fin": _mat(style.get("fin", Color(0.12, 0.22, 0.6)), 0.45),
		"jacket": _mat(top, 0.7),
		"jacket2": _mat(top.darkened(0.25), 0.75),
		"shirt": _mat(Color(0.16, 0.16, 0.18), 0.85),
		"trim": _mat(style.get("top2", Color(0.86, 0.72, 0.52)), 0.95, 0.0, {"rim_amount": 0.5}),
		"pants": _mat(style.get("pants", Color(0.55, 0.15, 0.12)), 0.8),
		"leather": _mat(style.get("boots", Color(0.42, 0.27, 0.16)), 0.55),
		"glove": _mat(style.get("gloves", Color(0.33, 0.21, 0.13)), 0.6),
		"steel": _mat(Color(0.62, 0.64, 0.68), 0.3, 0.8),
		"dark": _mat(Color(0.09, 0.09, 0.11), 0.7),
		"case": _mat(style.get("pack", Color(0.78, 0.47, 0.18)), 0.4, 0.4),
		"cyan": Build.glow(Color(0.3, 0.95, 1.0), 2.5),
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

## Changes the jacket and trousers of a finished hero.
func recolour(top: Color, pants: Color) -> void:
	for pair in [["jacket", top], ["jacket2", top.darkened(0.25)], ["pants", pants]]:
		var m := _mats.get(pair[0]) as ShaderMaterial
		if m:
			m.set_shader_parameter("albedo", pair[1])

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

func _update_pose(delta: float, h: Humanoid) -> void:
	var speed := h.speed
	var grounded := h.grounded
	var walk_w := clampf(speed / 2.2, 0.0, 1.0)
	var run_w := clampf((speed - 3.2) / 3.4, 0.0, 1.0)
	if grounded:
		if not _was_grounded and _last_air > 0.3:
			_land_t = 0.0
			_squash = clampf(_last_air * 1.2, 0.4, 1.0)
			_crest_v -= 6.0
			_pack_v -= 5.0
		var stride := lerpf(1.55, 3.3, run_w)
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

	if h.pose == "kneel":
		_pose_w = move_toward(_pose_w, 1.0, delta * 3.0)
	else:
		_pose_w = move_toward(_pose_w, 0.0, delta * 4.0)
	_sample("land", 0.0, _pose_w, _all)
	if h.pose == "stun":
		_premul(bone["spine"], Quaternion(Vector3.RIGHT, 0.4 + sin(_idle_t * 7.0) * 0.08))
	# Upper body: talking, aiming, swings and flinches
	_sample("talk", _loop("talk", h._talk_t), _talk_w, _upper)
	_sample("aim", 0.0, _aim_w, _arms)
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
	elif h._hurt_t > 0.0:
		lid = 0.55
	elif _aim_w > 0.5:
		lid = 0.22
	for n in ["lid_l", "lid_r"]:
		_premul(bone[n], Quaternion(Vector3.RIGHT, lid))

	for b in _all:
		skel.set_bone_pose_rotation(b, _rot[b])
		skel.set_bone_pose_position(b, _pos[b])

	# Mouth and squash-and-stretch
	if head_mesh and _talk_shape >= 0:
		var talk_v := absf(sin(h._talk_t * 9.0)) * 0.9 if h.talking else 0.0
		head_mesh.set_blend_shape_value(_talk_shape, talk_v)
		if _hurt_shape >= 0:
			head_mesh.set_blend_shape_value(_hurt_shape, 1.0 if h._hurt_t > 0.0 else 0.0)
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
	root.position = Vector3(0, 1.0, 0) - Basis(Vector3.RIGHT, spin) * Vector3(0, 1.0, 0)
	root.scale = Vector3(1.0 + 0.08 * sq - 0.03 * st, 1.0 - 0.12 * sq + 0.06 * st, 1.0 + 0.08 * sq - 0.03 * st)
