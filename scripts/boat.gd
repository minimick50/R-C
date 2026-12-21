extends CharacterBody3D
## The player's sloop. Set the sail with W/S, steer the rudder with A/D,
## drop anchor with R. Speed depends on how the wind meets the sail.

const Toon = preload("res://scripts/toon.gd")

const MAX_SPEED := 19.0
const DECK_Y := 0.62
const SAIL_LEVELS := [0.0, 0.55, 1.0]

var main: Node
var heading := 0.0
var speed := 0.0
var occupied := false
var sail_level := 0
var sail_amount := 0.0
var rudder := 0.0
var anchored := true
var speed_mult := 1.0
var fill := 0.0
var cannon: Node3D

var visual: Node3D
var sail: Node3D
var sail_cloth: MeshInstance3D
var sail_stripe: MeshInstance3D
var flag: Node3D
var wheel: Node3D
var wake: CPUParticles3D
var spray: CPUParticles3D
var lantern_mat: ShaderMaterial
var lantern_light: OmniLight3D
var luff := 0.0
var holes: Array[Node3D] = []
var water := 0.0
var bailing := false
var patches: Array[Node3D] = []
const MAX_PATCHES := 8
var ironbound := false
var jib := false
var pump := false
var jib_node: Node3D
var deckhand: Node3D
var deckhand_arm: Node3D
var deckhand_work := 0.0
var deckhand_t := 0.0
var bilge: MeshInstance3D

const MAX_HOLES := 6


func _ready() -> void:
	collision_layer = 16
	collision_mask = 1 | 2
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.6, 1.2, 6.4)
	cs.shape = sh
	cs.position = Vector3(0, 0.6, -0.1)
	add_child(cs)
	_build_model()
	bilge = MeshInstance3D.new()
	var bm := PlaneMesh.new()
	bm.size = Vector2(2.1, 4.6)
	bilge.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.16, 0.38, 0.42, 0.8)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bilge.material_override = wm
	bilge.position = Vector3(0, DECK_Y, 0.2)
	bilge.visible = false
	visual.add_child(bilge)


# ------------------------------------------------------------------ model

func _half_width(z: float) -> float:
	# z runs from the bow (-3.4) to the transom (2.8).
	if z < -0.4:
		var k := clampf((z + 3.4) / 3.0, 0.0, 1.0)
		return 1.25 * sin(k * PI * 0.5)
	return lerpf(1.25, 0.98, clampf((z + 0.4) / 3.2, 0.0, 1.0))


func _sheer(z: float) -> float:
	return 0.95 + pow(clampf((-z - 0.6) / 2.8, 0.0, 1.0), 2.0) * 0.55 + pow(clampf((z - 1.2) / 1.6, 0.0, 1.0), 2.0) * 0.2


func _keel(z: float) -> float:
	var mid := -0.62
	if z < -1.0:
		return lerpf(mid, _sheer(z) - 0.2, pow(clampf((-z - 1.0) / 2.4, 0.0, 1.0), 1.6))
	return lerpf(mid, -0.3, clampf((z - 0.5) / 2.3, 0.0, 1.0))


func _hull_point(z: float, u: float, side: float, inset := 0.0) -> Vector3:
	var w := maxf(_half_width(z) - inset, 0.0)
	var top := _sheer(z)
	var bot := _keel(z)
	var a := u * PI * 0.5
	return Vector3(side * w * cos(a), top - (top - bot) * sin(a), z)


func _stations() -> Array:
	var zs: Array = []
	for i in 19:
		zs.append(lerpf(-3.4, 2.8, pow(i / 18.0, 0.85)))
	return zs


func _shell(u0: float, u1: float, rows: int, inset: float, inward: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs := _stations()
	for side in [-1.0, 1.0]:
		for i in zs.size() - 1:
			for r in rows:
				var ua := lerpf(u0, u1, float(r) / rows)
				var ub := lerpf(u0, u1, float(r + 1) / rows)
				var p00 := _hull_point(zs[i], ua, side, inset)
				var p01 := _hull_point(zs[i], ub, side, inset)
				var p10 := _hull_point(zs[i + 1], ua, side, inset)
				var p11 := _hull_point(zs[i + 1], ub, side, inset)
				var flip: bool = (side > 0.0) != inward
				if flip:
					st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
					st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
				else:
					st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p10)
					st.add_vertex(p00); st.add_vertex(p01); st.add_vertex(p11)
	st.generate_normals()
	return st.commit()


func _deck_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs := _stations()
	for i in zs.size() - 1:
		var wa := maxf(_half_width(zs[i]) - 0.08, 0.0)
		var wb := maxf(_half_width(zs[i + 1]) - 0.08, 0.0)
		var a0 := Vector3(-wa, DECK_Y - 0.02, zs[i])
		var a1 := Vector3(wa, DECK_Y - 0.02, zs[i])
		var b0 := Vector3(-wb, DECK_Y - 0.02, zs[i + 1])
		var b1 := Vector3(wb, DECK_Y - 0.02, zs[i + 1])
		st.add_vertex(a0); st.add_vertex(a1); st.add_vertex(b1)
		st.add_vertex(a0); st.add_vertex(b1); st.add_vertex(b0)
	st.generate_normals()
	return st.commit()


func _rim_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs := _stations()
	for side in [-1.0, 1.0]:
		for i in zs.size() - 1:
			var o0 := _hull_point(zs[i], 0.0, side, -0.03) + Vector3.UP * 0.06
			var o1 := _hull_point(zs[i + 1], 0.0, side, -0.03) + Vector3.UP * 0.06
			var n0 := _hull_point(zs[i], 0.0, side, 0.14) + Vector3.UP * 0.06
			var n1 := _hull_point(zs[i + 1], 0.0, side, 0.14) + Vector3.UP * 0.06
			if side > 0.0:
				st.add_vertex(n0); st.add_vertex(o0); st.add_vertex(o1)
				st.add_vertex(n0); st.add_vertex(o1); st.add_vertex(n1)
			else:
				st.add_vertex(n0); st.add_vertex(o1); st.add_vertex(o0)
				st.add_vertex(n0); st.add_vertex(n1); st.add_vertex(o1)
	st.generate_normals()
	return st.commit()


func _transom_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 2.8
	var centre := Vector3(0, (_sheer(z) + _keel(z)) * 0.5, z)
	var steps := 8
	for side in [-1.0, 1.0]:
		for k in steps:
			var a := _hull_point(z, float(k) / steps, side)
			var b := _hull_point(z, float(k + 1) / steps, side)
			if side > 0.0:
				st.add_vertex(centre); st.add_vertex(a); st.add_vertex(b)
			else:
				st.add_vertex(centre); st.add_vertex(b); st.add_vertex(a)
	var tl := _hull_point(z, 0.0, -1.0)
	var tr := _hull_point(z, 0.0, 1.0)
	st.add_vertex(centre); st.add_vertex(tr); st.add_vertex(tl)
	st.generate_normals()
	return st.commit()


func _sail_mesh(w: float, h: float, belly: float) -> ArrayMesh:
	# A square sail hanging from its yard, bellied forward (local -z).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 8
	var rows := 6
	var pts := []
	for r in rows + 1:
		var row := []
		for c in cols + 1:
			var u := float(c) / cols
			var v := float(r) / rows
			var bulge := sin(u * PI) * sin(v * PI * 0.85 + 0.15) * belly
			row.append(Vector3((u - 0.5) * w * (1.0 - v * 0.08), -v * h, -bulge))
		pts.append(row)
	for r in rows:
		for c in cols:
			st.add_vertex(pts[r][c]); st.add_vertex(pts[r][c + 1]); st.add_vertex(pts[r + 1][c + 1])
			st.add_vertex(pts[r][c]); st.add_vertex(pts[r + 1][c + 1]); st.add_vertex(pts[r + 1][c])
	st.generate_normals()
	return st.commit()


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_model() -> void:
	var hull_col := Color(0.24, 0.17, 0.13)
	var plank := Color(0.62, 0.47, 0.32)
	var trim := Color(0.72, 0.56, 0.32)
	var dark := Color(0.2, 0.14, 0.1)
	var paint := Color(0.16, 0.32, 0.36)
	visual = Node3D.new()
	add_child(visual)
	_add_mesh(visual, _shell(0.0, 1.0, 7, 0.0, false), Toon.mat(hull_col, false))
	_add_mesh(visual, _shell(0.2, 0.42, 2, -0.015, false), Toon.mat(paint, false))
	_add_mesh(visual, _shell(0.0, 0.3, 2, 0.1, true), Toon.mat(hull_col.lightened(0.15), false))
	_add_mesh(visual, _rim_mesh(), Toon.mat(trim, false))
	_add_mesh(visual, _deck_mesh(), Toon.mat(plank, false))
	_add_mesh(visual, _transom_mesh(), Toon.mat(hull_col.darkened(0.1), false))
	# Deck seams.
	for k in 5:
		var x := -0.8 + k * 0.4
		Toon.add(visual, Toon.box(Vector3(0.025, 0.01, 4.6)), plank.darkened(0.3), Vector3(x, DECK_Y, 0.2), Vector3.ZERO, Vector3.ONE, false)
	# Raised stern deck with the helm.
	Toon.add(visual, Toon.box(Vector3(1.9, 0.3, 1.5)), plank.darkened(0.08), Vector3(0, DECK_Y + 0.13, 2.05), Vector3.ZERO, Vector3.ONE, false)
	wheel = Node3D.new()
	wheel.position = Vector3(0, DECK_Y + 1.15, 1.55)
	visual.add_child(wheel)
	Toon.add(visual, Toon.box(Vector3(0.16, 0.9, 0.16)), dark, Vector3(0, DECK_Y + 0.7, 1.62), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(wheel, Toon.torus(0.38, 0.46, 18, 6), trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	for k in 8:
		var a := k * TAU / 8.0
		Toon.add(wheel, Toon.cyl(0.025, 0.025, 1.12, 5), dark, Vector3.ZERO, Vector3(0, 0, rad_to_deg(a)), Vector3.ONE, false)
	Toon.add(wheel, Toon.cyl(0.08, 0.08, 0.14, 8), trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	# Stern lantern.
	Toon.add(visual, Toon.cyl(0.03, 0.03, 0.9, 5), dark, Vector3(0, _sheer(2.8) + 0.45, 2.72), Vector3.ZERO, Vector3.ONE, false)
	var lantern := Toon.add(visual, Toon.box(Vector3(0.22, 0.3, 0.22)), Color(1.0, 0.8, 0.4), Vector3(0, _sheer(2.8) + 0.95, 2.72), Vector3.ZERO, Vector3.ONE, false)
	lantern_mat = Toon.mat_unique(Color(1.0, 0.8, 0.4), false)
	lantern.material_override = lantern_mat
	Toon.add(visual, Toon.cyl(0.0, 0.18, 0.14, 4), dark, Vector3(0, _sheer(2.8) + 1.17, 2.72), Vector3(0, 45, 0), Vector3.ONE, false)
	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Color(1.0, 0.72, 0.4)
	lantern_light.omni_range = 7.0
	lantern_light.light_energy = 0.0
	lantern_light.position = Vector3(0, _sheer(2.8) + 0.95, 2.6)
	visual.add_child(lantern_light)
	# Cargo.
	Toon.add(visual, Toon.model("barrel_body"), Color(0.5, 0.35, 0.22), Vector3(0.62, DECK_Y + 0.31, 0.6), Vector3.ZERO, Vector3(0.55, 0.62, 0.55), false)
	Toon.add(visual, Toon.model("barrel_hoops"), Color(0.3, 0.28, 0.28), Vector3(0.62, DECK_Y + 0.31, 0.6), Vector3.ZERO, Vector3(0.55, 0.62, 0.55), false)
	Toon.add(visual, Toon.cyl(0.27, 0.27, 0.06, 10), dark, Vector3(0.62, DECK_Y + 0.45, 0.6), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.box(Vector3(0.55, 0.45, 0.55)), Color(0.55, 0.42, 0.27), Vector3(-0.6, DECK_Y + 0.22, 0.75), Vector3(0, 12, 0), Vector3.ONE, false)
	Toon.add(visual, Toon.torus(0.2, 0.32, 12, 6), Color(0.75, 0.66, 0.48), Vector3(-0.55, DECK_Y + 0.05, -1.4), Vector3.ZERO, Vector3(1, 0.6, 1), false)
	# Bowsprit.
	Toon.add(visual, Toon.cyl(0.05, 0.08, 2.0, 6), dark, Vector3(0, _sheer(-3.4) - 0.05, -4.0), Vector3(-75, 0, 0), Vector3.ONE, false)
	# Mast, yard and sail.
	var mast_z := -0.5
	Toon.add(visual, Toon.cyl(0.08, 0.12, 6.6, 8), dark, Vector3(0, DECK_Y + 3.3, mast_z), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.cyl(0.24, 0.2, 0.2, 8), dark, Vector3(0, DECK_Y + 5.6, mast_z), Vector3.ZERO, Vector3.ONE, false)
	sail = Node3D.new()
	sail.position = Vector3(0, DECK_Y + 5.2, mast_z - 0.12)
	visual.add_child(sail)
	Toon.add(sail, Toon.cyl(0.06, 0.06, 4.2, 6), dark, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, false)
	var cloth_node := Node3D.new()
	cloth_node.name = "Cloth"
	sail.add_child(cloth_node)
	sail_cloth = _add_mesh(cloth_node, _sail_mesh(3.9, 3.9, 1.0), Toon.mat_double(Color(0.88, 0.83, 0.7)))
	sail_stripe = _add_mesh(cloth_node, _stripe_mesh(), Toon.mat_double(Color(0.6, 0.2, 0.16)))
	# Rigging lines from the masthead to bow and stern.
	_rope(Vector3(0, DECK_Y + 6.5, mast_z), Vector3(0, _sheer(-3.4) + 0.2, -4.8))
	_rope(Vector3(0, DECK_Y + 6.5, mast_z), Vector3(0.9, _sheer(2.4), 2.4))
	_rope(Vector3(0, DECK_Y + 6.5, mast_z), Vector3(-0.9, _sheer(2.4), 2.4))
	for side in [-1.0, 1.0]:
		_rope(Vector3(0, DECK_Y + 5.4, mast_z), Vector3(side * 1.2, _sheer(mast_z) + 0.05, mast_z + 0.4))
		_rope(Vector3(0, DECK_Y + 5.4, mast_z), Vector3(side * 1.15, _sheer(mast_z - 1.0) + 0.05, mast_z - 1.0))
	# Pennant on the masthead shows the wind.
	flag = Node3D.new()
	flag.position = Vector3(0, DECK_Y + 6.6, mast_z)
	visual.add_child(flag)
	var pennant := PrismMesh.new()
	pennant.size = Vector3(0.4, 1.3, 0.03)
	Toon.add(flag, pennant, Color(0.75, 0.2, 0.16), Vector3(0, 0, 0.65), Vector3(90, 0, 0), Vector3.ONE, false)
	# Bow swivel gun.
	cannon = Node3D.new()
	cannon.position = Vector3(0, _sheer(-2.6) + 0.05, -2.6)
	visual.add_child(cannon)
	Toon.add(cannon, Toon.cyl(0.07, 0.09, 0.35, 6), dark, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(cannon, Toon.cyl(0.11, 0.15, 0.95, 10), Color(0.22, 0.22, 0.24), Vector3(0, 0.32, -0.2), Vector3(-88, 0, 0), Vector3.ONE, false)
	Toon.add(cannon, Toon.torus(0.11, 0.17, 10, 4), Color(0.6, 0.48, 0.25), Vector3(0, 0.32, -0.66), Vector3(90, 0, 0), Vector3.ONE, false)

	wake = CPUParticles3D.new()
	wake.amount = 40
	wake.lifetime = 1.1
	wake.local_coords = false
	wake.emitting = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.5)
	qm.material = Toon.soft(Color(0.95, 0.97, 0.98, 0.4))
	wake.mesh = qm
	wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wake.emission_box_extents = Vector3(0.9, 0.0, 0.2)
	wake.direction = Vector3(0, 0.1, 1)
	wake.spread = 30.0
	wake.gravity = Vector3.ZERO
	wake.initial_velocity_min = 0.4
	wake.initial_velocity_max = 1.4
	wake.scale_amount_min = 0.6
	wake.scale_amount_max = 1.6
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(0.3, 1))
	c.add_point(Vector2(1, 0))
	wake.scale_amount_curve = c
	wake.position = Vector3(0, 0.1, 2.9)
	add_child(wake)
	spray = CPUParticles3D.new()
	spray.amount = 40
	spray.lifetime = 0.7
	spray.local_coords = false
	spray.emitting = false
	var sq := QuadMesh.new()
	sq.size = Vector2(0.3, 0.3)
	sq.material = Toon.soft(Color(0.95, 0.97, 0.97, 0.8))
	spray.mesh = sq
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.5, 0.1, 0.3)
	spray.direction = Vector3(0, 1, 0)
	spray.spread = 50.0
	spray.gravity = Vector3(0, -9.0, 0)
	spray.initial_velocity_min = 2.0
	spray.initial_velocity_max = 4.5
	spray.scale_amount_curve = c
	spray.position = Vector3(0, 0.3, -3.2)
	add_child(spray)


func _stripe_mesh() -> ArrayMesh:
	var full := _sail_mesh(3.9, 3.9, 1.0)
	var arr := full.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, verts.size(), 3):
		var cy := (verts[i].y + verts[i + 1].y + verts[i + 2].y) / 3.0
		if cy < -1.3 and cy > -2.0:
			for k in 3:
				st.add_vertex(verts[i + k] + Vector3(0, 0, -0.015))
	st.generate_normals()
	return st.commit()


func _rope(a: Vector3, b: Vector3) -> void:
	var len := a.distance_to(b)
	var mi := Toon.add(visual, Toon.cyl(0.012, 0.012, len, 4), Color(0.3, 0.25, 0.18), (a + b) * 0.5, Vector3.ZERO, Vector3.ONE, false)
	var dir := (b - a).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.001:
		mi.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))


# ------------------------------------------------------------------ sailing

func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))


func point_of_sail() -> float:
	## 1 = running before the wind, 0 = wind on the beam, -1 = straight into it.
	return forward().dot(main.wind_dir)


func sail_efficiency() -> float:
	var c := point_of_sail()
	if c < -0.2:
		return lerpf(0.1, 0.85, smoothstep(-0.82, -0.4, c))
	if c < 0.3:
		return lerpf(0.85, 1.0, smoothstep(-0.2, 0.1, c))
	return lerpf(1.0, 0.82, smoothstep(0.3, 1.0, c))


func wind_alignment() -> float:
	return sail_efficiency()


func set_sail_level(n: int) -> void:
	n = clampi(n, 0, SAIL_LEVELS.size() - 1)
	if n == sail_level:
		return
	sail_level = n
	if sail_level > 0 and anchored:
		anchored = false
	main.play_sfx("wind")


func toggle_anchor() -> void:
	anchored = not anchored
	if anchored:
		main.hud.show_message("Anchor dropped.", 1.5)
		main.play_sfx("splash")
	else:
		main.hud.show_message("Anchor weighed.", 1.5)
		main.play_sfx("clang")


func _physics_process(delta: float) -> void:
	var target := 0.0
	var steer := 0.0
	var wind_k: float = main.wind_strength if "wind_strength" in main else 1.0
	if occupied and main.state == "play":
		steer = Input.get_axis("move_right", "move_left")
		if Input.is_action_just_pressed("move_forward"):
			set_sail_level(sail_level + 1)
		if Input.is_action_just_pressed("move_back"):
			set_sail_level(sail_level - 1)
		if sail_level == 0 and Input.is_action_pressed("move_back") and not anchored:
			target = -2.0
	else:
		sail_level = 0
	sail_amount = move_toward(sail_amount, SAIL_LEVELS[sail_level], 0.9 * delta)
	if not anchored and sail_amount > 0.02:
		target = MAX_SPEED * sail_efficiency() * sail_amount * wind_k * speed_mult * (1.0 - water * 0.55) * (0.92 if main.cargo != null and main.cargo.active() and not main.deep_hold else 1.0) * (1.0 + 0.45 * main.squall_at(global_position))
	if holes.is_empty():
		water = maxf(water - (0.1 if pump else 0.05) * delta, 0.0)
	elif occupied:
		water = minf(water + leak_rate() * delta, 1.0)
	if bailing and occupied:
		water = maxf(water - 0.045 * delta, 0.0)
	visual.position.y = -water * 0.5
	if deckhand:
		deckhand_t += delta
		deckhand_work = move_toward(deckhand_work, 0.0, delta)
		var busy := deckhand_work > 0.0
		deckhand.position.y = DECK_Y + (absf(sin(deckhand_t * 9.0)) * 0.06 if busy else sin(deckhand_t * 1.6) * 0.015)
		deckhand.rotation.x = 0.45 if busy else 0.0
		deckhand_arm.rotation.x = (-1.6 + sin(deckhand_t * 14.0) * 0.9) if busy else -0.2
	bilge.visible = water > 0.3
	bilge.position.y = DECK_Y - 0.2 + (water - 0.3) * 0.5
	if anchored:
		speed = move_toward(speed, 0.0, 7.0 * delta)
	else:
		speed = move_toward(speed, target, (2.2 if absf(target) > absf(speed) else 1.6) * delta)
	if absf(steer) > 0.05:
		rudder = move_toward(rudder, steer, 2.2 * delta)
	else:
		rudder = move_toward(rudder, 0.0, 1.4 * delta)
	var turn := rudder * (0.32 + 0.75 * clampf(absf(speed) / 12.0, 0.0, 1.0)) * (1.35 if jib else 1.0)
	if anchored:
		turn *= 0.5
	heading += turn * delta * signf(speed + 0.01)

	rotation.y = heading
	var drift := Vector3.ZERO
	for wp in get_tree().get_nodes_in_group("whirlpools"):
		drift += wp.pull_on(global_position)
		if occupied:
			wp.check_bite(self)
	if drift.length() > 0.1:
		heading += drift.normalized().cross(forward()).y * -0.6 * delta
	velocity = forward() * speed + drift
	move_and_slide()
	if get_slide_collision_count() > 0:
		speed *= 0.6

	var x := global_position.x
	var z := global_position.z
	global_position.y = main.wave_height(x, z) - 0.25
	var f := forward()
	var r := f.cross(Vector3.UP)
	var pitch: float = (main.wave_height(x + f.x * 3.0, z + f.z * 3.0) - main.wave_height(x - f.x * 3.0, z - f.z * 3.0)) * 0.16
	var roll: float = (main.wave_height(x + r.x * 1.2, z + r.z * 1.2) - main.wave_height(x - r.x * 1.2, z - r.z * 1.2)) * 0.3
	# Heel away from a wind on the beam.
	var local_wind: Vector3 = global_transform.basis.inverse() * main.wind_dir
	var heel := -local_wind.x * fill * 0.14
	visual.rotation = Vector3(pitch + speed * 0.003, 0, lerp_angle(visual.rotation.z, -roll + heel, clampf(3.0 * delta, 0.0, 1.0)))

	# The yard swings square to the wind; the sail fills or luffs.
	var wind_ang := atan2(-local_wind.x, -local_wind.z)
	flag.rotation.y = lerp_angle(flag.rotation.y, wind_ang + PI, clampf(5.0 * delta, 0.0, 1.0))
	var yard := clampf(wind_ang, -1.05, 1.05)
	sail.rotation.y = lerp_angle(sail.rotation.y, yard * 0.9, clampf(1.5 * delta, 0.0, 1.0))
	var in_irons := point_of_sail() < -0.6
	fill = lerpf(fill, (0.15 if in_irons else sail_efficiency()) * sail_amount, clampf(2.5 * delta, 0.0, 1.0))
	luff += delta * (14.0 if in_irons else 3.0)
	var cloth: Node3D = sail.get_node("Cloth")
	var belly := 0.12 + fill * 0.85 + (sin(luff) * 0.12 if in_irons and sail_amount > 0.1 else 0.0)
	cloth.scale = Vector3(1.0, maxf(sail_amount, 0.06), belly)

	if wheel:
		wheel.rotation.z = lerp_angle(wheel.rotation.z, rudder * 2.4, clampf(6.0 * delta, 0.0, 1.0))
	var n: float = main.night if "night" in main else 0.0
	lantern_light.light_energy = n * 1.6
	lantern_mat.set_shader_parameter("emission_color", Color(1.0, 0.7, 0.35, n * 0.9))
	wake.emitting = absf(speed) > 3.0
	spray.emitting = speed > 11.0


# ------------------------------------------------------------------ hull damage

func punch_hole(shot_dir: Vector3) -> void:
	## A hit splinters a hole in the side it came from. Water starts pouring in.
	if holes.size() >= MAX_HOLES:
		water = minf(water + 0.06, 1.0)
		return
	var from_local: Vector3 = global_transform.basis.inverse() * -shot_dir
	var side := signf(from_local.x) if absf(from_local.x) > 0.1 else (1.0 if randf() < 0.5 else -1.0)
	var z := randf_range(-2.0, 2.0)
	var p := _hull_point(z, randf_range(0.3, 0.55), side, -0.04)
	var hole := Node3D.new()
	hole.position = p
	hole.rotation.y = -side * PI * 0.5
	visual.add_child(hole)
	Toon.add(hole, Toon.box(Vector3(0.5, 0.36, 0.06)), Color(0.05, 0.04, 0.04), Vector3.ZERO, Vector3(0, 0, randf_range(-20, 20)), Vector3.ONE, false)
	for k in 4:
		Toon.add(hole, Toon.box(Vector3(0.05, 0.22, 0.04)), Color(0.55, 0.42, 0.28), Vector3(randf_range(-0.26, 0.26), randf_range(-0.2, 0.2), 0.04), Vector3(0, 0, randf_range(-70, 70)), Vector3.ONE, false)
	var gush := CPUParticles3D.new()
	gush.amount = 14
	gush.lifetime = 0.5
	gush.direction = Vector3(0, 0.6, -1)
	gush.spread = 25.0
	gush.initial_velocity_min = 1.5
	gush.initial_velocity_max = 2.5
	gush.gravity = Vector3(0, -6, 0)
	var gq := QuadMesh.new()
	gq.size = Vector2(0.18, 0.18)
	gq.material = Toon.soft(Color(0.85, 0.95, 1.0, 0.8))
	gush.mesh = gq
	hole.add_child(gush)
	holes.append(hole)


func patch_hole() -> bool:
	if holes.is_empty():
		return false
	var h: Node3D = holes.pop_back()
	var patch := Node3D.new()
	patch.position = h.position
	patch.rotation = h.rotation
	visual.add_child(patch)
	Toon.add(patch, Toon.box(Vector3(0.62, 0.42, 0.05)), Color(0.66, 0.5, 0.32), Vector3(0, 0, 0.03), Vector3(0, 0, randf_range(-12, 12)), Vector3.ONE, false)
	for k in 4:
		Toon.add(patch, Toon.sphere(0.03, 4, 2), Color(0.3, 0.3, 0.32), Vector3(-0.25 + (k % 2) * 0.5, -0.15 + (k / 2) * 0.3, 0.07), Vector3.ZERO, Vector3.ONE, false)
	h.queue_free()
	patches.append(patch)
	if patches.size() > MAX_PATCHES:
		patches.pop_front().queue_free()
	return true


func leak_rate() -> float:
	return holes.size() * (0.0045 if ironbound else 0.009) * (0.75 if pump else 1.0)


func clear_damage() -> void:
	for h in holes:
		h.queue_free()
	holes.clear()
	for pt in patches:
		pt.queue_free()
	patches.clear()
	water = 0.0
	bailing = false


func recoil() -> void:
	var tw := create_tween()
	tw.tween_property(cannon, "position:z", -2.35, 0.05)
	tw.tween_property(cannon, "position:z", -2.6, 0.3)


func aim_cannon(yaw_world: float) -> void:
	cannon.rotation.y = clampf(wrapf(yaw_world - heading, -PI, PI), -1.3, 1.3)


func set_golden(on: bool) -> void:
	if not on:
		return
	sail_cloth.material_override = Toon.mat_double(Color(1.0, 0.86, 0.4), Color(1.0, 0.8, 0.3, 0.25))
	sail_stripe.material_override = Toon.mat_double(Color(0.95, 0.35, 0.25))


func set_jib(on: bool) -> void:
	jib = on
	if jib_node:
		jib_node.queue_free()
		jib_node = null
	if not on:
		return
	jib_node = Node3D.new()
	visual.add_child(jib_node)
	var top := Vector3(0, DECK_Y + 5.3, -0.62)
	var fore := Vector3(0, DECK_Y + 0.75, -3.05)
	var aft := Vector3(0, DECK_Y + 1.1, -0.85)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (fore - top).cross(aft - top).normalized()
	for v in [top, fore, aft]:
		st.set_normal(n)
		st.add_vertex(v + Vector3(0.05, 0, 0))
	_add_mesh(jib_node, st.commit(), Toon.mat_double(Color(0.9, 0.86, 0.74)))
	var line := top.distance_to(fore)
	var stay := Toon.add(jib_node, Toon.cyl(0.015, 0.015, line, 4), Color(0.25, 0.2, 0.15), (top + fore) * 0.5, Vector3.ZERO, Vector3.ONE, false)
	stay.look_at_from_position(stay.position, fore, Vector3.RIGHT)
	stay.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	Toon.add(jib_node, Toon.cyl(0.05, 0.06, 1.0, 6), Color(0.3, 0.22, 0.14), Vector3(0, DECK_Y + 0.7, -3.1), Vector3(-75, 0, 0), Vector3.ONE, false)


func set_deckhand(on: bool) -> void:
	if deckhand:
		deckhand.queue_free()
		deckhand = null
	if not on:
		return
	var coat := Color(0.62, 0.32, 0.18)
	var skin := Color(0.78, 0.56, 0.4)
	deckhand = Node3D.new()
	deckhand.position = Vector3(-0.62, DECK_Y, -1.2)
	deckhand.rotation.y = deg_to_rad(-70)
	visual.add_child(deckhand)
	var body := Node3D.new()
	deckhand.add_child(body)
	body.scale = Vector3.ONE * 0.75
	for side in [-1, 1]:
		Toon.add(body, Toon.box(Vector3(0.22, 0.5, 0.26)), Color(0.22, 0.2, 0.26), Vector3(0.15 * side, 0.25, 0))
	Toon.add(body, Toon.body(0.34, 0.4, 0.75, 12), coat, Vector3(0, 0.85, 0))
	Toon.add(body, Toon.box(Vector3(0.72, 0.08, 0.5)), Color(0.3, 0.2, 0.12), Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(body, Toon.capsule(0.1, 0.5), coat, Vector3(0.42, 0.95, 0), Vector3(0, 0, 14))
	deckhand_arm = Node3D.new()
	deckhand_arm.position = Vector3(-0.4, 1.15, 0)
	body.add_child(deckhand_arm)
	Toon.add(deckhand_arm, Toon.capsule(0.1, 0.5), coat, Vector3(0, -0.22, 0))
	Toon.add(deckhand_arm, Toon.cyl(0.03, 0.03, 0.4, 5), Color(0.4, 0.28, 0.16), Vector3(0, -0.5, -0.12), Vector3(90, 0, 0), Vector3.ONE, false)
	Toon.add(deckhand_arm, Toon.box(Vector3(0.1, 0.1, 0.2)), Color(0.35, 0.36, 0.4), Vector3(0, -0.5, -0.32), Vector3.ZERO, Vector3.ONE, false)
	var head := Node3D.new()
	head.position = Vector3(0, 1.5, 0)
	body.add_child(head)
	Toon.add(head, Toon.sphere(0.3, 14, 8), skin)
	Toon.add(head, Toon.sphere(0.31, 14, 8), Color(0.75, 0.15, 0.15), Vector3(0, 0.08, 0.02), Vector3.ZERO, Vector3(1.0, 0.75, 1.0))
	Toon.add(head, Toon.box(Vector3(0.08, 0.2, 0.06)), Color(0.75, 0.15, 0.15), Vector3(0.1, 0.0, 0.3), Vector3(20, 0, 0), Vector3.ONE, false)
	Toon.add(head, Toon.sphere(0.2, 10, 6), Color(0.45, 0.3, 0.2), Vector3(0, -0.18, -0.14), Vector3.ZERO, Vector3(1.1, 0.8, 0.7))
	Toon.add(head, Toon.sphere(0.07, 8, 4), skin.darkened(0.1), Vector3(0, 0.0, -0.3), Vector3.ZERO, Vector3.ONE, false)
	for side in [-1, 1]:
		Toon.add(head, Toon.sphere(0.04, 6, 3), Color(0.08, 0.06, 0.1), Vector3(0.11 * side, 0.06, -0.26), Vector3.ZERO, Vector3.ONE, false)


func set_sail(cloth: Color, stripe: Color) -> void:
	sail_cloth.material_override = Toon.mat_double(cloth)
	sail_stripe.material_override = Toon.mat_double(stripe)
