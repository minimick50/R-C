class_name SkyIsle
extends RefCounted
## What is underneath Port Halcyon. Each island is a torn-off piece of cliff, in ledges, hung with gardens, and held up by great
## brass lift engines that the city would rather visitors did not think about.

static var _rock: Array[ArrayMesh] = []
static var _vine: ArrayMesh

static func m_rock() -> Material:
	return Cliffs.rock("solenne", Color(0.62, 0.40, 0.33), "cliff")

## Three carved roots, a metre across the top and a metre deep, stretched to fit whatever they hang from.
static func _root(k: int) -> ArrayMesh:
	while _rock.size() <= k:
		var n := FastNoiseLite.new()
		n.seed = 40 + _rock.size()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 1.1
		n.fractal_octaves = 4
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := []
		var steps := 26
		var sides := 44
		for i in steps + 1:
			var u := float(i) / steps
			# It narrows in ledges: a drop, then a step in, then a drop
			var ledge := (floorf(u * 5.0) + smoothstep(0.55, 1.0, fposmod(u * 5.0, 1.0))) / 5.0
			var r := lerpf(1.0, 0.05, pow(lerpf(u, ledge, 0.62), 0.82))
			var ring := []
			for j in sides:
				var a := -j * TAU / sides
				var o := Vector3(cos(a), 0, sin(a))
				var rough := 1.0 + n.get_noise_3d(o.x * 1.3, u * 2.4, o.z * 1.3) * 0.5 * smoothstep(0.0, 0.16, u)
				var hang := n.get_noise_3d(o.x * 2.2, 9.0, o.z * 2.2) * 0.22 * smoothstep(0.1, 0.7, u)
				var under := smoothstep(0.55, 0.95, fposmod(u * 5.0, 1.0))
				var far := minf(r * rough, 1.0 - u * 0.12)
				ring.append([Vector3(o.x * far, -u - hang, o.z * far), Color(lerpf(1.0, 0.5, u) * lerpf(1.0, 0.62, under), lerpf(0.55, 0.15, under), 0.0)])
			rings.append(ring)
		rings.reverse()
		Carve._skin(st, rings)
		st.generate_normals()
		st.index()
		_rock.append(st.commit())
	return _rock[k]

static func under(parent: Node3D, top: Vector3, r: float, salt: int, glow: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var deep := 9.0 + r * 1.05
	var m := MeshInstance3D.new()
	m.mesh = _root(absi(salt) % 3)
	m.material_override = m_rock()
	m.position = top
	m.rotation.y = rng.randf() * TAU
	m.scale = Vector3(r * 0.99, deep, r * 0.99)
	parent.add_child(m)
	# Smaller pieces that hang beside the big one
	for k in int(2 + r * 0.12):
		var a := rng.randf() * TAU
		var s := MeshInstance3D.new()
		s.mesh = _root((absi(salt) + k + 1) % 3)
		s.material_override = m_rock()
		var q := r * rng.randf_range(0.16, 0.3)
		s.position = top + Vector3(sin(a), 0, cos(a)) * (r - q * 1.15) - Vector3(0, 0.3, 0)
		s.rotation.y = rng.randf() * TAU
		s.scale = Vector3(q, deep * rng.randf_range(0.3, 0.52), q)
		parent.add_child(s)
	_gardens(parent, top, r, rng)
	if r > 11.0:
		_engines(parent, top, r, deep, rng, glow)

## Ivy and creepers over the edge, in a few big batches, with blossom here and there.
static func _gardens(parent: Node3D, top: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var at := []
	var tints := []
	var runs := int(r * 3.2)
	for k in runs:
		var a := k * TAU / runs + rng.randf_range(-0.12, 0.12)
		if rng.randf() < 0.25:
			continue
		var long := rng.randf_range(1.4, 6.2) * lerpf(0.7, 1.15, minf(r / 30.0, 1.0))
		var out := Vector3(sin(a), 0, cos(a))
		var pink := rng.randf() < 0.16
		var n := int(long / 0.42)
		for j in n:
			var u := float(j) / n
			var p := top + out * (r + 0.42 + sin(u * 5.0 + k) * 0.12 - u * 0.5) + Vector3(0, 0.75 - u * long,
				0) + out.cross(Vector3.UP) * (sin(u * 7.0 + k * 1.7) * 0.22)
			var s := lerpf(1.6, 0.6, u) * rng.randf_range(0.85, 1.25)
			at.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), a + rng.randf_range(-0.7, 0.7),
				rng.randf() * TAU)).scaled(Vector3.ONE * s), p))
			tints.append(Color(0.96, 0.6, 0.72).lerp(Color(1.0, 0.86, 0.84), rng.randf()) if pink and u > 0.15 else Color(0.22, 0.42,
				0.24).lerp(Color(0.5, 0.62, 0.28), rng.randf()))
	if at.is_empty():
		return
	Foliage.scatter(parent, _leaf(), at, Foliage.make_material(0.0, 0.0), tints, false)

static func _leaf() -> ArrayMesh:
	if _vine == null:
		var q := QuadMesh.new()
		q.size = Vector2(0.78, 0.78)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(q, 0, Transform3D.IDENTITY)
		st.append_from(q, 0, Transform3D(Basis(Vector3.UP, 1.2), Vector3(0.05, 0.12, 0.05)))
		_vine = st.commit()
	return _vine

## What makes a bridge between islands worth crossing slowly: stone ribs under it, lamps with flower baskets, ivy over the sides.
## `body` is the bridge, lying along its own Z; `w` and `span` are how wide and long it is.
static func bridge(body: Node3D, w: float, span: float, salt: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var stone := Skyport.m_deck_dark()
	var gold := Skyport.m_gold()
	var bays := maxi(1, int(span / 11.0))
	var step := span / bays
	var leaves := []
	var tints := []
	for k in bays:
		var mid := -span * 0.5 + (k + 0.5) * step
		# A shallow stone vault, in five blocks a side
		for s in [-1, 1]:
			for j in 6:
				var a0 := j / 6.0 * PI
				var a1 := (j + 1) / 6.0 * PI
				var p0 := Vector3(0, -2.3 + sin(a0) * 1.7, -cos(a0) * step * 0.5)
				var p1 := Vector3(0, -2.3 + sin(a1) * 1.7, -cos(a1) * step * 0.5)
				var m := (p0 + p1) * 0.5 + Vector3(s * (w * 0.5 - 0.3), 0, mid)
				var d := p1 - p0
				Build.box(body, Vector3(0.5, 0.42, d.length() + 0.06), stone, m, Vector3(-rad_to_deg(atan2(d.y, d.z)), 0, 0))
		Build.box(body, Vector3(w - 0.2, 0.3, 0.5), stone, Vector3(0, -2.2, mid - step * 0.5))
	for k in bays + 1:
		var z := clampf(-span * 0.5 + k * step, -span * 0.5 + 1.2, span * 0.5 - 1.2)
		for s in [-1, 1]:
			if (k + (s + 1) / 2) % 2 == 0:
				continue
			var x: float = s * (w * 0.5 + 0.02)
			Build.cyl(body, 0.09, 3.4, gold, Vector3(x, 1.7, z), Vector3.ZERO, 0.06, 10)
			Build.sphere(body, 0.24, Build.glow(Color(1.0, 0.8, 0.48), 3.2), Vector3(x, 3.55, z), Vector3(1, 1.15, 1), 14)
			Build.cyl(body, 0.3, 0.1, gold, Vector3(x, 3.86, z), Vector3.ZERO, 0.04, 12)
			Build.torus(body, 0.26, 0.34, gold, Vector3(x, 2.2, z))
			for j in 9:
				var a := j * TAU / 9.0
				leaves.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.8, 0.4), a,
					rng.randf() * TAU)).scaled(Vector3.ONE * rng.randf_range(0.5, 0.75)),
					Vector3(x + sin(a) * 0.24, 2.18 - rng.randf() * 0.35, z + cos(a) * 0.24)))
				tints.append([Color(1.0, 0.5, 0.62), Color(1.0, 0.84, 0.5), Color(0.34, 0.54, 0.26), Color(0.42, 0.6, 0.3)][rng.randi() % 4])
	for k in int(span * 1.5):
		var s := -1 if rng.randf() < 0.5 else 1
		var z := rng.randf_range(-span * 0.5, span * 0.5)
		var long := rng.randi_range(2, 5)
		for j in long:
			leaves.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), PI * 0.5 * s + rng.randf_range(-0.6, 0.6),
				rng.randf() * TAU)).scaled(Vector3.ONE * lerpf(1.1, 0.5, float(j) / long)),
				Vector3(s * (w * 0.5 + 0.14), -0.1 - j * 0.42, z + rng.randf_range(-0.15, 0.15))))
			tints.append(Color(0.22, 0.42, 0.24).lerp(Color(0.5, 0.62, 0.28), rng.randf()))
	Foliage.scatter(body, _leaf(), leaves, Foliage.make_material(0.0, 0.0), tints, false, 150.0)

## A ring of lift engines round the root, each a brass bell over a column of blue light, piped to one another.
static func _engines(parent: Node3D, top: Vector3, r: float, deep: float, rng: RandomNumberGenerator, glow: Color) -> void:
	var brass := Build.mat(Color(0.78, 0.55, 0.28), 0.34, 0.85)
	var dark := Build.mat(Color(0.2, 0.21, 0.26), 0.5, 0.6)
	var hot := Build.glow(Color(0.45, 0.85, 1.0), 3.0)
	var count := 4 if r < 24.0 else 6
	var turn := rng.randf() * TAU
	var size := clampf(r * 0.085, 1.1, 2.7)
	var ring := r * 0.72
	var y := -deep * 0.30
	var last := Vector3.ZERO
	var first := Vector3.ZERO
	for k in count + 1:
		var a := turn + k * TAU / count
		var p := top + Vector3(sin(a) * ring, y, cos(a) * ring)
		if k < count:
			var e := Build.pivot(parent, p)
			Build.cyl(e, size * 1.05, size * 1.5, brass, Vector3(0, 0, 0), Vector3.ZERO, size * 0.62, 24)
			Build.cyl(e, size * 0.66, size * 1.2, dark, Vector3(0, size * 1.3, 0), Vector3.ZERO, -1.0, 20)
			Build.torus(e, size * 0.98, size * 1.16, brass, Vector3(0, -size * 0.74, 0))
			Build.torus(e, size * 0.6, size * 0.76, dark, Vector3(0, size * 0.72, 0))
			var stem := deep * 0.3 - 1.2 - size * 1.3         # up into the rock, and no further
			if stem > 0.3:
				Build.cyl(e, size * 0.24, stem, dark, Vector3(0, size * 1.3 + stem * 0.5, 0), Vector3.ZERO, -1.0, 12)
			Build.cyl(e, size * 0.9, 0.12, hot, Vector3(0, -size * 0.66, 0), Vector3.ZERO, -1.0, 24).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var beam := Build.cyl(e, size * 0.12, size * 5.2, Build.glow(Color(0.45, 0.85, 1.0, 0.16), 1.6), Vector3(0, -size * 3.3, 0),
				Vector3.ZERO, size * 0.86, 20)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var strut := top + Vector3(sin(a) * (r - 0.6), 0.2, cos(a) * (r - 0.6))
			var foot := p + Vector3(0, size * 1.5, 0)
			Build.cyl(parent, size * 0.14, strut.distance_to(foot), brass, (strut + foot) * 0.5, Vector3.ZERO, -1.0,
				8).basis = Basis(Quaternion(Vector3.UP, (strut - foot).normalized()))
		if k == 0:
			first = p
		else:
			var b := p if k < count else first
			for j in 5:
				var u := last.lerp(b, j / 5.0) + Vector3(0, size * 1.5 - sin(j / 5.0 * PI) * size * 0.8, 0)
				var v := last.lerp(b, (j + 1) / 5.0) + Vector3(0, size * 1.5 - sin((j + 1) / 5.0 * PI) * size * 0.8, 0)
				Build.cyl(parent, size * 0.16, u.distance_to(v) + 0.1, dark, (u + v) * 0.5, Vector3.ZERO, -1.0,
					8).basis = Basis(Quaternion(Vector3.UP, (v - u).normalized()))
		last = p
	# Lamps all along the rim, seen from every other island
	var lamps := []
	for k in int(r * 1.1):
		var a := k * TAU / int(r * 1.1)
		lamps.append(Transform3D(Basis.IDENTITY, top + Vector3(sin(a) * (r + 0.46), -0.62, cos(a) * (r + 0.46))))
	var bulb := SphereMesh.new()
	bulb.radius = 0.15
	bulb.height = 0.3
	bulb.radial_segments = 8
	bulb.rings = 4
	Foliage.scatter(parent, bulb, lamps, Build.glow(glow.lerp(Color(1.0, 0.82, 0.5), 0.6), 3.4), [], false)
