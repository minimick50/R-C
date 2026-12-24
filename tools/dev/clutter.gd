extends RefCounted
## Looks for scenery in the wrong place: solid things standing in one another, and things that hang in the air with nothing near them.
## Run through _look.gd with CC_TEST=script and CC_WORLD=...
##   AUDIT|world|through|A|x,y,z|B      AUDIT|world|hangs|A|x,y,z|how far up      AUDIT|world|hollow|A|x,y,z|size, how many

var _space: PhysicsDirectSpaceState3D
var _scene: Node

func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 0.5, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			f._veil(false)
			f.set_process(false)
		var weld: Node = w.get_node_or_null("Weld")
		for i in 60:
			if weld == null or weld.finished or weld._stage > 0:
				break
			await L.wait(0.25)
		await L.wait(0.5)
		_scene = w
		_space = w.get_world_3d().direct_space_state
		_through(id)
		_hanging(id)
		_hollow(id)
		print("AUDITED %s" % id)

func _name(b: Node) -> String:
	for c in b.get_children():
		if c.scene_file_path != "":
			return c.scene_file_path.get_file().get_basename()
	if b.scene_file_path != "":
		return b.scene_file_path.get_file().get_basename()
	for l in b.find_children("*", "Label3D", true, false):
		return "'%s'" % (l as Label3D).text.replace("\n", " ").left(30)
	var out := String(b.name)
	var up := b.get_parent()
	while out.begins_with("@") and up and up != _scene:
		out = String(up.name) + ">"
		up = up.get_parent()
	return out

func _size(s: Shape3D) -> Vector3:
	if s is BoxShape3D:
		return s.size
	if s is CylinderShape3D or s is CapsuleShape3D:
		return Vector3(s.radius * 2.0, s.height, s.radius * 2.0)
	if s is SphereShape3D:
		return Vector3.ONE * s.radius * 2.0
	return Vector3.ZERO

func _through(id: String) -> void:
	var said := {}
	for n in _scene.find_children("*", "StaticBody3D", true, false):
		var b := n as StaticBody3D
		if b.collision_layer & 1 == 0 or not b.is_visible_in_tree() or b.get_parent() is NPC:
			continue
		for c in b.get_children():
			var cs := c as CollisionShape3D
			if cs == null or cs.shape == null or cs.disabled:
				continue
			var size := _size(cs.shape)
			if size == Vector3.ZERO or size.x * size.z > 90.0 or maxf(size.x, maxf(size.y, size.z)) < 0.35:
				continue
			# Its middle, a good deal smaller than it is: touching is fine, standing in one another is not
			var q := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = size * Vector3(0.5, 0.5, 0.5)
			q.shape = box
			q.transform = Transform3D(cs.global_basis.orthonormalized(), cs.global_position + cs.global_basis.y.normalized() * size.y * 0.12)
			q.collision_mask = 1
			q.exclude = [b.get_rid()]
			for hit in _space.intersect_shape(q, 6):
				var o: Node = hit["collider"]
				if not o is StaticBody3D or o.get_parent() is NPC or o is AnimatableBody3D:
					continue
				var other: Node = o.shape_owner_get_owner(o.shape_find_owner(hit["shape"]))
				var os := _size(other.shape) if other is CollisionShape3D else Vector3.ZERO
				if os == Vector3.ZERO or os.x * os.z > 400.0 or size.y > 100.0 or os.y > 100.0 or _name(b).begins_with("Cliffs") or _name(o).begins_with("Cliffs"):
					continue
				var key := [b.get_instance_id(), o.get_instance_id()]
				key.sort()
				if said.has(key) or b.get_parent() == o or o.get_parent() == b:
					continue
				said[key] = true
				var p := cs.global_position
				print("AUDIT|%s|through|%s %s|%.1f,%.1f,%.1f|%s %s" % [id, _name(b), size.snapped(Vector3.ONE * 0.1), p.x, p.y, p.z, _name(o), os.snapped(Vector3.ONE * 0.1)])

func _hanging(id: String) -> void:
	var all := []
	for n in _scene.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.skin != null or not m.is_visible_in_tree() or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var box: AABB = m.global_transform * m.get_aabb()
		if box.size.length() < 0.3:
			continue
		all.append([box, m])
	# Sorted into squares of ground, so that each is only held against its neighbours
	var grid := {}
	for i in all.size():
		var b: AABB = all[i][0]
		if b.size.x > 40.0 or b.size.z > 40.0:
			continue
		for x in range(floori(b.position.x / 8.0), floori(b.end.x / 8.0) + 1):
			for z in range(floori(b.position.z / 8.0), floori(b.end.z / 8.0) + 1):
				grid.get_or_add(Vector2i(x, z), []).append(i)
	var said := {}
	for i in all.size():
		var b: AABB = all[i][0]
		var m: MeshInstance3D = all[i][1]
		if b.size.length() > 14.0 or _alive(m):
			continue
		var c := b.get_center()
		var up := 99.0
		for corner: Vector2 in [Vector2.ZERO, Vector2(0.4, 0.4), Vector2(-0.4, 0.4), Vector2(0.4, -0.4), Vector2(-0.4, -0.4)]:
			var x := c.x + corner.x * b.size.x
			var z := c.z + corner.y * b.size.z
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x, b.end.y + 0.1, z), Vector3(x, b.position.y - 60.0, z), 1)
			var hit := _space.intersect_ray(ray)
			if hit:
				up = minf(up, b.position.y - hit["position"].y)
		if up < 0.35:
			continue
		var fat := b.grow(0.12)
		var alone := true
		for x in range(floori(fat.position.x / 8.0), floori(fat.end.x / 8.0) + 1):
			for z in range(floori(fat.position.z / 8.0), floori(fat.end.z / 8.0) + 1):
				for j in grid.get(Vector2i(x, z), []):
					if j != i and (all[j][0] as AABB).intersects(fat):
						alone = false
						break
				if not alone: break
			if not alone: break
		if alone:
			var who := m.get_parent()
			while who and who != _scene and who.scene_file_path == "" and String(who.name).begins_with("@"):
				who = who.get_parent()
			var key := "%s %s" % [m.mesh.get_instance_id(), snappedf(up, 1.0)]
			if not said.has(key):
				said[key] = true
				print("AUDIT|%s|hangs|%s %s %s|%.1f,%.1f,%.1f|%.1f m up" % [id, who.name if who else "?", m.name if not String(m.name).begins_with("@") else m.mesh.get_class(), b.size.snapped(Vector3.ONE * 0.1), c.x, c.y, c.z, up])

## Things as big as Jax, standing on the ground, with nothing in them to bump into.
func _hollow(id: String) -> void:
	var found := {}
	for n in _scene.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.skin != null or not m.is_visible_in_tree() or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or _alive(m):
			continue
		var mat := m.get_active_material(0) if m.mesh.get_surface_count() > 0 else null
		if mat is BaseMaterial3D and (mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled):
			continue
		var box: AABB = m.global_transform * m.get_aabb()
		if box.size.y < 1.3 or minf(box.size.x, box.size.z) < 0.7 or box.size.length() > 24.0:
			continue
		var c := box.get_center()
		var ray := _space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, box.position.y + 0.6, c.z), Vector3(c.x, box.position.y - 3.0, c.z), 1))
		var ground: float = ray["position"].y if ray else Terrain.height_at(c.x, c.z)
		if box.position.y - ground > 0.5 or box.end.y - ground < 1.2 or who_is_ship(m):
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(box.size.x * 0.7, 1.0, box.size.z * 0.7)
		q.shape = shape
		q.transform.origin = Vector3(c.x, ground + 1.0, c.z)
		q.collision_mask = 1
		if not _space.intersect_shape(q, 1).is_empty():
			continue
		var top := m as Node
		while top.get_parent() != _scene and top.scene_file_path == "" and top.get_parent():
			top = top.get_parent()
		var who := top.scene_file_path.get_file().get_basename() if top.scene_file_path != "" else "%s %s" % [_name(m.get_parent()), m.mesh.get_class()]
		if not found.has(who):
			found[who] = [c, box.size, 0]
		found[who][2] += 1
	# Whatever was planted by the hundred
	for n in _scene.find_children("*", "MultiMeshInstance3D", true, false):
		var m := n as MultiMeshInstance3D
		if m.multimesh == null or m.multimesh.mesh == null or not m.is_visible_in_tree():
			continue
		var tall := m.multimesh.mesh.get_aabb().size
		var bare := 0
		var all := 0
		var where := Vector3.ZERO
		for i in m.multimesh.instance_count:
			var t := m.global_transform * m.multimesh.get_instance_transform(i)
			var high := tall.y * t.basis.y.length()
			if high < 2.4 or tall.x * t.basis.x.length() < 0.5:
				continue
			all += 1
			var q := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 0.35
			q.shape = ball
			q.transform.origin = t.origin + Vector3.UP * 1.0
			q.collision_mask = 1
			if _space.intersect_shape(q, 1).is_empty():
				bare += 1
				where = t.origin
		if bare > 0:
			var mm := m.multimesh.mesh
			print("AUDIT|%s|bare|%s|%.1f,%.1f,%.1f|%d of %d, %s" % [id, mm.resource_path.get_file() if mm.resource_path != "" else (mm.resource_name if mm.resource_name != "" else String(m.name)), where.x, where.y, where.z, bare, all, tall.snapped(Vector3.ONE * 0.1)])
	for who in found:
		var f: Array = found[who]
		print("AUDIT|%s|hollow|%s|%.1f,%.1f,%.1f|%s, %d of them" % [id, who, f[0].x, f[0].y, f[0].z, (f[1] as Vector3).snapped(Vector3.ONE * 0.1), f[2]])

## Things that fly, bob, wander or belong to somebody.
func _alive(m: Node) -> bool:
	var n := m
	while n and n != _scene:
		if n is CharacterBody3D or n is NPC or n is Pickup or n is Humanoid or n is Interactable or n is GPUParticles3D:
			return true
		var s: Script = n.get_script()
		if s and n != _scene and n.has_method("_process") and not s.resource_path.get_file().get_basename() in ["frontier", "quarter", "landing", "skyland"]:
			return true
		n = n.get_parent()
	return false

## Jax's ship stands on legs: what is solid about it is over his head.
func who_is_ship(m: Node) -> bool:
	while m and m != _scene:
		if m.scene_file_path.ends_with("tuppence.glb"):
			return true
		m = m.get_parent()
	return false
