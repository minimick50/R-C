extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.fort_freed = true
	main.reach_cleared = true
	await get_tree().create_timer(1.0).timeout
	var space = main.get_world_3d().direct_space_state
	for origin in ["Home Isle", "Wreckers' Reach"]:
		for d in main.cargo.destinations(origin):
			main.cargo.job = {"from": origin, "to": d.name}
			var tp: Vector3 = main.cargo.target_pos()
			main.cargo.job = {"from": origin, "to": d.name}
			var bad := []
			for a in 12:
				var off := Vector3(cos(a * TAU / 12.0), 0, sin(a * TAU / 12.0))
				for rr in [0.0, 3.0, 6.0]:
					var q := PhysicsShapeQueryParameters3D.new()
					var sh := SphereShape3D.new()
					sh.radius = 1.6
					q.shape = sh
					q.collision_mask = 1
					q.transform = Transform3D(Basis(), tp + off * rr + Vector3(0, 0.4, 0))
					var hits = space.intersect_shape(q, 4)
					for h in hits:
						var cp: Vector3 = h.collider.global_position
						if Vector2(cp.x - d.pos.x, cp.z - d.pos.z).length() > 1.0:
							bad.append(str(h.collider.name))
			print(origin, " -> ", d.name, " at ", tp.snapped(Vector3.ONE), " blocked=", bad.size(), " ", bad.slice(0, 3))
	main.cargo.job = {}
	get_tree().quit()
