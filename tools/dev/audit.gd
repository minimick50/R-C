extends Node
## Looks over a level the way a player would, and says what is wrong with where things are. Not part of the game.
## _test.gd adds one when CC_AUDIT is set, so it rides along with any automated playthrough and sees everybody in every place that a
## quest puts them. Each fault is one line:  AUDIT|world|what|who|x,y,z|fault|detail
##
## solid    inside something you bump into          inside   inside something you can see
## hidden   cannot be seen from any side            noroom   nowhere for Jax to stand and use it
## sunk     feet below the floor                    floating feet above it

const SIDES := 16
const REACH := 2.6
const THINGS := ["suitcase", "sea_glass", "small_kite", "old_letter", "lost_kite", "lost_gear", "lens_piece", "ice_parcel", "gold_duck", "fallen_star", "city_tablet", "hackable"]

var _seen := {}
var _last := {}
var _said := {}
var _tick := 0
var _scene: Node
var _walls: Array = []            # [box in the world, mesh instance], for everything you can see that stands still
var _walls_t := 0
var _faces := {}
var _pickups: Array = []
var checked := 0
var _checkpoint := Vector3.INF
var _arrow := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_environment("CC_SAVES"):
		Game.quest_updated.connect(_keep)

## With CC_SAVES set to a folder: a save from every step of every quest, as if the player had stopped to make one there. saves.gd
## loads them one after another.
func _keep(q: String) -> void:
	for i in 20:
		await get_tree().physics_frame
	var s := get_tree().current_scene
	var p := get_tree().get_first_node_in_group("player") as Player
	if s == null or p == null or p.dead or not Game.quests.has(q):
		return
	var g: Dictionary = Game.quests[q]
	var d := Game.to_save()
	var at := Indoors.spot(p)
	d["pos"] = [at.x, at.y, at.z]
	d["has_pos"] = true
	var f := FileAccess.open("%s/%s__%s__%s_%s.json" % [OS.get_environment("CC_SAVES"), s.scene_file_path.get_file().get_basename(), q,
		"end" if g["done"] else str(g["stage"]), g["counter"]], FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t"))

func _physics_process(_delta: float) -> void:
	_tick += 1
	if _tick % 15 != 0:
		return
	var s := get_tree().current_scene
	if s == null:
		return
	if s != _scene:
		_scene = s
		_walls = []
		_faces = {}
		_seen = {}
		_last = {}
		_walls_t = 0
		return
	if get_tree().get_first_node_in_group("player") == null:
		return
	_walls_t -= 1
	if _walls_t <= 0:
		_walls_t = 60
		_look_round()
	for n in get_tree().get_nodes_in_group("npc"):
		_consider(n, "npc")
	for n in get_tree().get_nodes_in_group("interactable"):
		if not n.get_parent() is NPC:
			_consider(n, "use")
	if "checkpoint" in s and s.checkpoint != _checkpoint and s.checkpoint != Vector3.ZERO and s.player.dead == false:
		_checkpoint = s.checkpoint
		checked += 1
		var hit := _space().intersect_ray(PhysicsRayQueryParameters3D.create(_checkpoint + Vector3.UP * 0.5, _checkpoint - Vector3.UP * 4.0, 1))
		if hit.is_empty():
			_say("checkpoint", "checkpoint", _checkpoint, "floating", "no floor under it")
		else:
			var stop := _solid(hit["position"] + Vector3.UP * 1.05, 0.34, 1.6, [s.player.get_rid()])
			if stop != "":
				_say("checkpoint", "checkpoint", _checkpoint, "solid", stop)
	_arrows(s)
	for g in THINGS:
		for n in get_tree().get_nodes_in_group(g):
			_consider(n, g)
	for n in _pickups:
		if is_instance_valid(n) and not _seen.has(n.get_instance_id()):
			_consider(n, "pickup")
	for n in get_tree().get_nodes_in_group("enemy"):
		if not _seen.has(n.get_instance_id()):
			_consider(n, "enemy")

## The arrow for every quest that is under way: there is one, it points at something that can be seen, and it moves on when one of
## several things has been done. A quest that belongs to another world has no arrow here, which is as it should be: those are left
## for whoever reads this to cross off.
func _arrows(s: Node) -> void:
	for q: String in Game.quests:
		var g: Dictionary = Game.quests[q]
		var stages: Array = Game.quest_def(q).get("stages", [])
		if g["done"] or int(g["stage"]) >= stages.size():
			_arrow.erase(q)
			continue
		var m: String = stages[int(g["stage"])].get("marker", "")
		var node: Variant = Game.markers.get(m)
		var ok: bool = is_instance_valid(node) and node is Node3D and (node as Node3D).is_inside_tree()
		var at := (node as Node3D).global_position if ok else Vector3.INF
		var was: Dictionary = _arrow.get(q, {})
		var step := "%s %s" % [g["stage"], g["counter"]]
		if was.get("step", "") != step:
			_arrow[q] = {"step": step, "from": was.get("at", Vector3.INF), "stage": g["stage"], "since": 0, "before": was.get("stage", -1), "at": at}
			continue
		was["since"] += 1
		was["at"] = at
		if was["since"] != 14 or s.get("_launching"):
			continue
		var name_ := "%s step %d (%s)" % [q, g["stage"], m]
		if not ok:
			_say("arrow", name_, s.player.global_position, "missing", "done %s of %s" % [g["counter"], stages[int(g["stage"])].get("count", 0)])
		elif not (node as Node3D).is_visible_in_tree():
			_say("arrow", name_, at, "unseen", "points at something that is not there")
		elif int(g["counter"]) > 0 and was["before"] == g["stage"] and at.distance_to(was["from"]) < 0.5:
			_say("arrow", name_, at, "stale", "still points at the same one after %s" % g["counter"])

func _consider(n: Node, kind: String) -> void:
	var p := n as Node3D
	if p == null or not p.is_visible_in_tree():
		return
	var id := p.get_instance_id()
	var at := p.global_position.snapped(Vector3.ONE * 0.25)
	if _last.get(id) != at:
		_last[id] = at             # still settling, or on the move
		return
	var key: Variant = id if kind in ["enemy", "pickup"] else "%d %s" % [id, at]
	if _seen.has(key):
		return
	_seen[key] = true
	checked += 1
	match kind:
		"npc": _person(p as NPC)
		"enemy": _enemy(p as Enemy)
		_: _thing(p, kind)

func _say(kind: String, who: String, p: Vector3, fault: String, detail := "") -> void:
	var line := "AUDIT|%s|%s|%s|%.1f,%.1f,%.1f|%s|%s" % [Game.location, kind, who, p.x, p.y, p.z, fault, detail]
	if not _said.has(line):
		_said[line] = true
		print(line)

# ------------------------------------------------------------------ what each kind has to pass
func _person(n: NPC) -> void:
	if n.has_meta("stays"):
		return
	var p := n.global_position
	var who := n.display_name if n.display_name != "" else "(nobody)"
	var own := _bodies(n)
	var tall := n.model.tall * n.model.scale.y if n.model else 1.8
	var wall := _solid(p + Vector3.UP * tall * 0.55, 0.22, tall * 0.7, own)
	if wall != "":
		_say("npc", who, p, "solid", wall)
	var chest := p + Vector3.UP * tall * 0.6
	var shut := _within(chest, n)
	if shut != "" and _within(p + Vector3.UP * tall * 0.85, n) != "":
		_say("npc", who, p, "inside", shut)
	var seen := _open_sides(chest, n, own)
	var caged := Game.location == "embrys" and absf(p.x - 49.0) < 1.0      # three prisoners, seen well enough between the bars
	if seen < 3 and not caged:
		_say("npc", who, p, "hidden", "%d of %d sides" % [seen, SIDES])
	if n.interact_point and n.interact_point.radius > 0.0 and not _room(p, n.interact_point.global_position, n.interact_point.radius, own):
		_say("npc", who, p, "noroom", "within %.1f" % n.interact_point.radius)
	_feet("npc", who, p, own)

func _enemy(e: Enemy) -> void:
	if e.type in ["hornet", "paperwing", "duneborer"]:
		return
	var p := e.global_position
	var wall := _solid(p + Vector3.UP * 0.95, 0.25, 1.1, _bodies(e))
	if wall != "":
		_say("enemy", e.type, p, "solid", wall)
	_feet("enemy", e.type, p, _bodies(e))

func _thing(n: Node3D, kind: String) -> void:
	var p := n.global_position
	var who: String = n.kind + " " + n.uid if n is Pickup else kind
	var r := REACH
	if n is Interactable:
		who = n.prompt
		r = n.radius
	if n is Pickup and n.kind in ["credits", "star"] and p.y - _ground(p) > 3.0:
		return                     # a trail through the air, for whoever is flying or grinding by
	if kind == "hackable" or n is Interactable and not n.can_interact():
		return                     # as wide as a house, or not there yet
	if not _room(p, p, r, []):
		_say(kind, who, p, "noroom", "within %.1f" % r)
	if not n is Interactable:
		var shut := _within(p, n)
		if shut != "":
			_say(kind, who, p, "inside", shut)
		var wall := _solid(p, 0.15, 0.31, _bodies(n))
		if wall != "":
			_say(kind, who, p, "solid", wall)

# ------------------------------------------------------------------ the tests themselves
func _space() -> PhysicsDirectSpaceState3D:
	return get_viewport().world_3d.direct_space_state

func _bodies(n: Node) -> Array:
	var out: Array = []
	if n is CollisionObject3D:
		out.append(n.get_rid())
	for c in n.find_children("*", "CollisionObject3D", true, false):
		out.append(c.get_rid())
	var pl := get_tree().get_first_node_in_group("player")
	if pl is CollisionObject3D:
		out.append(pl.get_rid())
	return out

func _solid(p: Vector3, r: float, h: float, own: Array) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = maxf(h, r * 2.0 + 0.01)
	q.shape = c
	q.transform = Transform3D(Basis(), p)
	q.collision_mask = 1
	q.exclude = own
	for hit in _space().intersect_shape(q, 4):
		var b: Node = hit["collider"]
		if b is CharacterBody3D or b.get_parent() is NPC:
			continue
		return _name(b)
	return ""

func _name(b: Node) -> String:
	var out := String(b.name)
	var up := b.get_parent()
	while out.begins_with("@") and up and up != _scene:
		out = String(up.name)
		up = up.get_parent()
	var said := ""
	for l in b.find_children("*", "Label3D", true, false):
		said = " '%s'" % (l as Label3D).text.replace("\n", " ")
		break
	var kid := ""
	for c in b.get_children():
		if c.scene_file_path != "":
			kid = " " + c.scene_file_path.get_file()
			break
	return "%s%s%s at (%.1f, %.1f, %.1f)" % [out, kid, said, b.global_position.x, b.global_position.y, b.global_position.z] if b is Node3D else out

## Whether the floor is where the feet are.
func _feet(kind: String, who: String, p: Vector3, own: Array) -> void:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p - Vector3.UP * 3.0, 1)
	q.exclude = own
	var hit := _space().intersect_ray(q)
	if hit.is_empty():
		_say(kind, who, p, "floating", "nothing under them")
		return
	var d: float = hit["position"].y - p.y
	if d > 0.12:
		_say(kind, who, p, "sunk", "%.2f in %s" % [d, _name(hit["collider"])])
	elif d < -0.3:
		_say(kind, who, p, "floating", "%.2f over %s" % [-d, _name(hit["collider"])])

func _ground(p: Vector3) -> float:
	var hit := _space().intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3.UP * 60.0, 1))
	return hit["position"].y if hit else -999.0

## Somewhere within reach where Jax fits, on a floor, with nothing in between.
func _room(feet: Vector3, target: Vector3, reach: float, own: Array) -> bool:
	for r: float in [reach * 0.4, reach * 0.6, reach * 0.85]:
		for i in SIDES:
			var a := i * TAU / SIDES
			var at := feet + Vector3(cos(a), 0, sin(a)) * r
			var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, target.y + 1.2, at.z), Vector3(at.x, target.y - reach - 1.0, at.z), 1)
			q.exclude = own
			var hit := _space().intersect_ray(q)
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.6:
				continue
			var stand: Vector3 = hit["position"]
			if stand.distance_to(target) > reach:
				continue
			if _solid(stand + Vector3.UP * 1.05, 0.34, 1.6, own) != "":
				continue
			var see := PhysicsRayQueryParameters3D.create(stand + Vector3.UP * 1.3, target + Vector3.UP * 0.2, 1)
			see.exclude = own
			var stop := _space().intersect_ray(see)
			if stop.is_empty() or (stop["position"] as Vector3).distance_to(target) < 0.9:
				return true
	return false

# ------------------------------------------------------------------ what can be seen, which is not always what can be bumped into
func _look_round() -> void:
	_walls = []
	_pickups = _scene.find_children("*", "Pickup", true, false).filter(func(n): return n._settled)
	for n in _scene.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.skin != null or not m.is_visible_in_tree() or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or m.get_script() != null:
			continue
		var mat := m.get_active_material(0) if m.mesh.get_surface_count() > 0 else null
		if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if m.mesh is QuadMesh or m.mesh is PlaneMesh:
			continue
		var box: AABB = m.global_transform * m.get_aabb()
		if box.size.length() < 0.8 or box.size.length() > 90.0:
			continue
		_walls.append([box, m])

func _shape_of(m: MeshInstance3D) -> TriangleMesh:
	var id := m.mesh.get_instance_id()
	if not _faces.has(id):
		_faces[id] = m.mesh.generate_triangle_mesh()
	return _faces[id]

func _near(p: Vector3, r: float, own: Node) -> Array:
	var out := []
	var zone := AABB(p - Vector3.ONE * r, Vector3.ONE * r * 2.0)
	for w in _walls:
		if (w[0] as AABB).intersects(zone) and is_instance_valid(w[1]) and not own.is_ancestor_of(w[1]):
			out.append(w[1])
	return out

## A point is inside a closed shape when, whichever way it looks, the first thing it meets is the back of a wall.
func _within(p: Vector3, own: Node) -> String:
	for m: MeshInstance3D in _near(p, 0.01, own):
		var t := _shape_of(m)
		if t == null:
			continue
		var inv := m.global_transform.affine_inverse()
		var q := inv * p
		var backs := 0
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			var way := (inv.basis * d).normalized()
			var hit := t.intersect_ray(q, way)
			if not hit.is_empty() and (hit["normal"] as Vector3).dot(way) > 0.0:
				backs += 1
		if backs >= 5:
			return "%s %s, size %s" % [_name(m.get_parent()), m.name if not String(m.name).begins_with("@") else m.mesh.get_class(), (m.global_transform * m.get_aabb()).size.snapped(Vector3.ONE * 0.1)]
	return ""

## From how many sides, three metres off at eye height, there is a clear view.
func _open_sides(chest: Vector3, own: Node, bodies: Array) -> int:
	var near := _near(chest, 3.0, own)
	var open := 0
	for i in SIDES:
		var a := i * TAU / SIDES
		var eye := chest + Vector3(cos(a) * 2.8, 0.5, sin(a) * 2.8)
		var q := PhysicsRayQueryParameters3D.create(eye, chest, 1)
		q.exclude = bodies
		q.hit_from_inside = true
		if not _space().intersect_ray(q).is_empty():
			continue
		var clear := true
		for m: MeshInstance3D in near:
			var t := _shape_of(m)
			var inv := m.global_transform.affine_inverse()
			if t and not t.intersect_segment(inv * eye, inv * chest).is_empty():
				clear = false
				break
		if clear:
			open += 1
	return open
