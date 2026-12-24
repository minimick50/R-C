class_name Leafy
extends Node3D
## Real leaves on the clipped hedges, rose arches, topiary, planters and overgrown ruins, whose models only hold the smooth shape
## underneath. Points are picked all over the green parts of each model once, and every copy is then dressed from the same list.

## [the green surface, leaves to the square metre, how big, how far they stand out, the most on one of them]
const GREENS := {
	"hedge_arc.glb": ["leaf_hedge", 26.0, 0.36, 0.05, 900], "pergola.glb": ["leaf_hedge", 34.0, 0.38, 0.07, 1500],
	"topiary.glb": ["leaf_hedge", 26.0, 0.22, 0.03],
	"planter.glb": ["plain_green", 26.0, 0.26, 0.05], "fallen_log.glb": ["plain_green", 9.0, 0.3, 0.05], "ruin_column.glb": ["plain_green", 9.0, 0.32, 0.06],
	"ruin_wall.glb": ["plain_green", 8.0, 0.34, 0.06], "ruin_arch.glb": ["plain_green", 8.0, 0.34, 0.06], "ruin_head.glb": ["plain_green", 8.0, 0.34, 0.06],
	"moss_gate.glb": ["moss_green", 7.0, 0.34, 0.05],
}
const CELL := 36.0
const MOST := 420

static var _spots := {}
static var _card: QuadMesh

var _beds := {}
var _left: Array = []

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or scene.has_node("Leafy"):
		return
	var l := Leafy.new()
	l.name = "Leafy"
	scene.add_child(l)

## The dressing goes in a little after the level is up, and the leaves go on last of all.
func _process(_delta: float) -> void:
	var d := get_parent().get_node_or_null("Dressing") as Dressing
	if d and not d.finished:
		return
	if _left.is_empty():
		_left = get_parent().find_children("*", "MeshInstance3D", true, false)
		_left.reverse()
	Chores.begin()
	while not _left.is_empty():
		var n: Variant = _left.pop_back()
		if is_instance_valid(n) and _cover(n) and Chores.due():
			return
	get_parent().set_meta("leafy", true)
	set_process(false)
	_plant()

## True if it was something that wanted leaves.
func _cover(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return false
	var file := mi.mesh.resource_path.get_slice("::", 0).get_file()
	if not GREENS.has(file):
		return false
	var g: Array = GREENS[file]
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m == null or m.resource_name != g[0]:
			continue
		var worn := mi.get_active_material(i) as ShaderMaterial
		var tint: Color = worn.get_shader_parameter("tint") if worn and worn.shader == Surf.SHADER else Color(0.3, 0.5, 0.25)
		if tint.g >= maxf(tint.r, tint.b) * 0.8:
			_dress(_beds, mi.global_transform, _points(mi.mesh, i, file, g), tint, float(g[2]))
	return true

func _plant() -> void:
	if _card == null:
		_card = QuadMesh.new()
		_card.size = Vector2.ONE
	var mat := Foliage.make_material(0.0, 0.0)
	for k in _beds:
		var root := Node3D.new()
		add_child(root)
		root.position = Vector3(k.x * CELL, 0, k.y * CELL)
		Foliage.scatter(root, _card, _beds[k][0], mat, _beds[k][1], false, 78.0)
	_beds = {}

static func _dress(beds: Dictionary, t: Transform3D, spots: Array, tint: Color, size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(t.origin.snapped(Vector3.ONE * 0.1))
	var grow_ := t.basis.get_scale().x
	var c := Vector2i(roundi(t.origin.x / CELL), roundi(t.origin.z / CELL))
	if not beds.has(c):
		beds[c] = [[], []]
	var here := Vector3(c.x * CELL, 0, c.y * CELL)
	# The painted shape underneath is dark; the leaves on it catch the light
	var lit := Color.from_hsv(tint.h, minf(tint.s * 1.04, 1.0), clampf(tint.v * 1.12, 0.26, 0.62))
	for s in spots:
		var p := t * (s[0] as Vector3) - here
		var n := (t.basis * (s[1] as Vector3)).normalized()
		var way := (n + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.35, 0.7), rng.randf_range(-0.7, 0.7))).normalized()
		var side := way.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
		var b := Basis(side, way.cross(side).normalized(), way) * Basis(Vector3.BACK, rng.randf() * TAU)
		beds[c][0].append(Transform3D(b.scaled(Vector3.ONE * size * grow_ * rng.randf_range(0.75, 1.3)), p))
		beds[c][1].append(lit * rng.randf_range(0.72, 1.18))

static func _points(mesh: Mesh, surface: int, file: String, g: Array) -> Array:
	if _spots.has(file):
		return _spots[file]
	var out := []
	var a := mesh.surface_get_arrays(surface)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(file)
	var whole := 0.0
	for i in range(0, ids.size() - 2, 3):
		whole += (v[ids[i + 1]] - v[ids[i]]).cross(v[ids[i + 2]] - v[ids[i]]).length() * 0.5
	var rate := minf(float(g[1]), float(g[4] if g.size() > 4 else MOST) / maxf(whole, 0.01))
	for i in range(0, ids.size() - 2, 3):
		var p := v[ids[i]]
		var q := v[ids[i + 1]]
		var r := v[ids[i + 2]]
		var x := (r - p).cross(q - p)
		var want := x.length() * 0.5 * rate
		var n := int(want) + (1 if rng.randf() < want - int(want) else 0)
		for k in n:
			var s := rng.randf()
			var t := rng.randf()
			if s + t > 1.0:
				s = 1.0 - s
				t = 1.0 - t
			out.append([p + (q - p) * s + (r - p) * t + x.normalized() * float(g[3]), x.normalized()])
	_spots[file] = out
	return out
