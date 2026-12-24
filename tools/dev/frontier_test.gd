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
		# First from here, then from the far side of him, where a shield does not reach
		var from: Vector3 = w.player.global_position
		if i % 2 == 1 and what is Node3D:
			from = what.global_position * 2.0 - from
		what.take_damage(99999.0, from, kind)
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
	f = w.get_node_or_null("Frontier")
	if f == null:
		f = w.get_node("Skyland")
	Game.max_health = 999999.0
	Game.health = 999999.0
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if not e.elite:
			e.queue_free()
	var bad := 0
	if f.p != null:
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
			k.take_damage(1.0, w.player.global_position, "hammer")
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
					k.take_damage(1.0, w.player.global_position, "hammer")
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

# ------------------------------------------------------------------ Haven
func haven() -> void:
	await put(f.at(-88, -1))
	await L.wait(0.6)
	await talk("bramble")
	at_stage("harvest", 1)
	# The three ways up on to the galleries
	var j = w.player
	for i in 3:
		var c: Vector3 = f.at(f.MILLS[i].x, f.MILLS[i].y)
		var to_farm := deg_to_rad(f.look(c, f.at(f.BARN.x, f.BARN.y)))
		var fwd := Vector3(sin(to_farm), 0, cos(to_farm))
		var side := fwd.cross(Vector3.UP)
		var up := false
		if i == 0:
			var foot := c - side * 5.0 - fwd * 9.5
			await put(Vector3(foot.x, Terrain.height_at(foot.x, foot.z) + 0.2, foot.z))
			await go("mill stair", c - side * 5.0 - fwd * 1.4 + Vector3.UP * 4.9, 8.0, 0.8)
			up = await go("on to the gallery", c - side * 4.2 + Vector3.UP * 5.1, 5.0, 0.9)
		elif i == 1:
			var h := c - side * 7.4
			await put(Vector3(h.x, Terrain.height_at(h.x, h.z) + 3.4, h.z))
			var t := 0.0
			while t < 4.0 and not (j.is_on_floor() and j.global_position.y > c.y + 4.6):
				var d: Vector3 = c - side * 4.2 - j.global_position
				j.yaw = atan2(-d.x, -d.z)
				if j.global_position.y > c.y + 4.0:
					Input.action_press("move_forward")
				await L.get_tree().physics_frame
				t += 1.0 / 60.0
				if Vector2(d.x, d.z).length() < 0.6:
					Input.action_release("move_forward")
			Input.action_release("move_forward")
			up = j.global_position.y > c.y + 4.6
		else:
			var ok := 0
			for k in 3:
				var top: Vector3 = c - side * (9.6 - k * 1.9) + fwd * (k - 1.0) * 1.2
				top.y = c.y - 0.4 + (k + 1) * 1.45
				if k == 0:
					var s := top - side * 3.0
					await put(Vector3(s.x, Terrain.height_at(s.x, s.z) + 0.2, s.z))
				if await hop(top):
					ok += 1
			up = await hop(c - side * 4.2 + Vector3.UP * 5.1)
			print("WALK crates climbed: ", ok, " of 3")
		print("WALK up mill %d: %s (%.1f above its foot)" % [i, up, j.global_position.y - c.y])
		await smash(f.mills[i][1])
	await L.wait(0.3)
	at_stage("harvest", 2)
	await hold(f.siege, f.siege.global_position + Vector3(-14, 0, 6))
	at_stage("harvest", 3)
	await talk("bramble")
	finished("harvest")
	await talk("corin")
	# Herd one for real, from behind, then send the others home
	var s = null
	for k in L.get_tree().get_nodes_in_group("woolly"):
		if not k.penned:
			s = k
			break
	var t := 0.0
	var pen: Vector3 = f.at(f.PEN.x, f.PEN.y)
	while not s.penned and t < 40.0:
		var away: Vector3 = (s.global_position - pen) * Vector3(1, 0, 1)
		var behind: Vector3 = s.global_position + away.normalized() * 5.0
		behind.y = Terrain.height_at(behind.x, behind.z) + 0.1
		if int(t * 60.0) % 30 == 0:
			j.global_position = behind
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	print("WALK herded a woolly home: %s (%.0fs)" % [s.penned, t])
	for k in L.get_tree().get_nodes_in_group("woolly"):
		if not k.penned:
			await put(f.at(-60, 0))
			k.global_position = pen
			await L.wait(0.15)
	at_stage("woollies", 1)
	await talk("corin")
	finished("woollies")

## One jump, or two, on to this place.
func hop(goal: Vector3) -> bool:
	var j = w.player
	var t := 0.0
	var jumps := 0
	while t < 5.0:
		var d: Vector3 = goal - j.global_position
		if Vector2(d.x, d.z).length() < 0.9 and j.is_on_floor() and absf(d.y) < 0.8:
			break
		j.yaw = atan2(-d.x, -d.z)
		if Vector2(d.x, d.z).length() > 0.35:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if j.is_on_floor() and d.y > 0.3 and Vector2(d.x, d.z).length() < 3.6:
			jumps = 1
			Input.action_press("jump")
		elif jumps == 1 and j.velocity.y < 1.0 and d.y > -0.5:
			Input.action_release("jump")
			await L.get_tree().physics_frame
			Input.action_press("jump")
			jumps = 2
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
		if j.velocity.y < 0.0:
			Input.action_release("jump")
	Input.action_release("move_forward")
	Input.action_release("jump")
	return t < 5.0

# ------------------------------------------------------------------ Vesper
func vesper() -> void:
	Game.flags["glider"] = true
	var j = w.player
	await put(f.at(-88, -3))
	await L.wait(0.6)
	await talk("zeph")
	at_stage("long_glide", 1)
	# Up the first vent on the glider
	await put(f.at(f.VENTS[0].x, f.VENTS[0].y, 0.5))
	Input.action_press("jump")
	await L.wait(0.2)
	Input.action_release("jump")
	await L.wait(0.25)
	Input.action_press("jump")
	await L.wait(6.0)
	print("WALK up the vent to %.1f (the launching rock is %.1f)" % [j.global_position.y, f.STACKS[0][2]])
	Input.action_release("jump")
	# Down each stream, holding the glider open
	for i in 4:
		var st = f.streams[i]
		if not st.active:
			print("STORY stream %d is not blowing  <-- WANTED on" % i)
		var a: Vector3 = st.curve.sample_baked(2.0)
		j.global_position = a + Vector3.UP * 0.5
		j.velocity = Vector3(0, -1, 0)
		await L.get_tree().physics_frame
		Input.action_press("jump")
		var goal: Vector3 = f.top([1, 2, 3, 0][i])
		var t := 0.0
		var best := 1e9
		while t < 25.0:
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
			var d := Vector2(j.global_position.x - goal.x, j.global_position.z - goal.z).length()
			best = minf(best, d)
			if d < f.STACKS[[1, 2, 3, 0][i]][1] - 1.5:
				Input.action_release("jump")
			if j.is_on_floor() and t > 1.0:
				break
		Input.action_release("jump")
		print("WALK stream %d landed him %.1f m from the middle of the next stack, %.1f above its top, after %.0fs" % [i, Vector2(j.global_position.x - goal.x, j.global_position.z - goal.z).length(), j.global_position.y - goal.y, t], "" if absf(j.global_position.y - goal.y) < 1.5 else "  <-- WANTED on top")
		if i < 3:
			f._free(i)
			await L.wait(0.2)
	at_stage("long_glide", 2)
	# After the dragon
	var st = f.streams[0]
	j.global_position = st.curve.sample_baked(4.0)
	j.velocity = Vector3.ZERO
	Input.action_press("jump")
	f._ds = 75.0
	var t := 0.0
	while t < 40.0 and not f._caught:
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
		var d: Vector3 = f.dragon.global_position - j.global_position
		j.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		if j.is_on_floor():
			j.global_position = f.dragon.global_position - f.dragon.global_basis.z * 24.0
			j.velocity = Vector3.ZERO
			Input.action_release("jump")
			await L.get_tree().physics_frame
			Input.action_press("jump")
	Input.action_release("jump")
	Input.action_release("move_forward")
	print("WALK caught the dragon: %s (%.0fs)" % [f._caught, t])
	at_stage("long_glide", 3)
	await L.wait(1.0)
	await talk("zeph")
	finished("long_glide")
	await talk("gust")
	await gather("lost_kite")
	at_stage("snapped_strings", 1)
	await talk("gust")
	finished("snapped_strings")

# ------------------------------------------------------------------ Farthing
func farthing() -> void:
	var j = w.player
	var tr = f.train
	await put(f.at(-90, 0))
	await L.wait(0.6)
	await talk("penny")
	at_stage("night_mail", 1)
	var n := 0
	for k in L.get_tree().get_nodes_in_group("damageable"):
		if k is Knock and k.global_position.distance_to(f.at(0, 0)) < 130.0:
			k.take_damage(1.0, j.global_position, "hammer")
			n += 1
			await L.wait(0.1)
	print("WALK levers knocked: ", n)
	at_stage("night_mail", 2)
	# From the platform on to the roof
	var c = tr.cars[2]
	var plat: Vector3 = tr.point(tr.curve.get_closest_offset(c.global_position))
	var out: Vector3 = tr.way(tr.curve.get_closest_offset(c.global_position)).cross(Vector3.UP).normalized()
	await put(plat + out * 3.6 + Vector3.UP * 1.2)
	print("WALK on the platform at %.1f above the rails" % (j.global_position.y - f.DECK))
	print("WALK up on to the roof from the platform: ", await hop(c.global_position + Vector3.UP * 3.6))
	# Ride round and jump for every bag
	var t := 0.0
	var fell := 0
	var from: float = tr.s
	while t < 90.0 and Game.at_stage("night_mail", 2):
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
		if not tr.aboard(j):
			fell += 1
			await put(c.global_position + Vector3.UP * 3.4)
		for h in f.hooks:
			var d: Vector3 = h[0].global_position - j.global_position
			if not h[1] and Vector2(d.x, d.z).length() < 4.0 and j.is_on_floor():
				Input.action_press("jump")
				await L.get_tree().physics_frame
				await L.get_tree().physics_frame
				Input.action_release("jump")
	print("WALK rode the train for %.0fs, fell off %d times, bags left %d" % [t, fell, f.hooks.filter(func(h): return not h[1]).size()])
	for i in f.hooks.size():
		if not f.hooks[i][1]:
			print("WALK bag %d was never in reach  <-- WANTED caught" % i)
			f._take(i)
	await L.wait(0.3)
	at_stage("night_mail", 3)
	await smash(f.robber)
	await L.wait(0.3)
	at_stage("night_mail", 4)
	await talk("penny")
	finished("night_mail")
	await talk("oskar")
	await gather("suitcase")
	at_stage("left_luggage", 1)
	await talk("oskar")
	finished("left_luggage")

# ------------------------------------------------------------------ Jubilee
func jubilee() -> void:
	var j = w.player
	await put(f.at(-88, 7))
	await L.wait(0.6)
	await talk("mulligan")
	at_stage("crazy_green", 1)
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	Engine.max_physics_steps_per_frame = 8
	# A player who knows the line but not the timing
	for h in f.holes:
		var b = h.ball
		var t := 0.0
		var hits := 0
		var backs := 0
		var lies := []
		while not b.done and hits < 24 and t < 120.0:
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
			if not b.rest() or b._quiet > 0.0:
				continue
			# Aim for the furthest corner that can be seen from here
			var here := Vector2(b.global_position.x, b.global_position.z)
			var goal: Vector2 = h._flat[-1]
			for k in range(h._flat.size() - 1, -1, -1):
				var clear := true
				for s in 12:
					if h.off_line(here.lerp(h._flat[k], s / 12.0)) > h.width * 0.5 - 0.5:
						clear = false
				if clear and here.distance_to(h._flat[k]) > 0.7:
					goal = h._flat[k]
					break
			var d := goal - here
			var at_: Vector3 = b.global_position - Vector3(d.x, 0, d.y).normalized() * 1.2
			lies.append("%.0f" % d.length())
			b.take_damage(10.0 if d.length() > 9.0 else 1.0 + d.length() * 2.0, at_, "hammer" if d.length() > 9.0 else "blaster")
			hits += 1
		print("WALK hole %d: %s in %d (par %d), %.0fs, lies %s" % [h.number, "IN" if b.done else "NOT IN  <-- WANTED in", b.strokes, h.par, t, " ".join(lies)])
		if not b.done:
			b._sink()
		await L.wait(0.3)
	at_stage("crazy_green", 2)
	await smash(f.boss)
	await L.wait(0.3)
	at_stage("crazy_green", 3)
	await talk("mulligan")
	finished("crazy_green")
	await talk("dot")
	await gather("gold_duck")
	at_stage("lost_ducks", 1)
	await talk("dot")
	finished("lost_ducks")

# ------------------------------------------------------------------ Halcyon
func halcyon() -> void:
	var j = w.player
	# Down the new bridge on foot
	await put(Terrain.height_at(-5.5, -2.0) * Vector3.UP + Vector3(-5.5, 0, -2.0))
	print("WALK over the new bridge: ", await go("bridge", f.at(-14.6, -54.0), 14.0, 2.0) and await go("on to the wharf", f.at(-17, -66), 6.0, 2.0))
	await L.wait(0.6)
	await talk("moll")
	at_stage("last_whale", 1)
	# Out by jump pad and back again
	for k in [[Vector2(-32, -89.5), "nets"], [Vector2(-57.5, -127), "wharf"], [Vector2(-5, -88), "lookout"], [Vector2(24.5, -130), "wharf"]]:
		await put(f.at(k[0].x, k[0].y))
		var t := 0.0
		while t < 6.0 and not (t > 1.0 and j.is_on_floor()):
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		var on := Skyport.mesa_of(j.global_position.x, j.global_position.z)
		print("WALK jump pad to %s landed him on: %s" % [k[1], on], "" if on == k[1] else "  <-- WANTED %s" % k[1])
	for k in f.winches:
		await smash(k[0])
	await L.wait(0.3)
	at_stage("last_whale", 2)
	await smash(f.boss)
	await L.wait(0.3)
	at_stage("last_whale", 3)
	# On to her back from the jetty, and round
	var b = f.bess
	var t := 0.0
	while t < 90.0 and not (b._i == 0 and b._pause > 5.0):
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	await put(f.at(-19 - 18, -78, 0.1))
	await go("jetty", Vector3(-49.4, 18.1, -78), 6.0, 0.8)
	print("WALK on to her back: ", await go("whale", b.global_position, 5.0, 1.2), " aboard ", f.aboard())
	var fell := 0
	t = 0.0
	while t < 100.0 and Game.at_stage("last_whale", 3):
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
		if not f.aboard():
			fell += 1
			await put(b.global_position)
		# Step to whichever side the next star is on
		var near = null
		for s in L.get_tree().get_nodes_in_group("fallen_star"):
			if s.global_position.distance_to(j.global_position) < 26.0:
				near = s
		if near:
			var l: Vector3 = b.to_local(near.global_position)
			var me: Vector3 = b.to_local(j.global_position)
			var d: Vector3 = b.global_basis * Vector3(clampf(l.x, -2.0, 2.0) - me.x, 0, 0)
			if d.length() > 0.4:
				j.yaw = atan2(-d.x, -d.z)
				Input.action_press("move_forward")
				await L.get_tree().physics_frame
				Input.action_release("move_forward")
	print("WALK rode Bess for %.0fs, fell off %d times, stars left %d of 8" % [t, fell, L.get_tree().get_nodes_in_group("fallen_star").size()])
	at_stage("last_whale", 4)
	await talk("moll")
	finished("last_whale")
	if not Game.quests.has("fallen_stars"):
		await talk("teo")
	await gather("fallen_star")
	at_stage("fallen_stars", 1)
	await talk("teo")
	finished("fallen_stars")

# ------------------------------------------------------------------ Seren
func seren() -> void:
	Game.flags["tether"] = true
	var j = w.player
	# The line of anchors from the Yard, each within reach of the next
	var line := []
	for an in w.anchors:
		var q := Vector2(an.global_position.x, an.global_position.z)
		var a := Garden.isle_centre("yard")
		var d: Vector2 = Garden.isle_centre("choir") - a
		var s := (q - a).dot(d.normalized())
		if s > 20.0 and s < d.length() - 5.0 and absf((q - a).cross(d.normalized())) < 1.0:
			line.append([s, an.global_position])
	line.sort_custom(func(a, b): return a[0] < b[0])
	var far := 0.0
	for i in line.size() - 1:
		far = maxf(far, (line[i][1] as Vector3).distance_to(line[i + 1][1]))
	print("WALK anchors on the way to the Choir: %d, longest reach %.0f of %.0f" % [line.size(), far, j.tether_range()], "" if far < j.tether_range() - 1.0 and line.size() == 5 else "  <-- WANTED shorter")
	await put(f.at(f.STAGE.x, f.STAGE.y - 12))
	await L.wait(0.6)
	await talk("cantor")
	at_stage("first_song", 1)
	var hit := func(i: int):
		for k in L.get_tree().get_nodes_in_group("damageable"):
			if k is Knock and k.global_position.distance_to(f.chimes[i][2] + Vector3.UP * 3.2) < 0.5:
				k.take_damage(1.0, j.global_position, "hammer")
	# One wrong note first, then all three lines right
	while not f._listening:
		await L.get_tree().physics_frame
	hit.call(3)
	await L.wait(0.5)
	print("STORY a wrong note stops the line: ", not f._listening and f._song == 0)
	for s in 3:
		var t := 0.0
		while not f._listening and t < 12.0:
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		for k in f.SONGS[s]:
			hit.call(k)
			await L.wait(0.45)
	at_stage("first_song", 2)
	await L.wait(3.0)
	for i in 3:
		var to: Vector2 = f.ISLES[i]
		var dir: Vector2 = (to - f.STAGE).normalized()
		await put(f.at(f.STAGE.x + dir.x * 15.5, f.STAGE.y + dir.y * 15.5))
		print("WALK over bridge %d: " % i, await go("bridge of light", f.at(to.x - dir.x * 4.5, to.y - dir.y * 4.5), 9.0, 1.4))
		f._wake(i)
	await L.wait(3.0)
	at_stage("first_song", 3)
	var dir: Vector2 = (f.BOWER - f.STAGE).normalized()
	await put(f.at(f.STAGE.x + dir.x * 15.5, f.STAGE.y + dir.y * 15.5))
	print("WALK over the last bridge: ", await go("bridge of light", f.at(f.BOWER.x - dir.x * 8.0, f.BOWER.y - dir.y * 8.0), 9.0, 1.4))
	await smash(f.boss)
	await L.wait(0.3)
	at_stage("first_song", 4)
	await talk("cantor")
	finished("first_song")
	await talk("cantor")
	await gather("song_note")
	at_stage("loose_notes", 1)
	await talk("cantor")
	finished("loose_notes")
