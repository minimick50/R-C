extends Node
var main
var t := 0.0
var step := 0
var last := ""
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				p.max_health = 10; p.health = 10; m.vault_open = true; m.vault_wall_open = true; m.vault_bridge = true; m.vault_door_open = true
				m.enter_vault()
				p.global_position = m.vault.to_global(Vector3(0, 0.5, -66))
				step = 1; t = 0
		1:
			var b = m.vault.boss
			if not is_instance_valid(b):
				if m.vault_cleared:
					print("WIN at t=%.1f hp=%d/%d" % [t, p.health, p.max_health]); get_tree().quit()
				else:
					for e in get_tree().get_nodes_in_group("enemies"):
						if e.global_position.distance_to(m.vault.to_global(Vector3(0, 0, -74))) < 16: e.hit(Vector3.FORWARD, 10)
				if t > 130: print("FAIL stuck after boss"); get_tree().quit()
				return
			if b.dead:
				return
			var to = b.global_position - p.global_position
			m.cam_rig.yaw = atan2(-to.x, -to.z)
			if b.mode != last:
				print("t=%.1f mode=%s boss hp=%d player hp=%d" % [t, b.mode, b.health, p.health]); last = b.mode
			if b.mode == "stunned":
				Input.action_release("shield")
				if Vector2(to.x, to.z).length() > 2.8:
					Input.action_press("move_forward")
				else:
					Input.action_release("move_forward")
					if int(t * 10) % 3 == 0:
						Input.action_press("attack")
					else:
						Input.action_release("attack")
			else:
				Input.action_release("move_forward"); Input.action_release("attack")
				Input.action_press("shield")
			if p.health <= 0 or t > 120:
				print("FAIL t=%.1f boss hp=%d player hp=%d" % [t, b.health, p.health]); get_tree().quit()
