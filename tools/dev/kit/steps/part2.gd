extends SceneTree
# Run on the first download alone, with the second one served at http://127.0.0.1:8123/: presses "Get it now" on the title screen.
# godot --main-pack JaxAndPipAdventures.exe --script part2.gd
func _initialize() -> void:
	_go.call_deferred()

func _words() -> Array:
	return current_scene.panel.get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(c): return c.text)

func _go() -> void:
	var parts = root.get_node("Parts")
	print("PART2 before: whole ", parts.whole, " wrong ", parts.wrong)
	change_scene_to_file("res://scenes/menu.tscn")
	for i in 5: await process_frame
	print("PART2 title says ", _words())
	current_scene._fetch_part()
	for bad in [true, false]:
		var get_: HTTPRequest = current_scene.find_children("*", "HTTPRequest", true, false)[-1]
		get_.cancel_request()
		get_.request("http://127.0.0.1:8123/" + ("nothing.zip" if bad else "JaxAndPipAdventures_Windows_Part2.zip"))
		await get_.request_completed
		for i in 8: await process_frame
		print("PART2 after ", "a page that is not there" if bad else "the real file", ": whole ", parts.whole, " title says ", _words())
		if bad:
			current_scene._fetch_part()
	print("PART2 a model from it: ", load("res://assets/models/outlands/barn.glb") != null, ", beside the program: ", FileAccess.file_exists(parts.home().path_join(parts.FILE)), ", among the saves: ", FileAccess.file_exists("user://" + parts.FILE),
		", nothing left over: ", not FileAccess.file_exists("user://part2.zip"))
	quit()
