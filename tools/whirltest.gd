extends Node
var main
var t := 0.0
var step := 0
var wait := 0.0
var hp0 := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main._board_boat()
	main.boat.global_position = Vector3(122, 0, 100) + Vector3(14, 0, 0)
	hp0 = main.player.health
func _process(d):
	t += d
	wait -= d
	if wait > 0: return
	var dist: float = Vector2(main.boat.global_position.x - 122, main.boat.global_position.z - 100).length()
	match step:
		0:
			if t > 1.5:
				print("idle in whirlpool: dist after 1.5s = %.1f (started 14)" % dist)
				main.cam_rig.yaw = atan2(-(122 - main.boat.global_position.x), -(100 - main.boat.global_position.z)) + 0.3
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "whirlpool.png")
				step = 1
		1:
			if main.player.health < hp0 or t > 12:
				print("bitten=%s at t=%.1f dist now %.1f" % [main.player.health < hp0, t, dist])
				# Escape test: point away with wind behind and full sail.
				main.player.health = main.player.max_health
				main.player.invuln = 99.0
				var out: Vector3 = main.boat.global_position - Vector3(122, 0, 100)
				out.y = 0
				main.wind_dir = out.normalized()
				main.boat.heading = atan2(-out.x, -out.z)
				Input.action_press("move_forward")
				step = 2
				wait = 5.0
		2:
			Input.action_release("move_forward")
			print("escape: dist after 5s full sail = %.1f (radius 18)" % dist)
			step = 3
			main.boat.global_position = Vector3(30, 0, 10)
			main.boat.heading = 0.0
			Input.action_press("move_forward")
			main.wind_dir = main.boat.forward()
			main.get_children().filter(func(n): return n.get_script() == preload("res://scripts/dolphins.gd"))[0].cooldown = 0.0
			wait = 3.5
		3:
			main.cam_rig.yaw = main.boat.heading + 0.9
			var pod0 = main.get_children().filter(func(n): return n.get_script() == preload("res://scripts/dolphins.gd"))[0]
			if pod0.pod[0].node.global_position.y < main.wave_height(pod0.pod[0].node.global_position.x, pod0.pod[0].node.global_position.z) + 0.6:
				return
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "dolphins.png")
			var pod = main.get_children().filter(func(n): return n.get_script() == preload("res://scripts/dolphins.gd"))[0]
			print("dolphins active=%.1f speed=%.1f" % [pod.active, main.boat.speed])
			Input.action_release("move_forward")
			get_tree().quit()
	if t > 40:
		print("TIMEOUT"); get_tree().quit()
