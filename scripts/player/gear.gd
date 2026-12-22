class_name Gear
extends RefCounted
## Models for Jax's weapons. Each model's muzzle is a child node named "Muzzle"; barrels point along +Z.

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

static func blaster() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.85, 0.45, 0.15), 0.4, 0.3)
	var metal := Build.mat(Color(0.3, 0.32, 0.35), 0.3, 0.8)
	Build.box(n, Vector3(0.09, 0.13, 0.34), body, Vector3(0, 0.02, 0.12))
	Build.cyl(n, 0.035, 0.24, metal, Vector3(0, 0.05, 0.38), Vector3(90, 0, 0))
	Build.torus(n, 0.03, 0.055, Build.glow(Color(1.0, 0.6, 0.2), 2.0), Vector3(0, 0.05, 0.28), Vector3(90, 0, 0))
	Build.box(n, Vector3(0.07, 0.16, 0.08), metal, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	Build.box(n, Vector3(0.05, 0.05, 0.14), Build.glow(Color(1.0, 0.7, 0.3), 1.5), Vector3(0, 0.1, 0.12))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.05, 0.52)
	n.add_child(m)
	return n

static func crossbow() -> Node3D:
	var n := Node3D.new()
	var wood := Build.mat(Color(0.4, 0.27, 0.15), 0.7)
	var metal := Build.mat(Color(0.35, 0.4, 0.35), 0.35, 0.7)
	Build.box(n, Vector3(0.08, 0.1, 0.6), wood, Vector3(0, 0.02, 0.18))
	Build.box(n, Vector3(0.7, 0.04, 0.06), metal, Vector3(0, 0.05, 0.42), Vector3(0, 0, 0))
	for side in [-1, 1]:
		Build.box(n, Vector3(0.04, 0.04, 0.2), metal, Vector3(0.36 * side, 0.05, 0.36), Vector3(0, 25 * side, 0))
	Build.cyl(n, 0.008, 0.62, Build.glow(Color(0.5, 1.0, 0.4), 2.5), Vector3(0, 0.07, 0.3), Vector3(0, 0, 90))
	Build.cyl(n, 0.012, 0.5, Build.mat(Color(0.8, 0.8, 0.75), 0.4, 0.5), Vector3(0, 0.09, 0.3), Vector3(90, 0, 0))
	Build.box(n, Vector3(0.06, 0.14, 0.08), wood, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.09, 0.6)
	n.add_child(m)
	return n

static func phaser() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.85, 0.88, 0.92), 0.25, 0.5)
	var dark := Build.mat(Color(0.15, 0.18, 0.25), 0.4, 0.4)
	Build.capsule(n, 0.07, 0.42, body, Vector3(0, 0.04, 0.16), Vector3(90, 0, 0))
	Build.cyl(n, 0.05, 0.2, dark, Vector3(0, 0.04, 0.42), Vector3(90, 0, 0), 0.03)
	for i in 3:
		Build.torus(n, 0.065, 0.085, Build.glow(Color(0.4, 0.8, 1.0), 2.5), Vector3(0, 0.04, 0.06 + i * 0.1), Vector3(90, 0, 0))
	Build.box(n, Vector3(0.06, 0.15, 0.07), dark, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.04, 0.54)
	n.add_child(m)
	return n

static func scattergun() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.22, 0.23, 0.27), 0.35, 0.7)
	var paint := Build.mat(Color(0.85, 0.2, 0.4), 0.4, 0.3)
	Build.box(n, Vector3(0.12, 0.14, 0.4), paint, Vector3(0, 0.03, 0.14))
	for side in [-1, 1]:
		Build.cyl(n, 0.035, 0.32, body, Vector3(0.035 * side, 0.06, 0.44), Vector3(90, 0, 0))
	Build.box(n, Vector3(0.1, 0.06, 0.18), body, Vector3(0, -0.04, 0.34))
	Build.box(n, Vector3(0.13, 0.03, 0.2), Build.glow(Color(1.0, 0.35, 0.55), 2.5), Vector3(0, 0.11, 0.12))
	Build.box(n, Vector3(0.08, 0.16, 0.08), body, Vector3(0, -0.09, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.06, 0.62)
	n.add_child(m)
	return n

static func arc_caster() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.88, 0.9, 0.95), 0.35, 0.4)
	var dark := Build.mat(Color(0.2, 0.2, 0.25), 0.4, 0.7)
	var coil := Build.glow(Color(0.75, 0.6, 1.0), 3.5)
	Build.box(n, Vector3(0.1, 0.13, 0.3), body, Vector3(0, 0.03, 0.1))
	Build.cyl(n, 0.03, 0.3, dark, Vector3(0, 0.05, 0.36), Vector3(90, 0, 0))
	for k in 3:
		Build.torus(n, 0.04, 0.065, coil, Vector3(0, 0.05, 0.28 + k * 0.08), Vector3(90, 0, 0))
	for side in [-1, 1]:
		Build.box(n, Vector3(0.02, 0.1, 0.16), dark, Vector3(0.05 * side, 0.08, 0.5), Vector3(0, 0, 18 * side))
	Build.sphere(n, 0.035, coil, Vector3(0, 0.05, 0.54))
	Build.box(n, Vector3(0.08, 0.16, 0.08), dark, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.05, 0.58)
	n.add_child(m)
	return n

static func frost_lance() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.85, 0.9, 0.95), 0.3, 0.5)
	var dark := Build.mat(Color(0.18, 0.2, 0.26), 0.4, 0.7)
	var ice := Build.glow(Color(0.55, 0.88, 1.0), 3.0)
	Build.box(n, Vector3(0.1, 0.12, 0.3), dark, Vector3(0, 0.02, 0.1))
	Build.cyl(n, 0.07, 0.3, body, Vector3(0, 0.06, 0.32), Vector3(90, 0, 0))
	Build.cyl(n, 0.09, 0.14, Build.mat(Color(0.3, 0.55, 0.85), 0.3, 0.4), Vector3(0, 0.12, 0.1), Vector3(0, 0, 90))
	for k in 3:
		Build.torus(n, 0.06, 0.085, ice, Vector3(0, 0.06, 0.24 + k * 0.08), Vector3(90, 0, 0))
	Build.cyl(n, 0.035, 0.12, ice, Vector3(0, 0.06, 0.53), Vector3(90, 0, 0), 0.0)
	Build.box(n, Vector3(0.07, 0.16, 0.08), dark, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.06, 0.6)
	n.add_child(m)
	return n

static func prism_cannon() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.94, 0.93, 0.9), 0.3, 0.45)
	var dark := Build.mat(Color(0.2, 0.18, 0.26), 0.4, 0.7)
	var trim := Build.mat(Color(0.85, 0.62, 0.25), 0.3, 0.8)
	var glass := Build.glow(Color(1.0, 0.78, 0.95), 3.5)
	Build.box(n, Vector3(0.12, 0.14, 0.34), dark, Vector3(0, 0.02, 0.1))
	Build.box(n, Vector3(0.18, 0.16, 0.3), body, Vector3(0, 0.08, 0.28))
	for side in [-1, 1]:
		Build.box(n, Vector3(0.03, 0.2, 0.36), trim, Vector3(0.1 * side, 0.08, 0.3))
	Build.cyl(n, 0.075, 0.22, glass, Vector3(0, 0.08, 0.5), Vector3(90, 0, 0), -1.0, 3)
	var core := Build.sphere(n, 0.05, Build.glow(Color(1, 1, 1), 5.0), Vector3(0, 0.08, 0.5))
	core.name = "Core"
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.box(n, Vector3(0.07, 0.16, 0.08), dark, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.08, 0.64)
	n.add_child(m)
	return n

static func grav_sling() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.32, 0.26, 0.22), 0.4, 0.7)
	var brass := Build.mat(Color(0.82, 0.6, 0.3), 0.3, 0.85)
	var dark := Build.mat(Color(0.14, 0.13, 0.16), 0.5, 0.6)
	var glow := Build.glow(Color(0.72, 0.55, 1.0), 3.5)
	Build.box(n, Vector3(0.12, 0.14, 0.3), dark, Vector3(0, 0.02, 0.1))
	Build.cyl(n, 0.09, 0.34, body, Vector3(0, 0.08, 0.3), Vector3(90, 0, 0), -1.0, 10)
	for k in 3:
		Build.torus(n, 0.1, 0.13, brass, Vector3(0, 0.08, 0.2 + k * 0.11), Vector3(90, 0, 0))
	for side in [-1, 1]:
		Build.box(n, Vector3(0.03, 0.05, 0.22), brass, Vector3(0.12 * side, 0.08, 0.52), Vector3(0, -12 * side, 0))
	var core := Build.sphere(n, 0.065, glow, Vector3(0, 0.08, 0.56))
	core.name = "Core"
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.box(n, Vector3(0.07, 0.16, 0.08), dark, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.08, 0.64)
	n.add_child(m)
	return n

## The Ricochet Disc launcher: a Wayfarer wrist-cradle holding one starglass blade ("Blade").
static func ricochet_disc() -> Node3D:
	var n := Node3D.new()
	var leather := Build.mat(Color(0.36, 0.24, 0.18), 0.85)
	var brass := Build.mat(Color(0.82, 0.6, 0.3), 0.3, 0.85)
	var dark := Build.mat(Color(0.14, 0.13, 0.16), 0.5, 0.6)
	Build.box(n, Vector3(0.12, 0.12, 0.26), leather, Vector3(0, 0.0, 0.08))
	Build.box(n, Vector3(0.04, 0.22, 0.3), brass, Vector3(0, 0.12, 0.24))
	var blade := Node3D.new()
	blade.name = "Blade"
	n.add_child(blade)
	blade.position = Vector3(0, 0.16, 0.34)
	Build.cyl(blade, 0.17, 0.03, Build.glow(Color(0.55, 0.95, 0.85, 0.9), 2.2), Vector3.ZERO, Vector3(0, 0, 90), -1.0, 14)
	Build.torus(blade, 0.15, 0.19, brass, Vector3.ZERO, Vector3(0, 0, 90))
	Build.box(n, Vector3(0.07, 0.16, 0.08), dark, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.16, 0.5)
	n.add_child(m)
	return n

static func seeker_pod() -> Node3D:
	var n := Node3D.new()
	var body := Build.mat(Color(0.22, 0.42, 0.4), 0.45, 0.5)
	var dark := Build.mat(Color(0.16, 0.17, 0.2), 0.4, 0.7)
	var tip := Build.glow(Color(0.3, 1.0, 0.8), 3.5)
	Build.box(n, Vector3(0.11, 0.12, 0.22), dark, Vector3(0, 0.0, 0.05))
	Build.box(n, Vector3(0.22, 0.2, 0.34), body, Vector3(0, 0.1, 0.32))
	for ix in [-1, 1]:
		for iy in [-1, 1]:
			Build.cyl(n, 0.035, 0.06, dark, Vector3(0.05 * ix, 0.1 + 0.05 * iy, 0.5), Vector3(90, 0, 0))
			Build.sphere(n, 0.022, tip, Vector3(0.05 * ix, 0.1 + 0.05 * iy, 0.52))
	Build.box(n, Vector3(0.05, 0.05, 0.1), Build.glow(Color(1.0, 0.4, 0.3), 2.0), Vector3(0, 0.22, 0.2))
	Build.box(n, Vector3(0.08, 0.16, 0.08), dark, Vector3(0, -0.08, 0.0), Vector3(-15, 0, 0))
	var m := Node3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.1, 0.55)
	n.add_child(m)
	return n

static func wrench() -> Node3D:
	var n := Node3D.new()
	var metal := Build.mat(Color(0.55, 0.57, 0.6), 0.3, 0.85)
	var grip := Build.mat(Color(0.15, 0.15, 0.17), 0.8)
	Build.cyl(n, 0.03, 0.3, grip, Vector3(0, 0, 0))
	Build.cyl(n, 0.035, 0.5, metal, Vector3(0, 0.4, 0))
	var head := Build.box(n, Vector3(0.24, 0.18, 0.12), Build.mat(Color(0.95, 0.7, 0.2), 0.35, 0.5), Vector3(0, 0.7, 0))
	Build.box(head, Vector3(0.08, 0.2, 0.13), metal, Vector3(0.14, 0.05, 0))
	Build.cyl(head, 0.05, 0.13, Build.glow(Color(1.0, 0.85, 0.3), 3.0), Vector3(-0.04, 0, 0), Vector3(90, 0, 0))
	return n
