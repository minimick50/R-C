extends Frontier
## Tessaly, west: the Iron Whale. A valley of ice with a whole icebreaker frozen into its lake. The way in is through the tear in
## her side; her boilers want a jolt, and her horn wakes more than the crew.

const PLAN := {
	"title": "The Iron Whale", "out": Vector2(-1, 0), "res": 170, "row": 27, "gate": -5.0, "gate_h": [6.0, 4.0], "from": Vector2(-94, 10),
	"base": 6.0, "rough": 9.0, "grain": 0.013,
	"zones": [
		[Vector2(-56, 14), 13.0, 2.2, 12.0], [Vector2(70, 46), 14.0, 4.0, 12.0], [Vector2(-34, -72), 9.0, 5.0, 10.0], [Vector2(62, -56), 10.0, 5.0, 10.0],
	],
	"roads": [
		[Vector2(-90, -2), Vector2(-66, 4), Vector2(-52, 8), Vector2(-30, 4), Vector2(-4, 2)],
		[Vector2(-52, 20), Vector2(-40, 54), Vector2(-8, 82), Vector2(36, 78), Vector2(66, 52)],
		[Vector2(-58, 0), Vector2(-52, -40), Vector2(-34, -68), Vector2(8, -84), Vector2(46, -74), Vector2(60, -58)],
	],
}
const ICE := 0.4
const SHIP := Vector2(16, 0)

var ship: StaticBody3D
var gangway: StaticBody3D
var boilers: Array[ChargeNode] = []
var grandmother: Enemy
var afloat := false

static func shape(a: float, b: float, h: float) -> float:
	var d := Vector2((a - 12.0) / 48.0, b / 64.0).length() + sin(a * 0.13) * 0.04 + sin(b * 0.1 + 2.0) * 0.05
	h = maxf(h, 1.4)
	return lerpf(h, ICE, 1.0 - smoothstep(0.9, 1.08, d))

func tone(a: float, b: float, _h: float, c: Color) -> Color:
	var d := Vector2((a - 12.0) / 48.0, b / 64.0).length()
	return c.lerp(Color(0.5, 0.7, 0.86), (1.0 - smoothstep(0.86, 1.02, d)) * 0.8)

func bare(a: float, b: float) -> bool:
	return Vector2((a - 12.0) / 48.0, b / 64.0).length() < 1.02

func build() -> void:
	_ship()
	_camp()
	_lake()
	_wilds()

func _pose() -> void:
	var p0 := at(SHIP.x, SHIP.y)
	ship.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(0.0 if afloat else 2.2), 0,
		deg_to_rad(0.0 if afloat else -5.0))), Vector3(p0.x, ICE + (0.7 if afloat else -0.35), p0.z))
	if gangway:
		gangway.queue_free()
	var low := ship.to_global(Vector3(15.0, 0, 3.0))
	low.y = ICE + 0.05
	gangway = Timber.walk(self, [low, ship.to_global(Vector3(5.6, 1.32, 3.0)), ship.to_global(Vector3(4.0, 1.26, 3.0))], 3.0, {"rope": false})

func on_ship(x: float, y: float, z: float) -> Vector3:
	return ship.to_global(Vector3(x, y, z))

func _ship() -> void:
	afloat = Game.quest_stage("iron_whale") >= 3 or Game.is_quest_done("iron_whale")
	ship = solid("outlands/icebreaker", Vector3.ZERO)
	_pose()
	Cottage.board(ship, "IRON WHALE", Vector3(8.35, 5.6, 14.0), Color(0.2, 0.22, 0.26), "metal", Color(0.95, 0.95, 0.9), 9.0)
	var name_board := ship.get_child(ship.get_child_count() - 1) as Node3D
	if name_board is Label3D:
		name_board.rotation_degrees.y = 90.0
	for s in [[Vector3(4.0, 1.2, 14.5), 200.0], [Vector3(4.6, 7.5, -8.2), 90.0], [Vector3(4.4, 12.58, -24.6), 90.0]]:
		var n := ChargeNode.new()
		n.style = "valve"
		n.accepting = func(): return Game.quest_stage("iron_whale") == 1
		ship.add_child(n)
		n.position = s[0]
		n.rotation_degrees.y = s[1]
		n.charged.connect(_on_boiler)
		boilers.append(n)
	marker("boiler", boilers[0].global_position + Vector3.UP * 3.0)
	for l in [Vector3(-3, 6.2, 14), Vector3(3, 6.2, -4), Vector3(0, 6.2, 5)]:
		Build.light(ship, l, Color(1.0, 0.72, 0.4), 2.2, 14.0)
	for c in [[Vector3(-4.6, 1.2, 12.0), 10.0], [Vector3(-5.2, 1.2, 9.6), 50.0], [Vector3(5.0, 1.2, 10.4), 20.0],
			[Vector3(-4.8, 7.5, 0.0), 0.0], [Vector3(5.2, 7.5, 4.0), 30.0]]:
		var b := StaticBody3D.new()
		ship.add_child(b)
		b.position = c[0]
		b.rotation_degrees.y = c[1]
		Models.place(b, "props/prop_crate_wood", Vector3.ZERO)
		Build.collider_box(b, Vector3(1.4, 1.2, 1.4), Vector3(0, 0.6, 0))
	marker("ship_horn", on_ship(-3.0, 14.2, -13.4))
	Interactable.create(ship, Vector3(-3.0, 13.4, -13.6), "Sound the horn", _horn, 3.0,
		func(): return Game.at_stage("iron_whale", 2) or Game.is_quest_done("iron_whale"))
	Build.cyl(ship, 0.05, 1.1, Structures.m_metal(), Vector3(-3.0, 13.2, -13.6))
	Build.sphere(ship, 0.16, Build.glow(Color(1.0, 0.3, 0.2), 2.0), Vector3(-3.0, 13.85, -13.6))
	# Down from the bridge in a hurry
	GrindRail.make(self, [on_ship(6.6, 14.4, -14.0), on_ship(16.0, 11.0, -10.0), at(-30, 10, 5.0), at(-46, 14, 1.6)],
		{"free": true, "speed": 16.0, "color": Color(0.6, 0.9, 1.0), "bar": Color(0.4, 0.42, 0.46), "posts": false})
	datapad("pad_fr_whale", on_ship(0.0, 7.6, -10.6))
	treasure(on_ship(-2.0, 10.1, 29.0), "credits", 90, "fr_whale_bow")

func _camp() -> void:
	prop("props/prop_tent", at(-60, 20), turn(140.0), 1.1, Vector3(2.8, 1.6, 3.4))
	prop("props/prop_tent", at(-52, 24), turn(190.0), 1.0, Vector3(2.8, 1.6, 3.4))
	prop("props/prop_campfire", at(-56, 14))
	Build.light(self, at(-56, 14, 1.2), Color(1.0, 0.55, 0.22), 2.4, 12.0)
	for k in [[-61, 11, 20.0], [-50, 17, 70.0], [-49, 19, 10.0]]:
		prop("props/prop_crate_wood", at(k[0], k[1]), k[2], 0.9, Vector3(1.3, 1.1, 1.3))
	prop("dress/sled", at(-64, 8), 30.0, 1.1)
	prop("dress/sled", at(-46, 8), 200.0, 1.1)
	Glacier.floodlight(self, at(-66, 18), PI * 0.2)
	Glacier.floodlight(self, at(-46, 24), -PI * 0.3)
	# Signal flags from the camp to the ship
	for k in 5:
		prop("dress/flag_line", at(-40 + k * 9, 12 - k * 2), turn(90.0), 1.0)
	var coat := Color(0.9, 0.55, 0.15)
	var halla := person("halla", "Halla Brandt", "Skipper, IB Iron Whale", at(-53, 12), turn(170.0),
		w._style(Color(0.86, 0.7, 0.6), Color(0.85, 0.85, 0.88), "bun", coat, Color(0.2, 0.25, 0.35), Color(0.2, 0.22, 0.28),
		{"hat": "cap", "scale": 1.05}), _talk_halla)
	halla.marker_check = func(): return "!" if Game.quest_stage("iron_whale") <= 0 and not Game.is_quest_done("iron_whale") else ("?" if Game.at_stage("iron_whale",
		4) else "")
	var nils := person("nils", "Nils", "Bosun", at(-59, 16), turn(60.0),
		w._style(Color(0.8, 0.62, 0.52), Color(0.7, 0.4, 0.2), "bald", coat, Color(0.2, 0.25, 0.35), Color(0.2, 0.22, 0.28),
		{"beard": true, "scale": 1.14}), _talk_nils)
	nils.marker_check = func(): return "!" if not Game.quests.has("frozen_post") else ("?" if Game.at_stage("frozen_post", 1) else "")
	person("britta", "Britta", "Cook", at(-54, 18), turn(200.0), w._style(Color(0.9, 0.75, 0.64), Color(0.9, 0.75, 0.4), "long", Color(0.9, 0.9, 0.88), coat, Color(0.2, 0.22, 0.28), {}), func():
		say([["Britta",
			["Soup?", "It's the same soup. I mean it is LITERALLY the same soup. I just keep adding to it. It turned nineteen last week."]],
			["Pip", "Jax. Do not eat the soup. It is older than me."]]))

func _lake() -> void:
	var spots := [Vector2(-26, 30), Vector2(-18, -34), Vector2(6, 52), Vector2(12, -52), Vector2(44, 26), Vector2(46, -22)]
	for i in spots.size():
		if Game.flags.has("ice_parcel_%d" % i):
			continue
		var pos := at(spots[i].x, spots[i].y)
		var n := prop("outlands/ice_block", pos, _rng.randf() * 360.0, 1.0)
		n.add_to_group("ice_parcel")
		var inside_ := Build.box(n, Vector3(0.9, 0.7, 0.8), Build.mat(Color(0.78, 0.57, 0.35), 0.9, 0.0, 0.0, "canvas"), Vector3(0, 0.75, 0))
		inside_.rotation_degrees.y = 20.0
		var ice := (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D)
		ice.material_override = Build.mat(Color(0.7, 0.88, 1.0, 0.5), 0.05, 0.2)
		var body := StaticBody3D.new()
		n.add_child(body)
		Build.collider_box(body, Vector3(2.0, 1.7, 1.7), Vector3(0, 0.85, 0))
		var idx := i
		Knock.make(n, pos + Vector3.UP * 0.9, 1.3, func(): _free_parcel(idx, n), {"only": "hammer", "hint": "That's solid ice. Give it the hammer."})
	marker("ice_parcel", at(spots[0].x, spots[0].y, 2.0))
	for k in 26:
		var a := _rng.randf() * TAU
		var q := Vector2(12 + cos(a) * 48.0 * _rng.randf_range(0.55, 1.05), sin(a) * 64.0 * _rng.randf_range(0.5, 1.05))
		if absf(q.x - SHIP.x) < 14.0 or road_distance(p.world_at(q.x, q.y)) < 4.0:
			continue
		prop("dress/ice_spikes", at(q.x, q.y, -0.1), _rng.randf() * 360.0, _rng.randf_range(0.8, 2.6))
	# Broken ice pushed up along her sides
	for k in 14:
		var z := -32.0 + k * 5.0
		for side in [-1.0, 1.0]:
			if side > 0.0 and absf(z - 3.0) < 6.5:
				continue
			var g := on_ship(8.8 * side, 0, z)
			prop("outlands/ice_block", Vector3(g.x, ICE - 0.5, g.z), _rng.randf() * 360.0, _rng.randf_range(0.8, 1.6), Vector3(1.8, 1.6, 1.6))

func _wilds() -> void:
	plant("pine", 150, 0.8, 1.5, {"solid": [0.35, 6.0], "clear": 5.0, "zone": 4.0})
	plant("rock_bare", 60, 0.8, 2.8, {"clear": 4.0, "zone": 3.0, "tint": Color(0.72, 0.8, 0.95)})
	for q in [["rimeback", -40, 58], ["scrapper", 0, 84], ["trooper", 14, 82], ["rimeback", 40, 74], ["rimeback", -50, -44],
			["hornet", -30, -66], ["trooper", 14, -84], ["scrapper", 20, -80], ["bruiser", 58, -60], ["trooper", 66, -52],
			["hornet", 0, -30], ["rimeback", 40, 10]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-30, -74, "health"], [62, 44, "thorns"], [64, -60, "health"], [-10, 84, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)
	treasure(at(70, 48), "credits", 80, "fr_whale_den")
	prop("dress/skeleton", at(74, 42), 60.0, 1.5)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-84, -2), 12.0, _arrive)
	if Game.quest_stage("iron_whale") >= 2 or Game.is_quest_done("iron_whale"):
		for b in boilers:
			b.set_lit(true)
	elif Game.at_stage("iron_whale", 1):
		for i in mini(boilers.size(), int(Game.quests["iron_whale"]["counter"])):
			boilers[i].set_lit(true)
	if Game.at_stage("iron_whale", 3):
		_wake.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("whale_in"):
		Game.flags["whale_in"] = true
		Game.start_quest("iron_whale")
		Game.say("Pip", "There's a ship. In a glacier. On a planet with no sea. I have so many questions.")
	if w.checkpoint.distance_to(at(-80, 0)) > 60.0:
		w._set_checkpoint(at(-80, 0, 0.5), deg_to_rad(turn(180.0)))

func _talk_halla() -> void:
	if not Game.quests.has("iron_whale"):
		Game.start_quest("iron_whale")
	if Game.at_stage("iron_whale", 0):
		say([["Halla Brandt", ["You heard the tapping? Nineteen years I've been tapping. I was starting to think I'd got the code wrong.",
			"Skipper Brandt, icebreaker Iron Whale. She was built to break ice. Then one night the ice broke her."]],
			["Jax", "What do you need?"],
			["Halla Brandt",
			["Heat. Three boilers, frozen solid. One in the hold, one on deck, one up on the bridge wing. A good jolt would do it.",
			"Go in through the hole in her side. Mind the hole in her side."]]], func(): Game.advance_quest("iron_whale"))
	elif Game.at_stage("iron_whale", 1):
		say([["Halla Brandt", "Hold, deck, bridge wing. If you've got something that throws lightning, now's the time." if Game.weapons.has("arc") else "It wants a proper jolt. The station had a gadget that throws lightning, an Arc Caster. Try there first."]])
	elif Game.at_stage("iron_whale", 2):
		say([["Halla Brandt", "I can FEEL her humming! Get up to the bridge and sound the horn. Two pulls. No, one. One LONG one."]])
	elif Game.at_stage("iron_whale", 3):
		say([["Halla Brandt", "Ah. Yes. We did wonder what lived over that hill."]])
	elif Game.at_stage("iron_whale", 4):
		say([["Halla Brandt", ["She's upright. Nineteen years with my coffee sliding off the table, and she's UPRIGHT.",
			"We'll never sail her. There isn't any sea. But a ship ought to have her lights on. Thank you, courier."]]],
			func(): Game.advance_quest("iron_whale"))
	else:
		say([["Halla Brandt", "We've put a sign out. 'Iron Whale. Hot soup, warm beds.' Somebody might come. You did."]])

func _talk_nils() -> void:
	if not Game.quests.has("frozen_post"):
		say([["Nils",
			["Courier, eh? We were carrying the station's post when she stuck. Six parcels. They slid out over the lake and froze where they stopped.",
			"Every winter I tell myself I'll get them. Every winter is nineteen years long."]]], func(): Game.start_quest("frozen_post"))
	elif Game.at_stage("frozen_post", 1):
		say([["Nils", ["All six! And not a dent. Well. A small dent.",
			"This one says 'perishable'. We'll... we'll open that one outside."]]], func(): Game.advance_quest("frozen_post"))
	elif Game.at_stage("frozen_post", 0):
		say([["Nils", "Six of them, out on the ice. You can see the cardboard if the sun's right. Hit them hard."]])
	else:
		say([["Nils", "The perishable one was a cheese. Was. It's in the soup now."]])

func _free_parcel(i: int, n: Node3D) -> void:
	Game.flags["ice_parcel_%d" % i] = true
	n.remove_from_group("ice_parcel")
	FX.debris(n.global_position + Vector3.UP, Color(0.75, 0.9, 1.0), 16, 8.0, 0.25)
	Sfx.play_at("crystal_break", n.global_position, 0.0)
	n.queue_free()
	Game.add_xp(12)
	if not Game.quests.has("frozen_post"):
		Game.start_quest("frozen_post")
	Game.add_quest_counter("frozen_post")

func _on_boiler(_n: ChargeNode) -> void:
	Sfx.play_at("engine", ship.global_position, 4.0, 0.4)
	FX.shake_near(ship.global_position, 0.4)
	Game.add_quest_counter("iron_whale")
	if Game.at_stage("iron_whale", 2):
		Game.say("Pip", "All three lit! She's purring. Ships purr, apparently.")

func _horn() -> void:
	Sfx.play("alarm", 4.0, 0.28)
	Sfx.play("engine", 3.0, 0.3)
	FX.ring(on_ship(0, 20, -25), Color(1.0, 1.0, 1.0), 16.0, 1.2)
	if not Game.at_stage("iron_whale", 2):
		return
	var j: Player = w.player
	j.controls_enabled = false
	var spot := ship.to_local(j.global_position)
	w.hud.fade_to(1.0, 0.5)
	await get_tree().create_timer(0.7).timeout
	afloat = true
	_pose()
	j.global_position = ship.to_global(spot) + Vector3.UP * 0.4
	j.velocity = Vector3.ZERO
	w.hud.fade_to(0.0, 0.8)
	FX.shake_near(j.global_position, 1.0)
	Sfx.play("explode", 2.0, 0.4)
	for k in 10:
		var g := on_ship(9.0 * (1.0 if k % 2 == 0 else -1.0), 0.5, -30.0 + k * 6.5)
		FX.debris(g, Color(0.8, 0.92, 1.0), 10, 10.0, 0.3)
	Game.advance_quest("iron_whale")
	Game.say("Pip", "She's coming up level! And... something out there just answered the horn.")
	_wake()

func _wake() -> void:
	if is_instance_valid(grandmother):
		return
	grandmother = foe("rimeback", at(62, 40), true, "GRANDMOTHER FROST")
	grandmother.aggro_range = 120.0
	grandmother.active = true
	grandmother.max_hp *= 2.2
	grandmother.hp = grandmother.max_hp
	grandmother.scale = Vector3.ONE * 1.5
	for k in 2:
		foe("rimeback", at(66 + k * 6, 36 - k * 6)).active = true
	grandmother.defeated.connect(func(_e):
		if Game.at_stage("iron_whale", 3):
			Game.advance_quest("iron_whale")
			Game.say("Pip", "She's gone back to bed. I'd be grumpy too, if somebody honked at me."))

func point_markers() -> void:
	for b in boilers:
		if not b.lit:
			w.markers["boiler"].global_position = b.global_position + Vector3.UP * 3.2
			break
	w.markers["ship_horn"].global_position = on_ship(-3.0, 14.6, -13.6)
	if is_instance_valid(grandmother):
		w.markers["grandmother"] = grandmother
	_nearest("ice_parcel")

func places() -> Array:
	return [["Skipper's camp", p.world_at(-56, 14)], ["The Iron Whale", p.world_at(16, 0)], ["Old bones", p.world_at(70, 46)],
		["South shelf", p.world_at(60, -56)], ["Way back", p.world_at(-112, -4)]]
