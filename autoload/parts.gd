extends Node
## The game comes in two files, because GitHub takes none of more than 100 MB. The program looks for the second one here, before any
## other script is read. A copy of the project, or a program that was never split, holds everything itself and has nothing to look for.

const FILE := "JaxAndPipAdventures_Part2.pck"
const LINK := "https://github.com/minimick50/R-C/raw/windows-build/JaxAndPipAdventures_Windows_Part2.zip"

var whole := true                # everything is here
var wrong := false               # a second part was found, but of another version

func _init() -> void:
	look()

func look() -> void:
	var want := _mark("res://part2_wanted.txt")
	whole = want == ""
	wrong = false
	for folder: String in [home(), ".", "user://"]:
		var path := folder.path_join(FILE)
		if whole or not FileAccess.file_exists(path) or not ProjectSettings.load_resource_pack(path):
			continue
		whole = _mark("res://part2.txt") == want
		wrong = not whole
	if not whole:
		print("PART 2 ", "is of another version" if wrong else "is missing")

func home() -> String:
	return OS.get_executable_path().get_base_dir()

func _mark(path: String) -> String:
	return FileAccess.get_file_as_string(path).strip_edges() if FileAccess.file_exists(path) else ""

## Puts the second part where it will be found next time: beside the program, or among the saved games if that folder may not be written to.
func keep(pack: PackedByteArray) -> bool:
	for folder: String in [home(), "user://"]:
		var f := FileAccess.open(folder.path_join(FILE), FileAccess.WRITE)
		if f:
			var ok := f.store_buffer(pack)
			f.close()
			if ok:
				look()
				return whole
	return false
