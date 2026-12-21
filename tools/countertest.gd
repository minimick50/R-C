extends Node
var main
var t := 0.0
var step := 0
var foe
var kinds := ["pirate", "shellback", "barnacle"]
var ki := 0
var hp0 := 0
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
				for e in get_tree().get_nodes_in_group("enemies"):
					if e.global_position.length() < 30: e.queue_free()
				p.max_health = 40; p.health = 40
				step = 1; t = 0
		1:
			if t > 0.5:
				p.global_position = Vector3(2, 2.2, 9)
				var c = Vector3(2, 1.85, 4)
				var k = kinds[ki]
				if k == "pirate": foe = m.spawn_pirate(c + Vector3(0, 0.6, 0), c, 6.0)
				elif k == "shellback": foe = m.spawn_shellback(c + Vector3(0, 0.6, 0), c, 6.0)
				else:
					foe = load("res://scripts/barnacle.gd").new()
					foe.main = m; foe.home = c; foe.home_radius = 6.0
					foe.position = c + Vector3(0, 0.6, 0)
					m.add_child(foe)
				m.cam_rig.yaw = 0.0
				step = 2; t = 0
		2:
			if is_instance_valid(foe) and foe.counter_window() and m.counter_target() == foe:
				var tgt = m.counter_target()
				hp0 = foe.health
				var plates = foe.get("plates")
				print("%s windup at t=%.2f, counter_target ok=%s prompt=%s" % [kinds[ki], t, tgt == foe, m.hud.get("prompt_text") if "prompt_text" in m.hud else "?"])
				if kinds[ki] == "pirate": shot("counter_windup.png")
				p._attack()
				print(" countering=", p.countering > 0)
				step = 3; t = 0
			elif t > 8:
				print(kinds[ki], " never wound up; mode=", foe.mode, " dist=", foe.global_position.distance_to(p.global_position)); step = 4; t = 0
		3:
			if t > 0.12 and kinds[ki] == "pirate" and not has_meta("mid"):
				set_meta("mid", 1); shot("counter_mid.png")
			if p.countering <= 0 and t > 0.4:
				var to = foe.global_position - p.global_position; to.y = 0
				var f = foe.get("face") if foe.get("face") != null else foe.get("facing")
				print(" pos from->to: ", p.counter_from, " -> ", p.counter_to, " foe=", foe.global_position)
				print(" after: hp %d -> %d, mode=%s, player behind=%s, player hp=%d/40%s" % [hp0, foe.health, foe.mode, f.dot(to.normalized()) > 0.2, p.health, (" plates=%d" % foe.plates) if "plates" in foe else ""])
				step = 4; t = 0
		4:
			if is_instance_valid(foe): foe.queue_free()
			ki += 1
			if ki >= kinds.size(): get_tree().quit()
			step = 1; t = 0
