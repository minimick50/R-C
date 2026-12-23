class_name Quarter
extends Node3D
## A second neighbourhood for every town: its own streets, a landmark, and somebody behind every door. The ground is made level and
## the streets are laid through Frontier.blend and near_road, which every world already asks, so nothing that was there has moved.
##
## Plans are drawn round the middle of the quarter with its entrance towards +Z; `face` is the way that entrance looks in the world.

const R := 25.0
const EDGE := 11.0

static var here: Quarter
static var _sites := {}

var world := ""
var plan := {}
var doors: Array = []            # {"at": where to stand, "who", "clue", "now", "after"}
var stairs: Array = []           # [foot, landing, top] of every outside stair, in the world
var seat := Vector3.ZERO         # the middle, on the ground
var _said := 0.0

# ------------------------------------------------------------------ the ground
static func site(w: String) -> Dictionary:
	if not _sites.has(w):
		var s := {}
		if QuarterPlans.PLANS.has(w):
			var p: Dictionary = QuarterPlans.PLANS[w]
			var f: Vector2 = (p["face"] as Vector2).normalized()
			s = {"at": p["at"], "h": p["h"], "z": f, "x": Vector2(f.y, -f.x), "lanes": p["lanes"], "rounds": p["rounds"], "road": p["road"]}
		_sites[w] = s
	return _sites[w]

## From the plan to the world.
static func spot(w: String, x: float, z: float) -> Vector2:
	var s := site(w)
	return s["at"] + s["x"] * x + s["z"] * z

static func level(w: String, x: float, z: float, h: float) -> float:
	var s := site(w)
	if s.is_empty():
		return h
	var d := (s["at"] as Vector2).distance_to(Vector2(x, z))
	return h if d > R + EDGE else lerpf(h, s["h"], 1.0 - smoothstep(R, R + EDGE, d))

## How far it is to the edge of the nearest street, if that is nearer than `best`. A street counts as a road two metres and a half wide
## however wide it is, because that is what the ground is painted by.
static func near(w: String, at: Vector2, best: float) -> float:
	var s := site(w)
	if s.is_empty():
		return best
	var q := at - (s["at"] as Vector2)
	if q.length() > 90.0:
		return best
	for i in s["road"].size() - 1:
		best = minf(best, _off(at, s["road"][i], s["road"][i + 1]) - 0.4)
	if q.length() < R + 4.0:
		var l := Vector2(q.dot(s["x"]), q.dot(s["z"]))
		for g in s["lanes"]:
			best = minf(best, _off(l, g[0], g[1]) - float(g[2]) * 0.5 + 1.25)
		for g in s["rounds"]:
			best = minf(best, l.distance_to(g[0]) - float(g[1]) + 1.25)
	return maxf(best, 0.0)

static func _off(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0))

static func covers(w: String, p: Vector2, margin := 0.0) -> bool:
	var s := site(w)
	return not s.is_empty() and (s["at"] as Vector2).distance_to(p) < R + margin

# ------------------------------------------------------------------ building it
static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or site(Game.location).is_empty() or scene.has_node("Quarter"):
		return
	var q := Quarter.new()
	q.name = "Quarter"
	q.world = Game.location
	q.plan = QuarterPlans.PLANS[q.world]
	scene.add_child(q)

func _ready() -> void:
	here = self
	var s := site(world)
	seat = Vector3(s["at"].x, Terrain.height_at(s["at"].x, s["at"].y), s["at"].y)
	global_position = seat
	rotation.y = atan2(s["z"].x, s["z"].y)
	for h in plan["homes"]:
		_home(h)
	QuarterSets.furnish(self)
	PostRound.add_to(self)

func _exit_tree() -> void:
	if here == self:
		here = null

func _process(delta: float) -> void:
	_said = maxf(0.0, _said - delta)

## [who, x, z, the way it faces, kind, size, options, clue, what they say while the trouble lasts, and after]
func _home(h: Array) -> void:
	var at := Vector3(h[1], 0, h[2])
	var built := Homes.build(self, h[4], at, h[3], h[5], h[6])
	var step: Vector3 = built[1]
	var d := {"at": to_global(step), "who": h[0], "clue": h[7], "now": h[8], "after": h[9]}
	doors.append(d)
	Interactable.create(self, step + Vector3.UP * 1.2, "Knock", _knock.bind(d), 2.2, func(): return not PostRound.on())

func over() -> bool:
	return Townsfolk.TOWNS.has(world) and Game.is_quest_done(Townsfolk.TOWNS[world][2])

func _knock(d: Dictionary) -> void:
	if _said > 0.0:
		return
	_said = 1.8
	rap(d)
	await get_tree().create_timer(0.7).timeout
	if is_inside_tree():
		Game.say(d["who"], d["after"] if over() else d["now"])

func rap(d: Dictionary) -> void:
	for k in 3:
		Sfx.play_at("knock", d["at"] + Vector3.UP * 1.4, 0.0, 1.0 + 0.06 * k)
		await get_tree().create_timer(0.13).timeout
		if not is_inside_tree():
			return

# ------------------------------------------------------------------ for the sets
## A model, solid if it is given a box.
func put(id: String, x: float, z: float, yaw := 0.0, s := 1.0, box := Vector3.ZERO, palette := {}, lift := 0.0) -> Node3D:
	if box == Vector3.ZERO:
		return Models.place(self, id, Vector3(x, lift, z), yaw, s, palette)
	var b := StaticBody3D.new()
	add_child(b)
	b.position = Vector3(x, lift, z)
	b.rotation_degrees.y = yaw
	Build.collider_box(b, box, Vector3(0, box.y * 0.5, 0))
	Models.place(b, id, Vector3.ZERO, 0.0, s, palette)
	return b

## Somebody who is always about, with something different to say each time.
func person(id: String, who: String, title: String, at: Vector3, yaw: float, style: Dictionary, lines: Array) -> NPC:
	var n := [0]
	return NPC.create(self, id, who, title, at, yaw, style, func():
		get_parent()._talk([[who, lines[n[0] % lines.size()]]])
		n[0] += 1)

## Streets and squares under everybody's feet.
func pave(mat: Material, kerb: Material) -> void:
	for g in plan["lanes"]:
		var a: Vector2 = g[0]
		var b: Vector2 = g[1]
		var d := b - a
		var m := Build.box(self, Vector3(float(g[2]), 0.12, d.length()), mat, Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5),
			Vector3(0, rad_to_deg(atan2(d.x, d.y)), 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for g in plan["rounds"]:
		var c: Vector2 = g[0]
		Build.cyl(self, float(g[1]), 0.14, mat, Vector3(c.x, 0.0, c.y), Vector3.ZERO, -1.0, 56).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.torus(self, float(g[1]) - 0.2, float(g[1]) + 0.2, kerb, Vector3(c.x, 0.03, c.y)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Washing between two posts, blowing about.
func washing(ax: float, az: float, bx: float, bz: float, cloths: Array, high := 3.0, posts := true) -> void:
	var a := Vector3(ax, high, az)
	var b := Vector3(bx, high, bz)
	var d := b - a
	var wood := Build.mat(Color(0.45, 0.32, 0.2), 0.85, 0.0, 0.0, "planks")
	if posts:
		for p in [a, b]:
			Build.cyl(self, 0.07, high + 0.3, wood, Vector3(p.x, high * 0.5, p.z), Vector3.ZERO, 0.05, 8)
	var line := Build.cyl(self, 0.02, d.length(), Build.mat(Color(0.9, 0.88, 0.8), 0.9), (a + b) * 0.5, Vector3.ZERO, -1.0, 5)
	line.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := cloths.size()
	for i in n:
		var c := MeshInstance3D.new()
		var q := QuadMesh.new()
		var w := minf(d.length() / n * 0.82, 1.5)
		q.size = Vector2(w, 0.8 + 0.5 * float((i * 7) % 3) / 2.0)
		q.subdivide_width = 6
		q.subdivide_depth = 6
		q.center_offset = Vector3(0, -q.size.y * 0.5, 0)
		c.mesh = q
		c.material_override = QuarterSets.cloth(cloths[i])
		c.position = a.lerp(b, (i + 0.5) / n)
		c.rotation.y = atan2(d.x, d.z) + PI * 0.5
		add_child(c)

## A string of little lamps, sagging.
func lamps(points: Array, color := Color(1.0, 0.8, 0.45), each := 1.5) -> void:
	var at := []
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var n := maxi(2, int(a.distance_to(b) / each))
		for k in n:
			var u := (k + 0.5) / n
			at.append(Transform3D(Basis(), a.lerp(b, u) - Vector3(0, sin(u * PI) * a.distance_to(b) * 0.09 + 0.12, 0)))
		for k in 7:
			var u := k / 7.0
			var v := (k + 1) / 7.0
			var p := a.lerp(b, u) - Vector3(0, sin(u * PI) * a.distance_to(b) * 0.09, 0)
			var q := a.lerp(b, v) - Vector3(0, sin(v * PI) * a.distance_to(b) * 0.09, 0)
			var wire := Build.cyl(self, 0.018, p.distance_to(q) + 0.02, Build.mat(Color(0.14, 0.13, 0.13), 0.8), (p + q) * 0.5, Vector3.ZERO, -1.0, 4)
			wire.basis = Basis(Quaternion(Vector3.UP, (q - p).normalized()))
			wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if QuarterSets.bulb == null:
		QuarterSets.bulb = SphereMesh.new()
		QuarterSets.bulb.radius = 0.13
		QuarterSets.bulb.height = 0.3
		QuarterSets.bulb.radial_segments = 10
		QuarterSets.bulb.rings = 5
	Foliage.scatter(self, QuarterSets.bulb, at, Build.glow(color, 3.0), [], false, 110.0)
