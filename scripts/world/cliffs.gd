class_name Cliffs
extends Node3D
## Rock for the edges of the world (models from tools/blender/cliffs.py). Every map used to end in a smooth slope with
## square corners and plain boxes on the horizon. This stands two staggered rows of cliffs round the rim, breaks up steep
## ground with crags and slabs, and swaps far-off blocks for mesas and mountains of the same size. Always in the same places.

## [surface, colour, horizon shape, pillars, how many crags]
const ROCK := {
	"verdance": ["cliff", Color(0.42, 0.43, 0.38), "peak", 0, 60], "haven": ["cliff", Color(0.44, 0.44, 0.4), "peak", 0, 50],
	"tessaly": ["rock_blue", Color(0.42, 0.5, 0.64), "peak", 0, 60], "solenne": ["cliff", Color(0.72, 0.47, 0.31), "mesa", 9, 60],
	"embrys": ["basalt", Color(0.27, 0.2, 0.21), "peak", 7, 70], "oriel": ["cliff", Color(0.62, 0.62, 0.66), "mesa", 6, 60],
	"kaldra": ["sandstone", Color(0.5, 0.35, 0.29), "mesa", 10, 70], "meridian": ["rock_dark", Color(0.4, 0.33, 0.42), "mesa", 8, 60],
	"vesper": ["cliff", Color(0.4, 0.31, 0.31), "mesa", 4, 60], "farthing": ["cliff", Color(0.58, 0.47, 0.36), "", 0, 45],
	"jubilee": ["cliff", Color(0.44, 0.4, 0.54), "", 0, 40],
}

## How the rock is painted: light beds, dark beds, how clear the beds are, beds to the metre, rain streaks, shine
const PAINT := {
	"verdance": [Color(0.60, 0.60, 0.50), Color(0.27, 0.30, 0.27), 0.45, 0.16, 0.6, 0.0],
	"haven": [Color(0.64, 0.62, 0.52), Color(0.29, 0.30, 0.27), 0.45, 0.16, 0.55, 0.0],
	"tessaly": [Color(0.72, 0.84, 0.95), Color(0.20, 0.30, 0.48), 0.75, 0.14, 0.3, 0.75],
	"solenne": [Color(0.93, 0.76, 0.54), Color(0.50, 0.25, 0.17), 0.95, 0.24, 0.45, 0.0],
	"embrys": [Color(0.42, 0.31, 0.29), Color(0.12, 0.08, 0.10), 0.6, 0.18, 0.35, 0.25],
	"oriel": [Color(0.86, 0.84, 0.80), Color(0.40, 0.41, 0.50), 0.7, 0.22, 0.6, 0.0],
	"kaldra": [Color(0.74, 0.62, 0.50), Color(0.26, 0.19, 0.24), 0.95, 0.2, 0.5, 0.0],
	"meridian": [Color(0.62, 0.50, 0.60), Color(0.20, 0.15, 0.27), 0.8, 0.2, 0.4, 0.1],
	"vesper": [Color(0.56, 0.44, 0.40), Color(0.20, 0.15, 0.17), 0.85, 0.22, 0.7, 0.15],
	"farthing": [Color(0.78, 0.66, 0.48), Color(0.38, 0.28, 0.22), 0.6, 0.2, 0.5, 0.0],
	"jubilee": [Color(0.66, 0.60, 0.74), Color(0.24, 0.21, 0.36), 0.75, 0.2, 0.4, 0.1],
	"seren": [Color(0.90, 0.86, 0.94), Color(0.44, 0.41, 0.54), 0.6, 0.12, 0.5, 0.0],
}

static var _mesh := {}
static var _mats := {}

## The painted rock of a world; `far` is for the shapes on the horizon, which are many times larger.
static func rock(w: String, tint: Color, kind: String, far := false) -> ShaderMaterial:
	var key := "%s|%s|%s" % [w, tint.to_html(), far]
	if not _mats.has(key):
		var k: Array = PAINT[w]
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/cliff.gdshader")
		m.set_shader_parameter("surface", Surf.texture(Surf.KINDS[kind]["tex"]))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("pale", k[0])
		m.set_shader_parameter("deep", k[1])
		m.set_shader_parameter("strata", k[2])
		m.set_shader_parameter("bed", k[3] * (0.4 if far else 1.0))
		m.set_shader_parameter("streaks", k[4])
		m.set_shader_parameter("gloss", k[5])
		m.set_shader_parameter("tile", 0.13 if not far else 0.06)
		m.set_shader_parameter("wobble", 1.0 if not far else 0.28)
		_mats[key] = m
	return _mats[key]

var world := ""
var _keep: Array = []
var _path := Callable()

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not ROCK.has(Game.location) or scene.has_node("Cliffs"):
		return
	var c := Cliffs.new()
	c.name = "Cliffs"
	c.world = Game.location
	scene.add_child(c)

static func model(id: String) -> Mesh:
	if not _mesh.has(id):
		var n: Node = (load("res://assets/models/cliffs/%s.glb" % id) as PackedScene).instantiate()
		var mi := (n if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
		_mesh[id] = mi.mesh
		n.free()
	return _mesh[id]

static func path_of(w: String) -> Callable:
	return {"verdance": Terrain.path_distance, "tessaly": Glacier.path_distance, "solenne": Dunes.path_distance,
		"embrys": Ashlands.path_distance, "oriel": Tidelands.path_distance, "kaldra": Foundry.path_distance,
		"meridian": Twilight.path_distance, "haven": Homeland.path_distance, "vesper": Stormfront.path_distance,
		"farthing": Postlands.bare_distance, "jubilee": Fairground.bare_distance}[w]

func _ready() -> void:
	var k: Array = ROCK[world]
	_path = path_of(world)
	for m in Game.markers.values():
		if is_instance_valid(m) and m is Node3D:
			_keep.append((m as Node3D).global_position)
	for g in ["enemy", "npc", "interactable", "updraft", "tether_anchor", "boss", "player", "grind_rail"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is GrindRail:
				var s := 0.0
				while s < n.length:
					_keep.append(n.at(s))
					s += 9.0
			elif n is Node3D:
				_keep.append((n as Node3D).global_position)
	var mat := rock(world, k[1], k[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cliffs" + world)
	var spots := {}
	var body := StaticBody3D.new()
	add_child(body)
	_rim(rng, spots, body)
	_slopes(rng, spots, body, k[4], k[3])
	_mouths(spots)
	_pits(spots)
	var more := Frontier.plan(world)
	if more:
		_ring(rng, spots, body, more)
		_valley(rng, spots, body, more)
		_slopes(rng, spots, body, k[4] / 2, k[3] / 2, more.mid, more.half * 0.78)
	for id in spots:
		Foliage.scatter(self, model(id), spots[id], mat)
	if k[2] != "":
		_horizon(k[2], k[0], k[1])

func _near(p: Vector3, r: float) -> bool:
	for q in _keep:
		if Vector2(p.x - q.x, p.z - q.z).length_squared() < r * r:
			return true
	return false

## The banks of Verdance's log run stay clear. The rock is still counted as placed, so that no other rock moves because of it.
func _spared(p: Vector3) -> bool:
	return world == "verdance" and LogRun.beside(p)

func _put(spots: Dictionary, id: String, t: Transform3D) -> void:
	if _spared(t.origin) or not id.begins_with("wall") and StarFloor.gap(Vector2(t.origin.x, t.origin.z)) < 3.0 * t.basis.x.length():
		return
	if not spots.has(id):
		spots[id] = []
	spots[id].append(RockSolids.seat(id, t, id.begins_with("wall") or id == "pillar"))

func _rim(rng: RandomNumberGenerator, spots: Dictionary, body: StaticBody3D) -> void:
	for row in 2:
		var far: float = [181.0, 193.0][row]
		for side in 4:
			var out := Vector3([0, 1, 0, -1][side], 0, [1, 0, -1, 0][side])
			var along := Vector3(out.z, 0, -out.x)
			var t := -far - 2.0
			while t < far + 2.0:
				var id: String = ["wall_a", "wall_b", "wall_c"][rng.randi() % 3]
				var s := rng.randf_range(0.85, 1.25) * (1.0 if row == 0 else 1.45)
				var p := out * (far + rng.randf_range(-3.0, 2.5)) + along * t
				t += rng.randf_range(10.5, 13.5) * (1.0 if row == 0 else 1.3)
				var y := Terrain.height_at(clampf(p.x, -199, 199), clampf(p.z, -199, 199))
				var front := p - out * 5.0
				if Frontier.in_pass(p.x, p.z, 37.0):
					continue
				if row == 0 and (_near(p, 15.0) or float(_path.call(Vector2(front.x, front.z))) < 9.0):
					continue
				if Terrain.water_level > -50.0 and y < Terrain.water_level + 0.6:
					continue
				# Corners turn to face the middle rather than one side
				var face := atan2(-out.x, -out.z) + rng.randf_range(-0.28, 0.28)
				if absf(p.dot(along)) > far - 14.0:
					face = atan2(-p.x, -p.z)
				var low := Terrain.height_at(clampf(front.x, -199, 199), clampf(front.z, -199, 199))
				var at := Vector3(p.x, minf(minf(y, low + 3.0), _foot(p, face, s) + 1.0) - 1.6, p.z)
				_put(spots, id, Transform3D(Basis(Vector3.UP, face).scaled(Vector3(s, s * rng.randf_range(0.85, 1.25), s)), at))
				if row == 0:
					Build.collider_box(body, Vector3(15.0 * s, 30.0, 6.0 * s),
						at + Vector3(0, 12.0, 0) + Vector3(sin(face), 0, cos(face)) * -2.6, Vector3(0, rad_to_deg(face), 0))

## Where a gorge or a river runs out through the border, the high ground breaks off on both sides of it: rock on those two faces as well,
## in courses, one on top of the other. Its dice are its own, so that no other rock moves because of it.
func _mouths(spots: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mouths" + world)
	for side in 4:
		var out := Vector2([0, 1, 0, -1][side], [1, 0, -1, 0][side])
		var along := Vector2(out.y, -out.x)
		for far: float in [186.0, 197.0]:
			# How much it drops within ten metres, all along this side; rock where that is most
			var drop := PackedFloat32Array()
			for k in 177:
				var q := out * far + along * (k * 2.0 - 176.0)
				drop.append(Terrain.height_at(q.x - along.x * 5.0, q.y - along.y * 5.0) - Terrain.height_at(q.x + along.x * 5.0, q.y + along.y * 5.0))
			for k in range(4, 173):
				if absf(drop[k]) < 14.0 or range(-4, 5).any(func(d): return absf(drop[k + d]) > absf(drop[k]) or (d < 0 and drop[k + d] == drop[k])):
					continue
				var q := out * far + along * (k * 2.0 - 176.0)
				if Frontier.in_pass(q.x, q.y, 45.0) or _near(Vector3(q.x, 0, q.y), 9.0) or float(_path.call(q)) < 8.0:
					continue
				var a := Terrain.height_at(q.x - along.x * 5.0, q.y - along.y * 5.0)
				var b := Terrain.height_at(q.x + along.x * 5.0, q.y + along.y * 5.0)
				var way := along if a > b else -along
				var face := atan2(way.x, way.y)
				var top := maxf(a, b) + rng.randf_range(2.0, 5.0)
				var y := maxf(minf(a, b), Terrain.water_level if Terrain.water_level > -50.0 else -26.0) - 2.0
				var step := 0
				while y < top and step < 6:
					var id: String = ["wall_a", "wall_b", "wall_c"][rng.randi() % 3]
					var high := clampf(top - y, 9.0, 21.0)
					# The higher, the further back
					var stand := q + way * (3.0 - step * 0.9)
					# Not through _put(): these stand on one another, not on the ground
					if not spots.has(id):
						spots[id] = []
					spots[id].append(Transform3D(Basis(Vector3.UP, face + rng.randf_range(-0.15,
						0.15)).scaled(Vector3(rng.randf_range(0.85, 1.05), high / float(TALL[id]), 0.9)),
						Vector3(stand.x, y, stand.y)))
					y += high * 0.82
					step += 1

## The arenas that lie in a pit: rock all round, close behind the edge of the floor, wherever the ground goes up there and there is no way in.
func _pits(spots: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("pits" + world)
	for f in StarFloor._laid:
		if not is_instance_valid(f[0]) or float(f[2]) < 15.0:
			continue
		var c: Vector2 = f[1]
		var r := float(f[2]) + 3.6
		var n := int(TAU * r / 8.6)
		for k in n:
			var a := (k + rng.randf_range(-0.12, 0.12)) * TAU / n
			var out := Vector2(sin(a), cos(a))
			var side := Vector2(out.y, -out.x)
			var q := c + out * r
			var low := Terrain.height_at(c.x + out.x * (r - 4.6), c.y + out.y * (r - 4.6))
			var up := INF
			for t: float in [-7.5, 0.0, 7.5]:
				var h := q + out * 5.0 + side * t
				up = minf(up, Terrain.height_at(h.x, h.y) - low)
			if up < 5.0 or float(_path.call(q)) < 8.0 or _near(Vector3(q.x, 0, q.y), 5.0):
				continue
			var id: String = ["wall_a", "wall_b", "wall_c"][rng.randi() % 3]
			if not spots.has(id):
				spots[id] = []
			spots[id].append(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y) + rng.randf_range(-0.12, 0.12)).scaled(
				Vector3(rng.randf_range(0.68, 0.8), minf(up + rng.randf_range(0.6, 3.4), 24.0) / float(TALL[id]),
				rng.randf_range(0.42, 0.52))), Vector3(q.x, low - 1.0, q.y)))

## The same two rows round the land beyond the pass, which is a rounded square.
func _ring(rng: RandomNumberGenerator, spots: Dictionary, body: StaticBody3D, more: Frontier.Plan) -> void:
	for row in 2:
		var share: float = [0.875, 0.975][row]
		var t := 0.0
		while t < TAU:
			var s := rng.randf_range(0.85, 1.25) * (1.0 if row == 0 else 1.65)
			var c := cos(t)
			var d := sin(t)
			var r := more.half * share / pow(c * c * c * c + d * d * d * d, 0.25)
			t += rng.randf_range(10.5, 13.5) * (1.0 if row == 0 else 1.3) / r
			var q := more.world_at(c * r, d * r)
			var way := (more.mid - q).normalized()
			q += way * rng.randf_range(-3.0, 2.5)
			var front := q + way * 8.0
			if Frontier.in_pass(q.x, q.y, 37.0) or (row == 0 and (_near(Vector3(q.x, 0, q.y), 13.0) or float(_path.call(front)) < 8.0)):
				continue
			var y := Terrain.height_at(q.x, q.y)
			if Terrain.water_level > -50.0 and y < Terrain.water_level + 0.6:
				continue
			var face := atan2(way.x, way.y) + rng.randf_range(-0.28, 0.28)
			var at := Vector3(q.x, minf(minf(y, Terrain.height_at(front.x, front.y) + 0.8), _foot(Vector3(q.x, 0, q.y), face, s) + 1.0) - 1.6, q.y)
			_put(spots, ["wall_a", "wall_b", "wall_c"][rng.randi() % 3],
				Transform3D(Basis(Vector3.UP, face).scaled(Vector3(s, s * rng.randf_range(0.85, 1.25), s)), at))
			if row == 0:
				Build.collider_box(body, Vector3(15.0 * s, 30.0, 6.0 * s),
					at + Vector3(0, 12.0, 0) + Vector3(sin(face), 0, cos(face)) * -2.6, Vector3(0, rad_to_deg(face), 0))

## The lowest ground under a slab of rock: it stands on that, so that no end of it is left hanging.
func _foot(p: Vector3, face: float, s: float) -> float:
	var along := Vector3(cos(face), 0, -sin(face))
	var out := Vector3(sin(face), 0, cos(face))
	var low := INF
	for k: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		for d: float in [-1.5, 2.5]:
			var q := p + along * k * s + out * d * s
			low = minf(low, Terrain.height_at(q.x, q.z))
	return low

## How the rock runs through the pass on one side of the road: along the old wall, round the corner, through, and round into the new.
## Each is how far out from the middle of the old world, and how far from the road.
const VALLEY := [Vector2(170, 52), Vector2(175, 40), Vector2(183, 32), Vector2(193, 28), Vector2(204, 27), Vector2(214, 29), Vector2(222, 35), Vector2(229, 45)]
const TALL := {"wall_a": 17.8, "wall_b": 14.0, "wall_c": 20.6}

func _valley(rng: RandomNumberGenerator, spots: Dictionary, body: StaticBody3D, more: Frontier.Plan) -> void:
	for side: float in [-1.0, 1.0]:
		var line := Curve2D.new()
		for v in VALLEY:
			line.add_point(v)
		for row in 2:
			var t := 3.0
			while t < line.get_baked_length():
				var s := rng.randf_range(0.85, 1.12) * (1.0 if row == 0 else 1.35)
				var at := line.sample_baked(t)
				var way := (line.sample_baked(t + 2.0) - line.sample_baked(t - 2.0)).normalized()
				# Square to the line, looking in at the road
				var into := Vector2(way.y, -way.x)
				if into.y > 0.0:
					into = -into
				at -= into * (0.0 if row == 0 else 9.0)
				t += rng.randf_range(9.0, 11.0) * s
				var q := more.out * at.x + more.side.abs() * (at.y * side + more.gate_mid(at.x))
				var look := more.out * into.x + more.side.abs() * into.y * side
				if row == 0 and (_near(Vector3(q.x, 0, q.y), 10.0) or float(_path.call(q + look * 8.0)) < 6.0):
					continue
				if Terrain.water_level > -50.0 and Terrain.height_at(q.x, q.y) < Terrain.water_level + 0.6:
					continue
				var face := atan2(look.x, look.y) + rng.randf_range(-0.2, 0.2)
				var foot := _foot(Vector3(q.x, 0, q.y), face, s)
				var back := Terrain.height_at(q.x - look.x * 9.0, q.y - look.y * 9.0)
				var piece: String = ["wall_a", "wall_b", "wall_c"][rng.randi() % 3]
				var up := clampf(back - foot + rng.randf_range(4.0, 9.0), 13.0, 44.0) / float(TALL[piece])
				var stand := Vector3(q.x, foot - 1.2, q.y)
				_put(spots, piece, Transform3D(Basis(Vector3.UP, face).scaled(Vector3(s, up, s)), stand))
				if row == 0:
					Build.collider_box(body, Vector3(14.0 * s, 34.0, 6.0 * s),
						stand + Vector3(0, 13.0, 0) + Vector3(look.x, 0, look.y) * -2.6, Vector3(0, rad_to_deg(face), 0))

func _slopes(rng: RandomNumberGenerator, spots: Dictionary, body: StaticBody3D, crags: int, pillars: int, mid := Vector2.ZERO, half := 168.0) -> void:
	var made := []
	var c := 0
	var sl := 0
	var w := 0
	# Sheer drops first, in order, so that none is left as a bare bank
	for gx in range(int(mid.x - half), int(mid.x + half) + 1, 8):
		for gz in range(int(mid.y - half), int(mid.y + half) + 1, 8):
			if w >= 70:
				break
			# What is cheap to ask comes first: the lie of the land takes five heights
			if Frontier.in_pass(gx, gz, 42.0) or float(_path.call(Vector2(gx, gz))) < 6.5 or _near(Vector3(gx, 0, gz), 8.0):
				continue
			var gy := Terrain.height_at(gx, gz)
			if gy < -40.0 or (Terrain.water_level > -50.0 and gy < Terrain.water_level + 0.8):
				continue
			var gg := Vector2(Terrain.height_at(gx + 2.0, gz) - Terrain.height_at(gx - 2.0, gz),
				Terrain.height_at(gx, gz + 2.0) - Terrain.height_at(gx, gz - 2.0)) / 4.0
			if gg.length() < 1.35:
				continue
			var gp := Vector3(gx, gy, gz)
			_face(spots, rng, gx, gz, gg)
			w += 1
			made.append(gp)
	var spare := w + 24
	for i in 5200:
		if c >= crags and sl >= 70:
			break
		var x := mid.x + rng.randf_range(-half, half)
		var z := mid.y + rng.randf_range(-half, half)
		if Frontier.in_pass(x, z, 11.0) or float(_path.call(Vector2(x, z))) < 7.5 or _near(Vector3(x, 0, z), 9.0):
			continue
		var y := Terrain.height_at(x, z)
		if y < -40.0 or (Terrain.water_level > -50.0 and y < Terrain.water_level + 0.8) or (Frontier.here and Frontier.here.is_bare(x, z)):
			continue
		var p := Vector3(x, y, z)
		var close := false
		for q in made:
			if p.distance_to(q) < 7.0:
				close = true
				break
		if close:
			continue
		var g := Vector2(Terrain.height_at(x + 2.0, z) - Terrain.height_at(x - 2.0, z), Terrain.height_at(x, z + 2.0) - Terrain.height_at(x, z - 2.0)) / 4.0
		var steep := g.length()
		if steep < 0.3:
			continue
		var face := atan2(-g.x, -g.y) + rng.randf_range(-0.5, 0.5)
		if steep > 1.0 and w < spare:
			_face(spots, rng, x, z, g)
			w += 1
			made.append(p)
			continue
		if steep > 0.6 and c < crags:
			var s := rng.randf_range(0.7, 1.7)
			_put(spots, "crag", Transform3D(Basis(Vector3.UP, face).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), p - Vector3(0, 0.9 * s, 0)))
			c += 1
			made.append(p)
		elif steep <= 0.6 and sl < 70:
			var s := rng.randf_range(0.5, 1.3)
			var up := Vector3(-g.x, 1.0, -g.y).normalized()
			_put(spots, "slabs", Transform3D((Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP,
				rng.randf() * TAU)).scaled(Vector3.ONE * s), p - Vector3(0, 0.35 * s, 0)))
			sl += 1
			made.append(p)
	for i in 400:
		if pillars <= 0:
			break
		var x := mid.x + rng.randf_range(-half, half) * 0.95
		var z := mid.y + rng.randf_range(-half, half) * 0.95
		var y := Terrain.height_at(x, z)
		var p := Vector3(x, y, z)
		if y < -40.0 or (Terrain.water_level > -50.0 and y < Terrain.water_level + 0.5) or float(_path.call(Vector2(x,
				z))) < 13.0 or _near(p, 22.0) or (Frontier.here and Frontier.here.is_bare(x, z)):
			continue
		var s := rng.randf_range(0.6, 1.25)
		_put(spots, "pillar", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p - Vector3(0, 0.8, 0)))
		_keep.append(p)
		pillars -= 1

## A piece of cliff set into a steep place, looking out over the low side.
func _face(spots: Dictionary, rng: RandomNumberGenerator, x: float, z: float, g: Vector2) -> void:
	var steep := g.length()
	var clear := StarFloor.beyond(Vector2(x, z), 7.5)
	x = clear.x
	z = clear.y
	var low := Terrain.height_at(x - g.x / steep * 6.0, z - g.y / steep * 6.0)
	var high := Terrain.height_at(x + g.x / steep * 5.0, z + g.y / steep * 5.0)
	var sc := (clampf(high - low, 4.0, 22.0) + 1.5) / 13.0
	var turn := atan2(-g.x, -g.y) + rng.randf_range(-0.16, 0.16)
	var piece: String = ["wall_a", "wall_b", "wall_c"][rng.randi() % 3]
	var tall := sc * 0.85
	if Frontier.inside(x, z):
		# The tops out here are for landing on: no rock may stand up over the edge
		tall = (clampf(high - low, 3.0, 40.0) + 0.8 - rng.randf_range(0.15, 1.3)) / float(TALL[piece])
	var size := Vector3(clampf(sc, 0.45, 0.9), tall, clampf(sc, 0.4, 0.8))
	# Narrower where its ends would stand in the road
	var along := Vector2(cos(turn), -sin(turn))
	var out := Vector2(sin(turn), cos(turn))
	for pass_ in 4:
		if pass_ == 3:
			return                 # no room for one here at all
		var gap := INF
		for a: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
			for b: float in [0.0, 6.0]:
				var end := Vector2(x, z) + along * a * size.x + out * b * size.z
				gap = minf(gap, minf(float(_path.call(end)), StarFloor.gap(end) + 2.0))
		if gap > 2.4:
			break
		size *= Vector3(0.72, 1.0, 0.8)
	_put(spots, piece, Transform3D(Basis(Vector3.UP, turn).scaled(size), Vector3(x, low - 0.8, z)))

## Anything big, plain and far away becomes a mountain or a mesa of the same size. Rooms kept out there (Tessaly's Vault) are
## left alone: there is always a marker, a person or an enemy in them, and they lie further off than any scenery does.
func _horizon(shape: String, kind: String, tint: Color) -> void:
	var found := []
	var todo: Array = get_parent().get_children()
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n == self or n is CanvasLayer or n is Player or n is Frontier:
			continue
		var mi := n as MeshInstance3D
		if mi and mi.visible and mi.mesh and not (mi.mesh is SphereMesh and mi.scale.y > mi.scale.x * 0.6 or mi.mesh is TorusMesh or mi.mesh is QuadMesh or mi.mesh is PlaneMesh) and mi.name != "Dome":
			var box := mi.global_transform * mi.get_aabb()
			var mid := box.get_center()
			var way := maxf(absf(mid.x), absf(mid.z))
			if (way > 206.0 or Vector2(mid.x, mid.z).length() > 240.0) and way < 900.0 and box.size.y > 10.0 and maxf(box.size.x,
					box.size.z) > 8.0 and box.size.x < 260.0 and box.size.z < 260.0 and box.position.y < 130.0 and (not _near(mid,
					90.0) or (n.get_parent() == get_parent() and way < 420.0)):
				# Stacked pieces are one hill
				var joined := false
				for f in found:
					var fc: Vector3 = (f[1] as AABB).get_center()
					if Vector2(fc.x - mid.x, fc.z - mid.z).length() < 9.0:
						f[1] = (f[1] as AABB).merge(box)
						(f[0] as Array).append(mi)
						joined = true
						break
				if not joined:
					found.append([[mi], box])
				continue
		for c in n.get_children():
			if c is Node3D and not (c is GPUParticles3D):
				todo.append(c)
	if found.is_empty():
		return
	var m := model(shape)
	var own := m.get_aabb()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("horizon" + world)
	var list := []
	for f in found:
		var b: AABB = f[1]
		for piece in f[0]:
			(piece as MeshInstance3D).visible = false
		# Not where the new land is: a mountain would stand in the middle of it
		if Frontier.inside(b.get_center().x, b.get_center().z, 1.12):
			continue
		var wide := maxf(b.size.x, b.size.z) * 1.12
		var s := Vector3(wide / own.size.x, b.size.y * rng.randf_range(0.95, 1.2) / own.size.y, wide / own.size.z * 0.85)
		var at := b.get_center()
		var turn := rng.randf() * TAU
		# Drawn out too far it would look like wax: a tall one stands in tiers, each narrower than the one it stands on
		var tiers := clampi(ceili(s.y / s.x / 2.2), 1, 5)
		var foot := b.position.y - 2.0
		for k in tiers:
			var q := Vector3(s.x * (1.0 - 0.17 * k), s.y / tiers * 1.05, s.z * (1.0 - 0.17 * k))
			list.append(Transform3D(Basis(Vector3.UP, turn + k * 1.9).scaled(q), Vector3(at.x, foot - own.position.y * q.y, at.z)))
			foot += s.y / tiers * own.size.y * 0.97
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi2 := MultiMeshInstance3D.new()
	mi2.multimesh = mm
	mi2.material_override = rock(world, tint, kind, true)
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi2)
