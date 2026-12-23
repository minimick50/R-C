class_name FrontierQuests
extends RefCounted
## The missions and records of the lands beyond the passes, in the same form as scripts/quests.gd.

const QUESTS := {
	"canopy": {
		"title": "Post for the Treetops",
		"summary": "There is a village in the great trees east of Mossgate that has not had any post for eleven years. Krell saw rigs cut the road, and now they have started on the trees.",
		"stages": [
			{"text": "Take the east pass to the Canopy", "marker": "npc_burr"},
			{"text": "Wreck the Krell saw rigs", "marker": "saw_rig", "count": 3},
			{"text": "Climb the Root Stair and find Elder Nettle", "marker": "npc_nettle"},
			{"text": "Ring the storm bell at the Crown with your wrench", "marker": "storm_bell"},
			{"text": "Defeat TIMBER JACK", "marker": "timber_jack"},
			{"text": "Tell Elder Nettle the trees are safe", "marker": "npc_nettle"},
		],
		"reward": {"xp": 260, "credits": 260},
	},
	"old_letters": {
		"title": "Eleven Years of Letters",
		"summary": "The last courier's bag burst in a gale and the letters are still up there, stuck in the branches. Tansy has been keeping count.",
		"stages": [
			{"text": "Find the lost letters in the treetops", "marker": "old_letter", "count": 8},
			{"text": "Bring them to Tansy", "marker": "npc_tansy"},
		],
		"reward": {"xp": 140, "credits": 180},
	},
	"iron_whale": {
		"title": "The Iron Whale",
		"summary": "Something west of the station has been tapping out the same four letters for nineteen years. An icebreaker went down the glacier and never came up. Its crew are still aboard.",
		"stages": [
			{"text": "Follow the tapping through the west pass", "marker": "npc_halla"},
			{"text": "Jolt the ship's frozen boilers awake with the Arc Caster", "marker": "boiler", "count": 3},
			{"text": "Sound the horn from the bridge", "marker": "ship_horn"},
			{"text": "Calm GRANDMOTHER FROST down", "marker": "grandmother"},
			{"text": "Report to Skipper Halla", "marker": "npc_halla"},
		],
		"reward": {"xp": 380, "credits": 340},
	},
	"frozen_post": {
		"title": "Best Before",
		"summary": "The ship was carrying the station's post when it froze in. The parcels are out on the lake, each in its own block of ice.",
		"stages": [
			{"text": "Break the frozen parcels out with your wrench", "marker": "ice_parcel", "count": 6},
			{"text": "Take them to Bosun Nils", "marker": "npc_nils"},
		],
		"reward": {"xp": 180, "credits": 220},
	},
	"drowned_city": {
		"title": "Let There Be Light",
		"summary": "The spring under Old Solenne burst its banks a thousand years ago and drowned the place. Professor Quist has found the temple. She has not found the way in.",
		"stages": [
			{"text": "Find Professor Quist in the Drowned City", "marker": "npc_quist"},
			{"text": "Turn the mirrors until the light reaches the great lens", "marker": "sun_mirror"},
			{"text": "Hold the temple stair against the Krell raiders", "marker": "temple_stair"},
			{"text": "Bring out the Sun Disc", "marker": "sun_disc"},
			{"text": "Give the Sun Disc to Professor Quist", "marker": "npc_quist"},
		],
		"reward": {"xp": 460, "credits": 420},
	},
	"city_tablets": {
		"title": "Please Do Not Touch",
		"summary": "Omar has one job: keep count of the tablets. There were six. There are now none. He would like this put right before the Professor looks in the box.",
		"stages": [
			{"text": "Find the missing tablets", "marker": "city_tablet", "count": 6},
			{"text": "Slip them back to Omar", "marker": "npc_omar"},
		],
		"reward": {"xp": 200, "credits": 240},
	},
	"glassworks": {
		"title": "The Last Blow",
		"summary": "Sable is the last glassblower on Embrys. The Phoenix has stood unfinished on its rock for thirty years, for want of four colours of sand and somebody to work the bellows.",
		"stages": [
			{"text": "Find the Glassworks past the eastern fields", "marker": "npc_sable"},
			{"text": "Gather the four coloured sands", "marker": "glass_sand", "count": 4},
			{"text": "Work the furnace bellows with your wrench", "marker": "bellows", "count": 4},
			{"text": "Keep everything away from the glass while it cools", "marker": "glass_bird"},
			{"text": "Show Sable the Phoenix", "marker": "npc_sable"},
		],
		"reward": {"xp": 520, "credits": 480},
	},
	"small_birds": {
		"title": "A Bird for Every Year",
		"summary": "Sable made one little glass bird every year while waiting to finish the big one. The heat haze stole them, or possibly the magmites did.",
		"stages": [
			{"text": "Find the little glass birds", "marker": "small_bird", "count": 6},
			{"text": "Take them home to Sable", "marker": "npc_sable"},
		],
		"reward": {"xp": 220, "credits": 260},
	},
	"shoals": {
		"title": "Keeper of the Light",
		"summary": "The lighthouse on the Shoals has been dark since somebody smashed its lens. The three pieces are out in the bay, and the bay keeps coming and going.",
		"stages": [
			{"text": "Find the lighthouse keeper on the Shoals", "marker": "npc_perrin"},
			{"text": "Find the pieces of the lens", "marker": "lens_piece", "count": 3},
			{"text": "Climb the lighthouse and fit the lens", "marker": "lamp_room"},
			{"text": "Defeat THE WRECKER", "marker": "wrecker"},
			{"text": "Tell Old Perrin the light is burning", "marker": "npc_perrin"},
		],
		"reward": {"xp": 580, "credits": 540},
	},
	"sea_glass": {
		"title": "A Hundred Years' Patience",
		"summary": "Tilly is making a window out of sea glass. It needs eight good pieces to start with. They only twinkle when the tide is out.",
		"stages": [
			{"text": "Collect sea glass from the sand bars", "marker": "sea_glass", "count": 8},
			{"text": "Bring it to Tilly", "marker": "npc_tilly"},
		],
		"reward": {"xp": 240, "credits": 280},
	},
	"boneyard": {
		"title": "What Goes Down",
		"summary": "A Builder ring fell out of the sky before there were people to see it. Dig thinks three old keystones are holding it to the ground. Dig is quite often right.",
		"stages": [
			{"text": "Find the scrap dealer in the Boneyard", "marker": "npc_dig"},
			{"text": "Wake the three keystones with your wrench", "marker": "keystone", "count": 3},
			{"text": "Climb the floating stones to the Eye", "marker": "sky_eye"},
			{"text": "Lay THE LAST GUARD to rest", "marker": "last_guard"},
			{"text": "See what Dig makes of it", "marker": "npc_dig"},
		],
		"reward": {"xp": 640, "credits": 600},
	},
	"lost_gears": {
		"title": "Going for a Walk",
		"summary": "Little Bolt is building a walker that only goes for walks. It wants six good gears out of the dead machines.",
		"stages": [
			{"text": "Find gears in the wrecks", "marker": "lost_gear", "count": 6},
			{"text": "Give the gears to Little Bolt", "marker": "npc_bolt"},
		],
		"reward": {"xp": 260, "credits": 300},
	},
	"hollow": {
		"title": "Six Lamps",
		"summary": "The dark in Moth Hollow has come right up to the lamplighter's tent. There are six lamps to light, and something asleep in the middle that would like to see them.",
		"stages": [
			{"text": "Find the lamplighter at the edge of the dark", "marker": "npc_wick"},
			{"text": "Light the six lamps", "marker": "moth_lamp", "count": 6},
			{"text": "Guard the cocoon while it wakes", "marker": "cocoon"},
			{"text": "Ride the great moth up to the Moonstone", "marker": "moonstone"},
			{"text": "Go back and tell Wick", "marker": "npc_wick"},
		],
		"reward": {"xp": 700, "credits": 660},
	},
	"lamp_flies": {
		"title": "Sparks with Opinions",
		"summary": "Wick's lamp flies wandered off when the lamps went out. They think it is bedtime.",
		"stages": [
			{"text": "Find the lamp flies", "marker": "lamp_fly", "count": 7},
			{"text": "Bring them back to Wick", "marker": "npc_wick"},
		],
		"reward": {"xp": 280, "credits": 320},
	},
}

const PADS := {
	"pad_fr_canopy": ["Courier's Last Entry", "'Day 1. Bag burst. Letters everywhere. Day 2. They gave me soup. Day 3. They gave me a hammock. Day 4. I live here now. Sorry about the letters.'"],
	"pad_fr_whale": ["Ship's Log, IB 'Iron Whale'", "'Day 1: stuck. Day 2: stuck. Day 40: soup again. Day 6,941: soup again. Morale: warm. - H. Brandt, Skipper'"],
	"pad_fr_drowned": ["Wall Carving, North Court", "Pip translates: 'The water came up on a Tuesday. We moved everything up one floor. The water came up on the Wednesday also.'"],
	"pad_fr_glass": ["Sable's Workbook", "'Year 12. The wings are wrong. Year 13. The wings are right. Year 14. The wings were right the first time. Year 30. Needs red.'"],
	"pad_fr_shoals": ["Tide Table, Laminated", "'IN: soon. OUT: soon. Complaints about the tide should be addressed to the moon.'"],
	"pad_fr_bone": ["Krell Salvage Estimate", "'One (1) ring, brass and stone. Weight: yes. Estimated time to dismantle: six weeks. Crossed out: six months. Crossed out: send more diggers. Crossed out: do NOT send more diggers.'"],
	"pad_fr_hollow": ["Lamplighter's Rules", "'1. Light the lamps. 2. If a lamp is lit, leave it. 3. If something is humming, let it. 4. If something is NOT humming, run.'"],
}
