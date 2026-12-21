extends Node
var main
var t := 0.0
var tt := 0.0
var step := 0
var atk := 0.0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func L(v): return main.hold.to_global(v)
func aim_at(pos):
	var to = pos - main.player.global_position
	main.cam_rig.yaw = atan2(-to.x, -to.z)
func clear_near(c, r):
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(c) < r and not e.is_in_group("grapple_targets"): e.queue_free()
func ring_idx(local_pos):
	var best = -1; var bd = 999.0
	for i in main.grapple.points.size():
		var d = main.grapple.points[i].pos.distance_to(L(local_pos))
		if d < bd: bd = d; best = i
	return best
func hop(local_ring, label):
	var i = ring_idx(local_ring)
	var pt = main.grapple.points[i]
	aim_at(pt.pos)
	await get_tree().create_timer(0.3).timeout
	var tg = main.grapple.target
	var ok = tg != null and tg.has("land") and tg.pos == pt.pos
	print(label, " target ok=", ok)
	if not ok: main.grapple.target = pt
	main.grapple.fire()
	while main.grapple.busy(): await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	var lp = main.hold.to_local(main.player.global_position)
	print(label, " landed local=", lp, " floor=", main.player.is_on_floor())
func _process(d):
	t += d
	tt += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				step = -1
				run()
		50:
			var b = m.hold.boss
			if not is_instance_valid(b) or b.dead:
				print("boss dead t=%.1f hp=%d/%d hooks=%d" % [tt, p.health, p.max_health, get_meta("hooks", 0)])
				step = 51; t = 0
				return
			p.health = maxi(p.health, 6)
			var to_b = b.global_position - p.global_position; to_b.y = 0
			if b.mode == "dazed" or b.plates == 0:
				Input.action_release("shield")
				if to_b.length() > 3.3:
					p.global_position = b.global_position - to_b.normalized() * 3.0 + Vector3.UP * 0.2
				p.facing = to_b.normalized()
				atk -= d
				if atk <= 0: p._attack(); atk = 0.36
			elif b.mode == "recoil":
				Input.action_release("shield")
				aim_at(b.grapple_point())
				if not m.grapple.busy() and m.grapple.target != null and m.grapple.target.has("enemy"):
					if m.grapple.fire(): set_meta("hooks", get_meta("hooks", 0) + 1)
				if not has_meta("bs"): set_meta("bs", 1); shot("hold_boss.png")
			else:
				Input.action_press("shield")
				aim_at(b.global_position)
				if to_b.length() > 5.0 or to_b.length() < 3.0:
					p.global_position = b.global_position - to_b.normalized() * 4.2 + Vector3.UP * 0.2
			if tt > 90: print("TIMEOUT boss hp=", b.health, " plates=", b.plates, " mode=", b.mode); get_tree().quit()
		51:
			if t > 1.0:
				var c = null
				for n in m.get_children():
					if n.get_script() == m.ChestScript and n.chest_id == "hold_prize": c = n
				print("prize chest exists=", c != null, " glass=", m.glass, " cleared=", m.hold_cleared)
				c.open()
				step = 52; t = 0
		52:
			if t > 1.0:
				shot("hold_win.png")
				m.exit_hold()
				step = 53; t = 0
		53:
			if t > 1.0:
				var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
				var data = JSON.parse_string(f.get_as_text())
				print("saved cleared=", data["hold_cleared"], " door=", data["hold_door_open"], " chests=", data["chests"], " in_cave=", m.in_cave, " pos=", p.global_position)
				get_tree().quit()

func run():
	var m = main
	var p = m.player
	m.has_grapple = true
	p.max_health = 20; p.health = 20
	m.enter_hold()
	await get_tree().create_timer(1.0).timeout
	shot("hold_entry.png")
	m._teleport(L(Vector3(0, 0.3, -15)), 0.0)
	clear_near(L(Vector3(0,0,-37)), 10)
	await get_tree().create_timer(0.8).timeout
	aim_at(L(Vector3(-3.4, 3, -26.9)))
	await get_tree().create_timer(0.2).timeout
	shot("hold_chasm.png")
	await hop(Vector3(-3.4, 3.15, -26.9), "pillar")
	await hop(Vector3(2.5, 3.15, -38.6), "far")
	# Pit fall check
	m._teleport(L(Vector3(0, -6, -26)), 0.0)
	await get_tree().create_timer(0.5).timeout
	print("after fall local=", m.hold.to_local(p.global_position), " hp=", p.health)
	m._teleport(L(Vector3(3, 0.3, -50)), 0.0)
	clear_near(L(Vector3(0,0,-54)), 12)
	await get_tree().create_timer(0.8).timeout
	await hop(Vector3(-4.6, 7.15, -51.5), "ledge")
	shot("hold_ledge.png")
	p.global_position = L(Vector3(-6.5, 4.3, -55.5))
	await get_tree().create_timer(0.3).timeout
	var best = null
	for it in m.interactables:
		if it.prompt.contains("chest") and p.global_position.distance_to(it.pos) < it.r and (not it.has("valid") or it.valid.call()): best = it
	print("key chest in reach=", best != null)
	if best: best.action.call()
	await get_tree().create_timer(0.5).timeout
	print("hold_key=", m.hold_key)
	m._teleport(L(Vector3(0, 0.3, -62)), 0.0)
	await get_tree().create_timer(0.5).timeout
	for it in m.interactables:
		if it.prompt.contains("Unlock") and p.global_position.distance_to(it.pos) < it.r and it.valid.call(): it.action.call()
	await get_tree().create_timer(1.5).timeout
	print("door open=", m.hold_door_open)
	m._teleport(L(Vector3(0, 0.3, -66)), PI)
	await get_tree().create_timer(0.3).timeout
	m._teleport(L(Vector3(0, 0.3, -72)), 0.0)
	await get_tree().create_timer(1.0).timeout
	print("fight=", m.hold.fight, " boss=", is_instance_valid(m.hold.boss))
	tt = 0
	step = 50
