extends Skyland
## Halcyon: the Cloudwharf. Boats that fish the clouds, and a sky whale called Bess that goes round the city once an evening. She
## will not leave tonight: the Krell have her calf on three ropes. Once it is free she can be ridden, all the way round.

const WHARF := Vector2(-19, -78)
const NETS := Vector2(-66, -132)
const LOOKOUT := Vector2(34, -136)
const CALF := Vector3(-14, 39, -122)
## Bess's round, back at the jetty where it began
const ROUND := [Vector3(-52.6, 18.05, -78), Vector3(-49, 22, -58), Vector3(-45, 31, -34), Vector3(-47, 38, -8), Vector3(-50, 39, 32),
	Vector3(-46, 39, 72), Vector3(-26, 40, 112), Vector3(8, 41, 140), Vector3(48, 41, 142), Vector3(88, 40, 114), Vector3(118, 39, 68),
	Vector3(130, 38, 26), Vector3(140, 36, -22), Vector3(134, 34, -78), Vector3(118, 34, -128), Vector3(78, 37, -166),
	Vector3(24, 39, -176), Vector3(-34, 38, -172), Vector3(-82, 34, -160), Vector3(-101, 28, -130), Vector3(-90, 21.5, -104),
	Vector3(-64, 18.4, -97)]

var bess: Mover
var calf: Node3D
var winches: Array = []          # [Wreckable, rope, gone]
var boss: Enemy
var _free := false
var _parts := {}
var _calf_parts := {}
var _t := 0.0
var _rode := 0.0
var _boats: Array = []

func here_now(at_: Vector3) -> bool:
	var q := Vector2(at_.x, at_.z)
	return q.distance_to(WHARF) < 23.0 or q.distance_to(NETS) < 14.0 or q.distance_to(LOOKOUT) < 15.0

func build() -> void:
	title = "The Cloudwharf"
	news = "There is a new bridge off the north side of the Promenade, down to the Cloudwharf."
	_wharf()
	_bess()
	_calf()
	_outer()
	_people()
	_foes()

func _wharf() -> void:
	var c := at(WHARF.x, WHARF.y)
	var gaps := Skyport.bridge_angles("wharf")
	for jp in Skyport.JUMP_PADS:
		if Skyport.mesa_of(jp[0].x, jp[0].y) == "wharf":
			gaps.append(Skyport.exit_angle("wharf", jp[0], jp[1]))
	gaps.append(-PI * 0.5)
	gaps.append(PI * 0.62)
	Skyport.rails(w, "wharf", gaps, 7.0, 1.0)
	# The whale jetty, west, and the boats' jetty, east
	Timber.walk(self, [c + Vector3(-20.5, 0.06, 0), c + Vector3(-31.0, 0.04, 0)], 4.4, {"rope": true})
	Timber.walk(self, [c + Vector3(-31.0, 0.04, -5.0), c + Vector3(-31.0, 0.04, 5.0)], 2.6, {"rope": false})
	marker("whale", c + Vector3(-31.0, 3.0, 0))
	var e := Vector3(sin(PI * 0.62), 0, cos(PI * 0.62))
	Timber.walk(self, [c + e * 20.5 + Vector3.UP * 0.05, c + e * 38.0 + Vector3.UP * 0.05], 3.0)
	for k in 3:
		var s := e.cross(Vector3.UP) * (4.6 if k % 2 else -4.6)
		var b := _boat(c + e * (25.0 + k * 6.0) + s + Vector3.UP * 0.4, rad_to_deg(atan2(e.x, e.z)) + (0.0 if k % 2 else 180.0),
			[Color(0.95, 0.5, 0.4), Color(0.98, 0.85, 0.5), Color(0.5, 0.75, 0.9)][k])
		_boats.append([b, b.position, _rng.randf() * 6.0])
	for k in 3:
		var b := _boat(Vector3([-130, 60, 150][k], [44, 48, 40][k], [-170, -190, -60][k]), _rng.randf() * 360.0,
			[Color(0.9, 0.7, 0.85), Color(0.98, 0.85, 0.5), Color(0.6, 0.85, 0.7)][k])
		_boats.append([b, b.position, _rng.randf() * 6.0])
	# Sheds, nets on poles, barrels of stars
	prop("outlands/tree_hut", c + Vector3(9, 0, 10), 215.0, 1.0, Vector3(4.4, 5.0, 4.4), {"thatch_straw": Color(0.35, 0.5, 0.68)})
	prop("outlands/tree_hut", c + Vector3(13, 0, -3), 270.0, 0.85, Vector3(3.8, 5.0, 3.8), {"thatch_straw": Color(0.75, 0.4, 0.42)})
	prop("dress/fish_traps", c + Vector3(3, 0, -14), 20.0, 1.1, Vector3(2.0, 1.2, 1.4))
	prop("dress/anchor", c + Vector3(-13, 0, 6), 60.0, 1.2, Vector3(2.0, 0.8, 1.2))
	for q in [[-8, 13, 0.0], [-6, 14.4, 40.0], [-9.4, 14.6, 80.0], [15, -9, 10.0]]:
		prop("props/prop_barrel", c + Vector3(q[0], 0, q[1]), q[2], 1.0, Vector3(0.9, 1.2, 0.9))
	for k in 3:
		_net(c + Vector3(-4 + k * 5.5, 0, 15.5 - k * 1.2), 10.0 * k)
	for k in 5:
		var a := k * TAU / 5.0 + 0.7
		prop("props/lamp_lantern", c + Vector3(sin(a) * 18.0, 0, cos(a) * 18.0), 0.0)
	prop("props/prop_stall", c + Vector3(2, 0, 4), 200.0, 1.1, Vector3(3.0, 2.4, 2.0))
	marker("wharf", c + Vector3.UP * 3.0)

func _boat(pos: Vector3, yaw: float, tint: Color) -> Node3D:
	return prop("outlands/cloud_boat", pos, yaw, 1.0, Vector3.ZERO, {"canvas_sail": tint})

## A net hung up to dry, with a few stars still in it.
func _net(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = pos
	n.rotation_degrees.y = yaw
	var wood := Build.mat(Color(0.45, 0.32, 0.2), 0.9)
	var line := Build.mat(Color(0.75, 0.68, 0.5), 0.95)
	for k in [-1.0, 1.0]:
		Build.cyl(n, 0.08, 2.8, wood, Vector3(1.9 * k, 1.4, 0), Vector3.ZERO, 0.06, 7)
	Build.cyl(n, 0.05, 3.9, wood, Vector3(0, 2.7, 0), Vector3(0, 0, 90), 0.05, 7)
	var spots := []
	for i in 9:
		for s in [-1.0, 1.0]:
			var x := -1.8 + i * 0.45
			spots.append(Timber._between(Vector3(x, 2.65, 0), Vector3(clampf(x + s * 1.2, -1.8, 1.8), 0.6, 0.12), 0.022))
	Timber._shapes()
	Timber._batch(n, Timber._stick, spots, line, 60.0)
	for k in 3:
		Build.sphere(n, 0.11, Build.glow(Color(1.0, 0.92, 0.55), 3.0), Vector3(-1.0 + k * 0.9, 1.1 + (k % 2) * 0.7, 0.08), Vector3.ONE, 8)

func _whale(parent: Node3D, tint: Color, s: float) -> Array:
	var m := Models.place(parent, "outlands/sky_whale", Vector3.ZERO, 0.0, s, {"paint_blue": tint, "plaster_cream": Color(0.93, 0.9, 0.84)})
	return [m, {"fin_l": m.find_child("fin_l", true, false), "fin_r": m.find_child("fin_r", true, false), "tail": m.find_child("tail", true, false)}]

func _bess() -> void:
	bess = Mover.make(self, ROUND, Vector3.ZERO, {"speed": 14.0, "wait": 9.0, "round": true, "turns": true, "stops": [0], "running": false})
	bess.rotation.y = 0.05
	_parts = _whale(bess, Color(0.3, 0.42, 0.62), 1.0)[1]
	# Somewhere to stand, and a rail of rope so that nobody has to be brave
	for b in [[Vector3(5.6, 0.8, 13.0), Vector3(0, -0.42, 0.5)], [Vector3(3.6, 0.8, 4.0), Vector3(0, -0.62, -7.4)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		bess.add_child(cs)
	var cloth := Build.mat(Color(0.72, 0.25, 0.28), 0.9, 0.0, 0.0, "cloth")
	Build.box(bess, Vector3(5.4, 0.1, 7.6), cloth, Vector3(0, 0.0, 0.5))
	Build.box(bess, Vector3(5.6, 0.06, 0.35), Build.mat(Color(0.9, 0.7, 0.3), 0.4, 0.7), Vector3(0, 0.03, 4.2))
	Build.box(bess, Vector3(5.6, 0.06, 0.35), Build.mat(Color(0.9, 0.7, 0.3), 0.4, 0.7), Vector3(0, 0.03, -3.2))
	Timber._shapes()
	var ropes := []
	var posts := []
	for s in [-1.0, 1.0]:
		var last := Vector3.ZERO
		for k in 5:
			var q := Vector3(2.75 * s, 0.0, 4.2 - k * 1.85)
			posts.append(Timber._between(q, q + Vector3.UP * 0.9, 0.08))
			if k > 0 and not (s > 0.0 and k in [2, 3]):
				ropes.append(Timber._between(last + Vector3.UP * 0.85, q + Vector3.UP * 0.85, 0.05))
			last = q
	Timber._batch(bess, Timber._stick, posts, Build.mat(Color(0.45, 0.32, 0.2), 0.9))
	Timber._batch(bess, Timber._stick, ropes, Build.mat(Color(0.75, 0.66, 0.48), 0.95))
	for k in 2:
		Build.sphere(bess, 0.22, Build.glow(Color(1.0, 0.8, 0.45), 3.0), Vector3(-2.75 if k else 2.75, 1.1, 4.2), Vector3.ONE, 10)
	Build.light(bess, Vector3(0, 2.0, 3.0), Color(1.0, 0.8, 0.5), 1.6, 12.0)

func _calf() -> void:
	calf = Node3D.new()
	add_child(calf)
	calf.global_position = CALF
	calf.rotation.y = 2.4
	_calf_parts = _whale(calf, Color(0.42, 0.6, 0.78), 0.36)[1]
	var net := Node3D.new()
	net.name = "Net"
	calf.add_child(net)
	var lines := []
	for k in 9:
		var z := -2.8 + k * 0.75
		var r := 1.75 * sqrt(maxf(0.1, 1.0 - pow((z - 0.3) / 4.4, 2.0)))
		var last := Vector3.ZERO
		for j in 11:
			var a := j * TAU / 10.0 + k * 0.3
			var q := Vector3(cos(a) * r, -1.15 + sin(a) * r * 0.85, z + sin(j * 3.0) * 0.16)
			if j > 0:
				lines.append(Timber._between(last, q, 0.05))
			last = q
	Timber._shapes()
	Timber._batch(net, Timber._stick, lines, Build.mat(Color(0.95, 0.72, 0.15), 0.6))
	marker("calf", CALF + Vector3.UP * 3.0)

func _outer() -> void:
	var spots := [[at(NETS.x - 4, NETS.y - 5), 30.0], [at(LOOKOUT.x + 5, LOOKOUT.y - 5), 300.0], [at(WHARF.x + 5, WHARF.y - 15), 0.0]]
	for i in 3:
		var pos: Vector3 = spots[i][0]
		var yaw := rad_to_deg(atan2(CALF.x - pos.x, CALF.z - pos.z)) + 90.0
		var m := Wreckable.make(self, "outlands/net_winch", pos, yaw, "NET WINCH", 170.0, Vector3(3.2, 3.2, 3.6))
		var rope := MeshInstance3D.new()
		Timber._shapes()
		rope.mesh = Timber._stick
		rope.material_override = Build.mat(Color(0.95, 0.72, 0.15), 0.6)
		add_child(rope)
		rope.global_transform = Timber._between(pos + Vector3.UP * 2.0, CALF - Vector3.UP * 0.6, 0.12)
		var idx := i
		m.wrecked.connect(func(_x): _cut(idx))
		winches.append([m, rope, false])
	marker("winch", spots[0][0] + Vector3.UP * 4.0)
	# What else is out there
	prop("krell/tank", at(NETS.x + 6, NETS.y - 6), 0.0, 0.5, Vector3(3.0, 3.8, 3.0))
	prop("props/prop_crate", at(NETS.x - 7, NETS.y + 4), 20.0, 0.9, Vector3(1.3, 1.1, 1.3))
	prop("props/prop_crate", at(NETS.x - 8, NETS.y + 2.4), 60.0, 0.9, Vector3(1.3, 1.1, 1.3))
	prop("dress/antenna", at(LOOKOUT.x - 7, LOOKOUT.y - 7), 0.0, 1.1, Vector3(1.0, 4.0, 1.0))
	prop("dress/telescope", at(LOOKOUT.x - 1, LOOKOUT.y - 11), 180.0, 1.2)
	prop("krell/tower", at(LOOKOUT.x + 8, LOOKOUT.y + 5), 200.0, 0.5, Vector3(3.0, 6.0, 3.0))
	# The net yard: nets up to dry round the edge, a boat on the deck to be mended, traps and barrels
	for t in [[-3.0, 9.8, 12.0], [3.4, 9.4, -16.0]]:
		_net(at(NETS.x + t[0], NETS.y + t[1]), t[2])
	var hull := prop("outlands/cloud_boat", at(NETS.x + 0.6, NETS.y - 9.6, 0.75), 96.0, 0.85, Vector3(2.0, 1.6, 5.0), {"canvas_sail": Color(0.86, 0.55, 0.4)})
	hull.rotation.z = 0.12
	for t in [["dress/fish_traps", -9.4, 5.6, 130.0, 1.0, Vector3(1.8, 1.1, 1.3)], ["props/prop_barrel", -9.6, -6.8, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
			["props/prop_barrel", -8.7, -7.6, 40.0, 1.0, Vector3(0.9, 1.2, 0.9)], ["dress/cable_reel", -10.4, -4.2, 70.0, 0.9, Vector3(1.2, 1.2, 1.2)],
			["props/lamp_lantern", -11.2, 1.8, 90.0, 1.0, Vector3.ZERO], ["props/lamp_lantern", 11.2, -1.4, 270.0, 1.0, Vector3.ZERO]]:
		prop(t[0], at(NETS.x + t[1], NETS.y + t[2]), t[3], t[4], t[5])
	# The lookout: benches to watch from, a brazier for the cold, and a flag at every point of the compass
	for t in [["props/prop_bench", 4.6, -11.0, 0.0, 1.0, Vector3(1.9, 0.9, 0.8)], ["props/prop_bench", -5.4, -10.4, 20.0, 1.0, Vector3(1.9, 0.9, 0.8)],
			["ruins/brazier", -1.0, -4.6, 0.0, 0.5, Vector3(1.0, 1.7, 1.0)], ["dress/planter", 10.6, -3.4, 90.0, 1.0, Vector3(1.0, 1.0, 1.6)],
			["dress/planter", -11.2, -3.2, 90.0, 1.0, Vector3(1.0, 1.0, 1.6)], ["props/lamp_lantern", 6.8, 10.0, 200.0, 1.0, Vector3.ZERO],
			["props/lamp_lantern", -6.4, 10.4, 160.0, 1.0, Vector3.ZERO]]:
		prop(t[0], at(LOOKOUT.x + t[1], LOOKOUT.y + t[2]), t[3], t[4], t[5])
	Build.light(self, at(LOOKOUT.x - 1.0, LOOKOUT.y - 4.6, 2.6), Color(1.0, 0.65, 0.3), 1.8, 9.0)
	treasure(at(LOOKOUT.x + 1, LOOKOUT.y + 11), "credits", 90, "sky_lookout")
	treasure(at(NETS.x - 10, NETS.y - 1), "credits", 90, "sky_nets")
	datapad("pad_sky_wharf", at(WHARF.x + 16, WHARF.y + 6))
	# From the lookout there is a quick way back
	var a := at(LOOKOUT.x - 11.5, LOOKOUT.y + 5.5, 1.1)
	GrindRail.make(self, [a, Vector3(12, 30, -121), Vector3(-1, 24.5, -108), at(-9, -94, 1.1)],
		{"free": true, "speed": 19.0, "color": Color(1.0, 0.75, 0.4), "posts": false})

func _people() -> void:
	var c := at(WHARF.x, WHARF.y)
	var moll := person("moll", "Moll Tidewater", "Cloud fisher", c + Vector3(-3, 0, 6), 20.0,
		w._style(Color(0.2, 0.34, 0.48), Color(0.95, 0.75, 0.3), Color(0.25, 0.24, 0.28), {"hat": "cap", "scale": 1.05}), _talk_moll)
	moll.marker_check = func(): return "!" if Game.quest_stage("last_whale") <= 0 and not Game.is_quest_done("last_whale") else ("?" if Game.at_stage("last_whale",
		4) else "")
	var teo := person("teo", "Teo", "Counts the stars", c + Vector3(-15, 0, 4.5), 110.0,
		w._style(Color(0.95, 0.75, 0.35), Color(0.3, 0.5, 0.7), Color(0.3, 0.3, 0.38), {"scale": 0.76}), _talk_teo)
	teo.marker_check = func(): return "!" if not Game.quests.has("fallen_stars") else ("?" if Game.at_stage("fallen_stars", 1) else "")
	# Stars that hang in the air along her round, where somebody on her back can pick them
	var n := ROUND.size()
	var count := 0
	for i in [2, 4, 6, 8, 10, 13, 16, 18]:
		var a: Vector3 = ROUND[i]
		var b: Vector3 = ROUND[(i + 1) % n]
		var lean: float = [0.0, 1.2, -1.2][count % 3]
		var side := (b - a).normalized().cross(Vector3.UP).normalized() * lean
		var l := Pickup.place(self, a.lerp(b, 0.5) + Vector3.UP * 1.2 + side, "star", 1, "sky_star_%d" % count)
		count += 1
		if l:
			l.add_to_group("fallen_star")
			l.collected.connect(func(_q):
				if not Game.quests.has("fallen_stars"):
					Game.start_quest("fallen_stars")
				Game.add_quest_counter("fallen_stars"))
	marker("fallen_star", ROUND[2])

func _foes() -> void:
	for q in [["trooper", NETS.x + 2, NETS.y + 2], ["trooper", NETS.x - 4, NETS.y + 6], ["hornet", NETS.x + 4, NETS.y - 4],
			["aegis", LOOKOUT.x + 2, LOOKOUT.y], ["trooper", LOOKOUT.x - 5, LOOKOUT.y - 3], ["hornet", LOOKOUT.x + 6, LOOKOUT.y - 2],
			["trooper", WHARF.x + 2, WHARF.y - 9], ["hornet", WHARF.x + 9, WHARF.y - 14]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[NETS.x + 8, NETS.y + 1], [LOOKOUT.x - 8, LOOKOUT.y + 1], [WHARF.x + 14, WHARF.y - 12]]:
		Pickup.place(self, at(q[0], q[1], 0.7), "health", 25)

func tick(delta: float) -> void:
	_t += delta
	_swim(_parts, _t, 1.0)
	_swim(_calf_parts, _t * 1.7, 0.6 if _free else 1.4)
	for b in _boats:
		(b[0] as Node3D).position = b[1] + Vector3(0, sin(_t * 0.9 + b[2]) * 0.25, 0)
		(b[0] as Node3D).rotation.z = sin(_t * 0.7 + b[2]) * 0.04
		(b[0].find_child("fan", true, false) as Node3D).rotate_object_local(Vector3.BACK, delta * 3.0)
	if not _free:
		calf.position = CALF + Vector3(sin(_t * 3.1) * 0.3, sin(_t * 2.3) * 0.5, cos(_t * 2.7) * 0.3)
		calf.rotation.z = sin(_t * 2.9) * 0.12
		if not bess.running:
			bess.global_position = ROUND[0] + Vector3(0, sin(_t * 0.8) * 0.12, 0)
		return
	# The calf keeps close to its mother's side, now on the left and now on the right
	var side := 11.0 + sin(_t * 0.23) * 2.0
	var goal := bess.to_global(Vector3(-side, 1.0 + sin(_t * 0.6) * 1.6, -5.0 + sin(_t * 0.31) * 5.0))
	calf.global_position = calf.global_position.lerp(goal, clampf(delta * 0.9, 0.0, 1.0))
	calf.rotation.y = lerp_angle(calf.rotation.y, bess.rotation.y + sin(_t * 0.5) * 0.2, clampf(delta * 1.6, 0.0, 1.0))
	calf.rotation.z = sin(_t * 0.6) * 0.15
	# How long he has been on her back this time round
	if Game.at_stage("last_whale", 3):
		if aboard():
			_rode += delta if bess._v > 1.0 else 0.0
			if _rode > 45.0 and bess._i == 0 and bess._pause > 0.0:
				Game.advance_quest("last_whale")
				Game.say("Pip", "We went ALL the way round! On a WHALE! I'm going to tell everybody. I'm going to tell the ship.")
		elif w.player.is_on_floor():
			_rode = 0.0

func aboard() -> bool:
	var l: Vector3 = bess.to_local(w.player.global_position)
	return absf(l.x) < 4.0 and absf(l.z) < 10.5 and l.y > -1.0 and l.y < 7.0

func _swim(parts: Dictionary, t: float, much: float) -> void:
	(parts["fin_l"] as Node3D).rotation.z = sin(t * 0.9) * 0.28 * much
	(parts["fin_r"] as Node3D).rotation.z = -sin(t * 0.9) * 0.28 * much
	(parts["tail"] as Node3D).rotation.x = sin(t * 0.9 - 1.0) * 0.32 * much

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(WHARF.x + 3, WHARF.y + 18), 9.0, _arrive)
	var stage := Game.quest_stage("last_whale")
	var done := Game.is_quest_done("last_whale")
	for i in winches.size():
		if Game.flags.has("winch_%d" % i) or stage >= 2 or done:
			winches[i][2] = true
			(winches[i][1] as Node3D).visible = false
			(winches[i][0] as Wreckable).queue_free()
	if stage >= 2 or done:
		_let_go()
	if Game.at_stage("last_whale", 2):
		_send_boss.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("wharf_in"):
		Game.flags["wharf_in"] = true
		Game.start_quest("last_whale")
		Game.say("Pip", "Jax, that cloud's got eyes. That is NOT a cloud.")
	if w.checkpoint.distance_to(at(WHARF.x + 3, WHARF.y + 16)) > 30.0:
		w._set_checkpoint(at(WHARF.x + 3, WHARF.y + 16, 0.5), 0.0)

func _cut(i: int) -> void:
	if winches[i][2]:
		return
	winches[i][2] = true
	Game.flags["winch_%d" % i] = true
	(winches[i][1] as Node3D).visible = false
	Sfx.play_at("clang", CALF, 4.0, 0.7)
	if not Game.quests.has("last_whale"):
		Game.start_quest("last_whale")
	if Game.at_stage("last_whale", 1):
		Game.add_quest_counter("last_whale")
		if Game.at_stage("last_whale", 2):
			_let_go()
			Game.say("Pip", "He's loose! Look at him GO! He's doing a loop! Oh, and there's a very angry person on the lookout.")
			_send_boss()

func _let_go() -> void:
	_free = true
	(calf.get_node("Net") as Node3D).visible = false
	bess.running = true

func _send_boss() -> void:
	if is_instance_valid(boss):
		return
	boss = foe("bruiser", at(LOOKOUT.x, LOOKOUT.y - 2), true, "THE HARPOONER")
	boss.aggro_range = 26.0
	boss.max_hp *= 1.4
	boss.hp = boss.max_hp
	boss.defeated.connect(func(_e):
		if Game.at_stage("last_whale", 2):
			Game.advance_quest("last_whale")
			Game.say("Pip", "Bess stops at the jetty every time she comes round. I think... I think she wants us to get on."))

func _talk_moll() -> void:
	if not Game.quests.has("last_whale"):
		Game.start_quest("last_whale")
	if Game.at_stage("last_whale", 0):
		say([["Moll Tidewater", ["See her? That's Bess. Twenty-four metres, older than the city, and she goes round it once an evening. Always has. You could set your clock by her.", "She's not gone tonight. She's hanging there by the jetty, and she won't eat, and she won't leave."]],
			["Jax", "What's wrong with her?"],
			["Moll Tidewater", ["Look up. North. That's her calf. The Krell have got him on three ropes. 'Unregistered airship.' He's four months old!", "There's a winch on the end of each. One here on the wharf, one out at the nets, one on the lookout. The jump pads'll take you. Break them. Please."]]], func():
				Game.advance_quest("last_whale")
				for k in winches:
					if k[2] and Game.at_stage("last_whale", 1):
						Game.add_quest_counter("last_whale"))
	elif Game.at_stage("last_whale", 1):
		say([["Moll Tidewater", "Follow the yellow ropes down from the calf. There's a winch on the end of every one."]])
	elif Game.at_stage("last_whale", 2):
		say([["Moll Tidewater", "He's FREE! But that Harpooner's still up on the lookout, and he's got more rope. See to him!"]])
	elif Game.at_stage("last_whale", 3):
		say([["Moll Tidewater", ["She's going round again! With the little one alongside!",
			"She stops at the jetty. Walk on, sit down, hold on to a rope. She doesn't let just anybody. She let my grandmother, once."]]])
	elif Game.at_stage("last_whale", 4):
		say([["Moll Tidewater", ["Well? What was it like? No, you don't need to say. It's all over your face.",
			"Whole city came out to wave, did you see? They thought she'd gone for good. Take this. And come back in the evenings. She'll look for you now."]]],
			func(): Game.advance_quest("last_whale"))
	else:
		say([["Moll Tidewater", "Regular as clockwork, the pair of them. He's learning to do the turn at the hotel. He clips it a bit."]])

func _talk_teo() -> void:
	if not Game.quests.has("fallen_stars"):
		say([["Teo", ["Do you know what stars do when they fall? They get stuck. In the air. About as high as Bess's back.",
			"There's eight tonight, all the way round the city. You can't get them from a boat. Boats are too low. You'd need a WHALE."]]],
			func(): Game.start_quest("fallen_stars"))
	elif Game.at_stage("fallen_stars", 1):
		say([["Teo", ["Eight! They're still warm! Can you feel it? That's from being so high up.",
			"I'm going to put them in a jar, and then I'm going to let them go again. That's what you're meant to do. Mostly."]]],
			func(): Game.advance_quest("fallen_stars"))
	elif Game.at_stage("fallen_stars", 0):
		say([["Teo", "Stand in the middle of her back and lean. Some are on the left and some are on the right. Bess knows where they are. She steers a bit."]])
	else:
		say([["Teo", "I let seven go. I kept one. Don't tell anyone. It's for when it's dark."]])

func point_markers() -> void:
	var best := INF
	for k in winches:
		if k[2]:
			continue
		var d: float = (k[0] as Node3D).global_position.distance_to(w.player.global_position)
		if d < best:
			best = d
			w.markers["winch"].global_position = (k[0] as Node3D).global_position + Vector3.UP * 4.2
	if aboard():
		_nearest("fallen_star", 0.6)
		w.markers["whale"].global_position = at(WHARF.x - 20, WHARF.y) + Vector3(-11, 3, 0)
	else:
		w.markers["whale"].global_position = at(WHARF.x - 20, WHARF.y) + Vector3(-11, 3, 0)
		w.markers["fallen_star"].global_position = bess.global_position + Vector3.UP * 3.0
	if is_instance_valid(boss):
		w.markers["harpooner"] = boss
