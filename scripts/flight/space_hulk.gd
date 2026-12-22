class_name SpaceHulk
extends Node3D
## A big ship: frigate, carrier or freighter. Its own mesh is what shots and hulls collide with. Warships carry turrets,
## shield nodes and a reactor: break the nodes to bring the shield down, then break the reactor.

class Part:
	var node: Node3D
	var kind := "turret"         # turret, node or core
	var hp := 100.0
	var max_hp := 100.0
	var size := 5.0
	var dead := false
	var head: Node3D
	var fire_t := 2.0
	var shots := 0

var space: SpaceFlight
var kind := "frigate"
var title := ""
var vel := Vector3.ZERO
var hp := 1000.0
var max_hp := 1000.0
var parts: Array = []
var reach := 60.0             # roughly how far it sticks out from its middle
var tri: TriangleMesh
var armed := false            # its turrets are awake
var broken := false
var model: Node3D
var _scale := 1.0
var _bubble: MeshInstance3D
var _mesh_node: MeshInstance3D
var _die_t := -1.0

static func make(p_space: SpaceFlight, p_kind: String, at: Vector3, p_scale := 1.0) -> SpaceHulk:
	var h := SpaceHulk.new()
	h.space = p_space
	h.kind = p_kind
	h._scale = p_scale
	p_space.add_child(h)
	h.global_position = at
	h._build()
	return h

func _build() -> void:
	var id: String = {"frigate": "krell_frigate", "carrier": "space/carrier", "freighter": "space/freighter", "verdict": "krell_frigate"}[kind]
	model = Models.place(self, id, Vector3.ZERO, 180.0, _scale, space.livery(kind), {"dress": 0.0})
	_mesh_node = (model if model is MeshInstance3D else model.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	tri = _mesh_node.mesh.generate_triangle_mesh()
	var box := _mesh_node.mesh.get_aabb()
	reach = box.size.z * 0.5 * _scale
	if kind == "frigate" or kind == "carrier":
		_arm(box)

func local(p: Vector3) -> Vector3:
	return _mesh_node.global_transform.affine_inverse() * p

func _surface(x: float, z: float, from_y: float) -> Dictionary:
	return tri.intersect_ray(Vector3(x, from_y, z), Vector3.DOWN)

func _arm(box: AABB) -> void:
	var c := box.get_center()
	var hx := box.size.x * 0.5
	var hz := box.size.z * 0.5
	var guns: Array
	var nodes: Array
	if kind == "frigate":
		guns = [Vector2(0.0, 0.62), Vector2(0.45, 0.05), Vector2(-0.45, 0.05), Vector2(0.0, -0.72)]
		nodes = [Vector2(0.2, 0.34), Vector2(-0.2, -0.36)]
	else:
		guns = [Vector2(0.2, 0.72), Vector2(-0.2, 0.72), Vector2(0.16, 0.36), Vector2(-0.16, 0.36), Vector2(0.86, -0.52), Vector2(-0.86, -0.52), Vector2(0.14, -0.1), Vector2(-0.14, -0.1)]
		nodes = [Vector2(0.0, 0.54), Vector2(0.0, 0.16), Vector2(0.62, -0.4), Vector2(-0.62, -0.4)]
	for g in guns:
		_mount("turret", Vector3(c.x + g.x * hx, box.end.y + 5.0, c.z + g.y * hz), 110.0)
	for n in nodes:
		_mount("node", Vector3(c.x + n.x * hx, box.end.y + 5.0, c.z + n.y * hz), 190.0)
	# The reactor glows at the stern, behind the engines, where you have to fly round to reach it
	var core := Part.new()
	core.kind = "core"
	core.max_hp = (650.0 if kind == "frigate" else 1500.0) * space.toughness
	core.hp = core.max_hp
	core.size = 7.0 if kind == "frigate" else 13.0
	core.node = Node3D.new()
	model.add_child(core.node)
	core.node.position = Vector3(c.x, box.end.y - (1.0 if kind == "frigate" else 24.0), c.z - hz * (0.55 if kind == "frigate" else 0.86))
	var hit := _surface(core.node.position.x, core.node.position.z, box.end.y + 5.0)
	if not hit.is_empty():
		core.node.position = (hit["position"] as Vector3) + Vector3.UP * 0.9
	var r := core.size / _scale
	Build.sphere(core.node, r * 0.62, Build.glow(Color(1.0, 0.5, 0.2), 4.0), Vector3.ZERO, Vector3.ONE, 24).name = "Glow"
	for k in 3:
		Build.torus(core.node, r * 0.72, r * 0.86, Build.mat(Color(0.3, 0.31, 0.35), 0.4, 0.8), Vector3.ZERO, Vector3(k * 60.0, k * 40.0, 0))
	parts.append(core)
	_bubble = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	_bubble.mesh = s
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/shield.gdshader")
	m.set_shader_parameter("strength", 0.3)
	_bubble.material_override = m
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(_bubble)
	_bubble.position = c
	_bubble.scale = Vector3(box.size.x * 0.74, box.size.y * 0.8, box.size.z * 0.62)
	_bubble.visible = false

func _mount(what: String, from: Vector3, health: float) -> void:
	var hit := _surface(from.x, from.z, from.y)
	if hit.is_empty():
		return
	var p := Part.new()
	p.kind = what
	p.max_hp = health * space.toughness
	p.hp = p.max_hp
	p.size = 7.5 if what == "turret" else 9.0
	p.node = Models.make("space/" + ("turret" if what == "turret" else "shield_node"), space.livery(kind), {"dress": 0.0})
	model.add_child(p.node)
	p.node.position = hit["position"]
	p.node.scale = Vector3.ONE * (1.7 if what == "turret" else 1.35) / _scale
	p.head = p.node.find_child("head", true, false) as Node3D
	p.fire_t = randf_range(1.0, 4.0)
	parts.append(p)

func nodes_left() -> int:
	var n := 0
	for p in parts:
		if p.kind == "node" and not p.dead:
			n += 1
	return n

func core() -> Part:
	for p in parts:
		if p.kind == "core":
			return p
	return null

func part_pos(p: Part) -> Vector3:
	return p.node.global_position + p.node.global_basis.y.normalized() * (3.0 if p.kind == "turret" else (6.0 if p.kind == "node" else 0.0))

func can_hurt(p: Part) -> bool:
	return armed and not p.dead and not broken and (p.kind != "core" or nodes_left() == 0)

## Where a line from a to b first meets the hull, or {} if it misses.
func hit_line(a: Vector3, b: Vector3) -> Dictionary:
	if broken and _die_t > 3.0:
		return {}
	var mid := (a + b) * 0.5
	if mid.distance_to(global_position) > reach * 1.5 + a.distance_to(b):
		return {}
	var h := tri.intersect_segment(local(a), local(b))
	if h.is_empty():
		return {}
	var t := _mesh_node.global_transform
	return {"position": t * (h["position"] as Vector3), "normal": (t.basis * (h["normal"] as Vector3)).normalized()}

func tick(delta: float) -> void:
	global_position += vel * delta
	if _die_t >= 0.0:
		_dying(delta)
		return
	if _bubble:
		_bubble.visible = armed and nodes_left() > 0
	var core_ := core()
	if core_:
		(core_.node.get_node("Glow") as Node3D).scale = Vector3.ONE * (1.0 + sin(space.clock * 5.0) * 0.08) if not core_.dead else Vector3.ONE
	if not armed or broken:
		return
	for p in parts:
		if p.kind != "turret" or p.dead:
			continue
		var at := part_pos(p)
		var to := space.ship_pos() - at
		var dist := to.length()
		var up: Vector3 = p.node.global_basis.y.normalized()
		if dist > 620.0 or up.dot(to / dist) < -0.12:
			continue
		var lead := (space.ship_pos() + space.vel * (dist / 180.0) - at).normalized()
		if p.head:
			var l: Vector3 = p.node.global_basis.inverse() * lead
			p.head.rotation = Vector3(-asin(clampf(l.normalized().y, -0.15, 1.0)), atan2(l.x, l.z), 0)
		p.fire_t -= delta
		if p.fire_t <= 0.0:
			p.shots += 1
			p.fire_t = 0.22
			if p.shots >= 4:
				p.shots = 0
				p.fire_t = randf_range(2.2, 3.6)
			space.shot_from(at + lead * 7.0, (lead + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.02).normalized(), 7.0, 180.0)

func hurt_part(p: Part, amount: float) -> void:
	if not can_hurt(p):
		return
	p.hp -= amount
	if p.hp > 0.0:
		return
	p.dead = true
	var at := part_pos(p)
	space.boom(at, 2.2 if p.kind != "core" else 5.0)
	if p.kind == "core":
		_break_up()
		return
	p.node.visible = p.kind == "turret"
	if p.head:
		p.head.visible = false
	space.part_down(self, p)

func _break_up() -> void:
	broken = true
	_die_t = 0.0
	if _bubble:
		_bubble.visible = false
	space.hulk_down(self)

func _dying(delta: float) -> void:
	var before := _die_t
	_die_t += delta
	var fwd := -global_basis.z
	rotation.z += delta * 0.05 * minf(_die_t, 4.0)
	rotation.x += delta * 0.03 * minf(_die_t, 4.0)
	global_position += Vector3.DOWN * delta * 3.0 * minf(_die_t, 4.0)
	if int(before * 5.0) != int(_die_t * 5.0) and _die_t < 4.6:
		space.boom(global_position + fwd * randf_range(-0.9, 0.9) * reach + Vector3(randf_range(-1, 1), randf_range(-0.6, 1), 0) * reach * 0.22, randf_range(1.6, 3.6))
	if before < 4.8 and _die_t >= 4.8:
		for k in 5:
			space.boom(global_position + fwd * (k - 2) * reach * 0.4, 7.0)
		space.shake(1.0)
		space.flash(0.55)
		model.visible = false
		for k in 16:
			space.junk(global_position + fwd * randf_range(-1, 1) * reach + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * reach * 0.25)
	if _die_t > 6.0:
		space.hulks.erase(self)
		queue_free()
