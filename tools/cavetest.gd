extends Node
var main
var t := 0.0
var wait := 0.0
var step := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
const TS = preload("res://scripts/target.gd")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.has_boomerang = true
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func D(v: Vector3) -> Vector3:
	return main.dungeon.to_global(v)
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n + ".png")
func face(p: Vector3):
	var d: Vector3 = p - main.player.global_position
	main.cam_rig.yaw = atan2(-d.x, -d.z)
func goto(v: Vector3):
	main.player.global_position = D(v)
	main.player.velocity = Vector3.ZERO
func _process(d):
	t += d
	wait -= d
	main.player.invuln = 5.0
	main.player.health = main.player.max_health
	if wait > 0:
		return
	match step:
		0:
			if t > 1.0:
				main.player.global_position = main.CAVE_MOUTH + Vector3(0, 0.5, -2.5)
				main.cam_rig.yaw = PI
				wait = 0.5; step = 1
		1:
			print("prompt at mouth: ", main.hud.prompt_label.text)
			shot("cave_mouth")
			tap("interact"); wait = 1.2; step = 2
		2:
			print("in_cave=", main.in_cave, " player=", main.player.global_position)
			main.cam_rig.yaw = 0.0
			shot("cave_entry"); wait = 0.3; step = 3
		3:
			goto(Vector3(-2, 0.5, -17)); wait = 0.5; step = 4
		4:
			var tg = []
			for n in main.get_children():
				if n.get_script() == TS and n.global_position.x > 500 and n.global_position.z < 900: tg.append(n)
			for x in tg:
				if not x.lit and main.boomerang_node == null:
					face(x.global_position); tap("boomerang"); wait = 1.6
					return
			if tg.all(func(x): return x.lit):
				print("gate targets lit; gate valid=", is_instance_valid(main.dungeon.gate))
				shot("cave_birdhall")
				wait = 1.5; step = 5
		5:
			print("gate gone=", not is_instance_valid(main.dungeon.gate))
			goto(Vector3(-21, 0.5, -18.8)); wait = 0.5; step = 6
		6:
			print("prompt at key chest: ", main.hud.prompt_label.text)
			tap("interact"); wait = 0.5; step = 7
		7:
			print("has key=", main.has_small_key)
			goto(Vector3(0, 0.5, -25.5)); wait = 0.5; step = 8
		8:
			print("prompt at door: ", main.hud.prompt_label.text)
			tap("interact"); wait = 1.6; step = 9
		9:
			print("door open=", main.cave_door_open, " key=", main.has_small_key)
			goto(Vector3(0, 0.5, -36)); wait = 1.0; step = 10
		10:
			print("fight=", main.dungeon.fight, " bar=", main.hud.boss_name)
			face(main.dungeon.queen.global_position)
			shot("cave_queen"); step = 11
		11:
			# Hammer every enemy in the hall with sword hits.
			for e in get_tree().get_nodes_in_group("enemies"):
				var off: Vector3 = e.global_position - D(Vector3(0, 0, -42))
				if absf(off.x) < 11 and absf(off.z) < 11 and absf(off.y) < 6:
					e.hit(Vector3.FORWARD, 2)
			wait = 0.45
			if main.dungeon.fight == "done":
				print("cleared=", main.cave_cleared)
				wait = 1.0; step = 12
		12:
			goto(Vector3(0, 0.5, -45.2)); wait = 0.5; step = 13
		13:
			print("prompt at prize: ", main.hud.prompt_label.text)
			tap("interact"); wait = 0.6; step = 14
		14:
			print("max hp=", main.player.max_health)
			shot("cave_cleared")
			goto(Vector3(0, 0.5, -40.5)); wait = 0.5; step = 15
		15:
			print("prompt at exit: ", main.hud.prompt_label.text)
			tap("interact"); wait = 1.2; step = 16
		16:
			print("in_cave=", main.in_cave, " pos=", main.player.global_position, " floor=", main.player.is_on_floor())
			shot("cave_exit")
			var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
			print("save: cleared=", s.get("cave_cleared"), " door=", s.get("cave_door_open"), " chests=", s.get("chests"))
			get_tree().quit()
	if t > 90:
		print("TIMEOUT step=", step); get_tree().quit()
