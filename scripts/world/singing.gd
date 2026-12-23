class_name Singing
extends Pastime
## The singing flowers of Seren, on a small island off the Keepers' terrace. Five great bells sing a tune, one note longer every
## time; walk to each in turn and give it back to them. The Makers planted them so that somebody would always be listening.

const ISLE := "chime_bells"
const RING := 6.6
const WANT := 7
const TINTS := [Color(1.0, 0.42, 0.5), Color(1.0, 0.76, 0.3), Color(0.5, 0.95, 0.6), Color(0.4, 0.75, 1.0), Color(0.78, 0.5, 1.0)]
const NOTES := [0.6, 0.72, 0.8, 0.96, 1.2]

var tune: Array[int] = []
var state := ""                  # "sing", "turn", "wait"
var done := 0
var _c := Vector3.ZERO
var _bells: Array[Node3D] = []
var _pads: Array[Vector3] = []
var _lamps: Array[OmniLight3D] = []
var _rims: Array[ShaderMaterial] = []
var _i := 0
var _t := 0.0
var _on := -1
var _lit: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _sad := 0.0

static func add_to(scene: Node3D) -> void:
	var s := Singing.new()
	s.name = "Singing"
	s.w = scene
	scene.add_child(s)

func _ready() -> void:
	var c := Garden.isle_centre(ISLE)
	_c = Garden.point(c.x, c.y)
	StarFloor.arena(self, _c + Vector3.UP * 0.05, 4.4, Garden.m_porcelain(), Build.mat(Color(0.2, 0.42, 0.46), 0.4, 0.1, 0.0, "slabs"),
		Build.mat(Color(0.95, 0.78, 0.42), 0.35, 0.7), Color(0.6, 1.0, 0.85), {"motif": "petals", "inner": 1.1, "bands": 1.6, "salt": 23})
	var home := Garden.isle_centre("terrace")
	var way := (home - c).normalized()
	var first := atan2(way.x, way.y) + PI / 5.0
	for k in 5:
		var a := first + k * TAU / 5.0
		_flower(k, a)
	# Stepping stones over from the terrace
	var from := _brink("terrace", c)
	var to := _brink(ISLE, home)
	var n := int(from.distance_to(to) / 2.4)
	var low := Vector3(from.x, Garden.isle_height("terrace") - 0.1, from.y)
	var high := Vector3(to.x, Garden.isle_height(ISLE) - 0.1, to.y)
	var under := StaticBody3D.new()
	add_child(under)
	under.look_at_from_position((low + high) * 0.5, high, Vector3.UP)
	Build.collider_box(under, Vector3(2.5, 0.4, low.distance_to(high) + 2.6), Vector3(0, -0.2, 0))
	for k in range(0, n + 1):
		var u := float(k) / n
		var p := from.lerp(to, u)
		var y := lerpf(Garden.isle_height("terrace"), Garden.isle_height(ISLE), u) - 0.1
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3(p.x + sin(k * 2.3) * 0.2, y, p.y)
		Build.cyl(b, 1.3, 0.24, Garden.m_porcelain(), Vector3(0, -0.12, 0), Vector3.ZERO, 1.2, 24)
		Build.torus(b, 1.12, 1.3, Build.mat(Color(0.95, 0.78, 0.42), 0.35, 0.7), Vector3(0, -0.02, 0)).scale.y = 0.3
		Build.cyl(b, 0.2, 1.3, Build.mat(Color(0.62, 0.58, 0.7), 0.9, 0.0, 0.0, "stone"), Vector3(0, -0.9, 0), Vector3.ZERO, 1.0, 10)
	var gate := c + way * 10.6
	var side := Vector3(way.y, 0, -way.x)
	var stand := Garden.point(gate.x, gate.y) + side * 2.6
	stand.y = Garden.height_at(stand.x, stand.z)
	NPC.create(self, "lull", "Lull", "Listens to the flowers", stand, rad_to_deg(atan2(-way.x, -way.y)), w._keeper_style(Color(0.78, 0.5, 1.0), 0.9), _talk)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for g in [[2.1, 11.2, 0.9], [3.5, 11.6, 1.1], [5.0, 11.0, 0.8]]:
		var a := atan2(way.x, way.y) + float(g[0])
		Garden.blooms(self, Garden.point(c.x + sin(a) * float(g[1]), c.y + cos(a) * float(g[1]), -0.1), g[2], rng)

## Where the ground of an island gives out, on the side toward a place.
func _brink(id: String, toward: Vector2) -> Vector2:
	var inset := 8.0
	while inset > 0.5:
		var p := Garden.rim(id, toward, inset)
		if Garden.height_at(p.x, p.y) < Garden.isle_height(id) - 0.4:
			break
		inset -= 0.2
	return Garden.rim(id, toward, inset + 0.3)

func _flower(k: int, a: float) -> void:
	var out := Vector3(sin(a), 0, cos(a))
	var p := _c + out * RING
	p.y = Garden.height_at(p.x, p.z)
	var root := StaticBody3D.new()
	add_child(root)
	root.position = p + out * 2.2
	root.position.y = Garden.height_at(root.position.x, root.position.z)
	root.rotation.y = a + PI
	Build.collider_cyl(root, 0.4, 5.0, Vector3(0, 2.5, 0))
	var green := Build.mat(Color(0.24, 0.56, 0.4), 0.6, 0.0, 0.0, "leaf")
	# A stalk that goes up, over, and hangs its head above the pad
	var last := Vector3(0, -0.2, 0)
	for j in 14:
		var u := (j + 1) / 14.0
		var q := Vector3(0, sin(u * PI * 0.62) * 4.6, (1.0 - cos(u * PI * 0.62)) * 1.72)
		var d := q - last
		Build.cyl(root, lerpf(0.22, 0.11, u), d.length() + 0.05, green, (last + q) * 0.5, Vector3.ZERO, lerpf(0.21, 0.1, u),
			10).basis = Basis(Quaternion(Vector3.UP, d.normalized()))
		last = q
	for j in 4:
		var la := j * 1.7 + k
		var leaf := Build.sphere(root, 1.0, green, Vector3(sin(la) * 0.62, 0.42 + 0.1 * j, cos(la) * 0.62), Vector3(0.3, 0.06, 0.95), 14)
		leaf.rotation = Vector3(-0.5, la, 0)
	var bell := Build.pivot(root, last)
	var tint: Color = TINTS[k]
	var skin := Build.mat(tint.lerp(Color.WHITE, 0.12), 0.45, 0.0)
	Build.sphere(bell, 0.36, green, Vector3(0, -0.05, 0), Vector3(1, 0.7, 1), 14)
	var prof := [[0.0, 0.3], [-0.35, 0.56], [-0.8, 0.68], [-1.2, 0.8], [-1.45, 1.06]]
	for j in 4:
		var y0: float = prof[j][0]
		var y1: float = prof[j + 1][0]
		Build.cyl(bell, prof[j + 1][1], y0 - y1 + 0.01, skin, Vector3(0, (y0 + y1) * 0.5, 0), Vector3.ZERO, prof[j][1], 28)
	for j in 8:
		var pa := j * TAU / 8.0
		var petal := Build.sphere(bell, 0.42, skin, Vector3(sin(pa) * 1.08, -1.5, cos(pa) * 1.08), Vector3(0.9, 0.18, 1.0), 12)
		petal.rotation = Vector3(-0.55, pa, 0)
	var glow := Build.glow(tint, 0.7).duplicate() as ShaderMaterial
	Build.sphere(bell, 0.3, glow, Vector3(0, -1.5, 0), Vector3(1, 1.3, 1), 16)
	for j in 5:
		var sa := j * TAU / 5.0
		Build.cyl(bell, 0.035, 0.7, glow, Vector3(sin(sa) * 0.3, -1.6, cos(sa) * 0.3), Vector3(cos(sa) * 14.0, 0, -sin(sa) * 14.0), -1.0, 6)
	_lamps.append(Build.light(bell, Vector3(0, -2.0, 0), tint, 0.5, 7.0))
	_bells.append(bell)
	# The pad underneath
	var under: Vector3 = root.global_transform * Vector3(0, 0, last.z)
	under.y = Garden.height_at(under.x, under.z)
	_pads.append(under)
	Build.cyl(self, 1.3, 0.16, Garden.m_porcelain(), under + Vector3.UP * 0.02, Vector3.ZERO, 1.22, 28)
	var rim := Build.glow(tint, 0.8).duplicate() as ShaderMaterial
	Build.torus(self, 1.0, 1.18, rim, under + Vector3.UP * 0.09).scale.y = 0.4
	_rims.append(rim)
	rim.set_meta("bell", glow)

func _talk() -> void:
	if busy:
		return
	var b := int(best("song"))
	var lines := [["Lull", ["They have been humming your one all day.",
		"Shh. The purple one is about to say something. No. It has thought better of it.",
		"Yesterday they did a sad one. Today I think it is about soup."][randi() % 3]]]
	if b == 0:
		lines = [["Lull",
			"The Makers planted these so that somebody would always be listening. It has been me, mostly, for nine hundred years."],
			["Lull",
			"They sing a little tune. Go and stand under each in turn, and give it back to them. If you have it right, they make it longer."],
			["Lull", "Seven notes is considered good manners. I once got to nineteen. Then I sneezed."]]
	lines.append(w._choice([["Let them sing.", start], ["Another time.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	busy = true
	tune.clear()
	done = 0
	hud("Listen first. Then stand under each flower in the same order")
	for k in 2:
		_more()
	_sing(0.9)

func stop(why := "") -> void:
	busy = false
	state = ""
	hud_off()
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _more() -> void:
	var k := randi() % 5
	while tune.size() > 0 and tune[-1] == k:
		k = randi() % 5
	tune.append(k)

func _sing(after: float) -> void:
	state = "sing"
	_i = 0
	_t = after
	say("Listen...", UI.CYAN)

func _note(k: int, loud := 2.0) -> void:
	_lit[k] = 1.0
	Sfx.play_at("crystal", _bells[k].global_position, loud, NOTES[k])
	FX.ring(_pads[k] + Vector3.UP * 0.15, TINTS[k], 2.2, 0.45)

func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	_sad = maxf(_sad - delta * 0.6, 0.0)
	for k in 5:
		_lit[k] = maxf(_lit[k] - delta * 1.7, 0.0)
		var e := _lit[k]
		_lamps[k].light_energy = 0.5 + e * 5.0
		_rims[k].set_shader_parameter("energy", 0.8 + e * 4.5)
		(_rims[k].get_meta("bell") as ShaderMaterial).set_shader_parameter("energy", 0.7 + e * 5.0)
		_bells[k].rotation = Vector3(sin(now * 1.1 + k) * 0.05 + sin(now * 17.0) * e * 0.16 + _sad * 0.35, 0, cos(now * 0.9 + k * 2.0) * 0.05)
		_bells[k].scale = Vector3.ONE * (1.0 + e * 0.12)
	if not busy or get_tree().paused:
		return
	var p := him().global_position
	if him().dead or Vector2(p.x - _c.x, p.z - _c.z).length() > 15.5:
		stop("The flowers go quiet.")
		return
	_fade_words(delta)
	clock("%d / %d" % [done, WANT], UI.GOLD if done >= WANT else UI.CREAM)
	var at := -1
	for k in 5:
		if Vector2(p.x - _pads[k].x, p.z - _pads[k].z).length() < 1.3 and him().is_on_floor():
			at = k
	_t -= delta
	match state:
		"sing":
			if _t <= 0.0:
				if _i < tune.size():
					_note(tune[_i])
					_i += 1
					_t = maxf(0.72 - tune.size() * 0.03, 0.42)
				else:
					state = "turn"
					_i = 0
					_t = 7.0
					say("Your turn", UI.GOLD)
		"turn":
			if at >= 0 and at != _on:
				if at == tune[_i]:
					_note(at)
					_i += 1
					_t = 7.0
					if _i >= tune.size():
						done = tune.size()
						state = "wait"
						_t = 0.9
						say("They like that!" if done != WANT else "Seven! They're delighted! Keep going!", UI.GREEN, 1.4)
						FX.flash(_c + Vector3.UP * 2.0, TINTS[at], 3.0, 0.4)
				else:
					_wrong(at)
			elif _t <= 0.0:
				_wrong(-1)
		"wait":
			if _t <= 0.0:
				_more()
				_sing(0.5)
	_on = at

func _wrong(k: int) -> void:
	_sad = 1.4
	if k >= 0:
		Sfx.play_at("crystal", _bells[k].global_position, 2.0, 0.42)
		Sfx.play_at("hurt", _bells[k].global_position, -10.0, 0.6)
	var record := keep("song", done)
	var pay := done * done * 2
	var first := false
	if done >= WANT:
		first = prize("song", 340, 40 + pay)
		pay = 340 if first else 40 + pay
	else:
		Game.add_credits(pay)
	stop("%s  %d notes.%s  +%d credits" % ["Not that one." if k >= 0 else "They've dozed off.", done, "  Your best yet!" if record and done > 1 else "", pay])
	if first:
		w._talk([["Lull", "Did you hear? At the end? That was not the tune. That was them saying thank you."],
			["Pip", "I've recorded it. It's going to be my morning alarm. Yours too."]])
