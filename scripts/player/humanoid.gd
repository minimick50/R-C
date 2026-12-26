class_name Humanoid
extends Node3D
## Somebody: walks, runs, jumps, aims, talks and swings. Folk come in a dozen kinds (see PersonRig). Style "hero" builds
## Jax's people instead (see HeroRig): blue, big-eyed and broad-grinned, with swept-back head fins.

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
var plants := true          # their feet follow the lie of the ground
var watching: Node3D        # whoever they have their eye on: eyes, head and shoulders turn that way
var _attack_t := -1.0
var _attack_kind := 0
var _air_t := 0.0
var _talk_t := 0.0
var _hurt_t := 0.0
var gliding := false
var hold: Node3D            # what the left hand reaches for while aiming
var sliding := false        # carving along on the boots
var slamming := false       # hammer overhead, coming down on it
var pose := ""              # "kneel", "stun", "down" (flat on his back) or "show" (look at this!) holds that pose
signal stepped(run: float)
var lean := 0.0             # sideways lean into turns, radians
var pitch_lean := 0.0       # forward or back lean from speeding up and braking
var backwards := false      # moving away from where he faces: the walk plays in reverse
var arm_kick := 0.0         # gun recoil through the arm, degrees
var flip_t := -1.0          # counts up through a mid-air somersault
var _rig: HeroRig
var look := {}              # the style they were built with
var face := Vector3(0, 1.86, 0.2)      # the middle of the face, standing still, before scaling
var tall := 2.25            # the top of the head, likewise

## Builds the figure. For the style keys see PersonRig; heroes also have crest, lashes, gauntlet and glow.
func build(style: Dictionary) -> void:
	look = style
	if style.get("hero", false):
		scale = Vector3.ONE * float(style.get("scale", 1.0))
		_rig = HeroRig.new()
		add_child(_rig)
		_rig.build(style, self)
		return
	scale = Vector3.ONE * float(style.get("scale", 1.0))
	_rig = PersonRig.new()
	add_child(_rig)
	_rig.build(style, self)
	if style.get("backpack", false):
		var pack := Build.box(torso, Vector3(0.32, 0.4, 0.17), Surf.make("canvas", Color(0.42, 0.36, 0.25)), Vector3(0, 0.4, -0.24))
		Build.box(pack, Vector3(0.34, 0.1, 0.19), Surf.make("leather", Color(0.32, 0.2, 0.12)), Vector3(0, 0.17, 0))
		Build.cyl(pack, 0.07, 0.38, Surf.make("cloth", Color(0.6, 0.35, 0.25)), Vector3(0, 0.27, 0), Vector3(0, 0, 90))

## Changes the colour of a hero's jacket and trousers.
func recolour(top: Color, pants: Color) -> void:
	look = look.duplicate()
	look["top"] = top
	look["pants"] = pants
	if _rig:
		_rig.recolour(top, pants)

## How fast this one strolls: short legs take shorter steps, and not all that many more of them.
func stroll() -> float:
	return 1.4 * sqrt((_rig as HeroRig).leg_length() * scale.y / 0.774) if _rig else 1.4

## Where others look to look this one in the eye.
func face_at() -> Vector3:
	return global_position + Vector3.UP * tall * scale.y * 0.86

func attack(kind := 0) -> void:
	_attack_t = 0.0
	_attack_kind = kind

func hurt() -> void:
	_hurt_t = 0.25

func set_boot_glow(on: bool, strength := 1.0) -> void:
	for g in boot_glow:
		g.visible = on
		g.scale = Vector3.ONE * (1.0 + strength * 0.4)

## A short cheer (arms up), for celebrations.
func cheer() -> void:
	if _rig:
		_rig.cheer()

## Heels in, at the end of a run.
func skid() -> void:
	if _rig:
		_rig.skid()

func _process(delta: float) -> void:
	if _rig == null:
		return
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
