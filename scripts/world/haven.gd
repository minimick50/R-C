extends Node3D
## Haven Falls, Verdance: Episode 10's hub and missions, and the end of the series. Jax comes home to the
## river town where he grew up and finds it under receivership: the Krell Board is finished, but its
## bankruptcy machine, the Receiver, is still running and has declared the whole planet collateral.
## His sister Rina, who built Pip, fits Pip with the Uplink. Three lien towers power the field across the
## Ridge gap; hacked, they drop it. Past the Ridge, the Board's Repossession Yard holds the valley's
## seized goods behind seizure locks, and the Receiver stands on the Old Launch Field. After the fight
## the valley throws a homecoming party, and the series ends.
## Two side jobs: Rina's lost parcels, and Korr's bounty on the Bailiff.

const QuestData := preload("res://scripts/quests.gd")

var player: Player
var pip: Pip
var hud: HUD
var dialogue: DialogueUI
var menus: GameMenus
var sun: DirectionalLight3D
var env: Environment

var ship_root: Node3D
var npcs := {}
var markers := {}
var doors := {}
var triggers: Array = []      # [centre, radius, callable]
var towers: Array[LienTower] = []
var yard_tower: LienTower
var locks: Array[ShieldGenerator] = []
var parcels: Array[Node3D] = []
var gate: Dictionary
var arena_seal: StaticBody3D
var receiver: Receiver
var lanterns: Array = []
var verdict: Node3D
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _area := ""
var _yard_alive: Array = []
var _reinforcements: Array = []
var _t := 0.0
var _seen := {}
var _credits: CanvasLayer
var _credits_scroll: Control
var _credits_skip := false

func _ready() -> void:
	Game.in_menu = false
	Game.location = "haven"
	Game.markers = markers
	Terrain.height_override = Homeland.height_at
	Terrain.water_level = Homeland.WATER_H
	get_tree().paused = false
	if not Game.quests.has("homecoming"):
		Game.start_quest("homecoming", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_water()
	_build_foliage()
	_build_landing()
	_build_haven()
	_build_river()
	Skimming.add_to(self)
	_build_towers()
	_build_gate()
	_build_yard()
	_build_field()
	_build_bluff()
	_build_parcels()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Haven built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("haven")
	if Game.flags.has("party"):
		Sfx.set_music("home")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("haven_intro"):
		_intro()
	else:
		hud.show_area("HAVEN FALLS")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.48, 0.78)
	sky_mat.sky_horizon_color = Color(0.72, 0.85, 0.82)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.12, 0.2, 0.14)
	sky_mat.ground_horizon_color = Color(0.62, 0.76, 0.7)
	sky_mat.sun_angle_max = 25.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.64, 0.8, 0.76)
	env.fog_density = 0.003
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.4
	add_child(sun)
	# Verdance's ringed gas giant, the same one Jax grew up under
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 140.0
	pm.height = 280.0
	planet.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/planet.gdshader")
	mat.set_shader_parameter("light_dir", Vector3(-0.5, 0.1, 0.85))
	planet.material_override = mat
	planet.position = Vector3(-420, 320, -560)
	planet.rotation_degrees = Vector3(18, 0, -20)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(planet)
	var ring := Build.torus(planet, 175.0, 230.0, Build.glow(Color(0.95, 0.85, 0.7, 0.35), 0.6))
	ring.scale = Vector3(1, 0.02, 1)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _set_evening() -> void:
	## The homecoming party: a warm low sun and the lanterns lit.
	sun.light_color = Color(1.0, 0.7, 0.45)
	sun.light_energy = 0.9
	sun.rotation_degrees = Vector3(-16, 60, 0)
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color(0.25, 0.3, 0.55)
	sm.sky_horizon_color = Color(1.0, 0.65, 0.42)
	sm.ground_horizon_color = Color(0.8, 0.55, 0.42)
	env.fog_light_color = Color(0.9, 0.62, 0.48)
	env.ambient_light_energy = 0.7
	for l in lanterns:
		(l as MeshInstance3D).visible = true

func _build_terrain() -> void:
	var res := Homeland.RES
	var half := Homeland.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Homeland.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Homeland.ground_color(x, z, h, Homeland.path_distance(Vector2(x, z)))
			var steep := 1.0 - smoothstep(0.5, 0.78, normals[i].y)
			if steep > 0.0:
				var rock := Color(0.44, 0.42, 0.37).darkened(0.08 * (0.5 + 0.5 * sin(h * 1.1)))
				colors[i] = colors[i].lerp(rock, steep)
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
	Surf.ground(mat, "haven")
	GroundCover.add_to(self, "haven", HavenTown.bare)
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
		var s := Vector3(400, 160, 2) if side < 2 else Vector3(2, 160, 400)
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
	water.position.y = Homeland.WATER_H
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _ok_for_plant(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	if absf(x) > 186.0 or absf(z) > 186.0:
		return false
	var p := Vector2(x, z)
	if Quarter.covers("haven", p, zone_margin) or Homeland.in_zone(p, zone_margin) or Homeland.path_distance(p) < path_margin:
		return false
	if Homeland.river_factor(x, z) > 0.0:
		return false
	if absf(x - Homeland.GATE_X) < 10.0 and absf(z - Homeland.ridge_z(x)) < 18.0:
		return false
	for t in Homeland.TOWERS:
		if p.distance_to(t) < zone_margin + 8.0:
			return false
	for pc in Homeland.PARCELS:
		if p.distance_to(pc) < 4.0:
			return false
	return Homeland.height_at(x, z) > Homeland.WATER_H + 0.4

func _build_foliage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1011
	var mat := Foliage.make_material(0.0, 0.1)
	var mat_glow := Foliage.make_material(1.6, 0.15)
	var colliders := StaticBody3D.new()
	add_child(colliders)
	var placed := {"canopy": [], "palm": [], "fern": [], "bush": [], "rock": []}
	var counts := {"canopy": 300, "palm": 200, "fern": 900, "bush": 500, "rock": 140}
	var margins := {"canopy": [7.0, 8.0], "palm": [4.0, 4.5], "fern": [1.0, 2.6], "bush": [2.0, 3.0], "rock": [2.0, 3.0]}
	var tints := {"canopy": [], "palm": [], "fern": [], "bush": [], "rock": []}
	for kind in counts:
		for i in counts[kind]:
			var x := rng.randf_range(-188, 188)
			var z := rng.randf_range(-188, 188)
			if not _ok_for_plant(x, z, margins[kind][0], margins[kind][1]):
				continue
			var h := Homeland.height_at(x, z)
			if kind != "rock" and h > 24.0:
				continue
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
	var grass_mesh := Foliage.grass_tuft()
	var flower_meshes := [Foliage.glow_flower(Color(1.0, 0.45, 0.75)), Foliage.glow_flower(Color(0.45, 0.8, 1.0)), Foliage.glow_flower(Color(1.0, 0.7, 0.25))]
	var chunk := 50.0
	var cx := -200.0
	while cx < 200.0:
		var cz := -200.0
		while cz < 200.0:
			var grass := []
			var flowers := [[], [], []]
			for i in 200:
				var x := cx + rng.randf() * chunk
				var z := cz + rng.randf() * chunk
				if absf(x) > 186 or absf(z) > 186 or Homeland.path_distance(Vector2(x, z)) < 1.8 or Homeland.river_factor(x, z) > 0.0:
					continue
				var h := Homeland.height_at(x, z)
				if h < Homeland.WATER_H + 0.3 or h > 22.0:
					continue
				var gp := Vector2(x, z)
				if gp.distance_to(Homeland.HAVEN) < 14.0 or gp.distance_to(Homeland.YARD) < 26.0 or gp.distance_to(Homeland.LAUNCH) < Homeland.ARENA_R + 1.0 or gp.distance_to(Homeland.LANDING) < 9.0:
					continue
				var tr := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), Vector3(x, h - 0.05, z))
				if i % 9 == 0 and not Homeland.in_zone(gp, -6.0):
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

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

func _hp(x: float, z: float, lift := 0.0) -> Vector3:
	return Homeland.point(x, z, lift)

func _hv(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Homeland.point(Homeland.HAVEN.x + dx, Homeland.HAVEN.y + dz, lift)

# ================================================================== places
func _build_landing() -> void:
	var lp := _hp(Homeland.LANDING.x, Homeland.LANDING.y)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	# A Board notice nailed to a post by the landing meadow
	var post := _hp(Homeland.LANDING.x + 10.0, Homeland.LANDING.y - 14.0)
	Build.cyl(self, 0.12, 2.6, Structures.m_wood_dark(), post + Vector3(0, 1.3, 0))
	Build.box(self, Vector3(1.6, 1.1, 0.08), Homeland.m_krell(), post + Vector3(0, 2.3, 0.1))
	Build.label(self, "NOTICE OF RECEIVERSHIP", post + Vector3(0, 3.3, 0), Color(1.0, 0.8, 0.3), 40)

func _build_haven() -> void:
	var c := _hv(0, 0)
	doors["depot"] = Homeland.depot(self, _hp(Homeland.DEPOT.x, Homeland.DEPOT.y, -0.1), _face_centre(Homeland.DEPOT))
	var houses := [
		["home_a", Vector2(-20, -12), Vector3(8, 4.5, 6), Color(0.55, 0.3, 0.25)],
		["home_b", Vector2(14, -18), Vector3(7, 4.0, 6), Color(0.3, 0.45, 0.55)],
		["home_c", Vector2(-14, 20), Vector3(7, 4.5, 6), Color(0.35, 0.5, 0.3)],
		["home_d", Vector2(2, 22), Vector3(6, 4.0, 6), Color(0.6, 0.45, 0.25)],
		["store", Vector2(-24, 4), Vector3(8, 4.5, 7), Color(0.55, 0.25, 0.35)],
	]
	for h in houses:
		var off: Vector2 = h[1]
		var p := Homeland.HAVEN + off
		doors[h[0]] = Homeland.house(self, _hp(p.x, p.y, -0.1), _face_centre(p), h[2], h[3], "HAVEN GENERAL STORE" if h[0] == "store" else "")
	# The square: a stone well, benches, lamp posts and festival lantern strings (lit for the party)
	var well := StaticBody3D.new()
	add_child(well)
	well.global_position = c
	Build.cyl(well, 1.6, 1.0, Structures.m_stone(), Vector3(0, 0.5, 0), Vector3.ZERO, 1.5, 14)
	Build.cyl(well, 1.3, 0.1, Build.mat(Color(0.2, 0.35, 0.45), 0.1, 0.3), Vector3(0, 0.95, 0), Vector3.ZERO, -1.0, 14)
	for side in [-1, 1]:
		Build.box(well, Vector3(0.2, 2.4, 0.2), Structures.m_wood_dark(), Vector3(1.3 * side, 2.0, 0))
	Build.prism(well, Vector3(3.2, 1.0, 2.2), Build.mat(Color(0.55, 0.3, 0.25), 0.7), Vector3(0, 3.6, 0))
	Build.collider_cyl(well, 1.6, 1.2, Vector3(0, 0.6, 0))
	Build.label(self, "HAVEN FALLS", c + Vector3(0, 6.0, 0), Color(1.0, 0.85, 0.55), 72)
	_marker("haven", c + Vector3.UP)
	_marker("haven_square", c + Vector3(0, 1.0, 4.0))
	var posts := []
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		var pp := Vector2(Homeland.HAVEN.x + cos(a) * 9.0, Homeland.HAVEN.y + sin(a) * 9.0)
		var base := _hp(pp.x, pp.y)
		Models.place(self, "props/lamp_street", base, 0.0, 1.08)
		posts.append(base + Vector3(0, 3.5, 0))
	for k in 6:
		var strung := Homeland.lantern_string(self, posts[k], posts[(k + 1) % 6], 5)
		for l in strung:
			(l as MeshInstance3D).visible = false
			lanterns.append(l)
	for k in 3:
		var a2 := k * TAU / 3.0 + 1.0
		var bp := _hv(cos(a2) * 5.0, sin(a2) * 5.0)
		Props.bench(self, bp, rad_to_deg(PI * 0.5 - a2))
	HavenTown.dress(self)

func _face_centre(p: Vector2) -> float:
	var d := Homeland.HAVEN - p
	return atan2(d.x, d.y)

func _build_river() -> void:
	# Two bridges: the old stone bridge on the north road, and a plank bridge east to the far tower
	Structures.bridge(self, Vector2(Homeland.BRIDGE_X, 58.0), Vector2(Homeland.BRIDGE_X, 30.0))
	Structures.bridge(self, Vector2(15, 70), Vector2(15, 42))
	_marker("bridge", _hp(Homeland.BRIDGE_X, 60.0, 1.0))
	# The falls at the head of the valley
	var top_x := Homeland.FALLS.x - 8.0
	var rz := Homeland.river_z(Homeland.FALLS.x)
	var top := Vector3(top_x, Homeland.height_at(top_x - 4.0, rz) - 0.5, rz)
	Homeland.falls(self, top, Homeland.WATER_H, 14.0)
	Build.label(self, "THE FALLS", Vector3(top.x + 10.0, top.y + 4.0, top.z), Color(0.8, 0.95, 1.0), 64)
	# Mossgate militia's barricade at the south end of the stone bridge
	for k in 3:
		Tidelands.crate(self, _hp(Homeland.BRIDGE_X - 4.0 + k * 3.5, 64.0), k * 25.0)

func _build_towers() -> void:
	for i in 3:
		var c: Vector2 = Homeland.TOWERS[i]
		var t := LienTower.new()
		add_child(t)
		t.global_position = _hp(c.x, c.y, -0.2)
		var idx := i
		t.hacked.connect(func(_t): _on_tower_hacked(idx))
		towers.append(t)
	_marker("lien_tower", towers[0].hack_point() + Vector3.UP * 2.0)
	var yp := Homeland.YARD + Vector2(-22, 14)
	yard_tower = LienTower.new()
	add_child(yard_tower)
	yard_tower.global_position = _hp(yp.x, yp.y, -0.2)
	yard_tower.hacked.connect(func(_t): _on_yard_tower_hacked())

func _build_gate() -> void:
	var gp := Homeland.gate_point()
	gate = Homeland.lien_gate(self, gp, 0.0, 13.0)
	_marker("lien_gate", gp + Vector3(0, 1.0, -6.0))

func _set_gate(open: bool) -> void:
	var field: MeshInstance3D = gate["field"]
	var body: StaticBody3D = gate["body"]
	field.visible = not open
	body.collision_layer = 0 if open else 1

func _yd(dx: float, dz: float, lift := 0.0) -> Vector3:
	return _hp(Homeland.YARD.x + dx, Homeland.YARD.y + dz, lift)

func _build_yard() -> void:
	Foundry.pad(self, _yd(4, -6), 8.0)
	Foundry.dropship(self, _yd(4, -6, 0.3), deg_to_rad(30.0), 1.4)
	Build.label(self, "KRELL BOARD  -  REPOSSESSION YARD 1", _yd(4, -6, 13.0), Color(1.0, 0.8, 0.3), 64)
	Twilight.prefab(self, _yd(-16, -14), deg_to_rad(15.0), Vector3(9, 5, 6), "SEIZED ASSETS")
	Twilight.prefab(self, _yd(18, 14), deg_to_rad(-20.0), Vector3(7, 4, 5), "")
	# Haven's seized things, fenced in under seizure locks
	var rng := RandomNumberGenerator.new()
	rng.seed = 1014
	for i in 3:
		var c: Vector2 = Homeland.LOCKS[i]
		var base := _hp(c.x, c.y)
		for k in 4:
			var a := k * TAU / 4.0 + 0.4
			Build.cyl(self, 0.1, 2.0, Homeland.m_steel(), base + Vector3(cos(a) * 4.5, 1.0, sin(a) * 4.5))
		match i:
			0:
				Structures.stand(self, "dress/hover_truck", base + Vector3(0, 0, -1.6), Vector3(3.2, 2.6, 4.6), 1.65, {"paint_body": Color(0.3, 0.55, 0.25)}, 15.0)
				Models.place(self, "dress/hay_bale", base + Vector3(2.6, 0, -3.2), 30.0, 0.9)
				Build.label(self, "ITEM: HARVESTER (HAVEN CO-OP)", base + Vector3(0, 4.2, -1.6), Color(1.0, 0.85, 0.5), 36)
			1:
				Structures.stand(self, "dress/rowboat", base + Vector3(0, 0.35, -1.6), Vector3(2.2, 1.2, 5.0), 1.5, {}, 0.0)
				for t in [-1.3, 1.3]:
					Build.box(self, Vector3(2.6, 0.4, 0.3), Structures.m_wood_dark(), base + Vector3(0, 0.2, -1.6 + t))
				Build.label(self, "ITEM: RIVER BOAT 'MAYBE'", base + Vector3(0, 3.0, -1.6), Color(1.0, 0.85, 0.5), 36)
			2:
				Structures.stand(self, "dress/generator", base + Vector3(0, 0, -1.6), Vector3(3.2, 2.4, 2.2), 2.0, {}, 0.0)
				Models.place(self, "dress/cable_reel", base + Vector3(2.8, 0, -2.6), 40.0, 1.0)
				Build.label(self, "ITEM: GENERATOR (MOSSGATE)", base + Vector3(0, 3.8, -1.6), Color(1.0, 0.85, 0.5), 36)
		var g := ShieldGenerator.new()
		g.label_text = "SEIZURE LOCK"
		g.max_hp = 300.0
		g.hp = 300.0
		add_child(g)
		g.global_position = base + Vector3(0, 0, 2.2)
		var idx := i
		g.destroyed.connect(func(_g): _on_lock_down(idx))
		locks.append(g)
	for i in 8:
		var a2 := rng.randf() * TAU
		var r := rng.randf_range(10.0, 24.0)
		var cp := Homeland.YARD + Vector2(cos(a2), sin(a2)) * r
		var near := false
		for lc in Homeland.LOCKS:
			if cp.distance_to(lc) < 7.0:
				near = true
		if near or cp.distance_to(Homeland.YARD + Vector2(4, -6)) < 10.0 or Homeland.path_distance(cp) < 3.0:
			continue
		Tidelands.crate(self, _hp(cp.x, cp.y), rng.randf() * 90.0)
	for side in [-1, 1]:
		Glacier.floodlight(self, _yd(side * 20.0, 18.0), PI)
	# Everything else they have carried off from the valley, tagged and stacked, and a fence to say so
	for g in [["krell/yard_wall", -26.0, -4.0, 84.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/yard_wall", -26.4, 2.6, 92.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/yard_wall", 27.0, -8.0, -86.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/yard_wall", 27.4, -14.6, -92.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/tower", 25.0, 2.6, 250.0, 0.62, Vector3(4.0, 9.6, 4.0)],
		["props/prop_container", -2.6, 24.4, 80.0, 1.0, Vector3(2.4, 2.2, 5.0)], ["props/prop_container", 2.4, 27.6, 100.0, 1.0, Vector3(2.4, 2.2, 5.0)], ["dress/cart", 11.8, 21.0, 60.0, 1.15, Vector3(1.8, 1.3, 3.0)], ["dress/parcel_heap", 8.4, 17.4, 0.0, 0.8, Vector3(2.6, 1.6, 2.6)], ["parcel_stack", -8.4, -20.6, 20.0, 0.7, Vector3(1.9, 1.9, 1.3)], ["props/prop_bench", 5.6, 20.4, 200.0, 1.0, Vector3(1.9, 0.9, 0.8)], ["post_box", 6.4, 14.6, 160.0, 1.0, Vector3(0.9, 1.8, 0.9)], ["dress/well", 13.6, 17.8, 0.0, 0.9, Vector3(1.7, 1.9, 1.7)]]:
		var at := Homeland.YARD + Vector2(g[1], g[2])
		var taken := at.distance_to(Homeland.YARD + Vector2(4, -6)) < 11.0 or Homeland.path_distance(at) < 2.6
		for lc in Homeland.LOCKS:
			taken = taken or at.distance_to(lc) < 6.4
		if not taken:
			Structures.stand(self, g[0], _hp(at.x, at.y) - Vector3(0, 0.06, 0), g[5], g[4], {}, g[3])
	_marker("seizure_lock", locks[0].global_position + Vector3.UP * 4.0)
	_marker("repo_yard", _yd(4, -6, 2.0))
	_marker("yard", _yd(0, 0, 1.0))

func _fc(lift := 0.0) -> Vector3:
	return _hp(Homeland.LAUNCH.x, Homeland.LAUNCH.y, lift)

func _entry_angle() -> float:
	var d := Vector2(-60, -92) - Homeland.LAUNCH
	return atan2(d.x, d.y)

func _build_field() -> void:
	var c := _fc()
	StarFloor.arena(self, c, Homeland.ARENA_R, Build.mat(Color(0.66, 0.63, 0.55), 0.85, 0.0, 0.0, "slabs"), Build.mat(Color(0.2, 0.26, 0.27), 0.7, 0.05, 0.0, "slabs"), Build.mat(Color(0.93, 0.56, 0.2), 0.6, 0.0, 0.0, "paint"), Color(0.55, 0.9, 1.0), {"motif": "launch", "inner": 3.2, "bands": 2.7, "salt": 4})
	# The colony ship Verdance One, landed here two hundred years ago and never moved again
	var hulk := Node3D.new()
	add_child(hulk)
	hulk.global_position = _hp(Homeland.LAUNCH.x - 30.0, Homeland.LAUNCH.y - 30.0, 2.0)
	hulk.rotation.y = deg_to_rad(40.0)
	var hb := StaticBody3D.new()
	hulk.add_child(hb)
	Models.place(hulk, "outlands/verdance_one", Vector3.ZERO, 0.0, 1.0, {"plates_steel": Color(0.74, 0.72, 0.66), "paint_red": Color(0.9, 0.45, 0.2)})
	Build.collider_box(hb, Vector3(9.0, 9.0, 32.0), Vector3(0, 2.0, 0))
	Build.label(hulk, "VERDANCE ONE", Vector3(0, 13.6, 0), Color(0.9, 0.95, 1.0), 80)
	# The founders' stone, inside the field by the entrance
	var stone_at := c + Vector3(sin(_entry_angle()) * (Homeland.ARENA_R - 6.0), 0, cos(_entry_angle()) * (Homeland.ARENA_R - 6.0)) + Vector3(8.0, 0, 0)
	stone_at.y = Homeland.height_at(stone_at.x, stone_at.z)
	Build.solid_box(self, Vector3(2.0, 2.6, 0.8), Structures.m_stone(), stone_at + Vector3(0, 1.3, 0))
	Build.label(self, "HERE WE LANDED. HERE WE STAYED.", stone_at + Vector3(0, 3.2, 0), Color(1.0, 0.9, 0.7), 36)
	# The gap is sealed with hardlight while the Receiver fights
	var entry := _entry_angle()
	HavenTown.field(self, c, entry)
	var r := Homeland.ARENA_R + 3.0
	arena_seal = StaticBody3D.new()
	add_child(arena_seal)
	var gp := c + Vector3(sin(entry) * r, 0, cos(entry) * r)
	gp.y = Homeland.height_at(gp.x, gp.z)
	arena_seal.global_position = gp
	arena_seal.rotation.y = entry + PI * 0.5
	var sm := Build.box(arena_seal, Vector3(16.0, 8.0, 0.3), Build.glow(Color(1.0, 0.45, 0.2, 0.4), 1.6), Vector3(0, 4.0, 0))
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(arena_seal, Vector3(16.0, 10.0, 1.0), Vector3(0, 5.0, 0))
	_set_seal(false)
	_marker("launch_field", c + Vector3(sin(entry) * (Homeland.ARENA_R - 3.0), 1.0, cos(entry) * (Homeland.ARENA_R - 3.0)))

func _set_seal(on: bool) -> void:
	arena_seal.visible = on
	arena_seal.collision_layer = 1 if on else 0

func _build_bluff() -> void:
	var b := _hp(Homeland.BLUFF.x, Homeland.BLUFF.y)
	Twilight.prefab(self, b + Vector3(-4, 0, -6), deg_to_rad(10.0), Vector3(6, 4, 5), "BAILIFF'S OFFICE")
	Tidelands.crate(self, b + Vector3(5, 0, 2), 20.0)

func _build_parcels() -> void:
	for i in 5:
		var c: Vector2 = Homeland.PARCELS[i]
		var root := Homeland.parcel(self, _hp(c.x, c.y, -0.05))
		parcels.append(root)
		var idx := i
		Interactable.create(self, root.global_position + Vector3.UP * 0.6, "Pick up the lost parcel", func(): _take_parcel(idx), 2.6, func():
			return Game.at_stage("lost_parcels", 0) and not Game.flags.has("parcel_%d" % idx))
	_marker("parcel", parcels[0].global_position + Vector3.UP * 2.5)

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _rina_style() -> Dictionary:
	return {"hero": true, "skin": Color(0.24, 0.52, 0.78), "fin": Color(0.14, 0.3, 0.6), "top": Color(0.93, 0.48, 0.16), "top2": Color(0.3, 0.26, 0.22),
		"pants": Color(0.3, 0.26, 0.22), "crest": "long", "lashes": true, "backpack": true, "pack": Color(0.55, 0.38, 0.22), "scale": 0.94}

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = doors[key]
	var c := _hv(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.3
	p.y = Homeland.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _build_npcs() -> void:
	var at := _door_npc("depot", 2.6)
	npcs["rina"] = NPC.create(self, "rina", "Rina Vega", "Vega Courier Co.", at[0], at[1], _rina_style(), _talk_rina)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", ship_root.global_position + Vector3(4, 0, -6), 180.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Ex-Krell", _yd(-14.0, 18.0), 200.0, _korr_style(), _talk_korr)
	npcs["oona"] = NPC.create(self, "oona", "Oona Reyes", "Marshal of Mossgate", _hp(Homeland.BRIDGE_X + 3.0, 66.0), 0.0,
		_style(Color(0.45, 0.3, 0.22), Color(0.08, 0.06, 0.05), "bun", Color(0.3, 0.42, 0.3), Color(0.18, 0.28, 0.2), Color(0.25, 0.25, 0.2), {"scale": 1.04}), _talk_oona)
	npcs["dez"] = NPC.create(self, "dez", "Dez", "Quartermaster", _hv(-30, 40), 0.0,
		_style(Color(0.9, 0.72, 0.6), Color(0.75, 0.3, 0.2), "bun", Color(0.55, 0.35, 0.6), Color(0.3, 0.2, 0.35), Color(0.3, 0.3, 0.32), {"hat": "goggles"}), func(): _talk([["Dez", ["Mossgate closed the shop for the night. First time in eleven years. Worth it.", "I brought fireworks. Don't tell Oona.", "You still owe me for that blaster, Vega. Kidding. Mostly."].pick_random()]]))
	npcs["kito"] = NPC.create(self, "kito", "Kito", "Ranger", _hv(-32, 42), 0.0,
		_style(Color(0.65, 0.48, 0.35), Color(0.1, 0.08, 0.06), "short", Color(0.4, 0.45, 0.25), Color(0.3, 0.32, 0.18), Color(0.3, 0.27, 0.2), {"hat": "ranger"}), func(): _talk([["Kito", ["Ten planets, Vega? I've been to two. Mossgate and here.", "Your aim's better. Somebody's been practising.", "Next time you go out there, take me. I'll carry the bolts."].pick_random()]]))
	npcs["dez"].visible = false
	npcs["kito"].visible = false
	for id in ["rina", "ilsa", "korr", "oona"]:
		markers["npc_" + id] = npcs[id]
	npcs["rina"].marker_check = func():
		if Game.at_stage("homecoming", 1): return "!"
		if Game.is_quest_done("homecoming") and not Game.quests.has("lost_parcels"): return "!"
		if Game.at_stage("lost_parcels", 1): return "?"
		if Game.at_stage("final_notice", 3): return "!"
		if Game.flags.has("series_complete") and not Game.quests.has("return_to_sender"): return "!"
		return ""
	npcs["korr"].marker_check = func():
		if Game.at_stage("repossession", 2): return "!"
		if Game.is_quest_done("repossession") and not Game.quests.has("bailiff"): return "!"
		if Game.at_stage("bailiff", 1): return "?"
		return ""
	var folk := [
		["Old Tam", Color(0.6, 0.45, 0.35), -6.0, 6.0, "Jax Vega! Last time I saw you, you stole my canoe. ...You brought it back. Eventually. Welcome home."],
		["Marta", Color(0.85, 0.65, 0.5), 7.0, -4.0, "They put a sticker on my goat. A Board sticker. It says 'Asset 4471'. The goat ate it, but still."],
		["Pell the Younger", Color(0.5, 0.36, 0.26), 4.0, 7.0, "Is it true you've been past the Veil? What's it like? Is it purple? I bet it's purple."],
		["Nana Vega", Color(0.72, 0.54, 0.42), -5.0, -6.0, "Look at you. Taller. Louder. Your sister fixed my oven and complained about you the whole time. That means she missed you."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[4]
		var npc := NPC.create(self, nm.to_lower().replace(" ", "_"), nm, "Haven", _hv(f[2], f[3]), randf() * 360.0,
			_style(f[1], Color(0.3, 0.25, 0.2) if nm != "Nana Vega" else Color(0.85, 0.85, 0.85), "short" if nm != "Marta" else "long", Color(0.55, 0.5, 0.35), Color(0.4, 0.35, 0.25), Color(0.3, 0.28, 0.24)), func():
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
		"haven":
			var at := _door_npc("depot", -2.8)
			_move_npc("ilsa", at[0], at[1])
		"party":
			_move_npc("ilsa", _hv(3.0, -3.5), 200.0)
		_:
			_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)

func _korr_at(where: String) -> void:
	match where:
		"yard":
			_move_npc("korr", _yd(-14.0, 18.0), 200.0)
		"party":
			_move_npc("korr", _hv(-4.0, -3.0), 150.0)
		_:
			_move_npc("korr", _yd(-14.0, 18.0), 200.0)

func _party_positions() -> void:
	_ilsa_at("party")
	_korr_at("party")
	_move_npc("oona", _hv(5.5, 2.0), 250.0)
	_move_npc("dez", _hv(-6.0, 3.0), 120.0)
	_move_npc("kito", _hv(-4.5, 5.0), 140.0)
	npcs["dez"].visible = true
	npcs["kito"].visible = true
	npcs["korr"].visible = true
	var at := _hv(0.0, 5.5)
	_move_npc("rina", at, 180.0)
	if verdict == null:
		verdict = Tidelands.frigate(self, _hp(-110.0, 96.0, 6.0), deg_to_rad(40.0), 0.42)
		Build.label(verdict, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		# Repo crews round the lien towers
		["scrapper", Vector2(-132, 30)], ["scrapper", Vector2(-144, 18)], ["trooper", Vector2(-130, 16)],
		["scrapper", Vector2(-2, 64)], ["hornet", Vector2(-12, 74)],
		["trooper", Vector2(72, 28)], ["bulwark", Vector2(84, 40)], ["hornet", Vector2(76, 46)],
		# Holding the north end of the stone bridge
		["trooper", Vector2(-56, 24)], ["scrapper", Vector2(-64, 22)],
		# North of the Ridge
		["bulwark", Vector2(-22, -36)], ["trooper", Vector2(-14, -40)],
		["duskhound", Vector2(-40, -62)], ["duskhound", Vector2(-46, -66)], ["aegis", Vector2(14, -48)],
	]
	for s in packs:
		var off: Vector2 = s[1]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var e := Enemy.create(s[0], _hp(off.x, off.y, lift))
		e.aggro_range = 16.0
		add_child(e)
	if not Game.flags.has("bailiff_dead"):
		var u := Enemy.create("bulwark", _hp(Homeland.BLUFF.x, Homeland.BLUFF.y, 0.6), true, "The Bailiff")
		u.max_hp *= 2.8
		u.hp = u.max_hp
		u.scale = Vector3.ONE * 1.2
		u.aggro_range = 20.0
		add_child(u)
		u.defeated.connect(_on_bailiff_down)
		markers["bailiff"] = u
		for o in [[Vector2(-6, 4), "trooper"], [Vector2(6, 4), "aegis"], [Vector2(0, -7), "hornet"]]:
			var off2: Vector2 = o[0]
			var g := Enemy.create(o[1], _hp(Homeland.BLUFF.x + off2.x, Homeland.BLUFF.y + off2.y, 0.4 if o[1] != "hornet" else 4.0))
			g.aggro_range = 20.0
			add_child(g)
	if not (Game.is_quest_done("repossession") or Game.quest_stage("repossession") >= 2 or Game.flags.has("yard_clear")):
		_spawn_garrison()
	var past := Game.is_quest_done("final_notice") or Game.quest_stage("final_notice") >= 2
	_spawn_receiver(past)

func _spawn_garrison() -> void:
	var garrison := [
		["trooper", Vector2(-8, -4), false], ["bulwark", Vector2(6, 8), false], ["trooper", Vector2(14, -2), false],
		["aegis", Vector2(-12, 6), false], ["hornet", Vector2(2, 2), false], ["bulwark", Vector2(-4, -16), false],
		["trooper", Vector2(18, -14), false], ["hornet", Vector2(-16, -6), false], ["bruiser", Vector2(10, -18), true],
	]
	_yard_alive.clear()
	for g in garrison:
		var off: Vector2 = g[1]
		var p := _yd(off.x, off.y, 0.4 if g[0] != "hornet" else 5.0)
		var e := Enemy.create(g[0], p, g[2], "Repo Foreman Dask" if g[2] else "")
		e.aggro_range = 22.0
		add_child(e)
		e.defeated.connect(_on_yard_enemy_down)
		_yard_alive.append(e)

func _spawn_receiver(wrecked: bool) -> void:
	receiver = Receiver.new()
	receiver.arena_center = _fc()
	receiver.floor_y = Homeland.NORTH_H
	receiver.arena_radius = Homeland.ARENA_R
	add_child(receiver)
	if wrecked:
		receiver.rest_wrecked()
		return
	receiver.defeated.connect(_on_receiver_defeated)
	receiver.phase_changed.connect(_on_receiver_phase)
	receiver.call_reinforcements.connect(_on_receiver_reinforcements)
	markers["receiver"] = _marker("receiver_spot", receiver.body_position())

func _build_pickups() -> void:
	var pads_at := {
		"pad_hv_landing": _hp(Homeland.LANDING.x - 6.0, Homeland.LANDING.y - 8.0, 0.6), "pad_hv_haven": _hv(10.0, 2.0, 0.6),
		"pad_hv_yard": _yd(-10.0, -18.0, 0.6), "pad_hv_field": _fc(0.6) + Vector3(10.0, 0, 6.0),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for c in Homeland.TOWERS:
		var tc: Vector2 = c
		Pickup.place(self, _hp(tc.x + 4.0, tc.y + 4.0, 0.6), "health", 25)
		Pickup.place(self, _hp(tc.x - 4.0, tc.y + 3.0, 0.6), "bolts", 4)
	for s in [Vector2(-60, 26), Vector2(-20, -22), Vector2(-30, -50), Vector2(40, -40), Vector2(30, -70), Vector2(96, -76), Vector2(140, -30), Vector2(-70, 70)]:
		var sp: Vector2 = s
		Pickup.place(self, _hp(sp.x, sp.y, 0.6), "health" if int(sp.x) % 20 == 0 else "bolts", 25 if int(sp.x) % 20 == 0 else 4)
	for k in 4:
		var a2 := PI * 0.25 + k * TAU / 4.0
		var r := Homeland.ARENA_R - 5.0
		var pp := _fc(0.6) + Vector3(sin(a2) * r, 0, cos(a2) * r)
		Pickup.place(self, pp, "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := ship_root.global_position + Vector3(0, 0.5, -11.0)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_hv"):
		var cp: Array = Game.flags["checkpoint_hv"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Homeland.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "VEGA COURIER CO. WORKSHOP"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["haven"].global_position, 16.0, _on_reach_haven],
		[Homeland.gate_point() + Vector3(0, 0, -8.0), 8.0, _on_through_gate],
		[markers["yard"].global_position, 32.0, _on_near_yard],
		[markers["launch_field"].global_position, 8.0, _on_reach_field],
		[_fc(), 22.0, _on_enter_arena],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing meadow", Homeland.LANDING], ["Haven Falls", Homeland.HAVEN], ["The Falls", Homeland.FALLS + Vector2(10, 0)],
		["Lien Gate", Vector2(Homeland.GATE_X, Homeland.ridge_z(Homeland.GATE_X))], ["Repossession Yard", Homeland.YARD],
		["Old Launch Field", Homeland.LAUNCH], ["The Bluff", Homeland.BLUFF]]
	return {"title": "VERDANCE  -  HAVEN FALLS", "half": Homeland.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Homeland.height_at(x, z)
	if h < Homeland.WATER_H:
		return Color(0.25, 0.45, 0.6)
	return Homeland.ground_color(x, z, h, Homeland.path_distance(Vector2(x, z)))

# ================================================================== state
func _towers_hacked() -> int:
	var n := 0
	for i in 3:
		if Game.flags.has("tower_%d" % i):
			n += 1
	return n

func _restore_state() -> void:
	for i in 3:
		if Game.flags.has("tower_%d" % i):
			towers[i].set_hacked(true)
		if Game.flags.has("lock_%d" % i):
			locks[i].set_broken(true)
	if Game.flags.has("tower_yard"):
		yard_tower.set_hacked(true)
	_set_gate(_towers_hacked() >= 3)
	for i in 5:
		if Game.flags.has("parcel_%d" % i):
			parcels[i].visible = false
	if Game.at_stage("repossession", 1) and Game.flags.has("yard_clear"):
		Game.advance_quest("repossession")
	if Game.at_stage("final_notice", 2):
		Game.advance_quest("final_notice")
	if Game.quest_stage("final_notice") >= 3 or Game.is_quest_done("final_notice"):
		Game.flags["party"] = true
	if Game.flags.has("party"):
		_set_evening()
		_party_positions()
	elif Game.is_quest_done("homecoming"):
		_ilsa_at("haven")
	if not (Game.quest_stage("repossession") >= 2 or Game.is_quest_done("repossession") or Game.flags.has("party")):
		npcs["korr"].visible = false
	var w := "disc" if Game.weapons.has("disc") else ("grav" if Game.weapons.has("grav") else ("prism" if Game.weapons.has("prism") else ""))
	player.equip(w)

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_hv"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_t += delta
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
	if dialogue.active or menus.is_open() or _credits != null:
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	for p in parcels:
		if p.visible:
			p.get_node("Spin").rotation.y += delta * 1.0
	if Game.flags.has("party"):
		for i in lanterns.size():
			var l: MeshInstance3D = lanterns[i]
			l.scale = Vector3.ONE * (1.0 + sin(_t * 2.0 + i) * 0.06)

func _unhandled_input(event: InputEvent) -> void:
	if _credits != null:
		if event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("pause"):
			_credits_skip = true
		return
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
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and menus and not menus.is_open() and not dialogue.active and not _launching and _credits == null:
		menus.open("pause")

func _check_triggers() -> void:
	var p := player.global_position
	for t in triggers:
		var c: Vector3 = t[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < t[1] and absf(p.y - c.y) < 10.0:
			t[2].call()

func _region(p: Vector2) -> String:
	if p.distance_to(Homeland.LANDING) < 24.0:
		return "landing"
	if p.distance_to(Homeland.HAVEN) < 34.0:
		return "haven"
	if p.distance_to(Homeland.YARD) < 34.0:
		return "yard"
	if p.distance_to(Homeland.LAUNCH) < Homeland.ARENA_R + 4.0:
		return "field"
	if p.distance_to(Homeland.BLUFF) < 22.0:
		return "bluff"
	if p.x < -150.0 and absf(p.y - Homeland.FALLS.y) < 40.0:
		return "falls"
	if Homeland.north_side(p):
		return "north"
	return "valley"

func _check_area() -> void:
	var p := player.global_position
	var id := _region(Vector2(p.x, p.z))
	if not _seen.has(id) and player.is_on_floor():
		_seen[id] = true
		if id in ["landing", "haven", "north", "yard"] and not _fight:
			_set_checkpoint(p + Vector3.UP * 0.3, player._facing)
	if id != _area:
		_area = id
		var names := {"landing": "THE LANDING MEADOW\nVerdance", "haven": "HAVEN FALLS\nHome", "yard": "THE REPOSSESSION YARD\nKrell Board receivership",
			"field": "THE OLD LAUNCH FIELD", "bluff": "THE BLUFF", "falls": "THE FALLS", "north": "NORTH OF THE RIDGE", "valley": "THE HAVEN VALLEY"}
		if not _fight and names.has(id):
			hud.show_area(names[id])

func _update_dynamic_markers() -> void:
	for i in 3:
		if not towers[i].is_hacked:
			markers["lien_tower"].global_position = towers[i].hack_point() + Vector3.UP * 2.0
			break
	for i in 3:
		if not locks[i].broken:
			markers["seizure_lock"].global_position = locks[i].global_position + Vector3.UP * 4.0
			break
	for i in 5:
		if not Game.flags.has("parcel_%d" % i):
			markers["parcel"].global_position = parcels[i].global_position + Vector3.UP * 2.5
			break
	if receiver and is_instance_valid(receiver) and markers.has("receiver"):
		var pp: Array = receiver.port_positions()
		if receiver.exposed or pp.is_empty():
			markers["receiver"].global_position = receiver.core_position() + Vector3.DOWN * 1.0
		else:
			markers["receiver"].global_position = pp[0] + Vector3.DOWN * 1.0

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["haven_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 10\nHOMECOMING")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("VERDANCE\nHaven Falls")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Home! Verdance. Same gas giant, same sky, same - Jax, why is there a Board sign on the meadow?"],
		["Jax", "'Notice of Receivership. This valley and its contents are held as collateral against the debts of the Krell Board.' ...The Board's gone. Who's collecting?"],
		["Korr", "(over comms) Something is. I'm reading Board lien towers all over your valley, Vega, and a big signal on a field up north. It's not a ship. It's paperwork with a power supply."],
		["Ilsa", "Your town's down the hill, isn't it? Go, Jax. Somebody down there has been waiting a long time."],
		["Jax", "Rina. My sister. ...She's going to kill me for not writing."],
		["Pip", "She is. I'm on her side, for the record."],
	], func():
		Game.quest_updated.emit("homecoming")
		Game.notify.emit("Haven Falls is down the path to the east.", Color(1.0, 0.85, 0.55))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.quests.has("return_to_sender"):
		opts.append(["Fly to Vesper.", func(): _travel("vesper", "vesper")])
		if Game.quests.has("returns_desk") or Game.at_stage("dead_letters", 1):
			opts.append(["Fly to Farthing.", func(): _travel("farthing", "farthing")])
			if Game.quests.has("golden_ticket"):
				opts.append(["Fly to Jubilee.", func(): _travel("jubilee", "jubilee")])
	opts.append(["Fly to Mossgate (Verdance).", func(): _travel("jungle", "verdance")])
	opts.append(["Fly to Seren.", func(): _travel("seren", "seren")])
	opts.append(["Fly to Meridian.", func(): _travel("meridian", "meridian")])
	opts.append(["Fly to Kaldra.", func(): _travel("kaldra", "kaldra")])
	opts.append(["Fly to Oriel.", func(): _travel("oriel", "oriel")])
	opts.append(["Fly to Embrys.", func(): _travel("embrys", "embrys")])
	opts.append(["Fly to Solenne.", func(): _travel("solenne", "solenne")])
	opts.append(["Fly to Tessaly.", func(): _travel("tessaly", "tessaly")])
	opts.append(["Fly to Port Halcyon.", func(): _travel("halcyon", "halcyon")])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "The Receiver's scrap and the valley's ours. Where to, captain? Anywhere. Everywhere. We've got deliveries." if Game.is_quest_done("final_notice") else "We just got home, Jax. But the Kestrel's ready if you need her."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(ship_root.global_position + Vector3(0, 0.5, -11.0), PI)
	Game.player_position = player.global_position
	Game.has_position = true
	if Game.save_game():
		Game.notify.emit("Game saved. Health and bolts restored.", Color(0.5, 1.0, 0.6))
	Sfx.play("pickup", -2.0, 0.7)

func _travel(scene: String, location: String) -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = location
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	if SpaceFlight.divert(get_tree(), location):
		return
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % scene)

# ================================================================== Homecoming
func _on_reach_haven() -> void:
	if not Game.at_stage("homecoming", 0) or dialogue.active:
		return
	_set_checkpoint(markers["haven"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("homecoming")
	_ilsa_at("haven")
	Game.say("Rina", "(from the depot door, arms folded) Well. Look what the void dragged in.")

func _talk_rina() -> void:
	if Game.at_stage("dead_letters", 0):
		_talk([
			["Rina", "Eleven drones, Jax. Eleven! Out with the morning round, and then nothing. And it isn't only us. Halcyon's lost four thousand parcels. Oriel's lost a WHALE."],
			["Jax", "Who posts a whale?"],
			["Rina", "I got one signal back. Four seconds long, from a world that isn't on any chart. I looked it up in Grandad's old lane-book. He'd written one word next to it. 'Farthing'. And then: 'Don't stand still.'"],
			["Pip", "I've plotted a course! It's past the edge of everything, then left."],
			["Rina", "Forty years, no lost parcels. That's the sign over the door, Jax. Go and get my post back. ...And I did write, you know. While you were away."],
			["Jax", "I never got a letter, Ri."],
			["Rina", "...No. I don't suppose you did."],
		], func():
			Game.advance_quest("dead_letters")
			Game.notify.emit("New world unlocked: Farthing. Board the Kestrel at the landing meadow.", Color(1.0, 0.85, 0.55)))
		return
	if Game.flags.has("series_complete") and not Game.quests.has("return_to_sender"):
		_talk([
			["Rina", "Jax. Before you go anywhere. This came in on the morning drone. No sender. No return address. Postmark says Stormwatch, Vesper."],
			["Jax", "Vesper? That's the storm moon out past Seren. Nobody flies to Vesper."],
			["Rina", "(she tips it open: a heavy Builder key, humming, and a note in neat old handwriting) 'If found, deliver to whoever can still fly. The storm is being sold. - H. Brand, Stormwatch.'"],
			["Pip", "A parcel asking for a courier. Jax. Jax. That's us. That's literally the company name."],
			["Rina", "Forty years, no lost parcels. Go and find out who sent it. And write this time."],
		], func():
			Game.start_quest("return_to_sender")
			Game.notify.emit("New world unlocked: Vesper. Board the Kestrel at the landing meadow.", Color(0.55, 0.9, 1.0)))
		return
	if Game.at_stage("homecoming", 1):
		_talk([
			["Rina", "Two years, Jax. Two years of postcards from planets I can't pronounce. 'Fought a lava serpent, love Jax.' That's not a letter. That's a threat."],
			["Jax", "I brought you a rock from Embrys. It's still warm."],
			["Rina", "...Give it here. (a long hug; she doesn't let go for a while) Idiot. Welcome home."],
			["Pip", "Rina! Hello! I've been to ten worlds! I've met a tree! I have so many logs for you!"],
			["Rina", "There's my favourite project. You kept him in one piece, at least. Mostly. Who dented your casing?"],
			["Pip", "A golem. Long story. He apologised. Well - he exploded. Same thing."],
			["Rina", "Right. The bad news. Three weeks ago a Board machine walked onto the Old Launch Field and declared Verdance 'collateral'. It calls itself the Receiver. It doesn't eat, doesn't sleep, doesn't negotiate."],
			["Rina", "It's put lien towers on the hills, sealed the Ridge with a lien field, and its drones have been hauling everything we own to a yard up north. The co-op harvester. Old Tam's boat. Mossgate's generator. Oona brought her people up to stop it. They got pushed back to the bridge."],
			["Jax", "The Board's bankrupt. Crane's in a cell. There's nobody left to give it orders."],
			["Rina", "That's the problem. There's nobody left to tell it to stop. ...Pip. Come here. Hold still."],
			["Rina", "(she opens a panel on Pip's side and works fast) When I built you I gave you a maintenance port for talking to farm machinery. Board towers are just ugly farm machinery with guns. Now you can fly over and talk to them. Firmly."],
			["Pip", "Oh. OH. Jax, I can feel every machine in the valley. Most of them are very rude."],
			["Rina", "It's called an Uplink. Point him at a machine and he'll hack it. Point him at a robot and he'll scramble it for a few seconds - shields and all. Hack the three lien towers and the field on the Ridge goes down."],
		], func():
			Game.flags["uplink"] = true
			Sfx.play("pickup")
			Game.notify.emit("Pip got the Uplink  (H)  -  look at a machine and press H: Pip hacks towers and ports, and jams Board robots", Color(1.0, 0.65, 0.3))
			Game.advance_quest("homecoming")
			var have := _towers_hacked()
			if have > 0:
				Game.quests["signal_boost"]["counter"] = have
				if have >= 3:
					Game.advance_quest("signal_boost"))
		return
	if Game.at_stage("final_notice", 3):
		_final_talk()
		return
	if Game.is_quest_done("homecoming") and not Game.quests.has("lost_parcels"):
		_talk([
			["Rina", "One more thing. When the drones came, I had five parcels out on the depot's last round. Drivers ran; parcels didn't. They're scattered all over the valley."],
			["Rina", "Vega Courier Co. has never lost a parcel. Not once in forty years. Mum and Dad's rule. I'm not breaking it for a bankruptcy."],
			["Jax", "Five parcels. I'm a courier. This is literally the job."],
			["Rina", "Bring them back and I'll overclock Pip's Uplink. Faster hacks, longer reach. Go."],
		], func():
			Game.start_quest("lost_parcels")
			var have := 0
			for k in 5:
				if Game.flags.has("parcel_%d" % k):
					have += 1
			Game.quests["lost_parcels"]["counter"] = have
			if have >= 5:
				Game.advance_quest("lost_parcels"))
		return
	if Game.at_stage("lost_parcels", 1):
		_talk([
			["Rina", "All five. Not a dent. Forty years, no lost parcels. Mum would be proud. She'd also say you took your time."],
			["Rina", "Pip, open up. (a flicker of sparks) Overclocked. Don't let it go to your head."],
			["Pip", "Too late. It's gone straight to my head. My head is also my whole body."],
		], func():
			Game.advance_quest("lost_parcels")
			Game.upgrades["uplink"] = mini(Game.upgrades.get("uplink", 0) + 1, 3)
			Game.notify.emit("Pip Uplink upgraded: Overclock rank %d" % Game.upgrades["uplink"], Color(1.0, 0.65, 0.3)))
		return
	if Game.flags.has("party") and Game.is_quest_done("final_notice"):
		_talk([
			["Rina", ["The depot's open tomorrow. You're on the early round. Don't argue.", "Pip says you fought a tree. I'm choosing not to understand that.", "Welcome home, little brother. Properly this time."].pick_random()],
			_choice([
				["Show me the workshop.", func(): menus.open("shop")],
				["Just saying hello.", func(): pass],
			]),
		])
		return
	_talk([
		["Rina", ["Lien towers have a port on the back of the head. Pip knows.", "If a big Board robot has a shield up, jam it. Pip scrambles the shield too.", "I've kept your room exactly as you left it. It still smells like engine grease and bad decisions."].pick_random()],
		_choice([
			["Show me the workshop.", func(): menus.open("shop")],
			["Later, Rina.", func(): pass],
		]),
	])

func _talk_ilsa() -> void:
	if Game.flags.has("party"):
		_talk([["Ilsa", ["I'm going back to Seren after this. The Choir promised me a thousand years of stories, and I intend to collect.", "Your sister asked me what the Builders were like. I said 'a tree'. She took it very well.", "Ten worlds, Jax. I came to Mossgate for one parcel. Look where it took us."].pick_random()]])
		return
	_talk([["Ilsa", ["Your sister has your face and none of your patience. I like her enormously.", "That colony ship on the launch field - Verdance One. The founders' records might still be aboard. After, of course.", "The Receiver thinks the whole valley is a line on a spreadsheet. Show it the rest of the page."].pick_random()]])

func _talk_oona() -> void:
	if Game.flags.has("party"):
		_talk([["Oona", ["Mossgate owes Haven a party. Haven owes Mossgate a generator. We'll call it even.", "Marshal Reyes, off duty. First time in years. Don't make me regret it, Vega.", "Kito's been telling everyone you taught him to shoot. You didn't. Let him have it."].pick_random()]])
		return
	if not Game.flags.has("gate_open"):
		_talk([
			["Oona", "Vega. Heard you'd come home. Good timing - we've been holding this bridge for a week. The Board's drones keep coming over it and we keep sending them back."],
			["Oona", "The lien towers. Three of them - west bank, east of town, and over the plank bridge. While they stand, that field on the Ridge stays up and we can't push north."],
		])
		return
	_talk([["Oona", ["Field's down. My people are holding the gap. Go and finish it.", "The Receiver tried to repossess my badge. I'd like to see it try again.", "Mossgate stands with Haven. Always did."].pick_random()]])

# ================================================================== Signal Boost
func _on_tower_hacked(i: int) -> void:
	Game.flags["tower_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("signal_boost", 0):
		Game.add_quest_counter("signal_boost")
	var have := _towers_hacked()
	Game.notify.emit("Lien tower hacked  (%d / 3)" % have, Color(1.0, 0.65, 0.3))
	if have >= 3:
		_open_gate(true)
	else:
		Game.say("Pip", ["Got it! It's ours now - it'll shoot the Board for us. Two to go.", "Two down! This one's guarding the river for us. One more!"][have - 1])

func _on_yard_tower_hacked() -> void:
	Game.flags["tower_yard"] = true
	Sfx.play("objective", -4.0)
	Game.say("Pip", "Yard tower's ours! Let's see how the Board likes its own turret.")

func _open_gate(animate: bool) -> void:
	Game.flags["gate_open"] = true
	_set_gate(true)
	if animate:
		var gp := Homeland.gate_point()
		FX.flash(gp + Vector3.UP * 4.0, Color(1.0, 0.5, 0.25), 10.0, 0.6)
		FX.ring(gp + Vector3.UP * 0.3, Color(1.0, 0.5, 0.25), 14.0, 0.7)
		Sfx.play("shield", 2.0, 0.5)
		_talk([
			["Pip", "All three towers are ours! The lien field on the Ridge just went dark!"],
			["The Receiver", "(a calm voice on every Board speaker in the valley) Notice: unauthorised modification of receivership assets. Jax Vega, account one. Your balance has been updated."],
			["Jax", "My balance?"],
			["The Receiver", "The Krell Board's records list you as responsible for losses of four hundred and twelve million credits. Collection will proceed in person. Thank you for your patience."],
			["Pip", "It's sending us a bill. For the whole Board. Jax, I think we're the debt."],
		])

func _on_through_gate() -> void:
	if not Game.at_stage("signal_boost", 1) or dialogue.active:
		return
	_set_checkpoint(player.global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("signal_boost")
	Game.say("Pip", "North of the Ridge. The Repossession Yard's east, and the launch field's west. Haven's stuff first?")

# ================================================================== Repossession
func _on_near_yard() -> void:
	if Game.flags.has("yard_alarm") or _alive_yard() == 0 or not Game.flags.has("uplink"):
		return
	Game.flags["yard_alarm"] = true
	Sfx.set_music("battle")
	Game.say("The Receiver", "(over the yard speakers) Repossession Yard One: account holder Vega is on the premises. Foreman Dask, please assist him with his outstanding balance.")

func _on_lock_down(i: int) -> void:
	Game.flags["lock_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("repossession", 0):
		Game.add_quest_counter("repossession")
	var have := 0
	for k in 3:
		if Game.flags.has("lock_%d" % k):
			have += 1
	Game.notify.emit("Seizure lock broken  (%d / 3)" % have, Color(1.0, 0.75, 0.4))
	if have >= 3:
		Game.say("Pip", "Last lock's gone! The harvester, the boat, the generator - all released. Haven's getting its stuff back.")
	if Game.at_stage("repossession", 1) and _alive_yard() == 0:
		_yard_cleared()

func _alive_yard() -> int:
	var n := 0
	for e in _yard_alive:
		if is_instance_valid(e) and not e.get("_dead"):
			n += 1
	return n

func _on_yard_enemy_down(e: Enemy) -> void:
	_yard_alive.erase(e)
	if _yard_alive.is_empty():
		Game.flags["yard_clear"] = true
		Sfx.set_music("haven")
		if Game.at_stage("repossession", 1):
			_yard_cleared()
		else:
			Game.say("Pip", "Yard's clear! Now the locks, Jax.")

func _yard_cleared() -> void:
	Game.advance_quest("repossession")
	npcs["korr"].visible = true
	_korr_at("yard")
	if verdict == null:
		verdict = Tidelands.frigate(self, _yd(-30.0, 30.0, 9.0), deg_to_rad(-40.0), 0.42)
		Build.label(verdict, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)
	Game.say("Korr", "(setting the Verdict down beside the Yard) Tidy work, Vega. Come here - I've been reading this thing's mail.")

func _talk_korr() -> void:
	if Game.at_stage("repossession", 2):
		_talk([
			["Korr", "The Receiver. I knew of it, back when I wore the yellow. It's the Board's bankruptcy procedure - written so the Board could never be cheated, even after it was gone."],
			["Korr", "When the Board went under, it woke up. It's been working down the books ever since. Verdance was the Board's first claim. Line one. So it started here."],
			["Jax", "So who do I arrest? There's no Crane this time."],
			["Korr", "There's nobody. That's the point. No boss to talk down, no buyer to scare off. Just a walker on the launch field with a firewall round its core."],
			["Korr", "Its firewall's fed through two data ports, one on each flank. Get your robot into both, close together, and the firewall drops. Then you hit the core until the account's closed."],
			["Pip", "Two ports, one Pip. I'll need you to run, Jax. A lot."],
			["Korr", "Watch the missiles - it marks where they'll land. And when it stomps, jump. Go and close the books, Vega."],
		], func(): Game.advance_quest("repossession"))
		return
	if Game.is_quest_done("repossession") and not Game.quests.has("bailiff") and not Game.flags.has("party"):
		_talk([
			["Korr", "One more thing, if you've the time. The Bailiff. Board enforcer - he's on the bluff east of here, signing eviction orders for every farm in the valley."],
			["Korr", "He evicted my mother, once, on a moon you've never heard of. I'd take it as a personal favour."],
		], func():
			Game.start_quest("bailiff")
			if Game.flags.has("bailiff_dead"):
				Game.advance_quest("bailiff"))
		return
	if Game.at_stage("bailiff", 1):
		_talk([
			["Korr", "The Bailiff's been served. (a long breath) Thank you, Vega. Here - his collection fund. Give it back to the valley, or spend it. Your call."],
		], func(): Game.advance_quest("bailiff"))
		return
	if Game.flags.has("party"):
		_talk([["Korr", ["I'm taking Crane and Vance to the court at Halcyon tomorrow. They'll get a fair trial. More than they gave anyone.", "Your sister threatened to repaint the Verdict. Orange. I think she meant it.", "I don't do parties, Vega. ...I'm staying for one more song."].pick_random()]])
		return
	if Game.quests.has("final_notice") and not Game.is_quest_done("final_notice"):
		_talk([["Korr", ["Two ports, close together. Then the core.", "Red circles: missiles. Get out of them.", "When it stomps, jump the ring."].pick_random()]])
		return
	_talk([["Korr", ["The Verdict's fuelled. Say the word.", "Nice valley. Wet, but nice.", "Stay off the river. I'm not fishing you out."].pick_random()]])

# ================================================================== Final Notice
func _on_reach_field() -> void:
	if not Game.at_stage("final_notice", 0) or dialogue.active:
		return
	var e := _entry_angle()
	_set_checkpoint(markers["launch_field"].global_position + Vector3.UP * 0.3, e + PI)
	Game.advance_quest("final_notice")

func _on_enter_arena() -> void:
	if dialogue.active or _fight:
		return
	if not Game.quests.has("final_notice") or Game.quest_stage("final_notice") > 1 or Game.is_quest_done("final_notice"):
		return
	if receiver == null or receiver._dead or not markers.has("receiver"):
		return
	if Game.at_stage("final_notice", 0):
		Game.advance_quest("final_notice")
	if Game.flags.has("receiver_met"):
		_start_fight()
		return
	Game.flags["receiver_met"] = true
	_fight = true
	player.controls_enabled = false
	_set_seal(true)
	Sfx.play("shield", -2.0, 0.6)
	await get_tree().create_timer(1.2).timeout
	_talk([
		["The Receiver", "(the walker turns, very slowly, and its red eye settles on Jax) Good afternoon. You are Jax Vega, account one."],
		["Jax", "I'm Jax Vega. I'm not an account."],
		["The Receiver", "Everything is an account. This field. That ship. The river, the town, your sister's workshop. Your robot. All of it is collateral against the Board's obligations."],
		["Jax", "The Board's gone. Crane's in a cell. Vance is next to her. There's nobody left to pay."],
		["The Receiver", "Then everything must be collected. That is the procedure. I do not stop until the books are closed."],
		["Pip", "Can we close them for it? Please say we can close them for it."],
		["Jax", "We can close them for it. Pip - ports. Let's go."],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_seal(true)
	var e := _entry_angle()
	_set_checkpoint(_fc(0.5) + Vector3(sin(e) * (Homeland.ARENA_R - 5.0), 0, cos(e) * (Homeland.ARENA_R - 5.0)), e + PI)
	hud.show_area("THE RECEIVER")
	Sfx.set_music("receiver")
	if not receiver.active:
		receiver.activate()
	Game.notify.emit("Look at a data port on the Receiver's flank and press H: Pip hacks it open. Open both, then shoot the core. Out of the red circles; jump the shockwaves and the floor beam.", Color(1.0, 0.75, 0.4))

func _on_receiver_phase(phase: int) -> void:
	if phase == 2:
		Game.say("The Receiver", "Notice: collection is behind schedule. Additional recovery units have been assigned.")
	elif phase == 3:
		Game.say("The Receiver", "Notice: account one is in default. Proceeding to final collection.")

func _on_receiver_reinforcements() -> void:
	var c := _fc()
	var kinds := ["scrapper", "trooper", "hornet"] if receiver.phase == 2 else ["bulwark", "aegis", "hornet"]
	for k in kinds.size():
		var a := k * TAU / 3.0 + 0.9
		var p := c + Vector3(sin(a) * (Homeland.ARENA_R - 8.0), 0.5 if kinds[k] != "hornet" else 5.0, cos(a) * (Homeland.ARENA_R - 8.0))
		var en := Enemy.create(kinds[k], p)
		en.aggro_range = 60.0
		add_child(en)
		en.active = true
		_reinforcements.append(en)
		FX.flash(p + Vector3.UP, Color(1.0, 0.6, 0.3), 1.6, 0.3)
		FX.ring(p + Vector3.UP * 0.1, Color(1.0, 0.6, 0.3), 3.0, 0.4)

func _on_receiver_defeated() -> void:
	_fight = false
	markers.erase("receiver")
	Sfx.set_music("haven")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(1.0, 0.6, 0.3), 1.4, 0.3)
			e.queue_free()
	_reinforcements.clear()
	player.controls_enabled = false
	await get_tree().create_timer(0.8).timeout
	_talk([
		["The Receiver", "(its eye flickering) Notice... collection... cannot proceed. Assets... insufficient. Liabilities..."],
		["Pip", "Jax. I'm still in its ports. I can see its books. All of them. Every world, every line."],
		["Jax", "Then do what couriers do, Pip. Deliver it a message."],
		["Pip", "(very quietly, very firmly) Account one. Account settled. Account two. Settled. Account three... All accounts settled. Balance: zero. Receivership: closed."],
		["The Receiver", "...Thank you... for your... patience. (the red eye fades out, and the walker settles to the ground like something going to sleep)"],
		["Korr", "(over comms) Every Board signal on the planet just went dark. Every one. Vega - it's over. The Board's over. Properly, this time."],
		["Ilsa", "(over comms) Jax. Your sister's on the channel. She's... I think she's crying. She says come home. Everybody's coming."],
	], func():
		Game.advance_quest("final_notice")
		_set_seal(false)
		_go_to_party())

func _go_to_party() -> void:
	player.controls_enabled = false
	await hud.fade_to(1.0, 1.2).finished
	Game.flags["party"] = true
	if Game.at_stage("final_notice", 2):
		Game.advance_quest("final_notice")
	_set_evening()
	_party_positions()
	var at := _hv(0.0, 12.0, 0.4)
	player.respawn(at, PI)
	_set_checkpoint(at, PI)
	Sfx.set_music("home")
	await get_tree().create_timer(0.5).timeout
	hud.fade_to(0.0, 1.5)
	hud.show_area("HAVEN FALLS\nThat evening")
	Game.save_game()
	await get_tree().create_timer(1.6).timeout
	Game.say("Pip", "Lanterns! Everyone's here - Mossgate, the Verdict's crew, the whole valley. Rina's by the well. Go on, Jax.")

func _final_talk() -> void:
	_talk([
		["Rina", "(by the well, under the lanterns) The whole valley came. And Mossgate. And a bounty hunter in a gold coat who keeps saying he 'doesn't do parties'."],
		["Jax", "Korr. He's all right. He arrested a chairwoman for me."],
		["Rina", "Tam got his boat back. The co-op's harvester's already in the barn. Somebody put a lantern on the Receiver's head, up on the field. It looks almost friendly."],
		["Ilsa", "(joining them) To the courier who went to Mossgate with one parcel, and came back with the end of the Krell Board."],
		["Korr", "And the Builders. And their road. And a garden in the sky. And my favourite prisoners."],
		["Oona", "To Jax Vega. Who never did learn to stay put."],
		["Jax", "...I'm not good at speeches. I went out to deliver one parcel. Every world I landed on, somebody needed something carried, so I carried it. That's the job."],
		["Jax", "And all of it - the Veil, the forges, the Lantern, the garden - every road out there ran back here. To this well. To you lot."],
		["Rina", "So you're staying?"],
		["Jax", "I'm a courier, Rina. I'm staying until the next delivery."],
		["Rina", "(laughing) That's the most Vega thing anyone's ever said. Fine. Vega Courier Co. Two couriers, one sister, one very loud robot."],
		["Pip", "Correction: one very loud, very overclocked robot, who has been to ten worlds and met a tree. Recipient: everybody. Contents: home. Delivered."],
		["Jax", "Delivered."],
	], func():
		Game.advance_quest("final_notice")
		Game.flags["series_complete"] = true
		Game.save_game()
		_roll_credits())

# ================================================================== credits
func _roll_credits() -> void:
	player.controls_enabled = false
	_credits_skip = false
	_credits = CanvasLayer.new()
	_credits.layer = 50
	add_child(_credits)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.04, 0.06, 0.0)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits.add_child(back)
	var tw := back.create_tween()
	tw.tween_property(back, "color:a", 0.88, 2.0)
	_credits_scroll = VBoxContainer.new()
	_credits_scroll.add_theme_constant_override("separation", 14)
	_credits_scroll.position = Vector2(0, get_viewport().get_visible_rect().size.y + 40.0)
	_credits_scroll.size.x = get_viewport().get_visible_rect().size.x
	_credits.add_child(_credits_scroll)
	var lines := [
		["COSMIC COURIER", 52, Color(1.0, 0.65, 0.25)],
		["The story so far, delivered", 20, Color(0.6, 0.9, 1.0)],
		["", 20, Color.WHITE],
		["EPISODE 1  -  VERDANCE", 24, Color(1.0, 0.85, 0.5)], ["One parcel for Dr. Ilsa Varn. One Krell excavator, scrapped.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 2  -  PORT HALCYON", 24, Color(1.0, 0.85, 0.5)], ["The Archive, the lens, and a sky city that owed us one.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 3  -  TESSALY", 24, Color(1.0, 0.85, 0.5)], ["Ice, a Warden in a vault, and a heading straight at the Veil.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 4  -  SOLENNE", 24, Color(1.0, 0.85, 0.5)], ["Through the Veil, to a town of salt and reach, and a Sun Engine kept from Vance.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 5  -  EMBRYS", 24, Color(1.0, 0.85, 0.5)], ["The Forge, the serpent who keeps the fire, and a collar broken.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 6  -  ORIEL", 24, Color(1.0, 0.85, 0.5)], ["Beacons over the Sounding, the Cradle, and Director Vance in irons.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 7  -  KALDRA", 24, Color(1.0, 0.85, 0.5)], ["The Builders' foundry, a Titan set free, and the map to the end of the road.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 8  -  MERIDIAN", 24, Color(1.0, 0.85, 0.5)], ["The Long Road walked, the Lantern lit, and the Ledger sent running.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 9  -  SEREN", 24, Color(1.0, 0.85, 0.5)], ["The Makers' garden woken, and Chairwoman Crane arrested at last.", 18, Color(0.85, 0.88, 0.9)],
		["EPISODE 10  -  HOMECOMING", 24, Color(1.0, 0.85, 0.5)], ["The Receiver's books closed, and a courier home.", 18, Color(0.85, 0.88, 0.9)],
		["", 20, Color.WHITE],
		["JAX VEGA  -  courier", 22, Color.WHITE], ["PIP  -  co-pilot, hacker, conscience", 22, Color.WHITE], ["RINA VEGA  -  mechanic, sister, Pip's maker", 22, Color.WHITE],
		["DR. ILSA VARN  -  archaeologist", 22, Color.WHITE], ["SILAS KORR  -  bounty hunter, ex-Krell", 22, Color.WHITE], ["MARSHAL OONA REYES, DEZ, KITO  -  Mossgate", 22, Color.WHITE],
		["THE KEEPERS, THE WAYFARERS, THE CHOIR  -  and everyone along the road", 22, Color.WHITE],
		["", 20, Color.WHITE],
		["Every road out there ran back home.", 24, Color(0.6, 0.9, 1.0)],
		["", 60, Color.WHITE],
		["THE END", 56, Color(1.0, 0.65, 0.25)],
	]
	for l in lines:
		var lab := Label.new()
		lab.text = l[0]
		lab.add_theme_font_size_override("font_size", l[1])
		lab.add_theme_color_override("font_color", l[2])
		lab.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		lab.add_theme_constant_override("outline_size", 6)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_credits_scroll.add_child(lab)
	var skip := Label.new()
	skip.text = "E / Space to skip"
	skip.add_theme_font_size_override("font_size", 14)
	skip.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8, 0.8))
	skip.position = get_viewport().get_visible_rect().size - Vector2(200, 40)
	_credits.add_child(skip)
	await get_tree().process_frame
	var vh := get_viewport().get_visible_rect().size.y
	var total := _credits_scroll.size.y
	var end_y := vh * 0.5 - total + 40.0
	var dur := 34.0
	var t := 0.0
	var start_y := _credits_scroll.position.y
	while t < dur and not _credits_skip:
		t += get_process_delta_time()
		_credits_scroll.position.y = lerpf(start_y, end_y, t / dur)
		await get_tree().process_frame
	_credits_scroll.position.y = end_y
	skip.visible = false
	var fade := _credits_scroll.create_tween()
	fade.tween_property(_credits_scroll, "modulate:a", 0.0, 0.6)
	_show_end_panel()

func _sides_done() -> int:
	var n := 0
	for q in QuestData.SIDE_QUESTS:
		if Game.is_quest_done(q):
			n += 1
	return n

func _show_end_panel() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.07, 0.1, 0.95)
	sb.border_color = Color(1.0, 0.6, 0.2)
	sb.border_width_top = 3
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 30
	sb.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(720, 520)
	panel.position = Vector2(-360, -260)
	_credits.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var lines := [
		["EPISODE 10 COMPLETE", 38, Color(1.0, 0.65, 0.25)],
		["COSMIC COURIER: THE COMPLETE SERIES", 22, Color(0.4, 0.95, 1.0)],
		["The Board is finished, the road is free, and Jax Vega is home.", 18, Color(0.85, 0.9, 0.95)],
		["", 8, Color.WHITE],
		["Level %d   |   %d credits" % [Game.level, Game.credits], 22, Color.WHITE],
		["Krell robots defeated: %d" % Game.enemies_defeated, 20, Color(0.9, 0.9, 0.9)],
		["Side missions completed: %d / %d" % [_sides_done(), QuestData.SIDE_QUESTS.size()], 20, Color(0.9, 0.9, 0.9)],
		["Time played: %d:%02d" % [int(Game.play_time / 3600.0), int(Game.play_time / 60.0) % 60] if Game.play_time >= 3600.0 else "Time played: %d:%02d" % [int(Game.play_time / 60.0), int(Game.play_time) % 60], 20, Color(0.9, 0.9, 0.9)],
		["", 8, Color.WHITE],
		["Thanks for flying with Vega Courier Co.", 17, Color(0.7, 0.8, 0.85)],
	]
	for l in lines:
		var lab := Label.new()
		lab.text = l[0]
		lab.add_theme_font_size_override("font_size", l[1])
		lab.add_theme_color_override("font_color", l[2])
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(lab)
	var stay := Button.new()
	stay.text = "Keep exploring Haven (and every world you've visited)"
	stay.custom_minimum_size = Vector2(0, 50)
	stay.add_theme_font_size_override("font_size", 20)
	stay.pressed.connect(close_credits)
	vb.add_child(stay)
	var menu := Button.new()
	menu.text = "Title screen"
	menu.custom_minimum_size = Vector2(0, 50)
	menu.add_theme_font_size_override("font_size", 20)
	menu.pressed.connect(func():
		Game.save_game()
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	vb.add_child(menu)
	stay.grab_focus()

func close_credits() -> void:
	if _credits == null:
		return
	_credits.queue_free()
	_credits = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.player_position = player.global_position
	Game.has_position = true
	Game.save_game()
	Game.notify.emit("The valley's yours. The Kestrel can take you to every world you've visited.", Color(1.0, 0.85, 0.55))

# ================================================================== side jobs
func _take_parcel(i: int) -> void:
	Game.flags["parcel_%d" % i] = true
	parcels[i].visible = false
	Sfx.play("pickup", -2.0, 1.1)
	Game.add_quest_counter("lost_parcels")
	var have := 0
	for k in 5:
		if Game.flags.has("parcel_%d" % k):
			have += 1
	Game.notify.emit("Lost parcel  (%d / 5)" % have, Color(1.0, 0.7, 0.35))

func _on_bailiff_down(_e: Enemy) -> void:
	Game.flags["bailiff_dead"] = true
	markers.erase("bailiff")
	if Game.at_stage("bailiff", 0):
		Game.advance_quest("bailiff")
		Game.say("Pip", "The Bailiff's been served. Korr will want to hear it.")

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
	if _fight and receiver:
		_fight = false
		Sfx.set_music("haven")
		markers.erase("receiver")
		receiver.queue_free()
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_receiver(false)
		_set_seal(false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Ow. Again.", "Still here. Still annoyed.", "Not dying in my own valley. Again."].pick_random())
