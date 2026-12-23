class_name Rogues
extends RefCounted
## The rogues' gallery: everything Jax has beaten, how often, and what works on it. Pictures: tools/dev/portraits.gd.

## id: [name, the worlds it is found on, what to know about it]. The last thirteen are the bosses.
const LIST := {
	"scrapper": ["Krell Scrapper", ["verdance", "halcyon", "tessaly", "solenne", "embrys", "oriel", "kaldra", "meridian", "haven",
	"vesper"], "Cheap, cheerful and mostly teeth. When it glows red it is about to lunge. Hit it hard right then and it loses its nerve."],
	"hornet": ["Krell Hornet", ["verdance", "halcyon", "tessaly", "solenne", "embrys", "oriel", "kaldra", "meridian", "seren", "haven",
	"vesper"], "It hangs still while its eye fills with light, and then it fires. A good hit in that moment spoils the shot."],
	"trooper": ["Krell Trooper", ["halcyon", "tessaly", "solenne", "embrys", "oriel", "kaldra", "meridian", "seren", "haven", "vesper"],
	"Plants his feet and fires three shots in a row, aimed at where you are going. So change your mind about where you are going."],
	"bruiser": ["Krell Bruiser", ["verdance", "halcyon", "tessaly", "solenne", "embrys", "oriel", "kaldra", "meridian", "seren", "haven",
	"vesper"], "Watch for the red circle. When it fills, be outside it or up in the air. Land a wrench slam on its head and you bounce."],
	"rimeback": ["Rimeback", ["tessaly"], "Half haystack, half snowplough. It charges in a straight line, so stop being on that line."],
	"duneborer": ["Duneborer", ["solenne"], "Swims under the sand, where nothing can hurt it. Get off the spot it marks, then hit it when it bursts up."],
	"aegis": ["Aegis Trooper", ["oriel", "kaldra", "meridian", "seren", "haven", "vesper"],
	"Starglass turns every shot from the front. Get round the side of him, freeze him, or crack it with the Prism Cannon."],
	"magmite": ["Magmite", ["embrys"], "Its shell shrugs off nearly half of every hit. Freeze it with the Frost Lance and it shrugs off nothing."],
	"golem": ["Foundry Golem", ["kaldra"], "Solid stone, and it knows it. Lift it with the Grav Sling, then hit it while it floats."],
	"bulwark": ["Board Bulwark", ["seren", "haven", "vesper"],
	"Somebody put a big ring on the front of his riot shield. Pull it off him with the Lumen Tether."],
	"duskhound": ["Duskhound", ["meridian", "haven", "vesper"], "Never alone, and quick to charge. The Ricochet Disc loves a crowd."],
	"boxer": ["Boxed Boxer", ["farthing"], "Looks like a parcel until you are close. If it is not on the delivery sheet, leave it on the doorstep."],
	"stamper": ["Stamper", ["farthing"], "Leaps to stamp the spot you were standing on. A ring shows you where not to be."],
	"paperwing": ["Paperwing", ["farthing"], "Circles with its friends, folds its wings and dives. Tears easily."],
	"goose": ["Prize Goose", ["jubilee"], "Puts its head down and charges. Nobody has ever won an argument with one."],
	"skittle": ["Skittle", ["jubilee"], "They come in tens. Knock one flying and it takes its neighbours along."],
	"jack": ["Jack-in-the-Box", ["jubilee"], "Lobs fireworks. Hit it hard and it ducks back into its box, but it never stays in for long."],
	"excavator": ["Krell Excavator", ["verdance"], "It raises a phase shield when it is half beaten. The Phaser goes through that like butter."],
	"korr": ["Commander Korr", ["halcyon"], "Near the end he hides behind a barrier that laughs at guns. It does not laugh at a wrench."],
	"warden": ["The Warden", ["tessaly"], "Break both of its fists and the core has nobody left to protect it. Jump the low beam."],
	"juggernaut": ["The Juggernaut", ["solenne"], "Three drones hold its shield up. No drones, no shield."],
	"magmaw": ["Magmaw", ["embrys"], "Not a villain: a beast in a Krell collar. Break the three spikes while its head is down, or frozen."],
	"ascendant": ["The Ascendant", ["oriel"], "Only a full charge from the Prism Cannon gets through to Director Vance."],
	"titan": ["The Forge Titan", ["kaldra"], "The Krell clamps have to go. Rip them out with the Grav Sling and strike the core while it kneels."],
	"executor": ["The Executor", ["meridian"], "Its drones cover for each other, so one throw of the Ricochet Disc has to catch all three."],
	"liquidator": ["The Liquidator", ["seren"], "Three plates, one tether. Have them all off before the first grows back."],
	"receiver": ["The Receiver", ["haven"], "Let Pip hack both of its data ports and the firewall comes down."],
	"thunderhead": ["The Thunderhead", ["vesper"], "Armour below, storm core on top. Ride an updraft over it and shoot down."],
	"sorter": ["The Grand Sorter", ["farthing"], "Stamp a postmark, let it swallow you, wreck the works, and snap out before you are sorted."],
	"wheel": ["The Wheel of Fortune", ["jubilee"], "Rigged. Ride the rail and ring the bells until the brake jams on JACKPOT."],
}
const BOSSES := 13

## Counts one more of them. Everything that falls over in the game comes through here.
static func beat(id: String) -> void:
	Game.enemies_defeated += 1
	if not LIST.has(id):
		return
	var first := not known(id)
	Game.flags["beat_" + id] = times(id) + 1
	Game.flags["beat_last"] = id
	if first:
		Game.notify.emit("New in the rogues' gallery: %s" % LIST[id][0], UI.CREAM)

static func times(id: String) -> int:
	return int(Game.flags.get("beat_" + id, 0))

static func is_boss(id: String) -> bool:
	return LIST.keys().find(id) >= LIST.size() - BOSSES

## Saves from before there was a gallery still remember which stories are over, and so which bosses are beaten.
static func known(id: String) -> bool:
	return times(id) > 0 or (is_boss(id) and Game.is_quest_done(Contracts.FINALE[LIST[id][1][0]]))

static func count() -> int:
	return LIST.keys().filter(known).size()

static func home(id: String) -> String:
	var worlds: Array = LIST[id][1]
	if worlds.size() > 4:
		return "Almost everywhere"
	return ", ".join(worlds.map(func(w): return Album.STAMPS[w][0]))

static func picture(id: String) -> Texture2D:
	return load("res://assets/ui/rogues/%s.webp" % id)
