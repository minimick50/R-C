extends Node
var main
var t := 0.0
var wait := 0.0
var step := 0
var shots := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
const S := Vector3(-80, 0, 95)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main._board_boat()
	main.boat.global_position = S + Vector3(0, 0, 16)
	main.boat.heading = 0.0
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	wait -= d
	if wait > 0: return
	match step:
		0:
			if t > 1.0:
				main.cam_rig.yaw = 0.0
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "seastack.png")
				# Sword-strength hit first: should only hint.
				var st = main.get_children().filter(func(n): return n.get_script() == preload("res://scripts/seastack.gd"))[0]
				st.hit(Vector3.FORWARD, 1)
				print("weak hit message: ", main.hud.banner.text if "banner" in main.hud else "?")
				step = 1
		1:
			main.boat.global_position = S + Vector3(0, 0, 16)
			main.boat.speed = 0.0
			main.cam_rig.yaw = 0.0
			if main.stacks_broken.size() > 0:
				print("broken after %d shots; stacks=%s" % [shots, main.stacks_broken])
				wait = 2.0
				step = 2
			elif main.cannon_cooldown <= 0.0:
				tap("attack")
				shots += 1
				wait = 0.9
			if shots > 8:
				print("FAILED to break"); get_tree().quit()
		2:
			var floating := 0
			for n in main.get_children():
				if n.get_script() == preload("res://scripts/pickup.gd") and n.floating and n.global_position.distance_to(S) < 8:
					floating += 1
			print("floating treasure near stack: ", floating)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "seastack_broken.png")
			var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
			print("saved stacks: ", s.get("stacks_broken"))
			get_tree().quit()
	if t > 30:
		print("TIMEOUT"); get_tree().quit()
