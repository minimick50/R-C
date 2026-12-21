extends Node3D
## Builds the world (sea, islands, sky), spawns everything and runs the game rules.

const FX = preload("res://scripts/fx.gd")
const Toon = preload("res://scripts/toon.gd")
const Landform = preload("res://scripts/landform.gd")
const PlayerScript = preload("res://scripts/player.gd")
const BoatScript = preload("res://scripts/boat.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const CameraRigScript = preload("res://scripts/camera_rig.gd")
const HudScript = preload("res://scripts/hud.gd")
const NpcScript = preload("res://scripts/npc.gd")
const ChestScript = preload("res://scripts/chest.gd")
const BarrelScript = preload("res://scripts/barrel.gd")
const BossScript = preload("res://scripts/boss.gd")
const CannonballScript = preload("res://scripts/cannonball.gd")
const SnapfinScript = preload("res://scripts/snapfin.gd")
const CrabScript = preload("res://scripts/crab.gd")
const UpdraftScript = preload("res://scripts/updraft.gd")
const PuzzleScript = preload("res://scripts/crystal_puzzle.gd")
const SalvageScript = preload("res://scripts/salvage.gd")
const TuftScript = preload("res://scripts/tuft.gd")
const DummyScript = preload("res://scripts/dummy.gd")
const FishingScript = preload("res://scripts/fishing.gd")
const BoomerangScript = preload("res://scripts/boomerang.gd")
const TargetScript = preload("res://scripts/target.gd")
const DivebirdScript = preload("res://scripts/divebird.gd")
const ShellbackScript = preload("res://scripts/shellback.gd")
const GhostshipScript = preload("res://scripts/ghostship.gd")
const TidecoilScript = preload("res://scripts/tidecoil.gd")
const VaultScript = preload("res://scripts/vault.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const FortTowerScript = preload("res://scripts/forttower.gd")
const GalleryScript = preload("res://scripts/gallery.gd")
const SloopScript = preload("res://scripts/sloop.gd")
const MossguardScript = preload("res://scripts/mossguard.gd")
const MerchantShipScript = preload("res://scripts/merchantship.gd")
const FlagshipScript = preload("res://scripts/flagship.gd")
const BrazierScript = preload("res://scripts/brazier.gd")
const BrambleScript = preload("res://scripts/bramble.gd")
const WeaponsScript = preload("res://scripts/weapons.gd")
const EMBER_POS := Vector3(-205, 0, 35)
const REACH_POS := Vector3(90, 0, -255)
const MusketeerScript = preload("res://scripts/musketeer.gd")
const FLAGSHIP_POS := Vector3(240, 0, -115)
const GrappleScript = preload("res://scripts/grapple.gd")
const HoldScript = preload("res://scripts/hold.gd")
const HOOK_C := Vector3(225, 0, 45)
const HOOK_PILLARS := [[Vector3(20, 0, -14), 7.0, 2.6], [Vector3(33, 0, -30), 12.0, 2.4], [Vector3(22, 0, -46), 17.0, 2.4], [Vector3(4, 0, -53), 23.0, 3.6]]
const FORT_C := Vector3(165, 0, -150)
const TOWER_SPOTS := [Vector3(-30, 0, 6), Vector3(-16, 0, 26), Vector3(8, 0, 29)]
const V_TRIM_COLOR := Color(0.95, 0.6, 0.45)
const VAULT_HATCH := Vector3(13.0, 1.85, 135.0)
const DungeonScript = preload("res://scripts/dungeon.gd")
const WhirlpoolScript = preload("res://scripts/whirlpool.gd")
const DolphinsScript = preload("res://scripts/dolphins.gd")
const WhaleScript = preload("res://scripts/whale.gd")
const WaterspoutScript = preload("res://scripts/waterspout.gd")
const SeaStackScript = preload("res://scripts/seastack.gd")
const BombScript = preload("res://scripts/bomb.gd")
const CrackRockScript = preload("res://scripts/crackrock.gd")
const ArenaScript = preload("res://scripts/arena.gd")
const SkyTempleScript = preload("res://scripts/skytemple.gd")
const CargoScript = preload("res://scripts/cargo.gd")
const CachesScript = preload("res://scripts/caches.gd")
const SquallScript = preload("res://scripts/squall.gd")
const CaptainShipScript = preload("res://scripts/captain_ship.gd")
const SAVE_PATH := "user://gale_isles_save.json"
const STORM_CENTER := Vector3(0, 0, -215)
const OCEAN_SHADER = preload("res://shaders/ocean.gdshader")
const RING_SHADER = preload("res://shaders/foam_ring.gdshader")

const PEARLS_TOTAL := 3
const HOME_SPAWN := Vector3(0, 2.5, 6)
const BOAT_DOCK := Vector3(28, 0, 2.6)

const SAND := Color(0.76, 0.69, 0.55)
const GRASS := Color(0.42, 0.58, 0.3)
const GRASS_DARK := Color(0.34, 0.5, 0.26)
const ROCK := Color(0.45, 0.43, 0.41)
const EARTH := Color(0.46, 0.4, 0.32)
const TRUNK := Color(0.48, 0.36, 0.26)
const LEAF := Color(0.3, 0.5, 0.24)
const WOOD := Color(0.5, 0.34, 0.2)

var state := "title"
var time := 0.0
var wind_dir := Vector3(1, 0, -0.4).normalized()
var glass := 0
var pearls := 0
var won := false

var player: CharacterBody3D
var boat: CharacterBody3D
var cam_rig: Node3D
var hud: CanvasLayer
var title_target: Node3D

var ocean: MeshInstance3D
var ocean_mat: ShaderMaterial
var ring_mat: ShaderMaterial
var island_rings: Array[ShaderMaterial] = []
var foam_mats: Array = []
var wind_fx: CPUParticles3D
var clouds: Array[Node3D] = []
var birds: Array = []
var signs: Array = []
var sfx := {}
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index := 0
var wind_cooldown := 0.0
var wind_angle := 1.95
var wind_target := 1.95
var wind_timer := 90.0
var wind_strength := 1.0
var died_timer := -1.0
var rng := RandomNumberGenerator.new()

var interactables: Array = []
var fishing: Node3D
var fish_log := {}
var fish_reward := false
var has_boomerang := false
var boomerang_node: Node3D
var phantom: Node3D
var phantom_tonight := false
var phantom_sunk := false
var tide_slain := false
var vault: Node3D
var vault_open := false
var vault_wall_open := false
var vault_bridge := false
var vault_key := false
var vault_door_open := false
var vault_cleared := false
var big_bag := false
var fort_towers: Array = []
var fort_freed := false
var fort_gate: Node3D
var tess_cage: Node3D
var gallery: Node3D
var gallery_best := 0
var gallery_won := false
var has_grapple := false
var grapple: Node3D
var grapple_spots: Array = []
var hold: Node3D
var hold_key := false
var hold_door_open := false
var hold_cleared := false
var hold_lid: Node3D
var moon_charm := false
var treasure_chart := false
var nyx_heart := false
var nyx: Node3D
var nyx_skiff: Node3D
var raid_state := ""
var raid_nodes: Array = []
var raid_done := false
var raid_tick := 0.0
var tidecoil: Node3D
var dungeon: Node3D
var in_cave := false
var has_small_key := false
var cave_door_open := false
var cave_cleared := false
var feathers: Array = []
var feathers_known := false
var wren_paid := 0
var has_glider := false
var stacks_broken: Array = []
var has_bombs := false
var bombs := 0
var rocks_broken: Array = []
var arena_won := false
var sword_level := 0
var arena: Node3D
var lock_target: Node3D = null
var sky_cleared := false
var golden := false
var sail_dyes: Array = []
var sail_dye := "Classic"
const DYE_PRICE := 40
const SAIL_DYES := {
	"Classic": [Color(0.98, 0.97, 0.92), Color(0.2, 0.45, 0.9)],
	"Crimson": [Color(0.85, 0.2, 0.22), Color(0.98, 0.92, 0.8)],
	"Seafoam": [Color(0.55, 0.9, 0.8), Color(0.12, 0.45, 0.5)],
	"Royal": [Color(0.42, 0.26, 0.72), Color(1.0, 0.8, 0.3)],
	"Midnight": [Color(0.16, 0.18, 0.27), Color(0.85, 0.87, 0.97)],
	"Sunset": [Color(1.0, 0.62, 0.3), Color(0.9, 0.25, 0.45)],
}
var has_conch := false
var visited: Array = []
var visit_tick := 0.0
var quill_paid := false
const CHART_ISLES := ["Home Isle", "Breezy Isle", "Stone Isle", "Ruin Isle", "Gull Rock", "Brawler's Ring", "Windspire Islet", "Redsail Fort", "Hookspire", "Storm Isle", "Emberwick Isle", "Wreckers' Reach"]
var spawn_records: Array = []
var recording_spawns := false
var respawn_tick := 0.0
const RESPAWN_TIME := 180.0
var sky: Node3D
const ROCK_SPOTS := [
	{"id": "home", "pos": Vector3(0, 1.85, -10.5), "contents": "glass", "amount": 50},
	{"id": "breezy", "pos": Vector3(102, 1.85, -59), "contents": "glass", "amount": 100},
	{"id": "ruin", "pos": Vector3(23, 1.85, 128), "contents": "heart_container", "amount": 0},
]
const STACK_SPOTS := [Vector3(-80, 0, 95), Vector3(150, 0, -60), Vector3(-170, 0, -20), Vector3(70, 0, -160)]
const FEATHER_SPOTS := [Vector3(-6, 11.0, -6), Vector3(6, 7.2, -6), Vector3(104.5, 14.2, -47), Vector3(96, 10.4, -54),
	Vector3(-101, 4.6, -32), Vector3(-108.5, 5.2, -28), Vector3(15, 6.0, 134), Vector3(-150, 5.4, 107),
	Vector3(-45, 7.0, 65), Vector3(145, 7.0, 50), Vector3(40, 7.0, -110), Vector3(674.5, 306.5, 674.5)]
const CAVE_MOUTH := Vector3(-108.5, 1.85, -29.4)
var collected_pearls: Array = []
var opened_chests: Array = []
var heart_upgrades := 0
var shop_hearts := 0
var bottles: Array = []
var bottle_reward := false
var letters_known := false
var salvaged: Array = []
var playtime := 0.0
var credits_shown := false
var dialog_closed_frame := -1

# Weather
var rain := 0.0
var rain_target := 0.0
var weather_timer := 150.0
var rain_fx: CPUParticles3D
var rainbow: MeshInstance3D
var rainbow_mat: ShaderMaterial
var rainbow_time := 0.0
var spout: Node3D
var spout_timer := 8.0
var sloop_timer := 45.0
var sloops_sunk := 0
var bounty_claimed := false
var merchant_rescues := 0
var boom_fire := 0.0
var ember_solved := false
var reach_cleared := false
var cargo: Node3D
var squall: Node3D
var squall_vec := Vector4(0, 0, 1, 0)
var squall_timer := 150.0
var squall_hint := false
var voyages_done := 0
var cargo_rolls := 0
var cargo_saved: Dictionary = {}
var caches: Node
var caches_dug := 0
var cache_saved: Dictionary = {}
const VOYAGE_GOAL := 5
const TRADER_DYE := [Color(0.2, 0.33, 0.5), Color(0.95, 0.78, 0.35)]
const HUNTER_DYE := [Color(0.1, 0.1, 0.12), Color(0.85, 0.65, 0.2)]
const CASTAWAY_DYE := [Color(0.82, 0.74, 0.58), Color(0.55, 0.22, 0.16)]
const WANTED := [
	{"id": "maddox", "captain": "Grimtooth Maddox", "ship": "The Rusted Gull", "lair": Vector3(-60, 0, -120), "hp": 15, "volley": 2, "escorts": 0, "pay": 150,
		"sail": Color(0.6, 0.32, 0.16), "where": "north-west of Home Isle, between Stone Isle and Storm Isle", "note": "Rams merchants for sport. Fires two-gun volleys."},
	{"id": "vey", "captain": "Sable Vey", "ship": "The Black Wake", "lair": Vector3(100, 0, 160), "hp": 18, "volley": 2, "escorts": 1, "pay": 200,
		"sail": Color(0.13, 0.13, 0.16), "where": "far to the south-east, between Ruin Isle and the Brawler's Ring", "note": "Never sails without an escort sloop."},
	{"id": "rook", "captain": "Old Barnaby Rook", "ship": "The Iron Hen", "lair": Vector3(230, 0, -40), "hp": 24, "volley": 3, "escorts": 2, "pay": 300,
		"sail": Color(0.42, 0.44, 0.47), "where": "the far east, between Hookspire and Redsail Fort", "note": "A plated hull and three-gun volleys. Two sloops ride with her."},
]
var wanted_done: Array = []
var wanted_active := ""
var wanted_ship: Node3D
var wreckers_left := 0
var brambles_burnt: Array = []
var weapons: Node
var hitting_shot: Node = null
var flagship_beaten := false
var hats_owned: Array = []
var tonics := 0
var planks := 8
var ironbound := false
var has_jib := false
var has_pump := false
var deep_hold := false
var has_deckhand := false
const DECKHAND_PATCH := 6.0
const DECKHAND_PRICE := 175
var deckhand_timer := 0.0
var bail_hint := false
const PLANK_CAP := 15
var patch_timer := -1.0
var holed_hint := false
const TONIC_MAX := 2
var hat := ""
const HAT_PRICES := {"Straw Hat": 80, "Sailor Cap": 120}
var flagship: Node3D
const BOUNTY_GOAL := 5
const CHEST_TOTAL := 27
# Grapple perches off the old islands: [island centre, outward angle (deg), top height, chest id, contents, amount]
const PERCHES := [
	[Vector3(-110, 0, -40), 200.0, 11.0, "perch_stone", "heart_container", 0],
	[Vector3(105, 0, -50), 20.0, 10.0, "perch_breezy", "glass", 60],
	[Vector3(25, 0, 140), 120.0, 11.0, "perch_ruin", "glass", 80],
]
const PRIZE_DYE := [Color(0.72, 0.1, 0.12), Color(0.1, 0.08, 0.1)]
var vr_zoomed := false
var sea_ambience: AudioStreamPlayer
const BOTTLES_TOTAL := 5
var swift_sail := false
var boss_defeated := false
var storm_spawned := false
var has_save := false
var settings := {"sens": 1.0, "Music": 0.8, "SFX": 0.8, "invert_y": 0.0}
var storm_clouds: Array[Node3D] = []
var lightning_timer := 4.0
var autosave_timer := 30.0

# Atmosphere / day-night
const DAY_LENGTH := 480.0
var tod := 0.32
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var cloud_mat: ShaderMaterial
var cloud_top: StandardMaterial3D
var cloud_base: StandardMaterial3D
var stars: MultiMeshInstance3D
var star_mat: StandardMaterial3D
var lighthouse_light: OmniLight3D
var lighthouse_beam: Node3D
var beam_mat: StandardMaterial3D
var night := 0.0
var fireflies: Array = []
var window_mat: StandardMaterial3D
var boss_intro_done := false
var cannon_cooldown := 0.0
var ammo := "round"
var chain_shot := 0
var fire_shot := 0
const AMMO_CAP := 10
var islands: Array = []
var music_sea: AudioStreamPlayer
var music_boss: AudioStreamPlayer
var music_cave: AudioStreamPlayer
var music_sky: AudioStreamPlayer
const PALETTES := {
	"day": {"top": Color(0.13, 0.42, 0.86), "hor": Color(0.72, 0.86, 0.95), "light": Color(1.0, 0.95, 0.82), "energy": 0.95,
		"amb": Color(0.58, 0.68, 0.9), "amb_e": 0.3, "deep": Color(0.02, 0.2, 0.42), "crest": Color(0.06, 0.48, 0.62), "foam": Color(0.95, 0.98, 1.0), "shallow": Color(0.22, 0.76, 0.74)},
	"dusk": {"top": Color(0.2, 0.22, 0.42), "hor": Color(0.98, 0.58, 0.36), "light": Color(1.0, 0.72, 0.58), "energy": 0.74,
		"amb": Color(0.55, 0.5, 0.78), "amb_e": 0.34, "deep": Color(0.06, 0.12, 0.24), "crest": Color(0.42, 0.32, 0.36), "foam": Color(1.0, 0.82, 0.7), "shallow": Color(0.4, 0.5, 0.52)},
	"night": {"top": Color(0.02, 0.03, 0.09), "hor": Color(0.08, 0.12, 0.22), "light": Color(0.5, 0.62, 0.95), "energy": 0.32,
		"amb": Color(0.32, 0.4, 0.66), "amb_e": 0.38, "deep": Color(0.01, 0.04, 0.1), "crest": Color(0.04, 0.12, 0.22), "foam": Color(0.45, 0.55, 0.75), "shallow": Color(0.05, 0.2, 0.28)},
	"storm": {"top": Color(0.18, 0.2, 0.25), "hor": Color(0.4, 0.43, 0.46), "light": Color(0.72, 0.76, 0.82), "energy": 0.42,
		"amb": Color(0.46, 0.5, 0.56), "amb_e": 0.35, "deep": Color(0.04, 0.1, 0.15), "crest": Color(0.14, 0.24, 0.28), "foam": Color(0.75, 0.8, 0.8), "shallow": Color(0.16, 0.34, 0.36)},
}

func _ready() -> void:
	weapons = WeaponsScript.new()
	weapons.main = self
	add_child(weapons)
	rng.seed = 20261221
	_load_game()
	_setup_input()
	recording_spawns = true
	_build_environment()
	_build_ocean()
	_build_islands()
	_build_gull_rock()
	arena = ArenaScript.new()
	arena.main = self
	add_child(arena)
	arena.build()
	_build_sky_props()
	sky = SkyTempleScript.new()
	sky.main = self
	add_child(sky)
	sky.build()
	_build_sea()
	_spawn_actors()
	dungeon = DungeonScript.new()
	dungeon.main = self
	add_child(dungeon)
	vault = VaultScript.new()
	vault.main = self
	add_child(vault)
	recording_spawns = false
	_send_isles_to_ocean()
	_maybe_spawn_flagship()
	for wp_pos in [Vector3(0, 0, -165), Vector3(-115, 0, 150), Vector3(122, 0, 100)]:
		var wp := WhirlpoolScript.new()
		wp.main = self
		wp.position = wp_pos
		add_child(wp)
	_build_coilwater()
	_build_fort()
	_build_hookspire()
	_build_perches()
	_build_emberwick()
	_build_reach()
	hold = HoldScript.new()
	hold.main = self
	add_child(hold)
	cargo = CargoScript.new()
	cargo.main = self
	add_child(cargo)
	cargo.load_job(cargo_saved)
	caches = CachesScript.new()
	caches.main = self
	add_child(caches)
	if not cache_saved.is_empty():
		caches.start_dig(str(cache_saved.get("isle", "")), Vector3(float(cache_saved.x), float(cache_saved.y), float(cache_saved.z)))
	for i in STACK_SPOTS.size():
		var sid := "stack_%d" % i
		if stacks_broken.has(sid):
			continue
		var st := SeaStackScript.new()
		st.main = self
		st.stack_id = sid
		st.position = STACK_SPOTS[i]
		add_child(st)
	for spot in ROCK_SPOTS:
		if rocks_broken.has(spot.id):
			_chest(spot.pos, "rock_" + spot.id, spot.contents, spot.amount)
		else:
			var cr := CrackRockScript.new()
			cr.main = self
			cr.rock_id = spot.id
			cr.position = spot.pos
			add_child(cr)
	var pod := DolphinsScript.new()
	pod.main = self
	add_child(pod)
	var whale := WhaleScript.new()
	whale.main = self
	add_child(whale)
	for i in FEATHER_SPOTS.size():
		var fid := "feather_%d" % i
		if not feathers.has(fid):
			var f := spawn_pickup("feather", 1, FEATHER_SPOTS[i])
			f.pearl_id = fid
	_build_wind_fx()
	_build_weather()
	_build_audio()
	hud = HudScript.new()
	hud.main = self
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.build_title_menu(has_save)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.max_health = 6 + heart_upgrades * 2
	player.health = player.max_health
	player.set_blade(sword_level)
	boat.speed_mult = 1.35 if swift_sail else 1.0
	boat.set_jib(has_jib)
	boat.set_deckhand(has_deckhand)
	apply_sail()
	apply_hat()
	player.show_gun(weapons.current)
	for k in settings:
		set_setting(k, settings[k])
	if pearls >= PEARLS_TOTAL:
		_spawn_storm_isle()


# ---------------------------------------------------------------- input

func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "attack": [KEY_J], "roll": [KEY_SHIFT],
		"interact": [KEY_E], "anchor": [KEY_R], "map": [KEY_M, KEY_TAB], "boomerang": [KEY_Q], "bomb": [KEY_G], "lock": [KEY_C], "warp": [KEY_T], "shield": [KEY_F], "spyglass": [KEY_Z], "grapple": [KEY_X],
		"repair": [KEY_H], "ammo": [KEY_B], "aim": [KEY_V], "weapon_1": [KEY_1], "weapon_2": [KEY_2], "weapon_3": [KEY_3], "weapon_4": [KEY_4], "weapon_next": [],
		"look_left": [], "look_right": [], "look_up": [], "look_down": [],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)
	var mbm := InputEventMouseButton.new()
	mbm.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event("lock", mbm)
	var jls := InputEventJoypadButton.new()
	jls.button_index = JOY_BUTTON_RIGHT_STICK
	InputMap.action_add_event("lock", jls)
	var mbr := InputEventMouseButton.new()
	mbr.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("aim", mbr)
	var buttons := {"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "roll": JOY_BUTTON_B,
		"interact": JOY_BUTTON_Y, "anchor": JOY_BUTTON_RIGHT_SHOULDER, "map": JOY_BUTTON_BACK,
		"boomerang": JOY_BUTTON_LEFT_SHOULDER, "warp": JOY_BUTTON_DPAD_UP, "spyglass": JOY_BUTTON_DPAD_DOWN, "grapple": JOY_BUTTON_DPAD_LEFT, "weapon_next": JOY_BUTTON_DPAD_RIGHT, "shield": JOY_BUTTON_RIGHT_SHOULDER, "repair": JOY_BUTTON_LEFT_STICK}
	for action in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = buttons[action]
		InputMap.action_add_event(action, jb)
	var jammo := InputEventJoypadButton.new()
	jammo.button_index = JOY_BUTTON_DPAD_RIGHT
	InputMap.action_add_event("ammo", jammo)
	var axes := {
		"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
		"aim": [JOY_AXIS_TRIGGER_LEFT, 1.0], "bomb": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	}
	for action in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[action][0]
		jm.axis_value = axes[action][1]
		InputMap.action_add_event(action, jm)


func new_game() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	get_tree().reload_current_scene()


func start_game() -> void:
	if state != "title":
		return
	state = "play"
	hud.hide_title()
	cam_rig.orbit_mode = false
	cam_rig.target = player
	cam_rig.distance = 9.0
	cam_rig.height = 1.6
	cam_rig.yaw = 0.0
	cam_rig.pitch = -0.35
	player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not has_save and get_parent() != get_tree().root:
		hud.show_message("Welcome to the Gale Isles!\nTalk to Captain Brine by the dock (walk up and press E).", 6.0)
	elif not has_save:
		open_dialog("", ["Long ago, three Lodestones kept the breezes of the Gale Isles gentle and kind.",
			"But one stormy night the lodestones were scattered across the sea, and the winds grew wild.",
			"Now a dark squall gathers far to the north... and a young sailor on Home Isle is about to set out."],
			[], func(_c): hud.show_message("Welcome to the Gale Isles!\nTalk to Captain Brine by the dock (walk up and press E).", 6.0))
	else:
		hud.show_message("Welcome back, sailor!", 3.0)


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	var sm := sky_mat
	sm.sky_top_color = Color(0.16, 0.45, 0.92)
	sm.sky_horizon_color = Color(0.7, 0.87, 1.0)
	sm.ground_bottom_color = Color(0.1, 0.35, 0.7)
	sm.ground_horizon_color = Color(0.7, 0.87, 1.0)
	sm.sun_angle_max = 12.0
	sm.sun_curve = 0.05
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.88)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.87, 1.0)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var vig_layer := CanvasLayer.new()
	vig_layer.layer = -1
	add_child(vig_layer)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://shaders/vignette.gdshader")
	vig.material = vm
	vig_layer.add_child(vig)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	_build_stars()


func _build_stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	star_mat = StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	star_mat.disable_fog = true
	star_mat.albedo_color = Color(1, 1, 0.9, 0.0)
	q.material = star_mat
	mm.mesh = q
	mm.instance_count = 450
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for i in mm.instance_count:
		var dir := Vector3(r.randf_range(-1, 1), r.randf_range(0.08, 1.0), r.randf_range(-1, 1)).normalized()
		var sc := r.randf_range(0.5, 1.6)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), dir * 600.0))
	stars = MultiMeshInstance3D.new()
	stars.multimesh = mm
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stars)


func _mix_pal(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a:
		if a[k] is Color:
			out[k] = (a[k] as Color).lerp(b[k], w)
		else:
			out[k] = lerpf(a[k], b[k], w)
	return out


func _update_atmosphere(delta: float) -> void:
	tod = fmod(tod + delta / DAY_LENGTH, 1.0)
	# Keyframes: night until 0.17, dawn 0.24, day 0.31-0.69, dusk 0.76, night from 0.83.
	var pal: Dictionary
	var keys := [[0.0, "night"], [0.17, "night"], [0.24, "dusk"], [0.31, "day"], [0.69, "day"], [0.76, "dusk"], [0.83, "night"], [1.0, "night"]]
	for i in keys.size() - 1:
		if tod >= keys[i][0] and tod <= keys[i + 1][0]:
			var w: float = (tod - keys[i][0]) / maxf(keys[i + 1][0] - keys[i][0], 0.0001)
			pal = _mix_pal(PALETTES[keys[i][1]], PALETTES[keys[i + 1][1]], smoothstep(0.0, 1.0, w))
			break
	night = clampf(inverse_lerp(0.28, 0.36, absf(tod - 0.5)), 0.0, 1.0)
	var bugs_on := night > 0.55 and not in_cave
	for ff in fireflies:
		if ff.emitting != bugs_on:
			ff.emitting = bugs_on
			if bugs_on:
				ff.visible = true
	if window_mat:
		window_mat.albedo_color = Color(0.16, 0.18, 0.22).lerp(Color(1.0, 0.85, 0.45), night)
	if rain > 0.0:
		pal = _mix_pal(pal, PALETTES["storm"], rain * 0.65 * (1.0 - night * 0.7))
	# Storm gloom near Storm Isle while the Squall King lives.
	if storm_clouds.size() > 0 and player:
		var d := Vector2(player.global_position.x - STORM_CENTER.x, player.global_position.z - STORM_CENTER.z).length()
		var storm := clampf(1.0 - (d - 50.0) / 110.0, 0.0, 1.0)
		if storm > 0.0:
			pal = _mix_pal(pal, PALETTES["storm"], storm * (1.0 - night * 0.6))
	if in_cave:
		pal = pal.duplicate()
		pal.amb = Color(0.55, 0.62, 0.85)
		pal.amb_e = 0.42
		pal.energy = 0.0
		pal.hor = Color(0.05, 0.05, 0.08)
	sky_mat.sky_top_color = pal.top
	sky_mat.sky_horizon_color = pal.hor
	sky_mat.ground_horizon_color = pal.hor
	sky_mat.ground_bottom_color = pal.deep
	env.fog_light_color = pal.hor.lerp(pal.top, 0.3)
	env.adjustment_saturation = lerpf(1.12, 0.8, night)
	env.ambient_light_color = pal.amb
	env.ambient_light_energy = pal.amb_e
	sun.light_color = pal.light
	sun.light_energy = pal.energy
	ocean_mat.set_shader_parameter("deep", pal.deep)
	ocean_mat.set_shader_parameter("crest", pal.crest)
	ocean_mat.set_shader_parameter("foam", pal.foam)
	ocean_mat.set_shader_parameter("shallow", pal.shallow)
	ocean_mat.set_shader_parameter("sky", pal.hor)
	ocean_mat.set_shader_parameter("sun_col", pal.light * pal.energy * 1.3)
	cloud_mat.set_shader_parameter("emission_color", Color(pal.hor.r, pal.hor.g, pal.hor.b, 0.3))
	cloud_mat.set_shader_parameter("albedo", Color(1, 1, 1).lerp(Color(0.32, 0.34, 0.45), night * 0.7))
	cloud_mat.set_shader_parameter("shade_tint", Color(0.72, 0.76, 0.95).lerp(pal.hor, 0.25))
	if cloud_top:
		var ct: Color = Color(1, 1, 1).lerp(pal.hor, 0.3).lerp(Color(0.25, 0.28, 0.38), night * 0.6)
		cloud_top.albedo_color = Color(ct.r, ct.g, ct.b, 0.75)
		var cb: Color = ct.lerp(pal.amb, 0.35).darkened(0.08)
		cloud_base.albedo_color = Color(cb.r, cb.g, cb.b, 0.7)
	# Sun by day, moon by night. Keep it a bit above the horizon so shadows stay sane.
	var a := (tod - 0.25) * TAU
	var v := Vector3(cos(a), sin(a), 0.45)
	if v.y < 0.0:
		v = -v
	v.y = maxf(v.y, 0.3)
	v = v.normalized()
	sun.look_at_from_position(Vector3.ZERO, -v, Vector3.UP if absf(v.y) < 0.99 else Vector3.FORWARD)
	ocean_mat.set_shader_parameter("sun_dir", v)
	star_mat.albedo_color.a = night
	stars.global_position = cam_rig.global_position if cam_rig else Vector3.ZERO
	lighthouse_light.light_energy = night * 0.9
	beam_mat.albedo_color.a = night * 0.1
	lighthouse_beam.visible = night > 0.02
	if nyx:
		var nyx_on := night > 0.5
		if nyx_on != nyx.visible:
			nyx.visible = nyx_on
			nyx_skiff.visible = nyx_on
	lighthouse_beam.rotation.y += delta * 0.8


func _build_ocean() -> void:
	ocean_mat = ShaderMaterial.new()
	ocean_mat.shader = OCEAN_SHADER
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 160
	pm.subdivide_depth = 160
	ocean = MeshInstance3D.new()
	ocean.mesh = pm
	ocean.material_override = ocean_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	var far_pm := PlaneMesh.new()
	far_pm.size = Vector2(6000, 6000)
	far_pm.subdivide_width = 6
	far_pm.subdivide_depth = 6
	var far_sea := MeshInstance3D.new()
	far_sea.mesh = far_pm
	far_sea.material_override = ocean_mat
	far_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far_sea.position.y = -1.2
	ocean.add_child(far_sea)
	ring_mat = ShaderMaterial.new()
	ring_mat.shader = RING_SHADER
	ring_mat.set_shader_parameter("inner", 0.6)


func _send_isles_to_ocean() -> void:
	var arr: Array = []
	for isl in islands:
		if arr.size() >= 40:
			break
		arr.append(Vector4(isl.pos.x, isl.pos.z, isl.r * 1.06, 0.0))
	while arr.size() < 40:
		arr.append(Vector4(0, 0, -1000, 0))
	ocean_mat.set_shader_parameter("isles", arr)
	ocean_mat.set_shader_parameter("isle_count", mini(islands.size(), 40))


func wave_height(x: float, z: float) -> float:
	# Must match shaders/wave.gdshaderinc.
	var t := time
	var base := sin(x * 0.09 + t * 0.7) * 0.3 + sin(z * 0.12 + t * 0.55) * 0.24 + sin((x + z) * 0.07 + t * 0.9) * 0.16 + sin((x - z) * 0.21 + t * 1.6) * 0.07
	if squall_vec.w <= 0.0:
		return base
	var f := squall_at(Vector3(x, 0, z))
	return base * (1.0 + f * 1.3) + f * sin(x * 0.045 + z * 0.03 + t * 1.05) * 0.7


func squall_at(p: Vector3) -> float:
	var d := Vector2(p.x - squall_vec.x, p.z - squall_vec.y).length()
	return squall_vec.w * (1.0 - smoothstep(squall_vec.z * 0.4, squall_vec.z, d))


func _firefly_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.0))
	c.add_point(Vector2(0.2, 1.0))
	c.add_point(Vector2(0.5, 0.4))
	c.add_point(Vector2(0.75, 1.0))
	c.add_point(Vector2(1.0, 0.0))
	return c


func _island(center: Vector3, r: float, hill := false, island_name := "") -> StaticBody3D:
	islands.append({"pos": center, "r": r, "name": island_name})
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	# Collision keeps the simple tiers; what you see is a ragged shore and an earthy bank.
	var iseed := rng.randf() * 100.0
	_terrain_shape(body, Toon.cyl(r, r * 1.45, 5.0, 28), Vector3(0, 0.7 - 2.5, 0))
	_terrain_shape(body, Toon.cyl(r * 0.72, r * 0.86, 1.2, 28), Vector3(0, 1.25, 0))
	_terrain_look(body, Landform.bank(r, r * 1.45, 5.0, 44, minf(r * 0.06, 1.1), iseed), SAND, Vector3(0, 0.7 - 2.5, 0))
	_terrain_look(body, Landform.bank(r * 0.73, r * 0.92, 1.2, 40, 0.32, iseed + 5.0), EARTH, Vector3(0, 1.24, 0), GRASS, center.y + 1.42)
	# Rocks breaking up the bank.
	for i in int(r * 0.7):
		var ba := rng.randf() * TAU
		var bs := rng.randf_range(0.5, 1.0)
		var bk := MeshInstance3D.new()
		bk.mesh = Landform.rock_mesh(rng.randf() * 50.0)
		bk.scale = Vector3(bs, bs * rng.randf_range(0.8, 1.1), bs)
		bk.material_override = Toon.mat(ROCK.lerp(EARTH, rng.randf() * 0.5).darkened(rng.randf_range(0.0, 0.15)), false)
		bk.position = Vector3(cos(ba), 0, sin(ba)) * r * rng.randf_range(0.8, 0.88) + Vector3(0, rng.randf_range(0.7, 1.1), 0)
		bk.rotation.y = rng.randf() * TAU
		body.add_child(bk)
	_terrain_look(body, Landform.bank(r * 0.715, r * 0.735, 0.1, 40, 0.3, iseed + 5.0), GRASS, Vector3(0, 1.82, 0))
	if hill:
		_terrain_shape(body, Toon.cyl(r * 0.33, r * 0.5, 2.0, 24), Vector3(0, 2.8, 0))
		_terrain_look(body, Landform.bank(r * 0.34, r * 0.52, 2.0, 30, 0.22, iseed + 9.0), ROCK.lerp(EARTH, 0.5), Vector3(0, 2.79, 0), GRASS_DARK, center.y + 3.15)
		_terrain_look(body, Landform.bank(r * 0.325, r * 0.345, 0.1, 30, 0.2, iseed + 9.0), GRASS_DARK, Vector3(0, 3.77, 0))
	# Boulders along the waterline.
	for i in int(r * 0.9):
		var ra := rng.randf() * TAU
		if center == Vector3.ZERO and absf(wrapf(ra, -PI, PI)) < 0.4:
			continue
		var rd := r * rng.randf_range(0.97, 1.2)
		var ry := 0.7 - (rd - r) / (r * 0.45) * 5.0
		var rs := rng.randf_range(0.45, 1.3)
		var rock := MeshInstance3D.new()
		rock.mesh = Landform.rock_mesh(rng.randf() * 50.0)
		rock.scale = Vector3(rs, rs * rng.randf_range(0.85, 1.15), rs)
		rock.material_override = Toon.mat(ROCK.darkened(rng.randf_range(0.0, 0.2)), false)
		rock.position = Vector3(cos(ra) * rd, ry - rs * 0.1, sin(ra) * rd)
		rock.rotation.y = rng.randf() * TAU
		body.add_child(rock)
	# Invisible wall that only the boat bumps into, so it can't beach itself.
	var barrier := StaticBody3D.new()
	barrier.collision_layer = 2
	barrier.collision_mask = 0
	body.add_child(barrier)
	var bcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 1.16
	cyl.height = 6.0
	bcs.shape = cyl
	barrier.add_child(bcs)
	# Animated surf rings around the beach.
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 3.4, r * 3.4)
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	ring.mesh = pm
	var rm: ShaderMaterial = ring_mat.duplicate()
	rm.set_shader_parameter("shore_seed", iseed)
	rm.set_shader_parameter("shore_jit", minf(r * 0.06, 1.1) / (r * 1.7))
	ring.material_override = rm
	island_rings.append(rm)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(ring)
	if r >= 8.0:
		var ff := CPUParticles3D.new()
		ff.amount = int(r * 1.6)
		ff.lifetime = 5.0
		ff.preprocess = 5.0
		var fm := SphereMesh.new()
		fm.radius = 0.085
		fm.height = 0.17
		fm.radial_segments = 6
		fm.rings = 3
		fm.material = Toon.unshaded(Color(0.85, 1.0, 0.45))
		ff.mesh = fm
		ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ff.emission_box_extents = Vector3(r * 0.55, 1.0, r * 0.55)
		ff.position = Vector3(0, 3.0, 0)
		ff.gravity = Vector3.ZERO
		ff.direction = Vector3.UP
		ff.spread = 180.0
		ff.initial_velocity_min = 0.1
		ff.initial_velocity_max = 0.45
		ff.scale_amount_curve = _firefly_curve()
		ff.emitting = false
		ff.visible = false
		body.add_child(ff)
		fireflies.append(ff)
	# Grass tufts and flowers.
	for i in int(r * 2.5):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r * 0.68
		var p := Vector3(cos(a) * d, 1.85, sin(a) * d)
		if hill and d < r * 0.5:
			continue
		if rng.randf() < 0.25:
			# Heather and sea-thrift clumps.
			var fc: Color = [Color(0.66, 0.42, 0.82), Color(0.95, 0.5, 0.6), Color(0.97, 0.95, 0.88), Color(0.98, 0.72, 0.28)][rng.randi() % 4]
			var fturn := rng.randf() * 360.0
			for bit in [["flower_leaves", Color(0.3, 0.5, 0.24)], ["flower_petals", fc], ["flower_hearts", Color(0.98, 0.78, 0.3)]]:
				var fm := Toon.add(body, Toon.model(bit[0]), bit[1], p - Vector3(0, 0.02, 0), Vector3(0, fturn, 0), Vector3.ONE * 1.25, false)
				fm.material_override = Toon.mat_double_sway(bit[1], 0.12, 0.0)
				fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fm.visibility_range_end = 80.0
				fm.add_to_group("flowers")
		else:
			var tuft := TuftScript.new()
			tuft.main = self
			tuft.position = body.to_global(p) if body.is_inside_tree() else center + p
			tuft.rotation.y = rng.randf() * TAU
			add_child(tuft)
	return body


func _terrain_shape(body: StaticBody3D, mesh: Mesh, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_convex_shape()
	cs.position = pos
	body.add_child(cs)


func _terrain_look(body: StaticBody3D, mesh: Mesh, color: Color, pos: Vector3, grass := Color(0, 0, 0, 0), line_y := 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Toon.mat(color, false) if grass.a == 0.0 else Toon.mat_bank(color, grass, line_y)
	mi.position = pos
	body.add_child(mi)


func _terrain(body: StaticBody3D, mesh: Mesh, color: Color, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mesh is CylinderMesh and mesh.height > 0.3:
		# Same collision, but the visible stone is faceted and uneven.
		var cm: CylinderMesh = mesh
		var lseed := rng.randf() * 60.0
		if cm.height > 2.0 and cm.top_radius > 0.4:
			mi.mesh = Landform.strata(cm.top_radius, cm.bottom_radius, cm.height, 32, lseed)
		elif color == GRASS_DARK or color == GRASS:
			mi.mesh = Landform.turf(maxf(cm.top_radius, cm.bottom_radius), cm.height, lseed)
		else:
			var jit := maxf(cm.top_radius, cm.bottom_radius) * 0.07
			mi.mesh = Landform.bank(cm.top_radius, cm.bottom_radius, cm.height, clampi(cm.radial_segments, 7, 24), jit, lseed)
	mi.material_override = Toon.mat(color, false)
	mi.position = pos
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_convex_shape()
	cs.position = pos
	body.add_child(cs)


func _collider(body: StaticBody3D, pos: Vector3, shape: Shape3D, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	cs.rotation_degrees = rot
	body.add_child(cs)


func _cyl_shape(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c


func _box_shape(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b


func _palm(body: StaticBody3D, pos: Vector3, h := 5.5) -> void:
	# Windswept pines and gnarled broadleaf trees (the name stays for the callers).
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	body.add_child(root)
	var pine := rng.randf() < 0.6
	var segs := 4
	var seg_len := h / segs
	var lean := rng.randf_range(0.03, 0.09)
	var node: Node3D = root
	var bark := TRUNK.darkened(0.15) if pine else Color(0.52, 0.43, 0.35)
	if not pine:
		var trunk := Toon.add(root, Toon.model("trunk_a" if rng.randf() < 0.5 else "trunk_b"), bark, Vector3.ZERO, Vector3(0, rng.randf() * 360.0, 0), Vector3.ONE * h / 5.5)
		trunk.material_override = Toon.mat_surface(bark, 4)
		segs = 0
		var top_l := Node3D.new()
		top_l.position.y = h
		root.add_child(top_l)
		node = top_l
	for i in segs:
		var s := Node3D.new()
		s.position = Vector3(0, seg_len if i > 0 else 0.0, 0)
		s.rotation.x = lean
		s.rotation.z = rng.randf_range(-0.06, 0.06) if not pine else 0.0
		node.add_child(s)
		Toon.add(s, Toon.cyl(0.17 - i * 0.03, 0.24 - i * 0.03, seg_len * 1.08, 7), bark, Vector3(0, seg_len * 0.5, 0))
		node = s
	var top := Node3D.new()
	top.position.y = seg_len if pine else 0.0
	node.add_child(top)
	if pine:
		var needle := Color(0.18, 0.34, 0.24).lerp(Color(0.24, 0.38, 0.22), rng.randf())
		for k in 5:
			var tr := (2.1 - k * 0.38) * h / 5.5
			var tier := Toon.add(top, Toon.model("pine_tier"), needle.lightened(k * 0.03), Vector3(0, -h * 0.62 + k * h * 0.2, 0), Vector3(0, k * 20, 0), Vector3(tr, 1.5 * h / 5.5, tr))
			tier.material_override = Toon.mat_sway(needle.lightened(k * 0.03), 0.02 + k * 0.006, -4.0)
	else:
		var leaf := LEAF.lerp(Color(0.5, 0.55, 0.25), rng.randf() * 0.6)
		for k in 6:
			var ka := k * TAU / 5.0 + rng.randf()
			var off := Vector3(cos(ka) * 1.1, rng.randf_range(-0.3, 0.6), sin(ka) * 1.1) if k > 0 else Vector3(0, 0.7, 0)
			var blob := MeshInstance3D.new()
			blob.mesh = Toon.model("canopy_a" if rng.randf() < 0.5 else "canopy_b")
			blob.scale = Vector3.ONE * rng.randf_range(0.9, 1.3) * h / 5.5
			blob.material_override = Toon.mat_sway(leaf.darkened(snappedf(rng.randf_range(0.0, 0.15), 0.05)), 0.02, -4.0)
			blob.position = off * h / 5.5
			blob.rotation.y = rng.randf() * TAU
			top.add_child(blob)
	_collider(body, pos + Vector3(0, h * 0.5, 0), _cyl_shape(0.3, h))
	# Camera-only blocker so the camera doesn't end up inside the leaves.
	var cam_block := StaticBody3D.new()
	cam_block.collision_layer = 32
	cam_block.collision_mask = 0
	top.add_child(cam_block)
	var sph := SphereShape3D.new()
	sph.radius = 2.2
	var cs := CollisionShape3D.new()
	cs.shape = sph
	cam_block.add_child(cs)


var windmill_blades: Array[Node3D] = []


func _windmill(body: StaticBody3D, pos: Vector3) -> void:
	# Dressed-stone tower, shingled cap, lattice arms with canvas sails.
	Toon.part(body, "wm_core", Color(0.42, 0.4, 0.38), pos)
	Toon.part(body, "wm_stone", Color(0.88, 0.83, 0.72), pos)
	Toon.part(body, "wm_cap_a", Color(0.7, 0.32, 0.2), pos)
	Toon.part(body, "wm_cap_b", Color(0.78, 0.4, 0.25), pos)
	Toon.part(body, "wm_trim", Color(0.36, 0.25, 0.17), pos, 4)
	for piece in [["arch_door", Color(0.16, 0.42, 0.47)], ["arch_straps", Color(0.2, 0.2, 0.22)], ["arch_frame", Color(0.5, 0.48, 0.45)]]:
		Toon.add(body, Toon.model(piece[0]), piece[1], pos + Vector3(0, 0.0, -1.78), Vector3(-3.8, 180, 0), Vector3(0.95, 1.05, 1.0))
	for w in [[Vector3(0, 3.1, -1.51), 180.0], [Vector3(1.47, 3.6, 0), 90.0], [Vector3(-1.47, 2.4, 0), -90.0]]:
		Toon.add(body, Toon.model("arch_pane"), Color(0.14, 0.15, 0.2), pos + w[0], Vector3(0, w[1], 0), Vector3(0.42, 0.42, 1.0), false).material_override = window_mat
		Toon.add(body, Toon.model("arch_frame"), Color(0.5, 0.48, 0.45), pos + w[0], Vector3(0, w[1], 0), Vector3(0.42, 0.42, 1.0), false)
	_collider(body, pos + Vector3(0, 3.0, 0), _cyl_shape(1.5, 6.0))
	var hub := Node3D.new()
	hub.position = pos + Vector3(0, 5.6, -1.75)
	body.add_child(hub)
	Toon.part(hub, "wm_hub", Color(0.86, 0.66, 0.3))
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = i * PI / 2.0
		hub.add_child(arm)
		Toon.part(arm, "wm_arm", Color(0.42, 0.29, 0.19), Vector3.ZERO, 4)
		var sail := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.88, 2.9)
		sail.mesh = sq
		sail.material_override = Toon.mat_cloth(Color(0.95, 0.9, 0.78), Color(0.8, 0.28, 0.2), Color(0, 0, 0, 0), 2.0, -1, Color(0, 0, 0), true)
		sail.position = Vector3(0.53, 2.24, 0.06)
		arm.add_child(sail)
	windmill_blades.append(hub)


func _rock(body: StaticBody3D, pos: Vector3, s: float) -> void:
	var rk := Toon.add(body, Landform.rock_mesh(rng.randf() * 50.0), ROCK, pos, Vector3(rng.randf_range(-20, 20), rng.randf() * 360, 0), Vector3(s, s * 0.85, s * rng.randf_range(0.8, 1.2)))
	rk.material_override = Toon.mat(ROCK.darkened(rng.randf_range(0.0, 0.12)), false)
	var sh := SphereShape3D.new()
	sh.radius = s * 0.8
	_collider(body, pos, sh)


func _tent(body: Node3D, kind: String, pos: Vector3, yaw: float, base: Color, stripe: Color) -> void:
	# kind "tent" is the ridge tent, "bell" the round pavilion. Both open toward their +z.
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	body.add_child(n)
	for piece in [["_a", base], ["_b", stripe], ["_v", stripe]]:
		if kind == "tent" and piece[0] == "_v":
			continue
		var mi := Toon.part(n, kind + piece[0], piece[1])
		mi.material_override = Toon.mat_double(piece[1])
	var dark := Toon.part(n, kind + "_dark", Color(0.12, 0.09, 0.1), Vector3.ZERO, -1, false)
	var dm := Toon.unshaded(Color(0.13, 0.1, 0.11))
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.material_override = dm
	if kind == "tent":
		Toon.part(n, "tent_poles", Color(0.45, 0.31, 0.2), Vector3.ZERO, 4)
		Toon.part(n, "tent_ropes", Color(0.82, 0.72, 0.5), Vector3.ZERO, -1, false)
	else:
		Toon.part(n, "bell_pole", Color(0.86, 0.66, 0.3))
		Toon.flag(n, Vector2(1.0, 0.45), stripe, Vector3(0, 3.95, 0), 0.0, Color(0, 0, 0, 0), -1, Color(0, 0, 0), 0.7)


func _sign(body: StaticBody3D, pos: Vector3, text: String) -> void:
	var tilt := Vector3(0, rng.randf_range(-12, 12), rng.randf_range(-3, 3))
	Toon.add(body, Toon.model("sign_post"), WOOD.darkened(0.1), pos, tilt).material_override = Toon.mat_surface(WOOD.darkened(0.1), 4)
	for face in [0.0, 180.0]:
		var fr := tilt + Vector3(0, face, 0)
		Toon.add(body, Toon.model("sign_board"), Color(0.6, 0.45, 0.3), pos, fr).material_override = Toon.mat_surface(Color(0.6, 0.45, 0.3), 4)
		Toon.add(body, Toon.model("sign_nails"), Color(0.25, 0.25, 0.28), pos, fr, Vector3.ONE, false)
		var face_node := Node3D.new()
		face_node.position = pos
		face_node.rotation_degrees = fr
		body.add_child(face_node)
		for i in 3:
			Toon.add(face_node, Toon.box(Vector3(0.95 - i * 0.22, 0.05, 0.02)), Color(0.3, 0.19, 0.1), Vector3(-0.05 + i * 0.02, 1.76 - i * 0.28, 0.16), Vector3.ZERO, Vector3.ONE, false)
	_collider(body, pos + Vector3(0, 0.7, 0), _box_shape(Vector3(0.3, 1.4, 0.3)))
	add_interactable(body.to_global(pos), 2.6, "E  Read", func(): open_dialog("Signpost", [text]))


func _pedestal(body: StaticBody3D, pos: Vector3, pearl_id: String) -> void:
	Toon.add(body, Toon.cyl(0.7, 0.95, 0.9, 6), Color(0.28, 0.29, 0.31), pos + Vector3(0, 0.45, 0))
	Toon.add(body, Toon.cyl(0.85, 0.85, 0.15, 6), Color(0.2, 0.2, 0.22), pos + Vector3(0, 0.95, 0))
	var rune := Toon.add(body, Toon.cyl(0.72, 0.8, 0.06, 6), Color(0.45, 1.0, 0.85), pos + Vector3(0, 0.6, 0), Vector3.ZERO, Vector3.ONE, false)
	rune.material_override = Toon.unshaded(Color(0.45, 1.0, 0.85))
	_collider(body, pos + Vector3(0, 0.5, 0), _cyl_shape(0.85, 1.0))
	if not collected_pearls.has(pearl_id):
		var p := spawn_pickup("pearl", 1, body.to_global(pos + Vector3(0, 1.3, 0)))
		p.pearl_id = pearl_id


func _pillar(body: StaticBody3D, pos: Vector3, h: float, broken := false) -> void:
	var stone := Color(0.55, 0.56, 0.52).darkened(rng.randf_range(0.0, 0.1))
	var rot := Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)) if broken else Vector3.ZERO
	Toon.add(body, Toon.model("column_base"), stone, pos, Vector3(0, rng.randf() * 90.0, 0), Vector3(1.0, 1.0, 1.0))
	if broken:
		Toon.add(body, Toon.model("column_broken"), stone, pos + Vector3(0, 0.34, 0), rot + Vector3(0, rng.randf() * 360.0, 0), Vector3(1.0, h * 0.95, 1.0))
	else:
		Toon.add(body, Toon.model("column_shaft"), stone, pos + Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(1.0, h - 0.56, 1.0))
		Toon.add(body, Toon.model("column_cap"), stone, pos + Vector3(0, h - 0.24, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
	Toon.add(body, Toon.cyl(0.62, 0.7, minf(h * 0.22, 1.2), 12), Color(0.42, 0.55, 0.3), pos + Vector3(0, 0.34 + minf(h * 0.11, 0.6), 0), rot, Vector3(1.0, 1.0, 1.0), false).material_override = Toon.mat_sway(Color(0.42, 0.55, 0.3), 0.0, 0.0)
	_collider(body, pos + Vector3(0, h * 0.5, 0), _cyl_shape(0.6, h))


func _scatter_glass(center: Vector3, r: float, count: int, y := 2.3) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 1.0) * r
		var v := 1 if rng.randf() < 0.75 else 5
		spawn_pickup("glass", v, center + Vector3(cos(a) * d, y, sin(a) * d))


func _gloops(center: Vector3, r: float, count: int, color: Color, size := 1.0) -> void:
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(0.3, 0.55) * r
		spawn_enemy(center + Vector3(cos(a) * d, 3.0, sin(a) * d), center, r * 0.68, color, size)


func _build_islands() -> void:
	# --- Home Isle: lighthouse, hut, dock and the boat.
	var home := _island(Vector3.ZERO, 16.0, false, "Home Isle")
	var lh := Vector3(-6, 1.85, -6)
	window_mat = StandardMaterial3D.new()
	window_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	window_mat.albedo_color = Color(0.16, 0.18, 0.22)
	# A dressed-stone tower with red bands, an iron gallery and a glazed lantern room.
	var lh_iron := Color(0.2, 0.22, 0.26)
	var lh_red := Color(0.74, 0.2, 0.16)
	Toon.part(home, "lh_core", Color(0.42, 0.4, 0.38), lh)
	Toon.part(home, "lh_stone", Color(0.9, 0.86, 0.76), lh)
	Toon.part(home, "lh_red", lh_red, lh)
	Toon.part(home, "lh_plinth", Color(0.5, 0.49, 0.47), lh, 3)
	var lh_door := Node3D.new()
	lh_door.position = lh + Vector3(0, 0.42, 1.66)
	lh_door.rotation_degrees.x = -3.8
	home.add_child(lh_door)
	Toon.add(lh_door, Toon.model("arch_door"), Color(0.4, 0.26, 0.16), Vector3.ZERO, Vector3.ZERO, Vector3(0.72, 0.8, 1.0))
	Toon.add(lh_door, Toon.model("arch_straps"), lh_iron, Vector3.ZERO, Vector3.ZERO, Vector3(0.72, 0.8, 1.0))
	Toon.add(lh_door, Toon.model("arch_frame"), lh_red, Vector3(0, 0, 0.02), Vector3.ZERO, Vector3(0.72, 0.8, 1.0))
	for wy in [3.2, 5.4]:
		var lw := Node3D.new()
		lw.position = lh + Vector3(0, wy, 1.62 - wy * 0.068 + 0.04)
		lw.rotation_degrees.x = -3.8
		home.add_child(lw)
		var pane := Toon.add(lw, Toon.model("arch_pane"), Color(0.14, 0.15, 0.2), Vector3.ZERO, Vector3.ZERO, Vector3(0.36, 0.42, 1.0), false)
		pane.material_override = window_mat
		Toon.add(lw, Toon.model("arch_bars"), lh_iron, Vector3(0, 0, 0.005), Vector3.ZERO, Vector3(0.36, 0.42, 1.0), false)
		Toon.add(lw, Toon.model("arch_frame"), Color(0.62, 0.6, 0.56), Vector3(0, 0, 0.01), Vector3.ZERO, Vector3(0.36, 0.42, 1.0), false)
	Toon.part(home, "lh_frame", lh_iron, lh)
	var glass := Toon.part(home, "lh_glass", Color(0.8, 0.9, 0.95), lh, -1, false)
	glass.material_override = Toon.soft(Color(0.85, 0.95, 1.0, 0.28))
	glass.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	glass.material_override.albedo_texture = null
	glass.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	Toon.part(home, "lh_cap", lh_red, lh)
	Toon.part(home, "lh_ball", Color(0.86, 0.66, 0.3), lh)
	var lamp := Toon.add(home, Toon.sphere(0.42), Color(1, 0.95, 0.6), lh + Vector3(0, 8.4, 0))
	lamp.material_override = Toon.mat(Color(1, 0.95, 0.6), true, 0.04, Color(1, 0.85, 0.4, 0.8))
	lighthouse_light = OmniLight3D.new()
	lighthouse_light.position = lh + Vector3(0, 8.3, 0)
	lighthouse_light.omni_range = 16.0
	lighthouse_light.light_color = Color(1.0, 0.85, 0.5)
	home.add_child(lighthouse_light)
	lighthouse_beam = Node3D.new()
	lighthouse_beam.position = lh + Vector3(0, 8.3, 0)
	home.add_child(lighthouse_beam)
	beam_mat = Toon.unshaded(Color(1.0, 0.92, 0.6, 0.0), true)
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.disable_fog = true
	for side in [-1.0, 1.0]:
		var bm := MeshInstance3D.new()
		bm.mesh = Toon.cyl(1.6, 0.25, 36.0, 12)
		bm.material_override = beam_mat
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bm.rotation_degrees = Vector3(0, 0, 90 * side)
		bm.position = Vector3(-18.0 * side, 0, 0)
		lighthouse_beam.add_child(bm)
	_collider(home, lh + Vector3(0, 4.5, 0), _cyl_shape(1.55, 9.0))
	_lighthouse_balcony(home, lh)
	var hut := Vector3(6, 1.85, -6)
	var hut_frame := Node3D.new()
	hut_frame.position = hut
	hut_frame.rotation_degrees.y = -20.0
	home.add_child(hut_frame)
	# A log cottage on a stone footing: slate roof, board gables, stone chimney.
	var cot_trim := Color(0.93, 0.86, 0.68)
	var cot_paint := Color(0.16, 0.42, 0.47)
	Toon.add(hut_frame, Toon.box(Vector3(5.5, 0.55, 4.4)), Color(0.55, 0.53, 0.5), Vector3(0, 0.26, 0)).material_override = Toon.mat_surface(Color(0.55, 0.53, 0.5), 3)
	Toon.add(hut_frame, Toon.box(Vector3(4.8, 2.9, 3.8)), Color(0.2, 0.14, 0.1), Vector3(0, 1.95, 0))
	Toon.part(hut_frame, "cot_logs", Color(0.5, 0.34, 0.22), Vector3.ZERO, 4)
	Toon.part(hut_frame, "cot_logends", Color(0.78, 0.6, 0.4))
	Toon.part(hut_frame, "cot_gable", Color(0.58, 0.42, 0.28), Vector3.ZERO, 4)
	Toon.part(hut_frame, "cot_roofdeck", Color(0.16, 0.14, 0.14))
	Toon.part(hut_frame, "cot_slate_a", Color(0.26, 0.36, 0.48))
	Toon.part(hut_frame, "cot_slate_b", Color(0.32, 0.43, 0.55))
	Toon.part(hut_frame, "cot_trim", cot_trim)
	Toon.part(hut_frame, "cot_chimney", Color(0.6, 0.57, 0.53), Vector3.ZERO, 3)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(-1.6, 6.35, -0.9)
	smoke.amount = 14
	smoke.lifetime = 3.5
	smoke.direction = Vector3(0.3, 1, 0)
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.4, 0.3, 0)
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.6
	var sq := QuadMesh.new()
	sq.size = Vector2(0.8, 0.8)
	sq.material = Toon.soft(Color(0.8, 0.8, 0.8, 0.35))
	smoke.mesh = sq
	hut_frame.add_child(smoke)
	Toon.add(hut_frame, Toon.model("arch_door"), cot_paint, Vector3(0.0, 0.52, 2.14), Vector3.ZERO, Vector3(1.05, 1.12, 1.0))
	Toon.add(hut_frame, Toon.model("arch_straps"), Color(0.2, 0.2, 0.22), Vector3(0.0, 0.52, 2.14), Vector3.ZERO, Vector3(1.05, 1.12, 1.0))
	Toon.add(hut_frame, Toon.model("arch_frame"), cot_trim, Vector3(0.0, 0.52, 2.16), Vector3.ZERO, Vector3(1.05, 1.12, 1.0))
	Toon.add(hut_frame, Toon.box(Vector3(1.8, 0.14, 0.9)), Color(0.55, 0.53, 0.5), Vector3(0.0, 0.5, 2.55)).material_override = Toon.mat_surface(Color(0.55, 0.53, 0.5), 3)
	# Fishing net drying on a pole by the wall.
	Toon.add(hut_frame, Toon.model("fish_net"), Color(0.86, 0.78, 0.58), Vector3(2.68, 1.75, 0.3), Vector3(0, 90, 0), Vector3(1.35, 1.1, 1.0), false)
	for fz in 5:
		var fu := fz / 4.0
		Toon.add(hut_frame, Toon.sphere(0.1, 10, 5), [Color(0.9, 0.42, 0.24), Color(0.35, 0.7, 0.72)][fz % 2], Vector3(2.78, 2.5 - 0.22 * sin(PI * fu), 1.45 - fu * 2.3), Vector3.ZERO, Vector3.ONE, false)
	var flower_cols := [Color(0.95, 0.4, 0.45), Color(1.0, 0.85, 0.35), Color(0.95, 0.95, 0.9), Color(0.7, 0.5, 0.95)]
	for wx in [-1.5, 1.6]:
		var wmi := MeshInstance3D.new()
		wmi.mesh = Toon.box(Vector3(0.9, 0.8, 0.06))
		wmi.material_override = window_mat
		wmi.position = Vector3(wx, 1.85, 2.12)
		hut_frame.add_child(wmi)
		Toon.add(hut_frame, Toon.model("cot_winframe"), cot_trim, Vector3(wx, 1.85, 2.15))
		for s in [-1.0, 1.0]:
			Toon.add(hut_frame, Toon.model("cot_shutter"), cot_paint, Vector3(wx + s * 0.78, 1.43, 2.17), Vector3(0, s * 12.0, 0))
		Toon.add(hut_frame, Toon.model("cot_flowerbox"), Color(0.55, 0.38, 0.24), Vector3(wx, 1.1, 2.3))
		for f in 6:
			var fp := Vector3(wx - 0.42 + f * 0.17, 1.42 + rng.randf_range(0.0, 0.08), 2.3 + rng.randf_range(-0.06, 0.06))
			Toon.add(hut_frame, Toon.sphere(0.1, 8, 4), Color(0.3, 0.55, 0.26), fp - Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1.2, 0.8, 1.2), false)
			Toon.add(hut_frame, Toon.sphere(0.065, 8, 4), flower_cols[(f + int(wx)) % 4], fp + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
	_collider(home, hut + Vector3(0, 1.5, 0), _box_shape(Vector3(5, 3, 4)), Vector3(0, -20, 0))
	# Dock out to the east with the boat moored at the end.
	Toon.part(home, "dock_planks", WOOD, Vector3.ZERO, 4)
	Toon.part(home, "dock_beams", WOOD.darkened(0.3), Vector3.ZERO, 4)
	Toon.part(home, "dock_posts", Color(0.42, 0.3, 0.2), Vector3.ZERO, 4)
	Toon.part(home, "dock_rope", Color(0.82, 0.72, 0.5), Vector3.ZERO, -1, false)
	Toon.part(home, "dock_ladder", WOOD.darkened(0.15), Vector3.ZERO, 4)
	_collider(home, Vector3(21.2, 0.6, 0), _box_shape(Vector3(13.3, 0.3, 2.3)))
	_sign(home, Vector3(11, 1.85, 2.5),
		"\"Gale Isles Harbour\"\nBoard with E. W raises the sail a notch, S lowers it, A/D turn the wheel, R drops anchor.\nWind on the beam is fastest. Dead into the wind, you barely crawl.\nOr stand on the dock and press E to fish. Pell pays for a full fish log!")
	_sign(home, Vector3(-2, 1.85, 9),
		"\"Lodestones\"\nOne lies to the east, one to the west, one far to the south.\nBogtoads guard them. Use your sword: click three times for a spin slash!")
	for p in [Vector3(13, 0.7, -6), Vector3(-12, 0.7, 7), Vector3(-13.5, 0.7, -3), Vector3(4, 0.7, 13.5), Vector3(-4, 0.7, -13.5), Vector3(12.5, 0.7, 7.5)]:
		_palm(home, p, rng.randf_range(4.5, 6.5))
	_barrels(home, [Vector3(3.2, 1.85, -2.8), Vector3(2.4, 1.85, -3.6), Vector3(9.5, 1.85, -9.5), Vector3(-9, 1.85, -1)])
	_npc("captain", Vector3(12.5, 1.85, -2.2), "Captain Brine", _talk_captain)
	_npc("shopkeeper", Vector3(8.2, 1.85, -2.2), "Pell the Trader", _talk_shop)
	_build_hammock(home, Vector3(8.5, 1.85, 6.5))
	_build_nyx(home)
	_build_bounty_board(home, Vector3(-10.5, 1.85, -7.5))
	_wanted_board(home, Vector3(-7.4, 1.85, -8.4))
	_trade_board(home, Vector3(7.0, 1.85, 2.6), "Home Isle")
	fishing = FishingScript.new()
	fishing.main = self
	add_child(fishing)
	add_interactable(Vector3(23.5, 1.0, -0.6), 1.8, "E  Fish off the dock", fishing.start, func(): return not player.in_boat)
	_sign(home, Vector3(-10.5, 1.85, -9),
		"\"Gull Rock\"\nFar to the SOUTH-WEST stands Gull Rock, where the old windsmith hid his Gale Boomerang.")
	var dummy := DummyScript.new()
	dummy.main = self
	dummy.position = Vector3(-5, 1.85, 5)
	add_child(dummy)
	_rock(home, Vector3(-9, 1.85, 3), 1.0)
	_rock(home, Vector3(9, 1.85, -1), 0.7)
	_scatter_glass(Vector3.ZERO, 9.0, 6)

	# --- Breezy Isle (east): hill with a pearl on top.
	var east_c := Vector3(105, 0, -50)
	var east := _island(east_c, 15.0, true, "Breezy Isle")
	# The pearl sits atop a tall spire. Ride the updraft to reach it.
	var spire := Vector3(-2, 3.8, 2)
	_terrain(east, Toon.cyl(1.9, 2.4, 9.0, 10), ROCK, spire + Vector3(0, 4.5, 0))
	_terrain(east, Toon.cyl(2.7, 2.2, 0.6, 12), GRASS_DARK, spire + Vector3(0, 9.2, 0))
	_pedestal(east, spire + Vector3(0, 9.5, 0), "east")
	var vent := UpdraftScript.new()
	vent.main = self
	vent.height = 15.0
	vent.position = east_c + Vector3(1.3, 3.8, -0.7)
	add_child(vent)
	_windmill(east, Vector3(-9, 1.85, -4))
	_npc("wren", east_c + Vector3(-6.5, 1.85, 5.5), "Old Wren", _talk_wren)
	_sign(east, Vector3(4.5, 1.85, 9), "\"Breezy Spire\"\nThe lodestone rests high above. Step into the rising wind on the hilltop and let it carry you up!")
	_barrels(east, [Vector3(4, 1.85, 8), Vector3(5.2, 1.85, 7.4)])
	for a in 6:
		var ang := a * TAU / 6.0 + 0.3
		_palm(east, Vector3(cos(ang) * 12.5, 0.7, sin(ang) * 12.5), rng.randf_range(4.5, 6.0))
	_gloops(east_c, 15.0, 4, Color(0.62, 0.35, 0.9))
	spawn_crab(east_c + Vector3(8, 3, -4), east_c, 15.0 * 0.68)
	spawn_divebird(east_c, 15.0 * 0.68)
	_scatter_glass(east_c, 10.0, 5)

	# --- Stone Isle (west): ring of boulders.
	var west_c := Vector3(-110, 0, -40)
	var west := _island(west_c, 13.0, false, "Stone Isle")
	for a in 9:
		var ang := a * TAU / 9.0
		if a == 2:
			continue
		_rock(west, Vector3(cos(ang) * 6.5, 1.85, sin(ang) * 6.5), rng.randf_range(1.0, 1.6))
	_rock(west, Vector3(9, 0.7, 8), 2.2)
	_rock(west, Vector3(-10, 0.7, -6), 1.8)
	_pedestal(west, Vector3(0, 1.85, 0), "west")
	_barrels(west, [Vector3(-3, 1.85, -7.5), Vector3(-2, 1.85, -8.2), Vector3(-7, 1.85, 2)])
	_palm(west, Vector3(-9, 0.7, 7))
	_terrain_shape(west, Toon.sphere(3.2, 16, 8), Vector3(1.5, 1.4, 12.0))
	for rk in [["rock_a", Vector3(1.3, 1.9, 13.0), Vector3(5.0, 5.6, 3.9), 40.0], ["rock_c", Vector3(-1.9, 1.5, 11.6), Vector3(2.0, 2.1, 2.1), 100.0], ["rock_b", Vector3(4.7, 1.4, 11.7), Vector3(2.0, 2.3, 2.0), 10.0], ["rock_d", Vector3(3.9, 1.5, 9.4), Vector3(0.95, 1.1, 0.9), 70.0]]:
		Toon.add(west, Toon.model(rk[0]), ROCK.darkened(0.04), rk[1], Vector3(0, rk[3], 0), rk[2]).material_override = Toon.mat(ROCK.darkened(0.04), false)
	Toon.add(west, Toon.box(Vector3(2.7, 2.5, 0.9)), ROCK.darkened(0.12), Vector3(1.5, 2.9, 9.95), Vector3.ZERO, Vector3.ONE, false)
	Toon.part(west, "cave_arch", Color(0.6, 0.58, 0.55), Vector3(1.5, 1.8, 9.4), 3)
	var gloom := Toon.add(west, Toon.model("arch_pane"), Color(0.05, 0.06, 0.1), Vector3(1.5, 1.8, 9.46), Vector3(0, 180, 0), Vector3(2.5, 1.62, 1.0), false)
	gloom.material_override = Toon.unshaded(Color(0.05, 0.07, 0.12))
	for sx in [-1.0, 1.0]:
		var lamp_p := Vector3(1.5 + sx * 2.05, 3.55, 8.85)
		Toon.add(west, Toon.model("lantern_frame"), Color(0.2, 0.2, 0.22), lamp_p, Vector3.ZERO, Vector3.ONE * 1.5, false)
		Toon.add(west, Toon.model("lantern_glass"), Color(0.5, 1.0, 0.9), lamp_p, Vector3.ZERO, Vector3.ONE * 1.5, false).material_override = Toon.unshaded(Color(0.55, 1.0, 0.9))
		Toon.add(west, Toon.box(Vector3(0.07, 0.07, 0.6)), Color(0.2, 0.2, 0.22), lamp_p + Vector3(0, 0.36, 0.25), Vector3.ZERO, Vector3.ONE, false)
	add_interactable(west_c + Vector3(1.5, 1.85, 10.6) - Vector3(0, 0, 2.0), 2.2, "E  Enter Gale Cave", enter_cave)
	_gloops(west_c, 13.0, 4, Color(0.95, 0.45, 0.25))
	spawn_divebird(west_c, 13.0 * 0.68)
	spawn_crab(west_c + Vector3(-6, 3, 5), west_c, 13.0 * 0.68)
	spawn_shellback(west_c + Vector3(6, 2.5, -5), west_c, 13.0 * 0.68)
	spawn_enemy(west_c + Vector3(2.5, 3, 2.5), west_c, 13.0 * 0.68, Color(0.9, 0.3, 0.2), 1.5)
	_scatter_glass(west_c, 8.0, 5)

	# --- Ruin Isle (south): old pillars and a big guardian.
	var south_c := Vector3(25, 0, 140)
	var south := _island(south_c, 18.0, true, "Ruin Isle")
	for a in 8:
		var ang := a * TAU / 8.0
		_pillar(south, Vector3(cos(ang) * 10.5, 1.85, sin(ang) * 10.5), rng.randf_range(2.0, 3.0) if a % 3 == 0 else 4.5, a % 3 == 0)
	_pedestal(south, Vector3(0, 3.8, 0), "south")
	if not collected_pearls.has("south"):
		var puzzle := PuzzleScript.new()
		puzzle.main = self
		puzzle.position = south_c + Vector3(0, 3.8, 0)
		add_child(puzzle)
		var cpos: Array = []
		for k in 4:
			var ang := PI / 8.0 + k * PI / 2.0
			cpos.append(south_c + Vector3(cos(ang) * 9.8, 1.85, sin(ang) * 9.8))
		puzzle.setup(cpos)
		_sign(south, Vector3(3, 1.85, 13.5), "\"Ruins of the Four Winds\"\nStrike the four wind crystals. Only when all shine together will the barrier fall.\nBe quick, their light fades!")
	_npc("scholar", south_c + Vector3(5, 1.85, 10), "Professor Quill", _talk_quill)
	_build_vault_hatch(south)
	_barrels(south, [Vector3(7, 1.85, 4), Vector3(-6, 1.85, 7), Vector3(-5.2, 1.85, 7.8)])
	for p in [Vector3(15, 0.7, 5), Vector3(-14, 0.7, 9), Vector3(5, 0.7, -16)]:
		_palm(south, p)
	_gloops(south_c, 18.0, 4, Color(0.2, 0.75, 0.7))
	spawn_crab(south_c + Vector3(9, 3, 9), south_c, 18.0 * 0.68)
	spawn_shellback(south_c + Vector3(-9, 2.5, 9), south_c, 18.0 * 0.68)
	spawn_enemy(south_c + Vector3(-6, 3, -6), south_c, 18.0 * 0.68, Color(0.75, 0.15, 0.3), 2.2)
	spawn_mossguard(south_c + Vector3(7, 3, -7), south_c, 18.0 * 0.68)
	_scatter_glass(south_c, 12.0, 6)

	# --- Little islets dotted around the sea.
	var islets := [Vector3(-45, 0, 65), Vector3(60, 0, 45), Vector3(-55, 0, -115), Vector3(145, 0, 50), Vector3(40, 0, -110)]
	for idx in islets.size():
		var c: Vector3 = islets[idx]
		var islet := _island(c, rng.randf_range(4.5, 6.0))
		_palm(islet, Vector3(rng.randf_range(-1.5, 1.5), 1.85, rng.randf_range(-1.5, 1.5)))
		_chest(c + Vector3(-0.5, 1.85, -2.0), "islet_%d" % idx, "heart_container" if idx == 2 else "glass", [40, 30, 0, 60, 50][idx])
		spawn_pickup("glass", 20 if rng.randf() < 0.4 else 5, c + Vector3(2, 2.4, 0))
		spawn_pickup("glass", 1, c + Vector3(-2, 2.4, 1))


func _build_gull_rock() -> void:
	var c := Vector3(-150, 0, 110)
	var gull := _island(c, 15.0, true, "Gull Rock")
	for a in 7:
		var ang := a * TAU / 7.0 + 0.3
		_rock(gull, Vector3(cos(ang) * 8.5, 1.85, sin(ang) * 8.5), rng.randf_range(0.8, 1.4))
	for p in [Vector3(11, 0.7, -6), Vector3(-12, 0.7, -4), Vector3(-6, 0.7, 12)]:
		_palm(gull, p, rng.randf_range(4.5, 6.0))
	_chest(c + Vector3(0, 3.8, 0), "boomerang", "boomerang", 0)
	_sign(gull, Vector3(4, 1.85, 12.5), "\"Gull Rock\"\nThe old windsmith left his Gale Boomerang atop this rock.\nThe eyes on the poles watch over his last treasure. Only something thrown can reach them.")
	_gloops(c, 15.0, 4, Color(0.95, 0.55, 0.2))
	spawn_crab(c + Vector3(-7, 3, 6), c, 15.0 * 0.68)
	spawn_crab(c + Vector3(7, 3, 6), c, 15.0 * 0.68)
	spawn_mossguard(c + Vector3(-3, 3, 7), c, 15.0 * 0.68)
	spawn_divebird(c, 15.0 * 0.68)
	spawn_divebird(c, 15.0 * 0.68)
	if opened_chests.has("gull_cage"):
		_chest(c + Vector3(9, 1.85, -3), "gull_cage", "heart_container", 0)
		return
	var cage := StaticBody3D.new()
	cage.collision_layer = 1
	cage.position = c + Vector3(9, 1.85, -3)
	add_child(cage)
	var cs := CollisionShape3D.new()
	cs.shape = _box_shape(Vector3(3.4, 3.0, 3.4))
	cs.position.y = 1.5
	cage.add_child(cs)
	for i in 4:
		for k in 4:
			var side := Vector3([1, -1, 0, 0][i], 0, [0, 0, 1, -1][i])
			var along := Vector3(side.z, 0, side.x) * (-1.2 + k * 0.8)
			Toon.add(cage, Toon.cyl(0.07, 0.07, 3.0, 6), Color(0.4, 0.4, 0.45), side * 1.65 + along + Vector3(0, 1.5, 0))
	Toon.add(cage, Toon.box(Vector3(3.5, 0.2, 3.5)), Color(0.35, 0.35, 0.4), Vector3(0, 3.0, 0))
	var lit := [0]
	var chest_locked := func(): return lit[0] < 2
	_chest(c + Vector3(9, 1.85, -3), "gull_cage", "heart_container", 0, chest_locked)
	for tp in [Vector3(-9, 1.85, -6), Vector3(2, 3.8, -9.5)]:
		var tg := TargetScript.new()
		tg.main = self
		tg.position = c + tp + Vector3.UP * 6.5
		tg.on_lit = func():
			lit[0] += 1
			if lit[0] >= 2:
				play_sfx("pearl")
				hud.show_message("The cage creaks open!", 3.0)
				shake_camera(0.3)
				var tw := cage.create_tween()
				tw.tween_property(cage, "position:y", cage.position.y + 8.0, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				tw.tween_callback(cage.queue_free)
			else:
				hud.show_message("One eye closes... one more to go!", 2.5)
		add_child(tg)


func _build_sea() -> void:
	# Snapfins patrol the open water between islands.
	for c in [Vector3(55, 0, -30), Vector3(-60, 0, -20), Vector3(70, 0, 95), Vector3(-30, 0, 120), Vector3(0, 0, -120), Vector3(-90, 0, 60), Vector3(120, 0, -110)]:
		var f := SnapfinScript.new()
		f.main = self
		f.center = c
		f.position = c + Vector3(18, 0, 0)
		add_child(f)
	# Five bottled letters drift in far-flung waters.
	var bottle_spots := [Vector3(-150, 0, 10), Vector3(170, 0, -10), Vector3(-20, 0, 190), Vector3(90, 0, 170), Vector3(-130, 0, -150)]
	for i in bottle_spots.size():
		var id := "bottle_%d" % i
		if bottles.has(id):
			continue
		var b := spawn_pickup("bottle", 1, bottle_spots[i], false, true)
		b.pearl_id = id
	# Sunken treasure: look for golden glints on the water.
	var spots := [Vector3(-75, 0, 25), Vector3(35, 0, -75), Vector3(120, 0, 15), Vector3(-25, 0, -170), Vector3(75, 0, 130), Vector3(-160, 0, -80)]
	for i in spots.size():
		var id := "salvage_%d" % i
		if salvaged.has(id):
			continue
		var sv := SalvageScript.new()
		sv.main = self
		sv.salvage_id = id
		sv.amount = [40, 50, 60, 80, 50, 100][i]
		sv.position = spots[i]
		add_child(sv)
	# Floating barrels full of doubloons. Shoot them with the cannon.
	for i in 14:
		var a := rng.randf() * TAU
		var d := rng.randf_range(45, 170)
		var pos := Vector3(cos(a) * d, 0, sin(a) * d)
		var b := BarrelScript.new()
		b.main = self
		b.floating = true
		b.position = pos
		add_child(b)


func sea_bite(dir: Vector3) -> void:
	if player.in_boat:
		if player.invuln > 0.0:
			return
		# Hits on the water hole the hull instead of hurting you.
		player.invuln = 1.0
		boat.punch_hole(dir)
		cargo.on_hit()
		boat.speed *= 0.65
		boat.heading += randf_range(-0.3, 0.3)
		shake_camera(0.5)
		play_sfx("boom")
		spawn_burst(boat.global_position + Vector3.UP, Color(0.75, 0.6, 0.45), 20, 0.2)
		if not holed_hint:
			holed_hint = true
			hud.show_message("You're holed! Water's pouring in.\nHold H to nail a plank over it (%d planks)." % planks, 4.0)
	else:
		player.take_damage(1, dir)


func _update_hull(delta: float) -> void:
	boat.bailing = false
	if not player.in_boat or state != "play":
		patch_timer = -1.0
		return
	if patch_timer >= 0.0:
		if not Input.is_action_pressed("repair") or boat.holes.is_empty():
			patch_timer = -1.0
		else:
			patch_timer += delta
			if int(patch_timer * 6.0) != int((patch_timer - delta) * 6.0):
				play_sfx("clang")
			if patch_timer >= 1.1:
				patch_timer = -1.0
				boat.patch_hole()
				planks -= 1
				spawn_burst(boat.global_position + Vector3.UP * 1.2, Color(0.7, 0.55, 0.35), 12, 0.1)
				if boat.holes.is_empty():
					hud.show_message("Hull patched. The bilge pump will clear the water.", 2.5)
	elif Input.is_action_pressed("repair") and (not boat.holes.is_empty() or boat.water > 0.0):
		if planks > 0 and not boat.holes.is_empty():
			patch_timer = 0.0
		else:
			boat.bailing = true
			if not boat.holes.is_empty() and not bail_hint:
				bail_hint = true
				hud.show_message("No planks left! You bail with a bucket, but it won't keep up for long.\nPell, Tamsin and sunken sloops have planks.", 3.5)
	if has_deckhand:
		_update_deckhand(delta)
	if boat.water >= 1.0:
		_founder()


func _update_deckhand(delta: float) -> void:
	if boat.holes.is_empty():
		deckhand_timer = 0.0
		return
	if patch_timer >= 0.0:
		return
	if planks <= 0:
		boat.bailing = true
		boat.deckhand_work = 0.2
		return
	deckhand_timer += delta
	boat.deckhand_work = 0.2
	if int(deckhand_timer * 3.0) != int((deckhand_timer - delta) * 3.0):
		play_sfx("clang")
	if deckhand_timer >= DECKHAND_PATCH:
		deckhand_timer = 0.0
		boat.patch_hole()
		planks -= 1
		spawn_burst(boat.global_position + Vector3.UP * 1.2, Color(0.7, 0.55, 0.35), 12, 0.1)
		hud.show_message("Ollie nails a plank over a hole. (%d planks left)" % planks, 1.8)


func _founder() -> void:
	var lost := mini(glass, 25)
	var had_cargo: bool = cargo.active()
	glass -= lost
	boat.clear_damage()
	play_sfx("splash")
	hud.flash(Color(0.1, 0.25, 0.35, 1.0), 1.4)
	_respawn()
	hud.show_message("Your sloop was swamped! The harbour crew towed her home.%s%s" % ["" if lost == 0 else "\nThe salvage fee: %d doubloons." % lost, "\nThe cargo went down with her." if had_cargo else ""], 4.5)


func ammo_count(kind: String) -> int:
	if kind == "chain":
		return chain_shot
	if kind == "fire":
		return fire_shot
	return -1


func ammo_label() -> String:
	if ammo == "chain":
		return "CHAIN x%d" % chain_shot
	if ammo == "fire":
		return "FIRE x%d" % fire_shot
	return "ROUND"


func cycle_ammo() -> void:
	var order := ["round", "chain", "fire"]
	var i := order.find(ammo)
	for k in 3:
		i = (i + 1) % 3
		if order[i] == "round" or ammo_count(order[i]) > 0:
			break
	if order[i] == ammo:
		hud.show_message("Only round shot aboard. Pell sells chain shot; Tamsin at Wreckers' Reach sells fire shot.", 2.5)
		return
	ammo = order[i]
	play_sfx("clang")
	var names := {"round": "Round shot", "chain": "Chain shot: shreds sails, slows ships", "fire": "Fire shot: sets ships burning"}
	hud.show_message(names[ammo], 1.6)


func _fire_cannon() -> void:
	cannon_cooldown = 0.5 if tide_slain else 0.7
	if ammo != "round" and ammo_count(ammo) <= 0:
		ammo = "round"
	var kind := ammo
	if kind == "chain":
		chain_shot -= 1
	elif kind == "fire":
		fire_shot -= 1
	if kind != "round" and ammo_count(kind) <= 0:
		ammo = "round"
		hud.show_message("Out of %s shot! Back to round shot." % kind, 2.0)
	var yaw: float = cam_rig.yaw
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var spreads := [-0.045, 0.045] if tide_slain else [0.0]
	for sp in spreads:
		var d := dir.rotated(Vector3.UP, sp)
		var c := CannonballScript.new()
		c.main = self
		c.ammo = kind
		c.velocity = d * 36.0 + Vector3.UP * 3.5 + boat.velocity
		add_child(c)
		c.global_position = boat.cannon.global_position + Vector3.UP * 0.35 + d * 0.9 + Vector3(-d.z, 0, d.x) * sp * 12.0
	boat.recoil()
	play_sfx("boom")
	shake_camera(0.15)


func _cloud_material(col: Color) -> StandardMaterial3D:
	var m := Toon.soft(col)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = false
	m.disable_receive_shadows = true
	return m


func _build_sky_props() -> void:
	cloud_mat = Toon.mat_unique(Color(1, 1, 1), false)
	cloud_mat.set_shader_parameter("shade_tint", Color(0.75, 0.82, 0.97))
	cloud_mat.set_shader_parameter("emission_color", Color(0.3, 0.3, 0.35, 1.0))
	cloud_top = _cloud_material(Color(1.0, 1.0, 1.0, 0.75))
	cloud_base = _cloud_material(Color(0.82, 0.85, 0.9, 0.7))
	for i in 18:
		var c := Node3D.new()
		var a := rng.randf() * TAU
		var d := rng.randf_range(60, 420)
		c.position = Vector3(cos(a) * d, rng.randf_range(55, 85), sin(a) * d)
		add_child(c)
		# Puffy cel-shaded cumulus: bright tops, lavender bellies, flat bases.
		var w := rng.randf_range(10, 18)
		for j in rng.randi_range(1, 3):
			var mi := MeshInstance3D.new()
			mi.mesh = Toon.model(["cloud_a", "cloud_b", "cloud_c"][rng.randi() % 3])
			mi.material_override = cloud_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var k := w * (1.0 if j == 0 else rng.randf_range(0.5, 0.75))
			mi.scale = Vector3(k, k * rng.randf_range(0.8, 1.05), k * 0.8)
			mi.rotation.y = rng.randf_range(-0.4, 0.4)
			mi.position = Vector3(rng.randf_range(-w, w) * (0.0 if j == 0 else 1.0), -k * 0.05, rng.randf_range(-w * 0.5, w * 0.5) * (0.0 if j == 0 else 1.0))
			c.add_child(mi)
		clouds.append(c)
	for i in 6:
		var b := Node3D.new()
		add_child(b)
		Toon.add(b, Toon.sphere(0.25), Color.WHITE, Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 0.8, 2.0))
		Toon.add(b, Toon.cyl(0.0, 0.08, 0.25, 6), Color(1, 0.75, 0.2), Vector3(0, 0, -0.55), Vector3(-90, 0, 0), Vector3.ONE, false)
		var wings: Array[Node3D] = []
		for s in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(0.15 * s, 0.05, 0)
			b.add_child(w)
			Toon.add(w, Toon.box(Vector3(1.1, 0.04, 0.4)), Color.WHITE, Vector3(0.55 * s, 0, 0))
			wings.append(w)
		var center: Vector3 = [Vector3.ZERO, Vector3(105, 0, -50), Vector3(25, 0, 140), Vector3(-110, 0, -40)][i % 4]
		birds.append({"node": b, "wings": wings, "center": center, "r": rng.randf_range(10, 25),
			"h": rng.randf_range(12, 20), "speed": rng.randf_range(0.25, 0.45) * (1 if i % 2 == 0 else -1), "phase": rng.randf() * TAU})


func _spawn_actors() -> void:
	cam_rig = CameraRigScript.new()
	add_child(cam_rig)

	player = PlayerScript.new()
	player.main = self
	player.cam_rig = cam_rig
	player.position = HOME_SPAWN
	add_child(player)

	boat = BoatScript.new()
	boat.main = self
	boat.ironbound = ironbound
	boat.pump = has_pump
	boat.position = BOAT_DOCK
	boat.heading = -PI / 2.0
	add_child(boat)

	title_target = Node3D.new()
	title_target.position = Vector3(8, 4, 0)
	add_child(title_target)
	cam_rig.target = title_target
	cam_rig.orbit_mode = true
	cam_rig.distance = 38.0
	cam_rig.yaw = 0.6
	cam_rig.snap()


func _build_weather() -> void:
	rain_fx = CPUParticles3D.new()
	rain_fx.amount = 400
	rain_fx.lifetime = 0.7
	rain_fx.local_coords = false
	var m := BoxMesh.new()
	m.size = Vector3(0.03, 1.0, 0.03)
	m.material = Toon.unshaded(Color(0.85, 0.9, 1.0, 0.5), true)
	rain_fx.mesh = m
	rain_fx.particle_flag_align_y = true
	rain_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_fx.emission_box_extents = Vector3(26, 1, 26)
	rain_fx.direction = Vector3(0, -1, 0)
	rain_fx.spread = 4.0
	rain_fx.gravity = Vector3.ZERO
	rain_fx.initial_velocity_min = 28.0
	rain_fx.initial_velocity_max = 34.0
	rain_fx.emitting = false
	add_child(rain_fx)
	rainbow = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 230.0
	tm.outer_radius = 262.0
	tm.rings = 96
	tm.ring_segments = 12
	rainbow.mesh = tm
	rainbow_mat = ShaderMaterial.new()
	rainbow_mat.shader = load("res://shaders/rainbow.gdshader")
	rainbow.material_override = rainbow_mat
	rainbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rainbow.visible = false
	add_child(rainbow)


func _update_weather(delta: float) -> void:
	weather_timer -= delta
	if weather_timer <= 0.0:
		if rain_target > 0.0:
			rain_target = 0.0
			weather_timer = rng.randf_range(180.0, 300.0)
			if night < 0.5:
				rainbow_time = 40.0
				var cam_pos: Vector3 = cam_rig.global_position
				var away := -Vector3(sun.global_transform.basis.z.x, 0, sun.global_transform.basis.z.z).normalized()
				if away.length() < 0.1:
					away = Vector3.FORWARD
				rainbow.global_position = cam_pos + away * 420.0 + Vector3.DOWN * 40.0
				rainbow.rotation = Vector3(PI / 2.0, atan2(-away.x, -away.z), 0)
		else:
			rain_target = 1.0
			weather_timer = rng.randf_range(45.0, 80.0)
			if state == "play":
				hud.show_message("Rain is coming...", 2.0)
	var storm_here := squall_at(cam_rig.global_position) if squall_vec.w > 0.0 else 0.0
	rain = move_toward(rain, maxf(rain_target, storm_here), delta * 0.12)
	_update_squall(delta)
	if rain > 0.7 and state == "play" and player.in_boat and not is_instance_valid(spout):
		spout_timer -= delta
		if spout_timer <= 0.0:
			spout_timer = rng.randf_range(25.0, 45.0)
			_spawn_waterspout()
	rain_fx.emitting = rain > 0.35 and not in_cave
	wind_fx.visible = false
	rain_fx.global_position = cam_rig.global_position + Vector3.UP * 14.0 + Vector3(cam_rig.global_transform.basis.z.x, 0, cam_rig.global_transform.basis.z.z) * -8.0
	if sea_ambience:
		sea_ambience.volume_db = -30.0 if in_cave else lerpf(-10.0, -1.0, rain)
	rainbow_time = maxf(rainbow_time - delta, 0.0)
	var rb := clampf(rainbow_time / 6.0, 0.0, 1.0) * clampf((40.0 - rainbow_time) / 6.0, 0.0, 1.0)
	rainbow.visible = rb > 0.0
	rainbow_mat.set_shader_parameter("strength", rb)


func _update_squall(delta: float) -> void:
	if is_instance_valid(squall) or state != "play" or not player.in_boat or in_cave or pearls < 1 or race_state != "":
		return
	if is_instance_valid(gallery) and gallery.state != "":
		return
	squall_timer -= delta
	if squall_timer > 0.0:
		return
	squall_timer = rng.randf_range(160.0, 260.0)
	var fwd: Vector3 = boat.forward()
	for i in 30:
		var spread := 0.8 if i < 10 else PI
		var p: Vector3 = boat.global_position + fwd.rotated(Vector3.UP, rng.randf_range(-spread, spread)) * rng.randf_range(70.0, 140.0)
		p.y = 0.0
		var ok := absf(p.x) < 270.0 and absf(p.z) < 270.0
		for isl in islands:
			var d: Vector3 = p - isl.pos
			d.y = 0.0
			if d.length() < 45.0 + isl.r + 10.0:
				ok = false
				break
		if not ok:
			continue
		squall = SquallScript.new()
		squall.main = self
		squall.position = p
		add_child(squall)
		if not squall_hint:
			squall_hint = true
			hud.show_message("A squall is building ahead! Big swells and a hard wind inside...\nand lightning. Watch for the glow on the water.", 4.5)
		else:
			hud.show_message("A squall is building on the horizon.", 2.5)
		return


func _spawn_waterspout() -> void:
	var fwd: Vector3 = boat.forward()
	for i in 8:
		var dir := fwd.rotated(Vector3.UP, rng.randf_range(-1.2, 1.2))
		var p: Vector3 = boat.global_position + dir * rng.randf_range(40.0, 55.0)
		var ok := true
		for isl in islands:
			var d: Vector3 = p - isl.pos
			d.y = 0.0
			if d.length() < isl.r + 18.0:
				ok = false
				break
		if not ok:
			continue
		spout = WaterspoutScript.new()
		spout.main = self
		spout.position = Vector3(p.x, 0, p.z)
		add_child(spout)
		hud.show_message("A waterspout! Steer clear, or burst it with your cannon!", 3.0)
		return


func _update_sloops(delta: float) -> void:
	if not player.in_boat or night > 0.3 or pearls < 1 or in_cave or race_state != "":
		return
	if is_instance_valid(gallery) and gallery.state != "":
		return
	if get_tree().get_nodes_in_group("sloops").size() > 0 or get_tree().get_nodes_in_group("merchants").size() > 0:
		return
	sloop_timer -= delta
	if sloop_timer > 0.0:
		return
	sloop_timer = rng.randf_range(60.0, 100.0)
	if sloops_sunk >= 2 and rng.randf() < 0.4:
		spawn_merchant_raid()
	else:
		spawn_sloop()


func _open_sea_spot(min_d: float, max_d: float, spread: float, clearance: float) -> Variant:
	var fwd: Vector3 = boat.forward()
	for i in 16:
		var dir := fwd.rotated(Vector3.UP, rng.randf_range(-spread, spread))
		var p: Vector3 = boat.global_position + dir * rng.randf_range(min_d, max_d)
		var ok := true
		for isl in islands:
			var d: Vector3 = p - isl.pos
			d.y = 0.0
			if d.length() < isl.r + clearance:
				ok = false
				break
		if Vector2(p.x - STORM_CENTER.x, p.z - STORM_CENTER.z).length() < 60.0:
			ok = false
		if Vector2(p.x + 150.0, p.z + 165.0).length() < 50.0:
			ok = false
		if ok:
			return Vector3(p.x, 0, p.z)
	return null


func spawn_merchant_raid() -> Node3D:
	var p = _open_sea_spot(70.0, 80.0, 0.8, 26.0)
	if p == null:
		return null
	var m := MerchantShipScript.new()
	m.main = self
	m.position = p
	m.heading = rng.randf() * TAU
	add_child(m)
	for k in 2:
		var a := k * PI + rng.randf_range(-0.4, 0.4)
		var s: Node3D = SloopScript.new()
		s.main = self
		s.guard = m
		s.position = p + Vector3(cos(a), 0, sin(a)) * 15.0
		s.heading = a + PI
		add_child(s)
		m.guards.append(s)
	return m


func _maybe_spawn_flagship() -> void:
	if not bounty_claimed or is_instance_valid(flagship):
		return
	if flagship_beaten and opened_chests.has("flagship"):
		return
	flagship = FlagshipScript.new()
	flagship.main = self
	flagship.position = FLAGSHIP_POS
	add_child(flagship)
	if flagship_beaten:
		flagship.set_beaten()
		_flagship_spoils(flagship)


func on_flagship_won(ship: Node3D, pos: Vector3) -> void:
	flagship_beaten = true
	glass += 250
	play_sfx("pearl")
	hat = "Tricorn"
	apply_hat()
	open_dialog("Captain Redmane", ["Gah! Beaten by a whelp with a bathtub boat...", "Keep the ship's strongbox, then. The Redsail are finished in these waters!", "(Redmane's Tricorn tumbles off his head. It fits you perfectly! Swap hats any time at Pell's shop.)"])
	hud.show_message("Captain Redmane is beaten! +250 doubloons", 3.5)
	_flagship_spoils(ship)
	save_game()


func _flagship_spoils(ship: Node3D) -> void:
	var deck: Vector3 = ship.global_position + Vector3(0, ship.DECK_Y, 0)
	_chest(deck + Vector3(0, 0, -3.0), "flagship", "heart_container", 0)
	for side in [-1.0, 1.0]:
		add_interactable(deck + Vector3(side * 2.2, 0.5, 2.0), 2.6, "E  Return to your boat", _flagship_return.bind(ship), _flagship_return_ok.bind(ship))


func _flagship_return(ship: Node3D) -> void:
	if is_instance_valid(ship):
		ship.return_to_boat()


func _flagship_return_ok(ship: Node3D) -> bool:
	return not player.in_boat and is_instance_valid(ship)


func on_merchant_rescued(ship: Node3D) -> void:
	merchant_rescues += 1
	boat.speed = 0.0
	if merchant_rescues == 1:
		heart_upgrades += 1
		player.max_health += 2
		player.health = player.max_health
		play_sfx("heart")
		open_dialog("Trader Juno", ["Thank the winds! Those Redsail brutes nearly had my whole cargo.", "Here, take this. I found it in a sunken chest off the Far Reefs. You've earned it more than I have.", "(You got a Vigor Charm! Your health grows.)"])
	else:
		glass += 80
		bombs = bomb_cap() if has_bombs else bombs
		play_sfx("pearl")
		open_dialog("Trader Juno", ["You again! Saved by the same sailor twice. Here's 80 doubloons for your trouble%s." % (", and a crate of bombs" if has_bombs else "")])
	ship.heading = atan2(ship.global_position.x - boat.global_position.x, ship.global_position.z - boat.global_position.z)
	save_game()


func spawn_sloop() -> Node3D:
	var p = _open_sea_spot(60.0, 70.0, 1.6, 14.0)
	if p == null:
		return null
	var s: Node3D = SloopScript.new()
	s.main = self
	s.position = p
	s.heading = atan2(p.x - boat.global_position.x, p.z - boat.global_position.z)
	add_child(s)
	return s


func on_sloop_sunk(pos: Vector3) -> void:
	play_sfx("pearl")
	for i in 3:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), false, true)
	spawn_pickup("plank", 2, pos + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), false, true)
	sloops_sunk += 1
	hud.show_message("Sloop sunk! Its loot bobs to the surface.", 2.5)
	save_game()


func on_waterspout_burst(pos: Vector3) -> void:
	play_sfx("chime")
	for i in 5:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	spawn_pickup("plank", 2, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	hud.show_message("The waterspout bursts! Doubloons rain down.", 2.5)


func _build_wind_fx() -> void:
	wind_fx = CPUParticles3D.new()
	wind_fx.amount = 36
	wind_fx.lifetime = 1.2
	wind_fx.local_coords = false
	var m := BoxMesh.new()
	m.size = Vector3(0.04, 2.6, 0.04)
	var mat := Toon.unshaded(Color(1, 1, 1, 0.55), true)
	m.material = mat
	wind_fx.mesh = m
	wind_fx.particle_flag_align_y = true
	wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind_fx.emission_box_extents = Vector3(22, 5, 22)
	wind_fx.direction = wind_dir
	wind_fx.spread = 3.0
	wind_fx.gravity = Vector3.ZERO
	wind_fx.initial_velocity_min = 16.0
	wind_fx.initial_velocity_max = 22.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.3, 1))
	c.add_point(Vector2(0.7, 1))
	c.add_point(Vector2(1, 0))
	wind_fx.scale_amount_curve = c
	add_child(wind_fx)


# ---------------------------------------------------------------- spawning & effects

func spawn_pickup(kind: String, value: int, pos: Vector3, pop := false, floating := false) -> Node3D:
	var p := PickupScript.new()
	p.floating = floating
	p.main = self
	p.kind = kind
	p.value = value
	p.position = pos
	add_child(p)
	if pop:
		p.pop_from(pos)
	return p


func spawn_enemy(pos: Vector3, home_pos: Vector3, home_r: float, color: Color, size := 1.0) -> Node3D:
	var e := EnemyScript.new()
	e.main = self
	e.player = player
	e.home = home_pos
	e.home_radius = home_r
	e.size = size
	e.color = color
	e.health = int(round(3 * size * size))
	e.damage = 2 if size >= 2.0 else 1
	e.position = pos
	add_child.call_deferred(e)
	_record_spawn(spawn_enemy.bind(pos, home_pos, home_r, color, size), e, pos)
	return e


func spawn_crab(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var c := CrabScript.new()
	c.main = self
	c.home = home_pos
	c.home_radius = home_r
	c.position = pos
	add_child.call_deferred(c)
	_record_spawn(spawn_crab.bind(pos, home_pos, home_r), c, pos)
	return c


func _build_vault_hatch(south: StaticBody3D) -> void:
	var local := VAULT_HATCH - Vector3(25, 0, 140)
	# Stone frame around a dark stairwell.
	var stone := Color(0.62, 0.6, 0.58)
	Toon.add(south, Toon.box(Vector3(4.2, 0.4, 4.2)), stone, local + Vector3(0, 0.15, 0))
	var hole := Toon.add(south, Toon.box(Vector3(3.0, 0.05, 3.0)), Color(0.05, 0.05, 0.08), local + Vector3(0, 0.38, 0), Vector3.ZERO, Vector3.ONE, false)
	hole.material_override = Toon.unshaded(Color(0.04, 0.04, 0.07))
	for k in 3:
		Toon.add(south, Toon.box(Vector3(2.6, 0.06, 0.5)), stone.darkened(0.3 + k * 0.15), local + Vector3(0, 0.42, -0.9 + k * 0.6), Vector3.ZERO, Vector3.ONE, false)
	for side in [-1.0, 1.0]:
		Toon.add(south, Toon.box(Vector3(0.5, 2.2, 0.5)), stone, local + Vector3(1.9 * side, 1.1, 1.9))
	Toon.add(south, Toon.box(Vector3(4.4, 0.5, 0.7)), V_TRIM_COLOR, local + Vector3(0, 2.4, 1.9))
	_sign(south, local + Vector3(3.2, 0, 2.6), "\"Tidewell Vault\"\nThe windsmiths sealed their powder store with cracked stone.\nOnly a blast will open it.")
	if not vault_open:
		var cr := CrackRockScript.new()
		cr.main = self
		cr.radius = 1.9
		cr.position = VAULT_HATCH + Vector3(0, -0.2, 0)
		cr.on_blast = func():
			vault_open = true
			hud.show_message("The seal shatters! Stairs lead down into the dark.", 3.0)
			save_game()
		add_child.call_deferred(cr)
	add_interactable(VAULT_HATCH + Vector3(0, 0, 0.2), 2.4, "E  Enter Tidewell Vault", enter_vault, func(): return vault_open)


func enter_vault() -> void:
	in_cave = true
	_teleport(vault.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_message("Tidewell Vault", 2.0)
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_vault() -> void:
	in_cave = false
	_teleport(VAULT_HATCH + Vector3(0, 0.5, 3.4), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)


func enter_cave() -> void:
	in_cave = true
	_teleport(dungeon.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_message("Gale Cave", 2.0)
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_cave() -> void:
	in_cave = false
	_teleport(CAVE_MOUTH + Vector3(0, 0.5, -3.3), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)


func _teleport(pos: Vector3, yaw: float) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.input_lock = 0.3
	cam_rig.yaw = yaw
	cam_rig.snap()
	dialog_closed_frame = Engine.get_process_frames()


func _update_phantom() -> void:
	if night < 0.3:
		phantom_tonight = false
	if state != "play" or phantom_tonight or is_instance_valid(phantom) or night < 0.7 or in_cave:
		return
	phantom_tonight = true
	var a := rng.randf() * TAU
	var pos := player.global_position + Vector3(cos(a), 0, sin(a)) * 90.0
	pos.x = clampf(pos.x, -220.0, 220.0)
	pos.z = clampf(pos.z, -250.0, 190.0)
	for isl in islands:
		var off: Vector3 = pos - isl.pos
		off.y = 0.0
		if off.length() < isl.r + 12.0:
			pos = isl.pos + off.normalized() * (isl.r + 12.0) if off.length() > 0.1 else pos + Vector3(30, 0, 0)
	phantom = GhostshipScript.new()
	phantom.main = self
	phantom.position = pos
	add_child(phantom)
	hud.show_message("An eerie green light glows out at sea...", 3.5)
	play_sfx("eerie")


func on_stack_broken(st: Node3D) -> void:
	stacks_broken.append(st.stack_id)
	var pos := st.global_position
	for i in 3:
		spawn_pickup("glass", 20, pos + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), false, true)
	if stacks_broken.size() >= STACK_SPOTS.size():
		hud.show_message("The last cracked sea stack crumbles!\nA heap of doubloons floats up!", 3.5)
	else:
		hud.show_message("The sea stack crumbles! Treasure floats up!  (%d / %d)" % [stacks_broken.size(), STACK_SPOTS.size()], 3.0)
	save_game()


func _build_coilwater() -> void:
	var lair: Vector3 = TidecoilScript.LAIR
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 2
	body.collision_mask = 0
	body.position = lair
	add_child(body)
	var dark := Color(0.32, 0.36, 0.42)
	var n := 14
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.08, 0.08)
		# Gaps to the south-east and north-west so the boat can sail in.
		if i == 3 or i == 10:
			continue
		var r: float = TidecoilScript.LAIR_R + rng.randf_range(-1.5, 2.5)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rng.randf_range(7.0, 13.0)
		var w := rng.randf_range(2.2, 3.2)
		Toon.add(body, Toon.cyl(w * 0.35, w, h, 7), dark, p + Vector3(0, h * 0.5 - 2.0, 0), Vector3(rng.randf_range(-8, 8), rng.randf() * 360, rng.randf_range(-8, 8)))
		Toon.add(body, Toon.cyl(0.0, w * 0.4, 2.5, 6), dark.darkened(0.15), p + Vector3(0, h - 2.0 + 1.2, 0), Vector3(0, rng.randf() * 360, 0))
		var sh := CylinderShape3D.new()
		sh.radius = w * 0.85
		sh.height = h + 4.0
		_collider(body, p + Vector3(0, h * 0.5 - 2.0, 0), sh)
	var a_in := TAU * 3.0 / n
	var sign_pos := Vector3(cos(a_in), 0, sin(a_in)) * (TidecoilScript.LAIR_R + 8.0)
	var buoy := Node3D.new()
	buoy.position = lair + sign_pos
	add_child(buoy)
	Toon.add(buoy, Toon.cyl(0.6, 0.9, 1.6, 10), Color(0.85, 0.2, 0.2), Vector3(0, 0.3, 0))
	Toon.add(buoy, Toon.cyl(0.08, 0.08, 2.4, 6), Color(0.3, 0.3, 0.32), Vector3(0, 2.0, 0))
	var bl := Toon.add(buoy, Toon.sphere(0.3, 10, 5), Color(1.0, 0.85, 0.4), Vector3(0, 3.3, 0))
	bl.material_override = Toon.unshaded(Color(1.0, 0.85, 0.4))
	var lbl := Label3D.new()
	lbl.text = "COILWATER\nTurn back, sailor!" if not tide_slain else "COILWATER\nNow peaceful"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 64
	lbl.outline_size = 14
	lbl.pixel_size = 0.01
	lbl.position = Vector3(0, 4.6, 0)
	lbl.name = "label"
	buoy.add_child(lbl)
	if not tide_slain:
		tidecoil = TidecoilScript.new()
		tidecoil.main = self
		add_child(tidecoil)


func spawn_mossguard(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var b := MossguardScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	add_child.call_deferred(b)
	b.position = pos
	_record_spawn(spawn_mossguard.bind(pos, home_pos, home_r), b, pos)
	return b


func spawn_pirate(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var b := PirateScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	add_child.call_deferred(b)
	b.position = pos
	_record_spawn(spawn_pirate.bind(pos, home_pos, home_r), b, pos)
	return b


func _lighthouse_balcony(home: StaticBody3D, lh: Vector3) -> void:
	var deck_y := 7.45
	Toon.part(home, "lh_gallery", Color(0.3, 0.32, 0.36), lh)
	_collider(home, lh + Vector3(0, deck_y, 0), _cyl_shape(2.8, 0.25))
	Toon.part(home, "lh_rail", Color(0.2, 0.22, 0.26), lh, -1, false)
	var face := Vector3(-lh.x, 0, -lh.z + 10.0).normalized()
	var land: Vector3 = lh + face * 2.15 + Vector3(0, deck_y + 0.4, 0)
	var arm: Vector3 = lh + face * 2.75 + Vector3(0, deck_y + 2.6, 0)
	Toon.add(home, Toon.cyl(0.08, 0.08, 1.9, 6), WOOD.darkened(0.2), lh + face * 2.7 + Vector3(0, deck_y + 1.5, 0))
	var ring := Toon.add(home, Toon.torus(0.34, 0.52), Color(0.95, 0.75, 0.3), arm, Vector3(90, 0, 0))
	ring.rotation.y = atan2(face.x, face.z)
	grapple_spots.append([arm, land])
	var side := face.rotated(Vector3.UP, deg_to_rad(60.0))
	_chest(lh + side * 2.15 + Vector3(0, deck_y + 0.13, 0), "lighthouse", "glass", 80)


func _build_hold_hatch(isl: StaticBody3D) -> void:
	var local := Vector3(3, 1.85, 5)
	var wood := Color(0.5, 0.33, 0.18)
	Toon.add(isl, Toon.box(Vector3(3.6, 0.3, 3.6)), wood.darkened(0.1), local + Vector3(0, 0.1, 0))
	var hole := Toon.add(isl, Toon.box(Vector3(2.6, 0.05, 2.6)), Color(0.05, 0.05, 0.08), local + Vector3(0, 0.28, 0), Vector3.ZERO, Vector3.ONE, false)
	hole.material_override = Toon.unshaded(Color(0.04, 0.04, 0.07))
	var lid := Node3D.new()
	lid.position = local + Vector3(0, 0.3, -1.3)
	isl.add_child(lid)
	for k in 4:
		Toon.add(lid, Toon.box(Vector3(0.62, 0.12, 2.6)), wood.lightened(0.1), Vector3(-0.96 + k * 0.64, 0.06, 1.3))
	var ring := Toon.add(lid, Toon.torus(0.15, 0.24), Color(0.95, 0.75, 0.3), Vector3(0, 0.15, 2.3), Vector3(0, 0, 0))
	ring.material_override = Toon.mat(Color(0.95, 0.75, 0.3), false)
	if has_grapple:
		lid.rotation_degrees.x = -110.0
	hold_lid = lid
	var hatch := HOOK_C + local
	add_interactable(hatch + Vector3(0, 0, 0.3), 2.4, "E  Enter Rigger's Hold", enter_hold, func(): return has_grapple)
	add_interactable(hatch + Vector3(0, 0, 0.3), 2.4, "A heavy trapdoor. The pirates bolted it shut.", func(): play_sfx("tick"), func(): return not has_grapple)


func enter_hold() -> void:
	in_cave = true
	_teleport(hold.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_message("Rigger's Hold", 2.0)
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_hold() -> void:
	in_cave = false
	_teleport(HOOK_C + Vector3(3, 2.4, 8), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)


func _build_bounty_board(home: StaticBody3D, c: Vector3) -> void:
	for side in [-1.0, 1.0]:
		Toon.add(home, Toon.box(Vector3(0.16, 2.2, 0.16)), WOOD, c + Vector3(0.95 * side, 1.1, 0))
	Toon.add(home, Toon.box(Vector3(2.3, 1.3, 0.12)), Color(0.6, 0.42, 0.24), c + Vector3(0, 1.55, 0))
	Toon.add(home, Toon.box(Vector3(2.5, 0.14, 0.3)), Color(0.85, 0.2, 0.18), c + Vector3(0, 2.28, 0))
	var notes := [Vector3(-0.6, 1.65, 0.08), Vector3(0.05, 1.45, 0.08), Vector3(0.65, 1.7, 0.08)]
	for i in notes.size():
		var n: Vector3 = notes[i]
		Toon.add(home, Toon.box(Vector3(0.5, 0.62, 0.02)), Color(0.96, 0.92, 0.8), c + n, Vector3(0, 0, (i - 1) * 6.0), Vector3.ONE, false)
		Toon.add(home, Toon.box(Vector3(0.22, 0.2, 0.02)), Color(0.85, 0.2, 0.18), c + n + Vector3(0, 0.08, 0.012), Vector3(0, 0, (i - 1) * 6.0), Vector3.ONE, false)
		Toon.add(home, Toon.box(Vector3(0.3, 0.03, 0.02)), Color(0.3, 0.22, 0.15), c + n + Vector3(0, -0.16, 0.012), Vector3.ZERO, Vector3.ONE, false)
	_collider(home, c + Vector3(0, 1.1, 0), _box_shape(Vector3(2.3, 2.2, 0.3)))
	add_interactable(home.to_global(c + Vector3(0, 0, 0.8)), 2.6, "E  Read bounty board", _read_bounty)


func _trade_board(body: StaticBody3D, c: Vector3, origin: String, valid := Callable()) -> void:
	for side in [-1.0, 1.0]:
		Toon.add(body, Toon.box(Vector3(0.16, 2.0, 0.16)), WOOD, c + Vector3(0.85 * side, 1.0, 0))
	Toon.add(body, Toon.box(Vector3(2.0, 1.1, 0.12)), Color(0.4, 0.32, 0.24), c + Vector3(0, 1.45, 0))
	Toon.add(body, Toon.box(Vector3(2.2, 0.14, 0.3)), Color(0.2, 0.33, 0.5), c + Vector3(0, 2.05, 0))
	var notes := [Vector3(-0.55, 1.55, 0.08), Vector3(0.0, 1.35, 0.08), Vector3(0.55, 1.6, 0.08)]
	for i in notes.size():
		var n: Vector3 = notes[i]
		Toon.add(body, Toon.box(Vector3(0.45, 0.55, 0.02)), Color(0.93, 0.89, 0.78), c + n, Vector3(0, 0, (i - 1) * -5.0), Vector3.ONE, false)
		Toon.add(body, Toon.box(Vector3(0.3, 0.04, 0.02)), Color(0.2, 0.33, 0.5), c + n + Vector3(0, 0.14, 0.012), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(body, Toon.box(Vector3(0.24, 0.03, 0.02)), Color(0.3, 0.22, 0.15), c + n + Vector3(0, -0.05, 0.012), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(body, Toon.box(Vector3(0.5, 0.5, 0.5)), Color(0.55, 0.4, 0.25), c + Vector3(1.4, 0.25, 0.3), Vector3(0, 20, 0))
	Toon.add(body, Toon.box(Vector3(0.45, 0.45, 0.45)), Color(0.5, 0.36, 0.22), c + Vector3(1.35, 0.72, 0.25), Vector3(0, 50, 0))
	_collider(body, c + Vector3(0, 1.0, 0), _box_shape(Vector3(2.0, 2.0, 0.3)))
	add_interactable(body.to_global(c + Vector3(0, 0, 0.8)), 2.6, "E  Read trade board", func(): _read_trade_board(origin), valid)


func _read_trade_board(origin: String) -> void:
	if cargo.active():
		open_dialog("Trade Board", ["You're already carrying %s for %s. %s" % [cargo.job.goods, cargo.job.to, cargo.hud_text()]],
			["Keep going", "Give up the contract"], func(i: int):
				if i == 1:
					cargo_rolls += 1
					cargo.cancel("Contract dropped. The crates go back on the dock.")
					save_game())
		return
	var offers: Array = cargo.offers(origin)
	var options: Array = []
	for o in offers:
		options.append(cargo.offer_text(o))
	options.append("Not now")
	var intro := "CARGO WANTED. Carry it to the harbour ring at the far island and get paid. Deliver on time for half again as much."
	if voyages_done == 0:
		intro += "\nKeep the hull dry: water in the hold spoils cargo, and every shot that hits the boat smashes some. Fragile cargo pays more, and breaks easier."
	open_dialog("Trade Board", [intro], options, func(i: int):
		if i < 0 or i >= offers.size():
			return
		cargo.start(offers[i])
		play_sfx("chime")
		hud.show_message("Cargo loaded: %s for %s.\nFollow the gold beam. Sail into the harbour ring to deliver." % [offers[i].goods, offers[i].to], 4.0)
		save_game())


func on_cargo_delivered(amount: int, on_time: bool, cond: int, goods: String, to: String) -> void:
	glass += amount
	voyages_done += 1
	cargo_rolls += 1
	play_sfx("pearl")
	hud.flash(Color(1.0, 0.85, 0.45, 0.5), 0.5)
	var msg := "Delivered %s to %s!  +%d doubloons\n%s, cargo %d%%." % [goods, to, amount, "On time" if on_time else "Late", cond]
	if voyages_done == VOYAGE_GOAL:
		msg += "\nThe Traders' Guild names you a trusted hauler: contracts pay more, and you've earned the TRADER sail dye!"
		sail_dye = "Trader"
		apply_sail()
	hud.show_message(msg, 5.0)
	save_game()


func _wanted_board(body: StaticBody3D, c: Vector3) -> void:
	Toon.add(body, Toon.box(Vector3(0.16, 2.3, 0.16)), WOOD, c + Vector3(0, 1.15, 0))
	Toon.add(body, Toon.box(Vector3(1.3, 1.5, 0.1)), Color(0.35, 0.27, 0.2), c + Vector3(0, 1.6, 0.1))
	for k in 3:
		var pp := c + Vector3(-0.35 + (k % 2) * 0.7, 1.95 - (k / 2) * 0.72, 0.17)
		Toon.add(body, Toon.box(Vector3(0.52, 0.62, 0.02)), Color(0.88, 0.8, 0.62), pp, Vector3(0, 0, (k - 1) * 4.0), Vector3.ONE, false)
		Toon.add(body, Toon.box(Vector3(0.36, 0.08, 0.02)), Color(0.15, 0.1, 0.08), pp + Vector3(0, 0.2, 0.012), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(body, Toon.sphere(0.1, 8, 4), Color(0.25, 0.18, 0.12), pp + Vector3(0, 0.0, 0.015), Vector3.ZERO, Vector3(1, 1, 0.3), false)
		Toon.add(body, Toon.box(Vector3(0.3, 0.04, 0.02)), Color(0.6, 0.12, 0.1), pp + Vector3(0, -0.2, 0.012), Vector3.ZERO, Vector3.ONE, false)
	_collider(body, c + Vector3(0, 1.15, 0), _box_shape(Vector3(1.3, 2.3, 0.3)))
	add_interactable(body.to_global(c + Vector3(0, 0, 0.9)), 2.2, "E  Read wanted posters", _read_wanted)


func wanted_info(id: String) -> Dictionary:
	for w in WANTED:
		if w.id == id:
			return w
	return {}


func _read_wanted() -> void:
	if pearls < 1:
		open_dialog("Wanted Posters", ["The posters are blank for now. Find your first Lodestone, and the Redsail captains will start showing their faces."])
		return
	if wanted_active != "":
		var w := wanted_info(wanted_active)
		open_dialog("Wanted Posters", ["You're hunting %s of %s. Her waters: %s. %s" % [w.captain, w.ship, w.where, w.note],
			"It's marked on your sea chart with a black cross."], ["Keep hunting", "Tear the poster down"], func(i: int):
				if i == 1:
					wanted_active = ""
					if is_instance_valid(wanted_ship):
						wanted_ship.leaving = true
					save_game())
		return
	var options: Array = []
	var ids: Array = []
	for w in WANTED:
		if not wanted_done.has(w.id):
			options.append("%s, captain of %s  (%d doubloons)" % [w.captain, w.ship, w.pay])
			ids.append(w.id)
	if ids.is_empty():
		open_dialog("Wanted Posters", ["Every poster is stamped PAID. The Redsail captains whisper your name now."])
		return
	options.append("Not now")
	open_dialog("Wanted Posters", ["WANTED, sunk or surrendered: Redsail captains. Their ships are bigger than sloops and hit harder. Chain shot and fire shot help."], options, func(i: int):
		if i < 0 or i >= ids.size():
			return
		wanted_active = ids[i]
		var w := wanted_info(wanted_active)
		play_sfx("chime")
		hud.show_message("Hunting %s!\n%s prowls %s. Marked on your sea chart (M)." % [w.captain, w.ship, w.where], 5.0)
		save_game())


func _update_wanted() -> void:
	if wanted_active == "" or is_instance_valid(wanted_ship) or not player.in_boat or in_cave or night > 0.4 or state != "play":
		return
	var w := wanted_info(wanted_active)
	if w.is_empty():
		wanted_active = ""
		return
	var lair: Vector3 = w.lair
	if Vector2(boat.global_position.x - lair.x, boat.global_position.z - lair.z).length() > 150.0:
		return
	var s: Node3D = CaptainShipScript.new()
	s.main = self
	s.wanted_id = w.id
	s.captain_name = w.captain
	s.ship_name = w.ship
	s.sail_color = w.sail
	s.hp_max = w.hp
	s.volley = w.volley
	s.position = lair
	s.heading = atan2(lair.x - boat.global_position.x, lair.z - boat.global_position.z)
	add_child(s)
	wanted_ship = s
	for k in int(w.escorts):
		var e: Node3D = SloopScript.new()
		e.main = self
		e.position = lair + Vector3(12.0 if k == 0 else -12.0, 0, 9.0)
		e.heading = s.heading
		add_child(e)
	hud.show_message("Sails on the horizon: %s!\n%s is aboard." % [w.ship, w.captain], 3.5)
	play_sfx("boom")


func on_wanted_sunk(id: String, pos: Vector3) -> void:
	var w := wanted_info(id)
	if w.is_empty() or wanted_done.has(id):
		return
	wanted_done.append(id)
	if wanted_active == id:
		wanted_active = ""
	glass += int(w.pay)
	chain_shot = mini(chain_shot + 3, AMMO_CAP)
	fire_shot = mini(fire_shot + 2, AMMO_CAP)
	for k in 2:
		spawn_pickup("plank", 2, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	hud.flash(Color(1.0, 0.85, 0.45, 0.5), 0.6)
	var msg := "%s sinks, and %s with her!\nBounty paid: %d doubloons, plus 3 chain shot and 2 fire shot." % [w.ship, w.captain, w.pay]
	if wanted_done.size() == WANTED.size():
		msg += "\nEvery captain is sunk! You've earned the HUNTER sail dye."
		sail_dye = "Hunter"
		apply_sail()
	hud.show_message(msg, 5.5)
	save_game()


func _read_bounty() -> void:
	if pearls < 1 and sloops_sunk == 0:
		open_dialog("Bounty Board", ["WANTED: Redsail sloops. None have been sighted yet... but keep your cannon ready once you sail the open sea."])
	elif bounty_claimed and not flagship_beaten:
		open_dialog("Bounty Board", ["WANTED: Captain Redmane of the Redsail. His flagship, the Crimson Maw, lies anchored far east of Redsail Fort.", "Silence its guns with your cannon, then board her and bring him down!"])
	elif bounty_claimed:
		open_dialog("Bounty Board", ["Redsail sloops sunk: %d. Captain Redmane is beaten and the bounty is paid. The sea lanes are safe thanks to you!" % sloops_sunk])
	elif sloops_sunk >= BOUNTY_GOAL:
		bounty_claimed = true
		glass += 150
		sail_dye = "Corsair"
		apply_sail()
		play_sfx("pearl")
		open_dialog("Bounty Board", ["BOUNTY PAID: %d Redsail sloops sunk!" % sloops_sunk, "A purse of 150 doubloons is tucked behind the notice... and a captured Corsair sail, black and blood red. It's yours now!", "(Switch sails any time at Pell's shop.)", "A fresh notice is pinned below: \"WANTED: Captain Redmane. His flagship, the Crimson Maw, lies anchored far east of Redsail Fort.\""])
		_maybe_spawn_flagship()
		save_game()
	else:
		open_dialog("Bounty Board", ["WANTED: Redsail sloops, sunk by cannon.", "Sunk so far: %d of %d. Reward: 150 doubloons and a captured Corsair sail." % [sloops_sunk, BOUNTY_GOAL]])


func _build_hammock(home: StaticBody3D, c: Vector3) -> void:
	var wood := Color(0.55, 0.38, 0.22)
	for side in [-1.0, 1.0]:
		Toon.add(home, Toon.cyl(0.12, 0.15, 2.0, 6), wood, c + Vector3(1.6 * side, 1.0, 0))
		_collider(home, c + Vector3(1.6 * side, 1.0, 0), _cyl_shape(0.15, 2.0))
	var cloth := Toon.add(home, Toon.box(Vector3(2.6, 0.08, 0.9)), Color(0.64, 0.57, 0.44), c + Vector3(0, 0.75, 0))
	cloth.scale = Vector3(1, 1, 1)
	for k in 3:
		Toon.add(home, Toon.box(Vector3(2.62, 0.09, 0.12)), Color(0.42, 0.34, 0.25), c + Vector3(0, 0.76, -0.3 + k * 0.3), Vector3.ZERO, Vector3.ONE, false)
	for side in [-1.0, 1.0]:
		Toon.add(home, Toon.box(Vector3(0.35, 0.05, 0.05)), Color(0.8, 0.7, 0.5), c + Vector3(1.42 * side, 0.95, 0), Vector3(0, 0, -30 * side), Vector3.ONE, false)
	add_interactable(c, 2.4, "E  Rest in the hammock", _rest)


func _rest() -> void:
	open_dialog("", ["The hammock sways in the sea breeze. Your eyes grow heavy..."],
		["Rest until nightfall", "Rest until morning", "Stay up"], func(choice):
			if choice == 2:
				return
			hud.flash(Color(0, 0, 0, 1), 1.6)
			tod = 0.845 if choice == 0 else 0.27
			player.health = player.max_health
			play_sfx("chime")
			hud.show_message("You wake rested as the stars come out." if choice == 0 else "You wake rested as the sun comes up.", 3.0)
			save_game())


func _build_nyx(home: StaticBody3D) -> void:
	var pos := Vector3(-13.2, 0.7, 2.5)
	nyx = NpcScript.new()
	nyx.main = self
	nyx.style = "merchant"
	nyx.position = pos
	add_child(nyx)
	add_interactable(pos, 2.8, "E  Talk to Nyx", _talk_nyx, func(): return nyx.visible)
	nyx_skiff = Node3D.new()
	nyx_skiff.position = Vector3(-17.5, 0.05, 4.0)
	nyx_skiff.rotation_degrees.y = 70
	add_child(nyx_skiff)
	var hull := Color(0.18, 0.16, 0.3)
	Toon.add(nyx_skiff, Toon.box(Vector3(1.3, 0.45, 3.0)), hull, Vector3(0, 0.15, 0))
	Toon.add(nyx_skiff, Toon.cyl(0.0, 0.65, 0.9, 4), hull, Vector3(0, 0.15, 1.9), Vector3(90, 45, 0), Vector3(1, 1, 0.7))
	Toon.add(nyx_skiff, Toon.cyl(0.05, 0.05, 2.2, 6), Color(0.4, 0.3, 0.2), Vector3(0, 1.4, -0.4))
	var lamp := Toon.add(nyx_skiff, Toon.sphere(0.16, 8, 4), Color(1.0, 0.8, 0.4), Vector3(0, 2.5, -0.4), Vector3.ZERO, Vector3.ONE, false)
	lamp.material_override = Toon.unshaded(Color(1.0, 0.85, 0.45))
	var sail := Toon.add(nyx_skiff, Toon.box(Vector3(0.05, 1.3, 1.0)), Color(0.3, 0.32, 0.6), Vector3(0, 1.45, 0.15))
	sail.rotation_degrees.y = 8
	nyx.visible = false
	nyx_skiff.visible = false


func _talk_nyx() -> void:
	var options: Array = []
	var actions: Array = []
	if not treasure_chart:
		options.append("Treasure Chart  (150 doubloons)")
		actions.append("chart")
	if not moon_charm:
		options.append("Moon Charm  (250 doubloons)")
		actions.append("charm")
	if not nyx_heart:
		options.append("Vigor Charm  (350 doubloons)")
		actions.append("heart")
	options.append("Just looking")
	actions.append("none")
	var intro := "Mmm, a night owl. I am Nyx. I sail only by moonlight, and I trade in things the daylight folk never find."
	if actions.size() == 1:
		open_dialog("Nyx", [intro, "Alas, you've bought all I carry tonight. May the moon light your way, little sailor."])
		return
	open_dialog("Nyx", [intro, "The Treasure Chart marks every unopened chest on your sea chart. The Moon Charm doubles the doubloons you gather. And a Vigor Charm is... always welcome."],
		options, func(choice): _nyx_pick(actions[choice]))


func _nyx_pick(act: String) -> void:
	if act == "chart":
		_nyx_buy(150, func():
			treasure_chart = true
			hud.show_message("Treasure Chart! Unopened chests now show on your sea chart (M).", 3.5))
	elif act == "charm":
		_nyx_buy(250, func():
			moon_charm = true
			hud.show_message("Moon Charm! Doubloons you pick up is worth double.", 3.5))
	elif act == "heart":
		_nyx_buy(350, func():
			nyx_heart = true
			heart_upgrades += 1
			player.max_health += 2
			player.health = player.max_health
			hud.show_message("You bought a Vigor Charm!\nYour health grows.", 3.5))


func _nyx_buy(cost: int, give: Callable) -> void:
	if glass < cost:
		open_dialog("Nyx", ["Hmm. Moonlight isn't free, little sailor. Come back with %d more doubloons." % (cost - glass)])
		return
	glass -= cost
	give.call()
	play_sfx("heart")
	save_game()


func _hook_pirates_left() -> int:
	var left := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == PirateScript:
			var d: Vector3 = e.global_position - HOOK_C
			if Vector2(d.x, d.z).length() < 16.0:
				left += 1
	return left


func _build_perches() -> void:
	var brass := Color(0.95, 0.75, 0.3)
	for info in PERCHES:
		var ic: Vector3 = info[0]
		var isl: Dictionary = islands.filter(func(i): return i.pos.distance_to(ic) < 1.0)[0]
		var out := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(info[1]))
		var pr := 2.3
		var pc: Vector3 = ic + out * (isl.r * 1.45 + pr + 1.0)
		var top: float = info[2]
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.position = pc
		add_child(body)
		var h := top + 6.0
		_terrain(body, Toon.cyl(pr, pr * 1.35, h, 12), ROCK.darkened(0.14), Vector3(0, top - h * 0.5, 0))
		_terrain(body, Toon.cyl(pr * 1.02, pr * 1.02, 0.35, 12), GRASS_DARK, Vector3(0, top + 0.05, 0))
		for k in 3:
			var a := k * TAU / 3.0 + 0.6
			Toon.add(body, Toon.box(Vector3(0.35, 2.2, 0.2)), Color(0.25, 0.5, 0.3), Vector3(cos(a) * pr * 1.25, 0.2, sin(a) * pr * 1.25), Vector3(0, -rad_to_deg(a), 8), Vector3.ONE, false)
		var to_isl := -out
		var post := out * 0.9
		Toon.add(body, Toon.cyl(0.13, 0.16, 2.6, 6), WOOD, post + Vector3(0, top + 1.3, 0))
		_collider(body, post + Vector3(0, top + 1.2, 0), _cyl_shape(0.18, 2.4))
		var ring := Toon.add(body, Toon.torus(0.38, 0.58), brass, post + Vector3(0, top + 3.15, 0), Vector3(90, 0, 0))
		ring.material_override = Toon.mat(brass, false)
		ring.rotation.y = atan2(to_isl.x, to_isl.z)
		grapple.add_point(pc + post + Vector3(0, top + 3.15, 0), pc - out * 0.5 + Vector3(0, top + 0.25, 0))
		_chest(pc + Vector3(-out.z, 0, out.x) * 1.3 + out * 0.2 + Vector3(0, top + 0.2, 0), info[3], info[4], info[5])
		# A brass ring on a stake at the shore marks the spot.
		var stake: Vector3 = ic + out * (isl.r * 0.8) + Vector3(0, 1.85, 0)
		Toon.add(self, Toon.cyl(0.08, 0.1, 1.1, 6), WOOD, stake + Vector3(0, 0.55, 0))
		var mark := Toon.add(self, Toon.torus(0.14, 0.24), brass, stake + Vector3(0, 1.2, 0), Vector3(90, 0, 0))
		mark.rotation.y = atan2(out.x, out.z)


func _build_emberwick() -> void:
	var c := EMBER_POS
	var r := 17.0
	var isl := _island(c, r, false, "Emberwick Isle")
	var basalt := Color(0.3, 0.27, 0.28)
	_terrain_shape(isl, Toon.cyl(2.2, 7.0, 8.0, 14), Vector3(0, 1.85 + 4.0, -4.5))
	_terrain_shape(isl, Toon.cyl(1.2, 2.3, 1.4, 14), Vector3(0, 1.85 + 8.6, -4.5))
	# A ridged cone with a glowing crater and lava creeping down its gullies.
	var foot := Vector3(0, 1.7, -4.5)
	var cone := MeshInstance3D.new()
	cone.mesh = Landform.volcano(1.9, 7.2, 9.0, 4.2)
	cone.material_override = Toon.mat_surface(Color(0.34, 0.3, 0.31), 3)
	cone.position = foot
	isl.add_child(cone)
	var hot := Toon.unshaded(Color(1.0, 0.42, 0.1))
	hot.cull_mode = BaseMaterial3D.CULL_DISABLED
	var core := Toon.unshaded(Color(1.0, 0.82, 0.35))
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lv in [[0.72, 0.36, 0.26], [2.5, 0.22, 0.3], [4.3, 0.42, 0.24], [5.5, 0.12, 0.3]]:
		for layer in [[1.0, 0.09, hot, 0.0], [0.45, 0.13, core, 0.04]]:
			var rib := MeshInstance3D.new()
			rib.mesh = Landform.lava_ribbon(lv[0], 1.0, lv[1] + layer[3], lv[2] * layer[0], layer[1], 1.9, 7.2, 9.0, 4.2)
			rib.material_override = layer[2]
			rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rib.position = foot
			isl.add_child(rib)
	var lava := Toon.add(isl, Toon.cyl(1.35, 1.35, 0.1, 20), Color(1.0, 0.45, 0.1), foot + Vector3(0, 8.3, 0), Vector3.ZERO, Vector3.ONE, false)
	lava.material_override = hot
	var crater_light := OmniLight3D.new()
	crater_light.light_color = Color(1.0, 0.5, 0.2)
	crater_light.light_energy = 2.0
	crater_light.omni_range = 9.0
	crater_light.position = foot + Vector3(0, 10.2, 0)
	isl.add_child(crater_light)
	var smoke := CPUParticles3D.new()
	smoke.amount = 18
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.position = Vector3(0, 1.85 + 9.2, -4.5)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.8
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.4, 0.6, 0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.scale_amount_min = 1.2
	smoke.scale_amount_max = 2.4
	var sq := QuadMesh.new()
	sq.size = Vector2(1.0, 1.0)
	smoke.mesh = sq
	var sm := Toon.soft(Color(0.35, 0.33, 0.35, 0.45))
	smoke.material_override = sm
	isl.add_child(smoke)
	for a in 6:
		var ang := a * TAU / 6.0 + 0.5
		var rp := Vector3(cos(ang) * 11.0, 1.85, sin(ang) * 11.0)
		if rp.z > 6.0 or absf(absf(rp.x) - 10.5) + absf(rp.z + 5.0) < 4.0:
			continue
		_rock(isl, rp, rng.randf_range(0.8, 1.3))
	_palm(isl, Vector3(-11, 0.7, 9), 5.0)
	_palm(isl, Vector3(12, 0.7, 7), 4.6)
	# The vault: a niche in the volcano's south face, sealed by a stone door.
	var niche := Vector3(0, 1.85, 3.2)
	for sx in [-1.0, 1.0]:
		Toon.add(isl, Toon.box(Vector3(0.9, 3.4, 2.2)), basalt.lightened(0.08), niche + Vector3(sx * 1.75, 1.7, -0.2))
		_collider(isl, niche + Vector3(sx * 1.75, 1.7, -0.2), _box_shape(Vector3(0.9, 3.4, 2.2)))
	Toon.add(isl, Toon.box(Vector3(4.4, 0.6, 2.4)), basalt.lightened(0.08), niche + Vector3(0, 3.6, -0.2))
	_collider(isl, niche + Vector3(0, 3.6, -0.2), _box_shape(Vector3(4.4, 0.6, 2.4)))
	_sign(isl, Vector3(4.5, 1.85, 9.5), "\"Emberwick Isle\"\nThe old fire never dies here. Four braziers guard the vault.\nCarry the flame on the wind and light them all at once.")
	_gloops(c, r, 3, Color(0.95, 0.35, 0.15))
	_bramble_chest(c + Vector3(10.5, 1.85, -5), "thorn_e", "glass", 100)
	_bramble_chest(c + Vector3(-10.5, 1.85, -5), "thorn_w", "ember_hat", 0)
	var door: StaticBody3D = null
	var spots := [Vector3(-9, 1.85, 2), Vector3(-6.5, 1.85, -9.5), Vector3(6.5, 1.85, -9.5), Vector3(9, 1.85, 2)]
	var braziers: Array = []
	var src := BrazierScript.new()
	src.main = self
	src.eternal = true
	src.position = c + Vector3(-2.5, 1.85, 11)
	add_child(src)
	var chest_pos := c + niche + Vector3(0, 0, -0.3)
	if ember_solved:
		_chest(chest_pos, "ember_vault", "heart_container", 0)
		for sp in spots:
			var b := BrazierScript.new()
			b.main = self
			b.eternal = true
			b.position = c + sp
			add_child(b)
		return
	door = StaticBody3D.new()
	door.collision_layer = 1
	door.position = c + niche + Vector3(0, 0, 1.05)
	add_child(door)
	for k in 4:
		Toon.add(door, Toon.box(Vector3(2.7, 0.77, 0.4)), Color(0.56, 0.47, 0.42).darkened(0.05 * (k % 2)), Vector3(0, 0.4 + k * 0.8, 0)).material_override = Toon.mat_surface(Color(0.56, 0.47, 0.42).darkened(0.05 * (k % 2)), 3)
	for sx in [-1.0, 1.0]:
		Toon.add(door, Toon.box(Vector3(0.14, 3.2, 0.06)), Color(0.86, 0.6, 0.28), Vector3(sx * 1.2, 1.6, 0.21), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(door, Toon.torus(0.35, 0.55), Color(1.0, 0.55, 0.2), Vector3(0, 2.1, 0.22), Vector3(90, 0, 0))
	var gems: Array = []
	for k in 4:
		gems.append(Toon.add(door, Toon.sphere(0.13), Color(0.25, 0.22, 0.22), Vector3(-0.75 + k * 0.5, 0.8, 0.22)))
	_collider(door, Vector3(0, 1.6, 0), _box_shape(Vector3(2.7, 3.2, 0.4)))
	var chest_locked := func(): return not ember_solved
	_chest(chest_pos, "ember_vault", "heart_container", 0, chest_locked)
	for i in spots.size():
		var b := BrazierScript.new()
		b.main = self
		b.position = c + spots[i]
		b.on_lit = _ember_lit.bind(braziers, gems, door)
		b.on_out = _ember_gems.bind(braziers, gems)
		add_child(b)
		braziers.append(b)


func _bramble_chest(pos: Vector3, id: String, contents: String, amount: int) -> void:
	_chest(pos, id, contents, amount)
	if brambles_burnt.has(id):
		return
	var br := BrambleScript.new()
	br.main = self
	br.bramble_id = id
	br.position = pos
	add_child(br)


func _ember_gems(braziers: Array, gems: Array) -> int:
	var n := 0
	for b in braziers:
		if b.lit:
			n += 1
	for k in gems.size():
		if is_instance_valid(gems[k]):
			gems[k].material_override = Toon.unshaded(Color(1.0, 0.6, 0.2)) if k < n else Toon.mat(Color(0.25, 0.22, 0.22))
	return n


func _ember_lit(braziers: Array, gems: Array, door: Node3D) -> void:
	if ember_solved:
		return
	var n := _ember_gems(braziers, gems)
	if n < braziers.size():
		hud.show_message("A brazier blazes! (%d / %d)" % [n, braziers.size()], 2.0)
		return
	ember_solved = true
	for b in braziers:
		b.keep_lit()
	save_game()
	play_sfx("pearl")
	shake_camera(0.4)
	hud.show_message("The volcano rumbles... the vault door sinks into the earth!", 3.5)
	var tw := door.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(door, "position:y", door.position.y - 3.6, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(door.queue_free)


func _build_hookspire() -> void:
	var c := HOOK_C
	var isl := _island(c, 14.0, false, "Hookspire")
	grapple = GrappleScript.new()
	grapple.main = self
	add_child(grapple)
	for gs in grapple_spots:
		grapple.add_point(gs[0], gs[1])
	var wood := Color(0.5, 0.33, 0.18)
	var brass := Color(0.95, 0.75, 0.3)
	# A rigger's camp: tent, crates and a rope rack.
	_tent(isl, "bell", Vector3(-5, 1.8, -3), 62.0, Color(0.92, 0.84, 0.66), Color(0.2, 0.45, 0.5))
	for k in 3:
		var bp := Vector3(-8.5 + k * 1.15, 2.35, 3.5)
		Toon.add(isl, Toon.model("crate_frame"), wood.lightened(0.15), bp, Vector3(0, k * 17, 0)).material_override = Toon.mat_surface(wood.lightened(0.15), 4)
		_collider(isl, bp, _box_shape(Vector3(1.0, 1.0, 1.0)))
	for k in 3:
		Toon.add(isl, Toon.torus(0.35, 0.55), Color(0.8, 0.68, 0.45), Vector3(4.5, 2.4 + k * 0.3, -7), Vector3(90, 0, 0))
	_palm(isl, Vector3(9, 0.7, 6))
	_palm(isl, Vector3(-10, 0.7, 7), 6.2)
	_rock(isl, Vector3(7, 1.85, -5), 1.1)
	_sign(isl, Vector3(-2, 1.85, 9.5), "\"Hookspire\"\nThe rigger's Grapple Hook can bite into any brass ring in sight.\nThe Redsail crew took his camp. Send them packing and the hook is yours.")
	# The sea pillars, each with a brass hook ring on a post.
	var prev := c + Vector3(10, 1.85, -6)
	for i in HOOK_PILLARS.size():
		var info: Array = HOOK_PILLARS[i]
		var pc: Vector3 = c + info[0]
		var top: float = info[1]
		var pr: float = info[2]
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.position = pc
		add_child(body)
		var h := top + 6.0
		_terrain(body, Toon.cyl(pr, pr * 1.3, h, 12), ROCK.darkened(0.12 + 0.05 * (i % 2)), Vector3(0, top - h * 0.5, 0))
		_terrain(body, Toon.cyl(pr * 1.02, pr * 1.02, 0.35, 12), GRASS_DARK, Vector3(0, top + 0.05, 0))
		for k in 4:
			var a := k * TAU / 4.0 + i
			Toon.add(body, Toon.box(Vector3(0.35, 2.2, 0.2)), Color(0.25, 0.5, 0.3), Vector3(cos(a) * pr * 1.22, 0.2, sin(a) * pr * 1.22), Vector3(0, -rad_to_deg(a), 8), Vector3.ONE, false)
		var post_off := Vector3.ZERO
		if i == HOOK_PILLARS.size() - 1:
			post_off = Vector3(-1.6, 0, 1.4)
		Toon.add(body, Toon.cyl(0.13, 0.16, 2.6, 6), wood, post_off + Vector3(0, top + 1.3, 0))
		_collider(body, post_off + Vector3(0, top + 1.2, 0), _cyl_shape(0.18, 2.4))
		var ring := Toon.add(body, Toon.torus(0.38, 0.58), brass, post_off + Vector3(0, top + 3.15, 0), Vector3(90, 0, 0))
		ring.material_override = Toon.mat(brass, false)
		var ring_pos: Vector3 = pc + post_off + Vector3(0, top + 3.15, 0)
		var dir := Vector3(prev.x - pc.x, 0, prev.z - pc.z).normalized()
		ring.rotation.y = atan2(dir.x, dir.z)
		var land: Vector3 = pc + post_off + dir * 1.3 + Vector3(0, top + 0.25, 0)
		grapple.add_point(ring_pos, land)
		prev = pc
	var summit: Vector3 = c + HOOK_PILLARS[3][0] + Vector3(0.8, HOOK_PILLARS[3][1] + 0.2, -0.8)
	_chest(summit, "hook_summit", "heart_container", 0)
	_scatter_glass(c + HOOK_PILLARS[1][0], 1.2, 3, HOOK_PILLARS[1][1] + 0.6)
	_build_hold_hatch(isl)
	# The hook chest, chained until the pirates are gone.
	var cpos := c + Vector3(-3, 1.85, 2)
	var guarded := func(): return _hook_pirates_left() > 0
	var ch := _chest(cpos, "grapple", "grapple", 0, guarded)
	add_interactable(cpos, 2.4, "E  Chained chest", func():
		hud.show_message("Chained shut. %d Redsail pirate%s still guard it!" % [_hook_pirates_left(), "" if _hook_pirates_left() == 1 else "s"], 2.5),
		func(): return not ch.opened and guarded.call())
	if not opened_chests.has("grapple"):
		for pp in [Vector3(3, 2.5, 4), Vector3(-6, 2.5, -7), Vector3(6, 2.5, -2)]:
			spawn_pirate(c + pp, c, 10.0)


func _build_fort() -> void:
	var c := FORT_C
	var isl := _island(c, 15.0, false, "Redsail Fort")
	var wood := Color(0.5, 0.33, 0.18)
	var to_home := Vector3(-c.x, 0, -c.z).normalized()
	var gate_a := atan2(to_home.z, to_home.x)
	var wall_r := 10.0
	var n := 40
	for i in n:
		var a := TAU * i / n
		if absf(wrapf(a - gate_a, -PI, PI)) < 0.2:
			continue
		var a2 := TAU * (i + 0.5) / n
		if absf(wrapf(a2 - gate_a, -PI, PI)) < 0.2:
			continue
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.6, 4.0, wall_r * TAU / n + 0.3)
		_collider(isl, Vector3(cos(a2) * wall_r, 3.85, sin(a2) * wall_r), sh, Vector3(0, -rad_to_deg(a2), 0))
		# A run of hewn stakes lashed to two rails.
		var pal := Node3D.new()
		pal.position = Vector3(cos(a2) * wall_r, 1.85, sin(a2) * wall_r)
		pal.rotation.y = -a2
		isl.add_child(pal)
		Toon.part(pal, "pal_a" if i % 2 == 0 else "pal_b", wood.lightened(0.04).darkened(0.05 * (i % 3)), Vector3.ZERO, 4)
		Toon.part(pal, "pal_rails", wood.darkened(0.22), Vector3.ZERO, 4)
		Toon.part(pal, "pal_rope", Color(0.5, 0.38, 0.24), Vector3.ZERO, -1, false)
	var gp := Vector3(cos(gate_a) * wall_r, 1.85, sin(gate_a) * wall_r)
	for side in [-1.0, 1.0]:
		var tp: Vector3 = gp + Vector3(-sin(gate_a), 0, cos(gate_a)) * 2.4 * side
		Toon.add(isl, Toon.cyl(0.45, 0.5, 5.0, 8), wood.darkened(0.1), tp + Vector3(0, 2.5, 0))
		Toon.add(isl, Toon.box(Vector3(1.2, 0.3, 1.2)), Color(0.85, 0.15, 0.15), tp + Vector3(0, 5.1, 0))
	Toon.add(isl, Toon.box(Vector3(0.5, 0.5, 5.4)), wood.darkened(0.1), gp + Vector3(0, 4.6, 0), Vector3(0, -rad_to_deg(gate_a), 0))
	if fort_towers.size() < TOWER_SPOTS.size():
		fort_gate = StaticBody3D.new()
		fort_gate.collision_layer = 1
		fort_gate.position = c + gp
		fort_gate.rotation.y = -gate_a
		add_child(fort_gate)
		var gs := BoxShape3D.new()
		gs.size = Vector3(0.6, 4.2, 4.4)
		var gcs := CollisionShape3D.new()
		gcs.shape = gs
		gcs.position.y = 2.1
		fort_gate.add_child(gcs)
		for k in 6:
			Toon.add(fort_gate, Toon.box(Vector3(0.2, 4.0, 0.55)), wood.lightened(0.05), Vector3(0, 2.0, -1.8 + k * 0.72))
		for y in [1.0, 3.0]:
			Toon.add(fort_gate, Toon.box(Vector3(0.3, 0.3, 4.4)), Color(0.3, 0.3, 0.34), Vector3(0, y, 0))
	_sign(isl, gp * 1.35 + Vector3(2.2, 0, 0), "\"Redsail Fort\"\nKEEP OUT. By order of the Redsail Pirates.\n(The gate only opens once the cannon towers stop guarding it.)")
	# Inside: flag, tent, treasure, and the cage.
	Toon.add(isl, Toon.cyl(0.12, 0.15, 9.0, 8), Color(0.35, 0.22, 0.12), Vector3(0, 6.35, 0))
	Toon.flag(isl, Vector2(3.2, 1.9), Color(0.85, 0.16, 0.14), Vector3(0, 9.7, 0.12), -90.0, Color(0.95, 0.9, 0.78), 1, Color(0.12, 0.1, 0.12), 0.0, 0.25).name = "fort_flag"
	Toon.add(isl, Toon.sphere(0.2, 10, 5), Color(0.86, 0.66, 0.3), Vector3(0, 10.95, 0), Vector3.ZERO, Vector3.ONE, false)
	var tent_p := -to_home * 5.5 + Vector3(0, 1.85, 0) + Vector3(to_home.z, 0, -to_home.x) * 3.0
	_tent(isl, "tent", tent_p, rad_to_deg(atan2(to_home.x, to_home.z)), Color(0.9, 0.82, 0.64), Color(0.76, 0.2, 0.16))
	var ts := BoxShape3D.new()
	ts.size = Vector3(3.0, 2.0, 3.0)
	_collider(isl, tent_p + Vector3(0, 1.0, 0), ts)
	_barrels(isl, [tent_p + Vector3(2.5, 0, 1.0), tent_p + Vector3(2.0, 0, 2.2)])
	_chest(c + tent_p + Vector3(-2.6, 0, -0.5), "fort_chest", "glass", 100)
	var cage_p := c - Vector3(to_home.z, 0, -to_home.x) * 5.0 - to_home * 2.0 + Vector3(0, 1.85, 0)
	_npc("skipper", cage_p, "Skipper Tess", _talk_tess)
	if not fort_freed:
		tess_cage = Node3D.new()
		tess_cage.position = cage_p
		add_child(tess_cage)
		for k in 10:
			var a := TAU * k / 10.0
			Toon.add(tess_cage, Toon.cyl(0.06, 0.06, 2.6, 6), Color(0.3, 0.3, 0.34), Vector3(cos(a) * 1.0, 1.3, sin(a) * 1.0))
		Toon.add(tess_cage, Toon.cyl(1.1, 1.1, 0.15, 14), Color(0.3, 0.3, 0.34), Vector3(0, 2.65, 0))
		Toon.add(tess_cage, Toon.cyl(1.1, 1.1, 0.15, 14), Color(0.3, 0.3, 0.34), Vector3(0, 0.05, 0))
	if not fort_freed:
		for k in 4:
			var a := TAU * k / 4.0 + 0.5
			spawn_pirate(c + Vector3(cos(a) * 5.5, 2.6, sin(a) * 5.5), c, 8.6)
	gallery = GalleryScript.new()
	gallery.main = self
	gallery.centre = c
	add_child(gallery)
	for i in TOWER_SPOTS.size():
		var tid := "tower_%d" % i
		if fort_towers.has(tid):
			continue
		var tw := FortTowerScript.new()
		tw.main = self
		tw.tower_id = tid
		tw.position = c + TOWER_SPOTS[i]
		add_child(tw)


func on_tower_down(tid: String) -> void:
	if fort_towers.has(tid):
		return
	fort_towers.append(tid)
	if fort_towers.size() >= TOWER_SPOTS.size():
		play_sfx("pearl")
		hud.show_message("The last tower falls! Redsail Fort's gate swings open!", 3.5)
		if is_instance_valid(fort_gate):
			var tw := fort_gate.create_tween()
			tw.tween_property(fort_gate, "position:y", fort_gate.position.y - 4.5, 1.5)
			tw.tween_callback(fort_gate.queue_free)
	else:
		hud.show_message("Tower down! %d to go." % (TOWER_SPOTS.size() - fort_towers.size()), 2.5)
	save_game()


func _fort_pirates_left() -> int:
	var left := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == PirateScript:
			var d: Vector3 = e.global_position - FORT_C
			if Vector2(d.x, d.z).length() < 12.0:
				left += 1
	return left


func _talk_tess() -> void:
	if fort_freed:
		if gallery.state != "":
			open_dialog("Skipper Tess", ["The gallery's set up! Hop in your boat and sail out into the bay."])
			return
		var intro := "Fancy some target practice? I've set floating targets all over the bay. You get %d seconds. Golden ones are worth 3!" % int(GalleryScript.LENGTH)
		if gallery_won:
			intro = "Back for more target practice? Your best is %d. I'll pay 2 doubloons a target." % gallery_best
		else:
			intro += " Score %d or more and I'll pay you 200 doubloons." % GalleryScript.GOAL
		open_dialog("Skipper Tess", ["Hold the spyglass to your eye with Z (or d-pad down). Great for spotting treasure glints and far-off isles!", intro],
			["Start the Cannon Gallery", "Gun work", "Maybe later"], func(choice):
				if choice == 0:
					gallery.arm()
				elif choice == 1:
					_tess_gun_work())
		return
	var left := _fort_pirates_left()
	if left > 0:
		open_dialog("Skipper Tess", ["Psst! Over here! The Redsails locked me up when they took my ship.",
			"Deal with the %d pirate%s still prowling the fort and I can slip the lock. Watch out: they parry plain sword swings. Block their slash with your shield, then strike!" % [left, "" if left == 1 else "s"]])
		return
	fort_freed = true
	play_sfx("pearl")
	hud.flash(Color(1, 1, 1, 0.6), 0.8)
	if is_instance_valid(tess_cage):
		var tw := tess_cage.create_tween()
		tw.tween_property(tess_cage, "position:y", tess_cage.position.y + 4.0, 1.0)
		tw.tween_callback(tess_cage.queue_free)
	save_game()
	open_dialog("Skipper Tess", ["You did it! The whole crew, sent packing! I'm free!",
		"I've nothing left but this, my trusty old spyglass. Take it, sailor.",
		"You got the SPYGLASS! Hold Z (or d-pad down) to look through it. It works on land and at sea."])


func _tess_gun_work() -> void:
	var picks: Array = []
	var opts: Array = []
	for g in weapons.ORDER:
		if weapons.owned.has(g) and not weapons.upgraded.has(g):
			var up: Dictionary = weapons.UPGRADES[g]
			picks.append(g)
			opts.append("%s: %s (%d)" % [g, up.name, up.price])
	if picks.is_empty():
		var msg := "Every gun you carry is already tuned up. Bring me something new and I'll see what I can do."
		if weapons.upgraded.size() < weapons.ORDER.size():
			msg = "That's all I can do for the guns you've got. Find more and come back."
		open_dialog("Skipper Tess", [msg])
		return
	opts.append("Never mind")
	open_dialog("Skipper Tess", ["I was a gunsmith before I was a skipper. One proper job per gun, and it'll never shoot the same again."], opts, func(choice):
		if choice >= picks.size():
			return
		var g: String = picks[choice]
		var up: Dictionary = weapons.UPGRADES[g]
		if glass < int(up.price):
			play_sfx("tick")
			open_dialog("Skipper Tess", ["The %s costs %d doubloons. Come back when your purse is heavier." % [up.name, up.price]])
			return
		glass -= int(up.price)
		weapons.upgraded.append(g)
		play_sfx("pearl")
		save_game()
		open_dialog("Skipper Tess", ["There. Your %s now has a %s: %s." % [g, up.name, up.desc]]))


func on_gallery_done(score: int) -> void:
	var msg := "Time's up! You hit %d points." % score
	if score > gallery_best:
		gallery_best = score
		msg += "  New best!"
	if not gallery_won and score >= GalleryScript.GOAL:
		gallery_won = true
		glass += 200
		msg += "\nSkipper Tess pays you 200 doubloons. Fine shooting!"
		play_sfx("pearl")
	elif gallery_won and score > 0:
		glass += score * 2
		msg += "\n+%d doubloons." % (score * 2)
		play_sfx("heart")
	elif score < GalleryScript.GOAL:
		msg += "\nYou need %d to win Tess's prize. Talk to her to try again." % GalleryScript.GOAL
		play_sfx("tick")
	hud.show_message(msg, 5.0)
	save_game()


func on_tidecoil_slain(pos: Vector3) -> void:
	tide_slain = true
	glass += 200
	play_sfx("pearl")
	shake_camera(0.7)
	hud.flash(Color(0.7, 0.9, 1.0, 0.6), 0.8)
	for i in 8:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-5, 5), 0.5, randf_range(-5, 5)), false, true)
	save_game()
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func():
		open_dialog("", ["The Tidecoil sinks into the deep. The Coilwater falls calm.",
			"Among the wreckage you find a second cannon barrel, polished smooth by the serpent's scales.",
			"Your boat now has a TWIN CANNON! It fires two shots at once and reloads faster. (+200 doubloons)"]))


func on_phantom_sunk(pos: Vector3) -> void:
	play_sfx("pearl")
	shake_camera(0.6)
	hud.flash(Color(0.7, 1.0, 0.85, 0.5), 0.6)
	for i in 6:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	spawn_pickup("plank", 3, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	if not phantom_sunk:
		phantom_sunk = true
		glass += 150
		hud.show_message("The Phantom Ship sinks beneath the waves!\n+150 doubloons from its haunted hold!", 4.5)
	else:
		hud.show_message("The Phantom Ship sinks... until next night.", 3.5)
	save_game()


func spawn_divebird(home_pos: Vector3, home_r: float, ground := 1.85) -> Node3D:
	var b := DivebirdScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	b.ground_y = ground
	b.circle_r = rng.randf_range(5.0, 8.0)
	add_child.call_deferred(b)
	_record_spawn(spawn_divebird.bind(home_pos, home_r, ground), b, home_pos)
	return b


func spawn_shellback(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var b := ShellbackScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	add_child.call_deferred(b)
	b.position = pos
	_record_spawn(spawn_shellback.bind(pos, home_pos, home_r), b, pos)
	return b


func _record_spawn(again: Callable, node: Node3D, pos: Vector3) -> void:
	if recording_spawns:
		spawn_records.append({"again": again, "node": node, "pos": pos, "dead_t": 0.0})


func _update_respawns(delta: float) -> void:
	respawn_tick -= delta
	if respawn_tick > 0.0:
		return
	respawn_tick = 2.0
	for r in spawn_records:
		var n = r.node
		var gone: bool = not is_instance_valid(n) or ("dead" in n and n.dead)
		if not gone:
			r.dead_t = 0.0
			continue
		r.dead_t += 2.0
		if r.dead_t >= RESPAWN_TIME and player.global_position.distance_to(r.pos) > 60.0:
			r.node = r.again.call()
			r.dead_t = 0.0


func enemy_drop(pos: Vector3, size: float) -> void:
	if has_bombs and bombs < bomb_cap() and rng.randf() < 0.15:
		spawn_pickup("bomb", 3, pos, true)
		return
	if size >= 2.0:
		for i in 3:
			spawn_pickup("glass", 20, pos, true)
		spawn_pickup("heart", 1, pos, true)
		return
	if player.health < player.max_health and rng.randf() < 0.35:
		spawn_pickup("heart", 1, pos, true)
	else:
		spawn_pickup("glass", 5 if rng.randf() < 0.3 else 1, pos, true)
		if size > 1.2:
			spawn_pickup("glass", 5, pos, true)


func spawn_burst(pos: Vector3, color: Color, count: int, size: float) -> void:
	FX.burst(self, pos, color, count, size)


# ---------------------------------------------------------------- game rules

func collect(p: Node) -> void:
	match p.kind:
		"glass":
			glass += p.value * (2 if moon_charm else 1)
			play_sfx("chime")
		"bomb":
			bombs = mini(bombs + p.value, bomb_cap())
			play_sfx("chime")
		"heart":
			player.heal(2)
			play_sfx("heart")
		"plank":
			planks = mini(planks + p.value, PLANK_CAP)
			play_sfx("chime")
			hud.show_message("+%d plank%s  (%d)" % [p.value, "" if p.value == 1 else "s", planks], 1.5)
		"bottle":
			bottles.append(p.pearl_id)
			play_sfx("pearl")
			if bottles.size() >= BOTTLES_TOTAL:
				hud.show_message("All 5 bottled letters found!\nBring them to Pell on Home Isle.", 4.0)
			else:
				hud.show_message("A message in a bottle!  (%d / %d)\nPell the Trader might want this." % [bottles.size(), BOTTLES_TOTAL], 3.5)
			save_game()
		"feather":
			feathers.append(p.pearl_id)
			play_sfx("chime")
			spawn_burst(p.global_position, Color(0.85, 0.95, 1.0), 16, 0.12)
			var hint := "" if feathers_known else "\nOld Wren on Breezy Isle collects these."
			hud.show_message("Sky Feather!  (%d / %d)%s" % [feathers.size(), FEATHER_SPOTS.size(), hint], 3.0)
			save_game()
		"pearl":
			pearls += 1
			collected_pearls.append(p.pearl_id)
			play_sfx("pearl")
			hud.flash(Color(1, 1, 1, 0.7), 1.0)
			spawn_burst(p.global_position, Color(0.8, 0.93, 1.0), 40, 0.18)
			if pearls >= PEARLS_TOTAL:
				hud.show_message("All three Lodestones are yours!\nBut a dark storm gathers far to the NORTH...", 6.0)
				_spawn_storm_isle()
				shake_camera(0.6)
			elif pearls == 1 and not has_conch:
				hud.show_message("You found a Lodestone!  (1 / %d)\nCaptain Brine has something for you back on Home Isle." % PEARLS_TOTAL, 5.0)
			else:
				hud.show_message("You found a Lodestone!  (%d / %d)" % [pearls, PEARLS_TOTAL], 4.0)
			save_game()


func on_player_hurt() -> void:
	hud.flash(Color(1, 0.1, 0.1, 0.35), 0.3)
	play_sfx("hurt")


func player_died() -> void:
	if died_timer >= 0.0:
		return
	if tonics > 0 and player.global_position.y > -20.0:
		tonics -= 1
		player.health = player.max_health
		player.invuln = 2.0
		play_sfx("heart")
		hud.flash(Color(1.0, 0.75, 0.85, 0.8), 0.8)
		spawn_burst(player.global_position + Vector3.UP, Color(1.0, 0.6, 0.75), 30, 0.2)
		hud.show_message("Your Revive Tonic kicks in! Health restored.%s" % ("" if tonics > 0 else "\nBuy another from Pell."), 3.0)
		save_game()
		return
	died_timer = 2.2
	player.controls_enabled = false
	hud.show_message("You were knocked out...", 2.0)


func _respawn() -> void:
	if gallery and gallery.state != "":
		gallery.cancel("")
	if player.in_boat:
		_leave_boat()
	in_cave = false
	if grapple:
		grapple.cancel()
	player.respawn(HOME_SPAWN)
	boat.clear_damage()
	if cargo.active():
		cargo_rolls += 1
		cargo.cancel()
	boat.global_position = BOAT_DOCK
	boat.heading = -PI / 2.0
	boat.speed = 0.0
	player.controls_enabled = true
	cam_rig.yaw = 0.0
	cam_rig.snap()
	hud.flash(Color(1, 1, 1, 1), 1.0)
	hud.show_message("Back on Home Isle. Health restored!", 3.0)


func _board_boat() -> void:
	player.in_boat = true
	player.velocity = Vector3.ZERO
	boat.occupied = true
	player.reparent(boat.visual, false)
	player.position = Vector3(0, 0.62 + 0.28, 2.35)
	player.rotation = Vector3.ZERO
	player.visual.rotation = Vector3.ZERO
	player.visual.visible = true
	player.leg_l.rotation.x = 0.0
	player.leg_r.rotation.x = 0.0
	player.arm_r.rotation = Vector3(1.0, 0, 0.2)
	cam_rig.target = boat
	cam_rig.distance = 17.0
	cam_rig.height = 3.2
	cam_rig.auto_follow_heading = true
	play_sfx("pop")


func _leave_boat() -> void:
	var out: Vector3 = boat.global_position + boat.forward() * 4.6 + Vector3.UP * 1.5
	player.reparent(self, false)
	player.global_position = out
	player.rotation = Vector3.ZERO
	player.in_boat = false
	player.facing = boat.forward()
	player.velocity = Vector3.ZERO
	boat.occupied = false
	boat.anchored = true
	cam_rig.target = player
	cam_rig.distance = 9.0
	cam_rig.height = 1.6
	cam_rig.auto_follow_heading = false


func _update_wind(delta: float) -> void:
	wind_timer -= delta
	if wind_timer <= 0.0:
		wind_timer = rng.randf_range(70.0, 130.0)
		wind_target = wind_angle + rng.randf_range(0.5, 1.3) * (1.0 if rng.randf() < 0.5 else -1.0)
	wind_angle = move_toward(wind_angle, wind_target, 0.03 * delta)
	wind_dir = Vector3(sin(wind_angle), 0, cos(wind_angle))
	wind_strength = 0.85 + 0.15 * sin(time * 0.11) * sin(time * 0.037 + 1.3)


func _process(delta: float) -> void:
	time += delta
	_update_weather(delta)
	_update_atmosphere(delta)
	_update_music(delta)
	_update_lock()
	cam_rig.zooming = fort_freed and state == "play" and not hud.dialog_panel.visible and not hud.map_open \
		and player.health > 0 and Input.is_action_pressed("spyglass")
	if player.in_boat:
		player.visual.visible = cam_rig.zoom <= 0.2
	if (cam_rig.zoom > 0.3) != vr_zoomed:
		vr_zoomed = cam_rig.zoom > 0.3
		var k := 4.0 if vr_zoomed else 1.0
		for n in get_tree().get_nodes_in_group("vr"):
			n.visibility_range_end = n.get_meta("vr") * k
	if state == "play":
		_update_raid(delta)
		_update_respawns(delta)
		_update_visited(delta)
	var fade_at: Vector3 = player.global_position
	if player.in_boat or state == "title" or cam_rig.cam == null:
		fade_at = cam_rig.global_position
	RenderingServer.global_shader_parameter_set("player_pos", fade_at)
	if state == "play":
		_update_race(delta)
		_update_sloops(delta)
		_update_wanted()
		if boom_fire > 0.0:
			boom_fire = maxf(boom_fire - delta, 0.0)
	ocean_mat.set_shader_parameter("t", time)
	ring_mat.set_shader_parameter("t", time)
	if is_instance_valid(squall):
		squall_vec = Vector4(squall.global_position.x, squall.global_position.z, squall.radius, squall.strength)
	else:
		squall_vec.w = 0.0
	ocean_mat.set_shader_parameter("squall", squall_vec)
	ring_mat.set_shader_parameter("squall", squall_vec)
	for rm in island_rings:
		rm.set_shader_parameter("t", time)
	for fm in foam_mats:
		fm.set_shader_parameter("t", time)
		fm.set_shader_parameter("squall", squall_vec)
	var focus: Vector3 = cam_rig.global_position
	ocean.global_position = Vector3(snappedf(focus.x, 8.0), 0, snappedf(focus.z, 8.0))
	wind_fx.global_position = focus - wind_dir * 12.0 + Vector3.UP * 2.0
	wind_cooldown = maxf(wind_cooldown - delta, 0.0)
	_update_wind(delta)
	cam_rig.aiming = player.aiming and not player.in_boat
	if player.in_boat:
		boat.aim_cannon(cam_rig.yaw)
	cannon_cooldown = maxf(cannon_cooldown - delta, 0.0)
	for room in [dungeon, vault, hold]:
		if room.visible != in_cave:
			room.visible = in_cave
	for hub in windmill_blades:
		hub.rotation.z += delta * (0.6 + 1.6 * absf(wind_dir.dot(Vector3(0, 0, -1))))

	for c in clouds:
		c.position += wind_dir * 3.0 * delta
		var off := c.position - Vector3(focus.x, c.position.y, focus.z)
		if off.length() > 450.0:
			c.position -= off * 1.9
	for b in birds:
		var ang: float = b.phase + time * b.speed
		var n: Node3D = b.node
		n.position = b.center + Vector3(cos(ang) * b.r, b.h + sin(time * 0.7 + b.phase) * 1.5, sin(ang) * b.r)
		var tangent := Vector3(-sin(ang), 0, cos(ang)) * signf(b.speed)
		n.look_at(n.position + tangent, Vector3.UP)
		n.rotate_object_local(Vector3.FORWARD, 0.3 * signf(b.speed))
		var flap := sin(time * 9.0 + b.phase) * 0.6
		b.wings[0].rotation.z = flap
		b.wings[1].rotation.z = -flap

	if died_timer >= 0.0:
		died_timer -= delta
		if died_timer < 0.0:
			_respawn()
	_update_hull(delta)

	if state == "dialog" and hud.dialog_open:
		var adv := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept")
		var mv := 0
		if Input.is_action_just_pressed("move_back"):
			mv = 1
		elif Input.is_action_just_pressed("move_forward"):
			mv = -1
		if adv or mv != 0:
			hud.dialog_input(adv, mv)
	if storm_clouds.size() > 0:
		lightning_timer -= delta
		var near := player.global_position.distance_to(STORM_CENTER) < 140.0
		if lightning_timer <= 0.0:
			lightning_timer = rng.randf_range(3.0, 7.0)
			if near:
				hud.flash(Color(0.85, 0.9, 1.0, 0.45), 0.25)
				play_sfx("thunder")
	if state == "play" or state == "fish":
		playtime += delta
		autosave_timer -= delta
		if autosave_timer <= 0.0:
			autosave_timer = 30.0
			save_game()
	_update_phantom()
	if state == "play" and Input.is_action_just_pressed("map") and in_cave:
		hud.show_message("No sea chart down here!", 1.5)
	elif state == "play" and Input.is_action_just_pressed("map"):
		hud.map_open = not hud.map_open
		play_sfx("tick")
	if state != "play":
		hud.map_open = false
	if state == "play" and died_timer < 0.0:
		_update_interaction()
		if player.in_boat:
			cam_rig.follow_heading = boat.heading
	elif state != "dialog" and state != "fish":
		hud.set_prompt("")


func _update_interaction() -> void:
	var prompt := ""
	if Engine.get_process_frames() == dialog_closed_frame:
		return
	if player.in_boat:
		prompt = "E  Leave boat      R  %s      Click  Fire swivel gun" % ("Weigh anchor" if boat.anchored else "Drop anchor")
		if chain_shot > 0 or fire_shot > 0:
			prompt += "      B  Shot"
		if Input.is_action_just_pressed("ammo"):
			cycle_ammo()
		if has_conch:
			prompt += "      T  Tide Conch"
			if Input.is_action_just_pressed("warp"):
				if cargo.active():
					hud.show_message("The conch's tide won't carry a loaded hold. Sail the cargo there yourself!", 2.5)
				else:
					_open_conch()
					return
		var spot = null
		for sv in get_tree().get_nodes_in_group("salvage"):
			var dd: Vector3 = sv.global_position - boat.global_position
			if Vector2(dd.x, dd.z).length() < 5.5:
				spot = sv
		if spot != null:
			prompt = "E  Haul up sunken treasure!"
		var ship = null
		for ms in get_tree().get_nodes_in_group("merchants"):
			var md: Vector3 = ms.global_position - boat.global_position
			if Vector2(md.x, md.z).length() < 11.0 and ms.can_hail():
				ship = ms
		if ship != null:
			prompt = "E  Hail the merchant"
		var maw = null
		if is_instance_valid(flagship) and flagship.can_board():
			var fd: Vector3 = flagship.global_position - boat.global_position
			if Vector2(fd.x, fd.z).length() < 16.0:
				maw = flagship
				prompt = "E  Board the Crimson Maw"
		if Input.is_action_just_pressed("interact") and maw != null:
			maw.board()
		elif Input.is_action_just_pressed("interact") and ship != null:
			ship.hail()
		elif Input.is_action_just_pressed("interact") and spot != null:
			boat.speed = 0.0
			spot.haul()
		elif Input.is_action_just_pressed("interact"):
			_leave_boat()
		elif Input.is_action_just_pressed("attack") and cannon_cooldown <= 0.0:
			_fire_cannon()
		elif Input.is_action_just_pressed("anchor"):
			boat.toggle_anchor()
	else:
		var best = null
		var best_d := 999.0
		for it in interactables:
			if it.has("valid") and not it.valid.call():
				continue
			var d: float = player.global_position.distance_to(it.pos)
			if d < it.r and d < best_d:
				best = it
				best_d = d
		if Input.is_action_just_pressed("grapple") and has_grapple and grapple != null:
			if not grapple.fire() and not grapple.busy():
				hud.show_message("No brass ring in sight to hook onto.", 1.5)
		if grapple != null and grapple.target != null and best == null:
			prompt = "X  Grapple"
		if Input.is_action_just_pressed("boomerang") and has_boomerang and boomerang_node == null and not player.swimming and player.input_lock <= 0.0:
			_throw_boomerang()
		if Input.is_action_just_pressed("lock"):
			if lock_target != null:
				set_lock(null)
			else:
				set_lock(_find_lock_target())
		if Input.is_action_just_pressed("bomb") and has_bombs and not player.swimming and player.input_lock <= 0.0:
			if bombs <= 0:
				hud.show_message("Out of bombs! Pell sells more, and foes sometimes drop them.", 2.5)
			elif get_tree().get_nodes_in_group("bombs").size() < 3:
				_throw_bomb()
		if counter_target() != null:
			prompt = "Click / J  Counter!"
		elif best != null:
			prompt = best.prompt
			if Input.is_action_just_pressed("interact"):
				best.action.call()
		elif player.global_position.distance_to(boat.global_position) < 5.0:
			prompt = "E  Board boat"
			if Input.is_action_just_pressed("interact"):
				_board_boat()
	hud.set_prompt(prompt)


func counter_target() -> Node3D:
	if player.in_boat or player.swimming or state != "play":
		return null
	var best: Node3D = null
	var best_d := 999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.has_method("counter_window") or not e.counter_window():
			continue
		var d: Vector3 = e.global_position - player.global_position
		if absf(d.y) > 2.0:
			continue
		d.y = 0.0
		var sz: float = float(e.get("size")) if e.get("size") != null else 1.0
		if d.length() < 3.6 + sz * 0.6 and d.length() < best_d:
			best = e
			best_d = d.length()
	return best


func _find_lock_target() -> Node3D:
	var fwd := Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
	var best: Node3D = null
	var best_score := -INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if "dead" in e and e.dead:
			continue
		var d: Vector3 = e.global_position - player.global_position
		var dist := Vector2(d.x, d.z).length()
		if dist > 16.0 or absf(d.y) > 10.0:
			continue
		var facing_score := fwd.dot(Vector3(d.x, 0, d.z).normalized()) if dist > 0.1 else 1.0
		var score := facing_score * 2.0 - dist / 16.0
		if score > best_score:
			best_score = score
			best = e
	if best == null:
		play_sfx("tick")
	return best


func set_lock(t: Node3D) -> void:
	lock_target = t
	cam_rig.lock_target = t
	if t != null:
		play_sfx("tick")


func _update_lock() -> void:
	if lock_target == null:
		return
	var ok: bool = is_instance_valid(lock_target) and not ("dead" in lock_target and lock_target.dead) \
		and lock_target.is_inside_tree() and state == "play" and not player.in_boat and player.health > 0
	if ok:
		var d: Vector3 = lock_target.global_position - player.global_position
		ok = Vector2(d.x, d.z).length() < 24.0
	if not ok:
		set_lock(null)


func bomb_cap() -> int:
	return 20 if big_bag else 10


func _throw_bomb() -> void:
	bombs -= 1
	var fwd := Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
	player.facing = fwd
	var b := BombScript.new()
	b.main = self
	b.add_to_group("bombs")
	add_child(b)
	b.global_position = player.global_position + Vector3.UP * 1.4 + fwd * 0.7
	var flat := Vector3(player.velocity.x, 0, player.velocity.z) * 0.4
	b.velocity = fwd * 7.0 + Vector3.UP * 5.0 + flat
	play_sfx("whirr")


func on_hawk_defeated() -> void:
	sky_cleared = true
	glass += 200
	sky.on_hawk_defeated()
	play_sfx("pearl")
	hud.flash(Color(1, 1, 1, 0.7), 1.0)
	hud.show_message("The Thunderhawk is defeated!\n+200 doubloons. A treasure chest appears at the shrine.", 5.0)
	save_game()


func on_rock_blasted(r: Node) -> void:
	rocks_broken.append(r.rock_id)
	for spot in ROCK_SPOTS:
		if spot.id == r.rock_id:
			_chest(spot.pos, "rock_" + spot.id, spot.contents, spot.amount)
	hud.show_message("The boulder shatters! Something was hidden underneath.", 3.0)
	save_game()


func _throw_boomerang() -> void:
	var fwd := Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
	var from := player.global_position + Vector3.UP * 1.1
	var aim := from + fwd * 15.0
	var best_score := 0.0
	var best_node: Node3D = null
	var best_off := 0.0
	var cands: Array = get_tree().get_nodes_in_group("hittable") + get_tree().get_nodes_in_group("pickups")
	for n in cands:
		var off: float = float(n.get_meta("hit_offset", 0.6 * n.size)) if n.has_method("hit") else 0.3
		var pos: Vector3 = n.global_position + Vector3.UP * off
		var d := pos - from
		var flat := Vector3(d.x, 0, d.z)
		var dist := flat.length()
		if dist < 1.5 or dist > BoomerangScript.RANGE or d.length() > BoomerangScript.RANGE + 2.0:
			continue
		var dot := fwd.dot(flat / dist)
		if dot < 0.88:
			continue
		var bonus := 0.0
		if n is TargetScript or n.is_in_group("enemies"):
			bonus = 0.6
		elif not n.has_method("hit"):
			bonus = 0.3
		var score := (dot - 0.88) / 0.12 * 2.0 - dist / BoomerangScript.RANGE * 0.5 + bonus
		if score > best_score:
			best_score = score
			aim = pos
			best_node = n
			best_off = off
	player.facing = Vector3(aim.x - from.x, 0, aim.z - from.z).normalized()
	boomerang_node = BoomerangScript.new()
	boomerang_node.main = self
	add_child(boomerang_node)
	boomerang_node.launch(from, aim, best_node, best_off)


func boomerang_returned() -> void:
	boomerang_node = null


func add_interactable(pos: Vector3, r: float, prompt: String, action: Callable, valid := Callable()) -> void:
	var it := {"pos": pos, "r": r, "prompt": prompt, "action": action}
	if valid.is_valid():
		it["valid"] = valid
	interactables.append(it)


func open_dialog(speaker: String, pages: Array, options: Array = [], callback := Callable()) -> void:
	state = "dialog"
	player.controls_enabled = false
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	hud.set_prompt("")
	hud.open_dialog(speaker, pages, options, func(choice):
		state = "play"
		player.controls_enabled = true
		player.input_lock = 0.2
		dialog_closed_frame = Engine.get_process_frames()
		if callback.is_valid():
			callback.call(choice))


func _barrels(body: StaticBody3D, positions: Array) -> void:
	for pos in positions:
		var b := BarrelScript.new()
		b.main = self
		b.position = body.to_global(pos)
		add_child(b)


func _build_reach() -> void:
	# Wreckers' Reach: a salvage camp built around a beached hulk, far to the north, east of Storm Isle.
	var c := REACH_POS
	var isl := _island(c, 16.0, false, "Wreckers' Reach")
	var timber := Color(0.38, 0.28, 0.2)
	var old_wood := Color(0.46, 0.4, 0.33)
	# The hulk: a keel and ribs arching out of the sand.
	var hulk := Node3D.new()
	hulk.position = Vector3(-2.0, 1.85, -1.0)
	hulk.rotation.y = 0.5
	isl.add_child(hulk)
	Toon.add(hulk, Toon.box(Vector3(0.5, 0.5, 11.0)), timber.darkened(0.2), Vector3(0, 0.1, 0), Vector3(4, 0, 0))
	for k in 8:
		var rz := -4.5 + k * 1.3
		var rr := 2.3 - absf(rz) * 0.18
		var rib := Toon.add(hulk, Toon.torus(rr - 0.14, rr, 16, 4), old_wood.darkened(k * 0.02), Vector3(0, -0.2, rz), Vector3(0, 90, 90 + k * 2), Vector3(1, 1, 0.7))
		rib.scale = Vector3(1, 1, 1)
	for k in 5:
		Toon.add(hulk, Toon.box(Vector3(0.08, 0.3, 5.0)), old_wood, Vector3(1.85 - k * 0.05, 0.6 + k * 0.32, -1.6), Vector3(0, 0, -50 + k * 8))
	Toon.add(hulk, Toon.cyl(0.14, 0.2, 6.5, 7), timber, Vector3(-1.2, 1.9, 2.2), Vector3(30, 0, 25))
	_collider(isl, Vector3(-2.0, 2.6, -1.0), _box_shape(Vector3(0.6, 1.6, 9.0)), Vector3(0, rad_to_deg(0.5), 0))
	# Stilt shacks at the shore.
	for sh in [[Vector3(9.5, 0, -6.5), -40.0], [Vector3(-10.5, 0, 5.0), 120.0]]:
		var f := Node3D.new()
		f.position = sh[0] + Vector3(0, 2.4, 0)
		f.rotation_degrees.y = sh[1]
		isl.add_child(f)
		Toon.part(f, "sh_posts", timber.darkened(0.15), Vector3.ZERO, 4)
		Toon.part(f, "sh_deck", Color(0.56, 0.44, 0.31), Vector3.ZERO, 4)
		Toon.add(f, Toon.box(Vector3(2.5, 2.0, 2.1)), Color(0.12, 0.09, 0.07), Vector3(0, 1.1, 0), Vector3.ZERO, Vector3.ONE, false)
		Toon.part(f, "sh_wall_a", Color(0.5, 0.38, 0.27), Vector3.ZERO, 4)
		Toon.part(f, "sh_wall_b", Color(0.42, 0.33, 0.25), Vector3.ZERO, 4)
		Toon.part(f, "sh_roof_a", Color(0.26, 0.42, 0.42))
		Toon.part(f, "sh_roof_b", Color(0.62, 0.36, 0.24))
		Toon.add(f, Toon.box(Vector3(0.72, 1.45, 0.05)), Color(0.1, 0.08, 0.07), Vector3(0.4, 0.84, 1.17), Vector3.ZERO, Vector3.ONE, false)
		for fr in [[Vector3(0.1, 1.55, 0.08), Vector3(0.0, 0.87, 1.19)], [Vector3(0.1, 1.55, 0.08), Vector3(0.8, 0.87, 1.19)], [Vector3(0.96, 0.1, 0.08), Vector3(0.4, 1.62, 1.19)]]:
			Toon.add(f, Toon.box(fr[0]), Color(0.66, 0.52, 0.36), fr[1])
		Toon.add(f, Toon.model("lantern_frame"), Color(0.2, 0.2, 0.22), Vector3(-0.85, 1.55, 1.34), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(f, Toon.model("lantern_glass"), Color(1.0, 0.7, 0.3), Vector3(-0.85, 1.55, 1.34), Vector3.ZERO, Vector3.ONE, false).material_override = Toon.unshaded(Color(1.0, 0.8, 0.42))
		_collider(isl, sh[0] + Vector3(0, 3.5, 0), _box_shape(Vector3(2.6, 2.0, 2.6)))
	# A salvage crane with a net of loot hanging off it.
	var crane := Vector3(5.5, 1.85, 4.5)
	Toon.add(isl, Toon.cyl(0.18, 0.24, 5.0, 7), timber, crane + Vector3(0, 2.5, 0))
	Toon.add(isl, Toon.box(Vector3(0.16, 0.16, 4.2)), timber, crane + Vector3(0, 4.8, -1.5), Vector3(-12, 0, 0))
	Toon.add(isl, Toon.cyl(0.02, 0.02, 2.2, 4), Color(0.7, 0.62, 0.45), crane + Vector3(0, 4.0, -3.4))
	Toon.add(isl, Toon.sphere(0.6, 7, 4), Color(0.35, 0.33, 0.25), crane + Vector3(0, 2.7, -3.4), Vector3.ZERO, Vector3(1, 0.85, 1))
	_collider(isl, crane + Vector3(0, 2.5, 0), _cyl_shape(0.25, 5.0))
	for cp in [Vector3(-6, 1.85, -7), Vector3(-5, 1.85, -8), Vector3(3, 1.85, 8), Vector3(7.5, 1.85, 0.5)]:
		Toon.add(isl, Toon.model("crate_frame"), old_wood, cp + Vector3(0, 0.45, 0), Vector3(0, rng.randf() * 90, 0), Vector3.ONE * 0.9).material_override = Toon.mat_surface(Color(0.55, 0.42, 0.29), 4)
		_collider(isl, cp + Vector3(0, 0.45, 0), _box_shape(Vector3(0.9, 0.9, 0.9)))
	Toon.add(isl, Toon.torus(0.15, 0.4), Color(0.7, 0.62, 0.45), Vector3(-4.0, 1.9, -6.0), Vector3.ZERO, Vector3(1, 0.5, 1))
	_barrels(isl, [Vector3(4, 1.85, -7.5), Vector3(-7.5, 1.85, 2.5)])
	_palm(isl, Vector3(-11, 0.7, -6), 5.0)
	_palm(isl, Vector3(11.5, 0.7, 6), 5.5)
	_sign(isl, Vector3(1.5, 1.85, 12.0), "\"Wreckers' Reach\"\nWhat the sea takes, we keep.\nTrespassers get a lead welcome.")
	_npc("wright", c + Vector3(1.5, 1.85, 1.5), "Tamsin the Shipwright", _talk_tamsin)
	_trade_board(isl, Vector3(-3.0, 1.85, 9.5), "Wreckers' Reach", func(): return reach_cleared)
	if not reach_cleared:
		var spots := [Vector3(6, 3, -3), Vector3(-6, 3, 7), Vector3(-8, 3, -3), Vector3(2, 3, 8), Vector3(8, 3, 3)]
		wreckers_left = spots.size()
		for sp in spots:
			var m := MusketeerScript.new()
			m.main = self
			m.home = c + Vector3(0, 1.85, 0)
			m.home_radius = 16.0 * 0.68
			m.on_down = _wrecker_down
			m.position = c + sp
			add_child(m)


func _wrecker_down() -> void:
	wreckers_left -= 1
	if wreckers_left > 0:
		hud.show_message("Wreckers left: %d" % wreckers_left, 1.6)
		return
	reach_cleared = true
	glass += 120
	planks = mini(planks + 5, PLANK_CAP)
	play_sfx("pearl")
	hud.show_message("Wreckers' Reach is free!\nTamsin pays you 120 doubloons and 5 planks. Her shop is open.", 4.5)
	save_game()


func _talk_tamsin() -> void:
	if not reach_cleared:
		open_dialog("Tamsin the Shipwright", ["Psst! Down here, behind the hulk!",
			"Wreckers took my yard. Five of them, with long muskets. Watch for the red glint when they take aim, then get out of the way.",
			"Or raise your shield. Run them off and you'll never pay full price for a plank again."])
		return
	var options: Array = []
	var actions: Array = []
	if planks < PLANK_CAP:
		options.append("Bundle of 5 planks  (12 doubloons, you have %d / %d)" % [planks, PLANK_CAP])
		actions.append("planks")
	if fire_shot < AMMO_CAP:
		options.append("5 fire shot  (45 doubloons, you have %d / %d)" % [fire_shot, AMMO_CAP])
		actions.append("fire")
	if not ironbound:
		options.append("Ironbound Hull  (200 doubloons): leaks half as fast")
		actions.append("iron")
	if not has_jib:
		options.append("Jib Sail  (120 doubloons): turns much sharper")
		actions.append("jib")
	if not has_pump:
		options.append("Bilge Pump  (100 doubloons): slower leaks, drains fast")
		actions.append("pump")
	if not deep_hold:
		options.append("Deep Hold  (150 doubloons): cargo pays more, no drag")
		actions.append("hold")
	if not has_deckhand:
		options.append("Hire Ollie as deckhand  (%d doubloons): patches holes for you" % DECKHAND_PRICE)
		actions.append("crew")
	options.append("Just looking")
	actions.append("")
	open_dialog("Tamsin the Shipwright", ["Every hull leaks eventually. Mine just leak slower. What'll it be?"], options, func(i: int):
		var act: String = actions[i] if i >= 0 and i < actions.size() else ""
		if act == "planks":
			_buy(12, func():
				planks = mini(planks + 5, PLANK_CAP)
				hud.show_message("Planks: %d. Hold H in the boat to patch a hole." % planks, 3.0), "Tamsin the Shipwright")
		elif act == "fire":
			_buy(45, func():
				fire_shot = mini(fire_shot + 5, AMMO_CAP)
				hud.show_message("Fire shot: %d. In the boat, press B to load it.\nIt sets ships burning." % fire_shot, 3.5), "Tamsin the Shipwright")
		elif act == "crew":
			_buy(DECKHAND_PRICE, func():
				has_deckhand = true
				boat.set_deckhand(true)
				hud.show_message("OLLIE joins your crew!\nWhen you're holed he nails planks over the holes himself,\nand bails when the planks run out.", 5.0), "Tamsin the Shipwright")
		elif act == "jib":
			_buy(120, func():
				has_jib = true
				boat.set_jib(true)
				hud.show_message("JIB SAIL rigged!\nYour boat turns much sharper now.", 4.0), "Tamsin the Shipwright")
		elif act == "pump":
			_buy(100, func():
				has_pump = true
				boat.pump = true
				hud.show_message("BILGE PUMP fitted!\nHoles leak slower and the hold drains twice as fast.", 4.0), "Tamsin the Shipwright")
		elif act == "hold":
			_buy(150, func():
				deep_hold = true
				hud.show_message("DEEP HOLD built!\nCargo contracts pay more, and a full hold no longer slows you.", 4.0), "Tamsin the Shipwright")
		elif act == "iron":
			_buy(200, func():
				ironbound = true
				boat.ironbound = true
				hud.show_message("IRONBOUND HULL fitted!\nHoles now leak half as fast.", 4.0), "Tamsin the Shipwright"))


func _npc(style: String, pos: Vector3, npc_name: String, talk: Callable) -> void:
	var n := NpcScript.new()
	n.main = self
	n.style = style
	n.position = pos
	add_child(n)
	add_interactable(pos, 2.8, "E  Talk to " + npc_name, talk)


func _chest(pos: Vector3, id: String, contents: String, amount: int, locked := Callable()) -> Node3D:
	var c := ChestScript.new()
	c.main = self
	c.chest_id = id
	c.contents = contents
	c.amount = amount
	c.opened = opened_chests.has(id)
	c.position = pos
	c.rotation.y = rng.randf() * TAU
	add_child(c)
	add_interactable(pos, 2.4, "E  Open chest", c.open, func(): return not c.opened and not (locked.is_valid() and locked.call()))
	return c


func on_salvaged(sv: Node) -> void:
	salvaged.append(sv.salvage_id)
	glass += sv.amount
	play_sfx("pearl")
	hud.show_message("Sunken treasure! +%d doubloons" % sv.amount, 3.0)
	save_game()


func on_chest_opened(c: Node) -> void:
	opened_chests.append(c.chest_id)
	play_sfx("pearl")
	spawn_burst(c.global_position + Vector3.UP, Color(1, 0.9, 0.4), 30, 0.12)
	if c.contents == "vault_key":
		vault_key = true
		hud.show_message("You got the Vault Key!\nIt opens the locked door past the pit.", 3.5)
	elif c.contents == "big_bomb_bag":
		big_bag = true
		bombs = bomb_cap()
		hud.flash(Color(1, 1, 1, 0.6), 0.8)
		open_dialog("", ["You got the BIG BOMB BAG!",
			"You can now carry 20 bombs, and it came already full!"])
	elif c.contents == "small_key":
		has_small_key = true
		hud.show_message("You got a Small Key!\nIt opens a locked door in this cave.", 3.5)
	elif c.contents == "boomerang":
		has_boomerang = true
		hud.flash(Color(1, 1, 1, 0.6), 0.8)
		open_dialog("", ["You got the GALE BOOMERANG!",
			"Press Q (or right-click) to throw it. It flies toward whatever you're looking at, then comes back.",
			"It stuns foes, snatches doubloons from afar and can strike targets far out of sword reach!"])
	elif c.contents == "hold_key":
		hold_key = true
		hud.show_message("You got the Rigger's Key!\nIt opens the locked door in this hold.", 3.5)
	elif c.contents == "grapple":
		has_grapple = true
		if is_instance_valid(hold_lid):
			var lt := hold_lid.create_tween()
			lt.tween_property(hold_lid, "rotation_degrees:x", -110.0, 0.8).set_trans(Tween.TRANS_BACK)
		hud.flash(Color(1, 1, 1, 0.6), 0.8)
		open_dialog("", ["You got the GRAPPLE HOOK!",
			"Look toward a brass ring and press X (or d-pad left) to fire it. The hook bites and reels you right up!",
			"Those sea pillars beside Hookspire are dotted with rings. Something is waiting at the top...",
			"And the pirates' trapdoor has swung open. Rigger's Hold lies below!"])
	elif c.contents == "ember_hat":
		if not hats_owned.has("Ember Circlet"):
			hats_owned.append("Ember Circlet")
		hat = "Ember Circlet"
		apply_hat()
		hud.show_message("You found the EMBER CIRCLET!\nA crown of little flames. Change hats at Pell's shop.", 4.0)
	elif c.contents == "heart_container":
		heart_upgrades += 1
		player.max_health += 2
		player.health = player.max_health
		hud.show_message("You found a Vigor Charm!\nYour health grows.", 4.0)
	else:
		glass += c.amount
		hud.show_message("You found %d doubloons!" % c.amount, 3.0)
	save_game()


func _update_raid(delta: float) -> void:
	raid_tick -= delta
	if raid_tick > 0.0:
		return
	raid_tick = 0.5
	if raid_done or pearls < 2 or boss_defeated:
		return
	var d := Vector2(player.global_position.x, player.global_position.z).length()
	if raid_state == "":
		if d < 22.0 and not player.in_boat and player.global_position.y < 10.0 and not in_cave:
			_start_raid()
		return
	raid_nodes = raid_nodes.filter(func(n): return is_instance_valid(n) and not n.dead)
	if raid_nodes.is_empty():
		_end_raid()


func _start_raid() -> void:
	raid_state = "on"
	raid_nodes.clear()
	play_sfx("boom")
	shake_camera(0.5)
	hud.flash(Color(1.0, 0.5, 0.3, 0.4), 0.6)
	for k in 2:
		var a := PI * k + 0.4
		var p := Vector3(cos(a) * 9.0, 3.0, sin(a) * 9.0)
		var pr := PirateScript.new()
		pr.main = self
		pr.home = Vector3.ZERO
		pr.home_radius = 13.0
		pr.position = p
		add_child(pr)
		raid_nodes.append(pr)
	for k in 3:
		var a := TAU * k / 3.0 + 1.4
		var g := spawn_enemy(Vector3(cos(a) * 7.0, 3.0, sin(a) * 7.0), Vector3.ZERO, 13.0, Color(0.3, 0.32, 0.45), 1.2)
		raid_nodes.append(g)
	open_dialog("Captain Brine", ["Sailor! Thank the winds you're back! Raiders! Redsail pirates, and bogtoads black as storm clouds!",
		"They must have heard about the lodestones. Drive them off Home Isle!"])


func _end_raid() -> void:
	raid_state = ""
	raid_done = true
	glass += 100
	play_sfx("pearl")
	save_game()
	open_dialog("Captain Brine", ["You sent them packing! Home Isle owes you one.",
		"Those storm toads worry me, though. The Squall King must be stirring. Find the last Lodestone, quickly!",
		"Here, take this for your trouble. (+100 doubloons)"])


func raid_hud_text() -> String:
	if raid_state == "on":
		return "Drive the raiders off Home Isle!  (%d left)" % raid_nodes.size()
	return ""


func _talk_captain() -> void:
	if raid_state == "on":
		open_dialog("Captain Brine", ["Don't mind me, I'm hiding behind this barrel! Get those raiders!"])
		return
	if pearls >= 1 and not has_conch:
		has_conch = true
		play_sfx("pearl")
		save_game()
		open_dialog("Captain Brine", ["A Lodestone! You're the real thing, sailor. Here, take my old TIDE CONCH.",
			"Blow it from your boat (press T) and the tide will carry you to any island you've already set foot on. Saves a lot of sailing!"],
			[], func(_c): hud.show_message("You got the Tide Conch!\nPress T in your boat to travel to islands you've visited.", 4.0))
		return
	var pages: Array
	if boss_defeated:
		pages = ["Ha! The sky's clear as a bell. You did it, sailor!",
			"The Gale Isles owe you one. Sail wherever the wind takes you!"]
	elif pearls >= PEARLS_TOTAL:
		pages = ["All three lodestones! But that storm to the north... the Squall King has woken.",
			"Sail NORTH to Storm Isle. When he leaps, JUMP over his shockwave with Space.",
			"Strike when he lands. Go on, and may the wind be at your back!"]
	elif pearls > 0:
		pages = ["You've got %d of the lodestones already! Follow the beams of light to find the rest." % pearls,
			"Press M to look at your sea chart. The lodestones are marked in teal.",
			"Mind the wind: watch the pennant on the masthead. With the wind on your beam she flies!"]
	else:
		pages = ["Ahoy there, young sailor! The winds have gone wild since the Lodestones were scattered.",
			"Three lodestones lie on the isles out there. See the beams of light in the sky? That's where they are.",
			"My boat's tied up at the end of the dock. Hop in with E, hold W to sail, A and D to steer.",
			"Raise the sail with W, a notch at a time. Never sail dead into the wind. And mind the Bogtoads!",
			"Oh, and Pell at the hut sells handy things for doubloons. Smash barrels to find some!"]
	var best := "" if race_best <= 0.0 else "  (best: %.1fs)" % race_best
	open_dialog("Captain Brine", pages, ["Try the Ring Race!" + best, "Any tips, Captain?", "Thanks, Captain"], func(choice):
		if choice == 0:
			_arm_race()
		elif choice == 1:
			open_dialog("Captain Brine", [_captain_tip()]))


func _talk_quill() -> void:
	var seen := 0
	var missing: Array = []
	for n in CHART_ISLES:
		if visited.has(n):
			seen += 1
		else:
			missing.append(n)
	if quill_paid:
		open_dialog("Professor Quill", ["Your chart of the isles is the finest I've seen! I read it every night.",
			"Did you know? These ruins were built by the Windsmiths, who sang to the gales. The Lodestones were their greatest work."])
		return
	if missing.is_empty():
		quill_paid = true
		glass += 150
		weapons.give("Gale Blaster")
		play_sfx("pearl")
		save_game()
		open_dialog("Professor Quill", ["You've set foot on every one of the great isles! Remarkable!",
			"Please accept 150 doubloons for your chart. And take this: a Windsmith relic I dug up. They called it a Gale Blaster.",
			"It fires bottled storm! Do be careful where you point it."], [],
			func(_c): hud.show_message("Got the GALE BLASTER and 150 doubloons!\nPress 4 to ready it, right click to aim.", 4.0))
		return
	var hint := ""
	if missing.size() <= 3:
		hint = "\nYou still need: " + ", ".join(missing) + "."
	open_dialog("Professor Quill", ["Ah, a traveller! I am Professor Quill, scholar of the Windsmith ruins.",
		"I'm charting the %d great isles of this sea, but I get terribly seasick. Would you visit them for me?" % CHART_ISLES.size(),
		"Set foot on each one. So far you've been to %d of %d.%s Come back when you've seen them all!" % [seen, CHART_ISLES.size(), hint]])


func _update_visited(delta: float) -> void:
	visit_tick -= delta
	if visit_tick > 0.0:
		return
	visit_tick = 1.0
	var pp := player.global_position
	for isl in islands:
		if isl.name == "" or visited.has(isl.name):
			continue
		var d: Vector3 = pp - isl.pos
		d.y = 0.0
		if d.length() < isl.r * 1.2 and pp.y < 20.0:
			visited.append(isl.name)


func _conch_spot(isl: Dictionary) -> Vector3:
	var out: Vector3 = -isl.pos
	out.y = 0.0
	if out.length() < 1.0:
		out = Vector3(1, 0, 0)
	return isl.pos + out.normalized() * (isl.r * 1.45 + 5.0)


func _open_conch() -> void:
	if race_state == "running" or (arena and arena.active) or phantom_engaged() or (gallery and gallery.state == "running"):
		hud.show_message("The conch won't sound right now!", 2.0)
		return
	var names: Array = []
	var spots: Array = []
	for isl in islands:
		if isl.name != "" and visited.has(isl.name):
			names.append(isl.name)
			spots.append(_conch_spot(isl))
	if names.is_empty():
		hud.show_message("Set foot on an island first, then the conch can take you back.", 3.0)
		return
	names.append("Never mind")
	play_sfx("whirr")
	open_dialog("Tide Conch", ["The conch hums with the sound of the sea. Where should the tide carry you?"], names, func(choice):
		if choice < 0 or choice >= spots.size():
			return
		var spot: Vector3 = spots[choice]
		var to_isl: Vector3 = islands.filter(func(i): return i.name == names[choice])[0].pos - spot
		hud.flash(Color(0.75, 0.9, 1.0, 1.0), 1.0)
		play_sfx("splash")
		boat.global_position = Vector3(spot.x, boat.global_position.y, spot.z)
		boat.heading = atan2(-to_isl.x, -to_isl.z)
		boat.speed = 0.0
		cam_rig.yaw = boat.heading
		cam_rig.snap()
		hud.show_message("The tide carries you to %s." % names[choice], 2.5))


func phantom_engaged() -> bool:
	return phantom != null and is_instance_valid(phantom) and "engaged" in phantom and phantom.engaged


func _talk_wren() -> void:
	feathers_known = true
	var n := feathers.size()
	var tiers := mini(n / 4, 3)
	if wren_paid < tiers:
		wren_paid += 1
		var pages: Array
		match wren_paid:
			1:
				glass += 60
				pages = ["Oh my! Four Sky Feathers! The gulls shed them only in the windiest places.", "Here, 60 doubloons for your trouble. Bring me more!"]
			2:
				heart_upgrades += 1
				player.max_health += 2
				player.health = player.max_health
				pages = ["Eight feathers! My, my. You climb like a gull.", "Take this Vigor Charm. I found it in a nest years ago!"]
			3:
				has_glider = true
				pages = ["All twelve Sky Feathers! I've waited my whole life to finish this...",
					"I've sewn them into a FEATHER CAPE for you. It's yours!",
					"Hold JUMP while falling to glide on the wind. Try leaping off something high!",
					"And dearie... far to the south-west, on Windspire Islet, a great wind climbs to the clouds. The old Sky Temple floats up there. With wings, you could reach it."]
		play_sfx("pearl")
		save_game()
		open_dialog("Old Wren", pages, [], func(_c):
			if wren_paid < mini(feathers.size() / 4, 3):
				_talk_wren())
		return
	var left := FEATHER_SPOTS.size() - n
	if left <= 0:
		if sky_cleared:
			open_dialog("Old Wren", ["You flew all the way to the Sky Temple and beat the Thunderhawk? Oh, my feathers did you proud!"])
		else:
			open_dialog("Old Wren", ["How's the Feather Cape? Remember: hold JUMP in the air to glide.",
				"The great wind on Windspire Islet, south-west, will carry you to the Sky Temple. Glide from isle to isle!"])
		return
	open_dialog("Old Wren", ["Hello, dearie. I'm Old Wren, and I collect Sky Feathers.",
		"There are %d of them about, always somewhere high. You've found %d so far." % [FEATHER_SPOTS.size(), n],
		"Some are too high to reach. A thrown boomerang might snatch them down! I'll mark them on your sea chart.",
		"Every 4 you bring earns a gift. All 12... well, that's a surprise!"])


func _captain_tip() -> String:
	var tips := captain_tips()
	if tips.is_empty():
		return "Tips? You've done it all, sailor! Now you're teaching ME a thing or two."
	return tips[rng.randi() % tips.size()]


func pause_hints() -> Array:
	var tips := captain_tips()
	tips.shuffle()
	return tips.slice(0, 2)


func captain_tips() -> Array:
	var tips: Array = []
	if has_grapple and not (opened_chests.has("perch_stone") and opened_chests.has("perch_breezy") and opened_chests.has("perch_ruin")):
		tips.append("Brass rings on stakes have turned up along the shores of Stone, Breezy and Ruin Isle. Look out to sea from them... and bring your Grapple Hook.")
	if bounty_claimed and not flagship_beaten:
		tips.append("The Crimson Maw is anchored east of Redsail Fort. Her guns only fire broadside, so come at her from an angle and keep moving. Then board her and mind Redmane's parries!")
	if pearls >= 1 and sloops_sunk == 0:
		tips.append("Redsail sloops prowl the open sea by day now. Keep moving so their shots fall short, and answer with your cannon. They carry doubloons!")
	if not has_boomerang:
		tips.append("They say the old windsmith hid a boomerang on Gull Rock, far to the south-west. Handy for knocking birds out of the sky!")
	if has_boomerang and not ember_solved:
		tips.append("Far to the WEST smokes Emberwick Isle. Throw your boomerang through its undying fire, then carry the flame to the other braziers.")
	if has_boomerang and not opened_chests.has("gull_cage"):
		tips.append("Those eyes on poles at Gull Rock... hit both with your boomerang and something opens up, I'd wager.")
	if not cave_cleared:
		tips.append("There's a cave on Stone Isle, the old windsmith's workshop. The Bogtoad Mother lives at the bottom. Bring the boomerang!")
	if feathers.size() < FEATHER_SPOTS.size():
		tips.append("Old Wren on Breezy Isle collects Sky Feathers. Look up high on every island!")
	if salvaged.size() < 6:
		tips.append("Watch the water for golden glints. Sail over one and press E to haul up sunken treasure. %d of 6 still down there." % (6 - salvaged.size()))
	if pearls >= 1 and caches_dug == 0:
		tips.append("Tarred map tins with little red flags drift up while you sail. Grab one and it marks a buried cache on an island. Dig five and you earn a new sail dye.")
	if bottles.size() < BOTTLES_TOTAL and not bottle_reward:
		tips.append("Pell lost some letters in bottles. They drift in the far corners of the sea.")
	if fish_log.size() < FishingScript.ORDER.size():
		tips.append("Try fishing off the end of my dock. Some fish only bite at night, and the golden ones are rare!")
	if stacks_broken.size() < STACK_SPOTS.size():
		tips.append("See those cracked rocks standing in the sea? A couple of cannonballs will crack them open. Treasure inside!")
	if not weapons.owned.has("Crossbow"):
		tips.append("Pell has a crossbow for sale. A bolt shot through a fire catches alight, and burns whatever it hits next.")
	if not reach_cleared and pearls >= 1:
		tips.append("Wreckers have dug in on a beached hulk far to the north, east of Storm Isle: Wreckers' Reach. Their muskets punch holes in hulls. Go ashore and clear them out, and the shipwright there will owe you.")
	if voyages_done < VOYAGE_GOAL:
		tips.append("See the trade board by my dock? Haul cargo to the other isles for coin. Keep your hull dry and your hold won't spoil. Do five runs and the Traders' Guild will give you their colours.")
	if pearls >= 1:
		tips.append("Squalls roll across the open sea. The wind inside will fill your sail like nothing else, but lightning hunts boats. When the water glows under you, turn hard!")
	if pearls >= 1 and wanted_done.size() < WANTED.size():
		tips.append("There's a wanted board beside the bounty board. Redsail captains with real ships, real guns, and real prices on their heads. Bring chain shot.")
	if pearls >= 1 and chain_shot == 0 and fire_shot == 0:
		tips.append("Pell sells chain shot for your cannon: it shreds a ship's sails so it can't run or dodge. Press B in the boat to switch shot. Tamsin at Wreckers' Reach makes fire shot too.")
	if planks < 3:
		tips.append("Keep planks aboard! A hit holes your hull and water pours in. Hold H in the boat to nail a plank over each hole before you founder.")
	if reach_cleared and not (ironbound and has_jib and has_pump and deep_hold and has_deckhand):
		tips.append("Tamsin at Wreckers' Reach builds boat upgrades: an Ironbound Hull, a Jib Sail for sharper turns, a Bilge Pump and a Deep Hold for cargo runs. She can also send her deckhand Ollie to crew for you.")
	tips.append("Sail with the wind on your beam, side-on, for top speed. Straight into the wind you'll barely move: zig-zag instead.")
	tips.append("Whirlpools drag boats in. Get full sail up with the wind on your beam and you'll break free.")
	if not phantom_sunk:
		tips.append("Sailors whisper of a Phantom Ship that rises on dark nights. Keep your cannon ready and keep moving, its shots are slow.")
	if not fort_freed:
		tips.append("Pirates! The Redsails have built a fort far to the north-east. Their cannon towers fire on any boat that comes close. Knock the towers down with your cannon and the gate should open.")
	if not has_grapple and pearls >= 1:
		tips.append("Way out east, past Breezy Isle, there's a rigger's camp called Hookspire. Pirates took it over. The rigger's Grapple Hook is still in there somewhere!")
	elif has_grapple and not hold_cleared:
		tips.append("Rigger's Hold under Hookspire has a nasty tenant: the Barnacle King. They say swords just bounce off its shell. Maybe that hook of yours can pry it open?")
	if has_grapple and not opened_chests.has("hook_summit"):
		tips.append("Those tall sea pillars at Hookspire have brass rings on top. Hook from one to the next and see what's on the tallest!")
	if has_grapple and not opened_chests.has("lighthouse"):
		tips.append("See that brass ring up on my lighthouse? The old keeper used to stash his pay on the balcony. Hook on up!")
	if not (treasure_chart and moon_charm and nyx_heart):
		tips.append("On clear nights a strange trader called Nyx moors her skiff on our west beach. Can't sleep? The hammock by my dock helps the hours pass.")
	if not tide_slain and pearls >= 1:
		tips.append("Stay clear of the Coilwater, that ring of black rocks north of Stone Isle. A great sea serpent lives there. Only a cannon can hurt it, and it only shows its head to spit.")
	if not race_won:
		tips.append("My Ring Race is a good test of sailing. Keep the wind at your back with R!")
	if not has_bombs:
		tips.append("Pell has bombs for sale now. Good for cracked boulders. There's one right here on Home Isle, behind the lighthouse!")
	elif not vault_cleared:
		tips.append("There's an old sealed hatch on Ruin Isle, the Tidewell Vault. Now that you've got bombs, why not blast it open?")
	if has_bombs and rocks_broken.size() < ROCK_SPOTS.size():
		tips.append("I've seen cracked boulders on Home Isle, Breezy Isle and the Ruins. A bomb will open 'em right up.")
	if not sky_cleared:
		if has_glider:
			tips.append("With wings like yours, you could ride the great wind on Windspire Islet, far south-west. They say a Sky Temple floats above it!")
		else:
			tips.append("There's a Sky Temple floating above Windspire Islet in the south-west. You'd need wings to cross between its isles. Old Wren might know about that.")
	if not arena_won:
		tips.append("Far to the south-east there's an island with a fighting ring. Marlo runs it. Beat his five waves and he'll hand over a mighty fine sword!")
	if shop_hearts < 2 or not swift_sail:
		tips.append("Pell's Swift Sail and Vigor Charms are worth every piece of glass.")
	if tonics == 0 and pearls >= 1:
		tips.append("Heading into a tough fight? Pell sells Revive Tonics. If your health runs out, one brings you right back on the spot.")
	return tips


# ---------------------------------------------------------------- ring race

const RACE_LIMIT := 65.0
var race_best := 0.0
var race_won := false
var race_state := ""   # "", "armed", "running"
var race_index := 0
var race_time := 0.0
var race_rings: Array[Node3D] = []
var race_ring_mats: Array = []


func _race_course() -> Array:
	var pts: Array = []
	for i in 8:
		var a := -PI / 2.0 + i * TAU / 8.0
		var r := 58.0 + (14.0 if i % 2 == 0 else -6.0)
		pts.append(Vector3(cos(a) * r + 6.0, 0, sin(a) * r))
	return pts


func _arm_race() -> void:
	_clear_race()
	var pts := _race_course()
	for i in pts.size():
		var ring := Node3D.new()
		add_child(ring)
		ring.global_position = pts[i]
		var nxt: Vector3 = pts[(i + 1) % pts.size()]
		var prv: Vector3 = pts[(i - 1 + pts.size()) % pts.size()]
		var dir := (nxt - prv).normalized()
		ring.rotation.y = atan2(-dir.x, -dir.z)
		var tm := TorusMesh.new()
		tm.inner_radius = 3.6
		tm.outer_radius = 4.2
		tm.rings = 32
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		var mat := Toon.mat_unique(Color(0.95, 0.8, 0.3), true, 0.05)
		mi.material_override = mat
		mi.rotation_degrees = Vector3(90, 0, 0)
		mi.position.y = 3.9
		ring.add_child(mi)
		race_rings.append(ring)
		race_ring_mats.append(mat)
	race_state = "armed"
	race_index = 0
	race_time = 0.0
	_refresh_rings()
	hud.show_message("Ring Race! Sail through all 8 golden rings in order within %d seconds.\nThe clock starts at the first ring." % int(RACE_LIMIT), 5.0)


func _clear_race() -> void:
	for r in race_rings:
		r.queue_free()
	race_rings.clear()
	race_ring_mats.clear()
	race_state = ""


func _refresh_rings() -> void:
	for i in race_rings.size():
		var m: ShaderMaterial = race_ring_mats[i]
		if i < race_index:
			race_rings[i].visible = false
		elif i == race_index:
			race_rings[i].visible = true
			m.set_shader_parameter("albedo", Color(1.0, 0.85, 0.3))
			m.set_shader_parameter("emission_color", Color(1.0, 0.8, 0.3, 0.6))
		else:
			race_rings[i].visible = true
			m.set_shader_parameter("albedo", Color(0.55, 0.6, 0.75))
			m.set_shader_parameter("emission_color", Color(0, 0, 0, 0))


func _update_race(delta: float) -> void:
	if race_state == "":
		return
	if race_state == "running":
		race_time += delta
		if race_time > RACE_LIMIT:
			hud.show_message("Out of time! Talk to Captain Brine to try again.", 3.5)
			play_sfx("hurt")
			_clear_race()
			return
	for ring in race_rings:
		ring.position.y = wave_height(ring.position.x, ring.position.z)
		ring.get_child(0).rotation.y += delta
	if not player.in_boat or race_index >= race_rings.size():
		return
	var target: Node3D = race_rings[race_index]
	var d := boat.global_position - target.global_position
	if Vector2(d.x, d.z).length() < 4.5:
		if race_state == "armed":
			race_state = "running"
			race_time = 0.0
			hud.show_message("GO!", 1.0)
		play_sfx("chime")
		spawn_burst(target.global_position + Vector3.UP * 3.9, Color(1, 0.9, 0.4), 24, 0.15)
		race_index += 1
		if race_index >= race_rings.size():
			_finish_race()
		else:
			_refresh_rings()


func _finish_race() -> void:
	var t := race_time
	var msg := "Finished in %.1f seconds!" % t
	if race_best <= 0.0 or t < race_best:
		race_best = t
		msg += "  New best!"
	if not race_won:
		race_won = true
		glass += 150
		msg += "\nCaptain Brine's prize: 150 doubloons!"
	play_sfx("pearl")
	hud.show_message(msg, 5.0)
	_clear_race()
	save_game()


func race_hud_text() -> String:
	if race_state == "running":
		return "Ring %d / %d     %.1f s" % [race_index + 1, race_rings.size(), RACE_LIMIT - race_time]
	elif race_state == "armed":
		return "Ring Race: sail through the first golden ring!"
	return ""


func _talk_shop() -> void:
	var options: Array = []
	var actions: Array = []
	if shop_hearts < 2:
		options.append("Vigor Charm  (60 doubloons)")
		actions.append("heart")
	if not swift_sail:
		options.append("Swift Sail  (80 doubloons)")
		actions.append("sail")
	if not has_bombs:
		options.append("Bomb Bag with 10 bombs  (70 doubloons)")
		actions.append("bombbag")
	elif bombs < bomb_cap():
		options.append("Refill bombs to %d  (20 doubloons)" % bomb_cap())
		actions.append("bombs")
	if planks < PLANK_CAP:
		options.append("Bundle of 5 planks  (20 doubloons, you have %d / %d)" % [planks, PLANK_CAP])
		actions.append("planks")
	if pearls >= 1 and chain_shot < AMMO_CAP:
		options.append("5 chain shot  (30 doubloons, you have %d / %d)" % [chain_shot, AMMO_CAP])
		actions.append("chain")
	if tonics < TONIC_MAX:
		options.append("Revive Tonic  (50 doubloons, you have %d / %d)" % [tonics, TONIC_MAX])
		actions.append("tonic")
	if not weapons.owned.has("Crossbow"):
		options.append("Crossbow  (150 doubloons)")
		actions.append("crossbow")
	elif not weapons.owned.has("Blunderbuss"):
		options.append("Blunderbuss  (240 doubloons)")
		actions.append("blunderbuss")
	options.append("Sail dyes...")
	actions.append("dyes")
	options.append("Hats...")
	actions.append("hats")
	options.append("Just looking, thanks")
	actions.append("none")
	if bottles.size() >= BOTTLES_TOTAL and not bottle_reward:
		bottle_reward = true
		heart_upgrades += 1
		player.max_health += 2
		player.health = player.max_health
		glass += 100
		save_game()
		play_sfx("pearl")
		open_dialog("Pell the Trader", ["All five letters! Oh, these are from my sister on the far isles. I thought they were lost forever!",
			"Please, take this. A Vigor Charm and 100 doubloons. You've earned it!"],
			[], func(_c): hud.show_message("Got a Vigor Charm and 100 doubloons!", 3.0))
		return
	if fish_log.size() >= FishingScript.ORDER.size() and not fish_reward:
		fish_reward = true
		glass += 120
		save_game()
		play_sfx("pearl")
		open_dialog("Pell the Trader", ["Is that... a full fish log? Sardine, Snapper, Moonfish AND a Golden Galefish!",
			"You're a true angler. Here, 120 doubloons for that log. Worth every piece!"],
			[], func(_c): hud.show_message("Got 120 doubloons for the fish log!", 3.0))
		return
	var intro := "Welcome, welcome! Pell's Goods, finest on the isles. You have %d doubloons." % glass
	if fish_log.size() < FishingScript.ORDER.size():
		intro += "\n(Fish off the end of the dock! Show me all %d kinds and I'll pay well. Moonfish only bite at night.)" % FishingScript.ORDER.size()
	if not bottle_reward:
		letters_known = true
		intro += "\n(Psst, I've lost 5 letters in bottles out at sea. You've found %d. Bring me all 5 for a reward!)" % bottles.size()
	open_dialog("Pell the Trader", [intro],
		options, func(choice):
			var act: String = actions[choice]
			if act == "heart":
				_buy(60, func():
					heart_upgrades += 1
					shop_hearts += 1
					player.max_health += 2
					player.health = player.max_health
					hud.show_message("Vigor Charm bought! Max health up.", 3.0))
			elif act == "sail":
				_buy(80, func():
					swift_sail = true
					boat.speed_mult = 1.35
					hud.show_message("Swift Sail fitted! Your boat is faster.", 3.0))
			elif act == "bombbag":
				_buy(70, func():
					has_bombs = true
					bombs = bomb_cap()
					hud.show_message("Bomb Bag! Press G to throw a bomb.\nCracked boulders hide secrets. Stand back!", 4.0))
			elif act == "crossbow":
				_buy(150, _gun_bought.bind("Crossbow"))
			elif act == "blunderbuss":
				_buy(240, _gun_bought.bind("Blunderbuss"))
			elif act == "dyes":
				_dye_menu.call_deferred()
			elif act == "hats":
				_hat_menu.call_deferred()
			elif act == "tonic":
				_buy(50, _tonic_bought)
			elif act == "chain":
				_buy(30, func():
					chain_shot = mini(chain_shot + 5, AMMO_CAP)
					hud.show_message("Chain shot: %d. In the boat, press B to load it.\nIt shreds sails and slows ships to a crawl." % chain_shot, 3.5))
			elif act == "planks":
				_buy(20, func():
					planks = mini(planks + 5, PLANK_CAP)
					hud.show_message("Planks: %d. Hold H in the boat to patch a hole." % planks, 3.0))
			elif act == "bombs":
				_buy(20, func():
					bombs = bomb_cap()
					hud.show_message("Bombs refilled!", 2.0)))


func hat_unlocked(n: String) -> bool:
	if n == "Tricorn":
		return flagship_beaten
	if n == "Gale Crown":
		return golden
	return hats_owned.has(n)


func apply_hat() -> void:
	if hat != "" and not hat_unlocked(hat):
		hat = ""
	player.set_hat(hat)


func _hat_menu() -> void:
	var options: Array = []
	var actions: Array = []
	for n in ["Straw Hat", "Sailor Cap", "Ember Circlet", "Tricorn", "Gale Crown"]:
		if hat_unlocked(n):
			options.append(("Wear the %s" % n) + ("  (now)" if n == hat else ""))
			actions.append(["use", n])
		elif HAT_PRICES.has(n):
			options.append("%s  (%d doubloons)" % [n, HAT_PRICES[n]])
			actions.append(["buy", n])
	if hat != "":
		options.append("Take off your hat")
		actions.append(["use", ""])
	options.append("Never mind")
	actions.append(["none", ""])
	var lines := ["Hats! Every sailor needs one. Own it once, wear it any time."]
	if not flagship_beaten or not golden:
		lines.append("Rumour has it the Redsail captain wears a fine tricorn... and a crown waits for whoever finishes every last task on the isles.")
	open_dialog("Pell the Trader", lines, options, _hat_pick.bind(actions))


func _hat_pick(choice: int, actions: Array) -> void:
	if choice < 0 or choice >= actions.size():
		return
	var act: Array = actions[choice]
	if act[0] == "use":
		hat = act[1]
		apply_hat()
		play_sfx("chime")
		save_game()
	elif act[0] == "buy":
		_buy(HAT_PRICES[act[1]], _hat_bought.bind(act[1]))


func _gun_bought(gun: String) -> void:
	weapons.give(gun)
	hud.show_message("You got the %s!\n%s\nHold right click to aim, 1-4 to switch guns." % [gun.to_upper(), WeaponsScript.SPECS[gun].desc], 4.5)


func _tonic_bought() -> void:
	tonics += 1
	hud.show_message("Revive Tonic bought! If your health runs out, it brings you right back.", 3.5)


func _hat_bought(n: String) -> void:
	if not hats_owned.has(n):
		hats_owned.append(n)
	hat = n
	apply_hat()
	hud.show_message("You bought the %s!" % n, 2.5)


func apply_sail() -> void:
	if sail_dye == "Golden" and golden:
		boat.set_golden(true)
	elif sail_dye == "Corsair" and bounty_claimed:
		boat.set_sail(PRIZE_DYE[0], PRIZE_DYE[1])
	elif sail_dye == "Trader" and voyages_done >= VOYAGE_GOAL:
		boat.set_sail(TRADER_DYE[0], TRADER_DYE[1])
	elif sail_dye == "Hunter" and wanted_done.size() >= WANTED.size():
		boat.set_sail(HUNTER_DYE[0], HUNTER_DYE[1])
	elif sail_dye == "Castaway" and caches_dug >= CachesScript.GOAL:
		boat.set_sail(CASTAWAY_DYE[0], CASTAWAY_DYE[1])
	elif SAIL_DYES.has(sail_dye):
		boat.set_sail(SAIL_DYES[sail_dye][0], SAIL_DYES[sail_dye][1])


func _dye_menu() -> void:
	var options: Array = []
	var actions: Array = []
	var names: Array = SAIL_DYES.keys()
	if golden:
		names.append("Golden")
	if bounty_claimed:
		names.append("Corsair")
	if voyages_done >= VOYAGE_GOAL:
		names.append("Trader")
	if wanted_done.size() >= WANTED.size():
		names.append("Hunter")
	if caches_dug >= CachesScript.GOAL:
		names.append("Castaway")
	for n in names:
		if n == "Classic" or n == "Golden" or n == "Corsair" or n == "Trader" or n == "Hunter" or n == "Castaway" or sail_dyes.has(n):
			options.append(("Use %s" % n) + ("  (now)" if n == sail_dye else ""))
			actions.append(["use", n])
		else:
			options.append("%s dye  (%d doubloons)" % [n, DYE_PRICE])
			actions.append(["buy", n])
	options.append("Never mind")
	actions.append(["none", ""])
	open_dialog("Pell the Trader", ["Sail dyes! Brighten up that boat of yours. Once you own a colour, you can switch back to it for free."],
		options, func(choice):
			var act: Array = actions[choice]
			if act[0] == "use":
				sail_dye = act[1]
				apply_sail()
				play_sfx("chime")
				hud.show_message("Your sail is now %s!" % act[1], 2.0)
				save_game()
			elif act[0] == "buy":
				_buy(DYE_PRICE, func():
					sail_dyes.append(act[1])
					sail_dye = act[1]
					apply_sail()
					hud.show_message("%s dye bought! Your sail has a fresh new look." % act[1], 3.0)))


func _buy(cost: int, give: Callable, seller := "Pell the Trader") -> void:
	if glass < cost:
		open_dialog(seller, ["Ah... you'll need %d more doubloons for that one." % (cost - glass)])
		return
	glass -= cost
	give.call()
	play_sfx("heart")
	save_game()


func objective_text() -> String:
	var race := race_hud_text()
	if race != "":
		return race
	if gallery and gallery.state != "":
		return gallery.hud_text()
	if raid_state == "on":
		return raid_hud_text()
	if cargo and cargo.active():
		return cargo.hud_text()
	if boss_defeated:
		return "The Gale Isles are at peace. Explore freely!"
	if pearls >= PEARLS_TOTAL:
		return "Sail NORTH to Storm Isle and defeat the Squall King"
	return "Find the Lodestones (%d/%d): follow the beams of light" % [pearls, PEARLS_TOTAL]


func _spawn_storm_isle() -> void:
	if storm_spawned:
		return
	storm_spawned = true
	var body := _island(STORM_CENTER, 17.0, false, "Storm Isle")
	for a in 10:
		var ang := a * TAU / 10.0
		_rock(body, Vector3(cos(ang) * 11.5, 1.85, sin(ang) * 11.5), rng.randf_range(1.0, 1.8))
	for a in 6:
		var ang := a * TAU / 6.0 + 0.2
		_rock(body, Vector3(cos(ang) * 15.5, 0.7, sin(ang) * 15.5), rng.randf_range(1.5, 2.4))
	if not boss_defeated:
		var b := BossScript.new()
		b.main = self
		b.home = STORM_CENTER
		b.home_radius = 17.0 * 0.68
		b.size = 3.2
		b.color = Color(0.3, 0.3, 0.5)
		b.health = 40
		b.damage = 2
		b.position = STORM_CENTER + Vector3(0, 4, 0)
		add_child.call_deferred(b)
		var dark := Toon.mat_unique(Color(0.35, 0.37, 0.45), false)
		dark.set_shader_parameter("shade_tint", Color(0.5, 0.5, 0.6))
		for i in 7:
			var c := Node3D.new()
			c.position = STORM_CENTER + Vector3(rng.randf_range(-30, 30), rng.randf_range(30, 40), rng.randf_range(-30, 30))
			add_child(c)
			for j in 5:
				var mi := MeshInstance3D.new()
				mi.mesh = Toon.sphere(1.0, 12, 6)
				mi.material_override = dark
				var sc := rng.randf_range(6, 11)
				mi.scale = Vector3(sc * 1.4, sc * 0.6, sc)
				mi.position = Vector3(rng.randf_range(-12, 12), rng.randf_range(-2, 2), rng.randf_range(-8, 8))
				c.add_child(mi)
			storm_clouds.append(c)
	else:
		_chest(STORM_CENTER + Vector3(0, 1.85, 0), "storm", "glass", 200)


func on_boss_defeated() -> void:
	boss_defeated = true
	won = true
	play_sfx("pearl")
	shake_camera(0.8)
	hud.flash(Color(1, 1, 1, 1), 2.0)
	hud.show_message("The Squall King is defeated!\nThe storm lifts and calm winds return to the Gale Isles.\n\nThank you for playing GALE ISLES!", 12.0)
	for c in storm_clouds:
		var tw := create_tween()
		tw.tween_property(c, "position:y", 160.0, 6.0)
		tw.tween_callback(c.queue_free)
	storm_clouds.clear()
	for i in 10:
		get_tree().create_timer(0.35 * i).timeout.connect(func():
			spawn_burst(player.global_position + Vector3(rng.randf_range(-6, 6), rng.randf_range(5, 10), rng.randf_range(-6, 6)),
				Color.from_hsv(rng.randf(), 0.6, 1.0), 30, 0.15)
			play_sfx("pop"))
	_chest(STORM_CENTER + Vector3(0, 1.85, 0), "storm", "glass", 200)
	if not credits_shown:
		credits_shown = true
		get_tree().create_timer(9.0).timeout.connect(_show_credits)
	save_game()


func _show_credits() -> void:
	var mins := int(playtime / 60.0)
	open_dialog("~ Gale Isles ~", [
		"The Squall King is defeated, and gentle winds blow across the Gale Isles once more.",
		"Captain Brine tells the tale of your voyage in every harbour. Pell even names a sail after you.",
		"Your voyage:\n  Time at sea: %d min\n  Doubloons: %d\n  Bottled letters: %d / %d\n  Sunken treasures: %d / 6\n  Vigor Charms: %d / 4" % [mins, glass, bottles.size(), BOTTLES_TOTAL, salvaged.size(), heart_upgrades],
		"Thank you for playing GALE ISLES!\nThe sea is yours. Keep exploring for anything you missed."])


func shake_camera(amount: float) -> void:
	cam_rig.shake = maxf(cam_rig.shake, amount)


func set_paused(on: bool) -> void:
	if state == "title":
		return
	get_tree().paused = on
	hud.show_pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if not on:
		save_game()


func completion() -> float:
	var chests := 0
	for id in opened_chests:
		if str(id) != "storm":
			chests += 1
	var parts := [
		[pearls, PEARLS_TOTAL], [1 if boss_defeated else 0, 1], [chests, CHEST_TOTAL],
		[rocks_broken.size(), ROCK_SPOTS.size()], [1 if arena_won else 0, 1], [1 if sky_cleared else 0, 1],
		[1 if has_boomerang else 0, 1], [1 if phantom_sunk else 0, 1], [1 if cave_cleared else 0, 1],
		[feathers.size(), FEATHER_SPOTS.size()], [1 if has_glider else 0, 1], [salvaged.size(), 6],
		[stacks_broken.size(), STACK_SPOTS.size()], [bottles.size(), BOTTLES_TOTAL], [1 if bottle_reward else 0, 1],
		[fish_log.size(), FishingScript.ORDER.size()], [1 if fish_reward else 0, 1], [1 if race_won else 0, 1],
		[1 if has_bombs else 0, 1], [1 if swift_sail else 0, 1], [shop_hearts, 2],
		[1 if quill_paid else 0, 1], [1 if tide_slain else 0, 1], [1 if vault_cleared else 0, 1], [fort_towers.size(), TOWER_SPOTS.size()], [1 if fort_freed else 0, 1], [1 if gallery_won else 0, 1], [1 if has_grapple else 0, 1], [1 if hold_cleared else 0, 1], [1 if reach_cleared else 0, 1], [mini(voyages_done, VOYAGE_GOAL), VOYAGE_GOAL], [wanted_done.size(), WANTED.size()],
		[(1 if treasure_chart else 0) + (1 if moon_charm else 0) + (1 if nyx_heart else 0), 3],
	]
	var got := 0.0
	var total := 0.0
	for pr in parts:
		got += minf(float(pr[0]), float(pr[1]))
		total += float(pr[1])
	return got / total


func _check_completion() -> void:
	if golden or completion() < 0.999:
		return
	golden = true
	sail_dye = "Golden"
	apply_sail()
	hat = "Gale Crown"
	apply_hat()
	play_sfx("pearl")
	hud.flash(Color(1.0, 0.9, 0.5, 0.7), 1.2)
	open_dialog("The Gale Isles", ["100% complete! Every lodestone, chest, feather, fish and secret of the Gale Isles is yours.",
		"The winds themselves salute you. Your sail now shines GOLD, and the Gale Crown is yours to wear. Thank you for playing!"])


func progress_text() -> String:
	var chests := 0
	for id in opened_chests:
		if str(id) != "storm":
			chests += 1
	var mins := int(playtime / 60.0)
	var lines := [
		"Completion  %d%%" % int(floor(completion() * 100.0)),
		"Lodestones  %d / %d" % [pearls, PEARLS_TOTAL],
		"Treasure chests  %d / %d" % [chests, CHEST_TOTAL],
		"Cracked boulders  %d / %d" % [rocks_broken.size(), ROCK_SPOTS.size()],
		"Brawler's Ring  %s" % ("champion" if arena_won else "--"),
		"Sky Temple  %s" % ("cleared" if sky_cleared else "--"),
		"Tide Conch  %s" % ("found" if has_conch else "--"),
		"Isles charted  %d / %d" % [CHART_ISLES.filter(func(n): return visited.has(n)).size(), CHART_ISLES.size()],
		"Bomb Bag  %s" % ("%d bombs" % bombs if has_bombs else "--"),
		"Gale Boomerang  %s" % ("found" if has_boomerang else "--"),
		"Emberwick vault  %s" % ("open" if ember_solved else "--"),
		"Grapple Hook  %s" % ("found" if has_grapple else "--"),
		"Phantom Ship  %s" % ("sunk" if phantom_sunk else "--"),
		"Tidecoil  %s" % ("slain" if tide_slain else "--"),
		"Redsail Fort  %s" % ("freed" if fort_freed else ("%d / 3 towers" % fort_towers.size())),
		"Wreckers' Reach  %s" % ("cleared" if reach_cleared else "--"),
		"Wanted captains sunk  %d / %d" % [wanted_done.size(), WANTED.size()],
		"Cargo voyages  %d%s" % [voyages_done, "  (trusted hauler)" if voyages_done >= VOYAGE_GOAL else "  / %d" % VOYAGE_GOAL],
		"Cannon Gallery  %s" % (("best %d" % gallery_best) if gallery_best > 0 else "--"),
		"Tidewell Vault  %s" % ("cleared" if vault_cleared else ("open" if vault_open else "--")),
		"Rigger's Hold  %s" % ("cleared" if hold_cleared else ("open" if has_grapple else "--")),
		"Pirate sloops sunk  %d%s" % [sloops_sunk, "  (bounty paid)" if bounty_claimed else "  (bounty %d)" % BOUNTY_GOAL],
		"Merchants rescued  %d" % merchant_rescues,
		"Captain Redmane  %s" % ("beaten" if flagship_beaten else ("at large" if bounty_claimed else "--")),
		"Gale Cave  %s" % ("cleared" if cave_cleared else "--"),
		"Moonlit wares  %d / 3" % [(1 if treasure_chart else 0) + (1 if moon_charm else 0) + (1 if nyx_heart else 0)],
		"Sky Feathers  %d / %d" % [feathers.size(), FEATHER_SPOTS.size()],
		"Sunken treasure  %d / 6" % salvaged.size(),
		"Cracked sea stacks  %d / %d" % [stacks_broken.size(), STACK_SPOTS.size()],
		"Letters in bottles  %d / %d" % [bottles.size(), BOTTLES_TOTAL],
		"Fish log  %d / %d" % [fish_log.size(), FishingScript.ORDER.size()],
		"Ring Race best  %s" % ("%.1f s" % race_best if race_best > 0.0 else "--"),
		"Time played  %dh %02dm" % [mins / 60, mins % 60],
	]
	return "\n".join(lines)


func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func set_setting(key: String, v: float) -> void:
	settings[key] = v
	if key == "sens":
		cam_rig.sensitivity = v
	elif key == "invert_y":
		cam_rig.invert_y = v > 0.5
	elif key == "low_gfx":
		var low := v > 0.5
		sun.shadow_enabled = not low
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_4X
		get_viewport().scaling_3d_scale = 0.75 if low else 1.0
		env.glow_enabled = not low
	else:
		var idx := AudioServer.get_bus_index(key)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func save_game() -> void:
	if state == "play" and not golden and completion() >= 0.999:
		_check_completion.call_deferred()
	var data := {
		"glass": glass, "pearls": collected_pearls, "chests": opened_chests,
		"heart_upgrades": heart_upgrades, "swift_sail": swift_sail,
		"shop_hearts": shop_hearts, "bottles": bottles, "bottle_reward": bottle_reward, "letters_known": letters_known,
		"salvaged": salvaged, "playtime": playtime, "credits_shown": credits_shown,
		"race_best": race_best, "race_won": race_won,
		"fish_log": fish_log, "fish_reward": fish_reward, "has_boomerang": has_boomerang, "has_grapple": has_grapple, "phantom_sunk": phantom_sunk, "tide_slain": tide_slain, "vault_open": vault_open, "vault_wall_open": vault_wall_open, "vault_bridge": vault_bridge, "vault_key": vault_key, "vault_door_open": vault_door_open, "vault_cleared": vault_cleared, "hold_key": hold_key, "hold_door_open": hold_door_open, "hold_cleared": hold_cleared, "sloops_sunk": sloops_sunk, "bounty_claimed": bounty_claimed, "merchant_rescues": merchant_rescues, "flagship_beaten": flagship_beaten, "ember_solved": ember_solved, "reach_cleared": reach_cleared, "voyages_done": voyages_done, "wanted_done": wanted_done, "wanted_active": wanted_active, "cargo_rolls": cargo_rolls, "cargo_job": cargo.job if cargo else {}, "caches_dug": caches_dug, "cache_dig": caches.dig if caches else {}, "brambles_burnt": brambles_burnt, "hats_owned": hats_owned, "guns": weapons.owned, "gun_upgrades": weapons.upgraded, "gun": weapons.current, "tonics": tonics, "planks": planks, "chain_shot": chain_shot, "fire_shot": fire_shot, "ironbound": ironbound, "has_jib": has_jib, "has_pump": has_pump, "deep_hold": deep_hold, "has_deckhand": has_deckhand, "hat": hat, "moon_charm": moon_charm, "treasure_chart": treasure_chart, "nyx_heart": nyx_heart, "big_bag": big_bag, "fort_towers": fort_towers, "fort_freed": fort_freed, "gallery_best": gallery_best, "gallery_won": gallery_won, "raid_done": raid_done, "sail_dyes": sail_dyes, "sail_dye": sail_dye, "has_small_key": has_small_key, "cave_door_open": cave_door_open, "cave_cleared": cave_cleared, "feathers": feathers, "feathers_known": feathers_known, "wren_paid": wren_paid, "has_glider": has_glider, "stacks_broken": stacks_broken, "has_bombs": has_bombs, "bombs": bombs, "rocks_broken": rocks_broken, "arena_won": arena_won, "sky_cleared": sky_cleared, "golden": golden, "has_conch": has_conch, "quill_paid": quill_paid, "visited": visited, "sword_level": sword_level,
		"boss_defeated": boss_defeated, "settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	has_save = true
	glass = int(data.get("glass", 0))
	collected_pearls = data.get("pearls", [])
	pearls = collected_pearls.size()
	opened_chests = data.get("chests", [])
	heart_upgrades = int(data.get("heart_upgrades", 0))
	shop_hearts = int(data.get("shop_hearts", 0))
	bottles = data.get("bottles", [])
	bottle_reward = bool(data.get("bottle_reward", false))
	letters_known = bool(data.get("letters_known", false))
	salvaged = data.get("salvaged", [])
	playtime = float(data.get("playtime", 0.0))
	credits_shown = bool(data.get("credits_shown", false))
	race_best = float(data.get("race_best", 0.0))
	race_won = bool(data.get("race_won", false))
	fish_log = data.get("fish_log", {})
	fish_reward = bool(data.get("fish_reward", false))
	has_boomerang = bool(data.get("has_boomerang", false))
	has_grapple = bool(data.get("has_grapple", false))
	hold_key = bool(data.get("hold_key", false))
	hold_door_open = bool(data.get("hold_door_open", false))
	hold_cleared = bool(data.get("hold_cleared", false))
	sloops_sunk = int(data.get("sloops_sunk", 0))
	bounty_claimed = bool(data.get("bounty_claimed", false))
	merchant_rescues = int(data.get("merchant_rescues", 0))
	flagship_beaten = bool(data.get("flagship_beaten", false))
	ember_solved = bool(data.get("ember_solved", false))
	reach_cleared = bool(data.get("reach_cleared", false))
	brambles_burnt = data.get("brambles_burnt", [])
	hats_owned = data.get("hats_owned", [])
	weapons.owned = data.get("guns", ["Flintlock"])
	weapons.upgraded = data.get("gun_upgrades", [])
	weapons.current = str(data.get("gun", "Flintlock"))
	if bool(data.get("quill_paid", false)) and not weapons.owned.has("Gale Blaster"):
		weapons.owned.append("Gale Blaster")
	if not weapons.owned.has(weapons.current):
		weapons.current = weapons.owned[0]
	tonics = int(data.get("tonics", 0))
	planks = int(data.get("planks", 8))
	voyages_done = int(data.get("voyages_done", 0))
	chain_shot = int(data.get("chain_shot", 0))
	wanted_done = data.get("wanted_done", [])
	wanted_active = str(data.get("wanted_active", ""))
	fire_shot = int(data.get("fire_shot", 0))
	cargo_rolls = int(data.get("cargo_rolls", 0))
	caches_dug = int(data.get("caches_dug", 0))
	cache_saved = data.get("cache_dig", {})
	if typeof(cache_saved) != TYPE_DICTIONARY or not cache_saved.has("x"):
		cache_saved = {}
	cargo_saved = data.get("cargo_job", {})
	if typeof(cargo_saved) != TYPE_DICTIONARY:
		cargo_saved = {}
	ironbound = bool(data.get("ironbound", false))
	has_jib = bool(data.get("has_jib", false))
	has_pump = bool(data.get("has_pump", false))
	deep_hold = bool(data.get("deep_hold", false))
	has_deckhand = bool(data.get("has_deckhand", false))
	if boat:
		boat.ironbound = ironbound
		boat.pump = has_pump
	hat = str(data.get("hat", ""))
	moon_charm = bool(data.get("moon_charm", false))
	treasure_chart = bool(data.get("treasure_chart", false))
	nyx_heart = bool(data.get("nyx_heart", false))
	phantom_sunk = bool(data.get("phantom_sunk", false))
	tide_slain = bool(data.get("tide_slain", false))
	for k in ["vault_open", "vault_wall_open", "vault_bridge", "vault_key", "vault_door_open", "vault_cleared", "big_bag"]:
		set(k, bool(data.get(k, false)))
	fort_towers = data.get("fort_towers", [])
	fort_freed = bool(data.get("fort_freed", false))
	gallery_best = int(data.get("gallery_best", 0))
	gallery_won = bool(data.get("gallery_won", false))
	raid_done = bool(data.get("raid_done", false))
	sail_dyes = data.get("sail_dyes", [])
	has_small_key = bool(data.get("has_small_key", false))
	cave_door_open = bool(data.get("cave_door_open", false))
	cave_cleared = bool(data.get("cave_cleared", false))
	feathers = data.get("feathers", [])
	feathers_known = bool(data.get("feathers_known", false))
	wren_paid = int(data.get("wren_paid", 0))
	has_glider = bool(data.get("has_glider", false))
	stacks_broken = data.get("stacks_broken", [])
	has_bombs = bool(data.get("has_bombs", false))
	bombs = int(data.get("bombs", 0))
	rocks_broken = data.get("rocks_broken", [])
	arena_won = bool(data.get("arena_won", false))
	sky_cleared = bool(data.get("sky_cleared", false))
	golden = bool(data.get("golden", false))
	sail_dye = str(data.get("sail_dye", "Golden" if golden else "Classic"))
	has_conch = bool(data.get("has_conch", false))
	quill_paid = bool(data.get("quill_paid", false))
	visited = data.get("visited", [])
	sword_level = int(data.get("sword_level", 0))
	swift_sail = bool(data.get("swift_sail", false))
	boss_defeated = bool(data.get("boss_defeated", false))
	won = boss_defeated
	var st: Dictionary = data.get("settings", {})
	for k in st:
		settings[k] = float(st[k])


func save_and_quit() -> void:
	save_game()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and state != "title":
		save_game()


# ---------------------------------------------------------------- audio

func play_swing(hit: bool) -> void:
	play_sfx("hit" if hit else "swing")
	if hit:
		_hitstop(0.06)


func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func play_sfx(sfx_name: String) -> void:
	if not sfx.has(sfx_name):
		return
	var p := sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % sfx_players.size()
	p.stream = sfx[sfx_name]
	p.pitch_scale = rng.randf_range(0.93, 1.07)
	p.play()


func _build_audio() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		p.bus = "SFX"
		add_child(p)
		sfx_players.append(p)
	var rate := 22050
	sfx["swing"] = _wav(_gen_noise_sweep(0.22, 0.05, 0.45, 0.6), rate)
	sfx["wind"] = _wav(_gen_noise_sweep(1.3, 0.02, 0.12, 0.9), rate)
	var hit := PackedFloat32Array()
	for i in int(rate * 0.2):
		var t := float(i) / rate
		hit.append(sin(TAU * 130.0 * t) * exp(-t * 22.0) * 0.8 + randf_range(-1, 1) * exp(-t * 35.0) * 0.5)
	sfx["hit"] = _wav(hit, rate)
	var pop := PackedFloat32Array()
	for i in int(rate * 0.14):
		var t := float(i) / rate
		pop.append(sin(TAU * (300.0 * t + 2500.0 * t * t)) * exp(-t * 14.0) * 0.6)
	sfx["pop"] = _wav(pop, rate)
	sfx["chime"] = _wav(_gen_notes([1318.5, 1760.0], 0.06, 0.4, 0.35), rate)
	sfx["heart"] = _wav(_gen_notes([659.3, 880.0, 1108.7], 0.07, 0.5, 0.35), rate)
	sfx["pearl"] = _wav(_gen_notes([587.3, 740.0, 880.0, 1174.7, 1480.0, 1760.0], 0.11, 1.6, 0.35), rate)
	var hurt := PackedFloat32Array()
	for i in int(rate * 0.28):
		var t := float(i) / rate
		var f := lerpf(420.0, 140.0, t / 0.28)
		hurt.append((1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.25 * (1.0 - t / 0.28))
	sfx["hurt"] = _wav(hurt, rate)
	var boom := PackedFloat32Array()
	var by := 0.0
	for i in int(rate * 0.6):
		var t := float(i) / rate
		by += 0.08 * (randf_range(-1, 1) - by)
		boom.append((by * 5.0 + sin(TAU * 60.0 * t) * 0.8) * exp(-t * 7.0))
	sfx["boom"] = _wav(boom, rate)
	sfx["splash"] = _wav(_gen_noise_sweep(0.45, 0.1, 0.5, 0.5), rate)
	sfx["tick"] = _wav(_gen_notes([1046.5], 0.0, 0.08, 0.2), rate)
	var thunder := PackedFloat32Array()
	var ty := 0.0
	for i in int(rate * 2.0):
		var t := float(i) / rate
		ty += 0.04 * (randf_range(-1, 1) - ty)
		thunder.append(ty * 6.0 * exp(-t * 1.8) * (0.6 + 0.4 * sin(t * 23.0)))
	sfx["thunder"] = _wav(thunder, rate)
	var whirr := PackedFloat32Array()
	var wy := 0.0
	for i in int(rate * 0.7):
		var t := float(i) / rate
		wy += 0.25 * (randf_range(-1, 1) - wy)
		var pulse := 0.5 + 0.5 * sin(TAU * 18.0 * t)
		whirr.append(wy * 1.6 * pulse * minf(t * 12.0, 1.0) * (1.0 - t / 0.7))
	sfx["whirr"] = _wav(whirr, rate)
	var clang := PackedFloat32Array()
	for i in int(rate * 0.4):
		var t := float(i) / rate
		var v := sin(TAU * 523.0 * t) * 0.5 + sin(TAU * 1307.0 * t) * 0.3 + sin(TAU * 2213.0 * t) * 0.2
		clang.append(v * 0.4 * exp(-t * 11.0) + randf_range(-1, 1) * 0.25 * exp(-t * 60.0))
	sfx["clang"] = _wav(clang, rate)
	var squawk := PackedFloat32Array()
	for i in int(rate * 0.35):
		var t := float(i) / rate
		var f := 900.0 + sin(TAU * 7.0 * t) * 250.0 - t * 900.0
		var saw := fmod(t * f, 1.0) * 2.0 - 1.0
		squawk.append(saw * 0.22 * sin(PI * t / 0.35) + randf_range(-1, 1) * 0.05)
	sfx["squawk"] = _wav(squawk, rate)
	var eerie := PackedFloat32Array()
	for i in int(rate * 2.5):
		var t := float(i) / rate
		var env := sin(PI * t / 2.5)
		eerie.append((sin(TAU * 220.0 * t + sin(TAU * 3.0 * t) * 4.0) * 0.5 + sin(TAU * 277.2 * t + sin(TAU * 2.2 * t) * 5.0) * 0.4) * 0.3 * env)
	sfx["eerie"] = _wav(eerie, rate)
	var roar := PackedFloat32Array()
	var ry := 0.0
	for i in int(rate * 1.2):
		var t := float(i) / rate
		ry += 0.08 * (randf_range(-1, 1) - ry)
		var f := 95.0 - t * 30.0
		var growl := (fmod(t * f, 1.0) * 2.0 - 1.0) * (0.6 + 0.4 * sin(TAU * 11.0 * t))
		roar.append((growl * 0.3 + ry * 2.5) * minf(t * 8.0, 1.0) * (1.0 - t / 1.2))
	sfx["roar"] = _wav(roar, rate)

	# Ocean ambience loop.
	var sea := PackedFloat32Array()
	var b := 0.0
	var n := rate * 6
	for i in n:
		b = b * 0.995 + randf_range(-1, 1) * 0.03
		var t := float(i) / rate
		sea.append(b * (0.55 + 0.45 * sin(TAU * t / 3.0)) * 1.4)
	var sea_p := AudioStreamPlayer.new()
	sea_ambience = sea_p
	sea_p.stream = _wav(sea, rate, true)
	sea_p.volume_db = -10.0
	sea_p.bus = "SFX"
	sea_p.autoplay = true
	add_child(sea_p)

	# Music: a sea shanty while exploring, a battle theme during the boss fight.
	music_sea = AudioStreamPlayer.new()
	music_sea.stream = load("res://audio/sea_theme.wav")
	music_sea.volume_db = -12.0
	music_sea.bus = "Music"
	music_sea.autoplay = true
	add_child(music_sea)
	music_boss = AudioStreamPlayer.new()
	music_boss.stream = load("res://audio/boss_theme.wav")
	music_boss.volume_db = -80.0
	music_boss.bus = "Music"
	add_child(music_boss)
	music_sky = AudioStreamPlayer.new()
	music_sky.stream = load("res://audio/sky_theme.wav")
	music_sky.volume_db = -80.0
	music_sky.bus = "Music"
	add_child(music_sky)
	music_cave = AudioStreamPlayer.new()
	music_cave.stream = load("res://audio/cave_theme.wav")
	music_cave.volume_db = -80.0
	music_cave.bus = "Music"
	add_child(music_cave)


func _update_music(delta: float) -> void:
	var boss_on: bool = hud.boss_name != ""
	if boss_on and not music_boss.playing:
		music_boss.play()
	var k := clampf(delta * 1.5, 0.0, 1.0)
	var cave_on := in_cave and not boss_on
	if cave_on and not music_cave.playing:
		music_cave.play()
	var sky_on: bool = not boss_on and not in_cave and state != "title" and player.global_position.y > 30.0
	if sky_on and not music_sky.playing:
		music_sky.play()
	music_sky.volume_db = lerpf(music_sky.volume_db, -11.0 if sky_on else -80.0, k)
	if not sky_on and music_sky.playing and music_sky.volume_db < -60.0:
		music_sky.stop()
	music_boss.volume_db = lerpf(music_boss.volume_db, -10.0 if boss_on else -80.0, k)
	music_cave.volume_db = lerpf(music_cave.volume_db, -11.0 if cave_on else -80.0, k)
	music_sea.volume_db = lerpf(music_sea.volume_db, -80.0 if boss_on or in_cave or sky_on else -12.0, k)
	if not cave_on and music_cave.playing and music_cave.volume_db < -60.0:
		music_cave.stop()
	if not boss_on and music_boss.playing and music_boss.volume_db < -60.0:
		music_boss.stop()


func _wav(samples: PackedFloat32Array, rate: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _gen_noise_sweep(length: float, a_min: float, a_max: float, amp: float) -> PackedFloat32Array:
	var rate := 22050
	var out := PackedFloat32Array()
	var y := 0.0
	var n := int(rate * length)
	for i in n:
		var p := float(i) / n
		var env := sin(PI * p)
		var a := lerpf(a_min, a_max, env)
		y += a * (randf_range(-1, 1) - y)
		out.append(y * env * amp * 2.0)
	return out


func _gen_notes(freqs: Array, gap: float, length: float, amp: float) -> PackedFloat32Array:
	var rate := 22050
	var out := PackedFloat32Array()
	out.resize(int(rate * length))
	for k in freqs.size():
		var start := int(k * gap * rate)
		for i in range(start, out.size()):
			var t := float(i - start) / rate
			out[i] += (sin(TAU * freqs[k] * t) + 0.3 * sin(TAU * freqs[k] * 2.0 * t)) * exp(-t * 7.0) * amp
	return out
