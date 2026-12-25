class_name Banks
extends Node3D
## What grows and lies where land meets water: cattails standing in the shallows, stones along the edge, and lilies where the water is
## calm. It finds the waterline itself, a little at a time after the level has settled, and leaves bridges, jetties and paths alone.

const STEP := 2.6

var _mid := Vector2.ZERO
var _half := 188.0
var _level := 0.0
var _path := Callable()
var _calm := Callable()
var _rng := RandomNumberGenerator.new()

## opts: mid, half (the square to look in), path (how far it is to a path), calm (whether lilies may lie at a place)
static func add_to(parent: Node3D, level: float, opts := {}) -> Banks:
	var b := Banks.new()
	b.name = "Banks"
	b._level = level
	b._mid = opts.get("mid", Vector2.ZERO)
	b._half = opts.get("half", 188.0)
	b._path = opts.get("path", Callable())
	b._calm = opts.get("calm", Callable())
	b._rng.seed = int(level * 100.0) + int(b._mid.x) + 77
	parent.add_child(b)
	return b

func _ready() -> void:
	for i in 4:
		await get_tree().physics_frame
	if is_inside_tree():
		_find()

func _find() -> void:
	var n := int(_half * 2.0 / STEP)
	var row := PackedFloat32Array()
	var last := PackedFloat32Array()
	row.resize(n + 1)
	var edge: Array[Vector2] = []
	var wide: Array[Vector2] = []
	Chores.begin()
	for iz in n + 1:
		last = row.duplicate()
		for ix in n + 1:
			var x := _mid.x - _half + ix * STEP
			var z := _mid.y - _half + iz * STEP
			var h := Terrain.height_at(x, z) - _level
			row[ix] = h
			if ix > 0 and (row[ix - 1] < 0.0) != (h < 0.0):
				edge.append(Vector2(x - STEP * h / (h - row[ix - 1]), z))
			if iz > 0 and (last[ix] < 0.0) != (h < 0.0):
				edge.append(Vector2(x, z - STEP * h / (h - last[ix])))
			if h < -0.5 and h > -2.4:
				wide.append(Vector2(x, z))
			if ix % 8 == 0 and Chores.due():
				await get_tree().process_frame
				if not is_inside_tree():
					return
				Chores.begin()
	var spots := {"cattail": [], "pebbles": [], "lily": [], "grass": [], "fern": []}
	var tints := {"cattail": [], "pebbles": [], "lily": [], "grass": [], "fern": []}
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.035
	var space := get_world_3d().direct_space_state
	for q in edge:
		if Chores.due():
			await get_tree().process_frame
			if not is_inside_tree():
				return
			Chores.begin()
			space = get_world_3d().direct_space_state
		if _path.is_valid() and float(_path.call(q)) < 3.2 or not _open(space, q):
			continue
		var thick := noise.get_noise_2d(q.x, q.y)
		# Reeds stand together, with open bank between one bed and the next
		if thick > -0.05:
			for k in 3 + int((thick + 0.05) * 13.0):
				var at := q + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 2.0
				var deep := _level - Terrain.height_at(at.x, at.y)
				if deep > -0.2 and deep < 0.95:
					_put(spots["cattail"], tints["cattail"], at, -deep - 0.05, _rng.randf_range(0.75, 1.25), Color(1, 1, 1) * _rng.randf_range(0.85, 1.12))
		# Stones in heaps and gaps, a few of them big
		var stony := noise.get_noise_2d(q.x * 2.6 - 500.0, q.y * 2.6)
		if stony > -0.04:
			for k in 2 + int(stony * 7.0):
				var at := q + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * 1.9
				var h := Terrain.height_at(at.x, at.y) - _level
				if h > -0.6 and h < 0.7:
					_put(spots["pebbles"], tints["pebbles"], at, h - 0.05, lerpf(0.6, 2.9, pow(_rng.randf(), 2.5)),
						Color(0.76, 0.74, 0.7) * _rng.randf_range(0.72, 1.1))
		# Long grass and ferns hang over the top of the bank
		for k in 4:
			var at := q + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 2.6)
			var h := Terrain.height_at(at.x, at.y) - _level
			if h > 0.12 and h < 1.9:
				var id := "fern" if _rng.randf() < 0.1 else "grass"
				_put(spots[id], tints[id], at, h - 0.06, _rng.randf_range(0.6, 1.0) if id == "fern" else _rng.randf_range(1.1, 2.0),
					Color(0.86, 0.95, 0.8) * _rng.randf_range(0.8, 1.05))
	for q in wide:
		if _calm.is_valid() and not _calm.call(q) or noise.get_noise_2d(q.x * 1.4 + 300.0, q.y * 1.4) < 0.22 or _rng.randf() > 0.3 or not _open(space, q):
			continue
		_put(spots["lily"], tints["lily"], q + Vector2(_rng.randf(), _rng.randf()) * 1.5, 0.06, _rng.randf_range(0.8, 1.5),
			Color(1, 1, 1) * _rng.randf_range(0.88, 1.08))
	for id: String in spots:
		if not spots[id].is_empty():
			Foliage.scatter(self, Foliage.plant(id), spots[id], Foliage.make_material(0.0,
				{"cattail": 0.07, "grass": 0.12, "fern": 0.06}.get(id, 0.0)), tints[id], id == "cattail", 95.0, true)
	set_meta("made", [spots["cattail"].size(), spots["pebbles"].size(), spots["lily"].size()])

func _put(to: Array, tints: Array, at: Vector2, up: float, s: float, tint: Color) -> void:
	to.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.9, 1.15), s)), Vector3(at.x, _level + up, at.y)))
	tints.append(tint)

## Nothing built over it: no bridge, no jetty, no hut on legs.
func _open(space: PhysicsDirectSpaceState3D, q: Vector2) -> bool:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, _level + 12.0, q.y), Vector3(q.x, _level - 0.4, q.y), 1))
	return hit.is_empty() or absf(hit["position"].y - Terrain.height_at(q.x, q.y)) < 0.4
