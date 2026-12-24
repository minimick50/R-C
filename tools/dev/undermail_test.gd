extends RefCounted
## Goes down into a world's old sorting station and plays it with real input and real collisions: runs, jumps, rings the bells,
## gets the letter and delivers it.  CC_WORLD picks the level (its scene name).  Run through _look.gd, headless.

var L
var w
var u
var v
var p
var falls := 0

func tick() -> void:
	await L.get_tree().physics_frame

func loc(r, at := Vector3.INF) -> Vector3:
	return (r["node"] as Node3D).to_local(p.global_position if at == Vector3.INF else at)

func out(r, at: Vector3) -> Vector3:
	return (r["node"] as Node3D).to_global(at)

func stop() -> void:
	for a in ["move_forward", "jump", "sprint", "melee"]:
		Input.action_release(a)

func face(to: Vector3) -> void:
	var d: Vector3 = to - p.global_position
	p.yaw = atan2(-d.x, -d.z)

func flat(to: Vector3) -> float:
	return Vector2(to.x - p.global_position.x, to.z - p.global_position.z).length()

func press_jump() -> void:
	Input.action_press("jump")
	await tick()
	await tick()
	await tick()
	Input.action_release("jump")

## Walks to a place in the world; `watch` is asked every step whether to jump.
func go(to: Vector3, near := 0.5, limit := 8.0, fast := false, watch := Callable()) -> bool:
	var t := 0.0
	while t < limit and flat(to) > near:
		face(to)
		Input.action_press("move_forward")
		if fast:
			Input.action_press("sprint")
		if watch.is_valid() and p.is_on_floor() and watch.call():
			await press_jump()
		await tick()
		t += 1.0 / 60.0
		if v and v._falling:
			break
	stop()
	return flat(to) <= near + 0.3

## A jump, and a second one if it is needed, on to somewhere that may be moving.
func leap(to: Callable, near := 0.7) -> bool:
	var t := 0.0
	face(to.call())
	Input.action_press("move_forward")
	Input.action_press("sprint")
	Input.action_press("jump")
	var second := false
	while t < (2.4 if p.weight > 0.99 else 5.0):
		var goal: Vector3 = to.call()
		face(goal)
		if t > 0.3:
			Input.action_release("jump")
		if flat(goal) < near:
			Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
		var short: bool = flat(goal) > 1.2 or p.global_position.y < goal.y + 0.25
		if t > 0.34 and not second and p.velocity.y < 1.0 and short:
			second = true
			Input.action_press("jump")
		if second:
			await tick()
			await tick()
			Input.action_release("jump")
			t += 2.0 / 60.0
		await tick()
		t += 1.0 / 60.0
		if t > 0.25 and p.is_on_floor():
			break
		if v._falling:
			break
	stop()
	return p.is_on_floor() and flat(to.call()) < 2.4 and absf(p.global_position.y - (to.call() as Vector3).y) < 0.8

func until(what: Callable, limit := 14.0) -> bool:
	var t := 0.0
	while t < limit:
		if what.call():
			return true
		await tick()
		t += 1.0 / 60.0
	return false

func whack(k: Knock, limit := 6.0) -> bool:
	var before := [false]
	var was := k.on_hit
	k.on_hit = func():
		before[0] = true
		was.call()
	var t := 0.0
	while t < limit and not before[0] and is_instance_valid(k):
		if flat(k.global_position) > 1.9:
			await go(k.global_position, 1.8, 1.5)
		face(k.global_position)
		Input.action_press("move_forward")
		await tick()
		Input.action_release("move_forward")
		Input.action_press("melee")
		await tick()
		await tick()
		Input.action_release("melee")
		for i in 16:
			await tick()
		t += 0.35
	if is_instance_valid(k):
		k.on_hit = was
	return before[0]

# ------------------------------------------------------------------ one try at each kind of hall
func _belts(r) -> bool:
	await go(out(r, Vector3(0, 0, 5.0)))
	var b: Dictionary = r["belt"]
	var t := 0.0
	while t < 26.0 and loc(r).z < float(b["z1"]) + 3.6 and not v._falling:
		var me := loc(r)
		var x := 0.0
		var best := 99.0
		for k in b["boxes"]:
			var a: Vector3 = k[0].position
			var gap: float = a.z - me.z
			if gap > -1.0 and gap < best and a.y < 3.0:
				best = gap
				x = -signf(a.x) * 1.9 if absf(a.x) > 0.5 else (1.95 if me.x >= 0.0 else -1.95)
		if best > 9.0:
			x = me.x
		face(out(r, Vector3(x, 0, me.z + maxf(1.2, minf(best, 4.0)))))
		Input.action_press("move_forward")
		Input.action_press("sprint")
		if best < 2.0 and absf(me.x - x) > 0.9 and p.is_on_floor():
			await press_jump()
		await tick()
		t += 1.0 / 60.0
	stop()
	return loc(r).z >= float(b["z1"]) + 3.0

func _hammers(r) -> bool:
	var plan: Array = r["plan"]
	await go(out(r, plan[0]))
	for i in (r["hammers"] as Array).size():
		var h: PostHammer = r["hammers"][i]
		await until(func(): return h.until_down() < h.period - 0.95 and h.until_down() > 1.15)
		if not await go(out(r, plan[i + 1]), 0.35, 3.0, true):
			return false
	return true

func _press(r) -> bool:
	await go(out(r, Vector3(0, 0, 5.2)))
	for i in (r["hammers"] as Array).size():
		var h: PostHammer = r["hammers"][i]
		var hold: float = h.position.z - 2.6
		await go(out(r, Vector3(0, 0, hold)), 0.4, 4.0)
		var t := 0.0
		while t < 9.0 and not (h.until_down() < h.period - 0.95 and h.until_down() > 1.0):
			if loc(r).z > hold:
				face(out(r, Vector3(0, 0, 0)))
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
			await tick()
			t += 1.0 / 60.0
		if not await go(out(r, Vector3(0, 0, h.position.z + 2.6)), 0.4, 3.0, true):
			return false
	return await go(out(r, Vector3(0, 0, r["len"] - 9.0)), 0.6, 5.0, true)

func _trays(r) -> bool:
	var n: Node3D = r["node"]
	var tr: Array = r["trays"]
	await go(out(r, Vector3(0, 0, 5.3)))
	await until(func(): return absf(n.to_local(tr[0].global_position).x) < 1.4)
	if not await leap(func(): return tr[0].global_position): return false
	await until(func(): return absf(n.to_local(tr[0].global_position).x) < 0.9)
	if not await leap(func(): return out(r, Vector3(0, 0, 14.4)), 0.5): return false
	if r.has("jets"):
		await go(out(r, Vector3(0, 0, 15.5)), 0.3)
	await until(func(): return n.to_local(tr[1].global_position).z < 19.0)
	if not await leap(func(): return tr[1].global_position): return false
	await until(func(): return n.to_local(tr[1].global_position).z > 23.2)
	await until(func(): return absf(n.to_local(tr[2].global_position).x) < 1.6 and n.to_local(tr[1].global_position).z > 22.6)
	if not await leap(func(): return tr[2].global_position): return false
	await until(func(): return absf(n.to_local(tr[2].global_position).x) < 1.2)
	return await leap(func(): return out(r, Vector3(0, 0, 35.6)))

func _tiles(r) -> bool:
	for q in r["plan"]:
		if not await go(out(r, q), 0.45, 3.0, false):
			return false
	return true

func _dodge(r) -> bool:
	for a in r["arms"]:
		var d := Vector2(p.global_position.x - a.global_position.x, p.global_position.z - a.global_position.z).length()
		if d < a.REACH + 0.9 and a.ahead(p.global_position) * d < 1.9:
			return true
	return false

func _arms(r) -> bool:
	for b in r["bells"]:
		if (b["knock"] as Knock).done:
			continue
		var at := loc(r, (b["node"] as Node3D).global_position)
		# Round the edge, where the arm is slowest to arrive
		var me := loc(r)
		await go(out(r, Vector3(7.2 * (signf(at.x) if at.x != 0.0 else 1.0), 0, clampf(me.z, 3.0, r["len"] - 3.0))), 0.9, 6.0, true, func(): return _dodge(r))
		await go((b["node"] as Node3D).global_position, 1.9, 9.0, true, func(): return _dodge(r))
		if not await whack(b["knock"]):
			return false
	return r["done"]

func _steam(r) -> bool:
	for q in r["plan"]:
		var goal := out(r, q)
		var here: Vector3 = p.global_position
		for j in r["jets"]:
			var c: Vector3 = j.global_position
			var ab: Vector3 = goal - here
			var k := clampf((c - here).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)
			if (here + ab * k).distance_to(c) < 1.2:
				await until(func(): return not j.blowing() and j.left() > 0.75, 6.0)
		if not await go(goal, 0.35, 4.0, true):
			return false
	return true

func _climb(r) -> bool:
	var plan: Array = r["plan"]
	var tr: Mover = r["trays"][0]
	var n: Node3D = r["node"]
	await go(out(r, plan[0]))
	if not await leap(func(): return out(r, plan[1]), 0.5): return false
	if not await leap(func(): return out(r, plan[2]), 0.5): return false
	await until(func(): return n.to_local(tr.global_position).y < 3.5)
	if not await leap(func(): return tr.global_position, 0.5): return false
	await until(func(): return n.to_local(tr.global_position).y > 6.4)
	if not await leap(func(): return out(r, plan[3]), 0.5): return false
	if not await leap(func(): return out(r, plan[4]), 0.5): return false
	return await leap(func(): return out(r, plan[5]), 0.6)

func _fight(r) -> bool:
	await go(out(r, Vector3(0, 0, 8.0)))
	var s: Siege = r["siege"]
	var near := 99.0
	var t := 0.0
	var seen := 0
	while t < 60.0 and not r["done"]:
		await tick()
		t += 1.0 / 60.0
		for e in s.foes:
			if is_instance_valid(e) and not e._dead:
				near = minf(near, e.global_position.distance_to(p.global_position))
				if e.global_position.y < v.global_position.y - 4.0:
					print("WALK a robot is under the floor at ", loc(r, e.global_position))
				if e.has_meta("t0"):
					if t - float(e.get_meta("t0")) > 3.0:
						seen += 1
						e.take_damage(99999.0, e.global_position * 2.0 - p.global_position, "blaster")
				else:
					e.set_meta("t0", t)
	await go(out(r, Vector3(2.0, 0, 17.0)), 0.6, 5.0)
	await go(out(r, Vector3(1.4, 0, 24.0)), 0.6, 5.0)
	print("STORY fight: %d robots, the closest came within %.1f, over in %.0f s" % [seen, near, t])
	return r["done"]

func _rail(r) -> bool:
	var g: GrindRail = r["rail"]
	await go(out(r, Vector3(0, 0, 3.0)))
	await leap(func(): return g.at(1.6), 0.2)
	var t := 0.0
	while t < 1.0 and p.rail == null:
		await tick()
		t += 1.0 / 60.0
	if p.rail == null:
		print("WALK never caught the rail, at ", loc(r))
		return false
	t = 0.0
	while t < 14.0 and p.rail != null:
		for b in g.blocks:
			var gap: float = float(b[0]) - p.rail_s
			if b[2] and gap > 0.0 and gap < 4.6 and p._rail_y < 0.05:
				await press_jump()
		await tick()
		t += 1.0 / 60.0
	print("STORY off the rail after %.1f s at %s of %.0f" % [t, loc(r).snapped(Vector3.ONE * 0.1), r["len"]])
	for i in 90:
		await tick()
	return loc(r).z > r["len"] - 11.5 and p.is_on_floor()

func _wheel(r) -> bool:
	var n: Node3D = r["node"]
	var i := 0
	for wh in r["wheels"]:
		var c: Vector3 = wh["c"]
		var rad: float = wh["rad"]
		await go(out(r, Vector3(0, 0, c.z - rad - 2.5)), 0.4)
		var pick := [null]
		await until(func():
			for t in wh["trays"]:
				if t.position.z < c.z and t.position.y > c.y - 1.5 and t.position.y < c.y - 0.5:
					pick[0] = t
					return true
			return false)
		if pick[0] == null or not await leap(func(): return pick[0].global_position, 0.4): return false
		await until(func(): return pick[0].position.z > c.z + 0.2 or not p.is_on_floor())
		var edge := c.z + rad + (1.6 if i + 1 < (r["wheels"] as Array).size() else 2.0)
		if not await leap(func(): return out(r, Vector3(0, c.y + 4.4, edge)), 0.4): return false
		i += 1
	return loc(r).z > r["len"] - 12.0

func _chimes(r) -> bool:
	await go(out(r, Vector3(0, 0, 9.5)))
	var t := 0.0
	while not r["done"] and t < 90.0:
		await until(func(): return not r["showing"], 12.0)
		if r["done"]:
			break
		var want: Array = r["rounds"][r["round"]]
		var i: int = want[r["heard"]]
		var b: Dictionary = r["bells"][i]
		var at := (b["node"] as Node3D).global_position
		await go(out(r, Vector3(0, 0, 13.5)), 0.8, 4.0, true)
		await go(at, 1.9, 5.0, true)
		if not await whack(b["knock"]):
			return false
		t += 3.0
	return r["done"]

# ------------------------------------------------------------------ the whole visit
func talk_through() -> void:
	for i in 80:
		if not w.dialogue.active:
			return
		await L.skip()
		await tick()

## From the stair to the counter: every hall, and out through its door. Says how many could not be done.
func halls() -> int:
	var bad := 0
	for i in v.rooms.size() - 1:
		var r: Dictionary = v.rooms[i]
		var ok := false
		var tries := 0
		var began := Game.clock
		var hurt := Game.health
		while tries < 6 and not ok:
			tries += 1
			await until(func(): return p.is_on_floor() and not v._falling, 3.0)
			ok = true if r["kind"] == "lobby" else await call("_" + String(r["kind"]), r)
			stop()
			if not ok:
				await until(func(): return not v._falling and p.is_on_floor(), 3.0)
				await L.wait(0.3)
				if loc(r).z > 2.6 or absf(loc(r).x) > 6.0:
					p.recover_from_fall(r["spot"], r["yaw"])
					await L.wait(0.2)
		var took := Game.clock - began
		# Out through the door in the side wall
		var gate := Vector3((v.W - 1.6) * r["side"], r["rise"], r["len"] - v.DOOR) if r["side"] != 0 else Vector3(0, r["rise"], r["len"] - 1.6)
		var through := false
		if ok:
			await go(out(r, Vector3(0, r["rise"], r["len"] - v.DOOR)), 0.8, 6.0, false, (func(): return _dodge(r)) if r.has("arms") else Callable())
			await go(out(r, gate), 0.7, 5.0)
			await L.wait(0.6)
			var nx: Dictionary = v.rooms[i + 1]
			through = await go(out(nx, Vector3(0, 0, 2.2)), 0.7, 5.0)
			await L.wait(0.2)
		print("%s hall %d %s: %s in %.1f s, tries %d, hurt %.0f%%, next door %s" % ["STORY" if ok and through else "WALK STUCK", i, r["kind"], "done" if ok else "NOT DONE", took, tries, (hurt - Game.health) / 10.0, through])
		Game.health = 1000.0
		if not ok or not through:
			bad += 1
			v.finish(r)
			var nx: Dictionary = v.rooms[i + 1]
			p.recover_from_fall(nx["spot"], nx["yaw"])
			await L.wait(0.3)
	return bad

func run(_L) -> void:
	L = _L
	var id := OS.get_environment("CC_WORLD")
	w = await L.level(id, {"wait": 0.8, "flags": [id + "_intro", "intro_done", "undermail_intro"]})
	await L.skip()
	if not Game.weapons.has("hammer"):
		Game.weapons.append("hammer")
	Game.max_health = 1000.0
	Game.health = 1000.0
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if not e.elite:
			e.queue_free()
	p = w.player
	u = w.get_node_or_null("Undermail")
	if u == null:
		print("WALK no kiosk on ", id)
		return
	# Up to the kiosk on foot
	p.global_position = u.kiosk.to_global(Vector3(0, 0.8, 9.0))
	p.velocity = Vector3.ZERO
	await L.wait(0.3)
	await go(u.kiosk.to_global(Vector3(0, 0, 4.2)), 0.6, 5.0)
	print("WALK kiosk: he stands %.1f from the prompt, floor %s" % [flat(u.kiosk.to_global(Vector3(0, 0, 3.2))), p.is_on_floor()])
	var above: Vector3 = p.global_position
	var shown := 0
	for n in w.get_children():
		if n is Node3D and n.visible:
			shown += 1
	u.enter()
	await L.wait(2.4)
	v = u.vault
	print("STORY down: quest stage %d, in hall %d of %d" % [Game.quest_stage("um_" + u.world), v.here, v.rooms.size()])
	var bad: int = await halls()
	# The clerk, the letter and the way up
	await go(out(v.rooms[-1], Vector3(0, 0, 9.4)), 0.6, 6.0)
	u._clerk()
	await tick()
	await talk_through()
	await L.wait(0.3)
	print("STORY letter: stage %d, letter gone %s" % [Game.quest_stage("um_" + u.world), not v.letter.visible])
	await go(out(v.rooms[-1], Vector3(-5.6, 0, 14.6)), 0.8, 6.0)
	u.leave()
	await L.wait(2.0)
	var back := 0
	for n in w.get_children():
		if n is Node3D and n.visible:
			back += 1
	print("STORY up: %.1f from where he went in, %d of %d things shown again, floor %s, station gone %s" % [p.global_position.distance_to(above), back, shown, p.is_on_floor(), u.vault == null])
	var n: NPC = w.npcs.get(u.about["to"])
	print("STORY %s marker '%s' prompt '%s'" % [n.display_name, n.marker_check.call(), n.interact_point.prompt])
	p.global_position = n.global_position + Vector3(1.4, 0.4, 0)
	await L.wait(0.2)
	n.interact_point.action.call()
	await tick()
	await talk_through()
	await L.wait(0.3)
	print("STORY delivered: done %s, %d of 13" % [Game.is_quest_done("um_" + u.world), Post.delivered()])
	print("FRONTIER UNDERMAIL DONE ", id, " ", bad, " halls stuck")
