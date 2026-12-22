extends Node
func _ready():
	var files := []
	_walk("res://", files)
	for f in files:
		var s = load(f)
		if s == null:
			print("FAILED: ", f)
	print("checked ", files.size())
	get_tree().quit()
func _walk(dir: String, out: Array):
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with("."): continue
		_walk(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and f != "_check.gd": out.append(dir.path_join(f))
