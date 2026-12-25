extends Frontier
## Meridian, west: Moth Hollow. A forest of mushrooms as tall as houses, so deep that no light gets in. Six lamps push the dark
## back, a bit at a time, and wake what sleeps in the middle.

const PLAN := {
	"title": "Moth Hollow", "out": Vector2(-1, 0), "res": 170, "row": 52, "gate": 48.0, "gate_h": [2.6, 4.0], "from": Vector2(-140, 50),
	"base": 5.0, "rough": 9.0, "grain": 0.013,
	"zones": [
		[Vector2(-76, 2), 11.0, 4.0, 10.0], [Vector2(20, 4), 20.0, 3.2, 12.0],
	],
	"roads": [
		[Vector2(-90, 1), Vector2(-76, 2), Vector2(-56, 10), Vector2(-40, 34), Vector2(-12, 40), Vector2(6, 22), Vector2(14, 10)],
		[Vector2(-58, 4), Vector2(-46, -26), Vector2(-20, -44), Vector2(14, -44), Vector2(28, -24), Vector2(26, -12)],
		[Vector2(-10, 44), Vector2(10, 70), Vector2(50, 66), Vector2(72, 34), Vector2(62, 4), Vector2(38, 4)],
		[Vector2(20, -48), Vector2(40, -66), Vector2(56, -58)],
	],
}
const LAMPS := [Vector2(-50, 16), Vector2(-14, 45), Vector2(-42, -30), Vector2(12, -49), Vector2(28, 74), Vector2(76, 26)]
const NEST := Vector2(20, 4)
const PEAK := Vector2(64, -76)
const PEAK_H := 27.0

var lamps: Array = []            # [flame, light, lit]
var moth: Mover
var siege: Siege
var _wings: Array = []
var _cocoon: Node3D
var _t := 0.0
var _dark := 0.0                 # 0 outside, 1 in the unlit hollow
var _env: Environment
var _base := {}

static func shape(a: float, b: float, h: float) -> float:
	var d := Vector2(a, b).distance_to(PEAK)
	return lerpf(h, PEAK_H, 1.0 - smoothstep(6.0, 13.0, d))

func bare(a: float, b: float) -> bool:
	return Vector2(a, b).distance_to(NEST) < 19.0 or Vector2(a, b).distance_to(PEAK) < 9.0

func tone(_a: float, _b: float, _h: float, c: Color) -> Color:
	return c.lerp(Color(0.2, 0.25, 0.38), 0.68)

func build() -> void:
	_forest()
	_lamps()
	_nest()
	_peak()
	_people()
	_foes()

func lit_count() -> int:
	return lamps.filter(func(l): return l[2]).size()

func tick(delta: float) -> void:
	_t += delta
	_shade(delta)
	if moth:
		var fly := 0.55 if moth._v > 0.6 else 0.12
		var rate := 9.0 if moth._v > 0.6 else 1.6
		for i in 2:
			(_wings[i] as Node3D).rotation.z = (sin(_t * rate) * fly + 0.12) * (1.0 if i == 1 else -1.0)

## Takes the light away as he comes in, and gives it back lamp by lamp.
func _shade(delta: float) -> void:
	if _env == null:
		for n in w.get_children():
			if n is WorldEnvironment:
				_env = n.environment
		if _env == null:
			return
	var at_: Vector3 = w.player.global_position
	var goal := 0.0
	if inside(at_.x, at_.z, 1.0):
		var l := p.local(at_.x, at_.z)
		goal = smoothstep(-118.0, -84.0, l.x) * (1.0 - 0.75 * float(lit_count()) / LAMPS.size()) * (1.0 - smoothstep(16.0, 24.0, at_.y))
	if absf(goal - _dark) < 0.002 and goal == 0.0:
		if _dark != 0.0:
			_dark = 0.0
			_apply()
		return
	if _dark == 0.0:
		_base = {"amb": _env.ambient_light_energy, "sun": w.sun.light_energy, "fog": _env.fog_density, "col": _env.fog_light_color,
			"tint": _env.ambient_light_color}
	_dark = move_toward(_dark, goal, delta * 0.45)
	_apply()

func _apply() -> void:
	_env.ambient_light_energy = _base["amb"] * lerpf(1.0, 0.62, _dark)
	w.sun.light_energy = _base["sun"] * lerpf(1.0, 0.1, _dark)
	_env.ambient_light_color = (_base["tint"] as Color).lerp(Color(0.42, 0.5, 0.95), 0.75 * _dark)
	_env.fog_density = _base["fog"] + 0.007 * _dark
	_env.fog_light_color = (_base["col"] as Color).lerp(Color(0.09, 0.1, 0.24), _dark)

func _exit_tree() -> void:
	super()
	if _env and not _base.is_empty():
		_dark = 0.0
		_apply()

func _forest() -> void:
	# Mushrooms like trees, mushrooms like bushes, and things that glow in between
	_giants()
	plant("mushroom", 300, 0.6, 1.3, {"clear": 2.2, "glow": 0.28, "sway": 0.02, "tint": Color(0.5, 0.9, 1.0)})
	plant("duskbulb", 300, 0.9, 2.0, {"clear": 2.2, "glow": 1.1})
	plant("grass_dusk", 900, 0.8, 1.7, {"clear": 1.7})
	plant("fern", 160, 0.7, 1.3, {"clear": 2.6, "tint": Color(0.5, 0.55, 1.1)})
	plant("rock_bare", 40, 0.8, 2.4, {"clear": 4.0, "zone": 3.0, "tint": Color(0.5, 0.44, 0.62)})
	for q in [[-30, 58], [40, 44], [-4, -62], [50, -34], [84, 48], [-62, -40]]:
		prop("dress/crystals", at(q[0], q[1], -0.2), _rng.randf() * 360.0, _rng.randf_range(1.4, 2.4), Vector3.ZERO, {"glow_cool": Color(0.6, 0.45, 1.0)})
	treasure(at(86, 50), "credits", 120, "fr_hollow_deep")
	datapad("pad_fr_hollow", at(-64, -38))

## [the model, how wide its stalks are to walk into: x, z and radius of each]
const GIANTS := [["gloom/gloom_a", [[0.0, 0.0, 1.0]]], ["gloom/gloom_b", [[0.0, 0.0, 0.95], [2.4, 1.25, 0.5]]],
	["gloom/gloom_c", [[-0.7, -0.1, 0.8], [0.8, 0.3, 0.8], [0.25, 1.3, 0.55]]]]
const HUES := [Color(0.36, 0.24, 0.66), Color(0.2, 0.34, 0.68), Color(0.6, 0.22, 0.52)]

## The forest itself: big ones wherever there is room, lesser ones round their feet, and a light under those that stand by a road.
func _giants() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var stands := []
	var groups := {}
	var lights_ := []
	var tries := 0
	while stands.size() < 250 and tries < 6000:
		tries += 1
		var big := stands.size() < 105
		var s := _rng.randf_range(0.75, 1.3) if big else _rng.randf_range(0.22, 0.5)
		var q := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * p.half
		var g := at(q.x, q.y)
		var here := Vector2(g.x, g.z)
		var road := road_distance(here)
		if p.rim(q.x, q.y) > 0.84 or bare(q.x, q.y) or in_pass(g.x, g.z, 14.0) or road < (5.6 if big else 3.2):
			continue
		if q.distance_to(p.zones[0][0]) < 15.0 + s * 3.0 or q.distance_to(NEST) < 23.0 + s * 5.0:
			continue
		var bad := false
		for k in LAMPS:
			bad = bad or q.distance_to(k) < 3.0 + s * 4.2
		for k in stands:
			bad = bad or here.distance_to(k[0]) < (float(k[1]) + s) * (3.7 if big else 2.1)
		if bad or absf(Terrain.height_at(g.x + 2.0, g.z) - g.y) > 1.6 or absf(Terrain.height_at(g.x, g.z + 2.0) - g.y) > 1.6:
			continue
		stands.append([here, s])
		var kind := _rng.randi() % 3
		var hue := _rng.randi() % 3
		var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), g - Vector3.UP * 0.1)
		var key := "%d|%d|%d|%d" % [kind, hue, floori(q.x / 26.0), floori(q.y / 26.0)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
		for c in GIANTS[kind][1]:
			var foot: Vector3 = t * Vector3(c[0], 0, c[1])
			Build.collider_cyl(body, float(c[2]) * s, 6.0 * s, foot + Vector3.UP * 2.6 * s)
		if big and road < 11.0:
			var apart := true
			for l in lights_:
				apart = apart and (l as Vector3).distance_to(g) > 17.0
			if apart and lights_.size() < 26:
				lights_.append(g)
				Build.light(self, g + Vector3.UP * 4.4 * s, [Color(0.5, 0.75, 1.0), Color(0.4, 0.95, 1.0), Color(0.8, 0.6, 1.0)][hue], 2.2, 15.0)
	for key: String in groups:
		var k := key.split("|")
		var hue: Color = HUES[int(k[1])]
		Models.many(self, GIANTS[int(k[0])][0], groups[key], {"skin_gloom": hue, "skin_stem": Color(0.74, 0.7, 0.88),
			"glow_gill": [Color(0.5, 0.65, 1.0), Color(0.3, 0.95, 1.0), Color(1.0, 0.55, 0.9)][int(k[1])], "glow_gill:energy": 1.1,
			"glow_spot": hue.lightened(0.6), "glow_spot:energy": 0.9}, {"one_shadow": true})

func _lamps() -> void:
	for i in LAMPS.size():
		var c := at(LAMPS[i].x, LAMPS[i].y)
		var n := prop("outlands/moth_lamp", c, _rng.randf() * 360.0, 1.15, Vector3(0.9, 4.0, 0.9))
		var flame := n.find_child("flame", true, false) as MeshInstance3D
		flame.material_override = Build.mat(Color(0.2, 0.18, 0.24), 0.3)
		var at_ := flame.global_position
		var light := Build.light(self, at_ + Vector3.UP * 0.6, Color(1.0, 0.78, 0.42), 0.0, 34.0)
		lamps.append([flame, light, false])
		var idx := i
		Knock.make(self, at_, 1.0, func(): _light(idx))
	marker("moth_lamp", at(LAMPS[0].x, LAMPS[0].y, 5.0))

func _nest() -> void:
	var c := at(NEST.x, NEST.y)
	_cocoon = prop("outlands/cocoon", c, 0.0, 1.0)
	Build.light(self, c + Vector3.UP * 4.0, Color(0.7, 0.6, 1.0), 2.0, 14.0)
	marker("cocoon", c + Vector3.UP * 5.0)
	for k in 9:
		var a := k * TAU / 9.0 + 0.2
		var g := at(NEST.x + cos(a) * 21.0, NEST.y + sin(a) * 21.0)
		if road_distance(Vector2(g.x, g.z)) > 4.0:
			prop("ruins/obelisk", g - Vector3.UP * 0.3, _rng.randf() * 360.0, _rng.randf_range(0.8, 1.1), Vector3(1.6, 5.0, 1.6),
				{"glyph_stone": Color(0.3, 0.26, 0.38)})
	siege = Siege.new()
	add_child(siege)
	siege.global_position = c
	siege.reach = 46.0
	siege.waves = [["duskhound", "duskhound", "duskhound"], ["duskhound", "duskhound", "hornet", "trooper"],
		["duskhound", "duskhound", "duskhound", "duskhound", "*duskhound"]]
	siege.gates = [at(NEST.x - 17, NEST.y + 9), at(NEST.x + 16, NEST.y + 10), at(NEST.x + 2, NEST.y - 17)]
	siege.won.connect(_hatch)
	siege.lost.connect(func(): Game.say("Pip", "They're scratching at the cocoon! Come back!"))
	siege.wave.connect(func(n: int):
		if n > 0:
			Game.notify.emit("The cocoon is stirring: %d of 3" % (n + 1), Color(0.8, 0.7, 1.0)))

func _peak() -> void:
	var c := at(PEAK.x, PEAK.y)
	prop("ruins/obelisk", c + Vector3(2.6, 0, 1.0), 20.0, 1.1, Vector3(1.8, 6.0, 1.8), {"glyph_stone": Color(0.7, 0.68, 0.85)})
	var stone := Build.sphere(self, 1.1, Build.glow(Color(0.85, 0.88, 1.0), 2.2), c + Vector3(-1.6, 1.7, -1.4))
	stone.name = "Moonstone"
	Build.cyl(self, 0.8, 0.9, Structures.m_stone_dark(), c + Vector3(-1.6, 0.4, -1.4), Vector3.ZERO, 0.6, 8)
	Build.light(self, c + Vector3(-1.6, 3.0, -1.4), Color(0.8, 0.85, 1.0), 3.0, 18.0)
	marker("moonstone", c + Vector3(-1.6, 3.4, -1.4))
	Interactable.create(self, c + Vector3(-1.6, 1.4, -1.4), "Touch the Moonstone", _touch, 3.2, func(): return Game.at_stage("hollow", 3))
	treasure(c + Vector3(3.4, 0, -3.0), "credits", 140, "fr_hollow_peak")
	# The quick way down
	var e := at(40, -50)
	GrindRail.make(self, [c + Vector3(0, 1.1, 0) + (e - c).normalized() * Vector3(1, 0, 1) * 6.6, (c + e) * 0.5 + Vector3.UP * 3.0,
		at(38, -42, 5.0), at(26, -22, 1.6)], {"free": true, "speed": 17.0, "color": Color(0.75, 0.65, 1.0), "bar": Color(0.5, 0.46, 0.6),
		"posts": false})

func _bring_moth() -> void:
	if moth:
		return
	var c := at(NEST.x, NEST.y)
	var top := at(PEAK.x, PEAK.y)
	# It comes alongside the peak rather than head on, and lays a wing across the edge
	var off := ((c - top) * Vector3(1, 0, 1)).normalized()
	var along := off.cross(Vector3.UP)
	if along.dot(at(84, -48) - top) < 0.0:
		along = -along
	var land := top + off * 7.6
	land.y = PEAK_H - 2.5
	var pts := [Vector3(c.x, c.y - 1.7, c.z), c + Vector3(0, 9.0, 0), at(-24, 0, 0) * Vector3(1, 0, 1) + Vector3.UP * 26.0,
		at(-10, 60, 0) * Vector3(1, 0, 1) + Vector3.UP * 34.0, at(60, 60, 0) * Vector3(1, 0, 1) + Vector3.UP * 38.0,
		at(96, -4, 0) * Vector3(1, 0, 1) + Vector3.UP * 38.0, land + along * 26.0 + Vector3.UP * 6.0, land + along * 9.0 + Vector3.UP * 0.6,
		land]
	moth = Mover.make(self, pts, Vector3.ZERO, {"speed": 13.0, "wait": 6.0, "turns": true, "stops": [0, pts.size() - 1]})
	var m := Models.place(moth, "outlands/great_moth", Vector3.ZERO, 0.0, 1.0,
		{"cloth_red": Color(0.36, 0.26, 0.5), "canvas_sail": Color(0.86, 0.82, 0.92), "glow_rune": Color(0.55, 0.85, 1.0),
		"glow_rune:energy": 2.2})
	_wings = [m.find_child("wing_l", true, false), m.find_child("wing_r", true, false)]
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(3.4, 0.5, 5.4)
	cs.shape = s
	cs.position = Vector3(0, 2.75, -0.6)
	moth.add_child(cs)
	Build.light(moth, Vector3(0, 4.0, 0), Color(0.7, 0.85, 1.0), 2.6, 16.0)
	# A step up on to its back
	Timber.walk(self, [c + Vector3(7.5, 0.05, 0), c + Vector3(3.6, 1.15, 0), c + Vector3(2.5, 1.2, 0)], 2.4, {"rope": false})
	marker("great_moth", pts[0] + Vector3.UP * 5.0)

func _people() -> void:
	prop("props/prop_tent", at(-84, 8), turn(130.0), 1.1, Vector3(2.8, 1.6, 3.4))
	prop("props/prop_campfire", at(-78, 7))
	Build.light(self, at(-78, 7, 1.2), Color(1.0, 0.6, 0.28), 2.6, 14.0)
	prop("dress/pots", at(-82, -4), 30.0, 1.0)
	prop("dress/flag_line", at(-86, 2), turn(0.0), 1.0)
	var wick := person("wick", "Wick", "Lamplighter", at(-73, 5), turn(190.0),
		w._style(Color(0.24, 0.2, 0.38), Color(0.9, 0.7, 0.35), Color(0.22, 0.2, 0.3), {"scale": 1.05}), _talk_wick)
	wick.marker_check = func():
		if Game.quest_stage("hollow") <= 0 and not Game.is_quest_done("hollow"): return "!"
		return "?" if Game.at_stage("hollow", 4) or Game.at_stage("lamp_flies",
			1) else ("!" if Game.is_quest_done("hollow") and not Game.quests.has("lamp_flies") else "")
	var spots := [Vector2(-34, 44), Vector2(-54, -36), Vector2(0, 60), Vector2(34, -56), Vector2(68, 56), Vector2(-20, 14), Vector2(44, 24)]
	for i in spots.size():
		var l := Pickup.place(self, at(spots[i].x, spots[i].y, 1.4), "lamp_fly", 1, "fr_fly_%d" % i)
		if l:
			l.add_to_group("lamp_fly")
			l.collected.connect(func(_q):
				if not Game.quests.has("lamp_flies"):
					Game.start_quest("lamp_flies")
				Game.add_quest_counter("lamp_flies"))
	marker("lamp_fly", at(spots[0].x, spots[0].y, 1.5))

func _foes() -> void:
	for q in [["duskhound", -36, 40], ["duskhound", -32, 32], ["duskhound", -44, -36], ["duskhound", -38, -26], ["duskhound", 8, -42],
			["duskhound", 18, -54], ["trooper", 20, 70], ["trooper", 34, 78], ["duskhound", 48, 62], ["duskhound", 70, 30],
			["bruiser", 80, 22], ["hornet", 62, 14]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-20, 48, "health"], [6, -52, "health"], [56, 68, "thorns"], [66, 8, "health"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-88, 1), 12.0, _arrive)
	when_near(siege.global_position, 15.0, func():
		if Game.at_stage("hollow", 2) and not siege.running:
			siege.start())
	for i in lamps.size():
		if Game.flags.has("moth_lamp_%d" % i) or Game.quest_stage("hollow") >= 2 or Game.is_quest_done("hollow"):
			_show(i)
	if Game.quest_stage("hollow") >= 3 or Game.is_quest_done("hollow"):
		(_cocoon.find_child("silk", true, false) as Node3D).visible = false
		_bring_moth()

func _arrive() -> void:
	if not Game.flags.has("hollow_in"):
		Game.flags["hollow_in"] = true
		Game.start_quest("hollow")
		Game.say("Pip", "I can see in the dark, Jax. I can see EVERYTHING in the dark. I would like not to.")
	if w.checkpoint.distance_to(at(-82, 2)) > 60.0:
		w._set_checkpoint(at(-82, 2, 0.5), deg_to_rad(turn(180.0)))

func _show(i: int) -> void:
	lamps[i][2] = true
	(lamps[i][0] as MeshInstance3D).material_override = Build.glow(Color(1.0, 0.8, 0.45), 4.5)
	(lamps[i][1] as OmniLight3D).light_energy = 5.0

func _light(i: int) -> void:
	if lamps[i][2]:
		return
	Game.flags["moth_lamp_%d" % i] = true
	_show(i)
	var at_: Vector3 = (lamps[i][0] as Node3D).global_position
	Sfx.play_at("crystal", at_, 2.0, 0.9 + i * 0.08)
	FX.flash(at_, Color(1.0, 0.82, 0.5), 4.0, 0.5)
	FX.ring(at_ - Vector3.UP * 3.4, Color(1.0, 0.82, 0.5), 9.0, 0.8)
	if not Game.quests.has("hollow"):
		Game.start_quest("hollow")
	if Game.at_stage("hollow", 1):
		Game.add_quest_counter("hollow")
		if Game.at_stage("hollow", 2):
			Game.say("Pip", "That's all six! And the thing in the middle is... moving. Hounds, Jax! They don't like the light one bit!")

func _hatch() -> void:
	if not Game.at_stage("hollow", 2):
		return
	var c := at(NEST.x, NEST.y)
	(_cocoon.find_child("silk", true, false) as Node3D).visible = false
	FX.flash(c + Vector3.UP * 4.0, Color(0.85, 0.8, 1.0), 9.0, 0.8)
	FX.debris(c + Vector3.UP * 4.0, Color(0.95, 0.93, 0.88), 26, 8.0, 0.3)
	Sfx.sting("victory")
	Game.advance_quest("hollow")
	_bring_moth()
	Game.say("Pip", "It's a MOTH. It's a really, really big moth. It's so FLUFFY. Can we ride it? It says we can ride it.")

func _touch() -> void:
	Sfx.sting("item")
	FX.flash(w.markers["moonstone"].global_position, Color(0.85, 0.9, 1.0), 8.0, 0.8)
	Game.advance_quest("hollow")
	Game.say("Pip", "You can see the whole Hollow from here. All six lamps. It looks like somebody dropped a constellation.")

func _talk_wick() -> void:
	if not Game.quests.has("hollow"):
		Game.start_quest("hollow")
	if Game.at_stage("lamp_flies", 1):
		say([["Wick", ["All seven of my little ones. They fly off when the lamps go out, you see. They think it's bedtime.",
			"Listen. They're humming. They only hum when they're happy. Or when there's jam."]]], func(): Game.advance_quest("lamp_flies"))
	elif Game.at_stage("hollow", 0):
		say([["Wick", ["Who's there? Say something. Louder. Good, you're not a hound. Hounds don't answer.",
			"There are six lamps in the Hollow. My mother lit them, and hers did. I got too old, and one night the dark came all the way up to the tent."]],
			["Jax", "How do you light them?"],
			["Wick", ["Hit them. They're old, they like to be knocked. The Hollow gets lighter with every one.", "And there's something asleep in the middle that hasn't seen a light in forty years. I'd like to see it wake up. Just once."]]], func():
				Game.advance_quest("hollow")
				for l in lamps:
					if l[2] and Game.at_stage("hollow", 1):
						Game.add_quest_counter("hollow"))
	elif Game.at_stage("hollow", 1):
		say([["Wick", "Follow the path, lamp to lamp. If you hear running and it isn't you, it's hounds."]])
	elif Game.at_stage("hollow", 2):
		say([["Wick", "The middle! Go to the middle! The hounds want it before it wakes!"]])
	elif Game.at_stage("hollow", 3):
		say([["Wick", "I saw it go over! I SAW it! Climb on its back, courier. It'll take you up to the Moonstone. It took my grandmother."]])
	elif Game.at_stage("hollow", 4):
		say([["Wick", ["You flew. You actually flew on it. What was it like? No. Don't tell me. I'm going to go and find out.",
			"Seventy-one years old, and I'm going for a ride on a moth. Thank you."]]], func(): Game.advance_quest("hollow"))
	elif not Game.quests.has("lamp_flies"):
		say([["Wick",
			"One more thing, if you've the time. My lamp flies wandered off when it went dark. Seven of them. They look like sparks with opinions."]],
			func(): Game.start_quest("lamp_flies"))
	else:
		say([["Wick", "I've been up eleven times. It knows my name. It might just be a moth noise. I've decided it's my name."]])

func point_markers() -> void:
	var best := INF
	for i in lamps.size():
		var d: float = at(LAMPS[i].x, LAMPS[i].y).distance_to(w.player.global_position)
		if not lamps[i][2] and d < best:
			best = d
			w.markers["moth_lamp"].global_position = at(LAMPS[i].x, LAMPS[i].y, 5.4)
	if Game.at_stage("hollow", 3) and moth:
		w.markers["moonstone"].global_position = at(PEAK.x, PEAK.y, 3.4) if w.player.global_position.y > 15.0 else moth.points[0] + Vector3.UP * 5.0
	_nearest("lamp_fly", 0.5)

func places() -> Array:
	return [["Wick's camp", p.world_at(-76, 3)], ["The Nest", p.world_at(20, 4)], ["The Moonstone", p.world_at(64, -76)],
		["Deep path", p.world_at(76, 30)], ["Way back", p.world_at(-112, 1)]]
