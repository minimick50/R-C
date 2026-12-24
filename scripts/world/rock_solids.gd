class_name RockSolids
extends RefCounted
## Cliffs and boulders are drawn by the hundred, and used to have a plain box or nothing at all inside them, so that Jax sank into the
## rock before anything stopped him. Every one now has a few-sided copy of its own shape (tools/blender/rock_solids.py) to bump into.

const LEAST := 0.9          # a stone lower than this is only something to step over

static var _shapes := {}

static func knows(m: Mesh) -> bool:
	return _name(m) in ["wall_a", "wall_b", "wall_c", "crag", "slabs", "pillar", "rock", "rock_bare", "basalt"]

static func _name(m: Mesh) -> String:
	return m.resource_path.get_file().get_slice(".", 0) if m else ""

static func _shape(id: String) -> ConcavePolygonShape3D:
	if _shapes.is_empty():
		var all: Node = load("res://assets/models/rock_solids.glb").instantiate()
		for n in all.find_children("*", "MeshInstance3D", true, false):
			var s := ConcavePolygonShape3D.new()
			s.backface_collision = true
			s.set_faces((n as MeshInstance3D).mesh.get_faces())
			_shapes[String(n.name)] = s
		all.free()
	return _shapes[id]

static func add(parent: Node3D, m: Mesh, at: Array) -> void:
	var id := _name(m)
	var tall := m.get_aabb().size.y
	var body: StaticBody3D
	for t: Transform3D in at:
		if tall * t.basis.y.length() < LEAST:
			continue
		if body == null:
			body = StaticBody3D.new()
			body.name = "RockSolids"
			parent.add_child(body)
		var cs := CollisionShape3D.new()
		cs.shape = _shape(id)
		cs.transform = t
		body.add_child(cs)
