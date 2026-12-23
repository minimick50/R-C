class_name GroundCover
extends Node3D
## Grass, flowers and pebbles over open ground, laid a patch at a time once the level's collision is ready. Each spot is
## checked with a ray, so nothing sprouts through floors, roads or buildings. Purely decoration: no collision.

const PATCH := 32.0

## [plant, how many per patch, smallest, largest, steepest ground (normal y), colours]
const MIX := {
	"verdance": [["grass", 34, 0.8, 1.5, 0.78, [Color(1, 1, 1), Color(0.88, 1.0, 0.86), Color(1.1, 1.05, 0.82)]],
	["pebbles", 4, 0.6, 1.4, 0.7, [Color(0.62, 0.6, 0.55)]], ["flower", 6, 0.35, 0.7, 0.86,
	[Color(1.0, 0.95, 0.75), Color(0.95, 0.7, 0.9), Color(0.7, 0.8, 1.0)]]],
	"haven": [["grass", 34, 0.8, 1.5, 0.78, [Color(1, 1, 1), Color(0.9, 1.0, 0.86), Color(1.1, 1.06, 0.8)]],
	["pebbles", 4, 0.6, 1.4, 0.7, [Color(0.62, 0.6, 0.56)]], ["flower", 8, 0.35, 0.7, 0.86,
	[Color(1.0, 0.86, 0.4), Color(1.0, 0.96, 0.9), Color(0.95, 0.55, 0.5)]]],
	"tessaly": [["pebbles", 7, 0.7, 2.0, 0.7, [Color(0.72, 0.8, 0.95)]], ["grass_mint", 7, 0.7, 1.2, 0.85, [Color(0.8, 0.95, 1.15)]]],
	"solenne": [["grass_dry", 26, 0.8, 1.7, 0.8, [Color(1, 1, 1), Color(1.0, 0.86, 0.7)]],
	["pebbles", 12, 0.7, 2.2, 0.65, [Color(0.85, 0.5, 0.34), Color(0.95, 0.74, 0.5)]]],
	"embrys": [["pebbles", 26, 0.8, 2.6, 0.6, [Color(0.3, 0.23, 0.24), Color(0.42, 0.3, 0.28)]], ["grass_dry", 6, 0.7, 1.1, 0.85, [Color(0.6, 0.32, 0.26)]]],
	"oriel": [["grass_mint", 40, 0.7, 1.3, 0.82, [Color(1, 1, 1), Color(0.85, 1.0, 1.05)]],
	["pebbles", 16, 0.7, 2.0, 0.7, [Color(0.95, 0.86, 0.84), Color(0.75, 0.86, 0.9)]],
	["flower", 12, 0.35, 0.75, 0.86, [Color(1.0, 0.72, 0.6), Color(1.0, 0.93, 0.62), Color(0.86, 0.74, 1.0), Color(1.0, 0.98, 0.95)]],
	["coral", 1, 0.25, 0.6, 0.85, [Color(1, 1, 1), Color(0.75, 1.0, 1.1)]]],
	"kaldra": [["grass_dry", 44, 0.8, 1.7, 0.8, [Color(1.0, 0.62, 0.4), Color(1.05, 0.8, 0.5)]], ["pebbles", 14, 0.7, 2.4, 0.65, [Color(0.6, 0.38, 0.3)]]],
	"meridian": [["grass_dusk", 40, 0.8, 1.5, 0.8, [Color(1, 1, 1), Color(1.1, 0.85, 0.8)]],
	["pebbles", 14, 0.7, 2.2, 0.65, [Color(0.5, 0.42, 0.5)]], ["duskbulb", 2, 0.5, 1.0, 0.86, [Color(1, 1, 1)]]],
	"seren": [["grass_mint", 26, 0.8, 1.4, 0.8, [Color(1, 1, 1), Color(0.9, 1.05, 0.9)]],
	["flower", 9, 0.4, 0.8, 0.86, [Color(1.0, 0.75, 0.85), Color(0.85, 0.92, 1.0), Color(1.0, 0.95, 0.7)]]],
	"farthing": [["grass", 30, 0.9, 1.7, 0.78, [Color(2.0, 1.05, 0.7), Color(1.7, 1.1, 0.7), Color(2.2, 0.8, 0.6)]],
	["grass_dry", 18, 1.0, 1.9, 0.78, [Color(1, 1, 1), Color(1.1, 0.85, 0.6)]],
	["flower", 5, 0.4, 0.7, 0.84, [Color(1.0, 0.45, 0.35), Color(0.6, 0.75, 1.0), Color(1.0, 0.95, 0.8)]],
	["pebbles", 4, 0.6, 1.4, 0.7, [Color(0.75, 0.66, 0.55)]]],
	"jubilee": [["grass", 14, 0.55, 0.95, 0.8, [Color(0.55, 1.0, 0.95), Color(0.7, 1.0, 0.85)]],
	["flower", 7, 0.4, 0.7, 0.86, [Color(1.0, 0.6, 0.75), Color(1.0, 0.85, 0.5), Color(0.7, 0.75, 1.0)]],
	["pebbles", 2, 0.5, 1.0, 0.7, [Color(0.7, 0.64, 0.72)]]],
	"vesper": [["pebbles", 26, 0.7, 2.4, 0.65, [Color(0.5, 0.46, 0.5), Color(0.62, 0.45, 0.42)]], ["grass", 16, 0.7, 1.2, 0.84, [Color(0.75, 0.85, 0.9)]]],
}

var world := ""
var path_distance := Callable()
var half := 188.0
var mid := Vector2.ZERO

static func add_to(parent: Node3D, p_world: String, p_path := Callable(), p_mid := Vector2.ZERO, p_half := 188.0, land: MeshInstance3D = null) -> void:
	if not MIX.has(p_world):
		return
	var g := GroundCover.new()
	g.mid = p_mid
	g.half = p_half
	g.world = p_world
	g.path_distance = p_path
	parent.add_child(g)
	Meadow.add_to.call_deferred(parent, p_world, p_path, land)

var _rng := RandomNumberGenerator.new()
var _mats := {}
var _jobs: Array = []            # [corner of the patch, which plant], nearest first
var _next := 0
var _tries := 0                  # how far into the job in hand
var _spots: Array = []
var _tints: Array = []
var _wait := 3

func _ready() -> void:
	_rng.seed = hash(world) + int(mid.x)
	for e in MIX[world]:
		_mats[e[0]] = Foliage.make_material(0.7 if e[0] == "duskbulb" else 0.0, 0.0 if e[0] in ["pebbles", "coral"] else 0.5,
			0.0 if e[0] in ["pebbles", "coral"] else 1.1)

## Nearest patches first.
func _plan() -> void:
	var centre := Vector3.ZERO
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl:
		centre = pl.global_position
	var patches := []
	var n := int(half * 2.0 / PATCH)
	for x in n:
		for z in n:
			patches.append(mid + Vector2(-half + x * PATCH, -half + z * PATCH))
	patches.sort_custom(func(a, b): return a.distance_squared_to(Vector2(centre.x, centre.z)) < b.distance_squared_to(Vector2(centre.x, centre.z)))
	for p in patches:
		for e in MIX[world]:
			_jobs.append([p, e])

## A little every frame, out of the allowance that everything behind the scenes shares, so it is never noticed.
func _process(_delta: float) -> void:
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_plan()
		return
	var thin: float = [0.35, 0.7, 1.0][Game.quality]
	var space := get_world_3d().direct_space_state
	Chores.begin()
	while _next < _jobs.size():
		var p: Vector2 = _jobs[_next][0]
		var e: Array = _jobs[_next][1]
		while _tries < int(ceil(e[1] * thin)):
			if _tries % 4 == 0 and Chores.due():
				return
			_tries += 1
			_try(space, p, e)
		if not _spots.is_empty():
			Foliage.scatter(self, Foliage.plant(e[0]), _spots, _mats[e[0]], _tints, false, 62.0 if e[0] != "coral" else 90.0)
		_spots = []
		_tints = []
		_tries = 0
		_next += 1
	set_process(false)

func _try(space: PhysicsDirectSpaceState3D, p: Vector2, e: Array) -> void:
	var x: float = p.x + _rng.randf() * PATCH
	var z: float = p.y + _rng.randf() * PATCH
	if path_distance.is_valid() and float(path_distance.call(Vector2(x, z))) < 1.9 or StarFloor.covers(Vector2(x, z)):
		return
	var h := Terrain.height_at(x, z)
	if h < Terrain.water_level + 0.25 and Terrain.water_level > -50.0 or h < -40.0:
		return
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, h + 30.0, z), Vector3(x, h - 1.0, z), 1))
	if hit.is_empty() or absf(hit.position.y - h) > 0.3 or hit.normal.y < e[4]:
		return
	var s := _rng.randf_range(e[2], e[3])
	var b := Basis(Quaternion(Vector3.UP, (hit.normal as Vector3).lerp(Vector3.UP, 0.5).normalized())) * Basis(Vector3.UP, _rng.randf() * TAU)
	_spots.append(Transform3D(b.scaled_local(Vector3(s, s * _rng.randf_range(0.85, 1.2), s)), hit.position - Vector3(0, 0.03, 0)))
	_tints.append((e[5][_rng.randi() % e[5].size()] as Color) * _rng.randf_range(0.9, 1.1))
