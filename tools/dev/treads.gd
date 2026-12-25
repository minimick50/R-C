extends RefCounted
## What every square metre of CC_WORLD sounds like to walk on, as a picture (treads_<world>.png in CC_SHOTS, north up): green grass, brown dirt, yellow sand, white snow,
## grey stone, orange wood, blue metal, dark blue water, black where nothing is. CC_AT="x,z,half" for a part of it, by default the 300 m round the middle.
const TONE := {"grass": Color(0.3, 0.65, 0.25), "dirt": Color(0.5, 0.33, 0.2), "sand": Color(0.95, 0.85, 0.5), "snow": Color(1, 1, 1), "stone": Color(0.6, 0.6, 0.62), "wood": Color(1.0, 0.5, 0.1),
	"metal": Color(0.35, 0.6, 1.0), "water": Color(0.05, 0.15, 0.5)}
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 5.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for k in 6000:
			if w.has_node("Weld") and w.get_node("Weld")._stage == Weld.Stage.DONE: break
			await L.get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		Underfoot.finish()
		print("TREADS %s: the map was ready %d ms after the joining" % [id, Time.get_ticks_msec() - t0])
		for k in 5: await L.get_tree().process_frame
		var v := OS.get_environment("CC_AT").split_floats(",") if OS.get_environment("CC_AT") else PackedFloat64Array([0, 0, 150])
		var half := int(v[2])
		var img := Image.create(half * 4, half * 4, false, Image.FORMAT_RGB8)
		var count := {}
		var p = w.player
		p.set_physics_process(false)
		var space = w.get_world_3d().direct_space_state
		for i in half * 4:
			for j in half * 4:
				var x := v[0] - half + i * 0.5
				var z := v[1] - half + j * 0.5
				var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -30, z), 1))
				if hit.is_empty() or hit["normal"].y < 0.6: continue
				p.global_position = hit["position"]
				var s: String = p._surface()
				count[s] = count.get(s, 0) + 1
				img.set_pixel(i, j, TONE.get(s, Color.MAGENTA))
			if i % 40 == 0: await L.get_tree().process_frame
		if OS.get_environment("CC_ASK"):
			# What lies at a place, piece by piece
			var q := OS.get_environment("CC_ASK").split_floats(",")
			for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null or not m.is_visible_in_tree(): continue
				var b := m.global_transform * m.get_aabb()
				if b.position.x < q[0] and b.end.x > q[0] and b.position.z < q[1] and b.end.z > q[1]:
					for k in m.mesh.get_surface_count():
						var mat := m.get_active_material(k) as ShaderMaterial
						if mat and mat.shader == Surf.SHADER: print("TREADS at %s: %s top %.2f %s metal %.1f %s = %s" % [q, m.name, b.end.y, (mat.get_shader_parameter("surface") as Texture2D).resource_path.get_file(), mat.get_shader_parameter("metal"), mat.get_shader_parameter("tint"), Underfoot.made_of(mat)])
		img.save_png("%s/treads_%s.png" % [OS.get_environment("CC_SHOTS"), id])
		print("TREADS %s: %s; the map holds %d blocks, %d KB" % [id, count, Underfoot._map.size(), Underfoot._map.size() * 0.28])
