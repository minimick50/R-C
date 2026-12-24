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
			{"text": "Ring the storm bell at the Crown with your hammer", "marker": "storm_bell"},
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
			{"text": "Break the frozen parcels out with your hammer", "marker": "ice_parcel", "count": 6},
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
			{"text": "Work the furnace bellows with your hammer", "marker": "bellows", "count": 4},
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
			{"text": "Wake the three keystones with your hammer", "marker": "keystone", "count": 3},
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
	"harvest": {
		"title": "Harvest Supper",
		"summary": "The Krell have clamped the three windmills in the Orchard for unlicensed use of wind. No mills, no flour. No flour, no supper. And supper is tonight.",
		"stages": [
			{"text": "Find the keeper of the Orchard", "marker": "npc_bramble"},
			{"text": "Smash the clamps on the three windmills", "marker": "mill", "count": 3},
			{"text": "Save the harvest in the barn", "marker": "barn"},
			{"text": "Sit down with Nan Bramble", "marker": "npc_bramble"},
		],
		"reward": {"xp": 720, "credits": 700},
	},
	"woollies": {
		"title": "Nine Woollies",
		"summary": "It is Corin's first day, and all nine woollies are out. They run away from anybody who comes near, which is the trick of it.",
		"stages": [
			{"text": "Herd the woollies into their pen", "marker": "woolly", "count": 9},
			{"text": "Tell Corin they are all home", "marker": "npc_corin"},
		],
		"reward": {"xp": 320, "credits": 360},
	},
	"long_glide": {
		"title": "A Dragon by the Tail",
		"summary": "Windbreak Canyon has lost its wind, and a kite maker has lost a dragon in what is left of it. Free the turbines, ride the streams, and catch it.",
		"stages": [
			{"text": "Find the kite maker in Windbreak Canyon", "marker": "npc_zeph"},
			{"text": "Release the brakes on the three turbines", "marker": "turbine", "count": 3},
			{"text": "Glide round the wind streams and catch the dragon by its tail", "marker": "dragon"},
			{"text": "Go back to Zephyrine", "marker": "npc_zeph"},
		],
		"reward": {"xp": 780, "credits": 740},
	},
	"snapped_strings": {
		"title": "Big Kevin and Friends",
		"summary": "Every one of Gus's kites snapped its string at the same time. They will be on top of the little stacks, mostly.",
		"stages": [
			{"text": "Find the lost kites", "marker": "lost_kite", "count": 6},
			{"text": "Give the kites back to Gus", "marker": "npc_gust"},
		],
		"reward": {"xp": 320, "credits": 360},
	},
	"night_mail": {
		"title": "The 11:52",
		"summary": "The night mail to Far Sorting has been held at a red signal for four years. Turn the signals green, then ride her roof and catch the mail as it goes by.",
		"stages": [
			{"text": "Talk to the stationmaster at Farthing Halt", "marker": "npc_penny"},
			{"text": "Knock the three jammed signals to green", "marker": "signal", "count": 3},
			{"text": "Catch the mailbags from the roof of the train", "marker": "mailbag", "count": 5},
			{"text": "Defeat THE HIGHWAYMAN at Far Sorting", "marker": "highwayman"},
			{"text": "Tell Penny Farthing the mail is through", "marker": "npc_penny"},
		],
		"reward": {"xp": 860, "credits": 820},
	},
	"left_luggage": {
		"title": "Left Luggage",
		"summary": "Oskar put his seven cases on the roof of the train, because somebody told him to. They came off on the bends.",
		"stages": [
			{"text": "Find the suitcases along the line", "marker": "suitcase", "count": 7},
			{"text": "Take them to Oskar", "marker": "npc_oskar"},
		],
		"reward": {"xp": 340, "credits": 380},
	},
	"crazy_green": {
		"title": "Par for the Course",
		"summary": "Six holes of crazy golf, one hammer, and a goose that says nobody is allowed to finish.",
		"stages": [
			{"text": "Find the greenkeeper", "marker": "npc_mulligan"},
			{"text": "Finish all six holes", "marker": "golf", "count": 6},
			{"text": "Defeat THE ALBATROSS", "marker": "albatross"},
			{"text": "Tell Mulligan the Green is open", "marker": "npc_mulligan"},
		],
		"reward": {"xp": 900, "credits": 860},
	},
	"last_whale": {
		"title": "The Last Whale Round",
		"summary": "Bess the sky whale goes round Halcyon once an evening, and always has. Tonight she is waiting at the Cloudwharf and will not leave, because the Krell have her calf on three ropes.",
		"stages": [
			{"text": "Cross the new bridge to the Cloudwharf", "marker": "npc_moll"},
			{"text": "Break the three net winches", "marker": "winch", "count": 3},
			{"text": "Defeat THE HARPOONER on the lookout", "marker": "harpooner"},
			{"text": "Ride Bess all the way round the city", "marker": "whale"},
			{"text": "Tell Moll Tidewater all about it", "marker": "npc_moll"},
		],
		"reward": {"xp": 420, "credits": 420},
	},
	"fallen_stars": {
		"title": "As High As a Whale",
		"summary": "Eight stars have fallen and got stuck in the air, all the way round the city, at just about the height of a whale.",
		"stages": [
			{"text": "Catch the fallen stars from the back of the whale", "marker": "fallen_star", "count": 8},
			{"text": "Take the stars to Teo", "marker": "npc_teo"},
		],
		"reward": {"xp": 260, "credits": 280},
	},
	"first_song": {
		"title": "The First Song",
		"summary": "The Makers sang their bridges. The Cantor still knows the songs, but has no hands to play them with.",
		"stages": [
			{"text": "Find where the singing comes from", "marker": "npc_cantor"},
			{"text": "Play back the three lines on the crystals", "marker": "choir_stage", "count": 3},
			{"text": "Cross the bridges of light and wake the three voices", "marker": "voice", "count": 3},
			{"text": "Silence THE CRITIC on the Bower", "marker": "critic"},
			{"text": "Listen to the First Song with the Cantor", "marker": "npc_cantor"},
		],
		"reward": {"xp": 760, "credits": 720},
	},
	"loose_notes": {
		"title": "Seven Loose Notes",
		"summary": "Some notes of the First Song were shaken loose when the Krell came. They are all over the garden, looking as if they have forgotten something.",
		"stages": [
			{"text": "Find the loose notes among the islands", "marker": "song_note", "count": 7},
			{"text": "Take them to the Cantor", "marker": "npc_cantor"},
		],
		"reward": {"xp": 320, "credits": 340},
	},
	"lost_ducks": {
		"title": "A Hundred and Eight Ducks",
		"summary": "Dot has a hundred and eight ducks, except that the eight gold ones have gone exploring.",
		"stages": [
			{"text": "Find the golden ducks", "marker": "gold_duck", "count": 8},
			{"text": "Bring them back to Dot", "marker": "npc_dot"},
		],
		"reward": {"xp": 340, "credits": 380},
	},
}

const PADS := {
	"pad_fr_canopy": ["Courier's Last Entry", "'Day 1. Bag burst. Letters everywhere. Day 2. They gave me soup. Day 3. They gave me a hammock. Day 4. I live here now. Sorry about the letters.'"],
	"pad_fr_whale": ["Ship's Log, IB 'Iron Whale'",
	"'Day 1: stuck. Day 2: stuck. Day 40: soup again. Day 6,941: soup again. Morale: warm. - H. Brandt, Skipper'"],
	"pad_fr_drowned": ["Wall Carving, North Court",
	"Pip translates: 'The water came up on a Tuesday. We moved everything up one floor. The water came up on the Wednesday also.'"],
	"pad_fr_glass": ["Sable's Workbook",
	"'Year 12. The wings are wrong. Year 13. The wings are right. Year 14. The wings were right the first time. Year 30. Needs red.'"],
	"pad_fr_shoals": ["Tide Table, Laminated", "'IN: soon. OUT: soon. Complaints about the tide should be addressed to the moon.'"],
	"pad_fr_bone": ["Krell Salvage Estimate", "'One (1) ring, brass and stone. Weight: yes. Estimated time to dismantle: six weeks. Crossed out: six months. Crossed out: send more diggers. Crossed out: do NOT send more diggers.'"],
	"pad_fr_hollow": ["Lamplighter's Rules",
	"'1. Light the lamps. 2. If a lamp is lit, leave it. 3. If something is humming, let it. 4. If something is NOT humming, run.'"],
	"pad_fr_orchard": ["Notice of Clamping", "'You have been using wind without a licence. To appeal, please breathe into the attached form.'"],
	"pad_fr_wind": ["Kite Maker's Notebook", "'Day 1: made a dragon. Day 2: made it longer. Day 5: made it longer. Day 6: cannot find dragon.'"],
	"pad_fr_mail": ["Dead Letter", "'To whoever finds this: hello. That is all. I just like getting letters, and I thought you might too.'"],
	"pad_sky_wharf": ["Harbour Bylaw 212", "'Whales have right of way. Whales have always had right of way. Do not argue with the whale.'"],
	"pad_sky_choir": ["Programme Notes", "Pip translates: 'The First Song lasts four minutes. Please do not clap between the bridges.'"],
	"pad_fr_golf": ["Rules of the Green (Goose Edition)", "'1. No golf. 2. HONK. 3. See rule 1.'"],
}
