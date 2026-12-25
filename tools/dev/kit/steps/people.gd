extends RefCounted
# close-ups to hold against tools/dev/golden/people.jpg: Jax, Pip, six people of Port Halcyon, some of them from across the square, and the crowd
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(512, 512)
	var w = await L.level("halcyon", {"wait": 2.5, "hud": false, "flags": ["halcyon_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var p = w.player
	p.respawn(Skyport.point(8, 52, 0.1), 0.0)
	await L.wait(1.5)
	p.set_physics_process(false)
	var cam := Camera3D.new()
	w.add_child(cam)
	var shots := []
	var little: Node = null
	var j: Node3D = p.model
	shots.append(["jax", j.global_position, j.global_basis.z.normalized(), 1.62, 3.3, 34.0])
	for n in w.find_children("*", "Node3D", true, false):
		if n.name == "Pip" or (n.get_script() and String(n.get_script().resource_path).ends_with("/pip.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
			little = n
			shots.append(["pip", n.global_position, n.global_basis.z.normalized(), 0.72, 2.3, 34.0])
			break
	for k in ["rook", "mags", "pell", "sefa", "ilsa", "vexa"]:
		var c: Node3D = w.npcs[k]
		shots.append([k, c.global_position, c.global_basis.z.normalized(), 1.6, 3.9 if k == "rook" else 3.3, 34.0])
	var m: Node3D = w.npcs["mags"]
	shots.append(["across", m.global_position, m.global_basis.z.normalized(), 1.2, 13.0, 15.0])
	var a := Skyport.centre("arena")
	shots.append(["crowd", a + Vector3(-9, 0, 9), Vector3(1, 0, -1).normalized(), 2.6, 9.0, 40.0])
	# Only the people are drawn: the city behind them takes most of the time and is not what this is about
	w.set_process(false)
	var keep: Array = [p] + w.npcs.values()
	for n in w.get_children():
		if n is Node3D and not (n in keep or n is Light3D or n is Camera3D or n is WorldEnvironment or n == little or n.is_ancestor_of(little)):
			var folk: Array = n.find_children("*", "MultiMeshInstance3D", true, false).filter(func(m): return m.name.begins_with("Crowd") or m.get_parent().name.begins_with("Crowd"))
			if folk.is_empty():
				n.visible = false
	for s in shots:
		var at: Vector3 = s[1] + Vector3.UP * float(s[3])
		var way: Vector3 = (s[2] as Vector3).rotated(Vector3.UP, 0.35)
		if s[0] != "jax" and s[0] != "pip" and s[0] != "crowd":
			p.global_position = s[1] + way * (float(s[4]) + 1.2)
		cam.fov = s[5]
		cam.global_position = at + way * float(s[4]) + Vector3.UP * 0.15
		cam.look_at(at)
		await L.wait(1.6 if p.global_position.distance_to(at) < 20.0 else 0.2)
		for i in 2:
			cam.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/p_%02d_%s.png" % [OS.get_environment("CC_SHOTS"), shots.find(s), s[0]])
		L.get_viewport().disable_3d = true
	print("PEOPLE ", shots.size())
