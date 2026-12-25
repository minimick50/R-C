extends RefCounted
func run(L) -> void:
	Game.new_game()
	var file := "seren__the_heartseed__1_0"
	for f in DirAccess.get_files_at("@S@/saves"):
		if f.begins_with("seren__the_heartseed__2") : file = f.get_basename()
	var g := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	g.store_string(FileAccess.get_file_as_string("@S@/saves/" + file + ".json")); g.close()
	Game.load_game(); Game.in_menu = false
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 400)
	L.get_tree().change_scene_to_file("res://scenes/seren.tscn")
	for i in 3: await L.get_tree().process_frame
	var w: Node = L.get_tree().current_scene; L.w = w; L.t.w = w
	await L.wait(4.0)
	await L.skip()
	L.hide_ui(true)
	var k: Node3D = w.npcs[OS.get_environment("CC_WHO")]
	print("KORR ", file, " at ", k.global_position, " visible ", k.is_visible_in_tree(), " heart ", w.heart["root"].global_position)
	for n in w.find_children("*", "MeshInstance3D", true, false):
		if n.mesh and n.is_visible_in_tree() and (n.global_transform * n.get_aabb()).grow(0.3).has_point(k.global_position + Vector3.UP) and not k.is_ancestor_of(n):
			var b: AABB = n.global_transform * n.get_aabb()
			if b.size.length() < 60: print("KORR near ", n.name, " of ", n.get_parent().name, " ", n.mesh.resource_path.get_file(), " size ", b.size.snapped(Vector3.ONE * 0.1), " mat ", n.get_active_material(0))
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 60
	for v in 3:
		var a := v * TAU / 3.0 + 0.6
		cam.global_position = k.global_position + Vector3(cos(a) * 6.0, 2.6, sin(a) * 6.0); cam.look_at(k.global_position + Vector3.UP)
		for i in 2:
			cam.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/k_%d.png" % [OS.get_environment("CC_SHOTS"), v])
