extends CharacterBody3D
## The player's sloop. Set the sail with W/S, steer the rudder with A/D,
## drop anchor with R. Speed depends on how the wind meets the sail.

const Toon = preload("res://scripts/toon.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")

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
var rudder_node: Node3D
var anchor_node: Node3D
var anchor_rode: MeshInstance3D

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
	WakeTrail.attach(main, self, 2.7, 0.85, _waterline())


func _waterline() -> PackedVector2Array:
	## The hull's outline where it meets the sea (right side, bow to stern).
	var out := PackedVector2Array()
	var yw := 0.25
	for i in 25:
		var z := lerpf(-3.4, 2.8, float(i) / 24.0)
		var top := _sheer(z)
		var bot := _keel(z)
		if bot >= yw:
			continue
		var sa := clampf((top - yw) / (top - bot), 0.0, 1.0)
		var w := _half_width(z) * cos(asin(sa))
		if out.is_empty():
			out.append(Vector2(0.0, z - 0.12))
		out.append(Vector2(w + 0.03, z))
	return out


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


func _sail_mesh(w: float, h: float, belly: float) -> ArrayMesh:
	# A square sail hanging from its yard, bellied forward (local -z).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 10
	var rows := 8
	var pts := []
	var uvs := []
	for r in rows + 1:
		var row := []
		var urow := []
		for c in cols + 1:
			var u := float(c) / cols
			var v := float(r) / rows
			var bulge := sin(u * PI) * sin(v * PI * 0.85 + 0.15) * belly
			var foot := sin(u * PI) * 0.18 * v * v
			row.append(Vector3((u - 0.5) * w * (1.0 - v * 0.08), -v * h - foot, -bulge))
			urow.append(Vector2(u, v))
		pts.append(row)
		uvs.append(urow)
	for r in rows:
		for c in cols:
			for q in [[r, c], [r, c + 1], [r + 1, c + 1], [r, c], [r + 1, c + 1], [r + 1, c]]:
				st.set_uv(uvs[q[0]][q[1]])
				st.add_vertex(pts[q[0]][q[1]])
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
	var hull_col := Color(0.36, 0.23, 0.15)
	var paint := Color(0.12, 0.4, 0.45)
	var cream := Color(0.9, 0.8, 0.58)
	var trim := Color(0.62, 0.43, 0.26)
	var plank := Color(0.6, 0.45, 0.3)
	var dark := Color(0.22, 0.15, 0.11)
	var iron := Color(0.2, 0.2, 0.23)
	var gold := Color(0.86, 0.66, 0.3)
	visual = Node3D.new()
	add_child(visual)
	Toon.part(visual, "skiff_hull", hull_col, Vector3.ZERO, 4)
	Toon.part(visual, "skiff_paint", paint)
	Toon.part(visual, "skiff_sheer", cream)
	Toon.part(visual, "skiff_inner", Color(0.5, 0.36, 0.24), Vector3.ZERO, 4, false)
	Toon.part(visual, "skiff_ribs", Color(0.4, 0.28, 0.18), Vector3.ZERO, 4, false)
	Toon.part(visual, "skiff_rail", trim, Vector3.ZERO, 4)
	Toon.part(visual, "skiff_keel", dark)
	Toon.part(visual, "skiff_transom", paint)
	Toon.part(visual, "skiff_moulding", gold, Vector3.ZERO, -1, false)
	Toon.part(visual, "skiff_deckbase", Color(0.16, 0.11, 0.08), Vector3.ZERO, -1, false)
	Toon.part(visual, "skiff_deck", plank, Vector3.ZERO, 4, false)
	Toon.part(visual, "skiff_qdeck", Color(0.42, 0.29, 0.19), Vector3.ZERO, 4)
	Toon.part(visual, "skiff_balusters", cream, Vector3.ZERO, -1, false)
	Toon.part(visual, "skiff_handrail", trim, Vector3.ZERO, 4)
	# Seabird figurehead under the bowsprit.
	Toon.part(visual, "figure_bird", Color(0.96, 0.95, 0.9))
	Toon.part(visual, "figure_beak", Color(0.96, 0.62, 0.2), Vector3.ZERO, -1, false)
	Toon.part(visual, "figure_tips", Color(0.28, 0.33, 0.42), Vector3.ZERO, -1, false)
	for side in [-1, 1]:
		Toon.add(visual, Toon.sphere(0.035, 8, 4), Toon.EYE, Vector3(0.105 * side, 1.38, -3.93), Vector3(0, -62 * side, 0), Vector3.ONE, false)
	# Rudder: swings with the helm.
	rudder_node = Node3D.new()
	rudder_node.position = Vector3(0, 0.5, 2.84)
	visual.add_child(rudder_node)
	Toon.part(rudder_node, "skiff_rudder", Color(0.3, 0.2, 0.13), Vector3.ZERO, 4)
	for y in [0.45, -0.05, -0.45]:
		Toon.add(rudder_node, Toon.box(Vector3(0.13, 0.07, 0.42)), Color(0.2, 0.2, 0.23), Vector3(0, y, 0.27), Vector3.ZERO, Vector3.ONE, false)
	# Helm on the raised stern deck.
	wheel = Node3D.new()
	wheel.position = Vector3(0, DECK_Y + 1.15, 1.55)
	visual.add_child(wheel)
	Toon.add(visual, Toon.cyl(0.07, 0.11, 0.85, 8), dark, Vector3(0, DECK_Y + 0.72, 1.62), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.cyl(0.14, 0.16, 0.08, 8), gold, Vector3(0, DECK_Y + 0.33, 1.62), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(wheel, Toon.torus(0.38, 0.46, 20, 6), trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	for k in 8:
		var a := k * TAU / 8.0
		Toon.add(wheel, Toon.cyl(0.025, 0.025, 1.0, 5), dark, Vector3.ZERO, Vector3(0, 0, rad_to_deg(a)), Vector3.ONE, false)
		Toon.add(wheel, Toon.capsule(0.035, 0.16), trim, Vector3(sin(a) * 0.56, cos(a) * 0.56, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, false)
	Toon.add(wheel, Toon.cyl(0.1, 0.1, 0.14, 10), gold, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	# Stern lantern on a curled iron arm.
	var ly := _sheer(2.8)
	Toon.add(visual, Toon.cyl(0.035, 0.045, 1.1, 6), iron, Vector3(0, ly + 0.55, 2.86), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.box(Vector3(0.05, 0.05, 0.42)), iron, Vector3(0, ly + 1.08, 3.05), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.torus(0.06, 0.1, 10, 4), iron, Vector3(0, ly + 1.0, 3.26), Vector3(0, 0, 90), Vector3.ONE, false)
	var lantern := Node3D.new()
	lantern.position = Vector3(0, ly + 0.7, 3.24)
	visual.add_child(lantern)
	Toon.part(lantern, "lantern_frame", iron, Vector3.ZERO, -1, false)
	var glass := Toon.part(lantern, "lantern_glass", Color(1.0, 0.82, 0.45), Vector3.ZERO, -1, false)
	lantern_mat = Toon.mat_unique(Color(1.0, 0.82, 0.45), false)
	glass.material_override = lantern_mat
	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Color(1.0, 0.72, 0.4)
	lantern_light.omni_range = 7.0
	lantern_light.light_energy = 0.0
	lantern_light.position = Vector3(0, ly + 0.7, 3.1)
	visual.add_child(lantern_light)
	# Cargo and gear on deck.
	Toon.add(visual, Toon.model("barrel_body"), Color(0.5, 0.35, 0.22), Vector3(0.62, DECK_Y + 0.31, 0.6), Vector3.ZERO, Vector3(0.55, 0.62, 0.55), false)
	Toon.add(visual, Toon.model("barrel_hoops"), Color(0.3, 0.28, 0.28), Vector3(0.62, DECK_Y + 0.31, 0.6), Vector3.ZERO, Vector3(0.55, 0.62, 0.55), false)
	Toon.add(visual, Toon.model("crate_frame"), Color(0.58, 0.42, 0.26), Vector3(-0.6, DECK_Y + 0.25, 0.75), Vector3(0, 12, 0), Vector3.ONE * 0.5, false)
	Toon.add(visual, Toon.model("crate_frame"), Color(0.62, 0.47, 0.3), Vector3(-0.62, DECK_Y + 0.67, 0.78), Vector3(0, -8, 0), Vector3.ONE * 0.34, false)
	Toon.add(visual, Toon.torus(0.16, 0.3, 14, 6), Color(0.8, 0.7, 0.5), Vector3(-0.5, DECK_Y + 0.04, -1.5), Vector3.ZERO, Vector3(1, 0.7, 1), false)
	Toon.add(visual, Toon.torus(0.12, 0.25, 14, 6), Color(0.8, 0.7, 0.5), Vector3(-0.5, DECK_Y + 0.1, -1.5), Vector3.ZERO, Vector3(1, 0.7, 1), false)
	Toon.add(visual, Toon.torus(0.12, 0.24, 14, 6), Color(0.8, 0.7, 0.5), Vector3(0.62, 0.9 + 0.04, 2.25), Vector3.ZERO, Vector3(1, 0.7, 1), false)
	for k in 2:
		var ox := -0.72 - k * 0.1
		Toon.add(visual, Toon.cyl(0.035, 0.035, 2.4, 6), trim.lightened(0.1), Vector3(ox, DECK_Y + 0.08 + k * 0.06, -0.3), Vector3(90, 0, 0), Vector3.ONE, false)
		Toon.add(visual, Toon.box(Vector3(0.05, 0.2, 0.6)), trim.lightened(0.1), Vector3(ox, DECK_Y + 0.08 + k * 0.06, -1.75), Vector3(0, 0, 90), Vector3.ONE, false)
	# Anchor on its cathead (it goes over the side when anchored).
	Toon.add(visual, Toon.box(Vector3(0.5, 0.1, 0.12)), dark, Vector3(_half_width(-2.0) + 0.05, _sheer(-2.0) + 0.04, -2.0), Vector3.ZERO, Vector3.ONE, false)
	anchor_node = Node3D.new()
	anchor_node.position = Vector3(_half_width(-2.0) + 0.16, _sheer(-2.0) - 0.42, -2.0)
	anchor_node.rotation_degrees = Vector3(0, 90, -12)
	anchor_node.scale = Vector3.ONE * 0.62
	visual.add_child(anchor_node)
	Toon.part(anchor_node, "anchor_iron", iron)
	Toon.part(anchor_node, "anchor_ring", iron, Vector3.ZERO, -1, false)
	anchor_rode = Toon.add(visual, Toon.cyl(0.025, 0.025, 3.2, 5), Color(0.55, 0.45, 0.3), Vector3(_half_width(-2.0) + 0.45, _sheer(-2.0) - 1.3, -2.3), Vector3(-12, 0, -16), Vector3.ONE, false)
	# Bowsprit.
	var sprit_a := Vector3(0, 1.62, -3.0)
	var sprit_b := Vector3(0, 2.1, -5.0)
	var sp := Toon.add(visual, Toon.cyl(0.05, 0.085, sprit_a.distance_to(sprit_b), 8), dark, (sprit_a + sprit_b) * 0.5, Vector3.ZERO, Vector3.ONE, false)
	sp.basis = Basis(Vector3.RIGHT, Vector3.UP.angle_to(sprit_a - sprit_b))
	Toon.add(visual, Toon.cyl(0.1, 0.1, 0.08, 8), gold, sprit_b.lerp(sprit_a, 0.04), Vector3(-76, 0, 0), Vector3.ONE, false)
	# Mast, crow's nest, yard and sail.
	var mast_z := -0.5
	Toon.add(visual, Toon.cyl(0.075, 0.13, 6.6, 10), dark, Vector3(0, DECK_Y + 3.3, mast_z), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.cyl(0.2, 0.22, 0.14, 10), trim, Vector3(0, DECK_Y + 0.06, mast_z), Vector3.ZERO, Vector3.ONE, false)
	for k in 3:
		Toon.add(visual, Toon.torus(0.09, 0.13, 12, 4), gold, Vector3(0, DECK_Y + 1.2 + k * 1.3, mast_z), Vector3.ZERO, Vector3.ONE, false)
	Toon.part(visual, "crows_nest", trim, Vector3(0, DECK_Y + 5.42, mast_z), 4)
	Toon.add(visual, Toon.cyl(0.47, 0.47, 0.1, 20), paint, Vector3(0, DECK_Y + 5.6, mast_z), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.sphere(0.1, 10, 5), gold, Vector3(0, DECK_Y + 6.62, mast_z), Vector3.ZERO, Vector3.ONE, false)
	sail = Node3D.new()
	sail.position = Vector3(0, DECK_Y + 5.2, mast_z - 0.12)
	visual.add_child(sail)
	Toon.add(sail, Toon.cyl(0.05, 0.075, 4.3, 8), dark, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, false)
	for side in [-1, 1]:
		Toon.add(sail, Toon.sphere(0.07, 8, 4), gold, Vector3(2.15 * side, 0, 0), Vector3.ZERO, Vector3.ONE, false)
	var cloth_node := Node3D.new()
	cloth_node.name = "Cloth"
	sail.add_child(cloth_node)
	sail_cloth = _add_mesh(cloth_node, _sail_mesh(3.9, 3.9, 1.0), Toon.mat_cloth(Color(0.92, 0.88, 0.76), Color(0.6, 0.2, 0.16)))
	# Standing rigging: stays to the bowsprit and stern, shrouds with ratlines.
	var head := Vector3(0, DECK_Y + 6.5, mast_z)
	_rope(head, sprit_b + Vector3(0, 0.05, 0))
	_rope(head, Vector3(0.9, _sheer(2.4) + 0.06, 2.4))
	_rope(head, Vector3(-0.9, _sheer(2.4) + 0.06, 2.4))
	var top := Vector3(0, DECK_Y + 5.35, mast_z)
	for side in [-1.0, 1.0]:
		var feet := [Vector3(side * (_half_width(mast_z + 0.45) + 0.06), _sheer(mast_z + 0.45) - 0.05, mast_z + 0.45), Vector3(side * (_half_width(mast_z - 0.5) + 0.06), _sheer(mast_z - 0.5) - 0.05, mast_z - 0.5)]
		for f in feet:
			_rope(top, f)
			Toon.add(visual, Toon.cyl(0.07, 0.07, 0.05, 8), dark, f + Vector3(0, 0.12, 0), Vector3(0, 0, 90 * side), Vector3.ONE, false)
		for k in 8:
			var t := 0.12 + k * 0.1
			_rope(feet[0].lerp(top, t), feet[1].lerp(top, t))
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
	Toon.add(cannon, Toon.cyl(0.06, 0.09, 0.3, 8), dark, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, false)
	Toon.part(cannon, "swivel_yoke", iron, Vector3(0, 0.36, 0), -1, false)
	Toon.part(cannon, "swivel_barrel", iron, Vector3(0, 0.36, -0.1))
	Toon.add(cannon, Toon.torus(0.11, 0.15, 12, 4), gold, Vector3(0, 0.36, -0.72), Vector3(90, 0, 0), Vector3.ONE, false)

	wake = CPUParticles3D.new()
	wake.amount = 18
	wake.lifetime = 0.9
	wake.local_coords = false
	wake.emitting = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.45, 0.45)
	qm.material = Toon.soft(Color(0.95, 0.97, 0.98, 0.3))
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
	spray.amount = 60
	spray.lifetime = 0.6
	spray.local_coords = false
	spray.emitting = false
	var sq := QuadMesh.new()
	sq.size = Vector2(0.12, 0.12)
	sq.material = Toon.soft(Color(0.95, 0.98, 1.0, 0.9))
	spray.mesh = sq
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.35, 0.05, 0.4)
	spray.direction = Vector3(0, 1, 0.3)
	spray.spread = 35.0
	spray.gravity = Vector3(0, -9.0, 0)
	spray.initial_velocity_min = 2.0
	spray.initial_velocity_max = 4.5
	spray.scale_amount_curve = c
	spray.position = Vector3(0, 0.3, -2.7)
	spray.scale_amount_min = 0.6
	spray.scale_amount_max = 1.8
	add_child(spray)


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

	rudder_node.rotation.y = lerp_angle(rudder_node.rotation.y, -rudder * 0.5, clampf(5.0 * delta, 0.0, 1.0))
	anchor_node.visible = not anchored
	anchor_rode.visible = anchored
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
	sail_cloth.material_override = Toon.mat_cloth(Color(1.0, 0.86, 0.4), Color(0.95, 0.35, 0.25), Color(1.0, 0.8, 0.3, 0.25))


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
	var fore := Vector3(0, 1.98, -4.5)
	var aft := Vector3(0, DECK_Y + 1.1, -0.85)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (fore - top).cross(aft - top).normalized()
	for v in [top, fore, aft]:
		st.set_normal(n)
		st.add_vertex(v + Vector3(0.05, 0, 0))
	_add_mesh(jib_node, st.commit(), Toon.mat_double(Color(0.92, 0.88, 0.76)))
	var line := top.distance_to(fore)
	var stay := Toon.add(jib_node, Toon.cyl(0.015, 0.015, line, 4), Color(0.25, 0.2, 0.15), (top + fore) * 0.5, Vector3.ZERO, Vector3.ONE, false)
	stay.look_at_from_position(stay.position, fore, Vector3.RIGHT)
	stay.rotate_object_local(Vector3.RIGHT, PI * 0.5)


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
	sail_cloth.material_override = Toon.mat_cloth(cloth, stripe)
