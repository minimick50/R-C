extends Node3D
## Solenne: a sun-baked desert world past the Veil. Episode 4's hub and missions: the town of
## Saltreach, Krell signal jammers, the Sunspire ruins with their sun mirrors, and Director
## Vance's Juggernaut at the Sun Engine, plus two side jobs (the wind pumps and the courier run).

const QuestData := preload("res://scripts/quests.gd")
const RACE_TIME := 40.0
const CAMP_SIZE := 6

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
var jammers: Array[ShieldGenerator] = []
var pumps: Array[Node3D] = []
var mirrors: Array = []       # dicts: root, pivot, beam
var rings: Array[MeshInstance3D] = []
var engine := {}
var barriers := {}
var juggernaut: Juggernaut
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _sand: CPUParticles3D
var _gas_giant: Node3D
var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _fight := false
var _area := ""
var _camp_alive: Array = []
var _reinforcements: Array = []
var _racing := false
var _race_i := 0
var _race_t := 0.0

func _ready() -> void:
	Game.in_menu = false
	Game.location = "solenne"
	Game.markers = markers
	Terrain.height_override = Dunes.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("far_side"):
		Game.start_quest("far_side", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_scenery()
	_build_landing()
	_build_town()
	_build_outskirts()
	_build_ruins()
	_build_plaza()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Solenne built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("desert")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("solenne_intro"):
		_intro()
	else:
		hud.show_area("SOLENNE")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.45, 0.82)
	sky_mat.sky_horizon_color = Color(0.98, 0.84, 0.64)
	sky_mat.sky_curve = 0.18
	sky_mat.ground_bottom_color = Color(0.6, 0.45, 0.32)
	sky_mat.ground_horizon_color = Color(0.95, 0.8, 0.6)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.1
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.96, 0.82, 0.62)
	env.fog_density = 0.0032
	env.fog_sky_affect = 0.2
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.35
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	add_child(sun)

func _build_terrain() -> void:
	var res := Dunes.RES
	var half := Dunes.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Dunes.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Dunes.ground_color(x, z, h, Dunes.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "solenne")
	GroundCover.add_to(self, "solenne", Dunes.path_distance)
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
	# The oasis pool
	var pool := Build.cyl(self, 10.5, 0.05, Build.mat(Color(0.25, 0.6, 0.65, 0.7), 0.05, 0.2), Vector3(Dunes.OASIS.x, 0.6, Dunes.OASIS.y), Vector3.ZERO, -1.0, 40)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1707
	# Banded red mesas on the horizon
	var bands := [Dunes.m_redrock(), Build.mat(Color(0.85, 0.55, 0.36), 0.9), Build.mat(Color(0.6, 0.3, 0.2), 0.9)]
	for i in 26:
		var a := i * TAU / 26.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(250.0, 360.0)
		var hgt := rng.randf_range(40.0, 110.0)
		var rad := rng.randf_range(35.0, 80.0)
		var base := Vector3(sin(a) * r, -8.0, cos(a) * r)
		var yaw := rng.randf() * 90.0
		var layers := 3
		for k in layers:
			var lh := hgt / layers
			var m := Build.cyl(self, rad * (1.0 - k * 0.06), lh, bands[k % 3], base + Vector3(0, lh * (k + 0.5), 0), Vector3(0, yaw, 0), rad * (1.0 - (k + 1) * 0.06), 8)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A ringed giant hanging in the sky, and the Veil shimmering low on the horizon
	_gas_giant = Node3D.new()
	add_child(_gas_giant)
	_gas_giant.position = Vector3(-420, 260, -620)
	var planet := Build.sphere(_gas_giant, 90.0, Build.glow(Color(0.85, 0.6, 0.75), 0.35), Vector3.ZERO, Vector3.ONE, 32)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pring := Build.torus(_gas_giant, 125.0, 175.0, Build.glow(Color(0.95, 0.8, 0.7, 0.45), 0.3), Vector3.ZERO, Vector3(70, 20, 0))
	pring.scale = Vector3(1.0, 0.05, 1.0)
	pring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var veil := MeshInstance3D.new()
	var vm := CylinderMesh.new()
	vm.top_radius = 900.0
	vm.bottom_radius = 900.0
	vm.height = 70.0
	vm.radial_segments = 48
	vm.cap_top = false
	vm.cap_bottom = false
	veil.mesh = vm
	var vmat := ShaderMaterial.new()
	vmat.shader = _veil_shader()
	veil.material_override = vmat
	veil.position = Vector3(0, 40, 0)
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)
	# Wind-blown sand that follows the camera
	_sand = CPUParticles3D.new()
	_sand.amount = 260
	_sand.lifetime = 3.0
	_sand.preprocess = 3.0
	_sand.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sand.emission_box_extents = Vector3(30, 3, 30)
	_sand.direction = Vector3(1, 0.05, 0.3)
	_sand.spread = 12.0
	_sand.initial_velocity_min = 5.0
	_sand.initial_velocity_max = 9.0
	_sand.gravity = Vector3(0, -0.3, 0)
	_sand.scale_amount_min = 0.5
	_sand.scale_amount_max = 1.3
	var sq := QuadMesh.new()
	sq.size = Vector2(0.07, 0.05)
	_sand.mesh = sq
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.albedo_color = Color(1.0, 0.88, 0.65, 0.6)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sand.material_override = smat
	_sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sand)
	# Palms around the oasis and through town, plus a few lone ones out in the sand
	var trunks := []
	var fronds := []
	var palm_body := StaticBody3D.new()
	add_child(palm_body)
	var palm_spots := []
	for i in 22:
		var a := i * TAU / 22.0 + rng.randf_range(-0.1, 0.1)
		palm_spots.append(Dunes.OASIS + Vector2(cos(a), sin(a)) * rng.randf_range(12.0, 17.0))
	for i in 14:
		var a2 := i * TAU / 14.0 + rng.randf_range(-0.08, 0.08)
		var pp := Dunes.TOWN + Vector2(cos(a2), sin(a2)) * rng.randf_range(31.0, 36.0)
		if Dunes.path_distance(pp) > 4.0:
			palm_spots.append(pp)
	for i in 20:
		var x := rng.randf_range(-170, 170)
		var z := rng.randf_range(-40, 175)
		if _clear_ground(x, z, 6.0, 5.0):
			palm_spots.append(Vector2(x, z))
	for ps in palm_spots:
		var s := rng.randf_range(0.9, 1.4)
		var pos := Dunes.point(ps.x, ps.y, -0.2)
		Dunes.palm(trunks, fronds, pos, s, rng)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.35 * s
		cyl.height = 4.0 * s
		cs.shape = cyl
		cs.position = pos + Vector3(0, 2.0 * s, 0)
		palm_body.add_child(cs)
	var seg := CylinderMesh.new()
	seg.top_radius = 0.85
	seg.bottom_radius = 1.0
	seg.height = 1.0
	seg.radial_segments = 6
	Foliage.scatter(self, Foliage.palm_tree(), trunks, Foliage.make_material(0.0, 0.1))
	var frond := BoxMesh.new()
	frond.size = Vector3(1, 1, 1)
	# Red boulders, dry scrub and tall hoodoo stacks
	var rocks := []
	var rock_body := StaticBody3D.new()
	add_child(rock_body)
	for i in 110:
		var x2 := rng.randf_range(-185, 185)
		var z2 := rng.randf_range(-185, 185)
		if not _clear_ground(x2, z2, 4.0, 3.0):
			continue
		var s2 := rng.randf_range(0.7, 2.8)
		var p := Dunes.point(x2, z2, -s2 * 0.3)
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s2 * 1.3, s2 * 0.75, s2)), p))
		if s2 > 1.4:
			var cs2 := CollisionShape3D.new()
			var sph := SphereShape3D.new()
			sph.radius = s2 * 0.75
			cs2.shape = sph
			cs2.position = p
			rock_body.add_child(cs2)
	var rm := SphereMesh.new()
	rm.radius = 1.0
	rm.height = 2.0
	rm.radial_segments = 7
	rm.rings = 4
	Foliage.rocks(self, rocks, Color(0.86, 0.48, 0.34))
	var scrub := []
	for i in 260:
		var x3 := rng.randf_range(-180, 180)
		var z3 := rng.randf_range(-170, 185)
		if not _clear_ground(x3, z3, 2.0, 2.0):
			continue
		var s3 := rng.randf_range(0.3, 0.8)
		scrub.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s3, s3 * 0.6, s3)), Dunes.point(x3, z3, s3 * 0.2)))
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 6
	sm.rings = 3
	Dunes.multimesh(self, sm, scrub, Build.mat(Color(0.5, 0.52, 0.3), 0.95), false)
	var hoodoo_at := [Vector2(90, 110), Vector2(150, 40), Vector2(84, -30), Vector2(140, 120), Vector2(-160, 40), Vector2(-90, 20), Vector2(70, 140), Vector2(-150, -120), Vector2(100, -120), Vector2(-60, -60), Vector2(60, -40)]
	for hp in hoodoo_at:
		if not _clear_ground(hp.x, hp.y, 2.0, 4.0):
			continue
		_hoodoo(Dunes.point(hp.x, hp.y, -1.0), rng)

func _hoodoo(base: Vector3, rng: RandomNumberGenerator) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	body.global_position = base
	var h := rng.randf_range(10.0, 18.0)
	var r := rng.randf_range(2.2, 3.4)
	Build.cyl(body, r, h * 0.45, Dunes.m_redrock(), Vector3(0, h * 0.225, 0), Vector3.ZERO, r * 0.75, 8)
	Build.cyl(body, r * 0.75, h * 0.35, Build.mat(Color(0.85, 0.55, 0.36), 0.9), Vector3(0, h * 0.625, 0), Vector3.ZERO, r * 0.55, 8)
	Build.cyl(body, r * 1.1, h * 0.2, Build.mat(Color(0.6, 0.3, 0.2), 0.9), Vector3(0, h * 0.9, 0), Vector3(0, 0, rng.randf_range(-6, 6)), r * 0.9, 8)
	Build.collider_cyl(body, r, h, Vector3(0, h * 0.5, 0))

func _clear_ground(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	var p := Vector2(x, z)
	if Dunes.in_zone(p, zone_margin) or Dunes.path_distance(p) < path_margin:
		return false
	for v in Dunes.JAMMERS + Dunes.PUMPS + Dunes.MIRRORS + Dunes.RACE:
		if p.distance_to(v) < 9.0:
			return false
	if p.distance_to(Dunes.OASIS) < 18.0:
		return false
	return Dunes.height_at(x, z) < 16.0

func _veil_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
void fragment() {
	float wave = 0.5 + 0.5 * sin(UV.x * 120.0 + TIME * 0.4);
	float wave2 = 0.5 + 0.5 * sin(UV.x * 47.0 - TIME * 0.25);
	float fall = smoothstep(0.0, 0.5, UV.y) * (1.0 - smoothstep(0.5, 1.0, UV.y));
	ALBEDO = mix(vec3(0.55, 0.35, 0.9), vec3(0.3, 0.7, 1.0), wave2) * (0.2 + wave * 0.35) * fall * 0.45;
}
"""
	return s

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

## A thin glowing beam between two points (mirror light, tethers).
func _beam_between(a: Vector3, b: Vector3, color: Color, width := 0.25) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = width
	cm.bottom_radius = width
	cm.height = a.distance_to(b)
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = Build.glow(color, 3.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var dir := (b - a).normalized()
	mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), (a + b) * 0.5)
	return mi

# ================================================================== places
func _build_landing() -> void:
	var lp := Dunes.point(Dunes.LANDING.x, Dunes.LANDING.y)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	# A half-buried hull plate from the colony ship, and marker cairns toward town
	var plate := Build.box(self, Vector3(6.0, 3.0, 0.3), Build.mat(Color(0.6, 0.62, 0.66), 0.5, 0.7), Dunes.point(22, 140, 0.8), Vector3(-20, 35, 12))
	Build.label(plate, "WAYFARER", Vector3(0, 0.3, 0.2), Color(0.2, 0.25, 0.3), 70, false)
	for i in 5:
		var t := float(i) / 4.0
		var p := Vector2(4, 132).lerp(Vector2(-26, 98), t)
		Dunes.lamp(self, Dunes.point(p.x + 3.0, p.y), Color(1.0, 0.65, 0.3))

func _town_point(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Dunes.point(Dunes.TOWN.x + dx, Dunes.TOWN.y + dz, lift)

func _build_town() -> void:
	var houses := [
		["hall", -14.0, -18.0, Vector3(14, 6, 10), Color(0.25, 0.55, 0.78), "MEETING HALL"],
		["zara", 21.0, -6.0, Vector3(9, 4.5, 7), Color(0.95, 0.55, 0.2), "ZARA'S SPARK & SCRAP"],
		["post", -23.0, 2.0, Vector3(8, 4, 6), Color(0.78, 0.25, 0.3), "SALTREACH POST"],
		["tamsin", -16.0, 20.0, Vector3(9, 4, 7), Color(0.4, 0.66, 0.3), "HALE FARMSTEAD"],
		["home1", 24.0, 14.0, Vector3(6, 3.5, 5), Color(0.25, 0.6, 0.6), ""],
		["home2", 6.0, -26.0, Vector3(6, 3.5, 5), Color(0.75, 0.45, 0.6), ""],
		["home3", -27.0, -14.0, Vector3(6, 3.5, 5), Color(0.85, 0.7, 0.3), ""],
	]
	for h in houses:
		var dx: float = h[1]
		var dz: float = h[2]
		doors[h[0]] = Dunes.house(self, _town_point(dx, dz), atan2(-dx, -dz), h[3], h[4], h[5])
	# The town square: a well fed from the oasis, and the Wayfarer's bell
	var c := _town_point(0, 0)
	var well := StaticBody3D.new()
	add_child(well)
	well.global_position = c
	Build.cyl(well, 2.4, 0.9, Dunes.m_sandstone(), Vector3(0, 0.45, 0), Vector3.ZERO, -1.0, 20)
	Build.cyl(well, 2.0, 0.05, Build.mat(Color(0.25, 0.6, 0.65, 0.8), 0.05, 0.2), Vector3(0, 0.88, 0), Vector3.ZERO, -1.0, 20)
	Build.collider_cyl(well, 2.4, 0.9, Vector3(0, 0.45, 0))
	for side in [-1, 1]:
		Build.box(well, Vector3(0.25, 3.6, 0.25), Dunes.m_wood(), Vector3(1.9 * side, 1.8, 0))
	Build.box(well, Vector3(4.2, 0.3, 0.4), Dunes.m_wood(), Vector3(0, 3.6, 0))
	var bell := Build.cyl(well, 0.55, 0.8, Build.mat(Color(0.75, 0.55, 0.3), 0.3, 0.9), Vector3(0, 3.0, 0), Vector3.ZERO, 0.25, 14)
	bell.name = "Bell"
	Build.label(well, "SALTREACH", Vector3(0, 5.0, 0), Color(1.0, 0.85, 0.55), 64)
	_marker("town_square", c + Vector3.UP)
	# Market stalls
	var stall_root := Node3D.new()
	add_child(stall_root)
	var stall_cols := [Color(0.85, 0.3, 0.25), Color(0.3, 0.6, 0.85), Color(0.95, 0.75, 0.25), Color(0.45, 0.7, 0.35)]
	var stall_at := [Vector2(8, 6), Vector2(-8, 7), Vector2(10, -6), Vector2(-6, -8)]
	for i in 4:
		var sp := _town_point(stall_at[i].x, stall_at[i].y)
		Structures._stall(stall_root, sp, stall_cols[i], i % 2 == 0)
		stall_root.get_child(i).rotation.y = atan2(-stall_at[i].x, -stall_at[i].y)
	# Lamps round the edge of town, skipping the trails
	for i in 16:
		var a := i * TAU / 16.0
		var lp := Vector2(sin(a), cos(a)) * 30.0
		if Dunes.path_distance(Dunes.TOWN + lp) < 5.0:
			continue
		Dunes.lamp(self, _town_point(lp.x, lp.y), Color(1.0, 0.7, 0.4))
	# Pens and crates
	var rng := RandomNumberGenerator.new()
	rng.seed = 315
	for i in 9:
		var a2 := rng.randf() * TAU
		var r := rng.randf_range(11.0, 26.0)
		var cp := _town_point(sin(a2) * r, cos(a2) * r)
		var near := false
		for k in doors:
			if cp.distance_to(doors[k]) < 5.0:
				near = true
		if near or Dunes.path_distance(Vector2(cp.x, cp.z)) < 3.0:
			continue
		Dunes.crate(self, cp, rng.randf() * 90.0, false)
	_marker("town_gate", Dunes.point(-32, 94, 1.0))

func _build_outskirts() -> void:
	# Signal jammers
	for i in 3:
		var j2: Vector2 = Dunes.JAMMERS[i]
		var g := ShieldGenerator.new()
		g.label_text = "SIGNAL JAMMER"
		add_child(g)
		g.global_position = Dunes.point(j2.x, j2.y)
		var idx := i
		g.destroyed.connect(func(_g): _on_jammer_destroyed(idx))
		jammers.append(g)
		# A dish and a Krell crate beside each one
		var dish := Build.sphere(self, 1.0, Dunes.m_metal(), Dunes.point(j2.x + 2.5, j2.y, 2.6), Vector3(0.3, 1, 1), 12)
		dish.rotation_degrees = Vector3(0, 0, -25)
		Build.cyl(self, 0.12, 2.4, Dunes.m_dark(), Dunes.point(j2.x + 2.5, j2.y, 1.2))
		Dunes.crate(self, Dunes.point(j2.x - 2.5, j2.y + 1.5), 20.0)
	_marker("jammer", jammers[0].global_position + Vector3.UP * 3.5)
	# Tamsin's wind pumps
	for i in 3:
		var p2: Vector2 = Dunes.PUMPS[i]
		var root := Dunes.pump(self, Dunes.point(p2.x, p2.y))
		root.rotation.y = 0.6 + i * 1.1
		pumps.append(root)
		var idx2 := i
		var at := root.global_position + root.global_transform.basis * Vector3(0, 0.8, 1.8)
		Interactable.create(self, at, "Repair the pump governor", func(): _fix_pump(idx2), 2.8, func():
			return Game.at_stage("dry_spell", 0) and not Game.flags.has("pump_%d" % idx2))
		# Dry irrigation channels running back toward the farm
		for k in 4:
			var cp := p2.lerp(Dunes.TOWN, 0.06 + k * 0.05)
			Build.box(self, Vector3(0.9, 0.15, 3.0), Dunes.m_adobe_dark(), Dunes.point(cp.x, cp.y, 0.05), Vector3(0, rad_to_deg(atan2(Dunes.TOWN.x - p2.x, Dunes.TOWN.y - p2.y)), 0))
	_marker("pump", pumps[0].global_position + Vector3.UP * 8.5)
	# Courier rings to the lookout, and the lookout post itself
	for i in Dunes.RACE.size():
		var r2: Vector2 = Dunes.RACE[i]
		var nxt: Vector2 = Dunes.RACE[min(i + 1, Dunes.RACE.size() - 1)]
		var prv: Vector2 = Dunes.RACE[max(i - 1, 0)] if i > 0 else Vector2(-70, 70)
		var dir := (nxt - prv).normalized()
		var ring := Dunes.race_ring(self, Dunes.point(r2.x, r2.y), atan2(dir.x, dir.y))
		ring.visible = false
		rings.append(ring)
	var lk := Dunes.point(Dunes.LOOKOUT.x, Dunes.LOOKOUT.y)
	var tower := StaticBody3D.new()
	add_child(tower)
	tower.global_position = lk + Vector3(-4, 0, -4)
	for i in 4:
		var a := i * TAU / 4.0 + PI * 0.25
		Build.box(tower, Vector3(0.3, 8.0, 0.3), Dunes.m_wood(), Vector3(cos(a) * 1.6, 4.0, sin(a) * 1.6))
	Build.box(tower, Vector3(4.2, 0.3, 4.2), Dunes.m_wood(), Vector3(0, 8.0, 0))
	Build.box(tower, Vector3(4.4, 1.0, 4.4), Dunes.m_adobe(), Vector3(0, 8.6, 0))
	var canopy := Build.box(tower, Vector3(4.6, 0.08, 4.6), Dunes.m_cloth(Color(0.85, 0.3, 0.25)), Vector3(0, 10.6, 0), Vector3(0, 0, 6))
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Build.collider_box(tower, Vector3(3.6, 8.0, 3.6), Vector3(0, 4.0, 0))
	Build.label(tower, "THE LOOKOUT", Vector3(0, 12.0, 0), Color(1.0, 0.8, 0.5), 52)
	_marker("lookout", lk + Vector3.UP)

func _rp(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, Dunes.RUINS_H + lift, z)

const SAND := Color(0.82, 0.69, 0.51)

func _build_ruins() -> void:
	# The ruin gate at the top of the canyon: two great pylons and a fallen lintel
	var g := Dunes.point(Dunes.RUINS_GATE.x, Dunes.RUINS_GATE.y)
	for side in [-1, 1]:
		Models.place(self, "ruins/gate_tower", g + Vector3(7.0 * side, -0.2, 0), 0.0, 1.0, {"glyph_stone": SAND, "rock_stone": SAND.lightened(0.1)})
		var solid := StaticBody3D.new()
		add_child(solid)
		solid.global_position = g + Vector3(7.0 * side, 0, 0)
		Build.collider_box(solid, Vector3(3.0, 12.0, 3.0), Vector3(0, 6.0, 0))
	Build.solid_box(self, Vector3(14.0, 1.6, 2.4), Dunes.m_sandstone(), g + Vector3(3.0, 0.8, -6.0), Vector3(0, 25, 8))
	Build.label(self, "THE SUNSPIRE", g + Vector3(0, 13.5, 0), Color(1.0, 0.85, 0.5), 72)
	_marker("ruins_gate", g + Vector3.UP)
	# An avenue of pillars up to the plaza
	for k in 5:
		var z := -66.0 - k * 7.0
		for side in [-1, 1]:
			Dunes.ruin_pillar(self, _rp(8.0 * side, z), 9.0, (k + (1 if side > 0 else 0)) % 3 == 2)
	# Scattered fallen blocks, broken walls and half-buried statues
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	for i in 26:
		var p := Vector2(rng.randf_range(-40, 40), rng.randf_range(-138, -62))
		var clear: bool = abs(p.x) > 11.0 and p.distance_to(Dunes.PLAZA) > 25.0 and p.distance_to(Dunes.CAMP) > 20.0
		for m in Dunes.MIRRORS:
			if p.distance_to(m) < 8.0:
				clear = false
		if not clear:
			continue
		if i % 3 == 0:
			Dunes.ruin_pillar(self, _rp(p.x, p.y), rng.randf_range(5.0, 10.0), true)
		else:
			var s := Vector3(rng.randf_range(1.5, 4.0), rng.randf_range(0.8, 2.5), rng.randf_range(1.5, 3.0))
			var lump := StaticBody3D.new()
			add_child(lump)
			lump.global_position = _rp(p.x, p.y, s.y * 0.4)
			lump.rotation_degrees = Vector3(rng.randf_range(-8, 8), rng.randf() * 90.0, rng.randf_range(-8, 8))
			Models.place(lump, "ruins/block", Vector3.ZERO, 0.0, s / Vector3(2.7, 1.64, 2.0), {"glyph_stone": SAND})
			Build.collider_box(lump, s, Vector3.ZERO)
	for w in [[Vector2(-30, -110), 0.0], [Vector2(30, -112), 90.0], [Vector2(-22, -72), 70.0]]:
		var wp: Vector2 = w[0]
		Models.place(self, "ruins/wall_run", _rp(wp.x, wp.y, -0.1), w[1], 1.0, {"glyph_stone": SAND})
		var ws := StaticBody3D.new()
		add_child(ws)
		ws.global_position = _rp(wp.x, wp.y)
		ws.rotation_degrees.y = w[1]
		Build.collider_box(ws, Vector3(12.0, 3.5, 1.2), Vector3(0, 1.75, 0))
	Models.place(self, "ruins/colossus_head", _rp(-18, -64, -1.35), 40.0, 1.25, {"glyph_stone": SAND})
	var hb := StaticBody3D.new()
	add_child(hb)
	hb.global_position = _rp(-18, -64, 0.9)
	Build.collider_cyl(hb, 2.0, 4.2, Vector3.ZERO)
	# Sun mirrors
	for i in 3:
		var m2: Vector2 = Dunes.MIRRORS[i]
		var parts := Dunes.mirror(self, _rp(m2.x, m2.y))
		var pivot: Node3D = parts[1]
		pivot.rotation = Vector3(0.6, i * 2.1, 0)
		mirrors.append({"root": parts[0], "pivot": pivot, "beam": null})
		var idx := i
		var lever_p := _rp(m2.x, m2.y + 5.2)
		var lever := StaticBody3D.new()
		add_child(lever)
		lever.global_position = lever_p
		Build.cyl(lever, 0.4, 1.0, Dunes.m_sandstone(), Vector3(0, 0.5, 0))
		Build.box(lever, Vector3(0.7, 0.12, 0.5), Dunes.m_gold(), Vector3(0, 1.05, 0))
		Build.collider_cyl(lever, 0.4, 1.0, Vector3(0, 0.5, 0))
		Interactable.create(self, lever_p + Vector3(0, 1.0, 0), "Turn the sun mirror toward the Engine", func(): _turn_mirror(idx), 2.8, func():
			return Game.at_stage("sunspire", 2) and not Game.flags.has("mirror_%d" % idx))
	_marker("mirror", mirrors[0]["root"].global_position + Vector3.UP * 8.0)
	# The Krell forward camp
	var cc := _rp(Dunes.CAMP.x, Dunes.CAMP.y)
	var huts := [[Vector3(-9, 0, -6), 60.0], [Vector3(8, 0, -9), -30.0], [Vector3(10, 0, 6), -110.0]]
	for h in huts:
		var hp: Vector3 = h[0]
		Dunes.krell_hut(self, cc + hp, deg_to_rad(h[1]))
	for f in [[Vector3(-12, 0, 8), 140.0], [Vector3(12, 0, -14), -40.0]]:
		Glacier.floodlight(self, cc + f[0], deg_to_rad(f[1]))
	for i in 9:
		var cp := cc + Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12))
		if cp.distance_to(cc) < 4.0:
			continue
		Dunes.crate(self, cp, rng.randf() * 90.0)
	var mast := StaticBody3D.new()
	add_child(mast)
	mast.global_position = cc
	Build.cyl(mast, 0.9, 0.4, Dunes.m_dark(), Vector3(0, 0.2, 0))
	Build.cyl(mast, 0.15, 9.0, Dunes.m_metal(), Vector3(0, 4.5, 0))
	Build.box(mast, Vector3(2.4, 1.4, 0.05), Dunes.m_krell(), Vector3(1.25, 7.6, 0))
	Build.sphere(mast, 0.2, Build.glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(0, 9.1, 0), Vector3.ONE, 8)
	Build.collider_cyl(mast, 0.3, 9.0, Vector3(0, 4.5, 0))
	Build.label(self, "KRELL CONSOLIDATED  -  FORWARD CAMP V", cc + Vector3(0, 11.0, 0), Color(1.0, 0.8, 0.3), 52)
	_marker("camp", cc + Vector3.UP)

func _build_plaza() -> void:
	var pc := _rp(Dunes.PLAZA.x, Dunes.PLAZA.y)
	var gold := Dunes.m_gold()
	Build.cyl(self, 19.5, 0.12, Build.mat(Color(0.86, 0.76, 0.6), 0.6, 0.0, 0.0, "slabs"), pc + Vector3(0, 0.04, 0), Vector3.ZERO, -1.0, 56)
	Build.torus(self, 18.6, 19.2, gold, pc + Vector3(0, 0.11, 0))
	Build.torus(self, 4.4, 5.0, gold, pc + Vector3(0, 0.11, 0))
	for i in 12:
		var a := i * TAU / 12.0
		Build.box(self, Vector3(0.4, 0.06, 13.0), gold, pc + Vector3(sin(a) * 11.5, 0.12, cos(a) * 11.5), Vector3(0, rad_to_deg(a), 0))
	# The ring wall, open to the south (the avenue) and the north (the Engine)
	for i in 20:
		var a2 := i * TAU / 20.0
		if abs(wrapf(a2, -PI, PI)) < 0.2 or abs(wrapf(a2 - PI, -PI, PI)) < 0.2:
			continue
		var dir := Vector3(sin(a2), 0, cos(a2))
		var bay := StaticBody3D.new()
		add_child(bay)
		bay.global_position = pc + dir * 21.0
		bay.rotation.y = a2 + PI
		Models.place(bay, "outlands/sun_wall", Vector3.ZERO, 0.0, 1.0, {"glyph_stone": Color(0.8, 0.66, 0.47)})
		Build.collider_box(bay, Vector3(6.8, 7.2, 1.4), Vector3(0, 3.6, 0))
		if i % 2 == 1:
			Build.light(self, pc + dir * 18.0 + Vector3(0, 6.0, 0), Color(1.0, 0.8, 0.5), 1.0, 12.0)
	for side in [-1, 1]:
		for gz in [21.0, -21.0]:
			var post := StaticBody3D.new()
			add_child(post)
			post.global_position = pc + Vector3(4.3 * side, 0, gz)
			Models.place(post, "ruins/gate_tower", Vector3.ZERO, 0.0, 0.8, {"glyph_stone": Color(0.8, 0.66, 0.47)})
			Build.collider_box(post, Vector3(2.8, 10.0, 2.8), Vector3(0, 5.0, 0))
	for k in ["south", "north"]:
		var z2 := 21.0 if k == "south" else -21.0
		var b := Build.solid_box(self, Vector3(5.6, 7.0, 0.6), Build.glow(Color(1.0, 0.7, 0.3, 0.55), 1.3), pc + Vector3(0, 3.5, z2))
		for c in b.get_children():
			if c is MeshInstance3D:
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		barriers[k] = b
	_marker("plaza", pc + Vector3(0, 1.0, 21.0))
	engine = Dunes.engine(self, _rp(Dunes.ENGINE.x, Dunes.ENGINE.y))
	engine["centre"] = pc
	_marker("engine_top", engine["top"] + Vector3(0, 1.0, 1.5))

func _set_barrier(k: String, closed: bool) -> void:
	var b: StaticBody3D = barriers[k]
	b.visible = closed
	b.collision_layer = 1 if closed else 0

func _set_engine(on: bool) -> void:
	engine["beam"].visible = on
	engine["core"].material_override = Build.glow(Color(1.0, 0.66, 0.2), 3.2) if on else null
	engine["light"].light_energy = 4.0 if on else 0.6

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = doors[key]
	var c := _town_point(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.3
	p.y = Dunes.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _build_npcs() -> void:
	var at: Array
	at = _door_npc("hall", 2.6)
	npcs["oduya"] = NPC.create(self, "oduya", "Neve Oduya", "Elder of Saltreach", at[0], at[1],
		_style(Color(0.42, 0.29, 0.22), Color(0.88, 0.88, 0.86), "bun", Color(0.25, 0.5, 0.75), Color(0.95, 0.85, 0.6), Color(0.3, 0.28, 0.3), {"scale": 1.0}), _talk_oduya)
	at = _door_npc("zara", 2.3)
	npcs["zara"] = NPC.create(self, "zara", "Zara Okafor", "Tinkerer", at[0], at[1],
		_style(Color(0.5, 0.34, 0.25), Color(0.1, 0.08, 0.07), "short", Color(0.9, 0.5, 0.2), Color(0.25, 0.25, 0.28), Color(0.3, 0.3, 0.32), {"hat": "goggles", "gloves": Color(0.25, 0.2, 0.15)}), _talk_zara)
	at = _door_npc("tamsin", 2.3)
	npcs["tamsin"] = NPC.create(self, "tamsin", "Tamsin Hale", "Farmer", at[0], at[1],
		_style(Color(0.88, 0.7, 0.55), Color(0.75, 0.42, 0.2), "long", Color(0.4, 0.6, 0.3), Color(0.85, 0.8, 0.65), Color(0.4, 0.32, 0.22), {"hat": "ranger"}), _talk_tamsin)
	at = _door_npc("post", 2.3)
	npcs["matteo"] = NPC.create(self, "matteo", "Matteo Reyes", "Mail Rider", at[0], at[1],
		_style(Color(0.75, 0.55, 0.42), Color(0.2, 0.14, 0.1), "short", Color(0.78, 0.25, 0.3), Color(0.9, 0.85, 0.75), Color(0.28, 0.3, 0.4), {"hat": "cap", "stubble": true}), _talk_matteo)
	at = _door_npc("hall", -2.6)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", ship_root.global_position + Vector3(4, 0, -6), 180.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	var lk := Dunes.point(Dunes.LOOKOUT.x + 3.0, Dunes.LOOKOUT.y - 1.0)
	npcs["wren"] = NPC.create(self, "wren", "Wren", "Lookout", lk, 160.0,
		_style(Color(0.66, 0.48, 0.38), Color(0.3, 0.2, 0.12), "bun", Color(0.6, 0.45, 0.3), Color(0.85, 0.3, 0.25), Color(0.35, 0.3, 0.25), {"hat": "goggles"}), _talk_wren)
	for id in ["oduya", "zara", "tamsin", "matteo", "ilsa", "wren"]:
		markers["npc_" + id] = npcs[id]
	markers["race_start"] = npcs["matteo"]
	npcs["oduya"].marker_check = func(): return "!" if Game.at_stage("far_side", 1) or Game.at_stage("dead_air", 2) else ""
	npcs["zara"].marker_check = func(): return "!" if Game.at_stage("dead_air", 0) else ""
	npcs["ilsa"].marker_check = func(): return "!" if Game.at_stage("hostile_director", 1) else ""
	npcs["tamsin"].marker_check = func():
		if not Game.quests.has("dry_spell"): return "!"
		if Game.at_stage("dry_spell", 1): return "?"
		return ""
	npcs["matteo"].marker_check = func():
		if not Game.quests.has("express"): return "!"
		if Game.at_stage("express", 1): return "?"
		return ""
	var folk := [
		["Amara", Color(0.45, 0.31, 0.24), Color(0.85, 0.35, 0.3), -6.0, 10.0, "My great-great-great-grandmother flew the Wayfarer. Well. She was the cook. But she flew it in spirit."],
		["Joss", Color(0.82, 0.64, 0.5), Color(0.3, 0.5, 0.8), 9.0, -10.0, "The men in yellow said 'pre-existing tenants'. I've been called worse. Not much worse."],
		["Pell", Color(0.6, 0.44, 0.34), Color(0.55, 0.6, 0.3), 12.0, 8.0, "Sand gets in everything. The bread. The beds. My grandfather's ashes. Mostly the bread."],
		["Ines", Color(0.9, 0.74, 0.62), Color(0.7, 0.35, 0.65), -12.0, -6.0, "You came through the Veil? On purpose? We've spent three hundred years thinking that was impossible."],
		["Bram", Color(0.35, 0.25, 0.2), Color(0.85, 0.6, 0.25), 4.0, 14.0, "Watch the dune sea east of here. Duneborers. You see the sand ripple, you run the other way."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[5]
		var style := _style(f[1], Color(0.12, 0.09, 0.07), ["short", "long", "bun"][randi() % 3], f[2], f[2].darkened(0.3), Color(0.35, 0.3, 0.26), {"hat": ["ranger", "", "cap"][randi() % 3]})
		var npc := NPC.create(self, nm.to_lower(), nm, "", _town_point(f[3], f[4]), randf() * 360.0, style, func():
			_talk([[nm, line]]))
		npc.wander = true

func _move_npc(id: String, p: Vector3, yaw_deg: float) -> void:
	var n: NPC = npcs[id]
	n.position = p
	n._home = p
	n._target = p
	n._base_yaw = deg_to_rad(yaw_deg)
	n.model.rotation.y = n._base_yaw

func _ilsa_by_hall() -> void:
	var at := _door_npc("hall", -2.6)
	_move_npc("ilsa", at[0], at[1])

func _ilsa_at_ship() -> void:
	_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)

func _ilsa_at_engine() -> void:
	_move_npc("ilsa", engine["top"] + Vector3(1.5, 0, 1.5), 180.0)

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		# The dune sea
		["duneborer", Vector2(84, 96), false], ["duneborer", Vector2(100, 60), false], ["duneborer", Vector2(140, 92), false],
		["duneborer", Vector2(96, 20), false], ["duneborer", Vector2(120, 30), false], ["duneborer", Vector2(150, 10), true],
		# Jammer crews
		["trooper", Vector2(112, 84), false], ["trooper", Vector2(124, 72), false], ["hornet", Vector2(118, 70), false],
		["trooper", Vector2(120, -22), false], ["scrapper", Vector2(132, -8), false], ["trooper", Vector2(118, -10), true],
		["trooper", Vector2(-116, -8), false], ["trooper", Vector2(-128, 4), false], ["hornet", Vector2(-120, -10), false], ["scrapper", Vector2(-114, 6), false],
		# Around the farm pumps
		["duneborer", Vector2(-110, 116), false], ["duneborer", Vector2(-148, 90), false], ["duneborer", Vector2(-72, 146), false],
		# The canyon trail
		["trooper", Vector2(-24, 8), false], ["scrapper", Vector2(-16, 0), false], ["trooper", Vector2(-6, -24), false], ["hornet", Vector2(-2, -32), false],
		["trooper", Vector2(0, -46), false], ["trooper", Vector2(10, -48), false],
		# The ruins
		["trooper", Vector2(-24, -84), false], ["trooper", Vector2(24, -74), false], ["hornet", Vector2(-6, -92), false], ["scrapper", Vector2(-30, -96), false],
	]
	for s in packs:
		var p2: Vector2 = s[1]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var nm := ""
		if s[2]:
			nm = "Duneborer Matriarch" if s[0] == "duneborer" else "Krell Sergeant"
		var e := Enemy.create(s[0], Dunes.point(p2.x, p2.y, lift), s[2], nm)
		e.aggro_range = 18.0
		add_child(e)
	if not (Game.is_quest_done("sunspire") or Game.quest_stage("sunspire") >= 2):
		_spawn_camp()
	if not Game.is_quest_done("hostile_director") and Game.quest_stage("hostile_director") <= 0:
		_spawn_juggernaut()

func _spawn_camp() -> void:
	var cc := _rp(Dunes.CAMP.x, Dunes.CAMP.y)
	var garrison := [
		["trooper", Vector3(-6, 0, 4), false], ["trooper", Vector3(6, 0, 2), false], ["trooper", Vector3(0, 0, -8), false],
		["scrapper", Vector3(-4, 0, -4), false], ["hornet", Vector3(4, 5, -4), false], ["bruiser", Vector3(2, 0, 6), true],
	]
	_camp_alive.clear()
	for g in garrison:
		var off: Vector3 = g[1]
		var p := cc + Vector3(off.x, 0.4 if g[0] != "hornet" else 5.0, off.z)
		var e := Enemy.create(g[0], p, g[2], "Krell Quartermaster" if g[2] else "")
		e.aggro_range = 20.0
		add_child(e)
		e.defeated.connect(_on_camp_enemy_down)
		_camp_alive.append(e)

func _spawn_juggernaut() -> void:
	var pc := _rp(Dunes.PLAZA.x, Dunes.PLAZA.y)
	juggernaut = Juggernaut.new()
	juggernaut.arena_center = pc
	juggernaut.arena_radius = Dunes.PLAZA_R
	add_child(juggernaut)
	juggernaut.global_position = pc + Vector3(0, 0, -6)
	juggernaut.spawn_drones(3)
	juggernaut.defeated.connect(_on_juggernaut_defeated)
	juggernaut.phase_changed.connect(_on_juggernaut_phase)
	juggernaut.call_reinforcements.connect(_on_juggernaut_reinforcements)
	markers["vance"] = juggernaut

func _build_pickups() -> void:
	var pads_at := {
		"pad_s_landing": Dunes.point(20, 137, 0.6), "pad_s_town": _town_point(-6, -10, 0.6),
		"pad_s_camp": _rp(Dunes.CAMP.x + 3, Dunes.CAMP.y - 3, 0.6), "pad_s_engine": _rp(4, -143, 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for j in Dunes.JAMMERS:
		Pickup.place(self, Dunes.point(j.x - 4.0, j.y - 3.0, 0.6), "health", 25)
	for s in [[Vector2(-30, 30), "bolts"], [Vector2(-8, -36), "health"], [Vector2(40, 52), "health"], [Vector2(92, 70), "bolts"],
			[Vector2(-128, -70), "health"], [Vector2(-90, 120), "bolts"], [Vector2(8, -60), "health"], [Vector2(-6, -60), "bolts"]]:
		Pickup.place(self, Dunes.point(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)
	for s in [[_rp(-14, -110, 0.6), "health"], [_rp(14, -110, 0.6), "bolts"], [_rp(-14, -134, 0.6), "health"], [_rp(14, -134, 0.6), "bolts"], [_rp(0, -96, 0.6), "health"]]:
		Pickup.place(self, s[0], s[1], 25 if s[1] == "health" else 4)

func _build_player() -> void:
	player = Player.new()
	var start := Dunes.point(Dunes.LANDING.x, Dunes.LANDING.y - 11.0, 0.5)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_s"):
		var cp: Array = Game.flags["checkpoint_s"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = max(pos.y, Dunes.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "ZARA'S SPARK & SCRAP"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["town_gate"].global_position, 12.0, _on_reach_town],
		[markers["ruins_gate"].global_position, 12.0, _on_reach_ruins],
		[engine["centre"], 14.0, _on_enter_plaza],
		[markers["camp"].global_position, 22.0, _on_near_camp],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing site", Dunes.LANDING], ["Saltreach", Dunes.TOWN], ["Oasis", Dunes.OASIS], ["The Sunspire", Dunes.RUINS_GATE],
		["Krell camp", Dunes.CAMP], ["Sun Engine", Dunes.ENGINE], ["The Lookout", Dunes.LOOKOUT], ["Dune sea", Vector2(110, 50)]]
	return {"title": "SOLENNE  -  THE SALTREACH BASIN", "half": Dunes.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Dunes.height_at(x, z)
	var c := Dunes.ground_color(x, z, h, Dunes.path_distance(Vector2(x, z)))
	if Vector2(x, z).distance_to(Dunes.OASIS) < 10.0:
		c = Color(0.25, 0.6, 0.65)
	return c.darkened(clamp((h - 6.0) / 50.0, 0.0, 0.4))

# ================================================================== state
func _restore_state() -> void:
	for i in 3:
		if Game.flags.has("jammer_%d" % i):
			jammers[i].set_broken(true)
		if Game.flags.has("pump_%d" % i):
			_pump_running(i)
		if Game.flags.has("mirror_%d" % i):
			_aim_mirror(i, false)
	if Game.at_stage("sunspire", 1):
		Game.quests["sunspire"]["counter"] = 0
	var boss_beaten := Game.is_quest_done("hostile_director") or Game.quest_stage("hostile_director") >= 1
	_set_barrier("south", not (Game.quest_stage("sunspire") >= 3 or Game.is_quest_done("sunspire") or boss_beaten))
	_set_barrier("north", not boss_beaten)
	_set_engine(Game.flags.has("engine_on"))
	if Game.is_quest_done("hostile_director") or Game.quest_stage("hostile_director") >= 2:
		_ilsa_at_ship()
	elif Game.quest_stage("hostile_director") == 1:
		_ilsa_at_engine()
	elif Game.quests.has("dead_air") or Game.quest_stage("far_side") >= 1:
		_ilsa_by_hall()
	var w := "seeker" if Game.weapons.has("seeker") else ("arc" if Game.weapons.has("arc") else ("blaster" if Game.weapons.has("blaster") else ""))
	player.equip(w)

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_s"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_sand.global_position = player.global_position + Vector3(-12, 1.5, 0)
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
		_check_area()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.dead and not _fight and not _racing:
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	for i in 3:
		if Game.flags.has("pump_%d" % i):
			pumps[i].get_node("Rotor").rotation.z += delta * 4.0
		else:
			pumps[i].get_node("Rotor").rotation.z += delta * 0.3 * sin(Time.get_ticks_msec() * 0.001 + i)
	var spin := delta * (1.0 if Game.flags.has("engine_on") else 0.12)
	(engine["rings"][0] as Node3D).rotate_object_local(Vector3.BACK, spin * 1.3)
	(engine["rings"][0] as Node3D).rotate_y(spin * 0.5)
	(engine["rings"][1] as Node3D).rotate_x(spin * 0.7)
	(engine["rings"][1] as Node3D).rotate_object_local(Vector3.UP, spin * 0.9)
	(engine["rings"][2] as Node3D).rotate_y(spin * -0.8)
	(engine["rings"][2] as Node3D).rotate_z(spin * 0.35)
	_gas_giant.rotation.y += delta * 0.003
	if _racing:
		_update_race(delta)
	if player.global_position.y < -40.0 and not player.dead:
		player.recover_from_fall(checkpoint, checkpoint_yaw)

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
	if p2.distance_to(Dunes.PLAZA) < 22.0:
		id = "plaza"
	elif p2.distance_to(Dunes.ENGINE) < 16.0:
		id = "engine"
	elif p2.distance_to(Dunes.CAMP) < 18.0:
		id = "camp"
	elif p.z < -56.0 and abs(p.x) < 50.0:
		id = "ruins"
	elif p2.distance_to(Dunes.TOWN) < 32.0:
		id = "town"
	elif p2.distance_to(Dunes.OASIS) < 18.0:
		id = "oasis"
	elif p2.distance_to(Dunes.LANDING) < 20.0:
		id = "landing"
	elif p2.distance_to(Dunes.LOOKOUT) < 14.0:
		id = "lookout"
	elif Dunes.in_dune_sea(p2):
		id = "dunes"
	elif p2.distance_to(Vector2(-104, 110)) < 45.0:
		id = "farm"
	if id != "" and id != _area:
		_area = id
		var names := {"plaza": "SUN ENGINE PLAZA", "engine": "THE SUN ENGINE", "camp": "KRELL FORWARD CAMP", "ruins": "THE SUNSPIRE\nRuins of the Veil-builders",
			"town": "SALTREACH", "oasis": "THE OASIS", "landing": "LANDING SITE\nSolenne", "lookout": "THE LOOKOUT", "dunes": "THE DUNE SEA", "farm": "HALE FARM"}
		if not _fight and not _racing:
			hud.show_area(names[id])
	elif id == "":
		_area = ""

func _update_dynamic_markers() -> void:
	for i in 3:
		if not jammers[i].broken:
			markers["jammer"].global_position = jammers[i].global_position + Vector3.UP * 3.5
			break
	for i in 3:
		if not Game.flags.has("pump_%d" % i):
			markers["pump"].global_position = pumps[i].global_position + Vector3.UP * 8.5
			break
	for i in 3:
		if not Game.flags.has("mirror_%d" % i):
			markers["mirror"].global_position = mirrors[i]["root"].global_position + Vector3.UP * 8.0
			break
	for e in _camp_alive:
		if is_instance_valid(e):
			markers["camp"].global_position = e.global_position + Vector3.UP * 2.5
			break

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["solenne_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 4\nBEYOND THE VEIL")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("SOLENNE\nThe far side")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Atmosphere's breathable. Forty-one degrees. Sand in places I didn't know I had."],
		["Ilsa", "Jax, look - that hull plate. It says Wayfarer. The colony ship that vanished three hundred years ago."],
		["Jax", "And those lights on the hill?"],
		["Pip", "A town. Population: lots. Also: Krell transponders. Also lots."],
		["Jax", "Vance didn't waste any time."],
		["Ilsa", "Then let's find out what he wants with these people. The town's just north-west, up the lamp trail."],
	], func():
		Game.quest_updated.emit("far_side")
		Game.notify.emit("Watch the sand: a duneborer's fin means it's hunting. Jump when the ground glows orange.", Color(1.0, 0.75, 0.4))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.quests.has("lane_seven"):
		opts.append(["Fly to Embrys.", func(): _travel("embrys")])
		if Game.quests.has("deep_water"):
			opts.append(["Fly to Oriel.", func(): _travel("oriel")])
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
	elif Game.at_stage("hostile_director", 2) or Game.is_quest_done("hostile_director"):
		opts.append(["Follow the Veil lanes.", _launch_solenne])
	opts.append(["Fly back to Tessaly.", func(): _travel("tessaly")])
	opts.append(["Fly back to Port Halcyon.", func(): _travel("halcyon")])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("hostile_director", 2) else "Ilsa's plotted the lanes. Fuel's full. Sand's... everywhere. Ready when you are."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(Dunes.point(Dunes.LANDING.x, Dunes.LANDING.y - 11.0, 0.5), PI)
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

func _launch_solenne() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("hostile_director"):
		Game.advance_quest("hostile_director")
	Game.location = "space"
	Game.flags["flight_leg"] = "solenne"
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

# ================================================================== The Far Side
func _on_reach_town() -> void:
	if not Game.at_stage("far_side", 0) or dialogue.active:
		return
	_set_checkpoint(markers["town_gate"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("far_side")
	_ilsa_by_hall()
	Game.say("Oduya", "Strangers, and not in yellow. Come to the meeting hall, both of you. Quickly, before the Krell patrol comes round.")

func _talk_oduya() -> void:
	if Game.at_stage("far_side", 1):
		_talk([
			["Oduya", "Neve Oduya. I speak for Saltreach, mostly because I'm the oldest and the loudest."],
			["Jax", "Jax Vega. Courier. This is Dr. Varn, and the drone is Pip."],
			["Pip", "Hello. I'm the brains."],
			["Oduya", "Our ancestors came on the Wayfarer. The Veil closed behind them and never opened. Three hundred years, we thought we were alone."],
			["Oduya", "Then five days ago, a man named Vance landed. Very polite. Very clean shoes. He called us 'pre-existing tenants'."],
			["Ilsa", "Director Vance. Krell's top man. He's after the Sun Engine - the Veil-builders' machine in the ruins north of here."],
			["Oduya", "The Sunspire. We don't go there. Now his people have ringed the town with jamming towers. Our caravans can't call home, and we can't see the Krell coming."],
			["Jax", "Then the towers come down first. Where do I start?"],
			["Oduya", "With Zara, at her workshop. If anyone can arm you for this, it's her. She once built a plough that fights back."],
		], func(): Game.advance_quest("far_side"))
		return
	if Game.at_stage("dead_air", 2):
		_talk([
			["Oduya", "Listen - the radio. Caravans calling in from the salt flats. All of them. All alive."],
			["Oduya", "You've given us our voices back, courier."],
			["Pip", "Incoming transmission. Krell frequency. It's... addressed to you, Jax."],
			["Vance", "(over comms) Mr. Vega. Korr's final report was most unflattering about you. Now I see why."],
			["Vance", "I'm at the Sun Engine. Come up and negotiate, like professionals. Or don't, and I'll take it anyway. Those are your options."],
			["Jax", "I've got a third one."],
			["Vance", "(over comms) Everyone does, at first."],
			["Oduya", "The canyon north of town climbs to the ruins. Go carefully. And Jax - give him one from Saltreach."],
		], func(): Game.advance_quest("dead_air"))
		return
	if Game.at_stage("dead_air", 0) or Game.at_stage("dead_air", 1):
		_talk([["Oduya", "Three towers: one out east in the dune sea, one on the south-east flats past the canyon, and one on the western ridge. Zara will help."]])
		return
	if Game.is_quest_done("hostile_director") or Game.quest_stage("hostile_director") >= 1:
		_talk([["Oduya", ["Vance ran. The Engine sings. The children are calling you 'the courier who fell out of the sky'. You didn't. They don't care.", "Saltreach will remember this. We're very good at remembering. It's in the name.", "If you find other lost ships out there, tell them Saltreach has room. And bread. Sandy bread."].pick_random()]])
		return
	_talk([["Oduya", ["The Engine's been silent since before the Wayfarer came. Our stories say it used to hum at dawn.", "Vance's people take water from the oasis without asking. Water. On Solenne.", "Be careful at the Sunspire. Nobody who climbs it ever comes back the same. Mostly sunburned."].pick_random()]])

# ================================================================== Dead Air
func _talk_zara() -> void:
	if Game.at_stage("dead_air", 0):
		_talk([
			["Zara", "So you're the courier. Neve said you'd be taller. Doesn't matter. Hold out your hand."],
			["Zara", "Seeker Swarm. Four smart rockets per pull. They lock onto anything that flies or hums - drones, hornets, jammers, the lot."],
			["Jax", "Where'd you get the parts?"],
			["Zara", "Krell supply crate fell off a truck. I helped it fall. Don't tell Neve."],
			["Zara", "Three jammers. East out in the dune sea, south-east on the flats, west on the ridge. Blow them up good and loud."],
		], func():
			Game.give_weapon("seeker")
			player.equip("seeker")
			player._update_weapon_visibility()
			Sfx.play("pickup")
			Game.notify.emit("Got the Seeker Swarm  (6)  -  four homing rockets per shot", Color(0.3, 1.0, 0.8))
			Game.advance_quest("dead_air")
			var have := 0
			for k in 3:
				if Game.flags.has("jammer_%d" % k):
					have += 1
			if have > 0:
				Game.quests["dead_air"]["counter"] = have
				if have >= 3:
					Game.advance_quest("dead_air"))
		return
	_talk([
		["Zara", ["Spark & Scrap. If it's broken, I fix it. If it isn't, I improve it until it is.", "Those Krell jammers? Gorgeous engineering. Shame about the owners.", "Seekers love anything with a power cell. Point them at the sky and let them choose."].pick_random()],
		_choice([
			["Show me what you've got.", func(): menus.open("shop")],
			["Just browsing.", func(): pass],
		]),
	])

func _on_jammer_destroyed(i: int) -> void:
	Game.flags["jammer_%d" % i] = true
	var left := 0
	for j in jammers:
		if not j.broken:
			left += 1
	if Game.at_stage("dead_air", 1):
		Game.add_quest_counter("dead_air")
	if left == 0:
		Game.say("Pip", "Last jammer's down! Saltreach can hear again. Let's tell Oduya.")
	else:
		Game.say("Pip", ["Jammer down! %d left.", "That one's scrap. %d more to go."][randi() % 2] % left)

# ================================================================== The Sunspire
func _on_reach_ruins() -> void:
	if not Game.at_stage("sunspire", 0) or dialogue.active:
		return
	_set_checkpoint(markers["ruins_gate"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("sunspire")
	var down := CAMP_SIZE - _alive_camp()
	if down > 0:
		Game.quests["sunspire"]["counter"] = down
		if down >= CAMP_SIZE:
			Game.advance_quest("sunspire")
			_after_camp()
			return
	Game.say("Ilsa", "(over comms) Jax, those ruins - it's a whole city. And there's a Krell camp on the east terrace. Clear it out before they flank you.")

func _alive_camp() -> int:
	var n := 0
	for e in _camp_alive:
		if is_instance_valid(e) and not e.get("_dead"):
			n += 1
	return n

func _on_near_camp() -> void:
	if Game.flags.has("camp_seen") or _alive_camp() == 0:
		return
	Game.flags["camp_seen"] = true
	Sfx.set_music("battle")
	Game.say("Krell PA", "Perimeter breach. All forward units engage. Director Vance is not to be interrupted.")

func _on_camp_enemy_down(e: Enemy) -> void:
	_camp_alive.erase(e)
	if Game.at_stage("sunspire", 1):
		Game.add_quest_counter("sunspire")
		if Game.at_stage("sunspire", 2):
			_after_camp()
	if _camp_alive.is_empty():
		Sfx.set_music("desert")

func _after_camp() -> void:
	Sfx.set_music("desert")
	_talk([
		["Pip", "Camp's clear. And look at the big pyramid at the top of the ruins - that's the Sun Engine. There's a force wall round its plaza."],
		["Ilsa", "(over comms) The sun mirrors! Three of them around the ruins. They feed the Engine. Turn them to face it and the plaza seal should drop."],
		["Jax", "Three mirrors. Got it."],
	])

func _turn_mirror(i: int) -> void:
	Game.flags["mirror_%d" % i] = true
	_aim_mirror(i, true)
	Sfx.play("objective")
	Sfx.play("crystal", -2.0, 0.8)
	Game.add_quest_counter("sunspire")
	var have := 0
	for k in 3:
		if Game.flags.has("mirror_%d" % k):
			have += 1
	Game.notify.emit("Sun mirror aligned  (%d / 3)" % have, Color(1.0, 0.85, 0.4))
	if have >= 3:
		_set_barrier("south", false)
		FX.ring(barriers["south"].global_position, Color(1.0, 0.8, 0.4), 8.0, 0.6)
		Sfx.play("shield", 0.0, 0.5)
		Game.say("Ilsa", "(over comms) All three! The plaza seal's down. Jax - something huge is moving in there.")

func _aim_mirror(i: int, animate: bool) -> void:
	var m: Dictionary = mirrors[i]
	var pivot: Node3D = m["pivot"]
	var core: Vector3 = engine["core"].global_position
	var dir := core - pivot.global_position
	var target := Vector3(-atan2(dir.y, Vector2(dir.x, dir.z).length()), atan2(dir.x, dir.z), 0)
	var make_beam := func():
		if m["beam"] == null:
			m["beam"] = _beam_between(pivot.global_position, core, Color(1.0, 0.85, 0.45, 0.7), 0.22)
		FX.flash(pivot.global_position, Color(1.0, 0.9, 0.5), 2.0, 0.3)
	if animate:
		var t := create_tween()
		t.tween_property(pivot, "rotation", target, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_callback(make_beam)
	else:
		pivot.rotation = target
		make_beam.call()

# ================================================================== Hostile Director
func _on_enter_plaza() -> void:
	if dialogue.active or _fight:
		return
	if Game.at_stage("sunspire", 3):
		Game.advance_quest("sunspire")
	if not Game.at_stage("hostile_director", 0) or juggernaut == null:
		return
	if Game.flags.has("vance_met"):
		_start_fight()
		return
	Game.flags["vance_met"] = true
	_set_barrier("south", true)
	_talk([
		["Vance", "Mr. Vega. Punctual. Korr never was."],
		["Jax", "Vance. Nice walker. Compensating for something?"],
		["Vance", "Overhead. Krell owns every route through the Veil the moment this Engine wakes. Every ship that passes, pays. Simple economics."],
		["Ilsa", "(over comms) Those people down there have lived here for three hundred years!"],
		["Vance", "And they'll keep living here. As tenants. I'm not a monster, doctor. I'm a businessman. The distinction matters to my shareholders."],
		["Jax", "Here's my counter-offer. You get back in your ship, and I don't put that walker through the Engine."],
		["Vance", "Noted. Rejected. Aegis drones - up."],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_barrier("south", true)
	_set_barrier("north", true)
	_set_checkpoint(_rp(Dunes.PLAZA.x, Dunes.PLAZA.y + 25.0, 0.5), PI)
	hud.show_area("DIRECTOR VANCE")
	Sfx.set_music("battle")
	juggernaut.activate()
	Game.notify.emit("Shoot down the aegis drones to drop its shield - the Seeker Swarm locks on. Jump the stomp shockwaves.", Color(1.0, 0.8, 0.4))

func _on_juggernaut_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Pip", "Shield's down! Hit the hull - and jump when it stomps!")
	elif phase == 3:
		Game.say("Vance", "Enough. Reinforcements, to the plaza. And relaunch the drones.")

func _on_juggernaut_reinforcements() -> void:
	var pc := _rp(Dunes.PLAZA.x, Dunes.PLAZA.y)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var kind := "hornet" if k == 3 else "trooper"
		var p := pc + Vector3(sin(a) * 15.0, 0.4 if kind != "hornet" else 5.0, cos(a) * 15.0)
		var e := Enemy.create(kind, p)
		e.aggro_range = 60.0
		add_child(e)
		e.active = true
		_reinforcements.append(e)
		FX.ring(p, Color(1.0, 0.7, 0.3), 2.5, 0.45)
		FX.explosion(p + Vector3.UP * 0.5, 1.5, Color(1.0, 0.7, 0.3))

func _on_juggernaut_defeated() -> void:
	_fight = false
	markers.erase("vance")
	var escape_from := juggernaut.cockpit_position()
	juggernaut = null
	Sfx.set_music("desert")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.explosion(e.global_position + Vector3.UP, 1.5, Color(1.0, 0.7, 0.3))
			e.queue_free()
	_reinforcements.clear()
	# Vance bails out in an escape pod
	var pod := Node3D.new()
	add_child(pod)
	pod.global_position = escape_from
	Build.sphere(pod, 0.9, Dunes.m_krell(), Vector3.ZERO, Vector3(1.0, 0.8, 1.4), 12)
	Build.sphere(pod, 0.5, Build.glow(Color(0.4, 0.85, 1.0, 0.8), 1.5), Vector3(0, 0.35, 0.4), Vector3.ONE, 10)
	var flame := Build.sphere(pod, 0.45, Build.glow(Color(1.0, 0.6, 0.2), 5.0), Vector3(0, -0.8, 0), Vector3(1, 1.6, 1), 8)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Sfx.play("engine", -2.0, 1.3)
	var t := create_tween()
	t.tween_property(pod, "global_position", escape_from + Vector3(0, 12, 0), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(pod, "global_position", escape_from + Vector3(220, 160, -260), 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(pod.queue_free)
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Vance", "(over comms) Well played, Mr. Vega. Krell writes off losses. It never writes off debts."],
		["Vance", "(over comms) The Engine only shows the way. The lanes beyond are long, and the Board has a very large fleet. Enjoy the view."],
		["Jax", "He's running."],
		["Pip", "He's running very fast. That pod's rated for orbit. We'll never catch it on foot."],
		["Ilsa", "(over comms) Jax, I'm coming up. Get to the top of the Engine - I need to see what it does."],
	], func():
		Game.advance_quest("hostile_director")
		_set_barrier("south", false)
		_set_barrier("north", false)
		_ilsa_at_engine()
		Sfx.play("shield", 0.0, 0.5))

func _talk_ilsa() -> void:
	if Game.at_stage("hostile_director", 1):
		_talk([
			["Ilsa", "Look at the core, Jax. The mirrors are feeding it. It just needs - the lens."],
			["Jax", "Go on. You've earned it."],
		], func():
			Game.flags["engine_on"] = true
			_set_engine(true)
			FX.ring(engine["core"].global_position, Color(1.0, 0.85, 0.45), 16.0, 0.9)
			FX.explosion(engine["core"].global_position, 3.0, Color(1.0, 0.85, 0.45))
			Sfx.play("levelup", 0.0, 0.6)
			Sfx.play("crystal", 0.0, 0.5)
			await get_tree().create_timer(1.8).timeout
			_talk([
				["Ilsa", "...Oh. Oh, Jax. It's a map. Not of one route - all of them. Dozens of lanes through the Veil."],
				["Pip", "Correction: forty-three lanes. And worlds at the end of most of them."],
				["Ilsa", "And this one... the deepest lane. Something at the end of it is still running. Still awake."],
				["Jax", "Then Vance will go there next."],
				["Ilsa", "Then so do we. Back to the Kestrel."],
			], func():
				Game.advance_quest("hostile_director")
				_ilsa_at_ship()))
		return
	if Game.at_stage("hostile_director", 2) or Game.is_quest_done("hostile_director"):
		_talk([["Ilsa", "The lanes are loaded into the Kestrel. Forty-three of them. I may never sleep again."]])
		return
	if Game.at_stage("far_side", 0):
		_talk([["Ilsa", "The town's up the lamp trail. Let's go and meet the neighbours."]])
		return
	_talk([["Ilsa", ["The Wayfarer's people built all this from scratch. Three centuries, cut off from everything. Remarkable.", "Vance thinks the Engine is a tollgate. I think it's a door. Doors are better.", "Zara showed me her workshop. I think I'm slightly afraid of her. In a good way."].pick_random()]])

# ================================================================== side jobs
func _talk_tamsin() -> void:
	if not Game.quests.has("dry_spell"):
		_talk([
			["Tamsin", "You're the courier everyone's on about? Good. I need someone who doesn't mind duneborers."],
			["Tamsin", "My three wind pumps west of town - the jammers' pulses cooked their governors. No pumps, no water. No water, no farm."],
			["Jax", "Three pumps. What's the catch?"],
			["Tamsin", "Duneborers love the vibration. They nest round the pumps. You'll see the fins."],
		], func():
			Game.start_quest("dry_spell")
			var have := 0
			for k in 3:
				if Game.flags.has("pump_%d" % k):
					have += 1
			Game.quests["dry_spell"]["counter"] = have
			if have >= 3:
				Game.advance_quest("dry_spell"))
		return
	if Game.at_stage("dry_spell", 1):
		_talk([
			["Tamsin", "I can hear the channels running from here. That's the best sound on Solenne."],
			["Tamsin", "Here. It's not much, but it's honest. Come back at harvest and I'll feed you till you burst."],
		], func(): Game.advance_quest("dry_spell"))
		return
	if Game.at_stage("dry_spell", 0):
		_talk([["Tamsin", "The pumps are west and north-west of town. The governor box is round the front of each tower."]])
		return
	_talk([["Tamsin", ["Water's flowing, crops are drinking. I owe you.", "Duneborers can't dig through rock. Remember that if one's chasing you.", "My great-grandad brought seeds on the Wayfarer. Same seeds. Three hundred years of carrots."].pick_random()]])

func _fix_pump(i: int) -> void:
	Game.flags["pump_%d" % i] = true
	_pump_running(i)
	Sfx.play("objective")
	Sfx.play("clang", -4.0, 1.1)
	Game.add_quest_counter("dry_spell")
	var have := 0
	for k in 3:
		if Game.flags.has("pump_%d" % k):
			have += 1
	Game.notify.emit("Wind pump repaired  (%d / 3)" % have, Color(0.5, 0.9, 1.0))

func _pump_running(i: int) -> void:
	var lamp: MeshInstance3D = pumps[i].get_node("Lamp")
	lamp.material_override = Build.glow(Color(0.3, 1.0, 0.5), 4.0)

func _talk_matteo() -> void:
	if not Game.quests.has("express"):
		_talk([
			["Matteo", "A courier! A real one, with a ship! Matteo Reyes, Saltreach Post. Mail rider. Currently riderless."],
			["Matteo", "My skimmer's busted and Wren at the lookout's waiting on a parcel. Medical supplies. Very urgent. Very fragile."],
			["Jax", "How far?"],
			["Matteo", "South-west ridge, past the rocks. Follow my courier rings. Forty seconds, door to door, or it doesn't count."],
			["Jax", "Forty seconds. On foot."],
			["Matteo", "I did it in thirty-one once. On the skimmer. Downhill. With a tailwind. Still counts."],
		], func():
			Game.start_quest("express")
			_offer_race())
		return
	if Game.at_stage("express", 0):
		_offer_race()
		return
	if Game.at_stage("express", 1):
		_talk([
			["Matteo", "Wren radioed! Door to door, under time. You're a legend. I'm putting you on the wall of fame. It's a wall. With one name on it. Mine. Now two."],
		], func(): Game.advance_quest("express"))
		return
	_talk([["Matteo", ["Rain, sand or Krell, the post gets through. Mostly sand.", "If you ever need a mail rider out in the lanes, you know where I live. Here. I live here.", "Wren says thanks for the parcel. She also says the parcel was a cake. I may have lied about the medical supplies."].pick_random()]])

func _offer_race() -> void:
	if _racing:
		return
	_talk([
		["Matteo", "Parcel's packed. Rings are lit. Ready to run?"],
		_choice([
			["Start the run.", _start_race],
			["Give me a minute.", func(): pass],
		]),
	])

func _start_race() -> void:
	_racing = true
	_race_i = 0
	_race_t = RACE_TIME
	for r in rings:
		r.visible = false
	rings[0].visible = true
	rings[1].visible = true
	_set_checkpoint(player.global_position, player._facing)
	hud.timer_color = Color(0.3, 1.0, 0.8)
	hud.timer_text = "%.1f" % _race_t
	Sfx.play("objective")
	Game.notify.emit("Run through the glowing rings to the lookout!", Color(0.3, 1.0, 0.8))

func _update_race(delta: float) -> void:
	_race_t -= delta
	hud.timer_text = "%.1f" % max(_race_t, 0.0)
	hud.timer_color = Color(1.0, 0.35, 0.25) if _race_t < 10.0 else Color(0.3, 1.0, 0.8)
	var ring: MeshInstance3D = rings[_race_i]
	var rp := ring.global_position
	var pp := player.global_position
	if Vector2(pp.x - rp.x, pp.z - rp.z).length() < 3.4 and abs(pp.y + 1.0 - rp.y) < 4.0:
		ring.visible = false
		FX.ring(rp, Color(0.3, 1.0, 0.8), 4.0, 0.35)
		Sfx.play("pickup", -4.0, 1.2 + _race_i * 0.05)
		_race_i += 1
		if _race_i >= rings.size():
			_finish_race(true)
			return
		rings[_race_i].visible = true
		if _race_i + 1 < rings.size():
			rings[_race_i + 1].visible = true
	if _race_t <= 0.0:
		_finish_race(false)

func _finish_race(won: bool) -> void:
	_racing = false
	for r in rings:
		r.visible = false
	if won:
		hud.timer_text = "DELIVERED  %.1f s" % (RACE_TIME - _race_t)
		Game.advance_quest("express")
		Sfx.play("levelup", -2.0, 1.0)
		_talk([
			["Wren", "Is that - the parcel! With seconds to spare! Matteo never manages that."],
			["Wren", "Tell him I said thanks. And that I know it's a cake."],
		])
	else:
		hud.timer_text = "OUT OF TIME"
		Sfx.play("hurt", -4.0, 0.8)
		Game.say("Pip", "Out of time. Matteo will let you run it again - talk to him back in town.")
	get_tree().create_timer(3.0).timeout.connect(func():
		if not _racing:
			hud.timer_text = "")

func _talk_wren() -> void:
	_talk([["Wren", ["From up here I can see the whole basin. Including the Krell. Mostly the Krell, lately.", "Matteo's a terrible liar. It's why I like him.", "On a clear night you can see the Veil from the tower. Like a curtain of light around the whole sky."].pick_random()]])

func _on_datapad(p: Pickup) -> void:
	var pad: Array = QuestData.DATAPADS.get(p.uid, ["Datapad", ""])
	Game.notify.emit("Record found: %s  (J to read)" % pad[0], Color(0.4, 0.9, 1.0))
	Game.add_xp(20)

# ================================================================== death
func _on_player_died() -> void:
	Sfx.play("hurt", 0.0, 0.6)
	player.controls_enabled = false
	if _racing:
		_finish_race(false)
	await hud.fade_to(1.0, 1.0).finished
	if _fight and juggernaut:
		_fight = false
		Sfx.set_music("desert")
		for d in juggernaut.drones:
			if is_instance_valid(d):
				d.queue_free()
		juggernaut.queue_free()
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_juggernaut()
		_set_barrier("south", false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Sand in the teeth. Still standing.", "New plan. Same plan, but better.", "That walker's going to regret that."].pick_random())
