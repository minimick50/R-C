extends Frontier
## Haven, south: the Orchard. Rows of blossom, three windmills, a red barn and nine woollies that will not go home. The Krell
## have clamped the mills. Without the mills there is no bread, and without the bread there is no harvest supper.

const PLAN := {
	"title": "The Orchard", "out": Vector2(0, 1), "res": 170, "row": 44, "gate": 32.0, "gate_h": [4.0, 5.0], "from": Vector2(-34, 96),
	"base": 7.0, "rough": 8.0, "grain": 0.011,
	"zones": [
		[Vector2(-70, 0), 13.0, 5.4, 12.0], [Vector2(8, 4), 25.0, 5.0, 14.0], [Vector2(-30, -72), 11.0, 11.0, 16.0],
		[Vector2(38, 72), 11.0, 14.0, 18.0], [Vector2(82, -28), 11.0, 18.0, 20.0], [Vector2(-28, 62), 12.0, 5.2, 10.0],
		[Vector2(-72, -26), 9.0, 6.0, 10.0],
	],
	"roads": [
		[Vector2(-90, -1), Vector2(-70, 0), Vector2(-42, 3), Vector2(-16, 4)],
		[Vector2(-56, -6), Vector2(-46, -36), Vector2(-34, -62)],
		[Vector2(-22, 10), Vector2(-26, 36), Vector2(-28, 52)],
		[Vector2(20, 22), Vector2(34, 44), Vector2(38, 62)],
		[Vector2(30, -6), Vector2(54, -18), Vector2(72, -26)],
	],
}
const MILLS := [Vector2(-30, -72), Vector2(38, 72), Vector2(82, -28)]
const BARN := Vector2(8, 4)
const PEN := Vector2(-28, 62)
const POND := Vector2(-70, 46)
const HOUSE := Vector2(-73, -26)
## The wheat: [middle, half its size, how far it is turned]
const FIELDS := [[Vector2(-28, -17), Vector2(13, 9), 0.06], [Vector2(41, -35), Vector2(11, 9), 0.3],
	[Vector2(6, 52), Vector2(11, 10), -0.12], [Vector2(-93, 22), Vector2(9, 13), 0.1]]
const BEDS := [Vector2(-58, -30), Vector2(5.5, 7.5), 0.1]
const FLEECE := [Color(0.97, 0.95, 0.91), Color(0.97, 0.95, 0.91), Color(0.93, 0.86, 0.76), Color(0.97, 0.95, 0.91),
	Color(0.36, 0.31, 0.33), Color(0.97, 0.95, 0.91), Color(0.95, 0.78, 0.82), Color(0.97, 0.95, 0.91), Color(0.78, 0.84, 0.95)]

var mills: Array = []            # [model, clamp, free, sails' speed]
var siege: Siege
var lights: Array = []
var supper: Node3D

static func shape(a: float, b: float, h: float) -> float:
	h = maxf(h, 2.6)
	return lerpf(-2.2, h, smoothstep(9.0, 17.0, Vector2(a, b).distance_to(POND)))

func bare(a: float, b: float) -> bool:
	return Vector2(a, b).distance_to(BARN) < 24.0 or Vector2(a, b).distance_to(PEN) < 11.0 or Vector2(a, b).distance_to(HOUSE) < 8.0 or _tilled(a, b) > 0.0

## How far into a field or a bed a place is, in metres; less than nothing outside.
static func _tilled(a: float, b: float) -> float:
	var best := -9.0
	for f in FIELDS + [BEDS]:
		var d := (Vector2(a, b) - (f[0] as Vector2)).rotated(-f[2]).abs() - (f[1] as Vector2)
		best = maxf(best, -maxf(d.x, d.y) + 0.8)
	return best

func bare_ground(q: Vector2) -> float:
	var l := p.local(q.x, q.y)
	return minf(super(q), maxf(0.0, 1.0 - _tilled(l.x, l.y)))

func tone(a: float, b: float, _h: float, c: Color) -> Color:
	return c.lerp(Color(0.33, 0.21, 0.12), 0.85 * smoothstep(-1.2, 0.8, _tilled(a, b)))

func build() -> void:
	water(0.0, 1.5)
	Banks.add_to(self, 0.0, {"mid": p.mid, "half": p.half - 10.0, "path": road_distance})
	_rows()
	_mills()
	_farm()
	_fields()
	_house()
	_people()
	_foes()

func tick(delta: float) -> void:
	for m in mills:
		m[3] = move_toward(m[3], 1.0 if m[2] else 0.0, delta * 0.25)
		(m[0].find_child("sails", true, false) as Node3D).rotate_object_local(Vector3.BACK, -delta * 0.7 * float(m[3]))

func _rows() -> void:
	# Planted in lines, the way an orchard is
	var spots := []
	var tints := []
	var fruit := []
	for block in [[Vector2(-46, 26), 0.35, 4, 5], [Vector2(-8, -44), -0.2, 6, 4], [Vector2(56, 30), 0.5, 5, 6],
			[Vector2(-2, 88), 0.0, 5, 3], [Vector2(46, -66), 0.3, 6, 4], [Vector2(86, 22), 0.1, 3, 5]]:
		for i in block[2]:
			for j in block[3]:
				var q: Vector2 = block[0] + Vector2(i - block[2] * 0.5, j - block[3] * 0.5).rotated(block[1]) * 8.0
				var g := at(q.x, q.y)
				if p.rim(q.x, q.y) > 0.86 or bare(q.x, q.y) or road_distance(Vector2(g.x, g.z)) < 4.0 or g.y < 1.6:
					continue
				var bad := false
				for z in p.zones:
					bad = bad or q.distance_to(z[0]) < z[1] + 1.0
				if bad:
					continue
				var s := _rng.randf_range(0.56, 0.72)
				spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), g - Vector3.UP * 0.1))
				tints.append([Color(1, 1, 1), Color(1.0, 0.86, 0.9), Color(0.95, 1.0, 0.86)][_rng.randi() % 3])
				Build.collider_cyl(_trunks(), 0.4, 5.0, g + Vector3.UP * 2.4)
				for k in 3:
					var t := _rng.randf() * TAU
					fruit.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.26, 0.4)),
						g + Vector3(cos(t) * _rng.randf_range(1.2, 2.6), 0.14, sin(t) * _rng.randf_range(1.2, 2.6))))
	Foliage.scatter(self, Foliage.plant("blossom"), spots, Foliage.make_material(0.0, 0.08), tints, true)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 0.95
	ball.radial_segments = 10
	ball.rings = 6
	Timber._batch(self, ball, fruit, Build.mat(Color(0.86, 0.22, 0.16), 0.35), 80.0)
	plant("grass", 420, 0.7, 1.4, {"clear": 2.0})
	plant("flower", 200, 0.8, 1.4, {"clear": 2.2})
	plant("bush", 70, 0.8, 1.6, {"clear": 4.0})
	plant("rock", 26, 0.8, 2.0, {"clear": 4.5, "zone": 3.0})

var _trunk_body: StaticBody3D

func _trunks() -> StaticBody3D:
	if _trunk_body == null:
		_trunk_body = StaticBody3D.new()
		add_child(_trunk_body)
	return _trunk_body

func _mills() -> void:
	for i in MILLS.size():
		var c := at(MILLS[i].x, MILLS[i].y)
		var to_farm := look(c, at(BARN.x, BARN.y))
		var body := solid("outlands/windmill", c, to_farm)
		var f := Vector3(sin(deg_to_rad(to_farm)), 0, cos(deg_to_rad(to_farm)))
		var side := f.cross(Vector3.UP)
		# The clamp sits on the gallery, by the shaft
		var spot := c + side * 3.95 + Vector3.UP * 5.1
		var clamp_ := Wreckable.make(self, "krell/flak", spot, to_farm + 90.0, "MILL CLAMP", 150.0, Vector3(1.4, 1.5, 1.4), {"scale": 0.42})
		clamp_.wrecked.connect(func(_x): _freed(i))
		clamp_.set_meta("i", i)
		mills.append([body, clamp_, false, 0.0])
		var foot := c - side * 5.0
		match i:
			0:
				# A plain wooden stair
				Timber.walk(self, [foot - f * 9.5 + Vector3.UP * (Terrain.height_at((foot - f * 9.5).x, (foot - f * 9.5).z) - c.y + 0.1),
					foot - f * 1.4 + Vector3.UP * 4.9, c - side * 4.3 + Vector3.UP * 5.05], 2.0, {"posts": true})
			1:
				# A hay cart with a good spring in it
				var h := c - side * 7.4
				h.y = Terrain.height_at(h.x, h.z)
				var hay := prop("dress/hay_bale", h, to_farm, 1.7, Vector3(2.6, 1.7, 2.6))
				var b := Bouncer.make(self, h + Vector3.UP * 1.9, 1.7, 17.0, side * 1.6)
				b.shape = hay
				prop("dress/hay_bale", h + f * 3.0, 30.0, 1.0, Vector3(1.6, 1.1, 1.6))
			2:
				# Crates, one higher than the next
				for k in 3:
					var at_ := c - side * (9.6 - k * 1.9) + f * (k - 1.0) * 1.2
					at_.y = c.y - 0.4
					for j in k + 1:
						prop("props/prop_crate_wood", at_ + Vector3.UP * (j * 1.45), _rng.randf_range(-8, 8), 1.55, Vector3(1.75, 1.5, 1.75))
		marker("mill_%d" % i, c + Vector3.UP * 8.0)
		plant("bush", 6, 0.8, 1.3, {"area": [MILLS[i], 15.0], "anywhere": true, "clear": 3.0})
	marker("mill", at(MILLS[0].x, MILLS[0].y, 8.0))

func _farm() -> void:
	var c := at(BARN.x, BARN.y)
	solid("outlands/barn", c + Vector3(0, 0, 0), look(c, at(-60, 0)), 1.25)
	marker("barn", c + Vector3.UP * 11.0)
	for q in [[-4, 18, 30.0], [-7, 16, 80.0], [20, -10, 10.0], [23, -8, 50.0], [22, 14, 0.0]]:
		prop("dress/hay_bale", at(q[0], q[1]), q[2], 1.3, Vector3(2.0, 1.4, 2.0))
	prop("dress/cart", at(-10, -8), turn(40.0), 1.2, Vector3(2.4, 1.4, 3.0))
	prop("dress/well", at(-14, 16), 0.0, 1.2, Vector3(2.2, 2.4, 2.2))
	prop("dress/hover_truck", at(26, 6), turn(200.0), 1.1, Vector3(2.4, 1.6, 3.6))
	# The long table for the harvest supper, and its lanterns
	var table := prop("farm/supper_table", at(-8.5, -0.5), turn(0.0), 1.0, Vector3(5.4, 0.92, 2.4))
	supper = Models.part(table, "laid")
	supper.visible = false
	var posts := [at(-20, -10, 4.4), at(-19, 6, 4.4), at(-9, 21, 4.4), at(8, 26, 4.4)]
	for i in posts.size():
		Build.cyl(self, 0.12, 4.6, Structures.m_stone_dark(), posts[i] - Vector3.UP * 2.2, Vector3.ZERO, 0.09, 7)
		if i > 0:
			for k in 7:
				var t := (k + 0.5) / 7.0
				var q: Vector3 = posts[i - 1].lerp(posts[i], t) - Vector3.UP * 3.2 * t * (1.0 - t)
				var tint: Color = [Color(1.0, 0.7, 0.35), Color(1.0, 0.5, 0.4), Color(0.6, 0.9, 0.7)][k % 3]
				var s := Build.sphere(self, 0.24, Build.glow(tint, 2.4), q, Vector3(1, 1.2, 1), 10)
				s.visible = false
				lights.append(s)
	for k in 2:
		var l := Build.light(self, posts[k + 1] - Vector3.UP * 0.6, Color(1.0, 0.75, 0.45), 2.6, 16.0)
		l.visible = false
		lights.append(l)
	# The pen
	var pc := at(PEN.x, PEN.y)
	for k in 14:
		var a := k * TAU / 14.0
		var e := pc + Vector3(cos(a), 0, sin(a)) * 8.6
		if road_distance(Vector2(e.x, e.z)) < 5.0:
			continue
		e.y = Terrain.height_at(e.x, e.z)
		prop("props/prop_fence", e, rad_to_deg(-a) + 90.0, 1.25)
	prop("dress/hay_bale", pc + Vector3(2.0, 0, 3.0), 20.0, 1.0, Vector3(1.6, 1.1, 1.6))
	marker("pen", pc + Vector3.UP * 3.0)
	siege = Siege.new()
	add_child(siege)
	siege.global_position = c
	siege.reach = 48.0
	siege.waves = [["scrapper", "scrapper", "trooper", "trooper"], ["trooper", "hornet", "aegis", "scrapper"],
		["bulwark", "hornet", "trooper", "trooper"], ["*bruiser", "aegis", "trooper"]]
	siege.gates = [at(26, -22), at(30, 20), at(-2, 30)]
	siege.won.connect(_saved)
	siege.lost.connect(func(): Game.say("Pip", "They're IN the barn! They're writing things down! Get back here!"))
	siege.wave.connect(func(n: int):
		Game.notify.emit("Save the harvest: %d of 4" % (n + 1), Color(1.0, 0.8, 0.45)))

## Wheat in rows, a scarecrow in the big field, walls, hives, and what the pickers have left standing about.
func _fields() -> void:
	var ears := []
	var tints := []
	for f in FIELDS:
		var half: Vector2 = f[1]
		var nx := int(half.x * 2.0 / 0.72)
		var nz := int(half.y * 2.0 / 0.72)
		for i in nx:
			for j in nz:
				# A way through the middle, wide enough for a cart
				var l := Vector2((i + 0.5) / nx * 2.0 - 1.0, (j + 0.5) / nz * 2.0 - 1.0) * half
				if absf(l.y - sin(l.x * 0.3) * 1.2) < 1.3:
					continue
				var q: Vector2 = f[0] + (l + Vector2(_rng.randf_range(-0.16, 0.16), _rng.randf_range(-0.16, 0.16))).rotated(f[2])
				var g := at(q.x, q.y)
				if p.rim(q.x, q.y) > 0.86 or road_distance(Vector2(g.x, g.z)) < 3.2 or g.y < 1.6:
					continue
				ears.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1.15, _rng.randf_range(0.95, 1.22), 1.15)), g - Vector3.UP * 0.06))
				tints.append(Color.WHITE * _rng.randf_range(0.9, 1.08))
	Foliage.scatter(self, Foliage.plant("wheat"), ears, Foliage.make_material(0.0, 0.16, 1.0), tints, false)
	for q in [[-29, -21, 150.0], [40, -30, 200.0], [4, 56.5, 20.0]]:
		prop("farm/scarecrow", at(q[0], q[1]), turn(q[2]), 1.15)
	# The beds beside the house: three rows of cabbages, two of pumpkins
	var rows := {"cabbage": [], "pumpkin": []}
	for i in 5:
		for j in (13 if i < 3 else 6):
			var q: Vector2 = BEDS[0] + Vector2(-4.4 + i * 2.2, -6.6 + j * (1.1 if i < 3 else 2.4)).rotated(BEDS[2])
			var g := at(q.x, q.y)
			if road_distance(Vector2(g.x, g.z)) > 3.0:
				rows["cabbage" if i < 3 else "pumpkin"].append(Transform3D(Basis(Vector3.UP,
					_rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.05, 1.4)), g - Vector3.UP * 0.03))
	for k in rows:
		Foliage.scatter(self, Foliage.plant(k), rows[k], Foliage.make_material(0.0, 0.02), [], true)
	# Dry-stone walls, with a gap wherever something has to get through
	_wall([Vector2(-55, 9), Vector2(-46, 10.5), Vector2(-34, 11.5), Vector2(-24, 12)])
	_wall([Vector2(-43, -5), Vector2(-34, -5.5), Vector2(-27, -5.5)])
	_wall([Vector2(-20, -28.5), Vector2(-29, -28.5), Vector2(-38, -28)])
	_wall([Vector2(-65, -39.5), Vector2(-58, -40), Vector2(-51.5, -39.5)])
	_wall([Vector2(-83, -18), Vector2(-84, -27), Vector2(-81.5, -35)])
	_wall([Vector2(28, -47), Vector2(38, -46.5), Vector2(47, -44)])
	_wall([Vector2(-6, 65), Vector2(4, 65.5), Vector2(14, 64)])
	_wall([Vector2(46.5, 43.5), Vector2(49, 50), Vector2(50.5, 58)])
	for q in [[-37, 15, 160.0], [-40.5, 16.5, 190.0], [-33.5, 14.6, 175.0], [66, 6, 200.0], [69, 8.5, 230.0]]:
		prop("farm/beehive", at(q[0], q[1], -0.05), turn(q[2]), 1.1, Vector3(2.2, 1.6, 1.0))
	for q in [[-49.5, 23, 60.0], [-34, 33, 200.0], [-12, -50, 120.0], [6, -40, 300.0], [58, 24, 30.0], [70, 36, 250.0], [44, -62, 90.0], [2, 84, 10.0]]:
		prop("farm/picking_ladder", at(q[0], q[1], -0.06), turn(q[2]), 1.1)
		prop("farm/apple_crates", at(q[0] + 2.4, q[1] + 1.2, -0.03), turn(q[2] + 50.0), 1.1, Vector3(1.8, 1.0, 0.9))
	for q in [[-3, -9, 20.0], [17, 17, 210.0], [20.5, 16, 160.0], [-64, 11.5, 170.0]]:
		prop("farm/apple_crates", at(q[0], q[1]), turn(q[2]), 1.25, Vector3(2.0, 1.1, 1.0))

func _wall(line: Array) -> void:
	var stones := []
	var body := StaticBody3D.new()
	add_child(body)
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 2.9))
		for k in n:
			var from := a.lerp(b, float(k) / n)
			var to := a.lerp(b, float(k + 1) / n)
			var p0 := at(from.x, from.y)
			var p1 := at(to.x, to.y)
			var x := p1 - p0
			var z := Vector3(-x.z, 0, x.x).normalized()
			if (stones.size() * 7) % 3 == 1:
				z = -z
				x = -x
			var long := x.length()
			x = x.normalized()
			var t := Transform3D(Basis(x * (long / 2.92), z.cross(x) * _rng.randf_range(0.98, 1.1), z), (p0 + p1) * 0.5 - Vector3.UP * 0.06)
			stones.append(t)
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(long, 1.6, 0.56)
			cs.shape = box
			cs.transform = Transform3D(Basis(x, z.cross(x), z), (p0 + p1) * 0.5 + Vector3.UP * 0.35)
			body.add_child(cs)
	Models.many(self, "farm/stone_wall", stones, {"stone_block": Color(0.66, 0.63, 0.56)})

## Where Nan lives.
func _house() -> void:
	var c := at(HOUSE.x, HOUSE.y)
	var face := look(c, at(-66, -4))
	solid("farm/farmhouse", c, face, 1.15)
	var f := Vector3(sin(deg_to_rad(face)), 0, cos(deg_to_rad(face)))
	var side := f.cross(Vector3.UP)
	var near := func(along: float, across: float) -> Vector3:
		var q := c + f * along + side * across
		q.y = Terrain.height_at(q.x, q.z)
		return q
	prop("dress/pots", near.call(4.4, 3.4), 20.0, 1.0, Vector3(0.9, 0.8, 0.9))
	prop("props/prop_bench", near.call(4.3, -3.0), face, 1.1, Vector3(1.8, 0.6, 0.6))
	prop("dress/log_pile", near.call(-1.0, 6.9), face + 90.0, 1.0, Vector3(1.6, 1.1, 2.4))
	prop("farm/beehive", near.call(6.0, -9.0), face + 30.0, 1.0, Vector3(2.0, 1.5, 0.9))
	Build.light(self, c + f * 5.2 + Vector3.UP * 2.6, Color(1.0, 0.78, 0.5), 1.1, 8.0)
	prop("dress/rowboat", at(POND.x + 11.5, POND.y - 8.5, 0.1), turn(35.0), 1.1, Vector3(1.6, 0.9, 3.4))

func _people() -> void:
	prop("dress/shrine", at(-82, -10), turn(60.0), 1.1)
	prop("props/prop_stall", at(-66, 8), turn(200.0), 1.1, Vector3(3.0, 2.4, 2.0))
	prop("dress/cart", at(-76, 8), turn(110.0), 1.1, Vector3(2.4, 1.4, 3.0))
	var nan := person("bramble", "Nan Bramble", "Orchard keeper", at(-68, -2), turn(180.0),
		w._style(Color(0.5, 0.3, 0.45), Color(0.95, 0.9, 0.8), Color(0.32, 0.28, 0.3), {"scale": 0.92}), _talk_nan)
	nan.marker_check = func(): return "!" if Game.quest_stage("harvest") <= 0 and not Game.is_quest_done("harvest") else ("?" if Game.at_stage("harvest",
		3) else "")
	var corin := person("corin", "Corin", "Woolly wrangler, first day", at(-34, 47), turn(200.0),
		w._style(Color(0.4, 0.55, 0.35), Color(0.85, 0.75, 0.5), Color(0.35, 0.3, 0.26), {"hat": "cap", "scale": 0.86}), _talk_corin)
	corin.marker_check = func(): return "!" if not Game.quests.has("woollies") else ("?" if Game.at_stage("woollies", 1) else "")
	var pen := at(PEN.x, PEN.y)
	var out := [Vector2(-50, 74), Vector2(-6, 58), Vector2(-52, 30), Vector2(4, 74), Vector2(-14, 40), Vector2(-46, 88), Vector2(24, 48),
		Vector2(-60, 66), Vector2(-20, 90)]
	var done := Game.quest_stage("woollies") >= 1 or Game.is_quest_done("woollies")
	for i in out.size():
		var inside_ := done or Game.flags.has("woolly_%d" % i)
		var at_ := pen + Vector3(cos(i * 0.7) * 3.0, 0, sin(i * 0.7) * 3.0) if inside_ else at(out[i].x, out[i].y)
		var s := Woolly.make(self, at_, pen, 7.4, FLEECE[i])
		s.penned = inside_
		var idx := i
		s.home.connect(func(_x): _penned(idx))
	marker("woolly", at(out[0].x, out[0].y, 2.0))
	datapad("pad_fr_orchard", at(-60, 40))
	treasure(at(96, -34), "credits", 120, "fr_orchard_hill")
	treasure(at(30, 92), "credits", 60, "fr_orchard_far")

func _foes() -> void:
	for q in [["trooper", -36, -64], ["scrapper", -24, -62], ["trooper", -22, -78], ["hornet", -34, -84], ["scrapper", 30, 62],
			["aegis", 44, 62], ["trooper", 48, 74], ["hornet", 34, 84], ["bulwark", 72, -24], ["trooper", 84, -40], ["trooper", 92, -26],
			["scrapper", 74, -36], ["duskhound", 60, 46], ["duskhound", 56, -50]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-40, -76, "health"], [46, 80, "health"], [90, -20, "health"], [14, 28, "thorns"], [-20, -6, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-88, -1), 12.0, _arrive)
	when_near(at(BARN.x, BARN.y), 22.0, func():
		if Game.at_stage("harvest", 2) and not siege.running:
			siege.start())
	for i in mills.size():
		if Game.flags.has("mill_%d" % i) or Game.quest_stage("harvest") >= 2 or Game.is_quest_done("harvest"):
			mills[i][2] = true
			mills[i][3] = 1.0
			(mills[i][1] as Wreckable).queue_free()
	if Game.quest_stage("harvest") >= 3 or Game.is_quest_done("harvest"):
		_party()

func _arrive() -> void:
	if not Game.flags.has("orchard_in"):
		Game.flags["orchard_in"] = true
		Game.start_quest("harvest")
		Game.say("Pip", "Jax. JAX. There are clouds with LEGS.")
	if w.checkpoint.distance_to(at(-78, 0)) > 60.0:
		w._set_checkpoint(at(-78, 0, 0.5), deg_to_rad(turn(180.0)))

func _freed(i: int) -> void:
	if mills[i][2]:
		return
	mills[i][2] = true
	Game.flags["mill_%d" % i] = true
	Sfx.play_at("objective", (mills[i][0] as Node3D).global_position, 3.0, 0.8)
	if not Game.quests.has("harvest"):
		Game.start_quest("harvest")
	if Game.at_stage("harvest", 1):
		Game.add_quest_counter("harvest")
		if Game.at_stage("harvest", 2):
			Game.say("Pip", "All three mills, turning! Oh. The Krell can see that too. They're heading for the BARN!")

func _party() -> void:
	for l in lights:
		(l as Node3D).visible = true
	supper.visible = true

func _saved() -> void:
	if not Game.at_stage("harvest", 2):
		return
	Game.advance_quest("harvest")
	_party()
	Sfx.sting("victory")
	Game.say("Pip", "And STAY out! That's not your barn! It's not my barn either, but I'm very attached to it!")

func _penned(i: int) -> void:
	if Game.flags.has("woolly_%d" % i):
		return
	Game.flags["woolly_%d" % i] = true
	Sfx.play("objective", -4.0, 1.3)
	FX.ring(at(PEN.x, PEN.y, 0.3), Color(1.0, 0.95, 0.8), 6.0, 0.5)
	if not Game.quests.has("woollies"):
		Game.start_quest("woollies")
	if Game.at_stage("woollies", 0):
		Game.add_quest_counter("woollies")

func _talk_nan() -> void:
	if not Game.quests.has("harvest"):
		Game.start_quest("harvest")
	if Game.at_stage("harvest", 0):
		say([["Nan Bramble", ["You're the courier! Look at you. You want feeding.",
			"Well, you can't be fed. That's the trouble. The Krell have clamped my mills. All three. 'Unlicensed use of wind.' WIND!"]],
			["Jax", "Where are the clamps?"],
			["Nan Bramble", ["Up on the galleries. One's got a stair. One's got a hay cart that I've been meaning to fix the springs on. And one's up the big hill, behind some crates.", "No mills, no flour. No flour, no supper. And it's harvest supper TONIGHT."]]], func():
				Game.advance_quest("harvest")
				for m in mills:
					if m[2] and Game.at_stage("harvest", 1):
						Game.add_quest_counter("harvest"))
	elif Game.at_stage("harvest", 1):
		say([["Nan Bramble", "If you see a sail that's not turning, that's one that wants you. Mind the woollies. They bounce."]])
	elif Game.at_stage("harvest", 2):
		say([["Nan Bramble", "Never mind me! The BARN! The whole harvest's in there!"]])
	elif Game.at_stage("harvest", 3):
		say([["Nan Bramble", ["Not a single sack gone. I counted. Then I counted again, because I was enjoying it.",
			"Sit down. Sit DOWN. There's bread, there's plum jam, there's a pie with your name on it. I spelt it 'Jacks'. It's still yours."]]],
			func(): Game.advance_quest("harvest"))
	else:
		say([["Nan Bramble", "There's always a place at the table for you. And one for the little robot. It doesn't eat, but it likes to be asked."]])

func _talk_corin() -> void:
	if not Game.quests.has("woollies"):
		say([["Corin", ["Have you ever lost nine of something? On your first day?",
			"They're not clever, but they're FAST. They run away from you. So if you get behind them, they run at the pen. That's the whole job. It sounds so easy when you say it."]]],
			func(): Game.start_quest("woollies"))
	elif Game.at_stage("woollies", 1):
		say([["Corin", ["Nine! NINE! There's even the pink one! Nobody's ever got the pink one in!",
			"Nan said if I lost them I'd be on turnips. I hate turnips. You've saved my life, basically."]]],
			func(): Game.advance_quest("woollies"))
	elif Game.at_stage("woollies", 0):
		say([["Corin", "Get round the back of them and walk. Don't run. If you jump on one you'll go up in the air, and it'll look really smug."]])
	else:
		say([["Corin", "I've named them all. They're all called Dave. It saves time."]])

func point_markers() -> void:
	var best := INF
	for m in mills:
		var d: float = (m[0] as Node3D).global_position.distance_to(w.player.global_position)
		if not m[2] and d < best:
			best = d
			w.markers["mill"].global_position = (m[0] as Node3D).global_position + Vector3.UP * 9.0
	best = INF
	for s in get_tree().get_nodes_in_group("woolly"):
		var d: float = (s as Node3D).global_position.distance_to(w.player.global_position)
		if not s.penned and d < best:
			best = d
			w.markers["woolly"].global_position = (s as Node3D).global_position + Vector3.UP * 2.4

func places() -> Array:
	return [["Nan's stall", p.world_at(-70, 0)], ["Nan's house", p.world_at(-70, -16)], ["The barn", p.world_at(8, 4)], ["Stair Mill", p.world_at(-30, -72)],
		["Hay Mill", p.world_at(38, 72)], ["Hill Mill", p.world_at(82, -28)], ["Woolly pen", p.world_at(-28, 62)],
		["Way back", p.world_at(-112, -1)]]
