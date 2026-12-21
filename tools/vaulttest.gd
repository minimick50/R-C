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
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func vp(v): return main.vault.to_global(v)
func clear_near(pos, r):
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(pos) < r: e.queue_free()
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				m.has_bombs = true
				m.bombs = 10
				m.player.max_health = 20; m.player.health = 20
				clear_near(m.VAULT_HATCH, 30)
				p.global_position = m.VAULT_HATCH + Vector3(0, 0.5, 4.5)
				m.cam_rig.yaw = 0.0
				m.cam_rig.snap()
				step = 1; t = 0
		1:
			m.cam_rig.yaw = 0.0
			if t > 0.5 and not has_meta("s1"):
				set_meta("s1", 1)
				shot("vault_hatch.png")
				tap("bomb")
			if t > 3.5:
				print("vault_open=", m.vault_open)
				shot("vault_hatch_open.png")
				p.global_position = m.VAULT_HATCH + Vector3(0, 0.5, 0.6)
				step = 2; t = 0
		2:
			if t > 0.3:
				print("prompt at hatch: ", m.hud.prompt_text if "prompt_text" in m.hud else "?")
				m.enter_vault()
				step = 3; t = 0
		3:
			if t > 1.0 and not has_meta("s3"):
				set_meta("s3", 1)
				print("in_cave=", m.in_cave, " player local=", m.vault.to_local(p.global_position))
				shot("vault_entry.png")
			if t > 1.5:
				clear_near(vp(Vector3(0, 0, -20)), 14)
				p.global_position = vp(Vector3(0, 0.5, -23.5))
				m.cam_rig.yaw = 0.0
				m.cam_rig.snap()
				step = 4; t = 0
		4:
			m.cam_rig.yaw = 0.0
			if t > 0.5 and not has_meta("s4"):
				set_meta("s4", 1)
				shot("vault_wall.png")
				tap("bomb")
			if t > 3.5:
				print("wall open=", m.vault_wall_open, " hp=", p.health)
				p.global_position = vp(Vector3(0, 0.5, -37))
				m.cam_rig.yaw = 0.0
				m.cam_rig.snap()
				step = 5; t = 0
		5:
			if t > 0.8 and not has_meta("s5"):
				set_meta("s5", 1)
				shot("vault_pit.png")
				p.global_position = vp(Vector3(0, 0.5, -44))
			if t > 2.5:
				print("after pit fall: hp=", p.health, " local=", m.vault.to_local(p.global_position))
				for tg in get_tree().get_nodes_in_group("hittable"):
					if tg.get_script() == m.vault.TargetScript and m.vault.to_local(tg.global_position).z < -50:
						tg.hit(Vector3.FORWARD, 1)
				step = 6; t = 0
		6:
			if t > 2.0:
				print("bridge=", m.vault_bridge, " bridge y=", m.vault.bridge.position.y)
				p.global_position = vp(Vector3(0, 0.5, -38))
				m.cam_rig.yaw = 0.0
				m.cam_rig.snap()
				step = 7; t = 0
		7:
			Input.action_press("move_forward")
			if t > 2.2:
				Input.action_release("move_forward")
				print("walked over bridge, local=", m.vault.to_local(p.global_position))
				shot("vault_bridge.png")
				clear_near(vp(Vector3(-22, 0, -52)), 10)
				for c in m.get_children():
					if "chest_id" in c and c.chest_id == "vault_key": c.open()
				step = 8; t = 0
		8:
			if t > 1.0:
				print("vault_key=", m.vault_key)
				p.global_position = vp(Vector3(0, 0.5, -56.5))
				step = 9; t = 0
		9:
			if t > 0.3 and not has_meta("s9"):
				set_meta("s9", 1)
				m.vault._vault_unlock()
			if t > 2.0:
				print("door open=", m.vault_door_open)
				p.global_position = vp(Vector3(0, 0.5, -66))
				m.cam_rig.yaw = 0.0
				m.cam_rig.snap()
				step = 10; t = 0
		10:
			if t > 1.0 and not has_meta("s10"):
				set_meta("s10", 1)
				print("fight=", m.vault.fight, " boss=", m.hud.boss_name)
				shot("vault_boss.png")
			if t > 1.2:
				var b = m.vault.boss
				if is_instance_valid(b) and not b.dead:
					if b.mode != "stunned": b._stun(2.0)
					b.hurt = 0
					b.hit(Vector3.FORWARD, 1)
				else:
					clear_near(vp(Vector3(0, 0, -74)), 16)
				if m.vault_cleared:
					print("cleared at t=%.1f" % t)
					step = 11; t = 0
				if t > 30: print("TIMEOUT"); get_tree().quit()
		11:
			if t > 1.0:
				for c in m.get_children():
					if "chest_id" in c and c.chest_id == "vault_prize": c.open()
			if t > 2.0:
				for i in 4: m.hud.dialog_input(true, 0)
				print("big_bag=", m.big_bag, " bombs=", m.bombs, " cap=", m.bomb_cap())
				var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved: open=%s wall=%s bridge=%s door=%s cleared=%s big=%s" % [s.vault_open, s.vault_wall_open, s.vault_bridge, s.vault_door_open, s.vault_cleared, s.big_bag])
				shot("vault_win.png")
				m.exit_vault()
				step = 12; t = 0
		12:
			if t > 0.5:
				print("after exit in_cave=", m.in_cave, " pos=", p.global_position)
				print(m.progress_text())
				get_tree().quit()
