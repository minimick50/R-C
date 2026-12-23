extends RefCounted
## Watches the townsfolk of one world for a minute: how much of the town they can reach, how far they walk, whether any of them
## ends up inside something solid, and how long it takes to work the town out.
func run(L) -> void:
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 0.2, "flags": [id + "_intro", "intro_done"]})
	var t = w.get_node_or_null("Townsfolk")
	if t == null:
		print("FOLK %s none" % id)
		return
	for k in 300:
		if t.ready_to_walk:
			break
		await L.wait(0.1)
	await L.skip()
	print("FOLK %s: %d footholds, %d joined up, %d people" % [id, t._floor.size(), t._open.size(), t._people.size()])
	if not t.ready_to_walk:
		return
	w.player.set_physics_process(false)
	w.player.global_position = Vector3(t.mid.x, Terrain.height_at(t.mid.x, t.mid.y) + 30.0, t.mid.y)
	var gone := {}
	var last := {}
	var inside := {}
	var chats := 0
	var folk := []
	folk.append_array(t._people)
	for n in L.get_tree().get_nodes_in_group("npc"):
		if n.wander:
			folk.append(n)
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var b := SphereShape3D.new()
	b.radius = 0.25
	q.shape = b
	for k in 240:
		await L.wait(0.25)
		for p in folk:
			if last.has(p):
				gone[p] = gone.get(p, 0.0) + (p.global_position - last[p]).length()
			last[p] = p.global_position
			if "_with" in p and p._with:
				chats += 1
			q.transform = Transform3D(Basis.IDENTITY, p.global_position + Vector3.UP * 0.95)
			for o in space.intersect_shape(q, 4):
				if not (o.collider is CharacterBody3D or o.collider is AnimatableBody3D or o.collider.get_parent() is NPC):
					inside[p] = "%s at %s in %s %s" % [p.name if p is NPC else "walker", p.global_position.round(), o.collider.get_parent().name, o.collider.global_position.round()]
	var line := ""
	for p in folk:
		line += "%s%.0f " % ["~" if p is NPC else "", gone.get(p, 0.0)]
	print("FOLK %s: metres walked in a minute %s, chatting %d%% of the time, inside something %d %s" % [id, line, chats * 100 / (240 * t._people.size()), inside.size(), str(inside.values()).left(200)])
	# Jax drops in on one of them, and on the child
	for p in [t._people[1], t._people[0]]:
		w.player.set_physics_process(true)
		p._hush = 0.0
		var at: Vector3 = p.global_position + Vector3(1.6, 0.4, 0)
		w.player.respawn(at, 0.0)
		await L.wait(0.7)
		print("FOLK %s: '%s'" % [id, p._bubble.text])
	var kid = t._people[0]
	var far := Vector3.ZERO
	far = t.somewhere(kid.global_position, 9.0, 14.0)
	w.player.respawn(far + Vector3.UP * 0.4, 0.0)
	await L.wait(9.0)
	print("FOLK %s: the child was %.0f m away and is now %.1f" % [id, 12.0, kid.global_position.distance_to(w.player.global_position)])
