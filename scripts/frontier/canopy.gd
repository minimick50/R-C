extends Frontier
## Verdance, east: the Canopy. A lagoon with five giant trees standing in it and a village up among their boughs, joined by rope
## bridges. The Krell are sawing down the giants on the shore.

const PLAN := {
	"title": "The Canopy", "out": Vector2(1, 0), "res": 180, "row": 50, "gate": 18.0, "gate_h": [3.4, 2.6], "from": Vector2(50, 16),
	"base": 4.2, "rough": 7.0, "grain": 0.014,
	"zones": [
		[Vector2(-72, -14), 10.0, 1.6, 12.0], [Vector2(-22, -76), 13.0, 5.0, 12.0], [Vector2(74, -44), 13.0, 5.5, 12.0], [Vector2(-24, 78), 13.0, 5.0, 12.0], [Vector2(78, 34), 9.0, 2.2, 10.0],
	],
	"roads": [
		[Vector2(-86, -14), Vector2(-72, -14), Vector2(-62, -12)],
		[Vector2(-72, -14), Vector2(-60, -44), Vector2(-44, -64), Vector2(-24, -74), Vector2(10, -74), Vector2(44, -64), Vector2(70, -46)],
		[Vector2(74, -40), Vector2(82, -14), Vector2(82, 14), Vector2(78, 32), Vector2(58, 58), Vector2(20, 72), Vector2(-22, 76)],
	],
}
## The giants in the lagoon: [place, how high their deck is, which way it is turned]
const TREES := [[Vector2(-38, -8), 8.6, 0.4], [Vector2(-6, -28), 10.8, 1.3], [Vector2(30, -14), 13.0, 2.2], [Vector2(24, 25), 15.0, 3.1], [Vector2(-14, 23), 17.0, 4.0]]
## The ones on the shore, and which way their saw rig comes at them
const SHORE := [[Vector2(-22, -86), 0.0], [Vector2(86, -48), -90.0], [Vector2(-24, 90), 180.0]]
const CROWN := 24.5

var rigs: Array[Wreckable] = []
var jack: Enemy
var bell: Node3D
var crown_stair := 0.0

static func shape(a: float, b: float, h: float) -> float:
	var d := Vector2((a - 4.0) / 60.0, b / 50.0).length() + sin(a * 0.11) * 0.05 + sin(b * 0.13 + 1.0) * 0.05
	h = lerpf(h, -5.0, 1.0 - smoothstep(0.84, 1.06, d))
	for t in TREES:
		h = lerpf(h, 0.5, 1.0 - smoothstep(6.0, 11.5, Vector2(a, b).distance_to(t[0])))
	return h

## The river comes in beside the road and opens into the lagoon.
static func carve(x: float, z: float, a: float, b: float, h: float) -> float:
	if a > -48.0:
		return h
	var mid := lerpf(Terrain.river_z(x), z - b + 6.0, smoothstep(-105.0, -70.0, a))
	return lerpf(h, -4.0, 1.0 - smoothstep(4.0, 9.5, absf(z - mid)))

func tone(a: float, b: float, h: float, c: Color) -> Color:
	if h < -0.6:
		c = c.lerp(Color(0.36, 0.34, 0.22), 0.6)
	return c

func build() -> void:
	water(Terrain.WATER_LEVEL)
	_giants()
	_village()
	_shore()
	_woods()
	_people()
	_foes()

# ------------------------------------------------------------------ the trees
func _giant(pos: Vector3, yaw: float, s := 1.0) -> void:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = pos
	Models.place(b, "outlands/great_tree", Vector3.ZERO, yaw, s)
	Build.collider_cyl(b, 3.5 * s, 34.0 * s, Vector3(0, 17.0 * s, 0))
	Build.collider_cyl(b, 5.4 * s, 2.4 * s, Vector3(0, 1.0 * s, 0))
	# Crowns on the ends of the boughs
	var spots := []
	var tints := []
	for k in 5:
		var a := k * TAU / 5.0 + 0.3 - deg_to_rad(yaw)
		var q := (7.0 + (k % 3) * 1.1) * s
		var top := pos + Vector3(cos(a) * q * 0.95, (29.5 + (k % 2) * 2.6) * s - 2.2, sin(a) * q * 0.95)
		spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s * _rng.randf_range(1.05, 1.3)), top))
		tints.append(Color(0.92, 1.05, 0.85) * _rng.randf_range(0.85, 1.05))
	spots.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s * 1.5), pos + Vector3.UP * (31.0 * s - 1.5)))
	tints.append(Color(0.95, 1.08, 0.85))
	Foliage.scatter(self, Foliage.crown("canopy", 7.5), spots, Foliage.make_material(0.0, 0.1), tints)

func _tree(i: int) -> Vector3:
	return at(TREES[i][0].x, TREES[i][0].y)

func _deck_of(i: int) -> Vector3:
	var t := _tree(i)
	return Vector3(t.x, TREES[i][1], t.z)

func _giants() -> void:
	for i in TREES.size():
		_giant(_tree(i), TREES[i][2] * 57.0)
	for s in SHORE:
		_giant(at(s[0].x, s[0].y), s[1] * 1.7 + 20.0, 0.92)

## The nearest direction to `a` with nothing else within `room` of it.
static func _free_side(taken: Array, a: float, room: float) -> float:
	for k in 32:
		var q := a + (k + 1) / 2 * 0.1 * (1.0 if k % 2 == 0 else -1.0)
		if not taken.any(func(g): return absf(wrapf(q - g, -PI, PI)) < room):
			return q
	return a

# ------------------------------------------------------------------ the village
func _village() -> void:
	var n := TREES.size()
	var gaps := []
	for i in n:
		gaps.append([])
	# A ring of hanging bridges from tree to tree
	for i in n:
		var j := (i + 1) % n
		var a := _deck_of(i)
		var b := _deck_of(j)
		var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		gaps[i].append(atan2(d.z, d.x))
		gaps[j].append(atan2(-d.z, -d.x))
		if i == n - 1:
			continue
		Timber.bridge(self, a + d * 8.4, b - d * 8.4, 2.1)
	# The last side of the ring is a long drop, so there is a vine down instead of a bridge
	gaps[4].append(gaps[4][0] + 1.2)
	var root := _tree(0)
	var stair := deg_to_rad(turn(180.0))
	var a0 := PI * 0.5 - stair
	Timber.spiral(self, Vector3(root.x, 0, root.z), 9.7, 0.4, TREES[0][1], a0, 0.62, 2.4)
	gaps[0].append(a0 + 0.62 * TAU)
	var huts := [[0, 2.4], [1, 0.4], [1, 3.4], [2, 5.2], [3, 0.2], [3, 1.9], [4, 5.4]]
	for h in huts:
		var c := _deck_of(h[0])
		var a: float = h[1] + TREES[h[0]][2]
		a = _free_side(gaps[h[0]], a, 0.86)
		gaps[h[0]].append(a)
		var spot := c + Vector3(cos(a), 0, sin(a)) * 13.0
		Timber.deck(self, spot, 0.0, 4.9, [a + PI])
		prop("outlands/tree_hut", spot + Vector3(cos(a), 0, sin(a)) * 0.6, rad_to_deg(atan2(-cos(a), -sin(a))), 0.98, Vector3(4.2, 5.0, 4.2))
		# What holds it up
		for k in [-0.35, 0.35]:
			var foot: Vector3 = c + Vector3(cos(a + k * 0.4), 0, sin(a + k * 0.4)) * 3.2 - Vector3.UP * 5.5
			var head: Vector3 = spot + Vector3(-sin(a), 0, cos(a)) * k * 6.0 - Vector3.UP * 0.2
			Timber._batch(self, Timber._stick, [Timber._between(foot, head, 0.34)], Build.mat(Color(0.36, 0.26, 0.17), 0.9), 200.0)
	for i in n:
		Timber.deck(self, _deck_of(i), 3.3, 8.5, gaps[i])
		_lanterns(_deck_of(i), 8.2, 5)
	# From the top deck a second stair winds up to the Crown, where the bell hangs
	var top := _deck_of(4)
	var b0: float = _free_side(gaps[4], gaps[4][0] + 2.6, 0.5)
	crown_stair = b0
	Timber.spiral(self, Vector3(top.x, 0, top.z), 5.4, top.y, CROWN, b0, 0.7, 1.9)
	Timber.deck(self, Vector3(top.x, CROWN, top.z), 2.9, 4.6, [b0 + 0.7 * TAU, b0 + 0.7 * TAU + 0.35, b0 + 0.7 * TAU - 0.35, b0 + 2.2])
	var side := Vector3(cos(b0 + 3.6), 0, sin(b0 + 3.6))
	var hang := Vector3(top.x, CROWN, top.z) + side * 3.9
	bell = prop("outlands/bell", hang, rad_to_deg(atan2(side.x, side.z)))
	marker("storm_bell", hang + Vector3.UP * 2.2)
	Knock.make(self, hang + Vector3.UP * 1.9, 1.1, _ring_bell, {"only": "wrench", "once": false, "hint": "It is a bell, Jax. Bells like a wrench."})
	# Vines: jump on and slide
	var vine := {"free": true, "speed": 15.0, "color": Color(0.55, 1.0, 0.45), "bar": Color(0.3, 0.42, 0.16), "posts": false}
	var e := Vector3(cos(b0 + 2.2), 0, sin(b0 + 2.2))
	var from := Vector3(top.x, CROWN + 1.1, top.z) + e * 5.2
	GrindRail.make(self, [from, from + e * 9.0 - Vector3.UP * 2.0, at(-34, 48, 9.0), at(-58, 30, 6.0), at(-66, 6, 3.4), at(-68, -8, 1.5)], vine)
	var t2 := _deck_of(2)
	var f := (at(70, -10) - t2) * Vector3(1, 0, 1)
	f = f.normalized()
	gaps[2].append(atan2(f.z, f.x))
	GrindRail.make(self, [t2 + f * 9.0 + Vector3.UP * 1.1, t2 + f * 20.0 - Vector3.UP * 1.5, at(66, -10, 5.0), at(80, 4, 1.4)], vine)
	# The jetty and the root stair
	Timber.walk(self, [at(-64, -12.5, 0.0) + Vector3.UP * 0.1, Vector3(root.x, 0.5, root.z) + Vector3(cos(a0), 0, sin(a0)) * 10.5], 3.0, {"posts": true})
	# Mushrooms that throw you up into the trees from the far shore
	var shrooms := [[at(66, -24), 0.4, 17.5], [at(56, -22), 5.4, 18.0], [at(47, -16), 10.4, 17.0]]
	for q in shrooms:
		_shroom(q[0], q[1], q[2])

func _shroom(pos: Vector3, high: float, power: float) -> void:
	var ground := Terrain.height_at(pos.x, pos.z)
	var y := maxf(ground, 0.0) + high
	if y - ground > 1.0:
		Build.cyl(self, 0.75, y - ground + 1.0, Build.mat(Color(0.86, 0.8, 0.66), 0.8, 0.0, 0.0, "bark_pale"), Vector3(pos.x, (y + ground) * 0.5 - 0.6, pos.z), Vector3.ZERO, 0.5, 14)
	var cap := Models.place(self, "outlands/shroom", Vector3(pos.x, y, pos.z), _rng.randf() * 360.0)
	var b := StaticBody3D.new()
	add_child(b)
	Build.collider_cyl(b, 1.9, 0.6, Vector3(pos.x, y + 0.55, pos.z))
	Bouncer.make(self, Vector3(pos.x, y + 0.9, pos.z), 2.1, power).shape = cap

func _lanterns(c: Vector3, r: float, n: int) -> void:
	for k in n:
		var a := k * TAU / n + 0.5
		var q := c + Vector3(cos(a) * r, 1.5, sin(a) * r)
		var l := Build.sphere(self, 0.17, Build.glow([Color(1.0, 0.75, 0.35), Color(0.55, 1.0, 0.6), Color(1.0, 0.55, 0.4)][k % 3], 2.4), q, Vector3(1, 1.25, 1), 12)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.visibility_range_end = 120.0
	Build.light(self, c + Vector3.UP * 3.0, Color(1.0, 0.75, 0.42), 1.6, 13.0)

# ------------------------------------------------------------------ the shore
func _shore() -> void:
	for i in SHORE.size():
		var s: Array = SHORE[i]
		var tree := at(s[0].x, s[0].y)
		var d := (at(PLAN["zones"][i + 1][0].x, PLAN["zones"][i + 1][0].y) - tree) * Vector3(1, 0, 1)
		var pos := tree + d.normalized() * 9.4
		pos.y = Terrain.height_at(pos.x, pos.z)
		var r := Wreckable.make(self, "outlands/saw_rig", pos, look(pos, tree), "SAW RIG", 220.0, Vector3(3.8, 3.4, 5.0), {"spin": [["blade", Vector3.RIGHT, 2.2]], "fore": -0.6})
		r.wrecked.connect(_on_rig)
		rigs.append(r)
		# The bite it has taken, and what it has felled already
		Build.box(self, Vector3(0.6, 0.7, 5.0), Build.mat(Color(0.86, 0.68, 0.42), 0.8, 0.0, 0.0, "wood"), tree + d.normalized() * 3.3 + Vector3.UP * 2.1, Vector3(0, look(pos, tree) + 90.0, 0))
		var across := d.normalized().rotated(Vector3.UP, PI * 0.5)
		for k in [-1.0, 1.0]:
			var q: Vector3 = pos + across * 8.5 * k - d.normalized() * 2.0
			prop("dress/log_pile", Vector3(q.x, Terrain.height_at(q.x, q.z), q.z), look(pos, tree) + 90.0, 1.3, Vector3(3.2, 1.3, 2.2))
		for k in 5:
			var a := _rng.randf() * TAU
			var q := tree + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(10.0, 20.0)
			prop("dress/stump", Vector3(q.x, Terrain.height_at(q.x, q.z) - 0.1, q.z), _rng.randf() * 360.0, _rng.randf_range(1.0, 1.9))
		prop("krell/yard_wall", pos - d.normalized() * -9.0 + Vector3(0, Terrain.height_at(pos.x + d.normalized().x * 9.0, pos.z + d.normalized().z * 9.0) - pos.y, 0), look(pos, tree), 0.8, Vector3(4.8, 3.2, 1.0))
		prop("dress/generator", pos + across * 5.5, 40.0, 1.0, Vector3(1.8, 1.1, 1.0))
	marker("saw_rig", rigs[0].global_position + Vector3.UP * 3.0)
	# Boats for people who live over water
	for q in [[-54, -2, 20.0], [-50, -21, 80.0], [70, 24, 200.0], [66, 30, 160.0]]:
		var s := at(q[0], q[1])
		prop("dress/rowboat", Vector3(s.x, maxf(s.y, Terrain.WATER_LEVEL) - 0.05, s.z), q[2])
	prop("dress/fish_traps", at(-66, -20), 30.0)
	prop("dress/shrine", at(80, 40), turn(180.0), 1.2)
	treasure(at(84, 37), "credits", 60, "fr_canopy_shrine")
	datapad("pad_fr_canopy", Vector3(_deck_of(3).x, _deck_of(3).y, _deck_of(3).z) + Vector3(5.6, 0, 3.0))

func _woods() -> void:
	plant("canopy", 70, 0.85, 1.35, {"solid": [0.8, 14.0], "clear": 7.0, "zone": 6.0})
	plant("palm", 60, 0.8, 1.3, {"solid": [0.35, 8.0], "clear": 4.5, "zone": 3.0})
	plant("fern", 260, 0.8, 1.5, {"clear": 2.6})
	plant("bush", 130, 0.8, 1.4, {"clear": 3.0, "zone": 1.0})
	plant("rock", 40, 0.7, 2.2, {"clear": 3.0, "zone": 2.0})
	plant("mushroom", 90, 0.9, 2.2, {"clear": 2.0, "glow": 0.6, "sway": 0.02})

# ------------------------------------------------------------------ who lives here, and who does not belong
func _people() -> void:
	var bark := Color(0.45, 0.62, 0.36)
	var burr := person("burr", "Burr", "Ferryman without a ferry", at(-72, -10), turn(150.0), w._style(bark, Color(0.2, 0.16, 0.1), "short", Color(0.5, 0.42, 0.24), Color(0.3, 0.26, 0.16), Color(0.3, 0.26, 0.2), {"kin": "frill", "hat": "ranger"}), _talk_burr)
	burr.marker_check = func(): return "!" if Game.at_stage("canopy", 0) or not Game.quests.has("canopy") else ""
	var d4 := _deck_of(4)
	var nettle := person("nettle", "Elder Nettle", "Keeper of the Crown", d4 + Vector3(-5.6, 0, 2.6), 60.0, w._style(Color(0.38, 0.56, 0.42), Color(0.85, 0.85, 0.8), "long", Color(0.62, 0.3, 0.2), Color(0.8, 0.62, 0.3), Color(0.35, 0.28, 0.2), {"kin": "frill", "scale": 0.94}), _talk_nettle)
	nettle.marker_check = func(): return "!" if Game.at_stage("canopy", 2) else ("?" if Game.at_stage("canopy", 5) else "")
	var d1 := _deck_of(1)
	var tansy := person("tansy", "Tansy", "Counts things", d1 + Vector3(4.6, 0, 3.8), 200.0, w._style(Color(0.55, 0.7, 0.4), Color(0.9, 0.5, 0.2), "bun", Color(0.95, 0.75, 0.3), Color(0.4, 0.55, 0.35), Color(0.4, 0.3, 0.22), {"kin": "frill", "scale": 0.74}), _talk_tansy)
	tansy.marker_check = func(): return "!" if not Game.quests.has("old_letters") else ("?" if Game.at_stage("old_letters", 1) else "")
	var folk := [["Sedge", 2, "Mind the third plank. And the fourth. Actually, mind all of them."], ["Rowan", 3, "We used to be able to hear Mossgate's music from here. Then we heard saws."], ["Moth", 0, "You came UP the stairs? With LETTERS? I need to sit down."]]
	for f in folk:
		var c := _deck_of(f[1])
		var a := _rng.randf() * TAU
		var line: String = f[2]
		var who: String = f[0]
		person(who.to_lower(), who, "", c + Vector3(cos(a), 0, sin(a)) * 5.8, _rng.randf() * 360.0, w._style(Color(0.42, 0.6, 0.38).lerp(Color(0.6, 0.55, 0.35), _rng.randf()), Color(0.3, 0.2, 0.12), ["short", "long", "bun"][_rng.randi() % 3], Color.from_hsv(_rng.randf(), 0.45, 0.65), Color(0.35, 0.3, 0.2), Color(0.32, 0.26, 0.2), {"kin": "frill"}), func(): say([[who, line]]))
	# Lost letters: some on the decks, some where it takes a jump, one at the very top
	var spots := [_deck_of(1) + Vector3(-6.4, 0.2, -4.0), _deck_of(2) + Vector3(5.6, 0.2, 5.0), _deck_of(3) + Vector3(-5.8, 0.2, -4.6), _deck_of(0) + Vector3(-5.0, 0.2, 5.4), at(47, -16, 0) * Vector3(1, 0, 1) + Vector3.UP * 14.5, (_deck_of(2) + _deck_of(3)) * 0.5 + Vector3.UP * 0.2, Vector3(_deck_of(4).x, CROWN + 0.2, _deck_of(4).z) + Vector3(-3.4, 0, -2.0), at(80, 6, 0.4)]
	for i in spots.size():
		var l := Pickup.place(self, spots[i] + Vector3.UP * 0.8, "letter", 1, "fr_letter_%d" % i)
		if l:
			l.add_to_group("old_letter")
			l.collected.connect(func(_p): _on_letter())
	marker("old_letter", spots[0])

func _foes() -> void:
	var near := [["scrapper", 7, 3], ["scrapper", -7, 4], ["hornet", 0, 9]]
	for i in SHORE.size():
		if rigs[i].broken:
			continue
		var c: Vector2 = PLAN["zones"][i + 1][0]
		for k in near:
			foe(k[0], at(c.x + k[1], c.y + k[2]))
	foe("bruiser", at(74, -34))
	for q in [["scrapper", -44, -58], ["hornet", 14, -78], ["scrapper", 40, -70], ["scrapper", 86, 4], ["hornet", 72, 44], ["scrapper", 40, 68], ["scrapper", 4, 80], ["hornet", -52, 66]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-78, -20, "health"], [-30, -70, "bolts"], [66, -52, "health"], [84, 20, "bolts"], [-16, 70, "health"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-84, -14), 12.0, _arrive)
	for i in rigs.size():
		if Game.flags.has("saw_%d" % i):
			rigs[i].gone()
	if Game.at_stage("canopy", 4):
		_send_jack.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("canopy_in"):
		Game.flags["canopy_in"] = true
		w._set_checkpoint(at(-80, -14, 0.5), deg_to_rad(turn(180.0)))
		Game.start_quest("canopy")
		Game.say("Pip", "Jax. Look up. No, further up. People LIVE up there.")
	elif w.checkpoint.distance_to(at(-80, -14)) > 60.0:
		w._set_checkpoint(at(-80, -14, 0.5), deg_to_rad(turn(180.0)))

func _talk_burr() -> void:
	if not Game.quests.has("canopy"):
		Game.start_quest("canopy")
	if Game.at_stage("canopy", 0):
		say([["Burr", ["A courier! An actual courier! You're eleven years late, but I won't make a thing of it.", "See the giants? Five in the water, three on the shore. The Krell are sawing the three on the shore."]],
			["Jax", "How long have they got?"],
			["Burr", ["The trees or the Krell? Wreck those saw rigs and it's a better day for one of them.", "Then take the Root Stair up and see Elder Nettle. Mind your head. And your feet."]]], func():
				Game.advance_quest("canopy")
				_count_rigs())
	elif Game.at_stage("canopy", 1):
		say([["Burr", "Follow the shore either way round. You'll hear the saws before you see them."]])
	elif Game.is_quest_done("canopy"):
		say([["Burr", "Post! Twice in one week! I've had to buy a letterbox. I don't own a door."]])
	else:
		say([["Burr", "Stairs are just past me. They go round and round. Don't look down, look round."]])

## Rigs that were smashed before anyone asked still count.
func _count_rigs() -> void:
	for i in rigs.size():
		if rigs[i].broken and Game.at_stage("canopy", 1):
			Game.add_quest_counter("canopy")

func _on_rig(r: Wreckable) -> void:
	Game.flags["saw_%d" % rigs.find(r)] = true
	Game.add_xp(40)
	if Game.at_stage("canopy", 1):
		Game.add_quest_counter("canopy")
		if Game.at_stage("canopy", 2):
			Game.say("Pip", "That's all three. Listen. No saws. Just birds, and one very loud frog.")
	else:
		Game.say("Pip", "Somebody up there just cheered.")

func _talk_nettle() -> void:
	if Game.at_stage("canopy", 2):
		say([["Elder Nettle", ["So the noise has stopped. I am Nettle. I have kept this tree for sixty years, and it has kept me.", "There is a bell in the Crown, above us. We ring it for storms, so that everybody comes in off the bridges."]],
			["Jax", "Is there a storm?"],
			["Elder Nettle", ["The Krell foreman is coming to see about his saws. He is rather large. I would call that weather.", "Ring it. Hard. I cannot lift the hammer any more, but you seem to have brought your own."]]], func(): Game.advance_quest("canopy"))
	elif Game.at_stage("canopy", 3):
		say([["Elder Nettle", "Up the little stair, to the very top. Everyone will come in when they hear it."]])
	elif Game.at_stage("canopy", 4):
		say([["Elder Nettle", "He is on the landing by the jetty. Do be careful. He has no manners at all."]])
	elif Game.at_stage("canopy", 5):
		say([["Elder Nettle", ["We saw it from here. The children have already started acting it out. You are being played by a spoon.", "This tree will stand for another thousand years. Come and see it whenever you like, courier. And bring the post."]]], func(): Game.advance_quest("canopy"))
	elif Game.is_quest_done("canopy"):
		say([["Elder Nettle", "Eleven years of letters, and nine of them are bills. How I have missed the world."]])
	else:
		say([["Elder Nettle", "You climbed all this way? Burr is down at the landing. He knows what we need better than I do."]])

func _talk_tansy() -> void:
	if not Game.quests.has("old_letters"):
		say([["Tansy", ["The last courier's bag burst. BANG. Letters everywhere. That was before I was born, so I've only counted the ones I can see.", "There's eight. Some are in silly places. I'm not allowed in silly places."]],
			["Jax", "I'm nearly always in silly places."]], func(): Game.start_quest("old_letters"))
	elif Game.at_stage("old_letters", 1):
		say([["Tansy", ["One two three four five six seven EIGHT. This one's for my gran! This one's for me! It says I'm six!", "I'm ELEVEN. It's a very old letter. Thank you, courier."]]], func(): Game.advance_quest("old_letters"))
	elif Game.at_stage("old_letters", 0):
		say([["Tansy", "One's stuck on a bridge, one's on a mushroom, and one's right at the top of everything. I can see them all from here. It's MADDENING."]])
	else:
		say([["Tansy", "I'm counting birds now. There are too many birds."]])

func _on_letter() -> void:
	if not Game.quests.has("old_letters"):
		Game.start_quest("old_letters")
	if Game.at_stage("old_letters", 0):
		Game.add_quest_counter("old_letters")

func _ring_bell() -> void:
	Sfx.play_at("crystal", bell.global_position, 6.0, 0.45)
	Sfx.play_at("clang", bell.global_position, 2.0, 0.4)
	FX.ring(bell.global_position + Vector3.UP * 1.9, Color(1.0, 0.85, 0.45), 9.0, 0.8)
	var b := bell.find_child("bell", true, false) as Node3D
	if b:
		var t := b.create_tween()
		for k in 7:
			t.tween_property(b, "rotation:x", 0.5 * pow(-0.78, k), 0.32).set_trans(Tween.TRANS_SINE)
		t.tween_property(b, "rotation:x", 0.0, 0.3)
	if Game.at_stage("canopy", 3):
		Game.advance_quest("canopy")
		Game.say("Pip", "Everyone's coming in off the bridges. And something very large is coming down the road.")
		_send_jack()

func _send_jack() -> void:
	if is_instance_valid(jack):
		return
	var pos := at(-74, -16)
	jack = foe("bruiser", pos, true, "TIMBER JACK")
	jack.aggro_range = 30.0
	jack.max_hp *= 1.5
	jack.hp = jack.max_hp
	jack.defeated.connect(func(_e):
		if Game.at_stage("canopy", 4):
			Game.advance_quest("canopy")
			Game.say("Pip", "Timber."))
	foe("scrapper", at(-68, -22))
	foe("scrapper", at(-80, -8))
	FX.explosion(pos + Vector3.UP, 3.0)

func point_markers() -> void:
	for r in rigs:
		if not r.broken:
			w.markers["saw_rig"].global_position = r.global_position + Vector3.UP * 4.0
			break
	if is_instance_valid(jack):
		w.markers["timber_jack"] = jack
	var best := INF
	for l in get_tree().get_nodes_in_group("old_letter"):
		var d: float = l.global_position.distance_to(w.player.global_position)
		if d < best and not l.is_queued_for_deletion():
			best = d
			w.markers["old_letter"].global_position = l.global_position

func places() -> Array:
	return [["The landing", p.world_at(-72, -14)], ["Root Stair", p.world_at(-38, -8)], ["The Crown", p.world_at(-14, 23)], ["North giant", p.world_at(-22, -86)], ["East giant", p.world_at(86, -48)], ["South giant", p.world_at(-24, 90)], ["Way back", p.world_at(-108, -13)]]
