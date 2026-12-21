extends Node
var main
var t := 0.0
var step := 0
var wait := 0.0
var g0 := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
const TS = preload("res://scripts/target.gd")
const C := Vector3(-150, 0, 110)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func face(p: Vector3):
	var d: Vector3 = p - main.player.global_position
	main.cam_rig.yaw = atan2(-d.x, -d.z)
func targets():
	var r = []
	for n in main.get_children():
		if n.get_script() == TS:
			r.append(n)
	return r
func _process(d):
	t += d
	wait -= d
	main.player.invuln = 5.0
	main.player.health = main.player.max_health
	if wait > 0.0:
		return
	match step:
		0:
			if t > 1.0:
				main.player.global_position = C + Vector3(0, 4.3, 1.8)
				main.player.velocity = Vector3.ZERO
				wait = 0.6
				step = 1
		1:
			print("prompt near chest: ", main.hud.prompt_label.text)
			tap("interact")
			wait = 0.5
			step = 2
		2:
			if main.state == "dialog":
				tap("interact")
				wait = 0.4
			else:
				print("has_boomerang=", main.has_boomerang)
				var tg = targets()[0]
				main.player.global_position = tg.global_position + Vector3(6, -6.5 + 0.5, 6)
				main.player.global_position.y = 2.4
				wait = 0.6
				step = 3
		3:
			face(targets()[0].global_position)
			tap("boomerang")
			wait = 0.25
			step = 4
		4:
			get_viewport().get_texture().get_image().save_png(SHOTS + "boomerang.png")
			wait = 1.5
			step = 5
		5:
			print("target1 lit=", targets()[0].lit, " boomerang busy=", main.boomerang_node != null)
			var tg = targets()[1]
			main.player.global_position = Vector3(tg.global_position.x + 3, 4.4, tg.global_position.z + 7)
			wait = 0.6
			step = 6
		6:
			face(targets()[1].global_position)
			tap("boomerang")
			wait = 2.2
			step = 7
		7:
			print("target2 lit=", targets()[1].lit)
			get_viewport().get_texture().get_image().save_png(SHOTS + "cage_open.png")
			main.player.global_position = C + Vector3(9, 2.4, -1.2)
			wait = 0.6
			step = 8
		8:
			print("prompt at cage chest: ", main.hud.prompt_label.text)
			tap("interact")
			wait = 0.6
			step = 9
		9:
			print("hearts max=", main.player.max_health, " opened=", main.opened_chests)
			main.player.global_position = Vector3(30, 0.6, 30)
			main.player.global_position = C + Vector3(-3, 2.4, 9)
			for n in main.get_children():
				if n.get_script() == preload("res://scripts/divebird.gd"):
					n.queue_free()
			g0 = main.glass
			main.spawn_pickup("glass", 20, main.player.global_position + Vector3(0, 0.3, -10))
			wait = 0.4
			step = 10
		10:
			face(main.player.global_position + Vector3(0, 0, -10))
			tap("boomerang")
			wait = 0.3
			step = 15
		15:
			if main.boomerang_node:
				print("aim=", main.boomerang_node.target, " player=", main.player.global_position, " carried=", main.boomerang_node.carried.size())
			wait = 2.2
			step = 11
		11:
			print("glass gained via boomerang: ", main.glass - g0)
			var s = FileAccess.get_file_as_string("user://gale_isles_save.json")
			print("saved has_boomerang: ", JSON.parse_string(s).get("has_boomerang"))
			get_tree().quit()
	if t > 60:
		print("TIMEOUT step=", step)
		get_tree().quit()
