class_name Sight
## Can a camera see from here to there? Knows of what is solid, and also of what is only drawn: bushes, boards, flags, the legs of a stall. Made for
## one place at a time, by looking once at all that stands about there.

var world: Node3D
var _round: Array = []          # [Transform3D into its own space, TriangleMesh]
var _but: Array[RID] = []

## `without`: nodes that do not count, with everything under them.
func _init(w: Node3D, mid: Vector3, reach: float, without: Array[Node] = []) -> void:
	world = w
	for n in without:
		for b in ([n] if n is CollisionObject3D else []) + n.find_children("*", "CollisionObject3D", true, false):
			_but.append((b as CollisionObject3D).get_rid())
	for id in RenderingServer.instances_cull_aabb(AABB(mid - Vector3(reach, 2, reach), Vector3(reach * 2.0, 8, reach * 2.0)), w.get_world_3d().scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree():
			continue
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D or mm.mesh.get_aabb().size.y < 0.25:
				continue
			var tris: TriangleMesh = null
			for i in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
				var t := g.global_transform * mm.get_instance_transform(i)
				var box := t * mm.mesh.get_aabb()
				if box.size.y > 0.6 and box.size.y < 7.0 and Vector2(box.get_center().x - mid.x, box.get_center().z - mid.z).length() < reach + 1.0:
					if tris == null:
						tris = mm.mesh.generate_triangle_mesh()
					_round.append([t.affine_inverse(), tris])
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh and (g as MeshInstance3D).skin == null and not _not_counted(g, without):
			var box := g.global_transform * g.get_aabb()
			if box.size.y > 0.6 and box.size.length() < 9.0:
				_round.append([g.global_transform.affine_inverse(), (g as MeshInstance3D).mesh.generate_triangle_mesh()])

func _not_counted(n: Node, without: Array[Node]) -> bool:
	while n and n != world:
		if n is Humanoid or n is Pip or n is Player or n in without:
			return true
		n = n.get_parent()
	return false

## Nothing between the two, solid or only seen.
func clear(a: Vector3, b: Vector3) -> bool:
	if not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, _but)).is_empty():
		return false
	for thing in _round:
		var into: Transform3D = thing[0]
		if not (thing[1] as TriangleMesh).intersect_segment(into * a, into * b).is_empty():
			return false
	return true

## Room for a camera: nothing solid within `r` metres.
func roomy(at: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform.origin = at
	q.collision_mask = 1
	q.exclude = _but
	return world.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
