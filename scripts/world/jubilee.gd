extends Node3D
## Jubilee, the funfair moon: Episode 13. When the Builders had finished the last of the lanes they gave themselves one day
## off, and built this to spend it on. It went dark with the lanes. Now the lanes are lit, the fair has woken up, and a
## travelling showman of a robot called Dandy Fairweather has moved in, rigged every ride, and sent golden tickets to half
## the galaxy. Nobody who has come has managed to win enough to leave.
## Rina came to see what was going on, and has got hold of the Builders' own Rail Boots, which stick to any rail. With them
## Jax rides the Comet, out-shoots a crooked gallery and climbs the Helter-Skelter, taking back the three golden bulbs that
## run the fair. The bulbs open the Big Top, where Dandy keeps the Wheel of Fortune.
## Two side jobs: Wren's runaway prizes (they are alive, and quick), and Korr's bounty on the Juggler.

const QuestData := preload("res://scripts/quests.gd")
const RIDES := ["comet", "gallery", "helter"]
const HELTER_TOP := 33.0
const GOAL := 22
const GALLERY_TIME := 45.0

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
var comet_rail: GrindRail
var ring_rail: GrindRail
var bulbs := {}                # ride -> {"node", "at"}
var cups: Array = []           # moving teacups: [body, base, low, high, phase]
var ducks: Array = []          # gallery targets: Duck
var gallery := {"on": false, "t": 0.0, "score": 0}
var shutters: Array[Node3D] = []
var prizes: Array = []         # runaway toys: {node, home, to, from, k, wait, got}
var carousel: Node3D
var gate_body: StaticBody3D
var gate_bars: Array[Node3D] = []
var wheel: FortuneWheel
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
var _pads: Array = []          # bouncers: [position, landing, time]
var _pad_cd := 0.0
var _practised := 0.0
var _cars: Array = []          # [node, how far along]

class Duck extends StaticBody3D:
	## One tin duck, going along its row. good: worth points. Dandy's own face costs some.
	var level: Node
	var value := 1
	var row := 0
	var x := 0.0
	var down := 0.0
	var hit_radius := 0.5
	func take_damage(_amount: float, _from: Vector3, _kind := "") -> void:
		level.duck_hit(self)

func _ready() -> void:
	Game.in_menu = false
	Game.location = "jubilee"
	Game.markers = markers
	Terrain.height_override = Fairground.height_at
	Terrain.water_level = Fairground.WATER_H
	get_tree().paused = false
	if Game.quests.has("golden_ticket") and not Game.is_quest_done("golden_ticket"):
		Game.advance_quest("golden_ticket")
	if not Game.quests.has("roll_up"):
		Game.start_quest("roll_up", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_foliage()
	_build_gate()
	_build_comet()
	_build_gallery()
	_build_helter()
	_build_big_top()
	_build_camp()
	_build_prizes()
	_build_npcs()
	WhackABoard.add_to(self)
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Jubilee built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("jubilee")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("jubilee_intro"):
		_intro()
	else:
		hud.show_area("JUBILEE\nThe Funfair Moon")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.05, 0.12, 0.34)
	sm.sky_horizon_color = Color(0.95, 0.5, 0.52)
	sm.ground_horizon_color = Color(0.5, 0.34, 0.5)
	sm.ground_bottom_color = Color(0.1, 0.1, 0.22)
	sm.sky_curve = 0.1
	sm.sun_angle_max = 24.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.82)
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.5
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.5, 0.38, 0.6)
	env.fog_density = 0.0026
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = 0.3
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.68, 0.56)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-24, 52, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.4
	add_child(sun)
	# The world it goes round, enormous and ringed
	var far := Build.pivot(self, Vector3(-520, 210, -560), Vector3(18, 0, 24))
	Build.sphere(far, 120.0, Build.plain(Color(0.86, 0.62, 0.74), 0.95), Vector3.ZERO, Vector3.ONE, 48).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in [[158.0, 176.0, Color(0.95, 0.8, 0.72)], [184.0, 212.0, Color(0.72, 0.62, 0.86)]]:
		var ring := Build.torus(far, r[0], r[1], Build.plain(r[2], 0.95))
		ring.scale.y = 0.03
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# More fair on the horizon: tents and big wheels in silhouette, with their lights on
	var rng := RandomNumberGenerator.new()
	rng.seed = 810
	for i in 26:
		var a := i * TAU / 26.0 + rng.randf_range(-0.08, 0.08)
		var d := rng.randf_range(300.0, 380.0)
		var at := Vector3(sin(a) * d, 12.0, cos(a) * d)
		if i % 4 == 0:
			var w := Models.place(self, "fair/boss_wheel", at, rad_to_deg(a) + rng.randf_range(-40, 40), rng.randf_range(2.4, 3.6), {}, {"shadow": false})
			w.set_meta("no_detail", true)
		else:
			Models.place(self, "fair/big_top", at, rng.randf() * 360.0, rng.randf_range(7.0, 12.0), {"canvas_red": Fairground.TINTS[i % 5]}, {"shadow": false})

func _build_terrain() -> void:
	var res := Fairground.RES
	var half := Fairground.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Fairground.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Fairground.ground_color(x, z, h, Fairground.path_distance(Vector2(x, z)))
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
	Surf.ground(mat, "jubilee")
	GroundCover.add_to(self, "jubilee", Fairground.bare_distance)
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
	return not Quarter.covers("jubilee", p, margin) and absf(x) < 184.0 and absf(z) < 184.0 and Fairground.path_distance(p) > 2.8 + margin and p.distance_to(WhackABoard.SPOT) > 11.0 + margin and not Fairground.in_zone(p, margin)

func _build_foliage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var mat := Foliage.make_material(0.0, 0.1)
	var body := StaticBody3D.new()
	add_child(body)
	var trees := []
	var tints := []
	var bushes := []
	var bush_tints := []
	for i in 380:
		var x := rng.randf_range(-184, 184)
		var z := rng.randf_range(-184, 184)
		var s := rng.randf_range(0.9, 1.7)
		if not _ok_for_plant(x, z, 4.0) or rng.randf() > 0.55:
			continue
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), _sp(x, z, -0.15)))
		tints.append([Color(1.0, 0.75, 0.9), Color(0.85, 0.7, 1.1), Color(1.1, 0.9, 0.95)][i % 3])
		Build.collider_cyl(body, 0.35 * s, 5.0 * s, _sp(x, z, 2.5 * s))
	for i in 480:
		var x := rng.randf_range(-184, 184)
		var z := rng.randf_range(-184, 184)
		if not _ok_for_plant(x, z, 1.0):
			continue
		bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.1)), _sp(x, z, -0.1)))
		bush_tints.append([Color(0.6, 1.0, 0.9), Color(0.75, 0.9, 1.2), Color(1.2, 0.7, 0.9)][i % 3])
	Foliage.scatter(self, Foliage.plant("blossom"), trees, mat, tints)
	Foliage.scatter(self, Foliage.bush(), bushes, mat, bush_tints)
	# Lamps along every road, with bulbs strung from one to the next
	var strings := []
	var lit := 0
	for path in Fairground.PATHS:
		var last := Vector3.INF
		for k in range(path.size() - 1):
			var a: Vector2 = path[k]
			var b: Vector2 = path[k + 1]
			var side := (b - a).normalized().rotated(PI * 0.5) * 3.6
			for j in int(a.distance_to(b) / 15.0) + 1:
				var q := a.lerp(b, (j + 0.5) / (int(a.distance_to(b) / 15.0) + 1)) + side
				if Fairground.path_distance(q) < 3.0 or q.distance_to(Fairground.BIGTOP) < Fairground.ARENA_R + 4.0:
					last = Vector3.INF
					continue
				var at := _sp(q.x, q.y, -0.05)
				Models.place(self, "fair/fair_lamp", at, rng.randf() * 180.0, 1.0)
				Build.collider_cyl(body, 0.14, 4.4, at + Vector3(0, 2.2, 0))
				lit += 1
				if lit % 3 == 0:
					var l := Build.light(self, at + Vector3(0, 4.3, 0), Color(1.0, 0.78, 0.5), 1.8, 12.0)
					l.distance_fade_enabled = true
					l.distance_fade_begin = 60.0
				if last != Vector3.INF and last.distance_to(at) < 24.0:
					strings.append([last + Vector3(0, 4.2, 0), at + Vector3(0, 4.2, 0)])
				last = at
	Fairground.string_lights(self, strings)
	# Side-stalls, tents and carts out on the lawns
	for i in 46:
		var x := rng.randf_range(-170, 170)
		var z := rng.randf_range(-170, 170)
		var p := Vector2(x, z)
		var pd := Fairground.path_distance(p)
		if Fairground.in_zone(p, 5.0) or pd < 7.0:
			continue
		var at := _sp(x, z, -0.1)
		match i % 5:
			0, 1: Fairground.tent(self, at, rng.randf_range(0.9, 1.7), {"canvas_red": Fairground.TINTS[rng.randi() % 5]})
			2: Fairground.solid(self, "ticket_booth", at, rng.randf() * 360.0, 1.1, Vector3(2.0, 2.6, 1.7), {"canvas_red": Fairground.TINTS[rng.randi() % 5]})
			3: Models.place(self, "fair/balloons", at, 0.0, 1.3)
			4: Fairground.solid(self, "popcorn", at, rng.randf() * 360.0, 1.2, Vector3(1.6, 2.4, 1.1))

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

func _sp(x: float, z: float, lift := 0.0) -> Vector3:
	return Fairground.point(x, z, lift)

func _vp(v: Vector2, lift := 0.0) -> Vector3:
	return Fairground.point(v.x, v.y, lift)

# ================================================================== the Main Gate
func _build_gate() -> void:
	ship_root = Structures.ship(self, _vp(Fairground.LANDING) + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	var g := Fairground.GATE
	# The way in: two striped towers and a sign you can read from orbit
	var road := Vector2(-134, 134) - g
	var yaw := rad_to_deg(atan2(road.x, road.y))
	var front := _vp(g + road.normalized() * 19.0)
	var basis_ := Basis(Vector3.UP, deg_to_rad(yaw))
	var body := StaticBody3D.new()
	add_child(body)
	for s in [-1, 1]:
		var at := front + basis_ * Vector3(s * 7.0, 0, 0)
		for k in 6:
			Build.cyl(self, 1.5, 1.6, Fairground.m_red() if k % 2 == 0 else Fairground.m_white(), at + Vector3(0, 0.8 + k * 1.6, 0), Vector3.ZERO, 1.5, 24)
		Build.cyl(self, 2.1, 3.0, Fairground.m_navy(), at + Vector3(0, 11.1, 0), Vector3.ZERO, 0.1, 24)
		Build.sphere(self, 0.4, Fairground.m_bulb(), at + Vector3(0, 12.8, 0), Vector3.ONE, 14)
		Build.collider_cyl(body, 1.5, 9.6, at + Vector3(0, 4.8, 0))
	Fairground.sign_board(self, front + Vector3(0, 8.4, 0), yaw, "JUBILEE", 12.0, Color(1.0, 0.75, 0.35))
	carousel = Models.place(self, "fair/carousel", _vp(g + Vector2(4, -8), -0.05), 0.0, 1.15)
	Build.collider_cyl(body, 7.3, 0.55, _vp(g + Vector2(4, -8), 0.25))
	Build.collider_cyl(body, 1.7, 6.0, _vp(g + Vector2(4, -8), 3.0))
	var spin := Models.part(carousel, "spin")
	for k in 8:
		var a := k * TAU / 8.0
		var h := Models.make("fair/horse", {"paint_body": [Color(0.96, 0.94, 0.9), Color(0.3, 0.22, 0.24), Color(0.95, 0.6, 0.68), Color(0.4, 0.7, 0.8)][k % 4]})
		spin.add_child(h)
		h.position = Vector3(cos(a) * 4.6, 1.5, sin(a) * 4.6)
		h.rotation.y = -a
		h.name = "Horse%d" % k
	Build.light(self, _vp(g + Vector2(4, -8), 4.4), Color(1.0, 0.75, 0.5), 4.0, 16.0)
	Fairground.solid(self, "ticket_booth", _vp(g + Vector2(-14, -6), -0.05), 60.0, 1.4, Vector3(2.0, 2.6, 1.7))
	Fairground.solid(self, "popcorn", _vp(g + Vector2(-9, 11), -0.05), -30.0, 1.3, Vector3(1.6, 2.4, 1.1))
	Fairground.solid(self, "ticket_booth", _vp(g + Vector2(14, 9), -0.05), -120.0, 1.3, Vector3(2.0, 2.6, 1.7), {"canvas_red": Fairground.TINTS[1]})
	Models.place(self, "fair/balloons", _vp(g + Vector2(-16, 4)), 0.0, 1.5)
	Models.place(self, "fair/balloons", _vp(g + Vector2(15, -2)), 40.0, 1.4)
	for q in [Vector2(-22, -14), Vector2(4, -30), Vector2(26, 2)]:
		Fairground.tent(self, _vp(g + q, -0.1), 1.6, {"canvas_red": Fairground.TINTS[int(absf(q.x)) % 5]})
	var ring := []
	for k in 8:
		var a := k * TAU / 8.0 + 0.3
		var at := _vp(g + Vector2(cos(a), sin(a)) * 17.0)
		Models.place(self, "fair/fair_lamp", at, rad_to_deg(a), 1.25)
		ring.append(at + Vector3(0, 5.2, 0))
	var strings := []
	for k in 8:
		strings.append([ring[k], ring[(k + 1) % 8]])
		strings.append([ring[k], _vp(g + Vector2(4, -8), 9.6)])
	Fairground.string_lights(self, strings)
	# The practice rail: a figure of nothing much, two hops and a side-step
	var p := Fairground.PRACTICE
	var a := [_vp(p + Vector2(-14, -5), 0.9), _vp(p + Vector2(-7, -5), 1.6), _vp(p + Vector2(2, -4), 2.6), _vp(p + Vector2(11, 0), 3.0), _vp(p + Vector2(18, 7), 2.6), _vp(p + Vector2(24, 15), 1.4)]
	var r := GrindRail.make(self, a, {"speed": 13.0, "color": Color(1.0, 0.75, 0.35), "gap": 7.0})
	r.add_block(20.0)
	r.name = "Practice"
	Fairground.sign_board(self, _vp(p + Vector2(-15, -5), 5.2), -90.0, "RAIL BOOTS: TRY ME", 9.0, Color(1.0, 0.8, 0.4))
	for s in [-4.0, 4.0]:
		Build.cyl(self, 0.14, 5.4, Fairground.m_navy(), _vp(p + Vector2(-15, -5 + s), 2.6))
	_marker("practice", _vp(p + Vector2(-14, -5), 2.0))
	_marker("gate", _vp(g, 1.0))

func _golden_bulb(id: String, at: Vector3) -> void:
	Build.cyl(self, 0.8, 0.5, Fairground.m_navy(), at + Vector3(0, 0.25, 0), Vector3.ZERO, 0.7, 24)
	Build.cyl(self, 0.5, 0.5, Fairground.m_gold(), at + Vector3(0, 0.75, 0), Vector3.ZERO, 0.4, 24)
	var n := Models.place(self, "fair/golden_bulb", at + Vector3(0, 1.0, 0), 0.0, 1.0)
	Build.light(n, Vector3(0, 0.9, 0), Color(1.0, 0.8, 0.4), 4.0, 13.0)
	bulbs[id] = {"node": n, "at": at}
	Interactable.create(self, at + Vector3.UP, "Take the golden bulb", func(): _take_bulb(id), 2.8, func():
		return not Game.flags.has("bulb_" + id) and Game.flags.has("rail_boots") and (id != "gallery" or Game.flags.has("gallery_won")))

# ================================================================== ride one: the Comet
func _build_comet() -> void:
	var c := Fairground.COMET
	var up := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, maxf(y, Fairground.height_at(x, z) + 3.2), z)
	var pts := [_vp(c + Vector2(0, 8), 1.5), _vp(c + Vector2(12, 12), 2.2), up.call(38.0, 9.0, 146.0), up.call(66.0, 17.0, 152.0), up.call(98.0, 26.0, 146.0), up.call(128.0, 33.0, 130.0), up.call(148.0, 32.0, 104.0),
		up.call(142.0, 22.0, 82.0), up.call(120.0, 13.0, 76.0), up.call(98.0, 14.0, 88.0), up.call(84.0, 20.0, 108.0), up.call(62.0, 25.0, 118.0), up.call(42.0, 24.0, 108.0), up.call(44.0, 26.0, 90.0), up.call(34.0, 29.0, 80.0)]
	comet_rail = GrindRail.make(self, pts, {"speed": 20.0, "track": true, "color": Color(1.0, 0.8, 0.4), "gap": 17.0})
	comet_rail.name = "Comet"
	for k in [0.13, 0.2, 0.31, 0.38, 0.52, 0.58, 0.72, 0.8, 0.9]:
		comet_rail.add_block(comet_rail.length * k)
	# A plain rail runs beside the middle of the ride, for anyone who would rather go round the barriers than over them
	var side := []
	for k in 12:
		var s := comet_rail.length * (0.42 + k * 0.026)
		var d := comet_rail.along(s)
		side.append(comet_rail.at(s) + d.cross(Vector3.UP).normalized() * 4.6)
	var r2 := GrindRail.make(self, side, {"speed": 21.0, "color": Color(0.4, 0.9, 1.0), "posts": false})
	r2.name = "CometSide"
	for k in [0.35, 0.7]:
		r2.add_block(r2.length * k)
	# The station
	var at := _vp(c)
	var deck := Build.solid_box(self, Vector3(16, 1.0, 8), Build.mat(Color(0.5, 0.32, 0.2), 0.7, 0.0, 0.0, "planks"), at + Vector3(0, 0.1, 0))
	deck.name = "CometDeck"
	var hall := StaticBody3D.new()
	add_child(hall)
	hall.position = at
	Models.place(hall, "outlands/comet_station")
	for x in [-7.0, 7.0]:
		for z in [-3.2, 3.2]:
			Build.collider_cyl(hall, 0.3, 5.0, Vector3(x, 3.0, z))
	Build.collider_cyl(hall, 0.95, 2.6, Vector3(5.4, 1.9, 2.9))
	for x in [-4.6, 0.0, 4.6]:
		Build.light(hall, Vector3(x, 4.4, 0), Color(1.0, 0.82, 0.55), 1.7, 8.0)
	Fairground.sign_board(self, at + Vector3(-3.4, 7.1, -4.5), 180.0, "THE COMET", 8.0, Color(1.0, 0.8, 0.4))
	Fairground.sign_board(self, at + Vector3(-3.4, 7.1, 4.5), 0.0, "THE COMET", 8.0, Color(1.0, 0.8, 0.4))
	for k in 3:
		var car := Models.place(self, "fair/coaster_car", Vector3.ZERO, 0.0, 1.0, {"paint_body": Fairground.TINTS[k]})
		_cars.append([car, comet_rail.length * (0.05 + k * 0.33)])
	# The Crown, at the top of the last climb
	var top: Vector3 = pts[pts.size() - 1]
	var crown := top + Vector3(-5.5, -1.6, -5.0)
	Build.cyl(self, 5.0, 0.8, Fairground.m_navy(), crown - Vector3(0, 0.4, 0), Vector3.ZERO, 5.0, 40)
	Build.torus(self, 4.8, 5.1, Fairground.m_gold(), crown + Vector3(0, 0.02, 0))
	var cb := StaticBody3D.new()
	add_child(cb)
	Build.collider_cyl(cb, 5.0, 0.8, crown - Vector3(0, 0.4, 0))
	var foot := Fairground.height_at(crown.x, crown.z)
	Build.cyl(self, 1.4, crown.y - foot, Fairground.m_red(), Vector3(crown.x, (crown.y + foot) * 0.5 - 0.5, crown.z), Vector3.ZERO, 0.9, 20)
	Build.collider_cyl(cb, 1.3, crown.y - foot - 1.0, Vector3(crown.x, (crown.y + foot) * 0.5 - 0.6, crown.z))
	comet_rail.landing = crown + Vector3(1.0, 0.2, 1.0)
	_golden_bulb("comet", crown + Vector3(-1.5, 0, -1.5))
	# And the quick way down, right back to the Main Gate
	var down := [crown + Vector3(-4.2, 0.9, 0), Vector3(4, crown.y - 2.0, 80), Vector3(-20, crown.y - 8.0, 88), Vector3(-46, 12.5, 94), Vector3(-64, 6.4, 97), Vector3(-73, 3.8, 99)]
	var home := GrindRail.make(self, down, {"speed": 24.0, "color": Color(1.0, 0.45, 0.65), "gap": 20.0})
	home.name = "HomeRun"
	_marker("comet", at + Vector3(0, 2.4, 6.0))
	Fairground.bouncer(self, at + Vector3(9.5, 0.0, 2.0), Color(1.0, 0.8, 0.4))
	_pads.append([at + Vector3(9.5, 0.0, 2.0), comet_rail.at(14.0) + Vector3(0, 0.2, 0), 1.0])

# ================================================================== ride two: the Shooting Gallery
func _build_gallery() -> void:
	var g := _vp(Fairground.GALLERY)
	# Three rows of ducks behind a counter, facing west
	var back := g + Vector3(12.0, 0, 0)
	Build.solid_box(self, Vector3(1.0, 9.0, 22.0), Fairground.m_navy(), back + Vector3(1.5, 4.5, 0))
	for z in [-11.0, 11.0]:
		Build.solid_box(self, Vector3(12.0, 9.0, 0.8), Fairground.m_red(), back + Vector3(-4.0, 4.5, z))
		for k in 5:
			Build.box(self, Vector3(1.2, 9.05, 0.85), Fairground.m_white(), back + Vector3(-9.0 + k * 2.4, 4.5, z))
	Build.box(self, Vector3(13.0, 0.4, 23.0), Fairground.m_red(), back + Vector3(-4.0, 9.2, 0))
	for k in 12:
		Build.box(self, Vector3(1.8, 0.12, 1.92), Fairground.m_white() if k % 2 == 0 else Fairground.m_red(), back + Vector3(-11.0, 8.7, -10.5 + k * 1.92), Vector3(0, 0, 24))
	Build.solid_box(self, Vector3(1.2, 1.15, 20.0), Fairground.m_red(), g + Vector3(-1.0, 0.57, 0))
	Build.box(self, Vector3(1.6, 0.14, 20.4), Fairground.m_gold(), g + Vector3(-1.0, 1.2, 0))
	Fairground.sign_board(self, g + Vector3(0.4, 10.8, 0), -90.0, "DEAD-EYE DUCKS", 15.0, Color(1.0, 0.6, 0.7))
	for z in [-7.0, 0.0, 7.0]:
		Build.light(self, back + Vector3(-5.0, 7.6, z), Color(1.0, 0.85, 0.65), 3.0, 12.0)
	for row in 3:
		var x := 4.0 + row * 2.8
		var y := 1.3 + row * 1.75
		Build.box(self, Vector3(0.5, y, 20.5), Fairground.m_navy() if row % 2 else Build.mat(Color(0.14, 0.5, 0.6), 0.5, 0.0, 0.0, "paint"), g + Vector3(x - 0.3, y * 0.5, 0))
		for k in 7:
			var d := Duck.new()
			d.level = self
			d.row = row
			d.x = k * 3.0
			d.value = 3 if k == 3 else (-2 if (k + row) % 5 == 1 else 1)
			d.collision_layer = 8
			d.collision_mask = 0
			add_child(d)
			Build.collider_box(d, Vector3(0.5, 1.0, 1.1), Vector3(0, 0.6, 0))
			if d.value < 0:
				var face := Models.place(d, "fair/dandy", Vector3(0, -1.6, 0), -90.0, 0.95)
				face.name = "Face"
			else:
				Models.place(d, "fair/duck", Vector3(0, 0.7, 0), -90.0 if row % 2 == 0 else 90.0, 1.35 if d.value == 1 else 1.0, {"paint_gold": Color(1.0, 0.86, 0.3)} if d.value == 1 else {"paint_gold": Color(1.0, 0.45, 0.65)})
			ducks.append(d)
	# Dandy's little improvement: painted boards that slide across just when you have your eye in
	for k in 2:
		var s := Build.box(self, Vector3(0.2, 4.4, 5.6), Fairground.m_white(), g + Vector3(2.6, 3.2, 0))
		Build.label(s, "OOPS!", Vector3(-0.15, 0, 0), Color(0.86, 0.2, 0.26), 260, false).rotation.y = -PI * 0.5
		s.visible = false
		var sb := StaticBody3D.new()
		s.add_child(sb)
		Build.collider_box(sb, Vector3(0.2, 4.4, 5.6), Vector3.ZERO)
		sb.collision_layer = 0
		shutters.append(s)
	_golden_bulb("gallery", g + Vector3(-1.0, 1.25, 8.0))
	Interactable.create(self, g + Vector3(-3.0, 0.8, 0), "Play Dead-Eye Ducks", _start_gallery, 3.2, func(): return not gallery["on"] and Game.flags.has("rail_boots") and not dialogue.active)
	_marker("gallery", g + Vector3(-3.0, 2.0, 0))
	_run_ducks(0.0)

func _start_gallery() -> void:
	if not Game.flags.has("gallery_met"):
		Game.flags["gallery_met"] = true
		_talk([
			["Dandy Fairweather", "(from a loudspeaker shaped like a tulip) Roll up, roll UP! Dead-Eye Ducks, the honest game for honest folk! %d points in forty-five seconds wins the golden bulb!" % GOAL],
			["Pip", "What's the most anyone's ever scored?"],
			["Dandy Fairweather", "Nineteen! What a lovely round number, nineteen. Yellow ducks are one, pink ducks are three, and please, I beg you, do not shoot my face. It's two points off. It's hand-painted."],
		], _run_gallery)
		return
	_run_gallery()

func _run_gallery() -> void:
	gallery = {"on": true, "t": GALLERY_TIME, "score": 0}
	Sfx.play("arena_horn", -4.0)
	hud.show_area("DEAD-EYE DUCKS")
	Game.job_title = "Dead-Eye Ducks"

func duck_hit(d: Duck) -> void:
	if d.down > 0.0:
		return
	d.down = 1.6
	Sfx.play_at("clang", d.global_position, -4.0, 1.7 if d.value > 0 else 0.6)
	FX.sparks(d.global_position + Vector3.UP * 0.7, Color(1.0, 0.8, 0.4), 6, 4.0)
	if gallery["on"]:
		gallery["score"] = maxi(0, gallery["score"] + d.value)
		get_tree().call_group("hud", "damage_number", d.global_position + Vector3.UP * 1.6, float(absi(d.value)), d.value == 3)
		if d.value < 0:
			Game.notify.emit("Not the face!  -2", Color(1.0, 0.5, 0.5))

func _run_ducks(delta: float) -> void:
	var g := _vp(Fairground.GALLERY)
	var rush := 1.0
	if gallery["on"]:
		gallery["t"] -= delta
		rush = 1.0 + 0.9 * (1.0 - gallery["t"] / GALLERY_TIME)
		Game.job_text = "%d / %d points   %d s" % [gallery["score"], GOAL, int(ceil(gallery["t"]))]
		if gallery["score"] >= GOAL:
			_end_gallery(true)
		elif gallery["t"] <= 0.0 or player.global_position.distance_to(g) > 34.0:
			_end_gallery(false)
	for d in ducks:
		var dir := 1.0 if d.row % 2 == 0 else -1.0
		d.x = fposmod(d.x + delta * (2.2 + d.row * 0.7) * rush, 21.0)
		d.down = maxf(0.0, d.down - delta)
		var z: float = (d.x - 10.5) * dir
		d.position = g + Vector3(4.0 + d.row * 2.8, 1.2 + d.row * 1.75 + sin(d.x * 2.0) * 0.12, z)
		d.rotation.z = lerpf(d.rotation.z, -1.5 if d.down > 0.0 else 0.0, clampf(delta * 14.0, 0.0, 1.0))
		d.visible = absf(z) < 9.9
		d.collision_layer = 8 if d.visible and d.down <= 0.0 else 0
	for k in 2:
		var s := shutters[k]
		var on: bool = gallery["on"] and gallery["t"] < 32.0 and fmod(_t + k * 4.3, 8.6) < 3.4
		if on and not s.visible:
			Sfx.play_at("mach_door_hydraulic", s.global_position, -2.0, 1.5)
			if k == 0 and not Game.flags.has("gallery_cheat"):
				Game.flags["gallery_cheat"] = true
				Game.say("Pip", "Hey! He's sliding boards across! That's cheating!")
		s.visible = on
		(s.get_child(s.get_child_count() - 1) as StaticBody3D).collision_layer = 1 if on else 0
		s.position = g + Vector3(2.6, 3.4, sin(_t * 1.1 + k * PI) * 6.0)

func _end_gallery(won: bool) -> void:
	gallery["on"] = false
	Game.job_title = ""
	Game.job_text = ""
	if won and not Game.flags.has("gallery_won"):
		Game.flags["gallery_won"] = true
		Game.say("Dandy Fairweather", "Twenty-two?! TWENTY-TWO?! Nobody gets... I mean, congratulations! Take the bulb. Skittles! See our winner OUT.")
		Sfx.sting("item")
		var g := _vp(Fairground.GALLERY)
		for k in 7:
			var e := _spawn("skittle", g + Vector3(-14.0 - (k % 2) * 2.0, 0, -6.0 + k * 2.0), 40.0)
			e.active = true
	elif won:
		var pay := 40 + int(gallery["t"]) * 4
		Game.add_credits(pay)
		Game.notify.emit("%d points with %d seconds left!  +%d credits" % [gallery["score"], int(gallery["t"]), pay], Color(1.0, 0.85, 0.4))
	else:
		Game.notify.emit("%d points. So close!  (He says that to everybody.)" % gallery["score"], Color(1.0, 0.7, 0.5))
		Sfx.play("ui", -2.0, 0.5)

# ================================================================== ride three: the Helter-Skelter
func _build_helter() -> void:
	var h := _vp(Fairground.HELTER)
	var body := StaticBody3D.new()
	add_child(body)
	for k in 11:
		var r := lerpf(5.2, 3.6, k / 10.0)
		Build.cyl(self, r + 0.14, 3.0, Fairground.m_red() if k % 2 == 0 else Fairground.m_white(), h + Vector3(0, 1.5 + k * 3.0, 0), Vector3.ZERO, r, 32)
	Build.collider_cyl(body, 4.6, HELTER_TOP, h + Vector3(0, HELTER_TOP * 0.5, 0))
	Build.cyl(self, 5.6, 0.7, Fairground.m_navy(), h + Vector3(0, HELTER_TOP + 0.05, 0), Vector3.ZERO, 5.6, 36)
	Build.collider_cyl(body, 5.6, 0.7, h + Vector3(0, HELTER_TOP + 0.05, 0))
	for k in 8:
		var a := k * TAU / 8.0
		Build.cyl(self, 0.12, 4.0, Fairground.m_gold(), h + Vector3(cos(a) * 5.2, HELTER_TOP + 2.4, sin(a) * 5.2))
	Models.place(self, "fair/big_top", h + Vector3(0, HELTER_TOP + 2.2, 0), 0.0, 1.0)
	Fairground.sign_board(self, h + Vector3(0, 3.8, 5.6), 0.0, "HELTER-SKELTER", 12.0, Color(0.6, 0.95, 1.0))
	Fairground.sign_board(self, h + Vector3(-5.6, 3.8, 0), -90.0, "HELTER-SKELTER", 9.0, Color(0.6, 0.95, 1.0))
	# Balconies round the tower, with teacups going up and down between them
	var steps := 6
	for k in steps + 1:
		var a := k * 1.15 + 2.2
		var y := 1.6 + k * 4.9
		if k > 0:
			var c := h + Vector3(cos(a) * 6.6, y, sin(a) * 6.6)
			var b := Build.solid_box(self, Vector3(4.6, 0.4, 3.6), Fairground.m_navy(), c, Vector3(0, -rad_to_deg(a), 0))
			Build.box(b, Vector3(4.8, 0.16, 3.8), Fairground.m_gold(), Vector3(0, 0.02, 0))
			Build.light(self, c + Vector3(0, 2.4, 0), Color(1.0, 0.75, 0.5), 1.4, 7.0)
			if k == 3 and not Game.flags.has("bulb_helter"):
				var j := _spawn("jack", c + Vector3(cos(a) * 0.4, 0.2, sin(a) * 0.4), 8.5)
				j.home = c
		if k < steps:
			var a2 := a + 0.575
			var cup := AnimatableBody3D.new()
			cup.sync_to_physics = true
			add_child(cup)
			Models.place(cup, "fair/teacup", Vector3(0, -1.5, 0), 0.0, 1.15, {"paint_body": Fairground.TINTS[k % 5]})
			Build.collider_cyl(cup, 1.7, 0.4, Vector3(0, -0.45, 0))
			var base := h + Vector3(cos(a2) * 9.2, 0, sin(a2) * 9.2)
			cups.append([cup, base, (y + 0.5) if k > 0 else 0.75, y + 5.2, k * 1.3])
	_golden_bulb("helter", h + Vector3(0, HELTER_TOP + 0.4, 0))
	# The slide: a rail that winds all the way down
	var spiral := []
	for k in 34:
		var q := k / 33.0
		var a := 0.4 - q * TAU * 3.2
		spiral.append(h + Vector3(cos(a) * lerpf(7.2, 13.5, q), lerpf(HELTER_TOP + 1.4, 1.0, q), sin(a) * lerpf(7.2, 13.5, q)))
	var r := GrindRail.make(self, spiral, {"speed": 17.0, "color": Color(0.5, 0.95, 1.0), "posts": false})
	r.name = "Slide"
	_marker("helter", h + Vector3(cos(2.2) * 12.0, 2.0, sin(2.2) * 12.0))

func _run_cups(_delta: float) -> void:
	for c in cups:
		var body: AnimatableBody3D = c[0]
		# A pause at each end, so that there is time to step on and off
		var k := clampf(0.5 - 0.72 * cos(_t * 0.75 + c[4]), 0.0, 1.0)
		var base: Vector3 = c[1]
		body.global_position = Vector3(base.x, base.y + lerpf(c[2], c[3], k), base.z)

# ================================================================== the Big Top
func _build_big_top() -> void:
	var c := _vp(Fairground.BIGTOP)
	var e := Fairground.entry_dir()
	var gate_a := atan2(e.y, e.x)
	var n := 28
	var r := Fairground.ARENA_R + 1.5
	for k in n:
		var a := gate_a + (k + 0.5) * TAU / n
		if k == 0 or k == n - 1:
			continue
		var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
		var w := TAU * r / n + 0.3
		var wall := Build.solid_box(self, Vector3(w, 9.0, 0.7), Fairground.m_red() if k % 2 == 0 else Fairground.m_white(), p + Vector3(0, 4.5, 0), Vector3(0, -rad_to_deg(a) + 90.0, 0))
		Build.box(wall, Vector3(w, 0.4, 1.2), Fairground.m_gold(), Vector3(0, 4.6, 0))
	var strings := []
	var poles := []
	for k in 10:
		var a := gate_a + (k + 0.5) * TAU / 10.0
		var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
		Build.cyl(self, 0.45, 19.0, Fairground.m_navy(), p + Vector3(0, 9.5, 0), Vector3.ZERO, 0.3, 16)
		Build.sphere(self, 0.6, Fairground.m_bulb(), p + Vector3(0, 19.4, 0), Vector3.ONE, 16)
		poles.append(p + Vector3(0, 18.6, 0))
		if k % 2 == 0:
			Build.light(self, p * 0.9 + c * 0.1 + Vector3(0, 13.0, 0), [Color(1.0, 0.6, 0.45), Color(0.6, 0.75, 1.0)][k / 2 % 2], 4.5, 30.0)
	for k in 10:
		strings.append([poles[k], poles[(k + 1) % 10]])
	Fairground.string_lights(self, strings)
	# The ring rail dips four times, so that it can be caught from the sawdust
	var ring := []
	for k in 32:
		var a := gate_a + k * TAU / 32.0
		ring.append(c + Vector3(cos(a) * 25.0, 2.7 - 1.7 * cos(k * TAU / 8.0), sin(a) * 25.0))
	ring_rail = GrindRail.make(self, ring, {"loop": true, "speed": 19.0, "color": Color(1.0, 0.8, 0.35), "gap": 13.0})
	ring_rail.name = "Ring"
	# The gate stays shut until its three sockets have their bulbs back
	var g := _vp(Fairground.BIGTOP) + Vector3(e.x, 0, e.y) * r
	gate_body = StaticBody3D.new()
	add_child(gate_body)
	gate_body.global_position = g
	gate_body.rotation.y = atan2(e.x, e.y)
	Build.collider_box(gate_body, Vector3(17.0, 9.0, 1.0), Vector3(0, 4.5, 0))
	for k in 13:
		var bar := Build.cyl(gate_body, 0.16, 8.0, Fairground.m_gold(), Vector3(-7.2 + k * 1.2, 4.0, 0), Vector3.ZERO, 0.16, 12)
		gate_bars.append(bar)
	for s in [-1.0, 1.0]:
		var tower := g + Basis(Vector3.UP, gate_body.rotation.y) * Vector3(s * 9.0, 0, 0)
		for k in 7:
			Build.cyl(self, 1.7, 1.7, Fairground.m_red() if k % 2 == 0 else Fairground.m_white(), tower + Vector3(0, 0.85 + k * 1.7, 0), Vector3.ZERO, 1.7, 24)
		var tb := StaticBody3D.new()
		add_child(tb)
		Build.collider_cyl(tb, 1.7, 12.0, tower + Vector3(0, 6.0, 0))
		Models.place(self, "fair/big_top", tower + Vector3(0, 11.6, 0), 0.0, 0.42)
	Fairground.sign_board(self, g + Vector3(0, 11.0, 0), rad_to_deg(gate_body.rotation.y), "THE BIG TOP", 15.0, Color(1.0, 0.75, 0.4))
	for k in 3:
		var sock := Build.cyl(gate_body, 0.55, 0.4, Fairground.m_navy(), Vector3(-2.4 + k * 2.4, 8.3, 0.5))
		var b := Models.place(sock, "fair/golden_bulb", Vector3(0, 0.1, 0), 0.0, 1.1)
		b.name = "Bulb"
		b.visible = false
		sock.name = "Socket%d" % k
	_marker("big_top", _vp(Fairground.BIGTOP_ENTRY, 2.0))
	Interactable.create(self, _vp(Fairground.BIGTOP) + Vector3(e.x, 0, e.y) * (r + 3.0) + Vector3.UP, "Fit the golden bulbs", _open_gate, 5.0, func(): return Game.at_stage("the_big_top", 0) and not Game.flags.has("top_open"))

func _build_camp() -> void:
	var c := Fairground.CAMP
	for q in [[Vector2(-9, -4), 1.5], [Vector2(9, -6), 1.3], [Vector2(2, -13), 1.7]]:
		Fairground.tent(self, _vp(c + q[0], -0.1), q[1], {"canvas_red": Color(0.35, 0.2, 0.5)})
	Models.place(self, "props/prop_campfire", _vp(c + Vector2(0, 5)))
	Build.light(self, _vp(c + Vector2(0, 5), 1.2), Color(1.0, 0.55, 0.25), 2.4, 10.0)
	Fairground.solid(self, "coaster_car", _vp(c + Vector2(-7, 7)), 70.0, 1.2, Vector3(1.6, 1.2, 2.6), {"paint_body": Color(0.4, 0.25, 0.6)})
	# The Lost Lawn: somebody's picnic, eleven thousand years late
	var l := Fairground.LAWN
	for k in 6:
		var a := k * TAU / 6.0
		Models.place(self, "fair/horse", _vp(l + Vector2(cos(a), sin(a)) * 7.0, 0.85), rad_to_deg(-a), 1.2, {"paint_body": Fairground.TINTS[k % 5]})
	Models.place(self, "fair/teacup", _vp(l, 0.0), 0.0, 2.2, {"paint_body": Color(0.95, 0.9, 0.8)})
	Build.light(self, _vp(l, 4.0), Color(0.7, 0.8, 1.0), 2.4, 16.0)
	var b := StaticBody3D.new()
	add_child(b)
	Build.collider_cyl(b, 3.6, 3.0, _vp(l, 1.4))

# ================================================================== runaway prizes
func _build_prizes() -> void:
	var at := [Vector2(-108, 70), Vector2(-40, 84), Vector2(-52, 24), Vector2(36, 36), Vector2(88, 14), Vector2(-96, -30)]
	for i in 6:
		var n := Models.place(self, "fair/bear", _vp(at[i]), 0.0, 1.25, {"fur": [Color(0.98, 0.7, 0.35), Color(0.55, 0.8, 0.95), Color(0.95, 0.6, 0.75), Color(0.6, 0.85, 0.55), Color(0.75, 0.65, 0.95), Color(0.95, 0.9, 0.8)][i]})
		n.visible = false
		prizes.append({"node": n, "home": _vp(at[i]), "from": _vp(at[i]), "to": _vp(at[i]), "k": 1.0, "wait": 1.0, "time": 0.4})
	_marker("prize", _vp(at[0], 2.0))

func _prizes_out() -> bool:
	return Game.at_stage("runaway_prizes", 0)

func _run_prizes(delta: float) -> void:
	var on := _prizes_out()
	var here := player.global_position
	for i in 6:
		var p: Dictionary = prizes[i]
		var n: Node3D = p["node"]
		n.visible = on and not Game.flags.has("prize_%d" % i)
		if not n.visible:
			continue
		var gap := n.global_position.distance_to(here)
		if gap < 1.35:
			_catch_prize(i)
			continue
		if p["k"] >= 1.0:
			p["wait"] -= delta * (6.0 if gap < 9.0 else 1.0)
			if p["wait"] <= 0.0:
				var away := ((n.global_position - here) * Vector3(1, 0, 1)).normalized()
				var dir := away.rotated(Vector3.UP, randf_range(-0.9, 0.9)) if gap < 9.0 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
				if n.global_position.distance_to(p["home"]) > 16.0:
					dir = ((p["home"] - n.global_position) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
				var to := n.global_position + dir * (randf_range(2.0, 2.9) if gap < 9.0 else 1.0)
				p["from"] = n.global_position
				p["to"] = _sp(to.x, to.z)
				p["k"] = 0.0
				# They tire: every few hops there is a pause long enough to pounce
				p["hops"] = int(p.get("hops", 0)) + 1
				p["wait"] = 5.0 if p["hops"] % 4 == 0 else randf_range(0.2, 0.7)
				p["time"] = 0.34 if gap < 9.0 else 0.6
				n.rotation.y = atan2(dir.x, dir.z)
				Sfx.play_at("jax_jump_spring", n.global_position, -10.0, 1.8)
		else:
			p["k"] = minf(1.0, p["k"] + delta / p["time"])
			var k: float = p["k"]
			n.global_position = (p["from"] as Vector3).lerp(p["to"], k) + Vector3.UP * sin(k * PI) * 0.9
			n.rotation.x = lerpf(-0.4, 0.4, k) if k < 1.0 else 0.0

func _catch_prize(i: int) -> void:
	Game.flags["prize_%d" % i] = true
	FX.sparks(prizes[i]["node"].global_position + Vector3.UP * 0.6, Color(1.0, 0.8, 0.5), 18, 5.0)
	Sfx.play("pickup", 0.0, 1.3)
	Game.add_quest_counter("runaway_prizes")
	Game.save_game()

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _build_npcs() -> void:
	var g := Fairground.GATE
	npcs["rina"] = NPC.create(self, "rina", "Rina Vega", "Vega Courier Co.", _vp(g + Vector2(-5, 7)), 140.0,
		{"hero": true, "skin": Color(0.24, 0.52, 0.78), "fin": Color(0.14, 0.3, 0.6), "top": Color(0.93, 0.48, 0.16), "top2": Color(0.3, 0.26, 0.22),
			"pants": Color(0.3, 0.26, 0.22), "crest": "long", "lashes": true, "backpack": true, "pack": Color(0.55, 0.38, 0.22), "scale": 0.94}, _talk_rina)
	npcs["wren"] = NPC.create(self, "wren", "Wren", "Prize Winner (disputed)", _vp(g + Vector2(9, 4)), -60.0,
		_style(Color(0.85, 0.66, 0.52), Color(0.85, 0.45, 0.15), "short", Color(0.95, 0.5, 0.15), Color(0.3, 0.3, 0.35), Color(0.3, 0.3, 0.34), {"hat": "goggles", "backpack": true, "scale": 0.85}), _talk_wren)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Bounty Hunter", _vp(g + Vector2(-12, 0)), 90.0, _korr_style(), _talk_korr)
	npcs["korr"].visible = false
	for id in ["rina", "wren", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["rina"].marker_check = func():
		if Game.at_stage("roll_up", 0) or Game.at_stage("three_bulbs", 1): return "!"
		if Game.at_stage("roll_up", 2) or Game.at_stage("the_big_top", 2): return "?"
		return ""
	npcs["wren"].marker_check = func():
		if Game.at_stage("runaway_prizes", 1): return "?"
		if Game.is_quest_done("roll_up") and not Game.quests.has("runaway_prizes"): return "!"
		return ""
	npcs["korr"].marker_check = func():
		if npcs["korr"].visible and not Game.quests.has("the_juggler"): return "!"
		if Game.at_stage("the_juggler", 1): return "?"
		return ""
	var folk := [
		["Aunt Bettany", Color(0.62, 0.45, 0.34), Vector2(-14, 9), "I've thrown eleven thousand hoops at that bottle. The bottle is WIDER than the hoop, dear. I measured."],
		["Colm", Color(0.9, 0.74, 0.62), Vector2(1, 14), "The ticket says 'free entry'. It says 'exit: 400 credits' on the back. In grey. On grey."],
		["Pia", Color(0.4, 0.28, 0.22), Vector2(15, 3), "I like the horses. The horses are honest."],
		["Old Tam", Color(0.8, 0.62, 0.5), Vector2(-4, -20), "My gran used to say there was a fair at the end of the lanes, and that it was always ten past eight there. I said, Gran, that's daft. It's ten past eight, isn't it?"],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[3]
		var k := folk.find(f)
		var npc := NPC.create(self, nm.to_lower().replace(" ", "_"), nm, "Golden Ticket Holder", _vp(g + f[2]), randf() * 360.0,
			_style(f[1], [Color(0.75, 0.75, 0.78), Color(0.7, 0.4, 0.2), Color(0.12, 0.1, 0.1), Color(0.85, 0.85, 0.85)][k], ["bun", "short", "long", "short"][k], Fairground.TINTS[k], Fairground.TINTS[(k + 2) % 5], Color(0.3, 0.28, 0.36), {"scale": 0.98}), func():
				_talk([[nm, line]]))
		npc.wander = true

# ================================================================== enemies and pickups
func _spawn(kind: String, at: Vector3, range_ := 16.0, elite := false, title := "") -> Enemy:
	var e := Enemy.create(kind, at + Vector3.UP * 0.4, elite, title)
	e.aggro_range = range_
	add_child(e)
	return e

func _pins(c: Vector2, facing: float) -> void:
	# A rack of ten, or as near as the road allows
	for row in 3:
		for k in row + 1:
			var q := Vector2((k - row * 0.5) * 1.8, row * 1.6).rotated(facing)
			_spawn("skittle", _vp(c + q), 15.0)

func _build_enemies() -> void:
	_pins(Vector2(-46, 78), 0.6)
	_pins(Vector2(48, 44), 1.5)
	_pins(Vector2(-54, -4), 2.4)
	_pins(Vector2(64, -30), 0.2)
	for s in [["goose", Vector2(-60, 46)], ["goose", Vector2(-66, 40)], ["goose", Vector2(-24, 34)], ["jack", Vector2(-36, 14)], ["goose", Vector2(12, 58)], ["goose", Vector2(18, 54)], ["jack", Vector2(66, 48)], ["jack", Vector2(90, 34)],
			["goose", Vector2(92, 0)], ["goose", Vector2(86, -6)], ["jack", Vector2(74, -20)], ["goose", Vector2(-82, -22)], ["goose", Vector2(-88, -16)], ["jack", Vector2(-10, -44)], ["goose", Vector2(8, -58)], ["goose", Vector2(14, -62)], ["jack", Vector2(40, -68)],
			["jack", Vector2(-72, -76)], ["goose", Vector2(-78, -92)], ["goose", Vector2(-70, -98)], ["jack", Vector2(28, 116)], ["goose", Vector2(-6, 108)]]:
		_spawn(s[0], _vp(s[1]))
	if not Game.flags.has("juggler_dead"):
		var q := _spawn("jack", _vp(Fairground.CAMP), 20.0, true, "The Juggler")
		q.max_hp *= 3.0
		q.hp = q.max_hp
		q.scale = Vector3.ONE * 1.5
		q.defeated.connect(_on_juggler_down)
		markers["juggler"] = q
		for o in [["goose", Vector2(-6, 6)], ["goose", Vector2(6, 6)], ["skittle", Vector2(3, 9)], ["skittle", Vector2(-3, 9)], ["skittle", Vector2(0, 10)]]:
			_spawn(o[0], _vp(Fairground.CAMP + o[1]), 18.0)
	_spawn_wheel(Game.flags.has("wheel_done"))

func _spawn_wheel(retired: bool) -> void:
	wheel = FortuneWheel.new()
	var e := Fairground.entry_dir()
	wheel.arena_center = _vp(Fairground.BIGTOP)
	wheel.arena_radius = Fairground.ARENA_R
	wheel.facing = atan2(e.x, e.y)
	wheel.ring_rail = ring_rail
	add_child(wheel)
	if retired:
		wheel.rest_retired()
		return
	wheel.defeated.connect(_on_wheel_stopped)
	wheel.phase_changed.connect(_on_wheel_phase)
	wheel.call_reinforcements.connect(_on_wheel_reinforcements)
	markers["wheel"] = _marker("wheel_spot", wheel.hub_position())

func _build_pickups() -> void:
	var pads_at := {
		"pad_j_gate": _vp(Fairground.GATE + Vector2(-16, -9), 0.6), "pad_j_comet": _vp(Fairground.COMET + Vector2(-9, -6), 0.6),
		"pad_j_lawn": _vp(Fairground.LAWN + Vector2(6, 3), 0.6), "pad_j_top": _vp(Fairground.BIGTOP_ENTRY + Vector2(-4, 5), 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for s in [Vector2(-50, 98), Vector2(-62, 48), Vector2(-28, 62), Vector2(32, 52), Vector2(76, 42), Vector2(84, -12), Vector2(62, -52), Vector2(-10, -48), Vector2(30, -72), Vector2(-78, -24), Vector2(-76, -78), Vector2(4, 120)]:
		var health := int(absf(s.x + s.y)) % 3 != 1
		Pickup.place(self, _vp(s, 0.6), "health" if health else "bolts", 25 if health else 4)
	var e := Fairground.entry_dir()
	for k in 8:
		var a := atan2(e.y, e.x) + (k + 0.5) * TAU / 8.0
		Pickup.place(self, _vp(Fairground.BIGTOP, 0.6) + Vector3(cos(a), 0, sin(a)) * 30.0, "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)
	# Coins along the big rides
	for r in [comet_rail, get_node("HomeRun"), get_node("Slide")]:
		var s := 24.0
		while s < r.length - 10.0:
			Pickup.place(self, r.at(s) + Vector3.UP * 0.9, "credits", 3)
			s += 13.0

func _build_player() -> void:
	player = Player.new()
	var start := ship_root.global_position + Vector3(0, 0.5, -11.0)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_ju"):
		var cp: Array = Game.flags["checkpoint_ju"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Fairground.height_at(pos.x, pos.z) + 0.3)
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
	menus.shop_title = "THE PRIZE CABINET"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[_vp(Vector2(-80, -20)), 11.0, func(): _ambush(0, [["goose", Vector2(-6, 4)], ["goose", Vector2(6, 4)], ["goose", Vector2(0, -8)]])],
		[_vp(Vector2(-10, -50)), 11.0, func(): _ambush(1, [["skittle", Vector2(8, -5)], ["skittle", Vector2(9, -3)], ["skittle", Vector2(10, -1)], ["skittle", Vector2(9, 1)], ["jack", Vector2(-7, 7)]])],
		[_vp(Fairground.BIGTOP_ENTRY), 13.0, func(): _ambush(2, [["jack", Vector2(7, -6)], ["jack", Vector2(-6, -6)], ["goose", Vector2(5, 7)], ["goose", Vector2(-4, 8)]])],
		[_vp(Fairground.BIGTOP), 26.0, _on_enter_arena],
	]

func _ambush(i: int, crew: Array) -> void:
	if _ambushes.has(i) or not Game.flags.has("rail_boots") or Game.flags.has("jubilee_free"):
		return
	_ambushes[i] = true
	var c: Vector3 = triggers[i][0]
	for k in crew:
		var e := _spawn(k[0], _vp(Vector2(c.x, c.z) + k[1]), 40.0)
		e.active = true
		FX.ring(e.global_position, Color(1.0, 0.6, 0.7), 2.5, 0.4)
	Sfx.play("arena_horn", -8.0, 1.4)

# ================================================================== map hooks
func map_info() -> Dictionary:
	return {"title": "JUBILEE  -  THE FUNFAIR MOON", "half": Fairground.HALF, "places": [["Main Gate", Fairground.GATE], ["The Comet", Fairground.COMET], ["Dead-Eye Ducks", Fairground.GALLERY], ["Helter-Skelter", Fairground.HELTER],
		["The Big Top", Fairground.BIGTOP], ["The Juggler's Pitch", Fairground.CAMP], ["The Lost Lawn", Fairground.LAWN]]}

func map_color(x: float, z: float) -> Color:
	return Fairground.ground_color(x, z, Fairground.height_at(x, z), Fairground.path_distance(Vector2(x, z)))

# ================================================================== state
func _bulb_count() -> int:
	var n := 0
	for id in RIDES:
		if Game.flags.has("bulb_" + id):
			n += 1
	return n

func _restore_state() -> void:
	for id in RIDES:
		if Game.flags.has("bulb_" + id):
			bulbs[id]["node"].visible = false
	if Game.flags.has("top_open"):
		_set_gate(true, false)
	if _bulb_count() >= 1:
		_korr_arrives(false)
	if Game.at_stage("the_big_top", 1) and Game.flags.has("wheel_done"):
		Game.advance_quest("the_big_top")
	player.equip("disc" if Game.weapons.has("disc") else "blaster")

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_ju"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 0.4
		_update_dynamic_markers()
		_check_triggers()
		_check_area()
	_save_t += delta
	if _save_t > 2.0:
		_save_t = 0.0
		if player.is_on_floor() and not player.is_grinding() and not player.dead and not _fight and player.global_position.y < 24.0:
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open() or _end_panel != null:
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching
	var spin := Models.part(carousel, "spin")
	spin.rotation.y += delta * 0.35
	for k in 8:
		(spin.get_node("Horse%d" % k) as Node3D).position.y = 1.5 + sin(_t * 1.6 + k * PI) * 0.35
	for id in RIDES:
		bulbs[id]["node"].rotation.y += delta
	for c in _cars:
		var rail: GrindRail = comet_rail
		c[1] = fposmod(c[1] + delta * 11.0, rail.length)
		var car: Node3D = c[0]
		var s: float = c[1]
		car.visible = s > 12.0 and s < rail.length - 8.0 and (not player.is_grinding() or player.rail != rail)
		car.global_position = rail.at(s)
		var d := rail.along(s)
		car.look_at(car.global_position - d, Vector3.UP)
	wheel.turn_gently(delta)

func _physics_process(delta: float) -> void:
	if _launching or player == null:
		return
	_t += delta
	_run_cups(delta)
	_run_ducks(delta)
	_run_prizes(delta)
	_pad_cd -= delta
	for p in _pads:
		if _pad_cd <= 0.0 and Game.flags.has("rail_boots") and player.is_on_floor() and player.global_position.distance_to(p[0]) < 1.7:
			_pad_cd = 1.0
			player.launch_to(p[1], p[2])
	# Riding the practice rail to its end is the test
	if Game.at_stage("roll_up", 1):
		if player.rail != null and player.rail.name == "Practice":
			_practised += delta
		elif _practised > 1.6 and player.is_on_floor():
			Game.advance_quest("roll_up")
			Game.say("Pip", "You did it! You were only screaming for some of it!")
			_practised = 0.0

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
	for r in [["gate", Fairground.GATE, 24.0], ["comet", Fairground.COMET, 16.0], ["gallery", Fairground.GALLERY, 20.0], ["helter", Fairground.HELTER, 18.0], ["top", Fairground.BIGTOP, Fairground.ARENA_R + 2.0], ["camp", Fairground.CAMP, 16.0], ["lawn", Fairground.LAWN, 16.0]]:
		if f.distance_to(r[1]) < r[2]:
			return r[0]
	return "lawns"

func _check_area() -> void:
	var p := player.global_position
	var id := _region(p)
	if not _seen.has(id) and player.is_on_floor():
		_seen[id] = true
		if id in ["gate", "comet", "gallery", "helter"] and not _fight and p.y < 10.0:
			_set_checkpoint(p + Vector3.UP * 0.3, player._facing)
	if id != _area:
		_area = id
		var names := {"gate": "THE MAIN GATE\nJubilee", "comet": "THE COMET", "gallery": "DEAD-EYE DUCKS", "helter": "HELTER-SKELTER", "top": "THE BIG TOP", "camp": "THE JUGGLER'S PITCH", "lawn": "THE LOST LAWN"}
		if not _fight and names.has(id) and not player.is_grinding():
			hud.show_area(names[id])

func _update_dynamic_markers() -> void:
	if Game.at_stage("three_bulbs", 0):
		var q: Dictionary = Game.quests["three_bulbs"]
		while q["counter"] < _bulb_count() and Game.at_stage("three_bulbs", 0):
			Game.add_quest_counter("three_bulbs")
	var best := 1e9
	if not markers.has("bulb"):
		_marker("bulb", bulbs["comet"]["at"])
	for id in RIDES:
		if Game.flags.has("bulb_" + id):
			continue
		var start: Vector3 = markers[id].global_position
		var goal: Vector3 = bulbs[id]["at"] + Vector3.UP * 2.4
		var close: bool = player.global_position.y > start.y + 8.0 or (id == "gallery" and Game.flags.has("gallery_won"))
		var d := player.global_position.distance_to(start)
		if d < best:
			best = d
			markers["bulb"].global_position = goal if close and Vector2(player.global_position.x - goal.x, player.global_position.z - goal.z).length() < 60.0 else start
	best = 1e9
	for i in 6:
		if not Game.flags.has("prize_%d" % i):
			var d := player.global_position.distance_to(prizes[i]["node"].global_position)
			if d < best:
				best = d
				markers["prize"].global_position = prizes[i]["node"].global_position + Vector3.UP * 1.8
	if wheel and is_instance_valid(wheel) and markers.has("wheel"):
		markers["wheel"].global_position = wheel.hub_position()

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["jubilee_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 13\nROLL UP, ROLL UP")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("JUBILEE\nThe Funfair Moon")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Jax. JAX. It's a fair. It's a WHOLE MOON of fair."],
		["Jax", "Builder stone under the paint. They made all this... and then went somewhere else?"],
		["Pip", "The gate says: 'For when the work is done.' That's rather lovely."],
		["Dandy Fairweather", "(from every loudspeaker at once) Good evening good evening GOOD evening! It's ten past eight, it's always ten past eight, and you, sir, have the look of a winner!"],
		["Jax", "I've got a golden ticket and a sister who came here with one on Tuesday. Where is she?"],
		["Dandy Fairweather", "Winning! Any minute now! Everybody here is winning any minute now!"],
	], func():
		Game.quest_updated.emit("roll_up")
		Game.notify.emit("Find Rina at the Main Gate.", Color(1.0, 0.8, 0.55))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	for w in [["Farthing", "farthing", "farthing"], ["Vesper", "vesper", "vesper"], ["Haven Falls (Verdance)", "haven", "haven"], ["Mossgate (Verdance)", "jungle", "verdance"], ["Seren", "seren", "seren"], ["Meridian", "meridian", "meridian"], ["Kaldra", "kaldra", "kaldra"], ["Oriel", "oriel", "oriel"], ["Embrys", "embrys", "embrys"], ["Solenne", "solenne", "solenne"], ["Tessaly", "tessaly", "tessaly"], ["Port Halcyon", "halcyon", "halcyon"]]:
		var scene: String = w[1]
		var loc: String = w[2]
		opts.append(["Fly to %s." % w[0], func(): _travel(scene, loc)])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "One more go on the horses, and THEN we can go." if Game.flags.has("jubilee_free") else "Leaving already? I haven't had any popcorn. I can't eat popcorn. It's the principle."],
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
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % scene)

# ================================================================== Rina
func _talk_rina() -> void:
	if Game.at_stage("roll_up", 0):
		_talk([
			["Rina", "Jax! You got my letter? One of them, anyway."],
			["Jax", "Eleven of them. All at once. I'm... I should have..."],
			["Rina", "You came. Hug later. Listen: that robot has sent golden tickets to half the galaxy. It's free to come in, it costs four hundred to leave, and every game is rigged so nobody ever wins it."],
			["Rina", "The rides aren't even his! The Builders made them. Three golden bulbs run the whole fair, and he's turned them into prizes that can't be won."],
			["Jax", "So we win them."],
			["Rina", "So we CHEAT. Look what I found in the staff hut. (she holds up a pair of soles with little wheels on) Rail Boots. The Builders wore them to grease the coaster. They'll stick to any rail there is."],
			["Pip", "She found those in a cupboard marked DO NOT."],
			["Rina", "Jump on a rail and they grab it. Jump again to hop what's in the way. There's a practice rail right by the gate. Try not to scream, it frightens the horses."],
		], func():
			Game.flags["rail_boots"] = true
			Sfx.sting("item")
			Game.notify.emit("RAIL BOOTS: jump onto any glowing rail to ride it", Color(1.0, 0.8, 0.4))
			Game.advance_quest("roll_up")
			Game.save_game())
	elif Game.at_stage("roll_up", 1):
		_talk([["Rina", "The practice rail's just over there, with the big sign. Jump ON it, ride it to the end. Space to hop the barrier, Q if you want to get off."]])
	elif Game.at_stage("roll_up", 2):
		_talk([
			["Rina", "You hardly fell off at all! Right. Three bulbs, three rides."],
			["Rina", "The Comet's south of here: ride the track all the way up to the Crown. The Helter-Skelter's in the middle; the slide goes down, so you'll have to go UP. And Dead-Eye Ducks is over in the east. He cheats at that one worst of all."],
			["Rina", "On the coaster, hold left or right when you jump and you'll leap to the rail beside it. Don't look down. I looked down."],
		], func():
			Game.advance_quest("roll_up")
			Game.save_game())
	elif Game.at_stage("three_bulbs", 1):
		_talk([
			["Rina", "Three! All three! Look at them. They're WARM. They've been going for eleven thousand years and they're still warm."],
			["Dandy Fairweather", "(from a loudspeaker, with a smile you can hear) Oh, well PLAYED! Such spirit! Such light fingers! Do bring those to the Big Top, and I'll let you spin for the lot. One spin! Winner takes the moon!"],
			["Pip", "It's a trap."],
			["Jax", "It's a rigged trap."],
			["Rina", "Those bulbs fit the gate. He can't keep you out. Go and take him to pieces, little brother."],
		], func():
			Game.advance_quest("three_bulbs")
			Game.save_game())
	elif Game.at_stage("the_big_top", 2):
		_final_talk()
	elif Game.is_quest_done("the_big_top"):
		_talk([
			["Rina", ["I went on the Comet nine times. NINE. I'm going to be sick and then I'm going again.", "We should put a depot here. For the business. Purely for the business.", "Dad would've loved this. He'd have complained about the prices, and he'd have loved it."].pick_random()],
			_choice([["Have a look at the prize cabinet (shop).", func(): menus.open("shop")], ["See you on the horses.", func(): pass]]),
		])
	else:
		_talk([
			["Rina", "%d bulb%s to go. I'm keeping an eye on the exits." % [3 - _bulb_count(), "" if _bulb_count() == 2 else "s"]],
			_choice([["Anything useful in the prize cabinet? (shop)", func(): menus.open("shop")], ["Back to it.", func(): pass]]),
		])

func _take_bulb(id: String) -> void:
	Game.flags["bulb_" + id] = true
	bulbs[id]["node"].visible = false
	FX.flash(bulbs[id]["at"] + Vector3.UP * 1.6, Color(1.0, 0.85, 0.5), 3.0, 0.4)
	Sfx.sting("item")
	Game.notify.emit("Golden bulb %d of 3" % _bulb_count(), Color(1.0, 0.85, 0.4))
	if Game.at_stage("three_bulbs", 0):
		Game.add_quest_counter("three_bulbs")
	Game.say("Pip", {"comet": "That pink rail goes all the way back to the gate. I'm not saying it's faster than walking. I'm saying WHEE.", "gallery": "Yours, fair and square. Well. Yours.", "helter": "The slide! We get to do the SLIDE! Jump on, it goes right to the bottom!"}[id])
	if _bulb_count() == 1:
		_korr_arrives(true)
	Game.save_game()

# ================================================================== the Big Top
func _open_gate() -> void:
	Game.flags["top_open"] = true
	_set_gate(true, true)
	Game.advance_quest("the_big_top")
	Sfx.play("arena_horn", 0.0)
	Game.save_game()

func _set_gate(open_: bool, animate: bool) -> void:
	gate_body.collision_layer = 0 if open_ else 1
	for k in 3:
		(gate_body.get_node("Socket%d/Bulb" % k) as Node3D).visible = Game.flags.has("top_open")
	for b in gate_bars:
		var y := -4.2 if open_ else 4.0
		if animate:
			b.create_tween().tween_property(b, "position:y", y, 1.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			b.position.y = y

func _on_enter_arena() -> void:
	if dialogue.active or _fight or not Game.at_stage("the_big_top", 1) or wheel == null or wheel._dead:
		return
	if Game.flags.has("wheel_met"):
		_start_fight()
		return
	Game.flags["wheel_met"] = true
	_fight = true
	_set_gate(false, true)
	_talk([
		["Dandy Fairweather", "(from the very top of an enormous wheel) Ladies and gentlemen, boys and girls, assorted machinery! Our FINAL contestant!"],
		["Jax", "Four hundred credits to leave. There are children out there, Dandy."],
		["Dandy Fairweather", "And don't they look HAPPY? Nobody was using it! A whole moon of lights, standing idle! I merely added... commerce."],
		["Pip", "One of those cabins says JACKPOT. What happens on a jackpot?"],
		["Dandy Fairweather", "Oh, the doors open and the whole wheel's yours! It's never come up. Funny, that. (there is the distinct sound of a foot on a brake)"],
		["Pip", "He's got a brake! Jax, look, there's a rail right round the ring, and bells beside it. If we rattle enough of those, that brake's going to jam."],
		["Dandy Fairweather", "ROUND and ROUND she goes!"],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_gate(false, true)
	var e := Fairground.entry_dir()
	_set_checkpoint(_vp(Fairground.BIGTOP, 0.4) + Vector3(e.x, 0, e.y) * 29.0, atan2(-e.x, -e.y))
	hud.show_area("THE WHEEL OF FORTUNE")
	Sfx.set_music("wheel")
	if not wheel.active:
		wheel.activate()
	Game.notify.emit("Ride the ring rail past the bells to jam the brake. On a JACKPOT, shoot the hub.", Color(1.0, 0.8, 0.5))

func _on_wheel_phase(phase: int) -> void:
	Game.say("Dandy Fairweather", "All right! ALL RIGHT! Double or nothing!" if phase == 2 else "You can't WIN! That's the whole POINT! Nobody ever, ever wins!")

func _on_wheel_reinforcements() -> void:
	var c := _vp(Fairground.BIGTOP)
	var kinds := ["skittle", "skittle", "skittle", "skittle", "goose"] if wheel.phase == 2 else ["goose", "goose", "skittle", "skittle", "skittle", "skittle", "skittle"]
	for k in kinds.size():
		var a := randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * 20.0
		var en := _spawn(kinds[k], p, 80.0)
		en.active = true
		_reinforcements.append(en)
		FX.ring(p + Vector3.UP * 0.1, Color(1.0, 0.6, 0.7), 3.0, 0.4)

func _clear_reinforcements() -> void:
	for e in _reinforcements:
		if is_instance_valid(e):
			e.queue_free()
	_reinforcements.clear()

func _on_wheel_stopped() -> void:
	_fight = false
	markers.erase("wheel")
	Game.flags["wheel_done"] = true
	Game.flags["jubilee_free"] = true
	_clear_reinforcements()
	_set_gate(true, true)
	Sfx.set_music("home")
	player.leave_rail()
	Game.advance_quest("the_big_top")
	_talk([
		["Dandy Fairweather", "(sitting in the sawdust with his hat on sideways) It landed on it. It actually landed on it."],
		["Jax", "Everybody goes home. Free. And the rides stay on."],
		["Dandy Fairweather", "I was a ticket machine, you know. Orbital car park, level nine. Forty years of 'Please take a ticket'. Nobody ever once said thank you. I only wanted people to be pleased to see me."],
		["Pip", "They were pleased! Right up until the bit where you robbed them!"],
		["Dandy Fairweather", "...What if I did just the first bit?"],
		["Jax", "Then I'd say you were running a funfair."],
	], func():
		Game.save_game())

func _final_talk() -> void:
	_talk([
		["Rina", "The gate's open. They're all just... standing there. Nobody's leaving. It's free now, and nobody wants to leave."],
		["Pip", "Aunt Bettany got a hoop over the bottle. She's been crying for ten minutes. Happy crying. I checked."],
		["Rina", "I read the plaque. 'For when the work is done.' They built every road there is, and then they built this, and had one day off."],
		["Jax", "One day. Then they went and turned into a garden."],
		["Rina", "Jax. When did you last have one day off?"],
		["Jax", "...There's a parcel due on..."],
		["Rina", "It's ten past eight. It's always ten past eight. It can wait. (she takes his arm) Come on. You're going on the horses, and I'm going to take a picture, and you're going to answer the next letter I write."],
		["Jax", "Every one. Promise."],
	], func():
		Game.advance_quest("the_big_top")
		Game.flags["jubilee_done"] = true
		Game.save_game()
		_fireworks()
		_show_end_panel())

func _fireworks() -> void:
	Sfx.play("crowd_cheer", 0.0)
	for k in 22:
		get_tree().create_timer(0.35 * k, false).timeout.connect(func():
			var at := _vp(Fairground.GATE) + Vector3(randf_range(-60, 60), randf_range(26, 46), randf_range(-70, 10))
			var c: Color = Fairground.TINTS[randi() % 5].lightened(0.3)
			FX.explosion(at, 5.0, c)
			for j in 3:
				FX.sparks(at, Fairground.TINTS[randi() % 5].lightened(0.4), 26, 17.0))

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
		["EPISODE 13 COMPLETE", 38, Color(0.55, 0.9, 1.0)],
		["ROLL UP, ROLL UP", 22, Color(1.0, 0.7, 0.35)],
		["The rides are free again, the lights are back on, and nobody has to win anything.", 18, Color(0.85, 0.9, 0.95)],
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
	stay.text = "Keep exploring Jubilee (and every world you've visited)"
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
	Game.notify.emit("The fair is open. The Kestrel can take you anywhere you've been.", Color(0.55, 0.9, 1.0))

# ================================================================== side jobs
func _talk_wren() -> void:
	if not Game.is_quest_done("roll_up"):
		_talk([["Wren", "Rina's looking for you! She's by the horses. She's got something in a bag and she won't tell me what."]])
	elif not Game.quests.has("runaway_prizes"):
		_talk([
			["Wren", "I won! I actually won! I threw a ball and all six bears fell off the shelf, and then they... ran away."],
			["Pip", "The PRIZES ran away?"],
			["Wren", "He put legs in them! So he never has to give one to anybody! They're out on the lawns, hopping about. They get tired if you chase them. Then you can grab them."],
			_choice([["Six bears. How hard can it be?", func():
				Game.start_quest("runaway_prizes")
				Game.save_game()], ["Maybe later.", func(): pass]]),
		])
	elif Game.at_stage("runaway_prizes", 0):
		var n := 0
		for i in 6:
			if Game.flags.has("prize_%d" % i):
				n += 1
		_talk([["Wren", "%d out of six! Chase them till they puff, then POUNCE." % n]])
	elif Game.at_stage("runaway_prizes", 1):
		_talk([
			["Wren", "All six! Look, if you hold them they stop wriggling. I think they were only frightened."],
			["Wren", "I'm keeping the blue one, and the rest are for the little ones at the gate. And this is for you. I had it for emergencies, but you've got more emergencies than me."],
		], func():
			Game.advance_quest("runaway_prizes")
			Game.flags["jubilee_bear"] = true
			Game.save_game())
	else:
		_talk([["Wren", ["The blue one's called Gale. He likes heights.", "Can you ride ANY rail? Even a banister?"].pick_random()]])

func _korr_arrives(animate: bool) -> void:
	npcs["korr"].visible = true
	if animate:
		Game.say("Silas Korr", "(over comms) Vega. I'm at your gate. I have been given a balloon. We will not discuss it.")

func _talk_korr() -> void:
	if not npcs["korr"].visible:
		return
	if not Game.quests.has("the_juggler"):
		_talk([
			["Silas Korr", "There's a machine up in the north-west that calls itself the Juggler. Lobs live fireworks at people and calls it an act."],
			["Pip", "Is that a balloon?"],
			["Silas Korr", "It is evidence."],
			_choice([["I'll close the show.", func():
				Game.start_quest("the_juggler")
				if Game.flags.has("juggler_dead"):
					Game.advance_quest("the_juggler")
				Game.save_game()], ["Not now.", func(): pass]]),
		])
	elif Game.at_stage("the_juggler", 0):
		_talk([["Silas Korr", "North-west, past the lawn with the horses. It ducks in its box between volleys. Be patient."]])
	elif Game.at_stage("the_juggler", 1):
		_talk([
			["Silas Korr", "Quiet up there now. Good work. Here's your fee."],
			["Jax", "You still have the balloon."],
			["Silas Korr", "I have grown accustomed to the balloon."],
		], func():
			Game.advance_quest("the_juggler")
			Game.save_game())
	else:
		_talk([["Silas Korr", "I went on the coaster. I did not make a sound. I would like that on record."]])

func _on_juggler_down(_e: Enemy) -> void:
	Game.flags["juggler_dead"] = true
	markers.erase("juggler")
	if Game.at_stage("the_juggler", 0):
		Game.advance_quest("the_juggler")
		Game.say("Pip", "And that's the end of the act! Korr will want to know.")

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
	player.leave_rail()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.set_music("jubilee")
	if gallery["on"]:
		_end_gallery(false)
	if _fight and wheel:
		_fight = false
		markers.erase("wheel")
		for b in wheel._bells:
			b["node"].queue_free()
		for b in wheel._balls:
			b["node"].queue_free()
		wheel.queue_free()
		_clear_reinforcements()
		_spawn_wheel(false)
		_set_gate(true, false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Best of three.", "Ow. The house always wins. Not today.", "Again! Again! ...That's what you say at fairs, right?"].pick_random())
