class_name Fish
## Every kind of fish there is to catch, three to a world, and how each of them looks.
## [id, name, shape, body, fins, second colour, [length, height, width], how rare (1 to 3), smallest and largest in centimetres,
##  what is written about it]

const KINDS := {
	"verdance": [
		["moss_perch", "Moss Perch", "fish", Color(0.42, 0.58, 0.24), Color(0.62, 0.72, 0.3), Color(0.26, 0.38, 0.16), [0.62, 0.3, 0.14], 1,
		18, 34, "Grows moss, like everything else here. Seems happy about it."],
		["glow_guppy", "Glowfruit Guppy", "fish", Color(1.0, 0.72, 0.25), Color(1.0, 0.45, 0.35), Color(1.0, 0.9, 0.5), [0.44, 0.3, 0.16],
		2, 9, 16, "Eats windfall glowfruit. You can read by it."],
		["old_wellington", "The Old Wellington", "boot", Color(0.2, 0.3, 0.24), Color(0.75, 0.6, 0.3), Color(0.12, 0.16, 0.14),
		[0.5, 0.6, 0.22], 3, 29, 31, "Not a boot. A fish that has been getting away with it for years."]],
	"halcyon": [
		["cloud_skate", "Cloud Skate", "ray", Color(0.72, 0.8, 0.95), Color(0.95, 0.95, 1.0), Color(0.55, 0.62, 0.85), [0.8, 0.12, 0.9], 1,
		40, 75, "Flaps about under the city all day. Nobody has ever seen it land."],
		["thermal_eel", "Thermal Eel", "eel", Color(0.95, 0.55, 0.5), Color(1.0, 0.8, 0.6), Color(0.8, 0.35, 0.45), [1.2, 0.12, 0.1], 2, 60,
		110, "Swims straight up. Comes down by accident."],
		["lost_hat", "Somebody's Hat", "ray", Color(0.85, 0.3, 0.25), Color(1.0, 0.85, 0.4), Color(0.6, 0.18, 0.2), [0.55, 0.3, 0.55], 3,
		33, 34, "It has gills. It looks surprised about it too."]],
	"tessaly": [
		["ice_smelt", "Ice Smelt", "fish", Color(0.78, 0.9, 1.0), Color(0.6, 0.8, 1.0), Color(0.5, 0.7, 0.95), [0.6, 0.18, 0.1], 1, 14, 24,
		"See-through. You can watch it change its mind."],
		["scarf_eel", "Scarf Eel", "eel", Color(0.85, 0.28, 0.25), Color(0.95, 0.92, 0.85), Color(0.95, 0.92, 0.85), [1.3, 0.13, 0.13], 2,
		70, 120, "Warm, soft and striped. Do not wear it. People have."],
		["grandfather", "Grandfather Frost", "fish", Color(0.55, 0.65, 0.8), Color(0.95, 0.97, 1.0), Color(0.9, 0.95, 1.0),
		[0.95, 0.5, 0.3], 3, 88, 130, "Older than the station. Has a beard. Gudrun lost a boot to it."]],
	"solenne": [
		["sand_dab", "Sand Dab", "ray", Color(0.86, 0.7, 0.46), Color(0.95, 0.82, 0.58), Color(0.66, 0.48, 0.3), [0.6, 0.08, 0.6], 1, 20,
		36, "Lies on the bottom pretending to be the bottom."],
		["date_carp", "Date Carp", "fish", Color(0.55, 0.28, 0.16), Color(0.9, 0.6, 0.25), Color(0.75, 0.42, 0.2), [0.66, 0.36, 0.22], 2,
		34, 58, "Fell in with the palms and never looked back. Sweet-natured. Also just sweet."],
		["mirage_koi", "Mirage Koi", "fish", Color(1.0, 0.95, 0.9), Color(1.0, 0.5, 0.3), Color(1.0, 0.45, 0.25), [0.85, 0.32, 0.2], 3, 55,
		80, "Everyone in Saltreach has seen it. No two of them agree on where."]],
	"embrys": [
		["cinder_chub", "Cinder Chub", "fish", Color(0.25, 0.18, 0.18), Color(1.0, 0.45, 0.15), Color(1.0, 0.5, 0.15), [0.56, 0.36, 0.24],
		1, 22, 38, "Comes out of the river already cooked. Swims off if you put it back."],
		["wick_eel", "Wick Eel", "eel", Color(0.95, 0.85, 0.6), Color(1.0, 0.55, 0.2), Color(1.0, 0.4, 0.1), [1.1, 0.11, 0.11], 2, 50, 90,
		"One end is always on fire. It is never the same end."],
		["magma_carp", "Magma Carp", "fish", Color(1.0, 0.4, 0.1), Color(1.0, 0.75, 0.25), Color(0.3, 0.1, 0.08), [0.95, 0.42, 0.28], 3, 70,
		115, "The rod is starglass. The line is starglass. Don't touch the fish."]],
	"oriel": [
		["lumen_tetra", "Lumen Tetra", "fish", Color(0.3, 0.85, 0.95), Color(0.95, 0.5, 0.6), Color(0.9, 1.0, 1.0), [0.4, 0.2, 0.1], 1, 7,
		12, "Travels in hundreds. This one is lost, and would rather not discuss it."],
		["parasol_ray", "Parasol Ray", "ray", Color(0.95, 0.6, 0.65), Color(1.0, 0.92, 0.88), Color(0.85, 0.4, 0.5), [0.9, 0.14, 1.0], 2,
		60, 95, "Opens when it rains."],
		["moon_puff", "Moon Puff", "puff", Color(0.98, 0.94, 0.86), Color(0.7, 0.8, 1.0), Color(0.75, 0.75, 0.9), [0.6, 0.56, 0.56], 3, 24,
		40, "Rises with the tide. If you catch one the tide is a little late."]],
	"kaldra": [
		["rivet_roach", "Rivet Roach", "fish", Color(0.6, 0.56, 0.52), Color(0.8, 0.5, 0.3), Color(0.4, 0.36, 0.34), [0.58, 0.28, 0.16], 1,
		16, 28, "Magnetic. Has to be peeled off the bucket."],
		["cog_flounder", "Cog Flounder", "ray", Color(0.8, 0.6, 0.3), Color(0.6, 0.42, 0.2), Color(0.45, 0.32, 0.2), [0.6, 0.1, 0.6], 2, 30,
		48, "Goes round. If there are two, they go round opposite ways."],
		["foreman", "The Foreman", "puff", Color(0.95, 0.72, 0.2), Color(0.25, 0.25, 0.28), Color(0.25, 0.25, 0.28), [0.7, 0.55, 0.5], 3,
		45, 60, "Watches you fish. Shakes its head."]],
	"meridian": [
		["dusk_minnow", "Dusk Minnow", "fish", Color(0.5, 0.36, 0.65), Color(1.0, 0.7, 0.45), Color(0.95, 0.6, 0.45), [0.46, 0.18, 0.1], 1,
		8, 14, "Dark on one side, light on the other. Always swims the same way up the road."],
		["lantern_loach", "Lantern Loach", "eel", Color(0.32, 0.28, 0.42), Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4), [0.95, 0.13, 0.13],
		2, 35, 60, "Carries its own light. Wayfarers wave to it, in case."],
		["walker", "The Long Walker", "fish", Color(0.75, 0.62, 0.5), Color(0.5, 0.36, 0.5), Color(0.9, 0.8, 0.66), [1.15, 0.26, 0.2], 3,
		120, 170, "Has been going north for sixty years. Politely declined a lift."]],
	"seren": [
		["petal_fin", "Petalfin", "fish", Color(1.0, 0.75, 0.82), Color(1.0, 0.92, 0.95), Color(0.95, 0.55, 0.7), [0.52, 0.3, 0.12], 1, 12,
		22, "Drops its fins in autumn. It isn't autumn. It's just dramatic."],
		["choir_ray", "Choir Ray", "ray", Color(0.7, 0.9, 0.85), Color(1.0, 0.95, 0.8), Color(0.45, 0.72, 0.7), [0.85, 0.12, 0.95], 2, 50,
		85, "Hums. Slightly flat."],
		["gardener_koi", "The Gardener's Koi", "fish", Color(0.98, 0.98, 0.95), Color(0.95, 0.75, 0.35), Color(0.35, 0.72, 0.6),
		[0.9, 0.34, 0.22], 3, 64, 90, "Porcelain. There's a maker's mark under the chin. Handle with care."]],
	"haven": [
		["falls_trout", "Falls Trout", "fish", Color(0.55, 0.6, 0.45), Color(0.95, 0.55, 0.35), Color(0.8, 0.35, 0.3), [0.7, 0.26, 0.15], 1,
		24, 42, "Every child in Haven Falls has caught this fish. This exact fish. It's used to it."],
		["ferry_catfish", "Ferry Catfish", "fish", Color(0.35, 0.36, 0.4), Color(0.5, 0.52, 0.55), Color(0.7, 0.68, 0.6), [0.9, 0.34, 0.32],
		2, 60, 95, "Follows Old Tam's boat. Tam says it's the other way round."],
		["one_that_got_away", "The One That Got Away", "fish", Color(0.25, 0.5, 0.6), Color(0.8, 0.85, 0.7), Color(0.12, 0.3, 0.4),
		[1.2, 0.5, 0.34], 3, 140, 141, "It really was THAT big."]],
	"vesper": [
		["static_sprat", "Static Sprat", "fish", Color(0.95, 0.9, 0.4), Color(0.6, 0.85, 1.0), Color(0.3, 0.35, 0.45), [0.42, 0.18, 0.1], 1,
		6, 11, "Makes your feathers stand up. Made Jax's fins stand up. More."],
		["gale_pike", "Gale Pike", "eel", Color(0.45, 0.55, 0.62), Color(0.75, 0.85, 0.9), Color(0.3, 0.36, 0.45), [1.1, 0.18, 0.14], 2, 65,
		100, "Caught sideways, in this wind."],
		["thunder_puff", "Thunder Puff", "puff", Color(0.35, 0.38, 0.5), Color(1.0, 0.9, 0.4), Color(1.0, 0.9, 0.4), [0.68, 0.6, 0.6], 3,
		30, 52, "Count the seconds between the flash and the fish."]],
	"farthing": [
		["second_class", "Second-Class Stamp", "ray", Color(0.3, 0.5, 0.75), Color(0.95, 0.93, 0.86), Color(0.95, 0.93, 0.86),
		[0.42, 0.05, 0.5], 1, 8, 9, "Perforated edges. Arrives eventually."],
		["string_eel", "String Eel", "eel", Color(0.86, 0.74, 0.5), Color(0.86, 0.74, 0.5), Color(0.6, 0.46, 0.28), [1.4, 0.06, 0.06], 2,
		90, 200, "Ties itself in a bow when frightened."],
		["parcel", "A Parcel", "parcel", Color(0.78, 0.57, 0.35), Color(0.94, 0.88, 0.72), Color(0.85, 0.2, 0.18), [0.6, 0.45, 0.5], 3, 40,
		41, "Swims beautifully. Addressed to itself."]],
	"jubilee": [
		["prize_goldfish", "Prize Goldfish", "fish", Color(1.0, 0.6, 0.15), Color(1.0, 0.8, 0.3), Color(1.0, 0.45, 0.1), [0.44, 0.28, 0.16],
		1, 6, 10, "Won fair and square, for once."],
		["candy_eel", "Candy-Stripe Eel", "eel", Color(1.0, 0.95, 0.95), Color(0.95, 0.3, 0.4), Color(0.95, 0.25, 0.35), [1.1, 0.13, 0.13],
		2, 45, 80, "Peppermint. Do NOT lick it. Pip knows why."],
		["escaped_duck", "The Hundred and Ninth Duck", "duck", Color(1.0, 0.85, 0.2), Color(1.0, 0.5, 0.15), Color(1.0, 0.5, 0.15),
		[0.5, 0.5, 0.4], 3, 21, 22, "A hundred and eight went missing. This one was never on the list."]],
}

static func all() -> Array:
	var out := []
	for world in KINDS:
		for k in KINDS[world]:
			out.append(k)
	return out

static func caught(id: String) -> bool:
	return Game.flags.has("fish_" + id)

static func best(id: String) -> int:
	return int(Game.flags.get("fish_" + id, 0))

static func count(world := "") -> int:
	var n := 0
	for k in (all() if world == "" else KINDS.get(world, [])):
		if caught(k[0]):
			n += 1
	return n

static var _made := {}

## The fish itself, a unit long before `size`, looking along +Z.
static func body(parent: Node3D, kind: Array, size := 1.0) -> Node3D:
	var n := Build.pivot(parent)
	n.scale = Vector3.ONE * size
	match String(kind[2]):
		"parcel":
			Models.place(n, "post/parcel", Vector3.ZERO, 0.0, Vector3(0.5, 0.36, 0.42))
			return n
		"duck":
			Models.place(n, "fair/duck", Vector3(0, -0.22, 0), 0.0, 0.62)
			return n
	if not _made.has(kind[0]):
		_made[kind[0]] = _sculpt(kind)
	var m := MeshInstance3D.new()
	m.mesh = _made[kind[0]]
	var wet := 0.28
	m.set_surface_override_material(0, Build.mat(kind[3], wet, 0.25))
	m.set_surface_override_material(1, Build.mat(kind[5], wet, 0.25))
	m.set_surface_override_material(2, _fin(kind[4]))
	m.set_surface_override_material(3, Build.mat(Color(0.98, 0.98, 0.95), 0.2))
	m.set_surface_override_material(4, Build.mat(Color(0.05, 0.05, 0.08), 0.1))
	n.add_child(m)
	return n

static func _fin(c: Color) -> Material:
	var key := "fin" + c.to_html()
	if not _made.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made[key] = m
	return _made[key]

## Skin in two colours (bands across an eel, a dark back on anything else), then fins, whites and pupils.
static func _sculpt(kind: Array) -> ArrayMesh:
	var shape: String = kind[2]
	var long: float = kind[6][0]
	var high: float = kind[6][1]
	var wide: float = kind[6][2]
	var t := StarFloor._tools(5)
	var rings := 22
	var sides := 16
	var skin := func(i: int, k: int) -> Vector3:
		var u := float(i) / rings            # nose to tail
		var a := k * TAU / sides
		var fat := pow(sin(PI * pow(u, 0.62)), 0.75) * (1.0 - 0.12 * u)
		var bend := Vector3.ZERO
		match shape:
			"eel":
				fat = clampf(minf(u * 9.0, (1.0 - u) * 3.2), 0.0, 1.0)
				bend = Vector3(sin(u * TAU * 1.15) * 0.13 * long, 0, 0)
			"puff":
				fat = sin(PI * pow(u, 0.8))
			"ray":
				fat = pow(sin(PI * clampf(u * 1.25, 0.0, 1.0)), 0.8) if u < 0.8 else 0.03
			"boot":
				fat = clampf(minf(u * 6.0 + 0.2, 1.0), 0.0, 1.0) if u < 0.98 else 0.6
		var x := sin(a) * wide * 0.5 * fat
		var y := cos(a) * high * 0.5 * fat
		var z := (0.5 - u) * long
		if shape == "ray" and u < 0.8:
			y *= clampf(1.15 - absf(sin(a)) * 0.9, 0.15, 1.0)
			y += 0.1 * high * absf(sin(a))
		if shape == "boot":
			# The toe points forward and the leg goes up
			var leg := smoothstep(0.34, 0.6, u)
			y = cos(a) * lerpf(0.09, 0.02, leg) + leg * (u - 0.34) * 0.72
			z = lerpf(0.26 - u * 0.75, 0.0 + cos(a) * 0.1 - 0.05, leg)
			x = sin(a) * lerpf(0.09, 0.105, leg) * clampf(u * 7.0, 0.3, 1.0)
		return Vector3(x, y, z) + bend
	for i in rings:
		for k in sides:
			var a: Vector3 = skin.call(i, k)
			var b: Vector3 = skin.call(i, k + 1)
			var c: Vector3 = skin.call(i + 1, k + 1)
			var d: Vector3 = skin.call(i + 1, k)
			var u := float(i) / rings
			var second := (k < 3 or k > 12) if shape != "eel" else int(u * 9.0) % 2 == 1
			if shape == "fish" and long > 0.8:
				second = second or (int(u * 11.0) % 3 == 1 and k > 1 and k < 15 and absi(k - 8) > 2)
			if shape == "boot":
				second = u < 0.34 and k > 5 and k < 11
			var st: SurfaceTool = t[1] if second else t[0]
			for v in [a, c, b, a, d, c]:
				st.set_smooth_group(0)
				st.add_vertex(v)
	var fin: SurfaceTool = t[2]
	var tri := func(p: Vector3, q: Vector3, r: Vector3) -> void:
		for v in [p, q, r]:
			fin.set_smooth_group(-1)
			fin.add_vertex(v)
	var back := -long * 0.5
	var tail := high * (0.75 if shape != "eel" else 1.3)
	var off: float = (skin.call(rings, 0) as Vector3).x
	if shape in ["fish", "eel", "puff"]:
		var root := Vector3(off, 0, back + long * 0.05)
		var notch := Vector3(off, 0, back - long * 0.09)
		tri.call(root, Vector3(off, tail * 0.62, back - long * 0.2), notch)
		tri.call(root, notch, Vector3(off, -tail * 0.62, back - long * 0.2))
	if shape == "ray":
		tri.call(Vector3(-0.02, 0.0, back + long * 0.24), Vector3(0.02, 0.0, back + long * 0.24), Vector3(0, 0.02, back - long * 0.42))
		tri.call(Vector3(0, 0.0, back + long * 0.1), Vector3(0, high * 0.7 + 0.03, back - long * 0.02), Vector3(0, 0.01, back - long * 0.08))
	if shape in ["fish", "puff"]:
		for k in 5:
			var z0 := long * (0.2 - k * 0.09)
			var z1 := z0 - long * 0.1
			var up := high * (0.42 + 0.24 * sin((k + 1) / 6.0 * PI))
			tri.call(Vector3(0, high * 0.36, z0), Vector3(0, up + high * 0.12, z1 - long * 0.04), Vector3(0, high * 0.32, z1))
		tri.call(Vector3(0, -high * 0.38, -long * 0.08), Vector3(0, -high * 0.66, -long * 0.26), Vector3(0, -high * 0.24, -long * 0.24))
	if shape != "ray" and shape != "boot":
		for s in [-1.0, 1.0]:
			var x: float = s * wide * 0.44
			var near := Vector3(x, -high * 0.08, long * (0.16 if shape != "eel" else 0.36))
			tri.call(near, near + Vector3(s * maxf(wide, 0.12) * 0.7, -high * 0.3, -long * 0.12), near + Vector3(0, -high * 0.1, -minf(long * 0.12, 0.1)))
	if shape == "boot":
		for s in [-1.0, 1.0]:
			tri.call(Vector3(s * 0.08, 0.02, 0.02), Vector3(s * 0.24, -0.04, -0.1), Vector3(s * 0.08, -0.02, -0.08))
	# Eyes: on the sides, or on top for the flat ones
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 8
	var r := clampf(minf(high, wide) * 0.2, 0.028, 0.075)
	for s in [-1.0, 1.0]:
		var e := Vector3(s * wide * 0.36, high * 0.13, long * 0.33)
		if shape == "ray":
			e = Vector3(s * wide * 0.1, high * 0.5, long * 0.3)
		elif shape == "eel":
			e = Vector3(s * wide * 0.42 + sin(0.1 * TAU * 1.15) * 0.13 * long, high * 0.22, long * 0.41)
		elif shape == "boot":
			e = Vector3(s * 0.07, 0.1, 0.17)
			r = 0.05
		elif shape == "puff":
			e = Vector3(s * wide * 0.33, high * 0.2, long * 0.31)
		(t[3] as SurfaceTool).append_from(ball, 0, Transform3D(Basis.from_scale(Vector3.ONE * r), e))
		var look := Vector3(s * 0.75, 0.05, 0.66) if shape != "ray" else Vector3(s * 0.3, 0.9, 0.3)
		(t[4] as SurfaceTool).append_from(ball, 0, Transform3D(Basis.from_scale(Vector3.ONE * r * 0.6), e + look.normalized() * r * 0.55))
	var mesh := ArrayMesh.new()
	for i in 5:
		var st: SurfaceTool = t[i]
		if i < 3:
			st.index()
			st.generate_normals()
		st.commit(mesh)
	return mesh
