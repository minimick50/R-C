extends RefCounted
## Plays through the lands beyond the passes without anyone at the keyboard: walks the ways that matter with real input and real
## collisions, then runs each quest to its end.  CC_WORLD picks the level (its scene name).  Run through _look.gd, headless.

var L
var w
var f

func say_all() -> void:
	for i in 60:
		if not w.dialogue.active:
			return
		w.dialogue.advance() if w.dialogue.has_method("advance") else await L.skip()
		await L.get_tree().process_frame

func go(name: String, to: Vector3, limit := 14.0, near := 1.1) -> bool:
	var p = w.player
	var t := 0.0
	var stuck := 0.0
	var last: Vector3 = p.global_position
	while t < limit:
		var d: Vector3 = to - p.global_position
		if Vector2(d.x, d.z).length() < near and absf(d.y) < 2.2:
			break
		p.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		if stuck > 0.5:
			Input.action_press("jump")
			await L.get_tree().physics_frame
			await L.get_tree().physics_frame
			Input.action_release("jump")
			stuck = 0.0
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
		if p.global_position.distance_to(last) < 0.03:
			stuck += 1.0 / 60.0
		else:
			stuck = maxf(0.0, stuck - 0.01)
		last = p.global_position
	Input.action_release("move_forward")
	var ok: bool = Vector2(to.x - p.global_position.x, to.z - p.global_position.z).length() < near + 0.5 and absf(to.y - p.global_position.y) < 3.0
	if not ok:
		var c = p.get_last_slide_collision()
		print("WALK ", name, " STUCK at %s wanted %s floor %s against %s" % [p.global_position.snapped(Vector3.ONE * 0.1), to.snapped(Vector3.ONE * 0.1), p.is_on_floor(), (str(c.get_collider()) + " " + str(c.get_position())) if c else "nothing"])
	return ok

func put(pos: Vector3) -> void:
	w.player.global_position = pos + Vector3.UP * 0.6
	w.player.velocity = Vector3.ZERO
	await L.wait(0.15)

func talk(id: String) -> void:
	var n = f.npcs[id]
	await put(n.global_position + Vector3(1.4, 0, 0))
	n.interact_point.action.call()
	await L.wait(0.1)
	await L.skip()
	await L.wait(0.1)

func smash(what, kind := "blaster") -> void:
	for i in 60:
		if not is_instance_valid(what) or ("broken" in what and what.broken) or ("_dead" in what and what._dead):
			break
		what.take_damage(99999.0, w.player.global_position, kind)
		await L.get_tree().physics_frame

func at_stage(q: String, s: int) -> void:
	print("STORY ", q, " at stage ", Game.quest_stage(q), " " if Game.quest_stage(q) == s and not Game.is_quest_done(q) else "  <-- WANTED %d" % s)

func finished(q: String) -> void:
	print("STORY ", q, " done ", Game.is_quest_done(q))

func run(_L) -> void:
	L = _L
	var id := OS.get_environment("CC_WORLD")
	w = await L.level(id, {"wait": 0.8, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	f = w.get_node("Frontier")
	Game.max_health = 999999.0
	Game.health = 999999.0
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if not e.elite:
			e.queue_free()
	var bad := 0
	if f is Frontier:
		var g: Vector2 = f.p.out * 148.0 + f.p.side.abs() * f.p.gate_mid(148.0)
		await put(Vector3(g.x, Terrain.height_at(g.x, g.y), g.y))
		for u in [172.0, 190.0, 210.0, 232.0, 246.0]:
			var q: Vector2 = f.p.out * u + f.p.side.abs() * f.p.gate_mid(u)
			if not await go("pass %d" % u, Vector3(q.x, Terrain.height_at(q.x, q.y), q.y)):
				bad += 1
		for r in f.p.roads.slice(1):
			await put(Vector3(r[0].x, Terrain.height_at(r[0].x, r[0].y), r[0].y))
			for q in r.slice(1):
				if not await go("road", Vector3(q.x, Terrain.height_at(q.x, q.y), q.y), 16.0, 2.2):
					bad += 1
					await put(Vector3(q.x, Terrain.height_at(q.x, q.y), q.y))
	print("WALK the pass and the roads: ", bad, " places stuck")
	if has_method(id):
		await call(id)
	print("FRONTIER TEST DONE ", id)

# ------------------------------------------------------------------ Verdance
func jungle() -> void:
	var bad := 0
	await put(f.at(-72, -14))
	var root: Vector3 = f._tree(0)
	var a0 := PI * 0.5 - deg_to_rad(f.turn(180.0))
	var way := [["jetty", f.at(-60, -12)]]
	for k in 9:
		var a := a0 + (k / 8.0) * 0.62 * TAU
		way.append(["root stair %d" % k, Vector3(root.x + cos(a) * 9.7, lerpf(0.4, f.TREES[0][1], k / 8.0), root.z + sin(a) * 9.7)])
	for i in range(1, 5):
		var c: Vector3 = f._deck_of(i)
		var b: Vector3 = f._deck_of(i - 1)
		var d := Vector3(c.x - b.x, 0, c.z - b.z).normalized()
		way.append(["deck %d" % (i - 1), b + Vector3(-d.z, 0, d.x) * 5.8 + d])
		way.append(["edge %d" % (i - 1), b + d * 8.0])
		way.append(["bridge %d" % i, c - d * 7.6])
	var top: Vector3 = f._deck_of(4)
	var b0: float = f.crown_stair
	for k in 9:
		var a := b0 + (k / 8.0) * 0.7 * TAU
		if k == 0:
			way.append(["round the top deck", top + Vector3(cos(b0 - 1.2) * 6.2, 0, sin(b0 - 1.2) * 6.2)])
		way.append(["crown stair %d" % k, Vector3(top.x + cos(a) * 5.4, lerpf(top.y, f.CROWN, k / 8.0), top.z + sin(a) * 5.4)])
	for k in way:
		if not await go(k[0], k[1]):
			bad += 1
	print("WALK up to the Crown: ", bad, " places stuck, he is at height %.1f" % w.player.global_position.y)
	# Mushrooms and vines
	for b in L.get_tree().get_nodes_in_group("bouncer"):
		await put(b.global_position + Vector3.UP * 1.0)
		var y: float = w.player.global_position.y
		var high := y
		for i in 90:
			await L.get_tree().physics_frame
			high = maxf(high, w.player.global_position.y)
		print("WALK mushroom throws him %.1f" % (high - y))
	for r in L.get_tree().get_nodes_in_group("grind_rail"):
		if r.free:
			await put(r.at(3.0) + Vector3.UP * 0.4)
			var t := 0.0
			while t < 12.0 and (w.player.rail != null or t < 0.3):
				await L.get_tree().physics_frame
				t += 1.0 / 60.0
			print("WALK vine carried him for %.1fs to %s" % [t, w.player.global_position.snapped(Vector3.ONE)])
	await put(f.at(-84, -14))
	await L.wait(0.6)
	await talk("burr")
	at_stage("canopy", 1)
	for r in f.rigs:
		await smash(r)
	at_stage("canopy", 2)
	await talk("nettle")
	at_stage("canopy", 3)
	f._ring_bell()
	await L.wait(0.3)
	at_stage("canopy", 4)
	await smash(f.jack)
	await L.wait(0.3)
	at_stage("canopy", 5)
	await talk("nettle")
	finished("canopy")
	await talk("tansy")
	for l in L.get_tree().get_nodes_in_group("old_letter"):
		await put(l.global_position)
		await L.wait(0.2)
	at_stage("old_letters", 1)
	await talk("tansy")
	finished("old_letters")
