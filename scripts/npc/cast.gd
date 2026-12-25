class_name Cast
extends RefCounted
## Who looks like what. Everyone with a name has a design of their own here; everyone else is drawn from the mix of creatures that lives
## on their world, and always comes out the same. A style from a level script only has to say what somebody wears.

## Coats for each kind of creature: [skin, belly, spots, fin, iris, hair].
const HIDES := {
	"walrus": [
		[Color(0.50, 0.36, 0.33), Color(0.86, 0.68, 0.58), Color(0.32, 0.20, 0.22), Color(0.3, 0.2, 0.2), Color(0.35, 0.62, 0.90), Color(0.84, 0.76, 0.62)],
		[Color(0.44, 0.47, 0.56), Color(0.82, 0.80, 0.80), Color(0.26, 0.28, 0.38), Color(0.3, 0.3, 0.4), Color(0.95, 0.66, 0.20), Color(0.92, 0.92, 0.90)],
		[Color(0.66, 0.46, 0.34), Color(0.94, 0.80, 0.66), Color(0.44, 0.26, 0.20), Color(0.3, 0.2, 0.2), Color(0.35, 0.70, 0.45), Color(0.70, 0.34, 0.14)],
		[Color(0.36, 0.34, 0.42), Color(0.74, 0.66, 0.68), Color(0.20, 0.18, 0.26), Color(0.3, 0.2, 0.2), Color(0.55, 0.75, 0.95), Color(0.38, 0.28, 0.24)]],
	"axolotl": [
		[Color(1.00, 0.50, 0.58), Color(1.00, 0.83, 0.80), Color(0.86, 0.26, 0.44), Color(0.42, 0.05, 0.30), Color(1.00, 0.66, 0.12), Color(0.9, 0.8, 0.7)],
		[Color(0.42, 0.62, 0.90), Color(0.88, 0.94, 1.00), Color(0.20, 0.36, 0.70), Color(0.95, 0.42, 0.62), Color(1.00, 0.55, 0.30), Color(0.9, 0.8, 0.7)],
		[Color(0.13, 0.13, 0.17), Color(0.98, 0.62, 0.12), Color(1.00, 0.52, 0.05), Color(1.00, 0.36, 0.05), Color(1.00, 0.72, 0.15), Color(0.9, 0.8, 0.7)],
		[Color(0.95, 0.80, 0.42), Color(1.00, 0.95, 0.80), Color(0.85, 0.52, 0.16), Color(0.78, 0.20, 0.14), Color(0.30, 0.65, 0.85), Color(0.9, 0.8, 0.7)],
		[Color(0.34, 0.66, 0.62), Color(0.88, 0.96, 0.86), Color(0.14, 0.38, 0.42), Color(0.94, 0.46, 0.24), Color(1.00, 0.78, 0.20), Color(0.9, 0.8, 0.7)]],
	"heron": [
		[Color(0.06, 0.50, 0.50), Color(0.80, 0.94, 0.84), Color(0.03, 0.26, 0.36), Color(1.00, 0.50, 0.10), Color(1.00, 0.50, 0.12), Color(0.9, 0.8, 0.7)],
		[Color(0.52, 0.60, 0.70), Color(0.96, 0.96, 0.94), Color(0.30, 0.36, 0.48), Color(0.12, 0.14, 0.26), Color(1.00, 0.76, 0.15), Color(0.9, 0.8, 0.7)],
		[Color(0.93, 0.90, 0.84), Color(1.00, 0.98, 0.94), Color(0.80, 0.74, 0.68), Color(0.80, 0.10, 0.10), Color(0.90, 0.20, 0.12), Color(0.9, 0.8, 0.7)],
		[Color(0.88, 0.36, 0.40), Color(1.00, 0.86, 0.80), Color(0.66, 0.16, 0.28), Color(0.36, 0.08, 0.34), Color(0.95, 0.80, 0.20), Color(0.9, 0.8, 0.7)],
		[Color(0.36, 0.28, 0.58), Color(0.86, 0.80, 0.94), Color(0.20, 0.14, 0.40), Color(0.98, 0.74, 0.20), Color(0.40, 0.85, 0.65), Color(0.9, 0.8, 0.7)]],
	"frog": [
		[Color(0.36, 0.68, 0.20), Color(0.96, 0.92, 0.62), Color(0.12, 0.36, 0.14), Color(0.1, 0.3, 0.1), Color(1.00, 0.62, 0.12), Color(0.9, 0.8, 0.7)],
		[Color(0.90, 0.44, 0.14), Color(1.00, 0.86, 0.60), Color(0.44, 0.12, 0.10), Color(0.3, 0.1, 0.1), Color(0.45, 0.85, 0.30), Color(0.9, 0.8, 0.7)],
		[Color(0.16, 0.56, 0.48), Color(0.86, 0.95, 0.76), Color(0.06, 0.28, 0.32), Color(0.1, 0.3, 0.3), Color(1.00, 0.40, 0.20), Color(0.9, 0.8, 0.7)],
		[Color(0.62, 0.52, 0.26), Color(0.94, 0.88, 0.70), Color(0.32, 0.24, 0.12), Color(0.3, 0.2, 0.1), Color(0.95, 0.75, 0.20), Color(0.9, 0.8, 0.7)],
		[Color(0.80, 0.78, 0.24), Color(1.00, 0.98, 0.78), Color(0.12, 0.12, 0.12), Color(0.1, 0.1, 0.1), Color(0.95, 0.35, 0.15), Color(0.9, 0.8, 0.7)]],
	"otter": [
		[Color(0.52, 0.32, 0.20), Color(0.96, 0.86, 0.70), Color(0.34, 0.19, 0.12), Color(0.90, 0.50, 0.45), Color(0.40, 0.72, 0.34), Color(0.95, 0.9, 0.8)],
		[Color(0.34, 0.22, 0.17), Color(0.88, 0.76, 0.62), Color(0.20, 0.12, 0.10), Color(0.80, 0.42, 0.40), Color(0.95, 0.66, 0.18), Color(0.95, 0.9, 0.8)],
		[Color(0.80, 0.58, 0.36), Color(1.00, 0.94, 0.82), Color(0.58, 0.36, 0.20), Color(0.92, 0.55, 0.48), Color(0.30, 0.62, 0.88), Color(0.95, 0.9, 0.8)],
		[Color(0.46, 0.46, 0.50), Color(0.94, 0.92, 0.88), Color(0.28, 0.28, 0.34), Color(0.86, 0.52, 0.50), Color(0.55, 0.36, 0.18), Color(0.95, 0.9, 0.8)]],
	"tortoise": [
		[Color(0.56, 0.62, 0.36), Color(0.90, 0.84, 0.60), Color(0.32, 0.36, 0.22), Color(0.1, 0.3, 0.1), Color(0.85, 0.55, 0.15), Color(0.93, 0.92, 0.88)],
		[Color(0.62, 0.50, 0.36), Color(0.92, 0.82, 0.62), Color(0.36, 0.26, 0.18), Color(0.2, 0.2, 0.1), Color(0.40, 0.66, 0.50), Color(0.93, 0.92, 0.88)],
		[Color(0.36, 0.52, 0.52), Color(0.84, 0.88, 0.74), Color(0.18, 0.30, 0.32), Color(0.1, 0.3, 0.3), Color(0.95, 0.70, 0.20), Color(0.93, 0.92, 0.88)]],
	"owl": [
		[Color(0.44, 0.36, 0.50), Color(0.95, 0.88, 0.76), Color(0.25, 0.18, 0.30), Color(0.22, 0.14, 0.28), Color(1.00, 0.72, 0.14), Color(0.93, 0.92, 0.88)],
		[Color(0.72, 0.44, 0.22), Color(1.00, 0.94, 0.84), Color(0.42, 0.22, 0.12), Color(0.36, 0.17, 0.10), Color(0.28, 0.66, 0.76), Color(0.93, 0.92, 0.88)],
		[Color(0.92, 0.91, 0.88), Color(1.00, 1.00, 0.98), Color(0.34, 0.34, 0.40), Color(0.30, 0.32, 0.40), Color(1.00, 0.80, 0.10), Color(0.93, 0.92, 0.88)],
		[Color(0.32, 0.40, 0.52), Color(0.88, 0.88, 0.86), Color(0.17, 0.22, 0.32), Color(0.14, 0.18, 0.28), Color(1.00, 0.56, 0.16), Color(0.93, 0.92, 0.88)]],
	"badger": [
		[Color(0.16, 0.17, 0.21), Color(0.95, 0.93, 0.88), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.95, 0.55, 0.15), Color(0.95, 0.93, 0.88)],
		[Color(0.40, 0.24, 0.17), Color(0.96, 0.88, 0.74), Color(0.2, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.45, 0.75, 0.40), Color(0.94, 0.86, 0.72)],
		[Color(0.42, 0.43, 0.47), Color(0.97, 0.96, 0.93), Color(0.2, 0.2, 0.2), Color(0.1, 0.1, 0.1), Color(0.35, 0.65, 0.92), Color(0.95, 0.93, 0.88)]],
	"lizard": [
		[Color(0.94, 0.56, 0.16), Color(1.00, 0.86, 0.60), Color(0.72, 0.24, 0.10), Color(0.12, 0.42, 0.55), Color(0.25, 0.75, 0.55), Color(0.95, 0.93, 0.88)],
		[Color(0.30, 0.62, 0.34), Color(0.90, 0.94, 0.66), Color(0.12, 0.36, 0.26), Color(0.92, 0.36, 0.16), Color(1.00, 0.72, 0.15), Color(0.95, 0.93, 0.88)],
		[Color(0.62, 0.24, 0.16), Color(0.96, 0.76, 0.52), Color(0.34, 0.10, 0.12), Color(0.95, 0.66, 0.18), Color(0.95, 0.80, 0.25), Color(0.95, 0.93, 0.88)],
		[Color(0.24, 0.56, 0.68), Color(0.88, 0.94, 0.86), Color(0.10, 0.28, 0.46), Color(0.98, 0.74, 0.22), Color(1.00, 0.45, 0.20), Color(0.95, 0.93, 0.88)],
		[Color(0.82, 0.70, 0.48), Color(1.00, 0.95, 0.82), Color(0.54, 0.38, 0.24), Color(0.62, 0.22, 0.24), Color(0.35, 0.70, 0.78), Color(0.95, 0.93, 0.88)],
		[Color(0.42, 0.44, 0.40), Color(0.86, 0.85, 0.76), Color(0.22, 0.24, 0.24), Color(0.54, 0.08, 0.10), Color(0.92, 0.82, 0.20), Color(0.95, 0.93, 0.88)]],
	"octopus": [
		[Color(0.62, 0.26, 0.62), Color(0.98, 0.70, 0.74), Color(0.36, 0.12, 0.46), Color(0.1, 0.1, 0.1), Color(1.00, 0.76, 0.20), Color(0.95, 0.93, 0.88)],
		[Color(0.88, 0.34, 0.24), Color(1.00, 0.80, 0.68), Color(0.60, 0.14, 0.16), Color(0.1, 0.1, 0.1), Color(0.35, 0.80, 0.75), Color(0.95, 0.93, 0.88)],
		[Color(0.18, 0.46, 0.60), Color(0.74, 0.92, 0.88), Color(0.08, 0.24, 0.42), Color(0.1, 0.1, 0.1), Color(1.00, 0.55, 0.25), Color(0.95, 0.93, 0.88)],
		[Color(0.88, 0.66, 0.30), Color(1.00, 0.92, 0.74), Color(0.55, 0.30, 0.14), Color(0.1, 0.1, 0.1), Color(0.55, 0.40, 0.85), Color(0.95, 0.93, 0.88)]],
	"moth": [
		[Color(0.86, 0.78, 0.66), Color(0.98, 0.95, 0.88), Color(0.6, 0.45, 0.4), Color(0.48, 0.22, 0.52), Color(0.42, 0.16, 0.55), Color(0.98, 0.94, 0.86)],
		[Color(0.44, 0.38, 0.62), Color(0.88, 0.84, 0.96), Color(0.3, 0.2, 0.4), Color(0.98, 0.70, 0.30), Color(0.15, 0.35, 0.60), Color(0.80, 0.76, 0.92)],
		[Color(0.70, 0.42, 0.26), Color(0.99, 0.88, 0.70), Color(0.4, 0.2, 0.1), Color(0.95, 0.44, 0.34), Color(0.20, 0.30, 0.24), Color(0.98, 0.80, 0.56)],
		[Color(0.62, 0.80, 0.62), Color(0.95, 0.98, 0.88), Color(0.3, 0.5, 0.3), Color(0.92, 0.50, 0.62), Color(0.18, 0.36, 0.34), Color(0.92, 0.97, 0.84)]],
	"ram": [
		[Color(0.36, 0.28, 0.28), Color(0.80, 0.68, 0.60), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.95, 0.70, 0.20), Color(0.95, 0.92, 0.85)],
		[Color(0.86, 0.74, 0.62), Color(1.00, 0.90, 0.80), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.35, 0.62, 0.85), Color(0.46, 0.30, 0.20)],
		[Color(0.19, 0.18, 0.21), Color(0.56, 0.50, 0.50), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.90, 0.60, 0.15), Color(0.62, 0.60, 0.62)]],
}

## What else grows on a head: [always, a gentleman's, a lady's, an elder's].
const GROWS := {
	"walrus": [[], ["tash"], ["thin"], ["tash"]], "axolotl": [["fronds"], [], [], []], "heron": [[], ["fan"], ["sweep"], ["sweep"]],
	"frog": [[], [], [], []], "otter": [[], [], [], []],
	"tortoise": [[], [], [], ["tash", "beard"]], "owl": [[], [], [], ["specs"]], "badger": [[], [], [], ["tash"]],
	"lizard": [[], ["spikes"], ["frill"], ["casque"]], "octopus": [[], [], [], []],
	"moth": [["feelers", "mane"], [], [], []], "ram": [["wool"], ["horns"], [], ["beard"]], "keeper": [[], ["crest"], ["halo"], ["halo"]],
	"helmet": [[], [], [], []],
}

## Who lives where, commonest first (a name twice is twice as common).
const LOCALS := {
	"verdance": ["frog", "otter", "frog", "lizard", "heron", "otter", "tortoise"],
	"halcyon": ["heron", "walrus", "heron", "owl", "otter", "octopus"],
	"tessaly": ["walrus", "ram", "badger", "walrus", "ram", "owl"],
	"solenne": ["lizard", "tortoise", "lizard", "moth", "lizard", "heron"],
	"embrys": ["badger", "axolotl", "badger", "lizard", "axolotl", "ram"],
	"oriel": ["octopus", "axolotl", "otter", "octopus", "axolotl", "frog"],
	"kaldra": ["ram", "badger", "lizard", "walrus", "ram", "octopus"],
	"meridian": ["moth", "owl", "moth", "heron", "moth", "owl"],
	"seren": ["owl", "moth", "axolotl"],
	"haven": ["frog", "otter", "tortoise", "frog", "badger", "otter"],
	"vesper": ["heron", "owl", "moth", "heron", "ram"],
	"farthing": ["tortoise", "owl", "octopus", "badger", "walrus", "otter"],
	"jubilee": ["axolotl", "frog", "octopus", "moth", "otter", "lizard", "heron", "walrus", "ram", "owl"],
}
## Which coats suit the place, for creatures that would otherwise turn up in the wrong colours.
const LOCAL_HIDES := {"embrys": {"axolotl": [2], "lizard": [2, 5], "badger": [0, 1]},
	"tessaly": {"owl": [2, 3], "badger": [2, 0], "ram": [0, 1]}, "verdance": {"lizard": [1, 3], "frog": [0, 2, 0]},
	"solenne": {"lizard": [0, 4, 2], "tortoise": [1], "moth": [2, 0], "heron": [2, 3]},
	"oriel": {"octopus": [0, 1, 2], "axolotl": [0, 1, 4]}, "kaldra": {"ram": [2, 0], "lizard": [5, 2]},
	"vesper": {"heron": [1, 2, 4], "owl": [3, 0]}}

const FIGURES := {
	"walrus": ["big", "big", "mid"], "axolotl": ["small", "mid", "small"], "heron": ["tall"], "frog": ["small", "mid", "big"],
	"otter": ["mid", "small", "mid"], "tortoise": ["mid", "small"], "owl": ["small", "tall", "mid"],
	"badger": ["mid", "small", "big"], "lizard": ["tall", "mid", "mid"], "octopus": ["mid", "tall", "big"], "moth": ["tall", "small"],
	"ram": ["big", "mid", "mid"], "keeper": ["tall"], "helmet": ["mid"],
}
const CLOTHES := {
	"big": ["dungarees", "jumper", "captain", "robe"], "small": ["jumper", "jacket", "apron", "poncho"],
	"tall": ["waistcoat", "poncho", "robe", "tailcoat"], "mid": ["jacket", "waistcoat", "dungarees", "poncho"],
}
const HER_CLOTHES := {"big": ["dungarees", "jumper", "robe"], "small": ["frock", "jumper", "apron", "poncho"],
	"tall": ["waistcoat", "robe", "poncho"], "mid": ["frock", "waistcoat", "jacket", "poncho"]}
const STANCES := {"big": ["belly", "", "hips", "belly"], "small": ["hips", "", "hip", "back"], "tall": ["back", "", "hip", "fold"],
	"mid": ["", "hips", "fold", "hip"]}

## Everybody with a name: [kind, coat, body, clothes, hat, what else, anything more]. Names that turn up on two worlds as two people are
## told apart by "world/Name".
static var _named := {
	# Those who come along for the whole story
	"Dr. Ilsa Varn": ["owl", 1, "tall", "waistcoat", "goggles", [], {"stance": "hip", "top": Color(0.16, 0.42, 0.44),
	"top2": Color(0.90, 0.36, 0.16), "pants": Color(0.46, 0.38, 0.28), "beak": Color(0.98, 0.78, 0.36)}],
	"Silas Korr": ["badger", 0, "mid", "armor", "", ["tash", "scar"], {"stance": "fold", "mood": "stern", "suit": Color(0.09, 0.09, 0.11),
	"plate": Color(0.85, 0.60, 0.12), "gloves": Color(0.10, 0.10, 0.12), "iris": Color(0.95, 0.40, 0.12)}],
	"Kito": ["frog", 0, "mid", "poncho", "ranger", [], {"stance": "hip", "top": Color(0.20, 0.46, 0.30), "top2": Color(0.93, 0.72, 0.24),
	"hat_color": Color(0.52, 0.36, 0.20)}],
	"Dez": ["octopus", 1, "mid", "dungarees", "goggles", [], {"stance": "hips", "top": Color(0.22, 0.40, 0.58), "shirt": Color(0.95, 0.80, 0.42)}],
	"Oona Reyes": ["otter", 1, "mid", "captain", "ranger", ["lash"], {"stance": "hips", "mood": "stern", "top": Color(0.18, 0.36, 0.28),
	"top2": Color(0.92, 0.74, 0.34), "hat_color": Color(0.36, 0.24, 0.15)}],
	"Mags": ["axolotl", 0, "small", "apron", "goggles", [], {"stance": "hip", "back": "fin", "top": Color(0.10, 0.42, 0.44),
	"gloves": Color(0.92, 0.45, 0.10), "apron": Color(0.40, 0.22, 0.12)}],
	"embrys/Mags": ["axolotl", 2, "small", "apron", "hard", ["lash"], {"stance": "hips", "back": "fin", "top": Color(0.58, 0.30, 0.16)}],
	# Verdance
	"Bo": ["walrus", 2, "big", "dungarees", "", ["tash"], {"stance": "belly", "top": Color(0.30, 0.50, 0.24), "shirt": Color(0.96, 0.80, 0.34)}],
	"Burr": ["lizard", 1, "tall", "poncho", "ranger", ["frill"], {"stance": "chin"}],
	"Elder Nettle": ["lizard", 1, "tall", "robe", "", ["casque", "frill"],
	{"stance": "back", "mood": "sleepy", "skin": Color(0.44, 0.64, 0.42), "fin": Color(0.95, 0.70, 0.30)}],
	"Moth": ["moth", 3, "tall", "poncho", "", ["feelers", "mane"], {"stance": "back"}],
	"Rowan": ["lizard", 3, "tall", "waistcoat", "", ["frill"], {"stance": "hip"}],
	"Sedge": ["lizard", 1, "mid", "poncho", "", ["spikes"], {"stance": "hip"}],
	"Tansy": ["lizard", 1, "small", "frock", "", ["frill"], {"mood": "wide"}],
	"Otis": ["otter", 0, "big", "dungarees", "ranger", [], {"stance": "belly", "back": "brush"}],
	"Old Fen": ["tortoise", 0, "small", "poncho", "ranger", ["tash", "beard"], {"stance": "back"}],
	"Posy": ["frog", 4, "small", "jacket", "flat", [], {"stance": "hips"}],
	# Halcyon
	"Rook Adeyemi": ["walrus", 0, "big", "captain", "captain", ["tash"],
	{"stance": "belly", "top": Color(0.07, 0.13, 0.30), "top2": Color(0.95, 0.62, 0.12), "hat_color": Color(0.93, 0.91, 0.86),
	"gloves": Color(0.36, 0.19, 0.10), "scale": 1.0}],
	"Pell": ["tortoise", 0, "mid", "waistcoat", "flat", ["tash"], {"stance": "back", "top": Color(0.16, 0.30, 0.56),
	"top2": Color(0.90, 0.32, 0.18), "hat_color": Color(0.16, 0.30, 0.56)}],
	"halcyon/Juno": ["octopus", 0, "tall", "waistcoat", "", [], {"stance": "hip", "top": Color(0.13, 0.12, 0.18), "top2": Color(0.96, 0.72, 0.20)}],
	"Sefa Ondine": ["moth", 1, "tall", "robe", "", ["feelers", "mane"], {"stance": "back", "top": Color(0.20, 0.26, 0.46), "top2": Color(0.92, 0.78, 0.46)}],
	"Vexa": ["lizard", 2, "tall", "tailcoat", "topper", ["frill"], {"stance": "hips", "top": Color(0.70, 0.12, 0.36),
	"top2": Color(1.00, 0.80, 0.26), "hat_color": Color(0.14, 0.09, 0.16), "scarf": Color(0.15, 0.62, 0.62)}],
	"Moll Tidewater": ["otter", 2, "mid", "dungarees", "beanie", ["lash"],
	{"stance": "hips", "back": "brush", "top": Color(0.92, 0.70, 0.16), "shirt": Color(0.26, 0.42, 0.60),
	"hat_color": Color(0.70, 0.18, 0.16)}],
	"Bice": ["moth", 0, "small", "jacket", "", ["feelers", "mane"], {"stance": "hip"}],
	"Teo": ["owl", 0, "small", "jumper", "", ["specs"], {"mood": "wide", "scale": 0.80}],
	"Mabel": ["heron", 3, "tall", "poncho", "", ["sweep", "lash"], {"stance": "hip"}],
	"Old Tun": ["walrus", 3, "big", "jumper", "ranger", ["tash"], {"stance": "belly"}],
	# Tessaly
	"Haldis Brekke": ["walrus", 1, "big", "captain", "captain", ["thin", "lash"],
	{"stance": "hips", "top": Color(0.62, 0.20, 0.16), "top2": Color(0.95, 0.88, 0.72), "hat_color": Color(0.62, 0.20, 0.16),
	"scale": 0.96}],
	"Halla Brandt": ["badger", 2, "mid", "captain", "captain", ["lash"], {"stance": "fold", "top": Color(0.10, 0.30, 0.40), "top2": Color(0.92, 0.70, 0.26)}],
	"Tove Lindqvist": ["axolotl", 1, "small", "apron", "goggles", ["lash"],
	{"stance": "hips", "back": "fin", "top": Color(0.86, 0.44, 0.14), "gloves": Color(0.22, 0.24, 0.30)}],
	"Olek": ["ram", 0, "big", "dungarees", "", ["wool", "horns", "beard"], {"stance": "belly"}],
	"Kasimir": ["badger", 1, "big", "captain", "ranger", ["tash"], {"stance": "hips", "mood": "stern", "top": Color(0.34, 0.24, 0.17),
	"top2": Color(0.82, 0.74, 0.60)}],
	"Nils": ["walrus", 2, "big", "jumper", "beanie", ["tash"], {"stance": "belly", "top": Color(0.16, 0.24, 0.42),
	"top2": Color(0.92, 0.88, 0.78), "hat_color": Color(0.72, 0.20, 0.14)}],
	"Britta": ["ram", 1, "small", "apron", "wrap", ["wool"], {"stance": "hips"}],
	"Dr. Anwen Saar": ["heron", 1, "tall", "waistcoat", "goggles", ["sweep", "lash"], {"stance": "chin"}],
	"Gudrun": ["ram", 2, "big", "jumper", "beanie", ["wool"], {"stance": "fold", "mood": "stern"}],
	"Old Sven": ["walrus", 1, "big", "jumper", "", ["tash"], {"stance": "belly", "mood": "sleepy"}],
	"Mrs Lund": ["otter", 3, "mid", "frock", "wrap", ["lash"], {"stance": "belly", "mood": "sleepy"}],
	"Ingmar": ["badger", 0, "small", "jacket", "beanie", [], {"stance": "hips"}],
	# Solenne
	"Zara Okafor": ["lizard", 0, "small", "apron", "goggles", ["spikes", "lash"],
	{"stance": "hips", "back": "long", "top": Color(0.18, 0.50, 0.56), "gloves": Color(0.40, 0.22, 0.12), "mood": "wide"}],
	"Neve Oduya": ["tortoise", 1, "tall", "robe", "", ["lash"], {"stance": "back", "back": "shell", "top": Color(0.20, 0.46, 0.50),
	"top2": Color(0.95, 0.74, 0.30)}],
	"Matteo Reyes": ["otter", 2, "mid", "waistcoat", "flat", [], {"stance": "hip", "back": "brush", "top": Color(0.70, 0.26, 0.14),
	"top2": Color(0.98, 0.78, 0.26)}],
	"Omar": ["badger", 1, "mid", "dungarees", "goggles", [], {"stance": "hips"}],
	"Zeb": ["lizard", 4, "mid", "waistcoat", "ranger", ["spikes"], {"stance": "chin", "back": "long"}],
	"Professor Quist": ["owl", 0, "small", "poncho", "ranger", ["specs"], {"stance": "chin"}],
	"Tamsin Hale": ["lizard", 4, "mid", "dungarees", "ranger", ["frill", "lash"], {"stance": "hips", "back": "long"}],
	"Samira Vat": ["octopus", 3, "small", "apron", "wrap", ["lash"], {"stance": "hips", "top": Color(0.90, 0.80, 0.56), "gloves": Color(0.32, 0.12, 0.58)}],
	"solenne/Wren": ["heron", 3, "tall", "poncho", "goggles", ["fan", "lash"], {"stance": "hip", "mood": "wide"}],
	"solenne/Pell": ["tortoise", 1, "small", "poncho", "ranger", ["beard"], {"stance": "back"}],
	"Basim": ["lizard", 2, "mid", "waistcoat", "wrap", [], {"stance": "fold"}],
	# Embrys
	"Otto Brask": ["badger", 0, "big", "dungarees", "hard", ["tash"], {"stance": "hips", "top": Color(0.60, 0.26, 0.12),
	"shirt": Color(0.86, 0.78, 0.62), "hat_color": Color(0.96, 0.66, 0.12), "scale": 1.02}],
	"Bex Ardent": ["lizard", 2, "mid", "jacket", "ranger", ["spikes", "lash"], {"stance": "hips", "back": "long", "top": Color(0.42, 0.24, 0.14)}],
	"Vetch Hollow": ["axolotl", 2, "mid", "dungarees", "goggles", [], {"stance": "chin", "back": "fin"}],
	"Sable": ["axolotl", 2, "small", "apron", "goggles", ["lash"], {"stance": "hip", "back": "fin", "top": Color(0.46, 0.16, 0.20)}],
	"Neeko": ["lizard", 3, "small", "apron", "goggles", ["frill", "lash"],
	{"stance": "hips", "back": "long", "mood": "wide", "top": Color(0.92, 0.50, 0.14), "scale": 0.86}],
	"Harl": ["badger", 1, "mid", "dungarees", "hard", [], {"stance": "fold", "hat_color": Color(0.96, 0.66, 0.12)}],
	"Ruth": ["badger", 2, "small", "jacket", "hard", ["lash"], {"stance": "hips", "hat_color": Color(0.90, 0.36, 0.14)}],
	"Cole": ["ram", 2, "mid", "waistcoat", "goggles", ["wool"], {"stance": "hip"}],
	# Oriel
	"Marisol": ["axolotl", 4, "mid", "jacket", "goggles", ["lash"], {"stance": "hips", "back": "fin"}],
	"Old Ondine": ["octopus", 2, "small", "frock", "", ["lash"], {"stance": "back", "mood": "sleepy"}],
	"Old Perrin": ["tortoise", 2, "small", "jumper", "captain", ["tash", "beard"], {"stance": "back", "back": "shell"}],
	"Uncle Pim": ["frog", 2, "big", "jumper", "goggles", [], {"stance": "belly", "mood": "sleepy"}],
	"Tilly": ["otter", 2, "small", "poncho", "ranger", ["lash"], {"stance": "hips", "mood": "wide", "scale": 0.88}],
	"Nerys": ["axolotl", 0, "mid", "waistcoat", "", ["lash"], {"stance": "hip", "back": "fin"}],
	# Kaldra
	"Marshal Juno Okafor": ["lizard", 2, "mid", "armor", "ranger", ["frill", "lash"],
	{"stance": "hips", "mood": "stern", "back": "long", "scale": 1.06, "hat_color": Color(0.26, 0.20, 0.18)}],
	"Dex Marrow": ["octopus", 0, "tall", "waistcoat", "goggles", [], {"stance": "chin", "mood": "wide"}],
	"Dig": ["ram", 2, "big", "dungarees", "goggles", ["wool", "horns", "beard"], {"stance": "belly"}],
	"Hedda": ["badger", 2, "small", "apron", "goggles", ["lash"], {"stance": "hips"}],
	"Little Bolt": ["badger", 1, "small", "jacket", "flat", [], {"stance": "hips", "mood": "wide", "scale": 0.82}],
	"Hollis": ["heron", 1, "tall", "waistcoat", "captain", ["sweep"], {"stance": "back"}],
	"Tamsin Reyes": ["otter", 0, "small", "jacket", "", ["lash"], {"stance": "hip", "back": "brush"}],
	"Grit": ["lizard", 5, "mid", "jacket", "flat", ["spikes"], {"stance": "fold"}],
	# Meridian
	"Elder Sefa Tull": ["owl", 2, "tall", "robe", "", ["specs"], {"stance": "back", "top": Color(0.18, 0.24, 0.44), "top2": Color(0.94, 0.78, 0.40)}],
	"Rook Hallam": ["moth", 2, "tall", "poncho", "", ["feelers", "mane", "lash"],
	{"stance": "hip", "mood": "wide", "top": Color(0.16, 0.42, 0.50), "top2": Color(0.98, 0.72, 0.28)}],
	"Grandmother Lark": ["owl", 0, "small", "poncho", "", ["specs"], {"stance": "belly", "mood": "sleepy"}],
	"Wick": ["moth", 1, "tall", "tailcoat", "", ["feelers", "mane"], {"stance": "back"}],
	"Ephraim": ["owl", 3, "tall", "robe", "", [], {"stance": "back", "mood": "wide"}],
	"Old Wen": ["heron", 1, "tall", "waistcoat", "ranger", ["sweep"], {"stance": "back"}],
	"Little Bo": ["moth", 0, "small", "jumper", "", ["feelers", "mane"], {"mood": "wide"}],
	# Haven
	"Nana Vega": ["", 0, "", "", "", [], {"hero": true, "skin": Color(0.46, 0.56, 0.72), "belly": Color(0.90, 0.92, 0.95),
	"fin": Color(0.86, 0.88, 0.94), "top": Color(0.42, 0.20, 0.44), "top2": Color(0.94, 0.90, 0.80),
		"pants": Color(0.30, 0.28, 0.36), "crest": "long", "lashes": true, "iris": Color(0.95, 0.66, 0.16), "scale": 0.86}],
	"Nan Bramble": ["badger", 2, "small", "frock", "", ["tash", "lash"], {"stance": "hips"}],
	"Marta": ["otter", 1, "mid", "frock", "wrap", ["lash"], {"stance": "hips"}],
	"haven/Old Tam": ["tortoise", 0, "mid", "dungarees", "flat", ["tash", "beard"], {"stance": "back"}],
	"jubilee/Old Tam": ["tortoise", 0, "mid", "waistcoat", "flat", ["tash", "beard"], {"stance": "back"}],
	"Pell the Younger": ["tortoise", 0, "mid", "waistcoat", "", [], {"stance": "back", "mood": "wide", "top": Color(0.16, 0.30, 0.56)}],
	"Corin": ["otter", 0, "small", "poncho", "ranger", [], {"stance": "back", "mood": "wide", "back": "brush"}],
	"haven/Bram": ["frog", 0, "small", "jacket", "flat", [], {"stance": "hips", "mood": "wide", "scale": 0.80}],
	"Nell": ["otter", 3, "mid", "waistcoat", "ranger", ["lash"], {"stance": "hip"}],
	# Vesper
	"Hollis Brand": ["owl", 2, "mid", "captain", "goggles", ["lash"], {"stance": "hips", "mood": "stern", "top": Color(0.90, 0.62, 0.14),
	"top2": Color(0.20, 0.26, 0.36)}],
	"Lark": ["heron", 0, "tall", "waistcoat", "goggles", ["fan"], {"stance": "hip", "mood": "wide"}],
	"Ossian": ["ram", 0, "mid", "jacket", "goggles", ["wool", "horns"], {"stance": "fold"}],
	"vesper/Wren": ["owl", 1, "small", "jacket", "goggles", ["lash"], {"stance": "hips", "mood": "wide", "scale": 0.92}],
	"Tilda Ampere": ["moth", 1, "tall", "tailcoat", "goggles", ["mane", "lash"],
	{"stance": "hips", "mood": "wide", "top": Color(0.16, 0.18, 0.30), "top2": Color(1.00, 0.84, 0.24), "scarf": Color(0.98, 0.78, 0.16)}],
	"Zephyrine": ["heron", 4, "tall", "robe", "", ["fan", "lash"], {"stance": "back"}],
	"Gus": ["owl", 3, "small", "jacket", "", [], {"stance": "hips", "mood": "wide", "scale": 0.80}],
	"Squib": ["moth", 2, "small", "jacket", "goggles", ["mane"], {"stance": "hip"}],
	# Farthing: Quill's coat went to the one rider the Express ever kept
	"Clementine Postle": ["heron", 0, "tall", "tailcoat", "", ["fan", "lash"],
	{"stance": "hip", "top": Color(0.42, 0.13, 0.34), "top2": Color(0.98, 0.76, 0.42), "scarf": Color(1.00, 0.72, 0.10),
	"pants": Color(0.24, 0.24, 0.32)}],
	"Penny Farthing": ["otter", 0, "mid", "captain", "captain", ["lash"],
	{"stance": "hips", "top": Color(0.14, 0.24, 0.42), "top2": Color(0.84, 0.18, 0.14), "hat_color": Color(0.14, 0.24, 0.42)}],
	"Officer Crimp": ["badger", 0, "mid", "captain", "captain", ["tash"],
	{"stance": "back", "mood": "stern", "top": Color(0.18, 0.20, 0.30), "hat_color": Color(0.18, 0.20, 0.30)}],
	"Dobbs": ["tortoise", 2, "mid", "waistcoat", "flat", [], {"stance": "fold", "mood": "sleepy"}],
	"Mrs Abernathy": ["frog", 3, "small", "frock", "", ["lash"], {"stance": "belly"}],
	"Marguerite": ["heron", 4, "tall", "robe", "", ["sweep", "lash"], {"stance": "back"}],
	"Mr Fitch": ["owl", 3, "tall", "tailcoat", "topper", ["specs"], {"stance": "back"}],
	"Oban": ["walrus", 3, "big", "robe", "", ["tash"], {"stance": "belly"}],
	"Oskar": ["walrus", 2, "mid", "waistcoat", "flat", ["tash"], {"stance": "chin"}],
	"Mr Docket": ["octopus", 2, "mid", "waistcoat", "flat", [], {"stance": "fold"}],
	# Jubilee
	"Mrs Hoopla": ["octopus", 1, "tall", "tailcoat", "topper", ["lash"],
	{"stance": "hips", "mood": "wide", "top": Color(0.16, 0.34, 0.60), "top2": Color(1.00, 0.84, 0.30), "scarf": Color(0.96, 0.92, 0.84),
	"hat_color": Color(0.12, 0.12, 0.16), "hat_color2": Color(1.0, 0.8, 0.25)}],
	"Barnaby Bo": ["ram", 1, "big", "captain", "topper", ["wool", "horns"], {"stance": "belly"}],
	"Mulligan": ["tortoise", 0, "mid", "dungarees", "flat", ["beard"], {"stance": "hips"}],
	"Aunt Bettany": ["walrus", 0, "big", "robe", "ranger", ["thin", "lash"], {"stance": "belly"}],
	"Colm": ["badger", 1, "mid", "waistcoat", "", [], {"stance": "hip"}],
	"Pia": ["axolotl", 3, "small", "frock", "", ["lash"], {"stance": "back"}],
	"Dot": ["frog", 4, "small", "jumper", "", ["lash"], {"stance": "hips", "mood": "wide", "scale": 0.80}],
	"jubilee/Wren": ["owl", 1, "small", "jacket", "goggles", ["lash"], {"stance": "hips", "mood": "wide", "scale": 0.92}],
	"Nettie": ["axolotl", 3, "small", "apron", "flat", ["lash"], {"stance": "hips", "mood": "wide", "back": "fin", "top": Color(0.88, 0.40, 0.26),
	"top2": Color(0.96, 0.88, 0.70), "pants": Color(0.30, 0.36, 0.50)}],
	"Topsy": ["axolotl", 1, "mid", "waistcoat", "flat", ["lash"], {"stance": "hip"}],
	# Villains
	"Rhys Vance": ["lizard", 5, "tall", "tailcoat", "", ["casque"], {"stance": "back", "mood": "stern", "top": Color(0.95, 0.95, 0.92),
	"top2": Color(0.75, 0.18, 0.15), "scarf": Color(0.75, 0.18, 0.15), "pants": Color(0.16, 0.16, 0.20)}],
	"Director Crane": ["heron", 2, "tall", "tailcoat", "", ["sweep", "lash"],
	{"stance": "back", "mood": "stern", "top": Color(0.93, 0.93, 0.95), "top2": Color(0.82, 0.62, 0.30), "scarf": Color(0.16, 0.16, 0.20),
	"pants": Color(0.16, 0.16, 0.20), "beak": Color(0.24, 0.22, 0.26)}],
}
const ELDERS := ["Old ", "Elder ", "Grandmother ", "Nan ", "Uncle ", "Mr ", "Mrs "]
const HERS := ["Ines", "Tamsin", "Wren", "Lia", "Neve", "Anwen", "Mira Kell", "Amara", "Joss", "Maren", "Pavla", "Signe"]

## Everything PersonRig needs to know about somebody, from what a level script says they wear.
static func style(p_name: String, wears: Dictionary) -> Dictionary:
	if wears.get("hero", false) or wears.has("kind"):
		return wears
	var out := wears.duplicate()
	var who: Array = _named.get("%s/%s" % [Game.location, p_name], _named.get(p_name, []))
	if not who.is_empty():
		if who[0] != "":
			_grow(out, who[0], who[1])
			out.merge({"frame": who[2], "outfit": who[3], "hat": who[4], "extras": GROWS[who[0]][0] + who[5]}, true)
		out.merge(who[6], true)
		return out
	if wears.get("keeper", false):
		return keeper(out, p_name)
	return _anyone(out, p_name)

static func _grow(out: Dictionary, kind: String, coat: int) -> void:
	var c: Array = HIDES[kind][coat % HIDES[kind].size()]
	out.merge({"kind": kind, "skin": c[0], "belly": c[1], "spots": c[2], "fin": c[3], "iris": c[4], "hair": c[5]}, true)

## The Keepers were made, not born: porcelain bells with a light inside.
static func keeper(wears: Dictionary, p_name: String) -> Dictionary:
	var out := wears.duplicate()
	var china := Color(0.93, 0.92, 0.88)
	out.merge({"kind": "keeper", "frame": "tall", "outfit": "bell", "extras": [["halo"], ["crest"], [], ["crest"]][absi(hash(p_name)) % 4],
		"gloves": china, "skin": china,
		"glow": Color(0.35, 0.92, 0.85)})
	return out

## Somebody ordinary, from round here.
static func _anyone(out: Dictionary, p_name: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(Game.location + p_name + str(out.get("top"))))
	var locals: Array = LOCALS.get(Game.location, LOCALS["jubilee"])
	var kind: String = out.get("kind_wanted", locals[rng.randi() % locals.size()])
	var coats: Array = LOCAL_HIDES.get(Game.location, {}).get(kind, range((HIDES[kind] as Array).size()))
	_grow(out, kind, coats[rng.randi() % coats.size()])
	var size := float(out.get("scale", 1.0))
	var child: bool = out.get("child", size < 0.90)
	var lady: bool = out.get("lady", p_name in HERS)
	var elder := ELDERS.any(func(w): return p_name.begins_with(w))
	var frames: Array = FIGURES[kind]
	var frame: String = "small" if child else frames[rng.randi() % frames.size()]
	out["frame"] = frame
	if child:
		out["scale"] = 0.80
		out["mood"] = "wide"
	var rack: Array = HER_CLOTHES[frame] if lady else CLOTHES[frame]
	if not out.get("outfit", "") in rack:
		out["outfit"] = rack[rng.randi() % rack.size()]
	out["extras"] = GROWS[kind][0] + (GROWS[kind][3] if elder else GROWS[kind][2] if lady else GROWS[kind][1] if not child else [])
	if lady and kind != "keeper":
		out["extras"] = out["extras"] + ["lash"]
	var hats := {"cap": ["flat", "captain", "beanie"] if Game.location in ["tessaly", "kaldra"] else ["flat", "flat", "captain"],
		"ranger": ["ranger"], "goggles": ["goggles"], "hard": ["hard"]}
	if hats.has(out.get("hat", "")):
		var some: Array = hats[out["hat"]]
		out["hat"] = some[rng.randi() % some.size()]
	else:
		out["hat"] = {"tessaly": ["beanie", "", "beanie", "wrap"], "solenne": ["wrap", "", "ranger", ""],
			"embrys": ["hard", "", "", "goggles"], "meridian": ["wrap", "", "", ""]}.get(Game.location,
			["", "", "", "flat"])[rng.randi() % 4]
	if kind == "moth" and out["hat"] not in ["", "goggles"]:
		out["extras"] = ["mane"]
	var tails := {"axolotl": "fin", "lizard": "long", "otter": "brush"}
	if tails.has(kind) and not out["outfit"] in ["robe", "captain", "frock"]:
		out["back"] = tails[kind]
	elif kind == "tortoise" and out["outfit"] in ["waistcoat", "dungarees", "jumper"] and rng.randf() < 0.7:
		out["back"] = "shell"
	if not out.has("stance"):
		out["stance"] = STANCES[frame][rng.randi() % 4]
		if out["outfit"] == "poncho" and out["stance"] == "fold":
			out["stance"] = "back"           # a blanket does not fold with the arms
	return out

## Number `i` of the people who walk the lanes. Taken in turn from the locals, so that no two neighbours are the same.
static func local(i: int, wear: Color, child: bool) -> Dictionary:
	var locals: Array = LOCALS.get(Game.location, LOCALS["jubilee"])
	var trim: Color = [Color(0.92, 0.78, 0.44), Color(0.92, 0.88, 0.78), Color(0.80, 0.40, 0.24), Color(0.30, 0.38, 0.46), Color(0.62, 0.70, 0.50)][(i * 3) % 5]
	return _anyone({"kind_wanted": locals[(i + absi(hash(Game.location)) % 3) % locals.size()], "top": wear, "top2": trim.lerp(wear, 0.12),
		"pants": Color(0.28, 0.27, 0.30).lerp(wear, 0.2), "lady": i % 2 == 1, "child": child,
		"hat": ["", "cap", "", "goggles", ""][i % 5]}, "local %d" % i)

## The Krell's soldiers: whoever is in there, nobody has seen them without the helmet.
static func soldier(plate: Color) -> Dictionary:
	return {"kind": "helmet", "frame": "mid", "outfit": "armor", "plate": plate, "suit": Color(0.16, 0.17, 0.20),
		"gloves": Color(0.13, 0.13, 0.15), "boots": Color(0.13, 0.13, 0.15), "skin": plate, "mood": "stern"}
