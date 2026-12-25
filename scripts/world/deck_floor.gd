class_name DeckFloor
## Floors for the round decks of the sky port: planks or plates laid across a circle, with a border and whatever is painted on them. Three
## or four meshes in all. Nothing here is solid: the deck underneath does that. Anything already standing on the deck stays where it is.

const TOP := 0.022

var _parts := {}                  # Material -> SurfaceTool
var _round: PackedVector2Array
var _radius := 0.0

static func lay(radius: float, inner := 0.0) -> DeckFloor:
	var d := DeckFloor.new()
	d._radius = radius
	var n := 72
	for k in n:
		d._round.append(Vector2(sin(k * TAU / n), cos(k * TAU / n)) * (radius - inner))
	return d

func _tool(m: Material) -> SurfaceTool:
	if not _parts.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[m] = st
	return _parts[m]

func shape(m: Material, pts: PackedVector2Array, y := TOP, tone := Color(1.0, 0.0, 0.0)) -> void:
	var st := _tool(m)
	for k in range(1, pts.size() - 1):
		var a := pts[0]
		var b := pts[k]
		var c := pts[k + 1]
		if (b - a).cross(c - a) < 0.0:
			var t := b
			b = c
			c = t
		for p: Vector2 in [a, b, c]:
			st.set_normal(Vector3.UP)
			st.set_color(tone)
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, y, p.y))

func rect(m: Material, at: Vector2, size: Vector2, turn := 0.0, y := TOP + 0.012) -> void:
	var pts := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		pts.append(at + (q * size).rotated(turn))
	shape(m, pts, y)

func ring(m: Material, r0: float, r1: float, from: float, to: float, y := TOP + 0.008) -> void:
	var n := maxi(1, int(ceil((to - from) * r1 / 1.2)))
	for k in n:
		var a := lerpf(from, to, float(k) / n)
		var b := lerpf(from, to, float(k + 1) / n)
		var u := Vector2(sin(a), cos(a))
		var v := Vector2(sin(b), cos(b))
		shape(m, PackedVector2Array([u * r0, u * r1, v * r1, v * r0]), y)

## Boards or plates, `size` long and wide, laid along `turn`. Each takes one of the tones at random. `stagger` shifts every row along.
func boards(tones: Array, size: Vector2, turn: float, border: float, stagger := 0.5, salt := 3, seam := 0.035) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var inside := PackedVector2Array()
	for p in _round:
		inside.append(p * ((_radius - border) / _radius))
	var rows := int(ceil(_radius / size.y))
	for i in range(-rows, rows + 1):
		var x := -_radius - rng.randf() * size.x * (1.0 if stagger > 0.0 else 0.0)
		if stagger == 0.0:
			x = -ceil(_radius / size.x) * size.x
		while x < _radius:
			var long := size.x * (rng.randf_range(0.65, 1.2) if stagger > 0.0 else 1.0)
			var pts := PackedVector2Array()
			for q: Vector2 in [Vector2(x + seam, i * size.y + seam), Vector2(x + long - seam, i * size.y + seam),
					Vector2(x + long - seam, (i + 1) * size.y - seam), Vector2(x + seam, (i + 1) * size.y - seam)]:
				pts.append(q.rotated(turn))
			for piece in Geometry2D.intersect_polygons(pts, inside):
				shape(tones[rng.randi() % tones.size()], piece, TOP - rng.randf() * 0.006, Color(rng.randf_range(0.78, 1.0), rng.randf_range(0.0, 0.3), 0.0))
			x += long

## Glazed tiles over an oblong floor, the way old stations have them: a border of bands, and a field inside it. `kind` is 0 for eight-sided
## tiles with a small square between them, 1 for chequers set cornerwise, 2 for squares in a frame of narrow ones.
func glazed(half: Vector2, kind: int, light: Material, second: Material, dark: Material, grout: Material, pitch := 0.92, y := 0.01) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(half.x * 100.0 + half.y * 7.0) + kind
	var box := func(h: Vector2) -> PackedVector2Array: return PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])
	var tone := func() -> Color: return Color(rng.randf_range(0.84, 1.0), rng.randf_range(0.0, 0.22), 0.0)
	shape(grout, box.call(half), y - 0.005, Color(0.8, 0.2, 0.0))
	# The border, from the wall in: a broad band, a thin one, and a row of small tiles set on their corners
	var edge_ := half
	for band: Array in [[0.34, dark, 1.1], [0.10, light, 0.55]]:
		var inner := edge_ - Vector2.ONE * float(band[0])
		for side in 4:
			var along := edge_.x if side % 2 == 0 else edge_.y
			var out := edge_.y if side % 2 == 0 else edge_.x
			var n := maxi(1, roundi(along * 2.0 / float(band[2])))
			for k in n:
				var a := lerpf(-along, along, float(k) / n)
				var b := lerpf(-along, along, float(k + 1) / n)
				var d := out - float(band[0])
				var pts := PackedVector2Array([Vector2(a + 0.012, out - 0.012), Vector2(b - 0.012, out - 0.012),
					Vector2(b - 0.012, d + 0.012), Vector2(a + 0.012, d + 0.012)])
				var piece := PackedVector2Array()
				for q in pts:
					# Mitred where two sides meet
					q.x = clampf(q.x, -along + (out - q.y), along - (out - q.y))
					piece.append(q.rotated(side * PI / 2.0))
				shape(band[1], piece, y, tone.call())
		edge_ = inner
	var field: PackedVector2Array = box.call(edge_ - Vector2.ONE * 0.05)
	var lay_ := func(m: Material, pts: PackedVector2Array) -> void:
		for piece in Geometry2D.intersect_polygons(pts, field):
			shape(m, piece, y, tone.call())
	var nx := int(ceil(edge_.x / pitch)) + 1
	var ny := int(ceil(edge_.y / pitch)) + 1
	var g := 0.014
	for i in range(-nx, nx + 1):
		for j in range(-ny, ny + 1):
			var c := Vector2(i, j) * pitch
			match kind:
				0:
					var h := pitch * 0.5 - g
					var k := pitch * 0.5 - pitch * 0.2
					lay_.call(light if (i + j) % 2 == 0 else second, PackedVector2Array([c + Vector2(-k, -h), c + Vector2(k, -h),
						c + Vector2(h, -k), c + Vector2(h, k), c + Vector2(k, h),
						c + Vector2(-k, h), c + Vector2(-h, k), c + Vector2(-h, -k)]))
					var o := c + Vector2.ONE * pitch * 0.5
					var q := pitch * 0.2 - g
					lay_.call(dark, PackedVector2Array([o + Vector2(0, -q), o + Vector2(q, 0), o + Vector2(0, q), o + Vector2(-q, 0)]))
				1:
					# Set cornerwise: every other place on a finer grid
					for m in 2:
						var o := c + Vector2.ONE * pitch * 0.5 * m
						var q := pitch * 0.5 - g * 1.4
						lay_.call(light if m == 0 else (second if (i + j) % 3 else dark),
							PackedVector2Array([o + Vector2(0, -q), o + Vector2(q, 0), o + Vector2(0, q), o + Vector2(-q, 0)]))
				_:
					var w_ := pitch * 0.24
					var h := (pitch - w_) * 0.5 - g
					var o := c - Vector2.ONE * w_ * 0.5
					lay_.call(light if (i + j) % 2 == 0 else second, PackedVector2Array([o + Vector2(-h, -h), o + Vector2(h, -h),
						o + Vector2(h, h), o + Vector2(-h, h)]))
					var f := c + Vector2.ONE * (pitch * 0.5 - w_ * 0.5)
					var t := w_ * 0.5 - g
					lay_.call(second, PackedVector2Array([Vector2(o.x - h, f.y - t), Vector2(o.x + h, f.y - t), Vector2(o.x + h, f.y + t),
						Vector2(o.x - h, f.y + t)]))
					lay_.call(second, PackedVector2Array([Vector2(f.x - t, o.y - h), Vector2(f.x + t, o.y - h), Vector2(f.x + t, o.y + h),
						Vector2(f.x - t, o.y + h)]))
					lay_.call(dark, PackedVector2Array([f + Vector2(-t, -t), f + Vector2(t, -t), f + Vector2(t, t), f + Vector2(-t, t)]))

## A striped edge: `n` pairs of the two paints.
func edge(one: Material, two: Material, wide: float, n: int) -> void:
	for k in n * 2:
		ring(one if k % 2 else two, _radius - wide, _radius, k * TAU / (n * 2), (k + 1) * TAU / (n * 2), TOP)

## A box painted round something that is parked, with its corners left open.
func bay(m: Material, at: Vector2, size: Vector2, turn: float, line := 0.14) -> void:
	for s in [-1.0, 1.0]:
		rect(m, at + Vector2(s * size.x * 0.5, 0).rotated(turn), Vector2(line, size.y * 0.72), turn)
		rect(m, at + Vector2(0, s * size.y * 0.5).rotated(turn), Vector2(size.x * 0.6, line), turn)

## A dashed way from one place to the next, with an arrow every so often.
func way(m: Material, pts: Array, wide := 0.22) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var turn := d.angle()
		var n := int(a.distance_to(b) / 1.9)
		for k in n:
			var at := a + d * (k + 0.5) * 1.9
			if k % 4 == 2:
				for s in [-1.0, 1.0]:
					rect(m, at + Vector2(0, s * 0.42).rotated(turn), Vector2(1.25, 0.24), turn - s * 0.72)
			else:
				rect(m, at, Vector2(1.05, wide), turn)

func done(parent: Node3D, c: Vector3) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for m in _parts:
		var st: SurfaceTool = _parts[m]
		st.index()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	var out := MeshInstance3D.new()
	out.name = "DeckFloor"
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	out.position = c
	return out
