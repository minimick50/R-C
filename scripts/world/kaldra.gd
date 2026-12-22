extends Node3D
## Kaldra: the Builders' foundry world, at the end of the Cradle's heading. Episode 7's hub and
## missions: the salvager town of Anvilhome inside a fallen ring segment, three gravity anchors that
## raise the Sky Stair up the Scarp, Chairwoman Crane's lane harvesters and harvest yard on the Anvil,
## and the Great Forge, where the Forge Titan stands clamped under Krell override.
## Two side jobs: Builder cogs for Dex, and Juno's bounty on the Grinder.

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
var anchors: Array[ChargeNode] = []
var harvesters: Array[ShieldGenerator] = []
var cogs: Array[Node3D] = []
var plates: Array[StaticBody3D] = []
var plank: StaticBody3D
var forge_door: GravDoor
var titan: ForgeTitan
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _embers: CPUParticles3D
var _sky_ring: Node3D
var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _area := ""
var _yard_alive: Array = []
var _reinforcements: Array = []
var _stair_up := false

class GravDoor extends StaticBody3D:
	## The Great Forge's gate: two Builder stone leaves, each heavier than a frigate. Bullets
	## chip them; a grav well collapsing right against them drags them apart.
	signal opened
	var hit_radius := 3.5
	var is_open := false
	var _hint_at := -100.0
	var leaves: Array[Node3D] = []
	func _ready() -> void:
		add_to_group("damageable")
	func take_damage(_amount: float, from: Vector3, kind := "") -> void:
		if is_open:
			return
		if kind == "grav" and from.distance_to(global_position + Vector3.UP * 4.0) < 9.0:
			open_door(true)
			return
		FX.sparks(global_position + Vector3(0, 3.0, 1.0), Color(0.8, 0.7, 0.6), 5, 3.0)
		Sfx.play_at("clang", global_position, -6.0, 0.6)
		var now := Time.get_ticks_msec() * 0.001
		if now - _hint_at > 6.0:
			_hint_at = now
			if kind == "grav_tick":
				Game.say("Pip", "It's moving! Let the well run all the way down.")
			elif Game.weapons.has("grav"):
				Game.say("Pip", "Builder stone. Drop a grav well right at the seam and let it collapse.")
			else:
				Game.say("Pip", "That's ten metres of Builder stone. We're not shooting through it.")
	func open_door(loud: bool) -> void:
		is_open = true
		collision_layer = 0
		remove_from_group("damageable")
		for i in leaves.size():
			var leaf := leaves[i]
			var side := -1.0 if i == 0 else 1.0
			if loud:
				var tw := leaf.create_tween()
				tw.tween_property(leaf, "position", leaf.position + Vector3(4.6 * side, -1.0, 0), 1.4).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(leaf, "rotation:y", 0.5 * side, 1.4)
			else:
				leaf.position += Vector3(4.6 * side, -1.0, 0)
				leaf.rotation.y = 0.5 * side
		if loud:
			FX.ring(global_position + Vector3.UP * 0.3, Color(0.72, 0.55, 1.0), 9.0, 0.6)
			FX.sparks(global_position + Vector3.UP * 4.0, Color(0.85, 0.7, 1.0), 40, 9.0)
			Sfx.play_at("engine", global_position, 4.0, 0.35)
			Sfx.play("explode", -4.0, 0.5)
			opened.emit()
	func reseal(on: bool) -> void:
		collision_layer = 1 if (on or not is_open) else 0

func _ready() -> void:
	Game.in_menu = false
	Game.location = "kaldra"
	Game.markers = markers
	Terrain.height_override = Foundry.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("foundry_fall"):
		Game.start_quest("foundry_fall", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_scenery()
	_build_landing()
	_build_town()
	_build_anchors()
	_build_stair()
	_build_cogs()
	_build_yard()
	_build_harvesters()
	_build_scrapheap()
	_build_forge()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Kaldra built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("foundry")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("kaldra_intro"):
		_intro()
	else:
		hud.show_area("KALDRA")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.16, 0.38)
	sky_mat.sky_horizon_color = Color(0.95, 0.6, 0.42)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.16, 0.1, 0.12)
	sky_mat.ground_horizon_color = Color(0.75, 0.48, 0.4)
	sky_mat.sun_angle_max = 30.0
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.ambient_light_color = Color(0.8, 0.6, 0.6)
	env.ambient_light_sky_contribution = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.58, 0.5)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.25
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.74, 0.52)
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(-30, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	add_child(sun)

func _build_terrain() -> void:
	var res := Foundry.RES
	var half := Foundry.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Foundry.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Foundry.ground_color(x, z, h, Foundry.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "kaldra")
	GroundCover.add_to(self, "kaldra", Foundry.path_distance)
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
	rng.seed = 7272
	# Mesas and broken Builder towers out on the horizon
	for i in 24:
		var a := i * TAU / 24.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(270.0, 420.0)
		var hgt := rng.randf_range(40.0, 110.0)
		var rad := rng.randf_range(16.0, 36.0)
		var base := Vector3(sin(a) * r, -6.0, cos(a) * r)
		var col: Color = [Color(0.34, 0.24, 0.3), Color(0.5, 0.3, 0.24), Color(0.28, 0.22, 0.3)][i % 3]
		var m := Build.cyl(self, rad, hgt, Build.mat(col, 0.9), base + Vector3(0, hgt * 0.5, 0), Vector3.ZERO, rad * 0.8, 7)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 4 == 1:
			var spire := Build.box(self, Vector3(6, 50, 6), Foundry.m_brass(), base + Vector3(0, hgt + 20.0, 0), Vector3(0, a * 30.0, rng.randf_range(-8, 8)))
			spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var floor_plane := Build.box(self, Vector3(1400, 0.1, 1400), Build.mat(Color(0.3, 0.18, 0.16), 0.95), Vector3(0, -2.0, 0))
	floor_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Kaldra's broken ring across the sky, and a pale moon behind it
	_sky_ring = Node3D.new()
	add_child(_sky_ring)
	_sky_ring.position = Vector3(120, -60, -200)
	_sky_ring.rotation_degrees = Vector3(62, 18, 0)
	var ring_mat := Build.glow(Color(0.95, 0.75, 0.55, 0.7), 0.35)
	for k in 26:
		if k in [7, 8, 9, 17]:
			continue
		var a2 := k * TAU / 26.0
		var seg := Build.box(_sky_ring, Vector3(120, 6, 30), ring_mat, Vector3(cos(a2) * 620.0, 0, sin(a2) * 620.0), Vector3(0, -rad_to_deg(a2) + 90.0, 0))
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var moon := Build.sphere(self, 60.0, Build.glow(Color(0.8, 0.82, 0.95), 0.5), Vector3(-380, 320, -560), Vector3.ONE, 24)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Embers drifting on the wind round the player
	_embers = CPUParticles3D.new()
	_embers.amount = 90
	_embers.lifetime = 5.0
	_embers.preprocess = 5.0
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(26, 4, 26)
	_embers.direction = Vector3(1, 0.4, 0)
	_embers.spread = 40.0
	_embers.initial_velocity_min = 0.5
	_embers.initial_velocity_max = 1.4
	_embers.gravity = Vector3(0.3, 0.1, 0)
	_embers.scale_amount_min = 0.5
	_embers.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	_embers.mesh = q
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emat.albedo_color = Color(1.0, 0.6, 0.3)
	_embers.material_override = emat
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_embers)
	# Rocks, copper-leaf trees and Builder scrap
	var rocks := []
	var rock_body := StaticBody3D.new()
	add_child(rock_body)
	for i in 120:
		var x := rng.randf_range(-185, 185)
		var z := rng.randf_range(-185, 185)
		if not _clear_ground(x, z, 4.0, 3.0):
			continue
		var s := rng.randf_range(0.6, 2.4)
		var p := Foundry.point(x, z, -s * 0.3)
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
	Foliage.rocks(self, rocks, Color(0.55, 0.38, 0.34))
	for i in 110:
		var x2 := rng.randf_range(-182, 182)
		var z2 := rng.randf_range(-182, 182)
		if not _clear_ground(x2, z2, 4.0, 4.0):
			continue
		if not Foundry.on_plateau(Vector2(x2, z2)) or rng.randf() < 0.25:
			Foundry.tree(self, Foundry.point(x2, z2, -0.2), rng.randf_range(0.7, 1.3), rng)
	for i in 26:
		var p2 := Foundry.SCRAPFIELDS + Vector2(rng.randf_range(-34, 34), rng.randf_range(-30, 30))
		if not _clear_ground(p2.x, p2.y, 2.0, 2.5):
			continue
		Foundry.scrap(self, Foundry.point(p2.x, p2.y, -0.1), rng.randf_range(0.8, 1.6), rng)

func _clear_ground(x: float, z: float, zone_margin: float, path_margin: float) -> bool:
	var p := Vector2(x, z)
	if Foundry.in_zone(p, zone_margin) or Foundry.path_distance(p) < path_margin:
		return false
	if absf(z - Foundry.cliff_z(x)) < 6.0:
		return false
	if x > -14.0 and x < 66.0 and z > Foundry.cliff_z(x) and z < Foundry.cliff_z(x) + 16.0:
		return false
	for c in Foundry.COGS:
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
	var lp := Foundry.point(Foundry.LANDING.x, Foundry.LANDING.y)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	korr_ship = Tidelands.frigate(self, Foundry.point(Foundry.LANDING.x + 20.0, Foundry.LANDING.y + 6.0, -1.0), deg_to_rad(-20.0), 0.42)
	Build.label(korr_ship, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)
	for i in 4:
		var t := float(i) / 3.0
		var p := Vector2(-124, 122).lerp(Vector2(-96, 114), t)
		Foundry.lamp(self, Foundry.point(p.x + 3.0, p.y))

func _tw(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Foundry.point(Foundry.TOWN.x + dx, Foundry.TOWN.y + dz, lift)

func _build_town() -> void:
	Foundry.ring_arc(self, _tw(0, -6), 44.0, deg_to_rad(10.0))
	var homes := [
		["juno", -16.0, -14.0, Vector3(9, 5, 7), Color(0.75, 0.3, 0.2), "MARSHAL'S HALL"],
		["dex", 17.0, -10.0, Vector3(7, 4.5, 6), Color(0.55, 0.42, 0.9), "DEX'S GRAVWORKS"],
		["canteen", -22.0, 10.0, Vector3(8, 4, 6), Color(0.9, 0.62, 0.25), "THE SLAG & SPANNER"],
		["home1", 16.0, 16.0, Vector3(5, 3.5, 5), Color(0.4, 0.6, 0.55), ""],
		["home2", -2.0, 22.0, Vector3(5, 3.5, 5), Color(0.8, 0.45, 0.35), ""],
		["home3", 24.0, 3.0, Vector3(5, 3.5, 5), Color(0.6, 0.55, 0.35), ""],
	]
	for h in homes:
		var dx: float = h[1]
		var dz: float = h[2]
		doors[h[0]] = Foundry.shed(self, _tw(dx, dz), atan2(-dx, -dz), h[3], h[4], h[5])
	# The town square: a great Builder gear set upright as a monument, with a lantern in its hub
	var g := _tw(0, 0)
	var mon := StaticBody3D.new()
	add_child(mon)
	mon.global_position = g
	Build.cyl(mon, 3.4, 0.6, Foundry.m_stone_dark(), Vector3(0, 0.3, 0), Vector3.ZERO, -1.0, 12)
	var gear := Build.pivot(mon, Vector3(0, 4.4, 0))
	gear.name = "Gear"
	Build.torus(gear, 2.6, 3.4, Foundry.m_brass(), Vector3.ZERO, Vector3(90, 0, 0))
	for k in 10:
		var a := k * TAU / 10.0
		Build.box(gear, Vector3(0.9, 0.9, 0.5), Foundry.m_brass(), Vector3(cos(a) * 3.6, sin(a) * 3.6, 0), Vector3(0, 0, rad_to_deg(a)))
	Build.sphere(gear, 0.8, Build.glow(Color(1.0, 0.7, 0.35), 3.0), Vector3.ZERO, Vector3.ONE, 12)
	Build.collider_cyl(mon, 3.4, 1.0, Vector3(0, 0.5, 0))
	Build.collider_box(mon, Vector3(7.4, 7.4, 0.8), Vector3(0, 4.4, 0))
	Build.light(mon, Vector3(0, 4.4, 1.5), Color(1.0, 0.7, 0.35), 2.0, 16.0)
	Build.label(mon, "ANVILHOME", Vector3(0, 9.2, 0), Color(1.0, 0.85, 0.6), 64)
	_marker("town_square", g + Vector3.UP)
	for i in 14:
		var a2 := i * TAU / 14.0
		var lp := Vector2(sin(a2), cos(a2)) * 31.0
		if Foundry.path_distance(Foundry.TOWN + lp) < 5.0:
			continue
		Foundry.lamp(self, _tw(lp.x, lp.y))
	# Salvage stacked round the edges of town
	var rng := RandomNumberGenerator.new()
	rng.seed = 7474
	for k in 8:
		var a3 := rng.randf() * TAU
		var sp := Vector2(sin(a3), cos(a3)) * rng.randf_range(24.0, 30.0)
		if Foundry.path_distance(Foundry.TOWN + sp) < 4.0:
			continue
		Foundry.scrap(self, _tw(sp.x, sp.y, -0.1), rng.randf_range(0.7, 1.2), rng)
	_marker("town_gate", Foundry.point(Foundry.TOWN_GATE.x, Foundry.TOWN_GATE.y, 1.0))

func _build_anchors() -> void:
	for i in 3:
		var a: Vector2 = Foundry.ANCHORS[i]
		var node := ChargeNode.new()
		node.style = "grav"
		add_child(node)
		node.global_position = Foundry.point(a.x, a.y)
		var idx := i
		node.charged.connect(func(_n): _on_anchor_woken(idx))
		anchors.append(node)
	_marker("anchor", anchors[0].global_position + Vector3.UP * 7.0)

func _build_stair() -> void:
	var stone := Foundry.m_stone()
	var brass := Foundry.m_brass()
	var under := Foundry.m_grav()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7575
	for k in Foundry.STAIR_COUNT:
		var p := StaticBody3D.new()
		add_child(p)
		Build.box(p, Vector3(3.4, 0.6, 3.4), stone, Vector3.ZERO)
		Build.box(p, Vector3(3.5, 0.15, 3.5), brass, Vector3(0, 0.25, 0))
		var glow := Build.box(p, Vector3(2.4, 0.08, 2.4), under, Vector3(0, -0.34, 0))
		glow.name = "Glow"
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.collider_box(p, Vector3(3.4, 0.6, 3.4), Vector3.ZERO)
		p.set_meta("rest_rot", Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25)))
		plates.append(p)
	# The last step: a long brass-railed landing that reaches onto the Anvil
	var top := Foundry.stair_plate(Foundry.STAIR_COUNT - 1)
	var cz := Foundry.cliff_z(top.x)
	plank = StaticBody3D.new()
	add_child(plank)
	var length := (top.z - 1.7) - (cz - 5.0)
	plank.global_position = Vector3(top.x, Foundry.PLAT_H - 0.3, (top.z - 1.7 + cz - 5.0) * 0.5)
	Build.box(plank, Vector3(3.4, 0.6, length), stone, Vector3.ZERO)
	for side in [-1, 1]:
		Build.box(plank, Vector3(0.12, 1.0, length), brass, Vector3(1.6 * side, 0.8, 0))
	Build.collider_box(plank, Vector3(3.4, 0.6, length), Vector3.ZERO)
	Build.label(self, "THE SKY STAIR", Foundry.stair_base() + Vector3(0, 6.0, 0), Color(0.85, 0.75, 1.0), 64)
	Build.label(self, "THE SCARP", Foundry.point(-70, Foundry.cliff_z(-70) + 8.0, 10.0), Color(0.95, 0.75, 0.6), 72)
	_marker("stair_base", Foundry.stair_base() + Vector3.UP)
	_marker("stair_top", Foundry.stair_top() + Vector3.UP)

func _set_stair(on: bool, animate: bool) -> void:
	_stair_up = on
	for k in plates.size():
		var p := plates[k]
		var up := Foundry.stair_plate(k)
		var rest := Foundry.point(up.x, up.z + 3.0, 0.3)
		var rr: Vector3 = p.get_meta("rest_rot")
		var glow: MeshInstance3D = p.get_node("Glow")
		glow.visible = on
		if on and animate:
			p.global_position = rest
			p.rotation = rr
			var tw := p.create_tween()
			tw.tween_interval(0.12 * k)
			tw.tween_callback(func(): FX.ring(rest + Vector3.UP * 0.2, Color(0.72, 0.55, 1.0), 2.5, 0.3))
			tw.tween_property(p, "global_position", up, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(p, "rotation", Vector3.ZERO, 1.4)
		elif on:
			p.global_position = up
			p.rotation = Vector3.ZERO
		else:
			p.global_position = rest
			p.rotation = rr
	plank.visible = on
	plank.collision_layer = 1 if on else 0

func _build_cogs() -> void:
	for i in Foundry.COGS.size():
		var c2: Vector2 = Foundry.COGS[i]
		var root := Foundry.cog(self, Foundry.point(c2.x, c2.y))
		cogs.append(root)
		var idx := i
		Interactable.create(self, root.global_position + Vector3.UP * 0.6, "Take the Builder cog", func(): _take_cog(idx), 2.6, func():
			return Game.at_stage("spare_parts", 0) and not Game.flags.has("cog_%d" % idx))
	_marker("cog", cogs[0].global_position + Vector3.UP * 2.0)
	_marker("scrapfields", Foundry.point(Foundry.SCRAPFIELDS.x, Foundry.SCRAPFIELDS.y, 1.0))

func _yd(dx: float, dz: float, lift := 0.0) -> Vector3:
	return Foundry.point(Foundry.YARD.x + dx, Foundry.YARD.y + dz, lift)

func _build_yard() -> void:
	for k in 3:
		Foundry.pad(self, _yd(-12.0 + k * 12.0, -10.0), 5.0)
	Foundry.dropship(self, _yd(-12, -10, 0.3), deg_to_rad(20.0), 0.9)
	Foundry.dropship(self, _yd(12, -10, 0.3), deg_to_rad(-15.0), 0.9)
	_marker("yard_pad", _yd(0, -10, 0.5))
	var tower := Build.solid_box(self, Vector3(7, 12, 7), Foundry.m_steel(), _yd(-18, 8, 6.0))
	Build.box(tower, Vector3(7.2, 1.0, 7.2), Foundry.m_krell(), Vector3(0, 3.0, 0))
	Build.box(tower, Vector3(8.0, 2.6, 8.0), Build.glow(Color(0.5, 0.85, 1.0, 0.8), 1.2), Vector3(0, 7.2, 0))
	Build.label(self, "KRELL BOARD  -  LANE EXTRACTION, KALDRA", _yd(-18, 14, 15.0), Color(1.0, 0.8, 0.3), 56)
	# The flak guns that keep the Kestrel out of the sky
	for k in 3:
		var gp := _yd(10.0 + k * 7.0, 10.0)
		var gun := Build.solid_box(self, Vector3(3.2, 1.8, 3.2), Foundry.m_steel(), gp + Vector3(0, 0.9, 0))
		Build.box(gun, Vector3(3.3, 0.4, 3.3), Foundry.m_krell(), Vector3(0, 0.7, 0))
		for side in [-1, 1]:
			var barrel := Build.cyl(self, 0.25, 5.0, Foundry.m_dark(), gp + Vector3(0.5 * side, 3.0, 0), Vector3(-55, 20.0 * k, 0), -1.0, 8)
			barrel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Build.label(self, "FLAK BATTERY", _yd(17, 10, 7.0), Color(1.0, 0.8, 0.3), 48)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7676
	for i in 10:
		Tidelands.crate(self, _yd(rng.randf_range(-20, 20), rng.randf_range(-4, 14)), rng.randf() * 90.0)
	for side in [-1, 1]:
		Glacier.floodlight(self, _yd(side * 22.0, 16.0), PI)
	_marker("yard", _yd(0, 4, 1.0))

func _build_harvesters() -> void:
	for i in 3:
		var c: Vector2 = Foundry.HARVESTERS[i]
		var base := Foundry.point(c.x, c.y)
		# A Krell drill rig bored into the bedrock, with the lane-engine core it's cutting out
		for k in 3:
			var a := k * TAU / 3.0
			Build.cyl(self, 0.3, 11.0, Foundry.m_steel(), base + Vector3(cos(a) * 3.6, 5.0, sin(a) * 3.6), Vector3(rad_to_deg(sin(a)) * 0.35, 0, -rad_to_deg(cos(a)) * 0.35), -1.0, 6)
		Build.box(self, Vector3(3.0, 1.4, 3.0), Foundry.m_krell(), base + Vector3(0, 10.0, 0))
		Build.cyl(self, 0.35, 8.0, Foundry.m_dark(), base + Vector3(0, 6.0, 0))
		Build.sphere(self, 1.2, Foundry.m_grav(), base + Vector3(4.5, 0.8, 0), Vector3(1, 0.6, 1), 10)
		var g := ShieldGenerator.new()
		g.label_text = "LANE HARVESTER"
		g.max_hp = 300.0
		g.hp = 300.0
		add_child(g)
		g.global_position = base + Vector3(0, 0, 3.0)
		var idx := i
		g.destroyed.connect(func(_g): _on_harvester_down(idx))
		harvesters.append(g)
	_marker("harvester", harvesters[0].global_position + Vector3.UP * 4.0)

func _build_scrapheap() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7777
	var c := Foundry.SCRAPHEAP
	for i in 18:
		var a := rng.randf() * TAU
		var r := rng.randf_range(8.0, 15.0)
		Foundry.scrap(self, Foundry.point(c.x + sin(a) * r, c.y + cos(a) * r, -0.1), rng.randf_range(1.2, 2.2), rng)
	Build.label(self, "THE SCRAP HEAP", Foundry.point(c.x, c.y, 8.0), Color(1.0, 0.75, 0.5), 56)
	_marker("scrapheap", Foundry.point(c.x, c.y, 1.0))

func _fp(lift := 0.0) -> Vector3:
	return Vector3(Foundry.FORGE.x, Foundry.PLAT_H + lift, Foundry.FORGE.y)

func _build_forge() -> void:
	var c := _fp()
	Build.torus(self, Foundry.ARENA_R - 0.6, Foundry.ARENA_R, Foundry.m_brass(), c + Vector3(0, 0.05, 0))
	for k in 3:
		Build.torus(self, 6.0 + k * 6.5, 6.3 + k * 6.5, Build.mat(Color(0.5, 0.36, 0.22), 0.5, 0.6), c + Vector3(0, 0.04, 0))
	# The slag pit the Titan stands in
	var pit := c + Vector3(0, 0, -(Foundry.ARENA_R - 6.0))
	var slag := Build.cyl(self, 7.5, 0.2, Foundry.m_slag(), pit + Vector3(0, 0.08, 0), Vector3.ZERO, -1.0, 28)
	slag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(self, 7.4, 8.0, Foundry.m_stone_dark(), pit + Vector3(0, 0.15, 0))
	Build.light(self, pit + Vector3(0, 2.0, 0), Color(1.0, 0.5, 0.2), 3.0, 18.0)
	# Brazier pillars round the floor
	for i in 6:
		var a := PI * 0.1 + i * TAU / 6.0
		var pp := c + Vector3(sin(a) * (Foundry.ARENA_R - 3.0), 0, cos(a) * (Foundry.ARENA_R - 3.0))
		if pp.distance_to(pit) < 10.0:
			continue
		var py := Build.solid_box(self, Vector3(1.6, 4.0, 1.6), Foundry.m_stone(), pp + Vector3(0, 2.0, 0))
		Build.box(py, Vector3(1.9, 0.4, 1.9), Foundry.m_brass(), Vector3(0, 2.1, 0))
		Build.sphere(py, 0.55, Foundry.m_ember(), Vector3(0, 2.6, 0), Vector3(1, 0.6, 1), 10)
		Build.light(py, Vector3(0, 3.0, 0), Color(1.0, 0.55, 0.25), 1.4, 9.0)
	# The gate: two Builder stone leaves that only a grav well can drag apart
	var gp := Foundry.point(Foundry.FORGE_GATE.x, Foundry.FORGE_GATE.y)
	for side in [-1, 1]:
		var post := Build.solid_box(self, Vector3(2.0, 11.0, 2.0), Foundry.m_stone_dark(), gp + Vector3(6.4 * side, 5.5, 0))
		Build.box(post, Vector3(2.2, 0.6, 2.2), Foundry.m_brass(), Vector3(0, 5.6, 0))
	Build.box(self, Vector3(15.0, 1.4, 2.2), Foundry.m_stone_dark(), gp + Vector3(0, 11.4, 0))
	forge_door = GravDoor.new()
	add_child(forge_door)
	forge_door.global_position = gp
	forge_door.collision_layer = 1
	forge_door.opened.connect(_on_forge_door_opened)
	for side in [-1, 1]:
		var leaf := Build.pivot(forge_door, Vector3(2.7 * side, 0, 0))
		Build.box(leaf, Vector3(5.2, 10.0, 1.2), Foundry.m_stone(), Vector3(0, 5.0, 0))
		Build.box(leaf, Vector3(5.3, 0.4, 1.3), Foundry.m_brass(), Vector3(0, 3.0, 0))
		Build.box(leaf, Vector3(5.3, 0.4, 1.3), Foundry.m_brass(), Vector3(0, 7.0, 0))
		var rune := Build.box(leaf, Vector3(0.4, 6.0, 0.1), Foundry.m_grav(), Vector3(-2.2 * side, 5.0, 0.62))
		rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		forge_door.leaves.append(leaf)
	Build.collider_box(forge_door, Vector3(10.6, 10.0, 1.4), Vector3(0, 5.0, 0))
	Build.label(self, "THE GREAT FORGE", gp + Vector3(0, 13.6, 0), Color(1.0, 0.8, 0.5), 64)
	_marker("forge_gate", gp + Vector3(0, 1.0, 5.0))
	_marker("forge", c + Vector3(0, 1.0, Foundry.ARENA_R - 2.0))

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = doors[key]
	var c := _tw(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.3
	p.y = Foundry.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _build_npcs() -> void:
	var at: Array
	at = _door_npc("juno", 3.0)
	npcs["juno"] = NPC.create(self, "juno", "Marshal Juno Okafor", "Marshal of Anvilhome", at[0], at[1],
		_style(Color(0.38, 0.26, 0.2), Color(0.08, 0.06, 0.05), "bun", Color(0.5, 0.2, 0.15), Color(0.82, 0.6, 0.3), Color(0.2, 0.17, 0.16), {"pauldrons": true, "plate": Color(0.82, 0.6, 0.3), "boots": Color(0.2, 0.14, 0.1), "scale": 1.08}), _talk_juno)
	at = _door_npc("dex", 2.4)
	npcs["dex"] = NPC.create(self, "dex", "Dex Marrow", "Gravity tinkerer", at[0], at[1],
		_style(Color(0.9, 0.74, 0.62), Color(0.75, 0.35, 0.15), "short", Color(0.24, 0.42, 0.44), Color(0.85, 0.6, 0.3), Color(0.22, 0.32, 0.34), {"hat": "goggles", "gloves": Color(0.5, 0.35, 0.2), "scale": 0.95}), _talk_dex)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", ship_root.global_position + Vector3(4, 0, -6), 180.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Ex-Krell", korr_ship.global_position + Vector3(-6, 0, 4), 200.0, _korr_style(), _talk_korr)
	_korr_at("landing")
	for id in ["juno", "dex", "ilsa", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["juno"].marker_check = func():
		if Game.at_stage("foundry_fall", 1): return "!"
		if Game.is_quest_done("foundry_fall") and not Game.quests.has("grinder"): return "!"
		if Game.at_stage("grinder", 1): return "?"
		return ""
	npcs["dex"].marker_check = func():
		if Game.at_stage("heavy_lifting", 0): return "!"
		if Game.weapons.has("grav") and not Game.quests.has("spare_parts"): return "!"
		if Game.at_stage("spare_parts", 1): return "?"
		return ""
	npcs["korr"].marker_check = func(): return "!" if Game.at_stage("board_meeting", 2) else ""
	npcs["ilsa"].marker_check = func(): return "!" if Game.at_stage("great_forge", 2) else ""
	var folk := [
		["Hollis", Color(0.55, 0.4, 0.3), -8.0, 12.0, "Forty years salvaging the Ring and I've never seen a Builder. Seen their rubbish, though. Lovely rubbish."],
		["Tamsin Reyes", Color(0.3, 0.5, 0.55), 8.0, -4.0, "The Board's flak shot down our supply runner. Juno says we don't shoot back. Juno's never been hungry."],
		["Old Brannoch", Color(0.6, 0.55, 0.4), 10.0, 6.0, "The Stair used to float, you know. Before the Krell switched the anchors off. My granddad rode it every morning."],
		["Pim", Color(0.75, 0.4, 0.3), -12.0, -2.0, "Golems don't bite. They stomp. It's worse. Biting's quicker."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[4]
		var style := _style(Color(0.6, 0.45, 0.35) if nm == "Hollis" else Color(0.86, 0.7, 0.58), Color(0.12, 0.09, 0.07), ["short", "long", "bun"][randi() % 3], f[1], Color(0.82, 0.6, 0.3), Color(0.25, 0.22, 0.2), {"hat": ["", "cap", "goggles"][randi() % 3]})
		var npc := NPC.create(self, nm.to_lower().replace(" ", "_"), nm, "", _tw(f[2], f[3]), randf() * 360.0, style, func():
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
		"town":
			var at := _door_npc("juno", -3.0)
			_move_npc("ilsa", at[0], at[1])
		"gate":
			_move_npc("ilsa", Foundry.point(Foundry.FORGE_GATE.x + 4.0, Foundry.FORGE_GATE.y + 8.0), 180.0)
		"arena":
			_move_npc("ilsa", _fp() + Vector3(-5.0, 0, 6.0), 180.0)
		_:
			_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)

func _korr_at(where: String) -> void:
	match where:
		"yard":
			_move_npc("korr", _yd(2.0, -2.0), 180.0)
		"gate":
			_move_npc("korr", Foundry.point(Foundry.FORGE_GATE.x - 4.0, Foundry.FORGE_GATE.y + 8.0), 180.0)
		"arena":
			_move_npc("korr", _fp() + Vector3(4.0, 0, 7.0), 200.0)
		_:
			_move_npc("korr", Foundry.point(Foundry.LANDING.x + 10.0, Foundry.LANDING.y - 2.0), 200.0)

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		# The Lowlands: Krell patrols and feral golems
		["scrapper", Vector2(-138, 58), false], ["scrapper", Vector2(-160, 60), false], ["golem", Vector2(-146, 30), false],
		["golem", Vector2(-6, 64), false], ["hornet", Vector2(-20, 44), false], ["scrapper", Vector2(4, 46), false],
		["trooper", Vector2(84, 112), false], ["golem", Vector2(104, 92), false], ["hornet", Vector2(90, 120), false],
		["golem", Vector2(124, 52), false], ["golem", Vector2(142, 80), true], ["scrapper", Vector2(132, 66), false],
		["trooper", Vector2(48, 2), false], ["trooper", Vector2(30, -2), false], ["hornet", Vector2(40, 10), false],
		# The Anvil: the road to the yard, the harvesters and the forge approach
		["trooper", Vector2(-8, -48), false], ["aegis", Vector2(8, -58), false], ["hornet", Vector2(0, -54), false],
		["aegis", Vector2(98, -70), false], ["trooper", Vector2(110, -56), false],
		["trooper", Vector2(46, -118), false], ["hornet", Vector2(34, -128), false], ["golem", Vector2(50, -132), false],
		["aegis", Vector2(112, -120), false], ["trooper", Vector2(124, -136), false], ["hornet", Vector2(118, -112), false],
		["golem", Vector2(-50, -84), false], ["aegis", Vector2(-70, -86), false], ["golem", Vector2(-62, -80), true],
	]
	for s in packs:
		var p2: Vector2 = s[1]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var nm := ""
		if s[2]:
			nm = "Ironbound Golem" if s[0] == "golem" else ""
		var e := Enemy.create(s[0], Foundry.point(p2.x, p2.y, lift), s[2], nm)
		e.aggro_range = 18.0
		add_child(e)
	if not Game.flags.has("grinder_dead"):
		var c := Foundry.SCRAPHEAP
		var gr := Enemy.create("golem", Foundry.point(c.x, c.y, 0.6), true, "The Grinder")
		gr.max_hp *= 2.2
		gr.hp = gr.max_hp
		gr.scale = Vector3.ONE * 1.6
		gr.aggro_range = 20.0
		add_child(gr)
		gr.defeated.connect(_on_grinder_down)
		markers["grinder"] = gr
		for o in [Vector2(-7, 5), Vector2(7, 5), Vector2(0, -8)]:
			var g := Enemy.create("golem", Foundry.point(c.x + o.x, c.y + o.y, 0.4))
			g.aggro_range = 20.0
			add_child(g)
	if not (Game.is_quest_done("board_meeting") or Game.quest_stage("board_meeting") >= 2 or Game.flags.has("yard_clear")):
		_spawn_garrison()
	if not Game.is_quest_done("great_forge") and Game.quest_stage("great_forge") <= 1:
		_spawn_titan(false)
	else:
		_spawn_titan(true)

func _spawn_garrison() -> void:
	var garrison := [
		["trooper", Vector3(-6, 0, 8), false], ["aegis", Vector3(6, 0, 10), false], ["trooper", Vector3(12, 0, 2), false],
		["scrapper", Vector3(0, 0, 2), false], ["hornet", Vector3(4, 5, 4), false], ["aegis", Vector3(-12, 0, 4), false],
		["golem", Vector3(-4, 0, -4), false], ["bruiser", Vector3(2, 0, 12), true],
	]
	_yard_alive.clear()
	for g in garrison:
		var off: Vector3 = g[1]
		var p := _yd(off.x, off.z, 0.4 if g[0] != "hornet" else 5.0)
		var e := Enemy.create(g[0], p, g[2], "Yardmaster Brandt" if g[2] else "")
		e.aggro_range = 22.0
		add_child(e)
		e.defeated.connect(_on_yard_enemy_down)
		_yard_alive.append(e)

func _spawn_titan(freed: bool) -> void:
	titan = ForgeTitan.new()
	titan.arena_center = _fp()
	titan.floor_y = Foundry.PLAT_H
	titan.arena_radius = Foundry.ARENA_R
	add_child(titan)
	if freed:
		titan.rest_freed()
		return
	titan.defeated.connect(_on_titan_defeated)
	titan.phase_changed.connect(_on_titan_phase)
	titan.call_reinforcements.connect(_on_titan_reinforcements)
	markers["titan"] = _marker("titan_spot", titan.titan_position())

func _build_pickups() -> void:
	var pads_at := {
		"pad_k_landing": Foundry.point(-112, 128, 0.6), "pad_k_town": _tw(-6, -18, 0.6),
		"pad_k_yard": _yd(-4, 6, 0.6), "pad_k_forge": Foundry.point(Foundry.FORGE_GATE.x + 5.0, Foundry.FORGE_GATE.y + 10.0, 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for i in 3:
		var a: Vector2 = Foundry.ANCHORS[i]
		Pickup.place(self, Foundry.point(a.x + 5.0, a.y + 4.0, 0.6), "health", 25)
	for s in [[Vector2(-70, 70), "bolts"], [Vector2(-10, 80), "health"], [Vector2(40, 96), "bolts"], [Vector2(110, 70), "health"],
			[Vector2(60, 14), "health"], [Vector2(-6, -40), "health"], [Vector2(40, -70), "bolts"], [Vector2(96, -100), "health"], [Vector2(-40, -78), "bolts"], [Vector2(140, -40), "health"]]:
		Pickup.place(self, Foundry.point(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)
	for k in 4:
		var a2 := PI * 0.25 + k * TAU / 4.0
		var r := Foundry.ARENA_R - 4.0
		var pp := _fp(0.6) + Vector3(sin(a2) * r, 0, cos(a2) * r)
		if pp.z < Foundry.FORGE.y - Foundry.ARENA_R + 14.0:
			continue
		Pickup.place(self, pp, "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := Foundry.point(Foundry.LANDING.x, Foundry.LANDING.y - 11.0, 0.5)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_k"):
		var cp: Array = Game.flags["checkpoint_k"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Foundry.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "DEX'S GRAVWORKS"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["town_gate"].global_position, 12.0, _on_reach_town],
		[markers["stair_top"].global_position, 9.0, _on_reach_stair_top],
		[markers["stair_base"].global_position, 10.0, _on_see_stair],
		[markers["yard"].global_position, 28.0, _on_near_yard],
		[_fp(), 20.0, _on_enter_forge],
		[markers["forge_gate"].global_position, 10.0, _on_reach_gate],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing site", Foundry.LANDING], ["Anvilhome", Foundry.TOWN], ["Scrapfields", Foundry.SCRAPFIELDS],
		["Sky Stair", Vector2(Foundry.STAIR_X0 - 20.0, Foundry.cliff_z(Foundry.STAIR_X0 - 20.0) + 4.0)], ["Harvest yard", Foundry.YARD],
		["Scrap heap", Foundry.SCRAPHEAP], ["The Great Forge", Foundry.FORGE]]
	return {"title": "KALDRA  -  THE FOUNDRY", "half": Foundry.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Foundry.height_at(x, z)
	var c := Foundry.ground_color(x, z, h, Foundry.path_distance(Vector2(x, z)))
	if Foundry.on_plateau(Vector2(x, z)):
		c = c.lightened(0.12)
	return c.darkened(clampf((h - (Foundry.PLAT_H if Foundry.on_plateau(Vector2(x, z)) else Foundry.LOW_H) - 4.0) / 40.0, 0.0, 0.35))

# ================================================================== state
func _restore_state() -> void:
	var woken := 0
	for i in 3:
		if Game.flags.has("anchor_%d" % i):
			anchors[i].set_lit(true)
			woken += 1
		if Game.flags.has("harvester_%d" % i):
			harvesters[i].set_broken(true)
	for i in Foundry.COGS.size():
		if Game.flags.has("cog_%d" % i):
			cogs[i].visible = false
	_set_stair(woken >= 3, false)
	if Game.flags.has("forge_door"):
		forge_door.open_door(false)
	if Game.at_stage("board_meeting", 1) and Game.flags.has("yard_clear"):
		Game.advance_quest("board_meeting")
	var past_boss := Game.is_quest_done("great_forge") or Game.quest_stage("great_forge") >= 2
	if past_boss and not (Game.is_quest_done("great_forge") or Game.quest_stage("great_forge") >= 3):
		_korr_at("arena")
		_ilsa_at("arena")
	elif past_boss:
		_korr_at("landing")
		_ilsa_at("ship")
	elif Game.is_quest_done("board_meeting") or Game.quests.has("great_forge"):
		_korr_at("gate")
		_ilsa_at("gate")
	elif Game.quest_stage("board_meeting") >= 2:
		_korr_at("yard")
		_ilsa_at("town")
	elif Game.quests.has("heavy_lifting") or Game.quest_stage("foundry_fall") >= 1:
		_ilsa_at("town")
	var w := "grav" if Game.weapons.has("grav") else ("prism" if Game.weapons.has("prism") else ("frost" if Game.weapons.has("frost") else ""))
	player.equip(w)

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_k"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_embers.global_position = player.global_position + Vector3(0, 0.5, 0)
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
		_check_area()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.dead and not _fight and not _on_stair():
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	_sky_ring.rotate_object_local(Vector3.UP, delta * 0.002)
	for c in cogs:
		if c.visible:
			c.get_node("Spin").rotation.y += delta * 1.5
	if _stair_up:
		var tt := Time.get_ticks_msec() * 0.001
		for k in plates.size():
			var g: MeshInstance3D = plates[k].get_node("Glow")
			g.scale = Vector3.ONE * (1.0 + sin(tt * 3.0 + k * 0.5) * 0.08)
	if player.global_position.y < -40.0 and not player.dead:
		player.recover_from_fall(checkpoint, checkpoint_yaw)

func _on_stair() -> bool:
	var p := player.global_position
	return p.y > Foundry.LOW_H + 3.0 and p.y < Foundry.PLAT_H - 0.5 and absf(p.z - Foundry.cliff_z(p.x)) < 8.0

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
	if p2.distance_to(Foundry.FORGE) < Foundry.ARENA_R + 2.0 and p.y > Foundry.PLAT_H - 4.0:
		id = "forge"
	elif p2.distance_to(Foundry.YARD) < 30.0 and p.y > Foundry.PLAT_H - 4.0:
		id = "yard"
	elif p2.distance_to(Foundry.SCRAPHEAP) < 18.0 and p.y > Foundry.PLAT_H - 4.0:
		id = "heap"
	elif p2.distance_to(Foundry.TOWN) < 32.0:
		id = "town"
	elif p2.distance_to(Foundry.LANDING) < 20.0:
		id = "landing"
	elif p2.distance_to(Foundry.SCRAPFIELDS) < 36.0:
		id = "fields"
	elif _on_stair():
		id = "stair"
	elif Foundry.on_plateau(p2) and p.y > Foundry.PLAT_H - 4.0:
		id = "anvil"
	if id != "" and id != _area:
		_area = id
		var names := {"forge": "THE GREAT FORGE", "yard": "KRELL HARVEST YARD", "heap": "THE SCRAP HEAP", "town": "ANVILHOME\nTown of the Long Fall",
			"landing": "LANDING SITE\nKaldra", "fields": "THE SCRAPFIELDS", "stair": "THE SKY STAIR", "anvil": "THE ANVIL"}
		if not _fight:
			hud.show_area(names[id])
	elif id == "":
		_area = ""

func _update_dynamic_markers() -> void:
	for i in 3:
		if not anchors[i].lit:
			markers["anchor"].global_position = anchors[i].global_position + Vector3.UP * 7.0
			break
	for i in 3:
		if not harvesters[i].broken:
			markers["harvester"].global_position = harvesters[i].global_position + Vector3.UP * 4.0
			break
	for i in Foundry.COGS.size():
		if not Game.flags.has("cog_%d" % i):
			markers["cog"].global_position = cogs[i].global_position + Vector3.UP * 2.0
			break
	if titan and is_instance_valid(titan) and markers.has("titan"):
		var cl: Array = titan.clamp_positions()
		if titan.exposed or cl.is_empty():
			markers["titan"].global_position = titan.core_position() + Vector3.UP * 2.5
		else:
			markers["titan"].global_position = cl[0] + Vector3.UP * 2.0

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["kaldra_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 7\nTHE BUILDERS")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("KALDRA\nThe Foundry")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "We're down. Flak over the plateau nearly took the paint off. I liked that paint."],
		["Korr", "(climbing out of the Verdict) That flak's Krell Board issue. Not navy - Board. That's Crane's personal guard. Odessa Crane, Chairwoman."],
		["Ilsa", "Look at the sky, Jax. That ring - it's Builder work, and half of it's fallen. The town's built inside the bit that landed."],
		["Jax", "And the cliff?"],
		["Pip", "Twenty-two metres of very rude rock. Everything the Board wants is on top of it. Everything we want is probably on top of it too."],
		["Jax", "Then we go and ask the locals how they get up there. Korr - watch the ships."],
		["Korr", "Watching. Don't start a war without me, Vega."],
	], func():
		Game.quest_updated.emit("foundry_fall")
		Game.notify.emit("Foundry golems are stone-hided: lift them off their feet first, then hit them.", Color(1.0, 0.7, 0.45))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.at_stage("great_forge", 3) or Game.is_quest_done("great_forge"):
		if not Game.quests.has("off_the_edge"):
			opts.append(["Lift off. Follow the map.", _launch_kaldra])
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
	opts.append(["Fly back to Oriel.", func(): _travel("oriel")])
	opts.append(["Fly back to Embrys.", func(): _travel("embrys")])
	opts.append(["Fly back to Solenne.", func(): _travel("solenne")])
	opts.append(["Fly back to Tessaly.", func(): _travel("tessaly")])
	opts.append(["Fly back to Port Halcyon.", func(): _travel("halcyon")])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("great_forge", 3) else "The Board's flak is scrap, Ilsa's got the map, and Korr's warming up the Verdict. Ready when you are."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(Foundry.point(Foundry.LANDING.x, Foundry.LANDING.y - 11.0, 0.5), PI)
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

func _launch_kaldra() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("great_forge"):
		Game.advance_quest("great_forge")
	Game.location = "space"
	Game.flags["flight_leg"] = "kaldra"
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

# ================================================================== Foundry Fall
func _on_reach_town() -> void:
	if not Game.at_stage("foundry_fall", 0) or dialogue.active:
		return
	_set_checkpoint(markers["town_gate"].global_position + Vector3.UP * 0.3, PI * 0.75)
	Game.advance_quest("foundry_fall")
	_ilsa_at("town")
	Game.say("Juno", "(from the hall steps) Strangers with a working ship. Either you're very lucky or you're Board. Get over here and tell me which.")

func _talk_juno() -> void:
	if Game.at_stage("foundry_fall", 1):
		_talk([
			["Juno", "Juno Okafor, Marshal of Anvilhome. Salvage town. We pick up what the Builders dropped and we don't ask the Board's permission."],
			["Jax", "Jax Vega, courier. We followed a heading here from Oriel. The Cradle sent us."],
			["Juno", "...You've talked to a Builder machine. And it talked back. Huh. My granddad said that happened, once. Nobody believed him either."],
			["Ilsa", "Marshal - what's on top of the cliff?"],
			["Juno", "The Anvil. The Great Forge, where the Builders cast the lanes. And now the Board's harvest yard, cutting lane engines out of the bedrock and shipping them off-world."],
			["Juno", "Every engine they take, a lane somewhere goes quiet. Ours went last month. Supply runner never came."],
			["Jax", "How do I get up there?"],
			["Juno", "The Sky Stair. Stone plates, floating on gravity anchors. The Krell switched the anchors off so we couldn't follow them up."],
			["Juno", "Dex might have something. Dex always has something. Workshop's across the square - the one that hums."],
		], func(): Game.advance_quest("foundry_fall"))
		return
	if Game.is_quest_done("foundry_fall") and not Game.quests.has("grinder"):
		_talk([
			["Juno", "One more thing, courier. There's a construct up on the Anvil, east edge, in the scrap heap. Big. Salvagers call it the Grinder."],
			["Juno", "It took three crews last year. The Board doesn't care - it only eats us. I've got a bounty posted that nobody's been daft enough to collect."],
			["Jax", "I'm exactly that daft."],
			["Juno", "I'd hoped so."],
		], func():
			Game.start_quest("grinder")
			if Game.flags.has("grinder_dead"):
				Game.advance_quest("grinder"))
		return
	if Game.at_stage("grinder", 1):
		_talk([
			["Juno", "The Grinder's done? You're sure? ...Hollis! Ring the gear! Ring it!"],
			["Juno", "Bounty's yours. Every credit. And if you ever need a crew, Anvilhome owes you one."],
		], func(): Game.advance_quest("grinder"))
		return
	if Game.at_stage("great_forge", 3) or Game.is_quest_done("great_forge"):
		_talk([["Juno", ["The Titan's walking the Forge floor. Slowly. Carefully. Like it's checking nothing broke while it was asleep.", "The lane's back. Supply runner landed this morning. Hollis cried. Don't tell him I told you.", "You're always welcome in Anvilhome, courier. Bring that robot. The children like it."].pick_random()]])
		return
	_talk([["Juno", ["The Stair starts at the foot of the Scarp, east of the old road. Wake the anchors and it'll rise.", "We don't shoot at the Board. Not because we can't. Because they'd come back with more.", "The golems? Builder work-machines. Lost their minds when the Board shut the Forge down. Don't stand still near one."].pick_random()]])

# ================================================================== Heavy Lifting
func _talk_dex() -> void:
	if Game.at_stage("heavy_lifting", 0):
		_talk([
			["Dex", "Oh! Customers! Real ones! Don't touch that. Or that. That one's fine. No it isn't."],
			["Dex", "Juno sent you? Then you want this. The Grav Sling. I built it out of an anchor core and a lot of swearing."],
			["Jax", "What does it do?"],
			["Dex", "Throws a ball of very heavy nothing. Where it lands, it opens a gravity well - drags everything in, holds it up in the air, then the well collapses with a bang."],
			["Dex", "That bang is a gravity pulse. The anchors on the Stair run on gravity pulses. Drop a well right on an anchor block and it should wake up."],
			["Dex", "Also works on golems. Lift 'em off their feet and they're just very expensive piñatas. Key 9. One well at a time - it needs to recharge."],
		], func():
			Game.give_weapon("grav")
			player.equip("grav")
			player._update_weapon_visibility()
			Sfx.play("pickup")
			Game.notify.emit("Got the Grav Sling  (9)  -  fire a gravity well that lifts enemies and moves Builder machinery", Color(0.72, 0.55, 1.0))
			Game.advance_quest("heavy_lifting")
			var have := 0
			for k in 3:
				if Game.flags.has("anchor_%d" % k):
					have += 1
			if have > 0:
				Game.quests["heavy_lifting"]["counter"] = have
				if have >= 3:
					Game.advance_quest("heavy_lifting"))
		return
	if Game.weapons.has("grav") and not Game.quests.has("spare_parts"):
		_talk([
			["Dex", "Hey - courier. The Sling. It could pull harder, if I had Builder cogs. Real ones, with the violet hub. The Scrapfields east of town are full of them, if the golems let you look."],
			["Dex", "Bring me five and I'll make it sing. Well. Hum louder."],
			["Jax", "Five cogs. Got it."],
		], func():
			Game.start_quest("spare_parts")
			var have := 0
			for k in Foundry.COGS.size():
				if Game.flags.has("cog_%d" % k):
					have += 1
			Game.quests["spare_parts"]["counter"] = have
			if have >= Foundry.COGS.size():
				Game.advance_quest("spare_parts"))
		return
	if Game.at_stage("spare_parts", 1):
		_talk([
			["Dex", "Five! Look at them. Still warm. Hold still - this'll only take a second -"],
			["Dex", "(a loud bang from the back of the shop) - done! Deeper well, wider pull, and it only smokes a little bit now."],
		], func():
			Game.advance_quest("spare_parts")
			Game.upgrades["grav"] = mini(Game.upgrades.get("grav", 0) + 1, 3)
			Game.notify.emit("Grav Sling upgraded: Deep Well rank %d" % Game.upgrades["grav"], Color(0.72, 0.55, 1.0)))
		return
	_talk([
		["Dex", ["Welcome to the Gravworks! Everything's for sale except the floor. The floor's load-bearing.", "If anything in here starts floating, walk away calmly. Then run.", "The Builders made gravity look easy. It isn't. I've got the scars."].pick_random()],
		_choice([
			["Show me what you've got.", func(): menus.open("shop")],
			["Just looking.", func(): pass],
		]),
	])

func _on_anchor_woken(i: int) -> void:
	Game.flags["anchor_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("heavy_lifting", 1):
		Game.add_quest_counter("heavy_lifting")
	var have := 0
	for k in 3:
		if Game.flags.has("anchor_%d" % k):
			have += 1
	Game.notify.emit("Gravity anchor woken  (%d / 3)" % have, Color(0.8, 0.65, 1.0))
	if have >= 3:
		_set_stair(true, true)
		Sfx.play("engine", 0.0, 0.4)
		Game.say("Pip", "All three anchors! Jax - the Stair's lifting! Sixteen plates, straight up the Scarp. Very safe. Probably. Don't look down.")
	else:
		Game.say("Pip", ["One anchor up! It's humming at the others.", "Two! I can feel the Stair plates twitching from here."][have - 1])

func _on_see_stair() -> void:
	if Game.flags.has("stair_seen") or _stair_up:
		return
	Game.flags["stair_seen"] = true
	Game.say("Pip", "That's the Sky Stair - well, the bits of it. They're lying in the moss like dropped plates. The anchors hold them up.")

func _on_reach_stair_top() -> void:
	if not Game.at_stage("heavy_lifting", 2) or dialogue.active:
		return
	_set_checkpoint(markers["stair_top"].global_position + Vector3.UP * 0.3, PI)
	Game.advance_quest("heavy_lifting")
	Game.say("Korr", "(over comms) You're on the Anvil. I see three harvester rigs from orbit - drilling right into the bedrock. Break them, then hit the yard.")

# ================================================================== Board Meeting
func _on_harvester_down(i: int) -> void:
	Game.flags["harvester_%d" % i] = true
	Sfx.play("objective")
	if Game.at_stage("board_meeting", 0):
		Game.add_quest_counter("board_meeting")
	var have := 0
	for k in 3:
		if Game.flags.has("harvester_%d" % k):
			have += 1
	Game.notify.emit("Lane harvester destroyed  (%d / 3)" % have, Color(1.0, 0.75, 0.4))
	if have >= 3:
		Game.say("Pip", "That's the last harvester! The lane engines are still in the rock. Crane's going to be livid. In a very calm way.")
	if Game.at_stage("board_meeting", 1) and _alive_yard() == 0:
		_yard_cleared()

func _on_near_yard() -> void:
	if Game.flags.has("yard_alarm") or _alive_yard() == 0:
		return
	if player.global_position.y < Foundry.PLAT_H - 4.0:
		return
	Game.flags["yard_alarm"] = true
	Sfx.set_music("battle")
	Game.say("Crane", "(over the yard speakers) Intruder in the harvest yard. Remove it. Quietly, please. The Board is in session.")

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
		Sfx.set_music("foundry")
		if Game.at_stage("board_meeting", 1):
			_yard_cleared()
		else:
			Game.say("Pip", "Yard's clear. That's a lot of very expensive Board property lying around.")

func _yard_cleared() -> void:
	Game.advance_quest("board_meeting")
	_korr_at("yard")
	Game.say("Korr", "(setting the Verdict down on the yard pad) Flak's quiet. Get over here, Vega - I've been in their manifests.")

func _talk_korr() -> void:
	if Game.at_stage("board_meeting", 2):
		_talk([
			["Korr", "Crane's not here. She's on the Ledger, in orbit, running everything from a chair. That's how the Board does it."],
			["Korr", "She's not just mining the lane engines. She's got the Forge Titan - the Builders' foundry-keeper - clamped. Override spikes, same kit Vance used on Magmaw. Better made."],
			["Ilsa", "(over comms) The Titan's the one who casts the lanes, Jax. If she owns it, she doesn't need to mine anything. She just orders new lanes. Board-only lanes."],
			["Jax", "Then we pull the clamps. How?"],
			["Korr", "They're Builder-grade hardware bolted into Builder stone. Bullets won't shift them. That gravity toy of yours might."],
			["Korr", "The Forge gate's sealed - Builder stone again. Same trick. I'll meet you there with Ilsa."],
			["Jax", "And Crane?"],
			["Korr", "Crane runs when she loses. That's the only thing she's ever been honest about."],
		], func():
			Game.advance_quest("board_meeting")
			_korr_at("gate")
			_ilsa_at("gate")
			if Game.flags.has("forge_door") and Game.at_stage("great_forge", 0):
				Game.advance_quest("great_forge"))
		return
	if Game.at_stage("great_forge", 0) or Game.at_stage("great_forge", 1):
		_talk([["Korr", ["Clamps out, core open, hit it. Then let it go. It's not the enemy. It's the hostage.", "Crane's going to talk at you over the comms. Don't listen. She's better at it than Vance.", "If the Titan sits down, don't celebrate. Shoot."].pick_random()]])
		return
	if Game.at_stage("great_forge", 2) or Game.at_stage("great_forge", 3) or Game.is_quest_done("great_forge"):
		_talk([["Korr", ["The Ledger jumped out of orbit an hour ago. She'll be back. They always come back.", "Vance is still in my brig, by the way. He watched the whole thing on the Verdict's screens. He's very quiet.", "Good work, Vega. Don't let it go to your head. Your head's big enough."].pick_random()]])
		return
	_talk([["Korr", ["The Verdict's fuelled. Say the word.", "Board guards hit harder than navy. They're better paid.", "Golems, aegis troopers and flak. Kaldra's a lovely place."].pick_random()]])

# ================================================================== The Great Forge
func _on_reach_gate() -> void:
	if Game.flags.has("gate_seen_k") or forge_door.is_open:
		return
	Game.flags["gate_seen_k"] = true
	if Game.quests.has("great_forge"):
		Game.say("Pip", "The Forge gate. Two stone leaves, sealed tight. Drop a well right on the seam, Jax.")
	else:
		Game.say("Pip", "The Great Forge's gate. Sealed. And something very big is breathing on the other side.")

func _on_forge_door_opened() -> void:
	Game.flags["forge_door"] = true
	if Game.at_stage("great_forge", 0):
		Game.advance_quest("great_forge")
		_set_checkpoint(markers["forge_gate"].global_position + Vector3.UP * 0.3, PI)
		Game.say("Ilsa", "(over comms) It's open. Jax - the heat signature in there. It's standing up.")
	else:
		Game.say("Pip", "Well. That's open now. Something in there definitely heard that.")

func _on_enter_forge() -> void:
	if dialogue.active or _fight:
		return
	if not Game.at_stage("great_forge", 1) or titan == null or titan._dead or not markers.has("titan"):
		return
	if player.global_position.y < Foundry.PLAT_H - 4.0:
		return
	if Game.flags.has("titan_met"):
		_start_fight()
		return
	Game.flags["titan_met"] = true
	_fight = true
	player.controls_enabled = false
	forge_door.reseal(true)
	Sfx.play("explode", -4.0, 0.35)
	await get_tree().create_timer(1.4).timeout
	_talk([
		["Crane", "(over the Krell band) Mr. Vega. Odessa Crane. We haven't met. I'd say it's a pleasure, but the Board discourages lying in minuted conversations."],
		["Jax", "You're the one with the Titan on a leash."],
		["Crane", "I'm the one with a fiduciary duty. The lanes are the most valuable infrastructure in the known galaxy, and they were lying around unowned. That's not heritage. It's negligence."],
		["Crane", "Mr. Vance tried to take them with a crown. I prefer contracts. This one is enforced by a fifteen-metre foundry-keeper."],
		["Ilsa", "(over comms) Jax, the clamps - yellow, on its shoulders. They're driving it. It doesn't want this."],
		["Crane", "Titan. Remove the courier."],
		["Pip", "Grav Sling! Pull the clamps out and it'll drop!"],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	forge_door.reseal(true)
	_set_checkpoint(Foundry.point(Foundry.FORGE_GATE.x, Foundry.FORGE_GATE.y + 6.0, 0.5), PI)
	hud.show_area("THE FORGE TITAN")
	Sfx.set_music("titan")
	if not titan.active:
		titan.activate()
	Game.notify.emit("Rip the yellow override clamps out with Grav Sling wells, then hit the chest-core. Dodge the hammer marker, jump the forge-beam.", Color(1.0, 0.75, 0.4))

func _on_titan_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Crane", "(over the Krell band) Yard security, to the Forge. And fresh clamps. Charge them to the courier.")
	elif phase == 3:
		Game.say("Crane", "(over the Krell band) Full override. Burn the floor if you have to. I'll buy another floor.")

func _on_titan_reinforcements() -> void:
	var c := _fp()
	var kinds := ["trooper", "aegis", "hornet"] if titan.phase == 2 else ["aegis", "golem", "hornet"]
	for k in kinds.size():
		var a := k * TAU / 3.0 + 0.9
		var p := c + Vector3(sin(a) * (Foundry.ARENA_R - 7.0), 0.5 if kinds[k] != "hornet" else 5.0, cos(a) * (Foundry.ARENA_R - 7.0) * 0.5 + 6.0)
		var e := Enemy.create(kinds[k], p)
		e.aggro_range = 60.0
		add_child(e)
		e.active = true
		_reinforcements.append(e)
		FX.flash(p + Vector3.UP, Color(0.5, 0.85, 1.0), 1.6, 0.3)
		FX.ring(p + Vector3.UP * 0.1, Color(0.5, 0.85, 1.0), 3.0, 0.4)

func _on_titan_defeated() -> void:
	_fight = false
	markers.erase("titan")
	Sfx.set_music("foundry")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(0.5, 0.85, 1.0), 1.4, 0.3)
			e.queue_free()
	_reinforcements.clear()
	player.controls_enabled = false
	await get_tree().create_timer(0.8).timeout
	_korr_at("arena")
	_ilsa_at("arena")
	_talk([
		["Crane", "(over the Krell band, very calm) Override lost. ...Noted. Mr. Vega, you've cost the Board a great deal of money. The Board remembers its creditors."],
		["Crane", "Ledger, break orbit. We'll revisit this asset."],
		["Pip", "She's gone! The Ledger just jumped! And the flak guns stopped. Everything stopped. It's very quiet."],
	], func():
		titan.set_freed()
		Sfx.play("crystal", 4.0, 0.35)
		Sfx.play("engine", 0.0, 0.3)
		FX.flash(titan.core_position(), Color(0.6, 0.85, 1.0), 8.0, 0.6)
		FX.ring(_fp(0.3), Color(0.6, 0.85, 1.0), 26.0, 1.2)
		await get_tree().create_timer(1.8).timeout
		_talk([
			["THE TITAN", "...CLAMPS. GONE. FORGE... COLD."],
			["THE TITAN", "WHO OPENED THE GATE?"],
			["Jax", "Jax Vega. Courier. The Cradle sent us."],
			["THE TITAN", "THE CRADLE. YES. IT SAID TRAVELLERS WOULD COME. WE HAVE KEPT THE FIRE FOR THEM."],
			["THE TITAN", "THE MAKERS WENT ON, FURTHER THAN THE LANES REACH. THEY LEFT A MAP, FOR THOSE WHO CARRY THINGS. TAKE IT, COURIER."],
			["Ilsa", "Jax - my scanner. It's downloading something. It's... it's every lane. Every lane there is. And three more, going somewhere that isn't on any chart."],
			["THE TITAN", "I WILL RELIGHT THE FORGE. THE QUIET LANES WILL WAKE. GO CAREFULLY. THE TOLLKEEPERS WILL FOLLOW YOU."],
			["Korr", "Tollkeepers. It means Crane."],
			["Jax", "It means the Board. All of it. Fine. They can try and keep up."],
		], func():
			Game.advance_quest("great_forge")
			forge_door.reseal(false)
			Game.say("Ilsa", "Jax. Come here. You need to see this map.")))

func _talk_ilsa() -> void:
	if Game.at_stage("great_forge", 2):
		_talk([
			["Ilsa", "Look at it. Every lane the Builders ever cast, glowing on my scanner like veins."],
			["Ilsa", "These three - here, here, and here. They don't end at a world. They just keep going. Off the edge of the map."],
			["Jax", "That's where the Builders went."],
			["Ilsa", "That's where the Builders went. And the Board knows the map exists now. They'll want it."],
			["Jax", "Then we'd better use it before they do. Back to the Kestrel."],
			["Pip", "New delivery! Recipient: unknown. Address: off the edge of the map. I love this job."],
		], func():
			Game.advance_quest("great_forge")
			_ilsa_at("ship")
			_korr_at("landing"))
		return
	if Game.at_stage("great_forge", 3) or Game.is_quest_done("great_forge"):
		_talk([["Ilsa", ["Three lanes off the edge of the map, Jax. I haven't slept. I'm not going to.", "The Titan spoke Builder. Actual Builder. Out loud. I'm going to be insufferable about this for years.", "The Board will come after the map. Let them. They'll have to catch us first."].pick_random()]])
		return
	if Game.at_stage("foundry_fall", 0):
		_talk([["Ilsa", "The town's inside the fallen ring, east of here. Follow the lamps."]])
		return
	_talk([["Ilsa", ["The ring segment the town's in - the inscriptions say 'Foundry Halo, section nine'. There were forty sections. Most of them are still up there.", "Builder stone floats when you ask it nicely. The anchors are how you ask.", "The Titan doesn't belong to Crane. It doesn't belong to anyone. That's the whole point of the Builders, I think."].pick_random()]])

# ================================================================== side jobs
func _take_cog(i: int) -> void:
	Game.flags["cog_%d" % i] = true
	cogs[i].visible = false
	Sfx.play("pickup", -2.0, 1.1)
	Sfx.play("clang", -8.0, 1.6)
	Game.add_quest_counter("spare_parts")
	var have := 0
	for k in Foundry.COGS.size():
		if Game.flags.has("cog_%d" % k):
			have += 1
	Game.notify.emit("Builder cog  (%d / %d)" % [have, Foundry.COGS.size()], Color(0.85, 0.75, 1.0))

func _on_grinder_down(_e: Enemy) -> void:
	Game.flags["grinder_dead"] = true
	markers.erase("grinder")
	if Game.at_stage("grinder", 0):
		Game.advance_quest("grinder")
		Game.say("Pip", "The Grinder's down! Juno's going to want to hear it from you.")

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
	if _fight and titan:
		_fight = false
		Sfx.set_music("foundry")
		markers.erase("titan")
		titan.queue_free()
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_titan(false)
		forge_door.reseal(false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Ow. Again.", "Still here. Still annoyed.", "Right. Less getting hit this time."].pick_random())
