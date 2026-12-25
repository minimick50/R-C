class_name Dressing
extends Node3D
## The lived-in layer of every world: small composed scenes along the roads and out in the open (carts, camps, ruins, wrecks,
## street furniture), plus the hidden courier caches. Places are found with rays once the level's collision is ready, always
## in the same spots for the same world, and never on a road, in the water, against a building or on top of somebody.

const DIR := "dress/"

## Solid shapes: [width, height, depth] or [radius, height]. Models not listed can be walked through.
const SOLID := {
	"cart": [1.7, 1.3, 2.4], "log_pile": [2.4, 1.3, 2.3], "stump": [0.45, 0.65], "fallen_log": [4.6, 0.8, 0.8], "well": [1.1, 1.1],
	"rowboat": [1.4, 0.7, 3.8], "hay_bale": [1.3, 1.2, 1.2],
	"signpost": [0.12, 2.6], "postbox": [0.5, 1.7, 0.6], "ruin_column": [0.6, 3.4], "ruin_wall": [5.0, 1.6, 0.7],
	"ruin_head": [2.9, 2.6, 2.4], "milestone": [0.7, 1.2, 0.5], "shrine": [1.4, 1.8, 1.2],
	"wreck_pod": [3.4, 1.8, 5.2], "hover_truck": [1.7, 1.3, 2.6], "generator": [1.8, 1.1, 1.0], "cable_reel": [0.9, 1.2, 1.2],
	"pipe_stack": [2.5, 1.5, 3.8], "sat_dish": [0.5, 2.4], "antenna": [0.4, 5.0],
	"barrier": [2.2, 0.85, 0.6], "vending": [1.1, 2.1, 0.8], "planter": [2.2, 0.7, 0.9], "ac_unit": [1.2, 1.05, 0.9],
	"terminal": [0.4, 1.2], "ice_spikes": [0.8, 2.2], "cairn": [0.6, 1.3], "sled": [0.9, 0.8, 2.4],
	"skeleton": [0.6, 1.2, 5.6], "pots": [0.7, 0.8], "anchor": [2.2, 0.6, 1.0], "fish_traps": [1.7, 0.9, 0.7], "buoy": [0.65, 1.8],
	"telescope": [0.5, 1.5], "crystals": [0.8, 1.8], "vent": [0.85, 0.9], "parcel_heap": [1.1, 0.8],
	"fair/popcorn": [1.6, 2.4, 1.1], "fair/teacup": [1.7, 1.3], "fair/horse": [0.6, 1.0, 1.5], "fair/ticket_booth": [2.0, 2.6, 1.7],
	"props/prop_crate": [1.4, 1.2, 1.4], "props/prop_crate_wood": [1.4, 1.2, 1.4], "props/prop_barrel": [0.45, 1.1],
	"props/prop_bench": [2.1, 0.5, 0.6], "props/prop_campfire": [0.8, 0.3], "props/prop_tent": [2.8, 1.6, 3.4],
	"props/prop_fence": [2.5, 1.1, 0.12], "props/prop_container": [2.4, 2.2, 5.0], "props/prop_floodlight": [0.4, 4.0],
}

## Each scene: [radius it needs, [model, x, z, yaw, scale], ...]. Lights are ["light", x, z, height, colour, energy, reach].
const SCENES := {
	"signpost": [1.2, ["signpost", 0, 0, 0, 1.0]],
	"milestone": [0.9, ["milestone", 0, 0, 0, 1.0]],
	"cart_stop": [3.0, ["cart", 0, 0, 25, 1.0], ["props/prop_crate_wood", 2.0, 0.6, 12, 0.7],
	["props/prop_crate_wood", 1.7, -0.9, 48, 0.55], ["props/prop_barrel", -1.9, 0.8, 0, 0.9]],
	"woodcutter": [3.4, ["log_pile", -1.2, -0.8, 80, 1.0], ["stump", 1.5, 0.6, 30, 1.0], ["stump", 2.4, -1.6, 160, 0.75], ["fallen_log", 0.2, 2.6, 8, 0.8]],
	"fallen": [2.8, ["fallen_log", 0, 0, 20, 1.0], ["stump", 2.6, 1.0, 0, 0.8]],
	"rest": [2.6, ["props/prop_bench", 0, -0.6, 180, 1.0], ["milestone", 1.9, -0.7, 0, 1.0], ["props/prop_fence", -2.4, -1.1, 0, 1.0]],
	"camp": [3.6, ["props/prop_campfire", 0, 0.6, 0, 1.0], ["props/prop_tent", -0.6, -2.4, 6, 0.85],
	["props/prop_crate_wood", 2.3, -1.0, 30, 0.6], ["cart", 2.9, 1.7, 120, 0.8], ["light", 0, 0.6, 0.8, Color(1.0, 0.55, 0.22), 1.6, 8.0]],
	"farmyard": [3.6, ["hay_bale", -1.4, -0.6, 10, 1.0], ["hay_bale", 0.3, -1.4, 70, 1.0], ["hay_bale", -0.6, -0.9, 35, 0.92, 1.18],
	["cart", 2.0, 1.0, 200, 0.95], ["props/prop_fence", -2.9, 1.4, 90, 1.0], ["props/prop_fence", -1.6, 2.7, 0, 1.0]],
	"well": [2.6, ["well", 0, 0, 20, 1.0], ["props/prop_barrel", 1.7, 0.7, 0, 0.85], ["props/prop_bench", -0.3, 2.1, 0, 1.0]],
	"shrine": [2.0, ["shrine", 0, 0, 0, 1.0], ["props/prop_bench", 0, 2.4, 180, 0.9], ["light", 0, 0.7, 1.0, Color(1.0, 0.75, 0.4), 1.1, 6.0]],
	"arch": [3.6, ["ruin_arch", 0, 0, 0, 1.0], ["ruin_column", 3.4, -1.6, 40, 0.8]],
	"ruins": [5.4, ["ruin_wall", -2.0, -2.4, 0, 1.0], ["ruin_wall", 2.9, 0.4, 82, 0.85], ["ruin_column", -4.0, 1.0, 0, 1.0],
	["ruin_column", 0.2, 3.0, 70, 0.72], ["milestone", 0.0, -0.6, 10, 0.9]],
	"columns": [3.4, ["ruin_column", -1.7, 0, 0, 1.0], ["ruin_column", 1.9, 0.3, 90, 0.85], ["ruin_wall", 0.2, -2.4, 4, 0.7]],
	"face": [3.0, ["ruin_head", 0, 0, 0, 1.25], ["ruin_column", 3.0, -1.0, 20, 0.6]],
	"wreck": [4.6, ["wreck_pod", 0, 0, 30, 1.0], ["props/prop_crate", 3.4, 1.4, 20, 0.8], ["props/prop_crate", 2.7, 2.7, 65, 0.6],
	["cable_reel", -3.2, 1.6, 40, 0.8], ["light", 0, 0, 1.6, Color(1.0, 0.42, 0.15), 1.0, 7.0]],
	"depot": [4.0, ["hover_truck", -1.6, 0.4, 14, 1.15], ["props/prop_crate", 1.4, -0.8, 8, 1.0], ["props/prop_crate", 1.5, 0.9, 40, 0.8],
	["props/prop_barrel", 2.8, -0.2, 0, 1.0], ["props/prop_barrel", 2.7, 1.0, 0, 1.0], ["cable_reel", 0.4, 2.4, 100, 0.9]],
	"pipes": [3.4, ["pipe_stack", -0.6, 0, 12, 1.0], ["cable_reel", 2.4, 1.2, 20, 1.0], ["generator", 2.3, -1.4, 100, 0.9]],
	"power": [2.8, ["generator", 0, 0, 0, 1.1], ["props/prop_floodlight", -1.9, -0.9, 30, 0.85], ["cable_reel", 1.9, 0.9, 60, 0.8],
	["light", -1.6, -0.2, 3.4, Color(1.0, 0.88, 0.65), 1.4, 10.0]],
	"relay": [2.6, ["sat_dish", 0, 0, 0, 1.1], ["generator", 2.0, 0.7, 80, 0.75], ["antenna", -1.6, -1.0, 0, 0.8]],
	"antenna": [1.6, ["antenna", 0, 0, 0, 1.0], ["props/prop_crate", 1.3, 0.4, 24, 0.55]],
	"checkpoint": [3.4, ["barrier", -1.5, 0, 8, 1.0], ["barrier", 1.3, 0.4, -10, 1.0], ["props/prop_barrel", 0, -1.3, 0, 1.0],
	["props/prop_crate", -1.9, -1.6, 20, 0.8]],
	"ice": [2.4, ["ice_spikes", 0, 0, 0, 1.1], ["ice_spikes", 1.9, 0.8, 130, 0.6]],
	"ice_big": [3.6, ["ice_spikes", 0, 0, 0, 1.9], ["ice_spikes", 2.6, -1.0, 80, 1.1], ["ice_spikes", -2.2, 1.4, 200, 0.8]],
	"cairn": [1.2, ["cairn", 0, 0, 0, 1.0]],
	"sledge": [2.8, ["sled", 0, 0, 30, 1.0], ["cairn", 2.2, -0.8, 0, 0.8], ["props/prop_crate_wood", -1.8, 0.9, 20, 0.6]],
	"ice_camp": [3.6, ["props/prop_tent", 0, -1.8, 0, 0.9], ["props/prop_campfire", 0.2, 1.4, 0, 0.9], ["sled", 2.7, 0.2, 170, 1.0],
	["cairn", -2.6, 1.0, 0, 1.0], ["light", 0.2, 1.4, 0.8, Color(1.0, 0.55, 0.22), 1.8, 9.0]],
	"bones": [4.2, ["skeleton", 0, 0, 25, 1.0]],
	"bones_big": [6.8, ["skeleton", 0, 0, 25, 1.75]],
	"pots": [1.6, ["pots", 0, 0, 0, 1.1], ["pots", 1.3, -0.6, 140, 0.8]],
	"flags": [3.8, ["flag_line", 0, 0, 0, 1.0], ["shrine", 0.2, -1.8, 0, 0.9], ["pots", 2.0, -1.6, 0, 0.8]],
	"caravan": [4.0, ["cart", -1.6, 0.4, 100, 1.1], ["cart", 1.7, -1.2, 60, 1.0], ["pots", 1.8, 1.6, 20, 1.0],
	["props/prop_campfire", -0.2, 2.7, 0, 0.8], ["props/prop_crate_wood", -2.9, -1.5, 15, 0.8]],
	"vents": [3.0, ["vent", 0, 0, 0, 1.3], ["vent", 2.1, 0.9, 140, 0.75], ["light", 0, 0, 1.8, Color(1.0, 0.4, 0.12), 1.8, 9.0]],
	"boat": [2.8, ["rowboat", 0, 0, 25, 1.0], ["fish_traps", 1.9, 0.9, 40, 0.9]],
	"catch": [2.4, ["fish_traps", 0, 0, 0, 1.0], ["buoy", -1.5, 0.6, 0, 0.8], ["props/prop_barrel", 1.6, -0.9, 0, 0.9]],
	"anchor": [2.6, ["anchor", 0, 0, 20, 1.2], ["buoy", -1.7, 1.0, 0, 0.9]],
	"stargazer": [2.6, ["telescope", 0, 0, 30, 1.2], ["props/prop_bench", 1.2, 1.6, 200, 0.9], ["milestone", -1.8, 0.3, 0, 0.9]],
	"crystals": [2.4, ["crystals", 0, 0, 0, 1.1], ["crystals", 1.7, 0.9, 120, 0.6], ["light", 0, 0.3, 1.4, Color(0.4, 0.85, 1.0), 1.4, 8.0]],
	"crystals_big": [3.6, ["crystals", 0, 0, 0, 2.0], ["crystals", 2.6, 1.0, 70, 1.0], ["crystals", -2.2, -1.2, 190, 0.8],
	["light", 0, 0.4, 2.2, Color(0.4, 0.85, 1.0), 2.0, 12.0]],
	"parcels": [2.4, ["parcel_heap", 0, 0, 0, 1.2], ["postbox", 1.8, 0.6, -20, 1.0]],
	"parcels_big": [4.2, ["parcel_heap", 0, 0, 0, 2.1], ["parcel_heap", 2.9, 1.0, 80, 1.1], ["cart", -2.9, 1.2, 150, 1.0], ["postbox", 1.6, 2.8, 10, 1.0]],
	"postbox": [1.0, ["postbox", 0, 0, 0, 1.0]],
	"fair_cart": [2.4, ["fair/popcorn", 0, 0, 0, 1.1], ["props/prop_bench", 2.2, 0.4, -20, 0.9]],
	"fair_balloons": [1.6, ["fair/balloons", 0, 0, 0, 1.2], ["props/prop_crate_wood", 0.9, 0.5, 20, 0.6]],
	"fair_teacup": [2.6, ["fair/teacup", 0, 0, 0, 1.0]],
	"fair_horse": [1.8, ["fair/horse", 0, 0, 0, 1.1, 0.9], ["planter", 0, -1.3, 0, 0.8]],
	"fair_booth": [2.6, ["fair/ticket_booth", 0, 0, 0, 1.15], ["barrier", -2.2, 1.0, 40, 0.8]],
	"vending": [1.4, ["vending", 0, 0, 0, 1.0]],
	"planter": [1.5, ["planter", 0, 0, 0, 1.0]],
	"planters": [2.4, ["planter", 0, 0, 0, 1.0], ["props/prop_bench", 0.0, 1.2, 0, 1.0]],
	"ac": [1.6, ["ac_unit", -0.5, 0, 0, 1.0], ["ac_unit", 0.9, 0.1, 0, 0.85]],
	"kiosk": [1.0, ["terminal", 0, 0, 0, 1.0]],
	"dish": [1.7, ["sat_dish", 0, 0, 0, 0.9]],
	"parked": [2.2, ["hover_truck", 0, 0, 0, 1.15]],
	"cargo": [2.2, ["props/prop_crate", -0.8, 0, 8, 1.0], ["props/prop_crate", 0.9, 0.2, 40, 0.8], ["props/prop_barrel", 0.2, 1.3, 0, 1.0]],
}

## Every world: what stands by its roads, what is out in the open (with how many), stone and rock colours.
const WORLDS := {
	"verdance": {"road": ["signpost", "cart_stop", "rest", "milestone", "woodcutter", "fallen", "shrine", "columns", "wreck", "checkpoint"],
	"wild": {"ruins": 3, "arch": 3, "fallen": 7, "camp": 2, "wreck": 2, "face": 2, "woodcutter": 3, "columns": 3},
	"stone": Color(0.52, 0.55, 0.46), "rock": Color(0.44, 0.46, 0.42)},
	"tessaly": {"road": ["cairn", "signpost", "sledge", "ice", "ice_camp", "power", "cairn", "wreck", "ice"],
	"wild": {"ice_big": 9, "ice": 8, "ice_camp": 2, "wreck": 2, "columns": 2, "relay": 2, "bones": 1}, "stone": Color(0.66, 0.74, 0.86),
	"rock": Color(0.5, 0.56, 0.66)},
	"solenne": {"road": ["pots", "signpost", "caravan", "flags", "milestone", "bones", "columns", "pots", "wreck"],
	"wild": {"bones_big": 3, "bones": 3, "ruins": 4, "arch": 3, "face": 2, "caravan": 2, "columns": 3}, "stone": Color(0.82, 0.64, 0.46),
	"rock": Color(0.7, 0.46, 0.32)},
	"embrys": {"road": ["pipes", "power", "vents", "depot", "checkpoint", "cargo", "signpost"],
	"wild": {"vents": 12, "wreck": 3, "pipes": 3, "bones": 2, "relay": 2}, "stone": Color(0.36, 0.3, 0.32),
	"rock": Color(0.26, 0.21, 0.22)},
	"oriel": {"road": ["boat", "catch", "signpost", "rest", "anchor", "pots", "shrine", "catch"],
	"wild": {"boat": 6, "anchor": 4, "catch": 4, "columns": 4, "arch": 3, "face": 1, "wreck": 2}, "stone": Color(0.84, 0.8, 0.76),
	"rock": Color(0.62, 0.62, 0.62)},
	"kaldra": {"road": ["depot", "pipes", "checkpoint", "face", "power", "milestone", "columns"],
	"wild": {"face": 5, "ruins": 5, "columns": 4, "arch": 4, "wreck": 2, "relay": 2}, "stone": Color(0.66, 0.44, 0.34),
	"rock": Color(0.5, 0.32, 0.25)},
	"meridian": {"road": ["flags", "stargazer", "caravan", "crystals", "milestone", "camp", "shrine", "signpost"],
	"wild": {"crystals_big": 5, "crystals": 9, "stargazer": 3, "columns": 3, "arch": 2, "camp": 2, "bones": 1},
	"stone": Color(0.52, 0.46, 0.58), "rock": Color(0.36, 0.31, 0.4)},
	"seren": {"road": ["shrine", "columns", "crystals", "rest", "milestone", "planters"],
	"wild": {"arch": 5, "columns": 6, "face": 3, "ruins": 3, "crystals": 5}, "stone": Color(0.88, 0.86, 0.8),
	"rock": Color(0.6, 0.62, 0.58)},
	"haven": {"road": ["farmyard", "signpost", "cart_stop", "postbox", "well", "rest", "woodcutter", "milestone", "checkpoint", "farmyard"],
	"wild": {"farmyard": 5, "fallen": 5, "woodcutter": 4, "arch": 2, "ruins": 2, "camp": 2, "wreck": 3, "boat": 2},
	"stone": Color(0.6, 0.6, 0.54), "rock": Color(0.48, 0.49, 0.46)},
	"vesper": {"road": ["checkpoint", "power", "relay", "cargo", "pipes", "antenna", "signpost", "wreck"],
	"wild": {"wreck": 5, "relay": 4, "antenna": 5, "pipes": 3, "columns": 3, "ruins": 2, "depot": 2}, "stone": Color(0.46, 0.46, 0.52),
	"rock": Color(0.36, 0.35, 0.39)},
	"farthing": {"road": ["postbox", "parcels", "cart_stop", "signpost", "parcels_big", "rest", "farmyard", "postbox"],
	"wild": {"parcels_big": 9, "parcels": 7, "fallen": 5, "arch": 2, "cart_stop": 4, "columns": 2}, "stone": Color(0.76, 0.68, 0.56),
	"rock": Color(0.6, 0.53, 0.45)},
	"jubilee": {"road": ["fair_cart", "rest", "fair_balloons", "signpost", "planters", "fair_teacup", "postbox", "fair_booth"],
	"wild": {"fair_teacup": 7, "fair_balloons": 7, "fair_horse": 8, "fair_cart": 5, "arch": 3, "columns": 4, "face": 2},
	"stone": Color(0.7, 0.62, 0.72), "rock": Color(0.45, 0.42, 0.55)},
	"halcyon": {"road": [], "deck": {"planters": 9, "planter": 8, "vending": 6, "kiosk": 5, "cargo": 8, "ac": 14, "dish": 6, "antenna": 5,
	"parked": 5, "power": 2}, "wild": {}, "stone": Color(0.78, 0.78, 0.8), "rock": Color(0.6, 0.6, 0.62)},
}

const CACHES := 4
const REACH := 170.0

var world := ""
var placed: Array = []        # Vector3(x, z, radius) of everything put down, so that nothing overlaps
var made := {}                # scene name -> how many
var caches: Array = []        # {node, id, open}
var finished := false
var _rng := RandomNumberGenerator.new()
var _space: PhysicsDirectSpaceState3D
var _palette := {}
var _path := Callable()
var _keep: Array = []
var _shape := SphereShape3D.new()
var _beep := 0.0
var _player: Node3D

static func add_to(scene: Node) -> void:
	if scene == null or not (scene is Node3D) or not ("player" in scene) or not WORLDS.has(Game.location) or scene.has_node("Dressing"):
		return
	var d := Dressing.new()
	d.name = "Dressing"
	d.world = Game.location
	scene.add_child(d)
	Wildlife.add_to(scene, Game.location)

func _ready() -> void:
	_rng.seed = hash("dressing" + world)
	var w: Dictionary = WORLDS[world]
	var stone: Color = w["stone"]
	_palette = {"masonry": stone, "stone": stone.lightened(0.12), "rock": w["rock"]}
	if world in ["tessaly", "embrys", "kaldra", "vesper", "solenne"]:
		_palette["plain_green"] = {"tessaly": Color(0.9, 0.95, 1.0), "embrys": Color(0.3, 0.2, 0.18), "kaldra": Color(0.7, 0.4, 0.22),
			"vesper": Color(0.3, 0.38, 0.36), "solenne": Color(0.8, 0.62, 0.4)}[world]
	elif world == "meridian":
		_palette["plain_green"] = Color(0.4, 0.34, 0.6)
	elif world == "farthing":
		_palette["plain_green"] = Color(0.76, 0.4, 0.22)
	for i in 4:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	_space = get_world_3d().direct_space_state
	_path = {"verdance": Mossgate.bare, "tessaly": FrostStation.bare, "solenne": Saltreach.bare, "embrys": CinderRest.bare,
		"oriel": LumenReach.bare, "kaldra": Anvilhome.bare, "meridian": Twilight.path_distance, "seren": SerenGarden.bare,
		"haven": HavenTown.bare, "vesper": Stormwatch.bare, "farthing": Postlands.bare_distance,
		"jubilee": Fairground.bare_distance}.get(world, Callable())
	_player = get_tree().get_first_node_in_group("player")
	_find_keep_clear()
	if w.has("deck"):
		await _dress_decks(w["deck"])
	else:
		await _dress_roads(w["road"])
		await _dress_wild(w["wild"])
		var more := Frontier.plan(world)
		if more and is_inside_tree():
			await _dress_roads(w["road"], more.roads.slice(1))
			await _dress_wild(w["wild"], more)
	if is_inside_tree():
		await _hide_caches()
	finished = is_inside_tree()

func _find_keep_clear() -> void:
	for m in Game.markers.values():
		if is_instance_valid(m) and m is Node3D:
			_keep.append([(m as Node3D).global_position, 5.0])
	for g in ["enemy", "npc", "interactable", "updraft", "tether_anchor", "boss"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D:
				_keep.append([(n as Node3D).global_position, 4.0 if g != "boss" else 26.0])
	for n in get_tree().get_nodes_in_group("keep_clear"):
		_keep.append([(n as Node3D).global_position, 12.0])
	if _player:
		_keep.append([_player.global_position, 7.0])

func _clear_of_people(p: Vector3, r: float) -> bool:
	if StarFloor.covers(Vector2(p.x, p.z), r):
		return false
	for k in _keep:
		var q: Vector3 = k[0]
		if Vector2(p.x - q.x, p.z - q.z).length() < r + float(k[1]) and absf(p.y - q.y) < 14.0:
			return false
	for k in placed:
		if Vector2(p.x - k.x, p.z - k.y).length() < r + k.z + 1.5:
			return false
	return true

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))

## The bare ground at x, z, or an empty dictionary if something is built there.
func _ground(x: float, z: float) -> Dictionary:
	var h := Terrain.height_at(x, z)
	if h < -40.0 or (Terrain.water_level > -50.0 and h < Terrain.water_level + 0.5):
		return {}
	var hit := _ray(Vector3(x, h + 34.0, z), Vector3(x, h - 1.0, z))
	if hit.is_empty() or absf(hit.position.y - h) > 0.4 or hit.normal.y < 0.86:
		return {}
	return hit

## Whether a scene of radius r fits at x, z. Returns its height, or -999.
func _fits(x: float, z: float, r: float, gap: float) -> float:
	if (absf(x) > REACH or absf(z) > REACH) and (Frontier.here == null or not Frontier.inside(x, z, 0.8) or Frontier.here.is_bare(x, z)):
		return -999.0
	if _path.is_valid() and float(_path.call(Vector2(x, z))) < r + gap:
		return -999.0
	var mid := _ground(x, z)
	if mid.is_empty() or absf(mid.position.y - Terrain.height_at(x, z)) > 0.16 or not _clear_of_people(mid.position, r):
		return -999.0
	for k in 6:
		var a := k * TAU / 6.0
		var g := _ground(x + cos(a) * r, z + sin(a) * r)
		if g.is_empty() or absf(g.position.y - mid.position.y) > 0.3 + r * 0.24:
			return -999.0
	_shape.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.collision_mask = 1
	q.transform.origin = mid.position + Vector3.UP * (r * 1.35 + 0.7)
	if not _space.intersect_shape(q, 1).is_empty():
		return -999.0
	return mid.position.y

func _breathe() -> bool:
	if not is_inside_tree():
		return false
	await get_tree().process_frame
	if not is_inside_tree():
		return false
	_space = get_world_3d().direct_space_state
	return true

func _dress_roads(names: Array, roads := []) -> void:
	if names.is_empty():
		return
	var turn := 0
	var n := 0
	var step: float = [44.0, 30.0, 24.0][Game.quality]
	if roads.is_empty():
		roads = {"seren": Garden.PATHS, "vesper": Stormfront.PATHS}.get(world, Contracts.roads(world))
	for road in roads:
		var left := 9.0
		for i in (road as Array).size() - 1:
			var a: Vector2 = road[i]
			var b: Vector2 = road[i + 1]
			var along := (b - a).normalized()
			var side := Vector2(-along.y, along.x)
			var at := left
			while at < a.distance_to(b):
				var id: String = names[turn % names.size()]
				var r: float = SCENES[id][0]
				var done := false
				for k in 6:
					var s := 1.0 if (turn + k) % 2 == 0 else -1.0
					var p := a + along * (at + (k / 2) * 3.0) + side * s * (r + 2.6 + (k % 3) * 1.2)
					if _fits(p.x, p.y, r, 1.8) > -900.0:
						# Face the road
						_build(id, Vector3(p.x, 0, p.y), rad_to_deg(atan2(-side.x * s, -side.y * s)) + _rng.randf_range(-14.0, 14.0))
						done = true
						break
				if done:
					turn += 1
				at += step if done else 7.0
				n += 1
				if n % 5 == 0 and not await _breathe():
					return
			left = maxf(6.0, at - a.distance_to(b))

func _dress_wild(list: Dictionary, more: Frontier.Plan = null) -> void:
	var thin: float = [0.5, 0.8, 1.0][Game.quality]
	var n := 0
	for id in list:
		var r: float = SCENES[id][0]
		for i in int(ceil(int(list[id]) * thin * (0.5 if more else 1.0))):
			for k in 40:
				var x := _rng.randf_range(-REACH, REACH)
				var z := _rng.randf_range(-REACH, REACH)
				if more:
					x = more.mid.x + _rng.randf_range(-0.8, 0.8) * more.half
					z = more.mid.y + _rng.randf_range(-0.8, 0.8) * more.half
				n += 1
				if n % 14 == 0 and not await _breathe():
					return
				if _fits(x, z, r, 7.0) > -900.0:
					_build(id, Vector3(x, 0, z), _rng.randf() * 360.0)
					break

## Halcyon has no ground, only decks and rooftops: things stand against a wall or a railing, leaving the middle to walk in.
func _dress_decks(list: Dictionary) -> void:
	var thin: float = [0.5, 0.8, 1.0][Game.quality]
	var n := 0
	for id in list:
		var r: float = SCENES[id][0]
		for i in int(ceil(int(list[id]) * thin)):
			for k in 160:
				var x := _rng.randf_range(-150.0, 150.0)
				var z := _rng.randf_range(-150.0, 150.0)
				n += 1
				if n % 24 == 0 and not await _breathe():
					return
				var top := _ray(Vector3(x, 120, z), Vector3(x, -30, z))
				if top.is_empty() or top.normal.y < 0.98 or not (top.collider is StaticBody3D) or not _clear_of_people(top.position, r + 1.0):
					continue
				var y: float = top.position.y
				var flat := true
				for q in 8:
					var a := q * TAU / 8.0
					var g := _ray(Vector3(x + cos(a) * r, y + 1.6, z + sin(a) * r), Vector3(x + cos(a) * r, y - 0.5, z + sin(a) * r))
					if g.is_empty() or absf(g.position.y - y) > 0.06:
						flat = false
						break
				if not flat:
					continue
				# Backed by a wall or an edge on one side, with room to walk on the other
				var back := -1.0
				for q in 8:
					var a := q * TAU / 8.0
					var d := Vector3(cos(a), 0, sin(a))
					var here := Vector3(x, y + 0.9, z)
					var wall := _ray(here, here + d * (r + 1.0))
					var drop := _ray(here + d * (r + 1.1), here + d * (r + 1.1) + Vector3.DOWN * 3.0)
					var open := _ray(here, here - d * (r + 4.0))
					var floor_ := _ray(here - d * (r + 3.2), here - d * (r + 3.2) + Vector3.DOWN * 1.3)
					if (not wall.is_empty() or drop.is_empty()) and open.is_empty() and not floor_.is_empty():
						back = a
						break
				if back < 0.0:
					continue
				_build(id, Vector3(x, y, z), rad_to_deg(atan2(-cos(back), -sin(back))), true)
				break

func _build(id: String, at: Vector3, yaw: float, deck := false) -> void:
	var s: Array = SCENES[id]
	var root := Node3D.new()
	root.name = id
	add_child(root)
	root.position = Vector3(at.x, 0, at.z)
	root.rotation.y = deg_to_rad(yaw)
	made[id] = int(made.get(id, 0)) + 1
	placed.append(Vector3(at.x, at.z, s[0]))
	for i in range(1, s.size()):
		var e: Array = s[i]
		var flat := root.transform * Vector3(e[1], 0, e[2])
		var y := at.y
		var up := Vector3.UP
		if not deck:
			var g := _ground(flat.x, flat.z)
			if g.is_empty():
				continue
			y = g.position.y
			up = g.normal
		if e[0] == "light":
			if Game.quality > 0:
				var l := Build.light(root, Vector3(e[1], y + float(e[3]), e[2]), e[4], e[5], e[6])
				l.distance_fade_enabled = true
				l.distance_fade_begin = 45.0
				l.distance_fade_length = 12.0
			continue
		var m := _piece(root, e[0], Vector3(e[1], y - 0.03, e[2]), float(e[3]) + _rng.randf_range(-5.0, 5.0), float(e[4]))
		if e.size() > 5:
			m.position.y += float(e[5])
		elif up.y < 0.995 and not (e[0] in ["signpost", "postbox", "antenna", "sat_dish", "flag_line", "ruin_arch", "ruin_column", "props/prop_floodlight"]):
			# Low things lie along the slope
			var lean := (root.global_basis.inverse() * up).normalized()
			m.basis = Basis(Quaternion(Vector3.UP, lean)) * m.basis

func _piece(root: Node3D, id: String, at: Vector3, yaw: float, s: float) -> Node3D:
	var body: Node3D
	var shape: Array = SOLID.get(id, [])
	if shape.is_empty() and id != "ruin_arch":
		body = Node3D.new()
	else:
		body = StaticBody3D.new()
	root.add_child(body)
	body.position = at
	body.rotation.y = deg_to_rad(yaw)
	if id == "ruin_arch":
		for x in [-1.9, 1.9]:
			Build.collider_box(body, Vector3(1.0, 3.4, 1.0) * s, Vector3(x * s, 1.7 * s, 0))
	elif shape.size() == 2:
		Build.collider_cyl(body, shape[0] * s, shape[1] * s, Vector3(0, shape[1] * s * 0.5, 0))
	elif shape.size() == 3:
		Build.collider_box(body, Vector3(shape[0], shape[1], shape[2]) * s, Vector3(0, shape[1] * s * 0.5, 0))
	var pal := _palette.duplicate()
	if id in ["cart", "hover_truck", "generator", "rowboat", "props/prop_crate", "pipe_stack"]:
		pal["paint_body"] = [Color(0.92, 0.7, 0.2), Color(0.82, 0.3, 0.2), Color(0.25, 0.5, 0.66), Color(0.38, 0.58, 0.36),
			Color(0.86, 0.84, 0.76)][_rng.randi() % 5]
	if world == "embrys" and id == "bones":
		pal["bone"] = Color(0.5, 0.42, 0.38)
	if world == "meridian" and id == "crystals":
		pal["glow_cool"] = [Color(0.5, 0.6, 1.0), Color(0.85, 0.5, 1.0), Color(0.35, 0.9, 1.0)][_rng.randi() % 3]
	var m := Models.place(body, id if id.contains("/") else DIR + id, Vector3.ZERO, 0.0, s, pal)
	var far := 150.0 if id in ["ruin_arch", "ruin_head", "ruin_column", "ruin_wall", "wreck_pod", "antenna", "sat_dish", "ice_spikes",
		"crystals", "skeleton", "parcel_heap", "props/prop_tent"] else 85.0
	for g in Surf.meshes(m):
		(g as GeometryInstance3D).visibility_range_end = far * (0.7 if Game.quality == 0 else 1.0)
		(g as GeometryInstance3D).visibility_range_end_margin = 6.0
	return body

# ------------------------------------------------------------------ courier caches
static func cache_count(w := "") -> int:
	var n := 0
	for k in (WORLDS.keys() if w == "" else [w]):
		for i in CACHES:
			if Game.flags.has("cache_%s_%d" % [k, i]):
				n += 1
	return n

func _hide_caches() -> void:
	# A separate dice roll, so that picture quality never moves them
	_rng.seed = hash("cache" + world)
	var deck: bool = WORLDS[world].has("deck")
	for i in CACHES:
		for k in 260:
			var x := _rng.randf_range(-REACH, REACH) * (0.85 if deck else 1.0)
			var z := _rng.randf_range(-REACH, REACH) * (0.85 if deck else 1.0)
			if k % 16 == 15 and not await _breathe():
				return
			var y := -999.0
			if deck:
				var top := _ray(Vector3(x, 120, z), Vector3(x, -30, z))
				if not top.is_empty() and top.normal.y > 0.98 and _clear_of_people(top.position, 1.0) and _near_marker(top.position):
					y = top.position.y
					for q in 4:
						var g := _ray(Vector3(x + cos(q * PI * 0.5), y + 1.0, z + sin(q * PI * 0.5)),
							Vector3(x + cos(q * PI * 0.5), y - 0.4, z + sin(q * PI * 0.5)))
						if g.is_empty() or absf(g.position.y - y) > 0.06:
							y = -999.0
							break
			else:
				y = _fits(x, z, 1.0, 16.0 if k < 180 else 9.0)
			if y < -900.0:
				continue
			var id := "cache_%s_%d" % [world, i]
			placed.append(Vector3(x, z, 1.0))
			var n := Models.place(self, DIR + "cache", Vector3(x, y - 0.02, z), _rng.randf() * 360.0, 1.0, {"paint_body": Color(0.86, 0.28, 0.2)})
			var open := Game.flags.has(id)
			if open:
				(n.find_child("lid", true, false) as Node3D).rotation.x = -1.9
			else:
				var glow := Build.light(n, Vector3(0, 0.9, 0.3), Color(0.4, 0.92, 1.0), 0.9, 5.0)
				glow.name = "Lamp"
			caches.append({"node": n, "id": id, "open": open})
			break

## On Halcyon a cache must be somewhere that can be walked or tethered to: level with a place the game already sends you.
func _near_marker(p: Vector3) -> bool:
	for m in Game.markers.values():
		if is_instance_valid(m) and m is Node3D:
			var q := (m as Node3D).global_position
			if absf(q.y - p.y) < 2.5 and Vector2(q.x - p.x, q.z - p.z).length() < 34.0:
				return true
	return false

func _process(delta: float) -> void:
	if not finished or not is_instance_valid(_player):
		return
	_beep -= delta
	for c in caches:
		if c["open"]:
			continue
		var n: Node3D = c["node"]
		var d := n.global_position.distance_to(_player.global_position)
		if d < 1.9:
			_open(c)
		elif d < (52.0 if Mastery.rank("ears") > 0 else 26.0) and _beep <= 0.0:
			_beep = clampf(d / 14.0, 0.28, 1.8)
			Sfx.play_at("tell_target", n.global_position + Vector3.UP, -8.0, 1.5)
			if not Game.flags.has("cache_hint"):
				Game.flags["cache_hint"] = true
				Game.notify.emit("Pip hears a courier's beacon nearby. Follow the beeps.", UI.CYAN)

func _open(c: Dictionary) -> void:
	c["open"] = true
	Game.flags[c["id"]] = true
	var n: Node3D = c["node"]
	n.get_node("Lamp").queue_free()
	var lid := n.find_child("lid", true, false) as Node3D
	lid.create_tween().tween_property(lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("pick_item", 0.0)
	FX.sparks(n.global_position + Vector3.UP * 0.9, Color(1.0, 0.85, 0.4), 22, 5.0)
	var tier: int = maxi(0, Game.WORLD_ORDER.find(world))
	var pay := 60 + 20 * tier
	Game.add_credits(pay)
	Game.add_xp(40 + 10 * tier)
	var got := cache_count(world)
	Game.notify.emit("Lost courier cache %d of %d: +%d credits" % [got, maxi(got, caches.size()), pay], UI.GOLD)
	if got == caches.size():
		Game.add_credits(pay * 2)
		Game.notify.emit("Every cache on this world found: +%d credits" % (pay * 2), UI.GOLD)
	Album.check()
	Game.save_game()
