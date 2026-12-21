extends Node
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().process_frame
	var want := OS.get_environment("MESH")
	var n := 0
	for mi in main.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh and mi.mesh == load("res://scripts/toon.gd").model(want):
			print("AT ", mi.global_position.snapped(Vector3.ONE * 0.1))
			n += 1
			if n > 12:
				break
	get_tree().quit()
