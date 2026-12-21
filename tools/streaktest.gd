extends Node
var main
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 1.0 and t < 1.1:
		main.player.global_position = Vector3(2, 2.5, 11)
		main.cam_rig.yaw = 0.0
	if t > 2.0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/streak.png")
		var stack = [main]
		while stack.size() > 0:
			var n = stack.pop_back()
			for c in n.get_children(): stack.append(c)
			if n is GeometryInstance3D and n.is_visible_in_tree():
				var gp = n.global_position
				if gp.x > -1 and gp.x < 9 and gp.z > -6 and gp.z < 1 and gp.y < 5:
					print(n.get_parent().name, " ", gp, " mesh=", n.mesh, " sz=", n.get_aabb().size, " gp_parent=", n.get_parent().get_parent().name, " vis=", n.get_parent().visible)
		get_tree().quit()
