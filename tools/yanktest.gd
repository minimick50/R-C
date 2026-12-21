extends Node
var main
var t := 0.0
var step := 0
var foe
var kinds := ["gloop", "crab", "pirate"]
var ki := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				m.has_grapple = true
				for e in get_tree().get_nodes_in_group("enemies"):
					if e.global_position.length() < 30: e.queue_free()
				p.global_position = Vector3(2, 2.5, 11)
				p.max_health = 20; p.health = 20
				step = 1; t = 0
		1:
			if t > 0.5:
				var pos = Vector3(2, 2.6, 0)
				var k = kinds[ki]
				if k == "gloop": foe = m.spawn_enemy(pos, Vector3(2,0,0), 6.0, Color(0.3,0.8,0.4), 1.0)
				elif k == "crab": foe = m.spawn_crab(pos, Vector3(2,0,0), 6.0)
				else: foe = m.spawn_pirate(pos, Vector3(2,0,0), 6.0)
				m.cam_rig.yaw = 0.0
				step = 2; t = 0
		2:
			if t > 0.8:
				p.global_position = Vector3(2, 2.0, 11)
				var tg = m.grapple.target
				var dist0 = foe.global_position.distance_to(p.global_position)
				print("%s: target is foe=%s dist=%.1f" % [kinds[ki], tg != null and tg.has("enemy") and tg.enemy == foe, dist0])
				var eye = p.global_position + Vector3.UP * 1.2
				var q = PhysicsRayQueryParameters3D.create(eye, m.grapple._enemy_pos(foe), 1)
				var hit = m.grapple.get_world_3d().direct_space_state.intersect_ray(q)
				print(" ray hit: ", hit.get("collider"), " ", hit.get("position"), " can_use=", m.grapple.can_use(), " yankable=", m.grapple._yankable(foe))
				print(" fired=", m.grapple.fire())
				step = 3; t = 0
		3:
			if t > 0.25 and ki == 2 and not has_meta("s"):
				set_meta("s", 1); shot("yank.png")
			if not m.grapple.busy() and t > 0.1:
				var dist1 = foe.global_position.distance_to(p.global_position)
				var extra = ""
				if "stun" in foe: extra = " stun=%.2f" % foe.stun
				if "mode" in foe: extra = " mode=%s" % foe.mode
				if "hop_timer" in foe: extra = " hop=%.2f" % foe.hop_timer
				print(" after yank dist=%.1f t=%.2f%s" % [dist1, t, extra])
				var hp0 = foe.health
				var dir = (foe.global_position - p.global_position); dir.y = 0
				foe.hit(dir.normalized(), 1)
				print(" sword hit right after: hp %d -> %d" % [hp0, foe.health])
				if is_instance_valid(foe): foe.queue_free()
				ki += 1
				step = 1 if ki < kinds.size() else 9
				t = 0
			if t > 4: print("TIMEOUT"); get_tree().quit()
		9:
			get_tree().quit()
