extends SceneTree
func _initialize() -> void:
	var dirs := ["res://scripts", "res://autoload", "res://scenes", "res://shaders"]
	var n := 0
	var bad := []
	while dirs.size():
		var d: String = dirs.pop_back()
		for x in DirAccess.get_directories_at(d): dirs.append(d + "/" + x)
		for f in DirAccess.get_files_at(d):
			if f.get_extension() in ["gd", "tscn", "gdshader"]:
				var r = load(d + "/" + f)
				n += 1
				if r == null or (r is GDScript and not r.can_instantiate() and r.get_script_method_list().is_empty()): bad.append(f)
	print("LOADED %d, bad: %s" % [n, bad])
	quit()
