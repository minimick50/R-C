extends Node3D
## Vesper, the storm moon: Episode 11. A parcel with no sender reached Vega Courier Co. from here: inside,
## a Builder storm key and a note from Hollis Brand, keeper of Stormwatch, the last weather station on a
## moon whose storm has not stopped in three hundred years. The Gale Syndicate - Board security men who
## went pirate when the Board fell - have clamped storm taps on the Builder anchors that hold the storm in
## check, and their captain, Maren Vex, is drawing the Stormwell's power into a war engine, the
## Thunderhead, to sell storms to whoever pays.
## Hollis gives Jax the Gust Glider: vents in the rock throw up columns of rising air, and with the glider
## he rides them onto the mesas. Break the taps on the three anchor mesas, cut the Squall Queen loose at
## Corsair Rock, then bring the Thunderhead down in the Eye. The storm breaks.
## Two side jobs: Wren's stray weather sondes, and Korr's bounty on the Quartermaster.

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
var triggers: Array = []      # [centre, radius, callable]
var mast_deck := Vector3.ZERO
var vents: Array[Updraft] = []
var eye_vents: Array[Updraft] = []
var anchors: Array = []       # storm anchor dictionaries
var taps: Array[ShieldGenerator] = []
var clamps: Array[ShieldGenerator] = []
var sondes: Array[Node3D] = []
var squall_queen: Node3D
var mooring_lines: Array[MeshInstance3D] = []
var stormwell_glows: Array[MeshInstance3D] = []
var arena_seal: StaticBody3D
var thunderhead: Thunderhead
var verdict: Node3D
var rain: CPUParticles3D
var spinner: Node3D
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _area := ""
var _dock_alive: Array = []
var _reinforcements: Array = []
var _t := 0.0
var _seen := {}
var _bolt_t := 8.0
var _flash_t := 5.0
var _flash := 0.0
var _end_panel: CanvasLayer
var _bolt_hint := false

func _ready() -> void:
	Game.in_menu = false
	Game.location = "vesper"
	Game.markers = markers
	Terrain.height_override = Stormfront.height_at
	Terrain.water_level = Stormfront.WATER_H
	get_tree().paused = false
	if Game.quests.has("return_to_sender") and not Game.is_quest_done("return_to_sender"):
		Game.advance_quest("return_to_sender")
	if not Game.quests.has("stormwatch"):
		Game.start_quest("stormwatch", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_foliage()
	_build_stormwatch()
	_build_vents()
	_build_anchors()
	_build_corsair()
	_build_gallows()
	_build_eye()
	StormJars.add_to(self)
	_build_sondes()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_rain()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Vesper built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("vesper_clear" if Game.flags.has("stormbreak") else "vesper")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("vesper_intro"):
		_intro()
	else:
		hud.show_area("VESPER\nStormwatch")
		if Game.flags.has("vesper_done"):
			_call_from_rina()

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.4
	add_child(sun)
	# Vesper's parent world: a banded blue storm giant filling a corner of the sky
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 160.0
	pm.height = 320.0
	planet.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/planet.gdshader")
	mat.set_shader_parameter("light_dir", Vector3(0.6, 0.2, 0.75))
	planet.material_override = mat
	planet.position = Vector3(520, 300, -480)
	planet.rotation_degrees = Vector3(-10, 30, 25)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(planet)
	_set_sky(Game.flags.has("stormbreak"))

func _set_sky(clear: bool) -> void:
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	if clear:
		sm.sky_top_color = Color(0.22, 0.42, 0.75)
		sm.sky_horizon_color = Color(0.95, 0.75, 0.55)
		sm.ground_horizon_color = Color(0.8, 0.6, 0.45)
		sm.ground_bottom_color = Color(0.3, 0.2, 0.15)
		sm.sky_curve = 0.14
		env.ambient_light_energy = 0.95
		env.fog_light_color = Color(0.9, 0.72, 0.55)
		env.fog_density = 0.0025
		env.adjustment_saturation = 1.12
		sun.light_color = Color(1.0, 0.85, 0.65)
		sun.light_energy = 1.3
		sun.rotation_degrees = Vector3(-28, 40, 0)
	else:
		sm.sky_top_color = Color(0.12, 0.13, 0.2)
		sm.sky_horizon_color = Color(0.36, 0.34, 0.42)
		sm.ground_horizon_color = Color(0.3, 0.26, 0.28)
		sm.ground_bottom_color = Color(0.1, 0.08, 0.08)
		sm.sky_curve = 0.2
		env.ambient_light_energy = 0.75
		env.fog_light_color = Color(0.34, 0.33, 0.4)
		env.fog_density = 0.007
		env.adjustment_saturation = 0.9
		sun.light_color = Color(0.75, 0.78, 0.9)
		sun.light_energy = 0.75
		sun.rotation_degrees = Vector3(-55, -20, 0)

func _build_terrain() -> void:
	var res := Stormfront.RES
	var half := Stormfront.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Stormfront.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Stormfront.ground_color(x, z, h, Stormfront.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "vesper")
	GroundCover.add_to(self, "vesper", Stormfront.path_distance)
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
		var s := Vector3(400, 200, 2) if side < 2 else Vector3(2, 200, 400)
		Build.collider_box(wall, s, p)

func _ok_for_plant(x: float, z: float, margin: float) -> bool:
	if absf(x) > 184.0 or absf(z) > 184.0:
		return false
	var p := Vector2(x, z)
	if Quarter.covers("vesper", p) or Stormfront.path_distance(p) < 2.5 or p.distance_to(Stormfront.EYE) < Stormfront.ARENA_R + 4.0:
		return false
	for v in Stormfront.ANCHOR_VENTS + Stormfront.PINNACLE_VENTS + [Stormfront.GALLOWS_VENT, Stormfront.MAST_VENT]:
		if p.distance_to(v) < 6.0 + margin:
			return false
	for rp in Stormfront.RAMPS:
		var a: Vector2 = rp[0]
		var b: Vector2 = rp[1]
		var ab := b - a
		var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if p.distance_to(a + ab * t) < 6.0 + margin:
			return false
	for m in Stormfront.MESAS:
		var d := p.distance_to(m[0])
		if d > m[1] - 3.0 and d < m[1] + 7.0:
			return false
		if d < m[1] and m[1] < 20.0 and margin > 0.0:
			return false
	if p.distance_to(StormJars.SPOT) < 21.0 or p.distance_to(Stormfront.STATION) < 14.0 or p.distance_to(Stormfront.LANDING) < 12.0 or p.distance_to(Stormfront.DOCK) < 26.0:
		return false
	return true

func _build_foliage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1112
	var mat := Foliage.make_material(0.0, 0.05)
	var mat_glow := Foliage.make_material(1.8, 0.1)
	var colliders := StaticBody3D.new()
	add_child(colliders)
	var rocks := []
	var rock_tints := []
	var bushes := []
	var bush_tints := []
	for i in 420:
		var x := rng.randf_range(-184, 184)
		var z := rng.randf_range(-184, 184)
		if not _ok_for_plant(x, z, 1.0):
			continue
		var h := Stormfront.height_at(x, z)
		var s := rng.randf_range(0.7, 2.8)
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.4), s)), Vector3(x, h - 0.2, z)))
		rock_tints.append(Color(rng.randf_range(0.75, 0.95), rng.randf_range(0.5, 0.65), rng.randf_range(0.42, 0.55)))
		if s > 1.6:
			Build.collider_cyl(colliders, 1.0 * s, 1.4 * s, Vector3(x, h + 0.3 * s, z))
	for i in 260:
		var x := rng.randf_range(-184, 184)
		var z := rng.randf_range(-184, 184)
		if not _ok_for_plant(x, z, 0.5):
			continue
		var h := Stormfront.height_at(x, z)
		var s := rng.randf_range(0.6, 1.1)
		bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h - 0.1, z)))
		bush_tints.append(Color(rng.randf_range(0.55, 0.75), rng.randf_range(0.5, 0.6), rng.randf_range(0.35, 0.45)))
	Foliage.scatter(self, Foliage.rock(), rocks, mat, rock_tints)
	Foliage.scatter(self, Foliage.bush(), bushes, mat, bush_tints)
	var grass_mesh := Foliage.grass_tuft()
	var lily := Foliage.glow_flower(Color(0.45, 0.8, 1.0))
	var chunk := 50.0
	var cx := -200.0
	while cx < 200.0:
		var cz := -200.0
		while cz < 200.0:
			var grass := []
			var tints := []
			var lilies := []
			for i in 140:
				var x := cx + rng.randf() * chunk
				var z := cz + rng.randf() * chunk
				if absf(x) > 184 or absf(z) > 184 or Stormfront.path_distance(Vector2(x, z)) < 1.6:
					continue
				var gp := Vector2(x, z)
				if gp.distance_to(Stormfront.EYE) < Stormfront.ARENA_R + 2.0 or gp.distance_to(StormJars.SPOT) < 16.5 or gp.distance_to(Stormfront.STATION) < 10.0 or gp.distance_to(Stormfront.LANDING) < 10.0:
					continue
				var h := Stormfront.height_at(x, z)
				var nrm := (Stormfront.height_at(x + 1.0, z) - h)
				if absf(nrm) > 0.6:
					continue
				var tr := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.1)), Vector3(x, h - 0.05, z))
				if i % 11 == 0:
					lilies.append(tr)
				else:
					grass.append(tr)
					tints.append(Color(rng.randf_range(0.85, 1.05), rng.randf_range(0.75, 0.9), rng.randf_range(0.45, 0.6)))
			if not grass.is_empty():
				Foliage.scatter(self, grass_mesh, grass, mat, tints, false, 75.0)
			if not lilies.is_empty():
				Foliage.scatter(self, lily, lilies, mat_glow, [], false, 90.0)
			cz += chunk
		cx += chunk

func _build_rain() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 700
	rain.lifetime = 1.1
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(26, 1, 26)
	rain.direction = Vector3(0.15, -1, 0.1)
	rain.spread = 3.0
	rain.gravity = Vector3(0, -20, 0)
	rain.initial_velocity_min = 26.0
	rain.initial_velocity_max = 32.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.03, 0.9)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.75, 0.82, 0.95, 0.35)
	rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	qm.material = rm
	rain.mesh = qm
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	rain.global_position = player.global_position + Vector3.UP * 18.0
	rain.emitting = not Game.flags.has("stormbreak")

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

func _sp(x: float, z: float, lift := 0.0) -> Vector3:
	return Stormfront.point(x, z, lift)

func _vp(v: Vector2, lift := 0.0) -> Vector3:
	return Stormfront.point(v.x, v.y, lift)

## A point on a mesa's flat top, at its exact top height.
func _on_top(v: Vector2, mesa_c: Vector2, lift := 0.0) -> Vector3:
	return Vector3(v.x, maxf(Stormfront.height_at(v.x, v.y), Stormfront.top_at(mesa_c)) + lift, v.y)

# ================================================================== places
func _build_stormwatch() -> void:
	var lp := _vp(Stormfront.LANDING)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	var st := Stormfront.station(self, _vp(Stormfront.STATION, -0.1), PI * 0.75)
	spinner = st["spinner"]
	_marker("station", st["door"] + Vector3.UP)
	markers["station_door"] = markers["station"]
	Twilight.prefab(self, _sp(-128, 104), deg_to_rad(20.0), Vector3(6, 3.5, 5), "SONDE SHED")
	Twilight.prefab(self, _sp(-98, 118), deg_to_rad(-60.0), Vector3(5, 3.0, 4), "")
	mast_deck = Stormfront.weather_mast(self, _vp(Stormfront.MAST), Stormfront.MAST_DECK_H)
	_marker("mast_deck", mast_deck + Vector3.UP * 1.2)
	Build.label(self, "WEATHER MAST", mast_deck + Vector3(0, 6.0, 0), Color(0.6, 0.9, 1.0), 56)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Tidelands.lamp(self, _vp(Stormfront.STATION + Vector2(cos(a), sin(a)) * 11.0), Color(1.0, 0.85, 0.6))
	Stormwatch.dress(self)
	Build.label(self, "STORMWATCH STATION  -  VESPER", _vp(Stormfront.STORMWATCH, 16.0), Color(0.75, 0.9, 1.0), 80)

func _build_vents() -> void:
	var mv := Updraft.new()
	mv.height = Stormfront.MAST_DECK_H + 4.0
	mv.radius = 2.8
	add_child(mv)
	mv.global_position = _vp(Stormfront.MAST_VENT, -0.1)
	vents.append(mv)
	_marker("mast_vent", mv.global_position + Vector3.UP * 1.0)
	var tops := []
	for i in 3:
		tops.append([Stormfront.ANCHOR_VENTS[i], Stormfront.ANCHORS[i]])
	for i in 3:
		tops.append([Stormfront.PINNACLE_VENTS[i], Stormfront.PINNACLES[i]])
	tops.append([Stormfront.GALLOWS_VENT, Stormfront.GALLOWS])
	for t in tops:
		var at: Vector2 = t[0]
		var mesa: Vector2 = t[1]
		var u := Updraft.new()
		var base := _vp(at, -0.1)
		u.height = Stormfront.top_at(mesa) + 7.0 - base.y
		add_child(u)
		u.global_position = base
		vents.append(u)

func _build_anchors() -> void:
	var names := ["THE NEEDLE", "THE ANVIL", "THE SPINDLE"]
	for i in 3:
		var c: Vector2 = Stormfront.ANCHORS[i]
		var a := Stormfront.storm_anchor(self, _on_top(c + Vector2(1.5, 1.5), c, -0.2))
		anchors.append(a)
		Build.label(self, names[i], _on_top(c, c, 21.0), Color(0.75, 0.9, 1.0), 64)
		var g := ShieldGenerator.new()
		g.label_text = "STORM TAP"
		g.max_hp = 260.0
		g.hp = 260.0
		add_child(g)
		var vent_at: Vector2 = Stormfront.ANCHOR_VENTS[i]
		var toward := (vent_at - c).normalized()
		g.global_position = _on_top(c + toward * 5.0 + Vector2(1.5, 1.5), c, -0.1)
		var idx := i
		g.destroyed.connect(func(_g): _on_tap_down(idx))
		taps.append(g)
		# Syndicate cabling from the tap to the rod
		var from: Vector3 = g.global_position + Vector3.UP * 1.0
		var to: Vector3 = (a["root"] as Node3D).global_position + Vector3.UP * 3.0
		var cable := Build.box(self, Vector3(0.12, 0.12, from.distance_to(to)), Stormfront.m_syndicate(), from.lerp(to, 0.5))
		cable.look_at_from_position(from.lerp(to, 0.5), to, Vector3.UP)
		g.set_meta("cable", cable)
	_marker("storm_tap", taps[0].global_position + Vector3.UP * 4.0)

func _cl(dx: float, dz: float, lift := 0.0) -> Vector3:
	return _on_top(Stormfront.CORSAIR + Vector2(dx, dz), Stormfront.CORSAIR, lift)

func _build_corsair() -> void:
	Build.label(self, "CORSAIR ROCK  -  GALE SYNDICATE", _cl(0, 0, 12.0), Color(1.0, 0.5, 0.4), 72)
	Twilight.prefab(self, _cl(-10, -8), deg_to_rad(30.0), Vector3(8, 4.5, 6), "SYNDICATE STORES")
	Twilight.prefab(self, _cl(-4, 12), deg_to_rad(-15.0), Vector3(6, 4, 5), "")
	Foundry.pad(self, _cl(-14, 6), 6.0)
	Stormwatch.corsair(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1115
	for i in 9:
		var a := rng.randf() * TAU
		var r := rng.randf_range(6.0, 20.0)
		var cp := Stormfront.CORSAIR + Vector2(cos(a), sin(a)) * r
		if cp.distance_to(Stormfront.DOCK) < 8.0 or cp.x > 120.0:
			continue
		Tidelands.crate(self, _on_top(cp, Stormfront.CORSAIR), rng.randf() * 90.0)
	for side in [-1, 1]:
		Glacier.floodlight(self, _cl(16.0, side * 16.0), PI * 0.5)
	# The dock: a timber jetty out over the east cliff, and the Squall Queen moored off the end
	var jetty := StaticBody3D.new()
	add_child(jetty)
	jetty.global_position = _cl(22, -4, -0.2)
	Build.box(jetty, Vector3(14.0, 0.5, 6.0), Structures.m_wood(), Vector3(7.0, 0, 0))
	for k in 4:
		Build.box(jetty, Vector3(0.4, 6.0, 0.4), Structures.m_wood_dark(), Vector3(2.0 + k * 3.6, -3.0, 2.8))
		Build.box(jetty, Vector3(0.4, 6.0, 0.4), Structures.m_wood_dark(), Vector3(2.0 + k * 3.6, -3.0, -2.8))
	Build.collider_box(jetty, Vector3(14.0, 0.5, 6.0), Vector3(7.0, 0, 0))
	squall_queen = Stormfront.airship(self, _cl(46, -4, 8.0), PI * 0.5, 0.9)
	for i in 3:
		var c: Vector2 = Stormfront.CLAMPS[i]
		var g := ShieldGenerator.new()
		g.label_text = "MOORING CLAMP"
		g.max_hp = 280.0
		g.hp = 280.0
		add_child(g)
		g.global_position = _on_top(c, Stormfront.CORSAIR, -0.1)
		var idx := i
		g.destroyed.connect(func(_g): _on_clamp_down(idx))
		clamps.append(g)
		var from := g.global_position + Vector3.UP * 1.4
		var to := squall_queen.global_position + Vector3(0, -2.0, (i - 1) * 5.0)
		var line := Build.box(self, Vector3(0.1, 0.1, from.distance_to(to)), Structures.m_dark(), from.lerp(to, 0.5))
		line.look_at_from_position(from.lerp(to, 0.5), to, Vector3.UP)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mooring_lines.append(line)
	_marker("mooring_clamp", clamps[0].global_position + Vector3.UP * 4.0)
	_marker("dock", _cl(4, 0, 2.0))
	_marker("corsair_ramp", _vp(Stormfront.RAMPS[1][1], 1.0))

func _build_gallows() -> void:
	var c := Stormfront.GALLOWS
	Twilight.prefab(self, _on_top(c + Vector2(-4, 4), c), deg_to_rad(40.0), Vector3(6, 4, 5), "QUARTERMASTER")
	Tidelands.crate(self, _on_top(c + Vector2(5, -2), c), 30.0)
	Tidelands.crate(self, _on_top(c + Vector2(6, 1), c), 70.0)

func _fe(lift := 0.0) -> Vector3:
	return _vp(Stormfront.EYE, lift)

func _build_eye() -> void:
	var c := _fe()
	stormwell_glows = Stormfront.stormwell(self, c)
	StarFloor.arena(self, c, Stormfront.ARENA_R, Build.mat(Color(0.5, 0.52, 0.58), 0.75, 0.0, 0.0, "stone"), Build.mat(Color(0.12, 0.15, 0.22), 0.5, 0.1, 0.0, "stone"), Build.mat(Color(0.72, 0.76, 0.84), 0.35, 0.5, 0.04), Color(0.55, 0.9, 1.0), {"inner": 7.4, "motif": "bolts", "salt": 30})
	var ea := Stormfront.eye_entry_angle()
	for k in 4:
		var a := ea + PI * 0.25 + k * PI * 0.5
		var u := Updraft.new()
		u.radius = 3.4
		u.height = 22.0
		add_child(u)
		u.global_position = c + Vector3(cos(a) * 19.0, -0.1, sin(a) * 19.0)
		eye_vents.append(u)
	var r := Stormfront.ARENA_R + 3.0
	arena_seal = StaticBody3D.new()
	add_child(arena_seal)
	var gp := c + Vector3(cos(ea) * r, 0, sin(ea) * r)
	gp.y = Stormfront.height_at(gp.x, gp.z)
	arena_seal.global_position = gp
	arena_seal.rotation.y = -ea
	var sm := Build.box(arena_seal, Vector3(0.3, 10.0, 16.0), Build.glow(Color(0.55, 0.8, 1.0, 0.4), 1.6), Vector3(0, 5.0, 0))
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(arena_seal, Vector3(1.0, 12.0, 16.0), Vector3(0, 6.0, 0))
	_set_seal(false)
	_marker("eye", c + Vector3(cos(ea) * (Stormfront.ARENA_R - 3.0), 1.0, sin(ea) * (Stormfront.ARENA_R - 3.0)))
	Build.label(self, "THE EYE", c + Vector3(cos(ea) * (r + 6.0), 12.0, sin(ea) * (r + 6.0)), Color(0.75, 0.9, 1.0), 72)

func _set_seal(on: bool) -> void:
	arena_seal.visible = on
	arena_seal.collision_layer = 1 if on else 0

func _build_sondes() -> void:
	var mesas := [Stormfront.STORMWATCH, Stormfront.NEEDLE, Stormfront.PINNACLES[0], Stormfront.PINNACLES[1], Stormfront.PINNACLES[2]]
	for i in 5:
		var c: Vector2 = Stormfront.SONDES[i]
		var at: Vector3 = mast_deck + Vector3(1.0, 0, -1.0) if i == 0 else _on_top(c, mesas[i], -0.05)
		var root := Stormfront.sonde(self, at)
		sondes.append(root)
		var idx := i
		Interactable.create(self, root.global_position + Vector3.UP * 0.6, "Recover the weather sonde", func(): _take_sonde(idx), 2.6, func():
			return Game.at_stage("stray_sondes", 0) and not Game.flags.has("sonde_%d" % idx))
	_marker("sonde", sondes[1].global_position + Vector3.UP * 2.5)

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _build_npcs() -> void:
	var door: Vector3 = markers["station"].global_position
	npcs["hollis"] = NPC.create(self, "hollis", "Hollis Brand", "Keeper of Stormwatch", door + Vector3(2.0, -1.0, 1.0), 135.0,
		_style(Color(0.62, 0.45, 0.35), Color(0.82, 0.82, 0.84), "bun", Color(0.25, 0.32, 0.4), Color(0.85, 0.55, 0.2), Color(0.25, 0.24, 0.24), {"hat": "goggles", "boots": Color(0.25, 0.2, 0.16), "scale": 1.02}), _talk_hollis)
	npcs["wren"] = NPC.create(self, "wren", "Wren", "Sonde Runner", _sp(-108, 126), 90.0,
		_style(Color(0.85, 0.66, 0.52), Color(0.85, 0.45, 0.15), "short", Color(0.95, 0.5, 0.15), Color(0.3, 0.3, 0.35), Color(0.3, 0.3, 0.34), {"hat": "goggles", "backpack": true, "scale": 0.85}), _talk_wren)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Bounty Hunter", _cl(-8, 2), 90.0, _korr_style(), _talk_korr)
	npcs["korr"].visible = false
	for id in ["hollis", "wren", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["hollis"].marker_check = func():
		if Game.at_stage("stormwatch", 0): return "!"
		if Game.at_stage("eye_of_the_storm", 2): return "!"
		return ""
	npcs["wren"].marker_check = func():
		if Game.is_quest_done("stormwatch") and not Game.quests.has("stray_sondes"): return "!"
		if Game.at_stage("stray_sondes", 1): return "?"
		return ""
	npcs["korr"].marker_check = func():
		if Game.at_stage("boarding_party", 2): return "!"
		if Game.is_quest_done("boarding_party") and not Game.quests.has("quartermaster"): return "!"
		if Game.at_stage("quartermaster", 1): return "?"
		return ""
	var folk := [
		["Ossian", Color(0.5, 0.36, 0.26), _sp(-118, 104), "Three hundred years of storm and we still write down every gust. Somebody has to."],
		["Lark", Color(0.9, 0.72, 0.6), _sp(-126, 116), "The Syndicate came in Board colours. Then they painted over the yellow with red. Same men, different paint."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[3]
		var npc := NPC.create(self, nm.to_lower(), nm, "Stormwatch", f[2], randf() * 360.0,
			_style(f[1], Color(0.3, 0.25, 0.2), "short", Color(0.3, 0.36, 0.42), Color(0.85, 0.55, 0.2), Color(0.28, 0.27, 0.27), {"hat": "goggles"}), func():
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
	# Syndicate crews on the flats, and guards on each anchor mesa (salvaged Board robots, repainted)
	var packs := [
		["scrapper", Vector2(-50, 70)], ["scrapper", Vector2(-44, 62)], ["hornet", Vector2(-36, 74)],
		["trooper", Vector2(-10, 30)], ["duskhound", Vector2(4, 40)], ["duskhound", Vector2(8, 34)],
		["trooper", Vector2(70, 40)], ["bulwark", Vector2(80, 30)], ["hornet", Vector2(76, 50)],
		["trooper", Vector2(-80, -20)], ["scrapper", Vector2(-74, -30)], ["aegis", Vector2(-70, -50)],
		["trooper", Vector2(40, -40)], ["hornet", Vector2(50, -30)],
	]
	for s in packs:
		var off: Vector2 = s[1]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var e := Enemy.create(s[0], _sp(off.x, off.y, lift))
		e.aggro_range = 16.0
		add_child(e)
	var guards := [
		[["trooper", Vector2(-3, -3)], ["scrapper", Vector2(3, 2)]],
		[["bulwark", Vector2(-4, 2)], ["trooper", Vector2(4, -3)], ["hornet", Vector2(0, 5)]],
		[["aegis", Vector2(-3, 3)], ["trooper", Vector2(3, -2)], ["scrapper", Vector2(0, -5)]],
	]
	for i in 3:
		if Game.flags.has("tap_%d" % i):
			continue
		var c: Vector2 = Stormfront.ANCHORS[i]
		for g in guards[i]:
			var off2: Vector2 = g[1]
			var e2 := Enemy.create(g[0], _on_top(c + off2, c, 4.0 if g[0] == "hornet" else 0.4))
			e2.aggro_range = 14.0
			add_child(e2)
	if not Game.flags.has("quartermaster_dead"):
		var q := Enemy.create("bulwark", _on_top(Stormfront.GALLOWS, Stormfront.GALLOWS, 0.6), true, "The Quartermaster")
		q.max_hp *= 2.8
		q.hp = q.max_hp
		q.scale = Vector3.ONE * 1.2
		q.aggro_range = 18.0
		add_child(q)
		q.defeated.connect(_on_quartermaster_down)
		markers["quartermaster"] = q
		for o in [[Vector2(-5, 4), "trooper"], [Vector2(5, 3), "aegis"], [Vector2(0, -6), "hornet"]]:
			var off3: Vector2 = o[0]
			var g2 := Enemy.create(o[1], _on_top(Stormfront.GALLOWS + off3, Stormfront.GALLOWS, 0.4 if o[1] != "hornet" else 4.0))
			g2.aggro_range = 18.0
			add_child(g2)
	if not (Game.is_quest_done("boarding_party") or Game.quest_stage("boarding_party") >= 2 or Game.flags.has("dock_clear")):
		_spawn_dock()
	var past := Game.is_quest_done("eye_of_the_storm") or Game.quest_stage("eye_of_the_storm") >= 2
	_spawn_thunderhead(past)

func _spawn_dock() -> void:
	var garrison := [
		["trooper", Vector2(-6, -4), false], ["bulwark", Vector2(4, 8), false], ["trooper", Vector2(10, -6), false],
		["aegis", Vector2(-12, 6), false], ["hornet", Vector2(2, 2), false], ["duskhound", Vector2(-2, -12), false],
		["trooper", Vector2(12, 10), false], ["hornet", Vector2(-10, -8), false], ["bruiser", Vector2(8, -14), true],
	]
	_dock_alive.clear()
	for g in garrison:
		var off: Vector2 = g[1]
		var p := _cl(off.x, off.y, 0.4 if g[0] != "hornet" else 5.0)
		var e := Enemy.create(g[0], p, g[2], "First Mate Rook" if g[2] else "")
		e.aggro_range = 22.0
		add_child(e)
		e.defeated.connect(_on_dock_enemy_down)
		_dock_alive.append(e)

func _spawn_thunderhead(wrecked: bool) -> void:
	thunderhead = Thunderhead.new()
	thunderhead.arena_center = _fe()
	thunderhead.floor_y = Stormfront.FLOOR_H
	thunderhead.arena_radius = Stormfront.ARENA_R
	thunderhead.vents = eye_vents
	add_child(thunderhead)
	if wrecked:
		thunderhead.rest_wrecked()
		return
	thunderhead.defeated.connect(_on_thunderhead_defeated)
	thunderhead.phase_changed.connect(_on_thunderhead_phase)
	thunderhead.call_reinforcements.connect(_on_thunderhead_reinforcements)
	markers["thunderhead"] = _marker("thunderhead_spot", thunderhead.core_position())

func _build_pickups() -> void:
	var pads_at := {
		"pad_vs_station": _vp(Stormfront.STATION + Vector2(-6, 8), 0.6),
		"pad_vs_needle": _on_top(Stormfront.NEEDLE + Vector2(-4, -3), Stormfront.NEEDLE, 0.6),
		"pad_vs_dock": _cl(-10, 2, 0.6),
		"pad_vs_eye": _fe(0.6) + Vector3(cos(Stormfront.eye_entry_angle()) * 22.0 + 4.0, 0, sin(Stormfront.eye_entry_angle()) * 22.0),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for i in 3:
		var c: Vector2 = Stormfront.ANCHORS[i]
		Pickup.place(self, _on_top(c + Vector2(-5, 0), c, 0.6), "health", 25)
		Pickup.place(self, _on_top(c + Vector2(0, -5), c, 0.6), "bolts", 4)
	for s in [Vector2(-60, 76), Vector2(-20, 36), Vector2(20, -30), Vector2(60, -50), Vector2(-76, -40), Vector2(100, 40), Vector2(140, 100), Vector2(-60, 30)]:
		var sp: Vector2 = s
		Pickup.place(self, _sp(sp.x, sp.y, 0.6), "health" if int(sp.x) % 40 == 0 else "bolts", 25 if int(sp.x) % 40 == 0 else 4)
	for k in 4:
		var a2 := Stormfront.eye_entry_angle() + k * TAU / 4.0
		var pp := _fe(0.6) + Vector3(cos(a2) * 12.0, 0, sin(a2) * 12.0)
		Pickup.place(self, pp, "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := ship_root.global_position + Vector3(0, 0.5, -11.0)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_vs"):
		var cp: Array = Game.flags["checkpoint_vs"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Stormfront.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "STORMWATCH SUPPLY"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["dock"].global_position, 30.0, _on_near_dock],
		[markers["eye"].global_position, 8.0, _on_reach_eye],
		[_fe(), 22.0, _on_enter_arena],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Stormwatch", Stormfront.STATION], ["The Needle", Stormfront.NEEDLE], ["The Anvil", Stormfront.ANVIL], ["The Spindle", Stormfront.SPINDLE],
		["Corsair Rock", Stormfront.CORSAIR], ["Gallows Mesa", Stormfront.GALLOWS], ["The Eye", Stormfront.EYE]]
	return {"title": "VESPER  -  THE STORM FLATS", "half": Stormfront.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Stormfront.height_at(x, z)
	return Stormfront.ground_color(x, z, h, Stormfront.path_distance(Vector2(x, z)))

# ================================================================== state
func _taps_down() -> int:
	var n := 0
	for i in 3:
		if Game.flags.has("tap_%d" % i):
			n += 1
	return n

func _restore_state() -> void:
	for i in 3:
		if Game.flags.has("tap_%d" % i):
			taps[i].set_broken(true)
			_wake_anchor(i, false)
		if Game.flags.has("clamp_%d" % i):
			clamps[i].set_broken(true)
	if _clamps_down() >= 3:
		_release_queen(false)
	for i in 5:
		if Game.flags.has("sonde_%d" % i):
			sondes[i].visible = false
	if Game.at_stage("boarding_party", 1) and Game.flags.has("dock_clear"):
		Game.advance_quest("boarding_party")
	if Game.quest_stage("boarding_party") >= 2 or Game.is_quest_done("boarding_party"):
		_korr_arrives(false)
	if Game.flags.has("stormbreak"):
		_light_stormwell()
		if Game.at_stage("eye_of_the_storm", 1):
			Game.advance_quest("eye_of_the_storm")
	player.equip("disc" if Game.weapons.has("disc") else ("grav" if Game.weapons.has("grav") else ("prism" if Game.weapons.has("prism") else "")))

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_vs"] = [pos.x, pos.y, pos.z, yaw]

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
	if dialogue.active or menus.is_open() or _end_panel != null:
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	rain.global_position = player.global_position + Vector3(player.velocity.x * 0.4, 18.0, player.velocity.z * 0.4)
	if spinner:
		spinner.rotation.y += delta * (6.0 if not Game.flags.has("stormbreak") else 1.5)
	for s in sondes:
		if s.visible:
			s.get_node("Spin").rotation.y += delta * 0.8
	if Game.at_stage("stormwatch", 1) and player.is_on_floor() and player.global_position.distance_to(mast_deck) < 3.4 and player.global_position.y > mast_deck.y - 0.6:
		_on_mast_deck()
	_storm(delta)

func _storm(delta: float) -> void:
	if Game.flags.has("stormbreak"):
		return
	# Sheet lightning in the clouds now and then
	_flash_t -= delta
	if _flash_t <= 0.0:
		_flash_t = randf_range(4.0, 9.0)
		_flash = 1.0
		get_tree().create_timer(randf_range(0.6, 1.6)).timeout.connect(func(): Sfx.play("explode", -16.0, 0.35))
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 5.0)
		env.ambient_light_energy = 0.75 + _flash * 1.2
		sun.light_energy = 0.75 + _flash * 0.8
	# Strikes on the open flats: keep moving
	if _fight or dialogue.active or menus.is_open() or player.dead or not Stormfront.on_flats(player.global_position):
		return
	_bolt_t -= delta
	if _bolt_t <= 0.0:
		_bolt_t = randf_range(7.0, 11.0) + _taps_down() * 3.0
		var off := Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)) + Vector3(player.velocity.x, 0, player.velocity.z) * 0.6
		var at := player.global_position + off
		at.y = Stormfront.height_at(at.x, at.z)
		Stormfront.lightning(self, at, 1.4, 10.0)
		if not _bolt_hint:
			_bolt_hint = true
			Game.say("Pip", "Lightning on the flats! When a ring lights up under you, move!")

func _unhandled_input(event: InputEvent) -> void:
	if dialogue.active or _launching or menus.is_open() or _end_panel != null:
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
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and menus and not menus.is_open() and not dialogue.active and not _launching and _end_panel == null:
		menus.open("pause")

func _check_triggers() -> void:
	var p := player.global_position
	for t in triggers:
		var c: Vector3 = t[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < t[1] and absf(p.y - c.y) < 12.0:
			t[2].call()

func _region(p: Vector3) -> String:
	var f := Vector2(p.x, p.z)
	if f.distance_to(Stormfront.STORMWATCH) < 34.0 and p.y > 12.0:
		return "stormwatch"
	if f.distance_to(Stormfront.EYE) < Stormfront.ARENA_R + 4.0:
		return "eye"
	if f.distance_to(Stormfront.CORSAIR) < 30.0 and p.y > 14.0:
		return "corsair"
	var names := ["needle", "anvil", "spindle"]
	for i in 3:
		if f.distance_to(Stormfront.ANCHORS[i]) < 18.0 and p.y > Stormfront.top_at(Stormfront.ANCHORS[i]) - 4.0:
			return names[i]
	if f.distance_to(Stormfront.GALLOWS) < 16.0 and p.y > 18.0:
		return "gallows"
	return "flats"

func _check_area() -> void:
	var p := player.global_position
	var id := _region(p)
	if not _seen.has(id) and player.is_on_floor():
		_seen[id] = true
		if id in ["stormwatch", "needle", "anvil", "spindle", "corsair"] and not _fight:
			_set_checkpoint(p + Vector3.UP * 0.3, player._facing)
	if id != _area:
		_area = id
		var names := {"stormwatch": "STORMWATCH\nVesper", "eye": "THE EYE", "corsair": "CORSAIR ROCK\nGale Syndicate", "needle": "THE NEEDLE\nStorm anchor",
			"anvil": "THE ANVIL\nStorm anchor", "spindle": "THE SPINDLE\nStorm anchor", "gallows": "GALLOWS MESA", "flats": "THE STORM FLATS"}
		if not _fight and names.has(id):
			hud.show_area(names[id])

## Taps and clamps can be broken before their mission starts: the mission's count always matches what is broken.
func _sync_counters() -> void:
	for pair in [["lightning_rods", _taps_down()], ["boarding_party", _clamps_down()]]:
		var id: String = pair[0]
		var have: int = pair[1]
		if Game.at_stage(id, 0) and int(Game.quests[id]["counter"]) < have:
			Game.quests[id]["counter"] = have
			if have >= 3:
				Game.advance_quest(id)
			else:
				Game.quest_updated.emit(id)

func _update_dynamic_markers() -> void:
	_sync_counters()
	for i in 3:
		if not taps[i].broken:
			markers["storm_tap"].global_position = taps[i].global_position + Vector3.UP * 4.0
			break
	for i in 3:
		if not clamps[i].broken:
			markers["mooring_clamp"].global_position = clamps[i].global_position + Vector3.UP * 4.0
			break
	for i in 5:
		if not Game.flags.has("sonde_%d" % i):
			markers["sonde"].global_position = sondes[i].global_position + Vector3.UP * 2.5
			break
	if thunderhead and is_instance_valid(thunderhead) and markers.has("thunderhead"):
		markers["thunderhead"].global_position = thunderhead.core_position() + Vector3.UP * 1.0

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["vesper_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 11\nSTORMBREAK")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("VESPER\nStormwatch")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Vesper. Moon of a storm giant. Weather report: storm. Weather report for the last three hundred years: storm."],
		["Jax", "And somebody here posted us a parcel with no sender. A Builder key and a note: 'If found, deliver to whoever can still fly.'"],
		["Pip", "The postmark's this mesa. Stormwatch station. Somebody down there wanted a courier very badly."],
		["Hollis", "(over the station radio, crackling) Kestrel, this is Stormwatch. You're Vega Courier? You actually came. ...Come down to the station. Mind the lightning. And the pirates."],
		["Jax", "Pirates. Of course there are pirates."],
	], func():
		Game.quest_updated.emit("stormwatch")
		Game.notify.emit("Stormwatch station is just down the mesa.", Color(0.6, 0.9, 1.0))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.quests.has("returns_desk") or Game.at_stage("dead_letters", 1):
		opts.append(["Fly to Farthing.", func(): _travel("farthing", "farthing")])
		if Game.quests.has("golden_ticket"):
			opts.append(["Fly to Jubilee.", func(): _travel("jubilee", "jubilee")])
	opts.append(["Fly home to Haven Falls (Verdance).", func(): _travel("haven", "haven")])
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
		["Pip", "Clear skies over Vesper! I never thought I'd say that. Where to?" if Game.flags.has("stormbreak") else "The storm's still up, Jax. But the Kestrel's ready if you need her."],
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

# ================================================================== Stormwatch
func _talk_hollis() -> void:
	if Game.at_stage("stormwatch", 0):
		_talk([
			["Hollis", "(an old woman in a storm coat, goggles pushed up into white hair) So the parcel got through. I didn't think a stolen Syndicate drone could find its way out of this sky."],
			["Jax", "It found Vega Courier Co. My sister nearly opened it. It had a Builder key in it and your name."],
			["Hollis", "Hollis Brand. Keeper of Stormwatch, since my mother, and hers. We measure the storm. It's what we do. Vesper's storm is old - the Builders couldn't stop it, so they pinned it down instead."],
			["Hollis", "Three storm anchors on the high mesas - the Needle, the Anvil, the Spindle - and the Stormwell in the crater we call the Eye. They hold the worst of it off the flats. Kept people alive here for three centuries."],
			["Hollis", "Then the Board fell, and its security men didn't go home. They painted their ships red, called themselves the Gale Syndicate, and came here. Their captain's Maren Vex."],
			["Hollis", "Vex has clamped storm taps on all three anchors and she's pulling the power into a war machine in the Eye. The Thunderhead. She means to sell storms. Point it at a city, name your price."],
			["Pip", "Selling weather. That's the worst business plan I've ever heard. Also the most frightening."],
			["Jax", "The anchors are on top of those mesas. Sheer cliffs. How do I get up there?"],
			["Hollis", "The same way my sonde runners do. (she hands over a folded pack with orange wings) A Gust Glider. Vesper's rock is full of vents - the storm pushes air up through them like chimneys."],
			["Hollis", "Jump, and hold it. The glider opens when you're falling. Open it over a vent and the updraft will carry you right up. There's one by the weather mast. Ride it up to the deck - show me you won't splatter."],
		], func():
			Game.flags["glider"] = true
			Sfx.play("pickup")
			Game.notify.emit("Got the Gust Glider  -  in the air, HOLD jump to glide. Glide into a vent's updraft and it carries you up.", Color(0.55, 0.9, 1.0))
			Game.advance_quest("stormwatch"))
		return
	if Game.at_stage("eye_of_the_storm", 2):
		_final_talk()
		return
	if Game.flags.has("stormbreak"):
		_talk([
			["Hollis", ["The anemometer's barely turning. I've never seen it barely turning.", "Wren's out on the Needle watching the sunset. First one. She's been crying since lunch. Good crying.", "The log's still open. I'll keep writing it down. Clear. Clear. Clear."].pick_random()],
			_choice([
				["Show me your supplies.", func(): menus.open("shop")],
				["Just checking in.", func(): pass],
			]),
		])
		return
	_talk([
		["Hollis", ["Glide into the column and hold jump. Let the vent do the work.", "Lightning loves the flats. Up on the mesas it mostly leaves you be.", "The taps are Syndicate kit - shoot them to pieces. The anchors will do the rest."].pick_random()],
		_choice([
			["Show me your supplies.", func(): menus.open("shop")],
			["Later, Hollis.", func(): pass],
		]),
	])

func _on_mast_deck() -> void:
	if not Game.at_stage("stormwatch", 1) or dialogue.active:
		return
	_set_checkpoint(mast_deck + Vector3.UP * 0.3, player._facing)
	Game.advance_quest("stormwatch")
	Game.say("Hollis", "(over the radio) Ha! Up and down without splattering. Now the anchors, courier. Needle, Anvil, Spindle. Each one has a vent at its foot.")

func _talk_wren() -> void:
	if not Game.is_quest_done("stormwatch"):
		_talk([["Wren", ["Are you the courier? You've got a real ship! Mine's a balloon.", "Gran says I can't have the glider till I'm fourteen. I'm thirteen and three quarters."].pick_random()]])
		return
	if not Game.quests.has("stray_sondes"):
		_talk([
			["Wren", "You can glide! Good. I lost five weather sondes when the Syndicate shot my balloons down. They're stuck on top of things. High things."],
			["Wren", "One's on the mast deck. One's on the Needle. The other three came down on the little pinnacles - you can only get up those with a vent."],
			["Jax", "Five parcels on top of things. I'm a courier. That's the job."],
			["Wren", "Bring them back and I'll restring your glider. Wider wings! You'll go further and sink slower. Gran taught me."],
		], func():
			Game.start_quest("stray_sondes")
			var have := 0
			for k in 5:
				if Game.flags.has("sonde_%d" % k):
					have += 1
			Game.quests["stray_sondes"]["counter"] = have
			if have >= 5:
				Game.advance_quest("stray_sondes"))
		return
	if Game.at_stage("stray_sondes", 1):
		_talk([
			["Wren", "All five! And they still work! Gran's going to have so much data she won't speak for a week."],
			["Wren", "Give me the glider. (snip, knot, pull) Wider wings. Don't fly into anything."],
		], func():
			Game.advance_quest("stray_sondes")
			Game.upgrades["glider"] = mini(Game.upgrades.get("glider", 0) + 1, 3)
			Game.notify.emit("Gust Glider upgraded: Wide Wings rank %d" % Game.upgrades["glider"], Color(0.55, 0.9, 1.0)))
		return
	_talk([["Wren", ["When the storm stops I'm going to fly a balloon to the Anvil and back. Just to see.", "Hold jump in the column, let go to drop. Easy.", "Gran pretends she's not worried about you. She's worried about you."].pick_random()]])

func _take_sonde(i: int) -> void:
	Game.flags["sonde_%d" % i] = true
	sondes[i].visible = false
	Sfx.play("pickup", -2.0, 1.1)
	Game.add_quest_counter("stray_sondes")
	var have := 0
	for k in 5:
		if Game.flags.has("sonde_%d" % k):
			have += 1
	Game.notify.emit("Weather sonde recovered  (%d / 5)" % have, Color(0.55, 0.9, 1.0))

# ================================================================== Lightning Rods
func _on_tap_down(i: int) -> void:
	Game.flags["tap_%d" % i] = true
	Sfx.play("objective")
	_sync_counters()
	_wake_anchor(i, true)
	var have := _taps_down()
	Game.notify.emit("Storm anchor freed  (%d / 3)" % have, Color(0.55, 0.9, 1.0))
	if have >= 3:
		_talk([
			["Pip", "Three anchors, all awake! Look at the sky over Stormwatch - it's... lighter. Is that lighter?"],
			["Hollis", "(over the radio) The flats are calming. Not stopped - calming. But Vex still has the Stormwell. And her ship's still moored at Corsair Rock, loaded with every Syndicate gun on the moon."],
			["Hollis", "Corsair Rock's the big mesa north-east. There's a ramp up the west side. Cut the Squall Queen loose and Vex has nowhere to run."],
		])
	else:
		Game.say("Pip", ["Anchor's awake! Two to go.", "That's two! One more anchor."][have - 1])

func _wake_anchor(i: int, animate: bool) -> void:
	var a: Dictionary = anchors[i]
	for g in a["glows"]:
		(g as MeshInstance3D).material_override = Build.glow(Color(0.5, 0.9, 1.0), 3.0)
	var tap := taps[i]
	if tap.has_meta("cable"):
		var cable: Node3D = tap.get_meta("cable")
		cable.visible = false
	if animate:
		var top: Vector3 = a["top"]
		FX.flash(top, Color(0.6, 0.9, 1.0), 6.0, 0.5)
		FX.ring(top + Vector3.DOWN * 15.0, Color(0.6, 0.9, 1.0), 10.0, 0.6)
		Sfx.play_at("shield", top, 2.0, 0.6)
		var bolt := Build.box(self, Vector3(0.4, 80.0, 0.4), Build.glow(Color(0.85, 0.95, 1.0), 8.0), top + Vector3.UP * 40.0)
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := bolt.create_tween()
		tw.tween_property(bolt, "scale", Vector3(0.05, 1.0, 0.05), 0.6)
		tw.tween_callback(bolt.queue_free)

# ================================================================== Boarding Party
func _clamps_down() -> int:
	var n := 0
	for i in 3:
		if Game.flags.has("clamp_%d" % i):
			n += 1
	return n

func _on_near_dock() -> void:
	if Game.flags.has("dock_alarm") or _alive_dock() == 0 or not Game.flags.has("glider"):
		return
	Game.flags["dock_alarm"] = true
	Sfx.set_music("battle")
	Game.say("Vex", "(over the Syndicate band, amused) A courier? On my rock? Rook, sign for him.")

func _on_clamp_down(i: int) -> void:
	Game.flags["clamp_%d" % i] = true
	Sfx.play("objective")
	_sync_counters()
	mooring_lines[i].visible = false
	var have := _clamps_down()
	Game.notify.emit("Mooring clamp broken  (%d / 3)" % have, Color(1.0, 0.6, 0.45))
	if have >= 3:
		_release_queen(true)
	if Game.at_stage("boarding_party", 1) and _alive_dock() == 0:
		_dock_cleared()

func _release_queen(animate: bool) -> void:
	for l in mooring_lines:
		l.visible = false
	if not animate:
		squall_queen.visible = false
		return
	var tw := squall_queen.create_tween()
	tw.tween_property(squall_queen, "global_position", squall_queen.global_position + Vector3(70, 60, -30), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(squall_queen, "rotation:z", 0.25, 9.0)
	tw.tween_callback(func(): squall_queen.visible = false)
	Game.say("Pip", "The Queen's loose! She's drifting off with all their guns! ...Nobody's at the wheel. Vex isn't aboard.")

func _alive_dock() -> int:
	var n := 0
	for e in _dock_alive:
		if is_instance_valid(e) and not e.get("_dead"):
			n += 1
	return n

func _on_dock_enemy_down(e: Enemy) -> void:
	_dock_alive.erase(e)
	if _dock_alive.is_empty():
		Game.flags["dock_clear"] = true
		Sfx.set_music("vesper")
		if Game.at_stage("boarding_party", 1):
			_dock_cleared()
		else:
			Game.say("Pip", "Dock's clear! Now the clamps, Jax.")

func _dock_cleared() -> void:
	Game.advance_quest("boarding_party")
	_korr_arrives(true)

func _korr_arrives(animate: bool) -> void:
	npcs["korr"].visible = true
	if verdict == null:
		verdict = Tidelands.frigate(self, _cl(-22.0, -16.0, 9.0), deg_to_rad(-30.0), 0.42)
		Build.label(verdict, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)
	if animate:
		Game.say("Korr", "(setting the Verdict down on the rock) Vega. Heard there were Board deserters here selling weather. Come and talk.")

func _talk_korr() -> void:
	if Game.at_stage("boarding_party", 2):
		_talk([
			["Korr", "Maren Vex. I trained her, back when we both wore the yellow. Best pilot in Board security. Worst instincts."],
			["Korr", "When the Board went under she took three squads and every ship that would fly. Now she's in the Eye, sitting in that Thunderhead, drinking from the Stormwell."],
			["Jax", "How do I hurt a flying saucer full of lightning?"],
			["Korr", "From above. Its belly's armour plate - Board standard, I signed for it. The storm core's in a well on top, open to the sky, because the thing breathes through it."],
			["Korr", "The Eye's got vents, same as the flats. Ride one up past it and shoot down. She'll throw lightning at you in mid-air, and she'll try to blow you out of the column with a gale. Sidestep it."],
			["Pip", "Glide up, look down, shoot the glowy bit. I can explain that to Jax."],
			["Korr", "Bring her down, Vega. I'll be waiting with the cuffs. Again."],
		], func(): Game.advance_quest("boarding_party"))
		return
	if Game.is_quest_done("boarding_party") and not Game.quests.has("quartermaster") and not Game.flags.has("stormbreak"):
		_talk([
			["Korr", "One more, if you're feeling generous. The Quartermaster. He ran Board supply on six worlds, and now he runs Vex's. Sits up on Gallows Mesa, south-east, counting stolen crates."],
			["Korr", "There's a vent at the foot of the mesa. He's got guards and a riot shield. Jam him or tether him, your call."],
		], func():
			Game.start_quest("quartermaster")
			if Game.flags.has("quartermaster_dead"):
				Game.advance_quest("quartermaster"))
		return
	if Game.at_stage("quartermaster", 1):
		_talk([
			["Korr", "The Quartermaster's been retired. His ledger says Vex owes him money. Ha. Here - his crate fund. Spend it on something with wings."],
		], func(): Game.advance_quest("quartermaster"))
		return
	if Game.flags.has("stormbreak"):
		_talk([["Korr", ["Vex is in the brig. She asked for a window seat. I said no.", "Sun's out. On Vesper. I'll put it in the report and nobody will believe it.", "You're a decent pilot for a man with a backpack, Vega."].pick_random()]])
		return
	_talk([["Korr", ["From above, Vega. Never from below.", "Watch for the cone. When it glows, move sideways.", "If she chokes a vent, use another."].pick_random()]])

# ================================================================== Eye of the Storm
func _on_reach_eye() -> void:
	if not Game.at_stage("eye_of_the_storm", 0) or dialogue.active:
		return
	var ea := Stormfront.eye_entry_angle()
	_set_checkpoint(markers["eye"].global_position + Vector3.UP * 0.3, -ea - PI * 0.5)
	Game.advance_quest("eye_of_the_storm")

func _on_enter_arena() -> void:
	if dialogue.active or _fight:
		return
	if not Game.quests.has("eye_of_the_storm") or Game.quest_stage("eye_of_the_storm") > 1 or Game.is_quest_done("eye_of_the_storm"):
		return
	if thunderhead == null or thunderhead._dead or not markers.has("thunderhead"):
		return
	if Game.at_stage("eye_of_the_storm", 0):
		Game.advance_quest("eye_of_the_storm")
	if Game.flags.has("vex_met"):
		_start_fight()
		return
	Game.flags["vex_met"] = true
	_fight = true
	player.controls_enabled = false
	_set_seal(true)
	Sfx.play("shield", -2.0, 0.6)
	await get_tree().create_timer(1.2).timeout
	_talk([
		["Vex", "(the Thunderhead turns over the Stormwell, and a woman's voice comes over its speakers, bored) So you're the courier who keeps breaking Board property. Jax Vega."],
		["Jax", "Maren Vex. Korr says hello."],
		["Vex", "Korr says a great many things. Do you know what a storm is worth, courier? A storm parked over a city for a week. They'll pay anything to make it stop."],
		["Jax", "These people have been living under this storm for three hundred years. You're going to sell it?"],
		["Vex", "I'm going to rent it. I'm not a monster. Now get out of my Eye, or I'll show you what three hundred years of weather feels like all at once."],
		["Pip", "Jax. Vents. Up. Shoot down. Quickly, please."],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_seal(true)
	var ea := Stormfront.eye_entry_angle()
	_set_checkpoint(_fe(0.5) + Vector3(cos(ea) * (Stormfront.ARENA_R - 5.0), 0, sin(ea) * (Stormfront.ARENA_R - 5.0)), -ea - PI * 0.5)
	hud.show_area("THE THUNDERHEAD")
	Sfx.set_music("thunderhead")
	if not thunderhead.active:
		thunderhead.activate()
	Game.notify.emit("Its belly is armoured. Glide into a vent (hold jump), ride the updraft above it, and shoot down into the core. Move out of lightning rings; sidestep the gale.", Color(0.55, 0.9, 1.0))

func _on_thunderhead_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Vex", "Cute. Boys - skiffs. Knock the bird out of the sky.")
	elif phase == 3:
		Game.say("Vex", "Fine. All of it, then. Every volt in the Well.")

func _on_thunderhead_reinforcements() -> void:
	var c := _fe()
	var kinds := ["hornet", "trooper", "hornet"] if thunderhead.phase == 2 else ["hornet", "aegis", "hornet"]
	for k in kinds.size():
		var a := Stormfront.eye_entry_angle() + PI + (k - 1) * 0.8
		var p := c + Vector3(cos(a) * (Stormfront.ARENA_R - 8.0), 0.5 if kinds[k] != "hornet" else 6.0, sin(a) * (Stormfront.ARENA_R - 8.0))
		var en := Enemy.create(kinds[k], p)
		en.aggro_range = 60.0
		add_child(en)
		en.active = true
		_reinforcements.append(en)
		FX.flash(p + Vector3.UP, Color(1.0, 0.5, 0.4), 1.6, 0.3)
		FX.ring(p + Vector3.UP * 0.1, Color(1.0, 0.5, 0.4), 3.0, 0.4)

func _on_thunderhead_defeated() -> void:
	_fight = false
	markers.erase("thunderhead")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(1.0, 0.5, 0.4), 1.4, 0.3)
			e.queue_free()
	_reinforcements.clear()
	player.controls_enabled = false
	await get_tree().create_timer(0.8).timeout
	_talk([
		["Vex", "(climbing out of the smoking cockpit, coughing) ...Do you know how much that machine cost?"],
		["Jax", "Somebody else's storm, by the sound of it."],
		["Korr", "(striding in through the gap with a pair of cuffs) Maren. You always did fly too low."],
		["Vex", "Silas. ...You trained me to fly low."],
		["Korr", "I trained you to come home. You missed that lesson. Hands."],
		["Pip", "Jax - the Stormwell. It's waking up. All three anchors are talking to it. I think... I think it's finally getting the whole message."],
	], func():
		_set_seal(false)
		_stormbreak())

func _light_stormwell() -> void:
	for g in stormwell_glows:
		g.material_override = Build.glow(Color(0.5, 0.9, 1.0), 3.0)

func _stormbreak() -> void:
	Game.flags["stormbreak"] = true
	_light_stormwell()
	var c := _fe()
	FX.flash(c + Vector3.UP * 3.0, Color(0.6, 0.9, 1.0), 14.0, 1.0)
	FX.ring(c + Vector3.UP * 0.3, Color(0.6, 0.9, 1.0), 40.0, 1.2)
	Sfx.play("shield", 4.0, 0.4)
	player._shake = 0.8
	rain.emitting = false
	Grade.weather.call_deferred("vesper")
	if has_node("CloudDome"):
		$CloudDome.change(0.32, Color(1.0, 0.9, 0.78), Color(0.66, 0.62, 0.74), 6.0)
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sm, "sky_top_color", Color(0.22, 0.42, 0.75), 6.0)
	tw.tween_property(sm, "sky_horizon_color", Color(0.95, 0.75, 0.55), 6.0)
	tw.tween_property(sm, "ground_horizon_color", Color(0.8, 0.6, 0.45), 6.0)
	tw.tween_property(env, "fog_light_color", Color(0.9, 0.72, 0.55), 6.0)
	tw.tween_property(env, "fog_density", 0.0025, 6.0)
	tw.tween_property(env, "ambient_light_energy", 0.95, 6.0)
	tw.tween_property(sun, "light_color", Color(1.0, 0.85, 0.65), 6.0)
	tw.tween_property(sun, "light_energy", 1.3, 6.0)
	tw.tween_property(sun, "rotation_degrees", Vector3(-28, 40, 0), 6.0)
	tw.chain().tween_callback(func(): _set_sky(true))
	Sfx.start_ambience("vesper_clear")
	Sfx.set_music("home")
	hud.show_area("STORMBREAK")
	Game.advance_quest("eye_of_the_storm")
	Game.save_game()
	await get_tree().create_timer(3.0).timeout
	_talk([
		["Hollis", "(over the radio, her voice shaking) Courier. ...Courier, look up."],
		["Pip", "Jax. That's the sun. On Vesper. That's the actual sun."],
		["Hollis", "Three hundred years. My mother never saw it. Her mother never saw it. Come back to the station. Please. I want to say this to your face."],
	])

func _final_talk() -> void:
	_talk([
		["Hollis", "(outside the station, the anemometer barely turning, gold light across the mesa) Look at it. You can see the Anvil from here. You can see the far edge of the flats."],
		["Hollis", "We kept the log every hour for three hundred years. 'Storm.' 'Storm.' 'Storm.' I just wrote the first new word."],
		["Jax", "What did you write?"],
		["Hollis", "'Clear.' Then I sat down for a while."],
		["Wren", "(running up, out of breath) Gran! Gran, there's a shadow! I've got a shadow!"],
		["Korr", "(over the radio) Vex is in the brig. The Syndicate's other ships are surrendering to a moon with no storm and nowhere to hide. Good work, Vega."],
		["Hollis", "Your parcel, courier. I sent it out with a stolen drone and a prayer. Delivered to whoever could still fly."],
		["Jax", "Vega Courier Co. Recipient: Vesper. Contents: one sky. ...Delivered."],
		["Pip", "Signed for. Finally. I love it when they sign."],
	], func():
		Game.advance_quest("eye_of_the_storm")
		Game.flags["vesper_done"] = true
		Game.save_game()
		_show_end_panel())

func _sides_done() -> int:
	var n := 0
	for q in QuestData.SIDE_QUESTS:
		if Game.is_quest_done(q):
			n += 1
	return n

func _show_end_panel() -> void:
	player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_end_panel = CanvasLayer.new()
	_end_panel.layer = 50
	add_child(_end_panel)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.04, 0.06, 0.0)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_panel.add_child(back)
	back.create_tween().tween_property(back, "color:a", 0.75, 1.5)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.07, 0.1, 0.95)
	sb.border_color = Color(0.5, 0.85, 1.0)
	sb.border_width_top = 3
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 30
	sb.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(720, 500)
	panel.position = Vector2(-360, -250)
	_end_panel.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var played := "Time played: %d:%02d" % [int(Game.play_time / 3600.0), int(Game.play_time / 60.0) % 60] if Game.play_time >= 3600.0 else "Time played: %d:%02d" % [int(Game.play_time / 60.0), int(Game.play_time) % 60]
	var lines := [
		["EPISODE 11 COMPLETE", 38, Color(0.55, 0.9, 1.0)],
		["STORMBREAK", 22, Color(1.0, 0.7, 0.35)],
		["Vex is in irons, the Syndicate is grounded, and Vesper has seen the sun.", 18, Color(0.85, 0.9, 0.95)],
		["", 8, Color.WHITE],
		["Level %d   |   %d credits" % [Game.level, Game.credits], 22, Color.WHITE],
		["Robots defeated: %d" % Game.enemies_defeated, 20, Color(0.9, 0.9, 0.9)],
		["Side missions completed: %d / %d" % [_sides_done(), QuestData.SIDE_QUESTS.size()], 20, Color(0.9, 0.9, 0.9)],
		[played, 20, Color(0.9, 0.9, 0.9)],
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
	stay.text = "Keep exploring Vesper (and every world you've visited)"
	stay.custom_minimum_size = Vector2(0, 50)
	stay.add_theme_font_size_override("font_size", 20)
	stay.pressed.connect(close_end_panel)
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

func close_end_panel() -> void:
	if _end_panel == null:
		return
	_end_panel.queue_free()
	_end_panel = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.player_position = player.global_position
	Game.has_position = true
	Game.save_game()
	Game.notify.emit("Vesper's sky is clear. The Kestrel can take you anywhere you've been.", Color(0.55, 0.9, 1.0))
	_call_from_rina()

## Episode 12 begins with a call from home.
func _call_from_rina() -> void:
	if Game.quests.has("dead_letters"):
		return
	Game.start_quest("dead_letters")
	Game.say("Rina", "(over the radio) Jax, it's me. Somebody is stealing the POST. All of it. Come home, would you?")

# ================================================================== side jobs
func _on_quartermaster_down(_e: Enemy) -> void:
	Game.flags["quartermaster_dead"] = true
	markers.erase("quartermaster")
	if Game.at_stage("quartermaster", 0):
		Game.advance_quest("quartermaster")
		Game.say("Pip", "The Quartermaster's been discharged. Korr will want to know.")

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
	if _fight and thunderhead:
		_fight = false
		Sfx.set_music("vesper")
		markers.erase("thunderhead")
		thunderhead.queue_free()
		for v in eye_vents:
			v.set_active(true)
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_thunderhead(false)
		_set_seal(false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Ow. Again.", "Still here. Still annoyed.", "Lightning. Hate it."].pick_random())
