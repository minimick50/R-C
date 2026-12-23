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
}

const PADS := {
	"pad_fr_canopy": ["Courier's Last Entry", "'Day 1. Bag burst. Letters everywhere. Day 2. They gave me soup. Day 3. They gave me a hammock. Day 4. I live here now. Sorry about the letters.'"],
}
