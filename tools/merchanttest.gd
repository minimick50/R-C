extends Node
var main
var t := 0.0
var step := 0
var ship
var fired := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func aim(pos):
	var to = pos - main.boat.global_position
	main.cam_rig.yaw = atan2(-to.x, -to.z)
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				p.global_position = Vector3(0, 3, 3)
				m._board_boat()
				p.max_health = 40; p.health = 40
				m.pearls = 1; m.tod = 0.4; m.sloops_sunk = 2
				step = 1; t = 0
		1:
			if t > 0.5:
				m.boat.global_position = Vector3(60, 0, 20)
				m.sloop_timer = 999
				ship = m.spawn_merchant_raid()
				print("merchant spawned=", ship != null, " guards=", ship.guards.size() if ship else 0)
				step = 2; t = 0
		2:
			if t > 4.0:
				var g = ship.guards[0]
				print("guard dist to ship %.1f engaged=%s, ship state=%s" % [g.global_position.distance_to(ship.global_position), g.engaged, ship.state])
				m.boat.global_position = ship.global_position + Vector3(0, 0, 32)
				aim(ship.global_position)
				await shot("merchant_raid.png")
				step = 3; t = 0
		3:
			var alive = ship.guards.filter(func(g): return is_instance_valid(g) and not g.dead)
			if alive.is_empty():
				print("guards sunk at t=%.1f shots=%d ship state=%s sunk=%d" % [t, fired, ship.state, m.sloops_sunk])
				step = 4; t = 0
			else:
				var g = alive[0]
				var gp = g.global_position
				if (gp - m.boat.global_position).length() > 22.0 or (gp - m.boat.global_position).length() < 12.0:
					m.boat.global_position = gp + (m.boat.global_position - gp).normalized() * 18.0
				var gf = Vector3(-sin(g.heading), 0, -cos(g.heading)) * (8.0 if g.engaged else 11.0)
				aim(gp + gf * (gp.distance_to(m.boat.global_position) / 36.0))
				if m.cannon_cooldown <= 0.0: m._fire_cannon(); fired += 1
				if fmod(t, 3.0) < d: print(" t=%.0f guard hp=%d engaged=%s leaving=%s dist=%.1f yaw=%.2f want=%.2f" % [t, g.health, g.engaged, g.leaving, gp.distance_to(m.boat.global_position), m.cam_rig.yaw, atan2(-(gp - m.boat.global_position).x, -(gp - m.boat.global_position).z)])
				if t > 40: print("FAIL guards alive ", alive.size()); get_tree().quit()
		4:
			if t > 1.0:
				m.boat.global_position = ship.global_position + Vector3(6, 0, 6)
				step = 5; t = 0
		5:
			if t > 0.3:
				print("prompt: ", m.hud.prompt_label.text if "prompt_label" in m.hud else "?")
				var hp0 = p.max_health
				ship.hail()
				print("rescues=%d max_hp %d -> %d ship=%s" % [m.merchant_rescues, hp0, p.max_health, ship.state])
				step = 6; t = 0
		6:
			if t > 0.5 and not has_meta("s"):
				set_meta("s", 1); aim(ship.global_position); await shot("merchant_hail.png")
				for i in 6: m.hud.dialog_input(true, 0)
			if t > 3.0:
				var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
				var data = JSON.parse_string(f.get_as_text())
				print("saved rescues=", data.get("merchant_rescues"), " ship moved=%s" % is_instance_valid(ship))
				get_tree().quit()
