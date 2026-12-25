class_name RustHome
extends RefCounted
## The far corner of the Boneyard on Kaldra: a Krell hut in kinder colours, where three machines live that have stopped working for the company.

const FLAG := "rust_home"
static var _met := {}

static func build(f: Frontier, spot: Vector2) -> void:
	_met = {}
	var c := f.at(spot.x, spot.y)
	var yaw := f.look(c, f.at(40, 24))
	var turned := Basis(Vector3.UP, deg_to_rad(yaw))
	var on := func(x: float, z: float, up := 0.0) -> Vector3:
		var p: Vector3 = c + turned * Vector3(x, 0, z)
		return Vector3(p.x, Terrain.height_at(p.x, p.z) + up, p.z)
	var kind := {"paint_krell": Color(0.36, 0.56, 0.54), "paint_body": Color(0.36, 0.56, 0.54), "paint_yellow": Color(0.92, 0.84, 0.68),
		"paint_red": Color(0.78, 0.45, 0.36)}
	f.solid("krell/hut", on.call(-3.5, -5.5, -0.1), yaw, 1.0, kind)
	Build.label(f, "THE RUST HOME", on.call(-3.5, -2.0, 4.6), Color(1.0, 0.86, 0.6), 72)
	Build.label(f, "For machines who have done enough", on.call(-3.5, -2.0, 3.95), Color(0.95, 0.9, 0.8), 34)
	Build.light(f, on.call(-3.0, -1.0, 3.0), Color(1.0, 0.75, 0.45), 1.6, 9.0)
	f.prop("props/prop_campfire", on.call(1.0, 3.4), yaw, 0.95)
	Build.light(f, on.call(1.0, 3.4, 1.3), Color(1.0, 0.58, 0.25), 2.0, 9.0)
	for q in [["dress/planter", 6.4, -1.4, 90.0, 1.0, Vector3(1.0, 1.0, 2.2)], ["dress/planter", 6.4, 1.4, 90.0, 1.0, Vector3(1.0, 1.0, 2.2)],
			["dress/pots", 5.0, -4.0, 20.0, 1.1, Vector3.ZERO], ["props/prop_barrel", 0.9, -4.2, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
			["dress/cable_reel", -7.6, 1.8, 70.0, 0.8, Vector3(1.6, 1.4, 1.6)], ["props/prop_bench", -0.6, 6.8, 176.0, 1.0, Vector3(1.9, 0.9, 0.8)]]:
		f.prop(q[0], on.call(q[1], q[2]), yaw + float(q[3]), q[4], q[5])
	# A line of bunting, cut from old company banners
	f.prop("dress/flag_line", on.call(2.0, -3.0), yaw, 1.2)
	var w: Node3D = f.w
	var rivets := OldRobot.make(f, w, "enemy_scrapper", "Rivets", "Retired", on.call(-2.6, 3.4, 0.05), yaw + 74.0, 1.0,
		{"paint_body": Color(0.62, 0.7, 0.5), "glow_eye": Color(1.0, 0.85, 0.5)}, func(): _rivets(f))
	rivets.busy = 1.0
	# What he is knitting
	for k in 5:
		Build.box(rivets, Vector3(0.34, 0.03, 0.24), Build.mat([Color(0.8, 0.3, 0.25), Color(0.95, 0.85, 0.6)][k % 2], 0.95, 0.0, 0.0,
			"quilt"), Vector3(0, 0.62 - k * 0.13, 0.72 + k * 0.05),
			Vector3(68, 0, 0))
	OldRobot.make(f, w, "enemy_bruiser", "Big Maud", "Gardener", on.call(4.2, 0.0, 0.0), yaw + 60.0, 0.92,
		{"paint_red": Color(0.86, 0.62, 0.68), "paint_body": Color(0.86, 0.62, 0.68), "glow_eye": Color(0.7, 1.0, 0.7)}, func(): _maud(f)).busy = 0.25
	OldRobot.make(f, w, "enemy_hornet", "Wingnut", "Does not go up", on.call(3.2, 5.0, 0.16), yaw - 140.0, 0.95,
		{"paint_body": Color(0.45, 0.62, 0.8), "glow_eye": Color(1.0, 0.9, 0.6)}, func(): _wingnut(f))
	Build.box(f, Vector3(1.7, 0.16, 1.5), Build.mat(Color(0.62, 0.3, 0.32), 0.95, 0.0, 0.0, "quilt"), on.call(3.2, 5.0, 0.06), Vector3(0, yaw - 140.0, 0))

static func _told(f: Frontier, who: String) -> void:
	_met[who] = true
	if _met.size() < 3 or Game.flags.has(FLAG):
		return
	Game.flags[FLAG] = true
	f.say([["Rivets", "Here. We had a whip-round. It's mostly washers, but some of it's money."], ["Jax", "I can't take that."],
		["Big Maud", "TAKE IT."], ["Jax", "Thank you very much."]], func():
		Game.add_credits(140)
		Game.add_xp(90)
		Sfx.sting("item")
		Game.notify.emit("Friend of the Rust Home  +140 credits", Color(1.0, 0.82, 0.5)))

static func _rivets(f: Frontier) -> void:
	if _met.has("rivets"):
		f.say([["Rivets", ["The scarf's for Maud. She says she doesn't feel the cold. She doesn't feel anything, we've had her looked at. It's the thought.",
			"If you see my old squad, tell them the soup's on. There's no soup. But they'd have to sit down to find out."].pick_random()]])
		return
	f.say([["Rivets", "Don't shoot! Or do. I think you've shot me before, as it goes. Good shot, that was."], ["Jax", "You're Krell."],
		["Rivets", "I'm RETIRED. Thirty-one years of 'seize the parcel'. Do you know what's in most parcels? Socks. I like socks. Nobody ever asked me."],
		["Pip", "He is knitting, Jax. He's knitting a scarf out of fuse wire."]], func(): _told(f, "rivets"))

static func _maud(f: Frontier) -> void:
	if _met.has("maud"):
		f.say([["Big Maud", ["MIND THE SEEDLINGS. Sorry. It is the only volume I have.",
			"The tall one is called Gerald. He was a bolt once. In a way."].pick_random()]])
		return
	f.say([["Big Maud", "MIND THE SEEDLINGS."], ["Jax", "Sorry."],
		["Big Maud", "They told me I was built to flatten things. So I flattened things. One day I flattened a flower, and I stood there for a week."],
		["Big Maud", "This is copperleaf. It likes iron in the soil. I give it a bolt on Sundays."], ["Pip", "One of yours?"],
		["Big Maud", "One of Rivets's. He hasn't noticed."]], func(): _told(f, "maud"))

static func _wingnut(f: Frontier) -> void:
	if _met.has("wingnut"):
		f.say([["Wingnut", ["I went up on the step this morning. The STEP. Maud clapped.",
			"Tell the little one with the wings he's doing very well down here."].pick_random()]])
		return
	f.say([["Wingnut", "I don't go up any more."], ["Jax", "You're a hornet."], ["Wingnut", "I'm a hornet who looked DOWN. Once. Nobody warns you about down."],
		["Pip", "I have wings as well. They fold. I mostly walk."], ["Wingnut",
		"...That's the most comforting thing anybody's ever said to me."]], func(): _told(f, "wingnut"))
