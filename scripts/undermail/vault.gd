class_name Vault
extends Node3D
## One of the old Vega Courier sorting stations that run under every world: a lobby, three halls of machinery that nobody has
## switched off, and the postmaster's office. Each hall is a node of its own that runs along +Z from its door; the next one
## leaves through a side wall. Undermail says which halls there are and what the place looks like.

const W := 8.0                   # from the middle of a hall to its wall
const H := 8.0                   # up to where the roof begins to curve
const ROOF := 4.0
const PIT := -11.0
const DOOR := 6.0                # from the end of a hall back to its side door

var look := {}
var hard := 0.0                  # 0 on the first world, 1 on the last
var foes: Array = []
var rooms: Array = []            # {node, kind, len, rise, side, spot, yaw, locked, door, ...}
var floors: Array = []           # [seen from above, height]
var here := 0                    # the hall Jax is in
var reached := 0                 # the furthest one, where a fall puts him back
var office: Node3D
var clerk: Node3D
var letter: Node3D
var player: Player
var rng := RandomNumberGenerator.new()
var _at := Vector3.ZERO
var _yaw := 0.0
var _mat := {}
var _runs: Array = []            # what rushes through the glass tubes: [node, from, to, speed, where]
var _belts: Array = []
var _falling := false
var _t := 0.0

signal hall_done(index: int)

func build(p_look: Dictionary, p_hard: float, halls: Array, sides: Array, p_foes: Array, dice: int) -> void:
	look = p_look
	hard = p_hard
	foes = p_foes
	rng.seed = dice
	_paint()
	_lobby(sides[0])
	for i in halls.size():
		call("_hall_" + String(halls[i]), sides[i + 1])
	_office()
	for i in rooms.size():
		_furnish(rooms[i])
	# Soft light from above, chiefly so that Jax has a shadow to land on
	var sky := DirectionalLight3D.new()
	sky.light_color = Color(1.0, 0.96, 0.9)
	sky.light_energy = 0.55
	sky.rotation_degrees = Vector3(-82, 25, 0)
	sky.shadow_enabled = true
	sky.directional_shadow_max_distance = 55.0
	sky.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sky)
	_show()

# ------------------------------------------------------------------ colours
func _paint() -> void:
	_mat = {
		"dado": Build.mat(look["dado"], 0.24, 0.0, 0.0, "bricks"),
		"wall": Build.mat(look["wall"], 0.34, 0.0, 0.0, "bricks"),
		"low": Build.mat((look["dado"] as Color).lerp(Color(0.1, 0.1, 0.12), 0.7), 0.8, 0.0, 0.0, "bricks"),
		"roof": Build.mat((look["wall"] as Color).darkened(0.12), 0.5, 0.0, 0.0, "bricks"),
		"floor": Build.mat(look["floor"], 0.42, 0.0, 0.0, "slabs"),
		"tile": _glaze((look["floor"] as Color).lerp(look["wall"], 0.55)),
		"tile2": _glaze((look["floor"] as Color).lerp(look["dado"], 0.28)),
		"tile3": _glaze((look["dado"] as Color).lightened(0.04)),
		"grout": Build.mat((look["floor"] as Color).darkened(0.62), 0.9, 0.0, 0.0, "concrete"),
		"brass": Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85),
		"iron": Build.mat(Color(0.22, 0.23, 0.26), 0.5, 0.65),
		"cream": Build.mat((look["wall"] as Color).lightened(0.15), 0.4, 0.0, 0.0, "plaster"),
		"glass": _glass(),
	}

static func _glaze(c: Color) -> Material:
	return Surf.make("enamel", c, 0.3, 0.0, {"model": true})

static func _glass() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.75, 0.92, 1.0, 0.16)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.05
	g.metallic_specular = 0.9
	g.rim_enabled = true
	g.rim = 0.8
	return g

func _skin(id: String) -> Dictionary:
	match id:
		"wall":
			return {"enamel_cream": (look["wall"] as Color).lightened(0.12), "enamel_blue": look["dado"], "glow_warm": look["light"]}
	return {"enamel_blue": (look["dado"] as Color).lightened(0.06), "glow_warm": look["light"]}

## Damage as a share of what Jax can take, so that the machines matter as much on the last world as on the first.
static func hurt(share: float) -> float:
	return Game.max_health * share / (1.0 + 0.12 * Game.world_tier())

# ------------------------------------------------------------------ the shell of a hall
func _begin(kind: String, length: float, rise := 0.0, side := 0) -> Dictionary:
	var n := Node3D.new()
	n.name = "Hall%d_%s" % [rooms.size(), kind]
	add_child(n)
	n.position = _at
	n.rotation.y = _yaw
	var r := {"node": n, "kind": kind, "len": length, "rise": rise, "side": side, "yaw": _yaw, "locked": false, "door": null,
		"index": rooms.size(), "seen": false, "done": false}
	r["spot"] = n.to_global(Vector3(0, 0.3, 2.4 if not rooms.is_empty() else 4.2))
	rooms.append(r)
	_shell(r)
	if side != 9:
		var out := Vector3(side * (W + 0.7), rise, length - DOOR) if side != 0 else Vector3(0, rise, length + 0.7)
		var turn := _yaw + side * PI * 0.5
		_portal(r, n.transform * out, turn)
		_at = n.transform * (out + (Vector3(side * 0.7, 0, 0) if side != 0 else Vector3(0, 0, 0.7)))
		_yaw = turn
	return r

func _shell(r: Dictionary) -> void:
	var n: Node3D = r["node"]
	var length: float = r["len"]
	var rise: float = r["rise"]
	var top := H + rise
	var body := StaticBody3D.new()
	n.add_child(body)
	for sx in [-1, 1]:
		var x: float = sx * (W + 0.35)
		if r["side"] == sx:
			_wall(n, body, Vector2(x, -0.7), Vector2(x, length - DOOR - 4.0), PIT, top)
			_wall(n, body, Vector2(x, length - DOOR - 4.0), Vector2(x, length - DOOR + 4.0), PIT, rise)
			_wall(n, body, Vector2(x, length - DOOR + 4.0), Vector2(x, length + 0.7), PIT, top)
		else:
			_wall(n, body, Vector2(x, -0.7), Vector2(x, length + 0.7), PIT, top)
	var first: bool = r["index"] == 0
	if first:
		_wall(n, body, Vector2(-W, -0.35), Vector2(W, -0.35), PIT, top)
	else:
		_wall(n, body, Vector2(-W, -0.35), Vector2(-4.0, -0.35), PIT, top)
		_wall(n, body, Vector2(4.0, -0.35), Vector2(W, -0.35), PIT, top)
		_wall(n, body, Vector2(-4.0, -0.35), Vector2(4.0, -0.35), PIT, 0.0)
		if top > 8.1:
			_wall(n, body, Vector2(-4.0, -0.35), Vector2(4.0, -0.35), 8.0, top)
	if r["side"] == 0:
		_wall(n, body, Vector2(-W, length + 0.35), Vector2(-4.0, length + 0.35), PIT, top)
		_wall(n, body, Vector2(4.0, length + 0.35), Vector2(W, length + 0.35), PIT, top)
		_wall(n, body, Vector2(-4.0, length + 0.35), Vector2(4.0, length + 0.35), PIT, rise)
	else:
		_wall(n, body, Vector2(-W, length + 0.35), Vector2(W, length + 0.35), PIT, top)
	# The roof
	var roof := MeshInstance3D.new()
	roof.mesh = _barrel(length)
	roof.material_override = _mat["roof"]
	roof.position.y = top
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(roof)
	Build.collider_box(body, Vector3(W * 2.0 + 1.4, 1.0, length + 1.4), Vector3(0, top + ROOF + 0.4, length * 0.5))
	for sx in [-1, 1]:
		Build.box(n, Vector3(0.5, 0.45, length), _mat["cream"], Vector3(sx * (W - 0.15), top - 0.1, length * 0.5))
	# What is down there
	_pit(r)

func _wall(n: Node3D, body: StaticBody3D, a: Vector2, b: Vector2, y0: float, y1: float) -> void:
	var d := b - a
	if d.length() < 0.05 or y1 - y0 < 0.05:
		return
	var m := (a + b) * 0.5
	var along_z := absf(d.y) > absf(d.x)
	for part in [[PIT, 0.0, "low"], [0.0, 2.6, "dado"], [2.6, 40.0, "wall"]]:
		var lo := maxf(y0, part[0])
		var hi := minf(y1, part[1])
		if hi - lo < 0.05:
			continue
		var size := Vector3(0.7, hi - lo, d.length()) if along_z else Vector3(d.length(), hi - lo, 0.7)
		var w := Build.box(n, size, _mat[part[2]], Vector3(m.x, (lo + hi) * 0.5, m.y))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if y0 < 2.5 and y1 > 2.7:
		var strip := Build.box(n, Vector3(0.86, 0.16, d.length() + 0.03) if along_z else Vector3(d.length() + 0.03, 0.16, 0.86),
			_mat["brass"], Vector3(m.x, 2.6, m.y))
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(body, Vector3(0.7, y1 - y0, d.length()) if along_z else Vector3(d.length(), y1 - y0, 0.7), Vector3(m.x, (y0 + y1) * 0.5, m.y))

## The inside of the vaulted roof, and the half-moons of wall at its two ends.
static func _barrel(length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var a := W + 0.1
	for i in n:
		var t0 := PI * i / n
		var t1 := PI * (i + 1) / n
		var p0 := Vector3(cos(t0) * a, sin(t0) * ROOF, -0.4)
		var p1 := Vector3(cos(t1) * a, sin(t1) * ROOF, -0.4)
		var q0 := p0 + Vector3(0, 0, length + 0.8)
		var q1 := p1 + Vector3(0, 0, length + 0.8)
		var n0 := -Vector3(cos(t0) / a, sin(t0) / ROOF, 0).normalized()
		var n1 := -Vector3(cos(t1) / a, sin(t1) / ROOF, 0).normalized()
		for v in [[p0, n0], [q1, n1], [q0, n0], [p0, n0], [p1, n1], [q1, n1]]:
			st.set_normal(v[1])
			st.add_vertex(v[0])
		for v in [[p1, 1.0], [p0, 1.0], [Vector3(0, 0, -0.4), 1.0]]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(v[0])
		for v in [[q0, 1.0], [q1, 1.0], [Vector3(0, 0, length + 0.4), 1.0]]:
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(v[0])
	return st.commit()

## What lies under the walkways: water, fire, ice, sand, or the belts of the next floor down.
func _pit(r: Dictionary) -> void:
	var n: Node3D = r["node"]
	var length: float = r["len"]
	var what: String = look["pit"]
	var y := PIT + 0.6
	var m: Material
	match what:
		"lava":
			m = Ashlands.m_lava()
		"water":
			m = _water(look["pit_tint"])
		"works":
			m = Build.mat(Color(0.12, 0.12, 0.14), 0.7, 0.3, 0.0, "deck")
		_:
			m = Build.mat(look["pit_tint"], 0.9, 0.0, 0.0, what)
	var bed := Build.box(n, Vector3(W * 2.0, 0.4, length), m, Vector3(0, y, length * 0.5))
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in int(length / 15.0) + 1:
		Build.light(n, Vector3(0, PIT + 5.0, 5.0 + k * 15.0), look["pit_light"], look.get("pit_power", 3.0), 16.0)
	if what in ["works", "water", "lava"]:
		# The floor below is still at it: parcels going by on belts of their own
		for s in [-1, 1]:
			var x: float = s * 4.2
			Build.box(n, Vector3(2.2, 0.3, length), _belt_skin(3.0 * s), Vector3(x, PIT + 2.4, length * 0.5))
			for k in 4:
				var p := Models.place(n, "parcel_stack" if k % 2 == 0 else "props/prop_crate", Vector3(x, PIT + 2.55, 0),
					rng.randf() * 360.0, 0.5 if k % 2 == 0 else 0.9)
				_runs.append([p, Vector3(x, PIT + 2.55, 0.0 if s > 0 else length), Vector3(x, PIT + 2.55, length if s > 0 else 0.0), 3.0,
					float(k) / 4.0, r["index"]])

func _water(tint: Color) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint.r, tint.g, tint.b, 1.0)
	m.roughness = 0.08
	m.metallic_specular = 0.8
	m.emission_enabled = true
	m.emission = tint * 0.5
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	var f := FastNoiseLite.new()
	f.frequency = 0.02
	nt.noise = f
	m.normal_enabled = true
	m.normal_texture = nt
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.12
	return m

func _belt_skin(speed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/belt.gdshader")
	m.set_shader_parameter("speed", speed)
	return m

# ------------------------------------------------------------------ doors
func _portal(r: Dictionary, at: Vector3, yaw: float) -> void:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = at
	b.rotation.y = yaw
	var m := Models.place(b, "undermail/portal", Vector3.ZERO, 0.0, 1.0, _skin("wall"))
	for s in [-1.0, 1.0]:
		Build.collider_box(b, Vector3(1.9, 8.0, 1.6), Vector3(3.05 * s, 4.0, 0))
	Build.collider_box(b, Vector3(4.4, 2.9, 1.6), Vector3(0, 6.75, 0))
	Build.collider_box(b, Vector3(4.4, 0.8, 2.0), Vector3(0, -0.4, 0))
	Build.box(b, Vector3(4.4, 0.5, 2.0), _mat["floor"], Vector3(0, -0.24, 0))
	var shut := Build.collider_box(b, Vector3(4.2, 5.3, 0.5), Vector3(0, 2.65, 0))
	var lamp := Build.sphere(b, 0.2, Build.glow(Color(1.0, 0.25, 0.15), 3.0), Vector3(0, 5.75, -0.98))
	r["door"] = {"node": b, "left": Models.part(m, "left"), "right": Models.part(m, "right"), "shut": shut, "lamp": lamp, "open": false}
	_floor_at(b, -2.2, 2.2, -1.0, 1.0, 0.0)

func open_door(r: Dictionary) -> void:
	var d: Dictionary = r["door"]
	if d == null or d["open"]:
		return
	d["open"] = true
	(d["shut"] as CollisionShape3D).set_deferred("disabled", true)
	(d["lamp"] as MeshInstance3D).material_override = Build.glow(Color(0.3, 1.0, 0.5), 3.0)
	for s in [["left", -1.9], ["right", 1.9]]:
		var leaf: Node3D = d[s[0]]
		var tw := leaf.create_tween()
		tw.tween_property(leaf, "position:x", leaf.position.x + s[1], 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	Sfx.play_at("mach_door_hydraulic", (d["node"] as Node3D).global_position + Vector3.UP * 2.0, 0.0)

func finish(r: Dictionary) -> void:
	if r["done"]:
		return
	r["done"] = true
	r["locked"] = false
	open_door(r)
	hall_done.emit(int(r["index"]))

# ------------------------------------------------------------------ floors
func _floor_at(n: Node3D, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	var a := n.to_global(Vector3(x0, y, z0)) if n.is_inside_tree() else Vector3.ZERO
	var b := n.to_global(Vector3(x1, y, z1)) if n.is_inside_tree() else Vector3.ZERO
	floors.append([Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z))), a.y])

## Solid floor with a brass lip. `skirt`: how far down its sides go.
func _slab(r: Dictionary, x0: float, x1: float, z0: float, z1: float, y := 0.0, skirt := 0.7) -> StaticBody3D:
	var b := StaticBody3D.new()
	(r["node"] as Node3D).add_child(b)
	var size := Vector3(x1 - x0, skirt, z1 - z0)
	b.position = Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	Build.box(b, size, _mat["floor"], Vector3(0, -skirt * 0.5, 0))
	Build.box(b, Vector3(size.x + 0.14, 0.16, size.z + 0.14), _mat["brass"], Vector3(0, -0.13, 0))
	Build.collider_box(b, size, Vector3(0, -skirt * 0.5, 0))
	if minf(size.x, size.z) > 2.6:
		var tiles := DeckFloor.lay(1.0)
		tiles.glazed(Vector2(size.x, size.z) * 0.5, int(r["index"]) % 3, _mat["tile"], _mat["tile2"], _mat["tile3"], _mat["grout"],
			0.92 if minf(size.x, size.z) > 6.0 else 0.62)
		tiles.done(b, Vector3.ZERO)
	_floor_at(r["node"], x0, x1, z0, z1, y)
	return b

func _post(r: Dictionary, x: float, z: float, y: float) -> void:
	Build.cyl(r["node"], 0.42, y - PIT, _mat["iron"], Vector3(x, (y + PIT) * 0.5, z), Vector3.ZERO, -1.0, 12)
	Build.cyl(r["node"], 0.6, 0.3, _mat["brass"], Vector3(x, y - 0.3, z), Vector3.ZERO, -1.0, 12)

## How high the floor is, for the robots: the highest one there, or the bottom of the pit.
func height(x: float, z: float) -> float:
	var best := position.y + PIT
	var p := Vector2(x, z)
	for f in floors:
		if (f[0] as Rect2).grow(0.05).has_point(p):
			best = maxf(best, f[1])
	return best

func _bell(r: Dictionary, at: Vector3, act: Callable, opts := {}) -> Dictionary:
	var n: Node3D = r["node"]
	var post := StaticBody3D.new()
	n.add_child(post)
	post.position = at
	Build.cyl(post, 0.75, 0.7, _mat["iron"], Vector3(0, 0.35, 0), Vector3.ZERO, 0.62, 16)
	Build.cyl(post, 0.8, 0.12, _mat["brass"], Vector3(0, 0.72, 0), Vector3.ZERO, -1.0, 20)
	Build.collider_cyl(post, 0.72, 0.75, Vector3(0, 0.37, 0))
	var bell := Models.place(post, "undermail/desk_bell", Vector3(0, 0.76, 0), 0.0, 0.85)
	var glow := Build.light(post, Vector3(0, 2.0, 0), opts.get("color", Color(1.0, 0.35, 0.2)), 1.2, 5.0)
	var k := Knock.make(post, post.global_position + Vector3(0, 1.3, 0), 0.95, func():
		Sfx.play_at("crystal_ring", post.global_position + Vector3.UP, 2.0, opts.get("pitch", 1.0))
		var tw := bell.create_tween()
		tw.tween_property(bell, "scale", Vector3(0.95, 0.68, 0.95), 0.05)
		tw.tween_property(bell, "scale", Vector3.ONE * 0.85, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		FX.ring(post.global_position + Vector3.UP * 1.2, Color(1.0, 0.85, 0.5), 2.6, 0.35)
		act.call(), {"once": opts.get("once", true)})
	return {"node": post, "knock": k, "light": glow}

# ------------------------------------------------------------------ dressing a hall
func _furnish(r: Dictionary) -> void:
	var n: Node3D = r["node"]
	var length: float = r["len"]
	var rise: float = r["rise"]
	var columns := []
	var ribs := []
	var k := 0
	var z := 3.0
	while z < length - 0.8:
		ribs.append(Transform3D(Basis.IDENTITY, Vector3(0, H + rise, z)))
		for sx in [-1, 1]:
			if r["side"] == sx and absf(z - (length - DOOR)) < 4.7:
				continue
			var turn := Basis(Vector3.UP, -PI * 0.5 * sx)
			columns.append(Transform3D(turn, Vector3(sx * W, 0, z)))
			if rise > 0.5:
				columns.append(Transform3D(turn, Vector3(sx * W, rise, z)))
			if k % 2 == (0 if sx > 0 else 1):
				Build.light(n, Vector3(sx * (W - 1.6), 5.9 + (rise * 0.5 if rise > 0.5 else 0.0), z),
					(look["light"] as Color).lerp(Color.WHITE, 0.45), look.get("power", 2.2), 13.5 + rise * 0.4)
		z += 6.0
		k += 1
	Models.many(n, "undermail/pilaster", columns, _skin("wall"), {"shadow": false})
	Models.many(n, "undermail/rib", ribs, _skin("wall"), {"shadow": false})
	# Glass tubes along the top of the walls, with the post still going through them
	for sx in [-1, 1]:
		var y := H + rise - 0.75
		var x: float = sx * (W - 0.95)
		var tube := Build.cyl(n, 0.36, length, _mat["glass"], Vector3(x, y, length * 0.5), Vector3(90, 0, 0), -1.0, 14)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rings := []
		for q in int(length / 3.0) + 1:
			rings.append(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, q * 3.0)))
		_rings(n, rings)
		for q in 2:
			var c := Node3D.new()
			n.add_child(c)
			Build.capsule(c, 0.24, 0.9, Build.mat(Color(0.78, 0.2, 0.16), 0.35, 0.2), Vector3.ZERO, Vector3(90, 0, 0))
			Build.cyl(c, 0.27, 0.12, _mat["brass"], Vector3(0, 0, 0.3), Vector3(90, 0, 0), -1.0, 12)
			Build.cyl(c, 0.27, 0.12, _mat["brass"], Vector3(0, 0, -0.3), Vector3(90, 0, 0), -1.0, 12)
			_runs.append([c, Vector3(x, y, 0.0 if sx > 0 else length), Vector3(x, y, length if sx > 0 else 0.0), 17.0, q * 0.5 + rng.randf() * 0.2, r["index"]])
	_bays(r)
	_far_wall(r)
	_growth(r)

func _rings(n: Node3D, at: Array) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.34
	t.outer_radius = 0.46
	t.rings = 14
	t.ring_segments = 6
	t.material = _mat["brass"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = t
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)

const POSTERS := ["RAIN OR\nMETEORS,\nIT ARRIVES", "HAVE YOU\nSTAMPED\nIT?", "THIS WAY UP\nMEANS\nTHIS WAY UP",
	"A LETTER\nIS A PERSON\nWAITING", "MIND YOUR\nTAIL ON\nTHE BELTS", "FRAGILE\nIS NOT A\nCHALLENGE", "NO POST\nLEFT\nBEHIND",
	"LICK STAMPS\nNOT\nHAMMERS"]

## Between the columns: windows on to nothing in particular, posters, clocks and pipes.
func _bays(r: Dictionary) -> void:
	var n: Node3D = r["node"]
	var length: float = r["len"]
	var z := 6.0
	while z < length - 2.0:
		for sx in [-1, 1]:
			if r["side"] == sx and absf(z - (length - DOOR)) < 6.6:
				continue
			var face := Node3D.new()
			n.add_child(face)
			face.position = Vector3(sx * W, r["rise"] * (0.0 if z < length * 0.55 else 1.0), z)
			face.rotation.y = -PI * 0.5 * sx
			match rng.randi() % 4:
				0:
					Build.box(face, Vector3(2.5, 2.9, 0.12), _mat["brass"], Vector3(0, 4.6, 0.03))
					var pane := Build.box(face, Vector3(2.2, 2.6, 0.1), Build.glow((look["light"] as Color).lerp(Color.WHITE, 0.3), 0.9), Vector3(0, 4.6, 0.07))
					pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					for x in [-0.55, 0.0, 0.55]:
						Build.box(face, Vector3(0.08, 2.6, 0.08), _mat["iron"], Vector3(x, 4.6, 0.12))
					Build.box(face, Vector3(2.2, 0.08, 0.08), _mat["iron"], Vector3(0, 4.9, 0.12))
				1:
					Build.box(face, Vector3(1.9, 2.5, 0.08), _mat["brass"], Vector3(0, 4.5, 0.02))
					Build.box(face, Vector3(1.75, 2.35, 0.08), Build.mat([Color(0.8, 0.27, 0.2), Color(0.16, 0.36, 0.5),
						Color(0.87, 0.68, 0.3), Color(0.24, 0.42, 0.32)][rng.randi() % 4], 0.8), Vector3(0, 4.5, 0.05))
					Build.label(face, POSTERS[rng.randi() % POSTERS.size()], Vector3(0, 4.5, 0.12), Color(1.0, 0.95, 0.84), 40, false)
				2:
					Build.cyl(face, 0.95, 0.2, _mat["brass"], Vector3(0, 4.9, 0.05), Vector3(90, 0, 0), -1.0, 28)
					Build.cyl(face, 0.82, 0.2, Build.glow(Color(1.0, 0.95, 0.8), 0.8), Vector3(0, 4.9, 0.08), Vector3(90, 0, 0), -1.0, 28)
					for h in [[0.5, rng.randf() * 360.0], [0.32, rng.randf() * 360.0]]:
						var hand := Build.pivot(face, Vector3(0, 4.9, 0.22), Vector3(0, 0, h[1]))
						Build.box(hand, Vector3(0.07, h[0], 0.03), _mat["iron"], Vector3(0, h[0] * 0.5, 0))
				3:
					for x in [-0.7, 0.0, 0.7]:
						Build.cyl(face, 0.17, 5.0, Build.mat([Color(0.74, 0.44, 0.28), Color(0.3, 0.5, 0.42),
							Color(0.74, 0.44, 0.28)][int(x * 2.0 + 2.0) % 3], 0.4, 0.7), Vector3(x, 5.2, 0.24), Vector3.ZERO, -1.0, 10)
						Build.cyl(face, 0.25, 0.16, _mat["brass"], Vector3(x, 3.4 + absf(x), 0.24), Vector3.ZERO, -1.0, 12)
		z += 6.0

## A long flag with the winged letter's colours, hung against a wall. `at` is its top, `turn` the way it faces.
func _banner(n: Node3D, at: Vector3, turn: float, long := 4.2) -> void:
	var b := Node3D.new()
	n.add_child(b)
	b.position = at
	b.rotation.y = turn
	Build.cyl(b, 0.07, 2.1, _mat["brass"], Vector3(0, 0, 0.2), Vector3(0, 0, 90), -1.0, 10)
	for e in [-1.05, 1.05]:
		Build.sphere(b, 0.13, _mat["brass"], Vector3(e, 0, 0.2), Vector3.ONE, 10)
	var cloth := Build.mat(look.get("machine", Color(0.72, 0.18, 0.15)), 0.95, 0.0, 0.0, "cloth")
	Build.box(b, Vector3(1.7, long, 0.05), cloth, Vector3(0, -long * 0.5, 0.2))
	Build.box(b, Vector3(1.7, 0.12, 0.07), _mat["brass"], Vector3(0, -long + 0.2, 0.2))
	for e in [-0.72, 0.72]:
		Build.box(b, Vector3(0.07, long - 0.3, 0.06), Build.mat(Color(0.93, 0.78, 0.42), 0.8), Vector3(e, -long * 0.5, 0.21))
	Models.place(b, "undermail/gold_letter", Vector3(0, -long * 0.42, 0.27), 0.0, 1.25)

## The end of a hall is where the eye goes: something worth looking at on every one, and post left about on the landing.
func _far_wall(r: Dictionary) -> void:
	var kind: String = r["kind"]
	if kind == "office" or kind == "lobby":
		if kind == "lobby":
			for x in [-6.2, 6.2]:
				_banner(n_of(r), Vector3(x, 7.4, float(r["len"]) - 0.02), PI, 4.6)
		else:
			for x in [-2.6, 2.6]:
				_banner(n_of(r), Vector3(x, 9.8, float(r["len"]) - 0.02), PI, 4.0)
		return
	var n := n_of(r)
	var length: float = r["len"]
	var y: float = r["rise"]
	match int(r["index"]) % 3:
		1:
			# The station clock, with the time it all stopped on it
			Build.cyl(n, 2.3, 0.35, _mat["brass"], Vector3(0, y + 6.4, length - 0.1), Vector3(90, 0, 0), -1.0, 40)
			Build.cyl(n, 2.05, 0.35, Build.glow(Color(1.0, 0.94, 0.78), 0.9), Vector3(0, y + 6.4, length - 0.14), Vector3(90, 0, 0), -1.0, 40)
			for k in 12:
				var a := k * TAU / 12.0
				Build.box(n, Vector3(0.1, 0.36 if k % 3 == 0 else 0.2, 0.05), _mat["iron"],
					Vector3(sin(a) * 1.72, y + 6.4 + cos(a) * 1.72, length - 0.34), Vector3(0, 0, -rad_to_deg(a)))
			for h in [[1.0, 0.13, 125.0], [1.5, 0.08, 60.0]]:
				var hand := Build.pivot(n, Vector3(0, y + 6.4, length - 0.36), Vector3(0, 0, h[2]))
				Build.box(hand, Vector3(h[1], h[0], 0.05), _mat["iron"], Vector3(0, float(h[0]) * 0.42, 0))
			for x in [-4.6, 4.6]:
				_banner(n, Vector3(x, y + 7.2, length - 0.02), PI)
		2:
			var s := Structures.stand(n, "undermail/sorter", Vector3(0, y, length - 1.9), Vector3(9.2, 6.0, 3.0), 0.92, _skin(""), 180.0)
			Turning.on(Models.part(s, "wheel_a"), Vector3.BACK, 1.3)
			Turning.on(Models.part(s, "wheel_b"), Vector3.BACK, -1.8)
		0:
			for x in [-4.7, 0.0, 4.7]:
				Structures.stand(n, "undermail/pigeonholes", Vector3(x, y, length - 0.05), Vector3(4.4, 4.6, 1.6), 0.97, {}, 180.0)
			for x in [-2.4, 2.4]:
				_banner(n, Vector3(x, y + 9.2, length - 0.02), PI, 3.6)
	var off: float = -float(r["side"]) if r["side"] != 0 else 1.0
	for g in [["parcel_heap", 6.2, 8.4, 0.62, Vector3(2.0, 1.3, 2.0)], ["parcel_stack", 6.7, 5.4, 0.6, Vector3(1.6, 1.6, 1.2)],
			["props/prop_bench", 6.9, 2.7, 1.0, Vector3(0.9, 0.9, 1.9)]]:
		if int(r["index"]) % 3 != 1 and g[2] < 3.2:
			continue
		var id: String = "dress/parcel_heap" if g[0] == "parcel_heap" else g[0]
		Structures.stand(n, id, Vector3(off * float(g[1]), y, length - float(g[2])), g[4], g[3], {}, -90.0 * off)
	if kind == "fight":
		for z in [8.0, 14.0, 20.0]:
			for sx in [-1.0, 1.0]:
				_banner(n, Vector3(sx * W, 7.4, z - 2.0), -PI * 0.5 * sx, 3.4)
	elif kind == "arms" or kind == "chimes":
		for sx in [-1.0, 1.0]:
			_banner(n, Vector3(sx * W, 7.4, 1.4), -PI * 0.5 * sx, 3.4)

func n_of(r: Dictionary) -> Node3D:
	return r["node"]

## What the world above has let in.
func _growth(r: Dictionary) -> void:
	var n: Node3D = r["node"]
	var length: float = r["len"]
	var what: String = look.get("growth", "")
	if what == "":
		return
	for i in int(length / 3.0):
		var sx := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(1.0, length - 1.0)
		if r["side"] == int(sx) and absf(z - (length - DOOR)) < 5.4:
			continue
		var y: float = r["rise"] if z > length - 11.0 else 0.0
		match what:
			"green":
				Foliage.single(n, ["fern", "bush", "flower"][i % 3], Vector3(sx * (W - 0.7), y if (z < 5.5 or z > length - 11.0) else 2.6,
					z), [1.2, 0.5, 1.0][i % 3] * rng.randf_range(0.8, 1.3), rng.randf() * TAU)
				for q in 3:
					var l := rng.randf_range(1.2, 3.6)
					Build.cyl(n, 0.05, l, Build.mat(Color(0.24, 0.42, 0.18), 0.9, 0.0, 0.0, "moss"),
						Vector3(sx * (W - 0.45 - q * 0.25), H + r["rise"] - l * 0.5 + 0.1, z + q * 0.3), Vector3.ZERO, 0.015, 5)
			"ice":
				for q in 4:
					var l := rng.randf_range(0.5, 2.0)
					Build.cyl(n, 0.02, l, Build.mat(Color(0.75, 0.9, 1.0), 0.1, 0.0, 0.0, "ice"),
						Vector3(sx * (W - 0.4 - q * 0.35), H + r["rise"] - l * 0.5 + 0.1, z + q * 0.25), Vector3.ZERO, 0.16, 7)
			"sand":
				Build.sphere(n, 1.0, Build.mat(Color(0.88, 0.7, 0.46), 0.95, 0.0, 0.0, "sand"),
					Vector3(sx * (W + 0.1), y - 0.15 if (z < 5.5 or z > length - 11.0) else PIT + 0.6, z), Vector3(1.5, 0.75, 2.2), 14)
			"crystal":
				Models.place(n, "dress/crystals", Vector3(sx * (W - 0.6), y if (z < 5.5 or z > length - 11.0) else PIT + 0.7, z),
					rng.randf() * 360.0, rng.randf_range(0.6, 1.2) * (1.0 if (z < 5.5 or z > length - 11.0) else 2.2),
					{"glow_cool": look["pit_light"]})

# ------------------------------------------------------------------ the first and the last room
func _lobby(side: int) -> void:
	var r := _begin("lobby", 24.0, 0.0, side)
	var n: Node3D = r["node"]
	_slab(r, -W, W, 0, 24.0)
	var s := Structures.stand(n, "undermail/sorter", Vector3(0, 0, 21.6), Vector3(9.4, 6.0, 3.2), 1.0, _skin(""), 180.0)
	Turning.on(Models.part(s, "wheel_a"), Vector3.BACK, 1.6)
	Turning.on(Models.part(s, "wheel_b"), Vector3.BACK, -2.2)
	for x in [-5.0, 5.0]:
		if signf(x) != side:
			Structures.stand(n, "undermail/pigeonholes", Vector3(signf(x) * (W - 0.1), 0, 12.0), Vector3(1.6, 4.6, 4.6), 1.0, {}, -90.0 * signf(x))
	# The way back up: a stair in an arch, daylight coming down it
	var arch := Structures.stand(n, "undermail/portal", Vector3(0, 0, 0.1), Vector3(8.0, 8.0, 1.4), 1.0, _skin("wall"))
	Models.part(arch, "left").position.x -= 1.9
	Models.part(arch, "right").position.x += 1.9
	for k in 6:
		Build.box(n, Vector3(4.0, 0.3 + k * 0.3, 0.3), _mat["floor"], Vector3(0, 0.15 + k * 0.15, 0.75 - k * 0.22))
	var day := Build.box(n, Vector3(4.0, 5.2, 0.05), Build.glow(look.get("day", Color(1.0, 0.95, 0.8)), 1.4), Vector3(0, 2.7, -0.62))
	day.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(n, Vector3(0, 3.0, 2.2), look.get("day", Color(1.0, 0.95, 0.8)), 2.4, 10.0)
	Build.torus(n, 3.6, 3.9, _mat["brass"], Vector3(0, 0.0, 11.0))
	Build.torus(n, 2.2, 2.32, _mat["brass"], Vector3(0, 0.0, 11.0))
	Build.label(n, look["name"].to_upper(), Vector3(0, 9.0, 23.7), Color(1.0, 0.86, 0.5), 150, false).rotation_degrees.y = 180.0

func _office() -> void:
	var r := _begin("office", 22.0, 0.0, 9)
	var n: Node3D = r["node"]
	office = n
	_slab(r, -W, W, 0, 22.0)
	var c := Structures.stand(n, "undermail/counter", Vector3(0, 0, 13.0), Vector3(6.2, 1.2, 1.6), 1.0, {"glow_warm": look["light"]}, 180.0)
	c.get_child(0)
	clerk = Models.place(n, "undermail/clerk", Vector3(0, 0, 15.4), 180.0, 1.05)
	for x in [-5.2, 0.0, 5.2]:
		Structures.stand(n, "undermail/pigeonholes", Vector3(x, 0, 21.9), Vector3(4.5, 4.6, 1.6), 1.0, {}, 180.0)
	Build.cyl(n, 0.16, 0.5, _mat["brass"], Vector3(-1.7, 1.45, 12.95), Vector3.ZERO, 0.08, 12)
	letter = Models.place(n, "undermail/gold_letter", Vector3(-1.7, 2.15, 12.95), 180.0, 1.1)
	var halo := Build.light(n, Vector3(-1.7, 2.6, 12.1), Color(1.0, 0.82, 0.45), 2.0, 6.0)
	halo.name = "Halo"
	Build.box(n, Vector3(4.6, 0.03, 9.0), Build.mat(look["dado"], 0.95, 0.0, 0.0, "cloth"), Vector3(0, 0.02, 6.4))
	Build.box(n, Vector3(4.9, 0.02, 9.3), _mat["brass"], Vector3(0, 0.015, 6.4))
	# The big tube, for staff in a hurry
	for q in 5:
		Build.torus(n, 1.42, 1.62, _mat["brass"], Vector3(-5.6, 0.1 + q * 2.0, 17.0))
	var tube := Build.cyl(n, 1.45, 12.0, _mat["glass"], Vector3(-5.6, 6.0, 17.0), Vector3.ZERO, -1.0, 28)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.cyl(n, 1.4, 0.1, Build.glow(Color(0.5, 0.95, 1.0), 1.2), Vector3(-5.6, 0.06, 17.0), Vector3.ZERO, -1.0, 28)
	Build.light(n, Vector3(-5.6, 2.0, 15.0), Color(0.5, 0.95, 1.0), 1.6, 7.0)

# ------------------------------------------------------------------ while Jax is down here
func _parcels(_belt: Dictionary, _delta: float) -> void:
	pass

func _physics_process(delta: float) -> void:
	_t += delta
	if player == null:
		return
	var p := player.global_position
	for b in _belts:
		_parcels(b, delta)
	for r in rooms:
		var q: Vector3 = (r["node"] as Node3D).to_local(p)
		if absf(q.x) < W and q.z > 0.2 and q.z < float(r["len"]):
			if here != int(r["index"]):
				here = int(r["index"])
				_show()
			if q.z > 1.2 and player.is_on_floor():
				if here > reached:
					reached = here
				if not r["seen"]:
					r["seen"] = true
					if r.has("start"):
						(r["start"] as Callable).call()
			if not r["locked"] and r["door"] != null and not r["door"]["open"] and p.distance_to((r["door"]["node"] as Node3D).global_position) < 7.5:
				finish(r)
			break
	if not _falling and not player.dead and p.y < global_position.y + PIT + 4.4 and p.y > global_position.y - 90.0:
		_fall()

func _process(_delta: float) -> void:
	for u in _runs:
		var n: Node3D = u[0]
		if not n.is_visible_in_tree():
			continue
		var a: Vector3 = u[1]
		var b: Vector3 = u[2]
		n.position = a.lerp(b, fposmod(_t * float(u[3]) / a.distance_to(b) + float(u[4]), 1.0))
	if clerk and here >= rooms.size() - 2 and player:
		var h := Models.part(clerk, "head")
		var d := clerk.to_local(player.global_position)
		h.rotation.y = lerp_angle(h.rotation.y, clampf(atan2(d.x, d.z), -1.1, 1.1), 0.06)
		h.position.y = 1.9 + sin(_t * 2.1) * 0.015
		Models.part(clerk, "arm_r").rotation.x = -0.5 - 0.35 * maxf(0.0, sin(_t * 3.0))
		Models.part(clerk, "arm_l").rotation.x = -0.3 - 0.25 * maxf(0.0, sin(_t * 3.0 + 1.6))
	if letter and letter.visible:
		letter.rotation.y = PI + sin(_t * 1.1) * 0.5
		letter.position.y = 2.15 + sin(_t * 1.7) * 0.06

## Only the halls next door are drawn.
func _show() -> void:
	for r in rooms:
		(r["node"] as Node3D).visible = absi(int(r["index"]) - here) <= 1

func back_to() -> Dictionary:
	return rooms[here if here < reached else reached]

func _fall() -> void:
	_falling = true
	var r := back_to()
	if r["kind"] != "office" and r["kind"] != "lobby":
		Game.health = maxf(1.0, Game.health - Game.max_health * 0.07)
	FX.ring(Vector3(player.global_position.x, global_position.y + PIT + 1.2, player.global_position.z), look["pit_light"], 4.0, 0.4)
	Sfx.play("hurt", -6.0, 1.1)
	var hud: HUD = get_tree().current_scene.get("hud")
	hud.fade.color.a = 1.0
	player.recover_from_fall(r["spot"], r["yaw"])
	if r.has("again"):
		(r["again"] as Callable).call()
	Game.stats_changed.emit()
	await get_tree().create_timer(0.12).timeout
	hud.fade_to(0.0, 0.35)
	_falling = false
