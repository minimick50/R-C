extends Frontier
## Jubilee, west: the Crazy Green. Six holes of golf for people with a hammer. The Krell left a goose in charge of it.

const PLAN := {
	"title": "The Crazy Green", "out": Vector2(-1, 0), "res": 170, "row": 0, "gate": -80.0, "gate_h": [2.6, 4.4], "from": Vector2(-76, -80),
	"base": 6.0, "rough": 7.0, "grain": 0.013,
	"zones": [
		[Vector2(-76, 5), 13.0, 5.0, 10.0], [Vector2(-38, -52), 17.0, 5.4, 9.0], [Vector2(14, -78), 17.0, 6.4, 10.0], [Vector2(66, -54), 18.0, 7.4, 10.0],
		[Vector2(84, 16), 19.0, 6.6, 10.0], [Vector2(46, 72), 20.0, 5.6, 10.0], [Vector2(-24, 62), 22.0, 5.0, 10.0], [Vector2(12, 0), 25.0, 4.6, 12.0],
		[Vector2(-90, -16), 7.0, 5.0, 9.0],
	],
	"roads": [
		[Vector2(-90, 7), Vector2(-76, 5), Vector2(-46, 2), Vector2(-14, 0)],
		[Vector2(-70, -6), Vector2(-58, -30), Vector2(-54, -44)],
		[Vector2(-20, -52), Vector2(-4, -66)],
		[Vector2(32, -76), Vector2(46.5, -70)],
		[Vector2(72, -34), Vector2(76, -6)],
		[Vector2(78, 36), Vector2(66, 56)],
		[Vector2(24, 72), Vector2(0, 68)],
		[Vector2(-46, 56), Vector2(-62, 30), Vector2(-70, 14)],
		[Vector2(34, 6), Vector2(62, 12)],
	],
}
const HOUSE := Vector2(-90, -16)
## Sand: [middle, how long, how wide, how far it is turned]
const SAND := [[Vector2(-34, -30), 7.0, 4.0, 0.4], [Vector2(30, -50), 6.0, 4.5, -0.3], [Vector2(58, -18), 7.5, 4.0, 0.9], [Vector2(56, 44), 6.0, 4.0, 0.2],
	[Vector2(8, 42), 7.0, 3.6, -0.5], [Vector2(-44, 28), 6.0, 4.2, 1.1], [Vector2(-58, 74), 5.5, 4.0, 0.0]]
const PARS := [2, 3, 3, 3, 3, 5]
const FELT := [Color(0.22, 0.62, 0.3), Color(0.2, 0.55, 0.62), Color(0.7, 0.28, 0.4), Color(0.45, 0.32, 0.68), Color(0.82, 0.5, 0.2), Color(0.22, 0.62, 0.3)]

var holes: Array = []
var boss: Enemy
var _sails: AnimatableBody3D
var _teeth: AnimatableBody3D
var _paddle: AnimatableBody3D
var _t := 0.0
var _boosts: Array = []          # [place, direction, half width]

func bare(a: float, b: float) -> bool:
	for i in range(1, 8):
		var z: Array = p.zones[i]
		if Vector2(a, b).distance_to(z[0]) < z[1] + 1.0:
			return true
	return _to_sand(Vector2(a, b)) < 2.0

## How far it is to the edge of the nearest sand, in metres; nothing inside it.
func _to_sand(at_: Vector2) -> float:
	var best := 99.0
	for k in SAND:
		var d := (at_ - (k[0] as Vector2)).rotated(-k[3])
		best = minf(best, (d.length() - _lip(k, d.angle())))
	return maxf(best, 0.0)

## A bunker is a bean, not an egg.
static func _lip(k: Array, a: float) -> float:
	return 1.0 / Vector2(cos(a) / k[1], sin(a) / k[2]).length() * (1.0 + 0.16 * sin(a * 3.0 + k[1]) + 0.07 * sin(a * 5.0))

func bare_ground(q: Vector2) -> float:
	return minf(super(q), _to_sand(p.local(q.x, q.y)) + 0.6)

## Raked sand that follows the ground, with a rolled lip of turf round it.
func _bunkers() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turf := SurfaceTool.new()
	turf.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	const R := [0.0, 0.3, 0.6, 0.85, 1.0]
	const LIP := [[0.96, 0.02], [1.0, 0.3], [1.07, 0.36], [1.17, -0.06]]
	for k in SAND:
		var ring := func(i: int, r: float, up: float) -> Vector3:
			var a := (i % N) * TAU / N
			var q: Vector2 = (k[0] as Vector2) + (Vector2.from_angle(a) * _lip(k, a) * r).rotated(k[3])
			return at(q.x, q.y, up)
		for i in N:
			for j in R.size() - 1:
				var c := [ring.call(i, R[j], 0.07), ring.call(i, R[j + 1], 0.07), ring.call(i + 1, R[j + 1], 0.07), ring.call(i + 1, R[j], 0.07)]
				for t in ([0, 1, 2, 0, 2, 3] if j else [0, 1, 2]):
					st.add_vertex(c[t])
			for j in LIP.size() - 1:
				var c := [ring.call(i, LIP[j][0], LIP[j][1]), ring.call(i, LIP[j + 1][0], LIP[j + 1][1]),
					ring.call(i + 1, LIP[j + 1][0], LIP[j + 1][1]), ring.call(i + 1, LIP[j][0], LIP[j][1])]
				for t in [0, 1, 2, 0, 2, 3]:
					turf.add_vertex(c[t])
	for m in [[st, Build.mat(Color(0.96, 0.87, 0.66), 0.95, 0.0, 0.0, "sand")], [turf, Build.mat(Color(0.2, 0.52, 0.3), 0.95, 0.0, 0.0, "cloth")]]:
		(m[0] as SurfaceTool).index()
		(m[0] as SurfaceTool).generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = (m[0] as SurfaceTool).commit()
		mi.material_override = m[1]
		add_child(mi)

func build() -> void:
	_course()
	_bunkers()
	_clubhouse()
	_middle()
	_wilds()
	_people()
	_foes()

func _spot(a: float, b: float, y: float) -> Vector3:
	var q := p.world_at(a, b)
	return Vector3(q.x, y, q.y)

func _hole(i: int, pts: Array, y: float, wide := 4.6) -> GolfHole:
	var out := []
	for q in pts:
		out.append(_spot(q[0], q[1], y + 0.55 + (q[2] if q.size() > 2 else 0.0)))
	var h := GolfHole.make(self, i + 1, PARS[i], out, wide, FELT[i], _is_done(i))
	h.won.connect(func(n: int): _holed(i, n))
	holes.append(h)
	# A step up to the tee, and a board with the number
	var tee: Vector3 = out[0]
	var back: Vector3 = (out[0] - out[1]) * Vector3(1, 0, 1)
	var foot: Vector3 = tee + back.normalized() * (wide * 0.5 + 1.3)
	Build.box(self, Vector3(2.2, 0.5, 1.6), Structures.m_stone_dark(), Vector3(foot.x, tee.y - 0.35, foot.z), Vector3(0, rad_to_deg(atan2(back.x, back.z)), 0))
	var sb := StaticBody3D.new()
	add_child(sb)
	Build.collider_box(sb, Vector3(2.2, 0.5, 1.6), Vector3(foot.x, tee.y - 0.35, foot.z), Vector3(0, rad_to_deg(atan2(back.x, back.z)), 0))
	Build.light(self, out[-1] + Vector3.UP * 3.0, Color(1.0, 0.9, 0.65), 1.4, 12.0)
	_gate(i, foot + back.normalized() * 2.4, rad_to_deg(atan2(back.x, back.z)))
	return h

## Two crossed clubs over the way to the tee, in the colours of the hole.
func _gate(i: int, pos: Vector3, yaw: float) -> void:
	pos.y = Terrain.height_at(pos.x, pos.z) - 0.05
	var b := StaticBody3D.new()
	add_child(b)
	b.position = pos
	b.rotation_degrees.y = yaw
	Models.place(b, "golf/club_arch", Vector3.ZERO, 0.0, 1.0, {"paint_red": FELT[i].lightened(0.15), "cloth_red": FELT[i]})
	for k in [-1.0, 1.0]:
		Build.collider_box(b, Vector3(1.5, 0.9, 1.1), Vector3(3.0 * k, 0.45, 0.0))
	var l := Build.label(b, str(i + 1), Vector3(0, 3.72, 0.43), Color(0.2, 0.16, 0.2), 90, false)
	l.pixel_size = 0.0045
	l.outline_size = 0

func _is_done(i: int) -> bool:
	return Game.flags.has("golf_%d" % i) or Game.quest_stage("crazy_green") >= 2 or Game.is_quest_done("crazy_green")

func _course() -> void:
	# 1: dead straight, with a hump in it
	_hole(0, [[-52, -52], [-44, -52], [-40, -52, 1.0], [-36, -52, 1.0], [-32, -52], [-26, -52]], 5.4)
	# 2: round the corner, twice
	_hole(1, [[2, -86], [2, -70], [18, -70], [18, -88]], 6.4)
	for q in [[10, -78], [6, -92], [26, -80]]:
		Build.sphere(self, 1.7, Build.mat(FELT[1].lightened(0.3), 0.4), _spot(q[0], q[1], 7.6), Vector3.ONE, 24)
	# 3: the windmill, whose sails sweep the felt
	var h3 := _hole(2, [[54, -64], [64, -56], [80, -44]], 7.4)
	var gate: Vector3 = (h3.pts[1] as Vector3).lerp(h3.pts[2], 0.42)
	var along := ((h3.pts[2] - h3.pts[1]) * Vector3(1, 0, 1) as Vector3).normalized()
	var yaw := rad_to_deg(atan2(-along.x, -along.z))
	var over := along.cross(Vector3.UP)
	var mill := gate + over * 5.6 + along * 1.2
	mill.y = Terrain.height_at(mill.x, mill.z)
	solid("outlands/windmill", mill, yaw + 90.0 * 0.0, 0.62, {"plaster_cream": Color(0.95, 0.8, 0.86), "planks_wood": Color(0.45, 0.25, 0.5)})
	_sails = AnimatableBody3D.new()
	_sails.sync_to_physics = false
	_sails.collision_layer = 1 | 16
	add_child(_sails)
	_sails.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), gate + Vector3.UP * 3.3)
	Build.cyl(self, 0.2, 5.8, Build.mat(Color(0.45, 0.25, 0.5), 0.6), gate + Vector3.UP * 3.3 + over * 2.9, Vector3(0, yaw, 90), 0.2, 10)
	for k in 4:
		var a := k * TAU / 4.0
		var c := Vector3(0, cos(a) * 1.75, sin(a) * 1.75)
		Build.box(_sails, Vector3(3.4, 2.4, 0.16), Build.mat([Color(0.95, 0.36, 0.3), Color(0.98, 0.93, 0.85)][k % 2], 0.7), c, Vector3(rad_to_deg(a), 0, 0))
		Build.collider_box(_sails, Vector3(3.4, 2.4, 0.2), c, Vector3(rad_to_deg(a), 0, 0))
	# 4: the jester. In at the mouth when his teeth are up
	var h4 := _hole(3, [[72, 18], [84, 16], [98, 14]], 6.6)
	var mouth: Vector3 = (h4.pts[1] as Vector3)
	along = ((h4.pts[2] - h4.pts[0]) * Vector3(1, 0, 1) as Vector3).normalized()
	yaw = rad_to_deg(atan2(-along.x, -along.z))
	var face := solid("outlands/golf_face", mouth - Vector3.UP * 0.1, yaw, 1.7)
	(face.find_child("gate", true, false) as Node3D).visible = false
	_teeth = AnimatableBody3D.new()
	_teeth.sync_to_physics = false
	_teeth.collision_layer = 1 | 16
	add_child(_teeth)
	_teeth.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), mouth - along * 2.6)
	for k in 6:
		Build.box(_teeth, Vector3(0.62, 1.7, 0.4), Build.mat(Color(0.98, 0.95, 0.86), 0.35), Vector3((k - 2.5) * 0.72, 0.85, 0))
	Build.collider_box(_teeth, Vector3(4.4, 1.7, 0.4), Vector3(0, 0.85, 0))
	# 5: up the hill in steps to a crater at the top
	_hole(4, [[34, 62], [42, 66], [50, 70, 1.2], [54, 76, 1.2], [50, 84, 2.4], [42, 86, 2.4]], 5.6)
	Build.cyl(self, 5.0, 2.2, Build.mat(Color(0.55, 0.36, 0.3), 0.95, 0.0, 0.0, "stone"), _spot(46, 85, 6.6), Vector3.ZERO, 3.6, 12)
	# 6: the long one, with arrows that hurry the ball along and a paddle at the turn
	var h6 := _hole(5, [[-8, 74], [-22, 78], [-38, 72], [-40, 58], [-26, 50], [-8, 52]], 5.0, 5.0)
	for k in [0, 2, 4]:
		var a: Vector3 = h6.pts[k]
		var b: Vector3 = h6.pts[k + 1]
		var f := (b - a).normalized()
		var c := a.lerp(b, 0.5)
		_boosts.append([c, f, h6.width * 0.4])
		for j in 3:
			for e in [-1.0, 1.0]:
				Build.box(self, Vector3(1.5, 0.05, 0.3), Build.glow(Color(1.0, 0.85, 0.35), 2.2),
					c + f * (j - 1.0) * 1.1 + f.cross(Vector3.UP) * 0.5 * e + Vector3.UP * 0.03,
					Vector3(0, rad_to_deg(atan2(f.x, f.z)) + 40.0 * e, 0))
	_paddle = AnimatableBody3D.new()
	_paddle.sync_to_physics = false
	_paddle.collision_layer = 1 | 16
	add_child(_paddle)
	_paddle.global_position = (h6.pts[3] as Vector3) + Vector3.UP * 0.5
	Build.cyl(_paddle, 0.4, 1.2, Build.mat(Color(0.95, 0.75, 0.3), 0.3, 0.7), Vector3.ZERO, Vector3.ZERO, 0.3, 14)
	for k in 2:
		Build.box(_paddle, Vector3(3.2, 0.6 - 0.02 * k, 0.22 - 0.02 * k), Build.mat([Color(0.9, 0.3, 0.3), Color(0.3, 0.6, 0.9)][k], 0.5),
			Vector3(1.0 * (1 if k else -1), 0, 0))
	Build.collider_box(_paddle, Vector3(4.6, 0.9, 0.24), Vector3.ZERO)
	marker("golf", (holes[0] as GolfHole).pts[0] + Vector3.UP * 2.0)

func _physics_process(delta: float) -> void:
	_t += delta
	_sails.rotate_object_local(Vector3.RIGHT, delta * 0.95)
	var up := clampf(sin(_t * 1.5) * 2.6 + 0.6, 0.0, 1.0)
	_teeth.global_position.y = (holes[3] as GolfHole).pts[1].y + up * 2.1 - 0.05
	_paddle.rotate_y(delta * 1.1)
	var b := (holes[5] as GolfHole).ball
	if is_instance_valid(b) and not b.done:
		for k in _boosts:
			var d: Vector3 = b.global_position - k[0]
			if absf(d.dot(k[1])) < 1.8 and Vector2(d.x, d.z).length() < 2.8 and b.linear_velocity.length() > 0.3 and b.linear_velocity.length() < 17.0:
				b.linear_velocity += (k[1] as Vector3) * delta * 42.0

func _clubhouse() -> void:
	prop("fair/ticket_booth", at(-84, 14), turn(150.0), 1.15, Vector3(2.6, 3.4, 2.6))
	prop("fair/balloons", at(-80, -4), 0.0, 1.2)
	prop("fair/fair_lamp", at(-68, 12), 0.0, 1.1)
	prop("fair/fair_lamp", at(-68, -3), 0.0, 1.1)
	var c := at(HOUSE.x, HOUSE.y)
	solid("golf/clubhouse", c, look(c, at(-72, -2)), 1.1)
	Build.light(self, c + (at(-72, -2) - c).normalized() * 5.5 + Vector3.UP * 3.0, Color(1.0, 0.82, 0.55), 1.8, 11.0)
	for q in [[-73, -15, 215.0, 1.25], [-40, 14, 120.0, 1.6], [34, -28, 20.0, 1.7], [88, -34, 260.0, 1.5], [18, 82, 300.0, 1.5]]:
		prop("golf/golf_bag", at(q[0], q[1], -0.1), turn(q[2]), q[3], Vector3(1.5, 3.2, 1.7) * float(q[3]))
	_lamps()
	prop("dress/flag_line", at(-84, 4), turn(0.0), 1.2)
	prop("props/prop_bench", at(-74, 14), turn(180.0))

## Balls on tees that light the paths, first on one side, then on the other.
func _lamps() -> void:
	var n := 0
	for r in p.roads:
		for i in r.size() - 1:
			var a: Vector2 = p.local(r[i].x, r[i].y)
			var b: Vector2 = p.local(r[i + 1].x, r[i + 1].y)
			var steps := maxi(1, roundi(a.distance_to(b) / 14.0))
			for k in steps:
				var s := 1.0 if n % 2 else -1.0
				var q := a.lerp(b, (k + 0.5) / steps) + (b - a).normalized().orthogonal() * 3.6 * s
				var g := at(q.x, q.y)
				n += 1
				if bare(q.x, q.y) or in_pass(g.x, g.z, 6.0) or p.rim(q.x, q.y) > 0.84:
					continue
				prop("golf/golf_lamp", g, 0.0, 1.15, Vector3(0.7, 2.8, 0.7), {"paint_red": FELT[n % 5].lightened(0.1), "glow_warm:energy": 1.5})
				Build.light(self, g + Vector3.UP * 3.0, Color(1.0, 0.85, 0.6), 1.5, 11.0)

## A string of coloured bulbs that sags between two places.
func _bulbs(from: Vector3, to: Vector3, sag: float, wires: Array, lit: Array) -> void:
	var last := from
	var n := maxi(4, roundi(from.distance_to(to) / 1.1))
	for i in range(1, n + 1):
		var t := float(i) / n
		var q := from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		wires.append(Timber._between(last, q, 0.035))
		if i < n:
			lit[i % 4].append(Transform3D(Basis.from_scale(Vector3(0.24, 0.3, 0.24)), q - Vector3.UP * 0.17))
		last = q

func _middle() -> void:
	# A ball as big as a house on its tee, over a pond of ducks that is nobody's hazard but the goose's
	var c := at(12, 0)
	Build.cyl(self, 5.0, 6.0, Build.mat(Color(0.85, 0.25, 0.22), 0.5), c + Vector3.UP * 3.0, Vector3.ZERO, 1.6, 28)
	Build.cyl(self, 5.4, 0.8, Build.mat(Color(0.95, 0.92, 0.85), 0.5), c + Vector3.UP * 6.2, Vector3.ZERO, 5.4, 28)
	Build.sphere(self, 7.0, Build.mat(Color(0.97, 0.96, 0.92), 0.4), c + Vector3.UP * 12.6, Vector3.ONE, 40)
	var dents := []
	for k in 150:
		var y := 1.0 - 2.0 * (k + 0.5) / 150.0
		var a := k * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var up := Vector3.RIGHT if absf(d.y) > 0.95 else Vector3.UP
		dents.append(Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(0.62, 0.62, 0.1)), c + Vector3.UP * 12.6 + d * 6.98))
	var ball := SphereMesh.new()
	ball.radius = 0.6
	ball.height = 1.2
	ball.radial_segments = 12
	ball.rings = 6
	Timber._batch(self, ball, dents, Build.mat(Color(0.78, 0.77, 0.75), 0.7))
	var sb := StaticBody3D.new()
	add_child(sb)
	Build.collider_cyl(sb, 3.4, 6.4, c + Vector3.UP * 3.2)
	Build.collider_cyl(sb, 6.0, 9.0, c + Vector3.UP * 12.0)
	Build.light(self, c + Vector3(9, 6, 0), Color(1.0, 0.8, 0.6), 2.4, 26.0)
	marker("tee_box", c + Vector3(-12, 3, 0))
	var wires := []
	var lit := [[], [], [], []]
	for k in 10:
		var a := k * TAU / 10.0
		var g := at(12 + cos(a) * 23.0, sin(a) * 23.0)
		# Bulbs from the ball down to every post, and from each post to the next, high enough to walk under
		var next := at(12 + cos(a + TAU / 10.0) * 23.0, sin(a + TAU / 10.0) * 23.0)
		prop("fair/fair_lamp", g, _rng.randf() * 360.0, 1.0, Vector3(0.5, 4.4, 0.5))
		_bulbs(g + Vector3.UP * 4.5, next + Vector3.UP * 4.5, 1.1, wires, lit)
		_bulbs(g + Vector3.UP * 4.5, c + Vector3.UP * 14.0 + (g - c).normalized() * 6.9, 1.6, wires, lit)
	var wire := CylinderMesh.new()
	wire.top_radius = 0.5
	wire.bottom_radius = 0.5
	wire.height = 1.0
	wire.radial_segments = 5
	wire.rings = 0
	Timber._batch(self, wire, wires, Build.mat(Color(0.14, 0.12, 0.16), 0.7), 110.0)
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	bulb.radial_segments = 12
	bulb.rings = 7
	for k in 4:
		Timber._batch(self, bulb, lit[k], Build.glow([Color(1.0, 0.75, 0.35), Color(1.0, 0.4, 0.5), Color(0.4, 0.85, 1.0), Color(0.6, 1.0, 0.55)][k], 2.2))

func _wilds() -> void:
	plant("grass", 360, 0.6, 1.2, {"clear": 2.0})
	plant("flower", 420, 0.8, 1.5, {"clear": 2.2})
	plant("duskbulb", 130, 0.8, 1.7, {"clear": 3.0, "glow": 1.0})
	plant("bush", 110, 0.9, 1.8, {"clear": 3.5})
	plant("blossom", 46, 0.55, 0.85, {"solid": [0.6, 6.0], "clear": 5.0, "zone": 2.0})
	for q in [[-56, -72, 1.6], [42, -40, 2.0], [100, -26, 1.8], [104, 44, 1.7], [20, 96, 1.8], [-60, 78, 1.8], [-8, -36, 1.4], [44, 34, 1.5]]:
		prop(["fair/duck", "fair/bear", "fair/teacup"][_rng.randi() % 3], at(q[0], q[1], -0.2), _rng.randf() * 360.0, q[2] * 1.6,
			Vector3(3.0, 3.0, 3.0) * float(q[2]))
	datapad("pad_fr_golf", at(-60, 20))
	treasure(at(104, -4), "credits", 120, "fr_golf_far")
	treasure(at(-14, -92), "credits", 90, "fr_golf_n")

func _people() -> void:
	var mull := person("mulligan", "Mulligan", "Greenkeeper", at(-73, 9), turn(185.0),
		w._style(Color(0.85, 0.8, 0.45), Color(0.4, 0.6, 0.5), Color(0.6, 0.35, 0.35), {"hat": "cap"}), _talk_mull)
	mull.marker_check = func(): return "!" if Game.quest_stage("crazy_green") <= 0 and not Game.is_quest_done("crazy_green") else ("?" if Game.at_stage("crazy_green",
		3) else "")
	var dot := person("dot", "Dot", "Duck counter", at(-79, 0), turn(160.0),
		w._style(Color(1.0, 0.8, 0.3), Color(0.95, 0.5, 0.4), Color(0.3, 0.45, 0.6), {"scale": 0.76}), _talk_dot)
	dot.marker_check = func(): return "!" if not Game.quests.has("lost_ducks") else ("?" if Game.at_stage("lost_ducks", 1) else "")
	var spots := [Vector2(-34, -70), Vector2(38, -92), Vector2(92, -66), Vector2(104, 10), Vector2(70, 84), Vector2(-46, 90), Vector2(12, 24), Vector2(-30, 24)]
	for i in spots.size():
		var l := Pickup.place(self, at(spots[i].x, spots[i].y, 0.6), "gold_duck", 1, "fr_duck_%d" % i)
		if l:
			l.add_to_group("gold_duck")
			l.collected.connect(func(_q):
				if not Game.quests.has("lost_ducks"):
					Game.start_quest("lost_ducks")
				Game.add_quest_counter("lost_ducks"))
	marker("gold_duck", at(spots[0].x, spots[0].y, 1.4))

func _foes() -> void:
	for q in [["goose", -30, -30], ["goose", -24, -36], ["skittle", -6, -56], ["skittle", 0, -52], ["jack", 40, -72], ["goose", 48, -34],
			["goose", 54, -30], ["jack", 86, -14], ["skittle", 96, -8], ["goose", 92, 44], ["jack", 72, 50], ["goose", 18, 58],
			["skittle", 12, 64], ["skittle", 6, 60], ["goose", -60, 48], ["jack", -52, 40]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-44, -34, "health"], [44, -84, "health"], [100, 26, "health"], [24, 86, "health"], [-24, -4, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-88, 7), 12.0, _arrive)
	if Game.at_stage("crazy_green", 2):
		_send_goose.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("golf_in"):
		Game.flags["golf_in"] = true
		Game.start_quest("crazy_green")
		Game.say("Pip", "That is the biggest golf ball I have ever seen. I've seen one other golf ball. But still.")
	if w.checkpoint.distance_to(at(-82, 5)) > 60.0:
		w._set_checkpoint(at(-82, 5, 0.5), deg_to_rad(turn(180.0)))

func _holed(i: int, n: int) -> void:
	Game.flags["golf_%d" % i] = n
	var under: int = PARS[i] - n
	var what: String = "HOLE IN ONE!" if n == 1 else ("Under par!" if under > 0 else ("Par." if under == 0 else "In it goes."))
	var prize := 200 if n == 1 else (90 if under > 0 else (50 if under == 0 else 25))
	Game.add_credits(prize)
	Game.notify.emit("Hole %d in %d. %s  +%d" % [i + 1, n, what, prize], Color(1.0, 0.85, 0.4))
	Sfx.play("crowd_cheer", -4.0 if under < 0 else 0.0)
	if not Game.quests.has("crazy_green"):
		Game.start_quest("crazy_green")
	if Game.at_stage("crazy_green", 1):
		Game.add_quest_counter("crazy_green")
		if Game.at_stage("crazy_green", 2):
			var total := 0
			for k in 6:
				var s: Variant = Game.flags.get("golf_%d" % k, PARS[k])
				total += int(s) if (s is int or s is float) else int(PARS[k])
			Game.say("Pip", "Round in %d! Par's 19! Is that good? The goose doesn't think it's good. The goose is coming over." % total)
			_send_goose()

func _send_goose() -> void:
	if is_instance_valid(boss):
		return
	boss = foe("goose", at(-8, 0), true, "THE ALBATROSS")
	boss.aggro_range = 45.0
	boss.max_hp *= 3.2
	boss.hp = boss.max_hp
	boss.scale = Vector3.ONE * 1.9
	for q in [[-2, 16], [4, -18], [30, 12]]:
		foe("goose", at(q[0], q[1]))
	boss.defeated.connect(func(_e):
		if Game.at_stage("crazy_green", 2):
			Game.advance_quest("crazy_green")
			Game.say("Pip", "That goose had a very bad attitude and a very good swing."))

func _talk_mull() -> void:
	if not Game.quests.has("crazy_green"):
		Game.start_quest("crazy_green")
	if Game.at_stage("crazy_green", 0):
		say([["Mulligan", ["Welcome to the Crazy Green! Six holes! No waiting! Nobody's waiting because nobody's come!",
			"It's the goose. The Krell put a goose in charge, and nobody's allowed to finish. It says there's rules. There's only one rule: ball goes in hole."]],
			["Jax", "I haven't got a club."],
			["Mulligan", ["What's that on your back? That's a club. Stand behind the ball, face where you want it, and WALLOP.", "For the little ones, give it a tap with a shot from your blaster. Drive with the hammer, putt with the gun. That's what my mum taught me."]]], func():
				Game.advance_quest("crazy_green")
				for i in 6:
					if Game.flags.has("golf_%d" % i) and Game.at_stage("crazy_green", 1):
						Game.add_quest_counter("crazy_green"))
	elif Game.at_stage("crazy_green", 1):
		say([["Mulligan", "If it goes off the felt it comes back by itself. They're very loyal, balls. Look for the red flags; gold ones are done."]])
	elif Game.at_stage("crazy_green", 2):
		say([["Mulligan", "It's by the big ball. It's got its neck out. Oh, I hate it when it's got its neck out."]])
	elif Game.at_stage("crazy_green", 3):
		say([["Mulligan", ["It's GONE? It flew off? It took its little hat?",
			"Then we're open! We're actually open! You're on the board, look: FIRST EVER ROUND. In gold paint. Mind, it's wet."]]],
			func(): Game.advance_quest("crazy_green"))
	else:
		say([["Mulligan", "We had eleven people yesterday! One of them put a ball through the jester's EYE. Best day of my life."]])

func _talk_dot() -> void:
	if not Game.quests.has("lost_ducks"):
		say([["Dot", ["I've got a hundred ducks. I had a hundred and eight. The gold ones have gone off exploring.",
			"They do that. They're gold, so they think they're special. They ARE special, but you can't tell them."]]],
			func(): Game.start_quest("lost_ducks"))
	elif Game.at_stage("lost_ducks", 1):
		say([["Dot", ["Eight! A hundred and one, a hundred and two... yes. A hundred and EIGHT. All ducks present.",
			"You can have this. It was going to be for a hundred-and-ninth duck, but I think I've got enough. For now."]]],
			func(): Game.advance_quest("lost_ducks"))
	elif Game.at_stage("lost_ducks", 0):
		say([["Dot", "They like corners, and grass, and being looked at."]])
	else:
		say([["Dot", "Somebody asked me if I ever get tired of ducks. I didn't understand the question."]])

func point_markers() -> void:
	var best := INF
	for h in holes:
		if h.ball == null or h.ball.done:
			continue
		var d: float = h.ball.global_position.distance_to(w.player.global_position)
		if d < best:
			best = d
			w.markers["golf"].global_position = h.ball.global_position + Vector3.UP * 1.6
	_nearest("gold_duck")
	if is_instance_valid(boss):
		w.markers["albatross"] = boss

func places() -> Array:
	var out := [["Clubhouse", p.world_at(-76, 5)], ["The Big Tee", p.world_at(12, 0)]]
	for i in 6:
		var z: Array = p.zones[i + 1]
		out.append(["Hole %d" % (i + 1), p.world_at(z[0].x, z[0].y)])
	out.append(["Way back", p.world_at(-112, 7)])
	return out
