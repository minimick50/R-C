class_name Yards
## The insides of Farthing's three sorting yards: Fragile, Perishable and Overdue. Postlands.yard puts up the walls and this furnishes them.

const WORDS := {
	"FRAGILE": ["THIS WAY UP", "WE MEAN IT", "DO NOT DROP", "OR LOOK AT"],
	"PERISHABLE": ["KEEP COLD", "EAT BY YESTERDAY", "SHUT THE DOOR", "IT WAS FISH"],
	"OVERDUE": ["LATE", "LATER", "LATER STILL", "SORRY"],
}

## A place on wall k (0 to 3): how far along it, how high, and how far out from its face. It looks into the yard.
static func on(c: Vector3, half: float, k: int, along: float, up: float, out: float, scale := Vector3.ONE) -> Transform3D:
	var a := k * PI * 0.5
	var d := Vector3(sin(a), 0, cos(a))
	var t := Vector3(cos(a), 0, -sin(a))
	return Transform3D(Basis(Vector3.UP, a + PI) * Basis.from_scale(scale), c + d * (half - 0.5 - out) + t * along + Vector3.UP * up)

static func dress(w: Node3D, c: Vector3, half: float, high: float, title: String, tint: Color) -> void:
	if not WORDS.has(title):
		return
	var n := Node3D.new()
	n.name = "Inside" + title.capitalize()
	w.add_child(n)
	var body := StaticBody3D.new()
	n.add_child(body)
	var deep := Color(0.12, 0.3, 0.44).lerp(tint, 0.25)
	var paint := Build.mat(deep, 0.5, 0.05, 0.0, "paint")
	var columns := []
	var sashes := []
	var shelves := []
	var step := half * 0.4
	for k in 4:
		var flat := func(size: Vector3, up: float, out: float, m: Material) -> void:
			var at := on(c, half, k, 0.0, up, out)
			var b := Build.box(n, size, m, at.origin)
			b.basis = at.basis
		flat.call(Vector3(half * 2.0 - 1.0, 1.5, 0.14), 0.75, 0.07, paint)
		flat.call(Vector3(half * 2.0 - 1.0, 0.16, 0.3), 1.58, 0.13, Postlands.m_brass())
		flat.call(Vector3(half * 2.0 - 1.0, 0.3, 0.26), 0.12, 0.13, Postlands.m_cream())
		flat.call(Vector3(half * 2.0 - 1.0, 0.5, 0.34), high - 0.55, 0.16, Postlands.m_cream())
		for j in 4:
			columns.append(on(c, half, k, (j - 1.5) * step, 0.0, 0.0, Vector3(0.8, (high - 0.3) / 8.0, 0.95)))
		for j in 5:
			var along := (j - 2.0) * step
			if j == 2:
				_board(n, on(c, half, k, along, high - 2.1, 0.12), WORDS[title][k], tint)
			if title == "OVERDUE" and j != 2 and k != 3:
				shelves.append(on(c, half, k, along, 0.0, 0.0, Vector3(0.7, 0.68, 0.8)))
				var spot := on(c, half, k, along, 3.4, 0.6)
				var cs := Build.collider_box(body, Vector3(5.8, 6.8, 1.2), spot.origin)
				cs.basis = spot.basis
			elif j != 2:
				sashes.append(on(c, half, k, along, 2.75, 0.0, Vector3(1.7, 1.75, 1.0)))
	Models.many(n, "undermail/pilaster", columns, {}, {"shadow": false})
	if sashes.size() > 0:
		Models.many(n, "post/sash", sashes, {"glow_warm": tint.lerp(Color(1.0, 0.86, 0.6), 0.6)}, {"shadow": false})
	if shelves.size() > 0:
		Models.many(n, "post/cubbies", shelves, {}, {"shadow": false})
	# Paint on the floor, from the way in to where the seal is kept
	var line := Build.mat(tint.lerp(Color.WHITE, 0.35), 0.8, 0.0, 0.0, "paint")
	for k in 6:
		for s in [-1, 1]:
			Build.box(n, Vector3(1.5, 0.04, 0.34), line, c + Vector3(-half + 7.0 + k * 1.3, 0.03, 0.46 * s),
				Vector3(0, 40.0 * s, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match title:
		"FRAGILE": _fragile(n, body, c)
		"PERISHABLE": _perishable(n, body, c)
		"OVERDUE": _overdue(n, c, half, high)

static func _board(n: Node3D, at: Transform3D, text: String, tint: Color) -> void:
	var b := Build.pivot(n, at.origin)
	b.basis = at.basis
	Build.box(b, Vector3(6.0, 1.5, 0.16), Postlands.m_brass(), Vector3.ZERO)
	Build.box(b, Vector3(5.75, 1.26, 0.2), Postlands.m_blue(), Vector3(0, 0, 0.02))
	var l := Build.label(b, text, Vector3(0, 0, 0.15), Color(1.0, 0.93, 0.76).lerp(tint, 0.2), 150, false)
	if text.length() > 11:
		l.pixel_size *= 0.75

static func _fragile(n: Node3D, body: StaticBody3D, c: Vector3) -> void:
	# Glass, packed in straw, by somebody who cared
	var straw := Build.mat(Color(0.86, 0.72, 0.36), 0.95, 0.0, 0.0, "straw")
	var hues := [Color(0.5, 0.85, 1.0, 0.55), Color(1.0, 0.6, 0.7, 0.55), Color(0.7, 1.0, 0.7, 0.55), Color(1.0, 0.86, 0.5, 0.55)]
	var i := 0
	for g in [[-13.6, 13.0, 20.0], [-15.0, 9.6, -12.0], [6.4, 15.0, 8.0], [15.0, 9.4, 80.0], [15.2, 14.0, 100.0], [-15.2, -4.6, 85.0], [3.4, -15.4, 5.0]]:
		var b := Build.pivot(n, c + Vector3(g[0], 0, g[1]), Vector3(0, g[2], 0))
		Build.box(b, Vector3(2.5, 1.0, 1.7), Structures.m_wood(), Vector3(0, 0.5, 0))
		for x in [-1.0, 0.0, 1.0]:
			Build.box(b, Vector3(0.16, 1.08, 1.8), Structures.m_wood_dark(), Vector3(x, 0.52, 0))
		Build.sphere(b, 1.0, straw, Vector3(0, 0.95, 0), Vector3(1.15, 0.28, 0.75), 14)
		for k in 3:
			var hue: Color = hues[(i + k) % 4]
			var glass := Build.mat(hue, 0.05, 0.1)
			var x := (k - 1) * 0.74
			match (i + k) % 3:
				0:
					Build.sphere(b, 0.34, glass, Vector3(x, 1.45, 0), Vector3.ONE, 20)
				1:
					Build.cyl(b, 0.16, 0.5, glass, Vector3(x, 1.4, 0), Vector3.ZERO, 0.3, 18)
					Build.sphere(b, 0.24, glass, Vector3(x, 1.28, 0), Vector3.ONE, 16)
				2:
					Build.torus(b, 0.2, 0.34, glass, Vector3(x, 1.5, 0), Vector3(90, 0, 0))
		var cs := Build.collider_box(body, Vector3(2.5, 1.2, 1.8), c + Vector3(g[0], 0.6, g[1]))
		cs.rotation.y = deg_to_rad(g[2])
		i += 1

static func _perishable(n: Node3D, body: StaticBody3D, c: Vector3) -> void:
	# The two cold stores: a door frame, a wheel and a porthole to every door, pipes, plant on the roof and ice along the eaves
	var steel := Build.mat(Color(0.7, 0.78, 0.82), 0.35, 0.7, 0.0, "steel")
	var trim := Build.mat(Color(0.2, 0.46, 0.6), 0.45, 0.1, 0.0, "paint")
	var snow := Build.mat(Color(0.95, 0.98, 1.0), 0.7, 0.0, 0.0, "snow")
	var spikes := []
	for sz in [-1, 1]:
		var m := c + Vector3(5.5, 0, sz * 11.0)
		Build.box(n, Vector3(23.5, 0.5, 12.5), trim, m + Vector3(0, 5.95, 0))
		Build.box(n, Vector3(23.1, 0.7, 12.1), trim, m + Vector3(0, 0.35, 0))
		Build.box(n, Vector3(21.6, 0.18, 10.6), snow, m + Vector3(0, 6.24, 0))
		for k in 4:
			var d := c + Vector3(-2.5 + k * 5.4, 0, sz * 4.9)
			for x in [-1.66, 1.66]:
				Build.box(n, Vector3(0.32, 4.1, 0.5), trim, d + Vector3(x, 2.4, 0))
			Build.box(n, Vector3(3.64, 0.32, 0.5), trim, d + Vector3(0, 4.35, 0))
			Build.torus(n, 0.42, 0.56, Postlands.m_brass(), d + Vector3(0, 3.1, -sz * 0.12), Vector3(90, 0, 0))
			Build.cyl(n, 0.42, 0.1, Build.glow(Color(0.6, 0.95, 1.0), 1.2), d + Vector3(0, 3.1, -sz * 0.08), Vector3(90, 0, 0), -1.0,
				20).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Build.torus(n, 0.3, 0.38, Postlands.m_red(), d + Vector3(0.95, 1.7, -sz * 0.24), Vector3(90, 0, 0))
			Build.cyl(n, 0.06, 0.3, steel, d + Vector3(0.95, 1.7, -sz * 0.14), Vector3(90, 0, 0), -1.0, 8)
			if k < 3:
				for x in [2.35, 2.7, 3.05]:
					Build.cyl(n, 0.12, 5.6, steel, d + Vector3(x, 3.0, 0.02 * sz), Vector3.ZERO, -1.0, 10)
		for k in 9:
			spikes.append(Transform3D(Basis(Vector3.UP, k * 1.9) * Basis.from_scale(Vector3(0.3, -0.3 - 0.08 * (k % 3), 0.3)),
				c + Vector3(-5.2 + k * 2.65, 5.8, sz * 4.72)))
		# The end anybody coming in sees first
		var e := c + Vector3(-6.08, 0, sz * 11.0)
		Build.box(n, Vector3(0.3, 4.4, 5.0), trim, e + Vector3(0, 2.5, 0))
		for z in [-1.15, 1.15]:
			Build.box(n, Vector3(0.36, 3.9, 2.1), Build.mat(Color(0.86, 0.94, 0.97), 0.4, 0.1, 0.0, "plates"), e + Vector3(-0.04, 2.3, z))
			Build.cyl(n, 0.07, 1.3, Postlands.m_brass(), e + Vector3(-0.36, 2.2, z * 0.3), Vector3.ZERO, -1.0, 10)
		var l := Build.label(n, "COLD STORE %s" % ("A" if sz < 0 else "B"), e + Vector3(-0.2, 5.25, 0), Color(0.16, 0.36, 0.5), 130, false)
		l.rotation.y = -PI * 0.5
		for g in [[-3.0, -2.0, 0.0], [3.6, 2.2, 90.0], [8.0, -2.6, 0.0]]:
			Models.place(n, "dress/ac_unit", m + Vector3(g[0], 6.3, g[1]), g[2], 2.2)
			Build.collider_box(body, Vector3(3.2, 2.3, 2.2) if g[2] == 0.0 else Vector3(2.2, 2.3, 3.2), m + Vector3(g[0], 7.4, g[1]))
		Build.cyl(n, 0.26, 21.0, steel, m + Vector3(0, 6.7, sz * -3.9), Vector3(0, 0, 90), -1.0, 14)
		for x in [-8.0, 0.0, 8.0]:
			Build.box(n, Vector3(0.3, 0.6, 0.7), trim, m + Vector3(x, 6.5, sz * -3.9))
	Models.many(n, "dress/ice_spikes", spikes, {}, {"shadow": false})
	for g in [["outlands/ice_block", -8.6, 14.4, 20.0, 1.0, Vector3(2.0, 1.7, 1.8)],
			["outlands/ice_block", -8.8, 12.2, 80.0, 0.85, Vector3(1.7, 1.4, 1.6)],
			["outlands/ice_block", -8.6, -14.8, 40.0, 1.05, Vector3(2.1, 1.8, 1.9)],
			["props/prop_barrel", -15.4, -12.6, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
			["props/prop_barrel", -14.4, -13.8, 60.0, 1.0, Vector3(0.9, 1.2, 0.9)],
			["props/prop_barrel", -15.6, -14.6, 20.0, 1.0, Vector3(0.9, 1.2, 0.9)],
			["dress/sled", -15.0, 12.6, 70.0, 1.3, Vector3(1.6, 0.9, 2.4)], ["dress/fish_traps", -14.4, -7.4, 200.0, 1.1,
			Vector3(1.8, 1.3, 1.6)]]:
		Structures.stand(n, g[0], c + Vector3(g[1], -0.04, g[2]), g[5], g[4], {}, g[3])

static func _overdue(n: Node3D, c: Vector3, half: float, high: float) -> void:
	# A clock for every reason it is late, each stopped at its own
	var ink := Build.mat(Color(0.12, 0.12, 0.16), 0.5)
	for k in 5:
		var at := on(c, half, 3, (k - 2.0) * half * 0.4, high - 2.0 if k != 2 else 4.6, 0.3)
		var b := Build.pivot(n, at.origin)
		b.basis = at.basis
		Build.cyl(b, 1.05, 0.2, Postlands.m_cream(), Vector3.ZERO, Vector3(90, 0, 0), -1.0, 28)
		Build.torus(b, 0.98, 1.2, Postlands.m_brass(), Vector3(0, 0, 0.08), Vector3(90, 0, 0))
		for h in 12:
			var a := h * TAU / 12.0
			Build.box(b, Vector3(0.07, 0.2 if h % 3 == 0 else 0.11, 0.04), ink, Vector3(sin(a) * 0.82, cos(a) * 0.82, 0.11), Vector3(0, 0, -rad_to_deg(a)))
		for hand in [[0.52, 0.1, 70.0 * k + 20.0], [0.76, 0.07, 133.0 * k + 200.0]]:
			var p := Build.pivot(b, Vector3(0, 0, 0.14), Vector3(0, 0, hand[2]))
			Build.box(p, Vector3(hand[1], hand[0], 0.04), ink, Vector3(0, hand[0] * 0.45, 0))
	for g in [["parcel_stack", -14.6, -14.4, 30.0, 0.9, Vector3(2.6, 2.8, 1.6)],
			["parcel_stack", -14.8, 13.8, 120.0, 0.9, Vector3(2.6, 2.8, 1.6)],
			["dress/parcel_heap", -14.6, 8.6, 60.0, 0.9, Vector3(2.8, 1.6, 2.8)],
			["undermail/counter", 14.8, -13.0, 270.0, 0.8, Vector3(5.0, 1.0, 1.4)]]:
		Structures.stand(n, g[0], c + Vector3(g[1], 0, g[2]), g[5], g[4], {}, g[3])
