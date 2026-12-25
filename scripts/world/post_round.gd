class_name PostRound
extends Pastime
## A courier's bread and butter: a satchel of parcels, no addresses worth the name, and the clock running. Each parcel says who it is
## for and how to find them. Knock at the wrong door and it costs you. There is one round in every town's new quarter.

const MANY := 6
const LIMIT := 100.0
const WRONG := 6.0

var left := 0.0
var bag: Array = []              # the doors still to go to, the next one first
var given := 0
var slips := 0
var _hold := 0.0

static func add_to(of: Quarter) -> void:
	var r := PostRound.new()
	r.name = "PostRound"
	r.w = of.get_parent()
	of.add_child(r)

static func on() -> bool:
	return Quarter.here != null and Quarter.here.has_node("PostRound") and (Quarter.here.get_node("PostRound") as PostRound).busy

static func key(world: String) -> String:
	return "round_" + world

static func wins() -> int:
	return QuarterPlans.PLANS.keys().filter(func(k): return Pastime.won(key(k))).size()

## Not kept in a variable: whatever a script holds on to is left out when the houses are welded.
func _q() -> Quarter:
	return get_parent() as Quarter

func _ready() -> void:
	var q := _q()
	var p: Array = q.plan["post"]
	_box(Vector3(p[0], 0, p[1]), p[2])
	for d in q.doors:
		Interactable.create(q, q.to_local(d["at"]) + Vector3.UP * 1.2, "Deliver it here", _try.bind(d), 2.2, func(): return busy and _hold <= 0.0)

## Where the round starts: a pillar box, a bench with the morning's parcels on it, and a board.
func _box(at: Vector3, yaw: float) -> void:
	var q := _q()
	var b := StaticBody3D.new()
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = yaw
	var wood := Build.mat(Color(0.42, 0.28, 0.18), 0.8, 0.0, 0.0, "planks")
	var red := Build.mat(Color(0.72, 0.16, 0.14), 0.4, 0.1, 0.0, "paint")
	Models.place(b, "post_box", Vector3(-1.75, 0, 0), 0.0, 1.15)
	Build.collider_box(b, Vector3(1.0, 2.0, 1.0), Vector3(-1.75, 1.0, 0))
	Build.box(b, Vector3(2.2, 0.12, 0.8), wood, Vector3(0.2, 0.86, 0))
	for x in [-0.75, 1.15]:
		Build.box(b, Vector3(0.12, 0.84, 0.7), wood, Vector3(x, 0.42, 0))
	Build.collider_box(b, Vector3(2.3, 1.2, 0.9), Vector3(0.2, 0.6, 0))
	for g in [[-0.5, 0.4, 0.3, 12.0], [0.1, 0.52, 0.4, -9.0], [0.72, 0.36, 0.34, 24.0], [0.2, 0.34, 0.26, 40.0]]:
		var s := Vector3(g[1], g[2], g[1] * 0.8)
		var y: float = 0.92 + s.y * 0.5 + (0.4 if g[3] == 40.0 else 0.0)
		Build.box(b, s, Build.mat(Color(0.78, 0.57, 0.35), 0.85, 0.0, 0.0, "canvas"), Vector3(g[0], y, 0), Vector3(0, g[3], 0))
		Build.box(b, Vector3(s.x * 0.16, s.y + 0.02, s.z + 0.02), red, Vector3(g[0], y, 0), Vector3(0, g[3], 0))
	for x in [-0.8, 1.2]:
		Build.box(b, Vector3(0.1, 2.5, 0.08), wood, Vector3(x, 1.25, -0.42))
	Build.box(b, Vector3(2.3, 0.9, 0.1), Build.mat(Color(0.14, 0.2, 0.3), 0.6, 0.0, 0.0, "planks"), Vector3(0.2, 2.05, -0.42))
	Build.label(b, q.plan["name"].to_upper(), Vector3(0.2, 2.2, -0.36), Color(1.0, 0.9, 0.66), 62, false)
	Build.label(b, "POST ROUND", Vector3(0.2, 1.84, -0.36), Color(0.95, 0.5, 0.4), 44, false)
	Interactable.create(b, Vector3(0.2, 1.2, 0.9), "Take the post round", _ask, 2.6, func(): return not busy)

func _ask() -> void:
	var id := key(_q().world)
	var lines := []
	if best(id) == 0.0:
		lines = [["Pip", "A satchel, six parcels and nobody to carry them. It's what we're FOR, Jax."],
			["Pip", "There aren't any numbers. Each one just says who it's for and how to find them. Knock at the wrong door and we lose time saying sorry."]]
	else:
		lines = [["Pip", ["Same doors, different parcels. Our best is %d seconds to spare." % int(best(id)),
			"Satchel's full again. You know the way by now. Mostly."][randi() % 2]]]
	lines.append(w._choice([["Give me the satchel.", start], ["Not just now.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	busy = true
	left = LIMIT
	given = 0
	slips = 0
	_hold = 0.0
	bag = _q().doors.duplicate()
	bag.shuffle()
	bag = bag.slice(0, MANY)
	hud("%s  at the right door" % UI.key("interact"))
	Sfx.sting("item")
	_read()

func _read() -> void:
	say("For %s\n\"%s\"" % [String(bag[0]["who"]).to_upper(), bag[0]["clue"]], UI.CREAM)

func _try(d: Dictionary) -> void:
	if not busy or _hold > 0.0:
		return
	_q().rap(d)
	if d == bag[0]:
		given += 1
		bag.pop_front()
		Game.say(d["who"], ["Oh, lovely. Thank you!", "That was quick.", "For me? Really?", "At last! Bless you.", "Right door and everything."].pick_random())
		Sfx.sting("item")
		FX.ring(d["at"] + Vector3.UP * 0.1, UI.GOLD, 2.4, 0.4)
		if bag.is_empty():
			_done()
		else:
			_hold = 0.35
			_read()
		return
	slips += 1
	left -= WRONG
	_hold = 0.7
	Game.say(d["who"], ["Not me, I'm afraid.", "Wrong door, love.", "I wish it were.", "Does that LOOK like my name?",
		"They're not here. They're THERE."].pick_random())
	say("Wrong door!  -%d seconds" % int(WRONG), UI.RED, 1.2)

func _done() -> void:
	var id := key(_q().world)
	var spare := maxf(1.0, ceilf(left))
	var better := keep(id, spare)
	busy = false
	hud_off()
	var first := prize(id, 220, 45, 160)
	Game.notify.emit("Round done with %d seconds to spare%s%s" % [int(spare), "" if slips > 0 else ", and not one wrong door",
		".  A new best!" if better and not first else "."], UI.GOLD)
	if first and wins() == QuarterPlans.PLANS.size():
		Game.notify.emit("Every round in every town walked. Everybody knows your knock.", UI.GOLD)
	Album.check()

func stop(why := "") -> void:
	busy = false
	hud_off()
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _process(delta: float) -> void:
	if not busy or get_tree().paused:
		return
	_hold = maxf(0.0, _hold - delta)
	_fade_words(delta)
	left -= delta
	clock("%d     %d / %d" % [int(ceil(maxf(left, 0.0))), given, MANY], UI.RED if left < 12.0 else UI.CREAM)
	if left <= 0.0:
		stop("Out of time. %d of %d delivered; the rest go back in the box." % [given, MANY])
	elif him().dead or him().global_position.distance_to(_q().seat) > Quarter.R + 34.0:
		stop("You have wandered off your round. Somebody will take the satchel back.")
