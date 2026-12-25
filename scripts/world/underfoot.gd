class_name Underfoot
## What one walks on: a coarse map of every board, slab, plate and rug that lies about as flat as a floor, by what it is made of. The level is gone through
## once for it, piece by piece, by Weld, before the pieces are joined.

const STEP := 0.5
## The picture on a surface says what it is.
const SOUND := {
	"planks": "wood", "planks_dark": "wood", "planks_pale": "wood", "bark": "wood", "bark_pale": "wood",
	"metal": "metal", "steel": "metal", "plates": "metal", "deck": "metal", "grate": "metal", "hexmesh": "metal", "hull": "metal",
	"corrugated": "metal", "rust": "metal",
	"copper": "metal", "solar": "metal",
	"cobble": "stone", "paving": "stone", "slabs": "stone", "concrete": "stone", "bricks": "stone", "slate": "stone", "tiles": "stone",
	"rock": "stone", "rock_blue": "stone",
	"rock_dark": "stone", "basalt": "stone", "sandstone": "stone", "glyph": "stone", "plaster": "stone", "cliff": "stone",
	"pebbles": "stone", "rubble": "stone",
	"snow_rock": "stone", "chitin": "stone", "plastic": "stone",
	"sand": "sand", "sand_fine": "sand", "beach": "sand", "snow": "snow", "ice": "stone", "grass": "grass", "clover": "grass",
	"moss": "grass", "thatch": "grass",
	"dirt": "dirt", "mud": "dirt", "red_ground": "dirt", "canvas": "grass", "weave": "grass", "quilt": "grass", "fur": "grass",
	"leather": "dirt", "rubber": "dirt",
}
const KINDS: Array[String] = ["", "wood", "metal", "stone", "sand", "snow", "grass", "dirt"]
const WIDE := 180.0              # whatever is larger than this is the land itself
const MOST := 50000              # and so is whatever takes up more places than a square of a hundred metres
const THIN := 0.35               # an inlay or an edge narrower than this is not what one steps on
const SMALL := 0.03              # nor is a triangle of less than this, in square metres
static var _map := {}            # blocks of eight metres by eight, a quarter of a metre high -> 256 bytes, a kind for every half metre
static var _high := {}           # the same blocks while they are being filled -> how high exactly: paving counts for more than the plate it lies on
static var _names := {}          # material, or a thing that moves -> what it is
static var _shapes := {}         # mesh -> [its surfaces, [[where one stands, what its surfaces are], ...]]
static var _task := -1
static var _age := 0             # goes up with every level, so that what comes back late from the last one is not taken for this one

static func forget() -> void:
	finish()
	_map = {}
	_high = {}
	_names = {}
	_shapes = {}
	_age += 1

static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

static func _cell(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / STEP), roundi(p.y * 4.0), floori(p.z / STEP))

## What is right under these feet, or "" if it is open ground, or nothing that was put down.
static func at(feet: Vector3) -> String:
	var c := _cell(feet)
	for up in [0, -1, 1, -2]:
		var block: Variant = _map.get(Vector3i(c.x >> 4, c.y + up, c.z >> 4))
		if block != null:
			var hit: int = (block as PackedByteArray)[(c.x & 15) * 16 + (c.z & 15)]
			if hit > 0:
				return KINDS[hit]
	return ""

static func _put(p: Vector3, kind: int, map: Dictionary, high: Dictionary) -> void:
	var c := _cell(p)
	var b := Vector3i(c.x >> 4, c.y, c.z >> 4)
	if not map.has(b):
		var none := PackedByteArray()
		none.resize(256)
		map[b] = none
		var low := PackedFloat32Array()
		low.resize(256)
		low.fill(-1e6)
		high[b] = low
	var i := (c.x & 15) * 16 + (c.z & 15)
	if p.y > high[b][i]:
		high[b][i] = p.y
		map[b][i] = kind

## The same for something that moves: a log, a lift, a tray.
static func of_body(b: Node3D) -> String:
	if not _names.has(b):
		var most := 0.0
		_names[b] = ""
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			var big := (m.global_transform * m.get_aabb()).size if m.mesh else Vector3.ZERO
			var kind := made_of(m.get_active_material(0)) if m.mesh and m.mesh.get_surface_count() else ""
			if kind != "" and big.x * big.z > most:
				most = big.x * big.z
				_names[b] = kind
	return _names[b]

static func made_of(m: Material) -> String:
	if m == null:
		return ""
	if not _names.has(m):
		var s := m as ShaderMaterial
		var out := ""
		if s and s.shader == Surf.SHADER:
			var pic := s.get_shader_parameter("surface") as Texture2D
			var kind := pic.resource_path.get_file().get_slice(".", 0) if pic else ""
			if SOUND.has(kind):
				out = SOUND[kind]
			else:
				# Paint and plain grain say nothing by themselves: what is under them shines like metal, or is as brown as a board, or neither
				var c: Color = s.get_shader_parameter("tint")
				var brown := c.h > 0.03 and c.h < 0.13 and c.s > 0.28 and c.v < 0.72
				out = "metal" if float(s.get_shader_parameter("metal")) > 0.35 else ("wood" if brown else "stone")
		_names[m] = out
	return _names[m]

## Takes in one piece of a level.
static func learn(m: MeshInstance3D) -> void:
	if m.mesh == null or m.skin != null or not m.is_visible_in_tree() or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return
	var box := m.mesh.get_aabb()
	var t := m.global_transform
	var size := (t * box).size
	if size.x < 0.35 or size.z < 0.35 or maxf(size.x, size.z) > WIDE:
		return
	var p := m.get_parent()
	while p:
		if p is AnimatableBody3D or p is CharacterBody3D or p is RigidBody3D or p is Area3D:
			return
		p = p.get_parent()
	if m.mesh is BoxMesh or m.mesh.has_meta("box") or maxf(size.x, size.z) < 1.2:
		var kind := made_of(m.get_active_material(0))
		if kind != "":
			_top(t, box, KINDS.find(kind))
		return
	if size.y > 30.0:
		return                   # a mountain, or a tower
	# A floor of any other shape, or a bridge of stone and boards: by its triangles
	if not _shapes.has(m.mesh):
		var all := []
		for i in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(i)
			all.append([arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX]])
		_shapes[m.mesh] = [all, []]
	var kinds := PackedByteArray()
	for i in m.mesh.get_surface_count():
		kinds.append(KINDS.find(made_of(m.get_active_material(i))))
	_shapes[m.mesh][1].append([t, kinds])

## Everything has been seen. The rest is done on another core: each shape is gone through once, however many there are of it. Until that is ready
## the boards and slabs, which are known already, have to do.
static func work() -> void:
	_task = WorkerThreadPool.add_task(_shape_all.bind(_shapes, _map, _high, _age))
	_shapes = {}
	_high = {}

static func _shape_all(shapes: Dictionary, boards: Dictionary, their: Dictionary, age: int) -> void:
	var map := {}
	var high := {}
	for m in shapes:
		_shape(shapes[m][0], shapes[m][1], map, high)
	_blend(boards, their, map, high)
	_ready.call_deferred(map, age)

static func _ready(map: Dictionary, age: int) -> void:
	if age == _age:
		_map = map

## The upper side of a board, a step or a slab.
static func _top(t: Transform3D, box: AABB, kind: int) -> void:
	var b := t.basis * Basis.from_scale(box.size * 0.5)
	var mid := t * box.get_center()
	var up := 0
	for a in 3:
		if absf(b[a].normalized().y) > absf(b[up].normalized().y):
			up = a
	if absf(b[up].normalized().y) < 0.7:
		return
	mid += b[up] * signf(b[up].y)
	var u := b[(up + 1) % 3]
	var v := b[(up + 2) % 3]
	var nu := clampi(ceili(u.length() * 2.0 / 0.4), 1, 160)
	var nv := clampi(ceili(v.length() * 2.0 / 0.4), 1, 160)
	for i in nu:
		for j in nv:
			_put(mid + u * ((i + 0.5) / nu * 2.0 - 1.0) + v * ((j + 0.5) / nv * 2.0 - 1.0), kind, _map, _high)

static func _shape(surfaces: Array, stands: Array, map: Dictionary, high: Dictionary) -> void:
	for i in surfaces.size():
		var v: PackedVector3Array = surfaces[i][0]
		var index := PackedInt32Array(surfaces[i][1]) if surfaces[i][1] != null else PackedInt32Array()
		var n := index.size()
		# Only what is large enough on the largest one that stands anywhere
		var most := 0.0
		for q in stands:
			most = maxf(most, (q[0] as Transform3D).basis.get_scale().length_squared() / 3.0)
		var keep := PackedVector3Array()
		for k in range(0, n if n else v.size(), 3):
			var a := v[index[k]] if n else v[k]
			var b := v[index[k + 1]] if n else v[k + 1]
			var c := v[index[k + 2]] if n else v[k + 2]
			if (c - a).cross(b - a).length() * 0.5 * most > SMALL:
				keep.append(a)
				keep.append(b)
				keep.append(c)
		for q in stands:
			var kind: int = q[1][i]
			if kind <= 0:
				continue
			var here := {}
			var tall := {}
			if _sheet((q[0] as Transform3D) * keep, kind, here, tall):
				_blend(here, tall, map, high)

## The level parts of one surface; false if it is so large that it must be the land.
static func _sheet(v: PackedVector3Array, kind: int, map: Dictionary, high: Dictionary) -> bool:
	var many := 0
	for k in range(0, v.size(), 3):
		var a := v[k]
		var ab := v[k + 1] - a
		var ac := v[k + 2] - a
		var out := ac.cross(ab)
		var far := out.length()
		if absf(out.y) < far * 0.7:
			continue
		var long := maxf(ab.length(), maxf(ac.length(), ab.distance_to(ac)))
		if far / long < THIN and long > THIN * 2.0:
			continue
		var steps := clampi(ceili(long / 0.4), 1, 60)
		many += steps * steps / 2
		if many > MOST * 4:
			return false
		for i in steps + 1:
			for j in steps + 1 - i:
				_put(a + ab * (float(i) / steps) + ac * (float(j) / steps), kind, map, high)
	return true

static func _blend(from: Dictionary, tall: Dictionary, map: Dictionary, high: Dictionary) -> void:
	for b: Vector3i in from:
		if not map.has(b):
			map[b] = (from[b] as PackedByteArray).duplicate()
			high[b] = (tall[b] as PackedFloat32Array).duplicate()
			continue
		for i in 256:
			if tall[b][i] > high[b][i]:
				high[b][i] = tall[b][i]
				map[b][i] = from[b][i]
