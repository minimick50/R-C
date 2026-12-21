extends Node
## Dev-only: list meshes near a point. Args: x y z r
var main
func _ready():
	var a := OS.get_cmdline_user_args()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.5).timeout
	var p := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var r := float(a[3])
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and n.is_visible_in_tree():
			var mi := n as MeshInstance3D
			var d := mi.global_position.distance_to(p)
			if d < r and mi.mesh:
				var big := mi.get_aabb().size * mi.global_transform.basis.get_scale()
				if big.length() > 1.5:
					var col = mi.material_override.get_shader_parameter("albedo") if mi.material_override is ShaderMaterial else ""
					print("%s  %s  size=%s  parent=%s  col=%s" % [mi.global_position.snapped(Vector3.ONE * 0.1), mi.mesh.get_class(), big.snapped(Vector3.ONE * 0.1), mi.get_parent().name, col])
	get_tree().quit()
