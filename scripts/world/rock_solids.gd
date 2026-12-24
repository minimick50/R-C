class_name RockSolids
extends RefCounted
## Cliffs and boulders are drawn by the hundred, and used to have a plain box or nothing at all inside them, so that Jax sank into the
## rock before anything stopped him. Every one now has a few-sided copy of its own shape (tools/blender/rock_solids.py) to bump into.

const LEAST := 0.9          # a stone lower than this is only something to step over

static var _shapes := {}
static var _feet := {}
static var _tops := {}

static func knows(m: Mesh) -> bool:
	return name_of(m) in ["wall_a", "wall_b", "wall_c", "crag", "slabs", "pillar", "rock", "rock_bare", "basalt"]

static func loose(m: Mesh) -> bool:
	return name_of(m) in ["rock", "rock_bare", "basalt"]

static func name_of(m: Mesh) -> String:
	return m.resource_path.get_file().get_slice(".", 0) if m else ""

static func _shape(id: String) -> ConcavePolygonShape3D:
	if _shapes.is_empty():
		var all: Node = load("res://assets/models/rock_solids.glb").instantiate()
		for n in all.find_children("*", "MeshInstance3D", true, false):
			var s := ConcavePolygonShape3D.new()
			s.set_faces(_one_way((n as MeshInstance3D).mesh.get_faces()) if n.name.begins_with("wall") else (n as MeshInstance3D).mesh.get_faces())
			_shapes[String(n.name)] = s
		all.free()
	return _shapes[id]

## The undersides of one, ten or so of them, for whoever has to stand it on uneven ground. In the model's own measure.
static func feet(id: String) -> PackedVector3Array:
	if not _feet.has(id):
		var f := _shape(id).get_faces()
		var high := top(id)
		var wide := 0.0
		for v in f:
			wide = maxf(wide, maxf(absf(v.x), absf(v.z)))
		var cells := {}
		var per := 3.4 if id.begins_with("wall") else 1.8
		for i in range(0, f.size(), 3):
			var n := (f[i + 2] - f[i]).cross(f[i + 1] - f[i])
			var mid := (f[i] + f[i + 1] + f[i + 2]) / 3.0
			if n.length() < 0.02 or n.normalized().y > -0.5 or mid.y > high * 0.07:
				continue
			var c := Vector2i(floori(mid.x / wide * per), floori(mid.z / wide * per))
			if not cells.has(c) or cells[c].y < mid.y:
				cells[c] = mid
		_feet[id] = PackedVector3Array(cells.values())
	return _feet[id]

static func top(id: String) -> float:
	if not _tops.has(id):
		var high := 0.0
		for v in _shape(id).get_faces():
			high = maxf(high, v.y)
		_tops[id] = high
	return _tops[id]

## Set down until none of its undersides shows. `drawn_out`: made that much taller too, so that its top stays where it was.
static func seat(id: String, t: Transform3D, drawn_out := false) -> Transform3D:
	var high := top(id)
	var was := t.basis.y.length()
	for pass_ in 2:
		var gap := 0.0
		for f in feet(id):
			var p := t * f
			if maxf(absf(p.x), absf(p.z)) > 199.0 and not Frontier.inside(p.x, p.z) and not Frontier.in_pass(p.x, p.z, 45.0):
				continue
			gap = maxf(gap, p.y + 0.15 - maxf(Terrain.height_at(p.x, p.z), Terrain.water_level - 0.8))
		if gap <= 0.0:
			break
		if drawn_out:
			var tall := t.basis.y.length()
			t.basis.y *= minf(tall + gap / high, was * 2.4) / tall
		t.origin.y -= gap
	return t

## Loose boulders that lie on the ground, settled into it. One that is up on something else stays where it was put.
static func settle(id: String, at: Array) -> Array:
	return at.map(func(t: Transform3D):
		if absf(t.origin.y - Terrain.height_at(t.origin.x, t.origin.z)) > 1.6:
			return t
		var low := seat(id, t)
		# Where the ground falls away too steeply for it to lie, there is none
		return low if t.origin.y - low.origin.y < top(id) * t.basis.y.length() * 1.25 else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), low.origin))

## A piece of cliff has no back, except near the top. Whoever drops down behind one walks out through it instead of being shut in:
## see let_out.
static func _one_way(f: PackedVector3Array) -> PackedVector3Array:
	var high := 0.0
	for v in f:
		high = maxf(high, v.y)
	var out := PackedVector3Array()
	for i in range(0, f.size(), 3):
		var n := (f[i + 2] - f[i]).cross(f[i + 1] - f[i]).normalized()
		if n.z < -0.25 and (f[i].y + f[i + 1].y + f[i + 2].y) / 3.0 < high * 0.72:
			continue
		out.append_array([f[i], f[i + 1], f[i + 2]])
	return out

## The engine holds a body back at a face from whichever side it comes, without so much as a collision to show for it. If this one is
## going nowhere because it is up against the inside of a rock, that rock is air to it until it has had time to get out.
static func let_out(who: CharacterBody3D) -> void:
	var way := Vector3(who.velocity.x, 0, who.velocity.z).normalized()
	var space := who.get_world_3d().direct_space_state
	for up: float in [0.35, 0.95, 1.55]:
		var here := who.global_position + Vector3.UP * up
		var there := here + way * 1.1
		var back := space.intersect_ray(PhysicsRayQueryParameters3D.create(there, here, 1))
		if back.is_empty() or not (back["collider"] as Node).has_meta("rocks") or (back["normal"] as Vector3).dot(way) < 0.1:
			continue
		var b := back["collider"] as StaticBody3D
		var ahead := space.intersect_ray(PhysicsRayQueryParameters3D.create(here, there, 1))
		if not ahead.is_empty() and ahead["collider"] == b:
			continue
		# Nothing seen from here, and something seen from over there: this is the inside
		if not b in who.get_collision_exceptions():
			who.add_collision_exception_with(b)
			who.get_tree().create_timer(0.8, false, true).timeout.connect(func():
				if is_instance_valid(who) and is_instance_valid(b):
					who.remove_collision_exception_with(b))
		return

static func add(parent: Node3D, m: Mesh, at: Array) -> void:
	var id := name_of(m)
	var tall := m.get_aabb().size.y
	var body: StaticBody3D
	for t: Transform3D in at:
		if tall * t.basis.y.length() < LEAST:
			continue
		if body == null:
			body = StaticBody3D.new()
			body.name = "RockSolids"
			body.set_meta("rocks", id)
			parent.add_child(body)
		var cs := CollisionShape3D.new()
		cs.shape = _shape(id)
		cs.transform = t
		body.add_child(cs)
