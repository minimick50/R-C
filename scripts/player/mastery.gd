class_name Mastery
extends RefCounted
## How Jax gets better: every weapon gains experience from what it defeats, learns a trick at level 3 and evolves at level 5;
## and every level Jax gains is a training point to spend on one of fifteen skills. All of it is kept in Game.flags.

const STEPS := [0, 160, 480, 1050, 2100]          # weapon experience needed for levels 1 to 5
const PER_LEVEL := 0.08                            # extra damage for each weapon level

## id: [name, evolved name, level 3 trick, level 5 evolution, colour once evolved]
const WEAPONS := {
	"blaster": ["Blaster", "Sunspitter", "Runs a third cooler", "Shots burst on impact", Color(1.0, 0.75, 0.2)],
	"crossbow": ["Thornbow", "Briarstorm", "Reloads a third faster", "Fires three thorns for the price of one", Color(0.5, 1.0, 0.35)],
	"phaser": ["Phaser", "Daybreak", "Beam lasts a third longer", "The beam leaps to a second target", Color(0.45, 0.8, 1.0)],
	"scattergun": ["Scattergun", "Thunderclap", "Pellets fly half as far again", "Fourteen pellets a blast", Color(1.0, 0.4, 0.7)],
	"arc": ["Arc Caster", "Stormcrown", "Leaps to two more targets", "Fires half as fast again", Color(0.8, 0.6, 1.0)],
	"seeker": ["Airmail", "Bulk Mail", "Six darts a volley", "Each one lands with a bigger bang", Color(0.3, 1.0, 0.8)],
	"frost": ["Frost Lance", "Absolute Zero", "Fires a third faster", "Shards burst and chill everything near", Color(0.6, 0.92, 1.0)],
	"prism": ["Prism Cannon", "Kaleidoscope", "Charges a third faster", "A full charge hits half as hard again", Color(1.0, 0.7, 1.0)],
	"grav": ["Grav Sling", "Event Horizon", "Wells hit a third harder", "Wells reach much further", Color(0.6, 0.4, 1.0)],
	"disc": ["Ricochet Disc", "Twin Moons", "Two more bounces", "Four more bounces, and hits a third harder", Color(0.5, 1.0, 0.95)],
	"hammer": ["Stamp Hammer", "Special Delivery", "Longer reach", "The third swing shakes the ground all round", Color(1.0, 0.8, 0.35)],
	"pip": ["Pip's Peashooter", "Big Pea", "Pip fires in bursts of three", "Every fourth burst starts with a pea that explodes", Color(0.6, 1.0, 0.5)],
}
const PIP_SHARE := 0.2                             # of what Jax's weapons learn, Pip picks up this much by watching

## What each kind of hit counts towards.
const KIND := {"blaster": "blaster", "bolt": "crossbow", "phaser": "phaser", "pellet": "scattergun", "arc": "arc", "seeker": "seeker",
	"frost": "frost", "disc": "disc", "hammer": "hammer", "hammer_heavy": "hammer", "hammer_slam": "hammer",
	"pip": "pip", "pip_big": "pip"}

## id: [name, what one rank does, most ranks, points each, icon, branch]
const SKILLS := {
	"feet": ["Quick Feet", "Run 5% faster", 3, 1, "arrow-fat-right", 0],
	"dodge": ["Light on the Heel", "Dodge again 15% sooner", 2, 1, "paper-plane-tilt", 0],
	"skin": ["Thick Skin", "Take 5% less damage", 3, 1, "shield", 0],
	"triple": ["Third Time Lucky", "Jump a third time in the air", 1, 3, "rocket-launch", 0],
	"wind": ["Second Wind", "Once a minute, a knock-out blow leaves you standing", 1, 3, "heart", 0],
	"eye": ["Sharp Eye", "6% of hits do double damage", 3, 1, "crosshair", 1],
	"school": ["Weapon School", "Weapons learn 25% faster", 2, 1, "book-open", 1],
	"hands": ["Steady Hands", "Fire 6% faster", 3, 1, "lightning", 1],
	"spite": ["Spite", "Hit 15% harder below a third of your health", 2, 1, "fire", 1],
	"overkill": ["Overkill", "Defeated robots explode", 1, 3, "star", 1],
	"magnet": ["Magnet", "Pick things up from 3 m further away", 2, 1, "magnet", 2],
	"zapper": ["Pip Pops Off", "Pip's blaster hits 25% harder", 3, 1, "robot", 2],
	"medic": ["Field Nurse", "Health comes back sooner and faster", 2, 1, "first-aid-kit", 2],
	"nose": ["Nose for Money", "Find 10% more credits", 3, 1, "coins", 2],
	"ears": ["Big Ears", "Pip hears lost caches from twice as far", 1, 2, "package", 2],
}
const BRANCHES := [["COURIER", Color(1.0, 0.62, 0.25)], ["GUNNER", Color(1.0, 0.42, 0.4)], ["PIP", Color(0.4, 0.9, 1.0)]]

# ------------------------------------------------------------------ weapons
static func weapon_xp(id: String) -> int:
	return int(Game.flags.get("mx_" + id, 0))

static func weapon_level(id: String) -> int:
	var x := weapon_xp(id)
	var l := 1
	for i in range(1, STEPS.size()):
		if x >= STEPS[i]:
			l = i + 1
	return l

static func trick(id: String) -> bool:
	return weapon_level(id) >= 3

static func evolved(id: String) -> bool:
	return weapon_level(id) >= 5

static func weapon_name(id: String) -> String:
	return WEAPONS[id][1] if evolved(id) else WEAPONS[id][0]

## How far through the current level, 0 to 1.
static func progress(id: String) -> float:
	var l := weapon_level(id)
	if l >= 5:
		return 1.0
	return float(weapon_xp(id) - STEPS[l - 1]) / float(STEPS[l] - STEPS[l - 1])

static func weapon_of(kind: String) -> String:
	if kind.begins_with("prism"):
		return "prism"
	if kind.begins_with("grav"):
		return "grav"
	return KIND.get(kind, "")

static func damage_bonus(id: String) -> float:
	if not WEAPONS.has(id):
		return 1.0
	var b := 1.0 + PER_LEVEL * (weapon_level(id) - 1)
	if id == "grav" and trick(id) or id == "disc" and evolved(id):
		b *= 1.33
	if Game.health < Game.max_health * 0.34:
		b *= 1.0 + 0.15 * rank("spite")
	return b

static var _boss_t := 0.0

## Every landed hit on a boss teaches the weapon in hand a little.
static func hit_boss(weapon: String) -> void:
	if Game.clock - _boss_t > 0.3 or Game.clock < _boss_t:
		_boss_t = Game.clock
		grow(weapon, 2.0)

static func gain(kind: String, amount: float) -> void:
	grow(weapon_of(kind), amount)

static func grow(id: String, amount: float) -> void:
	if id == "" or not WEAPONS.has(id):
		return
	if id != "pip":
		grow("pip", amount * PIP_SHARE)
	if weapon_level(id) >= 5:
		return
	var before := weapon_level(id)
	Game.flags["mx_" + id] = weapon_xp(id) + int(ceil(amount * (1.0 + 0.25 * rank("school"))))
	var now := weapon_level(id)
	if now == before:
		return
	var w: Array = WEAPONS[id]
	Sfx.sting("item")
	if now == 5:
		Game.notify.emit("%s has evolved: THE %s!  %s" % [w[0], String(w[1]).to_upper(), w[3]], w[4])
		Album.check()
	elif now == 3:
		Game.notify.emit("%s level 3  -  %s" % [w[0], w[2]], w[4])
	else:
		Game.notify.emit("%s level %d  -  +8%% damage" % [w[0], now], w[4])

# ------------------------------------------------------------------ skills
static func rank(id: String) -> int:
	return int(Game.flags.get("sk_" + id, 0))

static func spent() -> int:
	var n := 0
	for id in SKILLS:
		n += rank(id) * int(SKILLS[id][3])
	return n

static func points() -> int:
	return maxi(0, Game.level - 1 - spent())

static func can_learn(id: String) -> bool:
	return rank(id) < int(SKILLS[id][2]) and points() >= int(SKILLS[id][3])

static func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	Game.flags["sk_" + id] = rank(id) + 1
	Game.stats_changed.emit()
	return true

static func unlearn_all() -> void:
	for id in SKILLS:
		Game.flags.erase("sk_" + id)
	Game.stats_changed.emit()
