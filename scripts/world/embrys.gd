extends Node3D
## Embrys: a volcanic forge world at the end of Veil lane seven. Episode 5's hub and missions:
## the mining co-op of Cinder Rest, a lava river that has to be frozen over, Vance's starglass
## refinery with its prisoner cages, and Magmaw, the collared lava serpent of the caldera,
## plus two side jobs (starglass shards for Neeko and the Slagjaw bounty).

const QuestData := preload("res://scripts/quests.gd")

var player: Player
var pip: Pip
var hud: HUD
var dialogue: DialogueUI
var menus: GameMenus
var sun: DirectionalLight3D

var ship_root: Node3D
var npcs := {}
var markers := {}
var doors := {}
var triggers: Array = []      # [centre, radius, callable]
var vents: Array[ChargeNode] = []
var cages: Array = []         # dicts: root, door
var shards: Array[Node3D] = []
var barriers := {}
var magmaw: Magmaw
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _river_mat: ShaderMaterial
var _river_lights: Array[OmniLight3D] = []
var _embers: CPUParticles3D
var _gauge: MeshInstance3D
var _gauge_light: OmniLight3D
var _moon: Node3D
var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _burn_cd := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _area := ""
var _refinery_alive: Array = []
var _reinforcements: Array = []

func _ready() -> void:
	Game.in_menu = false
	Game.location = "embrys"
	Game.markers = markers
	Terrain.height_override = Ashlands.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("lane_seven"):
		Game.start_quest("lane_seven", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_lava()
	_build_scenery()
	_build_landing()
	_build_outpost()
	_build_river()
	_build_fields()
	_build_refinery()
	_build_ruins()
	_build_caldera()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Embrys built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("forge")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("embrys_intro"):
		_intro()
	else:
		hud.show_area("EMBRYS")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.14, 0.36)
	sky_mat.sky_horizon_color = Color(0.95, 0.5, 0.3)
	sky_mat.sky_curve = 0.2
	sky_mat.ground_bottom_color = Color(0.15, 0.1, 0.1)
	sky_mat.ground_horizon_color = Color(0.9, 0.45, 0.25)
	sky_mat.sun_angle_max = 20.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.ambient_light_color = Color(0.85, 0.5, 0.42)
	env.ambient_light_sky_contribution = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.5, 0.3, 0.32)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.25
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.78, 0.62)
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-38, -140, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	add_child(sun)

func _build_terrain() -> void:
	var res := Ashlands.RES
	var half := Ashlands.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Ashlands.height_at(-half + ix * step, -half + iz * step)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	for iz in n:
		for ix in n:
			var i := iz * n + ix
			var x := -half + ix * step
			var z := -half + iz * step
			var h := heights[i]
			verts[i] = Vector3(x, h, z)
			var hl := heights[iz * n + max(ix - 1, 0)]
			var hr := heights[iz * n + min(ix + 1, n - 1)]
			var hd := heights[max(iz - 1, 0) * n + ix]
			var hu := heights[min(iz + 1, n - 1) * n + ix]
			normals[i] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			colors[i] = Ashlands.ground_color(x, z, h, Ashlands.path_distance(Vector2(x, z)))
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	for iz in res:
		for ix in res:
			var a := iz * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			indices.append_array([a, b, c, b, d, c])
			faces.append_array([verts[a], verts[b], verts[c], verts[b], verts[d], verts[c]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	Surf.ground(mat, "embrys")
	GroundCover.add_to(self, "embrys", Ashlands.path_distance)
	var noise_tex := NoiseTexture2D.new()
	noise_tex.width = 256
	noise_tex.height = 256
	noise_tex.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03
	noise_tex.noise = fn
	mat.set_shader_parameter("detail_noise", noise_tex)
	mi.material_override = mat
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	for side in 4:
		var wall := StaticBody3D.new()
		add_child(wall)
		var p: Vector3 = [Vector3(0, 30, -192), Vector3(0, 30, 192), Vector3(-192, 30, 0), Vector3(192, 30, 0)][side]
		var s := Vector3(400, 120, 2) if side < 2 else Vector3(2, 120, 400)
		Build.collider_box(wall, s, p)

func _build_lava() -> void:
	# The river: a strip following the channel from cliff to cliff
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps := 120
	var w := Ashlands.RIVER_HALF + 3.0
	for i in steps + 1:
		var x := -200.0 + i * 400.0 / steps
		var z := Ashlands.river_z(x)
		verts.append(Vector3(x, Ashlands.LAVA_Y, z - w))
		verts.append(Vector3(x, Ashlands.LAVA_Y, z + w))
		uvs.append(Vector2(float(i) / steps, 0.0))
		uvs.append(Vector2(float(i) / steps, 1.0))
		if i < steps:
			var a := i * 2
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var river := MeshInstance3D.new()
	river.mesh = mesh
	_river_mat = Ashlands.m_lava()
	river.material_override = _river_mat
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)
	for i in 10:
		var x2 := -180.0 + i * 40.0
		_river_lights.append(Build.light(self, Vector3(x2, Ashlands.LAVA_Y + 3.0, Ashlands.river_z(x2)), Color(1.0, 0.45, 0.15), 2.5, 22.0))
	# The caldera lake
	var lake := Build.cyl(self, Ashlands.LAKE_R + 0.6, 0.1, Ashlands.m_lava(), Vector3(Ashlands.CALDERA.x, Ashlands.LAKE_Y, Ashlands.CALDERA.y), Vector3.ZERO, -1.0, 40)
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(lake.material_override as ShaderMaterial).set_shader_parameter("flow", Vector2(0.25, 0.15))
	Build.light(self, Vector3(Ashlands.CALDERA.x, Ashlands.LAKE_Y + 3.0, Ashlands.CALDERA.y), Color(1.0, 0.45, 0.15), 3.0, 26.0)

func _set_river_crust(on: bool) -> void:
	_river_mat.set_shader_parameter("crust", 1.0 if on else 0.0)
	for l in _river_lights:
		l.light_energy = 0.4 if on else 2.5

func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	# Distant volcanoes, one of them smoking
	for i in 18:
		var a := i * TAU / 18.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(260.0, 380.0)
		var hgt := rng.randf_range(50.0, 130.0)
		var rad := rng.randf_range(50.0, 90.0)
		var base := Vector3(sin(a) * r, -8.0, cos(a) * r)
		var m := Build.cyl(self, rad, hgt, Ashlands.m_basalt(), base + Vector3(0, hgt * 0.5, 0), Vector3.ZERO, rad * 0.18, 10)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 4 == 0:
			var cap := Build.cyl(self, rad * 0.17, 2.0, Build.glow(Color(1.0, 0.45, 0.12), 3.0), base + Vector3(0, hgt + 0.5, 0), Vector3.ZERO, rad * 0.12, 10)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A cracked, glowing moon in the sky
	_moon = Node3D.new()
	add_child(_moon)
	_moon.position = Vector3(380, 300, -560)
	var moon := Build.sphere(_moon, 70.0, Build.glow(Color(0.55, 0.45, 0.6), 0.4), Vector3.ZERO, Vector3.ONE, 28)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		var crack := Build.box(_moon, Vector3(3.0, 60.0, 3.0), Build.glow(Color(1.0, 0.5, 0.2), 1.5), Vector3(0, 0, 0), Vector3(rng.randf() * 180.0, rng.randf() * 180.0, rng.randf() * 180.0))
		crack.position = crack.basis * Vector3(0, 0, 66.0)
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Rising embers that follow the camera
	_embers = CPUParticles3D.new()
	_embers.amount = 180
	_embers.lifetime = 4.0
	_embers.preprocess = 4.0
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(28, 4, 28)
	_embers.direction = Vector3(0.2, 1, 0.1)
	_embers.spread = 25.0
	_embers.initial_velocity_min = 0.8
	_embers.initial_velocity_max = 2.2
	_embers.gravity = Vector3(0.3, 0.4, 0)
	_embers.scale_amount_min = 0.5
	_embers.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	_embers.mesh = q
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emat.albedo_color = Color(1.0, 0.6, 0.25)
	_embers.material_override = emat
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_embers)
	# Basalt boulders, columns and starglass crystals scattered over both shelves
	var rocks := []
	var rock_body := StaticBody3D.new()
	add_child(rock_body)
	for i in 120:
		var x := rng.randf_range(-185, 185)
		var z := rng.randf_range(-185, 185)
		if not _clear_ground(x, z, 4.0, 3.0):
			continue
		var s := rng.randf_range(0.7, 2.6)
		var p := Ashlands.point(x, z, -s * 0.3)
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.8, s)), p))
		if s > 1.4:
			var cs := CollisionShape3D.new()
			var sph := SphereShape3D.new()
			sph.radius = s * 0.75
			cs.shape = sph
			cs.position = p
			rock_body.add_child(cs)
	var rm := SphereMesh.new()
	rm.radius = 1.0
	rm.height = 2.0
	rm.radial_segments = 7
	rm.rings = 4
	Foliage.rocks(self, rocks, Color(0.34, 0.27, 0.29))
	var cols := []
	var col_body := StaticBody3D.new()
	add_child(col_body)
	for i in 70:
		var x2 := rng.randf_range(-180, 180)
		var z2 := rng.randf_range(-180, 180)
		if not _clear_ground(x2, z2, 6.0, 5.0):
			continue
		var base2 := Ashlands.point(x2, z2, -0.5)
		for k in rng.randi_range(3, 6):
			var hh := rng.randf_range(2.0, 7.0)
			var off := Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
			cols.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.7, hh, 0.7)), base2 + off + Vector3(0, hh * 0.5, 0)))
		var cs2 := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 2.0
		cyl.height = 6.0
		cs2.shape = cyl
		cs2.position = base2 + Vector3(0, 3.0, 0)
		col_body.add_child(cs2)
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 6
	Glacier.multimesh(self, cm, cols, Ashlands.m_basalt_light())
	for i in 40:
		var x3 := rng.randf_range(-180, 180)
		var z3 := rng.randf_range(-180, 180)
		if not _clear_ground(x3, z3, 3.0, 3.0):
			continue
		Ashlands.crystal_cluster(self, Ashlands.point(x3, z3, -0.2), rng.randf_range(0.6, 1.2), rng)

func _clear_ground(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	var p := Vector2(x, z)
	if Ashlands.in_zone(p, zone_margin) or Ashlands.path_distance(p) < path_margin:
		return false
	if Ashlands.river_distance(p) < Ashlands.RIVER_HALF + 6.0:
		return false
	for i in 3:
		if p.distance_to(Ashlands.vent_spot(i)) < 10.0:
			return false
	for s in Ashlands.SHARDS:
		if p.distance_to(s) < 6.0:
			return false
	return Ashlands.height_at(x, z) < 16.0

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

# ================================================================== places
func _build_landing() -> void:
	var lp := Ashlands.point(Ashlands.LANDING.x, Ashlands.LANDING.y)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	# The lane seven beacon: a Veil-builder obelisk with a slow pulse
	var bp := Ashlands.point(-92, 150)
	var beacon := StaticBody3D.new()
	add_child(beacon)
	beacon.global_position = bp
	Build.box(beacon, Vector3(2.4, 0.6, 2.4), Ashlands.m_basalt_light(), Vector3(0, 0.3, 0))
	Build.cyl(beacon, 0.8, 7.0, Ashlands.m_basalt(), Vector3(0, 4.0, 0), Vector3.ZERO, 0.2, 4)
	Build.box(beacon, Vector3(0.2, 5.0, 1.0), Build.glow(Color(0.4, 0.85, 1.0), 2.5), Vector3(0, 4.0, 0))
	Build.collider_box(beacon, Vector3(1.6, 7.5, 1.6), Vector3(0, 3.75, 0))
	Build.label(beacon, "LANE SEVEN", Vector3(0, 8.6, 0), Color(0.5, 0.9, 1.0), 52)
	for i in 4:
		var t := float(i) / 3.0
		var p := Vector2(-104, 132).lerp(Vector2(-76, 110), t)
		Ashlands.lamp(self, Ashlands.point(p.x + 3.0, p.y), Color(0.45, 0.9, 1.0))

func _op(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Ashlands.point(Ashlands.OUTPOST.x + dx, Ashlands.OUTPOST.y + dz, lift)

func _build_outpost() -> void:
	var cabins := [
		["otto", -14.0, -14.0, Vector3(12, 5, 9), Color(0.2, 0.6, 0.6), "FOREMAN'S OFFICE"],
		["neeko", 16.0, -10.0, Vector3(9, 4.5, 7), Color(0.95, 0.55, 0.2), "NEEKO'S GARAGE"],
		["bex", -20.0, 8.0, Vector3(8, 4, 6), Color(0.85, 0.3, 0.3), "DEPUTY"],
		["mess", 12.0, 16.0, Vector3(10, 4, 7), Color(0.4, 0.66, 0.35), "MESS HALL"],
		["home1", -4.0, 22.0, Vector3(6, 3.5, 5), Color(0.5, 0.45, 0.75), ""],
		["home2", 22.0, 4.0, Vector3(6, 3.5, 5), Color(0.75, 0.6, 0.3), ""],
	]
	for c in cabins:
		var dx: float = c[1]
		var dz: float = c[2]
		doors[c[0]] = Ashlands.cabin(self, _op(dx, dz), atan2(-dx, -dz), c[3], c[4], c[5])
	# The Heartfire gauge: a tall steel tower with a dial the whole town watches
	var g := _op(0, 0)
	var tower := StaticBody3D.new()
	add_child(tower)
	tower.global_position = g
	Build.cyl(tower, 2.2, 0.8, Ashlands.m_basalt_light(), Vector3(0, 0.4, 0), Vector3.ZERO, -1.0, 16)
	for i in 4:
		var a := i * TAU / 4.0 + PI * 0.25
		Build.box(tower, Vector3(0.25, 9.0, 0.25), Ashlands.m_steel(), Vector3(cos(a) * 1.2, 5.0, sin(a) * 1.2))
	Build.cyl(tower, 1.4, 0.3, Ashlands.m_dark(), Vector3(0, 9.5, 0))
	Build.torus(tower, 1.5, 1.7, Ashlands.m_rust(), Vector3(0, 11.0, 0), Vector3(90, 0, 0))
	_gauge = Build.sphere(tower, 1.3, Build.glow(Color(1.0, 0.35, 0.1), 2.0), Vector3(0, 11.0, 0), Vector3(1, 1, 0.4), 16)
	_gauge_light = Build.light(tower, Vector3(0, 11.0, 1.5), Color(1.0, 0.4, 0.15), 1.5, 14.0)
	Build.collider_cyl(tower, 1.6, 10.0, Vector3(0, 5.0, 0))
	Build.label(tower, "CINDER REST", Vector3(0, 13.4, 0), Color(1.0, 0.8, 0.5), 64)
	Build.label(tower, "HEARTFIRE PRESSURE", Vector3(0, 9.0, 1.6), Color(1.0, 0.6, 0.35), 28)
	_marker("outpost_square", g + Vector3.UP)
	# Ore carts on a short rail spur and lamps round the edge
	for k in 3:
		var cp := _op(-6.0 + k * 3.2, 9.0)
		var cart := Build.solid_box(self, Vector3(2.0, 1.1, 1.4), Ashlands.m_rust(), cp + Vector3(0, 0.9, 0))
		Build.box(cart, Vector3(1.6, 0.4, 1.1), Ashlands.m_glass(), Vector3(0, 0.6, 0))
	Build.box(self, Vector3(12.0, 0.1, 0.2), Ashlands.m_steel(), _op(-3.0, 8.5, 0.1))
	Build.box(self, Vector3(12.0, 0.1, 0.2), Ashlands.m_steel(), _op(-3.0, 9.5, 0.1))
	for i in 14:
		var a2 := i * TAU / 14.0
		var lp := Vector2(sin(a2), cos(a2)) * 28.0
		if Ashlands.path_distance(Ashlands.OUTPOST + lp) < 5.0:
			continue
		Ashlands.lamp(self, _op(lp.x, lp.y), Color(1.0, 0.65, 0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in 8:
		var a3 := rng.randf() * TAU
		var r := rng.randf_range(10.0, 24.0)
		var cp2 := _op(sin(a3) * r, cos(a3) * r)
		var near := false
		for k in doors:
			if cp2.distance_to(doors[k]) < 5.0:
				near = true
		if near or Ashlands.path_distance(Vector2(cp2.x, cp2.z)) < 3.0 or cp2.distance_to(g) < 5.0:
			continue
		Ashlands.crate(self, cp2, rng.randf() * 90.0, false)
	_marker("outpost_gate", Ashlands.point(-74, 108, 1.0))

func _build_river() -> void:
	# The blown bridge: two stumps either side of the river, and a warning sign
	var bx := -40.0
	var bz := Ashlands.river_z(bx)
	for side in [-1, 1]:
		var stump := Build.solid_box(self, Vector3(6.0, 3.0, 3.0), Ashlands.m_steel(), Vector3(bx, Ashlands.SHELF_H - 0.5, bz + side * (Ashlands.RIVER_HALF + 3.0)))
		Build.box(stump, Vector3(6.1, 0.3, 3.1), Ashlands.m_krell(), Vector3(0, 1.5, 0))
		for k in 2:
			Build.box(self, Vector3(0.4, 0.4, 3.5), Ashlands.m_rust(), Vector3(bx - 2.0 + k * 4.0, Ashlands.SHELF_H, bz + side * (Ashlands.RIVER_HALF + 0.5)), Vector3(-25 * side, 0, 0))
	Build.label(self, "BRIDGE OUT  -  BY ORDER OF KRELL CONSOLIDATED", Vector3(bx, Ashlands.SHELF_H + 4.0, bz + Ashlands.RIVER_HALF + 4.0), Color(1.0, 0.8, 0.3), 40)
	_marker("river", Vector3(bx, Ashlands.SHELF_H + 1.0, bz + Ashlands.RIVER_HALF + 4.0))
	# The three magma vents along the north bank
	for i in 3:
		var v2 := Ashlands.vent_spot(i)
		var node := ChargeNode.new()
		node.style = "vent"
		node.cool_needed = 9.0
		add_child(node)
		node.global_position = Ashlands.point(v2.x, v2.y)
		var idx := i
		node.charged.connect(func(_n): _on_vent_cooled(idx))
		vents.append(node)
		# A feeder channel of lava running down into the river
		var ch := Build.box(self, Vector3(1.4, 0.1, 6.0), Build.glow(Color(1.0, 0.45, 0.1), 2.5), Ashlands.point(v2.x, v2.y - 5.0, 0.05))
		ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ch.name = "Channel%d" % i
		node.set_meta("channel", ch)
	_marker("vent", vents[0].global_position + Vector3.UP * 4.0)

func _build_fields() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2626
	for i in 14:
		var p := Ashlands.FIELDS + Vector2(rng.randf_range(-48, 48), rng.randf_range(-40, 40))
		if Ashlands.river_distance(p) < Ashlands.RIVER_HALF + 6.0 or Ashlands.path_distance(p) < 3.0:
			continue
		Ashlands.crystal_cluster(self, Ashlands.point(p.x, p.y, -0.2), rng.randf_range(1.0, 2.0), rng)
	for i in Ashlands.SHARDS.size():
		var s2: Vector2 = Ashlands.SHARDS[i]
		var root := Node3D.new()
		add_child(root)
		root.global_position = Ashlands.point(s2.x, s2.y)
		var shard := Build.cyl(root, 0.35, 1.6, Build.glow(Color(0.5, 1.0, 1.0), 3.5), Vector3(0, 1.0, 0), Vector3(0, 0, 12), 0.0, 6)
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.light(root, Vector3(0, 1.4, 0), Color(0.4, 0.95, 1.0), 1.2, 6.0)
		shards.append(root)
		var idx := i
		Interactable.create(self, root.global_position + Vector3.UP * 0.8, "Pry loose the starglass shard", func(): _take_shard(idx), 2.6, func():
			return Game.at_stage("glass_act", 0) and not Game.flags.has("shard_%d" % idx))
	_marker("shard", shards[0].global_position + Vector3.UP * 2.5)
	_marker("fields", Ashlands.point(Ashlands.FIELDS.x, Ashlands.FIELDS.y, 1.0))
	# Smashed ore carts along the fields trail
	for p2 in [Vector2(70, 102), Vector2(86, 104), Vector2(100, 112)]:
		Build.solid_box(self, Vector3(2.0, 1.0, 1.4), Ashlands.m_rust(), Ashlands.point(p2.x, p2.y, 0.4), Vector3(rng.randf_range(-30, 30), rng.randf() * 90.0, rng.randf_range(40, 100)))

func _rf(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Ashlands.point(Ashlands.REFINERY.x + dx, Ashlands.REFINERY.y + dz, lift)

func _build_refinery() -> void:
	var dark := Ashlands.m_dark()
	# Main hall
	var hall := Structures.stand(self, "krell/hall", _rf(8, -12), Vector3(22, 12, 12))
	Cottage.board(hall, "KRELL CONSOLIDATED  -  STARGLASS REFINERY E-7", Vector3(0, 10.5, 5.95), Color(0.1, 0.11, 0.13), "metal", Color(1.0, 0.78, 0.25), 18.0)
	Build.light(self, _rf(4, -4.5, 2.5), Color(1.0, 0.55, 0.22), 3.0, 14.0)
	# Smokestacks with smoke
	for k in 3:
		var sp := _rf(-2.0 + k * 8.0, -20.0)
		var stack := StaticBody3D.new()
		add_child(stack)
		stack.global_position = sp
		Models.place(stack, "krell/stack", Vector3(0, -0.2, 0), 25.0 * k)
		Build.collider_cyl(stack, 1.6, 22.0, Vector3(0, 11.0, 0))
		var smoke := CPUParticles3D.new()
		smoke.amount = 20
		smoke.lifetime = 5.0
		smoke.direction = Vector3.UP
		smoke.spread = 10.0
		smoke.initial_velocity_min = 3.0
		smoke.initial_velocity_max = 5.0
		smoke.gravity = Vector3(1.0, 0.3, 0)
		smoke.scale_amount_min = 2.0
		smoke.scale_amount_max = 5.0
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.5)
		smoke.mesh = q
		smoke.material_override = FX._puff_material()
		var fade := Gradient.new()
		fade.set_color(0, Color(0.25, 0.22, 0.22, 0.7))
		fade.set_color(1, Color(0.3, 0.28, 0.28, 0.0))
		smoke.color_ramp = fade
		smoke.position = Vector3(0, 22.0, 0)
		stack.add_child(smoke)
	# Starglass tanks
	for k in 2:
		var tp := _rf(22.0, -4.0 + k * 9.0)
		var tank := StaticBody3D.new()
		add_child(tank)
		tank.global_position = tp
		Models.place(tank, "krell/tank", Vector3.ZERO, 90.0 + 40.0 * k)
		Build.collider_cyl(tank, 3.0, 7.0, Vector3(0, 3.5, 0))
	# The Heartfire pipeline: from the caldera, over the ruins, into the refinery
	var pipe_pts := [Vector2(-30, -116), Vector2(-14, -104), Vector2(10, -88), Vector2(34, -76), Vector2(50, -70)]
	for i in pipe_pts.size() - 1:
		var a: Vector2 = pipe_pts[i]
		var b: Vector2 = pipe_pts[i + 1]
		var mid := (a + b) * 0.5
		var seg_len := a.distance_to(b)
		var y: float = max(Ashlands.height_at(a.x, a.y), Ashlands.height_at(b.x, b.y)) + 3.5
		Build.cyl(self, 0.7, seg_len + 0.6, Ashlands.m_rust(), Vector3(mid.x, y, mid.y), Vector3(90, rad_to_deg(atan2(b.x - a.x, b.y - a.y)), 0), -1.0, 10)
		Build.box(self, Vector3(0.4, y - Ashlands.height_at(a.x, a.y), 0.4), dark, Vector3(a.x, (y + Ashlands.height_at(a.x, a.y)) * 0.5, a.y))
		# Couplings along it, and an elbow over each support
		Build.sphere(self, 0.95, Ashlands.m_rust(), Vector3(a.x, y, a.y))
		for t in [0.25, 0.5, 0.75]:
			var c := a.lerp(b, t)
			var ring := Build.torus(self, 0.62, 0.92, dark, Vector3(c.x, y, c.y), Vector3(90, rad_to_deg(atan2(b.x - a.x, b.y - a.y)), 0))
			ring.scale.y = 1.3
	# Walls round the yard, with a gate on the north
	for w in [[Vector3(-14, 0, 2), Vector3(1.2, 4.0, 30)], [Vector3(30, 0, 2), Vector3(1.2, 4.0, 30)], [Vector3(8, 0, 17), Vector3(12, 4.0, 1.2)], [Vector3(-8, 0, 17), Vector3(10, 4.0, 1.2)], [Vector3(26, 0, 17), Vector3(8, 4.0, 1.2)]]:
		var wp: Vector3 = w[0]
		var ws: Vector3 = w[1]
		var wall := StaticBody3D.new()
		add_child(wall)
		wall.position = _rf(wp.x, wp.z)
		Build.collider_box(wall, ws, Vector3(0, 2.0, 0))
		var along := ws.z > ws.x
		var length := maxf(ws.x, ws.z)
		var n := maxi(1, roundi(length / 6.0))
		for k in n:
			var off := (float(k) + 0.5) * length / n - length * 0.5
			Models.place(wall, "krell/yard_wall", Vector3(0, -0.1, off) if along else Vector3(off, -0.1, 0), 90.0 if along else 0.0, Vector3(length / n / 6.0, 1.0, 1.0))
	for side in [-1, 1]:
		Glacier.floodlight(self, _rf(18.0 + side * 3.5, 18.5), PI)
	_marker("refinery_gate", Ashlands.point(Ashlands.REFINERY_GATE.x, Ashlands.REFINERY_GATE.y, 1.0))
	# Prisoner cages along the west wall of the yard
	for i in 3:
		var cp := _rf(-9.0, 10.0 - i * 6.0)
		var parts := Ashlands.cage(self, cp, PI * 0.5)
		cages.append({"root": parts[0], "door": parts[1]})
		var idx := i
		Interactable.create(self, cp + Vector3(2.4, 1.0, 0), "Smash the cage lock", func(): _open_cage(idx), 2.6, func():
			return Game.at_stage("refinery_run", 1) and not Game.flags.has("cage_%d" % idx))
	_marker("cage", cages[0]["root"].global_position + Vector3.UP * 4.5)
	_marker("refinery", _rf(4, 6, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for i in 8:
		var cp2 := _rf(rng.randf_range(2, 26), rng.randf_range(-2, 14))
		Ashlands.crate(self, cp2, rng.randf() * 90.0)

func _build_ruins() -> void:
	var rc := Ashlands.point(Ashlands.RUINS.x, Ashlands.RUINS.y)
	for i in 8:
		var a := i * TAU / 8.0
		Ashlands.forge_pillar(self, rc + Vector3(sin(a) * 12.0, -0.3, cos(a) * 12.0), 8.0, i % 3 == 1)
	# The great anvil in the middle
	var anvil := StaticBody3D.new()
	add_child(anvil)
	anvil.global_position = rc
	Build.box(anvil, Vector3(6.0, 1.0, 4.0), Ashlands.m_basalt_light(), Vector3(0, 0.5, 0))
	Build.box(anvil, Vector3(3.0, 1.4, 2.0), Ashlands.m_basalt(), Vector3(0, 1.7, 0))
	Build.box(anvil, Vector3(5.0, 0.8, 2.4), Ashlands.m_basalt(), Vector3(0, 2.8, 0))
	Build.box(anvil, Vector3(5.05, 0.1, 2.45), Build.glow(Color(1.0, 0.55, 0.2), 2.5), Vector3(0, 3.2, 0))
	Build.collider_box(anvil, Vector3(6.0, 3.2, 4.0), Vector3(0, 1.6, 0))
	Build.label(self, "THE FORGE OF THE VEIL-BUILDERS", rc + Vector3(0, 7.0, 0), Color(1.0, 0.75, 0.4), 56)
	_marker("ruins", rc + Vector3.UP)

func _cp(lift := 0.0) -> Vector3:
	return Vector3(Ashlands.CALDERA.x, Ashlands.ARENA_H + lift, Ashlands.CALDERA.y)

func _build_caldera() -> void:
	var c := _cp()
	Build.torus(self, Ashlands.ARENA_R - 0.6, Ashlands.ARENA_R, Build.glow(Color(1.0, 0.5, 0.2), 1.6), c + Vector3(0, 0.08, 0))
	Build.torus(self, Ashlands.LAKE_R, Ashlands.LAKE_R + 0.5, Ashlands.m_basalt_light(), c + Vector3(0, -0.2, 0))
	# Krell pumps sunk into the lake, with chains to the rim
	for i in 3:
		var a := PI * 0.5 + i * TAU / 3.0 + 0.6
		var pp := c + Vector3(sin(a) * (Ashlands.ARENA_R - 3.0), 0, cos(a) * (Ashlands.ARENA_R - 3.0))
		var pump := Build.solid_box(self, Vector3(2.6, 3.0, 2.6), Ashlands.m_steel(), pp + Vector3(0, 1.5, 0))
		Build.box(pump, Vector3(2.7, 0.5, 2.7), Ashlands.m_krell(), Vector3(0, 1.0, 0))
		Build.sphere(pump, 0.25, Build.glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(0, 1.8, 0), Vector3.ONE, 8)
		var mid := pp.lerp(c, 0.5)
		Build.cyl(self, 0.35, pp.distance_to(c) - Ashlands.LAKE_R + 2.0, Ashlands.m_rust(), Vector3(mid.x, Ashlands.ARENA_H + 0.4, mid.z), Vector3(90, rad_to_deg(atan2(c.x - pp.x, c.z - pp.z)), 0), -1.0, 8)
	# The gate: a force wall the Krell put up, opened from the refinery
	var gp := Ashlands.point(Ashlands.CALDERA_GATE.x, Ashlands.CALDERA_GATE.y)
	for side in [-1, 1]:
		var post := Build.solid_box(self, Vector3(1.4, 8.0, 1.4), Ashlands.m_steel(), gp + Vector3(5.6 * side, 4.0, 0))
		Build.box(post, Vector3(1.5, 0.5, 1.5), Ashlands.m_krell(), Vector3(0, 3.6, 0))
	var b := Build.solid_box(self, Vector3(10.0, 7.0, 0.6), Build.glow(Color(1.0, 0.6, 0.2, 0.55), 1.3), gp + Vector3(0, 3.5, 0))
	for ch in b.get_children():
		if ch is MeshInstance3D:
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	barriers["gate"] = b
	Build.label(self, "THE CALDERA", gp + Vector3(0, 9.5, 0), Color(1.0, 0.75, 0.4), 64)
	_marker("caldera_gate", gp + Vector3.UP)
	_marker("caldera", c + Vector3(0, 1.0, Ashlands.ARENA_R - 2.0))

func _set_barrier(k: String, closed: bool) -> void:
	var b: StaticBody3D = barriers[k]
	b.visible = closed
	b.collision_layer = 1 if closed else 0

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = doors[key]
	var c := _op(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.3
	p.y = Ashlands.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _build_npcs() -> void:
	var at: Array
	at = _door_npc("otto", 2.8)
	npcs["otto"] = NPC.create(self, "otto", "Otto Brask", "Foreman, Cinder Rest", at[0], at[1],
		_style(Color(0.62, 0.45, 0.35), Color(0.35, 0.22, 0.15), "bald", Color(0.2, 0.55, 0.55), Color(0.95, 0.6, 0.2), Color(0.25, 0.25, 0.28), {"beard": true, "hat": "helmet", "gloves": Color(0.3, 0.22, 0.15), "scale": 1.15}), _talk_otto)
	at = _door_npc("neeko", 2.3)
	npcs["neeko"] = NPC.create(self, "neeko", "Neeko", "Mechanic (age 13 and a half)", at[0], at[1],
		_style(Color(0.85, 0.68, 0.55), Color(0.85, 0.35, 0.15), "short", Color(0.95, 0.55, 0.2), Color(0.3, 0.3, 0.32), Color(0.3, 0.28, 0.35), {"hat": "goggles", "gloves": Color(0.25, 0.2, 0.15), "scale": 0.78}), _talk_neeko)
	at = _door_npc("bex", 2.3)
	npcs["bex"] = NPC.create(self, "bex", "Bex Ardent", "Deputy", at[0], at[1],
		_style(Color(0.45, 0.31, 0.24), Color(0.1, 0.08, 0.07), "bun", Color(0.75, 0.25, 0.25), Color(0.25, 0.22, 0.2), Color(0.3, 0.28, 0.25), {"hat": "ranger"}), _talk_bex)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", ship_root.global_position + Vector3(4, 0, -6), 180.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Ex-Krell, current prisoner", cages[2]["root"].global_position, 90.0, _korr_style(), _talk_korr)
	var miner_cols := [Color(0.3, 0.5, 0.75), Color(0.75, 0.45, 0.25)]
	var miner_names := ["Harl", "Mags"]
	for i in 2:
		var id: String = miner_names[i].to_lower()
		var idx := i
		npcs[id] = NPC.create(self, id, miner_names[i], "Miner", cages[i]["root"].global_position, 90.0,
			_style([Color(0.55, 0.4, 0.3), Color(0.88, 0.7, 0.58)][i], Color(0.2, 0.15, 0.1), ["short", "long"][i], miner_cols[i], Color(0.95, 0.6, 0.2), Color(0.3, 0.3, 0.32), {"hat": "helmet", "stubble": i == 0}), func(): _talk_miner(idx))
	for id in ["otto", "neeko", "bex", "ilsa", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["otto"].marker_check = func(): return "!" if Game.at_stage("lane_seven", 1) or Game.at_stage("cold_feet", 2) else ""
	npcs["neeko"].marker_check = func():
		if Game.at_stage("cold_feet", 0): return "!"
		if Game.is_quest_done("cold_feet") and not Game.quests.has("glass_act"): return "!"
		if Game.at_stage("glass_act", 1): return "?"
		return ""
	npcs["bex"].marker_check = func():
		if not Game.quests.has("slagjaw") and Game.quests.has("cold_feet"): return "!"
		if Game.at_stage("slagjaw", 1): return "?"
		return ""
	npcs["ilsa"].marker_check = func(): return "!" if Game.at_stage("heart_of_forge", 1) else ""
	npcs["korr"].marker_check = func(): return "!" if Game.at_stage("refinery_run", 2) else ""
	var folk := [
		["Dima", Color(0.45, 0.31, 0.24), Color(0.2, 0.55, 0.55), -8.0, 12.0, "Krell says the Heartfire's 'renewable'. My gran says it's the reason this planet's still warm. I trust gran."],
		["Ruth", Color(0.82, 0.64, 0.5), Color(0.85, 0.35, 0.3), 8.0, -4.0, "We mine starglass by hand. Slow, careful, polite. Vance boils it out of the ground with the planet's own blood."],
		["Tobias", Color(0.6, 0.44, 0.34), Color(0.55, 0.6, 0.3), 10.0, 6.0, "The big serpent in the caldera? Magmaw. Kept the vents steady since before we came. Now the Krell have it on a leash."],
		["Pim", Color(0.9, 0.74, 0.62), Color(0.7, 0.35, 0.65), -12.0, -2.0, "Don't step in the river. I know that sounds obvious. You'd be amazed."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[5]
		var style := _style(f[1], Color(0.12, 0.09, 0.07), ["short", "long", "bun"][randi() % 3], f[2], Color(0.95, 0.6, 0.2), Color(0.3, 0.3, 0.32), {"hat": ["helmet", "", "cap"][randi() % 3]})
		var npc := NPC.create(self, nm.to_lower(), nm, "", _op(f[3], f[4]), randf() * 360.0, style, func():
			_talk([[nm, line]]))
		npc.wander = true

func _move_npc(id: String, p: Vector3, yaw_deg: float) -> void:
	var n: NPC = npcs[id]
	n.position = p
	n._home = p
	n._target = p
	n._base_yaw = deg_to_rad(yaw_deg)
	n.model.rotation.y = n._base_yaw

func _ilsa_at_outpost() -> void:
	var at := _door_npc("otto", -2.8)
	_move_npc("ilsa", at[0], at[1])

func _ilsa_at_ship() -> void:
	_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)

func _ilsa_at_caldera() -> void:
	var gp := Ashlands.point(Ashlands.CALDERA_GATE.x + 3.0, Ashlands.CALDERA_GATE.y + 4.0)
	_move_npc("ilsa", gp, 180.0)

func _korr_free_at(where: String) -> void:
	if where == "caldera":
		_move_npc("korr", Ashlands.point(Ashlands.CALDERA_GATE.x - 3.0, Ashlands.CALDERA_GATE.y + 4.0), 180.0)
	elif where == "ship":
		_move_npc("korr", ship_root.global_position + Vector3(-4, 0, -6), 180.0)
	else:
		_move_npc("korr", _rf(-4.0, -2.0), 90.0)
	npcs["korr"].title = "Ex-Krell"

func _miners_home() -> void:
	_move_npc("harl", _op(4.0, 4.0), 200.0)
	_move_npc("mags", _op(-4.0, 3.0), 150.0)

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		# North shelf, round the vents
		["magmite", Vector2(-120, 60), false], ["magmite", Vector2(-138, 56), false],
		["magmite", Vector2(-28, 48), false], ["scrapper", Vector2(-48, 52), false],
		["magmite", Vector2(62, 64), false], ["magmite", Vector2(80, 66), false], ["hornet", Vector2(72, 58), false],
		# The Cinder Fields
		["magmite", Vector2(100, 120), false], ["magmite", Vector2(130, 96), false], ["magmite", Vector2(146, 128), false],
		["magmite", Vector2(112, 80), false], ["magmite", Vector2(140, 70), false],
		# South bank and the road to the refinery
		["trooper", Vector2(-24, -2), false], ["trooper", Vector2(-14, -8), false], ["hornet", Vector2(4, -14), false],
		["trooper", Vector2(20, -20), false], ["scrapper", Vector2(26, -14), false],
		# The forge ruins and the caldera approach
		["magmite", Vector2(-54, -62), false], ["magmite", Vector2(-40, -76), false], ["trooper", Vector2(-44, -88), false],
		["trooper", Vector2(-32, -98), false], ["hornet", Vector2(-26, -96), false], ["magmite", Vector2(-38, -104), true],
	]
	for s in packs:
		var p2: Vector2 = s[1]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var nm := ""
		if s[2]:
			nm = "Cinder Brute" if s[0] == "magmite" else "Krell Sergeant"
		var e := Enemy.create(s[0], Ashlands.point(p2.x, p2.y, lift), s[2], nm)
		e.aggro_range = 18.0
		add_child(e)
	if not Game.flags.has("slagjaw_dead"):
		var sj := Enemy.create("magmite", Ashlands.point(140, 132, 0.6), true, "Slagjaw")
		sj.max_hp *= 3.0
		sj.hp = sj.max_hp
		sj.scale = Vector3.ONE * 1.5
		sj.aggro_range = 20.0
		add_child(sj)
		sj.defeated.connect(_on_slagjaw_down)
		markers["slagjaw"] = sj
	if not (Game.is_quest_done("refinery_run") or Game.quest_stage("refinery_run") >= 1):
		_spawn_refinery()
	if not Game.is_quest_done("heart_of_forge") and Game.quest_stage("heart_of_forge") <= 0:
		_spawn_magmaw()

func _spawn_refinery() -> void:
	var garrison := [
		["trooper", Vector3(-2, 0, 8), false], ["trooper", Vector3(10, 0, 10), false], ["trooper", Vector3(18, 0, 2), false],
		["scrapper", Vector3(4, 0, 0), false], ["hornet", Vector3(8, 5, 4), false], ["trooper", Vector3(14, 0, 12), false],
		["bruiser", Vector3(6, 0, 6), true],
	]
	_refinery_alive.clear()
	for g in garrison:
		var off: Vector3 = g[1]
		var p := _rf(off.x, off.z, 0.4 if g[0] != "hornet" else 5.0)
		var e := Enemy.create(g[0], p, g[2], "Refinery Boss Grull" if g[2] else "")
		e.aggro_range = 22.0
		add_child(e)
		e.defeated.connect(_on_refinery_enemy_down)
		_refinery_alive.append(e)

func _spawn_magmaw() -> void:
	magmaw = Magmaw.new()
	magmaw.arena_center = _cp()
	magmaw.floor_y = Ashlands.ARENA_H
	magmaw.arena_radius = Ashlands.ARENA_R
	magmaw.lake_radius = Ashlands.LAKE_R
	add_child(magmaw)
	magmaw.global_position = _cp()
	magmaw.defeated.connect(_on_magmaw_defeated)
	magmaw.phase_changed.connect(_on_magmaw_phase)
	magmaw.call_reinforcements.connect(_on_magmaw_reinforcements)
	markers["magmaw"] = _marker("magmaw_spot", _cp(2.0))

func _build_pickups() -> void:
	var pads_at := {
		"pad_e_landing": Ashlands.point(-94, 146, 0.6), "pad_e_rest": _op(-8, -18, 0.6),
		"pad_e_refinery": _rf(12, 4, 0.6), "pad_e_caldera": Ashlands.point(Ashlands.CALDERA_GATE.x + 4.0, Ashlands.CALDERA_GATE.y + 8.0, 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for i in 3:
		var v := Ashlands.vent_spot(i)
		Pickup.place(self, Ashlands.point(v.x + 5.0, v.y + 4.0, 0.6), "health", 25)
	for s in [[Vector2(-60, 70), "bolts"], [Vector2(-30, 2), "health"], [Vector2(10, -16), "bolts"], [Vector2(104, 100), "health"],
			[Vector2(130, 116), "bolts"], [Vector2(-46, -58), "health"], [Vector2(-40, -92), "bolts"], [Vector2(36, -34), "health"]]:
		Pickup.place(self, Ashlands.point(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)
	for k in 4:
		var a := k * TAU / 4.0 + PI * 0.25
		var r := Ashlands.ARENA_R - 4.0
		Pickup.place(self, _cp(0.6) + Vector3(sin(a) * r, 0, cos(a) * r), "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := Ashlands.point(Ashlands.LANDING.x, Ashlands.LANDING.y - 11.0, 0.5)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_e"):
		var cp: Array = Game.flags["checkpoint_e"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = max(pos.y, Ashlands.height_at(pos.x, pos.z) + 0.3)
	player.position = pos
	player.rotation.y = checkpoint_yaw if not Game.has_position else PI
	add_child(player)
	player.died.connect(_on_player_died)
	pip = Pip.new()
	pip.player = player
	add_child(pip)
	pip.global_position = pos + Vector3(1, 2, 0)

func _build_ui() -> void:
	hud = HUD.new()
	hud.player = player
	add_child(hud)
	dialogue = DialogueUI.new()
	add_child(dialogue)
	menus = GameMenus.new()
	menus.player = player
	menus.shop_title = "NEEKO'S GARAGE"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["outpost_gate"].global_position, 12.0, _on_reach_outpost],
		[markers["refinery_gate"].global_position, 12.0, _on_reach_refinery],
		[_cp(), 20.0, _on_enter_caldera],
		[markers["refinery"].global_position, 24.0, _on_near_refinery],
		[markers["river"].global_position, 10.0, _on_see_river],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing site", Ashlands.LANDING], ["Cinder Rest", Ashlands.OUTPOST], ["Cinder Fields", Ashlands.FIELDS], ["Lava river", Vector2(-40, Ashlands.river_z(-40))],
		["Krell refinery", Ashlands.REFINERY], ["Forge ruins", Ashlands.RUINS], ["The Caldera", Ashlands.CALDERA]]
	return {"title": "EMBRYS  -  THE FORGE", "half": Ashlands.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var p := Vector2(x, z)
	if Ashlands.in_river(p):
		return Color(0.3, 0.25, 0.25) if Game.flags.has("river_crust") else Color(1.0, 0.45, 0.12)
	if Ashlands.in_lake(p):
		return Color(1.0, 0.45, 0.12)
	var h := Ashlands.height_at(x, z)
	var c := Ashlands.ground_color(x, z, h, Ashlands.path_distance(p))
	return c.lightened(0.15).darkened(clamp((h - 6.0) / 50.0, 0.0, 0.4))

# ================================================================== state
func _restore_state() -> void:
	for i in 3:
		if Game.flags.has("vent_%d" % i):
			vents[i].set_lit(true)
			var ch: Node3D = vents[i].get_meta("channel")
			ch.visible = false
		if Game.flags.has("shard_%d" % i):
			shards[i].visible = false
		if Game.flags.has("cage_%d" % i):
			_cage_open_visual(i)
	for i in range(3, Ashlands.SHARDS.size()):
		if Game.flags.has("shard_%d" % i):
			shards[i].visible = false
	_set_river_crust(Game.flags.has("river_crust"))
	var past_refinery := Game.is_quest_done("refinery_run") or Game.quests.has("heart_of_forge")
	_set_barrier("gate", not past_refinery)
	var forge_done := Game.is_quest_done("heart_of_forge") or Game.quest_stage("heart_of_forge") >= 1
	_set_gauge(forge_done)
	if Game.flags.has("cage_0") and Game.flags.has("cage_1"):
		_miners_home()
	if Game.is_quest_done("heart_of_forge") or Game.quest_stage("heart_of_forge") >= 2:
		_ilsa_at_ship()
		_korr_free_at("ship")
	elif past_refinery:
		_ilsa_at_caldera()
		_korr_free_at("caldera")
	elif Game.flags.has("cage_2"):
		_korr_free_at("refinery")
		_ilsa_at_outpost()
	elif Game.quests.has("cold_feet") or Game.quest_stage("lane_seven") >= 1:
		_ilsa_at_outpost()
	var w := "frost" if Game.weapons.has("frost") else ("seeker" if Game.weapons.has("seeker") else ("arc" if Game.weapons.has("arc") else ""))
	player.equip(w)

func _set_gauge(healthy: bool) -> void:
	_gauge.material_override = Build.glow(Color(0.4, 1.0, 0.6), 2.5) if healthy else Build.glow(Color(1.0, 0.35, 0.1), 2.0)
	_gauge_light.light_color = Color(0.4, 1.0, 0.6) if healthy else Color(1.0, 0.4, 0.15)

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_e"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_embers.global_position = player.global_position + Vector3(0, -1.0, 0)
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
		_check_area()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.dead and not _fight and not _in_lava(player.global_position):
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	_moon.rotation.y += delta * 0.004
	_check_lava(delta)
	if not Game.flags.has("river_crust") and not _fight:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.003)
		_gauge_light.light_energy = 1.0 + pulse
	if player.global_position.y < -40.0 and not player.dead:
		player.recover_from_fall(checkpoint, checkpoint_yaw)

func _in_lava(p: Vector3) -> bool:
	var p2 := Vector2(p.x, p.z)
	if Ashlands.in_lake(p2) and p.y < Ashlands.LAKE_Y + 0.7:
		return true
	return Ashlands.in_river(p2) and p.y < Ashlands.LAVA_Y + 0.7 and not Game.flags.has("river_crust")

func _check_lava(delta: float) -> void:
	_burn_cd -= delta
	if player.dead or _burn_cd > 0.0 or not _in_lava(player.global_position):
		return
	_burn_cd = 0.7
	var p := player.global_position
	var p2 := Vector2(p.x, p.z)
	var out := Vector3.ZERO
	if Ashlands.in_lake(p2):
		out = Vector3(p.x - Ashlands.CALDERA.x, 0, p.z - Ashlands.CALDERA.y)
	else:
		out = Vector3(0, 0, signf(checkpoint.z - Ashlands.river_z(p.x)))
		if absf(out.z) < 0.5:
			out = Vector3(0, 0, 1)
	player.take_damage(18.0, p - out, "lava")
	player.velocity = out.normalized() * 9.0 + Vector3.UP * 11.0
	FX.sparks(p, Color(1.0, 0.55, 0.15), 16, 6.0)
	Sfx.play("hurt", -2.0, 0.8)
	if not Game.flags.has("lava_hint") and Ashlands.in_river(p2):
		Game.flags["lava_hint"] = true
		Game.say("Pip", "That's lava, Jax! We're not crossing that until it's crusted over.")

func _unhandled_input(event: InputEvent) -> void:
	if dialogue.active or _launching or menus.is_open():
		return
	if event.is_action_pressed("pause"):
		menus.open("pause")
	elif event.is_action_pressed("journal"):
		menus.open("journal")
	elif event.is_action_pressed("map"):
		menus.open("map")
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and menus and not menus.is_open() and not dialogue.active and not _launching:
		menus.open("pause")

func _check_triggers() -> void:
	var p := player.global_position
	for t in triggers:
		var c: Vector3 = t[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < t[1] and abs(p.y - c.y) < 8.0:
			t[2].call()

func _check_area() -> void:
	var p := player.global_position
	var p2 := Vector2(p.x, p.z)
	var id := ""
	if p2.distance_to(Ashlands.CALDERA) < Ashlands.ARENA_R + 2.0:
		id = "caldera"
	elif p2.distance_to(Ashlands.REFINERY) < 28.0:
		id = "refinery"
	elif p2.distance_to(Ashlands.RUINS) < 18.0:
		id = "ruins"
	elif p2.distance_to(Ashlands.OUTPOST) < 30.0:
		id = "outpost"
	elif p2.distance_to(Ashlands.LANDING) < 20.0:
		id = "landing"
	elif p2.distance_to(Ashlands.FIELDS) < 45.0:
		id = "fields"
	elif Ashlands.river_distance(p2) < Ashlands.RIVER_HALF + 4.0:
		id = "river"
	if id != "" and id != _area:
		_area = id
		var names := {"caldera": "THE CALDERA", "refinery": "STARGLASS REFINERY E-7", "ruins": "THE FORGE\nRuins of the Veil-builders",
			"outpost": "CINDER REST", "landing": "LANDING SITE\nEmbrys", "fields": "THE CINDER FIELDS", "river": "THE LAVA RIVER"}
		if not _fight:
			hud.show_area(names[id])
	elif id == "":
		_area = ""

func _update_dynamic_markers() -> void:
	for i in 3:
		if not vents[i].lit:
			markers["vent"].global_position = vents[i].global_position + Vector3.UP * 4.0
			break
	for i in Ashlands.SHARDS.size():
		if not Game.flags.has("shard_%d" % i):
			markers["shard"].global_position = shards[i].global_position + Vector3.UP * 2.5
			break
	for i in 3:
		if not Game.flags.has("cage_%d" % i):
			markers["cage"].global_position = cages[i]["root"].global_position + Vector3.UP * 4.5
			break
	if magmaw and is_instance_valid(magmaw) and _fight:
		markers["magmaw"].global_position = magmaw.head_position() + Vector3.UP * 2.5

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["embrys_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 5\nTHE FORGE")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("EMBRYS\nEnd of lane seven")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Surface temperature: yes. Air: breathable, mostly. Floor: on fire, in places. I'd stay out of those places."],
		["Ilsa", "The beacon's Veil-builder work. This lane was built to bring people here. To the Forge."],
		["Jax", "And Vance's ion trail ends right on top of it. What's that smoke to the south?"],
		["Pip", "A Krell refinery the size of a stadium. And there's a settlement just east of us. Cinder Rest. Their distress beacon's been on for forty-one days."],
		["Jax", "Then they've waited long enough. Let's go say hello."],
	], func():
		Game.quest_updated.emit("lane_seven")
		Game.notify.emit("Stay out of the lava. Magmites lob molten rock - keep moving.", Color(1.0, 0.6, 0.3))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.quests.has("foundry_fall"):
		opts.append(["Fly to Kaldra.", func(): _travel("kaldra")])
	if Game.quests.has("off_the_edge"):
		opts.append(["Fly to Meridian.", func(): _travel("meridian")])
	if Game.quests.has("the_garden"):
		opts.append(["Fly to Seren.", func(): _travel("seren")])
		if Game.quests.has("homecoming"):
			opts.append(["Fly home to Haven Falls (Verdance).", func(): _travel("haven")])
			if Game.quests.has("return_to_sender"):
				opts.append(["Fly to Vesper.", func(): _travel("vesper")])
				if Game.quests.has("returns_desk") or Game.at_stage("dead_letters", 1):
					opts.append(["Fly to Farthing.", func(): _travel("farthing")])
					if Game.quests.has("golden_ticket"):
						opts.append(["Fly to Jubilee.", func(): _travel("jubilee")])
	if Game.quests.has("deep_water"):
		opts.append(["Fly to Oriel.", func(): _travel("oriel")])
	elif Game.at_stage("heart_of_forge", 2) or Game.is_quest_done("heart_of_forge"):
		opts.append(["Follow the deep lane.", _launch_embrys])
	opts.append(["Fly back to Solenne.", func(): _travel("solenne")])
	opts.append(["Fly back to Tessaly.", func(): _travel("tessaly")])
	opts.append(["Fly back to Port Halcyon.", func(): _travel("halcyon")])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("heart_of_forge", 2) else "Korr's ship is fuelled and following. The deep lane's plotted. Ready when you are."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(Ashlands.point(Ashlands.LANDING.x, Ashlands.LANDING.y - 11.0, 0.5), PI)
	Game.player_position = player.global_position
	Game.has_position = true
	if Game.save_game():
		Game.notify.emit("Game saved. Health and bolts restored.", Color(0.5, 1.0, 0.6))
	Sfx.play("pickup", -2.0, 0.7)

func _travel(world: String) -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = world
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % world)

func _launch_embrys() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("heart_of_forge"):
		Game.advance_quest("heart_of_forge")
	Game.location = "space"
	Game.flags["flight_leg"] = "embrys"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 0.8).finished
	player.visible = false
	pip.visible = false
	hud.canvas.visible = false
	for c in hud.get_children():
		if c is Control and c != hud.fade:
			c.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	var sp := ship_root.global_position
	cam.global_position = sp + Vector3(18, 6, -14)
	cam.look_at(sp + Vector3(0, 3, 0))
	cam.current = true
	cam.far = 1500.0
	hud.fade_to(0.0, 1.0)
	Sfx.play("engine", 0.0)
	var t := create_tween()
	t.tween_property(ship_root, "position:y", sp.y + 8.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(ship_root, "rotation_degrees:x", -8.0, 2.2)
	t.parallel().tween_property(ship_root, "rotation_degrees:y", 180.0, 2.2)
	t.parallel().tween_callback(Structures.ship_landed.bind(ship_root, false)).set_delay(1.3)
	t.tween_property(ship_root, "position", sp + Vector3(0, 140, -320), 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(ship_root, "rotation_degrees:x", -22.0, 1.0)
	var follow := func(_v: float):
		cam.look_at(ship_root.global_position + Vector3(0, 2, 0))
	t.parallel().tween_method(follow, 0.0, 1.0, 3.0)
	await t.finished
	await hud.fade_to(1.0, 0.6).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/flight.tscn")

# ================================================================== Lane Seven
func _on_reach_outpost() -> void:
	if not Game.at_stage("lane_seven", 0) or dialogue.active:
		return
	_set_checkpoint(markers["outpost_gate"].global_position + Vector3.UP * 0.3, PI * 0.75)
	Game.advance_quest("lane_seven")
	_ilsa_at_outpost()
	Game.say("Otto", "Visitors! Not in yellow! Somebody get the kettle on. You - the one with the wrench - Foreman's office, now.")

func _talk_otto() -> void:
	if Game.at_stage("lane_seven", 1):
		_talk([
			["Otto", "Otto Brask. Foreman, mayor, plumber, and since the Krell came, warden of a very angry town."],
			["Jax", "Jax Vega. Courier. Dr. Varn, and Pip."],
			["Pip", "Hello. I'm fireproof. Mostly."],
			["Otto", "Forty-one days ago, Vance landed with a refinery in pieces and put it together on the south bank. It drinks the Heartfire - the fire under the caldera - and boils it into starglass."],
			["Ilsa", "Starglass is ship fuel. Enough of it and you could fly a fleet down the deepest lane."],
			["Otto", "There's a serpent in the caldera. Magmaw. It's kept the Heartfire steady for longer than anyone's counted. Vance put a collar on it, and now it guards his pumps."],
			["Otto", "He took three of my miners for 'overtime'. Then he blew the bridge. Lava river between us and them."],
			["Jax", "So I need a way across."],
			["Otto", "Three magma vents feed the river. Cool all three and the surface crusts over hard enough to walk on. We used to do it every winter with coolant rigs. Krell took the rigs."],
			["Otto", "But Neeko's been building something in the garage. Says it's 'basically a coolant rig'. I've learned not to ask."],
		], func(): Game.advance_quest("lane_seven"))
		return
	if Game.at_stage("cold_feet", 2):
		_talk([
			["Otto", "I saw it from the tower. The river's gone dark. First time in forty-one days."],
			["Otto", "Cross at the old bridge. The refinery's south-east of it. Bring my people home, Vega."],
			["Jax", "That's the plan."],
		], func(): Game.advance_quest("cold_feet"))
		return
	if Game.at_stage("cold_feet", 0) or Game.at_stage("cold_feet", 1):
		_talk([["Otto", "One vent west along the river, one right by the old bridge, one east. Follow the glow. And don't touch the river."]])
		return
	if Game.is_quest_done("heart_of_forge") or Game.quest_stage("heart_of_forge") >= 1:
		_talk([["Otto", ["Gauge is back in the green. The Heartfire's beating again. You did that.", "Magmaw came up out of the lake this morning, looked at the town, and went back down. I think that was a thank you.", "Cinder Rest pays its debts. If you ever need starglass, it's on the house. Within reason. Within lots of reason."].pick_random()]])
		return
	_talk([["Otto", ["Keep an eye on the gauge. When it goes dark, the planet's cooling. That takes a long time. Vance is making it take less.", "Harl, Mags and Dima are good people. Krell had no right.", "If you see Neeko eating anything from the garage, stop her. It's probably a fuse."].pick_random()]])

# ================================================================== Cold Feet
func _talk_neeko() -> void:
	if Game.at_stage("cold_feet", 0):
		_talk([
			["Neeko", "You're the courier? You're shorter than the stories. Doesn't matter. Look at this."],
			["Neeko", "Frost Lance! I took a Krell coolant pump, a pressure coil and my mum's old freezer. It shoots ice shards. Lots of them. Fast."],
			["Jax", "Does it work?"],
			["Neeko", "It froze the cat. The cat's fine! Mostly. Hit something enough and it freezes solid - and frozen things break easier."],
			["Neeko", "The vents need a LOT of cold. Hold the trigger and don't stop until they go dark. Key 7. I labelled it. Badly."],
		], func():
			Game.give_weapon("frost")
			player.equip("frost")
			player._update_weapon_visibility()
			Sfx.play("pickup")
			Game.notify.emit("Got the Frost Lance  (7)  -  rapid ice shards that freeze enemies and cool magma", Color(0.55, 0.88, 1.0))
			Game.advance_quest("cold_feet")
			var have := 0
			for k in 3:
				if Game.flags.has("vent_%d" % k):
					have += 1
			if have > 0:
				Game.quests["cold_feet"]["counter"] = have
				if have >= 3:
					Game.advance_quest("cold_feet"))
		return
	if Game.is_quest_done("cold_feet") and not Game.quests.has("glass_act"):
		_talk([
			["Neeko", "Hey. Hey, courier. You know the Cinder Fields? North-east, all purple and sparkly?"],
			["Neeko", "Raw starglass grows there. Five big shards and I can tune your Frost Lance. Maybe. Or build a hover-skateboard. Definitely one of those."],
			["Jax", "What's the catch?"],
			["Neeko", "Magmites. They like the shards too. Freeze them first - their shells crack when they're cold."],
		], func():
			Game.start_quest("glass_act")
			var have := 0
			for k in Ashlands.SHARDS.size():
				if Game.flags.has("shard_%d" % k):
					have += 1
			Game.quests["glass_act"]["counter"] = have
			if have >= Ashlands.SHARDS.size():
				Game.advance_quest("glass_act"))
		return
	if Game.at_stage("glass_act", 1):
		_talk([
			["Neeko", "Ooooh. They're humming. Starglass hums when it's happy. Or about to explode. One of those."],
			["Neeko", "Here, have some credits. And I made the Lance's coil a bit colder. Don't lick it."],
		], func():
			Game.advance_quest("glass_act")
			Game.upgrades["frost"] = min(Game.upgrades.get("frost", 0) + 1, 3)
			Game.notify.emit("Frost Lance upgraded: Deep Chill rank %d" % Game.upgrades["frost"], Color(0.55, 0.88, 1.0)))
		return
	_talk([
		["Neeko", ["Welcome to Neeko's Garage! Everything's for sale except the cat.", "Krell parts are great. They label everything. 'Do not touch.' 'Danger.' 'Property of Krell.' Very helpful.", "The Frost Lance loves magmites. Well. Magmites don't love it."].pick_random()],
		_choice([
			["Show me what you've got.", func(): menus.open("shop")],
			["Just browsing.", func(): pass],
		]),
	])

func _on_see_river() -> void:
	if Game.flags.has("river_seen") or Game.flags.has("river_crust"):
		return
	Game.flags["river_seen"] = true
	Game.say("Pip", "There's the bridge. Was the bridge. The vents are the glowing cones along this bank.")

func _on_vent_cooled(i: int) -> void:
	Game.flags["vent_%d" % i] = true
	var ch: Node3D = vents[i].get_meta("channel")
	ch.visible = false
	Sfx.play("objective")
	if Game.at_stage("cold_feet", 1):
		Game.add_quest_counter("cold_feet")
	var have := 0
	for k in 3:
		if Game.flags.has("vent_%d" % k):
			have += 1
	Game.notify.emit("Magma vent cooled  (%d / 3)" % have, Color(0.55, 0.88, 1.0))
	if have >= 3:
		Game.flags["river_crust"] = true
		_set_river_crust(true)
		Sfx.play("crystal", 0.0, 0.5)
		FX.ring(markers["river"].global_position, Color(0.6, 0.9, 1.0), 14.0, 0.8)
		Game.say("Pip", "All three vents are cold - and look, the river's crusting over! It'll hold our weight now.")

# ================================================================== Refinery Run
func _on_reach_refinery() -> void:
	if not Game.at_stage("refinery_run", 0) or dialogue.active:
		return
	_set_checkpoint(markers["refinery_gate"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("refinery_run")
	Game.say("Ilsa", "(over comms) Jax, the cages are on the west side of the yard. Break the locks - the guards will notice. Loudly.")

func _on_near_refinery() -> void:
	if Game.flags.has("refinery_alarm") or _alive_refinery() == 0:
		return
	Game.flags["refinery_alarm"] = true
	Sfx.set_music("battle")
	Game.say("Krell PA", "Intruder in the yard. Protect the product. Director Vance's quota is not negotiable.")

func _alive_refinery() -> int:
	var n := 0
	for e in _refinery_alive:
		if is_instance_valid(e) and not e.get("_dead"):
			n += 1
	return n

func _on_refinery_enemy_down(e: Enemy) -> void:
	_refinery_alive.erase(e)
	if _refinery_alive.is_empty():
		Sfx.set_music("forge")
		Game.say("Pip", "Yard's clear. Nobody left to complain about the locks.")

func _open_cage(i: int) -> void:
	Game.flags["cage_%d" % i] = true
	_cage_open_visual(i)
	Sfx.play("objective")
	Sfx.play("clang", -2.0, 0.8)
	FX.sparks(cages[i]["root"].global_position + Vector3.UP * 1.6, Color(1.0, 0.8, 0.3), 16, 5.0)
	Game.add_quest_counter("refinery_run")
	var have := 0
	for k in 3:
		if Game.flags.has("cage_%d" % k):
			have += 1
	Game.notify.emit("Cage opened  (%d / 3)" % have, Color(1.0, 0.8, 0.4))
	if i < 2:
		Game.say(["Harl", "Mags"][i], ["About time! Dima got moved to the mess crew weeks ago - she's back in town. Tell Otto we're coming home.", "Oh, sweet air. I'm walking home. Over the lava if I have to."][i])
	else:
		_korr_free_at("refinery")
		Game.say("Korr", "Vega. Of course it's you. Get over here, before I change my mind about being grateful.")
	if Game.flags.has("cage_0") and Game.flags.has("cage_1"):
		get_tree().create_timer(2.5).timeout.connect(_miners_home)

func _cage_open_visual(i: int) -> void:
	var door: StaticBody3D = cages[i]["door"]
	door.collision_layer = 0
	door.rotation.y = -1.6
	door.position += Vector3(-1.6, 0, 1.6)

func _talk_miner(i: int) -> void:
	if not Game.flags.has("cage_%d" % i):
		_talk([[["Harl", "Mags"][i], ["Krell lock. Pick it, smash it, whatever. Just get it open.", "Please tell me you're here to get us out and not to sell us coffee."][i]]])
		return
	_talk([[["Harl", "Mags"][i], ["Free air tastes like sulphur and it's the best thing I've ever had.", "Otto cried when we walked in. Don't tell him I told you."][i]]])

func _talk_korr() -> void:
	if not Game.flags.has("cage_2"):
		_talk([["Korr", "Don't stand there gawping, Vega. The lock's on the front."]])
		return
	if Game.at_stage("refinery_run", 2):
		_talk([
			["Korr", "Before you ask: after Tessaly I went after Vance alone. To make him answer for what he did to my crew."],
			["Korr", "It went about as well as you'd think. He kept me alive so I could watch him work. That's how Vance says 'I'm better than you'."],
			["Jax", "Where is he?"],
			["Korr", "Gone. Three days ago. Took forty tonnes of starglass down the deep lane. Something at the end of it is awake, and he means to buy it."],
			["Korr", "But he left Magmaw collared and the pumps running. Run them long enough and the Heartfire goes out. Embrys goes cold. Everyone in Cinder Rest freezes."],
			["Jax", "Then we break the collar."],
			["Korr", "The collar's three control spikes. You'll only hit them when its head is down - when it slams, or when you've frozen the thing solid."],
			["Korr", "I've unlocked the caldera gate from the control room. I'll meet you there. And Vega... thanks."],
		], func():
			Game.advance_quest("refinery_run")
			_set_barrier("gate", false)
			FX.ring(barriers["gate"].global_position, Color(1.0, 0.7, 0.3), 8.0, 0.6)
			_korr_free_at("caldera")
			_ilsa_at_caldera()
			Sfx.play("shield", 0.0, 0.5))
		return
	if Game.at_stage("heart_of_forge", 0):
		_talk([["Korr", ["Head down, spikes out. Hit them hard. It isn't the serpent's fault.", "Watch its spit - you'll see where it lands before it does.", "When it rears up high, it's going to slam. Move."].pick_random()]])
		return
	_talk([["Korr", ["My ship's in the refinery hangar. It'll follow the Kestrel. Don't make it weird.", "Vance has a head start. Doesn't matter. He always underestimates people who are angry.", "You're a better soldier than anyone I ever commanded, Vega. Don't let it go to your head."].pick_random()]])

# ================================================================== Heart of the Forge
func _on_enter_caldera() -> void:
	if dialogue.active or _fight:
		return
	if not Game.at_stage("heart_of_forge", 0) or magmaw == null:
		return
	if Game.flags.has("magmaw_met"):
		_start_fight()
		return
	Game.flags["magmaw_met"] = true
	_fight = true
	_set_barrier("gate", true)
	player.controls_enabled = false
	magmaw.activate()
	magmaw.active = false
	await get_tree().create_timer(1.6).timeout
	_talk([
		["Pip", "Big. Big big. Big big big. Jax, it's very big."],
		["Ilsa", "(over comms) Look at the collar - it's burning into its scales. It's in pain, Jax."],
		["Vance", "(recorded, from the collar) Mr. Vega. If you're hearing this, you've made it to my pet. It is under strict instructions. Please don't take it personally."],
		["Jax", "I won't. I'll take it off."],
		["Korr", "(over comms) Spikes on the collar. Head down, or frozen. Go!"],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_barrier("gate", true)
	_set_checkpoint(Ashlands.point(Ashlands.CALDERA_GATE.x, Ashlands.CALDERA_GATE.y + 6.0, 0.5), PI)
	hud.show_area("MAGMAW")
	Sfx.set_music("battle")
	if not magmaw.active:
		magmaw.active = true
		if magmaw._state == "submerged":
			magmaw.activate()
	Game.notify.emit("Break the collar spikes when its head is down. Freeze its head with the Frost Lance to pin it. Jump the lava rings.", Color(1.0, 0.7, 0.35))

func _on_magmaw_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Pip", "One spike down! Uh-oh - things are crawling out of the lake!")
	elif phase == 3:
		Game.say("Korr", "(over comms) One spike left! It's angry - watch for the lava rings, jump them!")

func _on_magmaw_reinforcements() -> void:
	var c := _cp()
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		var p := c + Vector3(sin(a) * (Ashlands.LAKE_R + 3.0), 0.5, cos(a) * (Ashlands.LAKE_R + 3.0))
		var e := Enemy.create("magmite", p)
		e.aggro_range = 60.0
		add_child(e)
		e.active = true
		_reinforcements.append(e)
		FX.explosion(p, 1.8, Color(1.0, 0.5, 0.15))

func _on_magmaw_defeated() -> void:
	_fight = false
	markers.erase("magmaw")
	magmaw = null
	Sfx.set_music("forge")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.explosion(e.global_position + Vector3.UP, 1.5, Color(1.0, 0.5, 0.15))
			e.queue_free()
	_reinforcements.clear()
	_set_gauge(true)
	await get_tree().create_timer(0.8).timeout
	_talk([
		["Pip", "Collar's in pieces. And it's... gone back down. Gently. I think it's okay."],
		["Korr", "(over comms) Pumps are failing - without the collar's signal they're shutting down. The Heartfire's stabilising."],
		["Ilsa", "(over comms) Jax, I'm at the gate. Come and look at this."],
	], func():
		Game.advance_quest("heart_of_forge")
		_set_barrier("gate", false)
		Sfx.play("shield", 0.0, 0.5))

func _talk_ilsa() -> void:
	if Game.at_stage("heart_of_forge", 1):
		_talk([
			["Ilsa", "The inscription round the rim. 'The serpent keeps the fire. The fire keeps the world.' The Veil-builders put Magmaw here, Jax. On purpose."],
			["Ilsa", "And the deep lane - the one Vance took - it's on every map they ever made. Always at the edge. Always marked with the same word."],
			["Jax", "What word?"],
			["Ilsa", "'Waiting.'"],
			["Korr", "Vance has three days on us and forty tonnes of fuel. My ship's ready. I'm coming whether you like it or not."],
			["Jax", "I like it. Back to the Kestrel."],
		], func():
			Game.advance_quest("heart_of_forge")
			_ilsa_at_ship()
			_korr_free_at("ship"))
		return
	if Game.at_stage("heart_of_forge", 2) or Game.is_quest_done("heart_of_forge"):
		_talk([["Ilsa", "The deep lane's plotted. 'Waiting.' I don't love that word."]])
		return
	if Game.at_stage("lane_seven", 0):
		_talk([["Ilsa", "The settlement's just east, past the lamps. Let's go and meet the neighbours."]])
		return
	_talk([["Ilsa", ["Those cyan crystals are starglass. Raw. Vance is boiling it out of the planet when it grows here on its own.", "The forge ruins south of the river - the Veil-builders made things here. I'd give anything for a week with them.", "Neeko asked me if the Veil-builders had skateboards. I said probably. She's now building one."].pick_random()]])

# ================================================================== side jobs
func _talk_bex() -> void:
	if not Game.quests.has("slagjaw"):
		if not Game.quests.has("cold_feet"):
			_talk([["Bex", "Deputy Bex. Talk to Otto first. Then we'll talk about money."]])
			return
		_talk([
			["Bex", "You look like someone who hits things for a living. Good. I've got a bounty."],
			["Bex", "Slagjaw. A magmite the size of a cabin, out in the Cinder Fields north-east. Smashed six ore carts and my favourite hat."],
			["Jax", "Any tips?"],
			["Bex", "Freeze it first. Its shell's like a furnace door until it's cold. Then hit it with everything you own."],
		], func():
			Game.start_quest("slagjaw")
			if Game.flags.has("slagjaw_dead"):
				Game.advance_quest("slagjaw"))
		return
	if Game.at_stage("slagjaw", 1):
		_talk([
			["Bex", "Slagjaw's done? You're joking. ...You're not joking. You've got slag in your eyebrows."],
			["Bex", "Bounty's yours. I'll buy a new hat."],
		], func(): Game.advance_quest("slagjaw"))
		return
	if Game.at_stage("slagjaw", 0):
		_talk([["Bex", "Cinder Fields, north-east. Big, angry, glowing. Can't miss it."]])
		return
	_talk([["Bex", ["Quiet day. I like quiet days. I've had about four.", "Krell left their parking tickets all over town. I'm using them as kindling.", "Neeko asked if she could be a deputy. I said when she's fourteen. She's counting down."].pick_random()]])

func _on_slagjaw_down(_e: Enemy) -> void:
	Game.flags["slagjaw_dead"] = true
	markers.erase("slagjaw")
	if Game.at_stage("slagjaw", 0):
		Game.advance_quest("slagjaw")
		Game.say("Pip", "Slagjaw's down! Bex owes you money.")

func _take_shard(i: int) -> void:
	Game.flags["shard_%d" % i] = true
	shards[i].visible = false
	Sfx.play("pickup", -2.0, 1.3)
	Sfx.play("crystal", -6.0, 1.2)
	Game.add_quest_counter("glass_act")
	var have := 0
	for k in Ashlands.SHARDS.size():
		if Game.flags.has("shard_%d" % k):
			have += 1
	Game.notify.emit("Starglass shard  (%d / %d)" % [have, Ashlands.SHARDS.size()], Color(0.5, 1.0, 1.0))

func _on_datapad(p: Pickup) -> void:
	var pad: Array = QuestData.DATAPADS.get(p.uid, ["Datapad", ""])
	Game.notify.emit("Record found: %s  (J to read)" % pad[0], Color(0.4, 0.9, 1.0))
	Game.add_xp(20)

# ================================================================== death
func _on_player_died() -> void:
	if _respawning:
		return
	_respawning = true
	Sfx.play("hurt", 0.0, 0.6)
	player.controls_enabled = false
	await hud.fade_to(1.0, 1.0).finished
	if _fight and magmaw:
		_fight = false
		Sfx.set_music("forge")
		markers.erase("magmaw")
		magmaw.queue_free()
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_magmaw()
		_set_barrier("gate", false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Hot. Very hot. Still here.", "Okay. Less lava this time.", "Right. Again, but cooler."].pick_random())
