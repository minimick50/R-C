class_name Frontier
extends Node3D
## New country beyond the old cliffs. Every world used to be a square with rock on all four sides; this opens a pass through one
## of them and lays a second piece of land behind it, joined to the first without a seam. The height of the ground still comes from
## one function, so roads, grass, props, robots and the map all find their way there by themselves.
##
## A region is a script of its own (LANDS) with a PLAN: which side it lies on, where the pass is, its flat places and roads. All of
## its positions are given as (a, b): a metres further out and b metres to the side of its middle, so it can be moved as a whole.

const LANDS := {
	"verdance": "canopy", "tessaly": "whale", "solenne": "drowned", "embrys": "glassworks", "oriel": "shoals", "kaldra": "boneyard", "meridian": "hollow",
	"haven": "orchard", "vesper": "windbreak", "farthing": "nightmail", "jubilee": "green",
}
## The timber, stone and flags of the gateway, world by world.
const GATE_TONES := {
	"tessaly": {"bark_old": Color(0.42, 0.36, 0.33), "stone_block": Color(0.7, 0.76, 0.84), "cloth_red": Color(0.24, 0.45, 0.72)},
	"solenne": {"bark_old": Color(0.52, 0.38, 0.26), "stone_block": Color(0.72, 0.52, 0.36), "cloth_red": Color(0.16, 0.52, 0.55)},
	"embrys": {"bark_old": Color(0.2, 0.16, 0.15), "stone_block": Color(0.24, 0.2, 0.21), "cloth_red": Color(0.86, 0.46, 0.14)},
	"oriel": {"bark_old": Color(0.62, 0.55, 0.46), "stone_block": Color(0.82, 0.8, 0.82), "cloth_red": Color(0.93, 0.5, 0.55)},
	"kaldra": {"bark_old": Color(0.36, 0.23, 0.17), "stone_block": Color(0.56, 0.34, 0.24), "cloth_red": Color(0.46, 0.32, 0.66)},
	"meridian": {"bark_old": Color(0.35, 0.27, 0.27), "stone_block": Color(0.55, 0.47, 0.55), "cloth_red": Color(0.9, 0.66, 0.24)},
	"vesper": {"bark_old": Color(0.28, 0.24, 0.24), "stone_block": Color(0.45, 0.47, 0.54), "cloth_red": Color(0.95, 0.72, 0.22)},
	"farthing": {"bark_old": Color(0.4, 0.28, 0.17), "stone_block": Color(0.66, 0.6, 0.48), "cloth_red": Color(0.2, 0.36, 0.6)},
	"jubilee": {"bark_old": Color(0.85, 0.82, 0.76), "stone_block": Color(0.5, 0.42, 0.62), "cloth_red": Color(0.94, 0.3, 0.42)},
}
const CELLS := 108
const VALLEY := 11.0                # how far the floor of the way through reaches to either side of the road

static var here: Frontier
static var _plans := {}

class Plan:
	var code: GDScript
	var world := ""
	var title := ""
	var out := Vector2.RIGHT          # which way it lies
	var side := Vector2.DOWN          # to the side of that
	var mid := Vector2.ZERO           # its middle, in the world
	var half := 120.0
	var step := 2.2
	var gate := 0.0                   # how far along the old edge the pass is
	var gate_h := [4.0, 4.0]
	var base := 4.0
	var rough := 5.0
	var bend := 0.0
	var zones := []
	var roads := []
	var noise := FastNoiseLite.new()
	var has_shape := false
	var has_carve := false

	func world_at(a: float, b: float) -> Vector2:
		return mid + out * a + side * b

	func local(x: float, z: float) -> Vector2:
		var d := Vector2(x, z) - mid
		return Vector2(d.dot(out), d.dot(side))

	## 0 in the middle, 1 on the outer edge: a square with very round corners.
	func rim(a: float, b: float) -> float:
		var p := a / half
		var q := b / half
		return pow(p * p * p * p + q * q * q * q, 0.25)

	func ground(x: float, z: float, a: float, b: float) -> float:
		var h := base + noise.get_noise_2d(x, z) * rough
		for k in zones:
			var d: float = Vector2(a, b).distance_to(k[0])
			if d < k[1] + k[3]:
				h = lerpf(h, k[2], 1.0 - smoothstep(k[1], k[1] + k[3], d))
		if has_shape:
			h = code.shape(a, b, h)
		return h

	func gate_mid(u: float) -> float:
		return gate + sin((u - 150.0) / 100.0 * PI) * bend

	func height(x: float, z: float, u: float, h: float) -> float:
		var v := x * absf(side.x) + z * absf(side.y)
		var l := local(x, z)
		if u > 196.0 and absf(l.y) < half + 40.0:
			var g := ground(x, z, l.x, l.y) + pow(clampf((rim(l.x, l.y) - 0.872) / 0.10, 0.0, 1.15), 1.2) * 23.0
			if has_carve:
				g = code.carve(x, z, l.x, l.y, g)
			h = lerpf(minf(h, 60.0), g, smoothstep(199.0, 234.0, u))
		var d := absf(v - gate_mid(u))
		if d < 58.0:
			var on := smoothstep(150.0, 164.0, u) * (1.0 - smoothstep(240.0, 258.0, u))
			var floor_ := lerpf(gate_h[0], gate_h[1], smoothstep(160.0, 246.0, u))
			# The road is filled in and cut out as it needs; the hills to either side of it are only ever cut back, into an open valley
			var far := lerpf(24.0, 58.0, smoothstep(150.0, 184.0, u) * (1.0 - smoothstep(214.0, 250.0, u)))
			if h > floor_:
				h = lerpf(h, floor_, (1.0 - smoothstep(VALLEY, far, d)) * on)
			h = lerpf(h, floor_, (1.0 - smoothstep(7.5, 18.0, d)) * on)
		return h

# ================================================================== the shape of the land, for everyone
static func plan(w: String) -> Plan:
	if not _plans.has(w):
		_plans[w] = _read(w)
	return _plans[w]

static func _read(w: String) -> Plan:
	if not LANDS.has(w):
		return null
	var s := load("res://scripts/frontier/%s.gd" % LANDS[w]) as GDScript
	var d: Dictionary = s.get_script_constant_map()["PLAN"]
	var p := Plan.new()
	p.code = s
	p.world = w
	p.title = d["title"]
	p.out = d["out"]
	p.side = Vector2(-p.out.y, p.out.x)
	p.step = 400.0 / float(d["res"])
	p.half = p.step * CELLS * 0.5
	var lat := -200.0 + p.step * float(d["row"]) + p.half
	p.mid = p.out * (200.0 + p.half) + p.side.abs() * lat
	p.gate = d["gate"]
	p.gate_h = d["gate_h"]
	p.base = d.get("base", 4.0)
	p.rough = d.get("rough", 5.0)
	p.bend = d.get("bend", 0.0)
	p.zones = d["zones"]
	p.noise.seed = hash(w + "frontier")
	p.noise.frequency = d.get("grain", 0.012)
	p.noise.fractal_octaves = 3
	for m in s.get_script_method_list():
		if m["name"] == "shape":
			p.has_shape = true
		elif m["name"] == "carve":
			p.has_carve = true
	# The road in: from the old world, through the pass, to where the new roads begin
	var way := [d["from"]]
	for u in [160.0, 185.0, 210.0, 235.0]:
		way.append(p.out * u + p.side.abs() * p.gate_mid(u))
	for r in d["roads"]:
		var line := []
		for q in r:
			line.append(p.world_at(q.x, q.y))
		p.roads.append(line)
	way.append(p.roads[0][0])
	p.roads.push_front(way)
	return p

## The world's own height function hands its answer through here.
static func blend(w: String, x: float, z: float, h: float) -> float:
	h = Quarter.level(w, x, z, h)
	var p := plan(w)
	if p == null:
		return h
	var u := x * p.out.x + z * p.out.y
	return h if u < 148.0 else p.height(x, z, u, h)

## The same for how far it is to the nearest road.
static func near_road(w: String, at: Vector2, best: float) -> float:
	best = Quarter.near(w, at, best)
	var p := plan(w)
	if p == null or at.dot(p.out) < 60.0:
		return best
	for r in p.roads:
		for i in r.size() - 1:
			var a: Vector2 = r[i]
			var ab: Vector2 = r[i + 1] - a
			best = minf(best, at.distance_to(a + ab * clampf((at - a).dot(ab) / ab.length_squared(), 0.0, 1.0)))
	return best

## Whether a place is in the new land, no nearer its edge than `share` (1 is the edge).
static func inside(x: float, z: float, share := 0.95) -> bool:
	var p := plan(Game.location)
	if p == null or x * p.out.x + z * p.out.y < 202.0:
		return false
	var l := p.local(x, z)
	return p.rim(l.x, l.y) < share

static func in_pass(x: float, z: float, wide := 15.0) -> bool:
	var p := plan(Game.location)
	if p == null:
		return false
	var u := x * p.out.x + z * p.out.y
	return u > 140.0 and u < 262.0 and absf(x * absf(p.side.x) + z * absf(p.side.y) - p.gate_mid(u)) < wide

static func add_to(scene: Node) -> void:
	here = null
	var p := plan(Game.location)
	if p == null or scene == null or not ("player" in scene) or not ("triggers" in scene) or scene.has_node("Frontier"):
		return
	var f := p.code.new() as Frontier
	f.name = "Frontier"
	f.p = p
	f.w = scene
	here = f
	scene.add_child(f)

# ================================================================== building it
var p: Plan
var w: Node3D                    # the world it belongs to
var npcs := {}
var land: MeshInstance3D
var _was_in := false
var _tick_t := 0.0
var _news_t := 6.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = hash("frontier" + p.world)
	var t0 := Time.get_ticks_msec()
	_clear_away()
	_lay_ground()
	_fence()
	_gateway()
	build()
	restore()
	print("%s built in %d ms" % [p.title, Time.get_ticks_msec() - t0])

func _exit_tree() -> void:
	if here == self:
		here = null

## What stands in the region: each one says for itself.
func build() -> void:
	pass

func restore() -> void:
	pass

func tick(_delta: float) -> void:
	pass

## Places where nothing may grow and no rocks may lie: a court, a frozen lake.
func bare(_a: float, _b: float) -> bool:
	return false

func is_bare(x: float, z: float) -> bool:
	if not inside(x, z):
		return false
	var l := p.local(x, z)
	return bare(l.x, l.y)

## Two and a half times a second: where the quest markers point.
func point_markers() -> void:
	pass

func _world_script() -> GDScript:
	return {"verdance": Terrain, "tessaly": Glacier, "solenne": Dunes, "embrys": Ashlands, "oriel": Tidelands, "kaldra": Foundry,
		"meridian": Twilight, "haven": Homeland, "vesper": Stormfront, "farthing": Postlands, "jubilee": Fairground}[p.world]

func road_distance(q: Vector2) -> float:
	return near_road(p.world, q, 1e9)

## How far it is to the nearest place where no grass grows: the roads, and whatever a region adds to them.
func bare_ground(q: Vector2) -> float:
	return road_distance(q)

func _colour(x: float, z: float, h: float) -> Color:
	var c: Color = _world_script().ground_color(x, z, h, road_distance(Vector2(x, z)))
	if has_method("tone"):
		var l := p.local(x, z)
		c = call("tone", l.x, l.y, h, c)
	return c

## The colour of a place on the map page.
func map_tint(x: float, z: float, h: float, road: float) -> Color:
	return Color(0.82, 0.7, 0.5) if road < 2.5 else _colour(x, z, h)

## The old worlds have mesas and mountains standing about beyond their walls. Those that stood where this land is have to go.
func _clear_away() -> void:
	var todo: Array = w.get_children()
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n == self or n is CanvasLayer or n is Player or n is WorldEnvironment:
			continue
		var mi := n as MeshInstance3D
		if mi and mi.mesh:
			var box := mi.global_transform * mi.get_aabb()
			var c := box.get_center()
			var wide := maxf(box.size.x, box.size.z)
			# Something round and far off may have its middle beyond the edge and still reach in over the cliffs
			var near := Vector2(clampf(p.mid.x, box.position.x, box.end.x), clampf(p.mid.y, box.position.z, box.end.z)).lerp(Vector2(c.x, c.z), 0.25)
			var round_ := wide < 160.0 and minf(box.size.x, box.size.z) > wide * 0.6
			if box.size.y > 8.0 and wide < 300.0 and (inside(c.x, c.z, 1.16) or (round_ and inside(near.x, near.y, 1.0))):
				mi.queue_free()
				continue
		for k in n.get_children():
			if k is Node3D:
				todo.append(k)

func _find_land() -> MeshInstance3D:
	for c in w.get_children():
		var mi := c as MeshInstance3D
		if mi and mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader.resource_path.ends_with("ground.gdshader"):
			return mi
	return null

func _lay_ground() -> void:
	var n := CELLS + 1
	var x0 := p.mid.x - p.half
	var z0 := p.mid.y - p.half
	var s := p.step
	var hs := PackedFloat32Array()
	hs.resize((n + 2) * (n + 2))
	for iz in n + 2:
		for ix in n + 2:
			hs[iz * (n + 2) + ix] = Terrain.height_at(x0 + (ix - 1) * s, z0 + (iz - 1) * s)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var faces := PackedVector3Array()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	for iz in n:
		for ix in n:
			var i := iz * n + ix
			var k := (iz + 1) * (n + 2) + ix + 1
			var x := x0 + ix * s
			var z := z0 + iz * s
			verts[i] = Vector3(x, hs[k], z)
			normals[i] = Vector3(hs[k - 1] - hs[k + 1], 2.0 * s, hs[k - n - 2] - hs[k + n + 2]).normalized()
			colors[i] = _colour(x, z, hs[k])
	for iz in CELLS:
		for ix in CELLS:
			var a := iz * n + ix
			index.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
			faces.append_array([verts[a], verts[a + 1], verts[a + n], verts[a + 1], verts[a + n + 1], verts[a + n]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	land = MeshInstance3D.new()
	land.name = "Land"
	land.mesh = mesh
	var old := _find_land()
	land.material_override = old.material_override
	add_child(land)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	GroundCover.add_to(self, p.world, bare_ground, p.mid, p.half - 14.0, land)

## The old invisible wall gets a gap where the pass is, and the new land a ring of its own.
func _fence() -> void:
	for b in w.get_children():
		if not (b is StaticBody3D):
			continue
		for c in b.get_children():
			var cs := c as CollisionShape3D
			if cs == null or not (cs.shape is BoxShape3D):
				continue
			var size: Vector3 = (cs.shape as BoxShape3D).size
			var at := Vector2(cs.global_position.x, cs.global_position.z)
			if maxf(size.x, size.z) < 390.0 or at.dot(p.out) < 150.0:
				continue
			cs.disabled = true
			var gap := p.gate_mid(192.0)
			for k in [-1.0, 1.0]:
				var long: float = 200.0 - k * gap - 27.0
				var mid: Vector2 = p.out * 192.0 + p.side.abs() * (gap + k * (27.0 + long * 0.5))
				Build.collider_box(b, Vector3(2.0 if p.out.x != 0.0 else long, 120.0, 2.0 if p.out.y != 0.0 else long), Vector3(mid.x, 30.0, mid.y))
				# and along both sides of the valley, so that nobody ends up on the ridge between the two
				mid = p.out * 207.0 + p.side.abs() * (gap + k * 28.0)
				Build.collider_box(b, Vector3(32.0 if p.out.x != 0.0 else 2.0, 120.0, 32.0 if p.out.y != 0.0 else 2.0), Vector3(mid.x, 30.0, mid.y))
	var ring := StaticBody3D.new()
	add_child(ring)
	for i in 40:
		var t := i * TAU / 40.0
		var q := _edge(t, 0.94)
		var r := _edge(t + TAU / 40.0, 0.94)
		var m := (q + r) * 0.5
		if in_pass(m.x, m.y, 27.0):
			continue
		var d := r - q
		Build.collider_box(ring, Vector3(d.length() + 1.0, 120.0, 2.0), Vector3(m.x, 30.0, m.y), Vector3(0, -rad_to_deg(atan2(d.y, d.x)), 0))

## A point on the rounded square, `share` of the way out.
func _edge(t: float, share: float) -> Vector2:
	var c := cos(t)
	var s := sin(t)
	var k := p.half * share / pow(c * c * c * c + s * s * s * s, 0.25)
	return p.world_at(c * k, s * k)

## Two posts and a board where the road goes through the rock, so that nobody can miss it.
func _gateway() -> void:
	var u := 172.0
	var c := p.out * u + p.side.abs() * p.gate_mid(u)
	var yaw := rad_to_deg(atan2(-p.out.x, -p.out.y))
	var root := Node3D.new()
	add_child(root)
	root.global_position = Vector3(c.x, Terrain.height_at(c.x, c.y), c.y)
	root.rotation_degrees.y = yaw
	Models.place(root, "outlands/road_gate", Vector3(0, -0.05, 0), 0.0, 1.0, GATE_TONES.get(Game.location, {}))
	for k in [-1.0, 1.0]:
		var post := StaticBody3D.new()
		root.add_child(post)
		post.position = Vector3(5.2 * k, 0, 0)
		Build.collider_cyl(post, 0.42, 7.0, Vector3(0, 3.0, 0))
		Build.collider_cyl(post, 0.95, 1.0, Vector3(0, 0.4, 0))
		Models.place(post, "props/lamp_lantern", Vector3(-1.25 * k, 0, 0.75), 0.0, 0.8)
	Cottage.board(root, p.title.to_upper(), Vector3(0, 5.0, 0.12), Color(0.2, 0.13, 0.08), "wood", Color(1.0, 0.82, 0.45), 9.0)
	marker("frontier_gate", root.global_position)
	for q in [150.0, 185.0, 205.0, 230.0]:
		var g: Vector2 = p.out * q + p.side.abs() * p.gate_mid(q)
		marker("pass_%d" % q, Vector3(g.x, Terrain.height_at(g.x, g.y), g.y))

# ================================================================== running it
func _process(delta: float) -> void:
	tick(delta)
	_tick_t -= delta
	if _tick_t > 0.0:
		return
	_tick_t = 0.4
	if w == null or w.player == null:
		return
	var at: Vector3 = w.player.global_position
	var is_in := inside(at.x, at.z, 1.0)
	_veil(not is_in and at.x * p.out.x + at.z * p.out.y < 116.0)
	if is_in != _was_in:
		_was_in = is_in
		if is_in:
			Game.flags["seen_frontier_" + p.world] = true
			w.hud.show_area(p.title)
	if _news_t > 0.0 and not get_tree().paused and w.player.controls_enabled:
		_news_t -= 0.4
		if _news_t <= 0.0 and not Game.flags.has("seen_frontier_" + p.world) and not Game.flags.has("news_frontier_" + p.world) and Game.play_time > 60.0:
			Game.flags["news_frontier_" + p.world] = true
			Game.notify.emit("There is a way through the cliffs to %s. It is on the map (%s)." % [p.title, UI.key("map")], Color(1.0, 0.8, 0.35))
	point_markers()

# ================================================================== what cannot be seen
var _veiled := false
var _put_away: Array = []

## While Jax is well inside the old world, everything out here that the cliffs hide is switched off. What stands above them stays,
## and so does the gateway.
## Whether something is only out of sight because he is far off.
func put_away(n: Node) -> bool:
	return n in _put_away

func _veil(on: bool) -> void:
	if on == _veiled:
		return
	_veiled = on
	if on:
		for c in get_children():
			var n := c as Node3D
			if n and n.visible and n != land and not (n is Enemy) and _hidden_from_afar(n):
				n.visible = false
				_put_away.append(n)
		return
	for n in _put_away:
		if is_instance_valid(n):
			(n as Node3D).visible = true
	_put_away.clear()

func _hidden_from_afar(n: Node3D) -> bool:
	var at_ := n.global_position
	if n is Light3D:
		return at_.x * p.out.x + at_.z * p.out.y > 205.0
	var found := false
	for v in ([n] if n is VisualInstance3D else []) + n.find_children("*", "VisualInstance3D", true, false):
		if v is Light3D:
			continue
		found = true
		var box: AABB = (v as VisualInstance3D).global_transform * (v as VisualInstance3D).get_aabb()
		var mid := box.get_center()
		if box.end.y > 25.0 or mid.x * p.out.x + mid.z * p.out.y < 205.0:
			return false
	return found

# ================================================================== helpers for the regions
func at(a: float, b: float, lift := 0.0) -> Vector3:
	var q := p.world_at(a, b)
	return Vector3(q.x, Terrain.height_at(q.x, q.y) + lift, q.y)

## The yaw, in degrees, that looks from one place to another.
func look(from: Vector3, to: Vector3) -> float:
	return rad_to_deg(atan2(to.x - from.x, to.z - from.z))

## A yaw given in the region's own terms: 0 looks further out.
func turn(deg: float) -> float:
	return rad_to_deg(atan2(p.out.x, p.out.y)) + deg

func marker(id: String, pos: Vector3) -> Node3D:
	return w._marker(id, pos)

func person(id: String, who: String, what: String, pos: Vector3, yaw: float, style: Dictionary, talk: Callable) -> NPC:
	var n := NPC.create(self, id, who, what, pos, yaw, style, talk)
	npcs[id] = n
	marker("npc_" + id, pos + Vector3.UP * 1.5)
	return n

## lines: [who, "what"] or [who, ["what", "and then", ...]]
func say(lines: Array, done := Callable()) -> void:
	var out := []
	for l in lines:
		if l is Array and l[1] is Array:
			for t in l[1]:
				out.append([l[0], t])
		else:
			out.append(l)
	w._talk(out, done)

func foe(kind: String, pos: Vector3, elite := false, who := "") -> Enemy:
	var e := Enemy.create(kind, pos + Vector3.UP * (4.0 if kind in ["hornet", "paperwing"] else 0.4), elite, who)
	add_child(e)
	return e

func when_near(pos: Vector3, r: float, act: Callable) -> void:
	w.triggers.append([pos, r, act, "frontier"])

func prop(id: String, pos: Vector3, yaw := 0.0, s: Variant = 1.0, solid := Vector3.ZERO, palette := {}) -> Node3D:
	if solid == Vector3.ZERO:
		return Models.place(self, id, pos, yaw, s, palette)
	var b := StaticBody3D.new()
	add_child(b)
	b.position = pos
	b.rotation_degrees.y = yaw
	Models.place(b, id, Vector3.ZERO, 0.0, s, palette)
	Build.collider_box(b, solid, Vector3(0, solid.y * 0.5, 0))
	return b

## Moves the marker of that name to whichever thing of the group of the same name is closest to Jax.
func _nearest(group: String, lift := 1.5) -> void:
	var best := INF
	for n in get_tree().get_nodes_in_group(group):
		var d: float = n.global_position.distance_to(w.player.global_position)
		if d < best and not n.is_queued_for_deletion():
			best = d
			w.markers[group].global_position = n.global_position + Vector3.UP * lift

## A model with every nook of it solid, for things that can be walked about on.
func solid(id: String, pos: Vector3, yaw := 0.0, s: Variant = 1.0, palette := {}) -> StaticBody3D:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = pos
	b.rotation_degrees.y = yaw
	var m := Models.place(b, id, Vector3.ZERO, 0.0, s, palette)
	for n in m.find_children("*", "MeshInstance3D", true, false):
		if n.name == "door" or n.get_parent() is MeshInstance3D:
			continue
		var cs := CollisionShape3D.new()
		cs.shape = (n as MeshInstance3D).mesh.create_trimesh_shape()
		b.add_child(cs)
		cs.transform = b.global_transform.affine_inverse() * (n as MeshInstance3D).global_transform
	return b

## Anything below this height is lava here: it burns, and throws him back up out of it.
func burn_below(level: float) -> void:
	var j: Player = w.player
	if j == null or j.dead or j.global_position.y > level or not inside(j.global_position.x, j.global_position.z):
		return
	j.take_damage(14.0, j.global_position, "lava")
	j.bounce(Vector3(0, 13.0, 0))
	FX.explosion(j.global_position, 1.6)

func treasure(pos: Vector3, kind: String, amount: int, uid := "") -> void:
	if uid == "" or not Game.collected.has(uid):
		Pickup.place(self, pos + Vector3.UP * 0.8, kind, amount, uid)

func datapad(uid: String, pos: Vector3) -> void:
	if not Game.collected.has(uid):
		var d := Pickup.place(self, pos + Vector3.UP * 0.8, "datapad", 1, uid)
		d.collected.connect(func(_q):
			var pad: Array = FrontierQuests.PADS[uid]
			Game.notify.emit("Datapad: %s  -  %s" % [pad[0], pad[1]], Color(0.5, 0.95, 1.0))
			Game.add_xp(30))

## Scatters plants or rocks over open ground. opts: solid [radius, height] at scale 1, tint, clear (metres from roads), zone
## (metres kept free round flat places), wet (may stand in water), within (share of the region), sway, area [middle, radius].
func plant(id: String, count: int, low: float, high: float, opts := {}) -> void:
	var spots := []
	var tints := []
	var body := StaticBody3D.new()
	add_child(body)
	var solid: Array = opts.get("solid", [])
	var tries := count * 6
	var tint: Color = opts.get("tint", Color.WHITE)
	while spots.size() < count and tries > 0:
		tries -= 1
		var a := _rng.randf_range(-1.0, 1.0) * p.half
		var b := _rng.randf_range(-1.0, 1.0) * p.half
		if opts.has("area"):
			var r: float = opts["area"][1] * sqrt(_rng.randf())
			var t := _rng.randf() * TAU
			a = opts["area"][0].x + cos(t) * r
			b = opts["area"][0].y + sin(t) * r
		if p.rim(a, b) > float(opts.get("within", 0.82)):
			continue
		var q := p.world_at(a, b)
		if bare(a, b) or in_pass(q.x, q.y, 11.0) or road_distance(q) < float(opts.get("clear", 3.0)):
			continue
		var bad := false
		for k in p.zones:
			if Vector2(a, b).distance_to(k[0]) < k[1] + float(opts.get("zone", 0.0)) and not opts.get("anywhere", false):
				bad = true
		var h := Terrain.height_at(q.x, q.y)
		if bad or h < -40.0 or (Terrain.water_level > -50.0 and h < Terrain.water_level + 0.3 and not opts.get("wet", false)):
			continue
		var s := _rng.randf_range(low, high)
		spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(q.x, h - 0.15, q.y)))
		tints.append(tint * _rng.randf_range(0.88, 1.1))
		if not solid.is_empty():
			Build.collider_cyl(body, solid[0] * s, solid[1] * s, Vector3(q.x, h + solid[1] * s * 0.5 - 0.2, q.y))
	Foliage.scatter(self, Foliage.plant(id), spots, Foliage.make_material(opts.get("glow", 0.0), opts.get("sway", 0.1)), tints, true, opts.get("far", 0.0))

## A sheet of water over the whole region at this height.
func water(level: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * p.half * 2.0
	pm.subdivide_width = 50
	pm.subdivide_depth = 50
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	nt.noise = fn
	m.set_shader_parameter("wave_noise", nt)
	mi.material_override = m
	mi.position = Vector3(p.mid.x, level, p.mid.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## When what he is looking for lies on the other side of the cliffs, the way there is through the pass.
func way_to(goal: Node3D) -> Node3D:
	if w.player == null:
		return goal
	var me: Vector3 = w.player.global_position
	var there := inside(goal.global_position.x, goal.global_position.z, 1.1)
	if there == inside(me.x, me.z, 1.1):
		return goal
	var u := me.x * p.out.x + me.z * p.out.y
	return w.markers["pass_230" if u > 166.0 else "frontier_gate"] if there else w.markers["pass_185"]

## For the map page.
func places() -> Array:
	return []

