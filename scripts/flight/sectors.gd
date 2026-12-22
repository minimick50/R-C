class_name Sectors
extends RefCounted
## What waits between the worlds. Each run is a stretch of space with its own look and a chain of stages; see SpaceFlight for
## what a stage's "do" can be: talk, reach, wave, escort, collect, strike, ace, locks and gate.

## How each world looks from orbit.
const WORLDS := {
	"verdance": {"sea": Color(0.05, 0.28, 0.42), "low": Color(0.12, 0.42, 0.16), "high": Color(0.36, 0.5, 0.24), "air": Color(0.4, 0.85, 0.85), "level": 0.44, "cover": 0.55, "caps": 0.06},
	"halcyon": {"sea": Color(0.75, 0.5, 0.62), "low": Color(0.88, 0.66, 0.62), "high": Color(0.62, 0.5, 0.78), "air": Color(1.0, 0.72, 0.78), "gas": 1.0, "cover": 0.3},
	"tessaly": {"sea": Color(0.12, 0.34, 0.58), "low": Color(0.6, 0.74, 0.88), "high": Color(0.95, 0.98, 1.0), "air": Color(0.6, 0.85, 1.0), "level": 0.52, "cover": 0.3, "caps": 0.14},
	"solenne": {"sea": Color(0.1, 0.42, 0.45), "low": Color(0.9, 0.66, 0.36), "high": Color(0.66, 0.36, 0.22), "air": Color(1.0, 0.8, 0.5), "level": 0.3, "cover": 0.12, "caps": 0.03},
	"embrys": {"sea": Color(1.0, 0.3, 0.05), "low": Color(0.16, 0.1, 0.1), "high": Color(0.3, 0.2, 0.2), "air": Color(1.0, 0.45, 0.25), "level": 0.4, "cover": 0.35, "caps": 0.0, "cloud": Color(0.35, 0.22, 0.24, 0.8), "night": 0.2},
	"oriel": {"sea": Color(0.06, 0.45, 0.55), "low": Color(0.72, 0.88, 0.78), "high": Color(0.96, 0.92, 0.88), "air": Color(0.5, 0.95, 1.0), "level": 0.6, "cover": 0.4, "caps": 0.05},
	"kaldra": {"sea": Color(0.3, 0.14, 0.14), "low": Color(0.78, 0.4, 0.24), "high": Color(0.95, 0.66, 0.38), "air": Color(1.0, 0.65, 0.5), "level": 0.34, "cover": 0.18, "caps": 0.08},
	"meridian": {"sea": Color(0.2, 0.16, 0.34), "low": Color(0.62, 0.44, 0.3), "high": Color(0.85, 0.66, 0.4), "air": Color(0.8, 0.6, 1.0), "level": 0.36, "cover": 0.2, "caps": 0.05, "night": 1.2},
	"seren": {"sea": Color(0.7, 0.8, 0.95), "low": Color(0.5, 0.82, 0.74), "high": Color(0.95, 0.97, 1.0), "air": Color(0.7, 0.9, 1.0), "level": 0.58, "cover": 0.8, "caps": 0.0},
	"vesper": {"sea": Color(0.2, 0.18, 0.24), "low": Color(0.5, 0.3, 0.24), "high": Color(0.62, 0.42, 0.32), "air": Color(0.55, 0.6, 0.95), "level": 0.3, "cover": 0.95, "caps": 0.0, "cloud": Color(0.42, 0.43, 0.55, 1.0)},
	"jubilee": {"sea": Color(0.08, 0.3, 0.42), "low": Color(0.14, 0.45, 0.35), "high": Color(0.7, 0.5, 0.65), "air": Color(1.0, 0.6, 0.75), "level": 0.4, "cover": 0.3, "caps": 0.05, "night": 3.0},
	"farthing": {"sea": Color(0.14, 0.34, 0.5), "low": Color(0.85, 0.62, 0.2), "high": Color(0.8, 0.34, 0.16), "air": Color(1.0, 0.85, 0.6), "level": 0.42, "cover": 0.4, "caps": 0.04},
}
const DOWN := {"verdance": "haven", "halcyon": "halcyon"}

## sky: [void, nebula a, nebula b, density, sun colour]. rocks: [how many, spread, kind, biggest]. haze: [colour, density].
const RUNS := {
	"verdance": {"to": "halcyon", "name": "THE SHAKEDOWN RUN", "sky": [Color(0.012, 0.02, 0.05), Color(0.1, 0.35, 0.6), Color(0.5, 0.25, 0.7), 0.6, Color(1.0, 0.92, 0.78)], "rocks": [150, Vector3(900, 260, 900), "a", 26.0], "station": Vector3(-160, 60, -900), "traffic": 5,
		"stages": [
			{"do": "talk", "say": [["Pip", "Atmosphere cleared! She flies! Mouse steers, W and S for the throttle, Shift to burn. Go on, throw her about a bit."], ["Jax", "Oh, I've missed you, girl."]]},
			{"do": "reach", "at": Vector3(-160, 40, -790), "r": 130.0, "text": "Fly to the way station", "say": [["Pip", "That's the Verdance way station. Traffic control for the whole lane. Swing by and say hello."]]},
			{"do": "wave", "foes": [{"dart": 2}, {"dart": 3}], "text": "Shoot down the raiders", "say": [["Pip", "Company! Krell raiders, coming in hot! Aim at the little circle in front of them, that's where they're GOING to be."]]},
			{"do": "wave", "foes": [{"dart": 3, "wasp": 5}, {"dart": 4}], "text": "Shoot down the second wing", "say": [["Pip", "More of them! Hold right mouse over a target and let go for a missile. Space rolls us out of trouble."]]},
			{"do": "gate", "text": "Fly into the lane spire", "say": [["Pip", "Sky's clear. See that big stone fork? Lane spire. The Builders left them lying about. Fly between the arms and hold on to something."]]},
		],
		"arrive": [["Pip", "Port Halcyon. Busiest trade hub this side of the Veil - and home of Ilsa's Archive."], ["Ilsa", "Take us down to the landing mesa, pilot. The Archive's on the west spire."]]},
	"halcyon": {"to": "tessaly", "name": "THE MAIL MUST GO THROUGH", "sky": [Color(0.03, 0.02, 0.05), Color(0.55, 0.25, 0.5), Color(0.95, 0.5, 0.4), 0.8, Color(1.0, 0.8, 0.7)], "rocks": [220, Vector3(1000, 240, 1300), "b", 34.0], "wrecks": 5, "traffic": 6,
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Halcyon's traffic lanes. There's a mail freighter up ahead with its hazard lights on. The Dear Doris."], ["Doris", "(over comms) Any ship, any ship! Krell raiders are after my post! I've got four thousand birthday cards aboard!"]]},
			{"do": "escort", "from": Vector3(60, 0, -260), "to": Vector3(-120, 40, -1500), "waves": [{"dart": 3}, {"dart": 2, "wasp": 6}, {"dart": 3, "lancer": 1}], "text": "Protect the Dear Doris", "say": [["Jax", "We're a courier short of a birthday. Stick close, Doris."]]},
			{"do": "gate", "text": "Follow the Doris into the lane spire", "say": [["Doris", "(over comms) Bless you, Vega. If you've got a birthday coming up, it'll be on time."]]},
		],
		"arrive": [["Pip", "Tessaly. Ice, more ice, and - according to the Archive - whatever the Veil-builders left under it."], ["Ilsa", "Look at it, Jax. Nobody's charted the far side of Tessaly in three hundred years."], ["Jax", "Then we'll be the first. Hold on - this landing might get bumpy."]]},
	"tessaly": {"to": "solenne", "name": "THROUGH THE VEIL", "sky": [Color(0.03, 0.05, 0.09), Color(0.2, 0.6, 0.75), Color(0.45, 0.35, 0.8), 1.1, Color(0.8, 0.95, 1.0)], "rocks": [320, Vector3(900, 380, 900), "ice", 38.0], "haze": [Color(0.3, 0.5, 0.62), 0.0016], "mines": 26,
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Tessaly. That's the Veil ahead: three hundred years of ice and fog, and nobody's ever charted a way through it."], ["Ilsa", "Somebody did, once. The Builders left three beacons. Wake them, and they'll show us the lane."]]},
			{"do": "collect", "n": 3, "what": "beacon", "spread": 620.0, "guard": {"wasp": 4}, "text": "Find and wake the Veil beacons", "say": [["Pip", "Fog, ice, AND mines. Lovely. Slow down with S if it gets tight."]]},
			{"do": "wave", "foes": [{"dart": 4}, {"dart": 3, "lancer": 1}], "text": "Clear the Krell scouts", "say": [["Pip", "Krell scouts! They've been waiting for somebody to light the way for them!"]]},
			{"do": "gate", "text": "Take the lane through the Veil", "say": [["Ilsa", "The beacons are singing to each other. There - the spire! It's been there the whole time."]]},
		],
		"arrive": [["Pip", "We're through the Veil. Every chart we own just ran out - and there's a planet out here. A sunny one."], ["Ilsa", "Jax, there are city lights down there. Somebody lives on the far side of the Veil."], ["Jax", "And Krell transponders next to them. Vance beat us here. Take us down, Pip."]]},
	"solenne": {"to": "embrys", "name": "VANCE'S REARGUARD", "sky": [Color(0.05, 0.03, 0.02), Color(0.85, 0.5, 0.2), Color(0.7, 0.25, 0.2), 0.8, Color(1.0, 0.78, 0.5)], "rocks": [170, Vector3(1100, 260, 1100), "a", 30.0], "hulk": ["frigate", Vector3(0, 30, -950), 3.2],
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Solenne. Vance is running for the end of lane seven, and he's left a frigate behind to slow us down. A big one."], ["Jax", "How big?"], ["Pip", "Look up. No, more up."]]},
			{"do": "wave", "foes": [{"dart": 4}, {"dart": 3, "wasp": 5}], "text": "Break through the fighter screen"},
			{"do": "strike", "text": "Cripple the frigate", "say": [["Pip", "It's shielded! See the glowing nodes on its back? Pop those first, then hit the reactor. Mind the turrets."]]},
			{"do": "gate", "text": "Follow Vance into the lane", "say": [["Jax", "That's one way to say excuse me. Punch it, Pip."]]},
		],
		"arrive": [["Pip", "End of lane seven. One planet, and it's on fire. Mostly. The bits that aren't on fire are about to be."], ["Ilsa", "Vance's ion trail runs straight into that planet. Embrys, the map calls it. 'The Forge.'"], ["Jax", "There's a settlement on the north shelf. Take us down next to it, Pip. Gently. It's on fire."]]},
	"embrys": {"to": "oriel", "name": "THE SLAG CLOUD", "sky": [Color(0.05, 0.015, 0.015), Color(0.62, 0.14, 0.06), Color(0.85, 0.36, 0.1), 0.62, Color(1.0, 0.6, 0.35)], "rocks": [420, Vector3(700, 420, 1300), "b", 46.0], "haze": [Color(0.4, 0.16, 0.1), 0.0009],
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Embrys. That's a slag cloud: every bit of rock the volcanoes ever threw this high. And somebody's in there. One engine. Fast."], ["Sable", "(over comms, amused) So you're the courier. I'm Sable. Vance pays me by the wreck."]]},
			{"do": "wave", "foes": [{"dart": 3, "wasp": 4}, {"dart": 3, "lancer": 1}], "text": "Deal with Sable's wingmen"},
			{"do": "ace", "name": "SABLE", "hp": 900.0, "text": "Duel Sable among the rocks", "taunts": ["Not bad. For a postman.", "You fly like you're late for something.", "All right. ALL right. Nobody pays me enough for this!"], "say": [["Sable", "(over comms) Just you and me, then. Try to keep up."]]},
			{"do": "gate", "text": "Take the deep lane", "say": [["Pip", "She's running! And she dropped her cargo. It's... it's somebody's luggage. We should return that."]]},
		],
		"arrive": [["Pip", "End of the deep lane. One planet. It's glowing. Not on fire - glowing. I'm choosing to find that encouraging."], ["Korr", "(over comms) Krell fleet in orbit. Twelve ships, all docked on the north shore. Vance brought everyone."], ["Ilsa", "There - the island village on the south shore. The beacons are Veil-builder work. Take us down beside them, Pip."]]},
	"oriel": {"to": "kaldra", "name": "THE BLOCKADE", "sky": [Color(0.015, 0.035, 0.05), Color(0.1, 0.6, 0.65), Color(0.8, 0.45, 0.7), 0.7, Color(0.9, 1.0, 1.0)], "rocks": [120, Vector3(1200, 260, 1200), "ice", 28.0], "hulk": ["frigate", Vector3(-260, 60, -900), 3.2], "hulk2": ["frigate", Vector3(320, -40, -1150), 3.2], "ally": "verdict",
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Oriel. Vance is in Korr's brig, but his fleet didn't get the memo. They've strung a blockade across the lane."], ["Korr", "(over comms) Verdict here. I'll draw their fire. You're smaller and more annoying, so you do the damage."]]},
			{"do": "wave", "foes": [{"dart": 4, "lancer": 1}, {"dart": 4, "lancer": 1}], "text": "Clear the interceptors"},
			{"do": "strike", "text": "Knock out the first frigate", "say": [["Korr", "(over comms) Port side frigate's shields are cycling. Nodes, then reactor. By the book, Vega."], ["Jax", "There's a book?"]]},
			{"do": "strike", "text": "Knock out the second frigate", "which": 2, "call": {"wasp": 6}, "say": [["Pip", "One down! The other one's launching drones. Lots of drones."]]},
			{"do": "gate", "text": "Take the Cradle's heading", "say": [["Korr", "(over comms) Lane's open. Adequate flying, Vega."]]},
		],
		"arrive": [["Pip", "End of the Cradle's heading. One planet, with a ring round it. Half a ring. The other half's on the ground."], ["Korr", "(over comms) Prisoner's secure. And Vega - Krell Board flagship in orbit. The Ledger. That's Chairwoman Crane's ship."], ["Ilsa", "Flak over the high plateau. There's a town down in the Lowlands, inside the fallen ring. Land us there, Pip."]]},
	"kaldra": {"to": "meridian", "name": "THE OLD LOCKS", "sky": [Color(0.04, 0.02, 0.05), Color(0.5, 0.25, 0.6), Color(0.95, 0.55, 0.3), 0.75, Color(1.0, 0.82, 0.6)], "rocks": [260, Vector3(850, 300, 1000), "a", 40.0], "ruins": 7,
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Kaldra. The Builders' map says there's a lane here. The Builders also locked it. With guards. That are still on shift."]]},
			{"do": "locks", "n": 3, "guard": {"sentinel": 1}, "text": "Open the Builder locks", "say": [["Ilsa", "The locks answer to energy. Shoot the crystals until they ring! The sentinels fold their blades when they fire - that's your moment."]]},
			{"do": "wave", "foes": [{"dart": 4}, {"dart": 3, "lancer": 2}], "text": "Hold off the Board fighters", "say": [["Pip", "Board fighters coming up behind us! They want the lane too!"]]},
			{"do": "gate", "text": "Take the unmarked lane", "say": [["Pip", "The spire's awake! Nobody's used this lane in eleven thousand years. I'd like that on record."]]},
		],
		"arrive": [["Pip", "Off the edge of every chart. One planet. Half of it's daytime and half of it's night, and it's been that way forever."], ["Korr", "(over comms) Contact on the long-range scope. Gold hull. It's the Ledger - Crane got here first."], ["Ilsa", "Campfires on the twilight line. People live here, Jax. Set us down near them, Pip."]]},
	"meridian": {"to": "seren", "name": "THE SHIPS THAT STOPPED", "sky": [Color(0.015, 0.012, 0.035), Color(0.25, 0.2, 0.6), Color(0.2, 0.5, 0.6), 0.65, Color(0.85, 0.8, 1.0)], "rocks": [130, Vector3(900, 320, 1000), "b", 30.0], "wrecks": 22, "mines": 18, "haze": [Color(0.16, 0.14, 0.3), 0.0008],
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Meridian. The Lantern's lit behind us and the road goes on - straight through a ships' graveyard. The Board shot at everyone who ever took this lane."], ["Jax", "Then somebody ought to bring back what they were carrying. Find me their flight recorders, Pip."]]},
			{"do": "collect", "n": 5, "what": "recorder", "spread": 560.0, "guard": {"wasp": 3}, "text": "Recover the lost flight recorders", "say": [["Pip", "Five beacons, very faint. Mind the wrecks. And the mines. And whatever's living in the wrecks."]]},
			{"do": "wave", "foes": [{"dart": 4, "wasp": 5}, {"dart": 4, "lancer": 2}], "text": "Break the picket line", "say": [["Pip", "That's the Board picket line, and they've noticed us tidying up after them. Guns hot!"]]},
			{"do": "gate", "text": "Follow the Lantern's heading", "say": [["Jax", "Forty-one names on those recorders. We'll get them home."]]},
		],
		"arrive": [["Pip", "End of the Lantern's heading. A world made of... clouds? With islands on top. Floating ones. Nobody told me about floating ones."], ["Korr", "(over comms) Gold hull in orbit. The Ledger. She's here, Vega - and she's landing something heavy."], ["Ilsa", "Islands, Jax. Floating gardens. There's a landing stone on the western one. Set us down there, Pip."]]},
	"seren": {"to": "haven", "name": "THE LEDGER", "sky": [Color(0.02, 0.03, 0.06), Color(0.3, 0.55, 0.9), Color(0.95, 0.75, 0.5), 0.85, Color(1.0, 0.95, 0.85)], "rocks": [110, Vector3(1200, 320, 1200), "ice", 30.0], "hulk": ["carrier", Vector3(0, 40, -1250), 1.7], "ally": "verdict",
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Seren. Crane's in Korr's brig. But her flagship isn't. That's the Ledger, Jax. All of it."], ["Korr", "(over comms) No Chairwoman, no orders. They'll fight until somebody switches it off. Verdict's with you."], ["Rina", "(over comms, crackling) Jax? JAX! Is that you? I can see the flashes from the porch!"], ["Jax", "Ri! Bit busy! Put the kettle on!"]]},
			{"do": "wave", "foes": [{"dart": 5}, {"dart": 4, "lancer": 2}, {"dart": 3, "wasp": 7}], "text": "Get past the Ledger's fighters"},
			{"do": "strike", "text": "Bring down the Ledger", "call": {"dart": 3, "wasp": 5}, "say": [["Korr", "(over comms) Four shield nodes along the spine. Then the reactor, aft, between the engines."]]},
			{"do": "gate", "text": "Take the lane home", "say": [["Pip", "The Board's biggest ship. Gone. We should put that on the side of the van."], ["Jax", "Take us home, Pip."]]},
		],
		"arrive": [["Pip", "Next stop: home. Verdance. It's been a while. I hope somebody watered the plants."], ["Korr", "(over comms) Prisoners secure. Both of them. Crane asked for a window seat. She didn't get one."], ["Jax", "Pip. Plot a course for Verdance. Haven Falls. Set us down in the meadow above town."]]},
	"haven": {"to": "vesper", "name": "RUNNING THE STORM BELT", "sky": [Color(0.02, 0.02, 0.05), Color(0.3, 0.3, 0.75), Color(0.5, 0.8, 1.0), 1.2, Color(0.8, 0.85, 1.0)], "rocks": [240, Vector3(800, 320, 1000), "b", 34.0], "haze": [Color(0.24, 0.26, 0.42), 0.0013], "storm": true,
		"stages": [
			{"do": "talk", "say": [["Pip", "This is the storm belt. Vesper's weather reaches all the way out here. If the sky goes white, roll."], ["Jax", "Somebody sent a parcel through THAT?"]]},
			{"do": "wave", "foes": [{"skiff": 3}, {"skiff": 3, "wasp": 4}], "text": "Fight off the Syndicate skiffs", "say": [["Pip", "Red sails! Those aren't Board. They've got lightning on sticks!"]]},
			{"do": "collect", "n": 3, "what": "buoy", "spread": 520.0, "guard": {"skiff": 1}, "text": "Relight Stormwatch's weather buoys", "say": [["Hollis", "(faint, crackling) ...any ship... buoys are dark... can't guide you in without the buoys..."]]},
			{"do": "gate", "text": "Ride the lane to Vesper", "say": [["Hollis", "(clearer) Kestrel, I see you! Come straight down the line. Do NOT stop to look at the lightning."]]},
		],
		"arrive": [["Pip", "Vesper. Storm moon. I can't actually see the ground. I can't see anything. I can hear it, though."], ["Jax", "Flat-topped mesa, one weather mast. Somebody left a light on for us."]]},
	"vesper": {"to": "farthing", "name": "THE PARCEL RIVER", "sky": [Color(0.04, 0.03, 0.03), Color(0.85, 0.6, 0.3), Color(0.35, 0.55, 0.8), 0.7, Color(1.0, 0.9, 0.7)], "rocks": [90, Vector3(1000, 280, 1100), "a", 26.0], "parcels": true, "traffic": 3,
		"stages": [
			{"do": "talk", "say": [["Pip", "We're past the edge of everything, then left. And look at that. It's a river. It's a river made of PARCELS."], ["Jax", "Rina's drones are in there somewhere. Let's fish some out."]]},
			{"do": "collect", "n": 6, "what": "drone", "spread": 420.0, "guard": {"wasp": 2}, "text": "Rescue Rina's courier drones", "say": [["Rina", "(over comms) They've each got a little orange light. They'll be ever so frightened."]]},
			{"do": "wave", "foes": [{"wasp": 7}, {"sentinel": 1, "wasp": 5}], "text": "Shake off the river's keepers", "say": [["Pip", "Something doesn't like us taking things OUT of the river!"]]},
			{"do": "gate", "text": "Follow the parcels", "say": [["Jax", "If you want to know where the post goes... go with the post."]]},
		],
		"arrive": [["Pip", "It's lovely! It's all gold! It's completely covered in boxes!"], ["Rina", "(over comms) Farthing. It's real. Grandad wasn't making it up. Don't stand still, Jax."]]},
	"farthing": {"to": "jubilee", "name": "TEN PAST EIGHT", "sky": [Color(0.02, 0.03, 0.09), Color(0.95, 0.35, 0.6), Color(0.2, 0.7, 0.85), 0.9, Color(1.0, 0.75, 0.65)], "rocks": [130, Vector3(900, 320, 1000), "ice", 28.0], "station": Vector3(180, 70, -820), "traffic": 9, "mines": 14,
		"stages": [
			{"do": "talk", "say": [["Pip", "Clear of Farthing. There's a queue. Jax, there's an actual QUEUE. All these ships have got golden tickets."], ["Jax", "And how many are coming the other way?"], ["Pip", "...None. Oh. I don't like that."]]},
			{"do": "wave", "foes": [{"wasp": 8}, {"wasp": 6, "dart": 3}], "text": "Shoot down the ticket inspectors", "say": [["Dandy Fairweather", "(on every channel) Tickets please! TICKETS please! My little inspectors will just be checking your hull for weapons. By removing it."]]},
			{"do": "collect", "n": 5, "what": "lifeboat", "spread": 430.0, "guard": {"wasp": 2}, "text": "Pick up the people who tried to leave", "say": [["Pip", "Lifeboats! Somebody DID try to leave. They've been drifting out here with a balloon."]]},
			{"do": "ace", "name": "THE BARKER", "hp": 1500, "text": "Deal with the Barker", "taunts": ["Step right up!", "No refunds!", "You must be THIS TALL to shoot me down!"], "say": [["Dandy Fairweather", "Oh, a TROUBLEMAKER. Barker! Show this gentleman to the end of the queue."]]},
			{"do": "gate", "text": "Follow the lights", "say": [["Jax", "Hold on, Rina."]]},
		],
		"arrive": [["Pip", "Oh, LOOK at it. It's all lit up. It's got a rollercoaster you can see from SPACE."], ["Jax", "Ten past eight in the evening, all the way round. That's not possible."], ["Pip", "Neither am I, and I'm lovely."]]},
}

## Patrols: a repeatable run above each world, from the contracts board. par = seconds for gold, silver and bronze.
const PATROLS := {
	"verdance": [[{"dart": 3}, {"dart": 3, "wasp": 4}, {"dart": 4, "lancer": 1}], [110, 170, 320]], "halcyon": [[{"wasp": 8}, {"dart": 4, "wasp": 4}, {"lancer": 2, "dart": 3}], [120, 180, 330]],
	"tessaly": [[{"dart": 4}, {"lancer": 2}, {"dart": 4, "wasp": 6}], [130, 190, 340]], "solenne": [[{"dart": 5}, "frigate"], [150, 230, 400]], "embrys": [[{"dart": 3, "wasp": 5}, "ace"], [140, 220, 400]],
	"oriel": [[{"lancer": 2, "dart": 3}, "frigate"], [160, 240, 420]], "kaldra": [[{"sentinel": 2}, {"dart": 5, "lancer": 2}], [140, 210, 380]], "meridian": [[{"wasp": 10}, {"dart": 4, "lancer": 2}, {"wasp": 6, "sentinel": 1}], [150, 220, 390]],
	"seren": [[{"sentinel": 2}, "frigate"], [170, 250, 430]], "haven": [[{"dart": 4}, {"dart": 4, "lancer": 1}, {"lancer": 3}], [130, 195, 360]], "vesper": [[{"skiff": 3}, {"skiff": 4, "wasp": 4}, "ace"], [170, 250, 430]], "jubilee": [[{"wasp": 10}, {"skiff": 3, "dart": 3}, {"lancer": 3, "wasp": 6}, "ace"], [200, 290, 480]], "farthing": [[{"wasp": 8, "sentinel": 1}, {"dart": 4, "skiff": 2}, "ace"], [180, 260, 450]],
}
const PATROL_SKY := {"verdance": "verdance", "halcyon": "halcyon", "tessaly": "tessaly", "solenne": "solenne", "embrys": "embrys", "oriel": "oriel", "kaldra": "kaldra", "meridian": "meridian", "seren": "seren", "haven": "verdance", "vesper": "haven", "farthing": "vesper", "jubilee": "farthing"}

static func planet(id: String) -> Dictionary:
	return WORLDS["verdance" if id == "haven" else id]

## Everything about a run, whether part of the story or a patrol ("patrol_oriel").
static func run(id: String) -> Dictionary:
	if not id.begins_with("patrol_"):
		return RUNS.get(id, RUNS["verdance"])
	var w := id.trim_prefix("patrol_")
	var like: Dictionary = RUNS[PATROL_SKY[w]]
	var r := {"to": w, "from": w, "patrol": true, "name": "ORBITAL PATROL", "sky": like["sky"], "rocks": [like["rocks"][0], like["rocks"][1], like["rocks"][2], like["rocks"][3]], "stages": [], "par": PATROLS[w][1], "arrive": []}
	if like.has("wrecks"):
		r["wrecks"] = like["wrecks"]
	var n := 0
	for s in PATROLS[w][0]:
		n += 1
		if s is Dictionary:
			r["stages"].append({"do": "wave", "foes": s, "text": "Clear the sky  (%d of %d)" % [n, PATROLS[w][0].size()]})
		elif s == "frigate":
			r["hulk"] = ["frigate", Vector3(0, 40, -760), 3.2]
			r["stages"].append({"do": "strike", "text": "Cripple the frigate"})
		else:
			r["stages"].append({"do": "ace", "name": ["SABLE", "THE BAILIFF'S SON", "COLD COMFORT"][absi(hash(w)) % 3], "hp": 1000.0, "text": "Beat the ace", "taunts": ["Lucky shot.", "Stop that!", "Fine! Keep your orbit!"]})
	r["stages"][0]["say"] = [["Pip", "Patrol's on the clock. Clear the sky, and we're home for tea."]]
	return r
