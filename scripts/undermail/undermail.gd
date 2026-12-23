class_name Undermail
extends Node3D
## The way down to a world's old sorting station: the blue kiosk up on the surface, going in, coming out, and the letter that
## comes out with Jax. The station itself is built when he goes down and cleared away when he leaves; while he is in it the
## world above stands still and is not drawn.

const DEPTH := 700.0             # it is really up here, out of everybody's way

## Where each kiosk stands: [x, z, the way its mouth faces in degrees]. On the sky worlds, a height as well.
const KIOSKS := {
	"verdance": [13.0, -44.0, -150.0], "halcyon": [16.0, 13.0, 22.0, 22.0], "tessaly": [7.0, 58.0, 15.0], "solenne": [-14.0, 79.0, 180.0], "embrys": [-29.0, 82.0, 0.0],
	"oriel": [-32.0, 88.0, -135.0], "kaldra": [-32.0, 106.0, -135.0], "meridian": [-32.0, 88.0, -165.0], "seren": [58.0, 28.0, -135.0, 10.0], "haven": [-14.0, 10.0, -90.0],
	"vesper": [-17.0, 109.0, -45.0], "farthing": [-14.0, 94.0, -75.0], "jubilee": [-41.0, 97.0, -120.0],
}

const LOOKS := {
	"verdance": {"dado": Color(0.1, 0.27, 0.36), "wall": Color(0.88, 0.84, 0.7), "floor": Color(0.62, 0.6, 0.52), "light": Color(1.0, 0.82, 0.54), "pit": "water", "pit_tint": Color(0.05, 0.22, 0.17), "pit_light": Color(0.35, 0.95, 0.65), "growth": "green", "day": Color(0.95, 1.0, 0.8)},
	"halcyon": {"dado": Color(0.12, 0.24, 0.42), "wall": Color(0.86, 0.88, 0.9), "floor": Color(0.6, 0.64, 0.7), "light": Color(1.0, 0.88, 0.68), "pit": "works", "pit_tint": Color(0.1, 0.12, 0.16), "pit_light": Color(1.0, 0.6, 0.3), "day": Color(0.8, 0.95, 1.0)},
	"tessaly": {"dado": Color(0.14, 0.3, 0.46), "wall": Color(0.82, 0.89, 0.95), "floor": Color(0.66, 0.74, 0.82), "light": Color(1.0, 0.86, 0.64), "pit": "ice", "pit_tint": Color(0.5, 0.72, 0.9), "pit_light": Color(0.45, 0.8, 1.0), "growth": "ice", "day": Color(0.85, 0.95, 1.0)},
	"solenne": {"dado": Color(0.14, 0.38, 0.5), "wall": Color(0.93, 0.8, 0.6), "floor": Color(0.76, 0.62, 0.45), "light": Color(1.0, 0.8, 0.5), "pit": "sand", "pit_tint": Color(0.85, 0.66, 0.42), "pit_light": Color(1.0, 0.7, 0.35), "growth": "sand", "day": Color(1.0, 0.9, 0.65)},
	"embrys": {"dado": Color(0.32, 0.13, 0.11), "wall": Color(0.72, 0.62, 0.54), "floor": Color(0.42, 0.37, 0.36), "light": Color(1.0, 0.7, 0.4), "pit": "lava", "pit_tint": Color(0.3, 0.1, 0.05), "pit_light": Color(1.0, 0.36, 0.1), "pit_power": 3.4, "steam": Color(1.0, 0.45, 0.15), "day": Color(1.0, 0.7, 0.5), "machine": Color(0.85, 0.5, 0.15)},
	"oriel": {"dado": Color(0.08, 0.32, 0.38), "wall": Color(0.9, 0.86, 0.82), "floor": Color(0.62, 0.62, 0.6), "light": Color(1.0, 0.82, 0.6), "pit": "water", "pit_tint": Color(0.03, 0.2, 0.3), "pit_light": Color(0.2, 0.85, 1.0), "growth": "crystal", "day": Color(0.8, 1.0, 1.0)},
	"kaldra": {"dado": Color(0.32, 0.18, 0.2), "wall": Color(0.76, 0.66, 0.56), "floor": Color(0.5, 0.42, 0.38), "light": Color(1.0, 0.76, 0.46), "pit": "works", "pit_tint": Color(0.1, 0.1, 0.12), "pit_light": Color(0.7, 0.5, 1.0), "growth": "crystal", "light_feet": true, "day": Color(1.0, 0.8, 0.65)},
	"meridian": {"dado": Color(0.2, 0.16, 0.38), "wall": Color(0.76, 0.7, 0.72), "floor": Color(0.5, 0.45, 0.5), "light": Color(1.0, 0.74, 0.46), "pit": "works", "pit_tint": Color(0.08, 0.07, 0.14), "pit_light": Color(1.0, 0.55, 0.35), "day": Color(1.0, 0.75, 0.6)},
	"seren": {"dado": Color(0.12, 0.34, 0.3), "wall": Color(0.95, 0.92, 0.88), "floor": Color(0.74, 0.74, 0.7), "light": Color(1.0, 0.88, 0.68), "pit": "water", "pit_tint": Color(0.1, 0.3, 0.36), "pit_light": Color(0.7, 1.0, 0.85), "growth": "green", "day": Color(1.0, 0.98, 0.9)},
	"haven": {"dado": Color(0.4, 0.13, 0.13), "wall": Color(0.92, 0.86, 0.72), "floor": Color(0.64, 0.56, 0.46), "light": Color(1.0, 0.82, 0.54), "pit": "water", "pit_tint": Color(0.06, 0.2, 0.26), "pit_light": Color(0.4, 0.85, 1.0), "growth": "green", "day": Color(1.0, 0.95, 0.8), "machine": Color(0.12, 0.3, 0.5)},
	"vesper": {"dado": Color(0.15, 0.2, 0.32), "wall": Color(0.66, 0.68, 0.74), "floor": Color(0.44, 0.45, 0.5), "light": Color(1.0, 0.82, 0.58), "pit": "water", "pit_tint": Color(0.04, 0.08, 0.16), "pit_light": Color(0.4, 0.55, 1.0), "pit_power": 2.2, "day": Color(0.75, 0.85, 1.0)},
	"farthing": {"dado": Color(0.46, 0.14, 0.12), "wall": Color(0.94, 0.88, 0.74), "floor": Color(0.62, 0.52, 0.4), "light": Color(1.0, 0.84, 0.56), "pit": "works", "pit_tint": Color(0.14, 0.1, 0.08), "pit_light": Color(1.0, 0.66, 0.3), "day": Color(1.0, 0.92, 0.72), "machine": Color(0.1, 0.34, 0.42)},
	"jubilee": {"dado": Color(0.42, 0.12, 0.34), "wall": Color(0.98, 0.88, 0.8), "floor": Color(0.66, 0.52, 0.6), "light": Color(1.0, 0.8, 0.6), "pit": "works", "pit_tint": Color(0.14, 0.06, 0.14), "pit_light": Color(1.0, 0.45, 0.8), "day": Color(1.0, 0.75, 0.85), "machine": Color(0.95, 0.65, 0.2)},
}

static var outside := Vector3.INF      # where Jax went in, while he is down there: saves put him back here
static var surface := Callable()       # and how high the ground is up there

var w: Node3D
var world := ""
var about: Dictionary
var kiosk: Node3D
var vault: Station
var _gate: Node3D
var _busy := false
var _cool := 0.0
var _kept: Array = []
var _env: Environment
var _check := [Vector3.ZERO, 0.0]
var _told := false
var _calm := 0.0                 # how long nothing has been going on, with every letter delivered and the last one unread
var _tracked := ""

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not ("npcs" in scene) or not KIOSKS.has(Game.location) or scene.has_node("Undermail"):
		return
	var u := Undermail.new()
	u.name = "Undermail"
	u.w = scene
	u.world = Game.location
	u.about = Post.STATIONS[u.world]
	scene.add_child(u)

## Where to write down that Jax is, for a save.
static func spot(p: Player) -> Vector3:
	return p.global_position if outside == Vector3.INF else outside

func _ready() -> void:
	outside = Vector3.INF
	var k: Array = KIOSKS[world]
	var y: float = k[3] if k.size() > 3 else Terrain.height_at(k[0], k[1])
	var b := StaticBody3D.new()
	add_child(b)
	b.position = Vector3(k[0], y, k[1])
	b.rotation_degrees.y = k[2]
	kiosk = b
	var look: Dictionary = LOOKS[world]
	var m := Models.place(b, "undermail/kiosk", Vector3.ZERO, 0.0, 1.0, {"enamel_blue": (look["dado"] as Color).lightened(0.08)})
	_gate = Models.part(m, "gate")
	Build.box(b, Vector3(5.7, 2.4, 5.9), Structures.m_stone_dark(), Vector3(0, -1.32, 0))
	Build.collider_box(b, Vector3(5.6, 2.8, 5.8), Vector3(0, -1.0, 0))
	for s in [-1.0, 1.0]:
		Build.collider_box(b, Vector3(1.0, 4.0, 4.9), Vector3(2.0 * s, 2.0, -0.1))
	Build.collider_box(b, Vector3(4.4, 1.4, 4.9), Vector3(0, 4.0, -0.1))
	Build.collider_box(b, Vector3(3.2, 3.4, 3.6), Vector3(0, 2.0, -0.6))
	Build.light(b, Vector3(0, 3.0, 3.4), Color(1.0, 0.8, 0.5), 1.8, 9.0)
	Build.label(b, "THE UNDERMAIL", Vector3(0, 6.5, 2.3), Color(1.0, 0.86, 0.5), 60)
	Interactable.create(b, Vector3(0, 1.2, 3.2), "Go down to the old sorting station", enter, 3.0)
	if not Game.quests.has("um_" + world):
		_gate.position.y = 0.0
	else:
		_gate.position.y = 3.4
	_meet.call_deferred()

## Whoever the letter is for: talking to them hands it over first.
func _meet() -> void:
	await get_tree().process_frame
	var n: NPC = w.npcs.get(about["to"])
	if n == null or n.interact_point == null:
		return
	var was: Callable = n.interact_point.action
	n.interact_point.action = func():
		if Game.at_stage("um_" + world, 1) and not w.dialogue.active:
			_deliver(n)
		else:
			was.call()
	var mark: Callable = n.marker_check
	n.marker_check = func():
		if Game.at_stage("um_" + world, 1):
			return "?"
		return mark.call() if mark.is_valid() else ""

# ------------------------------------------------------------------ going down
func enter() -> void:
	if _busy or vault or w.get("_launching") or w.player.dead:
		return
	if Game.job_title != "":
		Game.notify.emit("Not in the middle of a contract. Finish it, or give it up from the menu.", UI.ORANGE)
		return
	_busy = true
	w.set("_launching", true)
	w.player.controls_enabled = false
	Sfx.play_at("mach_door_hydraulic", kiosk.global_position + Vector3.UP * 2.0, 0.0)
	_gate.create_tween().tween_property(_gate, "position:y", 3.4, 0.7).set_trans(Tween.TRANS_CUBIC)
	await get_tree().create_timer(0.35).timeout
	await w.hud.fade_to(1.0, 0.5).finished
	outside = kiosk.to_global(Vector3(0, 0.6, 4.6))
	vault = Station.new()
	vault.name = "Station"
	w.add_child(vault)
	vault.global_position = Vector3(0, DEPTH, 0)
	var look: Dictionary = LOOKS[world].duplicate()
	look["name"] = about["name"]
	var tier := maxi(0, Game.WORLD_ORDER.find(world))
	var s := 1 if tier % 2 == 0 else -1
	vault.build(look, tier / 12.0, about["halls"], [s, -s, s, -s, s], about["foes"], hash("undermail" + world))
	_world(false)
	vault.player = w.player
	vault.clerk.set_meta("name", about["clerk"])
	Interactable.create(vault.rooms[0]["node"], Vector3(0, 1.2, 1.6), "Go back up to the surface", leave, 2.4)
	Interactable.create(vault.office, Vector3(0, 1.4, 11.4), "Talk to the clerk", _clerk, 3.0)
	Interactable.create(vault.office, Vector3(-5.6, 1.2, 15.4), "Take the tube back up to the surface", leave, 2.8)
	if Game.quest_stage("um_" + world) >= 1:
		vault.letter.visible = false
		(vault.office.get_node("Halo") as OmniLight3D).visible = false
	var goal := Node3D.new()
	vault.office.add_child(goal)
	goal.position = Vector3(0, 2.6, 12.6)
	w.markers["um_office"] = goal
	Game.markers["um_office"] = goal
	w.player.recover_from_fall(vault.rooms[0]["spot"], vault.rooms[0]["yaw"])
	_restart_at(vault.rooms[0])
	Sfx.set_music("undermail")
	Sfx.loop("undermail", "amb_machine_room", true, -14.0)
	await get_tree().create_timer(0.35).timeout
	w.hud.fade_to(0.0, 0.7)
	w.hud.show_area(String(about["name"]).to_upper())
	_tracked = Game.tracked_quest
	Game.start_quest("um_" + world)
	if not Game.is_quest_done("um_" + world):
		Game.tracked_quest = "um_" + world
		Game.quest_updated.emit("um_" + world)
	Game.save_game()
	_busy = false
	if not Game.flags.has("undermail_intro"):
		Game.flags["undermail_intro"] = true
		Game.say("Pip", "Jax. The lights are on, the belts are running, and nobody has been down here for forty-one years.")

func leave() -> void:
	if _busy or vault == null:
		return
	_busy = true
	w.player.controls_enabled = false
	Sfx.play("gust", 0.0, 1.2)
	await w.hud.fade_to(1.0, 0.45).finished
	w.player.recover_from_fall(outside, kiosk.global_rotation.y)
	_up()
	await get_tree().create_timer(0.3).timeout
	w.hud.fade_to(0.0, 0.6)
	_busy = false

## Everything above as it was.
func _up() -> void:
	outside = Vector3.INF
	vault.queue_free()
	vault = null
	if Game.quest_stage("um_" + world) != 1 and _tracked != "" and Game.is_quest_active(_tracked):
		Game.tracked_quest = _tracked
		Game.quest_updated.emit(_tracked)
	w.markers.erase("um_office")
	Game.markers.erase("um_office")
	_world(true)
	w.player.postmark_locked = false
	w.set("checkpoint", _check[0])
	w.set("checkpoint_yaw", _check[1])
	w.set("_launching", false)
	Sfx.loop("undermail", "amb_machine_room", false)
	Sfx.set_music(_tune)
	for n in w.get_children():
		if n is Pickup and (n as Node3D).global_position.y > DEPTH * 0.5:
			n.queue_free()

var _tune := "explore"

## Stops the world above, or starts it again.
func _world(on: bool) -> void:
	if not on:
		_tune = Sfx.tune()
		_check = [w.get("checkpoint"), w.get("checkpoint_yaw")]
		_kept.clear()
		for n in w.get_children():
			if n is Node3D and not (n in [w.player, w.get("pip"), vault, self]):
				_kept.append([n, (n as Node3D).visible, n.process_mode])
				(n as Node3D).visible = false
				n.process_mode = Node.PROCESS_MODE_DISABLED
		kiosk.visible = false
		surface = Terrain.height_override
		Terrain.height_override = vault.height
	else:
		for k in _kept:
			if is_instance_valid(k[0]):
				(k[0] as Node3D).visible = k[1]
				k[0].process_mode = k[2]
		_kept.clear()
		kiosk.visible = true
		Terrain.height_override = surface
	w.set_process(on)
	w.set_physics_process(on)
	for e in get_tree().get_nodes_in_group("_env"):
		if on:
			e.environment = _env
		else:
			_env = e.environment
			e.environment = _air()

func _exit_tree() -> void:
	if vault:
		Terrain.height_override = Callable()
		Sfx.loop("undermail", "amb_machine_room", false)
	outside = Vector3.INF

## The light and air of the place.
func _air() -> Environment:
	var look: Dictionary = LOOKS[world]
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = (look["wall"] as Color).lerp(Color(0.6, 0.68, 0.8), 0.6).darkened(0.25)
	sm.sky_horizon_color = Color(0.62, 0.62, 0.66)
	sm.ground_horizon_color = Color(0.42, 0.42, 0.47)
	sm.ground_bottom_color = (look["pit_light"] as Color).lerp(Color(0.4, 0.42, 0.5), 0.6).darkened(0.35)
	sm.sun_angle_max = 0.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.035, 0.05)
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.08
	e.glow_hdr_threshold = 1.0
	e.ssao_enabled = Game.quality >= 1
	e.ssao_radius = 1.4
	e.ssao_intensity = 1.8
	e.fog_enabled = true
	e.fog_light_color = (look["pit_light"] as Color).lerp(Color(0.5, 0.52, 0.6), 0.7).darkened(0.55)
	e.fog_density = 0.004
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.06
	return e

# ------------------------------------------------------------------ down there
func _restart_at(r: Dictionary) -> void:
	w.set("checkpoint", r["spot"])
	w.set("checkpoint_yaw", r["yaw"])

func _process(delta: float) -> void:
	if vault == null:
		if not Game.flags.has("undermail_all") and Post.delivered() >= Post.STATIONS.size():
			_calm = 0.0 if w.dialogue.active or w.menus.is_open() or w.get("_launching") or w.player.dead or not w.player.is_on_floor() else _calm + delta
			if _calm > 1.6:
				_calm = 0.0
				_last()
		if not _told and w.player and kiosk.global_position.distance_to(w.player.global_position) < 24.0 and not w.get("_launching"):
			_told = true
			if not Game.flags.has("um_seen_" + world):
				Game.flags["um_seen_" + world] = true
				Game.say("Pip", "That kiosk has a winged letter on it. That is the old Tube Post. That has been shut since before you were an egg." if not Game.flags.has("undermail_intro") else "Another Tube Post kiosk. There will be a letter down there.")
		return
	if _busy:
		return
	if w.dialogue.active or w.menus.is_open():
		_cool = 0.25
	else:
		_cool -= delta
	var p: Player = w.player
	p.controls_enabled = _cool <= 0.0
	p.postmark_locked = true
	if not p.dead:
		_restart_at(vault.back_to())
		if p.global_position.y < DEPTH * 0.5:
			# He has stamped himself somewhere above and recalled to it
			_up()

func _clerk() -> void:
	if _busy or w.dialogue.active:
		return
	var who: String = about["clerk"]
	if Game.quest_stage("um_" + world) >= 1:
		w.dialogue.start([[who, ["Still here. Still open. Nobody has said otherwise.", "Has it arrived? Do tell me it has arrived.", "I have re-stamped everything. Twice. It passes the time."].pick_random()]])
		return
	var got := Post.collected()
	var lines := Post.line(who, [about["hello"], ["Jax", "Jax Vega. Courier. Your machines nearly posted me."]] if got > 0 else [about["hello"], ["Jax", "Jax Vega. Courier. ...How long have you been down here?"]])
	lines += Post.line(who, Post.NIGHT[mini(got, Post.NIGHT.size() - 1)])
	lines += [[who, "The address says: '" + about["address"] + "'. You will need to sign for it."], func():
		vault.letter.visible = false
		(vault.office.get_node("Halo") as OmniLight3D).visible = false
		Sfx.sting("item")
		FX.sparks(vault.office.to_global(Vector3(-1.7, 2.2, 12.7)), Color(1.0, 0.85, 0.4), 26, 5.0), ["Jax", "Signed, dated and late. I'll see it gets there."]]
	w.dialogue.start(lines, func():
		Game.advance_quest("um_" + world, 1)
		Game.say("Pip", "The big glass tube goes straight back up. I would like it noted that I am nervous about it."))

func _deliver(n: NPC) -> void:
	var who := n.display_name.split(" ")[0]
	for alias in {"Marshal": "Juno", "Elder": "Sefa", "Keeper-Warden": "Lio"}.keys():
		if who == alias:
			who = {"Marshal": "Juno", "Elder": "Sefa", "Keeper-Warden": "Lio"}[alias]
	var lines := [["Jax", "Letter for you. It's forty-one years late. Sorry about that."]]
	lines += Post.line("The letter", about["letter"])
	lines += Post.line(who, about["reply"])
	w.dialogue.start(lines, func():
		Game.complete_quest("um_" + world)
		var got := Post.delivered()
		Game.notify.emit("Lost letters delivered: %d of %d" % [got, Post.STATIONS.size()], UI.GOLD)
		Game.save_game())

## All thirteen: the letter that was waiting for whoever managed it.
func _last() -> void:
	_tune = Sfx.tune()
	Sfx.set_music("home")
	w.dialogue.start(Post.LAST, func():
		Game.flags["undermail_all"] = true
		Game.add_credits(1300)
		Sfx.sting("mission")
		Game.notify.emit("Not one lost. Not once.  +1300 credits", UI.GOLD)
		Game.notify.emit("New jacket: Tube Post Blue  -  wear it from the Stamps page of the menu", UI.CYAN)
		Sfx.set_music(_tune if _tune != "" else "explore")
		Game.save_game())
