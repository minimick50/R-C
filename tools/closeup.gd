extends Node
## Dev-only: close-up portrait shots of the hero and townsfolk.
var main
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	var tag: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "x"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.4
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	main.player.global_position = Vector3(3, 2, 6)
	main.cam_rig.distance = 3.2
	main.cam_rig.pitch = -0.12
	main.cam_rig.yaw = PI
	main.cam_rig.snap()
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "close_hero_" + tag + ".png")
	var brine: Node3D = null
	for n in main.get_children():
		if n.get_script() == main.NpcScript:
			brine = n
			break
	if brine:
		main.player.global_position = brine.global_position + Vector3(2.5, 0.2, 2.5)
		main.cam_rig.distance = 4.5
		main.cam_rig.yaw = PI * 0.25
		main.cam_rig.snap()
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "close_npc_" + tag + ".png")
	get_tree().quit()
