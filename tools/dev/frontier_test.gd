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

## Picks up everything of a group by walking into it.
func gather(group: String) -> void:
	for l in L.get_tree().get_nodes_in_group(group):
		if is_instance_valid(l) and l is Pickup:
			await put(l.global_position - Vector3.UP * 0.6)
			await L.wait(0.2)

## Beats a siege: every wave as it comes.
func hold(s: Siege, at_: Vector3) -> void:
	await put(at_)
	for i in 1500:
		await L.get_tree().physics_frame
		for e in s.foes:
			if is_instance_valid(e) and not e._dead:
				e.take_damage(99999.0, w.player.global_position, "grav" if e.type == "golem" else "blaster")
				if is_instance_valid(e) and not e._dead:
					e.frozen_t = 1.0
		if not s.running and i > 120:
			break

# ------------------------------------------------------------------ Tessaly
func tessaly() -> void:
	var bad := 0
	await put(f.at(-30, 4))
	for k in [["gangway", f.on_ship(15.0, 0.4, 3.0)], ["through the tear", f.on_ship(5.0, 1.4, 3.0)], ["along the hold", f.on_ship(0.5, 1.4, -4.0)], ["foot of the ramp", f.on_ship(-2.6, 1.4, -7.4)], ["up the ramp", f.on_ship(-2.6, 7.0, 7.0)], ["on deck", f.on_ship(-2.6, 7.6, 11.0)], ["past the hatch", f.on_ship(-6.4, 7.6, 9.0)], ["aft", f.on_ship(-6.2, 7.6, 2.0)], ["foot of the stair", f.on_ship(-6.1, 7.7, -7.6)], ["bridge wing", f.on_ship(-6.0, 12.6, -20.0)], ["round to the horn", f.on_ship(-3.6, 12.7, -13.4)]]:
		if not await go(k[0], k[1], 10.0, 1.3):
			bad += 1
			await put(k[1])
	print("WALK aboard and up to the bridge: ", bad, " places stuck")
	await put(f.at(-84, -2))
	await L.wait(0.6)
	await talk("halla")
	at_stage("iron_whale", 1)
	for b in f.boilers:
		b.take_damage(10.0, w.player.global_position, "arc")
		await L.wait(0.1)
	at_stage("iron_whale", 2)
	await put(f.on_ship(-3.6, 12.7, -13.4))
	f._horn()
	await L.wait(2.0)
	at_stage("iron_whale", 3)
	print("STORY ship level ", f.afloat, " Jax still aboard at height %.1f" % w.player.global_position.y)
	await smash(f.grandmother)
	await L.wait(0.3)
	at_stage("iron_whale", 4)
	await talk("halla")
	finished("iron_whale")
	await talk("nils")
	for k in L.get_tree().get_nodes_in_group("damageable"):
		if k is Knock:
			k.take_damage(1.0, w.player.global_position, "wrench")
			await L.wait(0.05)
	at_stage("frozen_post", 1)
	await talk("nils")
	finished("frozen_post")

# ------------------------------------------------------------------ Solenne
func solenne() -> void:
	await put(f.at(-84, -7))
	await L.wait(0.6)
	await talk("quist")
	at_stage("drowned_city", 1)
	var b: SunBeam = f.beam
	print("STORY light found the lens before anyone touched it: ", b.done)
	for i in 4:
		var need: int = [3, 1, 1, 3][i]
		var n := 0
		while b.mirrors[i]["step"] != need and n < 5:
			for k in L.get_tree().get_nodes_in_group("damageable"):
				if k is Knock and k.global_position.distance_to(b.mirrors[i]["at"]) < 1.0:
					k.take_damage(1.0, w.player.global_position, "wrench")
			await L.wait(0.45)
			n += 1
	await L.wait(0.5)
	print("STORY light reaches the lens: ", b.done)
	at_stage("drowned_city", 2)
	await hold(f.siege, f.siege.global_position)
	at_stage("drowned_city", 3)
	var bad := 0
	for k in [["up the stair", f.temple.to_global(Vector3(0, 6.3, 11.5))], ["through the door", f.temple.to_global(Vector3(0, 6.2, 5.0))], ["to the disc", f.temple.to_global(Vector3(0, 6.2, -2.4))]]:
		if not await go(k[0], k[1], 9.0, 1.3):
			bad += 1
	print("WALK into the temple: ", bad, " places stuck")
	f._take_disc()
	at_stage("drowned_city", 4)
	await talk("quist")
	finished("drowned_city")
	await talk("omar")
	await gather("city_tablet")
	at_stage("city_tablets", 1)
	await talk("omar")
	finished("city_tablets")

# ------------------------------------------------------------------ Embrys
func embrys() -> void:
	# Every bucket line, there and back
	for m in f.get_children():
		if m is Mover:
			await put(m.points[0] + Vector3.UP * 0.3)
			for i in 900:
				await L.get_tree().physics_frame
				if m.global_position.distance_to(m.points[0]) < 0.3 and m._pause > 1.0:
					break
			await put(m.global_position + Vector3.UP * 0.2)
			var t := 0.0
			while t < 16.0 and m.global_position.distance_to(m.points[1]) > 0.3:
				await L.get_tree().physics_frame
				t += 1.0 / 60.0
			var on: bool = w.player.global_position.distance_to(m.global_position) < 2.2
			var d: Vector3 = (m.points[1] - m.points[0]).normalized()
			var off: Vector3 = m.points[1] + Vector3(d.x, 0, d.z) * 5.0
			var ok := await go("off the bucket", Vector3(off.x, maxf(Terrain.height_at(off.x, off.z), 1.5), off.z), 5.0, 2.0)
			print("WALK bucket line carried him: ", on, ", stepped off: ", ok, " (%.1fs)" % t)
	for b in L.get_tree().get_nodes_in_group("bouncer"):
		await put(b.global_position + Vector3.UP * 0.6)
		var high := -99.0
		var y: float = b.global_position.y
		for i in 100:
			await L.get_tree().physics_frame
			high = maxf(high, w.player.global_position.y)
		print("WALK steam vent throws him %.1f" % (high - y))
	await put(f.at(-84, 39))
	await L.wait(0.6)
	await talk("sable")
	at_stage("glassworks", 1)
	await gather("glass_sand")
	at_stage("glassworks", 2)
	for i in 4:
		f._puff()
		await L.wait(0.2)
	at_stage("glassworks", 3)
	await hold(f.siege, f.siege.global_position)
	at_stage("glassworks", 4)
	await talk("sable")
	finished("glassworks")
	await talk("sable")
	await gather("small_bird")
	at_stage("small_birds", 1)
	await talk("sable")
	finished("small_birds")

# ------------------------------------------------------------------ Oriel
func oriel() -> void:
	var low := 99.0
	var high := -99.0
	await put(f.at(-76, 36))
	for i in 60 * 86:
		await L.get_tree().physics_frame
		low = minf(low, Terrain.water_level)
		high = maxf(high, Terrain.water_level)
	print("WALK tide runs from %.2f to %.2f" % [low, high])
	await tides()
	var c: Vector3 = f.at(32, -12)
	var a0 := deg_to_rad(90.0 - f.turn(180.0))
	var bad := 0
	await put(Vector3(c.x + cos(a0) * 5.5, c.y + 0.4, c.z + sin(a0) * 5.5))
	for k in 28:
		var t := k / 27.0
		var a: float = a0 + t * 2.25 * TAU
		if not await go("lighthouse stair %d" % k, Vector3(c.x + cos(a) * 5.5, c.y + lerpf(0.15, 20.4, t), c.z + sin(a) * 5.5), 6.0):
			bad += 1
			break
	var e: float = a0 + 2.25 * TAU
	await go("on to the gallery", c + Vector3(cos(e) * 3.0, 19.0, sin(e) * 3.0), 5.0, 1.2)
	print("WALK up the lighthouse: ", bad, " places stuck, he is at height %.1f of 23.6" % w.player.global_position.y)
	await put(f.at(-88, 37))
	await L.wait(0.6)
	await talk("perrin")
	at_stage("shoals", 1)
	await gather("lens_piece")
	at_stage("shoals", 2)
	f._fit()
	await L.wait(0.3)
	at_stage("shoals", 3)
	await smash(f.boss)
	await L.wait(0.3)
	at_stage("shoals", 4)
	await talk("perrin")
	finished("shoals")
	await talk("tilly")
	await gather("sea_glass")
	at_stage("sea_glass", 1)
	await talk("tilly")
	finished("sea_glass")

# ------------------------------------------------------------------ Kaldra
func kaldra() -> void:
	await put(f.at(-86, 1))
	await L.wait(0.6)
	await talk("dig")
	at_stage("boneyard", 1)
	for i in 3:
		f._wake(i)
		await L.wait(0.2)
	at_stage("boneyard", 2)
	await L.wait(8.0)
	print("STORY ring is up at %.0f" % (f.ring.global_position.y - f._hub().y))
	# Up the floating stones with nothing but jumps
	var j = w.player
	await put(f.rocks[0][0].global_position)
	var bad := 0
	for i in range(1, f.rocks.size() + 1):
		var goal: Vector3 = f.rocks[i][0].global_position if i < f.rocks.size() else f._hub() + Vector3.UP * f.EYE + (f.rocks[-1][0].global_position - f._hub()) * Vector3(1, 0, 1) * 0.4
		var t := 0.0
		var jumped := 0
		while t < 9.0:
			var d: Vector3 = goal - j.global_position
			if Vector2(d.x, d.z).length() < 1.2 and j.is_on_floor() and absf(d.y) < 1.2:
				break
			j.yaw = atan2(-d.x, -d.z)
			if Vector2(d.x, d.z).length() > 0.5 and (j.global_position.y > goal.y - 0.5 or not j.is_on_floor()):
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
			if j.is_on_floor() or (jumped == 1 and j.velocity.y < 1.0 and j.global_position.y < goal.y + 0.6):
				Input.action_press("jump")
				await L.get_tree().physics_frame
				await L.get_tree().physics_frame
				jumped = 1 if j.is_on_floor() or jumped == 0 else 2
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
			if j.velocity.y < 0.0:
				Input.action_release("jump")
			if j.is_on_floor():
				jumped = 0
		Input.action_release("move_forward")
		Input.action_release("jump")
		if t >= 9.0:
			bad += 1
			print("WALK stone %d STUCK at %s wanted %s" % [i, j.global_position.snapped(Vector3.ONE * 0.1), goal.snapped(Vector3.ONE * 0.1)])
			await put(goal)
	print("WALK up the floating stones: ", bad, " places stuck, he is at %.1f of %.1f" % [j.global_position.y - f._hub().y, f.EYE])
	f._wake_eye()
	at_stage("boneyard", 3)
	await smash(f.guard, "grav")
	await L.wait(0.3)
	at_stage("boneyard", 4)
	await talk("dig")
	finished("boneyard")
	await talk("bolt")
	await gather("lost_gear")
	at_stage("lost_gears", 1)
	await talk("bolt")
	finished("lost_gears")

# ------------------------------------------------------------------ Meridian
func meridian() -> void:
	await put(f.at(-40, 0))
	await L.wait(3.0)
	print("STORY how dark it is with no lamps: %.2f" % f._dark)
	await put(f.at(-88, 1))
	await L.wait(0.6)
	await talk("wick")
	at_stage("hollow", 1)
	for k in L.get_tree().get_nodes_in_group("damageable"):
		if k is Knock:
			k.take_damage(1.0, w.player.global_position, "blaster")
			await L.wait(0.1)
	at_stage("hollow", 2)
	await put(f.at(-40, 0))
	await L.wait(3.0)
	print("STORY how dark it is with all of them: %.2f" % f._dark)
	await hold(f.siege, f.siege.global_position + Vector3(5, 0, 5))
	at_stage("hollow", 3)
	var m = f.moth
	await put(m.global_position + Vector3(0, 3.2, -0.6))
	var t := 0.0
	var on := true
	while t < 60.0 and (m._i != m.points.size() - 1 or m._pause <= 0.0):
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
		if w.player.global_position.distance_to(m.global_position + Vector3.UP * 3.0) > 3.4:
			on = false
	print("WALK rode the moth: ", on, " (%.0fs), he is at height %.1f" % [t, w.player.global_position.y])
	var top: Vector3 = f.at(f.PEAK.x, f.PEAK.y)
	print("WALK stepped off on to the peak: ", await go("peak", top, 8.0, 3.0))
	f._touch()
	at_stage("hollow", 4)
	await talk("wick")
	finished("hollow")
	await talk("wick")
	await gather("lamp_fly")
	at_stage("lamp_flies", 1)
	await talk("wick")
	finished("lamp_flies")

## Can the lens in the wreck be had at low tide, and the one on the stack at high tide but not at low?
func tides() -> void:
	var j = w.player
	var wreck: Vector3 = f.at(f.WRECK.x, f.WRECK.y)
	f._t = 0.0
	await L.get_tree().physics_frame
	for k in 8:
		var a := k * TAU / 8.0
		var from := wreck + Vector3(cos(a), 0, sin(a)) * 11.0
		await put(Vector3(from.x, Terrain.height_at(from.x, from.z) + 0.6, from.z))
		var ok: bool = await go("lens from side %d" % k, wreck + Vector3(0.6, 1.4, 0.4), 5.0, 1.8)
		print("WALK into the wreck from side %d: %s, stands at %.1f" % [k, ok, j.global_position.y - wreck.y])
	for high in [false, true]:
		var top := false
		for k in 4:
			f._t = 42.0 if high else 0.0
			await L.get_tree().physics_frame
			var a := k * TAU / 4.0 + 0.4
			var s: Vector3 = f.at(f.STACK.x, f.STACK.y)
			var from := s + Vector3(cos(a), 0, sin(a)) * 11.0
			await put(Vector3(from.x, maxf(Terrain.height_at(from.x, from.z), Terrain.water_level - 0.9) + 0.4, from.z))
			var t := 0.0
			Input.action_press("move_forward")
			while t < 7.0 and not top:
				var d: Vector3 = s - j.global_position
				j.yaw = atan2(-d.x, -d.z)
				var n := int(t * 60.0) % 40
				if n == 0 or n == 20: Input.action_press("jump")
				elif n == 14 or n == 34: Input.action_release("jump")
				await L.get_tree().physics_frame
				t += 1.0 / 60.0
				top = j.is_on_floor() and j.global_position.y > s.y - 0.6 and Vector2(d.x, d.z).length() < 5.0
			Input.action_release("move_forward")
			Input.action_release("jump")
		print("WALK on to the stack at %s tide: %s" % ["high" if high else "low", top])
