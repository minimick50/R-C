extends RefCounted
## Every door can be walked up to, and every sign can be read from in front of it.
## Run through _look.gd (CC_TEST=script, CC_WORLD=...). One line per fault, starting AUDIT|.

var _eyes: Node            # the other checker, for its idea of what can be seen
var _space: PhysicsDirectSpaceState3D

func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 3.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			f._veil(false)
			f.set_process(false)
		for i in 4000:
			var weld: Node = w.get_node_or_null("Weld")
			if weld == null or weld.finished or weld._stage > 1:
				break
			await L.get_tree().process_frame
		_space = w.get_world_3d().direct_space_state
		_eyes = load("res://tools/dev/audit.gd").new()
		_eyes._scene = w
		_eyes._look_round()
		var doors := 0
		for n in w.find_children("*", "Node3D", true, false):
			if not n.has_meta("door") and not n.scene_file_path.get_file().begins_with("door_"):
				continue
			if not (n as Node3D).is_visible_in_tree():
				continue
			doors += 1
			_door(id, n)
		var signs := 0
		for n in w.find_children("*", "Label3D", true, false):
			var l := n as Label3D
			if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED or not l.is_visible_in_tree() or l.text.strip_edges() == "":
				continue
			signs += 1
			_sign(id, l)
		print("AUDITED %s %d doors, %d signs" % [id, doors, signs])
		_eyes.free()

func _door(id: String, d: Node3D) -> void:
	var out := d.global_basis.z.normalized()
	out = Vector3(out.x, 0, out.z).normalized()
	var stand := []
	var step := out * float(d.get_meta("door", 0.0))
	for far: float in [1.6, 2.4, 3.2]:
		var p := d.global_position + step + out * far
		var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, d.global_position.y + 1.0, p.z), Vector3(p.x, d.global_position.y - 3.5, p.z), 1))
		if hit.is_empty():
			stand.append("nothing underfoot %.1f m out" % far)
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.34
		c.height = 1.6
		q.shape = c
		q.transform.origin = hit["position"] + Vector3.UP * 1.12
		q.collision_mask = 1
		for h in _space.intersect_shape(q, 3):
			if not h["collider"].get_parent() is NPC:
				stand.append("%.1f m out: %s at %s" % [far, _eyes._name(h["collider"]), (h["collider"] as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
				break
	var p := d.global_position + step
	if not stand.is_empty():
		print("AUDIT|%s|door|%s|%.1f,%.1f,%.1f|%s" % [id, _eyes._name(d.get_parent()), p.x, p.y, p.z, "; ".join(stand)])

func _sign(id: String, l: Label3D) -> void:
	var box := l.get_aabb()
	var blocked := 0
	var by := ""
	var sees := 0
	for f: Vector2 in [Vector2(0.5, 0.5), Vector2(0.08, 0.2), Vector2(0.92, 0.2), Vector2(0.08, 0.8), Vector2(0.92, 0.8)]:
		var a := l.global_transform * (box.position + box.size * Vector3(f.x, f.y, 0.5))
		var out := l.global_basis.z.normalized()
		var eye := l.global_transform * box.get_center() + out * 5.0
		var stopped := ""
		for m: MeshInstance3D in _eyes._near(a, 0.05, l) + _eyes._near((a + eye) * 0.5, 2.6, l):
			var t: TriangleMesh = _eyes._shape_of(m)
			var inv := m.global_transform.affine_inverse()
			if t and not t.intersect_segment(inv * eye, inv * (a + out * 0.012)).is_empty():
				stopped = "%s %s" % [_eyes._name(m.get_parent()), m.mesh.get_class() if m.mesh.resource_path == "" else m.mesh.resource_path.get_file().get_slice(":", 0)]
				break
		if stopped != "":
			blocked += 1
			by = stopped
		sees += 1
	if blocked >= 2:
		var p := l.global_position
		print("AUDIT|%s|sign|'%s'|%.1f,%.1f,%.1f|%d of %d points hidden from the front, by %s" % [id, l.text.replace("\n", " ").left(34), p.x, p.y, p.z, blocked, sees, by])
