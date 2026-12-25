extends Node
## Automated playthrough used for testing. Not part of the game.
var shots := "/tmp/claude-0/s/798204228421/scratchpad/shots/"
var w: Node

func _ready():
	ShipScene.wanted = OS.get_environment("CC_SHIP") != ""
	BossReveal.wanted = ShipScene.wanted
	if OS.get_environment("CC_SHOTS") != "":
		shots = OS.get_environment("CC_SHOTS").trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(shots)
	if OS.has_environment("CC_AUDIT"):
		add_child(load("res://tools/dev/audit.gd").new())
	if OS.get_environment("CC_TEST") == "off":
		return
	if OS.get_environment("CC_TEST") == "script":
		await script_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "compile":
		compile_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "halcyon":
		await halcyon_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "tessaly":
		await tessaly_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "seekdbg":
		await seek_debug()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "magdbg":
		await magmaw_debug()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "oriel":
		await oriel_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "mexec":
		await mexec_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "mdisc":
		await mdisc_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "vesper":
		await vesper_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "chars":
		await chars_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "flight":
		await flight_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "vglide":
		await vglide_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "jobs":
		await jobs_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "jubilee":
		await jubilee_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "jubileeboss":
		await jubileeboss_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "farthing":
		await farthing_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "farthingboss":
		await farthing_boss_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "vesperboss":
		await vesper_boss_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "havenboss":
		await haven_boss_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "haven":
		await haven_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "seren":
		await seren_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "meridian":
		await meridian_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "kgrav":
		await kgrav_debug()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "kaldra":
		await kaldra_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "embrys":
		await embrys_test()
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "solenne":
		await solenne_test()
		get_tree().quit()
		return
	Game.new_game()
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/jungle.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(3.5)
	if OS.get_environment("CC_TEST") == "perf":
		await skip()
		var total := 0.0
		var phys := 0.0
		for i in 300:
			await get_tree().process_frame
			total += Performance.get_monitor(Performance.TIME_PROCESS)
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		print("PERF avg process ms: ", total / 300.0 * 1000.0, "  avg physics ms: ", phys / 300.0 * 1000.0, " objects: ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		get_tree().quit()
		return
	if OS.get_environment("CC_TEST") == "combat":
		await combat_test()
		get_tree().quit()
		return
	await shot("01_intro_dialogue")
	await skip()
	log_state("after intro")
	await wait(0.5)
	await shot("02_ship")
	w.player.yaw += PI
	await wait(0.6)
	await shot("02b_ship_front")
	w.player.yaw -= PI
	w._on_ship_hatch()
	await skip()
	log_state("after hatch")
	# Walk the trail
	tp(Vector3(4, 0, 100), PI)
	await wait(1.5)
	await shot("03_trail")
	tp(Vector3(1, 0, 75), PI)
	await wait(0.8)
	await shot("04_bridge")
	tp(Vector3(0, 0, 36), PI)
	await wait(1.0)
	await shot("05_town_gate")
	log_state("at town")
	tp(Vector3(12, 0, -3), PI * 0.5 + PI)
	await wait(0.6)
	await shot("06_town_plaza")
	w._talk_dez(); await wait(0.3); await shot("07_dialogue_dez"); await skip()
	w._talk_oona(); await skip()
	log_state("after oona")
	tp(Vector3(-1, 0, -42), PI)
	await wait(0.5)
	w._talk_kito(); await skip()
	await wait(0.4)
	await shot("08_range")
	for t in w.targets: t.take_damage(50, Vector3.ZERO, "bolt")
	await wait(0.5)
	log_state("after targets")
	tp(Vector3(56, 0, -70), PI)
	await wait(1.0)
	await shot("09_camp")
	w._clue_recorder(); await skip()
	w._clue_map(); await skip()
	w._clue_case(); await skip()
	log_state("after clues")
	tp(Vector3(-10, 0, -120), -PI*0.5)
	await wait(1.0)
	await shot("10_ruins")
	log_state("at ruins")
	for c in w.crystals: c.take_damage(50, Vector3.ZERO, "bolt")
	await wait(0.5)
	log_state("after pylons")
	tp(Vector3(-34, 0.5, -120), -PI*0.5)
	await wait(2.0)
	await shot("11_boss")
	log_state("boss start")
	# Fight: half health, shield, then finish
	w.player.equip("blaster")
	Input.action_press("fire")
	await wait(1.0)
	Input.action_release("fire")
	await shot("11b_combat")
	w.boss.take_damage(700, Vector3.ZERO, "bolt")
	await wait(0.5)
	await shot("12_boss_shield")
	w.boss.take_damage(500, Vector3.ZERO, "phaser")
	w.boss.take_damage(700, Vector3.ZERO, "bolt")
	await wait(3.0)
	log_state("boss dead")
	w._on_dome_door(); await skip()
	log_state("after ilsa")
	tp(Vector3(-17, 0, -8), PI)
	w._talk_oona(); await skip()
	log_state("after oona 2")
	w._on_bounty_board(); await skip()
	w._talk_bo(); await skip()
	tp(Vector3(-70, 0, 14), -PI*0.5)
	await wait(1.5)
	await shot("13_gully")
	tp(Vector3(52, 0, 24), PI*0.5)
	await wait(1.0)
	await shot("14_grove")
	Game.save_game()
	print("SAVE OK: ", Game.has_save())
	tp(Vector3(-8, 0, 128), 0)
	await wait(0.5)
	w.menus.open("journal"); await wait(0.3); await shot("15_journal"); w.menus.close()
	w.menus.open("map"); await wait(0.5); await shot("16_map"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("17_shop"); w.menus.close()
	w._launch()
	await wait(4.0)
	await shot("18_launch")
	await wait(4.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name)
	await wait(4.0)
	await shot("19_flight")
	await fly_past()
	await shot("20_jump_arrive")
	await shot("21_arrive")
	await wait(6.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " location ", Game.location)
	await shot("22_halcyon")
	print("TEST DONE")
	get_tree().quit()

func probe_view():
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position
	print("PROBE cam ", cp, " player ", w.player.global_position)
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree():
			continue
		var box := mi.global_transform * mi.get_aabb()
		var d := box.get_center().distance_to(cp)
		if box.grow(0.5).has_point(cp) or d < 4.0 or (box.size.length() > 3.0 and d < box.size.length() * 0.6):
			var col := Color.BLACK
			var m := mi.material_override if mi.material_override else (mi.get_active_material(0))
			if m is StandardMaterial3D:
				col = m.albedo_color
			print("PROBE mesh ", mi.get_path(), " size ", box.size, " centre ", box.get_center(), " col ", col)

func tp(p: Vector3, facing: float):
	p.y = Terrain.height_at(p.x, p.z) + 0.3 if p.y == 0 else p.y
	w.player.respawn(p, facing)

## Runs a steps file from outside the project (CC_SCRIPT), giving it the camera and staging tools in _look.gd.
func script_test() -> void:
	await get_tree().process_frame
	var look: Node = load("res://_look.gd").new()
	look.t = self
	add_child(look)
	var path := OS.get_environment("CC_SCRIPT")
	var src := FileAccess.get_file_as_string(path)
	if src == "":
		print("SCRIPT ERROR: cannot read ", path)
		return
	var gs := GDScript.new()
	gs.source_code = src
	if gs.reload() != OK:
		print("SCRIPT ERROR: ", path, " does not compile")
		return
	var steps = gs.new()
	await steps.run(look)
	Terrain.reset_world()
	print("SCRIPT DONE")

## Loads every script, scene, shader and model once so that parse and import errors show up.
func compile_test() -> void:
	var n := 0
	var bad := 0
	for dir in ["res://autoload", "res://scripts", "res://scenes", "res://shaders", "res://assets"]:
		for f in _files_under(dir):
			if f.get_extension() in ["gd", "tscn", "gdshader", "tres", "glb", "png", "ogg", "wav", "ttf", "otf", "svg"]:
				n += 1
				var r = load(f)
				if r == null or (r is GDScript and not (r as GDScript).can_instantiate()):
					bad += 1
					print("SCRIPT ERROR: could not load ", f)
	print("COMPILE DONE ", n, " files, ", bad, " bad")

func _files_under(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if not f.ends_with(".import") and not f.ends_with(".uid"):
			out.append(dir + "/" + f)
	for s in d.get_directories():
		out.append_array(_files_under(dir + "/" + s))
	return out

func wait(t: float):
	await get_tree().create_timer(t).timeout

func skip():
	var d = w.dialogue
	var guard := 0
	while d.active and guard < 200:
		guard += 1
		if d._choosing:
			d.choice_box.get_child(0).emit_signal("pressed")
		else:
			d._index += 1
			d._show_current()
		await get_tree().process_frame

func shot(name: String):
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img: img.save_png(shots + name + ".png")

func log_state(tag: String):
	var s := []
	for q in Game.quests:
		s.append("%s:%d%s" % [q, Game.quests[q]["stage"], "(done)" if Game.quests[q]["done"] else ""])
	print("[", tag, "] ", ", ".join(s), " | weapons ", Game.weapons, " | lvl ", Game.level, " cr ", Game.credits, " hp ", int(Game.health))

func aim_at(target: Vector3):
	var p = w.player
	var to: Vector3 = target - (p.global_position + Vector3(0, 1.65, 0))
	p.yaw = atan2(-to.x, -to.z)
	p.pitch = atan2(to.y, Vector2(to.x, to.z).length())

func combat_test():
	await skip()
	w._on_ship_hatch(); await skip()
	Game.give_weapon("crossbow"); Game.give_weapon("phaser")
	tp(Vector3(-40, 0, 100), PI)
	await wait(0.5)
	for weapon in ["blaster", "crossbow", "phaser", "hammer"]:
		var pos: Vector3 = w.player.global_position + Basis(Vector3.UP, w.player.yaw) * Vector3(0, 0, -9 if weapon != "hammer" else -2.2)
		pos.y = Terrain.height_at(pos.x, pos.z) + 0.5
		var e := Enemy.create("scrapper", pos)
		w.add_child(e)
		e.active = false
		e.aggro_range = 0.0
		await wait(0.3)
		var hp0: float = e.hp
		if weapon == "hammer":
			for i in 6:
				if not is_instance_valid(e): break
				aim_at(e.global_position + Vector3.UP * 0.8)
				Input.action_press("melee"); await get_tree().physics_frame; Input.action_release("melee")
				await wait(0.45)
		else:
			w.player.equip(weapon)
			var t := 0.0
			while t < 4.0 and is_instance_valid(e) and not e._dead:
				aim_at(e.global_position + Vector3.UP * 0.8)
				Input.action_press("fire")
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
			Input.action_release("fire")
		await wait(0.3)
		print("COMBAT ", weapon, ": start hp ", hp0, " -> ", ("DEAD" if not is_instance_valid(e) else str(e.hp)))
		if weapon == "blaster":
			await shot("c1_blaster")
	print("drops/pickups present: ", get_tree().get_nodes_in_group("player").size(), " credits ", Game.credits, " xp ", Game.xp, " lvl ", Game.level)
	# Let a scrapper attack an idle Jax
	var hp_before := Game.health
	var e2 := Enemy.create("scrapper", w.player.global_position + Vector3(3, 0.5, 0))
	w.add_child(e2)
	for i in 8:
		await wait(0.5)
		print("t=", Time.get_ticks_msec(), " hp=", Game.health, " e2 state=", e2._state if is_instance_valid(e2) else "gone", " fps=", Engine.get_frames_per_second())
	print("ENEMY ATTACK: health ", hp_before, " -> ", Game.health)
	await shot("c2_attacked")
	# Death and respawn
	w.player.take_damage(9999, w.player.global_position + Vector3.RIGHT, "test")
	await wait(3.5)
	print("AFTER DEATH: dead=", w.player.dead, " health=", Game.health, " pos=", w.player.global_position)
	# Hornet shooting
	var h := Enemy.create("hornet", w.player.global_position + Vector3(0, 5, -10))
	w.add_child(h)
	var hp2 := Game.health
	await wait(5.0)
	print("HORNET: health ", hp2, " -> ", Game.health)
	await shot("c3_hornet")

func htp(p: Vector3, facing: float):
	p.y = Skyport.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)
	w._safe_pos = w.player.global_position

func halcyon_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.quests.erase("port_of_call")
	for wpn in ["blaster", "hammer", "crossbow", "phaser"]:
		Game.give_weapon(wpn)
	Game.level = 4
	Game.max_health = 145.0
	Game.health = 145.0
	Game.credits = 400
	Game.location = "halcyon"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/halcyon.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("h01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("h02_pad")
	w.player.yaw += PI
	await wait(0.5)
	await shot("h02b_ship")
	w.player.yaw -= PI
	htp(Vector3(0, 0, 80), PI)
	await wait(1.0)
	await shot("h03_bridge_to_prom")
	htp(Vector3(0, 0, 50), PI)
	await wait(1.0)
	await shot("h04_promenade")
	htp(Vector3(-5, 0, 12), PI * 0.3)
	await wait(0.8)
	await shot("h05_promenade_b")
	# Archive gate
	htp(w.archive["gate_point"] + Vector3(4, 0, 3), PI * 0.3)
	await wait(1.5)
	await shot("h06_archive_gate")
	await skip()
	log_state("after sefa")
	w._talk_rook(); await skip()
	w._talk_mags(); await wait(0.3); await shot("h07_mags"); await skip()
	if w.menus.is_open(): w.menus.close()
	log_state("after mags")
	await wait(3.0)
	# Depot
	htp(Vector3(62, 0, -17), PI * 0.8)
	await wait(1.0)
	await shot("h08_depot_bridge")
	htp(Vector3(70, 0, -25), PI * 0.75)
	await wait(2.0)
	log_state("in depot")
	await shot("h09_depot_fight")
	w.player.equip("scattergun")
	var shot_count := 0
	for i in 6:
		var near = null
		var bd := 1e9
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: float = e.global_position.distance_to(w.player.global_position)
			if d < bd: bd = d; near = e
		if near and bd < 30.0:
			aim_at(near.global_position + Vector3.UP)
			Input.action_press("fire"); await wait(0.1); Input.action_release("fire")
			shot_count += 1
			await wait(0.8)
	await shot("h10_scattergun")
	print("SCATTERGUN shots fired: ", shot_count, " enemies left: ", get_tree().get_nodes_in_group("enemy").size(), " hp ", Game.health)
	Game.health = Game.max_health
	for g in w.generators: g.take_damage(500, Vector3.ZERO, "pellet")
	await wait(0.5)
	log_state("after generators")
	htp(w.depot["lift"] + Vector3(0, 0, 3), PI)
	await wait(0.5)
	w._ride_lift(true)
	await wait(2.0)
	await shot("h11_reactor")
	htp(w.reactor["arena"] + Vector3(0, 0, 5), PI)
	await wait(0.6)
	await skip()
	log_state("korr start")
	await wait(3.0)
	await shot("h12_korr_fight")
	probe_view()
	Game.health = Game.max_health
	w.korr.take_damage(700, Vector3.ZERO, "bolt")
	await wait(2.0)
	await shot("h13_korr_drones")
	w.korr.take_damage(300, Vector3.ZERO, "bolt")
	await wait(1.5)
	await shot("h14_korr_barrier")
	print("KORR shield: ", w.korr.shield, " hp ", w.korr.hp)
	w.korr.take_damage(100, Vector3.ZERO, "bolt")
	print("KORR shield after bolt: ", w.korr.shield)
	w.korr.take_damage(60, Vector3.ZERO, "hammer")
	print("KORR shield after hammer: ", w.korr.shield)
	Game.health = Game.max_health
	w.korr.take_damage(800, Vector3.ZERO, "bolt")
	await wait(2.5)
	await shot("h15_korr_beaten")
	await skip()
	await wait(3.0)
	log_state("korr beaten")
	w._ride_lift(false)
	await wait(1.5)
	htp(w.archive["gate_point"], PI * 0.3)
	await wait(0.5)
	w._talk_sefa(); await skip()
	log_state("after key")
	await wait(1.0)
	htp(w.archive["inside_point"], PI)
	await wait(1.0)
	await shot("h16_archive_inside")
	log_state("inside archive")
	for i in 3: w._align_projector(i)
	await wait(2.0)
	await shot("h17_star_chart")
	w._talk_ilsa(); await skip()
	log_state("after ilsa")
	# Side jobs
	w._talk_pell(); await skip()
	htp(Vector3(9, 0, 62.5), 0)
	await wait(0.4)
	await wait(2.5)
	print("JUMP PAD landed at ", w.player.global_position, " mesa ", Skyport.mesa_of(w.player.global_position.x, w.player.global_position.z))
	await shot("h18_islet")
	for n in w.get_children():
		if n is Pickup and n.kind == "parcel":
			n._collect()
	await wait(0.3)
	w._talk_pell(); await skip()
	log_state("after mail")
	w._talk_vexa(); await skip()
	htp(w.arena["centre"] + Vector3(3, 0, 3), 0)
	await wait(4.5)
	await shot("h19_gauntlet")
	for r in 3:
		for e in w._arena_enemies:
			if is_instance_valid(e): e.take_damage(9999, e.global_position, "")
		await wait(4.5)
	await wait(1.0)
	log_state("after gauntlet")
	w._talk_vexa(); await skip()
	log_state("after vexa")
	# Fall test
	htp(Vector3(0, 0, 30), 0)
	await wait(0.5)
	w.player.global_position = Vector3(0, -20, 0)
	await wait(1.5)
	print("FALL recovered to ", w.player.global_position, " hp ", Game.health)
	w.menus.open("map"); await wait(0.5); await shot("h20_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("h21_journal"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	htp(Vector3(0, 0, 100), 0)
	w._launch_tessaly()
	await wait(4.5)
	await shot("h22_launch")
	await wait(4.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("h23_flight2")
	await fly_past()
	await shot("h24_tessaly")
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " location ", Game.location)
	await shot("h25_tessaly_landing")
	log_state("final")
	print("HALCYON TEST DONE")

func ttp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Glacier.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func fire_arc_at(target: Vector3) -> void:
	w.player.equip("arc")
	await wait(0.3)
	for k in 20:
		aim_at(target)
		await get_tree().physics_frame
	aim_at(target)
	Input.action_press("fire")
	await wait(0.12)
	Input.action_release("fire")
	await wait(0.7)

func tessaly_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.start_quest("cold_landing", false)
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun"]:
		Game.give_weapon(wpn)
	Game.level = 8
	Game.max_health = 205.0
	Game.health = 205.0
	Game.credits = 900
	Game.location = "tessaly"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/tessaly.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("t01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("t02_landing")
	w.player.yaw += PI
	await wait(0.5)
	await shot("t02b_ship")
	w.player.yaw -= PI
	ttp(Vector3(-14, 0, 112), PI * 1.1)
	await wait(1.0)
	await shot("t03_trail")
	var gate: Vector3 = w.markers["station_gate"].global_position
	ttp(Vector3(gate.x, 0, gate.z + 2), PI * 1.1)
	await wait(1.5)
	await shot("t04_station")
	log_state("at station")
	w._talk_brekke(); await skip()
	log_state("after brekke")
	w._talk_tove(); await wait(0.3); await shot("t05_tove"); await skip()
	log_state("after tove")
	await wait(1.0)
	# Valve 0 with the real Arc Caster, plus a rimeback chain test
	var v0: Vector3 = w.valves[0].global_position
	ttp(v0 + Vector3(-7, 0, -6), 0)
	await wait(0.5)
	var dir: Vector3 = v0 - w.player.global_position
	w.player.yaw = atan2(-dir.x, -dir.z)
	await wait(0.5)
	print("DBG accepting valid=", w.valves[0].accepting.is_valid(), " call=", w.valves[0].accepting.call(), " stage=", Game.quest_stage("white_out"), " class=", w.valves[0].get_class(), " script=", w.valves[0].get_script())
	w.valves[0].take_damage(10, Vector3.ZERO, "blaster")
	print("VALVE after blaster lit=", w.valves[0].lit)
	await fire_arc_at(v0 + Vector3(0, 1.5, 0))
	print("VALVE after arc lit=", w.valves[0].lit)
	await shot("t06_valve")
	var rbs := []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "rimeback" and e.global_position.distance_to(w.player.global_position) < 40.0:
			rbs.append(e)
	print("RIMEBACKS near valve: ", rbs.size())
	var hp_before := Game.health
	for k in 8:
		await wait(0.5)
		if k == 3:
			await shot("t07_rimeback")
	print("RIMEBACK attack: health ", hp_before, " -> ", Game.health, " states ", rbs.map(func(e): return e._state if is_instance_valid(e) else "gone"))
	for k in 6:
		var near = null
		var bd := 1e9
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: float = e.global_position.distance_to(w.player.global_position)
			if d < bd: bd = d; near = e
		if near == null or bd > 30.0: break
		var hps := rbs.map(func(e): return int(e.hp) if is_instance_valid(e) and not e._dead else -1)
		await fire_arc_at(near.global_position + Vector3.UP)
		print("ARC shot ", k, ": hp before ", hps, " after ", rbs.map(func(e): return int(e.hp) if is_instance_valid(e) and not e._dead else -1))
		if k == 0:
			await shot("t08_arc")
	Game.health = Game.max_health
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(w.player.global_position) < 40.0 and not e._dead:
			e.take_damage(9999, e.global_position, "blaster")
	await wait(2.0)
	ttp(v0 + Vector3(-7, 0, -6), 0)
	await wait(0.5)
	await fire_arc_at(v0 + Vector3(0, 1.5, 0))
	print("VALVE retry after clearing lit=", w.valves[0].lit, " counter=", Game.quests["white_out"]["counter"])
	for i in [1, 2]:
		w.valves[i].take_damage(10, Vector3.ZERO, "arc")
		print("VALVE ", i, " lit=", w.valves[i].lit)
	await wait(0.5)
	log_state("after valves")
	ttp(w.markers["npc_brekke"].global_position + Vector3(0, 0, 3), 0)
	await wait(0.5)
	w._talk_brekke(); await skip()
	log_state("after brekke 2")
	# The dig
	var dg: Vector3 = w.markers["dig_gate"].global_position
	ttp(Vector3(dg.x, 0, dg.z + 8), PI)
	await wait(2.5)
	await shot("t09_dig")
	log_state("at dig")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(dg) < 45.0:
			e.take_damage(9999, e.global_position, "")
	await wait(1.0)
	var cp: Vector3 = w.markers["drill_console"].global_position
	ttp(Vector3(cp.x, 0, cp.z + 2), PI)
	await wait(0.5)
	w._shut_down_drill()
	await wait(3.0)
	await shot("t10_reinforcements")
	log_state("drill off")
	for e in w._reinforcements:
		if is_instance_valid(e): e.take_damage(9999, e.global_position, "")
	await wait(1.0)
	await skip()
	log_state("dig clear")
	var vd: Vector3 = w.markers["vault_door"].global_position
	ttp(Vector3(vd.x, 0, vd.z + 6), PI)
	await wait(1.0)
	await shot("t11_vault_door")
	w._enter_vault()
	await wait(2.5)
	await shot("t12_vault_hall")
	log_state("in vault")
	var w0: Vector3 = w.wells[0].global_position
	ttp(w0 + Vector3(5, 0.3, 5), 0)
	await wait(0.3)
	for tries in 3:
		await fire_arc_at(w0 + Vector3(0, 2.0, 0))
		print("WELL 0 try ", tries, " lit=", w.wells[0].lit, " input_locked=", Game.in_menu, " dlg=", w.dialogue.active)
		if w.wells[0].lit:
			break
		await wait(1.0)
	for i in [1, 2]:
		w.wells[i].take_damage(10, Vector3.ZERO, "arc")
		print("WELL ", i, " lit=", w.wells[i].lit, " counter=", Game.quests["cold_heart"]["counter"])
	await wait(1.0)
	await shot("t13_wells")
	log_state("wells")
	ttp(w._vp(0, 1.0, 0.3), PI)
	await wait(1.0)
	await skip()
	await wait(2.5)
	await shot("t14_warden")
	log_state("warden start")
	var wd: Warden = w.warden
	var hp0: float = wd.hp
	wd.take_damage(100, Vector3.ZERO, "bolt")
	print("WARDEN warded hit: ", hp0, " -> ", wd.hp, " shield ", wd.shield)
	for h in wd.hands:
		h.take_damage(140, Vector3.ZERO, "hammer")
	await wait(0.5)
	print("WARDEN phase ", wd.phase, " shield ", wd.shield)
	Game.health = Game.max_health
	await wait(2.0)
	await shot("t15_warden_exposed")
	wd.take_damage(1150, Vector3.ZERO, "bolt")
	print("WARDEN phase after big hit ", wd.phase, " hp ", wd.hp)
	Game.health = Game.max_health
	wd._next_attack = 0.0
	wd._attack_i = 0
	await wait(2.0)
	await shot("t16_warden_sweep")
	await wait(2.0)
	print("SWEEP health ", Game.health)
	Game.health = Game.max_health
	wd.take_damage(2000, Vector3.ZERO, "bolt")
	await wait(4.0)
	log_state("warden beaten")
	ttp(w._vp(0, -36.0, 0.3), PI)
	await wait(1.0)
	await shot("t17_chamber")
	await skip()
	log_state("after korr")
	w._talk_ilsa(); await skip()
	await wait(2.5)
	await skip()
	await wait(0.5)
	ttp(w._vp(0, -44.0, 0.3), PI)
	await wait(0.6)
	await shot("t18_gate")
	log_state("gate open")
	# Side jobs
	w._leave_vault()
	await wait(2.0)
	w._talk_saar(); await skip()
	for i in 4: w._reset_beacon(i)
	ttp(w.beacons[0].global_position + Vector3(-3, 0.3, 4), PI * 0.7)
	await wait(1.0)
	await shot("t19_beacon")
	w._talk_saar(); await skip()
	w._talk_kasimir(); await skip()
	var den: Vector3 = w.markers["den"].global_position
	ttp(Vector3(den.x + 6, 0, den.z + 14), PI)
	await wait(2.0)
	await shot("t20_frostjaw")
	if w.frostjaw: w.frostjaw.take_damage(99999, w.frostjaw.global_position, "")
	await wait(1.0)
	w._talk_kasimir(); await skip()
	log_state("sides")
	ttp(Vector3(48, 0, 30), PI)
	await wait(1.0)
	await shot("t21_lake")
	w.menus.open("map"); await wait(0.5); await shot("t22_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("t23_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("t24_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	ttp(Vector3(0, 0, 138), PI)
	w._launch_veil()
	await wait(9.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("t25_flight3")
	await fly_past()
	await shot("t26_veil")
	w = get_tree().current_scene
	print("SCENE AFTER VEIL: ", w.name)
	await wait(5.0)
	await shot("t27_solenne_arrival")
	log_state("final")
	print("TESSALY TEST DONE")

func stp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Dunes.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func face(target: Vector3):
	var dir: Vector3 = target - w.player.global_position
	w.player.yaw = atan2(-dir.x, -dir.z)

func fire_weapon_at(wpn: String, target: Vector3, hold := 0.12) -> void:
	w.player.equip(wpn)
	await wait(0.3)
	aim_at(target)
	await get_tree().physics_frame
	aim_at(target)
	Input.action_press("fire")
	await wait(hold)
	Input.action_release("fire")

func solenne_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail",
			"cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.start_quest("far_side", false)
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc"]:
		Game.give_weapon(wpn)
	Game.level = 11
	Game.max_health = 250.0
	Game.health = 250.0
	Game.credits = 1200
	Game.location = "solenne"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/solenne.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("s01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("s02_landing")
	w.player.yaw += PI
	await wait(0.5)
	await shot("s03_ship")
	w.player.yaw -= PI
	stp(Vector3(-10, 0, 112), PI * 1.15)
	await wait(1.0)
	await shot("s04_trail")
	var tg: Vector3 = w.markers["town_gate"].global_position
	stp(Vector3(tg.x + 2, 0, tg.z + 2), PI * 1.15)
	await wait(1.5)
	await shot("s05_town")
	log_state("at town")
	stp(w._town_point(4, 10), PI * 1.1)
	await wait(1.0)
	await shot("s06_square")
	w._talk_oduya(); await wait(0.3); await shot("s07_oduya"); await skip()
	log_state("after oduya")
	w._talk_zara(); await wait(0.3); await shot("s08_zara"); await skip()
	log_state("after zara")
	# Jammer 0 with real Airmail fire
	var j0: Vector3 = w.jammers[0].global_position
	stp(j0 + Vector3(-12, 0, 10), 0)
	await wait(0.5)
	face(j0)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(j0) < 30.0 and e.type != "duneborer":
			e.take_damage(9999, e.global_position, "")
	await wait(1.0)
	Game.health = Game.max_health
	print("JAMMER hp before ", w.jammers[0].hp)
	for k in 4:
		await fire_weapon_at("seeker", j0 + Vector3(0, 2.4, 0))
		await wait(0.4)
		if k == 0:
			await shot("s09_seekers")
		await wait(1.0)
		print("JAMMER after seeker volley ", k, ": hp ", w.jammers[0].hp, " broken ", w.jammers[0].broken)
		if w.jammers[0].broken:
			break
	await shot("s10_jammer")
	for i in [0, 1, 2]:
		w.jammers[i].take_damage(999, Vector3.ZERO, "")
	await wait(0.5)
	log_state("after jammers")
	# Duneborer behaviour in the dune sea
	var db = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "duneborer" and Dunes.in_dune_sea(Vector2(e.global_position.x, e.global_position.z)):
			db = e
			break
	if db:
		Game.health = Game.max_health
		stp(db.global_position + Vector3(10, 0, 0), PI * 0.5)
		var hp0 := Game.health
		var states := []
		for k in 16:
			await wait(0.4)
			states.append("%s%s" % [db._state, "*" if db.burrowed else ""])
			if k == 6 or k == 11:
				await shot("s11_duneborer_%d" % k)
		print("DUNEBORER states ", states, " health ", hp0, " -> ", Game.health)
		var seeker_hits: float = db.hp
		db.take_damage(30, db.global_position, "blaster")
		print("DUNEBORER hit while burrowed=", db.burrowed, " hp ", seeker_hits, " -> ", db.hp)
	Game.health = Game.max_health
	stp(w.markers["npc_oduya"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_oduya(); await skip()
	log_state("after oduya 2")
	# Canyon and ruins
	stp(Vector3(-20, 0, 0), PI)
	await wait(1.0)
	await shot("s12_canyon")
	var rg: Vector3 = w.markers["ruins_gate"].global_position
	stp(Vector3(rg.x, 0, rg.z + 6), PI)
	await wait(1.5)
	await shot("s13_ruins_gate")
	log_state("at ruins")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(rg) < 30.0 and e.type != "duneborer":
			e.take_damage(9999, e.global_position, "")
	stp(w._rp(Dunes.CAMP.x - 6, Dunes.CAMP.y + 20), PI)
	await wait(1.5)
	await shot("s14_camp")
	for e in w._camp_alive.duplicate():
		if is_instance_valid(e):
			e.take_damage(9999, e.global_position, "")
	await wait(1.5)
	log_state("camp cleared")
	await skip()
	for i in 3:
		w._turn_mirror(i)
	await wait(2.0)
	stp(w._rp(0, -84), PI)
	await wait(0.5)
	await shot("s15_mirrors")
	print("BARRIER south visible ", w.barriers["south"].visible, " layer ", w.barriers["south"].collision_layer)
	log_state("mirrors")
	# The Juggernaut
	stp(w._rp(0, -112), PI)
	await wait(1.5)
	print("VANCE talk active ", w.dialogue.active, " stage ", Game.quest_stage("hostile_director"))
	await skip()
	await wait(2.0)
	await shot("s16_vance")
	log_state("fight start")
	var jg: Juggernaut = w.juggernaut
	print("JUGG active ", jg.active, " hp ", jg.hp, " shield ", jg.shield, " drones ", jg.drones.size())
	var hp1: float = jg.hp
	jg.take_damage(100, Vector3.ZERO, "bolt")
	print("JUGG shielded hit ", hp1, " -> ", jg.hp)
	var d0: Node3D = jg.drones[0]
	var sh0: float = jg.shield
	await fire_weapon_at("seeker", d0.global_position)
	await wait(1.6)
	print("DRONES shield after seeker volley ", sh0, " -> ", jg.shield)
	await shot("s17_drones")
	for d in jg.drones:
		if is_instance_valid(d) and not d.broken:
			d.take_damage(999, Vector3.ZERO, "")
	await wait(0.5)
	print("JUGG phase ", jg.phase, " shield ", jg.shield)
	Game.health = Game.max_health
	var hb := Game.health
	jg._next_attack = 0.0
	jg._attack_i = 1
	await wait(1.4)
	await shot("s18_stomp")
	await wait(2.5)
	print("STOMP health ", hb, " -> ", Game.health)
	Game.health = Game.max_health
	jg.take_damage(1500, Vector3.ZERO, "bolt")
	await wait(1.0)
	print("JUGG phase after big hit ", jg.phase, " hp ", jg.hp, " drones ", jg.drones.size(), " reinforcements ", w._reinforcements.size())
	hb = Game.health
	jg._next_attack = 0.0
	jg._attack_i = 1
	await wait(3.0)
	await shot("s19_phase3")
	print("MISSILES health ", hb, " -> ", Game.health)
	Game.health = Game.max_health
	for d in jg.drones:
		if is_instance_valid(d) and not d.broken:
			d.take_damage(999, Vector3.ZERO, "")
	jg.take_damage(3000, Vector3.ZERO, "bolt")
	await wait(2.0)
	await shot("s20_wreck")
	await wait(1.5)
	await shot("s21_escape")
	await skip()
	log_state("vance beaten")
	print("BARRIERS ", w.barriers["south"].visible, w.barriers["north"].visible)
	stp(w.engine["top"] + Vector3(0, 0.3, 3.5), PI)
	await wait(1.0)
	w._talk_ilsa(); await skip()
	await wait(2.5)
	await skip()
	stp(w._rp(0, -112), PI)
	await wait(1.0)
	await shot("s22_engine_on")
	log_state("engine on")
	# Side jobs
	stp(w.markers["npc_tamsin"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_tamsin(); await skip()
	w._fix_pump(0)
	stp(w.pumps[0].global_position + Vector3(6, 0, 6), PI * 0.25)
	await wait(1.0)
	await shot("s23_pump")
	w._fix_pump(1); w._fix_pump(2)
	w._talk_tamsin(); await skip()
	log_state("pumps")
	stp(w.markers["npc_matteo"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_matteo(); await skip()
	await wait(0.3)
	print("RACING ", w._racing, " timer ", w.hud.timer_text)
	for i in w.rings.size():
		var rp: Vector3 = w.rings[i].global_position
		stp(Vector3(rp.x, 0, rp.z), PI)
		await wait(0.6)
		if i == 2:
			await shot("s24_race")
	await wait(0.5)
	await shot("s25_lookout")
	print("RACE done racing=", w._racing, " timer ", w.hud.timer_text)
	await skip()
	log_state("race")
	stp(w.markers["npc_matteo"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_matteo(); await skip()
	log_state("sides")
	stp(Vector3(Dunes.OASIS.x, 0, Dunes.OASIS.y + 20), PI)
	await wait(1.0)
	await shot("s26_oasis")
	w.menus.open("map"); await wait(0.5); await shot("s27_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("s28_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("s29_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	stp(Vector3(10, 0, 138), PI)
	w._launch_solenne()
	await wait(9.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("s30_flight")
	await fly_past()
	await shot("s31_veil")
	await shot("s32_embrys")
	w = get_tree().current_scene
	print("SCENE AFTER LANE SEVEN: ", w.name)
	log_state("final")
	print("SOLENNE TEST DONE")

func seek_debug():
	Game.new_game()
	for q in ["far_side", "dead_air", "sunspire"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.start_quest("hostile_director", false)
	Game.flags["solenne_intro"] = true
	Game.flags["vance_met"] = true
	for wpn in ["blaster", "seeker"]:
		Game.give_weapon(wpn)
	Game.max_health = 9999.0
	Game.health = 9999.0
	Game.location = "solenne"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/solenne.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(2.0)
	stp(w._rp(0, -108), PI)
	await wait(2.0)
	if not w._fight:
		w._start_fight()
	await wait(0.5)
	var jg: Juggernaut = w.juggernaut
	print("SD fight ", w._fight, " active ", jg.active)
	for t in 5:
		var d: Node3D = null
		for dd in jg.drones:
			if is_instance_valid(dd) and not dd.broken:
				d = dd
				break
		if d == null:
			break
		var hp0: float = d.hp
		var bhp: float = jg.hp
		w.player.equip("seeker")
		await wait(0.3)
		for k in 6:
			aim_at(d.global_position)
			await get_tree().physics_frame
		print("SD try ", t, " drone at ", d.global_position, " player ", w.player.global_position, " pitch ", w.player.pitch, " aimpoint ", w.player.aim_point())
		Input.action_press("fire")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("fire")
		for f in 40:
			await get_tree().physics_frame
			if f % 8 == 0:
				var info := []
				for p in get_tree().root.find_children("*", "Node3D", true, false):
					if p is Projectile and p.kind == "seeker" and p.team == "player":
						info.append("%s->%s" % [p.global_position.snapped(Vector3(0.1, 0.1, 0.1)), str(p.homing_target.name) if is_instance_valid(p.homing_target) else "none"])
				print("SD   f", f, " ", info)
		await wait(0.6)
		print("SD   drone hp ", hp0, " -> ", d.hp if is_instance_valid(d) else -1.0, " boss ", bhp, " -> ", jg.hp, " shield ", jg.shield)
		await wait(0.6)

func etp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Ashlands.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func kill_near(c: Vector3, r: float) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(c) < r and e.name != "Slagjaw" and e.get("display_name") != "Slagjaw":
			e.take_damage(99999, e.global_position, "")

func embrys_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail",
			"cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw", "far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker"]:
		Game.give_weapon(wpn)
	Game.level = 13
	Game.max_health = 280.0
	Game.health = 280.0
	Game.credits = 1500
	Game.location = "embrys"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/embrys.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("e01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("e02_landing")
	w.player.yaw += PI
	await wait(0.5)
	await shot("e03_ship")
	w.player.yaw -= PI
	var og: Vector3 = w.markers["outpost_gate"].global_position
	etp(Vector3(og.x - 3, 0, og.z + 3), PI * 0.75)
	await wait(1.5)
	await shot("e04_outpost")
	log_state("at outpost")
	etp(w._op(-4, 14), PI)
	await wait(1.0)
	await shot("e05_square")
	w._talk_otto(); await wait(0.3); await shot("e06_otto"); await skip()
	log_state("after otto")
	w._talk_neeko(); await wait(0.3); await shot("e07_neeko"); await skip()
	log_state("after neeko")
	print("WEAPONS ", Game.weapons, " current ", w.player.current_weapon if w.player.get("current_weapon") != null else "?")
	# The river: lava hurts before it's cooled
	var rz := Ashlands.river_z(-40.0)
	Game.health = Game.max_health
	etp(Vector3(-40, Ashlands.LAVA_Y + 0.4, rz), PI)
	await wait(0.6)
	print("LAVA health ", Game.max_health, " -> ", Game.health, " pos ", w.player.global_position)
	await wait(1.0)
	Game.health = Game.max_health
	etp(Vector3(-40, 0, rz + Ashlands.RIVER_HALF + 10.0), PI)
	await wait(1.0)
	await shot("e08_river")
	# Vent 1 with real Frost Lance fire
	var v1: Vector3 = w.vents[1].global_position
	kill_near(v1, 30.0)
	etp(v1 + Vector3(-6, 0, 8), 0)
	await wait(0.6)
	face(v1)
	Game.health = Game.max_health
	await fire_weapon_at("frost", v1 + Vector3(0, 2.2, 0), 2.4)
	await wait(0.5)
	await shot("e09_frost")
	print("VENT 1 cool ", w.vents[1].cool, " lit ", w.vents[1].lit)
	if not w.vents[1].lit:
		for k in 3:
			await fire_weapon_at("frost", v1 + Vector3(0, 2.2, 0), 1.5)
			print("VENT 1 cool ", w.vents[1].cool, " lit ", w.vents[1].lit)
			if w.vents[1].lit:
				break
	await wait(0.5)
	await shot("e10_vent_cooled")
	# Freeze test on a magmite
	var mm = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "magmite" and not e.elite:
			mm = e
			break
	if mm:
		etp(in_the_open(mm.global_position, 9.0), 0)
		await wait(0.3)
		var h0: float = mm.hp
		mm.take_damage(20, w.player.global_position, "blaster")
		print("MAGMITE shell hit ", h0, " -> ", mm.hp)
		for k in 6:
			mm.take_damage(1, w.player.global_position, "frost")
		print("MAGMITE frozen_t ", mm.frozen_t)
		var h1: float = mm.hp
		mm.take_damage(20, w.player.global_position, "blaster")
		print("MAGMITE frozen hit ", h1, " -> ", mm.hp)
		await wait(0.3)
		await shot("e11_frozen")
		Game.health = Game.max_health
		mm.frozen_t = 0.01
		await wait(0.2)
		mm.active = true
		mm._attack_cd = 0.0
		var hb := Game.health
		await wait(3.0)
		print("MAGMITE lob health ", hb, " -> ", Game.health)
		mm.take_damage(99999, mm.global_position, "")
	for i in [0, 2]:
		for k in 9:
			w.vents[i].take_damage(5, Vector3.ZERO, "frost")
	await wait(0.5)
	log_state("vents")
	print("RIVER crust ", Game.flags.has("river_crust"))
	Game.health = Game.max_health
	etp(Vector3(-40, Ashlands.LAVA_Y + 0.4, rz), PI)
	await wait(1.0)
	print("CRUST health ", Game.max_health, " -> ", Game.health, " pos ", w.player.global_position)
	await shot("e12_crust")
	etp(w.markers["npc_otto"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_otto(); await skip()
	log_state("after otto 2")
	# Refinery
	etp(Vector3(-20, 0, 0), PI * 0.8)
	await wait(1.0)
	await shot("e13_south_bank")
	var rg: Vector3 = w.markers["refinery_gate"].global_position
	kill_near(rg, 40.0)
	etp(Vector3(rg.x, 0, rg.z + 4), PI)
	await wait(1.5)
	await shot("e14_refinery")
	log_state("at refinery")
	for e in w._refinery_alive.duplicate():
		if is_instance_valid(e):
			e.take_damage(99999, e.global_position, "")
	await wait(1.0)
	etp(w._rf(-4, 12), PI * 1.5)
	await wait(0.8)
	await shot("e15_cages")
	for i in 3:
		w._open_cage(i)
	await wait(1.0)
	log_state("cages")
	etp(w.markers["npc_korr"].global_position + Vector3(2, 0.3, 0), PI * 1.5)
	await wait(0.6)
	w._talk_korr(); await wait(0.3); await shot("e16_korr"); await skip()
	log_state("after korr")
	print("GATE barrier visible ", w.barriers["gate"].visible)
	# Ruins and caldera
	etp(w._op(0, 0) * 0 + Ashlands.point(Ashlands.RUINS.x, Ashlands.RUINS.y + 16, 0.3), PI)
	await wait(1.0)
	await shot("e17_ruins")
	var cg: Vector3 = w.markers["caldera_gate"].global_position
	kill_near(cg, 45.0)
	etp(Vector3(cg.x, 0, cg.z + 6), PI)
	await wait(1.0)
	await shot("e18_caldera_gate")
	etp(w._cp(0.3) + Vector3(0, 0, 15), PI)
	await wait(2.5)
	print("MAGMAW talk active ", w.dialogue.active)
	await skip()
	await wait(2.5)
	await shot("e19_magmaw")
	var mg: Magmaw = w.magmaw
	print("MAGMAW active ", mg.active, " state ", mg._state, " hp ", mg.hp)
	var hp1: float = mg.hp
	mg.take_damage(100, w.player.global_position, "bolt")
	print("MAGMAW unexposed hit ", hp1, " -> ", mg.hp)
	# Real Frost Lance on the raised head
	Game.health = Game.max_health
	for k in 3:
		await fire_weapon_at("frost", mg.head_position(), 1.6)
		print("MAGMAW chill ", mg._chill, " state ", mg._state)
		if mg.frozen:
			break
	if not mg.frozen:
		for k in 20:
			mg.take_damage(5, w.player.global_position, "frost")
	await wait(0.3)
	await shot("e20_frozen")
	print("MAGMAW frozen ", mg.frozen, " exposed ", mg.exposed)
	mg.take_damage(400, w.player.global_position, "bolt")
	await wait(0.5)
	print("MAGMAW phase ", mg.phase, " hp ", mg.hp, " reinforcements ", w._reinforcements.size())
	# Slam: watch it hit the platform and expose
	Game.health = Game.max_health
	await wait(1.8)
	mg._set_state("idle")
	mg._attack_i = 0
	mg._begin_slam()
	await wait(1.0)
	await shot("e21_rear")
	await wait(0.8)
	await shot("e22_slam")
	print("SLAM health ", Game.max_health, " -> ", Game.health, " state ", mg._state, " exposed ", mg.exposed)
	mg.take_damage(400, mg._slam_at + Vector3(0, 1, 3), "hammer")
	await wait(0.5)
	print("MAGMAW phase ", mg.phase, " hp ", mg.hp)
	# Phase 3: lava rings
	Game.health = Game.max_health
	await wait(1.8)
	mg._set_state("idle")
	mg._attack_i = 0
	mg._choose_attack()
	await wait(1.6)
	await shot("e23_rings")
	await wait(2.0)
	print("RINGS health ", Game.max_health, " -> ", Game.health, " state ", mg._state)
	for k in 3:
		await fire_weapon_at("seeker", mg._target_node.global_position, 0.12)
	await wait(1.0)
	mg._freeze()
	mg.take_damage(600, w.player.global_position, "bolt")
	await wait(2.0)
	await shot("e24_freed")
	await wait(4.0)
	await skip()
	log_state("magmaw beaten")
	print("GAUGE healthy, gate ", w.barriers["gate"].visible)
	var il: Vector3 = w.markers["npc_ilsa"].global_position
	etp(il + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_ilsa(); await skip()
	log_state("after ilsa")
	# Side jobs
	etp(w.markers["npc_neeko"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_neeko(); await skip()
	for i in Ashlands.SHARDS.size():
		w._take_shard(i)
	etp(Ashlands.point(Ashlands.FIELDS.x - 10, Ashlands.FIELDS.y + 10, 0.3), PI * 0.25)
	await wait(1.0)
	await shot("e25_fields")
	w._talk_neeko(); await skip()
	log_state("glass act")
	etp(w.markers["npc_bex"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_bex(); await skip()
	var sj = w.markers.get("slagjaw")
	if sj:
		etp(sj.global_position + Vector3(0, 0, 10), 0)
		await wait(0.8)
		await shot("e26_slagjaw")
		sj.take_damage(99999, sj.global_position, "")
		await wait(0.5)
	etp(w.markers["npc_bex"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_bex(); await skip()
	log_state("sides")
	w.menus.open("map"); await wait(0.5); await shot("e27_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("e28_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("e29_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	etp(Ashlands.point(Ashlands.LANDING.x, Ashlands.LANDING.y - 12.0, 0.3), PI)
	w._launch_embrys()
	await wait(9.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("e30_flight")
	await fly_past()
	await shot("e31_lane")
	await shot("e32_oriel")
	print("SCENE AFTER DEEP LANE: ", get_tree().current_scene.name)
	log_state("final")
	print("EMBRYS TEST DONE")

func magmaw_debug():
	Game.new_game()
	for q in ["far_side", "dead_air", "sunspire", "hostile_director", "lane_seven", "cold_feet", "refinery_run"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.start_quest("heart_of_forge", false)
	Game.flags["embrys_intro"] = true
	Game.flags["river_crust"] = true
	for wpn in ["blaster", "hammer", "arc", "seeker", "frost"]:
		Game.give_weapon(wpn)
	Game.max_health = 9999.0
	Game.health = 9999.0
	Game.location = "embrys"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/embrys.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(3.0)
	etp(w._cp(0.3) + Vector3(0, 0, 15), PI)
	await wait(2.5)
	await skip()
	await wait(1.0)
	var mg: Magmaw = w.magmaw
	print("MD start ", mg._state)
	for k in 3:
		await fire_weapon_at("frost", mg.head_position(), 1.6)
		print("MD chill ", mg._chill, " state ", mg._state)
		if mg.frozen:
			break
	if not mg.frozen:
		for k in 20:
			mg.take_damage(5, w.player.global_position, "frost")
	await wait(0.3)
	print("MD frozen ", mg.frozen, " exposed ", mg.exposed)
	mg.take_damage(400, w.player.global_position, "bolt")
	await wait(0.5)
	print("MD phase ", mg.phase)
	for k in 9:
		await wait(0.2)
		print("MD a", k, " state ", mg._state, " enemies ", get_tree().get_nodes_in_group("enemy").size())
	mg._set_state("idle")
	mg._attack_i = 0
	mg._begin_slam()
	print("MD slam begun")
	for k in 12:
		await wait(0.15)
		print("MD b", k, " state ", mg._state)
	print("MD DONE")

func otp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Tidelands.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func fire_prism_at(target: Vector3, hold: float) -> void:
	w.player.equip("prism")
	await wait(0.3)
	aim_at(target)
	await get_tree().physics_frame
	aim_at(target)
	Input.action_press("fire")
	var t := 0.0
	while t < hold:
		await get_tree().process_frame
		t += get_process_delta_time()
		aim_at(target)
	Input.action_release("fire")
	await wait(0.25)

func oriel_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail",
			"cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw", "far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express",
			"lane_seven", "cold_feet", "refinery_run", "heart_of_forge", "glass_act", "slagjaw"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost"]:
		Game.give_weapon(wpn)
	Game.level = 15
	Game.max_health = 310.0
	Game.health = 310.0
	Game.credits = 2000
	Game.location = "oriel"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/oriel.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("o01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("o02_landing")
	w.player.yaw += PI
	await wait(0.5)
	await shot("o03_ship")
	w.player.yaw -= PI
	var hg: Vector3 = w.markers["hamlet_gate"].global_position
	otp(Vector3(hg.x - 3, 0, hg.z + 3), PI * 0.75)
	await wait(1.5)
	await shot("o04_hamlet_gate")
	log_state("at hamlet")
	otp(w._hm(-4, 16), PI)
	await wait(1.0)
	await shot("o05_hamlet")
	w._talk_aster(); await wait(0.3); await shot("o06_aster"); await skip()
	log_state("after aster")
	w._talk_quill(); await wait(0.3); await shot("o07_quill"); await skip()
	log_state("after quill")
	print("WEAPONS ", Game.weapons, " current ", w.player.current_weapon)
	# Beacon 1 with real Prism Cannon fire: a short tap first, then a full charge
	var b1: Vector3 = w.beacons[1].global_position
	kill_near(b1, 35.0)
	otp(b1 + Vector3(-7, 0, 10), 0)
	await wait(0.8)
	face(b1)
	await fire_prism_at(b1 + Vector3(0, 6.5, 0), 0.4)
	print("BEACON 1 after tap lit ", w.beacons[1].lit)
	await wait(0.4)
	Input.action_press("fire")
	await wait(0.6)
	await shot("o08_charging")
	Input.action_release("fire")
	await wait(0.3)
	await fire_prism_at(b1 + Vector3(0, 6.5, 0), 1.6)
	await wait(0.05)
	await shot("o09_beam")
	print("BEACON 1 after full lit ", w.beacons[1].lit)
	if not w.beacons[1].lit:
		w.beacons[1].take_damage(1, Vector3.ZERO, "prism_full")
	await wait(1.0)
	await shot("o10_beacon_lit")
	for i in [0, 2]:
		w.beacons[i].take_damage(1, Vector3.ZERO, "prism_full")
	await wait(0.5)
	log_state("beacons")
	print("CAUSEWAY visible ", w.causeway.visible, " layer ", w.causeway.collision_layer)
	var cs: Vector3 = w.markers["causeway_south"].global_position
	kill_near(cs, 30.0)
	otp(Vector3(cs.x, 0, cs.z + 6), PI)
	await wait(1.0)
	await shot("o11_causeway")
	otp(Vector3(Tidelands.CAUSEWAY_X, Tidelands.LEDGE_H + 0.6, Tidelands.rift_z(Tidelands.CAUSEWAY_X)), PI)
	await wait(1.5)
	print("ON CAUSEWAY pos ", w.player.global_position, " floor ", w.player.is_on_floor())
	await shot("o12_on_bridge")
	# Falling into the Sounding brings Jax back to the checkpoint
	var hb := Game.health
	otp(Vector3(-60, 0.5, Tidelands.rift_z(-60)), PI)
	await wait(4.0)
	print("RIFT FALL pos ", w.player.global_position, " health ", hb, " -> ", Game.health)
	var cn: Vector3 = w.markers["causeway_north"].global_position
	kill_near(cn, 30.0)
	otp(Vector3(cn.x, 0, cn.z), PI)
	await wait(1.5)
	log_state("north shore")
	await shot("o13_north")
	# An aegis trooper: front hits glance off, a Prism shot breaks the shield
	var ag = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "aegis" and not e.elite and e.global_position.z < -20.0:
			ag = e
			break
	if ag:
		var ap: Vector3 = ag.global_position
		otp(ap + Vector3(0, 0, 10), 0)
		ag._model.rotation.y = 0.0
		await wait(0.2)
		ag._model.rotation.y = 0.0
		var h0: float = ag.hp
		ag.take_damage(30, ag.global_position + Vector3(0, 1, 8), "blaster")
		print("AEGIS front hit ", h0, " -> ", ag.hp, " shield ", ag._parts["shield"].visible)
		ag.take_damage(30, ag.global_position + Vector3(0, 1, -8), "blaster")
		print("AEGIS back hit -> ", ag.hp)
		await shot("o14_aegis")
		ag._model.rotation.y = 0.0
		ag.take_damage(40, ag.global_position + Vector3(0, 1, 8), "prism")
		print("AEGIS prism hit -> ", ag.hp, " shield ", ag._parts["shield"].visible)
		ag.take_damage(99999, ag.global_position, "")
	# Conduits and the docks
	for i in 3:
		var cp: Vector3 = w.conduits[i].global_position
		kill_near(cp, 25.0)
		if i == 0:
			otp(cp + Vector3(0, 0, 9), 0)
			await wait(1.0)
			await shot("o15_conduit")
		w.conduits[i].take_damage(9999, cp, "bolt")
	await wait(0.5)
	log_state("conduits")
	var dk: Vector3 = w.markers["docks"].global_position
	otp(dk + Vector3(0, 0, 20), PI)
	await wait(2.0)
	await shot("o16_docks")
	for e in w._dock_alive.duplicate():
		if is_instance_valid(e):
			e.take_damage(99999, e.global_position, "")
	await wait(1.0)
	log_state("docks clear")
	otp(w.markers["npc_korr"].global_position + Vector3(2, 0.3, 0), PI * 1.5)
	await wait(0.6)
	w._talk_korr(); await wait(0.3); await shot("o17_korr"); await skip()
	log_state("after korr")
	# The Cradle gate, with a real full-charge shot
	var cg: Vector3 = w.markers["cradle_gate"].global_position
	kill_near(cg, 40.0)
	otp(in_the_open(w.glass_wall.global_position + Vector3.UP * 1.5, 13.0), PI)
	await wait(1.0)
	await shot("o18_gate")
	await fire_prism_at(w.glass_wall.global_position + Vector3(0, 3, 0), 1.6)
	await wait(0.5)
	print("WALL broken ", w.glass_wall.broken)
	if not w.glass_wall.broken:
		w.glass_wall.take_damage(1, Vector3.ZERO, "prism_full")
	await wait(0.5)
	log_state("wall")
	otp(w._cp(0.3) + Vector3(0, 0, 16), PI)
	await wait(2.5)
	print("VANCE talk active ", w.dialogue.active)
	await skip()
	await wait(2.5)
	await shot("o19_ascendant")
	var vb: Ascendant = w.vance
	print("VANCE active ", vb.active, " state ", vb._state, " hp ", vb.hp)
	var hp1: float = vb.hp
	vb.take_damage(200, w.player.global_position, "bolt")
	print("VANCE barrier hit ", hp1, " -> ", vb.hp)
	# Real full-charge Prism shot to break the barrier
	Game.health = Game.max_health
	for k in 3:
		await fire_prism_at(vb.frame_position(), 1.6)
		print("VANCE exposed ", vb.exposed, " hp ", vb.hp)
		if vb.exposed:
			break
	if not vb.exposed:
		vb.take_damage(10, w.player.global_position, "prism_full")
	await wait(0.3)
	await shot("o20_exposed")
	for k in 3:
		await fire_weapon_at("seeker", vb.frame_position(), 0.12)
	await wait(1.0)
	print("VANCE after seekers hp ", vb.hp)
	vb.take_damage(900, w.player.global_position, "bolt")
	await wait(0.5)
	print("VANCE phase ", vb.phase, " hp ", vb.hp, " exposed ", vb.exposed, " reinforcements ", w._reinforcements.size())
	# A volley at Jax
	Game.health = Game.max_health
	vb._set_state("idle")
	vb._volley()
	await wait(2.0)
	await shot("o21_volley")
	print("VOLLEY health ", Game.max_health, " -> ", Game.health)
	# Crystal rain
	Game.health = Game.max_health
	vb._rain()
	await wait(2.6)
	print("RAIN health ", Game.max_health, " -> ", Game.health)
	vb._break_barrier()
	vb.take_damage(800, w.player.global_position, "bolt")
	await wait(0.5)
	print("VANCE phase ", vb.phase, " hp ", vb.hp)
	# Phase 3: light rings
	Game.health = Game.max_health
	vb._set_state("ring")
	await wait(1.4)
	await shot("o22_rings")
	await wait(2.0)
	print("RINGS health ", Game.max_health, " -> ", Game.health)
	vb._break_barrier()
	vb.take_damage(5000, w.player.global_position, "bolt")
	await wait(3.0)
	await shot("o23_fall")
	await wait(2.0)
	await skip()
	await wait(2.5)
	await shot("o24_cradle_wakes")
	await skip()
	await wait(0.5)
	log_state("vance beaten")
	print("COLOSSUS awake ", w._awake, " vance npc ", w.npcs.has("vance"))
	otp(w.markers["npc_aster"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	await shot("o25_epilogue")
	w._talk_aster(); await skip()
	log_state("after aster 2")
	# Side jobs
	otp(w.markers["npc_marisol"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_marisol(); await skip()
	for i in Tidelands.PEARLS.size():
		w._take_pearl(i)
	otp(Tidelands.point(Tidelands.PEARL_BAY.x - 10, Tidelands.PEARL_BAY.y + 6, 0.3), PI * 0.25)
	await wait(1.0)
	await shot("o26_pearls")
	w._talk_marisol(); await skip()
	log_state("pearls")
	print("PRISM rank ", Game.upgrades.get("prism", 0))
	otp(w.markers["npc_korr"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_korr(); await skip()
	var hk = w.markers.get("hesk")
	if hk:
		otp(hk.global_position + Vector3(0, 0, 12), 0)
		await wait(0.8)
		await shot("o27_hesk")
		hk.take_damage(99999, hk.global_position, "")
		await wait(0.5)
	w._talk_korr(); await skip()
	log_state("sides")
	otp(Tidelands.point(Tidelands.HAMLET.x + 6, Tidelands.HAMLET.y + 20, 0.3), PI)
	await wait(1.0)
	await shot("o28_hamlet_lit")
	w.menus.open("map"); await wait(0.5); await shot("o29_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("o30_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("o31_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	otp(Tidelands.point(Tidelands.LANDING.x, Tidelands.LANDING.y - 12.0, 0.3), PI)
	w._launch_oriel()
	await wait(9.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("o32_flight")
	await fly_past()
	await shot("o33_arrive")
	w = get_tree().current_scene
	await shot("o34_kaldra")
	print("SCENE AFTER CRADLE HEADING: ", w.name, " location ", Game.location)
	log_state("final")
	print("ORIEL TEST DONE")

func ktp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Foundry.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func fire_grav_at(target: Vector3) -> void:
	w.player.equip("grav")
	await wait(0.3)
	var t := 0.0
	while not w.player.grav_ready() and t < 8.0:
		await wait(0.2)
		t += 0.2
	aim_at(target)
	await get_tree().physics_frame
	aim_at(target)
	Input.action_press("fire")
	await wait(0.12)
	Input.action_release("fire")

func kaldra_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail",
			"cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw", "far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express",
			"lane_seven", "cold_feet", "refinery_run", "heart_of_forge", "glass_act", "slagjaw", "deep_water", "light_work", "siege_lines", "ascendant", "pearl_diver", "hesk"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism"]:
		Game.give_weapon(wpn)
	Game.level = 18
	Game.max_health = 340.0
	Game.health = 340.0
	Game.credits = 2400
	Game.location = "kaldra"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/kaldra.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("k01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("k02_landing")
	w.player.yaw += PI
	await wait(0.5)
	await shot("k03_ships")
	w.player.yaw -= PI
	var tg: Vector3 = w.markers["town_gate"].global_position
	kill_near(tg, 30.0)
	ktp(Vector3(tg.x - 2, 0, tg.z + 2), PI * 0.75)
	await wait(1.5)
	await shot("k04_town_gate")
	log_state("at town")
	ktp(w._tw(-4, 20), PI)
	await wait(1.0)
	await shot("k05_town")
	w._talk_juno(); await wait(0.3); await shot("k06_juno"); await skip()
	log_state("after juno")
	w._talk_dex(); await wait(0.3); await shot("k07_dex"); await skip()
	log_state("after dex")
	print("WEAPONS ", Game.weapons, " current ", w.player.current_weapon)
	# Stair plates lie on the ground until the anchors wake
	print("STAIR before up ", w._stair_up, " plank layer ", w.plank.collision_layer, " plate0 ", w.plates[0].global_position)
	var sb: Vector3 = w.markers["stair_base"].global_position
	ktp(Vector3(sb.x + 6, 0, sb.z + 14), PI)
	await wait(1.0)
	await shot("k08_stair_down")
	# Anchor 0 with real Grav Sling fire
	var a0: Vector3 = w.anchors[0].global_position
	kill_near(a0, 35.0)
	ktp(a0 + Vector3(-4, 0, 12), 0)
	await wait(0.8)
	face(a0)
	await fire_weapon_at("blaster", a0 + Vector3(0, 1.4, 0), 0.3)
	await wait(0.3)
	print("ANCHOR 0 after blaster lit ", w.anchors[0].lit)
	await fire_grav_at(a0 + Vector3(0, 1.0, 0))
	await wait(0.6)
	await shot("k09_well")
	await wait(2.8)
	print("ANCHOR 0 after grav lit ", w.anchors[0].lit)
	if not w.anchors[0].lit:
		w.anchors[0].take_damage(1, a0 + Vector3.UP, "grav")
	await wait(1.0)
	await shot("k10_anchor_lit")
	for i in [1, 2]:
		w.anchors[i].take_damage(1, w.anchors[i].global_position + Vector3.UP, "grav")
	await wait(0.5)
	log_state("anchors")
	await wait(3.5)
	print("STAIR up ", w._stair_up, " plank layer ", w.plank.collision_layer, " plate0 ", w.plates[0].global_position, " want ", Foundry.stair_plate(0))
	ktp(Vector3(sb.x + 8, 0, sb.z + 16), -PI * 0.3)
	await wait(1.0)
	await shot("k11_stair_up")
	# Walk the stair: stand on each plate in turn
	var stood := 0
	for k in [0, 5, 10, 15]:
		var pp: Vector3 = Foundry.stair_plate(k)
		ktp(pp + Vector3(0, 0.9, 0), 0)
		await wait(0.6)
		if w.player.is_on_floor() and absf(w.player.global_position.y - (pp.y + 0.3)) < 0.8:
			stood += 1
	print("STAIR plates stood on ", stood, " / 4")
	await shot("k12_on_stair")
	var st: Vector3 = Foundry.stair_top()
	ktp(st + Vector3(0, 0.5, 0), PI)
	await wait(1.5)
	print("STAIR TOP pos ", w.player.global_position, " floor ", w.player.is_on_floor())
	log_state("stair top")
	await shot("k13_anvil")
	# A golem: stone-hided until lifted
	var gl = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "golem" and not e.elite:
			gl = e
			break
	if gl:
		ktp(gl.global_position + Vector3(0, 0, 10), 0)
		await wait(0.3)
		var g0: float = gl.hp
		gl.take_damage(30, w.player.global_position, "blaster")
		print("GOLEM unlifted hit ", g0, " -> ", gl.hp)
		gl.grav_lift(gl.global_position + Vector3.UP * 2.0, 2.0)
		await wait(0.5)
		await shot("k14_golem_lifted")
		var g1: float = gl.hp
		gl.take_damage(30, w.player.global_position, "blaster")
		print("GOLEM lifted hit ", g1, " -> ", gl.hp, " y ", gl.global_position.y)
		gl.take_damage(99999, gl.global_position, "")
	# Harvesters and the yard
	for i in 3:
		var hp3: Vector3 = w.harvesters[i].global_position
		kill_near(hp3, 25.0)
		if i == 0:
			ktp(hp3 + Vector3(0, 0, 10), 0)
			await wait(1.0)
			await shot("k15_harvester")
		w.harvesters[i].take_damage(9999, hp3, "bolt")
	await wait(0.5)
	log_state("harvesters")
	var yd: Vector3 = w.markers["yard"].global_position
	ktp(yd + Vector3(0, 0, 26), PI)
	await wait(2.0)
	await shot("k16_yard")
	print("YARD alive ", w._alive_yard())
	for e in w._yard_alive.duplicate():
		if is_instance_valid(e):
			e.take_damage(99999, e.global_position, "")
	await wait(1.0)
	log_state("yard clear")
	ktp(w.markers["npc_korr"].global_position + Vector3(2, 0.3, 0), PI * 1.5)
	await wait(0.6)
	w._talk_korr(); await wait(0.3); await shot("k17_korr"); await skip()
	log_state("after korr")
	# The forge gate, opened with a real grav well
	var fg: Vector3 = w.markers["forge_gate"].global_position
	kill_near(fg, 40.0)
	ktp(Vector3(fg.x + 2, 0, fg.z + 10), PI)
	await wait(1.0)
	await shot("k18_gate")
	await fire_grav_at(w.forge_door.global_position + Vector3(0, 2.0, 1.0))
	await wait(3.5)
	print("DOOR open ", w.forge_door.is_open)
	if not w.forge_door.is_open:
		w.forge_door.take_damage(1, w.forge_door.global_position + Vector3(0, 3, 0), "grav")
	await wait(1.6)
	log_state("door")
	await shot("k19_door_open")
	ktp(w._fp(0.3) + Vector3(0, 0, 16), PI)
	await wait(2.5)
	print("CRANE talk active ", w.dialogue.active)
	await skip()
	await wait(2.5)
	await shot("k20_titan")
	var ti: ForgeTitan = w.titan
	print("TITAN active ", ti.active, " state ", ti._state, " hp ", ti.hp, " clamps ", ti.clamp_positions().size())
	var t0: float = ti.hp
	ti.take_damage(300, w.player.global_position, "bolt")
	print("TITAN clamped hit ", t0, " -> ", ti.hp)
	# Real grav well at a clamp
	Game.health = Game.max_health
	for k in 3:
		var cl: Array = ti.clamp_positions()
		if cl.is_empty():
			break
		await fire_grav_at(cl[0])
		await wait(3.6)
		print("TITAN clamps left ", ti.clamp_positions().size(), " exposed ", ti.exposed)
	for c in ti._clamps.duplicate():
		if is_instance_valid(c):
			ti._tear(c)
	await wait(1.5)
	print("TITAN exposed ", ti.exposed)
	await shot("k21_kneel")
	for k in 3:
		await fire_weapon_at("seeker", ti.core_position(), 0.12)
	await wait(1.0)
	print("TITAN after seekers hp ", ti.hp)
	ti.take_damage(1200, w.player.global_position, "bolt")
	await wait(1.0)
	print("TITAN phase ", ti.phase, " hp ", ti.hp, " exposed ", ti.exposed, " clamps ", ti.clamp_positions().size(), " reinforcements ", w._reinforcements.size())
	# Attacks
	Game.health = Game.max_health
	ti._set_state("slam_wind")
	await wait(2.2)
	await shot("k22_slam")
	print("SLAM health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	ti._set_state("slag")
	await wait(3.0)
	print("SLAG health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	ti._set_state("sweep")
	await wait(1.4)
	await shot("k23_sweep")
	await wait(2.4)
	print("SWEEP health ", Game.max_health, " -> ", Game.health)
	for c in ti._clamps.duplicate():
		if is_instance_valid(c):
			ti._tear(c)
	await wait(1.0)
	ti.take_damage(1200, w.player.global_position, "bolt")
	await wait(1.0)
	print("TITAN phase ", ti.phase, " hp ", ti.hp)
	for c in ti._clamps.duplicate():
		if is_instance_valid(c):
			ti._tear(c)
	await wait(1.0)
	ti.take_damage(5000, w.player.global_position, "bolt")
	await wait(3.0)
	await shot("k24_fall")
	await wait(1.0)
	await skip()
	await wait(2.5)
	await shot("k25_freed")
	await skip()
	await wait(0.5)
	log_state("titan freed")
	ktp(w.markers["npc_ilsa"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	await shot("k26_ilsa")
	w._talk_ilsa(); await skip()
	log_state("after ilsa")
	# Side jobs
	ktp(w.markers["npc_juno"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_juno(); await skip()
	var gr = w.markers.get("grinder")
	if gr:
		ktp(gr.global_position + Vector3(0, 0, 14), 0)
		await wait(0.8)
		await shot("k27_grinder")
		gr.take_damage(99999, gr.global_position, "")
		await wait(0.5)
	w._talk_juno(); await skip()
	w._talk_dex(); await skip()
	for i in Foundry.COGS.size():
		w._take_cog(i)
	ktp(Foundry.point(Foundry.SCRAPFIELDS.x - 10, Foundry.SCRAPFIELDS.y + 10, 0.3), PI * 0.25)
	await wait(1.0)
	await shot("k28_scrapfields")
	w._talk_dex(); await skip()
	log_state("sides")
	print("GRAV rank ", Game.upgrades.get("grav", 0))
	ktp(w._tw(6, 24), PI)
	await wait(1.0)
	await shot("k29_town_day")
	ktp(w._fp(0.3) + Vector3(0, 0, 20), PI)
	await wait(1.0)
	await shot("k30_titan_free")
	w.menus.open("map"); await wait(0.5); await shot("k31_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("k32_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("k33_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	ktp(Foundry.point(Foundry.LANDING.x, Foundry.LANDING.y - 11.0, 0.3), PI)
	w._launch_kaldra()
	await wait(9.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("k34_flight")
	await fly_past()
	await shot("k35_arrive")
	w = get_tree().current_scene
	await shot("k36_meridian")
	print("SCENE AFTER MAP: ", w.name, " location ", Game.location)
	log_state("final")
	print("KALDRA TEST DONE")

func kgrav_debug():
	Game.new_game()
	for q in ["foundry_fall", "heavy_lifting", "board_meeting"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.quests["great_forge"] = {"stage": 1, "done": false, "counter": 0}
	Game.flags["kaldra_intro"] = true
	Game.flags["forge_door"] = true
	Game.flags["titan_met"] = true
	for wpn in ["blaster", "seeker", "grav"]:
		Game.give_weapon(wpn)
	Game.max_health = 9999.0
	Game.health = 9999.0
	Game.location = "kaldra"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/kaldra.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(2.0)
	ktp(w._fp(0.3) + Vector3(0, 0, 16), PI)
	await wait(2.0)
	var ti: ForgeTitan = w.titan
	print("KG active ", ti.active, " clamps ", ti.clamp_positions())
	for k in 2:
		var cl: Array = ti.clamp_positions()
		var target: Vector3 = cl[0]
		await fire_grav_at(target)
		var orb = w.player._grav_orb
		var t := 0.0
		var last := Vector3.ZERO
		while t < 2.0 and is_instance_valid(orb):
			last = orb.global_position
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		var well = w.player._grav_well
		print("KG orb last ", last, " well ", well.global_position if is_instance_valid(well) else "none", " clamp ", target, " dist ", (well.global_position.distance_to(target) if is_instance_valid(well) else -1.0), " player ", w.player.global_position)
		await wait(3.0)
		print("KG clamps left ", ti.clamp_positions().size())
	await shot("kg_after")

func mtp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Twilight.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func fire_disc_at(target: Vector3) -> void:
	w.player.equip("disc")
	await wait(0.3)
	var t := 0.0
	while not w.player.disc_ready() and t < 6.0:
		await wait(0.1)
		t += 0.1
	for k in 20:
		aim_at(target)
		await get_tree().physics_frame
	aim_at(target)
	Input.action_press("fire")
	await wait(0.12)
	Input.action_release("fire")

func meridian_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail",
			"cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw", "far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express",
			"lane_seven", "cold_feet", "refinery_run", "heart_of_forge", "glass_act", "slagjaw", "deep_water", "light_work", "siege_lines", "ascendant", "pearl_diver", "hesk",
			"foundry_fall", "heavy_lifting", "board_meeting", "great_forge", "spare_parts", "grinder"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav"]:
		Game.give_weapon(wpn)
	Game.level = 21
	Game.max_health = 380.0
	Game.health = 380.0
	Game.credits = 3000
	Game.location = "meridian"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/meridian.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("m01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("m02_landing")
	w.player.yaw += PI
	await wait(0.5)
	await shot("m03_ships")
	w.player.yaw -= PI
	var cg: Vector3 = w.markers["camp_gate"].global_position
	kill_near(cg, 30.0)
	mtp(Vector3(cg.x - 2, 0, cg.z + 2), PI * 0.75)
	await wait(1.5)
	await shot("m04_camp_gate")
	log_state("at camp")
	mtp(w._cp(-4, 20), PI)
	await wait(1.0)
	await shot("m05_camp")
	w._talk_sefa(); await wait(0.3); await shot("m06_sefa"); await skip()
	log_state("after sefa")
	w._talk_rook(); await wait(0.3); await shot("m07_rook"); await skip()
	log_state("after rook")
	print("WEAPONS ", Game.weapons, " current ", w.player.current_weapon)
	# Disc chain on a duskhound pack
	var hounds := []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "duskhound" and e.global_position.distance_to(Twilight.point(-138, 52)) < 30.0:
			hounds.append(e)
	if hounds.size() >= 2:
		var hp_before := []
		for h in hounds:
			hp_before.append(h.hp)
		mtp(in_the_open(hounds[0].global_position, 14.0), 0)
		for h in hounds:
			h.active = false
			h.set_physics_process(false)
		await wait(0.4)
		await fire_disc_at(hounds[0].global_position + Vector3.UP * 0.7)
		await wait(1.4)
		await shot("m08_disc_chain")
		var hit := 0
		for i in hounds.size():
			if not is_instance_valid(hounds[i]) or hounds[i].hp < hp_before[i]:
				hit += 1
		print("DISC chain hounds hit ", hit, " / ", hounds.size())
		for h in hounds:
			if is_instance_valid(h):
				h.set_physics_process(true)
				h.take_damage(99999, h.global_position, "")
		await wait(2.0)
		print("DISC back in hand ", w.player.disc_ready())
	# Waystone 0 with real throws: a blaster shot first, then a disc throw
	var w0: ChimeLock = w.waystones[0]
	var cp0: Array = w0.chime_positions()
	kill_near(w0.global_position, 35.0)
	mtp(w0.global_position + Vector3(-3, 0, 13), 0)
	await wait(0.8)
	await fire_weapon_at("blaster", cp0[0], 0.2)
	await wait(0.3)
	print("WAYSTONE 0 after blaster lit ", w0.lit)
	for k in 3:
		cp0 = w0.chime_positions()
		var best: Vector3 = cp0[0]
		for c in cp0:
			if c.distance_to(w.player.global_position) < best.distance_to(w.player.global_position):
				best = c
		await fire_disc_at(best)
		await wait(1.6)
		print("WAYSTONE 0 after disc ", k, " lit ", w0.lit)
		if w0.lit:
			break
	await shot("m09_waystone")
	if not w0.lit:
		for c in w0._chimes:
			c.take_damage(1, c.global_position, "disc")
	await wait(1.0)
	await shot("m10_waystone_lit")
	for i in [1, 2]:
		for c in w.waystones[i]._chimes:
			c.take_damage(1, c.global_position, "disc")
	await wait(1.0)
	log_state("waystones")
	print("GATE open ", w._gate_open, " layer ", w.gate_wall.collision_layer)
	var gp: Vector3 = Twilight.gate_point()
	kill_near(gp, 40.0)
	mtp(Vector3(gp.x, 0, gp.z + 16), PI)
	await wait(2.0)
	await shot("m11_gate")
	mtp(Vector3(gp.x, 0, gp.z - 3), PI)
	await wait(1.0)
	print("THROUGH GATE pos ", w.player.global_position, " floor ", w.player.is_on_floor())
	var gn: Vector3 = w.markers["gate_north"].global_position
	mtp(Vector3(gn.x, 0, gn.z), PI)
	await wait(1.5)
	log_state("night side")
	await shot("m12_nightside")
	# Beacons and the tollhouse
	for i in 3:
		var bp: Vector3 = w.beacons[i].global_position
		kill_near(bp, 25.0)
		if i == 0:
			mtp(bp + Vector3(0, 0, 10), 0)
			await wait(1.0)
			await shot("m13_beacon")
		w.beacons[i].take_damage(9999, bp, "bolt")
	await wait(0.5)
	log_state("beacons")
	var th: Vector3 = w.markers["tollhouse"].global_position
	mtp(th + Vector3(0, 0, 26), PI)
	await wait(2.0)
	await shot("m14_tollhouse")
	print("TOLL alive ", w._alive_toll())
	for e in w._toll_alive.duplicate():
		if is_instance_valid(e):
			e.take_damage(99999, e.global_position, "")
	await wait(1.0)
	log_state("toll clear")
	mtp(w.markers["npc_korr"].global_position + Vector3(2, 0.3, 0), PI * 1.5)
	await wait(0.6)
	w._talk_korr(); await wait(0.3); await shot("m15_korr"); await skip()
	log_state("after korr")
	# The Lantern plaza
	var lt: Vector3 = w.markers["lantern"].global_position
	kill_near(lt, 45.0)
	mtp(Vector3(lt.x, 0, lt.z + 14), PI)
	await wait(1.5)
	await shot("m16_lantern_approach")
	mtp(w._pz(0.3) + Vector3(0, 0, 16), PI)
	await wait(2.5)
	print("CRANE talk active ", w.dialogue.active)
	await skip()
	await wait(2.5)
	await shot("m17_executor")
	var ex: Executor = w.executor
	print("EXEC active ", ex.active, " state ", ex._state, " hp ", ex.hp, " drones ", ex.drone_positions().size())
	var e0: float = ex.hp
	ex.take_damage(300, w.player.global_position, "bolt")
	print("EXEC shielded hit ", e0, " -> ", ex.hp)
	# Real disc throws at the drones
	Game.health = Game.max_health
	for k in 3:
		var dps: Array = ex.drone_positions()
		var best2: Vector3 = dps[0]
		for d in dps:
			if d.distance_to(w.player.global_position) < best2.distance_to(w.player.global_position):
				best2 = d
		await fire_disc_at(best2)
		await wait(1.2)
		var shorted := 0
		for d in ex._drones:
			if d.is_shorted():
				shorted += 1
		print("EXEC after disc ", k, " shorted ", shorted, " exposed ", ex.exposed)
		if ex.exposed:
			break
		await wait(1.6)
	if not ex.exposed:
		for d in ex._drones:
			d.take_damage(1, d.global_position, "disc")
	await wait(1.0)
	print("EXEC exposed ", ex.exposed)
	await shot("m18_exposed")
	for k in 3:
		await fire_weapon_at("seeker", ex.core_position(), 0.12)
	await wait(1.0)
	print("EXEC after seekers hp ", ex.hp)
	ex.take_damage(1200, w.player.global_position, "bolt")
	await wait(1.0)
	print("EXEC phase ", ex.phase, " hp ", ex.hp, " exposed ", ex.exposed, " reinforcements ", w._reinforcements.size())
	Game.health = Game.max_health
	ex._volley()
	await wait(2.4)
	await shot("m19_volley")
	print("VOLLEY health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	ex._invoice()
	await wait(1.1)
	await shot("m20_invoice")
	await wait(1.6)
	print("INVOICE health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	ex._begin_ram()
	await wait(1.0)
	await shot("m21_ram")
	await wait(2.0)
	print("RAM health ", Game.max_health, " -> ", Game.health)
	for d in ex._drones:
		d.take_damage(1, d.global_position, "disc")
	await wait(0.6)
	ex.take_damage(1200, w.player.global_position, "bolt")
	await wait(1.0)
	print("EXEC phase ", ex.phase, " hp ", ex.hp)
	await wait(1.0)
	for d in ex._drones:
		d.take_damage(1, d.global_position, "disc")
	await wait(0.6)
	ex.take_damage(5000, w.player.global_position, "bolt")
	await wait(3.0)
	await shot("m22_fall")
	await wait(1.0)
	await skip()
	await wait(3.0)
	await skip()
	await wait(3.0)
	await shot("m23_lantern_lit")
	await skip()
	await wait(0.5)
	log_state("executor beaten")
	print("SEAL on ", w.plaza_seal.visible, " lantern beam ", w.lantern_beam.visible)
	mtp(w.markers["npc_ilsa"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	await shot("m24_ilsa")
	w._talk_ilsa(); await skip()
	log_state("after ilsa")
	# Side jobs
	mtp(w.markers["npc_sefa"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	w._talk_sefa(); await skip()
	for i in Twilight.LOST_LANTERNS.size():
		w._take_lantern(i)
	w._talk_sefa(); await skip()
	w._talk_rook(); await skip()
	var col = w.markers.get("collector")
	if col:
		mtp(col.global_position + Vector3(0, 0, 14), 0)
		await wait(0.8)
		await shot("m25_collector")
		col.take_damage(99999, col.global_position, "")
		await wait(0.5)
	w._talk_rook(); await skip()
	log_state("sides")
	print("DISC rank ", Game.upgrades.get("disc", 0))
	mtp(w._cp(6, 24), PI)
	await wait(1.0)
	await shot("m26_camp_late")
	mtp(w._pz(0.3) + Vector3(0, 0, 24), PI)
	await wait(1.0)
	await shot("m27_lantern_lit_view")
	w.menus.open("map"); await wait(0.5); await shot("m28_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("m29_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("m30_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	mtp(Twilight.point(Twilight.LANDING.x, Twilight.LANDING.y - 11.0, 0.3), PI)
	w._launch_meridian()
	await wait(9.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("m31_flight")
	await fly_past()
	await shot("m32_arrive")
	w = get_tree().current_scene
	await shot("m33_seren")
	print("SCENE AFTER ROAD: ", w.name, " location ", Game.location)
	log_state("final")
	print("MERIDIAN TEST DONE")

func mdisc_test():
	Game.new_game()
	Game.quests["off_the_edge"] = {"stage": 9, "done": true, "counter": 0}
	Game.give_weapon("blaster")
	Game.give_weapon("disc")
	Game.location = "meridian"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/meridian.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(6.0)
	await skip()
	await wait(1.0)
	var h: Node3D = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "duskhound":
			h = e
			break
	h.active = false
	h.set_physics_process(false)
	mtp(h.global_position + Vector3(0, 0, 14), 0)
	await wait(0.5)
	print("HOUND at ", h.global_position, " player ", w.player.global_position, " hp ", h.hp)
	await fire_disc_at(h.global_position + Vector3.UP * 0.7)
	for i in 30:
		var d = w.player._disc
		if is_instance_valid(d):
			print("D ", i, " pos ", d.global_position, " vel ", d.velocity, " hits ", d.hits, " ret ", d._returning, " bounces ", d._wall_bounces)
		await wait(0.05)
	print("HOUND hp ", h.hp)
	var hs := []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "duskhound" and e.global_position.distance_to(h.global_position) < 30.0:
			hs.append(e)
			print("PACK ", e.global_position, " hp ", e.hp)
	var w0: ChimeLock = w.waystones[0]
	kill_near(w0.global_position, 35.0)
	mtp(w0.global_position + Vector3(-3, 0, 13), PI)
	await wait(1.0)
	print("CHIMES ", w0.chime_positions(), " player ", w.player.global_position)
	var cp: Array = w0.chime_positions()
	await fire_disc_at(cp[0])
	for i in 30:
		var d = w.player._disc
		if is_instance_valid(d):
			print("W ", i, " pos ", d.global_position, " hits ", d.hits, " ret ", d._returning, " tgt ", d._target, " bounces ", d._wall_bounces)
		await wait(0.05)
	print("LIT ", w0.lit)

func mexec_test():
	Game.new_game()
	for q in ["off_the_edge", "the_long_road", "toll_road"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.start_quest("the_lantern", false)
	Game.give_weapon("blaster")
	Game.give_weapon("disc")
	Game.max_health = 9999.0
	Game.health = 9999.0
	Game.location = "meridian"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/meridian.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(6.0)
	await skip()
	mtp(w._pz(0.3) + Vector3(0, 0, 16), PI)
	await wait(2.5)
	await skip()
	await wait(2.5)
	var ex: Executor = w.executor
	print("EX state ", ex._state, " walker ", ex.walker_position(), " player ", w.player.global_position)
	for k in 3:
		Game.health = Game.max_health
		var dps: Array = ex.drone_positions()
		print("DRONES ", dps)
		var best2: Vector3 = dps[0]
		for d in dps:
			if d.distance_to(w.player.global_position) < best2.distance_to(w.player.global_position):
				best2 = d
		await fire_disc_at(best2)
		for i in 40:
			var d = w.player._disc
			if is_instance_valid(d):
				var tn := "-"
				if d._target != null:
					tn = str(d._target.get_class()) + " " + str(d._target.global_position)
				print("X ", i, " pos ", d.global_position, " hits ", d.hits, " ret ", d._returning, " tgt ", tn, " struck ", d._struck.size())
			await wait(0.05)
		var sh := 0
		for dd in ex._drones:
			if dd.is_shorted():
				sh += 1
		print("SHORTED ", sh, " exposed ", ex.exposed)
		if ex.exposed:
			break
		await wait(2.0)

func gtp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Garden.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)
	w._safe_pos = p

func rim_stand(from_id: String, to_id: String) -> void:
	## Stands Jax on `from_id`'s rim, three metres in, looking toward `to_id`.
	var r := Garden.rim(from_id, Garden.isle_centre(to_id), 3.0)
	gtp(Vector3(r.x, 0, r.y), 0)

func anchor_near(p: Vector3) -> TetherAnchor:
	var best: TetherAnchor = null
	for a in w.anchors:
		if best == null or a.global_position.distance_to(p) < best.global_position.distance_to(p):
			best = a
	return best

func rim_anchor(isle: String, toward: String) -> TetherAnchor:
	var inset := 2.5 if isle.begins_with("seed") else 5.0
	var r := Garden.rim(isle, Garden.isle_centre(toward), inset)
	return anchor_near(Garden.point(r.x, r.y, 3.3))

func tether_to(target: Node3D) -> bool:
	var tpos: Vector3 = w.player._tether_point(target)
	for k in 25:
		aim_at(tpos)
		await get_tree().physics_frame
	var ok: bool = w.player.tether_target == target
	if not ok:
		print("TETHER miss: wanted ", target, " at ", tpos, " got ", w.player.tether_target, " from ", w.player.global_position, " dist ", w.player.global_position.distance_to(tpos))
	Input.action_press("tether")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("tether")
	return ok

func ride(target: Node3D) -> String:
	## Tethers to an anchor and waits for the zip to end. Returns the mode Jax ends in.
	await tether_to(target)
	var t := 0.0
	while w.player._tether_mode == "zip" and t < 3.5:
		await wait(0.05)
		t += 0.05
	await wait(0.1)
	return w.player._tether_mode

func seren_test():
	Game.new_game()
	for q in ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail",
			"cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw", "far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express",
			"lane_seven", "cold_feet", "refinery_run", "heart_of_forge", "glass_act", "slagjaw", "deep_water", "light_work", "siege_lines", "ascendant", "pearl_diver", "hesk",
			"foundry_fall", "heavy_lifting", "board_meeting", "great_forge", "spare_parts", "grinder", "off_the_edge", "the_long_road", "toll_road", "the_lantern", "wayfinding", "collector"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]:
		Game.give_weapon(wpn)
	Game.level = 23
	Game.max_health = 400.0
	Game.health = 400.0
	Game.credits = 3000
	Game.location = "seren"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/seren.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("g01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("g02_landing")
	w.player.yaw += PI * 0.5
	await wait(0.5)
	await shot("g03_islands")
	w.player.yaw -= PI * 0.5
	# Walk the stone bridge for real: hold forward toward the terrace
	gtp(Garden.point(-112, 127.5, 0.3), 0)
	aim_at(Garden.point(-76, 119.5, 1.5))
	Input.action_press("move_forward")
	await wait(5.0)
	Input.action_release("move_forward")
	print("BRIDGE walk ended at ", w.player.global_position, " isle ", Garden.isle_at(Vector2(w.player.global_position.x, w.player.global_position.z)), " floor ", w.player.is_on_floor())
	await shot("g04_bridge")
	var tm: Vector3 = w.markers["terrace"].global_position
	gtp(Vector3(tm.x, 0, tm.z), PI * 0.5)
	await wait(1.5)
	log_state("terrace")
	gtp(w._tc(-4, -10), 0)
	await wait(1.0)
	await shot("g05_terrace")
	w._talk_lio(); await wait(0.3); await shot("g06_lio"); await skip()
	log_state("after lio")
	print("TETHER flag ", Game.flags.has("tether"), " range ", w.player.tether_range())
	w._talk_bramble(); await skip()
	log_state("after quill")
	# Fall recovery: step off the terrace edge into the clouds
	var hp0: float = Game.health
	var edge := Garden.rim("terrace", Vector2(-48, 200), -6.0)
	w.player.respawn(Vector3(edge.x, 12.0, edge.y), 0)
	await wait(3.5)
	print("FALL recovered at ", w.player.global_position, " isle ", Garden.isle_at(Vector2(w.player.global_position.x, w.player.global_position.z)), " hp ", hp0, " -> ", Game.health)
	# East spire: a direct tether from the terrace rim
	for e in get_tree().get_nodes_in_group("enemy"):
		if Garden.isle_at(Vector2(e.global_position.x, e.global_position.z)) in Garden.SPIRES:
			e.active = false
			e.set_physics_process(false)
	rim_stand("terrace", "spire_east")
	await wait(0.6)
	var a_east := rim_anchor("spire_east", "terrace")
	var mode := await ride(a_east)
	await wait(1.0)
	var isle := Garden.isle_at(Vector2(w.player.global_position.x, w.player.global_position.z))
	print("ZIP east mode '", mode, "' landed isle ", isle, " pos ", w.player.global_position)
	await shot("g07_zip_east")
	if isle != "spire_east":
		gtp(w._gp("spire_east", 0, 6), 0)
	# The bulwark: rip its shield with a real tether pull
	var bul: Enemy = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "bulwark" and Garden.isle_at(Vector2(e.global_position.x, e.global_position.z)) == "spire_east":
			bul = e
	if bul:
		gtp(bul.global_position + Vector3(0, 0, 7.0) if Garden.isle_at(Vector2(bul.global_position.x, bul.global_position.z + 7.0)) == "spire_east" else w._gp("spire_east", 0, 0, 0.3), 0)
		await wait(0.5)
		var h0: float = bul.hp
		var ba: float = bul._model.rotation.y
		bul.take_damage(40, bul.global_position + Vector3(sin(ba), 0, cos(ba)) * 6.0, "bolt")
		print("BULWARK frontal hit (shield up) ", h0, " -> ", bul.hp)
		var ok := await tether_to(bul)
		await wait(1.2)
		await shot("g08_bulwark_rip")
		print("BULWARK tether target ok ", ok, " shield still on ", bul._parts.has("shield"))
		var h1: float = bul.hp
		bul.take_damage(40, w.player.global_position, "bolt")
		print("BULWARK after rip hit ", h1, " -> ", bul.hp)
	for e in get_tree().get_nodes_in_group("enemy"):
		if Garden.isle_at(Vector2(e.global_position.x, e.global_position.z)) == "spire_east":
			e.set_physics_process(true)
			e.take_damage(99999, e.global_position, "")
	await wait(0.5)
	# The siphon clamps: two real pulls
	var root0: Node3D = w.spires[0]["root"]
	gtp(root0.global_position + Vector3(0, 0, 7.5), 0)
	await wait(0.5)
	for k in 2:
		var cl = w.clamps[0][k]
		var away: Vector3 = cl.global_position + cl.global_basis.z * 5.0
		away.y = 0
		gtp(Vector3(away.x, 0, away.z), 0)
		await wait(0.4)
		var ok2 := await tether_to(cl)
		await wait(1.0)
		print("CLAMP 0.", k, " target ok ", ok2, " attached ", cl.attached)
		if cl.attached:
			cl.tether_pull(w.player)
	await shot("g09_clamps")
	print("SPIRE 0 clamps left ", w._clamps_left(0))
	w._wake_spire(0, true)
	await wait(2.0)
	gtp(root0.global_position + Vector3(0, 0, 12), 0)
	aim_at(root0.global_position + Vector3(0, 14, 0))
	await wait(0.4)
	await shot("g10_spire_awake")
	log_state("spire 0")
	# South spire: terrace -> one hanging anchor -> spire
	rim_stand("terrace", "spire_south")
	await wait(0.6)
	var a_s := Garden.rim("terrace", Garden.isle_centre("spire_south"), 0.0).lerp(Garden.rim("spire_south", Garden.isle_centre("terrace"), 0.0), 0.5)
	var hang := anchor_near(Vector3(a_s.x, 18.0, a_s.y))
	mode = await ride(hang)
	print("HANG south mode '", mode, "' hanging at ", w.player.global_position, " anchor ", hang.global_position, " hang? ", hang.hang)
	await shot("g11_hang")
	var a_south := rim_anchor("spire_south", "terrace")
	mode = await ride(a_south)
	await wait(1.0)
	isle = Garden.isle_at(Vector2(w.player.global_position.x, w.player.global_position.z))
	print("ZIP south mode '", mode, "' landed isle ", isle)
	for e in get_tree().get_nodes_in_group("enemy"):
		if Garden.isle_at(Vector2(e.global_position.x, e.global_position.z)) == "spire_south":
			e.set_physics_process(true)
			e.take_damage(99999, e.global_position, "")
	for k in 2:
		w.clamps[1][k].tether_pull(w.player)
	await wait(1.0)
	w._wake_spire(1, true)
	await wait(1.0)
	# West spire: landing -> two hanging anchors -> spire
	rim_stand("landing", "spire_west")
	await wait(0.6)
	var la := Garden.rim("landing", Garden.isle_centre("spire_west"), 0.0)
	var lb := Garden.rim("spire_west", Garden.isle_centre("landing"), 0.0)
	for k in 2:
		var hp2 := la.lerp(lb, (k + 1) / 3.0)
		mode = await ride(anchor_near(Vector3(hp2.x, 15.0, hp2.y)))
		print("HANG west ", k, " mode '", mode, "' at ", w.player.global_position)
	mode = await ride(rim_anchor("spire_west", "landing"))
	await wait(1.0)
	isle = Garden.isle_at(Vector2(w.player.global_position.x, w.player.global_position.z))
	print("ZIP west mode '", mode, "' landed isle ", isle)
	await shot("g12_west")
	for e in get_tree().get_nodes_in_group("enemy"):
		if Garden.isle_at(Vector2(e.global_position.x, e.global_position.z)) == "spire_west":
			e.set_physics_process(true)
			e.take_damage(99999, e.global_position, "")
	for k in 2:
		w.clamps[2][k].tether_pull(w.player)
	await wait(1.0)
	w._wake_spire(2, true)
	await wait(3.0)
	print("BRIDGE layer ", w.bridge_body.collision_layer)
	log_state("spires")
	# Walk onto the Living Bridge
	gtp(Garden.point(-32, 102, 0.5), 0)
	aim_at(Garden.point(28, 42, 1.5))
	Input.action_press("move_forward")
	await wait(3.0)
	await shot("g13_living_bridge")
	await wait(3.0)
	Input.action_release("move_forward")
	print("LIVING BRIDGE at ", w.player.global_position, " floor ", w.player.is_on_floor(), " y ", w.player.global_position.y)
	gtp(w.markers["npc_lio"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.4)
	w._talk_lio(); await skip()
	log_state("after lio report")
	# The Yard
	gtp(w._yd(-20, 30), PI)
	await wait(2.0)
	await shot("g14_yard")
	print("YARD alive ", w._alive_yard(), " alarm ", Game.flags.has("yard_alarm"))
	for i in 3:
		var pp: Vector3 = w.pylons[i].global_position
		if i == 0:
			gtp(pp + Vector3(0, 0, 10), 0)
			await wait(0.8)
			await shot("g15_pylon")
		w.pylons[i].take_damage(9999, pp, "bolt")
	await wait(0.5)
	for e in w._yard_alive.duplicate():
		if is_instance_valid(e):
			e.take_damage(99999, e.global_position, "")
	await wait(1.0)
	log_state("yard clear")
	gtp(w.markers["npc_korr"].global_position + Vector3(2, 0.3, 0), PI * 1.5)
	await wait(0.5)
	w._talk_korr(); await wait(0.3); await shot("g16_korr"); await skip()
	log_state("after korr")
	# The Petal Way: four hanging anchors, all real tethers
	rim_stand("yard", "heart")
	await wait(0.8)
	var ya := Garden.isle_centre("yard") + (Garden.isle_centre("heart") - Garden.isle_centre("yard")).normalized() * Garden.isle_radius("yard")
	var hb := Garden.isle_centre("heart") - (Garden.isle_centre("heart") - Garden.isle_centre("yard")).normalized() * Garden.isle_radius("heart")
	var petal_ok := 0
	for k in 4:
		var pp2 := ya.lerp(hb, (k + 1) / 5.0)
		var an := anchor_near(Vector3(pp2.x, 16.0, pp2.y))
		mode = await ride(an)
		if mode == "hang":
			petal_ok += 1
		print("PETAL ", k, " mode '", mode, "' at ", w.player.global_position, " anchor ", an.global_position)
		if k == 1:
			await shot("g17_petal_way")
	mode = await ride(rim_anchor("heart", "yard"))
	await wait(1.2)
	isle = Garden.isle_at(Vector2(w.player.global_position.x, w.player.global_position.z))
	print("PETAL WAY hangs ", petal_ok, " / 4, landed isle ", isle, " mode '", mode, "'")
	await shot("g18_heart")
	if isle != "heart":
		var hm: Vector3 = w.markers["heart"].global_position
		gtp(Vector3(hm.x, 0, hm.z), 0)
	await wait(1.0)
	log_state("heart reached")
	# The Liquidator
	for e in get_tree().get_nodes_in_group("enemy"):
		if Garden.isle_at(Vector2(e.global_position.x, e.global_position.z)) == "heart":
			e.take_damage(99999, e.global_position, "")
	gtp(w._hz(0.3) + Vector3(sin(w._entry_angle()) * 14.0, 0, cos(w._entry_angle()) * 14.0), 0)
	await wait(2.5)
	print("CRANE talk active ", w.dialogue.active)
	await skip()
	await wait(2.5)
	await shot("g19_liquidator")
	var lq: Liquidator = w.liquidator
	print("LIQ active ", lq.active, " state ", lq._state, " hp ", lq.hp, " plates ", lq.plate_positions().size(), " seal ", w.arena_seal.visible)
	var l0: float = lq.hp
	lq.take_damage(300, w.player.global_position, "bolt")
	print("LIQ armoured hit ", l0, " -> ", lq.hp)
	Game.health = Game.max_health
	# Real plate pulls: stand under the barge, look up at each ring, press G
	for k in 3:
		var pl = null
		for p in lq.plates():
			if p.attached:
				pl = p
				break
		if pl == null:
			break
		var under: Vector3 = pl.global_position
		var c3: Vector3 = w._hz()
		var back := Vector3(under.x - c3.x, 0, under.z - c3.z)
		var stand := Vector3(under.x, 0, under.z) - back.normalized() * 7.0 if back.length() > 1.0 else Vector3(under.x + 7.0, 0, under.z)
		gtp(stand, 0)
		await wait(0.2)
		var okp := await tether_to(pl)
		await wait(0.4)
		print("PLATE ", k, " target ok ", okp, " attached ", pl.attached, " shield ", lq.shield, " exposed ", lq.exposed)
	await shot("g20_plates")
	if not lq.exposed:
		for p in lq.plates():
			if p.attached:
				p.tether_pull(w.player)
	await wait(1.0)
	print("LIQ exposed ", lq.exposed, " height ", lq._height)
	await shot("g21_exposed")
	for k in 3:
		await fire_weapon_at("seeker", lq.core_position(), 0.12)
	await wait(1.0)
	print("LIQ after seekers hp ", lq.hp)
	lq.take_damage(1250, w.player.global_position, "bolt")
	await wait(1.0)
	print("LIQ phase ", lq.phase, " hp ", lq.hp, " exposed ", lq.exposed, " reinforcements ", w._reinforcements.size())
	for e in w._reinforcements:
		if is_instance_valid(e):
			e.set_physics_process(false)
	Game.health = Game.max_health
	lq._barrage()
	await wait(2.6)
	await shot("g22_barrage")
	print("BARRAGE health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	lq._foreclosure()
	await wait(0.9)
	await shot("g23_foreclosure")
	await wait(2.5)
	print("FORECLOSURE health ", Game.max_health, " -> ", Game.health, " state ", lq._state)
	Game.health = Game.max_health
	lq._sweep()
	await wait(1.6)
	await shot("g24_sweep")
	await wait(3.0)
	print("SWEEP health ", Game.max_health, " -> ", Game.health)
	for p in lq.plates():
		if p.attached:
			p.tether_pull(w.player)
	await wait(0.6)
	lq.take_damage(1250, w.player.global_position, "bolt")
	await wait(1.0)
	print("LIQ phase ", lq.phase, " hp ", lq.hp)
	for p in lq.plates():
		if p.attached:
			p.tether_pull(w.player)
	await wait(0.6)
	lq.take_damage(5000, w.player.global_position, "bolt")
	await wait(4.5)
	await shot("g25_crash")
	await skip()
	await wait(3.5)
	await shot("g26_heart_lit")
	await skip()
	await wait(0.5)
	log_state("liquidator beaten")
	print("SEAL on ", w.arena_seal.visible, " tuppence_heart ", Game.flags.has("tuppence_heart"), " ship at ", w.ship_root.global_position, " crane ", w.crane_npc)
	gtp(w.markers["npc_ilsa"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.5)
	await shot("g27_ilsa")
	w._talk_ilsa(); await skip()
	log_state("after ilsa")
	# Side jobs: one real tether to a seed islet, the rest direct
	rim_stand("landing", "seed_2")
	await wait(0.6)
	mode = await ride(rim_anchor("seed_2", "landing"))
	await wait(1.0)
	isle = Garden.isle_at(Vector2(w.player.global_position.x, w.player.global_position.z))
	print("SEED islet zip landed ", isle)
	await shot("g28_seed_islet")
	for i in 5:
		w._take_seed(i)
	gtp(w.markers["npc_bramble"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.4)
	w._talk_bramble(); await skip()
	print("TETHER rank ", Game.upgrades.get("tether", 0), " range ", w.player.tether_range())
	w._talk_korr(); await skip()
	var uw = w.markers.get("underwriter")
	if uw:
		gtp(uw.global_position + Vector3(0, 0, 8), 0)
		await wait(0.8)
		await shot("g29_underwriter")
		uw.take_damage(99999, uw.global_position, "")
		await wait(0.5)
	w._talk_korr(); await skip()
	log_state("sides")
	gtp(w._tc(6, -20), PI)
	await wait(1.0)
	await shot("g30_terrace_late")
	w.menus.open("map"); await wait(0.5); await shot("g31_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("g32_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("g33_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	gtp(w._heart_pad() + Vector3(0, 0.3, 9.0), PI)
	w._launch_seren()
	await wait(9.0)
	w = get_tree().current_scene
	print("SCENE NOW: ", w.name, " leg ", w.leg)
	await wait(3.0)
	await shot("g34_flight")
	await fly_past()
	await shot("g35_arrive")
	print("SCENE AFTER FLIGHT: ", get_tree().current_scene.name, " location ", Game.location)
	await shot("g36_landed")
	log_state("final")
	print("SEREN TEST DONE")

# ================================================================== Episode 10: Haven Falls
const QUESTS_BEFORE_HAVEN := ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail",
			"cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw", "far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express",
			"lane_seven", "cold_feet", "refinery_run", "heart_of_forge", "glass_act", "slagjaw", "deep_water", "light_work", "siege_lines", "ascendant", "pearl_diver", "hesk",
			"foundry_fall", "heavy_lifting", "board_meeting", "great_forge", "spare_parts", "grinder", "off_the_edge", "the_long_road", "toll_road", "the_lantern", "wayfinding", "collector",
			"the_garden", "bloom_spires", "hostile_acquisition", "the_heartseed", "seedkeeping", "underwriter"]

func vtp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Homeland.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func calm_near(c: Vector3, r: float) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(c) < r:
			e.active = false
			e.set_physics_process(false)

func uplink_to(target: Node3D) -> bool:
	var tpos: Vector3 = w.player.uplink_point(target)
	for k in 25:
		aim_at(tpos)
		await get_tree().physics_frame
	var ok: bool = w.player.uplink_target == target
	if not ok:
		print("UPLINK miss: wanted ", target, " at ", tpos, " got ", w.player.uplink_target, " from ", w.player.global_position, " dist ", w.player.global_position.distance_to(tpos))
	Input.action_press("uplink")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("uplink")
	return ok

func wait_hack(limit := 5.0) -> void:
	var t := 0.0
	await wait(0.1)
	while w.pip.is_hacking() and t < limit:
		await wait(0.1)
		t += 0.1

## A place on the ground this far from something, with nothing but air between, looking first to the south of it.
func in_the_open(target: Vector3, dist: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	for i in 24:
		var turn := (i + 1) / 2 * (1.0 if i % 2 == 0 else -1.0) * TAU / 24.0
		var p := target + Vector3(0, 0, dist).rotated(Vector3.UP, turn)
		var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, target.y + 5.0, p.z), Vector3(p.x, target.y - 8.0, p.z), 1))
		if top.is_empty():
			continue
		var stand: Vector3 = top["position"]
		var see := PhysicsRayQueryParameters3D.create(stand + Vector3.UP * 1.5, target + Vector3.UP * 0.9, 1)
		var room := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 1.5
		room.shape = ball
		room.transform.origin = stand + Vector3.UP * 2.4
		room.collision_mask = 1
		if absf(stand.y - Terrain.height_at(stand.x, stand.z)) < 0.5 and space.intersect_ray(see).is_empty() and space.intersect_shape(room, 1).is_empty():
			return stand
	print("IN THE OPEN: nowhere clear round ", target)
	return target + Vector3(0, 0, dist)

func stand_facing(target: Vector3, dist: float, dir: Vector3) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var p := Vector3(target.x, 0, target.z) + d * dist
	vtp(p, 0)

func haven_test():
	Game.new_game()
	for q in QUESTS_BEFORE_HAVEN:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]:
		Game.give_weapon(wpn)
	Game.flags["tether"] = true
	Game.level = 25
	Game.max_health = 400.0
	Game.health = 400.0
	Game.credits = 3000
	Game.location = "haven"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/haven.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name)
	await wait(6.0)
	await shot("v01_intro")
	await skip()
	log_state("after intro")
	await wait(1.0)
	await shot("v02_landing")
	# Walk down the path toward town for real
	var lp := Homeland.LANDING
	vtp(Vector3(-108, 0, 126), 0)
	aim_at(Homeland.point(-84, 114, 1.5))
	Input.action_press("move_forward")
	await wait(3.0)
	Input.action_release("move_forward")
	print("PATH walk ended at ", w.player.global_position, " floor ", w.player.is_on_floor(), " from landing ", lp)
	var hm: Vector3 = w.markers["haven"].global_position
	vtp(Vector3(hm.x - 6, 0, hm.z + 14), 0)
	await wait(0.5)
	vtp(Vector3(hm.x, 0, hm.z + 8), 0)
	await wait(1.5)
	log_state("haven reached")
	vtp(Vector3(hm.x + 4, 0, hm.z + 22), 0)
	aim_at(hm + Vector3(0, 2, 0))
	await wait(0.8)
	await shot("v03_haven")
	vtp(w.markers["npc_rina"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.4)
	w._talk_rina(); await wait(0.3); await shot("v04_rina"); await skip()
	log_state("after rina")
	print("UPLINK flag ", Game.flags.has("uplink"), " range ", w.player.uplink_range())
	w._talk_rina(); await skip()
	log_state("parcels offered")
	# Tower 0: shot at by it first, then a real hack
	var t0: LienTower = w.towers[0]
	calm_near(t0.global_position, 30.0)
	stand_facing(t0.global_position, 14.0, Vector3(1, 0, 0.3))
	Game.health = Game.max_health
	await wait(4.0)
	print("TOWER hostile: health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	var tok := await uplink_to(t0)
	await wait(0.6)
	await shot("v05_hacking")
	await wait_hack()
	await wait(0.4)
	print("TOWER 0 target ok ", tok, " hacked ", t0.is_hacked)
	Game.health = Game.max_health
	await wait(3.0)
	print("TOWER 0 friendly: health ", Game.max_health, " -> ", Game.health)
	# A hacked tower fires on Board robots
	var sc := Enemy.create("scrapper", t0.global_position + Vector3(10, 0.5, 4))
	w.add_child(sc)
	sc.active = false
	sc.set_physics_process(false)
	var sh0: float = sc.hp
	await wait(4.0)
	print("TOWER 0 vs scrapper hp ", sh0, " -> ", sc.hp if is_instance_valid(sc) else -1.0, " dead ", (not is_instance_valid(sc)) or sc._dead)
	await shot("v06_tower_ours")
	log_state("tower 0")
	for i in [1, 2]:
		var t: LienTower = w.towers[i]
		calm_near(t.global_position, 30.0)
		stand_facing(t.global_position, 12.0, Vector3(-1, 0, 0.5) if i == 2 else Vector3(0, 0, 1))
		await wait(0.4)
		var ok := await uplink_to(t)
		await wait_hack()
		await wait(0.6)
		print("TOWER ", i, " target ok ", ok, " hacked ", t.is_hacked)
		if not t.is_hacked:
			t.hack_done(w.player)
	await wait(0.5)
	await skip()
	log_state("towers")
	print("GATE layer ", w.gate["body"].collision_layer, " field visible ", w.gate["field"].visible)
	# Through the gate on foot
	var gp := Homeland.gate_point()
	calm_near(gp, 50.0)
	vtp(Vector3(gp.x, 0, gp.z + 12), PI)
	aim_at(Homeland.point(gp.x, gp.z - 14, 1.5))
	await wait(0.5)
	await shot("v07_gate")
	Input.action_press("move_forward")
	await wait(3.5)
	Input.action_release("move_forward")
	await wait(0.6)
	print("GATE walk ended at ", w.player.global_position, " north ", Homeland.north_side(Vector2(w.player.global_position.x, w.player.global_position.z)))
	log_state("through gate")
	# Jam a bulwark for real: its shield goes down with it
	var bul: Enemy = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "bulwark" and Homeland.north_side(Vector2(e.global_position.x, e.global_position.z)) and e.global_position.distance_to(gp) < 60.0:
			bul = e
	if bul:
		bul.set_physics_process(true)
		var ba: float = bul._model.rotation.y
		var front := bul.global_position + Vector3(sin(ba), 0, cos(ba)) * 6.0
		vtp(Vector3(front.x, 0, front.z), 0)
		bul.set_physics_process(false)
		await wait(0.3)
		var h0: float = bul.hp
		bul.take_damage(40, bul.global_position + Vector3(sin(ba), 0, cos(ba)) * 6.0, "bolt")
		print("BULWARK frontal (shield up) ", h0, " -> ", bul.hp)
		bul.set_physics_process(true)
		var jok := await uplink_to(bul)
		await wait_hack()
		await wait(0.2)
		print("JAM target ok ", jok, " frozen ", bul.frozen_t)
		await shot("v08_jam")
		var h1: float = bul.hp
		bul.take_damage(40, bul.global_position + Vector3(sin(ba), 0, cos(ba)) * 6.0, "bolt")
		print("BULWARK frontal while jammed ", h1, " -> ", bul.hp)
		bul.take_damage(99999, bul.global_position, "")
	# The Repossession Yard
	vtp(w._yd(-24, 26), PI)
	await wait(2.0)
	await shot("v09_yard")
	print("YARD alive ", w._alive_yard(), " alarm ", Game.flags.has("yard_alarm"))
	calm_near(w.yard_tower.global_position, 40.0)
	stand_facing(w.yard_tower.global_position, 12.0, Vector3(-1, 0, 1))
	await wait(0.3)
	var yok := await uplink_to(w.yard_tower)
	await wait_hack()
	await wait(0.4)
	print("YARD tower target ok ", yok, " hacked ", w.yard_tower.is_hacked, " flag ", Game.flags.has("tower_yard"))
	for i in 3:
		var lpos: Vector3 = w.locks[i].global_position
		if i == 0:
			vtp(lpos + Vector3(0, 0, 9), 0)
			aim_at(lpos + Vector3(0, 2, 0))
			await wait(0.8)
			await shot("v10_lock")
		w.locks[i].take_damage(9999, lpos, "bolt")
	await wait(0.5)
	for e in w._yard_alive.duplicate():
		if is_instance_valid(e):
			e.set_physics_process(true)
			e.take_damage(99999, e.global_position, "")
	await wait(1.0)
	log_state("yard clear")
	vtp(w.markers["npc_korr"].global_position + Vector3(2, 0.3, 0), PI * 1.5)
	await wait(0.5)
	w._talk_korr(); await wait(0.3); await shot("v11_korr"); await skip()
	log_state("after korr")
	w._talk_korr(); await skip()
	var bf = w.markers.get("bailiff")
	if bf:
		vtp(bf.global_position + Vector3(0, 0, 9), 0)
		await wait(0.8)
		await shot("v12_bailiff")
		bf.take_damage(99999, bf.global_position, "")
		await wait(0.5)
	w._talk_korr(); await skip()
	for i in 5:
		if i == 0:
			vtp(w.parcels[0].global_position + Vector3(0, 0.3, 3), 0)
			await wait(0.5)
			await shot("v13_parcel")
		w._take_parcel(i)
	vtp(w.markers["npc_rina"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.4)
	w._talk_rina(); await skip()
	print("UPLINK rank ", Game.upgrades.get("uplink", 0), " range ", w.player.uplink_range(), " pip speed ", w.pip.hack_speed())
	log_state("sides")
	w.menus.open("map"); await wait(0.5); await shot("v13b_map_day"); w.menus.close()
	Game.save_game()
	print("HAVEN TEST DONE")

func haven_boss_test():
	Game.new_game()
	for q in QUESTS_BEFORE_HAVEN:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for q in ["homecoming", "signal_boost", "repossession", "lost_parcels", "bailiff"]:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	Game.quests["final_notice"] = {"stage": 0, "done": false, "counter": 0}
	for f in ["haven_intro", "uplink", "tower_0", "tower_1", "tower_2", "tower_yard", "lock_0", "lock_1", "lock_2", "yard_clear", "bailiff_dead", "parcel_0", "parcel_1", "parcel_2", "parcel_3", "parcel_4"]:
		Game.flags[f] = true
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]:
		Game.give_weapon(wpn)
	Game.upgrades["uplink"] = 1
	Game.flags["tether"] = true
	Game.level = 26
	Game.max_health = 415.0
	Game.health = 415.0
	Game.credits = 4400
	Game.location = "haven"
	Game.in_menu = false
	get_tree().change_scene_to_file("res://scenes/haven.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	print("SCENE: ", w.name, " gate open ", w.gate["body"].collision_layer == 0, " korr visible ", w.npcs["korr"].visible)
	await wait(2.0)
	# The Old Launch Field
	var lf: Vector3 = w.markers["launch_field"].global_position
	calm_near(lf, 70.0)
	vtp(Vector3(lf.x, 0, lf.z), 0)
	await wait(1.0)
	log_state("field reached")
	var e_ang: float = w._entry_angle()
	vtp(w._fc(0.3) + Vector3(sin(e_ang) * 18.0, 0, cos(e_ang) * 18.0), 0)
	await wait(2.5)
	print("RECEIVER talk active ", w.dialogue.active)
	await skip()
	await wait(2.0)
	aim_at(w.receiver.body_position())
	await wait(0.3)
	await shot("v14_receiver")
	var rc: Receiver = w.receiver
	print("REC active ", rc.active, " state ", rc._state, " hp ", rc.hp, " ports ", rc.port_positions().size(), " seal ", w.arena_seal.visible)
	var r0: float = rc.hp
	rc.take_damage(300, w.player.global_position, "bolt")
	print("REC firewall hit ", r0, " -> ", rc.hp)
	Game.health = Game.max_health
	# Real port hacks: stand out to each flank and send Pip in
	for k in 2:
		var pt = rc.ports()[k]
		if pt.open:
			continue
		var pp: Vector3 = pt.global_position
		var body: Vector3 = rc.body_position()
		var out := Vector3(pp.x - body.x, 0, pp.z - body.z)
		stand_facing(pp, 11.0, out)
		await wait(0.2)
		var pok := await uplink_to(pt)
		await wait(0.5)
		if k == 0:
			await shot("v15_port_hack")
		await wait_hack()
		print("PORT ", k, " target ok ", pok, " open ", pt.open, " shield ", rc.shield, " exposed ", rc.exposed)
	await wait(0.6)
	print("REC exposed ", rc.exposed, " height ", rc._height)
	await shot("v16_exposed")
	if not rc.exposed:
		for pt2 in rc.ports():
			if not pt2.open:
				pt2.hack_done(w.player)
	for k in 3:
		await fire_weapon_at("seeker", rc.core_position(), 0.12)
	await wait(1.0)
	print("REC after seekers hp ", rc.hp)
	rc.take_damage(1450, w.player.global_position, "bolt")
	await wait(1.0)
	print("REC phase ", rc.phase, " hp ", rc.hp, " exposed ", rc.exposed, " reinforcements ", w._reinforcements.size())
	for e in w._reinforcements:
		if is_instance_valid(e):
			e.set_physics_process(false)
	# Attacks: standing still on the floor in front of it
	vtp(w._fc(0.3) + Vector3(sin(e_ang) * 12.0, 0, cos(e_ang) * 12.0), 0)
	await wait(0.3)
	Game.health = Game.max_health
	rc._set_state("idle")
	rc._strike()
	await wait(0.9)
	aim_at(rc.body_position() + Vector3.DOWN * 3.0)
	await get_tree().physics_frame
	await shot("v17_strike")
	await wait(2.0)
	print("STRIKE health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	rc._stomp()
	await wait(1.1)
	aim_at(rc.body_position() + Vector3.DOWN * 3.0)
	await get_tree().physics_frame
	await shot("v18_stomp")
	await wait(2.4)
	print("STOMP health ", Game.max_health, " -> ", Game.health)
	# Jump the next shockwave: wait until it is close, then jump for real
	Game.health = Game.max_health
	rc._stomp()
	var jumped := false
	var tj := 0.0
	while tj < 4.0:
		await get_tree().physics_frame
		tj += get_physics_process_delta_time()
		for wv in rc._waves:
			var cc: Vector3 = wv[3]
			var dd := Vector2(w.player.global_position.x - cc.x, w.player.global_position.z - cc.z).length()
			if jumped and tj < 4.0 and absf(dd - wv[1] * 0.975) < 3.0:
				print("  WAVE gap %.2f  player y %.2f  floor_y %.2f  on_floor %s  vy %.2f" % [dd - wv[1] * 0.975, w.player.global_position.y, rc.floor_y, w.player.is_on_floor(), w.player.velocity.y])
			if not jumped and dd - wv[1] * 0.975 < 2.5 and dd - wv[1] * 0.975 > 0.0:
				jumped = true
				print("  JUMP at gap ", dd - wv[1] * 0.975, " controls ", w.player.controls_enabled)
				Input.action_press("jump")
				await get_tree().physics_frame
				Input.action_release("jump")
				await shot("v18b_wave_close")
	print("STOMP jumped health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	rc._sweep()
	await wait(1.6)
	aim_at(rc.body_position() + Vector3.DOWN * 3.0)
	await get_tree().physics_frame
	await shot("v19_sweep")
	await wait(3.2)
	print("SWEEP health ", Game.max_health, " -> ", Game.health)
	# Jump the next sweep beam when it is about to reach Jax
	Game.health = Game.max_health
	rc._set_state("idle")
	await wait(0.2)
	rc._sweep()
	var bj := false
	var tb := 0.0
	while tb < 4.6:
		await get_tree().physics_frame
		tb += get_physics_process_delta_time()
		if bj or rc._beams.is_empty() or rc._state_t < 0.9:
			continue
		var rel: Vector3 = w.player.global_position - rc._beam_pivot.global_position
		var pa := atan2(rel.x, rel.z)
		for k in rc._beams.size():
			var ba2: float = rc._beam_pivot.rotation.y + k * PI
			var ahead := wrapf(pa - ba2, -PI, PI)
			if not bj and ahead > 0.0 and ahead < 0.26:
				bj = true
				print("  SWEEP jump, beam ", ahead, " rad away")
				Input.action_press("jump")
				await get_tree().physics_frame
				Input.action_release("jump")
				await shot("v19b_beam_close")
	await wait(0.5)
	print("SWEEP jumped health ", Game.max_health, " -> ", Game.health)
	rc._close()
	for pt3 in rc.ports():
		pt3.hack_done(w.player)
	await wait(0.4)
	rc.take_damage(1450, w.player.global_position, "bolt")
	await wait(1.0)
	print("REC phase ", rc.phase, " hp ", rc.hp)
	for pt4 in rc.ports():
		pt4.hack_done(w.player)
	await wait(0.4)
	rc.take_damage(9000, w.player.global_position, "bolt")
	await wait(3.6)
	aim_at(rc.body_position() + Vector3.DOWN * 3.0)
	await get_tree().physics_frame
	await shot("v20_down")
	await skip()
	await wait(5.0)
	log_state("receiver beaten")
	print("PARTY ", Game.flags.has("party"), " lanterns lit ", w.lanterns[0].visible, " player at ", w.player.global_position, " seal ", w.arena_seal.visible)
	await shot("v21_party")
	vtp(w.markers["npc_rina"].global_position + Vector3(0, 0.3, 4), 0)
	aim_at(w.markers["npc_rina"].global_position + Vector3(0, 1.5, 0))
	await wait(0.6)
	await shot("v22_party_rina")
	w._talk_ilsa(); await skip()
	w._talk_korr(); await skip()
	w._talk_rina(); await wait(0.3); await shot("v23_final_talk"); await skip()
	await wait(6.0)
	await shot("v24_credits")
	print("CREDITS up ", w._credits != null)
	w._credits_skip = true
	await wait(1.0)
	await shot("v25_end_panel")
	log_state("series end")
	print("SERIES complete ", Game.flags.has("series_complete"), " sides ", w._sides_done(), " / ", QuestData_sides())
	w.close_credits()
	await wait(0.5)
	print("CONTROLS after credits ", w.player.controls_enabled, " mouse ", Input.mouse_mode)
	w._talk_rina(); await skip()
	w.menus.open("map"); await wait(0.5); await shot("v26_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("v27_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("v28_shop"); w.menus.close()
	Game.save_game()
	print("SAVE OK")
	# Reload: the party state restores from the save
	Game.load_game()
	get_tree().change_scene_to_file("res://scenes/haven.tscn")
	await wait(4.0)
	w = get_tree().current_scene
	print("RELOAD scene ", w.name, " party ", Game.flags.has("party"), " lanterns ", w.lanterns[0].visible, " receiver dead ", w.receiver._dead, " gate open ", w.gate["body"].collision_layer == 0)
	await shot("v29_reload")
	# The Tuppence can take Jax to Mossgate
	vtp(w.ship_root.global_position + Vector3(0, 0.3, -11), PI)
	w._travel("verdance")
	await wait(5.0)
	print("SCENE AFTER TRAVEL: ", get_tree().current_scene.name, " location ", Game.location)
	await shot("v30_mossgate")
	print("HAVEN TEST DONE")

func QuestData_sides() -> int:
	return preload("res://scripts/quests.gd").SIDE_QUESTS.size()


# ================================================================== Episode 11: Vesper
const QUESTS_BEFORE_VESPER := ["homecoming", "signal_boost", "repossession", "final_notice", "lost_parcels", "bailiff"]

func vsp(p: Vector3, facing: float):
	if p.y == 0:
		p.y = Stormfront.height_at(p.x, p.z) + 0.3
	w.player.respawn(p, facing)

func vesper_setup(extra: Array, flags: Array) -> void:
	Game.new_game()
	for q in QUESTS_BEFORE_HAVEN + QUESTS_BEFORE_VESPER + extra:
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	for f in ["series_complete", "uplink", "tether"] + flags:
		Game.flags[f] = true
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]:
		Game.give_weapon(wpn)
	Game.upgrades["uplink"] = 1
	Game.level = 27
	Game.max_health = 430.0
	Game.health = 430.0
	Game.credits = 5000
	Game.in_menu = false

## A real glide: stand on a vent, jump and hold jump; the glider opens, the updraft lifts Jax.
## Then steer to land_at and let go of jump above it. Returns [peak y, saw updraft, landed, distance].
func glide_ride(vent: Updraft, land_at: Vector3, label: String) -> Array:
	var vp: Vector3 = vent.global_position
	calm_near(vp, 60.0)
	w._bolt_t = 99.0
	vsp(Vector3(vp.x, vp.y + 0.4, vp.z), 0)
	await wait(0.4)
	aim_at(land_at + Vector3.UP * 2.0)
	Input.action_press("jump")
	var peak := -999.0
	var saw := false
	var t := 0.0
	var top := vp.y + vent.height
	while t < 9.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		peak = maxf(peak, w.player.global_position.y)
		if w.player.in_updraft:
			saw = true
		if w.player.global_position.y > top - 3.5 and t > 1.0:
			break
	print("  GLIDE %s: rose to %.1f (vent base %.1f, top %.1f, land %.1f) in %.1fs, in_updraft %s gliding %s" % [label, peak, vp.y, top, land_at.y, t, saw, w.player.gliding])
	await shot("glide_" + label)
	# Steer to the landing spot
	aim_at(land_at)
	Input.action_press("move_forward")
	t = 0.0
	var released := false
	while t < 8.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		aim_at(land_at)
		var hd: float = Vector2(w.player.global_position.x - land_at.x, w.player.global_position.z - land_at.z).length()
		if hd < 1.4 and not released:
			released = true
			Input.action_release("jump")
			Input.action_release("move_forward")
		if w.player.is_on_floor() and t > 0.3:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await wait(0.4)
	var dist: float = w.player.global_position.distance_to(land_at)
	print("  GLIDE %s landed %s at %s, %.1f m from target, y %.1f vs %.1f" % [label, w.player.is_on_floor(), w.player.global_position, dist, w.player.global_position.y, land_at.y])
	return [peak, saw, w.player.is_on_floor(), dist]

func break_gen(g: ShieldGenerator, label: String) -> void:
	var gp: Vector3 = g.global_position + Vector3.UP * 1.0
	var away := Vector3(1, 0, 0.4)
	vsp(Vector3(gp.x + away.x * 7.0, gp.y + 0.6, gp.z + away.z * 7.0), 0)
	await wait(0.3)
	var h0: float = g.hp
	await fire_weapon_at("blaster", gp, 0.8)
	await wait(0.5)
	print("  %s real shots hp %.0f -> %.0f" % [label, h0, g.hp])
	if not g.broken:
		g.take_damage(9999, w.player.global_position, "bolt")
	await wait(0.3)

func vesper_test():
	vesper_setup([], ["haven_intro", "party"])
	Game.location = "haven"
	get_tree().change_scene_to_file("res://scenes/haven.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(3.0)
	await skip()
	print("RINA marker ", w.npcs["rina"].marker_check.call())
	vtp(w.markers["npc_rina"].global_position + Vector3(0, 0.3, 3), 0)
	await wait(0.3)
	w._talk_rina(); await wait(0.3); await shot("w01_parcel"); await skip()
	log_state("parcel")
	w._on_ship_hatch(); await wait(0.3)
	var first_opt: String = w.dialogue.choice_box.get_child(0).text if w.dialogue._choosing else "(no choice yet)"
	await skip()
	print("HATCH first option: ", first_opt, "  scene now ", get_tree().current_scene.name)
	await wait(5.0)
	await fly_past()
	w = get_tree().current_scene
	print("SCENE: ", w.name, " location ", Game.location)
	await wait(2.0)
	await shot("w02_intro")
	await skip()
	log_state("vesper intro")
	await wait(1.0)
	await shot("w03_landing")
	var st: Vector3 = w.markers["station"].global_position
	vsp(Vector3(st.x + 8, 0, st.z + 8), 0)
	aim_at(st + Vector3.UP * 2.0)
	await wait(0.8)
	await shot("w04_station")
	print("HOLLIS marker ", w.npcs["hollis"].marker_check.call())
	vsp(w.markers["npc_hollis"].global_position + Vector3(0, 0.3, 2.5), 0)
	await wait(0.3)
	w._talk_hollis(); await wait(0.3); await shot("w05_hollis"); await skip()
	log_state("glider")
	print("GLIDER flag ", Game.flags.has("glider"), " fall %.2f speed %.2f" % [w.player.glide_fall_speed(), w.player.glide_speed()])
	# Gliding without a vent: sink slowly
	vsp(Vector3(-100, 0, 100), 0)
	await wait(0.3)
	var y0: float = w.player.global_position.y
	w.player.global_position.y += 12.0
	w.player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	Input.action_press("jump")
	await wait(1.6)
	var fall_glide: float = w.player.velocity.y
	await shot("w06_glide_open")
	print("GLIDE plain: gliding ", w.player.gliding, " vy %.2f, glider visible %s, dropped %.1f m in 1.6 s" % [fall_glide, w.player._glider.visible, y0 + 12.0 - w.player.global_position.y])
	Input.action_release("jump")
	await wait(2.0)
	print("GLIDE released: gliding ", w.player.gliding, " on floor ", w.player.is_on_floor())
	# Mast training vent: up to the deck for real
	var mv: Updraft = w.vents[0]
	var r := await glide_ride(mv, w.mast_deck, "mast")
	await wait(0.6)
	log_state("mast deck")
	print("MAST stage done ", Game.is_quest_done("stormwatch"), " lightning_rods active ", Game.is_quest_active("lightning_rods"))
	if not Game.is_quest_done("stormwatch"):
		print("MAST fallback: teleport to deck")
		vsp(w.mast_deck + Vector3.UP * 0.3, 0)
		await wait(1.0)
	await skip()
	# Wren and the sondes
	vsp(w.markers["npc_wren"].global_position + Vector3(0, 0.3, 2.5), 0)
	await wait(0.3)
	print("WREN marker ", w.npcs["wren"].marker_check.call())
	w._talk_wren(); await wait(0.3); await shot("w07_wren"); await skip()
	log_state("sondes given")
	# Sonde 0 on the mast deck: a real interact press
	vsp(w.sondes[0].global_position + Vector3(0.8, 0.3, 0.8), 0)
	aim_at(w.sondes[0].global_position)
	await wait(0.4)
	await shot("w08_sonde")
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	await wait(0.3)
	print("SONDE 0 taken ", Game.flags.has("sonde_0"), " counter ", Game.quests["stray_sondes"]["counter"])
	# Pinnacle 0 by its vent
	var pv: Updraft = w.vents[4]
	var r2 := await glide_ride(pv, w.sondes[2].global_position + Vector3(1.2, 0, 1.2), "pinnacle")
	print("PINNACLE glide ok ", r2[2], " dist ", r2[3])
	for i in [1, 2, 3, 4]:
		if not Game.flags.has("sonde_%d" % i):
			vsp(w.sondes[i].global_position + Vector3(0.8, 0.3, 0.8), 0)
			await wait(0.3)
			w._take_sonde(i)
	print("SONDES all ", Game.at_stage("stray_sondes", 1))
	w._talk_wren(); await skip()
	print("SONDES done ", Game.is_quest_done("stray_sondes"), " glider rank ", Game.upgrades.get("glider", 0), " fall %.2f speed %.2f" % [w.player.glide_fall_speed(), w.player.glide_speed()])
	# Lightning on the open flats
	vsp(Vector3(-60, 0, 40), 0)
	calm_near(w.player.global_position, 40.0)
	await wait(0.4)
	print("FLATS on_flats ", Stormfront.on_flats(w.player.global_position))
	Game.health = Game.max_health
	w._bolt_t = 0.0
	await wait(0.6)
	await shot("w09_lightning_ring")
	await wait(1.4)
	print("BOLT standing health ", Game.max_health, " -> ", Game.health)
	Game.health = Game.max_health
	w._bolt_t = 0.0
	await wait(0.3)
	aim_at(w.player.global_position + Vector3(20, 1.5, 0))
	Input.action_press("move_forward")
	await wait(1.5)
	Input.action_release("move_forward")
	print("BOLT running health ", Game.max_health, " -> ", Game.health)
	# The Needle by its vent, then the other two anchors
	var nv: Updraft = w.vents[1]
	var nc: Vector2 = Stormfront.NEEDLE
	var r3 := await glide_ride(nv, w._on_top(nc + Vector2(0, -6), nc), "needle")
	print("NEEDLE glide landed ", r3[2], " on top ", w.player.global_position.y > Stormfront.top_at(nc) - 0.5)
	await wait(0.4)
	aim_at(w.anchors[0]["top"])
	await wait(0.3)
	await shot("w10_needle")
	for i in 3:
		var c: Vector2 = Stormfront.ANCHORS[i]
		if i > 0:
			vsp(w._on_top(c + Vector2(-6, 0), c, 0.4), 0)
			await wait(0.3)
		kill_near(w.taps[i].global_position, 16.0)
		await break_gen(w.taps[i], "TAP %d" % i)
		print("TAP ", i, " broken ", w.taps[i].broken, " flag ", Game.flags.has("tap_%d" % i))
		if i == 1:
			await wait(0.6)
			aim_at(w.anchors[1]["top"])
			await shot("w11_anchor_awake")
		await skip()
	await wait(0.6)
	await skip()
	log_state("anchors")
	print("RODS done ", Game.is_quest_done("lightning_rods"), " boarding active ", Game.is_quest_active("boarding_party"))
	# Corsair Rock: up the ramp on foot
	var rb: Vector2 = Stormfront.RAMPS[1][1]
	var ra: Vector2 = Stormfront.RAMPS[1][0]
	vsp(Vector3(rb.x, 0, rb.y), 0)
	calm_near(w.player.global_position, 60.0)
	await wait(0.3)
	aim_at(Vector3(ra.x, Stormfront.height_at(ra.x, ra.y) + 1.5, ra.y))
	Input.action_press("move_forward")
	var tw := 0.0
	while tw < 7.0:
		await wait(0.25)
		tw += 0.25
		aim_at(Vector3(ra.x, Stormfront.height_at(ra.x, ra.y) + 1.5, ra.y))
	Input.action_release("move_forward")
	print("RAMP walk ended at ", w.player.global_position, " ground ", Stormfront.height_at(w.player.global_position.x, w.player.global_position.z))
	var dk: Vector3 = w.markers["dock"].global_position
	vsp(dk + Vector3(-14, 0, 0), 0)
	await wait(1.0)
	print("DOCK alarm ", Game.flags.has("dock_alarm"), " garrison ", w._alive_dock())
	aim_at(w.squall_queen.global_position)
	await wait(0.3)
	await shot("w12_corsair")
	await skip()
	for i in 3:
		calm_near(w.clamps[i].global_position, 30.0)
		await break_gen(w.clamps[i], "CLAMP %d" % i)
	await wait(1.0)
	await shot("w13_queen_loose")
	log_state("clamps")
	kill_near(dk, 50.0)
	await wait(1.0)
	await skip()
	log_state("dock clear")
	print("KORR visible ", w.npcs["korr"].visible, " marker ", w.npcs["korr"].marker_check.call(), " verdict ", w.verdict != null)
	vsp(w.markers["npc_korr"].global_position + Vector3(0, 0.3, 2.5), 0)
	await wait(0.3)
	w._talk_korr(); await wait(0.3); await shot("w14_korr"); await skip()
	log_state("korr")
	w._talk_korr(); await skip()
	print("QM active ", Game.is_quest_active("quartermaster"))
	# Gallows Mesa by its vent, then the Quartermaster
	var gv: Updraft = w.vents[7]
	var gc: Vector2 = Stormfront.GALLOWS
	calm_near(w._on_top(gc, gc), 30.0)
	var r4 := await glide_ride(gv, w._on_top(gc + Vector2(0, -6), gc), "gallows")
	print("GALLOWS glide landed ", r4[2], " on top ", w.player.global_position.y > Stormfront.top_at(gc) - 0.5)
	await wait(0.3)
	await shot("w15_gallows")
	var qm = w.markers.get("quartermaster")
	if qm:
		await fire_weapon_at("blaster", qm.global_position + Vector3.UP, 0.5)
		kill_near(w._on_top(gc, gc), 20.0)
	await wait(1.0)
	await skip()
	vsp(w.markers["npc_korr"].global_position + Vector3(0, 0.3, 2.5), 0)
	await wait(0.3)
	w._talk_korr(); await skip()
	print("QM done ", Game.is_quest_done("quartermaster"))
	# Records
	for id in ["pad_vs_station", "pad_vs_needle", "pad_vs_dock", "pad_vs_eye"]:
		print("PAD ", id, " in DATAPADS ", preload("res://scripts/quests.gd").DATAPADS.has(id))
	w.menus.open("map"); await wait(0.5); await shot("w16_map"); w.menus.close()
	w.menus.open("journal"); await wait(0.3); await shot("w17_journal"); w.menus.close()
	w.menus.open("shop"); await wait(0.3); await shot("w18_shop"); w.menus.close()
	# The Eye from the rim
	var ey: Vector3 = w.markers["eye"].global_position
	vsp(ey + Vector3(cos(Stormfront.eye_entry_angle()) * 14.0, 0, sin(Stormfront.eye_entry_angle()) * 14.0), 0)
	aim_at(w._fe(6.0))
	await wait(0.6)
	await shot("w19_eye_far")
	Game.save_game()
	log_state("vesper end")
	print("VESPER TEST DONE")

func vesper_boss_test():
	vesper_setup(["return_to_sender", "stormwatch", "lightning_rods", "boarding_party", "stray_sondes", "quartermaster"],
		["vesper_intro", "glider", "tap_0", "tap_1", "tap_2", "clamp_0", "clamp_1", "clamp_2", "dock_clear", "quartermaster_dead", "sonde_0", "sonde_1", "sonde_2", "sonde_3", "sonde_4"])
	Game.start_quest("eye_of_the_storm", false)
	Game.location = "vesper"
	get_tree().change_scene_to_file("res://scenes/vesper.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(2.0)
	print("SCENE: ", w.name, " korr ", w.npcs["korr"].visible, " queen ", w.squall_queen.visible, " taps ", w._taps_down())
	var ey: Vector3 = w.markers["eye"].global_position
	vsp(ey, 0)
	await wait(1.0)
	log_state("eye reached")
	var ea: float = Stormfront.eye_entry_angle()
	vsp(w._fe(0.3) + Vector3(cos(ea) * 18.0, 0, sin(ea) * 18.0), 0)
	await wait(2.5)
	print("VEX talk ", w.dialogue.active)
	await shot("x01_vex")
	await skip()
	await wait(2.0)
	var th: Thunderhead = w.thunderhead
	aim_at(th.core_position())
	await wait(0.3)
	await shot("x02_thunderhead")
	print("TH active ", th.active, " state ", th._state, " hp ", th.hp, " seal ", w.arena_seal.visible, " shield ", th.shield)
	# From below: armoured
	Game.health = Game.max_health
	var h0: float = th.hp
	await fire_weapon_at("blaster", th.body_position(), 0.8)
	await wait(0.4)
	th.take_damage(300, w.player.global_position, "bolt")
	print("TH from below hp ", h0, " -> ", th.hp, " player_above ", th.player_above())
	# Ride an Eye vent up above it, for real
	var best: Updraft = w.eye_vents[0]
	for v in w.eye_vents:
		if v.global_position.distance_to(th.body_position()) > best.global_position.distance_to(th.body_position()):
			best = v
	th._set_state("idle")
	var vp: Vector3 = best.global_position
	vsp(Vector3(vp.x, vp.y + 0.4, vp.z), 0)
	await wait(0.3)
	Input.action_press("jump")
	var peak := 0.0
	var t := 0.0
	var saw := false
	while t < 6.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		peak = maxf(peak, w.player.global_position.y)
		saw = saw or w.player.in_updraft
		if w.player.global_position.y > th.top_y() + 3.0:
			break
	print("EYE VENT rose to %.1f, hull top %.1f, in_updraft %s, above %s" % [peak, th.top_y(), saw, th.player_above()])
	aim_at(th.core_position())
	await get_tree().physics_frame
	await shot("x03_above")
	var h1: float = th.hp
	await fire_weapon_at("blaster", th.core_position(), 0.8)
	await wait(0.3)
	print("TH from above (blaster) hp ", h1, " -> ", th.hp, " above ", th.player_above())
	h1 = th.hp
	await fire_weapon_at("seeker", th.core_position(), 0.12)
	await wait(1.2)
	print("TH from above (seeker) hp ", h1, " -> ", th.hp)
	Input.action_release("jump")
	await wait(2.5)
	# Lightning: standing on the floor
	vsp(w._fe(0.3) + Vector3(cos(ea + 1.0) * 10.0, 0, sin(ea + 1.0) * 10.0), 0)
	await wait(0.3)
	Game.health = Game.max_health
	th._set_state("idle")
	th._bolts()
	await wait(0.6)
	await shot("x04_bolts")
	await wait(2.6)
	print("BOLTS standing health ", Game.max_health, " -> ", Game.health)
	# Gale: standing in the cone
	Game.health = Game.max_health
	th._set_state("idle")
	th._gust()
	await wait(0.9)
	aim_at(th.body_position())
	await get_tree().physics_frame
	await shot("x05_gust_aim")
	var pv0: Vector3 = w.player.global_position
	await wait(1.4)
	print("GUST standing health ", Game.max_health, " -> ", Game.health, " pushed ", pv0.distance_to(w.player.global_position))
	# Sidestep the gale
	vsp(w._fe(0.3) + Vector3(cos(ea + 1.0) * 10.0, 0, sin(ea + 1.0) * 10.0), 0)
	await wait(0.3)
	Game.health = Game.max_health
	th._set_state("idle")
	th._gust()
	await wait(0.6)
	var side: Vector3 = (th.body_position() - w.player.global_position).cross(Vector3.UP).normalized()
	aim_at(w.player.global_position + side * 10.0 + Vector3.UP * 1.5)
	Input.action_press("move_forward")
	await wait(1.4)
	Input.action_release("move_forward")
	await wait(0.4)
	print("GUST sidestep health ", Game.max_health, " -> ", Game.health)
	# Choke a vent
	th._set_state("idle")
	th._choke()
	await wait(0.6)
	var off := 0
	for v in w.eye_vents:
		if not v.active:
			off += 1
	await shot("x06_choke")
	print("CHOKE vents off ", off)
	# Phases
	th._set_state("idle")
	th.hp = th.max_hp * 0.66 + 10.0
	vsp(Vector3(vp.x, vp.y + 0.4, vp.z), 0)
	for v in w.eye_vents:
		v.set_active(true)
	await wait(0.3)
	Input.action_press("jump")
	await wait(2.5)
	th.take_damage(200, w.player.global_position, "bolt")
	await wait(1.0)
	print("TH phase ", th.phase, " hp ", th.hp, " reinforcements ", w._reinforcements.size(), " above ", th.player_above())
	for e in w._reinforcements:
		if is_instance_valid(e):
			e.set_physics_process(false)
	th.hp = th.max_hp * 0.33 + 10.0
	th.take_damage(200, w.player.global_position, "bolt")
	await wait(1.0)
	print("TH phase ", th.phase, " hp ", th.hp)
	th.take_damage(99999, w.player.global_position, "bolt")
	Input.action_release("jump")
	await wait(4.0)
	aim_at(th.wreck_position())
	await get_tree().physics_frame
	await shot("x07_down")
	await skip()
	await wait(4.0)
	await shot("x08_stormbreak")
	await skip()
	log_state("stormbreak")
	print("STORMBREAK flag ", Game.flags.has("stormbreak"), " rain ", w.rain.emitting, " seal ", w.arena_seal.visible, " eye stage ", Game.quest_stage("eye_of_the_storm"))
	await wait(4.0)
	var st: Vector3 = w.markers["station"].global_position
	vsp(Vector3(st.x + 8, 0, st.z + 8), 0)
	aim_at(st + Vector3.UP * 2.0)
	await wait(1.0)
	await shot("x09_clear_sky")
	vsp(w.markers["npc_hollis"].global_position + Vector3(0, 0.3, 2.5), 0)
	await wait(0.3)
	print("HOLLIS marker ", w.npcs["hollis"].marker_check.call())
	w._talk_hollis(); await wait(0.3); await shot("x10_final_talk"); await skip()
	await wait(2.0)
	await shot("x11_end_panel")
	log_state("episode end")
	print("EPISODE done ", Game.flags.has("vesper_done"), " eye done ", Game.is_quest_done("eye_of_the_storm"), " sides ", w._sides_done(), " / ", QuestData_sides())
	w.close_end_panel()
	await wait(0.5)
	print("CONTROLS after end ", w.player.controls_enabled)
	w._talk_hollis(); await skip()
	w._talk_korr(); await skip()
	w._talk_wren(); await skip()
	Game.save_game()
	Game.load_game()
	get_tree().change_scene_to_file("res://scenes/vesper.tscn")
	await wait(4.0)
	w = get_tree().current_scene
	print("RELOAD scene ", w.name, " stormbreak ", Game.flags.has("stormbreak"), " rain ", w.rain.emitting, " wrecked ", w.thunderhead._dead)
	await shot("x12_reload")
	vsp(w.ship_root.global_position + Vector3(0, 0.3, -11), PI)
	w._travel("haven")
	await wait(5.0)
	print("SCENE AFTER TRAVEL: ", get_tree().current_scene.name, " location ", Game.location)
	print("VESPER BOSS TEST DONE")

func vglide_test():
	vesper_setup(["return_to_sender", "stormwatch"], ["vesper_intro", "glider"])
	Game.start_quest("lightning_rods", false)
	Game.location = "vesper"
	get_tree().change_scene_to_file("res://scenes/vesper.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(2.0)
	for i in w.vents.size():
		var v: Updraft = w.vents[i]
		var vp: Vector3 = v.global_position
		calm_near(vp, 60.0)
		vsp(Vector3(vp.x, vp.y + 0.4, vp.z), 0)
		await wait(0.4)
		Input.action_press("jump")
		var t := 0.0
		var nxt := 0.0
		var peak := -99.0
		while t < 7.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			peak = maxf(peak, w.player.global_position.y)
			if t > nxt:
				nxt += 0.5
				var pp: Vector3 = w.player.global_position
				print("  vent %d t %.1f y %.1f hd %.2f up %s gl %s floor %s vy %.1f lift %.2f hp %.0f" % [i, t, pp.y, Vector2(pp.x - vp.x, pp.z - vp.z).length(), w.player.in_updraft, w.player.gliding, w.player.is_on_floor(), w.player.velocity.y, w.player.updraft_lift(), Game.health])
		Input.action_release("jump")
		print("VENT %d base %.1f height %.1f peak %.1f" % [i, vp.y, v.height, peak])
		await wait(2.0)
	print("VGLIDE DONE")

## Flies a whole run the way a player would: turning the stick onto the nearest threat's lead point or the goal, holding
## the trigger, locking missiles, burning when far and rolling when warned. idle = does nothing at all.
func fly_leg(leg: String, active: bool, tag: String, limit := 640.0) -> void:
	Game.flags["flight_leg"] = leg
	get_tree().change_scene_to_file("res://scenes/flight.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	var t := 0.0
	var last := -2
	var stage_t := 0.0
	var lock_for := 0.0
	var worst := 100.0
	var out := Vector3.INF
	while w.state in ["intro", "fly", "dead"] and t < limit:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		stage_t += d
		worst = minf(worst, w.hull)
		if OS.get_environment("CC_TRACE") != "" and int(t) % 20 == 0 and int(t) != int(t - d) and w.stage.get("do", "") == "strike":
			for h in w.hulks:
				if h.armed and h.kind != "verdict":
					var bits := []
					for p in h.parts:
						if p.kind != "turret":
							bits.append("%s %d d%d" % [p.kind, int(p.hp), int(h.part_pos(p).distance_to(w.ship_pos()))])
					print("  TRACE %d foes %d goal %d speed %d %s" % [int(t), w.foes.size(), int(w.goal.global_position.distance_to(w.ship_pos())), int(w.speed), bits])
		if OS.get_environment("CC_TRACE") != "" and int(t) % 20 == 0 and int(t) != int(t - d) and w.stage.get("do", "") == "locks":
			print("  TRACE %d at %s speed %d hull %d; locks %s; guards %s" % [int(t), w.ship_pos().round(), int(w.speed), int(w.hull),
				w.things.map(func(q): return "%d hp %d m%s" % [int(q["hp"]), int(q["at"].distance_to(w.ship_pos())), " done" if q["done"] else ""]),
				w.foes.map(func(f): return "%s %d hp %d m%s" % [f.kind, int(f.hp), int(f.global_position.distance_to(w.ship_pos())), " awake" if f.awake else ""])])
		if w.stage_i != last:
			if last >= 0:
				print("  STAGE %s %d %s took %d hull %d shield %d" % [tag, last, w.data["stages"][last]["do"], int(stage_t), int(w.hull), int(w.shield)])
			last = w.stage_i
			stage_t = 0.0
		if not active or w.state != "fly":
			continue
		var here: Vector3 = w.ship_pos()
		if stage_t > 90.0 and fmod(stage_t, 15.0) < d:
			print("  SLOW %s %s %.0f s: ship %s goal %.0f m off, speed %.0f, things left %d, awake %d, rock %d" % [tag, w.stage.get("do", ""), stage_t, here.round(), here.distance_to(w.goal.global_position), w.vel.length(),
				w.things.filter(func(q): return not q["done"]).size(), w.foes.filter(func(q): return q.awake).size(), w.rock_near(here + w.vel * 0.8, 16.0)])
		var aim := Vector3.INF
		var bd := 1e9
		for f in w.foes:
			if f.awake or w.stage.get("do", "") == "wave":
				var q: float = f.global_position.distance_to(here)
				if q < bd:
					bd = q
					aim = w.lead_point(f.global_position, f.vel)
		var doing: String = w.stage.get("do", "")
		var far := aim != Vector3.INF and bd > 700.0
		if doing in ["reach", "gate"] or (doing in ["collect", "locks"] and (aim == Vector3.INF or bd > 260.0)) or (doing == "strike" and (aim == Vector3.INF or bd > 70.0)):
			aim = w.goal.global_position
			if doing == "strike":
				# In a run: straight at it, off to one side before hitting it, out to where there is room to turn, and in again
				if here.distance_to(aim) < 130.0 and out == Vector3.INF:
					var side: Vector3 = w.look.x * (1.0 if randf() < 0.5 else -1.0)
					out = aim + (w.forward() + side * 0.6 + Vector3.UP * 0.5).normalized() * 520.0
				if out != Vector3.INF:
					if here.distance_to(aim) > 400.0 or here.distance_to(out) < 90.0:
						out = Vector3.INF
					else:
						aim = out
			far = here.distance_to(aim) > 420.0
		if aim == Vector3.INF:
			aim = here + w.forward() * 100.0
		var r: int = w.rock_near(here + w.vel * 0.8, 16.0)
		if r >= 0:
			aim = here + (here + w.vel * 0.8 - w.rock_pos[r]).normalized() * 100.0 + w.forward() * 40.0
		var l: Vector3 = Transform3D(w.look, here).affine_inverse() * aim
		var want := Vector2(l.x, l.y).limit_length(1.0) if l.z > 0.0 else Vector2(atan2(l.x, -l.z), atan2(l.y, -l.z)) * 2.4
		w.stick = want.limit_length(1.0)
		if far and w.boost > 30.0: Input.action_press("sprint")
		else: Input.action_release("sprint")
		if doing in ["collect"] and here.distance_to(w.goal.global_position) < 140.0: Input.action_press("move_back")
		else: Input.action_release("move_back")
		Input.action_press("fire")
		lock_for += d
		if lock_for < 1.5 and w.missiles > 0: Input.action_press("aim")
		else: Input.action_release("aim")
		if lock_for > 1.8: lock_for = 0.0
		if w.hud.warn > 0.0 and w._roll_cd <= 0.0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
	for a in ["sprint", "move_back", "fire", "aim", "jump"]:
		Input.action_release(a)
	print("FLIGHT %s done: state %s stage %d/%d downed %d resets %d worst hull %d time %d" % [tag, w.state, w.stage_i + 1, w.data["stages"].size(), w.downed, w.resets, int(worst), int(t)])

# ================================================================== Episode 13: Jubilee
func jsp(at: Vector3) -> void:
	w.player.leave_rail()
	w.player.global_position = at + Vector3.UP * 0.4
	w.player.velocity = Vector3.ZERO
	w.player._clear_motion()

## Jumps onto a rail near its start and rides it, hopping the barriers, until it lets go. Returns seconds ridden.
func grind(r: GrindRail, from := 3.0, limit := 60.0) -> float:
	var p: Player = w.player
	jsp(r.at(from) + Vector3.UP * 1.2)
	p.velocity = r.along(from) * 8.0
	var t := 0.0
	var on := 0.0
	var hurt0: float = Game.health
	while t < limit:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if p.rail == r:
			on += 1.0 / 60.0
			for b in r.blocks:
				var gap: float = (b[0] - p.rail_s) * signf(p.rail_v)
				if b[2] and gap > 0.0 and gap < absf(p.rail_v) * 0.28 and p._rail_y <= 0.0:
					Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
		elif on > 0.0 and not p.is_grinding():
			break
	print("RIDE ", r.name, " length ", int(r.length), " rode ", snappedf(on, 0.1) > 1.0, " took hits ", Game.health < hurt0 - 1.0, " ended near end ", p.global_position.distance_to(r.at(r.length)) < 14.0)
	return on

func jubilee_setup(quests: Array, flags: Array) -> void:
	vesper_setup(["return_to_sender", "stormwatch", "lightning_rods", "boarding_party", "eye_of_the_storm", "dead_letters", "returns_desk", "three_seals", "special_delivery", "the_last_post"] + quests,
		["vesper_intro", "vesper_done", "stormbreak", "glider", "postmark", "farthing_intro", "farthing_done", "farthing_free", "hall_open", "sorter_done", "seal_0", "seal_1", "seal_2", "sorter_met"] + flags)

func jubilee_test():
	jubilee_setup([], [])
	Game.location = "farthing"
	get_tree().change_scene_to_file("res://scenes/farthing.tscn")
	await wait(4.0)
	w = get_tree().current_scene
	w._on_ship_hatch(); await wait(0.3)
	print("TICKET ", Game.at_stage("golden_ticket", 0), " hatch says ", w.dialogue.choice_box.get_child(0).text if w.dialogue._choosing else "-")
	await skip()
	if get_tree().current_scene == w and not w._launching:
		w._travel("jubilee")
	await wait(4.0)
	await fly_past()
	w = get_tree().current_scene
	await wait(5.0)
	await skip()
	print("SCENE ", w.name, " ticket done ", Game.is_quest_done("golden_ticket"), " roll_up ", Game.quest_stage("roll_up"))
	await shot("ju01_arrive")
	w._talk_rina(); await wait(0.3); await skip()
	print("BOOTS ", Game.flags.has("rail_boots"), " stage ", Game.quest_stage("roll_up"))
	await grind(w.get_node("Practice"))
	await wait(1.5)
	print("PRACTISED stage ", Game.quest_stage("roll_up"))
	w._talk_rina(); await wait(0.3); await skip()
	print("BULBS quest ", Game.at_stage("three_bulbs", 0))
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type in ["goose", "skittle"] or e.global_position.y < 6.0 and not e.elite:
			e.queue_free()
	await wait(0.3)
	await grind(w.comet_rail, 6.0)
	await wait(1.6)
	print("CROWN landed ", w.player.is_on_floor(), " bulb away ", int(w.player.global_position.distance_to(w.bulbs["comet"]["at"])))
	w._take_bulb("comet")
	await grind(w.get_node("HomeRun"), 1.5)
	await wait(1.5)
	print("HOME at gate ", Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(Fairground.GATE) < 30.0)
	# The side rail can be leapt to from the coaster
	jsp(w.comet_rail.at(w.comet_rail.length * 0.44) + Vector3.UP * 1.0)
	w.player.yaw = atan2(-w.comet_rail.along(w.comet_rail.length * 0.44).x, -w.comet_rail.along(w.comet_rail.length * 0.44).z)
	w.player.velocity = w.comet_rail.along(w.comet_rail.length * 0.44) * 12.0
	await wait(0.5)
	var was: String = w.player.rail.name if w.player.rail else "none"
	Input.action_press("move_right"); Input.action_press("jump")
	await wait(0.1)
	Input.action_release("jump")
	await wait(0.6)
	Input.action_release("move_right")
	print("LEAP from ", was, " to ", w.player.rail.name if w.player.rail else "none")
	w.player.leave_rail()
	# The gallery: a shot about every three quarters of a second
	jsp(w._vp(Fairground.GALLERY) + Vector3(-3, 0, 0))
	await wait(0.3)
	w._start_gallery(); await wait(0.2); await skip()
	var g := 0.0
	while w.gallery["on"] and g < 60.0:
		await wait(0.75)
		g += 0.75
		for d in w.ducks:
			if d.visible and d.down <= 0.0 and d.value > 0 and randf() < 0.3:
				d.take_damage(5.0, w.player.global_position, "blaster")
				break
	print("GALLERY won ", Game.flags.has("gallery_won"))
	await skip()
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "skittle":
			e.queue_free()
	w._take_bulb("gallery")
	# The Helter-Skelter: every cup must meet the balcony below and the one above
	var ok := true
	for k in w.cups.size():
		var c: Array = w.cups[k]
		var lo: float = c[2] - 0.25
		var hi: float = c[3] - 0.25
		var below: float = 0.0 if k == 0 else 1.6 + k * 4.9 + 0.2
		var above: float = 1.6 + (k + 1) * 4.9 + 0.2
		if absf(lo - below) > 1.2 or absf(hi - above) > 1.2:
			ok = false
			print("CUP ", k, " lo ", lo, " below ", below, " hi ", hi, " above ", above)
	print("CUPS meet the balconies ", ok)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.type == "jack" and not e.elite:
			e.queue_free()
	var cup: AnimatableBody3D = w.cups[2][0]
	jsp(cup.global_position + Vector3.UP * 0.3)
	var y0: float = w.player.global_position.y
	var most := 0.0
	for i in 200:
		await get_tree().physics_frame
		most = maxf(most, absf(w.player.global_position.y - y0))
	print("CUP carries him ", most > 1.5, " still on ", w.player.global_position.distance_to(cup.global_position) < 2.5)
	w._take_bulb("helter")
	await grind(w.get_node("Slide"), 1.5)
	await wait(1.0)
	print("BULBS ", w._bulb_count(), " stage ", Game.quest_stage("three_bulbs"), " korr ", w.npcs["korr"].visible)
	w._talk_rina(); await wait(0.3); await skip()
	print("BIG TOP ", Game.at_stage("the_big_top", 0))
	# Side jobs
	w._talk_wren(); await wait(0.3); await skip()
	if not Game.quests.has("runaway_prizes"): Game.start_quest("runaway_prizes")
	await wait(0.3)
	var chased := 0.0
	for i in 6:
		while not Game.flags.has("prize_%d" % i) and chased < 120.0:
			var to: Vector3 = w.prizes[i]["node"].global_position - w.player.global_position
			if to.length() > 14.0:
				jsp(w.prizes[i]["node"].global_position + Vector3(10, 1, 0))
			else:
				w.player.global_position += (to * Vector3(1, 0, 1)).normalized() * 0.166
			await get_tree().physics_frame
			chased += 1.0 / 60.0
	print("PRIZES stage ", Game.quest_stage("runaway_prizes"))
	w._talk_wren(); await wait(0.3); await skip()
	w._talk_korr(); await wait(0.3); await skip()
	if not Game.quests.has("the_juggler"): Game.start_quest("the_juggler")
	w.markers["juggler"]._die()
	await wait(0.4)
	w._talk_korr(); await wait(0.3); await skip()
	print("SIDES ", Game.is_quest_done("runaway_prizes"), " ", Game.is_quest_done("the_juggler"))
	w._open_gate(); await wait(1.5)
	print("GATE open ", w.gate_body.collision_layer == 0, " stage ", Game.quest_stage("the_big_top"))
	await _wheel_fight()
	await wait(9.0); await skip()
	print("AFTER stage ", Game.quest_stage("the_big_top"), " free ", Game.flags.has("jubilee_free"))
	w._talk_rina(); await wait(0.3); await skip(); await wait(2.0)
	print("END panel ", w._end_panel != null, " done ", Game.flags.has("jubilee_done"))
	await shot("ju20_end")
	if w._end_panel: w.close_end_panel()
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/jubilee.tscn")
	await wait(4.0)
	w = get_tree().current_scene
	print("RELOAD gate ", w.gate_body.collision_layer == 0, " wheel retired ", w.wheel._dead)
	print("JUBILEE TEST DONE")

## Fights the Wheel the way it asks to be fought: ride the ring for the bells, then shoot the hub on a jackpot.
func _wheel_fight() -> void:
	jsp(w._vp(Fairground.BIGTOP) + Vector3(0, 0, 25.0))
	await wait(1.0); await skip(); await wait(0.5)
	var b: FortuneWheel = w.wheel
	print("WHEEL active ", b.active)
	var t := 0.0
	var jackpots := 0
	var seen := {}
	var last := ""
	var deaths := 0
	Game.weapons.append("blaster") if not Game.weapons.has("blaster") else null
	w.player.equip("blaster")
	while is_instance_valid(b) and not b._dead and t < 400.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if Game.health < Game.max_health * 0.3:
			Game.health = Game.max_health
			deaths += 1
		seen[b._state] = true
		if b._state == "jackpot" and last != "jackpot":
			jackpots += 1
			print("JACK ", jackpots, " at ", int(t), " hp ", int(b.hp))
		last = b._state
		for e in w._reinforcements:
			if is_instance_valid(e) and not e._dead and randf() < 0.01:
				e._die()
		var p: Player = w.player
		if b._state == "jackpot":
			if p.is_grinding(): p.leave_rail()
			aim_at(b.hub_position())
			Input.action_press("fire")
		else:
			Input.action_release("fire")
			if not p.is_grinding() and p.is_on_floor() or p.global_position.y < 1.5 and not p.is_grinding():
				jsp(w.ring_rail.at(randf() * w.ring_rail.length) + Vector3.UP * 0.9)
	Input.action_release("fire")
	print("WHEEL beaten ", b._dead, " jackpots ", jackpots > 2, " phases ", b.phase, " refills ", deaths, " time ", int(t), " saw ", seen.keys())

func jubileeboss_test():
	jubilee_setup(["golden_ticket", "roll_up", "three_bulbs"], ["jubilee_intro", "rail_boots", "bulb_comet", "bulb_gallery", "bulb_helter", "gallery_won", "top_open"])
	Game.quests["the_big_top"] = {"stage": 1, "done": false, "counter": 0}
	Game.location = "jubilee"
	Game.level = 36
	Game.has_position = false
	get_tree().change_scene_to_file("res://scenes/jubilee.tscn")
	await wait(4.0)
	w = get_tree().current_scene
	await _wheel_fight()
	print("JUBILEE BOSS DONE")

## Skips the space flight that has just begun, and waits for the landing.
func fly_past() -> void:
	w = get_tree().current_scene
	if w == null or w.name != "Flight":
		return
	w._skip_now()
	for i in 90:
		await wait(1.0)
		var now := get_tree().current_scene
		if now != null and now.name != "Flight":
			break
	await wait(3.0)
	w = get_tree().current_scene

func flight_test():
	Game.new_game()
	Game.in_menu = false
	var legs := ["verdance", "halcyon", "tessaly", "solenne", "embrys", "oriel", "kaldra", "meridian", "seren", "haven", "vesper", "patrol_oriel", "patrol_vesper"]
	if OS.get_environment("CC_LEGS") != "":
		legs = Array(OS.get_environment("CC_LEGS").split(","))
	for leg in legs:
		Game.level = 12
		await fly_leg(leg, true, leg)
		var t := 0.0
		while get_tree().current_scene != null and get_tree().current_scene.name == "Flight" and t < 60.0:
			await wait(1.0)
			t += 1.0
		await wait(1.0)
		print("ARRIVED ", leg, " at ", get_tree().current_scene.name if get_tree().current_scene else "nowhere", " location ", Game.location)
	# Doing nothing must never crash or lock up, and skipping must work
	await fly_leg("solenne", false, "idle", 60.0)
	w._skip_now()
	await wait(40.0)
	print("SKIPPED to ", get_tree().current_scene.name)
	print("FLIGHT TEST DONE")

func chars_test():
	Game.new_game()
	Game.in_menu = false
	var ps := PackedScene.new()
	var blank := Node3D.new()
	ps.pack(blank)
	get_tree().change_scene_to_packed(ps)
	await get_tree().process_frame
	await get_tree().process_frame
	var stage: Node3D = get_tree().current_scene
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.13, 0.14, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.8)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = e
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	stage.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 200, 0)
	fill.light_energy = 0.5
	stage.add_child(fill)
	var floor_m := Build.box(stage, Vector3(20, 0.1, 20), Build.mat(Color(0.2, 0.21, 0.25), 0.9), Vector3(0, -0.05, 0))
	floor_m.name = "Floor"
	var jax := Humanoid.new()
	stage.add_child(jax)
	jax.build({"hero": true, "glow": true, "backpack": true, "gauntlet": true})
	var g := Gear.blaster()
	jax.hand_r.add_child(g)
	g.rotation_degrees = Vector3(90, 0, 0)
	var rina := Humanoid.new()
	stage.add_child(rina)
	rina.position = Vector3(2.2, 0, 0)
	rina.build({"hero": true, "skin": Color(0.3, 0.6, 0.82), "fin": Color(0.2, 0.36, 0.62), "top": Color(0.93, 0.48, 0.16), "top2": Color(0.3, 0.26, 0.22), "pants": Color(0.3, 0.26, 0.22), "crest": "long", "lashes": true, "scale": 0.94})
	var pip := Pip.new()
	stage.add_child(pip)
	pip.position = Vector3(-1.3, 1.9, 0.3)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	cam.fov = 40
	await wait(0.5)
	var views := [["c01_front", Vector3(0, 1.3, 4.6), Vector3(0, 1.1, 0)], ["c02_side", Vector3(4.6, 1.3, 0.2), Vector3(0, 1.1, 0)], ["c03_back", Vector3(-0.5, 1.4, -4.6), Vector3(0, 1.1, 0)],
		["c04_face", Vector3(0.4, 2.0, 1.7), Vector3(0, 1.85, 0)], ["c05_pip", Vector3(-1.0, 2.0, 1.6), Vector3(-1.3, 1.85, 0.3)], ["c06_group", Vector3(0.5, 1.6, 6.5), Vector3(0.3, 1.1, 0)]]
	for v in views:
		cam.look_at_from_position(v[1], v[2])
		await wait(0.3)
		await shot(v[0])
	jax.speed = 7.0
	jax.aiming = true
	cam.look_at_from_position(Vector3(2.5, 1.5, 3.5), Vector3(0, 1.0, 0))
	await wait(0.6)
	await shot("c07_run_aim")
	jax.talking = true
	jax.speed = 0.0
	jax.aiming = false
	cam.look_at_from_position(Vector3(0.4, 2.0, 1.7), Vector3(0, 1.85, 0))
	await wait(0.35)
	await shot("c08_talk")
	# The glider, on a real Player
	var pl := Player.new()
	stage.add_child(pl)
	pl.position = Vector3(-4.0, 0.0, 0)
	await get_tree().process_frame
	pl.set_physics_process(false)
	pl.global_position = Vector3(-4.0, 0.0, 0)
	await wait(0.3)
	pl._glider.visible = true
	pl.model.gliding = true
	pl.model.grounded = false
	cam.current = true
	cam.look_at_from_position(Vector3(-4.0, 3.2, 5.0), Vector3(-4.0, 1.5, 0))
	await wait(0.3)
	await shot("c09_glider_back")
	cam.look_at_from_position(Vector3(-1.0, 2.0, -4.0), Vector3(-4.0, 1.5, 0))
	await wait(0.3)
	await shot("c10_glider_side")
	print("CHARS DONE")

# ================================================================== Episode 12
func farthing_open(done: Array, flags: Array, start: String) -> void:
	vesper_setup(["return_to_sender", "stormwatch", "lightning_rods", "boarding_party", "eye_of_the_storm", "stray_sondes", "quartermaster", "dead_letters"] + done, ["vesper_intro", "vesper_done", "stormbreak", "glider"] + flags)
	Game.level = 32
	Game.max_health = 500.0
	Game.health = 500.0
	if start != "":
		Game.start_quest(start, false)
	Game.location = "farthing"
	get_tree().change_scene_to_file("res://scenes/farthing.tscn")
	await get_tree().create_timer(0.5).timeout
	w = get_tree().current_scene
	await wait(2.0)

func fsp(p: Vector3, facing := 0.0) -> void:
	w.player.global_position = p + Vector3.UP * 0.3
	w.player.velocity = Vector3.ZERO
	w.player._clear_motion()

func press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame

func calm(on: bool) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set_physics_process(not on)

func farthing_test():
	# The hook: Vesper's ending calls Jax home, and Rina sends him on
	vesper_setup(["return_to_sender", "stormwatch", "lightning_rods", "boarding_party", "eye_of_the_storm"], ["vesper_intro", "vesper_done", "stormbreak", "glider"])
	Game.location = "vesper"
	get_tree().change_scene_to_file("res://scenes/vesper.tscn")
	await wait(2.5)
	print("HOOK dead_letters started ", Game.at_stage("dead_letters", 0))
	Game.location = "haven"
	Game.has_position = false
	get_tree().change_scene_to_file("res://scenes/haven.tscn")
	await wait(3.0)
	w = get_tree().current_scene
	await skip()
	w._talk_rina(); await wait(0.2); await skip()
	print("RINA sent him ", Game.at_stage("dead_letters", 1))
	w._travel("farthing")
	await wait(9.0)
	await fly_past()
	w = get_tree().current_scene
	await skip()
	print("SCENE ", w.name, " dead_letters done ", Game.is_quest_done("dead_letters"), " desk stage ", Game.quest_stage("returns_desk"))
	await wait(1.0)
	await shot("f01_arrival")
	fsp(w.markers["npc_clem"].global_position + Vector3(0, 0, 2.5))
	await wait(0.6)
	w._talk_clem(); await wait(0.3); await shot("f02_clem"); await skip()
	print("POSTMARK gadget ", Game.flags.has("postmark"), " stage ", Game.quest_stage("returns_desk"))
	await wait(0.6)
	# Practice bay, played for real: stamp, chute in, lift, snap back
	var c: Array = w.chutes[w.chutes.size() - 1]
	fsp(c[0] + Vector3(-3, 0, 0))
	await wait(0.5)
	await press("postmark")
	await wait(0.2)
	print("STAMP down ", w.player.postmark != null)
	await shot("f03_stamp")
	fsp(c[0])
	await wait(3.0)
	print("CHUTE landed inside ", w._yard_at(w.player.global_position))
	w._lift(3)
	await wait(0.4)
	await press("postmark")
	await wait(0.5)
	print("RECALL outside ", w._yard_at(w.player.global_position), " mark gone ", w.player.postmark == null, " stage ", Game.quest_stage("returns_desk"))
	w._talk_clem(); await skip()
	print("SEALS quest ", Game.at_stage("three_seals", 0))
	await wait(0.6)
	w._talk_clem(); await skip()
	print("POSTCARDS quest ", Game.at_stage("wish_you_were_here", 0))
	# Each yard: stamp outside, chute in, lift the seal, snap out
	for i in 3:
		calm(true)
		var y: Dictionary = w.yards[i]
		fsp(y["entry"])
		await wait(0.5)
		await press("postmark")
		var ch: Array = w.chutes[i * 2]
		fsp(ch[0])
		await wait(3.4)
		var landed: int = w._yard_at(w.player.global_position)
		aim_at(y["seal_at"])
		await wait(0.2)
		await shot("f1%d_yard" % i)
		if i == 0:
			# Glass: stand on a pane until it goes
			var g: Array = w.glass[0]
			fsp(g[1] + Vector3.UP * 0.2)
			await wait(0.6)
			var stood: bool = w.player.is_on_floor() and w.player.global_position.y > g[1].y
			await wait(1.4)
			print("GLASS held ", stood, " then broke ", not g[0].visible)
			await wait(3.0)
			print("GLASS came back ", g[0].visible)
		if i == 1:
			var cc: Vector3 = y["c"]
			fsp(cc + Vector3(0.0, 0.6, 0))
			await wait(0.3)
			var x0: float = w.player.global_position.x
			await wait(1.0)
			print("BELT carries back ", w.player.global_position.x < x0 - 2.5)
			Game.health = Game.max_health
			fsp(cc + Vector3(-3.0, 0.6, 0))
			for k in 40:
				fsp(cc + Vector3(-3.0, 0.2, 0))
				await wait(0.08)
			print("PRESS hurts ", Game.health < Game.max_health)
			await shot("f1_press")
		fsp(y["seal_at"] + Vector3(-1.6, -0.6, 0))
		await wait(0.5)
		w._lift(i)
		await wait(0.5)
		var alarm: int = y["wave"].size()
		var lid: bool = y["lid"].visible
		await shot("f2%d_alarm" % i)
		await press("postmark")
		await wait(0.6)
		print("YARD ", i, " landed ", landed, " alarm ", alarm, " lid ", lid, " out ", w._yard_at(w.player.global_position), " seal ", Game.flags.has("seal_%d" % i), " seals ", w._seals())
	print("KORR here ", w.npcs["korr"].visible, " seals stage ", Game.quest_stage("three_seals"))
	w._talk_clem(); await skip()
	print("SPECIAL delivery ", Game.at_stage("special_delivery", 0))
	# Enemies for real
	for kind in ["boxer", "stamper", "paperwing"]:
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(w._vp(Vector2(-60, 70))) < 45.0:
				e.queue_free()
		await wait(0.2)
		Game.health = Game.max_health
		fsp(w._vp(Vector2(-60, 70)))
		await wait(0.3)
		var e2: Enemy = w._spawn(kind, w._vp(Vector2(-60, 70)) + Vector3(6.0, 0, 0), 20.0)
		var asleep: bool = kind != "boxer" or not e2._parts["arm1"].visible
		aim_at(e2.global_position + Vector3.UP)
		var t := 0.0
		while t < 9.0 and Game.health >= Game.max_health:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		await shot("f3_" + kind)
		print("ENEMY ", kind, " asleep ", asleep, " hurt Jax ", Game.health < Game.max_health)
		e2.take_damage(9999, w.player.global_position, "bolt")
		await wait(1.2)
	# Snapping back knocks over whatever is standing on the mark
	fsp(w._vp(Vector2(-60, 70)))
	await wait(0.4)
	await press("postmark")
	fsp(w._vp(Vector2(-60, 82)))
	var foe: Enemy = w._spawn("stamper", w._vp(Vector2(-60, 70)) + Vector3(1.5, 0, 0), 1.0)
	await wait(0.3)
	var hp0: float = foe.hp
	await press("postmark")
	await wait(0.2)
	print("RECALL burst hurts ", not is_instance_valid(foe) or foe.hp < hp0)
	if is_instance_valid(foe): foe.queue_free()
	# Oldest parcel, ambushes, gate
	fsp(w.markers["oldest"].global_position + Vector3(2.2, -3.0, 0))
	await wait(0.6)
	w._take_oldest(); await wait(0.2); await skip()
	print("OLDEST taken stage ", Game.quest_stage("special_delivery"))
	await wait(0.6)
	for k in 3:
		Game.health = Game.max_health
		fsp(w._vp(Vector2(w.triggers[k][0].x, w.triggers[k][0].z)))
		await wait(0.9)
		kill_near(w.player.global_position, 40.0)
		await wait(0.3)
	print("AMBUSHES ", w._ambushes.size())
	fsp(w.markers["gate"].global_position - Vector3.UP * 1.8)
	await wait(0.6)
	w._open_gate()
	await wait(5.0)
	aim_at(w.gate_body.global_position + Vector3.UP * 4.0)
	await wait(0.2)
	await shot("f40_gate")
	print("GATE open ", w.gate_body.collision_layer == 0, " last post ", Game.at_stage("the_last_post", 0))
	for i in 5:
		w._take_card(i)
	w._talk_clem(); await skip()
	print("POSTCARDS done ", Game.is_quest_done("wish_you_were_here"), " rank ", Game.upgrades["postmark"])
	w._talk_korr(); await skip()
	if w.markers.has("collector"):
		w.markers["collector"].take_damage(99999, Vector3.ZERO, "bolt")
	await wait(0.6)
	w._talk_korr(); await skip()
	print("COLLECTOR done ", Game.is_quest_done("stamp_collector"))
	print("MAP ", w.map_info()["places"].size(), " colour ", w.map_color(0, 0) != Color.BLACK)
	Game.save_game()
	print("FARTHING TEST DONE")

func farthing_boss_test():
	await farthing_open(["returns_desk", "three_seals", "special_delivery"], ["farthing_intro", "postmark", "seal_0", "seal_1", "seal_2", "hall_open"], "the_last_post")
	print("SCENE ", w.name, " gate ", w.gate_body.collision_layer, " korr ", w.npcs["korr"].visible)
	calm(true)
	fsp(w._vp(Postlands.HALL) + Vector3(Postlands.entry_dir().x, 0, Postlands.entry_dir().y) * 18.0)
	await wait(2.0)
	print("TALK ", w.dialogue.active)
	await shot("g01_talk")
	await skip()
	await wait(1.5)
	var s: GrandSorter = w.sorter
	print("FIGHT ", s.active, " seal ", w.arena_seal.visible, " bar ", s.is_in_group("boss"))
	var h0: float = s.hp
	await fire_weapon_at("blaster", s.body_position(), 0.6)
	await wait(0.3)
	print("CASING holds ", s.hp == h0)
	Game.health = Game.max_health
	s._set_state("idle"); s._stamps()
	await wait(0.75)
	await shot("g02_stamps")
	await wait(3.0)
	print("STAMPS hurt ", Game.health < Game.max_health)
	Game.health = Game.max_health
	s._set_state("idle"); s._parcels()
	await wait(1.3)
	await shot("g03_parcels")
	await wait(2.6)
	print("PARCELS hurt ", Game.health < Game.max_health)
	Game.health = Game.max_health
	s._set_state("idle"); s._letters()
	await wait(1.6)
	await shot("g04_letters")
	await wait(2.0)
	print("LETTERS hurt ", Game.health < Game.max_health)
	# Breathing in: shoot the throat from outside, running away from the pull
	Game.health = Game.max_health
	fsp(s._rig.global_position + s.forward() * 24.0)
	s._set_state("idle"); s._inhale()
	await wait(1.4)
	h0 = s.hp
	await fire_weapon_at("blaster", s.throat_position(), 0.7)
	await shot("g05_inhale")
	print("THROAT hurt ", s.hp < h0, " pulled ", w.player.global_position.distance_to(s._rig.global_position) < 22.5)
	# Swallowed with no postmark: thrown out
	s._set_state("idle"); s._inhale()
	await wait(1.0)
	fsp(s._rig.global_position + s.forward() * 4.4)
	await wait(0.4)
	print("SWALLOWED ", s.inside, " height ", w.player.global_position.y > 100.0)
	await press("postmark")
	print("NO STAMP inside ", w.player.postmark == null)
	s._inside_t = 0.3
	Game.health = Game.max_health
	await wait(2.5)
	print("SPAT OUT ", not s.inside, " hurt ", Game.health < Game.max_health, " on the ground ", w.player.global_position.y < 20.0)
	# Swallowed with one: wreck the core and snap back
	Game.health = Game.max_health
	fsp(s._rig.global_position + s.forward() * 20.0)
	s._set_state("idle")
	await wait(0.4)
	await press("postmark")
	var mark: Vector3 = w.player.postmark.global_position
	s._set_state("idle"); s._inhale()
	await wait(1.0)
	fsp(s._rig.global_position + s.forward() * 4.4)
	await wait(0.6)
	h0 = s.hp
	aim_at(s.core_position())
	await wait(0.2)
	await shot("g06_inside")
	await fire_weapon_at("blaster", s.core_position(), 1.0)
	await wait(0.3)
	print("CORE hurt ", s.hp < h0, " inside ", s.inside)
	await press("postmark")
	await wait(0.3)
	print("ESCAPED ", not s.inside, " on the mark ", w.player.global_position.distance_to(mark) < 2.5, " stunned ", s._state)
	await shot("g07_stunned")
	h0 = s.hp
	await fire_weapon_at("blaster", s.throat_position(), 0.6)
	print("STUNNED throat hurt ", s.hp < h0)
	# Phases, death and retry
	s._set_hittable(s._throat_hit, true); s._open = 1.0
	s.hp = s.max_hp * 0.6667 + 5.0
	s._set_state("stunned"); s.hit("throat", 40)
	await wait(0.6)
	print("PHASE ", s.phase, " called ", w._reinforcements.size())
	calm(true)
	Game.health = 1.0
	w.player._invuln = 0.0
	w.player.take_damage(9999, Vector3.ZERO, "test")
	await wait(4.5)
	print("RETRY dead ", w.player.dead, " fresh boss ", w.sorter != s, " hp full ", w.sorter.hp == w.sorter.max_hp, " extras ", w._reinforcements.size())
	await wait(1.5)
	fsp(w._vp(Postlands.HALL) + Vector3(Postlands.entry_dir().x, 0, Postlands.entry_dir().y) * 16.0)
	await wait(1.5)
	s = w.sorter
	print("FIGHT again ", s.active)
	s._set_state("stunned"); s._open = 1.0
	s.hit("throat", 999999)
	await wait(5.0)
	await skip()
	print("STOPPED stage ", Game.quest_stage("the_last_post"), " seal ", w.arena_seal.visible)
	await shot("g08_stopped")
	fsp(s._rig.global_position + s.forward() * 6.5)
	await wait(0.6)
	print("DELIVER prompt ", w.player.focus.prompt if w.player.focus else "none")
	w._deliver(); await wait(0.3); await shot("g09_deliver"); await skip()
	await wait(2.0)
	aim_at(w._vp(Postlands.HALL, 40.0))
	await wait(0.2)
	await shot("g10_home")
	await wait(4.0)
	await skip()
	print("FREE ", Game.flags.has("farthing_free"), " stage ", Game.quest_stage("the_last_post"), " stream ", w._stream_dir)
	fsp(w.markers["npc_clem"].global_position + Vector3(0, 0, 2.5))
	await wait(0.6)
	w._talk_clem(); await wait(0.3); await shot("g11_letters"); await skip()
	await wait(2.0)
	await shot("g12_end")
	print("EPISODE done ", Game.flags.has("farthing_done"), " quest ", Game.is_quest_done("the_last_post"))
	w.close_end_panel()
	await wait(0.5)
	print("CONTROLS ", w.player.controls_enabled)
	Game.save_game()
	Game.load_game()
	get_tree().change_scene_to_file("res://scenes/farthing.tscn")
	await wait(3.0)
	w = get_tree().current_scene
	print("RELOAD ", w.name, " retired ", w.sorter._dead, " gate ", w.gate_body.collision_layer, " stream ", w._stream_dir, " fight ", w._fight)
	w._travel("haven")
	await wait(5.0)
	print("TRAVEL ", get_tree().current_scene.name)
	print("FARTHING BOSS TEST DONE")

# ================================================================== courier contracts, stamps and jackets
func jobs_test():
	var scenes := {"verdance": "jungle"}
	vesper_setup(["return_to_sender", "stormwatch", "lightning_rods", "boarding_party", "eye_of_the_storm", "stray_sondes", "quartermaster", "dead_letters", "returns_desk", "three_seals", "special_delivery", "the_last_post", "wish_you_were_here", "stamp_collector"],
		["vesper_intro", "vesper_done", "stormbreak", "glider", "postmark", "farthing_intro", "farthing_done", "farthing_free", "hall_open", "sorter_done", "seal_0", "seal_1", "seal_2"])
	Game.flags.erase("uplink_x")
	for id in Contracts.FINALE:
		Game.quests[Contracts.FINALE[id]] = {"stage": 9, "done": true, "counter": 0}
	for world in Contracts.FINALE:
		Game.location = world
		Game.has_position = false
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % scenes.get(world, world))
		await wait(6.0)
		w = get_tree().current_scene
		await skip()
		await wait(0.6)
		var c := Contracts.here()
		if c == null:
			print("JOBS ", world, " NO BOARD")
			continue
		if world == "verdance" or world == "farthing":
			w.player.global_position = c.get_child(0).global_position + c.get_child(0).basis * Vector3(0, 0.4, 3.6)
			aim_at(c.get_child(0).global_position + Vector3.UP * 1.6)
			await wait(0.6)
			await shot("j_board_" + world)
			c._use()
			await wait(0.3)
			await shot("j_menu_" + world)
			w.menus.close()
		for id in Contracts.jobs_for(world):
			if id == "patrol":
				continue
			Game.health = Game.max_health
			w.player.global_position = Game.markers["ship_hatch"].global_position + Vector3(-1, 0.6, -5)
			w.player._clear_motion()
			await wait(0.3)
			c.start(id)
			await wait(0.4)
			var n: int = c.drops.size()
			var par: Array = c.par.duplicate()
			var title := Game.job_title
			if world == "verdance":
				await shot("j_play_" + id)
			var high := 0.0
			var t := 0.0
			var rounds := 0
			while c.job == id and rounds < 60:
				rounds += 1
				Game.health = Game.max_health
				if w.dialogue.active:
					await skip()
				if id == "express":
					w.player.global_position = c.drops[c.drops.size() - c._left] + Vector3(1.2, 0.5, 0)
					w.player._clear_motion()
					high = maxf(high, w.player.global_position.y)
				elif id == "lost":
					for node in c._nodes:
						if is_instance_valid(node) and node.visible:
							w.player.global_position = node.global_position + Vector3(0.6, 0.5, 0)
							w.player._clear_motion()
							break
				else:
					for f in c._foes.duplicate():
						if is_instance_valid(f):
							f._die()
				await wait(0.25)
			print("JOB ", world, " ", id, " stops ", n, " par ", par.map(func(x): return int(x)), " title ", title, " rank ", Contracts.rank_of(world, id), " over ", c.job == "", " tracker clear ", Game.job_title == "" and w.hud.timer_text == "")
	print("RATING ", Contracts.rating(), " golds ", Contracts.golds(), " stamps ", Album.count(), " / ", Album.STAMPS.size())
	Game.flags["jacket"] = 4
	Contracts.wear(w.player)
	w.menus.open("stamps")
	await wait(0.3)
	await shot("j_stamps")
	w.menus.close()
	# Running out of time, dying and giving up all end a contract cleanly
	var c2 := Contracts.here()
	c2.start("clear")
	await wait(0.5)
	w.player._invuln = 0.0
	w.player.take_damage(99999, Vector3.ZERO, "test")
	await wait(4.0)
	print("JOB death ends it ", c2.job == "", " foes ", c2._foes.size(), " alive ", not w.player.dead)
	c2.start(Contracts.jobs_for(w.get("location") if w.get("location") else Game.location)[0])
	c2._t = 9999.0
	await wait(0.4)
	print("JOB timeout ends it ", c2.job == "")
	Game.save_game()
	Game.load_game()
	print("SAVED rank ", Contracts.rank_of("verdance", "express"), " jacket ", Contracts.jacket())
	print("JOBS TEST DONE")
