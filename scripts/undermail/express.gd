class_name Express
extends Node3D
## The Express round: a station he has already had the letter out of, from the stair to the counter, against the clock. He clocks
## in at the machine by the stair, or asks the clerk. The last station master's times are painted on it.

const RANKS := ["", "BRONZE", "SILVER", "GOLD"]
const PAY := [0, 60, 110, 180]
## What each kind of hall is worth in seconds to somebody who knows it
const HALL := {"belts": 8.5, "hammers": 12.0, "trays": 20.0, "tiles": 10.0, "arms": 10.5, "steam": 16.0, "climb": 13.5, "fight": 22.5,
	"rail": 9.0, "wheel": 15.0, "chimes": 19.5, "press": 10.5}

var u: Undermail
var par: Array = []
var state := ""                  # "ready", "run", "done"
var _t := 0.0
var _said := 4

static func pars(world: String) -> Array:
	var gold := 5.0
	for h in Post.STATIONS[world]["halls"]:
		gold += float(HALL[h])
	return [snappedf(gold, 1.0), snappedf(gold * 1.3, 1.0), snappedf(gold * 1.75, 1.0)]

static func rank(world: String) -> int:
	return int(Game.flags.get("um_rank_" + world, 0))

static func best(world: String) -> float:
	return float(Game.flags.get("um_time_" + world, 0.0))

static func golds() -> int:
	var n := 0
	for id in Post.STATIONS:
		if rank(id) == 3:
			n += 1
	return n

static func open_to(world: String) -> bool:
	return Game.quest_stage("um_" + world) >= 1

## The clocking-in machine, by the foot of the stair.
static func machine(of: Undermail) -> void:
	var v: Station = of.vault
	var n: Node3D = v.rooms[0]["node"]
	var side := -1.0 if float(v.rooms[0]["side"]) >= 0.0 else 1.0
	var b := StaticBody3D.new()
	n.add_child(b)
	b.position = Vector3(4.3 * side, 0, 5.6)
	b.rotation.y = -side * PI * 0.5
	Build.collider_box(b, Vector3(1.1, 2.4, 0.7), Vector3(0, 1.2, 0))
	var brass := Build.mat(Color(0.86, 0.64, 0.3), 0.3, 0.85)
	var case := Build.mat(Color(0.34, 0.2, 0.13), 0.55, 0.0, 0.0, "planks_dark")
	Build.box(b, Vector3(1.0, 0.22, 0.66), brass, Vector3(0, 0.11, 0))
	Build.box(b, Vector3(0.84, 1.3, 0.5), case, Vector3(0, 0.85, 0))
	Build.box(b, Vector3(1.0, 0.1, 0.62), brass, Vector3(0, 1.52, 0))
	Build.cyl(b, 0.5, 0.36, case, Vector3(0, 2.0, 0), Vector3(90, 0, 0), -1.0, 28)
	Build.torus(b, 0.44, 0.52, brass, Vector3(0, 2.0, 0.17), Vector3(90, 0, 0))
	Build.cyl(b, 0.44, 0.03, Build.mat(Color(0.96, 0.93, 0.84), 0.5), Vector3(0, 2.0, 0.18), Vector3(90, 0, 0), -1.0, 28)
	for k in 12:
		var a := k * TAU / 12.0
		Build.box(b, Vector3(0.025, 0.08 if k % 3 == 0 else 0.045, 0.01), Build.mat(Color(0.1, 0.1, 0.13), 0.6),
			Vector3(sin(a) * 0.37, 2.0 + cos(a) * 0.37, 0.205), Vector3(0, 0, -rad_to_deg(a)))
	var ink := Build.mat(Color(0.1, 0.1, 0.13), 0.6)
	for h in [[0.24, 50.0, 0.045], [0.34, -70.0, 0.028]]:
		var hand := Build.pivot(b, Vector3(0, 2.0, 0.215), Vector3(0, 0, h[1]))
		Build.box(hand, Vector3(h[2], h[0], 0.012), ink, Vector3(0, float(h[0]) * 0.45, 0))
		if h[0] > 0.3:
			Turning.on(hand, Vector3.BACK, -0.9)
	Build.box(b, Vector3(0.44, 0.05, 0.12), brass, Vector3(0, 1.2, 0.27))
	Build.box(b, Vector3(0.3, 0.34, 0.02), Build.mat(Color(0.95, 0.9, 0.78), 0.9), Vector3(0, 1.32, 0.27), Vector3(-8, 0, 0))
	Build.cyl(b, 0.05, 0.4, brass, Vector3(0.5, 1.3, 0.1), Vector3(0, 0, -34), -1.0, 8)
	Build.sphere(b, 0.09, Build.mat(Color(0.8, 0.2, 0.18), 0.35), Vector3(0.62, 1.48, 0.1), Vector3.ONE, 12)
	var p := pars(of.world)
	var lines := "EXPRESS\nGOLD  %s\nSILVER  %s\nBRONZE  %s" % [Contracts._clock(p[0]), Contracts._clock(p[1]), Contracts._clock(p[2])]
	var back := Build.box(b, Vector3(1.9, 1.5, 0.06), Build.mat(Color(0.1, 0.2, 0.3), 0.6, 0.0, 0.0, "paint"), Vector3(0, 3.4, 0))
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.box(b, Vector3(2.04, 1.64, 0.04), brass, Vector3(0, 3.4, -0.02))
	Build.cyl(b, 0.04, 0.4, brass, Vector3(0, 2.6, 0), Vector3.ZERO, -1.0, 8)
	var l := Build.label(b, lines, Vector3(0, 3.4, 0.045), Color(1.0, 0.88, 0.6), 40, false)
	l.pixel_size *= 0.94
	Build.light(b, Vector3(0, 2.6, 1.0), Color(1.0, 0.86, 0.6), 0.9, 3.6)
	Interactable.create(n, b.position + Vector3(-0.9 * side, 1.2, 0), "Clock in for the Express", of.express, 2.2,
		func(): return open_to(of.world) and not of.on_express())

func _ready() -> void:
	par = pars(u.world)
	state = "ready"
	_t = 3.2

func _exit_tree() -> void:
	if u and u.w and is_instance_valid(u.w) and u.w.get("hud"):
		u.w.hud.timer_text = ""

func _process(delta: float) -> void:
	var w: Node3D = u.w
	if get_tree().paused or u._busy:
		return
	match state:
		"ready":
			w.player.controls_enabled = false
			_t -= delta
			var n := int(ceil(_t))
			w.hud.timer_text = "%d" % maxi(n, 1)
			if n < _said:
				_said = n
				Sfx.play("ui", 0.0, 1.0 if n > 0 else 1.6)
			if _t <= 0.0:
				state = "run"
				_t = 0.0
				w.hud.show_area("GO!")
		"run":
			_t += delta
			var k := 0
			while k < 3 and _t > float(par[k]):
				k += 1
			w.hud.timer_text = Contracts._clock(_t) if k > 2 else "%s   %s until %s" % [Contracts._clock(_t), RANKS[3 - k], Contracts._clock(par[k])]
			if u.vault.here >= u.vault.rooms.size() - 1 and w.player.is_on_floor():
				_finish(3 - k)

func _finish(got: int) -> void:
	state = "done"
	var w: Node3D = u.w
	w.hud.timer_text = ""
	var id := u.world
	var was := best(id)
	var record := was <= 0.0 or _t < was
	var up := got > rank(id)
	if record:
		Game.flags["um_time_" + id] = _t
	if up:
		Game.flags["um_rank_" + id] = got
	var pay: int = PAY[got] + (140 if up else 0)
	Game.add_credits(pay)
	Game.add_xp([20, 70, 110, 160][got])
	Sfx.sting("victory" if got == 3 else "mission")
	w.hud.show_area("%s\n%s" % [RANKS[got] if got > 0 else "ARRIVED", Contracts._clock(_t)])
	Game.notify.emit("Express: %s in %s%s%s" % [RANKS[got].capitalize() if got > 0 else "arrived", Contracts._clock(_t),
		"   +%d credits" % pay if pay > 0 else "", "   New best!" if record else ""], Contracts.RANK_COLORS[got])
	Album.check()
	Game.save_game()
	Game.say(u.about["clerk"], [["Second class post is still post, dear.", "It got here. That's the main thing."],
		["Bronze! The old master would have raised an eyebrow. In a good way.", "Not bad. Mind the paintwork."],
		["Silver! I had to look up from my stamping.", "Silver. The machines are talking about you."],
		["GOLD! That beats the old master, and he KNEW where the hammers were!",
		"Gold! I am putting that on the wall. When I find the wall."]][got].pick_random())
