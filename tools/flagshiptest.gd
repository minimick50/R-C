extends Node
var main
var t := 0.0
var step := 0
var fs
var cap
var fired := 0
var hp_before := 0
var counters := 0
var hooks := 0
var swings := 0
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
				m.bounty_claimed = true; m.has_grapple = true; m.tod = 0.4; m.pearls = 3
				m.sloop_timer = 9999
				m._maybe_spawn_flagship()
				fs = m.flagship
				m.boat.global_position = m.FLAGSHIP_POS + Vector3(24, 0, 10)
				step = 1; t = 0
		1:
			aim(fs.global_position + Vector3(0, 3, 0))
			if t > 3.0:
				await shot("flagship.png")
				hp_before = p.health
				step = 2; t = 0
		2:
			var alive = fs.guns.filter(func(g): return not g.dead)
			if alive.is_empty():
				print("guns down at t=%.1f shots=%d phase=%s boat hp %d -> %d" % [t, fired, fs.phase, hp_before, p.health])
				step = 3; t = 0
			else:
				var g = alive[0]
				var gp = g.global_position
				var want = fs.global_position + Vector3(18.0 * g.side, 0, g.position.z + 6)
				m.boat.global_position = want
				aim(gp)
				if m.cannon_cooldown <= 0.0: m._fire_cannon(); fired += 1
				if t > 40: print("FAIL guns alive ", alive.size()); get_tree().quit()
		3:
			if t > 1.0:
				m.boat.global_position = fs.global_position + Vector3(9, 0, 1)
				step = 4; t = 0
		4:
			if t > 0.4:
				print("prompt=", m.hud.prompt_label.text if "prompt_label" in m.hud else "?", " can_board=", fs.can_board())
				fs.board()
				step = 5; t = 0
		5:
			if t > 0.3 and not has_meta("db"):
				set_meta("db", 1)
				for i in 4: m.hud.dialog_input(true, 0)
			if t > 1.5:
				cap = fs.captain
				var sp = p.get_world_3d().direct_space_state
				for yy in [2.7, 3.0, 3.6, 4.0]:
					var a = fs.global_position + Vector3(1.5, yy, 0)
					var b = fs.global_position + Vector3(3.8, yy, 0)
					var r = sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
					print("probe y=%.1f hit=%s" % [yy, r.get("position")])
				print("on deck: player y=%.2f floor=%s in_boat=%s captain=%s phase=%s" % [p.global_position.y, p.is_on_floor(), p.in_boat, cap != null, fs.phase])
				await shot("flagship_duel.png")
				step = 6; t = 0
		6:
			for i in 2: m.hud.dialog_input(true, 0)
			if fs.phase == "board" and not has_meta("rs"):
				set_meta("rs", 1)
				print("RESET seen: local=", p.global_position - fs.global_position, " vel=", p.velocity, " countering=", p.countering, " floor=", p.is_on_floor(), " prev=", get_meta("prev", null))
			set_meta("prev", [p.global_position - fs.global_position, p.countering, cap.mode if is_instance_valid(cap) else ""])
			if not is_instance_valid(cap) or cap.dead:
				print("captain beaten t=%.1f counters=%d hooks=%d swings=%d player hp=%d/%d" % [t, counters, hooks, swings, p.health, p.max_health])
				step = 7; t = 0
				return
			p.health = maxi(p.health, 10)
			var to = cap.global_position - p.global_position; to.y = 0
			if m.counter_target() == cap:
				p.facing = to.normalized(); p._attack(); counters += 1
			elif cap.mode == "staggered" and to.length() < 2.6:
				p.facing = to.normalized(); p._attack(); swings += 1
			elif cap.can_grapple() and to.length() > 4.0 and not m.grapple.busy():
				m.cam_rig.yaw = atan2(-to.x, -to.z)
				if m.grapple.target != null and m.grapple.target.get("enemy") == cap:
					m.grapple.fire(); hooks += 1
			elif fmod(t, 0.6) < d and to.length() < 2.6:
				p.facing = to.normalized(); p._attack(); swings += 1
			if fmod(t, 5.0) < d: print(" t=%.0f cap hp=%d mode=%s phase=%s crew=%d state=%s dist=%.1f cap=%s p=%s paused=%s" % [t, cap.health, cap.mode, fs.phase, fs.crew.size(), m.state, to.length(), cap.global_position, p.global_position, get_tree().paused])
			if t > 90: print("FAIL duel timeout cap hp=", cap.health); get_tree().quit()
		7:
			if t > 0.5 and not has_meta("w"):
				set_meta("w", 1)
				for i in 4: m.hud.dialog_input(true, 0)
				var ch = null
				for c in m.get_children():
					if c.get_script() == m.ChestScript and c.chest_id == "flagship": ch = c
				print("won: beaten=%s glass=%d chest=%s" % [m.flagship_beaten, m.glass, ch != null])
				await shot("flagship_won.png")
			if t > 1.5:
				fs.return_to_boat()
				print("back in boat=%s" % p.in_boat)
				var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
				var data = JSON.parse_string(f.get_as_text())
				print("saved flagship_beaten=", data.get("flagship_beaten"))
				get_tree().quit()
