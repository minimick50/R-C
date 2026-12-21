extends Node
var main
var t := 0.0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func _process(d):
	t += d
	var m = main
	m.fort_freed = true
	m.player.global_position = Vector3(0, 2.2, 8)
	m.cam_rig.yaw = 0.0
	m.cam_rig.pitch = -0.05
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1); shot("zoom0.png")
	if t > 1.1: Input.action_press("spyglass")
	if t > 1.3 and not has_meta("b"):
		set_meta("b", 1); print("z=", m.cam_rig.zoom); shot("zoom_half.png")
	if t > 2.0 and not has_meta("c"):
		set_meta("c", 1); print("z=", m.cam_rig.zoom); shot("zoom1.png")
	if t > 2.2: get_tree().quit()
