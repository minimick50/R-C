extends Node3D
## Port Halcyon: a trade city on floating mesas above the cloud sea. Episode 2's hub and missions:
## the sealed Archive, Krell's depot and Commander Korr, the Gauntlet arena and the lost mail.

const QuestData := preload("res://scripts/quests.gd")

var player: Player
var pip: Pip
var hud: HUD
var dialogue: DialogueUI
var menus: GameMenus
var sun: DirectionalLight3D

var ship_root: Node3D
var prom := {}
var archive := {}
var depot := {}
var reactor := {}
var arena := {}
var npcs := {}
var markers := {}
var triggers: Array = []      # [centre, radius, callable]
var korr: Korr
var generators: Array[ShieldGenerator] = []
var pads: Array = []          # [node, landing target]
var skiffs: Array = []        # [pivot, speed]
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0

var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false
var _korr_fight := false
var _recovering := false
var _safe_pos := Vector3.ZERO
var _safe_t := 0.0
var _pad_cd := 0.0
var _area := ""
var _arena_round := 0
var _arena_enemies: Array = []
var _arena_wait := 0.0
var _arena_replay := false

const AREA_NAMES := {
	"pad": "LANDING PAD 7\nPort Halcyon", "prom": "THE PROMENADE\nPort Halcyon", "archive": "THE ARCHIVE SPIRE",
	"depot": "KRELL DEPOT 4\nRestricted", "reactor": "REACTOR DECK", "arena": "THE HALCYON GAUNTLET",
}

func _ready() -> void:
	Game.in_menu = false
	Game.location = "halcyon"
	Game.markers = markers
	Terrain.height_override = Skyport.height_at
	Terrain.water_level = -1000.0
	get_tree().paused = false
	if not Game.quests.has("port_of_call"):
		Game.start_quest("port_of_call", false)
	var t0 := Time.get_ticks_msec()
	_build_environment()
	_build_sky_scenery()
	_build_world()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_player()
	_build_ui()
	_build_triggers()
	_restore_state()
	print("Port Halcyon built in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience("city")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Game.flags.has("halcyon_intro"):
		_intro()
	else:
		hud.show_area("PORT HALCYON")

func _exit_tree() -> void:
	Terrain.reset_world()

# ================================================================== environment
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.26, 0.52)
	sky_mat.sky_horizon_color = Color(0.98, 0.68, 0.52)
	sky_mat.sky_curve = 0.16
	sky_mat.ground_bottom_color = Color(0.55, 0.48, 0.62)
	sky_mat.ground_horizon_color = Color(0.96, 0.72, 0.62)
	sky_mat.sun_angle_max = 30.0
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.72, 0.64)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.1
	env.fog_height = 0.0
	env.fog_height_density = 0.06
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.8, 0.6)
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-26, 140, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.5
	add_child(sun)

func _build_sky_scenery() -> void:
	# The cloud sea
	var clouds := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3200, 3200)
	clouds.mesh = pm
	var cm := ShaderMaterial.new()
	cm.shader = preload("res://shaders/clouds.gdshader")
	clouds.material_override = cm
	clouds.position = Vector3(0, -8, 0)
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	# Cloud banks drifting around the city
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mm.mesh = sm
	mm.instance_count = 160
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(190.0, 900.0)
		var s := rng.randf_range(14.0, 46.0)
		var p := Vector3(sin(a) * r, rng.randf_range(-10.0, 2.0), cos(a) * r)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s * 1.6, s * 0.45, s)), p))
	var cmi := MultiMeshInstance3D.new()
	cmi.multimesh = mm
	cmi.material_override = Build.mat(Color(1.0, 0.88, 0.85), 1.0, 0.0, 0.25)
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cmi)
	# Distant districts of the city on their own mesas
	var towers := [[], []]
	for i in 14:
		var a := i * TAU / 14.0 + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(300.0, 620.0)
		var base := Vector3(sin(a) * r, rng.randf_range(10.0, 60.0), cos(a) * r)
		var rad := rng.randf_range(20.0, 55.0)
		var isle := MeshInstance3D.new()
		isle.mesh = SkyIsle._root(i % 3)
		isle.material_override = SkyIsle.m_rock()
		isle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(isle)
		isle.position = base
		isle.rotation.y = a * 3.0
		isle.scale = Vector3(rad, rad * 1.5, rad)
		for k in int(rng.randf_range(3, 8)):
			var off := Vector3(rng.randf_range(-rad, rad) * 0.6, 0, rng.randf_range(-rad, rad) * 0.6)
			var hh := rng.randf_range(8.0, 40.0)
			var size := Vector3(rng.randf_range(5, 12), hh / 4.0, rng.randf_range(5, 12))
			towers[k % 2].append(Transform3D(Basis(Vector3.UP, a + k * 0.8) * Basis.from_scale(size * Vector3(1.15, 1.25, 1.15)), base + off))
	for k in 2:
		Models.many(self, "town/sky_tower", towers[k], {"plates_steel": [Color(0.92, 0.88, 0.86), Color(0.78, 0.68, 0.74)][k], "glow_cool": [Color(1.0, 0.7, 0.4), Color(0.4, 0.9, 1.0)][k]}, {"shadow": false, "bump": 0.0})
	# A ringed giant low on the horizon
	var planet := MeshInstance3D.new()
	var psm := SphereMesh.new()
	psm.radius = 260.0
	psm.height = 520.0
	planet.mesh = psm
	var pmat := ShaderMaterial.new()
	pmat.shader = preload("res://shaders/planet.gdshader")
	pmat.set_shader_parameter("color_a", Color(0.85, 0.55, 0.65))
	pmat.set_shader_parameter("color_b", Color(0.45, 0.4, 0.7))
	pmat.set_shader_parameter("bands", 7.0)
	pmat.set_shader_parameter("light_dir", Vector3(0.45, 0.25, 0.85))
	planet.material_override = pmat
	planet.position = Vector3(-700, 160, -1050)
	planet.rotation_degrees = Vector3(12, 0, -18)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(planet)
	var ring := Build.torus(planet, 320.0, 430.0, Build.glow(Color(1.0, 0.85, 0.75, 0.3), 0.5))
	ring.scale = Vector3(1, 0.02, 1)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sky traffic: skiffs circling the city
	for i in 10:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, rng.randf_range(30.0, 70.0), 20)
		pivot.rotation.y = rng.randf() * TAU
		add_child(pivot)
		var skiff := Node3D.new()
		skiff.position = Vector3(rng.randf_range(130.0, 260.0), 0, 0)
		pivot.add_child(skiff)
		var col: Color = [Color(0.95, 0.5, 0.15), Color(0.3, 0.6, 0.9), Color(0.9, 0.9, 0.92), Color(0.8, 0.3, 0.45)][i % 4]
		Build.box(skiff, Vector3(2.2, 1.0, 5.0), Build.mat(col, 0.4, 0.3), Vector3.ZERO)
		Build.box(skiff, Vector3(6.0, 0.25, 1.8), Skyport.m_white(), Vector3(0, 0, 0.5))
		Build.sphere(skiff, 0.7, Skyport.m_glass(), Vector3(0, 0.5, -1.6), Vector3(1, 0.6, 1.4))
		for side in [-1, 1]:
			Build.cyl(skiff, 0.35, 0.3, Build.glow(Color(0.4, 0.9, 1.0), 4.0), Vector3(1.6 * side, 0, 2.6), Vector3(90, 0, 0))
		skiff.rotation.y = 0.0
		skiffs.append([pivot, rng.randf_range(0.03, 0.08) * (1.0 if i % 2 == 0 else -1.0)])
		if skiffs[-1][1] < 0.0:
			skiff.rotation.y = PI

func _build_world() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var decks := {
		"pad": [Build.mat(Color(0.5, 0.5, 0.52), 0.7), Color(1.0, 0.6, 0.2)],
		"prom": [Skyport.m_deck(), Color(1.0, 0.75, 0.4)],
		"archive": [Build.mat(Color(0.92, 0.9, 0.86), 0.5), Color(0.4, 0.85, 1.0)],
		"depot": [Build.mat(Color(0.45, 0.46, 0.5), 0.7, 0.3), Color(1.0, 0.6, 0.15)],
		"reactor": [Build.mat(Color(0.3, 0.31, 0.35), 0.6, 0.5), Color(1.0, 0.45, 0.15)],
		"arena": [Build.mat(Color(0.5, 0.38, 0.55), 0.7), Color(1.0, 0.35, 0.65)],
	}
	for id in Skyport.MESAS:
		var d: Array = decks.get(id, [Skyport.m_deck(), Color(0.4, 0.9, 1.0)])
		Skyport.mesa(self, id, d[0], d[1])
	for b in Skyport.BRIDGES:
		Skyport.bridge(self, b)
	# Railings, with openings for bridges and outgoing jump pads
	for id in ["pad", "prom", "archive", "depot", "court", "terrace"]:
		var gaps := Skyport.bridge_angles(id)
		for jp in Skyport.JUMP_PADS:
			if Skyport.mesa_of(jp[0].x, jp[0].y) == id and Skyport.mesa_of(jp[1].x, jp[1].y) != id:
				gaps.append(Skyport.exit_angle(id, jp[0], jp[1]))
		Skyport.rails(self, id, gaps, 7.0, 1.1 if id != "depot" else 0.8)
	# Jump pads
	for jp in Skyport.JUMP_PADS:
		var from: Vector2 = jp[0]
		var to: Vector2 = jp[1]
		var node := Skyport.jump_pad(self, Skyport.point(from.x, from.y))
		pads.append([node, Skyport.point(to.x, to.y, 0.1)])
	KeepUp.add_to(self)
	# Landing pad and the Kestrel
	Skyport.landing_pad(self)
	var pc := Skyport.centre("pad")
	ship_root = Structures.ship(self, pc + Vector3(0, 0, 2.0), 0.0)
	var smoke: Node = ship_root.get_meta("body").get_node_or_null("Smoke")
	if smoke:
		smoke.queue_free()
	var hatch := ship_root.global_position + Vector3(0, 0.5, -8.5)
	_marker("ship_hatch", hatch)
	Interactable.create(self, hatch, "Board the Kestrel", _on_ship_hatch, 3.5)
	Interactable.create(self, hatch + Vector3(3.0, 0, 0), "Rest on the Kestrel (save, restore health)", _on_ship_rest, 3.0)
	# The Promenade
	prom = Skyport.promenade(self, rng)
	var c := Skyport.centre("prom")
	var shops := [
		[35.0, "HARBOUR OFFICE", Color(0.85, 0.88, 0.92), Color(0.25, 0.5, 0.8)],
		[80.0, "HALCYON POST", Color(0.93, 0.88, 0.8), Color(0.95, 0.5, 0.15)],
		[175.0, "THE GILDED COMET", Color(0.75, 0.55, 0.6), Color(0.95, 0.75, 0.3)],
		[-92.0, "MAGS' ARMOURY", Color(0.55, 0.57, 0.62), Color(0.9, 0.25, 0.4)],
		[-30.0, "GRAND HOTEL", Color(0.95, 0.92, 0.85), Color(0.6, 0.35, 0.65)],
		[150.0, "SKYLINE MARKET", Color(0.85, 0.82, 0.7), Color(0.3, 0.65, 0.5)],
	]
	for s in shops:
		var a := deg_to_rad(s[0])
		Skyport.building(self, c + Vector3(sin(a), 0, cos(a)) * 31.5, a + PI, Vector3(10, 6.5 if s[1] != "GRAND HOTEL" else 9.5, 7), s[2], s[3], s[1])
	for a_deg in [55.0, 200.0, 215.0, -44.0, -75.0]:
		var a := deg_to_rad(a_deg)
		Skyport.market_stall(self, c + Vector3(sin(a), 0, cos(a)) * 25.0, a + PI, Color.from_hsv(rng.randf(), 0.55, 0.9))
	# The Archive
	var ac: Vector2 = Skyport.MESAS["archive"][0]
	archive = Skyport.archive(self, Skyport.angle_to(ac, Skyport.BRIDGES[1][1]))
	Closeup.archive(self, Skyport.centre("archive"), Skyport.angle_to(ac, Skyport.BRIDGES[1][1]))
	_marker("archive_gate", archive["gate_point"])
	_marker("archive_inside", archive["inside_point"])
	for i in 3:
		var head: Node3D = archive["projectors"][i]
		var idx := i
		Interactable.create(self, head.global_position - Vector3(0, 0.6, 0), "Align the star projector", func(): _align_projector(idx), 2.6, func():
			return Game.at_stage("the_archive", 1) and not Game.flags.has("proj_%d" % idx))
	_marker("projector", archive["projectors"][0].global_position)
	for i in 4:
		var a := i * TAU / 4.0 + 0.6
		var acp := Skyport.centre("archive")
		var lp := acp + Vector3(sin(a), 0, cos(a)) * 19.0
		if Skyport.height_at(lp.x, lp.z) > 0.0:
			Skyport.lamp(self, lp, Color(0.6, 0.9, 1.0))
	# The Krell depot and reactor deck
	var dc: Vector2 = Skyport.MESAS["depot"][0]
	depot = Skyport.depot(self, Skyport.angle_to(dc, Skyport.BRIDGES[2][1]))
	_marker("depot_gate", depot["gate_point"])
	for i in 3:
		var g := ShieldGenerator.new()
		add_child(g)
		g.global_position = depot["generators"][i]
		g.destroyed.connect(_on_generator_destroyed)
		generators.append(g)
	_marker("generator", generators[0].global_position + Vector3.UP * 2.0)
	_marker("reactor_lift", depot["lift"] + Vector3.UP)
	Interactable.create(self, depot["lift"] + Vector3.UP, "Ride the lift down to the reactor deck", func(): _ride_lift(true), 3.0, func():
		return Game.quest_stage("hostile_takeover") >= 2 or Game.is_quest_done("hostile_takeover"))
	reactor = Skyport.reactor(self)
	Interactable.create(self, reactor["lift"] + Vector3.UP, "Ride the lift up to the depot", func(): _ride_lift(false), 3.0, func():
		return not _korr_fight)
	# The Gauntlet
	var arc: Vector2 = Skyport.MESAS["arena"][0]
	arena = Skyport.arena(self, Skyport.angle_to(arc, Skyport.BRIDGES[3][1]))
	Closeup.arena(self, Skyport.centre("arena"), Skyport.angle_to(arc, Skyport.BRIDGES[3][1]))
	Closeup.halcyon_rails(self)
	_marker("arena_ring", arena["centre"] + Vector3.UP)
	# Lamps along the landing pad and islets
	for id in ["isle_n", "isle_w", "isle_e", "isle_sw", "isle_far"]:
		Skyport.lamp(self, Skyport.centre(id) + Vector3(3.5, 0, 0), Color(0.4, 0.9, 1.0))

func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

func _style(skin: Color, hair: Color, hair_style: String, top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"skin": skin, "hair": hair, "hair_style": hair_style, "top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _build_npcs() -> void:
	var c := Skyport.centre("prom")
	var at := func(deg: float, r: float) -> Vector3:
		var a := deg_to_rad(deg)
		return c + Vector3(sin(a), 0, cos(a)) * r
	npcs["rook"] = NPC.create(self, "rook", "Rook Adeyemi", "Harbourmaster", at.call(35.0, 25.0), 35.0 + 180.0,
		_style(Color(0.35, 0.24, 0.18), Color(0.85, 0.85, 0.85), "short", Color(0.2, 0.3, 0.5), Color(0.9, 0.75, 0.3), Color(0.2, 0.22, 0.3), {"hat": "cap", "beard": true, "scale": 1.05}), _talk_rook)
	npcs["pell"] = NPC.create(self, "pell", "Pell", "Postmaster", at.call(80.0, 25.0), 80.0 + 180.0,
		_style(Color(0.9, 0.75, 0.65), Color(0.75, 0.75, 0.78), "bald", Color(0.25, 0.35, 0.6), Color(0.95, 0.5, 0.15), Color(0.3, 0.3, 0.35), {"beard": true, "scale": 0.95}), _talk_pell)
	npcs["juno"] = NPC.create(self, "juno", "Juno", "Bartender", at.call(175.0, 25.5), 175.0 + 180.0,
		_style(Color(0.55, 0.38, 0.3), Color(0.9, 0.35, 0.55), "bun", Color(0.15, 0.15, 0.18), Color(0.95, 0.75, 0.3), Color(0.15, 0.15, 0.18)), _talk_juno)
	npcs["mags"] = NPC.create(self, "mags", "Mags", "Armourer", at.call(-92.0, 25.0), -92.0 + 180.0,
		_style(Color(0.85, 0.65, 0.52), Color(0.95, 0.85, 0.5), "short", Color(0.3, 0.3, 0.33), Color(0.9, 0.25, 0.4), Color(0.25, 0.25, 0.28), {"hat": "goggles", "gloves": Color(0.2, 0.2, 0.22)}), _talk_mags)
	var gp: Vector3 = archive["gate_point"]
	var ac := Skyport.centre("archive")
	var side := (gp - ac).cross(Vector3.UP).normalized()
	var face := rad_to_deg(atan2(gp.x - ac.x, gp.z - ac.z))
	npcs["sefa"] = NPC.create(self, "sefa", "Sefa Ondine", "Archivist", gp + side * 2.2, face,
		_style(Color(0.4, 0.28, 0.22), Color(0.1, 0.08, 0.08), "long", Color(0.35, 0.3, 0.6), Color(0.9, 0.75, 0.35), Color(0.3, 0.25, 0.45), {"hat": ""}), _talk_sefa)
	npcs["ilsa"] = NPC.create(self, "ilsa", "Dr. Ilsa Varn", "Archaeologist", gp - side * 2.2, face,
		_style(Color(0.88, 0.7, 0.58), Color(0.55, 0.35, 0.18), "long", Color(0.75, 0.6, 0.4), Color(0.45, 0.35, 0.25), Color(0.3, 0.28, 0.25), {"hat": "goggles"}), _talk_ilsa)
	var arc := Skyport.centre("arena")
	var abr: Vector2 = Skyport.BRIDGES[3][1]
	var to_bridge := (Vector3(abr.x, arc.y, abr.y) - arc).normalized()
	npcs["vexa"] = NPC.create(self, "vexa", "Vexa", "Gauntlet promoter", arc + to_bridge * 15.0 + to_bridge.cross(Vector3.UP) * 3.0, rad_to_deg(atan2(-to_bridge.x, -to_bridge.z)),
		_style(Color(0.75, 0.55, 0.45), Color(0.85, 0.2, 0.6), "long", Color(0.95, 0.85, 0.95), Color(0.85, 0.2, 0.6), Color(0.2, 0.15, 0.25), {"scale": 1.04}), _talk_vexa)
	for id in ["rook", "pell", "mags", "sefa", "ilsa", "vexa"]:
		markers["npc_" + id] = npcs[id]
	npcs["rook"].marker_check = func(): return "!" if Game.at_stage("port_of_call", 1) else ""
	npcs["mags"].marker_check = func(): return "!" if Game.at_stage("port_of_call", 2) else ""
	npcs["sefa"].marker_check = func(): return "?" if Game.at_stage("hostile_takeover", 4) else ""
	npcs["ilsa"].marker_check = func(): return "!" if Game.at_stage("the_archive", 2) else ""
	npcs["pell"].marker_check = func():
		if not Game.quests.has("lost_mail"): return "!"
		if Game.at_stage("lost_mail", 1): return "?"
		return ""
	npcs["vexa"].marker_check = func():
		if not Game.quests.has("gauntlet"): return "!"
		if Game.at_stage("gauntlet", 2): return "?"
		return ""
	# Promenade crowd
	var folk := [
		["Tamsin", Color(0.9, 0.75, 0.62), Color(0.3, 0.55, 0.75), "", 20.0, 14.0, "Don't lean on the railings. My cousin leaned on the railings. He's fine, he just lives on a lower mesa now."],
		["Dov", Color(0.55, 0.4, 0.3), Color(0.85, 0.55, 0.25), "cap", 120.0, 16.0, "Krell doubled the docking fees. Then they doubled them again. I'm starting to think they're bad at maths on purpose."],
		["Ines", Color(0.72, 0.52, 0.4), Color(0.65, 0.35, 0.55), "", -60.0, 15.0, "The Archive's been here longer than the city. They built Halcyon around it, not the other way round."],
		["Brannoc", Color(0.82, 0.66, 0.55), Color(0.4, 0.45, 0.35), "goggles", -120.0, 18.0, "Jump pads are perfectly safe. Statistically. Mostly. Bring a friend to point and laugh."],
		["Lio", Color(0.6, 0.45, 0.38), Color(0.9, 0.85, 0.8), "", 100.0, 12.0, "I saw a man in Krell armour shouting at a vending machine yesterday. The machine won."],
		["Wren", Color(0.88, 0.7, 0.6), Color(0.35, 0.65, 0.6), "cap", 230.0, 14.0, "The Gauntlet's on tonight. Vexa says the robots are 'mostly' decommissioned. She says that every night."],
	]
	for f in folk:
		var nm: String = f[0]
		var line: String = f[6]
		var style := _style(f[1], Color(0.15, 0.1, 0.07), ["short", "long", "bun"][randi() % 3], f[2], f[2].darkened(0.3), Color(0.28, 0.27, 0.3), {"hat": f[3]})
		var npc := NPC.create(self, nm.to_lower(), nm, "", at.call(f[4], f[5]), randf() * 360.0, style, func():
			_talk([[nm, line]]))
		npc.wander = true

func _build_enemies() -> void:
	var dc := Skyport.centre("depot")
	var spawns := [
		["trooper", Vector3(-4, 0, 14), false], ["trooper", Vector3(8, 0, 8), false], ["trooper", Vector3(-12, 0, 6), false],
		["scrapper", Vector3(2, 0, 16), false], ["scrapper", Vector3(-4, 0, -2), false],
		["trooper", Vector3(10, 0, -6), false], ["trooper", Vector3(-6, 0, -14), true],
		["scrapper", Vector3(20, 0, -4), false], ["hornet", Vector3(0, 4, -4), false], ["hornet", Vector3(14, 4, 10), false],
		["bruiser", Vector3(-2, 0, -21), false],
	]
	for s in spawns:
		var p: Vector3 = dc + s[1]
		var e := Enemy.create(s[0], p + Vector3(0, 0.3, 0), s[2], "Krell Sergeant" if s[2] else "")
		e.aggro_range = 18.0
		add_child(e)
	# A lone scrapper and a hornet guarding parcels on the outer islets
	var e1 := Enemy.create("scrapper", Skyport.centre("isle_e", 0.3) + Vector3(-2, 0, 1))
	add_child(e1)
	var e2 := Enemy.create("hornet", Skyport.centre("isle_sw", 4.0))
	add_child(e2)
	if not Game.is_quest_done("hostile_takeover") and Game.quest_stage("hostile_takeover") <= 3:
		_spawn_korr()

func _spawn_korr() -> void:
	korr = Korr.new()
	korr.arena_center = reactor["arena"]
	add_child(korr)
	korr.global_position = reactor["arena"] + Vector3(0, 0.2, -7)
	korr.defeated.connect(_on_korr_defeated)
	korr.phase_changed.connect(_on_korr_phase)
	korr.call_drones.connect(_spawn_drones)
	markers["korr"] = korr

func _build_pickups() -> void:
	var pads_at := {
		"pad_h_pad": Skyport.point(9, 103, 0.6), "pad_h_depot": Skyport.point(72, -50, 0.6),
		"pad_h_arena": Skyport.point(-70, 86, 0.6), "pad_h_archive": Skyport.centre("archive", 0.6) + Vector3(2.5, 0, 0),
	}
	for id in pads_at:
		var p := Pickup.place(self, pads_at[id], "datapad", 1, id)
		if p:
			p.collected.connect(_on_datapad)
	var isles := ["isle_n", "isle_w", "isle_e", "isle_sw", "isle_far"]
	for i in isles.size():
		var p2 := Pickup.place(self, Skyport.centre(isles[i], 0.7) + Vector3(-1.5, 0, -1.5), "parcel", 1, "parcel_%d" % i)
		if p2:
			p2.collected.connect(_on_parcel)
	var first_parcel: Vector3 = Skyport.centre("isle_n", 1.0)
	_marker("parcel", first_parcel)
	for s in [[Vector2(70, -28), "health"], [Vector2(98, -14), "bolts"], [Vector2(80, -100), "health"], [Vector2(96, -100), "bolts"], [Vector2(-70, 70), "health"]]:
		Pickup.place(self, Skyport.point(s[0].x, s[0].y, 0.6), s[1], 25 if s[1] == "health" else 4)

func _build_player() -> void:
	player = Player.new()
	var start := Skyport.centre("pad", 0.5) + Vector3(0, 0, -11.0)
	checkpoint = start
	checkpoint_yaw = PI
	if Game.flags.has("checkpoint_h"):
		var cp: Array = Game.flags["checkpoint_h"]
		checkpoint = Vector3(cp[0], cp[1], cp[2])
		checkpoint_yaw = cp[3]
	var pos := start
	# Not if he was on a whale or a rail when the game was saved: there is nothing to stand on there now
	if Game.has_position and Game.player_position.y > Skyport.FALL_Y and Skyport.height_at(Game.player_position.x, Game.player_position.z) > -100.0:
		pos = Game.player_position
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
	menus.shop_title = "MAGS' ARMOURY"
	add_child(menus)
	menus.quit_to_menu.connect(func():
		get_tree().paused = false
		Game.in_menu = true
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _build_triggers() -> void:
	triggers = [
		[archive["gate_point"], 9.0, _on_reach_archive_gate],
		[depot["gate_point"], 7.0, _on_enter_depot],
		[reactor["arena"], 11.0, _on_enter_reactor_arena],
		[archive["inside_point"], 4.0, _on_enter_archive],
		[arena["centre"], 7.0, _on_enter_arena_ring],
	]

# ================================================================== map hooks
func map_info() -> Dictionary:
	var places := []
	for p in [["Landing pad", "pad"], ["The Promenade", "prom"], ["The Archive", "archive"], ["The Court", "court"], ["Krell depot", "depot"], ["Reactor deck", "reactor"], ["The Gauntlet", "arena"], ["The Cloudwharf", "wharf"], ["The nets", "nets"], ["The lookout", "lookout"]]:
		places.append([p[0], Skyport.MESAS[p[1]][0]])
	return {"title": "PORT HALCYON  -  HARBOUR CHART", "half": Skyport.HALF, "places": places}

func map_color(x: float, z: float) -> Color:
	var h := Skyport.height_at(x, z)
	if h < -100.0:
		var n := 0.5 + 0.5 * sin(x * 0.05) * sin(z * 0.04)
		return Color(0.62, 0.52, 0.66).lerp(Color(0.8, 0.66, 0.7), n * 0.5)
	match Skyport.mesa_of(x, z):
		"prom": return Color(0.86, 0.8, 0.68)
		"archive": return Color(0.92, 0.92, 0.95)
		"depot": return Color(0.62, 0.58, 0.45)
		"reactor": return Color(0.45, 0.42, 0.42)
		"arena": return Color(0.62, 0.45, 0.68)
		"pad": return Color(0.6, 0.6, 0.62)
		"": return Color(0.95, 0.75, 0.4)
	return Color(0.82, 0.75, 0.62)

# ================================================================== state
func _restore_state() -> void:
	# Saves made mid-fight restart the fight
	if Game.at_stage("hostile_takeover", 3):
		Game.quests["hostile_takeover"]["stage"] = 2
	if Game.at_stage("gauntlet", 1):
		Game.quests["gauntlet"]["stage"] = 0
	_set_depot_barrier(not (Game.is_quest_active("hostile_takeover") or Game.is_quest_done("hostile_takeover")))
	_set_archive_door(Game.quests.has("the_archive"))
	for i in 3:
		if Game.flags.has("gen_%d" % i):
			generators[i].set_broken(true)
	for i in 3:
		if Game.flags.has("proj_%d" % i):
			_light_projector(i)
	archive["chart"].visible = Game.quest_stage("the_archive") >= 2 or Game.is_quest_done("the_archive")
	if Game.quests.has("the_archive"):
		_move_archivists_inside()
	player.equip("scattergun" if Game.weapons.has("scattergun") and not Game.weapons.has("blaster") else "blaster")

func _set_depot_barrier(closed: bool) -> void:
	depot["barrier_mesh"].visible = closed
	depot["barrier_col"].disabled = not closed

func _set_archive_door(open: bool) -> void:
	archive["door_mesh"].visible = not open
	archive["door_col"].disabled = open

func _move_archivists_inside() -> void:
	var c := Skyport.centre("archive")
	var ip: Vector3 = archive["inside_point"]
	var dir := (ip - c).normalized()
	var face := rad_to_deg(atan2(dir.x, dir.z))
	for pair in [["sefa", 1.8], ["ilsa", -1.8]]:
		var n: NPC = npcs[pair[0]]
		var p: Vector3 = c + dir * 1.5 + dir.cross(Vector3.UP) * pair[1]
		n.position = p
		n._home = p
		n._target = p
		n._base_yaw = deg_to_rad(face)
		n.model.rotation.y = n._base_yaw

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags["checkpoint_h"] = [pos.x, pos.y, pos.z, yaw]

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
		if player.is_on_floor() and not player.dead and not _korr_fight and _arena_round == 0:
			Game.player_position = player.global_position
			Game.has_position = true
	if dialogue.active or menus.is_open():
		_ui_cooldown = 0.25
	else:
		_ui_cooldown -= delta
	player.controls_enabled = _ui_cooldown <= 0.0 and not _launching and not _recovering
	# Decoration
	var orrery: Node3D = prom["orrery"]
	orrery.rotation.y += delta * 0.1
	for i in 4:
		var arm: Node3D = orrery.get_node("Arm%d" % i)
		arm.rotation.y += delta * (0.6 - i * 0.12)
	for s in skiffs:
		s[0].rotation.y += delta * s[1]
	var tsec := Time.get_ticks_msec() * 0.001
	for p in pads:
		for k in 3:
			var ring: Node3D = p[0].get_node("Ring%d" % k)
			ring.position.y = 0.4 + fmod(tsec * 1.2 + k * 0.5, 1.5)
	if depot.has("lift_ring"):
		depot["lift_ring"].visible = Game.quest_stage("hostile_takeover") >= 2 or Game.is_quest_done("hostile_takeover")
	_run_plant(delta, tsec)
	_update_safety(delta)
	_update_jump_pads(delta)
	_update_arena(delta)

var _arc_t := 1.0
var _core_calm := false

## The Krell plant at work: the crane's load swings, the dropship rides at its moorings, the rings turn round the core and it
## throws sparks at the claws. Once the port has it back it burns blue, and quietly.
func _run_plant(delta: float, t: float) -> void:
	var far := player.global_position.distance_to(reactor["core_top"])
	if far > 170.0:
		return
	(depot["crane_load"] as Node3D).rotation = Vector3(sin(t * 0.7) * 0.05, 0, cos(t * 0.55) * 0.06)
	(depot["dropship"] as Node3D).position.y = Skyport.MESAS["depot"][2] + 1.6 + sin(t * 0.8) * 0.3
	var calm := Game.is_quest_done("hostile_takeover")
	for i in 2:
		(reactor["rings"][i] as Node3D).rotate_y(delta * (1.3 if i == 0 else -1.8) * (0.35 if calm else 1.0))
	var plasma := reactor["plasma"] as MeshInstance3D
	plasma.rotation.y -= delta * 2.2
	plasma.scale = Vector3(1.0 + sin(t * 7.0) * 0.05, 1.0, 1.0 + cos(t * 8.3) * 0.05)
	if calm and not _core_calm:
		_core_calm = true
		plasma.material_override = Build.glow(Color(0.45, 0.85, 1.0), 2.4)
	_arc_t -= delta
	if _arc_t < 0.0 and far < 70.0 and not calm:
		_arc_t = randf_range(0.5, 1.6)
		FX.beam(reactor["core_top"], (reactor["claw_tips"] as Array).pick_random(), Color(1.0, 0.62, 0.3), 0.16, 0.14)

func _update_safety(delta: float) -> void:
	if _recovering or player.dead:
		return
	if player.global_position.y < Skyport.FALL_Y:
		_fall_recover()
		return
	_safe_t -= delta
	if _safe_t > 0.0 or not player.is_on_floor():
		return
	_safe_t = 0.3
	var p := player.global_position
	for o in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
		if Skyport.height_at(p.x + o.x, p.z + o.z) < -100.0:
			return
	_safe_pos = p

func _fall_recover() -> void:
	_recovering = true
	Sfx.play("hurt", -2.0, 0.7)
	if _arena_round > 0:
		_arena_fail("Out of the ring! That's a loss, courier.")
	await hud.fade_to(1.0, 0.35).finished
	player.recover_from_fall(_safe_pos + Vector3.UP * 0.3, player._facing)
	await get_tree().create_timer(0.2).timeout
	hud.fade_to(0.0, 0.5)
	_recovering = false
	player.take_damage(10.0, player.global_position, "fall")
	if not player.dead:
		Game.say("Pip", ["Caught you. The emergency tether is not a toy.", "That's a long way down. Let's not.", "Tether engaged. You're welcome."].pick_random())

func _update_jump_pads(delta: float) -> void:
	_pad_cd -= delta
	if _pad_cd > 0.0 or not player.is_on_floor() or player.dead or not player.controls_enabled:
		return
	var pp := player.global_position
	for p in pads:
		var n: Node3D = p[0]
		var d := Vector2(pp.x - n.global_position.x, pp.z - n.global_position.z).length()
		if d < 1.3 and abs(pp.y - n.global_position.y) < 1.2:
			var target: Vector3 = p[1]
			var t: float = clamp(Vector2(target.x - pp.x, target.z - pp.z).length() / 28.0, 1.0, 1.9)
			player.launch_to(target, t)
			_pad_cd = t + 0.3
			Sfx.play("boost", 0.0, 0.8)
			FX.ring(n.global_position + Vector3.UP * 0.3, Color(0.3, 0.95, 1.0), 3.0, 0.4)
			return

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
		if Vector2(p.x - c.x, p.z - c.z).length() < t[1] and abs(p.y - c.y) < 6.0:
			t[2].call()

func _check_area() -> void:
	var p := player.global_position
	var id := Skyport.mesa_of(p.x, p.z)
	if id != "" and id != _area and player.is_on_floor():
		_area = id
		if AREA_NAMES.has(id) and not _korr_fight and _arena_round == 0:
			hud.show_area(AREA_NAMES[id])

func _update_dynamic_markers() -> void:
	for g in generators:
		if not g.broken:
			markers["generator"].global_position = g.global_position + Vector3.UP * 2.0
			break
	for i in 3:
		if not Game.flags.has("proj_%d" % i):
			markers["projector"].global_position = archive["projectors"][i].global_position
			break
	var best: Node3D = null
	var bd := 1e9
	for n in get_children():
		if n is Pickup and n.kind == "parcel":
			var d: float = n.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = n
	if best:
		markers["parcel"].global_position = best.global_position

# ================================================================== dialogue helpers
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

# ================================================================== arrival
func _intro() -> void:
	Game.flags["halcyon_intro"] = true
	_set_checkpoint(checkpoint, checkpoint_yaw)
	player.controls_enabled = false
	hud.fade.color.a = 1.0
	hud.fade_to(0.0, 1.5)
	await get_tree().create_timer(1.2).timeout
	hud.show_area("EPISODE 2\nTHE ARCHIVE")
	await get_tree().create_timer(2.2).timeout
	hud.show_area("PORT HALCYON\nThe city above the clouds")
	await get_tree().create_timer(1.0).timeout
	_talk([
		["Pip", "Port Halcyon. Forty thousand people living on rocks that float for reasons nobody fully understands."],
		["Ilsa", "Gravitic anomalies, Pip. They're very well understood. Mostly."],
		["Jax", "As long as they keep floating until we leave. Where's this Archive?"],
		["Ilsa", "The west spire - across the Promenade and over the bridge. I'll go ahead and find Sefa, the head archivist."],
		["Ilsa", "And Jax? Keep to the walkways. It's a long way down."],
		["Jax", "I've got a jetpack-boot combo and a robot that nags me. I'll be fine."],
		["Pip", "I prefer 'safety advisor'."],
	], func():
		Game.quest_updated.emit("port_of_call")
		Game.notify.emit("Jump pads launch you between mesas. Fall off and Pip's tether pulls you back (it stings).", Color(0.85, 0.9, 0.95))
		Game.save_game())

# ================================================================== the Kestrel
func _on_ship_hatch() -> void:
	var opts := []
	if Game.at_stage("the_archive", 3) or Game.is_quest_done("the_archive"):
		opts.append(["Launch for Tessaly.", _launch_tessaly])
	if Game.quests.has("far_side"):
		opts.append(["Fly to Solenne.", _travel_solenne])
	if Game.quests.has("lane_seven"):
		opts.append(["Fly to Embrys.", _travel_embrys])
	if Game.quests.has("deep_water"):
		opts.append(["Fly to Oriel.", _travel_oriel])
	if Game.quests.has("foundry_fall"):
		opts.append(["Fly to Kaldra.", _travel_kaldra])
	if Game.quests.has("off_the_edge"):
		opts.append(["Fly to Meridian.", _travel_meridian])
	if Game.quests.has("the_garden"):
		opts.append(["Fly to Seren.", _travel_seren])
		if Game.quests.has("homecoming"):
			opts.append(["Fly home to Haven Falls (Verdance).", _travel_haven])
			if Game.quests.has("return_to_sender"):
				opts.append(["Fly to Vesper.", _travel_vesper])
				if Game.quests.has("returns_desk") or Game.at_stage("dead_letters", 1):
					opts.append(["Fly to Farthing.", _travel_farthing])
					if Game.quests.has("golden_ticket"):
						opts.append(["Fly to Jubilee.", _travel_jubilee])
	opts.append(["Fly back to Verdance.", _travel_verdance])
	opts.append(["Not yet.", func(): pass])
	_talk([
		["Pip", "Where to, captain?" if not Game.at_stage("the_archive", 3) else "Coordinates for Tessaly are locked in. Ilsa's aboard."],
		_choice(opts),
	])

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.bolts = Game.max_bolts
	Game.stats_changed.emit()
	_set_checkpoint(Skyport.centre("pad", 0.5) + Vector3(0, 0, -11.0), PI)
	Game.player_position = player.global_position
	Game.has_position = true
	if Game.save_game():
		Game.notify.emit("Game saved. Health and bolts restored.", Color(0.5, 1.0, 0.6))
	Sfx.play("pickup", -2.0, 0.7)

func _travel_verdance() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "verdance"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/jungle.tscn")

func _travel_solenne() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "solenne"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/solenne.tscn")

func _travel_meridian() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "meridian"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/meridian.tscn")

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

func _travel_seren() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "seren"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/seren.tscn")

func _travel_kaldra() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "kaldra"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/kaldra.tscn")

func _travel_oriel() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "oriel"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/oriel.tscn")

func _travel_embrys() -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = "embrys"
	Game.has_position = false
	Game.save_game()
	await hud.fade_to(1.0, 1.0).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/embrys.tscn")

func _launch_tessaly() -> void:
	_launching = true
	player.controls_enabled = false
	if Game.is_quest_active("the_archive"):
		Game.advance_quest("the_archive")
	Game.location = "space"
	Game.flags["flight_leg"] = "halcyon"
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
	t.parallel().tween_callback(Structures.ship_landed.bind(ship_root, false)).set_delay(1.3)
	t.tween_property(ship_root, "position", sp + Vector3(0, 120, 320), 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(ship_root, "rotation_degrees:x", -22.0, 1.0)
	var follow := func(_v: float):
		cam.look_at(ship_root.global_position + Vector3(0, 2, 0))
	t.parallel().tween_method(follow, 0.0, 1.0, 3.0)
	await t.finished
	await hud.fade_to(1.0, 0.6).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/flight.tscn")

# ================================================================== Port of Call
func _on_reach_archive_gate() -> void:
	if not Game.at_stage("port_of_call", 0) or dialogue.active:
		return
	_set_checkpoint(archive["gate_point"], player._facing)
	_talk([
		["Sefa", "Ilsa! You got my message. I half hoped you hadn't."],
		["Ilsa", "Sefa, why are the doors sealed? The Archive has never been closed. Not once in three hundred years."],
		["Sefa", "Krell Consolidated bought the port's security contract last month. Their commander, a man called Silas Korr, sealed the Archive for an 'asset review'."],
		["Sefa", "He's searching for something. He's had people tearing through the lower stacks for weeks."],
		["Ilsa", "Something like this, maybe."],
		["Pip", "The lens from the observatory. That would explain why Krell were digging on Verdance."],
		["Jax", "So Krell want the lens, and the lens needs the Archive. Who can open the door?"],
		["Sefa", "Only the override key, and Korr keeps that at the Krell depot on the east mesa."],
		["Sefa", "Talk to Harbourmaster Rook on the Promenade first. Nobody knows this port better, and nobody hates Krell more."],
		["Jax", "Sounds like my kind of harbourmaster."],
	], func(): Game.advance_quest("port_of_call"))

func _talk_rook() -> void:
	if Game.at_stage("port_of_call", 1):
		_talk([
			["Rook", "You're the courier who walked out of the Verdance jungle with Krell's excavator in pieces? News travels fast up here."],
			["Jax", "Jax Vega. I hear you're not a Krell fan either."],
			["Rook", "They took my security contract, doubled the docking fees and shot down the mail drone. 'Fan' isn't the word."],
			["Rook", "Their depot's on the east mesa, behind a barrier on the bridge. I've still got the harbour override codes - I can drop that barrier whenever you're ready."],
			["Rook", "But you're not walking in there with a courier pistol. Korr's people wear proper armour."],
			["Rook", "Go and see Mags at the armoury, west side of the Promenade. Tell her I'm calling in my favour."],
			["Jax", "A favour from the harbourmaster. I'm moving up in the world."],
		], func(): Game.advance_quest("port_of_call"))
		return
	if Game.at_stage("hostile_takeover", 0):
		_talk([["Rook", "Barrier's down. Cross the east bridge and give Krell my regards. Loudly."]])
		return
	_talk([
		["Rook", ["Halcyon's been a free port for three centuries. Krell won't change that on my watch.", "Pad Seven is yours as long as you need it. No docking fees for friends.", "The jump pads were my idea. The safety tether was my wife's."].pick_random()],
	])

func _talk_mags() -> void:
	if Game.at_stage("port_of_call", 2):
		_talk([
			["Mags", "Rook sent you? Then Rook's paying. Lucky you."],
			["Mags", "This is the Breaker Scattergun. Nine pellets, one pump, zero arguments."],
			["Jax", "Zero arguments. I like that."],
			["Mags", "Up close it'll knock a Krell trooper clean off a mesa. Use it on the depot and you'll see what I mean."],
			["Mags", "When you've got credits, come back. I upgrade everything I sell, and I sell everything."],
		], func():
			Game.give_weapon("scattergun")
			player.equip("scattergun")
			player._update_weapon_visibility()
			Sfx.play("pickup")
			Game.notify.emit("Got the Breaker Scattergun  (4)  -  devastating up close, knocks enemies back", Color(1.0, 0.5, 0.65))
			Game.advance_quest("port_of_call")
			_set_depot_barrier(false)
			get_tree().create_timer(2.5).timeout.connect(func():
				Game.say("Rook", "Barrier on the east bridge is down. Good hunting, courier.")))
		return
	_talk([
		["Mags", ["Back for more? Good. Customers who come back are customers who survived.", "Everything in here is either loaded or about to be.", "If it shoots, I can make it shoot harder."].pick_random()],
		_choice([
			["Let's see the upgrades.", func(): menus.open("shop")],
			["Just browsing.", func(): pass],
		]),
	])

# ================================================================== Hostile Takeover
func _on_enter_depot() -> void:
	if not Game.at_stage("hostile_takeover", 0) or dialogue.active:
		return
	_set_checkpoint(depot["gate_point"], player._facing)
	Game.advance_quest("hostile_takeover")
	Game.say("Pip", "Three barrier nodes are keeping the depot locked down. Knock them out and the reactor lift should open.")
	get_tree().create_timer(4.0).timeout.connect(func():
		Game.say("Krell PA", "Attention: unauthorised courier on site. Security teams, engage."))

func _on_generator_destroyed(g: ShieldGenerator) -> void:
	var i := generators.find(g)
	Game.flags["gen_%d" % i] = true
	var left := 0
	for gg in generators:
		if not gg.broken:
			left += 1
	if Game.at_stage("hostile_takeover", 1):
		Game.add_quest_counter("hostile_takeover")
	if left == 0:
		Game.say("Pip", "That's the last node! The reactor lift is live - south edge of the depot.")
	else:
		Game.say("Pip", "Node down. %d to go." % left)

func _ride_lift(down: bool) -> void:
	player.controls_enabled = false
	_launching = true
	Sfx.play("engine", -6.0, 1.4)
	await hud.fade_to(1.0, 0.5).finished
	var to: Vector3
	var yaw: float
	if down:
		to = reactor["lift"] + Vector3(0, 0.5, -3.0)
		yaw = PI
	else:
		to = depot["lift"] + Vector3(0, 0.5, 3.0)
		yaw = 0.0
	player.recover_from_fall(to, yaw)
	_safe_pos = to
	_set_checkpoint(to, yaw)
	await get_tree().create_timer(0.4).timeout
	_launching = false
	hud.fade_to(0.0, 0.6)
	if down and Game.at_stage("hostile_takeover", 2) and not Game.flags.has("korr_met"):
		Game.say("Pip", "Reactor deck. I'm reading one heavily armoured life sign. Guess who.")

func _on_enter_reactor_arena() -> void:
	if not Game.at_stage("hostile_takeover", 2) or _korr_fight or dialogue.active or korr == null:
		return
	if Game.flags.has("korr_met"):
		_talk([
			["Korr", "Back for another round? I admire persistence. It's very billable."],
			["Jax", "Let's skip the speech this time."],
		], _start_korr)
		return
	Game.flags["korr_met"] = true
	_talk([
		["Korr", "The courier. I read your file on the way up. Freelancer, no fixed contract, a habit of breaking things that don't belong to you."],
		["Jax", "And you're the guy who locks up libraries."],
		["Korr", "I secure assets. That lens belongs to Krell Consolidated. So, as of last month, does this port."],
		["Jax", "Funny. Nobody here seems to know that."],
		["Korr", "They will. Hand over the lens, or I take it off what's left of you."],
		["Jax", "I've got a better idea. You hand over the key, and I don't throw you in the clouds."],
		["Korr", "...I was hoping you'd say that."],
	], _start_korr)

func _start_korr() -> void:
	_korr_fight = true
	Game.advance_quest("hostile_takeover")
	hud.show_area("COMMANDER SILAS KORR")
	Sfx.set_music("battle")
	korr.activate()
	Game.notify.emit("Korr's grenades leave red warning circles. Keep moving. There are no railings here.", Color(1.0, 0.7, 0.4))

func _on_korr_phase(phase: int) -> void:
	if phase == 2:
		Game.say("Korr", "Drones! Pin him down!")
	elif phase == 3:
		Game.say("Pip", "Kinetic barrier! Bullets just bounce off it - get in close and crack it with the wrench!")

func _spawn_drones(count: int) -> void:
	for i in count:
		var a := randf() * TAU
		var p: Vector3 = reactor["arena"] + Vector3(sin(a) * 10.0, 5.0, cos(a) * 10.0)
		var e := Enemy.create("hornet", p)
		e.aggro_range = 60.0
		e.drop_bolts = true
		add_child(e)
		e.active = true
		FX.ring(p, Color(1.0, 0.6, 0.2), 2.0, 0.4)

func _on_korr_defeated() -> void:
	_korr_fight = false
	Sfx.set_music("city")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(reactor["arena"]) < 30.0:
			e.take_damage(9999.0, e.global_position, "")
	await get_tree().create_timer(1.2).timeout
	_talk([
		["Korr", "...Not bad, courier. Not bad at all."],
		["Jax", "The key, Korr."],
		["Korr", "Take it. Krell doesn't need a door when it can buy the building."],
		["Korr", "Enjoy your library. I'll see you on Tessaly."],
		["Jax", "How do you know about -"],
	], func():
		korr.escape()
		Sfx.play("boost", 0.0, 0.5)
		await get_tree().create_timer(2.0).timeout
		Game.say("Pip", "He's gone. Jet rig, very expensive. He dropped the override key, though!")
		Sfx.play("pickup")
		Game.notify.emit("Got the Archive override key", Color(1.0, 0.85, 0.4))
		Game.advance_quest("hostile_takeover")
		markers.erase("korr")
		korr = null)

func _talk_sefa() -> void:
	if Game.at_stage("hostile_takeover", 4):
		_talk([
			["Sefa", "Is that - you actually got the key from Korr?"],
			["Jax", "He sends his regards. And his threats. Mostly threats."],
			["Ilsa", "He knew about Tessaly, Jax. Before we did."],
			["Sefa", "Then we'd better find out what he knows. Override accepted - the Archive is open. Come inside, both of you."],
		], func():
			Game.advance_quest("hostile_takeover")
			_set_archive_door(true)
			Sfx.play("shield", 0.0, 0.7)
			_move_archivists_inside())
		return
	if Game.quests.has("the_archive"):
		_talk([["Sefa", ["Mind the stacks. Some of those records are older than the city.", "Two hundred years I've waited to see those projectors turn. Well - the Archive has. I've only waited forty.", "Every chart in here was copied by hand from the Veil-builders' originals."].pick_random()]])
		return
	if Game.at_stage("hostile_takeover", 0) or Game.at_stage("hostile_takeover", 1) or Game.at_stage("hostile_takeover", 2) or Game.at_stage("hostile_takeover", 3):
		_talk([["Sefa", "The override key is somewhere in the Krell depot. Please be careful - Korr is not a reasonable man."]])
		return
	_talk([["Sefa", "Rook is on the Promenade, by the harbour office. Tell him Sefa sent you."]])

func _talk_ilsa() -> void:
	if Game.at_stage("the_archive", 2):
		_talk([
			["Ilsa", "Look at it. The lens is focusing the chart. That's not a map of our sky - that's Tessaly. From the inside."],
			["Sefa", "A Veil-builder vault under the Tessaly ice. The old surveys called it a myth."],
			["Ilsa", "Myths don't usually come with coordinates."],
			["Jax", "And Korr already knows about it. He'll have a head start."],
			["Ilsa", "Jax, I can't pay you much. The university pays me in 'prestige', and that doesn't buy fuel -"],
			["Jax", "You had me at 'nobody's been there'. Besides, I don't like being threatened by people in matching jackets."],
			["Ilsa", "Then let's go. I'll meet you at the Kestrel."],
		], func():
			Game.advance_quest("the_archive")
			var pc := Skyport.centre("pad")
			npcs["ilsa"].position = pc + Vector3(4, 0, -5)
			npcs["ilsa"]._home = npcs["ilsa"].position
			npcs["ilsa"]._target = npcs["ilsa"].position
			markers["npc_ilsa"] = npcs["ilsa"])
		return
	if Game.quests.has("the_archive") and Game.quest_stage("the_archive") < 2:
		_talk([["Ilsa", "The three projectors are aligned to fixed stars. Turn each one to face the central plinth and the lens should do the rest."]])
		return
	if Game.at_stage("the_archive", 3) or Game.is_quest_done("the_archive"):
		_talk([["Ilsa", "Tessaly's waiting. Whenever you're ready, captain."]])
		return
	_talk([["Ilsa", ["Sefa and I studied together. She was always the clever one. Don't tell her I said that.", "Korr wants the lens. He's not getting it.", "The Archive was here before the city. Before most cities."].pick_random()]])

# ================================================================== The Archive
func _on_enter_archive() -> void:
	if not Game.at_stage("the_archive", 0):
		return
	Game.advance_quest("the_archive")
	hud.show_area("THE ARCHIVE")
	Game.say("Sefa", "The three star projectors. They haven't turned in two hundred years. Align them and the lens should do the rest.")

func _align_projector(i: int) -> void:
	Game.flags["proj_%d" % i] = true
	_light_projector(i)
	Sfx.play("crystal", 0.0, 0.8 + i * 0.15)
	Game.add_quest_counter("the_archive")
	if Game.quest_stage("the_archive") >= 2:
		archive["chart"].visible = true
		archive["chart"].scale = Vector3.ONE * 0.1
		create_tween().tween_property(archive["chart"], "scale", Vector3.ONE, 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("levelup", -2.0, 0.8)
		Game.say("Pip", "Oh. Oh, that's beautiful. Ilsa - you need to see this.")
	else:
		Game.say("Pip", ["One down. The light's bending toward the centre.", "Two! The lens is humming. I didn't know lenses could hum."][min(Game.quests["the_archive"]["counter"], 1)])

func _light_projector(i: int) -> void:
	var head: Node3D = archive["projectors"][i]
	var target: Vector3 = Skyport.centre("archive", 4.2)
	head.look_at(target, Vector3.UP, true)
	head.get_node("Lens").material_override = Build.glow(Color(0.5, 0.9, 1.0), 4.0)
	var beam: MeshInstance3D = head.get_node("Beam")
	var from := head.global_position
	beam.visible = true
	beam.global_position = (from + target) * 0.5
	var dir := (target - from).normalized()
	beam.look_at(beam.global_position + dir, Vector3.UP if abs(dir.y) < 0.99 else Vector3.RIGHT)
	beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	beam.scale = Vector3(1, from.distance_to(target), 1)

# ================================================================== side jobs
func _talk_juno() -> void:
	_talk([
		["Juno", ["Welcome to the Gilded Comet. Best view in the city, worst coffee in the sector.", "Korr's troopers drink here. They tip in Krell scrip. It's worth nothing, so they tip a lot.", "Vexa's Gauntlet is on the west mesa. Win it once and you'll never buy your own drink in here again."].pick_random()],
		_choice([
			["What's the word on Korr?", func():
				dialogue.replace_remaining([
					["Juno", "Ex-military. Krell hired him to 'secure' three colonies last year. Two of them don't exist any more, on paper."],
					["Juno", "He's been asking every spacer in here about Tessaly. Paying well, too."],
				])],
			["Tell me about the Veil.", func():
				dialogue.replace_remaining([
					["Juno", "The Veil's the nebula out past the trade lanes. Ships go in, ships mostly come out, nobody's quite sure what's on the other side."],
					["Juno", "The people who built the Archive came from there. Or went there. Depends who's telling it."],
				])],
			["Just looking around.", func(): pass],
		]),
	])

func _talk_pell() -> void:
	if not Game.quests.has("lost_mail"):
		_talk([
			["Pell", "Oh! A courier. A real one, with a ship and a - is that a robot? Wonderful."],
			["Pell", "Krell shot down my mail drone over the harbour. Five parcels scattered across the outer islets, and my knees don't do jump pads."],
			["Jax", "Neither do most people's. I'll get your parcels, Pell."],
			["Pell", "Bless you. The jump pads on the Promenade, the landing pad, the depot, the Archive and the arena will get you out to all of them."],
		], func():
			Game.start_quest("lost_mail")
			var have := 0
			for k in 5:
				if Game.collected.has("parcel_%d" % k):
					have += 1
			Game.quests["lost_mail"]["counter"] = have
			if have >= 5:
				Game.advance_quest("lost_mail")
			Game.quest_updated.emit("lost_mail"))
		return
	if Game.at_stage("lost_mail", 1):
		_talk([
			["Pell", "All five! And barely a scorch mark. You're a credit to the profession."],
			["Jax", "Neither snow nor rain nor Krell Consolidated."],
			["Pell", "Here - your delivery fee, plus a little extra for the jump pads."],
		], func(): Game.advance_quest("lost_mail"))
		return
	_talk([["Pell", ["Halcyon Post: three hundred years without losing a parcel. Well. Until last week.", "If you ever want a steady job, the post is always hiring.", "Rook says you're the best thing to happen to this port in years. Rook doesn't say that sort of thing."].pick_random()]])

func _on_parcel(_p: Pickup) -> void:
	var have := 0
	for k in 5:
		if Game.collected.has("parcel_%d" % k):
			have += 1
	Game.notify.emit("Found a lost parcel  (%d / 5)" % have, Color(1.0, 0.75, 0.4))
	if Game.at_stage("lost_mail", 0):
		Game.add_quest_counter("lost_mail")
	elif not Game.quests.has("lost_mail") and have == 1:
		Game.say("Pip", "This parcel's addressed to Halcyon Post. Somebody on the Promenade is missing their mail.")

func _on_datapad(p: Pickup) -> void:
	var pad: Array = QuestData.DATAPADS.get(p.uid, ["Datapad", ""])
	Game.notify.emit("Record found: %s  (J to read)" % pad[0], Color(0.4, 0.9, 1.0))
	Game.add_xp(20)

# ================================================================== the Gauntlet
func _talk_vexa() -> void:
	if not Game.quests.has("gauntlet"):
		_talk([
			["Vexa", "Well, well. The famous courier. The crowd's been waiting for someone like you, darling."],
			["Vexa", "The Halcyon Gauntlet. Three rounds of Krell salvage, reprogrammed with a bad attitude. Survive all three and the purse is yours."],
			["Jax", "And if I fall off the edge?"],
			["Vexa", "Then you lose, and the crowd gets a lovely story. Step into the ring when you're ready."],
		], func(): Game.start_quest("gauntlet"))
		return
	if Game.at_stage("gauntlet", 2):
		_talk([
			["Vexa", "Spectacular! The crowd hasn't screamed like that since the robot caught fire. Twice."],
			["Vexa", "Your purse, champion. Come back any time - I'll find something nastier."],
		], func(): Game.advance_quest("gauntlet"))
		return
	if Game.is_quest_done("gauntlet"):
		_talk([
			["Vexa", "Back for an encore? Same rules. The purse is smaller - you're not a surprise any more."],
			_choice([
				["Run it again.", func():
					_arena_replay = true
					Game.say("Vexa", "Step into the ring, champion!")],
				["Maybe later.", func(): pass],
			]),
		])
		return
	_talk([["Vexa", "The ring's waiting, darling. Step into the centre when you're ready."]])

func _on_enter_arena_ring() -> void:
	if _arena_round > 0 or dialogue.active:
		return
	if Game.at_stage("gauntlet", 0) or _arena_replay:
		_arena_replay = false
		if Game.at_stage("gauntlet", 0):
			Game.advance_quest("gauntlet")
		_set_checkpoint(arena["centre"] + (npcs["vexa"].global_position - arena["centre"]).normalized() * 12.0 + Vector3.UP * 0.5, player._facing)
		_arena_round = 1
		_arena_wait = 3.0
		Sfx.set_music("battle")
		hud.show_area("ROUND 1")
		Game.say("Vexa", "Ladies, gentlemen and assorted machines - the courier steps into the ring!")

func _update_arena(delta: float) -> void:
	if _arena_round <= 0:
		return
	var p := player.global_position
	var ac: Vector3 = arena["centre"]
	if Vector2(p.x - ac.x, p.z - ac.z).length() > 21.0 and not _recovering:
		_arena_fail("Leaving the ring? That's a forfeit, darling!")
		return
	_arena_enemies = _arena_enemies.filter(func(e): return is_instance_valid(e) and e.is_inside_tree() and e.hp > 0.0)
	if _arena_wait > 0.0:
		_arena_wait -= delta
		if _arena_wait <= 0.0:
			_spawn_wave(_arena_round)
		return
	if _arena_enemies.is_empty():
		if _arena_round >= 3:
			_arena_win()
		else:
			_arena_round += 1
			_arena_wait = 3.5
			hud.show_area("ROUND %d" % _arena_round)
			Sfx.play("objective")
			Game.say("Vexa", ["Not bad! Let's turn it up.", "The crowd wants more. So do I."][_arena_round - 2])

func _spawn_wave(round_no: int) -> void:
	var ac: Vector3 = arena["centre"]
	var waves := {
		1: [["scrapper", false], ["scrapper", false], ["scrapper", false], ["scrapper", false]],
		2: [["trooper", false], ["trooper", false], ["trooper", false], ["hornet", false], ["hornet", false]],
		3: [["bruiser", true], ["trooper", false], ["trooper", false], ["scrapper", false], ["scrapper", false]],
	}
	var list: Array = waves[round_no]
	for i in list.size():
		var a := i * TAU / list.size() + randf() * 0.4
		var pos := ac + Vector3(sin(a) * 10.0, 0.4 if list[i][0] != "hornet" else 4.0, cos(a) * 10.0)
		var e := Enemy.create(list[i][0], pos, list[i][1], "Grinder" if list[i][1] else "")
		e.aggro_range = 60.0
		e.drop_bolts = true
		add_child(e)
		e.active = true
		_arena_enemies.append(e)
		FX.ring(pos, Color(1.0, 0.35, 0.65), 2.5, 0.45)
		FX.flash(pos + Vector3.UP, Color(1.0, 0.5, 0.8), 1.0, 0.2)
	Sfx.play("alarm", -4.0, 1.2)

func _arena_clear() -> void:
	for e in _arena_enemies:
		if is_instance_valid(e):
			FX.flash(e.global_position + Vector3.UP, Color(1.0, 0.5, 0.8), 1.0, 0.2)
			e.queue_free()
	_arena_enemies.clear()
	_arena_round = 0
	Sfx.set_music("city")

func _arena_fail(line: String) -> void:
	_arena_clear()
	if Game.at_stage("gauntlet", 1):
		Game.quests["gauntlet"]["stage"] = 0
		Game.quest_updated.emit("gauntlet")
	Game.say("Vexa", line)
	Game.notify.emit("Gauntlet lost. Step back into the ring to try again.", Color(1.0, 0.5, 0.6))
	if Game.is_quest_done("gauntlet"):
		_arena_replay = true

func _arena_win() -> void:
	_arena_round = 0
	Sfx.set_music("city")
	Sfx.play("complete")
	hud.show_area("GAUNTLET CLEARED")
	if Game.at_stage("gauntlet", 1):
		Game.advance_quest("gauntlet")
		Game.say("Vexa", "And the courier is still standing! Come and collect your purse, champion!")
	else:
		Game.add_credits(60)
		Game.add_xp(60)
		Game.notify.emit("Encore purse: +60 credits  +60 XP", Color(1.0, 0.8, 0.3))
		Game.say("Vexa", "Still got it, champion!")

# ================================================================== death
func _on_player_died() -> void:
	Sfx.play("hurt", 0.0, 0.6)
	player.controls_enabled = false
	await hud.fade_to(1.0, 1.0).finished
	if _korr_fight and korr:
		_korr_fight = false
		Sfx.set_music("city")
		korr.queue_free()
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(reactor["arena"]) < 30.0:
				e.queue_free()
		_spawn_korr()
		Game.quests["hostile_takeover"]["stage"] = 2
		Game.quest_updated.emit("hostile_takeover")
	if _arena_round > 0:
		_arena_fail("Down goes the courier! Better luck next time, darling.")
	for p in get_tree().get_nodes_in_group("enemy"):
		if p.global_position.distance_to(checkpoint) < 25.0:
			p.global_position = p.home
			p.active = false
	player.respawn(checkpoint, checkpoint_yaw)
	_safe_pos = checkpoint
	await get_tree().create_timer(0.4).timeout
	hud.fade_to(0.0, 0.8)
	Game.say("Jax", ["Still in one piece. Mostly.", "Okay. New plan.", "That was a warm-up."].pick_random())
