class_name WardenHall
extends RefCounted
## The walls of the Warden's hall on Tessaly: a ring of carved arches and star charts under one band and one cornice. The arches stand open to
## the glacier, and in the ice behind them is what the Builders put away: beasts, a guard, a maker, and a second Warden, asleep.

const RING := 18.2
const ROOM := 20.5                # how far back the things in the ice stand
## By bay, counted round from the door: what it is, how large, turned and tipped how, and where its middle goes
const KEPT := {
	1: ["enemy_golem", 1.35, Vector3(0, 180, 0), Vector3(0, 1.0, 0)],
	3: ["outlands/woolly", 2.3, Vector3(-6, 68, 0), Vector3(0, 1.7, 0)],
	5: ["outlands/giant_shell", 0.74, Vector3(12, 30, 18), Vector3(-0.2, 3.4, -0.4)],
	7: ["outlands/maker_statue", 1.15, Vector3(0, 0, 0), Vector3(0, 1.2, -0.5)],
	9: ["ruins/colossus_head", 1.1, Vector3(-8, 0, 9), Vector3(0, 2.6, -0.6)],
	11: ["enemy_rimeback", 1.45, Vector3(14, -66, 0), Vector3(0, 2.2, 0)],
	13: ["outlands/sky_whale", 0.17, Vector3(72, 0, 16), Vector3(0, 5.2, -0.2)],
	15: ["boss_warden", 1.45, Vector3(0, 0, 0), Vector3(0, 5.0, -1.2)],
}

static func build(w: Node3D, mid: Vector3, stone: Material) -> void:
	var tint := {"glyph_stone": Color(0.36, 0.42, 0.56), "glow_rune": Color(0.45, 0.82, 1.0)}
	var arches := []
	var panels := []
	var ice := _ice()
	for i in 16:
		if i % 8 == 0:
			continue
		var a := i * TAU / 16.0
		var out := Vector3(sin(a), 0, cos(a))
		# The pieces look inwards
		var here := Transform3D(Basis(Vector3.UP, a + PI), mid + out * RING)
		var solid := StaticBody3D.new()
		w.add_child(solid)
		solid.global_transform = here
		Build.collider_box(solid, Vector3(7.4, 16, 1.2), Vector3(0, 8.0, -0.1))
		(arches if i % 2 == 1 else panels).append(here * Transform3D(Basis.from_scale(Vector3(1.03, 1.0, 1.0)), Vector3.ZERO))
		if i % 2 == 0:
			continue
		var sheet := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(5.2, 8.9)
		sheet.mesh = quad
		sheet.material_override = ice
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(sheet)
		sheet.global_transform = here * Transform3D(Basis.IDENTITY, Vector3(0, 5.4, -0.12))
		_keep(w, KEPT[i], Transform3D(here.basis, mid + out * ROOM))
	Models.many(w, "ruins/vault_arch", arches, tint)
	Models.many(w, "ruins/vault_panel", panels, tint)
	# Short passages from the ring to its two doors, so that nobody sees round the back of it
	for side in [-1.0, 1.0]:
		Build.solid_box(w, Vector3(0.9, 16, 3.4), stone, mid + Vector3(3.95 * side, 8.0, 18.9))
		Build.solid_box(w, Vector3(0.9, 16, 1.9), stone, mid + Vector3(4.0 * side, 8.0, -18.3))
	# A thread of light on the cornice
	var glyph := Build.glow(Color(0.5, 0.85, 1.0), 2.6)
	Build.torus(w, 17.36, 17.48, glyph, mid + Vector3(0, 13.72, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_heavens(w, mid + Vector3(0, 12.6, 0))
	StarFloor.arena(w, mid, 17.3, Build.mat(Color(0.33, 0.4, 0.52), 0.42, 0.1, 0.0, "slabs"), Build.mat(Color(0.12, 0.15, 0.24), 0.35, 0.2, 0.0, "slate"),
		Glacier.m_gold(), Color(0.5, 0.88, 1.0), {"motif": "flake", "salt": 88, "worn": 0.02})
	# Cold fires between the columns
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		var p := mid + Vector3(sin(a), 0, cos(a)) * 15.9
		Structures.stand(w, "ruins/brazier", p, Vector3(1.1, 1.5, 1.1), 0.52,
			{"glyph_stone": Color(0.4, 0.46, 0.6), "glow_melt": Color(0.4, 0.85, 1.0)}, rad_to_deg(a) + 180.0)
		Fire.put(w, p + Vector3(0, 2.1, 0), 1.8, 1.0, "cold")

static func _ice() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/oldice.gdshader")
	m.set_shader_parameter("grain", preload("res://assets/textures/ice.png"))
	m.set_shader_parameter("height", 8.9)
	return m

static func _keep(w: Node3D, what: Array, at: Transform3D) -> void:
	var it := Models.make(what[0])
	w.add_child(it)
	it.global_transform = at * Transform3D(Basis.from_euler(what[2] * PI / 180.0) * Basis.from_scale(Vector3.ONE * float(what[1])), what[3])
	var dim := Build.mat(Color(0.05, 0.1, 0.16), 0.9)
	for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		m.material_override = dim
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The sky as the Builders had it: a lamp for the sun, and rings with worlds on them that have gone round ever since.
static func _heavens(w: Node3D, at: Vector3) -> void:
	var gold := Glacier.m_gold()
	Build.cyl(w, 0.07, 3.4, gold, at + Vector3(0, 1.7, 0), Vector3.ZERO, 0.07, 8)
	Build.sphere(w, 0.62, Build.glow(Color(0.8, 0.95, 1.0), 4.0), at, Vector3.ONE, 18)
	Build.torus(w, 0.78, 0.9, gold, at)
	for k in 4:
		var r: float = [2.2, 3.5, 5.0, 6.6][k]
		var ring := Build.pivot(w, at, [Vector3(14, 0, 6), Vector3(-9, 40, 11), Vector3(6, 80, -13), Vector3(-5, 10, 7)][k])
		Turning.on(ring, Vector3.UP, [0.3, -0.2, 0.13, -0.08][k])
		Build.torus(ring, r - 0.06, r + 0.06, gold, Vector3.ZERO)
		for j in 2 + k:
			var a := j * TAU / (2 + k) + k
			var q := Vector3(sin(a), 0, cos(a)) * r
			var tint: Color = [Color(0.5, 0.85, 1.0), Color(0.72, 0.55, 1.0), Color(1.0, 0.75, 0.45), Color(0.5, 0.95, 0.75)][(j + k) % 4]
			Build.sphere(ring, 0.2 + 0.07 * ((j * 3 + k) % 4), Build.glow(tint, 1.7), q, Vector3.ONE, 12)
			Build.torus(ring, 0.42, 0.47, gold, q, Vector3(25, 0, 10))
	Build.light(w, at + Vector3(0, -1.0, 0), Color(0.7, 0.9, 1.0), 1.3, 22.0)
