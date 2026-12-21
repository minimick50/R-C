extends Node
var main
var t := 0.0
var step := 0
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
	var p = m.player
	match step:
		0:
			if t > 1.0:
				m.has_grapple = true
				p.global_position = Vector3(1, 2.5, 7)
				var pt = m.grapple.points[0]
				var to = pt.pos - p.global_position
				m.cam_rig.yaw = atan2(-to.x, -to.z)
				step = 1; t = 0
		1:
			if t > 0.8:
				m.cam_rig.pitch = 0.3
				print("target=", m.grapple.target != null, " prompt ok")
				await shot("lh_aim.png")
				print("fired=", m.grapple.fire())
				step = 2; t = 0
		2:
			if not m.grapple.busy() and t > 0.3:
				step = 3; t = 0
		3:
			if t > 1.0:
				print("landed y=%.2f floor=%s pos=%s" % [p.global_position.y, p.is_on_floor(), p.global_position])
				m.cam_rig.yaw += 0.6
				var best = null
				for it in m.interactables:
					if it.prompt.contains("chest") and p.global_position.distance_to(it.pos) < it.r: best = it
				print("chest in reach=", best != null)
				if best: best.action.call()
				step = 4; t = 0
		4:
			if t > 0.6:
				shot("lh_top.png")
				print("glass=", m.glass, " opened=", m.opened_chests)
				get_tree().quit()
