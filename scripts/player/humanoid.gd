class_name Humanoid
extends Node3D
## A stylised figure built from primitives, animated procedurally (walk, run, jump, attack, aim, talk).
## Most people are human. Style "hero" builds Jax's people instead from the Blender model (see HeroRig):
## blue, big-eyed and broad-grinned, with swept-back head fins, in the Vega Courier red jacket.

var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var hand_r: Node3D
var hand_l: Node3D
var boot_glow: Array[MeshInstance3D] = []

var speed := 0.0            # horizontal speed in m/s
var grounded := true
var aiming := false
var aim_pitch := 0.0        # radians, positive = up
var talking := false
var _phase := 0.0
var _attack_t := -1.0
var _attack_kind := 0
var _air_t := 0.0
var _talk_t := 0.0
var _hurt_t := 0.0
var gliding := false
signal stepped(run: float)
var lean := 0.0             # sideways lean into turns, radians
var pitch_lean := 0.0       # forward or back lean from speeding up and braking
var backwards := false      # moving away from where he faces: the walk plays in reverse
var arm_kick := 0.0         # gun recoil through the arm, degrees
var flip_t := -1.0          # counts up through a mid-air somersault
var _rig: HeroRig

## Builds the figure. style keys: skin, hair, top, top2, pants, boots, hat, glow, scale, backpack, beard
func build(style: Dictionary) -> void:
	if style.get("hero", false):
		scale = Vector3.ONE * float(style.get("scale", 1.0))
		_rig = HeroRig.new()
		add_child(_rig)
		_rig.build(style, self)
		return
	var skin: Color = style.get("skin", Color(0.82, 0.62, 0.48))
	var hair_c: Color = style.get("hair", Color(0.18, 0.12, 0.08))
	var top: Color = style.get("top", Color(0.3, 0.5, 0.7))
	var top2: Color = style.get("top2", top.darkened(0.3))
	var pants: Color = style.get("pants", Color(0.22, 0.24, 0.3))
	var boots: Color = style.get("boots", Color(0.25, 0.2, 0.16))
	var s: float = style.get("scale", 1.0)
	scale = Vector3.ONE * s
	var m_skin := Build.mat(skin, 0.7)
	var m_top := Build.mat(top, 0.75)
	var m_top2 := Build.mat(top2, 0.7)
	var m_pants := Build.mat(pants, 0.85)
	var m_boots := Build.mat(boots, 0.6, 0.1)
	var m_dark := Build.mat(Color(0.08, 0.08, 0.1), 0.5)

	hips = Build.pivot(self, Vector3(0, 0.95, 0))
	# Legs
	for side in [-1, 1]:
		var leg := Build.pivot(hips, Vector3(0.13 * side, 0, 0))
		Build.capsule(leg, 0.11, 0.62, m_pants, Vector3(0, -0.3, 0))
		Build.capsule(leg, 0.1, 0.5, m_pants, Vector3(0, -0.6, 0))
		var boot := Build.box(leg, Vector3(0.22, 0.2, 0.34), m_boots, Vector3(0, -0.84, 0.05))
		Build.box(boot, Vector3(0.23, 0.06, 0.36), m_dark, Vector3(0, -0.09, 0))
		if style.get("glow", false):
			var g := Build.box(boot, Vector3(0.24, 0.035, 0.2), Build.glow(Color(0.3, 0.95, 1.0), 3.0), Vector3(0, -0.06, -0.08))
			boot_glow.append(g)
			Build.box(boot, Vector3(0.18, 0.12, 0.08), Build.mat(Color(0.75, 0.78, 0.8), 0.4, 0.6), Vector3(0, 0.0, -0.2))
		if side < 0:
			leg_l = leg
		else:
			leg_r = leg
	# Torso
	torso = Build.pivot(hips, Vector3(0, 0.05, 0))
	Build.box(torso, Vector3(0.36, 0.16, 0.22), m_pants, Vector3(0, 0.04, 0))
	Build.capsule(torso, 0.2, 0.62, m_top, Vector3(0, 0.36, 0)).scale = Vector3(1.15, 1, 0.75)
	Build.box(torso, Vector3(0.46, 0.08, 0.27), Build.mat(Color(0.2, 0.15, 0.1), 0.6), Vector3(0, 0.1, 0))  # belt
	Build.box(torso, Vector3(0.08, 0.07, 0.04), Build.mat(Color(0.8, 0.7, 0.3), 0.3, 0.8), Vector3(0, 0.1, 0.14))
	# Jacket panels / chest detail
	Build.box(torso, Vector3(0.14, 0.38, 0.05), m_top2, Vector3(-0.1, 0.4, 0.13))
	Build.box(torso, Vector3(0.14, 0.38, 0.05), m_top2, Vector3(0.1, 0.4, 0.13))
	Build.cyl(torso, 0.17, 0.1, m_top2, Vector3(0, 0.67, 0))  # collar
	if style.get("backpack", false):
		var pack := Build.box(torso, Vector3(0.36, 0.42, 0.16), Build.mat(Color(0.3, 0.32, 0.36), 0.5, 0.4), Vector3(0, 0.38, -0.2))
		Build.box(pack, Vector3(0.3, 0.08, 0.04), Build.glow(Color(0.3, 0.95, 1.0), 2.0), Vector3(0, 0.08, -0.085))
		Build.cyl(pack, 0.012, 0.5, m_dark, Vector3(0.12, 0.42, 0))
		Build.sphere(pack, 0.03, Build.glow(Color(1.0, 0.5, 0.2), 3.0), Vector3(0.12, 0.68, 0))
	# Head
	head = Build.pivot(torso, Vector3(0, 0.74, 0))
	Build.cyl(head, 0.06, 0.1, m_skin, Vector3(0, 0.02, 0))
	Build.sphere(head, 0.15, m_skin, Vector3(0, 0.17, 0), Vector3(0.95, 1.08, 1.0))
	Build.sphere(head, 0.035, m_skin, Vector3(0, 0.15, 0.145))  # nose
	for side in [-1, 1]:
		Build.sphere(head, 0.022, m_dark, Vector3(0.055 * side, 0.2, 0.13))
		Build.box(head, Vector3(0.06, 0.014, 0.02), Build.mat(hair_c), Vector3(0.055 * side, 0.245, 0.135), Vector3(0, 0, -8 * side))
		Build.sphere(head, 0.035, m_skin, Vector3(0.15 * side, 0.17, 0))
	var hair_m := Build.mat(hair_c, 0.9)
	match style.get("hair_style", "short"):
		"short":
			Build.sphere(head, 0.158, hair_m, Vector3(0, 0.22, -0.02), Vector3(1.0, 0.8, 1.02))
			Build.box(head, Vector3(0.24, 0.07, 0.12), hair_m, Vector3(0, 0.31, 0.06), Vector3(-15, 0, 0))
		"long":
			Build.sphere(head, 0.162, hair_m, Vector3(0, 0.21, -0.03), Vector3(1.02, 0.85, 1.05))
			Build.box(head, Vector3(0.3, 0.34, 0.1), hair_m, Vector3(0, 0.08, -0.12))
		"bun":
			Build.sphere(head, 0.158, hair_m, Vector3(0, 0.22, -0.02), Vector3(1.0, 0.8, 1.02))
			Build.sphere(head, 0.08, hair_m, Vector3(0, 0.32, -0.12))
		"bald":
			pass
	if style.get("beard", false):
		Build.sphere(head, 0.13, hair_m, Vector3(0, 0.1, 0.04), Vector3(1.0, 0.7, 0.9))
	if style.get("stubble", false):
		Build.sphere(head, 0.142, Build.mat(skin.darkened(0.25), 0.9), Vector3(0, 0.12, 0.025), Vector3(0.95, 0.55, 0.95))
	match style.get("hat", ""):
		"ranger":
			Build.cyl(head, 0.26, 0.03, Build.mat(Color(0.4, 0.35, 0.22)), Vector3(0, 0.29, 0))
			Build.cyl(head, 0.15, 0.13, Build.mat(Color(0.4, 0.35, 0.22)), Vector3(0, 0.36, 0), Vector3.ZERO, 0.13)
		"cap":
			Build.sphere(head, 0.16, Build.mat(top2), Vector3(0, 0.25, -0.01), Vector3(1.0, 0.6, 1.0))
			Build.box(head, Vector3(0.2, 0.02, 0.14), Build.mat(top2), Vector3(0, 0.27, 0.17))
		"helmet":
			var shell := Build.mat(style.get("helmet_color", Color(0.3, 0.32, 0.36)), 0.35, 0.6)
			Build.sphere(head, 0.19, shell, Vector3(0, 0.2, -0.01), Vector3(1.0, 1.05, 1.08))
			Build.box(head, Vector3(0.26, 0.07, 0.06), Build.glow(style.get("visor", Color(1.0, 0.5, 0.15)), 3.0), Vector3(0, 0.2, 0.17))
			Build.box(head, Vector3(0.05, 0.12, 0.2), shell, Vector3(0, 0.38, -0.02))
		"goggles":
			Build.torus(head, 0.14, 0.17, m_dark, Vector3(0, 0.27, 0), Vector3(-10, 0, 0))
			for side in [-1, 1]:
				Build.cyl(head, 0.045, 0.04, Build.glow(Color(1.0, 0.6, 0.2), 1.5), Vector3(0.06 * side, 0.3, 0.13), Vector3(80, 0, 0))
	# Arms
	for side in [-1, 1]:
		var arm := Build.pivot(torso, Vector3(0.27 * side, 0.6, 0))
		Build.sphere(arm, 0.1, m_top2, Vector3(0, 0, 0))
		Build.capsule(arm, 0.075, 0.36, m_top, Vector3(0, -0.16, 0))
		Build.capsule(arm, 0.065, 0.34, m_top, Vector3(0, -0.42, 0))
		var hand := Build.pivot(arm, Vector3(0, -0.6, 0))
		Build.sphere(hand, 0.065, Build.mat(style.get("gloves", skin), 0.7), Vector3.ZERO)
		if side < 0:
			arm_l = arm
			hand_l = hand
		else:
			arm_r = arm
			hand_r = hand
	if style.get("pauldrons", false):
		var plate := Build.mat(style.get("plate", top2), 0.4, 0.5)
		for arm in [arm_l, arm_r]:
			Build.sphere(arm, 0.15, plate, Vector3(0, 0.04, 0), Vector3(1.1, 0.7, 1.0))
		Build.box(torso, Vector3(0.44, 0.3, 0.3), plate, Vector3(0, 0.46, 0.02))
	if style.get("gauntlet", false):
		Build.cyl(arm_l, 0.085, 0.2, Build.mat(Color(0.7, 0.72, 0.75), 0.35, 0.7), Vector3(0, -0.48, 0))
		Build.box(arm_l, Vector3(0.06, 0.08, 0.03), Build.glow(Color(0.3, 0.95, 1.0)), Vector3(0, -0.48, 0.085))


## Jax's people. style keys: skin, belly, fin, top (jacket), top2 (collar/trim), pants, boots, gloves, pack,
## scale, glow (boot glow rings), backpack, gauntlet, crest ("swept" or "long"), lashes.
func attack(kind := 0) -> void:
	_attack_t = 0.0
	_attack_kind = kind

func hurt() -> void:
	_hurt_t = 0.25

func set_boot_glow(on: bool, strength := 1.0) -> void:
	for g in boot_glow:
		g.visible = on
		g.scale = Vector3.ONE * (1.0 + strength * 0.4)

## A short cheer (arms up), for celebrations. Only Jax's people have it.
func cheer() -> void:
	if _rig:
		_rig.cheer()

func _process(delta: float) -> void:
	if hips == null:
		return
	if _rig:
		_air_t = 0.0 if grounded else _air_t + delta
		if talking:
			_talk_t += delta
		if _attack_t >= 0.0:
			_attack_t += delta
			if _attack_t > HeroRig.SWING_TIME:
				_attack_t = -1.0
		if _hurt_t > 0.0:
			_hurt_t -= delta
		_rig.update(delta, self)
		return
	var run: float = clamp(speed / 7.0, 0.0, 1.6)
	if grounded:
		_air_t = 0.0
		_phase += delta * (3.0 + speed * 1.45)
	else:
		_air_t += delta
	var swing: float = sin(_phase) * 0.75 * clamp(run, 0.0, 1.0) + sin(_phase) * 0.25 * max(0.0, run - 1.0)
	var lean := 0.12 * run
	if grounded:
		leg_l.rotation.x = swing
		leg_r.rotation.x = -swing
		hips.position.y = 0.95 + abs(cos(_phase)) * 0.05 * run - 0.03 * run
		arm_l.rotation.x = -swing * 0.8
		arm_r.rotation.x = swing * 0.8
		arm_l.rotation.z = -0.08
		arm_r.rotation.z = 0.08
	else:
		var tuck: float = clamp(_air_t * 4.0, 0.0, 1.0)
		leg_l.rotation.x = lerp(leg_l.rotation.x, -0.7 * tuck, 0.2)
		leg_r.rotation.x = lerp(leg_r.rotation.x, 0.3 * tuck, 0.2)
		arm_l.rotation.x = lerp(arm_l.rotation.x, -0.5, 0.15)
		arm_r.rotation.x = lerp(arm_r.rotation.x, -0.5, 0.15)
		arm_l.rotation.z = lerp(arm_l.rotation.z, -0.6, 0.15)
		arm_r.rotation.z = lerp(arm_r.rotation.z, 0.6, 0.15)
		hips.position.y = 0.95
	torso.rotation.x = lean
	torso.rotation.y = sin(_phase) * 0.08 * run
	# Idle breathing
	if speed < 0.2 and grounded:
		var t := Time.get_ticks_msec() * 0.001
		torso.rotation.x = sin(t * 1.6) * 0.02
		arm_l.rotation.z = -0.08 - sin(t * 1.6) * 0.02
		arm_r.rotation.z = 0.08 + sin(t * 1.6) * 0.02
	# Aiming: right arm points forward along aim pitch
	if aiming:
		arm_r.rotation.x = -PI * 0.5 - aim_pitch
		arm_r.rotation.z = 0.0
		arm_l.rotation.x = -PI * 0.42 - aim_pitch
		arm_l.rotation.z = 0.35
		torso.rotation.y = 0.0
		head.rotation.x = -aim_pitch * 0.6
	else:
		head.rotation.x = 0.0
	# Talking: hand gestures and head nods
	if talking:
		_talk_t += delta
		arm_r.rotation.x = -0.4 + sin(_talk_t * 3.0) * 0.25
		arm_r.rotation.z = 0.3
		head.rotation.x = sin(_talk_t * 5.0) * 0.06
	# Melee swing overrides the right arm
	if _attack_t >= 0.0:
		_attack_t += delta
		var d := 0.3
		var k: float = clamp(_attack_t / d, 0.0, 1.0)
		var wind: float = sin(k * PI)
		match _attack_kind:
			0:
				arm_r.rotation.x = lerp(-2.4, 0.4, k)
				arm_r.rotation.z = 0.2
				torso.rotation.y = lerp(0.5, -0.5, k)
			1:
				arm_r.rotation.x = -1.4
				arm_r.rotation.z = lerp(1.4, -0.6, k)
				torso.rotation.y = lerp(-0.6, 0.7, k)
			2:
				arm_r.rotation.x = lerp(-3.0, 0.2, k)
				arm_l.rotation.x = lerp(-3.0, 0.2, k)
				torso.rotation.x = lerp(-0.2, 0.5, k)
				hips.position.y -= wind * 0.15
		if _attack_t > d:
			_attack_t = -1.0
	if _hurt_t > 0.0:
		_hurt_t -= delta
		torso.rotation.x -= _hurt_t * 1.2
