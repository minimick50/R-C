extends Node
## Camera and staging tools for checking art, animation and performance. Not part of the game.
## Run through _test.gd with CC_TEST=script CC_SCRIPT=/path/to/steps.gd, where steps.gd has: func run(L) -> void.

const ORDER := ["jungle", "halcyon", "tessaly", "solenne", "embrys", "oriel", "kaldra", "meridian", "seren", "haven", "vesper", "farthing", "jubilee"]
const LOCATION := {"jungle": "verdance"}
const QUESTS := {
	"jungle": ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff"],
	"halcyon": ["port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail"],
	"tessaly": ["cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw"],
	"solenne": ["far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express"],
	"embrys": ["lane_seven", "cold_feet", "refinery_run", "heart_of_forge", "glass_act", "slagjaw"],
	"oriel": ["deep_water", "light_work", "siege_lines", "ascendant", "pearl_diver", "hesk"],
	"kaldra": ["foundry_fall", "heavy_lifting", "board_meeting", "great_forge", "spare_parts", "grinder"],
	"meridian": ["off_the_edge", "the_long_road", "toll_road", "the_lantern", "wayfinding", "collector"],
	"seren": ["the_garden", "bloom_spires", "hostile_acquisition", "the_heartseed", "seedkeeping", "underwriter"],
	"haven": ["homecoming", "signal_boost", "repossession", "final_notice", "lost_parcels", "bailiff"],
	"jubilee": ["golden_ticket", "roll_up", "three_bulbs", "the_big_top", "runaway_prizes", "the_juggler"],
	"farthing": ["dead_letters", "returns_desk", "three_seals", "special_delivery", "the_last_post", "wish_you_were_here", "stamp_collector"],
	"vesper": ["return_to_sender", "stormwatch", "lightning_rods", "boarding_party", "eye_of_the_storm", "stray_sondes", "quartermaster"],
}
const WEAPONS := {
	"jungle": ["blaster", "hammer"], "halcyon": ["crossbow", "phaser"], "tessaly": ["scattergun"], "solenne": ["arc"], "embrys": ["seeker"],
	"oriel": ["frost"], "kaldra": ["prism"], "meridian": ["grav"], "seren": ["disc"], "haven": [], "vesper": [], "farthing": [], "jubilee": [],
}

var t: Node                     # the _test.gd node, for its helpers
var w: Node                     # the current level
var out := ""
var camera: Camera3D
var shot_size := Vector2i(1600, 900)
var _sheet: Array[Image] = []
var _hud_hidden := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_environment("CC_SHOTS")
	if out == "":
		out = "/tmp/claude-0/s/798204228421/scratchpad/look"
	out = out.trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(out)

# ------------------------------------------------------------------ time
## Waits in game time. The 3D view is not drawn meanwhile, so that it goes quickly.
func wait(seconds: float) -> void:
	var vp := get_viewport()
	vp.disable_3d = true
	await get_tree().create_timer(seconds, true, false, true).timeout
	vp.disable_3d = false

## Draws a few full-quality frames so that shadows, fog and smoothing settle.
func settle(frames := 4) -> void:
	get_viewport().disable_3d = false
	for i in frames:
		await get_tree().process_frame

# ------------------------------------------------------------------ levels
## Starts a level the way a player would reach it: earlier episodes done, their weapons owned, first mission active.
## opts: done (extra finished quests), start (quest to start), flags (array), wait (seconds), hud (bool), level (int)
func level(id: String, opts := {}) -> Node:
	var i := ORDER.find(id)
	Game.new_game()
	for k in ORDER.size():
		if k < i:
			for q in QUESTS[ORDER[k]]:
				Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
		if k <= i:
			for wpn in WEAPONS[ORDER[k]]:
				Game.give_weapon(wpn)
	for q in opts.get("done", []):
		Game.quests[q] = {"stage": 9, "done": true, "counter": 0}
	if i >= ORDER.find("seren"):
		Game.flags["tether"] = true
	if i >= ORDER.find("haven"):
		Game.flags["series_complete"] = true
	if i >= ORDER.find("vesper"):
		Game.flags["uplink"] = true
		Game.upgrades["uplink"] = 1
		Game.quests["return_to_sender"] = {"stage": 9, "done": true, "counter": 0}
	if i >= ORDER.find("farthing"):
		Game.flags["glider"] = true
		Game.quests["dead_letters"] = {"stage": 9, "done": true, "counter": 0}
	if i >= ORDER.find("jubilee"):
		Game.flags["postmark"] = true
		Game.quests["golden_ticket"] = {"stage": 9, "done": true, "counter": 0}
	for f in opts.get("flags", []):
		Game.flags[f] = true
	Game.level = opts.get("level", 1 + i * 3)
	Game.max_health = 100.0 + 15.0 * Game.level
	Game.health = Game.max_health
	Game.credits = 1000 + 400 * i
	Game.location = LOCATION.get(id, id)
	Game.in_menu = false
	var first: String = opts.get("start", "stormwatch" if id == "vesper" else "returns_desk" if id == "farthing" else "roll_up" if id == "jubilee" else QUESTS[id][0])
	if first != "":
		Game.start_quest(first, false)
	get_viewport().disable_3d = true
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % id)
	await get_tree().create_timer(0.3).timeout
	w = get_tree().current_scene
	t.w = w
	await wait(opts.get("wait", 3.5))
	await skip()
	await wait(0.4)
	hide_ui(not opts.get("hud", false))
	smooth()
	return w

func skip() -> void:
	if w and "dialogue" in w and w.dialogue:
		await t.skip()

func hide_ui(on := true) -> void:
	_hud_hidden = on
	if w == null:
		return
	for n in w.find_children("*", "CanvasLayer", true, false):
		if on and (n as CanvasLayer).visible:
			n.set_meta("was_shown", true)
			(n as CanvasLayer).visible = false
		elif not on and n.has_meta("was_shown"):
			n.remove_meta("was_shown")
			(n as CanvasLayer).visible = true

func ground(x: float, z: float) -> float:
	return Terrain.height_at(x, z)

## A free camera view. from.y or at.y may be NAN to mean "above the ground there" (2 m and 1.2 m).
func cam(shot_name: String, from: Vector3, at: Vector3, fov := 60.0, save := true) -> Image:
	if is_nan(from.y):
		from.y = ground(from.x, from.z) + 2.0
	if is_nan(at.y):
		at.y = ground(at.x, at.z) + 1.2
	if camera == null or not is_instance_valid(camera) or not camera.is_inside_tree():
		camera = Camera3D.new()
		camera.name = "LookCamera"
		camera.far = 4000.0
		get_tree().current_scene.add_child(camera)
	camera.fov = fov
	var up := Vector3.UP if absf((at - from).normalized().dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	camera.look_at_from_position(from, at, up)
	camera.current = true
	return await grab(shot_name, save)

## What the player sees: Jax placed at pos looking along yaw_deg (0 = towards -Z), through the real game camera.
func play(shot_name: String, pos: Vector3, yaw_deg := 0.0, pitch_deg := -6.0, settle_time := 0.8, save := true) -> Image:
	if is_nan(pos.y):
		pos.y = ground(pos.x, pos.z) + 0.3
	w.player.respawn(pos, deg_to_rad(yaw_deg) + PI)
	w.player.yaw = deg_to_rad(yaw_deg)
	w.player.pitch = deg_to_rad(pitch_deg)
	if camera and is_instance_valid(camera):
		camera.current = false
	for c in w.player.find_children("*", "Camera3D", true, false):
		(c as Camera3D).current = true
	if "camera" in w.player and w.player.camera:
		w.player.camera.current = true
	await wait(settle_time)
	hide_ui(_hud_hidden)
	return await grab(shot_name, save)

## Two samples a pixel, as the game asks for, is something a software renderer cannot do: shaders that ask for the depth then read nothing.
## Players' graphics cards can. With four samples, or one (CC_QUICK), the picture is the one they see.
func smooth() -> void:
	if get_viewport().msaa_3d == Viewport.MSAA_2X:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED if OS.get_environment("CC_QUICK") != "" else Viewport.MSAA_4X

func grab(shot_name: String, save := true) -> Image:
	smooth()
	await settle(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return null
	img.convert(Image.FORMAT_RGB8)
	if save:
		img.save_png(out + shot_name + ".png")
		print("SHOT ", out + shot_name + ".png  ", stats())
	return img

func stats() -> String:
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var ob := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var tex := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576
	return "draws=%d tris=%dk objects=%d nodes=%d texmem=%dMB" % [dc, pr / 1000, ob, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), tex]

# ------------------------------------------------------------------ contact sheets
func sheet_add(img: Image, width := 640) -> void:
	if img == null:
		return
	var c := img.duplicate() as Image
	c.resize(width, int(width * float(img.get_height()) / img.get_width()), Image.INTERPOLATE_LANCZOS)
	_sheet.append(c)

func sheet_save(shot_name: String, cols := 3) -> void:
	if _sheet.is_empty():
		return
	var sz := _sheet[0].get_size()
	var rows := int(ceil(_sheet.size() / float(cols)))
	var img := Image.create(sz.x * mini(cols, _sheet.size()), sz.y * rows, false, Image.FORMAT_RGB8)
	for i in _sheet.size():
		img.blit_rect(_sheet[i], Rect2i(Vector2i.ZERO, sz), Vector2i((i % cols) * sz.x, (i / cols) * sz.y))
	img.save_png(out + shot_name + ".png")
	print("SHEET ", out + shot_name + ".png  ", _sheet.size(), " frames  ", stats())
	_sheet.clear()

## Four or more views round a thing, on one image. centre is what the camera looks at.
func turntable(shot_name: String, centre: Vector3, dist := 4.0, height := 0.8, views := 4, fov := 38.0, cols := 2) -> void:
	for k in views:
		var a := TAU * k / views + 0.35
		var img := await cam("", centre + Vector3(sin(a) * dist, height, cos(a) * dist), centre, fov, false)
		sheet_add(img, 800 if cols <= 2 else 640)
	await sheet_save(shot_name, cols)

## Frames of something moving, on one image. If follow is set the camera keeps its offset from that node.
func sequence(shot_name: String, seconds: float, every: float, from: Vector3, at: Vector3, fov := 45.0, cols := 4, follow: Node3D = null) -> void:
	var base := follow.global_position if follow else Vector3.ZERO
	var n := int(seconds / every)
	for i in n:
		var off := (follow.global_position - base) if follow and is_instance_valid(follow) else Vector3.ZERO
		var img := await cam("", from + off, at + off, fov, false)
		sheet_add(img, 480)
		get_viewport().disable_3d = true
		await get_tree().create_timer(every).timeout
		get_viewport().disable_3d = false
	await sheet_save(shot_name, cols)

# ------------------------------------------------------------------ empty stages
## A neutral studio for looking at one model: soft key light, fill, rim, grey floor, gentle sky reflections.
func stage(night := false) -> Node3D:
	return await _blank(night, false)

## A flat arena with the real Player in it, for staging fights. Everything in the "enemy" group will hunt him.
func arena(player_pos := Vector3(0, 0, 8), night := false) -> Node3D:
	var s := await _blank(night, true)
	Game.max_health = 9999.0
	Game.health = 9999.0
	for wpn in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]:
		Game.give_weapon(wpn)
	var p := Player.new()
	s.add_child(p)
	p.global_position = player_pos
	await get_tree().physics_frame
	return s

func _blank(night: bool, solid: bool) -> Node3D:
	Game.new_game()
	Game.in_menu = false
	Terrain.reset_world()
	Terrain.height_override = func(_x: float, _z: float) -> float: return 0.0
	var root := Node3D.new()
	root.name = "Studio"
	var ps := PackedScene.new()
	ps.pack(root)
	root.free()
	get_tree().change_scene_to_packed(ps)
	await get_tree().process_frame
	await get_tree().process_frame
	var s: Node3D = get_tree().current_scene
	w = s
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.25, 0.42, 0.72) if not night else Color(0.03, 0.04, 0.1)
	sm.sky_horizon_color = Color(0.75, 0.8, 0.86) if not night else Color(0.12, 0.13, 0.22)
	sm.ground_horizon_color = sm.sky_horizon_color
	sm.ground_bottom_color = Color(0.35, 0.35, 0.38) if not night else Color(0.05, 0.05, 0.08)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = e
	s.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.5 if not night else 0.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	s.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, 205, 0)
	rim.light_energy = 0.5
	rim.light_color = Color(0.75, 0.85, 1.0)
	s.add_child(rim)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.44, 0.48)
	floor_mat.roughness = 0.9
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	fl.mesh = pm
	fl.material_override = floor_mat
	s.add_child(fl)
	if solid:
		var body := StaticBody3D.new()
		body.position = Vector3(0, -1, 0)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(120, 2, 120)
		cs.shape = bs
		body.add_child(cs)
		s.add_child(body)
	return s

## Prints how heavy the current view is to draw, and how many nodes and triangles each top-level branch holds.
func weigh(top := 12) -> void:
	await settle(3)
	print("WEIGH view ", stats())
	var rows := []
	for c in get_tree().current_scene.get_children():
		var tri := 0
		var mis := c.find_children("*", "MeshInstance3D", true, false)
		if c is MeshInstance3D:
			mis.append(c)
		for m in mis:
			var me: Mesh = (m as MeshInstance3D).mesh
			if me:
				for si in me.get_surface_count():
					var arr := me.surface_get_arrays(si)
					var idx = arr[Mesh.ARRAY_INDEX]
					tri += (idx.size() if idx != null and idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		rows.append([tri, mis.size(), c.name, c.get_class()])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, top):
		print("  WEIGH %8d tris %5d meshes  %s (%s)" % r)
