class_name Cabin
extends Node3D
## Inside the Tuppence. The same room on every world, with whatever Jax has brought back so far: a snow globe for each world put
## right, his weapons on the wall, his jackets on the rail and the letters he has delivered over the galley. Somewhere to rest,
## to call home from, and to choose where to go next.

const HEIGHT := 760.0
const LONG := 17.5               # from the ramp to where the cockpit begins

## What is in each world's globe, and what Jax says about it.
const GLOBES := {
	"verdance": ["outlands/moss_gate", "The gate at Mossgate. If you shake it, it rains moss."],
	"halcyon": ["outlands/sky_whale", "Port Halcyon does these with a whale in. The whale is looking at me. It always is."],
	"tessaly": ["outlands/snowcat", "It is a snow globe of somewhere that is already all snow. I bought it anyway."],
	"solenne": ["outlands/salt_belfry", "Saltreach. This one has sand in it, so it takes about an hour."],
	"embrys": ["outlands/gauge_tower", "Cinder Rest. The snow in this one is ash. It says 'greetings' on the bottom."],
	"oriel": ["outlands/pearl_fountain", "Lumen Reach. Marisol made it. It glows if you leave it by a window."],
	"kaldra": ["outlands/great_anvil", "Anvilhome. The snow goes up. I have asked about it, and nobody will tell me."],
	"meridian": ["outlands/wayfarer_tent", "The Wayfarers made me take it. 'So you'll have a camp wherever you stop.'"],
	"seren": ["outlands/phoenix", "The Garden. The petals never land. I have watched for quite a long time."],
	"haven": ["outlands/windmill", "Home. Rina says it's tat. Rina has one on her desk."],
	"vesper": ["outlands/storm_tower", "Stormwatch. It used to have rain in it. It stopped when the real one did."],
	"farthing": ["outlands/mail_coach", "Returned to sender eleven times before it got to me. It still has the stamps on."],
	"jubilee": ["outlands/golf_face", "First prize. Third prize was two of them."],
}

var w: Node3D
var room: Node3D
var _in := Indoors.new()
var _busy := false
var _player: Player
var _spin: Array = []
var _t := 0.0
var _aboard := 0
var _door: Interactable

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not ("markers" in scene) or not ("menus" in scene) or scene.has_node("Cabin"):
		return
	if not (scene.get("markers") as Dictionary).has("ship_hatch"):
		return
	var c := Cabin.new()
	c.name = "Cabin"
	c.w = scene
	scene.add_child(c)

func _ready() -> void:
	_door = Interactable.create(self, Vector3.ZERO, "Step inside the Tuppence", enter, 2.4,
		func(): return Game.is_quest_done("touchdown") or Game.quest_stage("touchdown") >= 1)
	_door.global_position = _hatch() + Vector3(-3.0, 0, 0)

func _hatch() -> Vector3:
	return (w.markers["ship_hatch"] as Node3D).global_position

# ------------------------------------------------------------------ coming and going
func enter() -> void:
	if _busy or room or w.get("_launching") or w.player.dead:
		return
	if Game.job_title != "":
		Game.notify.emit("Not in the middle of a contract. Finish it, or give it up from the menu.", UI.ORANGE)
		return
	_busy = true
	w.set("_launching", true)
	_player = w.player
	_player.controls_enabled = false
	Sfx.play("mach_door_hydraulic", -2.0)
	await w.hud.fade_to(1.0, 0.45).finished
	var door := _player.global_position + Vector3.UP * 0.2
	room = Node3D.new()
	room.name = "Room"
	w.add_child(room)
	room.global_position = Vector3(0, HEIGHT, 0)
	_build()
	_in.go_in(w, [room, self], door, func(_x: float, _z: float) -> float: return HEIGHT, _air())
	_player.recover_from_fall(room.to_global(Vector3(0, 0.2, 2.2)), 0.0)
	_in.restart_at(room.to_global(Vector3(0, 0.2, 2.2)), 0.0)
	Sfx.set_music("home")
	await get_tree().create_timer(0.3).timeout
	w.hud.fade_to(0.0, 0.6)
	w.hud.show_area("THE TUPPENCE")
	_busy = false
	_aboard += 1
	if _aboard == 1:
		Game.say("Pip", ["Boots off. I have just polished.", "Home. Forty square metres of it.",
			"I have not touched anything. I have re-arranged some things."].pick_random())

func leave(then := Callable()) -> void:
	if _busy or room == null:
		return
	_busy = true
	_player.controls_enabled = false
	Sfx.play("mach_door_hydraulic", -2.0, 0.9)
	await w.hud.fade_to(1.0, 0.4).finished
	_player.recover_from_fall(Indoors.outside, _player._facing)
	_out()
	await get_tree().create_timer(0.25).timeout
	w.hud.fade_to(0.0, 0.5)
	_busy = false
	if then.is_valid():
		await get_tree().create_timer(0.35).timeout
		then.call()

func _out() -> void:
	room.queue_free()
	room = null
	_spin.clear()
	_in.come_out()

func _exit_tree() -> void:
	if room:
		Terrain.height_override = Callable()
	Indoors.forget()

func _process(delta: float) -> void:
	_t += delta
	if room == null:
		# On Seren the ship is flown somewhere else half way through
		if _t > 1.0:
			_t = 0.0
			_door.global_position = _hatch() + Vector3(-3.0, 0, 0)
		return
	for s in _spin:
		(s[0] as Node3D).rotation.y = _t * float(s[1])
		if s.size() > 2:
			(s[0] as Node3D).position.y = float(s[2]) + sin(_t * 1.3 + float(s[1])) * 0.03
	if _busy:
		return
	_in.tick(delta, _busy)
	if _player.global_position.y < HEIGHT * 0.5:
		_out()

func _air() -> Environment:
	var was: Environment
	for e in get_tree().get_nodes_in_group("_env"):
		was = e.environment
	var e := Environment.new()
	# The real sky, through the canopy
	if was and was.sky:
		e.sky = was.sky
		e.background_mode = Environment.BG_SKY
		e.background_energy_multiplier = was.background_energy_multiplier
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.8, 0.86)
	e.ambient_light_energy = 0.42
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.08
	e.ssao_enabled = Game.quality >= 1
	e.ssao_radius = 0.9
	e.ssao_intensity = 1.8
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.1
	e.adjustment_contrast = 1.05
	return e

# ------------------------------------------------------------------ the room
func _solid(size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	room.add_child(b)
	Build.collider_box(b, size, pos)

func _build() -> void:
	var wood := Build.mat(Color(0.46, 0.32, 0.2), 0.6, 0.0, 0.0, "planks")
	var brass := Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85)
	var steel := Build.mat(Color(0.55, 0.58, 0.62), 0.45, 0.5, 0.0, "plates")
	var bays := []
	for k in 7:
		bays.append(Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.25 + k * 2.5)))
	Models.many(room, "cabin/hull_bay", bays)
	Models.place(room, "cabin/cockpit", Vector3(0, 0, LONG))
	Build.box(room, Vector3(8.6, 0.2, LONG + 0.4), wood, Vector3(0, -0.1, LONG * 0.5))
	Build.box(room, Vector3(7.4, 0.22, 4.4), steel, Vector3(0, -0.1, LONG + 2.2))
	_solid(Vector3(12, 1.0, 30), Vector3(0, -0.5, 10))
	_solid(Vector3(12, 1.0, 30), Vector3(0, 4.75, 10))
	for sx in [-1.0, 1.0]:
		Build.box(room, Vector3(0.5, 0.34, LONG), Build.mat(Color(0.34, 0.22, 0.14), 0.7, 0.0, 0.0, "planks_dark"), Vector3(4.0 * sx, 0.1, LONG * 0.5))
		_solid(Vector3(1.0, 5.0, 30), Vector3(4.5 * sx, 2.0, 10))
		# A cast shoe under every rib
		for k in range(1, 8):
			Build.box(room, Vector3(0.62, 0.2, 0.42), Build.mat(Color(0.3, 0.27, 0.27), 0.5, 0.1, 0.0, "paint"), Vector3(3.5 * sx, 0.1, 2.5 * k))
			Build.box(room, Vector3(0.4, 0.1, 0.34), brass, Vector3(3.6 * sx, 0.25, 2.5 * k))
	# What shines in here mirrors the room, not the weather outside
	var mirror := ReflectionProbe.new()
	mirror.size = Vector3(8.8, 4.8, LONG + 4.0)
	mirror.interior = true
	mirror.box_projection = true
	mirror.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	mirror.update_mode = ReflectionProbe.UPDATE_ONCE
	mirror.max_distance = 40.0
	mirror.position = Vector3(0, 2.2, LONG * 0.5 + 1.0)
	mirror.origin_offset = Vector3(0, 0.2, 0)
	room.add_child(mirror)
	_solid(Vector3(10, 5.0, 1.0), Vector3(0, 2.0, -0.45))
	_solid(Vector3(10, 5.0, 1.0), Vector3(0, 2.0, LONG + 2.75))
	for s in [-1.15, 1.15]:
		_solid(Vector3(1.0, 1.9, 0.9), Vector3(s, 0.9, LONG + 0.95))
	# The ramp, shut behind him
	Build.box(room, Vector3(9.0, 4.8, 0.3), steel, Vector3(0, 2.0, -0.1))
	Build.box(room, Vector3(3.6, 3.0, 0.16), Build.mat(Color(0.93, 0.46, 0.13), 0.45, 0.1, 0.0, "paint"), Vector3(0, 1.5, 0.1))
	Build.box(room, Vector3(3.1, 2.6, 0.2), steel, Vector3(0, 1.4, 0.13))
	for x in [-0.8, 0.8]:
		Build.box(room, Vector3(0.14, 2.62, 0.26), brass, Vector3(x, 1.4, 0.14))
	Build.label(room, "MIND THE RAMP. IT DOES NOT MIND YOU.", Vector3(0, 3.35, 0.09), Color(1.0, 0.86, 0.5), 26, false)
	# Freight either side of it
	for g in [["parcel_stack", -3.0, 1.0, 20.0, 0.62, Vector3(1.8, 1.8, 1.2)],
			["props/prop_crate_wood", 3.1, 0.9, 10.0, 0.95, Vector3(1.2, 1.1, 1.2)],
			["props/prop_crate_wood", 3.0, 0.95, 40.0, 0.6, Vector3.ZERO], ["dress/parcel_heap", 3.0, 2.3, 60.0, 0.4,
			Vector3(1.0, 0.8, 1.0)]]:
		var up := 1.0 if g[4] == 0.6 else 0.0
		if g[5] == Vector3.ZERO:
			Models.place(room, g[0], Vector3(g[1], up, g[2]), g[3], g[4])
		else:
			Structures.stand(room, g[0], Vector3(g[1], up, g[2]), g[5], g[4], {}, g[3])
	Interactable.create(room, Vector3(0, 1.2, 0.9), "Step outside", func(): leave(), 1.9)
	# A long rug, and lights
	Build.box(room, Vector3(2.0, 0.03, 9.6), Build.mat(Color(0.2, 0.34, 0.5), 0.95, 0.0, 0.0, "quilt"), Vector3(0, 0.02, 7.4))
	Build.box(room, Vector3(2.24, 0.02, 9.9), Build.mat(Color(0.93, 0.6, 0.25), 0.95, 0.0, 0.0, "cloth"), Vector3(0, 0.015, 7.4))
	for z in [2.4, 7.0, 11.6, 16.2]:
		Build.light(room, Vector3(0, 3.5, z), Color(1.0, 0.86, 0.66), 1.7, 6.6, z == 7.0 or z == 11.6)
	Build.light(room, Vector3(0, 2.6, LONG + 2.0), Color(0.7, 0.88, 1.0), 1.4, 5.5)
	for l in Homeland.lantern_string(room, Vector3(-3.4, 3.7, 3.0), Vector3(3.4, 3.7, 9.5), 7) + Homeland.lantern_string(room,
			Vector3(3.4, 3.7, 9.5), Vector3(-3.2, 3.7, 16.4), 7):
		(l as MeshInstance3D).scale = Vector3(0.45, 0.55, 0.45)
	_sleeping()
	_wardrobe()
	_weapons()
	_kitchen()
	_globes()
	_letters()
	_photo()
	_tank()
	_pennants()
	_table()
	_radio()

func _sleeping() -> void:
	Structures.stand(room, "cabin/bunk", Vector3(-3.15, 0, 7.6), Vector3(1.7, 2.4, 3.0), 1.0)
	Build.light(room, Vector3(-3.2, 1.5, 6.7), Color(1.0, 0.75, 0.45), 1.0, 2.6)
	Interactable.create(room, Vector3(-2.2, 1.0, 7.6), "Rest (saves the game, restores health and thorns)", func():
		if _busy:
			return
		_busy = true
		_player.controls_enabled = false
		await w.hud.fade_to(1.0, 0.7).finished
		Game.heal(Game.max_health)
		Game.thorns = Game.max_thorns
		Game.stats_changed.emit()
		Game.player_position = Indoors.outside
		Game.has_position = true
		var ok := Game.save_game()
		await get_tree().create_timer(0.8).timeout
		w.hud.fade_to(0.0, 0.8)
		_busy = false
		Game.notify.emit("Game saved. Health and thorns restored." if ok else "Save failed.", Color(0.5, 1.0, 0.6))
		Game.say("Pip", ["You snore in three different keys.", "Good morning. I have counted the stars. Again.",
			"Eight hours. Or four seconds. My clock is on Farthing time."].pick_random()), 2.0)

func _wardrobe() -> void:
	Structures.stand(room, "cabin/wardrobe", Vector3(-3.35, 0, 4.1), Vector3(1.0, 2.5, 1.8), 1.0)
	var z := 3.52
	for j in Contracts.JACKETS:
		if Contracts.owns(j):
			Models.place(room, "cabin/jacket", Vector3(-3.28, 1.96, z), 90.0, 0.92, {"leather_red": j[2]})
			z += 0.165
	Interactable.create(room, Vector3(-2.5, 1.0, 4.1), "Choose a jacket", func(): w.menus.open("stamps"), 1.7)

func _weapons() -> void:
	var board := Build.mat(Color(0.3, 0.21, 0.14), 0.8, 0.0, 0.0, "planks_dark")
	Build.box(room, Vector3(0.1, 2.1, 3.0), board, Vector3(3.76, 1.75, 4.4))
	_solid(Vector3(0.7, 3.0, 3.0), Vector3(3.95, 1.5, 4.4))
	Build.box(room, Vector3(0.14, 0.1, 3.16), Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85), Vector3(3.76, 2.83, 4.4))
	Build.label(room, "PLEASE PUT THEM BACK", Vector3(3.68, 2.64, 4.4), Color(1.0, 0.86, 0.5), 20, false).rotation_degrees.y = -90.0
	var n := 0
	for id in ["blaster", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc", "hammer"]:
		var at := Vector3(3.64, 2.32 - (n / 3) * 0.46, 3.4 + (n % 3) * 0.95)
		n += 1
		Build.cyl(room, 0.018, 0.12, Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85), at + Vector3(0.04, -0.06, 0), Vector3(0, 0, 90), -1.0, 8)
		if not Game.weapons.has(id):
			continue
		var g := Models.place(room, "gun_" + id, at, 0.0)
		_fit(g, 0.78)
		g.position = at
	Interactable.create(room, Vector3(2.8, 1.0, 4.4), "Upgrades and training", func(): w.menus.open("training"), 1.7)

func _kitchen() -> void:
	Structures.stand(room, "cabin/galley", Vector3(3.35, 0, 8.2), Vector3(1.2, 2.4, 2.3), 1.0, {}, 180.0)
	Build.light(room, Vector3(2.9, 1.7, 8.2), Color(1.0, 0.8, 0.55), 0.9, 2.6)
	var puff := CPUParticles3D.new()
	puff.amount = 7
	puff.lifetime = 1.6
	puff.direction = Vector3.UP
	puff.spread = 12.0
	puff.gravity = Vector3.ZERO
	puff.initial_velocity_min = 0.2
	puff.initial_velocity_max = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	puff.mesh = q
	puff.material_override = FX.sprite("puff", Color(0.9, 0.93, 1.0, 0.14), 1.0)
	puff.position = Vector3(3.5, 1.42, 8.4)
	room.add_child(puff)
	Interactable.create(room, Vector3(2.5, 1.0, 8.2), "Make some tea", func():
		if _busy or w.dialogue.active:
			return
		Sfx.play("pick_health", -4.0)
		Game.heal(Game.max_health * 0.5)
		w.dialogue.start([
			[["Jax", "(two mugs, out of habit)"], ["Pip", "I do not drink. I like to be asked."]],
			[["Pip", "It has been boiling since Tessaly."], ["Jax", "That's how you know it's done."]],
			[["Jax", "Mum used to say there's no parcel so late you can't stop for tea."], ["Pip", "That explains a great deal about the schedule."]],
			[["Pip", "The blue mug is chipped."], ["Jax", "The blue mug's the good one."]],
		].pick_random()), 1.7)

# ------------------------------------------------------------------ things he has brought back
## Scales a model so that it is `size` across its longest side, and puts its middle where its foot was.
static func _fit(n: Node3D, size: float, on_foot := false) -> void:
	var box := AABB()
	var first := true
	for m in Surf.meshes(n):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var k := size / maxf(box.size.x, maxf(box.size.y, box.size.z))
	n.scale *= k
	var c := box.get_center() * k
	if on_foot:
		c.y = box.position.y * k
	for ch in n.get_children():
		if ch is Node3D:
			(ch as Node3D).position -= c / k

static func finished(world: String) -> bool:
	return Game.is_quest_done(Contracts.FINALE[world])

func _globes() -> void:
	var wood := Build.mat(Color(0.34, 0.22, 0.14), 0.7, 0.0, 0.0, "planks_dark")
	var brass := Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85)
	for y in [0.95, 1.75]:
		Build.box(room, Vector3(0.56, 0.07, 4.3), wood, Vector3(-3.66, y, 12.2))
		Build.box(room, Vector3(0.05, 0.05, 4.3), brass, Vector3(-3.38, y + 0.05, 12.2))
	Build.box(room, Vector3(0.6, 0.9, 4.4), wood, Vector3(-3.7, 0.45, 12.2))
	_solid(Vector3(0.8, 1.1, 4.4), Vector3(-3.7, 0.5, 12.2))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.93, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.03
	glass.metallic_specular = 1.0
	glass.rim_enabled = true
	glass.rim = 0.9
	var i := 0
	for id in Game.WORLD_ORDER:
		var row := 0 if i < 7 else 1
		var col := i if i < 7 else i - 7
		var at := Vector3(-3.6, [1.78, 0.98][row], 12.2 + (col - (3.0 if row == 0 else 2.5)) * 0.6)
		i += 1
		Build.cyl(room, 0.2, 0.12, wood, at + Vector3(0, 0.06, 0), Vector3.ZERO, 0.17, 18)
		Build.torus(room, 0.155, 0.185, brass, at + Vector3(0, 0.125, 0))
		var g := Build.sphere(room, 0.23, glass, at + Vector3(0, 0.33, 0), Vector3.ONE, 24)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var plate := Build.label(room, (id as String).to_upper() if finished(id) else "?", at + Vector3(0.21, 0.055, 0), Color(1.0, 0.86, 0.5), 9, false)
		plate.rotation_degrees.y = 90.0
		if not finished(id):
			continue
		var n := Models.place(room, GLOBES[id][0], at + Vector3(0, 0.15, 0), 90.0)
		_fit(n, 0.3, true)
		n.position = at + Vector3(0, 0.15, 0)
		_spin.append([n, 0.25])
	Build.light(room, Vector3(-2.7, 2.4, 12.2), Color(1.0, 0.9, 0.72), 1.1, 3.2)
	Interactable.create(room, Vector3(-2.7, 1.2, 12.2), "Look at the snow globes", func():
		if _busy or w.dialogue.active:
			return
		var have := []
		for id in GLOBES:
			if finished(id):
				have.append(id)
		if have.is_empty():
			w.dialogue.start([["Pip", "Thirteen globes. All of them empty."], ["Jax", "I like to leave room."]])
			return
		w.dialogue.start([["Jax", GLOBES[have.pick_random()][1]]] + ([["Pip", "That is all thirteen. There is no more shelf."],
			["Jax", "Then we'll put up another shelf."]] if have.size() == GLOBES.size() else [])), 2.1)

func _tank() -> void:
	FishTank.make(room, Vector3(-3.3, 0, 15.95), 90.0)
	_solid(Vector3(0.95, 2.0, 2.4), Vector3(-3.4, 1.0, 15.95))
	Interactable.create(room, Vector3(-2.4, 1.2, 15.95), "Watch the fish", func():
		var n := Fish.count()
		var all := Fish.all().size()
		var lines := []
		if n == 0:
			lines = [["Pip", "I made a tank! I put a flag in it, so nobody would think we'd forgotten the fish."],
				["Pip", "There's a place to cast a line on every world, you know. Little wooden stage, book on a post. You can't miss it."]]
		elif n >= all:
			lines = [["Pip", "Every fish there is! Look at them. They've got a queue for the anchor."]]
		else:
			var best: Array = []
			for k in Fish.all():
				if Fish.caught(k[0]) and (best.is_empty() or Fish.best(k[0]) > Fish.best(best[0])):
					best = k
			lines = [["Pip", "%d kinds of fish, out of %d. The %s thinks it's in charge." % [n, all,
				best[1] if not String(best[1]).begins_with("The ") else String(best[1]).substr(4)]]]
		w._talk(lines), 1.7)

## A pennant for every world's pastime, strung over the aisle. They are plain canvas until he has won them.
func _pennants() -> void:
	var words := {"verdance": "LOGS", "halcyon": "BALL", "tessaly": "STONES", "solenne": "DIG", "embrys": "ORGAN", "oriel": "PEARLS",
		"kaldra": "MAGNET", "meridian": "STARS", "seren": "SONG", "haven": "SKIPS", "vesper": "STORM", "farthing": "TALL",
		"jubilee": "WHACK"}
	var tints := [Color(0.86, 0.26, 0.28), Color(0.14, 0.52, 0.6), Color(0.95, 0.66, 0.2), Color(0.42, 0.32, 0.66), Color(0.3, 0.58, 0.36),
		Color(0.9, 0.46, 0.2)]
	var cord := Build.mat(Color(0.9, 0.86, 0.74), 0.8)
	var i := 0
	for id in Game.WORLD_ORDER:
		var row := 0 if i < 7 else 1
		var n := 7 if row == 0 else 6
		var u := (float(i - row * 7) + 0.5) / n
		var at := Vector3(lerpf(3.3, -3.3, u), 3.62 - sin(u * PI) * 0.3, [4.4, 13.9][row])
		var past := Landing.pastime(id)
		var got: bool = not past.is_empty() and past[1] == 2
		var flag := Build.pivot(room, at, Vector3(0, 180, 0))
		var m := Build.prism(flag, Vector3(0.66, 0.74, 0.025), Build.mat(tints[i % 6] if got else Color(0.62, 0.58, 0.5), 0.9, 0.0, 0.0,
			"cloth"), Vector3(0, -0.37, 0), Vector3(180, 0, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if got:
			Build.box(flag, Vector3(0.68, 0.07, 0.035), Build.mat(Color(0.95, 0.76, 0.34), 0.35, 0.7), Vector3(0, -0.02, 0))
			var word := Build.label(flag, words[id], Vector3(0, -0.19, 0.03), Color(1.0, 0.95, 0.8), 30, false)
			word.pixel_size *= minf(1.0, 4.4 / float(String(words[id]).length()))
		i += 1
	for z in [4.4, 13.9]:
		var last := Vector3(3.6, 3.66, z)
		for k in 12:
			var u := (k + 1) / 12.0
			var q := Vector3(lerpf(3.6, -3.6, u), 3.66 - sin(u * PI) * 0.33, z)
			Build.cyl(room, 0.012, last.distance_to(q) + 0.01, cord, (last + q) * 0.5, Vector3.ZERO, -1.0,
				5).basis = Basis(Quaternion(Vector3.UP, (q - last).normalized()))
			last = q

func _letters() -> void:
	var at := Vector3(3.66, 2.0, 12.2)
	Build.box(room, Vector3(0.08, 1.9, 3.6), Build.mat(Color(0.7, 0.52, 0.34), 0.95, 0.0, 0.0, "canvas"), at)
	for e in [[0.0, 1.0, 0.1, 3.8], [0.0, -1.0, 0.1, 3.8], [1.85, 0.0, 2.1, 0.1], [-1.85, 0.0, 2.1, 0.1]]:
		Build.box(room, Vector3(0.14, e[2], e[3]), Build.mat(Color(0.34, 0.22, 0.14), 0.7, 0.0, 0.0, "planks_dark"), at + Vector3(-0.02, e[1], e[0]))
	var i := 0
	var got := []
	for id in Game.WORLD_ORDER:
		var row := i / 5
		var col := i % 5
		var p := at + Vector3(-0.07, 0.62 - row * 0.6, -1.36 + col * 0.68 + (0.34 if row == 2 else 0.0))
		if row == 2:
			p.z += 0.34
		i += 1
		if not Game.is_quest_done("um_" + id):
			continue
		got.append(id)
		var l := Models.place(room, "undermail/gold_letter", p, -90.0, 0.5)
		l.rotation.x = 0.0
		l.rotate_object_local(Vector3.BACK, sin(i * 2.4) * 0.12)
	if Game.flags.has("undermail_all"):
		# Hers goes on the galley wall, in a frame, where he can see it from the chair
		Build.box(room, Vector3(0.05, 0.8, 1.05), Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85), Vector3(3.9, 2.4, 15.2))
		Models.place(room, "undermail/gold_letter", Vector3(3.84, 2.4, 15.2), -90.0, 0.85)
		Build.light(room, Vector3(3.2, 2.7, 15.2), Color(1.0, 0.82, 0.5), 1.0, 2.2)
	Interactable.create(room, Vector3(2.8, 1.2, 12.2), "Read one of the letters", func():
		if _busy or w.dialogue.active:
			return
		if got.is_empty():
			w.dialogue.start([["Pip", "A very large notice board. With no notices."], ["Jax", "It's for letters. The ones that nearly didn't."]])
			return
		var id: String = got.pick_random()
		w.dialogue.start([["Jax",
			"(he copied them all out before he handed them over) '%s.'" % Post.STATIONS[id]["address"]]] + Post.line("The letter",
			Post.STATIONS[id]["letter"])), 1.9)
	if Game.flags.has("undermail_all"):
		Interactable.create(room, Vector3(2.9, 1.2, 15.2), "Read Mum's letter", func():
			if not _busy and not w.dialogue.active:
				w.dialogue.start(Post.LAST.filter(func(l): return l[0] == "Mum's letter")), 1.5)

## The picture from the end of the road, once it has been taken: between his gadgets and the kettle, at the height of his eyes.
func _photo() -> void:
	var pic := FamilyPhoto.kept() if Game.flags.has("jubilee_done") else null
	if pic == null:
		return
	var at := Vector3(3.8, 1.95, 6.47)
	Build.box(room, Vector3(0.06, 0.74, 1.14), Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85), at)
	Build.box(room, Vector3(0.02, 0.65, 1.05), Build.mat(Color(0.95, 0.93, 0.88), 0.9), at + Vector3(-0.03, 0, 0))
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.96, 0.54)
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = pic
	mat.roughness = 0.55
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(m)
	m.position = at + Vector3(-0.045, 0, 0)
	m.rotation_degrees.y = -90.0
	Build.light(room, at + Vector3(-0.7, 0.35, 0), Color(1.0, 0.84, 0.6), 0.8, 1.8)
	Interactable.create(room, Vector3(2.9, 1.2, 6.47), "Look at the photo", func():
		if not _busy and not w.dialogue.active:
			w.dialogue.start([[["Jax", "Korr had a copy made for his office. He says it's 'for the file'."], ["Pip", "I'm the handsome one."]],
				[["Pip", "Everybody we ever delivered anything to. Well. Everybody who would fit."], ["Jax", "We'd have needed a bigger carousel."]],
				[["Jax", "Rina sent this one herself. Second class. She says it's the principle."], ["Pip", "It arrived, though!"]]].pick_random()), 1.5)

func _table() -> void:
	Structures.stand(room, "cabin/map_table", Vector3(0, 0, 14.0), Vector3(1.7, 0.95, 1.7), 1.0)
	var look: Dictionary = Undermail.LOOKS.get(Game.location, {})
	var c: Color = look.get("pit_light", Color(0.5, 0.9, 1.0))
	var orb := Node3D.new()
	room.add_child(orb)
	orb.position = Vector3(0, 1.55, 14.0)
	Build.sphere(orb, 0.36, Build.glow(Color(c.r, c.g, c.b, 0.45), 0.9), Vector3.ZERO, Vector3.ONE, 28)
	for k in 3:
		Build.torus(orb, 0.42 + k * 0.07, 0.43 + k * 0.07, Build.glow(Color(0.6, 0.95, 1.0), 1.6), Vector3.ZERO, Vector3(18.0 * k, 0, 24.0 - 20.0 * k))
	Build.sphere(orb, 0.04, Build.glow(Color(1.0, 0.7, 0.3), 3.0), Vector3(0.5, 0.05, 0), Vector3.ONE, 10)
	_spin.append([orb, 0.5, 1.55])
	Build.light(room, Vector3(0, 1.7, 14.0), Color(0.55, 0.92, 1.0), 1.0, 3.4)
	Interactable.create(room, Vector3(0, 1.1, 14.0), "Choose where to fly", _fly, 2.0)

func _fly() -> void:
	if Game.location == "verdance" and not Game.is_quest_done("liftoff") and not Game.at_stage("liftoff", 1):
		if not w.dialogue.active:
			w.dialogue.start([["Pip", "The fuel cell is cracked in eleven places. We are not going anywhere today."],
				["Jax", "I know. I just like the button."]])
		return
	leave(Callable(w, "_on_ship_hatch"))

## Who is on the radio depends on how far things have got.
func _radio() -> void:
	Interactable.create(room, Vector3(0, 1.2, LONG + 1.7), "Use the radio", func():
		if _busy or w.dialogue.active:
			return
		Sfx.play("computer_beeps", -8.0)
		w.dialogue.start(_call()), 1.7)

func _call() -> Array:
	if Game.flags.has("undermail_all") and not Game.flags.has("told_rina"):
		Game.flags["told_rina"] = true
		return [["Jax", "Rina. Have you got a minute? It's about the rule."], ["Rina", "What rule? ...THE rule?"],
			["Jax", "It was thirteen letters. She'd been looking for them our whole lives. I've got one here for both of us."],
			["Rina", "(nothing, for a while, but the line is open)"], ["Rina", "Read it to me. Slowly. And then read it to me again."]]
	if Game.is_quest_done("homecoming"):
		return [
			[["Rina", "Depot. If it's about the drones, I know. If it's not about the drones, what's it about?"],
			["Jax", "Just checking in."], ["Rina", "...That's disgustingly nice. Get off the line, I've got forty parcels."]],
			[["Rina", "Are you eating?"], ["Jax", "Yes."], ["Rina", "Is it toast?"], ["Jax", "It's MOSTLY toast."]],
			[["Rina", "You've left a boot here."], ["Jax", "I've only got... huh."], ["Pip", "I wondered when he would notice."]],
			[["Rina", "Not one lost. Say it back."], ["Jax", "Not one lost."], ["Rina", "Good. Mind the thing with the teeth."]],
		].pick_random()
	return [
		[["Starline Dispatch", "Your call is important to us. You are number four hundred and eleven in the queue."], ["Pip", "I like the music."]],
		[["Starline Dispatch", "Courier Vega, your timesheet says 'fell off a mountain'. That is not a category."],
		["Jax", "What are the categories?"], ["Starline Dispatch", "Late. And very late."]],
		[["Starline Dispatch", "Have you tried asking the robots to stop?"], ["Jax", "They're not really listening robots."],
		["Pip", "I am a listening robot."]],
	].pick_random()
