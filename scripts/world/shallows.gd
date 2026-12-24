class_name Shallows
extends Node3D
## The Pearl shallows on Oriel: the divers' jetty and hut, the reef, a wreck, and ten giant clams, each with a sunrise pearl.

const CLAMS := [Vector2(128.5, 149.5), Vector2(133.5, 146.0), Vector2(139.0, 148.5), Vector2(144.5, 145.5), Vector2(147.5, 140.0),
	Vector2(142.5, 136.5), Vector2(114.0, 149.0), Vector2(110.0, 143.5), Vector2(113.5, 138.0), Vector2(130.0, 137.0)]
const DECK := Vector2(121.0, 154.0)
const SHORE := Vector2(121.0, 126.5)
const TINTS := [Color(0.86, 0.6, 0.52), Color(0.78, 0.68, 0.58), Color(0.7, 0.56, 0.66), Color(0.9, 0.78, 0.62)]
const LIPS := [Color(0.16, 0.4, 0.95), Color(0.1, 0.72, 0.72), Color(0.56, 0.3, 0.92), Color(0.95, 0.42, 0.62)]

var w: Node3D
var _boats: Array[Node3D] = []
var _t := 0.0

static func got() -> int:
	var n := 0
	for i in CLAMS.size():
		if Game.flags.has("clam_%d" % i):
			n += 1
	return n

static func add_to(scene: Node3D) -> void:
	var s := Shallows.new()
	s.name = "Shallows"
	s.w = scene
	scene.add_child(s)

func _ready() -> void:
	_jetty()
	_reef()
	_clams()

func _process(delta: float) -> void:
	_t += delta
	for i in _boats.size():
		var b := _boats[i]
		b.position.y = b.get_meta("y") + sin(_t * 0.9 + i * 2.0) * 0.05
		b.rotation.z = sin(_t * 0.7 + i) * 0.035
		b.rotation.x = sin(_t * 0.83 + i * 1.7) * 0.025

func _jetty() -> void:
	var plank := Build.mat(Color(0.66, 0.5, 0.36), 0.85, 0.0, 0.0, "planks")
	var post := Build.mat(Color(0.42, 0.31, 0.24), 0.9, 0.0, 0.0, "planks_dark")
	var rope := Build.mat(Color(0.86, 0.76, 0.56), 0.95, 0.0, 0.0, "cloth")
	var body := StaticBody3D.new()
	add_child(body)
	var top := 0.95
	var from := Vector3(SHORE.x, top, SHORE.y)
	var to := Vector3(DECK.x, top, DECK.y - 4.0)
	var long := to.z - from.z
	# Boards laid by hand: no two quite the same width, or quite straight
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var boards: Array[Transform3D] = []
	var z := from.z
	while z < to.z - 0.1:
		boards.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)).scaled(Vector3(rng.randf_range(0.96, 1.05), 1, 1)),
			Vector3(from.x + rng.randf_range(-0.05, 0.05), top - 0.05 + rng.randf_range(-0.01, 0.01), z + 0.2)))
		z += 0.46
	for x in 20:
		for k in 1:
			boards.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.01, 0.01)).scaled(Vector3(3.9, 1, 1)),
				Vector3(DECK.x, top - 0.05 + rng.randf_range(-0.01, 0.01), DECK.y - 4.2 + x * 0.46)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Build.bevel_box(Vector3(2.3, 0.1, 0.4))
	mm.instance_count = boards.size()
	for i in boards.size():
		mm.set_instance_transform(i, boards[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = plank
	add_child(mi)
	Build.collider_box(body, Vector3(2.3, 0.3, long), Vector3(from.x, top - 0.15, (from.z + to.z) * 0.5))
	Build.collider_box(body, Vector3(9.0, 0.3, 9.2), Vector3(DECK.x, top - 0.15, DECK.y + 0.2))
	# A ramp up from the sand
	var foot := Terrain.height_at(SHORE.x, SHORE.y - 1.2)
	if foot < top - 0.1:
		var ramp := Build.solid_box(self, Vector3(2.3, 0.12, 3.0), plank, Vector3(SHORE.x, (foot + top) * 0.5 - 0.03, SHORE.y - 1.35),
			Vector3(rad_to_deg(-atan2(top - foot, 2.7)), 0, 0))
		ramp.name = "Ramp"
	for k in 7:
		for x in [-1.05, 1.05]:
			var p := Vector3(from.x + x, 0, from.z + 0.8 + k * (long - 1.0) / 6.0)
			Build.cyl(self, 0.11, 2.6, post, p + Vector3(0, 0.35, 0), Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)), 0.09, 10)
			if k < 6:
				Build.cyl(self, 0.025, long / 6.0, rope, p + Vector3(0, 1.45, (long - 1.0) / 12.0), Vector3(90, 0, 0), -1.0,
					6).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-4.3, 0.0, 4.3]:
		for zz in [-4.0, 4.5]:
			if x != 0.0 or zz > 0.0:
				Build.cyl(self, 0.16, 3.2, post, Vector3(DECK.x + x, 0.3, DECK.y + zz), Vector3.ZERO, 0.13, 10)
				Build.cyl(self, 0.18, 0.14, rope, Vector3(DECK.x + x, 1.5, DECK.y + zz), Vector3.ZERO, -1.0, 10)
	# The divers' hut
	var hut := StaticBody3D.new()
	add_child(hut)
	hut.add_to_group("house")
	hut.position = Vector3(DECK.x + 1.5, top, DECK.y + 2.0)
	hut.rotation.y = PI
	var size := Vector3(4.4, 2.5, 3.2)
	Build.box(hut, size, Build.mat(Color(0.72, 0.8, 0.78), 0.85, 0.0, 0.0, "planks"), Vector3(0, 0.1 + size.y * 0.5, 0))
	Build.collider_box(hut, Vector3(size.x, 3.0, size.z), Vector3(0, 1.5, 0))
	Cottage.dress(hut, size, Color(0.86, 0.68, 0.4), 0.1, {"roof": "thatch"})
	Cottage.board(hut, "PEARL DIVERS", Vector3(0, 2.95, size.z * 0.5 + 0.7), Color(0.14, 0.4, 0.46), "metal", Color(1.0, 0.93, 0.8), 4.6)
	for g in [["dress/fish_traps", -3.0, 1.8, 30.0, 1.0, Vector3(1.6, 1.0, 1.1)],
			["dress/pots", -3.4, -2.8, 0.0, 0.8, Vector3(1.2, 0.9, 1.2)], ["props/prop_barrel", 3.9, -0.8, 0.0, 0.8,
			Vector3(0.8, 1.0, 0.8)], ["props/prop_bench", -3.3, -0.4, 90.0, 0.95, Vector3(0.8, 0.9, 1.8)]]:
		Structures.stand(self, g[0], Vector3(DECK.x + g[1], top, DECK.y + g[2]), g[5], g[4], {}, g[3])
	for p in [Vector3(from.x + 1.5, 0.2, from.z + 6.0), Vector3(from.x - 1.5, 0.2, from.z + 15.0), Vector3(DECK.x - 4.1, top, DECK.y - 3.6),
			Vector3(DECK.x + 4.1, top, DECK.y - 3.6)]:
		Models.place(self, "props/lamp_coral", p, 0.0, 0.8)
		Build.light(self, p + Vector3(0, 2.7, 0), Color(1.0, 0.85, 0.7), 1.3, 7.5)
	Models.place(self, "dress/flag_line", Vector3(DECK.x - 1.5, top, DECK.y + 4.2), 90.0, 0.9)
	for b in [[Vector3(DECK.x - 6.0, -0.32, DECK.y - 0.6), 12.0, Color(0.9, 0.46, 0.4)],
			[Vector3(DECK.x + 6.2, -0.32, DECK.y - 1.8), -20.0, Color(0.3, 0.6, 0.7)],
			[Vector3(136.0, -0.32, 128.5), 70.0, Color(0.94, 0.8, 0.5)]]:
		var boat := Structures.stand(self, "dress/rowboat", b[0], Vector3(1.6, 0.8, 3.6), 1.05, {"paint_body": b[2]}, b[1])
		boat.set_meta("y", boat.position.y)
		_boats.append(boat)
	for p in [Vector3(107.5, -0.4, 150.0), Vector3(151.0, -0.4, 150.5), Vector3(134.0, -0.4, 141.5)]:
		var buoy := Models.place(self, "dress/buoy", p, 0.0, 0.8)
		buoy.set_meta("y", p.y)
		_boats.append(buoy)
	var told := [0]
	NPC.create(self, "ondine", "Old Ondine", "Pearl diver, retired", Vector3(DECK.x - 1.9, top, DECK.y - 1.4), 180.0, {"skin": Color(0.5, 0.36, 0.28), "hair": Color(0.86, 0.86, 0.88), "hair_style": "bun", "hat": "", "outfit": "vest", "top": Color(0.2, 0.5, 0.56), "top2": Color(0.95, 0.88, 0.76), "accent": Color(0.95, 0.6, 0.5), "pants": Color(0.36, 0.32, 0.4)}, func():
		var n := got()
		var says := ["Those are giants, those clams. Older than me, and grumpier. There's a sunrise pearl in every one.",
			"They yawn, they shiver, they SNAP. When you see the shiver, be elsewhere. And if one's shut, well. I've always found them very springy."]
		if n >= CLAMS.size():
			says = [["All ten! I never got more than nine. Nine and a broken toe.",
				"Forty years I dived this bay, and I never once thought of BOUNCING."][told[0] % 2]]
		elif n > 0:
			says = ["%d of ten, is it? You've quick hands. They'll be talking about you down there." % n]
		told[0] += 1
		w._talk(says.map(func(s): return ["Old Ondine", s])))

func _clams() -> void:
	for i in CLAMS.size():
		var c: Vector2 = CLAMS[i]
		var y := Terrain.height_at(c.x, c.y)
		var clam := GiantClam.make(self, Vector3(c.x, maxf(y + 0.85, 0.26), c.y), atan2(DECK.x - c.x, 134.0 - c.y) + (i % 3 - 1) * 0.5,
			TINTS[i % 4], LIPS[(i * 3) % 4], i * 1.37, not Game.flags.has("clam_%d" % i))
		clam.taken.connect(_on_pearl.bind(i))

func _on_pearl(_who: GiantClam, i: int) -> void:
	Game.flags["clam_%d" % i] = true
	Pastime.settle()
	Game.add_credits(40)
	var n := got()
	Game.notify.emit("Sunrise pearl  (%d / %d)" % [n, CLAMS.size()], Color(1.0, 0.86, 0.84))
	if n == 1:
		Game.say("Pip", "It YAWNED at you, Jax. I've never been so offended on somebody else's behalf.")
	if n >= CLAMS.size() and not Game.flags.has("clams_done"):
		Game.flags["clams_done"] = true
		Game.add_credits(400)
		Game.add_xp(160)
		Sfx.sting("mission")
		Game.say("Pip", "That's every clam in the bay! Four hundred credits from the divers' tin, and all your fingers. I counted.")

func _reef() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pearls: Array = Tidelands.PEARLS + CLAMS
	# Coral in clumps, each its own colour
	var hues := [Color(0.98, 0.5, 0.46), Color(0.98, 0.72, 0.4), Color(0.72, 0.5, 0.9), Color(0.98, 0.62, 0.78), Color(0.4, 0.8, 0.72)]
	for h in hues.size():
		var spots: Array[Transform3D] = []
		for clump in 5:
			var at := Vector2(rng.randf_range(103, 157), rng.randf_range(119, 162))
			for k in 40:
				if Terrain.height_at(at.x, at.y) < -0.1 and at.distance_to(Vector2(DECK.x,
						DECK.y)) > 7.5 and absf(at.x - DECK.x) > 3.0 and pearls.all(func(q): return at.distance_to(q) > 4.2):
					break
				at = Vector2(rng.randf_range(103, 157), rng.randf_range(119, 162))
			for k in rng.randi_range(4, 7):
				var p := at + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
				if pearls.any(func(q): return p.distance_to(q) < 2.6) or absf(p.x - DECK.x) < 1.6:
					continue
				var s := rng.randf_range(0.14, 0.42)
				spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT,
					rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3(s * 1.7, s, s * 1.7)),
					Vector3(p.x, Terrain.height_at(p.x, p.y) - 0.05, p.y)))
		if not spots.is_empty():
			Models.many(self, "ruins/coral_spire", spots, {"rock_stone": hues[h], "brass_trim": (hues[h] as Color).lightened(0.3),
				"glow_rune": Color(0.8, 1.0, 0.95)}, {"shadow": false})
	# Shells from something very much larger
	for g in [[Vector2(106.5, 134.5), 150.0, 0.8], [Vector2(154.0, 133.0), 250.0, 0.7]]:
		var p: Vector2 = g[0]
		Structures.stand(self, "outlands/giant_shell", Vector3(p.x, Terrain.height_at(p.x, p.y) - 0.2, p.y), Vector3(3.6, 3.0, 3.6), g[2],
			{"plaster_cream": Color(0.98, 0.88, 0.84)}, g[1])
	# And a ship that did not see the reef
	var wreck := StaticBody3D.new()
	add_child(wreck)
	wreck.position = Vector3(145.5, -0.9, 156.5)
	wreck.rotation_degrees = Vector3(-4, 82, 14)
	Models.place(wreck, "outlands/shipwreck", Vector3.ZERO, 0.0, 0.52)
	Build.collider_box(wreck, Vector3(3.6, 3.2, 15.5), Vector3(-0.9, 0.6, 0.4))
	# Little fish, going round and round as if they had somewhere to be
	var fish := _fish()
	for g in [[Vector2(135, 153), 2.6, 0.5, Color(1.0, 0.6, 0.3)], [Vector2(116, 143), 2.2, -0.62, Color(0.4, 0.75, 1.0)],
			[Vector2(150, 144.5), 2.0, 0.7, Color(1.0, 0.85, 0.35)], [Vector2(127, 143.5), 2.3, -0.5, Color(0.95, 0.5, 0.75)]]:
		var shoal := Build.pivot(self, Vector3(g[0].x, -0.24, g[0].y))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = fish
		mm.instance_count = 16
		for k in 16:
			var a := k * TAU / 16.0 + rng.randf_range(-0.15, 0.15)
			var r: float = g[1] * rng.randf_range(0.65, 1.1)
			var s := rng.randf_range(0.7, 1.15)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, a + (PI * 0.5 if g[2] > 0.0 else -PI * 0.5)).scaled(Vector3.ONE * s),
				Vector3(sin(a) * r, rng.randf_range(-0.08, 0.1), cos(a) * r)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Build.mat(g[3], 0.35, 0.2, 0.15)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
		shoal.add_child(mi)
		Turning.on(shoal, Vector3.UP, g[2], 0.4)

func _fish() -> ArrayMesh:
	var st := SurfaceTool.new()
	var body := SphereMesh.new()
	body.radius = 0.5
	body.height = 1.0
	body.radial_segments = 10
	body.rings = 6
	var tail := PrismMesh.new()
	tail.size = Vector3(0.24, 0.22, 0.03)
	st.append_from(body, 0, Transform3D(Basis.from_scale(Vector3(0.1, 0.2, 0.42)), Vector3.ZERO))
	st.append_from(tail, 0, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 0, -0.27)))
	return st.commit()
