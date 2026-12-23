extends Node3D
## Tessaly: a frozen valley under the aurora. Episode 3's hub and missions: Frostline Station's
## frozen heat valves, Krell's ice drill, the Veil-builder vault and its Warden, plus two side jobs.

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
var triggers: Array = []      # [centre, radius, callable]
var valves: Array[ChargeNode] = []
var wells: Array[ChargeNode] = []
var beacons: Array = []
var warden: Warden
var frostjaw: Enemy
var drill_bit: Node3D
var vault := {}
var gate := {}
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _snow: CPUParticles3D
var _auroras: Array[MeshInstance3D] = []
var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _warden_fight := false
var _area := ""
var _reinforcements: Array = []

func _ready() -> void:
	Game.in_menu = false
	Game.location = "tessaly"
	Game.markers = markers
	Terrain.height_override = Glacier.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("cold_landing"):
		Game.start_quest("cold_landing", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_scenery()
	_build_landing()
	_build_station()
	_build_valley()
	_build_dig()
	_build_vault()
	Closeup.vault(self, _vp)
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Tessaly built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("ice")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("tessaly_intro"):
		_intro()
	else:
		hud.show_area("TESSALY")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.2, 0.42)
	sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.95)
	sky_mat.sky_curve = 0.2
	sky_mat.ground_bottom_color = Color(0.5, 0.56, 0.68)
	sky_mat.ground_horizon_color = Color(0.75, 0.82, 0.92)
	sky_mat.sun_angle_max = 20.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.85, 0.95)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.25
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.8)
	sun.light_energy = 1.15
	sun.rotation_degrees = Vector3(-24, 205, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.5
	add_child(sun)

func _build_terrain() -> void:
	var res := Glacier.RES
	var half := Glacier.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Glacier.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Glacier.ground_color(x, z, h, Glacier.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "tessaly")
	GroundCover.add_to(self, "tessaly", FrostStation.bare)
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
	# Glossy lake ice over the flat lake bed
	var lake := Build.cyl(self, 29.0, 0.05, Build.mat(Color(0.6, 0.8, 0.96, 0.55), 0.05, 0.3), Glacier.point(Glacier.LAKE.x, Glacier.LAKE.y, 0.04), Vector3.ZERO, -1.0, 48)
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	# Distant peaks ringing the valley
	var peak_mat := Build.mat(Color(0.82, 0.86, 0.94), 0.8)
	var rock_mat := Build.mat(Color(0.42, 0.45, 0.55), 0.85)
	for i in 30:
		var a := i * TAU / 30.0 + rng.randf_range(-0.08, 0.08)
		var r := rng.randf_range(260.0, 360.0)
		var hgt := rng.randf_range(70.0, 160.0)
		var rad := rng.randf_range(50.0, 90.0)
		var base := Vector3(sin(a) * r, -10.0, cos(a) * r)
		var m := Build.cyl(self, rad, hgt, rock_mat, base + Vector3(0, hgt * 0.5, 0), Vector3(0, rng.randf() * 90.0, 0), 0.0, 7)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cap := Build.cyl(self, rad * 0.45, hgt * 0.45, peak_mat, base + Vector3(0, hgt * 0.775 + 0.5, 0), m.rotation_degrees, 0.0, 7)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The glacier's upper shelf behind the ice wall
	var shelf := Build.box(self, Vector3(420, 30, 70), Build.mat(Color(0.7, 0.85, 0.98), 0.3, 0.1), Vector3(0, 32, -150))
	shelf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A pale moon and the aurora
	var moon := Build.sphere(self, 40.0, Build.glow(Color(0.85, 0.9, 1.0), 1.2), Vector3(300, 300, -700), Vector3.ONE, 24)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		var band := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(700, 90)
		pm.subdivide_width = 40
		band.mesh = pm
		var am := ShaderMaterial.new()
		am.shader = _aurora_shader()
		am.set_shader_parameter("tint", [Color(0.3, 1.0, 0.6), Color(0.4, 0.75, 1.0), Color(0.7, 0.45, 1.0)][k])
		am.set_shader_parameter("phase", k * 2.1)
		band.material_override = am
		band.position = Vector3(-60 + k * 70, 190 + k * 25, -260 - k * 60)
		band.rotation_degrees = Vector3(70, -10 + k * 12, 0)
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(band)
		_auroras.append(band)
	# Falling snow that follows the camera
	_snow = CPUParticles3D.new()
	_snow.amount = 900
	_snow.lifetime = 6.0
	_snow.preprocess = 6.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(32, 1, 32)
	_snow.direction = Vector3(0.3, -1, 0.1)
	_snow.spread = 10.0
	_snow.initial_velocity_min = 2.0
	_snow.initial_velocity_max = 3.5
	_snow.gravity = Vector3(0.8, -0.6, 0.2)
	_snow.scale_amount_min = 0.6
	_snow.scale_amount_max = 1.2
	var sq := QuadMesh.new()
	sq.size = Vector2(0.09, 0.09)
	_snow.mesh = sq
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.albedo_color = Color(1, 1, 1, 0.85)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_snow.material_override = smat
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_snow)
	# Pines, rocks and ice spires across the valley
	var greens := []
	var snows := []
	var trunks := []
	var tree_body := StaticBody3D.new()
	add_child(tree_body)
	var placed := 0
	var tries := 0
	while placed < 230 and tries < 4000:
		tries += 1
		var x := rng.randf_range(-180, 180)
		var z := rng.randf_range(-100, 185)
		if not _clear_ground(x, z, 6.0, 4.0):
			continue
		var s := rng.randf_range(0.8, 1.6)
		var pos := Glacier.point(x, z, -0.2)
		Glacier.pine(greens, snows, trunks, pos, s)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.4 * s
		cyl.height = 3.0 * s
		cs.shape = cyl
		cs.position = pos + Vector3(0, 1.5 * s, 0)
		tree_body.add_child(cs)
		placed += 1
	Foliage.scatter(self, Foliage.plant("pine"), greens, Foliage.make_material(0.0, 0.05))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.5
	trunk.bottom_radius = 0.6
	trunk.height = 1.0
	trunk.radial_segments = 6
	var rocks := []
	var rock_caps := []
	var rock_body := StaticBody3D.new()
	add_child(rock_body)
	for i in 90:
		var x := rng.randf_range(-185, 185)
		var z := rng.randf_range(-104, 188)
		if not _clear_ground(x, z, 4.0, 3.0):
			continue
		var s := rng.randf_range(0.8, 2.6)
		var p := Glacier.point(x, z, -s * 0.3)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.8, s))
		rocks.append(Transform3D(b, p))
		rock_caps.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.05, s * 0.35, s * 0.8)), p + Vector3(0, s * 0.55, 0)))
		if s > 1.4:
			var cs2 := CollisionShape3D.new()
			var sph := SphereShape3D.new()
			sph.radius = s * 0.8
			cs2.shape = sph
			cs2.position = p
			rock_body.add_child(cs2)
	var rm := SphereMesh.new()
	rm.radius = 1.0
	rm.height = 2.0
	rm.radial_segments = 7
	rm.rings = 4
	Foliage.rocks(self, rocks, Color(0.5, 0.56, 0.7))
	var spires := []
	for i in 46:
		var a := rng.randf() * TAU
		var p2: Vector2
		if i < 18:
			p2 = Glacier.LAKE + Vector2(cos(a), sin(a)) * rng.randf_range(31.0, 38.0)
		elif i < 34:
			p2 = Vector2(rng.randf_range(-160, 160), Glacier.WALL_Z + rng.randf_range(-3.0, 4.0))
			if abs(p2.x - Glacier.VAULT_DOOR.x) < 9.0:
				continue
		else:
			p2 = Glacier.DEN + Vector2(cos(a), sin(a)) * rng.randf_range(10.0, 18.0)
		var s2 := rng.randf_range(0.8, 1.9)
		spires.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s2, s2 * rng.randf_range(0.9, 1.5), s2)), Glacier.point(p2.x, p2.y, -0.2)))
	Models.many(self, "dress/ice_spikes", spires)

func _clear_ground(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	var p := Vector2(x, z)
	if Quarter.covers("tessaly", p, zone_margin) or Glacier.in_zone(p, zone_margin) or Glacier.path_distance(p) < path_margin:
		return false
	if z < Glacier.WALL_Z + 3.0:
		return false
	for v in Glacier.VALVES + Glacier.BEACONS:
		if p.distance_to(v) < 8.0:
			return false
	return Glacier.height_at(x, z) < 26.0

func _aurora_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 tint : source_color = vec4(0.3, 1.0, 0.6, 1.0);
uniform float phase = 0.0;
void vertex() {
	VERTEX.z += sin(VERTEX.x * 0.02 + TIME * 0.2 + phase) * 18.0;
}
void fragment() {
	float wave = 0.5 + 0.5 * sin(UV.x * 18.0 + TIME * 0.5 + phase);
	float fall = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.35, 1.0, UV.y));
	float edge = smoothstep(0.0, 0.08, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
	ALBEDO = tint.rgb * (0.35 + wave * 0.65) * fall * edge * 0.55;
}
"""
	return s

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

# ================================================================== places
func _build_landing() -> void:
	var lp := Glacier.point(Glacier.LANDING.x, Glacier.LANDING.y)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	# Landing beacons leading north to the station
	for i in 6:
		var t := float(i) / 5.0
		var p := Vector2(-4, 132).lerp(Vector2(-22, 94), t)
		Glacier.lamp(self, Glacier.point(p.x + 3.0, p.y), Color(1.0, 0.55, 0.25))

func _station_point(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Glacier.point(Glacier.STATION.x + dx, Glacier.STATION.y + dz, lift)

func _yaw_to_station(dx: float, dz: float) -> float:
	return atan2(-dx, -dz)

func _build_station() -> void:
	var c := _station_point(0, 0)
	var doors := {}
	var mods := [
		["ops", 0.0, -20.0, Vector3(12, 5, 8), Color(0.95, 0.5, 0.18), "OPERATIONS"],
		["gen", -21.0, 0.0, Vector3(10, 6, 9), Color(0.85, 0.25, 0.22), "GENERATOR HALL"],
		["store", 21.0, -4.0, Vector3(9, 4.5, 7), Color(0.2, 0.65, 0.65), "OLEK'S COLD STORE"],
		["lab", -14.0, 19.0, Vector3(9, 4.5, 7), Color(0.35, 0.5, 0.9), "SURVEY LAB"],
		["lodge", 16.0, 18.0, Vector3(8, 4.0, 6), Color(0.55, 0.38, 0.25), "HUNTER'S LODGE"],
	]
	for m in mods:
		var p := _station_point(m[1], m[2])
		doors[m[0]] = Glacier.module(self, p, _yaw_to_station(m[1], m[2]), m[3], m[4], m[5])
	vault["doors"] = doors
	# Comms mast in the middle of the ring
	var mast := StaticBody3D.new()
	add_child(mast)
	mast.global_position = c
	Build.cyl(mast, 1.4, 0.5, Glacier.m_dark(), Vector3(0, 0.25, 0))
	for i in 3:
		var a := i * TAU / 3.0
		Build.box(mast, Vector3(0.18, 14.0, 0.18), Glacier.m_metal(), Vector3(cos(a) * 0.6, 7.0, sin(a) * 0.6))
	for k in 6:
		Build.torus(mast, 0.55, 0.7, Glacier.m_orange(), Vector3(0, 1.5 + k * 2.2, 0))
	var dish := Build.sphere(mast, 1.3, Glacier.m_panel(), Vector3(0.9, 11.5, 0), Vector3(0.35, 1, 1), 12)
	dish.rotation_degrees = Vector3(0, 0, -20)
	var blink := Build.sphere(mast, 0.22, Build.glow(Color(1.0, 0.25, 0.2), 5.0), Vector3(0, 14.3, 0), Vector3.ONE, 8)
	blink.name = "Blink"
	vault["blink"] = blink
	Build.collider_cyl(mast, 1.0, 14.0, Vector3(0, 7.0, 0))
	Build.label(mast, "FROSTLINE STATION", Vector3(0, 5.0, 0), Color(0.6, 0.9, 1.0), 64)
	# Perimeter lamps and fence posts, with openings for the trails
	var openings := [atan2(30.0, 92.0), PI, PI * 0.5, -PI * 0.5]
	for i in 36:
		var a := i * TAU / 36.0
		var skip := false
		for o in openings:
			if abs(wrapf(a - o, -PI, PI)) < 0.2:
				skip = true
		if skip:
			continue
		var fp := _station_point(sin(a) * 31.0, cos(a) * 31.0)
		Build.box(self, Vector3(0.18, 1.6, 0.18), Glacier.m_dark(), fp + Vector3(0, 0.8, 0))
		Build.box(self, Vector3(0.3, 0.12, 0.3), Glacier.m_orange(), fp + Vector3(0, 1.66, 0))
		if i % 4 == 0:
			Glacier.lamp(self, _station_point(sin(a) * 29.0, cos(a) * 29.0), Color(1.0, 0.75, 0.45))
	var gate_dir := Vector2(30, 92).normalized()
	_marker("station_gate", _station_point(gate_dir.x * 30.0, gate_dir.y * 30.0, 1.0))
	# Crates and sleds around the yard
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	for i in 8:
		var a := rng.randf() * TAU
		var r := rng.randf_range(10.0, 24.0)
		var cp := _station_point(sin(a) * r, cos(a) * r)
		if _too_close_to_doors(cp, doors):
			continue
		Glacier.crate(self, cp, rng.randf() * 90.0, false)
	FrostStation.dress(self)
	FrostStation.lake(self, Glacier.LAKE)
	Stones.add_to(self)

func _too_close_to_doors(p: Vector3, doors: Dictionary) -> bool:
	for k in doors:
		if p.distance_to(doors[k]) < 5.0:
			return true
	return p.distance_to(_station_point(0, 0)) < 5.0

func _build_valley() -> void:
	for i in 3:
		var v2: Vector2 = Glacier.VALVES[i]
		var node := ChargeNode.new()
		node.style = "valve"
		var idx := i
		node.accepting = func(): return Game.quests.has("white_out") and Game.quest_stage("white_out") >= 1 or Game.is_quest_done("white_out")
		add_child(node)
		node.global_position = Glacier.point(v2.x, v2.y)
		node.rotation.y = atan2(Glacier.STATION.x - v2.x, Glacier.STATION.y - v2.y)
		node.charged.connect(func(_n): _on_valve_charged(idx))
		valves.append(node)
		# Steam pipeline running off toward the station
		var dir := (Glacier.STATION - v2).normalized()
		for k in range(1, 5):
			var pp := v2 + dir * (3.0 + k * 3.0)
			Build.cyl(self, 0.3, 3.0, Build.mat(Color(0.45, 0.32, 0.25), 0.5, 0.6), Glacier.point(pp.x, pp.y, 0.4), Vector3(90, rad_to_deg(atan2(dir.x, dir.y)), 0))
	_marker("valve", valves[0].global_position + Vector3.UP * 2.0)
	for i in 4:
		var b2: Vector2 = Glacier.BEACONS[i]
		var root := Glacier.beacon(self, Glacier.point(b2.x, b2.y))
		beacons.append(root)
		var idx2 := i
		Interactable.create(self, root.global_position + Vector3(0, 1.0, 1.4), "Reset the weather beacon", func(): _reset_beacon(idx2), 2.8, func():
			return Game.at_stage("weather_eyes", 0) and not Game.flags.has("beacon_%d" % idx2))
	_marker("beacon", beacons[0].global_position + Vector3.UP * 3.0)
	# The ice caves where Old Frostjaw dens
	var dc := Glacier.point(Glacier.DEN.x, Glacier.DEN.y)
	var mouth := dc + Vector3(0, 0, -17.0)
	mouth.y = Glacier.height_at(mouth.x, mouth.z) - 0.3
	var cave := StaticBody3D.new()
	add_child(cave)
	cave.global_position = mouth
	var ice := Models.place(cave, "outlands/ice_cave", Vector3.ZERO, 0.0, 1.35, {"ice_pale": Color(0.62, 0.82, 0.98)})
	for m in ice.find_children("*", "MeshInstance3D", true, false):
		if m.name == "teeth":
			continue
		var cs := CollisionShape3D.new()
		cs.shape = (m as MeshInstance3D).mesh.create_trimesh_shape()
		cs.scale = Vector3.ONE * 1.35
		cave.add_child(cs)
	Build.light(self, mouth + Vector3(0, 3.0, -1.0), Color(0.45, 0.8, 1.0), 3.0, 13.0)
	Models.place(self, "dress/crystals", mouth + Vector3(-2.6, 0.2, -3.0), 40.0, 1.2, {"glow_cool": Color(0.5, 0.85, 1.0)})
	Models.place(self, "dress/skeleton", Glacier.point(dc.x + 6.0, dc.z - 8.0), 130.0, 0.9)
	for k in 3:
		Pickup.place(self, mouth + Vector3(-1.4 + k * 1.4, 0.8, -2.6 - (k % 2) * 0.8), "credits", 30, "den_hoard_%d" % k)
	_marker("frostjaw", dc + Vector3(0, 1.0, 0))
	_marker("den", dc)

func _build_dig() -> void:
	var dc := Glacier.point(Glacier.DIG.x, Glacier.DIG.y)
	drill_bit = Glacier.drill(self, dc + Vector3(0, 0, -12))
	var huts := [[Vector3(-16, 0, -4), 90.0], [Vector3(16, 0, -2), -90.0], [Vector3(-12, 0, 12), 30.0], [Vector3(14, 0, 14), -30.0]]
	for h in huts:
		var hp: Vector3 = h[0]
		Glacier.hut(self, Glacier.point(dc.x + hp.x, dc.z + hp.z), deg_to_rad(h[1]))
	for f in [[Vector3(-10, 0, -18), 30.0], [Vector3(10, 0, -18), -30.0], [Vector3(-20, 0, 16), 140.0], [Vector3(20, 0, 16), -140.0]]:
		var fp: Vector3 = f[0]
		Glacier.floodlight(self, Glacier.point(dc.x + fp.x, dc.z + fp.z), deg_to_rad(f[1]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 10:
		var p := Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-6, 20))
		if abs(p.x) < 6.0 and p.z < 6.0:
			continue
		Glacier.crate(self, Glacier.point(dc.x + p.x, dc.z + p.z), rng.randf() * 90.0)
	# The rest of the plant, and the ice it has cut its way through
	for g in [["krell/yard_wall", -24.6, 9.0, 82.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/yard_wall", -25.4, 2.6, 92.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/yard_wall", 24.8, 8.0, -80.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/yard_wall", 25.6, 1.6, -92.0, 0.8, Vector3(5.4, 3.8, 1.4)],
		["krell/tank", -18.4, -13.6, 20.0, 0.58, Vector3(3.8, 4.8, 3.8)], ["krell/tank", -23.4, -10.0, 70.0, 0.58, Vector3(3.8, 4.8, 3.8)], ["krell/gantry", 17.6, -13.0, 200.0, 0.92, Vector3(3.6, 12.0, 3.6)], ["krell/stack", 22.4, -17.0, 0.0, 0.62, Vector3(2.4, 8.0, 2.4)],
		["outlands/ice_block", 11.4, 6.2, 20.0, 1.0, Vector3(2.2, 1.9, 2.2)], ["outlands/ice_block", 13.8, 7.0, 50.0, 0.85, Vector3(1.9, 1.6, 1.9)], ["outlands/ice_block", -8.4, 17.6, 10.0, 0.9, Vector3(2.0, 1.7, 2.0)], ["dress/pipe_stack", -10.4, -8.6, 80.0, 1.2, Vector3(3.0, 1.7, 4.0)], ["dress/generator", 9.6, -8.0, 250.0, 1.3, Vector3(2.2, 1.5, 1.3)], ["props/prop_container", 20.4, -5.6, 100.0, 1.0, Vector3(2.4, 2.2, 5.0)]]:
		var at := Glacier.point(dc.x + float(g[1]), dc.z + float(g[2]), -0.08)
		if Glacier.path_distance(Vector2(at.x, at.z)) < 2.4:
			continue
		var it := Structures.stand(self, g[0], at, g[5], g[4], {}, g[3])
		if g[0] == "krell/gantry":
			Models.place(it.find_child("load", true, false) as Node3D, "outlands/ice_block", Vector3(0, -6.8, 0), 0.0, 1.1)
	# Krell banner poles at the trail entrance
	for side in [-1, 1]:
		var bp := Glacier.point(dc.x + 6.0 * side, dc.z + 24.0)
		Build.cyl(self, 0.12, 5.0, Glacier.m_dark(), bp + Vector3(0, 2.5, 0))
		Build.box(self, Vector3(1.6, 2.4, 0.05), Glacier.m_krell(), bp + Vector3(0.85 * side, 3.6, 0))
	Build.label(self, "KRELL CONSOLIDATED  -  SITE 9", Glacier.point(dc.x, dc.z + 24.0, 5.5), Color(1.0, 0.8, 0.3), 56)
	_marker("dig_gate", Glacier.point(dc.x, dc.z + 22.0, 1.0))
	_marker("dig_centre", dc + Vector3(0, 1.0, 0))
	# The drill console
	var console_p := dc + Vector3(0, 0, -3)
	var console := StaticBody3D.new()
	add_child(console)
	console.global_position = console_p
	Build.box(console, Vector3(1.6, 1.1, 0.8), Glacier.m_metal(), Vector3(0, 0.55, 0))
	Build.box(console, Vector3(1.4, 0.6, 0.08), Build.glow(Color(1.0, 0.5, 0.2), 2.0), Vector3(0, 1.2, -0.1), Vector3(-30, 0, 0))
	Build.collider_box(console, Vector3(1.6, 1.1, 0.8), Vector3(0, 0.55, 0))
	vault["console_screen"] = console.get_child(1)
	_marker("drill_console", console_p + Vector3.UP)
	Interactable.create(self, console_p + Vector3(0, 0.8, 1.2), "Shut down the drill", _shut_down_drill, 2.6, func():
		return Game.at_stage("deep_cut", 1))
	# The vault door at the foot of the ice wall
	var door_p := Vector3(Glacier.VAULT_DOOR.x, Glacier.height_at(Glacier.VAULT_DOOR.x, Glacier.WALL_Z + 2.0), Glacier.WALL_Z - 1.5)
	Glacier.vault_door(self, door_p)
	_marker("vault_door", door_p + Vector3(0, 1.0, 3.0))
	vault["outside"] = door_p + Vector3(0, 0.5, 5.0)
	Interactable.create(self, door_p + Vector3(0, 1.0, 3.2), "Enter the Vault", _enter_vault, 3.2, func():
		return Game.at_stage("deep_cut", 3) or Game.quests.has("cold_heart"))

# ================================================================== the vault interior
func _vp(x: float, z: float, y := 0.0) -> Vector3:
	return Glacier.VAULT + Vector3(x, y, z)

func _build_vault() -> void:
	var stone := Glacier.m_stone()
	var dark := Build.mat(Color(0.18, 0.2, 0.27), 0.6, 0.2)
	var gold := Glacier.m_gold()
	var glyph := Build.glow(Color(0.45, 0.8, 1.0), 2.0)
	var rock := Color(0.36, 0.38, 0.5)
	Build.solid_box(self, Vector3(46, 1, 154), Build.mat(Color(0.26, 0.28, 0.35), 0.5, 0.25), _vp(0, 0, -0.5))
	var ceil := Build.solid_box(self, Vector3(46, 1, 154), dark, _vp(0, 0, 16.5))
	for c in ceil.get_children():
		if c is MeshInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		Build.solid_box(self, Vector3(1, 17, 154), stone, _vp(23.0 * side, 0, 8.0))
	Build.solid_box(self, Vector3(46, 17, 1), stone, _vp(0, 77, 8.0))
	Build.solid_box(self, Vector3(46, 17, 1), stone, _vp(0, -77, 8.0))
	# Entrance hall: x +-11 from z 70 down to 14
	var columns := []
	var panels := []
	for side in [-1, 1]:
		Build.solid_box(self, Vector3(1, 16, 58), stone, _vp(11.5 * side, 43, 8.0))
		for k in 5:
			var z := 66.0 - k * 12.0
			columns.append(Transform3D(Basis.from_scale(Vector3(1.15, 1.68, 1.15)), _vp(10.3 * side, z)))
			Build.light(self, _vp(8.0 * side, z, 6.0), Color(0.45, 0.75, 1.0), 1.6, 12.0)
	Build.solid_box(self, Vector3(23, 16, 1), stone, _vp(0, 71.5, 8.0))
	# The inner door between the hall and the arena
	for side in [-1, 1]:
		Build.solid_box(self, Vector3(8.5, 16, 1.5), stone, _vp(7.0 * side, 13.0, 8.0))
	var door := Build.solid_box(self, Vector3(5.6, 8, 1.2), Build.glow(Color(0.4, 0.7, 1.0, 0.6), 1.2), _vp(0, 13.0, 4.0))
	vault["inner_door"] = door
	Build.box(self, Vector3(7.0, 1.0, 1.8), gold, _vp(0, 13.0, 8.4))
	# The Warden's arena: a ring of pillars around a sunken disc
	var ac := _vp(0, -8.0)
	vault["arena"] = ac
	Build.cyl(self, 16.5, 0.1, Build.mat(Color(0.3, 0.33, 0.42), 0.4, 0.4), ac + Vector3(0, 0.03, 0), Vector3.ZERO, -1.0, 48)
	Build.torus(self, 15.8, 16.4, glyph, ac + Vector3(0, 0.08, 0))
	Build.torus(self, 5.5, 5.8, glyph, ac + Vector3(0, 0.08, 0))
	for i in 16:
		var a := i * TAU / 16.0
		var dir := Vector3(sin(a), 0, cos(a))
		if abs(wrapf(a, -PI, PI)) < 0.25 or abs(wrapf(a - PI, -PI, PI)) < 0.25:
			continue
		var pp := ac + dir * 18.5
		Build.solid_box(self, Vector3(7.4, 16, 1.4), stone, pp + Vector3(0, 8.0, 0), Vector3(0, rad_to_deg(a), 0))
		if i % 2 == 0:
			columns.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.35, 1.68, 1.35)), ac + dir * 17.2))
			Build.light(self, ac + dir * 14.0 + Vector3(0, 7.0, 0), Color(0.5, 0.8, 1.0), 1.4, 14.0)
	# The far wall with the star chamber door
	for side in [-1, 1]:
		Build.solid_box(self, Vector3(19.5, 16, 1.5), stone, _vp(13.25 * side, -27.5, 8.0))
	var cdoor := Build.solid_box(self, Vector3(7.0, 9, 1.2), Build.glow(Color(0.7, 0.5, 1.0, 0.6), 1.2), _vp(0, -27.5, 4.5))
	vault["chamber_door"] = cdoor
	# The star chamber and the gate
	var gp := _vp(0, -58.0)
	gate["centre"] = gp
	var ring := Build.torus(self, 6.2, 7.0, gold, gp + Vector3(0, 7.8, 0), Vector3(90, 0, 0))
	ring.name = "GateRing"
	Build.box(self, Vector3(16, 1.2, 4), stone, gp + Vector3(0, 0.6, 0))
	for side in [-1, 1]:
		Models.place(self, "ruins/gate_tower", gp + Vector3(8.6 * side, 0, 0), 0.0, 0.9, {"glyph_stone": rock, "rock_stone": rock.lightened(0.15), "glow_rune": Color(0.75, 0.55, 1.0)})
		for k in 3:
			panels.append(Transform3D(Basis(Vector3.UP, -PI * 0.5 * side) * Basis.from_scale(Vector3(2.4, 2.6, 1.0)), _vp(22.3 * side, -37.0 - k * 13.5)))
			columns.append(Transform3D(Basis.from_scale(Vector3(1.35, 1.68, 1.35)), _vp(21.2 * side, -43.7 - k * 13.5)))
	var disc := Build.cyl(self, 6.2, 0.08, Build.glow(Color(0.45, 0.3, 0.8, 0.35), 1.0), gp + Vector3(0, 7.8, 0), Vector3(90, 0, 0), -1.0, 40)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate["disc"] = disc
	var inner := Node3D.new()
	add_child(inner)
	inner.global_position = gp + Vector3(0, 7.8, 0.2)
	for k in 3:
		var r := Build.torus(inner, 1.5 + k * 1.4, 1.65 + k * 1.4, Build.glow(Color(0.8, 0.6, 1.0, 0.7), 2.5), Vector3.ZERO, Vector3(90, 0, 0))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inner.visible = false
	gate["inner"] = inner
	var focus := Build.sphere(self, 0.5, Build.glow(Color(0.6, 0.9, 1.0), 3.0), gp + Vector3(0, 1.8, 3.0), Vector3.ONE, 12)
	Build.cyl(self, 0.6, 1.4, gold, gp + Vector3(0, 0.7, 3.0))
	gate["focus"] = focus
	gate["light"] = Build.light(self, gp + Vector3(0, 7.0, 4.0), Color(0.7, 0.5, 1.0), 1.0, 26.0)
	Models.many(self, "ruins/column", columns, {"glyph_stone": rock})
	Models.many(self, "ruins/court_wall", panels, {"glyph_stone": rock.lightened(0.06), "glow_rune": Color(0.45, 0.8, 1.0)})
	# The night sky the Builders knew, set into the ceiling
	var sky := []
	var dice := RandomNumberGenerator.new()
	dice.seed = 88
	for i in 420:
		var at := _vp(dice.randf_range(-22, 22), dice.randf_range(-76, 12) if i % 4 else dice.randf_range(14, 70), 15.95)
		sky.append(Transform3D(Basis.from_scale(Vector3(1, 0.3, 1) * pow(dice.randf(), 3.0) * 0.24 + Vector3(0.04, 0.02, 0.04)), at))
	var dot := SphereMesh.new()
	dot.radius = 1.0
	dot.height = 2.0
	dot.radial_segments = 8
	dot.rings = 4
	Glacier.multimesh(self, dot, sky, Build.glow(Color(0.8, 0.88, 1.0), 3.0), false)
	for r in [[9.0, 9.2], [13.0, 13.12], [4.5, 4.62]]:
		Build.torus(self, r[0], r[1], gold, _vp(0, -58.0 + r[0] * 0.4, 15.9)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Star motes drifting round the chamber
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 40:
		var sp := gp + Vector3(rng.randf_range(-20, 20), rng.randf_range(2, 14), rng.randf_range(-16, 26))
		Build.sphere(self, rng.randf_range(0.05, 0.14), Build.glow([Color(0.8, 0.85, 1.0), Color(0.8, 0.6, 1.0), Color(0.5, 0.9, 1.0)][i % 3], 4.0), sp, Vector3.ONE, 6)
	for side in [-1, 1]:
		for k in 3:
			Build.light(self, _vp(14.0 * side, -36.0 - k * 12.0, 7.0), Color(0.65, 0.5, 1.0), 1.5, 14.0)
	_marker("star_chamber", _vp(0, -38.0, 1.0))
	# Resonance wells in the hall
	var well_at := [_vp(-7, 50), _vp(7, 38), _vp(-7, 26)]
	for i in 3:
		var w := ChargeNode.new()
		w.style = "well"
		var idx := i
		w.accepting = func(): return Game.at_stage("cold_heart", 0)
		add_child(w)
		w.global_position = well_at[i]
		w.charged.connect(func(_n): _on_well_charged(idx))
		wells.append(w)
	_marker("well", wells[0].global_position + Vector3.UP * 2.0)
	vault["inside"] = _vp(0, 64.0, 0.5)
	Interactable.create(self, _vp(0, 68.5, 1.0), "Leave the Vault", _leave_vault, 3.0)
	# Ice creeping in at the edges
	for i in 24:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := rng.randf_range(-70, 70)
		var x := side * (20.0 if z < 12.0 and z > -27.0 else 21.5)
		if z > 14.0:
			x = side * rng.randf_range(9.0, 10.0)
		var s := rng.randf_range(0.6, 1.6)
		var spike := Build.cyl(self, s * 0.5, s * 3.0, Build.glow(Color(0.55, 0.85, 1.0, 0.8), 0.8), _vp(x, z, s * 1.5), Vector3(rng.randf_range(-15, 15), 0, -side * rng.randf_range(5, 25)), 0.0, 5)
		spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _set_inner_door(open: bool) -> void:
	var d: StaticBody3D = vault["inner_door"]
	d.visible = not open
	d.collision_layer = 0 if open else 1

func _set_chamber_door(open: bool) -> void:
	var d: StaticBody3D = vault["chamber_door"]
	d.visible = not open
	d.collision_layer = 0 if open else 1

func _set_gate(on: bool) -> void:
	gate["inner"].visible = on
	gate["disc"].material_override = Build.glow(Color(0.55, 0.4, 1.0, 0.55) if on else Color(0.45, 0.3, 0.8, 0.35), 2.2 if on else 1.0)
	gate["light"].light_energy = 3.5 if on else 1.0

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = vault["doors"][key]
	var c := _station_point(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.5
	p.y = Glacier.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _build_npcs() -> void:
	var at: Array
	at = _door_npc("ops", 2.4)
	npcs["brekke"] = NPC.create(self, "brekke", "Haldis Brekke", "Station Chief", at[0], at[1],
		_style(Color(0.86, 0.68, 0.56), Color(0.85, 0.82, 0.75), "bun", Color(0.85, 0.35, 0.15), Color(0.2, 0.22, 0.28), Color(0.2, 0.22, 0.28), {"hat": "cap", "gloves": Color(0.2, 0.2, 0.22), "scale": 1.05}), _talk_brekke)
	at = _door_npc("gen", 2.4)
	npcs["tove"] = NPC.create(self, "tove", "Tove Lindqvist", "Engineer", at[0], at[1],
		_style(Color(0.92, 0.76, 0.66), Color(0.95, 0.75, 0.35), "short", Color(0.3, 0.35, 0.4), Color(0.9, 0.25, 0.2), Color(0.25, 0.25, 0.3), {"hat": "goggles", "gloves": Color(0.85, 0.5, 0.15)}), _talk_tove)
	at = _door_npc("store", 2.2)
	npcs["olek"] = NPC.create(self, "olek", "Olek", "Quartermaster", at[0], at[1],
		_style(Color(0.7, 0.52, 0.42), Color(0.25, 0.18, 0.12), "short", Color(0.2, 0.55, 0.55), Color(0.85, 0.85, 0.8), Color(0.3, 0.28, 0.25), {"beard": true, "hat": "cap", "scale": 1.08}), _talk_olek)
	at = _door_npc("lab", 2.2)
	npcs["saar"] = NPC.create(self, "saar", "Dr. Anwen Saar", "Meteorologist", at[0], at[1],
		_style(Color(0.45, 0.32, 0.25), Color(0.12, 0.1, 0.1), "long", Color(0.92, 0.92, 0.95), Color(0.35, 0.5, 0.9), Color(0.25, 0.28, 0.4), {"hat": "goggles"}), _talk_saar)
	at = _door_npc("lodge", 2.2)
	npcs["kasimir"] = NPC.create(self, "kasimir", "Kasimir", "Hunter", at[0], at[1],
		_style(Color(0.78, 0.6, 0.48), Color(0.4, 0.38, 0.36), "long", Color(0.45, 0.35, 0.25), Color(0.85, 0.82, 0.75), Color(0.3, 0.25, 0.2), {"beard": true, "hat": "cap", "scale": 1.1}), _talk_kasimir)
	at = _door_npc("ops", -2.4)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", at[0], at[1],
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Ex-Krell", _vp(7.0, -40.0), -120.0,
		_style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2}), _talk_korr)
	for id in ["brekke", "tove", "olek", "saar", "kasimir", "ilsa", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["brekke"].marker_check = func(): return "!" if Game.at_stage("cold_landing", 1) or Game.at_stage("white_out", 2) else ""
	npcs["tove"].marker_check = func(): return "!" if Game.at_stage("white_out", 0) else ""
	npcs["ilsa"].marker_check = func(): return "!" if Game.at_stage("cold_heart", 3) else ""
	npcs["saar"].marker_check = func():
		if not Game.quests.has("weather_eyes"): return "!"
		if Game.at_stage("weather_eyes", 1): return "?"
		return ""
	npcs["kasimir"].marker_check = func():
		if not Game.quests.has("frostjaw"): return "!"
		if Game.at_stage("frostjaw", 1): return "?"
		return ""
	var folk := [
		["Pavla", Color(0.9, 0.75, 0.62), Color(0.55, 0.2, 0.25), -6.0, 8.0, "Heat's off, so we're all sleeping in the generator hall. Tove snores like a seismic charge."],
		["Ruben", Color(0.55, 0.4, 0.3), Color(0.25, 0.45, 0.7), 8.0, -8.0, "Krell came through here asking for 'local guides'. We guided them straight to the rimeback grazing grounds."],
		["Signe", Color(0.85, 0.66, 0.55), Color(0.3, 0.55, 0.4), -10.0, -10.0, "That light in the sky? The aurora. Some nights it sings. Not out loud. You feel it in your teeth."],
		["Hakon", Color(0.75, 0.58, 0.45), Color(0.7, 0.45, 0.2), 10.0, 6.0, "Don't walk on the lake in boots like those. Actually, don't walk on the lake. The rimebacks think it's theirs."],
		["Maren", Color(0.62, 0.45, 0.38), Color(0.45, 0.3, 0.6), 2.0, 12.0, "My grandmother said the glacier hums at midwinter. Everyone laughed. Nobody's laughing now the Krell are digging there."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[5]
		var style := _style(f[1], Color(0.15, 0.1, 0.07), ["short", "long", "bun"][randi() % 3], f[2], f[2].darkened(0.3), Color(0.28, 0.27, 0.3), {"hat": ["cap", "", "goggles"][randi() % 3]})
		var npc := NPC.create(self, nm.to_lower(), nm, "", _station_point(f[3], f[4]), randf() * 360.0, style, func():
			_talk([[nm, line]]))
		npc.wander = true

func _move_npc(id: String, p: Vector3, yaw_deg: float) -> void:
	var n: NPC = npcs[id]
	n.position = p
	n._home = p
	n._target = p
	n._base_yaw = deg_to_rad(yaw_deg)
	n.model.rotation.y = n._base_yaw

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		["rimeback", Vector2(28, 112), false], ["rimeback", Vector2(36, 104), false],
		["rimeback", Vector2(40, 18), false], ["rimeback", Vector2(58, 4), false], ["rimeback", Vector2(50, -10), false],
		["rimeback", Vector2(90, 70), false], ["rimeback", Vector2(104, 82), false],
		["trooper", Vector2(106, -26), false], ["trooper", Vector2(118, -38), false], ["trooper", Vector2(110, -40), false], ["scrapper", Vector2(120, -24), false],
		["rimeback", Vector2(-92, 6), false], ["rimeback", Vector2(-106, -8), false], ["hornet", Vector2(-98, 4), false],
		["rimeback", Vector2(-70, 110), false], ["rimeback", Vector2(130, 30), true],
	]
	for s in packs:
		var p2: Vector2 = s[1]
		var e := Enemy.create(s[0], Glacier.point(p2.x, p2.y, 0.4 if s[0] != "hornet" else 4.0), s[2], "Rimeback Bull" if s[2] else "")
		e.aggro_range = 18.0
		add_child(e)
	if not Game.flags.has("drill_off"):
		var dc := Glacier.point(Glacier.DIG.x, Glacier.DIG.y)
		var garrison := [
			["trooper", Vector3(-6, 0, 14), false], ["trooper", Vector3(8, 0, 10), false], ["trooper", Vector3(-12, 0, 2), false],
			["trooper", Vector3(12, 0, -4), false], ["trooper", Vector3(-4, 0, -8), true],
			["scrapper", Vector3(4, 0, 16), false], ["scrapper", Vector3(-14, 0, 10), false], ["scrapper", Vector3(16, 0, 6), false],
			["hornet", Vector3(0, 5, 4), false], ["hornet", Vector3(10, 5, -8), false],
			["bruiser", Vector3(0, 0, -2), true],
		]
		for g in garrison:
			var off: Vector3 = g[1]
			var p := Glacier.point(dc.x + off.x, dc.z + off.z, 0.4 if g[0] != "hornet" else 4.0)
			var nm := ""
			if g[2]:
				nm = "Krell Foreman" if g[0] == "bruiser" else "Krell Sergeant"
			var e2 := Enemy.create(g[0], p, g[2], nm)
			e2.aggro_range = 20.0
			add_child(e2)
	_spawn_frostjaw()
	if not Game.is_quest_done("cold_heart") and Game.quest_stage("cold_heart") <= 1:
		_spawn_warden()

func _spawn_frostjaw() -> void:
	if Game.flags.has("frostjaw_beaten"):
		return
	var dc := Glacier.point(Glacier.DEN.x, Glacier.DEN.y)
	frostjaw = Enemy.create("rimeback", dc + Vector3(0, 0.5, -6), true, "OLD FROSTJAW")
	frostjaw.aggro_range = 16.0
	add_child(frostjaw)
	frostjaw.max_hp *= 2.2
	frostjaw.hp = frostjaw.max_hp
	frostjaw._model.scale *= 1.3
	frostjaw.defeated.connect(_on_frostjaw_beaten)
	markers["frostjaw"] = frostjaw
	for k in 2:
		var e := Enemy.create("rimeback", dc + Vector3(-5 + k * 10, 0.5, 2), false)
		e.aggro_range = 16.0
		add_child(e)

func _spawn_warden() -> void:
	warden = Warden.new()
	warden.arena_center = vault["arena"]
	add_child(warden)
	warden.global_position = vault["arena"]
	warden._core.global_position = vault["arena"] + Vector3(0, 2.0, 0)
	warden.spawn_hands()
	warden.defeated.connect(_on_warden_defeated)
	warden.phase_changed.connect(_on_warden_phase)
	markers["warden"] = warden._core

func _build_pickups() -> void:
	var pads_at := {
		"pad_t_landing": Glacier.point(5, 138, 0.6), "pad_t_station": _station_point(4, -14, 0.6),
		"pad_t_dig": Glacier.point(Glacier.DIG.x + 14, Glacier.DIG.y - 10, 0.6), "pad_t_vault": _vp(6, 60, 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for v in Glacier.VALVES:
		Pickup.place(self, Glacier.point(v.x + 3.5, v.y + 2.0, 0.6), "health", 25)
	for s in [[Vector2(28, -64), "health"], [Vector2(8, -66), "bolts"], [Vector2(-104, -70), "health"], [Vector2(40, 40), "bolts"]]:
		Pickup.place(self, Glacier.point(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)
	for s in [[_vp(-6, 18, 0.6), "health"], [_vp(6, 18, 0.6), "bolts"], [_vp(-14, -4, 0.6), "health"], [_vp(14, -4, 0.6), "health"]]:
		Pickup.place(self, s[0], s[1], 25 if s[1] == "health" else 4)

func _build_player() -> void:
	player = Player.new()
	var start := Glacier.point(Glacier.LANDING.x, Glacier.LANDING.y - 11.0, 0.5)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_t"):
		var cp: Array = Game.flags["checkpoint_t"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = max(pos.y, Glacier.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "OLEK'S COLD STORE"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["station_gate"].global_position, 12.0, _on_reach_station],
		[markers["dig_gate"].global_position, 14.0, _on_reach_dig],
		[vault["arena"], 12.0, _on_enter_arena],
		[markers["star_chamber"].global_position, 8.0, _on_enter_chamber],
		[markers["den"].global_position, 20.0, _on_reach_den],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing site", Glacier.LANDING], ["Frostline Station", Glacier.STATION], ["Frozen lake", Glacier.LAKE],
		["Krell dig", Glacier.DIG], ["Ice caves", Glacier.DEN], ["Vault door", Glacier.VAULT_DOOR]]
	return {"title": "TESSALY  -  FROSTLINE VALLEY", "half": Glacier.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Glacier.height_at(x, z)
	var c := Glacier.ground_color(x, z, h, Glacier.path_distance(Vector2(x, z)))
	return c.darkened(clamp((h - 4.0) / 60.0, 0.0, 0.4))

# ================================================================== state
func _restore_state() -> void:
	if Game.at_stage("deep_cut", 2):
		Game.quests["deep_cut"]["counter"] = 0
		_spawn_reinforcements()
	for i in 3:
		if Game.flags.has("valve_%d" % i):
			valves[i].set_lit(true)
		if Game.flags.has("well_%d" % i):
			wells[i].set_lit(true)
	for i in 4:
		if Game.flags.has("beacon_%d" % i):
			_light_beacon(i)
	_set_inner_door(Game.quest_stage("cold_heart") >= 1 or Game.is_quest_done("cold_heart"))
	_set_chamber_door(Game.quest_stage("cold_heart") >= 2 or Game.is_quest_done("cold_heart"))
	_set_gate(Game.quest_stage("cold_heart") >= 4 or Game.is_quest_done("cold_heart"))
	if Game.flags.has("drill_off"):
		vault["console_screen"].material_override = Build.glow(Color(0.3, 1.0, 0.5), 2.0)
	var stage := Game.quest_stage("cold_heart")
	if Game.is_quest_done("cold_heart") or stage >= 4:
		_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)
	elif stage >= 2:
		_move_npc("ilsa", _vp(-3.0, -34.0), 180.0)
	elif Game.quests.has("cold_heart"):
		_move_npc("ilsa", _vp(3.5, 62.0), 180.0)
	player.equip("arc" if Game.weapons.has("arc") else ("blaster" if Game.weapons.has("blaster") else ""))

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_t"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_snow.global_position = player.global_position + Vector3(0, 14, 0)
	var outdoors := not Glacier.in_vault(player.global_position.x)
	if outdoors != sun.shadow_enabled:
		# Underground there is no sun, only a soft pale light from above that throws no shadows
		_snow.visible = outdoors
		sun.shadow_enabled = outdoors
		sun.light_energy = 1.15 if outdoors else 0.62
		sun.light_color = Color(1.0, 0.9, 0.8) if outdoors else Color(0.82, 0.86, 1.0)
		sun.rotation_degrees = Vector3(-24, 205, 0) if outdoors else Vector3(-52, 150, 0)
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
		_check_area()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.dead and not _warden_fight:
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	var tsec := Time.get_ticks_msec() * 0.001
	vault["blink"].visible = fmod(tsec, 1.2) < 0.5
	if not Game.flags.has("drill_off"):
		drill_bit.rotation.y += delta * 6.0
		drill_bit.position.y = 6.0 + sin(tsec * 2.0) * 0.4
	for b in beacons:
		b.get_node("Cups").rotation.y += delta * 3.0
	if gate["inner"].visible:
		gate["inner"].rotation.z += delta * 0.6
	# Safety net: anything that falls through the world comes back to the checkpoint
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
	var id := ""
	var p2 := Vector2(p.x, p.z)
	if Glacier.in_vault(p.x):
		id = "vault"
	elif p2.distance_to(Glacier.STATION) < 32.0:
		id = "station"
	elif p2.distance_to(Glacier.DIG) < 30.0:
		id = "dig"
	elif p2.distance_to(Glacier.LAKE) < 30.0:
		id = "lake"
	elif p2.distance_to(Glacier.DEN) < 20.0:
		id = "den"
	elif p2.distance_to(Glacier.LANDING) < 20.0:
		id = "landing"
	if id != "" and id != _area:
		_area = id
		var names := {"station": "FROSTLINE STATION", "dig": "KRELL DIG SITE 9", "lake": "THE GLASS LAKE", "den": "THE ICE CAVES",
			"landing": "LANDING SITE\nTessaly", "vault": "THE VAULT\nBeneath the ice"}
		if not _warden_fight:
			hud.show_area(names[id])
	elif id == "":
		_area = ""

func _update_dynamic_markers() -> void:
	for v in valves:
		if not v.lit:
			markers["valve"].global_position = v.global_position + Vector3.UP * 2.0
			break
	for w in wells:
		if not w.lit:
			markers["well"].global_position = w.global_position + Vector3.UP * 2.0
			break
	for i in 4:
		if not Game.flags.has("beacon_%d" % i):
			markers["beacon"].global_position = beacons[i].global_position + Vector3.UP * 3.0
			break

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["tessaly_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 3\nBENEATH THE ICE")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("TESSALY\nThe frozen frontier")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Tessaly. Minus forty, wind gusting to ninety, and a sky that does - that."],
		["Ilsa", "The aurora. It's beautiful. And the Archive chart puts the vault right under that northern glacier."],
		["Jax", "And Korr?"],
		["Pip", "Krell transponders to the north. Lots of them. Also something big and metal, making a very irritating noise."],
		["Jax", "A drill. He's digging his way in."],
		["Ilsa", "Then we need to get there first. Frostline Station is just north of here - a research outpost. They'll know the ground."],
		["Ilsa", "I'll go ahead and introduce us. Follow the lamps."],
	], func():
		Game.quest_updated.emit("cold_landing")
		Game.notify.emit("Rimebacks charge from range. Sidestep or dodge (Q) when one lowers its head.", Color(0.85, 0.9, 0.95))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.quests.has("far_side"):
		opts.append(["Fly to Solenne.", _travel_solenne])
	if Game.quests.has("lane_seven"):
		opts.append(["Fly to Embrys.", _travel_embrys])
	if Game.quests.has("deep_water"):
		opts.append(["Fly to Oriel.", _travel_oriel])
	if Game.quests.has("foundry_fall"):
		opts.append(["Fly to Kaldra.", _travel_kaldra])
	if Game.quests.has("off_the_edge"):
		opts.append(["Fly to Meridian.", _travel_meridian])
	if Game.quests.has("the_garden"):
		opts.append(["Fly to Seren.", _travel_seren])
		if Game.quests.has("homecoming"):
			opts.append(["Fly home to Haven Falls (Verdance).", _travel_haven])
			if Game.quests.has("return_to_sender"):
				opts.append(["Fly to Vesper.", _travel_vesper])
				if Game.quests.has("returns_desk") or Game.at_stage("dead_letters", 1):
					opts.append(["Fly to Farthing.", _travel_farthing])
					if Game.quests.has("golden_ticket"):
						opts.append(["Fly to Jubilee.", _travel_jubilee])
	elif Game.at_stage("cold_heart", 4) or Game.is_quest_done("cold_heart"):
		opts.append(["Set course for the Veil.", _launch_veil])
	opts.append(["Fly back to Port Halcyon.", _travel_halcyon])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("cold_heart", 4) else "The gate's heading is loaded. Ilsa's strapped in. Korr's... staying here."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(Glacier.point(Glacier.LANDING.x, Glacier.LANDING.y - 11.0, 0.5), PI)
	Game.player_position = player.global_position
	Game.has_position = true
	if Game.save_game():
		Game.notify.emit("Game saved. Health and bolts restored.", Color(0.5, 1.0, 0.6))
	Sfx.play("pickup", -2.0, 0.7)

func _travel_halcyon() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "halcyon"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/halcyon.tscn")

func _travel_solenne() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "solenne"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/solenne.tscn")

func _travel_meridian() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "meridian"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/meridian.tscn")

func _travel_vesper() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "vesper"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/vesper.tscn")

func _travel_farthing() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "farthing"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/farthing.tscn")

func _travel_jubilee() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "jubilee"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/jubilee.tscn")

func _travel_haven() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "haven"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/haven.tscn")

func _travel_seren() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "seren"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/seren.tscn")

func _travel_kaldra() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "kaldra"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/kaldra.tscn")

func _travel_oriel() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "oriel"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/oriel.tscn")

func _travel_embrys() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "embrys"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/embrys.tscn")

func _launch_veil() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("cold_heart"):
		Game.advance_quest("cold_heart")
	Game.location = "space"
	Game.flags["flight_leg"] = "tessaly"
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

# ================================================================== Cold Landing
func _on_reach_station() -> void:
	if not Game.at_stage("cold_landing", 0) or dialogue.active:
		return
	_set_checkpoint(markers["station_gate"].global_position + Vector3.UP * 0.3, player._facing)
	Game.advance_quest("cold_landing")
	Game.say("Brekke", "You there - the courier? Get inside the ring before the wind takes your ears. Operations, north side.")

func _talk_brekke() -> void:
	if Game.at_stage("cold_landing", 1):
		_talk([
			["Brekke", "Haldis Brekke, station chief. Your doctor friend says you're here about the glacier."],
			["Jax", "Jax Vega. Courier. I hear Krell's been busy."],
			["Brekke", "Three days ago they landed a drill crew on the north ice. Next morning, seismic charges. Every geothermal valve on the valley line froze solid."],
			["Brekke", "No valves, no heat. No heat, and in about two days this station becomes a very sad museum."],
			["Ilsa", "And the drilling has the rimebacks stampeding. Brekke lost a supply sled yesterday."],
			["Brekke", "So here's the deal, courier. Get my heat back on and I'll put you on the fastest trail to that glacier."],
			["Brekke", "Tove in the generator hall has a plan. Tove always has a plan."],
			["Jax", "Heat first, ancient vault second. Got it."],
		], func(): Game.advance_quest("cold_landing"))
		return
	if Game.at_stage("white_out", 2):
		_talk([
			["Brekke", "Heat's back on every line. I can feel my toes again. I'd forgotten I had toes."],
			["Brekke", "A deal's a deal. The north trail runs from our gate straight to the Krell dig. Their drill's right at the foot of the glacier."],
			["Ilsa", "That's exactly where the chart puts the vault door. Korr is practically knocking on it."],
			["Brekke", "Then go and knock louder. And courier - thank you. Olek will sort you out with supplies. On the house. Once."],
		], func(): Game.advance_quest("white_out"))
		return
	if Game.at_stage("white_out", 0) or Game.at_stage("white_out", 1):
		_talk([["Brekke", "Valves first, courier. East ridge, the south-east flats past the lake, and the west rise. Tove's got the tool for it."]])
		return
	_talk([["Brekke", ["Frostline's been here forty years. Krell won't be the thing that ends it.", "If you see Kasimir, tell him to stop feeding the rimebacks. He'll say he doesn't. He does.", "The aurora's brighter since the drilling started. I don't like that one bit."].pick_random()]])

# ================================================================== White Out
func _talk_tove() -> void:
	if Game.at_stage("white_out", 0):
		_talk([
			["Tove", "You're the courier? Brilliant. Hold this. No - the other end. The end that isn't humming."],
			["Tove", "The Arc Caster. I built it to blast the ice off the valves. Chain-lightning coil - it jumps between anything conductive."],
			["Jax", "Anything conductive. Like Krell robots."],
			["Tove", "Like Krell robots! I was hoping you'd say that."],
			["Tove", "Three valves: the east ridge, the flats south-east of the lake, and the west rise. Give each one a good jolt and they'll thaw."],
		], func():
			Game.give_weapon("arc")
			player.equip("arc")
			player._update_weapon_visibility()
			Sfx.play("pickup")
			Game.notify.emit("Got the Arc Caster  (5)  -  chain lightning that jumps between enemies", Color(0.75, 0.6, 1.0))
			Game.advance_quest("white_out"))
		return
	if Game.at_stage("white_out", 1):
		_talk([["Tove", "Aim for the valve housing and squeeze. The coil does the rest. Mind the rimebacks - they hate the noise almost as much as I hate Krell."]])
		return
	_talk([
		["Tove", ["The Arc Caster runs on the station's spare capacitors. If the lights flicker, that's you. Sorry. Not sorry.", "I'm working on a version that makes toast. For morale.", "Olek can soup up that coil if you bring him credits. He'll pretend he knows how. He doesn't. I do it for him."].pick_random()],
	])

func _on_valve_charged(i: int) -> void:
	Game.flags["valve_%d" % i] = true
	var left := 0
	for v in valves:
		if not v.lit:
			left += 1
	if Game.at_stage("white_out", 1):
		Game.add_quest_counter("white_out")
	if left == 0:
		Game.say("Pip", "Last valve's flowing! The whole line is warming up. Let's tell Brekke.")
	else:
		Game.say("Pip", ["Valve's open! I can hear the steam. %d to go.", "That's thawed. %d more."][randi() % 2] % left)

# ================================================================== Deep Cut
func _on_reach_dig() -> void:
	if not Game.at_stage("deep_cut", 0) or dialogue.active:
		return
	_set_checkpoint(markers["dig_gate"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("deep_cut")
	Sfx.set_music("battle")
	Game.say("Pip", "That drill is still running. Find the control console and shut it down before they break through.")
	get_tree().create_timer(4.0).timeout.connect(func():
		Game.say("Krell PA", "Intruder on the dig perimeter. All units respond. Commander Korr is not to be disturbed."))

func _shut_down_drill() -> void:
	Game.flags["drill_off"] = true
	vault["console_screen"].material_override = Build.glow(Color(0.3, 1.0, 0.5), 2.0)
	Sfx.play("engine", 0.0, 0.5)
	Sfx.play("alarm", -2.0, 0.8)
	FX.ring(drill_bit.global_position, Color(1.0, 0.6, 0.2), 6.0, 0.6)
	Game.advance_quest("deep_cut")
	Game.say("Pip", "Drill's offline! Oh. And they've called for backup. That's less good.")
	get_tree().create_timer(2.0).timeout.connect(_spawn_reinforcements)

func _spawn_reinforcements() -> void:
	var dc := Glacier.point(Glacier.DIG.x, Glacier.DIG.y)
	var wave := [["trooper", Vector3(-8, 0, 6)], ["trooper", Vector3(8, 0, 6)], ["trooper", Vector3(0, 0, 12)], ["hornet", Vector3(-6, 5, -4)], ["hornet", Vector3(6, 5, -4)]]
	_reinforcements.clear()
	for w in wave:
		var off: Vector3 = w[1]
		var p := Glacier.point(dc.x + off.x, dc.z + off.z, 0.4 if w[0] != "hornet" else 5.0)
		var e := Enemy.create(w[0], p)
		e.aggro_range = 60.0
		add_child(e)
		e.active = true
		e.defeated.connect(func(_e): _on_reinforcement_down())
		_reinforcements.append(e)
		FX.ring(p, Color(0.5, 0.85, 1.0), 2.5, 0.45)
		FX.flash(p + Vector3.UP, Color(0.5, 0.85, 1.0), 1.0, 0.2)
	Sfx.play("shield", -2.0, 0.6)

func _on_reinforcement_down() -> void:
	if not Game.at_stage("deep_cut", 2):
		return
	Game.add_quest_counter("deep_cut")
	if Game.at_stage("deep_cut", 3):
		Sfx.set_music("ice")
		_talk([
			["Pip", "That's the last of them. And look - the ice wall. They cut right through to the vault door."],
			["Pip", "One set of footprints going in. Big boots. Expensive boots."],
			["Jax", "Korr."],
			["Ilsa", "(over comms) Jax, I'm coming up the north trail. Don't touch anything that glows. Or hums. Or both."],
		])

func _enter_vault() -> void:
	if Game.at_stage("deep_cut", 3):
		Game.advance_quest("deep_cut")
	_launching = true
	player.controls_enabled = false
	await hud.fade_to(1.0, 0.5).finished
	player.recover_from_fall(vault["inside"], PI)
	_set_checkpoint(vault["inside"], PI)
	if Game.quests.has("cold_heart") and Game.quest_stage("cold_heart") < 2 and not Game.is_quest_done("cold_heart"):
		_move_npc("ilsa", _vp(3.5, 62.0), 180.0)
	await get_tree().create_timer(0.3).timeout
	_launching = false
	hud.fade_to(0.0, 0.6)
	if not Game.flags.has("vault_seen"):
		Game.flags["vault_seen"] = true
		await get_tree().create_timer(1.0).timeout
		Game.say("Ilsa", "Oh, Jax. Look at it. The wells along the hall - they're resonance batteries. That inner door won't open until they're charged.")

func _leave_vault() -> void:
	_launching = true
	player.controls_enabled = false
	await hud.fade_to(1.0, 0.5).finished
	player.recover_from_fall(vault["outside"], 0.0)
	_set_checkpoint(vault["outside"], 0.0)
	await get_tree().create_timer(0.3).timeout
	_launching = false
	hud.fade_to(0.0, 0.6)

# ================================================================== The Cold Heart
func _on_well_charged(i: int) -> void:
	Game.flags["well_%d" % i] = true
	Game.add_quest_counter("cold_heart")
	if Game.quest_stage("cold_heart") >= 1:
		_set_inner_door(true)
		Sfx.play("levelup", -2.0, 0.7)
		Game.say("Pip", "All three wells are singing. The inner door is open. Something beyond it just woke up.")
	else:
		Game.say("Ilsa", ["One! Look at the glyphs light up!", "Two! One more, Jax!"][min(Game.quests["cold_heart"]["counter"], 2) - 1])

func _on_enter_arena() -> void:
	if not Game.at_stage("cold_heart", 1) or _warden_fight or dialogue.active or warden == null:
		return
	if Game.flags.has("warden_met"):
		_start_warden()
		return
	Game.flags["warden_met"] = true
	_talk([
		["Pip", "Jax. The thing in the middle of the room. It just opened its eye."],
		["Pip", "Big crystal body. Big crystal fists. I'm going to guess it doesn't want visitors."],
		["Jax", "Then it should've put up a sign."],
	], _start_warden)

func _start_warden() -> void:
	_warden_fight = true
	_set_checkpoint(_vp(0, 9.0, 0.5), PI)
	hud.show_area("THE WARDEN")
	Sfx.set_music("battle")
	warden.activate()
	Game.notify.emit("Break the Warden's fists to drop its ward. The wrench hits crystal extra hard.", Color(0.6, 0.9, 1.0))

func _on_warden_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Pip", "Both fists down - its ward's gone! Hit the core with everything!")
	elif phase == 3:
		Game.say("Pip", "It's getting desperate. Watch for that low beam - jump it!")

func _on_warden_defeated() -> void:
	_warden_fight = false
	Sfx.set_music("ice")
	markers.erase("warden")
	warden = null
	await get_tree().create_timer(1.5).timeout
	Game.advance_quest("cold_heart")
	_set_chamber_door(true)
	Sfx.play("shield", 0.0, 0.5)
	_move_npc("ilsa", _vp(-3.0, -34.0), 180.0)
	Game.say("Pip", "The far door's open. And Jax - I'm reading a life sign in there. Human. Barely moving.")

func _on_enter_chamber() -> void:
	if not Game.at_stage("cold_heart", 2) or dialogue.active:
		return
	_set_checkpoint(markers["star_chamber"].global_position, PI)
	_talk([
		["Korr", "...Took you long enough, courier."],
		["Jax", "Korr. You look terrible."],
		["Korr", "Your crystal friend took exception to my squad. They recalled out. My beacon didn't fire."],
		["Korr", "Krell's board switched it off. A commander who loses twice is, apparently, a liability."],
		["Ilsa", "Jax - is that -"],
		["Korr", "Relax, doctor. I'm in no state to take anything off anyone."],
		["Jax", "What is this place, Korr?"],
		["Korr", "A gate. The Veil-builders left it here. Your lens is the key - it turns this thing into a map through the Veil."],
		["Korr", "Krell want what's on the other side. And they're not sending me next time. They're sending Director Vance. He brings a fleet."],
		["Jax", "Why tell me?"],
		["Korr", "Because they left me in a hole with a crystal monster. I'm petty. Get through that gate before Vance does."],
	], func(): Game.advance_quest("cold_heart"))

func _talk_ilsa() -> void:
	if Game.at_stage("cold_heart", 3):
		_talk([
			["Ilsa", "The lens fits the gate's focus. If I'm right, it'll give us a heading - a safe route into the Veil."],
			["Pip", "And if you're wrong?"],
			["Ilsa", "Then we'll have a very shiny ring and a very long walk home."],
		], func():
			_set_gate(true)
			FX.ring(gate["centre"] + Vector3(0, 1.0, 0), Color(0.7, 0.5, 1.0), 12.0, 0.8)
			Sfx.play("levelup", 0.0, 0.6)
			Sfx.play("crystal", 0.0, 0.7)
			await get_tree().create_timer(1.5).timeout
			_talk([
				["Ilsa", "...There. Coordinates. It's real, Jax. A route through the Veil."],
				["Jax", "Then let's beat Vance to it. Back to the Kestrel."],
				["Korr", "Go. Before I change my mind about being helpful."],
			], func():
				Game.advance_quest("cold_heart")
				_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)))
		return
	if Game.at_stage("cold_heart", 0):
		_talk([["Ilsa", "Three wells, three charges. Your Arc Caster should do it - the Veil-builders liked their electricity."]])
		return
	if Game.at_stage("cold_heart", 4) or Game.is_quest_done("cold_heart"):
		_talk([["Ilsa", "The heading's locked in. Whenever you're ready, captain."]])
		return
	if not Game.quests.has("cold_heart"):
		_talk([["Ilsa", ["Brekke's tougher than she looks. And she looks very tough.", "Did you see the aurora? I could study it for a lifetime. Later. Vault first.", "Korr's drill is right where the chart says. I hate it when he's right."].pick_random()]])
		return
	_talk([["Ilsa", "Be careful, Jax."]])

func _talk_korr() -> void:
	if Game.at_stage("cold_heart", 4) or Game.is_quest_done("cold_heart"):
		_talk([["Korr", ["Still here? Go. Vance won't wait for you.", "I'll find my own way off this rock. I always do.", "If you see Vance, hit him once for me. Hard."].pick_random()]])
		return
	_talk([["Korr", "Talk to the doctor. She's the one with the key."]])

# ================================================================== side jobs
func _talk_olek() -> void:
	_talk([
		["Olek", ["Olek's Cold Store. Everything's cold. That's not a slogan, it's a warning.", "Upgrades, supplies, frostbite cream. Two of those I can sell you.", "Tove does the clever bits. I do the prices. Everyone has a talent."].pick_random()],
		_choice([
			["Let's see the upgrades.", func(): menus.open("shop")],
			["Just warming up.", func(): pass],
		]),
	])

func _talk_saar() -> void:
	if not Game.quests.has("weather_eyes"):
		_talk([
			["Saar", "Dr. Anwen Saar, meteorology. You've arrived at a terrible time, which is the only time anyone arrives on Tessaly."],
			["Saar", "The Krell charges knocked out my four weather beacons. Without them, we won't see a blizzard until it's sitting in the canteen."],
			["Jax", "Four beacons. Where?"],
			["Saar", "The south-east and south-west ridges, the north-east ridge, and the old cairn north-west of the lake. There's a reset switch on each."],
		], func():
			Game.start_quest("weather_eyes")
			var have := 0
			for k in 4:
				if Game.flags.has("beacon_%d" % k):
					have += 1
			Game.quests["weather_eyes"]["counter"] = have
			if have >= 4:
				Game.advance_quest("weather_eyes"))
		return
	if Game.at_stage("weather_eyes", 1):
		_talk([
			["Saar", "All four reporting! Oh, look at that pressure front. Isn't it gorgeous? Horrifying. But gorgeous."],
			["Saar", "Thank you, courier. Here - the survey budget can spare this. Don't tell Brekke."],
		], func(): Game.advance_quest("weather_eyes"))
		return
	if Game.at_stage("weather_eyes", 0):
		_talk([["Saar", "The beacons light green once they're reset. Watch out for rimebacks near the ridges."]])
		return
	_talk([["Saar", ["The aurora's been pulsing in time with the glacier. Every eleven seconds. That's not normal. Nothing here is normal.", "Storm's coming in on Thursday. I know because of you.", "Ilsa says the vault has weather of its own. I'd give a lot to see that."].pick_random()]])

func _reset_beacon(i: int) -> void:
	Game.flags["beacon_%d" % i] = true
	_light_beacon(i)
	Sfx.play("objective")
	Game.add_quest_counter("weather_eyes")
	var have := 0
	for k in 4:
		if Game.flags.has("beacon_%d" % k):
			have += 1
	Game.notify.emit("Weather beacon reset  (%d / 4)" % have, Color(0.5, 0.85, 1.0))

func _light_beacon(i: int) -> void:
	var lamp: MeshInstance3D = beacons[i].get_node("Lamp")
	lamp.material_override = Build.glow(Color(0.3, 1.0, 0.5), 4.0)

func _talk_kasimir() -> void:
	if not Game.quests.has("frostjaw"):
		_talk([
			["Kasimir", "Kasimir. I hunt. Mostly I watch. Rimebacks are good animals, normally. Shy. They sing to each other across the ice."],
			["Kasimir", "But the drilling has driven the old bull mad. Old Frostjaw. He's denned up in the ice caves, west of the dig."],
			["Kasimir", "If he comes down to the station, people get hurt. Probably me. I'm the one who keeps feeding him."],
			["Jax", "I'm not putting down an animal for being angry."],
			["Kasimir", "No need. A rimeback that loses a fight goes to ground and stays there. Beat him and he'll leave us be."],
		], func():
			Game.start_quest("frostjaw")
			if Game.flags.has("frostjaw_beaten"):
				Game.advance_quest("frostjaw"))
		return
	if Game.at_stage("frostjaw", 1):
		_talk([
			["Kasimir", "You beat the old man? Ha! He'll be sulking in a snowdrift for a month."],
			["Kasimir", "Thank you, courier. Take this. And if you hear singing on the ice tonight - that's him, complaining about you."],
		], func(): Game.advance_quest("frostjaw"))
		return
	if Game.at_stage("frostjaw", 0):
		_talk([["Kasimir", "West of the dig, past the ice spires. He charges when he lowers his head. Don't be where his head is pointing."]])
		return
	_talk([["Kasimir", ["The rimebacks have calmed down since the drill stopped. You did that.", "Never run on the lake. The rimebacks can, you can't.", "Brekke thinks I feed them. I do. Don't tell her."].pick_random()]])

func _on_reach_den() -> void:
	if Game.flags.has("den_seen") or Game.flags.has("frostjaw_beaten"):
		return
	Game.flags["den_seen"] = true
	Game.say("Pip", "Big rimeback, dead ahead. That's got to be Old Frostjaw. He looks... annoyed.")

func _on_frostjaw_beaten(_e: Enemy) -> void:
	Game.flags["frostjaw_beaten"] = true
	markers.erase("frostjaw")
	frostjaw = null
	_marker("frostjaw", Glacier.point(Glacier.DEN.x, Glacier.DEN.y, 1.0))
	if Game.at_stage("frostjaw", 0):
		Game.advance_quest("frostjaw")
	Game.say("Pip", "He's off! Into the snow and gone. Kasimir will be pleased.")

func _on_datapad(p: Pickup) -> void:
	var pad: Array = QuestData.DATAPADS.get(p.uid, ["Datapad", ""])
	Game.notify.emit("Record found: %s  (J to read)" % pad[0], Color(0.4, 0.9, 1.0))
	Game.add_xp(20)

# ================================================================== death
func _on_player_died() -> void:
	Sfx.play("hurt", 0.0, 0.6)
	player.controls_enabled = false
	await hud.fade_to(1.0, 1.0).finished
	if _warden_fight and warden:
		_warden_fight = false
		Sfx.set_music("ice")
		for h in warden.hands:
			if is_instance_valid(h):
				h.queue_free()
		warden.queue_free()
		_spawn_warden()
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Cold. Very cold. Still standing.", "Okay. New plan.", "That was a warm-up. Literally, I'm freezing."].pick_random())
