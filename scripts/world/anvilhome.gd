class_name Anvilhome
extends RefCounted
## Anvilhome, the salvagers' town on Kaldra: the great anvil with the Builder cog turning over it, stones that never came down
## again when the gravity went wrong, an open-air smithy, brick lanes to the doors, and scrap that somebody has a use for.
## Places are metres from the anvil.

const LANES := [
	[Vector2(-6.4, -5.6), Vector2(-11.6, -10.1), 1.9], [Vector2(7.4, -4.4), Vector2(12.3, -7.3), 1.9],
	[Vector2(-7.8, 3.6), Vector2(-17.1, 7.8), 1.9], [Vector2(6.1, 6.1), Vector2(12.5, 12.5), 1.6],
	[Vector2(-0.8, 8.6), Vector2(-1.6, 17.1), 1.6],
	[Vector2(8.6, 1.0), Vector2(19.1, 2.4), 1.6], [Vector2(0, -8.6), Vector2(0, -15.6), 2.4],
	[Vector2(-5.4, 6.8), Vector2(-14.6, 16.6), 2.6], [Vector2(-14.6, 16.6), Vector2(-32, 20.4), 2.6],
	[Vector2(-8.4, -2.2), Vector2(-24.6, -6.2), 2.2],
	[Vector2(-24.6, -6.2), Vector2(-29.0, -18.8), 2.2], [Vector2(4.4, -7.4), Vector2(9.2, -16.0), 2.2],
	[Vector2(9.2, -16.0), Vector2(19.0, -20.8), 2.2], [Vector2(8.6, -1.4), Vector2(28.0, -5.8), 2.4],
	[Vector2(-0.4, 17.8), Vector2(4.6, 22.6), 1.4], [Vector2(-3.0, 17.8), Vector2(-8.6, 22.4), 1.4],
]

static func bare(p: Vector2) -> float:
	var best := Foundry.path_distance(p)
	var q := p - Foundry.TOWN
	if q.length() > 46.0:
		return best
	best = minf(best, maxf(0.0, q.length() - 9.4))
	for l in LANES:
		var ab: Vector2 = l[1] - l[0]
		best = minf(best, maxf(0.0, q.distance_to(l[0] + ab * clampf((q - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - float(l[2]) * 0.5))
	return best

static func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Foundry.point(Foundry.TOWN.x + x, Foundry.TOWN.y + z, lift)

static func _thing(w: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, block := Vector3.ZERO, palette := {}) -> Node3D:
	if Foundry.path_distance(Foundry.TOWN + Vector2(x, z)) < 2.2:
		return null
	if block == Vector3.ZERO:
		return Models.place(w, id, _at(x, z), yaw, s, palette)
	return Structures.stand(w, id, _at(x, z), block, s, palette, yaw)

## The great anvil, in the middle of everything.
static func anvil(w: Node3D) -> void:
	var b := StaticBody3D.new()
	w.add_child(b)
	b.global_position = _at(0, 0)
	b.rotation_degrees.y = 24.0
	var m := Models.place(b, "outlands/great_anvil", Vector3.ZERO, 0.0, 1.0,
		{"glyph_stone": Color(0.5, 0.42, 0.38), "copper_dome": Color(0.7, 0.42, 0.26), "iron_cast": Color(0.25, 0.24, 0.27),
		"glow_warm": Color(1.0, 0.66, 0.3), "glow_warm:energy": 3.0})
	Turning.on(m.find_child("cog", true, false) as Node3D, Vector3.BACK, 0.22)
	Build.collider_cyl(b, 3.1, 1.15, Vector3(0, 0.57, 0))
	Build.collider_box(b, Vector3(5.0, 3.6, 2.9), Vector3(0, 2.6, 0))
	Build.collider_box(b, Vector3(8.8, 0.8, 2.3), Vector3(0.4, 4.6, 0))
	Build.collider_box(b, Vector3(6.6, 6.6, 0.9), Vector3(0, 9.0, 0))
	Build.light(b, Vector3(0, 9.2, 2.2), Color(1.0, 0.7, 0.35), 2.4, 18.0)
	Build.light(b, Vector3(0, 9.2, -2.2), Color(1.0, 0.7, 0.35), 2.4, 18.0)
	Build.label(b, "ANVILHOME", Vector3(0, 14.6, 0), Color(1.0, 0.85, 0.6), 64)
	# Pieces of the ring, still going round it at the height they were at when they were let go of
	for ring in [[6.6, 6.4, 0.13, 7, 0.24], [8.4, 9.6, -0.09, 6, 0.34]]:
		var turn := Node3D.new()
		b.add_child(turn)
		turn.position.y = ring[1]
		for k in int(ring[3]):
			var a := k * TAU / float(ring[3])
			var s: float = float(ring[4]) * (0.75 + 0.5 * absf(sin(k * 2.3)))
			var st := Models.place(turn, "outlands/ring_block", Vector3(sin(a) * float(ring[0]), sin(k * 1.9) * 0.7,
				cos(a) * float(ring[0])), rad_to_deg(a), s, {"glyph_stone": Color(0.52, 0.44, 0.4), "glow_cool": Color(0.72, 0.55, 1.0)})
			st.rotation_degrees.x = 24.0 * sin(k * 3.1)
			st.rotation_degrees.z = 30.0 * cos(k * 2.7)
		Turning.on(turn, Vector3.UP, ring[2])

static func dress(w: Node3D) -> void:
	_ground(w)
	anvil(w)
	_smithy(w)
	for g in [["dress/cart", -9.8, -17.0, 120.0, 1.15, Vector3(1.8, 1.3, 3.0)],
		["dress/cart", 11.4, 21.4, 60.0, 1.15, Vector3(1.8, 1.3, 3.0)], ["dress/hover_truck", 24.6, -11.8, 300.0, 1.2,
		Vector3(2.4, 1.8, 3.3)], ["props/prop_stall", 11.0, 4.6, 250.0, 1.05, Vector3(3.8, 2.6, 1.8)],
		["props/prop_stall", -10.6, 1.6, 94.0, 1.05, Vector3(3.8, 2.6, 1.8)],
		["props/prop_stall", 5.6, 10.6, 205.0, 1.05, Vector3(3.8, 2.6, 1.8)],
		["dress/well", -11.4, 11.4, 0.0, 1.1, Vector3(2.0, 2.2, 2.0)], ["dress/pots", -15.0, 4.0, 40.0, 1.1, Vector3.ZERO],
		["dress/pots", 9.0, 17.4, 200.0, 1.1, Vector3.ZERO], ["dress/cable_reel", 21.8, -15.4, 20.0, 1.1, Vector3(1.4, 1.4, 1.4)],
		["dress/pipe_stack", 12.6, -21.0, 70.0, 1.0, Vector3(2.4, 1.4, 3.4)],
		["dress/generator", 14.2, -15.6, 330.0, 1.2, Vector3(2.0, 1.4, 1.2)],
		["dress/log_pile", -27.4, 14.4, 20.0, 1.0, Vector3(2.2, 1.2, 1.5)],
		["props/prop_barrel", -16.4, 14.0, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", -21.4, 15.0, 40.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", -9.4, -13.8, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_crate_wood", -21.8, -7.8, 30.0, 0.9, Vector3(1.2, 1.1, 1.2)],
		["props/prop_crate_wood", 20.8, -3.0, 60.0, 0.9, Vector3(1.2, 1.1, 1.2)],
		["props/prop_crate", 15.4, 8.4, 20.0, 0.85, Vector3(1.2, 1.1, 1.2)],
		["dress/terminal", 6.8, -10.4, 200.0, 1.0, Vector3(0.7, 1.4, 0.7)],
		["dress/vending", -13.4, 12.6, 140.0, 1.0, Vector3(1.2, 2.0, 1.0)], ["dress/flag_line", 8.4, 14.0, 40.0, 1.1, Vector3.ZERO],
		["dress/flag_line", -19.4, -1.0, 80.0, 1.1, Vector3.ZERO]]:
		_thing(w, g[0], g[1], g[2], g[3], g[4], g[5])
	for k in 6:
		var a := deg_to_rad(12.0 + k * 60.0)
		_thing(w, "dress/planter", sin(a) * 9.9, cos(a) * 9.9, rad_to_deg(a), 0.95, Vector3(2.0, 0.8, 0.9))
	# Lamps strung from the top of the cog to the roofs, so that everybody can find their way home
	for r in [[-16.0, -14.0, 7.6], [17.0, -10.0, 7.0], [-22.0, 10.0, 6.6], [16.0, 16.0, 6.0], [-2.0, 22.0, 6.0], [24.0, 3.0, 6.0], [0.0, -20.0, 7.0]]:
		for l in Homeland.lantern_string(w, _at(0, 0, 12.8), _at(r[0], r[1], r[2]), 9):
			(l as MeshInstance3D).visibility_range_end = 85.0

static func _ground(w: Node3D) -> void:
	var brick := Build.mat(Color(0.56, 0.4, 0.33), 0.88, 0.0, 0.0, "cobble")
	var brass := Build.mat(Color(0.74, 0.54, 0.28), 0.4, 0.7)
	Build.cyl(w, 9.4, 0.3, brick, _at(0, 0, -0.05), Vector3.ZERO, -1.0, 48).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(w, 9.15, 9.6, Build.mat(Color(0.42, 0.34, 0.31), 0.88, 0.0, 0.0, "masonry"), _at(0, 0, 0.06))
	Build.torus(w, 5.1, 5.35, brass, _at(0, 0, 0.06))
	for k in 12:
		var a := k * TAU / 12.0
		Build.box(w, Vector3(0.18, 0.06, 3.7), brass, _at(sin(a) * 7.2, cos(a) * 7.2, 0.1), Vector3(0, rad_to_deg(a), 0))
	for l in LANES:
		var a := _at(l[0].x, l[0].y, 0.02)
		var b := _at(l[1].x, l[1].y, 0.02)
		var d := b - a
		Build.box(w, Vector3(l[2], 0.16, d.length() + 0.3), brick, (a + b) * 0.5,
			Vector3(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0))

static func _smithy(w: Node3D) -> void:
	var at := _at(0, -19.4)
	Build.cyl(w, 5.0, 0.24, Build.mat(Color(0.46, 0.35, 0.3), 0.88, 0.0, 0.0, "cobble"), at, Vector3.ZERO, -1.0, 32)
	var b := StaticBody3D.new()
	w.add_child(b)
	b.global_position = at + Vector3(0, 0.1, 0)
	Models.place(b, "outlands/smithy", Vector3(0, 0, -0.6), 0.0, 1.1, {"glow_warm": Color(1.0, 0.42, 0.12), "glow_warm:energy": 3.2,
		"copper_dome": Color(0.72, 0.43, 0.27), "glow_cool": Color(0.45, 0.7, 0.9), "glow_cool:energy": 0.35})
	Build.collider_box(b, Vector3(4.0, 3.2, 2.9), Vector3(-0.44, 1.6, -1.6))
	Build.collider_box(b, Vector3(2.2, 1.9, 1.5), Vector3(2.6, 0.95, -1.7))
	Build.collider_box(b, Vector3(2.2, 0.9, 1.1), Vector3(2.2, 0.45, 0.83))
	Build.collider_box(b, Vector3(0.4, 2.4, 3.0), Vector3(-3.4, 1.2, -0.6))
	Build.light(b, Vector3(-0.4, 1.8, 0.6), Color(1.0, 0.5, 0.2), 2.8, 10.0)
	Cottage._smoke(b, Vector3(-0.44, 7.0, -1.8))
	# A working anvil: the great one, a sixth of the size and without its cog, on a stump
	var small := Structures.stand(w, "outlands/great_anvil", at + Vector3(-0.8, 0.36, 2.3), Vector3(1.5, 1.0, 0.8), 0.19,
		{"iron_cast": Color(0.25, 0.24, 0.27), "glyph_stone": Color(0.36, 0.25, 0.17)}, 70.0)
	(small.find_child("cog", true, false) as Node3D).visible = false
	Build.cyl(w, 0.62, 0.5, Structures.m_wood_dark(), at + Vector3(-0.8, 0.22, 2.3), Vector3.ZERO, -1.0, 14)
