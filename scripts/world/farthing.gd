extends Node3D
## Farthing, the Dead Letter World: Episode 12. The Builders made one world to hold every parcel their lanes could not
## deliver, and a machine to look after it, the Grand Sorter. It slept for eleven thousand years. When the storm broke over
## Vesper the lanes woke up, and so did it, and now it is collecting things that were never lost: Rina's drones, half the
## post in the galaxy, and one or two people.
## Clementine Postle, a rival courier who has been stuck here for six years, gives Jax the Postmark: stamp a spot, then
## snap back to it. With it he can take the three great seals out of sorting yards that slam shut the moment one is
## lifted. The seals open the Great Sorting Hall. The oldest parcel in the Archive turns out to be addressed to the
## Postmaster itself, and nobody has ever delivered it.
## Two side jobs: Clementine's lost postcards, and Korr's bounty on the Stamp Collector.

const QuestData := preload("res://scripts/quests.gd")
const YARD_HIGH := 9.0
const NAMES := ["FRAGILE", "PERISHABLE", "OVERDUE"]
const TINTS := [Color(0.35, 0.8, 1.0), Color(0.5, 1.0, 0.6), Color(1.0, 0.65, 0.25)]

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
var triggers: Array = []
var yards: Array = []          # one dictionary per sorting yard, and the practice bay last
var chutes: Array = []         # [position, landing, flight time, enabled callable, node]
var belts: Array = []
var presses: Array = []        # [ram, base height, phase, x, z, near, far]
var glass: Array = []          # fragile platforms: [body, home, timer]
var cards: Array[Node3D] = []
var gates: Array[Node3D] = []
var gate_body: StaticBody3D
var oldest: Node3D
var arena_seal: StaticBody3D
var sorter: GrandSorter
var verdict: Node3D
var stream: Array[MultiMeshInstance3D] = []
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _area := ""
var _reinforcements: Array = []
var _ambushes := {}
var _t := 0.0
var _seen := {}
var _end_panel: CanvasLayer
var _chute_cd := 0.0
var _stream_dir := 1.0
var _inside_bar := -1

func _ready() -> void:
	Game.in_menu = false
	Game.location = "farthing"
	Game.markers = markers
	Terrain.height_override = Postlands.height_at
	Terrain.water_level = Postlands.WATER_H
	get_tree().paused = false
	if Game.quests.has("dead_letters") and not Game.is_quest_done("dead_letters"):
		Game.advance_quest("dead_letters", 1)
		Game.advance_quest("dead_letters")
	if not Game.quests.has("returns_desk"):
		Game.start_quest("returns_desk", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_foliage()
	_build_desk()
	_build_yards()
	_build_archive()
	_build_hall()
	_build_camp()
	_build_cards()
	_build_stream()
	_build_npcs()
	TallOrder.add_to(self)
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Farthing built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("farthing")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("farthing_intro"):
		_intro()
	else:
		hud.show_area("FARTHING\nThe Dead Letter World")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.24, 0.5, 0.78)
	sm.sky_horizon_color = Color(0.98, 0.86, 0.66)
	sm.ground_horizon_color = Color(0.9, 0.74, 0.52)
	sm.ground_bottom_color = Color(0.4, 0.3, 0.18)
	sm.sky_curve = 0.13
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.82, 0.62)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.2
	env.fog_aerial_perspective = 0.35
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.88, 0.68)
	sun.light_energy = 1.35
	sun.rotation_degrees = Vector3(-34, 38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.4
	add_child(sun)
	# Farthing's moon, franked with a postmark
	var moon := Build.pivot(self, Vector3(-420, 330, -520))
	Build.sphere(moon, 70.0, Build.plain(Color(0.96, 0.9, 0.78), 0.9), Vector3.ZERO, Vector3.ONE, 40).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.look_at(Vector3.ZERO, Vector3.UP)
	for r in [[44.0, 47.0], [31.0, 33.0]]:
		Build.torus(moon, r[0], r[1], Build.glow(Color(0.85, 0.35, 0.28), 0.6), Vector3(0, 0, -57.0), Vector3(90, 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Heaps of undelivered post on the horizon
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 34:
		var a := i * TAU / 34.0 + rng.randf_range(-0.07, 0.07)
		var d := rng.randf_range(360.0, 470.0)
		var w := rng.randf_range(50.0, 90.0)
		var y := 0.0
		for k in rng.randi_range(2, 4):
			var h := w * rng.randf_range(0.5, 0.8)
			var tint := Color(0.78, 0.57, 0.35).lerp([Color(0.85, 0.3, 0.24), Color(0.25, 0.42, 0.6), Color(0.95, 0.85, 0.62)][rng.randi() % 3], rng.randf_range(0.0, 0.55))
			Models.place(self, "post/parcel", Vector3(sin(a) * d, y + h * 0.5, cos(a) * d), rng.randf() * 90.0, Vector3(w, h, w * 0.9), {"canvas_card": tint}, {"shadow": false, "bump": 0.0})
			y += h
			w *= rng.randf_range(0.6, 0.8)

func _build_terrain() -> void:
	var res := Postlands.RES
	var half := Postlands.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Postlands.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Postlands.ground_color(x, z, h, Postlands.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "farthing")
	GroundCover.add_to(self, "farthing", Postlands.bare_distance)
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
	var p := Vector2(x, z)
	if Quarter.covers("farthing", p, margin) or TallOrder.on(p, margin):
		return false
	return absf(x) < 184.0 and absf(z) < 184.0 and Postlands.path_distance(p) > 2.6 + margin and not Postlands.in_zone(p, margin)

func _build_foliage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	var mat := Foliage.make_material(0.0, 0.1)
	var solid := StaticBody3D.new()
	add_child(solid)
	var trees := []
	var tints := []
	var bushes := []
	var bush_tints := []
	var leaf := [Color(1.0, 1.0, 1.0), Color(0.95, 0.62, 0.55), Color(1.05, 1.35, 0.9), Color(0.9, 0.5, 0.62)]
	for i in 420:
		var x := rng.randf_range(-184, 184)
		var z := rng.randf_range(-184, 184)
		var s := rng.randf_range(0.9, 1.8)
		var tint: Color = leaf[rng.randi() % 4]
		if not _ok_for_plant(x, z, 3.0) or rng.randf() > 0.62:
			continue
		var at := _sp(x, z, -0.15)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at))
		tints.append(tint)
		Build.collider_cyl(solid, 0.35 * s, 5.0 * s, at + Vector3(0, 2.5 * s, 0))
	for i in 520:
		var x := rng.randf_range(-184, 184)
		var z := rng.randf_range(-184, 184)
		if not _ok_for_plant(x, z, 1.0):
			continue
		bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.1)), _sp(x, z, -0.1)))
		bush_tints.append([Color(1.5, 0.95, 0.5), Color(1.7, 0.6, 0.45), Color(1.2, 1.05, 0.5)][rng.randi() % 3])
	Foliage.scatter(self, Foliage.plant("copperleaf"), trees, mat, tints)
	Foliage.scatter(self, Foliage.bush(), bushes, mat, bush_tints)
	# Lost post lying about in the meadows, from hatbox to wardrobe
	for i in 150:
		var x := rng.randf_range(-180, 180)
		var z := rng.randf_range(-180, 180)
		var s := rng.randf_range(0.7, 2.2)
		var yaw := rng.randf() * 360.0
		if not _ok_for_plant(x, z, 2.0 + s):
			continue
		if i % 4 == 0:
			var m := Models.place(self, "parcel_stack", _sp(x, z, -0.25), yaw, s * 0.9)
			var b := StaticBody3D.new()
			m.add_child(b)
			Build.collider_box(b, Vector3(2.0, 1.6, 1.8), Vector3(0, 0.8, 0))
			Build.collider_box(b, Vector3(1.4, 1.0, 1.3), Vector3(-0.2, 2.1, 0))
		else:
			Postlands.parcel(self, _sp(x, z, -0.25), Vector3(s * 1.2, s, s) * rng.randf_range(0.8, 1.5), yaw, Color(0.78, 0.57, 0.35).lerp([Color(0.85, 0.32, 0.25), Color(0.3, 0.45, 0.62), Color(0.95, 0.86, 0.66)][i % 3], rng.randf_range(0.0, 0.6)))
	# Pillar boxes and lamps along the roads
	for path in Postlands.PATHS:
		for k in range(path.size() - 1):
			var a: Vector2 = path[k]
			var b: Vector2 = path[k + 1]
			var side := (b - a).normalized().rotated(PI * 0.5) * 3.4
			for j in int(a.distance_to(b) / 26.0):
				var q := a.lerp(b, (j + 0.5) * 26.0 / a.distance_to(b)) + side * (1.0 if j % 2 == 0 else -1.0)
				if Postlands.in_zone(q, -4.0) or Postlands.path_distance(q) < 2.4:
					continue
				if j % 3 == 1:
					Models.place(self, "post_box", _sp(q.x, q.y, -0.05), rng.randf() * 360.0, 1.15)
					Build.collider_cyl(solid, 0.5, 2.0, _sp(q.x, q.y, 1.0))
				else:
					Postlands.lamp(self, _sp(q.x, q.y, -0.05))

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

func _sp(x: float, z: float, lift := 0.0) -> Vector3:
	return Postlands.point(x, z, lift)

func _vp(v: Vector2, lift := 0.0) -> Vector3:
	return Postlands.point(v.x, v.y, lift)

# ================================================================== places
func _build_desk() -> void:
	ship_root = Structures.ship(self, _vp(Postlands.LANDING) + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	var d := Postlands.DESK
	Postlands.office(self, _vp(d + Vector2(2, -8), -0.1), 0.0, Vector3(12, 5.4, 6), "WINDOW ONE  -  RETURNS")
	Postlands.office(self, _vp(d + Vector2(-13, 0), -0.1), 90.0, Vector3(8, 4.4, 5), "SUNDRIES")
	Postlands.office(self, _vp(d + Vector2(14, 3), -0.1), -70.0, Vector3(7, 4.2, 5), "LOST PROPERTY")
	Models.place(self, "clock_tower", _vp(d + Vector2(13, -13), -0.2), 0.0, 0.85)
	var tb := StaticBody3D.new()
	add_child(tb)
	Build.collider_box(tb, Vector3(5.8, 14.0, 5.8), _vp(d + Vector2(13, -13), 7.0))
	for k in 5:
		var a := k * TAU / 5.0 + 0.5
		Postlands.lamp(self, _vp(d + Vector2(cos(a), sin(a)) * 11.5))
	for q in [Vector2(-6, 8), Vector2(7, 9), Vector2(-3, -3)]:
		Models.place(self, "post_box", _vp(d + q), 20.0, 1.2)
	for q in [Vector2(-9, 10, ), Vector2(9, -2), Vector2(-7, -9)]:
		Models.place(self, "parcel_stack", _vp(d + q, -0.05), q.x * 20.0, 0.9)
	_marker("desk", _vp(d, 1.0))

func _add_chute(at: Vector3, to: Vector3, time: float, color: Color, on: Callable) -> void:
	chutes.append([at, to, time, on, Postlands.chute(self, at, color)])

func _build_yards() -> void:
	for i in 3:
		var c := _vp(Postlands.YARDS[i])
		var y := Postlands.yard(self, c, Postlands.YARD_HALF, YARD_HIGH, NAMES[i], TINTS[i])
		y["c"] = c
		y["half"] = Postlands.YARD_HALF
		y["name"] = NAMES[i]
		y["wave"] = []
		y["state"] = "ready"           # ready, lifted (seal in hand, shutters down), done
		yards.append(y)
		# The way in, and a way out that only opens once the alarm has been beaten the hard way
		var out: Vector2 = [Vector2(-1, 0), Vector2(-1, 0), Vector2(-1, 0)][i]
		var o3 := Vector3(out.x, 0, out.y)
		var idx := i
		_add_chute(c + o3 * (Postlands.YARD_HALF + 6.0), c + o3 * (Postlands.YARD_HALF - 5.0) + Vector3.UP * 0.2, 2.25, TINTS[i], func(): return yards[idx]["state"] != "lifted")
		_add_chute(c + o3 * (Postlands.YARD_HALF - 3.0) + Vector3(0, 0, 10.0), c + o3 * (Postlands.YARD_HALF + 9.0) + Vector3(0, 0.2, 5.0), 2.3, Color(0.6, 1.0, 0.6), func(): return yards[idx]["state"] != "lifted")
		y["entry"] = c + o3 * (Postlands.YARD_HALF + 9.0)
	_fill_fragile(yards[0])
	_fill_perishable(yards[1])
	_fill_overdue(yards[2])
	# The practice bay behind Window One: a small cage with Clementine's parcel in it
	var bc := _vp(Postlands.BAY)
	var bay := Postlands.yard(self, bc, 5.0, 7.0, "", Color(1.0, 0.6, 0.4), false)
	bay.merge({"c": bc, "half": 5.0, "name": "PRACTICE BAY", "wave": [], "state": "ready", "entry": bc + Vector3(-9, 0, 0)})
	yards.append(bay)
	_add_chute(bc + Vector3(-9, 0, 0), bc + Vector3(-1.5, 0.2, 0), 1.95, Color(1.0, 0.6, 0.4), func(): return yards[3]["state"] == "ready")
	Build.label(self, "PRACTICE BAY", bc + Vector3(0, 9.0, 0), Color(1.0, 0.85, 0.6), 64)
	bay["seal"] = Postlands.parcel(self, bc + Vector3(2.5, 0, 0), Vector3(0.7, 0.5, 0.6), 20.0)
	(bay["seal"] as StaticBody3D).collision_layer = 0
	_seal_use(3, bc + Vector3(2.5, 0.5, 0), "Pick up Clementine's parcel")
	_marker("bay", bc + Vector3(-9, 2.0, 0))
	for i in 3:
		_marker("seal_%d" % i, yards[i]["entry"] + Vector3.UP * 2.0)
	_marker("seal", yards[0]["entry"] + Vector3.UP * 2.0)

func _place_seal(i: int, at: Vector3) -> void:
	Postlands.pedestal(self, at)
	yards[i]["seal"] = Postlands.seal(self, at + Vector3(0, 2.1, 0), TINTS[i])
	_seal_use(i, at + Vector3(0, 1.0, 0), "Take the %s seal" % NAMES[i].capitalize())

func _seal_use(i: int, at: Vector3, prompt: String) -> void:
	yards[i]["seal_at"] = at
	Interactable.create(self, at, prompt, func(): _lift(i), 2.8, func():
		return yards[i]["state"] == "ready" and Game.flags.has("postmark"))

func _fill_fragile(y: Dictionary) -> void:
	# A climb up stacked parcels, over glass that does not like being stood on
	var c: Vector3 = y["c"]
	for s in [[Vector3(-9, 0, -8), Vector3(5, 1.6, 5), 8.0], [Vector3(-9.5, 0, -14), Vector3(4.5, 3.4, 4.5), -6.0], [Vector3(10.5, 0, -12), Vector3(6, 5.4, 6), 4.0], [Vector3(13.0, 0, 3), Vector3(4.5, 3.8, 4.5), 12.0],
			[Vector3(11.5, 5.4, -13.0), Vector3(1.6, 1.0, 1.6), 30.0], [Vector3(2, 0, 9), Vector3(4, 2.2, 3.4), 24.0], [Vector3(-3, 0, 13), Vector3(3, 1.4, 3), -14.0]]:
		Postlands.parcel(self, c + s[0], s[1], s[2], Color(0.78, 0.57, 0.35).lerp(Color(0.35, 0.6, 0.8), 0.3))
	for g in [Vector3(-4.6, 4.0, -13.6), Vector3(-0.6, 4.5, -13.0), Vector3(3.4, 5.0, -12.6)]:
		var b := StaticBody3D.new()
		add_child(b)
		b.global_position = c + g
		Build.box(b, Vector3(2.7, 0.22, 2.7), Build.mat(Color(0.6, 0.9, 1.0, 0.5), 0.06, 0.1))
		Build.box(b, Vector3(2.8, 0.1, 0.12), Build.glow(Color(0.5, 0.9, 1.0), 1.5), Vector3(0, 0, 1.35)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.box(b, Vector3(2.8, 0.1, 0.12), Build.glow(Color(0.5, 0.9, 1.0), 1.5), Vector3(0, 0, -1.35)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.collider_box(b, Vector3(2.7, 0.22, 2.7), Vector3.ZERO)
		glass.append([b, b.global_position, -1.0])
	_place_seal(0, c + Vector3(9.4, 5.4, -11.0))

func _fill_perishable(y: Dictionary) -> void:
	# One long belt running the wrong way, under three stamping presses, between two cold stores
	var c: Vector3 = y["c"]
	var frost := Build.mat(Color(0.82, 0.93, 0.97), 0.35, 0.1, 0.0, "plates")
	for sz in [-1, 1]:
		Build.solid_box(self, Vector3(23.0, 6.0, 12.0), frost, c + Vector3(5.5, 3.0, sz * 11.0))
		for k in 4:
			Build.box(self, Vector3(3.0, 3.6, 0.2), Build.mat(Color(0.4, 0.6, 0.72), 0.4, 0.4, 0.0, "corrugated"), c + Vector3(-2.5 + k * 5.4, 2.4, sz * 4.95))
			Build.box(self, Vector3(1.6, 0.35, 0.12), Build.glow(Color(0.5, 1.0, 0.65), 1.4), c + Vector3(-2.5 + k * 5.4, 4.7, sz * 4.95)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	belts.append(Postlands.conveyor(self, c + Vector3(3.0, 0, 0), 19.0, 5.6, -90.0, 4.4))
	for k in 3:
		var p := Models.place(self, "sorting_press", c + Vector3(-3.0 + k * 6.0, 0.1, 0), 90.0, 1.32)
		var ram := p.find_child("ram", true, false) as Node3D
		presses.append([ram, ram.position.y, k * 0.9, c.x - 3.0 + k * 6.0, c.z, 1.5, 2.6, false])
	_place_seal(1, c + Vector3(15.0, 0, 0))

func _fill_overdue(y: Dictionary) -> void:
	# A warehouse of parcels, some of which are waiting for somebody to come close
	var c: Vector3 = y["c"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for row in 3:
		for k in 5:
			if (row + k) % 4 == 3:
				continue
			var at := c + Vector3(-6.0 + row * 7.0, 0, -12.5 + k * 6.2)
			var s := Vector3(rng.randf_range(2.6, 3.4), rng.randf_range(2.8, 4.4), rng.randf_range(3.0, 4.4))
			Postlands.parcel(self, at, s, rng.randf_range(-8, 8), Color(0.78, 0.57, 0.35).lerp(Color(0.8, 0.4, 0.25), rng.randf() * 0.5))
			if rng.randf() < 0.6:
				Postlands.parcel(self, at + Vector3(0, s.y, 0), s * 0.6, rng.randf_range(-30, 30))
	_place_seal(2, c + Vector3(14.0, 0, 0))

func _build_archive() -> void:
	var c := _vp(Postlands.ARCHIVE)
	for k in 10:
		var a := k * TAU / 10.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 9.0
		Models.place(self, "post/pillar", p, 90.0 - rad_to_deg(a))
		var b := StaticBody3D.new()
		add_child(b)
		Build.collider_cyl(b, 0.8, 7.0, p + Vector3(0, 3.5, 0))
	Models.place(self, "post/rotunda", c + Vector3(0, 7.0, 0)).name = "ArchiveDome"
	Build.cyl(self, 9.5, 0.3, Build.mat(Color(0.85, 0.78, 0.64), 0.6, 0.0, 0.0, "paving"), c + Vector3(0, 0.02, 0), Vector3.ZERO, 9.5, 40)
	Build.label(self, "THE ARCHIVE", c + Vector3(0, 18.4, 0), Color(1.0, 0.93, 0.76), 72)
	Postlands.pedestal(self, c + Vector3(0, 0.1, 0))
	oldest = _oldest_parcel(self, c + Vector3(0, 1.5, 0))
	Interactable.create(self, c + Vector3(0, 1.2, 0), "Take the oldest parcel in the galaxy", _take_oldest, 2.8, func(): return Game.at_stage("special_delivery", 0))
	_marker("oldest", c + Vector3(0, 3.6, 0))
	for q in [Vector2(13, 5), Vector2(-12, 7), Vector2(5, -14)]:
		Models.place(self, "parcel_stack", _vp(Postlands.ARCHIVE + q, -0.1), q.x * 11.0, 1.1)

func _oldest_parcel(parent: Node3D, at: Vector3) -> Node3D:
	var n := Build.pivot(parent, at)
	Build.box(n, Vector3(0.9, 0.62, 0.7), Build.mat(Color(0.55, 0.42, 0.62), 0.8, 0.0, 0.0, "cloth"), Vector3(0, 0.31, 0))
	Build.box(n, Vector3(0.1, 0.65, 0.73), Build.glow(Color(0.45, 1.0, 0.9), 1.6), Vector3(0, 0.31, 0))
	Build.box(n, Vector3(0.93, 0.65, 0.1), Build.glow(Color(0.45, 1.0, 0.9), 1.6), Vector3(0, 0.31, 0))
	return n

func _build_hall() -> void:
	var c := _vp(Postlands.HALL)
	var e := Postlands.entry_dir()
	var ea := atan2(e.y, e.x)
	# A ring of pigeonholes three storeys high, open to the south-west
	var n := 26
	var bays := []
	var shelves := []
	for k in n:
		var a := ea + PI + (k - (n - 1) * 0.5) * (TAU - 0.52) / n
		var d := Vector3(cos(a), 0, sin(a))
		var yaw := rad_to_deg(atan2(-d.x, -d.z))
		var at := c + d * (Postlands.ARENA_R + 2.2)
		var high := 11.0 + (k % 3) * 1.6
		Build.solid_box(self, Vector3(8.0, high, 2.4), Postlands.m_brick(), at + Vector3(0, high * 0.5 - 0.3, 0), Vector3(0, yaw, 0))
		Build.box(self, Vector3(8.4, 0.5, 2.9), Postlands.m_cream(), at + Vector3(0, high - 0.2, 0), Vector3(0, yaw, 0))
		bays.append(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + 180.0)) * Basis.from_scale(Vector3(1.0, high / 11.3, 1.0)), at + d * 1.1 + Vector3(0, -0.4, 0)))
		shelves.append(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(Vector3(0.98, high / 11.6, 1.0)), at - d * 1.2 + Vector3(0, -0.2, 0)))
	Models.many(self, "post/bay", bays)
	Models.many(self, "post/cubbies", shelves)
	# A postmark as wide as the hall, let into the floor
	var inlay := Build.mat(Color(0.62, 0.2, 0.17), 0.55, 0.1)
	for r in [[21.0, 21.5], [14.2, 14.6], [6.0, 6.3]]:
		var band := Build.torus(self, r[0], r[1], inlay if r[0] > 10.0 else Postlands.m_brass(), c + Vector3(0, 0.05, 0))
		band.scale.y = 0.12
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [["GREAT  SORTING  HALL", 0.0], ["NOTHING  LOST  FOREVER", PI]]:
		var words: String = q[0]
		for i in words.length():
			var b: float = q[1] + ea + PI + (i - words.length() * 0.5 + 0.5) * 0.115
			var ch := Build.label(self, words[i], c + Vector3(cos(b), 0, sin(b)) * 17.8 + Vector3(0, 0.09, 0), Color(0.6, 0.19, 0.16), 520, false)
			ch.rotation = Vector3(-PI * 0.5, -b - PI * 0.5, 0)
			ch.outline_size = 0
	# The gate: three locks, one for each seal
	var gp := c + Vector3(e.x, 0, e.y) * (Postlands.ARENA_R + 2.2)
	gate_body = StaticBody3D.new()
	add_child(gate_body)
	gate_body.global_position = gp
	gate_body.rotation.y = atan2(e.x, e.y)
	for sx in [-1, 1]:
		var door := Build.pivot(gate_body, Vector3(sx * 5.4, 0, 0))
		Build.box(door, Vector3(5.4, 10.0, 0.7), Postlands.m_blue(), Vector3(-sx * 2.7, 5.0, 0))
		for r in 4:
			Build.box(door, Vector3(5.2, 0.3, 0.9), Postlands.m_brass(), Vector3(-sx * 2.7, 1.4 + r * 2.4, 0))
		gates.append(door)
		Build.solid_box(self, Vector3(1.8, 13.0, 2.6), Postlands.m_cream(), gp + gate_body.basis * Vector3(sx * 6.3, 6.0, 0), Vector3(0, rad_to_deg(gate_body.rotation.y), 0))
	Build.box(gate_body, Vector3(14.6, 1.8, 2.8), Postlands.m_cream(), Vector3(0, 13.0, 0))
	Build.label(gate_body, "GREAT SORTING HALL", Vector3(0, 13.0, 1.5), Color(0.75, 0.2, 0.16), 300, false)
	for i in 3:
		var lock := Build.torus(gate_body, 0.55, 0.75, Build.mat(Color(0.25, 0.24, 0.26), 0.5, 0.6), Vector3((i - 1) * 2.0, 11.0, 1.2), Vector3(90, 0, 0))
		lock.name = "Lock%d" % i
	Build.collider_box(gate_body, Vector3(11.0, 11.0, 1.2), Vector3(0, 5.5, 0))
	arena_seal = StaticBody3D.new()
	add_child(arena_seal)
	arena_seal.global_position = gp
	arena_seal.rotation.y = gate_body.rotation.y
	Build.box(arena_seal, Vector3(11.0, 10.0, 0.3), Build.glow(Color(1.0, 0.4, 0.3, 0.35), 1.5), Vector3(0, 5.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(arena_seal, Vector3(11.0, 11.0, 1.2), Vector3(0, 5.5, 0))
	_set_seal(false)
	_marker("gate", gp + Vector3(e.x, 0, e.y) * 6.0 + Vector3.UP * 2.0)
	Interactable.create(self, gp + Vector3(e.x, 0, e.y) * 3.0 + Vector3.UP, "Set the three seals in the gate", _open_gate, 4.5, func(): return Game.at_stage("special_delivery", 1))

func _set_seal(on: bool) -> void:
	arena_seal.visible = on
	arena_seal.collision_layer = 1 if on else 0

func _build_camp() -> void:
	var c := Postlands.CAMP
	Twilight.tent(self, _vp(c + Vector2(-5, -4)), 0.5, 3.4, Color(0.7, 0.2, 0.45), "STAMPS")
	Twilight.tent(self, _vp(c + Vector2(6, -6)), -0.6, 2.6, Color(0.25, 0.35, 0.6), "")
	for q in [Vector2(-9, 5), Vector2(9, 3), Vector2(1, -10)]:
		Models.place(self, "parcel_stack", _vp(c + q, -0.1), q.y * 25.0, 1.0)

func _build_cards() -> void:
	var at := [_vp(Postlands.DESK + Vector2(13, -13), 0.0) + Vector3(-5.2, 0.6, 0), _vp(Vector2(-60, 50) + Vector2(5, 4), 0.7), _vp(Postlands.ARCHIVE + Vector2(-13, -8), 0.7), _vp(Vector2(80, -10) + Vector2(6, 3), 0.7), _vp(Vector2(-76, -80) + Vector2(-7, 2), 0.7)]
	for i in 5:
		var n := Build.pivot(self, at[i])
		Build.box(n, Vector3(0.75, 0.5, 0.04), Build.mat(Color(0.98, 0.95, 0.86), 0.8), Vector3(0, 0.4, 0))
		Build.box(n, Vector3(0.66, 0.4, 0.05), Build.mat([Color(0.3, 0.7, 0.85), Color(0.9, 0.5, 0.3), Color(0.5, 0.75, 0.4), Color(0.75, 0.5, 0.85), Color(0.95, 0.75, 0.3)][i], 0.6), Vector3(0, 0.4, 0.005))
		Build.light(n, Vector3(0, 0.6, 0), Color(1.0, 0.9, 0.7), 0.8, 3.5)
		cards.append(n)
		var idx := i
		Interactable.create(self, at[i] + Vector3.UP * 0.4, "Pick up the postcard", func(): _take_card(idx), 2.6, func():
			return Game.at_stage("wish_you_were_here", 0) and not Game.flags.has("card_%d" % idx))
	_marker("postcard", at[0] + Vector3.UP * 2.0)

## A river of parcels in the sky, pouring down into the Great Sorting Hall. When the story ends it runs the other way.
func _build_stream() -> void:
	for k in 3:
		var tint: Color = Color(0.78, 0.57, 0.35).lerp([Color(0.88, 0.25, 0.2), Color(0.2, 0.4, 0.7), Color(0.98, 0.9, 0.7)][k], [0.35, 0.4, 0.6][k])
		var spots := []
		spots.resize(44)
		spots.fill(Transform3D.IDENTITY)
		var m := Models.many(self, "post/parcel", spots, {"canvas_card": tint}, {"shadow": false})
		m.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 700, 1200))
		stream.append(m)
	_run_stream()

func _run_stream() -> void:
	var c := _vp(Postlands.HALL)
	var a := c + Vector3(-420, 300, 380)
	var b := c + Vector3(-120, 170, 20)
	var d := c + Vector3(0, 14, 0)
	for i in 132:
		var k := fmod(i / 132.0 + _t * 0.035 * _stream_dir + 100.0, 1.0)
		var p := a * (1 - k) * (1 - k) + b * 2.0 * k * (1 - k) + d * k * k
		var w := (1.0 - k) * 16.0 + 1.5
		p += Vector3(sin(i * 2.4 + _t * 0.6), cos(i * 1.7 + _t * 0.5), sin(i * 3.1)) * w * 0.6
		var size := Vector3(2.4, 1.5 + fmod(i * 0.23, 0.6), 2.0) * (0.6 + fmod(i * 0.31, 0.9))
		stream[i % 3].multimesh.set_instance_transform(i / 3, Transform3D(Basis.from_euler(Vector3(_t * 0.7 + i, _t * 0.5 + i * 2.0, 0)).scaled_local(size), p))

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _build_npcs() -> void:
	var d := Postlands.DESK
	npcs["clem"] = NPC.create(self, "clem", "Clementine Postle", "Nine Worlds Express (retired hurt)", _vp(d + Vector2(2, -2.6)), 0.0,
		_style(Color(0.5, 0.34, 0.26), Color(0.16, 0.1, 0.1), "bun", Color(0.12, 0.42, 0.42), Color(0.95, 0.75, 0.25), Color(0.3, 0.24, 0.2), {"hat": "cap", "backpack": true, "scale": 1.0}), _talk_clem)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Bounty Hunter", _vp(d + Vector2(-9, 5)), 60.0, _korr_style(), _talk_korr)
	npcs["korr"].visible = false
	for id in ["clem", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["clem"].marker_check = func():
		if Game.at_stage("returns_desk", 0) or Game.at_stage("three_seals", 1) or Game.at_stage("the_last_post", 2): return "!"
		if Game.at_stage("returns_desk", 2) or Game.at_stage("wish_you_were_here", 1): return "?"
		if Game.is_quest_done("returns_desk") and not Game.quests.has("wish_you_were_here"): return "!"
		return ""
	npcs["korr"].marker_check = func():
		if npcs["korr"].visible and not Game.quests.has("stamp_collector"): return "!"
		if Game.at_stage("stamp_collector", 1): return "?"
		return ""
	var folk := [
		["Mr Fitch", Color(0.86, 0.68, 0.56), Vector2(-6, 2), "I fell asleep in a mail sack on Kaldra. One nap! I've been filed under F for two years. They're very organised."],
		["Marguerite", Color(0.62, 0.45, 0.34), Vector2(7, 4), "I leaned on a parcel shelf in Port Halcyon and somebody put a stamp on me. The stamp was valid. Legally, I'm a packet."],
		["Oban", Color(0.35, 0.25, 0.2), Vector2(-3, 9), "See that river of boxes in the sky? A month ago it was one sad parcel a week. Now it's everything, all day long."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[3]
		var npc := NPC.create(self, nm.to_lower().replace(" ", "_"), nm, "Undeliverable", _vp(d + f[2]), randf() * 360.0,
			_style(f[1], Color(0.3, 0.22, 0.16), ["short", "bun", "short"][folk.find(f)], [Color(0.6, 0.3, 0.25), Color(0.45, 0.4, 0.65), Color(0.35, 0.5, 0.35)][folk.find(f)], Color(0.9, 0.8, 0.55), Color(0.3, 0.28, 0.26)), func():
			_talk([[nm, line]]))
		npc.wander = true

# ================================================================== enemies and pickups
func _spawn(kind: String, at: Vector3, range_ := 16.0, elite := false, title := "") -> Enemy:
	var e := Enemy.create(kind, at + Vector3.UP * (4.5 if kind in ["paperwing", "hornet"] else 0.4), elite, title)
	e.aggro_range = 7.5 if kind == "boxer" and not elite else range_
	add_child(e)
	return e

func _build_enemies() -> void:
	for s in [["boxer", Vector2(-40, 100)], ["boxer", Vector2(-34, 106)], ["paperwing", Vector2(-24, 88)], ["paperwing", Vector2(-20, 84)], ["paperwing", Vector2(-28, 82)],
			["stamper", Vector2(-56, 40)], ["boxer", Vector2(-48, 32)], ["boxer", Vector2(-64, 34)], ["stamper", Vector2(34, 66)], ["paperwing", Vector2(44, 60)], ["paperwing", Vector2(48, 56)],
			["boxer", Vector2(74, 34)], ["boxer", Vector2(80, 46)], ["stamper", Vector2(78, 4)], ["paperwing", Vector2(70, -4)], ["paperwing", Vector2(84, -8)], ["boxer", Vector2(-84, -14)], ["stamper", Vector2(-96, -34)],
			["stamper", Vector2(-6, -56)], ["boxer", Vector2(2, -62)], ["paperwing", Vector2(12, -64)], ["paperwing", Vector2(18, -60)], ["boxer", Vector2(-78, -70)], ["stamper", Vector2(-72, -96)]]:
		_spawn(s[0], _vp(s[1]))
	for i in 3:
		if Game.flags.has("seal_%d" % i):
			continue
		var c: Vector3 = yards[i]["c"]
		var crew: Array = [
			[["paperwing", Vector3(2, 0, -4)], ["paperwing", Vector3(6, 0, 0)], ["paperwing", Vector3(0, 0, 4)], ["boxer", Vector3(4, 0, -4)], ["boxer", Vector3(6, 0, 12)]],
			[["stamper", Vector3(-10, 0, -8)], ["boxer", Vector3(-9, 0, 9)], ["boxer", Vector3(13.5, 0, -3.5)]],
			[["boxer", Vector3(-9.6, 0, -9)], ["boxer", Vector3(-2.4, 0, -3)], ["boxer", Vector3(-2.6, 0, 9)], ["boxer", Vector3(4.6, 0, 4)], ["stamper", Vector3(12, 0, -8)], ["stamper", Vector3(12, 0, 9)]],
		][i]
		for g in crew:
			_spawn(g[0], c + g[1], 15.0)
	if not Game.flags.has("collector_dead"):
		var q := _spawn("stamper", _vp(Postlands.CAMP), 18.0, true, "The Stamp Collector")
		q.max_hp *= 2.6
		q.hp = q.max_hp
		q.scale = Vector3.ONE * 1.25
		q.defeated.connect(_on_collector_down)
		markers["collector"] = q
		for o in [["boxer", Vector2(-6, 5)], ["boxer", Vector2(6, 5)], ["paperwing", Vector2(0, -6)], ["paperwing", Vector2(4, -7)]]:
			_spawn(o[0], _vp(Postlands.CAMP + o[1]), 18.0)
	_spawn_sorter(Game.flags.has("sorter_done"))

func _spawn_sorter(retired: bool) -> void:
	sorter = GrandSorter.new()
	var c := _vp(Postlands.HALL)
	var e := Postlands.entry_dir()
	sorter.arena_center = c
	sorter.arena_radius = Postlands.ARENA_R
	sorter.home = c - Vector3(e.x, 0, e.y) * 15.0
	sorter.facing = atan2(e.x, e.y)
	add_child(sorter)
	if retired:
		sorter.rest_retired()
		return
	sorter.defeated.connect(_on_sorter_stopped)
	sorter.phase_changed.connect(_on_sorter_phase)
	sorter.call_reinforcements.connect(_on_sorter_reinforcements)
	sorter.swallowed.connect(_on_swallowed)
	sorter.released.connect(_on_released)
	markers["sorter"] = _marker("sorter_spot", sorter.throat_position())

func _build_pickups() -> void:
	var e := Postlands.entry_dir()
	var pads_at := {
		"pad_f_desk": _vp(Postlands.DESK + Vector2(-8, -4), 0.6), "pad_f_overdue": yards[2]["c"] + Vector3(-14, 0.6, -14),
		"pad_f_archive": _vp(Postlands.ARCHIVE + Vector2(6, 0), 0.7), "pad_f_hall": _vp(Postlands.HALL_ENTRY + Vector2(-3, 5), 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for i in 3:
		var c: Vector3 = yards[i]["c"]
		Pickup.place(self, c + Vector3(-13, 0.6, -5), "health", 25)
		Pickup.place(self, c + Vector3(-13, 0.6, 5), "bolts", 4)
	for s in [Vector2(-52, 98), Vector2(-60, 48), Vector2(-26, 68), Vector2(32, 62), Vector2(72, 38), Vector2(80, -12), Vector2(62, -52), Vector2(-12, -50), Vector2(30, -72), Vector2(-78, -24), Vector2(-76, -78)]:
		var health := int(s.x + s.y) % 3 == 0
		Pickup.place(self, _vp(s, 0.6), "health" if health else "bolts", 25 if health else 4)
	for k in 6:
		var a := atan2(e.y, e.x) + (k + 0.5) * TAU / 6.0
		Pickup.place(self, _vp(Postlands.HALL, 0.6) + Vector3(cos(a), 0, sin(a)) * 24.0, "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := ship_root.global_position + Vector3(0, 0.5, -11.0)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_fa"):
		var cp: Array = Game.flags["checkpoint_fa"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Postlands.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "WINDOW ONE SUNDRIES"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[_vp(Vector2(-80, -20)), 11.0, func(): _ambush(0, [["boxer", Vector2(-5, 4)], ["boxer", Vector2(5, 4)], ["paperwing", Vector2(0, -8)], ["paperwing", Vector2(4, -9)]])],
		[_vp(Vector2(-10, -50)), 11.0, func(): _ambush(1, [["stamper", Vector2(8, -5)], ["stamper", Vector2(8, 6)], ["boxer", Vector2(-6, 7)]])],
		[_vp(Postlands.HALL_ENTRY), 13.0, func(): _ambush(2, [["stamper", Vector2(7, -6)], ["boxer", Vector2(-6, -4)], ["boxer", Vector2(5, 7)], ["paperwing", Vector2(-3, 8)], ["paperwing", Vector2(0, 9)]])],
		[_vp(Postlands.HALL), 21.0, _on_enter_arena],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	return {"title": "FARTHING  -  THE DEAD LETTER WORLD", "half": Postlands.HALF, "places": [["Returns Desk", Postlands.DESK], ["Fragile Yard", Postlands.FRAGILE], ["Perishable Yard", Postlands.PERISHABLE],
		["Overdue Yard", Postlands.OVERDUE], ["The Archive", Postlands.ARCHIVE], ["Great Sorting Hall", Postlands.HALL], ["Collector's Camp", Postlands.CAMP]]}

func map_color(x: float, z: float) -> Color:
	var h := Postlands.height_at(x, z)
	return Postlands.ground_color(x, z, h, Postlands.path_distance(Vector2(x, z)))

# ================================================================== state
func _seals() -> int:
	var n := 0
	for i in 3:
		if Game.flags.has("seal_%d" % i):
			n += 1
	return n

func _restore_state() -> void:
	for i in 3:
		if Game.flags.has("seal_%d" % i):
			yards[i]["state"] = "done"
			yards[i]["seal"].visible = false
	if Game.is_quest_done("returns_desk") or Game.quest_stage("returns_desk") >= 2:
		yards[3]["state"] = "done"
		yards[3]["seal"].visible = false
	if Game.is_quest_done("special_delivery") or Game.quest_stage("special_delivery") >= 1:
		oldest.visible = false
	if Game.flags.has("hall_open"):
		_swing_gate(false)
	if Game.flags.has("farthing_free"):
		_stream_dir = -1.0
	for i in 5:
		if Game.flags.has("card_%d" % i):
			cards[i].visible = false
	if _seals() >= 1:
		_korr_arrives(false)
	if Game.at_stage("the_last_post", 0) and Game.flags.has("sorter_done"):
		Game.advance_quest("the_last_post")
	Interactable.create(self, sorter.throat_position() + sorter.forward() * 3.0 - Vector3.UP * 3.0, "Deliver the oldest parcel in the galaxy", _deliver, 6.5, func(): return Game.at_stage("the_last_post", 1))
	_marker("postmaster", sorter.throat_position())
	player.equip("disc" if Game.weapons.has("disc") else "blaster")

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_fa"] = [pos.x, pos.y, pos.z, yaw]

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
		if player.is_on_floor() and not player.dead and not _fight and _yard_at(player.global_position) < 0:
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open() or _end_panel != null:
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	for b in belts:
		Postlands.run_conveyor(b, delta)
	for y in yards:
		if y["seal"].visible and y["name"] != "PRACTICE BAY":
			y["seal"].rotation.y += delta * 1.2
	for n in cards:
		n.rotation.y += delta
	_run_stream()

func _physics_process(delta: float) -> void:
	if _launching or player == null:
		return
	_run_chutes(delta)
	_run_presses(delta)
	_run_glass(delta)
	_run_yards()

func _run_chutes(delta: float) -> void:
	_chute_cd -= delta
	for c in chutes:
		var on: bool = c[3].call()
		(c[4] as Node3D).visible = on
		if on and _chute_cd <= 0.0 and player.is_on_floor() and player.controls_enabled and player.global_position.distance_to(c[0]) < 1.5:
			_chute_cd = 1.2
			player.launch_to(c[1], c[2])

func _run_presses(delta: float) -> void:
	for p in presses:
		p[2] = fmod(p[2] + delta, 2.6)
		var k: float = p[2]
		var drop := 0.0
		if k > 1.5 and k < 1.62:
			drop = (k - 1.5) / 0.12
		elif k >= 1.62 and k < 2.0:
			drop = 1.0
		elif k >= 2.0:
			drop = 1.0 - (k - 2.0) / 0.6
		elif k > 1.1:
			drop = sin(k * 60.0) * 0.012
		(p[0] as Node3D).position.y = p[1] - drop * 2.45
		var down := k > 1.56 and k < 1.8
		if down and not p[7]:
			var at := Vector3(p[3], yards[1]["c"].y + 0.5, p[4])
			FX.dust(at, 8, 0.7, Color(0.9, 0.95, 1.0, 0.5), 4.0)
			Sfx.play_at("land_hard", at, -2.0, 0.8)
			player.add_trauma(0.25, at)
		p[7] = down
		if down and absf(player.global_position.x - p[3]) < p[5] and absf(player.global_position.z - p[4]) < p[6] and player.global_position.y < yards[1]["c"].y + 3.0:
			player.take_damage(18.0, player.global_position + Vector3(1, 0, 0), "press")

func _run_glass(delta: float) -> void:
	for g in glass:
		var b: StaticBody3D = g[0]
		var home: Vector3 = g[1]
		if g[2] < 0.0:
			var d := player.global_position - home
			if player.is_on_floor() and absf(d.x) < 1.6 and absf(d.z) < 1.6 and d.y > 0.0 and d.y < 0.6:
				g[2] = 0.0
				Sfx.play_at("crystal", home, -6.0, 1.6)
			continue
		g[2] += delta
		var k: float = g[2]
		if k < 1.1:
			b.global_position = home + Vector3(sin(k * 70.0), 0, cos(k * 61.0)) * 0.05 * k
		elif b.visible and k < 4.0:
			b.visible = false
			b.collision_layer = 0
			FX.debris(home, Color(0.7, 0.93, 1.0), 14, 6.0, 0.18)
			Sfx.play_at("crystal_break", home, -2.0)
		elif k >= 4.0:
			b.visible = true
			b.collision_layer = 1
			b.global_position = home
			g[2] = -1.0

# ================================================================== the yards
func _yard_at(p: Vector3) -> int:
	for i in yards.size():
		var d: Vector3 = p - yards[i]["c"]
		if maxf(absf(d.x), absf(d.z)) < yards[i]["half"] + 0.6 and d.y < 40.0:
			return i
	return -1

func _lift(i: int) -> void:
	var y: Dictionary = yards[i]
	y["state"] = "lifted"
	y["seal"].visible = false
	Postlands.set_lid(y, true)
	Sfx.play("alarm", -2.0, 0.9)
	Sfx.play("shield", -2.0, 0.6)
	player.shake(0.4)
	if i == 3:
		Game.notify.emit("The shutters are down. Press T (d-pad right) to snap back to your postmark." if player.postmark != null else "No postmark set! The bay has let you out this time.", Color(1.0, 0.7, 0.5))
		if player.postmark == null:
			_reset_yard(3)
		return
	Sfx.set_music("battle")
	Game.notify.emit("ALARM! Snap back to your postmark (T)" if player.postmark != null else "ALARM! No postmark: beat everything the yard sends to raise the shutters", Color(1.0, 0.5, 0.4))
	if player.postmark == null:
		Game.say("Pip", "You didn't stamp outside first! Right. We do this the loud way.")
	var kinds: Array = [["paperwing", "paperwing", "boxer", "paperwing"], ["stamper", "boxer", "boxer"], ["stamper", "stamper", "boxer", "paperwing"]][i]
	y["wave"] = []
	for k in kinds.size():
		var spot: Vector3 = y["c"] + Vector3(-11.0, 0.2, -10.0 + k * 6.0)
		var e := _spawn(kinds[k], spot, 60.0)
		e.active = true
		y["wave"].append(e)
		FX.ring(spot + Vector3.UP * 0.1, Color(1.0, 0.5, 0.35), 2.6, 0.4)

func _reset_yard(i: int) -> void:
	var y: Dictionary = yards[i]
	y["state"] = "ready"
	y["seal"].visible = true
	Postlands.set_lid(y, false)
	for e in y["wave"]:
		if is_instance_valid(e):
			e.queue_free()
	y["wave"] = []

func _run_yards() -> void:
	for i in yards.size():
		var y: Dictionary = yards[i]
		if y["state"] != "lifted" or player.dead:
			continue
		if _yard_at(player.global_position) != i:
			_seal_out(i)
			continue
		if y["wave"].is_empty():
			continue
		var left := 0
		for e in y["wave"]:
			if is_instance_valid(e) and not e._dead:
				left += 1
		if left == 0:
			y["wave"] = []
			Postlands.set_lid(y, false)
			var c: Vector3 = y["c"]
			Game.notify.emit("The shutters are up. The green chute will post you out.", Color(0.6, 1.0, 0.6))
			chutes.append([c + Vector3(-Postlands.YARD_HALF + 3.0, 0, -4.0), y["entry"], 2.3, func(): return yards[i]["state"] == "lifted", Postlands.chute(self, c + Vector3(-Postlands.YARD_HALF + 3.0, 0, -4.0), Color(0.5, 1.0, 0.6))])

func _seal_out(i: int) -> void:
	var y: Dictionary = yards[i]
	y["state"] = "done"
	Postlands.set_lid(y, false)
	for e in y["wave"]:
		if is_instance_valid(e):
			e.queue_free()
	y["wave"] = []
	if i == 3:
		Game.advance_quest("returns_desk", 2)
		Sfx.sting("item")
		Game.say("Pip", "In, grab, gone! That is the most fun I've ever had with stationery.")
		return
	Sfx.set_music("farthing")
	Sfx.sting("item")
	Game.flags["seal_%d" % i] = true
	_set_checkpoint(y["entry"] + Vector3.UP * 0.3, PI * 0.5)
	_sync_counters()
	Game.notify.emit("The %s seal is yours  (%d / 3)" % [NAMES[i].capitalize(), _seals()], TINTS[i])
	if _seals() == 1:
		_korr_arrives(true)
	if _seals() >= 3:
		Game.say("Clementine", "(over the radio) Three seals! Nobody's ever had three seals. Come back to Window One. I've been reading the Archive index, and you'll want to sit down.")
	Game.save_game()

func _sync_counters() -> void:
	if Game.at_stage("three_seals", 0) and int(Game.quests["three_seals"]["counter"]) < _seals():
		Game.quests["three_seals"]["counter"] = _seals()
		if _seals() >= 3:
			Game.advance_quest("three_seals")
		else:
			Game.quest_updated.emit("three_seals")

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
	var y := _yard_at(p)
	if y >= 0 and y < 3:
		return NAMES[y].to_lower()
	for r in [["desk", Postlands.DESK, 24.0], ["archive", Postlands.ARCHIVE, 16.0], ["hall", Postlands.HALL, Postlands.ARENA_R + 2.0], ["camp", Postlands.CAMP, 15.0]]:
		if f.distance_to(r[1]) < r[2]:
			return r[0]
	return "meadows"

func _check_area() -> void:
	var p := player.global_position
	var id := _region(p)
	if not _seen.has(id) and player.is_on_floor():
		_seen[id] = true
		if id in ["desk", "archive"] and not _fight:
			_set_checkpoint(p + Vector3.UP * 0.3, player._facing)
	if id != _area:
		_area = id
		var names := {"desk": "THE RETURNS DESK\nFarthing", "archive": "THE ARCHIVE", "hall": "GREAT SORTING HALL", "camp": "THE STAMP COLLECTOR'S CAMP", "fragile": "FRAGILE YARD\nSorting yard", "perishable": "PERISHABLE YARD\nSorting yard", "overdue": "OVERDUE YARD\nSorting yard", "meadows": "THE POSTAL MEADOWS"}
		if not _fight and names.has(id) and p.y < 100.0:
			hud.show_area(names[id])
		if id in ["fragile", "perishable", "overdue"] and Game.flags.has("postmark") and player.postmark == null and not Game.flags.has("seal_%d" % NAMES.find(id.to_upper())):
			Game.say("Pip", "We're in, and there's no postmark outside. Hop back out and stamp one first, or it's going to get noisy.")

func _update_dynamic_markers() -> void:
	_sync_counters()
	for i in 3:
		if not Game.flags.has("seal_%d" % i):
			var inside_it := _yard_at(player.global_position) == i
			markers["seal"].global_position = (yards[i]["seal_at"] if inside_it and yards[i]["state"] == "ready" else yards[i]["entry"]) + Vector3.UP * 2.0
			break
	for i in 5:
		if not Game.flags.has("card_%d" % i):
			markers["postcard"].global_position = cards[i].global_position + Vector3.UP * 1.6
			break
	if sorter and is_instance_valid(sorter) and markers.has("sorter"):
		markers["sorter"].global_position = sorter.core_position() if sorter.inside else sorter.throat_position()
	if sorter and sorter.inside:
		var left := int(ceil(sorter.inside_left()))
		if left != _inside_bar and left <= 5 and left > 0:
			_inside_bar = left
			Game.notify.emit("Sorting in %d..." % left, Color(1.0, 0.6, 0.4))

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["farthing_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 12\nDEAD LETTERS")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("FARTHING\nThe Dead Letter World")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Jax. Look up. That isn't a cloud. That's POST."],
		["Jax", "Thousands of parcels. All pouring down over there behind those hills. ...Pip, is that one of Rina's drones?"],
		["Pip", "Four of Rina's drones. And a piano. And somebody's canoe."],
		["Clementine", "(over a crackly tannoy) Attention, new arrival! If you are a parcel, please remain where you landed. If you are a PERSON, run to Window One. Quickly. Before it stamps you."],
		["Jax", "Before what stamps us?"],
	], func():
		Game.quest_updated.emit("returns_desk")
		Game.notify.emit("The Returns Desk is just up the road.", Color(1.0, 0.85, 0.55))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.flags.has("farthing_done") and not Game.quests.has("golden_ticket"):
		Game.start_quest("golden_ticket")
	if Game.quests.has("golden_ticket"):
		opts.append(["Fly to Jubilee.", func(): _travel("jubilee", "jubilee")])
	for w in [["Vesper", "vesper", "vesper"], ["Haven Falls (Verdance)", "haven", "haven"], ["Mossgate (Verdance)", "jungle", "verdance"], ["Seren", "seren", "seren"], ["Meridian", "meridian", "meridian"], ["Kaldra", "kaldra", "kaldra"], ["Oriel", "oriel", "oriel"], ["Embrys", "embrys", "embrys"], ["Solenne", "solenne", "solenne"], ["Tessaly", "tessaly", "tessaly"], ["Port Halcyon", "halcyon", "halcyon"]]:
		var scene: String = w[1]
		var loc: String = w[2]
		opts.append(["Fly to %s." % w[0], func(): _travel(scene, loc)])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Everything's flying home. We could too! Where first?" if Game.flags.has("farthing_free") else "Leaving? I'd check your jacket for stamps first."],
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

# ================================================================== Window One
func _talk_clem() -> void:
	if Game.at_stage("returns_desk", 0):
		_talk([
			["Clementine", "(a woman in a faded courier jacket, a rubber stamp in each hand) No stamps on you? Turn round. Good. Clementine Postle, Nine Worlds Express. Six years I've been here. I came to pick up ONE parcel."],
			["Jax", "Jax Vega. Vega Courier Co. My sister's lost eleven drones this month, and they all seem to be in your sky."],
			["Clementine", "Vega? The one who keeps ending up on the news? ...Huh. You're bluer than I expected."],
			["Clementine", "This is Farthing. When the Builders couldn't deliver something, they sent it here, to be kept safe until somebody could. And they built a postmaster to look after it all. The Grand Sorter. Lovely manners. Slept for eleven thousand years."],
			["Clementine", "Then a month ago something woke the lanes up. All of them at once, like somebody had switched the lights on."],
			["Pip", "A month ago? That's when the storm broke on Vesper. That's when WE..."],
			["Jax", "Don't say it."],
			["Clementine", "It woke up with eleven thousand years of catching up to do. As far as it knows, NOTHING has been delivered. So it's collecting everything. Every parcel, every drone. Anything that stands still for long enough."],
			["Clementine", "It's locked itself in the Great Sorting Hall. The gate takes three seals, and they're in the sorting yards. Trouble is, the moment you lift one, the shutters come down and you're filed. I've been filed four times."],
			["Clementine", "(she holds out the smaller stamp; it hums) Took me five years to build this. The Postmark. Stamp the ground, go wherever you like, and when you press it again you're back on your stamp. Post always goes back to its postmark. Try it on my practice bay."],
		], func():
			Game.flags["postmark"] = true
			Sfx.sting("item")
			Game.notify.emit("Got the Postmark  -  press T (d-pad right) to stamp the ground, and T again to snap back to it", Color(1.0, 0.7, 0.5))
			Game.advance_quest("returns_desk"))
		return
	if Game.at_stage("returns_desk", 2):
		_talk([
			["Clementine", "Ha! Straight out through a shut shutter. And you brought my parcel. (she shakes it) Six years I've waited to open this."],
			["Clementine", "(she opens it) ...It's a sock. It's ONE sock."],
			["Pip", "Somewhere in the galaxy there's a person with a very cold foot."],
			["Clementine", "Right. Three yards. Fragile is east along the road: it's a climb, and mind the glass. Perishable is past that: a belt that runs the wrong way, and presses. Overdue's in the middle of the map, and half of what's in there isn't a parcel at all."],
			["Clementine", "Stamp OUTSIDE. Use the chute to get in. Lift the seal, press the button, gone. And if you forget to stamp, there's always the loud way."],
		], func(): Game.advance_quest("returns_desk"))
		return
	if Game.at_stage("three_seals", 1):
		_talk([
			["Clementine", "Three seals. I could kiss you. I won't, you've got ink on your face."],
			["Clementine", "Now listen. You can't just break the Sorter. It holds this place up. But I've been through the Archive index, right back to the first page. The very first parcel ever sent to Farthing. Item number one."],
			["Jax", "Who's it for?"],
			["Clementine", "It says: 'To the Postmaster, Farthing. From all of us.' It's for the Sorter, Jax. The Builders sent it a parcel. And it's not ALLOWED to open post that hasn't been delivered by a courier."],
			["Pip", "It's been sitting on its own present for eleven thousand years?"],
			["Clementine", "It filed it, the poor old thing. Fetch it from the Archive, out west, and carry it to the Hall. The lost post won't like that. It'll come for you on the road."],
		], func(): Game.advance_quest("three_seals"))
		return
	if Game.at_stage("the_last_post", 2):
		_final_talk()
		return
	if Game.at_stage("wish_you_were_here", 1):
		_talk([
			["Clementine", "All five. (she turns them over, one by one) 'Wish you were here.' 'Wish you were here.' I wrote these to my girl on Oriel, one every birthday. They never got past the front gate."],
			["Jax", "They will now. I'll take them myself."],
			["Clementine", "...Give me that stamp of yours. I've been saving some better ink."],
		], func():
			Game.advance_quest("wish_you_were_here")
			Game.upgrades["postmark"] = mini(Game.upgrades.get("postmark", 0) + 1, 3)
			Game.notify.emit("Postmark upgraded: Fresh Ink rank %d" % Game.upgrades["postmark"], Color(1.0, 0.7, 0.5)))
		return
	if Game.is_quest_done("returns_desk") and not Game.quests.has("wish_you_were_here"):
		_talk([
			["Clementine", "While you're out there... I've lost some postcards. Five of them. Blew off my desk when the sky started raining parcels. They're not worth anything."],
			["Pip", "That's what people say about things that are worth a lot."],
			["Clementine", "...One's round the back of the clock tower here. The rest went down the roads: the south crossroads, the Archive, the road to the Hall, and the north-west track."],
		], func():
			Game.start_quest("wish_you_were_here")
			Game.notify.emit("Clementine also keeps a shop: talk to her again.", Color(1.0, 0.85, 0.55)))
		return
	var line: String = ["Stamp outside, chute in, seal, button. In that order. I cannot stress the order enough.", "If a parcel's sitting on its own in the middle of nowhere, don't trust it.", "The hopping ones telegraph. Watch the red ring and don't be in it."].pick_random()
	if Game.flags.has("farthing_done"):
		line = ["Postmistress Postle. I've had it put on a badge.", "The Sorter does mornings now. Three hours, then it sits in the sun. It's never been happier.", "Sock's still unclaimed. I'm keeping the window open."].pick_random()
	_talk([
		["Clementine", line],
		_choice([["Show me your supplies.", func(): menus.open("shop")], ["Back to the round.", func(): pass]]),
	])

# ================================================================== special delivery
func _take_oldest() -> void:
	oldest.visible = false
	Sfx.sting("item")
	Game.advance_quest("special_delivery")
	_set_checkpoint(player.global_position + Vector3.UP * 0.3, player._facing)
	_talk([
		["Jax", "It weighs almost nothing. 'To the Postmaster. From all of us.'"],
		["Pip", "It's warm. Eleven thousand years, and it's still warm. ...Jax, the meadow's gone very quiet."],
	])

func _ambush(i: int, crew: Array) -> void:
	if _ambushes.has(i) or not Game.at_stage("special_delivery", 1) or dialogue.active:
		return
	_ambushes[i] = true
	Sfx.set_music("battle")
	Game.say("Pip", ["Lost post! They want the parcel!", "More of them! Keep moving, courier!", "That's the gate! They're not letting us near it!"][i])
	var at: Vector3 = triggers[i][0]
	for g in crew:
		var o: Vector2 = g[1]
		var e := _spawn(g[0], _sp(at.x + o.x, at.z + o.y), 60.0)
		e.active = true
		FX.ring(e.global_position, Color(1.0, 0.55, 0.35), 2.6, 0.4)

func _open_gate() -> void:
	Game.flags["hall_open"] = true
	for i in 3:
		get_tree().create_timer(0.3 + i * 0.45, false).timeout.connect(func():
			gate_body.get_node("Lock%d" % i).material_override = Build.glow(TINTS[i], 3.0)
			Sfx.play("mach_jumppad", -2.0, 0.8 + i * 0.2))
	Sfx.set_music("farthing")
	Game.advance_quest("special_delivery")
	_set_checkpoint(markers["gate"].global_position - Vector3.UP * 1.6, atan2(-Postlands.entry_dir().x, -Postlands.entry_dir().y))
	await get_tree().create_timer(1.8, false).timeout
	_swing_gate(true)

func _swing_gate(animate: bool) -> void:
	for i in 3:
		gate_body.get_node("Lock%d" % i).material_override = Build.glow(TINTS[i], 3.0)
	gate_body.collision_layer = 0
	for k in 2:
		var to := (1.0 if k == 0 else -1.0) * 1.9
		if animate:
			gates[k].create_tween().tween_property(gates[k], "rotation:y", to, 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		else:
			gates[k].rotation.y = to
	if animate:
		Sfx.play("land_hard", 2.0, 0.6)
		player.shake(0.4)

# ================================================================== the last post
func _on_enter_arena() -> void:
	if dialogue.active or _fight or not Game.at_stage("the_last_post", 0) or sorter == null or sorter._dead:
		return
	if Game.flags.has("sorter_met"):
		_start_fight()
		return
	Game.flags["sorter_met"] = true
	_fight = true
	player.controls_enabled = false
	_set_seal(true)
	Sfx.play("shield", -2.0, 0.6)
	await get_tree().create_timer(1.0).timeout
	_talk([
		["The Postmaster", "(a voice like a very old brass band) GOOD MORNING. PLEASE TAKE A NUMBER. YOUR NUMBER IS ONE HUNDRED AND FORTY BILLION AND SIX."],
		["Jax", "I've got a delivery. For you."],
		["The Postmaster", "THAT IS NOT POSSIBLE. NO DELIVERIES HAVE BEEN MADE IN ELEVEN THOUSAND YEARS. EVERYTHING IS LATE. EVERYTHING IS SO VERY LATE."],
		["Jax", "It's all right. You can stop. If you'll just sign here..."],
		["The Postmaster", "UNREGISTERED COURIER. UNSTAMPED. NO RETURN ADDRESS. (the clock on its head begins to spin) YOU MUST BE SORTED."],
		["Pip", "It's not angry, Jax. It's panicking. It's about two hundred tonnes of panicking."],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_seal(true)
	var e := Postlands.entry_dir()
	_set_checkpoint(_vp(Postlands.HALL, 0.4) + Vector3(e.x, 0, e.y) * 24.0, atan2(-e.x, -e.y))
	hud.show_area("THE GRAND SORTER")
	Sfx.set_music("sorter")
	if not sorter.active:
		sorter.activate()
	Game.notify.emit("Its casing is solid. Shoot its throat while it breathes in, or stamp a postmark (T), let it swallow you, wreck the core and snap back out.", Color(1.0, 0.75, 0.5))

func _on_sorter_phase(phase: int) -> void:
	Game.say("The Postmaster", "PLEASE FORM AN ORDERLY QUEUE. PLEASE. PLEASE." if phase == 2 else "I CANNOT CLOSE THE WINDOW. THERE IS STILL SOMEONE WAITING. THERE IS ALWAYS SOMEONE WAITING.")

func _on_sorter_reinforcements() -> void:
	var c := _vp(Postlands.HALL)
	var e := Postlands.entry_dir()
	var kinds := ["boxer", "paperwing", "paperwing"] if sorter.phase == 2 else ["stamper", "boxer", "paperwing", "paperwing"]
	for k in kinds.size():
		var a := atan2(e.y, e.x) + (k - 1.5) * 0.7
		var p := c + Vector3(cos(a), 0, sin(a)) * 20.0
		var en := _spawn(kinds[k], p, 60.0)
		en.active = true
		_reinforcements.append(en)
		FX.ring(p + Vector3.UP * 0.1, Color(1.0, 0.55, 0.35), 3.0, 0.4)

func _on_swallowed() -> void:
	_inside_bar = -1
	hud.show_area("INSIDE THE SORTER")
	Game.notify.emit("Wreck the core, then snap back (T)!" if player.postmark != null else "Wreck the core! With no postmark, you'll be thrown out when it finishes sorting you.", Color(1.0, 0.75, 0.5))

func _on_released(by_postmark: bool) -> void:
	if by_postmark:
		Game.notify.emit("It's got the hiccups! Its mouth is stuck open: fire!", Color(0.6, 1.0, 0.7))
	else:
		Game.say("Pip", "Sorted, stamped and spat out. Next time, postmark first!")

func _clear_reinforcements() -> void:
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(1.0, 0.6, 0.4), 1.4, 0.3)
			e.queue_free()
	_reinforcements.clear()

func _on_sorter_stopped() -> void:
	_fight = false
	markers.erase("sorter")
	Game.flags["sorter_done"] = true
	_clear_reinforcements()
	_set_seal(false)
	Sfx.set_music("home")
	Game.advance_quest("the_last_post")
	_talk([
		["The Postmaster", "(very quietly, for something that size) I HAVE LOST MY PLACE. I HAD A LIST. I HAD SUCH A LONG LIST."],
		["Pip", "Jax. Now. Give it the parcel."],
	])

func _deliver() -> void:
	_talk([
		["Jax", "Delivery for the Postmaster, Farthing. I'll need a signature."],
		["The Postmaster", "...FOR ME? THERE HAS NEVER BEEN ANYTHING FOR ME. (an enormous arm comes down, and stamps the docket as gently as a snowflake)"],
		["The Postmaster", "(paper tearing, very slowly) IT IS A HAT. IT IS A VERY SMALL HAT. THERE IS A CARD."],
		["Pip", "(reading) 'Dear Postmaster. The lanes are closing for a while. You have done everything we asked, and you did it beautifully. Nothing here is late. It is only waiting. When a courier brings you this, somebody is delivering again, so you can go off duty. Thank you. With love, all of us.'"],
		["The Postmaster", "NOT LATE. ONLY WAITING. ...OH. (the clock on its head ticks once, and stops) THEN I SHOULD LIKE TO SEND THEM HOME NOW. ALL OF THEM. MAY I?"],
		["Jax", "I think that'd be just about perfect."],
	], _send_home)

func _send_home() -> void:
	Game.flags["farthing_free"] = true
	_stream_dir = -1.0
	Game.advance_quest("the_last_post")
	hud.show_area("RETURN TO SENDER")
	Sfx.sting("victory")
	player.model.cheer()
	var c := _vp(Postlands.HALL)
	for k in 14:
		get_tree().create_timer(0.15 * k, false).timeout.connect(func():
			var p := c + Vector3(randf_range(-14, 14), 1.0, randf_range(-14, 14))
			var b := Postlands.parcel(self, p, Vector3.ONE * randf_range(0.6, 1.5), randf() * 360.0)
			b.collision_layer = 0
			FX.ring(p, Color(1.0, 0.8, 0.5), 2.0, 0.4)
			var tw := b.create_tween().set_parallel(true)
			tw.tween_property(b, "global_position", p + Vector3(randf_range(-60, 60), 140, randf_range(-60, 60)), 5.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(b, "rotation", Vector3(randf() * 9.0, randf() * 9.0, 0), 5.0)
			tw.chain().tween_callback(b.queue_free))
	Game.save_game()
	await get_tree().create_timer(4.5, false).timeout
	_talk([
		["Pip", "Look at the sky, Jax. It's going the other way."],
		["Clementine", "(over the radio) There's a canoe going past my window. There's a PIANO going past my window. Vega, what did you DO?"],
		["Jax", "One delivery. Coming back to you now."],
	])

func _final_talk() -> void:
	_talk([
		["Clementine", "(leaning on the counter, watching the parcels go) Six years of queueing, and it just wanted somebody to tell it that it had done a good job."],
		["Jax", "Don't we all. Are you coming home? There's a seat on the Kestrel."],
		["Clementine", "I thought I would. Then I looked at that window. Somebody ought to be sitting in it. (she straightens a very small badge) The Sorter's asked me to do the afternoons. ...I'm going to go and get my daughter first. Then I'm going to show her this."],
		["Clementine", "Oh. This was in the pile marked 'Recipient will not stand still'. It's for you. It's rather a lot for you."],
		["Pip", "(untying the string) They're from Rina. Eleven letters. 'Dear Jax, Pip's old charger blew up.' 'Dear Jax, the river froze.' 'Dear Jax, it's your birthday, where are you?' ...She wrote every time. They all came back."],
		["Jax", "...I told her she never wrote."],
		["Pip", "What do you want to do?"],
		["Jax", "Find me a pen. We'll drop this one off by hand."],
		["Pip", "Oh! There's a twelfth. It's dated Tuesday. 'Dear Jax, somebody sent me a golden ticket to a funfair. Gone to have a look. Back by tea.' ...Jax. It's Friday."],
	], func():
		Game.advance_quest("the_last_post")
		Game.flags["farthing_done"] = true
		Game.start_quest("golden_ticket")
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
		["EPISODE 12 COMPLETE", 38, Color(0.55, 0.9, 1.0)],
		["DEAD LETTERS", 22, Color(1.0, 0.7, 0.35)],
		["Eleven thousand years of post is on its way home, and the Postmaster has the afternoon off.", 18, Color(0.85, 0.9, 0.95)],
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
	stay.text = "Keep exploring Farthing (and every world you've visited)"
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
	Game.notify.emit("The post is moving again. The Kestrel can take you anywhere you've been.", Color(0.55, 0.9, 1.0))

# ================================================================== side jobs
func _take_card(i: int) -> void:
	Game.flags["card_%d" % i] = true
	cards[i].visible = false
	Sfx.play("pickup", -2.0, 1.1)
	Game.add_quest_counter("wish_you_were_here")
	var have := 0
	for k in 5:
		if Game.flags.has("card_%d" % k):
			have += 1
	Game.notify.emit("Postcard found  (%d / 5)" % have, Color(1.0, 0.85, 0.55))

func _korr_arrives(animate: bool) -> void:
	npcs["korr"].visible = true
	if verdict == null:
		verdict = Tidelands.frigate(self, _vp(Postlands.DESK + Vector2(-34, -34), 16.0), deg_to_rad(40.0), 0.42)
		Build.label(verdict, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)
	if animate:
		Game.say("Korr", "(over the radio) Vega. I'm at the Returns Desk. Somebody's posted my handcuffs here. Come and see me.")

func _talk_korr() -> void:
	if not Game.quests.has("stamp_collector"):
		_talk([
			["Korr", "I ordered new handcuffs. They came here. Two hundred light years out of my way, to queue."],
			["Korr", "Since I'm here: there's a stamping robot gone rogue up in the north-west. Calls itself the Stamp Collector. Peels them off other people's parcels, so nothing it touches ever gets home."],
			["Korr", "It's big, it jumps, and it's fast on the recovery. Watch the ring on the ground. Bring it in and there's a bounty in it."],
		], func():
			Game.start_quest("stamp_collector")
			if Game.flags.has("collector_dead"):
				Game.advance_quest("stamp_collector"))
		return
	if Game.at_stage("stamp_collector", 1):
		_talk([["Korr", "Forty thousand stolen stamps, all in little books. Alphabetical. I almost felt bad. Here's your money."]], func(): Game.advance_quest("stamp_collector"))
		return
	_talk([["Korr", ["My number is four hundred and nine. They're serving two.", "Mr Fitch says I'm filed under K. I didn't ask to be filed.", "That gadget of yours. Stamp, fight, vanish. I'd have given a lot for one of those on Kaldra."].pick_random()]])

func _on_collector_down(_e: Enemy) -> void:
	Game.flags["collector_dead"] = true
	markers.erase("collector")
	if Game.at_stage("stamp_collector", 0):
		Game.advance_quest("stamp_collector")
		Game.say("Pip", "The Stamp Collector's been cancelled! ...Get it? Cancelled? Korr will want to know.")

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
	for i in yards.size():
		if yards[i]["state"] == "lifted":
			_reset_yard(i)
	Sfx.set_music("farthing")
	if _fight and sorter:
		_fight = false
		markers.erase("sorter")
		sorter.queue_free()
		_clear_reinforcements()
		_spawn_sorter(false)
		_set_seal(false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Return to sender. Again.", "Ow. Handle with care, you overgrown filing cabinet.", "Still here. Still unstamped."].pick_random())
