extends Node
## Dev-only: portraits of the player's boat under sail, frozen in place.
var main
var shot_cam: Camera3D
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var follow := []
func _process(_d):
	if follow.is_empty() or shot_cam == null:
		return
	var b = main.boat
	var target: Vector3 = b.global_position + Vector3(0, follow[3], 0)
	var yaw: float = b.heading + follow[0]
	shot_cam.global_position = target + Vector3(sin(yaw), 0, cos(yaw)) * follow[1] + Vector3(0, follow[2], 0)
	shot_cam.look_at(target)
func snap(n: String, _target: Vector3, yaw: float, dist: float, up: float, ty := 2.2) -> void:
	follow = [yaw - main.boat.heading, dist, up, ty]
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "my_" + n + ".png")
func _ready():
	var tag: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "x"
	var tod: float = float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0.42
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = tod
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	var b = main.boat
	b.global_position = Vector3(60, 0, 210)
	main.player.global_position = b.global_position + Vector3(0, 1, 0)
	main._board_boat()
	b.anchored = false
	b.heading = atan2(-main.wind_dir.x, -main.wind_dir.z) + 1.3
	b.set_sail_level(2)
	await get_tree().create_timer(5.0).timeout
	if OS.get_cmdline_user_args().size() > 2:
		b.set_physics_process(false)
	shot_cam = Camera3D.new()
	shot_cam.fov = 50.0
	main.add_child(shot_cam)
	shot_cam.make_current()
	var c: Vector3 = b.global_position + Vector3(0, 2.2, 0)
	var h: float = b.heading
	await snap(tag + "_a", c, h + 2.3, 13.0, 1.5)
	await snap(tag + "_b", c, h + PI * 0.5, 12.0, 0.6)
	await snap(tag + "_c", c, h - 0.5, 13.0, 4.5)
	await snap(tag + "_d", c, h + 0.35, 6.5, 2.2, 1.0)
	get_tree().quit()
