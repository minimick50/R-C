extends RefCounted
## Mission definitions. Each stage has objective text and the world marker the HUD points at.

## Where each has to be done. One that is not here can be done anywhere.
const HOMES := {
	"verdance": ["touchdown", "signed_for", "off_the_map", "observatory", "liftoff", "glowfruit", "bounty", "canopy", "old_letters"],
	"halcyon": ["port_of_call", "hostile_takeover", "the_archive", "gauntlet", "lost_mail", "last_whale", "fallen_stars"],
	"tessaly": ["cold_landing", "white_out", "deep_cut", "cold_heart", "weather_eyes", "frostjaw", "iron_whale", "frozen_post"],
	"solenne": ["far_side", "dead_air", "sunspire", "hostile_director", "dry_spell", "express", "drowned_city", "city_tablets"],
	"embrys": ["lane_seven", "cold_feet", "refinery_run", "heart_of_forge", "glass_act", "slagjaw", "glassworks", "small_birds"],
	"oriel": ["deep_water", "light_work", "siege_lines", "ascendant", "pearl_diver", "hesk", "shoals", "sea_glass"],
	"kaldra": ["foundry_fall", "heavy_lifting", "board_meeting", "great_forge", "spare_parts", "grinder", "boneyard", "lost_gears"],
	"meridian": ["off_the_edge", "the_long_road", "toll_road", "the_lantern", "wayfinding", "collector", "hollow", "lamp_flies"],
	"seren": ["the_garden", "bloom_spires", "hostile_acquisition", "the_heartseed", "seedkeeping", "underwriter", "first_song", "loose_notes"],
	"haven": ["homecoming", "signal_boost", "repossession", "final_notice", "lost_parcels", "bailiff", "dead_letters", "harvest", "woollies"],
	"vesper": ["stormwatch", "lightning_rods", "boarding_party", "eye_of_the_storm", "stray_sondes", "quartermaster", "long_glide", "snapped_strings"],
	"farthing": ["returns_desk", "three_seals", "special_delivery", "the_last_post", "wish_you_were_here", "stamp_collector", "night_mail", "left_luggage"],
	"jubilee": ["roll_up", "three_bulbs", "the_big_top", "runaway_prizes", "the_juggler", "crazy_green", "lost_ducks"],
}
const PLACES := {
	"verdance": "Verdance",
	"halcyon": "Port Halcyon",
	"tessaly": "Tessaly",
	"solenne": "Solenne",
	"embrys": "Embrys",
	"oriel": "Oriel",
	"kaldra": "Kaldra",
	"meridian": "Meridian",
	"seren": "Seren",
	"haven": "Haven Falls",
	"vesper": "Vesper",
	"farthing": "Farthing",
	"jubilee": "Jubilee",
}

static func home(id: String) -> String:
	if id.begins_with("um_"):
		return id.trim_prefix("um_")
	for w: String in HOMES:
		if id in HOMES[w]:
			return w
	return ""

const QUESTS := {
	"touchdown": {
		"title": "Touchdown", "main": true, "next": "signed_for",
		"summary": "The Tuppence set down hard in the Verdance jungle. There's a delivery to make in the frontier town of Mossgate.",
		"stages": [
			{"text": "Grab your gear from the Tuppence's cargo hatch", "marker": "ship_hatch"},
			{"text": "Follow the trail north to Mossgate", "marker": "town_gate_south"},
		],
		"reward": {"xp": 40},
	},
	"signed_for": {
		"title": "Signed For", "main": true, "next": "off_the_map",
		"summary": "The parcel is addressed to Dr. Ilsa Varn, care of the Mossgate trading post.",
		"stages": [
			{"text": "Deliver the parcel to Quartermaster Dez at the trading post", "marker": "npc_dez"},
			{"text": "Speak to Marshal Oona Reyes at the command post", "marker": "npc_oona"},
		],
		"reward": {"xp": 50, "credits": 40},
	},
	"off_the_map": {
		"title": "Off the Map", "main": true, "next": "observatory",
		"summary": "Dr. Varn went out to survey the old observatory ruins and her comms went silent. Krell Consolidated's excavation machines have been tearing up that part of the jungle.",
		"stages": [
			{"text": "Meet Ranger Kito at the north gate", "marker": "npc_kito"},
			{"text": "Hit the practice targets with the crossbow", "marker": "kito_targets", "count": 3},
			{"text": "Follow the north trail to Dr. Varn's camp", "marker": "camp"},
			{"text": "Search the camp for clues", "marker": "camp_clue", "count": 3},
			{"text": "Head to the Sunken Observatory", "marker": "ruins_entry"},
		],
		"reward": {"xp": 120, "credits": 60},
	},
	"observatory": {
		"title": "The Sunken Observatory", "main": true, "next": "liftoff",
		"summary": "Krell's machines have sealed Dr. Varn inside the observatory. The old resonance pylons control the courtyard gate.",
		"stages": [
			{"text": "Shoot the crystals to power the resonance pylons", "marker": "pylon", "count": 3},
			{"text": "Enter the observatory courtyard", "marker": "courtyard"},
			{"text": "Defeat the Krell Excavator", "marker": "boss"},
			{"text": "Free Dr. Varn from the observatory", "marker": "ilsa"},
		],
		"reward": {"xp": 250, "credits": 150},
	},
	"liftoff": {
		"title": "Liftoff", "main": true, "next": "port_of_call",
		"summary": "Dr. Varn's relic points to the Archive on Port Halcyon. Time to get the Tuppence back in the sky.",
		"stages": [
			{"text": "Report to Marshal Oona in Mossgate", "marker": "npc_oona"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 100},
	},
	# ------------------------------------------------------------ Episode 2: Port Halcyon
	"port_of_call": {
		"title": "Port of Call", "main": true, "next": "hostile_takeover",
		"summary": "Port Halcyon: a trade city built on floating mesas above the cloud sea. Ilsa needs the Archive to read the lens she found on Verdance.",
		"stages": [
			{"text": "Cross the Promenade to the Archive gate", "marker": "archive_gate"},
			{"text": "Find Harbourmaster Rook on the Promenade", "marker": "npc_rook"},
			{"text": "Pick up the gear Rook arranged at Mags' Armoury", "marker": "npc_mags"},
		],
		"reward": {"xp": 80, "credits": 50},
	},
	"hostile_takeover": {
		"title": "Hostile Takeover", "main": true, "next": "the_archive",
		"summary": "Krell Consolidated bought Halcyon's security contract and sealed the Archive. Commander Silas Korr keeps the override key at the Krell depot on the east mesa.",
		"stages": [
			{"text": "Cross the east bridge to the Krell depot", "marker": "depot_gate"},
			{"text": "Destroy the depot's barrier nodes", "marker": "generator", "count": 3},
			{"text": "Take the lift down to the reactor deck", "marker": "reactor_lift"},
			{"text": "Defeat Commander Silas Korr", "marker": "korr"},
			{"text": "Bring the override key to Sefa at the Archive gate", "marker": "npc_sefa"},
		],
		"reward": {"xp": 300, "credits": 200},
	},
	"the_archive": {
		"title": "The Archive", "main": true, "next": "cold_landing",
		"summary": "The Archive holds star charts older than the Veil. Ilsa's lens is a key to one of them.",
		"stages": [
			{"text": "Enter the Archive", "marker": "archive_inside"},
			{"text": "Align the three star projectors", "marker": "projector", "count": 3},
			{"text": "Talk to Ilsa", "marker": "npc_ilsa"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 250, "credits": 150},
	},
	"cold_landing": {
		"title": "Cold Landing", "main": true, "next": "white_out",
		"summary": "Tessaly: an ice world at the edge of charted space. The Archive's chart points to a Veil-builder vault under the northern glacier, and Korr knows it too.",
		"stages": [
			{"text": "Head north to Frostline Station", "marker": "station_gate"},
			{"text": "Find Station Chief Brekke in Operations", "marker": "npc_brekke"},
		],
		"reward": {"xp": 80, "credits": 50},
	},
	"white_out": {
		"title": "White Out", "main": true, "next": "deep_cut",
		"summary": "Krell's seismic charges at the glacier froze Frostline's geothermal valves. The station is losing heat, and the noise has driven the rimebacks wild.",
		"stages": [
			{"text": "Pick up Tove's Arc Caster at the generator hall", "marker": "npc_tove"},
			{"text": "Jolt the three frozen valves with the Arc Caster (5)", "marker": "valve", "count": 3},
			{"text": "Report back to Chief Brekke", "marker": "npc_brekke"},
		],
		"reward": {"xp": 200, "credits": 120},
	},
	"deep_cut": {
		"title": "Deep Cut", "main": true, "next": "cold_heart",
		"summary": "Krell's drill crew has cut a shaft into the north glacier, right where the Archive chart puts the vault.",
		"stages": [
			{"text": "Follow the north trail to the Krell dig site", "marker": "dig_gate"},
			{"text": "Shut down Krell's ice drill", "marker": "drill_console"},
			{"text": "Fight off the Krell reinforcements", "marker": "dig_centre", "count": 5},
			{"text": "Enter the Vault in the glacier wall", "marker": "vault_door"},
		],
		"reward": {"xp": 250, "credits": 150},
	},
	"cold_heart": {
		"title": "The Cold Heart", "main": true, "next": "far_side",
		"summary": "The Veil-builders sealed something under Tessaly and left a guardian to watch it. Korr went in first.",
		"stages": [
			{"text": "Charge the three resonance wells with the Arc Caster", "marker": "well", "count": 3},
			{"text": "Defeat the Warden", "marker": "warden"},
			{"text": "Enter the star chamber", "marker": "star_chamber"},
			{"text": "Talk to Ilsa", "marker": "npc_ilsa"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 400, "credits": 250},
	},
	"weather_eyes": {
		"title": "Eyes on the Storm", "main": false, "next": "",
		"summary": "Dr. Anwen Saar's weather beacons went dark when the Krell charges hit. Without them, Frostline can't see a blizzard coming.",
		"stages": [
			{"text": "Reset the four weather beacons", "marker": "beacon", "count": 4},
			{"text": "Report to Dr. Saar at the survey lab", "marker": "npc_saar"},
		],
		"reward": {"xp": 160, "credits": 140},
	},
	"frostjaw": {
		"title": "Old Frostjaw", "main": false, "next": "",
		"summary": "Hunter Kasimir says the rimeback alpha the station calls Old Frostjaw has turned savage since the drilling started. Drive it off before it reaches Frostline.",
		"stages": [
			{"text": "Drive off Old Frostjaw at the ice caves", "marker": "frostjaw"},
			{"text": "Tell Kasimir it's done", "marker": "npc_kasimir"},
		],
		"reward": {"xp": 180, "credits": 160},
	},
	"far_side": {
		"title": "The Far Side", "main": true, "next": "dead_air",
		"summary": "Through the Veil: a sun-baked world called Solenne, a town of people nobody knew existed, and Krell transponders everywhere.",
		"stages": [
			{"text": "Head to the town on the hill", "marker": "town_gate"},
			{"text": "Speak to Elder Oduya at the meeting hall", "marker": "npc_oduya"},
		],
		"reward": {"xp": 100, "credits": 60},
	},
	"dead_air": {
		"title": "Dead Air", "main": true, "next": "sunspire",
		"summary": "Vance's advance team has ringed Saltreach with signal jammers. While they run, the town can't call its caravans home or see the Krell coming.",
		"stages": [
			{"text": "Get kitted out at Zara's workshop", "marker": "npc_zara"},
			{"text": "Destroy the Krell signal jammers", "marker": "jammer", "count": 3},
			{"text": "Report back to Elder Oduya", "marker": "npc_oduya"},
		],
		"reward": {"xp": 260, "credits": 160},
	},
	"sunspire": {
		"title": "The Sunspire", "main": true, "next": "hostile_director",
		"summary": "North of Saltreach, the canyon climbs to the Veil-builders' ruined city and their Sun Engine. Director Vance is already there.",
		"stages": [
			{"text": "Follow the canyon trail north to the ruins", "marker": "ruins_gate"},
			{"text": "Break the Krell camp in the ruins", "marker": "camp", "count": 6},
			{"text": "Turn the three sun mirrors toward the Engine", "marker": "mirror", "count": 3},
			{"text": "Enter the Sun Engine plaza", "marker": "plaza"},
		],
		"reward": {"xp": 320, "credits": 200},
	},
	"hostile_director": {
		"title": "Hostile Director", "main": true, "next": "lane_seven",
		"summary": "Director Vance wants the Sun Engine: whoever holds it holds every route through the Veil. He brought a walker to make the point.",
		"stages": [
			{"text": "Defeat Director Vance's Juggernaut", "marker": "vance"},
			{"text": "Meet Ilsa at the Sun Engine", "marker": "npc_ilsa"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 500, "credits": 300},
	},
	"lane_seven": {
		"title": "Lane Seven", "main": true, "next": "cold_feet",
		"summary": "Vance's ion trail ran down the seventh Veil lane to Embrys, a forge world of lava and black glass. Somebody down here is still working.",
		"stages": [
			{"text": "Find the settlement on the north shelf", "marker": "outpost_gate"},
			{"text": "Talk to Foreman Otto Brask", "marker": "npc_otto"},
		],
		"reward": {"xp": 200, "credits": 120},
	},
	"cold_feet": {
		"title": "Cold Feet", "main": true, "next": "refinery_run",
		"summary": "A river of lava cuts Cinder Rest off from Vance's refinery. Cool the magma vents that feed it and the river will crust over.",
		"stages": [
			{"text": "Get the Frost Lance from Neeko's workshop", "marker": "npc_neeko"},
			{"text": "Cool the three magma vents along the river", "marker": "vent", "count": 3},
			{"text": "Tell Otto the river's crossable", "marker": "npc_otto"},
		],
		"reward": {"xp": 300, "credits": 180},
	},
	"refinery_run": {
		"title": "Refinery Run", "main": true, "next": "heart_of_forge",
		"summary": "Across the river, Krell's refinery boils the Heartfire into starglass fuel. Otto's missing miners are held inside - and Neeko swears there's a Krell prisoner too.",
		"stages": [
			{"text": "Reach the Krell refinery south of the river", "marker": "refinery_gate"},
			{"text": "Break open the prisoner cages", "marker": "cage", "count": 3},
			{"text": "Talk to the prisoner in the last cage", "marker": "npc_korr"},
		],
		"reward": {"xp": 340, "credits": 220},
	},
	"heart_of_forge": {
		"title": "Heart of the Forge", "main": true, "next": "deep_water",
		"summary": "Vance collared the great lava serpent of the caldera and set it to guard the Heartfire while his pumps drain it dry. Break the collar.",
		"stages": [
			{"text": "Break Magmaw's control collar in the caldera", "marker": "magmaw"},
			{"text": "Talk to Ilsa at the caldera rim", "marker": "npc_ilsa"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 550, "credits": 320},
	},
	"deep_water": {
		"title": "Deep Water", "main": true, "next": "light_work",
		"summary": "The deep lane ends at Oriel, a bright tidal world. Vance's fleet is docked on the north shore, and something enormous is sitting behind it.",
		"stages": [
			{"text": "Find the island village on the south shore", "marker": "hamlet_gate"},
			{"text": "Talk to Keeper Aster", "marker": "npc_aster"},
		],
		"reward": {"xp": 220, "credits": 140},
	},
	"light_work": {
		"title": "Light Work", "main": true, "next": "siege_lines",
		"summary": "The Sounding, a bottomless rift, splits Oriel in two. The Keepers' causeway across it is made of light, and the light went out when Vance arrived.",
		"stages": [
			{"text": "Collect the Prism Cannon from Keeper Quill", "marker": "npc_quill"},
			{"text": "Wake the light beacons with full-charge Prism shots", "marker": "beacon", "count": 3},
			{"text": "Cross the light causeway over the Sounding", "marker": "causeway_north"},
		],
		"reward": {"xp": 320, "credits": 200},
	},
	"siege_lines": {
		"title": "Siege Lines", "main": true, "next": "ascendant",
		"summary": "Krell fuel conduits are pumping forty tonnes of starglass into the Cradle. Cut the lines, clear the docks, and find Korr.",
		"stages": [
			{"text": "Destroy the starglass fuel conduits", "marker": "conduit", "count": 3},
			{"text": "Clear the Krell dock garrison", "marker": "docks"},
			{"text": "Meet Korr at the docks", "marker": "npc_korr"},
		],
		"reward": {"xp": 380, "credits": 260},
	},
	"ascendant": {
		"title": "Ascendant", "main": true, "next": "foundry_fall",
		"summary": "The Veil-builders left the Cradle here, marked 'Waiting'. Vance has crawled inside a starglass war-frame and means to wake it and own it.",
		"stages": [
			{"text": "Shatter the starglass wall at the Cradle gate", "marker": "cradle_gate"},
			{"text": "Defeat Vance in the Ascendant frame", "marker": "vance"},
			{"text": "Talk to Keeper Aster at the Cradle", "marker": "npc_aster"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 800, "credits": 500},
	},
	"foundry_fall": {
		"title": "Foundry Fall", "main": true, "next": "heavy_lifting",
		"summary": "The Cradle sent the Tuppence to Kaldra, the world where the Builders made the lanes. The Krell Board got here first.",
		"stages": [
			{"text": "Find the salvager town of Anvilhome", "marker": "town_gate"},
			{"text": "Talk to Marshal Juno Okafor", "marker": "npc_juno"},
		],
		"reward": {"xp": 260, "credits": 160},
	},
	"heavy_lifting": {
		"title": "Heavy Lifting", "main": true, "next": "board_meeting",
		"summary": "The only way up the Scarp is the Sky Stair, sixteen stone plates held up by gravity anchors. The Krell shut the anchors down. Dex has built something that can wake them.",
		"stages": [
			{"text": "Get the Grav Sling from Dex", "marker": "npc_dex"},
			{"text": "Wake the gravity anchors with Grav Sling wells", "marker": "anchor", "count": 3},
			{"text": "Climb the Sky Stair to the Anvil", "marker": "stair_top"},
		],
		"reward": {"xp": 360, "credits": 220},
	},
	"board_meeting": {
		"title": "Board Meeting", "main": true, "next": "great_forge",
		"summary": "Chairwoman Crane's harvesters are cutting the lane engines out of the Anvil's bedrock. Shut them down and find Korr.",
		"stages": [
			{"text": "Destroy the lane harvesters", "marker": "harvester", "count": 3},
			{"text": "Clear the Krell harvest yard", "marker": "yard"},
			{"text": "Meet Korr at the harvest yard", "marker": "npc_korr"},
		],
		"reward": {"xp": 420, "credits": 280},
	},
	"great_forge": {
		"title": "The Great Forge", "main": true, "next": "off_the_edge",
		"summary": "Crane has clamped the Forge Titan, the Builders' foundry-keeper, and works it from orbit. Get into the Great Forge and set it free.",
		"stages": [
			{"text": "Tear open the forge gate with a gravity well", "marker": "forge_gate"},
			{"text": "Free the Forge Titan from Crane's clamps", "marker": "titan"},
			{"text": "Talk to Ilsa in the Great Forge", "marker": "npc_ilsa"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 900, "credits": 560},
	},
	"spare_parts": {
		"title": "Spare Parts", "main": false, "next": "",
		"summary": "Dex needs Builder cogs to tune the Grav Sling. They turn up in the Scrapfields, east of town, and further afield.",
		"stages": [
			{"text": "Find Builder cogs in the Lowlands", "marker": "cog", "count": 5},
			{"text": "Bring the cogs to Dex", "marker": "npc_dex"},
		],
		"reward": {"xp": 240, "credits": 200},
	},
	"grinder": {
		"title": "Bounty: The Grinder", "main": false, "next": "",
		"summary": "A huge feral Builder construct has made a nest in the scrap heap on the Anvil's east edge, and it eats salvage crews. Juno has posted a bounty.",
		"stages": [
			{"text": "Destroy the Grinder at the scrap heap", "marker": "grinder"},
			{"text": "Collect the bounty from Juno", "marker": "npc_juno"},
		],
		"reward": {"xp": 300, "credits": 260},
	},
	"off_the_edge": {
		"title": "Off the Edge", "main": true, "next": "the_long_road",
		"summary": "The Builders' map led past the edge of every chart to Meridian, a world locked half in day and half in night. Crane's flagship got here first.",
		"stages": [
			{"text": "Find the Wayfarers' camp on the twilight line", "marker": "camp_gate"},
			{"text": "Talk to Elder Sefa Tull", "marker": "npc_sefa"},
		],
		"reward": {"xp": 300, "credits": 180},
	},
	"the_long_road": {
		"title": "The Long Road", "main": true, "next": "toll_road",
		"summary": "The Long Road runs north through the Dusk Wall to the Lantern, but the Dusk Gate is sealed. The Wayfarers say three waystones open it, if their chimes are rung together.",
		"stages": [
			{"text": "Get the Ricochet Disc from Rook", "marker": "npc_rook"},
			{"text": "Ring the waystones' chimes with one disc throw each", "marker": "waystone", "count": 3},
			{"text": "Go through the Dusk Gate to the night side", "marker": "dusk_gate"},
		],
		"reward": {"xp": 400, "credits": 240},
	},
	"toll_road": {
		"title": "Toll Road", "main": true, "next": "the_lantern",
		"summary": "The Krell Board has put a tollhouse on the Builders' road and survey beacons round it, staking a claim to everything past the Dusk Wall.",
		"stages": [
			{"text": "Destroy the Board's survey beacons", "marker": "beacon", "count": 3},
			{"text": "Clear the Krell tollhouse", "marker": "tollhouse"},
			{"text": "Meet Korr at the tollhouse", "marker": "npc_korr"},
		],
		"reward": {"xp": 460, "credits": 300},
	},
	"the_lantern": {
		"title": "The Lantern", "main": true, "next": "the_garden",
		"summary": "At the end of the road stands the Lantern, the Builders' last waystation. Crane is there in person, in the Executor.",
		"stages": [
			{"text": "Reach the Lantern", "marker": "lantern"},
			{"text": "Defeat Chairwoman Crane's Executor", "marker": "executor"},
			{"text": "Talk to Ilsa at the Lantern", "marker": "npc_ilsa"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 1000, "credits": 620},
	},
	"wayfinding": {
		"title": "Wayfinding", "main": false, "next": "",
		"summary": "Wayfarers leave lanterns on cairns along the old routes for those who walk after them. Elder Sefa asks you to gather the five that have been lost.",
		"stages": [
			{"text": "Find the lost Wayfarer lanterns", "marker": "lost_lantern", "count": 5},
			{"text": "Bring the lanterns to Elder Sefa", "marker": "npc_sefa"},
		],
		"reward": {"xp": 260, "credits": 220},
	},
	"collector": {
		"title": "Bounty: The Collector", "main": false, "next": "",
		"summary": "The Board's debt-collector has been taking Wayfarer families as 'collateral' for crossing the road. Rook wants him gone.",
		"stages": [
			{"text": "Defeat the Collector at his camp east of the tollhouse", "marker": "collector"},
			{"text": "Tell Rook", "marker": "npc_rook"},
		],
		"reward": {"xp": 320, "credits": 280},
	},

	"the_garden": {
		"title": "The Garden in the Sky", "main": true, "next": "bloom_spires",
		"summary": "The Lantern's heading led to Seren, a world of floating islands above a sea of cloud. Porcelain caretakers tend its gardens. Somebody built this place to live in.",
		"stages": [
			{"text": "Cross the bridge to the Keepers' terrace", "marker": "terrace"},
			{"text": "Talk to Keeper-Warden Lio", "marker": "npc_lio"},
		],
		"reward": {"xp": 300, "credits": 150},
	},
	"bloom_spires": {
		"title": "Bloom Spires", "main": true, "next": "hostile_acquisition",
		"summary": "The Board has clamped siphons onto the three Bloom Spires that hold the garden's light. Tether off the clamps and wake the spires, and the Living Bridge to the central island will grow back.",
		"stages": [
			{"text": "Wake the Bloom Spires (tether off their siphon clamps)", "marker": "spire", "count": 3},
			{"text": "Report to Keeper-Warden Lio", "marker": "npc_lio"},
		],
		"reward": {"xp": 520, "credits": 320},
	},
	"hostile_acquisition": {
		"title": "Hostile Acquisition", "main": true, "next": "the_heartseed",
		"summary": "The Board has landed on the Yard, the great central island, and raised harvest pylons to drain the garden's light into a cargo ark. Shut it down.",
		"stages": [
			{"text": "Destroy the Board's harvest pylons", "marker": "pylon", "count": 3},
			{"text": "Clear the Board's garrison from the Yard", "marker": "yard_ark"},
			{"text": "Talk to Korr at the Yard", "marker": "npc_korr"},
		],
		"reward": {"xp": 600, "credits": 380},
	},
	"the_heartseed": {
		"title": "The Heartseed", "main": true, "next": "homecoming",
		"summary": "At the heart of the garden grows the Heartseed, a tree full of light. Crane is there in the Liquidator, draining it. The Petal Way of tether anchors is the only road across.",
		"stages": [
			{"text": "Cross the Petal Way to the Heart Garden", "marker": "heart"},
			{"text": "Defeat Chairwoman Crane's Liquidator", "marker": "liquidator"},
			{"text": "Talk to Ilsa at the Heartseed", "marker": "npc_ilsa"},
			{"text": "Return to the Tuppence and launch", "marker": "ship_hatch"},
		],
		"reward": {"xp": 1100, "credits": 700},
	},
	"seedkeeping": {
		"title": "Seedkeeping", "main": false, "next": "",
		"summary": "Five Maker seeds drifted loose when the Board's siphons shook the garden. They rest on small islets reachable only by tether. Bramble wants them back.",
		"stages": [
			{"text": "Recover the drifting Maker seeds", "marker": "maker_seed", "count": 5},
			{"text": "Bring the seeds to Bramble", "marker": "npc_bramble"},
		],
		"reward": {"xp": 280, "credits": 240},
	},
	"underwriter": {
		"title": "Bounty: The Underwriter", "main": false, "next": "",
		"summary": "The Board's Underwriter prices every Keeper and every tree in the garden for resale. Korr wants him off the books.",
		"stages": [
			{"text": "Defeat the Underwriter on his island east of the Yard", "marker": "underwriter"},
			{"text": "Tell Korr", "marker": "npc_korr"},
		],
		"reward": {"xp": 340, "credits": 300},
	},

	"homecoming": {
		"title": "Homecoming", "main": true, "next": "signal_boost",
		"summary": "Home to Verdance, and Haven Falls, the river town where Jax grew up. There's a Board notice on the landing meadow. The Board is finished; something is still collecting.",
		"stages": [
			{"text": "Walk down into Haven Falls", "marker": "haven"},
			{"text": "Find Rina at the Vega Courier depot", "marker": "npc_rina"},
		],
		"reward": {"xp": 300, "credits": 150},
	},
	"signal_boost": {
		"title": "Signal Boost", "main": true, "next": "repossession",
		"summary": "The Receiver's lien towers power a field across the only gap in the Ridge. Rina has fitted Pip with the Uplink: point him at a tower and press H, and the tower is yours.",
		"stages": [
			{"text": "Hack the lien towers with Pip's Uplink (H)", "marker": "lien_tower", "count": 3},
			{"text": "Go through the Lien Gate in the Ridge", "marker": "lien_gate"},
		],
		"reward": {"xp": 500, "credits": 300},
	},
	"repossession": {
		"title": "Repossession", "main": true, "next": "final_notice",
		"summary": "Everything the Receiver's drones took from the valley sits in the Repossession Yard behind seizure locks: the co-op harvester, Old Tam's boat, Mossgate's generator. Take it back.",
		"stages": [
			{"text": "Break the seizure locks", "marker": "seizure_lock", "count": 3},
			{"text": "Clear the Repossession Yard", "marker": "repo_yard"},
			{"text": "Talk to Korr at the Yard", "marker": "npc_korr"},
		],
		"reward": {"xp": 650, "credits": 400},
	},
	"final_notice": {
		"title": "Final Notice", "main": true, "next": "",
		"summary": "The Receiver, the Board's bankruptcy machine, stands on the Old Launch Field where the first colonists landed. Its core is behind a firewall fed by two data ports. Close its books.",
		"stages": [
			{"text": "Go to the Old Launch Field", "marker": "launch_field"},
			{"text": "Defeat the Receiver", "marker": "receiver"},
			{"text": "Go home to Haven", "marker": "haven_square"},
			{"text": "Talk to Rina by the well", "marker": "npc_rina"},
		],
		"reward": {"xp": 1500, "credits": 1000},
	},
	"lost_parcels": {
		"title": "Lost Parcels", "main": false, "next": "",
		"summary": "When the drones came, the depot's last round was still out. Five parcels lie scattered across the valley. Vega Courier Co. has never lost a parcel.",
		"stages": [
			{"text": "Find the lost parcels", "marker": "parcel", "count": 5},
			{"text": "Bring them to Rina", "marker": "npc_rina"},
		],
		"reward": {"xp": 300, "credits": 260},
	},
	"bailiff": {
		"title": "Bounty: The Bailiff", "main": false, "next": "",
		"summary": "The Board's Bailiff is on the bluff east of the Yard, signing eviction orders for every farm in the valley. Korr has a personal interest.",
		"stages": [
			{"text": "Defeat the Bailiff on the eastern bluff", "marker": "bailiff"},
			{"text": "Tell Korr", "marker": "npc_korr"},
		],
		"reward": {"xp": 360, "credits": 320},
	},

	"return_to_sender": {
		"title": "Return to Sender", "main": true, "next": "stormwatch",
		"summary": "A parcel with no sender reached the Vega Courier depot: a Builder storm key and a note. 'If found, deliver to whoever can still fly.' The postmark is Stormwatch, on Vesper, the storm moon.",
		"stages": [
			{"text": "Fly the Tuppence to Vesper (board her at the landing meadow)", "marker": "ship_hatch"},
		],
		"reward": {"xp": 100, "credits": 50},
	},
	"stormwatch": {
		"title": "Stormwatch", "main": true, "next": "lightning_rods",
		"summary": "Hollis Brand keeps Stormwatch, the last weather station on Vesper. The Gale Syndicate - Board security gone pirate - has taken the storm anchors. She has a glider for you.",
		"stages": [
			{"text": "Find Hollis Brand at Stormwatch station", "marker": "npc_hollis"},
			{"text": "Glide into the vent by the weather mast and ride the updraft up to the deck", "marker": "mast_vent"},
		],
		"reward": {"xp": 300, "credits": 150},
	},
	"lightning_rods": {
		"title": "Lightning Rods", "main": true, "next": "boarding_party",
		"summary": "The Builders pinned Vesper's storm with three anchors on the high mesas. The Syndicate has clamped storm taps on all three to feed Vex's war machine. Each mesa has a vent at its foot.",
		"stages": [
			{"text": "Destroy the storm taps on the Needle, the Anvil and the Spindle", "marker": "storm_tap", "count": 3},
		],
		"reward": {"xp": 600, "credits": 350},
	},
	"boarding_party": {
		"title": "Boarding Party", "main": true, "next": "eye_of_the_storm",
		"summary": "The Squall Queen, the Syndicate's flagship, is moored at Corsair Rock with every gun they own aboard. Cut her loose and take the rock.",
		"stages": [
			{"text": "Break the Squall Queen's mooring clamps at Corsair Rock (north-east, ramp on the west side)", "marker": "mooring_clamp", "count": 3},
			{"text": "Clear the Syndicate garrison on Corsair Rock", "marker": "dock"},
			{"text": "Talk to Korr on Corsair Rock", "marker": "npc_korr"},
		],
		"reward": {"xp": 700, "credits": 420},
	},
	"eye_of_the_storm": {
		"title": "Eye of the Storm", "main": true, "next": "",
		"summary": "Maren Vex sits in the Thunderhead over the Stormwell, in the crater called the Eye. Its belly is armoured. Ride the Eye's updrafts above it and shoot down into the core.",
		"stages": [
			{"text": "Reach the Eye, north-west of the flats", "marker": "eye"},
			{"text": "Bring down the Thunderhead", "marker": "thunderhead"},
			{"text": "Go back to Hollis at Stormwatch", "marker": "npc_hollis"},
		],
		"reward": {"xp": 1200, "credits": 800},
	},
	"dead_letters": {
		"title": "Dead Letters", "main": true, "next": "returns_desk",
		"summary": "Eleven of Rina's courier drones have vanished in a month, and so has half the post in the galaxy. Their last signals all point to a world called Farthing that isn't on any chart.",
		"stages": [
			{"text": "Fly home to Haven Falls and talk to Rina", "marker": "npc_rina"},
			{"text": "Fly the Tuppence to Farthing", "marker": "ship_hatch"},
		],
		"reward": {"xp": 100, "credits": 50},
	},
	"returns_desk": {
		"title": "The Returns Desk", "main": true, "next": "three_seals",
		"summary": "Farthing is where the Builders kept every parcel they could not deliver. Its postmaster has woken up and is collecting everything. Clementine Postle at Window One has a gadget that can help.",
		"stages": [
			{"text": "Find Window One at the Returns Desk", "marker": "npc_clem"},
			{"text": "Stamp a postmark (T), take the chute into the practice bay, grab the parcel, and snap back (T)", "marker": "bay"},
			{"text": "Bring the parcel to Clementine", "marker": "npc_clem"},
		],
		"reward": {"xp": 350, "credits": 180},
	},
	"three_seals": {
		"title": "Three Seals", "main": true, "next": "special_delivery",
		"summary": "The Great Sorting Hall opens to three seals, kept in the Fragile, Perishable and Overdue yards. Lift one and the shutters slam. Stamp a postmark outside before you go in.",
		"stages": [
			{"text": "Take the seals from the three sorting yards", "marker": "seal", "count": 3},
			{"text": "Go back to Clementine at Window One", "marker": "npc_clem"},
		],
		"reward": {"xp": 750, "credits": 450},
	},
	"special_delivery": {
		"title": "Special Delivery", "main": true, "next": "the_last_post",
		"summary": "The first parcel ever sent to Farthing is addressed to the Postmaster itself. Fetch it from the Archive in the west and carry it to the Great Sorting Hall in the north-east.",
		"stages": [
			{"text": "Fetch the oldest parcel from the Archive (west)", "marker": "oldest"},
			{"text": "Carry it to the Great Sorting Hall and set the seals in the gate (north-east)", "marker": "gate"},
		],
		"reward": {"xp": 700, "credits": 420},
	},
	"the_last_post": {
		"title": "The Last Post", "main": true, "next": "",
		"summary": "The Grand Sorter thinks nothing has been delivered for eleven thousand years. Calm it down, which will take some doing, and then hand it its post.",
		"stages": [
			{"text": "Stop the Grand Sorter", "marker": "sorter"},
			{"text": "Deliver the parcel to the Postmaster", "marker": "postmaster"},
			{"text": "Go back to Clementine at Window One", "marker": "npc_clem"},
		],
		"reward": {"xp": 1400, "credits": 900},
	},
	"golden_ticket": {
		"title": "The Golden Ticket", "main": true, "next": "roll_up",
		"summary": "Rina's last letter had a golden ticket in it: free entry to a funfair moon called Jubilee. She went on ahead to see what was going on. She hasn't come back.",
		"stages": [
			{"text": "Fly the Tuppence to Jubilee", "marker": "ship_hatch"},
		],
		"reward": {"xp": 150, "credits": 80},
	},
	"roll_up": {
		"title": "Roll Up, Roll Up", "main": true, "next": "three_bulbs",
		"summary": "Jubilee is free to enter and very expensive to leave, and a showman called Dandy Fairweather has rigged every game. Rina is at the Main Gate with a plan.",
		"stages": [
			{"text": "Find Rina at the Main Gate", "marker": "npc_rina"},
			{"text": "Ride the practice rail to the end", "marker": "practice"},
			{"text": "Go back to Rina", "marker": "npc_rina"},
		],
		"reward": {"xp": 500, "credits": 250},
	},
	"three_bulbs": {
		"title": "Three Golden Bulbs", "main": true, "next": "the_big_top",
		"summary": "Three golden bulbs run the fair, and Dandy has made them into prizes that can't be won. One is at the top of the Comet, one is at the top of the Helter-Skelter, and one is behind the counter at Dead-Eye Ducks.",
		"stages": [
			{"text": "Win the golden bulbs from the three rides", "marker": "bulb", "count": 3},
			{"text": "Go back to Rina at the Main Gate", "marker": "npc_rina"},
		],
		"reward": {"xp": 900, "credits": 500},
	},
	"the_big_top": {
		"title": "The Big Top", "main": true, "next": "",
		"summary": "Dandy Fairweather will let Jax spin the Wheel of Fortune for the whole moon. It has never landed on the jackpot. Something will have to be done about that.",
		"stages": [
			{"text": "Fit the golden bulbs to the gate of the Big Top", "marker": "big_top"},
			{"text": "Beat the Wheel of Fortune", "marker": "wheel"},
			{"text": "Go back to Rina at the Main Gate", "marker": "npc_rina"},
		],
		"reward": {"xp": 1700, "credits": 1000},
	},
	"runaway_prizes": {
		"title": "Runaway Prizes", "main": false, "next": "",
		"summary": "Wren won six toy bears, and all six ran away. They are hopping about on the lawns. They tire if you chase them.",
		"stages": [
			{"text": "Catch the runaway bears", "marker": "prize", "count": 6},
			{"text": "Tell Wren they're all caught", "marker": "npc_wren"},
		],
		"reward": {"xp": 500, "credits": 350},
	},
	"the_juggler": {
		"title": "Bounty: The Juggler", "main": false, "next": "",
		"summary": "A machine in the north-west of Jubilee throws live fireworks at people and calls it an act. Korr would like it closed.",
		"stages": [
			{"text": "Close down the Juggler", "marker": "juggler"},
			{"text": "Tell Korr at the Main Gate", "marker": "npc_korr"},
		],
		"reward": {"xp": 600, "credits": 450},
	},
	"wish_you_were_here": {
		"title": "Wish You Were Here", "main": false, "next": "",
		"summary": "Five of Clementine's postcards blew away along Farthing's roads. She says they aren't worth anything.",
		"stages": [
			{"text": "Find Clementine's postcards", "marker": "postcard", "count": 5},
			{"text": "Bring the postcards to Clementine", "marker": "npc_clem"},
		],
		"reward": {"xp": 360, "credits": 280},
	},
	"stamp_collector": {
		"title": "Bounty: The Stamp Collector", "main": false, "next": "",
		"summary": "A rogue stamping robot peels the stamps off other people's parcels. It camps in the north-west of Farthing. Korr wants it stopped.",
		"stages": [
			{"text": "Defeat the Stamp Collector (north-west)", "marker": "collector"},
			{"text": "Tell Korr at the Returns Desk", "marker": "npc_korr"},
		],
		"reward": {"xp": 420, "credits": 380},
	},
	"stray_sondes": {
		"title": "Stray Sondes", "main": false, "next": "",
		"summary": "The Syndicate shot down Wren's weather balloons. Five sondes came to rest on high places: the mast deck, the Needle and the three little pinnacles.",
		"stages": [
			{"text": "Recover Wren's weather sondes", "marker": "sonde", "count": 5},
			{"text": "Bring the sondes to Wren", "marker": "npc_wren"},
		],
		"reward": {"xp": 320, "credits": 260},
	},
	"quartermaster": {
		"title": "Bounty: The Quartermaster", "main": false, "next": "",
		"summary": "The Quartermaster runs the Syndicate's stolen stores from Gallows Mesa, south-east of the flats. Korr wants him.",
		"stages": [
			{"text": "Defeat the Quartermaster on Gallows Mesa (south-east)", "marker": "quartermaster"},
			{"text": "Tell Korr", "marker": "npc_korr"},
		],
		"reward": {"xp": 380, "credits": 360},
	},

	"pearl_diver": {
		"title": "Pearl Diver", "main": false, "next": "",
		"summary": "Marisol dives the eastern shallows for dawn pearls, which hold sunlight for years. The Krell scared her off the reef, and she has a lantern festival to light.",
		"stages": [
			{"text": "Collect dawn pearls in the eastern shallows", "marker": "pearl", "count": 5},
			{"text": "Bring the pearls to Marisol", "marker": "npc_marisol"},
		],
		"reward": {"xp": 220, "credits": 180},
	},
	"hesk": {
		"title": "Bounty: Commodore Hesk", "main": false, "next": "",
		"summary": "Commodore Hesk ran the firing squad Korr's old crew never came back from. He's holding the east battery on Oriel's north shore. Korr wants him stopped.",
		"stages": [
			{"text": "Defeat Commodore Hesk at the east battery", "marker": "hesk"},
			{"text": "Tell Korr it's done", "marker": "npc_korr"},
		],
		"reward": {"xp": 260, "credits": 240},
	},
	"glass_act": {
		"title": "Glass Act", "main": false, "next": "",
		"summary": "Neeko wants raw starglass from the Cinder Fields to build something 'extremely legal'. Magmites like the shards too.",
		"stages": [
			{"text": "Collect starglass shards in the Cinder Fields", "marker": "shard", "count": 5},
			{"text": "Bring the shards to Neeko", "marker": "npc_neeko"},
		],
		"reward": {"xp": 180, "credits": 160},
	},
	"slagjaw": {
		"title": "Bounty: Slagjaw", "main": false, "next": "",
		"summary": "A giant magmite called Slagjaw has been smashing ore carts in the Cinder Fields. Deputy Bex has the bounty, and a theory: 'freeze it first'.",
		"stages": [
			{"text": "Defeat Slagjaw in the Cinder Fields", "marker": "slagjaw"},
			{"text": "Collect the bounty from Deputy Bex", "marker": "npc_bex"},
		],
		"reward": {"xp": 200, "credits": 200},
	},
	"dry_spell": {
		"title": "Dry Spell", "main": false, "next": "",
		"summary": "Tamsin Hale's farm runs on three wind pumps. The jammers' pulses fried their governors, and the fields are drying out.",
		"stages": [
			{"text": "Repair the three wind pumps west of town", "marker": "pump", "count": 3},
			{"text": "Tell Tamsin the water's flowing", "marker": "npc_tamsin"},
		],
		"reward": {"xp": 170, "credits": 150},
	},
	"express": {
		"title": "Express Delivery", "main": false, "next": "",
		"summary": "Saltreach's mail rider has a parcel for the lookout post and a broken skimmer. A courier's honour is at stake.",
		"stages": [
			{"text": "Run the parcel through the rings to the lookout before time runs out", "marker": "race_start"},
			{"text": "Collect your fee from Matteo", "marker": "npc_matteo"},
		],
		"reward": {"xp": 180, "credits": 180},
	},
	"gauntlet": {
		"title": "The Halcyon Gauntlet", "main": false, "next": "",
		"summary": "Vexa runs a combat show on the arena mesa. Survive three rounds and the purse is yours.",
		"stages": [
			{"text": "Step into the Gauntlet ring", "marker": "arena_ring"},
			{"text": "Survive all three rounds", "marker": "arena_ring"},
			{"text": "Collect your winnings from Vexa", "marker": "npc_vexa"},
		],
		"reward": {"xp": 200, "credits": 250},
	},
	"lost_mail": {
		"title": "Return to Sender", "main": false, "next": "",
		"summary": "A Krell patrol shot down a mail drone over Halcyon. Postmaster Pell wants the parcels found - a courier's job if ever there was one.",
		"stages": [
			{"text": "Find the scattered parcels (use the jump pads)", "marker": "parcel", "count": 5},
			{"text": "Return the parcels to Postmaster Pell", "marker": "npc_pell"},
		],
		"reward": {"xp": 150, "credits": 120},
	},
	"glowfruit": {
		"title": "Ripe for the Picking", "main": false, "next": "",
		"summary": "Bo the fruit seller needs glowfruit from the grove east of town, but Krell scrappers keep chasing the pickers off.",
		"stages": [
			{"text": "Collect glowfruit in the east grove", "marker": "grove", "count": 6},
			{"text": "Bring the glowfruit to Bo", "marker": "npc_bo"},
		],
		"reward": {"xp": 60, "credits": 70},
	},
	"bounty": {
		"title": "Bounty: Rustjaw", "main": false, "next": "",
		"summary": "A rogue Krell Bruiser called Rustjaw has been raiding supply runners in the western gully. The bounty board pays well.",
		"stages": [
			{"text": "Defeat Rustjaw in the western gully", "marker": "rustjaw"},
			{"text": "Collect the bounty from Marshal Oona", "marker": "npc_oona"},
		],
		"reward": {"xp": 120, "credits": 150},
	},
	"datapads": {
		"title": "Frontier Records", "main": false, "next": "",
		"summary": "Old survey datapads are scattered around the jungle. Pip wants to read all of them.",
		"stages": [
			{"text": "Find survey datapads around Verdance", "marker": "", "count": 5},
		],
		"reward": {"xp": 100, "credits": 50},
	},
}

## Every side mission in the series, for the end-of-episode summaries.
const SIDE_QUESTS := ["glowfruit", "bounty", "datapads", "gauntlet", "lost_mail", "weather_eyes", "frostjaw", "dry_spell", "express",
	"glass_act", "slagjaw", "pearl_diver", "hesk", "spare_parts", "grinder", "wayfinding", "collector", "seedkeeping", "underwriter",
	"lost_parcels", "bailiff", "stray_sondes", "quartermaster", "wish_you_were_here", "stamp_collector", "runaway_prizes", "the_juggler"]

const DATAPADS := {
	"pad_ship": ["Landing Advisory", "Verdance traffic control: storm season. Pilots are reminded that the clearing south of Mossgate is the only flat ground for a hundred kilometres. Please stop landing in the river."],
	"pad_river": ["Ranger's Note",
	"Glowfruit ripens in the east grove every nineteen days. The fruit is safe. The leaves are not. Do not eat the leaves, Tomas."],
	"pad_gully": ["Krell Work Order 7741", "Unit KB-3 'Rustjaw' reassigned to perimeter clearing. Note: unit has ignored three recall orders and repainted itself. Do not approach. Do not compliment the paint."],
	"pad_camp": ["Varn Field Journal", "The observatory wasn't built to watch the stars. It was built to listen to them. The resonance pylons still respond to physical impact - a crossbow thorn should do it."],
	"pad_h_pad": ["Halcyon Arrivals Notice", "Welcome to Port Halcyon. Please keep to the walkways. The cloud sea is eleven kilometres deep, and no, we will not be retrieving your luggage."],
	"pad_h_depot": ["Krell Memo: Asset Review", "Per Commander Korr: the Archive remains sealed until the 'Varn artefact' is recovered. Staff are reminded that 'it's a library' is not a valid objection."],
	"pad_h_arena": ["Gauntlet Rules (Abridged)",
	"1. Last one standing wins. 2. Falling off the ring counts as losing. 3. Vexa's decisions are final, especially the unfair ones."],
	"pad_h_archive": ["Archivist's Log", "The star projectors haven't turned in two hundred years. They are waiting for a lens. Sefa says that sounds romantic. I say it sounds like a lock."],
	"pad_t_landing": ["Frostline Landing Notice", "Tessaly surface: minus forty, wind gusting to ninety. Do not lick anything metal. This notice is laminated because the last one froze and shattered."],
	"pad_t_station": ["Brekke's Log", "Day three of Krell 'surveying'. The valves froze at 0400. Tove says she can jolt them free if she builds something. Tove always says that. She usually does."],
	"pad_t_dig": ["Krell Dig Order", "Per Commander Korr: drill to the anomaly, then stand down and wait. Do NOT enter. Note added later, in different handwriting: 'He went in anyway.'"],
	"pad_t_vault": ["Veil-builder Inscription",
	"Translated by Pip: 'The gate sleeps. The Warden wakes for those who knock too loudly.' Pip adds: 'In fairness, we did use a drill.'"],
	"pad_s_landing": ["Wayfarer Hull Plate", "Stamped into the metal: 'Colony Ship Wayfarer - Outbound, Year 1.' Pip checks the dates. The Wayfarer left three hundred and twelve years ago and was listed as lost with all hands."],
	"pad_s_town": ["Saltreach Charter", "'We came through the Veil and could not go back, so we stayed. Let the town be salt and reach: salt to keep, reach to remember.' Signed by forty-one names."],
	"pad_s_camp": ["Krell Directive V-1", "From the desk of Director A. Vance: 'The Engine opens every lane through the Veil. Whoever holds it charges the toll. Locals are to be described as \'pre-existing tenants\'.'"],
	"pad_s_engine": ["Sun Engine Inscription", "Translated by Ilsa: 'We built the Veil to hide. We left the Engine for those brave enough to come looking.' Pip adds: 'Or nosy enough. Same thing, really.'"],
	"pad_e_landing": ["Lane Seven Beacon",
	"A Veil-builder beacon, still warm. Ilsa reads it: 'Seventh lane: the Forge. Take what you need. Leave the Heart beating.'"],
	"pad_e_rest": ["Cinder Rest Shift Log", "Otto's handwriting: 'Day 41 of Krell management. They took Harl, Mags and Dima to the refinery for 'overtime'. Overtime doesn't need cages.'"],
	"pad_e_refinery": ["Krell Requisition E-7", "From Director Vance: 'One control collar, serpent-grade. Starglass output must reach forty tonnes before the deep lane window. The Heartfire is a renewable resource until it isn't.'"],
	"pad_e_caldera": ["Forge Inscription", "Carved round the caldera rim, translated by Ilsa: 'The serpent keeps the fire. The fire keeps the world. Whoever chains one, chains both.'"],
	"pad_k_landing": ["Salvager's Warning", "Scratched into a brass plate: 'TURN BACK. Krell flak on the Anvil. Nothing lands up top that the Board doesn't own. Try Anvilhome - ask for Juno.'"],
	"pad_k_town": ["Anvilhome Charter", "'We, the crews of the Long Fall, claim this Ring for salvage and shelter. What the Builders dropped, we keep. What they built, we leave standing. - J. Okafor, Marshal'"],
	"pad_k_yard": ["Board Directive 7", "'Lane-engine extraction to proceed at maximum rate. The Forge-keeper asset is to be retained under override. Mr. Vance's methods were crude. Mine are not. - O. Crane, Chairwoman'"],
	"pad_m_landing": ["Wayfarer Trail-Song",
	"Scratched on a cairn: 'Walk with the sun on your left cheek and the night on your right. Where they meet, the road is.'"],
	"pad_m_camp": ["Elder Sefa's Ledger", "'Forty-one families on the road this year. Eleven turned back at the tollhouse. Three paid. Two were taken as collateral. I have written their names twice so they are not lost.'"],
	"pad_m_toll": ["Krell Board Tariff Schedule", "'Road use, per traveller: 40 credits. Lantern access: by appointment with the Chair. Non-payment: collateral at the Collector's discretion. Approved, O. Crane.'"],
	"pad_m_lantern": ["Builder Waystation Plate",
	"Ilsa's translation: 'This is the last lamp we lit. Beyond it the road is dark, because we walked it last. Follow. We are not far.'"],
	"pad_k_forge": ["Builder Foundry Plate",
	"Ilsa's translation: 'Here we cast the roads between stars. Keeper, tend the fire. When the travellers come, give them the map.'"],
	"pad_o_landing": ["Keeper Tide-Chart",
	"A pearl-shell tablet: 'The Sounding is the world's long throat. Speak across it with light. The beacons will answer.'"],
	"pad_o_reach": ["Lumen Reach Ledger", "Marisol's hand: 'Krell took the beacon lenses' power for their docks. We sit in the dark like we did before the Keepers came. The children aren't scared. I am.'"],
	"pad_o_docks": ["Krell Requisition 40-T", "'Forty (40) tonnes refined starglass, Embrys yield. Purpose: Initiation of Asset WAITING. Authorised: R. Vance, Director (Acting Chairman, pending Board ratification).'"],
	"pad_o_cradle": ["The Cradle Inscription", "Translated by Ilsa and Pip together: 'We go on ahead. We left the door open. When the lanes are full of travellers again, we will know it is time. Until then: waiting.'"],
	"pad_g_landing": ["Keeper Welcome Tablet", "A porcelain tablet by the landing stone: 'Visitor. You came by the light. The garden is open. Please do not step off the edges; it is a long way down, and we would miss you.'"],
	"pad_g_terrace": ["Keeper Tending Log", "'Day 300,114. Watered the south blooms. Wound the spires. The Makers did not wake. Tomorrow, the same. The garden is very beautiful. We wish someone would see it.'"],
	"pad_g_yard": ["Board Acquisition Notice", "'Asset: one (1) garden world, Maker-origin. Condition: occupied by obsolete service units. Action: harvest light-core, scrap units, list island land in lots. Approved, O. Crane.'"],
	"pad_g_heart": ["The Heartseed Inscription", "Ilsa's translation: 'We grew tired of travelling, so we became a garden. We are the light in the tree. If you have walked our road, you are welcome. Sit with us a while.'"],
	"pad_hv_landing": ["Notice of Receivership", "'This valley and all its contents are held as collateral against the obligations of the Krell Board (in liquidation). Removal of assets is prohibited. Thank you for your patience. - The Receiver.'"],
	"pad_hv_haven": ["Vega Courier Co. Round Sheet",
	"Rina's handwriting: 'Five out, none back. Drivers safe. Parcels not. Forty years, no lost parcels - not starting now.' Underneath, older: 'Jax - if you ever read this, WRITE.'"],
	"pad_hv_yard": ["Repossession Manifest", "'Item 1: harvester (co-op). Item 2: river boat named MAYBE. Item 3: generator (Mossgate). Item 4: one goat, asset 4471 (escaped; sticker eaten).'"],
	"pad_hv_field": ["Verdance One Log", "The colony ship's last entry, two hundred years old: 'Landed. Valley, river, falls. We'll call it Haven. Nobody leaves; everybody can. That's the deal.'"],
	"pad_vs_station": ["Stormwatch Log, Year 301",
	"Every hour, one line: 'Storm.' 'Storm.' 'Storm.' At the bottom of the page, in a child's hand: 'Storm. (Wren)'"],
	"pad_vs_needle": ["Builder Anchor Plate", "Pip translates: 'We could not end it. We could only hold it. Hold it until someone can end it.'"],
	"pad_vs_dock": ["Syndicate Rate Card",
	"'Light rain: 2,000. Gale, one day: 15,000. Cyclone, city-sized, one week: price on application. No refunds. Weather is final.' - M. Vex"],
	"pad_vs_eye": ["Board Security Commendation", "'Lt. Maren Vex, for outstanding flying under storm conditions. Signed, Capt. S. Korr.' Someone has scratched out 'Lt.' and written 'Captain'."],
	"pad_f_desk": ["Window One: Opening Hours", "'Open: always. Closed: never. Lunch: what is lunch?' Someone has written underneath in pencil: 'Tried to explain lunch. It took notes. - C. Postle'"],
	"pad_f_overdue": ["Overdue Yard Tally", "'Day 1: one parcel overdue. Day 2: one parcel overdue.' It goes on like that for four million lines, and then: 'Day 4,015,722: everything overdue.'"],
	"pad_f_archive": ["Archive Index, Page One", "'Item 1. One box, small, purple. To: Postmaster. From: all of us. Status: awaiting courier. Status: awaiting courier. Status: awaiting courier.'"],
	"pad_f_hall": ["Builder Works Order", "Pip translates: 'Make it kind. Make it careful. Make it so that nothing is ever lost.' Then, in smaller letters: 'Did anyone tell it when to stop?'"],
	"pad_j_gate": ["Jubilee: Terms of Entry", "'Entry: FREE! Rides: FREE! Prizes: FREE to whoever wins them! Exit: 400 credits, payable in advance, on leaving. The Management is always right. The Management is Dandy Fairweather.'"],
	"pad_j_comet": ["Builder Maintenance Slate", "Pip translates: 'Greased the Comet. Tested the Comet. Tested the Comet again. Tested the Comet forty-one more times. It is very important to be thorough.'"],
	"pad_j_lawn": ["The Lost Lawn", "Scratched under a teacup, in Builder script: 'We sat here all afternoon and did nothing at all. I would do it again.'"],
	"pad_j_top": ["Dandy's Accounts",
	"'Wheel of Fortune. Spins to date: 9,114. Jackpots to date: 0. Tears to date: (crossed out). Note to self: buy new brake pads.'"],
	"pad_ruins": ["Observatory Inscription", "Translated by Pip: 'Those who carry the lens may follow the song to the Archive.' Pip adds: 'I believe the word may also be translated as playlist.'"],
}
