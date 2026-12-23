extends RefCounted
## Walks the post round in one world's new quarter the way anybody would: takes the satchel, goes on foot to every door in turn, up the
## outside stairs where somebody lives over somebody else, knocks once at a wrong door, and says how long it took. Then every other
## door is knocked at, to hear what they say.
var L
var w
var p: Player

func go(to: Vector3, limit := 9.0, near := 0.7) -> bool:
	var t := 0.0
	var stuck := 0.0
	var last := p.global_position
	while t < limit:
		var d := (to - p.global_position) * Vector3(1, 0, 1)
		if d.length() < near:
			break
		p.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
		if p.global_position.distance_to(last) < 0.02:
			stuck += 1.0 / 60.0
			if stuck > 1.2:
				break
		else:
			stuck = 0.0
		last = p.global_position
	Input.action_release("move_forward")
	return ((to - p.global_position) * Vector3(1, 0, 1)).length() < near + 0.3

func walk(to: Vector3) -> bool:
	for at in Townsfolk.here.way(p.global_position, to):
		if not await go(at, 6.0, 0.8):
			return false
	return await go(to, 4.0)

func visit(q: Quarter, d: Dictionary) -> bool:
	var at: Vector3 = d["at"]
	if p.global_position.y > q.seat.y + 2.0:
		# Down again first, over the side of whichever terrace he is on
		for s in q.stairs:
			if (s[2] as Vector3).distance_to(p.global_position) < 7.0:
				await go(s[2])
				await go(s[1])
				await go(s[0], 6.0)
	if at.y > q.seat.y + 2.0:
		var best: Array = q.stairs[0]
		for s in q.stairs:
			if (s[2] as Vector3).distance_to(at) < (best[2] as Vector3).distance_to(at):
				best = s
		if not (await walk(best[0]) and await go(best[1], 6.0) and await go(best[2], 4.0)):
			return false
		return await go(at, 4.0) and absf(p.global_position.y - at.y) < 1.2
	return await walk(at)

func press() -> void:
	await L.get_tree().process_frame
	Input.action_press("interact")
	for k in 3:
		await L.get_tree().physics_frame
	Input.action_release("interact")
	for k in 4:
		await L.get_tree().physics_frame

func run(p_l) -> void:
	L = p_l
	var id := OS.get_environment("CC_WORLD")
	w = await L.level(id, {"wait": 0.5, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	p = w.player
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	for k in 600:
		if Townsfolk.here and Townsfolk.here.ready_to_walk:
			break
		await L.wait(0.1)
	var q: Quarter = w.get_node("Quarter")
	var r: PostRound = q.get_node("PostRound")
	var post: Array = q.plan["post"]
	p.global_position = q.to_global(Vector3(0.6, 0.4, 24.0))
	await L.wait(0.5)
	await walk(q.to_global(Vector3(post[0], 0, post[1]) + Basis(Vector3.UP, deg_to_rad(post[2])) * Vector3(0.2, 0, 1.5)))
	print("ROUND %s: at the satchel, prompt '%s'" % [id, p._interact_target.prompt if "_interact_target" in p and p._interact_target else "?"])
	r.start()
	var lost := []
	var first := true
	var took := 0.0
	while r.busy:
		var d: Dictionary = r.bag[0]
		if first:
			first = false
			for o in q.doors:
				if o != d and (o["at"] as Vector3).y < q.seat.y + 1.0:
					var was := r.left
					await visit(q, o)
					var before := r.left
					await press()
					print("ROUND   a wrong door cost %.1f s (%s)" % [before - r.left, o["who"]])
					await L.wait(0.8)
					break
		var ok: bool = await visit(q, d)
		if not ok:
			lost.append("%s at %s, he is at %s" % [d["who"], q.to_local(d["at"]).snappedf(0.1), q.to_local(p.global_position).snappedf(0.1)])
			p.global_position = (d["at"] as Vector3) + Vector3.UP * 0.4
			await L.wait(0.3)
		took = PostRound.LIMIT - r.left
		var had := r.given
		await press()
		if r.busy and r.given == had:
			lost.append("%s would not take it" % d["who"])
			r._try(d)
		await L.wait(0.45)
	print("ROUND %s: %d delivered, clock at %.1f s, best %d to spare, won %s, credits prize paid; could not walk to: %s" % [id, r.given, took, int(Pastime.best(PostRound.key(q.world))), Pastime.won(PostRound.key(q.world)), lost])
	var far := []
	for d in q.doors:
		if not await visit(q, d):
			far.append("%s: at %s wanted %s" % [d["who"], q.to_local(p.global_position).snappedf(0.1), q.to_local(d["at"]).snappedf(0.1)])
			p.global_position = (d["at"] as Vector3) + Vector3.UP * 0.4
			await L.wait(0.2)
	print("ROUND %s: every door on foot, %d of %d; not: %s" % [id, q.doors.size() - far.size(), q.doors.size(), far])
