extends Node
var main
var t := 0.0
var step := 0
var wait := 0.0
var shot := false
var hp0 := 0
var sword_kills := 0
const BS = preload("res://scripts/divebird.gd")
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
const E := Vector3(105, 0, -50)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.has_boomerang = true
func birds():
	var r = []
	for n in main.get_children():
		if n.get_script() == BS and not n.dead and n.home == E:
			r.append(n)
	return r
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	wait -= d
	if wait > 0.0:
		return
	match step:
		0:
			if t > 1.0:
				main.player.global_position = E + Vector3(7, 2.4, 7)
				hp0 = main.player.health
				print("birds alive: ", birds().size())
				step = 1
		1:
			var b = birds()[0] if birds().size() > 0 else null
			for bb in main.get_children():
				if bb.get_script() == BS and bb.mode == "dive" and not shot and bb.dive_t > 0.5:
					shot = true
					var dd: Vector3 = bb.global_position - main.player.global_position
					main.cam_rig.yaw = atan2(dd.x, dd.z)
					get_viewport().get_texture().get_image().save_png(SHOTS + "divebird.png")
			if main.player.health < hp0:
				print("bird hit the player at t=%.1f" % t)
				step = 2
			elif t > 20:
				print("bird never hit player")
				step = 2
		2:
			main.player.invuln = 99.0
			main.player.health = main.player.max_health
			if birds().size() == 0:
				print("bird killed (sword)")
				main.spawn_divebird(E, 10.0)
				step = 4
			else:
				var b = birds()[0]
				var dd: Vector3 = b.global_position - main.player.global_position
				if b.mode == "dive" and Vector2(dd.x, dd.z).length() < 3.0 and dd.y < 2.0:
					main.player.facing = Vector3(dd.x, 0, dd.z).normalized()
					tap("attack")
					print("sword swing at dive, bird hp=", b.health)
					wait = 0.5
				elif false:
					main.cam_rig.yaw = atan2(-dd.x, -dd.z)
					tap("boomerang")
					print("boomerang thrown, bird hp=", b.health)
					wait = 1.8
			if t > 60:
				print("TIMEOUT birds left ", birds().size())
				get_tree().quit()
		4:
			main.player.invuln = 99.0
			if birds().size() > 0:
				var b = birds()[0]
				if b.mode == "circle" and main.boomerang_node == null:
					var dd: Vector3 = b.global_position - main.player.global_position
					main.cam_rig.yaw = atan2(-dd.x, -dd.z)
					tap("boomerang")
					print("boomerang thrown, bird hp=", b.health, " dist=", dd.length())
					wait = 0.1
					step = 5
			else:
				print("bird killed (boomerang)")
				get_tree().quit()
			if t > 70:
				print("TIMEOUT")
				get_tree().quit()
		5:
			print("   locked: ", main.boomerang_node.target_node if main.boomerang_node else "gone", " mode=", birds()[0].mode if birds().size() else "-")
			wait = 1.7
			step = 4
