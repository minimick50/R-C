extends Node3D
## Seren: the Makers' garden, Episode 9's hub and missions. Floating islands above a sea of cloud, tended
## by porcelain Keepers. Keeper-Warden Lio gives Jax the Lumen Tether; three Bloom Spires must be freed of
## Board siphon clamps to grow the Living Bridge to the Yard, where the Board has landed a harvest ark.
## Past the Yard, the Petal Way of hanging anchors leads to the Heart Garden, where Crane waits in the
## Liquidator. Two side jobs: Bramble's drifting Maker seeds, and Korr's bounty on the Underwriter.

const QuestData := preload("res://scripts/quests.gd")

class Clamp extends Node3D:
	## A Board siphon clamp on a Bloom Spire. The tether rips it off.
	var level: Node
	var spire := 0
	var index := 0
	var attached := true
	func tether_enabled() -> bool:
		return attached
	func tether_point() -> Vector3:
		return global_position + global_basis.z * 0.5
	func tether_pull(by: Node3D) -> void:
		if not attached:
			return
		attached = false
		remove_from_group("tether_pull")
		var from := global_position
		var away := (from - by.global_position)
		away.y = 0.0
		var tw := create_tween()
		tw.tween_property(self, "global_position", from.lerp(by.global_position, 0.25) + Vector3.UP * 1.5, 0.35).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(self, "rotation", rotation + Vector3(1.5, 0.6, 0.9), 0.9)
		tw.tween_property(self, "global_position", from.lerp(by.global_position, 0.4) + Vector3.DOWN * 3.0, 0.4).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			FX.explosion(global_position, 1.0, Color(1.0, 0.7, 0.3))
			visible = false)
		FX.sparks(from, Color(1.0, 0.7, 0.3), 16, 6.0)
		Sfx.play_at("clang", from, 2.0, 0.7)
		level.call("_on_clamp_off", spire, index)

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
var spires: Array = []        # Garden.bloom_spire dictionaries
var clamps: Array = []        # [spire][index] -> Clamp
var pylons: Array[ShieldGenerator] = []
var seeds: Array[Node3D] = []
var anchors: Array[TetherAnchor] = []
var bridge: Node3D
var bridge_body: StaticBody3D
var arena_seal: StaticBody3D
var heart: Dictionary
var liquidator: Liquidator
var crane_npc: NPC
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _motes: CPUParticles3D
var _orb: MeshInstance3D
var _clouds: Array[MeshInstance3D] = []
var _marker_t := 0.0
var _save_t := 0.0
var _safe_t := 0.0
var _safe_pos := Vector3.ZERO
var _recovering := false
var _ui_cooldown := 0.0
var _launching := false
var _respawning := false
var _fight := false
var _area := ""
var _yard_alive: Array = []
var _reinforcements: Array = []
var _t := 0.0
var _seen_isles := {}

func _ready() -> void:
	Game.in_menu = false
	Game.location = "seren"
	Game.markers = markers
	Terrain.height_override = Garden.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("the_garden"):
		Game.start_quest("the_garden", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_terrain()
	_build_scenery()
	_build_landing()
	_build_terrace()
	_build_spires()
	_build_bridge()
	_build_yard()
	_build_heart()
	_build_routes()
	_build_seeds()
	Closeup.seren(self)
	Closeup.seren_rails(self)
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Seren built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("seren")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("seren_intro"):
		_intro()
	else:
		hud.show_area("SEREN")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.55, 0.92)
	sky_mat.sky_horizon_color = Color(0.85, 0.9, 0.98)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.9, 0.92, 0.98)
	sky_mat.ground_horizon_color = Color(0.86, 0.9, 0.98)
	sky_mat.sun_angle_max = 20.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.9, 0.98)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.03
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-48, 30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	add_child(sun)

func _build_terrain() -> void:
	var res := Garden.RES
	var half := Garden.HALF
	var step := half * 2.0 / res
	var n := res + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = Garden.height_at(-half + ix * step, -half + iz * step)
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
			colors[i] = Garden.ground_color(x, z, h, Garden.path_distance(Vector2(x, z)))
			# Steep faces are bare pale rock, banded toward lilac as they drop into the clouds
			var steep := 1.0 - smoothstep(0.45, 0.75, normals[i].y)
			if steep > 0.0:
				var rock := Color(0.74, 0.7, 0.76).lerp(Color(0.62, 0.58, 0.7), clampf((12.0 - h) / 30.0, 0.0, 1.0))
				rock = rock.darkened(0.08 * (0.5 + 0.5 * sin(h * 1.3)))
				colors[i] = colors[i].lerp(rock, steep)
	# Only the islands are meshed: a cell whose corners are all open sky is left out
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	var void_top := Garden.VOID_H + 0.5
	for iz in res:
		for ix in res:
			var a := iz * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			if heights[a] < void_top and heights[b] < void_top and heights[c] < void_top and heights[d] < void_top:
				continue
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
	Surf.ground(mat, "seren")
	GroundCover.add_to(self, "seren", Garden.path_distance)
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

func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	# The cloud sea: an opaque floor and two drifting translucent layers above it
	var floor_mat := Build.plain(Color(0.95, 0.96, 1.0), 1.0)
	floor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sea := Build.box(self, Vector3(1600, 0.2, 1600), floor_mat, Vector3(0, Garden.CLOUD_Y - 3.0, 0))
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 2:
		var cm := Build.plain(Color(1.0, 1.0, 1.0, 0.45 - k * 0.15), 1.0)
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var layer := Build.box(self, Vector3(1600, 0.1, 1600), cm, Vector3(0, Garden.CLOUD_Y - 1.5 + k * 1.8, 0))
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cloud banks: soft white heaps rolling on the sea
	for i in 90:
		var a := rng.randf() * TAU
		var r := rng.randf_range(20.0, 520.0)
		var cp := Vector3(cos(a) * r, Garden.CLOUD_Y + rng.randf_range(-1.0, 1.5), sin(a) * r)
		if Garden.isle_at(Vector2(cp.x, cp.z)) != "":
			continue
		var cm2 := Build.plain(Color(1.0, 1.0, 1.0), 1.0)
		cm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var heap := Build.sphere(self, rng.randf_range(6.0, 18.0), cm2, cp, Vector3(1.6, 0.45, 1.2), 10)
		heap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clouds.append(heap)
	# Far islands on the horizon, and two pale moons
	var roots := []
	var trees := []
	for i in 22:
		var a2 := i * TAU / 22.0 + rng.randf_range(-0.1, 0.1)
		var r2 := rng.randf_range(300.0, 480.0)
		var base := Vector3(cos(a2) * r2, rng.randf_range(-6.0, 30.0), sin(a2) * r2)
		var rad := rng.randf_range(10.0, 30.0)
		# A peak hung upside down, a green top, and a few trees on it
		var sy := rad * rng.randf_range(0.032, 0.05)
		roots.append(Transform3D(Basis(Vector3.RIGHT, PI).rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rad / 20.0, sy, rad / 20.0)), base - Vector3(0, 5.2 * sy + 0.4, 0)))
		var cap := Build.sphere(self, rad * 1.02, Build.mat(Color(0.3, 0.58, 0.4), 0.95, 0.0, 0.0, "leaf"), base, Vector3(1, 0.14, 1), 28)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in rng.randi_range(4, 8):
			var o := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.1, 0.72) * rad
			trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), base + Vector3(o.x, rad * 0.14 * sqrt(1.0 - pow(o.length() / rad, 2.0)) - 0.6, o.y)))
	Foliage.scatter(self, Cliffs.model("peak"), roots, Cliffs.rock("seren", Color(0.66, 0.63, 0.74), "cliff"), [], false)
	Foliage.scatter(self, Foliage.plant("canopy"), trees, Foliage.tinted(Color(0.7, 1.25, 1.15)), [], false)
	for m in [[Vector3(-380, 260, -560), 46.0, Color(0.95, 0.95, 1.0)], [Vector3(300, 180, -620), 22.0, Color(0.95, 0.85, 0.9)]]:
		var moon := Build.sphere(self, m[1], Build.glow(m[2], 0.5), m[0], Vector3.ONE, 20)
		moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Undersides: a hanging root of rock under every island, so they read as floating
	var unders := []
	for isl in Garden.ISLES:
		var c: Vector2 = isl[1]
		var r3: float = isl[2]
		unders.append(Transform3D(Basis(Vector3.RIGHT, PI).rotated(Vector3.UP, r3).scaled(Vector3(r3 * 0.85 / 20.0, 0.85, r3 * 0.85 / 20.0)), Vector3(c.x, -8.0, c.y)))
	Foliage.scatter(self, Cliffs.model("peak"), unders, Cliffs.rock("seren", Color(0.62, 0.58, 0.68), "cliff"), [], false)
	# Light-motes drifting up off the garden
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
	_motes.gravity = Vector3(0.1, 0.08, 0)
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	_motes.mesh = q
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emat.albedo_color = Color(0.6, 1.0, 0.85)
	_motes.material_override = emat
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	# Trees, blooms and rocks on every big island
	var rock_body := StaticBody3D.new()
	add_child(rock_body)
	for i in 420:
		var x := rng.randf_range(-185, 185)
		var z := rng.randf_range(-185, 185)
		var id := Garden.isle_at(Vector2(x, z))
		if id == "" or id.begins_with("seed") or id.begins_with("chime") or not _clear_ground(x, z, id):
			continue
		var roll := rng.randf()
		if roll < 0.3 and id != "yard":
			Garden.lumen_tree(self, Garden.point(x, z, -0.2), rng.randf_range(0.8, 1.4), rng)
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.35
			cyl.height = 6.0
			cs.shape = cyl
			cs.position = Garden.point(x, z, 3.0)
			rock_body.add_child(cs)
		elif roll < 0.75 and id != "yard":
			Garden.blooms(self, Garden.point(x, z), rng.randf_range(0.8, 1.5), rng)
		elif roll < 0.85:
			var s := rng.randf_range(0.5, 1.4)
			Build.sphere(self, s, Garden.m_stone(), Garden.point(x, z, -s * 0.3), Vector3(1.3, 0.8, 1.0), 6)
	# Waterfalls spilling off the big islands
	for w in [["terrace", Vector2(-1, 1)], ["terrace", Vector2(-0.3, 1)], ["landing", Vector2(-1, 0.3)], ["heart", Vector2(-1, -0.4)], ["heart", Vector2(1, -0.6)], ["yard", Vector2(0.2, 1)]]:
		var c2 := Garden.isle_centre(w[0])
		var dir: Vector2 = (w[1] as Vector2).normalized()
		var lip := c2 + dir * (Garden.isle_radius(w[0]) - 2.0)
		Garden.waterfall(self, Garden.point(lip.x, lip.y, -0.3), dir, 4.0)

func _clear_ground(x: float, z: float, id: String) -> bool:
	var p := Vector2(x, z)
	if Garden.path_distance(p) < 3.5 or Garden.in_flat(p, 2.0):
		return false
	if p.distance_to(Garden.isle_centre(id)) > Garden.isle_radius(id) - 4.0:
		return false
	for c in Garden.PYLONS:
		if p.distance_to(c) < 6.0:
			return false
	if p.distance_to(Garden.ARK) < 14.0:
		return false
	for s in Garden.SPIRES:
		if p.distance_to(Garden.isle_centre(s)) < 6.0:
			return false
	if _near_route(p):
		return false
	return true

func _near_route(p: Vector2) -> bool:
	## Keeps trees off the island rims where the tether routes start.
	for r in _route_list():
		for id in [r[0], r[1]]:
			var other: String = r[1] if id == r[0] else r[0]
			var rp := Garden.rim(id, Garden.isle_centre(other), 5.0)
			if p.distance_to(rp) < 6.0:
				return true
	return false

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

func _gp(id: String, dx: float, dz: float, lift := 0.0) -> Vector3:
	var c := Garden.isle_centre(id)
	return Garden.point(c.x + dx, c.y + dz, lift)

# ================================================================== places
func _build_landing() -> void:
	var lp := _gp("landing", 0, 0)
	ship_root = Structures.ship(self, lp + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5, func(): return not Game.flags.has("kestrel_heart"))
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0, func(): return not Game.flags.has("kestrel_heart"))
	# The Verdict hangs off the landing's edge on its thrusters
	korr_ship = Tidelands.frigate(self, Vector3(-112.0, 9.0, 158.0), deg_to_rad(-30.0), 0.42)
	Build.label(korr_ship, "THE VERDICT", Vector3(0, 13.0, 0), Color(0.95, 0.75, 0.3), 90)
	Garden.arch(self, _gp("landing", 18.0, -2.0), 80.0, 5.0, 6.0)
	# The stone bridge to the Keepers' terrace
	_stone_bridge(Vector2(-112, 127.5), Vector2(-76, 119.5), 4.2)
	_marker("terrace", _gp("terrace", -22.0, 1.0, 1.0))

func _stone_bridge(a: Vector2, b: Vector2, w: float) -> void:
	var ha := Garden.height_at(a.x, a.y)
	var hb := Garden.height_at(b.x, b.y)
	var dir := (b - a)
	var length := dir.length()
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	var segs := int(length / 3.0)
	for k in segs:
		var t0 := float(k) / segs
		var t1 := float(k + 1) / segs
		var p0 := a.lerp(b, t0)
		var p1 := a.lerp(b, t1)
		var h0 := lerpf(ha, hb, t0) - 0.25
		var h1 := lerpf(ha, hb, t1) - 0.25
		var mid := Vector3((p0.x + p1.x) * 0.5, (h0 + h1) * 0.5, (p0.y + p1.y) * 0.5)
		var pitch := rad_to_deg(atan2(h1 - h0, length / segs))
		Build.solid_box(self, Vector3(w, 0.5, length / segs + 0.15), Garden.m_stone(), mid, Vector3(-pitch, yaw, 0))
		for side in [-1, 1]:
			var off: Vector3 = Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw))) * (w * 0.5 - 0.15) * side
			Build.solid_box(self, Vector3(0.3, 0.8, length / segs + 0.15), Garden.m_porcelain(), mid + off + Vector3(0, 0.55, 0), Vector3(-pitch, yaw, 0))
		if k % 3 == 0:
			for side2 in [-1, 1]:
				var off2: Vector3 = Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw))) * (w * 0.5 - 0.15) * side2
				var lamp := Build.sphere(self, 0.22, Garden.m_teal_glow(2.6), mid + off2 + Vector3(0, 1.15, 0), Vector3.ONE, 8)
				lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _tc(dx: float, dz: float, lift := 0.0) -> Vector3:
	return _gp("terrace", dx, dz, lift)

func _build_terrace() -> void:
	var c := Garden.isle_centre("terrace")
	var domes := [
		["lio", -15.0, 14.0, 4.6, "WARDEN'S DOME"],
		["bramble", 10.0, 18.0, 4.0, "BRAMBLE'S WORKSHOP"],
		["home1", -22.0, -8.0, 3.0, ""],
		["home2", 18.0, -3.0, 3.0, ""],
		["home3", 0.0, -24.0, 3.2, ""],
	]
	for d in domes:
		var dx: float = d[1]
		var dz: float = d[2]
		doors[d[0]] = Garden.dome(self, _tc(dx, dz, -0.2), atan2(-dx, -dz), d[3], d[4])
	# The Keepers' fountain at the heart of the terrace
	var f := _tc(0, 0)
	var basin := StaticBody3D.new()
	add_child(basin)
	basin.global_position = f
	Models.place(basin, "makers/fountain")
	var water := Build.cyl(basin, 3.0, 0.1, Build.mat(Color(0.6, 0.88, 1.0, 0.7), 0.05, 0.2), Vector3(0, 0.62, 0), Vector3.ZERO, -1.0, 18)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Water spilling from the upper bowl
	var spill := CPUParticles3D.new()
	spill.amount = 70
	spill.lifetime = 0.85
	spill.preprocess = 1.0
	spill.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	spill.emission_ring_axis = Vector3.UP
	spill.emission_ring_radius = 1.2
	spill.emission_ring_inner_radius = 1.1
	spill.emission_ring_height = 0.05
	spill.position = Vector3(0, 2.5, 0)
	spill.direction = Vector3.UP
	spill.spread = 12.0
	spill.initial_velocity_min = 0.2
	spill.initial_velocity_max = 0.7
	spill.gravity = Vector3(0, -7.0, 0)
	spill.scale_amount_min = 0.6
	spill.scale_amount_max = 1.2
	var drop := QuadMesh.new()
	drop.size = Vector2(0.09, 0.16)
	spill.mesh = drop
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wet.albedo_color = Color(0.85, 0.97, 1.0, 0.75)
	spill.material_override = wet
	spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	basin.add_child(spill)
	var orb := Build.sphere(basin, 0.32, Garden.m_teal_glow(3.0), Vector3(0, 3.2, 0), Vector3.ONE, 12)
	_orb = orb
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(basin, Vector3(0, 3.4, 0), Color(0.5, 1.0, 0.85), 1.6, 14.0)
	Build.collider_cyl(basin, 3.4, 0.8, Vector3(0, 0.4, 0))
	Build.label(self, "THE KEEPERS' TERRACE", f + Vector3(0, 6.0, 0), Color(0.7, 1.0, 0.9), 64)
	_marker("terrace_square", f + Vector3.UP)
	for a in [[Vector2(-30, 3), 90.0], [Vector2(20, 14), 60.0], [Vector2(12, -14), 135.0]]:
		var ap: Vector2 = a[0]
		Garden.arch(self, _tc(ap.x, ap.y), a[1])
	# Keeper lamps along the paths
	var rng := RandomNumberGenerator.new()
	rng.seed = 9292
	for i in 10:
		var ang := i * TAU / 10.0 + 0.2
		var lp := c + Vector2(cos(ang), sin(ang)) * 9.0
		if Garden.path_distance(lp) < 2.5:
			continue
		var post := Garden.point(lp.x, lp.y)
		Models.place(self, "makers/lamp", post, rad_to_deg(-ang), 1.0)

func _build_spires() -> void:
	for i in 3:
		var id: String = Garden.SPIRES[i]
		var sp := Garden.bloom_spire(self, _gp(id, 0, 0, -0.3))
		spires.append(sp)
		var row: Array = []
		for k in 2:
			var cl := Clamp.new()
			cl.level = self
			cl.spire = i
			cl.index = k
			add_child(cl)
			var ang := k * PI + i * 0.9
			var r := 1.45 - k * 0.15
			var h := 3.4 + k * 4.2
			var root: Node3D = sp["root"]
			cl.global_position = root.global_position + Vector3(sin(ang) * r, h, cos(ang) * r)
			cl.rotation.y = ang
			var model := Garden.siphon_clamp(cl, cl.global_position, 0.0)
			model.rotation = Vector3.ZERO
			model.position = Vector3.ZERO
			# A cable from the clamp down to a little Board pump by the spire's foot
			var pump := Vector3(sin(ang) * 3.0, 0.0, cos(ang) * 3.0) + root.global_position
			pump.y = Garden.height_at(pump.x, pump.z)
			Build.box(self, Vector3(1.0, 0.8, 1.0), Garden.m_krell(), pump + Vector3(0, 0.4, 0))
			cl.add_to_group("tether_pull")
			row.append(cl)
		clamps.append(row)
		var idx := i
		Interactable.create(self, (sp["root"] as Node3D).global_position + Vector3(0, 0.8, 3.8), "Wake the Bloom Spire", func(): _wake_spire(idx, true), 3.2, func():
			return Game.flags.has("tether") and not Game.flags.has("spire_%d" % idx) and _clamps_left(idx) == 0)
		Build.label(self, ["EAST BLOOM SPIRE", "SOUTH BLOOM SPIRE", "WEST BLOOM SPIRE"][i], (sp["root"] as Node3D).global_position + Vector3(0, 19.5, 0), Color(0.7, 1.0, 0.9), 56)
	_marker("spire", (spires[0]["root"] as Node3D).global_position + Vector3.UP * 17.0)

func _clamps_left(i: int) -> int:
	var n := 0
	for cl in clamps[i]:
		if (cl as Clamp).attached:
			n += 1
	return n

func _wake_spire(i: int, animate: bool) -> void:
	var sp: Dictionary = spires[i]
	if animate:
		Game.flags["spire_%d" % i] = true
	for pv in sp["bud"]:
		var p3 := pv as Node3D
		if animate:
			var tw := p3.create_tween()
			tw.tween_property(p3, "rotation:x", -0.9, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			p3.rotation.x = -0.9
	(sp["core"] as MeshInstance3D).material_override = Build.glow(Color(0.5, 1.0, 0.85), 4.0)
	var beam: MeshInstance3D = sp["beam"]
	beam.visible = true
	if animate:
		beam.scale = Vector3(1, 0.01, 1)
		var tw2 := beam.create_tween()
		tw2.tween_property(beam, "scale", Vector3.ONE, 2.0).set_trans(Tween.TRANS_SINE)
		var root: Node3D = sp["root"]
		FX.flash(root.global_position + Vector3.UP * 14.0, Color(0.5, 1.0, 0.85), 8.0, 0.6)
		FX.ring(root.global_position + Vector3.UP * 0.3, Color(0.5, 1.0, 0.85), 12.0, 0.7)
		Sfx.play("crystal", 2.0, 0.6)
		Sfx.play("objective")
		var have := 0
		for k in 3:
			if Game.flags.has("spire_%d" % k):
				have += 1
		if Game.at_stage("bloom_spires", 0):
			Game.add_quest_counter("bloom_spires")
		Game.notify.emit("Bloom Spire woken  (%d / 3)" % have, Color(0.5, 1.0, 0.85))
		if have >= 3:
			_grow_bridge(true)
			Game.say("Lio", "(over the Keeper chorus) All three spires sing! The Living Bridge remembers itself. Courier, the way to the Yard is open.")
		else:
			Game.say("Pip", ["One spire awake! Look at it go. Two more.", "Two! The whole garden's humming. One left."][have - 1])

func _build_bridge() -> void:
	## The Living Bridge: a road of woven roots and leaf from the terrace to the Yard. It grows back
	## once all three Bloom Spires are awake.
	bridge = Node3D.new()
	add_child(bridge)
	bridge_body = StaticBody3D.new()
	bridge.add_child(bridge_body)
	var a := Vector2(-32, 102)
	var b := Vector2(28, 42)
	var ha := Garden.height_at(a.x, a.y)
	var hb := Garden.height_at(b.x, b.y)
	var dir := b - a
	var length := dir.length()
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	var segs := int(length / 3.0)
	var bark := Garden.m_bark()
	var leaf := Garden.m_leaf()
	var side_v := Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw)))
	for k in segs:
		var t0 := float(k) / segs
		var t1 := float(k + 1) / segs
		var p0 := a.lerp(b, t0)
		var p1 := a.lerp(b, t1)
		var h0 := lerpf(ha, hb, t0) - 0.25 - sin(PI * t0) * 2.0
		var h1 := lerpf(ha, hb, t1) - 0.25 - sin(PI * t1) * 2.0
		var mid := Vector3((p0.x + p1.x) * 0.5, (h0 + h1) * 0.5, (p0.y + p1.y) * 0.5)
		var pitch := rad_to_deg(atan2(h1 - h0, length / segs))
		var seg := Build.pivot(bridge, mid, Vector3(-pitch, yaw, 0))
		seg.name = "Seg%d" % k
		Build.box(seg, Vector3(4.4, 0.5, length / segs + 0.15), bark, Vector3.ZERO)
		for side in [-1, 1]:
			Build.cyl(seg, 0.22, length / segs + 0.3, bark, Vector3(2.3 * side, 0.6, 0), Vector3(90, 0, 0), -1.0, 6)
			if k % 2 == 0:
				Build.sphere(seg, 0.6, leaf, Vector3(2.3 * side, 0.9, 0), Vector3(1, 0.6, 1.4), 6)
			if k % 4 == 1:
				var bulb := Build.sphere(seg, 0.2, Garden.m_teal_glow(3.0), Vector3(2.3 * side, 1.5, 0), Vector3.ONE, 6)
				bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.collider_box(bridge_body, Vector3(4.4, 0.5, length / segs + 0.15), mid, Vector3(-pitch, yaw, 0))
		for side2 in [-1, 1]:
			Build.collider_box(bridge_body, Vector3(0.4, 1.4, length / segs + 0.15), mid + side_v * 2.3 * side2 + Vector3(0, 0.7, 0), Vector3(-pitch, yaw, 0))
	Build.label(self, "THE LIVING BRIDGE", Garden.point(a.x, a.y, 5.0), Color(0.7, 1.0, 0.9), 56)
	_marker("bridge", Garden.point(a.x, a.y, 1.0))
	_grow_bridge(false)

func _grow_bridge(animate: bool) -> void:
	var grown := Game.flags.has("spire_0") and Game.flags.has("spire_1") and Game.flags.has("spire_2")
	bridge_body.collision_layer = 1 if grown else 0
	if not grown:
		for s in bridge.get_children():
			if s is Node3D and s != bridge_body:
				(s as Node3D).visible = false
		return
	var k := 0
	for s in bridge.get_children():
		if not (s is Node3D) or s == bridge_body:
			continue
		var seg := s as Node3D
		seg.visible = true
		if animate:
			seg.scale = Vector3(0.05, 0.05, 0.05)
			var tw := seg.create_tween()
			tw.tween_interval(k * 0.06)
			tw.tween_property(seg, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		k += 1
	if animate:
		Sfx.play("crystal", 0.0, 0.8)

func _yd(dx: float, dz: float, lift := 0.0) -> Vector3:
	return _gp("yard", dx, dz, lift)

func _build_yard() -> void:
	# The Board's harvest ark, its prefabs and crates, scorching the Maker lawn
	var ark := Garden.ARK
	Foundry.pad(self, Garden.point(ark.x, ark.y), 8.0)
	Foundry.dropship(self, Garden.point(ark.x, ark.y, 0.3), deg_to_rad(-30.0), 1.5)
	Build.label(self, "KRELL BOARD HARVEST ARK 3", Garden.point(ark.x, ark.y, 13.0), Color(1.0, 0.8, 0.3), 64)
	Twilight.prefab(self, _yd(-14, -12), deg_to_rad(20.0), Vector3(9, 5, 6), "ACQUISITIONS")
	Twilight.prefab(self, _yd(-18, 8), deg_to_rad(-10.0), Vector3(6, 4, 5), "")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9494
	for i in 10:
		var a := rng.randf() * TAU
		var r := rng.randf_range(8.0, 22.0)
		var cp := Vector2(Garden.isle_centre("yard").x + cos(a) * r, Garden.isle_centre("yard").y + sin(a) * r)
		if cp.distance_to(ark) < 10.0 or Garden.path_distance(cp) < 3.0:
			continue
		Tidelands.crate(self, Garden.point(cp.x, cp.y), rng.randf() * 90.0)
	for side in [-1, 1]:
		Glacier.floodlight(self, _yd(side * 18.0, 16.0), PI)
	# The harvest pylons, piping the garden's light into the ark
	for i in 3:
		var c: Vector2 = Garden.PYLONS[i]
		var base := Garden.point(c.x, c.y)
		Build.cyl(self, 0.5, 12.0, Garden.m_steel(), base + Vector3(0, 6.0, -2.5))
		var tank := Build.cyl(self, 1.1, 2.6, Build.glow(Color(0.5, 1.0, 0.85, 0.8), 1.8), base + Vector3(0, 12.0, -2.5), Vector3.ZERO, -1.0, 12)
		tank.name = "Tank%d" % i
		tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.torus(self, 1.1, 1.3, Garden.m_krell(), base + Vector3(0, 13.3, -2.5))
		Build.label(self, "HARVEST PYLON %d" % (i + 1), base + Vector3(0, 15.5, -2.5), Color(1.0, 0.8, 0.3), 44)
		var g := ShieldGenerator.new()
		g.label_text = "HARVEST PYLON"
		g.max_hp = 320.0
		g.hp = 320.0
		add_child(g)
		g.global_position = base + Vector3(0, 0, 1.0)
		var idx := i
		g.destroyed.connect(func(_g): _on_pylon_down(idx))
		pylons.append(g)
	_marker("pylon", pylons[0].global_position + Vector3.UP * 4.0)
	_marker("yard_ark", Garden.point(ark.x, ark.y, 2.0))
	_marker("yard", _yd(0, 0, 1.0))

func _hz(lift := 0.0) -> Vector3:
	return _gp("heart", 0, 0, lift)

func _build_heart() -> void:
	var c := _hz()
	heart = Garden.heart_tree(self, Garden.point(c.x, c.z - 31.0, -0.5))
	Build.label(self, "THE HEARTSEED", (heart["root"] as Node3D).global_position + Vector3(0, 46.0, 0), Color(0.75, 1.0, 0.9), 120)
	Build.torus(self, Garden.ARENA_R - 0.6, Garden.ARENA_R, Garden.m_gold(), c + Vector3(0, 0.05, 0))
	# A low porcelain rail round the garden, with one gap where the Petal Way lands
	var entry := _entry_angle()
	var rail := StaticBody3D.new()
	add_child(rail)
	var r := Garden.ARENA_R + 1.6
	for k in 64:
		var a := k * TAU / 64.0
		var diff := absf(wrapf(a - entry, -PI, PI))
		if diff < 0.2:
			continue
		var p := c + Vector3(sin(a) * r, 0, cos(a) * r)
		p.y = Garden.height_at(p.x, p.z)
		Build.box(rail, Vector3(0.35, 1.1, r * TAU / 64.0 + 0.1), Garden.m_porcelain(), p + Vector3(0, 0.55, 0), Vector3(0, rad_to_deg(a) + 90.0, 0))
		if k % 4 == 0:
			Build.box(rail, Vector3(0.5, 1.5, 0.5), Garden.m_gold(), p + Vector3(0, 0.75, 0))
		Build.collider_box(rail, Vector3(0.6, 2.4, r * TAU / 64.0 + 0.2), p + Vector3(0, 1.2, 0), Vector3(0, rad_to_deg(a) + 90.0, 0))
	# The gap is sealed with Board hardlight while Crane fights
	arena_seal = StaticBody3D.new()
	add_child(arena_seal)
	var gp := c + Vector3(sin(entry) * r, 0, cos(entry) * r)
	gp.y = Garden.height_at(gp.x, gp.z)
	arena_seal.global_position = gp
	arena_seal.rotation.y = entry + PI * 0.5
	var sm := Build.box(arena_seal, Vector3(13.0, 7.0, 0.3), Build.glow(Color(1.0, 0.8, 0.3, 0.4), 1.6), Vector3(0, 3.5, 0))
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(arena_seal, Vector3(13.0, 9.0, 1.0), Vector3(0, 4.5, 0))
	_set_seal(false)
	# A landing pad on the garden's south side, where the Kestrel comes in after the fight
	var pad := _heart_pad()
	Build.cyl(self, 6.0, 0.3, Garden.m_stone(), pad + Vector3(0, 0.1, 0), Vector3.ZERO, -1.0, 20)
	Build.torus(self, 5.6, 6.0, Garden.m_gold(), pad + Vector3(0, 0.27, 0))
	_build_heart_hatch()
	_marker("heart", c + Vector3(sin(entry) * (Garden.ARENA_R - 3.0), 1.0, cos(entry) * (Garden.ARENA_R - 3.0)))
	_marker("heart_tree", (heart["root"] as Node3D).global_position + Vector3(0, 6.0, 6.0))

func _entry_angle() -> float:
	var d := Garden.isle_centre("yard") - Garden.isle_centre("heart")
	return atan2(d.x, d.y)

func _heart_pad() -> Vector3:
	var c := _hz()
	return Garden.point(c.x - 16.0, c.z + 14.0)

func _set_seal(on: bool) -> void:
	arena_seal.visible = on
	arena_seal.collision_layer = 1 if on else 0

func _light_heart(animate: bool) -> void:
	var seed_core: MeshInstance3D = heart["seed"]
	seed_core.material_override = Build.glow(Color(0.6, 1.0, 0.85), 4.0)
	var k := 0
	for l in heart["lights"]:
		var b := l as MeshInstance3D
		var col: Color = [Color(0.5, 1.0, 0.85), Color(1.0, 0.85, 0.5), Color(0.8, 0.7, 1.0)][k % 3]
		if animate:
			var tw := b.create_tween()
			tw.tween_interval(k * 0.12)
			tw.tween_callback(func(): b.material_override = Build.glow(col, 4.0))
		else:
			b.material_override = Build.glow(col, 4.0)
		k += 1
	if animate:
		var root: Node3D = heart["root"]
		FX.flash(root.global_position + Vector3.UP * 8.0, Color(0.6, 1.0, 0.85), 18.0, 0.9)
		FX.ring(root.global_position + Vector3.UP * 0.3, Color(0.6, 1.0, 0.85), 30.0, 1.2)
		Sfx.play("crystal", 6.0, 0.4)
	Build.light(heart["root"], Vector3(0, 10.0, 0), Color(0.6, 1.0, 0.85), 3.0, 30.0)

# ================================================================== tether routes
func _route_list() -> Array:
	## [from isle, to isle, hanging anchors between, route needs]
	return [
		["terrace", "spire_east", 0, ""],
		["terrace", "spire_south", 1, ""],
		["landing", "spire_west", 2, ""],
		["yard", "heart", 4, "heart"],
		["yard", "underwriter", 2, ""],
		["landing", "seed_0", 0, ""],
		["spire_east", "seed_1", 1, ""],
		["landing", "seed_2", 0, ""],
		["yard", "seed_3", 0, ""],
		["yard", "choir", 3, ""],
	]

func _build_routes() -> void:
	var petal: Array = []
	for r in _route_list():
		var a_id: String = r[0]
		var b_id: String = r[1]
		var hangs: int = r[2]
		var a := Garden.isle_centre(a_id)
		var b := Garden.isle_centre(b_id)
		var dir := (b - a).normalized()
		var edge_a := a + dir * Garden.isle_radius(a_id)
		var edge_b := b - dir * Garden.isle_radius(b_id)
		var ha := Garden.isle_height(a_id)
		var hb := Garden.isle_height(b_id)
		var check := Callable()
		if r[3] == "heart":
			check = func(): return Game.quests.has("the_heartseed")
		var inset_b := 2.5 if b_id.begins_with("seed") else 5.0
		var ends := [Garden.rim(a_id, b, 5.0), Garden.rim(b_id, a, inset_b)]
		for e in ends:
			var ep: Vector2 = e
			var an := _anchor(Garden.point(ep.x, ep.y, 3.3), false, check)
			if r[3] == "heart":
				petal.append(an)
		for k in hangs:
			var t := float(k + 1) / float(hangs + 1)
			var hp := edge_a.lerp(edge_b, t)
			var an2 := _anchor(Vector3(hp.x, lerpf(ha, hb, t) + 4.5, hp.y), true, check)
			if r[3] == "heart":
				petal.append(an2)
	# seed_4 hangs off the Petal Way: its anchor is reached from the third petal
	var p3: Vector3 = (petal[4] as Node3D).global_position
	var s4p := Garden.rim("seed_4", Vector2(p3.x, p3.z), 2.5)
	_anchor(Garden.point(s4p.x, s4p.y, 3.3), false, Callable())
	_marker("petal_way", (petal[0] as Node3D).global_position + Vector3.UP * 1.5)
	Build.label(self, "THE PETAL WAY", (petal[0] as Node3D).global_position + Vector3(0, 3.0, 0), Color(0.7, 1.0, 0.9), 56)

func _anchor(pos: Vector3, hang: bool, check: Callable) -> TetherAnchor:
	var an := TetherAnchor.new()
	an.hang = hang
	an.enabled_check = check
	add_child(an)
	an.global_position = pos
	anchors.append(an)
	return an

func _build_seeds() -> void:
	for i in 5:
		var id: String = Garden.SEEDS[i]
		var root := Garden.seed_pod(self, _gp(id, 0, 0, -0.1))
		seeds.append(root)
		var idx := i
		Interactable.create(self, root.global_position + Vector3.UP * 0.8, "Take the Maker seed", func(): _take_seed(idx), 2.6, func():
			return Game.at_stage("seedkeeping", 0) and not Game.flags.has("seed_%d" % idx))
	_marker("maker_seed", seeds[0].global_position + Vector3.UP * 2.5)

# ================================================================== people
func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _keeper_style(accent: Color, s := 1.0) -> Dictionary:
	var porcelain := Color(0.93, 0.92, 0.88)
	return _style(porcelain, porcelain, "bald", porcelain, accent, Color(0.85, 0.84, 0.8),
		{"hat": "helmet", "helmet_color": Color(0.35, 0.85, 0.75), "visor": Color(0.5, 1.0, 0.9), "boots": Color(0.85, 0.72, 0.4), "gloves": Color(0.9, 0.75, 0.45), "glow": true, "scale": s})

func _korr_style() -> Dictionary:
	return _style(Color(0.72, 0.55, 0.45), Color(0.6, 0.6, 0.62), "short", Color(0.16, 0.17, 0.2), Color(0.08, 0.08, 0.1), Color(0.14, 0.15, 0.18), {"pauldrons": true, "plate": Color(0.95, 0.72, 0.15), "stubble": true, "scale": 1.2})

func _door_npc(key: String, side := 2.2) -> Array:
	var door: Vector3 = doors[key]
	var c := _tc(0, 0)
	var out := (c - door)
	out.y = 0
	out = out.normalized()
	var p := door + out.cross(Vector3.UP) * side + out * 0.3
	p.y = Garden.height_at(p.x, p.z)
	return [p, rad_to_deg(atan2(out.x, out.z))]

func _build_npcs() -> void:
	var at: Array
	at = _door_npc("lio", 2.8)
	npcs["lio"] = NPC.create(self, "lio", "Keeper-Warden Lio", "Warden of the Garden", at[0], at[1], _keeper_style(Color(0.92, 0.74, 0.38), 1.12), _talk_lio)
	at = _door_npc("bramble", 2.4)
	npcs["bramble"] = NPC.create(self, "bramble", "Bramble", "Keeper tinker", at[0], at[1], _keeper_style(Color(0.4, 0.8, 0.95), 0.92), _talk_bramble)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", ship_root.global_position + Vector3(4, 0, -6), 180.0,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	npcs["korr"] = NPC.create(self, "korr", "Silas Korr", "Ex-Krell", _gp("landing", 12.0, 14.0), 200.0, _korr_style(), _talk_korr)
	for id in ["lio", "bramble", "ilsa", "korr"]:
		markers["npc_" + id] = npcs[id]
	npcs["lio"].marker_check = func():
		if Game.at_stage("the_garden", 1): return "!"
		if Game.at_stage("bloom_spires", 1): return "?"
		return ""
	npcs["bramble"].marker_check = func():
		if Game.is_quest_done("the_garden") and not Game.quests.has("seedkeeping"): return "!"
		if Game.at_stage("seedkeeping", 1): return "?"
		return ""
	npcs["korr"].marker_check = func():
		if Game.at_stage("hostile_acquisition", 2): return "!"
		if Game.is_quest_done("hostile_acquisition") and not Game.quests.has("underwriter"): return "!"
		if Game.at_stage("underwriter", 1): return "?"
		return ""
	npcs["ilsa"].marker_check = func(): return "!" if Game.at_stage("the_heartseed", 2) else ""
	var folk := [
		["Keeper Ash", Color(0.85, 0.55, 0.65), -6.0, 8.0, "Three hundred thousand days we have tended the garden. You are the first visitor. Please, look at everything."],
		["Keeper Fen", Color(0.55, 0.8, 0.55), 6.0, -6.0, "The Board men stepped on the south blooms. On purpose. I have replanted them. I will replant them again."],
		["Keeper Rue", Color(0.7, 0.65, 0.95), 8.0, 6.0, "Do couriers need watering? I can water you. I am very good at it."],
		["Keeper Sorrel", Color(0.95, 0.8, 0.45), -8.0, -5.0, "The Makers sleep in the Heartseed. We wind the spires so the light keeps them warm. That is the job. It is a good job."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[4]
		var npc := NPC.create(self, nm.to_lower().replace(" ", "_"), nm, "Keeper", _tc(f[2], f[3]), randf() * 360.0, _keeper_style(f[1], 0.95), func():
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
		"terrace":
			var at := _door_npc("lio", -2.8)
			_move_npc("ilsa", at[0], at[1])
		"yard":
			_move_npc("ilsa", _yd(-22.0, -26.0), 220.0)
		"heart":
			var root: Node3D = heart["root"]
			_move_npc("ilsa", Garden.point(root.global_position.x + 4.0, root.global_position.z + 9.0), 180.0)
		_:
			_move_npc("ilsa", ship_root.global_position + Vector3(4, 0, -6), 180.0)

func _korr_at(where: String) -> void:
	match where:
		"yard":
			_move_npc("korr", _yd(-16.0, -22.0), 220.0)
		"heart":
			var root: Node3D = heart["root"]
			_move_npc("korr", Garden.point(root.global_position.x - 5.0, root.global_position.z + 10.0), 160.0)
		_:
			_move_npc("korr", _gp("landing", 12.0, 14.0), 200.0)

# ================================================================== enemies and pickups
func _build_enemies() -> void:
	var packs := [
		# The spires: Board work crews guarding the siphons
		["bulwark", "spire_east", Vector2(-4, 5), false], ["trooper", "spire_east", Vector2(5, -3), false],
		["bulwark", "spire_south", Vector2(4, 5), false], ["trooper", "spire_south", Vector2(-5, 2), false], ["hornet", "spire_south", Vector2(0, -5), false],
		["bulwark", "spire_west", Vector2(-3, -5), true], ["trooper", "spire_west", Vector2(5, 3), false],
		# Board patrols out on the far isles
		["hornet", "landing", Vector2(-14, -14), false],
		["trooper", "heart", Vector2(-20, 16), false], ["bulwark", "heart", Vector2(14, 22), false],
	]
	for s in packs:
		var off: Vector2 = s[2]
		var lift := 4.0 if s[0] == "hornet" else 0.4
		var e := Enemy.create(s[0], _gp(s[1], off.x, off.y, lift), s[3], "Board Foreman Odell" if s[3] else "")
		e.aggro_range = 16.0
		add_child(e)
	if not Game.flags.has("underwriter_dead"):
		var u := Enemy.create("trooper", _gp("underwriter", 0, 0, 0.6), true, "The Underwriter")
		u.max_hp *= 2.8
		u.hp = u.max_hp
		u.scale = Vector3.ONE * 1.2
		u.aggro_range = 20.0
		add_child(u)
		u.defeated.connect(_on_underwriter_down)
		markers["underwriter"] = u
		for o in [[Vector2(-5, 4), "bulwark"], [Vector2(5, 4), "aegis"], [Vector2(0, -6), "hornet"]]:
			var off2: Vector2 = o[0]
			var g := Enemy.create(o[1], _gp("underwriter", off2.x, off2.y, 0.4 if o[1] != "hornet" else 4.0))
			g.aggro_range = 20.0
			add_child(g)
	if not (Game.is_quest_done("hostile_acquisition") or Game.quest_stage("hostile_acquisition") >= 2 or Game.flags.has("yard_clear")):
		_spawn_garrison()
	var past := Game.is_quest_done("the_heartseed") or Game.quest_stage("the_heartseed") >= 2
	_spawn_liquidator(past)

func _spawn_garrison() -> void:
	var garrison := [
		["trooper", Vector2(-6, -8), false], ["bulwark", Vector2(6, -10), false], ["trooper", Vector2(12, 2), false],
		["aegis", Vector2(-10, 4), false], ["hornet", Vector2(4, 4), false], ["bulwark", Vector2(-4, 12), false],
		["trooper", Vector2(16, 12), false], ["hornet", Vector2(-14, -2), false], ["bruiser", Vector2(10, -16), true],
	]
	_yard_alive.clear()
	for g in garrison:
		var off: Vector2 = g[1]
		var p := Garden.point(Garden.ARK.x + off.x, Garden.ARK.y + off.y, 0.4 if g[0] != "hornet" else 5.0)
		var e := Enemy.create(g[0], p, g[2], "Acquisitions Director Pell" if g[2] else "")
		e.aggro_range = 22.0
		add_child(e)
		e.defeated.connect(_on_yard_enemy_down)
		_yard_alive.append(e)

func _spawn_liquidator(wrecked: bool) -> void:
	liquidator = Liquidator.new()
	liquidator.arena_center = _hz()
	liquidator.floor_y = Garden.isle_height("heart")
	liquidator.arena_radius = Garden.ARENA_R
	add_child(liquidator)
	if wrecked:
		liquidator.rest_wrecked()
		return
	liquidator.defeated.connect(_on_liquidator_defeated)
	liquidator.phase_changed.connect(_on_liquidator_phase)
	liquidator.call_reinforcements.connect(_on_liquidator_reinforcements)
	markers["liquidator"] = _marker("liquidator_spot", liquidator.barge_position())

func _build_pickups() -> void:
	var pads_at := {
		"pad_g_landing": _gp("landing", -6.0, 8.0, 0.6), "pad_g_terrace": _tc(-4.0, 18.0, 0.6),
		"pad_g_yard": _yd(-12.0, -6.0, 0.6), "pad_g_heart": Garden.point((heart["root"] as Node3D).global_position.x + 6.0, (heart["root"] as Node3D).global_position.z + 7.0, 0.6),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	for id in Garden.SPIRES:
		Pickup.place(self, _gp(id, -3.0, -3.0, 0.6), "health", 25)
		Pickup.place(self, _gp(id, 3.0, -4.0, 0.6), "bolts", 4)
	for s in [["terrace", Vector2(14, -14), "bolts"], ["terrace", Vector2(-24, 2), "health"], ["yard", Vector2(-20, 14), "health"], ["yard", Vector2(20, -18), "bolts"],
			["yard", Vector2(-26, -4), "health"], ["underwriter", Vector2(6, -6), "health"], ["landing", Vector2(10, 10), "bolts"]]:
		var off: Vector2 = s[1]
		Pickup.place(self, _gp(s[0], off.x, off.y, 0.6), s[2], 25 if s[2] == "health" else 4)
	for k in 4:
		var a2 := PI * 0.25 + k * TAU / 4.0
		var r := Garden.ARENA_R - 5.0
		var pp := _hz(0.6) + Vector3(sin(a2) * r, 0, cos(a2) * r)
		Pickup.place(self, pp, "health" if k % 2 == 0 else "bolts", 25 if k % 2 == 0 else 4)

func _build_player() -> void:
	player = Player.new()
	var start := _gp("landing", 0.0, -11.0, 0.5)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_g"):
		var cp: Array = Game.flags["checkpoint_g"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	if Game.has_position:
		pos = Game.player_position
		pos.y = maxf(pos.y, Garden.height_at(pos.x, pos.z) + 0.3)
	player.position = pos
	player.rotation.y = checkpoint_yaw if not Game.has_position else PI
	add_child(player)
	player.died.connect(_on_player_died)
	_safe_pos = pos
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
	menus.shop_title = "BRAMBLE'S WORKSHOP"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[markers["terrace"].global_position, 10.0, _on_reach_terrace],
		[markers["yard"].global_position, 30.0, _on_near_yard],
		[markers["heart"].global_position, 8.0, _on_reach_heart],
		[_hz(), 20.0, _on_enter_arena],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := [["Landing stone", Garden.isle_centre("landing")], ["Keepers' Terrace", Garden.isle_centre("terrace")], ["East Spire", Garden.isle_centre("spire_east")],
		["South Spire", Garden.isle_centre("spire_south")], ["West Spire", Garden.isle_centre("spire_west")], ["The Yard", Garden.isle_centre("yard")],
		["Underwriter's isle", Garden.isle_centre("underwriter")], ["The Heart Garden", Garden.isle_centre("heart")], ["The Choir", Garden.isle_centre("choir")], ["The Bower", Garden.isle_centre("chime_d")]]
	return {"title": "SEREN  -  THE MAKERS' GARDEN", "half": Garden.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Garden.height_at(x, z)
	if h < Garden.VOID_H + 1.0:
		return Color(0.86, 0.9, 0.97)
	var c := Garden.ground_color(x, z, h, Garden.path_distance(Vector2(x, z)))
	if h < 4.0:
		c = c.lerp(Color(0.86, 0.9, 0.97), 0.5)
	return c

# ================================================================== state
func _restore_state() -> void:
	for i in 3:
		for k in 2:
			if Game.flags.has("clamp_%d_%d" % [i, k]):
				var cl: Clamp = clamps[i][k]
				cl.attached = false
				cl.visible = false
				cl.remove_from_group("tether_pull")
		if Game.flags.has("spire_%d" % i):
			_wake_spire(i, false)
		if Game.flags.has("pylon_%d" % i):
			pylons[i].set_broken(true)
			_drain_tank(i)
	_grow_bridge(false)
	for i in 5:
		if Game.flags.has("seed_%d" % i):
			seeds[i].visible = false
	if Game.at_stage("hostile_acquisition", 1) and Game.flags.has("yard_clear"):
		Game.advance_quest("hostile_acquisition")
	var won := Game.is_quest_done("the_heartseed") or Game.quest_stage("the_heartseed") >= 2
	if won:
		_light_heart(false)
		_korr_at("heart")
		_ilsa_at("heart")
	elif Game.quest_stage("hostile_acquisition") >= 2 or Game.is_quest_done("hostile_acquisition"):
		_korr_at("yard")
		_ilsa_at("yard")
	elif Game.flags.has("tether") or Game.is_quest_done("the_garden"):
		_ilsa_at("terrace")
	if Game.flags.has("kestrel_heart"):
		_move_kestrel_to_heart()
	var w := "disc" if Game.weapons.has("disc") else ("grav" if Game.weapons.has("grav") else ("prism" if Game.weapons.has("prism") else ""))
	player.equip(w)

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_g"] = [pos.x, pos.y, pos.z, yaw]

# ================================================================== frame
func _process(delta: float) -> void:
	if _launching:
		return
	_t += delta
	_motes.global_position = player.global_position + Vector3(0, 0.5, 0)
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
	for s in seeds:
		if s.visible:
			s.get_node("Spin").rotation.y += delta * 1.2
	_orb.position.y = 3.2 + sin(_t * 1.5) * 0.15
	for i in _clouds.size():
		var cl := _clouds[i]
		cl.position.x += delta * (0.6 + (i % 3) * 0.2)
		if cl.position.x > 520.0:
			cl.position.x = -520.0
	_update_safety(delta)

func _update_safety(delta: float) -> void:
	if _recovering or player.dead:
		return
	if player.global_position.y < Garden.FALL_Y:
		_fall_recover()
		return
	_safe_t -= delta
	if _safe_t > 0.0 or not player.is_on_floor() or player.is_tethered():
		return
	_safe_t = 0.3
	var p := player.global_position
	for o in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
		if Garden.height_at(p.x + o.x, p.z + o.z) < p.y - 3.0:
			return
	_safe_pos = p

func _fall_recover() -> void:
	_recovering = true
	Sfx.play("hurt", -2.0, 0.7)
	await hud.fade_to(1.0, 0.35).finished
	player.recover_from_fall(_safe_pos + Vector3.UP * 0.3, player._facing)
	await get_tree().create_timer(0.2).timeout
	hud.fade_to(0.0, 0.5)
	_recovering = false
	player.take_damage(10.0, player.global_position, "fall")
	if not player.dead:
		Game.say("Pip", ["Caught you. Clouds are not floors, Jax.", "That's a long way down. Let's not.", "Emergency tether! You're welcome. Again.", "Aim for the glowing rings, not the sky."].pick_random())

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
	var id := Garden.isle_at(Vector2(p.x, p.z))
	if id == "":
		return
	if not _seen_isles.has(id) and player.is_on_floor():
		_seen_isles[id] = true
		if id in ["landing", "terrace", "yard"] or id in Garden.SPIRES:
			if not _fight:
				_set_checkpoint(p + Vector3.UP * 0.3, player._facing)
	if id != _area:
		_area = id
		var names := {"landing": "THE LANDING STONE\nSeren", "terrace": "THE KEEPERS' TERRACE", "spire_east": "THE EAST SPIRE", "spire_south": "THE SOUTH SPIRE",
			"spire_west": "THE WEST SPIRE", "yard": "THE YARD\nKrell Board harvest site", "underwriter": "THE UNDERWRITER'S ISLE", "heart": "THE HEART GARDEN"}
		if not _fight and names.has(id):
			hud.show_area(names[id])

func _update_dynamic_markers() -> void:
	for i in 3:
		if not Game.flags.has("spire_%d" % i):
			var root: Node3D = spires[i]["root"]
			markers["spire"].global_position = root.global_position + Vector3.UP * 17.0
			break
	for i in 3:
		if not pylons[i].broken:
			markers["pylon"].global_position = pylons[i].global_position + Vector3.UP * 4.0
			break
	for i in 5:
		if not Game.flags.has("seed_%d" % i):
			markers["maker_seed"].global_position = seeds[i].global_position + Vector3.UP * 2.5
			break
	if liquidator and is_instance_valid(liquidator) and markers.has("liquidator"):
		var pl: Array = liquidator.plate_positions()
		if liquidator.exposed or pl.is_empty():
			markers["liquidator"].global_position = liquidator.core_position() + Vector3.DOWN * 1.5
		else:
			markers["liquidator"].global_position = pl[0] + Vector3.DOWN * 1.0

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["seren_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 9\nTHE MAKERS")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("SEREN\nThe garden at the end of the road")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Down on... an island. A floating island. There's nothing under us but cloud, Jax. Nobody step backwards."],
		["Ilsa", "(very quietly) Look at it. Gardens. Bridges. Somebody built this to live in. Not a road, not a forge - a home."],
		["Korr", "(over comms) Bad news with your scenery. The Ledger's here. Crane's got a Board harvest crew down on the big island in the middle, and something heavy parked beyond it."],
		["Jax", "Then we're not late. Good. I hate being late."],
		["Pip", "There's a bridge east, to a terrace with domes on it. Something on the terrace is waving at us. It's - it's very polite waving."],
		["Korr", "I'll keep the Verdict on the edge here. Go and say hello, Vega."],
	], func():
		Game.quest_updated.emit("the_garden")
		Game.notify.emit("Seren is all islands. Mind the edges: the clouds won't catch you.", Color(0.7, 1.0, 0.9))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.at_stage("the_heartseed", 3) or Game.is_quest_done("the_heartseed"):
		opts.append(["Lift off. Fly home to Verdance.", _launch_seren])
	if Game.quests.has("returns_desk") or Game.at_stage("dead_letters", 1):
		opts.append(["Fly to Farthing.", func(): _travel("farthing")])
		if Game.quests.has("golden_ticket"):
			opts.append(["Fly to Jubilee.", func(): _travel("jubilee")])
	opts.append(["Fly back to Meridian.", func(): _travel("meridian")])
	opts.append(["Fly back to Kaldra.", func(): _travel("kaldra")])
	opts.append(["Fly back to Oriel.", func(): _travel("oriel")])
	opts.append(["Fly back to Embrys.", func(): _travel("embrys")])
	opts.append(["Fly back to Solenne.", func(): _travel("solenne")])
	opts.append(["Fly back to Tessaly.", func(): _travel("tessaly")])
	opts.append(["Fly back to Port Halcyon.", func(): _travel("halcyon")])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("the_heartseed", 3) else "Crane's in Korr's brig, the Heartseed's lit, and the Makers gave us a heading. Home. Ready when you are."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	var at := _gp("landing", 0.0, -11.0, 0.5)
	if Game.flags.has("kestrel_heart"):
		at = _heart_pad() + Vector3(0, 0.5, 9.0)
	_set_checkpoint(at, PI)
	Game.player_position = player.global_position
	Game.has_position = true
	if Game.save_game():
		Game.notify.emit("Game saved. Health and bolts restored.", Color(0.5, 1.0, 0.6))
	Sfx.play("pickup", -2.0, 0.7)

func _move_kestrel_to_heart() -> void:
	var pad := _heart_pad()
	ship_root.global_position = pad + Vector3(0, 0, 2.0)
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	markers["ship_hatch"].global_position = hatch

func _build_heart_hatch() -> void:
	var hatch := _heart_pad() + Vector3(0, 0.5, 2.0 - 8.5)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5, func(): return Game.flags.has("kestrel_heart"))
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0, func(): return Game.flags.has("kestrel_heart"))

func _travel(world: String) -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = world
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % world)

func _launch_seren() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("the_heartseed"):
		Game.advance_quest("the_heartseed")
	Game.location = "space"
	Game.flags["flight_leg"] = "seren"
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

# ================================================================== The Garden in the Sky
func _on_reach_terrace() -> void:
	if not Game.at_stage("the_garden", 0) or dialogue.active:
		return
	_set_checkpoint(markers["terrace"].global_position + Vector3.UP * 0.3, PI * 0.5)
	Game.advance_quest("the_garden")
	_ilsa_at("terrace")
	Game.say("Lio", "(a tall porcelain figure, bowing) A visitor! Truly! Come, come. Mind the edges. Everyone minds the edges here.")

func _talk_lio() -> void:
	if Game.at_stage("the_garden", 1):
		_talk([
			["Lio", "I am Lio, Keeper-Warden. We keep the garden. We have kept it a long time."],
			["Jax", "Jax Vega. Courier. We followed the Builders' road here - the Lantern sent us."],
			["Lio", "The Lantern! Then you walked the whole road. The Makers will be glad. Or they would be, if they were awake."],
			["Ilsa", "The Makers. The Builders. They're here?"],
			["Lio", "In the Heartseed, at the centre of the garden. They grew tired of travelling, and became a tree. They sleep in the light. We wind the spires that keep the light flowing to them."],
			["Lio", "But the Board people came. They clamped siphons on our Bloom Spires and turned the light toward their ark. The spires are closing. If they close, the Heartseed goes dark."],
			["Jax", "And the Makers with it. Right. How do I get to the spires? They're out on their own islands."],
			["Lio", "With this. (it opens a porcelain case) A Lumen Tether. The Makers crossed their garden with these. Aim at a glowing ring and it will carry you there. Rings that float in the air will hold you while you look for the next."],
			["Lio", "It also pulls. Board clamps have rings - we put rings on everything, it is a habit. Pull, and the clamp comes off. The big Board men with shields? Their shields have rings too."],
			["Pip", "Key G, Jax. Look at a ring, press G. I'll draw a little target round anything you can grab. Please don't grab me."],
		], func():
			Game.flags["tether"] = true
			Sfx.play("pickup")
			Game.notify.emit("Got the Lumen Tether  (G)  -  look at a glowing ring and press G to zip to it, or to rip off clamps and shields", Color(0.5, 1.0, 0.85))
			Game.advance_quest("the_garden")
			var have := 0
			for k in 3:
				if Game.flags.has("spire_%d" % k):
					have += 1
			if have > 0:
				Game.quests["bloom_spires"]["counter"] = have
				if have >= 3:
					Game.advance_quest("bloom_spires"))
		return
	if Game.at_stage("bloom_spires", 1):
		_talk([
			["Lio", "All three spires singing. And the Living Bridge grew back. I watched it. I have not seen it grow in ninety thousand days."],
			["Lio", "The bridge goes to the Yard, the great island. The Board landed their ark there, and three tall machines that drink the light."],
			["Jax", "Harvest pylons. I'll knock them down."],
			["Lio", "Please do. Gently, if possible. ...No. Not gently. I have changed my mind."],
		], func(): Game.advance_quest("bloom_spires"))
		return
	if Game.at_stage("the_heartseed", 3) or Game.is_quest_done("the_heartseed"):
		_talk([["Lio", ["The Makers are awake. They asked about you. I said you were very tall and broke things nicely.", "We will tend the garden forever. It is much nicer with visitors.", "Come back, courier. The blooms open every hundred days. You should see it."].pick_random()]])
		return
	_talk([["Lio", ["Rings on the spires, rings on the clamps. Look for the teal glow.", "The floating rings are petal-anchors. They hold you for a few breaths. Do not dawdle.", "If you fall, your little robot catches you. I have watched. It complains a great deal."].pick_random()]])

func _on_clamp_off(spire: int, index: int) -> void:
	Game.flags["clamp_%d_%d" % [spire, index]] = true
	Sfx.play("objective", -4.0)
	if _clamps_left(spire) == 0:
		Game.say("Pip", "Both clamps off! Now wake the spire - the panel at its foot.")
	elif not Game.flags.has("clamp_hint"):
		Game.flags["clamp_hint"] = true
		Game.say("Pip", "One clamp gone. There's another one higher up the stalk.")

func _talk_bramble() -> void:
	if Game.is_quest_done("the_garden") and not Game.quests.has("seedkeeping"):
		_talk([
			["Bramble", "Oh! You have a tether. A real tether! May I ask a favour? A small one. A seed-sized one."],
			["Bramble", "When the Board turned the siphons on, the garden shook, and five Maker seeds drifted loose. They've come to rest on little islets all round the garden."],
			["Bramble", "Each one could grow a new island, one day. Bring them home and I will make your tether reach further. Tinkering is what I do."],
			["Jax", "Five seeds. On five islets. I'll keep an eye out."],
		], func():
			Game.start_quest("seedkeeping")
			var have := 0
			for k in 5:
				if Game.flags.has("seed_%d" % k):
					have += 1
			Game.quests["seedkeeping"]["counter"] = have
			if have >= 5:
				Game.advance_quest("seedkeeping"))
		return
	if Game.at_stage("seedkeeping", 1):
		_talk([
			["Bramble", "All five! Warm, too. They liked you. Seeds can tell."],
			["Bramble", "Now hold still. (it does something very fast to the tether) There. Longer reach, longer hold. You're welcome. Please don't fall off anything."],
		], func():
			Game.advance_quest("seedkeeping")
			Game.upgrades["tether"] = mini(Game.upgrades.get("tether", 0) + 1, 3)
			Game.notify.emit("Lumen Tether upgraded: Long Reach rank %d" % Game.upgrades["tether"], Color(0.5, 1.0, 0.85)))
		return
	_talk([
		["Bramble", ["I tinker. Mostly tethers. Occasionally the fountain, when it sulks.", "I made your little robot a hat once. In my head. It was a lovely hat.", "Board machines are badly made. I could fix them. I won't."].pick_random()],
		_choice([
			["Show me what you've got.", func(): menus.open("shop")],
			["Just passing.", func(): pass],
		]),
	])

# ================================================================== Hostile Acquisition
func _on_near_yard() -> void:
	if Game.flags.has("yard_alarm") or _alive_yard() == 0 or not Game.flags.has("tether"):
		return
	Game.flags["yard_alarm"] = true
	Sfx.set_music("battle")
	Game.say("Crane", "(over the ark's speakers) Mr. Vega. This garden is under acquisition. Director Pell - process him.")

func _on_pylon_down(i: int) -> void:
	Game.flags["pylon_%d" % i] = true
	_drain_tank(i)
	Sfx.play("objective")
	if Game.at_stage("hostile_acquisition", 0):
		Game.add_quest_counter("hostile_acquisition")
	var have := 0
	for k in 3:
		if Game.flags.has("pylon_%d" % k):
			have += 1
	Game.notify.emit("Harvest pylon destroyed  (%d / 3)" % have, Color(1.0, 0.75, 0.4))
	if have >= 3:
		Game.say("Pip", "Last pylon down! All that light's flowing back into the garden. The ark's running on empty.")
	if Game.at_stage("hostile_acquisition", 1) and _alive_yard() == 0:
		_yard_cleared()

func _drain_tank(i: int) -> void:
	var tank := get_node_or_null("Tank%d" % i)
	if tank:
		(tank as MeshInstance3D).material_override = Build.mat(Color(0.2, 0.22, 0.22), 0.6)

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
		Sfx.set_music("seren")
		if Game.at_stage("hostile_acquisition", 1):
			_yard_cleared()
		else:
			Game.say("Pip", "The Yard's clear. That's the whole harvest crew. Acquisition: declined.")

func _yard_cleared() -> void:
	Game.advance_quest("hostile_acquisition")
	_korr_at("yard")
	_ilsa_at("yard")
	Game.say("Korr", "(setting the Verdict down in the Yard) That's their whole crew. Over here, Vega. I've been in the ark's logs.")

func _talk_korr() -> void:
	if Game.at_stage("hostile_acquisition", 2):
		_talk([
			["Korr", "Crane's at the Heart Garden, past the Yard. In the Liquidator - an asset-recovery barge. Hovers. Armoured underneath, reactor behind three plates."],
			["Jax", "Plates with rings on?"],
			["Korr", "...Keeper paint job. Rings on everything. Yes. Rip the plates and the reactor's open. They grow back, so do it fast."],
			["Ilsa", "And the only way to the Heart is the Petal Way - floating anchors, all the way across. Lio says they've woken up now the spires sing."],
			["Korr", "One more thing. This is the end of her money. The Ledger's crew walked off when they heard where she was taking them. She's alone, and she's got nothing left to sell."],
			["Jax", "Then she's dangerous. Fine. So am I."],
		], func():
			Game.advance_quest("hostile_acquisition"))
		return
	if Game.is_quest_done("hostile_acquisition") and not Game.quests.has("underwriter"):
		_talk([
			["Korr", "One more job, if you've the time. The Underwriter. Board appraiser - he's on the little isle east of here, putting prices on Keepers."],
			["Korr", "He priced me once, back in the day. Said I wasn't worth the paperwork. Go and show him what a bad estimate costs."],
		], func():
			Game.start_quest("underwriter")
			if Game.flags.has("underwriter_dead"):
				Game.advance_quest("underwriter"))
		return
	if Game.at_stage("underwriter", 1):
		_talk([
			["Korr", "The Underwriter's written off? Ha. Best news I've had all year. Here - his expense account. He won't be needing it."],
		], func(): Game.advance_quest("underwriter"))
		return
	if Game.quests.has("the_heartseed") and Game.quest_stage("the_heartseed") < 2 and not Game.is_quest_done("the_heartseed"):
		_talk([["Korr", ["Three plates. Rip them fast; they grow back.", "When she starts a bombing run, get off the line of markers. Don't be brave.", "The floor laser comes all the way round. Jump it."].pick_random()]])
		return
	if Game.quest_stage("the_heartseed") >= 2 or Game.is_quest_done("the_heartseed"):
		_talk([["Korr", ["Crane's in my brig. In Vance's old cell, next to Vance. They're not speaking.", "Three times she ran. The fourth time she had nowhere to go.", "The Keepers gave me flowers. I don't know what to do with flowers, Vega."].pick_random()]])
		return
	_talk([["Korr", ["The Verdict's fuelled. Say the word.", "Islands. In the sky. My old Board instructors would've had a stroke.", "Stay off the edges. I'm not fishing you out of the clouds."].pick_random()]])

# ================================================================== The Heartseed
func _on_reach_heart() -> void:
	if not Game.at_stage("the_heartseed", 0) or dialogue.active:
		return
	_set_checkpoint(markers["heart"].global_position + Vector3.UP * 0.3, _entry_angle() + PI)
	Game.advance_quest("the_heartseed")

func _on_enter_arena() -> void:
	if dialogue.active or _fight:
		return
	if not Game.quests.has("the_heartseed") or Game.quest_stage("the_heartseed") > 1 or Game.is_quest_done("the_heartseed"):
		return
	if liquidator == null or liquidator._dead or not markers.has("liquidator"):
		return
	if Game.at_stage("the_heartseed", 0):
		Game.advance_quest("the_heartseed")
	if Game.flags.has("liquidator_met"):
		_start_fight()
		return
	Game.flags["liquidator_met"] = true
	_fight = true
	player.controls_enabled = false
	_set_seal(true)
	Sfx.play("shield", -2.0, 0.6)
	await get_tree().create_timer(1.2).timeout
	_talk([
		["Crane", "(from the Liquidator's bridge) Mr. Vega. You found the Builders. Congratulations. They're a tree."],
		["Jax", "They're people. They just look like a tree right now."],
		["Crane", "They are the single most valuable asset in the known galaxy, and they're doing nothing with it. Sleeping. In a garden. Tended by servants."],
		["Crane", "The Board is finished, Mr. Vega. You saw to that. My crew walked off. My investors want my head. All I have left is this barge, and that tree, and the most expensive light in the universe."],
		["Jax", "So you're stealing it."],
		["Crane", "I'm liquidating it. There is a difference. It's in the paperwork. Hold still, Mr. Vega - you're the last item on my books."],
		["Pip", "Plates underneath, Jax! Rings on all three! Tether - pull - pull - pull!"],
	], _start_fight)

func _start_fight() -> void:
	_fight = true
	_set_seal(true)
	var e := _entry_angle()
	_set_checkpoint(_hz(0.5) + Vector3(sin(e) * (Garden.ARENA_R - 5.0), 0, cos(e) * (Garden.ARENA_R - 5.0)), e + PI)
	hud.show_area("THE LIQUIDATOR")
	Sfx.set_music("liquidator")
	if not liquidator.active:
		liquidator.activate()
	Game.notify.emit("Look up at the barge's armour plates and press G to tether them off. With all three gone, shoot the glowing reactor. Leave the marker lines; jump the floor laser.", Color(1.0, 0.8, 0.4))

func _on_liquidator_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Crane", "(from the bridge) Every last Board unit on Seren, to the Heart. Overtime is approved.")
	elif phase == 3:
		Game.say("Crane", "(from the bridge) Fine. FINE. If I can't sell it, nobody keeps it.")

func _on_liquidator_reinforcements() -> void:
	var c := _hz()
	var kinds := ["bulwark", "trooper", "hornet"] if liquidator.phase == 2 else ["aegis", "bulwark", "hornet"]
	for k in kinds.size():
		var a := k * TAU / 3.0 + 0.9
		var p := c + Vector3(sin(a) * (Garden.ARENA_R - 8.0), 0.5 if kinds[k] != "hornet" else 5.0, cos(a) * (Garden.ARENA_R - 8.0))
		var en := Enemy.create(kinds[k], p)
		en.aggro_range = 60.0
		add_child(en)
		en.active = true
		_reinforcements.append(en)
		FX.flash(p + Vector3.UP, Color(1.0, 0.8, 0.35), 1.6, 0.3)
		FX.ring(p + Vector3.UP * 0.1, Color(1.0, 0.8, 0.35), 3.0, 0.4)

func _on_liquidator_defeated() -> void:
	_fight = false
	markers.erase("liquidator")
	Sfx.set_music("seren")
	for e in _reinforcements:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(1.0, 0.8, 0.35), 1.4, 0.3)
			e.queue_free()
	_reinforcements.clear()
	player.controls_enabled = false
	await get_tree().create_timer(0.8).timeout
	# Crane climbs out of the wreck
	var w := liquidator.wreck_position()
	var to_player := player.global_position - w
	to_player.y = 0.0
	var cp := w + to_player.normalized() * 8.0
	cp.y = Garden.height_at(cp.x, cp.z)
	crane_npc = NPC.create(self, "crane", "Chairwoman Odette Crane", "Krell Board", cp, rad_to_deg(atan2(to_player.x, to_player.z)),
		_style(Color(0.86, 0.68, 0.58), Color(0.78, 0.78, 0.8), "bun", Color(0.92, 0.92, 0.94), Color(0.95, 0.72, 0.15), Color(0.2, 0.2, 0.22), {"boots": Color(0.12, 0.12, 0.14)}), func(): pass)
	FX.flash(cp + Vector3.UP, Color(1.0, 0.8, 0.4), 1.4, 0.3)
	_korr_at("heart")
	_ilsa_at("heart")
	_move_npc("korr", cp + (player.global_position - cp).normalized() * 3.0 + Vector3(2.0, 0, 0), rad_to_deg(atan2(-to_player.x, -to_player.z)))
	_talk([
		["Crane", "(climbing out of the smoke, coughing) ...That barge was the last thing the Board owned outright. Do you know what that makes me, Mr. Vega?"],
		["Jax", "Unemployed?"],
		["Crane", "Insolvent. It's worse. There's no escape pod this time. No Ledger. I sold the Ledger to pay for the fuel to get here."],
		["Korr", "(stepping out of the smoke, cuffs in hand) Odette Crane. On behalf of the free crews of Kaldra, the Wayfarers of Meridian, and every world you ever invoiced: you're under arrest."],
		["Crane", "By you, Silas? On what authority?"],
		["Korr", "Mine. I told you, three times running and you wouldn't have a ship to run to. I'm a man of my word. Unlike some."],
		["Crane", "...I'll want a lawyer."],
		["Korr", "You'll get a cell. Next to Vance. You two can split the bill."],
	], func():
		crane_npc.queue_free()
		crane_npc = null
		_light_heart(true)
		await get_tree().create_timer(2.4).timeout
		_talk([
			["Pip", "Jax. The tree. The whole tree's lighting up. The pylons are down, the spires are singing - the light's going back in."],
			["The Choir", "(a sound like a hundred voices, very close and very gentle) ...Visitor."],
			["Ilsa", "(barely breathing) That's them. That's the Makers."],
			["The Choir", "You walked our road. You lit our lantern. You woke our garden. We dreamed of you, a little, without knowing it was you."],
			["Jax", "Jax Vega. I deliver things. Somebody had to come and tell you your road still works."],
			["The Choir", "Then you have delivered the best thing. Come closer, all of you. Sit with us a while."],
		], func():
			Game.advance_quest("the_heartseed")
			_set_seal(false)
			Game.flags["kestrel_heart"] = true
			_move_kestrel_to_heart()
			Game.say("Ilsa", "Jax... come here. Please. I don't think I can do this on my own."))
	)

func _talk_ilsa() -> void:
	if Game.at_stage("the_heartseed", 2):
		_talk([
			["Ilsa", "My whole life, Jax. Every dig, every rubbing, every bad translation. All of it was for this."],
			["The Choir", "You read our stones. All of them. We felt it. You were very patient with our grammar."],
			["Ilsa", "Why did you stop? You crossed the galaxy. You built the Veil, the forges, the Lantern. And then you came here and became a garden."],
			["The Choir", "Because travelling is for finding home. We found it. Now others walk the road, and we keep the light on for them at the end of it."],
			["The Choir", "Courier. One more delivery. Not for us - for you. The road also runs backward. Go home. Tell the worlds you passed that the road is free, and the Board is done."],
			["Jax", "Home. Verdance. Haven't been back since the first job."],
			["Pip", "New delivery! Recipient: everybody. Contents: good news. Address: home. I have never wanted to deliver anything more."],
		], func():
			Game.advance_quest("the_heartseed")
			Game.say("Pip", "The Kestrel's on the pad on the south lawn. Whenever you're ready, Jax."))
		return
	if Game.at_stage("the_heartseed", 3) or Game.is_quest_done("the_heartseed"):
		_talk([["Ilsa", ["I'm staying a while, after. Just to listen. They've got a thousand years of stories.", "'Travelling is for finding home.' I'm going to carve that over my door.", "The Choir asked if Pip was a Maker. Pip has not stopped glowing since."].pick_random()]])
		return
	if Game.at_stage("the_garden", 0):
		_talk([["Ilsa", "The terrace is across the bridge, east. Go on - I'm right behind you. I just need a minute to look."]])
		return
	_talk([["Ilsa", ["The Keepers are three hundred thousand days old. They've kept a diary every day. I want to read all of it.", "This is it, Jax. The end of the road. The Builders' last home.", "Everything here has a ring on it. Lio says it's so nothing is ever out of reach."].pick_random()]])

# ================================================================== side jobs
func _take_seed(i: int) -> void:
	Game.flags["seed_%d" % i] = true
	seeds[i].visible = false
	Sfx.play("pickup", -2.0, 1.1)
	Sfx.play("crystal", -8.0, 1.4)
	Game.add_quest_counter("seedkeeping")
	var have := 0
	for k in 5:
		if Game.flags.has("seed_%d" % k):
			have += 1
	Game.notify.emit("Maker seed  (%d / 5)" % have, Color(0.6, 1.0, 0.7))

func _on_underwriter_down(_e: Enemy) -> void:
	Game.flags["underwriter_dead"] = true
	markers.erase("underwriter")
	if Game.at_stage("underwriter", 0):
		Game.advance_quest("underwriter")
		Game.say("Pip", "The Underwriter's been written off. Korr will want to hear it.")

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
	if _fight and liquidator:
		_fight = false
		Sfx.set_music("seren")
		markers.erase("liquidator")
		liquidator.queue_free()
		for e in _reinforcements:
			if is_instance_valid(e):
				e.queue_free()
		_reinforcements.clear()
		_spawn_liquidator(false)
		_set_seal(false)
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0 and not (p in _reinforcements):
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_safe_pos = checkpoint
	_respawning = false
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Okay. Ow. Again.", "Still here. Still annoyed.", "Right. Less getting hit this time."].pick_random())
