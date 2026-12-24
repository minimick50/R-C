class_name Album
extends RefCounted
## The stamp album: a stamp for every world put right and every notable thing a courier can do.

## id: [name, how to earn it, icon, colour]
const STAMPS := {
	"verdance": ["Verdance", "Finish Episode 1", "tree-palm", Color(0.25, 0.62, 0.32)],
	"halcyon": ["Port Halcyon", "Finish Episode 2", "rocket-launch", Color(0.86, 0.5, 0.62)],
	"tessaly": ["Tessaly", "Finish Episode 3", "snowflake", Color(0.42, 0.66, 0.88)],
	"solenne": ["Solenne", "Finish Episode 4", "sun", Color(0.92, 0.68, 0.26)],
	"embrys": ["Embrys", "Finish Episode 5", "fire", Color(0.84, 0.32, 0.18)],
	"oriel": ["Oriel", "Finish Episode 6", "waves", Color(0.2, 0.66, 0.68)],
	"kaldra": ["Kaldra", "Finish Episode 7", "gear", Color(0.74, 0.42, 0.24)],
	"meridian": ["Meridian", "Finish Episode 8", "moon-stars", Color(0.46, 0.34, 0.68)],
	"seren": ["Seren", "Finish Episode 9", "planet", Color(0.4, 0.76, 0.66)],
	"haven": ["Haven Falls", "Finish Episode 10", "heart", Color(0.86, 0.36, 0.36)],
	"vesper": ["Vesper", "Finish Episode 11", "lightning", Color(0.38, 0.44, 0.62)],
	"jubilee": ["Jubilee", "Finish Episode 13", "star", Color(0.9, 0.36, 0.5)],
	"farthing": ["Farthing", "Finish Episode 12", "mailbox", Color(0.82, 0.2, 0.17)],
	"first_class": ["First Class", "Earn a gold rank on any contract", "medal", Color(0.92, 0.72, 0.22)],
	"registered": ["Registered Post", "Earn 10 gold ranks", "crown", Color(0.8, 0.56, 0.12)],
	"every_round": ["Every Round", "Complete every contract on every world", "paper-plane-tilt", Color(0.28, 0.5, 0.8)],
	"clean_sweep": ["Handle With Care", "Finish a Clear-Out without a scratch", "shield", Color(0.36, 0.6, 0.72)],
	"inside_job": ["Inside Job", "Snap out of the Grand Sorter", "stamp", Color(0.7, 0.3, 0.5)],
	"arsenal": ["Fully Loaded", "Own every weapon", "crosshair", Color(0.5, 0.5, 0.56)],
	"scrap": ["Scrap Merchant", "Defeat 300 robots", "robot", Color(0.6, 0.48, 0.32)],
	"favours": ["Good Neighbour", "Finish every side job", "star", Color(0.3, 0.66, 0.42)],
	"reader": ["Well Read", "Find 30 records", "book-open", Color(0.44, 0.4, 0.74)],
	"beacon": ["Lost Property", "Open 12 lost courier caches", "package", Color(0.8, 0.36, 0.26)],
	"beacons": ["Nothing Left Behind", "Open every lost courier cache", "map-trifold", Color(0.3, 0.6, 0.66)],
	"tube": ["Going Underground", "Bring a letter up out of the Undermail", "package", Color(0.16, 0.34, 0.58)],
	"letters": ["Not One Lost", "Deliver all thirteen lost letters", "heart", Color(0.84, 0.62, 0.24)],
	"sport": ["Good Sport", "Win three pastimes", "trophy", Color(0.3, 0.6, 0.5)],
	"champion": ["Champion", "Win the pastime on every world", "crown", Color(0.9, 0.62, 0.16)],
	"doorstep": ["First Name Terms", "Walk the post round in every town", "mailbox", Color(0.66, 0.4, 0.22)],
	"express": ["Express Post", "Earn gold on five Express rounds in the Undermail", "rocket-launch", Color(0.2, 0.42, 0.62)],
	"wings": ["Ace Courier", "Shoot down 100 ships in the Tuppence", "airplane-tilt", Color(0.36, 0.5, 0.8)],
	"photo": ["Wish You Were Here", "Take a picture in photo mode", "star", Color(0.95, 0.62, 0.42)],
	"gallery": ["Most Wanted", "Fill the rogues' gallery", "robot", Color(0.62, 0.3, 0.34)],
	"evolved": ["Growing Up", "Evolve a weapon", "sword", Color(0.9, 0.5, 0.3)],
	"arsenal2": ["Arms Race", "Evolve five weapons", "crown", Color(0.7, 0.36, 0.66)],
	"scholar": ["Star Pupil", "Spend 15 training points", "book-open", Color(0.36, 0.62, 0.5)],
	"savings": ["Nest Egg", "Hold 5,000 credits at once", "coins", Color(0.84, 0.64, 0.2)],
	"veteran": ["Old Hand", "Reach level 25", "trophy", Color(0.66, 0.4, 0.26)],
	"maxed": ["Perfectionist", "Upgrade anything to its last rank", "gear-six", Color(0.42, 0.62, 0.36)],
}

static func has(id: String) -> bool:
	return Game.flags.has("stamp_" + id)

static func count() -> int:
	var n := 0
	for id in STAMPS:
		if has(id):
			n += 1
	return n

static func _earned(id: String) -> bool:
	if Contracts.FINALE.has(id):
		return Game.is_quest_done(Contracts.FINALE[id])
	match id:
		"first_class": return Contracts.golds() >= 1
		"registered": return Contracts.golds() >= 10
		"every_round":
			for w in Contracts.FINALE:
				for j in Contracts.jobs_for(w):
					if Contracts.rank_of(w, j) == 0:
						return false
			return true
		"clean_sweep", "inside_job", "photo": return Game.flags.has(id)
		"arsenal": return Game.weapons.size() >= 11
		"scrap": return Game.enemies_defeated >= 300
		"gallery": return Rogues.count() >= Rogues.LIST.size()
		"favours":
			for q in Game.QuestData.SIDE_QUESTS:
				if not Game.is_quest_done(q):
					return false
			return true
		"reader":
			var n := 0
			for k in Game.collected:
				if String(k).begins_with("pad_"):
					n += 1
			return n >= 30
		"beacon": return Dressing.cache_count() >= 12
		"beacons": return Dressing.cache_count() >= Dressing.WORLDS.size() * Dressing.CACHES
		"sport": return Pastime.wins() >= 3
		"express": return Express.golds() >= 5
		"doorstep": return PostRound.wins() >= QuarterPlans.PLANS.size()
		"champion": return Pastime.wins() >= Game.WORLD_ORDER.size()
		"tube": return Post.collected() >= 1
		"letters": return Post.delivered() >= Post.STATIONS.size()
		"wings": return int(Game.flags.get("ships_downed", 0)) >= 100
		"evolved", "arsenal2":
			var k := 0
			for w in Mastery.WEAPONS:
				if Mastery.evolved(w):
					k += 1
			return k >= (1 if id == "evolved" else 5)
		"scholar": return Mastery.spent() >= 15
		"savings": return Game.credits >= 5000
		"veteran": return Game.level >= 25
		"maxed":
			for k in ["blaster", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc", "tether", "uplink", "glider", "postmark", "hammer"]:
				if int(Game.upgrades.get(k, 0)) >= 3:
					return true
	return false

## Looks for newly earned stamps. A save from before there was an album gets its back-dated stamps in one quiet go.
static func check() -> void:
	var fresh := []
	for id in STAMPS:
		if not has(id) and _earned(id):
			Game.flags["stamp_" + id] = true
			fresh.append(id)
	if fresh.is_empty():
		return
	if fresh.size() > 3:
		Game.notify.emit("%d stamps added to your album" % fresh.size(), UI.GOLD)
		return
	Sfx.sting("item")
	for id in fresh:
		Game.notify.emit("New stamp: %s" % STAMPS[id][0], STAMPS[id][3].lightened(0.35))

## One stamp, drawn with a perforated edge. Unearned ones are a grey outline with how to get them.
class Stamp extends Control:
	var id := ""
	func _draw() -> void:
		var s: Array = Album.STAMPS[id]
		var got := Album.has(id)
		var r := Rect2(Vector2.ZERO, size)
		var paper := UI.CREAM if got else Color(0.13, 0.18, 0.26)
		draw_rect(r, paper)
		var hole := 4.0
		var back := Color(UI.NAVY, 1.0)
		var nx := int(size.x / 11.0)
		var ny := int(size.y / 11.0)
		for i in nx + 1:
			for y in [0.0, size.y]:
				draw_circle(Vector2(i * size.x / nx, y), hole, back)
		for i in ny + 1:
			for x in [0.0, size.x]:
				draw_circle(Vector2(x, i * size.y / ny), hole, back)
		var inner := r.grow(-9)
		var c: Color = s[3]
		if got:
			draw_rect(inner, c)
			draw_circle(inner.position + Vector2(inner.size.x * 0.5, inner.size.y * 0.42), minf(inner.size.x, inner.size.y) * 0.36, c.lightened(0.18))
		else:
			draw_rect(inner, Color(0.17, 0.22, 0.31), false, 2.0)
		var ic := 46.0
		draw_texture_rect(UI.icon(s[2]), Rect2(inner.position + Vector2(inner.size.x * 0.5 - ic * 0.5, inner.size.y * 0.42 - ic * 0.5),
			Vector2(ic, ic)), false, UI.CREAM if got else Color(0.32, 0.38, 0.48))
		var big := 15
		while big > 9 and UI.bold_font.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > inner.size.x - 2.0:
			big -= 1
		draw_string(UI.bold_font, Vector2(inner.position.x, inner.end.y - 8), s[0], HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, big,
			UI.CREAM if got else Color(0.5, 0.56, 0.65))
