class_name SpaceFlight
extends Node3D
## Flying the Tuppence between worlds: open space in every direction, dogfights, capital ships, rock fields and nebulae.
## The mouse (or left stick) moves an aiming point and the ship turns to follow it; W and S work the throttle, A and D slide,
## Shift burns, Space rolls out of trouble. Left mouse fires the cannons, holding right mouse locks missiles.
## What happens on each run is data in Sectors. Losing the ship puts you back at the start of the current stage.

const BOUNDS := 1900.0
const CRUISE := 76.0
const BURN := 188.0
const SLOW := 26.0
const CONE := 0.9                 # how far the eye may run ahead of the nose
const SHOT_SPEED := 620.0
const SHIP_SCALE := 0.62
const MAX_SHOTS := 260
const CELL := 90.0
const LETTERS := 5

var leg := "verdance"
var data: Dictionary
var state := "intro"           # intro, fly, dead, jump, lane, arrive, end
var clock := 0.0
var toughness := 1.0
var threat := 1.0
var tint := "krell"

var ship: Node3D
var rig: Node3D                # the Tuppence model, which banks and rolls inside the ship
var cam: Camera3D
var hud: SpaceHud
var vel := Vector3.ZERO
var look := Basis()            # which way the pilot is looking: the ship swings round to follow
var stick := Vector2.ZERO      # steering by stick or keys, as a rate
var fx: SpaceFx
var speed := CRUISE
var throttle := 0.5
var boost := 100.0
var shield := 100.0
var hull := 100.0
var missiles := 4
var burning := false

var foes: Array[SpaceFoe] = []
var hulks: Array[SpaceHulk] = []
var rock_pos := PackedVector3Array()
var rock_r := PackedFloat32Array()
var rock_hp := PackedFloat32Array()
var goal: Node3D               # what the marker points at
var locks_on: Array = []       # what the missiles have locked
var lock_target: Variant = null
var lock_t := 0.0
var stage_i := -1
var stage: Dictionary = {}
var downed := 0
var resets := 0
var run_time := 0.0
var hit_flash := 0.0
var crosshair_hit := 0.0
var freighter: SpaceHulk
var things: Array = []         # beacons, recorders, locks: {node, at, done, t, hp}

var _turn := Vector3.ZERO      # how fast the ship is coming round, in radians a second
var _eye := Basis()
var _back := 16.0
var _focus := 0.0             # how far he has gone into taking aim
var _drift_t := 0.0
var _surge := 0.0              # a shove from behind, dying away
var _was_burning := false
var _bank := 0.0
var _pitch_lean := 0.0
var _slide := Vector3.ZERO
var _roll_t := 0.0
var _roll_dir := 1.0
var _roll_cd := 0.0
var _scrape_cd := 0.0
var _safe_t := 0.0
var _gun_cd := 0.0
var _gun_side := 1.0
var _missile_cd := 0.0
var _since_hit := 10.0
var _trauma := 0.0
var _t := 0.0
var _speech: Array = []
var _speech_t := 0.0
var _wave_i := 0
var _wave_t := 0.0
var _call_t := 0.0
var _calls := 0
var _storm_t := 4.0
var _cells := {}
var _rock_mm: Array[MultiMesh] = []
var giants: Array = []         # {kind, at, reach, ways, node}
var post: Array = []           # lost letters: {node, at, got}
var _rock_of: Array = []       # rock index -> [which multimesh, instance]
var _mines: Array = []
var shots: Array = []          # [pos, vel, life, team, damage, heavy]
var _rockets: Array = []       # {node, vel, team, target, life}
var _flames: Array[MeshInstance3D] = []
var _dome: MeshInstance3D
var _env: Environment
var _sun: DirectionalLight3D
var _sun_dir := Vector3.UP
var _world_from: Node3D
var _world_to: Node3D
var _spire: Node3D
var _tube: MeshInstance3D
var _jump_from := Transform3D.IDENTITY
var _noise: NoiseTexture2D
var _checkpoint := Transform3D.IDENTITY
var _ally: SpaceHulk
var _prize: SpaceHulk          # the ship the current stage is about
var _station: Node3D
var _parcels: MultiMeshInstance3D
var _traffic: Array = []
var _paused: CanvasLayer
var _boom_cd := 0.0
var _hull_speech := false
var _post_said := false
var whales: Array = []         # {node, mat, size, lag, beat, song}
var _whales_said := false
var _song_t := 6.0

func _ready() -> void:
	Game.in_menu = false
	get_tree().paused = false
	leg = Game.flags.get("flight_leg", "verdance")
	data = Sectors.run(leg)
	var from: String = data.get("from", leg)
	var tier: int = maxi(0, Game.WORLD_ORDER.find(from))
	toughness = 1.0 + 0.05 * tier + [-0.15, 0.0, 0.3][Game.difficulty]
	threat = (1.0 + 0.07 * tier) * [0.5, 1.0, 1.55][Game.difficulty]
	tint = "board" if from in ["kaldra", "meridian", "seren", "haven"] else ("syndicate" if from in ["vesper", "jubilee"] else "krell")
	missiles = max_missiles()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_sky(from)
	fx = SpaceFx.make(self, _noise, _sun_dir)
	_build_ship()
	_build_giants()
	_build_rocks()
	_build_places()
	_build_post()
	_build_whales()
	hud = SpaceHud.new()
	hud.space = self
	add_child(hud)
	Sfx.start_ambience("space")
	Sfx.carry(5.0)
	tree_exiting.connect(Sfx.carry.bind(1.0))
	hud.title("%s" % data["name"])
	_checkpoint = ship.global_transform
	_t = 0.0

# ------------------------------------------------------------------ upgrades
func gun_damage() -> float:
	return 12.0 * (1.0 + 0.25 * Game.upgrades.get("ship_guns", 0))

func max_shield() -> float:
	return 100.0 + 35.0 * Game.upgrades.get("ship_shield", 0)

func max_missiles() -> int:
	return 4 + 2 * int(Game.upgrades.get("ship_missiles", 0))

func livery(kind: String) -> Dictionary:
	if kind in ["freighter", "sentinel"]:
		return {}
	if kind == "verdict":
		return {"hull_main": Color(0.25, 0.27, 0.32), "paint_body": Color(0.92, 0.7, 0.2), "hull": Color(0.24, 0.26, 0.3)}
	if tint == "board":
		return {"hull_main": Color(0.93, 0.74, 0.22), "hull_dark": Color(0.16, 0.17, 0.22)}
	if tint == "syndicate":
		return {"hull_main": Color(0.66, 0.12, 0.14), "hull_dark": Color(0.15, 0.13, 0.17)}
	return {"hull_main": Color(0.78, 0.36, 0.2), "hull_dark": Color(0.2, 0.2, 0.25)}

# ------------------------------------------------------------------ building
func _build_sky(from: String) -> void:
	var s: Array = data["sky"]
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.011
	f.fractal_octaves = 5
	_noise = NoiseTexture2D.new()
	_noise.width = 512
	_noise.height = 512
	_noise.seamless = true
	_noise.noise = f
	_sun_dir = Vector3(0.45, 0.34, -0.55).normalized() if hash(leg) % 2 == 0 else Vector3(-0.55, 0.3, -0.35).normalized()
	var sd := _sun_dir
	_dome = MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 9000.0
	dm.height = 18000.0
	dm.radial_segments = 48
	dm.rings = 24
	_dome.mesh = dm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/space_sky.gdshader")
	m.render_priority = -120
	m.set_shader_parameter("noise", _noise)
	m.set_shader_parameter("void_color", s[0])
	m.set_shader_parameter("neb_a", s[1])
	m.set_shader_parameter("neb_b", s[2])
	m.set_shader_parameter("density", s[3])
	m.set_shader_parameter("sun_color", s[4])
	m.set_shader_parameter("sun_dir", sd)
	_dome.material_override = m
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.extra_cull_margin = 16000.0
	add_child(_dome)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = s[0]
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = (s[1] as Color).lerp(s[2], 0.35).lerp(Color(0.6, 0.65, 0.8), 0.5)
	_env.ambient_light_energy = 0.62
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_white = 5.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.8
	_env.glow_bloom = 0.06
	_env.glow_hdr_threshold = 1.0
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.06
	_env.adjustment_saturation = 1.12
	if data.has("haze"):
		_env.fog_enabled = true
		_env.fog_light_color = data["haze"][0]
		_env.fog_density = data["haze"][1]
		_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.light_color = s[4]
	_sun.light_energy = 1.7
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 260.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(_sun)
	_sun.look_at_from_position(sd * 100.0, Vector3.ZERO, Vector3.UP)
	# A cool rim light from the nebula side, so that ships never go flat black
	var rim := DirectionalLight3D.new()
	rim.light_color = (s[1] as Color).lightened(0.35)
	rim.light_energy = 0.55
	add_child(rim)
	rim.look_at_from_position(-sd * 100.0 + Vector3(0, 40, 0), Vector3.ZERO, Vector3.UP)
	_world_from = _planet(from, 2300.0, sd)
	_world_from.position = Vector3(300, -2560, 1700)
	_world_to = _planet(data["to"], 1500.0, sd)
	_world_to.visible = false

func _planet(id: String, r: float, sd: Vector3) -> Node3D:
	var w: Dictionary = Sectors.planet(id)
	var root := Node3D.new()
	add_child(root)
	var ball := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = r
	bm.height = r * 2.0
	bm.radial_segments = 128
	bm.rings = 64
	ball.mesh = bm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/world.gdshader")
	for k in ["sea", "low", "high", "air", "level", "cover", "caps", "gas", "cloud"]:
		if w.has(k):
			m.set_shader_parameter(k, w[k])
	m.set_shader_parameter("night_glow", w.get("night", 0.6))
	m.set_shader_parameter("seedling", float(absi(hash(id)) % 97))
	m.set_shader_parameter("sun_dir", sd)
	ball.material_override = m
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ball)
	var air := MeshInstance3D.new()
	var am := SphereMesh.new()
	am.radius = r * 1.035
	am.height = r * 2.07
	am.radial_segments = 128
	am.rings = 64
	air.mesh = am
	var a := ShaderMaterial.new()
	a.shader = preload("res://shaders/air.gdshader")
	a.set_shader_parameter("air", w["air"])
	a.set_shader_parameter("sun_dir", sd)
	air.material_override = a
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(air)
	return root

func _build_ship() -> void:
	ship = Node3D.new()
	add_child(ship)
	rig = Node3D.new()
	ship.add_child(rig)
	var model := Structures.ship(rig, Vector3(0, -3.4 * SHIP_SCALE, 0), 180.0)
	model.scale = Vector3.ONE * SHIP_SCALE
	Structures.ship_landed(model, false)
	var body: Node = model.get_meta("body")
	body.get_node("Smoke").queue_free()
	(body as StaticBody3D).collision_layer = 0
	for side in [-1, 1]:
		for k in 2:
			# A cone with its wide end at the nozzle, drawn by its own shader (UV.y runs from nozzle to tip)
			var cone := CylinderMesh.new()
			cone.top_radius = (0.66 if k == 0 else 0.36) * SHIP_SCALE
			cone.bottom_radius = 0.02
			cone.height = 1.0
			cone.radial_segments = 24
			cone.rings = 6
			cone.cap_top = false
			cone.cap_bottom = false
			var fm := ShaderMaterial.new()
			fm.shader = preload("res://shaders/flame.gdshader")
			fm.set_shader_parameter("color", Color(0.25, 0.65, 1.0) if k == 0 else Color(0.7, 0.92, 1.0))
			fm.set_shader_parameter("power", 1.7 if k == 0 else 3.2)
			var f := Build.mesh(rig, cone, fm, Vector3(2.7 * SHIP_SCALE * side, -0.6 * SHIP_SCALE, 5.6 * SHIP_SCALE), Vector3(-90, 0, 0), false)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_flames.append(f)
	for side in [-1, 1]:
		Build.light(rig, Vector3(2.7 * SHIP_SCALE * side, -0.6 * SHIP_SCALE, 7.6 * SHIP_SCALE), Color(0.4, 0.8, 1.0), 0.9, 7.0)
	_paint_door()
	cam = Camera3D.new()
	cam.far = 20000.0
	cam.near = 0.3
	cam.fov = 68.0
	add_child(cam)
	cam.current = true
	ship.position = Vector3(0, -240, 330)
	ship.look_at(Vector3(0, 20, -200), Vector3.UP)
	look = ship.global_basis.orthonormalized()
	_eye = look
	vel = -ship.global_basis.z * CRUISE

## The back of the ship is what the player looks at all day: a post van's door, with her price on it.
func _paint_door() -> void:
	var door := Node3D.new()
	rig.add_child(door)
	door.position = Vector3(0, 0.02, 5.02 * SHIP_SCALE)
	var red := Surf.make("paint", Color(0.78, 0.12, 0.1), 0.38, 0.1)
	var cream := Build.mat(Color(0.96, 0.92, 0.82), 0.5)
	Build.box(door, Vector3(1.66, 1.3, 0.05), red)
	for k in [-1, 1]:
		Build.box(door, Vector3(1.66, 0.05, 0.07), cream, Vector3(0, 0.6 * k, 0))
		Build.box(door, Vector3(0.05, 1.25, 0.07), cream, Vector3(0.8 * k, 0, 0))
		Build.box(door, Vector3(0.2, 0.09, 0.1), Build.glow(Color(1.0, 0.2, 0.12), 3.0), Vector3(0.62 * k, -0.76, 0))
	for r in [0.46, 0.37]:
		var ring := Build.torus(door, r - 0.04, r, cream, Vector3(0, 0.07, 0.03))
		ring.rotation_degrees.x = 90.0
	for l in [["2d", 110, Vector3(0, 0.08, 0.045)], ["VEGA COURIER CO.", 26, Vector3(0, -0.46, 0.045)]]:
		var t := Build.label(door, l[0], l[2], Color(0.96, 0.92, 0.82), l[1], false)
		t.font = UI.title_font
		t.outline_size = 0
		t.pixel_size = 0.0042
		t.shaded = true

## What this run's rock is made of: everything from the great ones to the boulders.
func _rock_material(tumble := 0.0) -> ShaderMaterial:
	var s: Array = data["sky"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/asteroid.gdshader")
	m.set_shader_parameter("surface", Surf.texture("basalt" if data["rocks"][2] == "b" else "rock_dark"))
	m.set_shader_parameter("noise", _noise)
	m.set_shader_parameter("tint", stone())
	m.set_shader_parameter("dust", stone().lerp((s[2] as Color).lightened(0.3), 0.28).lightened(0.16))
	m.set_shader_parameter("rim", (s[1] as Color).lightened(0.25))
	m.set_shader_parameter("spin", tumble)
	m.set_shader_parameter("rough", 0.6 if data["rocks"][2] == "ice" else 0.95)
	if data.has("veins"):
		m.set_shader_parameter("glow", data["veins"][0])
		m.set_shader_parameter("glow_power", data["veins"][1])
	return m

## Places that must stay open: where the ship starts, the way station, the big ships, the road of the freighter, and the lane home.
func _open_ground() -> Array:
	var out := [[Vector3(0, -240, 330), Vector3(0, -80, -40), 90.0], [Vector3(0, 90, -1500), Vector3(0, 90, -1800), 150.0]]
	for k in ["station", "hulk", "hulk2"]:
		if data.has(k):
			var at: Vector3 = data[k] if data[k] is Vector3 else data[k][1]
			out.append([at, at, 190.0 if k == "station" else 270.0])
	for s in data["stages"]:
		if s["do"] == "escort":
			out.append([s["from"], s["to"], 110.0])
	if data.has("parcels"):
		for k in 12:
			var at := _river(k / 11.0)
			out.append([at, at, 90.0])
	return out

## The great rocks: arches, hollow moons, tunnels. Each is built from balls (see GiantShapes), and those are what everything steers by.
func _build_giants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("giants" + leg)
	var kinds: Array = data.get("giants", ["tunnel", "arch", "hollow", "split", "crag", "spindle", "arch"])
	var open := _open_ground()
	var mat := _rock_material()
	for i in kinds.size():
		var id: String = kinds[i]
		var balls: Array = GiantShapes.BALLS[id]
		var s := rng.randf_range(0.9, 1.3)
		var reach := 0.0
		for k in range(0, balls.size(), 4):
			reach = maxf(reach, Vector3(balls[k], balls[k + 1], balls[k + 2]).length() + float(balls[k + 3]))
		reach *= s
		for t in 80:
			# The first is always near the way in, so that there is something to fly at from the first moment
			var at := Vector3(rng.randf_range(170, 330) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-60, 90), rng.randf_range(-420, -240)) if i == 0 \
				else Vector3(rng.randf_range(-820, 820), rng.randf_range(-240, 270), rng.randf_range(-1500, 120))
			var ok := true
			for o in open:
				if Geometry3D.get_closest_point_to_segment(at, o[0], o[1]).distance_to(at) < reach * 0.9 + float(o[2]):
					ok = false
			for g in giants:
				if at.distance_to(g["at"]) < reach + float(g["reach"]) + 50.0:
					ok = false
			if not ok:
				continue
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
			if id in ["crag", "spindle"]:
				b = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
			var x := Transform3D(b.scaled(Vector3.ONE * s), at)
			var model: Node3D = (load("res://assets/models/space/giant_%s.glb" % id) as PackedScene).instantiate()
			var mi := (model if model is MeshInstance3D else model.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
			mi.material_override = mat
			add_child(model)
			model.global_transform = x
			for k in range(0, balls.size(), 4):
				_solid(x * Vector3(balls[k], balls[k + 1], balls[k + 2]), float(balls[k + 3]) * s)
			var ways := []
			for w in GiantShapes.WAYS[id]:
				var line := PackedVector3Array()
				for p in w:
					line.append(x * (p as Vector3))
				ways.append(line)
			giants.append({"kind": id, "at": at, "reach": reach, "ways": ways, "node": model})
			break

## Whether a place is in the way through one of the great rocks.
func _in_a_way(p: Vector3, room: float) -> bool:
	for g in giants:
		if p.distance_to(g["at"]) < float(g["reach"]) + 60.0:
			for w in g["ways"]:
				for k in (w as PackedVector3Array).size() - 1:
					if Geometry3D.get_closest_point_to_segment(p, w[k], w[k + 1]).distance_to(p) < room:
						return true
	return false

func _build_rocks() -> void:
	var r: Array = data["rocks"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(leg)
	var ids := {"a": ["asteroid_a", "asteroid_b"], "b": ["asteroid_b", "asteroid_a"], "ice": ["asteroid_ice", "asteroid_a"]}[r[2]] as Array
	var lists := [[], []]
	var spread: Vector3 = r[1]
	# Rocks gather in clumps, with clear lanes between them
	var clumps := []
	for k in 14:
		clumps.append(Vector3(rng.randfn() * spread.x * 0.5, rng.randfn() * spread.y * 0.55, -spread.z * 0.55 + rng.randfn() * spread.z * 0.55))
	for i in int(r[0]):
		var c: Vector3 = clumps[rng.randi() % clumps.size()]
		var p := c + Vector3(rng.randfn(), rng.randfn() * 0.6, rng.randfn()) * 150.0
		var big := pow(rng.randf(), 3.2)
		var rad := lerpf(3.0, float(r[3]), big)
		if p.distance_to(Vector3(0, -240, 330)) < 200.0 or p.distance_to(Vector3(0, -40, -60)) < 110.0 or p.distance_to(Vector3(0, 90, -1720)) < 150.0:
			continue
		if data.has("hulk") and p.distance_to(data["hulk"][1]) < 260.0 or data.has("hulk2") and p.distance_to(data["hulk2"][1]) < 230.0 or data.has("station") and p.distance_to(data["station"]) < 130.0:
			continue
		if rock_near(p, rad * 0.6) >= 0 or _in_a_way(p, rad + 26.0):
			continue
		var which := 0 if rng.randf() < 0.66 else 1
		lists[which].append([p, rad, Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)])
	for w in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var model: PackedScene = load("res://assets/models/space/%s.glb" % ids[w])
		var inst := model.instantiate()
		var src := (inst if inst is MeshInstance3D else inst.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
		mm.mesh = src.mesh.duplicate()
		for s in mm.mesh.get_surface_count():
			var bm := src.mesh.surface_get_material(s) as BaseMaterial3D
			var ice: bool = bm != null and bm.resource_name.begins_with("ice")
			mm.mesh.surface_set_material(s, Surf.glow(Color(0.5, 0.8, 1.0), 0.9) if ice else _rock_material(0.12))
		inst.free()
		mm.instance_count = lists[w].size()
		for i in lists[w].size():
			var e: Array = lists[w][i]
			mm.set_instance_transform(i, Transform3D((e[2] as Basis).scaled(Vector3.ONE * float(e[1])), e[0]))
			_rock_of.append([w, i])
			var id := rock_pos.size()
			rock_pos.append(e[0])
			rock_r.append(e[1])
			rock_hp.append(26.0 if e[1] < 8.0 else 1e9)
			_index_rock(id)
		_rock_mm.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
		add_child(mi)
	for k in int(data.get("wrecks", 0)):
		var at := Vector3(rng.randfn() * 380.0, rng.randfn() * 130.0, -760.0 + rng.randfn() * 430.0)
		if at.length() < 140.0:
			continue
		var s := rng.randf_range(1.2, 3.6)
		var n := Models.place(self, ["space/wreck_stern", "space/wreck_ribs", "space/wreck_ribs", "space/freighter",
			"krell_frigate"][rng.randi() % 5], at, 0.0, s if k % 5 != 4 else 1.4,
			{"hull": Color(0.3, 0.27, 0.27), "glow": Color(0.05, 0.05, 0.06), "hull_white": Color(0.4, 0.37, 0.36),
			"hull_orange": Color(0.4, 0.26, 0.18)}, {"dress": 0.0})
		n.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
		_solid(at, 7.0 * s)
	for k in int(data.get("mines", 0)):
		var at := Vector3(rng.randfn() * 330.0, rng.randfn() * 130.0, -620.0 + rng.randfn() * 380.0)
		if at.length() < 160.0:
			continue
		_mines.append(Models.place(self, "space/mine", at, 0.0, 2.6, {}, {"dress": 0.0}))
	for k in int(data.get("ruins", 0)):
		var a := k * TAU / float(data["ruins"])
		var at := Vector3(cos(a) * 420.0, rng.randf_range(-90, 120), -720.0 + sin(a) * 420.0)
		var n := Models.place(self, "space/spire", at, 0.0, rng.randf_range(0.9, 1.5), {"glow_cool": Color(0.1, 0.14, 0.18)}, {"dress": 0.0})
		n.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.8, 0.8))
		_solid(at, 20.0)
	if data.has("parcels"):
		_build_parcels()
	# Other people's ships, going about their business
	for k in int(data.get("traffic", 0)):
		var a := rng.randf() * TAU
		var at := Vector3(cos(a) * 520.0, rng.randf_range(60, 260) * (1.0 if k % 2 == 0 else -1.0), -600.0 + sin(a) * 620.0)
		var n := Node3D.new()
		add_child(n)
		n.global_position = at
		var way := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(14.0, 26.0)
		n.look_at(at + way, Vector3.UP)
		Models.place(n, "space/freighter", Vector3.ZERO, 180.0, rng.randf_range(0.7, 1.7),
			{"hull_orange": [Color(0.2, 0.5, 0.75), Color(0.95, 0.5, 0.15), Color(0.3, 0.6, 0.4)][k % 3]}, {"dress": 0.0})
		_traffic.append([n, way])

## Something big and lifeless: treated like a rock for steering and bumping into.
func _solid(at: Vector3, r: float) -> void:
	_rock_of.append([])
	rock_pos.append(at)
	rock_r.append(r)
	rock_hp.append(1e9)
	_index_rock(rock_pos.size() - 1)

func _cell(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))

func _index_rock(i: int) -> void:
	var r := rock_r[i]
	var a := _cell(rock_pos[i] - Vector3.ONE * r)
	var b := _cell(rock_pos[i] + Vector3.ONE * r)
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for z in range(a.z, b.z + 1):
				var k := Vector3i(x, y, z)
				if not _cells.has(k):
					_cells[k] = PackedInt32Array()
				var l: PackedInt32Array = _cells[k]
				l.append(i)
				_cells[k] = l

## The rock within margin of p, or -1.
func rock_near(p: Vector3, margin := 0.0) -> int:
	var c := _cell(p)
	var reach := 1 if margin > 0.0 else 0
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for z in range(-reach, reach + 1):
				var l: Variant = _cells.get(c + Vector3i(x, y, z))
				if l == null:
					continue
				for i in (l as PackedInt32Array):
					if rock_hp[i] > 0.0 and rock_pos[i].distance_to(p) < rock_r[i] + margin:
						return i
	return -1

func _build_parcels() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(5.0, 3.8, 4.2)
	mm.mesh = bm
	mm.instance_count = 520
	for i in 520:
		mm.set_instance_color(i, Color(0.78, 0.57, 0.35).lerp([Color(0.88, 0.25, 0.2), Color(0.2, 0.4, 0.7), Color(0.98, 0.9, 0.7)][i % 3],
			fmod(i * 0.37, 0.8)))
	_parcels = MultiMeshInstance3D.new()
	_parcels.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	_parcels.material_override = m
	_parcels.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	add_child(_parcels)

func _build_places() -> void:
	if data.has("station"):
		_station = Models.place(self, "space/station", data["station"], 20.0, 1.9, {}, {"dress": 0.0})
		_solid((data["station"] as Vector3), 24.0)
	for k in ["hulk", "hulk2"]:
		if data.has(k):
			var h := SpaceHulk.make(self, data[k][0], data[k][1], data[k][2])
			h.title = {"frigate": "KRELL FRIGATE", "carrier": "THE LEDGER"}[data[k][0]]
			h.rotation.y = 1.15 if k == "hulk" else -0.9
			hulks.append(h)
	if data.has("ally"):
		_ally = SpaceHulk.make(self, "verdict", Vector3(-210, 90, 40), 2.6)
		_ally.title = "THE VERDICT"
		hulks.append(_ally)
	_spire = Models.place(self, "space/spire", Vector3(0, 90, -1720), 0.0, 2.4, {"glow_cool": Color(0.25, 0.35, 0.45)}, {"dress": 0.0})
	_spire.visible = not data.has("patrol")
	goal = Node3D.new()
	add_child(goal)

## Letters that never arrived, drifting in the awkward places: inside hollow rocks, under arches, off the tips of spires.
func _build_post() -> void:
	if data.has("patrol"):
		return
	var spots: Array[Vector3] = []
	for g in giants:
		for w in g["ways"]:
			spots.append((w as PackedVector3Array)[(w as PackedVector3Array).size() / 2])
	for g in giants:
		if (g["ways"] as Array).is_empty():
			var up: Vector3 = (g["node"] as Node3D).global_basis.y.normalized()
			for d in [1.12, -1.12]:
				spots.append((g["at"] as Vector3) + up * float(g["reach"]) * d)
	var kept: Array[Vector3] = []
	for p in spots:
		if kept.size() < LETTERS and rock_near(p, 10.0) < 0 and kept.all(func(q): return p.distance_to(q) > 60.0):
			kept.append(p)
	for p in kept:
		var n := Node3D.new()
		add_child(n)
		n.global_position = p
		Models.place(n, "post/parcel", Vector3.ZERO, 0.0, 9.0, {}, {"dress": 0.0})
		Build.light(n, Vector3.UP * 3.0, Color(1.0, 0.82, 0.4), 4.0, 46.0)
		post.append({"node": n, "at": p, "got": false})

## A family of star whales on its way round, high over the rocks: a mother, an aunt, and a small one who cannot keep still.
func _build_whales() -> void:
	if not data.get("whales", false):
		return
	for e in [[1.0, 0.0, 0.0, 0.0], [0.78, 0.13, 74.0, -26.0], [0.36, 0.045, -58.0, 18.0]]:
		var n: Node3D = (load("res://assets/models/space/star_whale.glb") as PackedScene).instantiate()
		add_child(n)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/starwhale.gdshader")
		mat.set_shader_parameter("noise", _noise)
		mat.set_shader_parameter("back", (data["sky"][1] as Color).lerp(Color(0.08, 0.1, 0.28), 0.65).darkened(0.35))
		for mi in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			m.extra_cull_margin = 14.0
			for i in m.mesh.get_surface_count():
				if m.mesh.surface_get_material(i).resource_name.begins_with("whale_skin"):
					m.set_surface_override_material(i, mat)
		whales.append({"node": n, "mat": mat, "size": e[0], "lag": e[1], "side": e[2], "up": e[3], "beat": randf() * TAU, "song": 0.0})
	_swim(0.0)

func _whale_road(k: float) -> Vector3:
	return Vector3(cos(k) * 640.0, 330.0 + sin(k * 2.0) * 46.0, -640.0 + sin(k) * 620.0)

func _swim(delta: float) -> void:
	for w in whales:
		var small: bool = w["size"] < 0.5
		var k := 1.1 + clock * 0.021 - float(w["lag"])
		var at := _whale_road(k)
		var ahead := _whale_road(k + 0.03)
		var way := (ahead - at).normalized()
		var side := way.cross(Vector3.UP).normalized()
		at += side * float(w["side"]) + Vector3.UP * float(w["up"])
		if small:
			at += side * sin(clock * 0.31) * 40.0 + Vector3.UP * sin(clock * 0.43) * 30.0 + way * sin(clock * 0.27) * 34.0
			way = (way + side * cos(clock * 0.31) * 0.4 + Vector3.UP * cos(clock * 0.43) * 0.35).normalized()
		var n: Node3D = w["node"]
		n.global_transform = Transform3D(Basis.looking_at(way, (Vector3.UP + side * sin(clock * 0.2 + float(w["lag"]) * 9.0) * 0.22).normalized()).scaled(
			Vector3.ONE * float(w["size"]) * 1.25), at)
		w["beat"] = float(w["beat"]) + delta * (0.9 if not small else 2.3)
		w["song"] = maxf(0.0, float(w["song"]) - delta / 7.0)
		(w["mat"] as ShaderMaterial).set_shader_parameter("beat", w["beat"])
		(w["mat"] as ShaderMaterial).set_shader_parameter("song", smoothstep(0.0, 0.3, float(w["song"])))

func _run_whales(delta: float) -> void:
	if whales.is_empty():
		return
	_song_t -= delta
	if _song_t <= 0.0:
		_song_t = randf_range(9.0, 15.0)
		var w: Dictionary = whales.pick_random()
		w["song"] = 1.0
		var far := (w["node"] as Node3D).global_position.distance_to(ship_pos())
		Sfx.play("whale_song", lerpf(-3.0, -17.0, clampf(far / 1200.0, 0.0, 1.0)), 1.3 - float(w["size"]) * 0.35)
	var near := (whales[0]["node"] as Node3D).global_position.distance_to(ship_pos())
	if near < 460.0 and not _whales_said and _speech.is_empty():
		_whales_said = true
		say("Pip", ["Jax. JAX. Look UP. Star whales! A whole family! They go round and round the long lanes, singing. Nobody knows what about.",
			"Star whales again! There's a little one! I'm not crying. It's condensation."][1 if Game.flags.has("star_whales") else 0])
		Game.flags["star_whales"] = true
	# Nobody gets hurt on a whale: she shoulders the ship gently aside
	for w in whales:
		var n: Node3D = w["node"]
		var l := n.global_transform.affine_inverse() * ship_pos()
		if absf(l.z) < 46.0 and Vector2(l.x, l.y).length() < 21.0:
			var out := (n.global_basis * Vector3(l.x, l.y, 0.0)).normalized()
			vel += out * 260.0 * delta
			ship.global_position += out * 30.0 * delta

func letters_found() -> int:
	return post.filter(func(p): return p["got"]).size()

func _run_post(delta: float) -> void:
	for p in post:
		if p["got"]:
			continue
		var n: Node3D = p["node"]
		n.rotate_y(delta * 1.1)
		n.global_position = (p["at"] as Vector3) + Vector3.UP * sin(clock * 1.7 + float((p["at"] as Vector3).x)) * 1.4
		var d := n.global_position.distance_to(ship_pos())
		if d < 520.0 and int(clock * 30.0) % 5 == 0:
			fx.puff(n.global_position + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 5.0, Vector3.UP * 4.0, 0.8, 1.6, Color(1.0, 0.85, 0.45, 0.9))
		if d < 240.0 and not _post_said and _speech.is_empty():
			_post_said = true
			say("Pip", "Hang on, that gold light. That's POST, Jax! Somebody's lost post! Fly through it!")
		if d < 19.0:
			p["got"] = true
			n.visible = false
			var k := letters_found()
			fx.ring(n.global_position, forward(), 0.5, 40.0, Color(1.0, 0.85, 0.4, 0.9))
			fx.puff(n.global_position, Vector3.ZERO, 0.4, 30.0, Color(1.0, 0.85, 0.45, 0.8))
			Sfx.play("pick_item", 0.0)
			Game.add_credits(30)
			hud.alert("LOST POST  %d / %d" % [k, post.size()])
			if k == post.size():
				Game.add_credits(150)
				say("Pip", "That's every last one! We'll have them through the right doors by teatime.")

# ------------------------------------------------------------------ helpers others use
func ship_pos() -> Vector3:
	return ship.global_position

func forward() -> Vector3:
	return -ship.global_basis.z

## A place far ahead under the crosshair, and the way there from the ship.
func aim_point() -> Vector3:
	return cam.global_position - look.z * 460.0

func aim_dir() -> Vector3:
	return (aim_point() - ship_pos()).normalized()

func bank() -> float:
	return _bank

## The colour of this run's rock.
func stone() -> Color:
	return data.get("stone", {"a": Color(0.5, 0.45, 0.42), "b": Color(0.42, 0.37, 0.37), "ice": Color(0.62, 0.7, 0.8)}[data["rocks"][2]])

func shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)

func flash(amount: float) -> void:
	hud.white = maxf(hud.white, amount)

func say(speaker: String, text: String) -> void:
	_speech.append([speaker, text])

func foe_shot(f: SpaceFoe, dir: Vector3, dmg: float, spd: float, heavy := false) -> void:
	var spread := 0.0 if heavy else 0.012
	shot_from(f.global_position + dir * f.size(), (dir + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * spread).normalized(), dmg, spd, heavy)

func shot_from(at: Vector3, dir: Vector3, dmg: float, spd: float, heavy := false) -> void:
	if shots.size() >= MAX_SHOTS:
		return
	shots.append([at, dir * spd, 5.0, 1, dmg, heavy])
	if at.distance_to(ship_pos()) < 420.0:
		Sfx.play_at("wpn_plasma_spit" if heavy else "en_trooper_shot", at, 4.0, 0.7 if heavy else 1.2)

func foe_missile(f: SpaceFoe) -> void:
	_launch(f.global_position - f.global_basis.y * 2.0, -f.global_basis.y * 20.0 + f.forward() * 60.0, 1, null)
	if hud:
		hud.warn = 1.5

## The Syndicate's trick: a fork of lightning, with a moment's warning.
func arc_strike(f: SpaceFoe, dmg: float) -> void:
	Sfx.play_at("electric_loop", f.global_position, 2.0, 1.6)
	hud.warn = 0.6
	var id := f.get_instance_id()
	get_tree().create_timer(0.55, false).timeout.connect(func():
		var foe := instance_from_id(id) as SpaceFoe
		if foe == null or foe.dead or state != "fly":
			return
		var a := foe.global_position
		var b := ship_pos()
		if a.distance_to(b) > 260.0:
			return
		for k in 12:
			fx.puff(a.lerp(b, k / 11.0) + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 3.0, Vector3.ZERO, 0.22, 4.0, Color(0.6, 0.85, 1.0, 1.0))
		Sfx.play_at("wpn_arc", b, 2.0)
		hurt(dmg, a))

## The thief throws something overboard to get away: post, and a mine or two.
func shed(f: SpaceFoe) -> void:
	var lines: Array = stage.get("taunts", [])
	if f.phase - 2 < lines.size() and f.phase >= 2:
		say(f.title.capitalize(), lines[f.phase - 2])
	fx.spill(f.global_position, 30, f.vel)
	fx.boom(f.global_position, 0.8, f.vel)

func drop_mine(at: Vector3) -> void:
	var m := Models.place(self, "space/mine", at, 0.0, 2.2, {}, {"dress": 0.0})
	_mines.append(m)
	fx.puff(at, Vector3.ZERO, 0.3, 10.0, Color(1.0, 0.5, 0.3, 0.8))
	var id := m.get_instance_id()
	get_tree().create_timer(9.0, false).timeout.connect(func():
		var left := instance_from_id(id) as Node3D
		if left and _mines.has(left):
			_pop_mine(left))

func ace_phase(f: SpaceFoe) -> void:
	var lines: Array = stage.get("taunts", [])
	if f.phase - 2 < lines.size() and f.phase >= 2:
		say(f.title.capitalize(), lines[f.phase - 2])
	for k in 3:
		_mines.append(Models.place(self, "space/mine", f.global_position + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 16.0, 0.0,
			2.6, {}, {"dress": 0.0}))
	fx.boom(f.global_position, 0.8)

func foe_down(f: SpaceFoe) -> void:
	downed += 1
	foes.erase(f)
	fx.boom(f.global_position, 1.5 if f.kind == "wasp" else 2.4, f.vel)
	hud.kill = 1.0
	fx.spill(f.global_position, int(f.cfg["credits"]), f.vel)
	Game.enemies_defeated += 1
	if lock_target is SpaceFoe and f == lock_target:
		lock_target = null
	if f.kind in ["ace", "runner"]:
		for l in stage.get("taunts", []).slice(2):
			say(f.title.capitalize(), l)
	elif downed == 1:
		say("Jax", "Got one!")
	f.queue_free()

func part_down(h: SpaceHulk, p: SpaceHulk.Part) -> void:
	Game.add_credits(20)
	hud.kill = 1.0
	if p.kind == "node":
		var n := h.nodes_left()
		say("Pip", "Shield's down! Get round to the stern and hit the reactor!" if n == 0 else "Node down! %d to go!" % n)
		if n == 0:
			Sfx.play_at("boss_shield_up", h.global_position, 6.0, 0.6)

func hulk_down(h: SpaceHulk) -> void:
	downed += 1
	Game.add_credits(200 if h.kind == "frigate" else 600)
	say("Pip", "Reactor's going! Get clear, get clear, get CLEAR!")
	# Nobody stays to fight for a ship that is coming apart
	for f in foes:
		fx.puff(f.global_position, f.vel * 2.0, 0.6, 26.0, Color(0.7, 0.85, 1.0, 0.9))
		f.queue_free()
	foes.clear()

# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	clock += delta
	_t += delta
	match state:
		"intro": _intro(delta)
		"fly": _fly(delta)
		"dead": _dead(delta)
		"jump": _jump(delta)
		"lane": _lane(delta)
		"arrive": _arrive(delta)
	_world_step(delta)
	_camera(delta)
	fx.step(delta)
	_talk(delta)

func _talk(delta: float) -> void:
	_speech_t -= delta
	if _speech_t <= 0.0:
		if _speech.is_empty():
			hud.speech("", "")
			return
		var s: Array = _speech.pop_front()
		_speech_t = clampf(1.6 + String(s[1]).length() * 0.045, 2.2, 7.0)
		if _speech.size() > 3:
			_speech_t *= 0.7
		hud.speech(s[0], s[1])
		Sfx.play("pip_chirp" if s[0] == "Pip" else "computer_beeps", -14.0)

func _intro(delta: float) -> void:
	# Up out of the air, with the world falling away behind
	ship.global_position += -ship.global_basis.z * 95.0 * delta
	vel = -ship.global_basis.z * 95.0
	speed = 95.0
	_flame(1.0)
	if _t > 4.4:
		state = "fly"
		_next_stage()

func _next_stage() -> void:
	stage_i += 1
	if stage_i >= data["stages"].size():
		_finish()
		return
	_begin(data["stages"][stage_i])

func _begin(s: Dictionary) -> void:
	stage = s
	_wave_i = 0
	_wave_t = 0.0
	_call_t = 14.0
	_calls = 0
	_checkpoint = ship.global_transform
	for l in s.get("say", []):
		say(l[0], l[1])
	Sfx.set_music("battle" if s["do"] in ["wave", "escort", "strike", "ace", "chase"] else "explore")
	match s["do"]:
		"reach":
			goal.global_position = s["at"]
		"wave":
			_spawn_wave(s["foes"] if s["foes"] is Dictionary else s["foes"][0])
			hud.alert("INCOMING")
		"escort":
			freighter = SpaceHulk.make(self, "freighter", s["from"], 1.5)
			freighter.title = "DEAR DORIS"
			freighter.look_at(s["to"], Vector3.UP)
			freighter.vel = (s["to"] - s["from"]).normalized() * 19.0
			freighter.max_hp = 520.0
			freighter.hp = 520.0
			hulks.append(freighter)
		"collect", "locks":
			_place_things(s)
		"strike":
			_prize = _target_hulk()
			_prize.armed = true
			hud.alert(_target_hulk().title)
		"ace":
			var f := SpaceFoe.make(self, "ace", ship_pos() + forward() * 520.0 + Vector3.UP * 60.0)
			f.title = s["name"]
			f.max_hp = float(s["hp"]) * toughness
			f.hp = f.max_hp
			foes.append(f)
			hud.alert(s["name"])
		"chase":
			var f := SpaceFoe.make(self, "runner", ship_pos() + forward() * 220.0)
			f.title = s["name"]
			f.max_hp = float(s["hp"]) * toughness
			f.hp = f.max_hp
			f.track = _course()
			foes.append(f)
			hud.alert(s["name"])
		"gate":
			for g in _spire.find_children("*", "MeshInstance3D", true, false) + ([_spire] if _spire is MeshInstance3D else []):
				for i in (g as MeshInstance3D).mesh.get_surface_count():
					var src := (g as MeshInstance3D).mesh.surface_get_material(i)
					if src and src.resource_name.begins_with("glow"):
						(g as MeshInstance3D).set_surface_override_material(i, Surf.glow(Color(0.45, 0.9, 1.0), 4.0))
			goal.global_position = _spire.global_position + Vector3(0, 10, 0)
			Sfx.play("power_up", 0.0, 0.7)

## A round trip for something in a hurry: through every great rock that has a way through it, one after another.
func _course() -> PackedVector3Array:
	var left := []
	for g in giants:
		if not (g["ways"] as Array).is_empty():
			left.append((g["ways"] as Array)[0])
	var at := ship_pos() + forward() * 220.0
	var line := Curve3D.new()
	line.bake_interval = 6.0
	var marks: Array[Vector3] = [at]
	while not left.is_empty():
		var best := 0
		var turned := false
		var bd := 1e9
		for i in left.size():
			var w: PackedVector3Array = left[i]
			for back in [false, true]:
				var d: float = marks[-1].distance_to(w[-1] if back else w[0])
				if d < bd:
					bd = d
					best = i
					turned = back
		var way: PackedVector3Array = (left[best] as PackedVector3Array).duplicate()
		left.remove_at(best)
		if turned:
			way.reverse()
		for p in way:
			marks.append(p)
	marks.append(at)
	for i in marks.size():
		var a := marks[maxi(i - 1, 0)]
		var b := marks[mini(i + 1, marks.size() - 1)]
		var lean := (b - a).normalized() * minf(marks[i].distance_to(a), marks[i].distance_to(b)) * 0.32
		line.add_point(marks[i], -lean, lean)
	var pts := line.get_baked_points()
	# Out in the open it gives everything solid a wide berth
	for turn in 3:
		for i in pts.size():
			var r := rock_near(pts[i], 15.0)
			if r >= 0:
				pts[i] += (pts[i] - rock_pos[r]).normalized() * (rock_r[r] + 16.0 - pts[i].distance_to(rock_pos[r]))
		for i in range(1, pts.size() - 1):
			pts[i] = pts[i] * 0.5 + (pts[i - 1] + pts[i + 1]) * 0.25
	return pts

func _target_hulk() -> SpaceHulk:
	for h in hulks:
		if h.kind in ["frigate", "carrier"] and not h.broken:
			return h
	return null

func _spawn_wave(kinds: Dictionary, around := Vector3.INF, prey: Node3D = null) -> void:
	var c := ship_pos() if around == Vector3.INF else around
	var off := 470.0
	if prey != null:
		# They want the freighter, but they come in where the fight is: close to it, and on his side of it
		c = around.lerp(ship_pos(), 0.35) if around.distance_to(ship_pos()) < 700.0 else around
		off = 300.0
	var dir := (forward() + Vector3(randf_range(-0.5, 0.5), randf_range(-0.15, 0.35), randf_range(-0.3, 0.3))).normalized()
	# Come in from open space, not out of the side of a big ship
	for i in 14:
		var mid := c + dir * (off + 50.0)
		var ok := mid.distance_to(Vector3(0, 0, -600)) < BOUNDS * 0.8
		if rock_near(mid, 40.0) >= 0 or rock_near(c + dir * off * 0.62, 40.0) >= 0:
			ok = false
		for h in hulks:
			if h.kind != "freighter" and Geometry3D.get_closest_point_to_segment(h.global_position, ship_pos(),
					mid).distance_to(h.global_position) < h.reach + 150.0:
				ok = false
		if ok:
			break
		dir = Vector3(randfn(0, 1), randfn(0, 0.3), randfn(0, 1)).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var k := 0
	for kind in kinds:
		for i in int(kinds[kind]):
			var f := SpaceFoe.make(self, kind, c + dir * (off + (k % 3) * 45.0) + side * ((k % 5) - 2) * 38.0 + Vector3.UP * ((k * 7) % 5 - 2) * 20.0)
			f.arrive(k * 0.09)
			if prey != null and i % 3 != 2:
				f.prey = prey
			foes.append(f)
			k += 1
	Sfx.play("raider_pass", -2.0, 0.8)

func _place_things(s: Dictionary) -> void:
	for t in things:
		if is_instance_valid(t["node"]):
			t["node"].queue_free()
	things.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(leg + str(stage_i))
	var n: int = s["n"]
	var wide: float = s.get("spread", 420.0)
	for i in n:
		var at := Vector3.ZERO
		for k in 40:
			var a := i * TAU / n + rng.randf_range(-0.3, 0.3)
			at = Vector3(cos(a) * wide * rng.randf_range(0.6, 1.0), rng.randf_range(-110, 130), -640.0 + sin(a) * wide * rng.randf_range(0.6, 1.0))
			if rock_near(at, 24.0) < 0:
				break
		var node := Node3D.new()
		add_child(node)
		node.global_position = at
		if s["do"] == "locks":
			Build.torus(node, 8.0, 9.2, Build.mat(Color(0.6, 0.55, 0.65), 0.7, 0.1, 0.0, "masonry"))
			var c := Build.cyl(node, 3.4, 11.0, Build.glow(Color(0.3, 0.4, 0.6), 1.4), Vector3.ZERO, Vector3.ZERO, 0.2, 6)
			c.name = "Crystal"
		else:
			Models.place(node, "space/pod", Vector3.ZERO, rng.randf() * 360.0, 3.0, {"glow_cool": Color(1.0, 0.6, 0.25)}, {"dress": 0.0})
			var l := Build.light(node, Vector3.UP * 4.0, Color(1.0, 0.65, 0.3), 5.0, 60.0)
			l.name = "Lamp"
		things.append({"node": node, "at": at, "done": false, "t": 0.0, "hp": 170.0 * toughness})
		for kind in s.get("guard", {}):
			for g in int(s["guard"][kind]):
				var f := SpaceFoe.make(self, kind, at + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 40.0)
				f.guard_at = at
				f.awake = false
				foes.append(f)

func _stage_done() -> void:
	Sfx.play("ui_confirm", 0.0)
	_next_stage()

## Checks the current stage and moves on when it is finished.
func _run_stage(delta: float) -> void:
	if stage.is_empty():
		return
	match stage["do"]:
		"talk":
			if _speech.is_empty() and _speech_t < 0.5:
				_stage_done()
		"reach":
			if ship_pos().distance_to(goal.global_position) < float(stage["r"]):
				_stage_done()
		"chase":
			if foes.is_empty():
				_stage_done()
		"wave", "ace":
			# Several groups: the next arrives when only one ship of the last is left
			if stage.get("foes") is Array and _wave_i < stage["foes"].size() - 1:
				if foes.size() <= 1:
					_wave_i += 1
					_spawn_wave(stage["foes"][_wave_i])
					hud.alert("ANOTHER WING")
			elif foes.is_empty():
				_stage_done()
		"escort":
			_run_escort(delta)
		"collect":
			_run_collect(delta)
		"locks":
			var left := 0
			for t in things:
				if not t["done"]:
					left += 1
			if left == 0:
				_stage_done()
			else:
				_aim_goal_at_things()
		"strike":
			var h := _target_hulk()
			if stage.has("call"):
				_call_t -= delta
				if _call_t <= 0.0 and foes.size() <= 1 and _calls < 3:
					_calls += 1
					_call_t = 38.0
					if _calls == 3:
						say("Pip", "That's the last of their fighters. Nothing left in the hangar!")
					_spawn_wave(stage["call"], h.global_position if h else Vector3.INF)
			if _prize == null or not is_instance_valid(_prize) or _prize.broken:
				_prize = null
				_stage_done()
			elif h:
				goal.global_position = _best_part(h)
		"gate":
			goal.global_position = _spire.global_position + Vector3(0, 10, 0)
			if ship_pos().distance_to(goal.global_position) < 190.0:
				_start_jump()

func _best_part(h: SpaceHulk) -> Vector3:
	var best := h.global_position
	var bd := 1e9
	for p in h.parts:
		if h.can_hurt(p) and p.kind != "turret":
			var d := h.part_pos(p).distance_to(ship_pos())
			if d < bd:
				bd = d
				best = h.part_pos(p)
	return best

func _aim_goal_at_things() -> void:
	var bd := 1e9
	for t in things:
		if not t["done"]:
			var d: float = (t["at"] as Vector3).distance_to(ship_pos())
			if d < bd:
				bd = d
				goal.global_position = t["at"]

func _run_escort(delta: float) -> void:
	if freighter == null or not is_instance_valid(freighter):
		return
	goal.global_position = freighter.global_position + Vector3.UP * 14.0
	_wave_t -= delta
	var waves: Array = stage["waves"]
	# Nobody jumps her until he is nearly there to do something about it
	if _wave_i == 0 and _wave_t > -18.0 and freighter.global_position.distance_to(ship_pos()) > 620.0:
		return
	if _wave_i < waves.size() and (_wave_t <= 0.0 and foes.size() <= 1):
		if _wave_i > 0:
			say("Doris", ["(over comms) There's more of them!", "(over comms) That's my LEFT ENGINE, you hooligans!"][_wave_i % 2])
		_spawn_wave(waves[_wave_i], freighter.global_position, freighter)
		_wave_i += 1
		_wave_t = 16.0
	if freighter.hp <= 0.0:
		fx.boom(freighter.global_position, 6.0)
		_lose("The Doris is lost. Try that again.")
		return
	if _wave_i >= waves.size() and foes.is_empty():
		freighter.vel = freighter.vel.normalized() * 70.0
		say("Doris", "(over comms) That's the last of them! I'm making for the spire. Come on, love, before the ice cream melts!")
		_stage_done()

func _run_collect(delta: float) -> void:
	_aim_goal_at_things()
	var left := 0
	for t in things:
		if t["done"]:
			continue
		left += 1
		var node: Node3D = t["node"]
		node.rotation.y += delta * 0.5
		(node.get_node("Lamp") as OmniLight3D).light_energy = 5.0 + sin(clock * 5.0) * 3.0
		if node.global_position.distance_to(ship_pos()) < 62.0:
			t["t"] += delta
			if int(clock * 24.0) % 2 == 0:
				fx.puff(node.global_position.lerp(ship_pos(), randf()), Vector3.ZERO, 0.25, 2.2, Color(0.4, 1.0, 0.85, 0.8))
			if t["t"] > 0.9:
				t["done"] = true
				left -= 1
				Sfx.play("pick_item", 0.0)
				node.create_tween().tween_property(node, "scale", Vector3.ONE * 0.05, 0.35)
				hud.alert("%s %d / %d" % [String(stage["what"]).to_upper(), things.size() - left, things.size()])
				for f in foes:
					if f.guard_at.distance_to(t["at"]) < 1.0:
						f.awake = true
	if left == 0:
		for f in foes:
			f.awake = true
		_stage_done()

# ------------------------------------------------------------------ flying
func _input(event: InputEvent) -> void:
	if _paused != null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and state == "fly":
		var k := 0.0023 * Game.mouse_sensitivity * (0.65 if Input.is_action_pressed("aim") else 1.0)
		_swing(-event.relative.x * k, -event.relative.y * k * (-1.0 if Game.invert_y else 1.0))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and state != "end":
		_toggle_pause()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and _paused == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Turns the pilot's eye. It may run ahead of the nose, but only so far: a ship is not a head.
func _swing(yaw: float, pitch: float) -> void:
	look = look.rotated(look.y.normalized(), yaw)
	look = look.rotated(look.x.normalized(), pitch).orthonormalized()
	var over := forward().angle_to(-look.z) - CONE
	if over > 0.0:
		var axis := (-look.z).cross(forward())
		if axis.length() > 0.001:
			look = look.rotated(axis.normalized(), over).orthonormalized()

func _fly(delta: float) -> void:
	run_time += delta
	var pad := Input.get_vector("look_left", "look_right", "look_down", "look_up")
	var keys := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	if UI.using_pad:
		# On a pad the left stick steers and the right one slides and throttles
		stick = stick.lerp(Vector2(keys.x, keys.y * (-1.0 if Game.invert_y else 1.0)), clampf(delta * 10.0, 0.0, 1.0))
		keys = pad
	else:
		stick = stick.lerp(pad, clampf(delta * 6.0, 0.0, 1.0))
	var braking := keys.y < -0.3
	burning = Input.is_action_pressed("sprint") and not braking and boost > 1.0 and (burning or boost > 12.0)
	if burning and not _was_burning:
		_kick_off(1.0)
	_was_burning = burning
	boost = clampf(boost + (-20.0 if burning else 14.0) * delta, 0.0, 100.0)
	var engine: float = 1.0 + 0.1 * Game.upgrades.get("ship_engine", 0)
	var want := CRUISE * engine
	if burning:
		want = BURN * engine
	elif braking:
		want = SLOW
	elif keys.y > 0.3:
		want *= 1.35
	_surge = maxf(0.0, _surge - delta * 1.6)
	speed = lerpf(speed, want + _surge * 70.0, clampf(delta * (3.2 if want > speed else 1.5), 0.0, 1.0))
	if stick.length() > 0.01:
		_swing(-stick.x * 2.1 * delta, stick.y * 1.7 * delta)
	# The eye eases back to level when it is not looking nearly straight up or down
	if absf(look.z.y) < 0.86:
		look = look.rotated(look.z.normalized(), -look.x.y * delta * (1.5 if look.y.y > 0.0 else 3.0)).orthonormalized()
	# The nose comes round after the eye: gently when close, hard when far behind, hardest of all with the brakes on
	var nose := forward()
	var gap := nose.angle_to(-look.z)
	var axis := nose.cross(-look.z)
	var most := 1.7 if burning else (3.6 if braking else 2.6)
	var pull := axis.normalized() * minf(gap * 5.2, most) if axis.length() > 0.0001 else Vector3.ZERO
	_turn = _turn.lerp(pull, clampf(delta * 10.0, 0.0, 1.0))
	if _turn.length() > 0.0001:
		nose = nose.rotated(_turn.normalized(), _turn.length() * delta).normalized()
	if absf(nose.dot(look.y)) < 0.98:
		ship.global_basis = Basis.looking_at(nose, look.y)
	var t := ship.global_basis.inverse() * _turn
	_slide = _slide.lerp(ship.global_basis.x * keys.x * 46.0, clampf(delta * 4.5, 0.0, 1.0))
	# With the brakes on she skids: the nose comes round and the rest follows when it feels like it
	vel = vel.lerp(forward() * speed + _slide, clampf(delta * (1.15 if braking else 4.0), 0.0, 1.0))
	_skid(delta, braking)
	_roll_cd -= delta
	_scrape_cd -= delta
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("dodge"):
		_start_roll(keys.x)
	if _roll_t > 0.0:
		_roll_t -= delta
		vel += ship.global_basis.x * _roll_dir * 420.0 * delta
		_turn_back_shots()
	_bank = lerpf(_bank, clampf(t.y * 0.62 - keys.x * 0.5, -1.3, 1.3), clampf(delta * 6.0, 0.0, 1.0))
	_pitch_lean = lerpf(_pitch_lean, t.x * 0.14, clampf(delta * 5.0, 0.0, 1.0))
	var spin := 0.0
	if _roll_t > 0.0:
		spin = -_roll_dir * TAU * smoothstep(0.0, 1.0, 1.0 - _roll_t / 0.6)
	rig.rotation = Vector3(_pitch_lean, 0, _bank + spin)
	var before := ship_pos()
	ship.global_position += vel * delta
	_bump(before)
	_flame(clampf(speed / 138.0, 0.25, 1.15))
	Sfx.loop("engine", "ship_engine", true, -13.0 + minf(speed, 150.0) * 0.05, 0.75 + speed * 0.0036 + absf(_turn.length()) * 0.04)
	Sfx.loop("burn", "ship_afterburner", burning, -8.0)
	# Shield, hull and missiles come back on their own
	_since_hit += delta
	_safe_t -= delta
	if _since_hit > 4.0:
		shield = minf(max_shield(), shield + 24.0 * delta)
	_missile_cd -= delta
	if missiles < max_missiles() and _missile_cd <= 0.0:
		missiles += 1
		_missile_cd = 5.0
	_guns(delta)
	_locking(delta)
	_edge(delta)
	_storm(delta)
	_run_post(delta)
	_run_whales(delta)
	_run_stage(delta)

## The shove when the burners light, or when a skid lets go.
func _kick_off(k: float) -> void:
	_surge = maxf(_surge, k)
	shake(0.28 * k)
	fx.ring(ship_pos() + ship.global_basis.z * 7.0, forward(), 0.5, 46.0 * k, Color(0.45, 0.8, 1.0, 0.8))
	for i in 8:
		fx.puff(ship_pos() + ship.global_basis.z * 6.0, vel * 0.4 + ship.global_basis.z * randf_range(10.0, 50.0) + Vector3(randfn(0, 1), randfn(0, 1),
			randfn(0, 1)) * 9.0, randf_range(0.3, 0.6), randf_range(2.0, 4.5), Color(0.4, 0.75, 1.0, 0.8))
	Sfx.play("jax_dash", 0.0, 0.62)

## Holding the brakes through a turn stores up a shove for the way out.
func _skid(delta: float, braking: bool) -> void:
	var off := vel.normalized().angle_to(forward()) if vel.length() > 12.0 else 0.0
	if braking and off > 0.3:
		_drift_t += delta
		if int(clock * 40.0) % 2 == 0:
			var side := signf(vel.dot(ship.global_basis.x))
			fx.puff(ship_pos() + ship.global_basis.x * side * 4.0, vel * 0.5 + ship.global_basis.x * side * 26.0, 0.35, 2.6, Color(0.5, 0.85, 1.0, 0.7))
	elif not braking:
		if _drift_t > 0.4:
			_kick_off(0.8)
			boost = minf(100.0, boost + 12.0)
		_drift_t = 0.0

## A roll throws enemy fire straight back where it came from.
func _turn_back_shots() -> void:
	for s in shots:
		if s[3] == 1 and (s[0] as Vector3).distance_to(ship_pos()) < 13.0:
			s[3] = 0
			s[1] = -(s[1] as Vector3) * 1.6
			s[2] = 1.6
			s[4] = maxf(s[4], gun_damage()) * 2.0
			fx.puff(s[0], vel, 0.2, 9.0, Color(0.5, 0.95, 1.0, 1.0))
			fx.ring(s[0], (s[1] as Vector3).normalized(), 0.3, 14.0, Color(0.5, 0.95, 1.0, 0.9))
			Sfx.play("imp_shield", -4.0, 1.4)

func _start_roll(side: float) -> void:
	if _roll_cd > 0.0:
		return
	_roll_dir = signf(side) if absf(side) > 0.2 else (signf(_bank) * -1.0 if absf(_bank) > 0.15 else 1.0)
	_roll_t = 0.6
	_roll_cd = 1.25
	_safe_t = maxf(_safe_t, 0.55)
	# Anything chasing the ship loses it
	for r in _rockets:
		if r["team"] == 1 and (r["node"] as Node3D).global_position.distance_to(ship_pos()) < 160.0:
			r["lost"] = true
	Sfx.play("jax_dash", -2.0, 0.8)

func _flame(k: float) -> void:
	for i in _flames.size():
		var f := _flames[i]
		var l := (6.4 if i % 2 == 0 else 3.8) * k * (1.55 if burning else 1.0) * randf_range(0.88, 1.12)
		f.scale = Vector3(1, l, 1)
		f.position.z = 5.4 * SHIP_SCALE + l * 0.5

func _guns(delta: float) -> void:
	_gun_cd -= delta
	if not Input.is_action_pressed("fire") or _gun_cd > 0.0:
		return
	_gun_cd = 0.105
	_gun_side = -_gun_side
	var from := ship.global_transform * (rig.basis * Vector3(4.3 * SHIP_SCALE * _gun_side, -0.5, -2.4))
	var aim := aim_dir()
	var dir := (aim_point() - from).normalized()
	# Help the aim onto the lead point of whatever is nearly in the crosshair: more so for what is close and fills more of the view
	var best := 1.0
	var at := ship_pos()
	for f in foes:
		var p := lead_point(f.global_position, f.vel)
		var d := at.distance_to(p)
		var a := minf(aim.angle_to((p - at).normalized()), aim.angle_to((f.global_position - at).normalized()) * 1.2) / (0.05 + f.size() / maxf(d, 20.0))
		if a < best and d < 900.0:
			best = a
			dir = (p - from).normalized()
	for h in hulks:
		for p in h.parts:
			if h.can_hurt(p):
				var q: Vector3 = h.part_pos(p)
				var a := aim.angle_to((q - at).normalized()) / 0.06
				if a < best:
					best = a
					dir = (q - from).normalized()
	# The guns only swing so far off the nose
	var off := dir.angle_to(forward())
	if off > 0.62:
		dir = forward().slerp(dir, 0.62 / off).normalized()
	if shots.size() < MAX_SHOTS:
		shots.append([from, dir * SHOT_SPEED + vel * 0.4, 1.7, 0, gun_damage(), false])
	fx.puff(from + dir * 2.0, vel, 0.06, 2.6, Color(0.5, 0.95, 1.0, 0.9))
	Sfx.play("ship_guns", -9.0, randf_range(0.95, 1.08))
	_trauma = maxf(_trauma, 0.09)

func lead_point(p: Vector3, v: Vector3) -> Vector3:
	return p + (v - vel * 0.4) * (p.distance_to(ship_pos()) / SHOT_SPEED)

func _locking(delta: float) -> void:
	if not Input.is_action_pressed("aim"):
		if not locks_on.is_empty():
			_fire_missiles()
		locks_on.clear()
		lock_t = 0.0
		lock_target = null
		return
	if locks_on.size() >= missiles:
		return
	var best: Variant = null
	var ba := 0.2
	for o in _lockables():
		var n: int = locks_on.count(o)
		if n > 0 and foes.size() > 1 and o is SpaceFoe and (o as SpaceFoe).hp < 60.0 * n:
			continue
		var a := aim_dir().angle_to((_lock_pos(o) - ship_pos()).normalized()) + n * 0.04
		if a < ba and _lock_pos(o).distance_to(ship_pos()) < 850.0:
			ba = a
			best = o
	if typeof(best) != typeof(lock_target) or best != lock_target:
		lock_target = best
		lock_t = 0.0
	if best == null:
		return
	lock_t += delta
	if lock_t > 0.42:
		lock_t = 0.0
		locks_on.append(best)
		lock_target = null
		Sfx.play("tell_target", -4.0, 1.0 + 0.12 * locks_on.size())

func _lockables() -> Array:
	var out: Array = []
	for f in foes:
		out.append(f)
	for h in hulks:
		for p in h.parts:
			if h.can_hurt(p):
				out.append([h, p])
	for t in things:
		if not t["done"] and t["node"].has_node("Crystal"):
			out.append(t)
	return out

func _lock_pos(o: Variant) -> Vector3:
	if o is Dictionary:
		return o["at"]
	if not (o is Array) and not is_instance_valid(o):
		return Vector3(0, -9000, 0)
	if o is SpaceFoe:
		return (o as SpaceFoe).global_position
	return (o[0] as SpaceHulk).part_pos(o[1])

func _fire_missiles() -> void:
	var k := 0
	for o in locks_on:
		if missiles <= 0:
			break
		if not (o is Array or o is Dictionary) and not is_instance_valid(o):
			continue
		missiles -= 1
		_missile_cd = 5.0
		var side := -1.0 if k % 2 == 0 else 1.0
		_launch(ship_pos() + ship.global_basis.x * side * 3.0, vel + ship.global_basis.x * side * 40.0 + ship.global_basis.y * (18.0 + 10.0 * (k / 2)), 0, o)
		k += 1

func _launch(at: Vector3, v: Vector3, team: int, target: Variant) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	Build.cyl(n, 0.22, 2.2, Build.mat(Color(0.9, 0.9, 0.92), 0.4, 0.3), Vector3.ZERO, Vector3(90, 0, 0), 0.05, 10)
	Build.sphere(n, 0.34, Build.glow(Color(0.5, 0.95, 1.0) if team == 0 else Color(1.0, 0.4, 0.25), 6.0), Vector3(0, 0, 1.2), Vector3.ONE, 10)
	_rockets.append({"node": n, "vel": v, "team": team, "target": target, "life": 6.0, "age": 0.0, "lost": false})
	Sfx.play_at("wpn_seeker", at, 2.0)

## Bumping into rocks and hulls: a bounce and a bruise, never an instant end.
func _bump(before: Vector3) -> void:
	var p := ship_pos()
	for k in 3:
		var i := rock_near(p, 3.4)
		if i < 0:
			break
		var n := (p - rock_pos[i]).normalized()
		p = rock_pos[i] + n * (rock_r[i] + 3.6)
		ship.global_position = p
		_crash(n)
		if rock_r[i] < 8.0:
			_break_rock(i)
	for h in hulks:
		var dir := (p - before)
		if dir.length() < 0.001:
			continue
		var hit := h.hit_line(before - dir.normalized() * 2.0, p + dir.normalized() * 5.0)
		if not hit.is_empty():
			var n: Vector3 = hit["normal"]
			if n.dot(dir) > 0.0:
				n = -n
			ship.global_position = hit["position"] + n * 6.0
			_crash(n)
	for m in _mines.duplicate():
		if is_instance_valid(m) and (m as Node3D).global_position.distance_to(p) < 17.0:
			_pop_mine(m)
			hurt(26.0, (m as Node3D).global_position)

func _crash(n: Vector3) -> void:
	var into := -vel.dot(n)
	if into < 0.34 * vel.length() or into < 14.0:
		# A glancing touch: along the rock in a shower of sparks, and no harm done
		vel += n * maxf(into, 0.0) * 1.15
		_scrape(n)
		return
	var hard := clampf(into / 80.0, 0.1, 1.6)
	vel = vel.bounce(n) * 0.55 + n * 22.0
	speed *= 0.6
	shake(0.5)
	for k in 6:
		fx.puff(ship_pos() - n * 3.0, n * randf_range(8, 30) + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 12.0, 0.5, 1.2, Color(1.0, 0.8, 0.4, 1.0))
	Sfx.play("imp_body_heavy", 0.0)
	if hard > 0.35:
		hurt(12.0 * hard, ship_pos() - n * 5.0, true)

func _scrape(n: Vector3) -> void:
	shake(0.06)
	for k in 2:
		fx.puff(ship_pos() - n * 3.0, vel * 0.5 + n * randf_range(6, 26) + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 9.0, 0.35,
			1.0, Color(1.0, 0.75, 0.35, 1.0))
	# Turn the nose along the wall
	var along := (forward() - n * forward().dot(n)).normalized()
	if forward().dot(n) < 0.0 and along.length() > 0.5:
		look = look.slerp(Basis.looking_at((along + n * 0.12).normalized(), look.y), 0.05).orthonormalized()
	if _scrape_cd <= 0.0:
		_scrape_cd = 0.25
		Sfx.play("imp_world_metal", -9.0, 1.3)

func _break_rock(i: int) -> void:
	rock_hp[i] = 0.0
	var e: Array = _rock_of[i]
	if e.is_empty():
		return
	_rock_mm[e[0]].set_instance_transform(e[1], Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -9000, 0)))
	var at := rock_pos[i]
	for k in 9:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		fx.fire(at + d * rock_r[i] * 0.5, d * randf_range(6, 20), randf_range(0.9, 1.6), rock_r[i] * randf_range(1.2, 2.2), stone() * 0.8, -0.0)
		fx.junk(at + d * rock_r[i] * 0.4)
	Sfx.play_at("exp_debris_rock", at, 4.0)
	if rock_r[i] > 3.0 and randf() < 0.6:
		fx.spill(at, randi_range(4, 10))

func _pop_mine(m: Node3D) -> void:
	_mines.erase(m)
	fx.boom(m.global_position, 2.4)
	for f in foes.duplicate():
		if f.global_position.distance_to(m.global_position) < 32.0:
			f.hurt(80.0)
	m.queue_free()

func hurt(amount: float, from: Vector3, crash := false) -> void:
	if state != "fly" or (_safe_t > 0.0 and not crash):
		return
	amount *= threat if not crash else 1.0
	_since_hit = 0.0
	hit_flash = 1.0
	hud.hit_from(from)
	shake(clampf(amount / 45.0, 0.12, 0.6))
	if shield > 0.0:
		var s := minf(shield, amount)
		shield -= s
		amount -= s
		Sfx.play("imp_shield", -3.0)
		if shield <= 0.0:
			Sfx.play("en_shield_break", -2.0)
			if not _hull_speech:
				_hull_speech = true
				say("Pip", "Shields are gone! Get out of there for a few seconds and they'll come back!")
	if amount > 0.0:
		hull -= amount
		Sfx.play("imp_world_metal", 0.0)
		if hull <= 0.0:
			_lose("")

func _lose(why: String) -> void:
	if state != "fly":
		return
	state = "dead"
	_t = 0.0
	resets += 1
	fx.boom(ship_pos(), 2.6)
	hud.alert(why.to_upper() if why != "" else "SHIP DOWN")
	Sfx.sting("death")

func _dead(delta: float) -> void:
	ship.global_position += vel * delta * 0.5
	rig.rotation += Vector3(1.6, 0.4, 5.0) * delta
	if _t > 1.8:
		hud.black = 1.0
	if _t > 2.6:
		_restart_stage()

func _restart_stage() -> void:
	if data.has("patrol") and resets >= 3:
		say("Pip", "That's three spare hulls. I'm calling it.")
		_leave_patrol(0)
		return
	for f in foes:
		f.queue_free()
	foes.clear()
	for r in _rockets:
		r["node"].queue_free()
	_rockets.clear()
	shots.clear()
	if freighter != null and is_instance_valid(freighter):
		hulks.erase(freighter)
		freighter.queue_free()
		freighter = null
	hull = 100.0
	shield = max_shield()
	boost = 100.0
	missiles = max_missiles()
	stick = Vector2.ZERO
	ship.global_transform = _checkpoint
	vel = forward() * CRUISE
	rig.rotation = Vector3.ZERO
	_safe_t = 2.5
	look = ship.global_basis.orthonormalized()
	_eye = look
	_turn = Vector3.ZERO
	_speech.clear()
	state = "fly"
	hud.black = 0.0
	say("Pip", ["Spare hull! That's the spare one, Jax. Fly like you mean it!", "I've switched us off and on again. Go!",
		"We're fine. We're FINE. Mostly."].pick_random())
	if stage["do"] in ["wave", "escort", "ace", "chase", "collect", "locks"]:
		var again := stage.duplicate()
		again.erase("say")
		if stage["do"] in ["collect", "locks"]:
			for t in things:
				if not t["done"]:
					return
		_begin(again)

func _edge(delta: float) -> void:
	var c := Vector3(0, 0, -600)
	var d := ship_pos().distance_to(c)
	hud.lost = d > BOUNDS
	if d > BOUNDS:
		var home := (c - ship_pos()).normalized()
		var to := Basis.looking_at(home, Vector3.UP)
		look = look.slerp(to, clampf(delta * clampf((d - BOUNDS) / 160.0, 0.2, 2.5), 0.0, 1.0)).orthonormalized()

func _storm(delta: float) -> void:
	if not data.has("storm"):
		return
	_storm_t -= delta
	if _storm_t > 0.0:
		return
	_storm_t = randf_range(3.5, 7.0)
	var at := ship_pos() + vel * 1.1 + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 26.0
	hud.warn = 0.9
	for k in 6:
		fx.puff(at, Vector3.ZERO, 0.9, 7.0 + k, Color(0.5, 0.6, 1.0, 0.16))
	get_tree().create_timer(0.95, false).timeout.connect(func():
		var top := at + Vector3(randf_range(-120, 120), 260, randf_range(-120, 120))
		var p := top
		for k in 26:
			var q := top.lerp(at, (k + 1) / 26.0) + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 7.0
			fx.puff(p.lerp(q, 0.5), Vector3.ZERO, 0.3, 11.0, Color(0.75, 0.85, 1.0, 1.0))
			p = q
		fx.puff(at, Vector3.ZERO, 0.35, 60.0, Color(0.7, 0.8, 1.0, 0.9))
		flash(0.3)
		Sfx.play_at("wx_lightning_near", at, 4.0)
		for f in foes.duplicate():
			if f.global_position.distance_to(at) < 26.0 and f.kind != "skiff":
				f.hurt(60.0)
		if ship_pos().distance_to(at) < 24.0:
			hurt(16.0, at))

# ------------------------------------------------------------------ everything else that moves
func _world_step(delta: float) -> void:
	_dome.global_position = cam.global_position
	for f in foes.duplicate():
		if is_instance_valid(f) and state in ["fly", "dead", "jump"]:
			f.tick(delta)
	for h in hulks.duplicate():
		if is_instance_valid(h):
			h.tick(delta)
	if _ally and is_instance_valid(_ally) and state == "fly":
		_run_ally(delta)
	if _station:
		var wheel := _station.find_child("wheel", true, false) as Node3D
		wheel.rotation.y += delta * 0.12
	_swim(delta)
	for m in _mines:
		if is_instance_valid(m):
			(m as Node3D).rotate_y(delta * 0.5)
	for t in things:
		if is_instance_valid(t["node"]) and t["node"].has_node("Crystal"):
			(t["node"] as Node3D).rotation.y += delta * (0.4 if not t["done"] else 1.8)
	if _parcels:
		_run_parcels()
	for c in _traffic:
		c[0].global_position += c[1] * delta
		var ahead := rock_near(c[0].global_position + c[1] * 3.0, 34.0)
		if ahead >= 0:
			c[0].global_position += (c[0].global_position - rock_pos[ahead]).normalized() * 16.0 * delta
		if (c[0] as Node3D).global_position.length() > 1900.0:
			c[0].global_position = -c[0].global_position * 0.95 + Vector3(0, 0, -600)
	_step_shots(delta)
	_step_rockets(delta)

## Korr's ship trades fire with the enemy, mostly for show, and thins out the fighters.
func _run_ally(delta: float) -> void:
	_boom_cd -= delta
	if _boom_cd > 0.0:
		return
	_boom_cd = randf_range(0.25, 0.7)
	var h := _target_hulk()
	var from := _ally.global_position + Vector3(randf_range(-10, 10), 12, randf_range(-20, 20))
	var at := Vector3.ZERO
	if h and randf() < 0.6:
		at = h.global_position + Vector3(randfn(0, 1), randfn(0, 1) * 0.3, randfn(0, 1)) * h.reach * 0.4
	elif not foes.is_empty():
		var f: SpaceFoe = foes.pick_random()
		at = f.global_position + f.vel * from.distance_to(f.global_position) / 420.0
	else:
		return
	if shots.size() < MAX_SHOTS - 40:
		shots.append([from, (at - from).normalized() * 420.0, 4.0, 2, 9.0, true])

func _river(k: float) -> Vector3:
	return Vector3(-900, 260, 700).lerp(Vector3(260, 60, -1720), k) + Vector3(sin(k * 7.0) * 180.0, cos(k * 5.0) * 70.0, 0)

func _run_parcels() -> void:
	var mm := _parcels.multimesh
	for i in 520:
		var k := fmod(i / 520.0 + clock * 0.006, 1.0)
		var p := _river(k)
		p += Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 3.1)) * (24.0 + fmod(i * 7.0, 40.0))
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(clock * 0.4 + i, clock * 0.3 + i * 2.0,
			0)).scaled(Vector3.ONE * (0.7 + fmod(i * 0.31, 1.3))), p))

func _step_shots(delta: float) -> void:
	var i := 0
	while i < shots.size():
		var s: Array = shots[i]
		var a: Vector3 = s[0]
		var b: Vector3 = a + (s[1] as Vector3) * delta
		s[2] -= delta
		var gone: bool = s[2] <= 0.0
		if not gone:
			gone = _shot_hits(s, a, b)
		if gone:
			shots[i] = shots.back()
			shots.pop_back()
		else:
			s[0] = b
			i += 1

func _near_line(a: Vector3, b: Vector3, p: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p)

func _shot_hits(s: Array, a: Vector3, b: Vector3) -> bool:
	var team: int = s[3]
	if team == 1:
		if state == "fly" and _near_line(a, b, ship_pos()) < (4.0 if s[5] else 3.2):
			hurt(s[4], a)
			fx.puff(b, Vector3.ZERO, 0.15, 5.0, Color(1.0, 0.7, 0.4, 1.0))
			return true
		if freighter != null and is_instance_valid(freighter):
			var hit := freighter.hit_line(a, b)
			if not hit.is_empty():
				freighter.hp -= s[4]
				fx.puff(hit["position"], Vector3.ZERO, 0.2, 5.0, Color(1.0, 0.6, 0.3, 1.0))
				return true
	else:
		for f in foes:
			if _near_line(a, b, f.global_position) < f.size() + 1.4:
				f.hurt(s[4])
				fx.puff(b, f.vel, 0.12, 3.6, Color(0.6, 1.0, 1.0, 1.0))
				if team == 0:
					crosshair_hit = 1.0
					Sfx.play("imp_robot", -12.0, 1.3)
				return true
		for t in things:
			if not t["done"] and t["node"].has_node("Crystal") and _near_line(a, b, t["at"]) < 9.0:
				_ring_lock(t, s[4])
				return true
		for m in _mines:
			if is_instance_valid(m) and _near_line(a, b, (m as Node3D).global_position) < 5.0:
				_pop_mine(m)
				return true
		for h in hulks:
			if team == 2:
				if h == _ally:
					continue
			elif h.armed:
				for p in h.parts:
					if h.can_hurt(p) and _near_line(a, b, h.part_pos(p)) < p.size:
						h.hurt_part(p, s[4])
						fx.puff(b, Vector3.ZERO, 0.14, 4.6, Color(0.7, 1.0, 1.0, 1.0))
						crosshair_hit = 1.0
						Sfx.play("imp_boss_metal", -10.0)
						return true
			var hit := h.hit_line(a, b)
			if not hit.is_empty():
				fx.puff(hit["position"], hit["normal"] * 10.0, 0.2, 4.0, Color(1.0, 0.75, 0.4,
					0.9) if not (h.armed and h.nodes_left() > 0) else Color(0.4, 0.8, 1.0, 0.9))
				return true
	var r := rock_near(b)
	if r >= 0:
		fx.puff(b, Vector3.ZERO, 0.25, 4.0, Color(0.9, 0.7, 0.5, 0.7))
		if team == 0 and rock_hp[r] < 1e8:
			rock_hp[r] -= float(s[4])
			if rock_hp[r] <= 0.0:
				_break_rock(r)
		return true
	return false

func _ring_lock(t: Dictionary, amount: float) -> void:
	if t["done"]:
		return
	t["hp"] -= amount
	var c: MeshInstance3D = t["node"].get_node("Crystal")
	var k := 1.0 - clampf(t["hp"] / (170.0 * toughness), 0.0, 1.0)
	c.material_override = Build.glow(Color(0.3, 0.4, 0.6).lerp(Color(0.5, 1.0, 0.95), k), 1.4 + 3.0 * k)
	crosshair_hit = 1.0
	Sfx.play_at("crystal_ring", t["at"], 0.0, 0.7 + k * 0.6)
	if t["hp"] <= 0.0:
		t["done"] = true
		fx.puff(t["at"], Vector3.ZERO, 0.8, 90.0, Color(0.5, 1.0, 0.95, 0.8))
		Sfx.play("power_up", 0.0, 1.1)
		var n := 0
		for q in things:
			if q["done"]:
				n += 1
		hud.alert("LOCK %d / %d" % [n, things.size()])

func _step_rockets(delta: float) -> void:
	for r in _rockets.duplicate():
		var n: Node3D = r["node"]
		r["life"] -= delta
		r["age"] += delta
		var goal_at := Vector3.INF
		if r["target"] is Dictionary and r["target"]["done"]:
			r["target"] = null
		if r["team"] == 0 and not (r["target"] is Array or r["target"] is Dictionary) and not is_instance_valid(r["target"]):
			r["target"] = foes.pick_random() if not foes.is_empty() else null
		if r["target"] is Array and not is_instance_valid(r["target"][0]):
			r["target"] = null
		if r["team"] == 1:
			if not r["lost"] and state == "fly":
				goal_at = ship_pos()
		elif r["target"] is SpaceFoe:
			goal_at = lead_free(n.global_position, r["target"])
		elif r["target"] is Array:
			if (r["target"][0] as SpaceHulk).can_hurt(r["target"][1]):
				goal_at = (r["target"][0] as SpaceHulk).part_pos(r["target"][1])
		elif r["target"] is Dictionary:
			goal_at = r["target"]["at"]
		var v: Vector3 = r["vel"]
		var top := 270.0 if r["team"] == 0 else 128.0
		if goal_at != Vector3.INF and r["age"] > 0.22:
			var want := (goal_at - n.global_position).normalized() * top
			v = v.lerp(want, clampf(delta * (5.2 if r["team"] == 0 else 2.3), 0.0, 1.0))
		else:
			v = v.lerp(v.normalized() * top, clampf(delta * 2.0, 0.0, 1.0))
		r["vel"] = v
		n.global_position += v * delta
		if v.length() > 1.0:
			n.look_at(n.global_position + v, Vector3.UP if absf(v.normalized().y) < 0.97 else Vector3.RIGHT)
		fx.puff(n.global_position - v.normalized() * 2.0, -v * 0.05, 0.45, 1.7, Color(0.6, 0.9, 1.0, 0.55) if r["team"] == 0 else Color(1.0, 0.5, 0.3, 0.6))
		var done: bool = r["life"] <= 0.0 or rock_near(n.global_position) >= 0
		if goal_at != Vector3.INF and n.global_position.distance_to(goal_at) < (9.0 if r["team"] == 0 else 6.0):
			done = true
			if r["team"] == 1:
				hurt(20.0, n.global_position)
			elif r["target"] is SpaceFoe:
				if not (r["target"] as SpaceFoe).dodge():
					(r["target"] as SpaceFoe).hurt(70.0 * (1.0 + 0.25 * Game.upgrades.get("ship_missiles", 0)))
					crosshair_hit = 1.0
			elif r["target"] is Dictionary:
				_ring_lock(r["target"], 85.0 * (1.0 + 0.25 * Game.upgrades.get("ship_missiles", 0)))
			else:
				(r["target"][0] as SpaceHulk).hurt_part(r["target"][1], 85.0 * (1.0 + 0.25 * Game.upgrades.get("ship_missiles", 0)))
				crosshair_hit = 1.0
		if done:
			fx.boom(n.global_position, 1.0)
			n.queue_free()
			_rockets.erase(r)

func lead_free(from: Vector3, f: SpaceFoe) -> Vector3:
	return f.global_position + f.vel * minf(from.distance_to(f.global_position) / 270.0, 1.0) * 0.8

func _camera(delta: float) -> void:
	_trauma = maxf(0.0, _trauma - delta * 1.5)
	hit_flash = maxf(0.0, hit_flash - delta * 3.0)
	crosshair_hit = maxf(0.0, crosshair_hit - delta * 6.0)
	if state in ["lane", "arrive", "end"]:
		return
	if state == "intro":
		# Beside the ship as it climbs, swinging in behind for the hand-over
		var k := smoothstep(1.9, 4.4, _t)
		var b := ship.global_basis
		# It starts ahead of the ship, looking back at the world it is leaving
		var ang := lerpf(PI * 0.9, 0.0, k)
		var off := b.z * cos(ang) * lerpf(24.0, 17.0, k) + b.x * sin(ang) * 21.0 + b.y * lerpf(6.0, 4.4, k)
		cam.global_position = ship_pos() + off
		cam.look_at(ship_pos() - b.z * lerpf(0.0, 40.0, k) - b.y * lerpf(3.0, 0.0, k), b.y.lerp(Vector3.UP, k))
		look = b.orthonormalized()
		_eye = look
		return
	if state != "fly":
		look = look.slerp(ship.global_basis.orthonormalized(), clampf(delta * 4.0, 0.0, 1.0)).orthonormalized()
	_eye = _eye.slerp(look, clampf(delta * 18.0, 0.0, 1.0)).orthonormalized()
	var fast := clampf((speed - CRUISE) / (BURN - CRUISE), 0.0, 1.0)
	# Close quarters bring the camera in, rather than letting it look at the inside of a rock
	var back := 15.5 + 5.0 * fast
	for k: float in [1.0, 0.75, 0.55, 0.4]:
		if rock_near(ship_pos() + _eye.y * 4.4 * k + _eye.z * back * k, 1.6) < 0 or k == 0.4:
			back *= k
			break
	_back = lerpf(_back, back, clampf(delta * (12.0 if back < _back else 3.0), 0.0, 1.0))
	var near := clampf(_back / 15.5, 0.4, 1.0)
	cam.global_basis = _eye
	cam.global_position = ship_pos() + _eye.y * (4.4 + 1.5 * _focus) * near + _eye.z * _back
	var s := _trauma * _trauma * Game.shake_scale
	if burning:
		s += 0.004 * Game.shake_scale
	cam.rotate_object_local(Vector3.RIGHT, randfn(0, 1) * s * 0.05)
	cam.rotate_object_local(Vector3.UP, randfn(0, 1) * s * 0.05)
	cam.rotate_object_local(Vector3.FORWARD, -_bank * 0.09 + randfn(0, 1) * s * 0.03)
	# Taking aim brings whatever is under the crosshair half as near again
	_focus = move_toward(_focus, 1.0 if Input.is_action_pressed("aim") and not burning and state == "fly" else 0.0, delta * 5.0)
	cam.fov = lerpf(cam.fov, clampf(68.0 + 20.0 * fast + 5.0 * _surge, 60.0, 94.0) * lerpf(1.0, 0.68, smoothstep(0.0, 1.0, _focus)),
		clampf(delta * (5.0 + 9.0 * _focus), 0.0, 1.0))

func _start_jump() -> void:
	state = "jump"
	_t = 0.0
	Sfx.loop("burn", "ship_afterburner", false)
	Sfx.play("ship_jump", 2.0)
	Sfx.play("power_charge", 0.0, 0.7)
	say("Jax", "Lane's clear. Punch it, Pip.")
	_jump_from = ship.global_transform
	for f in foes:
		f.queue_free()
	foes.clear()

func _jump(delta: float) -> void:
	# Lined up between the arms, then gone
	var to := Transform3D(Basis(), _spire.global_position + Vector3(0, 10, 130))
	var k := smoothstep(0.0, 1.7, _t)
	stick = stick.move_toward(Vector2.ZERO, delta * 3.0)
	rig.rotation = rig.rotation.lerp(Vector3.ZERO, clampf(delta * 5.0, 0.0, 1.0))
	if _t < 1.7:
		ship.global_transform = _jump_from.interpolate_with(to, k)
		vel = -ship.global_basis.z * 60.0
	else:
		var q := _t - 1.7
		vel = Vector3(0, 0, -1) * (60.0 + pow(q, 3.0) * 900.0)
		ship.global_position += vel * delta
		cam.fov = lerpf(cam.fov, 112.0, clampf(delta * 3.0, 0.0, 1.0))
	burning = _t > 1.2
	_flame(1.4)
	if int(clock * 30.0) % 2 == 0:
		var h := randf_range(-60, 60)
		fx.puff(_spire.global_position + Vector3(randf_range(-22, 22), h, 0), Vector3.ZERO, 0.3, 16.0, Color(0.5, 0.9, 1.0, 0.6))
	shake(delta * 1.6)
	if _t > 2.7:
		flash(1.0)
	if _t > 2.95:
		_enter_lane()

func _enter_lane() -> void:
	state = "lane"
	_t = 0.0
	Sfx.stop_loops()
	_speech.clear()
	_speech_t = 0.0
	Sfx.loop("lane", "portal_loop", true, -4.0)
	_dome.visible = false
	_world_from.visible = false
	for n in get_children():
		if n is Node3D and (n is MultiMeshInstance3D or n == _spire or n == _station or n is SpaceHulk or _mines.has(n) or whales.any(func(w): return w["node"] == n)
				or giants.any(func(g): return g["node"] == n)):
			n.visible = false
	for w in get_children():
		if w is Node3D and String(w.name).begins_with("Wreck"):
			w.visible = false
	_env.fog_enabled = false
	_env.background_color = (data["sky"][1] as Color).lerp(Color(1.4, 1.5, 1.6), 0.75)
	_tube = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 34.0
	c.bottom_radius = 34.0
	c.height = 900.0
	c.radial_segments = 48
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	_tube.mesh = c
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/hyperspace.gdshader")
	m.set_shader_parameter("noise", _noise)
	m.set_shader_parameter("col_a", (data["sky"][1] as Color).lightened(0.15))
	m.set_shader_parameter("col_b", (data["sky"][2] as Color).lightened(0.15))
	_tube.material_override = m
	_tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tube.extra_cull_margin = 4000.0
	add_child(_tube)
	ship.global_transform = Transform3D(Basis(), Vector3(0, 0, 20000))
	_tube.global_position = ship_pos() + Vector3(0, 0, -300)
	_tube.rotation_degrees.x = -90.0
	rig.rotation = Vector3.ZERO
	_report()

func _report() -> void:
	var clean := resets == 0
	var bonus := (150 if clean else 60) + int(clampf(hull, 0, 100))
	Game.add_credits(bonus)
	Game.add_xp(120 + downed * 12)
	Game.flags["ships_downed"] = int(Game.flags.get("ships_downed", 0)) + downed
	Game.flags["space_post"] = int(Game.flags.get("space_post", 0)) + letters_found()
	hud.report(["%d shot down" % downed, "Hull %d%%" % int(clampf(hull, 0, 100)),
		"Lost post found: %d of %d" % [letters_found(), post.size()], "No ships lost" if clean else "%d spare hull%s used" % [resets,
		"" if resets == 1 else "s"], "+%d credits" % bonus])

func _lane(delta: float) -> void:
	vel = Vector3(0, 0, -1) * 200.0
	_flame(1.3)
	rig.rotation = Vector3(sin(clock * 1.3) * 0.03, 0, sin(clock * 0.9) * 0.14)
	rig.position = Vector3(sin(clock * 0.7) * 0.8, cos(clock * 0.9) * 0.5, 0)
	var a := _t * 0.22 - 0.5
	cam.global_position = ship_pos() + Vector3(sin(a) * 15.0, 4.0 + sin(_t * 0.4) * 1.5, cos(a) * 19.0)
	cam.look_at(ship_pos() + Vector3(0, 0, -14), Vector3.UP)
	cam.fov = lerpf(cam.fov, 74.0, clampf(delta * 1.4, 0.0, 1.0))
	if _t > 6.2:
		flash(1.0)
	if _t > 6.4:
		_begin_arrival()

func _begin_arrival() -> void:
	state = "arrive"
	_t = 0.0
	Sfx.stop_loops()
	Sfx.play("ship_bolt_in", 2.0)
	Sfx.set_music("explore")
	Sfx.loop("engine", "ship_engine", true, -12.0, 0.8)
	_tube.queue_free()
	hud.report([])
	_dome.visible = true
	_env.background_color = data["sky"][0]
	rig.position = Vector3.ZERO
	ship.global_transform = Transform3D(Basis(), Vector3(0, 0, 20000))
	_world_to.visible = true
	_world_to.position = ship_pos() + Vector3(520, -760, -3400)
	_speech.clear()
	_speech_t = 0.0
	for l in data.get("arrive", []):
		say(l[0], l[1])
	hud.title(String(data["to"]).to_upper() if data["to"] != "haven" else "VERDANCE")

func _arrive(delta: float) -> void:
	var dive := smoothstep(5.0, 13.0, _t)
	speed = lerpf(130.0, 260.0, dive)
	var to := (_world_to.global_position - ship_pos()).normalized()
	var want := Basis.looking_at(Vector3(0, -0.04, -1).lerp(to, dive * 0.75).normalized(), Vector3.UP)
	ship.global_basis = ship.global_basis.slerp(want, clampf(delta * 0.8, 0.0, 1.0)).orthonormalized()
	vel = forward() * speed
	ship.global_position += vel * delta
	rig.rotation = Vector3(0, 0, sin(clock * 0.6) * 0.12 + dive * 0.35)
	_flame(0.7)
	var b := ship.global_basis
	var k := smoothstep(0.0, 9.0, _t)
	cam.global_position = ship_pos() + b.x * lerpf(-13.0, 6.0, k) + b.y * lerpf(2.0, 5.5, k) + b.z * lerpf(9.0, 19.0, k)
	cam.look_at(ship_pos() - b.z * lerpf(4.0, 60.0, k), Vector3.UP)
	cam.fov = lerpf(60.0, 70.0, k)
	if (_speech.is_empty() and _speech_t < 0.8 and _t > 8.0) or _t > 24.0:
		_land_at(data["to"])

func _land_at(world: String) -> void:
	state = "end"
	Sfx.stop_loops()
	Game.location = world
	Game.has_position = false
	Game.flags.erase({"halcyon": "checkpoint_h", "tessaly": "checkpoint_t", "solenne": "checkpoint_s", "embrys": "checkpoint_e",
		"oriel": "checkpoint_o", "kaldra": "checkpoint_k", "meridian": "checkpoint_m", "seren": "checkpoint_g", "haven": "checkpoint_hv",
		"vesper": "checkpoint_vs", "farthing": "checkpoint_fa", "jubilee": "checkpoint_ju"}.get(world, ""))
	Game.save_game()
	hud.fade(1.0, 1.1)
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % ("jungle" if world == "verdance" else world))

# ------------------------------------------------------------------ patrols
func _finish() -> void:
	var par: Array = data.get("par", [120, 200, 400])
	_leave_patrol(3 if run_time <= par[0] else (2 if run_time <= par[1] else 1))

func _leave_patrol(rank: int) -> void:
	state = "end"
	var w: String = data["to"]
	Sfx.stop_loops()
	if rank > 0:
		var pay := Contracts.record(w, "patrol", rank, run_time)
		Game.flags["ships_downed"] = int(Game.flags.get("ships_downed", 0)) + downed
		hud.title("%s   %s" % [Contracts.RANKS[rank], Contracts._clock(run_time)])
		hud.report(["%d shot down" % downed, "+%d credits" % pay])
		Sfx.sting("victory" if rank == 3 else "mission")
	else:
		hud.title("PATROL OVER")
	for f in foes:
		f.queue_free()
	foes.clear()
	await get_tree().create_timer(3.2).timeout
	_land_at(w)

## Sends a trip through space if that road has never been flown. Returns true if it took over.
static func divert(tree: SceneTree, world: String) -> bool:
	var leg_ := ""
	if world == "vesper" and not Game.flags.has("vesper_intro"):
		leg_ = "haven"
	elif world == "farthing" and not Game.flags.has("farthing_intro"):
		leg_ = "vesper"
	elif world == "jubilee" and not Game.flags.has("jubilee_intro"):
		leg_ = "farthing"
	if leg_ == "":
		return false
	Game.flags["flight_leg"] = leg_
	Game.location = "space"
	Game.has_position = false
	Game.save_game()
	tree.change_scene_to_file("res://scenes/flight.tscn")
	return true

# ------------------------------------------------------------------ pausing
func _toggle_pause() -> void:
	if _paused != null:
		_paused.queue_free()
		_paused = null
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_paused = CanvasLayer.new()
	_paused.layer = 40
	_paused.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_paused)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.1, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paused.add_child(dim)
	var panel := PanelContainer.new()
	var sb := UI.box(Color(UI.NAVY, 0.97), 20, Vector2(38, 28))
	sb.border_color = UI.ORANGE
	sb.border_width_top = 7
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(760, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_paused.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(UI.label("PAUSED", 38, UI.ORANGE, UI.title_font))
	var how := UI.label("Mouse steers   |   W / S throttle   |   A / D slide   |   Shift burn   |   Space rolls, and throws shots back\nHold S through a turn to skid round: let go for a kick   |   Left mouse cannons   |   Hold right mouse to lock missiles, let go to fire" if not UI.using_pad else "Left stick steers   |   Right stick slides and throttles   |   L3 burn   |   A or B roll\nRT cannons   |   Hold LT to lock missiles, let go to fire",
		18, UI.CREAM)
	vb.add_child(how)
	GameMenus.build_settings_controls(vb)
	var first: Button = null
	var pairs := GridContainer.new()
	pairs.columns = 2
	pairs.add_theme_constant_override("h_separation", 12)
	pairs.add_theme_constant_override("v_separation", 10)
	vb.add_child(pairs)
	for e in [["Resume", _toggle_pause], ["Photo mode", _photo], ["Let Pip fly this one (skip ahead)" if not data.has("patrol") else "Abandon the patrol", _skip], ["Title screen", _quit]]:
		var b := Button.new()
		b.text = e[0]
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(e[1])
		pairs.add_child(b)
		if first == null:
			first = b
	first.call_deferred("grab_focus")

func _photo() -> void:
	_toggle_pause()
	PhotoMode.start(self, null)

func _skip() -> void:
	_toggle_pause()
	Game.save_settings()
	_skip_now()

func _skip_now() -> void:
	if data.has("patrol"):
		_leave_patrol(0)
	elif state in ["fly", "intro", "dead"]:
		for f in foes:
			f.queue_free()
		foes.clear()
		flash(1.0)
		_enter_lane()

func _quit() -> void:
	Game.save_settings()
	get_tree().paused = false
	Sfx.stop_loops()
	Game.save_game()
	Game.in_menu = true
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _paused == null and state == "fly" and is_inside_tree():
		_toggle_pause()
