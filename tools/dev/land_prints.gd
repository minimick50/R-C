extends RefCounted
## A fingerprint of the ground of every world in CC_WORLD, seen and solid, and of where every piece of rock stands: for proving that a faster way
## of building them gives the very same land.
func run(L) -> void:
	Game.new_game()
	Game.in_menu = false
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		Game.location = {"jungle": "verdance"}.get(id, id)
		Game.flags[id + "_intro"] = true
		Game.flags["intro_done"] = true
		seed(5)
		L.get_tree().change_scene_to_file("res://scenes/%s.tscn" % id)
		for k in 3:
			await L.get_tree().process_frame
		var w = L.get_tree().current_scene
		var out := []
		for mi: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m and m.shader and m.shader.resource_path.ends_with("ground.gdshader"):
				var a: Array = mi.mesh.surface_get_arrays(0)
				out.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX]].map(func(q): return "%s/%d" % [var_to_bytes(q).hex_encode().md5_text().left(8), q.size()]))
		var solid := []
		for c: CollisionShape3D in w.find_children("*", "CollisionShape3D", true, false):
			if c.shape is ConcavePolygonShape3D and (c.shape as ConcavePolygonShape3D).get_faces().size() > 60000:
				solid.append(var_to_bytes((c.shape as ConcavePolygonShape3D).get_faces()).hex_encode().md5_text().left(8))
		var rock := []
		var cl = w.get_node_or_null("Cliffs")
		if cl:
			for n in cl.find_children("*", "MultiMeshInstance3D", true, false):
				for i in n.multimesh.instance_count:
					rock.append(n.multimesh.get_instance_transform(i))
			for c in cl.find_children("*", "CollisionShape3D", true, false):
				rock.append(c.global_transform)
		print("LAND %s %s solid %s rocks %d %s" % [id, out, solid, rock.size(), var_to_bytes(rock).hex_encode().md5_text().left(8)])
