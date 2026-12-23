class_name Wilds
extends Node3D
## The open country between the places: hoodoos and arches of the world's own rock, basalt columns, burnt trees, cacti, drifts.
## They go in last, where nothing else has been put, well off the roads, and are drawn in batches. Always in the same spots.

## [shape, how many, smallest, largest, room it needs, what it is made of]
const COUNTRY := {
	"verdance": [["arch", 2, 0.8, 1.0, 10.0, "rock"], ["hoodoo", 7, 0.4, 0.75, 4.0, "rock"]],
	"haven": [["arch", 2, 0.8, 1.05, 10.0, "rock"], ["hoodoo", 7, 0.4, 0.8, 4.0, "rock"]],
	"tessaly": [["arch", 2, 0.85, 1.1, 10.0, "rock"], ["shards", 26, 0.8, 1.9, 2.4, "ice"], ["drift", 70, 0.7, 1.7, 4.5, "snow"]],
	"solenne": [["arch", 3, 0.85, 1.25, 11.0, "rock"], ["hoodoo", 11, 0.6, 1.15, 4.6, "rock"], ["cactus", 46, 0.7, 1.25, 2.0, "cactus"]],
	"embrys": [["arch", 2, 0.85, 1.15, 10.0, "rock"], ["basalt", 24, 0.7, 1.7, 4.4, "basalt"], ["shards", 30, 0.7, 1.7, 2.4, "glass"],
	["bare_tree", 34, 0.9, 1.7, 2.6, "burnt"], ["drift", 26, 0.7, 1.5, 4.5, "ash"]],
	"oriel": [["arch", 3, 0.75, 1.1, 10.0, "rock"], ["hoodoo", 8, 0.5, 0.95, 4.4, "rock"]],
	"kaldra": [["arch", 3, 0.9, 1.3, 11.0, "rock"], ["hoodoo", 15, 0.6, 1.25, 4.8, "rock"], ["bare_tree", 18, 0.9, 1.6, 2.6, "dry"]],
	"meridian": [["arch", 2, 0.85, 1.1, 10.0, "rock"], ["hoodoo", 10, 0.6, 1.1, 4.6, "rock"], ["shards", 22, 0.7, 1.6, 2.4, "dusk"],
	["bare_tree", 14, 0.9, 1.5, 2.6, "pale"]],
	"vesper": [["arch", 2, 0.85, 1.1, 10.0, "rock"], ["hoodoo", 12, 0.6, 1.2, 4.6, "rock"], ["bare_tree", 18, 0.7, 1.2, 2.4, "glazed"]],
	"farthing": [["arch", 2, 0.8, 1.05, 10.0, "rock"], ["hoodoo", 6, 0.45, 0.85, 4.2, "rock"]],
}
const SHAPES := 3

const NEAR_HOUSES := 13.0       # nothing wild grows in the streets

var world := ""
var _houses: Array[Vector2] = []

static func add_to(scene: Node) -> void:
	if scene == null or not COUNTRY.has(Game.location) or not scene.has_node("Dressing") or scene.has_node("Wilds"):
		return
	var g := Wilds.new()
	g.name = "Wilds"
	g.world = Game.location
	scene.add_child(g)

static func stuff(of: String, world_: String) -> Material:
	match of:
		"rock":
			var k: Array = Cliffs.ROCK[world_]
			return Cliffs.rock(world_, k[1], k[0])
		"basalt": return Surf.make("basalt", Color(0.2, 0.16, 0.17), 0.7, 0.0, {"model": true, "dress": 0.7, "wear": 0.7, "tile": 0.35})
		"glass": return Surf.make("ice", Color(0.17, 0.1, 0.15), 0.2, 0.0,
			{"model": true, "wear": 1.0, "rim": 1.0, "wear_tint": Color(0.86, 0.46, 0.32), "glow": Color(0.5, 0.1, 0.05),
			"glow_energy": 0.12})
		"ice": return Surf.make("ice", Color(0.42, 0.66, 0.9), 0.14, 0.1,
			{"model": true, "dress": 0.45, "wear": 0.6, "rim": 0.7, "wear_tint": Color(0.85, 0.95, 1.0), "glow": Color(0.12, 0.3, 0.5),
			"glow_energy": 0.35})
		"dusk": return Surf.make("ice", Color(0.5, 0.34, 0.72), 0.16, 0.1,
			{"model": true, "wear": 0.6, "rim": 0.7, "wear_tint": Color(0.95, 0.8, 1.0), "glow": Color(0.4, 0.22, 0.62),
			"glow_energy": 0.5})
		"burnt": return Surf.make("bark", Color(0.07, 0.055, 0.055), 0.85, 0.0, {"model": true, "dress": 0.5, "tint2": Color(0.3, 0.1, 0.05, 0.7)})
		"dry": return Surf.make("bark", Color(0.5, 0.36, 0.26), 0.9, 0.0, {"model": true, "tint2": Color(0.4, 0.22, 0.15, 0.6)})
		"pale": return Surf.make("bark", Color(0.62, 0.55, 0.62), 0.85, 0.0, {"model": true, "tint2": Color(0.36, 0.28, 0.42, 0.6)})
		"glazed": return Surf.make("bark", Color(0.2, 0.17, 0.18), 0.5, 0.0, {"model": true, "tint2": Color(0.22, 0.3, 0.16, 0.8)})
		"cactus": return Surf.make("skin", Color(0.4, 0.52, 0.32), 0.85, 0.0, {"model": true, "tint2": Color(0.96, 0.36, 0.46, 1.0), "rim": 0.35})
		"snow": return Surf.make("snow", Color(0.9, 0.94, 1.0), 0.85, 0.0, {"model": true, "tile": 0.25, "vary": 0.25})
		"ash": return Surf.make("sand", Color(0.36, 0.3, 0.3), 0.95, 0.0, {"model": true, "tile": 0.25, "vary": 0.4})
	return Surf.make("rock", Color.GRAY)

func _ready() -> void:
	var d := get_parent().get_node("Dressing") as Dressing
	while is_inside_tree() and is_instance_valid(d) and not d.finished:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	for k in 3:
		await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("wilds" + world)
	var plan := Frontier.plan(world)
	for h in get_tree().get_nodes_in_group("house"):
		if h is Node3D:
			_houses.append(Vector2(h.global_position.x, h.global_position.z))
	var body := StaticBody3D.new()
	add_child(body)
	for g in COUNTRY[world]:
		var spots := []
		for k in SHAPES:
			spots.append([])
		var tries := 0
		var n := 0
		while n < int(g[1]) and tries < int(g[1]) * 40:
			tries += 1
			if tries % 60 == 0:
				await get_tree().physics_frame
				if not is_inside_tree():
					return
			var p := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170))
			var s := rng.randf_range(g[2], g[3])
			var yaw := rng.randf() * TAU
			var k := n % SHAPES
			var at := _room(d, p, float(g[4]) * s, String(g[0]), plan)
			if at == Vector3.INF:
				continue
			n += 1
			var t := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at)
			if g[0] == "drift":
				t.basis = Basis(Quaternion(Vector3.UP, _slope(p))) * t.basis
			spots[k].append(t)
			_block(body, String(g[0]), t, s)
			d.placed.append(Vector3(p.x, p.y, float(g[4]) * s))
		for k in SHAPES:
			if not spots[k].is_empty():
				var far := {"drift": 85.0, "shards": 130.0, "cactus": 130.0, "bare_tree": 170.0}.get(g[0], 0.0) as float
				Foliage.scatter(self, Carve.get_mesh(g[0], k), spots[k], stuff(g[5], world), [], g[0] != "drift", far, true)

## Ground that a pastime needs open, though there may be nothing to see on it.
func _spoken_for(p: Vector2, r: float) -> bool:
	match world:
		"solenne":
			if DuneDig.on(p):
				return true
			var dig := get_parent().get_node_or_null("DuneDig") as DuneDig
			return dig != null and dig.sites.any(func(s): return Vector2(s.x, s.z).distance_to(p) < r + 4.0)
		"farthing": return TallOrder.on(p, r + 2.0)
		"verdance": return LogRun.beside(Vector3(p.x, 0, p.y))
		"kaldra": return p.distance_to(BigMagnet.SPOT) < r + 15.0
	return false

func _slope(p: Vector2) -> Vector3:
	var e := 1.6
	return Vector3(Terrain.height_at(p.x - e, p.y) - Terrain.height_at(p.x + e, p.y), 2.0 * e,
		Terrain.height_at(p.x, p.y - e) - Terrain.height_at(p.x, p.y + e)).normalized()

## The ground there, if it is open, fairly level, and nothing of anybody's is near. Otherwise INF.
func _room(d: Dressing, p: Vector2, r: float, kind: String, plan) -> Vector3:
	var h := Terrain.height_at(p.x, p.y)
	if h < -40.0 or Terrain.water_level > -50.0 and h < Terrain.water_level + 0.7:
		return Vector3.INF
	if _spoken_for(p, r) or kind != "drift" and _houses.any(func(h): return h.distance_to(p) < r + NEAR_HOUSES):
		return Vector3.INF
	var off: float = d._path.call(p)
	if off < r + (4.5 if kind != "drift" else 1.5) or (plan and Frontier.in_pass(p.x, p.y, 20.0)):
		return Vector3.INF
	var low := h
	var high := h
	for j in 8:
		var a := j * TAU / 8.0
		var q := Terrain.height_at(p.x + sin(a) * r * 0.8, p.y + cos(a) * r * 0.8)
		low = minf(low, q)
		high = maxf(high, q)
	if high - low > (1.0 if kind == "drift" else 0.6 + r * 0.28):
		return Vector3.INF
	var at := Vector3(p.x, h, p.y)
	if not d._clear_of_people(at, r + (3.0 if kind != "drift" else 0.0)):
		return Vector3.INF
	var ask := PhysicsShapeQueryParameters3D.new()
	var can := CylinderShape3D.new()
	can.radius = r
	can.height = 5.0
	ask.shape = can
	ask.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, high + 3.1, p.y))
	if not get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty():
		return Vector3.INF
	return Vector3(p.x, low + (h - low) * 0.4 if kind != "drift" else h, p.y)

func _block(body: StaticBody3D, kind: String, t: Transform3D, s: float) -> void:
	match kind:
		"hoodoo": Build.collider_cyl(body, 1.55 * s, 9.0 * s, t.origin + Vector3(0, 4.4 * s, 0))
		"basalt": Build.collider_cyl(body, 2.0 * s, 4.4 * s, t.origin + Vector3(0, 1.6 * s, 0))
		"shards": Build.collider_cyl(body, 0.75 * s, 2.2 * s, t.origin + Vector3(0, 1.0 * s, 0))
		"bare_tree": Build.collider_cyl(body, 0.34 * s, 3.4 * s, t.origin + Vector3(0, 1.6 * s, 0))
		"cactus": Build.collider_cyl(body, 0.5 * s, 3.4 * s, t.origin + Vector3(0, 1.6 * s, 0))
		"arch":
			for i in 15:
				var u := i / 14.0
				var c := CollisionShape3D.new()
				var ball := SphereShape3D.new()
				ball.radius = lerpf(1.2, 2.4, pow(absf(u - 0.5) * 2.0, 2.2)) * s
				c.shape = ball
				body.add_child(c)
				c.position = t * Carve._bow(u)
