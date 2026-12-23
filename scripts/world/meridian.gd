extends Node3D
## Meridian: the world at the end of the Builders' map, Episode 8's hub and missions. A tidally locked
## world where the Wayfarers, pilgrims of the Long Road, camp on the twilight line. Three waystones along
## the road open the Dusk Gate through the ridge; past it, on the night side, the Krell Board has built a
## tollhouse and survey beacons, and at the road's end Chairwoman Crane waits at the Lantern in her
## Executor. Two side jobs: lost Wayfarer lanterns for Elder Sefa, and Rook's bounty on the Collector.

const QuestData := preload("res://scripts/quests.gd")

var player: Player
var pip: Pip
var hud: HUD
var dialogue: DialogueUI
var menus: GameMenus
var sun: DirectionalLight3D

var ship_root: Node3D
var korr_ship: Node3D
var npcs := {}
var markers := {}
var doors := {}
var triggers: Array = []      # [centre, radius, callable]
var waystones: Array[ChimeLock] = []
var beacons: Array[ShieldGenerator] = []
var lanterns: Array[Node3D] = []
var gate_wall: StaticBody3D
var plaza_seal: StaticBody3D
var lantern_lamp: MeshInstance3D
var lantern_beam: MeshInstance3D
var executor: Executor
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _motes: CPUParticles3D
var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _area := ""
var _toll_alive: Array = []
var _reinforcements: Array = []
var _gate_open := false
var _fire_t := 0.0
var _campfire_light: OmniLight3D
var env: Environment

func _ready() -> void:
	Game.in_menu = false
	Game.location = "meridian"
	Game.markers = markers
	Terrain.height_override = Twilight.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("off_the_edge"):
		Game.start_quest("off_the_edge", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_scenery()
	_build_landing()
	_build_camp()
	_build_waystones()
	_build_gate()
	_build_lanterns()
	_build_tollhouse()
	_build_beacons()
	_build_collector_camp()
	_build_plaza()
	Starfall.add_to(self)
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Meridian built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("meridian")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("meridian_intro"):
		_intro()
	else:
		hud.show_area("MERIDIAN")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.14, 0.13, 0.32)
	sky_mat.sky_horizon_color = Color(0.92, 0.6, 0.45)
	sky_mat.sky_curve = 0.09
	sky_mat.ground_bottom_color = Color(0.1, 0.09, 0.16)
	sky_mat.ground_horizon_color = Color(0.6, 0.45, 0.5)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.06
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.ambient_light_color = Color(0.62, 0.56, 0.85)
	env.ambient_light_sky_contribution = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.5, 0.62)
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# The sun never moves on Meridian: it sits on the southern horizon forever
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.light_energy = 1.15
	sun.rotation_degrees = Vector3(-16, 8, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	add_child(sun)

func _build_terrain() -> void:
	var res := Twilight.RES
	var half := Twilight.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Twilight.height_at(-half + ix * step, -half + iz * step)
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
			var hl := heights[iz * n + maxi(ix - 1, 0)]
			var hr := heights[iz * n + mini(ix + 1, n - 1)]
			var hd := heights[maxi(iz - 1, 0) * n + ix]
			var hu := heights[mini(iz + 1, n - 1) * n + ix]
			normals[i] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			colors[i] = Twilight.ground_color(x, z, h, Twilight.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "meridian")
	GroundCover.add_to(self, "meridian", Twilight.path_distance)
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
		var p: Vector3 = [Vector3(0, 40, -192), Vector3(0, 40, 192), Vector3(-192, 40, 0), Vector3(192, 40, 0)][side]
		var s := Vector3(400, 140, 2) if side < 2 else Vector3(2, 140, 400)
		Build.collider_box(wall, s, p)

func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8282
	# The sun, fat and gold, parked on the southern horizon; the night side's stars to the north
	var sun_disc := Build.sphere(self, 70.0, Build.glow(Color(1.0, 0.75, 0.45), 2.2), Vector3(40, 30, 720), Vector3.ONE, 24)
	sun_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 140:
		var a := rng.randf_range(-1.3, 1.3)
		var el := rng.randf_range(0.15, 1.2)
		var sp := Vector3(sin(a) * cos(el), sin(el), -cos(a) * cos(el)) * 800.0
		var star := Build.sphere(self, rng.randf_range(0.8, 2.0), Build.glow(Color(0.85, 0.85, 1.0), 2.5), sp, Vector3.ONE, 4)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var moon := Build.sphere(self, 40.0, Build.glow(Color(0.7, 0.75, 0.95), 0.6), Vector3(-300, 260, -620), Vector3.ONE, 20)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Distant mesas: gold to the south, blue-black to the north
	for i in 24:
		var a2 := i * TAU / 24.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(270.0, 420.0)
		var hgt := rng.randf_range(30.0, 90.0)
		var rad := rng.randf_range(16.0, 34.0)
		var base := Vector3(sin(a2) * r, -6.0, cos(a2) * r)
		var col := Color(0.55, 0.38, 0.3) if base.z > 0.0 else Color(0.18, 0.17, 0.28)
		var m := Build.cyl(self, rad, hgt, Build.mat(col, 0.9), base + Vector3(0, hgt * 0.5, 0), Vector3.ZERO, rad * 0.8, 7)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var floor_plane := Build.box(self, Vector3(1400, 0.1, 1400), Build.mat(Color(0.25, 0.2, 0.26), 0.95), Vector3(0, -2.0, 0))
	floor_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drifting light-motes round the player: gold by day, violet by night
	_motes = CPUParticles3D.new()
	_motes.amount = 80
	_motes.lifetime = 6.0
	_motes.preprocess = 6.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(26, 5, 26)
	_motes.direction = Vector3(0, 1, 0)
	_motes.spread = 60.0
	_motes.initial_velocity_min = 0.2
	_motes.initial_velocity_max = 0.6
	_motes.gravity = Vector3(0.1, 0.05, 0)
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	_motes.mesh = q
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emat.albedo_color = Color(1.0, 0.85, 0.55)
	_motes.material_override = emat
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	# Rocks, glowreeds and sun-glass
	var rocks := []
	var rock_body := StaticBody3D.new()
	add_child(rock_body)
	for i in 120:
		var x := rng.randf_range(-185, 185)
		var z := rng.randf_range(-185, 185)
		if not _clear_ground(x, z, 4.0, 3.0):
			continue
		var s := rng.randf_range(0.6, 2.4)
		var p := Twilight.point(x, z, -s * 0.3)
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.9, s)), p))
		if s > 1.3:
			var cs := CollisionShape3D.new()
			var sph := SphereShape3D.new()
			sph.radius = s * 0.75
			cs.shape = sph
			cs.position = p
			rock_body.add_child(cs)
	var rm := SphereMesh.new()
	rm.radius = 1.0
	rm.height = 2.0
	rm.radial_segments = 6
	rm.rings = 4
	Foliage.rocks(self, rocks, Color(0.42, 0.36, 0.44))
	for i in 150:
		var x2 := rng.randf_range(-182, 182)
		var z2 := rng.randf_range(-182, 182)
		if not _clear_ground(x2, z2, 4.0, 4.0):
			continue
		var night := Twilight.north_side(Vector2(x2, z2))
		if not night and z2 > 90.0 and rng.randf() < 0.4:
			Twilight.sunglass(self, Twilight.point(x2, z2), rng.randf_range(0.8, 1.4), rng)
		else:
			Twilight.glowreed(self, Twilight.point(x2, z2, -0.1), rng.randf_range(0.7, 1.3), rng, night)
	# Builder pylons along the Long Road
	for k in 14:
		var t := float(k) / 13.0
		var rp := Vector2(-8, 66).lerp(Vector2(20, -34), t)
		if absf(rp.y - Twilight.ridge_z(rp.x)) < 12.0:
			continue
		Twilight.pylon(self, Twilight.point(rp.x + 4.5, rp.y))

func _clear_ground(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	if Vector2(x, z).distance_to(Starfall.SPOT) < 26.0:
		return false
	var p := Vector2(x, z)
	if Quarter.covers("meridian", p, zone_margin) or Twilight.in_zone(p, zone_margin) or Twilight.path_distance(p) < path_margin:
		return false
	if absf(z - Twilight.ridge_z(x)) < 14.0:
		return false
	for c in Twilight.LOST_LANTERNS:
		if p.distance_to(c) < 4.0:
			return false
	return true

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

# ================================================================== places
func _build_landing() -> void:
	var lp := Twilight.point(Twilight.LANDING.x, Twilight.LANDING.y)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	korr_ship = Tidelands.frigate(self, Twilight.point(Twilight.LANDING.x + 20.0, Twilight.LANDING.y + 6.0, -1.0), deg_to_rad(-20.0), 0.42)
	Build.label(korr_ship, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)
	for i in 4:
		var t := float(i) / 3.0
		var p := Vector2(-124, 122).lerp(Vector2(-96, 114), t)
		Twilight.lantern_post(self, Twilight.point(p.x + 3.0, p.y))

func _cp(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Twilight.point(Twilight.CAMP.x + dx, Twilight.CAMP.y + dz, lift)

func _build_camp() -> void:
	var tents := [
		["sefa", -14.0, -14.0, 4.2, Color(0.75, 0.42, 0.3), "ELDER'S TENT"],
		["rook", 16.0, -10.0, 3.6, Color(0.3, 0.55, 0.55), "ROOK'S DISC-WRIGHT"],
		["cook", -20.0, 10.0, 3.8, Color(0.85, 0.65, 0.3), "THE LONG TABLE"],
		["home1", 16.0, 15.0, 2.8, Color(0.55, 0.45, 0.65), ""],
		["home2", -2.0, 22.0, 2.8, Color(0.7, 0.35, 0.35), ""],
		["home3", 23.0, 2.0, 2.8, Color(0.45, 0.6, 0.4), ""],
		["home4", -24.0, -2.0, 2.8, Color(0.6, 0.55, 0.35), ""],
	]
	for t in tents:
		var dx: float = t[1]
		var dz: float = t[2]
		doors[t[0]] = Twilight.tent(self, _cp(dx, dz), atan2(-dx, -dz), t[3], t[4], t[5])
	# The fire circle at the heart of camp: a stone ring, a fire, and a pole hung with lanterns
	var c := _cp(0, 0)
	var ring := StaticBody3D.new()
	add_child(ring)
	ring.global_position = c
	for k in 10:
		var a := k * TAU / 10.0
		Build.box(ring, Vector3(0.7, 0.45, 0.5), Twilight.m_stone(), Vector3(cos(a) * 1.8, 0.22, sin(a) * 1.8), Vector3(0, -rad_to_deg(a), 0))
	Build.collider_cyl(ring, 2.1, 0.5, Vector3(0, 0.25, 0))
	Wayfarers.fire(ring)
	_campfire_light = Build.light(ring, Vector3(0, 1.6, 0), Color(1.0, 0.6, 0.3), 2.4, 18.0)
	var pole := Twilight.m_wood()
	Build.cyl(self, 0.14, 8.0, pole, c + Vector3(3.2, 4.0, -3.2))
	for k in 6:
		var a2 := k * TAU / 6.0
		var lp := c + Vector3(3.2, 7.0, -3.2) + Vector3(cos(a2) * 1.6, -0.6 - (k % 2) * 0.5, sin(a2) * 1.6)
		Build.cyl(self, 0.01, 1.0, pole, lp + Vector3(0, 0.5, 0))
		var lc: Color = [Color(1.0, 0.75, 0.4), Color(1.0, 0.5, 0.4), Color(0.7, 0.6, 1.0)][k % 3]
		Build.cyl(self, 0.18, 0.4, Build.glow(lc, 2.6), lp, Vector3.ZERO, 0.22, 8)
	Build.label(self, "WAYFARERS' REST", c + Vector3(3.2, 9.4, -3.2), Color(1.0, 0.85, 0.6), 64)
	_marker("camp_square", c + Vector3.UP)
	for i in 12:
		var a3 := i * TAU / 12.0
		var lp2 := Vector2(sin(a3), cos(a3)) * 30.0
		if Twilight.path_distance(Twilight.CAMP + lp2) < 5.0:
			continue
		Twilight.lantern_post(self, _cp(lp2.x, lp2.y))
	Wayfarers.dress(self)
	_marker("camp_gate", Twilight.point(Twilight.CAMP_GATE.x, Twilight.CAMP_GATE.y, 1.0))

func _build_waystones() -> void:
	for i in 3:
		var w: Vector2 = Twilight.WAYSTONES[i]
		var ws := ChimeLock.new()
		ws.label_text = ["WAYSTONE OF THE SETTING", "WAYSTONE OF THE LONG NOON", "WAYSTONE OF THE RISING"][i]
		add_child(ws)
		ws.global_position = Twilight.point(w.x, w.y)
		var idx := i
		ws.rung.connect(func(_l): _on_waystone_rung(idx))
		waystones.append(ws)
	_marker("waystone", waystones[0].global_position + Vector3.UP * 8.0)

func _build_gate() -> void:
	var gp := Twilight.gate_point()
	for side in [-1, 1]:
		Structures.stand(self, "ruins/gate_tower", gp + Vector3(8.0 * side, -0.4, 0), Vector3(2.6, 16.0, 2.6), Vector3(1.05, 1.28, 1.05), {"glyph_stone": Color(0.32, 0.28, 0.38), "rock_stone": Color(0.42, 0.37, 0.46), "glow_rune": Color(0.7, 0.55, 1.0)})
	gate_wall = StaticBody3D.new()
	add_child(gate_wall)
	gate_wall.global_position = gp
	var wall := Build.box(gate_wall, Vector3(14.0, 14.0, 0.4), Build.glow(Color(0.6, 0.45, 1.0, 0.45), 1.6), Vector3(0, 7.0, 0))
	wall.name = "Wall"
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		var line := Build.box(gate_wall, Vector3(14.0, 0.08, 0.45), Build.glow(Color(0.85, 0.7, 1.0), 3.0), Vector3(0, 1.5 + k * 2.8, 0))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(gate_wall, Vector3(14.0, 14.0, 1.0), Vector3(0, 7.0, 0))
	Build.label(self, "THE DUSK GATE", gp + Vector3(0, 17.5, 0), Color(0.85, 0.75, 1.0), 64)
	Build.label(self, "THE DUSK WALL", Twilight.point(-80, Twilight.ridge_z(-80) + 18.0, 20.0), Color(0.95, 0.75, 0.6), 72)
	_marker("dusk_gate", gp + Vector3(0, 1.0, 6.0))
	_marker("gate_north", gp + Vector3(0, 1.0, -16.0))

func _set_gate(open: bool, animate: bool) -> void:
	_gate_open = open
	gate_wall.collision_layer = 0 if open else 1
	if open and animate:
		var tw := gate_wall.create_tween()
		tw.tween_property(gate_wall, "scale", Vector3(1.0, 0.02, 1.0), 1.6).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): gate_wall.visible = false)
		FX.ring(gate_wall.global_position + Vector3.UP * 0.3, Color(0.75, 0.6, 1.0), 10.0, 0.6)
		FX.sparks(gate_wall.global_position + Vector3.UP * 6.0, Color(0.8, 0.7, 1.0), 40, 9.0)
		Sfx.play_at("shield", gate_wall.global_position, 6.0, 0.5)
		Sfx.play("crystal", 0.0, 0.5)
	else:
		gate_wall.visible = not open
		gate_wall.scale = Vector3.ONE

func _build_lanterns() -> void:
	for i in Twilight.LOST_LANTERNS.size():
		var c2: Vector2 = Twilight.LOST_LANTERNS[i]
		var root := Twilight.lost_lantern(self, Twilight.point(c2.x, c2.y))
		lanterns.append(root)
		var idx := i
		Interactable.create(self, root.global_position + Vector3.UP * 0.8, "Take the lost lantern", func(): _take_lantern(idx), 2.6, func():
			return Game.at_stage("wayfinding", 0) and not Game.flags.has("lantern_%d" % idx))
	_marker("lost_lantern", lanterns[0].global_position + Vector3.UP * 2.5)

func _th(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Twilight.point(Twilight.TOLLHOUSE.x + dx, Twilight.TOLLHOUSE.y + dz, lift)

func _build_tollhouse() -> void:
	Twilight.prefab(self, _th(-14, -6), deg_to_rad(10.0), Vector3(10, 6, 7), "KRELL BOARD TOLLHOUSE")
	Twilight.prefab(self, _th(12, -12), deg_to_rad(-8.0), Vector3(7, 4, 6), "")
	Foundry.pad(self, _th(4, -16), 5.0)
	Foundry.dropship(self, _th(4, -16, 0.3), deg_to_rad(15.0), 0.9)
	# The gate across the road. It has walls either side of it, and then it has the whole of the rest of the desert
	var gate := StaticBody3D.new()
	add_child(gate)
	gate.global_position = _th(2, 13.5, -0.05)
	var arch := Models.place(gate, "krell/toll_gate")
	Models.part(arch, "boom").add_child(Boom.new())
	for side in [-1, 1]:
		Build.collider_box(gate, Vector3(3.2, 6.8, 3.6), Vector3(5.4 * side, 3.4, 0))
	Build.collider_box(gate, Vector3(13.2, 1.6, 2.4), Vector3(0, 7.4, 0))
	var words := Build.label(gate, "ROAD USE   40 CR   PER TRAVELLER", Vector3(0, 7.4, 1.18), Color(1.0, 0.8, 0.3), 88, false)
	words.pixel_size *= 0.8
	for side in [-1, 1]:
		Build.light(gate, Vector3(4.6 * side, 7.8, 3.0), Color(1.0, 0.8, 0.5), 2.2, 13.0)
	for g in [["krell/yard_wall", -9.6, 13.5, 0.0, 0.86, Vector3(5.8, 4.0, 1.5)], ["krell/yard_wall", -15.4, 12.6, 14.0, 0.86, Vector3(5.8, 4.0, 1.5)], ["krell/yard_wall", 13.6, 13.5, 0.0, 0.86, Vector3(5.8, 4.0, 1.5)], ["krell/yard_wall", 19.4, 12.4, -16.0, 0.86, Vector3(5.8, 4.0, 1.5)],
		["krell/tower", -21.0, -14.0, 40.0, 0.72, Vector3(4.6, 11.0, 4.6)], ["krell/flak", 17.0, -3.0, 20.0, 0.95, Vector3(2.9, 3.0, 2.9)], ["krell/tank", 21.0, -13.0, 60.0, 0.55, Vector3(3.6, 4.4, 3.6)], ["krell/tank", 21.6, -18.2, 100.0, 0.55, Vector3(3.6, 4.4, 3.6)],
		["props/prop_container", -4.6, -14.6, 80.0, 1.0, Vector3(2.4, 2.2, 5.0)], ["dress/generator", -7.4, -1.2, 100.0, 1.2, Vector3(2.0, 1.4, 1.2)], ["dress/barrier", -2.6, 17.6, 10.0, 1.0, Vector3(2.0, 1.0, 0.8)], ["dress/barrier", 6.8, 17.8, -12.0, 1.0, Vector3(2.0, 1.0, 0.8)]]:
		var at := _th(g[1], g[2], -0.06)
		if g[0] != "dress/barrier" and Twilight.path_distance(Vector2(at.x, at.z)) < 2.4:
			continue
		Structures.stand(self, g[0], at, g[5], g[4], {}, g[3])
	# People who would not pay, and what was taken off them
	for g in [["outlands/bow_wagon", 11.8, 20.6, 210.0, 1.0, Vector3(3.0, 3.6, 5.2)], ["dress/cart", -7.4, 20.4, 160.0, 1.2, Vector3(1.9, 1.4, 3.0)], ["dress/cart", 7.6, 24.2, 190.0, 1.2, Vector3(1.9, 1.4, 3.0)], ["dress/parcel_heap", -10.6, 8.6, 30.0, 0.8, Vector3(2.6, 1.6, 2.6)], ["parcel_stack", -12.8, 7.2, 70.0, 0.7, Vector3(1.9, 1.9, 1.3)], ["props/prop_campfire", -10.8, 23.0, 0.0, 1.0, Vector3.ZERO]]:
		var at := _th(g[1], g[2], 0.0)
		if Twilight.path_distance(Vector2(at.x, at.z)) < 2.4:
			continue
		if g[5] == Vector3.ZERO:
			Models.place(self, g[0], at, g[3], g[4])
			Build.light(self, at + Vector3.UP * 1.2, Color(1.0, 0.6, 0.3), 1.8, 9.0)
		else:
			Structures.stand(self, g[0], at, g[5], g[4], {"paint_red": Color(0.3, 0.4, 0.5)} if g[0] == "outlands/bow_wagon" else {}, g[3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 8686
	for i in 8:
		Tidelands.crate(self, _th(rng.randf_range(-20, 20), rng.randf_range(-4, 12)), rng.randf() * 90.0)
	for side in [-1, 1]:
		Glacier.floodlight(self, _th(side * 20.0, 12.0), PI)
	_marker("tollhouse", _th(0, 4, 1.0))

func _build_beacons() -> void:
	for i in 3:
		var c: Vector2 = Twilight.BEACONS[i]
		var base := Twilight.point(c.x, c.y)
		Build.cyl(self, 0.4, 14.0, Twilight.m_steel(), base + Vector3(0, 7.0, -2.5))
		Build.box(self, Vector3(2.2, 1.0, 2.2), Twilight.m_krell(), base + Vector3(0, 14.0, -2.5))
		var dish := Build.cyl(self, 1.6, 0.2, Twilight.m_steel(), base + Vector3(0, 15.0, -2.5), Vector3(30, i * 60.0, 0), -1.0, 12)
		dish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		Build.label(self, "BOARD SURVEY - CLAIM %d" % (40 + i), base + Vector3(0, 17.0, -2.5), Color(1.0, 0.8, 0.3), 44)
		var g := ShieldGenerator.new()
		g.label_text = "SURVEY BEACON"
		g.max_hp = 300.0
		g.hp = 300.0
		add_child(g)
		g.global_position = base + Vector3(0, 0, 1.0)
		var idx := i
		g.destroyed.connect(func(_g): _on_beacon_down(idx))
		beacons.append(g)
	_marker("beacon", beacons[0].global_position + Vector3.UP * 4.0)

func _build_collector_camp() -> void:
	var c := Twilight.COLLECTOR
	Twilight.prefab(self, Twilight.point(c.x + 6.0, c.y - 6.0), deg_to_rad(-20.0), Vector3(6, 4, 5), "")
	# Cages with nothing in them now, thankfully
	for k in 3:
		var cp := Twilight.point(c.x - 8.0 + k * 4.0, c.y + 6.0)
		var cage := StaticBody3D.new()
		add_child(cage)
		cage.global_position = cp
		for bx in 4:
			for bz in [-1, 1]:
				Build.cyl(cage, 0.05, 2.4, Twilight.m_dark(), Vector3(-0.9 + bx * 0.6, 1.2, 0.9 * bz))
		Build.box(cage, Vector3(2.0, 0.15, 2.0), Twilight.m_steel(), Vector3(0, 2.45, 0))
		Build.collider_box(cage, Vector3(2.0, 2.5, 2.0), Vector3(0, 1.25, 0))
	Build.label(self, "COLLATERAL HOLDING", Twilight.point(c.x - 4.0, c.y + 6.0, 4.0), Color(1.0, 0.8, 0.3), 44)
	_marker("collector_camp", Twilight.point(c.x, c.y, 1.0))

func _pz(lift := 0.0) -> Vector3:
	return Vector3(Twilight.LANTERN.x, Twilight.NORTH_H + lift, Twilight.LANTERN.y)

func _build_plaza() -> void:
	var c := _pz()
	StarFloor.make(self, c, Twilight.ARENA_R, Build.mat(Color(0.66, 0.58, 0.62), 0.75, 0.0, 0.0, "stone"), Build.mat(Color(0.2, 0.18, 0.3), 0.55, 0.1, 0.0, "stone"), Build.mat(Color(0.95, 0.7, 0.34), 0.42, 0.25, 0.12), Color(1.0, 0.84, 0.5))
	# Lamp pillars round the plaza
	for i in 8:
		var a := PI * 0.125 + i * TAU / 8.0
		var pp := c + Vector3(sin(a) * (Twilight.ARENA_R - 3.0), 0, cos(a) * (Twilight.ARENA_R - 3.0))
		if pp.z > c.z + Twilight.ARENA_R - 8.0 and absf(pp.x - c.x) < 8.0:
			continue
		var py := Structures.stand(self, "ruins/road_post", pp - Vector3(0, 0.1, 0), Vector3(1.4, 5.0, 1.4), Vector3(1.9, 1.35, 1.9), {"glyph_stone": Color(0.52, 0.46, 0.52)}, rad_to_deg(a))
		Build.light(py, Vector3(0, 5.9, 0), Color(1.0, 0.8, 0.45), 1.2, 10.0)
	# The Lantern itself, behind the plaza
	var tower_at := c + Vector3(0, 0, -(Twilight.ARENA_R + 13.0))
	tower_at.y = Twilight.height_at(tower_at.x, tower_at.z)
	lantern_lamp = Twilight.lantern_tower(self, tower_at)
	lantern_beam = Build.cyl(self, 1.4, 300.0, Build.glow(Color(1.0, 0.85, 0.5, 0.5), 2.5), tower_at + Vector3(0, 69.0 + 150.0, 0), Vector3.ZERO, -1.0, 10)
	lantern_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern_beam.visible = false
	Build.label(self, "THE LANTERN", tower_at + Vector3(0, 82.0, 0), Color(1.0, 0.85, 0.55), 140)
	# A hardlight seal across the plaza's south entrance, raised by the Board for the duel
	plaza_seal = StaticBody3D.new()
	add_child(plaza_seal)
	plaza_seal.global_position = c + Vector3(0, 0, Twilight.ARENA_R + 3.0)
	var sm := Build.box(plaza_seal, Vector3(16.0, 8.0, 0.3), Build.glow(Color(1.0, 0.8, 0.3, 0.4), 1.6), Vector3(0, 4.0, 0))
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(plaza_seal, Vector3(16.0, 10.0, 1.0), Vector3(0, 5.0, 0))
	_set_seal(false)
	_marker("lantern", c + Vector3(0, 1.0, Twilight.ARENA_R - 2.0))

func _set_seal(on: bool) -> void:
	plaza_seal.visible = on
	plaza_seal.collision_layer = 1 if on else 0

func _light_lantern(animate: bool) -> void:
	Twilight.light_tower(lantern_lamp)
	lantern_beam.visible = true
	if animate:
		lantern_beam.scale = Vector3(1, 0.01, 1)
		var tw := lantern_beam.create_tween()
		tw.tween_property(lantern_beam, "scale", Vector3.ONE, 2.0).set_trans(Tween.TRANS_SINE)
		Sfx.play("crystal", 6.0, 0.35)
		FX.flash(lantern_lamp.global_position, Color(1.0, 0.85, 0.5), 20.0, 0.8)

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = doors[key]
	var c := _cp(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.3
	p.y = Twilight.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _build_npcs() -> void:
	var at: Array
	at = _door_npc("sefa", 2.6)
	npcs["sefa"] = NPC.create(self, "sefa", "Elder Sefa Tull", "Elder of the Wayfarers", at[0], at[1],
		_style(Color(0.5, 0.34, 0.26), Color(0.85, 0.85, 0.85), "bun", Color(0.55, 0.3, 0.25), Color(0.85, 0.65, 0.35), Color(0.35, 0.25, 0.2), {"scale": 0.98}), _talk_sefa)
	at = _door_npc("rook", 2.4)
	npcs["rook"] = NPC.create(self, "rook", "Rook Adeyemi", "Wayfarer scout and disc-wright", at[0], at[1],
		_style(Color(0.4, 0.27, 0.2), Color(0.08, 0.06, 0.05), "short", Color(0.25, 0.42, 0.4), Color(0.85, 0.62, 0.3), Color(0.22, 0.2, 0.18), {"gloves": Color(0.4, 0.28, 0.18), "boots": Color(0.25, 0.18, 0.12)}), _talk_rook)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", ship_root.global_position + Vector3(4, 0, -6), 180.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Ex-Krell", korr_ship.global_position + Vector3(-6, 0, 4), 200.0, _korr_style(), _talk_korr)
	_korr_at("landing")
	for id in ["sefa", "rook", "ilsa", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["sefa"].marker_check = func():
		if Game.at_stage("off_the_edge", 1): return "!"
		if Game.is_quest_done("off_the_edge") and not Game.quests.has("wayfinding"): return "!"
		if Game.at_stage("wayfinding", 1): return "?"
		return ""
	npcs["rook"].marker_check = func():
		if Game.at_stage("the_long_road", 0): return "!"
		if Game.is_quest_done("the_long_road") and not Game.quests.has("collector"): return "!"
		if Game.at_stage("collector", 1): return "?"
		return ""
	npcs["korr"].marker_check = func(): return "!" if Game.at_stage("toll_road", 2) else ""
	npcs["ilsa"].marker_check = func(): return "!" if Game.at_stage("the_lantern", 2) else ""
	var folk := [
		["Old Teodor", Color(0.6, 0.4, 0.3), -8.0, 12.0, "I've walked this road sixty years. Never reached the Lantern. Never needed to. The walking's the point."],
		["Mira Kell", Color(0.35, 0.5, 0.6), 8.0, -4.0, "The Board charges forty credits to walk a road the Builders gave away. Forty! I've never held forty credits in my life."],
		["Little Bo", Color(0.8, 0.55, 0.3), 10.0, 6.0, "Is that a real robot? Does it bite? Can I keep it?"],
		["Anwen", Color(0.55, 0.35, 0.6), -12.0, -2.0, "Keep the sun on your left cheek and the night on your right, and you'll never lose the road."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[4]
		var style := _style(Color(0.55, 0.38, 0.28) if nm.begins_with("Old") else Color(0.82, 0.66, 0.54), Color(0.12, 0.09, 0.07), ["short", "long", "bun"][randi() % 3], f[1], Color(0.85, 0.65, 0.35), Color(0.3, 0.24, 0.2), {"hat": ["", "cap", ""][randi() % 3], "scale": 0.7 if nm == "Little Bo" else 1.0})
		var npc := NPC.create(self, nm.to_lower().replace(" ", "_"), nm, "", _cp(f[2], f[3]), randf() * 360.0, style, func():
			_talk([[nm, line]]))
		npc.wander = true

func _move_npc(id: String, p: Vector3, yaw_deg: float) -> void:
	var n: NPC = npcs[id]
	n.position = p
	n._home = p
	n._target = p
	n._base_yaw = deg_to_rad(yaw_deg)
	n.model.rotation.y = n._base_yaw

func _ilsa_at(where: String) -> void:
	match where:
		"camp":
			var at := _door_npc("sefa", -2.6)
			_move_npc("ilsa", at[0], at[1])
		"approach":
			_move_npc("ilsa", Twilight.point(Twilight.LANTERN.x + 4.0, Twilight.LANTERN.y + Twilight.ARENA_R + 10.0), 180.0)
		"plaza":
			_move_npc("ilsa", _pz() + Vector3(-5.0, 0, 8.0), 180.0)
		_:
			_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)

func _korr_at(where: String) -> void:
	match where:
		"tollhouse":
			_move_npc("korr", _th(2.0, 2.0), 180.0)
		"approach":
			_move_npc("korr", Twilight.point(Twilight.LANTERN.x - 4.0, Twilight.LANTERN.y + Twilight.ARENA_R + 10.0), 180.0)
		"plaza":
			_move_npc("korr", _pz() + Vector3(5.0, 0, 9.0), 200.0)
		_:
			_move_npc("korr", Twilight.point(Twilight.LANDING.x + 10.0, Twilight.LANDING.y - 2.0), 200.0)

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		# The day side: duskhound packs and Board patrols on the road
		["duskhound", Vector2(-130, 60), false], ["duskhound", Vector2(-137, 65), false], ["duskhound", Vector2(-138, 30), true],
		["duskhound", Vector2(4, 84), false], ["duskhound", Vector2(-3, 90), false], ["scrapper", Vector2(-4, 54), false],
		["trooper", Vector2(90, 118), false], ["duskhound", Vector2(110, 96), false], ["hornet", Vector2(96, 124), false],
		["duskhound", Vector2(130, 60), false], ["duskhound", Vector2(137, 65), false], ["duskhound", Vector2(132, 70), false],
		["trooper", Vector2(14, 28), false], ["trooper", Vector2(28, 24), false], ["hornet", Vector2(20, 32), false],
		# The night side: the road north, the beacons and the Lantern approach
		["trooper", Vector2(30, -48), false], ["aegis", Vector2(14, -52), false], ["duskhound", Vector2(40, -40), false],
		["aegis", Vector2(104, -66), false], ["trooper", Vector2(118, -52), false],
		["trooper", Vector2(38, -118), false], ["hornet", Vector2(22, -130), false], ["duskhound", Vector2(34, -132), false],
		["aegis", Vector2(124, -122), false], ["trooper", Vector2(138, -138), false], ["hornet", Vector2(126, -112), false],
		["duskhound", Vector2(-30, -70), false], ["aegis", Vector2(-44, -84), false], ["trooper", Vector2(-56, -88), true],
	]
	for s in packs:
		var p2: Vector2 = s[1]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var nm := ""
		if s[2]:
			nm = "Alpha Duskhound" if s[0] == "duskhound" else "Board Sergeant Hale"
		var e := Enemy.create(s[0], Twilight.point(p2.x, p2.y, lift), s[2], nm)
		e.aggro_range = 18.0
		add_child(e)
	if not Game.flags.has("collector_dead"):
		var c := Twilight.COLLECTOR
		var col := Enemy.create("trooper", Twilight.point(c.x, c.y, 0.6), true, "The Collector")
		col.max_hp *= 2.6
		col.hp = col.max_hp
		col.scale = Vector3.ONE * 1.2
		col.aggro_range = 22.0
		add_child(col)
		col.defeated.connect(_on_collector_down)
		markers["collector"] = col
		for o in [[Vector2(-6, 4), "aegis"], [Vector2(6, 4), "aegis"], [Vector2(0, -7), "trooper"], [Vector2(4, -4), "duskhound"]]:
			var off: Vector2 = o[0]
			var g := Enemy.create(o[1], Twilight.point(c.x + off.x, c.y + off.y, 0.4))
			g.aggro_range = 22.0
			add_child(g)
	if not (Game.is_quest_done("toll_road") or Game.quest_stage("toll_road") >= 2 or Game.flags.has("toll_clear")):
		_spawn_garrison()
	var past := Game.is_quest_done("the_lantern") or Game.quest_stage("the_lantern") >= 2
	_spawn_executor(past)

func _spawn_garrison() -> void:
	var garrison := [
		["trooper", Vector3(-6, 0, 8), false], ["aegis", Vector3(6, 0, 10), false], ["trooper", Vector3(12, 0, 2), false],
		["duskhound", Vector3(0, 0, 2), false], ["hornet", Vector3(4, 5, 4), false], ["aegis", Vector3(-12, 0, 4), false],
		["trooper", Vector3(-4, 0, -2), false], ["bruiser", Vector3(2, 0, 12), true],
	]
	_toll_alive.clear()
	for g in garrison:
		var off: Vector3 = g[1]
		var p := _th(off.x, off.z, 0.4 if g[0] != "hornet" else 5.0)
		var e := Enemy.create(g[0], p, g[2], "Tollmaster Vey" if g[2] else "")
		e.aggro_range = 22.0
		add_child(e)
		e.defeated.connect(_on_toll_enemy_down)
		_toll_alive.append(e)

func _spawn_executor(wrecked: bool) -> void:
	executor = Executor.new()
	executor.arena_center = _pz()
	executor.floor_y = Twilight.NORTH_H
	executor.arena_radius = Twilight.ARENA_R
	add_child(executor)
	if wrecked:
		executor.rest_wrecked()
		return
	executor.defeated.connect(_on_executor_defeated)
	executor.phase_changed.connect(_on_executor_phase)
	executor.call_reinforcements.connect(_on_executor_reinforcements)
	markers["executor"] = _marker("executor_spot", executor.walker_position())

func _build_pickups() -> void:
	var pads_at := {
		"pad_m_landing": Twilight.point(-112, 128, 0.6), "pad_m_camp": _cp(-6, -18, 0.6),
		"pad_m_toll": _th(-4, 6, 0.6), "pad_m_lantern": Twilight.point(Twilight.LANTERN.x + 6.0, Twilight.LANTERN.y + Twilight.ARENA_R + 8.0, 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for i in 3:
		var a: Vector2 = Twilight.WAYSTONES[i]
		Pickup.place(self, Twilight.point(a.x + 6.0, a.y + 5.0, 0.6), "health", 25)
	for s in [[Vector2(-70, 70), "bolts"], [Vector2(-10, 90), "health"], [Vector2(40, 100), "bolts"], [Vector2(110, 70), "health"],
			[Vector2(20, 30), "health"], [Vector2(24, -40), "health"], [Vector2(40, -70), "bolts"], [Vector2(96, -100), "health"], [Vector2(-36, -76), "bolts"], [Vector2(140, -40), "health"]]:
		Pickup.place(self, Twilight.point(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)
	for k in 4:
		var a2 := PI * 0.25 + k * TAU / 4.0
		var r := Twilight.ARENA_R - 4.0
		var pp := _pz(0.6) + Vector3(sin(a2) * r, 0, cos(a2) * r)
		Pickup.place(self, pp, "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := Twilight.point(Twilight.LANDING.x, Twilight.LANDING.y - 11.0, 0.5)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_m"):
		var cp: Array = Game.flags["checkpoint_m"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Twilight.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "ROOK'S DISC-WRIGHT"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["camp_gate"].global_position, 12.0, _on_reach_camp],
		[markers["gate_north"].global_position, 9.0, _on_cross_gate],
		[markers["dusk_gate"].global_position, 10.0, _on_see_gate],
		[markers["tollhouse"].global_position, 28.0, _on_near_tollhouse],
		[_pz(), 22.0, _on_enter_plaza],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing site", Twilight.LANDING], ["Wayfarers' Rest", Twilight.CAMP], ["The Dusk Gate", Vector2(Twilight.GATE_X, Twilight.ridge_z(Twilight.GATE_X))],
		["Krell tollhouse", Twilight.TOLLHOUSE], ["Collector's camp", Twilight.COLLECTOR], ["The Lantern", Twilight.LANTERN]]
	return {"title": "MERIDIAN  -  THE LONG ROAD", "half": Twilight.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Twilight.height_at(x, z)
	var c := Twilight.ground_color(x, z, h, Twilight.path_distance(Vector2(x, z)))
	var base := Twilight.NORTH_H if Twilight.north_side(Vector2(x, z)) else Twilight.LOW_H
	return c.darkened(clampf((h - base - 4.0) / 40.0, 0.0, 0.35))

# ================================================================== state
func _restore_state() -> void:
	var rung := 0
	for i in 3:
		if Game.flags.has("waystone_%d" % i):
			waystones[i].set_lit(true)
			rung += 1
		if Game.flags.has("beacon_%d" % i):
			beacons[i].set_broken(true)
	for i in Twilight.LOST_LANTERNS.size():
		if Game.flags.has("lantern_%d" % i):
			lanterns[i].visible = false
	_set_gate(rung >= 3, false)
	if Game.at_stage("toll_road", 1) and Game.flags.has("toll_clear"):
		Game.advance_quest("toll_road")
	var lit := Game.is_quest_done("the_lantern") or Game.quest_stage("the_lantern") >= 2
	if lit:
		_light_lantern(false)
	if lit and not (Game.is_quest_done("the_lantern") or Game.quest_stage("the_lantern") >= 3):
		_korr_at("plaza")
		_ilsa_at("plaza")
	elif lit:
		_korr_at("landing")
		_ilsa_at("ship")
	elif Game.is_quest_done("toll_road") or Game.quests.has("the_lantern"):
		_korr_at("approach")
		_ilsa_at("approach")
	elif Game.quest_stage("toll_road") >= 2:
		_korr_at("tollhouse")
		_ilsa_at("camp")
	elif Game.quests.has("the_long_road") or Game.quest_stage("off_the_edge") >= 1:
		_ilsa_at("camp")
	var w := "disc" if Game.weapons.has("disc") else ("grav" if Game.weapons.has("grav") else ("prism" if Game.weapons.has("prism") else ""))
	player.equip(w)

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_m"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_motes.global_position = player.global_position + Vector3(0, 0.5, 0)
	var night := Twilight.north_side(Vector2(player.global_position.x, player.global_position.z))
	(_motes.material_override as StandardMaterial3D).albedo_color = Color(0.75, 0.65, 1.0) if night else Color(1.0, 0.85, 0.55)
	env.ambient_light_energy = move_toward(env.ambient_light_energy, 1.05 if night else 0.65, delta * 0.2)
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
		_check_area()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.dead and not _fight:
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	_fire_t += delta
	_campfire_light.light_energy = 2.2 + sin(_fire_t * 11.0) * 0.25 + sin(_fire_t * 17.0) * 0.15
	for l in lanterns:
		if l.visible:
			l.get_node("Spin").rotation.y += delta * 0.8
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
		if Vector2(p.x - c.x, p.z - c.z).length() < t[1] and absf(p.y - c.y) < 8.0:
			t[2].call()

func _check_area() -> void:
	var p := player.global_position
	var p2 := Vector2(p.x, p.z)
	var id := ""
	if p2.distance_to(Twilight.LANTERN) < Twilight.ARENA_R + 2.0:
		id = "plaza"
	elif p2.distance_to(Twilight.TOLLHOUSE) < 28.0:
		id = "toll"
	elif p2.distance_to(Twilight.COLLECTOR) < 18.0:
		id = "collector"
	elif p2.distance_to(Twilight.CAMP) < 32.0:
		id = "camp"
	elif p2.distance_to(Twilight.LANDING) < 20.0:
		id = "landing"
	elif absf(p.x - Twilight.GATE_X) < 12.0 and absf(p.z - Twilight.ridge_z(p.x)) < 14.0:
		id = "gate"
	elif Twilight.north_side(p2):
		id = "night"
	else:
		id = "day"
	if id != _area:
		_area = id
		var names := {"plaza": "THE LANTERN", "toll": "KRELL TOLLHOUSE", "collector": "THE COLLECTOR'S CAMP", "camp": "WAYFARERS' REST\nCamp on the twilight line",
			"landing": "LANDING SITE\nMeridian", "gate": "THE DUSK GATE", "night": "THE NIGHTSIDE", "day": "THE LONG NOON"}
		if not _fight:
			hud.show_area(names[id])

func _update_dynamic_markers() -> void:
	for i in 3:
		if not waystones[i].lit:
			markers["waystone"].global_position = waystones[i].global_position + Vector3.UP * 8.0
			break
	for i in 3:
		if not beacons[i].broken:
			markers["beacon"].global_position = beacons[i].global_position + Vector3.UP * 4.0
			break
	for i in Twilight.LOST_LANTERNS.size():
		if not Game.flags.has("lantern_%d" % i):
			markers["lost_lantern"].global_position = lanterns[i].global_position + Vector3.UP * 2.5
			break
	if executor and is_instance_valid(executor) and markers.has("executor"):
		var dr: Array = executor.drone_positions()
		if executor.exposed or dr.is_empty():
			markers["executor"].global_position = executor.core_position() + Vector3.UP * 2.5
		else:
			markers["executor"].global_position = dr[0] + Vector3.UP * 1.5

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["meridian_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 8\nTHE LONG ROAD")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("MERIDIAN\nThe edge of the map")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Down. Gently, for once. Jax, the sun isn't moving. At all. I've checked twice."],
		["Ilsa", "Tidally locked. One side always day, one side always night. And look - there's a road. A Builder road, running straight north into the dark."],
		["Korr", "(climbing out of the Verdict) And the Ledger's parked in orbit right over the end of it. Crane didn't need the Titan's map. She followed ours."],
		["Jax", "Then she's ahead of us. Fine. We've caught up with worse."],
		["Pip", "Campfires to the east. People! On a world at the edge of nowhere. I'd like to meet them before anyone shoots at anything."],
		["Korr", "I'll watch the ships. Go and make friends, Vega."],
	], func():
		Game.quest_updated.emit("off_the_edge")
		Game.notify.emit("Duskhounds hunt in packs and charge from range. Keep moving.", Color(0.8, 0.7, 1.0))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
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
	elif Game.at_stage("the_lantern", 3) or Game.is_quest_done("the_lantern"):
		opts.append(["Lift off. Follow the road.", _launch_meridian])
	opts.append(["Fly back to Kaldra.", func(): _travel("kaldra")])
	opts.append(["Fly back to Oriel.", func(): _travel("oriel")])
	opts.append(["Fly back to Embrys.", func(): _travel("embrys")])
	opts.append(["Fly back to Solenne.", func(): _travel("solenne")])
	opts.append(["Fly back to Tessaly.", func(): _travel("tessaly")])
	opts.append(["Fly back to Port Halcyon.", func(): _travel("halcyon")])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("the_lantern", 3) else "The Lantern's lit, the Ledger's gone, and the road goes on. I've plotted a heading. Ready when you are."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(Twilight.point(Twilight.LANDING.x, Twilight.LANDING.y - 11.0, 0.5), PI)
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

func _launch_meridian() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("the_lantern"):
		Game.advance_quest("the_lantern")
	Game.location = "space"
	Game.flags["flight_leg"] = "meridian"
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
	t.parallel().tween_property(korr_ship, "position:y", korr_ship.position.y + 10.0, 2.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(ship_root, "position", sp + Vector3(0, 140, -320), 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(ship_root, "rotation_degrees:x", -22.0, 1.0)
	t.parallel().tween_property(korr_ship, "position", korr_ship.position + Vector3(14, 150, -330), 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var follow := func(_v: float):
		cam.look_at(ship_root.global_position + Vector3(0, 2, 0))
	t.parallel().tween_method(follow, 0.0, 1.0, 3.0)
	await t.finished
	await hud.fade_to(1.0, 0.6).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/flight.tscn")

# ================================================================== Off the Edge
func _on_reach_camp() -> void:
	if not Game.at_stage("off_the_edge", 0) or dialogue.active:
		return
	_set_checkpoint(markers["camp_gate"].global_position + Vector3.UP * 0.3, PI * 0.75)
	Game.advance_quest("off_the_edge")
	_ilsa_at("camp")
	Game.say("Sefa", "(from beside the fire) A ship that flies and people who walk. Come and sit, travellers. Nobody arrives on Meridian by accident.")

func _talk_sefa() -> void:
	if Game.at_stage("off_the_edge", 1):
		_talk([
			["Sefa", "Sefa Tull. Elder of the Wayfarers, for my sins. We walk the Long Road, child. We have walked it for three hundred years."],
			["Jax", "Jax Vega. Courier. A Builder machine gave us a map, and the map ended here."],
			["Sefa", "Of course it did. The road starts here and it ends at the Lantern, across the dark. The Builders lit it, and then they walked on past it."],
			["Ilsa", "You've seen the Lantern?"],
			["Sefa", "Nobody has, for a long time. The Dusk Gate is closed. The waystones went quiet when I was a girl. We walk to the gate, we sing, we walk back. It's the walking that matters."],
			["Sefa", "And now there are Board men past the gate, building a tollhouse on a road that was given freely. They want forty credits from people who own a cart and a song."],
			["Jax", "How do we open the gate?"],
			["Sefa", "The old songs say the waystones wake when their three chimes ring as one. We've never managed it. Talk to Rook. Rook has been trying for years, with that throwing-blade of hers."],
		], func(): Game.advance_quest("off_the_edge"))
		return
	if Game.is_quest_done("off_the_edge") and not Game.quests.has("wayfinding"):
		_talk([
			["Sefa", "A small thing, courier, if you have legs to spare. Wayfarers leave lanterns on cairns along the old routes, so those who come after never walk in the dark."],
			["Sefa", "Five have gone out where the hounds roam. Bring them back to me and I'll relight them. Rook will thank you too - she learned her craft from the lantern-wrights."],
			["Jax", "Five lanterns. I'll keep an eye out."],
		], func():
			Game.start_quest("wayfinding")
			var have := 0
			for k in Twilight.LOST_LANTERNS.size():
				if Game.flags.has("lantern_%d" % k):
					have += 1
			Game.quests["wayfinding"]["counter"] = have
			if have >= Twilight.LOST_LANTERNS.size():
				Game.advance_quest("wayfinding"))
		return
	if Game.at_stage("wayfinding", 1):
		_talk([
			["Sefa", "All five. Look at them - still warm. You walk like a Wayfarer, courier, whether you know it or not."],
			["Sefa", "Rook! Give this one the lantern-edge for that blade of hers. ...She says it's done. Your disc will bite deeper now, and bounce once more."],
		], func():
			Game.advance_quest("wayfinding")
			Game.upgrades["disc"] = mini(Game.upgrades.get("disc", 0) + 1, 3)
			Game.notify.emit("Ricochet Disc upgraded: Lantern Edge rank %d" % Game.upgrades["disc"], Color(0.5, 1.0, 0.85)))
		return
	if Game.at_stage("the_lantern", 3) or Game.is_quest_done("the_lantern"):
		_talk([["Sefa", ["The Lantern is lit. I saw it from here. Three hundred years, and I saw it. Thank you, courier.", "We'll walk to the Lantern this season. All of us. No tolls.", "When you find the Builders, tell them the Wayfarers kept the road."].pick_random()]])
		return
	_talk([["Sefa", ["Keep the sun on your left cheek and the night on your right.", "The hounds are only hungry. The Board is something else.", "Sit by the fire a while. The road will still be there."].pick_random()]])

# ================================================================== The Long Road
func _talk_rook() -> void:
	if Game.at_stage("the_long_road", 0):
		_talk([
			["Rook", "You're the one with the ship. Rook Adeyemi. I make these."],
			["Rook", "(she spins a disc of gold-green glass on one finger) Ricochet Disc. Wayfarer starglass, Builder-cut edge. Throw it, and it finds the next thing to hit, and the next, and comes home to your hand."],
			["Jax", "Sefa says you've been trying to ring the waystones with it."],
			["Rook", "Three chimes on each stone. They have to ring together - one throw, bouncing chime to chime. I can hit two. Never three. My arm's good. It isn't that good."],
			["Rook", "Yours might be. Take this one. Key 0. Aim at a chime and let the disc do the rest - it likes chimes better than anything else."],
			["Pip", "A weapon that comes back on its own. Finally, something that tidies up after itself."],
		], func():
			Game.give_weapon("disc")
			player.equip("disc")
			player._update_weapon_visibility()
			Sfx.play("pickup")
			Game.notify.emit("Got the Ricochet Disc  (0)  -  bounces between targets and comes back to you", Color(0.5, 1.0, 0.85))
			Game.advance_quest("the_long_road")
			var have := 0
			for k in 3:
				if Game.flags.has("waystone_%d" % k):
					have += 1
			if have > 0:
				Game.quests["the_long_road"]["counter"] = have
				if have >= 3:
					Game.advance_quest("the_long_road"))
		return
	if Game.is_quest_done("the_long_road") and not Game.quests.has("collector"):
		_talk([
			["Rook", "There's a man east of the tollhouse. The Board calls him the Collector. When a family can't pay the toll, he takes someone as 'collateral'."],
			["Rook", "He took my cousin last season. She came back. Not everyone has."],
			["Jax", "Where is he?"],
			["Rook", "His camp's on the night side, past the tollhouse to the east. Cages and floodlights. You'll know it."],
		], func():
			Game.start_quest("collector")
			if Game.flags.has("collector_dead"):
				Game.advance_quest("collector"))
		return
	if Game.at_stage("collector", 1):
		_talk([
			["Rook", "He's done? Really done?"],
			["Rook", "...Thank you. I'll tell the families. Take this - the Wayfarers pooled it. Don't argue. We're very stubborn."],
		], func(): Game.advance_quest("collector"))
		return
	_talk([
		["Rook", ["Keep the disc low through a pack of hounds. It'll go through the whole lot.", "Throw, then move. It comes back to you wherever you are.", "Builder chimes sing a fifth apart. When all three ring, you'll feel it in your teeth."].pick_random()],
		_choice([
			["Show me what you've got.", func(): menus.open("shop")],
			["Just passing.", func(): pass],
		]),
	])

func _on_waystone_rung(i: int) -> void:
	Game.flags["waystone_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("the_long_road", 1):
		Game.add_quest_counter("the_long_road")
	var have := 0
	for k in 3:
		if Game.flags.has("waystone_%d" % k):
			have += 1
	Game.notify.emit("Waystone rung  (%d / 3)" % have, Color(1.0, 0.85, 0.5))
	if have >= 3:
		_set_gate(true, true)
		Game.say("Pip", "That's all three! I can hear the gate from here - it sounds like a very large bell taking a deep breath. The Dusk Gate's open!")
	else:
		Game.say("Pip", ["One waystone singing! The road lights are flickering on.", "Two! There's a hum in the ground now. One more."][have - 1])

func _on_see_gate() -> void:
	if Game.flags.has("gate_seen_m") or _gate_open:
		return
	Game.flags["gate_seen_m"] = true
	Game.say("Pip", "The Dusk Gate. A wall of Builder hardlight across the canyon. The waystones hold the key - all three.")

func _on_cross_gate() -> void:
	if not Game.at_stage("the_long_road", 2) or dialogue.active:
		return
	_set_checkpoint(markers["gate_north"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("the_long_road")
	Game.say("Korr", "(over comms) You're on the night side. Board tollhouse dead ahead on the road, survey beacons all round it. They're staking claims. Knock them flat.")

# ================================================================== Toll Road
func _on_beacon_down(i: int) -> void:
	Game.flags["beacon_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("toll_road", 0):
		Game.add_quest_counter("toll_road")
	var have := 0
	for k in 3:
		if Game.flags.has("beacon_%d" % k):
			have += 1
	Game.notify.emit("Survey beacon destroyed  (%d / 3)" % have, Color(1.0, 0.75, 0.4))
	if have >= 3:
		Game.say("Pip", "That's the last beacon! No claims, no survey. The Board's going to have to file a complaint. With us.")
	if Game.at_stage("toll_road", 1) and _alive_toll() == 0:
		_toll_cleared()

func _on_near_tollhouse() -> void:
	if Game.flags.has("toll_alarm") or _alive_toll() == 0:
		return
	Game.flags["toll_alarm"] = true
	Sfx.set_music("battle")
	Game.say("Crane", "(over the tollhouse speakers) Mr. Vega. Road use is forty credits. I'll take it out of your hide. Tollmaster - collect.")

func _alive_toll() -> int:
	var n := 0
	for e in _toll_alive:
		if is_instance_valid(e) and not e.get("_dead"):
			n += 1
	return n

func _on_toll_enemy_down(e: Enemy) -> void:
	_toll_alive.erase(e)
	if _toll_alive.is_empty():
		Game.flags["toll_clear"] = true
		Sfx.set_music("meridian")
		if Game.at_stage("toll_road", 1):
			_toll_cleared()
		else:
			Game.say("Pip", "Tollhouse is clear. Road use: free. I've updated the sign. In my head.")

func _toll_cleared() -> void:
	Game.advance_quest("toll_road")
	_korr_at("tollhouse")
	Game.say("Korr", "(setting the Verdict down on the road) Tollhouse is ours. Get over here, Vega. I've been in their logs.")

func _talk_korr() -> void:
	if Game.at_stage("toll_road", 2):
		_talk([
			["Korr", "Crane's not in orbit any more. She came down. She's at the Lantern, in person, in an Executor frame. Board's top-of-the-line war-walker."],
			["Jax", "Why come down herself? She never gets her hands dirty."],
			["Korr", "Because there's no-one left she trusts. Vance is in my brig, the Titan's free, and her own tollmasters keep losing to a courier. She's doing it herself."],
			["Ilsa", "(over comms) And the Lantern's a waystation, Jax. The last one. If the Board owns it, they own the road past the edge of the map."],
			["Korr", "The Executor runs a hardlight shield off three Auditor drones. They cover for each other. Shoot one, the others reboot it."],
			["Jax", "Unless you hit all three at once."],
			["Korr", "...That disc. Huh. Yes. That would do it. We'll meet you at the plaza."],
		], func():
			Game.advance_quest("toll_road")
			_korr_at("approach")
			_ilsa_at("approach"))
		return
	if Game.quests.has("the_lantern") and Game.quest_stage("the_lantern") < 2 and not Game.is_quest_done("the_lantern"):
		_talk([["Korr", ["All three drones, one throw. Then everything you've got at the glass.", "When it lines up a charge, step aside. Don't be brave. Be sideways.", "Crane'll talk. Let her. She's never once said anything true by accident."].pick_random()]])
		return
	if Game.quest_stage("the_lantern") >= 2 or Game.is_quest_done("the_lantern"):
		_talk([["Korr", ["The Ledger broke orbit with Crane aboard. Her pod was smoking. Good.", "The Wayfarers are walking to the Lantern. Hundreds of them. I've never seen anything like it.", "Vance asked what happened. I told him. He laughed for about five minutes."].pick_random()]])
		return
	_talk([["Korr", ["The Verdict's fuelled. Say the word.", "Duskhounds aren't the enemy. They're just hungry. The Board's the enemy.", "Tollhouse. On a pilgrim road. The Board's run out of shame."].pick_random()]])

# ================================================================== The Lantern
func _on_enter_plaza() -> void:
	if dialogue.active or _fight:
		return
	if not Game.quests.has("the_lantern") or Game.quest_stage("the_lantern") > 1 or Game.is_quest_done("the_lantern"):
		return
	if executor == null or executor._dead or not markers.has("executor"):
		return
	if Game.at_stage("the_lantern", 0):
		Game.advance_quest("the_lantern")
	if Game.flags.has("executor_met"):
		_start_fight()
		return
	Game.flags["executor_met"] = true
	_fight = true
	player.controls_enabled = false
	_set_seal(true)
	Sfx.play("shield", -2.0, 0.6)
	await get_tree().create_timer(1.2).timeout
	_talk([
		["Crane", "(from the Executor's cockpit) Mr. Vega. In person, at last. You're shorter than your invoices."],
		["Jax", "Chairwoman. Nice walker. Is it on the company?"],
		["Crane", "Everything is on the company. That's the point. The Builders built a road and then walked away from it. Unowned. Unmaintained. Unbilled."],
		["Crane", "I'm the first person in a thousand years to take responsibility for it. The Wayfarers will pay a fair toll, and the road will be kept. That's not tyranny, Mr. Vega. That's management."],
		["Jax", "They were walking it fine before you got here."],
		["Crane", "Then they were trespassing for free. Auditors - shield up. Mr. Vega is about to be closed."],
		["Pip", "Three drones, Jax! Disc - one throw - all three!"],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_seal(true)
	_set_checkpoint(Twilight.point(Twilight.LANTERN.x, Twilight.LANTERN.y + Twilight.ARENA_R + 8.0, 0.5), PI)
	hud.show_area("THE EXECUTOR")
	Sfx.set_music("executor")
	if not executor.active:
		executor.activate()
	Game.notify.emit("Throw the Ricochet Disc at an Auditor drone so it chains through all three, then hit the cockpit. Step out of the red lane; jump the rings.", Color(1.0, 0.8, 0.4))

func _on_executor_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Crane", "(from the cockpit) Tollhouse reserve, to the plaza. And Mr. Vega - that's a late fee.")
	elif phase == 3:
		Game.say("Crane", "(from the cockpit) Full liquidation. I don't care what it costs. I never have.")

func _on_executor_reinforcements() -> void:
	var c := _pz()
	var kinds := ["trooper", "aegis", "duskhound"] if executor.phase == 2 else ["aegis", "trooper", "hornet"]
	for k in kinds.size():
		var a := k * TAU / 3.0 + 0.9
		var p := c + Vector3(sin(a) * (Twilight.ARENA_R - 7.0), 0.5 if kinds[k] != "hornet" else 5.0, cos(a) * (Twilight.ARENA_R - 7.0) * 0.5 + 8.0)
		var e := Enemy.create(kinds[k], p)
		e.aggro_range = 60.0
		add_child(e)
		e.active = true
		_reinforcements.append(e)
		FX.flash(p + Vector3.UP, Color(0.5, 0.85, 1.0), 1.6, 0.3)
		FX.ring(p + Vector3.UP * 0.1, Color(0.5, 0.85, 1.0), 3.0, 0.4)

func _on_executor_defeated() -> void:
	_fight = false
	markers.erase("executor")
	Sfx.set_music("meridian")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(0.5, 0.85, 1.0), 1.4, 0.3)
			e.queue_free()
	_reinforcements.clear()
	player.controls_enabled = false
	await get_tree().create_timer(0.8).timeout
	_korr_at("plaza")
	_ilsa_at("plaza")
	_talk([
		["Crane", "(over the Krell band, breathing hard) Systems... failing. This walker cost more than your planet, Mr. Vega."],
		["Jax", "Bill me."],
		["Crane", "Oh, I will. The Board never forgets a debt. Ledger - recover the Chair."],
	], func():
		executor.eject()
		await get_tree().create_timer(2.6).timeout
		_talk([
			["Pip", "She's out! Escape pod - straight up - and the Ledger's breaking orbit to catch it. She's running."],
			["Korr", "She always runs. That's twice now. Third time, she won't have a ship to run to."],
			["Ilsa", "Jax. The Lantern. Look at the top."],
		], func():
			_light_lantern(true)
			_set_seal(false)
			await get_tree().create_timer(2.4).timeout
			_talk([
				["Ilsa", "It's lighting itself. The waystones woke it. It was waiting for the road to be open."],
				["Pip", "There's a signal coming off it. It's... a heading. The beam's pointing straight up and out. Past the edge of the map."],
				["Ilsa", "Not past the edge. The edge just moved. Jax - the Builders' road keeps going."],
				["Jax", "Of course it does. Roads are like that."],
			], func():
				Game.advance_quest("the_lantern")
				Game.say("Ilsa", "Jax, come here. I need to show you something on the plate under the Lantern.")))
	)

func _talk_ilsa() -> void:
	if Game.at_stage("the_lantern", 2):
		_talk([
			["Ilsa", "This plate, under the Lantern. It's a message. Not a map - a message. 'This is the last lamp we lit. Beyond it the road is dark, because we walked it last.'"],
			["Ilsa", "'Follow. We are not far.'"],
			["Jax", "Not far. On a Builder scale, that's probably a thousand years."],
			["Ilsa", "Or a week. They built roads to cross a galaxy, Jax. 'Not far' might be just over the next ridge."],
			["Jax", "Then we go and look over the ridge. Back to the Kestrel."],
			["Pip", "New delivery! Recipient: the Builders. Address: 'not far'. I love this job. I hate this job. I love this job."],
		], func():
			Game.advance_quest("the_lantern")
			_ilsa_at("ship")
			_korr_at("landing"))
		return
	if Game.at_stage("the_lantern", 3) or Game.is_quest_done("the_lantern"):
		_talk([["Ilsa", ["'We are not far.' I keep reading it. I can't stop.", "The Wayfarers have been walking toward the Builders for three hundred years without knowing it.", "Crane will come back with the whole Board. Let her. We'll be further down the road."].pick_random()]])
		return
	if Game.at_stage("off_the_edge", 0):
		_talk([["Ilsa", "The camp's east of here, on the twilight line. Follow the lanterns."]])
		return
	_talk([["Ilsa", ["The road's paving is the same stone as the Titan's forge. They made it there.", "Tidally locked worlds are usually dead. This one's alive all along the twilight. The Builders chose it.", "The waystones aren't locks, Jax. They're bells. The Builders liked music."].pick_random()]])

# ================================================================== side jobs
func _take_lantern(i: int) -> void:
	Game.flags["lantern_%d" % i] = true
	lanterns[i].visible = false
	Sfx.play("pickup", -2.0, 1.1)
	Sfx.play("crystal", -8.0, 1.4)
	Game.add_quest_counter("wayfinding")
	var have := 0
	for k in Twilight.LOST_LANTERNS.size():
		if Game.flags.has("lantern_%d" % k):
			have += 1
	Game.notify.emit("Lost lantern  (%d / %d)" % [have, Twilight.LOST_LANTERNS.size()], Color(1.0, 0.85, 0.55))

func _on_collector_down(_e: Enemy) -> void:
	Game.flags["collector_dead"] = true
	markers.erase("collector")
	if Game.at_stage("collector", 0):
		Game.advance_quest("collector")
		Game.say("Pip", "The Collector's collected. Rook will want to hear it from you.")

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
	if _fight and executor:
		_fight = false
		Sfx.set_music("meridian")
		markers.erase("executor")
		executor.queue_free()
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_executor(false)
		_set_seal(false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Ow. Again.", "Still here. Still annoyed.", "Right. Less getting hit this time."].pick_random())
