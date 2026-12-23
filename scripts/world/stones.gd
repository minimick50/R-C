class_name Stones
extends Node3D
## Stones, the game they play on Tessaly's Glass Lake. Run at your stone to set it going, let go before the red line, then get
## ahead of it and sweep: it slides further where Jax has just been. Four each, against Gudrun. Whoever lies nearest the middle
## scores one for every stone that is nearer than the other's best.

const LANE := Vector2(48.0, -3.0)
const START := -14.0             # along the lane from its middle
const HOG := -6.0
const TEE := 12.6
const BACK := 16.6
const WIDE := 2.5
const RINGS := [2.6, 1.7, 0.8]
const R := 0.42
const EACH := 4
const SLOW := 3.1                # how hard the ice holds a stone, metres a second each second
const SWEPT := 0.85
const HERS := 1.9

var w: Node3D
var playing := false
var points := 0                  # last end: more than none is his, less is hers
var _stones: Array = []          # of Stone
var _now: Stone
var _turn := 0
var _state := ""                 # "his", "sliding", "hers", "wait"
var _wait := 0.0
var _swept := 0.0
var _her: NPC
var _her_home := Vector3.ZERO
var _score: Label3D
var _player: Player
var _dust := 0.0

class Stone extends Node3D:
	var his := true
	var v := Vector2.ZERO
	var p := Vector2.ZERO        # along the lane, across it
	var gone := false
	var loose := false           # past the line: nobody may touch it now
	var hold := 3.1

static func add_to(scene: Node3D) -> void:
	var s := Stones.new()
	s.name = "Stones"
	s.w = scene
	scene.add_child(s)

static func wins() -> int:
	return int(Game.flags.get("stones_won", 0))

func _at(along: float, across: float, lift := 0.0) -> Vector3:
	return Vector3(LANE.x + along, _ice + lift, LANE.y + across)

var _ice := 0.0

func _ready() -> void:
	_ice = Glacier.point(LANE.x, LANE.y).y + 0.07
	_lay_lane()
	_furnish()

# ------------------------------------------------------------------ the rink
func _lay_lane() -> void:
	var t := StarFloor._tools(4)
	var ice: SurfaceTool = t[0]
	var blue: SurfaceTool = t[1]
	var red: SurfaceTool = t[2]
	var white: SurfaceTool = t[3]
	var a := START - 3.0
	var b := BACK + 0.8
	StarFloor._quad(ice, Vector3(a, 0, -WIDE), Vector3(b, 0, -WIDE), Vector3(b, 0, WIDE), Vector3(a, 0, WIDE), 0.0)
	var tee := Vector3(TEE, 0, 0)
	for g in [[RINGS[0], RINGS[1], blue], [RINGS[1], RINGS[2], white], [RINGS[2], 0.22, red], [0.22, 0.0, white]]:
		for k in 40:
			var u := Vector3(sin(k * TAU / 40.0), 0, cos(k * TAU / 40.0))
			var v := Vector3(sin((k + 1) * TAU / 40.0), 0, cos((k + 1) * TAU / 40.0))
			StarFloor._quad(g[2], tee + u * g[1], tee + u * g[0], tee + v * g[0], tee + v * g[1], 0.012)
	StarFloor._quad(red, Vector3(HOG - 0.12, 0, -WIDE), Vector3(HOG + 0.12, 0, -WIDE), Vector3(HOG + 0.12, 0, WIDE), Vector3(HOG - 0.12, 0, WIDE), 0.012)
	for x in [TEE, BACK]:
		StarFloor._quad(blue, Vector3(x - 0.04, 0, -WIDE), Vector3(x + 0.04, 0, -WIDE), Vector3(x + 0.04, 0, WIDE), Vector3(x - 0.04, 0, WIDE), 0.016)
	StarFloor._quad(blue, Vector3(START + 1.0, 0, -0.04), Vector3(TEE, 0, -0.04), Vector3(TEE, 0, 0.04), Vector3(START + 1.0, 0, 0.04), 0.014)
	var m := StarFloor._lay(self, _at(0, 0), 1.0, [[ice, Build.mat(Color(0.86, 0.94, 1.0), 0.08, 0.15)],
		[blue, Build.mat(Color(0.2, 0.46, 0.82), 0.25)], [red, Build.mat(Color(0.86, 0.22, 0.24), 0.25)],
		[white, Build.mat(Color(0.97, 0.98, 1.0), 0.2)]])
	m.name = "Lane"
	for x in range(int(a), int(b) + 1, 3):
		StarFloor.keep_clear(m, Vector2(LANE.x + x, LANE.y), WIDE + 1.0)

func _furnish() -> void:
	var wood := Build.mat(Color(0.5, 0.34, 0.24), 0.85, 0.0, 0.0, "planks")
	var snow := Build.mat(Color(0.95, 0.97, 1.0), 0.9, 0.0, 0.0, "snow")
	var long := BACK + 0.8 - (START - 3.0)
	var mid := (BACK + 0.8 + START - 3.0) * 0.5
	for side in [-1, 1]:
		Build.box(self, Vector3(long, 0.2, 0.16), wood, _at(mid, side * (WIDE + 0.12), 0.08))
		Build.box(self, Vector3(long - 0.4, 0.06, 0.1), snow, _at(mid, side * (WIDE + 0.12), 0.2))
	Build.box(self, Vector3(0.16, 0.2, WIDE * 2.0 + 0.4), wood, _at(BACK + 0.8, 0, 0.08))
	for g in [[START - 1.0, -4.0], [START - 1.0, 4.0], [HOG + 9.0, -4.0], [HOG + 9.0, 4.0], [TEE + 3.0, -4.4], [TEE + 3.0, 4.4]]:
		var p := _at(g[0], g[1], -0.05)
		Structures.stand(self, "props/lamp_lantern", p, Vector3(0.5, 3.6, 0.5), 0.9)
		Build.light(self, p + Vector3(0, 3.0, 0), Color(1.0, 0.8, 0.5), 1.6, 9.0)
	Homeland.lantern_string(self, _at(START - 1.0, -4.0, 3.3), _at(HOG + 9.0, -4.0, 3.3), 7)
	Homeland.lantern_string(self, _at(START - 1.0, 4.0, 3.3), _at(HOG + 9.0, 4.0, 3.3), 7)
	Homeland.lantern_string(self, _at(HOG + 9.0, -4.0, 3.3), _at(TEE + 3.0, -4.4, 3.3), 6)
	Homeland.lantern_string(self, _at(HOG + 9.0, 4.0, 3.3), _at(TEE + 3.0, 4.4, 3.3), 6)
	for g in [["props/prop_bench", 3.0, -4.4, 0.0, Vector3(1.9, 0.9, 0.8)], ["props/prop_bench", 7.0, -4.4, 0.0, Vector3(1.9, 0.9, 0.8)],
			["props/prop_barrel", START + 0.5, -4.6, 0.0, Vector3(0.9, 1.1, 0.9)],
			["dress/sled", START - 3.4, -4.4, 70.0, Vector3(1.4, 0.8, 2.0)]]:
		Structures.stand(self, g[0], _at(g[1], g[2], -0.05), g[4], 1.0, {}, g[3])
	# The spare stones on their rack, and the board that keeps the score
	for k in 6:
		_stone_body(self, k % 2 == 0).position = _at(START - 2.0 + (k % 3) * 1.0, 3.9, 0.06 + (0.36 if k > 2 else 0.0))
	Build.box(self, Vector3(3.4, 0.06, 1.0), wood, _at(START - 1.0, 3.9, 0.3))
	var b := StaticBody3D.new()
	add_child(b)
	b.position = _at(2.0, 4.8)
	b.rotation.y = PI
	Build.collider_box(b, Vector3(3.4, 2.4, 0.3), Vector3(0, 1.2, 0))
	for x in [-1.55, 1.55]:
		Build.box(b, Vector3(0.16, 2.6, 0.16), wood, Vector3(x, 1.2, 0))
	Build.box(b, Vector3(3.3, 1.3, 0.1), Build.mat(Color(0.13, 0.2, 0.24), 0.9), Vector3(0, 1.75, 0))
	Build.box(b, Vector3(3.6, 0.12, 0.3), snow, Vector3(0, 2.5, 0))
	Cottage.board(b, "STONES", Vector3(0, 2.75, 0.06), Color(0.16, 0.3, 0.42), "metal", Color(1.0, 0.92, 0.75), 2.6)
	_score = Build.label(b, "", Vector3(0, 1.72, 0.07), Color(0.92, 0.95, 0.92), 60, false)
	_her_home = _at(START - 1.6, -3.4, -0.02)
	_her = NPC.create(self, "gudrun", "Gudrun", "Stones champion, eleven winters", _her_home, 90.0,
		{"skin": Color(0.9, 0.74, 0.64), "hair": Color(0.8, 0.74, 0.62), "hair_style": "long", "hat": "goggles", "outfit": "coat",
		"top": Color(0.2, 0.4, 0.62), "top2": Color(0.94, 0.92, 0.86), "accent": Color(0.94, 0.92, 0.86), "pants": Color(0.24, 0.28, 0.36)},
		_talk)
	_chalk()

func _stone_body(parent: Node3D, his: bool) -> Node3D:
	var n := Build.pivot(parent)
	var tint := Color(0.85, 0.22, 0.22) if his else Color(0.18, 0.44, 0.8)
	Build.sphere(n, R, Build.mat(Color(0.52, 0.54, 0.58), 0.35, 0.05, 0.0, "stone"), Vector3(0, 0.15, 0), Vector3(1, 0.4, 1), 24)
	Build.torus(n, R - 0.03, R + 0.015, Build.mat(tint, 0.4), Vector3(0, 0.15, 0)).scale = Vector3(1, 0.7, 1)
	Build.cyl(n, 0.2, 0.04, Build.mat(tint, 0.35), Vector3(0, 0.32, 0), Vector3.ZERO, -1.0, 18)
	Build.cyl(n, 0.035, 0.16, Build.mat(tint, 0.35), Vector3(-0.1, 0.4, 0), Vector3.ZERO, -1.0, 8)
	Build.cyl(n, 0.035, 0.3, Build.mat(tint, 0.35), Vector3(0.03, 0.48, 0), Vector3(0, 0, 90), -1.0, 8)
	return n

func _chalk() -> void:
	if playing:
		_score.text = "JAX  %s\nGUDRUN  %s" % ["o ".repeat(EACH - _count(true)), "o ".repeat(EACH - _count(false))]
	else:
		_score.text = "NEXT GAME: NOW\nJAX %d   GUDRUN %d" % [wins(), int(Game.flags.get("stones_lost",
			0))] if wins() + int(Game.flags.get("stones_lost", 0)) > 0 else "NEXT GAME: NOW\nALL WELCOME"

func _count(his: bool) -> int:
	return _stones.filter(func(s): return s.his == his).size()

# ------------------------------------------------------------------ the talking
func _talk() -> void:
	if playing:
		w._talk([["Gudrun", "Play now, talk later. The ice doesn't wait. Well. It does. But I don't."]])
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Node3D).global_position.distance_to(_at(0, 0)) < 27.0 and not ("_dead" in e and e._dead):
			w._talk([["Gudrun", "I'd offer you a game, but there are rimebacks on the rink. They've no respect for the lines. See them off, would you?"]])
			return
	if Game.job_title != "":
		w._talk([["Gudrun", "You've a contract on. Finish your work, THEN lose to me."]])
		return
	var lines := []
	if wins() + int(Game.flags.get("stones_lost", 0)) == 0:
		lines = [["Gudrun", "You've got a courier's legs. Fancy a game of stones? Four each. Nearest the middle wins."],
			["Gudrun", "RUN at your stone to send it off, but be clear of it by the red line. It'll fall short. They always fall short."],
			["Gudrun", "So you get out in FRONT of it and you sweep. Stay ahead of it and it'll keep on sliding. Stop, and so does it."]]
	else:
		lines = [["Gudrun", ["Back for more? Good. My mantelpiece was looking bare.", "You're getting the hang of it. I don't like it.",
			"Same rules. Run, let go, sweep. Try not to fall over, it upsets the stones."][randi() % 3]]]
	lines.append(w._choice([["Let's play.", start], ["Another time.", func(): pass]]))
	w._talk(lines)

# ------------------------------------------------------------------ the game
func start() -> void:
	for s in _stones:
		s.queue_free()
	_stones.clear()
	playing = true
	_turn = 0
	_state = "wait"
	_wait = 1.0
	_chalk()
	Game.notify.emit("Stones: four each, Gudrun first", Color(0.7, 0.92, 1.0))

func _new_stone(his: bool) -> Stone:
	var s := Stone.new()
	s.his = his
	add_child(s)
	_stone_body(s, his)
	s.p = Vector2(START, 0.0)
	s.position = _at(s.p.x, s.p.y)
	_stones.append(s)
	_now = s
	return s

func _next() -> void:
	_her.position = _her_home
	if _turn >= EACH * 2:
		_finish()
		return
	var his := _turn % 2 == 1
	_turn += 1
	var s := _new_stone(his)
	_chalk()
	if his:
		_state = "his"
		Game.notify.emit("Your stone. Run at it, and let go by the red line!" if _turn == 2 else "Your stone  (%d of %d)" % [_count(true),
			EACH], Color(1.0, 0.8, 0.7))
	else:
		_state = "hers"
		s.hold = HERS
		_throw(s)

## Gudrun's go: at the middle, near enough, or at his best stone if it lies too well. She sharpens up every time she is beaten.
func _throw(s: Stone) -> void:
	var keen := clampf(wins() / 4.0, 0.0, 1.0)
	var aim := Vector2(TEE + randfn(0.0, lerpf(1.75, 0.85, keen)), randfn(0.0, lerpf(0.8, 0.42, keen)))
	var extra := 0.0
	var best := _nearest(true)
	if best and _off(best) < 0.95 and randf() < lerpf(0.22, 0.65, keen):
		aim = best.p + Vector2(0, randfn(0.0, 0.34))
		extra = 2.6
	var far := aim - s.p
	s.v = far.normalized() * (sqrt(2.0 * HERS * far.length()) + extra)

func _off(s: Stone) -> float:
	return s.p.distance_to(Vector2(TEE, 0))

func _nearest(his: bool) -> Stone:
	var best: Stone = null
	for s in _stones:
		if s.his == his and not s.gone and s != _now and (best == null or _off(s) < _off(best)):
			best = s
	return best

func _physics_process(delta: float) -> void:
	if not playing:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	var me := Vector2(_player.global_position.x - LANE.x, _player.global_position.z - LANE.y)
	if me.length() > 48.0 or _player.dead:
		playing = false
		_her.position = _her_home
		_chalk()
		Game.notify.emit("Gudrun has put the stones away.", Color(0.8, 0.85, 0.9))
		return
	if _state == "wait":
		_wait -= delta
		if _wait <= 0.0:
			_next()
		return
	if _state == "his" and _now and not _now.loose:
		_push(me)
	_slide(delta, me)
	if _state == "hers" and _now and _now.p.x < HOG:
		_her.position = _at(_now.p.x - 0.95, _now.p.y, -0.02)
	var still := _stones.all(func(s): return s.gone or s.v.length() < 0.06)
	if still and _now and (_now.loose or _now.gone):
		_state = "wait"
		_wait = 1.1

func _push(me: Vector2) -> void:
	var gap := _now.p - me
	if gap.length() > R + 0.62 or absf(_player.global_position.y - _ice) > 0.9:
		return
	var go := Vector2(_player.velocity.x, _player.velocity.z)
	var dir := gap.normalized()
	var into := go.dot(dir)
	if into > 0.5 and into * 1.05 > _now.v.length():
		if _now.v.length() < 0.5:
			Sfx.play_at("clang", _now.global_position, -4.0, 0.7)
		# The way he is running, a little of the way he has caught it, and a kind word from the lane
		var home := (Vector2(TEE, 0) - _now.p).normalized()
		_now.v = (go.normalized() * 0.62 + dir * 0.06 + home * 0.32).normalized() * minf(into * 1.05, 9.5)

func _slide(delta: float, me: Vector2) -> void:
	for it in _stones:
		var s: Stone = it
		if s.gone:
			continue
		var speed: float = s.v.length()
		if speed > 0.0:
			var hold: float = s.hold
			if s.his and s.loose and s == _now and _player.is_on_floor() and Vector2(_player.velocity.x, _player.velocity.z).length() > 1.0:
				var ahead: float = me.x - s.p.x
				if ahead > 0.2 and ahead < 5.0 and absf(me.y - s.p.y) < 1.9:
					hold = SWEPT
					_dust -= delta
					if _dust <= 0.0:
						_dust = 0.12
						FX.dust(_player.global_position + Vector3(0, 0.08, 0), 3, 0.4, Color(0.92, 0.97, 1.0, 0.6))
						if _swept <= 0.0:
							Game.notify.emit("Sweeping!", Color(0.7, 0.95, 1.0))
						_swept = 1.5
			speed = maxf(0.0, speed - hold * delta)
			s.v = s.v.normalized() * speed
			s.p += s.v * delta
			(s.get_child(0) as Node3D).rotate_y(speed * delta * 0.35)
		if not s.loose and s.p.x > HOG:
			s.loose = true
		if s.p.x > BACK + R or absf(s.p.y) > WIDE + 0.1 or s.p.x < START - 3.0:
			s.gone = true
			s.v = Vector2.ZERO
			Sfx.play_at("clang", s.global_position, 0.0, 0.5)
			var t: Tween = s.create_tween()
			t.tween_property(s, "scale", Vector3.ONE * 0.01, 0.5).set_delay(0.3)
		s.position = _at(s.p.x, s.p.y)
	_swept = maxf(0.0, _swept - delta)
	for i in _stones.size():
		for j in range(i + 1, _stones.size()):
			var a: Stone = _stones[i]
			var b: Stone = _stones[j]
			if a.gone or b.gone:
				continue
			var d: Vector2 = b.p - a.p
			var over := R * 2.0 - d.length()
			if over <= 0.0 or d.length() < 0.001:
				continue
			var n := d.normalized()
			a.p -= n * over * 0.5
			b.p += n * over * 0.5
			var hit := (a.v - b.v).dot(n)
			if hit > 0.0:
				a.v -= n * hit * 0.94
				b.v += n * hit * 0.94
				b.hold = maxf(b.hold, HERS)
				a.loose = true
				b.loose = true
				Sfx.play_at("clang", a.global_position, clampf(-12.0 + hit * 2.0, -12.0, 0.0), 0.55)

func score() -> int:
	var mine := 1e9
	var hers := 1e9
	for s in _stones:
		if not s.gone and _off(s) < RINGS[0] + R:
			if s.his:
				mine = minf(mine, _off(s))
			else:
				hers = minf(hers, _off(s))
	var n := 0
	for s in _stones:
		if s.gone or _off(s) >= RINGS[0] + R:
			continue
		if s.his and mine < hers and _off(s) < hers:
			n += 1
		elif not s.his and hers < mine and _off(s) < mine:
			n -= 1
	return n

func _finish() -> void:
	playing = false
	_now = null
	points = score()
	if points > 0:
		var first := wins() == 0
		Game.flags["stones_won"] = wins() + 1
		Pastime.settle()
		Game.flags["stones_best"] = maxi(int(Game.flags.get("stones_best", 0)), points)
		Game.add_credits(350 if first else 80)
		if first:
			Game.add_xp(140)
		Sfx.sting("mission")
		Game.notify.emit("You win by %d!  +%d credits" % [points, 350 if first else 80], Color(1.0, 0.85, 0.4))
		w._talk([["Gudrun",
			"ELEVEN winters. Eleven! ...Well played. Here, that's the pot. Don't tell the station." if first else ["Hmph. The ice was warm.",
			"Beginner's luck runs out, you know. Eventually. Surely.",
			"I'm going to go and look at that stone. I think it's got a dent in it."][randi() % 3]]] + ([["Pip",
			"We should put this on the ship. 'Champion of a Lake.' I'll do the lettering."]] if first else []))
	elif points < 0:
		Game.flags["stones_lost"] = int(Game.flags.get("stones_lost", 0)) + 1
		w._talk([["Gudrun", ["That's %d to me. Sweep SOONER. The moment you let go, get in front of it." % -points,
			"%d, I make that. You're stopping too early. Stay out ahead till it's home." % -points][randi() % 2]]])
	else:
		w._talk([["Gudrun", "Nobody in the rings! I've seen snowmen play better. Both of us, I mean."]])
	_chalk()
