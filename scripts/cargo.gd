extends Node3D
## Cargo voyages: take a contract from a trade board, carry the crates to another
## island's harbour ring, and get paid by distance, speed and the cargo's condition.

const Toon = preload("res://scripts/toon.gd")

const GOODS := [
	["salt fish", false], ["lamp oil", false], ["coils of rope", false], ["sailcloth", false],
	["iron nails", false], ["tea chests", false], ["glass lanterns", true], ["powder kegs", true],
]
const RING_R := 6.0

var main: Node
var job: Dictionary = {}
var marker: Node3D
var crates: Node3D
var ring_mat: StandardMaterial3D
var t := 0.0
var late_warned := false


func active() -> bool:
	return not job.is_empty()


func destinations(origin: String) -> Array:
	var names := ["Home Isle", "Breezy Isle", "Stone Isle", "Ruin Isle", "Gull Rock", "Brawler's Ring", "Windspire Islet", "Emberwick Isle", "Hookspire"]
	if main.fort_freed:
		names.append("Redsail Fort")
	if main.reach_cleared:
		names.append("Wreckers' Reach")
	var out: Array = []
	for isl in main.islands:
		if names.has(isl.name) and isl.name != origin and not out.any(func(o): return o.name == isl.name):
			out.append(isl)
	return out


func island(n: String) -> Dictionary:
	for isl in main.islands:
		if isl.name == n:
			return isl
	return {}


func offers(origin: String, count := 3) -> Array:
	## A fresh set of contracts from this board. Seeded by the day so they change over time.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(origin) + main.cargo_rolls * 7919 + main.voyages_done * 131
	var from: Dictionary = island(origin)
	var dests := destinations(origin)
	var out: Array = []
	for k in count:
		if dests.is_empty():
			break
		var d: Dictionary = dests.pop_at(rng.randi() % dests.size())
		var g: Array = GOODS[rng.randi() % GOODS.size()]
		var dist: float = Vector2(d.pos.x - from.pos.x, d.pos.z - from.pos.z).length()
		var pay := int(round((15.0 + dist * 0.16) * (1.3 if g[1] else 1.0) * (1.25 if main.voyages_done >= 5 else 1.0) * (1.3 if main.deep_hold else 1.0)))
		var limit := ceilf(dist / 10.0 + 35.0)
		out.append({"from": origin, "to": d.name, "goods": g[0], "fragile": g[1], "pay": pay, "limit": limit, "time": limit, "condition": 1.0})
	return out


func offer_text(o: Dictionary) -> String:
	return "%s to %s  (%d doubloons, %d:%02d)%s" % [o.goods.capitalize(), o.to, o.pay, int(o.limit) / 60, int(o.limit) % 60, "  FRAGILE" if o.fragile else ""]


func start(o: Dictionary) -> void:
	job = o.duplicate()
	late_warned = false
	var tp := target_pos()
	job.tx = tp.x
	job.tz = tp.z
	_build_marker()
	_build_crates()


func cancel(msg := "") -> void:
	if job.is_empty():
		return
	job = {}
	if marker:
		marker.queue_free()
		marker = null
	if crates:
		crates.queue_free()
		crates = null
	if msg != "":
		main.hud.show_message(msg, 3.5)


func load_job(d: Dictionary) -> void:
	if d.is_empty() or island(str(d.get("to", ""))).is_empty():
		return
	start(d)


func target_pos() -> Vector3:
	if job.has("tx"):
		return Vector3(job.tx, 0, job.tz)
	var d: Dictionary = island(job.to)
	var f: Dictionary = island(job.from)
	var dir := Vector3(f.pos.x - d.pos.x, 0, f.pos.z - d.pos.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.RIGHT
	var dpos: Vector3 = d.pos
	var dr: float = d.r
	var centre := Vector3(dpos.x, 0, dpos.z)
	var best: Vector3 = centre + dir * (dr + 9.0)
	if not is_inside_tree():
		return best
	# Swing round the island until the ring sits in open water.
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = RING_R + 0.5
	q.shape = sh
	q.collision_mask = 1
	for k in 18:
		var ang := (k + 1) / 2 * deg_to_rad(20.0) * (1.0 if k % 2 == 0 else -1.0)
		var cand: Vector3 = centre + dir.rotated(Vector3.UP, ang) * (dr + 9.0)
		q.transform = Transform3D(Basis(), cand + Vector3(0, 0.6, 0))
		var clear := true
		for h in space.intersect_shape(q, 8):
			var col: Node3D = h.collider
			var cp := col.global_position
			if Vector2(cp.x - centre.x, cp.z - centre.z).length() > 1.0:
				clear = false
				break
		if clear:
			best = cand
			break
	return best


func _build_marker() -> void:
	if marker:
		marker.queue_free()
	marker = Node3D.new()
	main.add_child(marker)
	marker.global_position = target_pos()
	ring_mat = Toon.unshaded(Color(1.0, 0.8, 0.35, 0.75), true)
	var ring := MeshInstance3D.new()
	ring.mesh = Toon.torus(RING_R - 0.25, RING_R + 0.15, 40, 6)
	ring.material_override = ring_mat
	ring.scale = Vector3(1, 0.15, 1)
	ring.position.y = 0.15
	marker.add_child(ring)
	for k in 2:
		var b := Node3D.new()
		b.position = Vector3(-RING_R if k == 0 else RING_R, 0, 0)
		marker.add_child(b)
		Toon.add(b, Toon.cyl(0.35, 0.5, 1.4, 8), Color(0.75, 0.2, 0.15) if k == 0 else Color(0.2, 0.45, 0.25), Vector3(0, 0.4, 0))
		Toon.add(b, Toon.cyl(0.36, 0.36, 0.3, 8), Color(0.9, 0.88, 0.8), Vector3(0, 0.75, 0))
		Toon.add(b, Toon.cyl(0.05, 0.05, 1.2, 5), Color(0.2, 0.18, 0.16), Vector3(0, 1.6, 0))
		var lamp := Toon.add(b, Toon.box(Vector3(0.3, 0.36, 0.3)), Color(1.0, 0.8, 0.4), Vector3(0, 2.3, 0), Vector3.ZERO, Vector3.ONE, false)
		lamp.material_override = Toon.unshaded(Color(1.0, 0.82, 0.45))
	var beam := MeshInstance3D.new()
	beam.mesh = Toon.cyl(0.5, 0.5, 120.0, 10)
	var bm := Toon.unshaded(Color(1.0, 0.78, 0.35, 0.2), true)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.disable_fog = true
	beam.material_override = bm
	beam.position.y = 60.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(beam)


func _build_crates() -> void:
	if crates:
		crates.queue_free()
	crates = Node3D.new()
	main.boat.visual.add_child(crates)
	var y: float = main.boat.DECK_Y
	var wood := Color(0.55, 0.4, 0.25) if not job.fragile else Color(0.42, 0.3, 0.22)
	var spots := [Vector3(-0.42, 0, -1.0), Vector3(0.42, 0, -1.05), Vector3(0.0, 0, -1.55), Vector3(-0.3, 0.48, -1.05)]
	for k in spots.size():
		var c := Node3D.new()
		c.position = spots[k] + Vector3(0, y + 0.24, 0)
		c.rotation.y = randf_range(-0.3, 0.3)
		crates.add_child(c)
		if job.goods == "powder kegs" or job.goods == "lamp oil":
			Toon.add(c, Toon.cyl(0.2, 0.2, 0.46, 10), wood, Vector3.ZERO)
			Toon.add(c, Toon.cyl(0.215, 0.215, 0.05, 10), Color(0.25, 0.25, 0.27), Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, false)
			Toon.add(c, Toon.cyl(0.215, 0.215, 0.05, 10), Color(0.25, 0.25, 0.27), Vector3(0, -0.14, 0), Vector3.ZERO, Vector3.ONE, false)
		else:
			Toon.add(c, Toon.box(Vector3(0.46, 0.46, 0.46)), wood, Vector3.ZERO)
			Toon.add(c, Toon.box(Vector3(0.48, 0.07, 0.48)), wood.darkened(0.3), Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, false)
			Toon.add(c, Toon.box(Vector3(0.48, 0.07, 0.48)), wood.darkened(0.3), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, false)
		if job.fragile:
			Toon.add(c, Toon.box(Vector3(0.2, 0.2, 0.02)), Color(0.85, 0.2, 0.15), Vector3(0, 0.05, 0.24), Vector3.ZERO, Vector3.ONE, false)


func on_hit() -> void:
	## A shot struck the boat: some of the cargo is smashed.
	if job.is_empty():
		return
	job.condition = maxf(job.condition - (0.2 if job.fragile else 0.08), 0.0)
	_check_ruined()


func _check_ruined() -> void:
	if job.condition <= 0.0:
		cancel("The %s are ruined! The contract is void." % job.goods)


func _process(delta: float) -> void:
	t += delta
	if job.is_empty():
		return
	if ring_mat:
		ring_mat.albedo_color.a = 0.55 + sin(t * 3.0) * 0.25
	if main.state != "play":
		return
	job.time -= delta
	if job.time < 0.0 and not late_warned:
		late_warned = true
		main.hud.show_message("You're late! The pay drops the longer you take.", 3.0)
	var b: Node3D = main.boat
	if b.water > 0.4 and main.player.in_boat:
		job.condition = maxf(job.condition - (b.water - 0.4) * (0.3 if job.fragile else 0.15) * delta, 0.0)
		_check_ruined()
		if job.is_empty():
			return
	if main.player.in_boat and marker:
		var d := b.global_position - marker.global_position
		d.y = 0.0
		if d.length() < RING_R + 1.5:
			_deliver()


func payout() -> int:
	var late := maxf(-job.time, 0.0)
	var mult := 1.5 if job.time >= 0.0 else maxf(1.0 - late / 120.0, 0.4)
	return int(round(job.pay * mult * (0.3 + 0.7 * job.condition)))


func _deliver() -> void:
	var amount := payout()
	var on_time: bool = job.time >= 0.0
	var cond := int(round(job.condition * 100.0))
	var goods: String = job.goods
	var to: String = job.to
	cancel()
	main.on_cargo_delivered(amount, on_time, cond, goods, to)


func hud_text() -> String:
	if job.is_empty():
		return ""
	var tm := int(ceil(absf(job.time)))
	var clock := "%d:%02d" % [tm / 60, tm % 60]
	return "Deliver %s to %s   %s   cargo %d%%" % [job.goods, job.to, clock if job.time >= 0.0 else "LATE " + clock, int(round(job.condition * 100.0))]
