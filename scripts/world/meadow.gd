class_name Meadow
extends Node3D
## The short grass underfoot (see shaders/meadow.gdshader): two rings of tufts that follow the player. This bakes what the
## shader needs: the land's height and colour, read straight out of the level's own ground mesh, and a map of where grass
## may grow, found with rays a little at a time once the level is ready.

## [height, blade width, patchiness, tip colour, how much of the tip colour, how thick 0 to 1]
const KINDS := {
	"verdance": [0.3, 1.0, 0.0, Color(0.5, 0.78, 0.2), 0.5, 1.0],
	"haven": [0.3, 1.0, 0.0, Color(0.55, 0.78, 0.22), 0.5, 1.0],
	"seren": [0.27, 1.0, 0.0, Color(0.45, 0.9, 0.7), 0.45, 1.0],
	"farthing": [0.42, 1.0, 0.0, Color(0.95, 0.72, 0.28), 0.55, 1.0],
	"jubilee": [0.17, 1.0, 0.0, Color(0.3, 0.72, 0.45), 0.45, 1.0],
	"oriel": [0.26, 1.0, 0.75, Color(0.45, 0.85, 0.7), 0.5, 0.9],
	"kaldra": [0.34, 0.9, 0.85, Color(0.95, 0.62, 0.28), 0.6, 0.8],
	"meridian": [0.3, 0.9, 0.85, Color(0.75, 0.5, 0.85), 0.55, 0.8],
	"vesper": [0.22, 0.9, 0.9, Color(0.5, 0.62, 0.5), 0.5, 0.7],
	"solenne": [0.3, 0.8, 1.0, Color(0.85, 0.72, 0.4), 0.6, 0.5],
}
const MAP := 256

static var _tuft: ArrayMesh
static var _far_tuft: ArrayMesh

var world := ""
var path_distance := Callable()
var land_of: MeshInstance3D      # the ground it grows on: the level's own unless told otherwise
var mid := Vector2.ZERO
var _rings: Array[MultiMeshInstance3D] = []
var _half := 200.0
var _side := 0                   # the ground is a square of this many corners each way
var _heights := PackedFloat32Array()
var _grow: Image
var _tex: ImageTexture
var _tiles: Array = []
var _tile := 0                   # which one is being mapped, and how far down it
var _row := 0                    # -1 when the whole map is done
var _wait := 3

static func add_to(parent: Node3D, w: String, path := Callable(), land: MeshInstance3D = null) -> void:
	if not KINDS.has(w):
		return
	var m := Meadow.new()
	m.name = "Meadow"
	m.world = w
	m.path_distance = path
	m.land_of = land
	parent.add_child(m)

## A tuft of curved blades. rows: how many pieces each blade has.
static func _make_tuft(blades: int, rows: int, spread: float, wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in blades:
		var a := b * TAU / blades + rng.randf_range(-0.4, 0.4)
		var o := Vector3(cos(a), 0, sin(a)) * spread * rng.randf_range(0.2, 1.0)
		var out := Vector3(cos(a + rng.randf_range(-0.7, 0.7)), 0, sin(a + rng.randf_range(-0.7, 0.7)))
		var side := out.cross(Vector3.UP) * wide
		var high := rng.randf_range(0.65, 1.0)
		var last := []
		for r in rows + 1:
			var k := float(r) / rows
			var c := o + out * k * k * 0.13 + Vector3.UP * k * high
			var w := side * (1.0 - k * 0.92) * 0.5
			var row := [c - w, c + w]
			if r > 0:
				for v in [last[0], last[1], row[1], last[0], row[1], row[0]]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
			last = row
	return st.commit()

func _ready() -> void:
	process_priority = -5
	var land := land_of if land_of else _find_land()
	if land == null:
		queue_free()
		return
	if _tuft == null:
		_tuft = _make_tuft(5, 2, 0.13, 0.035)
		_far_tuft = _make_tuft(4, 1, 0.24, 0.085)
	var arr := (land.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var n := int(round(sqrt(float(verts.size()))))
	if n * n != verts.size():
		push_warning("Meadow: the ground of %s is not a square grid" % world)
		queue_free()
		return
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var cb := PackedByteArray()
	cb.resize(n * n * 3)
	for i in n * n:
		hs[i] = verts[i].y
		cb[i * 3] = int(clampf(cols[i].r, 0, 1) * 255.0)
		cb[i * 3 + 1] = int(clampf(cols[i].g, 0, 1) * 255.0)
		cb[i * 3 + 2] = int(clampf(cols[i].b, 0, 1) * 255.0)
	_side = n
	_heights = hs
	var half := (verts[n - 1].x - verts[0].x) * 0.5
	mid = Vector2(verts[0].x + half, verts[0].z + half)
	_half = half
	var height_tex := ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, hs.to_byte_array()))
	var color_tex := ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGB8, cb))
	_grow = Image.create(MAP, MAP, false, Image.FORMAT_L8)
	_tex = ImageTexture.create_from_image(_grow)
	var k: Array = KINDS[world]
	var q := Game.quality
	var ground: ShaderMaterial = land.material_override
	var rings := [[_tuft, [9.0, 14.0, 19.0][q], 0.0, [0.42, 0.33, 0.27][q], 1.0],
		[_far_tuft, [0.0, 34.0, 52.0][q], [9.0, 14.0, 19.0][q], [1.0, 0.72, 0.62][q], 1.15]]
	for r in rings:
		if r[1] <= 0.0:
			continue
		var step: float = r[3] / sqrt(float(k[5]))
		var side := int(float(r[1]) * 2.0 / step)
		step = float(r[1]) * 2.0 / side
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = r[0]
		mm.instance_count = side * side
		var i := 0
		for x in side:
			for z in side:
				var p := Vector2(-float(r[1]) + (x + 0.5) * step, -float(r[1]) + (z + 0.5) * step)
				mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, 0, p.y)))
				mm.set_instance_custom_data(i, Color(p.x, p.y, 0, 0))
				i += 1
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(mid.x - half, -100, mid.y - half), Vector3(half * 2, 300, half * 2))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/meadow.gdshader")
		for e in [["height_map", height_tex], ["color_map", color_tex], ["grow_map", _tex],
			["detail_noise", ground.get_shader_parameter("detail_noise")], ["half_size", half], ["middle", mid], ["grid", float(n)],
			["reach", r[1]], ["inner", r[2]], ["cell", step],
				["tall", k[0] * float(r[4])], ["wide", k[1]], ["patchy", k[2]], ["tip", k[3]], ["tip_mix", k[4]]]:
			m.set_shader_parameter(e[0], e[1])
		for u in ["saturation", "brightness"]:
			var v: Variant = ground.get_shader_parameter(u)
			if v != null:
				m.set_shader_parameter(u, v)
		mi.material_override = m
		add_child(mi)
		_rings.append(mi)

## Two lands, one player: only the grass he is near needs drawing.
func _process(_delta: float) -> void:
	if _grow and _row >= 0:
		_map()
	var cam := get_viewport().get_camera_3d()
	if cam == null or Engine.get_process_frames() % 12 != 0:
		return
	var near := absf(cam.global_position.x - mid.x) < _half + 60.0 and absf(cam.global_position.z - mid.y) < _half + 60.0
	for r in _rings:
		r.visible = near

func _find_land() -> MeshInstance3D:
	for c in get_parent().get_children():
		var mi := c as MeshInstance3D
		if mi and mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader.resource_path.ends_with("ground.gdshader"):
			return mi
	return null

## Where grass may grow: open ground, not too steep, off the paths, out of the water, and not under anything built.
const TILE := 16
const BLOCK := 4
const ROUND_JAX := 28            # tiles that go before everybody else's chores: about sixty metres round him

func _map() -> void:
	if _wait > 0:
		_wait -= 1
		return
	var half := _half
	var px := half * 2.0 / MAP
	if _tiles.is_empty():
		var tile := TILE
		var tiles := []
		for x in MAP / tile:
			for z in MAP / tile:
				tiles.append(Vector2i(x, z))
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		var c := (pl.global_position if pl else Vector3.ZERO) - Vector3(mid.x, 0, mid.y)
		tiles.sort_custom(func(a: Vector2i, b: Vector2i): return Vector2(a.x + 0.5, a.y + 0.5).distance_squared_to(Vector2(c.x + half, c.z + half) / (px * tile)) < Vector2(b.x + 0.5, b.y + 0.5).distance_squared_to(Vector2(c.x + half, c.z + half) / (px * tile)))
		_tiles = tiles
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	var space := get_world_3d().direct_space_state
	Chores.begin()
	while _tile < _tiles.size():
		var t: Vector2i = _tiles[_tile]
		while _row < TILE:
			if Chores.due():
				return
			for z in range(0, TILE, BLOCK):
				_block(space, q, t.x * TILE + _row, t.y * TILE + z, half, px)
			_row += BLOCK
		_row = 0
		_tile += 1
		if _tile == ROUND_JAX:
			process_priority = 5
		if _tile % 8 == 0 or _tile < 12:
			_tex.update(_grow)
	_tex.update(_grow)
	_row = -1
	_heights = PackedFloat32Array()

## Sixteen dots. Most blocks are nowhere near a path or a floor, and one look from the middle settles that for all of them.
func _block(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, ix: int, iz: int, half: float, px: float) -> void:
	var c := Vector2(mid.x - half + (ix + BLOCK * 0.5) * px, mid.y - half + (iz + BLOCK * 0.5) * px)
	var reach := px * BLOCK * 0.71
	var open := not StarFloor.covers(c, reach) and (not path_distance.is_valid() or float(path_distance.call(c)) > 2.6 + reach)
	for x in BLOCK:
		for z in BLOCK:
			_dot(space, q, ix + x, iz + z, half, px, open)

## The height of the finished ground.
func _ground(x: float, z: float) -> float:
	var fx := clampf((x - mid.x + _half) / (_half * 2.0) * (_side - 1), 0.0, _side - 1.001)
	var fz := clampf((z - mid.y + _half) / (_half * 2.0) * (_side - 1), 0.0, _side - 1.001)
	var i := int(fz) * _side + int(fx)
	fx -= int(fx)
	fz -= int(fz)
	return lerpf(lerpf(_heights[i], _heights[i + 1], fx), lerpf(_heights[i + _side], _heights[i + _side + 1], fx), fz)

func _dot(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, ix: int, iz: int, half: float, px: float, open: bool) -> void:
	var wx := mid.x - half + (ix + 0.5) * px
	var wz := mid.y - half + (iz + 0.5) * px
	var pd: float = path_distance.call(Vector2(wx, wz)) if not open and path_distance.is_valid() else 9.0
	if pd < 1.2 or not open and StarFloor.covers(Vector2(wx, wz)):
		return
	q.from = Vector3(wx, 140.0, wz)
	q.to = Vector3(wx, -40.0, wz)
	var hit := space.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.74 or (Terrain.water_level > -50.0 and hit.position.y < Terrain.water_level + 0.12):
		return
	if absf(hit.position.y - _ground(wx, wz)) > 0.45:
		return
	_grow.set_pixel(ix, iz, Color(clampf((pd - 1.0) / 1.6, 0.0, 1.0) * clampf((hit.normal.y - 0.74) / 0.1, 0.0, 1.0), 0, 0))
