class_name Gear
extends RefCounted
## Jax's weapons, modelled in Blender (tools/blender/guns.py). Each model's muzzle is a child node named "Muzzle"; barrels point along +Z.

const INFO := {
	"blaster": {"name": "Courier Blaster", "color": Color(1.0, 0.6, 0.2)},
	"crossbow": {"name": "Thornbow Crossbow", "color": Color(0.5, 1.0, 0.4)},
	"phaser": {"name": "Varn Phaser", "color": Color(0.4, 0.8, 1.0)},
	"scattergun": {"name": "Breaker Scattergun", "color": Color(1.0, 0.35, 0.55)},
	"arc": {"name": "Arc Caster", "color": Color(0.75, 0.6, 1.0)},
	"seeker": {"name": "Seeker Swarm", "color": Color(0.3, 1.0, 0.8)},
	"frost": {"name": "Frost Lance", "color": Color(0.55, 0.88, 1.0)},
	"prism": {"name": "Prism Cannon", "color": Color(1.0, 0.78, 0.95)},
	"grav": {"name": "Grav Sling", "color": Color(0.72, 0.55, 1.0)},
	"disc": {"name": "Ricochet Disc", "color": Color(0.5, 1.0, 0.85)},
	"wrench": {"name": "Impact Wrench", "color": Color(1.0, 0.85, 0.3)},
}

const HOLD := {
	"blaster": Vector3(0, -0.05, 0.26), "crossbow": Vector3(0, -0.02, 0.27), "phaser": Vector3(0, -0.045, 0.16),
	"scattergun": Vector3(0, -0.075, 0.385), "arc": Vector3(0, -0.01, 0.31),
	"seeker": Vector3(0, -0.01, 0.26), "frost": Vector3(0, -0.02, 0.27), "prism": Vector3(0, -0.005, 0.25), "grav": Vector3(0, -0.015, 0.22),
	"krell": Vector3(0, -0.005, 0.36), "commander": Vector3(0, -0.05, 0.42),
}

static func _gun(id: String, muzzle: Vector3, palette := {}) -> Node3D:
	var n := Models.make("gun_" + id, palette)
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = muzzle
	n.add_child(m)
	# Where the other hand goes when he aims, and it follows the gun's kick
	if HOLD.has(id):
		var h := Node3D.new()
		h.name = "Hold"
		h.position = HOLD[id]
		n.add_child(h)
	n.scale = Vector3.ONE * 1.28      # big gadgets for big gloves
	return n

static func blaster() -> Node3D:
	return _gun("blaster", Vector3(0, 0.055, 0.53))

## What Krell Consolidated hands to its soldiers, and the one it keeps for a commander.
static func krell(paint: Color) -> Node3D:
	return _gun("krell", Vector3(0, 0.052, 0.66), {"paint_krell": paint})

static func commander() -> Node3D:
	return _gun("commander", Vector3(0, 0.078, 0.86))

static func crossbow() -> Node3D:
	return _gun("crossbow", Vector3(0, 0.09, 0.67))

static func phaser() -> Node3D:
	return _gun("phaser", Vector3(0, 0.04, 0.56))

static func scattergun() -> Node3D:
	return _gun("scattergun", Vector3(0, 0.06, 0.63))

static func arc_caster() -> Node3D:
	return _gun("arc", Vector3(0, 0.05, 0.6))

static func frost_lance() -> Node3D:
	return _gun("frost", Vector3(0, 0.06, 0.62))

static func prism_cannon() -> Node3D:
	return _gun("prism", Vector3(0, 0.08, 0.64))

static func grav_sling() -> Node3D:
	return _gun("grav", Vector3(0, 0.08, 0.65))

static func ricochet_disc() -> Node3D:
	return _gun("disc", Vector3(0, 0.16, 0.5))

static func seeker_pod() -> Node3D:
	return _gun("seeker", Vector3(0, 0.11, 0.55))

static func wrench() -> Node3D:
	return Models.make("gun_wrench")
