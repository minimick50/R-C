extends Node
var main
var t := 0.0
var step := 0
var gloop
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
const FoamScript = preload("res://scripts/foamball.gd")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	var p = main.player
	match step:
		0:
			if t > 1.0:
				for e in get_tree().get_nodes_in_group("enemies"):
					if e.global_position.distance_to(p.global_position) < 40: e.queue_free()
				main.cam_rig.yaw = 0.0
				p.facing = Vector3(0, 0, -1)
				main.spawn_enemy(p.global_position + Vector3(0, 0.5, -3), p.global_position, 8.0, Color(0.6, 0.35, 0.9))
				Input.action_press("shield")
				step = 1
		1:
			main.cam_rig.yaw = 0.0
			if t > 3.0 and step == 1:
				step = 2
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "shield.png")
				print("gloops near: ", get_tree().get_nodes_in_group("enemies").filter(func(e): return e.global_position.distance_to(p.global_position) < 10).size())
				main.cam_rig.yaw = 0.0
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "shield_side.png")
		2:
			main.cam_rig.yaw = 0.0
			if t > 7.0:
				print("blocking for 6s: health=%d/%d blocking=%s" % [p.health, p.max_health, p.blocking])
				var ok_back: bool = p.take_damage(1, Vector3(0, 0, -1)) # hit from behind
				print("hit from behind blocked? ", ok_back, " health=", p.health)
				p.invuln = 0.0
				var f := FoamScript.new()
				f.main = main
				f.velocity = Vector3(0, 2, 10)
				main.add_child(f)
				f.global_position = p.global_position + Vector3(0, 0.9, -1.5)
				step = 3
				t = 0.0
				set_meta("f", f)
		3:
			var ff = get_meta("f")
			if is_instance_valid(ff):
				if ff.reflected: set_meta("was_ref", true)
				print("ball d=", (p.global_position + Vector3.UP * 0.9 - ff.global_position), " inv=", p.invuln, " blk=", p.blocking)
			if t > 0.6:
				print("was reflected: ", has_meta("was_ref"))
				var f = get_meta("f")
				print("health after spit from front: ", p.health, " reflected=", f.reflected if is_instance_valid(f) else "freed")
				Input.action_release("shield")
				p.invuln = 0.0
				step = 4
				t = 0.0
		4:
			if t > 5.0:
				print("health after 5s without shield: ", p.health)
				get_tree().quit()
