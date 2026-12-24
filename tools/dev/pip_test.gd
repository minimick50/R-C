extends RefCounted
## Pip at Jax's side. CC_WORLD names the worlds, with commas. In every world Jax runs, sprints, jumps and turns about at places from the
## map, and it is counted how often Pip stood between the camera and the view, how often he needed his wings and how far off he got.
## With CC_FIGHT=1 there is also a round of fighting, patching, popping, bumping fists and shopping.
var L
var w
var p: Player
var pip: Pip

func frames(n: int) -> void:
	for i in n:
		await L.get_tree().process_frame

func let_go() -> void:
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump", "aim"]:
		Input.action_release(a)

func company(id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var places: Array = w.menus._map_info()["places"].duplicate()
	var n := 0
	var way := 0
	var clear := 0
	var wings := 0
	var far := 0.0
	var sunk := 0
	var shoved := 0
	for k in mini(6, places.size()):
		var c: Vector2 = places[k * maxi(1, places.size() / 6) % places.size()][1]
		var h := Terrain.height_at(c.x + 5.0, c.y + 5.0)
		p.global_position = Vector3(c.x + 5.0, maxf(h, -60.0) + 0.6, c.y + 5.0)
		p.velocity = Vector3.ZERO
		await frames(50)
		for leg in 6:
			let_go()
			Input.action_press(["move_forward", "move_forward", "move_left", "move_back", "move_forward", "move_right"][leg])
			if leg % 2:
				Input.action_press("sprint")
			var turn := rng.randf_range(-0.035, 0.035)
			for i in 55:
				p.yaw += turn
				Game.health = Game.max_health
				if i == 20 and leg != 3:
					Input.action_press("jump")
				if i == 26:
					Input.action_release("jump")
				await L.get_tree().process_frame
				n += 1
				var d := pip.global_position.distance_to(p.global_position)
				far = maxf(far, d)
				wings += int(pip._flying)
				var from: Vector3 = p.camera.global_position
				if pip._in_view(pip.global_position) and pip.global_position.distance_to(from) < p.global_position.distance_to(from) - 0.2:
					way += 1
					clear += int(pip._ghost > 0.5)
				var f := pip._floor(pip.global_position, pip.global_position.y, 0.4)
				if not is_nan(f) and f > pip.global_position.y + 0.35:
					sunk += 1
		let_go()
		await frames(60)
		shoved += int(pip._in_view(pip.global_position) and pip.global_position.distance_to(p.global_position) < 4.0)
	print("PIP %s: %d frames at 6 places; in the way %.1f%% (%d of those see-through), wings %.0f%%, furthest %.1f m, sunk %d, in the way once Jax stood still %d of 6"
		% [id, n, 100.0 * way / n, clear, 100.0 * wings / n, far, sunk, shoved])

func foe(type: String, off: Vector3) -> Enemy:
	var e := Enemy.create(type, p.global_position + off + Vector3.UP * 0.4)
	w.add_child(e)
	e.active = true
	return e

func bout(what: String, types: Array, limit := 45.0) -> void:
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(p.global_position) < 40.0:
			e.queue_free()
	await frames(5)
	var foes := []
	for k in types.size():
		foes.append(foe(types[k], Vector3(-4.0 + k * 4.0, 0, -9.0)))
	var t := 0.0
	var hp := 0.0
	for e in foes: hp += e.hp
	while t < limit and foes.any(func(e): return is_instance_valid(e) and not e._dead):
		Game.health = Game.max_health
		await L.get_tree().process_frame
		t += 1.0 / 60.0
	var left := 0.0
	for e in foes:
		if is_instance_valid(e) and not e._dead: left += e.hp
	print("PIP alone, %s: %d robots (%.0f health) in %.1f s, %.0f left; about %.1f a second" % [what, types.size(), hp, t, left, (hp - left) / t])
	await frames(90)

func fight() -> void:
	p.global_position = Vector3(-8, Terrain.height_at(-8, 122) + 0.4, 122)
	p.yaw = 0.0
	await frames(60)
	Game.flags["mx_pip"] = 0
	await bout("level 1", ["scrapper"])
	print("PIP learned %d from that; first shot remarked on %s" % [Mastery.weapon_xp("pip"), Game.flags.has("pip_first_shot")])
	Game.flags["mx_pip"] = Mastery.STEPS[2]
	Game.stats_changed.emit()
	await bout("level 3", ["scrapper", "scrapper"])
	Game.flags["mx_pip"] = Mastery.STEPS[4]
	Game.upgrades["pip"] = 3
	Game.upgrades["pip_trigger"] = 3
	Game.stats_changed.emit()
	print("PIP drum %s crown %s" % [pip.gun._drum.visible, pip.gun._crown.visible])
	await bout("level 5 with everything", ["scrapper", "trooper", "scrapper"])
	# Poppers
	Game.upgrades["pip_pop"] = 2
	Game.upgrades["pip"] = 0
	Game.upgrades["pip_trigger"] = 0
	Game.flags["mx_pip"] = 0
	Game.stats_changed.emit()
	pip.gun._pop_cd = 0.0
	var crowd := []
	for k in 4:
		crowd.append(foe("scrapper", Vector3(-1.5 + k, 0, -5.0)))
	var most := 0
	for i in 240:
		Game.health = Game.max_health
		await L.get_tree().process_frame
		most = maxi(most, crowd.filter(func(e): return is_instance_valid(e) and e.frozen_t > 0.0).size())
	print("PIP popper stopped %d of 4 at once; next in %.0f s; belt shown %s" % [most, pip.gun._pop_cd, pip.gun._poppers.visible])
	# First aid
	Game.upgrades["pip_patch"] = 1
	Game.stats_changed.emit()
	Game.health = Game.max_health * 0.3
	var was := Game.health
	for i in 90:
		await L.get_tree().process_frame
		if Game.health > was + 10.0:
			break
		Game.health = was
	print("PIP patch: %.0f -> %.0f of %.0f, ready again %.0f%%, pouch shown %s" % [was, Game.health, Game.max_health, pip.gun.patch_ready() * 100.0, pip.gun._pouch.visible])
	for e in crowd:
		if is_instance_valid(e): e.queue_free()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(p.global_position) < 60.0: e.queue_free()
	Game.health = Game.max_health
	# Partners
	await frames(150)
	var prompt: String = p.focus.prompt if p.focus else "-"
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	await frames(30)
	print("PIP bump: prompt '%s', fired up %.0f s, bumps %s, apart %.1f" % [prompt, pip.gun.fired_up, Game.flags.get("pip_bumps", 0), pip.global_position.distance_to(p.global_position)])
	await frames(720)
	print("PIP after standing about: sat down %.1f, wings folded %.1f, blinked at the prompt again %s" % [pip._sit_k, 1.0 - pip._wing_k, p.focus != null])
	Input.action_press("move_forward")
	await frames(40)
	Input.action_release("move_forward")
	print("PIP up again: sat %.1f, apart %.1f" % [pip._sit_k, pip.global_position.distance_to(p.global_position)])

func shop() -> void:
	Game.credits = 1000
	w.menus.open("shop")
	await frames(3)
	var said := []
	for b in w.menus._content.find_children("*", "Label", true, false):
		if b.text.begins_with("Pip:") or b.text.begins_with("FOR "): said.append(b.text)
	for item in GameMenus.SHOP:
		if item["id"] == "pip_trigger": w.menus._buy(item, item["cost"][0])
	print("PIP shop: ", said, " after buying: rank ", Game.upgrades.get("pip_trigger"), " credits ", Game.credits)
	w.menus.close()
	w.menus.open("training")
	await frames(3)
	var card := []
	for b in w.menus._content.find_children("*", "Label", true, false):
		if "Pea" in b.text: card.append(b.text)
	print("PIP training card: ", card)
	w.menus.close()
	L.get_tree().paused = false

func run(_L) -> void:
	L = _L
	for id in OS.get_environment("CC_WORLD").split(","):
		w = await L.level(id, {"wait": 0.6, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		p = w.player
		pip = w.pip
		await company(id)
		if OS.get_environment("CC_FIGHT") != "" and id == "jungle":
			await fight()
			await shop()
	# Somebody who had been playing for a long time before Pip had a blaster
	Game.flags.erase("mx_pip")
	Game.flags["mx_blaster"] = 2100
	Game.flags["mx_wrench"] = 900
	var late := Pip.new()
	late.player = p
	w.add_child(late)
	print("PIP for an old save: experience %d, level %d" % [Mastery.weapon_xp("pip"), Mastery.weapon_level("pip")])
	late.queue_free()
	await frames(2)
	print("PIP DONE")
