class_name Tidy
extends RefCounted
## Levels are built in layers: the lie of the land, the story, then years of extra streets, stalls, crates and rocks. A later layer does
## not know what an earlier one put down, so once everything is standing this looks at every person and every thing to pick up, and
## whatever has ended up inside something is moved to the nearest place where it can be seen and reached. People do the same for
## themselves whenever the story moves them.

const TURNS := 16

static func run(scene: Node) -> void:
	for i in 3:
		await scene.get_tree().physics_frame
		if not is_instance_valid(scene) or not scene.is_inside_tree():
			return
	for n in scene.get_tree().get_nodes_in_group("npc"):
		person(n)
	for p in scene.find_children("*", "Pickup", true, false):
		thing(p)

## Out of the wall, and feet on the floor.
static func person(n: NPC) -> void:
	if n.has_meta("stays") or not n.is_inside_tree():
		return
	var own := _bodies(n)
	var p := n.global_position
	var tall := maxf(n.model.tall * n.model.scale.y - 0.3, 0.9)
	if not _free(n, p, 0.28, tall, own) or _floor(n, p, 0.8, 1.2, own) == INF:
		var spot := _spot(n, p, 0.36, tall, own)
		if spot != Vector3.INF:
			n.shift(spot - p)
			p = spot
	var floor_ := _floor(n, p, 0.8, 1.2, own)
	if floor_ != INF and absf(floor_ - p.y) > 0.02:
		n.shift(Vector3(0, floor_ - p.y, 0))

## A crate has been put on top of a datapad, or a rock on the thorns.
static func thing(p: Pickup) -> void:
	if not p.resting():
		return
	var at := p.global_position
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	q.shape = ball
	q.transform.origin = at
	q.collision_mask = 1
	if _space(p).intersect_shape(q, 1).is_empty():
		return
	var spot := _spot(p, at, 0.4, 1.0, [])
	if spot != Vector3.INF:
		p.rest_at(spot + Vector3.UP * 0.75)

## A robot that is waiting for company stands on the ground, however high up it was dropped.
static func robot(e: Enemy) -> void:
	var own := _bodies(e)
	if not _free(e, e.global_position, 0.3, 1.0, own) or _floor(e, e.global_position, 0.6, 3.0, own) == INF:
		var spot := _spot(e, e.global_position, minf(e.hit_radius, 0.8), 1.4, own)
		if spot != Vector3.INF:
			e.global_position = spot
			e.home = spot
	var floor_ := _floor(e, e.global_position, 0.6, 3.0, own)
	if floor_ != INF:
		e.global_position.y = floor_ + 0.02

## Somewhere near home that somebody can stroll to in a straight line without going through anything or anybody.
static func stroll(n: NPC, home: Vector3, r: float) -> Vector3:
	var own := _bodies(n)
	var from := n.global_position
	for k in 6:
		var to := home + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		var steps := ceili(Vector2(to.x - from.x, to.z - from.z).length() / 0.6)
		var y := from.y
		var clear := true
		for i in range(1, steps + 1):
			var at := from.lerp(to, float(i) / steps)
			at.y = _floor(n, Vector3(at.x, y, at.z), 0.8, 0.8, own)
			if at.y == INF or not _free(n, at, 0.4, 1.4, own):
				clear = false
				break
			y = at.y
		if clear and steps > 0:
			return Vector3(to.x, y, to.z)
	return from

static func _space(n: Node3D) -> PhysicsDirectSpaceState3D:
	return n.get_world_3d().direct_space_state

static func _bodies(n: Node) -> Array[RID]:
	var out: Array[RID] = []
	if n is CollisionObject3D:
		out.append(n.get_rid())
	for c in n.find_children("*", "CollisionObject3D", true, false):
		out.append(c.get_rid())
	return out

static func _free(n: Node3D, feet: Vector3, r: float, h: float, own: Array[RID]) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = h
	q.shape = c
	q.transform.origin = feet + Vector3.UP * (h * 0.5 + 0.22)
	q.collision_mask = 1
	q.exclude = own
	return _space(n).intersect_shape(q, 1).is_empty()

static func _floor(n: Node3D, p: Vector3, up: float, down: float, own: Array[RID]) -> float:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p - Vector3.UP * down, 1)
	ray.exclude = own
	var hit := _space(n).intersect_ray(ray)
	return hit["position"].y if hit and (hit["normal"] as Vector3).y > 0.7 else INF

## The nearest place to stand with a clear way out of it.
static func _spot(n: Node3D, p: Vector3, r: float, h: float, own: Array[RID]) -> Vector3:
	for k in range(1, 14):
		for i in TURNS:
			var out := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / TURNS)
			var at := p + out * k * 0.4
			var y := _floor(n, at, 1.4, 1.6, own)
			if y == INF:
				continue
			at.y = y
			if not _free(n, at, r, h, own):
				continue
			# A gap between two crates is no use to anybody: there has to be room for Jax beside it
			for j in TURNS / 2:
				var by := at + Vector3.RIGHT.rotated(Vector3.UP, j * TAU / TURNS * 2.0) * 1.1
				var fy := _floor(n, by, 1.0, 1.0, own)
				if fy != INF and _free(n, Vector3(by.x, fy, by.z), 0.38, 1.7, own):
					return at
	return Vector3.INF
