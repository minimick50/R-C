extends Node
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().process_frame
	var p := Vector3(float(OS.get_environment("PX")), float(OS.get_environment("PY")), float(OS.get_environment("PZ")))
	for mi in main.find_children("*", "GeometryInstance3D", true, false):
		if mi is MeshInstance3D: continue
		if mi.is_visible_in_tree() and mi.global_position.distance_to(p) < float(OS.get_environment("PR")):
			var par = mi.get_parent()
			print("M ", mi.global_position.snapped(Vector3.ONE * 0.1), " ", mi.get_class(), " par=", par.name, " ", par.get_script().resource_path if par.get_script() else "", " gp=", par.get_parent().name)
	get_tree().quit()
