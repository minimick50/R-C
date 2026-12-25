class_name Tidy
extends RefCounted
## Levels are built in layers: the lie of the land, the story, then years of extra streets, stalls, crates and rocks. A later layer does
## not know what an earlier one put down, so once everything is standing this looks at every person and every thing to pick up, and
## whatever has ended up inside something is moved to the nearest place where it can be seen and reached. People do the same for
## themselves whenever the story moves them.

const TURNS := 16
## Scenery that nobody will miss from one side of a wall to the other.
const LOOSE := ["prop_crate", "prop_crate_wood", "prop_barrel", "prop_bench", "planter", "ac_unit", "vending", "pipe_stack", "hay_bale", "cart", "parcel_heap",
	"parcel_stack", "topiary", "log_pile", "fish_traps", "sled", "hover_truck", "generator", "rowboat", "cable_reel"]

## What has to stop somebody who walks into it, wherever it was put: how big it is comes from Dressing.SOLID, or from here.
const FIRM := {
	"telescope": [], "terminal": [], "cable_reel": [], "postbox": [], "generator": [], "antenna": [], "sat_dish": [], "ruin_column": [],
	"milestone": [], "signpost": [], "vent": [],
	"prop_floodlight": [0.4, 4.0], "lamp_street": [0.14, 3.2], "lamp_pole": [0.16, 3.2], "lamp_lantern": [0.16, 3.2],
	"lamp_gold": [0.18, 3.4], "lamp_coral": [0.2, 3.0],
	"lamp_paper": [0.14, 3.0], "road_post": [0.14, 3.0], "post_box": [0.52, 1.8], "parcel_stack": [2.2, 1.6, 1.5], "fair_lamp": [0.16, 4.0],
	"lamp": [0.16, 2.9], "prop_fence": [2.56, 1.2, 0.16], "gate_tower": [2.6, 11.0, 2.6], "crystals": [0.65, 1.8],
}

## The same for things of an awkward shape: these get the very shape they are drawn in, all of a kind sharing one.
const EXACT := ["crystals", "stump", "pots", "anchor", "anchor_block", "skeleton", "prop_bench", "parcel_stack", "planter", "ruin_head",
	"ruin_arch", "forge_leaf",
	"prop_container", "prop_crate_wood", "giant_shell", "arch", "tank", "well", "shrine", "cocoon", "rowboat", "dropship", "lift_frame",
	"spire", "ice_cave", "brazier",
	"telescope", "pipe_stack", "fish_traps", "gantry", "krell_frigate", "signpost", "great_tree", "snowcat", "burrow", "yard_wall",
	"court_wall_broken", "log_pile",
	"observatory", "drill_rig", "obelisk", "gauge_tower", "storm", "prop_stall", "souk", "horse", "chime",
	"colossus_head", "great_anvil", "tower", "wreck_pod", "flak", "smelter", "teacup", "shipwreck", "forge_pillar_broken", "column_broken", "golf_bag",
	"bridge_stump", "stack", "lava_pump", "comet_station", "glass_furnace", "town_mast", "greenhouse", "coral_spire", "ice_spikes", "ticket_booth"]

static func run(scene: Node) -> void:
	for i in 3:
		await scene.get_tree().physics_frame
		if not is_instance_valid(scene) or not scene.is_inside_tree():
			return
	var tree := scene.get_tree()
	Chores.begin()
	for n: Variant in tree.get_nodes_in_group("npc") + tree.get_nodes_in_group("enemy") + scene.find_children("*", "Pickup", true, false):
		if Chores.due():
			await tree.process_frame
			if not is_instance_valid(scene) or not scene.is_inside_tree():
				return
			await tree.physics_frame
			Chores.begin()
		if not is_instance_valid(scene) or not scene.is_inside_tree():
			return
		if not is_instance_valid(n) or not n.is_inside_tree() or n.is_queued_for_deletion():
			continue
		if n is NPC:
			person(n)
		elif n is Enemy:
			# They saw to themselves on arrival, but what was moved or made solid since may have closed round them
			if not n.active and not n.type in ["hornet", "paperwing", "duneborer"]:
				robot(n)
		elif n is Pickup:
			thing(n)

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

## The same place, or the nearest to it with nothing in the way. `n` is anything in the level.
static func clear(n: Node3D, at: Vector3, r: float) -> Vector3:
	if _free(n, at, r, maxf(1.8, r * 2.0), []):
		return at
	var spot := _spot(n, at, r, maxf(1.8, r * 2.0), [])
	return at if spot == Vector3.INF else spot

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

# ------------------------------------------------------------------ scenery, worked out on paper before anything is welded together
## One thing with a flat outline: where, how it is turned, half its size, and from what height to what height.
class Lump:
	var body: StaticBody3D
	var shape: CollisionShape3D
	var at: Vector2
	var turn: float
	var half: Vector2
	var low: float
	var high: float

	## How far `o` has to go to be clear of this, for each of the four ways out, nearest first. Empty if it is clear already.
	func ways_out(o: Lump, slack: float) -> Array:
		if o.low > high - 0.25 or o.high < low + 0.25:
			return []
		var d := (o.at - at).rotated(turn)
		var a := o.turn - turn
		var ox := absf(cos(a)) * o.half.x + absf(sin(a)) * o.half.y
		var oy := absf(sin(a)) * o.half.x + absf(cos(a)) * o.half.y
		var px := half.x + ox - absf(d.x)
		var py := half.y + oy - absf(d.y)
		if px <= slack or py <= slack:
			return []
		var out := [Vector2(px if d.x >= 0.0 else -px, 0), Vector2(0, py if d.y >= 0.0 else -py),
			Vector2(-(half.x + ox + absf(d.x)) * signf(d.x + 0.0001), 0), Vector2(0, -(half.y + oy + absf(d.y)) * signf(d.y + 0.0001))]
		out.sort_custom(func(x, y): return x.length_squared() < y.length_squared())
		return out.map(func(v): return (v as Vector2).rotated(-turn))

static func _lump(cs: CollisionShape3D, body: StaticBody3D) -> Lump:
	var size := Vector3.ZERO
	if cs.shape is BoxShape3D:
		size = (cs.shape as BoxShape3D).size
	elif cs.shape is CylinderShape3D:
		var c := cs.shape as CylinderShape3D
		size = Vector3(c.radius * 1.8, c.height, c.radius * 1.8)
	elif cs.shape is SphereShape3D:
		size = Vector3.ONE * (cs.shape as SphereShape3D).radius * 1.8
	else:
		return null
	var t := cs.global_transform
	if t.basis.y.normalized().y < 0.88 and not cs.shape is SphereShape3D:
		return null
	size *= t.basis.get_scale()
	var l := Lump.new()
	l.body = body
	l.shape = cs
	l.at = Vector2(t.origin.x, t.origin.z)
	l.turn = t.basis.get_euler().y
	l.half = Vector2(size.x, size.z) * 0.5
	l.low = t.origin.y - size.y * 0.5
	l.high = t.origin.y + size.y * 0.5
	return l

static func _boulder(cs: CollisionShape3D, body: StaticBody3D) -> Lump:
	var size := cs.global_basis.get_scale()
	var l := Lump.new()
	l.body = body
	l.shape = cs
	l.at = Vector2(cs.global_position.x, cs.global_position.z)
	l.turn = cs.global_rotation.y
	l.half = Vector2(size.x * 1.1, size.z * 0.8)
	l.low = cs.global_position.y - size.y * 0.6
	l.high = cs.global_position.y + size.y
	return l

## A little every frame. False if the level was closed in the meantime.
static func clutter(scene: Node) -> bool:
	var tree := scene.get_tree()
	Chores.begin()
	var big: Array[Lump] = []
	var loose: Array[Lump] = []
	var grown: Array[Lump] = []
	var every := {}                # all of it, by the square of ground it stands on
	for n: Variant in scene.find_children("*", "StaticBody3D", true, false):
		if Chores.due():
			await tree.process_frame
			if not is_instance_valid(scene) or not scene.is_inside_tree():
				return false
			Chores.begin()
		if not is_instance_valid(n):
			continue
		var b := n as StaticBody3D
		if b is AnimatableBody3D or b.collision_layer & 1 == 0 or b.get_parent() is NPC:
			continue
		var shapes := b.get_children().filter(func(c): return c is CollisionShape3D and not c.disabled)
		var what := ""
		for c in b.get_children():
			if c.scene_file_path != "":
				what = c.scene_file_path.get_file().get_basename()
				break
		var boulders: bool = b.get_meta("rocks", "") in ["rock", "rock_bare", "basalt"]
		for cs: CollisionShape3D in shapes:
			var l := _lump(cs, b)
			if boulders:
				l = _boulder(cs, b)
			if l == null:
				continue
			var area := l.half.x * l.half.y * 4.0
			if area < 400.0:
				for x in range(floori((l.at.x - l.half.length()) / 6.0), floori((l.at.x + l.half.length()) / 6.0) + 1):
					for z in range(floori((l.at.y - l.half.length()) / 6.0), floori((l.at.y + l.half.length()) / 6.0) + 1):
						every.get_or_add(Vector2i(x, z), []).append(l)
			if shapes.size() == 1 and what in LOOSE and b.get_script() == null and area < 24.0:
				loose.append(l)
			elif b.has_meta("plant") or boulders:
				grown.append(l)
			elif shapes.size() > 6 and what == "" and l.half.x < 2.6 and is_equal_approx(l.half.x, l.half.y):
				grown.append(l)
			elif area > 0.2 and area < 420.0 and l.high - l.low > 2.2:
				big.append(l)
	var placed: Array[Lump] = big.duplicate()
	for l in loose:
		if Chores.due():
			await tree.process_frame
			if not is_instance_valid(scene) or not scene.is_inside_tree():
				return false
			Chores.begin()
		if not is_instance_valid(l.body):
			continue
		if not _settle_lump(l, placed.filter(func(o): return (o.at - l.at).length_squared() < 1400.0)):
			l.body.queue_free()
			continue
		placed.append(l)
	var floors := tree.get_nodes_in_group("star_floor").map(func(f): return [Vector2(f.global_position.x, f.global_position.z), f.get_meta("arena")])
	# A tree or a boulder in the middle of a house was there first, but the house is staying
	for l in grown:
		if Chores.due():
			await tree.process_frame
			if not is_instance_valid(scene) or not scene.is_inside_tree():
				return false
			Chores.begin()
		if not is_instance_valid(l.shape):
			continue
		if l.body.has_meta("rocks") and floors.any(func(f): return f[0].distance_to(l.at) < f[1] + l.half.y * 0.5):
			_fell(scene, l)
			continue
		for h in big:
			if absf(h.at.x - l.at.x) > 25.0 or absf(h.at.y - l.at.y) > 25.0 or not is_instance_valid(h.shape):
				continue
			if h.half.x * h.half.y > 2.0 and h.body != l.body and l.low < h.high - 0.5 and l.high > h.low + 0.5:
				var d := (l.at - h.at).rotated(h.turn)
				var round_ := h.shape.shape is CylinderShape3D and d.length() < h.half.x / 0.9
				if round_ or absf(d.x) < h.half.x + l.half.x * 0.4 and absf(d.y) < h.half.y + l.half.x * 0.4:
					_fell(scene, l)
					break
	# Last, once nothing is going to be moved any more
	return await _firm_up(scene, every)

static func _firm_up(scene: Node, every: Dictionary) -> bool:
	for n: Variant in scene.find_children("*", "Node3D", true, false):
		if Chores.due():
			await scene.get_tree().process_frame
			if not is_instance_valid(scene) or not scene.is_inside_tree():
				return false
			Chores.begin()
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			continue
		var what: String = n.scene_file_path.get_file().get_basename() if n.scene_file_path != "" else ""
		if not (FIRM.has(what) or what in EXACT) or not _shown(n, scene) or _minded(n, scene):
			continue
		if what in EXACT:
			_exactly(scene, n)
			continue
		var t := (n as Node3D).global_transform
		if t.basis.y.normalized().y < 0.95:
			continue
		var at := Vector2(t.origin.x, t.origin.z)
		var core := false
		for l: Lump in every.get(Vector2i(floori(at.x / 6.0), floori(at.y / 6.0)), []):
			var d := (at - l.at).rotated(l.turn)
			if l.low < t.origin.y + 1.0 and l.high > t.origin.y + 0.5 and absf(d.x) < l.half.x + 0.05 and absf(d.y) < l.half.y + 0.05:
				core = true
				break
		if core:
			continue
		var size: Array = FIRM[what]
		if size.is_empty():
			size = Dressing.SOLID[what]
		var s := t.basis.get_scale().x
		var b := StaticBody3D.new()
		scene.add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, t.basis.get_euler().y), t.origin)
		if size.size() == 2:
			Build.collider_cyl(b, size[0] * s, size[1] * s, Vector3(0, size[1] * s * 0.5, 0))
		else:
			Build.collider_box(b, Vector3(size[0], size[1], size[2]) * s, Vector3(0, size[1] * s * 0.5, 0))
	return true

## Whether it is there to be seen. A land beyond the pass is put away until somebody comes near, but it is there all the same.
static func _shown(n: Node, scene: Node) -> bool:
	while n and n != scene:
		if n is Node3D and not (n as Node3D).visible:
			var land := n.get_parent() as Frontier
			if land == null or not land.put_away(n):
				return false
		n = n.get_parent()
	return true

static var _skins := {}

## The outline of a mesh for things to bump into. Of a detailed one, one of the plainer versions that it is drawn with from far off.
static func _skin_of(mesh: Mesh) -> Shape3D:
	var src := mesh as ArrayMesh
	if src == null:
		return mesh.create_trimesh_shape()
	var faces := PackedVector3Array()
	for i in src.get_surface_count():
		var arr := src.surface_get_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if arr[Mesh.ARRAY_INDEX] == null:
			faces.append_array(v)
			continue
		var whole: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for q in (OneShadow._thin(src, i, whole, minf(1.0, 1200.0 / whole.size())) if whole.size() > 1500 else whole):
			faces.append(v[q])
	var s := ConcavePolygonShape3D.new()
	s.set_faces(faces)
	return s

static func _exactly(scene: Node, n: Node) -> void:
	var b := StaticBody3D.new()
	b.set_meta("skin", n.scene_file_path.get_file().get_basename())
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		if m.mesh == null or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if not _skins.has(m.mesh):
			_skins[m.mesh] = _skin_of(m.mesh)
		var cs := CollisionShape3D.new()
		cs.shape = _skins[m.mesh]
		b.add_child(cs)
		cs.transform = m.global_transform
	scene.add_child(b)

## Whether something is in the care of a script that may move it about: anything but the level itself and the layers that only build.
static func _minded(n: Node, scene: Node) -> bool:
	while n and n != scene:
		if n is CharacterBody3D or n is AnimatableBody3D or (n.get_script() and not (n is Frontier or n is Quarter or n is Landing or n is Dressing)):
			return true
		n = n.get_parent()
	return false

## Finds a loose thing a clear place by whatever it is standing in. False if there is none.
static func _settle_lump(l: Lump, placed: Array) -> bool:
	for pass_ in 4:
		var against: Lump = null
		var ways := []
		for o in placed:
			if (o.at - l.at).length_squared() > 900.0:
				continue
			ways = o.ways_out(l, 0.12)
			if not ways.is_empty():
				against = o
				break
		if against == null:
			return true
		var gone := false
		for way: Vector2 in ways:
			var by := way + way.normalized() * 0.12
			var was := l.at
			l.at += by
			if by.length() < 7.0 and placed.all(func(o): return (o.at - l.at).length_squared() > 900.0 or o.ways_out(l, 0.12).is_empty()):
				var lift := 0.0
				var was_ground := Terrain.height_at(was.x, was.y)
				if absf(was_ground - l.low) < 0.6:
					lift = Terrain.height_at(l.at.x, l.at.y) - was_ground
				if absf(lift) < 1.2:
					l.body.global_position += Vector3(by.x, lift, by.y)
					l.low += lift
					l.high += lift
					gone = true
					break
			l.at = was
		if not gone:
			return false
	return true

static func _fell(scene: Node, l: Lump) -> void:
	l.shape.disabled = true
	if l.body.has_meta("plant"):
		(l.body.get_meta("plant") as Node3D).visible = false
		return
	var p := Vector3(l.at.x, l.low, l.at.y)
	for n in scene.find_children("*", "MultiMeshInstance3D", true, false):
		var m := n as MultiMeshInstance3D
		if m.multimesh == null or not (m.global_transform * m.get_aabb()).grow(1.0).has_point(p + Vector3.UP):
			continue
		for i in m.multimesh.instance_count:
			var t := m.multimesh.get_instance_transform(i)
			var q := m.global_transform * t.origin
			if Vector2(q.x, q.z).distance_to(l.at) < 0.7:
				m.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))
