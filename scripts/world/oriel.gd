extends Node3D
## Oriel: the bright tidal world at the end of the deep lane. Episode 6's hub and missions:
## the Keepers' island village of Lumen Reach, three light beacons that bring back the hard-light
## causeway over the Sounding, Vance's fuel conduits and dock garrison on the north shore, and the
## Cradle, a sleeping Veil-builder colossus, where Vance waits in the Ascendant war-frame.
## Two side jobs: dawn pearls for Marisol, and Korr's bounty on Commodore Hesk.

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
var beacons: Array[ChargeNode] = []
var conduits: Array[ShieldGenerator] = []
var pearls: Array[Node3D] = []
var causeway: StaticBody3D
var glass_wall: GlassWall
var colossus: Dictionary
var vance: Ascendant
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _pool_light: MeshInstance3D
var _pool_omni: OmniLight3D
var _motes: CPUParticles3D
var _moon: Node3D
var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _awake := false
var _area := ""
var _dock_alive: Array = []
var _reinforcements: Array = []
var _fell_once := false

class GlassWall extends StaticBody3D:
	## A wall of grown starglass. Bullets glance off it; a full-charge Prism Cannon shot shatters it.
	signal shattered
	var hit_radius := 3.0
	var broken := false
	var _hint_at := -100.0
	func _ready() -> void:
		add_to_group("damageable")
	func take_damage(_amount: float, _from: Vector3, kind := "") -> void:
		if broken:
			return
		if kind == "prism_full":
			shatter(true)
			return
		FX.sparks(global_position + Vector3(0, 3.0, 0.5), Color(0.6, 0.95, 1.0), 5, 3.0)
		Sfx.play_at("shield", global_position, -6.0, 1.5)
		var now := Time.get_ticks_msec() * 0.001
		if now - _hint_at > 6.0:
			_hint_at = now
			if kind == "prism":
				Game.say("Pip", "It's starting to ring. Needs a FULL charge - hold the trigger longer.")
			elif Game.weapons.has("prism"):
				Game.say("Pip", "Solid starglass. Prism Cannon, full charge, right in the middle.")
			else:
				Game.say("Pip", "That's starglass. Nothing we carry is going through it.")
	func shatter(loud: bool) -> void:
		broken = true
		visible = false
		collision_layer = 0
		remove_from_group("damageable")
		if loud:
			FX.sparks(global_position + Vector3.UP * 3.0, Color(0.6, 0.95, 1.0), 50, 10.0)
			FX.flash(global_position + Vector3.UP * 3.0, Color(0.8, 0.95, 1.0), 4.0, 0.25)
			FX.ring(global_position + Vector3.UP * 0.3, Color(0.6, 0.95, 1.0), 8.0, 0.5)
			Sfx.play_at("crystal", global_position, 4.0, 0.5)
			Sfx.play("explode", -2.0, 1.3)
			shattered.emit()

func _ready() -> void:
	Game.in_menu = false
	Game.location = "oriel"
	Game.markers = markers
	Terrain.height_override = Tidelands.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("deep_water"):
		Game.start_quest("deep_water", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_water()
	_build_scenery()
	_build_landing()
	_build_hamlet()
	_build_beacons()
	_build_causeway()
	_build_pearls()
	_build_docks()
	_build_conduits()
	_build_battery()
	_build_cradle()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Oriel built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("tide")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("oriel_intro"):
		_intro()
	else:
		hud.show_area("ORIEL")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.5, 0.92)
	sky_mat.sky_horizon_color = Color(0.82, 0.9, 1.0)
	sky_mat.sky_curve = 0.15
	sky_mat.ground_bottom_color = Color(0.2, 0.45, 0.55)
	sky_mat.ground_horizon_color = Color(0.75, 0.88, 0.95)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.1
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.86, 0.95)
	env.fog_density = 0.0013
	env.fog_sky_affect = 0.2
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	add_child(sun)

func _build_terrain() -> void:
	var res := Tidelands.RES
	var half := Tidelands.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Tidelands.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Tidelands.ground_color(x, z, h, Tidelands.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "oriel")
	GroundCover.add_to(self, "oriel", LumenReach.bare)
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

func _build_water() -> void:
	# The shallows: one sheet of water at sea level, with the Sounding cut out of it
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var cell := 5.0
	var cells := int(Tidelands.HALF * 2.0 / cell)
	for iz in cells:
		for ix in cells:
			var x0 := -Tidelands.HALF + ix * cell
			var z0 := -Tidelands.HALF + iz * cell
			var c := Vector2(x0 + cell * 0.5, z0 + cell * 0.5)
			if Tidelands.rift_distance(c) < Tidelands.RIFT_HALF + 3.0:
				continue
			var low := false
			for k in 4:
				var q := Vector2(x0 + (k % 2) * cell, z0 + (1 if k >= 2 else 0) * cell)
				if Tidelands.height_at(q.x, q.y) < 0.3:
					low = true
					break
			if not low:
				continue
			var base := verts.size()
			verts.append(Vector3(x0, 0, z0))
			verts.append(Vector3(x0 + cell, 0, z0))
			verts.append(Vector3(x0, 0, z0 + cell))
			verts.append(Vector3(x0 + cell, 0, z0 + cell))
			idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var water := MeshInstance3D.new()
	water.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/water.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	nt.noise = fn
	mat.set_shader_parameter("wave_noise", nt)
	mat.set_shader_parameter("shallow", Color(0.35, 0.88, 0.85, 0.5))
	mat.set_shader_parameter("deep", Color(0.08, 0.5, 0.62, 0.8))
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# The Sounding's glowing depths
	var av := PackedVector3Array()
	var auv := PackedVector2Array()
	var ai := PackedInt32Array()
	var steps := 120
	for i in steps + 1:
		var x := -200.0 + i * 400.0 / steps
		var z := Tidelands.rift_z(x)
		av.append(Vector3(x, -42.0, z - Tidelands.RIFT_HALF))
		av.append(Vector3(x, -42.0, z + Tidelands.RIFT_HALF))
		auv.append(Vector2(float(i) / steps, 0.0))
		auv.append(Vector2(float(i) / steps, 1.0))
		if i < steps:
			var a := i * 2
			ai.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arr2 := []
	arr2.resize(Mesh.ARRAY_MAX)
	arr2[Mesh.ARRAY_VERTEX] = av
	arr2[Mesh.ARRAY_TEX_UV] = auv
	arr2[Mesh.ARRAY_INDEX] = ai
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr2)
	var abyss := MeshInstance3D.new()
	abyss.mesh = am
	abyss.material_override = Tidelands.m_abyss()
	abyss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(abyss)
	for i in 8:
		var x2 := -175.0 + i * 50.0
		Build.light(self, Vector3(x2, -6.0, Tidelands.rift_z(x2)), Color(0.5, 0.85, 1.0), 2.0, 18.0)

func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6262
	# Sea stacks out on the horizon
	for i in 22:
		var a := i * TAU / 22.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(260.0, 400.0)
		var hgt := rng.randf_range(30.0, 90.0)
		var rad := rng.randf_range(14.0, 34.0)
		var base := Vector3(sin(a) * r, -4.0, cos(a) * r)
		var m := Build.cyl(self, rad, hgt, Build.mat([Color(0.95, 0.9, 0.85), Color(0.92, 0.68, 0.72), Color(0.6, 0.85, 0.8)][i % 3], 0.7), base + Vector3(0, hgt * 0.5, 0), Vector3.ZERO, rad * 0.55, 9)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cap := Build.sphere(self, rad * 0.7, Build.mat(Color(0.4, 0.75, 0.5), 0.8), base + Vector3(0, hgt, 0), Vector3(1, 0.4, 1), 10)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The open sea round it all
	var sea := Build.box(self, Vector3(1400, 0.1, 1400), Build.mat(Color(0.12, 0.55, 0.68), 0.1, 0.2), Vector3(0, -0.3, 0))
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A ringed gas giant in the sky
	_moon = Node3D.new()
	add_child(_moon)
	_moon.position = Vector3(-420, 260, -620)
	var planet := Build.sphere(_moon, 90.0, Build.glow(Color(0.85, 0.75, 0.95), 0.5), Vector3.ZERO, Vector3.ONE, 28)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := Build.torus(_moon, 120.0, 165.0, Build.glow(Color(0.95, 0.85, 0.75, 0.6), 0.4), Vector3.ZERO, Vector3(70, 20, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Light motes drifting up off the water round the player
	_motes = CPUParticles3D.new()
	_motes.amount = 120
	_motes.lifetime = 5.0
	_motes.preprocess = 5.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(26, 3, 26)
	_motes.direction = Vector3(0, 1, 0)
	_motes.spread = 30.0
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 0.9
	_motes.gravity = Vector3(0.2, 0.15, 0)
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	_motes.mesh = q
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mmat.albedo_color = Color(1.0, 0.9, 0.97)
	_motes.material_override = mmat
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	# Rocks, coral trees and spilled starglass
	var rocks := []
	var rock_body := StaticBody3D.new()
	add_child(rock_body)
	for i in 110:
		var x := rng.randf_range(-185, 185)
		var z := rng.randf_range(-185, 185)
		if not _clear_ground(x, z, 4.0, 3.0):
			continue
		var s := rng.randf_range(0.6, 2.2)
		var p := Tidelands.point(x, z, -s * 0.3)
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.8, s)), p))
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
	rm.radial_segments = 7
	rm.rings = 4
	Foliage.rocks(self, rocks, Color(0.95, 0.9, 0.88))
	for i in 140:
		var x2 := rng.randf_range(-182, 182)
		var z2 := rng.randf_range(-182, 182)
		if not _clear_ground(x2, z2, 3.0, 3.0):
			continue
		Tidelands.coral(self, Tidelands.point(x2, z2, -0.2), rng.randf_range(0.7, 1.5), rng)
	for i in 18:
		var p2 := Tidelands.DOCKS + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 30))
		if not _clear_ground(p2.x, p2.y, 2.0, 3.0):
			continue
		Tidelands.crystal_cluster(self, Tidelands.point(p2.x, p2.y, -0.2), rng.randf_range(0.7, 1.4), rng)

func _clear_ground(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	var p := Vector2(x, z)
	if Tidelands.in_zone(p, zone_margin) or Tidelands.path_distance(p) < path_margin:
		return false
	if Tidelands.rift_distance(p) < Tidelands.RIFT_HALF + 5.0:
		return false
	for b in Tidelands.BEACONS:
		if p.distance_to(b) < 9.0:
			return false
	for s in Tidelands.PEARLS:
		if p.distance_to(s) < 5.0:
			return false
	if p.distance_to(Tidelands.COLOSSUS) < 30.0:
		return false
	var h := Tidelands.height_at(x, z)
	return h > -0.7 and h < 14.0

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

# ================================================================== places
func _build_landing() -> void:
	var lp := Tidelands.point(Tidelands.LANDING.x, Tidelands.LANDING.y)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	# Korr's ship, the Verdict: a decommissioned Krell gunship with the logos burned off
	korr_ship = Tidelands.frigate(self, Tidelands.point(Tidelands.LANDING.x + 18.0, Tidelands.LANDING.y + 6.0, -1.2), deg_to_rad(-20.0), 0.42)
	Build.label(korr_ship, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)
	for i in 4:
		var t := float(i) / 3.0
		var p := Vector2(-112, 130).lerp(Vector2(-86, 114), t)
		Tidelands.lamp(self, Tidelands.point(p.x + 3.0, p.y))

func _hm(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Tidelands.point(Tidelands.HAMLET.x + dx, Tidelands.HAMLET.y + dz, lift)

func _build_hamlet() -> void:
	var homes := [
		["aster", -14.0, -14.0, 6.0, Color(0.7, 0.6, 1.0), "THE KEEPERS' HALL"],
		["quill", 16.0, -10.0, 4.8, Color(0.4, 0.85, 0.9), "QUILL'S LENSWORKS"],
		["marisol", -20.0, 10.0, 4.2, Color(0.95, 0.6, 0.55), "MARISOL'S"],
		["home1", 14.0, 16.0, 3.6, Color(0.95, 0.85, 0.5), ""],
		["home2", -2.0, 22.0, 3.4, Color(0.55, 0.9, 0.6), ""],
		["home3", 22.0, 2.0, 3.4, Color(0.95, 0.7, 0.85), ""],
	]
	for h in homes:
		var dx: float = h[1]
		var dz: float = h[2]
		doors[h[0]] = Tidelands.dome(self, _hm(dx, dz), atan2(-dx, -dz), h[3], h[4], h[5])
	# The Lens Pool: the village's light, gone dark since Vance came
	var g := _hm(0, 0)
	var pool := StaticBody3D.new()
	add_child(pool)
	pool.global_position = g
	var tree := Models.place(pool, "outlands/pearl_fountain", Vector3.ZERO, 0.0, 0.94, {"plaster_cream": Color(0.96, 0.91, 0.88), "coral_pink": Color(0.95, 0.52, 0.5)})
	_pool_light = tree.find_child("pearl", true, false) as MeshInstance3D
	_pool_light.material_override = Build.mat(Color(0.5, 0.48, 0.55), 0.3, 0.2)
	Build.cyl(pool, 3.95, 0.1, Build.mat(Color(0.3, 0.75, 0.8, 0.8), 0.05, 0.2), Vector3(0, 0.62, 0), Vector3.ZERO, -1.0, 32)
	_pool_omni = Build.light(pool, Vector3(0, 7.2, 0), Color(1.0, 0.85, 0.95), 0.0, 22.0)
	Build.collider_cyl(pool, 4.6, 1.0, Vector3(0, 0.5, 0))
	Build.collider_cyl(pool, 1.0, 7.0, Vector3(0, 3.5, 0))
	Build.label(pool, "LUMEN REACH", Vector3(0, 10.6, 0), Color(1.0, 0.92, 0.85), 64)
	_marker("hamlet_square", g + Vector3.UP)
	LumenReach.dress(self)
	for i in 14:
		var a2 := i * TAU / 14.0
		var lp := Vector2(sin(a2), cos(a2)) * 29.0
		if Tidelands.path_distance(Tidelands.HAMLET + lp) < 5.0:
			continue
		Tidelands.lamp(self, _hm(lp.x, lp.y))
	# Drying racks with nets and floats
	for k in 3:
		var rp := _hm(-26.0 + k * 3.0, -2.0 + k * 4.0)
		for side in [-1, 1]:
			Build.cyl(self, 0.08, 2.4, Tidelands.m_coral(), rp + Vector3(side * 1.2, 1.2, 0))
		Build.box(self, Vector3(2.6, 1.4, 0.04), Build.mat(Color(0.35, 0.55, 0.5, 0.8), 0.9), rp + Vector3(0, 1.5, 0))
		Build.sphere(self, 0.16, Build.mat(Color(1.0, 0.55, 0.3)), rp + Vector3(0.6, 2.3, 0))
	_marker("hamlet_gate", Tidelands.point(Tidelands.HAMLET_GATE.x, Tidelands.HAMLET_GATE.y, 1.0))

func _build_beacons() -> void:
	for i in 3:
		var b: Vector2 = Tidelands.BEACONS[i]
		var node := ChargeNode.new()
		node.style = "prism"
		add_child(node)
		node.global_position = Tidelands.point(b.x, b.y)
		var idx := i
		node.charged.connect(func(_n): _on_beacon_lit(idx))
		beacons.append(node)
	_marker("beacon", beacons[0].global_position + Vector3.UP * 9.0)

const PEARL := {"rock_stone": Color(0.93, 0.86, 0.88), "glow_rune": Color(1.0, 0.85, 0.97)}

func _build_causeway() -> void:
	var s := Tidelands.causeway_south()
	var nn := Tidelands.causeway_north()
	var length := s.y - nn.y + 4.0
	var mid := Vector3(Tidelands.CAUSEWAY_X, Tidelands.LEDGE_H - 0.2, (s.y + nn.y) * 0.5)
	causeway = StaticBody3D.new()
	add_child(causeway)
	causeway.global_position = mid
	var deck := Build.box(causeway, Vector3(5.0, 0.3, length), Tidelands.m_hardlight(), Vector3.ZERO)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		var rail := Build.box(causeway, Vector3(0.12, 0.12, length), Build.glow(Color(1.0, 0.9, 0.98), 4.0), Vector3(2.4 * side, 1.0, 0))
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(causeway, Vector3(5.0, 0.4, length), Vector3.ZERO)
	Build.collider_box(causeway, Vector3(0.3, 1.4, length), Vector3(2.5, 0.8, 0))
	Build.collider_box(causeway, Vector3(0.3, 1.4, length), Vector3(-2.5, 0.8, 0))
	# Gold pylons at both ends that throw the bridge
	for end in [s, nn]:
		for side in [-1, 1]:
			var pp := Tidelands.point(end.x + 3.4 * side, end.y)
			Structures.stand(self, "ruins/coral_spire", pp - Vector3(0, 0.1, 0), Vector3(1.0, 4.0, 1.0), 1.0, PEARL, 90.0 * side)
	Build.label(self, "THE SOUNDING", Tidelands.point(s.x, s.y + 4.0, 6.0), Color(0.8, 0.9, 1.0), 64)
	_marker("causeway_south", Tidelands.point(s.x, s.y, 1.0))
	_marker("causeway_north", Tidelands.point(nn.x, nn.y - 2.0, 1.0))

func _set_causeway(on: bool) -> void:
	causeway.visible = on
	causeway.collision_layer = 1 if on else 0

func _build_pearls() -> void:
	for i in Tidelands.PEARLS.size():
		var p2: Vector2 = Tidelands.PEARLS[i]
		var root := Node3D.new()
		add_child(root)
		root.global_position = Tidelands.point(p2.x, p2.y)
		var shell := Build.mat(Color(0.92, 0.75, 0.78), 0.4, 0.2)
		Build.sphere(root, 0.6, shell, Vector3(0, 0.15, 0), Vector3(1.2, 0.4, 1.0), 10)
		var lid := Build.sphere(root, 0.6, shell, Vector3(0, 0.45, -0.3), Vector3(1.2, 0.35, 1.0), 10)
		lid.rotation_degrees.x = -35
		Build.sphere(root, 0.22, Tidelands.m_pearl(), Vector3(0, 0.4, 0.05), Vector3.ONE, 10)
		Build.light(root, Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.8), 1.2, 6.0)
		pearls.append(root)
		var idx := i
		Interactable.create(self, root.global_position + Vector3.UP * 0.5, "Take the dawn pearl", func(): _take_pearl(idx), 2.6, func():
			return Game.at_stage("pearl_diver", 0) and not Game.flags.has("pearl_%d" % idx))
	_marker("pearl", pearls[0].global_position + Vector3.UP * 2.0)
	_marker("pearl_bay", Tidelands.point(Tidelands.PEARL_BAY.x, Tidelands.PEARL_BAY.y, 1.0))
	Shallows.add_to(self)

func _dk(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Tidelands.point(Tidelands.DOCKS.x + dx, Tidelands.DOCKS.y + dz, lift)

func _build_docks() -> void:
	var steel := Tidelands.m_steel()
	var krell := Tidelands.m_krell()
	# Piers out into the lagoon, with frigates moored alongside
	for k in 3:
		var a := -0.5 + k * 0.5
		var start := Vector2(Tidelands.DOCKS.x + 14.0, Tidelands.DOCKS.y - 6.0 + k * 10.0)
		var dir := Vector2(cos(a * 0.4), sin(a * 0.4) - 0.3).normalized()
		var end := start + dir * 34.0
		var mid := (start + end) * 0.5
		Build.solid_box(self, Vector3(34.0, 0.5, 4.0), steel, Vector3(mid.x, 1.3, mid.y), Vector3(0, -rad_to_deg(atan2(dir.y, dir.x)), 0))
		for j in 5:
			var pp := start.lerp(end, j / 4.0)
			Build.cyl(self, 0.3, 3.0, Tidelands.m_dark(), Vector3(pp.x, 0.0, pp.y))
		var fp := end + dir.rotated(PI * 0.5) * 9.0
		Tidelands.frigate(self, Vector3(fp.x, -1.6, fp.y), -atan2(dir.y, dir.x) + PI * 0.5, 0.75)
	# A control tower and starglass tanks
	Structures.stand(self, "krell/tower", _dk(-10, -14, -0.2), Vector3(7.6, 16.0, 7.6), 0.9, {}, 20.0)
	Build.label(self, "KRELL CONSOLIDATED  -  FORWARD DOCK ORIEL", _dk(-10, -8, 20.6), Color(1.0, 0.8, 0.3), 56)
	for k in 3:
		Structures.stand(self, "krell/tank", _dk(-18.0 + k * 9.0, 8.0, -0.1), Vector3(5.4, 6.4, 5.4), 0.82, {"glow_cool": Color(0.6, 0.95, 1.0)}, 90.0 * k)
	# Two cranes over the piers, a chimney, and freight waiting for a frigate
	for q in [[12.0, -11.0, -20.0], [12.0, 9.0, 14.0]]:
		var crane := Structures.stand(self, "krell/gantry", _dk(q[0], q[1], -0.2), Vector3(3.8, 13.0, 3.8), 1.0, {}, 90.0 + q[2])
		Models.place(crane.find_child("load", true, false) as Node3D, "props/prop_container", Vector3(0, -7.9, 0), 90.0, 1.0, {"paint_body": Color(0.35, 0.6, 0.7)})
	Structures.stand(self, "krell/stack", _dk(-19.0, -12.0, -0.2), Vector3(3.2, 14.0, 3.2), 0.68)
	for q in [[4.0, -15.6, 82.0, 0.0, 0], [4.2, -15.4, 78.0, 2.2, 1], [-1.6, -17.0, 60.0, 0.0, 2], [9.8, 15.8, 100.0, 0.0, 1]]:
		Structures.stand(self, "props/prop_container", _dk(q[0], q[1], q[3]), Vector3(2.4, 2.2, 5.0), 1.0, {"paint_body": [Color(0.95, 0.72, 0.15), Color(0.35, 0.6, 0.7), Color(0.7, 0.35, 0.3)][q[4]]}, q[2])
	for q in [[-20.0, -2.0, 90.0], [-20.0, -8.6, 90.0], [-9.0, 17.6, 0.0]]:
		if Tidelands.path_distance(Vector2(Tidelands.DOCKS.x + q[0], Tidelands.DOCKS.y + q[1])) > 4.0:
			Structures.stand(self, "krell/yard_wall", _dk(q[0], q[1], -0.1), Vector3(6.2, 4.4, 1.6), 0.92, {}, q[2])
	for side in [-1, 1]:
		Glacier.floodlight(self, _dk(-4.0 + side * 6.0, 18.0), PI)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6363
	for i in 10:
		Tidelands.crate(self, _dk(rng.randf_range(-16, 8), rng.randf_range(-6, 14)), rng.randf() * 90.0)
	_marker("docks", _dk(0, 4, 1.0))
	# The fuel line: from the tanks, past the conduits, to the Cradle gate
	var pts := [Vector2(Tidelands.DOCKS.x - 8.0, Tidelands.DOCKS.y - 4.0)]
	for c in Tidelands.CONDUITS:
		pts.append(c)
	pts.append(Vector2(Tidelands.CRADLE_GATE.x + 8.0, Tidelands.CRADLE_GATE.y + 2.0))
	for i in pts.size() - 1:
		var a2: Vector2 = pts[i]
		var b2: Vector2 = pts[i + 1]
		var m := (a2 + b2) * 0.5
		var seg_len := a2.distance_to(b2)
		var y: float = maxf(Tidelands.height_at(a2.x, a2.y), Tidelands.height_at(b2.x, b2.y)) + 1.2
		var pipe := Build.cyl(self, 0.5, seg_len, steel, Vector3(m.x, y, m.y), Vector3(90, rad_to_deg(atan2(b2.x - a2.x, b2.y - a2.y)), 0), -1.0, 10)
		pipe.name = "Pipe%d" % i
		Build.cyl(self, 0.52, seg_len * 0.6, Tidelands.m_glass(), Vector3(m.x, y, m.y), Vector3(90, rad_to_deg(atan2(b2.x - a2.x, b2.y - a2.y)), 0), -1.0, 10)

func _build_conduits() -> void:
	for i in 3:
		var c: Vector2 = Tidelands.CONDUITS[i]
		var g := ShieldGenerator.new()
		g.label_text = "STARGLASS CONDUIT"
		g.max_hp = 260.0
		g.hp = 260.0
		add_child(g)
		g.global_position = Tidelands.point(c.x, c.y)
		var idx := i
		g.destroyed.connect(func(_g): _on_conduit_down(idx))
		conduits.append(g)
	_marker("conduit", conduits[0].global_position + Vector3.UP * 4.0)

func _build_battery() -> void:
	var b := Tidelands.point(Tidelands.BATTERY.x, Tidelands.BATTERY.y)
	for k in 3:
		var a := -0.8 + k * 0.8
		var gp := b + Vector3(sin(a) * 9.0, 0, -cos(a) * 9.0)
		Structures.stand(self, "krell/flak", gp - Vector3(0, 0.1, 0), Vector3(3.4, 3.4, 3.4), 1.12, {}, 180.0 - rad_to_deg(a))
	for q in [[-9.0, 1.2, 90.0], [-9.0, 7.6, 90.0], [9.0, 1.2, 90.0], [9.0, 7.6, 90.0]]:
		Structures.stand(self, "krell/yard_wall", b + Vector3(q[0], -0.2, q[1]), Vector3(6.2, 4.4, 1.6), 0.92, {}, q[2])
	Structures.stand(self, "krell/tank", Tidelands.point(Tidelands.BATTERY.x + 13.0, Tidelands.BATTERY.y - 5.0, -0.1), Vector3(3.6, 4.4, 3.6), 0.55)
	Models.place(self, "dress/generator", Tidelands.point(Tidelands.BATTERY.x - 5.6, Tidelands.BATTERY.y + 9.6), 30.0, 1.2)
	Build.label(self, "EAST BATTERY", b + Vector3(0, 8.0, 0), Color(1.0, 0.8, 0.3), 56)
	_marker("battery", b + Vector3.UP)

func _cp(lift := 0.0) -> Vector3:
	return Vector3(Tidelands.CRADLE.x, Tidelands.ARENA_H + lift, Tidelands.CRADLE.y)

func _build_cradle() -> void:
	var c := _cp()
	StarFloor.arena(self, c, Tidelands.ARENA_R, Build.mat(Color(0.88, 0.87, 0.85), 0.6, 0.0, 0.0, "stone"), Build.mat(Color(0.2, 0.42, 0.5), 0.5, 0.1, 0.0, "stone"), Build.mat(Color(0.86, 0.68, 0.38), 0.4, 0.4, 0.04), Color(0.4, 0.95, 0.9), {"motif": "petals", "salt": 8})
	# Krell initiator pylons round the edge, feeding the colossus
	for i in 4:
		var a := PI * 0.25 + i * TAU / 4.0
		var pp := c + Vector3(sin(a) * (Tidelands.ARENA_R - 3.0), 0, cos(a) * (Tidelands.ARENA_R - 3.0))
		Structures.stand(self, "town/krell_pylon", pp, Vector3(1.6, 5.0, 1.6), 1.0, {"glow_cool": Color(1.0, 0.6, 0.85)}, rad_to_deg(a))
	colossus = Tidelands.colossus(self, Vector3(Tidelands.COLOSSUS.x, Tidelands.ARENA_H, Tidelands.COLOSSUS.y))
	# The gate: a wall of grown starglass, only a full Prism shot breaks it
	var gp := Tidelands.point(Tidelands.CRADLE_GATE.x, Tidelands.CRADLE_GATE.y)
	for side in [-1, 1]:
		Structures.stand(self, "ruins/coral_spire", gp + Vector3(5.8 * side, -0.2, 0), Vector3(1.6, 9.2, 1.6), Vector3(1.7, 1.95, 1.7), PEARL, 60.0 * side)
	glass_wall = GlassWall.new()
	add_child(glass_wall)
	glass_wall.global_position = gp
	glass_wall.collision_layer = 1
	glass_wall.shattered.connect(_on_wall_broken)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	for k in 9:
		var h := rng.randf_range(4.0, 8.0)
		var shard := Build.cyl(glass_wall, rng.randf_range(0.6, 1.0), h, Tidelands.m_glass(), Vector3(-4.4 + k * 1.1, h * 0.45, rng.randf_range(-0.4, 0.4)), Vector3(rng.randf_range(-10, 10), rng.randf() * 60.0, rng.randf_range(-12, 12)), 0.1, 6)
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(glass_wall, Vector3(10.4, 8.0, 1.6), Vector3(0, 4.0, 0))
	Build.label(self, "THE CRADLE", gp + Vector3(0, 11.0, 0), Color(1.0, 0.9, 0.75), 64)
	_marker("cradle_gate", gp + Vector3(0, 1.0, 4.0))
	_marker("cradle", c + Vector3(0, 1.0, Tidelands.ARENA_R - 2.0))

func _set_colossus(awake: bool) -> void:
	_awake = awake
	var lit := Build.glow(Color(1.0, 0.85, 0.6), 4.0)
	var dim := Build.mat(Color(0.3, 0.32, 0.42), 0.4, 0.2)
	for e in colossus["eyes"]:
		e.material_override = Build.glow(Color(0.7, 0.9, 1.0), 6.0) if awake else dim
	for s in colossus["seams"]:
		s.material_override = lit if awake else dim
	colossus["core"].material_override = Build.glow(Color(1.0, 0.9, 0.7), 5.0) if awake else dim
	var head: Node3D = colossus["head"]
	head.rotation_degrees.x = 2.0 if awake else 14.0

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _keeper_style(visor: Color, sash: Color, s := 1.05) -> Dictionary:
	return _style(Color(0.8, 0.82, 0.86), Color(0.8, 0.82, 0.86), "bald", Color(0.95, 0.95, 0.92), sash, Color(0.85, 0.86, 0.88),
		{"hat": "helmet", "helmet_color": Color(0.96, 0.94, 0.9), "visor": visor, "glow": true, "gloves": Color(0.75, 0.78, 0.82), "boots": Color(0.88, 0.7, 0.32), "scale": s})

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _vance_style() -> Dictionary:
	return _style(Color(0.86, 0.74, 0.66), Color(0.42, 0.42, 0.44), "short", Color(0.18, 0.19, 0.24), Color(0.92, 0.92, 0.95), Color(0.16, 0.17, 0.21), {"boots": Color(0.08, 0.08, 0.1), "gloves": Color(0.08, 0.08, 0.1)})

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = doors[key]
	var c := _hm(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.3
	p.y = Tidelands.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _build_npcs() -> void:
	var at: Array
	at = _door_npc("aster", 3.0)
	npcs["aster"] = NPC.create(self, "aster", "Keeper Aster", "Eldest of the Keepers", at[0], at[1], _keeper_style(Color(0.75, 0.6, 1.0), Color(0.88, 0.7, 0.32), 1.15), _talk_aster)
	at = _door_npc("quill", 2.4)
	npcs["quill"] = NPC.create(self, "quill", "Keeper Quill", "Lens-smith", at[0], at[1], _keeper_style(Color(0.4, 0.95, 0.9), Color(0.93, 0.62, 0.68), 1.0), _talk_quill)
	at = _door_npc("marisol", 2.4)
	npcs["marisol"] = NPC.create(self, "marisol", "Marisol", "Pearl diver", at[0], at[1],
		_style(Color(0.55, 0.38, 0.28), Color(0.08, 0.06, 0.05), "long", Color(0.2, 0.55, 0.6), Color(0.95, 0.85, 0.6), Color(0.18, 0.4, 0.45), {"hat": "goggles", "boots": Color(0.2, 0.5, 0.55)}), _talk_marisol)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", ship_root.global_position + Vector3(4, 0, -6), 180.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Ex-Krell", korr_ship.global_position + Vector3(-6, 0, 4), 200.0, _korr_style(), _talk_korr)
	_move_npc("korr", Tidelands.point(Tidelands.LANDING.x + 10.0, Tidelands.LANDING.y - 2.0), 200.0)
	for id in ["aster", "quill", "marisol", "ilsa", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["aster"].marker_check = func():
		if Game.at_stage("deep_water", 1) or Game.at_stage("ascendant", 2): return "!"
		return ""
	npcs["quill"].marker_check = func(): return "!" if Game.at_stage("light_work", 0) else ""
	npcs["marisol"].marker_check = func():
		if Game.is_quest_done("deep_water") and not Game.quests.has("pearl_diver"): return "!"
		if Game.at_stage("pearl_diver", 1): return "?"
		return ""
	npcs["korr"].marker_check = func():
		if Game.at_stage("siege_lines", 2): return "!"
		if Game.quests.has("light_work") and not Game.quests.has("hesk"): return "!"
		if Game.at_stage("hesk", 1): return "?"
		return ""
	var folk := [
		["Keeper Lune", true, Color(0.55, 0.85, 1.0), -8.0, 12.0, "We were made to tend the beacons until the travellers came back. It has been a long shift."],
		["Keeper Sorrel", true, Color(1.0, 0.75, 0.5), 8.0, -4.0, "The Krell call us 'unregistered hardware'. I have asked to be registered. They did not have a form."],
		["Teodor", false, Color(0.85, 0.55, 0.3), 10.0, 6.0, "My grandmother's ship came down the deep lane by accident. The Keepers gave her a home and a lamp. We never left."],
		["Wren", false, Color(0.4, 0.75, 0.55), -12.0, -2.0, "Don't go near the Sounding's edge. Things fall in and they don't stop falling. My hat. My other hat."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[5]
		var style: Dictionary
		if f[1]:
			style = _keeper_style(f[2], Color(0.88, 0.7, 0.32), 1.0)
		else:
			style = _style(Color(0.6, 0.45, 0.35) if nm == "Teodor" else Color(0.88, 0.72, 0.6), Color(0.12, 0.09, 0.07), ["short", "long", "bun"][randi() % 3], f[2], Color(0.95, 0.9, 0.8), Color(0.3, 0.32, 0.35), {"hat": ["", "cap"][randi() % 2]})
		var npc := NPC.create(self, nm.to_lower().replace(" ", "_"), nm, "", _hm(f[3], f[4]), randf() * 360.0, style, func():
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
		"hamlet":
			var at := _door_npc("aster", -3.0)
			_move_npc("ilsa", at[0], at[1])
		"gate":
			_move_npc("ilsa", Tidelands.point(Tidelands.CRADLE_GATE.x + 4.0, Tidelands.CRADLE_GATE.y + 7.0), 180.0)
		"arena":
			_move_npc("ilsa", _cp() + Vector3(-5.0, 0, 9.0), 160.0)
		_:
			_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)

func _korr_at(where: String) -> void:
	match where:
		"docks":
			_move_npc("korr", _dk(-2.0, 10.0), 120.0)
		"gate":
			_move_npc("korr", Tidelands.point(Tidelands.CRADLE_GATE.x - 4.0, Tidelands.CRADLE_GATE.y + 7.0), 180.0)
		"arena":
			_move_npc("korr", _cp() + Vector3(2.2, 0, 7.0), 270.0)
		"ship":
			_move_npc("korr", korr_ship.global_position + Vector3(-6, 1.2, 6), 200.0)
		_:
			_move_npc("korr", Tidelands.point(Tidelands.LANDING.x + 10.0, Tidelands.LANDING.y - 2.0), 200.0)

func _aster_at(where: String) -> void:
	if where == "arena":
		_move_npc("aster", _cp() + Vector3(0, 0, 11.0), 180.0)
	else:
		var at := _door_npc("aster", 3.0)
		_move_npc("aster", at[0], at[1])

func _spawn_vance_npc() -> void:
	if npcs.has("vance"):
		return
	npcs["vance"] = NPC.create(self, "vance", "Rhys Vance", "Former Director, in custody", _cp() + Vector3(0, 0, 7.0), 180.0, _vance_style(), _talk_vance)

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		# South side, round the beacons
		["scrapper", Vector2(-134, 54), false], ["scrapper", Vector2(-152, 58), false], ["hornet", Vector2(-140, 36), false],
		["trooper", Vector2(-30, 46), false], ["aegis", Vector2(-48, 46), false], ["hornet", Vector2(-36, 28), false],
		["trooper", Vector2(76, 70), false], ["trooper", Vector2(98, 70), false], ["aegis", Vector2(90, 52), false],
		["scrapper", Vector2(10, 32), false], ["scrapper", Vector2(32, 30), false],
		["hornet", Vector2(118, 118), false], ["hornet", Vector2(142, 150), false],
		# North shore: the causeway landing and the conduits
		["trooper", Vector2(30, -30), false], ["aegis", Vector2(12, -34), false], ["hornet", Vector2(24, -42), false],
		["trooper", Vector2(54, -98), false], ["aegis", Vector2(64, -86), false],
		["scrapper", Vector2(30, -112), false], ["trooper", Vector2(42, -100), false],
		["aegis", Vector2(16, -90), false], ["hornet", Vector2(4, -100), false],
		# The Cradle approach
		["trooper", Vector2(-18, -98), false], ["aegis", Vector2(-42, -98), false], ["hornet", Vector2(-30, -94), false],
		["aegis", Vector2(-30, -102), true],
	]
	for s in packs:
		var p2: Vector2 = s[1]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var nm := ""
		if s[2]:
			nm = "Krell Praetorian"
		var e := Enemy.create(s[0], Tidelands.point(p2.x, p2.y, lift), s[2], nm)
		e.aggro_range = 18.0
		add_child(e)
	if not Game.flags.has("hesk_dead"):
		var b := Tidelands.BATTERY
		var hk := Enemy.create("bruiser", Tidelands.point(b.x, b.y + 2.0, 0.6), true, "Commodore Hesk")
		hk.max_hp *= 2.6
		hk.hp = hk.max_hp
		hk.scale = Vector3.ONE * 1.3
		hk.aggro_range = 20.0
		add_child(hk)
		hk.defeated.connect(_on_hesk_down)
		markers["hesk"] = hk
		for o in [Vector2(-6, 6), Vector2(6, 6), Vector2(-4, -6), Vector2(4, -6)]:
			var g := Enemy.create("aegis" if o.y > 0 else "trooper", Tidelands.point(b.x + o.x, b.y + o.y, 0.4))
			g.aggro_range = 20.0
			add_child(g)
	if not (Game.is_quest_done("siege_lines") or Game.quest_stage("siege_lines") >= 2 or Game.flags.has("docks_clear")):
		_spawn_garrison()
	if not Game.is_quest_done("ascendant") and Game.quest_stage("ascendant") <= 1:
		_spawn_vance()

func _spawn_garrison() -> void:
	var garrison := [
		["trooper", Vector3(-4, 0, 8), false], ["aegis", Vector3(6, 0, 10), false], ["trooper", Vector3(10, 0, 0), false],
		["scrapper", Vector3(0, 0, 2), false], ["hornet", Vector3(4, 5, 4), false], ["aegis", Vector3(-10, 0, 4), false],
		["trooper", Vector3(-12, 0, 12), false], ["bruiser", Vector3(2, 0, 14), true],
	]
	_dock_alive.clear()
	for g in garrison:
		var off: Vector3 = g[1]
		var p := _dk(off.x, off.z, 0.4 if g[0] != "hornet" else 5.0)
		var e := Enemy.create(g[0], p, g[2], "Dockmaster Ulric" if g[2] else "")
		e.aggro_range = 22.0
		add_child(e)
		e.defeated.connect(_on_dock_enemy_down)
		_dock_alive.append(e)

func _spawn_vance() -> void:
	vance = Ascendant.new()
	vance.arena_center = _cp()
	vance.floor_y = Tidelands.ARENA_H
	vance.arena_radius = Tidelands.ARENA_R
	add_child(vance)
	vance.defeated.connect(_on_vance_defeated)
	vance.phase_changed.connect(_on_vance_phase)
	vance.call_reinforcements.connect(_on_vance_reinforcements)
	markers["vance"] = _marker("vance_spot", _cp(4.0))

func _build_pickups() -> void:
	var pads_at := {
		"pad_o_landing": Tidelands.point(-104, 140, 0.6), "pad_o_reach": _hm(-6, -18, 0.6),
		"pad_o_docks": _dk(-4, 6, 0.6), "pad_o_cradle": Tidelands.point(Tidelands.CRADLE_GATE.x + 5.0, Tidelands.CRADLE_GATE.y + 10.0, 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for i in 3:
		var b: Vector2 = Tidelands.BEACONS[i]
		Pickup.place(self, Tidelands.point(b.x + 5.0, b.y + 4.0, 0.6), "health", 25)
	for s in [[Vector2(-70, 70), "bolts"], [Vector2(0, 40), "health"], [Vector2(40, 40), "bolts"], [Vector2(110, 96), "health"],
			[Vector2(28, -28), "health"], [Vector2(48, -50), "bolts"], [Vector2(22, -96), "health"], [Vector2(-10, -102), "bolts"], [Vector2(128, -34), "health"]]:
		Pickup.place(self, Tidelands.point(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)
	for k in 4:
		var a := k * TAU / 4.0
		var r := Tidelands.ARENA_R - 4.0
		Pickup.place(self, _cp(0.6) + Vector3(sin(a) * r, 0, cos(a) * r), "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := Tidelands.point(Tidelands.LANDING.x, Tidelands.LANDING.y - 11.0, 0.5)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_o"):
		var cp: Array = Game.flags["checkpoint_o"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Tidelands.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "QUILL'S LENSWORKS"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["hamlet_gate"].global_position, 12.0, _on_reach_hamlet],
		[markers["causeway_north"].global_position, 9.0, _on_cross_causeway],
		[markers["causeway_south"].global_position, 9.0, _on_see_sounding],
		[markers["docks"].global_position, 26.0, _on_near_docks],
		[_cp(), 20.0, _on_enter_cradle],
		[markers["cradle_gate"].global_position, 10.0, _on_reach_gate],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing site", Tidelands.LANDING], ["Lumen Reach", Tidelands.HAMLET], ["Pearl shallows", Tidelands.PEARL_BAY],
		["The Sounding", Vector2(-60, Tidelands.rift_z(-60))], ["Krell docks", Tidelands.DOCKS], ["East battery", Tidelands.BATTERY], ["The Cradle", Tidelands.CRADLE]]
	return {"title": "ORIEL  -  THE WAITING", "half": Tidelands.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var p := Vector2(x, z)
	if Tidelands.in_rift(p):
		if absf(x - Tidelands.CAUSEWAY_X) < 2.5 and causeway.visible:
			return Color(1.0, 0.85, 0.97)
		return Color(0.08, 0.15, 0.32)
	var h := Tidelands.height_at(x, z)
	if h < 0.0:
		return Color(0.35, 0.8, 0.82)
	var c := Tidelands.ground_color(x, z, h, Tidelands.path_distance(p))
	return c.darkened(clampf((h - 4.0) / 40.0, 0.0, 0.35))

# ================================================================== state
func _restore_state() -> void:
	var lit := 0
	for i in 3:
		if Game.flags.has("beacon_%d" % i):
			beacons[i].set_lit(true)
			lit += 1
		if Game.flags.has("conduit_%d" % i):
			conduits[i].set_broken(true)
	for i in Tidelands.PEARLS.size():
		if Game.flags.has("pearl_%d" % i):
			pearls[i].visible = false
	_set_causeway(lit >= 3)
	_set_pool(lit >= 3)
	if Game.flags.has("cradle_wall"):
		glass_wall.shatter(false)
	var past_boss := Game.is_quest_done("ascendant") or Game.quest_stage("ascendant") >= 2
	_set_colossus(past_boss)
	if past_boss and not (Game.is_quest_done("ascendant") or Game.quest_stage("ascendant") >= 3):
		_spawn_vance_npc()
		_korr_at("arena")
		_ilsa_at("arena")
		_aster_at("arena")
	elif past_boss:
		_korr_at("ship")
		_ilsa_at("ship")
	elif Game.is_quest_done("siege_lines") or Game.quests.has("ascendant"):
		_korr_at("gate")
		_ilsa_at("gate")
	elif Game.quest_stage("siege_lines") >= 2:
		_korr_at("docks")
		_ilsa_at("hamlet")
	elif Game.quests.has("light_work") or Game.quest_stage("deep_water") >= 1:
		_ilsa_at("hamlet")
	var w := "prism" if Game.weapons.has("prism") else ("frost" if Game.weapons.has("frost") else ("seeker" if Game.weapons.has("seeker") else ""))
	player.equip(w)

func _set_pool(on: bool) -> void:
	_pool_light.material_override = Build.glow(Color(1.0, 0.85, 0.97), 4.0) if on else Build.mat(Color(0.5, 0.48, 0.55), 0.3, 0.2)
	_pool_omni.light_energy = 2.5 if on else 0.0

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_o"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_motes.global_position = player.global_position + Vector3(0, -1.0, 0)
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
		_check_area()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.dead and not _fight and not Tidelands.in_rift(Vector2(player.global_position.x, player.global_position.z)):
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	_moon.rotation.y += delta * 0.003
	var halo: Node3D = colossus["halo"]
	halo.rotation.z += delta * (0.25 if _awake else 0.02)
	for k in colossus["rings"].size():
		var r: Node3D = colossus["rings"][k]
		r.rotate_object_local(Vector3.UP, delta * (0.6 + k * 0.3) * (1.0 if _awake else 0.1))
	if player.global_position.y < -40.0 and not player.dead:
		player.recover_from_fall(checkpoint, checkpoint_yaw)
		if not _fell_once:
			_fell_once = true
			Game.say("Pip", "Okay - nobody does that again. The Sounding doesn't have a bottom. Or if it does, it's not a nice one.")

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
	if p2.distance_to(Tidelands.CRADLE) < Tidelands.ARENA_R + 2.0:
		id = "cradle"
	elif p2.distance_to(Tidelands.DOCKS) < 30.0:
		id = "docks"
	elif p2.distance_to(Tidelands.BATTERY) < 18.0:
		id = "battery"
	elif p2.distance_to(Tidelands.HAMLET) < 30.0:
		id = "hamlet"
	elif p2.distance_to(Tidelands.LANDING) < 20.0:
		id = "landing"
	elif p2.distance_to(Tidelands.PEARL_BAY) < 36.0:
		id = "bay"
	elif Tidelands.rift_distance(p2) < Tidelands.RIFT_HALF + 4.0:
		id = "rift"
	if id != "" and id != _area:
		_area = id
		var names := {"cradle": "THE CRADLE", "docks": "KRELL FORWARD DOCK", "battery": "THE EAST BATTERY", "hamlet": "LUMEN REACH\nVillage of the Keepers",
			"landing": "LANDING SITE\nOriel", "bay": "THE PEARL SHALLOWS", "rift": "THE SOUNDING"}
		if not _fight:
			hud.show_area(names[id])
	elif id == "":
		_area = ""

func _update_dynamic_markers() -> void:
	for i in 3:
		if not beacons[i].lit:
			markers["beacon"].global_position = beacons[i].global_position + Vector3.UP * 9.0
			break
	for i in 3:
		if not conduits[i].broken:
			markers["conduit"].global_position = conduits[i].global_position + Vector3.UP * 4.0
			break
	for i in Tidelands.PEARLS.size():
		if not Game.flags.has("pearl_%d" % i):
			markers["pearl"].global_position = pearls[i].global_position + Vector3.UP * 2.0
			break
	if vance and is_instance_valid(vance) and _fight and markers.has("vance"):
		markers["vance"].global_position = vance.frame_position() + Vector3.UP * 3.5

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["oriel_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 6\nTHE WAITING")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("ORIEL\nEnd of the deep lane")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Air: lovely. Water: warm. Sky: has a planet in it. I like it here. Something's going to ruin it, isn't it."],
		["Korr", "(climbing out of the Verdict) Twelve Krell frigates on the north shore. That's not a mining crew. That's the whole Board's navy."],
		["Ilsa", "And look north, past the docks. Jax - it's a person. Sitting down. It must be fifty metres tall."],
		["Jax", "Vance's 'something waiting'. Great. What's between us and it?"],
		["Pip", "A canyon with no bottom, a Krell fleet, and - oh. An island village, just east. Somebody's lit the lamps."],
		["Jax", "Then we start there. Korr, keep the engines warm."],
		["Korr", "They're always warm, Vega."],
	], func():
		Game.quest_updated.emit("deep_water")
		Game.notify.emit("Krell aegis troopers carry starglass shields: flank them, or crack the shield.", Color(0.6, 0.95, 1.0))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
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
	if Game.quests.has("foundry_fall"):
		opts.append(["Fly to Kaldra.", func(): _travel("kaldra")])
	elif Game.at_stage("ascendant", 3) or Game.is_quest_done("ascendant"):
		opts.append(["Follow the Cradle's heading.", _launch_oriel])
	opts.append(["Fly back to Embrys.", func(): _travel("embrys")])
	opts.append(["Fly back to Solenne.", func(): _travel("solenne")])
	opts.append(["Fly back to Tessaly.", func(): _travel("tessaly")])
	opts.append(["Fly back to Port Halcyon.", func(): _travel("halcyon")])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("ascendant", 3) else "Vance is in the Verdict's brig, Korr's on our wing, and the Cradle's given us a heading. Ready when you are."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(Tidelands.point(Tidelands.LANDING.x, Tidelands.LANDING.y - 11.0, 0.5), PI)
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

func _launch_oriel() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("ascendant"):
		Game.advance_quest("ascendant")
	Game.location = "space"
	Game.flags["flight_leg"] = "oriel"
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

# ================================================================== Deep Water
func _on_reach_hamlet() -> void:
	if not Game.at_stage("deep_water", 0) or dialogue.active:
		return
	_set_checkpoint(markers["hamlet_gate"].global_position + Vector3.UP * 0.3, PI * 0.75)
	Game.advance_quest("deep_water")
	_ilsa_at("hamlet")
	Game.say("Aster", "Travellers. Real ones, with luggage. Come in, come in. The Keepers' Hall is the large dome. Mind the nets.")

func _talk_aster() -> void:
	if Game.at_stage("deep_water", 1):
		_talk([
			["Aster", "I am Aster, eldest of the Keepers. The Builders made us to tend the beacons and wait for travellers. You are the first in four hundred years who did not arrive by accident."],
			["Jax", "Jax Vega. Courier. This is Dr. Varn, and Pip."],
			["Pip", "Hello! You're very shiny. That's a compliment where I come from."],
			["Aster", "Thank you. I polish."],
			["Ilsa", "The giant in the north - the inscriptions call it the Cradle. What is it waiting for?"],
			["Aster", "Not for him. A man in a fine suit came with fuel, and called himself its owner. He cut the power from our beacons to feed his docks. Without the beacons, the causeway over the Sounding went dark."],
			["Aster", "And now he grows something in the Cradle's lap. A frame of starglass. He means to put it on like a crown and tell the Cradle what to do."],
			["Jax", "Not if I get there first. How do I relight the beacons?"],
			["Aster", "With a great deal of light, all at once. Go and see Quill. Quill has been building something - for a very long time, very slowly."],
		], func(): Game.advance_quest("deep_water"))
		return
	if Game.at_stage("ascendant", 2):
		_talk([
			["Aster", "It has not spoken in eleven thousand years. It spoke to you."],
			["Ilsa", "It said it's waiting for travellers. For the lanes to be full again."],
			["Aster", "Then it is waiting for you, courier - and for everyone like you. The Builders went on ahead. They left the door open, and they left us to mind it."],
			["Aster", "Go. Carry things. Fill the lanes. And the Cradle has given your ship a gift: a heading. Kaldra, the foundry where the lanes were cast. The Builders went on from there."],
			["Jax", "Is that a job offer?"],
			["Aster", "It is the oldest job there is."],
			["Korr", "Vance is in my brig. I'll fly escort. Somebody has to keep you out of trouble, Vega."],
			["Jax", "Back to the Kestrel, then. Pip - we've got deliveries."],
		], func():
			Game.advance_quest("ascendant")
			_ilsa_at("ship")
			_korr_at("ship")
			if npcs.has("vance"):
				npcs["vance"].queue_free()
				npcs.erase("vance"))
		return
	if Game.is_quest_done("ascendant") or Game.at_stage("ascendant", 3):
		_talk([["Aster", ["The beacons have never burned so brightly. I think the Cradle is pleased. It is hard to tell. It is very large.", "Come back with travellers, courier. We have so many lamps to light.", "Quill wishes it to be known that the Prism Cannon is under warranty. I do not know what that means."].pick_random()]])
		return
	_talk([["Aster", ["The beacons are on the islets west, south and east of the Sounding. Light them and the road will come back.", "We do not fight. We were not made for it. But we are very good at waiting, and we are very good at hoping.", "The deep lane was built to bring people here. Then the people stopped coming. We kept the lamps lit anyway."].pick_random()]])

# ================================================================== Light Work
func _talk_quill() -> void:
	if Game.at_stage("light_work", 0):
		_talk([
			["Quill", "Ah. You are the courier. Aster said you would be loud. You are not loud. I am disappointed and relieved."],
			["Quill", "This is the Prism Cannon. Builder lens, Keeper housing, and a trigger I added because the Builders did not believe in triggers."],
			["Jax", "How does it work?"],
			["Quill", "Hold the trigger. It drinks light. Release, and it gives it all back at once, in a line. Through things. Several things."],
			["Quill", "Charge it fully - you will see the core go white - and the beam is strong enough to wake a beacon. Or break starglass. The man in the suit grows a great deal of starglass."],
			["Quill", "Key 8. I engraved it. In very small letters."],
		], func():
			Game.give_weapon("prism")
			player.equip("prism")
			player._update_weapon_visibility()
			Sfx.play("pickup")
			Game.notify.emit("Got the Prism Cannon  (8)  -  hold to charge, release to fire a piercing beam", Color(1.0, 0.78, 0.95))
			Game.advance_quest("light_work")
			var have := 0
			for k in 3:
				if Game.flags.has("beacon_%d" % k):
					have += 1
			if have > 0:
				Game.quests["light_work"]["counter"] = have
				if have >= 3:
					Game.advance_quest("light_work"))
		return
	_talk([
		["Quill", ["Welcome to my lensworks. I have been open for four hundred years. You are my second customer.", "Every lens in Lumen Reach is mine. Except that one. That one is a puddle.", "The cannon likes to be fully charged. So do I. I am a Keeper. We run on light."].pick_random()],
		_choice([
			["Show me what you've got.", func(): menus.open("shop")],
			["Just looking.", func(): pass],
		]),
	])

func _on_beacon_lit(i: int) -> void:
	Game.flags["beacon_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("light_work", 1):
		Game.add_quest_counter("light_work")
	var have := 0
	for k in 3:
		if Game.flags.has("beacon_%d" % k):
			have += 1
	Game.notify.emit("Light beacon woken  (%d / 3)" % have, Color(1.0, 0.85, 0.97))
	if have >= 3:
		_set_causeway(true)
		_set_pool(true)
		Sfx.play("crystal", 0.0, 0.5)
		FX.ring(markers["causeway_south"].global_position, Color(1.0, 0.85, 0.97), 12.0, 0.8)
		Game.say("Pip", "All three beacons! And look at the Sounding - there's a bridge made of light! Lumen Reach's lamps are back on, too.")
	else:
		Game.say("Pip", ["One down! It's throwing light at the others.", "Two! The Lens Pool in town just flickered."][have - 1])

func _on_see_sounding() -> void:
	if Game.flags.has("sounding_seen") or causeway.visible:
		return
	Game.flags["sounding_seen"] = true
	Game.say("Pip", "That's the Sounding. Don't drop anything. Like yourself. Those gold pylons used to throw a bridge across it.")

func _on_cross_causeway() -> void:
	if not Game.at_stage("light_work", 2) or dialogue.active:
		return
	_set_checkpoint(markers["causeway_north"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("light_work")
	Game.say("Korr", "(over comms) I see you on the north shore. There's a fuel line running from the docks to the Cradle - three conduits on it. Cut them, and Vance's toy starves.")

# ================================================================== Siege Lines
func _on_conduit_down(i: int) -> void:
	Game.flags["conduit_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("siege_lines", 0):
		Game.add_quest_counter("siege_lines")
	var have := 0
	for k in 3:
		if Game.flags.has("conduit_%d" % k):
			have += 1
	Game.notify.emit("Fuel conduit destroyed  (%d / 3)" % have, Color(1.0, 0.75, 0.4))
	if have >= 3:
		Game.say("Pip", "That's the last conduit! The pipeline's dumping starglass all over the grass. The docks are going to be furious.")
	if Game.at_stage("siege_lines", 1) and _alive_docks() == 0:
		_docks_cleared()

func _on_near_docks() -> void:
	if Game.flags.has("dock_alarm") or _alive_docks() == 0:
		return
	Game.flags["dock_alarm"] = true
	Sfx.set_music("battle")
	Game.say("Krell PA", "Hostile on the dock. All hands. The Director's initiation is in progress and is not to be disturbed.")

func _alive_docks() -> int:
	var n := 0
	for e in _dock_alive:
		if is_instance_valid(e) and not e.get("_dead"):
			n += 1
	return n

func _on_dock_enemy_down(e: Enemy) -> void:
	_dock_alive.erase(e)
	if _dock_alive.is_empty():
		Game.flags["docks_clear"] = true
		Sfx.set_music("tide")
		if Game.at_stage("siege_lines", 1):
			_docks_cleared()
		else:
			Game.say("Pip", "Dock's clear. Nobody left to file a complaint.")

func _docks_cleared() -> void:
	Game.advance_quest("siege_lines")
	_korr_at("docks")
	Game.say("Korr", "(landing the Verdict on the dock) Nice work. Get over here, Vega - I've been in their systems.")

func _talk_korr() -> void:
	if Game.at_stage("siege_lines", 2):
		_talk([
			["Korr", "Their logs, the lot. Vance didn't come here to sell fuel. He came to buy the Cradle with it."],
			["Korr", "The Builders left it running on standby. It takes orders from whoever it decides is worth listening to. Vance has grown himself a war-frame out of forty tonnes of starglass, so it'll mistake him for something important."],
			["Ilsa", "(over comms) The Ascendant. That's what the logs call it. Jax, if it works, Krell owns every lane at once."],
			["Jax", "Then it doesn't work. Where is he?"],
			["Korr", "In the Cradle's lap. The gate's grown shut with starglass. Your new toy should handle it - full charge, dead centre."],
			["Korr", "I'll meet you at the gate. Ilsa too. And Vega - when it's done, he's mine. Alive."],
			["Jax", "Alive. Deal."],
		], func():
			Game.advance_quest("siege_lines")
			_korr_at("gate")
			_ilsa_at("gate")
			if Game.flags.has("cradle_wall") and Game.at_stage("ascendant", 0):
				Game.advance_quest("ascendant"))
		return
	if Game.quests.has("light_work") and not Game.quests.has("hesk"):
		_talk([
			["Korr", "Vega. A word. The east battery on the north shore - see the guns? Commodore Hesk runs it."],
			["Korr", "Hesk gave the order at Tessaly. The one my crew didn't come back from. He's here. Of course he's here."],
			["Jax", "You want him dead?"],
			["Korr", "I want him stopped. I'm too angry to do it properly. You're not."],
		], func():
			Game.start_quest("hesk")
			if Game.flags.has("hesk_dead"):
				Game.advance_quest("hesk"))
		return
	if Game.at_stage("hesk", 1):
		_talk([
			["Korr", "Hesk's down? ...Good. Good."],
			["Korr", "I thought I'd feel something bigger. I just feel tired. Here - his bounty. Krell owes it to somebody, and it isn't him."],
		], func(): Game.advance_quest("hesk"))
		return
	if Game.at_stage("ascendant", 0) or Game.at_stage("ascendant", 1):
		_talk([["Korr", ["Full charge, dead centre. Then he's got nowhere to hide.", "Whatever he's grown, it's still Vance inside it. He always flinches first.", "If the Cradle wakes up angry, we run. That's the whole plan."].pick_random()]])
		return
	if Game.at_stage("ascendant", 2):
		_talk([["Korr", "Talk to the Keeper. I've got him. He's not going anywhere, and for once he knows it."]])
		return
	_talk([["Korr", ["The Verdict's fuelled. Say the word.", "Krell aegis troops. Shield up front, nothing at the back. Go round.", "You've got a good crew, Vega. Talking robot, angry archaeologist, me. Don't waste it."].pick_random()]])

# ================================================================== Ascendant
func _on_reach_gate() -> void:
	if Game.flags.has("gate_seen") or glass_wall.broken:
		return
	Game.flags["gate_seen"] = true
	if Game.quests.has("ascendant"):
		Game.say("Pip", "There's the gate. Starglass, wall to wall. Full charge, Jax.")
	else:
		Game.say("Pip", "The Cradle's gate. Grown shut. And there's a lot of Krell between here and Korr's docks.")

func _on_wall_broken() -> void:
	Game.flags["cradle_wall"] = true
	if Game.at_stage("ascendant", 0):
		Game.advance_quest("ascendant")
		_set_checkpoint(markers["cradle_gate"].global_position + Vector3.UP * 0.3, PI)
		Game.say("Ilsa", "(over comms) It's open. Jax - something's moving in the Cradle's lap.")
	else:
		Game.say("Pip", "Well. That's open now. Vance is going to notice.")

func _on_enter_cradle() -> void:
	if dialogue.active or _fight:
		return
	if not Game.at_stage("ascendant", 1) or vance == null or vance._dead:
		return
	if Game.flags.has("vance_ascendant_met"):
		_start_fight()
		return
	Game.flags["vance_ascendant_met"] = true
	_fight = true
	player.controls_enabled = false
	_set_wall_block(true)
	Sfx.play("explode", -4.0, 0.4)
	await get_tree().create_timer(1.6).timeout
	_talk([
		["Vance", "Mr. Vega. You cut my fuel lines, sent my garrison home in pieces, and brought Korr. I'd fire you, if you worked for me."],
		["Korr", "(over comms) Hello, Rhys."],
		["Vance", "Silas. Still angry. It doesn't suit you."],
		["Vance", "The Cradle doesn't want fuel, as it turns out. It wants a key. So I grew one. The Ascendant - forty tonnes of starglass, cut to the Builders' own pattern."],
		["Jax", "That's a lot of glass for one man."],
		["Vance", "And everything you own, it bends around. Shall we?"],
		["Pip", "Jax - that barrier's a prism! Like the beacons! Full charge!"],
	], _start_fight)

func _set_wall_block(on: bool) -> void:
	# The gate seals behind Jax for the fight: a hard-light curtain where the glass was
	glass_wall.collision_layer = 1 if (on or not glass_wall.broken) else 0

func _start_fight() -> void:
	_fight = true
	_set_wall_block(true)
	_set_checkpoint(Tidelands.point(Tidelands.CRADLE_GATE.x, Tidelands.CRADLE_GATE.y + 6.0, 0.5), PI)
	hud.show_area("THE ASCENDANT")
	Sfx.set_music("finale")
	if not vance.active:
		vance.activate()
	Game.notify.emit("Shatter the barrier with a full-charge Prism shot, then hit him with everything. Jump the light rings.", Color(1.0, 0.8, 0.95))

func _on_vance_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Vance", "Enough. Dock crews, to the Cradle. Remind Mr. Vega what an invoice looks like.")
	elif phase == 3:
		Game.say("Vance", "Do you know what this cost? Do you have ANY idea what this cost?!")

func _on_vance_reinforcements() -> void:
	var c := _cp()
	var kinds := ["trooper", "aegis", "hornet"] if vance.phase == 2 else ["aegis", "hornet", "hornet"]
	for k in kinds.size():
		var a := k * TAU / 3.0 + 0.8
		var p := c + Vector3(sin(a) * (Tidelands.ARENA_R - 6.0), 0.5 if kinds[k] != "hornet" else 5.0, cos(a) * (Tidelands.ARENA_R - 6.0))
		var e := Enemy.create(kinds[k], p)
		e.aggro_range = 60.0
		add_child(e)
		e.active = true
		_reinforcements.append(e)
		FX.flash(p + Vector3.UP, Color(0.5, 0.85, 1.0), 1.6, 0.3)
		FX.ring(p + Vector3.UP * 0.1, Color(0.5, 0.85, 1.0), 3.0, 0.4)

func _on_vance_defeated() -> void:
	_fight = false
	markers.erase("vance")
	Sfx.set_music("tide")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(0.5, 0.85, 1.0), 1.4, 0.3)
			e.queue_free()
	_reinforcements.clear()
	player.controls_enabled = false
	await get_tree().create_timer(0.6).timeout
	vance.eject_pilot()
	_spawn_vance_npc()
	_korr_at("arena")
	_ilsa_at("arena")
	_aster_at("arena")
	FX.ring(_cp(0.2) + Vector3(0, 0, 7.0), Color(1.0, 0.85, 0.95), 4.0, 0.4)
	_talk([
		["Vance", "(climbing out of the wreck) No - no, no. It was working. Wake UP. I brought you fuel. I brought you a KEY. I am the one who woke you!"],
	], func():
		_set_colossus(true)
		Sfx.play("crystal", 4.0, 0.35)
		Sfx.play("engine", 0.0, 0.3)
		FX.flash(colossus["core"].global_position, Color(1.0, 0.9, 0.7), 8.0, 0.6)
		FX.ring(_cp(0.3), Color(1.0, 0.9, 0.7), 26.0, 1.2)
		await get_tree().create_timer(1.8).timeout
		_talk([
			["THE CRADLE", "TRAVELLER?"],
			["Vance", "Yes! Yes. Rhys Vance, Director of - Chairman of - I own the lanes. All of them. You will open them for me."],
			["THE CRADLE", "NO. YOU ARE NOT A TRAVELLER. YOU ARE A TOLLKEEPER."],
			["THE CRADLE", "WE BUILT THE LANES TO BE OPEN. WE ARE WAITING FOR THOSE WHO CARRY THINGS TO ONE ANOTHER. NOT FOR THOSE WHO CHARGE FOR THE ROAD."],
			["THE CRADLE", "...COURIER. YOU HAVE CARRIED A GREAT DEAL. CONTINUE."],
			["Pip", "Did - did a fifty-metre statue just tell us to keep up the good work?"],
			["Vance", "...A machine with principles. How very inconvenient."],
			["Korr", "Rhys Vance. By the authority of - well. Me. You're under arrest."],
			["Vance", "On what charge, Silas? Krell owns the law out here."],
			["Korr", "Not out here. Out here, there's just the road. And you tried to sell it."],
			["Jax", "Courier's rules, Vance. You don't open the package, and you don't own the road. You just deliver."],
			["Jax", "So here's your delivery: one cell, a long flight, and a very angry board of directors."],
			["Pip", "Signed for!"],
		], func():
			Game.advance_quest("ascendant")
			_set_wall_block(false)
			Game.say("Aster", "(walking into the Cradle, very slowly) Courier. Please. I would like a word.")))

func _talk_vance() -> void:
	_talk([["Vance", ["Don't gloat, Mr. Vega. It's unbecoming. Leave that to Silas.", "The Board will send someone else. They always do. They'll just be less charming.", "Forty tonnes. Do you know what forty tonnes of starglass costs? Neither do I, any more. That's the problem."].pick_random()]])

func _talk_ilsa() -> void:
	if Game.at_stage("ascendant", 2):
		_talk([["Ilsa", "Eleven thousand years, Jax. It's been waiting eleven thousand years for someone to be worth talking to. Go and see Aster."]])
		return
	if Game.at_stage("ascendant", 3) or Game.is_quest_done("ascendant"):
		_talk([["Ilsa", ["'We left the door open.' I'm going to be translating that sentence for the rest of my life.", "Where did the Builders go, Jax? And how long until we can follow them?", "I've filled four notebooks. Pip says that's a personal best. Pip is counting my notebooks."].pick_random()]])
		return
	if Game.at_stage("deep_water", 0):
		_talk([["Ilsa", "The village is just east, past the lamps. Let's go and say hello."]])
		return
	_talk([["Ilsa", ["The Keepers are Builder-made, Jax. Androids who've been keeping the lights on for eleven thousand years. I could cry.", "The Cradle's posture - seated, hands on knees. It's not a weapon. It's a host. It's waiting for guests.", "The Sounding goes down further than Pip's scanner can reach. Aster says it 'goes down to where the lanes start'."].pick_random()]])

# ================================================================== side jobs
func _talk_marisol() -> void:
	if not Game.quests.has("pearl_diver"):
		if not Game.is_quest_done("deep_water"):
			_talk([["Marisol", "Talk to Aster first, stranger. Then we'll talk pearls."]])
			return
		_talk([
			["Marisol", "You're the courier? Good. I need something carried, and it's me, out of a bad mood."],
			["Marisol", "Dawn pearls. They grow in the eastern shallows and hold sunlight for years. Every spring we fill the lanterns with them for the festival."],
			["Marisol", "The Krell set their drones on the reef. I'm a diver, not a fighter. Five pearls. Please."],
			["Jax", "Five pearls. Done."],
		], func():
			Game.start_quest("pearl_diver")
			var have := 0
			for k in Tidelands.PEARLS.size():
				if Game.flags.has("pearl_%d" % k):
					have += 1
			Game.quests["pearl_diver"]["counter"] = have
			if have >= Tidelands.PEARLS.size():
				Game.advance_quest("pearl_diver"))
		return
	if Game.at_stage("pearl_diver", 1):
		_talk([
			["Marisol", "Oh, look at them. Still warm. The festival's back on."],
			["Marisol", "Keep one in your pocket and take this. And I asked Quill to put a pearl in your cannon's lens. He says it charges faster now. He says a lot of things."],
		], func():
			Game.advance_quest("pearl_diver")
			Game.upgrades["prism"] = mini(Game.upgrades.get("prism", 0) + 1, 3)
			Game.notify.emit("Prism Cannon upgraded: Focus Lattice rank %d" % Game.upgrades["prism"], Color(1.0, 0.78, 0.95)))
		return
	if Game.at_stage("pearl_diver", 0):
		_talk([["Marisol", "Eastern shallows. Look for the glowing shells. And the drones. Mostly avoid the drones."]])
		return
	_talk([["Marisol", ["Come back for the festival. Every lantern on the island, all at once. You'll see it from orbit.", "Keepers don't dive. They sink. Very dignified. Very slow.", "My grandmother said Oriel was the end of the road. I think it might be the start of one."].pick_random()]])

func _take_pearl(i: int) -> void:
	Game.flags["pearl_%d" % i] = true
	pearls[i].visible = false
	Sfx.play("pickup", -2.0, 1.3)
	Sfx.play("crystal", -6.0, 1.6)
	Game.add_quest_counter("pearl_diver")
	var have := 0
	for k in Tidelands.PEARLS.size():
		if Game.flags.has("pearl_%d" % k):
			have += 1
	Game.notify.emit("Dawn pearl  (%d / %d)" % [have, Tidelands.PEARLS.size()], Color(1.0, 0.92, 0.85))

func _on_hesk_down(_e: Enemy) -> void:
	Game.flags["hesk_dead"] = true
	markers.erase("hesk")
	if Game.at_stage("hesk", 0):
		Game.advance_quest("hesk")
		Game.say("Pip", "Commodore Hesk is down. Korr's going to want to hear it from you.")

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
	if _fight and vance:
		_fight = false
		Sfx.set_music("tide")
		markers.erase("vance")
		vance.queue_free()
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_vance()
		_set_wall_block(false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Ow. Again.", "Still here. Still annoyed.", "Right. Less getting hit this time."].pick_random())
