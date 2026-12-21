extends Node
var main
var t := 0.0
var wait := 0.0
var step := 0
var idx := 0
var y0 := 0.0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	wait -= d
	main.player.invuln = 5.0
	if wait > 0:
		return
	match step:
		0:
			if t < 1.0: return
			print("feathers in world: ", get_tree().get_nodes_in_group("feathers").size())
			step = 1
		1:
			if idx < main.FEATHER_SPOTS.size():
				if idx == 2:
					main.player.global_position = main.FEATHER_SPOTS[idx] + Vector3(-1.5, -0.3, 1.0)
					main.cam_rig.yaw = 0.6
					wait = 0.05
					step = 5
					return
				main.player.global_position = main.FEATHER_SPOTS[idx] + Vector3(0, -0.6, 0)
				main.player.velocity = Vector3.ZERO
				idx += 1
				wait = 0.4
			else:
				print("collected: ", main.feathers.size(), " glass=", main.glass)
				main.player.global_position = Vector3(105 - 6.5, 2.4, -50 + 3.5)
				wait = 0.5
				step = 2
		5:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "feather.png")
			main.player.global_position = main.FEATHER_SPOTS[idx] + Vector3(0, -0.6, 0)
			idx += 1
			wait = 0.4
			step = 1
		2:
			print("prompt at wren: ", main.hud.prompt_label.text)
			tap("interact"); wait = 0.3; step = 3
		3:
			if main.state == "dialog":
				tap("interact"); wait = 0.25
			else:
				print("wren_paid=", main.wren_paid, " glider=", main.has_glider, " max_hp=", main.player.max_health)
				main.player.global_position = Vector3(0, 30, 20)
				main.player.velocity = Vector3.ZERO
				Input.action_press("jump")
				Input.action_press("move_forward")
				y0 = 30.0
				wait = 2.0; step = 4
		4:
			var fell: float = y0 - main.player.global_position.y
			print("glide: fell %.1f m in 2 s, gliding=%s, moved z=%.1f" % [fell, main.player.gliding, main.player.global_position.z - 20.0])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "glide.png")
			Input.action_release("jump")
			Input.action_release("move_forward")
			get_tree().quit()
	if t > 60:
		print("TIMEOUT"); get_tree().quit()
