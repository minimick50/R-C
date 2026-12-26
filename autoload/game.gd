extends Node
## Global game state: player stats, inventory, quests, flags, settings and saving.

signal stats_changed
signal quest_updated(quest_id: String)
signal notify(text: String, color: Color)
signal subtitle(speaker: String, text: String)
signal level_up(new_level: int)
signal mission_done(title: String, reward: Dictionary)

const SAVE_PATH := "user://jax_and_pip_save.json"
const SETTINGS_PATH := "user://settings.cfg"
const SAVE_VERSION := 1

const QuestData := preload("res://scripts/quests.gd")

# --- Player progression ---
var max_health := 100.0
var health := 100.0
var credits := 0
var xp := 0
var level := 1
var weapons: Array[String] = []
var thorns := 12
var max_thorns := 12
var upgrades := {"blaster": 0, "crossbow": 0, "phaser": 0, "hammer": 0, "armor": 0}

# --- World state ---
var quests := {}          # id -> {"stage": int, "done": bool, "counter": int}
var tracked_quest := ""
var flags := {}           # arbitrary story flags
var collected := {}       # ids of one-off pickups already taken
var player_position := Vector3.ZERO
var has_position := false
var location := "verdance"
var play_time := 0.0
var enemies_defeated := 0

# --- Settings ---
var mouse_sensitivity := 1.0
var invert_y := false
var master_volume := 0.8
var fullscreen := false
var fov := 75.0
var music_volume := 0.8
var sfx_volume := 1.0
var shake_scale := 1.0
var difficulty := 1            # 0 relaxed, 1 courier, 2 legend
var quality := 2               # 0 low, 1 medium, 2 high
var smooth := true             # lower the resolution a little while the frame rate suffers (see Pace)
var _pace := Pace.new()

# Runtime only
var markers := {}         # marker id -> Node3D (registered by the world)
var in_menu := true
var job_title := ""        # a courier contract in progress takes over the tracker (see scripts/world/contracts.gd)
var job_text := ""
var job_marker: Node3D
var _album_t := 0.0
var _loose_change := 0.0
var _slow_t := 0.0
var _slow_said := false
var clock := 0.0           # seconds of game time: stops when paused, slows with slow motion

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_bring_old_things()
	load_settings()
	UI.setup()
	get_tree().node_added.connect(_on_node_added)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		UI.using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		UI.using_pad = false

## Every world's lighting is trimmed to the chosen graphics quality as it loads.
func _on_node_added(n: Node) -> void:
	if n is WorldEnvironment:
		n.add_to_group("_env")
		_clouds.call_deferred()
		_trim.call_deferred(n)

func _clouds() -> void:
	Chores.arrive()
	Grade.weather("", false)
	if get_tree().current_scene:
		Frontier.add_to(get_tree().current_scene)
		Skyland.add_sky(get_tree().current_scene)
		Undermail.add_to(get_tree().current_scene)
		Cabin.add_to(get_tree().current_scene)
		Landing.add_to(get_tree().current_scene)
		Angling.add_to(get_tree().current_scene)
		Quarter.add_to(get_tree().current_scene)
		Traffic.add_to(get_tree().current_scene)
		Townsfolk.add_to(get_tree().current_scene)
		CloudDome.add_to(get_tree().current_scene)
		Grade.apply(get_tree().current_scene)
		Detailer.run(get_tree().current_scene)
		Cliffs.add_to(get_tree().current_scene)
		Finish.run(get_tree().current_scene)
		Finish.settle(get_tree().current_scene)
		Contracts.add_to(get_tree().current_scene)
		LastCalm.add_to(get_tree().current_scene)
		Dressing.add_to(get_tree().current_scene)
		Wilds.add_to(get_tree().current_scene)
		Leafy.add_to(get_tree().current_scene)
		Finish.thrift(get_tree().current_scene)
		OneShadow.run(get_tree().current_scene)
		Weld.run(get_tree().current_scene)
		Tidy.run(get_tree().current_scene)

## On the way out. If the engine shuts down while low-priority work is still waiting its turn (its own shaders, mostly), its helpers fall
## asleep over it and the game never closes. An empty job joins the back of that line, and when it comes round the line is empty.
func _exit_tree() -> void:
	Models.finish()
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(_last_out))

static func _last_out() -> void:
	pass

func _trim(n: WorldEnvironment) -> void:
	if not is_instance_valid(n) or n.environment == null:
		return
	var e := n.environment
	e.ssao_enabled = quality >= 1
	e.ssil_enabled = false
	e.volumetric_fog_enabled = e.volumetric_fog_enabled and quality >= 2

func _process(delta: float) -> void:
	if smooth and not in_menu and not get_tree().paused and DisplayServer.get_name() != "headless" and OS.get_environment("CC_TEST") == "":
		if _pace.step(Engine.get_frames_per_second(), minf(delta / maxf(Engine.time_scale, 0.05), 0.2)):
			_set_scale()
	# Struggling for more than a few seconds: say once what would help
	if not in_menu and not _slow_said and quality > 0 and DisplayServer.get_name() != "headless":
		_slow_t = _slow_t + delta if Engine.get_frames_per_second() < 38.0 else maxf(0.0, _slow_t - delta * 2.0)
		if _slow_t > 12.0:
			_slow_said = true
			notify.emit("Running slowly? Esc, Settings, Graphics: try %s. It takes effect in the next place you load." % ["", "Low",
				"Medium"][quality], Color(1.0, 0.8, 0.5))
	if not get_tree().paused:
		clock += delta
	if not in_menu and not get_tree().paused:
		play_time += delta
		_album_t += delta
		if _album_t > 2.0:
			_album_t = 0.0
			Album.check()

# ------------------------------------------------------------------ input
func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "dodge": [KEY_Q, KEY_CTRL],
		"interact": [KEY_E], "melee": [KEY_F, KEY_V], "reload": [KEY_R],
		"weapon_1": [KEY_1], "weapon_2": [KEY_2], "weapon_3": [KEY_3], "weapon_4": [KEY_4], "weapon_5": [KEY_5], "weapon_6": [KEY_6],
		"weapon_7": [KEY_7], "weapon_8": [KEY_8], "weapon_9": [KEY_9], "weapon_10": [KEY_0],
		"journal": [KEY_J, KEY_TAB], "training": [KEY_K], "map": [KEY_M], "pause": [KEY_ESCAPE, KEY_P], "tether": [KEY_G],
		"uplink": [KEY_H], "postmark": [KEY_T],
	}
	for action in keys:
		_add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	_add_action("fire")
	_add_mouse("fire", MOUSE_BUTTON_LEFT)
	_add_action("aim")
	_add_mouse("aim", MOUSE_BUTTON_RIGHT)
	_add_action("weapon_next")
	_add_mouse("weapon_next", MOUSE_BUTTON_WHEEL_DOWN)
	_add_action("weapon_prev")
	_add_mouse("weapon_prev", MOUSE_BUTTON_WHEEL_UP)
	# Controller
	_add_joy_button("jump", JOY_BUTTON_A)
	_add_joy_button("dodge", JOY_BUTTON_B)
	_add_joy_button("melee", JOY_BUTTON_X)
	_add_joy_button("interact", JOY_BUTTON_Y)
	_add_joy_button("sprint", JOY_BUTTON_LEFT_STICK)
	_add_joy_button("weapon_next", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("weapon_prev", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button("pause", JOY_BUTTON_START)
	_add_joy_button("journal", JOY_BUTTON_BACK)
	_add_joy_button("map", JOY_BUTTON_DPAD_UP)
	_add_joy_button("tether", JOY_BUTTON_DPAD_DOWN)
	_add_joy_button("tether", JOY_BUTTON_RIGHT_STICK)
	_add_joy_button("uplink", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button("postmark", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_axis("fire", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_joy_axis("aim", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	for a in ["look_left", "look_right", "look_up", "look_down"]:
		_add_action(a)
	_add_joy_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_add_joy_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_add_joy_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_add_joy_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)

func _add_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)

func _add_mouse(action: String, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)

func _add_joy_button(action: String, button: JoyButton) -> void:
	_add_action(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)

func _add_joy_axis(action: String, axis: JoyAxis, value: float) -> void:
	_add_action(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)

# ------------------------------------------------------------------ new game
func new_game() -> void:
	job_title = ""
	max_health = 100.0
	health = 100.0
	credits = 25
	xp = 0
	level = 1
	weapons = []
	thorns = 12
	max_thorns = 12
	upgrades = {"blaster": 0, "crossbow": 0, "phaser": 0, "hammer": 0, "armor": 0, "scattergun": 0, "arc": 0, "seeker": 0, "frost": 0,
		"prism": 0, "grav": 0, "disc": 0, "tether": 0, "uplink": 0, "glider": 0, "postmark": 0}
	quests = {}
	flags = {}
	collected = {}
	has_position = false
	location = "verdance"
	play_time = 0.0
	enemies_defeated = 0
	tracked_quest = ""
	start_quest("touchdown", false)

# ------------------------------------------------------------------ stats
func xp_for_next() -> int:
	return 100 + (level - 1) * 75

func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_for_next():
		xp -= xp_for_next()
		level += 1
		max_health += 15.0
		health = max_health
		level_up.emit(level)
		notify.emit("LEVEL UP!  Level %d  -  Max health +15, damage +6%%, and a training point (K to spend it)" % level, Color(1, 0.85, 0.3))
		Sfx.play("levelup")
	stats_changed.emit()

func add_credits(amount: int) -> void:
	if amount > 0:
		_loose_change += amount * 0.1 * Mastery.rank("nose")
		amount += int(_loose_change)
		_loose_change -= int(_loose_change)
	credits += amount
	stats_changed.emit()

func damage_multiplier() -> float:
	return 1.0 + (level - 1) * 0.06

func weapon_damage(weapon: String, base: float) -> float:
	var per_rank := {"blaster": 0.3, "crossbow": 0.3, "phaser": 0.3, "hammer": 0.35, "scattergun": 0.3, "arc": 0.3, "seeker": 0.3,
		"frost": 0.3, "prism": 0.3, "grav": 0.3, "disc": 0.3, "tether": 0.3, "uplink": 0.3, "glider": 0.3, "postmark": 0.3, "pip": 0.3}
	return base * damage_multiplier() * (1.0 + upgrades.get(weapon, 0) * per_rank.get(weapon, 0.25)) * Mastery.damage_bonus(weapon)

const WORLD_ORDER := ["verdance", "halcyon", "tessaly", "solenne", "embrys", "oriel", "kaldra", "meridian", "seren", "haven", "vesper", "farthing", "jubilee"]

## How far along the story the current world is, from 0 to 11.
func world_tier() -> int:
	return maxi(0, WORLD_ORDER.find(location))

## How much harder everything hits here than on the first world. It grows slowly at first and faster later on, about as Jax's health does: he has four
## and a half times as much at the end, and with a straight line the last worlds were the easiest ones (tools/dev/fair.gd, foes_fair.gd).
func threat() -> float:
	var t := world_tier()
	return (1.0 + 0.08 * t + 0.0095 * t * t) * [0.55, 1.0, 1.6][difficulty]

## How much more a robot can take here than on the first world.
func toughness() -> float:
	return (1.0 + 0.08 * world_tier()) * [0.85, 1.0, 1.3][difficulty]

func damage_taken_multiplier() -> float:
	return 1.0 - upgrades.get("armor", 0) * 0.12

func give_weapon(id: String) -> void:
	if not weapons.has(id):
		weapons.append(id)
		if not in_menu:
			Sfx.sting("item")
		stats_changed.emit()

func heal(amount: float) -> void:
	health = min(max_health, health + amount)
	stats_changed.emit()

# ------------------------------------------------------------------ quests
func quest_def(id: String) -> Dictionary:
	return QuestData.QUESTS.get(id, FrontierQuests.QUESTS.get(id, {})) if not id.begins_with("um_") else Post.quest(id)

func start_quest(id: String, announce := true) -> void:
	if quests.has(id):
		return
	quests[id] = {"stage": 0, "done": false, "counter": 0}
	var def := quest_def(id)
	if def.get("main", false) or tracked_quest == "" or is_quest_done(tracked_quest):
		tracked_quest = id
	if announce:
		notify.emit("New mission: " + def.get("title", id), Color(0.4, 0.95, 1.0))
		Sfx.play("quest")
	quest_updated.emit(id)

func is_quest_active(id: String) -> bool:
	return quests.has(id) and not quests[id]["done"]

func is_quest_done(id: String) -> bool:
	return quests.has(id) and quests[id]["done"]

func quest_stage(id: String) -> int:
	if not quests.has(id):
		return -1
	return quests[id]["stage"]

func at_stage(id: String, stage: int) -> bool:
	return is_quest_active(id) and quests[id]["stage"] == stage

func advance_quest(id: String, to_stage := -1) -> void:
	if not is_quest_active(id):
		return
	var def := quest_def(id)
	var q: Dictionary = quests[id]
	q["stage"] = (q["stage"] + 1) if to_stage < 0 else to_stage
	q["counter"] = 0
	if q["stage"] >= def["stages"].size():
		complete_quest(id)
		return
	Sfx.play("objective")
	quest_updated.emit(id)
	save_game()

func add_quest_counter(id: String) -> void:
	if not is_quest_active(id):
		return
	var q: Dictionary = quests[id]
	q["counter"] += 1
	var need := objective_count(id)
	if need > 0 and q["counter"] >= need:
		advance_quest(id)
	else:
		Sfx.play("objective")
		quest_updated.emit(id)

func complete_quest(id: String) -> void:
	var def := quest_def(id)
	quests[id]["done"] = true
	var reward: Dictionary = def.get("reward", {})
	var parts := []
	if reward.get("credits", 0) > 0:
		add_credits(reward["credits"])
		parts.append("+%d credits" % reward["credits"])
	if reward.get("xp", 0) > 0:
		parts.append("+%d XP" % reward["xp"])
	Sfx.sting("mission")
	if mission_done.get_connections().is_empty():
		notify.emit("Mission complete: %s   %s" % [def.get("title", id), "  ".join(parts)], Color(1.0, 0.8, 0.3))
	mission_done.emit(def.get("title", id), reward)
	if reward.get("xp", 0) > 0:
		add_xp(reward["xp"])
	if tracked_quest == id:
		tracked_quest = ""
		for qid in quests:
			if not quests[qid]["done"] and quest_def(qid).get("main", false):
				tracked_quest = qid
		if tracked_quest == "":
			for qid in quests:
				if not quests[qid]["done"]:
					tracked_quest = qid
	var next: String = def.get("next", "")
	if next != "":
		start_quest(next)
	quest_updated.emit(id)
	save_game()

func objective_count(id: String) -> int:
	var def := quest_def(id)
	var stage: int = quests[id]["stage"]
	if stage >= def["stages"].size():
		return 0
	return def["stages"][stage].get("count", 0)

func objective_text(id: String) -> String:
	if not quests.has(id):
		return ""
	var def := quest_def(id)
	var q: Dictionary = quests[id]
	if q["done"]:
		return "Complete"
	var st: Dictionary = def["stages"][q["stage"]]
	var text: String = st["text"]
	if st.get("count", 0) > 0:
		text += "  (%d/%d)" % [q["counter"], st["count"]]
	return "%s: %s" % [QuestData.PLACES[QuestData.home(id)], text] if elsewhere(id) else text

## Whether a quest is waiting on another world.
func elsewhere(id: String) -> bool:
	var w := QuestData.home(id)
	return w != "" and w != location and QuestData.PLACES.has(w)

func objective_marker(id: String) -> String:
	if not is_quest_active(id):
		return ""
	var st: Dictionary = quest_def(id)["stages"][quests[id]["stage"]]
	return st.get("marker", "")

func tracked_marker_node() -> Node3D:
	if job_title != "":
		return job_marker if is_instance_valid(job_marker) else null
	if tracked_quest == "" or not is_quest_active(tracked_quest):
		return null
	var id := "ship_hatch" if elsewhere(tracked_quest) else objective_marker(tracked_quest)
	if id == "":
		return null
	var node = markers.get(id)
	if node == null or not is_instance_valid(node):
		return null
	return Frontier.here.way_to(node) if Frontier.here else node

func say(speaker: String, text: String) -> void:
	subtitle.emit(speaker, text)

# ------------------------------------------------------------------ save / load
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

## Everything worth keeping.
func to_save() -> Dictionary:
	return {
		"version": SAVE_VERSION, "max_health": max_health, "health": health, "credits": credits,
		"xp": xp, "level": level, "weapons": weapons, "thorns": thorns, "max_thorns": max_thorns,
		"upgrades": upgrades, "quests": quests, "tracked": tracked_quest, "flags": flags,
		"collected": collected, "location": location, "play_time": play_time,
		"enemies_defeated": enemies_defeated,
		"pos": [player_position.x, player_position.y, player_position.z], "has_pos": has_position,
	}

func save_game() -> bool:
	if in_menu:
		return false
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		notify.emit("Could not save the game.", Color(1, 0.4, 0.3))
		return false
	f.store_string(JSON.stringify(to_save(), "\t"))
	f.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(SAVE_PATH)) != OK:
		return false
	return true

## The game, the ship and a few of Jax's things have had other names. A save from those days is read as if it had been written today.
const OLD_WORDS := {"wrench": "hammer", "kestrel": "tuppence", "\"bolts\"": "\"thorns\"", "\"max_bolts\"": "\"max_thorns\""}
const OLD_NAME := "Cosmic Courier"
const OLD_SAVE := "cosmic_courier_save.json"

func _in_new_words(text: String) -> String:
	for w in OLD_WORDS:
		text = text.replace(w, OLD_WORDS[w])
	return text

## Under its old name the game kept its things in another folder. They are copied from there the first time; the old ones stay where they are.
func _bring_old_things() -> void:
	var old := OS.get_user_data_dir().get_base_dir().path_join(OLD_NAME)
	if has_save() or FileAccess.file_exists(SETTINGS_PATH) or not DirAccess.dir_exists_absolute(old):
		return
	for f in [[OLD_SAVE, SAVE_PATH], ["settings.cfg", SETTINGS_PATH]]:
		var from := old.path_join(f[0])
		if FileAccess.file_exists(from):
			DirAccess.copy_absolute(from, ProjectSettings.globalize_path(f[1]))

func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(_in_new_words(f.get_as_text()))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != SAVE_VERSION:
		return false
	max_health = float(data["max_health"])
	health = float(data["health"])
	credits = int(data["credits"])
	xp = int(data["xp"])
	level = int(data["level"])
	weapons.clear()
	for w in data["weapons"]:
		weapons.append(String(w))
	thorns = int(data["thorns"])
	max_thorns = int(data["max_thorns"])
	upgrades = {}
	for k in data["upgrades"]:
		upgrades[k] = int(data["upgrades"][k])
	quests = {}
	for k in data["quests"]:
		var q: Dictionary = data["quests"][k]
		quests[k] = {"stage": int(q["stage"]), "done": bool(q["done"]), "counter": int(q["counter"])}
	tracked_quest = data["tracked"]
	flags = data["flags"]
	collected = data["collected"]
	location = data["location"]
	play_time = float(data["play_time"])
	enemies_defeated = int(data.get("enemies_defeated", 0))
	var p: Array = data["pos"]
	player_position = Vector3(p[0], p[1], p[2])
	has_position = bool(data["has_pos"])
	return true

# ------------------------------------------------------------------ settings
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		mouse_sensitivity = cfg.get_value("controls", "mouse_sensitivity", 1.0)
		invert_y = cfg.get_value("controls", "invert_y", false)
		master_volume = cfg.get_value("audio", "master_volume", 0.8)
		fullscreen = cfg.get_value("video", "fullscreen", false)
		fov = cfg.get_value("video", "fov", 75.0)
		quality = cfg.get_value("video", "quality", 2)
		smooth = cfg.get_value("video", "smooth", true)
		difficulty = clampi(cfg.get_value("game", "difficulty", 1), 0, 2)
		shake_scale = cfg.get_value("video", "shake_scale", 1.0)
		music_volume = cfg.get_value("audio", "music_volume", 0.8)
		sfx_volume = cfg.get_value("audio", "sfx_volume", 1.0)
	apply_settings()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "smooth", smooth)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("video", "shake_scale", shake_scale)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.save(SETTINGS_PATH)
	apply_settings()

func _set_scale() -> void:
	var s: float = [0.67, 0.85, 1.0][quality] * (_pace.value if smooth else 1.0)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = maxf(s, 0.5)

func apply_settings() -> void:
	var hz := DisplayServer.screen_get_refresh_rate()
	_pace.target = clampf(hz, 30.0, 60.0) if hz > 1.0 else 60.0
	AudioServer.set_bus_volume_db(0, linear_to_db(max(master_volume, 0.0001)))
	for b in [["Music", music_volume], ["SFX", sfx_volume], ["Ambience", sfx_volume]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(b[1], 0.0001)))
	var vp := get_viewport()
	if vp:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X][quality]
		_set_scale()
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	for n in get_tree().get_nodes_in_group("_env"):
		_trim(n)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
