class_name Structures
extends RefCounted
## Builders for the Kestrel, Mossgate, the bridge, Varn's camp and the Sunken Observatory.

# ------------------------------------------------------------------ materials
static func m_hull() -> Material: return Build.mat(Color(0.93, 0.92, 0.88), 0.35, 0.3)
static func m_orange() -> Material: return Build.mat(Color(0.95, 0.5, 0.15), 0.4, 0.3)
static func m_metal() -> Material: return Build.mat(Color(0.35, 0.37, 0.4), 0.35, 0.8)
static func m_dark() -> Material: return Build.mat(Color(0.12, 0.13, 0.15), 0.6, 0.3)
static func m_wood() -> Material: return Build.mat(Color(0.45, 0.32, 0.2), 0.85)
static func m_wood_dark() -> Material: return Build.mat(Color(0.32, 0.22, 0.14), 0.85)
static func m_stone() -> Material: return Build.mat(Color(0.55, 0.56, 0.5), 0.9)
static func m_stone_dark() -> Material: return Build.mat(Color(0.4, 0.43, 0.38), 0.95)
static func m_moss() -> Material: return Build.mat(Color(0.22, 0.45, 0.18), 0.95)

# ------------------------------------------------------------------ the Kestrel
## Jax's courier ship. Faces +Z (nose). Returns the ship root; its cargo ramp is at the back (-Z).
static func ship(parent: Node3D, pos: Vector3, yaw_deg: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var hull := m_hull()
	var orange := m_orange()
	var metal := m_metal()
	var dark := m_dark()
	var glass := Build.mat(Color(0.25, 0.6, 0.85, 0.75), 0.05, 0.4)
	var y0 := 2.2
	# Fuselage
	Build.box(body, Vector3(4.2, 2.6, 9.0), hull, Vector3(0, y0 + 1.3, 0))
	Build.box(body, Vector3(4.25, 0.5, 9.05), orange, Vector3(0, y0 + 0.6, 0))
	Build.box(body, Vector3(3.4, 2.0, 3.6), hull, Vector3(0, y0 + 1.1, 6.0), Vector3(-6, 0, 0))
	Build.prism(body, Vector3(3.4, 1.6, 2.6), hull, Vector3(0, y0 + 0.9, 8.6), Vector3(90, 0, 0))
	Build.sphere(body, 1.5, glass, Vector3(0, y0 + 2.3, 5.6), Vector3(1.0, 0.6, 1.5))
	Build.box(body, Vector3(4.3, 0.25, 7.0), orange, Vector3(0, y0 + 2.65, -0.5))
	Build.box(body, Vector3(0.5, 1.8, 3.0), orange, Vector3(0, y0 + 3.4, -3.0), Vector3(-20, 0, 0))
	var name_l := Build.label(body, "KESTREL", Vector3(2.16, y0 + 1.6, 1.0), Color(0.15, 0.2, 0.3), 140, false)
	name_l.rotation_degrees.y = 90
	var co_l := Build.label(body, "STARLINE COURIERS", Vector3(-2.16, y0 + 1.6, 1.0), Color(0.95, 0.5, 0.15), 70, false)
	co_l.rotation_degrees.y = -90
	# Wings and engines
	for side in [-1, 1]:
		Build.box(body, Vector3(5.0, 0.35, 3.6), hull, Vector3(4.3 * side, y0 + 1.2, -1.0), Vector3(0, 0, -8 * side))
		Build.box(body, Vector3(1.6, 0.4, 3.0), orange, Vector3(6.4 * side, y0 + 0.9, -1.0), Vector3(0, 0, -8 * side))
		var eng := Build.cyl(body, 0.9, 3.6, metal, Vector3(2.6 * side, y0 + 0.8, -3.6), Vector3(90, 0, 0))
		Build.cyl(eng, 0.7, 0.2, Build.glow(Color(0.3, 0.85, 1.0), 2.5), Vector3(0, -1.85, 0))
		Build.torus(eng, 0.8, 1.0, orange, Vector3(0, 1.4, 0))
		# Landing legs
		for z in [-2.5, 3.0]:
			Build.cyl(body, 0.15, y0 + 0.2, metal, Vector3(1.6 * side, y0 * 0.5, z))
			Build.box(body, Vector3(0.8, 0.15, 0.8), dark, Vector3(1.6 * side, 0.08, z))
		Build.light(body, Vector3(7.5 * side, y0 + 0.9, -1.0), Color(1.0, 0.2, 0.2) if side < 0 else Color(0.2, 1.0, 0.3), 1.0, 4.0)
	# Cargo ramp at the back, lowered
	var ramp := Build.box(body, Vector3(2.6, 0.2, 3.4), metal, Vector3(0, y0 * 0.5 + 0.05, -5.9), Vector3(-36, 0, 0))
	Build.box(ramp, Vector3(2.4, 0.05, 3.2), Build.mat(Color(0.2, 0.2, 0.22), 0.8), Vector3(0, 0.12, 0))
	Build.box(body, Vector3(2.6, 2.0, 0.1), Build.glow(Color(1.0, 0.75, 0.45), 0.8), Vector3(0, y0 + 1.2, -4.48))
	Build.light(body, Vector3(0, y0 + 1.5, -5.5), Color(1.0, 0.8, 0.6), 1.5, 6.0)
	# Collision: hull box and a ramp you can walk up
	Build.collider_box(body, Vector3(4.2, 2.6, 9.0), Vector3(0, y0 + 1.3, 0))
	Build.collider_box(body, Vector3(3.4, 2.0, 3.6), Vector3(0, y0 + 1.1, 6.0))
	Build.collider_box(body, Vector3(13.0, 0.4, 3.6), Vector3(0, y0 + 1.1, -1.0))
	Build.collider_box(body, Vector3(2.6, 0.2, 3.4), Vector3(0, y0 * 0.5 + 0.05, -5.9), Vector3(-36, 0, 0))
	# Smoke from the hard landing
	var smoke := CPUParticles3D.new()
	smoke.amount = 20
	smoke.lifetime = 4.0
	smoke.direction = Vector3.UP
	smoke.spread = 15.0
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.4
	smoke.gravity = Vector3(0.3, 0.4, 0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.6
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	sm.radial_segments = 8
	sm.rings = 4
	smoke.mesh = sm
	smoke.material_override = Build.mat(Color(0.5, 0.5, 0.5, 0.35), 1.0)
	smoke.position = Vector3(2.6, y0 + 1.6, -5.2)
	smoke.name = "Smoke"
	body.add_child(smoke)
	root.set_meta("body", body)
	return root

# ------------------------------------------------------------------ Mossgate
static func town(parent: Node3D, c: Vector3) -> Dictionary:
	var out := {}
	var root := Node3D.new()
	root.name = "Mossgate"
	root.position = c
	parent.add_child(root)
	var wood := m_wood()
	var wood_d := m_wood_dark()
	var metal := m_metal()
	# Plaza
	var plaza := Build.cyl(root, 11.0, 0.3, Build.mat(Color(0.55, 0.5, 0.42), 0.9), Vector3(0, 0.05, 0), Vector3.ZERO, -1.0, 32)
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(root, 10.6, 11.2, Build.mat(Color(0.4, 0.38, 0.32), 0.9), Vector3(0, 0.2, 0))
	# Comms tower in the middle
	var tower := StaticBody3D.new()
	root.add_child(tower)
	Build.cyl(tower, 1.4, 0.8, Structures.m_stone(), Vector3(0, 0.4, 0))
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		Build.box(tower, Vector3(0.18, 14.0, 0.18), metal, Vector3(cos(a) * 0.9, 7.2, sin(a) * 0.9), Vector3(sin(a) * 3.0, 0, -cos(a) * 3.0))
	for y in [3.0, 6.0, 9.0, 12.0]:
		Build.torus(tower, 0.6, 0.78 - y * 0.012, metal, Vector3(0, y, 0))
	Build.cyl(tower, 0.12, 3.0, metal, Vector3(0, 15.5, 0))
	var dish := Build.sphere(tower, 1.4, Build.mat(Color(0.9, 0.9, 0.88), 0.4, 0.3), Vector3(0.6, 13.6, 0), Vector3(0.4, 1.0, 1.0))
	dish.rotation_degrees.z = 30
	var beacon := Build.sphere(tower, 0.25, Build.glow(Color(1.0, 0.3, 0.2), 5.0), Vector3(0, 17.1, 0))
	beacon.name = "Beacon"
	Build.light(tower, Vector3(0, 17.0, 0), Color(1.0, 0.4, 0.3), 3.0, 12.0)
	Build.collider_cyl(tower, 1.4, 17.0, Vector3(0, 8.5, 0))
	out["beacon"] = beacon

	# Walls with four gates
	var wall := StaticBody3D.new()
	root.add_child(wall)
	var half := 31.0
	for side in 4:
		for seg in [[-half, -4.0], [4.0, half]]:
			var a: float = seg[0]
			var b: float = seg[1]
			var len := b - a
			var mid := (a + b) * 0.5
			var pos: Vector3
			var size: Vector3
			if side == 0:
				pos = Vector3(mid, 2.0, -half)
			elif side == 1:
				pos = Vector3(mid, 2.0, half)
			elif side == 2:
				pos = Vector3(-half, 2.0, mid)
			else:
				pos = Vector3(half, 2.0, mid)
			size = Vector3(len, 4.0, 0.6) if side < 2 else Vector3(0.6, 4.0, len)
			# Sink walls a little so uneven ground never shows gaps
			pos.y -= 0.8
			size.y += 1.6
			Build.box(wall, size, wood, pos)
			Build.collider_box(wall, size, pos)
			var trim := Build.box(wall, Vector3(size.x + 0.1 if size.x > 1 else 0.8, 0.3, size.z + 0.1 if size.z > 1 else 0.8), metal, pos + Vector3(0, size.y * 0.5, 0))
			trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Gate posts with lamps
		for s in [-1, 1]:
			var gp: Vector3
			gp = [Vector3(4.3 * s, 0, -half), Vector3(4.3 * s, 0, half), Vector3(-half, 0, 4.3 * s), Vector3(half, 0, 4.3 * s)][side]
			Build.box(wall, Vector3(1.0, 6.5, 1.0), wood_d, gp + Vector3(0, 2.5, 0))
			Build.collider_box(wall, Vector3(1.0, 6.5, 1.0), gp + Vector3(0, 2.5, 0))
			Build.sphere(wall, 0.3, Build.glow(Color(1.0, 0.75, 0.4), 3.0), gp + Vector3(0, 6.0, 0))
		var arch_pos: Vector3
		var arch_rot := Vector3.ZERO
		arch_pos = [Vector3(0, 5.6, -half), Vector3(0, 5.6, half), Vector3(-half, 5.6, 0), Vector3(half, 5.6, 0)][side]
		if side >= 2:
			arch_rot = Vector3(0, 90, 0)
		Build.box(wall, Vector3(9.6, 0.8, 0.8), wood_d, arch_pos, arch_rot)
		var sign_l := Build.label(wall, "MOSSGATE", arch_pos + Vector3(0, 0, 0) + (Vector3(0, 0, 0.45) if side < 2 else Vector3(0.45, 0, 0)) * (1.0 if side % 2 == 1 else -1.0), Color(1.0, 0.85, 0.5), 110, false)
		sign_l.rotation_degrees = Vector3(0, [180, 0, -90, 90][side], 0)
	for gp2 in [Vector3(-4.3, 6, -half), Vector3(4.3, 6, half), Vector3(-half, 6, 4.3), Vector3(half, 6, -4.3)]:
		Build.light(root, gp2 + Vector3(0, 0.2, 0), Color(1.0, 0.7, 0.4), 2.0, 9.0)

	# Buildings: [position, size, roof colour, type, yaw]
	var buildings := [
		[Vector3(-18, 0, -16), Vector3(9, 5, 7), Color(0.3, 0.55, 0.45), "command", 0],
		[Vector3(17, 0, -5), Vector3(8, 4, 6), Color(0.75, 0.35, 0.3), "trading", -90],
		[Vector3(-20, 0, 6), Vector3(6, 3.5, 6), Color(0.85, 0.55, 0.25), "house", 90],
		[Vector3(-19, 0, 19), Vector3(7, 3.8, 5), Color(0.35, 0.5, 0.7), "house", 90],
		[Vector3(19, 0, 18), Vector3(6, 3.5, 6), Color(0.6, 0.4, 0.65), "house", -90],
		[Vector3(18, 0, -21), Vector3(6, 3.6, 6), Color(0.85, 0.55, 0.25), "house", -90],
		[Vector3(-6, 0, -23), Vector3(6, 3.5, 5), Color(0.5, 0.6, 0.3), "house", 0],
	]
	for b in buildings:
		var n := _building(root, b[0], b[1], b[2], b[3], b[4])
		if b[3] == "command":
			out["command"] = n
		elif b[3] == "trading":
			out["trading"] = n
	# Dome huts
	for d in [[Vector3(8, 0, 22), Color(0.9, 0.9, 0.85)], [Vector3(-8, 0, 23), Color(0.85, 0.75, 0.6)], [Vector3(24, 0, 6), Color(0.8, 0.85, 0.9)]]:
		var hut := StaticBody3D.new()
		hut.position = d[0]
		root.add_child(hut)
		var dome := Build.sphere(hut, 3.2, Build.mat(d[1], 0.6), Vector3(0, 0, 0), Vector3(1, 0.85, 1), 20)
		dome.position.y = 0.2
		Build.box(hut, Vector3(1.4, 2.2, 1.0), Structures.m_dark(), Vector3(0, 1.1, 2.6))
		Build.torus(hut, 3.0, 3.3, Structures.m_orange(), Vector3(0, 0.3, 0))
		Build.box(hut, Vector3(0.6, 0.5, 0.1), Build.glow(Color(0.4, 0.9, 1.0), 2.0), Vector3(1.2, 1.9, 2.75))
		Build.collider_cyl(hut, 3.0, 3.0, Vector3(0, 1.5, 0))
	# Market stalls with awnings
	var stall_cols := [Color(0.95, 0.5, 0.2), Color(0.3, 0.7, 0.75), Color(0.85, 0.3, 0.35)]
	for i in 3:
		var sp := Vector3(6 + i * 5.5, 0, 12)
		_stall(root, sp, stall_cols[i], i == 0)
	out["bo_stall"] = Vector3(6, 0, 12)
	# Crates, barrels, lamps
	var crate_m := Build.mat(Color(0.55, 0.42, 0.25), 0.85)
	for p in [Vector3(12, 0, -9), Vector3(13.2, 0, -9.3), Vector3(12.5, 1.0, -9.1), Vector3(-12, 0, -11), Vector3(-25, 0, -4), Vector3(25, 0, 12), Vector3(-14, 0, 24), Vector3(3, 0, -26)]:
		var cb := Build.solid_box(root, Vector3(1.0, 1.0, 1.0), crate_m, p + Vector3(0, 0.5, 0), Vector3(0, randf_range(-20, 20), 0))
		Build.box(cb, Vector3(1.02, 0.12, 1.02), Structures.m_metal(), Vector3(0, 0.3, 0))
	for p in [Vector3(-9, 0, -9), Vector3(9, 0, 9), Vector3(-9, 0, 9), Vector3(9, 0, -9), Vector3(-12, 0, 14), Vector3(13, 0, -14)]:
		_lamp(root, p)
	# Bounty board
	var board := StaticBody3D.new()
	board.position = Vector3(-10, 0, -6)
	board.rotation_degrees.y = 60
	root.add_child(board)
	Build.box(board, Vector3(0.2, 2.6, 0.2), wood_d, Vector3(-1.2, 1.3, 0))
	Build.box(board, Vector3(0.2, 2.6, 0.2), wood_d, Vector3(1.2, 1.3, 0))
	Build.box(board, Vector3(2.8, 1.6, 0.12), wood, Vector3(0, 1.8, 0))
	for k in 4:
		Build.box(board, Vector3(0.5, 0.6, 0.02), Build.mat(Color(0.95, 0.92, 0.82)), Vector3(-0.9 + k * 0.6, 1.85 + (k % 2) * 0.1, 0.07), Vector3(0, 0, randf_range(-6, 6)))
	Build.label(board, "BOUNTIES", Vector3(0, 2.75, 0.08), Color(1.0, 0.8, 0.4), 60, false)
	Build.collider_box(board, Vector3(2.8, 2.6, 0.3), Vector3(0, 1.3, 0))
	out["board"] = board
	return out

static func _building(root: Node3D, pos: Vector3, size: Vector3, roof: Color, kind: String, yaw: float) -> Node3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation_degrees.y = yaw
	root.add_child(b)
	var wall_c := Color(0.82, 0.76, 0.62) if kind != "command" else Color(0.7, 0.72, 0.68)
	# Raised foundation so it sits well on uneven ground
	Build.box(b, Vector3(size.x + 0.6, 1.4, size.z + 0.6), Structures.m_stone_dark(), Vector3(0, -0.3, 0))
	Build.box(b, Vector3(size.x, size.y, size.z), Build.mat(wall_c, 0.85), Vector3(0, size.y * 0.5 + 0.3, 0))
	# Corner beams
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Build.box(b, Vector3(0.3, size.y + 0.2, 0.3), Structures.m_wood_dark(), Vector3(sx * size.x * 0.5, size.y * 0.5 + 0.3, sz * size.z * 0.5))
	# Roof
	var r := Build.prism(b, Vector3(size.x + 1.2, 2.0, size.z + 1.2), Build.mat(roof, 0.7), Vector3(0, size.y + 1.3, 0))
	r.rotation_degrees.y = 90 if size.z > size.x else 0
	# Door and windows on the front (+Z)
	Build.box(b, Vector3(1.4, 2.4, 0.15), Structures.m_wood_dark(), Vector3(0, 1.5, size.z * 0.5 + 0.02))
	for sx in [-1, 1]:
		var w := Build.box(b, Vector3(1.2, 1.0, 0.1), Build.glow(Color(1.0, 0.8, 0.5), 1.2), Vector3(sx * size.x * 0.3, size.y * 0.6 + 0.3, size.z * 0.5 + 0.02))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.box(b, Vector3(1.4, 0.12, 0.25), Structures.m_wood_dark(), Vector3(sx * size.x * 0.3, size.y * 0.6 - 0.25, size.z * 0.5 + 0.08))
	Build.collider_box(b, Vector3(size.x + 0.6, size.y + 1.4, size.z + 0.6), Vector3(0, size.y * 0.5 - 0.1, 0))
	match kind:
		"command":
			Build.cyl(b, 0.08, 6.0, Structures.m_metal(), Vector3(size.x * 0.4, size.y + 3.0, -1))
			var flag := Build.box(b, Vector3(1.6, 1.0, 0.05), Build.mat(Color(0.2, 0.55, 0.4)), Vector3(size.x * 0.4 + 0.85, size.y + 5.3, -1))
			flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Build.label(b, "COMMAND POST", Vector3(0, size.y + 0.0, size.z * 0.5 + 0.12), Color(0.85, 1.0, 0.85), 70, false)
			Build.light(b, Vector3(0, 3.2, size.z * 0.5 + 1.0), Color(1.0, 0.85, 0.6), 1.5, 7.0)
		"trading":
			var awning := Build.box(b, Vector3(size.x, 0.12, 2.6), Build.mat(Color(0.85, 0.3, 0.3), 0.8), Vector3(0, 3.0, size.z * 0.5 + 1.2), Vector3(-14, 0, 0))
			awning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			for sx in [-1, 1]:
				Build.cyl(b, 0.08, 3.0, Structures.m_wood_dark(), Vector3(sx * (size.x * 0.5 - 0.3), 1.5, size.z * 0.5 + 2.4))
			Build.box(b, Vector3(4.0, 1.1, 0.8), Structures.m_wood(), Vector3(0, 0.85, size.z * 0.5 + 1.6))
			Build.collider_box(b, Vector3(4.0, 1.1, 0.8), Vector3(0, 0.85, size.z * 0.5 + 1.6))
			Build.label(b, "DEZ'S TRADING POST", Vector3(0, size.y + 0.0, size.z * 0.5 + 0.12), Color(1.0, 0.85, 0.5), 70, false)
			for k in 4:
				Build.sphere(b, 0.18, Build.glow([Color(0.4, 0.75, 1.0), Color(1.0, 0.6, 0.2), Color(0.5, 1.0, 0.4), Color(1.0, 0.4, 0.6)][k], 1.5), Vector3(-1.4 + k * 0.9, 1.55, size.z * 0.5 + 1.6))
			Build.light(b, Vector3(0, 2.6, size.z * 0.5 + 1.5), Color(1.0, 0.8, 0.55), 1.5, 7.0)
	return b

static func _stall(root: Node3D, pos: Vector3, color: Color, fruit: bool) -> void:
	var s := StaticBody3D.new()
	s.position = pos
	root.add_child(s)
	Build.box(s, Vector3(3.2, 0.9, 1.4), Structures.m_wood(), Vector3(0, 0.45, 0))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Build.cyl(s, 0.06, 2.6, Structures.m_wood_dark(), Vector3(sx * 1.5, 1.3, sz * 0.65))
	var aw := Build.box(s, Vector3(3.6, 0.1, 2.0), Build.mat(color, 0.8), Vector3(0, 2.6, 0), Vector3(10, 0, 0))
	aw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 5:
		var c := Color(0.4, 0.75, 1.0) if fruit else Color(randf_range(0.5, 1.0), randf_range(0.3, 0.8), randf_range(0.2, 0.5))
		var item := Build.sphere(s, 0.18, Build.glow(c, 1.2) if fruit else Build.mat(c, 0.7), Vector3(-1.1 + k * 0.55, 1.05, 0))
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(s, Vector3(3.2, 0.9, 1.4), Vector3(0, 0.45, 0))

static func _lamp(root: Node3D, p: Vector3) -> void:
	var s := StaticBody3D.new()
	s.position = p
	root.add_child(s)
	Build.cyl(s, 0.08, 3.2, Structures.m_metal(), Vector3(0, 1.6, 0))
	Build.box(s, Vector3(0.5, 0.1, 0.5), Structures.m_dark(), Vector3(0, 3.25, 0))
	Build.sphere(s, 0.2, Build.glow(Color(1.0, 0.8, 0.5), 3.0), Vector3(0, 3.0, 0))
	Build.collider_cyl(s, 0.12, 3.2, Vector3(0, 1.6, 0))

# ------------------------------------------------------------------ bridge
static func bridge(parent: Node3D, a: Vector2, b: Vector2) -> void:
	var ha := Terrain.height_at(a.x, a.y)
	var hb := Terrain.height_at(b.x, b.y)
	var pa := Vector3(a.x, ha, a.y)
	var pb := Vector3(b.x, hb, b.y)
	var mid := (pa + pb) * 0.5 + Vector3(0, 0.25, 0)
	var len := pa.distance_to(pb)
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = mid
	body.look_at(pb + Vector3(0, 0.25, 0), Vector3.UP)
	Build.box(body, Vector3(4.2, 0.4, len + 1.0), m_wood(), Vector3.ZERO)
	Build.collider_box(body, Vector3(4.2, 0.4, len + 1.0), Vector3.ZERO)
	for i in int(len / 1.2):
		Build.box(body, Vector3(4.3, 0.08, 0.15), m_wood_dark(), Vector3(0, 0.22, -len * 0.5 + i * 1.2 + 0.4))
	for side in [-1, 1]:
		Build.box(body, Vector3(0.15, 0.15, len + 1.0), m_wood_dark(), Vector3(2.0 * side, 1.1, 0))
		Build.collider_box(body, Vector3(0.2, 1.4, len + 1.0), Vector3(2.0 * side, 0.7, 0))
		for i in int(len / 3.0) + 1:
			Build.box(body, Vector3(0.18, 1.2, 0.18), m_wood_dark(), Vector3(2.0 * side, 0.6, -len * 0.5 + i * 3.0))
	# Support pylons into the river bed
	for z in [-len * 0.25, len * 0.25]:
		for side in [-1, 1]:
			Build.cyl(body, 0.25, 6.0, m_wood_dark(), Vector3(1.8 * side, -3.0, z))

# ------------------------------------------------------------------ Varn's camp
static func camp(parent: Node3D, c: Vector3) -> Dictionary:
	var out := {}
	var root := Node3D.new()
	root.position = c
	parent.add_child(root)
	var canvas := Build.mat(Color(0.82, 0.72, 0.5), 0.9)
	for t in [[Vector3(-3.5, 0, -2), 20.0], [Vector3(3.0, 0, -3), -25.0]]:
		var tent := StaticBody3D.new()
		tent.position = t[0]
		tent.rotation_degrees.y = t[1]
		root.add_child(tent)
		Build.prism(tent, Vector3(3.0, 2.2, 3.6), canvas, Vector3(0, 1.1, 0))
		Build.box(tent, Vector3(0.9, 1.4, 0.05), Build.mat(Color(0.2, 0.18, 0.15)), Vector3(0, 0.7, 1.79))
		Build.collider_box(tent, Vector3(2.6, 2.2, 3.6), Vector3(0, 1.1, 0))
	# Campfire (cold) and seats
	Build.cyl(root, 0.8, 0.15, Structures.m_stone_dark(), Vector3(0, 0.07, 2.5))
	for k in 4:
		Build.box(root, Vector3(0.9, 0.12, 0.12), m_wood_dark(), Vector3(0, 0.2, 2.5), Vector3(0, k * 45, 0))
	# Table with equipment
	var table := StaticBody3D.new()
	table.position = Vector3(3.5, 0, 2.5)
	root.add_child(table)
	Build.box(table, Vector3(2.2, 0.1, 1.0), m_wood(), Vector3(0, 0.9, 0))
	for sx in [-1, 1]:
		Build.box(table, Vector3(0.1, 0.9, 0.9), m_metal(), Vector3(sx * 1.0, 0.45, 0))
	Build.collider_box(table, Vector3(2.2, 0.95, 1.0), Vector3(0, 0.47, 0))
	# Clue 1: field recorder on the table
	var rec := Build.box(table, Vector3(0.4, 0.25, 0.3), m_dark(), Vector3(-0.5, 1.07, 0))
	Build.box(rec, Vector3(0.3, 0.12, 0.02), Build.glow(Color(1.0, 0.6, 0.2), 2.0), Vector3(0, 0.03, 0.16))
	out["recorder"] = table.position + Vector3(-0.5, 1.1, 0)
	# Clue 2: map pinned on a board
	var board := StaticBody3D.new()
	board.position = Vector3(-4.0, 0, 3.0)
	board.rotation_degrees.y = 40
	root.add_child(board)
	Build.box(board, Vector3(1.8, 1.3, 0.08), m_wood(), Vector3(0, 1.4, 0))
	Build.box(board, Vector3(1.6, 1.1, 0.02), Build.mat(Color(0.9, 0.85, 0.7)), Vector3(0, 1.4, 0.05))
	for k in 3:
		Build.sphere(board, 0.05, Build.glow(Color(1, 0.2, 0.2), 2.0), Vector3(-0.5 + k * 0.45, 1.3 + (k % 2) * 0.2, 0.07))
	Build.box(board, Vector3(0.1, 2.0, 0.1), m_wood_dark(), Vector3(0, 0.75, -0.06))
	Build.collider_box(board, Vector3(1.8, 2.1, 0.2), Vector3(0, 1.05, 0))
	out["map"] = board.position + Vector3(0, 1.4, 0)
	# Clue 3: phaser case
	var case := StaticBody3D.new()
	case.position = Vector3(1.0, 0, -5.0)
	root.add_child(case)
	Build.box(case, Vector3(1.1, 0.4, 0.6), Build.mat(Color(0.85, 0.88, 0.9), 0.3, 0.4), Vector3(0, 0.2, 0))
	Build.box(case, Vector3(1.12, 0.06, 0.62), Build.glow(Color(0.4, 0.8, 1.0), 2.0), Vector3(0, 0.34, 0))
	Build.collider_box(case, Vector3(1.1, 0.4, 0.6), Vector3(0, 0.2, 0))
	out["case"] = case.position + Vector3(0, 0.5, 0)
	out["case_node"] = case
	# Lantern and supply crates
	Build.light(root, Vector3(0, 2.2, 0), Color(1.0, 0.75, 0.45), 1.6, 9.0)
	Build.sphere(root, 0.15, Build.glow(Color(1.0, 0.75, 0.45), 3.0), Vector3(0, 2.2, 0))
	Build.cyl(root, 0.04, 2.2, m_metal(), Vector3(0, 1.1, 0))
	for p in [Vector3(-6, 0.45, 0), Vector3(-6.3, 0.45, 1.0), Vector3(6, 0.45, -1)]:
		Build.solid_box(root, Vector3(0.9, 0.9, 0.9), Build.mat(Color(0.3, 0.45, 0.4), 0.7), p)
	return out

# ------------------------------------------------------------------ the Sunken Observatory
static func ruins(parent: Node3D, c: Vector3) -> Dictionary:
	var out := {}
	var root := Node3D.new()
	root.name = "Observatory"
	root.position = c
	parent.add_child(root)
	var stone := m_stone()
	var stone_d := m_stone_dark()
	var moss := m_moss()
	var rune := Build.glow(Color(0.4, 0.9, 1.0), 1.5)
	var body := StaticBody3D.new()
	root.add_child(body)
	# Courtyard floor and broken outer ring of columns
	var floor_mesh := Build.cyl(body, 20.0, 0.5, stone_d, Vector3(0, 0.0, 0), Vector3.ZERO, -1.0, 40)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_cyl(body, 20.0, 0.5, Vector3(0, 0.0, 0))
	for r in [6.0, 12.0]:
		var ring := Build.torus(body, r - 0.2, r + 0.2, rune, Vector3(0, 0.27, 0))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wall ring with an east gate and a west opening to the dome
	var wall_r := 20.0
	var segs := 28
	for i in segs:
		var a := i * TAU / segs
		var dir := Vector3(cos(a), 0, sin(a))
		if abs(wrapf(a, -PI, PI)) < 0.2:
			continue  # east gate
		if abs(wrapf(a - PI, -PI, PI)) < 0.2:
			continue  # west: dome entrance
		var h := 3.5 + sin(i * 1.7) * 1.2
		if i % 5 == 2:
			h *= 0.5  # crumbled
		var p := dir * wall_r + Vector3(0, h * 0.5 - 0.3, 0)
		var seg := Build.box(body, Vector3(1.0, h, 4.6), stone if i % 2 == 0 else stone_d, p)
		seg.rotation.y = -a
		var cs := Build.collider_box(body, Vector3(1.0, h, 4.6), p)
		cs.rotation.y = -a
		if i % 3 == 0:
			var m := Build.box(body, Vector3(1.1, 0.3, 4.7), moss, p + Vector3(0, h * 0.5, 0))
			m.rotation.y = -a
	# Gate barrier (east)
	var gate := StaticBody3D.new()
	gate.position = Vector3(wall_r, 0, 0)
	root.add_child(gate)
	var barrier := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 5.0, 8.5)
	barrier.mesh = bm
	var shield_mat := ShaderMaterial.new()
	shield_mat.shader = preload("res://shaders/shield.gdshader")
	shield_mat.set_shader_parameter("color", Color(1.0, 0.55, 0.2))
	barrier.material_override = shield_mat
	barrier.position.y = 2.5
	barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.add_child(barrier)
	var gate_col := Build.collider_box(gate, Vector3(0.6, 6.0, 8.5), Vector3(0, 3.0, 0))
	for s in [-1, 1]:
		Build.box(root, Vector3(1.6, 7.0, 1.6), stone, Vector3(wall_r, 3.2, 4.8 * s))
		Build.box(root, Vector3(1.0, 0.5, 1.0), rune, Vector3(wall_r - 0.4, 6.0, 4.8 * s))
		Build.collider_box(body, Vector3(1.6, 7.0, 1.6), Vector3(wall_r, 3.2, 4.8 * s))
	Build.box(root, Vector3(2.0, 1.2, 11.2), stone_d, Vector3(wall_r, 7.2, 0))
	out["gate"] = gate
	out["gate_collider"] = gate_col
	out["gate_mesh"] = barrier
	# The observatory dome (west)
	var dome := StaticBody3D.new()
	dome.position = Vector3(-wall_r - 7.0, 0, 0)
	root.add_child(dome)
	Build.cyl(dome, 9.0, 3.0, stone_d, Vector3(0, 1.2, 0), Vector3.ZERO, 8.5, 24)
	var shell := Build.sphere(dome, 8.0, stone, Vector3(0, 2.6, 0), Vector3(1, 0.85, 1), 28)
	shell.name = "Shell"
	Build.torus(dome, 7.6, 8.1, rune, Vector3(0, 3.0, 0))
	var slit := Build.box(dome, Vector3(1.2, 7.0, 0.4), Build.glow(Color(0.5, 0.9, 1.0), 2.5), Vector3(0, 7.0, 0), Vector3(0, 0, 0))
	slit.rotation_degrees = Vector3(0, 0, 0)
	Build.cyl(dome, 1.2, 4.0, Structures.m_metal(), Vector3(2.0, 10.0, 0), Vector3(0, 0, -50))
	Build.collider_cyl(dome, 8.6, 10.0, Vector3(0, 5.0, 0))
	# Door facing the courtyard (+X)
	var door := Build.box(dome, Vector3(0.4, 4.0, 3.0), Build.glow(Color(1.0, 0.55, 0.2), 1.5), Vector3(8.4, 2.3, 0))
	door.name = "Door"
	Build.box(dome, Vector3(0.6, 0.6, 4.0), stone_d, Vector3(8.5, 4.5, 0))
	out["dome_door"] = dome.position + Vector3(8.8, 1.0, 0)
	out["dome_door_mesh"] = door
	# Broken pillars inside and around
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 10:
		var a := rng.randf() * TAU
		var r := rng.randf_range(23.0, 36.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		_pillar(root, p, rng.randf_range(2.0, 7.0), rng.randf() < 0.3)
	for p in [Vector3(8, 0, 9), Vector3(-6, 0, -10), Vector3(7, 0, -11)]:
		_pillar(root, p, 4.0, false)
	return out

static func _pillar(root: Node3D, p: Vector3, h: float, fallen: bool) -> void:
	var s := StaticBody3D.new()
	s.position = p + Vector3(0, Terrain.height_at(root.position.x + p.x, root.position.z + p.z) - root.position.y, 0)
	root.add_child(s)
	if fallen:
		var ry := randf() * 180.0
		Build.cyl(s, 0.7, h, Structures.m_stone(), Vector3(0, 0.6, 0), Vector3(0, ry, 90))
		Build.collider_box(s, Vector3(h, 1.3, 1.3), Vector3(0, 0.6, 0), Vector3(0, ry, 0))
	else:
		Build.box(s, Vector3(1.8, 0.6, 1.8), Structures.m_stone_dark(), Vector3(0, 0.3, 0))
		Build.cyl(s, 0.65, h, Structures.m_stone(), Vector3(0, h * 0.5 + 0.5, 0), Vector3.ZERO, 0.6, 10)
		Build.box(s, Vector3(1.6, 0.2, 1.6), Structures.m_moss(), Vector3(0, h + 0.55, 0))
		Build.collider_cyl(s, 0.7, h + 0.6, Vector3(0, (h + 0.6) * 0.5, 0))

## A resonance pylon: a stone obelisk topped with a crystal that only rings when struck by a bolt.
static func pylon(parent: Node3D, pos: Vector3, index: int, on_hit: Callable) -> Dictionary:
	var root := StaticBody3D.new()
	root.position = pos
	parent.add_child(root)
	Build.box(root, Vector3(3.0, 0.8, 3.0), m_stone_dark(), Vector3(0, 0.2, 0))
	Build.cyl(root, 0.9, 6.0, m_stone(), Vector3(0, 3.4, 0), Vector3.ZERO, 0.45, 4)
	Build.box(root, Vector3(0.3, 4.0, 0.05), Build.glow(Color(0.4, 0.9, 1.0, 0.6), 1.0), Vector3(0, 3.2, 0.68))
	Build.collider_box(root, Vector3(1.6, 6.5, 1.6), Vector3(0, 3.2, 0))
	var crystal := CrystalTarget.new()
	crystal.position = Vector3(0, 7.3, 0)
	crystal.index = index
	crystal.on_hit = on_hit
	root.add_child(crystal)
	return {"root": root, "crystal": crystal}
