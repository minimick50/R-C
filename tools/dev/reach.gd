extends RefCounted
## Spreads out from where Jax lands, over everything he can walk, climb and jump to, and says which people and things it never came
## near. Barriers that a quest opens are taken to be open, and it also starts from every quest marker and every robot, because rails,
## pads and gliders reach places that legs do not. Run through _look.gd (CC_TEST=script, CC_WORLD=...).

const STEP := 1.25
const UP := 2.7            # a double jump
const GAPS := [2, 3, 5]    # steps across, jumping

var _space: PhysicsDirectSpaceState3D
var _been := {}
var _capsule: PhysicsShapeQueryParameters3D

func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		_been = {}
		var w = await L.level(id, {"wait": 0.5, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			f._veil(false)
			f.set_process(false)
		for k in (w.barriers if "barriers" in w else {}):
			if w.barriers[k] is CollisionObject3D:
				w.barriers[k].collision_layer = 0
		w.player.collision_layer = 0
		await L.wait(1.0)
		_space = w.get_world_3d().direct_space_state
		_capsule = PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.32
		c.height = 1.5
		_capsule.shape = c
		_capsule.collision_mask = 1
		var seeds: Array = [w.player.global_position]
		for k in w.markers:
			if is_instance_valid(w.markers[k]) and not w.markers[k] is NPC:
				seeds.append(w.markers[k].global_position)
		for e in L.get_tree().get_nodes_in_group("enemy"):
			seeds.append(e.global_position)
		var t := Time.get_ticks_msec()
		var first := _flood([seeds[0]])
		_flood(seeds)
		print("REACH %s: %d places on foot from the start, %d in all, %.1f s" % [id, first, _been.size(), (Time.get_ticks_msec() - t) / 1000.0])
		var things := []
		for n in L.get_tree().get_nodes_in_group("npc"):
			if n.is_visible_in_tree() and not n.has_meta("stays"):
				things.append([n.display_name, n.global_position])
		for n in L.get_tree().get_nodes_in_group("interactable"):
			if not n.get_parent() is NPC:
				things.append(["use: " + n.prompt, n.global_position])
		for n in w.find_children("*", "Pickup", true, false):
			if n.kind != "credits" or n.uid != "":
				things.append([n.kind + " " + n.uid, n.global_position])
		for g in ["suitcase", "sea_glass", "small_kite", "lost_kite", "lost_gear", "lens_piece", "ice_parcel", "gold_duck", "city_tablet"]:
			for n in L.get_tree().get_nodes_in_group(g):
				if not n is Pickup:
					things.append([g, n.global_position])
		for x in things:
			if not _near(x[1]):
				print("AUDIT|%s|reach|%s|%.1f,%.1f,%.1f|cannot be reached on foot" % [id, x[0], x[1].x, x[1].y, x[1].z])
		print("AUDITED %s %d things" % [id, things.size()])

func _key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / STEP), roundi(p.y / 1.5), roundi(p.z / STEP))

func _floor(x: float, z: float, top: float, down: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, top - down, z), 1)
	for i in 3:
		var hit := _space.intersect_ray(q)
		if hit.is_empty():
			return Vector3.INF
		if hit["normal"].y > 0.62:
			_capsule.transform.origin = hit["position"] + Vector3.UP * 1.02
			if _space.intersect_shape(_capsule, 1).is_empty():
				return hit["position"]
		q.from = hit["position"] - Vector3.UP * 0.3      # under a roof or an awning there may be a floor too
	return Vector3.INF

func _flood(seeds: Array) -> int:
	var line: Array[Vector3] = []
	for s: Vector3 in seeds:
		var f := _floor(s.x, s.z, s.y + 1.2, 5.0)
		if f != Vector3.INF and not _been.has(_key(f)):
			_been[_key(f)] = true
			line.append(f)
	var i := 0
	while i < line.size() and line.size() < 160000:
		var p := line[i]
		i += 1
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				if _try(p, dx, dz, 1, UP, line):
					continue
				if dx == 0 or dz == 0:
					for g: int in GAPS:
						if _try(p, dx, dz, g, 1.6, line):
							break
	return line.size()

func _try(p: Vector3, dx: int, dz: int, g: int, up: float, line: Array[Vector3]) -> bool:
	var x := (roundi(p.x / STEP) + dx * g) * STEP
	var z := (roundi(p.z / STEP) + dz * g) * STEP
	var k0 := _key(Vector3(x, p.y, z))
	if _been.has(k0):
		return true
	var f := _floor(x, z, p.y + up, 14.0 if g == 1 else 8.0)
	if f == Vector3.INF:
		return false
	var k := _key(f)
	if _been.has(k):
		return true
	# Not through a wall
	var high := maxf(p.y, f.y) + 1.1
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, high, p.z), Vector3(x, high, z), 1)
	if not _space.intersect_ray(q).is_empty():
		return false
	_been[k] = true
	line.append(f)
	return true

func _near(p: Vector3) -> bool:
	var c := _key(p)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for dy in range(-3, 2):
				if _been.has(c + Vector3i(dx, dy, dz)):
					return true
	return false
