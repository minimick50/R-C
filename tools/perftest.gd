extends Node
var main
var t := 0.0
var i := 0
var spots = [["home", Vector3(0, 2.5, 6), 0.0], ["fort", Vector3(165, 2.5, -130), PI], ["ruin", Vector3(25, 3, 160), PI], ["sea mid", Vector3(60, 2, 0), -PI/2]]
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 1.5 + i * 1.5 and i < spots.size():
		var s = spots[i]
		if i > 0: print("%s: draw calls=%d objects=%d prims=%d nodes=%d fps=%d" % [spots[i-1][0] if i > 0 else "", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Engine.get_frames_per_second()])
		main.player.global_position = s[1]
		main.cam_rig.yaw = s[2]
		main.cam_rig.snap()
		i += 1
	if i >= spots.size() and t > 1.5 + i * 1.5:
		print("last: draw calls=%d objects=%d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
		get_tree().quit()
