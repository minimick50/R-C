extends Node3D
## Verdance: the jungle planet. Builds the world, places characters, and runs the opening missions.

const QuestData := preload("res://scripts/quests.gd")

var player: Player
var pip: Pip
var hud: HUD
var dialogue: DialogueUI
var menus: GameMenus
var sun: DirectionalLight3D

var ship_root: Node3D
var town: Dictionary
var camp: Dictionary
var ruins: Dictionary
var boss: Boss
var rustjaw: Enemy
var ilsa: NPC
var npcs := {}
var targets: Array[RangeTarget] = []
var crystals: Array[CrystalTarget] = []
var pylon_hornets: Array = []
var markers := {}
var triggers: Array = []      # [center, radius, callable, id]
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0
var _marker_t := 0.0
var _save_t := 0.0
var _boss_fight := false
var _launching := false
var _ui_cooldown := 0.0

func _ready() -> void:
	Game.in_menu = false
	Game.location = "verdance"
	Terrain.reset_world()
	Game.markers = markers
	get_tree().paused = false
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_water()
	_build_foliage()
	_build_places()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Verdance built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("jungle")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("intro_done"):
		_intro()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.45, 0.72)
	sky_mat.sky_horizon_color = Color(0.68, 0.82, 0.8)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.12, 0.2, 0.14)
	sky_mat.ground_horizon_color = Color(0.6, 0.75, 0.7)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.1
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.78, 0.74)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.25
	env.fog_aerial_perspective = 0.4
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.5
	add_child(sun)
	# Gas giant and moon in the sky
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 140.0
	pm.height = 280.0
	pm.radial_segments = 48
	pm.rings = 24
	planet.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/planet.gdshader")
	mat.set_shader_parameter("light_dir", Vector3(-0.5, 0.1, 0.85))
	planet.material_override = mat
	planet.position = Vector3(420, 330, -560)
	planet.rotation_degrees = Vector3(18, 0, 24)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(planet)
	var ring := Build.torus(planet, 175.0, 230.0, Build.glow(Color(0.95, 0.85, 0.7, 0.35), 0.6))
	ring.scale = Vector3(1, 0.02, 1)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 28.0
	mm.height = 56.0
	moon.mesh = mm
	var mmat := ShaderMaterial.new()
	mmat.shader = preload("res://shaders/planet.gdshader")
	mmat.set_shader_parameter("color_a", Color(0.85, 0.88, 0.9))
	mmat.set_shader_parameter("color_b", Color(0.6, 0.65, 0.72))
	mmat.set_shader_parameter("bands", 3.0)
	moon.material_override = mmat
	moon.position = Vector3(-520, 280, -420)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)

func _build_terrain() -> void:
	var res := Terrain.RES
	var half := Terrain.HALF_SIZE
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Terrain.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Terrain.ground_color(x, z, h, Terrain.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "verdance")
	GroundCover.add_to(self, "verdance", func(p: Vector2): return 0.0 if p.distance_to(Terrain.TOWN) < 12.0 else Terrain.path_distance(p))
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
	# Invisible boundary walls
	for side in 4:
		var wall := StaticBody3D.new()
		add_child(wall)
		var p: Vector3 = [Vector3(0, 30, -192), Vector3(0, 30, 192), Vector3(-192, 30, 0), Vector3(192, 30, 0)][side]
		var s := Vector3(400, 120, 2) if side < 2 else Vector3(2, 120, 400)
		Build.collider_box(wall, s, p)

func _build_water() -> void:
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	pm.subdivide_width = 60
	pm.subdivide_depth = 60
	water.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/water.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	nt.noise = fn
	mat.set_shader_parameter("wave_noise", nt)
	water.material_override = mat
	water.position.y = Terrain.WATER_LEVEL
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _ok_for_plant(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	if abs(x) > 188.0 or abs(z) > 188.0:
		return false
	var p := Vector2(x, z)
	if Terrain.in_zone(p, zone_margin):
		return false
	if Terrain.path_distance(p) < path_margin:
		return false
	if Terrain.river_factor(x, z) > 0.0:
		return false
	return Terrain.height_at(x, z) > Terrain.WATER_LEVEL + 0.4

func _build_foliage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var mat := Foliage.make_material(0.0, 0.1)
	var mat_glow := Foliage.make_material(1.6, 0.15)
	var colliders := StaticBody3D.new()
	add_child(colliders)
	var placed := {
		"canopy": [], "palm": [], "fern": [], "bush": [], "rock": [], "mush": [],
	}
	var counts := {"canopy": 340, "palm": 260, "fern": 1100, "bush": 600, "rock": 140, "mush": 160}
	var margins := {"canopy": [7.0, 8.0], "palm": [4.0, 4.5], "fern": [1.0, 2.6], "bush": [2.0, 3.0], "rock": [2.0, 3.0], "mush": [0.0, 2.2]}
	var tints := {"canopy": [], "palm": [], "fern": [], "bush": [], "rock": [], "mush": []}
	for kind in counts:
		for i in counts[kind]:
			var x := rng.randf_range(-190, 190)
			var z := rng.randf_range(-190, 190)
			if not _ok_for_plant(x, z, margins[kind][0], margins[kind][1]):
				continue
			var h := Terrain.height_at(x, z)
			var s := rng.randf_range(0.8, 1.3)
			if kind == "rock":
				s = rng.randf_range(0.6, 2.2)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
			placed[kind].append(Transform3D(basis, Vector3(x, h - 0.15, z)))
			var tint := Color.from_hsv(rng.randf_range(0.0, 0.08), rng.randf_range(0.0, 0.2), rng.randf_range(0.85, 1.15))
			tints[kind].append(Color(tint.r, tint.g, tint.b))
			if kind == "canopy":
				Build.collider_cyl(colliders, 0.8 * s, 14.0 * s, Vector3(x, h + 7.0 * s, z))
			elif kind == "palm":
				Build.collider_cyl(colliders, 0.35 * s, 8.0 * s, Vector3(x, h + 4.0 * s, z))
			elif kind == "rock" and s > 1.3:
				Build.collider_cyl(colliders, 1.1 * s, 1.2 * s, Vector3(x, h + 0.3 * s, z))
	Foliage.scatter(self, Foliage.canopy_tree(), placed["canopy"], mat, tints["canopy"])
	Foliage.scatter(self, Foliage.palm_tree(), placed["palm"], mat, tints["palm"])
	Foliage.scatter(self, Foliage.fern(), placed["fern"], mat, tints["fern"], true)
	Foliage.scatter(self, Foliage.bush(), placed["bush"], mat, tints["bush"])
	Foliage.scatter(self, Foliage.rock(), placed["rock"], Foliage.make_material(0.0, 0.0), tints["rock"])
	Foliage.scatter(self, Foliage.mushroom(), placed["mush"], Foliage.make_material(0.5, 0.02), tints["mush"], false)
	# Grass and glowing flowers in chunks so distant ones can be culled
	var grass_mesh := Foliage.grass_tuft()
	var flower_meshes := [Foliage.glow_flower(Color(1.0, 0.45, 0.75)), Foliage.glow_flower(Color(0.45, 0.8, 1.0)), Foliage.glow_flower(Color(1.0, 0.7, 0.25))]
	var chunk := 50.0
	var cx := -200.0
	while cx < 200.0:
		var cz := -200.0
		while cz < 200.0:
			var grass := []
			var flowers := [[], [], []]
			for i in 220:
				var x := cx + rng.randf() * chunk
				var z := cz + rng.randf() * chunk
				var on_path := Terrain.path_distance(Vector2(x, z)) < 1.8
				if abs(x) > 188 or abs(z) > 188 or on_path or Terrain.river_factor(x, z) > 0.0:
					continue
				var h := Terrain.height_at(x, z)
				if h < Terrain.WATER_LEVEL + 0.3:
					continue
				var gp := Vector2(x, z)
				if gp.distance_to(Terrain.RUINS) < 22.0 or gp.distance_to(Terrain.TOWN) < 12.5 or gp.distance_to(Terrain.SHIP) < 9.0:
					continue
				var tr := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), Vector3(x, h - 0.05, z))
				if i % 9 == 0 and not Terrain.in_zone(Vector2(x, z), -6.0):
					flowers[i % 3].append(tr)
				else:
					grass.append(tr)
			if not grass.is_empty():
				Foliage.scatter(self, grass_mesh, grass, mat, [], false, 75.0)
			for k in 3:
				if not flowers[k].is_empty():
					Foliage.scatter(self, flower_meshes[k], flowers[k], mat_glow, [], false, 90.0)
			cz += chunk
		cx += chunk

# ================================================================== places
func _ground(x: float, z: float, lift := 0.0) -> Vector3:
	return Terrain.point(x, z, lift)

func _marker(id: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Marker_" + id
	add_child(n)
	n.global_position = pos
	markers[id] = n
	return n

func _build_places() -> void:
	# The Kestrel at the landing clearing: nose to the south cliffs, cargo ramp facing the trail north
	var sp := Terrain.SHIP
	ship_root = Structures.ship(self, Vector3(sp.x, Terrain.height_at(sp.x, sp.y), sp.y), 0.0)
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Open cargo hatch", _on_ship_hatch, 3.5, func():
		return Game.at_stage("touchdown", 0))
	Interactable.create(self, hatch + Vector3(0, 0.01, 0), "Board the Kestrel and launch", _on_ship_hatch, 3.5, func():
		return Game.at_stage("liftoff", 1) or Game.is_quest_done("liftoff"))
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0, func():
		return not Game.at_stage("touchdown", 0) and not Game.at_stage("liftoff", 1))
	# Mossgate
	town = Structures.town(self, Vector3(0, 4.0, 0))
	_marker("town_gate_south", Vector3(0, 4.5, 31))
	# Bridge across the river on the south trail
	Structures.bridge(self, Vector2(1.5, 42.5), Vector2(0.0, 67.0))
	# Kito's range
	var rng_c := Vector3(0, 4.0, -44)
	var tpos := [Vector3(-8, 0, -60), Vector3(1, 0, -64), Vector3(10, 0, -58)]
	for i in 3:
		var t := RangeTarget.new()
		t.index = i
		t.on_hit = _on_target_hit
		t.down = Game.flags.has("target_%d" % i)
		add_child(t)
		t.global_position = _ground(tpos[i].x, tpos[i].z)
		targets.append(t)
	_marker("kito_targets", targets[0].global_position + Vector3.UP)
	var bench := Build.solid_box(self, Vector3(3.0, 1.0, 1.0), Structures.m_wood(), rng_c + Vector3(-4, 0.5, 0))
	bench.rotation_degrees.y = 10
	# Varn's camp
	var cc := Terrain.CAMP
	camp = Structures.camp(self, Vector3(cc.x, Terrain.height_at(cc.x, cc.y), cc.y))
	_marker("camp", camp_world(Vector3.ZERO))
	var clue_defs := [["recorder", "Play Ilsa's field recorder", _clue_recorder], ["map", "Examine the survey map", _clue_map], ["case", "Open the equipment case", _clue_case]]
	for cd in clue_defs:
		var id: String = cd[0]
		Interactable.create(self, camp_world(camp[id]), cd[1], cd[2], 2.6, func():
			return Game.at_stage("off_the_map", 3) and not Game.flags.has("clue_" + id))
	_marker("camp_clue", camp_world(camp["recorder"]))
	# The Sunken Observatory
	var rc := Terrain.RUINS
	ruins = Structures.ruins(self, Vector3(rc.x, 0.0, rc.y))
	_marker("ruins_entry", Vector3(rc.x + 26, 0.5, rc.y))
	_marker("courtyard", Vector3(rc.x + 6, 0.5, rc.y))
	var ppos := [Vector2(rc.x - 4, rc.y - 29), Vector2(rc.x - 4, rc.y + 28), Vector2(rc.x + 28, rc.y - 20)]
	for i in 3:
		var p := Structures.pylon(self, _ground(ppos[i].x, ppos[i].y), i, _on_crystal_hit)
		var c: CrystalTarget = p["crystal"]
		c.lit = Game.flags.has("pylon_%d" % i)
		crystals.append(c)
	_marker("pylon", crystals[0].global_position)
	var door_pos: Vector3 = ruins["dome_door"] + Vector3(rc.x, 0, rc.y)
	_marker("ilsa", door_pos)
	Interactable.create(self, door_pos, "Open the observatory door", _on_dome_door, 3.5, func():
		return Game.at_stage("observatory", 3))
	# Grove and gully markers
	_marker("grove", _ground(Terrain.GROVE.x, Terrain.GROVE.y, 1.0))
	_marker("rustjaw", _ground(Terrain.GULLY.x, Terrain.GULLY.y, 1.0))
	# Grove: glowing fruit trees
	var gmat := Build.mat(Color(0.32, 0.25, 0.18), 0.9)
	for i in 7:
		var a := i * TAU / 7.0
		var p2 := Terrain.GROVE + Vector2(cos(a), sin(a)) * 10.0
		var tree := StaticBody3D.new()
		add_child(tree)
		tree.global_position = _ground(p2.x, p2.y)
		Build.cyl(tree, 0.3, 4.0, gmat, Vector3(0, 2.0, 0), Vector3(0, 0, 8))
		Foliage.single(tree, "bush", Vector3(0.3, 3.5, 0), 2.1, 0.7)
		Foliage.single(tree, "bush", Vector3(-0.4, 4.3, 0.5), 1.5, 2.9)
		for k in 4:
			Build.sphere(tree, 0.18, Build.glow(Color(0.4, 0.75, 1.0), 2.0), Vector3(cos(k * 1.6) * 1.6, 4.0, sin(k * 1.6) * 1.6))
		Build.collider_cyl(tree, 0.35, 4.0, Vector3(0, 2.0, 0))
	# Gully: Krell salvage dump
	var gc := _ground(Terrain.GULLY.x, Terrain.GULLY.y)
	for k in 6:
		var off := Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
		var g := _ground(gc.x + off.x, gc.z + off.z)
		var crate := Build.solid_box(self, Vector3(1.6, 1.2, 1.6), Build.mat(Color(0.95, 0.72, 0.15), 0.5, 0.4), g + Vector3(0, 0.6, 0), Vector3(0, randf() * 90, 0))
		Build.box(crate, Vector3(1.62, 0.2, 1.62), Structures.m_dark(), Vector3(0, 0.2, 0))
	var sign_pos := _ground(gc.x + 10, gc.z + 2, 0)
	var sign := Build.solid_box(self, Vector3(3.2, 1.3, 0.1), Build.mat(Color(0.95, 0.72, 0.15)), sign_pos + Vector3(0, 2.0, 0), Vector3(0, 90, 0))
	Build.label(sign, "KRELL CONSOLIDATED\nAUTHORISED UNITS ONLY", Vector3(0, 0, 0.07), Color(0.1, 0.1, 0.1), 26, false)

func camp_world(local: Vector3) -> Vector3:
	var cc := Terrain.CAMP
	return Vector3(cc.x, Terrain.height_at(cc.x, cc.y), cc.y) + local

# ================================================================== characters
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var s := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants, "boots": Color(0.28, 0.2, 0.14)}
	s.merge(extra, true)
	return s

func _build_npcs() -> void:
	var tc := Vector3(0, 4.0, 0)
	npcs["dez"] = NPC.create(self, "dez", "Dez", "Quartermaster", tc + Vector3(14.6, 0, -5), -90.0,
		_style(Color(0.9, 0.72, 0.6), Color(0.75, 0.3, 0.2), "bun", Color(0.55, 0.35, 0.6), Color(0.3, 0.2, 0.35), Color(0.3, 0.3, 0.32), {"hat": "goggles"}), _talk_dez)
	npcs["oona"] = NPC.create(self, "oona", "Oona Reyes", "Marshal", tc + Vector3(-18, 0, -11.5), 0.0,
		_style(Color(0.45, 0.3, 0.22), Color(0.08, 0.06, 0.05), "bun", Color(0.3, 0.42, 0.3), Color(0.18, 0.28, 0.2), Color(0.25, 0.25, 0.2), {"scale": 1.04}), _talk_oona)
	npcs["kito"] = NPC.create(self, "kito", "Kito", "Ranger", _ground(-3, -46), 180.0,
		_style(Color(0.65, 0.48, 0.35), Color(0.1, 0.08, 0.06), "short", Color(0.4, 0.45, 0.25), Color(0.3, 0.32, 0.18), Color(0.3, 0.27, 0.2), {"hat": "ranger"}), _talk_kito)
	npcs["bo"] = NPC.create(self, "bo", "Bo", "Fruit seller", tc + Vector3(6, 0, 10.2), 180.0,
		_style(Color(0.85, 0.65, 0.5), Color(0.45, 0.28, 0.15), "bald", Color(0.95, 0.8, 0.35), Color(0.9, 0.9, 0.85), Color(0.35, 0.3, 0.25), {"beard": true, "scale": 1.12}), _talk_bo)
	ilsa = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", tc + Vector3(-14, 0, -8), 20.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["ilsa"] = ilsa
	markers["npc_dez"] = npcs["dez"]
	markers["npc_oona"] = npcs["oona"]
	markers["npc_kito"] = npcs["kito"]
	markers["npc_bo"] = npcs["bo"]
	npcs["dez"].marker_check = func(): return "!" if Game.at_stage("signed_for", 0) else ""
	npcs["oona"].marker_check = func():
		if Game.at_stage("signed_for", 1) or Game.at_stage("liftoff", 0): return "!"
		if Game.at_stage("bounty", 1): return "?"
		return ""
	npcs["kito"].marker_check = func():
		if Game.at_stage("off_the_map", 0): return "!"
		if Game.at_stage("off_the_map", 1) and Game.quests["off_the_map"]["counter"] >= 3: return "?"
		return ""
	npcs["bo"].marker_check = func():
		if not Game.quests.has("glowfruit") and Game.is_quest_done("signed_for"): return "!"
		if Game.at_stage("glowfruit", 1): return "?"
		return ""
	# Townsfolk who wander about
	var folk := [
		["Tomas", Color(0.7, 0.5, 0.4), Color(0.2, 0.6, 0.65), "cap", Vector3(4, 0, -6)],
		["Neve", Color(0.9, 0.75, 0.62), Color(0.75, 0.4, 0.3), "", Vector3(-6, 0, 8)],
		["Arjun", Color(0.55, 0.38, 0.28), Color(0.45, 0.5, 0.7), "", Vector3(10, 0, 4)],
		["Lia", Color(0.62, 0.45, 0.35), Color(0.8, 0.65, 0.3), "", Vector3(-12, 0, -2)],
		["Old Fen", Color(0.85, 0.7, 0.6), Color(0.5, 0.45, 0.4), "ranger", Vector3(2, 0, 18)],
	]
	var folk_lines := {
		"Tomas": "I only ate the leaves once. People need to let it go.",
		"Neve": "Freighters used to stop here every week. Since Krell showed up, it's more like every month.",
		"Arjun": "If you're heading out, take bolts. Krell plating shrugs off a lot, but not a good bolt.",
		"Lia": "Ilsa taught my kids to read the old observatory glyphs. She'd better come back.",
		"Old Fen": "Forty years on Verdance. The jungle's never been the problem. It's the people who come to dig it up.",
	}
	for f in folk:
		var nm: String = f[0]
		var style := _style(f[1], Color(0.15, 0.1, 0.07), ["short", "long", "bun"][randi() % 3], f[2], f[2].darkened(0.3), Color(0.28, 0.27, 0.3), {"hat": f[3]})
		var npc := NPC.create(self, nm.to_lower(), nm, "", tc + f[4], randf() * 360.0, style, func():
			_talk([[nm, folk_lines[nm]]]))
		npc.wander = true
	# Bounty board
	var board: Node3D = town["board"]
	Interactable.create(self, board.global_position + Vector3(0, 1.2, 0), "Read the bounty board", _on_bounty_board, 3.0)
	_marker("board", board.global_position)

func _build_enemies() -> void:
	var groups := [
		# South trail ambush
		["scrapper", 8, 96], ["scrapper", 2, 86], ["scrapper", 12, 84], ["hornet", -16, 100],
		# Wanderers between the ship and the river
		["scrapper", -40, 110], ["scrapper", 40, 100], ["hornet", 30, 120],
		# North trail
		["scrapper", 16, -62], ["scrapper", 24, -60], ["hornet", 32, -70],
		# Around the camp
		["scrapper", 50, -90], ["scrapper", 68, -70], ["hornet", 64, -92],
		# Trail to the observatory
		["scrapper", 40, -104], ["scrapper", 26, -114], ["hornet", 14, -110], ["scrapper", 6, -124], ["scrapper", 2, -112],
		# Observatory grounds
		["scrapper", -10, -112], ["scrapper", -10, -128], ["hornet", -44, -152], ["hornet", -44, -88], ["hornet", -10, -142],
		# Glowfruit grove
		["scrapper", 46, 24], ["scrapper", 58, 12], ["scrapper", 60, 24],
		# Gully guards
		["scrapper", -74, 10], ["scrapper", -86, 22],
		# Far reaches
		["hornet", -120, -40], ["scrapper", -110, -30], ["scrapper", 120, -30], ["hornet", 110, 60], ["scrapper", -100, 90], ["scrapper", 90, -140],
	]
	for g in groups:
		var e := Enemy.create(g[0], _ground(g[1], g[2], 0.5 if g[0] == "scrapper" else 4.0))
		add_child(e)
	if not Game.flags.has("rustjaw_dead"):
		rustjaw = Enemy.create("bruiser", _ground(Terrain.GULLY.x, Terrain.GULLY.y, 0.5), true, "RUSTJAW")
		rustjaw.aggro_range = 16.0
		add_child(rustjaw)
		rustjaw.defeated.connect(_on_rustjaw_defeated)
		markers["rustjaw"] = rustjaw
	if not Game.is_quest_done("observatory") and Game.quest_stage("observatory") <= 2:
		boss = Boss.new()
		boss.arena_center = Vector3(Terrain.RUINS.x + 2, 0.3, Terrain.RUINS.y)
		add_child(boss)
		boss.global_position = boss.arena_center + Vector3(-4, 0, 0)
		boss.rotation_degrees.y = 0
		boss.defeated.connect(_on_boss_defeated)
		boss.phase_changed.connect(_on_boss_phase)
		markers["boss"] = boss

func _build_pickups() -> void:
	var pads := {
		"pad_ship": Vector2(-14, 132), "pad_river": Vector2(7, 46), "pad_gully": Vector2(-88, 22),
		"pad_camp": Vector2(62, -76), "pad_ruins": Vector2(-40, -96),
	}
	for id in pads:
		var p := Pickup.place(self, _ground(pads[id].x, pads[id].y, 0.6), "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for i in 8:
		var a := i * TAU / 8.0 + 0.3
		var r := 6.0 + (i % 3) * 3.0
		var gp := Terrain.GROVE + Vector2(cos(a), sin(a)) * r
		var f := Pickup.place(self, _ground(gp.x, gp.y, 0.7), "glowfruit", 1, "fruit_%d" % i)
		if f:
			f.collected.connect(_on_glowfruit)
	# Supplies along the way
	for s in [[Vector2(-2, 100), "health"], [Vector2(20, -64), "bolts"], [Vector2(48, -96), "health"], [Vector2(10, -118), "bolts"], [Vector2(-14, -108), "health"], [Vector2(-76, 8), "health"], [Vector2(-12, -138), "bolts"]]:
		Pickup.place(self, _ground(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)

func _build_player() -> void:
	player = Player.new()
	var sp := Terrain.SHIP
	var start := Vector3(sp.x, Terrain.height_at(sp.x, sp.y) + 0.5, sp.y - 11.0)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint"):
		var c: Array = Game.flags["checkpoint"]
		checkpoint = Vector3(c[0], c[1], c[2])
		checkpoint_yaw = c[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = max(pos.y, Terrain.height_at(pos.x, pos.z) + 0.3)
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
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[Vector3(0, 4, 33), 7.0, _on_reach_town, "town"],
		[camp_world(Vector3.ZERO), 9.0, _on_reach_camp, "camp"],
		[Vector3(Terrain.RUINS.x + 30, 0, Terrain.RUINS.y), 12.0, _on_reach_ruins, "ruins"],
		[Vector3(Terrain.RUINS.x + 6, 0, Terrain.RUINS.y), 10.0, _on_enter_courtyard, "courtyard"],
		[Vector3(Terrain.GROVE.x, 0, Terrain.GROVE.y), 16.0, _on_reach_grove, "grove"],
		[Vector3(Terrain.GULLY.x, 0, Terrain.GULLY.y), 18.0, _on_reach_gully, "gully"],
	]

# ================================================================== state
func _restore_state() -> void:
	# A save made mid-boss-fight restarts the fight from the courtyard entrance
	if Game.at_stage("observatory", 2):
		Game.quests["observatory"]["stage"] = 1
	var gate_open := Game.quest_stage("observatory") == 1 or Game.quest_stage("observatory") >= 3 or Game.is_quest_done("observatory")
	_set_gate(gate_open)
	ilsa.visible = Game.is_quest_done("observatory")
	ilsa.interact_point.radius = 3.0 if ilsa.visible else 0.0
	player.equip("blaster")

func _set_gate(open: bool) -> void:
	ruins["gate_mesh"].visible = not open
	ruins["gate_collider"].disabled = open

func _process(delta: float) -> void:
	if _launching:
		return
	# Input for menus
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.dead:
			Game.player_position = player.global_position
			Game.has_position = true
	var beacon: Node3D = town.get("beacon")
	if beacon:
		beacon.visible = fmod(Time.get_ticks_msec() * 0.001, 1.6) < 0.8
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching

func _unhandled_input(event: InputEvent) -> void:
	if dialogue.active or _launching:
		return
	if menus.is_open():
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
		if Vector2(p.x - c.x, p.z - c.z).length() < t[1]:
			t[2].call()

func _update_dynamic_markers() -> void:
	for t in targets:
		if not t.down:
			markers["kito_targets"].global_position = t.global_position + Vector3.UP * 1.5
			break
	for id in ["recorder", "map", "case"]:
		if not Game.flags.has("clue_" + id):
			markers["camp_clue"].global_position = camp_world(camp[id])
			break
	for c in crystals:
		if not c.lit:
			markers["pylon"].global_position = c.global_position
			break
	# Glowfruit: point at the nearest remaining fruit
	var best: Node3D = null
	var bd := 1e9
	for n in get_children():
		if n is Pickup and n.kind == "glowfruit":
			var d: float = n.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = n
	if best:
		markers["grove"].global_position = best.global_position

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3.ZERO
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== intro
func _intro() -> void:
	Game.flags["intro_done"] = true
	player.controls_enabled = false
	await get_tree().create_timer(1.4).timeout
	hud.show_area("VERDANCE\nFrontier jungle world")
	await get_tree().create_timer(1.5).timeout
	_talk([
		["Pip", "Landing gear: intact. Hull: mostly intact. Pilot: annoyingly intact."],
		["Jax", "That was a textbook landing, Pip."],
		["Pip", "Which textbook? 'Crashes for Beginners'?"],
		["Jax", "We're down, we're on schedule and the cargo's fine. That's a win in my book. Where's Mossgate?"],
		["Pip", "North, across the river. Grab your gear from the cargo hatch first. Verdance has wildlife, Krell Consolidated has security robots, and neither of them likes visitors."],
		["Jax", "Then let's not keep them waiting."],
	], func():
		Game.quest_updated.emit("touchdown")
		Game.notify.emit("New mission: Touchdown", Color(0.4, 0.95, 1.0))
		Game.notify.emit("WASD move  |  Mouse look  |  Space jump (twice to boost)  |  Shift sprint  |  Q dodge  |  E interact", Color(0.85, 0.9, 0.95))
		Game.save_game())

# ================================================================== mission events
func _on_ship_hatch() -> void:
	if Game.at_stage("touchdown", 0):
		Sfx.play("pickup")
		Game.give_weapon("blaster")
		Game.give_weapon("wrench")
		player.equip("blaster")
		player._update_weapon_visibility()
		_talk([
			["Jax", "Courier blaster, Impact Wrench, and one parcel addressed to Dr. Ilsa Varn, Mossgate. Let's get paid."],
			["Pip", "Reminder: left mouse fires, right mouse aims, F swings the wrench. The blaster overheats if you hold the trigger like you hold opinions."],
		], func():
			Game.notify.emit("Got the Courier Blaster and the Impact Wrench", Color(1.0, 0.8, 0.4))
			Game.notify.emit("Left mouse fire  |  Right mouse aim  |  F wrench (press repeatedly for a combo)", Color(0.85, 0.9, 0.95))
			Game.advance_quest("touchdown"))
	elif Game.at_stage("liftoff", 1) or Game.is_quest_done("liftoff"):
		var opts := [["Launch for Port Halcyon", _launch]]
		if Game.quests.has("homecoming"):
			opts.append(["Fly home to Haven Falls.", _travel_haven])
			if Game.quests.has("return_to_sender"):
				opts.append(["Fly to Vesper.", _travel_vesper])
				if Game.quests.has("returns_desk") or Game.at_stage("dead_letters", 1):
					opts.append(["Fly to Farthing.", _travel_farthing])
					if Game.quests.has("golden_ticket"):
						opts.append(["Fly to Jubilee.", _travel_jubilee])
		opts.append(["Not yet - I want to look around a bit longer.", func(): pass])
		_talk([
			["Pip", "Fuel cell installed, nav computer loaded with Ilsa's coordinates. Ready when you are." if not Game.quests.has("homecoming") else "Haven's just over the hills. Or anywhere else - say the word."],
			_choice(opts),
		])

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

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	_set_checkpoint(ship_root.global_position + Vector3(0, 0.5, -11), PI)
	Game.player_position = player.global_position
	Game.has_position = true
	Game.save_game()
	Game.notify.emit("Health restored. Game saved.", Color(0.6, 1.0, 0.7))
	Sfx.play("pickup", 0.0, 0.8)

func _on_reach_town() -> void:
	if not Game.flags.has("seen_town"):
		Game.flags["seen_town"] = true
		hud.show_area("MOSSGATE")
		_set_checkpoint(Vector3(0, 4.5, 24), PI)
	if Game.at_stage("touchdown", 1):
		Game.advance_quest("touchdown")
		Game.say("Pip", "Mossgate. Population three hundred and twelve. The trading post is on the east side of the plaza.")

func _talk_dez() -> void:
	if Game.at_stage("signed_for", 0):
		_talk([
			["Dez", "Well, look at that. A courier who actually turned up. What have you got for me?"],
			["Jax", "Parcel for Dr. Ilsa Varn. I need her signature and I'm on my way."],
			["Dez", "Ilsa isn't here. She went out to the Sunken Observatory four days ago to finish her survey. She should've been back two days ago."],
			["Jax", "So who signs for this?"],
			["Dez", "Nobody in this town, flyboy. If you're worried about her, talk to Marshal Reyes at the command post. She's been calling Ilsa on the radio all morning."],
			["Dez", "And if you need gear while you're here, I sell upgrades. Credits only. No IOUs, no favours, no exceptions."],
		], func(): Game.advance_quest("signed_for"))
		return
	_talk([
		["Dez", ["Dez's Trading Post. Upgrades, bolts, medkits. Credits only.", "Krell parts sell well. Bring me some and I'll make you an offer.", "That jacket's seen better days. I can plate it for you."].pick_random()],
		_choice([
			["Show me what you've got.", func(): menus.open("shop")],
			["Just passing through.", func(): pass],
		]),
	])

func _talk_oona() -> void:
	if Game.at_stage("signed_for", 1):
		_talk([
			["Oona", "You're the courier with Ilsa's parcel? Good. Then you're the second person this week who cares where she went."],
			["Jax", "Dez says she's overdue."],
			["Oona", "Her beacon went dark near the Sunken Observatory. That's exactly where Krell Consolidated has been running its excavation machines. They call it surveying. Their robots call it trespassing."],
			["Jax", "Krell. Big mining company, bigger lawyers."],
			["Oona", "That's them. Since their machines reached the ruins they've chased off anyone who gets close. My rangers are stretched thin keeping the town safe."],
			_choice([
				["I'll find her. I need that signature anyway.", func():
					dialogue.replace_remaining([
						["Oona", "Practical. I like that."],
					] + _oona_brief())],
				["What's in it for me?", func():
					dialogue.replace_remaining([
						["Oona", "Two hundred credits from the town fund, and a fuel cell for that ship of yours. I hear it landed... firmly."],
						["Jax", "'Firmly' is doing a lot of work in that sentence. Deal."],
					] + _oona_brief())],
			]),
		])
		return
	if Game.at_stage("liftoff", 0):
		_talk([
			["Oona", "Ilsa told me everything. You took down Krell's Excavator by yourself?"],
			["Jax", "Pip helped. Mostly by shouting 'phaser'."],
			["Oona", "Ha. Two hundred credits, as promised, and a fuel cell from the depot. Krell will think twice before they bother Mossgate again."],
			["Oona", "You're welcome back here any time, Jax. Safe flying."],
			func():
				Game.add_credits(200)
				Game.notify.emit("+200 credits, fuel cell", Color(1.0, 0.85, 0.4)),
		], func(): Game.advance_quest("liftoff"))
		return
	if Game.at_stage("bounty", 1):
		_talk([
			["Oona", "Rustjaw's scrap? Then the supply runners can use the west road again. Here's your bounty, and thank you."],
		], func(): Game.advance_quest("bounty"))
		return
	_talk([["Oona", ["Stay sharp out there, courier.", "If you see Krell machines near town, take them down. That's not a request.", "The bounty board by the plaza always has work."].pick_random()]])

func _oona_brief() -> Array:
	return [
		["Jax", "Where do I start?"],
		["Oona", "Ranger Kito, just outside the north gate. Kito will set you up with something that hits harder than that blaster. Ilsa's camp is up the north trail, past the range."],
		func(): Game.advance_quest("signed_for"),
	]

func _talk_kito() -> void:
	if Game.at_stage("off_the_map", 0):
		_talk([
			["Kito", "So you're Oona's courier. You any good with something quieter than that blaster?"],
			["Jax", "I deliver parcels. I'm adaptable."],
			["Kito", "This is a Thornbow. Bolts hit hard, fly a bit slower, and drop over distance. Krell plating hates them."],
			["Kito", "Three targets downrange. Knock them all down. Press 2 to switch to it."],
			func():
				Game.give_weapon("crossbow")
				Game.bolts = Game.max_bolts
				player.equip("crossbow")
				Game.notify.emit("Got the Thornbow Crossbow  (2)", Color(0.5, 1.0, 0.4)),
		], func(): Game.advance_quest("off_the_map"))
		return
	if Game.at_stage("off_the_map", 1):
		if Game.quests["off_the_map"]["counter"] >= 3:
			_kito_done()
		else:
			_talk([["Kito", "Three targets, courier. Aim a little high on the far ones."]])
		return
	_talk([["Kito", ["The jungle's quiet when Krell isn't stomping through it.", "Bring Ilsa home.", "Low on bolts? Dez sells them, and Krell bots drop them."].pick_random()]])
	if Game.weapons.has("crossbow") and Game.bolts < Game.max_bolts:
		Game.bolts = Game.max_bolts
		Game.stats_changed.emit()
		Game.notify.emit("Kito refilled your bolts.", Color(0.5, 1.0, 0.4))

func _kito_done() -> void:
	_talk([
		["Kito", "Not bad. Keep the Thornbow - you'll need it more than I will."],
		["Kito", "Ilsa's camp is northeast along the trail. One more thing: the observatory crystals ring when something hits them hard. Ilsa always said that place was built to listen."],
		func():
			Game.bolts = Game.max_bolts
			Game.stats_changed.emit(),
	], func(): Game.advance_quest("off_the_map", 2))

func _on_target_hit(index: int) -> void:
	Game.flags["target_%d" % index] = true
	if Game.at_stage("off_the_map", 1):
		Game.add_quest_counter("off_the_map")
		if Game.at_stage("off_the_map", 2):
			pass
	# Counter completion moves the quest to stage 2 automatically; let Kito comment.
	if Game.quest_stage("off_the_map") == 2 and not Game.flags.has("kito_praised"):
		Game.flags["kito_praised"] = true
		Game.say("Kito", "Nice shooting! Ilsa's camp is up the north trail. Take bolts from the crate if you need them.")
		Game.bolts = Game.max_bolts
		Game.stats_changed.emit()

func _on_reach_camp() -> void:
	if Game.at_stage("off_the_map", 2):
		_set_checkpoint(camp_world(Vector3(0, 0.5, 6)), 0.0)
		Game.advance_quest("off_the_map")
		Game.say("Pip", "This is Ilsa's camp. No sign of her - but she left plenty behind. Let's look around.")

func _clue_done(id: String) -> void:
	Game.flags["clue_" + id] = true
	Game.add_quest_counter("off_the_map")
	if Game.at_stage("off_the_map", 4):
		Game.say("Pip", "Everything points to the observatory, southwest of here. Follow the trail.")

func _clue_recorder() -> void:
	_talk([
		["Ilsa", "(Recording) Log thirty-one. Krell's Excavator is drilling straight into the observatory's foundations. If they breach the central chamber, the archive data could be lost for good."],
		["Ilsa", "(Recording) I'm going inside to secure the core. Dez - if a courier arrives with my parcel, keep it safe. It's the key to everything."],
		["Jax", "Key to everything. No pressure."],
	], func(): _clue_done("recorder"))

func _clue_map() -> void:
	_talk([
		["Pip", "A survey map of the observatory. The courtyard gate is wired to three resonance pylons around the ruins. Ilsa circled them in red."],
		["Jax", "And next to them she wrote... 'Bolt. Crystal. Ding.'"],
		["Pip", "Scientific notation."],
	], func(): _clue_done("map"))

func _clue_case() -> void:
	camp["case_node"].visible = true
	_talk([
		["Jax", "A Varn-pattern phaser. Ilsa left this behind?"],
		["Pip", "There's a note: 'For phase-locked shields. Do not point at your feet.' Krell machines use phase shields. Blasters and bolts barely scratch them."],
		func():
			Game.give_weapon("phaser")
			Game.notify.emit("Got the Varn Phaser  (3)  -  hold fire for a continuous beam", Color(0.4, 0.8, 1.0)),
	], func(): _clue_done("case"))

func _on_reach_ruins() -> void:
	if Game.at_stage("off_the_map", 4):
		_set_checkpoint(Vector3(Terrain.RUINS.x + 34, Terrain.height_at(Terrain.RUINS.x + 34, Terrain.RUINS.y) + 0.5, Terrain.RUINS.y), -PI * 0.5)
		hud.show_area("THE SUNKEN OBSERVATORY")
		Game.advance_quest("off_the_map")
		Game.say("Pip", "Three pylons, three crystals, one gate. A crossbow bolt should wake them up.")

func _on_crystal_hit(index: int) -> void:
	Game.flags["pylon_%d" % index] = true
	if Game.at_stage("observatory", 0):
		Game.add_quest_counter("observatory")
		var lit := 0
		for c in crystals:
			if c.lit:
				lit += 1
		if lit >= 3:
			_set_gate(true)
			Sfx.play("complete", 0.0, 0.8)
			Game.say("Pip", "That's all three! The courtyard gate is open. Ilsa's signal is coming from the dome inside.")
		else:
			Game.say("Pip", "Pylon online. %d to go." % (3 - lit))
	elif not Game.quests.has("observatory"):
		Game.say("Pip", "Interesting... that crystal is resonating with something inside the ruins.")

func _on_enter_courtyard() -> void:
	if Game.at_stage("observatory", 1) and boss and not _boss_fight:
		_start_boss()

func _start_boss() -> void:
	_boss_fight = true
	Game.advance_quest("observatory")
	_set_gate(false)
	_set_checkpoint(Vector3(Terrain.RUINS.x + 34, Terrain.height_at(Terrain.RUINS.x + 34, Terrain.RUINS.y) + 0.5, Terrain.RUINS.y), -PI * 0.5)
	hud.show_area("KRELL EXCAVATOR")
	Sfx.set_music("battle")
	boss.activate()
	Game.say("Excavator", "Unauthorised personnel detected. Commencing site clearance.")
	get_tree().create_timer(3.0).timeout.connect(func():
		Game.say("Jax", "I'm just here for a signature!"))

func _on_boss_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Pip", "It's raised a phase shield! Switch to the phaser - press 3!")
		for i in 2:
			var h := Enemy.create("hornet", boss.global_position + Vector3(randf_range(-8, 8), 7, randf_range(-8, 8)))
			h.drop_bolts = true
			add_child(h)
			h.active = true

func _on_boss_defeated() -> void:
	_boss_fight = false
	Sfx.set_music("explore")
	Game.advance_quest("observatory")
	_set_gate(true)
	ruins["dome_door_mesh"].material_override = Build.glow(Color(0.35, 0.95, 1.0), 1.5)
	Game.say("Pip", "Excavator down! Ilsa's life signs are inside the dome - the door's unlocked.")
	Pickup.drop(self, boss.global_position + Vector3.UP * 3.0, "bolts", 6)

func _on_dome_door() -> void:
	_talk([
		["Ilsa", "Whoever you are, your timing is incredible."],
		["Jax", "Jax Vega, Starline Couriers. I have a parcel for Dr. Ilsa Varn. Sign here."],
		["Ilsa", "...You fought a mining machine to deliver a parcel?"],
		["Jax", "I fought a mining machine to get a signature. The parcel was going to arrive either way."],
		["Ilsa", "(Opening it) The star lens. It's real. Look - the observatory is still transmitting. With this I can read where the signal goes."],
		["Ilsa", "Port Halcyon. There's an Archive there older than anything on Verdance. Krell wants it, which is reason enough to get there first."],
		["Jax", "And you need a ride."],
		["Ilsa", "I need a pilot. I can pay. Better than Krell, anyway."],
		_choice([
			["Pack your things. The Kestrel leaves when you're ready.", func():
				dialogue.replace_remaining([["Ilsa", "Then I'll meet you in Mossgate. Oona will want to hear about this."]])],
			["Depends. How much better?", func():
				dialogue.replace_remaining([
					["Ilsa", "Enough to fix the dent in your hull."],
					["Jax", "You haven't even seen my hull."],
					["Ilsa", "Everyone in Mossgate has heard about your hull. I'll meet you in town."],
				])],
		]),
	], func():
		Game.advance_quest("observatory")
		ilsa.visible = true
		ilsa.interact_point.radius = 3.0
		ruins["dome_door_mesh"].visible = false
		Game.say("Pip", "Back to Mossgate. Marshal Reyes owes us a fuel cell."))

func _talk_ilsa() -> void:
	if Game.is_quest_done("liftoff") or Game.at_stage("liftoff", 1):
		_talk([["Ilsa", "My things are aboard the Kestrel. Whenever you're ready, pilot."]])
	else:
		_talk([["Ilsa", "Talk to Oona first. Then let's get off this planet before Krell sends another machine."]])

func _talk_bo() -> void:
	if not Game.quests.has("glowfruit"):
		if not Game.is_quest_done("signed_for"):
			_talk([["Bo", "Fresh glowfruit! Well... yesterday's glowfruit. Come back later, friend."]])
			return
		_talk([
			["Bo", "Glowfruit's ripe in the east grove, but Krell's scrappers keep chasing my pickers off."],
			["Bo", "Bring me six and I'll make it worth your while. The grove is out the east gate."],
			_choice([
				["Six glowfruit. Consider it delivered.", func(): Game.start_quest("glowfruit")],
				["Maybe later.", func(): pass],
			]),
		])
		return
	if Game.at_stage("glowfruit", 1):
		_talk([
			["Bo", "Look at the glow on these! You're a lifesaver, courier. Here, take this - and one for the road."],
			func(): Game.heal(Game.max_health),
		], func(): Game.advance_quest("glowfruit"))
		return
	if Game.at_stage("glowfruit", 0):
		_talk([["Bo", "Six glowfruit from the east grove. They glow - you can't miss them."]])
		return
	_talk([["Bo", "Best fruit on Verdance, thanks to you."]])

func _on_glowfruit(_p: Pickup) -> void:
	if not Game.quests.has("glowfruit"):
		Game.start_quest("glowfruit")
	if Game.at_stage("glowfruit", 0):
		Game.add_quest_counter("glowfruit")

func _on_reach_grove() -> void:
	if not Game.flags.has("seen_grove"):
		Game.flags["seen_grove"] = true
		hud.show_area("THE EAST GROVE")

func _on_bounty_board() -> void:
	if not Game.quests.has("bounty"):
		_talk([
			["Pip", "BOUNTY: 'Rustjaw', a rogue Krell Bruiser. Raids supply runners in the western gully. Reward: 150 credits. Report to Marshal Reyes."],
			_choice([
				["Take the bounty.", func(): Game.start_quest("bounty")],
				["Leave it.", func(): pass],
			]),
		])
	else:
		_talk([["Pip", "The other notices are about a missing hat and a very angry review of Bo's fruit."]])

func _on_reach_gully() -> void:
	if not Game.flags.has("seen_gully"):
		Game.flags["seen_gully"] = true
		hud.show_area("THE WESTERN GULLY")
		if rustjaw:
			Game.say("Pip", "That's Rustjaw. Watch for the ground slam - jump or dodge when it raises its arms.")

func _on_rustjaw_defeated(_e: Enemy) -> void:
	Game.flags["rustjaw_dead"] = true
	rustjaw = null
	if not Game.quests.has("bounty"):
		Game.start_quest("bounty")
	if Game.at_stage("bounty", 0):
		Game.advance_quest("bounty")
	Game.say("Pip", "Rustjaw is scrap. Marshal Reyes will want to hear about this.")

func _on_datapad(p: Pickup) -> void:
	var pad: Array = QuestData.DATAPADS[p.uid]
	if not Game.quests.has("datapads"):
		Game.start_quest("datapads")
	Game.notify.emit("Datapad: %s  -  %s" % [pad[0], pad[1]], Color(0.5, 0.95, 1.0))
	Game.add_quest_counter("datapads")
	Game.add_xp(15)

# ================================================================== death
func _on_player_died() -> void:
	if player.dead:
		Sfx.play("hurt", 0.0, 0.6)
		player.controls_enabled = false
		await hud.fade_to(1.0, 1.0).finished
	else:
		await hud.fade_to(1.0, 0.3).finished
	if _boss_fight and boss:
		_boss_fight = false
		Sfx.set_music("explore")
		boss.queue_free()
		boss = Boss.new()
		boss.arena_center = Vector3(Terrain.RUINS.x + 2, 0.3, Terrain.RUINS.y)
		add_child(boss)
		boss.global_position = boss.arena_center + Vector3(-4, 0, 0)
		boss.defeated.connect(_on_boss_defeated)
		boss.phase_changed.connect(_on_boss_phase)
		markers["boss"] = boss
		Game.quests["observatory"]["stage"] = 1
		Game.quest_updated.emit("observatory")
		_set_gate(true)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0:
			p.global_position = p.home
			p.active = false
	var was_dead := player.dead
	player.respawn(checkpoint, checkpoint_yaw)
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	if was_dead:
		Game.say("Jax", ["Still in one piece. Mostly.", "Okay. New plan.", "That was a warm-up."].pick_random())

# ================================================================== launch
func _launch() -> void:
	_launching = true
	player.controls_enabled = false
	Game.flags["launched"] = true
	if not Game.is_quest_done("liftoff"):
		Game.advance_quest("liftoff")
	Game.location = "space"
	Game.flags["flight_leg"] = "verdance"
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
	cam.global_position = sp + Vector3(20, 5, -16)
	cam.look_at(sp + Vector3(0, 3, 0))
	cam.current = true
	cam.far = 900.0
	hud.fade_to(0.0, 1.0)
	Sfx.play("engine", 0.0)
	var dust := CPUParticles3D.new()
	dust.amount = 60
	dust.lifetime = 1.5
	dust.direction = Vector3(1, 0.2, 0)
	dust.spread = 180.0
	dust.flatness = 0.9
	dust.initial_velocity_min = 6.0
	dust.initial_velocity_max = 12.0
	var dm := SphereMesh.new()
	dm.radius = 0.5
	dm.height = 1.0
	dust.mesh = dm
	dust.material_override = Build.mat(Color(0.6, 0.55, 0.45, 0.5), 1.0)
	add_child(dust)
	dust.global_position = sp + Vector3(0, 0.3, 0)
	var t := create_tween()
	t.tween_property(ship_root, "position:y", sp.y + 9.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(ship_root, "rotation_degrees:x", -8.0, 2.5)
	t.parallel().tween_callback(Structures.ship_landed.bind(ship_root, false)).set_delay(1.3)
	t.tween_callback(func(): dust.emitting = false)
	t.tween_property(ship_root, "position", sp + Vector3(0, 140, 300), 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(ship_root, "rotation_degrees:x", -25.0, 1.0)
	var follow := func(_v: float):
		cam.look_at(ship_root.global_position + Vector3(0, 2, 0))
	t.parallel().tween_method(follow, 0.0, 1.0, 3.0)
	await t.finished
	await hud.fade_to(1.0, 0.6).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/flight.tscn")
