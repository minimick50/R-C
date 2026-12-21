extends Node
var main
var t := 0.0
var step := 0
var foe
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func spawn():
	var c = Vector3(2, 1.85, 3)
	foe = main.spawn_mossguard(c + Vector3(0, 0.6, 0), c, 7.0)
func aim(pos):
	var to = pos - main.player.global_position
	main.cam_rig.yaw = atan2(-to.x, -to.z)
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				for e in get_tree().get_nodes_in_group("enemies"):
					if e.global_position.length() < 30: e.queue_free()
				p.max_health = 40; p.health = 40
				p.global_position = Vector3(2, 2.2, 10)
				spawn()
				step = 1; t = 0
		1:
			if is_instance_valid(foe): aim(foe.global_position)
			if t > 2.0:
				await shot("mossguard.png")
				var dir = (foe.global_position - p.global_position); dir.y = 0; dir = dir.normalized()
				var h0 = foe.health
				foe.hurt = 0; foe.hit(dir, 2)
				print("front sword: hp %d -> %d shield=%s" % [h0, foe.health, foe.has_shield])
				foe.hurt = 0; foe.hit(foe.face, 2)
				print("back sword: hp -> %d" % foe.health)
				step = 2; t = 0
		2:
			if is_instance_valid(foe) and foe.counter_window() and m.counter_target() == foe:
				var h0 = foe.health
				p._attack()
				print("counter started=%s" % (p.countering > 0))
				set_meta("h0", h0)
				step = 3; t = 0
			elif t > 10: print("FAIL never wound up, mode=", foe.mode, " dist ", foe.global_position.distance_to(p.global_position)); step = 4; t = 0
		3:
			if t > 0.8:
				print("after counter: hp %d -> %d mode=%s hp_player=%d" % [get_meta("h0"), foe.health, foe.mode, p.health])
				step = 4; t = 0
		4:
			if t > 2.0:
				m.has_grapple = true
				p.global_position = foe.global_position + foe.face * 9.0 + Vector3.UP * 0.5
				step = 5; t = 0
		5:
			aim(foe.global_position)
			if t > 0.4:
				var tg = m.grapple.target
				print("grapple target is foe=%s" % (tg != null and tg.get("enemy") == foe))
				var ok = m.grapple.fire()
				print(" fired=", ok)
				step = 6; t = 0
		6:
			if t > 0.2 and not has_meta("ms"):
				set_meta("ms", 1); await shot("mossguard_yank.png")
			if t > 1.0:
				print("after grapple: shield=%s mode=%s" % [foe.has_shield, foe.mode])
				var h0 = foe.health
				var dir = (foe.global_position - p.global_position); dir.y = 0; dir = dir.normalized()
				foe.hurt = 0; foe.hit(dir, 2)
				print("front sword no shield: hp %d -> %d" % [h0, foe.health])
				# Bomb a fresh one
				var old = foe
				old.hit(dir, 20)
				spawn()
				step = 7; t = 0
		7:
			if t > 1.0:
				var dir = foe.face * -1.0
				foe.hurt = 0; foe.hit(dir, 3)
				print("bomb from front: shield=%s hp=%d mode=%s" % [foe.has_shield, foe.health, foe.mode])
				step = 8; t = 0
		8:
			if t > 4.0:
				var shields = m.get_children().filter(func(c): return c.name.begins_with("@Node3D") and c.get_child_count() > 3 and c.get_parent() == m).size()
				print("errors check done, foe alive=%s" % is_instance_valid(foe))
				get_tree().quit()
