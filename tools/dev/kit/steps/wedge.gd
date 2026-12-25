extends RefCounted
func run(L) -> void:
	for file in OS.get_environment("CC_FILES").split(","):
		Game.new_game()
		var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
		f.store_string(FileAccess.get_file_as_string("@S@/saves/" + file + ".json")); f.close()
		Game.load_game(); Game.in_menu = false
		var at := Game.player_position
		L.get_tree().change_scene_to_file("res://scenes/%s.tscn" % file.get_slice("__", 0))
		for i in 3: await L.get_tree().process_frame
		var w: Node = L.get_tree().current_scene; L.w = w; L.t.w = w
		for i in 200: await L.get_tree().physics_frame
		await L.skip()
		var p = w.player
		var s := PhysicsShapeQueryParameters3D.new(); var b := CapsuleShape3D.new(); b.radius = 0.5; b.height = 2.0; s.shape = b; s.transform.origin = p.global_position + Vector3.UP * 0.9; s.collision_mask = 1
		var near := []
		for h in w.get_world_3d().direct_space_state.intersect_shape(s, 8):
			var c = h["collider"]; var o = c.shape_owner_get_owner(c.shape_find_owner(h["shape"]))
			near.append("%s %s %s at %s" % [c.name, c.get_meta("rocks", ""), o.shape.get_class(), o.global_position.snapped(Vector3.ONE * 0.1)])
		print("WEDGE %s saved %s now %s vel %s floor %s ground %.1f touching %s" % [file, at, p.global_position.snapped(Vector3.ONE * 0.1), p.velocity.snapped(Vector3.ONE * 0.1), p.is_on_floor(), Terrain.height_at(p.global_position.x, p.global_position.z), near])
		var from: Vector3 = p.global_position
		for turn in 8:
			p.global_position = from
			p.yaw = turn * TAU / 8.0
			Input.action_press("move_forward")
			for i in 50:
				if i == 10: Input.action_press("jump")
				if i == 14: Input.action_release("jump")
				await L.get_tree().physics_frame
			Input.action_release("move_forward")
			print("WEDGE   walking %d: %.1f m to %s" % [turn, p.global_position.distance_to(from), p.global_position.snapped(Vector3.ONE * 0.1)])
